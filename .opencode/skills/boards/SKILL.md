---
name: boards
description: >-
  WeKan AI-Dev board flow for the agent-board-coord pipeline variant and the
  shared scheduled session (the agent-card-reconcile reconciler — the sole
  scheduled walker since the cf-140 Q-B retirement) — card pickup through one of
  four intake paths in priority order (FIRST the reconciler spawn's handed-off
  intake brief consumed without re-asking — the scheduled primary; SECOND a card
  id handed in the launch; THIRD the coord's own top-card walk of Rework → Not
  Started → Low Priority, kept as the fallback path for the boards-command
  entries — the reconciler's one scheduled walk serving both Provider flavors
  with the card's Provider: label routing models inside the run; FOURTH PROPOSE,
  a bounded shortlist of ≤3 pickable candidates presented in one question call
  when the other three named no card — never a silent pick; candidates on every
  path additionally skipped by the pickup-only dependency gate when an outbound
  `related-to` prerequisite is unsatisfied; the coord-to-coord spawn hand-off,
  the release wake and the deploy follow-up live in the Reconcile section), the
  claim-time `preload_board` consumer with its degrade law, the grouped-sibling
  flow running a card's inbound-`related-to` companions under one claim,
  card-driven kickoff where the five standard checklists
  (Services/Type/Model(s)/Lifecycle/Human in the Loop) and the two custom fields
  — `slug` (combined `[<slug>](<session link>)` value) and `Priority` (NUMBER,
  the serving-class kickoff input; model choice still rides the Model(s)
  checklist) — supply the answers pipeline-kickoff would ask live, the
  checked-stages-only Lifecycle stage gate with its single-authority Stage map,
  run-tag-free cf-<cardNumber>- slugs naming every surface, the iterative
  research-only loop for Research-labelled cards (ending at Review), the card
  lifecycle with post-plan write-back (Finished stays human-owned), the
  follow-up-card protocol landing Inbox (Backlog swimlane) with `parent_id` +
  `fixes`-edge lineage, the newest-at-the-head ordering law that makes a walk
  list's first card and Inbox's first card the newest arrival (MCP moves and —
  on a build carrying it — creates head-insert; a UI create still appends), the
  archive-and-never-ask no-cards exit plus the delegated proxy exit, and the
  batched question protocol. MUST-loaded by agent-board-coord and
  agent-card-reconcile at run start; load it anywhere else when working the
  WeKan AI-Dev board card flow.
---
# Boards

Board-driven intake and exit for the `agent-board-coord` family and the shared scheduled session (the `agent-card-reconcile` reconciler — the sole scheduled walker since the cf-140 Q-B retirement). The pipeline machinery (plan folders, chunks, gates, RESULT handoffs) is unchanged from `pipeline-conventions` and `pipeline-role-coord`; this skill defines only the board surface — where work comes from, what the card already answers, how a card moves, and how questions reach the user.

## Board facts

- Instance: `https://wekan.spencerslab.com`; board **AI-Dev**; swimlane **In Process**.
- Lists — the board structure is human-owned and DRIFTS; this enumeration is context, never a freeze — resolve list ids live (the board block's `lists:` section, else `list_lists`). Captured 2026-11-01, the **In Process** swimlane holds: **Not Started**, **Executing**, **Review**, **Rework**, **Finished** (human acceptance — the agent never moves there, and the dependency gate counts a blocker here as satisfied), **Low Priority** (deprioritised work — picked up last), plus two human-owned non-intake lists the flow READS: **Test** (acceptance-holding — a blocker sitting here also satisfies the dependency gate; never a pickup or grouping source) and **Cancelled** (human shelving — never picked). Pickup walks only **Rework → Not Started → Low Priority**. **Awaiting Answers** (reconciler-owned pause list — the flow READS it as a pause state of an owned card; only the reconciler moves a card in on breach and out when the answer lands back to **Executing**; humans may re-shelve; never a pickup or grouping source; its exits are human-owned like **Review**'s) and **Timeout** (dead-run destination — provisioned by the `scripts/provision-board.py` engine ensure and owner-applied at C19; never a pickup source; its triage is human-owned like **Review**'s; until the live board shows the list the dead-run alert degrades to a card comment plus its jsonl row per the Reconcile loop). Until the owner applies the lists (C19), the breach move leg degrades to an `awaiting-answers.jsonl` row plus a card comment (the `.pipeline/timeouts.jsonl` pattern — the row is the triage mechanism); that degrade is the shipped interim, never a permanent design.
- Board label **Research** marks a research-only card; matched case-insensitively by name. The agent never creates or mutates labels (human-owned). Labels whose name starts with `Pipeline:` are human board organization: the TRIMMED remainder of the label name is the track a human groups the card under, ONE card may carry several, and since cf-140 C17 none of it reaches the engine — registration is per card (Parallel pipeline loops), so there is no `default` fallback and no set to derive. `Pipeline:` labels are human-created in the WeKan UI and never agent-created or agent-mutated — the same posture as **Research** (D17/D19). Labels whose name starts with `Repo:` name the owning repo of a card for PICKUP filtering (Card pickup): the TRIMMED remainder of the label name is the owning repo's name, matched case-sensitively on the exact `Repo:` prefix, and a card may carry AT MOST ONE `Repo:` label — one carrying more is claimed by none of its conflicting repos, so the walk skips it and the run records the conflict in its RESULT. A card with NO `Repo:` label at all belongs to the DEFAULT PICKER repo (Repo identity below). `Repo:` labels are human-created in the WeKan UI and never agent-created or agent-mutated — the same posture as `Pipeline:` and **Research** (OQ-A1 COEXIST). `Repo:` is a pickup filter only: it NEVER contributes to a registration or a claim (Parallel pipeline loops), and neither does `Pipeline:` — since the leases retired, the two prefixes coexist on one card as human organization with no engine meaning on either side.
- Custom fields: exactly TWO board-level fields — `slug` (text, carrying the combined `[<slug>](<session link>)` link value) and `Priority` (NUMBER), both resolved by name with `list_custom_fields`. `get_card` is the only value source for `Priority` (`[{id, value}]`); the claim-time `preload_board` per-card dict does NOT carry it, so the value is read from the single `get_card` confirm at kickoff. `Priority` is a serving-class field consumed at kickoff — the D12 carve-out: model choice still rides the Model(s) checklist, so `Priority` modifies how the resolved model is served (the background leg moves engine, never model family) and never picks models otherwise. The legacy `session` field may linger on the live board but is retired: never read, never written (its board-level removal is human-owned). There is no `models` custom field (D12) — model routing rides the Model(s) checklist, never a field. Nor a `pipeline` field — that route was retired with D19: pipeline identity is LABELS, never a field.
- The five standard checklists on every card (future cards via the multi-action createCard rule — imported per the upgrade-ticket runbook — existing cards via backfill; the runbook owns their maintenance):
  - **Services** — derived folders ∪ a fixed extra set (D22). The folder half: the 13 `services/` folders `backups` `dev` `gpu` `gpu-ai` `grow` `home` `infra` `media` `monitoring` `personal` `proxy-backup` `proxy-local` `proxy-remote`, re-derived live from `ls services/`; the surface test regenerates this half from the repo, so folder drift fails loudly (D9). The extra half is fixed text, deliberately not folder-derived: exactly six non-folder work targets — `home-assistant` (the HA instance itself), `agent context` (the agent/pipeline machinery), and the four sibling worker repos `HomeAssistant`, `Home-Assistant-Label-based-Features`, `brother-ptouch-automation`, `CuratedForest.com` — one canonical spelling per repo, the worker-repo spellings shared verbatim with the `Repo:` table (D22).
  - **Type** — `feat` | `bug` | `debug` | `dep` | `refactor` | `chore` | `docs`.
  - **Model(s)** — `Qwen Large` | `Qwen Dense` | `Qwen Flash` | `Local` (gpu-ai). Default selection: `Qwen Dense`. How the check lands: agents creating cards pass `default_checked` to `create_card` (race-free by construction); the board's multi-action createCard rule carries the checkItem extras, but they are DORMANT until WeKan fixes the broken checkItem rule action upstream (`checkListId` field typo, present v12.64→main — details in the wekan-v12-upgrade ticket). A card that arrives with the default unchecked routes from the default selection WITHOUT mutating the card (see kickoff).
  - **Lifecycle** — `Session Rename` | `Worktree Creation` | `Exploration` | `Agent Decides Research` | `Planning` | `Test Writing` | `Chunk Development` | `Chunk Review` | `Final Review` | `Deployment` | `Single Session` | `Follow-up cards created` | `Human in the Loop`: the stages THIS card runs, in card order (`Session Rename` first, `Human in the Loop` last; `Single Session` kept by the OQ6 ruling) — only the checked items execute, and the checked set genuinely gates EVERY name, the two leading stages included: there is no always-run exception (D15). The two leading gates' opt-out consequences are written once each, in their Stage-map rows, never restated per stage. The Stage map section below is the single stage→pipeline mapping (coords cite it, never restate it). Nothing checked runs the standard default loop — the Stage map's Blank defaults section names its nine stages (D16); a card picked up for work cannot mean "run no stages". An unchecked Lifecycle checklist is a valid answer, not a gap: it runs that default WITHOUT mutating the card (the createCard rule's checklist extras stay DORMANT until the upstream WeKan fix — see the Model(s) note).
  - **Human in the Loop** — `Session Rename` | `Worktree Creation` | `Exploration` | `Agent Decides Research` | `Planning` | `Test Writing` | `Chunk Development` | `Chunk Review` | `Final Review` | `Deployment` | `Single Session` | `Follow-up cards created` | `Human in the Loop`: the SAME thirteen names as the Lifecycle row, in the same card order, ending with `Human in the Loop` — the checklists mirror each other, so a stop point can only name a stage the run's own vocabulary has; the stage mechanics live in the Lifecycle row and the Stage map, never restated here. The checked items are the active stop points: each one stops the run AFTER that step completes (even if a later stage is skipped). Default: `Final Review` — the run pauses at the whole-plan review hand-off before continuing. The plan-approval pause is separate doctrine and always applies regardless of the checked state (that pause is a pipeline gate, not a card bit — see the Stage map's `Planning` row); the visible check follows the same situation as Model(s).
- Access: the `dev-boards` MCP server — the wekan-mcp tool set (`get_card`, `list_cards_in_list`, `move_card`, `add_comment`, `list_comments`, `list_checklists`, `get_checklist`, `list_custom_fields`, `set_card_custom_field`, `delete_checklist_item`, …), write-capable; it is the agent's single MCP permission (narrow `dev-boards*`, D21 — server-name spelling: MCP tool ids keep the hyphen).
- `dev-boards` authenticates SERVER-SIDE via login-mint: `WEKAN_USERNAME` + `WEKAN_PASSWORD` arrive from the `wekan-mcp` Bitwarden LOGIN item and the instance URL rides that item's URI field (data, not values-config). The agent never handles credentials.
- Tool behavior unclear → load the `wekan-api` skill for WeKan API semantics (on demand, never at run start).
- The board structure (board, swimlane, lists, label, custom fields, checklist rules, bot membership) is a user-owned prerequisite; if it is missing the flow sees an empty board and stops cleanly per Card pickup.

## Stage map — what each checked Lifecycle item runs

The single authority for the Lifecycle consumption; `pipeline-role-coord` and the board-coord bodies cite this table, never restate it. Checked-stages-only: unchecked stages are skipped end to end; nothing checked runs the standard default loop (the Blank defaults subsection below) — never zero stages.

| Stage | What runs |
|---|---|
| `Session Rename` | the kickoff `session_rename` of the run to the slug — the same call is the sanctioned sessionID capture feeding `kickoff.coord_session`, the in-work mark and the `slug`-stack link half (`pipeline-kickoff` + `pipeline-role-coord` step 0 — cited, never restated here). Unchecked: the session keeps its title, `kickoff.coord_session` records `null` with reason `session-rename-skipped`, the in-work mark is skipped (it needs the id), this run's `slug`-stack line lands as the bare slug (the resume rule parses it, so resume still works), and the run is not hand-back-able to `agent-fuser` (D15) |
| `Worktree Creation` | the kickoff mint (`worktree_create` + `scripts/kickoff-mint-branch.sh`) then the warm script and `session_move` (`pipeline-kickoff` — cited, never restated here). Unchecked: no mint, no warm, no `session_move` — the run does its work **uncommitted, in place**, in whatever checkout and branch it landed in, `main` included, and the coordinator makes **no commits at all**: the run hands back an uncommitted working tree plus its file list, chunk and final reviews read that working diff, and step 10 has no surfaces of the run's to remove; the never-advance-`main` law is honoured by that absence of commits, never by refusing to work — landing on `main` is permitted, a commit onto it is not (D28). A resumed run (worktree + branch already present) is unaffected; STATE records `kickoff.worktree: null` + reason, `kickoff.branch_source` naming the landing checkout, `kickoff.commits: "none"` |
| `Exploration` | ONE `agent-explore` session — the read-only scout runs BEFORE research and planning; its summary lands in `EXPLORE.md` next to the plan file (the `pipeline-conventions` read order) |
| `Agent Decides Research` | the coord's own research loop per `pipeline-role-coord`'s Research section (cited, never restated here): one `agent-research` session per distinct research ask, serial unless the card carries the human-created `Research: Parallel` label; findings into the shared `RESEARCH.md` |
| `Planning` | `agent-plan` + the plan-approval gate (the plan-approval pause is a pipeline gate, not a card bit — it always applies regardless of checks) |
| `Test Writing` | the ONE `agent-test` session writing every chunk's tests before implementation |
| `Chunk Development` | the chunk loop's implementation: the coord's `agent-dev-local`/`agent-dev-pr` variant implements, one chunk at a time. With `Chunk Review` also checked the loop alternates dev→review per chunk; with `Chunk Review` unchecked the loop runs DEV-ONLY — a chunk completes on the dev's DONE plus validations-green `commands_run` evidence, judged by the coord from the command list itself (never on the dev's word); the dev still runs every command, determinism mandatory |
| `Chunk Review` | the per-chunk fresh-session `agent-review` step — validations first, then review. Checked-stages-only: unchecked it is SKIPPED end to end (the OQ15 ruling), never silently absorbed into `Chunk Development`'s gate |
| `Final Review` | the whole-plan review — one fresh `agent-review` session over all chunks, on the planning-tier model |
| `Deployment` | the `-pr` variants: push the ticket branch + open the PR per `pipeline-push-pr` (the explicit-user-request rule still governs); the `-local` variants incl. the alias: report "ready — commits local" and stop; merge and ArgoCD sync stay human-owned either way; a checked `Deployment` additionally brings in the deploy fixer — for the board family that is the RECONCILER's TOP-LEVEL `agent-dev-deploy-pr` spawn after the final whole-plan review (the Reconcile loop section's deploy follow-up, which replaces the `pipeline-role-coord` step-8b subagent launch for board-family runs; the non-board coord family keeps its 8b launch unchanged), and the fixer stays definition-only until first fire. NOT in the blank default set: the owner declined card #124's ask to default it (OQ3, D16), so no default run reaches this row |
| `Single Session` | OPT-IN run-shape (never in the blank default; OQ6 keeps it in the checklist): replaces the Test Writing/Chunk Development/Chunk Review run-shape — ONE session of the coord's `agent-dev-local`/`agent-dev-pr` variant implements the whole approved plan (running the plan's Commands itself — no chunk loop, no separate test session, no per-chunk reviews), then ONE final `agent-review`; the other checked stages still run, in card order |
| `Follow-up cards created` | the coordinator creates the deferred follow-up cards the ask produced, per the Follow-up cards section (cited, never restated here) — every one lands in the **Inbox** list of the Backlog swimlane, never in auto-pickup. Unchecked (it is not in the blank default, D16): the run creates no follow-up cards and the deferred asks ride the plan's open questions and the final summary comment for the human to card |
| `Human in the Loop` | the mirror checklist's checked items are the run's stop points — each checked stage pauses the run for the human through the `question` tool (its Board-facts row and the Card-driven kickoff section carry the rules, cited not restated). Unchecked as a stage: the card sets no stop of its own — the plan-approval pause is pipeline doctrine and applies whatever the checks (the `Planning` row) |

### Blank defaults

A blank checklist is an answer, not a gap, consumed WITHOUT mutating the card. Default when nothing is checked: the Lifecycle stage list is the standard default loop — `Session Rename`, `Worktree Creation`, `Exploration`, `Agent Decides Research`, `Planning`, `Test Writing`, `Chunk Development`, `Chunk Review`, `Final Review` — the NINE stages that make today's run-shape the default (D16, OQ2: a blank card renames its session and mints its worktree/branch at kickoff exactly as the scout-and-review loop it already ran), so every default run starts with the read-only scout (the OQ14 ruling) and closes with the whole-plan review. The blank Human in the Loop default is `Final Review`: the run pauses for the human at that hand-off.

Two members never enter the default stage list: `Deployment` and `Single Session` are OPT-IN, only what an explicitly checked box runs. And the default's `Agent Decides Research` replaces the two named research rounds — a blank run leaves research timing to the coord's loop above rather than fixing a round before or after planning; `Pre Research` and `Post Research` are not stage names in this generation, they arrive only as the legacy Research checklist's transition timing (the Transition section below).

A blank `Priority` field is the same kind of answer: unset is no explicit urgency — it resolves to the default serving class; agents may write the field (the D20 doctrine is Card-driven kickoff's), and bulk values come from the owner-run backfill (D19).

### Transition — cards still carrying the legacy Research checklist

Until the cutover below lands, the live board still ships the old **Research** checklist (`None` | `Before Planning` | `After Planning` | `Agent Decides`) — this ticket's own card #96 rode this rule at kickoff. A card carrying BOTH the legacy checklist and Lifecycle: Lifecycle wins — the stage list comes from the Lifecycle checks alone. The two leading gates read their checks like every other stage: a card checking `Session Rename` and `Worktree Creation` is renamed and minted at kickoff as today, and a card that leaves either unchecked opts into that stage's Stage-map consequence (D15) — the blank default checks both, so the skip path is a deliberate opt-out, never drift. Carried by this same rule (owner board-side merge, ruled 2026-11-30): a Lifecycle carrying the single item `Kickoff (rename + worktree)` consumes as BOTH leading gates together — checked runs the rename and the mint (the two Stage-map rows apply in their checked sense), unchecked takes both rows' unchecked consequence; cards still carrying the two separate names keep reading them exactly as before, and future cards arrive merged per the `board-rules-v12.78-kickoff-merge.json` artifact. The same ruling trims the Human in the Loop mirror to the nine stop-point stage names (kickoff plumbing and the meta item are not human stops); the Board-facts enumeration and the pin families citing the thirteen-name mirror realign on the owner's follow-up ticket. A card carrying only that legacy checklist is consumed with timing-only semantics: its checked items TIME the research around planning and never gate the other stages — Before Planning runs a `Pre Research` round, After Planning runs a `Post Research` round, Agent Decides runs the `Agent Decides Research` stage, None runs no research round. Such a card's stage list is the standard default loop in the new names (the Blank defaults section above) — the legacy checklist carries no stage vocabulary of its own. The same rule maps legacy Human in the Loop checks: Plan → Planning, PR → Deployment, Research → Pre Research (the best-guess mapping stands per this ticket's DECISIONS). The Research board LABEL is untouched by all of this — it stays the only research-only trigger. No Single-Session transition rule is needed: `Single Session` stays in the checklist (the OQ6 ruling kept it) and the v1 8-item cutover never landed on the live board, so no card carries a retired vocabulary to migrate away from.

### Board-side cutover — human-owned, documented, never agent-executed

Aligning the live AI-Dev board with the 13-item design is runbook work, in this order: (1) rename the **Research** checklist to **Lifecycle** and replace its items with the 13 names above, in card order, `Session Rename` first and `Human in the Loop` last; (2) replace the **Human in the Loop** items with the same 13 names; (3) rename the **Model(s)** items to the current four-label vocabulary above and re-check the rule's default-check — until that rename lands, the transition alias in the Card-driven kickoff section is what consumes a live card still carrying the retired dense item name; (4) update the multi-action createCard rule's checklist extras via the current-generation rules-import artifact `.agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/board-rules-v12.77-13item.json` — cf-124 C01 produces it modify-only (never run against the live board by an agent); per the OQ13 ruling it checks ONLY `Model(s)` → `Qwen Dense`, Lifecycle and Human in the Loop arriving unchecked so the blank defaults govern (the cf-106 `board-rules-v12.65-dense.json` and the cf-96 `board-rules-v12.65.json` it re-issues stay as the applied history); (5) ensure the human-created `Research: Parallel` board label exists (the C08 provision-engine label ensure). The import re-titles its rule to this generation and the provision engine matches createCard rule titles case-insensitively, so the next dry-run reads the not-yet-imported rule as drift — the engine telling the truth until step (4) lands; the legacy DISABLED `Std checklists + defaults` rule survives as applied history, its removal the owner's call. Agents never mutate board checklists or rule extras — the existing labels-are-human-owned posture extends to checklists; the owner applies the artifact and the renames POST-BACKUP, backup first, read back after. The one sanctioned agent-executed board-write leg is the `/wekan-board-provision` additive apply the owner directs: `dev-boards` creates the lists, `Bucket:` labels, rule pairs and the Provider/`Research: Parallel` label ensures after the human confirms the dry-run plan (the wekan-board-provision skill's step-3 contract governs; step (5)'s ensure rides it). Until a human lands steps 1–5, the transition rule above keeps old-shaped cards consumable, and no agent may rename anything on the board.

Expanding existing cards onto this generation is an owner-run, dry-run-default, additive backfill — `scripts/board-checklist-backfill.py` plans the sorted inserts offline and `skills/wekan-board-provision/references/checklist-backfill-runbook.md` governs the owner-executed apply leg — never a run's work.

## Config constants

The values the flow writes onto the board. They are a written-onto-the-board contract: copy verbatim, never re-derive or "correct" them — with one exception. `SESSION_URL_BASE` is the single RUNTIME value: D18/D22 (cf-50 round 2) supersede intake-D20's copy-verbatim rule for that constant alone, and the literal intake-D20 shipped has since been proven a dead host (coderd answers it `400` — malformed app-host grammar), so no reader may treat it as valid. Every other constant below — `RESEARCH_LABEL` in particular — keeps the copy-verbatim/never-re-derive posture byte-exact.

- `SESSION_URL_BASE` — THIS run's OpenChamber origin, defined as the launch command's `Session origin:` line value, copied verbatim. That line was produced at command expansion from the running workspace's Coder app-origin env `$VSCODE_PROXY_URI` (`{{port}}` → the `openchamber` app-slug label; host labels lowercased; the agent label KEPT — coderd parses it away for app slugs). coderd renders the env per deployment, so no label-order assumption survives and nothing is re-derived agent-side. Never a remembered, guessed or historically-observed host.
- Two-leg resolution of this run's `Session origin:` slot (D10/D13, ticket 2026-10-bug-session-origin-no-line): **leg 1** — a launch whose board command expanded takes that command's `Session origin:` line, copy-verbatim, canonical. **leg 2** — a launch with no board command expansion (a raw-chat kickoff, or a restart-reinjected leg that carried no line) runs `bash scripts/session-origin.sh` ONCE at claim and treats its emitted line exactly like the command's line: same vocabulary, same recognition set, same lowercased canonical host; the script executes the block's own derivation and probe fragments byte-equivalently (D12). The free-hand ban holds for both legs — block-or-script are the only sanctioned channels, never an ad-hoc env read or hand-run probe. If the script itself cannot run (grant absent or denied, file missing): the slot takes `Session origin: UNRESOLVED (session resolver unavailable)` — a terminal reason. Leg 2's line carries the block's three reason branches plus that token, and every UNRESOLVED — block-emitted, script-emitted, or resolver-unavailable — routes to the raw-id fallback below unchanged (D23 r2).
- Claim-once record (OQ2/D14): at claim the run writes the slot's line value verbatim — resolved base or the UNRESOLVED line — to STATE.json `kickoff.session_origin`; every later leg of the run RE-USES the recorded value instead of re-resolving, including a post-restart re-supplied launch, and only a run that has established none resolves. A no-line launch is never a stall: the sanctioned manual entry is `/pipeline-boards` (its expansion emits the line, leg 1) and a command-less launch runs the identical flow through the script leg (leg 2).
- The block self-probes its derived host before emitting — one `curl -m 5` at expansion; recognized answers `200`/`30x`/`401`/`403`. `Session origin: UNRESOLVED` is defined precisely, three branches: the app-origin env absent (the launch is not Coder-hosted), the template shape unexpected (`{{port}}` missing), or the derived host answered a code outside the recognition set (`400` malformed, `000` = DNS/connect/timeout — e.g. a brand-new gpu workspace whose exact split-horizon DNS record has not landed; the probe degrades that to the fallback below instead of shipping a broken link). Honest limit: the probe proves coderd recognizes the host from the workspace's own DNS view — not the human LAN view, not the authenticated leg (landing observations cover those).
- On `UNRESOLVED` the run PROCEEDS (user ruling 2026-10-25, D23 r2): every would-be link slot gets the RAW session id — claim-comment session line, the `slug` field's link half (`[<slug>](<raw session id>)`), research-only result comment — and the RESULT records the fallback (open_questions/friction). Never silently re-guess a host, and never write a raw id when an origin DOES resolve.
- Session links are exactly `$(SESSION_URL_BASE)/?session=<sessionID>` whenever this run's origin resolves — the `/?session=` form is OpenChamber's own router format (its integrations build the identical URL). Never a raw session id (D13) — that rule governs the resolved branch; the UNRESOLVED branch writes the raw id BY RULE, not by drift.
- Consistency check (the drift check reworded, D23 r2): every link this run writes must equal this run's `Session origin:` value (or the raw-id fallback when it says UNRESOLVED); a mismatch → RESULT flag, never silently re-guess. Historical links are frozen history — card #50's old comments carry the retired literal and its `session` field was re-pointed 2026-10-25 — compare only THIS run's writes. Whichever leg supplied the slot, the comparison baseline is the recorded `kickoff.session_origin` — a later leg re-uses it rather than re-resolving, so cross-leg drift is impossible by construction.
- `RESEARCH_LABEL = Research` — matched case-insensitively.

## Stamps and instants

Displayed stamps follow the workspace `$TZ` with its explicit UTC offset — the no-op session title `no-op <yyyy-mm-ddThh:mm>`, the claim and summary comment stamps, the board-block collection stamp, and STATE.json `updated_at` all render under that one rule (cf-96 OQ4).

- **Instant values are never reformatted**: epoch-ms fields (the no-op marker's `at`, `scripts/agent-board-coord-gate.sh`'s `date +%s%3N` arithmetic), file mtimes, and WeKan's stored card dates are values, not stamps — only a stamp has a zone to render in.
- **A fallback is the same instant, not a different clock**: `$TZ` unresolvable — absent, blank, or a zone the runtime cannot name — writes the UTC `Z` spelling instead of an offset. A workspace nobody has reprovisioned since the coder template gained `TZ` therefore stamps byte-identically to before, and mixed-era records coexist because `Date.parse` resolves either spelling to one instant.
- **Machine-side stamps have one writer**: every plugin-side stamp formats through the single `localIso` helper in `.opencode/plugin/card-runner/index.ts` — the run-registry rows' `at`, the audit-JSONL and `awaiting-answers.jsonl` / `timeouts.jsonl` `at`, and the board-block `collectedAt`. A run never rewrites a stamp it only reads. The lease era's `max(heartbeatAt, mtime)` staleness formula died with the beats (Parallel pipeline loops); the surviving elapsed comparisons all measure through the jump-checked clock helper, never by subtracting two wall stamps (the CLOCK LAW, Awaiting Answers).

## Repo identity

The run's repo name decides which `Repo:` labels this worker picks up. It is the BASENAME of the session's canonical project root — resolved through the sanctioned channel, the PARENT of `git rev-parse --path-format=absolute --git-common-dir` (a main checkout's common dir is its own `<root>/.git`, so the same derivation holds there), never the worktree's own basename — the same `project.canonical` the run registry anchors on, so every worktree of one repo resolves to the root's name — cross-checked against the repo's own generated `AGENTS.md`, which carries a `Repo identity:` line supplied by that repo's rules source (`.rulesync/rules/overview.md`). Both must agree: no `Repo identity:` line, or a line that does not match the basename → STOP the board-read side and return RESULT `status: NEEDS_INFO` naming the mismatch — never guess a repo name or host (OQ-A2, DECISIONS 2026-10-31). The table keeps all five worker repos in every copy; the default picker is named exactly once, in its row — a ported worker repo copies this body verbatim and flips only the `Repo identity:` line in its own rules source.

`Repo:` label spellings are exact, case-sensitive project directory names (OQ-B2). The owner creates the labels in the WeKan UI — human-owned like `Pipeline:`. The five worker repos:

| `Repo:` label spelling (exact dir name) | Default picker |
|---|---|
| `SpencersLab` | yes — it claims the no-`Repo:`-label cards |
| `HomeAssistant` | no |
| `Home-Assistant-Label-based-Features` | no |
| `brother-ptouch-automation` | no |
| `CuratedForest.com` | no |

Spelling history: card #93's text writes `Home-Assistant-Label-Based-Features` — that capital-B is a mis-cased historical spelling of the LBF directory; the label spelling is the exact lowercase-b dir name in the table above. Card #124's text writes `CuratedForest` with no dot — the same mis-case class: the ruled label spelling is the exact directory basename `CuratedForest.com`, the canonical string shared with the Services fixed extra set (the Services bullet under Board facts is that list's authority — one canonical spelling per repo across both lists, D22).

The spelling law is exact-equality and silent: a `Repo:` label that is not the directory basename matches nothing, its cards are never picked, and no error is reported — the cards are silently unclaimable (D22). The live Planning list titled `CurateForest.com` (missing the `d`) is a list title, not a label: it neither satisfies nor conflicts with a `Repo:` label, and it is recorded here so the next reader does not "fix" the table to match the list — renaming that list is the owner's call.

## Card pickup

**Intake paths — a board run's request arrives through one of FOUR paths, in priority order; this paragraph is that enumeration's single home: the coord bodies and the boards commands cite it, never restate it.** FIRST, the spawn's launch brief (the D5 handed-off intake generalized to post-Q-B vocabulary) — the scheduled spawn carries the card's title, description and comments — the whole intake — in the coord's first launch message together with the pre-resolved checklist answers, and those are consumed without re-asking (the contract's home is the Reconcile loop's spawn paragraph, cited, never restated); on the scheduled flow this is the PRIMARY path. SECOND, a card id handed in the launch (command argument or chat) → `get_card` it; that card is the request (step 1 below). THIRD, the walk of steps 1-5 — a boards-command launch that names no card walks lists as the coord's own work; the walk-path paragraph at this section's foot states which entries run it. FOURTH, PROPOSE: when none of the three above named a card, the coord reads the pickable candidates through `dev-boards` (the scoped claim-time preload or the per-list reads) and presents a bounded shortlist of ≤3 candidates in ONE `question` call — each option the card's title, card number, list and a one-line description digest — and the user picks; never pick silently, never fabricate a request. On every path the empty-or-fully-filtered board keeps its standing exit: step 5's `no-cards` no-op marker + archive, never a fabricated request.

1. Card id given in the launch → `get_card` it; that card is the request.
2. Otherwise walk the lists in order **Rework → Not Started → Low Priority**,
   each list top-to-bottom (`list_cards_in_list` response order IS board
   order) and take the first card found — the **newest** arrival in that list:
   `move_card` re-inserts at the head and, on a build carrying it,
   `create_card` head-inserts by default too (the `wekan-mcp` skill's
   `position` row — cited, never restated here), so whatever the pipeline puts
   into a list outranks what was already there; a card minted in the WeKan UI
   still joins at the list's end.
3. Confirm the candidate with `get_card` — the by-list projection omits
   `cardNumber`, custom fields and labels, so pickup facts always come from
   the single-card read.
4. Repo filter (cf-93, OQ-A1 COEXIST) — the candidate is ELIGIBLE for this
   run only when its labels include `Repo:<this run's repo>` (the run's
   repo resolves per Repo identity above), or it carries NO `Repo:` label
   at all AND this repo is the default picker. An ineligible candidate is
   SKIPPED like any other ineligible candidate — the walk continues to the next card —
   and repo-mismatch skips count toward the `no-claimable-cards` no-op
   reason (no third reason token — DECISIONS 2026-10-31; the claim-attempt
   cap this clause once counted toward retired with `occupied` — DECISIONS
   2026-11-29 — the walk's bound is the list). A card carrying more than
   one `Repo:` label is
   claimed by none of its conflicting repos: skip it the same way and
   record the conflict in the run's RESULT.
5. Nothing anywhere → write the no-op marker with reason `no-cards` (the
   No-op marker subsection; a failed write never delays the end), then
   archive the session per that subsection's Archive exit step — never a
   "should I close out?" question — and report no work, stopping cleanly:
   RESULT `status: NEEDS_INFO`, `open_questions: no cards on the AI-Dev
   board`. Never fabricate a request.

The card description is the request. Claim the card per the Card lifecycle before kickoff.

The walk never visits **Executing** — membership there alone means the card is owned by a run, and one session runs one card; the membership is the whole evidence, no lock state is consulted to reach it (`.pipeline/**` is plugin-owned and never read by a worker — Transport) — nor **Timeout** (reaper destination; its triage is human-owned) nor **Awaiting Answers** (the pause list above — its exits are human-owned; it is never a pickup source). Membership alone is also the whole protection: the walk never restarts an **Executing** card, not even one whose run has gone quiet, and nothing there is adopted; a resumed run returns through the owner's relaunch and the `slug` stack (Resume vs new run below), never through a second pickup. On parallel runs the candidate is additionally filtered by registration and membership per Parallel pipeline loops below. A candidate's `Provider:` label routes models inside the run per Provider filtering below — the walk itself applies no provider filter. The step-4 `Repo:` eligibility test is part of the walk itself: it runs after the `get_card` confirm and BEFORE the registration/membership check and any claim.

**Dependency gate — a candidate with an unsatisfied prerequisite is skipped.** With the claim-time preload's dependency lines in hand (the consumer rule lives in the Board context section — the read is scoped to **In Process** there, and the edge universe stays board-wide under that scope), evaluate every walk candidate against them BEFORE its `move_card` to **Executing**: the candidate is SKIPPED when one of its **outbound** `related-to` edges points at a prerequisite that is neither archived nor sitting in a list titled **Test** or **Finished**. The direction is a lab convention, not server behaviour — a line `A →related-to→ B` is stored on **A**, the drawing card, and means **A waits for B**, so A is the dependent and B the prerequisite; the server gives `related-to` no edge semantics of its own (the dependency tools' surface is the `wekan-mcp` skill's contract — cited, never restated here), so the whole gate is consumer-side doctrine this skill writes. Only the drawing card stores the edge — neither the board-wide edge list nor the preload synthesizes an inverse twin — so the gate reads exactly the candidate's own stored `dependencies` lines. `related-to` is the **sole gating type**: `blocks`/`is-blocked-by` are **display-only** — read for reporting, never gating — and `fixes`/`is-fixed-by` and `duplicates`/`is-duplicated-by` never gate pickup; this supersedes cf-96's OQ2 both-directions ruling that made `blocks`/`is-blocked-by` the blocking edge set — zero such edges are live, so nothing migrates. A mutual or ambiguous pair — the candidate and a prerequisite pointing at each other, as a direct pair or inside a cycle the payload's lines reveal — never gates: the pair is REPORTED (candidate `_id`, far-end `_id`, both cards' lists) and the candidate stays pickable, because gating a cycle is the deadlock that would stall the hourly walk itself — the tie-break is the law, not an edge case. Test/Finished membership resolves by list TITLE against the runtime id map — the board block's `lists:` section, or `list_lists` when no block rode the launch or the prerequisite's list id is not in the block's map (the block carries only the named swimlane's lists and titles repeat across swimlanes; the preload's swimlane and list entries carry their titles beside ids, so the membership test reads the scoped payload) — the plan-time live ids ride the STATE.json claim record for traceability, never this skill. Every reference keys on the card `_id`; `card_number` is display-only identity, never a join key (it re-counters on cross-board moves). A prerequisite that reads `archived: true` never gates. The gate decides only whether a card may **start**: it evaluates once, before the move, and nothing mid-run re-evaluates it — a run already holding its card completes its stages and hands the card to **Review**, which stays the release point (D6). On a skip the run releases the held claim with `pipeline_release(outcome:"abandoned")` and walks on; a launch-given card that fails the gate is reported and left, never forced. Every skipped candidate is REPORTED — candidate `_id`, the prerequisite's `_id`, and that prerequisite's list — in the RESULT and in the claim comment of the card the run finally takes, so the walk is auditable. An edge whose far end sits outside the scoped payload's grouping is NOT yet the deleted case — the edge universe is board-wide, but a prerequisite CARD parked in another swimlane is absent from the grouping — so settle that far end with ONE targeted `get_card` first: its list membership and `archived` flag, judged by the satisfaction law above. Only an edge whose far end then resolves to no card at all (deleted/moved away) fires the NON-GATING branch, which stays reserved to exactly that answer: it never gates, and the relation is never assumed either way — skip it safely and REPORT the edge's endpoint ids like a skipped candidate (claim comment and RESULT).

Resume vs new run (D11) — before minting anything, read the card's `slug` custom field. The field is an append-only STACK of combined `[<slug>](<session link>)` lines, newest LAST (Post-plan card write-back): this run's slug is the bracketed link text of the **last non-empty line**; a legacy bare value yields the slug whole. Mixed live shapes are TOLERATED on read, never rewritten — pre-flip cards hold a split value (bare slug in `slug`, the session link in the retired `session` field) and some carry duplicated combined lines; those stored values are frozen history — the parse rule tolerates them on read and never rewrites them.

- It names an existing feature folder whose `STATE.json` `plan_status` is not
  `complete` → RESUME that run: no kickoff minting, no new slug — continue
  the chunk loop where it stopped.
- The run it names is `complete` (card re-picked, e.g. sent back to Rework)
  → start a new sequential run `<slug>-1`; each further completed re-pick
  continues the sequence `<slug>-2`, …. The sequence keys on the stack's
  NEWEST (last) line: a card whose newest line names a `complete` run
  follows this rule even when older lines name earlier runs.
- Unset, or no matching folder → fresh kickoff.

**The reconcile brief** — path 1 of Intake paths above, the generalized D5 handed-off intake: the shared reconciler's spawn carries the card text itself (the spawn contract — title, description and comments ride the FIRST message) plus the pre-resolved answers (provider, model tiers, variant, sibling group), and they are CONSUMED, never re-asked — the card-driven-kickoff law applies to the brief just as it applies to the card. The brief IS the request; the later `get_card`/`get_card_details` reads serve the kickoff facts (card number, fields, checklists), never a refetch of the intake expectation. A race at claim — a card the brief named, whose row names a live foreign holder at this coord's `pipeline_claim` — ends the run `status: NEEDS_INFO` naming the holder; the card stays pickable and the next tick re-walks (the reconciler pre-filters, it never claims).

**The walk above is the FALLBACK path (D5, the removal-evaluation answer — Intake paths' third):** the fallback walk stays the coord's own work for the boards-command entries `/pipeline-boards`, `/pipeline-boards-hourly` and their pr/scheduled forms; a manual launch that names no card is not a walk entry — it is Intake paths' FOURTH (PROPOSE). Only the SCHEDULED walk moved — to the shared reconciler (the Reconcile loop section below), which runs steps 1-5 identically and hands off BEFORE the claim; the coord keeps the claim, the board moves and the kickoff whatever the entry path was.

### Provider filtering — one scheduled walk, per-card routing by Provider label

OpenChamber's scheduled tasks have no label filter — and there is one scheduled walk, run by the shared reconciler (the Reconcile loop section below): the reconciler's hourly tick walks the board once and hands each pickable card to a fresh coord run, while the card's `Provider: API` / `Provider: Local` label routes models inside the handed-off run rather than filtering pickups. A `Provider: Local` card and an unlabeled card are both eligible to that scheduled walk; the label sets the provider, it never gates eligibility. The label is resolved exactly like the `Pipeline:` derivation — `get_card`'s `label_ids` against `get_board`'s labels, the single-card read being the source (the by-list projection strips labels; the board block's `labels:` section carries these labels automatically — new labels ride it with no code change). The Provider label never gates a registration: since the leases retired there is no claim identity for a label to hold, so the `Provider:` label routes the model inside the run and nothing else.

- **One scheduled walk, both flavors** — the reconciler's walk takes `Provider: API` cards, `Provider: Local` cards and unlabeled cards alike: it is the steady-state taker of the unlabeled pool, the pickup intent the final-approval round planned (no contention class exists to race with). The card's Provider label answers inside the spawned run — the spawn decision applies no provider filter, and the fallback walk (Card pickup above) reads this same section.
- **Ask on the unlabeled card** — a run that takes an unlabeled card MUST ask the user which provider applies — ONE question in the kickoff round, before consuming the Model(s) checklist or any provider routing — and request the user apply the matching `Provider:` label. The question's option list leads with `Local` as the RECOMMENDED first answer (the self-hosted provider is the routing default in `pipeline-models`), with `API` as the explicit hosted choice. That ask is the only place a human learns a card needs a `Provider:` label — it is never weakened. Labels stay human-owned (D17/D19): the agent never creates or mutates them, so the ask ends with the human labeling. A scheduled run holding the claim waits on the answer (question-notify pushes the ask) — the accepted steady-state trade-off. A manual run — a launch naming a card id — takes its card even unlabeled, and it asks under this rule too.
- **Routing, once the provider is set** — a run with `Provider: Local` (or an unlabeled card answered `Local`) routes EVERY tier through the `pipeline-models` local mapping (treat the Model(s) checklist as `Local`-checked); a run with `Provider: API` routes from the checklist as today — and "as today" covers a blank checklist too, so a `Provider:` label never rewrites the standard default selection (`Qwen Dense`, resolved by `pipeline-models`): the labels add the `Local` treatment or withhold it, they never pick the model. `pipeline-models` stays the size-and-mapping authority — cite it, never restate its table.

## Reconcile loop (agent-card-reconcile)

The shared reconciler (`agent-card-reconcile`, run by the `.agents/loops/card-reconcile.md` scheduled task) is ONE persistent session that owns the SCHEDULED board walk and the hand-off — the sole scheduled taker since the Q-B retirement left no second walker to delegate to. The walk is SHARED authority, not a copy: the reconciler runs Card pickup steps 2-5 exactly as written — the Repo identity filter, the dependency gate, the Provider routing of Provider filtering and the registration-availability pre-filter all read from their homes above; what it does NOT do is claim: the coord it spawns performs `pipeline_claim` itself, so the registered holder is always the working session (the release owner-check and the wake address depend on it). Its own board writes are the moves this section's rows allow (the Awaiting Answers move, the Timeout degrade, plus comments) — never a claim, never a pickup of a card it did not spawn.

**Per-tick inputs.** (1) ONE scoped `preload_board` (`swimlane_titles: ["In Process"]`, `with_checklists: false` when advertised — the claim-time consumer law of the board context block, cited, never re-derived). (2) Live session status: `pipeline_reconcile_state` (`action: "read"`) — the ONE call, replacing the old session-listing walk with its server-side filters (one bounded answer carries the registry rows, the slim session records and the derived liveness; the byte cap bounds the answer AS RECEIVED, notes included, sections shed whole with the shed named, and the notes home is where the answer names any bound it hit — list caps, skipped Form reads), with busy/finished DERIVED from the record timestamps: busy ⇔ in the active map OR `time.busy`/`time.updated` fresh; finished ⇔ out of the active map ∧ a terminal field present. The rule that makes a run DEAD adds the leg this read cannot see — the verdict rule below carries it. There is no busy/idle/pending enum anywhere — the status is always derived, and `session.idle`/`session.status` are never depended on. The event stream is an accelerator, never the truth (a volatile stream by contract — the durable Form read in row 1 is the truth). The gate script's tree-age rule stays the freshness floor.

**The liveness floor is process-agnostic.** `GET /api/session/active` is PROCESS-LOCAL (the two opencode servers share one db): absence means "not running here", never "idle" — a session missing from one port's active map is checked against the other port's map and the record timestamps before it is called gone. A blocked (question-paused) session stays busy and active forever and never self-times-out, so liveness never reads pause as death. The floor now ships inside `pipeline_reconcile_state`: the record-timestamp floor is authoritative, the sibling active map is an optional accelerator, and absence from a map never answers *gone*.

**The spawn contract**, per pickable card — the pre-spawn re-check runs immediately before minting: **Executing** membership + the registry/walk evidence the card is unowned (the claim-before-move equivalent, M2). Resolve the card's Model(s) checklist to the tiers through `pipeline-models` (the mapping authority — cited, never restated), read the checked Lifecycle `Deployment` bit for the variant — checked ⇒ spawn `agent-board-coord-pr`, default ⇒ `agent-board-coord-local` — resolve the successor chain before any spawn (M2: a legacy handoff successor re-points tracking, it never re-spawns — the matrix's row 3; in-place re-grounding creates no successors, so the resolution guards pre-ruling lineage only), then create the coord session with `POST /api/session` carrying `agent` + `model` + `location` (the project root: the coord's own kickoff mints its worktree per the checked `Worktree Creation` stage) + `metadata` (the card id, `cardNumber`, the slug, `parent` = the reconciler's own session id, the provider answer, the variant) — the metadata stays SMALL (the ~3.0 KB PATCH bound; read-merge-write: patch the record you just read, never a stale copy) — and send the first prompt as the card-driven-kickoff launch text carrying the launch brief WITH the board context block AND the card title, description and comments: the whole intake rides the FIRST message. The pre-resolved checklist answers (never re-asked at kickoff — the card-driven-kickoff law) ride the same message, with the resolved model tiers, the provider answer — for an unlabeled card the reconciler asks the user ONE question (the Provider filtering kickoff-round ask) and records the answer in the brief — and the sibling group (the grouped-sibling trigger, inbound `related-to` edges, evaluated once at walk time; the coord keeps the sibling moves). The C04 header-scan mark keeps the card-runner hook from re-injecting the block on later prompts.

The checklist answers riding the brief are consumed per the Stage map's Transition subsection (M3 — three generations coexist live; a blank checklist is an answer, not a gap — the nine-stage default, never "card not ready"; cited, never restated).

**The verdict rule, stated whole.** A run is DEAD — the class the firewall stops and the dead-run row records — only on the conjunction: a terminal record ∧ the card still sitting in **Executing** ∧ no fresher generation on the row (row 4), with any staleness measured through the jump-checked helper. The plugin's own terminal test is the weaker thing: a field-presence DISJUNCTION at the classification site (a terminal `outcome` stamp OR a present `time.idle`, plus a status word on hosts that happen to emit one), because it never reads the board. So the membership leg is doctrine, and it lives here — nowhere downstream can reconstruct it. Read that status half with care: production records carry no documented status enum (R3 — `session.idle`/`session.status` are never depended on), so the leg is a host-shape tolerance that may never corroborate, and no sentence above it may treat a status field as a live signal. Absence is unknown, never death.

**The decision matrix** — ONE ordered list, evaluated in this order per tracked run; the order is law (B1): row 1's question branch PRECEDES every dead-run verdict, and a tree-age-only verdict must never classify a question-paused run dead.

1. a pending question Form — the `GET /api/session/:id/form` read with `metadata.kind === "question"` and `state.status === "pending"` (the Form READ is the discriminator, never a timestamp heuristic — the X4 gate) — age > 15 min → the breach procedure (Awaiting Answers subsection — the C10 home; its Form cancel fires `form.cancelled`); age ≤ 15 min → WAIT (do nothing). This branch PRECEDES every dead-run verdict: a question-paused session stays busy forever and never self-times-out, so tree age must never read it as dead.
2. run finished ∧ card ∈ **Review**/**Finished** → objective met → retire tracking — board membership is the ONLY objective signal: never a session field, never an LLM judgment (§1.4/§6.3).
3. run finished ∧ card ∈ **Executing** ∧ a fresh successor (a `parentID` chain OR the slug-stack newest line naming a live session) → legacy compaction handoff — a successor spawned under the RETIRED spawn-successor protocol; in-place re-grounding creates none (cf-126 C07; ruling A 2026-11-27) → do nothing beyond re-pointing tracking at the successor (M2: resolving the successor chain before any spawn is mandatory — now a LEGACY GUARD: it keeps the reconciler from spawning onto, or dead-verdicting, a pre-ruling successor that is still live).
4. run finished ∧ card ∈ **Executing** ∧ no successor → dead run → alert + forensics + triage: the reaper's surviving legs re-homed (HA push `haNotify`-gated, the jsonl row, a comment on the card; the **Timeout** move per the O3 degrade — C15 wires the final shape; until then comment + jsonl).
5. the card changed since the last reconcile → card-runner's detection machinery (the C12 contract, cited) hashes the canonical projection per tick, classifies the delta human-vs-agent, rewrites the CARD.yaml line, and forwards ONE bounded line to the run's session — the bounded forward (the M6 law above).
6. busy/running → do nothing.

Exits: a walk that finds nothing pickable takes the marked, archived `no-cards` exit; a tick that found a live reconciler forwards its tick text to that session and ends with the `delegated` marker (the No-op marker subsection below — on that exit the reconciler claims nothing and writes no board, so the writer predicate holds by construction, and it keeps its own session id: the rename leg is skipped).

The deploy follow-up (the board family's shape, D18): when a spawned coord's final whole-plan review passes and the card's Lifecycle `Deployment` is checked, the reconciler spawns a TOP-LEVEL `agent-dev-deploy-pr` session — the card, plan-folder, worktree and branch brief, plus this contract line: "when done or out of context, notify the reconciler (or let the user do it) and leave a card comment". This replaces the `pipeline-role-coord` step-8b SUBAGENT launch for board runs (a child would sit past the depth bound and the user works with the deploy session directly); the non-board coord family keeps its 8b launch unchanged, and the deploy agent stays definition-only until its first owner-triggered fire.

The wake contract: every successful release with a non-empty set wakes the tracked session through card-runner's WAKE_AGENTS leg (the roster holds ONE name since the Q-B retirement — `agent-card-reconcile`, the session this section describes; the Card lifecycle bullet is the release-side home). The wake is outcome-blind: done, abandoned, and a legacy `handoff` release fire it alike — the token is DEPRECATED under ruling A (2026-11-27): in-place re-grounding keeps its registration and its card, so no new run releases with `handoff`; the engine still accepts and audits it for pre-ruling in-flight callers. A wake that cannot be addressed costs only the wake; the next tick self-heals.

The reconciler's own context reset rides the same repo-wide compaction pointer contract every session in this repo gets (cf-126 C03 owns the mechanics; this section names the contract only): the reconciler re-grounds in place — the marker lookup in its loop text and the board reads are re-consumed at the step boundary; files and the board are the bus. (cf-140 C07 renamed the subject dispatcher to reconciler; cf-126 C07 58b9ec295 changed the semantics from successor-bootstrap to in-place re-grounding — both are honoured here, and the semantics come from the newer ruling.)

**Run-state → delivery** — when a wake or a card change must reach a tracked run, the record's derived state picks the delivery shape — the state names are what `pipeline_reconcile_state` derives through the floor above (its per-row `run` carries the derived liveness fields; a clock-jump withhold rides `clockWithheld`):

| Run state (derived per the floor) | Delivery |
|---|---|
| running (busy) | `POST /api/session/:id/prompt` with `synthetic: true`, `delivery: "queue"` and a caller-supplied idempotent inbox id — the notice queues behind the busy work, and the id makes a re-sent wake a no-op |
| idle-resumable (finished, `time.idle` present, not gone) | the same call — an inbox item on an idle session STARTS it, which is the desired resume shape |
| no-op ended (a marked no-op exit whose marker carries the reader-side scheduled-kind discriminator — the No-op marker's suppression conjunction) | NEVER wake — the marked no-op exit is the suppression the reader's conjunction keys on |
| legacy successor (matrix row 3 — pre-ruling lineage; in-place re-grounding creates none) | deliver to the SUCCESSOR once — the re-pointed tracking target |
| gone / archived (the 404 or `?archived=true` answer) | never recreate the session; persist the undelivered notice for the owner; spawn ownership stays the coordinator's |
| wedged (repeating `session.compaction.failed` rows) | never pile prompts on a wedged session (the #56784 class); relaunch-FRESH is the coordinator's call, not the reconciler's |

A change notice NEVER uses the question path and never pastes a card payload into a prompt — the bounded-forward law (M6) governs: re-write the `CARD.yaml` line (one line, < 300 chars, hash-deduped, coalesced, capped at five per card before the human-visible flag — the card comment + the `card_forward_capped` audit row; the C12 home).

**Always-link rule.** Every reconciler board comment (claim, breach, dead-run, summary) and every tick report names its card as a LINK — never a bare card id. The canonical form is `https://wekan.spencerslab.com/b/<board_id>/ai-dev/<card_id>`; the short `/cards/<number>` form is wrong and banned (it only ever resolved through the instance redirector). The reconcile read precomputes `{cardLink, branch, remote, prUrl}` per row, so a compliant report costs zero extra calls: carry `cardLink`, the run's remote branch, and `prUrl` when it is not null. `cardLink` answers null only when no board id resolves — then the row's slug and card id ride instead, never a minted link.

### Awaiting Answers (question breach + resume; the .pipeline/awaiting-answers.jsonl degrade row)

The clock: the question's age reads from `askedAt` on the C08 question record; the Form record itself carries no ask-time, so the fallback chain is the event `created` → `time.busy` (R3 §1), and the window is `questionWindowMs` (the 15-minute card window; `questionDedupeWindowMs` is the split dedupe, below). The Form READ (`GET /api/session/:id/form` — session-scoped route; the location-scoped `/api/form` only answers with the session's own location, #63376) is the truth; the C08 record is the join + accelerator. CURRENCY (ruled (c)+(b), 2026-11-26): `askedAt` is the CURRENT ask's stamp — a genuine new ask RE-STAMPS the record (same callId → swallow; a different callId carrying the same first-question text within the `questionDedupeWindowMs` window → swallow, first-arriving id stands; different text or outside the window → re-stamp). A stale record stamp would breach a live minutes-old question up to ~15 min early (the measured C08 hazard): a run whose current ask is 4 min old does not breach at first-ask+15min−ε; the second-ask+15min+ε does. The B1 order as procedure: the breach branch is evaluated before any dead-run or finished verdict for the same run in the same tick — a question-paused session is busy forever (matrix row 1 precedes every dead-run row), and a run with a pending question never spawns a replacement, whatever tree-age says.

The breach procedure — one pass, idempotent: (1) record the question on the card — `add_comment` with the question text, the `askedAt` stamp and the session link (Config constants; the excerpt on the 240-char ceiling discipline); (2) `move_card` Executing → **Awaiting Answers** (degrade: list absent → the `awaiting-answers.jsonl` row plus the comment still lands — the C09 law); (3) settle the Form — `DELETE /api/session/:id/form/:formID?message=<the sanctioned stop text>` fires `form.cancelled` (P6: otherwise the orphaned question suspends the run forever, #63376) — the message is ONE spelling, byte-equal in both homes (the coord-side home is the Batched question protocol's sanctioned stop): "card-runner: question unanswered >15 min; recorded on the card and moved to Awaiting Answers; make plan-folder state current and stop cleanly; a user answer lands as a card change and wakes this session." Optionally `interrupt?resume=false` when the session is mid-turn (record without scheduling — the R3 door; never `resume:true`, if in doubt omit). (4) alert — the O2-RULED channel is the admin-HA tier, `haNotify`-gated, its transport live from C15's re-home; until then the alert shape is the card comment (step 1) + the jsonl row — recorded honestly: at a wave-2 tip no phone push exists for breaches, the channel is ruled, the transport lands at C15. (5) clear the C08 question record (the record module's remove verb — the reconciler-side file op). (6) continue the tick: start the next available task (the walk + spawn contract, C07 — the card's explicit ask). The tool-callable form of these steps is `pipeline_reconcile_state`: `settle-form` IS step (3) (its capability-gated leg and its HTTP fallback both carry the ONE sanctioned stop-text spelling; the DELETE line above stays the sanctioned shell fallback when neither settle path is reachable), `clear-question` IS step (5)'s record removal, and `record-awaiting` writes the jsonl row through the plugin's single awaiting-answers writer.

The `.pipeline/awaiting-answers.jsonl` row shape — the `.pipeline/timeouts.jsonl` vocabulary pattern: one row per breached question, `{at, cardId, sessionID, questionExcerpt, reason}`. While the list is absent on the live board (provisioned by the `scripts/provision-board.py` engine ensure, owner-applied at the Final Review stop) the row plus the comment still land — the list-absent degrade is the shipped interim, never a permanent design. The clock-jump law (owner-ruled 2026-11-26 — the measured ~7h37m host jump fired the 2 h reap on a LIVE lease; the breach window is the same arithmetic class): before ANY breach action the reconciler runs the withhold-on-anomaly checks — (a) cadence cross-check: the ask age wildly exceeding the reconciler's own tick-cadence record (an hourly schedule cannot legitimately produce a 7 h age between consecutive ticks) = jump or downtime suspected → WITHHOLD the breach + a `clock_jump_detected` record + report; (b) stamp coherence: `askedAt` in the future of any other stamp read this tick (Form `created`, `time.busy`, the tick's own start) = the clock moved → withhold; (c) the corroboration floor: a breach requires the Form-pending FIELD state (the truth read) AND the record join — never the elapsed arithmetic alone (wall arithmetic never corroborates wall arithmetic). Asymmetry: a FORWARD jump fails safe toward "ALIVE, do not breach" (no Form cancel, no card move, no next-task start off the breach leg — a breached-on-jump question is the mass false-zombie at card scale); a BACKWARD jump fails toward "do not breach, ESCALATE loudly" (a genuinely 15-min-old ask stretched to hours is a withheld breach + an owner-visible escalation, never a silent wait). Lane posture: refuse to act on the arithmetic and report — never pick a clock, never re-base stamps. The R-8 capability gate: the breach leg flips on only after the Form surface is re-proved on the deploy build; no Form route → CONSERVATIVE degrade — do not spawn over a possibly-paused run; record + flag owner (the RV §4.4 degrade law).

The resume procedure — the answer's channel is the Form RESPONSE. The `question` call returns with the human's answer and the run continues in place; the breach `add_comment` is the human-visible RECORD of what was asked, never the resume signal. This is a doctrine fact, not a simplification: the tick's per-card read carries NO comments, so a comment-only answer is invisible to the reconciler and no comments read is added to the tick (the M9 ruling — the comment channel stays a record, the Form stays the answer). What the reconciler watches is the same truth read row 1 uses: the run's Form surface stops answering a pending `question`, and its record stops reading parked. When that lands while its card still sits in **Awaiting Answers**: `move_card` back to Executing + forward ONE line to the run's session (`synthetic` + `queue`, an idempotent inbox id — the session is idle-resumable; an inbox item starts it, the Run-state → delivery table): "the answer landed — re-read CARD.yaml (refreshed) and continue." The refresh of the dump rides C12's forward leg — the run-side effect is a re-read CARD.yaml. The run re-enters its loop at the stop point (the Human stops posture): the card stayed claimed throughout — the registration/claim never lapsed; no re-kickoff.

## Parallel pipeline loops

The worker iteration one scheduled tick drives — C06's tick prompt names exactly this section: run exactly one Parallel pipeline loops iteration, first `pipeline_status`, then follow the skill. One session, one card, one iteration; the card-driven kickoff, Stage map and RESULT machinery all run unchanged underneath it. The lease machinery this section once carried is retired: **registration is the contract now** — the Reconcile loop's reconciler owns the scheduled walk, a run's card is one row in the durable registry rather than a set of files it holds, and the guardrails below are the ones the retirement kept.

- **Transport (D29/D34).** The FOUR `pipeline_*` tools are card-runner's verbs: `pipeline_claim` registers, `pipeline_release` retires, `pipeline_status` reads the registry, `pipeline_reconcile_state` answers the Reconcile session-state read and carries its write legs (`record-awaiting`, `clear-question`, `settle-form`, `rename` — the Reconcile section is the authority on when each fires). The pulse verb retired with the leases — liveness derives from session records, never from beats. On v2.1.4 they are reachable ONLY through Code Mode: call `tools.pipeline_claim` etc. from inside `execute` (flat registry ids; the R-1 duty re-proves this reachability on every host bump). They never appear in the native provider tool snapshot, so nothing here relies on the family's per-tool permission rows — those rows are inert future-proofing and the operative grant is the `execute` allow. The `.pipeline/` runtime dir is plugin-owned: agents never read, write, or delete its files — the four tools are the only surface.
- **No tracks.** `Pipeline:` labels stay on the board as human organization (Board facts; the human-owned posture is unchanged) and carry NO engine meaning: nothing derives a claim set from them, no `default` collapse exists, no typed pipeline id and no hand-typed set is ever a claim input. A card runs under its own id alone, so `Repo:` is likewise invisible to the registry (OQ-A1 COEXIST survives as a pickup-filter statement only — the filter is Card pickup's, not a claim input).
- **Claim before anything else.** `pipeline_claim(cardId, cardTitle)` REGISTERS this session as the run for that card and MUST precede the `move_card` to **Executing** and the claim comment — no board move and no code edit happens on an unregistered card. The sequencing is doctrine the reconciler's logic and the registry row enforce, never an engine refusal. One card per session: a second registration answers `already_held` and is refused until this session retires the first. A card whose row names another LIVE session answers `ok:false reason:"already_registered"` naming the holder — informative, not a contention class: the row records the newest registration regardless, and the older generation is the one the firewall below stops. The claim comment records the session line, the resolved tiers and this run's repo, and every repo-mismatch skip is recorded in the run's RESULT — a card parked by a typo'd or missing `Repo:` label stays as visible as a drifted claim (cf-93).
- **Pick per registry and membership.** Call `pipeline_status` first — cheap, and it proves the plugin is alive in this session. Then run the existing pickup walk (Rework → Not Started → Low Priority, top first; the step-4 `Repo:` eligibility is already applied in the walk) and SKIP a candidate whose row names a live foreign holder or which already sits in **Executing**; never pick from **Timeout**. There is no contention class left to count attempts against, so the walk carries no attempt cap — its bound is the list itself. **Executing** membership alone is the whole ownership evidence; a worker never reads `.pipeline/**` to reach it (plugin-owned — Transport). A walk that finds nothing eligible reports "no eligible work" — write the no-op marker with reason `no-claimable-cards` (No-op marker — a failed write never delays the end), archive the session per its Archive exit step, and end the session cleanly.
- **Human stops (D20/D21) — the firewall, not the clock.** The stop signal is **RUN SUPERSEDED**, a registry verdict rather than a lease event: the row for the card you write against names a different current occupant, or your own row reads dead, so a write here would land in another run's work. **RUN SUPERSEDED** from any tool answer or hook: stop the step, then exactly ONE sanctioned question in this run — "may I continue anyway?"; the answer gates the resume. The question stays exactly one: a later user continuation prompt ANSWERS it — an answer, not a workaround — and a continuation that carries no answer is silence, which is the blocked/abandoned exit. Nothing extends a registration and there is no extension verb: a registration is only ever what the row says it is, and a silent run cannot be revived by messaging it. The resume is therefore a FRESH registration — `pipeline_claim(cardId, cardTitle)` for the same card, the session's own new claim being the only door (no self-reclaim of a retired row) — and the engine records the takeover on the row as evidence, never as permission. On yes: keep the card where it is (**Executing**, or **Timeout** — the run asks before any move out of **Timeout**; that move is the owner's call), append a comment naming the takeover and the superseded generation it replaces, and record the takeover in STATE.json `kickoff.claim`. On no or silence: the blocked/abandoned exit — never a silent resume, never a second question. No release-at-stop; a re-picked card stays a fresh registration under the normal Resume-vs-new-run rule.
- **Human stops are not deaths.** Nothing in the liveness machinery criminalizes a wait. A question pause is a FORM read, never an age-out: the pending `question` Form is what keeps a run standing (the Awaiting Answers subsection carries the breach clock and the jump-safety law — C10's home, cited, never restated), and the plan-approval pause is untouched by any of it. The 2 h age-out and its reaper died with the leases; the remaining cadence arithmetic is the reconciler's, measured through the jump-checked helper (Stamps and instants), and a withheld read keeps a run live rather than killing it.
- **Exit.** Card to **Review** + summary comment → `pipeline_release(outcome:"done")` — the Review hand-off IS the release point (D6); **Finished** is human-owned and never touches the registry. The release outcome vocabulary is done = the card reached Review, abandoned = the run gave up, handoff = DEPRECATED legacy token — a pre-ruling mid-project successor release; in-place re-grounding creates none (ruling A 2026-11-27) — the engine never branches on the token (a handoff release is a release, accepted and audited for pre-ruling callers; the legacy successor's own fresh registration is what re-points tracking). Takeover (the human-gated branch, after a **RUN SUPERSEDED** stop): continue anyway only once the one sanctioned question has been answered (a later user continuation prompt is an answer) — the resume registers fresh, it never reclaims a retired row. A blocked card: `add_comment` with the reason, then `pipeline_release(outcome:"abandoned")` — or leave the registration standing for a resume this session may still make: staleness no longer exists as a category, so nothing silently expires underneath a paused run, and the Reconcile matrix's row 4 is what triages a run that stops answering. Prefer abandon-release when the card should stay re-pickable for another run.
- **The wake contract (cited).** Every non-empty release wakes the tracked session through card-runner's WAKE_AGENTS leg; the roster holds ONE name — `agent-card-reconcile` — since the Q-B retirement collapsed the transition pair (the Reconcile section's wake contract is the home, and the Card lifecycle bullet is the release-side one). A wake that cannot be addressed costs only the wake; the next hourly tick self-heals.
- **Single-scheduler is owner-enforced (M7).** This is the trade the retirement took on, so it is stated where the owner reads it: with the refusal tracks gone, "one scheduled taker" is no longer something the engine enforces — it is an OWNER-enforced invariant. Never enable two scheduled surfaces (the `card-reconcile` loop task beside any legacy worker task) at once; the loop roster is exactly two files and only one of them is a walker. The registry check is cheap enough that an accidental second writer still trips loudly — `already_registered` for a card somebody holds, **RUN SUPERSEDED** for a run that lost its row — but the doctrine no longer refuses tracks, so the guarantee lives in the scheduler's single enabled row, and the scheduler stays human-owned (every loop task ships `enabled:false` until the owner approves its fingerprint — Ruling 2).
- **Board-side prerequisites — human-owned, never agent-executed (cf-76).** `Pipeline:` label creation guidance retires with the tracks: the labels stay human-created and carry no engine meaning, so nothing here asks the owner to mint one. **Timeout** and **Awaiting Answers** are provisioned by the `scripts/provision-board.py` engine (the C09/O3 law) and owner-applied at the Final Review stop; until the live board shows a list, its degrade row lands instead — `awaiting-answers.jsonl` for a breach, the dead-run alert legs for **Timeout** — a shipped interim, never a permanent design. Lists, checklists, labels and rules stay human-owned: this flow only READS the board (`get_card` + `get_board` are the sole board calls the registration surface adds) and mutates nothing — the agent-facing custom-field roster above stays `slug` and `Priority` alone.

### No-op marker (alert suppression)

A run ending with zero successful run registrations marks its OWN session
record so the finished push can stay quiet on scheduled ticks: top-level
`metadata.pipelineNoop =
{ at: <epoch-ms>, reason: "no-cards" | "no-claimable-cards" | "gate-skip" |
"gate-live" | "board-check-unavailable" | "delegated" }` — never nested under
`openchamber.*` (the app owns that namespace; the run only reads
`openchamber.kind` there). Exactly six marked exits cite this subsection and
run it: the Card pickup step-5 empty walk (reason `no-cards`), the
Parallel-pipeline-loops nothing-claimable stop (reason `no-claimable-cards`), the
three tick stops the hourly gate reaches — a `GATE: SKIP` verdict (reason
`gate-skip`), a `GATE: LIVE` verdict with a filtered-in card (reason
`gate-live`), and a board check that failed closed (reason
`board-check-unavailable`) — and the scheduled tick's proxy-forward end (reason
`delegated`: a tick that found a live reconciler forwarded its work and did
none of its own; the reader's predicate stays reason-agnostic, OQ10).
Writer predicate,
conjunctive:
ZERO successful run registrations (a `pipeline_claim` ok-answer; refusals are
not registrations; a held registration means work — never mark, the alert
stays) AND zero board writes.
Recipe — the whole-metadata mandate of the `pipeline-kickoff` in-work mark
applies verbatim (citation only: PATCH replaces `metadata` whole, so
read-merge-write or the siblings the reader and OpenChamber depend on die);
self-identify with the sessionID your `session_rename` returns — a no-op exit
renamed nothing yet, so rename to `no-op <yyyy-mm-ddThh:mm>`: the
current-session form answers the id and the title is the human breadcrumb
(OQ3). Then `opencode api get /api/session/<id>` → unwrap the `{"data": …}`
envelope → merge the marker into the CURRENT FULL metadata →
`opencode api patch /api/session/<id> -d '{"metadata": <merged>}'`, epoch
inline via `$(date +%s%3N)`. Any leg failing → end cleanly anyway: no marker
means the alert stands (fail-loud), never a retry loop, never a stall. RESULT
posture is unchanged — no-op ends still report `status: NEEDS_INFO` and stop
cleanly; the marker write or its failure rides in `commands_run`. The
scheduled tick's own proxy-forward end satisfies the writer predicate by
construction (it claims nothing and writes no board), and the delegating
session keeps its session id —
the rename leg is skipped, the marker and archive run against that id
directly (D15).

The gate SCRIPT stays marker-blind — it prints a verdict and touches no
session; the RUN that reads a SKIP / LIVE-with-filtered-in-cards /
board-check-failed verdict is what marks and archives before ending (OQ5,
reconciled). Suppression is the READER's conjunction (question-notify): the
record's OpenChamber launch kind must be the scheduled one, so a marked manual
run keeps alerting — there the marker is forensic evidence, not a mute button
(OQ4). Well-formedness is a non-empty string `reason`; `at` is the audit
stamp, never a gate (OQ2).

Archive exit — a no-op end does not idle in the session list: once the
marker write is attempted, all six no-op exits above continue with the same
session record — `opencode api patch /api/session/<id> -d '{"archived": true}'`
— OpenCode's native archive, the very route OpenChamber's own archive sends
(live-verified), on the sessionID the no-op rename already returned. The
PATCH is a NEW step AFTER the marker recipe, never a rewrite of it: the
marker write stays first, the archive a single-key PATCH on its own. A no-op
end NEVER asks "should I close out?" or any variant of it — it writes the
marker, archives, and stops. Any PATCH failure → end cleanly anyway and
record the failure in `commands_run` — the marker's own failure posture:
fail-loud, never a retry loop, never a stall. The archive is an exit-side
write, never a RESULT-status change — `status: NEEDS_INFO` stands. Marker
and archive are session-API writes on the run's own record, not board
writes — the tick-stop exits run them under their no-board-writes bans.

Honest limit — a run that dies before reaching an exit (a malformed model
turn, a missing MCP surface, a crash) cannot mark itself: with no turn left
to run the recipe, its alert and its idle row stand, accepted for this
ticket (the audit's `abnormal-end` / `mcp-surface-absent` rows). The mute
stays that narrow: the no-work mute reaches only the finished push of a
scheduled launch — a crash push is never suppressed, and card-runner's
dead-run alert stays as-is, gated only by `haNotify` (owner's answer 13). The
candidate close-out is engine-side — card-runner knows which runs never
registered, and `question-notify` already reads the session record
— and the mechanism it needs is proven, not assumed: the v2.1.4 plugin
context carries `ctx.session.update`, a typed session write whose input
accepts `metadata` and `archived` in one call, so a plugin may write and
archive session records from inside the server process; the read it would
pair with is the same `ctx.session.get` `question-notify` already uses live.
The engine-side marker is therefore shippable as a separate, small,
DECISIONS-ruled addition — it is not this wording's file, so until it lands
the limit stands.

## Context handoff (compaction)

The `card-runner` plugin carries ONE repo-wide compaction hook (the OQ3 ruling — every agent in this repo is covered, and the ruling's accepted blast radius is that every session's summary is re-shaped): on the event the summary is re-written as a compact POINTER and a keyed note lands at the next step. The board family's coord protocol below is the full form; every other agent gets the generic leg — the same pointer law over its context files with a plain successor-bootstrap note — cite that split, never restate its wording. The failure half is the load-bearing one: a FAILED compaction (`compaction.failed`, "Compaction summary reached the output token limit") is the **primary** signal, not a footnote — never re-prompt the wedged session; run the re-grounding at the next step instead (the card-runner record and the relaunch law below carry the upstream ids).

- **The coord protocol (the hook fires, the note answers at the next step)** — make the plan-folder state current FIRST (STATE.json), then re-ground IN-SESSION at the next step boundary: the in-session bootstrap below — the card stays in **Executing** and the registration stays with the run: no successor spawn, no handoff release, no end.
- **The in-session bootstrap** — the re-grounding runs the `/pipeline-resume` convention, NO new mechanism: read the plan folder in the read order, then load the MUST-load skills, then continue on the checked stages.
- **No per-turn manual compaction** — the auto threshold and the hook are the ONLY triggers; forcing compaction per turn would blow the token cache. The tail window is the `keep.tokens` convention (the ~15-step-class approximation, owner-tunable) — there is no step-count knob.
- **Subagent relaunch-FRESH doctrine** — the wedge DETECTOR is card-runner's listener: every `session.compaction.failed` RECORDs an audit row + logNote inside the plugin (record-only, no push — the owner ruling), and that record is the whole in-repo signal. A child whose `<subagent state="error">` report carries the compaction-failure shape (or whose RESULT reports context exhaustion) is relaunched FRESH with the full launch brief — chunk file + read order + skills — never a follow-up: a follow-up re-triggers the same failing compaction. The reason is the upstream failure class, not preference: #56784 (wedge: doomed summary retried forever), #57187 (dead-end at the context limit), #59110 (reasoning budget eats the summary). The relaunch decision is the coord's — the listener detects and records, it never decides.
- **The scheduled session's re-grounding** — the hook covers `agent-card-reconcile`, the name that took the walk when the Q-B retirement deleted the dispatcher: it re-grounds IN PLACE — the loop body, the marker lookup and the board reads are re-consumed at the step boundary; its card-spawn day job and proxy behavior stand (staying in-session keeps the plugin's wake tracking trivially valid).

## Card-driven kickoff — replaces pipeline-kickoff Q1–Q2 for board runs

For card-driven runs this section REPLACES the live `pipeline-kickoff` questions (type, models, slug) and feeds `pipeline-models` routing from the card instead of a live question. `pipeline-kickoff` and `pipeline-models` stay byte-identical and authoritative for `agent-coord`; the override lives here, not in their files (D1).

Checked checklist items and set custom fields ARE the user's answers: consume them, do not re-ask what the card answers; only genuine gaps join the batched round.

- **type** — the checked Type item; none checked → the question joins the
  batched round.
- **models** — the sole routing input is the checked Model(s) items (D12).
  Default first: if NO item is checked (a card created outside the
  multi-action rule's reach), route from the standard default selection —
  `gpu-ai/qwen3.8-flash-next-radiance`, per the `pipeline-models`
  blank-Model(s) rule — WITHOUT mutating the card. Then: exactly one checked →
  that model for every tier; several checked →
  the largest drives planning (plan / research / final review), the smallest
  drives code (test / dev / chunk review). The combos are routes, not
  options: `Qwen Flash` + `Local` checked together → assume it's Qwen Flash
  Next, `gpu-ai/qwen3.8-flash-next-radiance` (the served quality lane, the
  default since the owner ruling 2026-11-22, D16; other quants only on
  explicit request, per `pipeline-models`); `Qwen Dense` + `Local` →
  `gpu-ai/qwen3.8-27b-radiance` unless another quant is explicitly requested
  (owner ruling 2026-11-22, D20); only **Local** checked →
  `gpu-ai/qwen3.8-flash-next-radiance` for every role. Transition alias (temporary): a
  live card whose Model(s) checklist still names the dense item `Qwen 27b`
  is consumed as `Qwen Dense`, while a card carrying `Qwen Flash` keeps its
  meaning; the alias exists only until the owner renames the live checklist
  (the Board-side cutover step above — USER-owned), retires with that
  rename, and never touches a provider-catalog model id. The size order and the local
  mapping authority stay in `pipeline-models` — reference it, never
  duplicate its table. Record the resolved tiers in STATE.json
  `kickoff.models` and in the claim comment — never as a custom field. Dated
  cross-check (2026-11-28 cf-160): the `gpu-ai/...` strings above are PROVIDER
  ids, not cluster claims — the endpoint is served by the gpu cluster's
  llama-swap since the fleet moved with the GPU VM; no route id, default
  selection or Model(s) label moves with the cluster (literals are
  owner-gated, cf-143 D27).
- **priority** — the `Priority` custom field's value (string→int
   coercion; `null`/absent = the default class) joins the card-provided
   answers; the resolved CLASS is recorded in STATE.json
   `kickoff.priority {raw, class}` and in the claim comment alongside
   `kickoff.models` — the class table's single authority is
   `pipeline-models`, referenced, never duplicated. The field is
   agent-WRITABLE (owner ruling OQ7 → D20): agents MAY set `Priority`
   on the card this run claims and on cards this run creates (Follow-up
   and friction Inbox cards), as a numeric write — idempotent, and a
   card already carrying an explicit value is never overwritten. The
   lift is a permission, not a mandate and not a sweep authorization:
   every other card and all bulk board-data mutation still need
   explicit owner direction, and the ~90-card value leg comes from the
   owner-run `--apply` backfill (D19) by the owner's separate ruling;
   the human-owned posture for checklists, rule extras, labels and
   lists is unchanged. Unset is already the default class, so a stamped
   `5` is visibility, not an urgency change; the conditional stamp of
   that default is Post-plan card write-back's.
- **human-in-the-loop** — the checked Human in the Loop items are THIS
  run's stop stages: each checked item stops the run AFTER that step
  completes (even if a later stage is skipped) and waits for human input
  before continuing. A card still carrying the legacy HITL items follows
  the transition mapping (Plan → Planning, PR → Deployment,
  Research → Pre Research). Nothing checked = route from the default
  (`Final Review`) WITHOUT mutating the card — and the plan-approval
  pause still happens whatever the checks: it is a pipeline gate, not a
  card bit (the Stage map's `Planning` row).
- **lifecycle** — the checked Lifecycle items are THIS run's stage list;
  what each stage runs is the Stage map's table alone (cite it, never
  restate). Nothing checked = the standard default loop (the Stage map's
  Blank defaults section). A card still carrying the legacy Research
  checklist follows the transition rule instead — its items time research
  only, they never gate stages. The two leading stages gate like every
  other name on the checklist: a curated set that omits `Worktree Creation`
  opts the run into the Stage map row's consequence — uncommitted-in-place
  work with zero commits (D28), no mint and no branch requirement, the leg
  mechanics being `pipeline-kickoff`'s — and a set that omits `Session
  Rename` opts into that row's null-session record (D15). The blank default
  checks both names, so the ordinary run mints and renames exactly as the
  legs describe.
- **slug** — the `slug` custom field if already set (parsed per Resume vs
  new run: the bracketed text of the stack's last non-empty line);
  otherwise derive
  `cf-<cardNumber>-<type>-<desc>` from the card's own content (`cardNumber`
  comes from `get_card`, the type from the checked Type item, the desc from
  the card title). A slug derived from card content is auto-accepted — it
  never joins the batched round for confirmation; only a slug that cannot be
  derived from card content (an unchecked Type leaves it incomplete) goes to
  the round. EVERY surface is named from the full slug (D10): feature folder
  `2026-10-<cf-slug>`, worktree `<cf-slug>`, branch `<cf-slug>`, and
  `session_rename` to `<cf-slug>`. The branch named there is minted by
  kickoff's `kickoff-mint-branch.sh` step — citation only; the mechanics
  live in `pipeline-kickoff`, never here. A rename-skipped run writes its
  stack line as the bare slug — the Resume rule above already parses a
  bare value, so resume keeps working with no sessionID captured.
- **In-work mark** — after the `session_rename` returns the sessionID, mark
  the session in-work per `pipeline-kickoff` (citation only — the contract,
  its values and its commands live there, never here). The mark is keyed on
  the captured id: a rename-skipped run has no sessionID, writes no mark,
  and records `kickoff.coord_session: null` + reason
  `session-rename-skipped`.
- **No run tag** — run tags are retired for every flavor (cf-90): the
  card-driven and the live-kickoff families mint the run's surfaces from the
  bare slug alike, and the mint mechanics live in `pipeline-kickoff` —
  citation only, never restated here. STATE.json `kickoff` carries `card`
  (the id) + `slug` + `session_origin` (the claim-once slot record — Config
  constants) + (board runs) `priority: {raw, class}` (the `Priority` value and its resolved class — the Card-driven kickoff priority bullet) and omits/nulls `run_tag`.
  A gated run records its skipped legs as facts, not plausible lies:
  `kickoff.worktree: null` + reason `worktree-creation-skipped`,
  `kickoff.branch` = the observed landing branch (a fact, never a
  requirement), `kickoff.branch_source`, `kickoff.commits: "none"`, and
  `kickoff.coord_session: null` + reason `session-rename-skipped` when the
  rename leg was skipped; such a run's claim comment carries the `unnamed`
  token in its session slot in place of the session link, and its own
  `slug`-stack line is the bare slug (the rules above parse both shapes on
  read — records, never rewrites of stored values).
- **claim record** — the run's registration lands in STATE.json
  `kickoff.claim` (schema note: the KEY name is schema-stable — this ticket's
  own STATE.json stays readable by the resume rule — only the VALUE moved
  with the lease retirement). The shape is `{set_id, pipelines, note}`:
  `set_id` holds the `setId` of THIS run's registration row as the
  `pipeline_claim` answer returned it (the C14 registry, not the dead locks
  dir), `pipelines` is `null` or omitted — the `Pipeline:<name>` track set
  died with the leases and nothing derives a claim set anymore (Parallel
  pipeline loops, cited, never restated) — and `note` carries the race or
  takeover context the Human-stops leg records there. Older STATE files
  written under the lease shape stay on disk as frozen history; a resumed
  run reads `kickoff` for the slug and tiers, never for the retired set
  fields, so both shapes are harmless.

## Board context block (consumer side)

A launch prompt may carry a pre-collected Board context block — the board's structural ids plus a per-list snapshot of its cards, resolved on the live board before the run started. Its producer is the `/wekan-board-context` collector command (the card-runner prompt hook ships the same block on the first prompt of a board-coord session); the format's single normative home is the `wekan-mcp` skill's schema section — cite it, never restate it here. Consumer rule, for the whole run:

- Block present → use its ids for the whole run without re-running the resolution calls, and read the per-list `cards:` group as the pickup walk's starting map: `card_number`/`card_id`/`labels` per card, exactly as the schema fences them.
- The cards are a collection-time snapshot: drift between the stamp and the live board (a card moved, a list renamed) is absorbed by the walk's `get_card` confirmation and the claim-before-move, and a block whose cards contradict the board re-resolves like any id-shaped error below.
- At claim the coordinator records the block as STATE.json `kickoff.board_context` (alongside `card`, `slug`, `session_origin`).
- Block absent → normal, not a gap: resolve ids top-down exactly as before.
- Any id-shaped call error (404, not-found, or an empty projection where the block's ids promised data) → re-resolve the block against the live board before retrying, and note the drift in RESULT. The board structure is human-owned and drifts, so the block is a starting context, never a freeze — the schema's own re-resolve footer binds here too.

**Preload consumer at claim.** The call site is the coordinator at claim — once `pipeline_claim` succeeds for this run's card it calls `preload_board` exactly ONCE with the scoped claim-time default `swimlane_titles: ["In Process"]` (the unfiltered read this default retires paid ~117 KB of checklist trees for data the run cannot use — owner ruling 2026-11-21), and spends nothing else on board reads the payload already answers. The same single read additionally passes `with_checklists: false` when the claim-time `tools/list` probe the degrade law at this paragraph's foot already requires shows the deployed tool advertising `with_checklists` — on a build predating the arg the ask stays exactly today's and the trees ride along as harmless, unconsumed furniture (D16: one scoped call, zero extra round-trips, no new pre-bump failure mode). **In Process** is the whole claim-time read universe — the walk lists and every membership title the gate reads (**Test**/**Finished** satisfaction, **Review** the release hand) — and **Backlog**/**Planning**/**Farm** are never needed by a claim-time read: the walk never visits them, and the **Inbox** id re-resolves through `list_lists` at write time (Follow-up cards). The scope is a payload bound, not a freeze — a needed fact genuinely absent from the scoped answer falls to the per-list and title fallbacks the flow already ships — and the filter never clips the payload's board-level maps: `label_names`/`field_names` are built from the export root, board-level not swimlane-scoped, and `dependencies` is computed pre-filter, board-wide (tool facts, at the `wekan-mcp` schema home). It is never the hook's leg: the prompt hook's sixth (preload) leg ships the same whole-board export at launch as the block's per-list `cards:` snapshot — lean-asked by the plugin with one build-tolerant `board_id`-only fallback, the block's bytes shape-stable across the arg's bump because its fence never carried checklist state — while this claim-time call stays the run's own exactly-once scoped read — the two are separate surfaces, each spent once, and the claim-time payload is what the rest of the walk keys off. When the launch carried a Board context block, its per-list `cards:` group is already the walk's map and slug-check source (the consumer bullets above), and the claim-time `preload_board` stays ONE scoped read — the gate's edge universe plus the board-level `label_names`/`field_names` maps — never a second whole-board snapshot. The one map serves the rest of the pickup walk — the dependency-gate evaluations, the Provider/`Pipeline:` label derivations for later candidates (each card's `label_ids` against the payload's `label_names` map, no per-candidate `get_card`+`get_board` pair), and the resume-vs-new-run slug check (the preload carries the parsed `slug`). Every swimlane and list entry carries its `title` beside its `id`, so the Test/Finished/Timeout membership tests read the payload instead of a `list_lists` round-trip — Timeout contingency: should the reaper's list land outside **In Process** when created, its membership test reads the scoped payload's titles if present, else the `list_lists` fallback the gate runs. A title matching nothing answers an empty grouping, never an error — an empty grouping from a FILTERED read is a title miss to re-check against the board, never a read on an empty board (load-bearing now: a swimlane renamed away from the literal answers `swimlanes: []` to the scoped default), while an empty grouping from the unfiltered read means the board really carries no cards: a broken export RAISES, so an answered payload is never an outage wearing an empty shape. The un-leaned answer's per-card `checklists` (a build predating the arg, or an ask not passing it) are payload furniture, not a claim-time consumption source: kickoff checklist consumption and the legacy-vs-Lifecycle detection happen exactly once, for the CLAIMED card, off its claim-time `get_card_details` block below (cited, not restated — every checklist with items and tick state, schema home `wekan-mcp`, strictly richer than the payload's kickoff-filtered field), because a CANDIDATE's checklist state is irrelevant pre-claim: the walk filters on labels, repo, and registration/membership availability (the lock-set pre-filter retired with the leases — Parallel pipeline loops), never on checklists — no per-candidate `list_checklists`/`get_checklist` fan-out. On an advertising build the lean ask (`with_checklists: false`) answers with no `checklists` key at all — omitted, never emptied — and an absent key is not a negative answer about checklist state; consumption law is unchanged by the bound (the arg contract's home is the `wekan-mcp` skill, cited). The per-card `get_card` confirmation step stays for the CLAIMED card only — its description and custom fields are single-card reads the preload deliberately does not carry, and `Priority` stays a `get_card`-only value source (the Board facts rule). From the preload the run records a LEAN stamp — `{preload: {at, tool, cards, degraded}}` — inside that same STATE.json `kickoff` record the block above is written to; the full card map is NOT persisted to STATE.json. The lean ask changes no record: it is a payload bound like the swimlane scope, not a new STATE fact — the stamp shape stays byte-pinned, no lean/args key joins it, and `degraded` already carries tool-side anomalies (D16). Degrade law (the cf-96 family rule): probe `tools/list` first; while the deployed build predates the C10 pin bump, `preload_board` is ABSENT there — the run then keeps today's per-list `list_cards_in_list` reads, SKIPS the dependency gate, and notes the skip in RESULT; never a hard failure, never a stall. A PRESENT-but-failed call degrades exactly like absence: a `preload_board` call that FAILS — export disabled site-wide, an admin-only-custom-fields 403, an outage, a truncated stream — gets the same per-list reads, the same skipped gate, the same RESULT note, and at most ONE retry (the read is idempotent); never a hard failure, never a stall. `tools/list` PRESENCE is not call-successfulness.

**Card dump (CARD.yaml).** The claim-answer card details block is GONE (RETIRED, cf-140 C04): the tool hook that watched the claim and appended the block (with its own 12 s latency budget) was retired with the plugin that carried it — the claim answer is the lock-identity channel, and card dumps belong out of tool answers (RV §4.1). The `get_card_details` TOOL and its payload contract stay LIVE, and the consumer is the coordinator's own once call: after `pipeline_claim` succeeds, the coord calls `get_card_details` itself ONCE for the claimed card — the C04 interim shape, now the dump's source. The writer step is the Card lifecycle's: once the plan folder exists (agent-plan mints it), the coord writes the claimed card as `CARD.yaml` into that folder, and for a grouped run one dump per card of the group — the claimed card is `CARD.yaml`, each sibling `CARD-AD-<cardNumber>.yaml` in the same folder (the Grouped-sibling flow section, cited, never restated). The format's single normative home — the full 16-field enumeration, the header comment block with its mandatory staleness stamp, and the ONE home rule covering every folder shape (run-slug folder, Worktree-unchecked landed checkout, sibling dumps, Rework re-pick) — is the `wekan-mcp` skill's Card details block section: cited, never restated here. The refresh half is the Reconcile doctrine's (forward reference, the C07/C12 machinery): the reconciler refreshes the dump IN PLACE when it detects a human card change, resolving the folder through the run's session `location.directory` + the slug convention — never a plans-tree-wide scan.

What the read replaces for the CLAIMED card: the `get_card` + `list_checklists`/`get_checklist` fan-out and the separate dependency read. It carries the description, the labels named, the custom-field values raw, EVERY checklist the card carries with its items in stored order and tick state — all of them, not the kickoff vocabulary, which is what makes a follow-up card's inherited Lifecycle answers readable without touching the parent — the card's own dependency lines, and the `slug` field both ways: `slug_stack` (oldest first) and `current_slug` (newest), so the resume-vs-new-run check reads the stack off the block instead of a further round-trip.

Consumer rule and degrade law (the same cf-96 family rule as the preload above): after the claim, the coord's single `get_card_details` call is made only after probing `tools/list` — the deployed build may predate the tool — and its answer is read, never re-derived; NO answer is normal, and the run then degrades to today's reads: `get_card` plus the `list_checklists`/`get_checklist` fan-out and the dependency read, at most ONE retry, the degrade noted in RESULT. Never a hard failure, never a stall, never a card move. The read is working context, not state: nothing of it is persisted to STATE.json beyond the lean `{card_details: {at, tool, degraded}}` stamp in the same `kickoff` record the preload stamp sits in.

## Research-only cards — iterative loop

Trigger: the card's labels include the **Research** board label — read board labels via `get_board` and the card's label ids via `get_card`, matched case-insensitively. The label is the ONLY trigger (D14); the Lifecycle checklist never fires this flow — no Lifecycle item marks a card research-only, and the research-round names reach a run only through the legacy-Research transition timing (a legacy-Research card behaves the same: its checklist only times research).

Research-only cards never go to `agent-plan`/`agent-test`/`agent-dev-local`/`agent-dev-pr`/`agent-review`. The run:

1. Claim per the Card lifecycle (`move_card` to **Executing** + claim
   comment), then resolve the feature folder exactly as in Card-driven
   kickoff: `cf-<cardNumber>-<type>-<desc>`. No `feat` default for an unset
   Type — it joins the round-2 questions.
2. `agent-research` ROUND 1 — launch with the card request, the research
   timing its checklist supplies (a legacy-Research card's rounds mapped
   per the transition rule), and the absolute feature-folder path; the
   summary lands in `RESEARCH.md` there.
3. ONE batched `question` round for the user: refine/direct further
   research — carry every open question from RESEARCH.md.
4. Further research on the answers — continue the SAME `agent-research`
   session via its sessionID so the round-1 context carries.
5. Terminate: the default is at most one follow-up round, then wrap.
   Residual unknowns ride along in the final comment for the human's
   Finished-vs-Rework call — do not spin a second round.
6. Write-back exactly as in Post-plan card write-back (D19): the `slug`
   stack read-modify-write of its step 2 — this run's combined
   `[<slug>](<session link>)` line appended per that rule, never a blind
   overwrite — then
   `delete_checklist_item` for every unchecked item of the five checklists.
7. `add_comment` on the card: the research session link — this run's
   `Session origin:` URL, or the RAW session id on UNRESOLVED with the
   fallback recorded in RESULT — plus the merged TLDR
   from RESEARCH.md → `move_card` to **Review** — the agent's
   final destination for research-only runs too; **Finished** stays
   human-owned.

## Card lifecycle

**Review** is the agent's final destination; **Finished** is human-owned.

- **Pickup** → `move_card` to **Executing** + `add_comment` claiming the card: the session line — this run's `Session origin:` link, or the RAW session id when it says UNRESOLVED (fallback recorded in RESULT) — the resolved model tiers (from the Model(s) checklist), the consumed checklist answers, the resolved slug, and the plan folder path.
- **Card dump (kickoff, after the folder mint)** — once the plan folder exists (agent-plan mints it), the coordinator writes the claimed card as `CARD.yaml` into that folder from the one claim-time `get_card_details` call — grouped siblings as `CARD-AD-<cardNumber>.yaml`, one dump per card of the group; the format's home is the `wekan-mcp` skill's Card details block section (cited, never restated), and the refresh-on-change is the Reconcile doctrine's (forward reference).
- **Registration before the move** — every entry path (a tick, a manual `/pipeline-boards` with a card id, or one without) calls `pipeline_claim` for the card BEFORE that `move_card` to **Executing** and the claim comment (Parallel pipeline loops). A manually-addressed card whose row names a live foreign holder is reported and left — never forced.
- **Plan approved** (after the question round) → `add_comment` that the plan is approved (plan path, worktree/branch), then the Post-plan card write-back below.
- **Each chunk done** → `add_comment` with the chunk status (chunk id, dev/review verdict, commit).
- **All chunks done + final whole-plan review passed** → `move_card` to **Review** + summary comment: branch, commit range, validation results, plan path, and the forge line — `PR: <url> (<state>)` when the run's forge record has one (the plugin's C13 card↔PR lookup; the one human-readable board surface — forge truth stays on the record, never mirrored onto the board beyond this line) — once the comment lands, `pipeline_release(outcome:"done")` retires the registration (D6 — **Review** is the release point, **Finished** never touches the registry).
- **The release wakes the reconciler (wake_agents — the reconciler alone)** — every successful release with a non-empty set posts the released card, the outcome and the next-pickable-card instruction to the tracked session through card-runner — outcome-blind: done, abandoned, and a legacy `handoff` release fire it alike (the token is deprecated under ruling A; the Reconcile section's wake contract is the deprecation's home): the coord-side "trigger the shared session when the registration retires" IS this same mechanism plus this doctrine — no second actor — and the coord never pings it itself, it is ending. A wake that cannot be addressed costs only the wake; the next hourly tick self-heals.
- **Never** `move_card` to **Finished** — a human moves Review → **Finished** (accept) or → **Rework** (send back).
- Card picked from **Rework**: read its full comment history (`list_comments`) first; the comments are the rework context.
- **Resume vs new run**: apply the D11 rule from Card pickup; a resumed run re-claims without re-minting the slug or re-running kickoff.

## Grouped-sibling flow

A card sometimes stands for a group of small companion asks its owner wants run together — cf-96's own card is the pattern's first instance. The flow triggers ONLY on the claimed card's **inbound** `related-to` edges: a card that drew a line to the card this run holds is waiting on it, and running the waiters together is the point of the group (from the claim-time preload's `dependencies` list, or `list_board_dependencies` on demand, the companion cards are named). The claimed card's **outbound** `related-to` edges are its own prerequisites — the pickup gate reads those (Dependency gate above), they are never a grouping trigger. A mutual or cycle-linked pair never groups either — the gate's tie-break reports it, no grouping. `fixes`/`is-fixed-by` edges and `parent_id` lineage are NEVER grouping triggers — follow-up lineage lives in the Follow-up cards section (cited, never restated here). The edges key on card `_id`, never `card_number`.

- **Plan** — the run pulls every sibling's ask into its OWN plan (the plan names each sibling's card `_id` beside the chunk carrying its ask); one plan, one run, one review covers the group.
- **Moves — coord-owned** — at start, right after the run's own claim, the coordinator moves each sibling to **Executing**; at end, once the sibling's ask landed and the final whole-plan review passed, it moves each sibling to **Review** with one summary comment each (which chunk shipped the ask, the commit range). Siblings are moved exactly like the claimed card — by the coord, never by a subagent.
- **Ride the claim** — siblings run under the run's OWN `pipeline_claim`; they are never claimed separately (one session, one card). The pickup walk skips **Executing**, so a grouped sibling can never be double-picked by another run.
- **Dumps** — the run's Card dump covers the group (the Card dump subsection's home rule, cited, never restated): the claimed card is `CARD.yaml`, each sibling `CARD-AD-<cardNumber>.yaml` in the same folder — the subagents see exactly what's on every card of the group.
- **Never disturb the settled** — grouping only pulls cards the pickup walk could itself have taken: candidates in **Test** or **Finished** (human acceptance phase) and cards already in **Executing** when the trigger is read are never grouped or moved — there, membership alone means the card is owned by a run (Card pickup above, cited, never restated).
- **Degrade** — until edges exist on the deployed board surface, a run may group from a plan-enumerated id list instead (the same card `_id`s enumerated in its plan's run-protocol section); this ticket's own first instance ran exactly that way, and the degrade follows the family `tools/list` probe law.

## Post-plan card write-back

Right after plan approval (research-only cards do the same immediately before their Ready-for-Review move, D19):

1. `list_custom_fields` on the AI-Dev board → the ids of the `slug` and
   the `Priority` fields, each resolved by name (the roster law).
2. `set_card_custom_field` (upsert): the server stores the value VERBATIM —
   no server-side append exists — so the stack growth is this skill's
   read-modify-write. Read the field's current value (the `get_card` this
   run already did at claim carries it), then write the `slug` field's
   append-only STACK of combined `[<slug>](<session link>)` lines — newest
   LAST, one line per run, the final `cf-<cardNumber>-<type>-<desc>` as the
   link text:
   - current value empty/unset → write this run's line
     `[<slug>](<session link>)`;
   - the last line's bracketed text is the same slug as this run's →
     rewrite that line in place (idempotent refresh of the link half — never
     append a duplicate line);
   - a different slug is present → append: write
     `<existing value>\n[<slug>](<session link>)` — never drop or reorder an
     existing line, the stack only gains a final line.
   The `<session link>` half is exactly as the Config constants define it:
   `$(SESSION_URL_BASE)/?session=<sessionID>` when this run's `Session
   origin:` resolved, or the RAW session id when it said UNRESOLVED
   (fallback recorded in RESULT) — never a raw id when an origin resolves,
   never a remembered host. Existing cards' split or duplicated legacy
   values are frozen history — tolerated on read, never rewritten; the
   retired `session` field stays never read, never written. This first
   write-back performs the Config constants consistency check.
3. Priority stamp — conditional and single-card (D20): when the claimed
   card's `Priority` reads unset/`null` (the value read at claim), the
   run MAY stamp `Priority` with `set_card_custom_field` — the NUMBER
   takes the int `5`, never the string form — and records it in
   STATE.json `kickoff.priority` as `{raw: 5, class: "default"}` with
   the stamping recorded. A card already carrying an explicit value is
   left alone: unset is already the default class (the
   `pipeline-models` table), so a stamp of the default is visibility,
   not an urgency change. This run never stamps a card it did not claim
   and never loops over a board or a list — bulk values come from the
   owner-run `--apply` backfill (D19), by the owner's separate ruling.
4. `delete_checklist_item` for EVERY unchecked item of the Services / Type /
   Model(s) / Lifecycle / Human in the Loop checklists (checklist ids from
   `list_checklists`, item ids from `get_checklist`). The surviving checked
   items are the on-card decision record — the checked Model(s) options ARE
   the routing record (D12), the surviving Lifecycle items the stage record
   this run executes, the surviving Human in the Loop items the stop-point
   record.

## Follow-up cards

Cards often defer work — "we'll need a follow-up card for the mechanics of X". When the initial ask includes follow-up cards, the coordinator creates them itself, under this protocol:

- **Timing** — after the post-research stage and before the `Test Writing` session (the Stage map's `Test Writing` row): every deferred card is on the board before this run's implementation work starts, and whoever picks it up later reads a complete parent record.
- **Destination** — EVERY follow-up/ledger card lands in the **Inbox** list of the **Backlog** swimlane — never Review, never Low Priority. Inbox postdates every prefetched board block: re-resolve its id via `list_lists` at use time (the block is a snapshot, never a freeze). The destination keeps the old non-intake guarantee by location: Inbox lives in the Backlog swimlane, which the pickup walk never visits, so follow-up cards queue for the owner instead of entering auto-pickup. A card created into Inbox lands at its **head** — newest first, the `wekan-mcp` skill's `create_card` `position` default, cited not restated — on a build carrying it, so the owner reads the freshest follow-up at the top of the list, and the location law above is what keeps that list out of auto-pickup either way.
- **Parent-label inheritance** — a follow-up card carries EVERY label of its parent EXCEPT `Research`: the research-only flow shape must not leak onto work cards; every other label (`Pipeline:`, `Provider:`, `Bucket:`) carries over.
- **Mechanics** — one sequence: `create_card` → labels → the `fixes` lineage edge → the checklist answers → the optional `Priority` stamp (the Card-driven kickoff's priority-stamp step — cited, never restated here); each leg carries its own probe and degrade, so one unavailable tool never blocks the card's creation. `create_card` with the title, a description quoting the parent card and the deferred ask, the parent's swimlane, and `parent_id` set to the parent card's `_id`; lineage is the ruled pair — `parent_id` **and** a `fixes` edge drawn from the child to the parent at creation, its leg below. Labels: when the deployed build carries `set_card_labels` (probe `tools/list` once, same law as the preload consumer), apply the parent's minus-`Research` label set with one `set_card_labels(board_id, [new card id], add_label_ids=…)` call right after creating the card — this retires AD-74's ledger round-trip. Until that pin bump ships (the C10 deploy chain), keep the pre-deploy degrade: list the same labels as a "labels to apply" line in the card body and cite the existing label-tool ledger card so the owner applies them by hand. Either way, the minus-`Research` rule above IS the label set — what the call applies and what the line asks for are the same list. The edge leg: `add_card_dependency` **called on the child card** (the new card), target the parent's `_id`, type `fixes` — the stored source is then the follow-up, exactly what C06's direction law calls the dependent (the tool's own contract is the `wekan-mcp` skill's — cited, never restated here). `fixes` is **not** a gating type and **not** a grouping trigger — the pickup gate reads `related-to` alone (the Dependency gate above) — so a follow-up never blocks or pulls its parent and no new gate hides in the pair. `parent_id` is not displaced: it stays the representation the claim-time block reads for inherited checklist answers, and the edge is additive context for humans and the dependency lists; this supersedes cf-96's OQ1 batched-round single-representation ruling (owner OQ13, 2026-11-11 → D25). The add is an UPSERT (same contract cite), so re-running the protocol refreshes the edge instead of duplicating it. Its degrade rides the same law as the labels leg: probe `tools/list` once; `add_card_dependency` absent, or the call failed after its one retry ⇒ the card still lands with its `parent_id`, the body carries a `depends: <parent _id> fixes` line for the owner, and RESULT notes the degrade — never a stall, never a half-created card. Checklist answers ride `default_checked` on `create_card` when the deployed build accepts it (probe once); when it rejects the argument, fall back to `toggle_checklist_item` after creation. NEVER `add_checklist` — the board's createCard rule already adds the five standard checklists (duplicates proven on cards #64–67, 2026-10-28).

Creating these cards is not a run: the creating session claims nothing, moves nothing, and sets no fields beyond the cards it creates — every later move out of Inbox is the owner's alone.

## Friction follow-up (board override)

On `agent-board-coord` family runs, `pipeline-role-coord` step 11 keeps its shape — the two questions (the items, then the mode) and the five modes (`Inbox card` / `new session` / `current session` / `plan only` / `none`: check nothing → stop) — but the family's preference flips: an open item normally lands on the board rather than in a new planning session. The two-question budget and the `current session` bound are the role contract's — step 11 is their authority, cited here and never restated — and every mode is asked, never inferred.

- **Inbox card** — the recommended mode on this family. Create one card per checked item with `create_card` into the **Inbox** list of the **Backlog** swimlane — the id re-resolved via `list_lists` exactly as in Follow-up cards above (title stating the fix, description quoting the full `FRICTION.md` line plus its ticket/chunk context). Inbox is the destination by design: these cards are records awaiting the owner's call, NOT auto-pickup intake — the pickup walk never visits the Backlog swimlane where Inbox lives, so a card can only re-enter the pipeline when the owner moves it to Rework (and if the closing session already shipped the fix, the card simply documents it for acceptance). Lineage follows the Follow-up cards pair above: `parent_id` and the child→parent `fixes` edge land on a friction card only when the item names a parent card's `_id` — a genuinely parentless Inbox card carries neither.
- **new session** — a fresh `agent-plan` session plans the fix as its own ticket, exactly as on a plain run; on this family it is the owner's explicit answer, never the default.
- **current session** — worked inside this run, and only inside the bound `pipeline-role-coord` step 11 states for that mode (cite; this section does not restate it).
- **plan only** — `agent-plan` writes the item's plan file and no chunk work follows; the actor and the complete-folder shape are `pipeline-role-coord` step 11's (cite; not restated here).
- **none** — check nothing → stop; the item stays `open` in `FRICTION.md` for the owner.

The board's createCard rule adds the five standard checklists automatically — do NOT `add_checklist` (it duplicates them; proven on cards #64–67, 2026-10-28); the rule's checkItem extras stay dormant, so check the answers the friction context already knows via `toggle_checklist_item` (typically Services `agent context`, Type `chore`, Model(s) `Qwen Dense`). This is not a run: the closing session claims nothing, moves nothing off Inbox, and sets no fields beyond the card's own — every subsequent card move is the owner's alone.

## Batched question protocol

Until the plan is finalized, no one in this flow calls the `question` tool on the user:

**Two sanctioned exceptions**: (a) the Provider filtering kickoff-round question — a run that takes an unlabeled card asks which provider applies at claim, before any planning work starts (Provider filtering subsection); the batched round below is unaffected by it. (b) Intake paths' FOURTH — the PROPOSE round: a board run entered with no brief, no card id and no boards command makes that path's single bounded question call at intake (Intake paths, cited — the candidate cap, the one-call shape and the never-silent law live there, never restated here). This carve is what makes path FOURTH composable with the sentence above — without it the lead's law would forbid its own remedy; every other pre-plan ask stays banned, and the batched round below is unaffected by either exception.

**Sanctioned stop (the reconciler's Form cancel).** A board-coord whose `question` call returns cancelled with the message "card-runner: question unanswered >15 min; recorded on the card and moved to Awaiting Answers; make plan-folder state current and stop cleanly; a user answer lands as a card change and wakes this session." treats it as the sanctioned stop: make the plan-folder state current (STATE.json) and stop cleanly — NO second question, NO self-resume. The answer arrives through the Form response and the Reconcile section's Awaiting Answers resume procedure carries the card back (cited, never restated); the quoted sentence's card-change clause is the frozen stop-text wording, and the comment it names is the record of the ask, not the channel the answer returns on.

- `agent-board-coord` AND every agent it launches for research/planning work MUST NOT ask the user questions.
- Every question is recorded in the plan file's **Open questions** section — the question, the best-guess answer taken, and its impact — and work continues on the best guess.
- When the plan is about to be written/finalized, `agent-plan` returns the accumulated questions: RESULT `open_questions` plus the plan's Open questions section.
- `agent-board-coord` then asks the user the ENTIRE built-up list in ONE `question` call — multiple questions, each with the recommended (best-guess) answer first — and re-launches the plan session with the answers to rework the plan before final approval.

This REPLACES per-question escalation during the planning phase: questions accumulate, they do not block. (`question` stays allowed in every agent's permissions — the protocol decides when the one batched round happens, it does not revoke the tool.)

The card answers in advance: the planner MUST NOT record a question whose answer the five checklists or the `slug` custom field already gives. The batched round carries only genuine gaps (an unchecked Type item, a slug that cannot be derived from card content), each with its best-guess recommendation first. Research-only cards run the same accumulation rule inside their own single follow-up round (Research-only cards, step 3).

## Launch prompt to agent-plan

When launching `agent-plan`, agent-board-coord MUST include this extra prompt text (in addition to the standard launch prompt):

> Card context: <card title, card description, and card comments> — the card description is the request; the feature folder is <path>.
> Checklist answers — already provided by the user, do not re-ask: for each of Services / Type / Model(s) / Lifecycle / Human in the Loop the CHECKED items, plus the card's `slug` custom-field value (the combined `[<slug>](<session link>)` link), its `Priority` custom-field value, and its `cardNumber`.
> No-questions rule: until this plan is finalized you must NOT call the `question` tool. Record every question you would ask — question, the best-guess answer you take, and its impact — in the plan's Open questions section, and continue the work on the best guess.
> Question return: when the plan is about to be written/finalized, return ALL accumulated questions — in RESULT `open_questions` and in the plan's Open questions section. They go to the user in one batched question round, and the plan session is re-launched with the answers before final approval.
