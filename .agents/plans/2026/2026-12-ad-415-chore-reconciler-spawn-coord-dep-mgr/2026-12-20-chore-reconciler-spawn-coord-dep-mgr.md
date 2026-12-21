# PLAN: reconciler spawn routing — Coord=Dep Mgr cards spawn agent-dep-coord (+ shell-restriction rules note)
feature: 2026/2026-12-ad-415-chore-reconciler-spawn-coord-dep-mgr
card: none — this folder has no `CARD.yaml`; the card snapshot rides the launch brief (AD-415, board TNQJ2BrXenZovngTS).

## Goal
When a card's `Coord` dropdown is set to `Dep Mgr` (option id `coord-dep-mgr`), the reconciler's spawn must create the session with `agent` = `agent-dep-coord` (AD-379 dependency-lane coordinator) instead of the `agent-board-coord` default, with `agent-board-coord` staying the default for every other pickable card. Second, owner addendum (2026-12-20, direct instruction): a short note in the rules source stating that agent-session shell usage is restricted — the permission matcher reads command text as literal prefixes, so pipes / `&&` / `;` / `$(...)` fall outside scoped allow rows and get denied — and that agents should prefer dedicated tools (MCP tools, `read`/`edit`/`write`, `execute`/Code Mode for `pipeline_*`) over shell whenever a tool covers the need.

All edits land in `.rulesync/` SOURCES; the generated mirrors (`AGENTS.md`, `.opencode/agents/`, `.opencode/skills/`) are produced by `rulesync generate` and never hand-edited.

## Out of scope
- `agent-dep-coord`'s own definition (`.rulesync/subagents/agent-dep-coord.md`) — untouched (already spawn-ready: two subagent allows, `agent-dep-mgr` + `agent-deploy`).
- The AD-390 run already spawned as `agent-board-coord` on the 2026-12-20 tick — it stands as spawned (predates the ruling); the doctrine change governs future spawns only.
- Any permission-frontmatter change (roster is spawn-target naming, not a grant row; `agent-dep-coord` spawns TOP-LEVEL through the reconciler's existing session-API rows).
- `agent-board`'s own direct-spawn default (boards SKILL.md L765, agent-board.md L151) — a different spawn surface; the owner ruling names the reconciler spawn only (recorded in DECISIONS).
- The gate script (`scripts/agent-board-coord-gate.sh`) — untouched.

## Commands
- generate: `rulesync generate` (run TWICE — the second run must be a no-op, idempotence check)
- generate-check: `rulesync generate --check`
- diff-hygiene: `git status` shows only the intended generated files: `AGENTS.md`, `.opencode/skills/boards/SKILL.md`, `.opencode/agents/agent-card-reconcile.md`, `.opencode/skills/agents-sync/references/permissions.md`, `.opencode/skills/pipeline-role-plan/SKILL.md`
- test: `bash tests/agent-narratives/surface.sh` (N13 — roster-presence pin stays green: `agent-board-coord` + `agent-variant-coord` present, posture bullet ≤700 chars intact, `agent-dev-deploy-pr` still absent)
- test: `bash tests/cf267-spawn-docs/surface.sh` (s5 — "Spawn roster and engine verbs" section survives with its citation/location/1.2 KB/HANDOFF tokens)
- test: `bash tests/feat-step10-deploy-watch/surface.sh` (t4 — the "whole set this role creates" line names no deploy agent)
- No helm: agent-machinery prose work; no chart surfaces touched.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Coord=Dep Mgr spawn routing across the roster surfaces | M | 1 | [] | — |
| C02 | Shell-restriction note in overview.md (owner addendum) | S | 2 | [C01] | both chunks edit `.rulesync/rules/overview.md`; sequential order avoids two overlapping edit/generate passes on one file |

## Wave order
1. C01
2. C02

## Risks / assumptions
- **Stale name rides the rewrite.** SKILL.md L250's role-selection sentence names `agent-board-coord-pr`, retired 2026-12-19 (AD-386 C04). C01 rewrites that sentence anyway and fixes the name in the same pass (recorded in DECISIONS — leaving a retired name after touching its sentence is drift).
- **Coord option value resolution.** The `Coord` field's options were created board-side 2026-12-19 with non-cf259 option ids (`coord-dep-mgr` is the stored id, `Dep Mgr` the display label). Board law: option ids are resolved LIVE by name via `list_custom_fields`/`get_custom_field`, never hardcoded (the dep-card carve-out paragraph already states this shape) — the new Coord read follows the same law. Zero `.rulesync/` hits for `coord-dep-mgr` today; the plan keeps it that way where possible (the value is named as the stamp `Coord: Dep Mgr`, consumed as routing signal).
- **permissions.md L29 roster sentence goes false with this change** ("its creation roster is exactly `agent-board-coord` / `agent-variant-coord` … plus the post-final-review `agent-deploy`"). C01 updates it in the same change — a spawn-roster statement that contradicts the roster is exactly the parity-drift failure mode the agents-sync skill warns about. Its stale deploy leg (deploy-spawn path retired — coord launches everywhere) is reconciled in the same sentence.
- **N13 posture bullet** must survive the edit: `ONLY file writes` / `HANDOFF-scoped` / `launch no subagents` / `~3.0 KB` tokens in one bullet ≤700 chars — adding a roster bullet does not touch it, but the dev must re-run N13 after editing.

## Open questions
The batched plan round (2026-12-20) has ANSWERED every entry — answers folded below; this finalization is the approval record (the board run's HITL set does not include Planning).

- **Q1 (EXPLORE open question 1).** Does the `Coord`=Dep Mgr routing OVERRIDE or COMPOSE with the Lifecycle `Deployment` bit / variant-ask clause? — best-guess taken: OVERRIDE — impact: one clause in the spawn-contract paragraph. — **ANSWERED (OVERRIDE, confirmed):** Coord=Dep Mgr selects `agent-dep-coord` outright; the Deployment-bit/variant sentence keeps governing the non-Dep-Mgr default lane.
- **Q2 (EXPLORE open question 2).** Does the checked `Deployment` bit / PR end-state depth apply to a dep-coord spawn at all? — best-guess taken: NO (commit-only by definition) — impact: whether the Deployment-bit wording is scoped to the default lane. — **ANSWERED (YES — overruled the best guess):** the checked `Deployment` bit / PR end-state DOES apply to a dep-coord spawn; its push legs ride its own `agent-dep-mgr`/`agent-deploy` launches per AD-379. The Deployment-bit wording must NOT be scoped to the default lane only — a dep-coord spawn with the bit checked reaches the PR end-state. C01's clause text reflects this.
- **Q3 (EXPLORE open question 3).** Sweep the fleet-usage tables and fix the stale `agent-board-coord-pr` name in the same pass? — best-guess taken: YES to both. — **ANSWERED (YES to both):** fleet-table sweep (`agent-dep-coord` row joins boards + pipeline-role-plan fleet tables) AND the stale-name fix in the same pass.
- **Q4 (QUESTIONS.md ledger, type confirm).** Run type is `chore`? — best-guess taken: chore. — **ANSWERED (chore confirmed):** slug stands.
- **Q5 (scope note, non-blocking).** permissions.md L29 roster sentence updated; `agent-board` direct-spawn default untouched? — best-guess taken: update permissions.md now, defer parity. — **ANSWERED (OK):** permissions.md roster sentence updated in this change; agent-board direct-spawn parity DEFERRED (no follow-up card creation needed — noted in Deferred).

Owner in-session addendum (shell-restriction note, C02) is CONFIRMED as part of this plan.