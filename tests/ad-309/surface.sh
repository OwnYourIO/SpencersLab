#!/usr/bin/env bash
# AD-309 dep-mgr fine-tune surface suite (agent-test, 2026-12-18).
#
# Pins C04's "## Tests": the dep-mgr-lane posture contract text — a posture
# section in pipeline-role-test (no test authoring on the lane; create-or-check
# PR; CI read via the cited three-read shape), the coord step-3 lane exception,
# the boards Stage-map Test Writing row cite and the dependency skill's
# PR-CI verification duty — plus the two negatives the research round ruled
# (RESEARCH.md contradiction): no text says "list by head", and no text
# pins a `head` parameter on list_repo_pull_requests (the deciding read
# filters client-side).
#
# AC trace: t1[C04 AC1 — posture section: anchor + no-test-authoring +
# create-or-update + filter-by-head-ref + the pipeline-push-pr cite, source
# AND generated mirror] t2[C04 AC2 negative — no 'list by head' phrasing in
# the C04 file set] t3[C04 AC2 negative — no head parameter beside
# list_repo_pull_requests] t4[C04 AC3 — the coord/boards/dependency cites:
# each names the dep-mgr lane exception and cites, never restates]
# t5[C04 AC5 — rulesync generate --check + second-generate no-op, the plan
# Commands smoke leg].
#
# C04 AC4 (no new permission grants) carries no machine pin: C04's Files in
# scope hold no permission source, and a subagents diff on this branch would
# fold in C01's sanctioned rename — the leg stays a review duty.
#
# Red posture: t1 and t4 are DESIGNED RED until C04 dev lands the sections
# (none of the four skill sources names the dep-mgr lane today). t2/t3 are
# green at base and HOLD — they fail only on breach. t5 is green while the
# generated mirrors match their sources. The wording is dev's; these needles
# are the contract.
#
# Offline-deterministic text pins plus the plan Commands smoke; no server.
#
# Usage:
#   bash tests/ad-309/surface.sh            # t1..t5
#   bash tests/ad-309/surface.sh t3 t4      # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

RT_SRC=".rulesync/skills/pipeline-role-test/SKILL.md"
RT_GEN=".opencode/skills/pipeline-role-test/SKILL.md"
RC_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
RC_GEN=".opencode/skills/pipeline-role-coord/SKILL.md"
DP_SRC=".rulesync/skills/pipeline-role-dependency/SKILL.md"
DP_GEN=".opencode/skills/pipeline-role-dependency/SKILL.md"
BD_SRC=".rulesync/skills/boards/SKILL.md"
BD_GEN=".opencode/skills/boards/SKILL.md"

# The C04 file set (source + mirror) the negatives scan.
C04_FILES=("$RT_SRC" "$RT_GEN" "$RC_SRC" "$RC_GEN" "$DP_SRC" "$DP_GEN" "$BD_SRC" "$BD_GEN")

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/ad309-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t([1-5])$ ]] || fail "unknown check id '$a' (expected t1..t5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- t1: the posture section exists in pipeline-role-test (C04 AC1) -----------
if want t1; then
  for f in "$RT_SRC" "$RT_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    python3 - "$f" <<'PY' || fail "t1[C04 AC1]: $f carries no dep-mgr-lane posture section (designed red until C04 dev lands it)"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
low = text.lower()
need = {
    "posture anchor": r"dep-mgr[^.\n]{0,80}posture|posture[^.\n]{0,80}dep-mgr",
    "no test authoring": r"write no tests|no test authoring|never writes tests|writes no tests|authors no tests",
    "create-or-check PR": r"create-or-check|create the pr if none|create-or-update",
    "filter by head ref": r"filter by head ref",
    "three-read cite": r"pipeline-push-pr",
}
missing = [name for name, pat in need.items() if not re.search(pat, low)]
if missing:
    print("missing: " + "; ".join(missing)); sys.exit(1)
PY
  done
  ok "t1[C04 AC1]: the dep-mgr-lane posture is contract text in pipeline-role-test (source + mirror): no test authoring, create-or-check PR, filter-by-head-ref read, the pipeline-push-pr cite"
fi

# --- t2: negative — no "list by head" phrasing in the C04 file set ------------
if want t2; then
  for f in "${C04_FILES[@]}"; do
    if grep -q -e 'list by head' -e 'list-by-head' "$f"; then
      fail "t2[C04 AC2]: $f spells the deciding read 'list by head' — list_repo_pull_requests has NO head parameter (RESEARCH.md contradiction); every text reads 'list open PRs, filter by head ref'"
    fi
  done
  ok "t2[C04 AC2]: no C04 surface says 'list by head' — the deciding-read spelling stays 'list open PRs, filter by head ref'"
fi

# --- t3: negative — no head parameter beside list_repo_pull_requests ----------
if want t3; then
  for f in "${C04_FILES[@]}"; do
    if grep -qE 'list_repo_pull_requests[^.]{0,120}\bhead\b|\bhead\b[^.]{0,120}list_repo_pull_requests' "$f"; then
      fail "t3[C04 AC2]: $f pairs list_repo_pull_requests with a head parameter — the tool has none (RESEARCH.md contradiction, verified 2026-12-18); the filter is client-side"
    fi
  done
  ok "t3[C04 AC2]: no C04 surface pins a head parameter on list_repo_pull_requests"
fi

# --- t4: the three cites — coord, boards Stage map, dependency skill ----------
if want t4; then
  python3 - "$RC_SRC" "$RC_GEN" <<'PY' || fail "t4[C04 AC3]: pipeline-role-coord's Test Writing hand-off carries no dep-mgr-lane exception (designed red until C04 dev lands it)"
import re, sys
for path in sys.argv[1:]:
    text = open(path, encoding="utf-8").read()
    low = text.lower()
    if not re.search(r"dep-mgr", low):
        print(f"{path}: no dep-mgr lane exception"); sys.exit(1)
    if not re.search(r"pipeline-role-test", low):
        print(f"{path}: the exception cites no posture home (pipeline-role-test)"); sys.exit(1)
PY
  python3 - "$BD_SRC" "$BD_GEN" <<'PY' || fail "t4[C04 AC3]: the boards Stage map's Test Writing row names no dep-mgr-lane exception (designed red until C04 dev lands it)"
import re, sys
for path in sys.argv[1:]:
    text = open(path, encoding="utf-8").read()
    # Scan ALL row matches: the Lifecycle roster bullet's pipe-list contains
    # the same `| \`Test Writing\` |` shape, so the FIRST match is not the
    # Stage-map row. The row under test is the one whose text opens with the
    # Test Writing session sentence.
    rows = [m.group(0) for m in re.finditer(r"\|\s*`Test Writing`\s*\|[^\n]*", text)]
    target = [r for r in rows if "the ONE `agent-test` session" in r]
    if len(target) != 1:
        print(f"{path}: expected exactly one Test Writing Stage-map row (the session sentence), found {len(target)} of {len(rows)} matches"); sys.exit(1)
    row = target[0].lower()
    if "dep-mgr" not in row:
        print(f"{path}: the Test Writing row does not name the dep-mgr lane"); sys.exit(1)
PY
  python3 - "$DP_SRC" "$DP_GEN" <<'PY' || fail "t4[C04 AC3]: pipeline-role-dependency carries no PR-CI verification duty (designed red until C04 dev lands it)"
import re, sys
for path in sys.argv[1:]:
    text = open(path, encoding="utf-8").read()
    low = text.lower()
    if not re.search(r"pr-ci|ci state|ci verification|verify ci", low):
        print(f"{path}: no PR-CI verification duty"); sys.exit(1)
PY
  ok "t4[C04 AC3]: the coord hand-off, the boards Stage-map row and the dependency skill each carry the dep-mgr exception and cite the posture home (never restate)"
fi

# --- t5: rulesync generate --check + second-generate no-op (C04 AC5) ----------
if want t5; then
  for pair in "$RT_SRC:$RT_GEN" "$RC_SRC:$RC_GEN" "$DP_SRC:$DP_GEN" "$BD_SRC:$BD_GEN"; do
    src="${pair%%:*}"; gen="${pair##*:}"
    [ -f "$gen" ] || fail "harness: $gen missing"
    python3 - "$src" "$gen" <<'PY' || fail "t5[C04 AC5]: $gen body diverges from $src — regenerate, never hand-edit"
import re, sys
def body(p):
    text = open(p, encoding="utf-8").read()
    m = re.match(r"^---\n.*?\n---\n", text, re.S)
    return (text[m.end():] if m else text).lstrip("\n").rstrip("\n")
a, b = body(sys.argv[1]), body(sys.argv[2])
if a != b:
    print(f"{sys.argv[2]} body differs from {sys.argv[1]}"); sys.exit(1)
PY
  done
  RS=""
  if command -v rulesync >/dev/null 2>&1; then RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "t5[C04 AC5]: rulesync not resolvable here — generate --check + idempotence skipped with warning"
  else
    timeout 300 $RS generate --check >"$TMP/rscheck.log" 2>&1 \
      || { tail -n 15 "$TMP/rscheck.log" >&2; fail "t5[C04 AC5]: rulesync generate --check not clean — generated surfaces stale or hand-edited"; }
    git status --porcelain >"$TMP/before.txt"
    timeout 300 $RS generate >"$TMP/rs2.log" 2>&1 \
      || { tail -n 15 "$TMP/rs2.log" >&2; fail "t5[C04 AC5]: rulesync generate failed"; }
    git status --porcelain >"$TMP/after.txt"
    diff "$TMP/before.txt" "$TMP/after.txt" >/dev/null \
      || fail "t5[C04 AC5]: the second rulesync generate is NOT a no-op — the tree moved on regen"
    ok "t5[C04 AC5]: generate --check clean, second generate a no-op, C04 pair bodies in parity"
  fi
fi

printf 'PASS: ad-309 checks (%d ok)\n' "$checks"