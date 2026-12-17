# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions

- Source of truth for the coord contract is `.rulesync/skills/pipeline-role-coord/SKILL.md`; every mirror (`.opencode/skills/**`, `AGENTS.md`, agent sources) is generated — edit sources, `rulesync generate`, never hand-edit mirrors.

## Decisions

- 2026-12-16 human (owner, verbatim in substance): change step 10 — for `-pr`, after step 9 start the deploy agent to watch tests and deployment and report back once verified complete; for `-local` follow the landed pattern with the legacy handling (warm → `session_move` home → `worktree_remove` → branch-delete) removed entirely.
- 2026-12-16 human (owner ruling): COORD LAUNCHES EVERYWHERE — step 10's deploy launch applies to every `-pr` run including board-driven ones; the boards/Reconcile text is rewritten to match; the reconciler's top-level deploy spawn path is retired by this change.
- 2026-12-16 human (owner ruling): vehicle — run it now, this ticket.
- 2026-12-16 plan: ONE chunk (L). The prose is pinned by the surface suites in the same repos that hold the sources, so source + pins + regeneration cannot split across commits — a one-sided landing is red by the repo's own gate (cf-254 wave precedent: `tests/pipeline-gates/validation-fix.sh` pins step-10 text).
- 2026-12-16 plan: the watcher launch takes the class variant on every lane class (`agent-dev-deploy-pr` on the `-pr` coords; no watcher on `-local` — there is no CI and no deployment there to watch). Rejected: launching `agent-dev-deploy` (commit-only) on `-pr` — its coordinator-committer shape contradicts the lane's push contract.
- 2026-12-16 plan (provisional, superseded by the batched round below): step-8b absorbs into step 10 on `-pr`; `-local` keeps 8b; the checked `Deployment` bit keeps the VERIFIED-depth meaning via the watcher's read-back.
- 2026-12-16 human (owner, batched answer round): all six questions ruled — Q1 ABSORB on `-pr` (-local keeps 8b unchanged); Q2 the checked `Deployment` bit NAMES THE DEPTH (watcher's read-back is the verification; unchecked `-pr` runs get the watcher, claim no verified depth); Q3 LEAVE the vestigial cleanup grants + follow-up (do NOT narrow in this chunk); Q4 NOT-landed once-ask dies both lanes, no agent removal path remains; Q5 owner-refined — bounded watch then "PR open, merge human-owned", never parks, PLUS the coord stays alive after hand-back ("Even after the merge the coord should stay alive. Frequently have follow up work.") — carried by the existing step-9 done-write doctrine (In-work until the user's explicit completion word), no new mechanism; Q6 content-landing gate KEPT as a reported fact. Plan approved on the fold-in; `plan_status: "approved"`.

## Deferred

- Narrowing the coord's now-vestigial `worktree_remove`/`session_move`/warm-opencode grants (Q3, owner-confirmed deferral) — permission-surface change with its own audit duty; follow-up ticket if the owner wants it.