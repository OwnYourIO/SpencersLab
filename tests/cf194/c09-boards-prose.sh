#!/usr/bin/env bash
# C09 — the boards runtime prose: S6 one spawn per tick, S7 the Not Started
# drain order, S1 the broadened always-link rule, S3 the stable reconciler
# title with the no-op-marker collision resolved, the S8 pointer, and the new
# bounded tick-state authority the owner authorized in Q8.
#
# The law that shapes all of it: the never-mutate sentence at the tail of the
# Board-side cutover paragraph is amended BY ADDITION, never diluted, so p1
# pins that sentence's bytes (the plan names it an explicit acceptance
# criterion) and p3 proves the grant is a neighbour subsection that is strictly
# bounded and expressly unschedulable.
#
# Posture (D90 leg D): C09's source half landed on the recon base at leg B,
# so p1-p8 are green. Two leg-D re-pins ride here: p5 moved from the
# split-era one-token-count to the unsplit-canonical DEFINITION-HOME invariant
# (one definition inside the No-op marker subsection, every other occurrence a
# recipe-free mention), and p6 reads the D90 discipline line (150 000). p1
# also holds across C07 (which re-pins the counts inside the same paragraph,
# which is why the sentence, not the line, is what is frozen).
#
# Run: bash tests/cf194/c09-boards-prose.sh
set -euo pipefail
source "$(dirname "$0")/lib.sh"

NEVER_MUTATE='Agents never mutate board checklists or rule extras — the existing labels-are-human-owned posture extends to checklists; the owner applies the artifact and the renames POST-BACKUP, backup first, read back after.'

# --- p1: the never-mutate sentence is byte-identical in both copies --------
for f in "$BOARD_SRC" "$BOARD_GEN"; do
  n=$(grep -Fc "$NEVER_MUTATE" "$f" || true)
  [ "$n" -eq 1 ] || fail "p1: $f contains the never-mutate sentence $n times, want its bytes present exactly once (Q8 authorizes a neighbour subsection; it does not edit this sentence)"
done
ok "p1: the never-mutate sentence survives byte-identical, once per copy (the amend-by-addition law)"

# --- p2: the six rulings, each once, in the boards body -------------------
python3 - "$BOARD_SRC" "$BOARD_GEN" <<'PY' || fail "p2: one of the six rulings is missing, duplicated, or forked outside its home section"
import re, sys
# The three phrases the chunk dictates verbatim must appear EXACTLY once each
# (single-authority). The other two rulings are checked for presence here and
# for shape in p3/p7: their anchor tokens (?session=, pipeline-models) already
# occur elsewhere in the file for other reasons, so a count pin on them would
# be unsatisfiable rather than strict.
ONCE = {
    "S6 one spawn per tick": r"ONE new coordinator session per tick|at most one spawn per tick|one spawn per tick",
    "S7 Not Started drains": r"entered only when Not Started is empty|only when Not Started is empty",
    "S3 the stable title": r"Agent Card Reconcile Loop",
}
SOME = {
    "S1 the null rule": r"say it is null|never invent a URL",
    "S8 the pointer": r"pipeline-models",
    "the tick-state grant": r"tick state",
}
for path in sys.argv[1:]:
    text = open(path, encoding="utf-8").read()
    for label, pat in ONCE.items():
        n = len(re.findall(pat, text))
        if n != 1:
            print(f"{path}: {label} matches {n} times, want exactly 1 (single-authority law)")
            sys.exit(1)
    for label, pat in SOME.items():
        if not re.search(pat, text, re.I):
            print(f"{path}: {label} is absent (ruling not landed in its single home)")
            sys.exit(1)
PY
ok "p2: the six rulings are in the boards pair — three verbatim phrases exactly once, the rest present in their home"

# --- p3: the tick-state subsection carries all five bounds + the ban ------
python3 - "$BOARD_SRC" <<'PY' || fail "p3: the tick-state authority subsection is missing, under-bounded, or has no schedule ban"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"^#{2,4}[^\n]*(tick state|tick-state)[^\n]*$.*?(?=^#{2,3} |\Z)", text, re.M | re.S | re.I)
assert m, "no tick-state subsection in the boards body"
sec = m.group(0)
i = text.find("Agents never mutate board checklists")
assert i != -1 and m.start() > i, "the subsection precedes the never-mutate law instead of following it"
BOUNDS = {
    "never an un-tick": r"never false|never un-?tick",
    "the five standard checklists": r"five standard|five kickoff checklists",
    "never a human-decision item": r"human decision|human stop",
    "never on Executing / Awaiting Answers / Review": r"Executing.{0,80}Awaiting Answers.{0,80}Review",
    "only the owning code path": r"code path that owns|only from the code path|owns the action",
    "read-back proof": r"read-?back",
    "the schedule ban": r"no loop tick|no scheduled|scheduled workflow",
    "report-only reconciler duty": r"report-only",
}
for label, pat in BOUNDS.items():
    assert re.search(pat, sec, re.I | re.S), f"the subsection omits the bound: {label}"
assert re.search(r"isFinished", sec), "the grant does not name the tick field it sets"
assert not re.search(r"(?i)(may|can) (also )?(remove|rename|delete) (a )?(checklist|item)", sec), \
    "the subsection grants a structural write — it is tick state only"
PY
ok "p3: the subsection grants tick state only, states all five bounds plus read-back, bans schedules and follows the law it neighbours"

# --- p4: the rulings have one home; a planted fork would be caught --------
for pat in 'ONE new coordinator session per tick' 'entered only when Not Started is empty' 'Agent Card Reconcile Loop'; do
  if grep -rqF "$pat" .rulesync/skills/pipeline-kickoff/SKILL.md .rulesync/skills/pipeline-role-coord/SKILL.md .rulesync/rules/overview.md 2>/dev/null; then
    fail "p4: '$pat' is restated outside the boards skill — the single-authority law is forked (the guard's planted-copy shape)"
  fi
done
# p3's file-identity sanity check, deliberately NOT a "tick state" phrase grep.
# That word pair is a substring of the ordinary phrase "checklist ... tick state"
# in the preload prose (measured: two hits at body :470 and :474, both inside
# ## Board context block, which C04 half 2 moves into references/), so the old leg
# was a permanent red after the split AND could be satisfied by typing the words
# into any prose line anywhere — a magic string, which is the defect this chunk
# exists to remove. The anchor below is what p3 actually depends on to mean
# anything: the never-mutate law its subsection must follow. Read through the same
# splice p3 would read, so the leg proves "this is the boards document", nothing
# more — it never becomes a second copy of p3's own verdict.
skill_doc "$(dirname "$BOARD_SRC")" "$TMP/p4-boards-doc.md"
grep -qF 'Agents never mutate board checklists' "$TMP/p4-boards-doc.md" \
  || fail "p4: the spliced boards document does not carry the never-mutate law p3 anchors on — p3 would be reading an empty or wrong file, so its subsection verdict means nothing"
ok "p4: no other skill or rules source restates a ruling this chunk owns"

# --- p5: the marker law still holds --------------------------------------
for f in "$BOARD_SRC" "$BOARD_GEN"; do
  n=$(grep -c 'pipelineNoop' "$f" || true)
  [ "$n" -eq 1 ] || fail "p5: $f carries pipelineNoop $n times, want exactly 1 (N3's single-home law; the S3 text cites the subsection, it never re-types the key)"
done
python3 - "$BOARD_SRC" <<'PY' || fail "p5: the no-op marker DEFINITION left its home subsection, or a second competing definition appeared (D90 re-pin: the unsplit canonical body carries one definition plus legitimate pointer-mentions)"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
# D90/leg-D invariant, judgement over form: the LAW is one home for the
# DEFINITION of the no-op marker recipe. The ticket-era arm demanded exactly
# ONE token occurrence in the body — that was split-era arithmetic (its
# "other home rode the Stamps section into references/" assumed a references/
# that the unsplit canonical tree never grew). Main's body has two occurrences:
# inside ### No-op marker (the definition: rename directive + recipe) and in
# ## Stamps and instants (a mention: an example in the displayed-stamp list,
# no recipe verb, no marker key). Pins:
#   (1) the token's DEFINITION sits inside the No-op marker subsection;
#   (2) every occurrence OUTSIDE that subsection is a mention — its paragraph
#       carries no recipe signature (the directive verbs and the marker key
#       that together define the contract);
#   (3) there is at least one occurrence and the subsection keeps the token.
m = re.search(r"^### No-op marker.*?(?=^#{2,3} |\Z)", text, re.M | re.S)
assert m, "no No-op marker subsection — the definition has no home to live in"
hits = [i for i in range(len(text)) if text.startswith("no-op <yyyy-mm-ddThh:mm>", i)]
assert hits, "the no-op title token vanished from the body"
def_hits = [i for i in hits if m.start() <= i < m.end()]
assert len(def_hits) == 1, f"{len(def_hits)} token occurrences inside the No-op marker subsection, want exactly the one definition"
RECIPE = re.compile(r"\brename[sd]? to\b|\bpatch\b|\bput\b|pipelineNoop|\bmerge\b", re.I)
for i in hits:
    if m.start() <= i < m.end():
        continue
    p0 = text.rfind("\n\n", 0, i) + 2
    p1 = text.find("\n\n", i)
    para = text[p0:p1 if p1 != -1 else len(text)]
    assert not RECIPE.search(para), (
        "a token occurrence OUTSIDE the subsection carries a recipe signature "
        "(rename-directive / patch / put / merge / marker key) — that is a second competing "
        "DEFINITION, a source finding, not a pin to relax: " + para[:120])
PY
ok "p5: pipelineNoop stays a single home per copy; the no-op title token has exactly ONE definition inside the No-op marker subsection and every other body occurrence is a recipe-free mention (D90 unsplit-canonical invariant)"

# --- p6: the byte budget C04 bought is still intact ---------------------
CAP=$(py cap "$CONFIGC" | jq -r .max_bytes)
SRC_BYTES=$(wc -c <"$BOARD_SRC")
[ "$SRC_BYTES" -le "$DISCIPLINE_BYTES" ] || fail "p6: the body is $SRC_BYTES B, over the $DISCIPLINE_BYTES discipline line the suites enforce"
[ $((DISCIPLINE_BYTES - SRC_BYTES)) -ge "$C10_RESERVE_BYTES" ] || fail "p6: only $((DISCIPLINE_BYTES - SRC_BYTES)) B of discipline-line headroom is left; the body-room slack floor (the discharged C10 rewrite reservation) is $C10_RESERVE_BYTES B (derivation in lib.sh)"
[ "$SRC_BYTES" -le "$CAP" ] || fail "p6: the body exceeds the runtime cap ($CAP)"
ok "p6: body $SRC_BYTES B — under the discipline line with $((DISCIPLINE_BYTES - SRC_BYTES)) B left and under the $CAP cap"

# --- p7: the always-link shapes, the ban and the null rule ---------------
python3 - "$BOARD_SRC" <<'PY' || fail "p7: the always-link rule lost a shape, its banned short form or its null rule"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"\*\*Always-link rule\.\*\*.*?(?=\n\n|\n- \*\*)", text, re.S)
assert m, "no Always-link rule paragraph"
rule = m.group(0)
assert rule.startswith("**Always-link rule.** Every reconciler board comment (claim, breach, dead-run, summary) and every tick report names its card as a LINK"), \
    "the card pins this paragraph's opening bytes; they moved"
for shape, label in (("/b/<board_id>/ai-dev/<card_id>", "the canonical card link"),
                     ("/cards/", "the banned short form"),
                     ("?session=", "the session link shape"),
                     ("session_origin", "the recorded kickoff.session_origin")):
    assert shape in rule, f"the rule no longer names {label} ({shape})"
assert re.search(r"UNRESOLVED", rule), "the raw-id-only-on-UNRESOLVED rule is gone (Config constants owns that chain)"
assert re.search(r"PR", rule) and re.search(r"issue", rule, re.I), "the PR and issue shapes are missing"
assert re.search(r"null", rule, re.I), "the null rule (say it is null, never invent a URL) is missing"
assert re.search(r"spawn brief|RESULT", rule), "the rule is still scoped to comments and tick reports, not every output"
PY
ok "p7: the always-link rule covers every surface with all four shapes, the ban, the UNRESOLVED rule and the null rule"

# --- p8: the two notions Q7 separated and the S6/S7 exit arms untouched --
python3 - "$BOARD_SRC" <<'PY' || fail "p8: the arrived-default / blank-fallback distinction or the exit arms moved"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"^### Blank defaults.*?(?=^#{2,3} |\Z)", text, re.M | re.S)
assert m, "no Blank defaults subsection"
blanks = m.group(0)
assert "Deployment" in blanks and re.search(r"never enter|never enters|never in the blank default", blanks, re.I), \
    "the blank default no longer says Deployment never enters it (Q7 keeps the #124 ruling)"
assert re.search(r"no-cards", text) and re.search(r"no-claimable-cards", text), "a claim-free exit arm was renamed"
assert re.search(r"S6", text) or re.search(r"one spawn", text, re.I), "the pacing rule lost its cross-reference"
PY
ok "p8: the blank default stays Deployment-free and both claim-free exit arms survive"

run_suite tests/boards-deps/surface.sh
run_suite tests/dispatcher/surface.sh
run_suite tests/cf140-intake/surface.sh
run_suite tests/cf106-noop/surface.sh
run_suite tests/noop-marker/surface.sh
run_suite tests/provider-loops/surface.sh
run_suite tests/agent-board-coord/rulesync-surface.sh

printf '%s: %d checks\n' "$(basename "$0")" "$CHECKS"
