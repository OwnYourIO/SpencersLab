# PLAN: Audit and consolidate all agent permissions + skills; document subagent-call surface
feature: 2026/2026-12-cf-197-refactor-agent-permissions-skills-audit
card: `CARD.yaml` — BOARD RUNS ONLY (coordinator-written at kickoff). The card this run holds (AD-197); a snapshot, never a freeze. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Phase 1 (DONE): exhaustive inventory of all 36 agent definitions + the machine-global runtime roster — canonical at `PERMISSIONS-INVENTORY.md` (543 lines, owner-approved 2026-12-11). Phase 2 (executable now): consolidate the agent surfaces in `.rulesync/` per the eight owner-gate rulings Q-A–Q-H, ship the two named requirements (coord callable-subagent roster; reconcile creation roster + ruled engine-verb rows), and land sources+mirrors+re-pinned suites together.

## Out of scope
- No cluster work of any kind. "Deployment" here = `rulesync generate` + commit + PR; no ApplicationSet/ArgoCD leg.
- The reconciler's **generic subagent-creation privs** are removed / never present and never widened (card binding note, preserved by the Q2 + gate rulings). Engine-verb registration (`pipeline_status` + `pipeline_reconcile_state` on `agent-card-reconcile`, NOT claim/release) is in scope per owner RULING 2026-12-11 Q2 — C04.
- Machine-local files (`~/.config/opencode/opencode.json`, `~/.config/kilo/kilo.jsonc`) and the scheduler are owner territory — inventory subjects / owner-executed legs, never agent edits.
- `.opencode/plugin/**` is hand-managed (never rulesync-generated) and outside this ticket's touched set EXCEPT the two `card-runner` files C10 edits per the owner's R2 disposition ("code-pr and agent-dev-pr") — string-literal roster updates only, no regenerate implication.
- The canonical inventory stays FROZEN as the approved Phase-1 snapshot of base `7bf25587548198d6ca5df0fc1f76b9b88b819ed8`; Phase 2 does not rewrite it (G-43/G-28/§4-note prose folds stay documented there).
- cf-194 citations stay accurate: folder only on `origin/cf-194-*`; S-series = S1–S8 edit surfaces.

## Commands
No unit suite; "tests" = these. Every pipeline lane ships `shell '*' ask`/deny baselines and A19 pins the battery un-allow-listed: run wherever the owner is at the prompt (`permissionAutoAccept` stays available), else record `=> ask-deferred` honestly. Grant-changing chunks (C04, C05, C08, C09) run their pins for REAL — no deferral on those legs. Full battery real-green mandatory at C06 before Final Review (owner ruling Q5).

- sync: `rulesync generate` (v37.0.0; THE single sanctioned generate point — C06 only) then `rulesync generate --check` → rc 0; second generate = no-op (idempotence); mirrors land 33 → **24** (`delete: true` prunes the nine V1 mirrors — proven, no manual mirror-rm leg exists)
- battery: `bash tests/agent-perms/surface.sh` (baseline 24 ok @7bf2558 — count/arms moved by C04/C05/C08/C09 re-pins; A5/A6 heal at C06 where the real generate makes them green by construction), `bash tests/standalone-agents/surface.sh` (12 ok baseline; S8/S10 heal at C06), `bash tests/cf197-permissions-audit/surface.sh` (row-count legs on the base-revision law; leg list = the suite's PRINTED tally — batch notes disagree (t1–t26 / t1..t29+t33 / live tokens t1–t30+t32+t33); the suite is the authority), `bash tests/card-reconcile/surface.sh`, `bash tests/agent-narratives/surface.sh` (N7 terminal-red), `bash tests/agent-dev-deploy/surface.sh`, `bash tests/coord-inwork/surface.sh`, `bash tests/agent-board-coord/{agents-md,gate,rulesync-surface}.sh` (c1/c7/c10 + gate t14 heal at C06), `bash tests/legacy-agent-routes/surface.sh`, `bash tests/cf178-reconcile/surface.sh` (K7 both halves). Final-sweep reds must all belong to C06's NAMED terminal ledger (14 wave-parked reds + the proven helm-vendoring environmental class: litellm-catalog c1, notes/radiance-runbook T2) — membership is the pass test; zero `[lag class proved]` skips post-regenerate
- config (C07, Q-F ruled): `.opencode/opencode.jsonc` `tool_output.max_bytes` 100000 → **200000**, stale "~75 KB" rationale comment fixed; AC = cap > `.opencode/skills/boards/SKILL.md` bytes (real `skill boards` load un-truncated preferred)
- quality: `npx --yes aislop ci --changes` (CI floor 80) — local pre-run at C06, CI covers the PR
- plugin lane (C10, then re-proven at C06): `node --test tests/opencode/*.test.ts` — **GLOB form mandatory; directory form fails node v26.5.0** — + pinned TS gate (`npm ci && npx --yes --package=typescript@7.0.2 --package=@types/node@26.6.6 -- tsc --noEmit -p tsconfig.opencode.json` — never bare `npx tsc`) + `bash -n scripts/agent-board-coord-gate.sh`
- base-snapshot count law (post-C08): inventory row-count verifies against `git ls-tree 7bf25587548198d6ca5df0fc1f76b9b88b819ed8 -- .rulesync/subagents/` (36), never live `ls` (sources drop to 24)
- `helm` not needed (no chart files in scope)

## Phases and gate
**Phase 1 — DONE + APPROVED 2026-12-11.** C01 staged, C02 verified + landed the canonical 543-line `PERMISSIONS-INVENTORY.md` in the ticket folder (staging stub awaits coord `git rm`).

**OWNER GATE — RULED 2026-12-11** (`STATE.json` `gates.owner_gate_state: ruled`; eight verbatim rulings Q-A–Q-H in DECISIONS.md): Q-A retire aliases (migrate), Q-B keep the scout/planner 4-set, Q-C delete the nine V1 `#-pipeline` stage files, Q-D delete the 16 `opencode_worktree_create` rows, Q-E fix `agent-test` (live context allows + plans-write row), Q-F raise `tool_output.max_bytes`→200000, Q-G MCP tier rows on the six standalone agents, Q-H keep ask/review/planner separate; catch-all none. The planner's pre-guesses are void where they differ. **ADDENDUM 2026-12-11 (R2 disposition, owner custom text: "code-pr and agent-dev-pr"):** the three R2 items are NOT owner legs — they fold into the run as chunk **C10** (plugin literals + gate-script set + retired loop operand, lanes per grant: code-pr primary ask-resolved, agent-dev-pr per-file fallback).

**Phase 2 — execution (C03–C10).** Counts after every deletion: sources 36 → 33 (C05, −3 aliases) → **24** (C08, −9 V1); permission-bearing 27 → 24 → 24; V1 9 → 9 → **0**; coord family 6 → **4**; `opencode_worktree_create` rows 16 → **0**. Runtime roster: 24 repo + 8 machine-only = 32 distinct names (was 44); sole surviving name-collision with the global map: `review`.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Build permissions+skills inventory (staged) | L | 1 | [] | DONE — approved 2026-12-11 |
| C02 | Verify inventory; land canonical copy (code-pr) | M | 2 | [C01] | DONE — approved; gate ruled from it |
| C04 | Named req 2: reconcile creation roster + no-generic-privs + ruled `pipeline_*` rows + re-pins | M | 3 | [C02, gate] | disjoint files from C05; rows ruled by Q2 |
| C05 | Q-A alias retirement: delete 3 sources + migrate EVERY address (commands/rules/skills; suite arms via test session) | L | 3 | [C02, gate] | the migration; wave-3 run order C04 then C05 |
| C08 | Q-C delete 9 V1 stage sources + Q-D remove 13 surviving `opencode_worktree_create` rows + count/row re-pins | L | 4 | [C05] | counts (24/0) and the A12 five→four pin only final after the alias state |
| C03 | Named req 1: callable-subagent roster section on the post-migration 4-file coord family | M | 5 | [C05, C08] | gate: operates on the 4-file family; rows settled after C08 |
| C07 | Q-F: raise `tool_output.max_bytes` 100000→200000 + fix stale rationale comment | S | 5 | [C04] | cap arithmetic vs post-C04 boards bytes; disjoint file |
| C09 | Q-E `agent-test` reorder + `.agents/plans/**` row + role-test prose; Q-G MCP tier rows on the 6 standalone files | M | 5 | [C08] | shares `code.md`/`code-pr.md`/`debug.md` with C08's row removals — sequential |
| C10 | R2 fold-in (owner: "code-pr and agent-dev-pr"): card-runner literals + gate-script set + retired loop operand | S | 5 | [C05] | cleans up the staleness C05's retirements create; runs last in wave 5 |
| C06 | THE regenerate (single sanctioned point) + folded micro-amendments (STATE deferred entry + C07 nits) + full battery vs the terminal ledger + aislop | M | 6 | [C03, C04, C05, C07, C08, C09, C10] | one coherent close: folds are generate INPUTS; battery proves the final tree once |

## Wave order
1. C01 (done)
2. C02 (done)
3. C04, C05 (post-gate; disjoint domains; run in id order — both touch `permissions.md`/`overview.md`, one commit each)
4. C08
5. C03, C07, C09, C10 (pairwise-disjoint except C09-after-C08 and C10-after-C05, both hold by wave; run in id order)
6. C06

## Run protocol (-pr lane, board run; updated post-gate)
- Implementer `agent-dev-pr` (C04, C05, C08, C03, C09); C07 runs on dev-pr too (`.opencode/opencode.jsonc` is dev's `ask` row — owner approves live at the moment of edit, Q6 posture; grant-verified 2026-12-11: `edit .opencode/opencode.jsonc: ask` sits in the dev pair's context-file block). C02 used `code-pr` (done). dev-pr commits its own work + reports hashes; coord adds bookkeeping commits after each review.
- **File DELETIONS are coordinator-executed** (`git rm` — the dev pair's enumerated shell has no `git rm`; precedent: staging-stub leg, coord's broad `git *` allow covers it). Order inside deletion chunks: dev lands all in-file edits (retargets, row removals) first → test session lands suite re-pins → coord `git rm`s the sources + bookkeeping commit → mirrors fall at C06's regenerate (`delete: true`). A wave ends only with the suites green at that wave's counts — no intermediate red state survives its wave.
- Suite re-pins route through the test session (dev is `edit tests/** deny`); the test session's OWN grants improve mid-run (Q-E at C09) — earlier re-pins (C04/C05/C08) rely on its live `tests/**` + context rows and report `ask` hits honestly.
- **C06 close mechanics (final replan addendum 2026-12-12):** C06 is the run's ONLY sanctioned `rulesync generate` point — the forbidden-pre-C06 generate-adjacent legs (agent-perms A5/A6, board-coord rulesync-surface c7/c10, agents-md c1, standalone S10, gate.sh t14) are lifted ONLY inside C06, where they heal by construction. C06 also absorbs the wave-parked micro-amendments (STATE `deferred` consolidated entry: A24 message-only fix pre-battery, three prose folds, R-2 cite fix as code-pr micro-leg, three safe C07 comment nits — H9 second parity arm skipped with dated note). Final battery reds are adjudicated by TERMINAL-LEDGER MEMBERSHIP (14 wave-parked classes + the proven helm-vendoring environmental pair); zero `[lag class proved]` tolerance-skips post-regenerate; mirrors end at 24 (pre-state 33 — the alias trio already fell at a wave generate; no manual mirror-rm leg exists).
- Alias law changes (Q-A): the three byte-identical alias pairs are GONE — remaining pairs (`agent-coord-local`↔`agent-coord-pr`, `dev-local`↔`dev-pr`, `agent-dev-local`↔`agent-dev-pr`, deploy pair) move SHARED rows in one commit (in-source Twin-law comments survive on those rows); `-pr` row deltas stay sanctioned.
- `question` stays explicitly allowed on every SURVIVING agent (A18 sweep at C06; deleted files exit by deletion, not by row-stripping).
- Touched set (gate-fixed): `.rulesync/subagents/**`, `.rulesync/rules/**`, `.rulesync/skills/**`, `.rulesync/commands/**` (ask — live owner approval), `.opencode/opencode.jsonc` (ask), `tests/**` via the test session, `.opencode/**` only via C06's generate.
- **OWNER-EXECUTED LEGS (recorded, never agent-run):** scheduler tasks + `permissionAutoAccept` toggles + machine-global files — that's all that remains: the earlier script/plugin/loop owner-leg candidates were FOLDED IN by the owner's R2 disposition (2026-12-11, custom text "code-pr and agent-dev-pr") and execute as chunk **C10** — `scripts/agent-board-coord-gate.sh` liveness set (legacy-keep default, comments corrected), `.opencode/plugin/card-runner/{compaction.ts,core.ts}` retired-name literals (hand-managed tree; no regenerate implication), `.agents/loops/pipeline-worker.md` operand-only line. Lane routing per C10: code-pr primary (its `edit '*' ask` baseline covers all three paths with live prompts), agent-dev-pr per-file fallback (unprompted `edit '*' allow` on all three). Scheduler STATE itself stays owner-owned regardless.
- Commits: trailer `Card: AD-197 cf-197-refactor-agent-permissions-skills-audit` via `git interpret-trailers`; token-clean messages (no `push`/`merge`/`main` substrings — cf-178 F35/F36); `git commit -F <token-clean-file>`.
- Push + PR ONLY at Deployment after the Final Review HITL stop + explicit owner go (`pipeline-push-pr`). Card stays **Executing** until release; `Finished` human-owned. HITL stops: Final Review, Deployment.

## Risks / assumptions
- **Suite-count churn is the run's main hazard**: A16 (27/9→24/9 at C05 →24/0 at C08), A12 alias arms (C05) + five→four kickoff-tool rows (C08), A24 stage-files arm (C08), standalone S-arms + `agent-board-coord` trio lanes + narratives/legacy lanes react to deletions. Mitigation: every count/parity arm re-pinned in-wave via the test session, never left for C06 to discover.
- Deletions + regenerate ordering: mirrors legitimately drift until C06 (`generate --check` red = expected mid-Phase-2, recorded as such at each review); C06's `delete: true` sweep removes `.opencode/agents/` orphans — review must confirm EXACTLY the 12 expected mirrors vanish + `AGENTS.md` regenerates from the rewritten rules source, nothing else.
- `pipeline.md`/`pipeline-resume.md` retargets to `agent-coord-local` change the plain-alias continuity owners used for saved approvals (cf-178 "a session under a retired name answers RUN") — Q-A knowingly accepts; the gate-script owner leg + loop hygiene cover continuity.
- Q-E is two capability increases on `agent-test` (live `.rulesync/{rules,skills}/**` + plans write) — owner-ruled; review must diff its row set against this exact ruling (A24-adjacent duty).
- Q-G rows make `admin-*` DENY (not ask) for the six standalone files — mirrors the shipped dev-family pattern verbatim per the ruling's "keep the repo's existing pattern"; AGENTS.md's admin-confirm rule survives because admin work is then an owner lane. Recorded in C09.
- Boards truncation survives until C06 regenerates + C07's cap lands (200000 > 146,4xx + C04's ≤1 KB with ~53 KB headroom).
- Grant rows may gate tool visibility (Q-D observation) — after C08 removes 13 rows, C09/C03 sessions report their actual visible tool counts; record, do not re-litigate.

## Open questions — round 1 ALL RESOLVED 2026-12-11; gate RULED 2026-12-11
Round-1 log (Q1–Q6) and the eight gate rulings (Q-A–Q-H) live in DECISIONS.md with dates; where the gate differed from the best guesses (Q1→Q-A/Q-C, Q2→grant-rows, Q4→raise-cap), the gate text is the authority. Round-2 items R2-1/R2-2/R2-3: **RESOLVED 2026-12-11 by the owner's disposition ("code-pr and agent-dev-pr") — folded into the run as chunk C10**, not owner legs; only scheduler toggles/machine-global remain owner-owned. No open questions remain; C10 carries the per-file lane routing and the legacy-keep-vs-drop reading test.

## Friction / decision homes
DECISIONS.md: Agent-Decides ruling, kickoff worktree fact, round-1 answers, the eight gate rulings, the replan entry. FRICTION.md: run-surface pain, coord-appended.
