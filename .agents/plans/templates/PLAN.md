# PLAN: <title>
feature: <yyyy>/<yyyy-mm>-<type>-<slug>
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
<two sentences>

## Out of scope
- ...

## Commands
- test: `<cmd>`
- lint: `<cmd>`
- typecheck: `<cmd>`
- smoke: `<cmd>` (optional)

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 |       | S    | 1    | []         |                    |

## Wave order
1. C01
2. C02, C03 (independent; run in id order)

## Risks / assumptions
- ...

## Open questions
One line per entry: every question planning raised and continued past rather than
parked on, with the guess the plan was built on. The plan-approval round presents
this list whole, in one batch; the answers come back the same way. `None` when the
plan carries no open input.

- **Q<n> (<source>).** <question> — recommended/best-guess taken: <answer> — impact: <one line>
