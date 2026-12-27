# PLAN: AD-504 — Reorganize coordinators into one coord with a Coord dropdown, dep as review, and Initial/Final Deployment stages
feature: 2026/2026-12-ad-504-chore-single-coord
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Delete the three coord sources (`agent-board-coord`, `agent-variant-coord`, `agent-dep-coord`) into one `agent-coord` whose Coord-mode (`PR` / `Commit-only` / `Dependency`) is read from the renamed Coord dropdown (new option ids, with a transition read for the old ids during the live-board lag), make dependency work a `review-dependency` duty on `agent-review` that approves (the coord merges, dep lane only), delete `agent-test` entirely, and replace the `Test Writing` stage with `Initial Deployment` (first PR pointing the appset at the ticket branch via an explicit `revision:` field; the run proceeds on the branch and the merge is reported, not gated) and a set-back `Deployment` PR to `main`. Chunk validation is by the plan's Commands and CI read-back (`agents-push-pr` / `readonly-forgejo`), not a test-authoring session. `agent-card-reconcile` stays separate and shares tables only.

## Out of scope
- Deleting `tests/` folders or chart/container `tests/` suites — pin suites are re-pinned, never deleted (deleting the `agent-test` agent and its role skill is in scope; deleting test files is not).
- New CI (in particular, no new helm/chart PR workflow — the gap is named in `agents-push-pr`, DECISIONS D7).
- Merging outside the Dependency exception — every other lane's merge stays human-owned; the coord merges the dep lane only, after `review-dependency` approves, `agent-deploy` verification is green and release notes are present (DECISIONS D14, superseding D1).
- Live board rename / rules-artifact import — repo-side engine and artifacts land here; the owner applies them POST-BACKUP (DECISIONS D16, Deferred).
- Changing `agent-dep-mgr`'s changelog ladder content — `agents-role-dependency` survives as its cited home.
- Root-appset (`services/<cat>/prod/templates/appset.yaml`) branch lever — Initial Deployment is per-app only; until the Initial PR lands on `main` the root still reads `main`, which is a reported fact, not a stop (DECISIONS D17, superseding D6).

## Commands
- generate: `rulesync generate` then `rulesync generate --check` (run twice; second run must be a no-op) — export `PATH=$HOME/.local/bin:$PATH` first for any helm command.
- helm: `helm lint charts/base` and a scratch-copy render — `cp -a charts/base /tmp/opencode/ad504-render/base`, `helm dependency update` in the copy, `helm template base . --show-only templates/appset-charts.yaml` with a `revision:` override (RESEARCH round 2 method; a bare in-tree render fails on missing chart deps).
- provision dry-run: `python3 scripts/provision-board.py --dry-run --fixture tests/wekan-board-provision/fixtures/ai-dev-schema3-matching.json`
- stale sweep: `grep -rn 'agent-board-coord\|agent-variant-coord\|agent-dep-coord\|agent-dep-mgr\|agent-test\|agents-role-test' .rulesync scripts .opencode/plugin .agents/loops` — hits allowed only in legacy liveness lists, dated history, and tests C05 marks era-gated; the Coord old ids `coord-board-pr`/`coord-local`/`coord-dep-mgr` are allowed only in the transition read (DECISIONS D16).
- pin suites: `bash tests/agent-perms/surface.sh`, `bash tests/agents-map/surface.sh`, `bash tests/boards-map/surface.sh`, `bash tests/wekan-board-provision/surface.sh`, `bash tests/ad-415-spawn-routing/surface.sh`, `bash tests/cf178-checklist-law/surface.sh`, `bash tests/cf96-lifecycle/surface.sh`, `bash tests/agent-board-coord/gate.sh` (re-homed to `tests/agent-coord/` in C01), `bash tests/opencode/card-runner-core.test.ts` via the `tests/opencode` runner (see its README/package.json).
- quality: `npx aislop@0.20.0 ci --changes` (the PR gate shape; run locally as `npx aislop scan --changes` where the CI form is unavailable).

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | One coord: `agent-coord` source, Coord-mode contract, commands, gate, plugin lists | L | 1 | [] | Foundation — every other chunk edits prose that names the coord |
| C02 | Board/reconcile/intake: single-agent spawn, Coord→mode, transition read, no-card intake, in-place switch | M | 2 | [C01] | Spawn contract must name `agent-coord` (C01) before it can map Coord→mode |
| C03 | Dep as review: `review-dependency` approves, coord merges dep lane only, delete `agent-dep-mgr`, nightly walk re-home | L | 2 | [C01] | Coord roster in C01 names the dep lane; C03 replaces its worker with a review duty and moves merge authority to the coord (runs after C01, id order before C04's role-coord edits) |
| C04 | Initial Deployment: delete `agent-test`, `revision:` mechanism, stage rename, planner awareness, Testing section | L | 2 | [C01] | Needs the single Coord-mode step loop from C01; deletes the test session the old step 3 launched and rewrites the done-gate; runs after C03 in id order because both edit `agents-role-coord` |
| C05 | Coord dropdown mint (new ids) + pin-suite sweep + AGENTS.md + stale-reference close-out | M | 3 | [C01, C02, C03, C04] | Pins grade the final shapes; minting ids before C02–C04 land breaks their consumers mid-wave |

## Wave order
1. C01
2. C02, C03, C04 (independent of each other except the `agents-role-coord` writer order: C03 before C04; execution is still one session at a time)
3. C05

## Risks / assumptions
- The coord-mode push/commit law is launch prose, not a permission row (one static block cannot deny push per mode). A Coord-mode pin in `tests/agent-perms` asserts the prose, not a deny row (Q2, as guessed).
- The in-place switch is used directly (`POST /api/session/{id}/agent`), with spawn only as fallback if the call itself fails (Q3, owner overruled the proof gate). Permission/system-prompt re-evaluation after a switch is **unproven** — this plan does not claim it is proven; a switched session may keep the old permission posture, which is a recorded risk in FRICTION.md, not a gated check.
- Minting new Coord ids breaks every stored answer on existing cards (`coord-board-pr`/`coord-local`/`coord-dep-mgr`) unless the transition read (old id/label → new mode, single home in `boards-kickoff`) is kept during the live-board lag (Q4). Removing the transition read is a follow-up after the owner read-backs the live cutover, not part of this ticket.
- `helm template charts/base` needs `helm dependency update` in a scratch copy; C04's render tests must follow RESEARCH round 2's method or they fail on missing deps, not on the template.
- Initial Deployment proceeds on the branch without waiting for the human merge (Q10); until the Initial PR lands on `main` the root appset still reads `main`, so ArgoCD does not yet see `revision:` — reported at close-out, never a stop.
- Deleting `agent-test` removes the pre-dev test author and the `validation_at_fault` routing target: chunk validation becomes the plan's Commands run by dev, re-run by review, plus CI read-back on `-pr`; the `-pr` committers drop from four to three (coord, `agent-dev`, `agent-deploy`) (Q9).
- Live board state drifts from repo-side renames until the owner applies them; transition rules in `boards-lifecycle` keep old-shaped cards consumable.

## Open questions
None. Q1–Q14 were answered in the 2026-12-27 batched round (recorded in `QUESTIONS.md`, folded into `DECISIONS.md` D14–D18 superseding D1/D3/D4/D6 where they deviated from the draft guesses). Summary of the answers taken:

- **Q1** Mint `agent-coord` — as guessed (D2).
- **Q2** Yes, both: Commit-only = no coord push; Dependency = coord commit-only, `agent-deploy` pushes for verification (D2).
- **Q3** No proof gate: switch freely via `POST /api/session/{id}/agent`, spawn only as fallback if the call itself fails; permission re-evaluation risk recorded, not claimed proven (D15, superseding D3).
- **Q4** Mint new ids: `coord-pr` / `coord-commit-only` / `coord-dependency` for labels `PR` / `Commit-only` / `Dependency`; transition read maps the old ids to the new modes during the live-board lag (D16, superseding D4).
- **Q5** Yes: delete `agent-dep-mgr`, re-home the nightly walk to `agent-review` (review-dependency) (D5).
- **Q6** Coord merges (dep lane only), after `review-dependency` approves + deploy verification green + release notes present; `review-dependency` approves and WIP-flips, never merges (D14, superseding D1).
- **Q7** Branch name for `revision:` — as guessed (D6/D17).
- **Q8** Per-app only — as guessed (D6/D17).
- **Q9** Delete `agent-test` entirely; chunk validation by Commands/CI read-back; `-pr` committers become coord, `agent-dev`, `agent-deploy` (D17, superseding D6).
- **Q10** Proceed anyway: chunk work does not stop for the human Initial-PR merge; the merge is reported, not gated (D17, superseding D6).
- **Q11** Record-only no-op for Commit-only Initial Deployment — as guessed (D6).
- **Q12** All four required for no-card creation — as guessed (D8).
- **Q13** Yes: every coord user message ends `Card: <link>` / `PR: <link|none>` — as guessed (D9).
- **Q14** Yes: mint `board-rules-v13.00-initial-deployment.json` — as guessed (C04).