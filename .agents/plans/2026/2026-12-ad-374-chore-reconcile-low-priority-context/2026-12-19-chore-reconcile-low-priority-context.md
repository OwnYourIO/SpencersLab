# PLAN: Reconcile agent — Low Priority in the reconcile walk's considered context

feature: 2026/2026-12-ad-374-chore-reconcile-low-priority-context
card: `CARD.yaml` — board run; coordinator-written at kickoff. Read after `STATE.json`.

## Goal

Make the reconciler's per-tick considered context include the Low Priority list as
REAL pickup eligibility: every tick the reconciler evaluates Low Priority membership
and its eligible cards — renovate/tracking artifacts included, per the owner's Q2
overrule — join pickup under the existing walk/spawn law (S6's one-spawn-per-tick,
repo/registration/dependency gating), and the boards skill source SAYS Low Priority
cards are considered/pickable instead of "picked up last … skipped tick after tick".
Shape stays the bounded per-tick consideration pass (owner Q1 = (c)); the walk's
literals, S7 and the loop file stay byte-identical.

## Out of scope

- Any walk-ORDER change (the Rework → Not Started → Low Priority literals stay
  byte-identical in every home; S7's sentence stays byte-identical — cf194/c09's
  exactly-once pattern untouched, so NO re-pin of rulesync-surface c10/c16,
  agents-md c3 or cf194 c09 is needed; the new suite HOLDS them green instead).
- Any separate Low Priority spawn rule or eligibility criterion beyond the existing
  gates (owner Q2: "no separate Low Priority spawn rule beyond existing walk/spawn
  law") — the pass reuses them, it never adds one.
- `.agents/loops/card-reconcile.md` body (no loopFingerprint rotation — the owner's
  Q2 answer does not force a loop-file edit: the pass lives in the boards skill
  source the reconciler cites).
- `pipeline-role-dependency` / `agent-dep-mgr` posture text — the pass reconciles the
  tracking-artifact posture BY CITATION (dep-mgr's authoritative work list stays the
  forge PR read; the cards are the board-side view coord pickup consumes, which is
  exactly the AD-298 Destination sentence the owner left unchanged in Q4).
- The AD-298 Destination exception sentence (L724) — owner Q4: leave as-is (pinned
  by tests/ad-298 t4).
- The live board (list drift, the drifted control card in Not Started, "Resume
  Later") — board-side, owner-owned.

## Commands

- test: `bash tests/ad-374/surface.sh` (new suite; agent-test writes it — see C01 Tests)
- regression (must stay green unmodified): `bash tests/cf194/c09-boards-prose.sh` &&
  `bash tests/agent-board-coord/rulesync-surface.sh` &&
  `bash tests/agent-board-coord/agents-md.sh` && `bash tests/ad-298/surface.sh`
- generate: `rulesync generate` then `rulesync generate --check`; a second
  `rulesync generate` must be a no-op (idempotence); `git status` after generate shows
  only `.opencode/skills/boards/SKILL.md` (+ the ticket folder's own files).
- guard: `git diff --exit-code -- .agents/loops/ .rulesync/skills/pipeline-role-dependency/ .rulesync/subagents/agent-card-reconcile.md`

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Low Priority consideration pass + pickup-eligibility statement (boards skill) | M | 1 | [] | single subsystem; source + generated mirror + tests land together (parity pins) |

## Wave order

1. C01 (alone).

## Risks / assumptions

- The new paragraph's wording must not duplicate any pinned literal — above all the S7
  pattern `entered only when Not Started is empty` must stay exactly-once in both
  source and mirror (tests/cf194/c09), and the pass must not introduce a second
  `Rework → Not Started → Low Priority` sequence copy outside the walk's own homes.
  The test needles are the contract; wording is dev's.
- RESOLVED (Q1/Q2 batch round): shape (c) bounded consideration pass; tracking cards
  ARE pickup-able — the pass evaluates Low Priority membership per tick and eligible
  cards (existing repo/registration/dependency gating, no new criteria) enter pickup
  under the existing walk/spawn law (S6's single slot, existing spawn contract). The
  source must SAY the cards are considered/pickable — the L14 enumeration gloss is
  amended (verified unpinned: no test pins "picked up last"/"deprioritised work";
  c10 scopes the Card pickup passage, c16 the agent/command literals, c09 the S7
  pattern — none touched, so NO re-pin of the existing suites is needed; the new
  tests/ad-374 suite holds them green).
- Dep-lane reconciliation (Q2 + Q4): the AD-298 Destination sentence stays and is
  now TRUE — tracking cards are consumed by coord pickup; a coord run on a
  dependency-tracking card routes the dep work per the coord family's default
  routing (agent-dep-mgr), and dep-mgr's authoritative work list stays the forge PR
  read (pipeline-role-dependency cited, never edited).
- RESIDUAL design note (flagged, not silently decided): the owner's Q2 wants the
  cards consumed; Q1=(c) + "no separate Low Priority spawn rule" keeps the walk's
  deprioritised ORDER — so while Not Started holds an eligible card, the walk's
  higher-list find still takes the tick's single S6 slot, and the pass's delivered
  delta is per-tick evaluation + stated eligibility + reporting (`lowprio=` counter),
  with consumption proceeding as the higher lists drain or turn ineligible (the
  drifted control card in Not Started is board drift, owner-side). Best guess taken:
  this reading; impact: an owner answer of "Low Priority cards must be able to WIN
  the slot over an eligible Not Started card" is an S7/ordering amendment — a
  follow-up ruling outside this chunk's byte-frozen S7, not absorbable here.

## Open questions

All four carried questions were answered in the 2026-12-19 batched round; the
answers are folded above and recorded in `QUESTIONS.md`. Residual:

- **Q5 (residual of Q2, flagged in Risks).** Slot priority between an eligible
  Not Started find and eligible Low Priority candidates under the single S6 slot —
  recommended/best-guess taken: **walk order stands** (deprioritised ordering
  preserved; the pass delivers evaluation + eligibility + reporting, consumption as
  higher lists drain) — impact: the opposite reading is an S7/ordering amendment
  needing a fresh owner ruling, not this chunk.