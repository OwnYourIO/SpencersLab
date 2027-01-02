# PLAN: swift-spellbreak — runtime PEFT adapter on the Swift-Qwen4 IQ4R TP2 lane
feature: 2026/2026-12-ad-537-feat-swift-spellbreak-runtime-adapter
card: `CARD.yaml` — board AD-537 (AI-Dev, `rTWu4iR2Ri3mn5ZyF`); coordinator-written snapshot.

## Goal
Convert `radiance-swift-tp2` (services/gpu/prod, parked) to the fleet `models:` FORM on radiance 2.13.0 and serve the Spellbreak PEFT adapter as a runtime `lora:` child, so ONE pod answers `swift-qwen4-35b-tp2` (base, unchanged) and `swift-qwen4-35b-tp2:spellbreak` (adapted), selected per request by model name. Expose it in litellm as new `Small Uncensored` / `Medium Uncensored` groups plus a `swift-spellbreak` lane row, and author every cluster/owner leg as a record — this run mutates nothing live.

## Out of scope
- Any live cluster mutation: no ramp, no sync, no probe, no `kubectl` (ArgoCD applies; owner legs recorded in `CLUSTER-LEGS.md`, C05).
- NOT a rebuild: no `.rad` re-quant/republish, no `rad-convert --lora` bake, no radiance-omni fork adoption, no adapter modification. Rebuild/fork are approval-gated fallbacks if the weights-dump probe closes the stock route (RESEARCH verdict iii).
- No agent-catalog exposure: no `.opencode/opencode.jsonc` gpu-ai rows, no new agent tier picks (plan decision D-P2 below; owner may reverse).
- Never the W7900/gfx1100/libr3d path (runtime text-LoRA unproven there — RESEARCH A5); TP2 gfx1201 only.
- No `lora-target-modules` narrowing, no drafter removal: a refused site is a gate failure to report, never a knob (owner constraint).
- Merging to main / advancing main: user-owned.

## Commands
Validation only — the repo has no unit-test suite; dev runs these, review re-runs them, plus CI read-back on `-pr`.
```
export PATH=$HOME/.local/bin:$PATH           # helm lives here; without it helm-guarded tests mass-skip
helm lint charts/radiance
helm template charts/radiance
helm lint charts/litellm
helm template charts/litellm
python3 -m pytest charts/radiance/tests -q   # per-directory: basenames duplicate across suites
python3 -m pytest charts/litellm/tests -q
bash tests/pipeline-models/surface.sh
bash tests/services/ai-router-trio.sh
bash tests/services/ad-437-consumers.sh
bash tests/cf178-hop/surface.sh
bash tests/base-appset-revision/surface.sh
rulesync generate --check
npx aislop ci --changes
```
**Baseline-comparison law (mandatory, EXPLORE §5):** pre-existing red exists on origin/main — radiance pytest ~13 failed (c06 stray-scan/c15/contract/renovate-ledger/resting_lanes/scrape-annotations), `tests/pipeline-models` **M1** and `tests/services/ai-router-trio` **c1** first-failure-identical. dev and review MUST prove the FAILED set on the branch stays byte-identical to a same-worktree `origin/main` run — a new red is a fail, an inherited red is not.
NOT repo Commands (cluster legs — C05 records them): `radiance --check` key-spelling confirmation, `rad-info --weights-dump`, post-boot `/v1/models` child-card shape, litellm colon pass-through probe, refusal A/B, VRAM/boot-print delta, pair ramp, `/models` headroom, manual Argo sync.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | radiance chart: serve-FORM `lora:` arms + `adapter:` directory staging + chart tests | L | 1 | [] | foundational interface — no lane can author what the FORM cannot emit |
| C02 | services: convert `radiance-swift-tp2` to fleet `models:` + adapter block + 2.10.0→2.13.0 (parked) + test needles | L | 2 | [C01] | interface — the conversion consumes C01's arms; c27/c06/testlib FORM needles move with it |
| C03 | litellm: `Small Uncensored` + `Medium Uncensored` + `lane:swift-spellbreak-tp2-1m` + carry #692 seat + census/golden | L | 3 | [C02] | data — D43 move-together: the `model:` bytes must equal the served bytes C02 lands |
| C04 | agents-models note + rulesync regen + cf178-H1 dual-read + catalog decision record + surface cross-reads | M | 4 | [C02, C03] | cross-reads grade the final lane/served-id bytes; H1 fix needs the converted form landed |
| C05 | `CLUSTER-LEGS.md` record + final full-surface validation sweep | S | 5 | [C01–C04] | the leg sheet enumerates the settled end state; the sweep is the pre-review-full gate |

Initial Deployment (`-pr`, checked Lifecycle): the plan names ONE `charts:` entry — category `gpu`, appName **`radiance-swift-tp2`**, file `services/gpu/prod/values.yaml` (roster :265-268). The key is REUSED, so no new `charts:` key lands (ai-router-trio chartkeys freeze stays intact) and `agent-deploy` ADDS a `revision: <ticket-branch>` line to that existing entry at Initial Deployment and sets it back post-merge — the AD-519 §F/§I author-with-revision/set-back pattern; EXPLORE §6's ordering gotcha is answered: the entry already exists, so no same-PR key creation is owed.

## Wave order
1. C01
2. C02
3. C03
4. C04
5. C05
Serial by design: writer-overlap law (one dev holds the tracked files at a time) and every later chunk consumes the prior chunk's landed bytes.

## Key authored shapes (interfaces, not line-level)
- **Chart `lora` arm (C01):** fleet `models:` entries gain structured `lora:` (map NAME→PEFT-dir path) and scalar knobs `RADIANCE_MAX_LORAS`/`RADIANCE_MAX_LORA_RANK`, emitted as engine keys `lora:` + `max-loras` + `max-lora-rank` inside the entry (RESEARCH A2 spellings; `lora-dir` is generator-only — NOT used). Single-entry FORM stays untouched (no consumer; keeps the closed vocabulary small).
- **Chart `adapter:` staging (C01):** fleet-branch `fetch.sh` gains a per-entry `adapter:` sub-map (`dir` + `files:[{rfilename,url,sha256,size}]`, marker-gated, `.part`-resume + double sha256 like the existing legs) staging a DIRECTORY of named files with NO convert step — the smallest correct generalization of the C05 `build.safetensors` file-list leg (RESEARCH implication 3).
- **Lane conversion (C02):** one fleet `models:` entry (the base) carrying the unchanged 15-knob serve surface + `adapter:` (2 files at revision `18fdff75f84ff1a1a6d236a5d42ba0e83b601dec`, safetensors sha256 `c7c992c663a549979f5536e07e2dd0dadf098685a2f88ee8d6831143eabbd5eb`) + `lora: {spellbreak: <dir>}` + `max-loras: 1` + `max-lora-rank: 32`; image tag `2.13.0` with the digest `sha256:0e00ca2f8243da7e35f79df0eb0a57f76e0d1370034456f96bfada9d5ca0c328` as a ledger COMMENT only (D2 no-digest-field convention, :3547-3553); replicas stay 0. The colon id is ENGINE child-card behaviour — `RADIANCE_SERVED_ID`/entry key stays `swift-qwen4-35b-tp2` (RESEARCH implication 2).
- **Litellm rows (C03):** `Small Uncensored` → `hosted_vllm/swift-qwen4-35b-tp2:spellbreak` @ `gpu-radiance-swift-tp2`; `Medium Uncensored` → `hosted_vllm/muse-glimmer-30b-spellbreak` @ `gpu-radiance-glimmer-spellbreak-tp2`; lane row `lane:swift-spellbreak-tp2-1m` (D-P38 grammar — this is where the exposed name **swift-spellbreak** lives); `Medium` order-4 glimmer seat from #692 stays byte-identical (already on this branch).

## Risks / assumptions
- **Key-spelling evidence is docs+mirror, not Codeberg** (restricted): a wrong emitted key fails LOUD (`--check` refuses unknown keys; engine refuses over-rank with `RAD_E_FULL` — research correction 3), so an authoring error is boot-gated, never silent. The probe legs pre-verify before any ramp.
- **Stock bindability is recipe-evidenced, bytes unproven**: if `rad-info --weights-dump` shows a `w5a8i8` rung on any target family, the runtime route is CLOSED on stock → owner decision tree in C05 (fork / bake / BF16 rebuild), this plan's chart arms stay valid authored artefacts.
- **Litellm colon `model:` byte has zero in-repo precedent** (EXPLORE §3): the pass-through probe is owed; rows ride a parked lane so the config renders and every repo Command stays green either way. If the probe shows mangling, the fallback is a clean alias + recorded gap (Open question Q1).
- **v1-vs-v2 artifact trap**: both `adapter_model.safetensors` are exactly 90,470,232 B — ONLY the sha256 gate distinguishes (`c7c992c6…` = v2; the handoff's `77df590d…` is v1 and must never appear).
- **Boot-print change**: an adapter forces unfused q/k/v GEMMs for ALL requests on the lane (base included) + slot pools; measured on the boot A/B leg, never assumed.
- The 2.13.0 move lifts the AD-350 C04 hold FOR THIS LANE ONLY (owner decision 1); `test_ad437_c15_glimmer_r3.py:182`'s "not to be copied" needle must stay TRUE for every other lane.

## Open questions
- **Q1 (litellm colon).** Author `model: hosted_vllm/swift-qwen4-35b-tp2:spellbreak` now (probe owed, ramp gated) or hold the rows for a clean alias until the router probe passes? — best guess: **author now** (the lane is parked; golden/config grade offline; the byte is the mission's wire id) — impact: if the probe later shows mangling, C03 rows need a follow-up edit; nothing live breaks either way.
- **Q2 (exposure shape).** Is `swift-spellbreak` exposed only as the `lane:swift-spellbreak-tp2-1m` row + the two Uncensored groups, or also as a bare `model_name: swift-spellbreak` row / alias key? — best guess: **lane row only** (alias keys stay exactly the 4 trio keys per the pinned test; bare-row era is llama-swap/vision) — impact: +1 row and census numbers if the owner wants the bare name; one small litellm follow-up edit.
- **Q3 (agent exposure).** Keep the Uncensored groups owner/human-facing (no gpu-ai catalog rows, no agent tier picks; colon catalog keys are unexercised per RESEARCH/EXPLORE §3-4)? — best guess: **keep owner/human-facing** (also avoids AD437_WHOLE_FILE_TOTAL/M1/PRE_GPUAI_SHA churn) — impact: reversing adds catalog trio rows + a rulesync tier row + two freeze re-signings in a follow-up.
- **Q4 (C05 shape).** `CLUSTER-LEGS.md` as its own chunk (review-covered) or folded into the plan's legs section? — best guess: **own small chunk** (the Deployment HITL stop hands the owner one reviewable artifact) — impact: one extra round-trip if folded; no byte difference.
- **Q5 (revision: authoring order).** Confirm the Initial-Deployment leg ADDs `revision:` to the EXISTING `radiance-swift-tp2` roster entry before C02 lands (AD-519 set-back pattern) rather than waiting for C02 — best guess: **add at Initial Deployment as `agent-deploy` step 3** — impact: only the deploy-leg sequence; `base-appset-revision` + trio KEEP enumerations are re-run by C02/C04 either way (EXPLORE §6).
- **Q6 (adapter_config.json hash).** The research pinned the safetensors sha256; the 1,114-B `adapter_config.json` sha256 was not recorded — dev fetches it at the pinned revision (public, ungated) and pins it; if unreachable, gate on size+revision and record the gap. — best guess: **fetch and pin** — impact: one values line + a belt strength, nothing structural.
