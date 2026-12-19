# EXPLORE.md — AD-314 (chore: research flag at creation + investigations via agent-deploy)

Scout section for AD-314, written by `agent-explore` 2026-12-18. Launch brief note: the
brief named a HANDOFF.md "next to" this file — it does not exist (the feature folder did
not exist at scout time; this file mints it). The launch message carried the full brief
(the two owner directives), so scouting proceeded from it.

Multi-scout shape: `pipeline-conventions`' EXPLORE.md bullet (one named section per ask,
cite never restate).

All paths repo-relative to the worktree root. Line numbers from HEAD at scout time.

---

## Section: AD-314 grounding — Research-label-at-creation and agent-deploy-for-investigations

### Ask 1 — surfaces stating/enforcing the human-owned-labels posture, and every card-creation path

**Generated-surface law first (applies to every file below):** the boards skill, AGENTS.md
and every agent file are rulesync OUTPUT — sources live under `.rulesync/`, generated
mirrors under `.opencode/` (and `AGENTS.md` at root); `.opencode/agents/` and
`.opencode/skills/` are never hand-edited (AGENTS.md Hard rules: "Never hand-edit
generated surfaces… edit the sources in `.rulesync/` … and regenerate"). The mirrors that
matter here: `.opencode/skills/boards/SKILL.md` ← `.rulesync/skills/boards/SKILL.md`;
`AGENTS.md` ← `.rulesync/rules/overview.md`; `.opencode/agents/agent-board.md` and
`.opencode/agents/agent-deploy.md` ← `.rulesync/subagents/agent-board.md` /
`agent-deploy.md`.

#### A. The human-owned-labels posture (directive 1's doctrine tension)

| Surface | Location | Current posture (quote) |
|---|---|---|
| `.rulesync/skills/boards/SKILL.md` (source of the boards skill) | Line 15, **Board facts** label bullet | "Board label **Research** marks a research-only card; matched case-insensitively by name. The agent never creates or mutates labels (human-owned)." |
| same | Line 19, **Board facts** Creation law | "**Creation law**, binding on EVERY card this run creates, not only a follow-up: NEVER call `add_checklist` for one of the standard five" — checklist-only; silent on labels, the natural anchor for a creation-time label carve-out |
| same | Line 63, **Board-side cutover** section | "Agents never mutate board checklists or rule extras — the existing labels-are-human-owned posture extends to checklists" — and names the one sanctioned agent write: "the `/wekan-board-provision` additive apply the owner directs … `Pipeline:` labels, rule pairs and the Provider/`Research: Parallel` label ensures" |
| same | Line 195, **Provider filtering** ask-on-unlabeled leg | "Labels stay human-owned (D17/D19): the agent never creates or mutates them, so the ask ends with the human labeling." |
| same | Line 476, kickoff provider chain | "Labels stay human-owned: an agent never creates, mutates or deletes one." |
| same | Line 724, **Follow-up cards** — Parent-label inheritance | "a follow-up card carries EVERY label of its parent EXCEPT `Research`: the research-only flow shape must not leak onto work cards" |
| same | Line 725, **Follow-up cards** — Mechanics | "when the deployed build carries `set_card_labels` … apply the parent's minus-`Research` label set with one `set_card_labels(board_id, [new card id], add_label_ids=…)` call" — the ONLY place a label-apply call shape already exists; plus its pre-deploy degrade ("list the same labels as a 'labels to apply' line in the card body") |
| same | Line 618, **Research-only cards** trigger | "Trigger: the card's labels include the **Research** board label … The label is the ONLY trigger (D14); the Lifecycle checklist never fires this flow" |
| same | Line 82, **Config constants** | "`RESEARCH_LABEL = Research` — matched case-insensitively." — name-keyed; the constant block's preamble (line 73) pins it copy-verbatim |
| `.rulesync/subagents/agent-board.md` (source; mirror `.opencode/agents/agent-board.md`) | Line 120, body role paragraph | "Mutating calls (moves, comments, write-backs) happen only when your task explicitly asks for them … the AI-Dev board structure stays human-owned. Creating a card follows the boards skill's Creation law (cited, never restated)" |
| `.rulesync/rules/overview.md` (AGENTS.md source) | Lines 215–221, `agent-board` bullet | "runs the four intake gates before a card is submitted and may offer an `agent-explore`/`agent-research` round (its only two subagent rows, offered never auto-launched)" — says nothing about labels; parity-tested (see tests) |
| `charts/wekan/rules/README.md` | Line 85 | "checklists, labels and lists stay human-owned." |
| `skills/wekan-mcp/SKILL.md` | Lines 115–135 (**Creating a card**) | "`create_card` itself adds no checklist" + `WEKAN_CREATE_DEFAULTS_JSON` is a CHECKLIST-only defaults map (`{boardId: {checklist title: [item title, …]}}`, content from `scripts/provision-board.py` `CHECKLIST_SPEC[...]["checked"]`) — no label leg exists in the create defaults env; the label-apply mechanism is `set_card_labels` (lines 87–88: "bulk add/remove labels on ≤500 cards — the route that retires the rules-engine label round-trip") |

#### B. Every card-creation path the directive reaches

1. **agent-board intake** — `.rulesync/subagents/agent-board.md` lines 127–137: gate 2
   ("Offer a research round or an exploration round") and gate 4 ("offer each as now / as a
   follow-up card / later"); delegation law line 133 ("the delegation is `agent-explore` /
   `agent-research` only"). Its boards-skill procedure lives in boards SKILL.md
   **Intake assistant and skill packs (agent-board)** section, line 741 ff (four gates,
   "the gates are the assistant's, not the coord's").
2. **Board-coord follow-up cards** — boards SKILL.md lines 718–728 (see table above):
   the `create_card` → labels → `fixes` edge → checklist sequence.
3. **Reconciler renovate sweep** — boards SKILL.md line 226 (Reconcile loop): "no labels,
   no checklists (Creation law, cited)" — a creation path that explicitly declines labels
   today; the planner must decide whether the directive touches it.
4. **Friction follow-up** — boards SKILL.md line 739: "The **Board facts** Creation law
   governs a friction card as it governs any card this family creates".
5. **Engine/rules artifacts (human-owned applies)** — `scripts/provision-board.py`:
   ensures lists + labels (`Pipeline:` per-list, `PROVIDER_LABELS` lines 83–84,
   `PARALLEL_LABEL = ("Research: Parallel", "orange")` lines 85–90, `RULE_ACTIVITIES =
   ("createCard", "moveCard")` line 91) — the engine ensures NO bare `Research` label and
   its createCard rule actions carry no label attachment. `charts/wekan/rules/
   board-rules-v12.99-*.json`: `checklistItems` extras only, no label actions;
   README lines 22–27 carry the migration order law ("rules reference LABEL ids, not
   names").
6. **`/wekan-board-provision` apply** — boards SKILL.md line 63's sanctioned
   agent-executed apply leg (owner-directed, step-3 contract in
   `skills/wekan-board-provision/`) — the precedent shape for an owner-authorized label
   write.

#### C. Label vocabulary — does any repo file name label ids?

No behavior-bearing repo file names label ids. `ysSmS5` (the Research label) appears only
in: `tests/opencode/card-runner-block.test.ts` lines 287/343/368/376/401/428 (fixture
data for the preload block), archived `STATE.json` card snapshots under
`.agents/plans/2026/*/…/STATE.json`, and old plan/chunk docs (cf-75, cf-96). The doctrine
is name-keyed everywhere: boards SKILL `RESEARCH_LABEL` matched case-insensitively
(line 82), and the claim-time board block carries a runtime label name→id map rendered by
the card-runner plugin (`.opencode/plugin/card-runner/detect-render.ts` lines 89–119,
`label_ids` + labels map). A creation-time `set_card_labels` call would resolve the id
from the preload block / `get_board` at runtime, never from a repo constant.

### Ask 2 — agent-deploy duty surfaces (directive 2's role-description fan)

Current duties (no surface today says "collect and report investigation issues" — the
directive adds a third duty to this fan):

| Surface | Location | Current posture (quote) |
|---|---|---|
| `.rulesync/subagents/agent-deploy.md` (source; mirror `.opencode/agents/agent-deploy.md`) | Frontmatter line 5 (description) | "one agent, two duties (both launch shapes live in pipeline-role-coord) … cf-90 shipped the deploy definition only — this definition-only posture stands until first fire" |
| same | Permission block | `edit` `*` allow with `tests/**` deny; `.rulesync/**` ask; `subagent` `*` deny; skill denies for every `pipeline-role-*` except (implicitly) deploy/push/conventions; `question` allow |
| same | Body `## Skills` (line 463) | MUST-load set includes `/pipeline-role-deploy`, `/pipeline-push-pr`, `/pipeline-conventions` |
| `.rulesync/skills/pipeline-role-deploy/SKILL.md` (contract home, 51 lines) | Line 12 intro; sections `## The watch-and-report duty` (16), `## Expect the initial deployment to be broken` (20), `## The loop, per identified issue` (24, step 5 line 30 = route-back NEEDS_INFO with a research ask), `## Hand-back` (32), `## One agent, two duties` (36), `## Catch-up duty` (40), `## Hard rules` (44) | "You are the deploy carrier — one agent, two duties (the AD-296 collapse retired the pair)." |
| `.rulesync/skills/pipeline-role-coord/SKILL.md` | Line 29, step 8b | "**Deployment-stage hook — the `-local` checked-Deployment fixer** … launch `agent-deploy` … its contract is `pipeline-role-deploy`." |
| same | Line 32, step 10 | "**`-pr` → launch the deploy watcher** — the single deploy surface on this lane … launch `agent-deploy` after the step-9 report … bounded watch, hand back verified-complete or 'PR open, merge human-owned'" — also the reconcile-conflict catch-up launch shape |
| same | Lines 63–65, `## Research` section | "Run one `agent-research` session PER distinct research ask … findings into the shared `RESEARCH.md`" — today the coord's research loop routes to `agent-research`/`agent-explore`, never agent-deploy; directive 2 inserts there |
| same | Line 107, launch roster | "`agent-deploy` (the deploy carrier your widened roster grants — the `-local` step-8b checked-Deployment fixer and the step-10 deploy watcher on every `-pr` run)" |
| `.rulesync/rules/overview.md` (AGENTS.md source) | Lines 163–171 (agent-* bullet, deploy carrier) | "the deploy carrier `agent-deploy` (push + ticket-branch force-push, never main/dev) ships as DEFINITION ONLY (cf-90) … on `-pr` runs the coordinator launches `agent-deploy` as a watch-and-report deploy watcher at `pipeline-role-coord` step 10" |
| same | Line 269 (committers roster) | "its committers are coord (bookkeeping), `agent-dev`, `agent-test` and `agent-deploy`" |
| `.rulesync/skills/boards/SKILL.md` | Line 46, Stage map `Deployment` row | "the coord launches its OWN `agent-deploy` deploy watcher at `pipeline-role-coord` step 10 on EVERY `-pr` run … a watcher that cannot name a real fix ROUTES BACK to the coordinator with a research ask rather than guessing (`pipeline-role-deploy`'s loop)" |
| same | Line 267, Reconcile loop deploy-followup row | "the reconciler spawns no deploy session — when a spawned coord's run reaches its step-9 report it launches its OWN `agent-deploy` deploy watcher per `pipeline-role-coord` step 10" |

### Validations the plan must keep green (tests pinning these files)

- `tests/agent-board/surface.sh` — B1–B7 over `.rulesync/subagents/agent-board.md`,
  `.opencode/agents/agent-board.md`, boards SKILL, `.rulesync/rules/overview.md`; B7 =
  AGENTS.md bullet parity — touches agent-board/overview edits.
- `tests/boards-deps/surface.sh` — windowed greps over boards SKILL.md SOURCE: dependency
  gate, preload consumer, Follow-up cards label/lineage updates (`set_card_labels` +
  degrade) — the follow-up label wording sits under this pin.
- `tests/agent-board-coord/gate.sh` t19 (lines 1737–1738) — pins `RESEARCH_LABEL =
  Research` present in boards source AND mirror (byte-compare against base).
- `tests/cf194/c04-boards-size.sh` (line 167) — pins boards SKILL section headings
  including "## Research-only cards — iterative loop".
- `tests/cf96-coord/surface.sh` (lines 136–148) — pins `pipeline-role-coord` Research
  section facts (one `agent-research` per ask, SAME `RESEARCH.md`, parallel ceiling 4,
  and a negative bar against the retired serial sentence).
- `tests/agent-deploy/surface.sh` — t1–t8: agent-deploy permission parity with agent-dev
  modulo the push tail, role-skill pins, the two launch shapes, coord roster
  launchability, catch-up duty — every agent-deploy duty/permission edit must stay
  consistent with these arms.
- `tests/agent-perms/surface.sh` (DEPLOY_SRC/DEPLOY_GEN at lines 217–218) — permission
  block rows and generated-mirror honesty across agent sources.
- `tests/wekan-board-provision/surface.sh` — pins `scripts/provision-board.py`'s recorded
  action set, including "1 Research: Parallel ensure since the cf-96 C08 spec grew"
  (header lines 59–60); any engine label-ensure change re-pins through the test owner.
- `tests/agent-board-coord/rulesync-surface.sh` — rulesync mirror/source consistency
  (c1–c26, needs `CHUNK_BASE`): every `.rulesync/` source edit must regenerate its
  mirrors in the same commit.
- `tests/opencode/card-runner-block.test.ts` — holds `ysSmS5` fixtures only; unaffected
  unless the preload block's shape changes.

### Gotchas for the planner

- `agent-board`'s `edit` is denied outside `charts/wekan/rules/**` (agent-board.md line
  120) — a creation-time label write goes through `dev-boards` MCP (`set_card_labels`),
  not repo files, so the directive's agent-side cost is prose, not grants; verify the
  `set_card_labels` availability probe/degrade law (boards SKILL line 725) is the shape
  to reuse, since the deployed-build pin may not carry the tool.
- The Research label is the D14 sole trigger of the research-only loop (boards SKILL line
  618) and is deliberately EXCLUDED from follow-up inheritance (line 724) — a
  creation-time Research write on research-directed cards must not fight the minus-Research
  inheritance rule on follow-ups.
- Directive 2 collides with existing "one agent, two duties (the AD-296 collapse retired
  the pair)" wording in agent-deploy.md's frontmatter and pipeline-role-deploy line 12 /
  section 36 — a third duty means rewording both, and `pipeline-role-coord` line 107's
  roster parenthetical enumerates exactly two launch shapes.
- `agent-deploy`'s frontmatter denies the `pipeline-role-research` skill and all
  `subagent` launches; an investigation-collect duty stays within its existing grants
  (edit `*`, readonly MCP tiers) but any new duty wording must not imply spawns.