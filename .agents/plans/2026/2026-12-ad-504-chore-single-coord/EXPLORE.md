# EXPLORE — AD-504 chore-single-coord

Scout: `agent-explore` (this run, landing branch verified
`ad-504-chore-single-coord` via `git branch --show-current`; not `main`, so
this file is written by the scout, per the `agents` EXPLORE.md contract).
Card: AD-504 (`xx3gdi6an4Jtjfy4y`, board `TNQJ2BrXenZovngTS`). Type:
`chore`. Services: `agent context`. Coord on this card: Board PR (`-pr`).

This is one scout section only. It grounds the card's eight named conflicts
from the repo and corrects the card where the repo disagrees. It does not
propose the final design where a ruling is still owed; it names the home
and the current behaviour the plan must move.

## Verification summary (card claim → grounded fact)

| Card claim | Verdict | Grounded fact |
|---|---|---|
| Three coords to delete into one: `agent-dep-coord`, `agent-variant-coord`, `agent-board-coord` | Confirmed as sources | All three exist in `.rulesync/subagents/` (598 / 598 / 548 lines) and have generated twins in `.opencode/agents/`. No other coord source exists. |
| `agent-card-reconcile` stays separate, never claims | Confirmed | Its source carries only `pipeline_status` + `pipeline_reconcile_state` (no claim/release rows), `subagent *` deny, and the spawn roster is the only place it creates coord sessions. |
| Coord dropdown: `Board PR`/`Local`/`Dep Mgr` → `PR`/`Commit-only`/`Dependency`, live ids `coord-board-pr`/`coord-local`/`coord-dep-mgr`, field `TJqSSy8QyNxbB4k5Q` | Confirmed, with a correction | The field and ids are exactly as stated in `scripts/provision-board.py` `CUSTOM_FIELD_SPEC`. But today only `Dep Mgr` is consumed by name in the spawn contract; `Board PR` and `Local` have **no** selector behaviour — the reconciler prefers `agent-board-coord` by default and only falls back to `agent-variant-coord` when a card/launch explicitly asks for commit-only. Renaming labels alone does not create the run-defaults behaviour the card wants. |
| Dependency work becomes a review type on `agent-review`, no push/commit, approve+merge for dep lane only | Partially grounded — the conflict is real and wider than one file | `agent-review` today has no dependency duty, no push/commit rows, and no approve/merge contract. Merge authority currently lives in **three** places (see §3). `agent-review` does carry wildcard `readonly*` + `global*` MCP rows, so `global-forgejo*` is reachable by wildcard, but it has no `curl` row and no forge-write contract. |
| Dependency review pre-planning (after Exploration, before Planning) and re-consulted after deploy/PR-green | No such stage exists today | The Lifecycle roster and Stage map have no dependency-review stage. The dep lane today is `agent-dep-mgr` assessment → `agent-deploy` verification → `agent-dep-coord` merge (AD-416 C03 chain). |
| Replace Test Writing with Initial Deployment after Planning (first PR, appset change pointing app at branch, version-overload default `main`) | Stage exists; the version-overload mechanism is **not** what the card assumes | `Test Writing` is a single-authored stage in `boards-lifecycle` and `agents-role-coord` step 3. The `version` field in `charts/base/templates/appset-charts.yaml` does default to `main` via `dig "version" "main"`, but setting `version` flips the generated source from a git **path** source to a **chart** source (see §5). It is not a safe branch overload without a render check. |
| After review-full, Deployment raises PR setting app back to main/package (default main) | Deployment stage exists, but it is not a "set back" operation today | `Deployment` is the `-pr` step-10 deploy watcher / `-local` step-8b fixer. Nothing today edits an appset `version` back. The "set back" half is new work, not a rename. |
| `agent-board`/coord in-place agent switch | **No such mechanism is grounded** | Sessions are created with `agent` at `POST /api/session` only. `PATCH` is documented for title/metadata; `location` is creation-only and silently ignored on PATCH. No skill, script, or plugin code changes a session's `agent` in place. The only grounded reading is spawn-time selection (see §6). |
| Coord given no card may create one if clearly organized/suggested, else ask | Not present as a rule | `agent-board`'s spawn authority is on user direction; the coord's intake paths are launch-brief / named card / walk / PROPOSE (shortlist ≤3). No "create a card when clearly organized" duty exists in any coord, `agent-board`, or `boards-*` skill. |
| Card-creation duty: every card creator sets Coord appropriately | Only one creator sets Coord today | The reconciler's renovate sweep sets `Coord: Dep Mgr` + `Pipeline: Dependencies` on dep cards (AD-379 carve-out). Follow-up/friction card creation sets `Interactive`/`Model Map` defaults only (AD-308); `agent-board` sets Coord only for dep-lane cards. No general Coord-on-create duty exists. |
| Testing section: CI is the pipeline, name real PR gates (aislop, rulesync, build-containers), gap = no helm/chart validation on PR | Confirmed, with one sharpening | All three named gates are `pull_request`-only Forgejo workflows. `build-charts.yaml` is **not** a PR gate — it is `workflow_call`/`workflow_dispatch` only, invoked by `main-sync.yaml` after a prod-main push. So the helm/chart gap on PR is real and is not covered by any other PR workflow. |

## 1. The three coords — what actually differs

Sources: `.rulesync/subagents/agent-{board,variant,dep}-coord.md`.
Generated twins: `.opencode/agents/agent-{board,variant,dep}-coord.md`
(rulesync-generated; frontmatter is re-shaped, body/permissions are the
source's content). `rulesync.jsonc` enables only `rules`, `subagents`,
`commands`, `skills` for target `opencode` — MCP/permissions/hooks stay
hand-managed in `.opencode/opencode.jsonc`. Never hand-edit the twins;
edit the source and regenerate.

### `agent-board-coord` vs `agent-variant-coord`: identical except identity

`diff` of the two sources is only: `name`, `description`, `color`
(`#22c55e` vs `#06b6d4`), and two compaction-prose paragraphs. The
permission blocks are byte-identical. The `## Skills` lists are
identical (13 loads: `/executing-plans`, `/opencode`, `/agents`,
`/agents-kickoff`, `/agents-models`, `/agents-model-map`,
`/agents-gates`, `/agents-role-coord`, `/agents-push-pr`, `/boards`,
`/boards-pickup`, `/boards-kickoff`, `/boards-lifecycle`,
`/boards-reconcile`).

### `agent-dep-coord`: the only real delta

| Axis | Board / variant | Dep |
|---|---|---|
| Push tail | `git * push` denied for `*main*`/`-f`/`-P`, push otherwise allowed (the `-pr` tail) | `git push*` and `git *push*` denied outright — commit-only; push legs ride its `agent-deploy` launch |
| Forgejo HTTP rows | `curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*` + `git credential fill*` allows | Both rows absent |
| Subagent roster | 9 rows: `agent-plan`, `agent-test`, `agent-dev`, `dev` (standalone), `agent-review`, `agent-research`, `agent-explore`, `agent-deploy`, `agent-dep-mgr` | 5 rows: `agent-deploy`, `agent-dep-mgr`, `agent-plan`, `agent-dev`, `agent-review` (no `agent-test`, `agent-research`, `agent-explore`, standalone `dev`) |
| `## Skills` | 13 loads above | 7 loads: `/executing-plans`, `/opencode`, `/agents`, `/agents-kickoff`, `/agents-models`, `/agents-gates`, `/agents-role-coord`, `/boards`, `/boards-reconcile` — no `agents-model-map`, no `agents-push-pr`, no `boards-pickup`/`boards-kickoff`/`boards-lifecycle` |
| Edit grants | Ticket-folder records + `charts/wekan/rules/**` + `.agents/plans/**/CARD*.yaml` | Ticket-folder records only (no wekan-rules or CARD.yaml rows) |
| Description / duty | Chunk-by-chunk plan run | Owns dep cards end to end, is the lane's merge authority (AD-416 C03), safe-to-merge cleanup + move its own card to `Finished` (owner directive 2026-12-20) |

All three share: deny-all baseline, one `read *` allow with `*.env`
denies after it, `skill *` allow with nine `agents-role-*` denies,
`question` allow, the eight explicit fleet rows (`global-searxng*`,
`global-playwright*`, `global-renovate*`, `readonly-global-grafana*`,
`readonly-global-homeassistant*`, `readonly-global-wekan*`,
`readonly-forgejo*`, `global-forgejo*`), the byte-identical
never-advance-main git floor, `opencode_*` kickoff rows,
`dev-boards*`, and the `pipeline_claim`/`pipeline_release`/
`pipeline_status` trio.

A single coord therefore needs the union of the board/variant block
(push tail + curl rows + 9-row roster + full `boards-*` load set + CARD
grant) and the dep-coord's merge/cleanup duty must be re-homed as a
**mode** (Coord = Dependency) rather than a separate agent, or the
dep-coord's push deny must be re-expressed as a launch-level convention
— today the push deny is a permission row, not prose.

## 2. The shared step process — single-authored homes

One contract serves all three coords today:

- `.rulesync/skills/agents-role-coord/SKILL.md` — the loop, steps 0–11.
  Step 3 is Tests (one `agent-test` session, `-pr` first PR). Step 8 is
  review-full. Step 8b is the `-local` checked-Deployment fixer.
  Step 10 is the `-pr` deploy watcher after the step-9 report.
  The Git section names the four `-pr` committers (coord, `agent-dev`,
  `agent-test`, `agent-deploy`) — single home, cited everywhere else.
  The Callable-subagents sections list the board/variant 9-row roster
  and the dep-lane 5-row roster separately.
- `.rulesync/skills/agents/SKILL.md` — Discovery MAP (one row per
  coord, pinning each agent body's `## Skills` list), plan-folder
  layout, question-channel table, committers' laws, RESULT schema.
- `.rulesync/skills/boards-lifecycle/SKILL.md` — the Stage map, the
  single authority for what each checked Lifecycle item runs. Twelve
  names, in order: `Kickoff (rename + worktree)`, `Exploration`,
  `Agent Decides Research`, `Pre Plan Research`, `Planning`,
  `Post Plan Research`, `Test Writing`, `Chunk Development`,
  `Chunk Review`, `Final Review`, `Deployment`, `Single Session`.
  Blank defaults: nine names (all except `Pre Plan Research`,
  `Post Plan Research`, `Single Session`).
- `.rulesync/skills/boards-kickoff/SKILL.md` — card-driven kickoff;
  custom-field roster (sixteen fields; `Coord` among the thirteen
  owner-set dropdowns); follow-up and friction card creation.
- `.rulesync/skills/boards-reconcile/SKILL.md` — reconcile loop,
  spawn contract (the only place `Coord` selects an agent), renovate
  sweep + dep-card carve-out, creation roster.
- `.rulesync/skills/agents-push-pr/SKILL.md` — push/PR rules,
  Route 2 PR creation, `-pr` testing flow (assumed), Verify-after-push
  (three `readonly-forgejo` reads), PR end state. Merge is
  human-owned unconditionally there — see §3.

There is no second copy of the step loop in any coord body; the bodies
are frontmatter + a `## Skills` list + compaction prose. A single-coord
merge is therefore mostly: one source, one `agents-role-coord` contract
with a Coord-mode branch, and the Stage map re-pointed at the new
stage names. The `Test Writing` → `Initial Deployment` rename touches
exactly these single-authored homes plus the checklist provisioning
artifacts (§4).

## 3. Merge authority — the conflict, grounded

Three homes currently say who may merge, and they do not agree after
the card's change:

1. **General `-pr` lane**: merge is human-owned unconditionally.
   `agents-push-pr` ("Merge stays human-owned UNCONDITIONALLY"),
   `agents-role-coord` step 10 (watcher hands back "PR open, merge
   human-owned"), `AGENTS.md` hard rules.
2. **Dep lane, after AD-416 C03 (owner-directive 2026-12-21)**:
   `agent-dep-mgr` approves only (LOW-or-SAFE verdict + GREEN CI read,
   release notes present); `agent-deploy` verifies pre-merge; then
   **`agent-dep-coord` merges** via its `global-forgejo*` row, citing
   the `POST /pulls/{index}/merge` shape single-authored in
   `agents-role-dependency`. `agent-dep-coord`'s source description and
   `agents-role-dependency` "The dep-lane chain" (steps 1–4) state
   this. No release notes → no merge; the gap rides the plan/dev/review
   loop and ends at human review.
3. **The card's proposal**: dependency work becomes a review type on
   `agent-review` (no push/commit), with approve+merge for the dep
   lane only.

Grounded gaps for the plan:

- `agent-review` (`.rulesync/subagents/agent-review.md`) has **no**
  forge-write rows of its own: its MCP rows are wildcard
  `readonly*`/`global*` (so `global-forgejo` is reachable by wildcard,
  unlike the coords' explicit rows), shell is `ask` with only
  `git status/log/diff/show`, `helm lint`, `helm template`, and
  `edit *` deny except `.agents/plans/**`. It has no `curl` row and no
  merge/approve contract. Giving it approve+merge means: a new duty in
  `agents-role-review` (third named duty beside review-chunk and
  review-full), an explicit `global-forgejo*` row (or a pin that the
  wildcard covers it), and a decision on whether the LOW-or-SAFE +
  GREEN + release-notes-present gates move from `agents-role-dependency`
  into the review contract or stay cited there.
- `agents-role-dependency` currently also gives `agent-dep-mgr` the
  commit/push surface (its source allows `git add/commit/push`, incl.
  `--force-with-lease` on its own branch, and `edit *` allow with
  test-path denies). The card's "no push/commit" for the dep review
  type does **not** by itself remove `agent-dep-mgr`'s push/commit
  rows — the nightly walk and the dep-lane change loop still use them.
  The plan must state whether `agent-dep-mgr` survives as a worker
  (pre-planning assessment + nightly walk) with `agent-review` only
  taking the approve/merge decision, or whether the dep review type
  replaces `agent-dep-mgr` outright.
- The nightly walk's home is `.agents/loops/renovate-followup.md`
  (`agent: agent-dep-mgr`, `schedule: 0 8 * * *`, `enabled: false`,
  model still the `<PLACEHOLDER: owner-ruled runner literal>`). It is
  the only scheduled surface that launches `agent-dep-mgr`. If the
  dep review type replaces it, this loop file and its placeholder law
  need a ruling, not a silent rename.

## 4. Coord dropdown — rename migration surface

Engine: `scripts/provision-board.py`, `CUSTOM_FIELD_SPEC` entry at
position 12 (the Coord entry, after `Parallel Sessions`):

```python
{"name": "Coord", "type": "dropdown",
 "options": ["Board PR", "Local", "Dep Mgr"],
 "option_ids": ["coord-board-pr", "coord-local", "coord-dep-mgr"]}
```

The comment above it records the live field id `TJqSSy8QyNxbB4k5Q`
(created board-side 2026-12-19, outside the engine's mint grammar, so
the ids ride verbatim). The engine is additive/dry-run-first; a live
rename of option labels is **owner-applied** (the card says so, and
the board-side cutover section in `boards-lifecycle` says agents never
rename anything on the live board).

Consumers that read the current labels (all must move together, or the
rename breaks them):

- `boards-reconcile` spawn contract — reads `Coord` = `Dep Mgr` only,
  resolved live by name via `list_custom_fields`/`get_custom_field`
  (never a hardcoded id). The other two labels are never read by name.
- `boards-reconcile` renovate sweep dep-card carve-out — stamps
  `Coord: Dep Mgr` + `Pipeline: Dependencies` on dep cards.
- `boards-intake` (agent-board) — dep-lane card creation carries the
  same two values.
- `boards-kickoff` custom-fields roster — names `Coord` among the
  thirteen dropdowns; `get_card_details` is the value source.
- `tests/wekan-board-provision/` — `surface.sh` pins the Coord
  options and live ids verbatim (`COORD_OPTIONS`, `COORD_IDS`), and
  `ad-377-restructure.sh` pins `["Board PR", "Local", "Dep Mgr"]`.
  Fixtures `ai-dev-schema3-matching.json` / `-option-drift.json` carry
  the same option list.
- `tests/ad-415-spawn-routing/surface.sh` — pins the `Dep Mgr` stamp
  and forbids hardcoding `coord-dep-mgr` in the five spawn-roster
  surfaces.
- `tests/agent-dep-mgr/ad-379-posture.sh` — pins `Coord: Dep Mgr` +
  `Pipeline: Dependencies` in the sweep/carve-out prose.

The proposed new labels (`PR`, `Commit-only`, `Dependency`) and ids
(`coord-board-pr` → presumably reused? the card says "live ids
coord-board-pr/coord-local/coord-dep-mgr" — i.e. keep the ids, change
only the display labels). That reading is consistent with the engine
comment: ids are live facts, labels are display. But the plan must
confirm: if the ids stay, `provision-board.py` needs only its `options`
list changed (plus the pin suites above), and the live-board rename is
an owner leg that changes labels only. If the new labels are to drive
behaviour (PR vs Commit-only vs Dependency as run defaults), the spawn
contract and `boards-kickoff` need new consumption prose — today there
is none for the first two labels.

## 5. Initial Deployment — the appset version mechanism

### What `version` actually does

`charts/base/templates/appset-charts.yaml` (the `charts:` list
generator, `goTemplate`):

- Generator element: `version: {{ $chartConfig.version }}` only when
  the entry has a `version` key (lines 21–23). No `version` key →
  no `version` in the element.
- Template patch, second source: `targetRevision: "{{ dig "version"
  "main" . }}"` (line 65) — **the `main` default the card cites is
  real**.
- When `hasKey . "version"` is true, the source becomes a **chart**
  source: `chart: {{ .chart | default .appName }}`, `repoURL` from
  `repository` or `services.repo`, and **no `path`, no
  `values.yaml` valueFile** (lines 66–70, 97–100).
- When there is no `version`, the source is a git **path** source:
  `path: <chart.repo.path>/<appName>`, with `values.yaml` as a
  valueFile.

So an internal chart entry (the common case in `services/*/prod/values.yaml`
— e.g. `llama-swap`, `litellm`, `langflow` with only `namespace` +
`ServerSideApply`) deploys from the git path at `main` by default.
Writing `version: <branch>` on such an entry does **not** point the
path source at the branch; it switches the source to a chart source
whose `targetRevision` is the branch name. Whether ArgoCD can serve a
chart from a git repo at a branch revision (and whether the
`services.repo` annotation points at a repo that carries the chart in
that form) is **unverified by this scout** — no test renders the
`version`-present branch of this template, and `helm template
charts/base` fails in this workspace on missing chart dependencies
(`argo-cd`, `cert-manager`, `gateway-api-crds`) before any render.

Correction to the card's shorthand: "version-overload of chart version
field default main" describes the `dig` default correctly, but the
overload is a source-type switch, not a revision pointer on the
existing path source. The plan needs a render verification (helm
template of the base chart with a `version: <branch>` entry, or an
ApplicationSet read-back) before Initial Deployment can rely on it.
Alternative grounded levers, if the overload does not render: the
first source in the same template (`ref: services`,
`targetRevision: main`, line 55) is also hardcoded `main`, and
`services/gpu/prod/templates/appset.yaml` computes
`$targetRevision` as `main` for `stage == "prod"` (line 53) — both are
separate `main` defaults that a branch-pointing change would also have
to move, and neither is a `version` field.

### Stage homes for the rename

- `boards-lifecycle` Stage map: `Test Writing` row (single authority)
  and `Post Plan Research` ("before `Test Writing`"), `Single Session`
  ("replaces the Test Writing/… run-shape"), Blank defaults (nine
  names include `Test Writing`), and the Lifecycle checklist roster
  (twelve names).
- `agents-role-coord` step 3 (Tests — the one `agent-test` session,
  `-pr` first PR) and step 8b/10 (Deployment).
- `boards-kickoff` Follow-up cards timing ("before the `Test Writing`
  session").
- Provisioning: `scripts/provision-board.py` `LIFECYCLE_ITEMS` (12
  names, `Test Writing` at index 6) and the tracked rules artifacts
  `charts/wekan/rules/board-rules-v12.99-*.json` (all carry the
  12-item Lifecycle list). Live-board rename is owner-applied.
- `tests/cf178-checklist-law`, `tests/cf96-lifecycle`, and the
  `wekan-board-provision` suites pin the twelve names.

Note the card's replacement is not a pure rename: Test Writing's
`-pr` first-PR duty (agent-test commits/pushes test commits, opens the
run's FIRST PR, adjudicates expected-red/missing-red) has no obvious
home in an "Initial Deployment" stage. The plan must decide whether
the first PR moves to Initial Deployment (appset change + PR) and what
happens to the test-writing session that currently authors every
chunk's validations before dev. The card says "Testing section: CI is
the pipeline not the agent" — that is a statement about CI, not a
removal of `agent-test` (the card's Out list says "deleting tests/
folders" is out, but says nothing about deleting the agent-test
session).

## 6. In-place agent switch — what exists

Grounded mechanics, all creation-time:

- Reconciler spawn: `POST /api/session` with
  `{"agent": <name>, "title": <slug>, "location": {"directory":
  "/abs/repo/root"}, "model": {...}, "metadata": {...}}`
  (`boards-reconcile` spawn contract). `location` is creation-only;
  a PATCH silently ignores it. The prompt body is flat
  `{"text": ...}`, ~1.2 KB ceiling, longer briefs ride a HANDOFF file.
- `agent-board` direct spawn: same contract, cited from
  `boards-intake` ("Kickoff spawn"), default `agent-board-coord`,
  `agent-variant-coord` only when explicitly asked, `pipeline_status`
  read-only, never claims.
- Session metadata/title: `PATCH /api/session/*` (in-work mark,
  archive, rename). No documented `agent` field on PATCH anywhere in
  the skills, the plugin, or the agent sources. The plugin's
  `rename` action writes title only.

So "agent-board/coord in-place agent switch" has no grounded
mechanism as a live-session agent change. The plausible readings the
plan must pick between:

1. Spawn-time selection only: when `agent-board` (or the reconciler)
   spawns, it picks the coord agent from the Coord field — which is
   already the spawn contract, and after the merge there is only one
   coord to pick, so the "switch" disappears.
2. A live-session switch: needs an OpenCode API fact this scout could
   not ground (whether `PATCH /api/session/:id` accepts `agent`, and
   what it does to permissions/skill loads mid-run). Flagged as
   `Needs research: yes` in the RESULT.

## 7. Gate scripts and plugin name lists

- `scripts/agent-board-coord-gate.sh` — the `/pipeline-boards-hourly`
  session operand. Liveness set (jq filter, line 264): the four live
  names (`agent-board-coord`, `agent-variant-coord`,
  `agent-dep-coord`, `agent-card-reconcile`) plus five retired names
  kept legacy (cf-197 C05 shape). A dropped name reads IDLE — the
  header states this hazard explicitly. Renaming the script is safe
  only if the `.rulesync/commands/pipeline-boards-hourly.md` `!`
  block and the command description move with it; the gate's own name
  is not load-bearing, the agent-name set is.
- `scripts/session-noop-audit.sh` — `COORD_AGENTS` tuple with the
  same four live + three legacy names.
- `.opencode/plugin/card-runner/core.ts` `BOARD_COORD_AGENTS` and
  `compaction.ts` `HANDOFF_FULL_AGENTS` — exact-name lists of the
  three coords + reconciler. The plugin is hand-managed (not
  rulesync-generated); a new coord name must be added there by hand,
  and the old names removed, or the board-block/compaction legs stop
  matching.
- `scripts/board-preload-probe.sh` — creates throwaway
  `agent-board-coord` probe sessions; needs the new name.
- `.agents/loops/pipeline-worker.md` — retired history, `agent:
  agent-board-coord-pr`, `enabled: false`. Dated history; leave it.
- `.agents/loops/card-reconcile.md` — live walker, `agent:
  agent-card-reconcile`, `enabled: true`, model
  `gpu-ai/qwen3.8-flash-next-radiance-long-context`. Untouched by
  the coord merge except its spawn roster prose.

## 8. Commands

`.rulesync/commands/` (generated twins in `.opencode/commands/`):

| Command | `agent:` operand today |
|---|---|
| `pipeline.md`, `pipeline-pr.md`, `pipeline-resume.md`, `pipeline-resume-pr.md` | `agent-variant-coord` |
| `pipeline-boards.md`, `pipeline-boards-pr.md`, `pipeline-boards-hourly.md` | `agent-board-coord` |
| `wekan-board-context.md` | `agent-board` |
| `wekan-board-provision.md` | (no agent operand in frontmatter) |

No command names `agent-dep-coord` — dep runs arrive only via the
reconciler spawn or a named-card board launch. A single coord means
all seven pipeline commands point at one agent; the `-pr` distinction
currently lives in the command name and the `agents-push-pr` load, not
in a different agent. The hourly command's description says
"gated variant of /pipeline-boards for agent-board-coord" — that
sentence and the gate script name are the only places the hourly
surface names a coord.

## 9. CI — the real PR gates, and the chart gap

`.forgejo/workflows/`:

- `aislop.yaml` — `on: pull_request` only. `npx aislop@0.20.0 ci
  --changes --base origin/main`. No ROLE guard.
- `rulesync.yaml` — `on: pull_request` only.
  `npx rulesync@37.0.0 generate --check` (generated-surface drift).
- `build-containers.yaml` — `pull_request` to `main` with
  `paths: ['containers/**']` (plus `workflow_dispatch` /
  `workflow_call`). A PR touching only charts/services runs no
  container build.
- `build-charts.yaml` — **not a PR gate**: `workflow_call` +
  `workflow_dispatch` only; invoked by `main-sync.yaml` on a
  prod-main push. Its per-cell smoke is `helm lint`/`helm package`
  style validation, but it never runs on a PR. This is the gap the
  card names: no helm/chart validation on PR.
- `renovate.yaml`, `main-sync.yaml`, `push-argocd.yaml`,
  `push-coder-template.yaml`, `push-mirrors.yaml`,
  `builder-bootstrap.yaml` — none is a `pull_request` gate.

`agents-push-pr`'s `-pr testing flow` section describes a draft/ready
tier flow (L7–L12 ledger cards) that is **assumed**, not shipped — the
section itself says the mechanics ship under follow-up cards. The
Testing section the card wants should name the three real gates above
and state the chart gap as a gap, not as an assumed tier.

## 10. MCP / cluster ids involved

- `dev-boards` — the WeKan MCP surface for every board read/write;
  server-side login-mint auth (`WEKAN_USERNAME`/`WEKAN_PASSWORD` from
  Bitwarden); agents never handle credentials. `boards-pickup` Board
  facts — access names the tool set.
- `readonly-forgejo` / `global-forgejo` — prod forge read/write tiers
  (infra cluster, `charts/hivetools` MCPServer entries
  `mcp-forgejo-readonly` / `mcp-global-forgejo`); the write tier's
  boundary is the mounted PAT's write scopes. `global-forgejo*` is
  what `agent-dep-coord` merges on; `readonly-forgejo` is the
  Verify-after-push read surface (workflow runs / job logs).
- `global-renovate` — Renovate config validation for the dep lane.
- `readonly-<cluster>-kubernetes` — the deploy watcher's ArgoCD
  sync/health reads; `admin-*` stays denied on every coord.
- `readonly-global-wekan` / `readonly-global-grafana` /
  `readonly-global-homeassistant` / `global-searxng` /
  `global-playwright` — the coord fleet's eight explicit rows.
- Board: AI-Dev, key `AD` (slug prefix `ad-<n>-…`), board id
  `TNQJ2BrXenZovngTS` (from the launch brief). Lists: Rework →
  Not Started → Low Priority pickup; Executing / Review / Finished /
  Awaiting Answers / Timeout. Custom-field id for `Coord`:
  `TJqSSy8QyNxbB4k5Q` (from `provision-board.py` comment).
- No live MCP probe was run: this scout was read-only repo grounding;
  the card's live ids were taken from the launch brief and the
  provision engine, not re-read from the board. The plan's first
  board read should re-resolve the Coord field id by name
  (`list_custom_fields`) rather than trusting the comment.

## 11. Pin suites that grade the current shapes

72 test files reference the three coord names. The ones that pin
agent shapes and will need re-pins (not deletions) in this ticket:

- `tests/agent-perms/surface.sh` + `tests/agent-perms/ad-379-dep-coord.sh`
  — permission-block verdict matrices per coord (push tails, roster,
  `tests/**` denies). The dep-coord commit-only pin is the one most
  directly contradicted by a single-coord push tail.
- `tests/agents-map/surface.sh` — Discovery MAP rows vs agent-body
  `## Skills` lists, per coord.
- `tests/boards-map/surface.sh` — boards MAP rows; the dep-coord row
  deliberately pins no resolution of its `boards-pickup`/`kickoff`/
  `lifecycle` loads (Q26, owner 2026-12-24) — a single coord resolves
  that, but the suite's pin must be rewritten, not just extended.
- `tests/ad-415-spawn-routing/surface.sh` — Coord=Dep Mgr spawn
  routing, no-hardcoded-id law, fleet-table parity.
- `tests/agent-board-coord/{gate,rulesync-surface,agents-md}.sh` —
  gate script, generated-surface parity, AGENTS.md prose.
- `tests/cf178-checklist-law`, `tests/cf96-lifecycle`,
  `tests/wekan-board-provision/{surface,ad-377-restructure}.sh` —
  the twelve Lifecycle names and the Coord option lists.
- `tests/boards-split`, `tests/card-reconcile`, `tests/cf251-pr-endstate`,
  `tests/feat-step10-deploy-watch`, `tests/agent-narratives` — roster
  and spawn prose pins.
- `tests/ad-416/{surface,kickoff-checkout}.sh` — the dep-lane merge
  chain and the `--checkout` arm.
- `tests/agent-dep-mgr/*` — dep-mgr posture, changelog ladder,
  `Coord: Dep Mgr` carve-out.

Many older suites (`tests/multi-repo/*`, `tests/cf194/*`,
`tests/kickoff-branch/*`, `tests/dispatcher/*`) already carry
era-gated arms for retired coord names; they are history pins, not
live contracts, and should not be churned for this ticket unless a
live arm actually breaks.

## Open questions for planning (not resolved here)

1. Single coord name and home: keep `agent-board-coord` (the current
   survivor, already the `-pr` default) or mint a new name? The gate
   script, plugin lists, and 72 test files all key on exact names.
2. In-place agent switch: does OpenCode support changing a session's
   `agent` after creation? Needs research (OpenCode API) — no repo
   evidence either way.
3. Version-overload render: does `version: <branch>` on an internal
   chart entry render as a working chart source at that branch, or
   does Initial Deployment need a different lever (the `services`
   ref source, or a `targetRevision` change in the template)?
4. Dep review type: does `agent-review` take the approve/merge
   decision (and `agent-dep-mgr` stays as the assessment/nightly
   worker), or does the review type replace `agent-dep-mgr`? And does
   the nightly loop (`renovate-followup.md`) survive?
5. Test Writing replacement: does `agent-test`'s first-PR / test
   authoring duty move into Initial Deployment, or does the plan keep
   a test-authoring step under a different name?
6. Coord rename: keep the live option ids (`coord-board-pr` etc.)
   and change labels only, or mint new ids? The engine comment says
   ids are live facts; the card lists them as "live ids", which reads
   as keep-the-ids.