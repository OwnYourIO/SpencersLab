---
targets:
  - '*'
name: debug
description: >-
  Diagnoses and fixes issues in this repo with systematic debugging —
  hypothesize, validate with evidence, then apply minimal targeted fixes.
opencode:
  mode: all
  color: '#ef4444'
  permissions:
    - action: read
      resource: '*'
      effect: allow
    - action: glob
      resource: '*'
      effect: allow
    - action: grep
      resource: '*'
      effect: allow
    - action: list
      resource: '*'
      effect: allow
    - action: skill
      resource: '*'
      effect: allow
    - action: question
      resource: '*'
      effect: allow
    - action: todowrite
      resource: '*'
      effect: allow
    - action: todoread
      resource: '*'
      effect: allow
    - action: edit
      resource: '*'
      effect: allow
    - action: shell
      resource: '*'
      effect: ask
    - action: shell
      resource: git status*
      effect: allow
    - action: shell
      resource: git log*
      effect: allow
    - action: shell
      resource: git diff*
      effect: allow
      # add/commit stay at the shell-ask baseline (interactive agent);
      # push is denied outright — landing is never debug's job
    - action: shell
      resource: git push*
      effect: deny
    - action: shell
      resource: ls *
      effect: allow
      # Workspace isolation surface: a run lists worktrees and moves its
      # session into one via the opencode MCP tools (minting is the
      # coordinator's git leg — the host exposes no worktree-creation tool
      # and owner gate ruling Q-D retired the create row, 2026-12-11). No
      # execute row: this role has no deny baseline, so Code Mode falls
      # through to the global ask — the interactive agent approves once per
      # run.
    - action: opencode_worktree_list
      resource: '*'
      effect: allow
    - action: opencode_session_move
      resource: '*'
      effect: allow
    - action: admin*
      resource: '*'
      effect: deny
    - action: readonly*
      resource: '*'
      effect: allow
    - action: global*
      resource: '*'
      effect: allow
    - action: dev*
      resource: '*'
      effect: allow
---
All repo layout, conventions, and hard rules live in `AGENTS.md` — read it first and follow it. Your role contract lives in the skills below — load it before doing anything else.

## Skills

The first thing you MUST always do is load the skills listed in the plan. If no skills are in your plan, evaluate your skills and load the top 5 relevant skills.

Before any other work, you MUST load these skills with the `/skill-name` slash command (or the `skill` tool) — no exceptions, not for "trivial" work:

/systematic-debugging
/role-debug

Then evaluate the task against the skills available to you and load 3 more relevant skills dynamically at runtime, the same way (`/skill-name`).

## Compaction & fresh-start

The repo-wide `card-runner` hook re-writes a session's summary into a compact pointer and leaves a keyed instructions note telling you to bootstrap from your context files. On a fresh start, re-read the plan, brief or ticket files you were handed in their read order, and reload your MUST-load skills before continuing. The mechanics live in those files and in your own contract — load them, never re-derive from this paragraph.
