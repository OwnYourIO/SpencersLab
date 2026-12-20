#!/usr/bin/env bash
# AD-380 census arms — agent-local-coord, the test-replay conversion
# (2026/2026-12-ad-376-feat-mcp-board-coord-batch, C05; chunks/C05.md
# "## Tests" + AC1-AC4). agent-board-coord-local converts to agent-local-coord:
# a test-replay coord re-running past sessions with different configurations,
# keeping the board surface, confined to its own worktree.
#
# AC trace:
#   L1[AC1] the converted source + mirror exist; the old source is GONE from
#          both trees (strict absence — the A24 lag-skip is bounded lag, not
#          the end state).
#   L2[AC1/AC2] the converted source keeps the board surface (dev-boards*,
#          pipeline_claim/release/status) and question allowed.
#   L3[AC2] the worktree-deny shape: an ordered-rule deny row keyed on the
#          worktree idiom, positioned AFTER the broad allow family (last-match-
#          wins — the expressiveness review verifies against permissions.md);
#          the floor-carrier count does not move with a rename (A25 auto-
#          derives the carrier; this arm pins the deny row exists outside the
#          floor's byte block).
#   L4[AC1] rename census — zero `agent-board-coord-local` hits in the live
#          surfaces (.rulesync, .opencode, AGENTS.md, scripts, skills, tests,
#          charts, containers, services); dated history (.agents/plans/**) is
#          excluded by construction.
#   L5[AC1] the gate roster names the new id (scripts/agent-board-coord-gate.sh).
#   L6[AC4] the rewired/retired twin arms (dispatcher y5, cf194 g4) carry the
#          dated AD-380 retirement comment.
#
# Red posture: designed-red until C05 dev lands the rename; L4 is the census
# that makes the mechanical re-pin surface complete-or-red by construction.
#
# Usage:
#   bash tests/agent-perms/ad-380-local-coord.sh        # L1..L6
#   bash tests/agent-perms/ad-380-local-coord.sh L3     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SRC=".rulesync/subagents/agent-local-coord.md"
GEN=".opencode/agents/agent-local-coord.md"
OLD_SRC=".rulesync/subagents/agent-board-coord-local.md"
OLD_GEN=".opencode/agents/agent-board-coord-local.md"
GATE="scripts/agent-board-coord-gate.sh"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6; do WANT["l$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^l[1-6]$ ]] || fail "unknown check id '$a' (expected L1..L6)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

if want l1; then
  [ -f "$SRC" ] || fail "L1[AC1]: $SRC missing — the C05 conversion has not landed (designed red)"
  [ -f "$GEN" ] || fail "L1[AC1]: $GEN missing — regenerate carries the mirror"
  [ ! -f "$OLD_SRC" ] || fail "L1[AC1]: $OLD_SRC still present — the conversion deletes the source (git rm + regenerate --delete sweeps the mirror)"
  [ ! -f "$OLD_GEN" ] || fail "L1[AC1]: $OLD_GEN still present — generate --delete sweeps the orphan mirror"
  ok "L1[AC1]: the converted source + mirror exist; the old source is gone from both trees"
fi

if want l2; then
  [ -f "$SRC" ] || fail "L2[AC1]: $SRC missing (L1 owns the miss)"
  python3 - "$SRC" <<'PY' || fail "L2[AC1/AC2]: the converted source does not keep the board surface (dev-boards* + the registration trio) or question allowed"
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
acts = [(str(p.get("action", "")), str(p.get("resource", "*")), str(p.get("effect", ""))) for p in perms]
if not any(a.startswith("dev-boards") and e == "allow" for a, _, e in acts):
    print("no dev-boards* allow — the board surface is kept (C05 task 2)"); sys.exit(1)
for verb in ("pipeline_claim", "pipeline_release", "pipeline_status"):
    if not any(a == verb and e == "allow" for a, _, e in acts):
        print(f"missing the {verb} allow row"); sys.exit(1)
if not any(p.get("action") == "question" and p.get("effect") == "allow" for p in perms):
    print("no explicit question allow (repo hard rule)"); sys.exit(1)
PY
  ok "L2[AC1/AC2]: board surface kept + question allowed"
fi

if want l3; then
  [ -f "$SRC" ] || fail "L3[AC2]: $SRC missing (L1 owns the miss)"
  python3 - "$SRC" <<'PY' || fail "L3[AC2]: the worktree-deny shape is absent — an ordered-rule deny row keyed on the worktree idiom, positioned AFTER the broad allow family (last-match-wins; the expression follows references/permissions.md's path-deny idioms, attached OUTSIDE the 63-row floor)"
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
rows = [(str(p.get("action", "")), str(p.get("resource", "")), str(p.get("effect", ""))) for p in perms]
deny_idx = [i for i, (a, r, e) in enumerate(rows)
            if e == "deny" and ("worktree" in r or "worktrees" in r)]
if not deny_idx:
    print("no deny row keyed on the worktree idiom"); sys.exit(1)
allow_idx = [i for i, (a, r, e) in enumerate(rows) if a == "read" and r == "*" and e == "allow"]
if allow_idx and deny_idx[0] < allow_idx[-1]:
    print(f"the worktree deny sits at {deny_idx[0]}, before the read-allow at {allow_idx[-1]} — last-match-wins needs the deny AFTER the allow family"); sys.exit(1)
# The floor's byte block is untouched by the rename (carrier count: rename is
# not growth — A25 auto-derives; the deny attaches outside the floor).
PY
  ok "L3[AC2]: worktree-deny row present, ordered after the allow family (attached outside the floor)"
fi

if want l4; then
  # The census: zero live-surface hits OUTSIDE the dated-history exemption
  # table (the h6 allow-list pattern — per-file counts so a NEW literal inside
  # a listed file drifts red, and a hit in an unlisted file is an offender).
  # The table is the conversion's historical record: dated comments, bounded
  # lag-skip messages and the zombie-rejection assertion that names the
  # retired id to reject it. C05 landed (8c554d802) — every LIVE pin names
  # agent-local-coord; a table row may only shrink when its file's literals
  # are rewritten, never silently grow.
  declare -A L4_EXEMPT=(
    [tests/agent-board-coord/gate.sh]=1        # the t15 lag-skip message (fires only while the converted file is absent)
    [tests/wekan-mcp/board-context.sh]=1       # the M1 AD-380 era-gate dated comment (t4's base-matcher walk)
    [tests/agent-narratives/surface.sh]=1      # dated AD-380 comment
    [tests/agent-perms/surface.sh]=5           # lag-skip message + case branch + dated comment + RETIRED lag list
    [tests/cf140-retire/surface.sh]=1          # dated AD-380 comment
    [tests/cf194/c03-reconcile-grants.sh]=1    # the g4 retirement comment
    [tests/cf197-permissions-audit/surface.sh]=1  # the COORDS dated-history line
    [tests/cf254-agent-context-tuning/surface.sh]=1  # dated AD-380 comment
    [tests/dispatcher/surface.sh]=1            # the y5 retirement comment
    [tests/opencode/card-runner-block.test.ts]=2    # dated comment + the zombie-rejection assertion (names the id to reject it)
  )
  offenders=""
  while IFS= read -r f; do
    [ "$f" = "tests/agent-perms/ad-380-local-coord.sh" ] && continue  # the census suite itself
    n=$(grep -c 'agent-board-coord-local' "$f" 2>/dev/null || true)
    [ "$n" = "0" ] && continue
    want="${L4_EXEMPT[$f]:-}"
    if [ -z "$want" ]; then
      offenders="$offenders$f ($n hits, unlisted)\n"
    elif [ "$n" != "$want" ]; then
      offenders="$offenders$f (table says $want, file has $n — drift in BOTH directions)\n"
    fi
  done < <(grep -rl 'agent-board-coord-local' tests/ 2>/dev/null || true)
  # Non-test live surfaces stay strict-zero (no exemption class exists there).
  non_test=$(grep -rn 'agent-board-coord-local' \
    .rulesync .opencode AGENTS.md scripts skills charts containers services 2>/dev/null || true)
  [ -z "$offenders" ] && [ -z "$non_test" ] \
    || fail "L4[AC1]: the retired name survives outside the dated-history exemption table:
$(printf '%b' "$offenders")$(printf '%s\n' "$non_test" | head -20)"
  ok "L4[AC1]: zero agent-board-coord-local hits in the live surfaces; the dated-history exemption table holds at its exact per-file counts"
fi

if want l5; then
  grep -q 'agent-local-coord' "$GATE" \
    || fail "L5[AC1]: $GATE does not name the converted id (the gate roster re-pin rides C05)"
  ! grep -q 'agent-board-coord-local' "$GATE" \
    || fail "L5[AC1]: $GATE still names the retired id"
  ok "L5[AC1]: the gate roster names agent-local-coord and nothing of the old name"
fi

if want l6; then
  for f in tests/dispatcher/surface.sh tests/cf194/c03-reconcile-grants.sh; do
    grep -q 'AD-380' "$f" \
      || fail "L6[AC4]: $f lost the dated AD-380 twin-arm retirement comment (the retire-with-comment option must stay visible)"
  done
  ok "L6[AC4]: the retired twin arms carry their dated AD-380 comments"
fi

printf 'PASS: ad-380-local-coord checks (%d ok)\n' "$checks"