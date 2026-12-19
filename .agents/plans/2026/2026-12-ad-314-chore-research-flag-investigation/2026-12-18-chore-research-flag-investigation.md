# PLAN: Research-flag-at-creation doctrine + agent-deploy investigation-collection duty

feature: 2026/2026-12-ad-314-chore-research-flag-investigation
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

Owner directive 2026-12-18 (AD-314, card HBfyJJSsSY9pxeLzy): board-creation agents add the **Research** label for research-directed/investigative work (reconciling the human-owned-labels doctrine), and **agent-deploy** collects and reports investigation findings (reconciling the deploy carrier's role). All edits land in `.rulesync/` SOURCES + `rulesync generate` in the same commit — never the generated mirrors by hand. Exploration is DONE (`EXPLORE.md` — every surface below is grounded there; do not re-discover).

## Goal

Reconcile two doctrine tensions in the agent-machinery prose: (1) authorize the one creation-time Research-label write for research-directed/investigative cards across every card-creation path, keeping the human-owned-labels posture everywhere else; (2) extend `agent-deploy` from "one agent, two duties" to carry an investigation-collection duty (the coordinator launches it to gather and report an investigation's findings), keeping every duty-enumeration surface consistent.

## Out of scope

- Board artifacts and the live board: no `provision-board.py` engine change (the `Research` label already exists on the board; the directive authorizes per-card agent writes, not a label ensure), no rules-JSON artifact change, no board mutation of any kind. The run RECORDS any board-side artifact consideration for the owner in DECISIONS.md.
- `scripts/provision-board.py`, `charts/wekan/rules/**` — untouched (engine carries no bare `Research` ensure today and needs none).
- Helm charts, services, containers — none in scope (Services = `agent context`).
- The minus-`Research` follow-up inheritance rule (boards SKILL Parent-label inheritance) — unchanged; the new creation-time write must not disturb it.
- `agent-deploy`'s permission block — the investigation duty stays within existing grants (edit `*`, readonly MCP tiers); no new grants, no spawn implications (its frontmatter denies `pipeline-role-research` and all `subagent` launches; duty wording must never imply spawns).
- Any change to the Research label's sole-trigger semantics (research-only loop trigger, D14) — the label's consumption side is unchanged.

## Commands

- idempotence: `rulesync generate --check` (must pass after `rulesync generate` in the same commit; second run no-op)
- test: `bash tests/agent-board/surface.sh` (B1–B7 — agent-board source/mirror, boards SKILL, AGENTS.md parity)
- test: `bash tests/boards-deps/surface.sh` (windowed greps over boards SKILL SOURCE — follow-up label/lineage wording pin)
- test: `bash tests/agent-deploy/surface.sh` (t1–t8 — agent-deploy duties/permissions/launch shapes)
- test: `bash tests/agent-perms/surface.sh` (permission-block rows + mirror honesty)
- test: `bash tests/agent-board-coord/gate.sh` (t19 pins `RESEARCH_LABEL = Research` in source AND mirror)
- test: `bash tests/cf194/c04-boards-size.sh` (section-heading pins)
- test: `bash tests/cf96-coord/surface.sh` (pipeline-role-coord Research section facts)
- test: `bash tests/wekan-board-provision/surface.sh` (provision-board action set — must stay green UNCHANGED; no engine edit)
- test: `CHUNK_BASE=… bash tests/agent-board-coord/rulesync-surface.sh` (mirror/source consistency; needs `CHUNK_BASE` per its header)
- quality: `npx aislop` on every touched file (repo AGENTS.md comment rule)
- No helm commands — no charts in scope.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Research-flag-at-creation: doctrine + creation paths | M | 1 | [] | — |
| C02 | agent-deploy investigation-collection duty | M | 1 | [] | none — independent surfaces; both touch `overview.md` but on disjoint lines, run in id order |

## Wave order

1. C01, C02 (independent; run in id order — both carry `rulesync generate`, and the one-session-holds-tracked-files law serializes them regardless)

## Risks / assumptions

- Wording pins: several suites pin exact prose (`gate.sh` t19 byte-compares `RESEARCH_LABEL = Research`; `agent-deploy` t1–t8 pin duty/role wording; `cf194` pins section headings). A duty rewording is EXPECTED to re-pin some tests — `agent-test` writes the pins, dev keeps every arm green; a pin that must change is a plan-level change, flagged in the chunk RESULT, never silently edited.
- `overview.md` (AGENTS.md source) is touched by BOTH chunks (agent-board bullet in C01; agent-* deploy-carrier duty enumeration in C02) — disjoint paragraphs; sequential execution + `rulesync generate` per commit keeps the mirror honest.
- The doctrine tension must land as ONE carve-out sentence in the Board facts label bullet (its single home), cited by every creation path — not five independent copies (drift risk the twin-law pattern in this repo guards against).
- The `set_card_labels` build-pin degrade law (boards SKILL Follow-up mechanics) is the TEMPLATE for the creation-time write shape; the label stays name-keyed (`RESEARCH_LABEL`), resolved at runtime from the preload/`get_board` — no repo file ever names `ysSmS5`.

## Open questions

None.