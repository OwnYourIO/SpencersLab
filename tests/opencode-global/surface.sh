#!/usr/bin/env bash
# AD-478 C13 global opencode skill dependency record contract.
# Pins chunks/C13.md "## Tests" + AC1-AC3: a repo-side dependency
# record exists under the agents parent, names the machine-global
# skill as not repo-owned, states the degrade (rulesync docs +
# AGENTS.md, never stall) and the owner-leg, agents/SKILL.md points
# at it, and no repo file claims to own or vendor the skill.
# Absence of the global skill on this machine is a finding, not a
# blocker — the record must say so honestly rather than invent a path.
#
# Red posture: DESIGNED RED until C13 dev writes the record.
#
# Usage: bash tests/opencode-global/surface.sh            # t1..t3
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-3]$ ]] || fail "unknown check id '$a' (expected t1..t3)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

RECORD=$(find .rulesync/skills/agents -name 'opencode-global.md' 2>/dev/null | head -n 1 || true)

# --- t1: dependency record exists and states the contract ----------------------
if want t1; then
  [ -n "$RECORD" ] && [ -f "$RECORD" ] \
    || fail "t1[C13 AC1]: no opencode-global.md record under .rulesync/skills/agents/ (the C03 fallback references/ equivalent is acceptable, a missing record is not)"
  grep -qi 'machine-global' "$RECORD" \
    || fail "t1[C13 AC1]: record does not state the skill is machine-global"
  grep -qiE 'not repo-owned|not repo owned|repo does not own' "$RECORD" \
    || fail "t1[C13 AC1]: record does not state the repo does not own the global opencode skill"
  grep -qi 'degrade' "$RECORD" \
    || fail "t1[C13 AC1]: record states no degrade for when the global skill is absent"
  grep -qi 'rulesync' "$RECORD" && grep -q 'AGENTS.md' "$RECORD" \
    || fail "t1[C13 AC1]: degrade must fall back to rulesync docs + repo AGENTS.md, never stall"
  grep -qi 'owner' "$RECORD" \
    || fail "t1[C13 AC1]: record names no owner-leg for updating/removing the skill machine-side"
  ok "t1[C13 AC1]: dependency record states machine-global, not-repo-owned, degrade and owner-leg"
fi

# --- t2: agents/SKILL.md points at the record; MUST-loads unchanged ------------
if want t2; then
  grep -q 'opencode-global' .rulesync/skills/agents/SKILL.md \
    || fail "t2[C13 AC2]: agents/SKILL.md has no pointer line to the opencode-global record"
  grep -qE '^\s*/opencode\s*$' .rulesync/subagents/agent-board-coord.md \
    || fail "t2[C13 AC2]: agent-board-coord no longer MUST-loads /opencode — C13 must not change any MUST-load line"
  ok "t2[C13 AC2]: agents/SKILL.md points at the record; /opencode MUST-loads unchanged"
fi

# --- t3: no repo file claims to own/vendor the opencode skill ------------------
if want t3; then
  [ ! -d .rulesync/skills/opencode ] && [ ! -d skills/opencode ] \
    || fail "t3[C13 AC1]: a repo-owned opencode skill directory exists — Q19 is document-only, never vendoring"
  hits=$(grep -rln '^name: opencode$' .rulesync/skills/ skills/ 2>/dev/null || true)
  [ -z "$hits" ] || fail "t3[C13 AC1]: a repo skill claims name: opencode (vendoring): $hits"
  ok "t3[C13 AC1]: no repo tree owns or vendors the global opencode skill"
fi

printf 'PASS: opencode-global checks (%d ok)\n' "$checks"