# AD-178 · Ask-coverage — every line of the card description, accounted for

Six ask-clusters, each with the chunk that carries it, the file that ships it, or the
dossier entry it became. Nothing in `CARD.yaml`'s description is unaccounted: the two
verdicts are **already true / not a defect**, four rulings **reversed a standing
decision**, and one fact is **still outstanding** (below, at the top, because it gates the
PR step).

**Outstanding, not decided: the Forgejo create-route probe.** Which PR-create route this
instance actually accepts is still unknown, because the probe is an owner act
(`OWNER-ESCALATIONS.md` item 2). Route 1 — `git push -u origin <branch> -o title=…` — is
the only route an agent could ever use and the only one that needs no token in a shell, and
**it remains unprobed on this instance**; Route 2 (the pinned `api/v1/…/pulls` call) is
unreachable by an agent under ruling 10 because shell state does not survive between tool
calls. So: nobody can yet say Route 1 works here. The owner's probe result decides whether
the `-pr` family has a PR path at all, and it must be recorded on the card either way.

## The six ask-clusters

| # | the ask, in the card's words | disposition | chunk | where it landed |
|---|---|---|---|---|
| **ASK-1** | *"state explicitly: when creating a card on the AI-Dev board the agent **never** calls the checklist-add verb for the standard sets — the board's `createCard` rule provisions all five automatically… Only hand-add a checklist if the user explicitly asks for a NON-standard one"* | **SHIPPED** — the law is written once at its authority and cited everywhere else | **C01** (law), **C02** (consumers) | `.rulesync/skills/boards/SKILL.md` Board facts five-checklists bullet (the single authority, P2 at L458), its `.opencode` mirror, `skills/wekan-mcp/SKILL.md` card-creation guidance, `pipeline-kickoff`; pinned by `tests/cf178-checklist-law/surface.sh` L1–L6 |
| **ASK-2** | *"Never tick checklist items unless the user explicitly requested that choice… Remove the current instruction to pass `default_checked` (Model(s) → Qwen Dense) on agent-created cards"* | **SHIPPED** — second law in the same bullet; the `default_checked` convenience default is gone from the kickoff path (a blank Model(s) already routes from the standard default **without mutating the card**) | **C01** | same Board facts bullet (law 2 + the no-`default_checked` sentence, in the bullet's own lead-in so the window test sees it), `.rulesync/skills/pipeline-kickoff/SKILL.md`; L1's window rejects a copy stripped of either law |
| **ASK-3** | *"Record why prevention is the only clean path: duplicated checklists cannot be deleted via `dev-boards` (no `delete_checklist` tool; item-deletes leave empty ghosts)"* | **SHIPPED as an agent-scoped fact**, not a platform claim (P1 at L456) — and the missing verb became a **load-bearing card** | **C01**, → **card B** | the same bullet's reason clause; `FOLLOW-UP-CARD-B-delete-checklist.md`; `OWNER-ESCALATIONS.md` item 5 (the four ghosts stay until B ships, ruling 19) |
| **ASK-4** | *"the lifecycle list is missing explicit Pre Plan Research and Post Plan Research… can you facilitate adding those to the auto gen rules? I'd like to create a forgejo pipeline that takes the file you create for the rules and, when it changes, adds the rule… Is that possible? Or do I have to go through the UI…? It should also drop the Human In the Loop and Follow up Cards items"* | **VOCABULARY SHIPPED; the "CI applies the rule" answer is NO — and that answer is the deliverable.** Multi-action rules are readable over REST but have **no write path** (`POST` takes only `{title, trigger, action}`; `extraActionIds` are not settable — D9b(1)), so a pipeline that applies the artifact cannot exist today. Three routes are recorded with their owners: DDP write leg (**card A**), upstream `extraActions` (**card C**, whose landing *retires* card A), read-only drift **alert** (**card D**, ruling 11). | **C02** (vocabulary + artifact), **C04** (git-as-record), → **cards A/C/D** | `boards` Stage map at the live **12/9** generation (`Kickoff (rename + worktree)`, `Exploration`, `Agent Decides Research`, `Pre Plan Research`, `Planning`, `Post Plan Research`, `Test Writing`, `Chunk Development`, `Chunk Review`, `Final Review`, `Deployment`, `Single Session`), six consumer homes byte-identical; `board-rules-v12.99-research-rounds.json`; `tests/cf178-vocabulary/surface.sh` 12 ok |
| **ASK-5** | *"a related follow up card… that investigates and adds/fixes a rule to autocheck items. I think it's possible now, but do research it first… If it's not doable, let me know rather than working around"* | **ANSWERED: not doable, with the reason and the exit ramp — and no workaround was improvised.** Rule-native auto-tick is impossible on **any released WeKan**: the `checkListId` typo sits in the rule engine's **execution** path (`rulesHelper.js` L1075/L1086 + `storedRulePlans.js` L1747, re-verified at `main@45a5e973eb`), so a `checkItem` extra is stored perfectly and fires as a silent no-op. Writing extras by hand-rolled DDP would buy **vocabulary** automation, never ticking. | **C08** (ruling 1: create them) | `FOLLOW-UP-CARD-A-ddp-rule-writes.md` (first paragraph carries the caveat), `FOLLOW-UP-CARD-C-upstream-filings.md` (the three-token fix that is the *only* thing that changes the verdict, with the searched-and-empty evidence quoted), `RESEARCH.md` §R1/§R3 |
| **ASK-6** | *"how the reconcile agent should work: keep track of the pipelines being worked and count… find and start a new card (from a currently worked pipeline)… the current model being used… if a card has no model information checked, then the current model should be used… I may have 5 pipelines, but only 3 can run at a time… any time a PR is created, it should be included as a link in the message… pull some or all of the pipeline logic out of the coord and into the reconcile agent… ensure all `-pr` variants have permissions to git commit and push branches… verify it can create and update PRs in forgejo… the reconcile agent uses the wrong format for `opencode api` get calls… `preload_board` and `get_card_details` are the desired tools"* | **SPLIT, and all parts answered.** Cap: a **WeKan read**, not a context constant (ruling 14) — one `Pipeline Control` card, `pipeline_cap`, `1–10` clamp, default 1, fail-open; pickup filter + stickiness (running set first, ruling 15 at L61); model duty = pass no model (inheritance is OpenCode's documented default, so it cannot drift); always-link on every PR mention; coord→reconcile moved **cap + model duty + spawn contract only** (ruling 16 — claim/kickoff/chunk loop stay in the coord); the PR route is **built but unprobed** (top of this file); the `opencode api` ask was **already true** (D9d). | **C03, C04, C05, C06, C07**, → **control card** | `.rulesync/skills/boards/SKILL.md` L196-202 (cap law, read law, defaults/clamp/fail-open, running set), `services/gpu/prod/values.yaml` (C03 makes the advertised `radiance` id the id that serves — the model duty is worthless on a dishonest hop, D35 retired the bad hop instead), `.rulesync/skills/pipeline-models/SKILL.md` (routes, not ids), `.rulesync/skills/pipeline-push-pr/SKILL.md` (the two routes, USER-OWNED block, always-link), `.agents/loops/card-reconcile.md` + `pipeline-worker.md` (retired `enabled: false`), `CONTROL-CARD-pipeline-cap.md`; tests `cf178-reconcile`, `cf178-model-routes`, `cf178-hop`, `cf178-loops`, `cf178-pr-lane` |

## The two "already true / not a defect" findings

Reporting these as findings, rather than manufacturing fixes for them, was an explicit
instruction (D9b: *"if it's not doable, let me know rather than working around"*).

- **D9d — the quoted `opencode api` form is already un-quoted, and mechanically so.**
  Exploration area D found the loop and reconciler text already spelling `opencode api`
  without quotes, and the reconciler's prefix-matched shell grants **deny the quoted form by
  construction**. The durable deliverable was a short explicit note plus naming
  `preload_board` / `get_card_details` as the preferred board reads — which C06 shipped in
  the boards text — not a repair of a live defect. **No defect, no patch.**
- **D9e — the `-pr` push ask was already satisfied.** All five `-pr` variants already push
  branches; explore area E verified it. What *looked* like a gap — `agent-dev-deploy-pr`
  cannot commit — was **cf-76 D7 by design**, and the owner **reversed it** (ruling 9), which
  C05 shipped in place: that variant's `git add` / `git commit` flipped deny→allow, list
  order preserved, `push main` and every force spelling still denied, and the plain twin
  still keeps its deny with the asymmetry stated in prose on both trees. **A ruling change,
  not a permission gap.**

## The four ruling reversals, so the card can be ticked off against them

| ruling | what the owner reversed | where it is recorded | what shipped |
|---|---|---|---|
| **2** | cf-124's retirement of `Pre Plan Research` + `Post Plan Research` — reinstated by owner authority, which re-grows the Lifecycle vocabulary and forces the suites to re-pin | Round-1 rulings table row 2 (DECISIONS.md L49); `boards` Transition section keeps cf-124's reasoning beside the reinstatement | C02: both names live in the 12-name Stage map and all six consumer homes |
| **3** | the 13-name mirror's Lifecycle half — `Human in the Loop` and `Follow-up cards created` dropped as Lifecycle **stage names** (12 → 10, then back to 12 with ruling 2's pair re-added). The **HITL mirror checklist stays** (it supplies stop points); `Follow-up cards created` as a stage **bit** dies, so follow-up creation is description/directive-driven | Round-1 rulings table row 3 (DECISIONS.md L50) | C02 vocabulary + C08's existence (ruling 1 created these cards without that bit) |
| **9** | cf-76 D7's deny of commit rights for `agent-dev-deploy-pr` — *"owner ruling supersedes the design-time deny"* | Round-1 rulings table row 9 (DECISIONS.md L55); D9e's note that this was a ruling question, not a missing grant | C05 (`0045aa0d7`), the two `-pr` deploy twins' permission lists, with the asymmetry written down on both trees |
| **14** | the plan's own **P6** — a cap constant in the agent's context. Rejected outright: *"Cap must be dynamic, NOT in context — filesystem or WeKan"* | Round-1 rulings table row 14 (DECISIONS.md L60); **P19 (DECISIONS.md, `## Rework after ruling round 1` section)** supersedes **P6**; the `boards` text keeps the rejected-alternatives list so the ruling is not re-opened | C06: the `Pipeline Control` card read on a spawn decision, `PIPELINE_CAP_DEFAULT = 1` as the only number the context carries, clamp `1–10`, never a silent `0`, fail-open to `all-active` |

## Anything in the description not covered above

- **"Include a note that any time a PR is created, it should be included as a link in the
  message to the user"** → C06's always-link rule in `boards` + `pipeline-push-pr`
  (full URL, never a bare number).
- **"Do an explore round to see how much we'd need to change"** → `EXPLORE.md` (areas A–E),
  which is what produced D9d/D9e and the ruling questions in the first place.
- **Services scope**: the card's Services checklist ticks only `agent context`, so the only
  GitOps file this ticket touched is `services/gpu/prod/values.yaml`, and that because the
  owner **added** it (ruling 4). The `Pipeline:` pickup filter and the `Pipeline Control`
  card are doctrine in the **`boards` skill only** — `.rulesync/skills/boards/SKILL.md`
  L133–L152 (pickup step 4b) and L196–L202 (cap, read law, default/clamp/fail-open), owned
  by C02/C06. Measured in this fix round, `Pipeline Control`, `pipeline_cap`, `Pipelines`
  and `pickup filter` have **zero** occurrences in `.rulesync/rules/overview.md` and
  `AGENTS.md`. The no-new-`AGENTS.md`-line conclusion still holds, and for the rule's own
  reason: that file's currency duty is "when a task uses a skill or MCP server not listed
  above, add a line", and this run adds no MCP server, no skill and no `scripts/` file.
- **`Final Review`** is the card's single HITL stop point and is the one `Human in the Loop`
  item checked; `Deployment` is unchecked, which is exactly why push/PR/scheduler legs are
  the owner's (`OWNER-ESCALATIONS.md` items 1–3).
