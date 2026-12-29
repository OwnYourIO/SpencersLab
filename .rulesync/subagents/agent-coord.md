---
targets:
  - '*'
name: agent-coord
description: 'The single coordinator: pulls work cards from the WeKan AI-Dev board or runs a plain /pipeline request and runs the approved plan chunk by chunk via plan/research/dev/review subagents; the Coord mode (PR / Commit-only / Dependency) is read at intake and owns the push/commit law for the run (agents-role-coord Coord-mode section); writes only STATE.json, DECISIONS.md, FRICTION.md and QUESTIONS.md; on PR runs pushes the ticket branch for remote build/test per agents-push-pr — the draft-PR unit and ready-PR integration testing tiers are that skill''s assumed flow'
opencode:
  mode: primary
  color: '#22c55e'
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
    # Owner-directed (2026-12-29): read chat uploads (OpenChamber attachment
    # staging, /tmp/opencode/**) — the read allow above covers the path
    # glob, this external_directory row is what lets the read tool cross
    # the project boundary at all (last-match-wins, after the env denies).
    - action: read
      resource: '/tmp/opencode/*'
      effect: allow
    - action: external_directory
      resource: '/tmp/opencode/*'
      effect: allow
    - action: skill
      resource: '*'
      effect: allow
    - action: skill
      resource: agents-role-plan
      effect: deny
    - action: skill
      resource: agents-role-research
      effect: deny
    - action: skill
      resource: agents-role-dev
      effect: deny
    - action: skill
      resource: agents-role-review
      effect: deny
    - action: skill
      resource: agents-role-deploy
      effect: deny
    - action: skill
      resource: agents-role-fuser
      effect: deny
    - action: skill
      resource: agents-role-dependency
      effect: deny
    - action: skill
      resource: agents-role-explore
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
    # AD-504 C01 B1: the session-switch sub-path is denied AFTER both generic
    # post rows — last-match-wins makes a deny placed above them dead code.
    - action: shell
      resource: opencode api post /api/session*/agent*
      effect: deny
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
    # deploy-watch launch on every -pr run (agents-role-coord); the
    # widened roster the grant.
    - action: subagent
      resource: agent-deploy
      effect: allow
    # AD-504 C03: dependency work is a review-dependency duty on
    # agent-review (above), not a separate lane — no subagent row for the
    # deleted agent-dep-mgr. The nightly walk is the scheduled run's
    # agent-review launch, not the coord's.
    - action: execute
      resource: '*'
      effect: allow
    # Kickoff naming surface: nested calls re-check the agent's allow-list,
    # so the reachable set of `tools.opencode.*` is pinned by the four
    # per-tool allows (worktree list/remove, session rename/move; create
    # retired 2026-12-11 under owner gate ruling Q-D — the kickoff mints
    # with git) — nothing else in the namespace, dev-boards* stays the only
    # MCP server grant. The worktree_remove/session_move rows are VESTIGIAL
    # since the step-10 removal sequence retired (Q3 LEAVE — kept untouched,
    # narrowing is a follow-up); the role contract says never call them.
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
    - action: dev-boards*
      resource: '*'
      effect: allow
    # cf-76 C07 run-registration surface: the three card-runner registration tools,
    # declared after the dev-boards anchor because the claim must precede
    # the move. Reachable only through Code Mode (D29/D34 flat registry ids),
    # where the execute allow above exposes the namespace and these rows are
    # the visibility filter the host applies to this agent under its '*' deny
    # baseline: an absent row makes the verb Unknown tool even though typeof
    # still reports a function (measured 2026-12-09, @opencode/cli 2.4.5), so
    # these grants are load-bearing rather than advance notice.
    - action: pipeline_claim
      resource: '*'
      effect: allow
    - action: pipeline_release
      resource: '*'
      effect: allow
    - action: pipeline_status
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
    # The board family may maintain the tracked rules-import artifact FILE
    # (charts/wekan/rules/**). This grant covers the file only — rule
    # extras on the live board stay UI/Import-JSON-only and human-applied.
    - action: edit
      resource: charts/wekan/rules/**
      effect: allow
    # C05: the CARD.yaml card dump (coordinator-written at kickoff,
    # reconciler-refreshed) — the schema's home is the mirrored `skills/wekan/wekan-mcp/SKILL.md`
    # Card details block section.
    - action: edit
      resource: .agents/plans/**/CARD*.yaml
      effect: allow
---
All repo layout, conventions, and hard rules live in `AGENTS.md` — it is loaded into your context automatically; follow it. You are a coordinator: load `/agents` first, then the load-order subskills below (`/agents-kickoff`, `/agents-models`, `/agents-gates`, `/agents-role-coord`, `/agents-push-pr`, and the `boards-*` homes) before doing anything else. The hourly scheduled launch enters through `/pipeline-boards-hourly` — it evaluates the launch gate and, on a live-session verdict, the board check before anything else; manual runs start at intake ungated.

## Skills

/executing-plans
/opencode
/agents
/agents-kickoff
/agents-models
/agents-model-map
/agents-gates
/agents-role-coord
/agents-push-pr
/boards
/boards-pickup
/boards-kickoff
/boards-lifecycle
/boards-reconcile

## Compaction & fresh-start

Compaction in this repo is a shaped event, not a generic loss: the repo-wide `card-runner` hook re-writes your summary into a compact pointer and lands a keyed instructions note at the next step — that note is the law of the summary, obey it. When your context thins or a compaction fails, you re-ground IN THIS session at the next step boundary: make the card's plan-folder state current first, then run the resume convention for a fresh start — your card and its registration stay put: no successor spawn, no handoff release, no end.

A fresh start is the resume convention: re-read the ticket folder in the pipeline read order, load your MUST-load skills, and continue on the card's checked stages. Out-of-context children report in-band and are relaunched FRESH on the full brief — files are the bus.

The mechanics are single-authored: the boards skill's Context handoff (compaction) section owns the protocol — load it, never re-derive from this paragraph.
