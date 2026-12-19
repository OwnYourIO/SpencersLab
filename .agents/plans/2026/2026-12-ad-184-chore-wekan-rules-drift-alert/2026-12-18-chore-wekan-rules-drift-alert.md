# PLAN: Agent-context artifact — the git-canonical WeKan board-rules generation at kickoff
feature: 2026/2026-12-ad-184-chore-wekan-rules-drift-alert
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Give agent sessions the context they were missing: the repo's canonical board-rules
generation and the fact that the live board lags it. A canonical rules-snapshot/doc in the
repo — `charts/wekan/rules/AGENT-CONTEXT.md` — plus one read-order hook in the boards
skill, so any kickoff-reading agent sees BEFORE consuming checklist answers that: the
canonical generation is the artifact `charts/wekan/rules/README.md` §CURRENT names
(`board-rules-v12.99-hitl-corrected.json`, the engine's `RULES_ARTIFACT`), the live board
runs the older `kickoff-merge` generation, and the owner's re-import is a tracked pending
leg — so a stale-looking checklist vocabulary reads as the known generation lag, not as
drift to fix and not as a blocker.

**OWNER PIVOT (2026-12-18, QUESTIONS.md's DIRECTION PIVOT entry):** this ticket is NOT a
Forgejo job. No workflow file, no schedule, no script, no Actions secret, no automation of
any shape; the card description's "scheduled job" wording and the earlier Q1-Q5
job-shape answers are owner-superseded (history only). Drift detection is whatever agent
work surfaces.

Out of scope, stated up front: every automation surface of the dropped reframe (workflow,
script, secret, fence re-fences, test suites); no board mutation of any shape; no edit to
the four rules artifacts, the engine, or the README's lineage prose (the artifact points at
them, never restates them); every owner-side leg (the re-import itself stays the owner's).

## Commands

No chart, no script and no test suite in this ticket — the validation shapes are grep/text
fences, the rulesync drift gate and aislop (`PATH=$HOME/.local/bin:$PATH` per the repo's
tooling recipe):

- fences (this ticket's own):
  `grep -c "board-rules-v12.99-hitl-corrected.json" charts/wekan/rules/AGENT-CONTEXT.md` (≥1)
  and `grep -c "AGENT-CONTEXT.md" .rulesync/skills/boards/SKILL.md` (≥1) and
  `grep -c "AGENT-CONTEXT.md" charts/wekan/rules/README.md` (≥1)
- rulesync drift gate: `rulesync generate && rulesync generate --check` (the boards-skill
  hook ships with its regenerated `.opencode/skills/boards/` output; no rules source moves,
  so `AGENTS.md` must NOT change)
- regression (the touched-adjacent suites MUST stay green):
  `bash tests/wekan-board-provision/surface.sh && bash tests/wekan-board-provision/checklist-cutover.sh && bash tests/wekan-board-provision/lane-inert.sh`
  (the README + rules-dir additions are additive; lane-inert proves no Chart.yaml crept
  into `charts/wekan/`)
- quality: `npx aislop ci --changes` (CI gate), or `npx aislop <each touched file>` locally

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | `charts/wekan/rules/AGENT-CONTEXT.md` + the boards-skill read-order hook + the README pointer (docs-only) | S | 1 | [] | — |

## Wave order

1. C01 — one chunk, one concern: the artifact and the two pointers that make an agent meet
   it are one mergeable unit (an artifact no read-order points at is invisible; a pointer to
   no artifact is a dead link). Docs-only, so no interface/wave split exists to make.

## Risks / assumptions

- **The hook's placement is the load-bearing choice.** The boards skill (`.rulesync/skills/
  boards/SKILL.md`, generated into `.opencode/skills/`) is MUST-loaded at run start by both
  board-coord variants and the intake assistant, and its Card-driven kickoff section is
  exactly where the five standard checklist answers get consumed — the one point every
  checklist-reading agent passes. Alternatives rejected in DECISIONS (pipeline-kickoff
  hook, CARD.yaml annotation, agent-source load lists).
- **The artifact must not become a second truth.** It names the CURRENT artifact and the
  README section and states the consumption law (the card's live checklist answers stay the
  run's answers — the artifact governs vocabulary interpretation, never blocks a run, never
  mutates); the README §CURRENT stays the single lineage home and the artifact cites it.
- **The live lag is real and dated.** Live board = `kickoff-merge` generation; CURRENT =
  `hitl-corrected`, import status "not yet applied" (README §CURRENT). The artifact states
  this as a dated fact with a pointer, so a future re-import makes the artifact stale in
  ONE place a reader can find (the README section it cites), not scattered across prose.
- Assumption: no rules source (`.rulesync/rules/**`) moves, so the rulesync gate's `AGENTS.md`
  parity is untouched — verified by the Commands' `--check` leg.

## Owner legs (not agent-executable)

1. The standing parent leg, unchanged and now the ticket's whole remaining human work: the
   owner's re-import of `board-rules-v12.99-hitl-corrected.json` (cf-196 D21), with the
   README §CURRENT migration ORDER law. When it lands, this ticket's artifact needs its one
   dated-fact line refreshed (the artifact cites the README, so the refresh is one edit).
2. ~~Answer Q1-Q5~~ — moot by pivot (QUESTIONS.md, 2026-12-18).

## Open questions

One line per entry: every question planning raised and continued past rather than
parked on, with the guess the plan was built on. The plan-approval round presents
this list whole, in one batch; the answers come back the same way. `None` when the
plan carries no open input.

**All five former entries are SUPERSEDED BY THE PIVOT** (owner ruling 2026-12-18,
QUESTIONS.md's DIRECTION PIVOT entry): Q1-Q5 answered the dropped Forgejo-job reframe and
stand as history only. The pivot's own shape question (on-demand diff script | context
artifact only | keep CI job reframe) is ANSWERED — **context artifact only**. This
replan raises no new open input: `None`.

## Decisions & alternatives

See `DECISIONS.md` (D1-D13 the dropped reframe's history — detect-only, vocabulary
import, canonical side, matching law, env pair, exit codes, offline suite, alert-shaped
line, generation classification, chunking, schedule shape, suite split, lane-inert; D14
the pivot: what was dropped, why, and the context-artifact design).