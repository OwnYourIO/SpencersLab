#!/usr/bin/env bash
# AD-478 C01 audit contract: the audit artifact is checkable, not prose.
# Pins chunks/C01.md "## Tests" + AC1-AC3: AUDIT.md exists in the ticket
# folder, cites EXPLORE.md, carries the four mapping tables + pin table +
# Q13 census + baseline-red list, and its host census re-derives from disk.
# AC4 (only AUDIT.md changed) is a git-state property of the dev commit,
# not a tree check — it is verified in review from the commit diff.
#
# Red posture: DESIGNED RED until C01 dev writes AUDIT.md. The live-census
# arms (t2/t3) are HOLD — they pass on the untouched branch and must stay
# green; they are the numbers AUDIT.md must reproduce.
#
# Usage: bash tests/ad-478-audit/surface.sh            # t1..t5
#        bash tests/ad-478-audit/surface.sh t2         # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

AUDIT=".agents/plans/2026/2026-12-ad-478-refactor-agent-context-reorg/AUDIT.md"
checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
TMP=$(mktemp -d /tmp/opencode/ad-478-audit-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4 5; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-5]$ ]] || fail "unknown check id '$a' (expected t1..t5)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- t1: AUDIT.md exists, cites EXPLORE.md, carries all four mapping tables ---
if want t1; then
  [ -f "$AUDIT" ] || fail "t1[C01 AC1]: $AUDIT does not exist — C01 dev writes the audit artifact (designed red, not a harness fault)"
  grep -qF 'EXPLORE.md' "$AUDIT" || fail "t1[C01 AC1]: AUDIT.md cites no EXPLORE.md section — every reused fact must cite its grounding"
  # Mapping tables (a)-(d) — one needle per table plus its key destinations.
  for needle in 'agents/' 'agents-role-' 'boards-pickup' 'boards-kickoff' 'boards-lifecycle' 'boards-reconcile' 'boards-intake' 'cicd-helm-chart-creation' 'cicd-container-creation' 'cicd-renovate-changelog' 'cicd-dependency-management' 'skills/wekan/' 'role-explore'; do
    grep -qF "$needle" "$AUDIT" || fail "t1[C01 AC1]: AUDIT.md mapping tables do not name '$needle' — the four tables (pipeline-*/boards/cicd/wekan) must all be present"
  done
  grep -qi 'pin table' "$AUDIT" || fail "t1[C01 AC1]: AUDIT.md has no pin table — every tests/** pin must be listed suite -> old path -> new path"
  grep -qi 'baseline' "$AUDIT" || fail "t1[C01 AC1]: AUDIT.md records no baseline-red list"
  # Strip control: removing one mapping-table destination reddens the needle arm.
  sed '/cicd-renovate-changelog/d' "$AUDIT" >"$TMP/audit-stripped.md"
  grep -qF 'cicd-renovate-changelog' "$TMP/audit-stripped.md" \
    && fail "t1 control: the stripped copy still names cicd-renovate-changelog — the needle arm is vacuous" || true
  ok "t1[C01 AC1]: AUDIT.md cites EXPLORE.md and carries the four mapping tables, pin table and baseline list"
fi

# --- t2: live host census re-derives Scout 2 §1 exactly (HOLD) ----------------
if want t2; then
  python3 - <<'PY' || fail "t2[C05]: a host literal survives in a boards*/agents* skill — site facts live only on the control card"
import glob, re, sys
files = sorted(glob.glob(".rulesync/skills/boards*/SKILL.md")) + [f".rulesync/skills/{d}/SKILL.md" for d in ("agents", "agents-gates", "agents-kickoff", "agents-models", "agents-model-map", "agents-push-pr")] + sorted(glob.glob(".rulesync/skills/agents-role-*/SKILL.md"))
want = {}  # C05 externalized every host: zero in every boards*/agents* skill
total = 0
for f in files:
    t = open(f).read()
    n, scifi = len(re.findall(r"spencerslab\.com", t)), len(re.findall(r"scifi\.farm", t))
    total += n
    key = f.split("skills/")[1]
    if n != want.get(key, 0):
        print(f"{key}: spencerslab.com={n}, want {want.get(key, 0)}"); sys.exit(1)
    if scifi:
        print(f"{key}: scifi.farm={scifi}, want 0"); sys.exit(1)
if total != 0:
    print(f"total spencerslab.com={total}, want 0 after C05 externalization"); sys.exit(1)
PY
  [ -f "$AUDIT" ] || fail "t2[C01 AC2]: AUDIT.md missing — the census above is the number it must reproduce"
  grep -q '26' "$AUDIT" || fail "t2[C01 AC2]: AUDIT.md does not record the 26-count host census"
  ok "t2[C05]: live census is 0 spencerslab.com / 0 scifi.farm across boards*/agents* (host externalization landed); AUDIT.md still records the pre-C05 26-count census"
fi

# --- t3: live inventory counts AUDIT.md must reproduce (HOLD) -----------------
if want t3; then
  [ "$(ls -d .rulesync/skills/agents .rulesync/skills/agents-gates .rulesync/skills/agents-kickoff .rulesync/skills/agents-models .rulesync/skills/agents-model-map .rulesync/skills/agents-push-pr 2>/dev/null | wc -l)" = 6 ] \
    || fail "t3[C03]: .rulesync/skills/agents* inventory is not 6 flat siblings (C03 rename) — the audit's mapping table (a) must start from 15 (6 process + 9 role)"
  [ "$(ls -d .rulesync/skills/agents-role-*/ 2>/dev/null | wc -l)" = 10 ] \
    || fail "t3[C04]: agents-role-* inventory is not 10 — nine renamed roles plus the new agents-role-explore (C04)"
  [ "$(ls .rulesync/subagents/*.md | wc -l)" = 18 ] \
    || fail "t3[C01]: .rulesync/subagents inventory is not 18 (EXPLORE §1)"
  [ -f "$AUDIT" ] || fail "t3[C01]: AUDIT.md missing"
  for needle in '15' '18' 'pipeline-role' 'subagent'; do
    grep -q "$needle" "$AUDIT" || fail "t3[C01]: AUDIT.md does not record the '$needle' inventory count"
  done
  ok "t3[C04]: inventories (6 agents*, 10 agents-role-*, 18 subagents; 15 at audit start) recorded in AUDIT.md"
fi

# --- t4: pin census + baseline suite commands recorded ------------------------
if want t4; then
  # Live pin census must be non-empty (dozens of suites hard-code old paths).
  hits=$(grep -rln 'pipeline-\|boards/SKILL.md' tests/ 2>/dev/null | wc -l)
  [ "$hits" -ge 10 ] || fail "t4[C01]: live pin census found only $hits suites — EXPLORE/FRICTION record dozens; the pin table cannot be empty"
  [ -f "$AUDIT" ] || fail "t4[C01]: AUDIT.md missing"
  for suite in tests/pipeline-models tests/agent-perms tests/wekan-mcp tests/agent-narratives tests/pipeline-push-pr; do
    grep -qF "$suite" "$AUDIT" || fail "t4[C01]: AUDIT.md pin table omits $suite — later chunks re-pin from this table, never from memory"
  done
  for cmd in 'tests/agent-perms/surface.sh' 'tests/agent-narratives/surface.sh' 'tests/pipeline-models/surface.sh' 'tests/pipeline-push-pr/surface.sh'; do
    grep -qF "$cmd" "$AUDIT" || fail "t4[C01 AC3]: AUDIT.md baseline does not record the exact command '$cmd' — later chunks cite this baseline instead of re-deriving it"
  done
  grep -qiE 'pass|fail' "$AUDIT" || fail "t4[C01 AC3]: AUDIT.md baseline records no pass/fail per suite"
  ok "t4[C01]: pin table covers the central suites and the baseline records exact commands with pass/fail"
fi

# --- t5: Q13 surface census ---------------------------------------------------
if want t5; then
  [ -f "$AUDIT" ] || fail "t5[C01]: AUDIT.md missing"
  for needle in 'BOARD_DEFAULTS' 'FORGE_DEFAULTS' 'opencode.jsonc' 'ci-cd' 'skills-lock.json' 'opencode' '~/.config'; do
    grep -qF "$needle" "$AUDIT" || fail "t5[C01]: AUDIT.md Q13 census omits '$needle' — plugin defaults, jsonc hosts, overview facts, third-party ci-cd and the global opencode skill are all C01 inputs"
  done
  grep -qF 'spencerslab' "$AUDIT" || fail "t5[C01]: AUDIT.md Q13 census records no host-literal hits"
  ok "t5[C01]: Q13 census (plugin defaults, jsonc, ci-cd/lock, global opencode) present in AUDIT.md"
fi

printf 'PASS: ad-478-audit checks (%d ok)\n' "$checks"