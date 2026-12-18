# EXPLORE.md — ad-310-chore-deploy-coord-handoff

Multi-scout shape: one file, one section per ask (`pipeline-conventions`, Plan folders — the EXPLORE.md bullet). All paths are relative to the worktree root `/home/coder/SpencersLab/.agents/worktrees/ad-310-chore-deploy-coord-handoff`. Scout run for card AD-310: ground the three doctrine homes + the session-API prompt route + parent-id propagation for the deploy watcher's message-based hand-back.

## Ask 1 — Where the deploy watcher's hand-back contract is written

### `.rulesync/skills/pipeline-role-deploy/SKILL.md` — EXISTS (51 lines)

- Route-back sentence (loop step 5, line 30): "**When step 2 cannot name the options, route back — never guess.** … Return `status: NEEDS_INFO` to the coordinator with an explicit research ask — what must be researched, which surfaces answer it … The coordinator owns the research round (`pipeline-role-coord`'s Research section runs `agent-research` into the ticket's `RESEARCH.md`) and re-launches or continues you with the findings".
- Hand-back contract (## Hand-back, line 34): "Hand back to the coordinator when the deployment is healthy — or when you reach roughly 90% of your context — whichever comes first, at hand-back with a RESULT block per `pipeline-conventions` (`status: DONE` when satisfied, `status: NEEDS_INFO` naming what still blocks)." — RESULT-text-only today; no messaging sentence anywhere in the file.
- Hard rules (line 51): "Escalate via `NEEDS_INFO` or open_questions to the coordinator; deep research stays the coordinator's route to `agent-research`. An unclear fix is that rule's named case — the loop's step-5 route-back — and never a licence to guess."
- Watcher shape (## The watch-and-report duty, line 18): "…then hand back verified-complete… hand back 'PR open, merge human-owned'… After your hand-back the COORDINATOR does NOT auto-end: it stays alive for follow-up work".
- Catch-up duty (line 42): "A reconcile conflict prompt is this duty's other trigger (AD-296 C13): the coordinator launches you with the branch, its base and the conflict read named".

### `.rulesync/skills/pipeline-role-coord/SKILL.md` — step 10 and neighbors

- Step 10 `-pr` bullet (line 32): "**`-pr` → launch the deploy watcher** — the single deploy surface on this lane (Q1 ABSORB: step 8b does not fire on `-pr`): launch `agent-deploy` after the step-9 report, on the code tier per `pipeline-models`, passing the feature-folder path; its contract is `pipeline-role-deploy`'s watch-and-report duty … When a reconcile conflict prompt arrives (the `boards` Reconcile loop's conflict watch — the tracked row's `merge_state` read `conflict` against the branch's base), launch `agent-deploy` for the catch-up — the same launch shape, a different reason … After the watcher's hand-back the COORD does NOT auto-end …". No "routes back to the coordinator" wording lives in step 10 itself; the route-back wording lives in step 8b (line 29): "When the fixer instead comes back `NEEDS_INFO` because its diagnostics could not name a fix with two or three real options, that is the route-back, not a failure: run one `agent-research` round on the ask it names (the Research section below), then re-launch or continue the same fixer with the findings".
- Roster row (line 96): "| `agent-deploy` | the push tail and deploy watcher (ticket branch, never main/dev) | push + deploy surfaces |".

### `.rulesync/skills/boards/SKILL.md`

- Reconcile loop deploy-followup paragraph (line 267): "The deploy follow-up (coord launches everywhere, Q1 ruling): the reconciler spawns no deploy session — when a spawned coord's run reaches its step-9 report it launches its OWN `agent-deploy` deploy watcher per `pipeline-role-coord` step 10 (watch-and-report: …; an unclear fix routes back to the coordinator with a research ask rather than guessing, and a push is verified by reading the CI back through `readonly-forgejo` — `pipeline-role-deploy` owns the contract, cited). The deploy carrier stays definition-only until its first owner-triggered fire."
- Conflict watch paragraph (line 269): "On a `conflict` row the reconciler prompts the run's coordinator — one bounded synthetic prompt naming the branch, its base and the ask: have the run's deploy agent catch the branch up … The reconciler itself never merges, never pushes and never touches a branch — the prompt-to-coordinator leg is its whole reach".
- Stage map `Deployment` row (line 46): "a watcher that cannot name a real fix ROUTES BACK to the coordinator with a research ask rather than guessing (`pipeline-role-deploy`'s loop)".
- Spawn ceiling (line 244): "the deploy follow-up is not one: the spawned coord launches its own step-10 deploy watcher (coord launches everywhere)".

### Generated mirrors (note only — never edit; rulesync output)

`.opencode/skills/` carries generated mirrors for all three: `pipeline-role-deploy/`, `pipeline-role-coord/`, `boards/` (verified by directory listing). The rules-law for the implementation: edit `.rulesync/` sources then `rulesync generate`; `.opencode/skills/**` is a deny row in agent permission blocks (e.g. `.rulesync/subagents/agent-deploy.md` lines 82-84: `edit .opencode/skills/** → deny`).

## Ask 2 — The session API prompt route and who holds the grants

### The synthetic/queue forward shape (the reconciler's forwards)

- `.rulesync/skills/boards/SKILL.md` line 277-281, **Run-state → delivery** table: "| running (busy) | `POST /api/session/:id/prompt` with `synthetic: true`, `delivery: "queue"` and a caller-supplied idempotent inbox id — the notice queues behind the busy work, and the id makes a re-sent wake a no-op |". Line 302 uses the same shape: "forward ONE line to the run's session (`synthetic` + `queue`, an idempotent inbox id — the session is idle-resumable; an inbox item starts it, the Run-state → delivery table)".
- Body-shape ceiling (`.rulesync/skills/boards/SKILL.md` line 246): "`POST /api/session/:id/prompt` takes a FLAT `{\"text\": ...}` body — a parts-shaped body fails with `Missing key at [\"text\"]` … a body past roughly 1.2 KB of payload fails with a bare `Expected a valid JSON body` … keep each command's payload under ~1.2 KB".

### Coord's scoped `opencode api` shell grants — what they cover

- Source rows, `.rulesync/subagents/agent-coord-local.md` lines 107-122 (identical in `agent-coord-pr.md`, `agent-board-coord-local.md`, `agent-board-coord-pr.md` — same line numbers): `opencode api get /api/session*` allow (line 108), `opencode api patch /api/session/*` allow (line 111), `opencode api post /api/session*` allow (line 118), `opencode api post /api/session/*` allow (line 121).
- BUT the contract narrows them in prose — `.rulesync/skills/pipeline-role-coord/SKILL.md` line 110: "The two scoped `opencode api` shell grants exist only for the work-state mark on your own coordinator session (the `coord_session`/rename-returned id): never any other session, never any other metadata key." So the coord's api rows are technically broad but doctrine-scoped to its OWN session; a coord messaging a third party is out-of-contract even though the row would permit it.
- Answer to "can a coord message via `opencode api post /api/session/...`": the row exists (`opencode api post /api/session/*` allow), so the API call shape is grant-covered — the restriction is the prose scope, not the row.

### agent-deploy's grants — NO api row at all

- `.rulesync/subagents/agent-deploy.md` frontmatter: shell baseline is `- action: shell / resource: '*' / effect: ask` (lines 158-160), with allows only for git read/write rows, the forge curl pair, `ls *`, `helm lint/template *` (lines 161-429). **There is no `opencode api` row of any kind** — `opencode api post /api/session/<parent>/prompt` would fall through to `shell '*' ask`, and per `.rulesync/skills/pipeline-role-coord/SKILL.md` line 75 ("in an unattended run `ask` behaves as deny") that is a DENY on the unattended board lane. This is the missing grant for AD-310.
- No `execute` row either — the comment at lines 446-450: "No execute row: these roles have no deny baseline, so Code Mode falls through to the global ask — an interactive standalone run gets one prompt, while unattended pipeline devs stay structurally blocked from the surfaces their coordinator owns." Its opencode tool rows are only `opencode_worktree_list` / `opencode_worktree_remove` / `opencode_session_move` (lines 451-459).
- Contrast rows that a deploy grant would mirror: `agent-fuser.md` line 306 `opencode api post /api/session/*` (its one hand-back prompt), and the fuser cell of `.rulesync/skills/agents-sync/references/permissions.md` line 39: "`opencode api get /api/session*` and `opencode api post /api/session/*` (session lookup + the one hand-back prompt)".

## Ask 3 — How a subagent learns its parent session id today

- The parent id lives in `STATE.json` as `kickoff.coord_session`: `.rulesync/skills/pipeline-kickoff/SKILL.md` line 34: "**Session**: `session_rename` to the slug. The call returns YOUR OWN sessionID — keep it: the planner records it under `coord_session` in `STATE.json`, and `agent-fuser` uses it to hand fusion plans back to this session." Written by the planner at folder creation (`.rulesync/skills/pipeline-role-plan/SKILL.md` line 29), re-captured by coord on resume (`pipeline-role-coord` line 16).
- Precedent for a subagent messaging its parent from that field — `.rulesync/skills/pipeline-role-fuser/SKILL.md` line 9: "**Hand back to the base session.** Read `coord_session` from the ticket folder's `STATE.json`. Verify it with `opencode api get /api/session/<sessionID>`; if it is missing or gone, fall back to `opencode api get '/api/session?search=<slug>'` … Then deliver the hand-back: `opencode api post /api/session/<sessionID>/prompt --data '{\"text\": \"...\"}'`". This is the only existing parent-message delivery precedent in `.rulesync/`.
- The deploy launch does NOT carry a session id today: step 10 (pipeline-role-coord line 32) says launch "passing the feature-folder path" only — but the feature folder holds `STATE.json` with `kickoff.coord_session`, so the fuser's read path is available to agent-deploy without a launch-message change (degrade: `kickoff.coord_session: null` + reason `session-rename-skipped` when the Kickoff leg is unchecked — `pipeline-kickoff` line 34: "…`agent-fuser` cannot hand this run a fusion plan back").
- Reconciler-side parent tracking exists at the coord level too: `boards` line 246 spawn metadata carries "`parent` = the reconciler's own session id".

## Ask 4 — Existing wording that ALREADY requires messaging the coordinator (vs RESULT-only)

None today — every deploy→coord escalation word is RESULT-based or launch-based; there is no existing sentence to reconcile, only sentences to AMEND:

- `pipeline-role-deploy` line 30 (route-back) and line 51 (escalate): both say "Return `status: NEEDS_INFO` to the coordinator" / "Escalate via `NEEDS_INFO` or open_questions" — i.e. the RESULT block, nothing about a session prompt.
- `pipeline-role-coord` line 29 (step 8b route-back) and line 32 (step 10): describe the coord RECEIVING a RESULT ("comes back `NEEDS_INFO`", "After the watcher's hand-back") — no inbound-prompt assumption.
- `boards` line 267 and line 46: "routes back to the coordinator with a research ask" — channel-agnostic wording, the cheapest seam: it does not say RESULT or message, so a plan can tighten it without contradicting it.
- `pipeline-conventions` SKILL.md Question channel table (the single-authored table): row "test / dev / deploy / review" answers "RESULT open_questions — coord routes" in EVERY column — this is the standing contract that says RESULT is deploy's channel; the AD-310 change collides with it and the plan must decide whether the table row moves.
- Near-miss wording to be aware of (not a messaging requirement): `agent-deploy.md` line 494 (Compaction section): "when done or out of context, notify the reconciler (or let the user do it) and leave a card comment naming where you stopped" — a card-comment end-of-run duty, not a parent-message duty, and addressed to the reconciler rather than the coord.
- The conflict-watch inbound direction (reconciler → coord via synthetic prompt, `boards` line 269) already exists as the mirror image of what AD-310 wants outbound (deploy → coord); it is the shape precedent, not a deploy-side requirement.

## RESULT

```
RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-ad-310-chore-deploy-coord-handoff/EXPLORE.md]
commands_run: [grep/read over .rulesync/ + .opencode/skills listing => pass]
deviations: none
friction: none
open_questions: none — the grant gap (agent-deploy carries no `opencode api` row; shell baseline `'*'` = ask = deny unattended) is a finding for the planner, not a research need
next_suggested: plan the edit set: pipeline-role-deploy (hand-back/route-back wording), pipeline-role-coord step 10 + 8b (inbound-message posture), boards line 267/46 wording, agent-deploy.md permission rows (new scoped `opencode api get/post /api/session*` rows mirroring the fuser cell of permissions.md), pipeline-conventions Question-channel table row, then rulesync generate; permissions.md matrix cell for the deploy lane moves with the rows
```