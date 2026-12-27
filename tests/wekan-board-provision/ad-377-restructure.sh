#!/usr/bin/env bash
# AD-377 board field restructure — spec + docs sweep contract suite
# (2026/2026-12-ad-376-feat-mcp-board-coord-batch, C02; chunks/C02.md
# "## Tests" + AC2/AC3). The restructure: Difficulty -> Model Map
# [Default, Easy, Hard, Fast]; nine Effort: <role> -> Model: <role> at the
# TEN-option Q2 list (Medium KEPT index 8, Fast appended 9th); Coord dropdown
# + Variant text join; Provider stays spec-deleted. This suite pins the
# sweep's SURFACE obligations; the engine-side fixture pins ride
# surface.sh f1-f8 (re-pinned in the same round) and apply-readback.sh.
#
# AC trace:
#   R1[AC2] vocabulary sweep — ZERO `Effort:`/`Difficulty` field-name hits in
#          .rulesync/skills/, .rulesync/subagents/, skills/, AGENTS.md and
#          .opencode/agents/ after regenerate (dated history lives in
#          .agents/plans/** and the scripts/ comments — outside the swept
#          trees; a hit inside a swept tree is history-prose that the sweep
#          must rewrite, never a carry).
#   R2[AC3] the boards roster names SIXTEEN fields (source + mirror).
#   R3[AC3] agents-models carries the Fast collapse row + the renamed
#          Model: cells (source + mirror); no Effort-cell table survives.
#   R4[AC1] the engine spec itself is the restructured roster (16 entries,
#          the Q2 ten-option lists, Coord's live option names, Variant text).
#
# Red posture: designed-red until C02 dev lands the spec + sweep + regenerate
# (the vocabulary survives everywhere today). Offline-deterministic: pure
# tree/parse + AST pins over the engine.
#
# Usage:
#   bash tests/wekan-board-provision/ad-377-restructure.sh        # R1..R4
#   bash tests/wekan-board-provision/ad-377-restructure.sh R3     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

ENGINE="scripts/provision-board.py"
BOARDS=".rulesync/skills/boards-kickoff/SKILL.md"
BOARDS_GEN=".opencode/skills/boards-kickoff/SKILL.md"  # AD-504 C05: the sixteen-field roster lives in boards-kickoff (boards/SKILL.md now points to it)
PROMODELS=".rulesync/skills/agents-models/SKILL.md"
PROMODELS_GEN=".opencode/skills/agents-models/SKILL.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/ad377-restructure.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4; do WANT["r$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^r[1-4]$ ]] || fail "unknown check id '$a' (expected R1..R4)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- R1: the vocabulary sweep (AC2) ------------------------------------------------
# Strict zero over the swept trees: after the sweep + regenerate, no live
# surface may carry the retired field names. The field-name FORM is the pin
# (`Effort:` with the colon, `Difficulty` as a word); dated history lives in
# .agents/plans/** (never swept) and the engine's own retirement comments.
if want r1; then
  hits=$(grep -rnE 'Effort: |Difficulty' \
    .rulesync/skills .rulesync/subagents skills AGENTS.md .opencode/agents 2>/dev/null || true)
  [ -z "$hits" ] \
    || fail "R1[AC2]: retired field-name vocabulary survives in the swept surfaces:
$(printf '%s\n' "$hits" | head -30)"
  ok "R1[AC2]: zero Effort:/Difficulty field-name hits in .rulesync/skills, .rulesync/subagents, skills/, AGENTS.md, .opencode/agents"
fi

# --- R2: the boards roster names sixteen fields (AC3) -------------------------------
if want r2; then
  for f in "$BOARDS" "$BOARDS_GEN"; do
    [ -f "$f" ] || fail "R2[AC3]: $f missing"
    python3 - "$f" <<'PY' || fail "R2[AC3]: $f's roster does not name the sixteen restructured fields (Sessions, PRs, Model Map, Model: x9, Interactive, Parallel Sessions, Coord, Variant) — designed red until the C02 sweep lands"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
want = ["Sessions", "PRs", "Model Map", "Interactive", "Parallel Sessions", "Coord", "Variant"]
want += [f"Model: {r}" for r in
         ("coord", "explore", "research", "plan", "test", "code", "review-chunk", "review-full", "deploy")]
missing = [n for n in want if n not in text]
if missing:
    print(f"roster lacks {missing}"); sys.exit(1)
# The sixteen-count statement must be present somewhere in the roster prose.
if not re.search(r"(?i)sixteen", text):
    print("the roster prose never states the sixteen-field count"); sys.exit(1)
PY
  done
  ok "R2[AC3]: the boards-kickoff roster names all sixteen restructured fields (source + mirror)"
fi

# --- R3: agents-models Fast row + renamed cells (AC3) ------------------------------
if want r3; then
  for f in "$PROMODELS" "$PROMODELS_GEN"; do
    [ -f "$f" ] || fail "R3[AC3]: $f missing"
    python3 - "$f" <<'PY' || fail "R3[AC3]: $f lacks the Fast collapse row or the renamed Model: cells — agents-models stays the resolution/alias authority with the C02 vocabulary (Fast = Easy for coord/explore/research/test/code/review-chunk/deploy, Default for plan/review-full) — designed red until the C02 sweep lands"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
if not re.search(r"(?i)\bFast\b[^.]{0,200}\b(Easy|Default)\b", text):
    print("no Fast collapse row (Fast resolving to Easy/Default per role class)"); sys.exit(1)
if not re.search(r"Model: (coord|plan|review-full)", text):
    print("no Model: <role> cell table (the renamed Effort cells)"); sys.exit(1)
if re.search(r"Effort: (coord|plan|review-full)", text):
    print("the Effort-cell table survives under its retired name"); sys.exit(1)
PY
  done
  ok "R3[AC3]: agents-models carries the Fast collapse row + Model: cells (source + mirror); no Effort-cell table"
fi

# --- R4: the engine spec is the restructured roster (AC1) -----------------------------
if want r4; then
  python3 - "$ENGINE" <<'PY' || fail "R4[AC1]: scripts/provision-board.py CUSTOM_FIELD_SPEC is not the restructured roster (reason above; designed red until C02 dev lands the spec)"
import importlib.util, sys
sp = importlib.util.spec_from_file_location("pb", sys.argv[1])
mod = importlib.util.module_from_spec(sp)
try:
    sp.loader.exec_module(mod)
except AttributeError as exc:
    print(f"CUSTOM_FIELD_SPEC unreadable: {exc}"); sys.exit(1)
spec = getattr(mod, "CUSTOM_FIELD_SPEC", None)
if spec is None:
    print("the engine carries no CUSTOM_FIELD_SPEC"); sys.exit(1)
by_name = {e["name"]: e for e in spec}
errs = []
if len(spec) != 15:
    errs.append(f"spec carries {len(spec)} fields, want 15 (the spec's entries — Sessions rides the preexisting text map, never the spec)")
for retired in ("Difficulty", "Provider"):
    if retired in by_name:
        errs.append(f"{retired} survives in the spec")
for e in spec:
    if e["name"].startswith("Effort:"):
        errs.append(f"retired Effort cell survives: {e['name']}")
mm = by_name.get("Model Map")
if mm is None or [str(o) for o in mm.get("options", [])] != ["Default", "Easy", "Hard", "Fast"]:
    errs.append(f"Model Map options {[str(o) for o in (mm or {}).get('options', [])]} != [Default, Easy, Hard, Fast]")
want10 = ["Default", "Easy", "Hard", "Low", "High", "Urgent", "Interactive", "Skip", "Medium", "Fast"]
for r in ("coord", "explore", "research", "plan", "test", "code", "review-chunk", "review-full", "deploy"):
    e = by_name.get(f"Model: {r}")
    if e is None or [str(o) for o in e.get("options", [])] != want10:
        errs.append(f"Model: {r} options != the ten-option Q2 list (Medium index 8, Fast index 9)")
coord = by_name.get("Coord")
if coord is None or [str(o) for o in coord.get("options", [])] != ["PR", "Commit-only", "Dependency"]:
    errs.append(f"Coord options {[str(o) for o in (coord or {}).get('options', [])]} != [PR, Commit-only, Dependency]")
if coord is None or [str(i) for i in coord.get("option_ids", [])] != ["coord-pr", "coord-commit-only", "coord-dependency"]:
    errs.append(f"Coord option_ids {[str(i) for i in (coord or {}).get('option_ids', [])]} != [coord-pr, coord-commit-only, coord-dependency] (AD-504 D16 mints)")
var = by_name.get("Variant")
if var is None or var.get("type") != "text":
    errs.append("Variant is not a text field")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("spec-ok")
PY
  ok "R4[AC1]: the engine spec carries the sixteen-field restructured roster (Q2 ten-option lists, Coord AD-504 D16 mints, Variant text)"
fi

printf 'PASS: ad-377-restructure checks (%d ok)\n' "$checks"