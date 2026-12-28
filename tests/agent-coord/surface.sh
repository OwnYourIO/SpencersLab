#!/usr/bin/env bash
# AD-504 C01 surface contract for the single coord (`agent-coord`).
# Pins: exactly one coord source + generated twin (AC1), all seven
# /pipeline* commands carry `agent: agent-coord` (AC3), the gate script
# lives at scripts/agent-coord-gate.sh with the live/legacy liveness set
# (AC4), and the card-runner plugin lists are live-only (AC5). The
# permission-block union (AC6) and the Coord-mode prose (AC7) are pinned
# by tests/agent-perms (A12/A28) and tests/agents-map.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
TMP=$(mktemp -d /tmp/opencode/agent-coord-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

# --- s1: exactly one coord source and one generated twin (AC1) ---------------
if [ -f .rulesync/subagents/agent-coord.md ] && [ -f .opencode/agents/agent-coord.md ]; then
  for old in agent-board-coord agent-variant-coord agent-dep-coord; do
    [ ! -f ".rulesync/subagents/$old.md" ] || fail "s1[AC1]: .rulesync/subagents/$old.md survived the collapse"
    [ ! -f ".opencode/agents/$old.md" ] || fail "s1[AC1]: .opencode/agents/$old.md survived (regenerate with delete)"
  done
  grep -q '^name: agent-coord$' .rulesync/subagents/agent-coord.md \
    || fail "s1[AC1]: agent-coord source frontmatter name is not agent-coord"
  grep -q "color: '#22c55e'" .rulesync/subagents/agent-coord.md \
    || fail "s1[AC1]: agent-coord color is not #22c55e"
  python3 - .rulesync/subagents/agent-coord.md <<'PY' || fail "s1[AC1]: agent-coord permission block lost question allow, push tail, forge curl rows, or the 7-row roster"
import re, sys, yaml
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1]).read(), re.S)
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
def has(a, r, e):
    return any(p.get("action") == a and p.get("resource") == r and p.get("effect") == e for p in perms)
assert has("question", "*", "allow"), "question allow missing"
assert has("shell", "curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*", "allow"), "forge curl row missing"
assert has("shell", "git credential fill*", "allow"), "git credential fill row missing"
subs = sorted(p.get("resource") for p in perms if p.get("action") == "subagent" and p.get("effect") == "allow")
assert subs == sorted(["agent-plan", "agent-dev", "dev", "agent-review", "agent-research", "agent-explore", "agent-deploy"]), f"7-row roster wrong: {subs}"
assert not any(p.get("action") == "shell" and p.get("resource") in ("git push*", "git *push*") and p.get("effect") == "deny" for p in perms), "blanket push deny present — the Coord-mode law is prose, not a deny row"
print("ok")
PY
  ok "s1[AC1/AC6]: exactly one coord source + twin; color #22c55e, question allow, push tail + forge curl rows, 7-row roster (AD-504 C03/C04: agent-dep-mgr and agent-test deleted), no blanket push deny"
else
  fail "s1[AC1]: .rulesync/subagents/agent-coord.md or .opencode/agents/agent-coord.md missing"
fi

# --- s2: all seven /pipeline* commands target agent-coord (AC3) --------------
for cmd in pipeline pipeline-pr pipeline-resume pipeline-resume-pr pipeline-boards pipeline-boards-pr pipeline-boards-hourly; do
  for f in ".rulesync/commands/$cmd.md" ".opencode/commands/$cmd.md"; do
    got=$(awk '/^[[:space:]]*agent:/ { sub(/^[^:]*:[[:space:]]*/, ""); print; exit }' "$f")
    [ "$got" = "agent-coord" ] || fail "s2[AC3]: $f targets '$got', want agent-coord"
  done
  grep -qE 'agent-board-coord|agent-variant-coord|agent-dep-coord' ".rulesync/commands/$cmd.md" \
    && fail "s2[AC3]: .rulesync/commands/$cmd.md still names a deleted coord agent" || true
done
ok "s2[AC3]: all seven /pipeline* commands (source + generated) carry agent: agent-coord, no deleted name in descriptions"

# --- s3: gate script at the new path, live + legacy liveness (AC4) -----------
[ -f scripts/agent-coord-gate.sh ] || fail "s3[AC4]: scripts/agent-coord-gate.sh missing"
[ ! -f scripts/agent-board-coord-gate.sh ] || fail "s3[AC4]: old gate path scripts/agent-board-coord-gate.sh survived the git mv"
grep -qF 'bash scripts/agent-coord-gate.sh' .rulesync/commands/pipeline-boards-hourly.md \
  || fail "s3[AC4]: hourly command does not call the renamed gate"
for n in agent-coord agent-card-reconcile agent-board-coord agent-variant-coord agent-dep-coord agent-board-coord-local agent-board-coord-pr agent-coord-local agent-coord-pr agent-local-coord; do
  grep -qF ".agent == \"$n\"" scripts/agent-coord-gate.sh \
    || fail "s3[AC4]: gate liveness disjunction lacks .agent == \"$n\""
done
python3 - scripts/agent-coord-gate.sh <<'PY' || fail "s3[AC4]: gate liveness order is not live-first (agent-coord, agent-card-reconcile, then legacy)"
import re, sys
t = open(sys.argv[1]).read()
m = re.search(r'map\(select\(.*?\)\)', t, re.S)
assert m, "liveness disjunction not found"
order = re.findall(r'\.agent == "([^"]+)"', m.group(0))
assert order[:2] == ["agent-coord", "agent-card-reconcile"], f"live pair first, got {order}"
assert set(order[2:]) == {"agent-board-coord", "agent-variant-coord", "agent-dep-coord", "agent-board-coord-local", "agent-board-coord-pr", "agent-coord-local", "agent-coord-pr", "agent-local-coord"}, f"legacy set wrong: {order}"
print("ok")
PY
bash -n scripts/agent-coord-gate.sh || fail "s3[AC4]: bash -n rejects the gate script"
ok "s3[AC4]: gate at scripts/agent-coord-gate.sh; hourly calls it; liveness = live pair + eight legacy entries"

# --- s4: plugin lists are live-only, deleted names legacy-only (AC5) ---------
python3 - .opencode/plugin/card-runner/core.ts .opencode/plugin/card-runner/compaction.ts <<'PY' || fail "s4[AC5]: plugin lists are not live-only with deleted names as legacy entries"
import re, sys
core = open(sys.argv[1]).read()
m = re.search(r"BOARD_COORD_AGENTS\s*=\s*\[([^\]]*)\]", core, re.S)
assert m, "BOARD_COORD_AGENTS not found"
live = re.findall(r'"([^"]+)"', m.group(1))
assert live == ["agent-coord", "agent-card-reconcile"], f"BOARD_COORD_AGENTS live set wrong: {live}"
legacy = re.search(r"BOARD_COORD_LEGACY_AGENTS\s*=\s*\[([^\]]*)\]", core, re.S)
assert legacy and set(re.findall(r'"([^"]+)"', legacy.group(1))) == {"agent-board-coord", "agent-variant-coord", "agent-dep-coord"}, "BOARD_COORD_LEGACY_AGENTS must hold exactly the three deleted names"
comp = open(sys.argv[2]).read()
m = re.search(r"HANDOFF_FULL_AGENTS\s*=\s*\[([^\]]*)\]", comp, re.S)
assert m, "HANDOFF_FULL_AGENTS not found"
live = re.findall(r'"([^"]+)"', m.group(1))
assert live == ["agent-coord", "agent-card-reconcile"], f"HANDOFF_FULL_AGENTS live set wrong: {live}"
legacy = re.search(r"HANDOFF_LEGACY_AGENTS\s*=\s*\[([^\]]*)\]", comp, re.S)
assert legacy and set(re.findall(r'"([^"]+)"', legacy.group(1))) == {"agent-board-coord", "agent-variant-coord", "agent-dep-coord"}, "HANDOFF_LEGACY_AGENTS must hold exactly the three deleted names"
print("ok")
PY
ok "s4[AC5]: BOARD_COORD_AGENTS / HANDOFF_FULL_AGENTS hold only agent-coord + agent-card-reconcile; deleted names are legacy entries"

# --- s5: mutant control — re-adding a deleted name as live reddens s4 ---------
python3 - .opencode/plugin/card-runner/core.ts "$TMP/core-mutant.ts" <<'PY'
import sys
t = open(sys.argv[1]).read()
open(sys.argv[2], "w").write(t.replace('export const BOARD_COORD_AGENTS = [\n  "agent-coord",', 'export const BOARD_COORD_AGENTS = [\n  "agent-board-coord",\n  "agent-coord",', 1))
PY
if python3 - "$TMP/core-mutant.ts" <<'PY'
import re, sys
m = re.search(r"BOARD_COORD_AGENTS\s*=\s*\[([^\]]*)\]", open(sys.argv[1]).read(), re.S)
live = re.findall(r'"([^"]+)"', m.group(1))
assert live == ["agent-coord", "agent-card-reconcile"], f"live set wrong: {live}"
print("ok")
PY
then
  fail "s5[AC5]: NEGATIVE CONTROL FAILED — the live-set check accepted a deleted name re-added as a live entry"
fi
ok "s5[AC5]: mutant re-adding agent-board-coord as a live entry reddens the live-set check"

printf 'PASS: agent-coord checks (%d ok)\n' "$checks"