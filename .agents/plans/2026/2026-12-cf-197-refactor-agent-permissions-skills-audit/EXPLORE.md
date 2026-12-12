# EXPLORE.md — AD-197 cf-197-refactor-agent-permissions-skills-audit

Scout grounding for **Phase 1 (read-only inventory)**. Written by `agent-explore`
on branch `cf-197-refactor-agent-permissions-skills-audit`, 2026-12-11. Every
claim below carries the file/line or command it was read from. This file grounds
*where things live and what the surfaces look like* — it is not the inventory.

Worktree: `/home/coder/SpencersLab/.agents/worktrees/cf-197-refactor-agent-permissions-skills-audit`
Host CLI: `opencode --version` → **v2.4.5** (cf-194 recorded the same; see §9).

---

## 1. `.rulesync/subagents/` — the agent SOURCES of truth

`ls | wc -l` → **36 files**, all `.md`. Full sizes measured 2026-12-11.

### 1a. Two mutually incompatible permission schema shapes coexist

This is the single biggest structural fact for the inventory.

| shape | key | row grammar | files |
|---|---|---|---|
| **V2 array** | `opencode.permissions:` (plural) | `- action: / resource: / effect:` triples | **27** |
| **V1 map** | `opencode.permission:` (singular) | nested maps — `read: allow`, `edit: {'*': deny, …}`, **`bash:`**, **`task:`** | **9** |

V1-map files (the whole `0-pipeline` SDLC family):
`0-pipeline.md`, `1-feature-generation.md`, `2-dependency-map.md`, `3-plan.md`,
`4-tdd.md`, `5-write-code.md`, `6-review.md`, `7a-docs-user.md`, `7b-docs-dev.md`.

Evidence: `.rulesync/subagents/3-plan.md:13-26` (`permission:` / `bash:` /
`webfetch: deny`), vs `.rulesync/subagents/agent-plan.md:9-10`
(`permissions:` + `- action: edit`).

V1 leftovers the inventory must decide on:
- `bash:` is the V1 shell key; every V2 file uses `shell`.
- `task:` is the V1 subagent key; V2 uses `subagent`.
- Two V1 files pin a model the repo does not use:
  `3-plan.md` and `6-review.md` carry `model: openrouter/qwen/qwen3.8-2.4t-a95b`
  (a provider not configured in `.opencode/opencode.jsonc` and not in
  `disabled_providers`). All 27 V2 sources carry **no** `model:` row.
- The V1 family's edit scopes name `features/{NNNN}_{slug}/…` — **there is no
  `features/` directory in this repo** (plan work lives in `.agents/plans/`).
  Those grants therefore match nothing here.
- The V1 family is the only one with `temperature:` rows (`0-pipeline.md:11` = 0,
  `3-plan.md:12` = 0.1).

The existing test lane already treats this as a known state, not an accident:
`tests/agent-perms/surface.sh` A16 ok-message reads *"the nine stage agents
verified permissionless"*, and A24 reads *"the 9 SDLC stage files carry no edit
row"*. So **27 + 9 = 36** is a pinned, load-bearing split.

### 1b. Row counts and baseline shape (all 36)

`denyAll` = the block opens with `{action:'*', resource:'*', effect:deny}`.

| file | mode | rows | denyAll baseline |
|---|---|---|---|
| 0-pipeline … 7b-docs-dev (9 files) | primary/all | V1 map | n/a (no array) |
| agent-coord.md | primary | 120 | **yes** |
| agent-coord-local.md | primary | 120 | yes |
| agent-coord-pr.md | primary | 127 | yes |
| agent-board-coord.md | primary | 126 | yes |
| agent-board-coord-local.md | primary | 126 | yes |
| agent-board-coord-pr.md | primary | 133 | yes |
| agent-board.md | primary | 16 | yes |
| agent-card-reconcile.md | primary | 24 | yes |
| agent-dev-deploy.md | all | 48 | no |
| agent-dev-deploy-pr.md | all | 55 | no |
| agent-dev-local.md | all | 48 | no |
| agent-dev-pr.md | all | 55 | no |
| agent-explore.md | all | 23 | no |
| agent-fuser.md | all | 34 | no |
| agent-plan.md | all | 23 | no |
| agent-research.md | all | 23 | no |
| agent-review.md | all | 23 | no |
| agent-test.md | all | 33 | no |
| ask.md | all | 14 | no |
| code.md | all | 88 | no |
| code-pr.md | all | 90 | no |
| debug.md | all | 18 | no |
| dev.md / dev-local.md | all | 47 | no |
| dev-pr.md | all | 52 | no |
| planner.md | all | 17 | no |
| review.md | all | 18 | no |

Two distinct authoring postures inside the V2 set:
- **Deny-all-then-narrow** — only the 8 primary-mode files (6 coord variants +
  `agent-board` + `agent-card-reconcile`). The law is stated in-source at
  `agent-coord.md:12-16`: *"last-match-wins is the whole ordering law"*.
- **Sparse allow over the project `ask` default** — all 19 remaining V2 files.
  `agent-explore.md` / `agent-plan.md` / `agent-review.md` / `agent-research.md`
  are near-clones (23 rows each, differing only in `websearch`/`list` and MCP
  tail): no deny baseline, `edit: '*' deny` + one path allow, `shell: '*' ask` +
  a read-only git allow-list.

### 1c. Redundancy / combine candidates already visible

- **`read` over-broad + re-listed**: every V2 file that has `read: '*' allow`
  also re-lists `read .opencode/skills/**`, `.agents/skills/**`, `skills/**`
  (`agent-explore.md:11-22`, `agent-plan.md:14-25`, …). Under a flat last-match
  matcher these three rows are dead code — nothing after them re-denies `read`.
- **The 6-row global fleet block** is byte-identical across all six coord
  variants (`agent-coord.md:52-71` and siblings).
- **The 51-row git deny floor** is identical across all six coord variants
  (`git checkout main*` … `git * worktree add * main*`, then `git * --force*`,
  `git * -f *`, `git * -P *`, then 12 exception re-allows). Verified identical
  by `diff` of `agent-coord-local.md` vs `agent-coord-pr.md`: the ONLY block
  delta is the cf-178 PR-transport pair, the push tail, and the roster slot.
- **`agent-plan.md` vs `agent-review.md`**: 23 rows each, differ only in
  description + body prose. Same for `agent-research.md` (23) — a 3-way
  near-triplet plus `agent-explore.md` (23) as a 4th.
- **`agent-explore.md` has `list: '*' allow`; `agent-plan.md`/`agent-review.md`/
  `agent-research.md` do not** — an unexplained asymmetry among four otherwise
  identical read-only scouts/planners.

### 1d. Alias twin pairs (MUST be edited together, same commit)

Verified by `diff` — the alias pairs differ **only on lines 4 and 5**
(`name:` + `description:`), nothing else in the whole file:

| pair | diff |
|---|---|
| `agent-coord.md` ↔ `agent-coord-local.md` | lines 4-5 only |
| `agent-board-coord.md` ↔ `agent-board-coord-local.md` | lines 4-5 only |
| `dev.md` ↔ `dev-local.md` | lines 4-5 only |

The **`-pr` variants are NOT pure twins** — they carry real row deltas:

| pair | delta beyond name/description |
|---|---|
| `agent-coord-local` ↔ `agent-coord-pr` | +curl/`git credential fill` rows (`:134-144`), push tail replaces `git push*`+`git *push*` with 7 main/force/zero-arg rows (`:359-377`), roster `agent-dev-local`→`agent-dev-pr` + `code`→`code-pr` (`:389`, `:401`) |
| `agent-board-coord-local` ↔ `agent-board-coord-pr` | identical delta set to the coord pair (line numbers shifted) |
| `dev-local` ↔ `dev-pr` | push allow + 5 main/force denies (`:139-153`), `+ /pipeline-push-pr` MUST-load (`:203`) |
| `agent-dev-local` ↔ `agent-dev-pr` | PR-transport rows, `git add`/`git commit` deny→**allow**, push allow + 5 denies, `+ /pipeline-push-pr` (`:69` carries an explicit *"Twin law: this row is identical to agent-dev-local.md and must move with it in one commit"*) |
| `agent-dev-deploy` ↔ `agent-dev-deploy-pr` | same shape as the dev pair |
| `code` ↔ `code-pr` | `git push*` **ask → allow** + 10 main/force denies, PR-transport rows, `+ /pipeline-push-pr` |

`code-pr.md` carries the widest force tail in the repo (11 push rows) and is the
only file with `git * push*main*` (single space) where coord-pr uses
`git * push *main*` (double space) — the documented "double-space trap".

---

## 2. `.opencode/agents/` — generated output

- rulesync-generated; `.agents/agents` is a symlink to it
  (`ls -la .agents/` → `agents -> ../.opencode/agents/`).
- **36 files, `diff <(ls .rulesync/subagents/) <(ls .opencode/agents/)` → empty.
  Name parity is exact: no orphan source, no orphan output.**
- **`rulesync generate --check` → `✓ All files are up to date.` (rc 0)** — run
  live in this worktree; mirrors are current.
- **Source↔output permission parity: 36/36 exact.** Parsed every file's rows on
  both sides and compared; zero mismatches. Transform rulesync applies:
  - `opencode.permissions` → top-level `permissions` (nesting flattened);
  - `targets:` dropped; comments stripped;
  - key order normalised (`description`, `mode`, `name`, `color`, …);
  - **V1 `permission:` maps pass through VERBATIM** — rulesync does not
    translate V1→V2 (compare `.opencode/agents/3-plan.md:12-25`, still `bash:`).
- Spot-checked byte-for-row: `agent-coord` (120/120), `agent-explore` (23/23),
  `agent-dev-pr` (55/55), `planner` (17/17), `ask` (14/14), `code` (88/88),
  `agent-board-coord-pr` (133/133) — all identical.

Gotcha: **fixtures must read through the shape-aware accessor.** `.rulesync/`
sources nest rows under `opencode:`; the mirrors do not. cf-106
`FRICTION.md:35` records two "control bites" that were phantom because a fixture
used `fm.get("permissions")` on a source. Law from that entry: *"a fixture must
mutate through the accessor the checker reads."*

---

## 3. `.opencode/opencode.jsonc` — project config (1679 lines)

Top-level keys, with line numbers:

| key | line |
|---|---|
| `$schema` | 13 |
| `compaction` (`keep.tokens: 15000`, no per-turn manual compaction) | 18 |
| `mcp.servers` | 25 |
| `providers` (`gpu-ai` only) | 156 |
| `permissions` (array) | 1396 |
| `plugins` | 1659 |
| `disabled_providers` | 1660 |
| `default_agent` | 1666 |
| `skills` | 1667 |
| `tool_output` | 1677 |

### MCP roster — 9 project servers

`readonly-dev-kubernetes`, `admin-dev-kubernetes` (**`disabled: true`** — the only
disabled one), `dev-playwright`, `dev-renovate`, `dev-searxng`, `dev-boards`,
`readonly-home-wuulf-budget`, `admin-home-wuulf-budget`, `gpu-ai-mcp`.

The two `wuulf` rows and `gpu-ai-mcp` carry explicit `"oauth": false`
(`:109`, `:119`, `:144`) — the credential-free form; the comment at `:93-101`
explains that OpenCode v2.4.5 arms OAuth by default on remote servers and a
needs_auth state is sticky. `gpu-ai-mcp` (`:141-153`) is the cf-179 LiteLLM
gateway, **currently unreachable by design** ("that failed state is the deploy
reminder the owner ruled for, not a defect to fix").

`gpu-ai-mcp` is **not** in AGENTS.md's MCP table and no agent permission block
names a `gpu-ai-mcp*` action — a 9th server with zero grants anywhere.

### gpu-ai provider + model catalog

`baseURL: https://llama.spencerslab.com/v1`, `apiKey: {env:GPU_AI_API_KEY}`,
`headerTimeout`/`chunkTimeout` = 7 200 000 ms. **163 model rows** total.

- The runner model this ticket and the scheduled reconciler ride:
  **`.opencode/opencode.jsonc:1148-1154` —
  `qwen3.8-flash-next-radiance-long-context`, `"limit": { "context": 524288 }`,
  `body.priority: 0`**, plus `-urgent` (priority 3) and `-low` (0) siblings.
  Same id is the `model:` literal in **both** `.agents/loops/*.md` (see §6).
- 10 `route:*` ai-router alias rows (`:200-249`) are **PROVISIONED, NOT YET
  LAUNCHABLE** — the comment at `:182-199` states they resolve only once the
  endpoint reaches ai-router; today they fail discovery. All are 524288 except
  `route:dense-local` 262144 and `route:large-context` 1048576.
- `body.priority` trios: eight lanes, higher-wins ladder 9/8/7/6/5/4/3/2. Three
  vllm rows are commented out at the foot of the map (`:1360-1380`) with the
  separator deliberately inside the comment because strict JSON forbids a
  dangling comma — an edit hazard.

### Project `permissions` array (1396-1658) — 51 rows

Order is load-bearing and matches the documented broad→blanket→exception law:
1. `{action:'*',resource:'*',effect:'ask'}` **first** (`:1397-1401`);
2. blanket allows: `read *`, `glob/grep/list *`, ~28 named shell verbs, then
   **`shell: '*' → allow`** (`:1591-1595`);
3. exceptions last: `shell "*>*"` → ask (`:1596`), `external_directory *` → allow,
   `question`/`webfetch`/`websearch`/`doom_loop`(ask)/`codesearch`/`skill` allows,
   and the two playwright prefix rows (`:1637-1646`).

Consequences the inventory must not lose:
- The project shell baseline is **allow**, not ask. Narrow agents get their
  tightness only from their own appended block.
- `read *.env` / `*.env.*` are `ask` here (`:1406-1415`) — V2 agents re-deny them
  locally; V1 stage agents do not touch them at all.
- The comment at `:1630-1636` records that **23 bare `playwright_browser_*`
  rows stood here and matched nothing**, replaced 2026-10-27 by
  `dev-playwright_browser_*` + `global-playwright_browser_*`. **§4 shows those
  23 dead rows are still live in the machine-global file.**
- `default_agent: "plan"` (`:1666`) names a **built-in** OpenCode agent — there
  is no `plan.md` in `.opencode/agents/` (the repo's planner is `planner`). Do
  not "fix" this to `planner` without a ruling.
- `skills:` (`:1667-1671`) is
  `["/home/coder/CuratedForest.com/content/tech/home-assistant", "./.agents/skills", "skills/"]`
  — element 0 is a **hard-coded machine-local absolute path outside this repo**,
  in a version-controlled file. Fresh worktrees/machines silently get nothing.
- `tool_output.max_bytes: 100000` (`:1677-1679`).

---

## 4. `~/.config/opencode/opencode.json` — machine-global (221 980 B, JSONC despite the `.json` name)

**Read-only inspection. No agent edits this file** (AGENTS.md: machine-local,
owner-owned). Keys: `$schema`, `auto_collapse_reasoning`,
`terminal_command_display`, `code_edit_display`, `permissions` (15-372), `mcp`
(373-727), `disabled_providers` (728), `providers` (734-1240), `default_agent`
(1241 = `"plan"`, same as project), `skills` (1242), **`agents` (1248-3195)**,
`compaction` (3196), `plugins` (3203).
`~/.config/opencode/{agents,commands,skills}/` directories all exist and are
**empty** — the surfaces are inline maps.

### 4a. **18 legacy agent entries** in the global `agents:` map

`0-pipeline`, `1-feature-generation`, `2-dependency-map`, `3-plan`, `4-tdd`,
`5-write-code`, `6-review`, `7a-docs-user`, `7b-docs-dev`, `dependency-mapper`,
`docs-dev`, `docs-user`, `feature-generation`, `pipeline`, `planning`, `review`,
`tdd`, `write-code`. Every one carries `permissions: [` + `request: {`.

**10 of them collide by name with repo agents:**
`0-pipeline`, `1-feature-generation`, `2-dependency-map`, `3-plan`, `4-tdd`,
`5-write-code`, `6-review`, `7a-docs-user`, `7b-docs-dev`, **`review`**.
8 exist only here: `dependency-mapper`, `docs-dev`, `docs-user`,
`feature-generation`, `pipeline`, `planning`, `tdd`, `write-code`.

They are a stale pre-rulesync V1-era copy: model pins are
`anthropic/claude-sonnet-4-6` (7), `anthropic/claude-opus-4-20250514` (4),
`anthropic/claude-opus-4-1` (2), and their prose describes `features/{NNNN}_{slug}/`
artifacts and a *two-level* subagent hierarchy. `AGENTS.md` does not mention this
map at all. **Phase 1 must record which side wins per name** (project config
merges over global, so the repo files should, but nothing in the repo pins that
for these ten).

### 4b. Global `permissions` array — 71 rows (65 allow / 6 ask)

Actions: `shell` 31, `read` 4, `external_directory` 2, and **23
`playwright_browser_*` rows** (`playwright_browser_navigate`, `_snapshot`,
`_evaluate`, `_run_code_unsafe`, …) plus `webfetch`, `websearch`, `skill`,
`question`.

**Finding: the dead-row sweep of 2026-10-27 reached only the project file.** The
23 bare `playwright_browser_*` rows the project file says "stood here and matched
nothing" are still present in the machine-global array. They are the exact class
the project comment documents as inert.

### 4c. Global MCP fleet — 39 servers

`global-playwright`, `global-searxng`, `global-renovate`,
`readonly/admin-global-{homeassistant,wekan,grafana}`,
`readonly/admin-{gpu,ai-gpu,dev?→see 3,grow,home,infra,media,monitoring,proxy-local}-kubernetes`,
`readonly-{gpu,home,infra,grow}-postgres-*` (14 postgres rows total, incl.
`readonly-gpu-postgres-supabase`), `admin-media-argocd`.

Drift against AGENTS.md's table (which says "Keep these lists current"):
- `admin-media-argocd` — a service class the table never lists.
- `readonly-gpu-postgres-supabase` — not in the table's examples.
- The vocabulary line at `.rulesync/rules/overview.md:508` names clusters
  `… proxy-local, proxy-backup` — **no `*-proxy-backup-*` server exists**; and
  `proxy-remote` (overview.md:19) has no server either.
- `ai-gpu` exists in the fleet but has no postgres entry.

---

## 5. Hidden pipeline skills + the agents-sync matrix

### 5a. `.rulesync/skills/` — 25 skill directories, mirrored 1:1 into `.opencode/skills/` (25 entries, no orphans either way)

`SKILL.md` line counts for the contract surface:

| skill | lines | | skill | lines |
|---|---|---|---|---|
| pipeline-conventions | 55 | | pipeline-role-plan | 55 |
| pipeline-gates | 17 | | pipeline-role-research | 33 |
| pipeline-kickoff | 43 | | pipeline-role-review | 29 |
| pipeline-models | 132 | | pipeline-role-test | 29 |
| pipeline-push-pr | 149 | | pipeline-role-fuser | 47 |
| pipeline-role-coord | 76 | | pipeline-role-deploy | 42 |
| pipeline-role-dev | 36 | | agents-sync | see 5b |

Total pipeline-* = 743 lines. **There is no `pipeline-role-explore` skill** —
`agent-explore`'s contract is inline in its own body, and
`agents-sync/references/permissions.md` says so out loud: *"inline role contract,
no `pipeline-role-explore` skill yet"*.

Non-pipeline skills in the same dir: `aislop`, `boards`, `comment-slop`,
`plugin-lanes-ts`, `typescript-strict`, `agents-sync`, plus `role-{ask,code,debug,dev,planner,review}`
(the six **standalone** role contracts). Note the naming split: pipeline roles are
`pipeline-role-*`, standalone roles are `role-*` — the inventory should keep them
distinct, since coord's `skill` denies target only `pipeline-role-*`.

Hiding mechanism (`grep -rn hidden` finds nothing): a skill is hidden from
auto-selection via **frontmatter**, not a `hidden:` key —
`disable-model-invocation: true` + `metadata.opencode/autoinvoke: "false"`
(`.rulesync/skills/pipeline-conventions/SKILL.md:4-6`). Both survive generation
(key order differs: source `targets, disable-model-invocation, metadata`;
generated `metadata, disable-model-invocation`).

MUST-load `/skill` reference counts per source (from `grep -cE '^/[a-z-]+$'`):
board-coord trio 9/9/10, coord trio 8/8/9, deploy pair 6/7, dev pair 6/7,
`agent-plan` 6, `agent-review` 5, `agent-card-reconcile` 3, `agent-fuser` 3,
`agent-research` 3, `agent-test` 2, `agent-board` 2, **`agent-explore` 1**,
standalone 1-3, **V1 stage agents 0** (they name no skills at all).

**Live size hazard:** `.rulesync/skills/boards/SKILL.md` = **146 430 B** source /
**146 481 B** generated, against `tool_output.max_bytes: 100000`. cf-194 measured
129 592/129 643 on 2026-12-09; it has grown ~17 KB in two days and is now ~46 %
over the cap. Any skill the inventory merges into `boards` makes this worse.
Verify with `wc -c` **and** one real `skill boards` load.

### 5b. `agents-sync/references/permissions.md` — 340 lines, EXISTS, and is *current*

`find .rulesync/skills/agents-sync -type f` → `SKILL.md` + 4 references:
`permissions.md` (340), `pipeline-overview.md`, `plan-and-result.md`,
`syncing-to-other-repos.md`.

Currency: the matrix cites cf-196 (the `charts/wekan/rules/**` grant — verified
present in all three board-coord sources + `agent-board` + `agent-card-reconcile`),
cf-178 rulings 9 and 10 (verified present), the 2026-12-04 `-pr` commit repeal
(verified), and states *"agent-perms runs 24 ok and standalone-agents 12 ok at
HEAD"* — which I reproduced exactly (§8). **This matrix is not stale.** Phase 1
should treat it as the authoritative narrative and diff *reality against it*, not
the reverse.

**Internal contradiction inside this one file — the highest-value call-shape trap
for the inventory:**
- `permissions.md:5`: *"MCP tools are permissioned as `"<server>_<tool>"` with
  unsupported characters (like `-`) becoming `_` — so the pattern `readonly*`
  matches server `readonly-gpu-kubernetes`'s tools…"*
- `permissions.md:61`: *"MCP tool ids are `<config server name>_<tool-name>` with
  the server name verbatim, **HYPHENS INCLUDED** … a `dev_boards*`-style
  underscore respelling matches nothing and dies silently behind a deny-all
  (the D21 misbelief, corrected 2026-10-27…)"*

Line 61 is the corrected law and matches what every source actually does (all
grants use hyphen spellings). Line 5 is the surviving D21 misbelief. **Every real
MCP row in the repo uses hyphens**, so line 5 is the one to fix.

---

## 6. AGENTS.md-named paths — all confirmed present

`AGENTS.md` is generated from `.rulesync/rules/` (`00-comments-and-slop.md`
1 678 B + `overview.md` 48 353 B).

| named path | exists | note |
|---|---|---|
| `.agents/loops/card-reconcile.md` | ✓ 3 196 B | `enabled: true`, `model: gpu-ai/qwen3.8-flash-next-radiance-long-context`, `agent: agent-card-reconcile` |
| `.agents/loops/pipeline-worker.md` | ✓ 2 404 B | `enabled: false`, same model literal, `agent: agent-board-coord` (retired by cf-178 rulings 5+6) |
| `.opencode/plugin/card-runner/` | ✓ 19 `.ts` | `core.ts`, `registry.ts`, `registry-store.ts`, `reconcile.ts`, `firewall.ts`, `question.ts`, `compaction.ts`, `block-fetch.ts`, `block-hook.ts`, `alerts.ts`, `commands.ts`, `clock.ts`, `detect*.ts` (4), `forge.ts`, `index.ts`, `mount.ts` |
| `.opencode/plugin/aislop-gate/index.ts` | ✓ | hand-managed |
| `.opencode/plugin/question-notify/index.ts` | ✓ | **disabled at runtime** by `"plugins": ["-local.question-notify"]` (`.opencode/opencode.jsonc:1659`) — file present, plugin removed by declared ID (owner-disabled 2026-11-21) |
| `.agents/plans/templates/` | ✓ | `PLAN.md`, `STATE.json`, `DECISIONS.md`, `FRICTION.md`, `chunks/` — **no `CARD.yaml` template** (board runs only, coord-authored) |
| `.openchamber/project.json` | ✓ | validated by `tests/openchamber-project/` |
| `skills/` self-written | ✓ | exactly the 7 AGENTS.md lists |
| `.agents/skills/` third-party | ✓ | **71** entries, pinned by root `skills-lock.json` (17 853 B) |

Roster completeness check: **18** `agent-*` files + **18** non-`agent-*`
(9 V1 stage + `ask`, `code`, `code-pr`, `debug`, `dev`, `dev-local`, `dev-pr`,
`planner`, `review`) = 36. Every `agent-*` name AGENTS.md references resolves to
a file — zero orphans in either direction.

`.pipeline/` runtime dir is plugin-owned and **does not exist in this worktree**
(cf-194 §3 confirmed the registry is canonical at `/home/coder/SpencersLab/.pipeline/`,
outside the worktree).

---

## 7. Friction evidence — permission-denied / grant-hang incidents

92 `FRICTION.md` files under `.agents/plans/`; 59 mention
permission/denied/denial/grant. Ranked by hit count: cf-106 (11), cf-178 (9),
cf-164 (6), cf-140 (5), cf-58 (5), cf-11 (6). The recurring classes, worst first.

### Class A — **deny rows match operand TEXT, not the action performed.** (worst; recurring, and repeatedly misdiagnosed)

- `2026-12-cf-178-…/FRICTION.md:37` (**F35**) — *"`git commit` was revoked from
  the coordinator's shell grant mid-run … Three consecutive attempts … `Permission
  denied: shell`. It had worked ~15 times earlier the same day"* → **AMENDED
  (D92)**: *"At least five of this run's refusals — three of them mine — matched
  the deny row `git * merge *` on the **text** of the command … The 'return of the
  grant' was the coordinator unconsciously re-wording messages."*
- `…/FRICTION.md:38` (**F36**) — *"`git * merge *` denies any command whose string
  contains a space-delimited `merge` token: it refused commits whose messages
  described a merge, and it refused a **read-only grep whose pattern contained the
  token** … Two agents independently misread this as flaky grants."* Standing
  practice D92: *"(a) on any refusal, quote the command verbatim and check it
  against the generated deny rows before theorising outages"*. Marked **open**;
  *"the real fix is harness-owned: anchor such rows to argv position."*
- `2026-12-cf-164-…/FRICTION.md:30` — same class: *"What the refused texts share
  is guarded vocabulary in prose — the literal word `main`, and a tool name that
  the matcher also guards as an `npx` verb."*
- `2026-11-cf-106-…/FRICTION.md:61` — the original: *"the documented 'keep the word
  `push` out of git command strings' rule bit the coordinator's own commit
  message … the `git *push*` deny matches the whole command string, `-m` text
  included."*
- Verified live in-row: `git *push*` is the second-to-last row of all four
  non-`-pr` coord sources; `permissions.md:104` states the cost out loud.

### Class B — **the audit's own surface is un-writable by the pipeline.**

- `2026-11-cf-106-…/FRICTION.md:16` — *"`​.rulesync/subagents/**` is `ask` for
  dev/test/code and `deny` for coord (so **C04 has no unattended-executable
  path**)"*. **Corrected by my live read (§8c below): `agent-dev-local` and
  `agent-dev-pr` DO carry `edit .rulesync/subagents/** allow`** (cf-140 C05 added
  it, and `tests/agent-perms/surface.sh` A24 pins it). The friction line is
  pre-C05. `code`/`code-pr`/`agent-test` still fall to `ask`.
- `…/FRICTION.md:14` — *"an **unattended** subagent resolves `ask` to **deny**, so
  `node --test`, `bash tests/…`, `rulesync generate` and `npx aislop` are not
  runnable by the pipeline's own test/review sessions … open (ledger L1, by
  ruling)"*. Pinned by A19: **no agent may ever allow-list the validation
  battery** — widening it reddens the suite.
- `…/FRICTION.md:26` — *"`​.rulesync/subagents/**` is `ask`-denied to dev in an
  unattended run"* → prose-drift fix had to be routed into another chunk.

### Class C — **contract promises a write the grant forbids.**

- `2026-11-cf-106-…/FRICTION.md:59` — *"`agent-test`'s permission block denies
  `.agents/plans/**`, yet the pipeline convention orders it to write `## Test
  notes` and `test_results.json` there"*. **Still open, and I verified the cause**:
  `grep -n "agents/plans" .rulesync/subagents/agent-test.md` → **no match**; the
  file opens with `edit '*' deny` and never re-allows `.agents/plans/**`.
- `2026-12-cf-164-…/FRICTION.md:20` — *"chunk files are denied to coord and dev by
  design, so a stale AC line has exactly one fixer … `agent-review` is the only
  role that can write it."*
- `2026-12-cf-164-…/FRICTION.md:15` — *"A pipeline implementer is denied
  `.agents/plans/*/*`, so every plan-folder record it wants to leave has to be
  smuggled back through its RESULT prose."*
- `2026-12-cf-178-…/FRICTION.md:22` (F22) — *"the coordinator **cannot correct the
  plan file** … an edit to the plan of record is denied by design."*
- `2026-12-cf-178-…/FRICTION.md:24` (F24) — *"`write` is denied for `agent-review`
  even under `/tmp/opencode`, which is the documented scratch home."*
  **Verified generalised: `agent-explore` (me) has `edit '*' deny` +
  `edit .agents/plans/** allow` only, so `/tmp/opencode` is not writable by any
  read-only stage either** — despite the environment banner saying "prefer
  /tmp/opencode".

### Class D — **row-order drift between otherwise-identical sources** (the "permission drift is silent" failure mode)

- `2026-11-cf-106-…/FRICTION.md:17` — *"`agent-test.md` lists `​.rulesync/** → ask`
  **after** its `.rulesync/rules/**` and `.rulesync/skills/**` allows, killing
  them for `agent-test`, while `agent-dev-local.md` orders them the other way and
  they work … candidate follow-up card … **open**"*.
  **I re-verified this on the current tree and it is STILL OPEN:**
  `.rulesync/subagents/agent-test.md` — `​.rulesync/rules/** allow` (row 14),
  `.rulesync/skills/** allow` (15), **then `.rulesync/** ask` (16)** → both allows
  are dead code. `agent-dev-local.md` — `​.rulesync/** ask` (row 6), then
  `​.rulesync/rules/** allow` (10), `​.rulesync/skills/** allow` (11) → live.

### Class E — **live role ≠ recorded variant** (permission-looking failures with no repo cause)

- `2026-12-cf-178-…/FRICTION.md:14` (F9) → `:16` (F14, **SUPERSEDES F9**) →
  `:29` (F29, **recurs in the same run**). F29: *"`GET /api/session/<own id>`
  answers `agent: "agent-board-coord-pr"` while the spawn metadata reads `variant:
  "coord-local"` … `subagent agent-dev-local` and `subagent code` are absent from
  `agent-board-coord-pr`'s allow list … The owner was sent chasing a phantom file
  because I inferred an out-of-repo cause instead of reading my own session's
  `agent` field first."* Rule adopted: compare live `agent` vs
  `metadata.variant` vs the card's `Deployment` bit **before** theorising
  overrides.
- `2026-11-cf-106-…/FRICTION.md:33` — coord's own grants deny `scripts/**` reads
  *and* `/tmp/opencode/**` (`external_directory`), so *"the author cannot record
  its own after-state"* (third+ instance of that family).
- `2026-11-cf-106-…/FRICTION.md:38` and `:67` — coord's shell grant rejects
  `&&`/`;` chains and `python3`; *"several turns were spent re-deriving a command
  that worked minutes earlier"*. **Recipe: one command per shell call.**
- `2026-12-cf-178-…/FRICTION.md:9` (F3) — coord's shell grant is `ls`/`pwd`/
  `date`/named scripts only, so a `.agents/plans/` directory survey is denied by
  design; use `read`, not `ls`. (cf-88 class.)
- `2026-12-cf-178-…/FRICTION.md:23` (F21) — *"`grep`, `sed`, `cat` and any `&&`/pipe
  chain are denied, and the denials arrive as bare `Permission denied: shell` with
  no hint which token caused them."* **Open.**
- `2026-12-cf-164-…/FRICTION.md:18` — the `RUN SUPERSEDED` firewall: a moved
  session's registry row probes the ORIGIN checkout's session list, marks a live
  run dead, and *"**the takeover did NOT restore write permission** … the deny is
  evidently cached per session, so an authorized takeover unblocks the board but
  not the run."* Also `:31`: on resume, first act is `pipeline_status`, not a write.

### AD-194 cross-reference — the `cf-194-*` folder is NOT on this branch

`ls .agents/plans/2026/` shows no `cf-194-*` folder; the highest present are
cf-196, cf-179, cf-178, cf-169, cf-168, cf-164, cf-156, cf-147.
`git branch -a | grep 194` → `cf-194-bug-card-runner-tools-registration`,
`cf-194-reconcile` (+ both remotes). Folder path on those branches:
`.agents/plans/2026/2026-12-cf-194-bug-card-runner-tools-registration/`
(plan file, `CARD.yaml`, `DECISIONS.md`, `EXPLORE.md`, `FRICTION.md`, `RESEARCH.md`,
`S5-DESIGN-NOTE.md`, `STATE.json`, PR bodies, two board-rule JSONs, `chunks/C01-C08+`).

**The S-series is in that `EXPLORE.md` §4 "Edit surfaces + anchors", and it is an
edit-surface series (S1-S8), not a 16-item grant ledger.** Nothing named S9-S16
exists there. The grant-ledger findings the launch brief wants are in §2 and §5.
Read them with `git show origin/cf-194-reconcile:<path>` — quote-verified:

- **"Allow ≠ existence": `agent-board-coord-pr.md:416` allows
  `opencode_worktree_create`, yet `tools.opencode.worktree_create` is absent (the
  `opencode` namespace = exactly 7 tools here). Not host 2.4.5's surface."**
- **Agent-scoping pattern:** *"`agent-explore` (no deny-all, 0 pipeline rows) =
  4/4 · `agent-board-coord-pr` (deny-all + rows :440/:443/:446) = 3/4 ·
  `agent-card-reconcile` (deny-all :10-12, 0 rows) = 0/4. Best fit: the host drops
  unlisted tools under a `*`-deny baseline before Code Mode sees them."*
- **"Wording now false: `agent-board-coord-pr.md:434-439` 'INERT on v2.1.4';
  `boards/SKILL.md:230` 'those rows are inert future-proofing and the operative
  grant is the `execute` allow'; mirrored via `.rulesync/rules/overview.md:448-450`
  → `AGENTS.md`."**
- **"Host `@opencode/cli` 2.4.5; all `v2.1.4` literals in the repo are
  stale-pinned."**
- Re-pin triggers it names: *"`tests/agent-perms/surface.sh:746-775` `locktools` —
  LOCK is the THREE-verb tuple and any extra `pipeline_*` row fails 'grew
  unsanctioned pipeline_* rows' (its own comment at :748 already says 'four' —
  **the drift, visible in the test**)"*; `tests/card-reconcile/surface.sh:127-175`
  `contract.py` pins the reconciler's exact grant rows.
- `cf-164 FRICTION.md:22` precedent: whole card-runner surface → `Unknown tool`
  mid-run on a board-coord; `DECISIONS.md:47,56`: catalog churned twice in one
  session; *"the host loads the plugin from the session's own worktree."*

**Not found anywhere:** a claim about "query-param reads refused" or
"single-port liveness" in cf-194's files, and no S9-S16. If Phase 1 needs those,
they came from a chat, not from a file — record them as unverifiable.

---

## 8. Validation tooling the rework phase will need

### 8a. `rulesync.jsonc` (repo root)

`targets: ["opencode"]`; `features: ["rules","subagents","commands","skills"]`;
`outputRoots: ["."]`; `delete: true`; all `simulate*: false`;
`gitignoreTargetsOnly: true`. **`mcp`, repo `permissions` and `hooks` are
deliberately OFF** — the header comment explains rulesync's OpenCode adapters
"target a root `opencode.jsonc` and rewrite the whole `mcp` key in flat V1 shape",
which would fight the hand-maintained `.opencode/opencode.jsonc`. **Hard rule:
never run `rulesync gitignore` here** (it would ignore `AGENTS.md`).

### 8b. Invocation

- **No `package.json` `scripts` block exists** — root `package.json` is only
  `private: true` + devDependencies `@types/node 26.6.12`, `typescript 7.0.2`.
- `rulesync` is on PATH: `/home/coder/.nvm/versions/node/v26.5.0/bin/rulesync`,
  **v37.0.0**. `npx rulesync --version` → 37.0.0.
- Canonical calls: `rulesync generate`, then `rulesync generate --check`.
  Verified live: **`rulesync generate --check` → `✓ All files are up to date.` rc 0.**
- `helm` at `~/.local/bin/helm` → export `PATH=$HOME/.local/bin:$PATH` first.
- `aislop` via `npx --yes aislop` (0.24.1 per cf-194); CI floor
  `.aislop/config.yml` `failBelow: 80`.
- TS gate (`plugin-lanes-ts:58`, never bare `npx tsc`):
  `npm ci && npx --yes --package=typescript@7.0.2 --package=@types/node@26.6.6 -- tsc --noEmit -p tsconfig.opencode.json`

### 8c. Agent-surface test lanes — 57 dirs under `tests/`; these are the agent ones

Each is a single self-contained `surface.sh` unless noted.

| lane | pins |
|---|---|
| `tests/agent-perms/surface.sh` | **A1-A24** — the master permission suite. A16 (one `ls *` allow on **27 permission-bearing sources + mirrors**, *"the nine stage agents verified permissionless"*), A12 (six-family alias parity, git block order, roster dev slot, 90-command per-class verdict matrix through `family.py policybatch`), A11 (add/commit DENY rows), A17 (`code`/`code-pr` git verdict matrices), A18 (every source+mirror answers `question` allow), **A19 (no source or mirror allow-lists the validation battery: `node --test`, `pytest`, `bash tests/`, `aislop`, `py_compile`, `rulesync generate`)**, A20 **skipped** ("RETIRED with the dispatcher"), A21 (twelve coord files carry the widened read/env/fleet/API/CARD*.yaml shape), A22 (reconciler grant set + mutants), **A24 (`edit .rulesync/subagents/** allow` — exactly one row, positioned after the `.rulesync/** ask` row and before the `AGENTS.md deny` row; lane sweep: *"no lane besides the dev pair carries a subagent-source specific grant … the 9 SDLC stage files carry no edit row"*)**, `locktools` (THREE-verb `pipeline_*` tuple) |
| `tests/standalone-agents/surface.sh` | **S1-S11** (12 ok) — standalone family: S6 git-write audit, S7 `code.md` isolation rows + `code`/`code-pr` twin set + append-only prefix freeze, S8 `permissions.md` Standalone-agents subsection in source + byte-identical mirror, S9 `AGENTS.md` dev-family entry, S10 "seven standalone pairs honest; generate --check clean; second generate a no-op", S11 code-pr twin delta is name/description only |
| `tests/agent-dev-deploy/surface.sh` | t2: `agent-dev-deploy-pr` parsed list equals `agent-dev-pr`'s modulo two documented directional deltas (`opencode_worktree_remove` deploy-side, `.rulesync/subagents/**` dev-side) |
| `tests/agent-explore/surface.sh` | the cf-96 explore landing |
| `tests/agent-narratives/surface.sh` | role prose/narrative parity |
| `tests/agent-board-coord/` | **three** files: `agents-md.sh`, `gate.sh`, `rulesync-surface.sh` |
| `tests/legacy-agent-routes/surface.sh` | the retired-name routing rows |
| `tests/card-reconcile/surface.sh` | 6 checks; `contract.py` (`:127-175`) pins the reconciler's exact grant rows; writes only under `/tmp/opencode` mktemp |
| `tests/coord-inwork/surface.sh` | cfpins/atpos (the in-work mark rows) |
| `tests/openchamber-project/surface.sh` | + `default-summary-instructions.txt` — validates `.openchamber/project.json` `session.summary.instructions` (whole-replacement-by-key; an incomplete override voids the safety clause) |
| others touching grants | `board-preload-probe`, `session-origin`, `kickoff-branch`, `pipeline-gates`, `pipeline-models` (+`TEST_SPEC.md`), `pipeline-push-pr`, `litellm-catalog` (`surface.sh` c1/c2 are the alias↔chart parity arbiters), `cf106-noop`, `cf140-*` (6 lanes), `cf178-*` (6 lanes), `cf179-router-doctrine`, `cf90-ledger`, `cf96-*` (4), `noop-marker`, `provider-loops`, `dispatcher`, `handoff`, `boards-deps`, `wekan-board-provision`, `cf178-checklist-law` |
| `tests/opencode/*.test.ts` | 17 files, `node --test`, incl. `permission-ask-notify.test.ts`, `question-notify.test.ts`, and 9 `card-runner-*.test.ts` |

**No aggregate runner.** No `conftest.py`, `pytest.ini` or `Makefile` at depth ≤2.
Suites are run per directory (AGENTS.md: *"pytest runs per-directory — test
basenames duplicate across chart suites"*).

**Live results at this HEAD (I ran them):**
`bash tests/agent-perms/surface.sh` → `PASS … (24 ok)`, rc 0.
`bash tests/standalone-agents/surface.sh` → `PASS … (12 ok)`, rc 0.
Both match the counts `permissions.md` claims, so the suite is green and those
numbers are the baseline Phase 2 must not break silently.

### 8d. `scripts/` — all pipeline instruments present and executable

| script | bytes | grant that names it |
|---|---|---|
| `agent-board-coord-gate.sh` | 13 333 | the `/pipeline-boards-hourly` gate; counts the 3 board-coord names + `agent-card-reconcile` |
| `kickoff-mint-branch.sh` | 4 458 | `bash scripts/kickoff-mint-branch.sh *` (spaced) on the coord family |
| `kickoff-warm-location.sh` | 3 975 | the `pipeline-kickoff` warm leg, `pipeline-role-coord:74` |
| `session-origin.sh` | 3 471 | `bash scripts/session-origin.sh*` — **no-space** glob (zero-arg call) |
| `board-preload-probe.sh` | 34 777 | `bash scripts/board-preload-probe.sh *` (spaced; refuses zero-arg with `PROBE: usage fail` + exit 2) |
| `session-noop-audit.sh` | 12 948 | no-work marker audit |
| others | | `forgejo-tag-state.sh`, `provision-board.py`, `mirror-push.sh`, `argocd-fanout.py`, `board-checklist-backfill.py`, `cf159-tag-bootstrap.sh`, `chart-push-fleet.sh`, `container-push-fleet.sh`, `forgejo-container-detect.sh`, `forgejo-helm-repo-add.sh`, `coder-template-detect.sh`, `coder-template-push.sh` |

**Grant-shape trap:** the spaced vs no-space glob is load-bearing in *both*
directions. `session-origin.sh` needs no-space because its call is zero-arg;
`board-preload-probe.sh` needs the space because the script rejects zero-arg.
A "tidy" sweep that unifies them breaks one of the two.

---

## 9. KNOWN runtime gap — `worktree_create` (verified live on this host, today)

**Live probe from this `agent-explore` session** (`search("worktree")` /
`search("opencode")` in Code Mode): the `opencode` namespace exposes exactly
**7** tools —
`tools.opencode.session.move`, `session.rename`, `worktree_list`,
`worktree_remove`, `list_mcp_events`, `list_mcp_resources`, `read_mcp_resource`.
**There is no `worktree_create`.** (Separately: `pipeline_claim`,
`pipeline_release`, `pipeline_status`, `pipeline_reconcile_state` are all 4
visible here — matching cf-194's "agent-explore = 4/4".)

**16 sources carry an `opencode_worktree_create` allow row** (source line → mirror
line):
`agent-coord.md:398→.opencode:346`, `agent-coord-local.md:398→346`,
`agent-coord-pr.md:427→369`, `agent-board-coord.md:398→347`,
`agent-board-coord-local.md:398→347`, `agent-board-coord-pr.md:427→369`,
`agent-dev-local.md:187→145`, `agent-dev-pr.md:217→168`,
`agent-dev-deploy.md:173→146`, `agent-dev-deploy-pr.md:199→168`,
`dev.md:168→142`, `dev-local.md:168→142`, `dev-pr.md:183→157`,
`code.md:300→266`, `code-pr.md:318→273`, `debug.md:64→54`.

**How the prose names it — the drift is narrower than it looks:**

- `.rulesync/skills/pipeline-kickoff/SKILL.md:33` is already **honest about the
  tool's real limits**: *"`opencode` tool `worktree_create` with name `<slug>`
  (flat, no slashes) — the tool takes only the name: the worktree arrives on
  **detached HEAD** and the branch is never created (no branch parameter exists on
  it). Mint the branch immediately after … `bash scripts/kickoff-mint-branch.sh`
  … (and if `worktree_create` ever gains native branch minting, this step degrades
  to a no-op)."*
- `.rulesync/skills/boards/SKILL.md:35` (Stage map, `Kickoff (rename + worktree)`)
  names the mint as *"`worktree_create` + `scripts/kickoff-mint-branch.sh`"*.
- `.rulesync/skills/pipeline-kickoff/SKILL.md:40` sequences it: warm first
  (`kickoff-warm-location.sh`), *then* `session_move`, with the v2.1.4 evidence
  that a move without warming bricks the session (`Agent not found: …`).

So the **prose is current; the 16 grant rows name a tool the runtime does not
expose.** The documented fallback is real and used: cf-194 §8 —
*"`tools.opencode.worktree_create` → `Unknown tool 'opencode.worktree_create'.
Did you mean tools.opencode.worktree_remove?` — the kickoff used the sanctioned
git fallback (`git worktree add --detach` +
`scripts/kickoff-mint-branch.sh` → `MINTED`)."*

Related stale-version cluster (host is **v2.4.5**, cf-194 same):
`.rulesync/rules/overview.md:466` → `AGENTS.md:472` *("on v2.1.4 they never appear
in the native tool snapshot")*; `.rulesync/skills/boards/SKILL.md:266` and `:351`;
`.rulesync/skills/pipeline-kickoff/SKILL.md:40`;
`.rulesync/skills/pipeline-role-coord/SKILL.md:74`; and the *"INERT on v2.1.4"*
comment at `agent-coord.md:418` / `agent-coord-local.md:418` /
`agent-board-coord.md:418` (and the `-pr` equivalents). Note these three live
**inside the source files as YAML comments** — rulesync strips comments, so the
mirrors do NOT carry them; grep only the sources for them.

**Second, sharper version of the same gap:** `pipeline_claim`/`pipeline_release`/
`pipeline_status` rows exist on **only the three `agent-board-coord*` sources**
(`agent-perms` `locktools` pins exactly that THREE-verb tuple there). Consequences
Phase 1 must document:
- `pipeline_reconcile_state` has **no grant row anywhere**, yet AGENTS.md names it
  as the reconciler's read/write verb and lists four `pipeline_*` tools.
- `agent-card-reconcile` has a `* *` deny baseline and **zero** `pipeline_*` rows —
  cf-194 measured it at **0/4** reachable. It is the scheduled walker.
- The plain `agent-coord*` trio likewise has zero `pipeline_*` rows (correct: only
  board runs claim).
- `tests/agent-perms/surface.sh:748`'s own comment already says "four" while the
  LOCK tuple is three — drift inside the test, flagged by cf-194 and confirmed by
  A20's skip text.

---

## 10. The roster as the runtime sees it (file-based, no session API)

Prefer file counts, per the brief. `.opencode/agents/*.md` = **36**, name-identical
to `.rulesync/subagents/*.md` (§2). Runtime view = those 36, **plus** the
machine-global `agents:` map's 18 entries, of which 10 collide by name (§4a) and
8 (`dependency-mapper`, `docs-dev`, `docs-user`, `feature-generation`, `pipeline`,
`planning`, `tdd`, `write-code`) have **no repo file** — so the runtime roster is
**36 + 8 = 44 distinct names**, not 36. `default_agent: "plan"` is a built-in,
neither set defines it.

`mode:` split across the 36: **8 `primary`** (6 coord variants, `agent-board`,
`agent-card-reconcile`) + **19 `all`** in the V2 set + **9 V1** (`0-pipeline`
primary, the eight stage agents `all`).

Only the 8 `primary` files are launchable as top-level sessions; the scheduled
reconciler spawn and the board-coord family are the only surfaces that create
sessions (`opencode api post /api/session*` rows on the coord family + the
reconciler).

---

## Gaps / risks for Phase 1

1. **Do not assume one permission schema.** 9 V1-map files use
   `opencode.permission` + `bash:`/`task:`; 27 use `opencode.permissions`. Any
   parser or "flatten the matrix" work must branch on shape or it silently reads 9
   files as permissionless. `tests/agent-perms` already *depends* on that
   (A16 "nine stage agents permissionless", A24 "9 SDLC stage files carry no edit
   row") — collapsing them reddens the suite.
2. **`edit` on `​.rulesync/subagents/**` is writable by exactly two agents:**
   `agent-dev-local` and `agent-dev-pr` (row after the `.rulesync/** ask`, pinned
   by A24). `agent-test` gets only `charts/**/tests/**`, `containers/**/tests/**`,
   `tests/**`, `skills/**` (+ two **dead** `.rulesync` allows). `code`, `code-pr`,
   `debug`, `planner`, `ask`, `review`, every coord and every `agent-*` stage role
   are all `ask` or deny. Phase 2's file edits must be dispatched to the dev lane,
   not assumed executable — this is exactly the cf-106 L16 blocker.
3. **`bash tests/…`, `node --test`, `rulesync generate`, `npx aislop` are pinned
   un-allow-listed (A19).** Any Phase-2 widening of the battery reddens the test
   it was meant to validate. The owner's `permissionAutoAccept` toggle is the only
   sanctioned route (cf-106 ledger L1).
4. **Three different force/main deny shapes across the push-capable agents**, not
   one: coord-`-pr` (7 rows, `-P`, `git *` twins, **no `--force` push tail** — it
   leans on the floor's `git * --force*`), dev-`-pr` family (6 rows, `--force`/`-f`
   only, **no `-P`, no `git *` twins**), `code-pr` (11 rows, both twin families, **no
   `-P` at all**). Unifying them changes verdicts; A11/A17/S6 pin them.
5. **`agent-test` row-order inversion (§7 Class D) is real, live, and pinned-open**
   since cf-106. It is the canonical example of the audit's thesis; but fixing it
   alone flips `.rulesync/{rules,skills}/**` from ask to allow for `agent-test` — a
   capability *increase*. Say so.
6. **`agent-test` cannot write its contract-mandated `## Test notes` /
   `test_results.json`** (no `.agents/plans/**` row at all). Contract-vs-grant
   conflict with a documented history; resolving it in either direction needs a
   ruling.
7. **`.rulesync/skills/agents-sync/references/permissions.md:5` vs `:61` directly
   contradict on hyphen-vs-underscore MCP ids.** Line 61 is the corrected law and
   matches every real row. Fix line 5; do not "normalise" the rows.
8. **`opencode_worktree_create` × 16 grant rows name a non-existent tool (§9).**
   Prose (`pipeline-kickoff:33`) is already honest. The risk is an inventory that
   records "granted" as "available". Also record that `opencode_worktree_remove`
   exists on only the 6 coords + the deploy pair, and that the `action: opencode`
   `resource: '*'` anchor (7 files: 6 coords + `agent-fuser`) is itself documented
   as granting nothing while being spliced by the suites and required to stay
   exactly one.
9. **`pipeline_reconcile_state` is granted nowhere and `agent-card-reconcile` can
   reach 0/4 pipeline tools behind its deny baseline** (cf-194 live). AGENTS.md
   assigns it that verb. Highest-severity grant-vs-contract gap in the surface set.
10. **10 name collisions with the machine-global `agents:` map (§4a), plus 8
    runtime agents that exist only there with `anthropic/*` pins.** Nothing in the
    repo pins which side wins. Any "delete unused agents" reasoning must check
    this file, which no agent may edit.
11. **23 dead `playwright_browser_*` rows survive in the machine-global
    permissions array (§4b)** — the class the project file documented as inert on
    2026-10-27. Same fix, different file; owner-only.
12. **Version literals are stale everywhere.** Host `opencode --version` = v2.4.5;
    six live surfaces assert v2.1.4 behaviour (§9). Every "verified on v2.1.4"
    claim in a skill is a *claim about a host that is no longer installed*.
13. **`boards/SKILL.md` is 146 KB against a 100 KB `tool_output.max_bytes`** — it
    truncates on load, and the boards skill owns the Stage map, the Reconcile loop
    and the card doctrine. Any Phase-2 merge into it must also raise the cap or
    split the file, and must be verified by a real load, not `wc -c`.
14. **`skills[0]` in `.opencode/opencode.jsonc` is an absolute path outside this
    repo** (`/home/coder/CuratedForest.com/…`), version-controlled. AGENTS.md's
    `skills` paths description does not mention it.
15. **`gpu-ai-mcp` is a configured server with zero grants in any agent block**
    and no row in AGENTS.md's MCP table. Also `disabled: true` on
    `admin-dev-kubernetes` — the only disabled server; `admin-*` stays denied by
    every baseline anyway.
16. **`agent-dev-deploy{,-pr}` lack `.rulesync/subagents/**` while
    `agent-dev-{local,pr}` have it**, yet `permissions.md` says the deploy block
    *"mirrors `agent-dev-local` verbatim plus the cleanup grant"*. t2's equality
    check tolerates this as one of its two documented deltas — so it is intentional
    shape, but the matrix prose overstates "verbatim".
17. **`ask`, `planner`, `review`, `code`, `code-pr`, `debug` carry no `subagent`
    row at all** (the `dev` family explicitly denies). Their "launches nothing" is
    held by prose, not by a grant — the exact posture `0-pipeline.md` warns about
    in its own "Notes on your own limits".
18. **`​.rulesync/commands/**` is `ask` for the dev lane and absent from the deploy
    pair**, so a Phase 2 that touches `.rulesync/commands/` (9 files, mirrored 1:1
    in `.opencode/commands/`) inherits the same executability problem as
    `subagents/`.
19. **`git *push*` / `git * merge *` substring denies make long prose commit
    messages a minefield** (§7 Class A) and have already produced a wrong
    root-cause conclusion plus an owner escalation. Phase 1 should count how many
    rows deny on a *word* rather than a command shape, and note that A12/A17
    already model this through the shipped matcher — use `family.py`, never a
    hand-rolled second matcher.
20. **Verify-before-trust:** `rulesync generate --check` is clean and both agent
    suites pass at this HEAD (24 ok / 12 ok). Re-run all three after any Phase-2
    edit; a rulesync `--check` failure and a suite failure are different signals
    and both are required.
