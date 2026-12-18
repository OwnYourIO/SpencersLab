# EXPLORE.md — AD-294 "Renovate Skills"

Multi-scout shape per `pipeline-conventions` (one named section per scout, each
appending only its own section). Single scout for this run.

## Scout: renovate-surface grounding (AD-294 "Renovate Skills")

Card: WeKan AI-Dev `Y7xtatnrrqEYzv24i`, labels `Pipeline: CICD`,
`Provider: Local`, description EMPTY — the title is the whole request. All
paths repo-root-relative under this worktree.

### 1. Renovate surfaces

- **`renovate.json`** (717 lines, JSON, top-level keys: `$schema`, `extends`,
  `timezone`, `ignoreTests`, `labels`, `prHourlyLimit`, `prConcurrentLimit`,
  `semanticCommits`, `constraints`, `gitIgnoredAuthors`, `customManagers`,
  `customDatasources`, `packageRules`). No top-level `managers` key —
  customManagers + built-ins. 50 packageRules; recurring shapes: changelog
  `sourceUrl` rules (llama-swap, alpine/helm, wekan, ilias…), the calendar
  rule `ghcr.io/ownyourio/*`, versioning rules (`^unified-vulkan-(?<major>\d+)$`
  per the dependency-management skill, `semver-coerced` for wekan per cf-166
  D33). Evidence: `python3 json.load` key/Counter dump.
- **`.forgejo/workflows/renovate.yaml`** (97 lines) — nightly pass: cron
  `17 6 * * *` + `workflow_dispatch`, job guard `if: contains(vars.ROLE, 'dev')`
  (deliberately NARROW on unset — the fail-safe class), container job on pinned
  `ghcr.io/renovatebot/renovate:45.39.1-full` (immutable full-patch pin +
  digest comment; self-updated by Renovate's own github-actions manager, D12/D13
  no-annotation law), env `RENOVATE_PLATFORM=forgejo`, secrets
  `RENOVATE_TOKEN` / `RENOVATE_GITHUB_COM_TOKEN`, var `RENOVATE_GIT_AUTHOR`,
  `RENOVATE_BINARY_SOURCE: global` declared (cf-55 C12 stale-lock class).
- **Tests: `tests/renovate/`** — 19 bash suites: per-dep changelog/sourceUrl
  rule pins (`debian/docker/external-dns/mariadb/n8n-changelog-rule.sh`,
  `ad-234-ilias-sourceurl-rule.sh`, `catthehacker-changelog-url-rule.sh`,
  `toolhive-oci-depname-rule.sh`, `github-runners-hold-rule.sh`), pin-extraction
  guards (`dockerfile-pins.sh`, `chart-pin-extraction-guard.sh`,
  `services-values-pins.sh`, `chart-yaml-legs.sh`, `chart-lock-consistency.sh`),
  infra pins (`reloader-pin.sh`, `kubernetes-mcp-version-floor.sh`,
  `system-upgrade-controller.sh`, `forgejo-move-config.sh`), and one comment-
  draft contract (`ad-234-comment-pr70.sh`). Note: the dependency-management
  skill's own line "forgejo-renovate.sh t8 rule count 12→34, stale since
  cf-166" (`skills/dependency-management/SKILL.md:199`) names a script that no
  longer exists in the tree — a stale doc reference, candidate cleanup.
- Plan folders also carry per-ticket renovate contract tests
  (`tests/ad-238-…/surface.sh`, `tests/ad-278-…/bump-pair.sh` etc.).

### 2. Skill surfaces around renovate

- **`skills/dependency-management/SKILL.md`** (245 lines) — the repo's renovate
  knowledge skill. Sections: When to use / research workflow / Where versions
  are pinned / **Renovate changelog mechanics (and the traps)** / Renovate
  config options that matter / **Tooling (MCP surfaces)** (`global-renovate`:
  validate_config, test_package_rules, resolve_config, explain_config, dry_run)
  / **The dependency-manager lane (AD-296 C12)** / three Known-findings
  sections (AD-207 llama-swap, AD-214 alpine/helm, AD-235 seaweedfs) / Prior
  art. Seeded by `e8ca79354` "AD-207: llama-swap changelog-tracking rule +
  dependency-management skill (#280)", touched by AD-214/AD-235 dep merges.
- **`.rulesync/skills/pipeline-role-dependency/SKILL.md`** (46 lines) — role
  contract for the renovate follow-up worker: the walk (readonly-forgejo PR
  list → diff → risk class), comment duty (POST findings, never merge/close/
  rebase), five-rung changelog ladder with two-round exit, routing law
  (asks ride RESULT; never spawns). MUST-loaded by agent-dependency-manager.
- Other `.rulesync/skills/*` mentioning renovate: `boards` (agent roster row
  for agent-dependency-manager + the "Intake assistant and skill packs"
  section at L739 that names task-relevant skill packs for card intake),
  `pipeline-models`, `pipeline-role-coord`, `pipeline-role-plan`.
- **`.agents/skills/` (third-party)**: only `ci-cd/references/best_practices.md`
  mentions renovate (incidental). No third-party renovate skill exists.
- Self-authored skill dirs (`skills/`): only `dependency-management` is
  renovate-related; `container-creation` and `helm-chart-creation` carry
  renovate-pin conventions as references.

### 3. The renovate follow-up lane (what exists vs definition-only)

- **`.agents/loops/renovate-followup.md`** (39 lines) — EXISTS but
  `enabled: false`, `schedule: 0 8 * * *` (~1h43m after the 06:17 renovate
  cron), `model: <PLACEHOLDER: owner-ruled runner literal>` (Q11 placeholder
  is the shipped value; a resolved model id is the FAIL G6/S6 catch),
  `agent: agent-dependency-manager`. Owner legs: task creation,
  sha256 loopFingerprint approval, enabling — all owner-owned; scheduler
  hygiene keeps every loop `enabled:false` through AD-296 final review.
- **`.opencode/agents/agent-dependency-manager.md`** (435 lines) — agent
  DEFINITION shipped by AD-296 C12 (created in
  `2026-12-chore-agent-fleet-cleanup/chunks/C12.md`); edit `*` minus
  tests/charts-tests/plans, rides the code tier per Section M's model-tier
  sentence.
- **`pipeline-role-dependency`** contract skill — exists, listed in the
  generated `.opencode/skills/` tree.
- Test gate: `tests/agent-dependency-manager/surface.sh` exists.
- So the lane is FULLY DEFINED (loop file + agent + contract skill + test) and
  fully DEFECTIVE-RUN (loop disabled, model placeholder, scheduler tasks are
  owner legs) — nothing in it needs authoring, only owner enablement.

### 4. Recent plans/folders touching renovate (one-line digests)

- `2026-12-cf-166-feat-renovate-release-notes` — 23 packageRules added
  (sourceUrl/changelogUrl), inert regex manager retired, baseChartVersion
  adjacency fixed; its `RESEARCH.md` + the unmerged branch
  `origin/cf-166-feat-renovate-release-notes` are cited as prior art in the
  dependency-management skill (which records its forgejo-renovate.sh line as
  stale).
- `2026-11-cf-135-feat-renovate-forgejo` — moved Renovate from the GitHub app
  into `.forgejo/workflows/renovate.yaml` and zeroed the PR limits.
- `2026-11-cf-95-bug-fix-renovate` — fixed three renovate.json config bugs +
  dead upstreams; established the `tests/renovate/` bash-suite pattern.
- `2026-12-chore-agent-fleet-cleanup` (AD-296) — C12 created the
  agent-dependency-manager agent + renovate-followup loop +
  pipeline-role-dependency skill (the lane above).
- Numerous `2026-12-*-dep-*` / `2026-12-ad-*-dep-*` folders — per-PR dep
  tickets that ride the dependency-management skill and its contract tests
  (AD-207/214/234/235 lineage).

### 5. Candidate interpretations of "Renovate Skills" (planner decides)

- **A — Refresh/expand `skills/dependency-management`** (the renovate
  knowledge skill): supports — it is the repo's only renovate skill, carries a
  known-stale line (forgejo-renovate.sh ref, L199), its Known-findings
  sections accrete per ticket, and the card is a `chore` (maintenance-class)
  under `Pipeline: CICD`. Undercuts — no explicit gap list anywhere names it
  as owed.
- **B — Author the skill PACK for the renovate follow-up lane**: undercut as
  NEW authoring — the pack already exists complete (loop + agent +
  `pipeline-role-dependency` + surface test, all AD-296 C12). Survives only
  as "polish the pack", which A and C subsume.
- **C — Wire renovate skill loading into board intake**: the `boards` skill's
  "Intake assistant and skill packs" section (L739) is where task-relevant
  packs get named per card class; a chore ensuring renovate-labeled/dep cards
  load `dependency-management` rides there. Supports — one grep-visible hook
  point exists; undercuts — no evidence it is currently missing the mapping.
- **D — Enable/launch the follow-up lane itself**: undercut — the loop is
  `enabled:false` with an owner-ruled placeholder model line and every
  scheduler toggle is owner-owned (AD-296 C12 owner legs); an agent cannot
  close that gap, and the lane is definition-only by design.
- **E — Renovate CONFIG work (renovate.json rules/tests)** mislabeled "skills":
  undercut by the title's plain reading and the `chore` type; config work in
  this repo has always been per-dep `dep` tickets, not `chore` skills work.

Grounding suggests A (with C as its wiring rider) is the most plausible, but
the description is empty and this is the planner's call.

### Gotchas for whoever plans this

- `.rulesync/skills/` is the SOURCE; `.opencode/skills/` is generated — any
  skill edit must go through `.rulesync/` + `rulesync generate`
  (AGENTS.md hard rule; `rulesync generate --check` gates CI).
- `skills/` (self-authored, tracked) vs `.agents/skills/` (third-party,
  skills-lock.json pinned) — do not hand-edit the latter.
- Comment work triggers the `comment-slop` skill and `aislop` gate
  (AGENTS.md); `tests/renovate/` suites are the designed validation net for
  anything touching renovate.json — `PATH=$HOME/.local/bin:$PATH` for helm
  tools per the agent-shell recipe.