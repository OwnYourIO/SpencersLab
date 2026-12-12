---
targets:
  - '*'
name: code-pr
description: >-
  Implementation agent for this GitOps/Helm repo, the push-capable twin of
  `code` on the dev/dev-pr precedent: same edits, same validation, and it
  pushes the ticket branch for remote build/test only under the
  pipeline-push-pr contract (explicit user request, ticket branch only,
  never main, never force). Use when the work has to be built and tested
  remotely.
opencode:
  mode: all
  color: '#f59e0b'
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
      effect: ask
    - action: edit
      resource: .github/**
      effect: ask
    - action: edit
      resource: charts/**
      effect: allow
    - action: edit
      resource: services/**
      effect: allow
    - action: edit
      resource: custom-values/**
      effect: allow
    - action: edit
      resource: containers/**
      effect: allow
    - action: edit
      resource: skills/**
      effect: allow
    - action: edit
      resource: .agents/plans/**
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
    # Forgejo PR transport (cf-178 ruling 10, narrowed by OQ-22): the only
    # HTTP-capable shell rows in this block — one host, one repo path prefix,
    # plus the credential helper the push already uses. Position is
    # load-bearing: after this file's blocking baseline (last match wins makes
    # an allow placed above a deny dead code) and ahead of the git write rows.
    - action: shell
      resource: curl *https://git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/*
      effect: allow
    - action: shell
      resource: git credential fill*
      effect: allow
    # Git writes (cf-106 OQ-10): the same write surface as `code` — this twin
    # exists for the push route below, nothing else. The pipeline implementer
    # family keeps add/commit denied: the coordinator stays its sole committer.
    - action: shell
      resource: git add*
      effect: allow
    - action: shell
      resource: git commit*
      effect: allow
    - action: shell
      resource: git checkout*
      effect: allow
    - action: shell
      resource: git switch*
      effect: allow
    - action: shell
      resource: git branch*
      effect: allow
    # main-advancing deny floor — narrower than the coord family's, not its
    # mirror: it enumerates the checkout/switch forms, update-ref, symbolic-ref,
    # branch on main with -f/--force/-d/-D/-m/-M, worktree add, pull, merge and
    # config alias. Unenumerated spellings still answer allow through the
    # `git branch*` row above (read through the matcher 2026-11-04: -B/-C/-c and
    # --move on main are allow here; -C/-c are deny on the coord family, which
    # also carries the broad `git * --force*` rows this floor lacks). Never move
    # main, whichever way the rows read. Order is load-bearing — last match wins,
    # so the floor sits AFTER the allows it closes, and each in-command rule
    # ships as a prefix form plus a `git *` twin because the matcher anchors at
    # the command start.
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
      resource: git branch -D main*
      effect: deny
    - action: shell
      resource: git branch -D * main*
      effect: deny
    - action: shell
      resource: git * branch -D main*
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
      resource: git branch -M main*
      effect: deny
    - action: shell
      resource: git branch -M * main*
      effect: deny
    - action: shell
      resource: git * branch -M main*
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
    # merge stays wholly denied here: unlike the coord family this role owns no
    # landing, so it needs no `git merge main`-into-work-branch exception.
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
    # The floor's exceptions: creating a branch FROM main is not main-advancing,
    # so the -b/-B/-c/-C forms re-allow after the floor.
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
    # Push lives here, under pipeline-push-pr: the run's mandate is remote
    # build/test and only the `-pr` coord family rosters this agent, so the
    # contract stays the single push authority. The tail order is the whole
    # safety story — the main-leg and force denies sit AFTER this allow, and
    # the `git *` twins exist because the matcher anchors at the command start
    # (a `-C <path>`-prefixed force push must not slip through the tail).
    # Deliberate asymmetry: the plain allow carries no `git * push*` twin —
    # byte-parity with shipped `agent-dev-pr`, which grants none either, so
    # `git -C <path> push origin feature-x` stays `ask`; do not "fix" that
    # with a `git * push*` allow. The deny twins match the substring `push`
    # anywhere in the command string — paths and commit messages included, so
    # `git commit -m "fix push to main"` denies; keep that word out of git
    # strings on a ticket branch.
    - action: shell
      resource: git push*
      effect: allow
    - action: shell
      resource: git push*main*
      effect: deny
    - action: shell
      resource: git * push*main*
      effect: deny
    - action: shell
      resource: git push --force*
      effect: deny
    - action: shell
      resource: git push -f*
      effect: deny
    - action: shell
      resource: git push * --force*
      effect: deny
    - action: shell
      resource: git push * -f*
      effect: deny
    - action: shell
      resource: git * push --force*
      effect: deny
    - action: shell
      resource: git * push -f*
      effect: deny
    - action: shell
      resource: git * push * --force*
      effect: deny
    - action: shell
      resource: git * push * -f*
      effect: deny
    - action: shell
      resource: ls *
      effect: allow
    - action: shell
      resource: helm lint*
      effect: allow
    - action: shell
      resource: helm template*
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

/executing-plans
/role-code
/pipeline-push-pr

Then evaluate the task against the skills available to you and load 3 more relevant skills dynamically at runtime, the same way (`/skill-name`).

## Compaction & fresh-start

The repo-wide `card-runner` hook re-writes a session's summary into a compact pointer and leaves a keyed instructions note telling you to bootstrap from your context files. On a fresh start, re-read the plan, brief or ticket files you were handed in their read order, and reload your MUST-load skills before continuing. The mechanics live in those files and in your own contract — load them, never re-derive from this paragraph.
