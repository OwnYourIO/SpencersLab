#!/usr/bin/env bash
# C07 — the vocabulary suite, PRUNED on the D89 reconciliation base.
#
# The ticket-era C07 suite pinned the generation the live board read on
# 2026-12-09 showed: the merged 12-item Lifecycle with the Q5 checked bags
# (Model(s) Flash + Local, Lifecycle nine-of-twelve, HITL Final Review +
# Deployment), a nine-name HITL list, the thirteen Stage-map rows, and
# RULES_ARTIFACT at this folder's two-rule v12.78 envelope. D89 rules MAIN
# canonical: main carries the cf-178 v12.99 generation — the 12 merged items
# WITH Pre Plan Research / Post Plan Research around Planning, the HITL mirror
# derived as LIFECYCLE_ITEMS[1:] (eleven names), NOTHING checked (D18), a
# twelve-row Stage map, and the artifact pointer at the cf-178 folder.
#
# Per the ruling the vocabulary arms are PRUNED, their premises deleted — not
# needle-adjusted — because each one asserts a generation main rejected:
#   v1  spec lists == the live RULE-LIVE read, HITL the OWN nine list  -> gone
#   v2  the Q5 checked bags                                            -> gone
#   v3/v4  RULES_ARTIFACT == v12.78 two-rule artifact + contents      -> gone
#   v5  boards states 12 items / 13 stage rows                        -> gone
#   v7  engine zero-actions vs the ticket-re-pinned matching fixture  -> gone
#   v9  cutover section cites the v12.78 pointer                      -> gone
# Main re-pins every one of those surfaces to its own generation in
# tests/cf178-checklist-law, tests/cf178-vocabulary and the
# wekan-board-provision trio — c10 below runs them, so the coverage the
# pruned arms represented is PROVED PRESENT ELSEWHERE, not dropped silently.
# What survives is exactly the generation-orthogonal core: the retired split
# pair stays out of the vocabulary (v6) and drift detection stays loud (v8).
#
# Red posture: v6/v8 are green against main's engine and boards today; v10's
# roster runs under CF194_RUN_SUITES=1 (lib.sh exports the CHUNK_BASE the
# changed-path walkers now demand).
#
# Run: bash tests/cf194/c07-vocabulary.sh
#      CF194_RUN_SUITES=1 bash tests/cf194/c07-vocabulary.sh   (+ roster)
set -euo pipefail
source "$(dirname "$0")/lib.sh"

py spec >"$TMP/spec.json"

# --- v6: Session Rename / Worktree Creation are stages, never items --------
# Orthogonal to every generation since cf-124 C05: the merged item gates both
# legs, the split pair survives only as stage names plus the one Transition
# compatibility sentence. Main's generation keeps this law unchanged.
SCRIPT_HITS=$(grep -rl -E 'Session Rename|Worktree Creation' scripts 2>/dev/null || true)
[ -z "$SCRIPT_HITS" ] || fail "v6: scripts/** names the split pair (the engine imports its vocabulary from CHECKLIST_SPEC, a literal here is a second home): $SCRIPT_HITS"
python3 - "$TMP/spec.json" <<'PY' || fail "v6: the spec still carries a retired item name (the one vocabulary law every generation since cf-124 keeps)"
import json, sys
spec = json.load(open(sys.argv[1]))
for title, entry in spec["CHECKLIST_SPEC"].items():
    for item in entry["items"] + entry["checked"]:
        assert item not in ("Session Rename", "Worktree Creation"), f"{title} still lists {item} as an item"
PY
python3 - "$BOARD_SRC" <<'PY' || fail "v6: the Board-facts enumeration lists a retired split-pair name as a checklist item"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
# D89 prune inside the arm: the ticket-era sub-leg demanded exactly ONE
# "Session Rename" mention in the ### Transition subsection. Main's cf-178
# generation rewrote that compatibility prose (measured: zero mentions), so the
# sentence-count pin was a premise of the ticket's era, not of the law. The law
# that survives every generation: the split pair never re-enters as checklist
# ITEMS — pinned by the Board-facts scan below and the spec scan above.
facts = re.search(r"^## Board facts.*?(?=^## |\Z)", text, re.S | re.M).group(0)
assert "Session Rename" not in facts and "Worktree Creation" not in facts, "the Board-facts enumeration still lists the split pair as checklist items"
PY
ok "v6: the split pair survives only as stage names plus the one Transition sentence; the spec and Board facts are item-clean"

# --- v8: drift detection is not weakened ----------------------------------
# The engine-level control, vocabulary-neutral by construction: the fixture it
# ages to is the PRE-cutover legacy 11, a list that differs by NAME from every
# generation since, so the drift arm fires whether or not the spec moved.
MATCHING=tests/wekan-board-provision/fixtures/ai-dev-schema2-matching.json
python3 - "$MATCHING" "$TMP/stale.json" <<'PY' || fail "v8: could not build the stale-vocabulary fixture (the drift arm would be vacuous)"
import json, sys
snap = json.load(open(sys.argv[1]))
legacy = ["Pre Research", "Post Research", "Exploration", "Agent Decides Research", "Planning",
          "Test Writing", "Chunk Development", "Chunk Review", "Final Review", "Deployment",
          "Single Session"]
extras = snap["checklist_extras"]
assert isinstance(extras.get("Lifecycle"), dict) and "items" in extras["Lifecycle"], \
  "the matching fixture carries no Lifecycle checklist_extras to age — the drift arm proves nothing"
extras["Lifecycle"] = {"items": legacy, "checked": []}
extras["Human in the Loop"] = {"items": legacy, "checked": []}
json.dump(snap, open(sys.argv[2], "w"))
PY
DRIFT=$(python3 scripts/provision-board.py --fixture "$TMP/stale.json" --dry-run)
printf '%s' "$DRIFT" | jq -e '[.[] | select(.action == "update_createcard_checklists")] | length > 0' >/dev/null \
  || fail "v8: the engine stayed silent against a stale-vocabulary fixture — drift detection was weakened to buy a green"
printf '%s' "$DRIFT" | grep -q 'Lifecycle' || fail "v8: the drift report does not name the drifted checklist"
ok "v8: a stale-vocabulary fixture is still reported by checklist name (the engine disagrees loudly, as AC 4 requires)"

# --- v10: the generations main DOES pin — prove the pruned coverage lives --
# The pruned arms' subject matter on main's generation, run where it lives:
# cf178-checklist-law + cf178-vocabulary pin the 12/11 lists, the derived
# mirror and the nothing-checked posture; the provision trio pins the engine,
# the v12.99 pointer and the matching/drift fixtures. A roster, not a re-pin.
run_suite tests/cf178-checklist-law/surface.sh
run_suite tests/cf178-vocabulary/surface.sh
run_suite tests/wekan-board-provision/surface.sh
run_suite tests/wekan-board-provision/checklist-cutover.sh
run_suite tests/wekan-board-provision/backfill.sh
run_suite tests/cf96-lifecycle/surface.sh
run_suite tests/agent-board-coord/agents-md.sh
run_suite tests/coord-inwork/surface.sh
run_suite tests/kickoff-branch/surface.sh
run_suite tests/dispatcher/surface.sh
run_suite tests/cf96-coord/surface.sh
run_suite tests/cf96-siblings/surface.sh
run_suite tests/boards-deps/surface.sh
run_suite tests/cf140-drift/surface.sh

printf '%s: %d checks\n' "$(basename "$0")" "$CHECKS"
