# QUESTIONS.md — append-only question ledger (coord-worn)

Batch run 2026-12-19: AD-376 (anchor) + AD-377/378/379/380/381/382/383, one session,
one plan pass. Entry shape: `<PLACEHOLDER>` value, question, best guess taken, impact.

## Q1 — one-card-per-session registration vs 8-card batch shape — ANSWERED (owner, live question, 2026-12-19)
- Placeholder: batch folder/worktree/branch named from the anchor card's slug `ad-376-feat-mcp-board-coord-batch`.
- Question: `pipeline_claim` refuses a second card per session (`already_held`) and the claim-before-move law gates each card's Executing move on its own registration — the owner's 8-card batch names one session.
- Answer taken: **anchor-claim AD-376 only** (owner ruling via the sanctioned question). This session orchestrates all 8; the other 7 carry no registry rows — intake rides HANDOFF.md + card comments; each card moves Executing→Review as its work lands; tension recorded here and in DECISIONS.md D1.
- Impact: none on code; board bookkeeping for 7 cards runs without registry rows by owner ruling.

## Q2 — batch Type unchecked → slug type segment is a best guess — PLACEHOLDER
- Placeholder: `feat` (batch is feature-dominated: 6 feat, 2 chore-class; anchor AD-376 is a feat).
- Question: per-card Type items are all unchecked; the slug's type segment and the per-card chunk typing rest on the plan's judgment.
- Best guess: `feat` for the batch slug; per-chunk types assigned by agent-plan from card content.
- Impact: folder/branch naming only; renames later would churn minted surfaces — confirm in the batched round.

## Q3 — provider assumption Local — PLACEHOLDER
- Placeholder: provider `Local` for every tier (owner ruling: "assume Local unless the batched round rules otherwise").
- Question: cards are unlabeled; AD-308's ask-on-unlabeled normally fires per card, but the owner pre-ruled Local for this batch.
- Best guess: Local; blank Model(s) still means inherit (no `model` passed) — Local routes alias lanes, it never picks a model.
- Impact: model routing at launch only.

## Batched round 2026-12-19 (plan Q1–Q11) — ANSWERED (owner, live question round)
- Q1 slug type: KEEP `feat`. Q2 Model option set: **KEEP Medium** (add Fast, keep the eight + Medium — spec/live drift resolved by adding Medium consistently). Q3: rename LIVE field to spec spelling `Parallel Sessions` via the new verb. Q4 sweep labels: **creation + later apply** (widened). Q5: single `agent-dep-coord`. Q6: plan's guess (reads original folder + variant asks; registers vs VARIANT card). Q7: appVersion rider INCLUDED. Q8: **converge on `read *`** (widened). Q9: **full block every message** (widened; trimming strategy lives in the block). Q10: per-card trailer. Q11: dep-coord joins all four rosters.
- Planning lane: route:plan confirmed (`gpu-ai/qwen3.8-flash-next-radiance-tp1`) per owner replan directive (DECISIONS D5); all other roles inherit.

## Q12 — 2026-12-19 — test-tree re-pin outside C02's Files-in-scope — PLACEHOLDER (coord-routed)
- Placeholder: the re-pin of `tests/pipeline-models/surface.sh` + `tests/ad308-fine-tune/surface.sh` (old field-vocabulary prose) rides the C02 sweep.
- Question (test session's): coord should route — dev-alongside-prose vs follow-up test pass.
- Rung taken: reversible + planner-judgment without user — C02's docs sweep is exactly the prose change these window arms pin; routing the re-pin INTO C02's dev launch (same commit as the prose) keeps the tree green-at-landing and needs no second pass. Recorded here; unwinds if C02's diff balloons.
- Also recorded from the test hand-back: (a) 45-file mechanical test-tree rename done test-side (deviation 1 — L4 census coherent); dev's remaining re-pin surface is scripts/, plugin rosters, generated surfaces; (b) wave-order cross-chunk reds attributed at each chunk gate; (b11 pre-existing red at base, attributed not fixed); (c) C03 skill-name guess `pipeline-model-map` review-fixable (rides PR #472's Open questions); (d) Coord backfill neutral value unruled — apply-readback excludes Coord until ruled.

## Q13 — 2026-12-19 — C04 test-lane re-pins + N6 base-freeze — PARTIALLY OPEN (owner leg)
- Routed to test_session (mechanical, one commit): (1) board-context.sh t6 QUAD → 5-name + count==5; (2) agent-perms A26 own_role() += agent-dep-coord→pipeline-role-coord branch; (3) cf197 V2_SPLIT 19→20 anchor + dated inventory line.
- OWNER LEG (rides PR #472 Open questions): (4) agent-narratives N6 fail-closed base-freeze needs owner re-adjudication for post-fork-created coord sources (same class the suite already records for agent-card-reconcile) — not agent-fixable.
- Trailer ruling: Q10 per-card trailer CONFIRMED by this chunk's practice — C04's commit carries `Card: AD-379`; the coord launch brief's AD-376 wording was the error, commit stands unamended.
- Owner-lane legs from the C04 repair (ride PR #472 Open questions at close-out): (i) `tool_output.max_bytes` 205000 cap raise — cf197 t19 pre-existing red (boards payload 199041 + 10000 headroom > cap, true at base); (ii) boards ratchet re-set 183022→198984 (dated attribution in-file) — coord/owner review. Repair commit 48274e4fe; C05's conversion turns the eight AD-380 lag-skips into graded arms — read the skip lines at C05's gate.