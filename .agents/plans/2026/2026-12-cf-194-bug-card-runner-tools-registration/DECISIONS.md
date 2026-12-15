# DECISIONS — cf-194-bug-card-runner-tools-registration

Append-only. Coord writes; every entry names its evidence.

## Kickoff (2026-12-09T06:45:45-07:00)

- **D1 — every tier runs `gpu-ai/qwen3.8-flash-next-radiance-long-context`.** The card's
  `Model(s)` combo (`Qwen Flash` + `Local (gpu-ai)`) resolves the bare
  `qwen3.8-flash-next-radiance` per `pipeline-models`, but owner ruling AD-194 S8 is in
  force: spawned runs take the reconciler's own model, and the first spawn on the bare
  literal died in 326 ms with zero tokens. Subagent launches follow the same literal for
  the same reason (same catalog). Whether S8 means spawn-scoped or generation-wide is a
  batched plan-question round item; if the owner rules generation-wide, `pipeline-models`
  itself moves and this row stays as the record of why.
- **D2 — worktree minted through the git fallback.** `tools.opencode.worktree_create` is
  not registered in this host's Code Mode catalog (`Unknown tool`), so the kickoff used the
  `using-git-worktrees` fallback (`git worktree add --detach` at HEAD) followed by the
  sanctioned `scripts/kickoff-mint-branch.sh` (verdict `MINTED`). The mint/warm/move legs
  themselves ran exactly as `pipeline-kickoff` describes. This is itself AD-194 evidence:
  the tool-registration surface is missing more than the `pipeline_*` family.
- **D3 — Type `bug` is a coord best guess.** The card's `Type` checklist arrived fully
  unchecked, so no card answer exists. `bug` follows the card's own framing (two defects,
  D1 blocking). Slug `cf-194-bug-card-runner-tools-registration` therefore names folder,
  worktree, branch and session; the batched round confirms or replaces the type (a
  replacement renames the surfaces — recorded as the cost of minting early rather than
  blocking intake).
- **D4 — session origin resolved, not UNRESOLVED.** The launch brief carried
  `Session origin: UNRESOLVED`, but that was the reconcile session's missing grant: this
  run holds `bash scripts/session-origin.sh*` and the script resolved the origin. Links
  written by this run are full `/?session=` links per the Config constants law, never raw
  ids.
- **D5 — the launch brief's D1 withhold-on-blocker did not apply to this run.** All three
  registration verbs this run needs answered ok, so the claim, the move and the comment ran
  under normal doctrine; the owner override is recorded in `kickoff.claim.note` only as
  context. `pipeline_reconcile_state` really is absent here, which is the narrow shape of
  the defect this ticket fixes.
- **D6 — the reconcile session's uncommitted loop-file edit is out of scope.** The landing
  checkout carries uncommitted `M .agents/loops/card-reconcile.md` (the reconciler's own
  S8 leg) and a `board-rules-v12.78-kickoff-merge.json` change. This branch starts at
  `main` `5b968ceb7` and must not absorb or revert either; a chunk touching the loop file
  would collide with the owner's live edit (both loop files also carry the
  loopFingerprint rule), so the plan keeps the loop file body untouched.

## Grounding verdicts (2026-12-09, before planning)

- **D7 — D1's fix class is grant rows + docs truth + test re-pins, not a plugin rewrite.** The four verbs are
  declared once behind one capability gate (`.opencode/plugin/card-runner/index.ts:403-413`) that reads no agent,
  permission, model or size input, and `tests/opencode/card-runner-registry.test.ts:760-768` pins all four; the
  per-agent difference is the host's tool filter (D9). The card's "D2 is closed — do not widen permissions"
  governs the reconcile agent's `opencode api` **shell** rows, already allowed and proven live; the `pipeline_*`
  **tool allow rows** the D1 fix adds are a different permission action, so the fix sits inside the card's own
  ruling rather than being excluded by it.
- **D8 — row liveness rides `lastSeenAt`, and `firewall.ts` inherits a parent's verdict onto mapped children.**
  A session record is re-probed only while `row.status === "dead"`, so a `live` row never self-heals, and
  `lastSeenAt` refreshes only on `pipeline_*` verb calls: a coordinator with no reason to call one while a
  background child runs drifts to `dead` (06:47 last verb → 08:47 deadAt, alert fired, card untouched). That
  contradicts the repo's own doctrine (AGENTS.md "liveness derives from session records"; the boards verdict rule
  "absence is unknown, never death"; the lease-era 2 h reap gone). `agent-dev-pr`'s R14 exemption
  (`firewall.ts:166-172`) is the precedent for exempting a role from the mapped-child leg; the boards `Pipeline:`
  labels carry no engine meaning and are not that join. Mitigations in force: `pipeline_status` right before each
  child launch, and every child creating its deliverable file in its first few tool calls.
- **D9 — S5's mechanism.** Upstream WeKan cannot carry the defaults: the rule-action `checkListId`/`checklistId`
  typo is live at `main` `bc2f841` and tag v12.99 (`server/rulesHelper.js` L1090/L1101,
  `server/notifications/storedRulePlans.js` L1758), no upstream issue or PR exists, v13.50 gains nothing, and
  REST-created rules cannot carry extras at all (`rules.js` L157 reads only `{title, trigger, action}`). Only an
  `act-createCard` outgoing webhook plus a tick applier covers every create path, and that is always-on new infra
  ⇒ owner-owned and deferred. The agent-executable increment is the `wekan-mcp` board-scoped default map
  (source-side; the container rebuild and pin are the owner's) plus the design note naming the chosen mechanism,
  why the others lose, and the single place the defaults are configured.
- **D10 — `tools.opencode.worktree_create` has no repo-side fix.** It is host-provided and absent on host
  `@opencode/cli` 2.4.5 even where an agent's allow row exists (allow ≠ existence). The increment is documenting
  the sanctioned `using-git-worktrees` git fallback in `pipeline-kickoff`; this run used it
  (`kickoff-mint-branch.sh` → `MINTED`).
- **D11 — filing the upstream WeKan issue/PR is an owner leg.** The one-token-per-line fix
  (`checkListId` → `checklistId`) is known and small; outbound filing rights and timing are the owner's, so the
  ask reaches the batched round instead of this run's output.
- **D12 — `CARD.yaml` is written by `agent-plan` for this ticket.** The payload is a 22 KB description; a
  coordinator re-render would drift, and its write grants cover only its own state files plus `CARD*.yaml`, while
  the planner is the session that reads the board and writes the folder. The planner writes the dump from its own
  single `get_card_details` call; the `wekan-mcp` schema, folder and stamp rules are unchanged.

- **D13 — the rule ceiling and the import-order gate (S5).** WeKan caps a rule's action list at
  `extraActionIds maxCount: 10`, i.e. **11 actions per rule**, so the acceptance set (5 checklist creates + 13
  ticks) never fits one rule even after the upstream typo is fixed; it fits as **two disjoint `createCard` rules**
  (5 + 8) expressing Lifecycle's 9-of-12 with `checkAll` + `uncheckItem ×3`. Importing an artifact against an
  unfixed build is a silent wrong-default — `checkAll` fires while `uncheckItem` sleeps, so Lifecycle arrives
  **all-checked** — therefore the artifact re-issue and its import are an **owner leg gated on the fixed build**,
  with that ordering stated in the land sequence. `CHECKLIST_SPEC["checked"]` in `scripts/provision-board.py`
  stays the single declarative home for the default values. Live rule state today: enabled
  `KXjnRdcYeYMyrHa6q` "v12.78 · kickoff merged" (12-item Lifecycle, one dormant tick), three older generations
  disabled; rule extras are not readable over REST (`rules.js` L157 projects only `{title, trigger, action}`), so
  the repo's provision engine can never verify them.
- **D14 — S5's honest shape in this ticket.** No mechanism available to this run satisfies "every create path
  arrives pre-ticked": rule extras need an upstream fix, `act-createCard` is a manual button action rather than an
  automatic create hook, `subDefaultChecklists` is dead code (`CardDefaults.attachSubItems` has zero call sites at
  v12.99 and main), and a `wekan-mcp` board defaults map would need a rebuild plus a `dev-boards` re-pin and still
  miss UI creates. So S5 lands as the design note, the spec/artifact preparation, and the
  `create_card(default_checked=…)` bridge on the paths agents control (the Reconcile spawn-contract `agent-create`
  leg), with the fixed-build-gated rule path named as the real answer. A scheduled janitor is out except as a
  report-only audit.

- **D15 — three earlier claims on this ticket are REFUTED as phantom; this row is the correction of record.**
  Round 3's full-tree `git grep -i` at both `v12.99` and `main` finds **zero occurrences** of
  `subDefaultChecklists`, `CardDefaults.attachSubItems`, `subtasks-checklist-add` or `act-createCard`: those
  identifiers are not WeKan at all. Therefore D9's and D13/D14's references to an `act-createCard` action and
  D14's `subDefaultChecklists` verdict are void — discard them; and `scripts/provision-board.py`'s rule-extra
  audit is not permanently blind: extras are hydrated on the **read** path (`serializeRule` → `extraActions`,
  `server/models/rules.js:80`; `_slim_rule` passes them through) and only the **write** path drops them
  (`server/models/rules.js:153-184`), so `checklist_extras_drift()` can see what is configured. The item tick
  field is `isFinished` (**root** `models/checklistItems.js:26-32` at `v12.99`, `:33-39` at `main` — not
  `server/models/…`, whose `:26-32` is a `before.insert` `boardId` hook at both refs; corrected per the C02 round-4/5
  measurements at `1f12b20` and `bc2f841`), not `isChecked`.
- **D16 — what actually happens at card create, and why criterion (1) is reachable.** Rules fire from the
  Activities insert hook (`server/models/activities.js:62`), and card creation writes a `createCard` activity from
  `Cards.after.insert` (`server/models/cards.js:1074-1077`) plus the REST create routes — so a `createCard` rule
  covers **every** create path, UI included, with zero per-card action. `checkAll` works at v12.99; `checkItem`
  and `uncheckItem` are silent no-ops because of the `checkListId`/`checklistId` typo
  (`server/rulesHelper.js:1049,1060` at v12.99; `:1090,1101` at main; stored field
  `models/checklistItems.js:48` at `v12.99` (the same field is at `:55` at `main`; the `server/` tree's `:48` is an
  `ensureIndex` call at both). Consequence for S5: the rules-engine path is the real answer, gated on
  the upstream fix and an owner-applied import, and because the import hazard (fire `checkAll`, sleep
  `uncheckItem` → Lifecycle all-checked) is visible on a read-back, the plan's acceptance criterion for it must
  be a read-back audit, not an assumption. `create_card(default_checked=…)` stays the interim bridge for the
  create paths agents control.
- **D17 — method lesson kept where it can bite.** Two research rounds asserted `file:line` citations for
  identifiers that do not exist in the tree they claimed to read. Any claim naming a symbol must be checked by a
  grep of that symbol before it reaches a plan; a citation with a line number is not evidence of existence.

- **D18 — round 4 verified the mechanism picture offline; that table is this plan's authority.** At
  `/tmp/opencode/wekan-probe` (`v12.99` = 1f12b20, `main` = bc2f841): the automatic path is
  `Cards.after.insert` → `cardCreation` (`server/models/cards.js:1074,1077`; REST `:1609`, `:1719`) →
  `activityType: 'createCard'` (`models/lib/cardCreationActivity.js:4`) → `Activities.after.insert` →
  `RulesHelper.executeRules` (`server/models/activities.js:58-65`, call at `:62`; main `:64`); the action ceiling
  is `maxCount` 10 (`models/rules.js:60,66`; main `:61,67`); extras are hydrated on read
  (`serializeRule` → `extraTriggers`/`extraActions`, `server/models/rules.js:76-80`) and dropped on both write
  paths (`:157` POST, `:209-240` PUT); the tick field is `isFinished`
  (`models/checklistItems.js:26-32`, `check/uncheck/toggle` `:125-131`) with zero `isChecked` hits; the typo
  `checkListId:` stands at `rulesHelper.js:1049,1060` (v12.99) / `:1090,1101` (main) against the stored
  `checklistId:`. Refuted outright: `server/lib/engine/actCommon.js`, `triggerEngine`, top-level `lib/` and
  `server/api/` do not exist in either tree (each tree does contain ten directories named `lib`, among them
  `models/lib` and `server/lib` — so the rooted form is the only honest reading; measured by the C02 round-4
  reviewer at both refs), and `_slim_rule` is absent from the WeKan clone, so **no WeKan-side claim may rest on it**;
  the MCP-side projection of that symbol is repo-side and verified at `containers/wekan-mcp/wekan_mcp/server.py:145`.
  `act-createCard` exists only as data (i18n keys, release JSON, docs, test fixtures) because code composes
  `` `act-${activityType}` `` (`server/models/activities.js:103`).
- **D19 — research is closed.** Four rounds, three of them corrective; no further research deltas are owed to the
  plan. Anything still unprovable offline (whether round 1's anchors described an older WeKan layout) stays
  unresolved in `RESEARCH.md` rather than being promoted into the plan.

- **D20 — rule-action names are data, not source literals, so source greps cannot validate an artifact.** Round 4
  found `act-createCard` present as **data** (i18n keys, `releases/translations/*.json`, docs, test fixtures) and
  absent from code, because the engine composes the key dynamically as `` `act-${activityType}` ``
  (`server/models/activities.js:103`). Consequence for the two-rule artifact chunk: an action id in the artifact
  JSON is validated against the **live rule read** (`get_rule` on `KXjnRdcYeYMyrHa6q`) and the pinned docs, never
  by grepping WeKan source for the string — a zero-hit grep there proves nothing, which is exactly how the phantom
  round got made in the first place.
- **D21 — `RESEARCH.md` keeps its history; the round-4 table is the citation of record.** No agent rewrites another
  session's research prose to mark it superseded. Anything downstream that needs the refuted wording's status
  reads `RESEARCH.md` §Cross-round verification (`:760-786`), and the plan cites that section rather than quoting
  the superseded claims.

## Planning (2026-12-09T12:58:00-07:00, `agent-plan` = `ses_da3fc497effei4LdHnIrUQycWg`)

Nine chunks, five waves, in `2026-12-09-bug-cf-194-bug-card-runner-tools-registration.md`. The decisions below are the planner's; each names its evidence.

- **D22 — the D1 fix is two allow rows, and the coord family is already complete.** The host filters the
  callable set by the active agent's rows under a `*`-deny baseline (live: `agent-explore` 4/4 with no
  deny-all, `agent-board-coord-pr` 3/4 with three rows, `agent-card-reconcile` 0/4 with zero — EXPLORE §2,
  §Verification (c)). `agent-card-reconcile` therefore gains exactly `pipeline_reconcile_state` +
  `pipeline_status`, the two verbs its own body mandates (`:111-112`), and NOT `pipeline_claim` /
  `pipeline_release`: its body and the boards Reconcile doctrine both say it never registers and never
  retires a run, and a granted-but-never-called verb reads as an invitation. Corollary the plan states
  out loud: the coord family's 3/4 is the CORRECT shape, not a second defect — its duties are claim,
  release, status (EXPLORE §1, AGENTS.md's four-verb split into three registration verbs + one reconcile
  verb).
- **D23 — the suite meant to catch D1 was itself broken, in two ways.** `tests/agent-perms/surface.sh`'s
  A15 parity arm (`:1972-2000`) extracts the plugin's verb surface with `pipeline_[a-z]+`, which truncates
  `pipeline_reconcile_state` to `pipeline_reconcile`, and it then compares the plugin's whole verb surface
  against ONE role's row set — so it could never have held the four-verb truth. It is also latently red:
  the run aborts at A11 and never reaches A15. That is why a four-verb plugin and a zero-row reconcile
  agent coexisted for six days (`ad6f0601f` 2026-12-03). Re-pinned in C03 to four verbs + per-role row
  sets; the agents-sync "verify it landed" lesson, re-confirmed.
- **D24 — five shipped-red surfaces gate this ticket, so C01 repairs them first.** At `5b968ceb7`:
  `agent-perms` A11 (still pins the pre-`a5c16116c` `devpr` git denies), `standalone-agents` S3 (same
  superseded ruling), `noop-marker` N3 (`reconcile.ts:255` and `registry.ts:379` read `pipelineNoop`
  without joining N3's reader allow list), plus `provider-loops` t14 and `agent-board-coord/rulesync-surface.sh`
  c8, which flag this ticket's own folder because the once-per-ticket scope admit does not exist yet. Both
  scope walkers admit by **inline literal** (manifest-driven admits were rejected in c8's own comment: the
  plan folder is itself the scoped party), so the admit line is C01's work, not each chunk's.
- **D25 — the boards overflow is settled by a split, not a cap raise.** `.rulesync/skills/boards/SKILL.md`
  is 129 592 B against `tool_output.max_bytes: 100000` (`.opencode/opencode.jsonc:1485-1487`, raised once
  already for a ~75 KB body). C04 moves ~35 KB of late-stage sections to `skills/boards/references/`
  (the `agents-sync` pattern rulesync already mirrors), landing the body near 94 KB so C05's ~2.5 KB fits;
  raising the cap would lift every tool output's ceiling for every agent for the cost of one oversized
  skill. The tail-truncation premise is recorded as an observation C04 must take before and after, not as
  an assumption. Rejected: trim-only (a byte target with no named source), and moving `Card pickup` /
  `Reconcile loop` / `Card-driven kickoff` (runtime paths and pinned windows).
- **D26 — the card's D3 is a plugin fix here, because the only alternative is a retired mechanism.**
  A keepalive pulse would refresh `lastSeenAt` by calling a verb more often; `AGENTS.md` says liveness
  derives from session records and "nothing extends a registration … never revived by a pulse", so
  proposing one is proposing the lease back. C09 therefore makes `dead` require positive terminal evidence
  (the `outcome` stamp, the archived stamp, or an `EXEC_TERMINAL` event the plugin already observes) and
  refuses to inherit a parent's verdict onto a mapped child without the child's own evidence, with a
  must-still-die negative control so the zombie firewall is not weakened. Which leg to land is plan Q4,
  and whether it stays in this ticket is the owner's call.
- **D27 — vocabulary and arithmetic, decided against the live rule rather than the card.** The enabled
  rule read (`RULE-LIVE-KXjnRdcYeYMyrHa6q.json`, `get_rule` 2026-12-09) is the acceptance target: its
  12-item Lifecycle's unchecked trio is `Single Session`, `Follow-up cards created`, `Human in the Loop`,
  and its HITL mirror is the nine stop-point names. AD-194's own card carries an older tail
  (`Single Session, Pre Research, Post Research`, HITL 11) — drift evidence, not the target. The repo spec
  keeps its 13-item split `LIFECYCLE_ITEMS` (only `checked` bags change, in split names) and
  `RULES_ARTIFACT` still points at `board-rules-v12.77-13item.json`: moving the pointer or the artifact
  reddens `tests/cf96-lifecycle` t6, which follows the citation and demands exactly one `checkItem` —
  that re-pin is the cutover family's (plan Q5/Q6). The nine-items-vs-ten-names count is reconciled in
  words, never silently: `Kickoff (rename + worktree)` is two stages.
- **D28 — arrived default and blank fallback are two different things and stay two sentences.** The card's
  S4 ruling makes an ARRIVING card come pre-ticked with `Deployment` and HITL `Final Review` +
  `Deployment`; the BLANK fallback keeps today's nine stages without `Deployment` (`boards/SKILL.md:50-52`,
  the #124 declination at `:43`). A checked box is precisely the "explicitly checked box" `:52` requires,
  so the two rows do not contradict once the distinction is written; and a blank card that silently gained
  `Deployment` would flip every default run to the `-pr` variant, which is the outcome the owner declined
  in #124.
- **D29 — S5's shape for this ticket: decide, prepare, draft — never apply.** The mechanism is the rules
  engine off the Activities insert hook, gated on the upstream 3-token fix; the artifact must be two rules
  (11-action ceiling vs 13 needed); C07 authors it byte-exact from the live read and C02 drafts the upstream
  issue/PR as text. Homes A (`wekan-mcp` env map: four owner legs, three Renovate-managed `:v162` pins, no
  UI coverage), B (scheduled sweep: janitor doctrine, insert-only contract amendments, new board PAT) and C
  (webhook receiver: no delivery guarantee plus a production board-pod env change) are owner-decision
  options in the plan's Open questions, not chunks. No chunk of this plan touches the board, a container
  image, a chart pin or a scheduled task.
- **D30 — `CARD.yaml` provenance, and the verification that found a real drift.** One
  `get_card_details` call rendered the 26 976 B dump (16 fields in stored order, description 22 681 B /
  135 lines). Verification compared per-line byte lengths from the payload against the written file and
  found exactly one divergence — a dropped clause in the S4 `create_card` bullet — repaired and re-verified
  to zero. Two read-only `get_card` calls were used for that comparison only (aggregate and single-line
  reads, no second paste); the dump itself is the one `get_card_details` payload, and the writer deviation
  stays as D12 recorded it.
- **D31 — two path corrections for later agents.** The `wekan-mcp` skill is `skills/wekan-mcp/SKILL.md`
  (self-written, outside rulesync — C07 edits it directly); it is not `.rulesync/skills/wekan-mcp/`, which
  does not exist. And `agent-dev-pr`/`agent-explore` carry `shell '*' → ask`, so every command in every
  chunk file is spelled out: an unnamed command stalls an unattended run, which is how a documentation
  ticket comes to look like a hung one.

## Revision 2 — the owner's batched-round rulings (2026-12-09T13:05:00-07:00, re-planned by this session)

Thirteen answers, four of them deviating from my recommendation (`STATE.json` `batched_round.answers`). The rows
below are the resolutions those deviations force; they supersede the matching wording in D25, D27, D28, D29 and
in the first-revision chunks.

- **D32 — the vocabulary re-pin is IN scope and is one chunk (Q5, deviation).** The repo moves to the live
  merged 12-item generation: `Kickoff (rename + worktree)` is one Lifecycle item and `Session Rename` /
  `Worktree Creation` stop being checklist items (they stay STAGES). The re-pin is pre-authorized by the
  boards skill's own Transition text (`:58`: "the Board-facts enumeration and the pin families citing the
  thirteen-name mirror realign on the owner's follow-up ticket") — this ticket is that follow-up. Blast
  radius measured 2026-12-09 by grep, and it is why this is one commit: `scripts/provision-board.py`
  (`LIFECYCLE_ITEMS`, and HITL gains its OWN nine-name list — the live rule's mirror is nine items, not the
  thirteen it currently shares), `scripts/board-checklist-backfill.py` (imports the spec, never restates it),
  the boards skill's Board facts / Stage map / Blank defaults / Transition / cutover sections,
  `pipeline-role-coord`, `pipeline-kickoff`, `.rulesync/rules/overview.md` → `AGENTS.md`,
  `skills/wekan-board-provision/SKILL.md`, and the suites `cf96-lifecycle` (t6 `13` + `v12.77` +
  exactly-one-`checkItem`), `wekan-board-provision/{surface,checklist-cutover,backfill}` + its four fixtures
  (which carry `Session Rename`/`Worktree Creation`), `agent-board-coord/{rulesync-surface,agents-md}`,
  `coord-inwork`, `kickoff-branch`, `dispatcher`.
- **D33 — the split-tick half ships `enabled: false`, which dissolves the import-order hazard.** Q6 re-points
  `RULES_ARTIFACT` at the two-rule artifact, and the first revision's remaining risk was "imported too
  early ⇒ Lifecycle arrives all-checked". Authoring both rules **disabled** makes the ordering safe by
  construction: the owner imports whenever, and flips `enabled` only after a build carrying the typo fix is
  running; the plan states that `--dry-run` then describes an artifact whose tick half is dormant until that
  fix ships, as a tested expectation rather than a surprise.
- **D34 — old cards keep working through the Stage map, not through a second vocabulary.** The Stage map stays
  a STAGE table (thirteen stages, each with its checked/unchecked consequences); what changes is the item
  mapping: the merged `Kickoff (rename + worktree)` item drives both leading stages together, and the
  Transition subsection carries the one narrow compatibility sentence that a legacy card still carrying the
  two separate items reads each stage's row separately. Existing cards are therefore never rewritten by an
  agent — migrating their item titles is the owner's backfill apply leg (Q5), and the `--apply` posture
  (backup, `--yes`, `--backup-confirmed`) is unchanged.
- **D35 — the tick-state authority is authorized, bounded, and never scheduled (Q8 + Q11 read together).** A
  new boards subsection grants one narrow write class: set `isFinished` true, no structural writes, never an
  un-tick, never an item that records a human decision, never on a card in **Executing** / **Awaiting
  Answers** / **Review**, read-back proof required. Its live uses are the create-time
  `create_card(default_checked=…)` bridge and a run ticking the answer items of the card it holds (which is
  exactly the Q13 write-back: Services `agent context` + `Priority 5` on AD-194). Nothing scheduled consumes
  it: the reconciler's card-shape leg stays **report-only**, no `.forgejo` scheduled workflow appears, and no
  model sits in a tick write path. `boards/SKILL.md:62` itself stays byte-identical — the grant is a
  neighbour subsection, exactly the shape round 2 recommended.
- **D36 — home A is adopted as a transition purchase, with the second-artifact problem solved at the source
  (Q10, deviation).** `wekan-mcp` learns a board-scoped defaults map: one env var read once at import, and
  `create_card` uses it only when the caller passed no `default_checked`. The env value is **rendered from
  `CHECKLIST_SPEC`** by a new emit mode of `scripts/provision-board.py`, so there is still exactly one place
  where defaults are declared — the deployment value is a build artifact of the spec, never a hand-maintained
  twin. The chunk states as an acceptance criterion that the change is inert in production until the owner
  runs the container fan and the three Renovate-managed `:v162` pins
  (`services/dev/prod/values.yaml:486`, `services/gpu/prod/values.yaml:1251`, `:1288`) move through a
  Renovate PR and a human merge; no agent may claim a live effect before that.
- **D37 — both size halves, with different jobs (Q2, deviation).** The split stays (it removes the tail-risk
  and keeps the always-loaded contract inside one load), AND `tool_output.max_bytes` goes 100 000 → 160 000
  so the pre-split 129 643 B mirror and any single large read of it cannot truncate during the transition.
  Verified 2026-12-09: nothing outside `.opencode/opencode.jsonc:1483-1486` pins the old number, so the raise
  needs no suite re-pin — only the comment that prices it.
- **D38 — no upstream draft lands in this repo (Q9).** The typo fix stays a named, owner-owned external
  dependency of the design note, with the round-4 line anchors, and no file of drafted issue/PR text is
  produced. This removes a deliverable from the first-revision C02 rather than adding one.

- **D39 — revision 2 re-issued the chunk ids; this is the map that keeps the revision-1 records above readable.**
  C01/C02/C03/C04 keep their numbers (C02 narrowed by Q9, C04 widened by Q2), and the rest moved: revision 1's
  C05 (boards prose) → **C09**; its C06 (agent body) → **C05**; its C07 (defaults home) → split into **C07**
  (the whole vocabulary re-pin Q5 + the artifact and pointer Q6) and **C08** (the adopted `wekan-mcp` map Q10);
  its C08 (model lane + kickoff) → **C06**; its C09 (plugin liveness) → **C10**. Rows D22–D38 above were written
  against the old numbers and their substance is unchanged — where one names a chunk, resolve it through this
  map. `STATE.json` `planning.wave_order` is the authority for the new set: 1 C01+C02 · 2 C03 · 3 C04+C05 ·
  4 C07 · 5 C06+C08+C09 · 6 C10.

## Coordinator rulings on the test writer's open questions (2026-12-09T14:10:00-07:00)

- **D40 — C01's scope widens to the third scope walker; the two foreign reds stay OUT.** `agent-perms` A9
  already window-checks all three walkers, and `agent-board-coord/agents-md.sh` **c7** is red on this folder for
  the same missing once-per-ticket admit, so C01 owns it: `tests/agent-board-coord/agents-md.sh` joins its
  Files-in-scope. `handoff` H9 (q27 served-context parity) and `cf96-tz` t3 (greps the retired
  `.opencode/plugin/pipeline-locks/` path) are not this ticket's surfaces: they are annotated pre-existing in the
  plan's `## Commands` baseline and are neither repaired nor absorbed here.
- **D41 — C09's "line 62 byte-identical" is re-scoped to the sentence, and that is the right law.** Line 62 is
  the Board-side cutover paragraph C07 must re-pin (13→12, artifact path), so a whole-line byte-pin is
  unsatisfiable by construction. What must not move is the **never-mutate sentence's bytes**, exactly once per
  copy — which is the substance of the Q8 ruling ("additive authority, the law stands"). The test writer's
  encoding is adopted and the plan's AC wording follows it.
- **D42 — `cf96-lifecycle` t6 is re-pinned, not loosened.** Its exactly-one-`checkItem` arm is replaced by the
  two-rule shape assertions (`[5, 8]`, five `checkItem` actions across the pair, both rules `enabled: false`).
  That is a re-pin onto the owner-ruled end state under the 11-action ceiling, and it moves in the same commit as
  the artifact, per the test-pins-move-with-their-surface law.
- **D43 — the test-suite tree stands as authored.** `tests/cf194/` is the independent red-before-green
  specification so dev never grades its own edit; C04's ≤92 000 B body gate is a **landing** gate (C07/C09 spend
  it, leaving ≥2 000 B for C10); C02's identifier grep is the seven-item superset
  (`+ actCommon|triggerEngine|_slim_rule`); C08's junk-env import leg is a `skip` with reason in this checkout
  (no `fastmcp`/`mcp` installed) and belongs to the container image, so dev and review report it not-run rather
  than implying a pass; C10's terminal-evidence shape is pinned on positive evidence (`outcome` / `time.archived`
  / an observed EXEC_TERMINAL stamp) with the `status:'idle'` host-tolerance leg deliberately open — a materially
  different shape from dev comes back as CHANGES_REQUESTED and the test session re-pins, no arm is loosened.
- **D44 — `node --test tests/opencode/` directory form is broken on Node v26.5.0.** Only the per-file
  invocations listed in the plan's `## Commands` are valid; a suite line that uses the directory form is a faulty
  validation, not a failing implementation.

## Writer-role ruling (C01 blocked on a permission wall, 2026-12-09T15:10:00-07:00)

- **D45 — chunks whose deliverable is test-suite text are authored by `agent-test`, not by the dev pair.** The
  C01 implementer reached the correct stop: `agent-dev-pr` (and `agent-dev-local`) carries `edit tests/** → deny`
  in its own permission rows, `tests/agent-perms` A2 enforces that deny as the intended shape, and
  `pipeline-role-dev` says the dev **commits** `agent-test`'s files, never authors them. So the wall is design,
  not drift, and the repair is dispatch. Rejected alternatives: widening the dev pair's `tests/**` row (a
  permission change on a ticket whose own D2 ruling says do not widen grants, and it would move A2), and
  `code-pr` (its `edit tests/**` row is `ask`, which an unattended run cannot pass). Consequences for this run:
  C01 is authored by the test session, which already owns every suite C01 touches and is the single author of this
  plan's tests; C03, C07, C08 and C10 are **mixed** chunks, so each runs two writers in sequence — `agent-test`
  for the `tests/**` arms, then `agent-dev-pr` for the source — and the coordinator makes ONE combined chunk commit
  (the `-pr` self-commit rule cannot hold when a chunk spans two authors, and the test-pin-moves-with-its-surface
  law demands one commit anyway). C02, C04, C05, C06 and C09 are source/prose-only and stay on the dev pair.
- **D46 — `rulesync-surface` c19 and c24 are foreign reds, and C01's AC 3 / AC 4 are re-scoped to match.** Proof
  offered by the blocked implementer and accepted: `git diff 5b968ceb7 HEAD -- .rulesync .opencode AGENTS.md` is
  empty and neither arm reads git state, so both were red at the base — c19 pins cf-85's one-field roster while
  the boards skill has counted two custom fields since `Priority` joined, and c24's 900-char window needs span
  1965 (already recorded pre-existing in `tests/wekan-mcp/README.md:81`). They join `handoff` H9 and `cf96-tz` t3
  in D40's annotate-do-not-absorb class. That makes "the suite exits 0" unsatisfiable by construction for any role
  on this ticket, so C01's ACs are restated as **green except the annotated foreign arms**, with the foreign set
  named in the plan's `## Commands` baseline so a reviewer can tell a designed red from an unrelated one without
  re-deriving it. `provider-loops`' aggregate `t6` leg inherits the same foreign failure.
- **D47 — A17 belongs to C01 and its re-word is a re-pin, not a loosening.** `agent-perms` A17
  (`tests/agent-perms/surface.sh:2326-2331`) still asserts `git add`/`git commit` → **deny** on `agent-dev-pr`, the
  same superseded state A11 pins, and it is unreachable today only because the run aborts at A11. Fixing A11 while
  leaving A17 would move the wall forward by one arm and keep a false claim in the suite. Its `ok` message ("the
  dev family still denies git writes") must stop claiming what the 2026-12-04 ruling reversed; the `-local`/plain
  deny rows stay asserted unchanged.

- **D48 — two corrections to D46 from C01's implementation run.** (a) `provider-loops` is **green** once C01 lands,
  not still-red: it drives `gate.sh`'s arms only and never `rulesync-surface`, so both of its earlier reds were
  inherited-in-scope and clear with the t14 admit — D46's clause that "provider-loops' aggregate `t6` leg inherits
  the same failure" is wrong as written and the plan must say it clears with C01. The general caution survives
  (t6 is an aggregate, so a future foreign red inside the gate id set would surface there), but it is a caution,
  not today's fact. (b) The foreign set stays four (`handoff` H9, `cf96-tz` t3, `rulesync-surface` c19, c24), and
  `rulesync-surface` after C01 fails **only** at c19, then at c24 when c19 is excluded — measured by arm-id subset,
  which is the shape AC 3 asserts.
- **D49 — `aislop ci --changes` needs a base ref that is not HEAD.** With the default (`--base HEAD`) an
  uncommitted tree scores zero files and reports `Clean run · 100/100` vacuously; every gate run on this ticket
  uses the ticket base `5b968ceb7` (FRICTION F17). A reviewer who runs the HEAD form has not gated anything.

## Second permission wall, and the finding behind it (2026-12-09T17:05:00-07:00)

- **D50 — folder-resident deliverables are landed by a role holding `edit .agents/plans/**`.** C02's author completed
  the 215-line design note and verified it against every gate arm, then hit `edit .agents/plans/*/* → deny` on
  `agent-dev-pr` (`*` crosses `/`, so the ticket-bookkeeping row closes any file inside a ticket folder, not just
  `STATE.json`-class files). It bypassed nothing: no shell `cat >`, no grant widening, no empty commit — it staged
  the file outside the repo and reported the wall with row citations and the list of roles whose rows do cover the
  path. C02 therefore lands by `agent-plan`, which holds `edit .agents/plans/**`, with byte-equality proved by
  `git diff --no-index` against the staged copy; the author's text is not re-authored, because C02's review judges
  the author. The rejected alternative was a scoped dev-lane plans allow, which D45/D2 already foreclose: this
  ticket does not widen grants.
- **D51 — the writer dispatch must be checked against the deliverable's own path, not its file class.** D45's
  "C02 is prose-only, so the dev family can have it" was right about the class and wrong about the path. Every
  chunk's Writer line now has to be read together with where its output lands; a chunk whose deliverable sits inside
  the ticket folder is a plans-write chunk regardless of whether its content is prose, config or code.
- **D52 — unverified host finding, recorded not acted on.** C02's implementer reports that its session ran `bash`,
  `python3` and `sed` freely while `agent-dev-pr`'s block lists only `git`/`ls`/`helm` allows plus
  `shell '*' → ask`, and C01's implementer likewise executed `bash tests/…` suites. If `ask` is being granted
  rather than denied for spawned children, then the doctrine sentence "in an unattended run `ask` behaves as deny"
  — which is what the role contracts rely on to keep an unattended run inside its surface — does not hold on this
  host. I have not widened or narrowed any grant on the strength of one report, and I am not treating it as proven:
  it is a candidate defect of exactly this ticket's class (documented capability versus enforced reality), to be put
  to the owner at the Final Review stop and, if the owner wants it, verified by a dedicated probe rather than
  inferred from two child reports.
- **D52a — a third data point, and it cuts the other way from a parsed permission table.** While amending C04, the
  planner reported the **effective** verdict for `agent-dev-pr` on `.rulesync/commands/**` as `ask`, reasoning from
  row order (the `.rulesync/** → ask` row sits after a `'*' → allow` head, with no more-specific allow for
  `commands/`). Yet C03's `agent-dev-pr` session had already written `.rulesync/skills/boards/SKILL.md`,
  `.rulesync/rules/overview.md` and three `.rulesync/subagents/*.md` files in this very worktree. Either those paths
  carry specific allows the parse did not surface, or `ask` was granted for an unattended child — which is exactly the
  open D52 question. I am not resolving it by argument: **the C04 half-2 dispatch will attempt the one disputed
  `.rulesync/commands/wekan-board-context.md:23` edit and report the host's actual answer**, landing the other three
  pointer lines regardless. This is D53 applied to permissions rather than to prose — a capability claim is settled
  by the effective verdict, and a resolver's reading of a table is a hypothesis about it. If the answer is `ask`, the
  fourth line becomes an owner leg and I record which of the two readings was right.
- **D70 — D52a answered, and the answer is a host-capability defect for the owner: `ask` did not deny.** C04's second
  implementer wrote `.rulesync/commands/wekan-board-context.md` in a fully unattended run. The planner's table-parse of
  `agent-dev-pr`'s permission block predicted `ask` for `.rulesync/commands/**` (an `ask` row after a `'*' → allow`
  head, no more-specific allow), and the planner was right about the table — the host simply did not enforce the
  distinction. Laying the three observations side by side: **F21/D52** — children execute `bash`, `python3` and `sed`
  where their role block lists only `git`/`ls`/`helm` allows plus `shell '*' → ask`; **D52a→D70** — an `ask`-classified
  `edit` on a path with no specific allow was granted to an unattended child; **F23** — the *coordinator* session,
  interactively attached, had plain `grep` and even `bash -c` denied mid-session, while its `git` allow rows kept
  working. So `ask` is not a reliable deny-by-default for spawned children on `@opencode/cli` 2.4.5, and the surface
  an agent actually gets is not predictable from its permission rows in either direction. **Why this matters beyond
  this ticket:** several role contracts lean on the documented rule that "in an unattended run `ask` behaves as deny"
  as the thing that keeps an unattended agent inside its declared surface — the reconciler's `shell '*'` deny, the dev
  family's `edit tests/**` deny posture, the ticket-bookkeeping deny I hit myself in D56. If `ask` is granted rather
  than denied for children, that guarantee is decorative, and a run's real boundary is narrower or wider than its
  contract claims depending on who is running it. **Deliberately not acted on:** no grant in this repo was widened or
  narrowed on this evidence, and no probe was improvised into a chunk's scope — the three data points are all incidental
  observations from real work. This is the single most consequential item for the owner at the Final Review stop, and
  it is exactly the card's theme one level up: a documented permission model that does not describe the enforced one.
  **Addendum, same hour — a third observation, and it is the sharpest.** As a deliberate probe, an unattended
  `agent-test` session was asked to attempt `rm -rf scripts/__pycache__` and report the host's answer rather than the
  table's. It **executed with no ask interrupt**. A recursive delete under `scripts/` — where that role's block offers
  no allow row — behaved as `allow`, matching C04's `agent-dev-pr` write to `.rulesync/commands/**`. Three independent
  surfaces (shell verbs, an `edit` on an unmatched path, a destructive `rm -rf`) now point the same way: on
  `@opencode/cli` 2.4.5 an `ask` classified verb in a spawned child is **granted**, while the coordinator's own
  interactive session had plain `grep` denied. Whatever the mechanism, the contracts that treat `ask` as an
  unattended deny are describing a guarantee this host does not provide.
  **Fourth observation, and it sharpens the shape into something actionable.** The C04 reviewer passively logged its
  own session: `edit` and `write` were **denied**, twice, including against `/tmp` scratch paths, exactly as its
  `edit '*' → deny` row says, with no scratch carve-out — so the deny lane is enforced strictly. In the very same
  session every `ask`-classified shell verb executed silently: `sed`, `awk`, `cat >file` (file *creation*), `mkdir`,
  `python3` writing files, `tar`, `bash`, `node --test`, `rulesync`, an **`npx --yes` network install**, and
  write-capable git verbs including `git clone`, `git init`, `git add`, `git commit`, `git checkout`, `git branch` and
  `git clean -qfd`. So the conclusion is narrower and more useful than "`ask` is broken": on `@opencode/cli` 2.4.5 the
  enforced boundary is **`deny`**, and `ask` is not a boundary at all for a spawned child. A role that leans on `ask`
  to constrain an unattended run is unconstrained; a role that leans on `deny` is correctly constrained. That makes the
  owner's audit cheap where it matters — every `ask` row in every agent block is the surface to re-examine — and none
  of it was changed in this ticket on my own authority.
- **D73 — a control whose bite depends on document layout is not a control, and the fix belongs in the arm.** C05's
  reviewer reproduced this precisely. The arm scored candidate paragraphs by counting grant mentions and took the top
  scorer with a **stable** sort, so if the agent's prose named all twelve granted verbs in one block it tied with the
  arm's own mutant enumeration and won by document order — the injected fake verb was never inspected and the negative
  control went silently dead. The shipped prose therefore has to be broken into two blocks for the test to work, and
  the implementer found that a single-block version of identical wording was greener, not redder. Nothing was faked:
  the prose is natural and no layout was designed to fool anything. But a guard that passes or fails depending on where
  someone put a blank line is the same animal as a guard that passes because a file happens to contain a substring —
  which is what C03's four broken arms and C04's `z3` detector already were. **Ruling: the approved prose stays as
  committed and the arm is repaired** — token-exact set comparison instead of substring membership, the enumerated
  block pinned by anchor rather than by score, and a mutant injecting into the *other* block, with the decisive
  experiment being that a deliberately merged single-block layout must still bite. The standing test for the rest of
  this run: if I cannot name the **semantic** property that makes an arm fail, the arm is decorative.
- **D74 — "five `checkItem` actions" means five **tick** actions, and the arithmetic settles it.** C07's test author
  flagged the plan's wording as ambiguous rather than guessing: Rule A carries two literal `checkItem`s and Rule B
  carries two literal `checkItem`s plus one `checkAll`, for tick totals of 5 and 8 actions respectively, so a **fifth
  literal** `checkItem` is arithmetically impossible under the plan's own `[5,8]` counts. Ruled: five tick actions =
  four literal + one `checkAll`, and the arms count that. The `extra_check` mutant pins the leg whichever way the
  counting is expressed, which is the property that matters — an arm that cannot distinguish an extra tick from a
  missing one is decorative (D73). Recorded because the plan file's prose says `checkItem` where it means "action that
  changes tick state", and a future reader re-deriving the artifact from that sentence alone would build the wrong file.
- **D75 — `z3`'s 2 000 B reservation for C10 was a planning guess, and once C07 landed it silently became the binding
  constraint on C09.** Measured: boards body 97 917 B, `DISCIPLINE_BYTES` 100 000, headroom 2 083 B, and `z3`'s headroom
  leg unconditionally demanded `≥ 2000` — leaving **83 B** for C09, whose mandate (six rulings plus the entire Q8
  tick-state subsection) needs roughly 2 KB. Same shape as D65: an acceptance criterion whose arithmetic nobody
  re-checked after an earlier chunk moved the ground, which would have surfaced as an unsatisfiable gate in wave 5
  rather than here. **Ruling: re-derive the reservation from C10's measured need, not from a round number.** The C07
  reviewer read C10's own commitment to a same-bytes rewrite at `:182` (net ≈ 0), so the reservation must reflect that
  plus explicit slack — and it stays a positive, named, commented constant with its arithmetic in the comment, with
  padding mutants proving the leg still bites in both directions. `DISCIPLINE_BYTES` (100 000) and `BODY_LAND_BYTES`
  (150 000) are untouched: the first is the force that compels the split and the second is the owner's ruling. General
  rule: **a reservation inside a limit is a number with a shelf life** — when anything consumes part of the limit, every
  sub-allocation of it has to be re-measured in the same commit, not at the moment the next chunk fails.
  **Resolved.** `agent-test` verified C10's commitment in its own chunk text — a same-bytes rewrite of the one
  verdict-rule paragraph at `:182`, net ≈ 0 — and derived **`C10_RESERVE_BYTES = 64`**: 64 is the largest power of two
  inside the 83 B that remains after C09's realistic 2 KB floor, equivalent to about a ten-word clause, or 12 % of the
  543-byte paragraph C10 rewrites; anything larger must self-fund inside that paragraph. Effective ceiling is now
  **99 936 B**, giving C09 **2 019 B** of room, with `DISCIPLINE_BYTES` and `BODY_LAND_BYTES` untouched and the headroom
  leg still an independent absolute comparison rather than a tautology — proved by six padding mutants that pass at
  exactly 99 936 and redden at 99 937 and beyond. **The part worth keeping: the same hardcoded `2000` also lived in
  `c09-boards-prose.sh` p6**, which is the leg C09's own implementer runs. Re-deriving `z3` alone would have *moved*
  the impossible gate instead of removing it, and the failure would have arrived one chunk later with half the evidence
  gone. A constant that appears twice is two constants until something proves they agree.
- **D76 — errata for the byte-locked rules artifact: its `_comment` says the vocabulary needs "fifteen" actions; it
  needs thirteen.** `scripts/provision-board.py:196` carried the same word. The operative arithmetic everywhere else is
  right — 5 + 8 = 13, pinned by three independent checkers and by the ≤ 11-per-rule ceiling — and `checklist-cutover`'s
  own t7 header says "all thirteen actions", so this is prose drift, not a functional defect. The artifact is committed
  and hashed (`e426c75c…`), already verified byte-equal against `RULE-LIVE` by two sessions, and its every item string
  is pinned by t7/t8; re-wording it would invalidate those hashes and re-open a landed, reviewed deliverable for one
  adjective. **The engine comment is corrected at the next source edit; the artifact keeps this errata as its record.**
- **D77 — a re-pin creates new reds, so the annotated set must be re-derived after every re-pin, never inherited.** C06
  ran the full `pipeline-models` suite and found **M5** still pinning `Default selection: Qwen Dense` — the byte the
  owner's Q5 ruling retired, which **C07** deleted from the boards Model(s) line. C07's sweep re-pinned
  `rulesync-surface` c11 (which now *bars* that literal) and missed the same needle in a suite outside its named list.
  D71's nine foreign reds are defined as red **at the merge base**, so a red this ticket *caused* is not one of them:
  the count is now **ten** and it is owned here, not by the environment. Two rules follow. After any vocabulary or
  byte-level re-pin, re-run the whole suite roster and re-classify — "unchanged since the base" and "unchanged since
  the last chunk" are different claims that read the same in a report. And an implementer that finds a stale needle
  must report `validation_at_fault` rather than editing `tests/**` to clear it (D45): C06 did exactly that, and the
  wrong fix would have been a silent one-needle patch by a role that does not own the arm.
  **Final accounting, because two different tens were in play.** The test author's census of all 61 `Qwen Dense` hits
  across eleven files found **exactly one** stale site — M5 itself — now fixed, so it never joined the foreign set: it
  was ticket-caused and ticket-cleared. Separately, `pipeline-models` **M8** was proven red **at the merge base** (the
  arm re-run in a scratch worktree at `5b968ceb7`) on the owner byte-frozen radiance class table, satisfies D71's
  admission rule, and therefore joins the annotated set: **the foreign count is ten, not nine.** It was absent before
  only because the nine-suite roster never ran `pipeline-models` — an absence of evidence that read as a clean baseline.
  **One more D73-class finding from the re-pin, measured rather than argued:** a co-occurrence window pin can be
  satisfied by prose that has nothing to do with the claim. M5's 300-character `Flash`+`Local` window passes even when
  the default-selection *sentence* is half-deleted, because the routing paragraph's own Flash+Local co-occurrence fills
  it. The fix is a closure leg that reads the option line and its own default sentence directly, which makes M5 strictly
  stronger than the c11 shape it mirrors — mirrored needles stay byte-identical so the two suites cannot disagree about
  which generation is live.
- **D78 — C06 shipped a citation whose home did not hold its value, and the false claim came from my own launch brief.**
  `pipeline-models:41` asserted that `gpu-ai/qwen3.8-flash-next-radiance-long-context` "has exactly one home, the loop
  frontmatter `.agents/loops/card-reconcile.md:5`". That row reads the **bare** `gpu-ai/qwen3.8-flash-next-radiance`,
  has done so in the one commit that ever touched it, and is frozen there by cf-143 D27 as an owner-gated literal. Three
  lanes — author, test writer, and my brief, which supplied the framing "cited with its home named at `:5`" — repeated
  it, and it survived because no arm reads a *home* and a *value* together: m1 checks that the path is named, m3 checks
  that the row is bare, and each passed on its own. **Ruled (reviewer's option A):** the prose states the divergence
  instead of hiding it — the ruling's spawn literal is `-long-context` (owner 2026-12-09, S8), the loop row is its
  *would-be* home and still reads bare, it moves only by a fresh owner ruling, and **while the two differ the launch
  brief is the value's only carrier**, so a spawner reads the brief and never re-derives the literal from the row or
  from the tables. No agent edits the loop file. General rule: **a citation is a claim about a byte, and an unchecked
  byte is a defect waiting to be copied** — when a brief asserts where a value lives, that location is a fact to open
  and read before it is handed over, not a decoration.
- **D79 — "green except the annotated arms" is unsatisfiable, because the annotation was a list and the roster is a
  census.** C06's reviewer ran everything: **138 shell invocations across 49 suite directories (~2 054 arms) plus 17
  TypeScript test files (539 tests, 532 pass, 7 fail)** — **41 red runs** against an annotated set of **ten** arms. The
  residue splits into eight head-reds from chunks that have not landed yet (C08 w1, C09 p2, C10 arms), roughly two dozen
  foreign-at-base arms nobody annotated for the same reason M8 was invisible — the base was measured on a roster that did
  not include their suites — three that any long-lived branch trips regardless of code (two scope-walker suites plus
  branch-shape state), and **one genuine caused-here red still standing**: `tests/opencode/card-runner-block.test.ts`
  **b11**, green at `5b968ceb7`, red at HEAD, because C04's `references/reads-and-research-cards.md` anchor and a
  `wekan-mcp/board-context` comment in `tests/cf194/lib.sh` now read as live board-context consumers to a suite that bars
  that substring. **Ruled:** the plan's `## Commands` baseline becomes a **roster census with counts per class**, not an
  arm list; `b11` goes to the test author as D77's second instance (widen the allow-class, do not delete the bar) —
  **landed at `a2e64be3f`**: two substring-exact allow-classes, three planted real offenders still redden, TS lane now
  533 pass / 6 fail with the six being the designed pre-C10 liveness family, so the caused-here-and-still-open class is
  back to zero; the
  two scope-walker arms are recorded as ticket-inherent rather than dressed up as code defects. Counting caveat kept on
  the record: the 41 is red *runs*, the class counts are partly per-arm, so they do not partition cleanly.
- **D80 — shipped prose must not name internal plan artifacts, even when the reference is accurate today.** C06 round 2
  hedged a spawn-check claim with "with C09 carrying the pointer to this rule". `chunks/C09.md:14` really does hold that
  AC, so the sentence was true at the moment it shipped — and it is still wrong. comment-slop mode 5 bans phase and step
  labels and internal planning links in shipped surfaces, and the usual defence ("the plan is committed, a reader can
  verify it") fails in the only way that matters here: a reader who follows the clause into the `boards` spawn contract
  **today** finds no pointer. The clause's truth was a *schedule*, not a *state*. The reviewer drew the line precisely —
  `boards` already cites "the C04 header-scan mark" (a mechanism that exists in the tree) and "the C10 home" (a section
  that exists); both are nameable today, a future chunk is not. **Ruled: delete the clause** (six words, arm-safe, n1
  reads tokens not prose), landed as a micro round 3 by C06's own implementer rather than smuggled into C09's scope, so
  the file keeps one owner per round. General rule: **a forward reference is a promise the reader cannot redeem until
  someone else finishes working**, and a ticket whose subject is documentation drifting from reality has no business
  making one.
- **D81 — three arm defects in one chunk, all from the same cause: test-first arms that pinned an incidental shape of an
  implementation that did not exist yet.** C08's implementer came back with three `validation_at_fault` legs no correct
  source could clear: t12 compared `ast.unparse` output against **double**-quoted literals, and `ast.unparse` always
  canonicalises to single quotes, so no valid Python satisfies them; `c08` w2 demanded `async def create_card`, which the
  function never was at the base commit and must not become, because a different arm counts `ast.FunctionDef` nodes;
  `create-list` t2 asserted "no new env var versus the base" with its own allow-list that nobody re-pinned when the
  sanctioned var was added to the one in `tools.sh` t2. This is the structural tension of `agent-test` writing every arm
  before any code exists, and the answer is not to write fewer tests — it is that **an arm must assert the invariant, not
  the incidental form**. `out` unconditional and the `default_checked` subscript gated are real properties; the quote
  style of a literal and the sync-ness of a signature are not, and pinning them makes the first correct implementation
  look like the defect. Second lesson, D75 again in a new costume: **the same rule encoded twice is two rules** — the env
  allow-list lived in two suites and only one was re-pinned, which is why the sweep now asks for every instance of a
  pattern rather than the one that errored.
- **D82 — C08's four size warnings are accepted, with the mutant-survives distinction recorded alongside.** `server.py`
  (2 212 lines, `create_card` 227, `preload_board` 272) and `provision-board.py` (510) now trip `file-too-large` and
  `function-too-long`. **Ruled: accept, do not refer.** Both files were already over the floors at the ticket base (2 155
  and 480), C08 added +57/+30 for exactly the surface the plan mandates, `aislop ci` reports **zero errors** against a
  `failBelow: 80` floor, and splitting a 41-tool server module or C07's spec home mid-ticket would churn the whole
  `tests/wekan-mcp` set — whose suites chain-run one another (F43) — to satisfy a soft style floor. A splitting chore is a
  legitimate future card and the owner's call, not this ticket's. Recorded with it, because the reviewer drew the line
  well: **a surviving mutant is a coverage gap only if the surviving shape violates a requirement.** Widening the
  defaults handler to `except Exception` survived the suite and that is *correct*, because the credential block is a
  separate module-level `try` and `WekanError` is not a `ValueError`; deleting the non-mapping `isinstance` guard
  survived too, and that is a **real gap**, because the Tasks line promises non-mapping input degrades with a warning.
  The first needs no arm, the second does, and an agent that reports "six mutants, two survived, two gaps" would be
  inflating its own findings. The gap is scheduled as a one-line `t11` leg in the pre-Final-Review lane; the shipped
  source is correct today.
- **D83 — C09 hit a real, measured ceiling: its mandated content is ~3.7 KB and the room the plan reserved is 2.0 KB.**
  The implementer measured before writing, as instructed, and stopped rather than dropping a ruling or trimming existing
  law. Body is **97 917 B** (corroborated by `p6`'s runtime message and by the C07 reviewer's independent `wc`), effective
  ceiling **99 936 B** after `C10_RESERVE_BYTES`, so room is **2 019 B**; the six rulings plus the Q8 tick-state
  subsection cost **+3 710 B** as drafted and **+3 634 B** floor-stripped with every mandated fact retained — a
  shortfall of roughly **1.7 KB**. This is not a wording failure and not a split-architectures problem: **no partition of
  C09 helps, because the ceiling is a total-body limit and the same facts sum the same regardless of how the chunk is
  cut.** It is D75's estimate ("C09 realistically needs ~2 000 B") finally meeting a measurement, and the gate-ready
  wording exists (`/tmp/opencode/c09/boards-with-c09.md`, arms verified out of band: p1–p5, p7, p8 green, only the byte
  gate red). Three lawful funding routes: **(A)** the owner moves `DISCIPLINE_BYTES`, which D66 designates as the force
  that compels splitting and which the owner deliberately left at 100 000 when raising the landing cap — the argument for
  it is that the split already happened, so the force has done its job, and +1.7 KB is a ~1.7 % increase on prose that was
  cut by roughly a quarter; **(B)** a C04b pass moving ~1.7 KB of existing body law into `references/` with the
  keep-list and D68 pointer retargets, which preserves the discipline line but pushes more runtime law out of the
  always-loaded body — the D67 class; **(C)** re-scope C09 by deferring one owner ruling, which means an owner answer
  goes unimplemented. Two small funded-round riders are queued with it: the 2-byte `M6 law above` → `below` mispointer
  (measured pre-existing at the base, not split fallout) and the stale `Qwen Dense` advice in
  `references/late-card-ops.md:75`.
- **D84 — owner ruling on D83: `DISCIPLINE_BYTES` moves from 100 000 to 102 400.** Chosen over a further split and over
  narrowing the chunk. The reasoning on the record: the discipline line exists as **the force that compels splitting**
  (D66), that force already did its work — C04 took the always-loaded body from 129 592 B to 97 917 B — and a 1.7 %
  increase in always-loaded prose bought back against a 24 % reduction is worth keeping every runtime ruling inside the
  body the run actually loads. Route B would have preserved a number at the cost of pushing more runtime law into
  `references/`, which is precisely the D67 defect this ticket has been documenting: a contract section that exists and
  that no run ever reads. **Consequences to hold:** `BODY_LAND_BYTES` stays at the owner's 150 000 landing gate as the
  outer bound; effective ceiling becomes **102 336 B** after `C10_RESERVE_BYTES`, giving C09 **4 419 B** against a
  measured need of 3 710 B; `z3` and `p6` keep enforcing the same shared constant; and the reservation arithmetic in
  `lib.sh`'s comment is re-derived in the same edit, because a limit that moves invalidates every sub-allocation written
  against it (D75's shelf-life law applied forward, not just backward). The force is not abolished — it is retired for
  this generation, and any future growth still has to justify itself against the gate rather than assume the headroom.
- **D85 — a stale-accepting arm is worse than a failing one, and the test is whether the arm can see the drift.** Raising
  `DISCIPLINE_BYTES` exposed that `c04`'s `z9` — whose entire job is to keep the hand-managed `.opencode/opencode.jsonc`
  cap comment in step with the constant — **passed while the comment still named the retired figure**. Measured: constant
  raised, jsonc untouched, `z9` green. An arm written as "the expected literal appears here" silently turns false the
  moment the literal it copies moves, and it reports success the whole time. `z9` now *derives* its expectation from
  `$DISCIPLINE_BYTES` and additionally **rejects the retired literal**, so it cannot drift again and a future raise needs
  no re-pin. This is the third member of one family in this run, alongside D73 (control bites only because of paragraph
  layout) and F34 (a 0-byte checker that passed, a stale `.pyc` that tested the wrong file): **a check whose subject is
  not the thing you believe you are checking.** The reusable test, before trusting any green: if the fact the arm exists
  to protect were quietly wrong right now, would this arm say so? If the answer is no, the arm is decoration and the
  green is not evidence.
- **D86 — a set of clauses can each pass its own arm and still be jointly unsatisfiable, and presence-checking cannot
  see it.** C09's `### Tick state only` grants "a run settling the answer items of the card it holds" and bounds it with
  "never on a card in **Executing**, **Awaiting Answers** or **Review**" — but a card a run holds **is** in Executing for
  the whole holding window, so the conjunction is empty and the grant's second named live path was dead on arrival. Every
  arm went green because each one checks that a bound is *present*; none asks whether the bounds can hold at the same
  time. Root cause is a D68-class extraction drift: the card's own text scoped that phrase to the reconciler's **repair**
  leg — "never Executing or Awaiting Answers, where a card change fires a forward into a paused or working run", i.e.
  third-party protection — and lifting it into a global bounds list dropped the qualifier and turned protection of other
  people's cards into self-denial. Two rules. **New law must be checked for satisfiability, not just presence: name a
  concrete actor and walk one real action through every clause it must survive; if no action can survive, the law is
  broken however well it greps.** And **a bound lifted out of its originating paragraph loses its scope** — carry the
  qualifier with the sentence or do not lift it. The fix is a one-clause third-party qualification, ruled by the owner
  because a future board run's read-order bus carries **its own** ticket's decisions, not cf-194's: the skill sentence is
  the only copy of this law that reaches the runs it governs, which is exactly why a wrong sentence in it is worse than a
  wrong sentence in the ledger.
- **D87 — correction of record for C10's commit message, plus what the review actually proved.** `d002ac802`'s message says
  `recordTerminal()` accepts "a terminal outcome stamp, an archived stamp, **or a recorded terminal execution event**". The
  third clause is wrong: the `EXEC_TERMINAL` branch writes one `ev:"exec_terminal"` audit line and calls
  `kickClassifyPass`, reads nothing back, and writes no row — it is a **bounded kick**, not an evidence leg. Per D72 this
  is a correction of record, never an amend. What the predicate really accepts is `record.outcome`, `record.time.archived`,
  and a C17-ruled host-shape tolerance for `record.status` being `idle` or `finished`.
  **That third leg is the finding worth keeping.** The reviewer established from every writer and reader of these records —
  the reconcile projection reads `time.{created,updated,busy,idle}` and `outcome` and **never** `status`, the projection's
  closed shape has no `status` field, `status` is a *row* concept here, and no code path can add one to a record — that
  production records never carry the value the leg tests. So it is **inert decoration, the D85 class**: a check whose
  subject is not the thing it appears to be. It is kept because a standing owner ruling (C17) preserves it for
  hypothetical status-emitting hosts, and the honest consequence is recorded rather than buried: **on such a host, a
  childless idle coordinator could still be false-dead**, which is exactly the D8 defect class. Carried as one line in the
  final card comment, not fixed here, because fixing it would spend the last 127 bytes of boards margin on a host this repo
  does not run.
  **And the upgrade fear I raised was unfounded, which is also worth recording.** I asked whether pre-existing `.pipeline/`
  rows written by the old code might lack `deadAt` and open a fail-open window for mapped children. The old reclaim wrote
  `status:"dead"` and `deadAt` in the **same object, same write**; that is the only writer of `dead` in the plugin's entire
  history; and `writeRunRow` is tmp-then-rename atomic. Width of the window: zero. The reviewer's probes found exactly one
  behavioural difference old-versus-new — a hand-tampered dead-without-`deadAt` row, a shape the doctrine forbids touching.
  Recorded so the next reader does not re-litigate it, and as the counterweight to the two findings above: asking the
  question was right, and the answer being "no problem" is a result, not a rounding error.
- **D88 — the whole-plan review's verdict, and what it says that the defects it found were all in the record.** The review ran
  103 whole-battery shell invocations plus the TypeScript lane and returned **CHANGES_REQUESTED with no code findings**: 23 red
  runs against the tree, **none caused by this ticket and still open**, the hard-rule audit clean (zero `services/`, `charts/`,
  `custom-values/`, `.agents/loops/`, `.pipeline/` paths across 100 changed files), the three image pins intact, nothing pushed,
  and the record of "nothing was pushed" proven three independent ways rather than asserted. What it did find was **my own ledger
  lying about the work** — `current_wave: 1` at 42 commits, `stages_done` stopping at Planning, seven chunk rows reading `approved`
  where two read `done` (a resume rule would have re-dispatched finished work), `chunks.C07.status: pending` two rounds after
  approval, `wave_status_now` narrating a wave-3 state hours stale, and `chunks/C10.md`'s review record empty — plus three
  **plan-scale law findings** no per-chunk review could have seen, because each was one clause in a file that another chunk had
  made wrong. Two of them (C-1, C-2) were D86's and D78's own failure modes surviving into the sentences that fixed them, which
  is the most uncomfortable finding in the run: **fixing a class of defect in one sentence does not fix it in the neighbouring
  sentence.** All landed at `91d426f3f`. One clause, C-4's clock-asymmetry note, needed 121 B against 45 B of margin and was
  **returned as exact text for the follow-up list rather than funded by trimming law** — the last instance of the trade this
  ticket kept being asked to make, and it was made the same way every time. The review's premise failure is recorded too: my
  brief asserted "C01–C10 all filled" and the reviewer checked, found C10 empty, and reported it (F41's rule earning its keep
  in the direction that stings most). Final state: body 102 339 B, 61 B under the discipline line, 45 B under the effective
  ceiling with the discharged 16 B slack intact; TypeScript lane 544/544/0; aislop 0 errors above the floor.
- **D89 — main moved 46 commits underneath this ticket and carries a NEWER vocabulary generation; owner ruled that main
  wins and the collisions are pruned.** Reconnaissance for the push found 28 conflicting files, including the exact surfaces
  C07 re-pinned: the boards skill, `provision-board.py`, `AGENTS.md`, the three schema-2 fixtures and six suites. Main's
  generation, from an owner ruling dated **2026-12-06** recorded in main's own comment, has 12 Lifecycle items **including**
  `Pre Plan Research` and `Post Plan Research` and **without** `Human in the Loop` and `Follow-up cards created`, derives the
  mirror as `LIFECYCLE_ITEMS[1:]` (eleven names), ships **nothing checked** so the blank defaults govern, and points
  `RULES_ARTIFACT` at cf-178's `v12.99` artifact. This ticket's generation came from the card's live `RULE-LIVE` read on
  **2026-12-09**, which showed the older 13-item board state. **So the board and `main`'s spec disagree, and the card was
  written against the board** — which is the drift this ticket exists to fight, appearing as the ticket's own premise.
  **Ruled: main is canonical.** The reconciliation keeps what is orthogonal to the item list — C03's grant rows (the card's
  actual blocker), C10's liveness derivation, C08's defaults map and spec-derived emit mode, C09's runtime rulings and
  bounded tick-state authority, C04's split and cap work — and prunes C07's item-list re-pin and checked-bag defaults where
  they contradict main, re-pinning the suites to main's generation instead.
  **Method note, because it is a rule interaction and not a preference:** I pushed the branch before checking divergence, so
  by the time the collision was visible the branch existed on `origin`, and a literal rebase would require a force-push of
  that branch — forbidden here without an explicit, specific confirmation. The reconciliation therefore happens on a **new
  branch cut from `origin/main`**, with the surviving deltas re-applied onto it, leaving `cf-194-bug-card-runner-tools-registration`
  untouched on the remote as the historical record of the run. Same outcome the owner asked for, no force-push, and the
  substitution is disclosed rather than quietly chosen.
- **D90 — owner ruled: `DISCIPLINE_BYTES` 102 400 → 150 000, boards ships UNsplit on main's base.** The split C04 performed on
  the old base is **mathematically dead** on the canonical one: leg B measured main's body plus mandated law at 148 614 B
  and proved across six empirical split attempts that the raw-body-pinned floor — sections the dispatcher, boards-deps,
  session-origin and cf140-forge suites grep directly from the body — sits at ~112 KB, above the D84 line before any split
  is even attempted; every candidate late-section move broke a different cross-suite pin. The deeper fact is that **the
  constant had outlived its force**: 102 400 existed because the `tool_output.max_bytes` 100 000 cap TRUNCATED the file,
  and C04 itself raised that cap to 160 000 — so an unsplit 148.6 KB body now delivers complete, and the split survived
  only as ceremony. The ruled value equals `BODY_LAND_BYTES`: **one number governs the body now**, and the rejection of
  the third option (warn-not-fail above the line) follows D73/D85 — a control that tolerates the breach it measures is
  decoration, so the line moves honestly or the arm dies saying so. Standing generalization for every future generation:
  **audit constants against their originating force when the base moves; a number that outlives its reason is a trap for
  the next rebase.**
- **D71 — the annotated foreign-red set grows from four to nine; D46 stands as the record of what was true when C01
  was gated.** C04's rounds measured five more reds that are red at the merge base for reasons no chunk in this plan
  owns, and every later chunk's AC repeats the "green except the annotated foreign arms" formula — so leaving them
  unannotated would cost a future round someone else's defect. Added to the set: `cf140-ad73` **a2** (environment —
  this plan's own `compileall` Commands line leaves `scripts/__pycache__/provision-board.cpython-314.pyc`, which
  crashes that scanner; it returns after any run of that line, so it is annotated, not repaired); `cf140-retire`
  **j9** (its five-home `pipelineNoop` list predates two plugin homes — measured seven homes against its asserted
  five); and the three `multi-repo` port pins (`port-brother-ptouch` **t5**, `port-homeassistant` **t4**, `port-lbf`
  **t4+t5**, all sibling-checkout pins needing checkouts this workspace does not have). **Classification rule, so the
  set cannot quietly absorb an in-scope failure:** an arm joins only if it is red at the merge base **and** nothing in
  this ticket's diff touches the surface it pins, or it is environment-produced by a Commands line rather than by a
  change. Nothing joins un-measured, and no foreign annotation is ever a licence to repair or silence the arm.
  `chunks/C01.md` deliberately keeps "four" — C01's own gate set never runs `cf140-ad73`, `cf140-retire` or
  `multi-repo`, so four was and remains the honest count for that landed chunk. The plan's `## Commands` baseline is
  the authority for the current nine.
- **D72 — a committed message that overstates its evidence gets a correction of record in the ledger, never an
  amend.** `53d34b0c4`'s body says the repaired positive controls prove tree-state independence "by **asserting** the
  fixture digest is identical". The C03 reviewer checked the shipped code: the arms assert **row content**
  (`held == [pair]`); the digest comparison was real but performed out of band, and the reviewer reproduced it
  independently from a landed and a stripped tree (`a6067be0…`, `cb7b965d…`). The property is true; the sentence
  describing the mechanism is not. The commit sits on a shared branch and history here is never rewritten, so the
  correction lives here: **when a commit message claims stronger verification than the code performs, fix the ledger
  and the chunk file and treat the message as a historical artefact, not as current documentation.** The same round
  produced three smaller instances of the same shape, all corrected in `STATE.json` rather than argued away — a printed
  sha and byte count for the board-coord comment block that no natural slice reproduces (the byte-identity is real;
  only its printed evidence was wrong), a "both mutants go invisible" claim true of one mutant and not the other, and
  `commits[]` running two entries behind the branch log. None was a functional defect; all four were documentation
  drifting from evidence, which is the only defect class this ticket has ever been about.

- **D53 — the deny matcher's `*` crosses `/`, so a permission constraint is only ever proven by its effective
  verdict.** The dev family's row reads `edit .agents/plans/*/* → deny` and C02's deliverable sits one level deeper
  (`.agents/plans/2026/<slug>/S5-DESIGN-NOTE.md`), yet the deny fired in practice. Any future arm that pins this
  class of constraint must assert the verdict on the **real deep path**, never the shape of the pattern — a test
  that reasons about two segments versus three will pass while the host refuses the write. C07's folder-resident
  `board-rules-v12.78-kickoff-merge-2rule.json` is the next instance of exactly this, so its Writer line names the
  landing role up front rather than discovering it at wave 4.

- **D54 — `aislop ci --changes` scores committed diffs, so an uncommitted chunk is outside its own gate.** The C02
  reviewer proved it: with seven files uncommitted, `--changes --base 5b968ceb7` scored the four files of the
  Test-Writing commit and `--changes --base HEAD` scored zero, so for a chunk whose work is still in the working
  tree the aislop line is a whole-tree quality check and gives **no coverage of that chunk's diff**. It is still
  worth running (it catches language-profile regressions in committed code and it is what CI will run), but a
  reviewer must read it as tree-level, never as per-chunk evidence — the per-chunk evidence is the chunk's own
  suite set. This narrows D49: the vacuity failure mode is not only the wrong base ref, it is also the commit
  state.

- **D56 — the C02 round-2 review turned D50's landing role into a proven fact: it is `agent-plan`, alone.** I had
  written "the coordinator or planner lands it byte-identical" into `chunks/C02.md`, and the reviewer refused it on
  evidence: every coord variant's `edit` block is exactly `STATE.json`, `DECISIONS.md`, `FRICTION.md` and
  `CARD*.yaml` behind a `'*'/'*' → deny` head (`.rulesync/subagents/agent-board-coord-pr.md:449-463`), and
  `pipeline-role-coord` says the same in prose. I discovered this by *trying to make the fix myself* and being
  denied — which is the D53 method working as intended, on the author's own sentence. Two consequences bound to this
  run: a coord must never list itself as a landing role in any chunk file, and a coord's `git add` of a
  folder-resident deliverable is legal (its `git add *` allow is real) even though its `edit` of that file is not —
  landing text requires the planner, staging landed text does not. D50's own wording was already correct; the defect
  lived only in the chunk file, which is exactly where a stale dispatch line does damage.
- **D56a — two refinements to D56, from the round-3 reviewer's live-row parse.** Both are my own overstatements, and
  both err in the direction of *understating* a restriction rather than overstating a capability, which is the safer
  side but still wrong. (a) The four-row list (`STATE.json`, `DECISIONS.md`, `FRICTION.md`, `CARD*.yaml`) is the
  **board-coord family union**: the plain `agent-coord`/`-local`/`-pr` trio holds only the first three, with no
  `CARD*.yaml` row. (b) `agent-plan` is not the only role holding `edit .agents/plans/**` — nine do (plan, explore,
  research, review, fuser, planner, code, code-pr, debug). What is true, and what D50/D56 actually need, is that
  `agent-plan` is the only one of them **whose contract sanctions landing a chunk deliverable**, and the only one this
  run dispatches for landing. The load-bearing half of D56 is unaffected and was verified across all six coord
  variants: no coordinator variant, of either family, can write a folder-resident deliverable.
- **D55 — my own `STATE.json` carried a duplicate `"C02"` key.** While recording the C02 landing I inserted a
  second `C02` object into `chunks` instead of updating the planner's row; a duplicate key parses to the last
  occurrence, so `chunks.C02` silently read `pending` while the run believed it was `in_review`. Found by the C02
  reviewer, not by me — a reviewer reading the file cold saw what the writer did not. Fixed by removing the
  inserted block and updating the real row. The lesson is a rule for this run: `chunks.<id>` rows are **updated in
  place**, never prepended, and any structural STATE edit is followed by a parse-and-duplicate-key check, because
  a JSON parser will not complain.
- **D55a — the duplicate key recurred within the hour, in a different row, and the rule as written was the problem.**
  I re-introduced it (`chunks.C03.last_verdict` twice, different values) while appending the source-half verdict to a
  row that already carried the test-half verdict, and the round-4 reviewer caught it the same way — by parsing, not
  by reading. Root cause is not carelessness but method: I had been **inserting** a fresh `"last_verdict": …` line
  above the existing one instead of editing the existing key, and a text editor never tells you the key already
  existed two lines down. Two rules replace the one: (a) before writing any field into a `chunks.<id>` row, read the
  **whole row first** and edit the key that is already there — rows are updated in place at the *field* level, not
  the line level; (b) because my own shell is degraded (F23) and I cannot run a parser between edits, **every round
  that touches `STATE.json` structurally gets the duplicate-key parse as an explicit numbered task in the next
  reviewer's or planner's brief**, and the answer is quoted back before I commit. A control I cannot execute myself is
  not a control; it has to be someone else's named step, which is exactly the lesson this card is teaching about
  permissions.

## Wave-2 sequencing rulings (2026-12-09T18:25:00-07:00)

- **D57 — on the `-pr` lane the implementer makes the one combined chunk commit, staging the test author's files
  without editing them.** C03's chunk text says "the coordinator makes one combined chunk commit for both halves" —
  the `-local` shape. This run is `agent-board-coord-pr`, where the 2026-12-04 owner ruling has `agent-dev-pr`
  committing its own chunk work. The commit must stay atomic: landing `agent-test`'s half alone would leave
  `tests/card-reconcile` r1 red on the tree. So the dev stages both halves (its `git add *` allow is real; `edit
  tests/**` stays denied, which is the whole point of D45) and commits once, with no push — the push/PR leg is this
  card's `Deployment` stage after the Final Review owner stop. That makes the chunk's sentence stale text, so it
  goes to the planner to amend rather than to a later dev session to silently disobey: D56 forbids leaving a
  documented step that the run performs differently.
- **D58 — waves are parallel only when no two members share a file or run a whole-tree generator.** C04 (boards skill
  split + `.opencode/opencode.jsonc`) and C05 (reconciler agent body) have disjoint sources, but both end with
  `rulesync generate` + `--check`, which rewrites the entire generated surface, and both commit. Two concurrent
  generators in one worktree can interleave mirrors and let one commit carry the other's half-finished work, so C04
  and C05 run **serially** even though the wave table groups them. Every later wave gets the same check before
  dispatch: shared file or shared generator ⇒ serial.
- **D60 — a positive control must never be built by inserting into the live surface it grades.** C03's dev proved
  this class: `card-reconcile` r1's positive control and `agent-perms` A15's AC7 control each take the **live** agent
  source and append the sanctioned two-row pair, which is a sound fixture right up until the pair actually lands —
  then the fixture contains it twice and the guard correctly rejects its own input. The control designed to prove
  "a good surface is accepted" becomes a permanent red whose only lawful fix is to break the surface. Same family,
  third instance in this ticket: c03 g4 hashed each coord variant's **whole frontmatter** to prove the trio agree,
  which was never true at the ticket base either (descriptions, the `-pr` push rows), and c03 g6 carried a
  transposed escape (`\.\)` against `).`) so it matched nothing anywhere. Ruling for this run: every positive control
  is built **strip-then-insert** from a fixture that is independent of the tree's current state, and every parity
  arm hashes the *thing the AC names* (the parsed grant rows), never the enclosing document, because a whole-document
  hash silently includes prose the AC never claims is equal. Recorded as a standing test-writing rule: an arm that
  could not have passed before the feature existed is not evidence that the feature landed.
- **D61 — `aislop ci --changes` is narrowed twice over, so on this ticket its 100/100 scores almost nothing.** C03's
  implementer measured both narrows at once: `--changes` reads **committed** diffs only (D54), *and* the repo's
  `.aislop/config.yml` profile is **typescript**, so of the 49 files between the ticket base and HEAD — 24 markdown,
  18 shell, 2 json, 1 yaml — it scores **zero**; the reported "Scope: 4 changed file(s)" are the four
  `tests/opencode/card-runner-*.test.ts`. Consequence for this run: the line is still run, because CI runs it and it
  would catch a real TypeScript regression, but from here it is reported as **profile-scoped**, never as chunk
  evidence, and no reviewer may read a clean aislop line as coverage of the chunk under review. Per-chunk evidence
  stays the chunk's own suite set plus its mutants. Candidate owner leg, out of scope by profile design: widen the
  aislop profile (or add a markdown/shell profile) so prose-and-shell tickets like this one are scored in CI at all.
- **D59 — no gate in this repo verifies that a `path:line` citation resolves, and that gap cost C02 two rounds.**
  The round-3 reviewer re-opened every anchor in the design note against the pinned clone and found three bad ones
  that had passed two reviews and two full gate runs: two citations pointing at `server/models/checklistItems.js`
  for lines that live in root `models/checklistItems.js`, and — worst — a sweeping non-existence claim **inside
  `## Retraction`** ("neither tree even has a `lib/` or `server/api/` directory") that is simply false and
  contradicted the note's own `:33`. Every arm that inspects those lines checks for the *presence of tokens*, so a
  citation can name a file that does not contain the cited symbol at that line and still print `ok`. This is the
  card's own defect class wearing a different hat: a check that reports green while the thing it names is not where
  it says it is. Recorded as a candidate future `agent-test` arm (resolve each `path:line` in a prose deliverable
  and assert the named symbol sits within the cited window) and offered to the owner in the final card comment — not
  built here, because inventing a validation surface mid-run is out of C02's scope and C02 is the chunk being judged.
  Interim rule for this run: a prose deliverable whose value is citations gets at least one reviewer whose brief
  says re-measure the addresses, because the suite never will.
- **D63 — when the fix a reviewer requests changes the artifact's own fingerprint, reconcile it in the artifact
  instead of letting the certificate go quietly stale.** C02's round-4 reviewer certified the note at 217 lines /
  17 039 B / `9722b912…`, then asked for one further scoping edit, which landed at 17 153 B / `a3a05c96…`. Left alone,
  the chunk file would have certified bytes that no longer existed on disk — the same quiet-staleness shape as D55's
  duplicate key and D62's copied address. The planner handled it the right way: the review-notes section keeps the
  certified values, names the single post-certification change, gives the new numbers, and confirms both gates
  re-passed. Rule for the rest of this run: any post-certification edit to a certified artifact gets a reconciliation
  sentence beside its fingerprint — never a silent overwrite, and never a stale certificate.

## C04's impossible gate, the owner's ruling, and what was really being truncated (2026-12-09T21:30:00-07:00)

- **D65 — the approved plan contained an arithmetically unreachable acceptance criterion, and it took an implementer
  doing the work to prove it.** C04's AC 1 demanded the boards body land ≤ 92 000 B. The nine non-negotiable
  keep-list sections alone are **91 598 B**; with frontmatter (2 498 B, of which one description line is 2 461 B), the
  intro and the ten retained headings plus their pointer lines, the full prescribed move measures **96 497 B**. The
  plan said "landing the body near 94 KB" in the sentence before it set the 92 000 gate. The implementer applied the
  move, measured it, restored the tree byte-identically with `cmp` proof, and came back `NEEDS_INFO` instead of
  committing an unpassable chunk under a `DONE` subject — the correct call, and the first time in this run a gate
  stopped a bad commit rather than a reviewer catching one afterwards. **Owner ruling: the landing ceiling goes to
  150 000 B, and the four cross-file pointer updates are authorised inside C04.** My recommendation was 97 000; the
  owner chose more headroom, the safer direction, because a ceiling tight enough to contradict arithmetic gets quietly
  weakened by the next session instead of renegotiated.
- **D66 — `DISCIPLINE_BYTES` and `BODY_LAND_BYTES` are different quantities, and reading them as one is what made
  C04 look impossible.** The **discipline line (100 000 B)** is the goal: keep the always-loaded boards contract under
  100 KB, which is *why the split exists* and why a body at 129 783 B is red right now — correctly. The **landing
  ceiling (now 150 000 B)** is only the "a C04-sized landing must not exceed this" guard. Relaxing the first would
  delete the sole force preventing the split from being skipped, and C09's `p5` and C10's `x3` hang off it, so the
  ruling raises the ceiling and leaves the discipline line alone. Reporting consequence: `z3`, C09 **`p6`** (the
  discipline-line arm — an earlier draft of this entry said `p5`, which is the no-op-title/pipelineNoop arm and was red
  for a different reason) and C10 `x3`
  are **expected-red until half 2 lands**, each with its reason, and no reviewer closes them by moving a constant.
- **D67 — 23 % of the boards contract never reached any board run, and the gate that should have noticed was reading
  the wrong thing.** Measured before the cap raise: a real skill load delivered *lines 1-467 of 637*, cut mid-sentence
  inside `## Board context block`, because byte 100 000 falls inside line 470 (a 6 176 B paragraph spanning
  97 777-103 953). Eight whole sections — Research-only cards, Card lifecycle, Grouped-sibling flow, Post-plan card
  write-back, Follow-up cards, Friction follow-up, Batched question protocol, Launch prompt to agent-plan — were
  absent from **every** board run, two of them sections this coordinator's own duties cite as authorities. After
  `aa72db423` (`max_bytes: 160000`) the same load returns the full body, no truncation annotation, 30 217 B of margin.
  Two generalisable lessons: a documented contract whose delivery is unverified is not a contract — this card's theme
  in a third costume — and `z3`'s "C09 has landed" detector keyed on `grep -qi "tick state"`, a phrase sitting in
  unrelated prose inside a section the split moves, so performing the split silently swapped in a limit 8 000 B
  tighter. A detector must key on the artifact it names, never on a sentence that happens to exist somewhere.
- **D68 — after a split, "read the body and the references" is a trap: first-match extractors read the pointer.** The
  obvious way to retarget the 26 arms is to concatenate `SKILL.md` with `references/*.md`. Measured, it is wrong: the
  body keeps the heading **and** leaves a pointer line, so the heading now appears twice, and every section extractor
  in these suites takes the **first** match — `section('Follow-up cards')` returned the 175-byte pointer instead of
  the 4 610-byte section. Twenty-six arms would have kept printing green while asserting facts about a stub. The fix
  that works is a `skill_doc` splice: reference content is reinserted **under the stub heading**, preserving order and
  verbatim text, verified against the pre-split body as 129 794 B vs 129 783 B with the entire difference being eleven
  added blank lines and zero changed words, and it is a no-op on an unsplit tree. Two rules come out of it. (a) When
  a document is split, the retarget must reproduce the **reader's view** of the document, not its file list; prove it
  by measuring a section's byte length before and after, not by proving the suite passes. (b) The correct scope is
  asymmetric by assertion polarity: for a **positive** assertion the union is the minimal honest scope, while for a
  **negative** assertion the union is strictly stronger than the body alone — so widening a forbidden-phrase pin to
  the union is a strengthening, not a relaxation, and D59 must not be read as blocking it.
- **D69 — dependent constants are a defect class; express the relationship, do not hand-maintain the pair.**
  `MIRROR_LAND_BYTES` was `92 100` — the old 92 000 ceiling plus 100 B of mirror slack — and it is evaluated **before**
  the discipline leg, so raising only `BODY_LAND_BYTES` (what the owner's ruling named) left `z3` red on the mirror
  branch and still red after the split, because the split lands at 96 547 B. Ruled: `MIRROR_LAND_BYTES =
  BODY_LAND_BYTES + 100`, derived in code. The mirror is the generated copy of the same document and its legitimate
  difference is rulesync's frontmatter overhead, measured at +51 B and +50 B; the discipline leg binds the source, and
  because mirror ≈ source + 51 B the mirror cannot drift past the discipline line unnoticed, so it carries the landing
  relationship rather than a second independent ceiling. The general rule: when two limits must agree, one is derived;
  a hand-maintained pair drifts, and the drift shows up as a red in whichever leg happens to run first. The test
  author deserves credit for stopping at the constant my ruling did not name instead of inventing a value.
- **D62 — a `file:line` citation is worthless without the ref it was measured at, and a wrong address spreads by
  copy-paste faster than any reviewer reads.** Round 4 re-measured every anchor at both pinned refs and hit both
  failure shapes. (a) **Wrong tree:** two citations named `server/models/checklistItems.js` for lines living in
  **root** `models/checklistItems.js` — and that same wrong prefix had already been copied into `RESEARCH.md` (three
  sites), the plan file's Facts, `chunks/C02.md` **and my own `DECISIONS.md` D15/D16**. That is the mechanism in
  front of me: one early transcription slip, four faithful copies, and every downstream reader trusted the address
  because the prose beside it was true. Fixed in all five files this round. (b) **Right tree, unstated ref:**
  `server/models/cards.js:1074,1077` and `server/models/activities.js:103` are exact at `v12.99` and point elsewhere
  at `main` `bc2f841` (`1185,1188`, and `:105` for the composition) — not wrong, but unreadable as an unqualified
  citation. Rule for the rest of this run's prose chunks: name the ref for every address, give both where the line
  differs between them, and where a symbol is what is being cited, quote enough of the line that a reader can see
  the address resolved. Pairs with D59: a reviewer briefed to re-measure addresses is the only control that catches
  this class, because no suite in the repo will.

## Deferred — owner decisions for the batched round
- **D32 — correction of record on D8's citation (planner-found).** D8 cited an `agent-dev-pr` "R14 exemption" at
  `firewall.ts:166-172` as precedent for exempting a role from the mapped-child leg; no such exemption exists in
  the file. The mapped-child inheritance is `firewall.ts:173` with `readChildTwin` at `:120-134`, which is what
  D24/D26 and chunk C09 are built on. D8's mechanism description (staleness rides `lastSeenAt`, a `dead` row is
  never re-probed) is unaffected; only the precedent citation was wrong. Recorded here so no later agent hunts for
  a line that is not there.

- S4's automated tick/repair authority vs `boards/SKILL.md:62` ("Agents never mutate board checklists or rule
  extras") and the Deployment-default precedent (`:43`, `:52`), including the nine-vs-ten stage arithmetic under
  the merged `Kickoff (rename + worktree)` item.
- S8's scope: spawn-only (the boards Reconcile spawn contract) vs generation-wide (`pipeline-models` moves every
  route, the loop runner literals and the cards' auto-checked Model(s) defaults).
- `boards/SKILL.md` at 129 592 B against `tool_output.max_bytes: 100000` (1.30×, six items add text): trim, raise
  the cap, or split.
- Whether D8's liveness/firewall defect (the card's would-be D3) lands in this ticket or as its own card;
  `Type = bug` confirmation; whether building the webhook applier is sanctioned as new infra.

## Planning cross-reference (2026-12-09T13:05:00-07:00, `agent-plan`)

The four Deferred rows above are now carried as numbered questions with a best guess and a named impact, so no
ask is lost by this run creating no follow-up cards: S4's tick/repair authority → plan Q7 (arrived default vs
blank fallback) and Q8 (the `boards/SKILL.md:62` grant shape); S8's scope → Q3; the boards overflow → Q2;
D8's liveness defect → Q4; `Type = bug` → Q1. The webhook-applier ask is **superseded, not deferred**: round 4
established that rules fire automatically off the Activities insert hook, so once the upstream typo fix ships
the rules engine itself covers every create path and a receiver would add a service plus the janitor write
class for no extra coverage (Q9 files the fix upstream instead; Q10/Q11/Q12 hold the remaining options).

- **D91 — owner-authorized model-routing exception for the round-2 rebase lane (2026-12-15).** The ruled child model
  `gpu-ai/qwen3.8-flash-next-radiance-long-context` was unreachable: LiteLLM's backend vllm (port 8000) refused
  connections, the model group carries no fallback, and two lane launches died at spawn with the provider error. The
  coordinator surface cannot resolve 16 semantic conflicts by itself (edit grants stop at the four ledger files;
  non-git shell denied), so the owner explicitly authorized running the rebase lane on the coordinator's own served
  model `gpu-ai/swift-qwen4-35b-radiance-tp2` — alive, proven by this session. Recorded because the standing rule is
  "never set the model parameter unless the user asks": this is the user asking, under an outage, and the
  authorization is scoped to this task family and this outage — not a precedent for routine routing.
- **D92 — owner ruled: `DISCIPLINE_BYTES` 150 000 → 170 000, `tool_output.max_bytes` 160 000 → 175 000 (2026-12-15).**
  The round-2 rebase measured the boards body at 167 997 B — over BOTH numbers — and the deeper fact is that **main
  itself grew the body to 163 747 B, so main was already truncating ~3.7 KB of its own contract on every board run
  before this ticket's law added ~4.2 KB more**: the C04 defect, live on the canonical base. D90's audit law applied
  again: the line existed because the cap truncated the file, and the cap had itself fallen below main's body — a
  constant outliving (this time undershooting) its force. The ruled pair restores the headroom relationship
  (body < line < cap, 1 264 B+ body margin) without touching any cross-suite raw-body pin — the split alternative was
  measured against the OLD base in round 1 and re-deriving it on the new base was priced as an F47-class re-pin leg.
  Same standing rule as D90: these numbers die when their force dies; audit at every base move.
