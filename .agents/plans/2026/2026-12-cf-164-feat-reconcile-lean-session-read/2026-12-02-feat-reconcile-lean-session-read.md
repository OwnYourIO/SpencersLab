# PLAN: Reconciler lean session-read — one `pipeline_reconcile_state` verb (cross-process liveness + slim state + write legs + link discipline)
feature: 2026/2026-12-cf-164-feat-reconcile-lean-session-read
card: `CARD.yaml` — BOARD RUN (written by the coordinator after this plan lands; not present at plan time). The live card's intake is captured verbatim in STATE.json `kickoff` + DECISIONS. Card read order position 2.

## Goal
Give the `agent-card-reconcile` walk ONE Code-Mode call — a new 4th `pipeline_*` verb `pipeline_reconcile_state` added inside the existing `card-runner` plugin's `registry.ts` — that returns everything a Reconcile iteration needs about sessions, pre-filtered and hard-bounded: cross-process merged liveness (record-timestamp floor, process-agnostic), the registry rows, each touched session's slim record + pending Form, and the `{cardLink, branch, remote, prUrl}` link fields. Then give the same verb the write legs the reconciler could not reach on the 2026-11-30 tick, fix the broken session-rename path, and sync the doctrine.

## Out of scope
- **No new plugin** — this extends `card-runner` (its `registry.ts` tool surface, `mount.ts` env, `block-fetch.ts` board leg, `forge.ts` PR leg, `clock.ts`, `alerts.ts`/`question.ts` write verbs). A second plugin is explicitly out (Amendment point 1).
- No new per-agent grant beyond the existing `pipeline_*` / Code-Mode `execute` availability; no new per-tool permission rows (they are inert future-proofing).
- No raw-SQLite read of `session_v2` and no per-card transcript/token/cost/cache/assist keys — the slim shape is a hard-bounded projection (DECISIONS A.4).
- No loop-body edit unless the final review proves it unavoidable (then user-owned re-approval, never a chunk).
- No merge/push/PR (repo hard rule; this run is commit-only). The checked-Lifecycle `Deployment` spawn, the Deployment HITL stop, the OpenChamber rename UI eyeball, and any loopFingerprint re-approval are **user-owned legs**.

## Acceptance → chunk traceability (final review judges against this)
| # | Card acceptance criterion | Chunk(s) |
|---|---|---|
| 1 | One `pipeline_*` call answers the whole Reconcile session-state leg: merged liveness + registry rows + pending Form | **C01** |
| 2 | Lives in the existing `card-runner` plugin, reusing block-fetch/forge/clock/registry legs — no new plugin | **C01** (structure honored across C01–C03) |
| 3 | Slim shape enforced: no tokens/cost/cache/assist keys, subagents counted not enumerated, capped with overflow counts | **C01** |
| 4 | Write legs callable: `awaiting-answers.jsonl` row, C08 question-record clear, Form settle | **C02** |
| 5 | Link discipline: slim per-run shape carries `{branch, remote, prUrl}`; boards Reconcile gains the always-link rule | **C01** (fields) + **C04** (doctrine) |
| 6 | Secondary consumer verified callable from a board-coord run (claim-time pre-check) | **C01** (demonstrated) |
| 7 | boards skill Reconcile section synced (`.rulesync` + `rulesync generate`); loop body untouched or re-approved | **C04** |
| 8 | Session rename uses the route OpenChamber respects, verified in the OpenChamber UI; raw PATCH proven display-ineffective | **C03** (+ user-owned UI eyeball) |
| 9 | Card links emitted as `.../b/<board_id>/ai-dev/<card_id>` (canonical `/b/`; short `/cards/` banned) | **C01** (emits) + **C04** (doctrine) |

## Commands (runnable by agent-test and agent-dev-local in this environment)
Plugin-lane validation only — **there is no unit-test suite, no docker daemon, and no `helm` in scope for this ticket.** "Tests" here mean the pinned type gate, the `node --test` runtime floor, the bash surface suites, rulesync drift, and aislop.

- typecheck (the ONLY type check — **never bare `npx tsc`**; `npm ci` is a precondition, a missing `node_modules` reports `TS2688` which is not a defect):
  `npm ci && npx --yes --package=typescript@7.0.2 --package=@types/node@26.6.6 -- tsc --noEmit -p tsconfig.opencode.json`
- runtime floor (behavior; per the plugin-lane glob, not a global one):
  `node --test tests/opencode/*.test.ts`  · or one file while iterating, e.g. `node --test tests/opencode/card-runner-registry.test.ts`
- doctrine/agent/loop surface suites (run after any `.rulesync` edit; C04):
  `bash tests/card-reconcile/surface.sh` · `bash tests/agent-perms/surface.sh` · `bash tests/agent-board-coord/rulesync-surface.sh` · `bash tests/board-preload-probe/surface.sh`
- rulesync (C04, sources + generated commit together):
  `npx --yes rulesync@37.0.0 generate` then `npx --yes rulesync@37.0.0 generate --check`
- quality gate (every touched file must clear it): `npx aislop ci --changes` (local scan; the `comment-slop` skill governs comment edits)
- grep assertions the tests encode (and review re-checks): the slim output carries none of `tokens`/`cost`/`openchamber`/`cache` keys; every emitted `cardLink` matches `/b/<board>/ai-dev/<card>` and NO output contains the `/cards/` form; the verb inventory `deepEqual` is exactly the four `pipeline_*` names; the reconcile read result satisfies `JSON.stringify(result).length <= reconcileByteCap` (the config-defined bound).

## Chunks
| id | title | size | wave | depends_on | why the dependency |
|----|-------|------|------|------------|--------------------|
| C01 | The read tool: `pipeline_reconcile_state` (merged liveness + registry rows + slim shape + link fields) | L | 1 | [] | defines the tool surface, the slim-shape contract, the `env` fetch transport + `reconcileByteCap` config, and the canonical `cardLink` |
| C02 | The write legs on the same verb (`record-awaiting` / `clear-question` / `settle-form`) | M | 2 | [C01] | adds an action-dispatch to the verb C01 creates and reuses the `env`/fetch mount C01 stands up |
| C03 | Rename fix: drive the OpenChamber-respected route + second store; probe + owner-visible verification | M | 3 | [C02] | rides C02's action-dispatch pattern; needs C01's env/fetch + tool surface for the rename action |
| C04 | Doctrine + skill + agent sync (boards Reconcile, Transport "THREE"→"FOUR", always-link, `/b/` form, regenerate, loop/allow-list check) | M | 4 | [C01, C02, C03] | describes the shipped shape — must land after the code so doctrine cites real behavior |

## Wave order
1. C01 (the one-session L load-bearing chunk; everything extends it)
2. C02
3. C03
4. C04

## Risks / assumptions
- **Liveness floor (A.4).** The tool derives liveness from `ctx.session.list` records — which are already cross-process (one shared db) — as the authoritative, process-agnostic floor, exactly as the boards Reconcile section already states. The per-process active map is an **optional best-effort accelerator**: the tool tries to read a sibling process's `/api/session/active` (port discoverable only from `~/.local/state/opencode/service.json` url + the init-script fixed `4096`); when that is unreachable it sets `activeMapSource:"unreachable"` and falls to the record-timestamp derivation. **The floor fails toward ALIVE**: absence from every reachable active map is NEVER sufficient to call a session gone — gone requires the terminal-field conjunction (terminal `outcome` ∨ `time.idle` present) ∧ registry terminal ∧ no fresher generation, with staleness measured through `elapsedJumpChecked`. R-1: on a host bump re-prove the verb's flat-id reachability (`search({namespace:"pipeline_reconcile_state"})`) and re-prove whether a new `ctx.session.active` surface appeared (would let the map be read without HTTP).
- **`env.fetch` mount (I.2).** C01 mounts a global `fetch` (with `AbortSignal.timeout`) onto the env so `forge.ts` `prUrl` and the optional active-map probe work; today the forge leg is inert. If the forge leg is unreachable at runtime, `prUrl` is **absent**, never fabricated. This is the one place a capability that is currently inert becomes live — flag in review.
- **Payload bound (no precedent).** No existing test asserts a token/byte bound on a tool answer, so C01 defines `reconcileByteCap` (a `readConfig` key + default + a read arm, riding the closed config shape) and the per-run caps; overflow is reported as counts, never by truncating into transcripts.
- **Rename (F) cannot be fully settled from the repo.** The display leg is the durable `session.renamed` event on the stream OpenChamber binds (port 4096 here) + a second git-config store; the probe is a live write. C03 ends honest if the write cannot land in-session; the UI eyeball is user-owned.
- **Form settle verb existence is ungrounded.** `ctx.session.form.cancel` is not in the docs and the repo mounts only `form.list`; C02 probes it and takes the HTTP DELETE or the documented shell leg otherwise (DECISIONS D).
- **Adding a 4th verb is a re-pin event** (EXPLORE A.2). Inside `registry.ts` it avoids the barrel leg-set pin, but the tool-name `deepEqual`, the negative-token grep, and the "THREE"→"FOUR" surfaces must move with it — enumerated in C01/C04.

## Human / user-owned legs (never executed by a chunk)
- Deployment HITL stop + the reconciler's TOP-LEVEL `agent-dev-deploy-pr` deploy-fixer spawn after final review (boards Stage map `Deployment` row) — this run reports `ready-commits-local`.
- OpenChamber UI verification of the rename (C03): the new title visible in the OpenChamber list, not only the API record.
- loopFingerprint owner re-approval — ONLY if the loop body must change (the plan keeps it byte-untouched, so expected N/A).
- Landing on `main` (PR create/merge) — the repo's hard rule; ends at local commits.
