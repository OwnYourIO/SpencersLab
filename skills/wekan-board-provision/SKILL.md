---
name: wekan-board-provision
description: "Provision or update the AI-Dev WeKan board structure idempotently — mirror Planning's lists from Backlog, ensure one Pipeline: <list> label plus a createCard/moveCard rule pair per Planning list, ensure the Provider: API / Provider: Local and Research: Parallel labels, ensure Inbox exists in Backlog, ensure the thirteen-dropdown + two-text-field custom-field roster, and diff the createCard rule's checklist extras (12-item Lifecycle — merged `Kickoff (rename + worktree)` leading, `Pre Plan Research`/`Post Plan Research` around `Planning` — plus the three-item Human in the Loop stop set, nothing default-checked) against the spec via a schema-2 or schema-3 snapshot. Use when asked to (re-)provision the board, when /wekan-board-provision runs, or when the action plan of scripts/provision-board.py must be applied through dev-boards or raw REST."
---

# WeKan board provisioning

`scripts/provision-board.py` is the offline engine: a board snapshot goes in
(`--fixture <snapshot.json>`, schema `wekan-board-snapshot/1`, or schema
`wekan-board-snapshot/2` when the createCard rule's checklist extras were
captured, or schema `wekan-board-snapshot/3` — schema 2 plus the custom-field
roster), one ordered, idempotent action list comes out. It never touches
the network and never reads credentials — every board mutation happens in
the apply steps below, gated by a human-confirmed plan.

## The spec the engine diffs against

- **Lists**: every Backlog list title is mirrored into the Planning
  swimlane, except the three never-mirrored lists (`Inbox`, `Awaiting
  Answers`, `Timeout`) — the engine's mirror exclusion is by title
  (case-insensitive). Lists that exist only in Planning (or Farm) are
  left alone — the sync never deletes a list absent from Backlog.
- **Pipeline labels**: one `Pipeline: <list>` label per mirrored Planning
  list, colored `darkgreen`. Dated (2026-12-17, AD-296 C05, owner Q6): the
  retired Bucket label family folded into the `Pipeline:` family — this
  engine's ensure is the sanctioned creation path for a missing
  `Pipeline: <list>` label on an OWNER-DIRECTED apply, while agents still
  never mutate a label on a card they do not hold and the boards skill's
  pickup-gate meaning is unchanged (the boards Board-facts `Pipeline:`
  sentence is that posture's single home — cited, never restated here).
- **Rules**: per Planning list, two single-action rules —
  `createCard` and `moveCard` (creating a card fires `createCard`, not
  `moveCard`, so one rule is never enough). Every trigger carries the
  `swimlaneName: Planning` matcher: identical list titles exist in
  Backlog and Farm as separate list documents, and an unscoped rule
  cross-fires into them. WeKan rule actions take a fixed labelId with no
  substitution, which is why the design is one label and two rules per
  list, not one generic rule.
- **Provider labels**: `Provider: API` and `Provider: Local` exist.
- **Research: Parallel label**: the board label exists, presence judged by
  name only like the Provider labels; `orange` is the palette default, an owner
  recolor survives — an ensure never recolors. Dated (2026-12-14, cf-259
  Q17/D24): the ensure stays and the runtime driver does not — the
  sessions-ceiling field (`Parallel Sessions` since AD-296 C04)
  subsumed the label's keying role and the coord's research loop reads the
  field now; deleting the label itself is P3 owner territory through raw REST.
- **Inbox**: `Inbox` is a Backlog-swimlane list the engine ensures
  exists. It is NEVER mirrored into Planning and NEVER receives a
  `Pipeline:` label or a rule pair — cards parked in Inbox stay
  unbucketed by design.
- **Awaiting Answers**: a list in the **In Process** swimlane the
  engine ensures exists (the pause-state placement ruling): the flow
  READS it as a pause state of an owned card, the pickup walk NEVER
  visits it, and Timeout-triage-style human ownership applies to its
  exits — only the reconciler moves a card IN (breach) and OUT (answer
  landed → `Executing`); humans may re-shelve. Like `Inbox` it is NEVER
  mirrored into Planning and NEVER given a `Pipeline:` label or a rule
  pair — the mirror exclusion is by title (case-insensitive), so a
  human-placed Backlog homonym would not mirror either; it is not a
  Planning-vocabulary list.
- **Timeout**: the reaper-destination list in the **In Process**
  swimlane, likewise ensured (O3 = PROVISION BOTH, ruled 2026-11-23 —
  not optional), with the same never-mirrored, never-`Pipeline:`,
  no-rule-pair posture. Until the owner's C19 apply lands both lists on
  the live board, the reaper's move leg degrades to a
  `.pipeline/timeouts.jsonl` row (and the breach move leg to an
  `awaiting-answers.jsonl` row plus a card comment, per the boards
  skill's degrade law) — a degrade, never a permanent design.
- **createCard checklist extras** (schema `wekan-board-snapshot/2` only):
  the multi-action createCard rule carries five extras — Services (19
  items: the derived `ls services/` folder half plus the six fixed
  non-folder work targets), Type (7), Model(s) (4, arriving unchecked —
  the rule carries no `checkItem` extra at all in this generation),
  Lifecycle (the 12 stage names in card order, `Kickoff (rename + worktree)`
  first and `Single Session` last, `Pre Plan Research` and `Post Plan
  Research` either side of `Planning`, unchecked so the blank nine-name
  Lifecycle default governs), and Human in the Loop (the 4 stop-point
  names — `Research`, `Planning`, `Final Review`, `Deployment`; the
  AD-296 C05 three plus `Research`, a direction stop, corrected 3→4 on
  2026-12-18, AD-309 C02 owner Q1, after the 11→3 trim of 2026-12-17 —
  the trimmed names staying legal Lifecycle
  stages — unchecked; the owner's 2026-12-18 vocabulary ruling). Against a
  schema-2 snapshot the engine diffs the captured extras against this
  spec and, on drift, emits ONE `update_createcard_checklists` action
  naming the current-generation rules-import artifact
  `charts/wekan/rules/board-rules-v12.99-hitl-corrected.json`
  (the artifact is re-issued by whichever ticket moved the checklist
  vocabulary; the hitl-trim, research-rounds, cf-124 13-item, cf-140 kickoff-merge,
  cf-106 `board-rules-v12.65-dense.json` and cf-96
  `board-rules-v12.65.json` envelopes are all applied history per the
  `charts/wekan/rules/README.md` Filename lineage). A board still
  carrying a retired Model(s) item name IS drift against this spec — the
  boards skill's transition alias governs how a card is *consumed*, never
  what the spec accepts.
  Against a schema-1 snapshot the spec is UNVERIFIABLE and the engine
  prints only a runbook note on stderr — a note is not an action.
- **Custom fields** (schema `wekan-board-snapshot/3` only): the board's
  roster is SIXTEEN fields (AD-377 C02) — the two agent-written TEXT fields
  `Sessions` (the `slug` rename; the engine never writes a value into either
  text field) and `PRs`, the board-side `Variant` text field, plus the
  THIRTEEN dropdowns the owner ruled for cf-259 (Q1/Q2/Q11) as adjusted by
  AD-296 (Q7/Q9: the `Provider` field retired, `Max sessions` renamed
  `Parallel Sessions`) and restructured by AD-377 C02 (owner Q2/Q3).
  In spec order — `Model Map`:
  Default, Easy, Hard, Fast; then the nine per-role
  model fields `Model: coord`, `Model: explore`, `Model: research`,
  `Model: plan`, `Model: test`, `Model: code`, `Model: review-chunk`,
  `Model: review-full`, `Model: deploy`, each Default, Easy, Hard, Low,
  High, Urgent, Interactive, Skip, Medium, Fast (`Medium` APPENDED 2026-12-17
  and `Fast` APPENDED 2026-12-19, never inserted — the minted option ids
  must not shift); then
  `Interactive`: Real Time, Async, None; `Parallel Sessions`: 1, 2, 4,
  6, 8 (the options are strings — a dropdown stores no int, consumers
  coerce); then `Coord`: Board PR, Local, Dep Mgr (born board-side outside
  the engine, so its create action carries the LIVE option ids verbatim —
  never cf259 mints); then the two TEXT fields `PRs` and `Variant` (no
  options, and their create actions carry no `dropdownItems`). Per absent
  field the engine emits one
  `create_custom_field` carrying its option list — dropdowns only; the text
  field's action carries no `settings` payload (`create_custom_field` takes
  it as optional, `{}` for non-dropdowns); per present DROPDOWN field whose
  stored `settings.dropdownItems` differ it emits one
  `custom_field_options_drift`, which is **HUMAN-EXECUTED**: a dropdown's
  options were final at creation through the older sanctioned surface; the
  AD-376 wekan-mcp verbs (rename / replace-options / delete) close that gap
  once their deploy chain lands, and until then the drift is reported for
  the owner/raw-REST leg. The text fields grade PRESENCE only — they carry
  no options to drift.
  Fields match by NAME, case-insensitively, and the engine never renames,
  retypes or deletes a field it does not recognize: a human-spelled near-miss
  keeps its spelling and a board field outside the roster is left alone.
  Against a schema-1 or schema-2 snapshot the roster is UNVERIFIABLE and the
  engine prints only a stderr note — again, a note is not an action.
- **Existing cards**: a separate offline engine,
  `scripts/board-checklist-backfill.py`, plans the additive,
  dry-run-by-default expansion of live cards' Lifecycle / Human in the
  Loop / Services checklists onto this spec; its apply leg is owner-run
  per `references/checklist-backfill-runbook.md` (board backup, then
  `--apply --yes --backup-confirmed`), never a provisioning step.

## Procedure

### 1. Collect the snapshot

Read-only through the `dev-boards` MCP server, in this order:
`list_boards` (match the title **AI-Dev**) → `get_board` (carries the
board labels) → `list_swimlanes` → `list_lists` (each item carries its
`swimlane_id`; group titles by it) → `list_rules`. Normalize into
`wekan-board-snapshot/1` JSON: `swimlanes` as name→id, `lists` as
swimlane-id→titles, `labels` as name→color, and rules as
`{title, trigger, action}` records — omit `"*"` matchers and resolve an
`addLabel` id to its label name. The engine keys on titles, not ids.

To capture schema `wekan-board-snapshot/2`, read the createCard rule's
checklist extras with `get_rule` (or the Rules UI export — rule checklists
are write-restricted to the UI/import path, never REST) and add a
top-level `checklist_extras` map: checklist name → `{items: [...names in
order], checked: [...names]}`. When same-titled `Std checklists + defaults`
rules coexist on the board the ENABLED rule wins the capture — reading a
disabled legacy twin reports phantom drift. If the rule read fails or the extras cannot
be captured, fall back to schema 1 — the engine then treats the checklist
spec as unverifiable instead of guessing.

To capture schema `wekan-board-snapshot/3`, read the board's field roster with
`list_custom_fields` and then each field's option list with `get_custom_field`
(projections differ: the list route carries only `{id, name, type}`), and add a
top-level `custom_fields` map: field name → `{type}` for a non-dropdown and
field name → `{type: "dropdown", settings: {dropdownItems: [...options in
stored order]}}` for a dropdown — either the option texts or the server's own
`{_id, name}` objects, since the engine compares option texts and reads both.
If any field read fails, fall back to schema 2
— the engine then treats the roster as unverifiable instead of guessing that
the board has no fields.

### 2. Dry run — the engine emits the action plan

```
python3 scripts/provision-board.py --fixture <snapshot.json> --dry-run [--format json|text]
```

The printed output IS the action plan and the dry run: deterministic,
offline, zero board effect. Show it to the human and get confirmation
before any apply step. An empty plan means the board already matches the
spec — report that and stop, there is nothing to apply.

### 3. Apply, tool-probe first

Probe the live tool catalog (`tools/list`) before applying anything: the
deployed build can lag the repo. `create_rule` is present in the deployed
dev-boards surface; `create_list` and `create_label` are NOT (the `:v87`
pin — ledger card L4 tracks the bump that makes the MCP path whole).
The repo source now carries `create_list`, `create_label`, and
`set_card_labels` (cf-89/cf-90 tooling plus the cf-96 C01 block); the
degrade below retires when the C10 pin-bump deploys — until then treat
the deployed catalog, not the source, as the truth. Apply through
dev-boards when the tool is present, otherwise emit the raw-REST fallback
recipes below for the human shell (`WEKAN_BASE_URL` + `WEKAN_TOKEN`, the
wekan-api skill convention) or route them through the admin-global-wekan
surface, and stop cleanly for human confirmation.

Apply the plan in its emitted order — list creations first, then each
`Pipeline:` label immediately followed by that list's rule pair, the Provider
and Research: Parallel label ensures, then the custom-field ensures last — and
resolve every title to its live id at apply time (re-read structure after
creating lists/labels; never trust snapshot ids). The In Process `Awaiting
Answers` and `Timeout` ensures ride that same list-creations leg: their
`create_list` actions take the raw-REST recipe above when the step-3
probe shows the deployed catalog lacks `create_list`. That order already keeps every
label ahead of the rules referencing it; do not regroup the plan by
action type. Rule titles follow the convention
`Pipeline: <list> — <activityType>` exactly as the engine prints them, so
the next dry run matches them case-insensitively and reports them as done.

- create a list: `POST /api/boards/:id/lists` with
  `{"title": "<list>", "swimlaneId": "<target-swimlane-id>"}`
- create a label: `POST /api/boards/:id/labels` with
  `{"name": "<label>", "color": "<color>"}`
- create a dropdown field: `POST /api/boards/:id/custom-fields` with
  `{"name": "<field>", "type": "dropdown", "settings": {"dropdownItems": [{"_id": "<caller-minted id>", "name": "<option>"}, ...]}, "automaticallyOnCard": true}`
  — on the pinned v12.99 server each item is an OBJECT, not a bare option
  string: the string form answers `ValidationError: Dropdown items must be of
  type Object (settings.dropdownItems.0)` → HTTP 500 (measured on the live
  apply, cf-259 C02). Send the action's `dropdownItems` exactly as the engine
  emits them: it mints every `_id` from the spec, in the grammar the live
  board's fields already carry, so an applier invents none. The create stores
  the caller's items verbatim, so those ids are what every later card write
  must carry — read them back with `get_custom_field` rather than assuming
  them.

A `create_custom_field` action rides that same owner-confirmed additive apply:
probe the catalog as above, take the `dev-boards` verb when the deployed build
registers it, otherwise the recipe. `automatically_on_card` in the plan is
recorded intent, not an effect — the deployed create ignores the flag and
backfills no existing card, so a card that must carry a value is attached with
`set_card_custom_field`, never by re-creating the field. A
`custom_field_options_drift` action is **HUMAN-EXECUTED** in the same shape as
the import leg below: no verb on the sanctioned surface edits a stored option
list, so the engine prints the difference and the owner closes it at raw REST
(`PUT /api/boards/:id/custom-fields/:id`, or that field's dropdown-item
routes) — the agent emits the recipe and stops.

An `update_createcard_checklists` action in the plan is **HUMAN-EXECUTED,
never applied here**: checklist extras on a rule are creatable only
through the WeKan UI wizard or Rules → Import JSON, never through any REST
or MCP call — that is why this leg exists as a runbook action. The agent
emits the recipe and stops: the owner takes a board backup FIRST, then
WeKan UI → Rules → Import JSON of the artifact the plan names
(`charts/wekan/rules/board-rules-v12.99-hitl-corrected.json`,
the v12.99 corrected-HITL vocabulary generation), which replaces the
createCard rule's extras with the five-checklist v2 shape — the 12-name
Lifecycle, the 4-name corrected Human in the Loop stop set and **no** `checkItem`
extra, so nothing arrives checked. MIGRATION ORDER LAW (rules reference
LABEL ids, never names): the engine's `Pipeline:` labels land FIRST, then
the import carries the artifact whose actions reference them, and only
then are the retired Bucket-family labels and rule pairs removed — an
artifact imported against a board that lacks the labels silently builds
rules that never fire. Import is append-only and
non-idempotent: the owner removes the stale createCard rule's extras (or
the rule itself) before importing, or every new card is provisioned twice.
This mirrors the boards skill's "Board-side cutover" steps:
checklist renames and the label ensures stay human-owned too — an agent
never mutates board checklists or rules.
The artifact itself is maintained as a repo file: a board-family pipeline run edits `charts/wekan/rules/**` under its scoped grant (cf-196), so a re-issued generation lands in-tree without a human transcription step — but the grant names the repo path only: a file grant is not a board licence, and UI → Rules → Import JSON stays the only path to the live board.

### 4. Verify with a zero-action re-run

Re-collect the snapshot (step 1), then re-run the engine on it (step 2):
expect ZERO actions. A non-empty second plan means an apply step failed
or the board drifted mid-run — fix the apply, never the diff.

## Invariants

- Additive-only: the flow never deletes, archives, or empties anything.
  A Planning list absent from Backlog stays exactly where it is.
- Case-insensitive title matching with never-rename behavior: the engine
  compares lower-cased, and a near-miss list keeps its human spelling —
  Farm's `Outside Proccess` typo survives untouched. Fixing spellings is
  a human edit, never a provisioning side effect.
- Inbox contract: ensured in Backlog, never mirrored into Planning, never
  given a `Pipeline:` label or a rule pair.
- Awaiting Answers / Timeout contract: ensured in the In Process
  swimlane, never mirrored into Planning, never given a `Pipeline:` label
  or a rule pair — the pre-apply jsonl degrade rows are the interim for
  the window before the owner's C19 apply, never a permanent design.
- The checklist-extras apply is human-executed and backup-gated: no
  agent path writes checklist extras, and the engine only prints the
  import runbook.
- Custom-field posture: the engine ensures a field EXISTS and reports a
  stored option list that differs — it never renames, retypes, re-options or
  deletes a field, because the sanctioned surface has no verb for any of that
  and a drifted list is owner/raw-REST work, not an apply step.
