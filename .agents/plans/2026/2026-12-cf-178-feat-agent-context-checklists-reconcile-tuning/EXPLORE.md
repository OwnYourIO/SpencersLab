# EXPLORE.md — cf-178-feat-agent-context-checklists-reconcile-tuning

Written by `agent-explore` (2nd relaunch, 2026-12-06) from read-only repo probes + STATE/CARD of this ticket.
Grounding only — no design. Every finding tags **SOURCE** (editable: `.rulesync/**`, `skills/**`, `scripts/**`, `containers/**`, `.agents/loops/**`, `tests/**`, `.opencode/opencode.jsonc` hand-managed) or **GENERATED** (never hand-edit; edit the named source + `rulesync generate`: `AGENTS.md`, `.opencode/agents/`, `.opencode/commands/`, `.opencode/skills/`). Line anchors are at the current worktree tip; the `comment-slop`-era line numbers in older ticket records drift.

Key convention facts:
- `.rulesync/skills/**` is rulesync-managed (mirror at `.opencode/skills/**`). The root `skills/` skills (`wekan-mcp`, `wekan-api`, `wekan-board-provision`, …) are **hand-managed sources with no generated mirror** (AGENTS.md "skills/" entry; `rulesync.jsonc` owns only `.rulesync/skills/`). Editing `skills/**` needs no regeneration.
- `.opencode/opencode.jsonc` lives inside a generated dir but is explicitly **hand-managed** (AGENTS.md: "the hand-managed .opencode/opencode.jsonc").
- `.agents/loops/card-reconcile.md` is hand-managed and **fingerprint-gated**: any body edit rotates the owner-approved `loopFingerprint` and forces the task `enabled:false` until re-approval (HANDOFF-runbook §2/§4, cf-140).

---

## A. Card-creation guidance (core defect)

### A1. Every `add_checklist` mention (agent-guidance surfaces)

| File:line | Tag | What it says |
|---|---|---|
| `.rulesync/skills/boards/SKILL.md:592` | SOURCE | Follow-up cards → Mechanics, last sentences: "Checklist answers ride `default_checked` on `create_card` … NEVER `add_checklist` — the board's createCard rule already adds the five standard checklists (duplicates proven on cards #64–67, 2026-10-28)." |
| `.rulesync/skills/boards/SKILL.md:606` | SOURCE | Friction follow-up: "The board's createCard rule adds the five standard checklists automatically — do NOT `add_checklist` … check the answers … via `toggle_checklist_item` (typically Services `agent context`, Type `chore`, Model(s) `Qwen Dense`)." |
| `.rulesync/skills/boards/SKILL.md:17` | SOURCE | Board facts: "The five standard checklists on every card (future cards via the multi-action createCard rule … existing cards via backfill …)". |
| `skills/wekan-mcp/references/call-shapes.md:66` | SOURCE | `add_checklist` tool row: "the manual way to add a checklist when the board rules did not (rules are never retroactive)". **Soft-fallback wording — no card-creation prohibition anywhere in the wekan-mcp skill.** This is the guidance hole the card names: an agent reading only wekan-mcp sees `add_checklist` as the documented remedy. |
| `skills/wekan-mcp/SKILL.md` | SOURCE | No `add_checklist` mention at all (grep: only the `default_checked` lag row L357). No card-creation checklist guidance. |
| `skills/wekan-api/SKILL.md:104-105` | SOURCE | Write-tool enumeration incl. `add_checklist`; no prohibition statement. |
| `skills/wekan-api/references/wekan-mcp-ops.md:80` | SOURCE | "Rules fire … never retroactive — existing cards need a per-card backfill (`add_checklist`), the rule only covers future events." (Backfill context, not card-create guidance.) |
| `skills/wekan-api/scripts/checklists_comments.py:40,180` | SOURCE | Raw-REST `add-checklist` helper (implementation, not guidance). |
| `.rulesync/subagents/**`, `.rulesync/rules/**` | SOURCE | **Zero** `add_checklist` mentions (the card-lifecycle rows in the three `agent-board-coord*` files cite `delete_checklist_item` only: `agent-board-coord.md:479`, `agent-board-coord-local.md:479`, `agent-board-coord-pr.md:500`). |
| `.rulesync/commands/pipeline-boards-hourly.md:32` | SOURCE | `delete_checklist_item` sits in the "banned until the gate verdict" list; no `add_checklist` guidance. |
| `scripts/provision-board.py` | SOURCE | No `add_checklist` (offline engine). |
| `containers/wekan-mcp/wekan_mcp/server.py:1006` + `containers/wekan-mcp/README.md:136` | SOURCE | The MCP tool itself + README row (surface stays; ticket removes the *instruction*, not the tool). |
| `.opencode/skills/boards/SKILL.md:623,637` | **GENERATED** | Mirror of the two boards statements — regenerate, never hand-edit. |

Test families that **pin** the never-`add_checklist` text (any wording change re-pins in the same commit; see cf-140 pin-law entries): `tests/cf90-ledger/surface.sh:357-358,460,480` (regex `(never|do NOT|don't)[^\n]{0,40}`?add_checklist`), `tests/agent-board-coord/rulesync-surface.sh:1555-1567` (c22 "never-add_checklist" needle), `tests/wekan-board-provision/board-provisioning.sh:111-112` (tool-registry list incl. `add_checklist`, `create_rule`).

### A2. Every `default_checked` mention (the `Model(s) → Qwen Dense` default instruction)

Agent-guidance surfaces (the ticket's ask #2 removes the *instruction to pass* `default_checked`):
- `.rulesync/skills/boards/SKILL.md:20` — Model(s) row: "**Default selection: `Qwen Dense`.** How the check lands: agents creating cards pass `default_checked` to `create_card` (race-free by construction); … checkItem extras … DORMANT until WeKan fixes the `checkListId` typo … A card that arrives with the default unchecked routes from the default selection WITHOUT mutating the card (see kickoff)."
- `.rulesync/skills/boards/SKILL.md:592` — "Checklist answers ride `default_checked` on `create_card` when the deployed build accepts it (probe once); when it rejects the argument, fall back to `toggle_checklist_item` after creation."
- `.rulesync/skills/boards/SKILL.md:606` — the friction-card `toggle_checklist_item` answers "(typically … Model(s) `Qwen Dense`)".
- `skills/wekan-mcp/references/call-shapes.md:61` — the `create_card` tool row (full `default_checked` semantics; **tool contract, keep**).
- `skills/wekan-mcp/references/call-shapes.md:27` + `skills/wekan-mcp/SKILL.md:357` — the deployed-build-lag gotcha (cf-49 provenance).
- `skills/wekan-api/SKILL.md:95-96` — the tool's `default_checked` map description.
- `containers/wekan-mcp/wekan_mcp/server.py:451-858` (`_apply_default_checked`, `_validate_default_checked`, `create_card` tail `default_checked, parent_id, position`) + `containers/wekan-mcp/README.md:131` — implementation (tool stays; only prose instructions change).

Rule-provisioning surfaces (the checkItem extras in the auto-gen rule):
- `scripts/provision-board.py:82-84` (comment: "The createCard extras arrive with ONLY Model(s) → Qwen Dense checked (OQ13's single-check posture, Dense default by the cf-106 OQ-7 ruling)") and `:143-146` (`CHECKLIST_SPEC["Model(s"] .checked = ["Qwen Dense"]`). **SOURCE.**
- `.agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/board-rules-v12.77-13item.json` — `extraActions` contains exactly one `{actionType:"checkItem", checklistName:"Model(s)", checkItemName:"Qwen Dense"}`. **Historical artifact** (ticket folder of a closed ticket, referenced by `RULES_ARTIFACT`).
- `.agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/board-rules-v12.78-kickoff-merge.json` — same single `checkItem Qwen Dense`; per cf-140 `STATE.json:1627` it "supersedes v12.77 for the owner UI import". **Historical artifact.**
- Older applied history (read-only precedent): `.agents/plans/2026/2026-11-cf-106-feat-coord-fixes/board-rules-v12.65-dense.json` (checkItem Qwen Dense) and `.agents/plans/2026/2026-10-cf-96-feat-dep-tracking-card-pickup/board-rules-v12.65.json` (checkItem Qwen Flash).
- `skills/wekan-board-provision/SKILL.md:3, 62, 159-160` — the spec description "Model(s) → Qwen Dense default-checked". **SOURCE** (hand-managed skill).

Test pins that redden when the Dense default moves: `tests/wekan-board-provision/checklist-cutover.sh` (t2 "exactly one checkItem / ONLY Model(s) arrives checked", t7, t8, t10 vocabulary coherence), `tests/cf96-lifecycle/surface.sh:289-296,350` (t6 tokens incl. `board-rules-v12.77` filename + "13"), `tests/wekan-board-provision/surface.sh`, `tests/agent-board-coord/rulesync-surface.sh` c22 (`default_checked`-or-toggle needle).

### A3. Existing statements that the live createCard rule provisions all five sets

Yes, several (all boards-family): `boards/SKILL.md:17`, `:592`, `:606` (cited above); `.rulesync/commands/pipeline-boards.md:16` and `pipeline-boards-pr.md:16` ("its five standard checklists … supply the kickoff answer"); the three `agent-board-coord*` Card-driven-kickoff rows (`agent-board-coord.md:475`, `-local.md:475`, `-pr.md:496`); `skills/wekan-mcp/references/call-shapes.md:61` ("Board rules create the standard checklists asynchronously after the create response"); live proof this run: `CARD.yaml` (this folder) shows AD-178's five sets arrived rule-provisioned with no hand-adds. What is **missing** (the defect): a general "when YOU create any card, never `add_checklist`" rule outside the two follow-up/friction sections — the general card-creation path is not covered for an agent that only loads wekan-mcp.

### A4. Checklist-deletion claims + the ghost limitation

- MCP surface has **no `delete_checklist`**: `skills/wekan-mcp/references/call-shapes.md:69` (`delete_checklist_item` is the only checklist delete, "bounded to one item") and `:83-87` ("Surface deliberately absent … Use raw REST through the `wekan-api` skill for those"); `containers/wekan-mcp/wekan_mcp/server.py:17` (module docstring: three destructive ops, no checklist delete).
- Raw REST **does** register a whole-checklist delete: `skills/wekan-api/references/rest-api-overview.md:327` `DELETE /api/boards/:boardId/cards/:cardId/checklists/:checklistId`; implemented in `skills/wekan-api/scripts/checklists_comments.py:48-49` (`delete-checklist` subcommand). Also `api-py-cheatsheet.md:88` (`deletechecklist`).
- Cascade law: `.agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/chunks/C07.md:18` — "`DELETE /api/boards/:b/checklists/:cl` **cascades every item** (#6816)" — the reason the backfill engine carries no delete (`scripts/board-checklist-backfill.py` has zero delete sites; `skills/wekan-board-provision/references/checklist-backfill-runbook.md:100-103` keeps dedupe human-owned because removal cascades ticks).
- The **empty-ghost** fact (item-deletes leave a removable-nowhere empty checklist) exists ONLY in this ticket's `CARD.yaml:15,20` + AD-177 observation — no doc states it yet. No in-repo doc claims ghosts are removable through dev-boards.

---

## B. Checklist vocabulary

### B1. Where the Lifecycle / HITL item lists are defined (lockstep set, from cf-140 `EXPLORE-agents.md:88` + this scout's re-verification)

1. `.rulesync/skills/boards/SKILL.md:21` (Lifecycle, 13 names) and `:22` (HITL, "the SAME thirteen names") — SOURCE.
2. `.rulesync/skills/boards/SKILL.md:32-46` — Stage map rows (one per name; `Follow-up cards created` row `:45`, `Human in the Loop` row `:46`); `:50` Blank defaults (nine stage names, two separate leading names); `:52` "`Pre Research` and `Post Research` are not stage names in this generation"; `:58` Transition — **the 2026-11-30 owner ruling that produced the live card's shape** (merged `Kickoff (rename + worktree)`; HITL trimmed to nine stop-point names; "the Board-facts enumeration and the pin families citing the thirteen-name mirror **realign on the owner's follow-up ticket**" ← this ticket is the named realignment vehicle); `:62` cutover steps; `:64` backfill pointer — SOURCE.
3. `scripts/provision-board.py:93-107` `LIFECYCLE_ITEMS` (13, separate leading names) + `:147-148` (`Lifecycle` and `Human in the Loop` both `LIFECYCLE_ITEMS`, unchecked) + `:74-84` comment — SOURCE. **Still the 13-name generation; never realigned to 12/9.**
4. Artifacts: `board-rules-v12.77-13item.json` (13/13, `CuratedForest.com`) vs `board-rules-v12.78-kickoff-merge.json` (Lifecycle 12 = `Kickoff (rename + worktree)` + 11; HITL 9 = Exploration…Single Session; Services string carries `CurateForest.com` — the mis-case class the boards skill L101-103 warns about) — historical artifacts in closed-ticket folders.
5. `skills/wekan-board-provision/SKILL.md:3` ("13-item Lifecycle + Human in the Loop mirror") + `:62` — SOURCE, **stale vs the merged ruling**.
6. `scripts/board-checklist-backfill.py` — imports the spec from `provision-board.py` (docstring), so it follows item 3 automatically — SOURCE.
7. Generated mirrors: `.opencode/skills/boards/SKILL.md:53-…` (offset ≈ +31 lines vs source) — GENERATED.

**Live-card disagreement list** (CARD.yaml `:129-155`, `:156-176` vs skill text):
- CARD Lifecycle (12: `Kickoff (rename + worktree)`, Exploration, Agent Decides Research, Planning, Test Writing, Chunk Development, Chunk Review, Final Review, Deployment, Single Session, Follow-up cards created, Human in the Loop) vs boards `:21` 13-name enumeration (separate `Session Rename`/`Worktree Creation`).
- CARD HITL (9: Exploration, Agent Decides Research, Planning, Test Writing, Chunk Development, Chunk Review, Final Review, Deployment, Single Session) vs boards `:22` "the SAME thirteen names".
- Stage-map rows `:34-35` (`Session Rename`, `Worktree Creation` as separate checklist names) + Blank defaults `:50` (nine names incl. both separate leading gates) have no merged-name row; consumption of the merged item lives only in `:58`.
- `skills/wekan-board-provision/SKILL.md` + `scripts/provision-board.py` `CHECKLIST_SPEC` still emit 13/13 with the `CuratedForest.com` spelling; a provision dry-run against a live board carrying the merged vocabulary reports rule drift (and the engine has no `Kickoff (rename + worktree)` name at all).
- Card-side nuance: the v12.78 artifact's Services string (`CurateForest.com`) ≠ CARD.yaml Services item (`CuratedForest.com`, `:111`) — so the live createCard rule's Services extras were not byte-equal to the v12.78 artifact bytes at the time AD-178 was provisioned; live rule ids/content must be re-read via `list_rules`/`get_rule` before any artifact work (last recorded live rule ids: enabled `Wt2CRjuikgde6eFb7`, legacy disabled `iacQY5QxQbPfzjgjR` — cf-124 `EXPLORE.md:86`; ids may have moved).

### B2. Every `Pre Research` / `Post Research` / `Before Planning` / `After Planning` mention (agent-facing sources)

- `.rulesync/skills/boards/SKILL.md:52` — "the default's `Agent Decides Research` replaces the two named research rounds … `Pre Research` and `Post Research` are not stage names in this generation, they arrive only as the legacy Research checklist's transition timing".
- `:58` — legacy Research vocabulary (`None | Before Planning | After Planning | Agent Decides`); "Before Planning runs a `Pre Research` round, After Planning runs a `Post Research` round"; HITL legacy map "Research → Pre Research".
- `:393` — card-driven kickoff human-in-the-loop bullet repeats the legacy HITL mapping `Research → Pre Research`.
- `:480` — Research-only section: "the research-round names reach a run only through the legacy-Research transition timing".
- `scripts/provision-board.py:79-80` — comment: "the research-round names are NOT stage names (they reach a run only as legacy transition timing)".
- Historical (closed-ticket, read-only): `board-rules-v12.65.json` + `board-rules-v12.65-dense.json` Lifecycle/HITL strings literally contain `Pre Research` and `Post Research` **as stage names** (11-item generation: `Exploration, Agent Decides Research, Pre Research, Planning, Post Research, Test Writing, …`) — verified this run by reading both artifacts; cf-140 `EXPLORE-agents.md:115` records the same; cf-97 `DECISIONS.md:38` shows a card that rode them. The pre-Lifecycle generation `board-rules-v12.64.json` (`.agents/plans/2026/2026-10-dep-wekan-v12-upgrade/`) carried them as the separate `Research` checklist (`None|Before Planning|After Planning|Agent Decides`).
- Implication for the ticket's ask: re-adding explicit Pre/Post-Plan-Research **stages** means re-entering names cf-124 deliberately retired (`boards` L52 + provision-board comment are the sentences to rewrite), plus Stage-map rows, plus the artifact extras.

### B3. `Follow-up cards created` and the HITL mirror — consumption sites (the ticket drops both from the auto-gen rule)

- `Follow-up cards created`: `boards/SKILL.md:21,22` (both enumerations), `:45` (Stage map row — the whole checked/unchecked contract), `:50` (excluded from blank default via `:52` OPT-IN sentence), `scripts/provision-board.py:105`, artifact v12.77 (Lifecycle+HITL strings) + v12.78 (Lifecycle string). STATE consumption: this run's `kickoff.stages_unchecked` (`STATE.json:51-56`); ticket `DECISIONS.md` D6 already flags the checked-stage-vs-explicit-ask tension.
- HITL mirror consumers: `boards/SKILL.md:22` (mirror law), `:46` (stage row), `:50` (blank default `Final Review`), `:388-396` (Card-driven kickoff human-in-the-loop bullet), `:577-583` (Post-plan write-back step 4 deletes unchecked items of all five lists), `scripts/provision-board.py:148`, Stage-map `:34` (Session Rename opt-out consequence), the three `agent-board-coord*` files (`:475/:479`, `:496/:500`), `.rulesync/commands/pipeline-boards*.md:16`, `skills/wekan-board-provision/SKILL.md:3,62`, artifacts (both), pin families in B1.
- `scripts/agent-board-coord-gate.sh` — consumes Lifecycle only via the agent names, not checklist items (no hit).

---

## C. Rule auto-application surface (feasibility evidence, no verdict)

### C1. How a rules artifact is applied TODAY (documented: UI only)
- `scripts/provision-board.py:24-32` (docstring): "WeKan rule checklist extras are creatable only through the UI wizard or Rules → Import JSON — never REST (v12-upgrade research) … the engine's role ends at naming the artifact." SOURCE.
- `skills/wekan-board-provision/SKILL.md:151-162`: "`update_createcard_checklists` … **HUMAN-EXECUTED, never applied here**: checklist extras on a rule are creatable only through the WeKan UI wizard or Rules → Import JSON, **never through any REST or MCP call** … owner takes a board backup FIRST." SOURCE (hand-managed skill).
- `.agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/HANDOFF-runbook.md:33-36`: same recipe (UI → Import JSON of the v12.77 artifact); §1 records the live `tools/list` probe: **39 tools deployed at C19, `create_list` present** (so `skills/wekan-board-provision/SKILL.md:121-123` "create_list … NOT present (the `:v87` pin)" is STALE text). SOURCE.
- `.rulesync/skills/boards/SKILL.md:60-64`: cutover steps 1-5 human-owned; the one sanctioned agent-executed leg is the owner-directed `/wekan-board-provision` additive apply (lists, `Bucket:` labels, single-action rule pairs via `dev-boards` — NOT the multi-action createCard extras). SOURCE.

### C2. WeKan rules REST documented in-repo
- `skills/wekan-api/references/rest-api-overview.md:341-371`: `GET /api/boards/:boardId/rules`, `GET …/rules/:ruleId`, `POST …/rules` (body `{title, trigger, action}`), `PUT …/rules/:ruleId` ("a supplied trigger/action **replaces** the stored document wholesale"), `DELETE …/rules/:ruleId`; writes gated `checkBoardAdmin` (v12.65 re-check); template variables table `:382-403`. **The overview embeds only trigger+action — it never documents an `extraActions` field on the REST body.** The claim "extras never via REST" (C1) and the REST route being live coexist; whether the route passes `extraActions` through is the R1 research question, not a repo fact.
- `skills/wekan-api/references/api-py-cheatsheet.md:101-108`: `listrules/getrule/addrule/editrule/removerule` verbs (trigger/action JSON only).
- Rules-engine semantics: `skills/wekan-api/references/wekan-mcp-ops.md:46-80` — no action whitelist (`rulesHelper.js` vocabulary decides); `addChecklistWithItems` items **comma-joined**; execution order unspecified (a same-activity `checkItem` may run before the checklist exists); item-added triggers dead code; rules async (~1-2 s), never retroactive; deterministic multi-action rules need WeKan ≥ v12.10 (#4294). Deployed pin: chart 12.77 / image v12.77 (cf-124 `FRICTION.md:19`).
- `checkItem` dormancy: boards `:20` (upstream `checkListId` field typo, "present v12.64→main"); re-verified by this ticket's research against upstream `main@45a5e973eb` — `rulesHelper.js` L1075/L1086, `storedRulePlans.js` L1747 (`FRICTION.md` F6).

### C3. `dev-boards` rule tools (per `skills/wekan-mcp/references/call-shapes.md` + `containers/wekan-mcp/wekan_mcp/server.py`)
- `list_rules(board_id)` `:46`, `get_rule(board_id, rule_id)` `:47` — reads pass extras through ("the checklist extras … pass through as the routes return them").
- `create_rule(board_id, title, trigger, action)` `:70` — **signature carries NO extraActions** (verified server source: `body = {"title", "trigger", "action"}`). `update_rule(board_id, rule_id, title?, trigger?, action?)` `:71` — replaces trigger/action wholesale; also no extraActions. `remove_rule` `:72`. So today's typed surface cannot author or preserve the multi-action createCard rule. All rows stamped `source-only` — the rule tools were never live-probed by a pipeline session (no bearer).
- Single-action `addChecklistWithItems` rules via `create_rule` ARE a proven recipe (`wekan-mcp-ops.md:84-86`); the five single-action checklist rules predate the merged rule and were deleted after verification (`.agents/plans/2026/2026-10-dep-wekan-v12-upgrade/RESEARCH.md:351`).

### C4. Existing WeKan-auth surfaces a rule-on-change pipeline could ride
- `scripts/board-checklist-backfill.py:254,269-272` — `--apply` reads env `WEKAN_URL` + `WEKAN_TOKEN` (bearer), owner-supplied, never logged. SOURCE.
- `skills/wekan-api/SKILL.md:167,197-198` — convention env `WEKAN_BASE_URL` + `WEKAN_TOKEN` (note: **different URL env name than the backfill script** — `WEKAN_BASE_URL` vs `WEKAN_URL`).
- `dev-boards` (and gpu readonly/admin tiers) authenticate **server-side**: `WEKAN_USERNAME`+`WEKAN_PASSWORD` from the `wekan-mcp` Bitwarden LOGIN item, URL from the item's URI (boards `:24`; `skills/wekan-api/SKILL.md:43-44`) — reachable from agent sessions only via MCP, not from Forgejo Actions. Whether that service user is a board **admin** (the rules-write gate) is not recorded in-repo; C19 read the extras, but writes were never probed (call-shapes `source-only` stamps).
- `.forgejo/workflows/*`: grep for wekan/WEKAN — **zero hits**; no workflow authenticates to WeKan today. Secret patterns that exist: `FORGE_PUSH_TOKEN` (non-admin `write:package` PAT, registry only — `build-containers.yaml:444,580`, `build-charts.yaml:895-900`, `builder-bootstrap.yaml:127`).
- `.opencode/plugin/card-runner/forge.ts` (C13) reads the Forgejo API **anonymously** (`git.spencerslab.com`); cf-140 **O4 = DO NOT MINT** (HANDOFF-runbook §8): "no Forgejo PAT exists or is used on this branch; … a future writer is its own ticket with its own mint + scope ruling."
- Snapshot collector for drift checks: `/wekan-board-context` command + the card-runner prompt hook (boards `:462`) and the C19 recipe `list_boards → get_board → list_swimlanes → list_lists → list_rules → get_rule` (HANDOFF-runbook §1).

---

## D. Reconcile agent context

### D1. Pick/spawn + model tiers
- Authority: `.rulesync/skills/boards/SKILL.md:170-239` (Reconcile loop) — per-tick inputs `preload_board` scoped read (`swimlane_titles:["In Process"]`, lean `with_checklists:false` when advertised) + ONE `pipeline_reconcile_state(action:"read")`; decision matrix B1 rows `:184-191`; spawn contract `:178`: per pickable card — re-check Executing+registry, resolve Model(s) → tiers **through `pipeline-models`**, `Deployment` checked ⇒ spawn `agent-board-coord-pr` else `-local`, create via `POST /api/session` carrying `agent` + `model` + `location` + small `metadata` (~3.0 KB cap), first prompt = full intake brief + board context block + pre-resolved answers. Reconciler never claims (`:172`). SOURCE.
- Reconciler agent body: `.rulesync/subagents/agent-card-reconcile.md` (SOURCE; 125 lines: deny-all baseline, ONE `read *` allow, `dev-boards*`, execute allow, session-API shell rows, `shell *` deny at `:44-46` with exceptions after, `edit *` deny `:88-90`, `subagent *` deny `:91-93`). GENERATED mirror: `.opencode/agents/agent-card-reconcile.md`.
- Loop task: `.agents/loops/card-reconcile.md` (hand-managed; `schedule: 0 * * * *`, `enabled: true` in-repo, model row `gpu-ai/qwen3.8-flash-next-radiance` L5 — owner-ruled literal, moves only by fresh ruling + fingerprint re-approval).

### D2. Concurrency cap — NONE exists
No max-parallel-pipelines notion anywhere: the walk spawns **per pickable card** with no bound (boards `:178`); "one chunk at a time" (`:40`) is the only "at a time" hit in the sources; `pipeline-worker.md`/leases retired (no cap survived with them); the only counting machinery is `scripts/agent-board-coord-gate.sh` (four-name liveness filter for the hourly tick — header `:1-36`: counts `agent-board-coord` + `-local` + `-pr` + `agent-card-reconcile` via paged `opencode api get`, deliberately cross-project/unscoped, WeKan Executing operand NOT evaluated there) and the walk's "never pick from Executing" rule. The card's "5 pipelines, 3 at a time, sticky-until-pending-work" is **greenfield**; its natural homes are the Reconcile loop section (spawn pre-filter) and/or the loop body text.
- "Keep track of the pipelines currently being worked and count" — today that state is derivable, not stored: `pipeline_status` (registry rows, boards `:232`) + `pipeline_reconcile_state(action:"read")` (rows + session records + derived liveness, `:174`) + `preload_board`'s Executing membership. No STATE/registry field records "open pipelines count".
- "A new card from a currently worked pipeline" (the card's wording) maps to today's per-card claim model: `Pipeline:` labels carry NO engine meaning (boards `:15`, `:231`); grouping exists only via inbound `related-to` edges (Grouped-sibling flow `:526-535`).

### D3. Live session reads — canonical shapes
- The ONE reconcile read: `pipeline_reconcile_state(action:"read")` via Code Mode `tools.pipeline_reconcile_state` (boards `:174`, `:230`; the four `pipeline_*` verbs are Code-Mode only on v2.1.4). `GET /api/session/active` is a PROCESS-LOCAL accelerator inside it (`:176`).
- Session-API shell spellings, verbatim current text:
  - `.agents/loops/card-reconcile.md:40` — `opencode api get /api/session` … `opencode api post /api/session/<id>/prompt` … `opencode api patch /api/session/<id>` — **unquoted**.
  - `.rulesync/subagents/agent-card-reconcile.md:50-71` (permission rows: `opencode api get /api/session*`, `opencode api patch /api/session/*`, `opencode api post /api/session*`, `opencode api post /api/session/*`, `opencode api delete /api/session*/form*`, `opencode api post /api/session*/form*`, `opencode api post /api/session*/interrupt*`) and prose `:114` (`opencode api get/patch/post /api/session*`), `:117` (`opencode api patch /api/session/<id>`).
  - `.rulesync/skills/boards/SKILL.md:269-271,293` — `opencode api get /api/session/<id>` → unwrap `{"data": …}` → `opencode api patch /api/session/<id> -d '{"metadata": <merged>}'` / `-d '{"archived": true}'`.
  - `.rulesync/skills/pipeline-kickoff/SKILL.md:36` — same unquoted shape.
  - **The only quoted spellings in agent-facing text:** `.rulesync/skills/pipeline-role-fuser/SKILL.md:38` (`opencode api get '/api/session?search=<slug>'` — quotes guard the query `?`/`=`; cf-52 D5). Scripts use shell-variable double quotes (`scripts/board-preload-probe.sh:183,189,371`, `scripts/agent-board-coord-gate.sh:208`, `scripts/kickoff-warm-location.sh:75`) — correct shell hygiene, not the CLI form.
  - Mechanism note for the planned correction: the reconciler's shell allow rows match a **literal prefix** (`opencode api get /api/session*`); a runtime call that quotes the path (`opencode api get '/api/session…'`) does not match the prefix and falls into `shell *` deny (`agent-card-reconcile.md:44-46`) — consistent with the wrong-form failures the card reports. The in-text spellings themselves are already unquoted; the durable fix is an explicit "never quote the path argument" line + steering board reads to `preload_board`/`get_card_details` (their law homes: boards `:470` preload, `:472-476` `get_card_details`; loop body `:40` `api get` is the *session* lookup only).

### D4. "No Model(s) checked → use the current session's model" — where it would live
Current blank-Model(s) law (to be amended): `boards/SKILL.md:340-346` ("if NO item is checked … route from the standard default selection — `gpu-ai/qwen3.8-flash-next-radiance`, per the `pipeline-models` blank-Model(s) rule — WITHOUT mutating the card") + `.rulesync/skills/pipeline-models/SKILL.md:37` (blank → `gpu-ai/qwen3.8-flash-next-radiance` both tiers, owner ruling 2026-11-22 D4/D16) + `boards:168` (Provider labels "never rewrites the standard default selection (`Qwen Dense`…)" — note this parenthetical says Dense while L20/L345 route blank to the flash-next lane: a wording inconsistency already on disk) + reconciler spawn leg `boards:178` (tiers resolved for the SPAWNED session — the "current session" there is the reconciler; reading its own model is `opencode api get /api/session/<own id>` → `model.providerID` + `model.id`, the shape this ticket's DECISIONS D2 already used). All three files are SOURCE; the pins live in `tests/pipeline-models/surface.sh` (M7 whole-file phrase bar — cf-124 C01 note) and `tests/provider-loops/surface.sh` (t1/t3 stale-literal reds carried since cf-126 D23(c)).

---

## E. `-pr` variant permissions (rows quoted from `.rulesync/subagents/`)

| Agent | commit | push feature branch | main/force | Notes (line anchors) |
|---|---|---|---|---|
| `agent-coord-pr.md` | YES (broad `git *` allow L144) | YES — push tail L348-367 denies only `git push*main*`, `git * push *main*`, zero-arg `git * push`, `git push -f*`/`-P*` + `git *` twins; `git push origin <branch>` rides the `git *` allow | denied (floor incl. `git * --force*`, `git * -f *`, `git * -P *`, `git * pull*`, `git merge *`, `git config alias*`) | sole committer of its run; `pipeline-push-pr` mandate required |
| `agent-board-coord-pr.md` | YES | YES — identical push tail L348-367 | denied | same block as coord-pr |
| `agent-dev-pr.md` | YES — `git add *`/`git commit *` allow L155-158 (owner ruling 2026-12-04, comment L148-153, supersedes cf-76 D7 on the -pr lane) | YES — `git push*` allow L161 | `git push*main*` deny L164; force four-form deny L167-180 | commits its own chunk work AND pushes |
| `code-pr.md` | YES — `git add*`/`git commit*` allow L80-83 | YES — `git push*` allow L261 | deny floor L264-292 (`push*main*`, every force spelling) | `code` twin; coordinator stays sole chunk committer in pipeline runs |
| `agent-dev-deploy-pr.md` | **NO — `git add *`/`git commit *` DENY L135-138** (cf-76 D7: the coordinator commits) | YES — `git push*` allow L141 | `git push*main*` deny L144; force denied | deploy fixer, DEFINITION ONLY until first fire |

→ All five can push a ticket branch today; four of five can commit (deploy-pr intentionally cannot — by design, note it for the ticket's "all -pr variants can commit and push" ask: making deploy-pr commit contradicts cf-76 D7 and needs its own ruling).

**Forgejo PR create/update: nothing exists.**
- `gh` / `tea` / Forgejo PR API: zero shell grants in `.rulesync/**` (grep `resource: gh|resource: tea` = empty); `.forgejo/workflows` + `scripts/` open no PRs (grep hits are registry pushes only).
- `.rulesync/skills/pipeline-push-pr/SKILL.md:26-36` (SOURCE, the authority): PR creation = `gh pr create` when `gh` is authenticated, else hand the user the **GitHub compare URL** ("Never report or comment a PR that was not created"); `:30` records the split — push goes to `origin` = **Forgejo prod** (`git.spencerslab.com/CuratedForest/SpencersLab`) while `gh pr create` targets the **GitHub mirror** (`github.com/ownyourio/SpencersLab`); O5 RULED: Forgejo prod is canonical, GitHub is the main-mirror; the contract "documents that divergence rather than fixing it… any future re-point is config + skill work". **Nothing about UPDATEing an existing PR; nothing Forgejo-side at all** (`gh` is GitHub-only; there is no `tea` in the repo).
- Precedent constraint: cf-140 **O4 = DO NOT MINT** — a Forgejo-writing leg needs its own ticket with a PAT mint + scope ruling (HANDOFF-runbook §8). PR existence today is derived read-only by card-runner's forge leg (branch→PR lookup, HANDOFF-runbook §7 Forgejo leg 2: `GET /api/v1/repos/…/pulls/main/<head-branch>`, anonymous read works).
- PR-link-to-user already has homes to extend, not invent: boards `:214` (Always-link rule, `prUrl` on the reconcile read) and `:520` (Review summary comment `PR: <url> (<state>)`).
- Note: since no agent holds a `gh` shell row, `gh pr create` as written is executable only in an interactive/ask-approving session — under unattended `-pr` runs it hits the shell baseline (deny for the coord family, `ask` for `agent-dev-pr` L137). Grounded fact for the plan.

---

## F. Model-id discovery (this run's own bug)

### F1. Where the catalog ids live
- Project provider config: `.opencode/opencode.jsonc` (hand-managed SOURCE) — `gpu-ai` provider `:87`, `baseURL https://llama.spencerslab.com/v1` `:91`, model map `:103+`. Radiance trios: `qwen3.8-flash-next-radiance{,-urgent,-low}` `:727-747` (context 262144), `qwen3.8-27b-radiance{…}` `:783-803`, `…-tp1` `:853-872`, `qwen3.8-27b-radiance-tp2` `:874-893`, `qwen3.8-27b-radiance-i4r` `:921`, `qwen3.8-flash-next-radiance-i4r{,-urgent,-low}` `:981-1001`, **`qwen3.8-flash-next-radiance-long-context{,-urgent,-low}` `:1002-1022`** (ctx 524288, the YaRN-scaled lane added by cf-161 C04, comments `:942-980`). Served-id churn is expected: AGENTS.md/overview.md `:81` "its model catalog churns with this repo's llama-swap work".
- Machine-global `~/.config/opencode/opencode.json` (NOT in repo; the merge base — per AGENTS.md the project entries win; the gpu-moe row's disposition is owner-only U-5). A launch can be served by a *different* checkout's config — the refusal this run hit came from the target location's effective catalog, which listed only `qwen3.8-flash-next-radiance-long-context`.
- Which ids the repo *implies* served: `charts/llama-swap/` (SOURCE) — golden configs `tests/golden/gpu.config.yaml` + `gpu-ai.config.yaml`, evidence `tests/evidence/radiance-*-peers-expected.yaml` incl. `radiance-long-context-peers-expected.yaml` (the lanes exist as peers); `charts/radiance/` (the pods). Idle-lane law: several catalog lanes rest at `replicas 0` and answer a loud 502 (opencode.jsonc comments; pipeline-models `:35,:63-65`) — a catalog id being *listed* does not guarantee it *serves*.

### F2. Every agent/skill text that hardcodes a model literal (drift surface)
- `.rulesync/skills/pipeline-models/SKILL.md` — `:16-17` tier defaults, `:34,36,37` picker/blank rules, `:45-48` Priority class table, `:60-71` favorites table (all `gpu-ai/qwen3.8-*` literals) — SOURCE.
- `.rulesync/skills/pipeline-kickoff/SKILL.md:18-20,26-27` — SOURCE.
- `.rulesync/skills/boards/SKILL.md:345,351,354-356` — SOURCE.
- `.rulesync/rules/overview.md:353` — runner literal (→ GENERATED `AGENTS.md`).
- `.agents/loops/card-reconcile.md:5` — loop runner literal (owner-gated + fingerprint rotation).
- Subagent frontmatter `model:` rows: `0-pipeline.md:11`, `1-feature-generation.md:12`, `2-dependency-map.md:13`, `4-tdd.md:12`, `5-write-code.md:12`, `7a-docs-user.md:12`, `7b-docs-dev.md:13` (`gpu-ai/qwen3.8-flash-next-radiance`), `3-plan.md:12` + `6-review.md:13` (`openrouter/…`) — SOURCE.
- This ticket's own `STATE.json:35-36` (kickoff models) — coord-owned record, already relabeled per DECISIONS D2.
- Pin families guarding literals: `tests/pipeline-models/surface.sh`, `tests/provider-loops/surface.sh` (t1/t3 carry pre-existing stale `qwen3.8-27b-q4` reds since cf-126 D23(c)), cf140 `noop-marker` N8/M8-H pairing set (loop-file model row + overview + AGENTS.md parity).

### F3. Discovery procedure — documented anywhere? **No.**
- No in-repo doc states how to learn the *actually served* ids before a launch. The proven workaround is recorded only in this ticket's records: DECISIONS D2 / FRICTION F1 — read a live session record (`opencode api get /api/session/<id>` → `model.providerID` + `model.id`) and use that id; the refusal message itself names the served set. The third-party `opencode` skill (`.agents/skills/`, description: "searching the available models") exists but no pipeline skill cites it for this; the OpenChamber tool surface offers a `list models` verb in some sessions (catalog-visible this run, session-dependent). R2 (`STATE.json:14-16`) is the coordinator's commissioned research for the durable procedure — the scout found **no existing text to correct, only text to add**, and it would land in `pipeline-models` (SOURCE) with the boards/kickoff literals reduced to names that cite it.

---

## G. Constraining precedent (decision ids)

From `.agents/plans/2026/2026-11-cf-124-feat-checklist-locks-dependency/DECISIONS.md`:
- **D11** — rules artifacts are per-generation, named `board-rules-v<version>-<vocab>.json`, **modify-only, never applied by an agent**; the legacy disabled rule survives as history.
- **D15/D28** — Lifecycle leading gates are genuine; unchecked `Worktree Creation` ⇒ work uncommitted in place, zero commits.
- **D16** — blank default = the NINE stages; `Deployment` + `Single Session` OPT-IN; card #124's "default Deployment" ask was DECLINED by the owner (relevant: the card here again asks to move stage defaults around).
- **D17** — rule pre-checks are **never promised** (dormancy accepted); artifact = vocabulary + the single check.
- **D22** — Services split law (derived folders ∪ six fixed extras, one canonical spelling `CuratedForest.com`); relevant to the v12.78 typo found in B1.
- **D25/D26** — follow-up lineage `parent_id`+`fixes`; `related-to` sole gating edge.

From `.agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/` (DECISIONS + HANDOFF-runbook + STATE):
- **Q-A** — the loop runner literal is owner-ruled and "moves only by a fresh owner ruling"; **Q-B** — dispatcher retired, roster = exactly two loop files, one walker; **Ruling A (2026-11-27)** — compaction is in-place re-grounding, `handoff` release DEPRECATED; **M7** — single-scheduler is OWNER-enforced; **§2/§4 fingerprint law** — any loop-body edit rotates the approved `loopFingerprint` and forces `enabled:false` until owner re-approval; **O4 = DO NOT MINT** (no Forgejo PAT; a writer needs its own ticket + scope ruling); **O5** — Forgejo prod is canonical for card↔PR linkage; **C17** — gate/WAKE roster = four names, final.
- **v12.78 kickoff-merge** (STATE.json:1627): `board-rules-v12.78-kickoff-merge.json` supersedes v12.77 **for the owner's UI import** — but `scripts/provision-board.py:159` `RULES_ARTIFACT` and the boards/wekan-board-provision cutover texts still pointer at **v12.77**; the provision spec is still 13/13. This is the exact realignment "the owner's follow-up ticket" (`boards:58`) was reserved for.
- Reconciler doctrine (boards Reconcile section): the spawn is the coord-creation path; the reconciler pre-filters but never claims; decision order B1 is law.

From `.agents/plans/2026/2026-11-cf-126-feat-compaction-pipeline-sessions/DECISIONS.md`:
- **D11/OQ6** — session creation is AGENT-side `opencode api post /api/session*` rows (plugin stays wake-only); **D12/OQ8** — ONE `read *` allow + `*.env*` denies after; **D13/OQ9** — the six `global-*` fleet rows ride the coord family only; **Ruling OQ4** — compaction runs on the session's own model, NO agents map; **C03** — the repo-wide compaction-pointer contract the reconciler also rides; **D23(c)** — provider-loops t1/t3 stale-runner-literal reds are a known pre-existing class.

From `.agents/plans/2026/2026-10-cf-96-feat-dep-tracking-card-pickup/` (the origin of the rule's default-check posture): **OQ13** — the createCard extras check ONLY `Model(s)` so blank Lifecycle/HITL defaults govern (quoted at `boards:62`, `provision-board.py:82-83`). **cf-89** (`2026-10-cf-89-feat-wekan-mcp-board-provisioning`) is the provisioning-engine/`create_list`-`create_label` tooling ticket (its step-3 deployed-catalog note is now stale — C19 probed `create_list` present). cf-87: no matching folder in this repo (nothing found).

---

## Gotchas the planner should not rediscover

1. **Generated mirrors**: `.opencode/{agents,commands,skills}/**` and `AGENTS.md` change ONLY via `npx --yes rulesync@37.0.0 generate` (pinned version; `--check` verifies); commit sources + generated together; never `rulesync gitignore`.
2. **Pin suites stop at first red** (cf-140 method clause): run re-pin candidates per-arm; a batch run's red list is a lower bound. `PATH=$HOME/.local/bin:$PATH` before any helm-guarded leg.
3. **Twin law**: `agent-board-coord{,-local,-pr}` and `agent-coord{,-local,-pr}` bodies are byte-pinned pairs (source+mirror, same commit); boards ↔ provision-board.py ↔ artifact ↔ AGENTS.md vocabulary equality is pinned by `tests/cf96-lifecycle`, `tests/wekan-board-provision/*`, `tests/cf90-ledger`, `tests/agent-board-coord/rulesync-surface.sh` + `agents-md.sh`.
4. **The live board is the truth**: checklist/rule state must be re-read via `dev-boards` `list_rules`/`get_rule` (reads work through login-mint; writes' admin posture unproven — call-shapes `source-only`). The rule ids recorded in cf-124's EXPLORE may be stale; AD-177/AD-178 live shapes are the freshest evidence.
5. **Ghost cleanup has no agent path** — A4: prevention wording is the only clean fix; the AD-177 ghosts are an owner-side UI deletion candidate (the raw-REST `delete-checklist` route exists but no agent session holds a token by doctrine — `wekan-api` skill assumption L167).
6. **Env-name split** — `WEKAN_URL` (backfill script) vs `WEKAN_BASE_URL` (wekan-api convention); if a rule-on-change pipeline rides either, name it explicitly.
7. **`checkItem` dormancy is upstream** (typo re-verified at `main@45a5e973eb`); even a perfectly auto-applied rule cannot tick items until WeKan fixes it — unless R1 finds a REST/`extraActions` path with a different action shape.

RESULT
status: DONE
chunk: explore
files_changed: [.agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/EXPLORE.md]
commands_run: [read CARD.yaml/STATE.json/DECISIONS.md/FRICTION.md => pass, grep add_checklist/default_checked/delete_checklist/Pre-Post-Research/Follow-up cards created/board-rules-v12/qwen3.8 over .rulesync/ skills/ scripts/ tests/ containers/ .forgejo/ => pass, read .rulesync/skills/boards/SKILL.md (full 632L) + pipeline-models + pipeline-push-pr + agent-card-reconcile.md + .agents/loops/card-reconcile.md + HANDOFF-runbook.md + checklist-backfill-runbook.md + call-shapes.md + wekan-mcp-ops.md => pass, python3 read of board-rules-v12.77/v12.78/v12.65-dense/v12.65 artifacts => pass (v12.78 = Lifecycle 12/HITL 9, checkItem Qwen Dense, Services typo CurateForest.com), read .opencode/opencode.jsonc gpu-ai catalog rows => pass, sed/grep git-permission rows of the five -pr subagents => pass, grep gh/tea grants => pass (zero), grep WEKAN env in scripts+forgejo => pass]
deviations: none
friction: corroborates F1 (suffix-less literal refused; served id read from own session record) — no new items; note the catalog-vs-served nuance is checkout/location-dependent, EXPLORE F1/F3
open_questions: [Needs research: does WeKan's rules REST POST/PUT accept `extraActions` (multi-action createCard rule) so a pipeline could apply rules without the UI? (in-repo claims conflict: provision-board/provision-skill say never-REST; rest-api-overview documents the routes but only trigger+action bodies) · Needs research: upstream `checkListId` typo fix status / any auto-tick route today (R1) · Is the dev-boards login-mint service user a board ADMIN (can it write rules via MCP if the tools carried extraActions)? unrecorded · Durable authoritative served-model discovery beyond reading a live session record (R2) · No in-repo mechanism grants/does Forgejo PR create/update — confirm whether owner wants a `tea`/API PAT (cf-140 O4 says minting is its own ticket) · Live createCard rule id/extras drift vs v12.78 bytes (Services spelling) — needs a fresh live list_rules/get_rule read before artifact authoring · Whether `agent-dev-deploy-pr`'s commit deny (cf-76 D7) should change per the ticket's "all -pr variants can commit" ask]
next_suggested: hand EXPLORE.md to the planning round; R1/R2 research answers gate the rule-auto-apply and model-discovery chunks; loop-file + fingerprint legs must be marked owner-owned

---

# Follow-up scout round (2026-12-06) — appended `## H`

Tests the owner's contradiction of area E / DECISIONS **D9b(2)** ("Forgejo PR create/update does not exist in this toolchain"). Areas A–G NOT re-scanned. All probes read-only; no secret value was ever printed (statuses, lengths, presence only).

## H. Forgejo access path

**Verdict up front:** the owner is right that a Forgejo-capable path exists on this machine — but it is **git-transport level plus an API-authenticating credential that no `-pr` agent is granted a transport for**. D9b(2)'s "does not exist" is too strong: the correct statement is **capability present, tooling and grants absent** (H4/H6).

### H1. Remotes — origin IS Forgejo (git remote -v, this worktree)

| remote | URL | host |
|---|---|---|
| `origin` | `https://git.spencerslab.com/CuratedForest/SpencersLab.git` | **Forgejo prod** (HTTPS) |
| `upstream` | `git@github.com:OwnYourIO/SpencersLab.git` | GitHub mirror (SSH) |
| `dev` | `ssh://git@git.scifi.farm:22222/CuratedForest/Dev.git` | dev Forgejo (SSH) |
| `proxy-backup` | `ssh://git@git.scifi.farm:22222/CuratedForest/Proxy-Backup.git` | dev Forgejo (SSH) |
| `spencerslab-dev` | `https://git.scifi.farm/CuratedForest/SpencersLab-Dev.git` | dev Forgejo (HTTPS) |

The ticket branch `cf-178-…` has **no upstream configured** (`git rev-parse --abbrev-ref @{upstream}` → fatal). `git ls-remote --heads origin` answers `refs/heads/cf-159-refactor-build-process`, `cf-161-chore-update-radiance{,-1}`, `cf-164-feat-reconcile-lean-session-read`, … — ticket branches **have repeatedly been pushed to Forgejo prod** by the agent lane (consistent with `pipeline-push-pr:30` "the push above goes to `origin` = Forgejo prod"). So even the push half of the owner's "you do it all the time" is literal: every `-pr` push already writes Forgejo.

### H2. Installed tooling + credential state

- **Binaries** (`command -v`): `tea` ABSENT, `forgejo-cli` ABSENT, `forge` ABSENT, `gh` **ABSENT**; `curl 8.18.0` present; `git` present. (Corollary: `pipeline-push-pr:28`'s `gh pr create` leg is unexecutable in THIS workspace even interactively — there is no `gh` to authenticate.)
- **Env tokens — presence only, never values**: `FORGE_PUSH_TOKEN` **not set**, `FORGEJO_TOKEN` **not set**, `FORGEJO_TOKEN_PATH` **not set**, `GITHUB_TOKEN`/`GH_TOKEN`/`TEA_TOKEN` **not set** in any agent session env. (`FORGE_PUSH_TOKEN` lives only as a Forgejo Actions secret — H3.)
- **Credential stores**: `~/.git-credentials`, `~/.netrc`, `~/.config/gh/hosts.yml`, `~/.config/tea/config.yml` all **absent**; `~/.ssh/id_ed25519` present (serves the SSH remotes only).
- **The real credential — OpenChamber's per-repo git credential**: repo `credential.helper = /home/coder/.config/openchamber/bin/git-credential-openchamber` with `credential.usehttppath true`. The helper is a shim onto `@openchamber/web/…/repository-credential-helper.js`, which POSTs the git credential query to the local OpenChamber server (`{version,url,secret}` Bearer endpoint in `~/.config/openchamber/git-credential-endpoint.json`; falls back to plain `git credential fill` on failure). For `origin` it answers **username `dev` + a 40-char secret** — the classic Forgejo PAT shape. This is what the owner means by "the account in OpenChamber can already work with Forgejo": every agent `git push origin <branch>` authenticates through it.

### H3. Existing in-repo Forgejo usage — mechanism, token, scope

| Surface | Mechanism | Evidence |
|---|---|---|
| `scripts/forgejo-tag-state.sh` | **No HTTP at all** — pure git tag-ledger reads ("Pure shell + coreutils + grep -E"; grep `curl\|api/v1\|TOKEN` = zero hits) | file header |
| `.forgejo/workflows` `FORGE_PUSH_TOKEN` | `docker login` to the instance registry ONLY — "human-minted, non-admin **`write:package`** PAT" | `build-containers.yaml:444` `forge_pat='${{ secrets.FORGE_PUSH_TOKEN }}' && printf '%s' "$forge_pat" \| docker login "$forge_registry" -u forge-push --password-stdin` (twins `:580`, `builder-bootstrap.yaml:127`, `build-charts.yaml:900`) |
| registry host derivation | `${{ forgejo.server_url }}` → `FORGE_SERVER_URL` env (`build-containers.yaml:419,472,575`; `builder-bootstrap.yaml:108`) | workflow lines |
| `scripts/mirror-push.sh` + `push-mirrors.yaml` | CI-side mirror fan; per-destination `MIRROR_PUSH_<NAME>_TOKEN` **write PATs** from a delivered 0600 pairs file, "values arrive through the file only — never argv, never echoed"; GitHub twin is one destination (D43) | script header |
| `.opencode/plugin/card-runner/forge.ts` | the ONLY Forgejo HTTP call an agent runtime makes: **anonymous, read-only** "zero-write branch→PR lookup" `GET <root>/api/v1/repos/<owner>/<repo>/pulls/<base>/<head>` (`:144,162,169`) + `GET …/issues?state=all&type=pulls&since=` (`:351,353`); comment `:25-26` attaches no token today | file |
| live probe (this round) | the H2 `dev` PAT **authenticates against the Forgejo HTTP API**: `GET /api/v1/version` → 200, `GET /api/v1/user` → 200 (login `dev`, not site-admin), `GET /api/v1/repos/CuratedForest/SpencersLab/pulls` → 200; sent via `curl --config -` stdin, only status codes + login reported | commands_run |
| `scripts/argocd-fanout.py` | its `api/v1` hits are **ArgoCD**, not Forgejo (`:314,329`) | file |

### H4. Can an agent open/update a Forgejo PR today? — capability present, grants absent

- **Credential: yes-reachable.** Any session that can run `git` can retrieve the `dev` PAT via `git credential fill` — and `git *` is ALLOWED in both coord-pr variants (`:143-144`), so retrieval is not the gate. The token authenticates to the API (H3 probe).
- **Scope:** the token demonstrably does git-over-HTTPS **writes** (the `cf-*` pushes), which Forgejo grants only with `write:repository` — the same scope family that covers `POST /api/v1/repos/{owner}/{repo}/pulls`. So a PR-create call is **very likely in scope**, stated as inference: Forgejo exposes no token self-introspection, and proving it means a write call, which the scout must not perform. Treat as *probable*, verify under the owner's ruling, not by improvisation.
- **Absent pieces:** (1) no PR CLI (`tea`/`gh` uninstalled); (2) no `curl`/HTTP grant in ANY of the five `-pr` agents (H6); (3) no ruled contract — `pipeline-push-pr:26-30` knows only `gh pr create` + the GitHub compare URL and explicitly DEFERS any re-point ("any future re-point is config + skill work" — this round PROVES the re-point is executable on this machine); (4) cf-140 **O4 = DO NOT MINT** still stands for NEW branch-lane PATs, but its premise "no Forgejo PAT exists or is used" must be **corrected**: the OpenChamber `dev` PAT pre-exists and is in daily use — the question O4 reserved is not whether a token exists but whether agents may extend its use to write-API calls.
- **Precise answer to the claim:** E/D9b(2) is **half right** — no tool, grant, or contract exists (true) — and half wrong — a working Forgejo credential with probable PR-write scope DOES exist and is reachable (contradicts "does not exist"). Any fix is a grant + wrapper + skill re-point under an owner ruling (precedent shapes: `scripts/session-origin.sh` scoped-`bash` allow for the wrapper; `pipeline-push-pr:30` already anticipates the config+skill re-point).

### H5. MCP: no Forgejo server, anywhere

`mcp.servers` in `.opencode/opencode.jsonc` = `readonly-dev-kubernetes`, `admin-dev-kubernetes`, `dev-playwright`, `dev-renovate`, `dev-searxng`, `dev-boards`; machine-global = 38-server regular fleet (kubernetes/postgres/wekan/grafana/homeassistant/playwright/renovate/searxng). **No `*forgejo*`/`*gitea*` entry in either** (grep hits comments only); the `<priv>-<cluster>-<service>` convention has no forge member. The `openchamber` MCP verbs are projects/sessions/worktrees/schedule ("link a PR" = session-metadata link, not a forge API). The owner's Forgejo reach through OpenChamber is the H2 credential helper + repo/session mechanics, not an MCP surface.

### H6. `-pr` permission audit (sources `.rulesync/subagents/`; generated mirrors byte-identical in shell rows — diff-verified)

Baseline shapes: **`agent-coord-pr` / `agent-board-coord-pr` open with `- action: '*' / resource: '*' / effect: deny` (L38-40)** — a whole-surface deny-all baseline; **`agent-dev-pr` (L134-137), `code-pr` (L64-66), `agent-dev-deploy-pr` (L117-120)** each carry `shell '*' effect: ask`. Config-level (global + project top-level `permissions`) ends at `shell '*' allow` — that is why no-baseline sessions (e.g. this scout lane, `agent-explore` whose own `shell '*' ask` at L54-56 auto-accepted through the launch's posture) can run curl.

| Agent | `git push` feature branch | `curl` (Forgejo API) | `gh` / `tea` |
|---|---|---|---|
| `agent-coord-pr` | ALLOW (`git *` L143-144; floor denies only `git push*main*` L347, `git * push *main*` L350, zero-arg `git * push` L353, `-f`/`-P` forms L356-365) | **DENY** — `* *` baseline, zero curl/webfetch carve-out | DENY (binaries absent anyway) |
| `agent-board-coord-pr` | same rows, same anchors | **DENY** | DENY |
| `agent-dev-pr` | ALLOW `git push*` L160-161; deny `git push*main*` L163 + force L166-176 | **ASK** L135-137 → unattended runs cannot answer ⇒ effectively blocked | ASK; absent |
| `code-pr` | ALLOW `git push*` L259-261; deny floor L263-291 | **ASK** L64-66 ⇒ same | ASK; absent |
| `agent-dev-deploy-pr` | ALLOW `git push*` L140-141; `git add *`/`git commit *` DENY L134-138 **by design** (cf-76 D7) | **ASK** L118-120 ⇒ same | ASK; absent |

**Over-broad vs deliberate:** no deny ROW names curl/gh/tea — nothing explicitly "blocks Forgejo". The main/force-push floors are deliberate (AGENTS.md Hard rules, cf-76 D7, E). The block is **structural under-grant**: the coord family's `action:'*' deny` baseline predates any planned forge-API leg and silently denies curl while ALREADY allowing `git credential fill` (via `git *`); the ask-baseline agents die at `ask` in unattended runs. So the owner's hint is right in shape — "blocked incorrectly" should be filed as **"blocked incidentally": the deny-all baseline over-shoots the capability that exists** — but it is a missing grant + missing binary + missing contract, not a wrong deny rule. A one-line scoped allow (`bash scripts/<forgejo-pr>.sh *` wrapper form, session-origin precedent) is all the transport that would be needed once the owner rules scope.

### H7. Loop files: repo vs LIVE (the owner-ruled check)

| | `.agents/loops/pipeline-worker.md` | `.agents/loops/card-reconcile.md` |
|---|---|---|
| frontmatter | `schedule: 0 * * * *`, **`enabled: true`**, `model: gpu-ai/qwen3.8-flash-next-radiance`, `agent: agent-board-coord` | `schedule: 0 * * * *`, **`enabled: true`**, same model literal, `agent: agent-card-reconcile` |
| in-file claim | "syncs … enabled" (verified 2026-10-29) — **STALE** vs live below | — |
| live task (this round, `schedule.list`) | `enabled:false`, **`loopApproval:"outdated"`** (fingerprint rotated ⇒ force-disabled until owner re-approval), model `gpu-ai/qwen3.8-flash-next-radiance` | `enabled:false`, **`loopApproval:"required"`**, same model |
| last run | 1796356800671 ms = **2026-12-04 04:00:00 UTC** | 1796356801180 ms = **same hourly slot** |

Live scheduler right now: `enabledScheduledTasksCount: 0` — **zero scheduled takers** (the Ruling-2 posture; records re-synced 2026-12-06). What an owner edit activates: ANY body edit rotates that file's fingerprint ⇒ the task sits `outdated`/disabled until owner re-approval; enabling `card-reconcile` alone = the sanctioned walker; enabling `pipeline-worker` too (the legacy `agent-board-coord` in-session walk, `permissionAutoAccept: true`) = the forbidden double-taker — and the **same-slot 2026-12-04 04:00 UTC lastRun pair is live proof both were firing together until they were gated off**. Both files shipping `enabled: true` while live shows both disabled means the fingerprint law is what is currently enforcing the single-scheduler rule, not the files — an owner flipping either approval+toggle is the only route back to a scheduled taker, and per boards/AGENTS.md that must be exactly one (`card-reconcile`, the sanctioned walker).

---

# Round-3 scout note (2026-12-06, 3rd relaunch of this Exploration) — appended `## I`

This relaunch re-walked sections A–G read-only after two host restarts. **All anchors above still hold at this tip** (spot-verified: `.rulesync/skills/boards/SKILL.md:20-22,52,58,62,174,178,230,342-369,470-476,592,606`; `scripts/provision-board.py:82,93-148,159`; `.rulesync/subagents/agent-card-reconcile.md:50-72,114,117`; `.agents/loops/card-reconcile.md:5,40`; `.rulesync/skills/pipeline-models/SKILL.md:16-17,34-37,43-48`; `.rulesync/skills/pipeline-push-pr/SKILL.md:16,26-36`; `.rulesync/subagents/agent-coord-pr.md:144,348-366`; `agent-dev-pr.md:155-164`; `code-pr.md:261-291`; `agent-dev-deploy-pr.md:135-144`). No source drifted between the rounds. Two additions this round surfaced that §C/§F did not carry:

## I1. Rules-write asymmetry, code-level receipt (confirms §C1/§C3)

`containers/wekan-mcp/wekan_mcp/server.py` read end-to-end: `create_rule` (L1079-1101) POSTs body `{"title","trigger","action"}` — **no `extraActions` leg**; `update_rule` (L1104-1125) PUTs only whichever of `title/trigger/action` were passed — **again no `extraActions`**; `remove_rule` L1127-1133. The checklist extras appear in exactly ONE place, READ-side: `_slim_rule` L161 `"extra_actions": r.get("extraActions")` (feeds `list_rules`/`get_rule`). So the repo's own MCP/REST write surface structurally cannot carry the createCard rule's checklist extras — matching the §C1 "UI wizard or Rules → Import JSON only" documentation, now with a code receipt. The rules REST routes themselves (`GET/POST/PUT/DELETE /api/boards/:id/rules[/:ruleId]`, writes need board **admin** `checkBoardAdmin`) are documented at `skills/wekan-api/references/rest-api-overview.md:341-369`. No rules-**import** REST endpoint is referenced anywhere in-repo (the Import JSON path is documented UI-only: `skills/wekan-board-provision/SKILL.md:99-105,151-162`).

## I2. Live router `/v1/models` shape — peer ids are COMPOUND (feeds §F discovery)

Read-only probe 2026-12-06, `GET https://llama.spencerslab.com/v1/models` (the gpu-ai provider's baseURL): outer-matrix models list with BARE ids (`qwen3.8-27b-q8` status `loaded`, etc.), but every peer lane surfaces as a **compound `peerID/model` id** — `radiance/qwen3.8-flash-next-radiance`, `radiance-long-context/qwen3.8-flash-next-radiance-long-context`, `radiance-q27/qwen3.8-27b-radiance`, `strata/...`, etc. No bare `qwen3.8-flash-next-radiance` entry exists in the listing (the peer hop advertises it via `peers.radiance.models` in `services/gpu/prod/values.yaml:683-692`, and per the D35 ruling comment at :665-682 the engine is expected to ECHO the requested id — but the listing is not the proof and the listing does NOT show the bare form). Consequence for any "discover the served id" procedure the ticket adds: **reading `/v1/models` is not a literal match for a peer-lane id** — the honest-id law (`peers.<x>.models` must equal the engine's `--served-model-name`, `services/gpu/prod/values.yaml:702-706`; the repo's `charts/llama-swap/tests/evidence/*-peers-expected.yaml` evidence files) is the repo-side authority, and the `qwen3.8-flash-next-radiance` route the 2026-11-22 owner ruling rides is exactly the id pair the §F3/F (and `tests/cf178-hop`) defect framing targets.

## I3. On-disk state at note time (for the next reader)

The ticket folder now carries the FULL downstream set: plan `2026-12-06-feat-agent-context-checklists-reconcile-tuning.md` (STATE `plan_status: approved`, wave 1, chunks C01–C08 all `pending`), `DECISIONS.md`, `RESEARCH.md`, `chunks/C01..C08.md`, and the shipped validation suites `tests/cf178-{checklist-law,vocabulary,hop,model-routes,pr-lane,reconcile,loops}/surface.sh` (written by the ticket's Test Writing leg). From here on the chunk files + plan Commands sections are the operative contracts; this EXPLORE.md stays the pre-planning grounding snapshot and is not re-maintained.
