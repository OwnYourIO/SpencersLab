---
name: pipeline-conventions
description: Shared operational contract of the agent-* pipeline — plan-folder layout, file semantics, read order, and the RESULT handoff block. MUST-loaded by every pipeline agent at run start; never auto-selected.
targets: ["*"]
disable-model-invocation: true
metadata:
  opencode/autoinvoke: "false"
---

# Pipeline shared conventions

The operational contract for every `agent-*` pipeline session.

## Plan folders

Every feature gets its own folder under the plan root `.agents/plans/`, named `<yyyy>/<yyyy-mm>-<type>-<slug>/` (e.g. `.agents/plans/2026/2026-10-feat-searxng-rate-limits/`), where `<type>` is one of feat|bug|debug|dep|refactor|chore|docs:
- The plan file (`<yyyy-mm-dd>-<type>-<slug>.md` — the `templates/PLAN.md` boilerplate, renamed on copy) is the plan of record: goal, scope, chunk table, order/waves. Everyone reads it; only plan/coord write it. The one sanctioned second plan file is `<plan-file>-fusion.md`, written by `agent-fuser` when parallel runs of the ticket are fused; the base session executes it as a replan.
- `STATE.json` — machine state: feature folder, current wave, per-chunk status, retries, verdicts, last handoff. Only coord writes it. Its `updated_at` is a displayed stamp, so it follows the workspace clock — workspace-local ISO-8601 WITH offset, the UTC `Z` form when `$TZ` is unresolvable (cf-96 OQ4) — and never an epoch-ms value, because instants are values, not stamps.
- `DECISIONS.md` — append-only log of decisions, rejected alternatives, conventions. Read it before acting; add to it only if you are plan or coord.
- `RESEARCH.md` — optional: the deep-research summary `agent-research` writes on demand, next to the plan file (findings with sources, contradictions, implications for the plan). Everyone reads it at run start if it exists.
- `EXPLORE.md` — optional: the exploration summary `agent-explore` writes next to the plan file before research and planning (grounded file locations, MCP/cluster ids, call shapes, gotchas). Everyone reads it at run start if it exists.
- `FRICTION.md` — append-only friction log: what blocked or slowed agents down, each with the resolution used. Everyone reads it at run start so known workarounds are not rediscovered; agents report new items via RESULT `friction:`; only coord appends.
- `QUESTIONS.md` — append-only question ledger: every question the coord considered while triaging it, with its options and the answer taken. Only coord writes it; it is minted into the ticket folder at intake from `.agents/plans/templates/QUESTIONS.md`. Everyone reads it at run start so a recorded question is never re-asked.
- `chunks/<chunk-id>.md` — one file per chunk: tasks, files in scope, acceptance criteria, test list, review notes.
- `CARD.yaml` — board runs only: the card this run holds — request text, checklists, labels, edges, slug stack; coordinator-written at kickoff (from one `get_card_details` call), reconciler-refreshed on human changes. A non-board run has no card and no such file. The format's single normative home is the `wekan-mcp` skill's Card details block section — cited, never restated here.
- `STATE.json` `kickoff.session_model` and `kickoff.resolved_models {route, plan, code, context}` — coordinator-written machine state (cf-178): the session record read once at Hand-off (the `pipeline-kickoff` skill owns the read), carrying what the run ACTUALLY runs on — the session's own model, the alias route (or `inherited`), the resolved plan/code ids, and the declared-vs-effective context pair. Every later agent READS these instead of re-deriving model facts from memory or prose; only coord writes them. The template line-set lives in `.agents/plans/templates/STATE.json`; the resolution law lives in `pipeline-models` (Routes).

Blank templates live in `.agents/plans/templates/`; `agent-plan` copies them into the new feature folder.

## Files are the bus

You never receive another agent's conversation and you must not assume shared memory. Read first, then act:
1. `STATE.json` (inside the feature folder)
2. `CARD.yaml` (board runs only, if it exists — the card this run holds; a non-board run has no card and reads straight to the chunk file)
3. the chunk file you were given
4. the parts of the plan file you need
5. `DECISIONS.md`
6. `RESEARCH.md` (if it exists — research grounded upstream of you)
7. `EXPLORE.md` (if it exists — exploration grounding from `agent-explore`)
8. `FRICTION.md` (known workarounds — do not rediscover them)
9. `QUESTIONS.md` (questions already considered and the answers taken — do not re-ask them)

## RESULT block

End every hand-back with exactly this block (the coordinator parses it):

```
RESULT
status: DONE | BLOCKED | NEEDS_INFO | CHANGES_REQUESTED
chunk: <chunk-id, "plan", or "fusion">
files_changed: [<paths>]
commands_run: [<cmd> => pass|fail]
deviations: <anything you did differently from the chunk/plan, or "none">
friction: <one line per item: what blocked/slowed the run + resolution used, or "none">
open_questions: <questions for coord/human, or "none">
next_suggested: <what you think should happen next, one line>
```
