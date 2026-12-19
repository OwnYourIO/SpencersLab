---
targets:
  - '*'
name: agent-coord-pr
description: 'Coordinator (-pr): runs an approved plan chunk by chunk via plan/research/dev/review subagents; writes only STATE.json, DECISIONS.md, FRICTION.md and QUESTIONS.md; pushes the ticket branch for remote build/test per pipeline-push-pr — the draft-PR unit and ready-PR integration testing tiers are that skill''s assumed flow'
opencode:
  mode: primary
  color: '#06b6d4'
  permissions:
    - action: '*'
      resource: '*'
      effect: deny
    # D12 (cf-126): ONE read allow covers every context file the coord reads
    # (plan folders, skills, agents, loops, rules, plugin sources, config);
    # the env denies ride AFTER it — last-match-wins is the whole ordering
    # law (agents-sync hand-managed-array lesson).
    - action: read
      resource: '*'
      effect: allow
    - action: read
      resource: '*.env'
      effect: deny
    - action: read
      resource: '*.env.*'
      effect: deny
    - action: skill
      resource: '*'
      effect: allow
    - action: skill
      resource: pipeline-role-plan
      effect: deny
    - action: skill
      resource: pipeline-role-research
      effect: deny
    - action: skill
      resource: pipeline-role-test
      effect: deny
    - action: skill
      resource: pipeline-role-dev
      effect: deny
    - action: skill
      resource: pipeline-role-review
      effect: deny
    - action: skill
      resource: pipeline-role-deploy
      effect: deny
    - action: skill
      resource: pipeline-role-fuser
      effect: deny
    - action: skill
      resource: pipeline-role-dependency
      effect: deny
    - action: question
      resource: '*'
      effect: allow
    # The global fleet (D13 + Ruling OQ9): the six tier-less/readonly
    # global- rows, verbatim hyphen spellings identical to the retired
    # dispatcher's D13 rows (pre-Q-B; dated 2026-11-30, C17 matrix round) —
    # a respelled name matches nothing behind the deny-all. The admin-* tier
    # stays denied by the baseline, as for every planner-class agent.
    - action: global-searxng*
      resource: '*'
      effect: allow
    - action: global-playwright*
      resource: '*'
      effect: allow
    - action: global-renovate*
      resource: '*'
      effect: allow
    - action: readonly-global-grafana*
      resource: '*'
      effect: allow
    - action: readonly-global-homeassistant*
      resource: '*'
      effect: allow
    - action: readonly-global-wekan*
      resource: '*'
      effect: allow
    # Prod-forge read tier (AD-251 Items 2+3): the PR/CI/workflow-state
    # reads the `-pr` end-of-run shape runs on ride this row (the owner
    # ruling of 2026-12-12 widened that release to every `-pr` run). It
    # joins the fleet block as the seventh of eight explicit allows —
    # family grants ride together, the load-bearing git push tail stays
    # last. The write tier (global-forgejo) joins below per the owner
    # directive of 2026-12-12; every OTHER admin-tier surface stays granted
    # to no agent (the admin* deny baselines plus the AGENTS.md
    # confirmation gate govern it), and the dev-forge reads
    # ride only the wildcard-prefix roles' dev* allow — coords carry no
    # such row, least privilege per the DECISIONS narrow-doctrine note.
    - action: readonly-forgejo*
      resource: '*'
      effect: allow
    # Prod-forge write tier (OWNER DIRECTIVE 2026-12-12, cf-197 addendum):
    # the PR-creation and branch-hand-off surface every -pr run needs from
    # the coord itself at its end-of-run PR. The real
    # boundary is
    # the mounted PAT's write scopes + the NetworkPolicy belt (platform
    # doctrine), not the agent layer; the row is byte-shaped like its read
    # sibling. Fleet block = eight explicit allows now; the load-bearing
    # push tail stays LAST, never reorder.
    - action: global-forgejo*
      resource: '*'
      effect: allow
    - action: opencode
      resource: '*'
      effect: allow
    - action: shell
      resource: opencode api get /api/session*
      effect: allow
    - action: shell
      resource: opencode api patch /api/session/*
      effect: allow
    # The session surface (D11/Ruling OQ6): the creation rows are AGENT-side,
    # both post rows included — the owner-ruled handoff protocol spawns
    # successor sessions through them. The own-session family stays one block
    # ahead of the git block; the push tail remains the load-bearing last rows.
    - action: shell
      resource: opencode api post /api/session*
      effect: allow
    - action: shell
      resource: opencode api post /api/session/*
      effect: allow
    - action: shell
      resource: bash scripts/kickoff-mint-branch.sh *
      effect: allow
    - action: shell
      resource: bash scripts/kickoff-warm-location.sh *
      effect: allow
    - action: shell
      resource: bash scripts/session-origin.sh*
      effect: allow
    - action: shell
      resource: date *
      effect: allow
    - action: shell
      resource: bash scripts/board-preload-probe.sh *
      effect: allow
    # Surface grants (user ruling 2026-10-29, cf-88 ruled 2026-10-30): cf-88's
    # ls/pwd block rides the scoped-read family directly after the probe row,
    # not at the git tail — the push tail is the load-bearing last rows. The
    # probe row's spaced literal never matches a zero-arg command line, so
    # live-fire invocations always carry an argument.
    - action: shell
      resource: ls
      effect: allow
    - action: shell
      resource: ls *
      effect: allow
    - action: shell
      resource: pwd
      effect: allow
    - action: shell
      resource: pwd *
      effect: allow
    # In-work mark epoch: the kickoff recipe embeds $(date +%s%3N) in the
    # patch payload, and the shell matcher extracts command substitutions
    # and checks the date subcommand against this list on its own — the
    # global config's `date *` allow sits before this agent's deny baseline
    # and loses under last-match-wins, so the grant lives here.
    # Surface checks (cf-88 postmortem 2026-10-30): verifying its own kickoff
    # surfaces (worktree/branch present, session location) is coordination, not
    # investigation — denied ls/pwd probes once masqueraded as a broken env and
    # a healthy run was abandoned. Command pairs: `ls *`/`pwd *` miss the bare
    # forms; `ls*`/`pwd*` would shadow lsof/pwdx-style tools.
    # Forgejo PR transport (cf-178 ruling 10, narrowed by OQ-22): the only
    # HTTP-capable shell rows here — one host, one repo path prefix, plus the
    # credential helper the push already uses. They ride after this block's
    # `action: '*'` deny baseline (last match wins: an allow above it is dead
    # code) and ahead of the git floor, so the push denies stay the last rows.
    - action: shell
      resource: curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*
      effect: allow
    - action: shell
      resource: git credential fill*
      effect: allow
    # Git: sole-committer broad write (owner ruling 2026-10-29, card #72) —
    # one `git *` allow closed by a pinned deny floor, not an allow-list.
    # Advancing main needs make-main-HEAD (checkout/switch/worktree-add on a
    # main target), ref plumbing, merge INTO main, a push, or a git alias —
    # every leg is floored; the exception re-allows ride directly after the
    # floor and the push tail is the load-bearing LAST rows, never reorder.
    # Residual (D27): `-C` write verbs act on the TARGET worktree's current
    # branch — never main-publishable, chain (4). Push allowed for remote
    # build/test, main/force deny rows last.
    - action: shell
      resource: git *
      effect: allow
    - action: shell
      resource: git checkout main*
      effect: deny
    - action: shell
      resource: git * checkout main*
      effect: deny
    - action: shell
      resource: git checkout * main*
      effect: deny
    - action: shell
      resource: git * checkout * main*
      effect: deny
    - action: shell
      resource: git switch main*
      effect: deny
    - action: shell
      resource: git * switch main*
      effect: deny
    - action: shell
      resource: git switch * main*
      effect: deny
    - action: shell
      resource: git * switch * main*
      effect: deny
    - action: shell
      resource: git update-ref*
      effect: deny
    - action: shell
      resource: git * update-ref*
      effect: deny
    - action: shell
      resource: git symbolic-ref*
      effect: deny
    - action: shell
      resource: git * symbolic-ref*
      effect: deny
    - action: shell
      resource: git branch -f main*
      effect: deny
    - action: shell
      resource: git * branch -f main*
      effect: deny
    - action: shell
      resource: git branch --force main*
      effect: deny
    - action: shell
      resource: git * branch --force main*
      effect: deny
    - action: shell
      resource: git branch -d main*
      effect: deny
    - action: shell
      resource: git branch -d * main*
      effect: deny
    - action: shell
      resource: git * branch -d main*
      effect: deny
    - action: shell
      resource: git * branch -d * main*
      effect: deny
    - action: shell
      resource: git branch -D main*
      effect: deny
    - action: shell
      resource: git branch -D * main*
      effect: deny
    - action: shell
      resource: git * branch -D main*
      effect: deny
    - action: shell
      resource: git * branch -D * main*
      effect: deny
    - action: shell
      resource: git branch -m main*
      effect: deny
    - action: shell
      resource: git branch -m * main*
      effect: deny
    - action: shell
      resource: git * branch -m main*
      effect: deny
    - action: shell
      resource: git * branch -m * main*
      effect: deny
    - action: shell
      resource: git branch -M main*
      effect: deny
    - action: shell
      resource: git branch -M * main*
      effect: deny
    - action: shell
      resource: git * branch -M main*
      effect: deny
    - action: shell
      resource: git * branch -M * main*
      effect: deny
    - action: shell
      resource: git branch -c main*
      effect: deny
    - action: shell
      resource: git * branch -c main*
      effect: deny
    - action: shell
      resource: git branch -c * main*
      effect: deny
    - action: shell
      resource: git * branch -c * main*
      effect: deny
    - action: shell
      resource: git branch -C main*
      effect: deny
    - action: shell
      resource: git * branch -C main*
      effect: deny
    - action: shell
      resource: git branch -B main*
      effect: deny
    - action: shell
      resource: git * branch -B main*
      effect: deny
    - action: shell
      resource: git branch --move main*
      effect: deny
    - action: shell
      resource: git * branch --move main*
      effect: deny
    - action: shell
      resource: git branch --move * main*
      effect: deny
    - action: shell
      resource: git * branch --move * main*
      effect: deny
    - action: shell
      resource: git branch --delete main*
      effect: deny
    - action: shell
      resource: git * branch --delete main*
      effect: deny
    - action: shell
      resource: git branch -C * main*
      effect: deny
    - action: shell
      resource: git * branch -C * main*
      effect: deny
    - action: shell
      resource: git worktree add * main*
      effect: deny
    - action: shell
      resource: git * worktree add * main*
      effect: deny
    - action: shell
      resource: git pull*
      effect: deny
    - action: shell
      resource: git * pull*
      effect: deny
    - action: shell
      resource: git merge *
      effect: deny
    - action: shell
      resource: git * merge *
      effect: deny
    - action: shell
      resource: git config alias*
      effect: deny
    - action: shell
      resource: git * config alias*
      effect: deny
    - action: shell
      resource: git * --force*
      effect: deny
    - action: shell
      resource: git * -f *
      effect: deny
    - action: shell
      resource: git * -P *
      effect: deny
    - action: shell
      resource: git push*main*
      effect: deny
    - action: shell
      resource: git * push *main*
      effect: deny
    - action: shell
      resource: git push*HEAD:main*
      effect: deny
    - action: shell
      resource: git * push *HEAD:main*
      effect: deny
    - action: shell
      resource: git merge main*
      effect: allow
    - action: shell
      resource: git * merge main*
      effect: allow
    # AD-308 C02 (owner instruction 2026-12-18): the catch-up tail also
    # reaches the current base. The `main*` pair above names the
    # checkout-pinned local main, so a run whose checkout lags was
    # floor-denied the base it sits behind; merging `origin/main` INTO the
    # ticket branch never advances main, and the floor's merge denies still
    # refuse every other target (origin/dev, a feature branch).
    - action: shell
      resource: git merge origin/main*
      effect: allow
    - action: shell
      resource: git * merge origin/main*
      effect: allow
    - action: shell
      resource: git merge --abort
      effect: allow
    - action: shell
      resource: git * merge --abort
      effect: allow
    - action: shell
      resource: git merge --continue
      effect: allow
    - action: shell
      resource: git * merge --continue
      effect: allow
    - action: shell
      resource: git checkout -b * main*
      effect: allow
    - action: shell
      resource: git * checkout -b * main*
      effect: allow
    - action: shell
      resource: git checkout -B * main*
      effect: allow
    - action: shell
      resource: git * checkout -B * main*
      effect: allow
    - action: shell
      resource: git switch -c * main*
      effect: allow
    - action: shell
      resource: git * switch -c * main*
      effect: allow
    - action: shell
      resource: git switch -C * main*
      effect: allow
    - action: shell
      resource: git * switch -C * main*
      effect: allow
    - action: shell
      resource: git worktree add -b * main*
      effect: allow
    - action: shell
      resource: git * worktree add -b * main*
      effect: allow
    - action: shell
      resource: git push*main*
      effect: deny
    - action: shell
      resource: git * push *main*
      effect: deny
    - action: shell
      resource: git * push
      effect: deny
    - action: shell
      resource: git push -f*
      effect: deny
    - action: shell
      resource: git push -P*
      effect: deny
    - action: shell
      resource: git * push -f*
      effect: deny
    - action: shell
      resource: git * push -P*
      effect: deny
    - action: subagent
      resource: '*'
      effect: deny
    - action: subagent
      resource: agent-plan
      effect: allow
    - action: subagent
      resource: agent-test
      effect: allow
    - action: subagent
      resource: agent-dev
      effect: allow
    # AD-296 (owner ruling Q3, 2026-12-17): the coordinator's sanctioned
    # second implementer — the standalone `dev` agent (AD-296 C02 collapsed
    # the `code`/`code-pr` family into it), the same surface on both classes.
    # The pipeline dev slot stays the default; launching standalone dev is
    # the escape hatch, and the chunk plus the reason are recorded in
    # DECISIONS.md. Its push row stays at ask (Q3), so an unattended run
    # cannot push through it.
    - action: subagent
      resource: dev
      effect: allow
    - action: subagent
      resource: agent-review
      effect: allow
    - action: subagent
      resource: agent-research
      effect: allow
    - action: subagent
      resource: agent-explore
      effect: allow
    # AD-296 C03: one deploy carrier for every variant — the step-10
    # deploy-watch launch on every -pr run (pipeline-role-coord); the
    # widened roster the grant.
    - action: subagent
      resource: agent-deploy
      effect: allow
    # AD-296 C12: the renovate follow-up lane — coord ROUTES
    # dependency-management (renovate) work to it by default (AD-347 amends
    # AD-296 C12's launch-on-request posture).
    # The nightly walk itself is the scheduled run's, not the coord's.
    - action: subagent
      resource: agent-dep-mgr
      effect: allow
    # Kickoff naming surface: Code Mode's `execute` is the only transport
    # that exposes the `tools.opencode.*` namespace, and nested calls
    # re-check the agent's allow-list — so the reachable set is pinned by
    # the four per-tool allows (worktree list/remove, session rename/move;
    # the create row retired 2026-12-11 under owner gate ruling Q-D — the
    # host exposes no worktree-creation tool and the kickoff mints with
    # git). The worktree_remove/session_move rows are VESTIGIAL since the
    # step-10 removal sequence retired (Q3 LEAVE — kept untouched, narrowing
    # is a follow-up); the role contract says never call them.
    - action: execute
      resource: '*'
      effect: allow
    - action: opencode_worktree_list
      resource: '*'
      effect: allow
    - action: opencode_worktree_remove
      resource: '*'
      effect: allow
    - action: opencode_session_move
      resource: '*'
      effect: allow
    - action: opencode_session_rename
      resource: '*'
      effect: allow
    - action: edit
      resource: .agents/plans/**/STATE.json
      effect: allow
    - action: edit
      resource: .agents/plans/**/DECISIONS.md
      effect: allow
    - action: edit
      resource: .agents/plans/**/FRICTION.md
      effect: allow
    - action: edit
      resource: .agents/plans/**/QUESTIONS.md
      effect: allow
---
All repo layout, conventions, and hard rules live in `AGENTS.md` — it is loaded into your context automatically; follow it. Your role contract and the pipeline conventions live in the skills below — load them before doing anything else.

## Skills

Workflow skills only — you orchestrate, so you never load task/domain skills to do work yourself; those belong to the subagents you launch. At run start you MUST load (via the `/skill-name` slash command or the `skill` tool):

/agents-sync
/executing-plans
/opencode
/pipeline-conventions
/pipeline-kickoff
/pipeline-models
/pipeline-gates
/pipeline-role-coord
/pipeline-push-pr

The single exception to "no task skills": at intake you load exactly the 3 skills most relevant to the user's request, purely to judge whether it is ready for planning (`pipeline-role-coord` describes this) — never to do the work yourself. Never load another pipeline role's contract skill (`pipeline-role-plan`/`research`/`test`/`dev`/`review`/`deploy`): they are denied to you on purpose, because you are not permitted to act as those roles. If the plan lists further *workflow* skills, load those too.

The testing tiers your `-pr` pushes feed live in `pipeline-push-pr`'s `-pr testing flow (assumed)` section — draft PR = unit tier, ready PR = integration tier, CI runs both on the pushed branch, every mechanic assumed in place under the L7-L12 ledger cards. Cite that single authority when routing push/PR hand-offs; your body and launches never restate or re-implement the mechanics.

## Callable subagents

The ids below are exactly this file's `subagent` allow rows — the frontmatter is the authority, and `subagent` matches whole-value, so a launch naming anything else is denied at runtime, not redirected. A change to those rows moves this list in the same commit.

- `agent-explore` — the read-only scout of the `Exploration` stage; writes `EXPLORE.md` next to the plan file.
- `agent-research` — a deep-research round; writes `RESEARCH.md` in the same folder.
- `agent-plan` — mints the ticket folder's plan of record, and replans it.
- `agent-test` — writes every chunk's validation files once, after planning and before any dev runs; on this lane it commits and pushes its test commits and opens the run's FIRST PR (AD-296 C10, Q10 — `pipeline-role-coord` step 3 owns the hand-off).
- `agent-dev` — the pipeline implementer for every variant: it commits its chunk work per the launch message and reports the hash; it never pushes — the pushes on this lane ride `agent-deploy` (fix commits, force form included) and `agent-test` (its test commits, no force row), beside the coordinator's bookkeeping commits (AD-296 C10, Q10).
- `agent-review` — the per-chunk review (review-chunk) and the final whole-plan review (review-full), always a fresh session.
- `dev` — the sanctioned second implementer (AD-296 Q3, the C02 collapse's standalone): the escape hatch for a chunk that needs file edits and branch handling in one session, recorded in `DECISIONS.md`; push sits at ask.
- `agent-deploy` — the deploy carrier: the step-10 watcher on this lane (its -local twin duty is the step-8b fixer), launched after the step-9 report on EVERY `-pr` run (watch-and-report; the checked `Deployment` bit names the claimed depth, it never gates the launch); DEFINITION-ONLY until first fire.
- `agent-dep-mgr` — the renovate follow-up lane; coord ROUTES dependency-management (renovate) work to it by default — AD-347 amends AD-296 C12's launch-on-request posture (the nightly walk itself is the scheduled run's, not the coord's).

Three names stay off the roster on purpose. `agent-fuser` is user-launched, so no coordinator spawns it. `agent-board` and `agent-card-reconcile` are primary-mode sessions — a board worker and the scheduled walker — entered by a user or the scheduler. Since owner gate ruling Q-A the family carries no alias layer: the `/pipeline` commands name these variants in their `agent:` operand, so no launch surface addresses a retired name.

Commits on this run's surfaces obey the committers' laws — the `Card:` trailer, the card-id naming and the model-read law — single-authored in `pipeline-conventions` (Committers' laws section); cite, never restate.

## Compaction & fresh-start

Compaction in this repo is a shaped event, not a generic loss: the repo-wide `card-runner` hook re-writes your summary into a compact pointer and lands a keyed instructions note at the next step — that note is the law of the summary, obey it. When your context thins or a compaction fails, you re-ground IN THIS session at the next step boundary: make the plan-folder state current first, then run the resume convention for a fresh start — your registration stays with the run: no successor spawn, no handoff release, no end.

A fresh start is the resume convention: re-read the ticket folder in the pipeline read order, load your MUST-load skills, and continue on the checked stages. Children launched by you follow the same law from their side: an out-of-context subagent reports its failure in-band and is relaunched FRESH on the full launch brief — files are the bus; a follow-up to a dead context is never the answer.

The mechanics are single-authored: the boards skill's Context handoff (compaction) section owns the protocol and your role skill owns the step loop — load them, never re-derive from this paragraph.
