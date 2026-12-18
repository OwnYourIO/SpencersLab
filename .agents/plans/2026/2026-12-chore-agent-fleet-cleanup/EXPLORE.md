# EXPLORE.md — AD-296 Agent fleet cleanup + WeKan board cleanup

Scout grounding for card rak7Mm35zi24KmY6j (16-section brief A-P). Read-only
recon of the repo worktree `ad-296-chore-agent-fleet-cleanup` plus the
machine-local OpenCode config. Every fact below was read from the named file;
line numbers are from this worktree's checkout.

## A — machine-local `~/.config/opencode/opencode.json` agents block

- Path: `~/.config/opencode/opencode.json` (222 KB, **JSONC** — leading `//`
  comments; plain `json.load` fails, a comment-stripping parse is required).
  Machine-local, NOT version-controlled; several `.bak-*` siblings beside it.
- The fleet key is **`agents`** (not `agent`): **18 ids**, not the 19 the brief
  names — a discrepancy to record, not resolve. Ids: `0-pipeline`,
  `1-feature-generation`, `2-dependency-map`, `3-plan`, `4-tdd`,
  `5-write-code`, `6-review`, `7a-docs-user`, `7b-docs-dev` (all `mode: all`);
  `pipeline` (primary); `dependency-mapper`, `docs-dev`, `docs-user`,
  `feature-generation`, `planning`, `review`, `tdd`, `write-code` (subagent).
- `~/.config/opencode/agents/` exists but is EMPTY. Project-side
  `.opencode/opencode.jsonc` carries `default_agent: "plan"` (line 2661) and
  skills paths `./.agents/skills`, `skills/` (lines 2662-2665) — no `agents`
  block there. Owner-owned file: RECORD ONLY, no agent edits it (AGENTS.md
  cf-205 C15 pattern).

## B — standalone fleet sources + generated twins

- Sources: `.rulesync/subagents/` — 24 files. Standalone fleet: `ask.md`,
  `planner.md`, `review.md`, `debug.md`, `code.md`, `code-pr.md`,
  `dev-local.md`, `dev-pr.md`. The other 16 are the `agent-*` pipeline family.
- Generated twins: `.opencode/agents/` mirrors all 24 (smaller bytes —
  rulesync strips/normalizes frontmatter). Never hand-edit the mirrors.
- Twins-law homes: `agent-dev-pr.md:69` ("Twin law: this row is identical to
  agent-dev-local.md and must move with it in one commit"),
  `agent-coord-pr.md:422` / `agent-board-coord-pr.md:422` (push-capable twin
  comment), `pipeline-role-coord/SKILL.md:77` (Twin convention paragraph —
  four coord variants, no byte-identical twins since Q-A), AGENTS.md ("the
  remaining `-local`↔`-pr` pairs move shared rows in one commit — their
  in-source Twin-law comments are the survivors"), `code-pr.md:6` (standalone
  twin description).

## C — dev/deploy sources, coord rosters, commands, shape tests

- Sources: `.rulesync/subagents/agent-dev-local.md` (8.5K), `agent-dev-pr.md`
  (10K), `agent-dev-deploy.md` (7.7K), `agent-dev-deploy-pr.md` (9.7K). The
  deploy pair is DEFINITION-ONLY (cf-90; pinned by
  `tests/agent-dev-deploy/surface.sh` t5).
- `## Callable subagents` rosters: sources at `agent-coord-local.md:467`,
  `agent-coord-pr.md:499`, `agent-board-coord-local.md:501`,
  `agent-board-coord-pr.md:533`; generated mirrors at `:394/:420/:416/:442`.
  Each roster = exactly the file's `subagent` allow rows; rosters name
  explore/research/plan/test/dev-variant/review/code(-pr)/deploy-variant.
- Commands: `.rulesync/commands/` — 9 files: `pipeline.md`, `pipeline-pr.md`
  (pins `agent: agent-coord-pr`), `pipeline-resume.md`,
  `pipeline-resume-pr.md`, `pipeline-boards.md`, `pipeline-boards-pr.md`,
  `pipeline-boards-hourly.md`, `wekan-board-context.md`,
  `wekan-board-provision.md`. Generated twins under `.opencode/commands/`.
- Shape-pinning tests (search `tests/` for agent-shape assertions):
  `tests/agent-dev-deploy/surface.sh` (t1-t6: permission-block parity with
  dev baselines, role-skill pins, coord hook, definition-only posture, roster
  launchability), `tests/agent-perms/surface.sh` (A11 git rows + push policy,
  A12 four-family git-block order + roster dev slot, A13 rename sweep),
  `tests/cf251-pr-endstate/surface.sh`, `tests/cf178-pr-lane/surface.sh`,
  `tests/cf178-model-routes/surface.sh`, `tests/agent-narratives/surface.sh`,
  `tests/cf197-permissions-audit/surface.sh`, `tests/cf96-lifecycle/surface.sh`,
  `tests/cf96-siblings/surface.sh`, `tests/coord-inwork/surface.sh`,
  `tests/agent-board-coord/{gate,agents-md,rulesync-surface}.sh`.
- Twins law for the dev/deploy pair is stated at `agent-dev-pr.md:69` and
  `agent-dev-pr.md:161` ("-local twin stays deny, cf-76 D7 intact there").

## D — role contract skills (dev/test/review/deploy)

- Homes: `.opencode/skills/pipeline-role-{dev,test,review,deploy}/SKILL.md`
  (generated; sources `.rulesync/skills/…` — edit sources, regenerate).
- Frontmatter MUST-load pins: `pipeline-role-dev` ("MUST-loaded by
  agent-dev-local and agent-dev-pr"), `pipeline-role-test` ("MUST-loaded by
  agent-test"), `pipeline-role-review` ("MUST-loaded by agent-review"),
  `pipeline-role-deploy` ("MUST-loaded by agent-dev-deploy" + the -pr pair).
- Agent-source `## Skills` MUST-load lists: dev pair = `/helm-bjw-s-chart`,
  `/gitops-workflows`, `/helm-chart-creation`, `/executing-plans`,
  `/pipeline-conventions`, `/pipeline-role-dev` (+ `/pipeline-push-pr` on the
  -pr twin); agent-test = `/pipeline-conventions`, `/pipeline-role-test`;
  deploy pair = dev list with `/pipeline-role-deploy` (+ `/pipeline-push-pr`
  on -pr). `pipeline-role-deploy:17` owns the two launch shapes (step-10
  watcher vs step-8b fixer).

## E — coord triage/research/Always-link, plan role, boards protocol, agent bodies

- `pipeline-role-coord/SKILL.md` (90 lines): `## Question triage` (lines
  51-61) — the 5-rung ladder (research → placeholder → reversible → planner
  consult → user), single authority D2/D3, cited by `pipeline-gates`, `boards`
  and coord bodies; every considered question records to `QUESTIONS.md`.
  `## Research` (63-65) — one `agent-research` per ask, shared `RESEARCH.md`,
  serial unless `Max sessions` > 1 + independent asks; `Research: Parallel`
  label retired prose-side (cf-259 Q17/D24), `PARALLEL_LABEL` constant stays.
  Always-link = Hard rule line 89 (names the homes, never restates literals).
- `pipeline-role-plan/SKILL.md`: `## Process` steps 1-9; step 9 consolidated
  input list cites the boards Batched question protocol.
- `boards/SKILL.md`: `## Batched question protocol` (line 760), Always-link
  rule (line 297), `## Launch prompt to agent-plan` (line 779).
- Agent bodies `agent-plan.md` / `agent-research.md` / `agent-explore.md`
  (sources `.rulesync/subagents/`): uniform structure — frontmatter
  (`targets`, `name`, `description`, `opencode.{mode,color,permissions}`),
  AGENTS.md line, `## Skills` MUST-load list, `## Compaction & fresh-start`.
  MUST-loads: plan = `/helm-bjw-s-chart /gitops-workflows /helm-chart-creation
  /writing-plans /pipeline-conventions /pipeline-role-plan`; research =
  `/storm /pipeline-conventions /pipeline-role-research`; explore =
  `/pipeline-conventions` (its role contract is the launch message itself).
- VOCABULARY GAP: the brief's "effort variants" is not a lane vocabulary in
  `pipeline-models` — the lane grammar is `route:<role>[-<tier>]` (11 bases:
  coord, explore, research, plan, test, code, dev, review, deploy, debug +
  review-chunk; variants -low/-high/-urgent/-interactive/-hard/-easy;
  SKILL.md:22-40). "effort variant" exists only as the client-side parameter
  concept (SKILL.md:275, Q9/Q13), and the BOARD's `Effort: <role>` cells carry
  `EFFORT_OPTIONS` (Default/Easy/Hard/Low/High/Urgent/Interactive/Skip) —
  three distinct vocabularies; do not conflate.

## F — Git sole-committer law, coord-pr command, committer tests

- Authority: `pipeline-role-coord/SKILL.md` `## Git` (lines 71-77) — sole
  committer on `-local`; `-pr` lane's committers are coord + `agent-dev-pr` +
  `agent-dev-deploy-pr` (cf-178 ruling 9); `Card: AD-<cardNumber> <slug>`
  trailer law via `git interpret-trailers --trailer` (R5 layer-2 join);
  zero-commit form when `Kickoff (rename + worktree)` unchecked; Twin
  convention paragraph (77).
- Command text: `.rulesync/commands/pipeline-pr.md` — frontmatter
  `agent: agent-coord-pr`, STATE.json dump snippet, resume-vs-phase-1 branch.
- Surface tests pinning committer law: `tests/agent-perms/surface.sh` (A11),
  `tests/cf96-coord/surface.sh`, `tests/cf194/c01-baseline.sh`,
  `tests/kickoff-branch/surface.sh`, `tests/cf251-pr-endstate/surface.sh`,
  `tests/cf178-pr-lane/surface.sh`, `tests/agent-board-coord/rulesync-surface.sh`.

## G — new-agent precedent, global-renovate, loops

- Precedent structure for a NEW agent source: `.rulesync/subagents/agent-review.md`
  is the cleanest template (frontmatter shape above; permissions as ordered
  rows, last-match-wins; `## Skills` MUST-load list; `## Compaction &
  fresh-start`). Regenerate via `rulesync generate` after editing.
- `global-renovate` usage: `skills/dependency-management/SKILL.md` — MCP row
  at line 134 (`validate_config`, `test_package_rules`, `resolve_config`,
  `dry_run`), execute-runtime `configContent` transfer friction at line 192.
- Nightly scheduled loops: `.agents/loops/` holds exactly two files —
  `card-reconcile.md` (the walker, `agent-card-reconcile`, hourly
  `0 * * * *`) and `pipeline-worker.md` (RETIRED, `enabled: false`, dated
  history, never re-enabled without owner ruling). Scheduler toggles are
  owner-owned.

## H — agent-board + skill packs

- `.rulesync/subagents/agent-board.md`: primary mode, `dev-boards*` is the
  ONLY MCP grant (no admin-global-wekan fallback; hyphen spelling law), shell
  denied except one `ls *` row, edit/subagent denied, tracked
  `charts/wekan/rules/**` file-maintenance grant. MUST-loads: `/wekan-mcp`,
  `/boards`; `/wekan-api` on demand only.
- Skill-pack dirs (all verified present except one):
  - `.agents/skills/`: ha-mcp-tools, ha-mcp-gotchas (and the other ha-mcp-*),
    grafana, helm-bjw-s-chart, k8s-troubleshooter, prometheus, loki, traefik,
    argocd-advanced, brainstorming, storm, writing-skills.
  - `skills/` (self-written): seaweedfs-debug, container-creation,
    helm-chart-creation.
  - `.opencode/skills/agents-sync` + `.rulesync/skills/agents-sync`.
  - **labeled-features is NOT in this repo** — it lives at
    `/home/coder/Home-Assistant-Label-based-Features/skills/labeled-features`
    (different project; reachable via global skill paths, not this repo's
    skills config).

## I — wekan-mcp tool surface + card-runner

- `containers/wekan-mcp/wekan_mcp/server.py` (~2400 lines): ~60 tools —
  boards/lists/swimlanes/cards/comments/checklists/rules/custom-fields/
  members/labels/dependencies/preload/activities/whoami, create/update/move/
  archive/unarchive card+list+swimlane+label+rule+custom-field. **No
  attachment upload/download tool exists**; every export path passes
  `attachments=false` (lines 278, 332, 437, 2037, 2109 — "base64 file
  payloads are a must-skip"). Attachments cannot surface through this server
  today.
- `.opencode/plugin/card-runner/` (hand-managed, 18 `.ts` files):
  `core.ts` owns the `.pipeline/` surface — `RUNTIME_DIR=".pipeline"`,
  `config.json` keys (forwardCap, questionWindowMs=900000,
  questionDedupeWindowMs=30000, haNotify, forge, clockJumpToleranceMs,
  reconcileByteCap=16384); `BOARD_DEFAULTS` (boardTitle AI-Dev, boardSlug
  ai-dev, **boardId: null default**, swimlaneTitle "In Process",
  timeoutListTitle "Timeout", baseUrl https://wekan.spencerslab.com);
  `FORGE_DEFAULTS` (enabled true, https://git.spencerslab.com,
  CuratedForest/SpencersLab). Plugin-owned: agents never read/write `.pipeline/`.
- `reconcile.ts:577` composes `cardLink` = `${boardBaseUrl}/b/${boardId}/${boardSlug}/${cardId}`,
  null when boardId null (line 657 logs the degrade); precomputed per-row
  `{cardId, run, cardLink, branch, remote, prUrl, location}` (also documented
  in `registry.ts:379`'s `pipeline_reconcile_state` description).

## J — provision engine, rules artifacts, cardLink constant

- `scripts/provision-board.py` (732 lines): `BUCKET_PREFIX="Bucket: "` (:72),
  `PARALLEL_LABEL=("Research: Parallel","orange")` (:84), `CHECKLIST_SPEC`
  (:137 — Services 19 items tail `CuratedForest.com`, Type 7, Model(s) 4,
  Lifecycle 12 = `LIFECYCLE_ITEMS`, HITL 11 = `LIFECYCLE_ITEMS[1:]`),
  `CUSTOM_FIELD_SPEC` (:230 — Difficulty + nine `Effort: <role>` cells over
  `EFFORT_ROLES` (coord, explore, research, plan, test, code, review-chunk,
  review, deploy) + Interactive + Max sessions + Provider), `EFFORT_OPTIONS`
  (:220), `RULES_ARTIFACT` =
  `charts/wekan/rules/board-rules-v12.99-research-rounds.json`. Checklist
  extras are UI/Import-JSON-only (engine prints runbook entries, never
  applicable actions; UNVERIFIABLE note law).
- `charts/wekan/rules/`: `README.md` + exactly two artifacts —
  `board-rules-v12.99-kickoff-merge.json`, `board-rules-v12.99-research-rounds.json`.
  NOTE: the boards skill's Transition section names `board-rules-v12.78-kickoff-merge.json`,
  `v12.65-dense` and `v12.65` as "applied history" — those files are NOT
  tracked in the repo (stale references; only the two v12.99 files exist).
- `Bucket: *` label usage is repo-side only: the provision engine ensures one
  `Bucket: <list>` label + createCard/moveCard rule pair per Planning list;
  no other repo surface reads them (live-board reads out of scout scope).
- boards cardLink Config constant: `boards/SKILL.md` `## Config constants`
  (line 106 — SESSION_URL_BASE two-leg resolution, RESEARCH_LABEL, BOARD_KEY=AD)
  plus the Always-link rule (line 297) owning the canonical cardLink form.

## K — git floors, model-read, role-skill denies, trailer law

- Floors DIFFER by carrier:
  - `code.md` / `code-pr.md`: the wide floor — allow status/log/diff/add/
    commit/checkout/switch/branch/update-ref/symbolic-ref + branch
    -f/--force/-d/-D denies with `-local`/`-pr` push asymmetry. **The gap the
    brief names is here**: `code.md:96-97` comment — "`-B/-C/-c` and `--move`
    on main are allow here; `-C`/`-c` are deny on the coord family". The coord
    family denies them explicitly (`agent-coord-pr.md:279-300`: branch
    -c/-C on main, 8 rows).
  - `agent-dev-local.md` (:138-157): allow status/diff/log; DENY add/commit/
    push (cf-76 D7). `agent-dev-pr.md` (:139-175): allow status/diff/log/
    credential fill/add/commit/push; deny `git push*main*`. `agent-dev-deploy.md`
    mirrors dev-local (deny add/commit/push); `agent-dev-deploy-pr.md` mirrors
    dev-pr. The dev/deploy family carries NO explicit `branch -B/-C/--move`
    rows — those fall to the `shell * ask` row (ask-as-deny unattended).
  - Standalone `dev-local.md` / `dev-pr.md`: same minimal shape as their
    agent-* twins (dev-pr adds push + push*main* deny).
- Model-read law: only the four coord sources reference `pipeline-models`
  (model tiers are set at launch; dev agents never re-derive).
- Coord's blanket role-skill deny: `agent-coord-*.md` lines 30-45 — six deny
  rows (`pipeline-role-plan/research/test/dev/review/deploy`) + body prose at
  :495.
- `Card:` trailer law has exactly ONE home: `pipeline-role-coord/SKILL.md`
  `## Git` (line 73). No agent source restates it.

## L — branch/commit convention mentions in bodies

- Authority: `pipeline-role-coord` `## Git` (above). Body-level mentions:
  `agent-dev-pr.md:159-165` (commit-own-work comment, owner ruling
  2026-12-04 superseding cf-76 D7 on the -pr lane), `code.md:87-101,249-267`
  and `code-pr.md:87-114,262-267` (git write surface + push asymmetry
  comments), `agent-coord-{local,pr}.md:422` twin push comments. AGENTS.md
  Hard rules are the repo-level law. The standalone dev pair defers to
  `role-dev` skill.

## M — review surfaces

- `agent-review` source: `.rulesync/subagents/agent-review.md` — edit `*`
  denied (plans allowed), read/glob/grep/skill/question allowed, subagent
  denied, `shell *` ask + git status/log/diff/show + ls + helm lint/template
  allows; MUST-loads `/helm-bjw-s-chart /gitops-workflows /helm-chart-creation
  /pipeline-conventions /pipeline-role-review` + top-5 evaluation + 3 dynamic.
- Review wording: `boards/SKILL.md` Stage map rows `Chunk Review` (per-chunk
  fresh-session review; unchecked = SKIPPED end to end, OQ15) and `Final
  Review` (whole-plan, planning-tier model); `pipeline-gates/SKILL.md:15-17`
  (3-round retry cap; `validation_at_fault` silent routing to test_session);
  `pipeline-models` route:review* rows (11-base grammar includes review and
  review-chunk).
- Board field: `Effort: review` — one of the nine `Effort: <role>` dropdown
  cells (`provision-board.py:237`, `EFFORT_ROLES` contains both `review-chunk`
  and `review`); the boards skill names them "the nine `Effort: <role>` cells"
  (SKILL.md:51, :784).
- litellm review rows: `charts/litellm/values.yaml:313-338` — `route:review`,
  `route:review-hard`, `route:review-interactive`, `route:review-urgent`,
  `route:review-high`, `route:review-low` (all hop `lane:35b-tp1-1m`);
  `route:review-chunk` rides q435 per the :403 comment. Chart renamed from
  `charts/ai-router` (AM-17, `charts/litellm/tests/TEST_SPEC.md:3`).

## N — blank defaults, HITL, checklist extras, rules artifacts

- `boards/SKILL.md` `### Blank defaults` (:84-90): default stage list =
  `Kickoff (rename + worktree)`, `Exploration`, `Agent Decides Research`,
  `Planning`, `Test Writing`, `Chunk Development`, `Chunk Review`, `Final
  Review` (eight names / nine legs); blank HITL default = `Final Review`;
  four never-default members (`Deployment`, `Single Session` opt-in;
  `Pre Plan Research`, `Post Plan Research` outside).
- HITL enumeration: `HITL_ITEMS = LIFECYCLE_ITEMS[1:]` (11 names — Lifecycle
  minus kickoff) at `provision-board.py`; mirrored in boards prose.
- Checklist extras: createCard rule extras carry the five standard checklists
  with ZERO `checkItem` extras (nothing arrives checked); engine diff law at
  `provision-board.py:392-412` (`checklist_extras_drift`).
- createCard rules-import artifacts: `charts/wekan/rules/board-rules-v12.99-research-rounds.json`
  (current, `RULES_ARTIFACT`) + `board-rules-v12.99-kickoff-merge.json`
  (predecessor generation) + `README.md` (modify-only, human-imported through
  Rules → Import JSON which is APPEND-ONLY/non-idempotent; stale extras must
  be cleared first).

## O — coord step 4 + Research serial rule (current text)

- Step 4 (`pipeline-role-coord/SKILL.md:22`): pick lowest-numbered pending
  chunk with all `depends_on` done; waves group for ORDER only, execution one
  at a time "because you are the pipeline's sole committer"; `Max sessions`
  `{raw, effective}` is the per-run overlap ceiling with a DEPENDENCY test
  (never a role class); today's runtime launches subagents serially anyway.
- Research serial rule (:65): sessions serial one-after-another unless
  `Max sessions` > 1 AND asks are independent; shared `RESEARCH.md`;
  `Research: Parallel` label retired as a driver (cf-259 Q17/D24) with its
  provision constant byte-untouched (P3 owner territory).

## P — deploy sources, PR body, precompute, forge reads

- Deploy sources: `agent-dev-deploy.md` (step-8b `-local` checked-Deployment
  fixer) and `agent-dev-deploy-pr.md` (step-10 `-pr` watcher on EVERY -pr
  run) — both DEFINITION-ONLY until first fire; contract
  `pipeline-role-deploy/SKILL.md`; pinned by `tests/agent-dev-deploy/surface.sh`.
- PR-body composition: `.opencode/skills/pipeline-push-pr/SKILL.md` — Route 2
  single-call create via `curl … -d @<ticket-folder>/PR-body.json`, envelope
  `{"head","base","title","body"}` (:60-68); body ENDS with `## Open questions`
  then `## Friction` check-box blocks (:171+); card-link footer on its own
  line (:80); update = PATCH, comment = POST issues/:n/comments (:72-74).
- card-runner precompute row: `reconcile.ts:577-581` — `{cardLink, branch,
  remote, prUrl, location}` per row (prUrl present only when the forge leg is
  enabled and answers); `registry.ts:379` documents the same shape for
  `pipeline_reconcile_state`.
- `readonly-forgejo` PR/CI read tools (verified via catalog search):
  `get_pull_request_by_index` (state/mergeability), `get_pull_request_diff`,
  `list_repo_pull_requests`, `list_pull_request_files`, `get_pull_review`,
  `list_pull_reviews`, `get_commit_statuses`, plus the CI-tier reads
  `pipeline-push-pr` names: `list_workflow_runs`, `get_workflow_run`,
  `get_action_job_logs` (:163 — dev-forgejo deliberately pre-excludes the v16+
  Actions tools). No dedicated "mergeability" tool — the field rides
  `get_pull_request_by_index`.

## Non-existent / divergent surfaces (planner must know)

1. Brief A says "19 SDLC fleet agent ids" — the machine-local `agents` block
   holds **18** (list in section A).
2. Brief E's "effort variants" is not a `pipeline-models` lane vocabulary;
   the lane grammar is `route:<role>[-<tier>]`. Three vocabularies coexist
   (route grammar / EFFORT_OPTIONS cell values / client-side effort variant) —
   see section E.
3. `labeled-features` skill pack is absent from this repo (lives in the
   Home-Assistant-Label-based-Features project).
4. wekan-mcp has NO attachment upload/download tool; `attachments=false` is
   forced on every export — attachments cannot surface (section I).
5. `charts/wekan/rules/` tracks only the two v12.99 artifacts; the boards
   skill's "applied history" references to v12.78/v12.65/v12.65-dense files
   name files that do not exist in the repo.
6. The `branch -B/-C/--move`-on-main gap is specific to `code.md`/`code-pr.md`
   (comment at code.md:96-97 admits -B/-C/-c/--move are ALLOW there); the
   coord family denies -c/-C explicitly; the dev/deploy family has no explicit
   rows at all (falls through to `shell * ask`).

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-chore-agent-fleet-cleanup/EXPLORE.md]
commands_run: [ls/grep/find/sed reads over .rulesync/, .opencode/, tests/, scripts/, charts/wekan/, charts/litellm/, containers/wekan-mcp/ => pass, python3 JSONC parse of ~/.config/opencode/opencode.json => pass, execute catalog searches for readonly-forgejo PR tools => pass]
deviations: none
friction: none
open_questions: brief A names 19 agent ids but the machine-local file carries 18 — confirm which 19 were meant before any fleet edit; needs-research: no
next_suggested: agent-plan reads EXPLORE.md sections A-P and drafts the cleanup plan against the pinned tests and twin-law comments listed there