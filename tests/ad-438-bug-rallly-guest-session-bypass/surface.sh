#!/usr/bin/env bash
# AD-438 Rallly guest-session bypass surface suite (agent-test, 2026-12-21).
#
# Pins chunks/C01.md "## Tests": the values-level grep for the approved guest
# bypass set (t2), the two render legs proving the ONE ssoAllowedPaths list
# feeds the public polls-sso-ingress Prefix routes and the LAN PathPrefix()
# matchers byte-for-byte (t3, t4), the scoped-diff guard (t6) and the
# never-widen guard (t7).
#
# t4 slices `polls-local-sso-ingress`, not `polls-local-ingress`:
# proxy-ingress-local.yaml emits an SSO host's LAN bypass matchers in that
# separate document (lines 44-79); the plain -local-ingress document holds
# only the priority-100 allowlist-gated catch-all. The LAN twin of the one
# list edit therefore lives in the -sso document.
#
# AC trace: t2[C01 AC1+AC2 — the five owner-approved ADDs (2026-12-21 batched
# round) and every KEEP present as list items of polls.ssoAllowedPaths, dead
# /api/trpc/polls.participants.add gone from the block, the values file and
# the implementation tree, no bare /api/better-auth/ item] t3[AC3 — rendered
# polls-sso-ingress: Prefix route per approved path verbatim (no template
# normalization), Exact SSO-callback route intact, crowdsec-only + router
# priority 15 unchanged] t4[AC4 — LAN twin PathPrefix() matcher at priority
# 150 per approved path, tRPC matcher gone] t6[AC5 — scoped-diff guard]
# t7[AC2 — never-widen guard: only get-session + sign-in/anonymous under
# /api/better-auth/, per RESEARCH Q1(c) the admin()/credential/email-OTP
# routes live behind that prefix].
#
# Red posture: t2/t3/t4 are DESIGNED RED at base — the five ADDs are not in
# the list yet and the dead tRPC path still renders; dev satisfies them in
# C01. t6/t7 are GREEN at base and must stay green (guards, not features).
# t1/t5 retired with the C02 descope (ids reserved; do not mint new legs on
# them — pre-descope records must still resolve).
#
# Umbrella deps: main's services/proxy-local/prod/Chart.lock is stale vs its
# Chart.yaml (external-dns 1.23.0 vs 1.24.0), so `helm dependency build`
# fails from a fresh checkout; the sanctioned fetch shape is `helm dependency
# update` + immediate `git restore` of the lock. helm template reads the
# vendored tarballs, not the lock, and the lock's regeneration belongs to
# renovate, never to this run — the suite must leave it clean.
#
# Run from the repo root:
#   bash tests/ad-438-bug-rallly-guest-session-bypass/surface.sh           # t2,t3,t4,t6,t7
#   bash tests/ad-438-bug-rallly-guest-session-bypass/surface.sh t2 t7     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
export PATH="$HOME/.local/bin:$PATH"

UMB="services/proxy-local/prod"
VALS="$UMB/values.yaml"
LOCK="$UMB/Chart.lock"
DOMAIN="spencerslab.com"

ADDS=(/api/better-auth/get-session /api/asset-load /api/storage/ /api/og-image-poll /api/event/)
KEEPS=(/invite/ /_next/static/media/ /_next/static/chunks/ /favicon.ico /apple-touch-icon.png /apple-touch-icon-precomposed.png /api/better-auth/sign-in/anonymous)
DEAD="/api/trpc/polls.participants.add"

checks=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

WANT=("$@")
wants() { # wants <name>: run this check when no subset was named or it is listed
  [ ${#WANT[@]} -eq 0 ] && return 0
  local w
  for w in "${WANT[@]}"; do [ "$w" = "$1" ] && return 0; done
  return 1
}

if [ ${#WANT[@]} -gt 0 ]; then
  for w in "${WANT[@]}"; do
    case "$w" in
      t2|t3|t4|t6|t7) ;;
      t1|t5) echo "check $w retired with the C02 descope (id reserved)" >&2; exit 2 ;;
      *) echo "unknown check: $w" >&2; exit 2 ;;
    esac
  done
fi

TMP=$(mktemp -d /tmp/opencode/ad438-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap 'rm -rf "$TMP"' EXIT

[ -f "$VALS" ] || fail "harness: $VALS not found (run from the repo root)"

# The polls subdomain block, then its list items with quote style stripped —
# AC1/AC2 count entries, not textual lines. Exit on the next subdomain key
# ([a-z0-9] so a comment indented at key level cannot truncate the slice).
awk '/^    polls:/{f=1; next} f && /^    [a-z0-9]/{exit} f' "$VALS" > "$TMP/polls-block.yaml"
sed -n 's/^[[:space:]]*-[[:space:]]//p' "$TMP/polls-block.yaml" | tr -d "\"'" > "$TMP/entries.txt"

render_umb() { # $1 = leg id; memoized umbrella render, lock never left dirty
  command -v helm >/dev/null 2>&1 || fail "$1: helm not on PATH (export PATH=\$HOME/.local/bin:\$PATH — helm-guarded legs must not silently skip)"
  [ -e "$TMP/render.yaml" ] && return 0
  if [ ! -d "$UMB/charts" ]; then
    rc=0
    helm dependency update "$UMB" >"$TMP/dep.log" 2>&1 || rc=$?
    git restore -- "$LOCK"
    { [ "$rc" -eq 0 ] && [ -d "$UMB/charts" ]; } || fail "$1: helm dependency update $UMB failed (see $TMP/dep.log; Chart.lock restored, tree clean)"
  fi
  helm template proxy-local "$UMB" --set "domain=$DOMAIN" --set clusterName=proxy-local >"$TMP/render.yaml" 2>"$TMP/render.err" \
    || fail "$1: umbrella render failed (fresh tree: helm dependency update $UMB && git restore $LOCK — first line: $(head -1 "$TMP/render.err"))"
}

# --- t2 [C01 AC1+AC2] values grep of the approved bypass set -----------------
if wants t2; then
  for p in "${ADDS[@]}" "${KEEPS[@]}"; do
    grep -Fxq -- "$p" "$TMP/entries.txt" || fail "t2: '$p' missing from polls.ssoAllowedPaths entries (C01 AC1)"
  done
  if grep -Fxq -- "$DEAD" "$TMP/entries.txt"; then
    fail "t2: dead '$DEAD' still an entry of the polls list (C01 AC1: router gone on the pinned v4.18.0 — RESEARCH [8][9])"
  fi
  cnt=$(grep -cF -- "$DEAD" "$VALS" || true)
  [ "$cnt" = "0" ] || fail "t2: '$DEAD' still present in $VALS (count $cnt, expected 0 — C01 AC1)"
  # AC1 census (EXPLORE.md §1): the polls list was the path's only home, so
  # it must be gone from the whole implementation tree. tests/ and .agents/
  # are excluded because this suite and the ticket docs name it AS THE THING
  # TO DELETE — that is not an implementation reference.
  if git grep -qF -- "$DEAD" -- ':!tests' ':!.agents' 2>/dev/null; then
    fail "t2: '$DEAD' still present in the implementation tree (AC1: it existed only in the polls list)"
  fi
  if grep -Fxq -- '/api/better-auth/' "$TMP/entries.txt"; then
    fail "t2: bare '/api/better-auth/' entry present (C01 AC2 — never widen; see t7)"
  fi
  ok "t2: five ADDs + seven KEEPs present as entries, dead tRPC gone (block, file, tree), no bare better-auth prefix"
fi

# --- t3 [C01 AC3] render leg: public bypass router routes ---------------------
if wants t3; then
  render_umb t3
  awk '/name: "polls-sso-ingress"/{f=1} f&&/^---/{exit} f' "$TMP/render.yaml" > "$TMP/sso.slice"
  [ -s "$TMP/sso.slice" ] || fail "t3: polls-sso-ingress missing from the umbrella render"
  grep -qF 'traefik.ingress.kubernetes.io/router.middlewares: "kube-system-crowdsec@kubernetescrd"' "$TMP/sso.slice" \
    || fail "t3: the bypass router lost its crowdsec-only annotation (EXPLORE.md §1 — bypass routers carry the entrypoint middleware alone, never the redirect/allowlist chain)"
  grep -qF 'traefik.ingress.kubernetes.io/router.priority: "15"' "$TMP/sso.slice" \
    || fail "t3: bypass router priority is no longer 15 (the 15-vs-10 margin over the SSO-chain catch-all IS the bypass mechanism)"
  grep -A1 -E '^[[:space:]]*- path: /realms/.*/protocol/openid-connect/auth$' "$TMP/sso.slice" | grep -q 'pathType: Exact' \
    || fail "t3: the SSO-callback Exact route moved or changed type (AC3: old Exact path intact)"
  for p in "${ADDS[@]}" "${KEEPS[@]}"; do
    grep -Eq "^[[:space:]]*- path: ${p}[[:space:]]*$" "$TMP/sso.slice" \
      || fail "t3: '$p' has no verbatim path entry on polls-sso-ingress (C01 AC3 — entries land byte-for-byte, no normalization)"
    grep -A1 -E "^[[:space:]]*- path: ${p}[[:space:]]*$" "$TMP/sso.slice" | grep -q 'pathType: Prefix' \
      || fail "t3: '$p' route is not pathType: Prefix (C01 AC3)"
  done
  if grep -qF -- "$DEAD" "$TMP/sso.slice"; then
    fail "t3: dead '$DEAD' still renders a Prefix route (C01 AC1)"
  fi
  ok "t3: rendered polls-sso-ingress carries every approved path as a verbatim Prefix route, Exact callback intact, crowdsec-only at priority 15"
fi

# --- t4 [C01 AC4] render leg: LAN twin matchers -------------------------------
if wants t4; then
  render_umb t4
  awk '/name: "polls-local-sso-ingress"/{f=1} f&&/^---/{exit} f' "$TMP/render.yaml" > "$TMP/lan.slice"
  [ -s "$TMP/lan.slice" ] || fail "t4: polls-local-sso-ingress missing from the render (proxy-ingress-local.yaml:44-79 is where the LAN PathPrefix bypasses live)"
  for p in "${ADDS[@]}" "${KEEPS[@]}"; do
    pat='PathPrefix(`'"$p"'`)'
    grep -qF -- "$pat" "$TMP/lan.slice" \
      || fail "t4: LAN twin misses the '$pat' matcher (C01 AC4 — one list edit must feed both the public router and the LAN routes)"
    grep -A3 -F -- "$pat" "$TMP/lan.slice" | grep -q 'priority: 150' \
      || fail "t4: '$pat' LAN route is not at priority 150 (it must beat the priority-100 gated LAN catch-all)"
  done
  deadpat='PathPrefix(`'"$DEAD"'`)'
  if grep -qF -- "$deadpat" "$TMP/lan.slice"; then
    fail "t4: dead '$deadpat' matcher still rendered on the LAN twin (C01 AC1)"
  fi
  ok "t4: rendered polls-local-sso-ingress carries a PathPrefix matcher at priority 150 per approved path, tRPC matcher gone"
fi

# --- t6 [C01 AC5] scoped-diff guard -------------------------------------------
if wants t6; then
  # origin/main first, unlike the ad-385 shape: a worktree's local main can
  # lag the real PR base (measured 2026-12-21 here: main=3d2cdb34,
  # origin/main=7d8fcd32 = kickoff base_sha), and diffing from the stale
  # merge-base would charge this run with release commits that are already
  # branch history.
  BASE=$(git merge-base HEAD origin/main 2>/dev/null || git merge-base HEAD main)
  { git diff --name-only "$BASE"; git ls-files --others --exclude-standard; } | sort -u > "$TMP/moved.txt"
  other=$(grep -v '^\.agents/' "$TMP/moved.txt" | grep -vxF -e "$VALS" -e "tests/ad-438-bug-rallly-guest-session-bypass/surface.sh" || true)
  [ -z "$other" ] || fail "t6: files moved outside the sanctioned set ($VALS + this suite): $(printf '%s ' $other)(C01 AC5 — C02 descoped, charts/rallly is NOT sanctioned this run)"
  ok "t6: scoped-diff guard — vs merge-base only $VALS + this suite moved (plus .agents/)"
fi

# --- t7 [C01 AC2] never-widen guard (green at base, must stay green) ----------
if wants t7; then
  if grep -Fxq -- '/api/better-auth/' "$TMP/entries.txt"; then
    fail "t7: bare '/api/better-auth/' entry present (never-widen invariant — admin()/credential/email-OTP routes live under the prefix, RESEARCH Q1(c))"
  fi
  bad=$(grep '^/api/better-auth/' "$TMP/entries.txt" | grep -vFx -e '/api/better-auth/get-session' -e '/api/better-auth/sign-in/anonymous' || true)
  [ -z "$bad" ] || fail "t7: unexpected /api/better-auth/* entries: $bad (only get-session + sign-in/anonymous are sanctioned — C01 AC2)"
  ok "t7: never-widen guard — bare prefix absent, better-auth entries stay within get-session + sign-in/anonymous"
fi

printf '%d checks passed\n' "$checks"
