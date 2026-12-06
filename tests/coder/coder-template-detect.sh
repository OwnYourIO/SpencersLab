#!/usr/bin/env bash
# C02 behavioral contract, C27-folded to the per-object tags ledger
# (cf-159, D66 ruling 2 / D67 / D74 / D76). scripts/coder-template-detect.sh
# is the changed-template detector the
# .forgejo/workflows/coder-template-push.yaml detect job runs (the
# scripts/forgejo-container-detect.sh house shape, adapted to
# charts/coder/coder-templates/). C27 CUTS THE MARKER on this lane: the
# base is per-object derive-latest over the templates/<name>/<20yy.M.N>
# STATE tags (D74 FORK RULED = A: state-only — template versions stay
# sha-named; coder-template-push.sh's version naming is byte-untouched),
# the walk delegates the grammar/sort/peel/immutability law to
# scripts/forgejo-tag-state.sh (no fork of the law), and the marker arms,
# the tip-only bootstrap and every base= token are dead vocabulary here
# (the AC1 exact-survivor census names this file a NON-survivor). AC trace
# (chunks/C02.md AC2; chunks/C04.md; chunks/C27.md):
# l1[a push fire over a seeded ledger names exactly the objects the tree
#    moved (per-object bases; ungated gated out, out-of-tree ignored; no
#    dead base= token on any channel)]
# l2[a fire whose objects all sit at their derived base names the
#    '["none"]' sentinel (C16 AC5 — never a bare []) with the stderr
#    announce; the script-owned empty-set warning stays RETIRED (OQ12:
#    the step owns the law): no ::warning::, and the exempt-flag +
#    'will push nothing' grep-bans stay]
# l3[a first push (all-zero before) is just another fire: the per-object
#    ledger answers (the tip-only HEAD^..HEAD narrowing is DEAD at C27 —
#    no range to narrow, no announce), lagging in and built-staying]
# l4[an empty EVENT_BEFORE on a REAL push dies non-zero with the fatal
#    message (the die names an accessor anomaly, not a range — it
#    survives the cutover); the no-`|| true`-on-git-diff ban; the event
#    vocabulary is exactly push|workflow_call|workflow_dispatch —
#    workflow_call present, pull_request banned anywhere in the file]
# l5[a dispatch list names exactly the listed gated dirs]
# l6[an ungated name (no main.tf) is excluded, and so is a non-DNS-safe
#    name]
# l7[the no-op ref update (before == sha) and the empty dispatch list
#    stay silent; the script never warns on any channel (the step owns
#    the law, OQ12) — the two empties are correct semantics]
# l8[C07 select grammar: per-item trim, empty-item drop, case-strict
#    all-token, the retired bare-space form drops WITH the announce]
# l9[C07 all arm: full gated set on dispatch AND on a call fire with the
#    per-object walk bypassed (base=all-input); blank IS the walk and
#    answers the seeded-ledger sentinel (D28 — detection bypass, not
#    safety; the dead base=marker token is banned on the blank run)]
# l10[EVERY designed empty path (seeded range/no-op/dispatch triple)
#    answers the '["none"]' sentinel with the stderr announce — never a
#    bare [] — and the script header doc carries the sentinel law
#    (C16 AC5/AC6)]
# l11[the ledger arithmetic EXECUTED on a scratch tree: empty-lineage
#    first-fire include with the tree-fallback announce, per-object bases
#    answering the lagging set exactly, the mint-following clean fire
#    answering the sentinel, the re-cover law, the VERSION-newest base
#    against the lexical trap (2026.9.1 lex-largest vs 2026.11.2 newest),
#    and the unpeelable entry dying LOUD naming the template
#    (D66/D67/D69; the d19 teeth on the ledger)]
# l12[the dead marker vocabulary is banned in the script (MARKER_SHA,
#    marker, tip-only, ci/last-built, base=before/marker/tip-only,
#    HEAD^..HEAD) and the delegation is WIRED (the tag-state helper is
#    called, the templates/ state namespace is named) — AC1 census pin]
# l13[the OTHER half of the unreadable-ledger law (C27 r1 minor 1): d19 is
#    the entry the helper refuses to PEEL, l13 is a base `latest` DOES answer
#    but the path-scoped diff cannot read (the base commit's tree object is
#    gone — the shallow/damaged-store class the fetch-depth: 0 law exists to
#    prevent). rc must be non-zero, stdout must carry NO JSON, stderr must be
#    loud. The walk's own comment already promises this ("a base that fails to
#    resolve must fail the job, not read as unchanged"); the ruled shape is the
#    containers lane's standalone assignment (forgejo-container-detect.sh:93,
#    dies at git's 128), because a command substitution inside a `[ -n … ]`
#    test hands its status to the TEST and the diff's 128 vanishes]
# d18[the channel identities on the ledger-era bytes: the push die (a),
#    the all-zero fire answering the ledger SILENTLY (b — the narrowing
#    announce is dead), the lagging fire (c), the minted clean fire
#    answering the sentinel byte-exact (d), the named dispatch byte-
#    silent (e1), the all-ungated dispatch as the recorded deviation
#    (e2), and the call fan reading the same ledger (f)]
# d19[a grammar-valid ledger entry that does not peel (a blob) exits
#    non-zero with NO JSON on stdout and names the template — the
#    unreadable-ledger die-LOUD reborn on the ledger (d19's old subject,
#    the unreachable marker, died with the marker)]
# d22[a REAL push + empty before STILL DIES (naming before) — the die
#    stayed scoped to real pushes while every range arm became per-object]
# d17/d20/d21 are RETIRED at C27 (marker==sha, the marker-fed call, the
# tip-only bootstrap — ids burned, never renumbered; l11/l3 are their
# ledger-era successors).
#
# The legs run against a synthetic git tree with the standard layout this
# file builds (the cf-139 C07 "detect A/B on real history" shape):
#   c0: kubernetes + kubernetes-hardened templates (main.tf each), an
#       `ungated` dir (a README, no main.tf), charts/coder/Chart.yaml
#   c1: touches both templates + the ungated dir + Chart.yaml
#   c2: touches Chart.yaml only
# (l3/d18's tip tree: a base commit + one tip commit touching one
# template.) Seeds use raw git tags in the templates/<name>/<20yy.M.N>
# grammar; ascending versions per leg (derive-latest is version-sorted,
# so each leg's seed wins deterministically and legs stay order-stable).
#
# Designed-RED at authoring, MEASURED per leg on the marker-era tree (the
# suite fail-fasts, so the map is a per-leg run): l1, l2 (the base= echo
# the old script prints is now banned vocabulary), l3 (the tip-only
# narrowing + announce pinned DEAD), l9 (the marker-chain call + dead
# token), l11, l12 (ledger arithmetic + the vocabulary sweep — the
# marker-era script has neither), d18, d19 (the ledger-era channel bytes
# and the unreadable-ledger posture). GREEN on both shapes: l4..l8, l10,
# d22 — the die, the dispatch grammar, the gates and the sentinel scope
# are era-stable laws that must not flinch at the fold. Against the
# ledger-era reference shape all 15 legs passed (measured: 15 ok at the
# C27 fold).
# C27 r1 REPAIR fold: l13 is the new leg (the minor the r1 review measured —
# an unresolvable per-object base answering rc 0 with the template dropped).
# It is DESIGNED-RED on the dev-landed tree (HEAD c03728790: rc 0, stdout
# '["beta"]') and GREEN on the standalone-assignment shape, proven by running
# it against a mutated copy of the detector — so the leg is not vacuous.
#
# Run from the repo root:
#   bash tests/coder/coder-template-detect.sh          # l1..l13, d18/d19/d22
#   bash tests/coder/coder-template-detect.sh l11     # subset
# Env: CODER_DETECT_ROOT (point at a pre-built synthetic tree with the
# standard layout above — the fanout-runbook FANOUT_ROOT green-shape
# convention; the default builds its own under /tmp/opencode; leg seeds
# are additive tags, guarded so a reused root stays idempotent).
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
SCRIPT="$ROOT/scripts/coder-template-detect.sh"

checks=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

ok() {
  checks=$((checks + 1))
  printf 'ok: %s\n' "$1"
}

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 13); do WANT["l$i"]=1; done
  for d in 18 19 22; do WANT["d$d"]=1; done
else
  for a in "$@"; do
    case "$a" in
      d17|d20|d21)
        printf 'FAIL: %s is RETIRED at cf-159 C27 — its subject died with the marker (the marker==sha quiet re-run, the marker-fed call, the tip-only bootstrap); the id stays retired, never renumbered. Ledger-era successors: l3, l11 and the re-aimed d-series.\n' "$a" >&2
        exit 2 ;;
      l1[123]|l10|l[1-9]|d1[89]|d22) WANT["$a"]=1 ;;
      *) fail "unknown leg id '$a' (expected l1..l13 or d18/d19/d22 — d17/d20/d21 retired at C27)" ;;
    esac
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

[ -f "$SCRIPT" ] ||
  fail "$SCRIPT does not exist (designed-red: C02's detect script is not implemented)"

OWN_WORK=1
TIP=""
if [ -n "${CODER_DETECT_ROOT:-}" ]; then
  WORK="$CODER_DETECT_ROOT"
  OWN_WORK=0
else
  WORK="$(mktemp -d /tmp/opencode/coder-template-detect.XXXXXX)"
fi
cleanup() {
  if [ "$OWN_WORK" = 1 ]; then rm -rf "$WORK"; fi
  if [ -n "$TIP" ]; then rm -rf "$TIP"; fi
}
trap cleanup EXIT

commit() { # $1 repo, $2.. = message
  local repo="$1"
  shift
  git -C "$repo" -c user.name=t -c user.email=t@e.st commit -qm "$@"
}

build_tree() { # $1 repo — the standard layout (see the header)
  local repo="$1"
  git -C "$repo" init -q
  mkdir -p "$repo/charts/coder/coder-templates/kubernetes" \
           "$repo/charts/coder/coder-templates/kubernetes-hardened" \
           "$repo/charts/coder/coder-templates/ungated"
  echo 'terraform' > "$repo/charts/coder/coder-templates/kubernetes/main.tf"
  echo 'terraform' > "$repo/charts/coder/coder-templates/kubernetes-hardened/main.tf"
  echo 'not a template' > "$repo/charts/coder/coder-templates/ungated/README.md"
  echo 'chart' > "$repo/charts/coder/Chart.yaml"
  git -C "$repo" add -A
  commit "$repo" c0
  echo 'terraform c1' >> "$repo/charts/coder/coder-templates/kubernetes/main.tf"
  echo 'terraform c1' >> "$repo/charts/coder/coder-templates/kubernetes-hardened/main.tf"
  echo 'untouched' >> "$repo/charts/coder/coder-templates/ungated/README.md"
  echo 'chart c1' >> "$repo/charts/coder/Chart.yaml"
  git -C "$repo" add -A
  commit "$repo" c1
  echo 'chart c2' >> "$repo/charts/coder/Chart.yaml"
  git -C "$repo" add -A
  commit "$repo" c2
}

if [ "$OWN_WORK" = 1 ]; then
  build_tree "$WORK"
fi

RC=0
run_detect_in() { # $1 = the git root to run in, $2.. = env VAR=val pairs
  local dir="$1"
  shift
  if ( cd "$dir" && env "$@" bash "$SCRIPT" detect ) >"$dir/.out" 2>"$dir/.err"; then
    RC=0
  else
    RC=$?
  fi
  OUT="$(cat "$dir/.out")"
  ERR="$(cat "$dir/.err")"
}
run_detect() { run_detect_in "$WORK" "$@"; }

sha_of() { git -C "$WORK" rev-parse "$1"; }

seed_tag() { # <name> <version> <sha> — idempotent templates/<name>/<ver> seed
  local n="$1" v="$2" sh="$3"
  git -C "$WORK" rev-parse -q --verify "refs/tags/templates/$n/$v" >/dev/null ||
    git -C "$WORK" tag "templates/$n/$v" "$sh" ||
    fail "harness: could not seed templates/$n/$v"
}

no_dead_tokens() { # <label> — the C27 dead base= vocabulary must not surface
  if printf '%s\n' "$ERR" | grep -qE 'base=(marker|tip-only|before)|tip-only|ci/last-built|MARKER_SHA'; then
    fail "$1: the stderr carries dead marker-era vocabulary — C27 cut this lane to the per-object ledger and the base-source tokens died with it ($ERR)"
  fi
}

# --- l1: a push range names exactly the changed gated dirs (AC2 re-pin) ---
if want l1; then
  seed_tag kubernetes 2026.11.1 "$(sha_of HEAD~2)"
  seed_tag kubernetes-hardened 2026.11.1 "$(sha_of HEAD~2)"
  run_detect EVENT_NAME=push EVENT_BEFORE="$(sha_of HEAD~2)" SHA="$(sha_of HEAD~1)"
  [ "$RC" -eq 0 ] ||
    fail "l1: the detector exited $RC on the seeded-ledger fire"
  [ "$OUT" = '["kubernetes","kubernetes-hardened"]' ] ||
    fail "l1: the seeded fire printed '$OUT', expected both templates — the bases sit at c0 and the tree moved BOTH at c1: per-object bases, the same byte answer the payload range gave, its meaning re-founded (the ungated dir stays gated out)"
  printf '%s\n' "$ERR" | grep -q 'tree fallback' &&
    fail "l1: a seeded ledger still answered the tree fallback — derive-latest must find the 2026.11.1 entries"
  no_dead_tokens "l1"
  ok "l1: a fire over a seeded ledger names exactly the objects the tree moved (per-object bases; ungated gated out, out-of-tree paths ignored; no fallback announce, no dead base= token)"
fi

# --- l2: an unrelated path change names the sentinel and stays silent (C16 AC5) ---
if want l2; then
  if grep -q 'exempt' "$SCRIPT"; then
    fail "l2: the 'exempt' flag survives in $SCRIPT — the script-owned exemption arithmetic is RETIRED with the warning (OQ12: a flag that classifies empties the step owns is a second law)"
  fi
  if grep -qF 'will push nothing' "$SCRIPT"; then
    fail "l2: the retired warning text 'will push nothing' survives in $SCRIPT — the script-owned empty-set warning print is RETIRED (OQ12; the step's warning is where a green run that pushed nothing is read)"
  fi
  seed_tag kubernetes 2026.11.2 "$(sha_of HEAD~1)"
  seed_tag kubernetes-hardened 2026.11.2 "$(sha_of HEAD~1)"
  run_detect EVENT_NAME=push EVENT_BEFORE="$(sha_of HEAD~1)" SHA="$(sha_of HEAD)"
  [ "$RC" -eq 0 ] || fail "l2: the detector exited $RC on the seeded-clean fire"
  [ "$OUT" = '["none"]' ] ||
    fail "l2: the seeded-clean fire printed '$OUT', expected the '[\"none\"]' sentinel — every template sits at its derived base (2026.11.2 at c1, c1..HEAD moved only Chart.yaml): the sentinel is the LEDGER's verdict now, and it stays a real matrix cell (C16 AC5)"
  printf '%s\n' "$ERR" | grep -q 'sentinel' ||
    fail "l2: the ledger-clean answer reached stdout without the stderr sentinel announce (C16 AC5: the sentinel must be self-explaining in the job log)"
  if printf '%s\n' "$ERR" | grep -q '::warning::'; then
    fail "l2: the script still warns on the empty set — the script-owned empty-set warning is RETIRED (OQ12: one law governs; a green run that pushed nothing is read from the STEP's warning, not the script's)"
  fi
  no_dead_tokens "l2"
  ok "l2: a fire whose objects all sit at their derived base names the '[\"none\"]' sentinel (C16 AC5 — never a bare []) with the stderr announce, and the script stays warning-free (the step owns the law, OQ12 — the exempt flag + the 'will push nothing' warning stay grep-banned); no dead base= token (C27)"
fi

# --- l3: a first push narrows tip-only and says so (AC2 re-pin) ----------
if want l3; then
  TIP="$(mktemp -d /tmp/opencode/coder-template-detect-tip.XXXXXX)"
  git -C "$TIP" init -q
  mkdir -p "$TIP/charts/coder/coder-templates/kubernetes" \
           "$TIP/charts/coder/coder-templates/kubernetes-hardened"
  echo 'terraform' > "$TIP/charts/coder/coder-templates/kubernetes/main.tf"
  echo 'terraform' > "$TIP/charts/coder/coder-templates/kubernetes-hardened/main.tf"
  git -C "$TIP" add -A
  commit "$TIP" base
  echo 'terraform tip' > "$TIP/charts/coder/coder-templates/kubernetes/main.tf"
  git -C "$TIP" add -A
  commit "$TIP" tip
  tip_head="$(git -C "$TIP" rev-parse HEAD)"
  tip_base="$(git -C "$TIP" rev-parse HEAD~1)"
  # C27 re-aim: the tip-only HEAD^..HEAD narrowing is DEAD — an all-zero
  # before is just another fire and the per-object ledger answers. Seeding
  # kubernetes at the base commit and kubernetes-hardened at the tip makes
  # the answer DISCRIMINATE: a tip-only range could not tell these two
  # objects apart (both sit at HEAD^..HEAD), per-object bases tell them
  # apart exactly — the lagging one in, the built one out.
  git -C "$TIP" tag templates/kubernetes/2026.11.1 "$tip_base" \
    && git -C "$TIP" tag templates/kubernetes-hardened/2026.11.1 "$tip_head" \
    || fail "l3: harness could not seed the tip tree"
  run_detect_in "$TIP" EVENT_NAME=push EVENT_BEFORE=0000000000000000000000000000000000000000 SHA="$tip_head"
  [ "$RC" -eq 0 ] || fail "l3: the detector exited $RC on a first push (all-zero before)"
  [ "$OUT" = '["kubernetes"]' ] ||
    fail "l3: the all-zero fire over the seeded tip tree printed '$OUT', expected [\"kubernetes\"] — kubernetes lags its 2026.11.1 base (the tip moved it) and enters; kubernetes-hardened sits at its base (tagged at the tip) and stays out. The old tip-only narrowing answered the same bytes by SKIPPING the base commit — this answer comes from per-object bases, and there is no range to announce"
  if printf '%s\n' "$ERR" | grep -q '::warning::'; then
    fail "l3: the all-zero fire warned — the narrowing announce died with the tip-only narrowing at C27 (the ledger needs no apology: nothing was skipped)"
  fi
  no_dead_tokens "l3"
  ok "l3: a first push (all-zero before) is just another fire — the per-object ledger answers the lagging template exactly (the tip-only HEAD^..HEAD narrowing and its announce are DEAD at C27)"
fi

# --- l4: an empty EVENT_BEFORE on a real push dies non-zero (AC2 re-pin) --
if want l4; then
  b="$(sha_of HEAD)"
  run_detect EVENT_NAME=push EVENT_BEFORE="" SHA="$b"
  [ "$RC" -ne 0 ] ||
    fail "l4: an empty EVENT_BEFORE on a real push exited 0 — no push payload sends an empty before, so its arrival names a broken accessor, not a first push; the die survives the C27 cutover because it never named a range (the call arms answer the per-object ledger without any payload — d18f)"
  printf '%s\n' "$ERR" | grep -qiE 'before|empty' ||
    fail "l4: the fatal message names neither 'before' nor 'empty' — a red detection must be diagnosable from the job log alone"
  if grep -qE 'git diff.*\|\| *true' "$SCRIPT"; then
    fail "l4: a git diff call in $SCRIPT carries '|| true' — a range that fails to resolve must fail the job, not be reported as 'nothing changed'"
  fi
  if ! grep -q 'workflow_call' "$SCRIPT"; then
    fail "l4: the script's event vocabulary carries no 'workflow_call' — the C15 call arm is law (a called run carries no push payload; the per-object ledger answers it, d18f/l11)"
  fi
  if grep -q 'pull_request' "$SCRIPT"; then
    fail "l4: 'pull_request' appears in $SCRIPT — the vocabulary is exactly push|workflow_call|workflow_dispatch (no PR arm, the OQ2 ruling: fork heads carry empty secrets and a PR would mint an active version)"
  fi
  ok "l4: an empty EVENT_BEFORE on a real push dies non-zero with the fatal message (the die scoped to real pushes); no '|| true' on the git diff call; the vocabulary is push|workflow_call|workflow_dispatch (workflow_call present, pull_request banned)"
fi

# --- l5: a dispatch list names exactly the listed gated dirs (AC2) ---------
if want l5; then
  run_detect EVENT_NAME=workflow_dispatch SELECT='kubernetes, kubernetes-hardened'
  [ "$RC" -eq 0 ] || fail "l5: the detector exited $RC on a named dispatch list"
  [ "$OUT" = '["kubernetes","kubernetes-hardened"]' ] ||
    fail "l5: the dispatch list printed '$OUT', expected the sorted array of exactly the two named gated dirs"
  ok "l5: a dispatch list names exactly the listed gated dirs"
fi

# --- l6: ungated + non-DNS-safe names are excluded (AC2) -------------------
if want l6; then
  run_detect EVENT_NAME=workflow_dispatch SELECT='kubernetes,ungated'
  [ "$RC" -eq 0 ] || fail "l6: the detector exited $RC on a dispatch list with an ungated name"
  [ "$OUT" = '["kubernetes"]' ] ||
    fail "l6: a named dir without a main.tf printed '$OUT', expected [\"kubernetes\"] — a name in a free-text input is not a promise that a pushable template exists"
  run_detect EVENT_NAME=workflow_dispatch SELECT='kubernetes,Bad_Name'
  [ "$RC" -eq 0 ] || fail "l6: the detector exited $RC on a dispatch list with a non-DNS-safe name"
  [ "$OUT" = '["kubernetes"]' ] ||
    fail "l6: a non-DNS-safe name printed '$OUT', expected [\"kubernetes\"] — the DNS-safe gate applies to dispatch lists too (a bad name would be a bad --directory target)"
  ok "l6: ungated (no main.tf) and non-DNS-safe names are excluded from dispatch lists"
fi

# --- l7: the two no-op empties stay silent (AC2 re-pin) -------------------
# The script never warns on any channel (OQ12: the step owns the warning
# law — the script's stderr is the narrowing announces + the range/base
# echo only). These two empties are correct semantics — a no-op ref
# update, an empty dispatch list that names nothing (its own intent) —
# read as such by the step, not exempted by a script flag.
if want l7; then
  a="$(sha_of HEAD~1)"
  run_detect EVENT_NAME=push EVENT_BEFORE="$a" SHA="$a"
  [ "$RC" -eq 0 ] || fail "l7: the detector exited $RC on a no-op ref update (before == sha)"
  [ "$OUT" = '["none"]' ] || fail "l7: the no-op ref update printed '$OUT', expected the sentinel [\"none\"] (C16 AC5: the empty answer is a real matrix cell on every arm)"
  printf '%s\n' "$ERR" | grep -q 'sentinel' || fail "l7: the no-op empty carried no stderr sentinel announce (C16 AC5)"
  if printf '%s\n' "$ERR" | grep -q '::warning::'; then
    fail "l7: a no-op ref update (before == sha) warned — its empty range is correct semantics and stays silent (the step owns the law, OQ12: the script never warns)"
  fi
  run_detect EVENT_NAME=workflow_dispatch SELECT=''
  [ "$RC" -eq 0 ] || fail "l7: the detector exited $RC on an empty dispatch list"
  [ "$OUT" = '["none"]' ] || fail "l7: an empty dispatch list printed '$OUT', expected the sentinel [\"none\"] (C16 AC5: dispatch-empty included — no arm may emit a bare [])"
  printf '%s\n' "$ERR" | grep -q 'sentinel' || fail "l7: the empty dispatch list carried no stderr sentinel announce (C16 AC5)"
  if printf '%s\n' "$ERR" | grep -q '::warning::'; then
    fail "l7: an empty dispatch list warned — it is its own no-op intent (an empty list pushes nothing) and stays silent (the step owns the law, OQ12: the script never warns)"
  fi
  ok "l7: the no-op ref update (before == sha) and the empty dispatch list answer the '[\"none\"]' sentinel with the stderr announce and stay warning-free — the script never warns on any channel (the step owns the law, OQ12); the empties are correct semantics, not script exemptions (C16 AC5)"
fi

# --- l8: the C07 select grammar — trim, case-strict all, retired space form ------
# D21: comma-split + per-item [[:space:]] trim; empty items dropped; the
# all-token is exact lowercase (ALL is an ITEM and drops); the historical
# bare-space-separated dispatch form RETIRES — its items arrive as single
# invalid names and drop LOUD, never silent.
if want l8; then
  run_detect EVENT_NAME=workflow_dispatch SELECT=' kubernetes , kubernetes-hardened '
  [ "$RC" -eq 0 ] || fail "l8: the padded comma list exited $RC — trim must not break the list arm"
  [ "$OUT" = '["kubernetes","kubernetes-hardened"]' ] \
    || fail "l8: the padded list printed '$OUT', expected both items — per-item [[:space:]] trim is the owner sentence (D18 part 3 / D21)"
  run_detect EVENT_NAME=workflow_dispatch SELECT='kubernetes,'
  [ "$OUT" = '["kubernetes"]' ] \
    || fail "l8: the trailing-comma list printed '$OUT', expected [\"kubernetes\"] — empty items drop, they are not names"
  run_detect EVENT_NAME=workflow_dispatch SELECT=ALL
  [ "$OUT" = '["none"]' ] \
    || fail "l8: ALL printed '$OUT' — the all-token is CASE-STRICT (one normalization rule, hand-typed once); ALL reads as an invalid item; the all-dropped answer is the C16 sentinel [\"none\"], never bare []"
  printf '%s\n' "$ERR" | grep -q 'ALL' \
    || fail "l8: ALL dropped silently — drops announce by name (D21)"
  printf '%s\n' "$ERR" | grep -q 'sentinel' \
    || fail "l8: the all-dropped empty carried no stderr sentinel announce (C16 AC5)"
  run_detect EVENT_NAME=workflow_dispatch SELECT='kubernetes kubernetes-hardened'
  [ "$OUT" = '["none"]' ] \
    || fail "l8: the bare-space form printed '$OUT' — the space-separated dispatch form RETIRES with the comma-split (its single item is an invalid name); the all-dropped answer is the C16 sentinel [\"none\"]"
  printf '%s\n' "$ERR" | grep -q 'kubernetes' \
    || fail "l8: the retired space-form item was dropped silently — D21: the retirement is announced, never silent"
  printf '%s\n' "$ERR" | grep -q 'sentinel' \
    || fail "l8: the space-form all-dropped empty carried no stderr sentinel announce (C16 AC5)"
  ok "l8: executed trim, empty-item drop, case-strict all-token (ALL announces), and the retired bare-space form drops WITH the announce — both all-dropped answers are the C16 sentinel with the stderr announce (C07 AC5, D21 on this carrier; C16 AC5)"
fi

# --- l9: all = the full gated set, marker DIFF bypassed (D21/D28) -----------------
if want l9; then
  # dispatch all: the full template set, independent of any range.
  run_detect EVENT_NAME=workflow_dispatch SELECT=all
  [ "$RC" -eq 0 ] && [ "$OUT" = '["kubernetes","kubernetes-hardened"]' ] \
    || fail "l9: SELECT=all on dispatch exited $RC printing '$OUT', expected the full gated set (ungated has no main.tf — the gate still applies to all)"
  printf '%s\n' "$ERR" | grep -qF 'base=all-input' \
    || fail "l9: the all arm carries no base=all-input announce (D21: the winning arm names itself)"
  # C27 re-aim: the call fire over the seeded ledger (bases at c1, tip c2 is
  # Chart-only) answers the sentinel via the per-object WALK; all answers
  # the FULL set — the WALK is bypassed (D28: the input is a detection
  # bypass, never a safety bypass — no state write lives here). The blank
  # run must carry NO dead base= token: the walk has nothing single to name.
  b="$(sha_of HEAD~1)"
  c="$(sha_of HEAD)"
  run_detect EVENT_NAME=workflow_call EVENT_BEFORE= SHA="$c" SELECT=
  [ "$RC" -eq 0 ] && [ "$OUT" = '["none"]' ] \
    || fail "l9: blank SELECT on the seeded call fire exited $RC printing '$OUT' — blank IS the per-object walk and every template sits at its c1 base (the Chart-only tip move proves the walk, not a marker)"
  no_dead_tokens "l9: blank call fire"
  run_detect EVENT_NAME=workflow_call EVENT_BEFORE= SHA="$c" SELECT=all
  [ "$RC" -eq 0 ] && [ "$OUT" = '["kubernetes","kubernetes-hardened"]' ] \
    || fail "l9: SELECT=all on the same fire exited $RC printing '$OUT', expected the full set with the per-object walk bypassed (the all/blank split IS the bypass law)"
  printf '%s\n' "$ERR" | grep -qF 'base=all-input' \
    || fail "l9: the all arm carries no base=all-input token — it must read distinctly from the walk (the one base= token that survives C27 names the input, not a state ref)"
  ok "l9: all = the full gated set on both lanes (dispatch + call fire with the per-object walk bypassed, base=all-input named), blank IS the walk and answers the seeded-ledger sentinel with no dead base= token (C07 AC5, D28 obeyed; C27 re-aim)"
fi

# --- l10: EVERY empty path prints the sentinel, never a bare [] (C16 AC5) ----
# The sentinel law as one executable battery over the seven designed empty
# shapes (C27 re-key: the per-object walk replaced the marker arms — seeded
# range, push no-op, call fan on seeded bases, dispatch empty/all-dropped
# triple). Each: stdout EXACTLY the sentinel cell, stderr names it. No
# arm may answer a bare [] — that is the zero-cell matrix shape that left the
# wrappers blocked on #433/#434 (D52).
if want l10; then
  _sent() { # <label> <env pairs...>
    local label="$1"; shift
    run_detect "$@"
    [ "$RC" -eq 0 ] || fail "l10: $label exited $RC — an empty resolution is exit 0, never a die"
    [ "$OUT" = '["none"]' ] ||
      fail "l10: $label printed '$OUT', expected the sentinel '[\"none\"]' — a bare [] feeds fromJSON a zero-cell matrix (D52: the shape whose wrapper never closed, #433/#434)"
    printf '%s\n' "$ERR" | grep -q 'sentinel' ||
      fail "l10: $label emitted the sentinel without the stderr announce — the sentinel must be self-explaining (C16 AC5)"
  }
  # C27 re-key: the three marker-shaped empties are gone (the marker is
  # dead); the call fan's ledger-clean fire joins. The battery is the six
  # shapes the ledger era actually produces.
  _c1="$(sha_of HEAD~1)"; _c2="$(sha_of HEAD)"
  _sent 'ledger-clean push range'  EVENT_NAME=push EVENT_BEFORE="$_c1" SHA="$_c2"
  _sent 'push no-op before==sha'  EVENT_NAME=push EVENT_BEFORE="$_c1" SHA="$_c1"
  _sent 'call fan on seeded bases' EVENT_NAME=workflow_call EVENT_BEFORE= SHA="$_c2"
  _sent 'empty dispatch list'     EVENT_NAME=workflow_dispatch SELECT=
  _sent 'all-ungated dispatch'    EVENT_NAME=workflow_dispatch SELECT='ungated'
  _sent 'ALL-token dispatch'      EVENT_NAME=workflow_dispatch SELECT=ALL
  _sent 'space-form dispatch'     EVENT_NAME=workflow_dispatch SELECT='kubernetes kubernetes-hardened'
  head -n 30 "$SCRIPT" | grep -qi 'sentinel' ||
    fail "l10: the script header doc never states the sentinel law — C16-6: the output contract sentence ('an empty set is answered by the [\"none\"] sentinel cell') belongs where a reader of the script learns the contract"
  ok "l10: all seven designed empty paths answer the '[\"none\"]' sentinel with the stderr announce (executed), no arm ever emits a bare [], and the header doc carries the sentinel law (C16 AC5/AC6, C16-6; C27 re-key)"
fi


# --- d18: the channel identities on the ledger-era bytes (C27 re-aim) ----
# C02 pinned these channels byte-for-byte against the marker-era script;
# C27 re-pins the channel STRUCTURE on the ledger-era bytes: every channel
# keeps its stdout/exit identity, the stderr loses the dead announce
# vocabulary (no range echo, no narrowing warning on the walk arms — the
# walk is silent unless it announces a fallback or the sentinel). The
# dispatch channels are untouched by the cutover and keep their C02 bytes,
# including the recorded deviation (e2: the OQ12 silence).
if want d18; then
  D18TIP="$(mktemp -d /tmp/opencode/coder-template-detect-d18tip.XXXXXX)"
  git -C "$D18TIP" init -q
  mkdir -p "$D18TIP/charts/coder/coder-templates/kubernetes" \
           "$D18TIP/charts/coder/coder-templates/kubernetes-hardened"
  echo 'terraform' > "$D18TIP/charts/coder/coder-templates/kubernetes/main.tf"
  echo 'terraform' > "$D18TIP/charts/coder/coder-templates/kubernetes-hardened/main.tf"
  git -C "$D18TIP" add -A
  commit "$D18TIP" base
  echo 'terraform tip' > "$D18TIP/charts/coder/coder-templates/kubernetes/main.tf"
  git -C "$D18TIP" add -A
  commit "$D18TIP" tip
  tip_head="$(git -C "$D18TIP" rev-parse HEAD)"
  tip_base="$(git -C "$D18TIP" rev-parse HEAD~1)"

  # (a) the die on a real push — the C02 bytes carried byte-for-byte
  # through the cutover (the die never named a range, so it survives).
  run_detect EVENT_NAME=push EVENT_BEFORE= SHA="$(sha_of HEAD)"
  [ "$RC" -ne 0 ] || fail "d18a: a real push with an empty before exited 0 — the die is carried: no push payload sends an empty before (its arrival is an accessor anomaly, not a first push)"
  [ -z "$OUT" ] || fail "d18a: the die channel printed stdout '$OUT' — a die must print no JSON (the run is red, the verdict is the fatal message)"
  [ "$ERR" = 'coder-template-detect: push arm: EVENT_BEFORE is empty, which no push payload sends' ] ||
    fail "d18a: the die channel stderr is not the C02 fatal byte-for-byte — got: $(printf '%s' "$ERR" | tr '\n' '|')"

  # (b) the all-zero first push over the SEEDED tip tree: the ledger
  # answers, SILENTLY — kubernetes lags its base (the tip moved it),
  # kubernetes-hardened sits at its base. The narrowing announce and the
  # range echo are dead vocabulary: stderr is empty.
  git -C "$D18TIP" tag templates/kubernetes/2026.11.1 "$tip_base" \
    && git -C "$D18TIP" tag templates/kubernetes-hardened/2026.11.1 "$tip_head" \
    || fail "d18: harness could not seed the tip tree"
  run_detect_in "$D18TIP" EVENT_NAME=push EVENT_BEFORE=0000000000000000000000000000000000000000 SHA="$tip_head"
  [ "$RC" -eq 0 ] || fail "d18b: the all-zero first push exited $RC"
  [ "$OUT" = '["kubernetes"]' ] || fail "d18b: the all-zero fire printed '$OUT', expected [\"kubernetes\"] — the lagging template in, the built one out (per-object bases; the old tip-only narrowing reached the same bytes by skipping the base commit — re-founded meaning)"
  [ -z "$ERR" ] || fail "d18b: the all-zero channel printed stderr '$(printf '%s' "$ERR" | tr '\n' '|')' — the walk is SILENT on a non-empty answer: the narrowing announce + range echo died at C27"

  # (c) the same endpoints as a real before..sha fire: identical bytes —
  # the payload shape does not reach the answer anymore.
  run_detect_in "$D18TIP" EVENT_NAME=push EVENT_BEFORE="$tip_base" SHA="$tip_head"
  [ "$RC" -eq 0 ] || fail "d18c: the real-endpoint fire exited $RC"
  [ "$OUT" = '["kubernetes"]' ] && [ -z "$ERR" ] ||
    fail "d18c: the real-endpoint fire printed stdout '$OUT' stderr '$(printf '%s' "$ERR" | tr '\n' '|')' — expected the all-zero twin byte-for-byte (one walk, every payload shape)"

  # (d) the green fan mints kubernetes at the tip — the next fire answers
  # the sentinel with EXACTLY the C16 announce line (the one stderr line
  # the walk keeps), warning-free (OQ12).
  git -C "$D18TIP" tag templates/kubernetes/2026.11.2 "$tip_head" || fail "d18: harness could not mint kubernetes"
  run_detect_in "$D18TIP" EVENT_NAME=push EVENT_BEFORE="$tip_head" SHA="$tip_head"
  [ "$RC" -eq 0 ] || fail "d18d: the minted-clean fire exited $RC"
  [ "$OUT" = '["none"]' ] || fail "d18d: the minted-clean fire printed '$OUT', expected the C16 sentinel [\"none\"]"
  [ "$ERR" = 'detect: changed set empty — sentinel cell "none" emitted' ] ||
    fail "d18d: the minted-clean stderr is not byte-for-byte the C16 sentinel announce (the walk's only kept line) — got: $(printf '%s' "$ERR" | tr '\n' '|')"

  # (e1) the named dispatch channel — byte-identical to C02 (a non-empty
  # result never warned in C02 either; the dispatch arm echoes nothing)
  run_detect EVENT_NAME=workflow_dispatch SELECT='kubernetes, kubernetes-hardened' 
  [ "$RC" -eq 0 ] || fail "d18e: the named dispatch list (marker empty) exited $RC"
  [ "$OUT" = '["kubernetes","kubernetes-hardened"]' ] || fail "d18e: the named dispatch list printed '$OUT', expected the C02 byte-frozen array"
  [ -z "$ERR" ] || fail "d18e: the named dispatch channel printed stderr '$(printf '%s' "$ERR" | tr '\n' '|')' — the dispatch arm echoes nothing on either side (a non-empty result never warned in C02 either)"

  # (e2) the all-ungated dispatch channel — the RETIRED C02 divergence:
  # C02 warned, C04 stays silent (OQ12: the step owns the law; the
  # dispatch no-op is exempt wholesale). Not byte-identical to C02 — the
  # recorded deviation; the silence is the pin.
  run_detect EVENT_NAME=workflow_dispatch SELECT='ungated' 
  [ "$RC" -eq 0 ] || fail "d18e2: the all-ungated dispatch list (marker empty) exited $RC"
  [ "$OUT" = '["none"]' ] || fail "d18e2: the all-ungated dispatch list printed '$OUT', expected the C16 sentinel [\"none\"] (the named dir has no main.tf; the emptied answer is the sentinel, never bare [])"
  [ "$(printf '%s\n' "$ERR" | tail -n1)" = 'detect: changed set empty — sentinel cell "none" emitted' ] ||
    fail "d18e2: the last stderr line is not the byte-exact C16 sentinel announce (the dispatch arm echoes only its drop announces, then the sentinel line last — nothing else) — got: $(printf '%s' "$ERR" | tr '\n' '|')"
  if printf '%s\n' "$ERR" | grep -q '::warning::'; then
    fail "d18e2: the all-ungated dispatch channel warned — the C02 all-ungated-dispatch warning is RETIRED (OQ12: the step owns the law; the dispatch no-op is exempt wholesale). This channel is the recorded deviation from C02 byte-identity: the announce is the only stderr line, never a warning"
  fi

  # (f) the call fan reads the SAME ledger: minted-clean answers the
  # sentinel with the same single announce line (the die never fires here
  # — a called run carries no push payload by design).
  run_detect_in "$D18TIP" EVENT_NAME=workflow_call EVENT_BEFORE= SHA="$tip_head"
  [ "$RC" -eq 0 ] || fail "d18f: the called fan exited $RC — the empty before is EXPECTED on a call and the die must not fire (it is scoped to real pushes)"
  [ "$OUT" = '["none"]' ] || fail "d18f: the called fan after the mint printed '$OUT', expected the sentinel [\"none\"] — the ledger verdict, not a bootstrap range"
  [ "$ERR" = 'detect: changed set empty — sentinel cell "none" emitted' ] ||
    fail "d18f: the called fan stderr is not byte-for-byte the sentinel announce — got: $(printf '%s' "$ERR" | tr '\n' '|')"
  rm -rf "$D18TIP"
  ok "d18: the ledger-era channel identities hold — the die keeps its C02 bytes (a); the all-zero and real-endpoint fires answer the ledger byte-identically and SILENTLY (b/c — the narrowing announce and range echo are dead); the minted-clean fire answers the sentinel with exactly the C16 announce (d); the named dispatch stays byte-frozen (e1) and the all-ungated dispatch keeps the recorded OQ12 silence (e2); the call fan reads the same ledger (f)"
fi

# --- d19: an unreadable ledger entry dies LOUD, naming the template -----
# The old subject (an unreachable MARKER_SHA propagating git 128) died
# with the marker; the d19 id survives re-aimed at its LAW: an entry the
# helper cannot peel must red the run, never read as "unchanged".
if want d19; then
  D19T="$(mktemp -d /tmp/opencode/coder-template-detect-d19.XXXXXX)"
  git -C "$D19T" init -q
  mkdir -p "$D19T/charts/coder/coder-templates/kubernetes"
  echo 'terraform' > "$D19T/charts/coder/coder-templates/kubernetes/main.tf"
  git -C "$D19T" add -A
  commit "$D19T" base
  blob="$(git -C "$D19T" hash-object -w --stdin <<< 'not a commit')"
  git -C "$D19T" tag templates/kubernetes/2026.11.1 "$blob"
  run_detect_in "$D19T" EVENT_NAME=workflow_call EVENT_BEFORE=
  [ "$RC" -ne 0 ] ||
    fail "d19: a grammar-valid ledger entry peeling to a blob exited 0 (answer '$OUT') — the unreadable entry must red the run; reading it as unchanged silently skips the build (the die-LOUD law reborn on the ledger)"
  [ -z "$OUT" ] ||
    fail "d19: the unreadable-ledger channel printed stdout '$OUT' — a red detection must print NO JSON (a JSON verdict would tell the matrix to push past a broken ledger)"
  printf '%s\n' "$ERR" | grep -q 'kubernetes' ||
    fail "d19: the unreadable-entry red names no template — the message must name kubernetes so the owner can repair the ledger (the C27 announce law)"
  rm -rf "$D19T"
  ok "d19: a grammar-valid ledger entry that does not peel (a blob) exits non-zero with NO JSON on stdout and names the template — the unreadable-ledger die-LOUD (d19's law reborn from the unreachable marker onto the ledger; D67/D70 posture)"
fi

# --- l13: an unresolvable per-object BASE dies LOUD (C27 r1 minor 1) --------
# d19 is the entry the helper refuses to PEEL. This is the other half of the
# same law: `latest` answers the sha (its commit object is intact) but the
# path-scoped DIFF cannot read it — here the base commit's tree object is
# gone, the damaged-store twin of the shallow-clone class the detect job's
# fetch-depth: 0 exists to prevent. The script's own comment promises "a base
# that fails to resolve must fail the job, not read as unchanged"; a command
# substitution inside a `[ -n … ]` test hands its status to the TEST, so git's
# 128 vanishes and the template drops out of the set. The ruled shape is the
# containers lane's standalone assignment (forgejo-container-detect.sh:93 —
# it dies at 128): the assignment takes git's status and set -e ends the run.
if want l13; then
  L13T="$(mktemp -d /tmp/opencode/coder-template-detect-l13.XXXXXX)"
  git -C "$L13T" init -q
  # The leg removes a loose object; an auto-gc window would let the fixture
  # be packed and the break impossible (the leg names that fault itself).
  git -C "$L13T" config gc.auto 0
  mkdir -p "$L13T/charts/coder/coder-templates/beta" \
           "$L13T/charts/coder/coder-templates/kubernetes"
  echo 'terraform' > "$L13T/charts/coder/coder-templates/beta/main.tf"
  echo 'terraform' > "$L13T/charts/coder/coder-templates/kubernetes/main.tf"
  git -C "$L13T" add -A
  commit "$L13T" base
  kbase="$(git -C "$L13T" rev-parse HEAD)"
  echo 'moved' >> "$L13T/charts/coder/coder-templates/beta/main.tf"
  git -C "$L13T" add -A
  commit "$L13T" tip
  git -C "$L13T" tag templates/kubernetes/2026.11.1 "$kbase" ||
    fail "l13: harness could not seed the kubernetes ledger entry"
  ktree="$(git -C "$L13T" rev-parse "$kbase^{tree}")"
  kloose="$L13T/.git/objects/${ktree:0:2}/${ktree:2}"
  [ -f "$kloose" ] ||
    fail "l13: harness fault — the base commit's tree $ktree is not a loose object, so this fixture cannot be made unreadable (packed objects need a different break)"
  rm -f "$kloose"
  run_detect_in "$L13T" EVENT_NAME=workflow_call EVENT_BEFORE=
  [ "$RC" -ne 0 ] ||
    fail "l13: a base whose tree cannot be read answered rc=0 with '$OUT' — git's 128 was swallowed by the command substitution inside the test and kubernetes was DROPPED: the fan goes green with one template missing and nothing re-credits it (a detect that cannot read an object must die, never narrow)"
  [ -z "$OUT" ] ||
    fail "l13: the unreadable-base run printed JSON on stdout ('$OUT') — a red detection prints nothing: a partial set tells the matrix to push a partial fan past a broken ledger, and the missing name is invisible in the job"
  printf '%s\n' "$ERR" | grep -Eqi 'kubernetes|unable to read|cannot read|bad object|fatal' ||
    fail "l13: the unreadable-base death is silent — stderr must carry the git failure or name the template so the owner sees WHICH ledger broke (loud stderr is the other half of die-LOUD)"
  rm -rf "$L13T"
  ok "l13: a per-object base that the helper answers but the diff cannot read dies LOUD — non-zero exit, NO JSON on stdout, loud stderr — the standalone-assignment shape (the containers lane's :93 posture) instead of a command substitution inside a test, which swallows git's 128 and drops the template [C27 r1 minor 1; D69]"
fi



# --- d22: the die stayed scoped to real pushes (C04) ---------------------
if want d22; then
  d="$(sha_of HEAD)"
  run_detect EVENT_NAME=push EVENT_BEFORE= SHA="$d"
  [ "$RC" -ne 0 ] ||
    fail "d22: a REAL push with an empty before exited 0 — the die stays scoped to real pushes through the C27 cutover: no push payload sends an empty before, and reading it as anything would paper over a broken accessor"
  [ -z "$OUT" ] || fail "d22: the die channel printed stdout '$OUT' — a die must print no JSON"
  printf '%s\n' "$ERR" | grep -qF 'push arm: EVENT_BEFORE is empty, which no push payload sends' ||
    fail "d22: the die message is not the scoped C02 fatal — 'push arm: EVENT_BEFORE is empty, which no push payload sends'"
  ok "d22: a real push + empty before STILL DIES (naming before) on the ledger-era script — the die stayed scoped to real pushes while every range arm around it became per-object [A5 survives C27; d18(a)/l11 answer the call channel]"
fi

# --- l11: the ledger arithmetic, executed on a scratch tree (C27) ---------
# The per-object law in one battery: empty-lineage first-fire include with
# the tree-fallback announce, per-object bases answering the lagging set,
# the mint-following clean fire, the re-cover law, the VERSION-newest base
# against the lexical trap, and the unpeelable entry (d19 owns that one
# standalone; l11(e)/(f) keep the walk-side coverage). All runs are
# workflow_call fans — the shape every real fan arrives as.
if want l11; then
  L11T="$(mktemp -d /tmp/opencode/coder-template-detect-l11.XXXXXX)"
  git -C "$L11T" init -q
  mkdir -p "$L11T/charts/coder/coder-templates/kubernetes" \
           "$L11T/charts/coder/coder-templates/kubernetes-hardened"
  echo 'terraform' > "$L11T/charts/coder/coder-templates/kubernetes/main.tf"
  echo 'terraform' > "$L11T/charts/coder/coder-templates/kubernetes-hardened/main.tf"
  git -C "$L11T" add -A
  commit "$L11T" b0
  b0="$(git -C "$L11T" rev-parse HEAD)"
  echo 'moved' >> "$L11T/charts/coder/coder-templates/kubernetes/main.tf"
  git -C "$L11T" add -A
  commit "$L11T" b1
  b1="$(git -C "$L11T" rev-parse HEAD)"

  # (a) empty lineage: the tree fallback includes EVERY template (D69
  # ruling 1 — an unbuilt object is a changed object; the first fan
  # self-initializes, D78), and the fallback announces itself once.
  run_detect_in "$L11T" EVENT_NAME=workflow_call EVENT_BEFORE=
  [ "$RC" -eq 0 ] || fail "l11a: the first-fire run exited $RC"
  [ "$OUT" = '["kubernetes","kubernetes-hardened"]' ] ||
    fail "l11a: the empty-ledger fan answered '$OUT', expected the full tree set — an empty lineage must never answer empty (the first fan would build nothing and mint nothing: deadlock)"
  printf '%s\n' "$ERR" | grep -q 'tree fallback' ||
    fail "l11a: the first-fire run carried no tree-fallback announce — the fallback must be legible in the job log (it is the one walk-side announce)"

  # (b) seeded per-object bases: kubernetes lags b0 (b1 moved it),
  # hardened sits at b1 — exactly the lagging set answers.
  git -C "$L11T" tag templates/kubernetes/2026.11.1 "$b0" \
    && git -C "$L11T" tag templates/kubernetes-hardened/2026.11.1 "$b1" \
    || fail "l11: harness could not seed"
  run_detect_in "$L11T" EVENT_NAME=workflow_call EVENT_BEFORE=
  [ "$RC" -eq 0 ] || fail "l11b: the seeded run exited $RC"
  [ "$OUT" = '["kubernetes"]' ] ||
    fail "l11b: bases (kubernetes@b0, hardened@b1) at HEAD=b1 answered '$OUT', expected [\"kubernetes\"] — per-object derive-latest with path-scoped diffs"
  printf '%s\n' "$ERR" | grep -q 'tree fallback' &&
    fail "l11b: a seeded ledger still answered the tree fallback — the fallback is the EMPTY-lineage shape only"

  # (c) the green fan mints kubernetes (.11.2@b1): derive-latest follows
  # the newer version and the next fan answers the sentinel.
  git -C "$L11T" tag templates/kubernetes/2026.11.2 "$b1" || fail "l11: harness could not mint"
  run_detect_in "$L11T" EVENT_NAME=workflow_call EVENT_BEFORE=
  [ "$RC" -eq 0 ] && [ "$OUT" = '["none"]' ] ||
    fail "l11c: after minting kubernetes at b1 the fan answered rc=$OUT (stdout '$OUT'), expected the sentinel [\"none\"] — derive-latest must pick the VERSION-newest entry (2026.11.2 > 2026.11.1)"

  # (d) re-cover law: b2 moves hardened; hardened re-enters alone.
  echo 'moved' >> "$L11T/charts/coder/coder-templates/kubernetes-hardened/main.tf"
  git -C "$L11T" add -A
  commit "$L11T" b2
  b2="$(git -C "$L11T" rev-parse HEAD)"
  run_detect_in "$L11T" EVENT_NAME=workflow_call EVENT_BEFORE=
  [ "$RC" -eq 0 ] && [ "$OUT" = '["kubernetes-hardened"]' ] ||
    fail "l11d: after b2 moved hardened the fan answered '$OUT', expected [\"kubernetes-hardened\"] — the lagging object re-enters; a lost fan is re-covered structurally (D69 ruling 5)"
  git -C "$L11T" tag templates/kubernetes-hardened/2026.11.2 "$b2" || fail "l11: harness could not mint hardened"

  # (e) the lexical trap: b3 moves kubernetes again; seed a lex-largest
  # but VERSION-older entry (2026.9.1@b3 vs the true newest 2026.11.2@b1).
  # Version order lags kubernetes (in the set); a lexical sort would read
  # it as built at b3 and silently LOSE the build (the D67 measured trap).
  echo 'moved again' >> "$L11T/charts/coder/coder-templates/kubernetes/main.tf"
  git -C "$L11T" add -A
  commit "$L11T" b3
  git -C "$L11T" tag templates/kubernetes/2026.9.1 "$(git -C "$L11T" rev-parse HEAD)" || fail "l11: harness could not seed the trap entry"
  run_detect_in "$L11T" EVENT_NAME=workflow_call EVENT_BEFORE=
  [ "$RC" -eq 0 ] && [ "$OUT" = '["kubernetes"]' ] ||
    fail "l11e: kubernetes with 2026.9.1@b3 and 2026.11.2@b1 answered '$OUT', expected [\"kubernetes\"] — the base must come from the VERSION-newest entry (month 11 > 9); the lex-largest pick (2026.9.1) reads the object as built and loses the rebuild"
  rm -rf "$L11T"
  ok "l11: the ledger arithmetic executes — empty-lineage first-fire include with the announce, per-object bases answering the lagging set, the mint-following sentinel, the re-cover law and the version-sort against the lexical trap (D66/D67/D69 on this carrier; the AC2 core)"
fi

# --- l12: the AC1 census pin — dead vocabulary banned, delegation wired ---
if want l12; then
  if ! python3 - "$SCRIPT" <<'PY'
import sys
path = sys.argv[1]
blob = open(path).read()
low = blob.lower()

def need(cond, msg):
    if not cond:
        print(f'FAIL: l12: {msg}', file=sys.stderr)
        sys.exit(1)

for tok in ('MARKER_SHA', 'marker', 'tip-only', 'ci/last-built',
            'base=marker', 'base=tip-only', 'base=before', 'HEAD^..HEAD',
            'first called run', 'nmap'):
    need(tok.lower() not in low,
         f'the dead marker-vocabulary token {tok!r} survives in the detector — C27 cut this lane to the per-object ledger and the idiom died with it (AC1 exact-survivor census: this script is NOT a survivor)')
need('forgejo-tag-state.sh' in blob and 'latest' in blob,
     'the detector no longer delegates the per-object base to the shared tag-state helper — the grammar/sort/peel/immutability law has ONE home (D68); an inline re-derivation is the fork-the-law smell C27 forbids')
need('templates/' in blob,
     'the templates/ state-tag namespace is not named — the D74 fork ruling puts STATE tags at the repo-root templates/<name>/<20yy.M.N> namespace (versions stay sha-named)')
need('main.tf' in blob,
     'the main.tf gate vanished — a pushable template needs DNS-safe + main.tf on every arm (C02 law, C27-surviving)')
PY
  then
    exit 1
  fi
  ok "l12: the dead marker vocabulary (MARKER_SHA, marker, tip-only, ci/last-built, base= tokens, HEAD^..HEAD, the bootstrap announce) is banned in the script and the delegation is WIRED (tag-state helper called, templates/ namespace named, main.tf gate intact) — the AC1 census pin for this lane"
fi

printf 'PASS: coder template detect checks (%d ok)\n' "$checks"
