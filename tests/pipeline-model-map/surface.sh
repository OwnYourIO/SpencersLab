#!/usr/bin/env bash
# AD-378 Model Map skill — board-side routing semantics + MUST-load wiring
# (2026/2026-12-ad-376-feat-mcp-board-coord-batch, C03; chunks/C03.md
# "## Tests" + AC1-AC3). One new hidden contract skill documenting the
# board-side Model Map routing semantics, citing pipeline-models as the
# resolution/alias authority, wired into the coord family + reconciler
# MUST-load lists.
#
# NAME CAVEAT (chunk C03 task 1): `pipeline-model-map` is the plan's best
# guess at the skill's name; a review rename re-pins S1/S2/S3's path literals
# and nothing else — the arms pin the semantics, not the slug.
#
# AC trace:
#   S1[AC1] the skill exists once — source (.rulesync/skills/) AND generated
#          mirror (.opencode/skills/), one copy of each.
#   S2[AC1/AC3] semantics carried ONCE: Model Map sets the per-class DEFAULT
#          for the whole run; a populated Model: <role> cell OVERRIDES that
#          role's default; blank/unset stays an answer (never a gap). The
#          skill CITES pipeline-models for resolution and duplicates no
#          resolution law (no route: alias table inside the skill).
#   S3[AC2] MUST-load wiring — the line is present in all three agent sources
#          (agent-board-coord-pr, agent-local-coord POST-CONVERSION,
#          agent-card-reconcile) and in their generated mirrors.
#   S4[AC2] rulesync generate --check green (the generated surface matches).
#
# Red posture: designed-red until C03 dev lands (wave 4 — it depends on C02
# and C05); S4 is a standing currency pin (green today and always).
#
# Usage:
#   bash tests/pipeline-model-map/surface.sh        # S1..S4
#   bash tests/pipeline-model-map/surface.sh S3     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SKILL=".rulesync/skills/pipeline-model-map/SKILL.md"
SKILL_GEN=".opencode/skills/pipeline-model-map/SKILL.md"
SOURCES=(.rulesync/subagents/agent-board-coord-pr.md
         .rulesync/subagents/agent-local-coord.md
         .rulesync/subagents/agent-card-reconcile.md)
MIRRORS=(.opencode/agents/agent-board-coord-pr.md
         .opencode/agents/agent-local-coord.md
         .opencode/agents/agent-card-reconcile.md)

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4; do WANT["s$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^s[1-4]$ ]] || fail "unknown check id '$a' (expected S1..S4)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- S1: the skill exists once, in source AND mirror --------------------------------
if want s1; then
  [ -f "$SKILL" ] || fail "S1[AC1]: $SKILL missing — the C03 contract skill has not landed (name caveat: a review rename re-pins this path)"
  [ -f "$SKILL_GEN" ] || fail "S1[AC1]: $SKILL_GEN missing — the generated mirror has not landed (rulesync generate)"
  # The needle is the SEMANTICS CARRIER (the per-class-DEFAULT sentence), not
  # the vocabulary: post-C02 five skill sources legitimately carry `Model Map`
  # as vocabulary (boards, pipeline-kickoff, pipeline-models,
  # pipeline-role-dependency + this skill) — AC1's "exists ONCE" is about the
  # semantics carrier, and siblings cite it (S2's citation-only arm grades the
  # cite side).
  n_src=$(find .rulesync/skills -maxdepth 2 -name SKILL.md | xargs grep -lF 'per-class DEFAULT for the whole run' 2>/dev/null | wc -l)
  [ "$n_src" = "1" ] \
    || fail "S1[AC1]: $n_src skill sources carry the Model Map per-class-DEFAULT semantics sentence — the skill exists ONCE (AC1), siblings cite it"
  ok "S1[AC1]: the skill exists once, source + generated mirror"
fi

# --- S2: the three semantics, citation-only -------------------------------------------
if want s2; then
  for f in "$SKILL" "$SKILL_GEN"; do
    [ -f "$f" ] || fail "S2[AC1]: $f missing"
    python3 - "$f" <<'PY' || fail "S2[AC1/AC3]: $f does not carry the three board-side semantics once (Model Map = per-class DEFAULT; a populated Model: <role> cell OVERRIDES; blank/unset stays an answer) or fails citation-only (cites pipeline-models, no route: resolution table of its own)"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
low = text.lower()
errs = []
if not re.search(r"(?i)model map[^.]{0,200}(default|per-class|whole run|run-wide)", text):
    errs.append("no Model Map = per-class default statement")
if not re.search(r"(?i)(override|wins|configured field wins)[^.]{0,200}(cell|Model:)|cell[^.]{0,200}override", text):
    errs.append("no populated-cell-override statement")
if not re.search(r"(?i)(blank|unset|empty)[^.]{0,160}(answer|no preference|not a gap|never a gap)", text):
    errs.append("no blank-is-an-answer statement")
if "pipeline-models" not in text:
    errs.append("the skill does not cite pipeline-models as the resolution authority")
# AC3: no second copy of the resolution law — a route: alias TABLE inside the
# skill is the duplication shape (prose cites, tables resolve).
if re.search(r"(?m)^\s*\|\s*`?route:", text) or re.search(r"route:coord\s*\|", text):
    errs.append("the skill carries a route: resolution table — pipeline-models owns it (AC3)")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  done
  ok "S2[AC1/AC3]: the three semantics + the citation-only posture (source + mirror)"
fi

# --- S3: MUST-load wiring in the three sources + mirrors ------------------------------
if want s3; then
  for f in "${SOURCES[@]}" "${MIRRORS[@]}"; do
    [ -f "$f" ] || fail "S3[AC2]: $f missing"
    grep -q 'pipeline-model-map' "$f" \
      || fail "S3[AC2]: $f carries no pipeline-model-map MUST-load line (agent-local-coord names the POST-C05 conversion — the rename must have landed first)"
  done
  # The Fast-expansion law stays single-homed: outside pipeline-models (which
  # owns the collapse table) and this skill, no surface restates the expansion.
  homes=$(git ls-files .rulesync .opencode/skills skills 2>/dev/null \
    | xargs grep -lE 'Fast[^.]{0,120}(Easy|Default)' 2>/dev/null \
    | grep -vE '^(\.rulesync/skills/pipeline-models/|\.opencode/skills/pipeline-models/|\.rulesync/skills/pipeline-model-map/|\.opencode/skills/pipeline-model-map/)' || true)
  [ -z "$homes" ] \
    || fail "S3[AC3]: a surface outside pipeline-models + pipeline-model-map restates the Fast expansion ($homes)"
  ok "S3[AC2/AC3]: MUST-load line in all three sources + mirrors; the Fast-expansion law single-homed"
fi

# --- S4: rulesync currency --------------------------------------------------------------
if want s4; then
  rulesync generate --check > /dev/null 2>&1 \
    || fail "S4[AC2]: rulesync generate --check dirty — C03 commits sources + generated output together"
  ok "S4[AC2]: rulesync generate --check clean"
fi

printf 'PASS: pipeline-model-map checks (%d ok)\n' "$checks"