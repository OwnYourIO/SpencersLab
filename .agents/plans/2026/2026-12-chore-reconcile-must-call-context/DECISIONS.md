# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Instruction-text-only ticket bound honored as hard scope: source `.rulesync/subagents/agent-card-reconcile.md` body + regenerated mirror, nothing else.

## Decisions
- 2026-12-18 plan: single chunk C01 — the source edit and `rulesync generate` ship together in one commit (the generated mirror is parity-pinned to its source; agents-sync step 3 diff law). Rejected: splitting source edit and regenerate into two chunks — an intermediate state where `--check` fails serves no reviewer.
- 2026-12-18 plan: inserted text is posture-level, naming the must-call set (`pipeline_status`, `pipeline_reconcile_state` read, live board read `preload_board` scoped In Process) and the notify-on-failed-read duty, and citing the /boards Reconcile section for mechanics. Rejected: restating read mechanics (fails the source's own L175/L212 posture-only law and exceeds the ticket bound). This resolves EXPLORE's scout flag without a coord decision.
- 2026-12-18 plan: insertion home is a new bullet in `## The reconciler (scheduled loop)` after L178 (EXPLORE §1), extending the existing `pipeline_status first` bullet rather than duplicating it; no second edit in the Compaction section unless dev finds the read-currency duty reads better as a rider there (S-sized latitude, same chunk). Rejected: editing L177 in place — additive bullet keeps the existing bullet intact and the diff reviewable.
- 2026-12-18 plan: notify leg needs no permission work — `question '*' allow` already exists in the frontmatter and card comments ride the existing handoff/comment surfaces (EXPLORE §1/§5). Rejected: any frontmatter edit (breaks the body-only bound and would churn the generated permission block).

## Deferred
- Mechanics-side reinforcement in the /boards skill's Reconcile section, if a later owner ask wants the fresh-read duty single-authored there instead of cited — out of this ticket's bound.