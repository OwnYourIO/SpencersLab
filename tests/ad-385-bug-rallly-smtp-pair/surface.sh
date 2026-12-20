#!/usr/bin/env bash
# AD-385 rallly SMTP-pair surface suite (agent-test, 2026-12-19).
#
# Pins C01 "## Tests": the plan-Commands smoke (helm lint + template over
# charts/rallly, dep build when the gitignored tarball is absent), the C01 AC1
# rendered-shape check (the ExternalSecret carries NEITHER SMTP_USER nor
# SMTP_PWD and keeps SMTP_HOST/SMTP_PORT/SMTP_REJECT_UNAUTHORIZED — the
# unauthenticated posture image 4.18.0's pair validator demands), the C01 AC3
# scoped-diff guard (only charts/rallly/templates/secret-rallly.yaml may move
# under charts/ vs the merge-base with main), and the sentinel-parity leg (the
# OVERRIDE_VIA_CUSTOM_VALUES census is unmoved and no sentinel kind appears
# beyond the two the base render already carries).
#
# AC trace: t1[plan Commands — helm lint + helm template smoke] t2[C01 AC1 —
# rendered secret: no active SMTP_USER/SMTP_PWD key, SMTP_HOST:
# smtp-relay-mail + SMTP_PORT: "587" + SMTP_REJECT_UNAUTHORIZED: "false" kept]
# t3[C01 AC3 — scoped-diff guard: charts/ diff vs merge-base is empty (base)
# or exactly the one sanctioned file] t4[C01 Tests — sentinel parity: 7
# OVERRIDE_VIA_CUSTOM_VALUES at base, sentinel kinds stay within the
# pre-existing appset/custom-values pair].
#
# Red posture: t2 is DESIGNED RED until dev lands the fix — at base the
# rendered secret carries SMTP_USER: "lab@OVERRIDE_VIA_APPSET" (the domain
# sentinel leaking into the SMTP user, plan "Commands" baseline note). t1/t3/t4
# are green at base and HOLD: t3 is vacuously green until dev's edit (the
# sanctioned file is the only charts/ file allowed to move), t4 reddens only if
# the fix touches a bitwardenIds reference or introduces a new sentinel kind.
# The SMTP_USER line going away is the point; the APPSET census is NOT pinned
# (it legitimately drops 3 -> 2 when the leaky line leaves).
#
# Offline-deterministic render pins plus the plan Commands; no cluster.
#
# Usage:
#   bash tests/ad-385-bug-rallly-smtp-pair/surface.sh            # t1..t4
#   bash tests/ad-385-bug-rallly-smtp-pair/surface.sh t2 t4      # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

CHART="charts/rallly"
SECRET_TPL="templates/secret-rallly.yaml"

export PATH="$HOME/.local/bin:$PATH"

checks=0
FAILED=0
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
    case "$w" in t1|t2|t3|t4) ;; *) echo "unknown check: $w" >&2; exit 2 ;; esac
  done
fi

TMP=$(mktemp -d /tmp/opencode/ad385-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap 'rm -rf "$TMP"' EXIT

# ensure_deps: the app-template tarball under charts/**/charts is gitignored,
# so build it when absent — the smoke is then deterministic on a fresh
# worktree (ad-350 t7 shape).
ensure_deps() {
  if ! command -v helm >/dev/null; then
    fail "$1: helm not on PATH (export PATH=\$HOME/.local/bin:\$PATH)"
  fi
  if [ ! -d "$CHART/charts" ]; then
    helm dependency build "$CHART" >/dev/null 2>&1 || fail "$1: helm dependency build $CHART failed"
  fi
}

# --- t1 [plan Commands] helm lint + template smoke --------------------------
if wants t1; then
  ensure_deps t1
  helm lint "$CHART" >/dev/null 2>&1 || fail "t1: helm lint $CHART failed"
  helm template rallly "$CHART" >/dev/null 2>&1 || fail "t1: helm template rallly $CHART failed"
  ok "t1: plan Commands smoke — helm lint + template pass"
fi

# --- t2 [C01 AC1] rendered secret: pair validator satisfied -----------------
if wants t2; then
  ensure_deps t2
  helm template rallly "$CHART" --show-only "$SECRET_TPL" >"$TMP/secret.yaml" 2>"$TMP/secret.err" \
    || fail "t2: helm template --show-only $SECRET_TPL failed ($(head -1 "$TMP/secret.err"))"
  # Active keys only: the template carries #SMTP_PWD:/#SMTP_SECURE: comments
  # (and, post-fix, a #SMTP_USER: comment) — those are inert. The contract is
  # that no ACTIVE line declares the key.
  if grep -qE '^[[:space:]]*SMTP_USER:' "$TMP/secret.yaml"; then
    fail "t2: rendered secret still carries an active SMTP_USER key (C01 AC1: image 4.18.0 requires the USER/PWD pair or neither — red until dev comments the line out)"
  fi
  if grep -qE '^[[:space:]]*SMTP_PWD:' "$TMP/secret.yaml"; then
    fail "t2: rendered secret carries an active SMTP_PWD key (C01 AC1: option 1 is unauthenticated — no secret may be added)"
  fi
  grep -qE '^[[:space:]]*SMTP_HOST:[[:space:]]*smtp-relay-mail' "$TMP/secret.yaml" \
    || fail "t2: rendered secret lost SMTP_HOST: smtp-relay-mail (C01 AC1: the internal relay must stay)"
  grep -qE '^[[:space:]]*SMTP_PORT:[[:space:]]*"587"' "$TMP/secret.yaml" \
    || fail "t2: rendered secret lost SMTP_PORT: \"587\" (C01 AC1)"
  grep -qE '^[[:space:]]*SMTP_REJECT_UNAUTHORIZED:[[:space:]]*"false"' "$TMP/secret.yaml" \
    || fail "t2: rendered secret lost SMTP_REJECT_UNAUTHORIZED: \"false\" (C01 AC1)"
  ok "t2: rendered secret carries no SMTP_USER/SMTP_PWD and keeps the relay keys"
fi

# --- t3 [C01 AC3] scoped-diff guard: one sanctioned file under charts/ ------
if wants t3; then
  BASE=$(git merge-base HEAD main 2>/dev/null || git merge-base HEAD origin/main)
  moved=$(git diff --name-only "$BASE" -- charts/ || true)
  untracked=$(git status --porcelain -- charts/ | grep '^??' || true)
  errs=""
  if [ -n "$untracked" ]; then errs="$errs untracked under charts/: $untracked"; fi
  other=$(printf '%s\n' "$moved" | grep -v "^charts/rallly/${SECRET_TPL}$" | grep -v '^$' || true)
  if [ -n "$other" ]; then errs="$errs charts/ files outside the sanctioned one: $other"; fi
  if [ -z "$errs" ]; then
    ok "t3: charts/ diff vs merge-base is empty or exactly $CHART/${SECRET_TPL} (C01 AC3)"
  else
    fail "t3: scoped diff outside the sanctioned file —$errs"
  fi
fi

# --- t4 [C01 Tests] sentinel parity -----------------------------------------
if wants t4; then
  ensure_deps t4
  helm template rallly "$CHART" >"$TMP/full.yaml" 2>/dev/null \
    || fail "t4: helm template rallly $CHART failed"
  # The base render (2026-12-19 plan "Commands" baseline) carries 7
  # OVERRIDE_VIA_CUSTOM_VALUES (the seven bitwardenIds data references). The
  # fix touches no data entry, so the census must hold; a drift means the fix
  # touched secret wiring the plan does not scope.
  cv=$(grep -c 'OVERRIDE_VIA_CUSTOM_VALUES' "$TMP/full.yaml" || true)
  [ "$cv" = "7" ] || fail "t4: OVERRIDE_VIA_CUSTOM_VALUES census is $cv, expected 7 at base (C01 scoping: no bitwardenIds reference may move)"
  # Sentinel kinds: only the two the base render already carries. OVERRIDE_NEEDED
  # would mean an unfilled placeholder slipped into the render. The APPSET
  # count is deliberately NOT pinned — the SMTP_USER leak leaves with the fix,
  # so it legitimately drops 3 -> 2.
  kinds=$(grep -oE 'OVERRIDE_[A-Z_]+' "$TMP/full.yaml" | sort -u | tr '\n' ' ')
  [ "$kinds" = "OVERRIDE_VIA_APPSET OVERRIDE_VIA_CUSTOM_VALUES " ] \
    || fail "t4: sentinel kinds are '${kinds% }', expected only OVERRIDE_VIA_APPSET + OVERRIDE_VIA_CUSTOM_VALUES (no new sentinel may appear)"
  ok "t4: sentinel parity — 7 CUSTOM_VALUES refs, no sentinel kind beyond the pre-existing pair"
fi

printf '%d checks passed\n' "$checks"