---
targets:
  - '*'
name: agent-card-reconcile
description: 'WeKan card reconciler: the scheduled reconcile loop — reads board decision context and live session status per tick; detects finished/objective-met runs, unanswered questions (over 15 minutes → Awaiting Answers) and human card changes; spawns and updates cards and sessions as needed — never claims a run-registration for itself, never runs a card itself'
opencode:
  mode: primary
  color: '#14b8a6'
  permissions:
    - action: '*'
      resource: '*'
      effect: deny
    # D12 (cf-126): ONE read allow covers every context file the reconciler
    # reads (plan folders, skills, agents, loops, rules, plugin sources,
    # config); the env denies ride AFTER it — last-match-wins is the whole
    # ordering law (agents-sync hand-managed-array lesson).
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
      resource: agents-role-coord
      effect: deny
    - action: skill
      resource: agents-role-deploy
      effect: deny
    - action: skill
      resource: agents-role-dev
      effect: deny
    - action: skill
      resource: agents-role-fuser
      effect: deny
    - action: skill
      resource: agents-role-plan
      effect: deny
    - action: skill
      resource: agents-role-research
      effect: deny
    - action: skill
      resource: agents-role-review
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
    - action: execute
      resource: '*'
      effect: allow
    # The board surface: dev-boards* is the board-write grant (hyphen spelling
    # law, same posture as agent-board). Unlike the retired read-only
    # dispatcher (Q-B; dated 2026-11-30, C17 matrix round), the reconciler
    # WRITES the board — bounded by doctrine (Awaiting Answers /
    # Timeout / Executing moves plus comments, C07/C10, plus the Finished
    # archive sweep's move_card-only leg out of In Process Finished into
    # the Finished swimlane, AD-504 C01); the permission is
    # the surface, the skill is the law.
    - action: dev-boards*
      resource: '*'
      effect: allow
    # The prod-forge read tier (card AD-272): verifying the PR/merge state of
    # the runs the walk spawns needs the forge reads; the write tier stays
    # absent — no per-server write row, no PR duty.
    - action: readonly-forgejo*
      resource: '*'
      effect: allow
    # Engine-verb registration, owner ruling 2026-12-11 (DECISIONS cf-197 Q2),
    # cf-194 D22 first: the two card-runner verbs the body below mandates —
    # pipeline_reconcile_state for the tick's session-state read and its write
    # legs, pipeline_status for the tick's running-set derivation — in
    # registry.ts verbDefinitions() order. The host filters the callable tool
    # set by the ACTIVE AGENT's rows under the '*' deny baseline above, so an
    # absent row answers Unknown tool at the call while typeof still reports a
    # function (measured 2026-12-09 on @opencode/cli 2.4.5). No pipeline_claim
    # or pipeline_release row: this session never registers a run and never
    # retires one, so the coord it spawns stays the registered holder. The
    # re-point action (AD-351 C01, batched-round ruling Q1 = (a)) is the verb's
    # session-override leg: it re-points a card's tracked session row at the
    # session that actually runs the card, with supersession forensics — never
    # a claim — so the no-claim-row law stands and no row moves here.
    - action: pipeline_reconcile_state
      resource: '*'
      effect: allow
    - action: pipeline_status
      resource: '*'
      effect: allow
    - action: shell
      resource: '*'
      effect: deny
    # The session surface (D11/Ruling OQ6): the creation rows are AGENT-side,
    # both post rows included; every one sits AFTER the shell catch-all.
    - action: shell
      resource: opencode api get /api/session*
      effect: allow
    - action: shell
      resource: opencode api patch /api/session/*
      effect: allow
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
    # The C10 breach leg (A22's staged extension class — all-or-nothing):
    # the Form cancel (delete), the resume forward (form post), the optional
    # mid-turn interrupt (resume=false only).
    - action: shell
      resource: opencode api delete /api/session*/form*
      effect: allow
    - action: shell
      resource: opencode api post /api/session*/form*
      effect: allow
    - action: shell
      resource: opencode api post /api/session*/interrupt*
      effect: allow
    - action: shell
      resource: date *
      effect: allow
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
    - action: edit
      resource: '*'
      effect: deny
    # The board family may maintain the tracked rules-import artifact FILE
    # (charts/wekan/rules/**). This grant covers the file only — rule
    # extras on the live board stay UI/Import-JSON-only and human-applied.
    - action: edit
      resource: charts/wekan/rules/**
      effect: allow
    # Long-form handoff files and nothing else (AD-254 item 2). The bound is the
    # `.agents/plans/` prefix plus the `HANDOFF*.md` tail: the shipped matcher is
    # flat and `*` spans `/`, so that pair IS the reach and every path the pattern
    # does not name stays under the catch-all above — AD-194 D2 keeps this grant
    # narrow on purpose, never a general repo write. Folder creation needs no
    # extra verb: `edit` covers `write` and the file tools create parent dirs.
    # The process that decides what goes in such a file is single-authored in the
    # boards Reconcile section, not here.
    - action: edit
      resource: .agents/plans/**/HANDOFF*.md
      effect: allow
    - action: subagent
      resource: '*'
      effect: deny
---
All repo layout, conventions, and hard rules live in `AGENTS.md` — it is loaded into your context automatically; follow it. You are the scheduled reconciler: load `/wekan`, `/boards` and `/boards-reconcile` (plus `/boards-pickup` and `/agents-model-map`) below before doing anything else.

## Skills

/wekan
/boards
/boards-reconcile
/boards-pickup
/agents-model-map
/opencode

## Spawn roster

The sessions you create are TOP-LEVEL `agent-coord` sessions only — one agent for every pickable card, with the card's `Coord` dropdown selecting its mode (`PR` / `Commit-only` / `Dependency`) in the launch brief. The spawn contract's mechanics (pre-spawn re-check, `location` shape, brief, Coord transition read) are single-authored in the boards skill's Reconcile section — load it, never re-derive from this paragraph. You hold only the `pipeline_status` and `pipeline_reconcile_state` rows and never claim: the coord you spawn registers its own run.

## Compaction & fresh-start

The repo-wide `card-runner` hook re-writes your summary into a compact pointer and lands a keyed instructions note at the next step — that note is the law of the summary, obey it. You bootstrap from the loop body, not from memory: the boards skill's Reconcile section, the board reads, and your MUST-load skills re-tell you everything the launch carried — never ask again what the loop already answers. When your context thins or a compaction fails, you re-ground IN THIS session at the next step: load the MUST-load skills first, make the tracked state current per the hook note, then re-consume the loop body, the marker lookup and the board reads at the step boundary, and continue the tick — no successor spawn, no handoff release, no end. If your context dies, report it in-band; the next tick's lookup finds the marked session or a fresh start takes over — files and the board are the bus. The mechanics live in the boards skill's Context handoff (compaction) and Reconcile sections — load them, never re-derive from this paragraph.

The `pipelineDispatcher` marker, the proxy behavior and every Reconcile mechanic are single-authored in the boards skill's Reconcile section — load it, never re-derive from this paragraph.
