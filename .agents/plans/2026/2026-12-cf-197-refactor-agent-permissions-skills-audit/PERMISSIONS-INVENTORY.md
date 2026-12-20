# PERMISSIONS + SKILLS INVENTORY — AD-197 (Phase 1 deliverable)

CANONICAL COPY. C01 (`agent-dev-pr`) staged this document at plans root
(`.agents/plans/PERMISSIONS-INVENTORY.md`, commit `b0714ee2e`); C02 (`code-pr`) re-verified every
headline number against the live tree and the authoritative matrix
(`.rulesync/skills/agents-sync/references/permissions.md`), corrected the findings the C01 review
carried to it, and landed this copy at
`.agents/plans/2026/2026-12-cf-197-refactor-agent-permissions-skills-audit/PERMISSIONS-INVENTORY.md`.
Every correction and every re-derivation verdict is recorded in §12 (the C02 verification pass);
the plans-root staging file is now a stub pointing here.
Phase 1 edits nothing else: no agent, skill, rule, config or test file was changed, and the
machine-global config was read only.

## 0. Provenance and method

- Branch `cf-197-refactor-agent-permissions-skills-audit`, ticket landing parent
  `7bf25587548198d6ca5df0fc1f76b9b88b819ed8`, measured 2026-12-11 in the ticket worktree.
- Host CLI: `opencode --version` answered `opencode v2.4.5` (live read in this lane).
- Population: 36 source files in `.rulesync/subagents/`; the inventory keys 36 rows, one per
  source (`ls .rulesync/subagents/*.md | wc -l` = 36, re-derived in this run).
- Every number below was re-derived from the tree with `grep`/`sed`/`awk`/`wc` over the live
  files, then compared with `EXPLORE.md`. Where the two disagree the live number stands and
  the scout figure is named as refuted: applying the audit's own thesis to the scout snapshot
  is part of the duty (the divergences are listed in §9: four found by the C01 pass, one more —
  the project-array row count — corrected by the C02 pass).
- Source-vs-mirror parity was re-derived for the whole population, not spot-checked: the test
  lane's own shape-aware row accessor (`tests/cf197-permissions-audit/surface.sh` `rows()`)
  extracted every `action/resource/effect` triple from all 27 V2 sources and their mirrors and
  compared hashes: 27/27 identical. The 9 V1 maps have no triple grammar, so their `permission:`
  subtrees were compared with indentation normalised: 9/9 identical. File-name sets are equal
  on both sides (no orphan source, no orphan output).
- Batteries in this lane: `rulesync generate --check` answered
  `✓ All files are up to date.` (rc 0); `bash tests/agent-perms/surface.sh` answered
  `PASS: agent-perms contract checks (24 ok)`; `bash tests/standalone-agents/surface.sh`
  answered `PASS: standalone-agents contract checks (12 ok)`. The lane's own rows put `bash`
  behind `shell '*' ask`, so these legs ran under the harness auto-accept that cf-194 §5
  already recorded on this host; see G-16.
- C02 verification pass (this copy): the `code-pr` lane independently re-derived every headline
  number, the per-file row counts, the twin/variant deltas, the machine-global roster numbers and
  the gap-verdict anchors from the live tree, and cross-checked every "Contract-vs-grant gaps"
  verdict against `agents-sync/references/permissions.md` — verdicts and old→new corrections are
  §12. Provenance law for any number in this document: it is either "live re-check" (C01 or C02,
  dated) or "EXPLORE §n (2026-12-11, HEAD 7bf2558)"; no EXPLORE figure survives here without a
  live re-check behind it.

### Numbers at a glance

| quantity | value | derivation |
|---|---|---|
| agent sources (row keys) | 36 | `ls .rulesync/subagents/*.md \| wc -l` |
| generated mirrors | 36 | `ls .opencode/agents/*.md \| wc -l`, name sets equal |
| V2 permission-array sources | 27 | `grep -l '^  permissions:'` |
| V1 permission-map sources | 9 | `grep -l '^  permission:'` (the `0-pipeline`…`7b-docs-dev` nine) |
| `mode: primary` | 9 | `grep -l '^  mode: primary'` (8 V2 + `0-pipeline`) |
| `mode: all` | 27 | complement of the above |
| deny-all-then-narrow baseline | 8 | first parsed row is `* * deny`: the 6 coord variants + `agent-board` + `agent-card-reconcile` |
| sparse-allow V2 files | 19 | 27 V2 minus the 8 deny-all files |
| sources carrying `question` allow | 36 | V2 row `question/*/allow` or V1 `question: allow` |
| `.rulesync/commands/` sources | 9 | `ls .rulesync/commands/ \| wc -l`, mirrors equal |
| machine-global `agents:` entries | 18 | §5 |
| generated-row parity | 36/36 | §0 method above |

## 1. Parser law: two permission schemas coexist

27 sources carry the V2 `opencode.permissions:` array with `action`/`resource`/`effect` triples.
9 stage files carry the V1 `opencode.permission:` map with the nested `bash:`/`task:` grammar.

AD-296 C03 re-pin (2026-12-17): the pipeline collapse moved the LIVE split to 18 V2
`opencode.permissions:` array sources and 0 V1 map sources (the C02 re-pin below records the intermediate 20); the DECISIONS dated-exception law covers these dated re-pin lines only.

- AD-296 C03 re-pin (2026-12-17): the pipeline collapse (agent-dev-local/-pr/-deploy/-deploy-pr out, agent-dev + agent-deploy in) moved the live derivation to 18 entries / 1 collision (`review`) / 17 orphans / 35 distinct runtime names (18 repo sources + 17 orphans) — `tests/cf197-permissions-audit` t5's anchors and `V2_SPLIT` re-pin with it under the dated-exception law; the C02 line above records the intermediate 20/37.

AD-296 C02 re-pin (2026-12-17): the standalone collapse moved the LIVE split to 20 V2
`opencode.permissions:` array sources and 0 V1 map sources — the
tests/cf197-permissions-audit V2_SPLIT anchor re-pins with the population; the historical
counts above remain this ticket's base audit (the Q-C deletion and the AD-296 C02 collapse
are dated events since).

Any tool that reads this population must branch on schema shape first. A non-branching reader
silently sees nine files as permissionless, and the suite already depends on that reading
(`tests/agent-perms/surface.sh` A16 ok-text: "the nine stage agents verified permissionless";
A24: "the 9 SDLC stage files carry no edit row"). 27 + 9 = 36 is load-bearing, not incidental.

| shape | key | row grammar | files |
|---|---|---|---|
| V2 array | `opencode.permissions:` | `- action: / resource: / effect:` triples, ordered, last match wins | 27 |
| V1 map | `opencode.permission:` | nested maps: `read: allow`, `edit: {'*': deny, …}`, `bash:`, `task:` | 9 |

V1 grammar differences that a flattened matrix would lose:

- `bash:` is the V1 shell key (every V2 file uses `shell`); `task:` is the V1 subagent key
  (V2 uses `subagent`). Only `0-pipeline` carries a `task:` map (`'*': deny` plus eight
  `ask` stage entries); the other eight V1 files carry no `task` key at all, and
  `0-pipeline`'s own body says the stages' "launches nothing" rule "is now held by their
  prompts rather than by their permissions".
- `features/{NNNN}_{slug}/…` grant fiction: the nine V1 edit scopes all name `features/…`
  paths (`features/**`, `features/*/1-deps.md`, `features/*/2-plan.md`, …). There is no
  `features/` directory in this repo (plan work lives in `.agents/plans/`), so every V1 edit
  grant matches nothing here: `ls features/` fails and `git ls-files 'features/*'` is empty.
  The nine stage agents therefore hold no usable write surface at all.
- Two V1 files pin a model the repo does not configure: `3-plan.md:12` and `6-review.md:13`
  carry `model: openrouter/qwen/qwen3.8-2.4t-a95b`. `openrouter` appears 0 times in
  `.opencode/opencode.jsonc` and 0 times in `~/.config/opencode/opencode.json`, and is not in
  `disabled_providers`; the pin is unresolvable on this machine. All 27 V2 sources carry no
  `model:` row.
- The V1 nine are also the only sources with `temperature:` rows (9 of 9: `0-pipeline` 0,
  `1-feature-generation` 0.2, `2-dependency-map` 0, `3-plan` 0.1, `4-tdd` 0.1,
  `5-write-code` 0, `6-review` 0.1, `7a-docs-user` 0.3, `7b-docs-dev` 0.1). No V2 file sets
  temperature.
- rulesync passes the V1 maps through verbatim (no V1→V2 translation): `.opencode/agents/3-plan.md`
  still ships `bash:` at mirror line 19. It does re-indent the map to top level and normalise
  key order (`description, mode, name, model, temperature, permission`), and it strips
  `targets:`.
- Whether host v2.4.5 still honours a V1 `permission:` map at all is not verifiable from the
  repo (see G-20). Two candidate readings: legacy support (the nine are constrained as written)
  or silent ignore (the nine run on the project `* * ask` baseline plus their prose only). The
  distinction decides what "permissionless" in A16 actually asserts, so it belongs at the gate.

## 2. Inventory — one row per agent

The row-per-agent law is about the key set, so the 36 agents are keyed twice in two stacked
tables: §2a carries identity, skills and permission pattern; §2b carries the write/git surface,
combine candidates, unique content and gaps. Same key order in both, so a row reads across.

### 2a. Identity, skills, permission pattern

> **Post-ruling pointer (C08, 2026-12-12):** every count and row in §2a/§2b/§4 is the frozen
> `7bf2558` base snapshot (cf197 legs t2/t3/t10 compare `git ls-tree 7bf2558…` = 36). The
> owner gate rulings applied a live delta on top — read §13 for current truth; do not re-derive
> this table against the working tree.

| Agent | mode | schema | rows | deny-all | Skills (MUST-load) and via what | Permissions pattern, notable rows |
|---|---|---|---|---|---|---|
| `agent-coord` | primary | V2 array | 120 | yes | 8 `/skill` lines, frontmatter-adjacent prose list: agents-sync, executing-plans, opencode, pipeline-conventions, pipeline-kickoff, pipeline-models, pipeline-gates, pipeline-role-coord | `* * deny` first; ONE `read *` allow then `*.env`/`*.env.*` denies after it; `skill * allow` closed by 6 `pipeline-role-*` denies (plan, research, test, dev, review, deploy); 83 shell rows; 9 subagent rows (catch-all deny + 8 allows); 6 verbatim fleet rows `global-playwright*/global-renovate*/global-searxng*/readonly-global-grafana*/readonly-global-homeassistant*/readonly-global-wekan*`; `execute *` + `opencode *` anchor + 5 `opencode_*` naming rows |
| `agent-coord-local` | primary | V2 array | 120 | yes | identical to `agent-coord` (byte-equal save lines 4-5) | identical to `agent-coord`; this is the canonical block the alias copies |
| `agent-coord-pr` | primary | V2 array | 127 | yes | same 8 plus `/pipeline-push-pr` (9) | as `agent-coord` plus the cf-178 PR-transport pair (`curl` pinned to the one repo path, `git credential fill*`) after the read family and before `git *`; push tail replaces the two push denies with 7 rows |
| `agent-board-coord` | primary | V2 array | 126 | yes | 9 `/skill` lines: the coord 8 plus `/boards` | coord block plus `dev-boards*` (narrow board MCP), two extra edit rows (`charts/wekan/rules/**`, `.agents/plans/**/CARD*.yaml`) and the 3 `pipeline_*` verb rows |
| `agent-board-coord-local` | primary | V2 array | 126 | yes | identical to `agent-board-coord` (byte-equal save lines 4-5) | identical to `agent-board-coord`; canonical block of the pair |
| `agent-board-coord-pr` | primary | V2 array | 133 | yes | the 9 plus `/pipeline-push-pr` (10) | board-coord block plus the PR-transport pair and the 7-row push tail; the only sources in the repo carrying `pipeline_claim`/`pipeline_release`/`pipeline_status` allow rows |
| `agent-board` | primary | V2 array | 16 | yes | 2 `/skill` lines: wekan-mcp, boards | `* * deny` first; 6 read rows but NO `read *` (four subtree allows + the two env denies); `execute * allow`; `dev-boards*` as its only MCP grant; `shell * deny` closed by one trailing `ls *` allow; `edit * deny` + `charts/wekan/rules/**`; `subagent * deny` |
| `agent-card-reconcile` | primary | V2 array | 24 | yes | 3 `/skill` lines: wekan-mcp, boards, opencode | `* * deny` first; ONE `read *` + env denies after; `skill`/`question`/`execute` allows; `dev-boards*`; `shell * deny` then 7 `opencode api` session rows + `date *` + `ls`/`ls *`/`pwd`/`pwd *`; `edit * deny` + `charts/wekan/rules/**`; `subagent * deny`; zero `pipeline_*` rows |
| `agent-dev-local` | all | V2 array | 48 | no | 6 `/skill` lines: helm-bjw-s-chart, gitops-workflows, helm-chart-creation, executing-plans, pipeline-conventions, pipeline-role-dev | sparse over the project `ask` default: `edit * allow` then 22 edit narrowings; `shell * ask` then read-only git allows and explicit `git add`/`git commit`/`git push` denies; tier rows `admin* deny`/`readonly*`/`global*`/`dev*` allow; 3 `opencode_*` isolation rows, no `execute` |
| `agent-dev-pr` | all | V2 array | 55 | no | same 6 plus `/pipeline-push-pr` (7) | as `agent-dev-local` plus the PR-transport pair, `git add *`/`git commit *` flipped to allow, `git push*` allow closed by 5 main/force denies; the only source besides its twin that holds `edit .rulesync/subagents/** allow` |
| `agent-dev-deploy` | all | V2 array | 48 | no | 6 `/skill` lines: helm-bjw-s-chart, gitops-workflows, helm-chart-creation, executing-plans, pipeline-conventions, pipeline-role-deploy | dev block minus the `.rulesync/subagents/**` grant (21 edit rows), plus `opencode_worktree_remove` (4 isolation rows); git rows byte-equal to `agent-dev-local` |
| `agent-dev-deploy-pr` | all | V2 array | 55 | no | the deploy 6 plus `/pipeline-push-pr` (7) | git rows byte-equal to `agent-dev-pr` (same md5); keeps `opencode_worktree_remove`, still lacks the subagent-source edit grant |
| `agent-explore` | all | V2 array | 23 | no | 1 `/skill` line only (pipeline-conventions); the role contract is inline in the body (no `pipeline-role-explore` skill exists) | `read * allow` first; `list * allow`; `webfetch allow`, `websearch DENY`; `edit * deny` + `.agents/plans/**`; `shell * ask` + `git status/log/diff` + `ls *`; no `execute` row |
| `agent-fuser` | all | V2 array | 34 | no | 3 `/skill` lines: pipeline-conventions, pipeline-role-fuser, opencode | `edit * deny` + `.agents/plans/**`; the widest read-only git set of the plans-only group (`status/log/diff/show/merge-base/branch/worktree list`); `opencode api get /api/session*` + `opencode api post /api/session/*`; `opencode *` anchor + `execute` + `worktree_list` + `session_move`; no `list` row |
| `agent-plan` | all | V2 array | 23 | no | 6 `/skill` lines: helm-bjw-s-chart, gitops-workflows, helm-chart-creation, writing-plans, pipeline-conventions, pipeline-role-plan | `edit * deny` + `.agents/plans/**`; `shell * ask` + `git status/log/diff/show` + `ls *` + `helm lint/template`; no `list` row; 3 dead `read` re-list rows |
| `agent-research` | all | V2 array | 23 | no | 3 `/skill` lines: storm, pipeline-conventions, pipeline-role-research | `read * allow` first; `list * allow`; `webfetch` and `websearch` both allow (the only pipeline role with search open); `edit * deny` + `.agents/plans/**`; git reads + `ls *`, no helm rows |
| `agent-review` | all | V2 array | 23 | no | 5 `/skill` lines: helm-bjw-s-chart, gitops-workflows, helm-chart-creation, pipeline-conventions, pipeline-role-review | identical row shape to `agent-plan` (same 23 rows, same md5 of the git block); the only lane whose contract orders a chunk-file write, which its `.agents/plans/**` allow does cover |
| `agent-test` | all | V2 array | 33 | no | 2 `/skill` lines: pipeline-conventions, pipeline-role-test | `read * allow` first; `list * allow`; 11 edit rows starting `edit * deny`; the ONLY source with `helm unittest`; `shell * ask` + git reads + `ls *` + helm; the two `.rulesync/{rules,skills}` allows are dead code (§7 Class D, G-5) |
| `ask` | all | V2 array | 14 | no | 1 `/skill` line: role-ask | `read * allow`; `glob`/`grep`/`list`/`webfetch`/`websearch` allow; `edit * deny`; `shell * deny` + four read-only allows (`git status*`, `git log*`, `git diff*`, `ls *`); NO `subagent` row at all; no MCP tier rows |
| `code` | all | V2 array | 88 | no | 2 `/skill` lines: executing-plans, role-code | `edit * ask` (ask-over-everything, not deny-all) plus `ask .github/**` and six path allows; 65 git rows (18 allow / 46 deny) with `git push*` at **ask**; `todoread`/`todowrite` allow; 3 isolation rows; no `subagent` row; no MCP tier rows |
| `code-pr` | all | V2 array | 90 | no | the `code` 2 plus `/pipeline-push-pr` (3) | as `code` with `git push*` flipped ask→allow and the widest push tail in the repo (11 push rows: allow + 10 main/force denies incl. the `git *` twins), plus the PR-transport pair |
| `debug` | all | V2 array | 18 | no | 2 `/skill` lines: systematic-debugging, role-debug | `edit * allow` with no narrowing (the broadest write surface in the repo); `shell * ask` + git reads + `git push* deny` + `ls *`; `todoread`/`todowrite`; no `subagent` row; no MCP tier rows |
| `dev` | all | V2 array | 47 | no | 2 `/skill` lines: executing-plans, role-dev | the standalone implementer block: `edit * allow` + 21 narrowings; `git add *`/`git commit *` **allow**, `git push*` deny; byte-equal to `dev-local` save lines 4-5 |
| `dev-local` | all | V2 array | 47 | no | identical to `dev` | identical to `dev`; canonical block of the pair |
| `dev-pr` | all | V2 array | 52 | no | the standalone 2 plus `/pipeline-push-pr` (3) | `dev` block + `git push*` allow + 5 main/force denies; deliberately carries NEITHER cf-178 PR-transport row, so unlike `agent-dev-pr` it cannot reach the Forgejo API |
| `planner` | all | V2 array | 17 | no | 2 `/skill` lines: writing-plans, role-planner | `edit * deny` + `.agents/plans/**`; `shell * ask` + git reads + `helm lint*/template*`; `todoread`/`todowrite`; no `subagent` row; no MCP tier rows |
| `review` | all | V2 array | 18 | no | 1 `/skill` line: role-review | `edit * deny` (writes nothing at all, unlike `agent-review`); `shell * ask` + 7 read-only git allows (`status/log/diff/show/merge-base/rev-parse/ls-files`) + helm; no `subagent` row; no MCP tier rows |
| `0-pipeline` | primary | V1 map | 0 | n/a (no array) | 0 `/skill` lines; prose in "Skills and MCP servers" tells it to consult the session skill list and name stage skills for its children | `read/glob/grep: allow`; `edit: {'*': deny, features/*/pipeline-log.md: allow}`; `bash: {'*': deny, git status*, git log*: allow}`; `task: {'*': deny, eight stage ids: ask}`; `webfetch/websearch: deny`; `skill/question: allow`; temperature 0 |
| `1-feature-generation` | all | V1 map | 0 | n/a | 0 `/skill` lines; prose names no skill id | `edit` closed except `features/**`; `bash: {'*': deny, ls features*, git log*: allow}`; `webfetch/websearch: deny`; temperature 0.2 |
| `2-dependency-map` | all | V1 map | 0 | n/a | 0 `/skill` lines; prose names no skill id | the only V1 with `webfetch: allow`; `bash` baseline `ask` with ~30 analysis verbs allowed (`rg`, `find`, `tree`, `ctags`, `npx madge`, `osv-scanner`, `govulncheck`, …) and installs denied; `git *: allow` closed by `git push*`/`git commit*` denies; `edit` only `features/*/1-deps.md` |
| `3-plan` | all | V1 map | 0 | n/a | 0 `/skill` lines; prose names helm-chart-creation, helm-bjw-s-chart, gitops-workflows, argocd-advanced | `model: openrouter/…` (dead pin); `edit` only `features/**`; `bash` closed except `git log*`, `git diff*`; temperature 0.1 |
| `4-tdd` | all | V1 map | 0 | n/a | 0 `/skill` lines; prose names no skill id | `edit` opens 8 test-path globs (`**/*.test.*`, `**/tests/**`, …) + `features/*/3-test-spec.md`; `bash` baseline `ask` + test runners (`npm test*`, `npx playwright test*`, `mutmut*`, …) with installs denied; temperature 0.1 |
| `5-write-code` | all | V1 map | 0 | n/a | 0 `/skill` lines; prose names helm-chart-creation, helm-bjw-s-chart, kubernetes-skill, container-creation, gitops-workflows | `edit: {'*': allow}` closed by test paths, every lockfile/manifest, and `features/**` (then one `features/*/4-code-changes.md` re-allow); `bash` baseline `ask` + test runners + `git diff*/status*`; temperature 0 |
| `6-review` | all | V1 map | 0 | n/a | 0 `/skill` lines; prose names kubernetes-skill and orders `helm lint`/`helm template` runs (no helm grant in `bash` — G-19) | `model: openrouter/…` (dead pin); `edit` only `features/*/5-review-notes.md`; `bash` baseline `ask` + five git read verbs + nine test/lint runners; temperature 0.1 |
| `7a-docs-user` | all | V1 map | 0 | n/a | 0 `/skill` lines; prose names no skill id | `edit` only `features/*/6-docs-user.md`; `bash: {'*': deny, git diff*/log*/show*: allow}`; temperature 0.3 |
| `7b-docs-dev` | all | V1 map | 0 | n/a | 0 `/skill` lines; prose names no skill id | `edit` only `features/*/6-docs-dev.md`; `bash: {'*': deny, git diff*/log*/show*/status*: allow}`; temperature 0.1 |

### 2b. Write surface, git posture, combine candidates, unique content, gaps

Push-capable means the file carries a `git push*` **allow** row. Refs and gate are spelled out
per row: the only sanctioned gate is `pipeline-push-pr`, and every push-capable file denies the
protected-branch token in command text (`git push*main*`).

| Agent | edit | git (add / commit / push, refs + gate, tail shape, alias class) | Overlap / can-combine candidates | Unique content (do not drop) | Contract-vs-grant gaps |
|---|---|---|---|---|---|
| `agent-coord` | ONLY `.agents/plans/**/STATE.json`, `…/DECISIONS.md`, `…/FRICTION.md` (3 allows after the deny baseline); plan-of-record, `chunks/*`, `RESEARCH.md`, `EXPLORE.md` are all denied | add YES, commit YES (broad `git *` allow), push NO; tail shape class A; alias class: commit-only alias of `agent-coord-local` | coord trio (120/120/127) is a near-clone triple; and the whole coord pair-of-triples with `agent-board-coord*` (126/126/133) differs by 6 rows | the pipeline's sole committer posture; `pipeline-role-*` skill firewall (6 denies); the kickoff probe + surface-check shell family (`bash scripts/kickoff-mint-branch.sh *`, `kickoff-warm-location.sh`, `session-origin.sh*`, `date *`, `ls`/`ls *`/`pwd`/`pwd *`) | G-1 (`opencode_worktree_create` names an absent tool), G-2 (`opencode *` anchor grants nothing), G-42 (no cluster-facing MCP row while `AGENTS.md`'s table calls `readonly-<cluster>-kubernetes` a near-always), G-16 (`ask` behaves as allow under auto-accept) |
| `agent-coord-local` | same 3-file scope | same as `agent-coord`; tail class A | the `-local`/alias pair is byte-identical save lines 4-5; a generator-level alias mechanism is the combine candidate | identical body; the pair exists because commands, the hourly gate and saved approvals address the plain name | as `agent-coord` |
| `agent-coord-pr` | same 3-file scope | add YES, commit YES, push YES (ticket branch only, gate `pipeline-push-pr`, never the protected token, never force); tail class B (7 rows) | third member of the coord triple; carries the same +7-row delta as `agent-board-coord-pr` over its `-local` | one of only two coord variants with an HTTP-capable shell pair (`curl` pinned to one host+repo path, `git credential fill*`); roster slots name `agent-dev-pr` + `code-pr` | G-1, G-2, G-42, G-16; plus G-12 (tail has no `--force`/`-P` push rows of its own, it leans on the floor's `git * --force*`) |
| `agent-board-coord` | coord 3 files + `charts/wekan/rules/**` + `.agents/plans/**/CARD*.yaml` (5 allows) | add YES, commit YES, push NO; tail class A; alias class: commit-only alias of `agent-board-coord-local` | board-coord triple (126/126/133) and, two rows away from its 6 coord siblings, the whole six-file coord block | `dev-boards*` board MCP grant + the three `pipeline_*` registration verb rows (the board-coord trio is the only carrier of `pipeline_*` rows in the repo); `bash scripts/board-preload-probe.sh *` | G-1, G-2, G-42, G-16; G-4 (its rows carry 3 of the 4 verbs the doctrine names) |
| `agent-board-coord-local` | same 5 allows | same; tail class A | byte-identical to `agent-board-coord` save lines 4-5 | as `agent-board-coord` | as `agent-board-coord` |
| `agent-board-coord-pr` | same 5 allows | add YES, commit YES, push YES (ticket branch, gate `pipeline-push-pr`); tail class B | third of the board triple; shares the identical `-pr` delta with `agent-coord-pr` | the only file that both registers runs and can push; roster slots name `agent-dev-pr` + `code-pr` | G-1, G-2, G-4, G-42, G-12, G-16 |
| `agent-board` | `edit * deny` + `charts/wekan/rules/**` only | no git rows at all (add/commit/push all closed by the `shell * deny` baseline); alias class: standalone variant, no twins | shares its whole shape with `agent-card-reconcile` (deny-all + execute + single `dev-boards*`); the pair differs by the reconciler's session-API family | the only agent whose reads are four enumerated subtrees with no `read *` allow, so its `.env` deny rows exist to close `.env` files sitting INSIDE those subtrees (the flat matcher makes `.agents/plans/**` match `.agents/plans/prod.env`); "reports board state in its answer, writes no files" | G-41 (read set is four enumerated subtrees with no `read *` allow, so `AGENTS.md`, `.rulesync/**` and `.opencode/agents/**` are unreadable to it even though `AGENTS.md` runs `/wekan-board-context` as it and the collector's job is repo context), G-16 (its `shell '*' deny` is a true deny, not the `ask` that auto-accept is currently softening elsewhere) |
| `agent-card-reconcile` | `edit * deny` + `charts/wekan/rules/**` only | no git rows at all; the scheduled walker commits and pushes nothing; alias class: standalone, no twins | `agent-board` (16 rows) is its shape twin minus the 7 session-API rows | the `pipelineDispatcher` self-marking duty, the process-agnostic liveness floor (`:119`), the never-quote-the-path grant law (`:123`), the ~3.0 KB `metadata` PATCH bound, the 15-minute question clock posture | **G-3 (highest severity): body `:117-118` orders `pipeline_status` first and rides `pipeline_reconcile_state` for its read/write legs, while the file carries ZERO `pipeline_*` rows behind a `* * deny` baseline** (cf-194 measured 0/4); G-1/G-2 absent here (no `opencode_*` rows); G-16 |
| `agent-dev-local` | everything except the test paths and `.agents/plans/*/*` (depth-2 deny), plus the context tiers: `skills/**` allow, `.rulesync/**` ask with `.rulesync/{rules,skills}/**` and `.rulesync/subagents/**` allowed after it, `.opencode/opencode.jsonc`/`skills-lock.json`/`rulesync.jsonc` ask, generated surfaces + `.kilo` + `.agents/{skills,agents,commands}` deny, `.agents/notes/**` allow | add NO (explicit deny), commit NO (explicit deny), push NO (explicit deny); tail class F-lite (three single-word denies); alias class: pipeline `-local` variant | its own pair with `agent-dev-pr` (+7 rows), the standalone `dev`/`dev-local` pair, and `code`'s implementer block | the A24-pinned `edit .rulesync/subagents/** allow` row (with `-pr`: the only two sources that may change an agent definition); the RESIDUAL RISK comment that records owner-accepted blast radius | G-7 (three dead `read` re-list rows), G-10 (no `.agents/plans/**` path means the depth-2 deny plus the `edit *` allow are the whole story: it CAN write plans-root depth-1, which is what this chunk used), G-16 |
| `agent-dev-pr` | identical 22-row edit block to `agent-dev-local` | add YES, commit YES, push YES (ticket branch only, gate `pipeline-push-pr`); tail class C (allow + 5 denies); alias class: `-pr` variant, twin-law row noted in-file at the subagent grant | the dev pair and the two other `-pr` lanes (`code-pr` tail class D, `dev-pr` class C) | the live pipeline lane that commits its own chunk AND can push (its deploy twin has the same git rows but ships DEFINITION-ONLY); carries the twin-law comment | G-1, G-7, G-16; G-13 (`git status \| <verb>` reads as allow — no `git *` row here, so the smuggle class does not apply, but the `curl` row's prefix-only pinning does) |
| `agent-dev-deploy` | dev block WITHOUT the `.rulesync/subagents/**` allow (21 edit rows) | add NO, commit NO, push NO (git rows byte-equal to `agent-dev-local`); alias class: DEFINITION-ONLY deploy variant | its pair with `agent-dev-deploy-pr`, and the whole dev block family | `opencode_worktree_remove` (the deploy fixer closes its OWN worktree) | G-1, G-7, G-11 (matrix calls this block a verbatim mirror of `agent-dev-local`; it is not: the subagent-source grant is missing), G-18 (nothing launches the pair today) |
| `agent-dev-deploy-pr` | same 21-row block (still no subagent-source grant) | add YES, commit YES, push YES (gate `pipeline-push-pr`); git rows byte-equal to `agent-dev-pr` (same md5); tail class C | the deploy pair; and equality-with-`agent-dev-pr` is already pinned by `tests/agent-dev-deploy/surface.sh` t2 | `opencode_worktree_remove` + the dev-side directional delta set | G-1, G-7, G-11, G-18 |
| `agent-explore` | `edit * deny` + `.agents/plans/**` (its `EXPLORE.md` at the feature-folder path); nothing else, `/tmp/opencode` included | add NO, commit NO, push NO — no write verb rows at all; alias class: standalone variant | the 4-set: `agent-plan`, `agent-research`, `agent-review` (each exactly 23 rows, same shell family modulo `git show`/helm) | the only inline role contract in the population (no `pipeline-role-explore` skill, negative-pinned); the scout's file/line citation discipline | G-14 (`websearch` deny is deliberate per the matrix, so a scout that needs web grounding must escalate), G-15 (`list *` allow: see the corrected asymmetry in G-15), G-7 |
| `agent-fuser` | `edit * deny` + `.agents/plans/**`; it writes into the CONFIRMED base worktree after `session_move` | add NO, commit NO, push NO; the widest read-only git set (`status/log/diff/show/merge-base/branch/worktree list`); alias class: standalone | closest to the 4-set plus `review`'s read set; not a twin of anything | the fusion-plan law (`FUSION-REPORT.md` + `<plan-file>-fusion.md`, the sanctioned second plan file), `opencode api get/post` session lookup + hand-back prompt; one of only two **V2** sources with no "Compaction & fresh-start" section (with `agent-board`; the nine V1 files carry no such section either — different grammar, outside that statement's scope) | G-1 absent (no `worktree_create` row here), G-2 (`opencode *` anchor), G-17 (no `list` row although its flow lists worktrees/sessions) |
| `agent-plan` | `edit * deny` + `.agents/plans/**` | add NO, commit NO, push NO; git reads incl. `git show *` + helm; alias class: standalone | 4-set (`agent-explore`, `agent-research`, `agent-review`); `agent-plan` and `agent-review` share an identical 23-row block apart from prose | the plan boilerplate copy duty and the mandatory `## Commands` section ownership | G-7 (3 dead `read` re-list rows), G-15 (no `list` row where explore/research/test have one), G-16 |
| `agent-research` | `edit * deny` + `.agents/plans/**` | add NO, commit NO, push NO; git reads, no helm rows; alias class: standalone | 4-set; its 23 rows differ from `agent-explore`'s only in `websearch` allow vs deny | the only `storm` MUST-load and the only open `websearch` among pipeline roles; `RESEARCH.md` single-authorship | G-7, G-16 |
| `agent-review` | `edit * deny` + `.agents/plans/**` (covers `chunks/*.md`, the one write its contract orders) | add NO, commit NO, push NO; git reads incl. `git show *` + helm; alias class: standalone | 4-set, and byte-shape-identical to `agent-plan` | the only role whose contract orders a chunk-file append ("Review notes") AND whose grant covers it; tests stay read-only (repair routes back to the test session) | G-7, G-15 (no `list` row), G-16 |
| `agent-test` | `edit * deny` + `charts/**/tests/**`, `containers/**/tests/**`, `tests/**`, `skills/**`; `.rulesync/rules/**` and `.rulesync/skills/**` are ALLOWED on paper but sit BEFORE the `.rulesync/** ask` row, so they are dead code; no `.agents/plans/**` row at all | add NO, commit NO, push NO (no rows for them); alias class: standalone | its shape mirrors the other read-mostly lanes; its context tier is the same table `agent-dev-*` implement, only inverted in order | `helm unittest` is granted here and nowhere else; the single-session-writes-all-chunks duty | **G-5 (row-order inversion, live since cf-106: `.rulesync/** ask` at `:61-63` after the allows at `:55-60`)**; G-6-adjacent: no `.agents/plans/**` row, which today matches its contract's explicit "never … anything under `.agents/plans/`" |
| `ask` | `edit * deny` (nothing writable) | add NO, commit NO, push NO; `shell * deny` + `git status*`/`log*`/`diff*`/`ls *`; alias class: standalone | `planner` (17 rows) and `review` (18) are the same read-only posture with different shells | the only file whose shell baseline is `deny` among the standalone read-only trio | G-8 (no MCP tier rows: `readonly-*` calls hit the project `* * ask`), G-9 (no `subagent` row: "launches nothing" is prose), G-16 |
| `code` | `edit * ask` with `charts/**`, `services/**`, `custom-values/**`, `containers/**`, `skills/**`, `.agents/plans/**` allowed; `.github/**` ask | add YES, commit YES, push ASK (an interactive human is the only authoriser); main-advancing floor denies; tail class E; alias class: standalone (its `-pr` twin is `code-pr`) | `code`/`code-pr` twin pair (delta: 2 rows + push effect); and its git floor is a narrower copy of the coord family's 51-row floor | the sanctioned "second implementer" roster slot; the floor-as-enumeration note that `branch -B`/`-C`/`-c`/`--move` on the protected branch stay OPEN spellings | G-8, G-9, G-1, G-7-adjacent (its `edit * ask` baseline means any unlisted path prompts) |
| `code-pr` | identical 8-row edit block to `code` | add YES, commit YES, push YES (ticket branch, gate `pipeline-push-pr`); tail class D (11 push rows, both twin families, no `-P` anywhere); alias class: `-pr` twin of `code` | the twin pair; and the tail is the widest force enumeration in the repo (the shape a unification pass would have to keep) | `git * push*main*` single-space spelling (unique: the coord family spells it `git * push *main*`), the double-space trap; the PR-transport pair | G-1, G-8, G-9; G-12 (no `-P` rows: a `-P` push resolves to the earlier `git push*` allow), G-16 |
| `debug` | `edit * allow` with no narrowing (the broadest write surface in the population) | add/commit fall through to `shell * ask` (no rows); push explicit deny; alias class: standalone | nothing duplicates it; its breadth is what an A24 lane sweep flags as an allow path to `.rulesync/subagents/**` by way of `edit *` | the systematic-debugging contract plus the scope tripwire; A24's lane sweep names `debug` as an allow lane for subagent sources despite carrying no subagent-source row | G-1, G-8, G-9, G-11-adjacent (a broad `edit * allow` in an audit population whose thesis is least privilege) |
| `dev` | 21-row implementer block, identical to `dev-local` and equal to the agent pair's shape minus the `.rulesync/subagents/**` grant | add YES, commit YES, push NO (explicit deny); tail class F-lite; alias class: commit-only alias twin of `dev-local` | the standalone `dev`/`dev-local` pair (byte-equal save lines 4-5) and the pipeline `agent-dev-*` pair (same shape, different commit effects) | the standalone lane a user hands work to; keeps `git add`/`commit` allow where the pipeline `-local` denies them | G-7, G-16 |
| `dev-local` | identical to `dev` | identical to `dev`; tail class F-lite | byte-identical to `dev` save lines 4-5 | as `dev` | as `dev` |
| `dev-pr` | identical 21-row block | add YES, commit YES, push YES (ticket branch, gate `pipeline-push-pr`); tail class C; alias class: `-pr` variant, no alias twin | the `dev` trio; and `agent-dev-pr` is the same except for the two PR-transport rows | the one push-capable lane that CANNOT reach the Forgejo API (no `curl`, no `git credential fill*` row) | G-7, G-16; asymmetry with `agent-dev-pr` is intentional (cf-178 ruling 10 scoped the pair to five named sources) |
| `planner` | `edit * deny` + `.agents/plans/**` (root plans and ticket folders both) | add NO, commit NO, push NO; `shell * ask` + git reads + helm; alias class: standalone | overlaps `agent-plan` (same edit shape, one fewer row family) | the "read-only git, no commits" planner whose `## Commands` section is mandatory | G-8, G-9, G-16 |
| `review` | `edit * deny` with no allow row at all (writes nothing, unlike `agent-review`) | add NO, commit NO, push NO; 7 read-only git allows; alias class: standalone | overlaps `agent-review` in purpose, not in rows (18 vs 23) | the advisory reviewer that cannot even record its findings in a plan folder | G-8, G-9, G-16; G-6 (the counterpart of the `agent-test` case: contract and grant agree that it writes nothing, so findings live in RESULT) |
| `0-pipeline` | `edit` closed except `features/*/pipeline-log.md`, a path that does not exist here → no usable write surface | no add/commit rows; `bash` closed except `git status*`/`git log*`; push unreachable; alias class: V1 stage agent | the whole V1 nine are one combine candidate (single template, nine parameter blocks) | the two-level-hierarchy law in "Notes on your own limits" and the deliberate absence of a `task: deny` on its stages (the guard doubles as the children's context probe) | G-20 (V1 grammar may be ignored by host v2.4.5: unverifiable), G-21 (`features/` grants match nothing, so a `mode: primary` session the roster still advertises has no usable write path) |
| `1-feature-generation` | `edit` closed except `features/**` → unusable here | push unreachable (`bash` closed); alias class: V1 stage agent | V1 nine; also one of the ten names the machine-global `agents:` map duplicates (§4) | the INVEST + WEESLD story method and the "never ask the user, document the assumption" rule | G-20, G-21 |
| `2-dependency-map` | `edit` closed except `features/*/1-deps.md` | `git *: allow` under an `ask` baseline, closed by `git push*` and `git commit*` denies: the only V1 file that can reach git writes at all (`git checkout`, `git switch`, `git reset` are all inside the allow) | V1 nine; its machine-global near-namesake `dependency-mapper` is one of the eight orphans (§4) | the package-verification gate and the ~30-verb dependency-analysis allow list; the only V1 with `webfetch: allow` | G-20, G-21, G-24 (`git *` under `ask` is the same string-matching posture the coord family carries, here without the deny floor) |
| `3-plan` | `edit` closed except `features/**` | push unreachable; alias class: V1 stage agent | V1 nine; `planner`/`agent-plan` are the modern equivalents of this role | the full stage-3 output format (files affected / architecture decisions / cross-layer coordination) | G-20, G-21, G-25 (`model: openrouter/…` unresolvable → the launch either fails discovery or silently inherits the session model) |
| `4-tdd` | `edit` opens every test-path glob repo-wide (`**/tests/**`, `**/*.test.*`, …) but the plan record path is `features/…`; so it CAN write tests anywhere in this repo | push unreachable; `bash` baseline `ask` with test runners allowed, so it can execute arbitrary npm scripts under an `ask` that auto-accepts (§0 note) | V1 nine; overlaps the modern `agent-test` role but with a much wider surface | the "prove the red" duty and the mutation-audit section | G-20, G-21, G-26 (`**/tests/**` allow is broader than the pipeline's per-path test grant) |
| `5-write-code` | `edit * allow` closed by test paths, lockfiles and `features/**` | push unreachable (no rows); alias class: V1 stage agent | V1 nine; the same block as `code`/`debug` in V1 grammar | the change-manifest format and the dependency-file deny list | G-20, G-21, G-26 |
| `6-review` | `edit` closed except `features/*/5-review-notes.md` | push unreachable; `bash` allows five git reads and nine test/lint runners | V1 nine; overlaps `agent-review` | the emoji-graded findings format and "run the suite yourself" duty | G-20, G-21, G-25 (dead model pin), G-19 (body orders `helm lint`/`helm template` but its `bash` map grants neither) |
| `7a-docs-user` | `edit` closed except `features/*/6-docs-user.md` | push unreachable; alias class: V1 stage agent | the docs pair with `7b-docs-dev` | the task-oriented non-technical doc contract | G-20, G-21 |
| `7b-docs-dev` | `edit` closed except `features/*/6-docs-dev.md` | push unreachable; alias class: V1 stage agent | the docs pair with `7a-docs-user` | the internal-constraints doc contract (architecture, config, integration points) | G-20, G-21 |

## 3. Git posture classes

Six posture classes exist today (A-F); a consolidation pass that "unifies" them changes verdicts
that A11, A12, A17 and S6/S7/S11 pin cell by cell.

| class | carriers | add / commit | push | deny-tail shape (verified row-for-row) |
|---|---|---|---|---|
| A: coord alias + `-local` | `agent-coord`, `agent-coord-local`, `agent-board-coord`, `agent-board-coord-local` | allow / allow (broad `git *` allow) | deny | last two rows are `git push* deny` then `git *push* deny`; the substring form denies any command TEXT containing `push`, which is why commit messages on this repo stay token-clean |
| B: coord `-pr` | `agent-coord-pr`, `agent-board-coord-pr` | allow / allow | allow through the surviving `git *` row | 7 rows, all deny: `git push*main*`, `git * push *main*`, `git * push`, `git push -f*`, `git push -P*`, `git * push -f*`, `git * push -P*`; no `--force` literal in the tail, the floor's `git * --force*` covers it |
| C: dev `-pr` family | `agent-dev-pr`, `agent-dev-deploy-pr`, `dev-pr` | allow / allow (denied in `agent-dev-local`, `agent-dev-deploy`) | allow (`git push*`) | 5 deny rows after the allow: `git push*main*`, `git push --force*`, `git push -f*`, `git push * --force*`, `git push * -f*`; prefix spellings only, no `-P`, no `git *` twins |
| D: `code-pr` | `code-pr` | allow / allow | allow (`git push*`) | 10 deny rows, both the prefix and `git *` twin families of `--force`/`-f`, plus `git push*main*` and the single-space `git * push*main*`; no `-P` row anywhere |
| E: `code` | `code` | allow / allow | ask (`git push* ask`) | the same 10 rows as class D sit behind the ask row, so an interactive human is the only authoriser |
| F: everything else | the other 25 sources | no add/commit rows at all (or explicit denies on the `-local` lanes) | unreachable | `dev`/`dev-local`/`agent-dev-local`/`agent-dev-deploy` carry an explicit `git push* deny`; `2-dependency-map` carries `git push*`/`git commit*` denies under its `git *` allow; the rest rely on the shell baseline |

Refs and gate, uniformly: a push is only ever the run's ticket branch, under `pipeline-push-pr`
(draft PR = unit tier, ready PR = integration tier), never a refspec that advances the default
branch, never force. The token-level consequence is that the protected-branch name and the word
`push` must stay out of git command text and commit message text on this branch (DECISIONS
2026-12-11 "Commit law"; friction class A).

Alias-vs-variant classes, explicit:

| class | members | verified shape |
|---|---|---|
| commit-only alias twins (byte-equal save lines 4-5) | `agent-coord`/`agent-coord-local`, `agent-board-coord`/`agent-board-coord-local`, `dev`/`dev-local` | re-verified in this run with `sed '4,5d' … \| cmp`: all three pairs equal |
| `-pr` variants (real row deltas, not twins) | `agent-coord-pr`, `agent-board-coord-pr`, `agent-dev-pr`, `agent-dev-deploy-pr`, `dev-pr`, `code-pr` | delta = PR-transport pair (5 sources), push tail replacement, roster slot swap, `/pipeline-push-pr` MUST-load |
| standalone singletons | `agent-plan`, `agent-test`, `agent-review`, `agent-research`, `agent-explore`, `agent-fuser`, `agent-board`, `agent-card-reconcile`, `ask`, `planner`, `review`, `debug`, `code` | no twin; each is named directly by commands or rosters |
| V1 stage agents | the nine `0-pipeline`…`7b-docs-dev` | no V2 grammar, no twin; `0-pipeline` is primary-mode |

## 4. Runtime roster beyond the repo

The file-based roster is not the runtime roster. Numbers in this section are re-derived live
from `~/.config/opencode/opencode.json` (read-only; no agent edits it) with the same awk the
test lane uses, and match `tests/cf197-permissions-audit/surface.sh`'s pinned anchors.

- 18 entries in the machine-global `agents:` map.
- 10 of them collide by name with a repo source: `0-pipeline`, `1-feature-generation`,
  `2-dependency-map`, `3-plan`, `4-tdd`, `5-write-code`, `6-review`, `7a-docs-user`,
  `7b-docs-dev`, `review`.
- 8 exist ONLY in the global map (orphans, no repo file): `dependency-mapper`, `docs-dev`,
  `docs-user`, `feature-generation`, `pipeline`, `planning`, `tdd`, `write-code`.
- Distinct agent names at runtime: 36 + 8 = 44. Only the 9 `mode: primary` files can open a
  top-level session; among the eight global-only orphans, `pipeline` declares `mode: primary`,
  `feature-generation` declares `all`, and the other six declare a mode this repo never uses
- AD-296 C02 re-pin (2026-12-17): the live derivation is now 18 entries / 1 collision (`review`) / 17 orphans / 37 distinct runtime names (20 repo sources + 17 orphans) — the Q-C deletion and the standalone collapse moved it; the bullets above remain the pre-Q-C record, and `tests/cf197-permissions-audit` t5's anchors re-pin with the derivation.
- AD-296 C03 re-pin (2026-12-17): the pipeline collapse (four agent-dev/deploy sources out, agent-dev + agent-deploy in) moved it to 18 entries / 1 collision / 17 orphans / 35 distinct runtime names (18 repo sources + 17 orphans) — the C02 line above records the intermediate 20/37; t5's anchors and `V2_SPLIT` re-pin with it under the DECISIONS dated-exception law.
  (`subagent`), a fourth vocabulary value the generator does not emit for any of the 36.
- Merge precedence: project config merges over machine-global, so on every one of the 10
  collisions the repo source wins and the global entry is dead weight. Nothing in the repo
  pins that fact for those ten names, and no repo row records the merge rule, so a reader of
  this repo alone cannot prove which side answers a launch by name. That is the statement the
  gate needs: the precedence is real (documented in `AGENTS.md`, ".opencode/opencode.jsonc
  merged over the machine-global config") but unpinned by any test.
- **Dated re-derivation (post-ruling; re-derived at C08, cf197 t5 law, 2026-12-12; see §13.3):**
  the bullets above are the frozen `7bf2558` inventory-time snapshot — at inventory time the
  machine-global map read **18** entries, **10** name collisions, **8** orphans, distinct
  **36 + 8 = 44**. Post-Q-A+Q-C the live quartet is **18** entries / **1** collision (only
  `review`; the alias trio and the nine stage names left the collision set) / **17** orphans
  (the 8 machine-only names + the 9 Q-C-retired stage names still in the owner-only map) /
  distinct **24 + 17 = 41**. The `agents:` map itself is owner-only and unchanged; COORD ruling
  2026-12-12 holds **41** (the plan's earlier "32" was pre-derivation prose). Merge precedence
  above is unchanged; only the collision count fell 10 → 1, so the repo side still wins every
  remaining collision and the dropped 9 now read as orphans.
- The global 18 are a stale pre-rulesync V1-era copy: their prose still describes
  `features/{NNNN}_{slug}/` artifacts and a two-level subagent hierarchy, and 17 of 18 carry
  Anthropic model pins (`1-feature-generation` carries none):
  `anthropic/claude-sonnet-4-6` ×7, `anthropic/claude-sonnet-4-20250514` ×4,
  `anthropic/claude-opus-4-20250514` ×4, `anthropic/claude-opus-4-1` ×2.
  The 4-sonnet-4-20250514 family was not in `EXPLORE.md` §4a's three-family list (see §9,
  scout-number drift). No `anthropic` provider is configured in the project file, so a launch
  of an orphan name resolves against the machine-global `providers` map, not the repo.
- `default_agent: "plan"` appears in BOTH configs (project `:1666`, global `:1241`) and names a
  built-in agent: neither `.rulesync/subagents/` nor `.opencode/agents/` defines `plan` (the
  repo's planner is `planner`). `EXPLORE.md` §3 records the "do not fix without a ruling" note;
  it stays owner-owned.

## 5. Owner-only machine-local findings

Recorded for the owner; no agent of this ticket edits these files (plan "Out of scope",
`AGENTS.md`: machine-local, owner-owned).

- **23 `playwright_browser_*` rows still live in the machine-global `permissions` array**
  (verified: `sed -n '15,372p' ~/.config/opencode/opencode.json | grep -c 'playwright_browser_'`
  = 23, of 71 total rows, 65 allow / 6 ask). They are bare tool names with no server prefix and
  therefore match nothing: real ids carry the server name (`dev-playwright_browser_*`,
  `global-playwright_browser_*`). The project array documents the same class as swept on
  2026-10-27 and the sweep reached only the project file. Same fix, different file, owner leg.
- **9 `admin-*` MCP servers are `disabled: true` in the machine-global fleet** (30 enabled, 9
  disabled of 39 servers): `admin-gpu-kubernetes`, `admin-grow-kubernetes`,
  `admin-home-kubernetes`, `admin-infra-kubernetes`, `admin-monitoring-kubernetes`,
  `admin-media-kubernetes`, `admin-media-argocd`, `admin-proxy-local-kubernetes`,
  `admin-ai-gpu-kubernetes`. Every `admin*` deny row in every agent is therefore
  belt-and-braces today; if the owner ever re-enables one, the deny rows become the only
  boundary. Not a repo change.
- Legacy 18-entry `agents:` map itself (§4): 10 shadowed rows, 8 orphan names with Anthropic
  pins. Retiring it is an owner act; nothing in the repo can pin it.
- `skills[0]` in BOTH configs is the absolute path
  `/home/coder/CuratedForest.com/content/tech/home-assistant` inside a version-controlled
  project file; it exists on this machine and nowhere else. The machine-global array is also
  longer than the project one (4 entries, including `./skill/`, vs 3), so the two lists have
  drifted apart.
- `default_agent: "plan"` naming (see §4) stays owner-owned.
- Fleet drift against `AGENTS.md`'s MCP table, which the file itself says to keep current:
  `admin-media-argocd` (a service class the table never lists),
  `readonly-gpu-postgres-supabase` (not in the table's examples), the vocabulary line naming
  clusters `proxy-local, proxy-backup` while no `*-proxy-backup-*` server exists in either
  fleet, the `services/` category `proxy-remote` (`AGENTS.md:25`) with no matching server, and
  `ai-gpu` having two kubernetes servers but no postgres server.

## 6. AD-194 cross-reference (corrected premise)

The card names "AD-194 S2/S10 … S15". That premise is wrong as written, and correcting it
matters because Phase 2 would otherwise chase non-existent ledger items.

- The cf-194 ticket folder exists only on `origin/cf-194-reconcile` and
  `origin/cf-194-bug-card-runner-tools-registration` (4 refs match `194`);
  `ls .agents/plans/2026/` on this branch has no `cf-194-*` folder. Evidence route used here
  (both dev-lane-legal reads): `git diff --name-only <base>..origin/cf-194-reconcile` and
  `git diff --no-color <base>..origin/cf-194-reconcile -- …/EXPLORE.md`.
- The S-series is an 8-item **edit-surface** list in that EXPLORE's §4 "Edit surfaces +
  anchors" (`S1` boards Always-link, `S2` the reconciler shell allow-set, `S3` tick lookup,
  `S4` Model(s) default, `S5` `create_card(default_checked=…)`, `S6` spawn bound, `S7` walk
  order, `S8` loop model literal). Verdict: **confirmed, and it stops at S8** — there is no
  S9…S16 anywhere in that file (grep over the full extracted text).
- "query-param reads refused" and "single-port liveness" (the card's S15 framing): **refuted as
  cf-194 claims** (no such text in that ticket's files) but the underlying doctrine is real and
  lives in two live surfaces: `agent-card-reconcile.md:119` ("Your liveness floor is
  process-agnostic: absence from one port is not idle…check every server") and `:123` (the
  never-quote-the-path rule, "a query string is the only sanctioned quoting"), mirrored by
  `boards/SKILL.md:208` ("The liveness floor is process-agnostic"). Record as chat-origin, not
  cf-194-origin.
- cf-194's grant-ledger findings that DO bear on this inventory, each re-checked here:
  "Allow ≠ existence" (`opencode_worktree_create` allowed, tool absent), the agent-scoping
  pattern (`agent-explore` 4/4, `agent-board-coord-pr` 3/4, `agent-card-reconcile` 0/4), the
  three-verb `pipeline_*` tuple plus the in-test comment that says "four", and the stale
  `v2.1.4` cluster. All re-verified live in §7 below.
- cf-194 also corrected its own line-number citations (source vs generated file), which is the
  same trap this inventory hit: quote `.rulesync/subagents/` numbers, never mirror numbers, for
  rows a lane must edit.

## 7. Gap ledger: seeded items with live verdicts

Every row states the verdict word (confirmed / refuted / unverifiable) and the evidence that
decided it. "Seeded" means `EXPLORE.md` §9 or its Gaps 1-20 named it. Ids are stable labels, not a
sequence, so a row cited in a later review note always points at one thing.

| id | gap (seeded unless marked NEW) | verdict | live evidence and what it means |
|---|---|---|---|
| G-1 | `opencode_worktree_create` ×16 grant rows | **confirmed** | `grep -l opencode_worktree_create .rulesync/subagents/*.md` = 16 sources; a live `search("worktree")` in this `agent-dev-pr` session lists exactly 7 `tools.opencode.*` tools (`session.move`, `session.rename`, `worktree_list`, `worktree_remove`, `list_mcp_events`, `list_mcp_resources`, `read_mcp_resource`) and there is no `worktree_create`. Host is v2.4.5. The prose is honest (`pipeline-kickoff:33` names only a name parameter and the branch-mint leg), so the rows are the fiction, not the docs. Kickoff in fact used `git worktree add --detach` + `scripts/kickoff-mint-branch.sh` (DECISIONS 2026-12-11 kickoff). Inventory rule: a grant row is not a capability claim. |
| G-2 | `action: opencode` `resource: '*'` anchor | **confirmed** | present on exactly 7 sources (6 coords + `agent-fuser`); `permissions.md:100` states the anchor "names no `<server>_<tool>` action, so it granted nothing by the documented vocabulary", while the surface suites splice against it and require it to stay exactly one. Dead row class, pin-protected. |
| G-3 | `pipeline_reconcile_state` granted nowhere while doctrine names it | **confirmed (highest severity)** | no source has a `pipeline_reconcile_state` row (grep over `.rulesync/subagents/`), yet `agent-card-reconcile.md:117-118` orders `pipeline_status` first and rides `pipeline_reconcile_state` for the session-state read and its write legs; `boards/SKILL.md:266` calls the set "The FOUR `pipeline_*` tools"; `AGENTS.md:471-472` says the same. cf-194 §8 measured the reconciler at 0/4 reachable and this verb `Unknown tool`. Owner ruled Q2 (2026-12-11) to grant exactly `pipeline_status` + `pipeline_reconcile_state` to the reconciler; that ruling collides with `tests/agent-perms/surface.sh`'s locktools tuple (§8 note R-1), so C04 must move both. |
| G-4 | board-coord trio carries 3 of the 4 doctrine verbs | **confirmed** | `pipeline_claim`/`pipeline_release`/`pipeline_status` allow rows exist on the three board-coord sources only (A15 pins the tuple across six files at one sha256); the plain coord trio carries none, correctly (only board runs register). |
| G-5 | `agent-test` row-order inversion | **confirmed, still open** | `.rulesync/subagents/agent-test.md:55-60` allow `.rulesync/rules/**` and `.rulesync/skills/**`, then `:61-63` puts `.rulesync/** ask` AFTER them, so last-match-wins makes both allows dead code. The same table works in `agent-dev-local.md` because the ask row sits first (`:37-39` of that file's block). cf-106 FRICTION:17 recorded it on 2026-11-03 and it is unchanged. Note that fixing it is a capability INCREASE (ask→allow on two repo-context source trees), so it needs a ruling, not a tidy-up. |
| G-6 | `agent-test` cannot write `.agents/plans/**` | **confirmed as a row fact; its conflict premise refuted** | the file has no `.agents/plans/**` row at all (11 edit rows, none for plans), so the write is denied by the `edit '*' deny` baseline. But `pipeline-role-test/SKILL.md`'s hard rule now says the opposite of what cf-106 FRICTION:59 quoted: "…never … anything under `.agents/plans/`", and `grep -rn 'Test notes' .rulesync/ AGENTS.md` returns zero hits. Today the grant and the contract agree, so this is stale friction rather than an active hang; the open question is whether the pipeline still wants a test-writer record in the ticket folder. |
| G-7 | dead `read` re-list rows | **confirmed (carrier list corrected in C02)** | 13 sources open with `read '*' allow` and then re-list `read .opencode/skills/**`, `.agents/skills/**`, `skills/**` — the named 13: `agent-dev-local`, `agent-dev-pr`, `dev`, `dev-local`, `dev-pr`, `agent-dev-deploy`, `agent-dev-deploy-pr`, `agent-fuser`, `agent-explore`, `agent-plan`, `agent-research`, `agent-review`, `agent-test` (the C01 parenthetical named only 11 of them; C02 re-derived the set and named it in full). Nothing after them re-denies `read`, so all 39 rows are dead code. The exception that proves the rule: `agent-board` lists those same subtrees WITHOUT a `read *` allow, so there they are the only read surface. |
| G-8 | NEW: standalone lanes have no MCP grant rows at all | **confirmed (corrected in C02: array is 50 rows, and it carries two MCP tool-prefix allows)** | `ask`, `planner`, `review`, `code`, `code-pr`, `debug` carry no `readonly*`/`global*`/`dev*`/`admin*` row. The project `permissions` array is **50 rows** (C01 recorded 51 — re-count: `awk '/^  "permissions": \[/{i=1;next} i&&/^  \],?$/{exit} i&&/"action":/{n++}END{print n}' .opencode/opencode.jsonc` = 50), and it carries no MCP *tier* row (`readonly*`/`global*`/`dev*`/`admin*`), but it does carry two MCP tool-prefix **allow** rows: `dev-playwright_browser_*` and `global-playwright_browser_*` (`:1633-1642`). So the standalone lanes' only MCP-relevant project rules are the leading `* * ask` PLUS those two playwright allows: a standalone lane may call the playwright browsers (both servers) but every other MCP call falls to `* * ask`. `AGENTS.md`'s privilege section nevertheless states "The code agent may use `readonly-*` freely" and "planning agents may use `readonly-*` servers" — those tier calls still prompt (and under strict unattended rules deny). Contract-vs-grant gap stands; C01's blanket "no MCP rule" wording was too wide and is narrowed here. |
| G-9 | no `subagent` row on the six standalone lanes | **confirmed** | same six files have no `subagent` action at all; the dev family explicitly denies. Their "launches nothing" is held by prose, exactly the failure mode `0-pipeline`'s "Notes on your own limits" warns about for its own stages. |
| G-10 | dev family plans access is depth-2 denied, depth-1 open | **confirmed by design** | `edit .agents/plans/*/* deny` after `edit '*' allow` (all seven dev-family sources). Because the shipped matcher's `*` crosses `/`, the row means "any depth ≥ 2 under `.agents/plans/`", so ticket folders are closed and plans-root files are writable. This chunk's staging path is that grant working as designed (`DECISIONS` Conventions line 1); it is also why C02, not C01, lands the canonical copy. |
| G-11 | matrix overstates the deploy block | **confirmed** | `permissions.md` dev-deploy cell says the block "mirrors `agent-dev-local` verbatim plus the cleanup grant"; live: the deploy pair has 21 edit rows against the dev pair's 22 (no `.rulesync/subagents/**`) and adds `opencode_worktree_remove`. `tests/agent-dev-deploy/surface.sh` t2 tolerates it as one of two documented deltas, so the shape is intentional and the prose is what drifts. |
| G-12 | three different force/main deny shapes | **confirmed** | class B (coord `-pr`) 7 rows with `-P` and `git *` twins but no `--force` literal; class C (dev `-pr` family) 6 rows using `--force`/`-f` prefix spellings only, so a `-C <path>` prefixed force push resolves ask, never allow; class D (`code-pr`) 11 rows carrying both twin families and no `-P` at all. Verified row by row in §3. Unifying them changes pinned verdicts. |
| G-13 | string-prefix rows cannot pin flags or pipes | **confirmed (documented, not fixed)** | `permissions.md` closing note: the matcher resolves a whole command string against a resource glob, so `git status \| <verb>` reads as allowed and `git *` on the coord twins makes that a real smuggle route; the same note concedes `curl -k <pinned>`, a second URL, and `<pinned> \| sh` all match the allow. The rule lives in prose and review, not in row shape. |
| G-14 | `agent-explore` `websearch` deny | **confirmed intentional** | `agent-explore.md` allows `webfetch`, denies `websearch`; the matrix explore cell records it as a decision ("scouting, not research"). Not a hang, but worth listing so a consolidation pass does not "align" the four scouts and silently open web access. |
| G-15 | the `list` asymmetry | **partly refuted (scout claim corrected)** | `EXPLORE.md` §1c says `agent-explore` has `list '*' allow` and `agent-plan`/`agent-review`/`agent-research` do not. Live: `list` allow exists on `agent-explore`, `agent-research`, `agent-test` and the six standalone lanes (9 sources in all); it is missing from `agent-plan`, `agent-review`, the dev family, the deploy pair and the coord family. The asymmetry is real but it splits plan+review from explore+research+test, not explore from the other three. |
| G-16 | `shell '*' ask` is not behaving as deny in these lanes | **confirmed by observation** | this `agent-dev-pr` lane ran `bash tests/…`, `wc`, `grep`, `awk`, `sed`, `diff`, `python3` and `opencode --version`, none of which its rows name (its shell block is `shell '*' ask` plus the git/curl/`ls`/helm allows), and all succeeded. `cf-194 EXPLORE §5` observed the same and `permissions.md` (cf-106 OQ-11 entry) names OpenChamber's `permissionAutoAccept` as the sanctioned interim. Consequence for the audit: the "permission hang" class the owner reports depends on harness state, not only on rows, so any verdict of the form "X cannot run" must be re-measured with auto-accept off. |
| G-17 | `agent-fuser` has no `list` row | **confirmed minor** | its flow enumerates worktrees and sessions; it uses `git worktree list` (allowed) and the session API, so the missing `list` tool row costs it directory listing only. |
| G-18 | deploy pair is DEFINITION-ONLY | **confirmed** | `permissions.md` dev-deploy cell: "nothing launches them either yet"; the only future launch surface is the coord step-8b hook behind a checked `Deployment` stage. Two of the 27 V2 sources therefore describe a lane that no runtime path starts. |
| G-19 | NEW: `6-review` orders helm but grants none | **confirmed** | its body says "run `helm lint` / `helm template` yourself when reviewing chart changes"; its `bash` map allows five git reads plus `pytest*`/`go test*`/`cargo test*` and has no helm entry, and `bash '*': ask` sits first, so the order is unexecutable in an unattended V1 run. |
| G-20 | whether host v2.4.5 honours a V1 `permission:` map | **unverifiable from the repo** | `rulesync` copies the maps verbatim (verified: mirror `permission:` blocks are byte-equal modulo indent), and `.opencode/agents/3-plan.md:11` still shows `permission:` with `bash:` rows. Nothing in the repo or in the docs available here states whether the current OpenCode schema reads that key or ignores it. Both readings change the audit: honoured means nine agents with inert path grants; ignored means nine agents running on the project `* * ask` baseline plus prose. Needs a runtime probe (launch `4-tdd`, try to edit a test file), which is outside this chunk's read-only scope. |
| G-21 | V1 `features/` grants match nothing | **confirmed** | all nine V1 edit scopes name `features/…`; `ls features/` fails and `git ls-files 'features/*'` is empty. Combined with G-20 this is the biggest unknown in the population. |
| G-22 | V1 nine are live doctrine, not archive | **confirmed** | `AGENTS.md` lists `0-pipeline` + stages as a gated 7-stage pipeline, and `0-pipeline` is `mode: primary`, i.e. launchable as a top-level session today. The nine are therefore not a retired set to delete: any Phase-2 direction must migrate or retire them deliberately. |
| G-24 | `2-dependency-map` opens `git *` with no floor | **confirmed** | its `bash` map is `'*': ask` then `git *: allow` closed only by `git push*` and `git commit*` denies: `git checkout`, `git switch`, `git reset`, `git worktree`, `git stash` and `git clean` all sit inside the allow, and under this host's auto-accept (`G-16`) that V1 stage has the coord family's git breadth without any part of the coord family's 51-row deny floor. Compare `permissions.md`'s standing rule that any verb able to move a ref must join the floor in the same commit. |
| G-25 | `model: openrouter/…` pins | **confirmed dead** | `3-plan.md:12`, `6-review.md:13`; `grep -c openrouter` = 0 in `.opencode/opencode.jsonc` and 0 in the machine-global config, and `openrouter` is not in `disabled_providers` either. The provider exists nowhere on this machine. |
| G-26 | V1 test-path globs are wider than the pipeline's | **confirmed** | `4-tdd` opens `**/tests/**`, `**/*.test.*`, `**/e2e/**`, `**/testdata/**` repo-wide (and `5-write-code` denies them under a broad allow), so a V1 TDD stage can write any tracked suite in `tests/` including the pipeline's own contract lanes, which `agent-test` holds as its exclusive grant. |
| G-28 | NEW: `/opencode` MUST-load is not vendored | **confirmed (supply site unverifiable; carrier count corrected 9→8 in C02)** | **8** sources (`agent-coord`, `agent-coord-local`, `agent-coord-pr`, the three `agent-board-coord*`, `agent-card-reconcile`, `agent-fuser` — the C01 line said "9 sources" but listed exactly these 8; `grep -l '^/opencode' .rulesync/subagents/*.md` answers these 8) list `/opencode` in their MUST-load block. No `opencode` skill directory exists under `.rulesync/skills/` (25 dirs), `.agents/skills/` (71 dirs), `skills/` (7 dirs), `~/.config/opencode/skills` (empty), `~/.claude/skills` (2 unrelated ids) or the global node_modules tree. The id does appear in this session's catalog, so it is supplied by the installed runtime rather than version control: on a fresh machine those MUST-load lines name a skill nothing provides. |
| G-29 | `tool_output.max_bytes` 100000 vs the boards skill | **confirmed** | measured: `.rulesync/skills/boards/SKILL.md` = 146,430 B / 672 lines, `.opencode/skills/boards/SKILL.md` = 146,481 B; the project `tool_output` block sets `max_bytes: 100000` at `:1677-1679`. The load truncates (FRICTION 2026-12-11 coord entry: truncated at line 369 of 677 during this run's own MUST-load). Extra drift found here: the comment above the cap still justifies it with "the boards skill's ~75 KB body" and OpenCode's 51200 default, so the rationale text is 2× stale. Owner ruled Q4 = raise the cap (C07). |
| G-30 | `skills[0]` absolute out-of-repo path | **confirmed** | `.opencode/opencode.jsonc:1667-1671` first element is `/home/coder/CuratedForest.com/content/tech/home-assistant` (that directory exists on this host and holds HA note files: `_index.md`, `alerting.md`, `label-based-features/`, …). It sits in a version-controlled file, so every other machine silently loses the path, and `AGENTS.md`'s `skills` description does not mention it. |
| G-31 | `gpu-ai-mcp` configured with zero grants | **confirmed** | it is the 9th project server (`:141-153`, `oauth: false`, currently an expected-failed state by owner ruling); `grep -r gpu-ai-mcp .rulesync/` returns 0 hits, and it appears in no `AGENTS.md` MCP row, so no agent can ever call it. Unreachable-by-design is documented in the config comment; the inventory records it because "9 servers, 8 grantable" is otherwise invisible. |
| G-32 | stale version literals (`v2.1.4`) | **confirmed** | host answers `opencode v2.4.5`. Six live surfaces still assert v2.1.4 behaviour: `.rulesync/rules/overview.md:466` (→ `AGENTS.md:472`), `boards/SKILL.md:266` and `:351`, `pipeline-kickoff/SKILL.md:40`, `pipeline-role-coord/SKILL.md:74`, and the "INERT on v2.1.4" YAML comments in the three **board-coord** sources at `:418`/`:418`/`:447`. Correction to `EXPLORE.md` §9: the comment is NOT on `agent-coord.md`/`agent-coord-local.md`; only the board trio carries it, and rulesync strips comments so no mirror shows it. Also NEW: `permissions.md:6` pins its matcher proof to "the v2.2.6 binary", a third host version. |
| G-33 | 23 dead `playwright_browser_` rows in the machine-global array | **confirmed, owner-only** | see §5; count re-derived (23 of 71 rows). |
| G-34 | 9 disabled `admin-*` servers machine-side | **confirmed NEW, owner-only** | see §5; not in `EXPLORE.md`. |
| G-35 | MCP fleet/table drift | **confirmed NEW** | see §5 bullets; plus the machine `skills` array has 4 entries (`./skill/` extra) where the project has 3. |
| G-36 | scout model count | **refuted (and corrected)** | `EXPLORE.md` §3 says "163 model rows". Live: the `providers.gpu-ai.models` block spans `:181-1393` and holds **120** catalog keys, each carrying its own `modelID`; `grep -c '"modelID"'` over the file = 123 = those 120 plus the 3 commented-out vllm rows in the tail. 10 `route:*` alias rows inside the block are provisioned-but-not-launchable (their own comment says discovery fails until the endpoint reaches ai-router). Not a permission fact, but it is the population number a model-routing question cites, and the scout figure is 43 rows high. |
| G-37 | in-test drift: the locktools comment says four | **confirmed** | `tests/agent-perms/surface.sh:761-762` reads "Exactly the four `pipeline_*` allow rows" while `:771-772` builds `LOCK` as the three-verb tuple `(pipeline_claim, pipeline_release, pipeline_status)`; `:780-782` fails any additional `pipeline_*` row with "grew unsanctioned pipeline_* rows". C04's ruled rows therefore move the tuple, the comment and the order/position guards in one change. |
| G-38 | cited `contract.py` is not a tracked file | **confirmed (citation drift)** | `tests/card-reconcile/` ships only `surface.sh`; the contract is a heredoc written at `surface.sh:103` (`cat >"$TMP/contract.py"`) and invoked at `:376`, `:377`, `:437`. C04's re-pin duty is inside `surface.sh`, so a fix that edits a file named `contract.py` would edit nothing. The heredoc pins the deny-all first row, the env denies, skill/question/execute allows, exactly one `dev-boards*` and the four session-API rows; it says nothing about `pipeline_*` rows, which is exactly why C04's scan-range question is open. |
| G-39 | `permissions.md` internal contradiction and role-skill count | **confirmed** | `permissions.md:5` still teaches that MCP ids respell unsupported characters (`-` → `_`), contradicting `:61`, which states the corrected law: ids are `<server name>_<tool>` "HYPHENS INCLUDED" and a `dev_boards*` respelling "matches nothing and dies silently behind a deny-all". Every real row in the repo uses hyphen spellings (verified: §2a's fleet rows, `dev-boards*`, and A14's guard that rejects separator-substituted ids), so line 5 is the survivor of the D21 misbelief and the line to fix. Also NEW: `permissions.md:44` says coord denies `pipeline-role-{plan,research,test,dev,review}` (five); the rows ship six denies including `pipeline-role-deploy`. |
| G-40 | `read *.env` is `ask`, not deny, for 19 sparse lanes | **confirmed NEW** | the project array has `read *.env ask`, `read *.env.* ask`, `read *.env.example allow`; only the 8 deny-all sources add local `deny` rows. So a sparse lane (dev, review, test, planner, …) reading a `.env` file is a prompt, and under strict unattended rules a denial, while the same read under auto-accept succeeds. Worth one line in any consolidation: pick one shape. |
| G-41 | `agent-board` read surface is four subtrees, no `read *` | **confirmed** | its read rows are `.agents/plans/**`, `.opencode/skills/**`, `.agents/skills/**`, `skills/**` plus the two env denies, under a `* * deny` baseline, so `AGENTS.md`, `.rulesync/**` and `.opencode/agents/**` are unreadable to it even though `AGENTS.md` assigns it the `/wekan-board-context` collector role and the collector's job is repo context. `agent-card-reconcile` by contrast holds one `read *` allow, so the two same-shape lanes differ exactly here. |
| G-42 | no cluster-facing MCP row on any coord variant | **confirmed, deliberate** | the coord family's only MCP rows are the six `global-*`/`readonly-global-*` names; there is no `readonly-*` tier row on any of the six, while `AGENTS.md`'s server table marks `readonly-<cluster>-kubernetes` "Nearly always". `permissions.md`'s coord cells state the intent plainly ("coord orchestrates, it never touches the cluster"), so the rows are right and the table's "nearly always" is the sentence that overreaches for this family. |
| G-43 | NEW (C02): `permissions.md:104`'s git-posture row arithmetic is one stale on the `-pr` side | **confirmed** | the cell pins "70 rows `-local`/alias …, 75 `-pr`". Live counts of `git`-prefixed shell rows: `agent-coord` = 70 (51-row floor + 2-row push tail + the `git *` allow + 16 exception re-allows) but `agent-coord-pr` = 76 — cf-178's PR-transport row `git credential fill*` begins with `git ` and joins the count the prose predates (the `curl` row does not). Per-class verdicts are unaffected (`family.py policy` models verdicts, not totals — A12/A17 stay green, re-run in §12), so this is the same prose-drift class as G-11/G-32; it belongs to whichever later chunk touches the matrix prose. |

## 8. Routing notes the gate needs before C03/C04/C05

- R-1 (C04): the ruled reconciler rows land in `.rulesync/subagents/agent-card-reconcile.md`
  only, and must move `tests/agent-perms/surface.sh`'s `locktools` tuple + its `:761-762`
  comment + `tests/card-reconcile/surface.sh`'s heredoc contract in the same change. Test paths
  are not dev-writable: the repair routes through the test session (plan "Run protocol").
- R-2 (C03; corrected at C03 against live rows 2026-12-12): a coord "## Callable subagents"
  section must be derived from each file's own 8 subagent allow rows; the `-pr` pair's roster
  differs from the `-local` pair's on exactly three names — `agent-dev-local`→`agent-dev-pr`,
  `code`→`code-pr`, and the deploy slot `agent-dev-deploy`→`agent-dev-deploy-pr` — and all four
  coord variants carry a deploy slot (each `-local` file lists `agent-dev-deploy`, each `-pr`
  file `agent-dev-deploy-pr`), not board-coord only. Post-Q-A the coord family is these four
  variants (the plain-alias twins are retired); A12 and the lane's t22 pin the `-local`/`-pr`
  pairs, which move together.
- R-3 (C05): any merge of near-identical sources touches `subagent` resources, which match
  whole-value: a retired id breaks commands, saved approvals and the hourly gate's four-name
  liveness filter, so a merge is a rename with a migration leg, never a delete.
- R-4: every one of the 36 keeps an explicit `question` allow today (verified per file, V2 rows
  and V1 maps alike), so any consolidation has room to move rows without touching that pin.

## 9. Corrections to EXPLORE.md (verify-before-trust results)

The scout snapshot was treated as leads, not facts. Five of its claims did not survive
re-derivation (items 1-4 from the C01 pass, item 6 added by the C02 pass); everything else
used here held.

1. Model count: §3's "163 model rows" is refuted; the live count is 120 catalog keys (G-36).
2. `list` asymmetry: §1c's scoping is refuted; `agent-research` does carry the row (G-15).
3. "INERT on v2.1.4" comment: §9 names `agent-coord.md:418` and `agent-coord-local.md:418`; the
   comment is on the three board-coord sources only (G-32).
4. Model-pin families: §4a lists three (sonnet-4-6, opus-4-20250514, opus-4-1); there are four,
   the missing one being `anthropic/claude-sonnet-4-20250514` ×4, and one entry carries no pin.
5. Row counts, mode split, the 27/9 split, the 8 deny-all files, the 18/10/8/44 roster, the
   16 `worktree_create` sources, the 8 `worktree_remove` sources, the 7 `opencode` anchors, the
   alias byte-parity pairs, the 51-row coord deny floor, the three push classes, the boards byte
   sizes and the 23 dead playwright rows all held exactly.
6. Project `permissions` array: §3's "51 rows" did NOT hold — the live count is **50** (array
   block `:1396-1653`). The C01 pass carried the scout number and logged it in item 5 as held
   exact, which was itself the drift this ticket exists to catch; corrected by the C02 pass in
   G-8 and §12 V-10. The scout's "51-row coord deny floor" in the same item DOES hold (two
   independent derivations, §12 V-8); only the project-array number moved.

## 10. Open-question seeds for the owner gate

Neutral gate material only. No direction is pre-baked (owner ruling Q1, 2026-12-11); C05
executes what the gate rules.

- **Q-A: keep the alias twins?** `agent-coord`/`agent-coord-local`,
  `agent-board-coord`/`agent-board-coord-local` and `dev`/`dev-local` are byte-identical save
  `name:`/`description:` (verified). One file each would remove 3 sources and the twin-law
  hazard A12/t13 police. Risk: the plain names are load-bearing addresses — the four plain
  commands, the hourly gate's name enumeration and any saved approval all target the alias, and
  `subagent` matching is whole-value, so deletion needs a rename-plus-migration leg, not a
  delete. Medium risk, mechanical but wide.
- **Q-B: merge the 4-set (plan / research / explore / review)?** Four 23-row near-clones that
  differ in `websearch`, `webfetch`, `list`, `git show`, helm and prose. A single template with
  four parameter blocks would remove ~90 duplicate rows. Risk: coord rosters name all four ids
  (`agent-explore` joined at cf-96 C02, `code` at cf-106 C04), the suite pins roster slots by
  name, and `agent-explore` has no role skill, so a merge must preserve four launchable ids.
  Medium risk; the win is prose, not surface.
- **Q-C: migrate the V1 nine to V2?** Would give them real path grants (they currently grant a
  `features/` tree that does not exist, G-21) and end the two-schema parser branch. Risk:
  `tests/agent-perms` A16 and A24 *depend* on the "nine stage agents verified permissionless"
  reading, `rulesync` does no V1→V2 translation (hand migration), and the `bash:`/`task:` →
  `shell`/`subagent` rename changes verdicts on 9 live agent profiles (one of them primary-mode). Higher risk, and it
  depends on the G-20 answer first: if v2.4.5 ignores V1 maps, the nine are already unconstrained
  and migration is a tightening, which is a different conversation.
- **Q-D: what to do with the 16 `opencode_worktree_create` rows?** Options: delete the rows (the
  tool is absent, the fallback script is already documented), keep and annotate them as
  forward-proof, or file upstream. Risk: `tests/agent-perms` A12's naming arm pins "exactly the
  five per-tool allows" on the coord family and rejects extra `opencode_*` rows, and the deploy
  pair's t2 equality compares the sets, so a deletion moves six coord sources, both deploy
  sources, the matrix cell and two suites in one commit.
- **Q-E: fix the `agent-test` inversion and give it a plans row?** Two independent questions
  (G-5, G-6). The inversion fix is a capability increase (ask→allow on `.rulesync/{rules,skills}`),
  so it is a ruling, not a tidy-up. The plans row is only wanted if the pipeline wants a
  test-writer record in the ticket folder; its contract currently forbids that write, so the
  honest default is "no row, and close cf-106 FRICTION:59 as superseded".
- **Q-F: split or shrink the boards skill?** Ruled at the plan round (Q4: raise the cap, no
  split) and recorded here only so the gate can revisit it with the live number: the file is
  146,430 B against a 100,000 B cap, the next-largest skill is ~31 KB, and C04 still owes it a
  minimal-lines edit. Reopening it would change C07's cap arithmetic (the lane pins a 200,000
  working value with 10 KB headroom over the larger of source/mirror).
- **Q-G: what owns the standalone MCP gap (G-8)?** Either the six standalone lanes get the tier
  rows `AGENTS.md`'s privilege prose assumes, or `AGENTS.md` narrows its sentence to the pipeline
  roles. Cheap either way; leaving it means the doc and the runtime disagree about what `ask`
  and `planner` can see.
- **Q-H: does anything still need `ask`, `review` and `planner` as separate agents?** They are
  14, 18 and 17 rows of nearly the same read-only posture, all with no write surface and no MCP
  rows, and `review` cannot even file its findings. Combining is low-risk (no roster names
  them; `subagent` matching never sees them), but commands and user habits may address the
  names, which is the same migration cost as Q-A.

## 11. Verification log (C01 chunk pass)

| command | result |
|---|---|
| `ls .rulesync/subagents/*.md \| wc -l` | 36 |
| `rulesync generate --check` | `✓ All files are up to date.`, rc 0 |
| `bash tests/agent-perms/surface.sh` | `PASS: agent-perms contract checks (24 ok)` |
| `bash tests/standalone-agents/surface.sh` | `PASS: standalone-agents contract checks (12 ok)` |
| `bash tests/cf197-permissions-audit/surface.sh t1 t2 t3 t4 t5 t6 t7` | pre-deliverable: red at t1 by design. Re-run after the deliverable commit: `PASS: cf-197 permissions-audit checks (7 ok)`, and t7's own report names the inventory-window commit as touching only `.agents/plans/` with the Card trailer |
| `npx --yes aislop ci --changes` | rc 0, `score: 100`, `label: Healthy`, `errors: 0`, `warnings: 0` |
| `npx --yes aislop scan <dir with only this file>` | "No files in a language aislop analyzes": the gate scores code languages, so a markdown-only change carries no scorable file and no error-severity diagnostic |
| `opencode --version` | `opencode v2.4.5` |
| source↔mirror row parity, all 36 | 27/27 V2 triples identical; 9/9 V1 maps identical modulo indent; file-name sets equal |
| alias twin parity (3 pairs) | equal after `sed '4,5d'`, `cmp` silent |
| `grep -r gpu-ai-mcp .rulesync/` | 0 hits |
| `grep -c openrouter` in both configs | 0 and 0 |
| Code Mode `search("worktree")` / `search("pipeline …")` in this lane | 7 `tools.opencode.*` tools, no `worktree_create`; all 4 `pipeline_*` verbs visible to a no-baseline lane |
| `wc -c .rulesync/skills/boards/SKILL.md .opencode/skills/boards/SKILL.md` | 146430 / 146481 |
| `git diff --name-only <base>..origin/cf-194-reconcile` | cf-194 folder present on that branch only; S-series = S1-S8 |
| per-source counts of rows / modes / grants | §2a tables, derived by awk over the frontmatter triples |

## 12. Verification pass (C02, 2026-12-11 — re-verified against live sources)

The C02 (`code-pr`) lane re-derived every headline number, per-file row count, twin/variant delta
and gap-verdict anchor independently, from the live tree and from
`agents-sync/references/permissions.md` (the authoritative narrative per EXPLORE §5b) — never from
this document's own summary. Provenance for every row: **live re-check (C02, 2026-12-11)** in this
worktree at the C01-tip tree. Verdict words: CONFIRMED = the live derivation equalled the recorded
value; CORRECTED = the recorded value moved, old→new shown. Where doc and matrix disagreed, the
row names which one wins and why (live rows always outrank prose).

| # | claim re-checked | verdict | evidence |
|---|---|---|---|
| V-1 | **36** agent sources = 36 row keys = 36 generated mirrors, name sets equal | confirmed | `ls .rulesync/subagents/*.md \| wc -l` = 36; same for `.opencode/agents`; `diff` of the two name lists empty |
| V-2 | **27**/**9** V2-array / V1-map split | confirmed | `^  permissions:` = 27 sources, `^  permission:` = 9 |
| V-3 | mode split: **9** `primary` (8 V2 + `0-pipeline`) / 27 `all` | confirmed | `^  mode: primary` grep |
| V-4 | deny-all-then-narrow = **8** files, exact set = six coord variants + `agent-board` + `agent-card-reconcile` | confirmed | first-row parse of every source names exactly that set — the set t10 pins |
| V-5 | §1b/§2a rows-per-file, all 27 V2 files | confirmed | test-lane `rows()` accessor re-run per file: 120/120/127, 126/126/133, 16, 24, 48/55/48/55, 23 (×4 of the 4-set), 34, 33, 14, 88, 90, 18 (×2), 47/47/52, 17 — every value equal to the tables |
| V-6 | the three alias twin pairs byte-equal save lines 4-5 | confirmed | `sed '4,5d'` + `cmp` silent on `agent-coord`/`agent-coord-local`, `agent-board-coord`/`agent-board-coord-local`, `dev`/`dev-local`; lines 4-5 verified as the `name:`/`description:` rows |
| V-7 | the six `-pr` variant delta sets | confirmed | row-level diffs: coord pair +7 rows (PR-transport `curl`/`git credential fill*`; two push denies replaced by the 7-row tail; roster slots `agent-dev-local`→`agent-dev-pr`, `code`→`code-pr`, `agent-dev-deploy`→`agent-dev-deploy-pr`); board-coord pair carries the identical delta; dev pair +7 (transport pair, `git add`/`git commit` deny→allow, push allow + 5 denies); deploy pair +7 (same shape); `dev-local`→`dev-pr` +5 (push allow + 5 denies, deliberately NO transport rows); `code`→`code-pr` +2 rows + `git push*` ask→allow. Class-B tail: 7 rows, no `--force` literal, `-P` present; class-C tail: 5 denies, prefix spellings only; class-D tail: 11 push rows (allow + 10 denies incl. `git *` twins), no `-P` anywhere, unique single-space `git * push*main*` |
| V-8 | the **51**-row coord deny floor + matrix arithmetic | confirmed | `agent-coord`: 53 `git`-prefixed deny rows minus the 2 push-tail rows = 51; 17 git allow rows = the `git *` row + 16 exception re-allows — exactly `permissions.md:104`'s "51-row deny floor + 16 exception re-allows"; `-local` git-row total 70 matches the same cell; the `-pr` total is 76, one over the cell's 75 — the drift recorded as G-43 |
| V-9 | §2a `agent-coord` cells: 83 shell rows; 9 subagent rows (1 deny + 8 allows); 7 skill rows (`skill * allow` + 6 `pipeline-role-*` denies); 3 read rows (1 allow + 2 env denies); 3 edit allows; `opencode *` anchor + 5 `opencode_*` naming rows; 6 verbatim fleet rows | confirmed | action histogram + per-action parse |
| V-10 | project `permissions` array row count | **CORRECTED 51 → 50** | the block `:1396-1653` parses 50 `action` rows (review finding 1). The shape statements all hold (`{action:'*',resource:'*',effect:'ask'}` first at `:1398`, blanket allows, `shell '*' allow`, exceptions last); only the count was wrong, and §9 item 5's "held exact" entry for it was doubly wrong — §9 item 6 records that |
| V-11 | MCP rows inside the project array | **CORRECTED (G-8 narrowed)** | exactly two MCP-tool-name rows exist: `dev-playwright_browser_*` (`:1633-1637`) and `global-playwright_browser_*` (`:1638-1642`), both `*`/allow — review finding 2. No tier row of any shape. G-8 now accounts for the two allows instead of claiming the array carries "no MCP rule" |
| V-12 | the six standalone lanes carry zero MCP-tier rows AND zero `subagent` rows | confirmed | per-file parse of `ask`, `planner`, `review`, `code`, `code-pr`, `debug` (G-8 first half, G-9) |
| V-13 | `agent-test` inversion line numbers | confirmed | the two dead allows ride `:55-60` (`rules` :55-57, `skills` :58-60), the killing `.rulesync/** ask` row rides `:61-63`; `agent-dev-local`'s ask row rides `:37-39`, first among its block — G-5's citations are exact |
| V-14 | G-7 carrier set | count 13 confirmed; **parenthetical corrected (11 named → all 13)** | the files with `read '*' allow` + all three re-list rows: the 5-file dev family (`agent-dev-local`, `agent-dev-pr`, `dev`, `dev-local`, `dev-pr`), the deploy pair, `agent-fuser`, the remaining 4-set members (`agent-explore`, `agent-plan`, `agent-research`, `agent-review`), `agent-test`. 13 × 3 = 39 dead rows holds; the `agent-board` counter-example (four read subtrees, no `read *`) holds |
| V-15 | G-28 `/opencode` carriers | **corrected 9 → 8** | `grep -l '^/opencode'` answers exactly the 8 files the row lists (review finding 3); the directory sweep re-held: 25 `.rulesync/skills` dirs, 71 `.agents/skills`, 7 `skills/`, no vendored `opencode` id anywhere |
| V-16 | machine-global roster: **18** entries, **10** name collisions, **8** orphans, 36 + 8 = **44** distinct names | confirmed | block parse of the `agents:` map (18 keys); `comm` against the 36 repo basenames: 10 collisions exactly as §4 lists, 8 orphans exactly as §4 names them. Model pins: `claude-sonnet-4-6` ×7, `claude-sonnet-4-20250514` ×4, `claude-opus-4-20250514` ×4, `claude-opus-4-1` ×2 = 17 of 18 pinned, the pin-less one being `1-feature-generation`; orphan modes: `pipeline` primary, `feature-generation` all, six `subagent` — §4 stands including its four-family correction of EXPLORE §4a |
| V-17 | global `permissions` array: 71 rows, 65 allow / 6 ask, 23 bare `playwright_browser_*` rows | confirmed | block parse + grep (G-33, §5) |
| V-18 | machine fleet: 39 servers, 9 disabled `admin-*` (names), 30 enabled | confirmed | the 9 names match §5 one-for-one (G-34) |
| V-19 | boards skill bytes: 146,430 source / 146,481 mirror vs cap 100,000 at `:1677-1678` | confirmed | live `wc -c` in this lane (shell ask→allow, the G-16 posture; value also matches EXPLORE §5a (2026-12-11) byte-for-byte); the stale "~75 KB body" comment above the cap re-held — G-29 stands |
| V-20 | gpu-ai catalog: 120 live model keys + 3 commented `modelID` rows (123 raw), 10 `route:*` aliases | confirmed | grep over the providers block — G-36's correction of EXPLORE's 163 stands |
| V-21 | 16 `worktree_create` carriers; 8 `worktree_remove` carriers (6 coord + deploy pair); 7 `opencode` anchors (6 coord + `agent-fuser`) | confirmed | grep + row parse; host `opencode --version` = v2.4.5 re-measured, 7-tool `opencode` namespace per EXPLORE §9's live probe (G-1) |
| V-22 | `pipeline_*` rows exist ONLY on the board-coord trio (`pipeline_claim`/`pipeline_release`/`pipeline_status`, 3 each); no `pipeline_reconcile_state` row anywhere; doctrine sides hold | confirmed | `agent-card-reconcile.md:117` orders `pipeline_status` first, `:118` rides `pipeline_reconcile_state`; `boards/SKILL.md:266` "The FOUR `pipeline_*` tools"; `AGENTS.md:471` the same — G-3 (highest severity) and G-4 stand |
| V-23 | grant-shape counts: depth-2 plans deny on all 7 dev-family sources; `edit .rulesync/subagents/**` on exactly the dev pair; deploy pair 21 edit rows vs dev pair 22; `agent-test` 11 edit rows; `agent-card-reconcile` 24 rows incl. 7 `opencode api` session rows; `review` 7 read-only git allows; `ask` 4 shell allows; `debug` explicit `git push*` deny; `code` 65 git rows (18 allow / 46 deny / 1 ask = the push ask) | confirmed | row parses; every §2a/§2b cell re-held |
| V-24 | G-6 legs | confirmed | `pipeline-role-test/SKILL.md:27` carries "never … anything under `.agents/plans/`"; `grep -rn 'Test notes' .rulesync/ AGENTS.md` = 0; `agent-test.md` has zero plans rows — grant and contract agree, the cf-106 quote is stale |
| V-25 | V1 nine details: temperatures 0/0.2/0/0.1/0.1/0/0.1/0.3/0.1; model pins `3-plan.md:12` + `6-review.md:13` (dead, G-25: `openrouter` 0 hits in both configs); `0-pipeline` task map = `'*': deny` + 8 stage asks; `features/` absent (`ls` fails, `git ls-files` empty, G-21); `webfetch: allow` unique to `2-dependency-map:56`; its `git *: allow` closed only by push/commit denies (`:23-25`, G-24); `4-tdd` opens `**/tests/**` + `**/*.test.*` (G-26) | confirmed | live greps |
| V-26 | v2.1.4 stale-version cluster | confirmed | `overview.md:466` (→ `AGENTS.md:472`), `boards/SKILL.md:266` + `:351`, `pipeline-kickoff/SKILL.md:40`, `pipeline-role-coord/SKILL.md:74`, INERT comments at board-coord `:418`/`:418`/`:447` (none on the plain coord pair) — G-32 stands including its EXPLORE correction |
| V-27 | matrix cross-check of the gap ledger | confirmed, no verdict flipped | `permissions.md:5` (underscore misbelief) vs `:61` (HYPHENS INCLUDED) contradiction re-held (G-39); `:44` names five denied role skills vs six shipped rows incl. `pipeline-role-deploy` (G-39 second clause); `:39` dev-deploy cell says "mirrors `agent-dev-local` **verbatim** plus the cleanup grant" vs the live missing `.rulesync/subagents/**` row (G-11 — the matrix wording loses to the rows, as the gap says); `:35` explore cell words "scouting, not research" (G-14); `:100` anchor "granted nothing by the documented vocabulary" (G-2); `:104` substring-cost + standing rule (G-13, class A). Wherever prose and rows disagree the rows win — that IS the resolution rule every affected gap already states |
| V-28 | source↔mirror parity, whole population, re-derived in THIS lane | confirmed | 27/27 V2 triple sets identical (the lane's `rows()` accessor on both sides); 9/9 V1 `permission:` subtrees identical indentation-normalised |
| V-29 | §2b `agent-fuser` unique-content wording | **corrected (scoped)** | "one of only two sources with no Compaction & fresh-start section" is true among the 27 V2 files only; the nine V1 files also lack it (different grammar) — the row now says "two V2 sources" |
| V-30 | C01 commit `b0714ee2e` says "the five git postures" where §3 documents six (A-F) | **note only — history untouched** | review finding 5. `git log -1 --format=%B b0714ee2e` reads "five"; §3's six-class table is the authority and re-held (six classes verified carrier-by-carrier). Published history is NOT rewritten (repo law: no history rewrite, ever) — this line is the correction record the review asked for |

Battery re-run in the C02 lane (all real, none deferred): `rulesync generate --check` →
`✓ All files are up to date.`; `bash tests/agent-perms/surface.sh` → `PASS: agent-perms contract
checks (24 ok)`; `bash tests/standalone-agents/surface.sh` → `PASS: standalone-agents contract
checks (12 ok)`; the cf197 lane ran subset t1-t7 before this landing (all ok) and t1-t10 after it
(all ok). G-16 re-confirmed by posture: this `code-pr` lane's ask-resolved battery legs executed
exactly as the C01 pass observed.

**Headline-number recap with verdicts:** 36 sources confirmed; 27/9 split confirmed; mode 9/27
confirmed; deny-all primaries 8 confirmed; roster 18/10/8/44 confirmed; alias pairs byte-equal
save 4-5 confirmed; 51-row coord floor confirmed; boards bytes + cap confirmed; catalog 120
confirmed. The single moved number across the whole re-derivation is the project `permissions`
array: 51 → 50 (V-10). New gap added by this pass: G-43 (matrix row arithmetic) — per
chunks/C02.md the ledger is allowed to grow here.

## 13. Post-ruling restatement (2026-12-11/12, gate rulings Q-A/C/D/E/F/G + waves C04-C08)

§2a/§2b/§4 are the frozen `7bf2558` base snapshot (the approved pre-change tree). This section
carries the live delta the owner gate applied, so the document tells current truth without
rewriting that snapshot. Every figure below is **derived live at C08, wave 4** in the ticket
worktree; authority is DECISIONS.md "Owner gate rulings — 2026-12-11" plus the COORD ruling of
2026-12-12.

### 13.1 Population and schema split

| quantity | post-ruling | derivation |
|---|---|---|
| agent sources | 36 → 33 → 24 | Q-A deletes 3 plain-alias sources+mirrors (`agent-coord`, `agent-board-coord`, `dev`); Q-C deletes the 9 V1-map files |
| V2 / V1 split | 27/9 → 24/0 | the 3 aliases are V2 (−3); Q-C removes all 9 V1, closing the §1 parser-law branch |
| sparse-allow V2 | 19 → 18 | 24 V2 minus the 6 deny-all primaries |
| deny-all-primary | 8 → 6 | set = `agent-board`, `agent-board-coord-local`, `agent-board-coord-pr`, `agent-card-reconcile`, `agent-coord-local`, `agent-coord-pr` |
| `mode: primary` | 9 → 6 | loses `agent-coord`/`agent-board-coord` (Q-A) and `0-pipeline` (Q-C); now equals the deny-all set |

### 13.2 Grant-row deltas

| delta | change | provenance / state |
|---|---|---|
| `pipeline_status` + `pipeline_reconcile_state` on `agent-card-reconcile` | +2 | Q2 ruling 2026-12-11; live at C08 |
| `opencode_worktree_create` rows repo-wide | −13 (zero left) | Q-D 2026-12-11; live total now 0 |
| coord-family `opencode_*` naming allows | 5 → 4 | Q-D; the create row leaves each coord source |
| dev-family workspace-isolation rows | 3 → 2 | Q-D; create row leaves, `worktree_list`/`worktree_remove` stay |
| `agent-test` `.rulesync/**` reorder + `edit .agents/plans/** allow` | +1 | Q-E 2026-12-11; lands C09 |
| MCP tier rows on the 6 standalone lanes (`ask`,`planner`,`review`,`code`,`code-pr`,`debug`) | ×6 | Q-G 2026-12-11; lands C09 |

### 13.3 Runtime roster post-wave (COORD ruling 2026-12-12)

24 repo sources + the 18-entry machine-global `agents:` map = 42 raw, 1 name collision
(`review`) → **41 distinct**. The 9 stage names Q-C deleted are no longer repo files, so their
global entries join the 8 machine-only names as **17 orphans**; the map is owner-only and
unchanged. COORD ruling 2026-12-12: **41 stands** — the plan's earlier "32" was pre-derivation
prose. §4's 18/10/8/44 are the frozen base numbers (pre-Q-C); this line is their post-wave
restatement.

### 13.4 Rows the waves retired (cross-reference)

Each name below keeps its §2a/§2b/§4 row for base parity and is retired here.

| former row | retirement |
|---|---|
| `agent-coord` | RETIRED 2026-12-11, gate ruling Q-A |
| `agent-board-coord` | RETIRED 2026-12-11, gate ruling Q-A |
| `dev` | RETIRED 2026-12-11, gate ruling Q-A |
| `0-pipeline` | RETIRED 2026-12-11, gate ruling Q-C |
| `1-feature-generation` | RETIRED 2026-12-11, gate ruling Q-C |
| `2-dependency-map` | RETIRED 2026-12-11, gate ruling Q-C |
| `3-plan` | RETIRED 2026-12-11, gate ruling Q-C |
| `4-tdd` | RETIRED 2026-12-11, gate ruling Q-C |
| `5-write-code` | RETIRED 2026-12-11, gate ruling Q-C |
| `6-review` | RETIRED 2026-12-11, gate ruling Q-C |
| `7a-docs-user` | RETIRED 2026-12-11, gate ruling Q-C |
| `7b-docs-dev` | RETIRED 2026-12-11, gate ruling Q-C |
| `opencode_worktree_create` rows (G-1, 16 sources) | RETIRED 2026-12-11, gate ruling Q-D (13 survive Q-A, repo-wide zero) |
| §4 collision rows for the 9 stage names | now orphans (owner-only map unchanged), Q-C |

## 14. Dated re-pin (2026-12-19, AD-379 C04 — agent-dep-coord lands; rides AD-296 C15's dated-exception mechanism)

The live V2 split is 20 (agent sources carrying the `opencode.permissions:` array; agent-dep-coord joins the population as a coord-family V2 source). The frozen snapshots in §12/§13 above keep their historical numbers per the DECISIONS dated-exception law; the LIVE anchor `V2_SPLIT` in `tests/cf197-permissions-audit/surface.sh` moves 19 → 20 in the same change.
