# APPLY-LOG.md — cf-259 C02 board apply leg (dry-run → owner-gated apply → backfill → probes → verify)

Provenance (the always-link law): card **AD-259** `Me5zrCGQdWZ29nWCk` on board **AI-Dev** `TNQJ2BrXenZovngTS`,
run slug `cf-259-feat-drop-down-support`, this session
[cf-259-feat-drop-down-support](https://openchamber--main--spencerslab-claud--thehackmeister-coder.spencerslab.com/?session=ses_d893afee9ffeSxLU2cqRN0OxFN)
(`ses_d893afee9ffeSxLU2cqRN0OxFN`, `agent-dev-pr`, `-pr` lane). All board writes in this file happened under the
two owner rulings recorded below. No card was moved, no checklist, label, list, rule, `slug` or `Priority` value
was touched.

> **Landing note.** The five artifacts this chunk owns (`SNAPSHOT-pre-apply.json`, `SNAPSHOT-post-apply.json`,
> `BACKFILL-PROGRESS.jsonl`, `BACKFILL-READBACK.json`, this log) are in `/tmp/opencode/cf-259-C02/`, **not** in
> this ticket folder, because the dev lane's `edit` grant denies `.agents/plans/*/*` (see *Findings* F5). Every
> arm below was run against that directory via `TICKET_DIR`. `a6`'s `git status` leg is green because nothing in
> the repo working tree changed.

## 1. Captures and the engine's dry-run output

**pre-apply** capture — `SNAPSHOT-pre-apply.json`, `collected_at: 2026-12-14T20:35:00Z`, schema
`wekan-board-snapshot/3`, read-only through `dev-boards` in the skill's step-1 order (`list_boards` →
`get_board` → `list_swimlanes` → `list_lists` → `list_rules` → `get_rule` on the enabled createCard rule →
`list_custom_fields` → `get_custom_field` per field). Board facts it records: 4 swimlanes, 38 lists, 22 labels,
25 rules (6 `Std checklists + defaults` createCard rules, exactly one `enabled`: `CoM7AmLF95bcY7tmJ` *v12.99 ·
research rounds, no default check* — the enabled rule wins the `checklist_extras` capture per the skill's capture
law), 5 checklist extras, and **2** custom fields (`slug` text `RaNeqvh9YoT4nbkZ8`, `Priority` number
`fp5vnD5YrA7oAxPiK`).

Engine run on it, verbatim (`python3 scripts/provision-board.py --fixture SNAPSHOT-pre-apply.json --dry-run
--format text`), 13 actions, all field creates, nothing else — no list, label or rule action, no checklist drift,
no option drift:

```
create_custom_field "Difficulty" (dropdown: Default, Easy, Hard, Small, Medium, Large)
create_custom_field "Effort: coord" (dropdown: Default, Easy, Hard, Low, High, Urgent, Interactive, Skip)
create_custom_field "Effort: explore" (dropdown: Default, Easy, Hard, Low, High, Urgent, Interactive, Skip)
create_custom_field "Effort: research" (dropdown: Default, Easy, Hard, Low, High, Urgent, Interactive, Skip)
create_custom_field "Effort: plan" (dropdown: Default, Easy, Hard, Low, High, Urgent, Interactive, Skip)
create_custom_field "Effort: test" (dropdown: Default, Easy, Hard, Low, High, Urgent, Interactive, Skip)
create_custom_field "Effort: code" (dropdown: Default, Easy, Hard, Low, High, Urgent, Interactive, Skip)
create_custom_field "Effort: review-chunk" (dropdown: Default, Easy, Hard, Low, High, Urgent, Interactive, Skip)
create_custom_field "Effort: review" (dropdown: Default, Easy, Hard, Low, High, Urgent, Interactive, Skip)
create_custom_field "Effort: deploy" (dropdown: Default, Easy, Hard, Low, High, Urgent, Interactive, Skip)
create_custom_field "Interactive" (dropdown: Real Time, Async, None)
create_custom_field "Max sessions" (dropdown: 1, 2, 4, 6, 8)
create_custom_field "Provider" (dropdown: Local, OpenRouter)
```

The `--format json` plan (`PLAN-pre-apply.json`) carries the same 13 `create_custom_field` actions with
`"automatically_on_card": true` and the option lists as `CUSTOM_FIELD_SPEC` emits them. The plan and the projected
card write count (below) were shown to the owner before any write, and **Owner Gate 1** was answered
`Yes — apply the 13 creates`.

**post-apply** re-capture and the zero-action **verify**: `SNAPSHOT-post-apply.json`, `collected_at:
2026-12-14T21:20:00Z`, taken after both owner-gated legs. Its five structure sections (`swimlanes`, `lists`,
`labels`, `rules`, `checklist_extras`) compare **IDENTICAL** to the pre-apply capture — generated and asserted by
`build-evidence.py`, printing `structure-pre-vs-post: IDENTICAL` — which is the machine-checked evidence that no
list, label or rule was touched by this chunk. Only `custom_fields` moved: 2 → 15.

Zero-action verify line (skill step 4):
`python3 scripts/provision-board.py --fixture SNAPSHOT-post-apply.json --dry-run --format json` → **`[]`, 0
actions**. The same capture under `--format text` prints 0 lines (the single output line is the engine's stderr
note carriage; the action list is empty). a2 additionally requires the pre-apply plan to have been NON-empty, and
it was: 13 actions.

## 2. `tools/list` probe — the family degrade law

The deployed `dev-boards` catalog (a Code-Mode catalog read, not the repo source) registers all three verbs this
leg needs, so no raw-REST degrade was required and none was emitted:

| verb | verdict |
|---|---|
| `create_custom_field(board_id, name, type, settings?, show_on_card?, automatically_on_card?, show_label_on_minicard?, show_sum_at_top_of_list?)` | present |
| `get_custom_field(board_id, custom_field_id)` | present |
| `set_card_custom_field(board_id, card_id, custom_field_id, value)` | present |
| `update_custom_field` / `delete_custom_field` | **absent** — options are final at creation, which is why `custom_field_options_drift` stays HUMAN-EXECUTED |

Applied order was the emitted order: 13 `create_custom_field` calls, nothing else, then `list_custom_fields`
re-read (never trusting snapshot ids). The roster after the apply is exactly 15 fields — `slug`, `Priority`, then
the 13 dropdowns in spec order — and a programmatic diff against `CUSTOM_FIELD_SPEC` parsed out of
`scripts/provision-board.py` reports `total fields: 15 | spec matches: 13 | mismatches: NONE | beyond-roster:
NONE`. Field ids as created: Difficulty `jET57ce259kTBLZYs`, Effort: coord `r3QuyJ3BT9utTPLtJ`, Effort: explore
`z4y5Xjxhzph962JNf`, Effort: research `Qxcy7SWTKwAFcRara`, Effort: plan `EKFEZJ895dx38KXF4`, Effort: test
`Fab6k3HjWG2WK5oBn`, Effort: code `qnJuybATj5jdpiKqn`, Effort: review-chunk `cG5WLkhFn8XcnfER9`, Effort: review
`RKeoxQyccMZ4CRqmy`, Effort: deploy `GktAW7fumGJtC9Knf`, Interactive `jJJnXREPpZKsC7sbW`, Max sessions
`Lbm8reGeh67wsvwM4`, Provider `gH27Gc2pGB5tRXYbZ`.

The first create attempt returned `WeKan 500 on /api/boards/TNQJ2BrXenZovngTS/custom-fields` and created nothing
(`list_custom_fields` still answered 2, so no partial state and no over-created field). The WeKan server log on the
home cluster (`default/home-wekan-67c5fc8769-457mx`) names the cause: `ValidationError: Dropdown items must be of
type Object (settings.dropdownItems.0) in customFields insertAsync`, at `server/models/customFields.js:137` — the
POST handler's `direct.insertAsync`. The pinned source (chart 12.99.0, `models/customFields.js`) defines
`settings.dropdownItems.$` as the two-key object `{_id: String, name: String}`. The apply therefore sent the
deployed shape with the spec's option texts and order unchanged; the first field was created alone and read back
before the remaining twelve were fired. See F1.

## 3. Backfill (Q6/D21) — target rule, excluded titles, write count

Target rule, resolved live (no ids hardcoded): **non-archived** cards whose swimlane is one the flow works —
`Backlog`, `Planning`, `In Process` — **minus** any card sitting in a list whose title is `Test`, `Finished`,
`Cancelled`, `Timeout` or `Awaiting Answers`. Live title evidence for the excluded lists: `Test` `jNYNdCPPkX8Bs95s4`,
`Finished` `DHw56fMKy3qyfudz4`, `Cancelled` `52dS3k7Kdk9EB5cJj`, `Timeout` `j8oCkEMX2Y2r8BiYS`,
`Awaiting Answers` `W39pzZXaTrNepMWAY` (all resolved from `list_lists`; `Cancelled` is the one list the deployed
`list_lists` projection returns with an empty `swimlane_id`, so it is off-flow by swimlane as well as excluded by
title). 10 non-archived `Farm` cards are off-flow and were never written; 50 archived cards were never written.

**write count**: 172 cards × 13 fields = 2,236, minus 80 `Provider` skips on cards with no `Provider:` label =
**2,156** `set_card_custom_field` writes. Per field: `Difficulty` 172, each of the nine `Effort:` cells 172
(= 1,548), `Interactive` 172, `Max sessions` 172, `Provider` 92 (81 → `Local`, 11 → `OpenRouter`, 80 left UNSET so
the ask-on-unlabeled kickoff law survives the sweep). Planning's "~90 cards" risk line is stale: the live set is
172, and the count shown at Owner Gate 2 was the measured one. **Owner Gate 2** was answered
`Yes — run the backfill` with that count in front of the owner.

Ruled values, all behaviour-preserving neutrals, written as option ids resolved from each field's live
`get_custom_field` settings — `Difficulty` `Default`; all nine `Effort:` cells `Default`; `Interactive`
`Real Time`; `Max sessions` `1`; `Provider` mirroring the card's own label:

```
cards × fields = 172 × 13 = 2,236 − 80 Provider skips = 2,156 writes
written 2,149 across four ordered passes + 7 on the repair pass = 2,156; failures outstanding: 0
```

Seven writes failed in the second pass (two `WeKan 500` on `Effort: code`, five `ReadTimeout` on the card read —
load flakes on a 262-card sweep). The additive filter re-derived the pending set on a fifth pass, found **exactly
those seven** cells (`Lw6S3nfjE8WxDrMQS`, `JH8MJ7iGvr3viDvtd`, `KgXgYg795swtZd7GM` → `Effort: code`;
`Lk7Ao8EcmyTLqNBBS`, `J8qJWJ878AhNR42b5`, `Lw6S3nfjE8WxDrMQS`, `KgXgYg795swtZd7GM` → `Effort: review-chunk`),
wrote all seven, zero failures. That is the resume ledger law demonstrated rather than asserted: an interrupted
pass repeats nothing already done and re-pends exactly what was lost.

Per-write proof is `BACKFILL-PROGRESS.jsonl` — 2,156 rows of `{card_id, field_id, option_id, verdict:"written"}`,
one per successful `set_card_custom_field`. The post-sweep card read is `BACKFILL-READBACK.json` (293 cards: the
172 targets with every ruled cell, 121 non-targets with none, 31 of the 50 archived cards included as a sample).
Both files are projections of that one fresh read pass, generated by `build-evidence.py`; the pass compared every
target cell against the ruled option id (**0 mismatches**) and every non-target card against the thirteen values
(**0 carriers**). Independently, 12 sampled archived cards carry none of the 13 values, and the arithmetic closes:
172 × 12 + 92 = 2,156 = the writes actually made, so the write set and the captured target set are the same set.

Additive-only was applied as a filter, not a promise: each card was read (`get_card`) before writing and any field
it already carried a non-empty value for was skipped. Zero cells were skipped (the thirteen fields did not exist
until minutes earlier, so no card could carry a value); no card lost or changed a value it had. An empty-string
value reads as UNSET for this filter — that is how the Leg-3 probe residue on AD-259 was cleared and then filled
with the ruled `Default` (see F4 for what clearing does and does not do).

## 4. Probe 1 — Q3, what a dropdown value stores (answer in one sentence)

On the deployed build a `set_card_custom_field` write to a dropdown stores the **OPTION ID**, verbatim and not the
option text — the raw read-back `stored value: "cf259a1"` on card AD-259 beside the field's

```
dropdownItems: [{"_id":"cf259a0","name":"Default"},{"_id":"cf259a1","name":"Easy"},{"_id":"cf259a2","name":"Hard"},{"_id":"cf259a3","name":"Small"},{"_id":"cf259a4","name":"Medium"},{"_id":"cf259a5","name":"Large"}]
```

resolves to the option `Easy`, so a consumer must resolve id → name through `get_custom_field`. Q3's ruled answer
(option id) is CONFIRMED; no prose change is needed. Calls, verbatim: write
`set_card_custom_field(board_id=TNQJ2BrXenZovngTS, card_id=Me5zrCGQdWZ29nWCk, custom_field_id=jET57ce259kTBLZYs,
value="cf259a1")` → `{"card_id":"Me5zrCGQdWZ29nWCk","custom_field_id":"jET57ce259kTBLZYs","value":"cf259a1","attached":false}`;
`get_card_details` read-back → `{"slug":"[cf-259-feat-drop-down-support](…)","Priority":null,"Difficulty":"cf259a1"}`.
The probe was then cleared with `value: ""` → `{"card_id":"Me5zrCGQdWZ29nWCk","custom_field_id":"jET57ce259kTBLZYs","value":"","attached":true}`,
and AC7 holds: AD-259 carries no leftover probe value — its `Difficulty` cell is now the ruled `Default`
(`cf259a0`) from the backfill, which ran after the probe was cleared. The probe deliberately ran BEFORE the sweep
touched AD-259 for exactly that reason: clearing after the sweep would have left an empty cell the coverage arm
rightly calls a miss.

## 5. Probe 2 — what `automatically_on_card=true` actually did (answer in one sentence)

It attached nothing to any existing card: AD-259, a card created long before the apply, read after all 13 creates
and before any write of mine still carried only `{"slug":"[cf-259-feat-drop-down-support](…)","Priority":null}` —
no `Difficulty`, no `Effort:` cell, no `Interactive`, no `Max sessions`, no `Provider` — so EXPLORE §2's
assumption (the deployed create ignores the always-on flag and backfills no card) is CONFIRMED on this build, and
Leg 2 is what makes the roster populated rather than merely provisioned. Corroborating receipts: the created field
document reads `automatically_on_card: true` but `always_on_card: false` (the flag that would backfill every card
is a different one, and REST create does not read it — the server docstring names `addToAllCards` as never run on
that path), and Probe 1's first write answered `attached: false` on a card that predated the field. **No card was
created after the apply during this run window**, so the "future card attaches the field" arm is NOT measured here
— it rests on the deployed source's own wording, and it is recorded as untested rather than as observed. Probing
it would have meant minting a throwaway card on the human's board that the sanctioned surface cannot delete, which
this chunk does not do.

## 6. Suite runs

```
TICKET_DIR=/tmp/opencode/cf-259-C02 bash tests/wekan-board-provision/apply-readback.sh   => (recorded in RESULT commands_run)
bash tests/wekan-board-provision/surface.sh                                              => (recorded in RESULT commands_run)
```

## Findings for C03/C04 and the follow-up ledger

- **F1 — the engine's emitted dropdown shape is rejected by the deployed server.** `custom_field_drift()` and the
  skill's step-3 recipe emit/send `settings.dropdownItems` as bare option STRINGS (the v9.99 shape); the pinned
  12.99 schema requires `{_id, name}` objects and answers `ValidationError` → HTTP 500 otherwise. The engine's
  DIFF logic is unaffected (the snapshot normalizes to option texts), so only the emitted apply payload and the
  prose recipe are wrong. `skills/wekan-mcp/references/call-shapes.md` L89 needs the same correction. Not C02's
  file to fix (no repo source is in this chunk's scope).
- **F2 — the option-label key is `name`, not `text`.** `BACKFILL-READBACK.json` therefore carries each stored
  `{_id, name}` pair plus a `text` alias equal to `name`, because the harness resolver
  (`apply-readback.sh` `readback.py ruled_forms()`) reads `text`/`value`. A suite author should accept `name`
  directly and the alias can go.
- **F3 — option `_id`s are not generated by the sanctioned create path.** The REST create stores the caller's
  items verbatim, so this apply minted deterministic ids `cf259<field letter><index>` (`cf259a0`…`cf259m1`).
  Every consumer that writes a dropdown value must resolve them from `get_custom_field`; nothing may hardcode an
  option id. `Random.id(6)` is what the upstream dropdown-items sub-endpoint would have minted instead.
- **F4 — `get_board` carries no `key`.** The deployed projection is `[id,title,permission,color,archived,labels]`.
  Plan D11 sources the future `ad-<n>-…` slug prefix from `get_board`'s `key`, so C04 must land the law with a
  real read path (a `boards`-side derivation from the card-number display prefix, or a wekan-mcp projection
  change) instead of a field the surface does not answer.
- **F5 — the dev lane cannot write its own evidence.** `.rulesync/subagents/{agent-dev-pr,agent-dev-local}.md`
  deny `edit` on `.agents/plans/*/*`, which is where C02's five artifacts live; a probe write of
  `permprobe.md` in the ticket folder was refused the same way, so the deny is the subtree, not a filename. Per
  the cf-77 precedent recorded in that same source comment (an over-reaching deny "forced shell-channel runbook
  writes twice"), this was NOT worked around: no `cat >` into the ticket folder, and no self-widening of the
  permission row (the compensating control makes an unruled `action: edit` row change CHANGES_REQUESTED). The
  fix is a dated, owner-ruled grant for the C02 evidence names in both dev twins in one commit, twin law, with
  `chunks/*.md`/`STATE.json`/`DECISIONS.md`/`FRICTION.md` staying denied.
- **F6 — `list_cards_in_list` is a trap for this leg.** It answers `label_ids: []` for every card (AD-259,
  which carries three labels, included) and silently omits archived cards, while `preload_board` carries real
  `label_ids` and reports archived cards explicitly. Any Provider mirror or archived guard built on
  `list_cards_in_list` reads every card as unlabeled and every archived card as absent. `get_card` is the
  authoritative single-card projection.
- **F7 — the ruled backfill law is silent on `Inbox`.** 8 non-archived Backlog/Inbox cards are inside the ruled
  set (only Test/Finished/Cancelled/Timeout/Awaiting-Answers and archived are held back), so the coordinator's
  Test-Writing-boundary follow-up drafts were included; the owner was shown this at Gate 2 and did not hold them
  back. `a3`'s coverage arm requires exactly this, since Inbox is not in `EXCLUDED`.
