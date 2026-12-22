# PLAN: gpu model fleet cleanup — radiance prune/rename/rescale, glimmer lanes, llama-swap + litellm consolidation

feature: 2026/2026-12-chore-gpu-model-fleet-cleanup
card: `CARD.yaml` — BOARD RUN (AD-437). The card this run holds; coordinator-written at kickoff; a snapshot, never a freeze.

## Goal

Restructure the GPU model fleet per owner card AD-437: drop 8 radiance releases, rename 2 and rescale the survivors to a single UP TP1 lane (swift-tp1), add two parked glimmer KV-dtype lanes, delete the vllm shell entirely, prune both clusters' llama-swap catalogs to the 4-id keep-list with ALL peers dropped, and restructure litellm (tiers, chain terminal, route anchors, new rows) so every consumer — open-webui, immich-analyze, opencode providers, minuspod — rides the litellm front.

## Out of scope

- Cluster-side ops: ArgoCD sync, PVC expansion / pack retirement on the 300Gi llama-swap PVC, boot-prints on target, pack staging — owner/operator legs; the repo ships values and the boot print adjudicates sizing (repo law).
- `.agents/loops/card-reconcile.md` + `pipeline-worker.md` — BYTE-FROZEN, owner-gated; never edited. The Q3 cascade makes their `gpu-ai/qwen3.8-flash-next-radiance-long-context` literal STALE — the run REPORTS that staleness (RESULT + card comment); moving the literal is a fresh owner ruling (DECISIONS, Q3 rider).
- glimmer pack staging is an OWNER-GATED leg (Q2: "I'll make room elsewhere" — space is freed outside this ticket); the lanes ship parked (replicas 0) with pack facts authored, staging blocked until the owner says space exists; the pack files themselves are never committed (PVC-resident). Only the `radianceFetch:` lfsShas remain `<PLACEHOLDER: HF tree-API grounding at fill time>` until dev grounds them.
- `charts/radiance` itself — the chart survives (5 lanes remain); only its test lane-constants change.
- `containers/vllm-radiance-mxfp4/` — REMOVED with the chart per the Q8 ruling (C03 scope); the radiance naming-law comment loses its vllm-fork collision clause; the tags ledger stays as immutable history (no surgery).
- No AGENTS.md hard rule is touched; no hand-bumped versions; ArgoCD applies everything.

## Verified facts (evidence)

- Grounding: `EXPLORE.md` (file-structure map, per-release anchors, consumer table, test breadth — read 2026-12-21 at worktree HEAD; the 7494-line gpu values file's comments are load-bearing, cite by content not line) and `RESEARCH.md` (glimmer = Muse Glimmer 30B; q4/q8 = KV dtype i4r/i8 over ONE pack; v1-vs-1.5 window fork unresolvable from sources; disk ~291/300 GiB; RDNA3 wall until Radiance PRs #1442/#1443 merge).
- `helm` at `~/.local/bin/helm`, `rulesync` on PATH — verified 2026-12-21.
- Test surfaces verified present: `charts/radiance/tests/`, `charts/llama-swap/tests/` (incl. `evidence/` — 12 radiance peer files + `strata-peers-expected.yaml` + `strata-profiles-*` dirs, `golden/gpu.config.yaml` + `gpu-ai.config.yaml`), `charts/litellm/tests/` (incl. `golden/config.yaml`), `tests/litellm-catalog`, `tests/cf178-hop`, `tests/cf178-model-routes`, `tests/cf179-router-doctrine`, `tests/pipeline-models`, `tests/provider-loops`, `tests/card-reconcile`, `tests/services/{ai-router-contract,ai-router-trio,radiance-relocation,ad-388-c04-embedding}.sh`, `tests/notes/radiance-*.sh`.
- `renovate.json` carries ZERO vllm references (grep 2026-12-21); `containers/vllm-radiance-mxfp4/` exists; `charts/radiance/values.yaml:5` names it in the naming-law comment — both facts keep the container a KEEP.
- Card text read from the board 2026-12-21 (`get_card_details`): richer than the launch brief — swift-tp1→1 is "W7900 single-card alternation: at most one TP1 UP"; the vllm removal list is explicit; "Repoint everything to litellm" supersedes D42a.
- Batched question round ANSWERED 2026-12-21 (all 11 — verbatim rulings in DECISIONS.md): Q1 1.5 + community packs, window 1048576; Q2 owner frees space outside the ticket; Q3 CASCADE EVERYWHERE; Q4 terminal confirmed; Q5 minuspod in scope; Q6 MTP 3; Q7 purpose-only; Q8 container REMOVED; Q9 provider pruned to keep-list; Q10 whisper verify-and-keep + Vision new; Q11 hopper only.
- Cascade served-id targets derived from the repo's `-tpN` served-id law (verified 2026-12-21): flash-tp1 serves `qwen3.8-flash-next-radiance-tp1` (values 4267-4269), swift-tp2 serves `swift-qwen4-35b-radiance-tp2` (tests/pipeline-models/surface.sh:1346-1349) — so the renames land on `qwen3.8-flash-next-radiance-tp2` and `swift-qwen4-35b-radiance-tp1`.
- Frozen-literal hit map (grep 2026-12-21): `.agents/loops/card-reconcile.md:5,30`, `.agents/loops/pipeline-worker.md:5,20`, `tests/card-reconcile/surface.sh:85`, `tests/provider-loops/surface.sh:200-273`, `tests/pipeline-models/surface.sh:1266-1267,2116,2292` — all owner-gated (cf-178 rulings 5+6 pins); `tests/pipeline-models/surface.sh:1343-1349,2307` pins the swift trio keys (dev-editable, NOT an owner-ruling pin).

## Commands

- lint: `export PATH=$HOME/.local/bin:$PATH && helm lint charts/radiance charts/litellm charts/llama-swap`
- render: `helm template charts/litellm` and `helm template charts/llama-swap` (the two charts whose values restructure); `helm template charts/radiance` unchanged-shape check after testlib edits are irrelevant (chart values untouched by C01/C06 except roster in service values) — run for safety.
- tests (pytest runs PER DIRECTORY — basenames duplicate across chart suites):
  - `pytest charts/radiance/tests -q`
  - `pytest charts/llama-swap/tests -q`
  - `pytest charts/litellm/tests -q`
  - `pytest tests/litellm-catalog -q` · `pytest tests/cf178-hop -q` · `pytest tests/cf178-model-routes -q` · `pytest tests/cf179-router-doctrine -q` · `pytest tests/pipeline-models -q` · `pytest tests/provider-loops -q` · `pytest tests/card-reconcile -q`
  - `bash tests/services/ai-router-contract.sh` · `bash tests/services/ai-router-trio.sh` · `bash tests/services/radiance-relocation.sh`
- grep checks (per chunk, see chunk files): dropped-release keys absent, keep-list ids present, peers sections empty, `vllm` absent from `services/gpu-ai/prod/values.yaml` + `.opencode/opencode.jsonc`, no dead served ids in the opencode catalogs.
- docs: `rulesync generate` then `rulesync generate --check` after C07's `.rulesync/` source edits (never hand-edit `.opencode/` twins or `AGENTS.md`).

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | radiance fleet restructure — drop 8 / rename 2 / rescale / MTP / open-webui repoint | L | 1 | [] | — |
| C02 | swift-tp2 KV/np analysis artifact | S | 1 | [] | — (read-only derivation, doc-only) |
| C03 | vllm removal — chart dir + container + gpu-ai shell + opencode trio + retired workflow + disable tests | M | 1 | [] | — |
| C04 | llama-swap prune BOTH clusters to keep-list + all peers out + strata HOPS only (controller stays, Q11) | L | 2 | [C01, C03] | same-file ordering: gpu values (C01 region) + gpu-ai values (C03 removes the vllm commented hop/tests first); evidence/testlib land once the release set is final |
| C05 | litellm restructure — drops/renames api_base, tier retargets, chain terminal, Vision/Voice/Experiment rows | L | 2 | [C01] | the surviving lane set + renamed Service hosts are C01's output; anchors retarget onto rows that must already exist |
| C06 | glimmer lanes — 2 releases (gpu roster+subtrees) + litellm lane rows | M | 3 | [C01, C05] | copies C01's lane-subtree pattern; appends into C05's restructured litellm file (no churn against a moving file) |
| C07 | consumers + docs — opencode catalogs, immich-analyze, minuspod seed, pipeline-models + AGENTS.md counts | M | 4 | [C04, C05, C06] | prunes against the FINAL keep-list (C04) and names the FINAL litellm row ids (C05/C06) |

## Wave order

1. C01, C02, C03 (independent; run in id order — coord holds tracked files one at a time regardless)
2. C04, C05 (independent of each other)
3. C06
4. C07

## Risks / assumptions

- The Q3 CASCADE moves both served ids through every non-frozen surface (`qwen3.8-flash-next-radiance-long-context` → `qwen3.8-flash-next-radiance-tp2`, `swift-qwen4-35b-radiance` → `swift-qwen4-35b-radiance-tp1`): C01 (subtree env + comments + radiance testlib), C05 (litellm alias keys + lane-row model strings + anchor targets), C07 (opencode trio keys + minuspod seed) all cascade together — a half-landed cascade is a dangling-alias class.
- The frozen runner-literal move is an OWNER leg: `.agents/loops/*` + the cf-178-pinned test surfaces (`tests/card-reconcile/surface.sh:85`, `tests/provider-loops/surface.sh:200-273`, `tests/pipeline-models/surface.sh:1266-1267/2116/2292`) keep the OLD literal by design — the affected pins are EXPECTED-RED until a fresh owner ruling moves them; dev reports the staleness, never edits (DECISIONS, Q3 rider).
- Chain terminal `lane:swift-tp1-1m` is CONFIRMED (Q4); the D15 ladder's 262144 rung has NO surviving source lane after the drops — documented collapse, not a fix.
- swift-tp1→1 while flash-tp1 and swift-tp2→0 honours "at most one TP1 UP" (W7900 alternation); the boot print on target is the receipt for KV/MTP sizing.
- Glimmer lanes are parked (replicas 0) and R9700-claim-only — the RDNA3 wall (Radiance ≤ 2.11.0, PRs #1442/#1443 pending) makes any W7900 claim a boot-time failure class; staging is owner-gated on the PVC-space leg (Q2).
- Strata: HOPPER ONLY (Q11) — controller/data/tests stay; only the two peers hops die, plus the hop's peers evidence.
- Line numbers throughout cite EXPLORE.md's 2026-12-21 read; dev re-locates by content.

## Open questions

The batched round CLOSED 2026-12-21 — all eleven questions answered; every ruling is recorded verbatim in DECISIONS.md and re-statused resolved in QUESTIONS.md. No open input remains on the run-1 plan.

Residual non-question legs (tracked, not asked): the frozen runner-literal move (owner ruling, expected-red pins until it lands), the glimmer lfsSha grounding (HF tree-API read at C06 fill time), and the PVC-space-freed leg (owner-side, gates glimmer staging only).

---

## REWORK waves (2026-12-21, owner instruction, post-merge of PR #531)

PR #531 merged+reverted+re-applied (main 36e77a5d0→3d2cdb349); the owner's six post-merge rulings (DECISIONS "REWORK" lines 41–48) are BINDING. This run is on branch `ad-437-chore-gpu-model-fleet-cleanup-1` (off 7d8fcd32c) and ends in a NEW PR. All rework subagents launch on `openrouter/qwen/qwen3.8-flash` (DECISIONS line 48).

C01–C07 above are the run-1 history (done); C08–C13 are new work. EXPLORE.md "REWORK scout" + DECISIONS "REWORK" ground every anchor; read both first.

## Rework goal

Undo the owner-rejected parts of the shipped fleet and restore calling: keep all 77 route rows at the 1M rung (with the three-way lockstep), make every `route:*` answer on the litellm front, stop the placeholder-lane fetch.sh crashes at PARSE, ingest the owner's four OpenChamber floor rows verbatim, restate the pipeline-models map route-centric, and converge the reddened graded surfaces in one test-session round.

## Rework out of scope
- The owner-gated frozen runner-literal surfaces (unchanged staleness report from run 1); the glimmer/pack-builder staging legs (Q2 space word, pack builder); the litellm DB/virtual-key data itself (owner probes only, no MCP reach); main-checkout owner edits (read-only).
- No chunk scopes test-file, golden, or plan-folder writes to agent-dev (F5 law, six run-1 instances — all such legs land in C13, which the test session owns).
- The three placeholder lane VALUES stay marked placeholders (never a guessed digest).

## Rework commands (validation)
- `export PATH=$HOME/.local/bin:$PATH` first (helm lives there).
- radiance per-lane fetch.sh: render all 7 releases from `services/gpu/prod/values.yaml` (recipe `charts/radiance/tests/radiance_testlib.py:798–823`), `bash -n` + `sh -n` each extracted script; `helm lint charts/radiance`; `pytest charts/radiance/tests -q`.
- litellm: `helm lint` + `helm template charts/litellm`; `pytest charts/litellm/tests -q`; `bash tests/litellm-catalog/surface.sh`; rendered rung + fallback-map-entry greps.
- opencode: node JSONC strip-parse of `.opencode/opencode.jsonc`; the 36-twin + floor-row greps.
- docs: `rulesync generate` + `rulesync generate --check`; `bash tests/pipeline-models/surface.sh` (M1/M6 green; M8/M9 re-frozen in C13); `bash tests/services/ai-router-trio.sh`; `pytest tests/card-reconcile -q`; `npx aislop ci --changes`.

## Rework chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C08 | fetch.sh remediation — quote the four FORM scalars (parse-clean, values untouched) | S | 5 | [] | — (chart FORM only) |
| C09 | rung revert — 36 route rows → `*mi-fast-1m`, fallback map → 3 lane entries, catalog twins → 1048576 (three-way lockstep) | M | 5 | [] | — |
| C10 | litellm route:* alias restoration (gated on RESEARCH R1; repo-side only + owner probes) | M | 6 | [C09] | authors over the post-revert rendered rungs; alias tests read the render; same file |
| C11 | opencode owner-floor ingest — 4 rows verbatim (embedding-key collision to test-side) | S | 6 | [C09] | same file: merge after the 36-twin flip, never race the revert bytes |
| C12 | pipeline-models model-map redo (route-centric; keep M1's two literal cells) | M | 7 | [C09, C10] | doctrine prose must match shipped 3-entry ladder + restored alias surface |
| C13 | rework test + doc-surface convergence (test session owns: goldens, surface.sh re-pins, M8 re-freeze, fetch.sh AC, alias legs) | L | 8 | [C08, C09, C10, C11, C12] | every dev chunk reddens graded surfaces; freeze the era ledger ONCE after all land |

## Rework wave order
1. Wave 5: C08, C09 (independent of each other; run in id order)
2. Wave 6: C10, C11 (independent of each other; both gated on wave 5)
3. Wave 7: C12
4. Wave 8: C13

## Rework risks / assumptions
- C09's anchor flip reuses the existing `*mi-fast-1m` (defined on `lane:swift-tp1-1m` @:460-461): all 77 route rows then share one rung anchor and the lane's `max_input_tokens: 1048576` @:461 is the single truth — no new anchor, no lane-window edit. The 3 real 524288 LANE rows (@:432/@:445/@:504) keep their windows untouched.
- The chain-law consequence (DECISIONS-43): map collapses to the 3 lane sources (41/36/3 sets from EXPLORE §1a/§1b); the plan records the route rung 1048576 entry-free sentence, consistent with the D15 rung-VALUE law.
- C10's shape is research-driven; the wire-level 400 fix (if DB/key-side) is an owner leg and cannot be agent-verified — the repo-side scope + probe list is the deliverable.
- C12 must not drift into the freeze set (boards skill, AGENTS.md, loop files); the two M1-pinned cells keep their `gpu-ai/<served-id>` literal.
- Line numbers cite the 2026-12-21/22 rework scout read; re-locate by content.

## Rework open questions
The rework round accumulated ONE ask (folded through the triage ladder — the research rung is RUNNING IN PARALLEL, so it was resolved by gate, not by the planner):

- **RQ1 (rework scout §1c).** LiteLLM `route:*` answers HTTP 400 at the model-AUTHORIZATION layer on the live front (reproduced: `model=route:coord`, 15 hits 2026-12-22) even though all 77 rows render into the mounted ConfigMap. Root cause is NOT repo-derivable (no master-key `/model/info` and no litellm-DB MCP reach; upstream 1.114.2 DB-mode vs the D-P48 per-caller virtual-key model lists are the two live candidates). — treatment: **planner-continue, no user ask**: the alias chunk C10 GATES on RESEARCH.md "RESEARCH rework R1" (running now) and executes its branch — (a) repo alias-surface fix, or (b) per-key allow-list is an owner leg (repo ships the probe list + comment, no speculative config). — impact: C10 cannot start until R1 lands; if R1 reads branch (b), the live 400 persists until the owner mints/updates the keys (D-P48 owed-leg collision), and the rework's "route:* answers" ruling becomes a split repo+owner completion.