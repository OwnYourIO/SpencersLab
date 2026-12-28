# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- 2026-12-26 · planner · Consolidated batched round for AD-504 (Q1–Q14 in the plan file `## Open questions`, best guesses taken per DECISIONS D1–D13) — options: approve as guessed | amend a guess | re-plan — taken: plan written on best guesses, draft pending the one batched round; no `question` call made by the plan session (no-questions rule) · resolved 2026-12-27 (batched round answered, folded below)

- 2026-12-27 · user (batched round) · Q1 single coord name — options: mint `agent-coord` | keep `agent-board-coord` — taken: Mint `agent-coord` (as guessed, DECISIONS D2) · resolved
- 2026-12-27 · user (batched round) · Q2 Coord-mode push law — options: Commit-only = no coord push + Dependency = coord commit-only with `agent-deploy` pushing | coord pushes in both modes — taken: Yes, both (as guessed, D2) · resolved
- 2026-12-27 · user (batched round) · Q3 in-place switch proof gate — options: require live-fire read-back + permission/skill re-evaluation proof | switch freely, spawn only as fallback if the call fails — taken: No proof gate — switch freely via `POST /api/session/{id}/agent`; permission re-evaluation risk recorded, not claimed proven (D15, superseding D3) · resolved
- 2026-12-27 · user (batched round) · Q4 Coord rename ids — options: keep live ids, rename labels only | mint new ids — taken: Mint new ids `coord-pr` / `coord-commit-only` / `coord-dependency` with a transition read for old ids during the live-board lag (D16, superseding D4) · resolved
- 2026-12-27 · user (batched round) · Q5 dep worker fate — options: delete `agent-dep-mgr`, re-home nightly walk to `agent-review` | keep `agent-dep-mgr` as worker — taken: Yes, delete and re-home (as guessed, D5) · resolved
- 2026-12-27 · user (batched round) · Q6 merge authority — options: `review-dependency` merges | coord merges dep lane only — taken: Coord merges (dep lane only, after `review-dependency` approves + deploy verification green + release notes present); `review-dependency` approves + WIP-flips, never merges (D14, superseding D1) · resolved
- 2026-12-27 · user (batched round) · Q7 `revision:` value — options: branch name | pinned SHA/tag — taken: Branch name (as guessed, D6/D17) · resolved
- 2026-12-27 · user (batched round) · Q8 root appset — options: per-app only | add branch lever to `services/<cat>/prod/templates/appset.yaml` — taken: Per-app only (as guessed, D6/D17) · resolved
- 2026-12-27 · user (batched round) · Q9 `agent-test` survival — options: keep authoring, move only first-PR duty | delete entirely — taken: Delete `agent-test` entirely; chunk validation by Commands/CI read-back; `-pr` committers coord/`agent-dev`/`agent-deploy` only (D17, superseding D6) · resolved
- 2026-12-27 · user (batched round) · Q10 Initial Deployment merge gate — options: stop until human merges Initial PR | proceed anyway, merge reported not gated — taken: Proceed anyway (D17, superseding D6) · resolved
- 2026-12-27 · user (batched round) · Q11 Commit-only Initial Deployment — options: record-only no-op | edit `revision:` locally — taken: Record-only no-op (as guessed, D6) · resolved
- 2026-12-27 · user (batched round) · Q12 no-card creation threshold — options: all four (goal, scope, type, inferable Coord) required | looser threshold — taken: All four required (as guessed, D8) · resolved
- 2026-12-27 · user (batched round) · Q13 card/PR link ending — options: every coord user message ends `Card:`/`PR:` (`PR: none` explicit) | close-out only — taken: Yes, every user message (as guessed, D9) · resolved
- 2026-12-27 · user (batched round) · Q14 wekan rules artifact — options: mint `board-rules-v13.00-initial-deployment.json` | hand-edit checklist vocabulary — taken: Yes, mint v13.00 (as guessed, C04) · resolved