#!/usr/bin/env bash
# C02 — the S5 kickoff-defaults design note (ticket folder only, documentation
# deliverable). The arms here are the ones that are meaningful for a decision
# record: it exists, it stays short, it names the mechanism and its single
# config home, it states the capacity ceiling and the disabled-import posture,
# it labels its owner legs, and the refuted phantom identifiers appear ONLY
# inside the retraction — never as a premise (AC 5, DECISIONS D15/D18).
#
# Nothing here lints prose style: the note is the deliverable, the engine and
# the suites are unchanged by it, and the two regression arms (n9) prove that.
#
# Run: bash tests/cf194/c02-s5-design-note.sh
set -euo pipefail
source "$(dirname "$0")/lib.sh"

MATCHING=tests/wekan-board-provision/fixtures/ai-dev-schema2-matching.json
[ -f "$DESIGN_NOTE" ] || fail "n1: $DESIGN_NOTE does not exist (C02's deliverable)"

LINES=$(wc -l <"$DESIGN_NOTE")
[ "$LINES" -le 220 ] || fail "n1: the note is $LINES lines, the chunk caps it at 220 (a decision record, not a second research document)"
ok "n1: the design note exists and stays within its 220-line decision-record budget ($LINES lines)"

# --- n2: the mechanism, with the citation that makes it automatic ----------
python3 - "$DESIGN_NOTE" <<'PY' || fail "n2: the note does not name the mechanism (rules off the Activities insert hook, so a createCard rule covers every create path)"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
assert re.search(r"activities\.js:\d+", text), "no server/models/activities.js anchor for the automatic hook"
assert "createCard" in text, "the createCard trigger is not named"
assert re.search(r"cards\.js", text), "no Cards.after.insert anchor for who writes the activity"
assert re.search(r"every create path|UI.{0,40}REST", text, re.I | re.S), "the note never states that one rule covers every create path"
PY
ok "n2: the note names the rules mechanism, its hook anchors and the every-create-path consequence"

# --- n3: the gating dependency, as the owner-owned external it is ----------
python3 - "$DESIGN_NOTE" <<'PY' || fail "n3: the upstream typo dependency is not named with its anchors and its owner-owned status"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
assert "checkListId" in text and "checklistId" in text, "the checkListId-vs-checklistId typo is not spelled out"
assert re.search(r"rulesHelper\.js:\d+", text), "no rulesHelper.js anchor for the typo"
assert re.search(r"isFinished", text), "the tick field isFinished is never named"
assert re.search(r"owner", text, re.I) and re.search(r"\bno draft\b|not produced|never drafted", text, re.I), "the filing leg is not named as owner-owned with no draft produced here (Q9)"
PY
ok "n3: the typo dependency is cited, the tick field is named, and filing stays an owner leg with no draft"

# --- n4: the capacity ceiling and the two-rule split ----------------------
python3 - "$DESIGN_NOTE" <<'PY' || fail "n4: the 11-action ceiling, the two-rule 5 + 8 split, the disabled posture or the read-back audit is missing"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
assert re.search(r"maxCount:?\s*\*?\*?10|11 actions", text, re.I), "no maxCount 10 / 11-actions ceiling"
assert re.search(r"\b5\b.{0,80}\b8\b", text, re.S), "the 5 + 8 action split is not stated"
assert re.search(r"enabled:\s*false", text), "the artifact's disabled import posture is not stated"
assert re.search(r"all[- ]checked", text, re.I), "the all-checked hazard (checkAll fires while uncheckItem sleeps) is not explained"
assert re.search(r"read[- ]back|list_rules", text, re.I), "the read-back audit that proves what landed is missing"
PY
ok "n4: the note carries the ceiling, the 5 + 8 split, the enabled:false posture, the hazard and the read-back proof"

# --- n5: one config home, and the emitted value derived from it ------------
python3 - "$DESIGN_NOTE" <<'PY' || fail "n5: the note does not name CHECKLIST_SPEC[...][\"checked\"] as the single defaults home, or does not say the deployment value is emitted from it"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
assert re.search(r'CHECKLIST_SPEC\[[^\]]*\]\[[\"\']checked[\"\']\]', text) or re.search(r"CHECKLIST_SPEC.*checked", text, re.S), "the single declarative home is not named"
assert "checklist_extras_drift" in text, "the drift audit that reads the extras back is not named"
assert re.search(r"emit", text, re.I) and re.search(r"never hand-maintained|not hand-maintained|no second artifact|derived from", text, re.I), "the note does not say the deployment env value is emitted from the spec, never a hand-maintained twin"
PY
ok "n5: CHECKLIST_SPEC[...][\"checked\"] is the one defaults home and the deployment value is emitted from it"

# --- n6: the vocabulary ruling, stated in both units ----------------------
python3 - "$DESIGN_NOTE" <<'PY' || fail "n6: the merged vocabulary is not recorded as 12 items / 13 stages with the owner's backfill apply leg"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
assert "12 items" in text and "13 stages" in text, "the counts are not stated as 12 items / 13 stages"
assert "Kickoff (rename + worktree)" in text, "the merged item name is absent"
assert re.search(r"backfill", text) and re.search(r"owner", text, re.I), "migrating existing cards is not named as the owner's backfill apply leg"
assert re.search(r"never by an agent sweep|no agent sweep|never an agent sweep", text, re.I), "the note does not bar an agent sweep over existing cards"
PY
ok "n6: the vocabulary ruling is recorded with its counts, its merged name and its owner-only migration"

# --- n7: the bounded authority, bounded ------------------------------------
python3 - "$DESIGN_NOTE" <<'PY' || fail "n7: the Q8 authority paragraph is missing a bound, or does not keep the reconciler report-only"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
assert re.search(r"report-only", text), "the reconciler's card-shape duty is not stated as report-only"
assert re.search(r"isFinished", text) and re.search(r"never.{0,40}un-tick|never untick", text, re.I), "the tick grant's never-un-tick bound is missing"
for bound in (r"Executing", r"Awaiting Answers", r"structural", r"human decision", r"schedule"):
    assert re.search(bound, text, re.I), f"the authority paragraph omits the bound named {bound!r}"
PY
ok "n7: the authority paragraph states every bound, the read-back proof and the schedule ban"

# --- n8: phantom identifiers appear only inside the retraction ------------
python3 - "$DESIGN_NOTE" <<'PY' || fail "n8: a refuted identifier is used outside the retraction (DECISIONS D15/D17: a citation is not evidence of existence)"
import re, sys
path = sys.argv[1]
lines = open(path, encoding="utf-8").read().splitlines()
PHANTOM = re.compile(r"subDefaultChecklists|attachSubItems|subtasks-checklist-add|act-createCard|actCommon|triggerEngine|_slim_rule", re.I)
headings = [(i, l) for i, l in enumerate(lines) if re.match(r"^#{1,6}\s", l)]
retract = [i for i, l in headings if re.search(r"retract|phantom", l, re.I)]
assert retract, "no retraction section/heading naming the refuted identifiers"
start = retract[0]
end = next((i for i, _ in headings if i > start), len(lines))
body = "\n".join(lines[start:end])
assert re.search(r"zero (occurrences|hits)|do not exist|no such", body, re.I), "the retraction never states that the identifiers are absent from the tree"
outside = [f"{i + 1}: {l.strip()}" for i, l in enumerate(lines) if PHANTOM.search(l) and not (start <= i < end)]
assert not outside, "identifier used outside the retraction:\n" + "\n".join(outside)
PY
ok "n8: every refuted identifier appears only inside the retraction paragraph"

# --- n9: no engine or board change is asked for ---------------------------
python3 - "$DESIGN_NOTE" <<'PY' || fail "n9: the note asks for a live effect an agent must not run (the owner legs are named, never scheduled)"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
assert not re.search(r"^\s*(Steps to reproduce|Issue title|git push|kubectl|helm (upgrade|apply))", text, re.M | re.I), "the note contains draft-and-apply or deploy text"
assert not re.search(r"(move_card|add_comment|toggle_checklist_item|set_card_custom_field)\s*\(", text), "the note prescribes a board write (Q11: no scheduled writer, no per-card pass)"
PY
ok "n9: the note contains no upstream draft, no deploy command and no hard-coded board link"
PLAN=$(python3 scripts/provision-board.py --fixture "$MATCHING" --dry-run)
printf '%s' "$PLAN" | jq -e 'type == "array"' >/dev/null || fail "n10: the provisioning engine no longer answers a JSON plan (C02 owns no engine surface)"
printf '%s' "$PLAN" | jq -e '[.[] | select(.action == "update_createcard_checklists")] | length == 0' >/dev/null \
  || fail "n10: the engine now reports checklist drift against the matching fixture — C02 changed the engine or its fixture, and neither is in this chunk's scope; known C07 D45 exception: between the halves the re-pinned matching fixture (merged vocabulary) is ahead of the pre-move CHECKLIST_SPEC, and this leg greens when the source half lands"
ok "n10: scripts/provision-board.py --dry-run still plans zero checklist actions (the engine is untouched by this chunk)"
run_suite tests/cf96-lifecycle/surface.sh
run_suite tests/wekan-board-provision/surface.sh

printf '%s: %d checks\n' "$(basename "$0")" "$CHECKS"
