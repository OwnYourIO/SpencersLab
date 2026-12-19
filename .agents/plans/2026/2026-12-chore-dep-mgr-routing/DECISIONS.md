# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- All edits land in `.rulesync/**` sources ONLY, then `rulesync generate`; sources + generated surfaces commit together (repo hard rule — never hand-edit generated surfaces).
- Twin law: shared rows/wording move on BOTH halves of each coord pair (`-local`/`-pr`) in one commit; the four coord files' dep-mgr comment + roster lines are byte-identical and move together.
- The amendment is VISIBLE: every reworded site names AD-296 C12 as the prior ruling and AD-347 as the amending one (the card requires the prior ruling be named, not silently overwritten).

## Decisions
- 2026-12-18 plan: D1 — one chunk (C01), S size: the whole amendment is wording + one routing-duty sentence across three shapes in ~6 source files plus regeneration; splitting it would break the twin law's one-commit discipline for no reviewability gain. Alternatives rejected: two chunks (sources / regenerate) — regeneration cannot land apart from its sources by repo law.
- 2026-12-18 plan: D2 — card ask (b) answered NO to a new Stage-map/coord-loop routing leg: the fall-through is closed by amending the coord's routing duty (dep work → agent-dep-mgr by default); the dep-mgr-lane exception surfaces (`pipeline-role-test` L30, `pipeline-role-coord` step 3, `boards` Stage-map Test Writing row) already carry the lane behavior. Alternatives rejected: a new Lifecycle/Stage-map stage for dep work — `boards`-owned redesign, gold-plating the Easy card, and it would touch the twelve-name roster + provision artifacts.
- 2026-12-18 plan: D3 — the nightly scheduled walk stays excluded: the amendment governs coord-ROUTED dep work only; "the nightly walk itself is the scheduled run's" survives at every reworded site. Alternatives rejected: folding the nightly walk into the coord's default route — contradicts the AD-296 C12 scheduled-run architecture.
- 2026-12-18 plan: D4 — fleet-table "For" cells for `agent-dep-mgr` (three full-table homes) stay unchanged: they describe what the agent is for and remain accurate. Alternatives rejected: re-wording the cells to name the default route — cosmetic, gold-plating.
- 2026-12-18 plan: D5 — no explicit "never route dep work to planner" deny sentence: EXPLORE §5 grounded zero dep→planner routing text anywhere; the default-routing wording is the honest amendment and a deny sentence would legislate against a route that was never written. Alternatives rejected: adding the deny sentence — fabricates a premise the exploration disproved.
- 2026-12-18 plan: D6 — the run's Test Writing adds one small pin, `tests/agent-dep-mgr/ad-347-routing-posture.sh` (sibling precedent: `ad-320-worktree-context.sh`): asserts the old "ONLY on request" / "only as a launch you make on request" posture wording is GONE from sources AND mirrors and the new default-routing wording (naming AD-347 + AD-296 C12) is present in all three shapes on source and mirror in lockstep. Alternatives rejected: no test at all — an untested wording amendment is exactly what later sweeps silently re-overwrite.

## Deferred
- If the owner later wants an explicit dep-mgr STAGE (not just routing posture), that is a follow-up card touching the `boards` Stage map + roster (D2).