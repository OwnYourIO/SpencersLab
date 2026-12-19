# PLAN: Route coord dependency-management (renovate) work to agent-dep-mgr by default
feature: 2026/2026-12-chore-dep-mgr-routing
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Amend the AD-296 C12 "launches agent-dep-mgr ONLY on request" posture — visible, cited amendment, not a silent overwrite — so coord ROUTES dependency-management (renovate) work to `agent-dep-mgr` by default instead of letting it fall through to the planner/plan lane. The amendment is a wording-and-routing-duty change in `.rulesync/**` sources only, regenerated through `rulesync generate`; no permission rows, no roster shape, no new stage.

## Out of scope
- Permission/roster row changes (agent-dep-mgr already has its allow row + roster line on all four coord variants — EXPLORE §3; A12/A16 pins must stay green unchanged).
- A new Stage-map row or Lifecycle stage for dep work — the card asks for a routing-posture amendment, not a redesign (judgment recorded: DECISIONS D2; the dep-mgr-lane exception surfaces already carry the lane behavior).
- `agent-dep-mgr`'s own source or contract (`pipeline-role-dependency`) — its duties are unchanged; only the coord's launch posture is amended.
- Fleet-table "For" cells (three homes) — they describe what the agent is for and remain accurate (DECISIONS D4).
- The nightly scheduled walk — it stays the scheduled run's; the amendment governs coord-ROUTED dep work only (DECISIONS D3).
- Any generated-surface hand-edit; `AGENTS.md` / `.opencode/{agents,skills}/**` move only via `rulesync generate` (repo hard rule).

## Commands
- generate: `rulesync generate` (then `rulesync generate --check` for idempotence)
- test: `bash tests/agent-perms/surface.sh` (A12 roster arm, A13, A15, A16 arms) + `bash tests/agent-dep-mgr/surface.sh` + `bash tests/agent-dep-mgr/ad-347-routing-posture.sh` (new pin, this run's Test Writing)
- gate: `npx aislop ci --changes` (required if the diff touches aislop-gated files; run before hand-back regardless)
- smoke: `git diff --stat` after generate — confirm the four coord mirrors (`.opencode/agents/agent-{coord-local,coord-pr,board-coord-local,board-coord-pr}.md`), `AGENTS.md`, `.opencode/skills/pipeline-role-coord/SKILL.md` all moved together with the sources

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Amend dep-mgr launch posture to default routing (sources + regenerate + pin) | S | 1 | [] | single cohesive wording amendment; twin law forces sources + four coord halves + mirrors in one commit |

## Wave order
1. C01 (alone; no dependencies — one chunk, one commit)

## Risks / assumptions
- The "ONLY on request" posture lives in THREE wording shapes across the sources (skill hard rule at `pipeline-role-coord` L107, roster bullet + frontmatter comment on each of the four coord sources, canonical sentence at `overview.md` L180-182) — all three shapes must move together or the amendment is half-landed (EXPLORE gotcha).
- Twin law: the dep-mgr frontmatter comment and roster line are byte-identical across the four coord files; any edit moves all four in one commit, and `rulesync generate` must run in the same commit so sources + generated land together.
- The card's "fall-through to planner" premise is structural, not textual (EXPLORE §5: zero dep→planner routing text exists) — the amendment fixes the posture so dep work routes to dep-mgr by default; it must NOT invent a deny sentence for a planner route that was never written (DECISIONS D5).
- Tests pin roster SHAPE and counts (A12 exact-set, A16 = 19, agent-dep-mgr G3 subagent-denied) — a wording-only change keeps every pin green; any pin reddening means scope creep, stop and re-read.

## Open questions
One line per entry: every question planning raised and continued past rather than
parked on, with the guess the plan was built on. The plan-approval round presents
this list whole, in one batch; the answers come back the same way. `None` when the
plan carries no open input.

- **Q1 (card ask (b)).** Does the fix need a Stage-map/coord-loop dep-mgr routing leg (a new stage), or does amending the coord's routing duty suffice? — best-guess taken: NO new stage — the default-loop fall-through is closed by the coord routing dep work to `agent-dep-mgr` by default, and the dep-mgr-lane exception surfaces (no tests, PR-CI verification) already carry the lane behavior; a new Stage-map row is a `boards`-owned redesign the Easy card forbids — impact: if the owner wants an explicit dep stage, it is a follow-up card, not this one.
- **Q2 (scope).** Does the nightly scheduled walk stay excluded from the amendment? — best-guess taken: YES, the nightly walk remains the scheduled run's; only coord-ROUTED dep work changes posture — impact: dropping the exclusion would contradict the AD-296 C12 scheduled-run architecture and re-open a settled ruling.
- **Q3 (scope).** Should the fleet-table "For" cells (`agent-dep-mgr` row in the three full-table homes) also name the new default route? — best-guess taken: LEAVE UNCHANGED — the cell describes what the agent is for ("nightly post-renovate dependency lane") and stays true; the routing duty lives in the launch-roster hard rule and coord sources — impact: cosmetic-only change; adding it is gold-plating.
- **Q4 (wording).** Should the amendment add an explicit "never route dep work to planner" deny sentence? — best-guess taken: NO — EXPLORE §5 grounded that no dep→planner routing text exists anywhere; the default-routing wording is the honest fix and a deny sentence would legislate against a route that was never written — impact: none functionally; keeps the amendment minimal per the card.