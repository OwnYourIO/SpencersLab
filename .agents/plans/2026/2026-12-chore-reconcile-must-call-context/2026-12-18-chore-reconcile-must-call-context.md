# PLAN: Reconciler must make fresh context reads before acting (AD-307)
feature: 2026/2026-12-chore-reconcile-must-call-context
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Add instruction text to the `agent-card-reconcile` source (`.rulesync/subagents/agent-card-reconcile.md`) mandating that, before acting on a tick, the reconciler makes fresh context reads — at minimum `pipeline_status`, `pipeline_reconcile_state` (action: read), and a live board read (`preload_board` scoped In Process) — and that if ANY of those reads fails it must NOTIFY THE USER (question / card comment naming the failed read) instead of acting on stale, remembered or degraded state. Then regenerate the generated mirror via `rulesync generate` and verify the two-file diff.

## Out of scope
- `.agents/loops/card-reconcile.md` stays byte-frozen (scope bound) — no edit, and it must not appear in the diff.
- No permission changes of any kind (frontmatter untouched; the notify leg rides the existing `question '*' allow` + card-comment surfaces — EXPLORE §1/§5).
- No `question-notify` plugin changes.
- No mechanics restatement: the inserted text is posture-level and cites the /boards skill's Reconcile section as the mechanics authority (the source's own law at L175/L212); naming the must-call verbs is posture, shaping HOW those calls fire is mechanics and stays in /boards.
- No edits to any other agent source, command, or generated surface beyond the one generated mirror.

## Commands
- generate: `rulesync generate` (writes `.opencode/agents/agent-card-reconcile.md` from the edited source)
- check: `rulesync generate --check` (must report up-to-date, exit 0 — passes at f1be4340f today, EXPLORE §3)
- idempotence: run `rulesync generate` a SECOND time; it must be a no-op (`git status --porcelain` unchanged after it)
- diff gate: `git status --porcelain` shows exactly `.rulesync/subagents/agent-card-reconcile.md` + `.opencode/agents/agent-card-reconcile.md` (plus this ticket folder); `.agents/loops/card-reconcile.md` must NOT appear
- content gate: grep the generated mirror for the must-call set and notify duty — `pipeline_status`, `pipeline_reconcile_state`, `preload_board`, `In Process`, and a notify/failed-read phrase — all present, and the source body lines 161+ remain byte-identical to generated lines 124+ shape (body verbatim, EXPLORE §2)
- quality: `npx aislop ci --changes` on the touched files (repo law: AGENTS.md "Comments and code quality")

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Fresh-read-before-act + notify-on-failed-read instruction (source edit + regenerate + verify) | S | 1 | [] | — |

## Wave order
1. C01 (single chunk: the source edit and the generated mirror are ONE commit — parity pins force the two files to land together, agents-sync "Editing the pipeline" steps 2–3).

## Risks / assumptions
- The rulesync output transforms frontmatter but carries the BODY verbatim (EXPLORE §2), so a body-only edit keeps the diff to the source + its one generated mirror; a frontmatter touch would churn the permission block — avoided by the body-only bound.
- Scout flag resolved (EXPLORE open_questions): the posture-only law at L175 does NOT block the ask, because the ticket's own required content (the three must-call verb names + the notify duty) is posture; if dev finds the notify leg needs mechanics the source may not restate, the resolution is citation of the /boards Reconcile section, not mechanics text (no coord decision needed — recorded in DECISIONS.md).
- rulesync 37.0.0 on PATH without export (EXPLORE §3); unlike helm, no `~/.local/bin` dance needed.

## Open questions
None — the launch brief answers every gap (Type=chore, slug, provider, models, lane `-pr`, interactive Real Time); the QUESTIONS ledger is empty and the one scout flag is resolved above.