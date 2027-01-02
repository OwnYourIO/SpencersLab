# Comments and code quality

- Comments explain **why** (constraints, invariants, trade-offs, links to issues). Never restate what the code does, narrate history ("now we…", "updated to…"), or describe planned work.
- When writing or editing comments/docstrings, or before handing back a change, apply the `comment-slop` skill (rulesync-managed, vendored from `dashed/claude-marketplace` — see `.rulesync/skills/comment-slop/VENDORED.md`). It auto-selects when comment work is in scope.
- Before declaring a task done, run the `aislop` skill (`$aislop`; manual-only by design — it is hidden from auto-selection). Resolve every error and every fixable warning, or explain why a finding is a false positive.
- The `aislop-gate` plugin (`.opencode/plugin/aislop-gate/index.ts`, hand-written — NOT rulesync-generated) may append "aislop findings" to edit/write tool results. Treat them as review comments on your own diff and fix them in the same turn.
- CI runs `aislop ci --changes` on PRs (`.forgejo/workflows/aislop.yaml` —
  migrated from GitHub Actions on 2026-12-09, since GitHub only schedules
  from `.github/` and that directory is retired; gate config in
  `.aislop/config.yml`): every file a PR touches must clear the score floor
  and have no error-severity findings. A change that fails it is not done.
- The vendored skills are pinned: to update one, re-fetch at a new SHA, re-apply the aislop frontmatter patch (see its `VENDORED.md` note), diff, and bump the recorded SHA. `.rulesync/skills/.curated/` (rulesync fetch cache) stays out of git.

# AGENTS.md — SpencersLab

GitOps repo for the homelab: Helm charts (`charts/`), ArgoCD ApplicationSets
(`services/`), per-environment value overrides (`custom-values/`), custom
container images (`containers/`). **ArgoCD applies everything — never
`kubectl apply` from this repo.**

## Where things live

- `charts/<name>/` — Helm charts; every workload chart builds on the bjw-s
  app-template library at the repo-uniform dep pin `5.5.2` (owner ruling
  AD-538 Q1 — the sweep moved all dependents together; Chart.yaml and
  Chart.lock move as one). `charts/generic-k8s/` is the dep-less sibling
  definition chart: gateway/pvc/eso/homepage-annotation leg maps, consumed
  by service charts as a `file://../generic-k8s` Chart.yaml dependency so
  the relative path resolves from the repo checkout (AD-538; pattern doc:
  `skills/cicd-helm-chart-creation/references/generic-k8s.md`).
- `services/<category>/<env>/` — ApplicationSets + values per category
  (gpu, home, infra, media, monitoring, proxy-local, proxy-remote, …).
- `custom-values/<category>/` — private overrides (Bitwarden UUIDs) via `bitwardenIds`.
- `containers/<name>/` — custom images (Dockerfile + Forgejo CI in `.forgejo/workflows/`).
- `scripts/` — repo-machinery scripts launched by pipeline surfaces; `agent-coord-gate.sh` answers the session operand of the `/pipeline-boards-hourly` scheduled gate (see Agents). `scripts/warpgate-target/`, `scripts/warpgate-keycloak/` and `scripts/openbao/` are the exceptions to "repo machinery": the AD-252 operator artifacts — the target-hardening set (`approve-exec`, the sshd Match conf, the sudoers sample, the bootstrap installer, the README) shipped FOR OPERATORS to install on SSH targets over root/console, the Keycloak MCP-client object script (`create-mcp-clients.sh` + README, AD-252 addendum Phase 1) an operator runs against the infra Keycloak, and the OpenBao SSH CA setup script (`openbao-ssh-setup.sh` + README, AD-252 addendum Phase 3) an operator runs once against the OpenBao listener — never run in this repo or the clusters.
- Fleet convergence is `scripts/argocd-fanout.py` (the `sync-fanout` job of
  `.forgejo/workflows/push-argocd.yaml`): after each root sync it POLLS — the
  appset refresh-annotation ack where a PATCH channel exists, else ownerRef
  child-roster equality against the checkout, always two consecutive equal
  reads — capped by `settle_seconds` and failing open to the sweep; no blind
  fixed sleep on a polled target (a target with no observable signal keeps the
  designed fixed-settle floor) (AD-530). The fleet default stays `--passes 3`
  until the owner signs off the flip; the procedure, the dev read-back shapes,
  the flip preconditions and the 3.6.6 capability truth live in
  `.agents/notes/fanout-passes-flip.md`. Same chain, PILOT scope (owner
  directives H12 2026-12-30 / H13 2027-01-01): the `dev`, `gpu` and `grow`
  appset list elements carry `values: {}` as the AD-530 experiment, and the
  other eight categories keep the legacy inline whole-values element ON PURPOSE
  until the AD-542 fleet de-inline rollout. The inline is what rewrites the root
  Application after its own
  sync and forces a second same-revision root sync — which is why a single
  pass is only enough for a category once the rollout de-inlines it
  (`skills/cicd-helm-chart-creation/references/values-and-appset.md`).
- `.agents/agents/` — agent definitions; a symlink to `.opencode/agents/`
  (generated by rulesync from `.rulesync/subagents/` — see below). `.agents/plans/` — plan documents named
  `yyyy-mm-dd-<type>-<short-desc>.md` (date prefix, **never** a unix epoch;
  `<type>` = `feat`|`bug`|`debug`|`dep`|… so the goal is visible at a glance),
  plus per-feature pipeline folders `<yyyy>/<yyyy-mm>-<type>-<slug>/` used by
  the `agent-*` pipeline (see below). A ticket folder may also hold a
  text-of-record document the chunks cite instead of restating (AD-252's
  `HANDOFF-addendum.md`), written by the plan session at replan time. Folders created before 2026-10-17 keep
  the legacy `yyyy-mm/<feature-slug>/` layout until migrated per-ticket.
  **One plan per piece of work**: plans are always dated files
  (`yyyy-mm-dd-<type>-<slug>.md`) — at the plans root for standalone work,
  inside the ticket folder (as its plan of record) for pipeline work. Never
  two plan files for the same work, and no other plan-file names. The single
  sanctioned exception is a fusion plan `<plan-file>-fusion.md`, which
  `agent-fuser` writes into a ticket folder when parallel runs of the same
  ticket get fused.
- `.agents/plans/templates/` — blank boilerplate (the plan boilerplate
  `PLAN.md`, copied into tickets renamed as the dated plan file;
  `STATE.json`,
  `DECISIONS.md`, `FRICTION.md`, `chunks/`) that `agent-plan` copies into
  each new feature folder. `RESEARCH.md` has no template — `agent-research`
  writes it on demand, next to the plan file.
- `.agents/commands/` — slash commands for the pipeline (`/pipeline`,
  `/pipeline-resume`); a symlink to `.opencode/commands/`, which rulesync
  generates from `.rulesync/commands/`.
- `skills/` — self-written skills (`cicd` parent with `cicd-helm-chart-creation`,
  `cicd-container-creation`, `cicd-renovate-changelog`, `cicd-dependency-management`,
  `llama-swap`, `wekan` (mirrored `wekan-mcp` / `wekan-api` /
  `wekan-board-provision` reference documents under `skills/wekan/`), `seaweedfs-debug`).
  `.agents/skills/` — third-party skills,
  tracked in git and synced from their GitHub sources (provenance + integrity
  hashes in the root `skills-lock.json`); don't hand-edit those.
- `.kilo` — tracked symlink to `.agents/`, so kilo loads the same agents,
  plans, and skills.
- `.opencode/` — tracked dir holding the **generated** surfaces: `agents/`,
  `commands/`, `skills/` (rulesync output — never hand-edit; `.agents/agents`
  and `.agents/commands` symlink into the first two) plus hand-managed
  `plugin/` (`aislop-gate` quality gate on edits; `question-notify` pushes a
  Home Assistant notification to the user's phone when an `agent-*` session
  asks a question, a top-level session finishes or stops on a failure, or a
  permission approval is still pending 15 s; `card-runner`'s prompt hook
  prefetches the AI-Dev board structure into the first prompt of a
  agent-coord tick, so the hourly run starts with the ids resolved) and
  `opencode.jsonc` (dev half of the agent tool config — see below).
- `.rulesync/` — the single source of truth for AI-tool config: `rules/`
  (→ this `AGENTS.md`), `subagents/` (→ `.opencode/agents/`), `commands/`
  (→ `.opencode/commands/`), `skills/` (→ `.opencode/skills/`: the
  `agents-sync` pipeline skill, the hidden `agents` / `agents-role-*`
  contract skills the agents compose via `/skill` loads, plus the vendored, SHA-pinned
  `comment-slop` and `aislop` quality-gate skills). Edit here, then `rulesync generate`
  (targets/features per `rulesync.jsonc`); `rulesync generate --check`
  verifies the committed output is current. Commit sources and generated
  files together — generated files are tracked so a fresh clone/worktree
  works without running rulesync first. Third-party skills stay in
  `.agents/skills/` (discovered via the `skills` paths in `opencode.jsonc`)
  — rulesync does not own them.
- `.opencode/opencode.jsonc` — version-controlled OpenCode project config,
  the "dev" half of the agent tool config: the dev-cluster MCP servers
  (host via the `/home/coder/control.yaml` pointer to the control-card `site-facts:` block — see MCP
  servers below; planned post-merge C10 inventory var
  `GPU_AI_MCP_DEV_BASE_URL`, names only, conversion not landed) plus the two credential-free home-cluster Actual
  Budget MCP servers (`readonly-home-wuulf-budget` / `admin-home-wuulf-budget`,
  project-scoped — budget access exists only in this repo's sessions; no client
  credential, server-side auth only),
  the two local-inference providers (cf-205 C15, 2026-12-14: transition card T1
  executed, the endpoint split is per-provider now). `gpu-ai` addresses the
  LiteLLM alias front (host via the control-card `site-facts:` block,
  `hosts.inference.ai_router`; planned post-merge C10 inventory var
  `GPU_AI_AI_ROUTER_BASE_URL`) and carries the 4 tier
  picks (`Small` / `Medium` / `Large` / `Experiment`) plus the 12 served-id
  trio rows (the 4 surviving trios — the AD-437 drop/cascade census of
  2026-12-21) and the 3 owner-floor rows — 19 rows in total; the 77
  `route:*` picks were retired with AD-441 (2026-12-22); the key's CLASS
  is ruled (D-P48):
  per-caller service-account virtual keys, never the master key as a workload
  credential — the mint is an owed owner leg. `gpu-llama` addresses
  the **gpu** cluster's llama-swap (host via the control-card
  `site-facts:` block, `hosts.inference.llama_swap`; planned post-merge
  C10 inventory var `GPU_AI_LLAMA_BASE_URL`), which served that host since cf-160, 2026-11-28 (the
  radiance fleet relocated with the GPU VM, batched Q7 made it the SOLE public
  llama host and retired `llama-moe` fleet-side per owner ruling) — and carries
  the 4 keep-list ids (whisper-large-v3, swift-spellbreaker-q6k,
  swift-flash-iq4m, qwen3-embedding-0.6b) mirroring the AD-437 C04-pruned
  llama-swap catalog (Q9, 2026-12-21 — the pre-card 83 llama-swap-only picks
  left with the pruned families), moved out of `gpu-ai`
  keyless (D-P47), so that host keeps a live referent and a pick there is
  `gpu-llama/<id>`. Both catalogs churn with this repo's llama-swap and
  litellm work), permissions, skills paths and the default agent. The
  tier picks are `gpu-ai/Small` / `gpu-ai/Medium` / `gpu-ai/Large` /
  `gpu-ai/Experiment` (see agents-models); no `route:*` role surface
  remains.
  Merged over the machine-global config (project entries win; non-conflicting
  global settings are preserved), so this repo sees the regular fleet too.
- `~/.config/opencode/opencode.json` — machine-local global OpenCode config,
  NOT version-controlled: the regular MCP fleet (visible to every project on
  this machine), the gpu-moe provider, agents and global permissions. Both
  providers' model catalogs set per-model `limit.context`, fixing OpenCode's
  200k fallback for uncataloged models. Regular-fleet/gpu-moe changes are
  machine-local edits — record them in this file's table in the same change.
  cf-160 record (2026-11-28, batched Q7): the `gpu-moe` provider's endpoint
  `llama-moe.spencerslab.com` is gone — the move retired `llama-moe`
  fleet-side — so that row's disposition (drop it, or repoint it at
  `llama.spencerslab.com`) is the owner's alone (cf-143 D27, leg U-5); this
  line RECORDS the fact, no agent edits the machine-local file. cf-205 C15
  rider (2026-12-14): transition card T1 executed, and the repoint option is
  settled by the project's new `gpu-llama` provider — which carries that host —
  so the row's disposition stays the owner's either way.
  cf-205 C15 record (2026-12-14): a `gpu-ai` row in this machine-local file
  DIVERGES from the project config now — the repo moved `gpu-ai` to the
  ai-router front and put the llama-swap set under `gpu-llama`, and this file
  is not part of that move. RECORD ONLY, owner-owned, exactly the cf-143 D27
  U-5 pattern above: no agent edits the machine-local file to close the gap.
  AD-296 record (2026-12-17): the machine-local SDLC fleet — the `agents`
  block's 18 ids (`0-pipeline`…`7b-docs-dev` at `mode: all`, `pipeline`
  primary, and the eight subagents; the brief names 19, the file carries 18,
  the discrepancy is stated in the runbook) — was slated for owner-side
  retirement per this ticket's owner-legs runbook
  (`2026-12-17-chore-agent-fleet-cleanup-owner-legs.md`); no agent ran it
  and no agent edited this file (RECORD ONLY, the cf-205 C15 pattern above).
  AD-479 record (2026-12-23): the owner-signed global-config cleanup removed
  the retired 18-id `agents` fleet and the dead `./skill/` path from the
  machine-local global config; the audit of record is AD-479 DECISIONS
  GLOBAL-CONFIG-AUDIT. The edit is already live on the machine — no agent
  re-executes it or edits `~/.config/**`.
  `~/.config/kilo/kilo.jsonc` is a separate machine-local file with an older
  fleet copy.
- `.aislop/` — quality-gate config (`.aislop/config.yml`) consumed by
  `aislop ci` in CI and by local scans; `.opencode/plugin/aislop-gate/` is a
  hand-written OpenCode plugin (never rulesync-generated). Both enforce the
  "Comments and code quality" rule above.
- `.agents/notes/` — free-form repo notes (SpencersLab-specific extra).
- `.openchamber/project.json` — the hand-edited, committed OpenChamber project overrides: the `session.summary.instructions` entry carries the full non-destructive "Do NOT compact or mutate session history" safety default plus the appended compaction pointer line, and whole-replacement resolution by key presence means an incomplete override voids that safety clause — validation lives in `tests/openchamber-project/`.

## Agents

- `planner` (`.agents/agents/planner.md`) — writes implementation-ready
  plans to `.agents/plans/`. Use before any non-trivial change. (Named
  `planner`, not `plan`, to stay clear of the built-in plan mode.) Its
  contract makes a `## Commands` validation section mandatory in every plan,
  records verified facts with evidence, and recommends the pipeline over
  mega-plans; it folds the retired question-answering agent's discipline —
  thorough recommendations, never changes; read-only git — no commits.
- `dev` (`.agents/agents/dev.md`) — the standalone implementer:
  one-session-sized work, plan execution and scoped edits alike, carrying
  the folded implementer postures and the diagnostician's method —
  debugging is a MODE of this agent, not a separate one; full git-write
  surface (add/commit, non-main branch verbs) under the canonical
  never-advance-main floor, push at `ask` (owner ruling Q3). A ticket folder
  + chunk id handed to it in a user message is pipeline-shaped work it runs
  under the role contract; the `role-dev` skill is its contract. The
  `ask`/`debug`/`code`/`code-pr`/`dev-local`/`dev-pr` sources were retired
  into this family 2026-12-17 (AD-296 C02 — the `dev-local`↔`dev-pr` and
  `code`↔`code-pr` pairs are dated history).
- `review` (`.agents/agents/review.md`) — advisory code review; never edits
  code or tests; writes only its own review record when a caller asks for
  one.
- `admin` (`.agents/agents/admin.md`) — `dev`'s surface plus the `admin*`
  MCP tier at `ask` (confirm before any admin* call); never the
  coordinators' second-implementer slot (owner ruling Q3, 2026-12-17).
- `agent-*` (`.agents/agents/agent-{coord,plan,explore,research,dev,deploy,review,fuser,card-reconcile}.md`;
  the implementer ships as the single `agent-dev` — it may commit its
  approved chunk work, the launch message carries the commit-or-not instruction, and it
  never pushes (owner ruling 2026-12-17, AD-296 Q4); the single `agent-coord`
  launches this one implementer; the deploy carrier `agent-deploy` (push + ticket-branch force-push,
  never main/dev) ships as DEFINITION ONLY (cf-90) — nothing in that
  ticket executed it; on `-pr` runs the coordinator launches `agent-deploy` as a
  watch-and-report deploy watcher at `agents-role-coord` step 10 after the step-9 report
  (every `-pr` run; the checked `Deployment` bit names the claimed VERIFIED depth via the
  watcher's read-back; the watcher's duty now includes base currency — a reconcile
  conflict prompt sends it to catch the branch up with its base before hand-back,
  AD-296 C13), while the same `agent-deploy` stays the commit-only step-8b checked-Deployment
  fixer, and — since AD-314 — carries the owner-directed investigation-collection duty
  (the coordinator launches it to gather and report an investigation's findings;
  `agents-role-deploy` owns the contract);
  dependency work is a `review-dependency` duty on `agent-review` (AD-504 C03/C05,
  superseding `agent-dep-mgr` and `agent-dep-coord`): `agent-review` walks the new
  and updated renovate PRs after the nightly renovate pass, assesses deployment
  risk and POSTS its findings on each PR, and approves on a LOW-or-SAFE verdict
  whose PR-CI read is GREEN (gates single-authored in `agents-role-dependency`;
  close/rebase stay forbidden); the single `agent-coord` merges the dep lane
  only, after `agent-review` approves and `agent-deploy` PR-status verification
  reads good (AD-504 D14); every other lane's merge stays human-owned.
  `agent-explore` is the read-only scout the `Exploration` stage launches
  before research and planning — it grounds file locations and MCP/cluster
  ids and writes `EXPLORE.md` next to the plan file) —
  chunk-based pipeline: the single `agent-coord` runs an approved plan through
  fresh `agent-plan`/`agent-dev`/`agent-review` subagents (plus
  `agent-research`/`agent-explore` on demand), one chunk at a time, with files as the only
  shared memory; when all chunks are done it runs a final whole-plan review
  (review-full) before marking the plan complete, then offers to plan fixes for the open
  friction items. The coord's mode is read from the `Coord` dropdown
  (`PR` / `Commit-only` / `Dependency`, new option ids `coord-pr` /
  `coord-commit-only` / `coord-dependency`, AD-504 D16 — pre-cutover cards are
  consumed through the `boards-kickoff` transition read), never from a separate
  coord agent: the `/pipeline`-family commands name `agent-coord`, and it pushes
  the ticket branch for remote build/test under `agents-push-pr` only on the PR
  mode. The twin-pair law is retired repo-wide with the last pair;
  its replacement is the single-source/generated-twin law: one source per agent,
  one generated twin, no pair to move together. `agent-fuser` (user-launched, on demand) compares parallel
  runs of the same ticket across branches and writes a user-confirmed fusion
  plan back into the chosen base branch for that session to execute.
  `agent-coord` — board-driven family (manual launches run ungated via `/pipeline-boards` or
  `/pipeline-boards-pr`; the hourly scheduled launch runs the gated
  `/pipeline-boards-hourly` (the owner directive of 2026-12-12 made the PR class the board family's default launch — a board run reaches the cf-251 PR end state), and the gate counts `agent-coord` beside the
  scheduled reconciler session
  `agent-card-reconcile` — the `.agents/loops/card-reconcile.md` task's
  agent, which walks the board on the scheduled path and spawns the coord,
  never claiming itself (see Pipeline worker iterations; the dispatcher this
  family delegated to was retired at cf-140 Q-B, agent and loop file both)):
  pulls work from
  the WeKan AI-Dev board via the `dev-boards` MCP server, takes its intake from
  the card's standard checklists plus the `Sessions` custom field (an append-only
  stack of combined `[<slug>](<session link>)` link values, newest LAST)
  instead of the live kickoff questions, and defers user questions to a single
  batched plan-question round; launch with `/pipeline-boards`. Artifacts
  live in `.agents/plans/<yyyy>/<yyyy-mm>-<type>-<slug>/`. Launch with the
  `/pipeline` commands (`/pipeline-pr` for push-for-remote-build/test runs).
- `agent-board` (`.agents/agents/agent-board.md`) — WeKan board intake
  assistant: card ops, board-context collection, board reads and light
  planning through the `dev-boards` MCP surface (plus `dev-research*` and the `readonly*` tier, owner directive 2026-12-20, no
  admin-tier WeKan fallback); runs the four intake gates before a card is
  submitted and may offer an `agent-explore`/`agent-research` round (its
  only two subagent rows, offered never auto-launched); applies the `boards-pickup` label-doctrine carve-out — the one creation-time `Research` label
  write for research-directed or investigative cards (owner directive
  2026-12-18, cited there); loads the
  task-relevant skill pack named by the boards skill's Intake assistant
  section. Ruled authority (AD-351 C03, batched-round rulings Q4/Q7/Q8): on
  user direction it may kick off a card by spawning a top-level
  `agent-coord` session under the boards skill's Reconcile spawn
  contract (cited, never restated; `pipeline_status` read-only, never
  `pipeline_claim`), keeps its session titled "Board Agent" (never renamed
  to a slug or run name), and on explicit user request may mutate labels and
  tick checkboxes on any card the user directs under the tick-state law's
  surviving protections. Repo-context reads CONVERGE on the coord-family
  posture (AD-383 owner ruling Q8): ONE `read *` allow directly after the
  deny-all baseline with the `*.env` denies after it — every context source
  reads, the write posture is the boundary and does not move. Still not a
  pipeline coordinator — it owns no plan folder and writes no repo file
  outside its artifact grant; the `/wekan-board-context` collector command
  runs as it.
- `/wekan-board-provision` (default agent) — board-structure provisioning
  entry: runs the mirrored `skills/wekan/wekan-board-provision/SKILL.md`
  reference over the offline engine
  `scripts/provision-board.py` (idempotent action plan, dry-run-first,
  additive-only, `Inbox` never mirrored into Planning).

## Feature pipeline (agent-*)

A chunk-based pipeline for multi-step work, complementary to the standalone
`planner`/`dev` agents (single-shot planning/implementation). `agent-coord` runs an
approved plan chunk by chunk through fresh `agent-plan`/`agent-dev`/
`agent-review` subagents; files are the only shared memory.
Launch with `/pipeline` (plan if needed, then run) or `/pipeline-resume`
(feature folder as argument) — commit-only; use
`/pipeline-pr`/`/pipeline-resume-pr` when the branch gets pushed for remote
build/test.

Each feature lives in `.agents/plans/<yyyy>/<yyyy-mm>-<type>-<slug>/`
(the dated plan file, `STATE.json`, `DECISIONS.md`, `FRICTION.md`, `chunks/`
— boilerplate copied from `.agents/plans/templates/` — plus `RESEARCH.md`
when the coordinator commissioned deep research). The operational
contract — plan-folder layout, read order, the RESULT handoff schema, the
role processes, kickoff, model routing, gates — lives in the hidden
`agents` contract family (`agents` + one `agents-role-<role>`
per agent, plus `agents-kickoff`/`agents-models`/`agents-gates` for
the coordinator) that every pipeline agent MUST-loads at run start; the
agent files themselves are thin frontmatter + skill-call skeletons. The
role × permission matrix is in the `agents-sync` skill references
(`permissions.md`). Edit those, not this summary.

### Pipeline specifics in this repo

- There is no unit-test suite. For the pipeline, "Commands" and "tests" mean
  validation: `helm lint charts/<name>` and `helm template charts/<name>`,
  grep checks for the service trio (chart entry + ApplicationSet values entry
  + proxy values entry), and every `OVERRIDE_VIA_CUSTOM_VALUES` placeholder
  matched 1:1 by a `custom-values/` entry. `agent-plan` records these in
  the plan file's "Commands". There is no test-authoring session
  (AD-504 C04 deleted `agent-test`): `agent-dev` runs the Commands while
  implementing and `agent-review` re-runs them as the first step of
  every review-chunk review, plus CI read-back on `-pr` — the coordinator
  gates a chunk done only when they pass. A validation judged faulty is
  never fixed by the reviewer — coord routes a mechanical repair back
  to the chunk's dev session; only a functionality-changing fix becomes
  a replan. On a `-pr` run `agent-deploy` opens the run's FIRST PR at
  Initial Deployment (after Planning, `revision: <ticket-branch>` on the
  one `charts:` entry the plan names — the run proceeds on the branch
  without waiting for the human merge, which is reported, not gated);
  the `-pr` committers are coord (bookkeeping), `agent-dev` and
  `agent-deploy` (named once in `agents-role-coord`'s Git section);
  `-local` keeps its sole-committer law unchanged. AD-352 (owner ask
  2026-12-18) adds a no-commit law for the non-functional-only
  dep-update case — coord, `agent-deploy` and `agent-review`
  (review-dependency) commit nothing there and the findings ride the PR
  comment — single-authored in `agents` Committers' laws, cited by
  section name from every other surface.
- There is no docker daemon in agent sessions (Coder workspace). A
  container chunk's `docker build` AC is CI-primary: the forge's
  `.forgejo/workflows/build-containers.yaml` on the pushed branch,
  publishing to the enumerated PUSH_CONTAINER_* destination fleet (forge-only
  per owner ruling 2026-12-10; the GitHub
  `.github_old/workflows/docker-build.yaml` is a `workflow_dispatch`-only
  manual rebuild fallback, archived and unschedulable since the
  2026-12-09 Actions retirement — GitHub reads only `.github/` — with its
  automatic triggers already kept commented);
  locally, dev captures build-critical facts from
  the pinned base images' GHCR layer tar-listings and manifest digests and
  reports them honestly in `commands_run`. A `docker build => no-daemon,
  CI-deferred` line is the designed passing gate shape, not a deviation
  (ruled 2026-10-28, cf-77). Detection in that forge workflow is
  per-object on the git-tag ledger (cf-159 C27): each `containers/<name>`
  directory diffs from its OWN derived latest — the newest
  `containers/<name>/<20yy.M.N>` tag peeling at an ancestor of HEAD,
  answered by `scripts/forgejo-tag-state.sh` — and a directory with no tag
  yet takes the full-tree fallback, so the first fan over an empty ledger
  builds everything. No aggregate range and no payload fallback is a read
  on this lane any more (cf-159 C28/D81 retired the aggregate ref and its
  whole reader class, the `before..sha` fallback and the tip-only
  narrowing included); a directory lagging its own ledger simply IS
  changed, so a build a dead run lost is re-covered by the next fan. The
  detect job still checks out with `fetch-depth: 0` because those peel
  commits must resolve locally, and a PR diffs merge-base to head,
  hand-rolled because the `git diff --merge-base` flag needs git ≥ 2.43
  and the runner image's git is unverified. The first push to a branch
  narrows nothing any more (its all-zero `before` decides nothing; the
  tip-only announce retired with the arms that needed it); an empty
  changed set on a real push/PR range still warns, while a no-op push (its
  `before` equals its `sha`), an empty dispatch list and a set empty
  straight off the ledger stay quiet — the last reads as one plain info
  line because every directory sitting at its derived base proves nothing
  was missed; an empty `before` on a real push is fatal and an
  unresolvable base fails loud rather than resolving to
  nothing. Push payloads leave `total_commits` at 0, so detection never
  counts commits. The calendar `N` that lane publishes is the same ledger
  read: the image's own `containers/<name>/<20yy.M.N>` line, resolved once
  per run in the detect job (the build jobs check out bare and cannot read
  tags) and handed to each cell as its `nmap` output, and that same build
  mints the tag at its event sha only after every push
  succeeded (cf-159 D66/D70). The coder template lane
  (`push-coder-template.yaml`) rides the same helper with its own
  repo-root-level `templates/<name>/<20yy.M.N>` state tags — state ONLY,
  the template VERSIONS stay sha-named (cf-159 D74) — minted by the push
  job's last step at the event sha, so a red coder leg mints nothing and
  re-covers on the next fan.
- Agent-shell tooling recipes: `helm` lives at `~/.local/bin` — export
  `PATH=$HOME/.local/bin:$PATH` before suite runs and renders (without it
  pytest silently mass-skips its helm-guarded tests); `aislop` runs via
  `npx`; pytest runs per-directory (test basenames duplicate across chart
  suites).
- Shell usage in agent sessions is restricted: the permission matcher reads
  command text as literal prefixes, so compound constructs — pipes (`|`),
  `&&`/`;` chaining, command substitution (`$(...)`) — can fall outside a
  scoped allow row and be denied even when the bare command is allowed.
  Prefer dedicated tools whenever one covers the need: MCP tools, the
  `read`/`edit`/`write` tools, and `execute`/Code Mode for the `pipeline_*`
  verbs — over the shell.
- Deep research is commissioned, never ad hoc: any agent that needs it
  reports the need via RESULT, the coordinator launches `agent-research`
  (storm skill + `global-searxng`), and the summary lands in the feature
  folder as `RESEARCH.md` (next to the plan file — the coordinator passes
  the folder's absolute path in the launch) for every later agent to read.
  The coordinator may split one need into several rounds (leaning yes) and
  fans them out under the `Parallel Sessions` ceiling — unset defaults to
  4 for read-only rounds — while one session at a time still holds the
  tracked files for writing.
- Parallel runs of one ticket can be fused: `agent-fuser` compares the runs
  (planning quality, branch code diffs, research findings, friction), the
  user confirms the base branch and every conflicted sourcing choice (always
  with a follow-up confirmation — a single answer is never trusted), and the
  fuser writes `FUSION-REPORT.md` plus `<plan-file>-fusion.md` into the base
  branch's ticket folder and hands the confirmed plan back to that branch's
  pipeline session (its `coord_session` in `STATE.json`) for execution.
- `agent-coord` is the board-driven
  family: card intake from the WeKan
  AI-Dev board replaces the live kickoff — pickup walks
  `Rework → Not Started → Low Priority` (top card first), the
  Services/Type/Model(s)/Lifecycle/Human in the Loop checklists plus the
  sixteen-field custom-field roster (the `Sessions` field's append-only stack of
  combined `[<slug>](<session link>)`
  values — newest LAST, this run's slug is its last non-empty line — and the
  agent-written `PRs` field, the only two an agent writes, the board-side `Variant` text field, beside the thirteen
  owner-set routing dropdowns) supply the
  kickoff answers — the
  checked Lifecycle items are the stages the run executes
  (checked-stages-only; the 12-item checklist leads with the merged
  `Kickoff (rename + worktree)` stage and keeps `Single Session` as an
  opt-in, and nothing checked runs the standard default loop — the `boards`
  Stage map's Blank defaults section names its nine default stage names
  (`Deployment` joins per the owner's 2026-12-17 ruling Q15, superseding
  D16/OQ3), and the Human in the Loop roster is the corrected four-item
  stop set `Research`/`Planning`/`Final Review`/`Deployment` (AD-309 C02,
  owner Q1 2026-12-18 — `Research`, a direction stop, joins the AD-296 C05
  three; the seven other 11-name mirror items are pruned), the routing dropdowns
  route models first when populated with the Model(s) checklist still live as
  the fallback (the cf-259 transition; `agents-models` owns the mapping),
  those fields drive BEHAVIOUR as well (the `Interactive` field is question
  handling, `Parallel Sessions` the per-run subagent ceiling, and the board's
  coord-RUN cap stays the separate board-wide axis — `boards` owns both caps),
  and the `Research: Parallel` label is retired as a driver (cf-259 Q17, its
  label ensure still owner-deletable in P3),
  `<boardKey lowercased>-<card-number>-<type>-<desc>` slugs (this board mints
  `ad-<card-number>-…`) name the feature
  folder, worktree, branch and session alike;
  run tags are retired for every flavor (cf-90) — the single `agent-coord` names the
  run's surfaces from the slug alone; the hourly gate counts `agent-coord` alike, so no live board run hides
  from it;
  the `Coord` dropdown selects the run's mode (`PR` / `Commit-only` / `Dependency`, new ids `coord-pr` / `coord-commit-only` / `coord-dependency`, AD-504 D16 — old ids/labels are consumed through the `boards-kickoff` transition read);
  `Research`-labeled cards run the iterative research-only loop and end at
  Review — see the `boards` skill.
- All Hard rules below (no hand-bumped versions, ExternalSecret+Bitwarden
  secrets, ArgoCD — never kubectl apply, git safety, MCP privilege tiers)
  apply to every pipeline agent unchanged.

The agent files themselves are repo-agnostic on purpose (they work the same
in HomeAssistant/CuratedForest); repo grounding lives in this file, which is
loaded into every session automatically.

## Pipeline worker iterations

The `card-runner` plugin (`.opencode/plugin/card-runner/`, hand-
managed) owns the run surface the walks use: a durable RUN REGISTRY keyed on
the card (one row for the session that runs it, newest registration wins,
restart-resume, visible to every
server process of the repo), the zombie firewall that stops a displaced run's
writes, the release wake, the repo-wide compaction pointer contract, and the
once-mark that keeps the board block out of follow-up prompts. The four
`pipeline_*` verbs are the three registration verbs plus the reconcile verb —
`pipeline_claim` registers this session against a card, `pipeline_release`
retires it, `pipeline_status` reads the registry, `pipeline_reconcile_state`
answers the reconciler's session-state read and carries its write legs; the
lease verb retired with the leases, so liveness derives from session records
and never from pulses. Rows follow duty: the three registration verbs sit on
the single `agent-coord` alone, and `agent-card-reconcile` carries
`pipeline_status` plus `pipeline_reconcile_state` and NOT the claim/release
pair — it never registers a run (owner ruling 2026-12-11, cf-197 Q2).
Parallel work keys on the card alone: two runs
share a card only by the human's word, and a card's `Pipeline:<name>` labels
are human board organization with no engine meaning at all.

The scheduled walk lives in ONE shared reconciler session (cf-140 pivot; the
Q-B ruling 2026-11-23 RETIRED the dispatcher — its agent and its own loop file
are deleted, and ruling A
2026-11-27 left no successor spawn to replace them). The loop file
`.agents/loops/card-reconcile.md` runs `agent-card-reconcile` hourly at
`0 * * * *` on the owner-ruled runner model `gpu-ai/qwen3.8-flash-next-radiance-long-context`
(the dated ruling chain:
cf-106 OQ-14 2026-11-03, the 2026-11-09 strata-q4 ruling, the 2026-11-22
2026-11-feat-radiance-multi-instance D16 ruling confirmed in-session and
extended to this loop by cf-140 Q-A (2026-11-23), then the owner ruling of
2026-12-07 (cf-178 rulings 5 + 6) moving the row to this served id — the
D35 record retired the 2026-11-22 public id because its deployment was
repointed at a peer hop that matches the requested model by name; the
catalog churns, so the literal moves only by a fresh user ruling; cf-126
C04's gate fact LANDED — ruled, not pending — and cf-140 C17 deleted the
dispatcher's file after cf-140 C01 flipped the row). One dated addendum
(owner AD-179 batched round, 2026-12-09, cf-179 D17): the LiteLLM front
`ai-router` is provisioned, and this row's move to `gpu-ai/route:runner` is
ruled EFFECTIVE AT TRANSITION — until the owner's transition card lands, the
live row keeps this served literal. cf-205 C15 record (2026-12-14): the
transition landed repo-side, so that move is now due — it stays the owner's
edit, and every agent run keeps the loop files byte-frozen either way. Each tick
either forwards its text to the live reconciler session (the proxy
forward — end with the `delegated` marker) or the reconciler itself
walks `Rework → Not Started → Low Priority`, pre-filters candidates by
registry and **Executing** membership, and spawns a fresh TOP-LEVEL
coord session per pickable
card — always `agent-coord`, with the card's `Coord` dropdown
selecting its mode (`PR` / `Commit-only` / `Dependency`; owner ruling 2026-12-20, AD-504 D16) in the launch brief, the
checked `Lifecycle` `Deployment` bit keeps its PR end-state depth and its
deploy-fixer meaning), setting its model tiers from the routing
dropdowns with the Model(s) checklist as the live fallback
(`agents-models` owns the mapping), and handing it the pre-resolved
launch brief; the reconciler
never CLAIMS — it runs no `pipeline_claim` for itself, the spawned coord
performs the registration, so the registered holder stays the working
session — and its board writes are bounded to the Reconcile duties: the
Awaiting Answers, Timeout and answered-question Executing moves plus
comments, as the `boards` skill's Reconcile loop section allows. Its one
registry write is the `re-point` action of `pipeline_reconcile_state`
(AD-351 C01, batched-round ruling Q1 = (a)): it re-points a card's tracked
session row at the session that actually runs the card — supersession rides
the row's lineage fields, never a status word, never a claim — so stale
tracking is overridden without a claim row. The
release wakes the reconciler: every non-empty `pipeline_release` posts
the released card and the outcome to the tracked session
through the plugin — done/abandoned (and a legacy `handoff`, DEPRECATED
under ruling A: accepted and audited for pre-ruling callers, never
produced by a new run) alike — and a
wake that cannot be addressed costs only the wake; the next hourly tick
self-heals. The loop roster is exactly three files and exactly one of them
walks: `.agents/loops/card-reconcile.md` is the walker,
`.agents/loops/pipeline-worker.md` is retired in-repo by cf-178 rulings
5 + 6 (2026-12-07) — it now ships `enabled: false` with the served runner
row, removing the double-taker at the source on D11's evidence (both files
fired the same hourly slot on 2026-12-04 04:00 UTC and the live scheduler
carries zero enabled tasks); the file stays as dated history, never to be
re-enabled without a fresh owner ruling, and its OpenChamber task is
retired by the owner as scheduler hygiene. AD-296 C12 (2026-12-17) adds the
third file, `.agents/loops/renovate-followup.md` (agent
`agent-review` (review-dependency), nightly `0 8 * * *` — a slot after the renovate
workflow's own `17 6 * * *` cron, the read recorded in the file): it ships
`enabled: false` with the Q11 PLACEHOLDER model line — the owner-ruled
runner-literal placeholder, byte-exact in the file (the owner names the
model for every scheduled surface; a resolved model id in that line is the
FAIL the G6/S6 arms catch); no schedule is live — enabling, the OpenChamber
task and the loopFingerprint approval stay owner-owned. Every scheduler toggle and
every loopFingerprint approval stays owner-owned. Scheduler hygiene stays
owner-owned: the
owner retires the OpenChamber tasks (the runbook leg rides C19 — the
rotated dispatch fingerprint is never re-approved, it is retired), and
Ruling 2 keeps every loop task `enabled:false` through final review, so
NO scheduled taker runs at all until the owner approves one fingerprint —
with the refusal tracks gone, single-scheduler is OWNER-enforced, never
enable two scheduled surfaces at once, and scheduler decisions stay human-owned
either way. The hourly gate (`scripts/agent-coord-gate.sh`) counts
the reconciler name beside the single `agent-coord` (the final
two — a session under a retired name still answers RUN while the gate's
legacy-kept entry stands, which is why the invariant is the
owner's) — a live
reconciler session answers LIVE while its own `time.updated` stays fresh
(ACTIVE-ONLY, the OQ2 ruling: no heartbeat machinery) — and
`/pipeline-boards-hourly` + its gate stay the documented fallback.

The Provider label is per-card routing inside the run: the reconciler's
one scheduled walk serves both flavors and the card's `Provider:` label
routes the model, so the walk applies no provider filter (the `boards`
skill's Provider filtering section owns the routing + the assume-Local default for
unlabeled cards — the unlabeled-card ask removed entirely, AD-386 owner
instruction 2026-12-19).
The walk itself stays in the coord as the FALLBACK path (D5, the
removal-evaluation answer) — for the boards-command entries only:
`/pipeline-boards`, `/pipeline-boards-hourly` and their pr/scheduled forms
still walk, claim and kick off in-session; a manual named-card launch takes
that card (Intake paths' second — no walk happens) and a no-card manual
entry proposes its bounded shortlist (the fourth) —
only the scheduled path moved. A board run's deploy follow-up is the coord's own step-10
launch: every `-pr` run launches its `agent-deploy` deploy watcher after the step-9
report (coord launches everywhere; the reconciler's deploy-spawn path is retired; the
`boards` skill's Reconcile loop section owns the shape). The reconcile conflict watch
(AD-296 C13) rides the same precompute row: a tracked run's `merge_state` reading
`conflict` prompts the reconciler to prompt that run's coordinator — one prompt per run
per state change — to have its deploy agent catch the branch up; the reconciler never
merges, pushes or touches a branch itself. The top-level
"finished" push reaches the phone unless the coord marked the session
no-work AND the launch was of the scheduled kind — the `boards`
skill's no-op marker, read by `question-notify`. Every no-work end is a
marked, archived exit: the two claim-free exits, the three tick stops
(a gate SKIP verdict, a LIVE verdict with a filtered-in card, or an
unavailable board check) and the scheduled tick's proxy-forward end
(`delegated`) all run the same marker + archive recipe, so a
no-work tick leaves no alert and no idle row; manual no-ops and any crash
still push.
`/pipeline-tick` (plugin command) prompts
the worker with the shipped tick sentence and audits the tick; there is
nothing left to reap, so the loop body's plain-text equivalent is the whole
duty (D30). Rules for worker sessions — the `boards` skill owns the
detail:

- Repo identity: SpencersLab (default picker — no-Repo:-label cards and
  `Repo: SpencersLab` cards are this repo's pickups; `Repo:` semantics live
  in the boards skill).
- One card per session; never pick or restart a card already in **Executing**
  — pickup walks `Rework → Not Started → Low Priority`.
- `pipeline_claim` BEFORE any board move or code edit (the card is the
  registration — `already_held` refuses a second card for one session, and a
  card whose row names another LIVE run answers `already_registered` naming the
  holder: informative, never forced, because **Executing** membership is the
  doctrine's ownership test). A run never claims over a card the walk found
  owned, and one session never holds two cards.
  Validations green → card to Review → `pipeline_release(outcome:"done")`.
  Finished stays human-owned.
  Blocked → comment + `pipeline_release(outcome:"abandoned")`, or leave the
  registration standing for a resume this same session may still make — the
  reconciler's dead-run row triages what a run leaves behind.
- The four `pipeline_*` tools are Code-Mode only (`execute` → `tools.pipeline_claim`,
  `tools.pipeline_reconcile_state` etc., flat names) — they never appear in the
  native tool snapshot, and the per-tool rows are load-bearing: the host filters
  the callable set by the active agent's rows, so a verb with no row answers
  `Unknown tool` (measured 2026-12-09, @opencode/cli 2.4.5).
- `RUN SUPERSEDED` = the zombie firewall's stop: the row for the card you write
  against names a different current occupant, or your own row reads dead. Stop
  the step immediately: no commit, no card move.
  Then exactly ONE sanctioned question — "may I continue anyway?"; on yes,
  register fresh under the card and record the takeover; on no or silence,
  the abandoned exit (the `boards` skill's Parallel pipeline loops section is
  the authority — C09). Nothing extends a registration: a run that stops
  answering is triaged, never revived by a pulse. The plugin owns `.pipeline/`
  files; agents never read, write, or delete them.
- A dead run's card moves to the **Timeout** list (or queues its alert row plus
  a card comment until that list
  exists) with a Home Assistant alert; Timeout triage is human-owned, like
  Review. Nothing ages a run out on a clock: the lease-era 2 h reap is gone,
  and every elapsed read the plugin still makes measures through the
  jump-checked clock helper (a detected jump WITHHOLDS the verdict and reports
  — never a silent expiry).

## MCP servers

Servers are split across two places. The regular fleet lives in the
machine-local global config (`~/.config/opencode/opencode.json`, NOT
version-controlled) — visible to every project. The dev-cluster servers
(planned post-merge C10 inventory var `GPU_AI_MCP_DEV_BASE_URL`, the cf-251
`dev-forgejo` read tier among them), the
infra-cluster Forgejo MCP pair (`readonly-forgejo` / `global-forgejo` over
the planned C10 inventory var `GPU_AI_MCP_INFRA_BASE_URL` — the write tier is exposed on the shared ingress
by the owner directive of 2026-12-12, its boundary the mounted PAT's write
scopes) and the two credential-free home-cluster Actual Budget
servers (`readonly-home-wuulf-budget` / `admin-home-wuulf-budget`, over the
home public ingress, no client credential — OAuth disarmed explicitly via
`oauth: false`, the credential-free form (OpenCode arms OAuth by default on
remote servers); server-side auth only) are
project-local in `.opencode/opencode.jsonc`
(version-controlled), so budget MCP access exists only in this repo's
sessions; this repo sees the full fleet because project config
merges over global. Dev-cluster server changes flow through this repo's
normal branch→merge flow; regular-fleet changes are machine-local edits —
record them in this repo's AGENTS.md table in the same change.
`~/.config/kilo/kilo.jsonc` keeps its own older fleet copy, unmanaged — don't
expect it to match.

Live host facts are NOT restated here: resolve the control card by ID from the shared `/home/coder/control.yaml` (`controls` list, selected by repo identity) and read its `site-facts:` block via the boards site-facts pointer contract (`.rulesync/skills/boards/SKILL.md`, schema in `.rulesync/skills/boards/references/site-facts.schema.md`); an absent file, entry or ID stops and reports. The owner writes `control.yaml` and the `site-facts:` block. The planned
post-merge C10 `{env:}` conversion of `.opencode/opencode.jsonc` uses
`GPU_AI_*` variable names for ALL endpoint hosts — `GPU_AI_MCP_DEV_BASE_URL`,
`GPU_AI_MCP_INFRA_BASE_URL`, `GPU_AI_MCP_HOME_BASE_URL`,
`GPU_AI_AI_ROUTER_BASE_URL`, `GPU_AI_LLAMA_BASE_URL`,
`GPU_AI_FORGE_BASE_URL`, `GPU_AI_KEYCLOAK_BASE_URL` — names only; the
conversion has not landed (C10 deferred 2026-12-23, re-dispatch after
this run's PR merges), so until then the literals still live in
`.opencode/opencode.jsonc` itself. Dated record entries below (cf-160,
cf-205 C15, AD-296) keep their historical hosts byte-for-byte.

Servers are named `<priv>-<cluster>-<service>` in the client config
(e.g. `readonly-gpu-kubernetes`, `readonly-home-postgres-immich`); servers
without a privilege tier are just `<cluster>-<service>` (e.g.
`global-searxng`). `<cluster>` is one of gpu, ai-gpu, dev, grow, home, infra,
media, monitoring, proxy-local, proxy-backup — or `global` for shared utility
servers (wekan, grafana, searxng, playwright, renovate, homeassistant). `<priv>`
is `readonly` (inspection) or `admin` (mutations: restart/scale/patch/delete).
Kubernetes, Home Assistant, Grafana, and WeKan come in both tiers
(HA/Grafana/WeKan enforced server-side: ha-mcp `READ_ONLY_MODE`,
mcp-grafana `--disable-write` + token roles, wekan-mcp
`WEKAN_MCP_READ_ONLY`). Postgres servers are read-only by design.
**No tier grants pod exec** — if a task needs commands run inside a pod,
present the exact command (e.g. `kubectl exec -n <ns> <pod> -- <cmd>`) to the
user and let them run it.

**Agent privilege rules:** planning agents (plan, dependency-map, and the
read-only pipeline stages) may use `readonly-*` servers only — never
`admin-*`. The code agent may use `readonly-*` freely but must ask the
user for explicit confirmation before using any `admin-*` server.
The single `agent-coord` (AD-504 C01) additionally carries the tier-less `global-*` and `readonly-global-*` fleet grants (cf-126) plus the `readonly-forgejo*` prod-forge read row (cf-251, the `-pr` end-of-run PR/CI reads; owner ruling 2026-12-12 widened the PR release to every `-pr` run) and the `global-forgejo*` write row (owner directive 2026-12-12 — the PR-creation end state, boundary = the PAT's write scopes), with the `admin-*` tier still gated on explicit user confirmation exactly as for the code agent. The tier-less `global-*`/`readonly-*`/`dev-*` family allows are the 13 wildcard-prefix roles' reach law (they cover every tier-less member of the family, `global-forgejo` among them); the coord grants stay per-server name globs — eight rows since `agent-coord` took its explicit `global-forgejo*` write row under the owner directive of 2026-12-12 — and the `admin-*` gate names the admin-tier prefix, which the deliberately tier-less `global-forgejo` sits outside: for `agent-coord` the write tier's reach IS that explicit row. The scheduled reconciler `agent-card-reconcile` carries the `readonly-forgejo*` read row alone (AD-272 — PR/merge-state verification for the runs it spawns); no write tier, no fleet grants.

| Server | Use when |
|---|---|
| `readonly-<cluster>-kubernetes` | Nearly always — inspect cluster state, ApplicationSets, pod logs, events |
| `admin-<cluster>-kubernetes` | Only when cluster mutations are required |
| `readonly-<cluster>-postgres-<db>` | Querying a cluster's Postgres DB |
| `global-searxng` | Web search: docs, chart research, image versions |
| `global-playwright` | JS-heavy doc sites, UI verification |
| `global-renovate` | Renovate dry-runs and config validation against this repo; the nightly post-renovate walk (`agent-review` review-dependency, AD-504 C03) rides it for config/rule validation of the PRs it assesses |
| `gpu-release-notes` | Changelog/release-notes research for deps (`changes_between` / `release_notes` / `search_changelog` — the cicd-renovate-changelog ladder's lower rungs, AD-294); GITHUB_TOKEN wired via Bitwarden ExternalSecret, lifting GitHub's anonymous 60 req/h ceiling |
| `gpu-packagetrack` | Package version-range changelog research (`package_changes` / `package_versions` / `search_packages` across the PyPI/npm/crates.io + Packagist/NuGet/pub.dev/Go/Maven archives — the cicd-renovate-changelog ladder's lower rungs, AD-294); queries the packagetrack.dev SaaS backend (recorded dependency/risk); keyless-core per Q6 — no API key |
| `readonly-global-grafana` / `admin-global-grafana` | Grafana dashboards/datasources/alerting (admin needs the admin SA token) |
| `readonly-global-homeassistant` | Only for Home Assistant work (`charts/home-assistant`, zigbee2mqtt, music-assistant, or the live HA instance) — inspection |
| `admin-global-homeassistant` | Home Assistant changes (automations, entities, service calls) |
| `readonly-global-wekan` / `admin-global-wekan` | WeKan boards/cards — readonly for inspection, admin for card mutations |
| `readonly-home-wuulf-budget` / `admin-home-wuulf-budget` | Actual Budget (wuulf) MCP over the home public ingress (planned post-merge C10 inventory var `GPU_AI_MCP_HOME_BASE_URL`, paths `wuulf-budget{,-admin}/mcp`) — readonly tier inspects, admin tier writes (server-side `--enable-write`); no client credential; client config carries `oauth: false` (the credential-free form — OpenCode arms OAuth by default on remote servers, so the explicit disarm, not the key's absence, is what makes them credential-free) — unauthenticated at the MCP layer (platform-standard; sign-in path is platform Keycloak OIDC), credentials server-side only; project-scoped (in `.opencode/opencode.jsonc`, not the machine fleet) |
| `readonly-forgejo` | PR/CI/workflow reads on the prod forge (host via the control-card `site-facts:` block, `hosts.forge`; planned post-merge C10 inventory var `GPU_AI_FORGE_BASE_URL`) (ticket-branch build/test state, PR files) — nearly always for `-pr` lanes; granted to `agent-coord` (explicit row), the scheduled reconciler `agent-card-reconcile` (explicit READ row, AD-272) and every wildcard-prefix role (`readonly*` allow) |
| `global-forgejo` | Prod-forge write tier — EXPOSED on the shared ingress, unauthenticated at the MCP layer like the rest of the fleet (owner directive 2026-12-12; boundary = the PAT's write scopes, NetworkPolicy belt); reached by the 13 wildcard-prefix roles through their `global*` family allow, and by `agent-coord` through its explicit per-server `global-forgejo*` row, added per the owner directive of 2026-12-12 (cf-197 addendum); no other agent carries a per-server forge write row |
| `dev-forgejo` | Dev forge reads (host via the planned post-merge C10 inventory var `GPU_AI_MCP_DEV_BASE_URL`, `forgejo/mcp` path) for the wildcard-prefix roles via the `dev*` allow; deliberately not granted to `agent-coord` (it keeps only the explicit prod-forge rows the `-pr` end-of-run shape needs) |
| `dev-<service>` (playwright, renovate, searxng, boards, research) | Dev-cluster utility MCPs over the public ingress (planned post-merge C10 inventory var `GPU_AI_MCP_DEV_BASE_URL`, `<name>/mcp` path); tier-less, allowed to pipeline agents via a `dev*` allow rule |
| `ssh-dev` / `ssh-admin` (ToolHive MCPServers, gpu only — AD-252) | NOT an agent-session grant in this repo: two Warpgate SSH-exec servers on `charts/hivetools`, gpu-only, `noIngress: true` on both, guarded by the issuer-only `warpgate-keycloak` MCPOIDCConfig (Keycloak realm host via the `/home/coder/control.yaml` pointer to the control-card `site-facts:` block; planned post-merge C10 inventory var `GPU_AI_KEYCLOAK_BASE_URL`, `jwksAllowPrivateIP: true`), unique per-server audiences `ssh-dev` / `ssh-admin`, a Cedar role gate (`claim_roles` `mcp-dev` / `mcp-admin`, `Action::"call_tool"` on `Tool::"run_command"` / `Tool::"list_targets"`) and the C16 token-proxy pods as the only caller — each pod still holds exactly one Warpgate service-user key. The intended caller chain is the in-cluster OpenChamber runtime → token proxy; its wiring, the Keycloak clients and the OpenCode snippet live in `.agents/notes/warpgate-runbook.md` (O-10/O-12) |

All three forge entries ride `charts/hivetools` MCPServer entries like the
rest of the fleet (cluster objects `mcp-forgejo-readonly` / `mcp-global-forgejo`
on infra, `mcp-forgejo` on dev — client names never equal cluster object
names; no chart dir, ApplicationSet or proxy entry of their own).

**Keep these lists current:** when a task uses a skill or MCP server not listed
above, add a line to this file (or the relevant agent file) as part of your
change.

## References (read on demand, not upfront)

- `renovate.json` — dependency update rules; keep renovate annotations intact
  where a manager consumes them: appset.yaml `baseChartVersion` lines (with
  their `appName` pair), Dockerfile pins, and the grafana.com dashboard
  annotations in services values files — the `# renovate: depName="…"` line
  above each entry's `gnetId:`/`revision:` pair is consumed by the
  grafana-dashboards manager (any-YAML fileMatch) and must stay: what
  separates those from the inert chart-pin comments below is which manager
  parses an annotation, not the file it sits in. Inline `# renovate:`
  comments on chart pins in services values files are inert-or-harmful: only
  the appset manager parses that syntax, and a trailing comment on a
  `version:` line breaks the bare `version:`/`repository:` pair the
  key-as-chart-name manager extracts — that bare pair is the tracked shape
  there.
- `skills/cicd-helm-chart-creation/references/` — chart templates, ApplicationSet
  patterns, storage/secrets deep-dives.

## Hard rules

- **Never hand-edit generated surfaces.** `AGENTS.md`, `.opencode/agents/`,
  `.opencode/commands/` and `.opencode/skills/` are output of
  `rulesync generate`; edit the sources in `.rulesync/` (rules, subagents,
  commands, skills) and regenerate instead. `rulesync.jsonc` keeps the
  MCP/permissions/hooks features OFF — the repo's MCP config (dev-cluster
  servers, the two credential-free home-cluster Actual Budget servers, gpu-ai
  provider) and repo permissions stay hand-managed in
  `.opencode/opencode.jsonc`; the regular MCP fleet lives outside the repo
  in the machine-global config. Never run
  `rulesync gitignore` here (it would gitignore `AGENTS.md`).
- **Always load referenced skills** The first thing Agents should do is load any referenced or relevant skills, then the plan file (if one), immediately followed by the skills referenced there.
- **Every agent and subagent must keep `question` allowed** — explicitly, in
  its frontmatter permissions. If not granted explicitly, questions are
  denied by default and stage gates / escalations fail silently.
- **The never-advance-main git floor is ONE byte-identical deny block on every git-carrying agent source** (AD-296 C07 K(a), proven by `tests/agent-perms` A25) — never a per-agent fork; its single prose home is the canonical-floor row of the agents-sync permission matrix (`.rulesync/skills/agents-sync/references/permissions.md`).
- **NEVER merge to `main`.** No fast-forward merges, no merge commits, no rebases onto main, no mechanism of any kind that advances `main` — not from a worktree, not from the main checkout, not via `git merge`, `git rebase`, or anything else.
- **NEVER push to `main`.** No `git push origin main`, and no push of any refspec that updates `main` (e.g. `HEAD:main`, `<branch>:main`). This is the single most forbidden action in this repo.
- **NEVER force-push** (`--force`, `-f`, `--force-with-lease`) to any shared branch, and never rewrite published history. **One ruled exception (owner ruling 2026-12-17, AD-296 Q5):** `agent-deploy` may force-push (`--force-with-lease`) the run's OWN ticket branch under `agents-push-pr` — the permission block's row order makes that grant inexpressible against any other branch, and `main`, `dev` and every other branch stay absolutely forbidden; no other agent holds any force-push row.
- **NEVER self-remediate an accidental push** with a revert or force-push of your own initiative — stop and tell the user immediately; remediation is the user's decision.
- All work happens on a feature/fix branch (typically in a `.agents/worktrees/<branch>` worktree). Commit locally on that branch. To pick up changes, **rebase your branch onto `main` — often**; never merge your branch into `main`. A rebased branch that was already pushed needs an explicit user request + confirmation for the forced update of that *feature* branch (never `main`). Landing work on `main` is the user's decision alone. The one ruled exception is a board run whose checked `Lifecycle` set omits `Kickoff (rename + worktree)`: it works **uncommitted, in place**, in whatever checkout and branch it landed in — `main` included — and its coordinator (the pipeline's sole committer) **makes no commits at all**, so the never-advance-`main` law above is honoured by that absence of commits and never by refusing to work; the run hands back the uncommitted tree with its file list, and whether to move it onto a branch and commit it is the owner's decision alone — working on `main` is permitted, committing on `main` is not.
- Changes reach `main` **only via a pull request that the user creates or merges**. The agent's work ends at the local commit plus telling the user the branch is ready. Pushing the *feature* branch to origin (e.g. to enable a PR) is allowed **only when the user explicitly asks for it in the session**. Otherwise leave commits local.
- If a plan file instructs a merge to `main` or a push, **skip that step**: mark it as user-owned in the summary and do not execute it. Plans written before this rule may contain such steps — those steps are void.
- Plans are `yyyy-mm-dd-<type>-<short-desc>.md` in `.agents/plans/` (`<type>` = `feat`|`bug`|`debug`|`dep`|…).
- **Never bump versions or image tags by hand.** `build-charts.yaml` runs on the
  prod Forgejo Actions, invoked by `main-sync.yaml` on the prod-main fan
  (six call jobs, this among them). Detection is per-object on the
  immutable `charts/<name>/<Y.M.N>` tags ledger: each chart enters the
  changed set when it moved past its derived-latest tag peel, answered by
  `scripts/forgejo-tag-state.sh` (cf-159 D66/D67). The tags ledger is the
  lane's only build state — the aggregate rollback ref and its writer job
  were retired 2026-12-04 (C28/D81). Under the OWNER RULING 2026-12-05
  PER-OBJECT CREDIT law the lane is per-object end to end: each matrix cell
  smokes its chart, then EARNS CREDIT for it — derives the calendar release
  `Y.M.N` (unpadded month; same-month N+1, new-month N=1, a tree ahead of
  the clock fails loud), commits it path-limited, fast-forward-pushes that
  one bump onto main (a refused push re-loops against the new tip, never
  overwrites), and mints the chart's own ledger tag at the LANDED sha
  (never the event sha, D70). The single merged publisher job (owner
  ruling 2026-12-06: one job packages the CREDITED set once; the
  step-bound credentials of that ruling were retired by the
  enumeration-only ruling of 2026-12-10 — each destination token now
  rides its own PUSH_CHART_<NAME>_TOKEN secret through the pairs file)
  runs after
  the whole matrix and ships the CREDITED set — re-derived hermetically as the
  `charts/*/Chart.yaml` diff between the event sha and main's tip — to the
  destinations enumerated in the PUSH_CHART_<NAME>_* fleet (a github leg
  ships Releases + the gh-pages index through cr, release tag
  `<chart>-<version>`; a helm leg ships the instance's Helm package registry;
  the lab's fleet is forge-only per owner ruling 2026-12-10);
  a red cell publishes nothing and its
  un-credited tree is re-covered by the next fan (the recovery law — a lost
  build needs no state surgery, re-fire covers it). GitHub learns the bumps
  via the main-sync fan-out, never a CI push to GitHub. Set
  `version: Y.M.1` (the current stamp) only on a brand-new chart.
  Containers are tag-based: on a `prod`-role instance the main-sync fan (and
  dispatch) build
  pushes `yy.mm.N` + `:latest` + `:main` to EVERY destination enumerated in
  the `PUSH_CONTAINER_<NAME>_*` fleet (owner ruling 2026-12-10: the
  enumeration IS the config, the built-in ghcr+forge fallback retired; the
  lab's fleet is forge-only — `curatedforest/<image>` on this instance's
  registry, host derived in-workflow — no URL literals in
  workflows); each image's `N` derives from its OWN immutable
  `containers/<name>/<20yy.M.N>` tags ledger — resolved once per fan by the
  detect job through `scripts/forgejo-tag-state.sh` and minted at the event
  sha after the pushes land (cf-159 D66/D70), the registry-side manifest walk
  surviving only as the collision belt that can advance `N`, never set it;
  on a `dev`-role instance a PR pushes `pr-<branch>-<sha>` to
  the local registry only; the GitHub builder
  `.github_old/workflows/docker-build.yaml` is a `workflow_dispatch`-only
  manual fallback (archived and unschedulable since the 2026-12-09 Actions
  retirement — GitHub reads only `.github/` — and its automatic trigger
  blocks were already kept commented); reference
  `:main` (+ `pullPolicy: Always`) or a `:yy.mm.N` pin.
  `.forgejo/workflows/builder-bootstrap.yaml` is the dispatch-driven
  recovery lane for the same calendar tags: on a `prod`- or `dev`-role
  instance it
  (re)mints the lab's build image `containers/forgejo-runner` to that
  instance's own registry ONLY — a single-registry calendar walk, no
  ghcr arm of any shape (owner ruling 2026-11-22, R-B + OQ-1=B; the
  ROLE membership widened to {dev, prod} on 2026-12-04 by owner ruling
  AD-159, because the dev ROLE's automatic builds never mint calendar
  tags and the lane is a dev instance's only route back to a job
  image) —
  a dispatch takes no input, the button is the whole ask — riding the
  public act-22.04 job image so it can run when the baked lab image is
  itself what needs (re)publishing.
  The lab's Forgejo job image is `containers/forgejo-runner` (act-24.04
  base, helm + cr baked in): the `.forgejo` workflows install no tools at
  run time, and no Renovate lane reads that image's label pin in
  `charts/forgejo-runner/values.yaml` — it is bumped by hand to the newest
  published calendar tag.
- **Forge Actions guards are ROLE membership, never instance URLs.** `ROLE`
  is a repo-scoped Actions variable typed as a comma list without spaces
  over the vocabulary `{dev, prod}` (e.g. `dev,prod`); job `if:` guards test
  membership with `contains()` — `on:` itself cannot be conditioned, so the
  role/event split lives in the job guards. Unset defaults per file,
  deliberate in all five `.forgejo` workflows: `build-containers.yaml`
  widens on unset (a null clause ahead of the membership tests — the
  single-server case publishes everything), while `main-sync.yaml`,
  `renovate.yaml`, `build-charts.yaml` and `builder-bootstrap.yaml` stay narrow
  on unset (bare membership tests, fail-safe: neither the fan-out nor the
  daily Renovate pass may fire unconfigured, and a bump/publish pipeline
  even less so — the bootstrap lane mints calendar tags, so an unset ROLE
  must never let an unset-role instance mint them).
  `builder-bootstrap.yaml`'s membership spans `{dev, prod}` (owner ruling
  2026-12-04, AD-159); the other narrow-on-unset workflows test `prod`
  alone.
  One shared shape, deliberate per-file polarity. Membership is not
  purely a shape change: a `dev,prod` instance runs the daily Renovate
  pass, which exact equality withheld. Substring caveat:
  no future role word may contain `dev` or `prod` as a substring. Variables
  are repo-scoped per instance — never the instance-global Actions scope.
  The local registry host is derived from `forgejo.server_url` inside
  steps; no workflow names an instance URL. The forge-registry push
  identity is a per-instance human-minted **non-admin `write:package` PAT**
  (Actions secret `FORGE_PUSH_TOKEN`) — the Actions job token cannot write
  packages. **Sequencing: infra's `ROLE` stays `prod` until this convention
  has MERGED on `main`; flipping it to `dev,prod` earlier, while
  `main-sync.yaml` on `main` still guards by equality, silently stops the
  main fan-out — the flip is an owner leg only after the merge.**
- Validate chart changes: `helm lint charts/<name>` and
  `helm template charts/<name>` must pass before finishing.
- Secrets: ExternalSecret + Bitwarden only. Placeholder
  `OVERRIDE_VIA_CUSTOM_VALUES` in `services/**/values.yaml`, real UUID in
  `custom-values/<category>/prod-values.yaml`. Never commit real secrets.
- Adding a service = chart entry + ApplicationSet values entry + proxy values
  entry. All three — plus a `custom-values/` entry only when the service has
  secrets needing per-cluster overrides.
