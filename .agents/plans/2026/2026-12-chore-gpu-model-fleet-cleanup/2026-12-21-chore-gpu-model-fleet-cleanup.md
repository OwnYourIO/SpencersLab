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
(R1 LANDED + owner split-completion ruling recorded — STATE `rework.rq1_ruling`; the round-3 sequel to this thread is RQ2/RQ3 below.)

---

## ROUND 3 waves (2026-12-22, owner instruction post-merge of #532)

Two owner rulings open the round (DECISIONS :49/:50): C10's alias no-op is **OVERRULED** — route:* names must be MAPPED in `model_group_alias`; and **glimmer 1.5 IS supported** — R2 research produced the run recipe, the deploy lands it. C01–C13 stay as done history. Grounding: EXPLORE.md "ROUND-3 scout" §1–§5 (alias block :334–:358, 77 route groups :546–:1110, the §2a route→lane table, v1.114.2 alias-wins semantics, the rev-39/gen-42 NOT-ROLLED cluster verdict, the §5 red list) and RESEARCH.md R2 (recipe §6 Steps 1–5, postures E0/E1/E2, §Implications, R2's own open questions).

**FOLDED 2026-12-22: the round-3 batched round CLOSED — RQ2–RQ7 all answered (owner lines DECISIONS :52–:57), and the ROUND 3 plan is APPROVED (:57).** Shapes final: F4 alias→impl-group with the Smart retarget to the live `lane:flash-tp2-524k`; fleet engine bump 2.11.0→2.12.0 (owner-ordered, supersedes the E0/E2 split + the renovate-lane expectation); Q2 space word RECEIVED (full ramp, no sync-hold); drafter 15 both lanes; RQ4 = owner legs, no repo change.

## Round-3 goal

Make the route names real on the alias surface (owner's mapping rule) in the final F4 shape — 77 route rows renamed to impl groups (per-row effort/priority/rung bytes preserved), the 36 Smart backends retargeted off the parked swift-flash lane onto the live flash-tp2 lane, 77 alias keys `route:x → impl:route:x` beside the 4 trio keys — and land the glimmer 1.5 deploy from R2's recipe: real lfs oids, the measured env set with the DFlash2 drafter at 15, the q8-first pair-exclusive ramp, and the fleet pin at 2.12.0. Every reddened graded surface converges in C16 (F5 law unchanged).

## Round-3 chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C14 | litellm route:* alias mapping — F4 alias→impl-group, Smart retargeted to live lane:flash-tp2-524k | M | 9 | [] | — (charts/litellm/values.yaml + pipeline-models riders; catalog + fallback map unmoved) |
| C15 | glimmer 1.5 deploy — R2 recipe + FLEET engine bump 2.12.0 + full ramp + drafter 15 | M | 9 | [] | — (services/gpu glimmer subtrees + charts/radiance/values.yaml:505; litellm zero-diff — no file overlap with C14) |
| C16 | round-3 test + doc-surface convergence (test session owns: alias/impl re-anchors, golden, M1/R2/c2, glimmer by-design flips, engine-pin era) | L | 10 | [C14, C15] | every dev chunk reddens graded surfaces; one freeze of the round-3 era after both land |

Wave 9 runs C14 → C15 in id order (**no file overlap — verified: C14 touches `charts/litellm/values.yaml` + pipeline-models SKILL riders, C15 touches `services/gpu/prod/values.yaml` glimmer subtrees + `charts/radiance/values.yaml:505`; C15 carries litellm zero-diff**, so the two dev rounds never write the same file concurrently and may run in either order or parallel); the C16 test-session round (wave 10) follows both — single freeze of the round-3 era (scout §5 legs + R2 Step-5 arms + engine-pin era legs).

## Round-3 commands
- `export PATH=$HOME/.local/bin:$PATH`
- litellm: `helm lint charts/litellm`; `helm template charts/litellm` + python anchor-resolved reads (alias keys = 81: 4 trio + 77 route; every alias target exists as a model_list group; anchor-resolved diff old route-rows vs new impl-groups — 41 Fast byte-ident modulo `model_name`, 36 Smart differ ONLY in the leg merge); `pytest charts/litellm/tests -q`; `bash tests/litellm-catalog/surface.sh`; `bash tests/pipeline-models/surface.sh` (+ `rework-model-map.sh` R2 arm)
- glimmer/radiance: `grep -c "<PLACEHOLDER" services/gpu/prod/values.yaml` (drops by exactly 2); `grep -n 'tag: "2.12.0"' charts/radiance/values.yaml`; per-lane fetch.sh render + `sh -n`/`bash -n`; `helm lint charts/radiance` + subtree template renders; `pytest charts/radiance/tests -q`
- overlap check (dev rounds must not share files): C14 → `charts/litellm/values.yaml` + `.rulesync/skills/pipeline-models/SKILL.md` (+ twin); C15 → `services/gpu/prod/values.yaml` + `charts/radiance/values.yaml`; C15 carries litellm + opencode zero-diff
- docs: `rulesync generate --check`; `npx aislop ci --changes`
- wire proof is OWNER-leg-gated (RQ4): stall triage rev39/gen42 → ArgoCD sync → rollout → P2 `/model/info` + a `route:coord` chat probe per the C10 probe file — never an agent act.

## Round-3 risks / assumptions (post-fold)
- The F4+retarget shape leaves a deliberate rung/backend seam: all 77 impl groups render rung 1048576 (C09's ruling stands) while the 36 Smart backends sit on the flash-tp2 lane that SERVES 524288 — an overlong Smart request passes the router pre-call check and dies at the backend, no hop (the 3-entry fallback map unchanged). This is the owner-ordered composition (RQ2+RQ3 with C09); stated in the values comment (C14), boot-print adjudicated, reported never guessed.
- The fleet bump 2.12.0 rolls EVERY radiance lane's pod template on next sync (incl. the UP swift-tp1 lane's next restart) — owner-ordered (DECISIONS :55); the renovate radiance 2.x PR is superseded, a no-op/expected-red is REPORT class.
- Pool PAIR-EXCLUSIVE: q8 lands replicas 1 and boots on merge/sync (space word received, RQ5); q4 ramps only after q8's receipts + scale-down (tree keeps q4 at 0; the flip is a receipts-gated follow edit).
- Scout verdict (2) stands: the pod has NOT rolled (rev 39 vs gen 42; mounted config #531-era) — the round's wire closure is owner-leg-sequenced (RQ4); the repo rounds proceed regardless.

## Round-3 open questions — CLOSED (batched round answered 2026-12-22; owner lines DECISIONS :52–:57)
- **RQ2** alias form/visibility — **F4 alias→impl-group FIXED** (F1 off the ballot; C10 no-op formally superseded; F2/F3 plan-void). The impl-group rename lists both name classes in `/model/info`, insuring visibility either way (:52).
- **RQ3** Smart targets — **RETARGET to live `lane:flash-tp2-524k`**; the card's Smart→swift-flash leg SUPERSEDED; backend anchors only, per-row effort/priority + 1048576 rungs preserved; dev authors `&leg-smart-live` from the shipped lane row (:53).
- **RQ4** live-verification sequencing — owner legs (stall-triage → sync → rollout → P2); **no repo change**; no chunk waits on it (:57).
- **RQ5** Q2 space word — **SPACE EXISTS, full ramp**: C15 lands the tree, lanes ramp q8-first on merge; no sync-hold; staging-blocker wording retired with dated history (:54).
- **RQ6** engine posture — **FLEET PIN BUMP 2.11.0→2.12.0** (owner-ordered, dated — outranks never-hand-bump; supersedes the E0/E2 split and the renovate-lane expectation; both glimmer lanes ride it; per-lane override dropped; renovate 2.x PR no-op/expected-red = report class; engine-pin era legs → C16) (:55).
- **RQ7** drafter — **15 on both glimmer lanes** (`RADIANCE_NUM_SPECULATIVE_TOKENS` "0"→"15"; boot-print law unchanged) (:56).
---

## ROUND 5 waves (2026-12-22, owner instruction on UNMERGED #545)

Two owner rulings + five batched answers (DECISIONS :60–:62): SEMANTIC TIER MODELS (`Fast`/`Smart` named groups behind ALL routes, swap-once at the tier; Heavy deferred) and SERVED-ID RADIANCE DROP (`radiance` out of served ids; engine knob = the `RADIANCE_SERVED_ID` env string, scout §D). Answers: (1) tier-as-group + anchor merges (alias-front and group-chaining RULED OUT by scout §B1/B2 source reads); (2) RELEASE NAMES TOO (the big §C cascade); (3) owner-floor record row RE-PINS; (4) trio display prose rewords; (5) trio alias keys re-spelled, targets STAY on lanes (coord decision recorded in :62). Round 4's RQ8 plain-`route:x`-group shape (DECISIONS :59) is the baseline all of this edits against; C01–C16 stay done history. Grounding: EXPLORE "ROUND-5 scout" §A–D (anchor sites, v1.114.2 mechanics, the NEEDLE/HIST/FROZEN class web, the engine-served-name fact) + the cluster-verify mirror-jam record (DECISIONS :63). Lands as commits on PR #545 (same branch, still open).

## Round-5 goal

Give the fleet semantic tiers: two routable `Fast`/`Smart` groups as the only backend-bytes definition sites with the 77 route rows merging anchors relocated ONTO them (vision folds in too), then strip `radiance` from the identity surfaces — five served ids end to end (envs, litellm model strings, trio alias keys, catalog trio rows + prose, consumers) and five release identities through the host/relabel/legend/doc cascade — with the discipline load carried by the class web: LIVE bytes move in lockstep, dated HIST sentences NEVER move, the frozen runner-literal class stays report-only (the rename makes it doubly stale — restated owner leg), and every NEEDLE converges once in C22.

## Round-5 chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C19 | tier shape — Fast/Smart groups hold backend bytes, anchors relocate onto them, vision fold, seam→tier comment, Heavy-deferral note; zero id moves | M | 11 | [] | — (opens the serial chain on charts/litellm/values.yaml) |
| C20 | served-id radiance drop — 5 envs, litellm model strings + 4 alias keys, 12 catalog trio rows + prose, 3 consumer sites (gpt-researcher tier-retarget = best guess) | M | 12 | [C19] | same file; anchors-first minimizes the string sites; record row EXCLUDED (C21) |
| C21 | release-name cascade — 5 roster/subtree keys, gpu-* hosts, k8s-monitoring verify-no-change, monitoring legends, owner-floor re-pin, SKILL+notes live docs, rulesync, frozen-runner REPORT | M | 13 | [C20] | same files finish the identity rename in one pass; Service DNS changes ride the litellm hosts moved here |
| C22 | round-5 test/doc-surface convergence (test session owns): golden re-capture, radiance_testlib live consts + receipt bars, c01/c05/c09/c11/c14 + sweeps w/ HIST exemptions, H1 + cf178-hop records frozen, M-arms, tier legs | L | 14 | [C19, C20, C21] | NEEDLE web keys off ALL renamed live surfaces; single era freeze (F5 law) |

## Round-5 wave order
Strict serial chain C19 → C20 → C21 → C22 (waves 11–14). The three dev chunks share `charts/litellm/values.yaml` (and C20/C21 share the catalog), so no parallelism is possible on this round; one-writer law plus content order (anchors before strings; served-ids before release identities, so each grep target moves once).

## Round-5 commands
- `export PATH=$HOME/.local/bin:$PATH`
- renders: `helm lint`+`helm template charts/litellm charts/radiance charts/k8s-monitoring`; anchor-resolved python diff C19 (render byte-identity except +Fast/Smart groups + vision fold) and C20/C21 (id/host-only deltas at the mapped sites); fetch.sh `sh -n`/`bash -n` per lane after C20/C21 (env values changed).
- greps: `grep -n "hosted_vllm/[a-z0-9.-]*radiance" charts/litellm/values.yaml` → 0 (post-C20); `grep -rn "gpu-radiance-" services/ charts/ --include=*.yaml` → comment/HIST-only (post-C21); roster/subtree key symmetry; the five env VALUES radiance-free while `/models/radiance/` + `RADIANCE_*` names persist.
- tests (per-directory): `pytest charts/litellm/tests -q`, `pytest charts/radiance/tests -q`, `pytest charts/gpt-researcher/tests -q`; `bash tests/cf178-hop/surface.sh`, `tests/pipeline-models/surface.sh`, `tests/litellm-catalog/surface.sh`, `tests/notes/radiance-roster.sh`, `tests/services/ai-router-trio.sh`, `pytest tests/card-reconcile -q`; golden re-capture recipe (`test_config_golden.py` header).
- docs: `rulesync generate` + `--check` (post-C21); `npx aislop ci --changes`.
- owner legs (NOT in any chunk): the mirror jam (below) gates ALL cluster effect; P2 `/model/info` readout still owed from round 4; post-sync boot receipts feed any re-pin.

## Round-5 risks / assumptions
- **THE GITHUB MIRROR IS JAMMED (DECISIONS :63) — nothing reaches the cluster until the owner (a) reconciles GitHub main (their direct commit 72f37dd broke fast-forward for the plain-FF push-mirrors; every fan since refused — chart versions built on forge main never shipped) and (b) merges #545.** Then auto-sync delivers everything at once: quoted FORM, real oids, replicas 1, tiers+renames, AND the checksum-annotation roll of gpu-litellm. Every round-5 AC is repo-grade; wire truth is owner-leg-gated. `selfHeal` already re-applied replicas 0 over the manual scale-up once — expected, not drift.
- Service DNS changes: renamed releases rename Services — only litellm api_base + monitoring labels reference them (peers gone since C04); C21 AC1 grep is the safety net; any miss fails loudly at the boot probe, not silently.
- The rename breaks the M1 :392 SUBSTRING needle (prefix-superset luck ends) — known, C22 re-pins; HIST plants and retirement records must pass UNCHANGED (their green-while-frozen status is itself the acceptance signal).
- gpt-researcher prod retarget to `openai:Fast`/`openai:Smart` is a behavior CHANGE (fixes two today-parked refs) made on scout's note + the "consumers ride litellm" doctrine — the round may downgrade to plain rename (OQ-1).
- Tiers are groups: directly routable (lane-default answers on the bare name) and UI-listed without the contested alias-row behavior (scout §B4; RQ8 premise); they add NO runtime hop (anchors are authoring-time only — §B3).

## Round-5 open questions (accumulated for the batched round)
- **OQ1 (C20).** Consumer tier adoption: charts/gpt-researcher retargeted to `openai:Fast`/`openai:Smart` (best guess — its current envs name the PARKED flash-tp1/swift-tp2 lanes, i.e. dead backends; the tiers route to the working pair), while `services/dev/prod/values.yaml:708-712` and minuspod stay RENAMED-IN-PLACE (behavior-neutral). — impact: if the round wants full adoption everywhere, one small follow edits the dev block + minuspod→`Smart`; if it wants zero behavior change, C20's gpt-researcher leg reverts to renamed ids (both spellings resolve — nothing blocks).
- **OQ2 (C19/C22).** Tier pickability: `Fast`/`Smart` are NOT added to the OpenChamber gpu-ai catalog (the c11 93-total era law stays; UI listing comes free with groups per scout §B4). — best guess: keep them out until the owner asks for catalog picks. — impact: if wanted, +2 rows ride a follow with the M8 era re-pin.
- **OQ3 (C21).** Display-prose wording for the 12 trio rows (ruling (4) says reword, not how): best guess `"<id> (TP1 lane, R9700)"` — engine word dropped, topology words kept. — impact: cosmetic, catalog prose only.

---

## ROUND 7 waves (2026-12-22, owner answers on the same branch/PR)

Two owner answers (DECISIONS :72, corrected 2026-12-22 at commit 604224be1): (1) **GLOBAL easy/hard flip** — the easy/hard assignment is uniformly backwards across all 11 roles: every `-hard` row → `*leg-smart-live`, every `-easy` row → `*leg-fast` (all 22, census stays 41/36; base + urgency rows untouched; no agent `model:` row, no loop-literal edit). (2) **DB-migration chunk RULED** — migrate `model_list` → `/model/new` (all 91 groups incl. Fast/Smart tier rows), verify, drop `model_list` rows, roll — unlocking live PATCH redirects of Fast/Smart; gated only on the throwaway-group probe of `/model/new` upsert semantics (R4's weakest claim); master-key custody stays owner-legged (no agent holds it; no MCP wrapper this round); post-migration operating model = scripted PATCH sets over the tier's route rows + tier group, payload generator's render snapshot is the re-seed source of truth. Config-edit-only stays until the migration chunk lands. Grounding: RESEARCH.md R4 §A/B/C (i4r is a compile-time opt-in gate, not a config gate — q4 already i8 on this branch, no chunk; tier redirects are config-owned rows refusing PATCH; coord mapping is launch-side) + EXPLORE ROUND-5 §B (tier mechanics) + chunks/C14.md + C19.md (anchor mechanics). Rounds 1–6 stay done history.

**Grounding correction (plan, recorded in DECISIONS):** DECISIONS :72's first census math (41/36 → 40/37) assumed `route:coord` + variants on `*leg-fast`. At HEAD 4201f62d2 the base AND five variants (easy/interactive/urgent/low/high) already merge `*leg-smart-live` (round-3's Smart set carried them; the round-6 Smart→glimmer-q8 retarget re-anchored the same name) — only coord-hard is on `*leg-fast`. The corrected owner answer (604224be1) supersedes both readings: the assignment is uniformly backwards across all 11 roles, so C23 flips **all 22** easy/hard rows — census **stays 41/36** (equal-count swap), base + urgency rows untouched.

## Round-7 chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C23 | global easy/hard flip — every `-hard` row → Smart, every `-easy` row → Fast (all 22 rows; census stays 41/36, equal-count swap) + pipeline-models coord prose | S | 15 | [] | — (opens the chain on charts/litellm/values.yaml) |
| C24 | model_list → DB migration via /model/new (owner-run) — all 91 groups, probe-gated, removal commit, checksum roll, live-PATCH proof | M | 16 | [C23] | same file: the removal commit must carry the final C23 anchor shape and the census the payload generator reads |

## Round-7 wave order
Strict serial chain C23 → C24 (waves 15–16). C24 is gated, not just ordered: the throwaway-group `/model/new` probe outcome + the `proxy_config_reload_interval_seconds` confirmation are execution prerequisites (the DB roster read is a best-effort verify artifact, NOT a gate — config-owned assumption accepted) — if the probe record is absent at launch, C24 returns NEEDS_INFO naming the probe (it does not write).

## Round-7 commands
- `export PATH=$HOME/.local/bin:$PATH`
- C23: `helm lint charts/litellm` + `helm template charts/litellm` + anchor-resolved render diff vs HEAD (only the 22 easy/hard rows' backend bytes swap; effort/priority/rung bytes identical on all 77); greps: route rows merging `*leg-fast` = 41, `*leg-smart-live` = 36, all 11 `-hard` on Smart / all 11 `-easy` on Fast; `rulesync generate --check`
- C24: generator output audit (exactly 91 unique payloads, params byte-equal to the render); removal-commit render (NO `model_list` key; alias map 4 keys + fallback 3 entries unchanged); `helm lint`/`helm template` pass
- tests (test session, per-directory): `pytest charts/litellm/tests -q` (SNAPSHOT :53/:74-76 — all 11 easy/hard entries flip leg (equal-count swap); `test_c14_rendered_census_plain_shape` :228 stays 41/36 — verify, do not re-count; `test_c13_route_backend_census` :2432; `test_config_golden` model_list-absent era); `bash tests/pipeline-models/surface.sh` (M1 backend-read + coord-cell needles)
- owner legs (never agent): the `/model/new` probe + migration calls + roll + PATCH proof + `route:coord` call; verify window = max(reload interval, 60s)

## Round-7 risks / assumptions
- The corrected owner answer (604224be1) supersedes both readings — the easy/hard assignment is uniformly backwards across all 11 roles; C23 flips all 22 rows (equal-count swap, census stays 41/36). The stale 40/37 and 46/31 readings are both void.
- C24's supersede-vs-duplicate branch is unproven (R4's weakest claim, no live probe run) — the duplicate branch's one-boot both-present window is accepted by design (DB ∪ config keep-set evicts nothing); the removal commit is atomic per branch and the rollback is a restore of the `model_list` commit.
- A tier redirect after migration is a scripted PATCH set over the tier's route rows + tier group — there is no "edit anchor" API (R4 §B5); config-edit-only stays the single-edit path until the migration lands.
- The `proxy_config_reload_interval_seconds` default-30s assumption is unconfirmed (not set in any values file); C24's verify window records the confirmed number.
- i4r on glimmer stays closed (R4 §A: compile-time opt-in in museglimmer.cpp:343; only glm5next/qwen4exp_fp8/qwen35_fp8 opt in; h256-only rotated kernels vs glimmer's h128) — the q4 lane is i8 KV (already on branch); any future i4r test assertion re-pins, no chunk in this round.

## Round-7 open questions — CLOSED (batched round answered 2026-12-22; owner lines DECISIONS :72 corrected, commit 604224be1)
- **OQ1** global flip — **GLOBAL easy/hard flip FIXED**: every `-hard` row → `*leg-smart-live`, every `-easy` row → `*leg-fast` (all 22, all 11 roles; census **stays 41/36**, equal-count swap; base + urgency rows untouched). Base-only and the 46/31 move-back readings are both void.
- **OQ2** pre-migration DB content — **config-owned assumption accepted; roster read is NOT a gate** (best-effort verify artifact only).
- **OQ3** post-migration operating model — **scripted-PATCH accepted**; all 91 groups migrate (incl. tier rows); payload generator's render snapshot is the re-seed source of truth.

---

## ROUND 8 waves (2026-12-22, owner instruction — additional models, on the AD-441 tier surface)

Owner ruling (DECISIONS :79): qwen3-asr, ming3-tts, qwen3-embed are the next unblocking work (voice-stack handoff: one Radiance fleet on the W7900, Pipecat realtime, Pi 5 satellites, Home Assistant brain). R6 research grounded all three packs (exist, TP1-only, bf16 first-boot, W7900 unproven for all three). The merge of `origin/main` (AD-441 tier surface — 18 literal rows: Small/Medium/Large/Experiment + 7 lane: + vision + 3 bare, zero anchors) was attempted and **ABORTED** — conflicts are real evidence; do not re-merge until this plan lands. Coordination rule: **prefer the AD-441 naming and approach**; the C24 generator/removal and any round-6/7 bytes colliding with the new tier surface get re-anchored to it, not the reverse. Rounds 1–7 stay done history; C24 stays HELD (owner: wait).

## Round-8 goal

Land the voice/embed fleet on the AD-441 tier surface as a **W7900-only** build: merge origin/main and re-anchor the C24 migration surface to the 18-row world (held, unpushed), extend the chart FORM to a multi-entry fleet file, then author the fleet build — swift `pin: true` plus voice/embed `flex: true` entries in the single `radiance-swift-tp1` release (embed = the 4B step-up) with LiteLLM bare rows — and document the direct-to-Radiance realtime path. All three packs exist with grounded oids; no pack-builder leg. Separate parked TP1 releases on the R9700 pair are DELETED as a path (owner OQ1 ruling).

## Round-8 chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C25 | AD-441 merge re-anchor — merge origin/main, resolve, re-anchor C24 generator to 18 rows + re-derive the held removal commit (still held) | M | 17 | [] | opens the round: every later chunk authors against the merged surface |
| C27 | chart FORM multi-model fleet extension — one W7900 release, swift pinned, voice/embed flex | L | 18 | [C25] | primary deploy chunk (owner OQ1): launches first after C25; the fleet build authors against its entry contract |
| C26 | fleet build — voice/embed entries in the swift-tp1 release's `models:` list (W7900-only, embed 4B step-up) + LiteLLM bare rows | M | 19 | [C27] | authors the entries against the C27 FORM extension; boot prints price swift-tp1's footprint first |
| C28 | realtime path verification + docs — Pipecat /v1/realtime direct-to-Radiance | S | 19 | [C26] | needs the fleet entry boot receipt; independent of C27 |

Wave 17: C25. Wave 18: C27 (primary deploy chunk — FORM extension first). Wave 19: C26 + C28 (C26 authors the fleet entries against the C27 contract; C28 verifies from the fleet boot receipt; independent of each other).

## Round-8 commands
- `export PATH=$HOME/.local/bin:$PATH`
- merge: `git merge origin/main` → `git status` clean of conflict markers; `helm lint charts/litellm` + `helm template charts/litellm` → rendered `model_list` = 18 rows, literal; `grep -rn "route:" charts/litellm .opencode/opencode.jsonc` → 0 (retired with AD-441); gpu-ai catalog = 4 tier picks + 12 trio + 3 floor rows (19)
- C24 re-anchor: generator emits exactly 18 payloads (params byte-equal to the merged render); held removal commit parent = merge result, diff = `model_list` removal + dated comment only; **never pushed** (verify `git log origin/<branch>..HEAD`)
- C27: FORM single-entry byte-identity diff + multi-entry render (swift pin + 3 flex); `helm lint charts/radiance` + renders pass
- C26: fleet `models:` render (4 entries: swift pin + ASR/TTS/embed-4B flex, correct served ids/bf16/TP1); fetch.sh `sh -n`/`bash -n`; `grep` fleet host/served ids; `helm lint charts/litellm charts/radiance`
- C27 (if ruled): FORM single-entry byte-identity diff + multi-entry render (swift pin + 3 flex); boot receipt `I kv:`/resolved-options
- docs: `rulesync generate` + `--check`; `npx aislop ci --changes`
- owner legs (never agent): the `/model/new` probe + migration calls + DB-roster read + roll; first-boot receipts for all three lanes; W7900 co-residency pricing

## Round-8 risks / assumptions
- The aborted merge's conflicts are evidence, not noise — C25 resolves them under the AD-441-wins rule and records each hunk; a blind `git checkout --theirs` without the audit is a review reject.
- C24's removal commit (6138501bd) deletes 993 lines of the 91-row surface — it is invalid against the merged tree and must be re-derived; pushing either copy before the owner verifies the DB roster leaves zero models live (the commit message says so).
- W7900 kernel coverage is unproven for all three (ming3 proven gfx1201 only; ASR h128/gqa2 RDNA3 row is the strongest evidence; ASR `attn_dense` h64 fallback is the weakest claim) — every W7900 boot is a receipt, never a prediction.
- The fleet FORM extension (C27) is the only route to W7900 co-residency; separate releases claim-block on the 1-card W7900 pool (swift-tp1 alternation law) and are claim-exclusive on the R9700 pair by convention.
- The embed ships the 4B step-up (owner OQ3, 40960 trained window, 5.03 GiB); the 0.6B drop-in pack stays unshipped (the existing bare 0.6B row stays on `gpu-llama-swap`; repointing it is a one-line swap back if the owner later wants the drop-in); the 8B (9.12 GiB) is a quality leg, not a slot fit.
- i4r/i6r are refused for all three plugins (plain `rad_kv_cache_dtype` helper) — bf16 first-boot everywhere; i8 is legal for ASR/TTS but unevidenced on RDNA3.

## Round-8 open questions — CLOSED (batched round answered 2026-12-22; owner lines DECISIONS :72 corrected round-8 fold)
- **OQ1** deploy shape — **W7900-only FORM extension**: the work isn't about the R9700; separate parked TP1 releases on the R9700 pair are DELETED as a path; C27 (FORM extension) is the primary deploy chunk, C26 builds the fleet entries in the swift-tp1 release's `models:` list (swift `pin: true`, voice/embed `flex: true`); boot prints price swift-tp1's footprint first.
- **OQ2** realtime path — **direct-to-Radiance** (C28 verifies from the fleet boot receipt, documents it; unchanged).
- **OQ3** embed size — **4B step-up**: `radiance-qwen3-embedding-4b-tp1`, `qwen3-embedding-4b`, 40960 window, 5.03 GiB (lfs oid e3f417c1…9e19); the 0.6B pack stays unshipped, the bare 0.6B row repoints only if the owner later wants the drop-in.

---

## ROUND 9 waves (2026-12-23, owner answers on R7/R8 — post-deploy investigation)

The fleet booted 2026-12-23 (`STATE.json` `post_deploy_investigation`): swift loaded/serving (29.44 GiB), embed-4B loaded (4.76 GiB), ASR loaded and batch-served (4.80 GiB) — 39.00 GiB of 47.98 GiB resident. Ming FAILED on the W7900 (gfx1100: 145 device bands — `attn_paged` h64/gqa7, `attn_dense_rope` h64, `conv1d` bf16; libr4d gfx1201-only; per-model, 4 attempts). ASR realtime was rejected on `session.type` (1 session, 0 turns). Owner answers (DECISIONS :80/:81): ming moves to the glimmer-q4-tp2 release (R9700 pair, gfx1201 kernels); the swift pod tries breezeblue as a W7900 flex entry using the nuvoid clone pack (licence rider and unvetted provenance accepted); Voice/Speech/Embedding become LiteLLM tier groups beside bare rows (Speech order 1 ming, 2 breeze); the ASR client swap is owner-side (Pipecat `OpenAIRealtimeSTTService` direct to Radiance) with repo docs corrected per R8.

## Round-9 goal

Relocate ming off the W7900 and onto glimmer-q4-tp2 (converting that release to the C27 fleet FORM, preserving every glimmer env byte), author breeze on swift as a receipt probe (its AC is the render plus the boot-receipt adjudication — the conv1d/conv_t1d bf16 gap predicts a per-model refuse), mint the Voice/Speech/Embedding tier groups beside the bare rows (21 → 22 → 26 rows), and correct the C28 Voice stack docs per R8 (transcription IS streaming; LiteLLM WS forwarding facts; `gpt-realtime-whisper` default; `OpenAIRealtimeSTTService`). No server-side changes in this round; the real-audio receipt re-run is an owner leg.

## Round-9 chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C29 | ming relocation — off the swift fleet, flex entry on glimmer-q4-tp2 (glimmer single-entry → C27 `models:` list, bytes preserved) + ming bare-row repoint | M | 20 | [] | opens the round: every later chunk authors against the moved ming host |
| C30 | breeze on swift — nuvoid clone-pack flex entry (priority 80, seqs 8 directly, receipt probe) + bare `breeze-tts-2` row | M | 21 | [C29] | fills the priority-80 slot C29 vacates in the same `models:` list (one-writer on the swift subtree) |
| C31 | tier groups — Voice / Speech / Embedding beside the bare rows (+4 rows, 22 → 26) | S | 22 | [C29, C30] | groups point at the post-C29/C30 hosts and sit beside the bare rows C29/C30 own (single homes: C31 edits no bare row) |
| C32 | ASR realtime docs + pass-through probe — correct the C28 Voice stack section per R8, run one `?model=qwen3-asr-1.7b` WS probe through the ai-router front, record the real-audio re-run shape as an owner leg | S | 22 | [C29, C30, C31] | docs must name the final hosts and groups; coord runs C31 before C32 (same wave, serial) |

Wave 20: C29. Wave 21: C30. Wave 22: C31 then C32 (serial — C32 reads the final LiteLLM shape).

## Round-9 commands
- `export PATH=$HOME/.local/bin:$PATH`
- C29: `helm lint charts/radiance charts/litellm` + `helm template` both; rendered swift fleet = 3 entries (swift pin 100, ASR flex 90, embed-4B flex 70, no ming); rendered glimmer-q4-tp2 fleet = 2 entries (glimmer pin 100 with all preserved env bytes, ming flex 80, TP1/512/4/bf16, fetch oids `ab4b0d5d…`/`eb797fd5…`); fetch.sh/serve.sh `sh -n` + `bash -n` clean; claim checks (swift 1×`amd.com/gpu-w7900`, glimmer 2×`amd.com/gpu-r9700`, request = limit); litellm render still 21 rows, ming row only host-changed.
- C30: rendered swift fleet = 4 entries in priority order, breeze bytes exact (window `"2048"`, seqs `"8"` directly — owner ruling OQ3, 1.75 GiB KV, 4 lanes, bf16, TP1, fetch oid `87aad170…1a75`); litellm render 22 rows, breeze bare row shape = C26 bare rows; helm lint/template pass.
- C31: rendered `model_list` = 26 rows (Voice×1, Speech×2, Embedding×1 + the four bare rows); group rows carry `order` inside `litellm_params` and `model_info.id` only (grep-zero `mode:`/`custom_llm_provider` in the new rows); helm lint/template pass.
- C32: `rulesync generate` + `rulesync generate --check`; section grep set (streaming-transcription, `gpt-realtime-whisper`, `OpenAIRealtimeSTTService`, booted 2026-12-23, ming on glimmer-q4-tp2) and stale-claim grep-zeros ("no transcription-form WS forwarding evidence", "fleet has not booted", "not yet boot-verified"); pass-through probe — one WS to the ai-router front's `/v1/realtime?model=qwen3-asr-1.7b` (virtual key), GA `session.update` + PCM16 append/commit, outcome recorded (admitted / rejected / not-yet-run with prerequisite named), direct still recommended either way.
- tests (test session, per-directory, F5 — dev never edits tests): `pytest charts/radiance/tests -q`, `pytest charts/litellm/tests -q`, `pytest tests/pipeline-models/test_voice_stack_docs.py -q`; `npx aislop ci --changes`.
- owner legs (never agent): first-boot receipts for glimmer+ming co-residency and the breeze probe; the ASR client swap + real-audio re-run; the held C24 generator/removal re-anchor to 26 rows (owner-gated, deferred — not in any Round-9 chunk). The LiteLLM pass-through probe is a C32 leg (gated on the live fleet + a virtual key), not an owner leg.

## Round-9 risks / assumptions
- Glimmer-q4-tp2 is still single-entry at HEAD — C29's conversion is shape-only for glimmer (every env byte preserved as an entry field, seqs made explicit at the FORM default 8, `pin: true` priority 100). Any byte drift reddens the glimmer test legs by design; the test session re-pins them. The boot print adjudicates whether the pin/flex ledger co-resides a TP1 entry beside the TP2 primary.
- Breeze on gfx1100 is a source-level prediction (R7 §3, row tables read at v2.12.0 and v2.13.0), not a boot receipt. The entry stays authored on a confirmed refuse (flex eviction is the designed shape); removal, R9700 fallback, or the upstream libr3d `conv1d_bf16`/`conv_t1d_bf16` port is the owner's call on the receipt.
- The nuvoid clone pack is unvetted (0 downloads, converted with the 2.6.0 image) and research/non-commercial only (API hosting counts as commercial) — owner-accepted in DECISIONS :80, recorded on the entry.
- LiteLLM pass-through for `/v1/realtime` is possible in principle (raw passthrough, both pins) but unproven live — the `_arealtime` pre-call gate was not traced in R8, and the `gpt-realtime-whisper` default plus Pipecat's missing `?model=` make direct strictly simpler. The owner ruled the probe runs (OQ6): C32 settles whether the gate admits the bare row; direct stays recommended either way.
- Row counts: 21 now, 22 after C30, 26 after C31. Every census/golden pin that counts rows is test-session work; the held C24 generator (18→21 era) must be re-derived to 26 before any owner seed — deferred, owner-gated.

## Round-9 open questions — CLOSED (batched round answered 2026-12-23; plan APPROVED)
- **OQ1 (C29).** Glimmer conversion knobs: `pin: true` + priority 100, explicit `RADIANCE_MAX_NUM_SEQS: "8"` — **FIXED as planned**.
- **OQ2 (C29).** Ming priority on glimmer: 80 (preserved from swift) — **FIXED as planned**.
- **OQ3 (C30).** Breeze seqs: **8 directly** (4 lanes, 1.75 GiB KV) — **DEVIATES from the plan's 4-first-boot best guess**; C30 ships `RADIANCE_MAX_NUM_SEQS: "8"` and no seqs follow-up is owed. The 1.52 GiB slack (7.46 GiB vs 8.98 GiB free, R7 §4) is recorded, not claimed.
- **OQ4 (C30).** Breeze entry stays authored on a confirmed refuse, decide on the receipt — **FIXED as planned**.
- **OQ5/OQ6 (C32).** **Run the LiteLLM pass-through probe** — **DEVIATES from the no-probe best guess**: C32 gains a probe leg (one `?model=qwen3-asr-1.7b` WS through the ai-router front against the running fleet, settling whether the `_arealtime` pre-call gate admits a bare row; outcome recorded, expected direct still recommended). Turn detection: record both client-commit (`turn_detection: null` / `False`) and `server_vad` (`{"type": "server_vad"}`, threshold 0.5 / 500 ms silence defaults) shapes, decide neither.
