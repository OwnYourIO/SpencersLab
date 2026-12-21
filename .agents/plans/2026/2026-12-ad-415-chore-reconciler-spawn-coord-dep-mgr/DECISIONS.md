# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Agent-machinery prose work: sources in `.rulesync/` only, `rulesync generate` twice (second no-op), `git status` diff-hygiene, roster-pin suites (agent-narratives N13, cf267-spawn-docs s5, feat-step10-deploy-watch t4) as the validation.

## Decisions
- 2026-12-20 plan: `Coord`=Dep Mgr routing read as OVERRIDE of the Deployment-bit/variant sentence (a populated `Coord` dropdown selects the spawn agent; the bit/variant sentence governs the choice between the two board-coord defaults for non-Dep-Mgr cards) — rejected: compose (a checked bit giving dep-coord a PR end-state), because dep-coord is commit-only by definition (AD-379 Q5) and the owner ruling text ("set the initial session's agent to agent-dep-coord") is unconditional. Best guess; rides the batched round as Q1/Q2.
- 2026-12-20 plan: fix the stale `agent-board-coord-pr` name in the spawn-contract sentence being rewritten anyway (retired 2026-12-19 by AD-386 C04) — rejected: leaving it, because a touched sentence carrying a retired name is drift the next reader re-discovers. Best guess; Q3.
- 2026-12-20 plan: add the `agent-dep-coord` fleet-table row to the boards SKILL.md table AND the pipeline-role-plan table (the THREE-full-table-homes parity law; pipeline-role-coord already carries it) — rejected: boards-only (diverges the homes) and no-sweep (the ticket marks it excludable, but the roster change makes the omission a stale statement). Best guess; Q3.
- 2026-12-20 plan: update the permissions.md L29 creation-roster sentence in the same change (the same edit makes it false) and reconcile its stale "plus the post-final-review `agent-deploy`" leg with the retired deploy-spawn path — rejected: leaving it, parity-drift is the agents-sync skill's named failure mode. Prose only; no permission block moves.
- 2026-12-20 plan: LEAVE `agent-board`'s own direct-spawn default (boards SKILL.md L765, agent-board.md L151) untouched — the owner ruling names the reconciler spawn only; making the two spawn surfaces consistent is a follow-up card if the owner wants it (Q5).
- 2026-12-20 plan: the owner addendum (shell-restriction note) folds into THIS plan as chunk C02, not a second plan file (owner instruction); home = beside the "Agent-shell tooling recipes" bullet in overview.md — rejected: a Hard-rules bullet, because the note is grant-shape guidance, not a never/always floor.
- 2026-12-20 plan: chunking is C01 (M, routing across five source surfaces) + C02 (S, the rules note), C02 depends_on C01 — rejected: one merged chunk (the owner addendum is a separable concern with its own review story) and three chunks (C01's surfaces must land together — the roster statements contradict each other if split).

## Deferred
- agent-board direct-spawn default consistency (Q5) — batched round 2026-12-20: DEFERRED, no follow-up card creation needed (owner answer); noted here, not filed.

## Batched-round rulings (2026-12-20, owner answers — appended, history above untouched)
- 2026-12-20 cord: Q1 CONFIRMED OVERRIDE — Coord=Dep Mgr selects `agent-dep-coord` outright; the Deployment-bit/variant sentence keeps governing the non-Dep-Mgr default lane. The plan's override best guess stands.
- 2026-12-20 cord: Q2 OVERRULED — the checked `Deployment` bit / PR end-state DOES apply to a dep-coord spawn (the plan's commit-only best guess is rejected): the Deployment-bit wording must NOT be scoped to the default lane only; a dep-coord spawn with the bit checked reaches the PR end-state, its push legs riding its own `agent-dep-mgr`/`agent-deploy` launches per AD-379. C01's clause text and acceptance criterion 7 updated to carry this.
- 2026-12-20 cord: Q3 CONFIRMED YES to both — fleet-table sweep (agent-dep-coord row joins boards + pipeline-role-plan fleet tables) AND the stale `agent-board-coord-pr` name fix in the same pass.
- 2026-12-20 cord: Q4 CONFIRMED chore — slug stands.
- 2026-12-20 cord: Q5 OK — permissions.md roster sentence updated in this change; agent-board direct-spawn parity deferred, no follow-up card needed.
- 2026-12-20 cord: owner in-session addendum (shell-restriction note, C02) CONFIRMED as part of this plan.
- Plan finalization with these answers IS the approval record (the board run's HITL set does not include Planning) — `STATE.json` `plan_status: approved`.