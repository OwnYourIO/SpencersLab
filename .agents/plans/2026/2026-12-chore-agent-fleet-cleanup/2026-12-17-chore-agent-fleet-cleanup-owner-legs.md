# AD-296 owner legs — machine-local SDLC fleet removal + the board family

**No agent runs this, and no agent may.** Every step is executed by the
owner, by hand. This runbook is the documented edit list for brief section A
of AD-296: the machine-local SDLC fleet retirement that the repo-side
collapse (C02: `ask`/`debug`/`code`/`code-pr`/`dev-local`/`dev-pr` →
`planner`/`dev`/`review`/`admin`) leaves behind on the machine, plus every
owner-applied board leg the fifteen chunks produced. The file is
machine-local, not version-controlled, and RECORD-ONLY for every agent
session (the AGENTS.md cf-205 C15 pattern) — this runbook exists so the next
reader does not re-find the ghost fleet, and so the owner has one place to
work from. Run identity (Q2, minted 2026-12-17, nothing renamed):
`ad-296-chore-agent-fleet-cleanup` — feature folder, branch, worktree and
session slug alike.

## Owner-legs census — the eight families (C15)

One entry per owner-executed family, each with its producing chunk; the
detail sections below carry the what/where, backup-first, read-back-after
per leg. Families 1–8 are the Q9 reminder list — the plan file's
`## Owner reminder owed at run end` section carries the same eight into the
step-9 report and every PR body, and the three copies must agree (Q9: one
list, three places, no drift).

1. **Machine-local SDLC fleet removal** (C02) — the 18 ids below, from the
   `agents` block of `~/.config/opencode/opencode.json`; backup first,
   comment-stripping parse read-back after.
2. **The `slug`→`Sessions` field rename** (C04) — Live-board legs item 1.
3. **The `Priority` and `Provider` field deletes** (C04) — Live-board legs
   items 2–3; the `Max sessions`→`Parallel Sessions` rename rides as item 4
   when the owner applies the engine plan rather than the UI rename.
4. **The `Bucket:`→`Pipeline:` label + rule-pair migration, in the ruled
   order** (C05) — the engine plan creates each missing `Pipeline: <list>`
   label and its createCard/moveCard rule pair FIRST, only then does the
   rules import reference them, and only then do the old Bucket labels and
   rule pairs retire: rules match LABEL ids, so an import against a board
   without the labels builds rules that never fire (the boards skill's
   MIGRATION ORDER LAW).
5. **The existing-card HITL prune to the three-item stop set** (C05) —
   `Planning`/`Final Review`/`Deployment`, per the checklist-backfill
   runbook; `delete_checklist_item` on unchecked items of a card a run holds
   is the only sanctioned agent leg, the rest is the owner's.
6. **The rules-artifact re-import** (C05) —
   `charts/wekan/rules/board-rules-v12.99-hitl-trim.json` via Rules →
   Import JSON, after family 4's labels land; the import is append-only and
   non-idempotent, so the stale createCard rule's checklist extras (or the
   rule itself) come out before the import.
7. **The control-card legs** (C06) — the `Running Pipelines` checklist
   rename plus the `pipeline_cap:` removal and `board_url:` addition; Board
   legs items 1–2 below.
8. **The `board.baseUrl` config value** (C06) — `https://boards.spencerslab.com`
   in the runner's `.pipeline/config.json`; an unset value falls back to the
   wekan host BY RULE (Q14), not by defect. Board legs item 3 below.

**Beyond the reminder list** (owner-owned, not board legs): the scheduler
leg — the OpenChamber task created from `.agents/loops/renovate-followup.md`
and its loopFingerprint approval, with the file's `model:` line carrying
`<PLACEHOLDER: owner-ruled runner literal>` until the owner fills it (C12,
Q11: the owner names the model for every scheduled surface); the runner
model literal in `.agents/loops/card-reconcile.md`, only if the owner moves
it (cf-205 C15 / AD-296 records — the loop files stay byte-frozen for agent
runs either way); and the chart/container deploys, which ArgoCD and the
forge container lane own after the PR lands — no runbook edit, listed so the
census is complete.

## The discrepancy, stated up front

The brief names **19** SDLC fleet ids; the machine-local file carries
**18**. The fleet key is `agents` (not `agent`), verified 2026-12-17 by
EXPLORE.md §A. The list below enumerates the 18 that exist; the owner
applies those 18 and reports the gap — no 19th id is guessed into existence.

## How to edit the file (caveats)

- Path: `~/.config/opencode/opencode.json` (~222 KB).
- The file is **JSONC** — it carries leading `//` comments, so a plain
  `json.load` fails; strip comments (or edit by hand) before parsing.
- Several `.bak-*` siblings sit beside the file; they are the owner's
  backups. Take a fresh backup before editing; do not "clean up" the
  siblings as part of this work.
- `~/.config/opencode/agents/` exists and is EMPTY — nothing to remove
  there.

## The 18 ids to remove from the `agents` block

The `mode: all` group (nine):

- `0-pipeline`
- `1-feature-generation`
- `2-dependency-map`
- `3-plan`
- `4-tdd`
- `5-write-code`
- `6-review`
- `7a-docs-user`
- `7b-docs-dev`

The primary (one):

- `pipeline`

The subagent group (eight):

- `dependency-mapper`
- `docs-dev`
- `docs-user`
- `feature-generation`
- `planning`
- `review`
- `tdd`
- `write-code`

## Notes on the removal

- The SDLC `review` id collides by name with this repo's standalone `review`
  agent (`.opencode/agents/review.md`). The collision is harmless — the
  machine-local fleet and the repo fleet are separate id spaces — and
  removing the machine-local `review` id closes the collision for good.
- Remove exactly these 18 ids and nothing else. Keep the Repo pipeline fleet
  untouched: every other entry in the machine-local file (and every other
  key — providers, permissions, the rest) stays exactly as it is.
- After the edit, verify the file still parses (with a comment-stripping
  parse, per the JSONC caveat) and that the `agents` block no longer carries
  any of the 18 ids.

## Live-board legs (AD-296 C04 — owner-applied, backup first, read back after)

Q9's ruling names these legs as the owner's AND adds the standing ask:
"remind me at the end I need to do that." The reminder is a duty of this
run — the plan file's `## Owner reminder owed at run end` section carries
it into the step-9 report and every PR body, and C15's completeness arm
proves the report's list and this runbook agree. Every leg below follows
the boards skill's Board-side cutover posture: take a board backup FIRST,
apply, then read the result back (a `get_custom_field`/`list_custom_fields`
read naming the field state you expected).

1. **Rename the `slug` custom field to `Sessions`.** The value format is
   unchanged — the append-only stack of combined `[<slug>](<session link>)`
   lines, newest LAST. WeKan has no field-rename verb through `dev-boards`,
   so this is raw-REST/UI territory: rename the field document (its `_id`
   must survive — every stored card value keys on it) and read the rename
   back through `list_custom_fields`.
2. **Delete the `Priority` field.** The serving-class input is inherited by
   the `Difficulty` + `Effort: <role>` dropdowns (owner Q7, 2026-12-17);
   the field's stored values are history. Delete via raw REST/UI (no
   `dev-boards` delete verb), then read the roster back — `Priority` must
   be absent.
3. **Delete the `Provider` dropdown field.** Per-card routing keeps riding
   the `Provider:` LABELS (`Provider: API` / `Provider: Local` — the labels
   and the provision engine's ensure stay untouched). Delete the field,
   read the roster back.
4. **Rename `Max sessions` to `Parallel Sessions`** — IF the owner applies
   the engine plan rather than the UI rename. The option strings stay
   `["1","2","4","6","8"]`; the engine's create/drift legs treat it as the
   renamed dropdown at the same spec position (letter `l`, so no stored
   option id moves).

**Option-id stability (verified against the engine's spec order at edit
time, 2026-12-17):** the mint rule is `cf259<letter><index>`, letter = the
field's position in `CUSTOM_FIELD_SPEC`. The deletions sit at opposite
ends and cancel — every surviving dropdown keeps its letter (`Difficulty`
a, the nine `Effort:` cells b–j, `Interactive` k, `Parallel Sessions` l) —
and `PRs` takes position `m`, the letter `Provider` just freed, minting
nothing (a text field carries no options). `Medium` is APPENDED to
`EFFORT_OPTIONS` (index 8, after `Skip`), so no existing option's index
moves. The owner's apply therefore mints ids for the NEW `Medium` option
on the nine `Effort:` cells and for `PRs` only — no live card's existing
answer is invalidated.

**Apply order note:** legs 1–3 are renames/deletes the engine does not
ensure (it never owned `slug`/`Priority` and no longer lists `Provider`);
leg 4 plus the `Medium` adds land through the `/wekan-board-provision`
additive apply the owner directs (the engine's dry-run plan names them;
the provision skill's step-3 contract governs). Until these legs land, the
provision engine reports the old roster as drift BY NAME — the designed
truth-teller, not a defect.

## Board-side cutover legs (AD-296 C05 — owner-applied, backup first, read back after)

The Bucket retirement's live-board consequence, in the boards skill's
MIGRATION ORDER LAW order — rules reference LABEL ids, never names, so the
order is load-bearing. Backup first, apply, read back after (the engine's
dry-run plan and a board label/rule read naming the state you expected).

1. **Run the `Pipeline:` label migration** — the `scripts/provision-board.py`
   engine plan creates each missing `Pipeline: <list>` label and its
   createCard/moveCard rule pair (the retired Bucket label family folded
   into this family, owner Q6). The old `Bucket: <list>` labels and their
   rule pairs keep running until the owner retires them — AFTER the import
   (step 2) references the new labels. The engine reports the surviving
   pair as drift by name: the designed truth-teller, not a defect.
2. **Import the current-generation rules-import artifact**
   `charts/wekan/rules/board-rules-v12.99-hitl-trim.json` (C05 produces it
   modify-only; never run against the live board by an agent) via
   Rules → Import JSON — ONLY after step 1's labels land. The import is
   APPEND-ONLY and non-idempotent: before importing, remove the stale
   createCard rule's checklist extras (or the rule itself), or the board
   ends up provisioning two checklist sets per new card. Read back: the
   imported rule's title and the five checklist sets (Lifecycle at twelve
   names, Human in the Loop at the three-item stop set, zero `checkItem`
   extras).
3. **Prune the Human in the Loop checklists on existing cards to the
   three-item stop set** (`Planning`, `Final Review`, `Deployment` —
   trimmed from the eleven-name mirror 2026-12-17, AD-296 C05).
   `delete_checklist_item` on UNCHECKED items of the card a run holds is
   the sanctioned agent leg; the rest of the prune is the owner's
   checklist work per
   `skills/wekan-board-provision/references/checklist-backfill-runbook.md`.
4. **Retire the old `Bucket:` labels and rule pairs** — only after steps
   1–2 land. Read back: no `Bucket: ` label survives on the board.

## Board legs (AD-296 C06 — owner-applied, backup first, read back after)

Q9's reminder duty heads these legs too: the owner asked to be told at run
end that the board legs are theirs — the plan file's
`## Owner reminder owed at run end` section carries the reminder into the
step-9 report and every PR body, and C15's completeness arm proves the
report's list and this runbook agree. Backup first, apply, read back after
(`get_card_details` on the control card naming the state you expected).

1. **Rename the control card's `Pipelines` checklist to `Running Pipelines`.**
   The `Pipeline Control` card in **Inbox** keeps its title and its
   live-enumerated `Pipeline:` label items; only the checklist NAME changes.
   Read back: the checklist must be titled `Running Pipelines`.
2. **Delete the `pipeline_cap:` machine line from the card's description and
   add the `board_url:` record line.** The numeric cap field is RETIRED
   (owner ruling Q8, 2026-12-17): the checked `Running Pipelines` items ARE
   the selection. The description gains one record-only line
   `board_url: https://boards.spencerslab.com` — the human-visible record
   that tracks the config value below; a mismatch between the two is
   REPORTED by the tick, never silently corrected, and no agent writes this
   card's description.
3. **Set `board.baseUrl` to `https://boards.spencerslab.com`** in the
   runner's `.pipeline/config.json` — a plugin-owned file no agent writes
   (the config value `https://boards.spencerslab.com` is named here for the
   owner; the plugin's shipped default is deliberately NOT that host).
   Ruled consequence (owner ruling Q14, 2026-12-17): until that value
   exists every composed link answers the fallback host — today's wekan
   host `https://wekan.spencerslab.com` — which is the owner's ruling, not
   a defect this run may close by editing `core.ts` or the live config.