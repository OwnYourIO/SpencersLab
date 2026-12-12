---
name: wekan-board-provision
description: "Provision or update the AI-Dev WeKan board structure idempotently — mirror Planning's lists from Backlog, ensure one Bucket: <list> label plus a createCard/moveCard rule pair per Planning list, ensure the Provider: API / Provider: Local and Research: Parallel labels, ensure Inbox exists in Backlog, and diff the createCard rule's checklist extras (12-item Lifecycle — merged `Kickoff (rename + worktree)` leading, `Pre Plan Research`/`Post Plan Research` around `Planning` — plus the 11-item Human in the Loop mirror, nothing default-checked) against the spec via a schema-2 snapshot. Use when asked to (re-)provision the board, when /wekan-board-provision runs, or when the action plan of scripts/provision-board.py must be applied through dev-boards or raw REST."
---

# WeKan board provisioning

`scripts/provision-board.py` is the offline engine: a board snapshot goes in
(`--fixture <snapshot.json>`, schema `wekan-board-snapshot/1`, or schema
`wekan-board-snapshot/2` when the createCard rule's checklist extras were
captured), one ordered, idempotent action list comes out. It never touches
the network and never reads credentials — every board mutation happens in
the apply steps below, gated by a human-confirmed plan.

## The spec the engine diffs against

- **Lists**: every Backlog list title is mirrored into the Planning
  swimlane, except the three never-mirrored lists (`Inbox`, `Awaiting
  Answers`, `Timeout`) — the engine's mirror exclusion is by title
  (case-insensitive). Lists that exist only in Planning (or Farm) are
  left alone — the sync never deletes a list absent from Backlog.
- **Bucket labels**: one `Bucket: <list>` label per mirrored Planning
  list, colored `darkgreen` — the board's "Bucket Color" swatch.
- **Rules**: per Planning list, two single-action rules —
  `createCard` and `moveCard` (creating a card fires `createCard`, not
  `moveCard`, so one rule is never enough). Every trigger carries the
  `swimlaneName: Planning` matcher: identical list titles exist in
  Backlog and Farm as separate list documents, and an unscoped rule
  cross-fires into them. WeKan rule actions take a fixed labelId with no
  substitution, which is why the design is one label and two rules per
  list, not one generic rule.
- **Provider labels**: `Provider: API` and `Provider: Local` exist.
- **Research: Parallel label**: the board label the coord's per-ask
  research split keys on exists, presence judged by name only like the
  Provider labels; `orange` is the palette default, an owner recolor
  survives — an ensure never recolors.
- **Inbox**: `Inbox` is a Backlog-swimlane list the engine ensures
  exists. It is NEVER mirrored into Planning and NEVER receives a
  `Bucket:` label or a rule pair — cards parked in Inbox stay
  unbucketed by design.
- **Awaiting Answers**: a list in the **In Process** swimlane the
  engine ensures exists (the pause-state placement ruling): the flow
  READS it as a pause state of an owned card, the pickup walk NEVER
  visits it, and Timeout-triage-style human ownership applies to its
  exits — only the reconciler moves a card IN (breach) and OUT (answer
  landed → `Executing`); humans may re-shelve. Like `Inbox` it is NEVER
  mirrored into Planning and NEVER given a `Bucket:` label or a rule
  pair — the mirror exclusion is by title (case-insensitive), so a
  human-placed Backlog homonym would not mirror either; it is not a
  Planning-vocabulary list.
- **Timeout**: the reaper-destination list in the **In Process**
  swimlane, likewise ensured (O3 = PROVISION BOTH, ruled 2026-11-23 —
  not optional), with the same never-mirrored, never-`Bucket:`,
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
  Research` either side of `Planning`, unchecked so the blank eight-name
  Lifecycle default governs), and Human in the Loop (the 11 stop-point
  names — Lifecycle minus the kickoff stage — unchecked; the OQ6 ruling and
  the owner's 2026-12-06 vocabulary ruling). Against a
  schema-2 snapshot the engine diffs the captured extras against this
  spec and, on drift, emits ONE `update_createcard_checklists` action
  naming the current-generation rules-import artifact
  `charts/wekan/rules/board-rules-v12.99-research-rounds.json`
  (the artifact is re-issued by whichever ticket moved the checklist
  vocabulary; the cf-124 13-item and cf-140 kickoff-merge artifacts, the
  cf-106 `board-rules-v12.65-dense.json` and the cf-96
  `board-rules-v12.65.json` it re-issued are all applied history). A board still
  carrying a retired Model(s) item name IS drift against this spec — the
  boards skill's transition alias governs how a card is *consumed*, never
  what the spec accepts.
  Against a schema-1 snapshot the spec is UNVERIFIABLE and the engine
  prints only a runbook note on stderr — a note is not an action.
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
`Bucket:` label immediately followed by that list's rule pair, the
Provider and Research: Parallel label ensures last — and resolve every
title to its live id at apply time (re-read structure after creating
lists/labels; never trust snapshot ids). The In Process `Awaiting
Answers` and `Timeout` ensures ride that same list-creations leg: their
`create_list` actions take the raw-REST recipe above when the step-3
probe shows the deployed catalog lacks `create_list`. That order already keeps every
label ahead of the rules referencing it; do not regroup the plan by
action type. Rule titles follow the convention
`Bucket: <list> — <activityType>` exactly as the engine prints them, so
the next dry run matches them case-insensitively and reports them as done.

- create a list: `POST /api/boards/:id/lists` with
  `{"title": "<list>", "swimlaneId": "<target-swimlane-id>"}`
- create a label: `POST /api/boards/:id/labels` with
  `{"name": "<label>", "color": "<color>"}`

An `update_createcard_checklists` action in the plan is **HUMAN-EXECUTED,
never applied here**: checklist extras on a rule are creatable only
through the WeKan UI wizard or Rules → Import JSON, never through any REST
or MCP call — that is why this leg exists as a runbook action. The agent
emits the recipe and stops: the owner takes a board backup FIRST, then
WeKan UI → Rules → Import JSON of the artifact the plan names
(`charts/wekan/rules/board-rules-v12.99-research-rounds.json`,
the v12.99 research-rounds vocabulary generation), which replaces the
createCard rule's extras with the five-checklist v2 shape — the 12-name
Lifecycle, the 11-name Human in the Loop mirror and **no** `checkItem`
extra, so nothing arrives checked. Import is append-only and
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
  given a `Bucket:` label or a rule pair.
- Awaiting Answers / Timeout contract: ensured in the In Process
  swimlane, never mirrored into Planning, never given a `Bucket:` label
  or a rule pair — the pre-apply jsonl degrade rows are the interim for
  the window before the owner's C19 apply, never a permanent design.
- The checklist-extras apply is human-executed and backup-gated: no
  agent path writes checklist extras, and the engine only prints the
  import runbook.
