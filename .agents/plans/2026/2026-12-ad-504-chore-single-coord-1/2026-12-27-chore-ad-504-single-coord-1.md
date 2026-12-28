# PLAN: AD-504 follow-up -1 — Finished archive sweep + agent-switch privilege removal
feature: 2026/2026-12-ad-504-chore-single-coord-1
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Add a 7-day Finished archive sweep — standing duty on `agent-card-reconcile`, on-request duty on `agent-board` — that moves cards aged out of the In Process **Finished** list into the Finished swimlane list matching their `Pipeline:` label (or **Other**), and remove the privilege to switch the current session's agent to `agent-deploy` (or any non-`agent-coord` target except `agent-board`'s own `agent-coord` switch) by denying the `POST /api/session/{id}/agent` endpoint in permission rows.

## Out of scope
- Renaming or re-provisioning the Finished swimlane or its lists beyond the sweep's self-heal: the sweep creates a missing Finished swimlane / destination list only (`create_swimlane` / `create_list`, Q4), read live by title, never hard-coded; it never renames, reorders, or provisions any other swimlane or list.
- Any move into the In Process **Finished** list, or Review → Finished / Finished acceptance: Finished stays human-owned. The sweep only archives *out of* In Process Finished, into the separate Finished swimlane.
- Charts, containers, services, ApplicationSets — no Initial Deployment entry, no `revision:` edit (record-only no-op; see Risks).
- Changing the `agent-board` → `agent-coord` in-place switch itself (AD-351 C03 Q3 / AD-504 D15): it stays, restricted by prose + pin to `agent-coord` only.
- A `list_card_activities`-based age source (Q1, resolved): the age test uses `listEnteredAt` when the move branch sets it, else `modifiedAt` — both via one additive `_slim_card` key chosen by C01 T1's verification, never the activity log.
- Re-pinning unrelated suites beyond those the two workstreams actually break (dev greps `opencode api post /api/session` and `_slim_card` in `tests/` and re-pins only what reddens, naming each).

## Commands
- generate: `rulesync generate` then `rulesync generate --check` (run twice; second run must be a no-op) — export `PATH=$HOME/.local/bin:$PATH` first for any helm command (none needed here).
- pin suites (brief set): `bash tests/agent-perms/surface.sh`, `bash tests/boards-map/surface.sh`, `bash tests/card-reconcile/surface.sh`, `bash tests/agent-board/surface.sh`, `bash tests/agents-map/surface.sh`
- wekan-mcp re-pins (the `_slim_card` age field): `bash tests/wekan-mcp/tools.sh`, `bash tests/wekan-mcp/dependencies.sh`, `bash tests/wekan-mcp/card-details.sh` — the last one's t1 byte-identical `_slim_card` pin vs `merge-base main HEAD` must be re-pinned to allow the one additive age key (`list_entered_at` or `modified_at`, whichever C01 T1 verifies), not deleted (see C01 T3).
- stale sweep: `grep -rn 'opencode api post /api/session\*/agent' .rulesync .opencode tests` (deny rows present exactly where C01 B pins them, absent on `agent-board`) and `grep -rn 'Finished archive\|finished=' .rulesync/skills/boards-reconcile .rulesync/skills/boards-intake tests` (sweep single-homed in `boards-reconcile`, cited in `boards-intake`).
- quality: `npx aislop@0.20.0 ci --changes` (the PR gate shape; run locally as `npx aislop scan --changes` where the CI form is unavailable).
- `docker build` for `containers/wekan-mcp` => no-daemon, CI-deferred (the designed passing gate shape; dev captures the C01 T1 stamp-verification evidence instead).

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Finished archive sweep + agent-switch deny rows | M | 1 | [] | One chunk, two workstreams (A sweep, B switch): no shared interface between them, both are prose/permission edits gated by the same `rulesync generate --check` + pin suites; splitting would duplicate the Commands and risk one landing without the other. Wave 1 only — no predecessor. |

## Wave order
1. C01

## Risks / assumptions
- Initial Deployment: **no appset entry** — this plan touches no `charts/` or `services/` entry, so there is no `revision:` edit; the Initial Deployment stage is a record-only no-op for this run.
- Age source (Q1, resolved): the sweep keys on `listEnteredAt` (move-into-Finished) when the REST move branch sets it, else on `modifiedAt` — whichever stamp C01 T1 verifies the deployed build actually carries, exposed on `get_card` via one additive `_slim_card` key (`list_entered_at` or `modified_at`). `modifiedAt` is the fallback, not a guess: REST/`wekan-mcp` writes do not bump it (v12.99 `.direct.updateAsync` bypass, cf-140 RESEARCH R4) and UI edits reset it, so the fallback ages from last modification, not entry — accepted by owner ruling Q1, and T1 records which stamp shipped. T1 is a verification, not a BLOCKED stop.
- A null/unparseable age stamp is unaged: skip, count in `skipped`, never move. A `get_card` read that fails gets at most one retry, then skip — never a stall, never a move on stale data.
- The deny row `opencode api post /api/session*/agent*` uses last-match-wins: it must sit **after** every generic post row (`post /api/session*` and `post /api/session/*`) in each affected source, or the earlier allow wins. Existing suites asserting "all `opencode api` rows are allow" or an exact API set (notably `tests/agent-perms` A22 and `tests/card-reconcile` r1) must be re-pinned to allow exactly this one deny — a suite that stays green without that re-pin has not caught the row.
- `agent-deploy` and `agent-fuser` carry only the single `post /api/session/*` row (message-leg / hand-back only) — they are in scope for the deny too: the same `/*` prefix matches `/agent`. The census in C01 B1 is verified by grep over `.rulesync/subagents/`, not assumed from the brief.
- Finished list titles repeat across swimlanes (`list_lists` carries `swimlane_id` for exactly this reason); every destination resolution keys on swimlane title **and** list title, never on title alone.
- Self-heal (Q4, resolved): a missing Finished swimlane / destination list is created (`create_swimlane` / `create_list` with the Finished `swimlane_id` bound on list creation), never fallen back to In Process. `create_swimlane` / `create_list` are source-only in the deployed build (call-shapes lag note), so the sweep probes `tools/list` first; if the tools are absent, it skips and reports instead of moving into In Process.

## Open questions
None. Q1–Q4 were answered in the 2026-12-27 batched round (recorded in `QUESTIONS.md`, folded into `DECISIONS.md`). Summary of the answers taken:

- **Q1** Fall back to `modifiedAt`: the age test uses `listEnteredAt` when the move branch sets it, else `modifiedAt` (not a BLOCKED stop) — C01 T1 verifies which stamp the deployed build actually carries, then authors the sweep on that one.
- **Q2** First exact match in `label_ids` order, else **Other** — as guessed.
- **Q3** `agent-board` sweep: explicit user request only, never standing — as guessed.
- **Q4** Create missing lists: the sweep self-heals the Finished swimlane structure (`create_swimlane` / `create_list`) and proceeds, never falling back to In Process.