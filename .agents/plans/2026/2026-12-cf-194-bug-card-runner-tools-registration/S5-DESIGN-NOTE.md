# S5 design note — how an AI-Dev card arrives with its kickoff answers ticked

Ticket `2026/2026-12-cf-194-bug-card-runner-tools-registration`, chunk C02, card AD-194, 2026-12-09.
Authority (`chunks/C02.md` Notes for dev): `RESEARCH.md` §Cross-round verification against the pinned
source (round 4) (`:760-786`) arbitrates every rule-engine mechanic here, then `EXPLORE.md` §4–§6,
`CARD.yaml`, `RULE-LIVE-KXjnRdcYeYMyrHa6q.json`. Decision record, not a second research document.

## The question, and what counts as an answer

How does a card come to carry its kickoff answers already ticked — for **every** create path (WeKan UI, raw
REST, board automation rule, `wekan-mcp create_card`), with **zero per-card work** at create time, **one
place** to change the defaults, and an **observable signal** when they did not land (`RESEARCH.md` §The
question)? Its acceptance set, from that section:

1. Model(s) `Qwen Flash` + `Local (gpu-ai)`; Lifecycle's nine arrival items (`Kickoff (rename + worktree)`
   through `Deployment`); Human in the Loop `Final Review` + `Deployment`; `Single Session`,
   `Follow-up cards created` and `Human in the Loop` left unchecked.
2. Zero per-card work at create time; the defaults live in exactly one place.
3. Idempotent and observable: a card whose ticks did not land is detectable and names which checklist failed.

Vocabulary and arithmetic, stated once (owner ruling Q5, `DECISIONS` D32; live read
`RULE-LIVE-KXjnRdcYeYMyrHa6q.json`): the repo moves onto the enabled rule's generation — Lifecycle is
**12 items / 13 stages**, because the merged `Kickoff (rename + worktree)` item drives two stages, and the
Human in the Loop mirror is its own nine names. Nine arrival items = the twelve minus `Single Session`,
`Follow-up cards created`, `Human in the Loop`; two arrival items there. `Session Rename` and `Worktree
Creation` are stages, never checklist items; a legacy card still carrying the split pair stays readable
through the boards skill's single Transition sentence; migrating live cards' item titles is an owner leg.

## The mechanism: the board's own rules engine

The automatic path, re-grepped offline at `v12.99` and `main` (round 4 row "automatic per-create rule path";
`DECISIONS` D16, D18): `Cards.after.insert` (`server/models/cards.js:1074,1077` at `v12.99`, `:1185,1188` at `main`;
REST creates `:1609`, `:1719` at `v12.99`, `:1787`, `:1923` at `main`) → `cardCreation`
(`models/lib/cardCreationActivity.js:4`) writes the `createCard` activity → `Activities.after.insert` →
`RulesHelper.executeRules` (`server/models/activities.js:58-65` at `v12.99`, call at `:62`; main block `:60-66`, call
at `:64`). One `createCard` rule therefore fires on **every** create path, the UI composer included, with zero per-card
action — which is what makes criterion (1) reachable at all. Manual `button` and `scheduled` triggers are separate,
activity-free kinds (`server/triggersDef.js:2-6`). Rule-generated activities do not fire secondary rules (`RESEARCH.md`
§C1), so the ticks must hang off that one rule: a "tick when the checklist appears" companion rule cannot exist.

Two further round-4 facts decide the artifact's shape. The tick is the item's `isFinished` flag
(`models/checklistItems.js:26-32`, writes `:125-131` at `v12.99`; `:33-39` and `:115-122` at `main`); `checkAll`/`uncheckAll`
read the correct `checklistId` and work today while `checkItem`/`uncheckItem` are silent no-ops (§The gating dependency); and
`addChecklistWithItems` inserts no `isFinished` at all, so no build pre-checks an item (§C1 [S7]).

## The gating dependency (owner-owned, named — not fixed here)

`performAction` queries `getChecklistItem({title, checkListId})` — capital `L` — while `ChecklistItems` documents
store `checklistId` (`models/checklistItems.js:48` at `v12.99`, `:55` at `main`): the equality matches nothing and
the guard swallows the miss. Sites: `server/rulesHelper.js:1049,1060` at `v12.99`, `:1090,1101` at `main`; the
durable-plan capture repeats it at `server/notifications/storedRulePlans.js:1665` at `v12.99` / `:1758` at `main`.
It is unreported upstream — no issue, no PR, 0 open PRs at the check date (`RESEARCH.md` §C1 [S6]) — and unfixed
at the newest release `v13.50` (`DECISIONS` D9; RESEARCH [S3][S13]). Per owner ruling Q9 **no draft**
issue or PR text is produced by this ticket (`DECISIONS` D11/D38) — the dependency is named here and filing is the owner's act.

## The ceiling, and the two-rule end state

`models/rules.js` `extraActionIds maxCount: 10` (`:60,66` at v12.99, `:61,67` at `main`) — a rule holds its
primary action plus ten extras, i.e. **11 actions per rule** (round 4 row "11-action ceiling"). The naive
acceptance shape is 5 checklist creates + 13 item ticks = 18 actions; with `checkAll` standing in for the
nine Lifecycle checks it becomes **5 + 8 = 13 actions**, which still exceeds 11. One rule can never carry
the acceptance set, even after the typo fix — and the live enabled rule `KXjnRdcYeYMyrHa6q` holds 6 actions
with 5 of its 10 extra slots spent, so it cannot grow into the answer either. The end state is **two
disjoint `createCard` rules, 5 + 8**, over separate checklists (cross-rule order is unspecified per
`RESEARCH.md` §C1 [X1 §Q4]; disjointness makes order irrelevant):

| rule | actions | shape |
|---|---|---|
| A | 5 | `addChecklistWithItems Model(s)` → `checkItem Qwen Flash` → `checkItem Local (gpu-ai)` → `addChecklistWithItems Services` → `addChecklistWithItems Type` |
| B | 8 | `addChecklistWithItems Lifecycle` → `checkAll Lifecycle` → `uncheckItem Single Session` → `uncheckItem Follow-up cards created` → `uncheckItem Human in the Loop` → `addChecklistWithItems Human in the Loop` → `checkItem Final Review` → `checkItem Deployment` |

Item titles are byte-exact from the live rule read, because `checkItem` neither trims nor substitutes.
C07 authors this as `board-rules-v12.78-kickoff-merge-2rule.json` and re-points `RULES_ARTIFACT`
(`scripts/provision-board.py:159`) at it — owner ruling Q6.

## The single place the defaults are declared

`scripts/provision-board.py` `CHECKLIST_SPEC[<title>]["checked"]` (`:108-149`; today only `Model(s)` `:145`
carries a name, Lifecycle and Human in the Loop are `checked: []` at `:147-148`). That one dict is the only
thing in the repo that declares a default: the drift auditor reads it, the import artifact is authored
against it, and `scripts/board-checklist-backfill.py` imports it rather than restating it. No second
defaults list is proposed anywhere in this note — that is AC 2.

One structural change rides the Q5 re-pin (C07): the Human in the Loop entry at `:148` aliases
`LIFECYCLE_ITEMS` (`:93-107`), so the mirror's names are inherited rather than chosen, and that split
thirteen-name list is not the live mirror — the mirror needs its own nine-name list. C08's server-side map is
*emitted from* this dict (below), never hand-maintained beside it, which keeps criterion (2) true after the
bridge ships.

## Why the artifact ships `enabled: false`

`enabled: false` is not a nicety; it is what makes the import order safe by construction (`DECISIONS` D33).
Against a build without the typo fix, rule B's `checkAll Lifecycle` fires — it reads the correct field —
while its three `uncheckItem` legs sleep, so Lifecycle arrives **all-checked**, including `Single Session`,
`Follow-up cards created` and `Human in the Loop`. That is a silent wrong default, strictly worse than
today's blank arrival: a checked `Deployment` flips the run variant and a checked `Single Session` changes
the loop, with nothing reported anywhere. Shipping both rules disabled means the owner may import whenever
and flip `enabled` only once a fixed build is running. The engine's dry run then describes an artifact whose
tick half is dormant until the fix ships, as a tested expectation (Q6), not a surprise.

Land order, every step owner-owned: upstream fix ships → the WeKan chart pin moves on the Renovate lane with
a human merge → the owner imports the two-rule artifact → **enables** the two rules on that fixed build →
reads the extras back (§The read-back). Nothing in this ticket performs or schedules any of it.

## The read-back that makes the hazard detectable

Extras are **readable** and **not writable** over REST, which is exactly why the audit is a proof and not a
hope (round 4 row on extras): GET serializes `extraTriggers`/`extraActions` through `serializeRule`
(`server/models/rules.js:76-80`), while POST reads only `{title, trigger, action}` (`:157`) and PUT writes
only title/enabled/trigger/action (`:209-240`). So extras can only be authored by the import, and whatever
is on the board can be read off it. Three reads, cheapest first (`RESEARCH.md` §Observability):

- `checklist_extras_drift()` (`scripts/provision-board.py:277-299`) compares a schema-2 snapshot's rule
  extras — items and the checked bag — against `CHECKLIST_SPEC` and names each drifted checklist
  (`"Lifecycle: checked […] want […]"`). After the land it is the standing proof that artifact == spec, and
  a rule enabled against an unfixed build surfaces there on the next snapshot.
- Card level: one `get_card_details` carries every checklist with per-item `finished` (that is the
  coordinator's `CARD.yaml`), and board-wide `preload_board` carries per-item `finished` for the kickoff
  vocabulary in one export call (`wekan-mcp` skill). Diffed against `CHECKLIST_SPEC[...]["checked"]`, a card
  whose ticks did not land names the failing checklist — criterion (3).
- Create level: `create_card(default_checked=…)` answers `{checked, missing, failed}` per checklist
  (`containers/wekan-mcp/wekan_mcp/server.py:669`, applier `:460`, poll constants `:456-457`).

The fix-landing gate is deterministic, not a judgement call: `grep -c 'checkListId:' rulesHelper.js` == 0 at
the candidate release tag is what "may we enable" means (`RESEARCH.md` §Observability 5).

## The interim bridge, and its exact edge

Until a fixed build runs, the only ticks that land come from paths an agent controls:

- `create_card(default_checked=…)` works today and reports per checklist — but it is a caller obligation,
  i.e. per-card work in disguise, so it does not satisfy criterion (2) (`RESEARCH.md` §Contradictions 5).
- C08 dissolves that into board-scoped server config (owner ruling Q10, `DECISIONS` D36): one env value read
  at import, consulted only when the caller passed no `default_checked`, and the value **rendered from
  `CHECKLIST_SPEC`** by a `--emit-create-defaults-env` mode of `scripts/provision-board.py` — the container
  cannot import a Python literal, so without that render leg the bridge ships the second defaults home.
- Its edge, accepted by the owner (Q11): the server is a REST *client*, so it observes nothing that does not
  traverse it. **UI and raw-REST creates stay unticked** until the fixed build lands. That gap is carried
  knowingly rather than papered over with a writer.

## What the alternatives cost here, and why they lose

- **Scheduled sweep** (a cron over `scripts/board-checklist-backfill.py` with a tick leg): the engine
  refuses tick state in three places — docstring `scripts/board-checklist-backfill.py:30`, argparse `:374`,
  and runbook `skills/wekan-board-provision/references/checklist-backfill-runbook.md:48-49` — because a
  checklist removal cascades item rows and their tick history (upstream #6816). It would add a new scheduled
  writer and a repo-scoped board PAT as an Actions secret, and a card picked up inside the interval still
  walks out unticked. Q11 refuses it outright.
- **A reconciler tick leg** doing the same work in-run: that is a doctrine amendment (the reconciler's write
  set is the Awaiting Answers / Timeout / answered-question Executing moves plus comments) and it puts a
  *model* in the tick write path where a cron would be plain code. Refused by Q11; the reconciler's
  card-shape duty stays **report-only**.
- **Webhook receiver**: no retry and no delivery guarantee, and a receiver that answers slowly stalls
  activity processing (`skills/wekan-api/references/webhook-data.md`) — so it fails (1) and (3) at once, for
  a chart + ApplicationSet + proxy route + `custom-values/` entry and a restart of the production board pod
  (`RESEARCH.md` §Round 2b C). `dispatchBot` is the only all-paths hook with retries and its semantics are a
  per-card handoff to a runner service: a heavyweight misuse of 13 checkboxes.
- **Manual per-card pass**: owner-rejected, and already what `default_checked` is.
- **Locally patched image**: forks a near-daily-release app and breaks the chart's Renovate-tracked pin to
  hand the lab a maintenance series for what upstream can merge in a day; that diff belongs upstream.
- **Card templates, `automaticallyOnCard` custom fields, v13 board templates**: they add fields or board
  structure, never ticks (`RESEARCH.md` §C2).

## The tick authority the owner authorized (Q8)

One narrow write class, worded as a new additive subsection of the boards skill — which C09 writes, leaving
that skill's never-mutate sentence byte-identical (`DECISIONS` D41): **set `isFinished` true** on the kickoff
checklists and nothing else. **Never** an un-tick, **never** a structural write (no create, rename or delete
of a checklist or item, no rule extras), **never** an item that records a human decision, **never** on a card
in **Executing**, **Awaiting Answers** or **Review**, and only with **read-back proof** afterwards. It is
exercised only by code that owns it: a create passing defaults, or a run settling the answer items of the
card it holds (the coordinator's AD-194 write-back is that shape). **Never** by a schedule and never as a
sweep — no loop tick leg, no `.forgejo` scheduled workflow, no model in a tick write path; the reconciler's
card-shape leg stays **report-only**.

## Owner-owned legs (named, not performed here)

- **Filing upstream.** The issue and the 3-token PR: **no draft** of either is produced by this ticket, and
  filing is the owner's act (Q9).
- **Fixed build, then import, then enable.** Wait for a release carrying the fix, the chart pin through
  Renovate and a human merge, the Rules → Import JSON of the two-rule artifact as board admin, then the
  enable, then the read-back above.
- **The `wekan-mcp` container fan and its three Renovate-managed `:v162` pins**
  (`services/dev/prod/values.yaml:486`, `services/gpu/prod/values.yaml:1251`, `:1288`), plus merge and sync.
  C08's map is inert until all of that moves, so no agent may claim a live effect from it (D36).
- **The existing-card backfill apply** onto the merged vocabulary: backup first, then `--yes` with
  `--backup-confirmed`, owner-executed (Q5, D34). Never an agent sweep.
- **Proof of C03** (a fresh reconcile tick answering `pipeline_status`) and scheduled-task decisions: owner.

## Retraction

Several identifiers earlier rounds of this ticket's own research asserted, with file:line citations,
do not exist in WeKan at `v12.99` or at `main`, and no decision above rests on them. They came from
superseded research on this ticket (rounds 1–2, struck by round 3, confirmed by round 4), recorded so
nobody re-derives:

- `subDefaultChecklists`, `subDefaultChecklistsId`, `CardDefaults.attachSubItems` and the
  `subtasks-checklist-add` endpoint: 0 hits in a full-tree case-insensitive `git grep` at both refs — the
  symbols are absent, not dead code (`RESEARCH.md` §Round 3 §Q5 verdict).
- `act-createCard`: exists only as **data** — i18n keys, release JSON, docs, test fixtures — because the engine composes the
  key as `` `act-${activityType}` `` at `server/models/activities.js:103` at `v12.99` (`main`: `activitySentenceKey(…)`,
  `:105`); rule-action names are data, so grepping source for one proves nothing (`DECISIONS` D20).
- `actCommon.js` and `triggerEngine`: `server/lib/engine/actCommon.js` is absent and `triggerEngine` has 0
  hits; neither tree has `server/api/` or `server/lib/engine/` (the refuted path) — `models/lib/` and `server/lib/` do exist.
- `_slim_rule`: absent from the WeKan clone at both refs, so no **WeKan-side** claim rests on it; it is this repo's
  wekan-mcp projection, verified at `containers/wekan-mcp/wekan_mcp/server.py:145` (extras `:161-162`; `:400`/`:407`).

The consequences that mattered: round 1's per-board defaults-store story, round 2's "there is no automatic
create hook" clause, and the earlier "rule extras are invisible" claim are all void — extras are hydrated on
read (`server/models/rules.js:76-80`), which is precisely why §The read-back works. Method lesson
(`DECISIONS` D17): grep the symbol before citing it — a line number is not evidence of existence.

## What this chunk changes

One file: this note. No suite, no generated surface, no board write, no chart pin, no container image, no
scheduled task. C07 owns the vocabulary and artifact re-pin, C08 the map and its render leg, C09 the boards
subsection this note points at; a `rulesync generate --check` no-op and green C01 suites prove that bound.
