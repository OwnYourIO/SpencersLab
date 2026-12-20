# PLAN: wekan-mcp verbs + board-coord batch (AD-376..AD-383) — rev 3 (FINAL)
rev: 3 — finalized 2026-12-19: the re-batched round was ANSWERED (owner, live question round) — all eleven questions ruled and folded IN PLACE (this same file; one plan of record, never a second). Two owner OVERRIDES reshaped chunks: Q2 KEEP-`Medium` (C02), Q8 read-shape CONVERGE to `read *` (C08); one owner WIDENING (Q4 reconcile-time label apply, C04); one owner redesign (Q9 full expanded block every message, C06); Q7 rider IN (C07); Q3/Q5/Q6/Q10/Q11 confirmed as guessed; Q1 confirms the slug type. `plan_status: approved`; the Human-in-the-Loop Planning pause is satisfied by this round.
rev: 2 — replanned 2026-12-19 on `route:plan` per the owner replan directive (DECISIONS D5, "owner replan directive"): Model routing map added; Risks corrected to the four-scout EXPLORE.md (F2 recovery); chunk files re-pinned to Scout B/C/D line anchors; Q1–Q10 carried + Q11 added.
feature: 2026/2026-12-ad-376-feat-mcp-board-coord-batch
card: `CARD.yaml` — BOARD RUNS ONLY. The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here. Anchor card AD-376 (`QaKzHfsw7KXPFNkXH`); the sibling cards AD-377..AD-383 run unregistered under this anchor (DECISIONS D1) and their asks ride the batch-intake card comments.

## Goal
One owner-directed batch (AD-376..AD-383): bounded custom-field management verbs in wekan-mcp, the board field restructure they unlock, the board-side Model Map routing semantics, two new/converted coord agents (dep lane + test-replay), reconcile-runtime context upgrades, LiteLLM values-layer tier sharing, and a widened read grant for agent-board — all in one plan, one folder.

## Out of scope
- The board-side APPLY of the field restructure beyond recording its shape: the apply leg runs through the deployed verbs (deploy chain: source merge → build-containers fan → Renovate re-pin `:v162` → human merge → ArgoCD sync) or the owner UI fallback (EXPLORE A §5).
- LiteLLM config-feature adoption (`model_group_alias` / `routing_groups` rows) — ruled out by RESEARCH; do not add.
- Scheduler/loopFingerprint approvals and OpenChamber task toggles — owner-owned (flag e).
- Merging/pushing beyond the run's `-pr` lane (ticket branch only; `pipeline-push-pr`).

## Model routing map
Owner directive 2026-12-19 (DECISIONS D5): THE COORDINATOR MAINTAINS THIS MAP AND IS EXPECTED TO FOLLOW IT unless asked otherwise. Provider posture: **Local** — `gpu-ai`, the ai-router front (T1 executed 2026-12-14, cf-205 C15; QUESTIONS Q3 owner ruling). All 8 cards' Model(s) checklists are BLANK ⇒ the map's default posture is **inherit** (pass no `model`); for every role whose route discovery cannot confirm at launch, the sanctioned fallback is explicitly **"reuse current model (inherit)"** — resolve through discovery, never memory (the unattended catalog read is the child's session record), an unconfirmed candidate is skipped with a note and the launch inherits, never a force (`pipeline-models`, Discovery-first + Launch rules). Resolves-to below are the `pipeline-models` alias table's candidates — a backend retarget edits THAT table, never this map. Parked-lane caveat (dated 2026-12-13 backend note): the flash-TP1 and Swift-TP2 legs are owner-boot lanes; the batch never blocks on boot state — unconfirmed ⇒ inherit.

| Role (agent) | Batch route | Candidate it resolves to | This run's posture |
|---|---|---|---|
| coord (`agent-board-coord-pr`) | `route:coord` | `gpu-ai/swift-qwen4-35b-radiance-tp2` | inherit — the live coord session kicked off inherit; an in-flight session is never re-run |
| plan (`agent-plan`) | `route:plan` | `gpu-ai/qwen3.8-flash-next-radiance-tp1` | **CONFIRMED** — owner D5 replan directive; this replan rode that served id (launch brief; the session-record `model` read returned null — miss recorded, not guessed) |
| explore (`agent-explore`) | `route:explore` | `gpu-ai/qwen3.8-flash-next-radiance-tp1` | inherit unless discovery confirms |
| research (`agent-research`) | `route:research` | `gpu-ai/qwen3.8-flash-next-radiance-tp1` | inherit unless discovery confirms |
| test (`agent-test`) | `route:test` | `gpu-ai/swift-qwen4-35b-radiance-tp2` | inherit unless discovery confirms |
| dev (`agent-dev`) | `route:dev` (the board word `code` names this implementer — D6) | `gpu-ai/qwen3.8-flash-next-radiance-tp1` | inherit unless discovery confirms |
| review-chunk (`agent-review`, chunk diff) | `route:review-chunk` | `gpu-ai/swift-qwen4-35b-radiance-tp2` | inherit unless discovery confirms |
| review-full (`agent-review`, final whole-plan) | `route:plan` — the final review's launch law (plan row, not the code route) | `gpu-ai/qwen3.8-flash-next-radiance-tp1` | inherit unless discovery confirms |
| deploy (`agent-deploy`) | `route:deploy` | `gpu-ai/swift-qwen4-35b-radiance-tp2` | inherit unless discovery confirms |
| dep-mgr (`agent-dep-mgr`) | `route:code*`/`route:deploy*` tier — no new route base is minted for it (AD-296 C12) | flash-TP1 / Swift-TP2 legs per the named row | inherit unless discovery confirms |

After each launch the coord reads the child's session record once (`pipeline-models` F4) and records the route or `inherited` in the STATE handoff; a mismatch is reported, never silently re-launched on a remembered id. The map supersedes the rev-1 `kickoff.models` prose ("pass no model anywhere") only in shape, not default: inherit stays every role's floor; `plan` is the one owner-confirmed route. `kickoff.resolved_models` stays coord-written (model-read law) — coord refreshes it as launches resolve.

## Commands
- env: `export PATH=$HOME/.local/bin:$PATH` (helm guard for pytest)
- test (wekan-mcp): `bash tests/wekan-mcp/custom-field-mgmt.sh` + `bash tests/wekan-mcp/skill-surface.sh` + `python3 tests/wekan-mcp/registry-parity.py counts containers/wekan-mcp/wekan_mcp/server.py` (baseline measured `22 25 47` at rev 2; +3 write verbs ⇒ `22 28 50`, re-pinned) + full battery `for t in tests/wekan-mcp/*.sh; do bash "$t" || exit 1; done`
- test (provision): `bash tests/wekan-board-provision/surface.sh` and `bash tests/wekan-board-provision/apply-readback.sh`
- test (perms/agents): `bash tests/agent-perms/surface.sh`, `bash tests/agent-board-coord/*.sh`, `bash tests/agent-board/*.sh`, `bash tests/agent-dep-mgr/*.sh`
- test (plugin): `cd tests/opencode && node --test card-runner-compaction.test.ts card-runner-block.test.ts` (full: `node --test`)
- test (openchamber-project): `bash tests/openchamber-project/surface.sh`
- test (litellm): `pytest charts/litellm/tests/ -q` (golden parity, zero golden updates) + `bash tests/litellm-catalog/surface.sh`
- lint (chart): `helm lint charts/litellm` and `helm template charts/litellm`
- idempotence: `rulesync generate && rulesync generate --check` (second run no-op)
- slop gate: `npx aislop ci --changes` before declaring done

All command surfaces above verified present at rev 2 (directory listings, branch `ad-376-feat-mcp-board-coord-batch` @ `3b6d080d9`).

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | wekan-mcp custom-field verbs (AD-376, anchor) | L | 1 | [] | — |
| C02 | board field restructure: spec + docs sweep (AD-377) | L | 2 | [C01] | apply leg is agent-executable only once the rename/options/delete verbs exist; vocabulary lands after the verbs so the apply never races the tooling |
| C03 | Model Map skill + MUST-load wiring (AD-378) | M | 4 | [C02, C05] | semantics use the post-restructure vocabulary (C02); its MUST-load list names the POST-CONVERSION `agent-local-coord`, so the rename (C05) must land first |
| C04 | agent-dep-coord + dep-mgr outcomes (AD-379) | M | 1 | [] | independent surface (dep lane agents) |
| C05 | agent-local-coord conversion + Variant-run contract (AD-380) | L | 3 | [C02] | the Variant field spec entry and the roster vocabulary it references come from C02 |
| C06 | reconcile runtime: compaction skills + every-message context (AD-381) | M | 1 | [] | independent (card-runner plugin lane) |
| C07 | litellm tier indirection via YAML anchors (AD-382) | M | 1 | [] | independent (values-layer only) |
| C08 | agent-board repo-context read grant (AD-383) | S | 1 | [] | independent (one permission surface) |

## Wave order
1. C01, C04, C06, C07, C08 (independent; writer-overlap prohibition still serializes tracked-file writes — one session at a time; the ceiling 5 sizes read-only fan-out only, DECISIONS D3). Coord schedules C04 BEFORE C06 within the wave: both re-pin the same card-runner name rosters (`core.ts` `BOARD_COORD_AGENTS` :418-432, `compaction.ts` `HANDOFF_FULL_AGENTS` :38-44) and both touch `agent-card-reconcile.md` wording (verified at rev 2); the later one re-verifies the shared pins against the earlier's landed state, never its own launch copy.
2. C02
3. C05
4. C03

Test-writing runs ONCE before any dev (all 8 chunks' tests authored in one `agent-test` session; on this `-pr` lane that session commits/pushes and opens the run's FIRST PR with the anchor-card footer per `pipeline-push-pr`). Dev proceeds in wave order; review per chunk; final whole-plan review after C03. The waves honor the verified card edges 376→377→{378,380} plus the two plan-judgment edges (DECISIONS D6: C03←C05 naming; C02→C05 vocabulary).

## Risks / assumptions
- EXPLORE.md carries ALL FOUR scout sections (verified at rev 2 — headers at :6, :209, :300, :358) plus RESEARCH.md. The rev-1 risk ("Scout A only on disk") is RETIRED: F2 records the parallel-append race, the serialized recovery, and the lesson. Chunk files cite their scout sections by number; line anchors are from this checkout at `3b6d080d` — dev re-verifies file-level facts in-repo before editing rather than re-deriving from memory.
- Deploy-gated legs (C01's `:v162` re-pin, C02's board apply, C06's loopFingerprint rotation) are owner/CI legs; the repo-side chunks are complete without them.
- All five checklists BLANK on all 8 cards → standard defaults: nine-stage Lifecycle loop; HITL = Deployment always, Planning HITL does NOT fire (the 4+ containers/charts/services test fails — the batch touches 1 container + 1 chart; recorded per the brief).
- `-pr` class throughout; committers = coord (bookkeeping), agent-dev, agent-test, agent-deploy per `pipeline-role-coord` Git section; every commit carries `Card: AD-<n> <slug>` for the **per-card work landed** (owner ruling Q10 — the anchor names the branch, never the trailer of a sibling's work).
- Q9 ruled FULL expanded block every message: the per-message token cost is OWNER-ACCEPTED; the mitigation is the C06 trimming law (compact one-line rows, per-section caps + overflow lines, a whole-block byte budget pinned by the block test, per-section degrade) — the block budget is the BLOCK's own bound, never the ~1.2 KB/~3.0 KB SPAWN bounds (single authority boards SKILL.md:250, cite-only).
- AD-376 correction is folded: the delete verb's docstring ledger states the v12.99 `$pull` cascade (field delete REMOVES stored values; only dropdown-ITEM deletion orphans stored values) — EXPLORE A §3, upstream `server/models/customFields.js`.
- `DECISIONS.md` carries two headings labeled "D5" (the replan directive; the rev-1 chunk/wave shaping — clerical collision, appended by different sessions). Read decisions by heading TEXT, not number; nothing is renumbered (append-only law).

## Open questions — ALL RESOLVED (owner batched round, 2026-12-19)
All eleven questions were answered in one batched live round; the answers are BINDING and folded into the chunks named below. Ledger form: question → ANSWER → where folded.

- **Q1 — ANSWER: KEEP `feat`.** Batch slug type confirmed; folder/branch/slug names stand. Folded: plan-wide; `STATE.kickoff.type_note` ("provisional") is coord-retirable now (coord-written field, left untouched by plan).
- **Q2 — ANSWER: KEEP `Medium`** (owner OVERRIDE of the drop-Medium guess). The rebuilt nine `Model: <role>` option lists = the spec's nine UNCHANGED + `Fast` appended: `[Default, Easy, Hard, Low, High, Urgent, Interactive, Skip, Medium, Fast]`. The live-vs-spec Medium drift resolves by ADDING `Medium` (`cf259b8`, the spec-minted id) + `Fast` (`cf259b9`) on the apply leg — nothing removed, no orphaned stored values. Folded: C02 (spec list, id math, fixtures re-pin to the 10-option effort list, pipeline-models keeps the `Medium`→base-row collapse row and gains the `Fast` row).
- **Q3 — ANSWER: rename the LIVE `Parallel sessions` field to `Parallel Sessions`** via the C01 rename verb (spec spelling canonical; engine case-insensitive match absorbs it meanwhile). Folded: C02 apply-leg record.
- **Q4 — ANSWER: creation + later APPLY** (owner WIDENING of the creation-only guess). The sweep sets `Coord: Dep Mgr` + `Pipeline: Dependencies` at card creation AND may apply them at reconcile time to PRE-EXISTING untracked dep cards (the reuse-before-create pass). Folded: C04 (task + AC; the boards SKILL.md:228 "no labels" law gets its dep-card carve-out worded to exactly this scope).
- **Q5 — ANSWER: single `agent-dep-coord` name, no pair** (guess confirmed; commit-only, push legs ride its `agent-deploy`). Folded: C04.
- **Q6 — ANSWER: plan design confirmed.** Replay reads the ORIGINAL card's artifact folder + its own variant card's asks; knobs are prompt-level configuration deltas recorded on the variant card's comment; registers against the VARIANT card (own row, `parent_id` lineage). Folded: C05.
- **Q7 — ANSWER: rider INCLUDED.** `Chart.yaml` `appVersion` 1.113.0 → 1.114.0 metadata sync (image pin already 1.114.0 via Renovate PR #372; not a version/tag bump). Folded: C07.
- **Q8 — ANSWER: converge on `read *`** (owner OVERRIDE of the enumerate guess). `agent-board` adopts the coord-family read shape: ONE `read *` allow directly after the `* * deny` baseline with the `*.env`/`*.env.*` read denies AFTER it (the D12/OQ8 ordering law), replacing the four enumerated read rows; `edit` posture UNCHANGED. Folded: C08 (tasks/AC/tests rewritten; agents-sync matrix cell states the read shape explicitly — the move is the audit law's same-commit requirement).
- **Q9 — ANSWER: FULL block every message** (owner OVERRIDE of the small-block guess). Expanded context rides EVERY prompt: the block gains compact `sessions:` + `prs:` sections inside the trimming law (one-line-per-item rows, per-section caps with `+N more` overflow lines, whole-block byte budget pinned by the test, per-section degrade — never a blocking or empty prompt); the on-demand reference doc SURVIVES for the deepest shapes (full call shapes). Folded: C06 + plan Risks.
- **Q10 — ANSWER: per-card trailer of the work landed.** Every commit names `Card: AD-<n> <slug>` of the card whose work it lands (the anchor names the branch only). Folded: plan Risks (binds every chunk's commits).
- **Q11 — ANSWER: YES to all four rosters.** `agent-dep-coord` joins `BOARD_COORD_AGENTS` (card-runner block injection), `HANDOFF_FULL_AGENTS` (full compaction handoff), the hourly gate's liveness set, and the noop-audit roster. Folded: C04 (census re-pin).
