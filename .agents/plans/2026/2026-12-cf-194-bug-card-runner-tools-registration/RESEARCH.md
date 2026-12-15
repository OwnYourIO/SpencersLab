# RESEARCH.md — AD-194 (S5): deterministic kickoff-checklist defaults for every card-create path

> Written by `agent-research` for card AD-194 (`v6c8SruQKhnFBamrs`), run
> `cf-194-bug-card-runner-tools-registration`, 2026-12-09. Skeleton landed first per the run's
> write-discipline mandate; this is the completed document. Method: STORM-style grounded research —
> every non-obvious claim carries a source [S#] (§Sources) or a repo anchor `path:line` re-read
> 2026-12-09. Builds on `EXPLORE.md` §4/§5 (not re-derived here) and on the multi-action-rule
> forensics of `2026-10-dep-wekan-v12-upgrade/RESEARCH.md` (cited as [X1]).

## The question

How can AI-Dev board cards arrive with their kickoff answers already checked,
**deterministically**, for EVERY create path (WeKan UI, raw REST, board automation rule,
`wekan-mcp` `create_card`), with **zero per-card work** at create time, **one place** to change
the defaults, and an **observable signal** when the ticks did not land?

Acceptance criteria (card AD-194):

1. Model(s) `Qwen Flash` + `Local (gpu-ai)`; Lifecycle the nine stages
   (`Kickoff (rename + worktree)` … `Deployment`); HITL `Final Review` + `Deployment`;
   `Single Session` (+ `Follow-up cards created`, `Human in the Loop`) unchecked.
2. Zero per-card work at create time; the defaults live in exactly one place.
3. Idempotent and observable: a card whose ticks did not land is detectable and reports which
   checklist failed.

## Recommendation (headline)

**The board rules engine is the only mechanism that can satisfy (1)–(3) for every create path —
and it is inert today on EVERY WeKan build, latest included: the `checkItem`/`uncheckItem`
field-name typo (`checkListId` vs stored `checklistId`) is still present on `wekan/wekan` `main`
(v13.50, released 2026-12) at three sites [S2][S3][S5], and the bug has never been reported
upstream — the issue/PR search comes back empty [S6]. The chosen design therefore has a hard
upstream dependency and an owner-owned sequence:**

1. **Single declarative home (agent leg):** the defaults live in
   `scripts/provision-board.py` `CHECKLIST_SPEC[...]["checked"]` (`:131-148`) — the one place the
   repo already treats as the source of truth, consumed by BOTH the rules-import artifact generator
   and the drift auditor (`checklist_extras_drift()` `:277-299` compares the imported rule's
   checked-extras against the spec per checklist). Update it to the acceptance set
   (`Model(s): ["Qwen Flash", "Local (gpu-ai)"]`, `Lifecycle: [nine stages]`,
   `HITL: ["Final Review", "Deployment"]`). No other file needs a defaults list.
2. **Cap-aware two-rule artifact (agent leg):** the current one-rule shape can NOT carry the
   acceptance set even once the typo is fixed — a rule holds at most primary + 10 extras
   (`extraActionIds maxCount: 10`, `models/rules.js` [S8]) = 11 actions, and the target needs
   5 checklist-creations + ~13 tick actions. It DOES fit as **two self-contained createCard rules
   over disjoint checklists** (cross-rule order is unspecified [X1 §Q4], but disjointness makes
   order irrelevant):
   - **Rule A (5 actions):** `addChecklistWithItems Model(s)` → `checkItem Model(s)/Qwen Flash` →
     `checkItem Model(s)/Local (gpu-ai)` → `addChecklistWithItems Services` → `addChecklistWithItems Type`.
   - **Rule B (8 actions):** `addChecklistWithItems Lifecycle` → `checkAll Lifecycle` →
     `uncheckItem Lifecycle/Single Session` → `uncheckItem Lifecycle/Follow-up cards created` →
     `uncheckItem Lifecycle/Human in the Loop` → `addChecklistWithItems Human in the Loop` →
     `checkItem HITL/Final Review` → `checkItem HITL/Deployment`.
     (`checkAll` uses the CORRECT `checklistId` lookup and works today [X1 probe table; S7];
     the partial selection then comes from `uncheckItem`×3, which needs the same typo fix.)
3. **Upstream fix (owner leg, public):** file the issue + a 3-token PR against `wekan/wekan`
   (`checkListId` → `checklistId` in `server/rulesHelper.js` L1090 + L1101 and
   `server/notifications/storedRulePlans.js` L1758 at today's main [S2][S5]). The bug is
   unreported upstream (0 relevant issues/PRs, 0 open PRs overall [S6]); the repo ships near-daily
   releases ([S1]), so a merged trivial fix reaches a chart bump fast. The chart lane is
   Renovate-trackable: repo pins `wekan 12.99.0` (`services/home/prod/Chart.yaml:39-48`), chart
   index already carries `13.50.0` [S13].
4. **Land order (owner leg):** import the two-rule artifact **only after** a build carrying the
   fix is deployed — importing earlier is WORSE than today for rule B (`checkAll` fires now,
   `uncheckItem` sleeps → Lifecycle arrives ALL-checked including `Single Session`). If an early
   import is ever wanted, the rule must sit `enabled:false` (PUT `/api/boards/:b/rules/:r` supports
   the flag [X1 §Q3]; import then pause has an unsafe window — prefer post-upgrade import).
5. **Verification:** disposable REST card → all 13 expected ticks present, three wanted-blank
   blank; then a fresh schema-2 board snapshot through `provision-board.py` dry-run reports
   **zero checked-drift** (`:292-298`), which is the standing proof that artifact == spec.

**Interim posture (until the upstream release lands):** UI-created and raw-REST-created cards stay
unticked — the research verdict is that NO zero-infra mechanism closes that gap on the pinned
generation (see Rejected candidates). Agent-path creates (the overwhelming majority on AI-Dev)
keep riding `wekan-mcp create_card(default_checked=…)`, which works today and reports per
checklist; turning that from caller obligation into board-scoped server config (C3) is the only
interim upgrade worth doing, and only as a proposed container change with an owner-owned
deploy/re-pin leg. Do NOT build the scheduled tick janitor (C4) as the primary — the card names
its doctrine cost and it fails criterion (1)'s arrival-time intent.

## Findings per candidate

### C1 — Upstream WeKan rule engine (`checkItem` extras + Rules → Import JSON artifact)

**Status 2026-12-09: dead on every build, unfixed and unreported upstream.**

- The typo class: `server/rulesHelper.js` `performAction` queries
  `getChecklistItem({title: …, checkListId: …})` (capital `L`) while `ChecklistItems` documents
  store `checklistId` — the equality matches nothing and the guard swallows it [X1 ROOT CAUSE,
  live-probed on the deployed board 2026-10-26]. Re-verified TODAY at three revisions:
  pinned **v12.99** `rulesHelper.js:1049,1060` [S4], latest release **v13.50**
  `rulesHelper.js:1090,1101` [S3], and **main** same lines [S2]. The durable-plan capture repeats
  it: `storedRulePlans.js` v12.99 `:1665` and main `:1758` [S5]. So the earlier three-token fix
  map still holds exactly, at NEW line numbers, and **no upgrade to date makes ticks land**.
- **Unreported:** GitHub search finds no issue or PR about the rule `checkItem` no-op; the
  `checkListId` code-string search returns only unrelated checklist work (#6816 item-deletion,
  #6813 drag report, etc.), and the repo has **0 open PRs** right now [S6]. Nothing is coming
  unless this lab files it.
- Full rule-action vocabulary v13.50 (34 actions enumerated from `rulesHelper.js`): the ONLY
  item-level tick actions are `checkItem`/`uncheckItem` (both dead); `checkAll`/`uncheckAll` work
  but are whole-checklist [S7]. `addChecklistWithItems` inserts items with no `isFinished` field
  at all — the rules engine cannot create a pre-checked item on any build [S7]. No newer action
  replaced the class in v13.x.
- **Capacity math (NEW constraint this research adds):** `models/rules.js` caps
  `extraActionIds` at 10 (so 11 actions/rule), unchanged from v12.99 to main [S8]. The live
  enabled rule (`KXjnRdcYeYMyrHa6q`, see C1-live) has 6 actions and 1 dormant tick; the AD-194
  acceptance set needs 5 creates + 13 naive ticks = 18 — **one rule can never hold it**, even
  post-fix. The two-rule disjoint split above (5 + 8) fits and is order-safe; this re-shape is
  mandatory in the artifact redesign.
- Alternate trigger paths are closed: rule-generated activities do NOT fire secondary rules
  (durable-plan cascade suppression, `syncActivityScope`) — proven live with the `TMP-PROBE`
  experiment [X1 §Q4 LIVE FINDINGS] — so a "second rule ticks when the checklist appears"
  (`addChecklist` trigger) cannot exist. Extras remain creatable ONLY through the UI wizard or
  Rules → Import JSON; the REST rule routes still handle a single inline action on main [S8][X1].
- **C1-live (fresh board read 2026-12-09, `dev-boards list_rules`):** the enabled createCard
  rule is `KXjnRdcYeYMyrHa6q` "Std checklists + defaults (v12.78 · kickoff merged)" — 6 actions,
  1 dormant `checkItem Model(s)/Qwen Dense`; three earlier merged generations sit
  `enabled:false` (`yQphoJdQWap3iWWRp`, `sJTNhD7s5HrrPpkTB`, `Wt2CRjuikgde6eFb7`, plus the
  pre-cf-124 `iacQY5QxQbPfzjgjR`). Its live Lifecycle is the **12-item kickoff-merged**
  generation (`Kickoff (rename + worktree),Exploration,Agent Decides Research,Planning,Test
  Writing,Chunk Development,Chunk Review,Final Review,Deployment,Single Session,Follow-up cards
  created,Human in the Loop`); its live HITL is 9 items. **The rule engine, once un-killed, can
  create exactly the acceptance vocabularies** — the card's acceptance set maps onto the live
  generation 1:1 (9 of 12 Lifecycle = everything but `Single Session`/`Follow-up cards created`/
  `Human in the Loop`; 2 of 9 HITL).
- Verdict: **C1 is the right mechanism and the single configuration home — but "the artifact +
  import" is NOT the whole answer today**: it requires (a) the upstream 3-token fix, (b) the
  two-rule cap-aware re-shape, (c) owner import post-upgrade. With those three it satisfies
  (1)(2)(3) for every create path including UI and raw REST, with zero per-card work and zero
  extra infra.

### C2 — WeKan-native extension points for per-board defaults

Checked against both the pinned v12.99 generation and current main:

- **Card templates: do not exist.** No template model in `models/` on main [S9]; v13.x grew
  BOARD templates (#6982, closed — "a board template applied to every new board", Admin Panel,
  off by default) — per-BOARD, for new boards' structure, not per-card ticks [S9].
- **Custom-field `automaticallyOnCard` / `automaticallyForAllCards`** (`models/customFields.js`
  L113-122 [S10]): adds the FIELD to new cards automatically; there is no action variant that
  touches checklist state. Not a tick mechanism.
- **Outgoing webhooks + small receiver:** `act-createCard` fires to a per-board integration;
  but the delivery contract kills determinism — **no retry, no delivery guarantee**, and the
  receiver must answer 200 immediately or activity processing stalls (upstream #5077)
  (`skills/wekan-api/references/webhook-data.md:18-19`). A card can therefore miss its ticks
  silently whenever the receiver is down — failing (1) and (3) at once. Plus: a new always-on
  service (deploy + credential + maintenance), and the receiver mutates cards — the same write
  class the card calls the janitor doctrine.
- **Bots (`dispatchBot` rule action): exists ON the pinned v12.99** (`server/bots.js` present at
  the tag, 155 lines; action in the v12.99 action set [S11]) and is the packaged webhook-with-
  retries: dispatch goes through `webhookQueue.js` (SSRF guard, signing, retries) and BotRuns
  track status [S11][S12]. It is the only server-native all-paths hook that survives receiver
  blips. BUT: its semantics are "hand this card to a coding-agent/CI runner" — it opens a BotRun
  per card, expects a runner service, question/reply UI, stop controls [S12]. Using it to set 13
  checkboxes is a heavyweight misuse: a new deployed runner whose entire job is the same janitor
  write class as C4 (just event-driven). Keep as documented fallback if the owner ever wants UI
  coverage BEFORE the upstream fix; not recommended.
- Verdict: nothing in WeKan (pinned or current) provides deterministic per-card create-time
  checklist defaults except the rule engine itself — which is the C1 path.

### C3 — `wekan-mcp` server-side board-scoped default map

Verified anchors (repo source, re-read 2026-12-09):

- `create_card(default_checked=…)` exists and works as documented: bounded poll
  25 attempts × 0.4 s ≈ 10 s awaiting the rule-created checklists, exact-title byte-match, PUT
  `isFinished`, response `default_checked: {<checklist>: {checked, missing, failed}}`, never
  rolls back, never creates checklists (`containers/wekan-mcp/wekan_mcp/server.py:669-722`,
  `_apply_default_checked` `:459-490`, poll constants `:456-457`) [L-anchors].
- Config is env-only (`server.py` env reads; `wekan.py:60-78` base-URL/token/login pair) ⇒ a
  board-scoped defaults map (e.g. `WEKAN_CREATE_DEFAULTS_JSON={"<boardId>": {...}}`) is a new env
  var ⇒ **container rebuild** (`.forgejo` `build-containers.yaml` fan, calendar tag) **+ deploy
  re-pin** (`services/dev/prod/values.yaml:486` currently pins `ghcr.io/ownyourio/wekan-mcp:v162`)
  — both owner-owned legs per repo rules; source-only edits change nothing live (EXPLORE §S4/S5).
- Coverage math: it would make EVERY agent-path create self-ticking (the reconciler/board-coord
  flow and every follow-up card), removing the caller obligation — but **UI and raw-REST creates
  bypass it entirely**, so it fails acceptance (1) ("any path") on its own.
- Config-home math: the map would restate the checklist defaults in a deployment env var — a
  SECOND place alongside `CHECKLIST_SPEC` — unless it is generated from the spec into the
  deployment values at land time (still two artifacts to keep equal, one more drift surface).
- Verdict: a genuine quality-of-life improvement for the dominant creation path and a legitimate
  PROPOSAL for this ticket to draft, but a partial mechanism with a rebuild+deploy cost and a
  duplicated config home. It cannot be the answer; under C1-final it becomes redundant for
  ticking (only its `missing/failed` reporting retains value at kickoff time).

### C4 — Scheduled / outside-the-agents tick-repair job

- Mechanics exist in-repo: Forgejo Actions DOES support scheduled triggers — `renovate.yaml` is
  the live precedent (`on: schedule: cron: '17 6 * * *'`; ROLE-membership job guard
  `if: contains(vars.ROLE, 'dev')`; header law: "Schedules are read from the default branch
  only") [S15-adjacent repo fact: `.forgejo/workflows/renovate.yaml:50-62`]. A tick leg would be
  a `board-checklist-backfill.py` extension run on that shape with the bot bearer as an Actions
  secret (`WITH_API=true` instance, `/users/login` token).
- The engine today refuses the job BY DESIGN: the backfill's scope law is additive-only —
  "tick state is never written" (docstring `:30`, apply-legs `:378-393`; module docstring ties
  the law to upstream #6816 tick-history loss on checklist removal) [L-anchor]. A tick leg
  breaks the "one file / insert-only by construction" contract its own suite probes, and needs
  a fresh guard set: never untick; never re-tick an item a human deliberately cleared (only
  touch cards created AFTER the rule's land date, or cards whose kickoff checklist is fully
  untouched); backup posture (owner-executed applies are `--apply --yes --backup-confirmed`);
  bearer in CI (new secret).
- Doctrine cost (the card names it, and the research confirms it is real): this is precisely the
  "edit other people's cards every hour" write class — a janitor, not configuration — and it
  collides with `boards/SKILL.md:62` "Agents never mutate board checklists or rule extras" and
  the reconciler's bounded write set (Awaiting Answers/Timeout/Executing + comments). It also
  fails criterion (1)'s intent: a card picked up inside the cron interval starts unticked and
  the pickup race decides who reads what.
- Verdict: mechanically buildable, doctrinally worst, and strictly dominated by C1 as the
  end-state. Its ONE salvageable piece is the **report-only** mode (list cards whose tick state
  differs from `CHECKLIST_SPEC.checked` with the failing checklist named — no writes) as an
  observability belt — see §Observability.

### C5 — Comparative evidence (how peers make defaults deterministic)

- **GitHub issue forms:** the template file itself carries top-level `labels:` / `assignees:`
  keys and the platform applies them AT CREATE time — configuration owned by the creating surface,
  checked into the repo, no post-create applier anywhere ("People who will be automatically
  assigned…"; "Labels that will automatically be added") [S16]. This is the shape criterion
  (1)+(2) describes: the default travels with the creation mechanism.
- **Jira Automation:** Atlassian's documented answer to "set defaults when an issue is created"
  is an Automation rule (trigger *Issue created* → *Edit issue fields*), and its docs state the
  same semantics as WeKan's rule engine — the trigger fires **after** the issue is saved, so
  event-apply is inherently slightly post-creation [S17]. Jira's rule engine CAN execute the
  field-edit (WeKan's cannot, until the typo is fixed); Jira additionally supports rule
  import/export as JSON — automation-as-code, the same pattern this repo already runs
  (`RULES_ARTIFACT` + snapshot + drift audit, `provision-board.py:149-159`).
- The shared lesson: the industry keeps the default in the platform's create-time rule/template
  configuration and keeps the artifact in source control; nobody who has that option runs an
  hourly field-writer instead — janitor sweeps appear only where the platform has no working
  create-time hook. That maps directly here: invest in UNBLOCKING the rule (upstream fix +
  cap-aware artifact), not in a writer.

## Rejected candidates (one paragraph each)

- **Raw webhook applier (outgoing webhook + receiver service):** fails (1) and (3) outright —
  delivery has no retry and no guarantee, so a receiver blip silently loses the tick event
  (`webhook-data.md:19`, upstream #5077) — and it introduces a permanently-running service plus
  the full janitor write class for what should be a board setting. Rejected in favor of C1 (which
  needs no new infra at all once un-blocked) and, if an interim must exist, over it anyway
  (Bots at least retries).
- **WeKan Bots / `dispatchBot` as the defaults applier:** real on v12.99 [S11] and the only
  server-native all-paths hook with retries — but its semantics are per-card handoff to an agent
  runner (BotRun docs per card, question/reply lifecycle, runner service to deploy and
  credential); using it as a checkbox-setter pays the janitor doctrine AND the service cost to
  do what one rule action should do. Rejected except as a documented "if the owner ever needs UI
  coverage before the upstream fix" fallback.
- **`wekan-mcp` board-scoped server-side default map (C3) as THE answer:** fails (1) (UI and raw
  REST bypass it), weakens (2) (defaults then live in an env var AND the rule artifact), and
  costs a rebuild + `services/dev/prod/values.yaml:486` re-pin for partial coverage. Worth
  drafting as an interim proposal for agent-path creates; not the mechanism.
- **Scheduled tick-repair (C4) as THE answer:** the janitor process — writes other people's
  cards on a clock, needs a fresh never-untick/never-overwrite-a-human's-clear guard set, breaks
  the backfill's insert-only construction contract, ships a bearer to CI, and still lets cards
  walk out unticked inside the interval (fails (1)'s determinism intent, bends (2)). It survives
  ONLY in report-only form (§Observability).
- **Per-card / per-run manual pass:** explicitly rejected by the owner; also redundant — the
  MCP `default_checked` caller pass already IS that, and it is precisely what the owner wants
  dissolved into configuration.
- **Forked WeKan image with the 3-token patch applied locally:** technically the fastest route to
  live rule ticks (the fix is three tokens [S2][S5]), but it permanently forks a near-daily-release
  Meteor app image, breaks the chart's Renovate-tracked image pinning (`wekan 12.99.0` → upstream
  tags), and hands the lab a maintenance series for what upstream can merge in a day. Rejected;
  the same 3-token diff should go UP as the PR instead.
- **Card templates / `automaticallyOnCard` custom fields / v13 board templates:** do not tick
  checklist items — templates are per-board structure (and v13-only), automatic custom fields add
  fields, not checks [S9][S10]. Not candidates for the acceptance set.

## Contradictions

1. **Prior expectation vs capacity math.** [X1] (2026-10-26) ended expecting "the day an upstream
   fix lands, the defaults start landing on every new card with zero board-side changes". True for
   ITS 2-tick set, false for AD-194's acceptance set: at 11 actions/rule max [S8], the CURRENT
   single-rule artifact can never carry 5 creates + 13 ticks. The plan must produce the two-rule
   disjoint split, so "zero board-side changes" is wrong — a board admin re-import is mandatory.
2. **Import-early hazard inverts the old advice.** A rule that is safe to have "dormant in place"
   today (all dead actions) becomes HAZARDOUS in the new shape if imported before a fixed build:
   its `checkAll Lifecycle` leg works today while its `uncheckItem` legs sleep → Lifecycle
   arrives ALL-checked. The old "keep it dormant in place" pattern must not be reused blindly.
3. **Three coexisting vocabulary generations.** Card acceptance text (`Pre Research`/
   `Post Research`) matches no live item; the LIVE enabled rule is the 12-item kickoff-merged
   generation with `Qwen Dense` tick; the REPO spec (`provision-board.py:94-148`) is the 13-item
   `Session Rename`+`Worktree Creation` split with `Qwen Dense`; the boards skill text mirrors the
   repo spec (`:20,50-52`). The plan must first re-pin ONE vocabulary (the acceptance set implies
   kickoff-merged + the new tick set); the provision-board drift engine will then loudly report
   any surface that disagrees — that is the design working, not a failure.
4. **Doctrine vs mechanism.** `boards/SKILL.md:62` "Agents never mutate board checklists or rule
   extras" contradicts C3/C4-style answers (both mutate) but is fully compatible with the
   recommended C1 design (the BOARD's own engine ticks; the only human/owner acts are the
   one-time import and the chart bumps). If the owner picks any interim applier, that law's
   wording (and the boards skill's DORMANT claims — EXPLORE §S4 cites `:20`, and the v2.1.4
   "INERT" wording trap EXPLORE §2 flags) must be amended in the same change.
5. **`default_checked` "works today" vs "zero per-card work".** The MCP belt satisfies arrival for
   agent cards ONLY because every caller remembers to pass the argument — a per-call obligation,
   i.e. per-card work in disguise. It is a bridge, not a satisfaction of criterion (2).

## Observability — detecting a card whose ticks did not land

Ordered cheapest-first; all are READS except the owner's one-time import:

1. **Per-create report (already live, MCP path):** `create_card`'s response
   `default_checked: {<checklist title>: {checked, missing, failed}}` — every wanted title lands
   in exactly one bucket, so a degraded tick is visible per checklist, never silent
   (`server.py:683-695`) [L-anchor].
2. **Per-card kickoff read (already live):** the coordinator dumps `CARD.yaml` from ONE
   `get_card_details` — EVERY checklist with per-item `finished` (wekan-mcp skill schema) — diff
   against `CHECKLIST_SPEC[...]["checked"]` and the run reports the failing checklist titles
   before any stage starts. Board-wide: `preload_board` carries `finished` per kickoff-vocabulary
   item in one export call.
3. **Artifact == spec audit (already live, the drift engine):** `provision-board.py`
   `checklist_extras_drift()` (`:277-299`) compares a schema-2 snapshot's rule extras — items AND
   checked bag — against `CHECKLIST_SPEC`, naming each drifted checklist
   (`"Lifecycle: checked […] want […]"`). After the C1 land this is the standing proof that the
   board's rule still equals the repo's single source.
4. **Board-wide card audit (report-only extension, cheap):** a read-only dry-run leg that walks
   live cards' kickoff checklists (via `preload_board`) and reports card ids whose tick state
   differs from the expected default since the land date — the janitor's EYE without its hand;
   repair stays `pipeline_claim`-bounded inside a run, or owner-run under the backfill's
   `--apply --yes --backup-confirmed` posture if ever given a tick leg.
5. **Upstream-watch (fix-landing signal):** the deterministic test for "may we import" is
   `grep -c 'checkListId:' rulesHelper.js` at the candidate release tag == 0 (main is 2 today
   [S2]); the releases feed is machine-readable and near-daily [S1].

## What this means for the plan

- **S5 deliverable (this doc) settles the mechanism question**: rule-engine final, two-rule
  cap-aware artifact, `CHECKLIST_SPEC["checked"]` as the single home, upstream 3-token fix as the
  un-blocker. `needs_research` for later agents: **no**.
- **Agent-side chunks this ticket can carry:** (a) update `CHECKLIST_SPEC[...]["checked"]` to the
  acceptance set and re-run the pinned suites (`tests/agent-perms/surface.sh` locktools is NOT
  affected; the `wekan-board-provision` / `cf96` cutover suites probe the spec+script coupling —
  EXPLORE §5 lists them); (b) author the two-rule artifact JSON into the ticket folder (5-action
  Rule A + 8-action Rule B, exact live titles byte-for-byte from `get_rule KXjnRdcYeYMyrHa6q`,
  remembering `checkItem` does not trim/substitute — [X1 §Q4] no leading spaces); (c) update
  `RULES_ARTIFACT` (`provision-board.py:159`) and the boards-skill DORMANT/default wording (the
  `:20`/`:50-52` lines — mind the 100 KB tool-output cap, EXPLORE §6); (d) draft the upstream
  issue + PR text (3 tokens + the probe evidence table from [X1]); (e) optionally draft the
  report-only tick-audit leg.
- **Owner-owned legs (do NOT plan as agent work):** filing the upstream issue/PR (public GitHub
  identity); the chart bump to the fixed release (Renovate lane, `services/home/prod/Chart.yaml`
  ×2 pins + alias); the Rules → Import JSON of the new artifact as board admin (the popup hides
  it under "Export selected" [X1]); the (optional) interim rulings — MCP default-map proposal
  adoption (container fan + `values.yaml:486` re-pin) and whether UI-created cards may remain
  unticked until the fix. The ticket's `Follow-up cards created` stage is UNCHECKED, so these
  asks ride the RESULT open questions and the final card comment, not new cards.
- **Sequencing trap for the plan:** do not land (b)+(c) as a LIVE import in any chunk — the
  agent-side artifact lands in the repo and waits; only the owner moves it onto the board, after
  the fixed build is running (contradiction #2).

## Sources

Upstream (all fetched & verified **2026-12-09** by `agent-research`):

- [S1] wekan/wekan latest release `v13.50` — https://github.com/wekan/wekan/releases (API
  `releases/latest`); tags v13.36…v13.50 within ~6 weeks ⇒ near-daily cadence.
- [S2] `server/rulesHelper.js` @ main — typo `checkListId:` at L1090 (`checkItem`) and L1101
  (`uncheckItem`) — https://raw.githubusercontent.com/wekan/wekan/main/server/rulesHelper.js
- [S3] `server/rulesHelper.js` @ tag v13.50 — same L1090/L1101 —
  https://raw.githubusercontent.com/wekan/wekan/v13.50/server/rulesHelper.js
- [S4] `server/rulesHelper.js` @ tag v12.99 (pinned generation) — typo at L1049/L1060 —
  https://raw.githubusercontent.com/wekan/wekan/v12.99/server/rulesHelper.js
- [S5] `server/notifications/storedRulePlans.js` — durable-capture typo: main L1758 /
  v12.99 L1665 — https://raw.githubusercontent.com/wekan/wekan/main/server/notifications/storedRulePlans.js
  (and …/v12.99/…same path)
- [S6] Upstream search, all 2026-12-09: issues for `checkListId` → 14 hits, none about rule
  actions (closest: #6816, #6813); `is:pr checkListId` → 2 old unrelated; repo open-PR count → 0;
  no issue mentions the rule checkItem no-op — https://github.com/search?q=repo%3Awekan%2Fwekan+checkListId
- [S7] Rule action vocabulary + `addChecklistWithItems` insert body (no `isFinished`) — main
  `rulesHelper.js` L1128-1147 and the 34-case `actionType` enumeration (same file as [S2]).
- [S8] `models/rules.js` @ main `extraActionIds`/`extraTriggerIds` `maxCount: 10` (L58-69); @
  v12.99 L60/66 same — https://raw.githubusercontent.com/wekan/wekan/main/models/rules.js ;
  REST routes still single-inline-action (route handlers + `rules.createRule` comment, same file).
- [S9] `models/` directory listing @ main (no card-template model; `botRuns.js`,
  `integrations.js` present) — https://api.github.com/repos/wekan/wekan/contents/models ;
  issue #6982 "Admin: a board template applied to every new board, REST included" (closed;
  board-level, v13.x) — https://github.com/wekan/wekan/issues/6982
- [S10] `models/customFields.js` @ main L113-122 `automaticallyOnCard` / field-add semantics —
  https://raw.githubusercontent.com/wekan/wekan/main/models/customFields.js
- [S11] `server/bots.js` @ v12.99 (155 lines, present at the pinned tag) and @ main (166 lines;
  dispatch-via-webhookQueue header comment: SSRF guard, signing, retries, runner edits through
  REST with own user token) — https://raw.githubusercontent.com/wekan/wekan/v12.99/server/bots.js
- [S12] Bots feature doc — board admin runner handoff, `dispatchBot` rule action, BotRun states —
  https://github.com/wekan/wekan/blob/main/docs/Features/Rules/Bots.md
- [S13] WeKan Helm chart index — `13.50.0` published (repo pins `12.99.0`) —
  https://wekan.github.io/charts/index.yaml
- [X1] `.agents/plans/2026/2026-10-dep-wekan-v12-upgrade/RESEARCH.md` §Q4 + ROOT CAUSE
  (live probe table: `checkAll` FIRES / `checkItem` no-op; cascade suppression; extras
  UI/import-only; byte-exact no-trim titles; import-popup location) — repo, landed 2026-10-26.

Live board (read-only via `dev-boards` MCP, **2026-12-09**):

- `list_rules TNQJ2BrXenZovngTS` — 23 rules; enabled createCard standard rule
  `KXjnRdcYeYMyrHa6q` (v12.78 kickoff-merged, 6 actions incl. dormant
  `checkItem Model(s)/Qwen Dense`); disabled generations `yQphoJdQWap3iWWRp`,
  `sJTNhD7s5HrrPpkTB`, `Wt2CRjuikgde6eFb7`, `iacQY5QxQbPfzjgjR`; 16 bucket
  create/move-label rules + 1 Research-label rule. `get_rule KXjnRdcYeYMyrHa6q` carries the
  verbatim live item strings quoted in §C1-live and §Recommendation.

Repo anchors (re-read 2026-12-09 in this worktree):

- `containers/wekan-mcp/wekan_mcp/server.py:449-490` (`_apply_default_checked` + poll
  constants), `:669-722` (`create_card(default_checked=…)`, response contract), env-only config;
  `containers/wekan-mcp/wekan_mcp/wekan.py:60-78` (env credential shape).
- `scripts/provision-board.py:94-148` (LIFECYCLE_ITEMS + `CHECKLIST_SPEC`, `checked` bags),
  `:149-159` (`RULES_ARTIFACT`), `:277-299` (`checklist_extras_drift` incl. checked-state
  comparison).
- `scripts/board-checklist-backfill.py:1-31` (additive-only law, "tick state is never written"
  `:30`), `:378-393` (owner-gated apply flags).
- `.forgejo/workflows/renovate.yaml:50-62` (schedule+ROLE precedent; default-branch-only law `:50`).
- `services/dev/prod/values.yaml:486` (`dev-boards` image pin `ghcr.io/ownyourio/wekan-mcp:v162`);
  `services/home/prod/Chart.yaml:39-48` (`wekan 12.99.0` ×2 pins + `boards` alias).
- `skills/wekan-api/references/webhook-data.md:18-19` (no-retry contract, #5077 stall rule).
- `EXPLORE.md` §2, §4 (S4/S5/S6), §5, §6 (boards-skill wording lines, grant/permission surface,
  validation commands, 100 KB cap constraint).

Comparative (fetched 2026-12-09):

- [S16] GitHub Docs — issue-forms top-level `assignees`/`labels` auto-applied at create —
  https://docs.github.com/en/communities/using-templates-to-encourage-useful-issues-and-pull-requests/syntax-for-issue-forms
- [S17] Jira — Automation "Issue created" trigger as the defaults mechanism +
  fires-after-creation semantics — https://support.atlassian.com/cloud-automation/docs/jira-automation-triggers/
  and https://community.atlassian.com/forums/Jira-questions/Automation-prepopulate-fields/qaq-p/2481057

## Round 2b — where the applier lives: the three homes, costed in THIS repo

Appended 2026-12-09 by the round-2 agent (the consolidated document above had already landed; Round 3's
skeleton below is still being filled). The headline above is settled — the **rules engine** is the only
criterion-(1) satisfier and it is inert until the upstream 3-token fix ships — so this section costs the
*interim*, which §What-this-means lists as owner-optional ("MCP default-map proposal adoption (container
fan + `values.yaml:486` re-pin)") and §Observability item 4 as report-only. All anchors re-read in this
worktree today; nothing upstream re-derived.

### A. `wekan-mcp` board-scoped default map

Env-only config, read once at import, no reload: `server.py:45,54-58` (log level,
`WEKAN_MCP_READ_ONLY`), `:59-70` (`WekanClient()` + `validate()` at import — bad config kills the pod),
`:2155-2157`; `wekan.py:68-78` (`WEKAN_BASE_URL`/`WEKAN_TOKEN`/`USERNAME`/`PASSWORD`). No config file,
no board record ⇒ the map is **one new env var** (`<boardId> → {title: [items]}`) parsed beside
`READ_ONLY`, changed only by redeploy.

The applier already exists: `_apply_default_checked()` (`server.py:460-550`) — bounded poll `25 × 0.4 s`
(constants `:456-457`) for the async rule cascade, byte-exact titles so drift reports instead of near-matching,
creates nothing, already-checked is a no-op read, every wanted title in exactly one of
`{checked, missing, failed}`; `create_card` (`:669-722`, decorator `:668`) calls it per checklist. Diff: when
`default_checked is None`, read the map; the argument stays as an override. No new tool, no schema
change, **no agent permission row** (`dev-boards*` covers all writes; `toggle_checklist_item`
`:1021-1034` proves the verb is reachable today).

**Criterion (1) — cannot cover a non-MCP create, and that is architectural:** the server is a REST
*client*, so it observes nothing that does not traverse it (UI composer, raw REST, the board rule).
Every pipeline create is covered; human UI cards are not.

/**Live cost is four owner legs:** `Dockerfile` → the per-object fan
`.forgejo/workflows/build-containers.yaml:13-42` (calendar `yy.mm.N` + `:latest` + `:main`, N off the
object's own `containers/<name>/<20yy.M.N>` ledger via `scripts/forgejo-tag-state.sh`) → **three** live
pins at `ghcr.io/ownyourio/wekan-mcp:v162`
(`services/dev/prod/values.yaml:486` — the `boards:` server, i.e. the `dev-boards` endpoint;
`services/gpu/prod/values.yaml:1251` readonly, `:1288` admin), and those pins are **renovate-managed**
(`services/gpu/prod/values.yaml:1246-1248`) with hand-bumping barred by hard rule, so the sequence is
merge → fan → Renovate PR → human merge → ArgoCD sync. A new *non-secret* var goes in the MCPServer
`env:` list, not the Secret (dev `:503-507`: the CRD keys `spec.secrets` as a list-map on Secret name).
A source edit alone is inert, forever. Observability: the `{checked,missing,failed}` triple plus the
read-back of §Observability 1-2 — there is **no server-side tick log**, so an adopted map without item 4
leaves a silently-unmapped board indistinguishable from a correctly-un-ticked one.

### B. A scheduled applier outside the agents

`scripts/board-checklist-backfill.py` refuses tick state three times, by law: scope law `:30`
("…never repaired — the board owner's call. … **tick state is never written**"), argparse `:374-375`
("Insert-only by construction, **tick state is never a write target**, and a dry run performs zero
network calls"), runbook `…/checklist-backfill-runbook.md:48-49` ("existing ticks survive because the
backfill cannot re-tick"). The why is `:11-16` (removal cascades item rows and their tick history,
upstream #6816; item updates accept no `sort`) — a tick leg amends the contract *and* its suite.

Already in place, so **no new credential class**: `:269-272` demands `WEKAN_URL` + `WEKAN_TOKEN` from the
environment only ("never committed, echoed or logged"), writes via `:251-257`, `--apply` triple-guarded
(`:396-397`: BOTH `--yes` and `--backup-confirmed <ref>`), `WITH_API=true` live
(`services/home/prod/values.yaml:305-307`), backup-first owner-executed per runbook `:7,13-19`. To add: `isFinished: true` only (never un-tick; the absolute-value PUT makes re-runs no-ops), only titles
in the default map, skip cards in **Executing**/**Awaiting Answers**/**Review** (a run owns two, a human
the third), byte-exact titles, per card/checklist the triple.

**Forgejo: exactly one precedent** — `grep -n schedule .forgejo/workflows/*.yaml` returns only
`renovate.yaml:56-58` (`cron: '17 6 * * *'` + `workflow_dispatch`), job guard
`if: contains(vars.ROLE, 'dev')` (`:62`, narrow-on-unset ROLE membership) and the header law `:54`
("Schedules are read from the default branch only, so branch testing rides a manual dispatch run"): a new
`board-tick-sweep.yaml` cannot fire before it merges. Costs: a board PAT as a repo-scoped Actions secret
(the `FORGE_PUSH_TOKEN` precedent — non-admin, human-minted, repo scope), the capacity:1 lab runner
(queues behind the daily Renovate pass), and owner approval of a **new scheduled writer**.

**Reconciler: this is a doctrine amendment.** Two suites carry the governing sentence verbatim —
`tests/card-reconcile/surface.sh:147-149` and `tests/agent-perms/surface.sh:2742`, "the reconciler WRITES
the board, **bounded by doctrine** … the permission is the surface, the skill is the law" — and the
Reconcile section bounds its writes to the Awaiting Answers / Timeout / answered-question Executing moves
plus comments. A per-tick "edit other people's cards" class also puts a *model* in the tick path (it can
un-tick a human's box) where the cron is plain code. Both B variants act only **after** creation: (1)
holds up to the interval, a UI card is wrong between ticks.

### C. Webhook receiver — footprint only

Trio plus secrets: new `charts/<receiver>/` on the bjw-s app-template (75 exist; `charts/smtp-relay/` is
the nearest small-service shape) + an ApplicationSet values entry + a `services/proxy-local/prod/` route
(the board is on another cluster, so a reachable public host) + a `custom-values/` placeholder with the
Bitwarden UUID of the shared bearer. The deployed WeKan's env list
(`services/home/prod/values.yaml:302-313`) carries `WITH_API=true` **and no webhook flag** ⇒
`WITH_WEBHOOKS` / `METEOR_SETTINGS.webhooks.enabled` (+ `ALLOW_INSECURE_SELF_SIGNED_CERT` for internal
TLS), an admin-token `POST /api/boards/:boardId/integrations`, and a **restart of the production board
pod**. Rule actions are hard-coded (round 1), so the receiver derives all from the `act-createCard` body
plus its own map; and `skills/wekan-api/references/webhook-data.md:20-22` — "**No retry / no delivery
guarantee**", "Not every activity fires a webhook" — means C still needs B's audit. Largest footprint,
for immediacy that is not guaranteed.

### Settled for the planner

**1. Recommendation.** One config place: `provision-board.py`'s `CHECKLIST_SPEC[<title>]["checked"]`
(`:145` `"checked": ["Qwen Dense"]`, `:147-148` empty) — the headline already chose it and
`board-checklist-backfill.py:60-70` proves both engines import, never restate. Interim mechanism:
**home A**, its map derived from that spec, with the §Observability-4 read-back as a standing leg, not an
option. **B-by-Forgejo-cron** is the only non-rule route to UI creates and belongs in its own
owner-approved ticket — it needs amendment 2 and a new scheduled writer, so not a cf-194 chunk. **C:
against** on cost-vs-guarantee. Never plan these as agent work: upstream issue + 3-token PR; rebuild +
Renovate re-pin of the three `:v162` rows + sync; any board-env change or receiver deployment; the
doctrine amendment merge; Rules → Import JSON.

**2. Doctrine wording collision.** `boards/SKILL.md:62`: "**Agents never mutate board checklists or rule
extras** — … The one sanctioned agent-executed board-write leg is the `/wekan-board-provision` additive
apply the owner directs". Minimal grant = a **new subsection**, never an edit to that sentence: keep
never-mutate governing *structure* (add/remove/rename a checklist or item, the vocabularies, the rule
JSON — name `create_rule`/`update_rule`/`remove_rule`, `server.py:1079-1136`, still forbidden) and add
one authority for *tick state only* — set `isFinished` true on the kickoff checklists of cards not in
**Executing**/**Awaiting Answers**/**Review**, checked-never-unchecked, exercised only by the code path
that owns it. The axis moves from "no checklist writes" to "no structural writes, no un-ticks, no
human-decision items"; the sentence itself stays byte-identical because the tests read its neighbourhood.
Pins that break, by name:

- `tests/cf96-lifecycle/surface.sh` t6 (`:283-301` needs `13`, `Lifecycle`, `Human in the Loop`,
  `board-rules-v12.77`, `backup`, `createCard` + `never agent|human-only|human-owned`; `:303-333` then
  follows that cited artifact and fails unless it holds **exactly one** `checkItem` = Model(s) → Qwen
  Dense under `/2026-11-cf-124-feat-checklist-locks-dependency/`). So *both* "fix the defaults by editing
  that artifact" and "move the citation to the new two-rule artifact" redden t6 — the re-pin must land in
  the same change as `RULES_ARTIFACT` (`provision-board.py:159`). Other `v12.77` holder:
  `tests/wekan-board-provision/checklist-cutover.sh`.
- `tests/agent-board-coord/rulesync-surface.sh:1250-1251` (with `:1134-1135`): the 500-char
  `board-side cutover`→`human-owned` window must survive in source **and** generated mirror.
- `tests/wekan-board-provision/backfill.sh:187-188`: any planned action carrying `isFinished`/`finished`
  fails ("ticks are the human record"); `:399-408` (b8) requires the cutover section to keep naming the
  owner-run additive backfill + runbook tokens. A tick leg must be a separate flagged leg + suite update.
- `tests/card-reconcile/surface.sh:127-175` `contract.py`: the reconciler's exact grant rows (deny-all
  first, `read *` after the `*.env` denies, `skill`/`question`/`execute '*'`, one `dev-boards*`, no `dev*`,
  no `admin-*` allow, `opencode api` rows in order). A tick leg needs **no** new row.
- `tests/agent-perms/surface.sh:746-775` `locktools` (LOCK = the three registration verbs, in order; any
  extra `pipeline_*` row fails; `:748` still mis-says "four" per EXPLORE §5; the three-verb SET re-checks
  at `:1972-2000`): a tick must **not** be minted as a new `pipeline_*` verb.
- `tests/opencode/card-runner-registry.test.ts:2156-2191` g19: bans "THREE pipeline_*"/"three tools" in
  five files, requires `pipeline_reconcile_state`, `/b/<board_id>/ai-dev/`, a `/cards/…wrong|banned|never`
  sentence and `always-link|cardLink` in `boards/SKILL.md` — a trim-for-space rewrite reddens it.
- Size law: `.opencode/opencode.jsonc:1485-1486` `tool_output.max_bytes: 100000` vs `boards/SKILL.md` at
  129 592 B — new prose belongs in `pipeline-kickoff` (11 KB) or `pipeline-models` (13 KB); the boards edit
  must be roughly length-neutral. Re-run set from EXPLORE §5 stands.

**3. S8 landing.** Home: **`pipeline-models`** — the spawn contract (`boards/SKILL.md:178`) resolves
Model(s) "through `pipeline-models` (the mapping authority — cited, never restated)", so a spawn/runner
lane rule belongs there, citing the literal, never re-typing it (EXPLORE §S8: the reconcile read's records
carry no `model` field; the value's home is `.agents/loops/card-reconcile.md:5`
`model: gpu-ai/qwen3.8-flash-next-radiance`, readable by the reconciler's `read *`). A one-line pointer in
the boards Reconcile spawn paragraph is allowed ("both" is fine) but must cite, not restate. Must NOT
touch: the loop **body** (`:35-37` — body edits rotate loopFingerprint, the task lands
`loopApproval:"outdated"` with enabled forced false until the owner re-approves), the loop's `model:` row
(moves only by a fresh owner ruling), the reconciler's grant rows, the gate's four-name set
(`scripts/agent-board-coord-gate.sh:243`). For the batched round: `pipeline-models` has **no**
`long-context` route today (`:16-37`, `:62-65`), so S8-as-read is a new row and spawn-scoped-vs-wide is
unresolved.

**4. The `worktree_create` gap (F1).** Verified this session: the host catalog exposes
`tools.opencode.worktree_list`/`worktree_remove` and **no** `opencode_worktree_create` — the kickoff
`Unknown tool` is the host, not the grant, which is already correct and pinned
(`tests/agent-perms/surface.sh:456` `NAMING`, five allows in order, `opencode_worktree_create` first). An
allow row cannot register a tool the host omits, so **there is no repo-side fix**; the honest deliverables
are (a) record the host version pin as a fact (DECISIONS / FRICTION F1) and (b) enumerate the fallback in
`pipeline-kickoff:33`: `git worktree add --detach <path> HEAD` then the unchanged
`scripts/kickoff-mint-branch.sh <dir> <name>`. The tool already returns detached HEAD and the mint script
makes the branch, so the fallback differs by one command and `REJECT`/never-improvise survives precisely
because the command is written down.

### Reconciliation with C1–C4 above (read this before the C3/C4 sections)

The consolidated section above already reached the same two verdicts (C3 partial, rebuild-gated; C4
mechanically buildable, doctrinally worst). What this round adds, and the one place it corrects §Settled 1:

- **Corrections to the anchors the brief handed round 2:** `_apply_default_checked` is `server.py:460-540`
  (constants `:456-457`), `create_card` `:669-722`, and the backfill's tick law is the docstring line `:30`
  with the argparse restatement at `:374-375`. Round 2b above is written with these numbers.
- **What only this round grounds:** the *other two* live image pins (`services/gpu/prod/values.yaml:1251`
  and `:1288`, both `:v162` — a rebuild moves three rows, not one), the fact that those pins are
  **renovate-managed** (`:1246-1248`) so re-pinning is a Renovate PR the human merges and never a hand
  bump, the exact `env:`-vs-Secret placement rule for a new non-secret var (`dev/prod/values.yaml:503-507`),
  the concrete guard set a tick leg must carry, the webhook leg's **board-pod restart** (the deployed env
  list at `services/home/prod/values.yaml:302-313` has no webhook flag at all), and the full named-pin list
  for the doctrine edit, including the t6 artifact trap and the two `v12.77`-citing suites.
- **Drift correction to §Settled 1 (C3's strongest objection, accepted).** `CHECKLIST_SPEC` is a Python
  literal inside `scripts/`; the container cannot import it, so a `WEKAN_CREATE_DEFAULTS_JSON` env value is
  a **second artifact** unless it is *rendered* from the spec. If the planner takes home A, the plan must
  include a render leg — a script/test that derives the JSON from `CHECKLIST_SPEC[...]["checked"]` and
  fails if the value committed into `services/dev/prod/values.yaml` differs — otherwise A ships the exact
  drift surface C3 warns about, and the owner maintains defaults in two places by hand.
- **And C3's own conclusion holds:** under the C1 end-state (the fixed rule engine) A becomes redundant
  for ticking and keeps value only as the kickoff-time `{checked, missing, failed}` report. That makes A a
  *transition* purchase — worth taking only if the owner expects to be on v12.99 for another quarter, since
  it costs a container fan plus three pin moves.

## Round 3 — subDefaultChecklists viability (S5)

Question: is WeKan's per-board "subtask / default checklists" path
(`subDefaultChecklists`) a deterministic server-side answer for S5
("the five standard checklists arrive pre-ticked")? Findings below,
cited at the pinned build v12.99, with `main` deltas noted.

**HEADLINE — the round-1 premise is not real.** `subDefaultChecklists`,
`subDefaultChecklistsId`, `CardDefaults.attachSubItems`, an `act-createCard`
method, a `subtasks-checklist-add` endpoint, and an `isChecked` item field
**do not exist anywhere in the WeKan codebase at the pinned build.** Verified
by full-tree `git grep -i` over every file type at both refs:
`git grep -ni "subDefaultChecklist"` => 0 hits at `v12.99` (1f12b20,
2026-11-06) AND at `main` (bc2f841, 2026-12-09); same for `attachSubItems`,
`act-createCard` (outside test fixtures' webhook strings),
`subtasks-checklist-add`, and `defaultchecklist` (clone at
`/tmp/opencode/wekan-probe`, origin `github.com/wekan/wekan`). The
round-1 file:line citations are therefore not traceable to this build —
treat round 1's checklist-automation findings as unverified, and the
round-1 claim "checklist model carries per-item `isChecked`" as wrong:
the persisted item field is **`isFinished`**
(`models/checklistItems.js:26-32`, `type: Boolean, defaultValue: false`;
checked-state activity reads `doc.isFinished` at
`models/checklistItems.js:197-203`). What round 1 half-remembered is the
**subtask deposit** settings `subtasksDefaultBoardId` /
`subtasksDefaultListId` / `subtasksDefaultSwimlaneId`
(`models/boards.js:705/727/746`) — these only choose WHERE subtasks land,
they attach no checklists.

The question re-mapped: the real WeKan surface for "server-side checklists
at card create, with ticks" is the **board rules engine**. Its shape at
v12.99 (identical on main; cited v12.99 first):

### Q1 trigger coverage — REAL mechanism: rules on the `createCard` activity
Rules fire off the Activities collection hook: every activity insert runs
`RulesHelper.executeRules(activity)` (`server/models/activities.js:62`).
Card creation writes a `createCard` activity from `cardCreation()`
(`models/cards.js:4044-4049`), which is called from **`Cards.after.insert`**
(`server/models/cards.js:1074-1077`) — the collection hook, so it fires for
UI method creates, rule-created cards (`Cards.insertAsync` inside
`server/rulesHelper.js` `createCard` action), and server jobs; the REST
create routes insert through paths that also call `cardCreation`
explicitly (`server/models/cards.js:1609` for
`POST /api/boards/:boardId/lists/:listId/cards`, route at :1487; :1719 for
the bulk route at :1626), and the sync-replay lane carries its own
`cardCreationActivity` (`server/lib/syncRuleCreateCardCommand.js:6,17`).
The `createCard` trigger exists and matches `boardId/listName/userId/
swimlaneName/cardTitle` (`docs/API/Rules.md` trigger table;
`models/lib/cardCreationActivity.js:4`). So: YES — a board rule with a
`createCard` trigger runs for EVERY card created on the board, on every
path including UI and raw REST; no template/subtask variant gates it.
(The only deferral is `deferSyncRecording('create', doc)` at
`server/models/cards.js:1077`, the two-way-sync replay case, which emits
the activity through the sync command instead.)

### Q2 tick fidelity — YES, but only via follow-up actions, not at insert
`addChecklistWithItems` inserts items WITHOUT any checked state
(`server/rulesHelper.js:1087-1105`: inserts `{title, checklistId, cardId,
sort}` only — `isFinished` falls to schema default `false`). The rule
engine, however, runs a rule's extra actions **in order** in the same
execution (`executeRulesAtDepth`, `server/rulesHelper.js`: rule's own
action, then `ruleActionIds(rule).slice(1)` "further actions run in order
after the rule's own action", #4294 comment). `checkAll`
(`server/rulesHelper.js:1028-1034` → `checkAllItems()` at
`models/checklists.js:269-277`, which queries by the CORRECT
`{checklistId: this._id}`) ticks every item of a named checklist, and
`checkItem` (`:1042-1052`) is written to tick one item by name — but on the
pinned build **`checkItem`/`uncheckItem` are silent no-ops**: their query
passes `checkListId` (`server/rulesHelper.js:1049,1060`) while the stored
item field is `checklistId` (`models/checklistItems.js:48`), exactly the
typo the Recommendation headline flags, still present on `main`
(`server/rulesHelper.js:1090,1101`). So the engine as shipped can only tick
ALL of a checklist's items, never a subset; subset ticks become possible
only after the upstream typo fix lands and the pinned chart moves. Per-tick
activity writes are extra noise when it does work. `addChecklistWithItems`
is at `server/rulesHelper.js:1128` on main — same mechanism, same typo.

### Q3 shape cost — moot as asked; the real path does NOT add a sixth checklist
Because `subDefaultChecklists` does not exist, the "sixth checklist" worry
applies to nothing. The real rules path ticks the **existing five**
in place: `checkAll`/`checkItem` resolve their target checklist by
`title` + `cardId` on the card the rule just got (`server/rulesHelper.js:1029-1033`),
so the same rule that adds Services/Type/Model(s)/Lifecycle/Human in the
Loop (the shipped createCard extras) can tick named items inside them — no
extra checklist, and S5's acceptance wording survives. The residual shape
cost is the pinned-build defect from Q2: with `checkItem` no-oping on
v12.99, ONLY whole-checklist ticking (`checkAll`) works server-side, and
the board's acceptance set is subsets (9 of 13 Lifecycle, 2 of N Model(s),
2 of N HITL — the Recommendation's acceptance set) — so **on v12.99 as
shipped, the rules path cannot meet S5's tick criterion either**; that is
the C1 typo-dependency, independently re-confirmed here at the tag, not a
new objection.

### Q4 observability + config place
Nothing to observe for `subDefaultChecklists` (absent from the board
document; `get_board`'s `_slim_board` and `preload_board`'s export trim —
`containers/wekan-mcp/wekan_mcp/server.py:178-181, 1725-1760` — correctly
project no such field). The REAL config object is the board's rule set:
`GET /api/boards/:boardId/rules[/:ruleId]` hydrates the ordered extras as
`extraActions` (`server/models/rules.js:65, 80; routes :94, :119`), and
wekan-mcp already surfaces them — `_slim_rule` carries
`extra_actions`/`extra_triggers`/`enabled` (`server.py` `_slim_rule`,
cited by round 2 at :146; `list_rules`/`get_rule` at :392-407). So a tick
audit reads CONFIG via `list_rules` and RESULT (per-card `finished` flags)
via `preload_board`'s `checklists` projection. Repo-side homes: the tick
defaults belong in `scripts/provision-board.py` `CHECKLIST_SPEC` (the
`checked` key the Recommendation names, :108 ff.), drift extends
`checklist_extras_drift()` (:277; emitted at :367/:388) — applying them
stays the Rules→Import JSON runbook (`:24-26`: extras are "creatable only
through the UI wizard or Rules → Import JSON — never REST"; re-verified:
the POST route takes exactly one `action`, `server/models/rules.js:153-184`,
PUT replaces only the single `action`). No subdefault support is missing
from `provision-board.py` because there is nothing to support;
`board-checklist-backfill.py` keeps its "tick state is never written" law
(:30) — it backfills EXISTING cards, while S5 governs cards from creation
onward.

### Q5 verdict
**Not viable — the path does not exist.** `subDefaultChecklists` /
`subDefaultChecklistsId` / `CardDefaults.attachSubItems` appear nowhere in
WeKan at v12.99 or `main` (nor in any public WeKan doc per a web check —
the closest real feature is the manual UI "Copy Checklist Template to Many
Cards", wekan/wekan#904-era, a per-click action, not a create-time default),
so there is no configuration place, no trigger coverage, and nothing for
`provision-board.py` to manage on this path; any plan text leaning on it
must be struck. The genuine equivalent — the rules engine's ordered
`createCard` extras — does cover EVERY create path server-side including
UI-created cards with zero per-card human/agent action (Q1), ticks existing
checklists without adding a sixth (Q3), and is observable through
`list_rules` + `preload_board` (Q4); but on the pinned v12.99 its
subset-tick action `checkItem` is a silent no-op, so it meets S5 only after
the upstream typo fix + chart move. Round 3 therefore CHANGES NO
recommendation: the round-1 C1 design (two-rule artifact + `CHECKLIST_SPEC`
`checked` + import runbook, gated on the typo fix) and the round-2
three-homes costing stand, now with the C2-style phantom corrected to
"does not exist" rather than "exists, gated by `board.subDefaultChecklistsId`".

**Round 3 sources [R3-*]:** probe clone `/tmp/opencode/wekan-probe`
(origin `github.com/wekan/wekan`), refs `v12.99`=1f12b20 (2026-11-06; the
pinned app — `services/home/prod/Chart.yaml:39-46` chart `12.99.0`, two
instances incl. `boards` alias) and `main`=bc2f841 — files:
`models/boards.js` (:705/727/746 `subtasksDefault*`), `models/cards.js`
(:4044), `server/models/cards.js` (:1074, :1487, :1609, :1626, :1719),
`server/models/activities.js` (:62), `server/rulesHelper.js` (:1028-1105),
`server/models/rules.js` (:65-80, :153-184), `models/checklistItems.js`
(:12-48), `models/checklists.js` (:269), `models/lib/cardCreationActivity.js`,
`docs/API/Rules.md` (trigger/action tables); repo files:
`scripts/provision-board.py`, `scripts/board-checklist-backfill.py`,
`containers/wekan-mcp/wekan_mcp/server.py`. Web check: query
`wekan "subDefaultChecklists"` — zero hits for the identifier anywhere.

## Cross-round verification against the pinned source (round 4)

Arbiter: `/tmp/opencode/wekan-probe`; every line was independently re-grepped offline via `git grep`
at `v12.99` (1f12b20) and `main` (bc2f841, whose typo lines match [S2]). Cites are v12.99, main in
parens.

| claim | src | verdict | evidence |
|---|---|---|---|
| `subDefaultChecklists` store/routes; `CardDefaults.attachSubItems` "no call sites"; `subtasks-checklist-add` endpoint | r1 | **refuted** — symbols absent, not dead | 0 full-tree hits (any case) at both refs; no `server/api/` or `server/lib/engine/` dir at either ref (`models/lib/` and `server/lib/` do exist) |
| `act-createCard` route/method | r1 F1 | **refuted** | no code hit; the string exists only in i18n keys, release JSON, docs, test fixtures; code composes `act-${activityType}` (`server/models/activities.js:103`) |
| "manual button action at `api/boards.js:2995`; auto hook commented out at `actCommon.js:408`" | r1 F1 | **refuted** | `server/lib/engine/actCommon.js` absent; `triggerEngine` 0 hits; `execute('act-createCard'` 0 hits |
| "rule extras invisible to REST" | F3 | **refuted — readable, not writable** | GET serializes `extraTriggers`/`extraActions` via `serializeRule` (`server/models/rules.js:76-80`); POST reads only `{title,trigger,action}` (`:157`); PUT writes only title/enabled/trigger/action (`:209-240`) |
| "`isChecked` is the tick field" | r1 | **refuted** | 0 hits in `models/checklistItems.js`; field is `isFinished` (schema `:26-32`; writes `:125-131`) |
| 11-action ceiling | [S8] | **confirmed** | `maxCount: 10` on `extra*Ids` (`models/rules.js:60,66`; main `:61,67`) |
| `checkItem`/`uncheckItem` typo no-op | [S4] | **confirmed** | `checkListId:` `server/rulesHelper.js:1049,1060` (main `:1090,1101`); stored field is `checklistId:` (engine's own insert `:1101`) |
| automatic per-create rule path | r3 Q1 | **confirmed** | `Cards.after.insert`→`cardCreation` (`server/models/cards.js:1074-1077` at `v12.99`, `:1185-1188` at `main`; REST routes `:1609`,`:1719` at `v12.99`, `:1787`,`:1923` at `main`); activity `createCard` (`models/lib/cardCreationActivity.js:4`); `Activities.after.insert`→`RulesHelper.executeRules` (`server/models/activities.js:58-65` at `:62`; main `:64`) |

**Corrected mechanism picture.** Every create path (UI, raw REST, server job) writes a `createCard`
activity and the Activities insert hook runs the rule engine, so a `createCard` rule fires
automatically on ALL paths (manual `button`/`scheduled` triggers are separate, activity-free kinds:
`server/triggersDef.js:2-6`). At v12.99 `checkAll`/`uncheckAll` work (correct `{checklistId}`
lookup); `checkItem`/`uncheckItem` are silent no-ops via the typo — the headline's upstream-fix
dependency and capacity math hold. Extras are REST-readable (`serializeRule`), making
`scripts/provision-board.py`'s `checklist_extras_drift()` vs `CHECKLIST_SPEC` a sound audit home;
they are never REST-writable — authoring stays UI-wizard / Rules → Import JSON. Whether r1's anchors
described an older wekan layout: **unresolved** from this shallow clone; nothing in the
recommendation depends on it.
