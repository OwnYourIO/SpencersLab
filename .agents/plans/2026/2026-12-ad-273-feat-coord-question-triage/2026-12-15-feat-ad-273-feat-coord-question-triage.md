# PLAN: Coord question triage before asking the user; QUESTIONS.md ledger + PR record

feature: 2026/2026-12-feat-ad-273-feat-coord-question-triage
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Restructure the coordinator's question handling so every would-be user question is self-triaged through a five-rung ladder (research → placeholder → reversibility → planner judgement → only major arch/security bubbles) BEFORE it reaches the user, tracked in a per-ticket `QUESTIONS.md` ledger and mirrored onto every PR of the run.

## Out of scope

- The reconciler's breach machinery, the frozen stop-text spellings (byte-equal, never paraphrased), and the `Interactive` mode taxonomy itself.
- Any permission WIDENING beyond the four coord agents' `edit .agents/plans/**/QUESTIONS.md` rows; `question` stays allowed everywhere (the ladder moves WHEN, never WHETHER).
- Board structure, checklists, labels, rules (human-owned); `pipeline-kickoff`'s live questions; `scripts/provision-board.py`.
- Any change to what CI runs; only the prose contracts feeding them.

## Commands

- test: `bash tests/ad-273/surface.sh` (new suite; agent-test writes it, both chunks)
- regen: `npx --yes rulesync@37.0.0 generate && npx --yes rulesync@37.0.0 generate --check` (CI pins this pair, `.forgejo/workflows/rulesync.yaml:58`)
- suites (re-pin where this change moves pinned prose): `bash tests/agent-perms/surface.sh`, `bash tests/pipeline-gates/validation-fix.sh`, `bash tests/pipeline-push-pr/surface.sh`, `bash tests/agent-board-coord/rulesync-surface.sh`, `bash tests/agent-board-coord/gate.sh`, `bash tests/agent-board-coord/agents-md.sh`, `bash tests/coord-inwork/surface.sh`
- smoke (frozen stop-text integrity): grep the two sanctioned stop spellings across `.rulesync/skills/{boards,pipeline-push-pr}/SKILL.md` + the four coord agent sources — exactly two spellings, byte-equal in their homes, no third
- quality gate: `npx aislop ci --changes` (CI-side; touched prose must clear the floor)

Validation commands sit behind the `ask` row in unattended runs — an interactive session runs them, or they are reported not-run (never claimed as passing).

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | QUESTIONS.md ledger + coord write-scope widening | M | 1 | [] | — |
| C02 | Question-triage ladder + PR record + gate reconciliation | M | 2 | [C01] | C02's PR transport and ladder both name the QUESTIONS.md ledger C01 mints; the ladder's rung-2 placeholder and rung-4 records live in that format |

## Wave order

1. C01
2. C02

## Risks / assumptions

- Prose edits land with matching test re-pins in the same chunk (every pinned surface suite goes red otherwise — EXPLORE §5); twin law: the four coord agent sources' shared rows move in one commit per pair-kind.
- Cite-don't-restate: the ladder gets ONE authority (a new `pipeline-role-coord` section); `pipeline-gates`, `boards`, and the agent bodies cite it. The agent-board-coord body's batched-protocol restatement (~line 559) must be checked for drift in the same commit.
- Card item (5) tension (Q2): RESOLVED 2026-12-15 batched round — the card-checked set governs board runs: the plan-approval pause fires only when `Planning` is in the card's checked `Human in the Loop` set; non-board runs keep the always-on pause. C02's edit set follows this branch.
- QUESTIONS.md is greenfield (zero repo hits today); no existing template enumerates the templates/ dir, so adding a file breaks no pin — the new suite pins it instead.

## Open questions

One line per entry: every question planning raised and continued past rather than parked on, with the guess the plan was built on. The plan-approval round presents this list whole, in one batch; the answers come back the same way.

All seven were asked in the 2026-12-15 batched round; answers folded below (DECISIONS.md carries the rulings).

- **Q1 (EXPLORE unknowns / card tracking).** QUESTIONS.md as a new `.agents/plans/templates/QUESTIONS.md` template (coord still mints it per ticket) vs coord-minted ad hoc per folder with the format defined only in prose? — ANSWERED: template file YES, as guessed; C01 re-pins the template-folder surface test as planned — impact closed.
- **Q2 (card item (5) vs pipeline gate).** Does the plan-approval pause become conditional on the card's checked `Human in the Loop` set? — ANSWERED: CONFIRMED — board runs defer to the card-checked stop set (`Planning` checked ⇒ pause; unchecked ⇒ no ask); non-board runs keep the always-on pause. C02's edit set follows this branch (no fallback branch remains) — impact closed.
- **Q3 (EXPLORE gotcha 6).** Precedence between the triage ladder and the cf-259 `Interactive` modes? — UNANSWERED (user: "I don't understand this question"); the recorded best guess stands: ladder = WHETHER an ask becomes a user question at all; `Interactive` = CHANNEL (live question+push vs PR checkbox vs record-and-continue) for asks surviving rung 5; no mode cancels a pipeline gate — impact: one precedence sentence in C02 still lands, on the guess.
- **Q4 (card item (4) mechanics).** How does "hand the question to the planner for judgement" execute? — ANSWERED, AGAINST the best guess: DEDICATED PLANNER CONSULT — rung 4 launches/continues the `agent-plan` session for a judgement before proceeding (not Open-questions accumulation); the batched round stays the carrier for what remains genuinely unresolved after the consult. C02's rung-4 prose adjusted — impact: one extra launch/continuation shape in the ladder text; the accumulation law is untouched for everything the consult cannot settle.
- **Q5 (card "relevant questions/answers").** What rides the PR `## Open questions` block? — ANSWERED: every QUESTIONS.md entry becomes a box, ticked on resolution — impact closed.
- **Q6 (checklist round).** Type checklist is unchecked; is the ticket `feat`? — ANSWERED: feat; naming unchanged — impact closed.
- **Q7 (kickoff fact).** `kickoff.session_model` recorded as `gpu-ai/route:coord-easy` per the launch brief. — RESOLVED: the coord's session record confirms `gpu-ai/route:coord-easy`; STATE.json `session_model` stands.