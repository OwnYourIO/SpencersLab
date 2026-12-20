# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|coord|human), decision, alternatives rejected, why.

## Conventions
- Plan of record: `2026-12-19-chore-fine-tune-agent-board.md`. Chunk order C01→C04; C04 lands last so the rename sweeps C01-C03 content mechanically.

## Decisions
- 2026-12-19 plan: Item-1 enforcement is CONTRACT/BRIEF-level, not permission-row-level. Rejected: new permission rows (static rows cannot branch on git state); a new detection script (net-new machinery for one `git branch --show-current`). The existing `edit * deny` + `.agents/plans/** allow` rows stay byte-unchanged; the main-checkout carve-out lives in `pipeline-conventions` (single home) and is cited everywhere else.
- 2026-12-19 plan: detection signal = `git branch --show-current` == `main` in the scout's own working directory. Rejected: session `location.directory` (needs an API read the scout may not hold) and branch==worktree-basename (inverts the check through naming convention). A linked worktree can never hold `main`, so one signal covers "main branch OR main worktree".
- 2026-12-19 plan: restriction is CHECKOUT-based, not folder-based — on main the scout writes nothing even when a feature folder was handed; coord persists the findings. Rationale: the card names the failure mode as "a scout writing files on main", folder-presence does not change the checkout.
- 2026-12-19 plan: CLASS A strike keeps the spawn-shape sentence and removes the count cap (QUESTIONS.md:4 best guess); S6 kept; CLASS C untouched. Rejected: striking overview.md:228's whole sentence (it is the AGENTS.md spawn-authority description, load-bearing prose).
- 2026-12-19 plan: provider default — the ask is REMOVED, every entry assumes `Local` absent label/specific answer (QUESTIONS.md:7 resolved owner-directed). Rejected: keeping a silent one-time ask (the owner said "default ... instead of asking").
- 2026-12-19 plan: C04 planned against the best-guess rename/merge reading (`agent-board-coord-pr` → `agent-board-coord`, board `-local`/`-pr` merged), plain family untouched, loop files byte-frozen with the name leg owed to the owner. Rejected: planning the plain family's disposition (owner answer unresolved — guessing it risks a wrong retire).
- 2026-12-19 plan: twin-pair law replacement after the board-family merge = single source + generated twin, no pair; the law's prose narrows to the plain family only. Stated in the plan so the merge does not leave the law dangling repo-wide.

## Deferred
- (cleared 2026-12-19 — both items resolved by the batched round; see Decisions below)

## Batched-round resolutions (owner answers, 2026-12-19)
- 2026-12-19 human (batched round, folded by plan): Roster CONFIRMED — `agent-board-coord-pr` RENAMED to `agent-board-coord` keeping today's duties, PLUS `agent-variant-coord` = the merge/flexible one. Both survive. Rejected: the single-merged-name reading the garbled answer invited.
- 2026-12-19 human (batched round): the PLAIN family folds in too — `agent-coord-local` + `agent-coord-pr` fold into `agent-variant-coord`; all four coord sources retire. Consequence: the twin-pair law dies repo-wide; replacement = one source + generated twin per agent. The earlier "plain family untouched" deferral is RETIRED by this answer.
- 2026-12-19 human (batched round): the loop-file leg IS an agent edit — this run edits `.agents/loops/card-reconcile.md`'s agent-NAME rows only. NOTE: the edit ROTATES the `loopFingerprint`; fingerprint approval and every scheduler toggle stay OWNER-owned legs; the file's `model:` line and schedule stay byte-frozen. The run enables nothing.
- 2026-12-19 human (batched round): provider ask removed ENTIRELY (no label ⇒ assume Local, no question; label + specific answers/overrides still route) — confirms the C03 best guess.
- 2026-12-19 human (batched round): write restriction is CHECKOUT-based (on main the scouts never write even with a feature folder handed; coord persists in-message) — confirms the C01 best guess.
- 2026-12-19 human (batched round): detection signal deferred to the grounded-best ("branch --show-current is good too") — `git branch --show-current` == `main` stands; tests/agent-explore pin updates with it; no research round needed.
- 2026-12-19 human (batched round): S6 per-tick budget KEPT; overview.md:228 count-word struck with spawn-shape kept; test pins IN scope (B9 + explore t1/t4 move; card-runner g4 untouched); type = chore (names keep).

## C04 findings (coord-logged, 2026-12-19)
- 2026-12-19 coord (C04 dev handback): the loop-file name leg is VACUOUS — `.agents/loops/card-reconcile.md` carries NO coord name (its only agent name is the surviving `agent-card-reconcile`), so no edit was made, the `loopFingerprint` does NOT rotate, and the owed-owner-leg recorded in the batched-round resolutions above dissolves. The retired `.agents/loops/pipeline-worker.md` still names `agent-board-coord-pr` in its `agent:` row — dated history (`enabled:false`), logged as a Deferred observation, out of plan scope.
- 2026-12-19 coord (C04, citing chunks/C04.md): the twin-pair law's replacement LANDED repo-wide — the single-source/generated-twin law (one source per agent, one generated twin, no pair to move together), stated in pipeline-role-coord, overview.md and the permissions.md variant row; the law dies with the last pair, as the batched-round ruling required.
- 2026-12-20 human (owner ruling, catch-up topology): AD-386's consolidation GOVERNS the four legacy sources — main's AD-376 rename `agent-local-coord` (= `agent-board-coord-local` renamed) is SUBSUMED by `agent-variant-coord`; AD-376's C05 rewirings (AD-378 MUST-load, cf194 g4 pin, dispatcher) RETARGET to `agent-variant-coord`; `agent-dep-coord` SURVIVES (dep-lane coord, outside AD-386's four-source census). Post-merge roster: `agent-board-coord` + `agent-variant-coord` + `agent-dep-coord`. Rejected: the composed four-name roster (unruled third topology) and main-topology-wins (drops C04). The AD-386 roster ruling (2026-12-19 batched round) is the NEWER owner intent — AD-376 landed 01:46 UTC 2026-12-20, after it.