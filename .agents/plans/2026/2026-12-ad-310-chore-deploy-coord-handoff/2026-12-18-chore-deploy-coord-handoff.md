# PLAN: Deploy↔coord final handoff — the message leg (AD-310)
feature: 2026/2026-12-ad-310-chore-deploy-coord-handoff
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Give the deploy watcher a mechanical hand-back-to-coordinator leg: when its fix is NOT done and the work must go back, `agent-deploy` messages the parent coordinator session through the session-API prompt route (the reconciler's synthetic/queue delivery shape) in ADDITION to its RESULT block, so the coordinator actually receives the findings-and-ask instead of relying on RESULT text alone. Degrade to RESULT-only (and say so) when `kickoff.coord_session` is null. Owner addendum (second round, 2026-12-18, recorded in HANDOFF.md): work the coordinator RECEIVES via this handoff is executed UNDER the coord and its own subagent launches within the same run — never handed to another session, never an independent top-level run.

## Out of scope
- No charts/containers/services changes; agent-context prose + permission rows only.
- No change to the coord family's own `opencode api` grants or their prose scope (receiver side UNCHANGED as grants — the watcher is the sender). The addendum's receiver-side behavior (received work executed under the coord and its own subagent launches, never another session or an independent top-level run) is a step 8b/10 prose edit in `pipeline-role-coord` — the single authored home for that sentence; every other touching home cites it (DECISIONS D7).
- No `agent-dependency-manager` grant: its scheduled walk with no coordinator stays RESULT + card comment (its cell says so); the new rows are deploy-ONLY, excluded from its parity delta.
- No catch-up-duty trigger changes (reconcile conflict prompts still arrive launch-shaped, per `pipeline-role-deploy`).
- No new runtime behavior tests — this is a prose/permission surface; validation is the surface suites + rulesync idempotence + aislop.

## Commands
- test: `bash tests/agent-deploy/surface.sh && bash tests/agent-dependency-manager/surface.sh && bash tests/agent-perms/surface.sh && bash tests/ad296-questions/surface.sh && bash tests/feat-step10-deploy-watch/surface.sh`
- lint: `rulesync generate && rulesync generate --check` (idempotence; source + generated mirrors committed together)
- quality: `npx aislop <each touched .rulesync/ and tests/ file>` (CI runs `aislop ci --changes` on the PR)
- grep (mirror parity): `grep -c "opencode api post /api/session/\*" .opencode/agents/agent-deploy.md` ≥ 1 after generate; the three amended skill mirrors under `.opencode/skills/` match their sources byte-for-byte per rulesync output.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Message leg: agent-deploy rows + contract prose + channel-table exception + parity-test deltas | M | 1 | [] | — |

## Wave order
1. C01 (single chunk). One chunk on purpose: the parity pins force the pieces into ONE commit — `tests/agent-deploy/surface.sh` t1 grades agent-deploy = agent-dev + an ENUMERATED sanctioned delta, and `tests/agent-dependency-manager/surface.sh` G2 grades dep-manager = deploy minus an enumerated delta; adding the two `opencode api` rows without the test-delta extension in the same commit reddens both suites, and `rulesync generate` must ship source + mirrors together (repo hard rule).

## Risks / assumptions
- Assumption (from EXPLORE.md, verified against sources): agent-deploy carries NO `opencode api` row today; its `shell '*' ask` baseline denies the call unattended (`pipeline-role-coord` line 75: ask-as-deny). The fix is two scoped allow rows mirroring `agent-fuser.md` lines 302-307 — the only existing parent-message precedent (`pipeline-role-fuser` step 9's read-then-message).
- Risk: widening the grant surface. Mitigation: rows are the narrow fuser spelling (`opencode api get /api/session*`, `opencode api post /api/session/*`), deploy-only, delta-enumerated in both parity suites; A25/canonical-floor arms are git-only and untouched.
- Risk: colliding with the Question-channel table's standing "deploy → RESULT open_questions" answer. Mitigation: the exception is a NAMED prose note under the table, single-authored in `pipeline-conventions` (its home), scoped to the route-back-ask shape; `tests/ad296-questions` Q2 (table single-authored, citers carry no second copy) stays green because no citer gains a table-shaped row.
- Assumption: the message-leg trigger is a hand-back that carries WORK back (non-clean-DONE: NEEDS_INFO, route-back ask, findings needing refinement) — a clean verified-complete DONE hand-back stays RESULT-only. See Open questions Q2.
- `kickoff.coord_session` is written by the planner/coord at folder creation (`pipeline-kickoff` line 34); a Kickoff-leg-unchecked run leaves it null → the degrade path is the designed behavior, not a failure.

## Open questions
- **Q1 (planner reconciliation — channel table).** How does the route-back MESSAGED ask reconcile with the standing "test / dev / deploy / review → RESULT open_questions — coord routes" row? — recommended/best-guess taken: a named-exception prose note under the table in `pipeline-conventions` (the table's single-authored home), scoped to the route-back-ask shape ONLY; the row answer itself never moves (ordinary RESULT questions are unchanged) — impact: none; alternatives (moving the row) rejected in DECISIONS.
- **Q2 (planner judgment — trigger scope).** Does the message leg fire on EVERY hand-back or only when work goes back? — recommended/best-guess taken: only hand-backs that carry work back (non-clean-DONE: NEEDS_INFO / route-back / findings-for-refinement), per the directive's "the fix is NOT done and the work must go back"; clean DONE stays RESULT-only — impact: bounds the new API traffic; a coord that wants DONE-notified can say so and the sentence widens in one place.
- **Q3 (planner judgment — both duties).** The directive names the watcher; does the `-local` step-8b fixer get the leg too? — recommended/best-guess taken: yes, one contract sentence covers both duties (the hand-back contract is single-authored in `pipeline-role-deploy` and both duties hand back through it) — impact: none beyond the same sentence; dep-manager remains excluded (Q-decided in DECISIONS).

## Decisions & alternatives
See `DECISIONS.md` (D1 additive-not-replacement, D2 named-exception placement, D3 fuser-mirror rows deploy-only, D4 STATE.json parent-id source, D5 single chunk, D7 received-work-stays-under-coord).