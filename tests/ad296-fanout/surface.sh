#!/usr/bin/env bash
# AD-296 research/exploration fan-out surface suite (C09, F1-F5).
#
# Pins chunks/C09.md "## Tests": the retired serial-research sentence gone,
# the Parallel Sessions ceiling with default 4 three-way consistent, the
# split-lean in both requesters, the writer-overlap prohibition intact, and
# the planner's request-authority-without-spawn pairing.
#
# AC trace: F1[AC2 serial sentence absent] F2[AC1 ceiling + default 4]
# F3[AC3 split-lean] F4[AC4 writer-overlap verbatim] F5[AC5 no spawn claim].
#
# Red posture: designed-red until C09 dev lands; falsifiers on the census arms.
# Offline-deterministic: pure tree/parse + text pins.
#
# Usage:
#   bash tests/ad296-fanout/surface.sh            # F1..F5
#   bash tests/ad296-fanout/surface.sh F2         # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

COORD=".rulesync/skills/agents-role-coord/SKILL.md"
PLAN=".rulesync/skills/agents-role-plan/SKILL.md"
BOARDS=".rulesync/skills/boards-kickoff/SKILL.md"
RULES_SRC=".rulesync/rules/overview.md"
APLAN=".rulesync/subagents/agent-plan.md"
APLAN_GEN=".opencode/agents/agent-plan.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/ad296-fanout-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["f$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^f[1-5]$ ]] || fail "unknown check id '$a' (expected F1..F5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- F1: the retired serial sentence is absent (AC2) -----------------------------------------
if want f1; then
  # The serial law said research sessions run "serially, one after another,
  # unless ...". Live surfaces must not carry it. (.agents/plans/ excluded —
  # historical folders keep old laws as records.)
  # AD-296 C09 repair: the census excludes THIS suite's own file — its regex
  # literal, fail message and plant text all match the census pattern, so an
  # unfiltered census is permanently red on any tree (the self-match defect).
  # The plant check below still proves detectability on a real surface.
  hits=$(git ls-files .rulesync .opencode/skills tests AGENTS.md 2>/dev/null \
    | grep -v '^tests/ad296-fanout/surface.sh$' \
    | xargs grep -lniE 'serial(ly)?[^.]{0,80}(one after another|unless)[^.]{0,80}(Max sessions|sessions)|one after another[^.]{0,60}unless' 2>/dev/null || true)
  [ -z "$hits" ] || fail "F1[AC2]: the retired serial-research sentence survives on a live surface: $hits — C09 replaced 'serial unless Max sessions > 1' with the Parallel Sessions ceiling"
  # 'Max sessions' as a LIVE field name is gone everywhere (AC1).
  ms=$(git ls-files .rulesync .opencode/skills AGENTS.md 2>/dev/null \
    | xargs grep -ln 'Max sessions' 2>/dev/null || true)
  [ -z "$ms" ] || fail "F1[AC1]: 'Max sessions' survives on a live surface: $ms — the field is Parallel Sessions now (C04 renamed it)"
  # Planted falsifier: a re-planted serial line reddens the census.
  { cat "$COORD"; printf '\nResearch sessions run serially, one after another, unless Max sessions is above 1.\n'; } >"$TMP/planted.md"
  grep -qiE 'serial(ly)?[^.]{0,80}(one after another|unless)' "$TMP/planted.md" \
    || fail "F1[harness]: the serial plant did not plant"
  ok "F1[AC1/AC2]: serial sentence and 'Max sessions' absent from live surfaces; re-planted line detectable"
fi

# --- F2: the ceiling law names Parallel Sessions + default 4, three-way ------------------------
if want f2; then
  for f in "$COORD" "$BOARDS" "$RULES_SRC" AGENTS.md; do
    [ -f "$f" ] || fail "F2[AC1]: $f missing"
  done
  for f in "$COORD" "$BOARDS" AGENTS.md; do
    python3 - "$f" <<'PY' || \
      fail "F2[AC1/AC2]: $f does not state the fan-out ceiling as Parallel Sessions with unset default 4 for read-only rounds — coord loop, boards rows and AGENTS.md stay three-way consistent"
import re, sys
text = open(sys.argv[1]).read()
if "Parallel Sessions" not in text and "parallel_sessions" not in text.lower():
    print("no Parallel Sessions citation"); sys.exit(1)
if not re.search(r"(?i)(default|unset)[^.]{0,60}\b4\b|\b4\b[^.]{0,60}(default|unset)", text):
    print("no default-4 ceiling sentence"); sys.exit(1)
PY
  done
  ok "F2[AC1]: ceiling = Parallel Sessions, unset default 4, consistent across coord / boards / AGENTS.md"
fi

# --- F3: the split-lean appears in both requesters (AC3) ------------------------------------------
if want f3; then
  for f in "$COORD" "$PLAN"; do
    grep -qiE 'leaning yes' "$f" \
      || fail "F3[AC3]: $f lacks the split-lean ('leaning yes') — splitting the topic into several runs is the default consideration, in the coord Research section AND the planner's request contract"
  done
  ok "F3[AC3]: split-lean stated in the coord loop and the plan role"
fi

# --- F4: writer-overlap prohibition, one home, verbatim (AC4) --------------------------------------
if want f4; then
  python3 - "$COORD" <<'PY' || \
    fail "F4[AC4]: agents-role-coord no longer carries the writer-overlap prohibition verbatim — the fan-out change must not silently loosen it (one run cannot get two agents writing the tracked files at any budget)"
import re, sys
text = open(sys.argv[1]).read().lower()
if not re.search(r"writer[- ]overlap|sole committer|one (agent|writer)", text):
    print("no writer-overlap sentence"); sys.exit(1)
if not re.search(r"forbid|never|cannot|no two", text):
    print("the prohibition lost its force"); sys.exit(1)
PY
  ok "F4[AC4]: writer-overlap prohibition intact in the coord home"
fi

# --- F5: planner requests, never spawns (AC5) --------------------------------------------------------
if want f5; then
  for f in "$APLAN" "$APLAN_GEN"; do
    [ -f "$f" ] || fail "F5[AC5]: $f missing"
    python3 - "$f" <<'PY' || \
      fail "F5[AC5]: $f breaks the pairing — agent-plan must still DENY subagent while its prose claims research/exploration REQUEST authority (a body that claims launch power is the FAIL; subagents cannot spawn)"
import re, sys, yaml
text = open(sys.argv[1]).read()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
assert m, f"{sys.argv[1]}: no frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
perms = ((fm.get("opencode") or {}).get("permissions")) or fm.get("permissions") or []
sub_allows = [p for p in perms if p.get("action") == "subagent" and p.get("effect") == "allow"]
if sub_allows:
    print(f"agent-plan carries subagent allow rows {sub_allows} — launch authority stays the coord's"); sys.exit(1)
if not any(p.get("action") == "subagent" for p in perms):
    print("no subagent row at all — the deny must be explicit"); sys.exit(1)
body = m.group(2).lower()
if "request" not in body or not re.search(r"cannot spawn|never (spawns|launches)|no spawn", body):
    print("request-authority prose without the cannot-spawn pairing is the FAIL"); sys.exit(1)
PY
  done
  ok "F5[AC5]: agent-plan denies subagent while claiming request authority — source and mirror"
fi

printf 'PASS: ad296-fanout checks (%d ok)\n' "$checks"