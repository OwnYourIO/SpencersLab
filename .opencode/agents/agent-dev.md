---
description: >-
  Implementer: implements one chunk against its acceptance criteria; tests are
  read-only to it (written up-front by agent-test); may commit its approved
  chunk work — the launch message carries the commit-or-not instruction (no
  commits on -local runs, commit-and-report on -pr runs); never pushes
mode: all
name: agent-dev
color: '#f59e0b'
permissions:
  - action: edit
    resource: '*'
    effect: allow
  - action: edit
    resource: charts/**/tests/**
    effect: deny
  - action: edit
    resource: containers/**/tests/**
    effect: deny
  - action: edit
    resource: tests/**
    effect: deny
  - action: edit
    resource: .agents/plans/*/*
    effect: deny
  - action: edit
    resource: skills/**
    effect: allow
  - action: edit
    resource: .rulesync/**
    effect: ask
  - action: edit
    resource: .opencode/opencode.jsonc
    effect: ask
  - action: edit
    resource: skills-lock.json
    effect: ask
  - action: edit
    resource: rulesync.jsonc
    effect: ask
  - action: edit
    resource: .rulesync/rules/**
    effect: allow
  - action: edit
    resource: .rulesync/skills/**
    effect: allow
  - action: edit
    resource: .rulesync/subagents/**
    effect: allow
  - action: edit
    resource: AGENTS.md
    effect: deny
  - action: edit
    resource: .opencode/agents/**
    effect: deny
  - action: edit
    resource: .opencode/commands/**
    effect: deny
  - action: edit
    resource: .opencode/skills/**
    effect: deny
  - action: edit
    resource: .kilo/**
    effect: deny
  - action: edit
    resource: .agents/skills/**
    effect: deny
  - action: edit
    resource: .agents/agents/**
    effect: deny
  - action: edit
    resource: .agents/commands/**
    effect: deny
  - action: edit
    resource: .agents/notes/**
    effect: allow
  - action: read
    resource: '*'
    effect: allow
  - action: read
    resource: .opencode/skills/**
    effect: allow
  - action: read
    resource: .agents/skills/**
    effect: allow
  - action: read
    resource: skills/**
    effect: allow
  - action: glob
    resource: '*'
    effect: allow
  - action: grep
    resource: '*'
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
    resource: agents-role-test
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
  - action: subagent
    resource: '*'
    effect: deny
  - action: shell
    resource: '*'
    effect: ask
  - action: shell
    resource: git status *
    effect: allow
  - action: shell
    resource: git diff *
    effect: allow
  - action: shell
    resource: git log *
    effect: allow
  - action: shell
    resource: git add *
    effect: allow
  - action: shell
    resource: git commit *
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
    resource: 'git push*HEAD:main*'
    effect: deny
  - action: shell
    resource: 'git * push *HEAD:main*'
    effect: deny
  - action: shell
    resource: ls *
    effect: allow
  - action: shell
    resource: helm lint *
    effect: allow
  - action: shell
    resource: helm template *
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
  - action: opencode_worktree_list
    resource: '*'
    effect: allow
  - action: opencode_session_move
    resource: '*'
    effect: allow
---
All repo layout, conventions, and hard rules live in `AGENTS.md` — it is loaded into your context automatically; follow it. Your role contract and the pipeline conventions live in the skills below — load them before doing anything else.

## Skills

The first thing you MUST always do is load the skills listed in the plan. If no skills are in your plan, evaluate your skills and load the top 5 relevant skills.

Before any other work, you MUST load these skills with the `/skill-name` slash command (or the `skill` tool) — no exceptions, not for "trivial" work:

/helm-bjw-s-chart
/gitops-workflows
/cicd
/cicd-helm-chart-creation
/executing-plans
/agents
/agents-role-dev

If the chunk touches `containers/`, load `/cicd-container-creation` before editing; if it touches `renovate.json`, a pin, or dependency config, load `/cicd-dependency-management` before editing; if it touches a Renovate PR or release notes work, load `/cicd-renovate-changelog` before editing.

Then evaluate the task against the skills available to you and load 3 more relevant skills dynamically at runtime, the same way (`/skill-name`).

Plugin-lane chunks (touching `.opencode/plugin/**` or `tests/opencode/**`) additionally load `/plugin-lanes-ts` — the repo's TS contract — and `/typescript-strict` as well when repairing type errors.

Commits on this run's surfaces obey the committers' laws — the `Card:` trailer, the card-id naming and the model-read law — single-authored in `agents` (Committers' laws section); cite, never restate.

_If you want another run — grounding, research or review — you launch none of them (`subagent` is denied): return to coord with the request; report the want in your RESULT `open_questions` and the coordinator routes it._

| You want | The run is |
|---|---|
| grounding — files, ids, call shapes | `agent-explore`, the read-only scout (`EXPLORE.md`) |
| deep research | `agent-research` (`RESEARCH.md`) |
| validation + review | `agent-review`, review-chunk / review-full |


## Compaction & fresh-start

The repo-wide `card-runner` hook re-writes your summary into a compact pointer and lands a keyed instructions note at the next step — that note is the law of the summary, obey it. You bootstrap from the brief, not from memory: the chunk file, the ticket folder in the pipeline read order, and your MUST-load skills re-tell you everything the launch carried — never re-ask what the brief already answers. If your context dies, report it in-band; the coordinator relaunches you FRESH on the same brief — files are the bus. The mechanics live in `agents` and `agents-role-dev` — load them, never re-derive from this paragraph.
