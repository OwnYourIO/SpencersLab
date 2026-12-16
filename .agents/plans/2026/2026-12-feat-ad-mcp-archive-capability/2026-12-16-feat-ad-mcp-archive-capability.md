# PLAN: Add archive capability to wekan-mcp (archive/unarchive verbs + update_card extension) + parent_id route fix
feature: 2026/2026-12-feat-ad-mcp-archive-capability
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Give the wekan-mcp write tier archive capability on both sanctioned shapes: two bounded verbs `archive_card(board_id, card_id)` / `unarchive_card(board_id, card_id)` plus an `update_card` archive-field extension, all driving the upstream `{"archive": <bool>}` branch of the list-scoped card-update PUT (RESEARCH §1), with redundant-state calls failing loud. Alongside, fix `create_card`'s `parent_id` leg — a route correction from the nonexistent bare-card PUT to the list-scoped PUT that already carries a `parentId` branch (RESEARCH §1c) — and move every count/doc surface in the same commits (41 → 43).

## Out of scope

- Any delete verb, any bulk/multi-card archive, any webhook/activity emission (REST archive inherently emits none — RESEARCH §4 ledger).
- Redesigning the `parent_id` lineage: C02 is a route correction only — still two-step, still soft-surfaced (`parent_id_set`/`parent_id_error`), still never rolls back, still draws no dependency edge.
- Chart / values / image-tag changes: the three MCPServer entries ride the existing `:v162` pin; the deploy chain (build → Renovate re-pin → sync → owner's live probe) is the owner's post-merge leg. No `helm lint`/`template` in Commands because no chart wiring changes.
- The pipeline performs no live probes itself — the deploy probe is the owner's (Q4 answer below).

## End-state / completion criterion (Q4 answer, binding)

The run's pipeline end state stays: **source + suites + CI green, PR open**. But the CARD does not reach Review until the owner's post-deploy live `tools/list` probe lands on an admin-tier build (deploy lag law — cf-140 C11/C19 precedent). Coord holds the card in **Executing** and keeps the registration until that probe is recorded; the ticket is not "done" at PR-open.

## Commands

- registry: `python3 tests/wekan-mcp/registry-parity.py counts containers/wekan-mcp/wekan_mcp/server.py` (post-C01: `20 23 43` — writes 21→23; C02 moves no count; `claims`/`rows` green means every doc count moved with it)
- test (C01, new suite): `bash tests/wekan-mcp/archive-card.sh`
- test (C02 re-pin): `bash tests/wekan-mcp/dependencies.sh t5`
- test (re-pins + doc-parity): `bash tests/wekan-mcp/tools.sh t2 t5 t9` · `bash tests/wekan-mcp/board-provisioning.sh t6` · `bash tests/wekan-mcp/skill-surface.sh`
- syntax: `python3 -m py_compile containers/wekan-mcp/wekan_mcp/server.py`
- route-grep (C02): no `PUT /api/boards/{board_id}/cards/{card_id}` (bare route) remains anywhere in `containers/wekan-mcp/`
- quality: `npx aislop` over the changed files (AGENTS.md law)
- smoke: `docker build => no-daemon, CI-deferred` — the designed passing gate shape (cf-77); container build AC is CI-primary via `.forgejo/workflows/build-containers.yaml` on the pushed branch
- Known pre-existing reds to ATTRIBUTE, never fix (tests/wekan-mcp/README.md red-posture): `create-card-position.sh` t18, `board-context.sh` t6, `agent-perms/surface.sh` A11 drift, cf-169-designed reds in `card-details.sh` t2/t4/t6/t7 until cf-169's C01–C03 land.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | archive/unarchive verbs + update_card extension + doc/count parity | M | 1 | [] | — |
| C02 | `create_card` parent_id route fix (bare → list-scoped PUT) | S | 2 | [C01] | shares `server.py` and the suite re-pin surface; C01's count move lands first so C02's re-pin sits on the final registry |

## Wave order

1. C01 (alone in wave 1 — code, its suite and every count/doc surface in one commit; doc-parity arms compare doc claims against the live registry, cf-68 precedent)
2. C02 (independent interface — different function, no count move — sequenced after C01 only for same-file/suite-re-pin discipline)

## Risks / assumptions

- All three write surfaces pre-read the card via the existing single-card GET (`GET /api/cards/:cardId`, returns archived cards with `listId` + `archived`) — one read serves list resolution AND the Q5 redundancy check; the URL listId must equal the card's live list or the handler 404s before any branch (RESEARCH §1/§2).
- `update_card`'s archive parameter appends LAST in the signature (newest-optional-argument-goes-last law, tools.sh t9/dependencies.sh t5 pins) and is the ONLY field that may combine with nothing else: mixing it with other writable fields errors instead of shipping a body whose field branches silently no-op on the card the same call just archived (Q5's spirit; silent-no-op class, RESEARCH §2).
- Upstream idempotence (200 on redundant archive) is deliberately NOT passed through: Q5 ruling makes redundancy fail loud at the tool layer, before any PUT.
- The `archive` branch behaves identically at v9.99 and v12.99 (deployed pin 12.99.0) — no generation flag needed (RESEARCH §3).
- Count law: 41 → 43 moves in `containers/wekan-mcp/README.md`, `skills/wekan-mcp/SKILL.md` (two "41 tools" cells + the "41 = 20 reads + 21 writes" paragraph), `skills/wekan-mcp/references/call-shapes.md`, `skills/wekan-api/SKILL.md`, plus `tools.sh` t2's name set and `tests/wekan-mcp/README.md`'s arm table — same commit.
- C02's docstring fix: `create_card`'s docstring currently says the PUT rides "the single-card route" — it must say list-scoped; `dependencies.sh` t5 pins the bare-route literal (L652) and re-pins with the fix.
- `AGENTS.md` carries no count claim for wekan-mcp and gains no server row — C01 verifies instead of assuming; it is rulesync-generated anyway.

## Open questions

All five planning questions were answered in the batched round (2026-12-16); each is folded above and re-statused `resolved` in QUESTIONS.md:

- **Q1 (deferred finding).** `create_card` parent_id leg PUTs a nonexistent route — fix here or separate card? — ANSWERED: **fix in this ticket** (C02, route correction; RESEARCH §1c is its evidence).
- **Q2 (verb shape).** bounded verb vs update_card extension — ANSWERED: **both** — the two bounded verbs AND the `update_card` archive-field extension; count moves 41→43 for the two new verbs (update_card already counted).
- **Q3 (restore flag).** one verb with `restore` vs two — ANSWERED: **two verbs**, `archive_card` and `unarchive_card`, no restore flag.
- **Q4 (validation vs deploy lag).** — ANSWERED: **wait for deploy before done** — pipeline end state stays source + suites + CI green + PR open; the card does not reach Review until the owner's post-deploy `tools/list` probe lands (see End-state section).
- **Q5 (already-archived archive).** pass-through vs loud error — ANSWERED: **return an error** — redundant archive fails loud, error shape in the response contract; symmetric treatment for unarchive of a non-archived card (planner's call, recorded in DECISIONS.md D-2026-12-16b).