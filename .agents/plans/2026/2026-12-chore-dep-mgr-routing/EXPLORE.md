# EXPLORE.md — AD-347 routing grounding

## Scout section: coord→agent-dep-mgr routing grounding (the card's one ask)

Read order followed: `.rulesync/**` sources first, generated mirrors reported alongside. Worktree: `/home/coder/SpencersLab/.agents/worktrees/ad-347-chore-dep-mgr-routing` (branch `ad-347-chore-dep-mgr-routing` off main@108ca1f9).

### 1. The prior ruling — every home of the "ONLY on request" posture

Canonical source (`.rulesync/rules/overview.md`, the AGENTS.md generator):

- L174-182: "`agent-dep-mgr` is the renovate follow-up worker (AD-296 C12) — it walks the new and updated renovate PRs after the nightly renovate pass, assesses deployment risk and POSTS its findings on each PR (never merges, closes or rebases one), owns the changelog duty ladder (`pipeline-role-dependency`), and routes research/exploration asks back through the coordinator — on a scheduled run with no coordinator the ask rides its RESULT and the card comment, it never spawns; the coord family launches it ONLY on request (the nightly walk itself is the scheduled run's);"
- L159: the agent-id enumeration row (`agent-{coord-local,…,dep-mgr,…}`).
- L477: the renovate-followup loop row (`agent-dep-mgr`, nightly `0 8 * * *`).
- L623: the `global-renovate` MCP table row.

Generated mirrors (REPORT ONLY — never hand-edit; `rulesync generate` owns them):

- `AGENTS.md` L165, L180-187 (the same "ONLY on request" sentence, split across lines), L483, L629.
- `.opencode/agents/agent-coord-local.md` L398 (subagent allow row) + L457 (roster line: "`agent-dep-mgr` — the renovate follow-up lane; launched ONLY on request (the nightly walk itself is the scheduled run's, not the coord's — AD-296 C12).").
- `.opencode/agents/agent-coord-pr.md` L421 + L483 (same pair).
- `.opencode/agents/agent-board-coord-local.md` L399 + L479 (same pair).
- `.opencode/agents/agent-board-coord-pr.md` L422 + L505 (same pair).
- `.opencode/skills/pipeline-role-coord/SKILL.md` L19 (dep-mgr-lane test exception), L100 (fleet table), L107 (launch roster — see §2).
- `.opencode/skills/pipeline-role-plan/SKILL.md` L65, `.opencode/skills/pipeline-role-test/SKILL.md` L31, `.opencode/skills/pipeline-models/SKILL.md` L86, `.opencode/skills/pipeline-role-dependency/SKILL.md` L34, `.opencode/skills/boards/SKILL.md` L76 + L251, `.opencode/skills/agents-sync/references/permissions.md` L37/L40/L42.
- Hand-written (not generated): `.opencode/plugin/dep-mgr-posture/index.ts` — `AGENT_KEY = "agent-dep-mgr"` (L28), posture injection on model calls.

The ruling is AD-296 C12 (2026-12-17); its provenance also sits in `.rulesync/skills/agents-sync/references/permissions.md` L37 (the agent-dep-mgr matrix row).

### 2. The coord's routing duty today (`.rulesync/skills/pipeline-role-coord/SKILL.md`)

Hard-rules launch roster, L107 (quoted):

> "You may only launch `agent-plan`, `agent-explore` (…), `agent-research`, `agent-test`, `agent-dev` (the implementer slot every variant grants), `agent-deploy` (…), `dev` (the standalone second implementer — … only as the step-5a escape hatch), `agent-dep-mgr` (the renovate follow-up lane — and ONLY as a launch you make on request: the nightly walk itself is the scheduled run's, AD-296 C12), and `agent-review`. This is the whole union across the family: your own variant's set is its agent source's `## Callable subagents` section, …"

Fleet-usage table row, L98 (quoted):

> "| `agent-dep-mgr` | the nightly post-renovate dependency lane (C12) | like `agent-deploy` |"

Also in this file: L19 (step 3 Tests hand-off carries the dep-mgr-lane exception — "when the run's lane is dep-mgr the launch text NAMES THE LANE and the session writes no tests at all"); L65 (research-findings sharing duty "has a home in the dependency skill (`pipeline-role-dependency`)").

The card's "dep work falls through to the planner/plan lane": NO explicit routing text sends dep/renovate work to `planner` anywhere. Grounded facts a planner must weigh:

- `planner` appears in pipeline-role-coord only as (a) fleet-table row L85 (`| `planner` | standalone one-shot planning | read-only git, no commits |`) and (b) the question-triage "planner consult" rung (L56, L58: "launch (or continue) the `agent-plan` session for that judgement"). Neither is dep routing.
- `.rulesync/skills/role-planner/SKILL.md` L89-90: `dep` is merely a plan-naming type token ("`dep` (dependency update)") — no routing.
- `.rulesync/subagents/planner.md`: zero matches for `renovate|dep-mgr|dependency`.
- The actual fall-through mechanism: the boards skill's default loop. `.rulesync/skills/boards/SKILL.md` L724: the reconciler's renovate-sweep cards land in **Low Priority** "because coord pickup IS the consumption mechanism there" — i.e. a dep card picked up by a coord runs the standard default stage loop (agent-plan → agent-test → agent-dev → agent-review); no stage in the Stage map routes it to `agent-dep-mgr`, and the coord may only launch agent-dep-mgr ON REQUEST. That absence (no dep-mgr stage/route in the default loop) is where the card's fall-through lives.
- AD-308 note (boards L16): agent-created update-processing cards carry creation defaults `Interactive` = `None` + `Difficulty` = `Easy`.

### 3. Coord family `## Callable subagents` rosters — agent-dep-mgr row present on ALL FOUR

Each file's frontmatter carries the `subagent agent-dep-mgr allow` row AND the prose roster line. Per file (source paths under `.rulesync/subagents/`):

- `agent-coord-local.md` — frontmatter subagent rows L432-473 (`subagent * deny` baseline, then allows: agent-plan, agent-test, agent-dev, dev, agent-review, agent-research, agent-explore, agent-deploy, agent-dep-mgr at L471-473 with comment "AD-296 C12: the renovate follow-up lane — launched ONLY on request"); roster section L528-542, dep-mgr line L540: "- `agent-dep-mgr` — the renovate follow-up lane; launched ONLY on request (the nightly walk itself is the scheduled run's, not the coord's — AD-296 C12)."
- `agent-coord-pr.md` — subagent rows L462-498 (same set, dep-mgr allow at L498); roster L557-571, dep-mgr line L569 (identical text).
- `agent-board-coord-local.md` — subagent rows L436-472 (same set, dep-mgr at L472); roster L562-576, dep-mgr line L574 (identical text).
- `agent-board-coord-pr.md` — subagent rows L462-498 (same set, dep-mgr at L498); roster L591-605, dep-mgr line L603 (identical text).

So YES — agent-dep-mgr already has a subagent row on every coord variant; the "ONLY on request" qualifier lives in the frontmatter comments, the roster lines, and the two skill surfaces, NOT in the permission rows (the rows are plain allows).

### 4. `.rulesync/subagents/agent-dep-mgr.md`

- Frontmatter permissions (L9-450): edit `*` allow minus test paths (`charts/**/tests/**`, `containers/**/tests/**`, `tests/**` deny), `.agents/plans/*/*` deny, `.rulesync/**` ask, `.rulesync/rules/**` + `.rulesync/skills/**` allow, `.rulesync/subagents/**` DENY (explicit, replaces deploy's cf-140 C02 grant — "this role is not a dev lane and never edits an agent definition"), AGENTS.md/`.opencode/{agents,commands,skills}/**` deny, `.agents/notes/**` allow; read `*`; `subagent *` deny (L150-152 — it never launches); `question *` allow; shell = git read/commit/push tail (ticket branch force-with-lease allowed, main/dev denied last) + the two forge curl rows (L172-174: `curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*`) + `git credential fill*`; MCP: `admin*` deny, `readonly*`/`global*`/`dev*` allow + explicit `global-renovate*` allow (L427-429); workspace-isolation rows (worktree list/remove, session move).
- MUST-load skills (L460-462): `/pipeline-conventions`, `/pipeline-role-dependency`, `/dependency-management`; plus conditional `/container-creation` or `/helm-chart-creation` when a PR touches `containers/` or `charts/` (L464). All three exist: `.rulesync/skills/pipeline-conventions/`, `.rulesync/skills/pipeline-role-dependency/`, `skills/dependency-management/`.
- Contract-skill reference: "Your contract is `pipeline-role-dependency`" (L468) — the skill exists at `.rulesync/skills/pipeline-role-dependency/SKILL.md` (frontmatter: "Role contract for the renovate follow-up worker (agent-dep-mgr) … MUST-loaded by agent-dep-mgr"). The skill-firewall deny rows (L121-146) deny all eight other `pipeline-role-*` contracts.
- Role body (L452-485): the walk is read-mostly; writes = PR comments, changelog comments, the AD-297 ready-flip (`WIP: ` title strip); Low Priority queue = tracking artifact only (AD-298); worktree law (L472); "you launch none of them (`subagent` is denied)" (L474).

### 5. Planner — nothing routes dep/renovate work to it today

- `.rulesync/subagents/planner.md`: no matches for `renovate|dep-mgr|dependency|dependenc` (grep).
- `.rulesync/skills/role-planner/SKILL.md`: single match — L90, the `dep` plan-type naming token only.
- Coord sources: `dep-mgr` appears only as the allow row + roster line + "ONLY on request" comments (§3); `planner` only as fleet row / triage rung (§2). No dep→planner routing exists in any surface checked.

### 6. Twin law — coord family file list

Four sources, two pairs: (`agent-coord-local.md`, `agent-coord-pr.md`) and (`agent-board-coord-local.md`, `agent-board-coord-pr.md`). The literal `# Twin law:` comment exists in-source only on the dev/admin pair (`.rulesync/subagents/dev.md` L619, `admin.md` L618: "every row here is identical to … except the … effect; shared rows move on both in one commit"). For the coord pairs the same-commit discipline is carried by: (a) AGENTS.md L191-196 ("the remaining `-local`↔`-pr` pairs move shared rows in one commit — their in-source Twin-law comments are the survivors" — the survivors being the dev/admin pair plus the roster-section law below), (b) each coord file's roster intro (e.g. agent-coord-local.md L530): "The ids below are exactly this file's `subagent` allow rows — the frontmatter is the authority … A change to those rows moves this list in the same commit.", and (c) the per-line twin-duty comments on `agent-deploy` rows (local L539/pr L568). The dep-mgr subagent allow rows are byte-identical across all four files (same resource, same comment block), so any edit to the posture must move all four in one commit, frontmatter row + roster line + the two skill surfaces (§2) together.

### 7. Tests pinning coord rosters / the fleet table

`tests/agent-perms/surface.sh` (family.py is embedded in it; `tests/agent-perms/family.py` does not exist as a file):

- **A12 roster arm** — `roster` op (L770-818): asserts each coord source's subagent allows == sorted([agent-plan, agent-test, <slot>, agent-review, agent-research, agent-explore] + [agent-deploy if `.rulesync/skills/pipeline-role-deploy/SKILL.md` exists] + **[agent-dep-mgr if `.rulesync/subagents/agent-dep-mgr.md` exists]** (L795-799: "AD-296 C12: the coord family launches agent-dep-mgr on request (the deploy-era-gate precedent — the row exists iff the lane does)") + codeslot `dev`), plus the leading `subagent * deny` row and the dev-slot position rule. Fired at L1767-1768 across the four coord variants (+mirrors), negative controls at L1863/L1884.
- **A13** (L1911-2050): retired-path absence in roster lists + "AGENTS.md/rules roster row era-correct".
- **A16** (L2508-2510): pins the permission-bearing source COUNT at 19 ("plus agent-dep-mgr in C12; the mirror rides A16's own mirror loop") — a new source or removal moves it deliberately.
- **A15** (L2253, L2394-2460): pins the `pipeline_*` allow rows on the four board-coord files (one sha256 across the pair) and the plugin/roster/skill three-way parity — untouched by a dep-mgr posture edit, but red if the coord roster shape changes.
- **A25** (referenced in permissions.md L40): the canonical 63-row git floor parity — NOT roster-related; listed here only because the card's brief named it.

`tests/agent-dep-mgr/surface.sh`: pins agent-dep-mgr's own source — G3 (L177-196): "subagent DENIED (it never launches) and an explicit question allow", on source AND mirror; MUST_NOT = an `edit .rulesync/subagents/** allow` row (L96), DELTA_ALLOW = the deny row (L97); L258 regex `never (spawns?|launches?)`. Plus `ad-297-ready-switch.sh` and `ad-320-worktree-context.sh` (both read `.rulesync/subagents/agent-dep-mgr.md`).

Implication for the card: any change to the coord roster/permission rows must keep A12's exact-set assertion green (the want-set includes agent-dep-mgr unconditionally-iff-file-exists), and A16's count stays 19 unless sources are added/removed.

### Gotchas / open observations

- The `.opencode/skills/**` and `.opencode/agents/**` mirrors are tracked and regenerated; a posture edit edits `.rulesync/**` sources then runs `rulesync generate` (commit sources + generated together).
- `.rulesync/skills/pipeline-role-coord/SKILL.md` L107's roster union line and the four source roster lines carry the SAME "ONLY on request" wording in three forms (skill hard rule, roster bullet, frontmatter comment) — a wording change must move all three shapes in all files.
- No EXPLORE.md/RESEARCH.md/STATE.json existed in the ticket folder before this run (folder created by this scout).