# Permission model

Generated agents carry `permissions:` blocks in their frontmatter (authored in `.rulesync/subagents/`, emitted by `rulesync generate`). Rules are evaluated **in order, last match wins**, so broad rules come early and specific overrides after them. Rule shape: `{ action: "<tool>", resource: "<glob>", effect: allow|deny|ask }`.

- Actions are tool names. An MCP tool's action is `"<server>_<tool>"` with the config server name **verbatim — hyphens included, never respelled** (the corrected law is spelled out under "MCP allow-lists" below) — so the pattern `readonly*` matches server `readonly-gpu-kubernetes`'s tools, and an underscore respelling (`readonly_gpu_kubernetes_*`) matches nothing and dies silently behind a deny-all.
- Resources are path globs for file tools (`edit`, `read`) and command globs for `shell` (e.g. `git status *`). The shipped matcher is flat and whole-value (verified 2026-11-11 against the v2.2.6 binary): `*` matches any character INCLUDING `/`, so `**` is just two `*` wildcards — identical to `*` — and `?` is one char; there is no segment-scoped wildcard. The repo's `policy.py`/fnmatch simulators reproduce it exactly, so verdict tests ride them; depth tests ride literal `/` counts, e.g. `.agents/plans/*/*` is "at least one `/` after `.agents/plans/`" = depth >= 2.
- `subagent` resources are target agent ids, matched **whole-value** — a rule without `*` matches exactly one id. Verified live on OpenCode v2.0.24 (2026-10-14) back when this repo still shipped `-bmad` overlay variants: a coordinator was denied the other variant's agents and allowed only its own four, and the `subagent` tool's "Available subagents" list shown to each coord contained exactly its 4 permitted same-variant agents. The naming scheme stays relevant for any overlay added later: variant names are prefix-free (overlays lead), so `agent-dev` is not a prefix of `agent-dev-bmad` — safe even if a build, saved approval, or hand-added wildcard rule ever behaves prefix-like.
- `ask` pauses for the user; unattended subagents treat it as effectively blocked, so allow-lists decide what runs hands-free.
- `execute` is the Code Mode action (resource `*`). Current builds route MCP tools and the `tools.opencode.*` namespace through Code Mode; the base `* * deny` silently removes it, hiding those tools no matter which MCP actions the agent allows ("nested tools enforce their rules" — V2 permissions doc). An agent that must reach an MCP server therefore needs `execute: * allow` IN ADDITION to its `<server>_<tool>` rule; execute grants nothing by itself — every call inside Code Mode re-checks the agent's allow-list.

## Hand-managed global policy arrays

The machine (`~/.config/opencode/opencode.json`) and project (`.opencode/opencode.jsonc`) `permissions` arrays live outside rulesync and apply to every agent BEFORE its own rules append. Last-match-wins makes their ORDER load-bearing; the shape is broad → blanket → exceptions:

1. **Universal default FIRST** — `{ action: "*", resource: "*", effect: "ask" }` (overrides the built-in base's `* * allow`). Placed at the END instead, it silently converts every allow above it into an ask. The failure is role-shaped: generated agents restate their own rules last and look healthy, while built-ins (`plan`, `build`, `general`) and hand-authored stage profiles without a matching rule prompt on everything they do — the classic symptom is "every new agent asks for skills" while the pipeline runs silently.
2. **Blanket allows next** — `read *`, `shell *`, `skill *`, `webfetch`, `websearch`, `codesearch`, per-`playwright_*`, `external_directory`…
3. **Exceptions LAST** — `read *.env` / `*.env.*` ask, then `read *.env.example` allow (if `read * allow` follows them, `.env` protection is a no-op); the `shell "*>*"` redirect guard AFTER `shell * allow` (before it, dead code).

After editing either array, re-derive the last match by hand for at least: a `skill <new-id>` load (allow), reading `.env` (ask), reading `.env.example` (allow), plain `git status` (allow), `echo x > f` (ask), and one unlisted action (ask).

## Role matrix (who may write what)

| role | edit | subagent | shell | MCP |
|---|---|---|---|---|
| coord-local | ONLY `.agents/plans/**/STATE.json`, `…/DECISIONS.md`, `…/FRICTION.md` (starts from `* * deny`, then ONE `read *` allow directly after it with the `*.env`/`*.env.*` denies riding AFTER that — the D12/OQ8 context-read widening of cf-126 C02, replacing the six enumerated context read rows; the deny baseline governs writes, reads are open bar env) — the canonical commit-only coord block; the `-pr` twin copies it plus the sanctioned delta; the plain `agent-coord` alias source was retired 2026-12-11 (owner gate ruling Q-A) | plan/explore/research/test/agent-dev/dev/review + standalone `dev` (AD-296 Q3: the sanctioned second implementer — the C02 collapse's standalone, push at ask — launched only for a chunk needing edits plus branch work in one session; agent-dev stays the default implementer, and the coordinator stays the chunk committer on the commit-or-not instruction the launch message carries) | the cf-52 SHELL4 quartet grown by cf-126 C02's D11/OQ6 session-creation rows: `opencode api get /api/session*` + `opencode api patch /api/session/*` (the kickoff in-work mark) + `opencode api post /api/session*` + `opencode api post /api/session/*` (the creation rows — landed with cf-126 D11/OQ6 for the shared-session spawner; since cf-140 Q-B the scheduled card-spawn day job rides them on the reconciler side, and in-session re-grounding (C07) means the coord family itself spawns no successors; the family stays one block directly after the `opencode` anchor, ahead of the git block) + `bash scripts/kickoff-mint-branch.sh *` (the kickoff branch mint) + `bash scripts/session-origin.sh*` (the claim-time origin resolution — no-space glob: the call is zero-arg, a trailing-space matcher would never hit it) + `date *` (the in-work mark's epoch: the kickoff recipe embeds `$(date +%s%3N)` in the patch payload, and the shell matcher checks the substitution's `date` subcommand against the agent's own list — the global array's `date *` allow sits before the family's deny baseline and loses under last-match-wins) + `bash scripts/board-preload-probe.sh *` (the C03 agent-owned live-fire, OQ-N1: spaced literal, so the call is always argument-bearing — the script refuses zero-arg invocations with `PROBE: usage fail`, the grant-shape ruling of DECISIONS 2026-10-29) + the cf-88 surface-check block (`ls`, `ls *`, `pwd`, `pwd *` — bare+spaced pairs; verifying the run's own kickoff surfaces is coordination, not investigation — a denied probe once masqueraded as a broken env and a healthy iteration was abandoned, ruled 2026-10-30, card #88; the `ls *` row keeps the 2026-10-29 user ruling and the A16 pin — one row serves both pins — and the whole block rides the scoped-read family after the probe row because the push tail is the absolute-last rows) — plus the broad git write posture (owner ruling 2026-10-29, card #72 — coord is the sole committer, so `git add`/`git commit` stay allow-not-ask for unattended runs): one `git *` allow (all reads, commits, worktree management) closed by a pinned deny floor — every push form, the force family (`git * --force*`/`git * -f *`/`git * -P *`), the make-main-HEAD legs (`checkout`/`switch` on `main*`, `worktree add … main*`), ref plumbing (`update-ref`/`symbolic-ref`), main-targeting branch verbs (`-f/-d/-D/-m/-M/-c/-C`), `pull`, any `merge *` except main-INTO-branch, and the `config alias*` smuggling cap; the exception re-allows (`merge main*`, `merge origin/main*` — the current-base catch-up spelling, AD-308 C02 owner instruction 2026-12-18 —, `merge --abort/--continue`, `-b/-B/-c/-C` creates whose target ref is not main) ride directly after the floor and the push tail (`git push*` + `git *push*` denies) is the load-bearing LAST rows. Frictions: `checkout/switch main*` reserves `main*`-prefixed names; `git *push*` denies any command TEXT containing `push` (commit messages reword or `-F`); `pull` dies outright (rebase-onto-main is the sanctioned pickup). Residual accepted (D27): `-C` write verbs act on the TARGET worktree's current branch — never main-publishable, the completeness chain holds main ADVANCE closed | `execute` allow (the Code Mode transport — without it the `tools.opencode.*` namespace is silently invisible) + the four kickoff/cleanup naming allows `opencode_worktree_list`/`opencode_worktree_remove`/`opencode_session_move`/`opencode_session_rename` (the remove row joins at cf-90 C03 for the work-complete cleanup, scoped by the role contract to the run's own ticket worktree; `opencode_worktree_create` retired 2026-12-11 by owner gate ruling Q-D — the host exposes no worktree-creation tool and the kickoff mints with the git leg); the six global- fleet rows `global-searxng*`/`global-playwright*`/`global-renovate*`/`readonly-global-grafana*`/`readonly-global-homeassistant*`/`readonly-global-wekan*` sit near the top of the block (D13 + Ruling OQ9, cf-126 C02 — verbatim server-name globs, the hyphen law; the whole coord family carries them), grown by AD-251 C03 to SEVEN explicit rows and by the owner directive of 2026-12-12 to EIGHT: `readonly-forgejo*` rides directly after the fleet six and before the `opencode` anchor, its write sibling `global-forgejo*` directly after it — the prod-forge PR/CI/workflow reads the `-pr` end-of-run shape runs on (family grants ride together, the load-bearing push tail stays last; no dev-forge row; the write tier (`global-forgejo*`) joined per the owner directive of 2026-12-12 — every other admin-tier surface stays granted to no agent); `admin-*` and every cluster-facing server stay denied by the baseline — coord orchestrates, it never touches the cluster: its two forge grants read and write the Forgejo HTTP API through the infra ingress, never cluster state |
| coord-pr | same as coord-local | plan/explore/research/test/agent-dev/agent-deploy/review + standalone `dev` (AD-296 Q3: same surface on both classes, push at ask; the push tail is agent-deploy's alone, under `pipeline-push-pr`) | as coord-local — same scoped-read family (the probe row and the cf-88 surface block ride it too) — but the T-7 push tail replaces T-2: feature push lives through the broad `git *` allow, denied back on the LAST rows for every main-token form (`git push*main*`, `git * push *main*` — covers `push :main`), the zero-arg `-C` footgun (`git * push`; bare `git push` in the own worktree stays ALLOWED per the owner's round-2 ruling) and all force spellings (`git push -f*`/`git push -P*` + their `git *` twins, over the floor-wide `--force`/`-f`/`-P` rows) — pushes the ticket branch for remote build/test under the `pipeline-push-pr` contract: never main, never force. The two cf-178 PR-transport rows (`curl` pinned to `https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*`, plus `git credential fill*`) ride directly after the scoped-read family and ahead of the `git *` allow, so the push tail stays the last rows and the deny-all baseline still governs every other command | as coord-local — cf-126 C02's widening rides it: the six global- fleet rows plus the forge pair — AD-251 C03's `readonly-forgejo*` seventh row and the `global-forgejo*` write row of the owner directive of 2026-12-12 (the eighth) — the ONE `read *` allow with the env denies after it, the two `opencode api post` creation rows |
| local-coord | same as coord-local, plus the cf-196 scoped `edit charts/wekan/rules/**` allow — the board family maintains the tracked rules-import artifact FILE (a file grant, never a board licence: rule extras stay UI/Import-JSON-only and human-applied); the row rides BEFORE the `.agents/plans/**/CARD*.yaml` block-closer per the A21 tail law. AD-380 (2026-12-19): converted from the retired commit-only board-coord name into the test-replay coord `agent-local-coord` and DE-TWINNED from the board pair by design — plus the worktree-confinement delta: TWO deny rows (`read` + `edit`) on `.agents/worktrees/**` riding AFTER the `read *` allow family (ordered-rule shape, last-match-wins) attached OUTSIDE the never-advance-main floor (the exception re-allow area / MCP-rows attachment law — an in-floor edit would break the A25/t36 byte parity); the deny closes the repo-root path family that reaches other worktrees and the main checkout's copy, the session's own worktree being its project root | same as coord-local | the same scoped-read family as coord-local (the session-API family — get/patch grown by cf-126 C02's two creation posts — + mint + session-origin + `date *` + `bash scripts/board-preload-probe.sh *` + the cf-88 surface-check rows `ls`/`ls *`/`pwd`/`pwd *`, in that order before the git block), then the same broad git write block under the pinned deny floor (see the coord-local cell — the five coord variants carry the identical block, tail by variant; the rename is not growth, the carrier count holds) | `execute` allow (Code Mode — the transport for its MCP + `tools.opencode.*` grants; nested calls still re-check the allow-list) + the four kickoff/cleanup naming allows the whole coord family carries (`opencode_worktree_list`/`opencode_worktree_remove`/`opencode_session_move`/`opencode_session_rename` — the remove row is cf-90 C03's work-complete cleanup grant, the create row retired 2026-12-11 under gate ruling Q-D) + `dev-boards*` — the board-coord family's board MCP SERVER surface, scoped to the AI-Dev board; card intake/exit only, deliberately not the fleet-wide `dev*` the other agents carry; the six global- fleet rows cf-126 C02 landed plus AD-251 C03's `readonly-forgejo*` prod-forge read row and the `global-forgejo*` write row (owner directive 2026-12-12) ride the block the coord cell describes |
| board-coord-pr | coord-pr's block, de-twinned from `local-coord` by AD-380 (the conversion's worktree-confinement row is the replay coord's alone) — keeps the cf-196 scoped `edit charts/wekan/rules/**` row (same position before the `CARD*.yaml` closer) | same as coord-pr | same as coord-pr — cf-126 C02's widened truth rides it (`read *` + env denies after it, the api post creation rows, the six global- fleet grants plus AD-251's `readonly-forgejo*` and the 2026-12-12 `global-forgejo*`) | same as the pre-conversion board-coord block |
| dep-coord | coord-local's four context allows (STATE/DECISIONS/FRICTION/QUESTIONS) — no `charts/wekan/rules/**`, no `CARD*.yaml` row (AD-379: the chunk scoped the board surface to the dev-boards + registration trio rows only) | EXACTLY two allows — `agent-dep-mgr` + `agent-deploy` (AD-379 owner ruling Q5: dep work is dep-mgr's, the push legs ride the deploy launch; no plan/test/dev/review/research/explore slots) | coord-local's git block VERBATIM — `git *` allow, the canonical 63-row floor (the EIGHTEENTH carrier), the 16 exception re-allows and the blanket push-deny tail (commit-only; Q5's push legs ride its `agent-deploy` launch) | coord-local's eight-row fleet grant + the board surface the board-coord pair carries: `dev-boards*` + `pipeline_claim`/`pipeline_release`/`pipeline_status` (Q5: dep cards are BOARD cards) + the four naming allows and `execute` |
| agent-board | deny-all baseline, then ONE `read *` allow directly after it with the `*.env`/`*.env.*` read denies after THAT (D12/OQ8 — the coord family's ordering law; AD-383 owner ruling Q8's read CONVERGE: the four enumerated context read rows replaced, every repo-context source — `.rulesync/**`, `scripts/**` included — reads) — and everything except the cf-196 scoped `edit charts/wekan/rules/**` allow (the tracked rules-import artifact FILE — a file grant, never a board licence), which rides AFTER the `edit *` deny catch-all so last-match-wins makes it effective (a before-deny allow would be swallowed, cf-196 D18); the catch-all keeps swallowing every other path: it reports board state in its answer and writes no other files (not a coordinator: no plan folder, no code, no tests) | none → AD-296 C11 (owner brief H, 2026-12-17): `subagent *` deny PLUS exactly two sanctioned delegation allows — `agent-explore` + `agent-research` — riding AFTER the catch-all (last-match-wins), the intake assistant's offer-not-decide pair (no third row; the coord it spawns is a TOP-LEVEL session through its session-API rows, never a subagent — AD-351 C03 Q4/Q6; it owns no plan folder) | deny-all except one `ls *` read — `shell *` deny with a single trailing `ls *` allow after it so last-match-wins grants the row (2026-10-29 ruling) — plus AD-351 C03 (Q4)'s two session-creation post rows `opencode api post /api/session*` + `opencode api post /api/session/*` (the spawn contract's surface, the reconciler's spelling) and the engine-verb allow `pipeline_status` sitting after the `dev-boards*` row (Q5: read-only registry evidence for the pre-spawn re-check; `pipeline_claim`/`pipeline_release` carry no row — never-claims intact): reads and writes otherwise flow through MCP tools via `execute`, no git/CLI needs | `execute` allow (Code Mode transport) + `dev-boards*` as the ONLY MCP grant (OQ7 user-confirmed 2026-10-27: no `admin-global-wekan` fallback, no fleet-wide `dev*`, no `readonly*`/`admin*`/`global*` rows) — same exact server-name spelling with the hyphen as the board-coord family |
| agent-card-reconcile | exactly TWO scoped allows, both riding AFTER the `edit *` deny catch-all for the last-match-wins reason (cf-196 D18): the cf-196 `edit charts/wekan/rules/**` (the tracked rules-import artifact FILE — a file grant, never a board licence) and AD-254 item 2's `edit .agents/plans/**/HANDOFF*.md` (a ticket folder's long-form handoff files — the write creates the folder, since `edit` covers `write` and the file tools make parent dirs, so no shell verb is involved). The catch-all keeps swallowing every other path: the flat matcher (`*` spans `/`) makes the `.agents/plans/` prefix plus the `HANDOFF*.md` tail the whole reach, which is the narrowness AD-194 D2 asked for, every other plan-folder file (`STATE.json`/`DECISIONS.md`/`FRICTION.md`/`chunks/`/`CARD*.yaml`) stays the coordinator's, the registry rows and `CARD.yaml` lines card-runner's (`.pipeline/**` is plugin-owned), and the process law is the boards Reconcile section's long-form handoff subsection, not this table | none — `subagent *` deny; it launches no subagents — its creation roster is exactly `agent-local-coord` / `agent-board-coord-pr` (the card's checked `Lifecycle` `Deployment` bit picks the variant; AD-380 renamed the commit-only leg) plus the post-final-review `agent-deploy`, all created TOP-LEVEL through the session-creation API rows (the boards Reconcile section's spawn contract governs; cf-140 ruling A left no successor-spawn consumer) | deny-all baseline, then ONE `read *` allow with the `*.env`/`*.env.*` denies AFTER it (D12/OQ8 — the coord family's ordering law, the shape this role ships); `shell *` deny, and directly after it the exception rows: the own-session api family — get + patch + both `opencode api post` creation rows — plus the C10 breach/resume trio (`opencode api delete /api/session*/form*`, `opencode api post /api/session*/form*`, `opencode api post /api/session*/interrupt*` — all-or-nothing per A22: the breach leg needs the Form cancel, the Form post and the interrupt together), plus `date *`/`ls`/`ls *`/`pwd`/`pwd *`; NO git rows at all (the catch-all keeps git closed — the reconciler commits and pushes nothing); plus the two engine-verb allows `pipeline_status` + `pipeline_reconcile_state`, sitting after the `dev-boards*` row in the board-coord pair's row shape (owner ruling 2026-12-11, cf-197 Q2 — the tick's running-set read and the session-state read/write legs; `pipeline_claim`/`pipeline_release` carry no row) | `execute` allow (Code Mode transport) + `dev-boards*` — the narrow board MCP grant, server-name spelling, deliberately not the fleet-wide `dev*` — and this grant IS a board-write surface, bounded by doctrine: the Reconcile section's rows (the Awaiting Answers breach move, the Timeout degrade, the resume restore move, plus comments); the reconciler never registers a run and never runs a card itself — the coord it spawns performs `pipeline_claim`. The session-override leg (AD-351 C01, batched-round ruling Q1 = (a), 2026-12-18) rides the reconcile row it already holds: `pipeline_reconcile_state`'s `re-point` action re-points a card's tracked session row at the session that actually runs the card — supersession forensics in the row's lineage fields, never a claim — and NO permission row moved for it (the 28-row baseline stays frozen; cf178-reconcile K7's pass is the proof). No global- fleet rows ride its block (the coord family's eight-row fleet grant — six global + the forge pair — is its alone), and its ONE forge row is AD-272's `readonly-forgejo*` prod-forge READ tier — PR/merge-state verification, write tier absent — with `admin-*` staying denied by the baseline |
| plan | ONLY `.agents/plans/**` | none | read-only git | `admin*` deny; `readonly*`/`global*`/`dev*` allow |
| research | ONLY `.agents/plans/**` (its `RESEARCH.md`, at the exact feature-folder path from its launch message) | none | read-only git | as plan; plus `webfetch`/`websearch` allowed |
| explore | ONLY `.agents/plans/**` (its `EXPLORE.md`, at the exact feature-folder path from its launch message) | none | read-only git (`status`/`log`/`diff`) + `ls *` | as plan; `webfetch` allowed, `websearch` DENIED — scouting, not research (a web-research need bubbles via RESULT); inline role contract, no `pipeline-role-explore` skill yet |
| test | ONLY the test paths — `charts/**/tests/**`, `containers/**/tests/**`, top-level `tests/**` — + its OWN test records inside `.agents/plans/**` (the chunk's `## Test notes` + `test_results.json` in the ticket folder; `STATE.json`/`DECISIONS.md`/`FRICTION.md`/`CARD*.yaml`/plan-of-record/chunk TASK+AC text stay other roles' — owner gate ruling Q-E, 2026-12-11) + the context allows below (starts from `edit * deny`) | none | git reads + `helm lint/template/unittest` | as plan |
| dev | everything EXCEPT the test paths (`charts/**/tests/**`, `containers/**/tests/**`, top-level `tests/**`) and everything below `.agents/plans/` root (depth-2 deny `.agents/plans/*/*` — plans-root dated deliverables stay dev-editable; ticket folders with STATE/chunks/FRICTION/DECISIONS/plan-of-record and `templates/` stay closed), plus the context-file rules below — the AD-296 C03 collapse's single implementer, one block for every coord variant | none | git reads + `git add *`/`git commit *` ALLOW (AD-296 Q4: the launch message carries the commit-or-not instruction — "no commits" on -local runs, commit-and-report on -pr runs) and NO `git push` row at all (Q4's "NO push" is the row's absence; the push tail is deploy's) + the trailing `ls *` allow after the git rows (2026-10-29 ruling) + `helm lint/template` | as plan, plus the two workspace-isolation rows (`opencode_worktree_list`/`opencode_session_move`, 2026-10-27; the create row retired 2026-12-11 under owner gate ruling Q-D) with NO `execute` row — these roles have no deny baseline, so Code Mode falls through to the global ask: interactive standalone runs approve once, unattended pipeline devs stay blocked from surfaces their coordinator owns |
| deploy | everything EXCEPT the test paths (`charts/**/tests/**`, `containers/**/tests/**`, top-level `tests/**`) and everything below `.agents/plans/` root (depth-2 deny `.agents/plans/*/*` — plans-root dated deliverables stay dev-editable; ticket folders with STATE/chunks/FRICTION/DECISIONS/plan-of-record and `templates/` stay closed), plus the context-file rules below — the block mirrors `agent-dev` verbatim plus the push tail and the cleanup grant (cf-90 C06) | none (same DEFINITION-ONLY posture — cf-90) | as dev, plus the push tail: the Forgejo PR transport pair (`curl *…/SpencersLab/*` + `git credential fill*`, cf-178 ruling 10 / OQ-22), `git push*` allow, the plain force-form denies, `git push *--force-with-lease*` allow, and the `git push*main*` / `git push*dev*` denies ORDERED AFTER the force allow — last-match-wins keeps every force spelling inexpressible against main/dev, the row order IS the AGENTS.md force-push rule's ticket-branch exception (AD-296 Q5), never prose alone; it commits its own fix work and reports hashes (the ticket's second committer, cf-178 ruling 9 lineage); plus the AD-310 message-leg pair — `opencode api get /api/session*` + `opencode api post /api/session/*`, the fuser hand-back mirror, DEPLOY-ONLY: verify the parent coord id from the ticket folder's `STATE.json`, deliver the work-goes-back hand-back prompt (`pipeline-role-deploy` owns the contract) | as plan, plus the two workspace-isolation rows (`opencode_worktree_list`/`opencode_session_move`, 2026-10-27; the create row retired 2026-12-11 under owner gate ruling Q-D) with NO `execute` row — these roles have no deny baseline, so Code Mode falls through to the global ask: interactive standalone runs approve once, unattended pipeline devs stay blocked from surfaces their coordinator owns, AND the cleanup row `opencode_worktree_remove` (the deploy carrier closes its OWN worktree at hand-back; branch stays coord-owned, landing-gated) |
| agent-dep-mgr | everything EXCEPT the test paths and everything below `.agents/plans/` root (the same context-file rules as dev/deploy) — the block mirrors agent-deploy's MINUS the cf-140 C02 `.rulesync/subagents/**` grant (this role is not a dev lane and never edits an agent definition; the non-dev lanes answer not-allow on that surface — AD-296 C12, the A24 census) | none — `subagent *` deny; research/exploration asks go back through the coordinator (a scheduled run with no coordinator degrades to RESULT + card comment), it never launches | as deploy: git reads + add/commit + the same push tail (ticket branch only, never main/dev) and the 63-row canonical floor byte-identical — MINUS the two AD-310 session-API message rows, deploy-only (this lane's scheduled walk with no coordinator degrades to RESULT + card comment, its cell's own answer; AD-310) | as deploy's fleet rows (`readonly*`/`global*`/`dev*` allow, `admin*` deny, the workspace-isolation rows) plus the explicit `global-renovate*` row — the renovate config/validation lane the role exists for (AD-296 C12); the forge read/write tier stays the fleet's `readonly*`/`global*` reach, the nightly walk's PR comments ride it, and the AD-297 ready-flip title edit (strip `WIP: ` on SAFE shortlist draft PRs) rides the role's own allowed curl channel — comment-only delta, zero new permission rows (AD-297 C02) |
| review | ONLY `.agents/plans/**` (never edits code or tests — a faulty test escalates to coord, who routes the fix silently to the test session; only a functionality-changing repair the test session flags `NEEDS_INFO` reaches the user) | none | git reads + `helm lint/template` | as plan |
| fuser | ONLY `.agents/plans/**` — the ticket folder of the CONFIRMED base worktree, which it enters via `session_move` before writing (`FUSION-REPORT.md` + `<plan-file>-fusion.md`) | none | read-only git (`status/log/diff/show/branch/merge-base/worktree list`) + `helm lint/template` + `opencode api get /api/session*` and `opencode api post /api/session/*` (session lookup + the one hand-back prompt); else ask | as plan |
| canonical git floor (every git-carrying source, AD-296 C07 K(a)) | — | — | ONE byte-identical 63-row never-advance-main deny block, same order, on all eighteen git-carrying sources (every source except `agent-board` and `agent-card-reconcile`, census-derived — the seventeenth is `agent-dep-mgr`, AD-296 C12; the eighteenth is `agent-dep-coord`, AD-379): make-main-HEAD legs, ref plumbing, main-targeting branch verbs (`-f`/`--force`/`-d`/`-D`/`-m`/`-M`/`-c`/`-C`/`-B`/`--move`/`--delete`), `worktree add … main*`, `pull`, `merge *`, `config alias*`, the force family and every push-to-main spelling. The five coords carry it between the `git *` allow and the 16 exception re-allows with their class push tail absolute-last; `agent-deploy` carries the Q5 force-with-lease allow AFTER the block (the main/dev denies close it); the read-only carriers take the same deny-only block — denies add no capability, so no forked subset. Parity is proven, not asserted: `tests/agent-perms` A25 and `tests/cf197-permissions-audit` t36 compare it per carrier as ordered-subsequence containment, and a one-row drop reddens the suite | — | — |

All roles allow `question` everywhere — the allow row is law (AGENTS.md hard rule); the CHANNEL an ask travels once the triage ladder clears it (live `question` vs card comment vs PR check-box vs RESULT-and-continue) is the question-channel table in `pipeline-conventions` (AD-296 K-e), cited there, never restated. `skill` is allowed everywhere; the role-skill firewall is ROLE-SCOPED (AD-296 C07, brief K(c)): every `agent-*` source denies each `pipeline-role-*` contract that is NOT its own and never its own — the five coords deny the eight (they hold `pipeline-role-coord` alone; the fifth is `agent-dep-coord`, AD-379), `agent-dev`/`agent-test`/`agent-review`/`agent-deploy`/`agent-plan`/`agent-research`/`agent-fuser` deny the other eight each, `agent-dep-mgr` denies the other eight (it holds `pipeline-role-dependency` alone — AD-296 C12), and the three contract-less agents (`agent-explore`, whose contract is inline, plus `agent-board` and `agent-card-reconcile`) deny all nine. No source carries a wildcard `pipeline-role-*` deny, and the deny list is verified against the `.rulesync/skills/pipeline-role-*` directory listing at edit time, never from memory. Coord still loads its own workflow skills and the intake's 3 request-relevant task skills. MCP servers named `readonly*`/`global*`/`dev*` are allowed and `admin*` denied for plan/research/explore/test/dev/review/fuser (mutations need a user step); since cf-126 C02 the coord variants (five since AD-379 joined the solo `agent-dep-coord`; four since the 2026-12-11 gate ruling Q-A alias retirement) additionally carry the eight-row explicit grant — tier-less `global-*` plus `readonly-global-*` (D13 + Ruling OQ9), since cf-251 (AD-251 C03) `readonly-forgejo*` and, per the owner directive of 2026-12-12, `global-forgejo*` — verbatim server names, `admin-*` denied by their baselines, while coord still denies everything cluster-facing (it orchestrates, never touches the cluster; the forge rows ride the Forgejo HTTP API — the read row from cf-251, moved exactly as far as Item 3 needed, plus the write row of the owner directive of 2026-12-12 — never cluster state). Its only Code Mode reach is the kickoff naming surface: the four `opencode_worktree_*`/`opencode_session_*` allows (since cf-90 C03 the set includes `opencode_worktree_remove` for the work-complete cleanup; the `opencode_worktree_create` row was retired 2026-12-11 under gate ruling Q-D), granted on all coord variants together with the `execute` transport (the plain trio gained `execute` on 2026-10-27; before that the namespace was silently invisible to them).

### Context-file rules (dev)

Repo/agent context files get a per-file policy for the roles that edit the repo — dev (broad `edit * allow` with the trailing overrides below) and test (starts from `edit * deny`, so it gets only the two context **allow** rows plus the machinery asks; since gate ruling Q-E (2026-12-11) test additionally carries the `.agents/plans/**` test-record allow named in its role-matrix row):

| effect | resources | why |
|---|---|---|
| **allow** | `skills/**`, `.rulesync/rules/**`, `.rulesync/skills/**` | a chunk may legitimately update self-written skills or the repo-context rules (which generate `AGENTS.md`) — dev edits and reports it under `deviations` so the coordinator sees it |
| **ask** | `.rulesync/**`, `.opencode/opencode.jsonc`, `skills-lock.json`, `rulesync.jsonc` | agent machinery (subagent/command sources, repo MCP config — dev-cluster servers + gpu-ai provider, repo permissions, registry lock, generator config): explicit user approval per edit (unattended subagents treat `ask` as blocked). Order matters: the broad `.rulesync/**` ask comes BEFORE the two `.rulesync/{rules,skills}/**` allows, so those allows win for context sources while everything else under `.rulesync/` still asks. The test lane shipped the inversion of this order (Class D — both context allows dead under the later ask, open since cf-106) until gate ruling Q-E (2026-12-11) reordered it to this shape |
| **deny** | `AGENTS.md`, `.opencode/agents/**`, `.opencode/commands/**`, `.opencode/skills/**` | generated surfaces — `rulesync generate` owns them; a hand-edit is silently overwritten on the next generate, so the change belongs in the `.rulesync/` source instead |
| **deny** | `.agents/**` (and `.kilo/**`, its symlink) | plans are coord/plan-owned; third-party skills in `.agents/skills/` are registry-managed — never hand-edited (self-written, in-repo skills live in top-level `skills/`) |

(`.kilo` is a symlink to `.agents`; both spellings are listed because matchers differ on symlink resolution. Order matters: these denies come last, after `edit * allow`, because last match wins.)

### MCP allow-lists

This repo's servers follow the `<priv>-<cluster>-<service>` naming (`readonly-*` / `admin-*` / `global-*`), so the agents use the prefix rules `admin* deny, readonly* allow, global* allow` — subagents never mutate cluster state; mutations are a user step. Tier-less servers match none of those prefixes, and unlisted servers fall through to `ask` (= blocked in unattended runs), so the dev-cluster utility fleet (`dev-playwright`, `dev-renovate`, `dev-searxng`, `dev-boards`) is granted by a `dev*` allow added AFTER the `admin*` deny (2026-10-24, ticket 2026-10-feat-dev-mcp-fleet): under last-match-wins the deny stays effective for admin tool ids because no `dev-*` server id starts with `admin` — MCP tool ids are `<config server name>_<tool-name>` with the server name verbatim, HYPHENS INCLUDED (opencode.ai MCP docs, "Glob patterns": `my-mcp*` matches `my-mcp_search`), so separator-free family prefixes like `dev*`/`readonly*`/`admin*`/`global*` match by leading segment under any reading while a per-server allow MUST reuse the server name's exact spelling — a `dev_boards*`-style underscore respelling matches nothing and dies silently behind a deny-all (the D21 misbelief, corrected 2026-10-27 by ticket 2026-10-bug-board-coord-dev-boards-allow) — and no tier-less `dev-*` name may shadow an `admin`-capable server; if the fleet ever gains one, put a specific deny after the `dev*` allow. A repo whose servers lack that naming needs explicit per-server allow-lists instead, with anything that can mutate systems the repo shouldn't touch denied.
Exception: the board-coord family — `board-coord-pr` and `local-coord` (the test-replay conversion of `board-coord-local`, AD-380 de-twinning the pair; the plain alias retired 2026-12-11, gate ruling Q-A), the first coord variants with any MCP access, gets an explicit allow for the `dev-boards` wekan-mcp server (`dev-boards*` — server-name spelling, corrected 2026-10-27 by ticket 2026-10-bug-board-coord-dev-boards-allow; D21's narrow scoping unchanged) and NOT the fleet-wide `dev*` the other agents carry; board ops are their intake and exit (card pickup, lifecycle, hand-back), not fleet tooling, so least privilege scopes it to the AI-Dev board and they get no `readonly*`/`admin*` rules either. The four `opencode_*` kickoff naming/cleanup rows the whole coord family carries are a namespace transport, not an MCP server grant. Since cf-126 the coord-side MCP story has one more layer: all five coord variants carry the same six global- fleet rows — `global-searxng*`/`global-playwright*`/`global-renovate*`/`readonly-global-grafana*`/`readonly-global-homeassistant*`/`readonly-global-wekan*` (D13 + Ruling OQ9) — grown to eight explicit rows by AD-251 C03's `readonly-forgejo*` and the owner directive of 2026-12-12's `global-forgejo*`; the scheduled walker `agent-card-reconcile` carries the same deny-all + `read *` + narrow `dev-boards*` shape WITHOUT the global rows or the write-tier forge row, plus AD-272's explicit `readonly-forgejo*` prod-forge READ row — PR/merge-state verification for the runs the walk spawns, write tier absent (cf-140 C06 — its board grant is the write surface bounded by the boards Reconcile section, and those fleet grants are the coord family's alone). Those are per-server name globs, not family rules: the fleet-wide `dev*` allow stays outside every coord name and the reconciler, and `admin*`/cluster-facing `readonly-*` stay denied by their baselines. The cf-251 forge family needed no other frontmatter edit: the 13 wildcard-prefix roles' `readonly*`/`dev*` allows and `admin*` deny already cover `readonly-forgejo`/`dev-forgejo` (allow) and `global-forgejo` (allow via the `global*` family row — the tier-less spelling is what carries the write tier's reach) by leading segment, so `dev-forgejo` auto-coverage rides those wildcards alone; the coord family's exclusion of the write tier was then deliberate (least privilege — the Deployment check read only the prod forge, the way `dev-boards*` stays board-trio-only) — measured at the time: its seven per-server name globs matched no `global-forgejo` tool id, the write-tier verdict was the baseline DENY and PR writes rode the ratified pinned-curl transport, never the MCP. The owner directive of 2026-12-12 (cf-197 addendum) ended that posture for the coord family: an explicit per-server `global-forgejo*` row now rides beside the read sibling in all five coord variants (eight name globs each), so the coord write-tier verdict is the allow and the pinned-curl transport stays as the ratified belt. No other role carries a per-server write-tier forge row — `agent-card-reconcile` holds the READ row only (AD-272) and `agent-board` holds neither forge row (no PR duty). The pre-2026-12-12 posture — a write tier under a tier-prefixed name, shipped disabled client-side, off every ingress, reachable only in-cluster — is historical: the owner directive of 2026-12-12 renamed it to the tier-less `global-forgejo` and exposed it on the shared ingress, moving the boundary to the PAT's write scopes with the NetworkPolicy as belt.

### Standalone agents

The standalone (non-`agent-*`) family carries its own posture, pinned by
`tests/standalone-agents/surface.sh`. The family collapsed 8→4 on 2026-12-17
(AD-296 C02, owner rulings Q1/Q3): `ask`, `debug`, `code`, `code-pr`,
`dev-local`, `dev-pr` are retired; `planner`, `dev`, `review`, `admin` ship.

Owner gate ruling Q-G (2026-12-11) granted the standalone sources the
four-row MCP tier block, appended as the LAST rows of each `permissions:`
list and byte-identical to the dev-family tail: `admin*` deny +
`readonly*`/`global*`/`dev*` allow (the hyphen-family-prefix law under
"MCP allow-lists"; `readonly*` also covers `readonly-global-*` and
`readonly-<cluster>-*`, `admin*` denies every admin-tier server id). The
collapse keeps that block on all four, with the ONE sanctioned delta: the
`admin` agent's `admin*` row rides at the ask-posture (hyphenated form
here; the tier's interactive-confirmation gate) instead of deny — every
other row of `admin` equals `dev`'s, order included (twin law: a shared row
moves on both in one commit). Before Q-G the family carried zero MCP-action
rows and fell through to the client default (ask).

| agent | edit | subagent | shell git | MCP |
|---|---|---|---|---|
| planner | ONLY `.agents/plans/**` (its own dated plan + the context files it is asked to author); repo and generated surfaces denied explicitly | none | read-only git (`status`/`log`/`diff`/`show`) | `admin*` deny; `readonly*`/`global*`/`dev*` allow (Q-G tier block, tail) |
| dev | the implementer block verbatim: `edit *` allow except the test paths and everything below `.agents/plans/` root (depth-2 deny `.agents/plans/*/*`), with the context-file table applied | none | git reads allow + `git add*`/`git commit*`/`git checkout*`/`git switch*`/`git branch*` allow closed by the canonical never-advance-main floor (checkout/switch on `main`, `update-ref`, `symbolic-ref`, the branch verbs on `main` — `-f`/`--force`/`-B`/`-C`/`-c`/`-d`/`-D`/`-m`/`-M`/`--move`/`--delete`, `worktree add … main`, `merge *`, `pull`, `config alias*` — each with its `git *` twin), then the branch-creation re-allows (`-b`/`-B`/`-c`/`-C` off `main`); `git push*` sits at the ask-posture (Q3 — no push-allow row exists, so nothing launches a push unattended) with the `git push*main*` + force denies after it; trailing `ls *` allow (2026-10-29, before the isolation rows) | `admin*` deny; `readonly*`/`global*`/`dev*` allow (Q-G tier block, tail); + the two workspace-isolation rows (2026-10-27, no `execute` — falls to the global ask-posture; create retired 2026-12-11, gate ruling Q-D) |
| review | `edit *` deny; ONLY its own review record (`.agents/plans/**`) at the ask-posture — the caller's request is the gate | none | git reads allow; `helm lint/template` allow; trailing `ls *` allow | `admin*` deny; `readonly*`/`global*`/`dev*` allow (Q-G tier block, tail) |
| admin | the `dev` block verbatim — the twin differs only in the `admin*` tier row (ask-posture) and its name/description | none | as `dev` — including the trailing `ls *` allow (2026-10-29 ruling) | the Q-G tier block with the sanctioned delta: `admin*` at the ask-posture; `readonly*`/`global*`/`dev*` allow; the two workspace-isolation rows as `dev` |

No-git-write roster: `planner`, the standalone `review`, and the pipeline's `agent-plan`/`agent-research`/`agent-explore`/`agent-review` carry no
`git add`/`commit`/`push` allow — read-only git at most (card requirement,
pinned by S6). `role-dev`'s Git-safety section is the contract mirror of the
`dev`/`admin` rows; changing a row here means changing the contract skill in
the same commit.

## Audit checklist (run after files move or servers are renamed)

1. Extract every resource: `grep -hE 'resource: "?[^ "]' .rulesync/subagents/agent-*.md | sort | uniq -c`.
2. For each path-shaped resource, confirm the target exists in the current layout (`ls`/`git ls-files` globs). Plans live per-ticket now: coord needs `.agents/plans/**/STATE.json` style, NOT root `.agents/plans/STATE.json` — with coord's leading `* * deny`, a stale root path silently locks coord out of its own state files.
3. For each MCP prefix rule, list live servers (the `mcp` keys across BOTH fleet locations — the regular fleet in the machine-local global config `~/.config/opencode/opencode.json` + the dev-cluster servers in `.opencode/opencode.jsonc`) and confirm the intended servers match a rule; anything unintended should hit deny or `ask`.
4. Confirm the dev context-file denies are present and ordered AFTER `edit * allow` (last match wins), and the `.rulesync/**` ask precedes the two `.rulesync/{rules,skills}/**` allows.
5. Confirm kick-off commands' state lookup matches the layout: `find .agents/plans -mindepth 2 -maxdepth 3 -name STATE.json` (month/ticket levels).

## Drift incidents (history — keep as regression tests for audits)

- **2026-10-13 — coord root-pinned paths.** After plans moved to per-ticket folders, coord still had `edit .agents/plans/STATE.json` / `DECISIONS.md` (root). Under its leading deny-all, coord would have been unable to write any tracking file. Fixed with `.agents/plans/**/<file>` (+ the friction file).
- **2026-10-21 — validate merged into review; friction file uppercased.** The standalone validate stage was removed (it rarely caught anything dev's own run hadn't); review now runs the validations first, then reviews. Same day `friction.md` became `FRICTION.md` and `agent-research` joined coord's launch roster — audit any saved permission snippet against the matrix above, and remember path globs are case-sensitive.
- **2026-10-21 (same day, user corrections) — review never edits tests; dedicated test writer.** Two brief states lived only in staging and are reverted here: review holding validate's `tests/` grants (vetoed — a faulty test escalates, coord asks the user, the fix routes to the authoring session), and dev authoring validations (replaced by a dedicated writer). Final state: `agent-test` writes every chunk's tests in ONE session after planning and before dev (its sessionID is `STATE.json` `test_session`); dev is tests-denied again; review is plans-only. If you find review or dev with `tests/` grants anywhere, that is a reverted state — remove them.
- **2026-10-28 — CORRECTED (cf-75/C02):** the routing clause quoted in the bullet above is frozen history, superseded: coord now routes a `validation_at_fault` repair **silently** back to `test_session` — no routing question; the test session returns `NEEDS_INFO` when a fix would change functionality and only that escalation goes to the user (`needs-replan` when the plan itself moves).
- **2026-10-14 — dev over-broad edit.** dev was `edit * allow` with only `tests/` + plans denied, so dev subagents could edit `AGENTS.md`, agent definitions, skills, and the generator — observed as subagents updating context files. Fixed with the per-file allow/ask/deny table above (dev may update repo-context sources when a chunk needs it; agent machinery needs explicit approval; plans, generated surfaces, and registry-managed skills stay closed). The same incident family applies whenever a surface BECOMES generated (as `AGENTS.md`/agents did under rulesync): move it from allow to deny and point editors at the source.
- **2026-10-23 — coord skill firewall; kickoff picker collapsed; agent-fuser added.** Coord was observed drifting toward planning/investigating itself — it now gets explicit `skill` denies on the five other roles' `pipeline-role-*` contract skills (after the broad `skill * allow`; last match wins), a 3-skill intake for judging the request, and end-of-session friction follow-up as one multi-select question. The kickoff's two model questions collapsed into ONE multi-select (Qwen Large / Qwen 27b / Qwen Flash / Local-gpu-ai; size order Large > 27b > Flash; largest checked = planning tier incl. the final review, smallest = code tier; Local maps to `gpu-ai/<model>-q6`, assume q6; Local alone = `gpu-ai/qwen3.8-27b-q6` everywhere). `agent-research` must write `RESEARCH.md` only at the feature-folder path in its launch message (else `NEEDS_INFO`). New `agent-fuser`: planner-tier permissions + git branch reads + `opencode` (worktree_list/session_move) + `opencode api` session lookup/prompt; it compares parallel runs of a ticket and writes `FUSION-REPORT.md` + `<plan-file>-fusion.md` into the confirmed base worktree's ticket folder (fusion plans are the sanctioned second plan file), then hands back via a prompt to the base session (`coord_session` in `STATE.json`, recorded by coord from its `session_rename` return).
- **2026-10-26 — top-level `tests/` invisible to the role blocks.** The repo grew a top-level `tests/` tree of repo-validation and machinery suites (26 tracked files at the pre-fix discovery ref 124fc2ae8) while the agent permission blocks stayed chart/container-literal: `agent-test` (starts from `edit * deny`) was silently unable to write the very suites its role owns, and `agent-dev` (starts from `edit * allow`) was silently permissive over them, hollowing out "tests are read-only to dev". Fixed by ticket 2026-10-bug-tests-edit-perms: `edit tests/** allow` after agent-test's container-test allow, `edit tests/** deny` after agent-dev's. Lesson: when a new surface root appears, audit every role block for which roles must write it — a missing rule is a default decision, made silently.
- **2026-10-26 — kickoff promised a branch it never minted.** `pipeline-kickoff` billed `worktree_create` as naming "worktree + branch", but the tool takes only a name and arrives on detached HEAD — cf-50 and cf-52 runs each rediscovered this and hand-minted the branch, so `STATE.json` `kickoff.branch` was fiction until some session improvised, and branch-keyed flows (resume re-claim, fuser branch diffing, the user's push/PR step) rode on it. Fixed by ticket 2026-10-bug-kickoff-mints-run-branch: kickoff now mints through the validated `scripts/kickoff-mint-branch.sh` behind a third scoped shell allow on the coord pair (`bash scripts/kickoff-mint-branch.sh *` — branch must equal the worktree basename, linked worktrees only, idempotent `MINTED`/`EXISTS` verdicts). A raw `git -C * checkout -b *` grant was rejected: a command glob cannot restrict the target directory, and `-C` at the main checkout would flip the hourly scheduled runs off `main`. Same audit found the matrix's coord/board-coord shell cells stale ("none" since cf-52's two `opencode api` marks landed) — corrected above; lesson: a permission-block change is only done when its matrix row moved too.
- **2026-10-27 — the origin derivation went fifth-copy.** A board run whose launch carried no `Session origin:` line left the copy-verbatim constant without a referent, and a cf-52 coord improvised an env-read + hand probe out of contract. Fixed by ticket 2026-10-bug-session-origin-no-line (user override D10): `scripts/session-origin.sh` is now the sanctioned leg-2 resolver behind the coord pair's fourth scoped shell allow (`bash scripts/session-origin.sh*`), and it makes the origin logic a fifth copy of the four command files' derive-and-probe fragments — guarded by the parity ladder (`tests/session-origin/script.sh` b6 + `surface.sh` s6 grep the fragments identical across all five surfaces, so a command-block edit that skips the script lands red). Lesson: when a ban on improvisation meets a real undefined state, write the capability (validated script + narrow grant + claim-once record), don't restate the ban.
- **2026-10-27 — pipeline implementer split: `agent-dev` → `agent-dev-local` + `agent-dev-pr`.** cf-58 C02 retired the single pipeline implementer with NO alias (the kept aliases are the coord family's, per the Q3 ruling), so a bare `agent-dev` in any binding surface now names a retired id and must re-pin to a variant. The variants differ only in the git rows appended after the existing git reads — local: `git add *`/`git commit *` allow + `git push*` deny; pr: push allow + trailing `git push*main*` + four force-flag denies — and `agent-dev-pr`'s `/pipeline-push-pr` MUST-load; the standalone `dev-local`/`dev-pr` blocks are the same by construction (surface suites pin the lists equal). Naming keeps the prefix-free variant scheme with whole-value `subagent` matching, so no saved approval or roster grant can silently address both variants through the pre-split id.
- **2026-10-27 — coord-family split WITH kept aliases: coord/board-coord gain `-local`+`-pr` variants.** cf-58 C03 kept the unsuffixed coord agents as commit-only aliases of their new `-local` twins (byte-identical sources save `name:`/`description:` — there is no alias mechanism, the twin is a duplicate), and gave all four variants the git block plus the variant-correct dev slot (`agent-dev-local` vs `agent-dev-pr`); `-pr` additionally MUST-loads `pipeline-push-pr`, and the three new `-pr` commands address the `-pr` variants while the existing four keep targeting the plain aliases (hourly included — unattended runs are `-local` semantics by construction). The scheme pins a NEW drift risk the audit must check: an edit to one twin that skips its alias silently diverges every plain-name consumer (commands, the hourly gate, saved approvals address the alias) — guarded by parsed permission-list equality in the surface suites and the same-commit rule in the role-coord contract; the hourly gate's liveness filter enumerates all three board-coord names explicitly (a missed name blinds the gate and lets two board runs collide).
- **2026-10-27 — coord kickoff surfaces invisible to Code Mode.** A cf-77 board run found `worktree_create`/`session_move`/`session_rename` uncallable: the plain coord trio carries no `execute` allow at all, so the base `* * deny` silently stripped the namespace (per the Code Mode routing rule above), and the family's `action: opencode` '*' anchor — which the surface suites splice against and must stay exactly one — names no `<server>_<tool>` action, so it granted nothing by the documented vocabulary. The board trio reached the tools only through its `execute` grant, and even that vanished during a stale service restart (the registry exposed 1 of 8 namespace tools until the server came back). Fixed on all six coord variants: explicit `opencode_worktree_create`/`opencode_worktree_list`/`opencode_session_move`/`opencode_session_rename` allows, plus `execute` added to the plain trio. Same latent gap on `agent-fuser`: its row promises `worktree_list`/`session_move` through the anchor-only form with no `execute` — fixed 2026-10-27 in the date-grant wave (next entry). Same day, widened by user request: every IMPLEMENTER block — standalone `dev`/`dev-local`/`dev-pr`, pipeline `agent-dev-local`/`agent-dev-pr`, `code`, `debug` — carries the workspace-isolation rows (`opencode_worktree_create`/`opencode_worktree_list`/`opencode_session_move`, no `execute`: no deny baseline means the global ask governs — interactive runs approve once, unattended pipeline devs stay blocked from minting what the coordinator owns, and the S3 arms pin the implementer families equal by construction). `tests/standalone-agents/surface.sh` re-pinned: blockdiff's sanctioned SUFFIX grew by the ISOLATE rows, S7's code.md byte-freeze lifted into a presence duty.
- **2026-10-27 — the in-work mark's `$(date +%s%3N)` epoch died on a missing subcommand grant; fuser's hand-back surface was anchor-only; the playwright allows were dead literals.** Three instances of one lesson family — the permission row must name what the runtime actually checks. (1) The kickoff in-work mark embeds the epoch as a command substitution in the `opencode api patch` payload; the shell matcher extracts substitutions and checks the `date` subcommand against the agent's own allow-list, where no `date` rule existed — and the global array's `date *` allow cannot help, because it sits BEFORE the coord family's deny baseline and loses under last-match-wins (array merge order, not fall-through). Every scheduled board run failed the mark at exactly this line. Fixed: all six coord variants carry a `date *` shell allow (the fifth sanctioned shell surface after the SHELL4 quartet), re-pinned the same commit in the coord-inwork cfpins/atpos twins, the gate.sh t17 twins, kickoff-branch splice3/atpos3/synth, and session-origin splice4/atpos4/synth — the atpos forms grew the fifteen-line SHELL5 block, the splice projections strip the date row like the git block and naming rows, cfpins carries the presence duty. (2) The `agent-fuser` latent gap flagged in the previous entry: its contract promised `session_move` into the confirmed base worktree but the file carried only the inert `opencode` '*' anchor — fixed with `execute` + `opencode_worktree_list` + `opencode_session_move`. (3) The hand-managed `.opencode/opencode.jsonc` carried 23 bare `playwright_browser_*` allows that matched nothing — real tool ids carry their server name (`dev-playwright_browser_*` / `global-playwright_browser_*`), the same dead-literal class as `dev_boards*` (the A14 guard applies the spelling check to subagent sources; the hand-managed array is outside its scan, so the sweep caught it by hand). Re-spelled to the two prefix allows; newly covered vs the old list: `browser_emulate_media`, `browser_find`.
- **2026-10-29 — commit ownership moved up one level (cf-76 D7, card #76 note 4).** Unattended pipeline runs had the implementer committing per dev round; the chunk — code + tests + state — now lands as ONE coordinator commit after review approves. `agent-dev-local`/`agent-dev-pr` had their `git add *`/`git commit *` allows replaced by explicit denies (fail-loud parity with the push deny; the 2026-10-27 split entry's "allow" wording above is superseded for the pipeline pair), the coord family keeps its allows and `pipeline-role-coord` names it the pipeline's sole committer. Standalone `dev`/`dev-local`/`dev-pr`/`code`/`debug` still commit their own work — they are user-supervised and no coordinator exists to take the commit — and `agent-dev-pr`'s push grant stays as the delicate-branch-work exception (the `-pr` coordinator normally performs the push since it owns the commits). `tests/standalone-agents/surface.sh` S3 moved from list-equality to the delta-aware pin (the sanctioned pipeline-vs-standalone git-effect delta, D23); `tests/agent-perms/surface.sh` A11 pins the add/commit DENY rows and both halves of the ownership contract. Lesson: commit authority is a permission row like any other — audit any future "who commits" question against the dev-local/dev-pr rows and the role-coord Git section, not against prose summaries.
- **2026-10-29 — the `ls *` ruling: one row moved 12 sources, two matrix tables and five suites (board-tick-cleanup C01).** User ruling "Honestly, it should go on all agents", interpreted as every source carrying a `permissions:` block (22 files): 10 already sat per the shipped convention (the row last in the shell block, after the git rows), 12 gained it — the six coord variants, `agent-dev-local`/`agent-dev-pr`, the standalone `dev`/`dev-local`/`dev-pr` trio, and `agent-board`, whose row sits AFTER its `shell '*'` deny so last-match-wins grants the single read (A16's effective-verdict pin plus a misplaced-row negative control prove the position). The nine stage agents (`0-pipeline`…`7b-docs-dev`) carry no permission block — "all agents" is the permission-bearing set, verified not assumed. Blast radius: the SHELL-literal twins re-pinned in the same commit-set (coord-inwork cfpins/atpos, gate.sh t17, kickoff-branch splice3/atpos3/synth, session-origin splice4/atpos4/synth — the trailing allow admitted as a data-listed TRAILER rung so C03's probe row is an increment, not a rewrite; standalone-agents blockdiff SUFFIX; agent-perms A16 as the carrier arm). Lesson restated with teeth: a permission-block change is only done when its matrix rows moved too — the drift entry and the coord/board-coord/agent-board/dev-local/dev-pr cells are pinned BY the suite, so prose lagging code is now red, not silent.
- **2026-10-29 — coord git posture: broad write under a pinned deny floor (cf-72, owner ruling, card #72).** The card asked to widen coord's git READS (`-C` cross-worktree, `git worktree *`); the owner ordered the stronger shape — "if the coord is responsible for git, it needs broad write options" — so the six coord sources' 13-row allow-list became one `git *` allow + a 51-row deny floor + 16 exception re-allows + the variant push tail absolute last (70 rows `-local`/alias with `git push*` + `git *push*` denies, 75 `-pr` with the T-7 main/force/zero-arg-`-C` denial over the surviving broad allow). The floor IS the security boundary now: advancing `main` needs make-main-HEAD, ref plumbing, merge-INTO-main, a push, or a git alias — every leg pinned, and the whole matrix is PROVEN as ALLOW/DENY verdict cells through `tests/agent-perms/surface.sh`'s own `family.py policy` simulation (never a hand-rolled second matcher), re-embedded as A12's verdict-matrix arms with a tail-strip non-vacuity control. The guard-side mechanics the pin encodes: last-match-wins, the double-space trap (every in-command rule ships as a prefix-form + `git *`-form pair), and plain-scalar resources that all start `git `. Accepted residuals: D27 directory-blindness (`-C` write verbs act on the TARGET worktree's current branch — drift is local-only because the push tail makes it unpublishable); the `git show HEAD:<path>` read-tool asymmetry (documented as known, NOT granted — pre-existing since cf-58); and the `git *push*` substring cost — on `-local`/alias any command TEXT containing `push` denies, so coord commit messages about push work must reword or use a message file whose NAME avoids the token, and `git log --grep push` dies erring safe. STANDING RULE: any future git verb that moves a ref without checkout or plumbing MUST join the floor in the SAME commit — the completeness chain holds only while the floor is maintained; audit "who can move main?" against the chain, not against prose.
- **2026-10-29 — the probe-capability grant, decided by contrast with the origin row (board-tick-cleanup C03 T2, OQ-N1).** The agent-owned live-fire must mint fresh top-level `agent-board-coord` sessions from the ticket worktree, and no existing coord grant can (API pair is `get`/`patch` on the session's own record only). The user-approved shape is ONE purpose-bound row `bash scripts/board-preload-probe.sh *` on all six coord variants (the script wraps the whole launch/readback recipe behind `scripts/board-preload-probe.sh`) — rejected: `opencode api post` widening (third API grant, breaks A12's api containment) and raw `opencode run *` (unbound minting). The spaced literal is load-bearing in reverse: unlike the session-origin row's no-space `sh*` (chosen precisely for its zero-arg call), a spaced matcher never sees a zero-arg command line — so the script refuses zero-arg invocations with a deterministic `PROBE: usage fail` + exit 2 and every sanctioned call carries `all` or leg names. Same-commit duties held again: 6 sources + 6 mirrors, these two matrix cells, the optional SHELL6 rung pre-grown in the four twin suites (coord-inwork cfpins/atpos, gate.sh t17, kickoff splice3/atpos3, session-origin splice4/atpos4 — the row lands between `date *` and the git block), and the absolute contract moved to a new suite, `tests/board-preload-probe/surface.sh` (B1 script shape + fail-loud, B2 one row 12/12 uniform position, B3 effective-allow verdict, B4 this file moves with the rows, B5 containment: no broader mint anywhere).
- **2026-10-30 (merge round) — the two waves met: the coord `ls *` trailer re-seats into cf-72's block form.** Under the retired allow-list the row trailed the git block (C01, 17:00Z); cf-72 (21:25Z) made the push tail the absolute-last shell rows, so the merge moved `ls *` into the admitted scoped-read family after `bash scripts/board-preload-probe.sh *` on all six coord variants — the explicit row kept per the user ruling and the A16 pin, the deny floor untouched. Verdicts proven through the shipped matcher: `ls -a` allow and `bash scripts/board-preload-probe.sh all` allow (no floor/tail row names a non-git verb, so nothing shadows the family rows). The dev-family, standalone and `agent-board` positions are unchanged (cf-72 restructured the coord family only); the SHELL-era suites re-pin against the new coord block shape. AMENDED 2026-10-31: the union round below folded cf-88's ls/pwd surface rows into this family, so the seated order is probe then the cf-88 ls/pwd block, `ls *` deduped to one row serving both pins.
- **2026-10-30 — the cf-88 false-block: denied probes read as a broken environment.** A scheduled board-coord loop run kicked off cleanly (claim, mint, rename, move — all in-contract, all healthy), then a handful of verification probes (`ls`, `pwd`, `echo` compounds, reading `.agents/loops/…` and `.opencode/agents/…`) hit the coord `* * deny` baseline and were misread as the session_move having poisoned the session's permissions; the run abandoned itself and posted that fiction onto the card. Two fixes landed together: (1) GRANT the needed verification surface — all six coord sources gained `ls`/`ls *`/`pwd`/`pwd *` shell rows (bare+spaced pairs: `ls *` misses the bare form, `ls*` would shadow lsof-style tools) plus read allows for `.agents/loops/**` and `.opencode/agents/**`; the atpos/splice ladders re-pinned SHELL5 (fifteen lines) to SHELL9 (twenty-seven) with the rows stripped from the core projection and admitted at most once, whole. (2) The role-coord contract gained the firewall rule: a `permission.rejected` on a probe outside the scoped list means the probe was out of contract — drop it and continue; only a failed in-contract step may drive the blocked/abandon exit. Lesson: the deny baseline answers EVERY unknown command with the same terse rejection — a denial is evidence about the call, never about the environment; and a shell-allow change moves the WANT ladders in coord-inwork i4, gate t17, kickoff-branch m4 and session-origin s4 in the same commit, per the standing "permission block change is only done when its matrix row moved too".
- **2026-10-31 — the cf-88 graft and the union merge (board-tick-cleanup's second merge round).** cf-88 was developed from the pre-series base and grafted onto picked main, so its diff read as a rollback of this ticket's deliverables; on the dev-family, standalone and `agent-board` sources that side equalled the merge base and the three-way merge silently kept our rows — only the six coord sources genuinely conflicted (both waves added shell rows right after `date *`). User-approved resolution = UNION: the coord scoped-read family is now `date *` → `bash scripts/board-preload-probe.sh *` → `ls` → `ls *` → `pwd` → `pwd *` on all six variants — `ls *` deduped to the single row inside cf-88's block, serving both the A16/C01 pin and the bare+spaced pair; cf-88's read allows (`.agents/loops/**`, `.opencode/agents/**`) landed by auto-merge; the `git *` allow + deny floor + exception re-allows + variant push tail stay absolute-last, byte-stable vs the cf-72/cf-88 shape. Family order pinned; the six mirrors regenerate via rulesync (comment-stripped); the SHELL-era twin suites re-pin the union ladder (cf-88's WANT9 plus the probe rung) in the test round.
- **2026-10-31 — the naming surface grew a fifth row (cf-90 C03).** The
  work-complete cleanup step lets the coordinator remove its OWN ticket
  worktree once the content is proven landed in main and move the session
  back to the launch checkout: `opencode_worktree_remove` joins the
  per-tool allows directly after `opencode_worktree_list` (the session
  rows stay last), on all six coord variants plus mirrors, with this file's
  coord/board-coord cells and prose moved in the same commit — the standing
  duty from the 2026-10-26 kickoff-mint entry. Containment is contract text,
  not a row glob: `pipeline-role-coord`'s hard rule scopes the grant to the
  run's own ticket worktree and its own recorded `kickoff.origin_dir` — the
  same posture as the mint/warm/probe rows. The archive-on-no-cards exit
  needed NO new grant: `opencode api patch /api/session/*` was already the
  second session allow — recorded because the planning phase verified it
  rather than assumed it. The pre-cf-90 allow-count wording anywhere in the
  six coord sources or this pair is red by agent-perms A12's stale scan;
  the five-row shape is pinned by A12's naming arm on sources AND mirrors.
- **2026-11-01 — agent-explore joined the six coord rosters (cf-96 C02).**
  The read-only scouting role (the Lifecycle `Exploration` stage) landed the
  full agents-sync checklist in one commit: source + generated mirror, the
  `agent-explore` allow row after `agent-research` on all six coord twins,
  this file's explore matrix row + coord/coord-pr cells + no-git-write
  roster, and the `EXPLORE.md` artifact contract in pipeline-conventions
  (file semantics AND the numbered read order — OQ10 ruled the durable
  artifact over RESULT-only). Posture mirrors research minus `websearch`
  (scouting, not research; a web-research need bubbles via RESULT), with an
  INLINE role contract — no `pipeline-role-explore` skill until the role
  grows (negative-pinned). The 2026-10-21 research-join precedent replayed:
  the roster enumeration arms move with the add — agent-perms A12's roster
  want and A16's permission-bearing source count,
  tests/wekan-mcp/board-context.sh's byte-pinned coord-pr settled row,
  rulesync-surface's c2 board-mirror roster (six→seven).
  The five-role expectations in gate t17 / coord-inwork i4 / session-origin
  s4 are pre-existing cf-90-C06 drift reds, ruled out of this ticket's re-pin
  duty (they belong to their own drift ticket, DECISIONS test-Q2).
- **2026-11-04 — the standalone `code` family joined the coord rosters
  (cf-106 C04, owner ruling OQ-10 "Commits + push on -pr runs").** Six coord
  twins gained a second-implementer row in one position — immediately after the
  class's dev slot: `code` on the plain/`-local` trio, `code-pr` on the `-pr`
  trio. Subagent grants match whole values, so "push is for `-pr` runs" is only
  mechanical as two variants — the dev/dev-pr precedent replayed.
  `.rulesync/subagents/code-pr.md` is new: a twin of `code` differing only in
  `name:`/`description:` and the git tail — `git push*` allow closed by the
  shipped `agent-dev-pr` main/force deny floor sitting AFTER it. `code` gained
  `git add*`/`git commit*` and the non-main branch verbs (ask→allow) under a
  main-advancing deny floor mirroring the coord family's shape (2026-11-04
  correction, read through the shipped matcher: NOT the same shape — this floor
  is narrower, omitting the `-c`/`-C` branch rows and the broad
  `git * --force*` rows, so on `main` `branch -B`/`--move` answer allow on both
  families while `-c`/`-C` answer allow only on `code`/`code-pr` — the coord
  floor denies those two; the `code` row above is the enumeration of record, and
  prose must not claim a wider floor than the rows deliver), and its
  `git push*` row deliberately stays `ask`: an interactive human stays the only
  push authorizer while no unattended run gets one. THE MATCHER LESSON: the
  shipped `agent-dev-pr` tail writes its force denies only in the prefix form
  (`git push * --force*`), and the matcher anchors at the command start — a
  `-C <path>`-prefixed force push slips past it (it answers `ask`, never allow,
  so the invariant held while the cell did not). The twin therefore carries the
  `git *`-prefixed twins too; audit every future push tail against a `-C`
  command, not only the bare form. What did NOT move, by the same owner's
  OQ-11 ruling: no validation-battery shell allow anywhere, the `shell '*'` →
  `ask` baseline stays as it is, OpenChamber's `permissionAutoAccept` stays the
  interim and ledger L1 stays open. The consequence is contract text now
  (`pipeline-role-coord`'s Git/validation passage): unattended `ask` behaves as
  deny, so chunk validations run interactively, in a role that already carries
  the row, or by the owner, and a chunk reports `not-run` instead of claiming a
  pass. Same-commit duties, all pinned: `pipeline-push-pr`'s Applies-to gained
  `code-pr`; `pipeline-role-coord` states the dev-first preference, the escape
  hatch with its DECISIONS record, the sole-committer rule over the second
  implementer, and the ask-as-deny consequence; the coord/coord-pr subagent
  cells and the Standalone-agents `code`/`code-pr` rows moved here. Guards:
  agent-perms A12 (roster + position), A17 (both verdict matrices through the
  shipped matcher, sources and mirrors, with a fabricated push-allow and a
  flipped-tail control), A18 (every `agent-*` source AND mirror answers
  `question` allow), A19 (zero battery allows, plus the global array's leading
  universal default), standalone-agents S7/S10/S11, pipeline-push-pr P3/P10,
  rulesync-surface c2/c24. The audit checklist above ran with the change: every
  resource in the touched blocks resolves against the current layout, and
  `.opencode/opencode.jsonc` still LEADS its permissions array with
  `{action:"*",resource:"*",effect:"ask"}`. `role-code` moved in the same
  commit (the duty above): its no-pipeline-context clause is now qualified —
  user-handed ticket folders and chunk ids still redirect to `dev`, but a
  coordinator launch under the second-implementer grant implements the
  chunk, never loading `pipeline-conventions` or a `pipeline-role-*`
  contract itself, and `/pipeline-push-pr` is the one `pipeline-*` skill the
  `code-pr` twin loads as its push authority. Two operational facts the git
  blocks now state where agents read them: the `git *`-prefixed deny twins
  match the substring `push` inside paths and commit messages (`git commit
  -m "fix push to main"` ⇒ deny), so the word stays out of git strings on a
  ticket branch — the same friction the coord cells carry; and the
  deliberate asymmetry that `git -C <path> push origin feature-x` resolves
  `ask` on `code-pr` (byte-parity with shipped `agent-dev-pr`, which has no
  `git * push*` allow) while the force/main `-C` forms deny through the
  twins — do not close that gap with an allow.
- **2026-11-11 — the plans-root deliverable sweep (friction round, chunk C07).** The
  dev family's `edit .agents/plans/**` deny protects ticket bookkeeping but
  swept in the plans-ROOT dated deliverables (`yyyy-mm-dd-<type>-<slug>.md`):
  C01's runbook corrections needed a disclosed shell-channel write. The
  proposed `edit .agents/plans/*-*.md` allow is fatal twice under the shipped
  matcher — placed before the blanket deny it is dead code; placed after it,
  `*` crossing `/` matches every per-ticket plan-of-record too (same dated
  name at depth 2 — the matcher is depth-blind and no positive pattern
  separates root from subtree by name). Rejected. The fix is the depth-2 deny
  `.agents/plans/*/*` — whole-value flat matching makes it mean "at least one
  `/` after `.agents/plans/`", so per-ticket folders and `templates/` stay
  denied while depth-1 deliverables fall through to the broad `edit * allow`.
  Seven dev-family sources + seven mirrors (the deploy pair included — t2 of
  tests/agent-dev-deploy pins it byte-equal to its baseline) plus this file's
  line-6 matcher fact and the dev-local/dev-pr/dev-deploy cells moved in one
  commit, pinned by this ticket's t7 surface arm and the byte-exact
  DEV_DEPLOY_SETTLED re-pin in tests/wekan-mcp/board-context.sh. Matcher
  lesson: verify what the shipped binary actually does before reasoning about
  patterns — `*` matches ANY character INCLUDING `/` (`**` ≡ `*`, no
  segment-scoped wildcard; binary-extracted v2.2.6, corroborated by the docs
  and upstream #2900), and ride the repo's fnmatch simulators for verdict
  tests, never a hand-rolled second matcher. Dependency guard: if upstream
  ever ships segment-scoped globs, `*/*` silently narrows to exactly-2
  segments and depth-3+ bookkeeping falls through to allow — t7's deny arms
  make that regression LOUD. Lesson restated with the verification teeth: a
  permission-block change is only done when its matrix rows moved AND its
  effective verdicts are proven.
- **2026-11-19 — the coord-family surface widening (cf-126 C02).** The six
  coord variants moved to the shape C01 shipped on `agent-board-dispatch`:
  the six enumerated context read rows became ONE `read *` allow with the
  `*.env`/`*.env.*` denies riding AFTER it (D12/OQ8 — last-match-wins makes
  the position the whole game; `.opencode/opencode.jsonc` and the rest of
  the repo context are now coord-readable, the owner's ".agents, .opencode,
  and others" ask), the own-session API family grew the two
  `opencode api post` creation rows beside get/patch (D11/OQ6 — the
  dispatcher's card-spawn day job and human-arranged successor swaps spawn
  sessions through them; compaction re-grounds in-session (C07); every new
  row lands BEFORE the git block so the push tail stays absolute-last), and the
  six global- fleet rows joined near the top of the block (D13/OQ9, verbatim
  hyphen spellings; `admin-global-*` stays denied by the baseline, no rows
  added). The coord and board-coord matrix cells moved with the rows, per
  the standing duty. Two doc gaps were PINNED, not missed, at round 1: t4 in
  tests/wekan-mcp/board-context.sh byte-froze the coord-local row (its MCP
  cell still read `none`) and t4's admitted-row-additions set predated the
  dispatcher, so `agent-board-dispatch` had no table row yet — the
  MCP-allow-list prose carried its truth meanwhile. AMENDED 2026-11-19
  (fix-matrix round): the test-repair-3 wave widened t4's admissions into a
  per-cell schema (marker set global- / read * / api post, additive or
  reference carry, era-gated dispatch obligation) — this pair then landed
  the dispatch matcher row and the four widened coord-family carries, so the
  gaps above are CLOSED and t4's dispatch leg stands as the same-commit
  guard from here on. Lesson restated twice over: a freeze is recorded,
  never broken — and when the freeze is re-pinned, the doc debt it parked
  is the next wave's same-commit duty.
- **2026-11-29 — the matrix follows the roster (cf-140 C17 text round,
  DECISIONS 2026-11-29).** Q-B (owner ruling 2026-11-23) retired
  `agent-board-dispatch` — agent and loop file both deleted at C17 — yet the
  matrix still carried it as a present-tense role row: a deleted agent named
  by a live enumeration, and the live scheduled walker named by nothing. The
  row is DELETED here (not stubbed: the retirement narration lives in the
  dated entries, not in the live matrix) and the `agent-card-reconcile` row
  landed in its place, mirrored from A22's pinned grant contract: deny-all +
  the D12 `read *` order, the own-session API family grown by the C10
  breach/resume trio, the narrow `dev-boards*` as a board-WRITE surface
  bounded by the boards Reconcile section, no global- fleet rows, no git
  rows, `subagent *` deny (spawns are TOP-LEVEL sessions through the API
  rows). The coord-cell, role-matrix and MCP-allow-list membership tails
  that named the dispatcher were reworded to the coord family and the
  reconciler truth. This also settles the row-debt trail the 2026-11-19
  entry opened ("`agent-board-dispatch` had no table row yet") and the
  fix-matrix round closed with the dispatch matcher: the matcher era ended
  with the agent, and from here the matrix names exactly the fleet that
  ships.
- **2026-12-04 — the owner gives add/commit back to `agent-dev-pr` (cf-76 D7
  repealed on the `-pr` lane).** A repair session launched as `agent-dev-pr`
  died on the very deny rows cf-76 D7 had installed, and the owner ruled the
  `-pr` implementer "is supposed to work with git and PRs": `git add *`/
  `git commit *` moved deny→allow in the `agent-dev-pr` source (the comment
  block above the rows carries the ruling), and the generated twin rode
  `rulesync generate --features subagents` with the 35-file `name:`-line
  churn of the unpinned generator (43.20.0 strips `name:` the committed
  output carries) reverted — only the intended mirror diff kept.
  `agent-dev-local` and the alias KEEP the cf-76 D7 deny (the coordinator
  stays sole committer on `-local`/alias runs), and the DEFINITION-ONLY
  deploy pair keeps all-git-denied (no extension of the ruling without a new
  one). Same-commit mirrors moved: the dev-pr row of the matrix above, the
  `pipeline-role-dev` commit rule (now variant-aware: `-pr` commits its
  chunk's implementation + tests, never the bookkeeping, hash in RESULT),
  the `pipeline-role-coord` Git section (sole-committer, second-implementer,
  push-ride sentences), and the `.rulesync/rules/overview.md` implementer
  sentence with its `AGENTS.md` regeneration. Owing to the test lane
  (`tests/**` is closed to this writer): `tests/agent-perms/surface.sh` A11
  (pins the add/commit DENY rows — re-arm to per-variant effects: deny on
  `-local`, allow on `-pr`) and `tests/standalone-agents/surface.sh` S3/D23
  (the sanctioned pipeline-vs-standalone delta now covers only the `-local`
  pair; the `-pr` pair and standalone `dev-pr` are equal on add/commit/push
  effects). Lesson: cf-76 D7's "variant-independent commit policy" was a
  policy, not an invariant — a ruling can split it, and the split is only
  real when A11/S3 move with it.
- **2026-12-07 — the `-pr` deploy fixer commits, and two rows make the working
  Forgejo credential usable (cf-178 rulings 9 and 10, narrowed by OQ-22).**
  Ruling 9 extends the 2026-12-04 repeal one variant further: `agent-dev-deploy-pr`
  flips `git add *`/`git commit *` deny→allow in the same positions, so its parsed
  list equals `agent-dev-pr`'s modulo the two documented directional deltas
  (`opencode_worktree_remove` deploy-side, the `.rulesync/subagents/**` edit grant
  dev-side) — the equality `tests/agent-dev-deploy` t2 already demands. The plain
  `agent-dev-deploy` KEEPS the deny pair: it never pushes, so its coordinator is
  still its only committer, and that asymmetry is the shipped shape, not a twin
  that drifted. Ruling 10 is a row repair, not a capability:
  `curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*`
  and `git credential fill*`, appended to exactly the five push-capable sources
  (`agent-coord-pr`, `agent-board-coord-pr`, `agent-dev-pr`,
  `agent-dev-deploy-pr`, `code-pr`) and their mirrors, each AFTER that file's
  blocking baseline (the coord twins' `action:'*'` deny, the others' `shell '*'`
  ask — last match wins makes an allow above them dead code) and BEFORE the git
  floor, which stays the last git rows. What those rows pin is a command prefix,
  one host and one repo path inside a glob; what they cannot pin is flags, a
  second URL later in the string, or what a pipe does with the output — measured
  through the shipped last-match model, `curl -k <pinned>`, `<pinned> <other-URL>`
  and `<pinned> | sh` all answer allow, so "one host, one repo, no admin route,
  no `-k`" is the rule a run follows and review enforces, not a property of the
  row (D56's follow-up card carries the row shapes that could make it one). No
  `scripts/**` wrapper (OQ-22: "they just need the agent privs fixed to be
  usable"); the alias/`-local`/plain files and the standalone `dev-pr` gain
  nothing. Two consequences of string matching the contract now states out loud:
  a push option whose value contains the literal `main` is command text, so the
  documented create route carries no `-o base=` and rides `git push*main*`'s
  floor rather than tripping it; and `/api/v1/version` / `/api/v1/user` sit
  outside the admitted prefix, so the credential-validity probe is an owner act
  and the agent-runnable check is the pinned repo endpoint, trailing slash
  included. Closed four commits later in the test lane — `4dcb78596` (A11, A12,
  A17, S3), `edab95d01` (gate t17, coord-inwork i4), `e62bacede` (these matrix
  movers admitted, P4's token ban), `cac6491c6` (c24's hollow-copy control) — so
  none of them is outstanding work any more; `agent-perms` runs 24 ok and
  `standalone-agents` 12 ok at HEAD. Grant-design note for the owner, recorded
  and NOT built on: the matcher resolves a whole command string against a
  resource glob, so a string that begins with an allowed verb and pipes into a
  denied one (`git status | <verb>`) reads as allowed — `git *` on the coord
  twins makes that a real smuggle route, and no row added here depends on it.
- **2026-12-11 — AD-194: the kickoff create row is inert; the contract names
  the git fallback (cf-251 C01, owner ruling OQ-1 option (b)).**
  `tools.opencode.worktree_create` is absent from every tool catalog this
  build exposes — the coord's kickoff measurement, confirmed twice more in
  EXPLORE §1.1 — so the `opencode_worktree_create` allow on all six coord
  variants is a documented INERT pre-grant (the same sanctioned treatment
  the `pipeline_*` rows carry): the rows stay, the family comments now
  annotate the fact, and no permission row moved anywhere. The sanctioned
  mint route is named in `pipeline-kickoff`'s Worktree bullet — try
  `worktree_create`; where the verb is absent, `git worktree add --detach
  <worktrees-dir>/<slug> HEAD` feeds the same `scripts/kickoff-mint-branch.sh`
  mint (the script already carries commits made while detached onto the
  branch, proven at this ticket's kickoff), warm and `session_move`
  unchanged — and the shipped git floor already permits that command (its
  only worktree deny pins `git worktree add … main*`), so option (a),
  granting the native verb, was not executable: no catalog exposes it.
  `pipeline-role-coord` step 0 and the `boards` Stage map Kickoff row cite
  the route without restating mechanics; the coord and board-coord cells
  above moved with the comments in the same commit (the standing duty).
  The generated mirrors carry the rows but never frontmatter comments —
  `rulesync generate` re-serializes the frontmatter and drops comments
  (verified 2026-12-11: a comment-bearing source passes `generate --check`
  against a comment-free mirror) — so the inert annotation is source-side
  by construction.
- **2026-12-12 — AD-251 C03: the coord family grows a seventh MCP row, `readonly-forgejo*`
  (cf-251 Items 2+3).** One allow row on all six coord
  variants plus mirrors, riding directly after the six global- fleet rows and
  before the `opencode` anchor (family grants ride together; the load-bearing
  git push tail stays last), giving the coords the prod-forge PR/CI/workflow
  reads the `-pr` end-of-run shape runs on (the 2026-12-12 AD-254 Q1 re-ruling
  widened that release from the checked stage to every `-pr` run) — the one step the "coord
  never touches the cluster" line moves, and it moves exactly as far as Item 3
  requires: the row reads the Forgejo HTTP API through the infra ingress, never
  cluster state. No other frontmatter moved: the 13 wildcard-prefix roles'
  `readonly*`/`dev*` allows and `admin*` deny already cover
  `readonly-forgejo`/`dev-forgejo` and deny `admin-forgejo` by leading segment
  (EXPLORE §2.1, re-proven as verdict cells by `tests/services/forgejo-mcp.sh`
  t11), the coords deliberately carry NO dev-forge row (least privilege — the
  Deployment check reads only the prod forge, the way `dev-boards*` stays
  board-trio-only), and NO agent anywhere carries a write-tier forge row — the
  admin tier stays owner-gated (client entry `disabled: true`, no ingress
  route, the `admin*` deny baselines plus the AGENTS.md confirmation gate).
  No `protocol` key ships on any client entry: the OQ-2 ruling fixed ToolHive
  #6684 fleet-side with the C02 operator bump, voiding the legacy-envelope
  workaround before it could ship. Same-commit duties held (the standing
  drift law): 6 sources + 6 mirrors, the AGENTS.md MCP table (three rows +
  the hivetools-rides note, via the rules source), this file's coord family
  cells + MCP allow-lists paragraph + this entry, and
  `.opencode/opencode.jsonc` (hand-managed, insertion-only — the existing
  entries are byte-untouched, the wuulf s8 regression leg's pin stays whole).
- **2026-12-12 — AD-251 C05: the prod-forge write tier renames to the tier-less
  `global-forgejo` and rides the shared ingress (owner directive, mid-Deployment
  HITL).** Zero permission rows moved anywhere — that is the ruling — and the
  rename lands on the surfaces only: client entry + hivetools key (MCPServer
  object `mcp-global-forgejo`, ingress path `/global-forgejo`, netpol file and
  object renamed with the selector `toolhive-name=mcp-global-forgejo` plus the
  Traefik-plane `kube-system` from-leg the published route makes load-bearing,
  live-probed on the infra cluster the same day), while the secret slots stay
  byte-identical (the server/secret naming split, DECISIONS 2026-12-12 — token
  identity is the PAT's scopes, not the k8s object spelling). Measured correction
  to the ruling's premise wording (intent untouched): the coord family's cf-126
  grants are SEVEN per-server name globs, not a `global*` family prefix, so they
  match no `global-forgejo` tool id — the six coord variants answer DENY on the
  write tier by the baseline (t11 cell), and their PR writes stay on the
  ratified pinned-curl transport. The 13 wildcard-prefix roles reach it through
  their existing `global*` family allow (verdict ALLOW, match row asserted by
  t11), the `admin*` deny row stays as posture though no admin-prefixed server
  remains, and the standalone no-row agents fall through to ASK. Same-commit
  duties held (the standing drift law): rules source + regenerated AGENTS.md
  (intro pair, table row, hivetools-rides note, wildcard reach clause), this
  file's MCP allow-lists paragraph + this entry, `.opencode/opencode.jsonc`
  (hand-managed), and no `.rulesync/subagents/**` file — the mirrors therefore
  carry no byte change and the coord fleet block stays exactly seven rows.
  Name hygiene: the one retired-spelling mention left in this file is the
  earlier 2026-12-12 C03 entry's wording, kept as dated append-only history;
  no live paragraph or table row names the retired tier.
- **2026-12-12 — cf-197 addendum (owner directive): the prod-forge WRITE tier joins
  the coord family — `global-forgejo*` per-server allow rows on all four coord
  variants plus mirrors, riding directly after the `readonly-forgejo*` sibling
  inside the fleet block (eight explicit rows now; the load-bearing git push tail
  stays LAST, never reordered).** The Deployment end state needs the PR-creation
  and branch-hand-off surface from the coord itself (`pipeline-push-pr` owns the
  create call — the rows make the MCP route reachable for it). The real boundary
  is the mounted PAT's write scopes plus the NetworkPolicy belt (platform
  doctrine), not the agent layer; the client entry stays credential-free like
  the rest of the fleet. `agent-card-reconcile` and `agent-board` carry no forge
  row at all — no PR duty, least privilege unchanged. Same-commit duties held
  (the standing drift law): 4 sources + 4 mirrors, the AGENTS.md privilege
  paragraph + MCP table row (via the rules source), the coord-family cells and
  the MCP allow-lists paragraph in this file, and this entry. The C03/C05
  sentences "the write tier is granted to NO agent anywhere" / "fleet block
  stays exactly seven rows" are dated history above; the live text now says
  EIGHT rows, write tier included for the coord family only.
- **2026-12-12 — cf-254 C01 (AD-254 item 2): the reconciler gains its SECOND
  scoped edit allow, `.agents/plans/**/HANDOFF*.md`.** The scheduled walk had
  become a document courier with no file surface: on 2026-12-12 two long-form
  documents (a ~41 KB runbook, a ~30 KB guide) reached the coordinators only
  because the reconciler pasted them onto a card and spawned `-pr` coords to
  transcribe them — a whole spawn spent on one file write, and a card description
  doing a container's job. Owner ruling Q3 adopted the shape: ONE allow row,
  `edit` / `.agents/plans/**/HANDOFF*.md` / allow, spliced after the `edit *`
  catch-all beside the cf-196 rules row (a before-deny allow is swallowed —
  cf-196 D18), `subagent *` and every other row untouched. The reach is read from
  the matcher, not from the pattern's looks: the shipped matcher is flat and `*`
  spans `/`, so the bound is the `.agents/plans/` prefix plus the `HANDOFF*.md`
  tail, and a "tighter-looking" `.agents/plans/*/HANDOFF*.md` would change
  literal-segment counting and nothing else. Folder creation needed no verb —
  `edit` covers `write` and the file tools create parent dirs, proved against the
  coord family's `edit .agents/plans/**/CARD*.yaml` row, which is what let a coord
  create this ticket's `CARD.yaml`. Belt: the cf-196 C02 boundary arm stays and
  now keeps its deny verdict on `…/STATE.json`, `.agents/notes/evil.md`,
  `charts/other/x.md`, `scripts/y.sh` and `.rulesync/**`, so a later pattern that
  silently widens the grant reads red (AD-194 D2: never general repo write).
  Same-commit duties held (the standing drift law): source + mirror, the
  reconciler's matrix cell above, the boards Reconcile section's long-form handoff
  subsection (the process authority — the agent body carries posture only, and its
  "you write no files" sentence died with the grant), and the suite re-pins
  `tests/card-reconcile` r1, `tests/cf197-permissions-audit` t34,
  `tests/agent-perms` A22, `tests/agent-narratives` N13,
  `tests/cf178-reconcile` K7 (26→27-row baseline, new row at index 25).
- **2026-12-15 — AD-272: the reconciler gains its first forge row, the
  `readonly-forgejo*` prod-forge READ tier.** The scheduled walk had no forge
  surface: verifying a spawned run's PR/merge state needed a webfetch (denied
  to the role) and no git/api row existed, so the reconciler could only infer
  what the forge said. The card granted the read tier as ONE allow row,
  `readonly-forgejo*` / `*` / allow, spliced directly after the `dev-boards*`
  row (MCP grants ride together; the engine-verb block and shell tail stay
  untouched), hyphen spelling verbatim. Scope bounds held: the write tier
  (`global-forgejo*`) stays absent, no shell widening, no new pipeline verbs,
  no other agent touched. Same-commit duties held (the standing drift law):
  source + mirror, the reconciler's matrix cell above, the MCP allow-lists
  paragraph, the rules source's reach prose + MCP table row (regenerated
  AGENTS.md), and the suite re-pins `tests/cf178-reconcile` K7 (27→28-row
  baseline, new row after dev-boards*) and `tests/services/forgejo-mcp` t11
  (drops `agent-card-reconcile` from the dev-boards-only BOARDS_ONLY arm —
  `agent-board` keeps it; the `global-forgejo` census still guards the write
  tier).
- **2026-12-17 — AD-296 C02: the standalone family collapsed 8→4.** The
  eight sources `ask`, `code`, `code-pr`, `debug`, `dev-local`, `dev-pr`,
  `planner`, `review` became four: `planner` (folds ask's
  recommendations-never-changes posture), `dev` (folds `code`'s git-write
  census + the `dev-local`/`dev-pr` implementer block + debug's method —
  debugging is a MODE of `dev`, not an agent), `review` (review-record write
  at ask), `admin` (dev's block with the ONE sanctioned delta: the `admin*`
  tier row at the ask-posture; never the coords' second-implementer slot,
  owner ruling Q3). Push sits at ask on `dev`/`admin` (Q3) — no standalone
  push-allow row exists any more, and the canonical never-advance-main floor
  closes the `-B`/`-C`/`-c`/`--move`-on-main gap the retired `code` floor
  left open (read through the matcher 2026-11-04, re-closed here).
  Role skills: `role-ask`/`role-code`/`role-debug` deleted; `role-planner`,
  `role-dev`, `role-review` folded; `role-admin` added. The machine-local
  SDLC removal is an owner-executed runbook in the ticket folder (RECORD-ONLY
  pattern — no agent edits `~/.config/opencode/opencode.json`). The
  coord-family second-implementer roster half of the rename (`code`/`code-pr`
  → `dev`) is C03's; the coord sources still name the retired pair until it
  lands. Same-commit duties held (the standing drift law): 6 sources deleted
  + 2 added + 2 rewritten, mirrors via `rulesync generate` (deletes ride
  `delete: true`), the Standalone-agents matrix rows above, and the suite
  re-pins: `tests/standalone-agents` S1-S11 (rewritten), `tests/agent-perms`
  A16/A17, `tests/cf197-permissions-audit` t28,
  `tests/agent-board-coord/rulesync-surface.sh` c24,
  `tests/agent-narratives` N1/N5/N10, `tests/wekan-mcp/board-context.sh` t6,
  plus the held re-pins (`pipeline-push-pr` P10, `kickoff-branch`,
  `session-origin`, `handoff`, `coord-inwork`, `dispatcher`,
  `cf178-pr-lane`, `cf178-model-routes`).
- **2026-12-17 — AD-296 C03: the pipeline implementer/deployer collapsed 4→2.**
  `agent-dev-local`, `agent-dev-pr`, `agent-dev-deploy` and
  `agent-dev-deploy-pr` became `agent-dev` (add/commit ALLOW — the launch
  message carries the commit-or-not instruction, owner ruling Q4 — and NO
  `git push` row at all: Q4's "NO push" is the row's absence) and
  `agent-deploy` (dev's block plus the push tail: the Forgejo PR transport
  pair, `git push*` allow, plain force denies, the `--force-with-lease`
  allow, and the main/dev denies ORDERED AFTER the force allow so the force
  grant is inexpressible against main/dev — the row order is the amended
  AGENTS.md force-push rule's ticket-branch exception, Q5; plus
  `opencode_worktree_remove`). The dev/deploy family has no twin pair any
  more; the coord family's twin law is untouched, and the coord rosters now
  name `agent-dev` + `dev` (second implementer, Q3) + `agent-deploy` for
  every variant. Role skills folded to one contract each
  (`pipeline-role-dev`, `pipeline-role-deploy`); the drift-history bullets
  above stay as dated history. Same-commit duties held: 4 sources deleted +
  2 added, the four coord sources' rosters moved in the same commit,
  mirrors via `rulesync generate` (deletes ride `delete: true`), the
  matrix rows above, the `boards` Stage map rows, and the suite re-pins
  (C03 tail): `tests/agent-deploy` (the rewritten t1-t8 suite),
  `tests/agent-perms` A2/A11/A12/A13, `tests/cf178-pr-lane`,
  `tests/cf251-pr-endstate`, `tests/feat-step10-deploy-watch`,
  `tests/coord-inwork`, `tests/agent-board-coord`, `tests/agent-narratives`,
  `tests/pipeline-push-pr`, `tests/cf178-model-routes`, `tests/multi-repo`,
  `tests/cf194`, `tests/cf106-noop`, `tests/handoff`, `tests/boards-deps`,
  `tests/agent-explore`, `tests/services/forgejo-mcp`.
- **2026-12-17 — AD-296 C07: the role-skill firewall went role-scoped.** The blanket
  coord-only deny (`pipeline-role-{plan,research,test,dev,review}` on the four coord
  sources) was replaced by the role-scoped shape above: every `agent-*` source now
  denies each `pipeline-role-*` contract that is not its own (seven rows each, eight
  for the three contract-less agents), no wildcard deny anywhere, and the four coords
  gained the missing `pipeline-role-fuser` row (the role set grew to eight with the
  deploy/fuser contracts while the coord deny list stayed at six). The trailer law and
  the model-read law moved to `pipeline-conventions` (Committers' laws section) as
  their single homes, cited by `pipeline-role-{dev,test,review,deploy,coord}` and the
  six pipeline committer bodies. The canonical never-advance-main floor (K(a)) is
  DESIGNED-RED pending a test-side repair: `tests/agent-perms` A25 demands one
  byte-identical git-deny block across every git-carrying carrier, but A12's `gitrows`
  pins coord-local (GIT_SHARED+TAIL_LOCAL) and coord-pr (+TAIL_PR) to different exact
  sequences, A11 pins agent-dev's git rows to reads+add/commit with "no undeclared
  extra git rows", and A17 pins dev/admin push-at-ask — the three pins cannot all hold
  under one block, and A25's CANON token `push*main*` is unsatisfiable as written (its
  matcher requires a resource starting with `push`, impossible under the `git ` prefix
  filter). The floor lands in the follow-up dev round after the test session re-pins
  A11/A12/A17 to the canonical block and fixes the CANON matcher; no permission row
  moved for it in this entry.
- **2026-12-17 — AD-296 C07: the canonical never-advance-main floor LANDED (K(a) gap
  closure).** After the test session's three re-pin rounds made the pins mutually
  consistent (A25 `CANONICAL_FLOOR` == `GIT_SHARED` denies == `DEV_SUFFIX[agentdev]`,
  the last derived rather than re-enumerated; cf197 t36 switched to the same
  ordered-subsequence containment A25 uses), the ONE 63-row deny block landed
  byte-for-byte on all sixteen git-carrying sources (census from the directory: every
  source except `agent-board` and `agent-card-reconcile`) — closing the admitted
  `code.md:96-97` `-B`/`-C`/`-c`/`--move`-on-main gap. Placement per carrier class:
  the four coords carry it between the `git *` allow and the 16 exception re-allows
  with the class push tail absolute-last (the TAIL_LOCAL/TAIL_PR split is the
  sanctioned -pr delta AFTER the shared block — the twin law survives); `agent-dev`
  carries it after add/commit with no push row (Q4's absence posture); `dev`/`admin`
  append it over their legacy deny extras (push stays at ask, Q3); `agent-deploy`
  carries it BEFORE the Q5 force-with-lease allow so last-match-wins keeps the grant
  inexpressible against main/dev; the read-only carriers take the same deny-only
  block (`planner` says so in one comment — denies add no capability). C10/C12 re-use
  these 63 bytes verbatim. Same-commit duties held (the standing drift law): 16
  sources + mirrors via `rulesync generate`, the matrix floor-parity row above, the
  overview.md one-sentence law, and the suites re-pinned by the test session
  (`tests/agent-perms` A11/A12/A25, `tests/cf197-permissions-audit` t36).
- **2026-12-18 — AD-351 C01: the reconciler's session-override leg is an ACTION
  of the reconcile verb, not a permission row (batched-round ruling Q1 = (a)).**
  The owner's ask: the scheduled reconciler must be able to override a card's
  tracked ("lead") session row. Ruled mechanism (a): a new `re-point` action of
  `pipeline_reconcile_state` re-points the row's `sessionID` with supersession
  forensics (`supersededSessionID`/`supersededSetId`/`supersededAt`), never a
  status word and never a fifth `pipeline_*` verb — the four-tool inventory
  (g5) and the reconciler's 28-row grant baseline (cf178-reconcile K7) stay
  frozen, because the reconciler already holds `pipeline_reconcile_state`.
  Rejected alternative (b): granting `pipeline_claim` — it would have inverted
  the never-claims law ("the registered holder stays the working session"),
  moved four doctrine texts AND re-pinned K7 28→29; it stays rejected as
  recorded. Same-commit duties held (the standing drift law): the plugin legs
  (`registry.ts` `repointRun` + verb schema, `reconcile.ts` dispatch), the
  boards Reconcile section (never-claims paragraph + Creation-roster verbs +
  Transport write-legs line), the rules source's Pipeline-worker-iterations
  sentence (+ regenerated AGENTS.md), the reconciler's matrix cell above +
  this entry, the agent source body/comment (+ regenerated twin), and the
  g-suite's new g19/g20 arms (test session, designed red until this landed).
- **2026-12-18 — AD-351 C03: agent-board gains the spawn surface (batched-round
  rulings Q4/Q5/Q6/Q7/Q8).** The intake assistant's authority package: two
  session-creation shell post rows (`opencode api post /api/session*` +
  `opencode api post /api/session/*`, the reconciler's spawn-contract spelling)
  after the shell catch-all, plus the read-only `pipeline_status` engine-verb
  row after the `dev-boards*` row — NEVER `pipeline_claim`/`pipeline_release`
  (never-claims intact: the coord it spawns registers its own run). No git rows
  ride it, so agent-board stays outside the canonical-floor census (A25
  unaffected). Same-commit duties held (the standing drift law): the agent
  source's frontmatter rows + body duties (+ regenerated twin), the boards
  skill's Board facts label bullet / Tick state only / Intake assistant
  sections, the overview.md agent-board bullet (+ regenerated AGENTS.md), this
  file's matrix cell above + this entry, and the pin suites the test session
  moved (`tests/agent-board` B1 re-pin + B7 needle + B9-B11; `tests/wekan-mcp`
  t1 census + `tests/agent-narratives` N7 era-exemption + `tests/agent-perms`
  A15 board-role era-exemption — the round-1/2 stale-pin repairs, all designed
  red until this landed).
