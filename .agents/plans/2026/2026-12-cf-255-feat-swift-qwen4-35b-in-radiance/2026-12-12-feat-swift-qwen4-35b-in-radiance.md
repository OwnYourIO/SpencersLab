# PLAN: Swift Qwen4-35B-A3B (stock, IQ4R) as a Radiance PAIR + LiteLLM routes
feature: 2026/2026-12-cf-255-feat-swift-qwen4-35b-in-radiance
card: `CARD.yaml` — board run. The card this run holds (AD-255, card_number 255). Request text is the card description; checklists consumed at kickoff (Services gpu+gpu-ai, Type feat, Model(s) Local/gpu-ai, Lifecycle Kickoff→Deployment, HITL Final Review + Deployment).

> **REWORKED 2026-12-12 to the owner's ONE batched-round answers** (all 7 questions
> answered; owner-bound, take precedence over the first-draft best guesses). Headline
> flips: **djeddyau is the PRIMARY pack** (2.9.0-built, matches the fleet pin); the
> deployment is a **PAIR** (TP1 W7900 + TP2 R9700, mirroring the q435 pair); the window
> is **1M on both** (owner: "Qwen4 35b is 1m kv, so switft would be too"); **disk is
> DEFERRED entirely** (the run delivers parked lanes only — boot + PVC expansion are
> pure post-review OWNER legs). DECISIONS.md carries the dated owner-ruling lines.

## Goal

Integrate the STOCK Swift Qwen4-35B-A3B (ukisai finetune) as a Radiance `.rad` at the IQ4R rung — NOT IQ6R — into the gpu-cluster llama-swap fleet AND the LiteLLM front (`ai-router`), as a **TP1 + TP2 pair** mirroring the `radiance-q435` / `radiance-q435-tp2` pattern, so the model is served and reachable; the owner wires consumers and boots afterwards. A ready-made IQ4R stock-Swift pack EXISTS (RESEARCH.md headline); this is acquisition + integration, not a DIY conversion.

## Out of scope

- **The abliterated conversion.** The sibling card converts `OS-Software/Swift-Qwen4-35B-A3B-Uncensored-Heretic`. This card is the **STOCK** `ukisai/Swift-Qwen4-35B-A3B` line ONLY. Distinct bases (RESEARCH §Q2); tooling overlaps, weights do not.
- **IQ6R.** The owner-named `issac123321/…-iq6r-mtp-radiance` is IQ6R-only (67.52 GiB); the card rejects IQ6R. Not served.
- **DIY rad-convert.** A ready-made IQ4R stock-Swift pack exists (RESEARCH Q2); conversion is fallback-only and out of this run.
- **Consumer wiring.** `route:*` rows, the pipeline-models alias table, role×tier matrix rows, agent defaults, any `services/gpu-ai` values change. The owner configures usage/connections AFTER the model runs. This card delivers registration + reachability only.
- **The disk claim expansion / U-3 delete AND the boot.** OWNER: "DEFER ENTIRELY. The run delivers parked lanes (replicas: 0) only; the PVC expansion / U-3 delete and the actual boot are pure post-review OWNER legs." Boot receipts are documented as owner follow-ups, NOT chunk acceptance criteria. Every AC in this plan is verifiable on the rendered/parked surface (helm lint/template, pytest suites, shell suites, golden, catalog parity).
- **`services/gpu-ai/prod/values.yaml` radiance data.** The radiance family lives ONLY on `services/gpu` (cf-160 C02); gpu-ai is stripped, enforced by `tests/services/radiance-relocation.sh` p2.
- **modelsPvcSize / version bumps.** Never hand-bumped (AGENTS.md hard rule).

## Commands

Repo validation law (PATH first — without `~/.local/bin` pytest mass-skips its helm-guarded tests):

```sh
export PATH=$HOME/.local/bin:$PATH
```

- lint/render (per touched chart): `helm lint charts/radiance charts/llama-swap charts/litellm` and `helm template charts/radiance` / `charts/llama-swap` / `charts/litellm` (litellm needs `helm dependency update charts/litellm` first; render with `--set domain=spencerslab.com --set clusterName=gpu --set bitwardenIds.litellm=test-uuid`).
- test (per-directory — basenames duplicate across suites):
  - `python3 -m pytest charts/radiance/tests -v`
  - `python3 -m pytest charts/llama-swap/tests -v`
  - `python3 -m pytest charts/litellm/tests -v`
- shell suites (repo root): `bash tests/services/radiance-relocation.sh` (p5 `want` list now **ELEVEN** appNames — the two new `radiance-swift` / `radiance-swift-tp2` join the nine), `bash tests/services/ai-router-trio.sh` (the gpu `charts:` roster key-set fingerprint moves 25→**27** keys — a TEST-session recompute), `bash tests/litellm-catalog/surface.sh`, `bash tests/cf178-model-routes/surface.sh`, `bash tests/notes/radiance-roster.sh` (T1 named set + T2 Q9 pair table gain TWO rows; T5 TP1 tuple → four claimants, TP2 tuple → seven).
- **evidence fixtures (two, one per instance):** `charts/llama-swap/tests/evidence/radiance-swift-peers-expected.yaml` and `charts/llama-swap/tests/evidence/radiance-swift-tp2-peers-expected.yaml` (D13 single source each; the golden `gpu.config.yaml` carries BOTH new hops).
- quality gate: `npx aislop` on touched files (CI runs `aislop ci --changes`).

## The adopted artifact + lane shape (OWNER-RULED)

**PRIMARY pack — `djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R`** (owner ruling: built on radiance **2.9.0**, matches the fleet pin exactly — zero engine-version risk):
- file `swift-qwen4-iq4r-v4-bf16ple.rad`, **62,602,891,264 B (58.30 GiB)**, ungated
- sha256 (= `radianceFetch.lfsSha`, the LFS oid) `f72cfdae26f5f1dca2c2d664078aa88905a00681ed5e4f81d14fb542a94f2100` (confirmed by the repo's own `SHA256SUMS`; RESEARCH §Q2(B))
- url `https://huggingface.co/djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R/resolve/main/swift-qwen4-iq4r-v4-bf16ple.rad`
- marker `/models/radiance/.staged-$LFS_SHA`
- **head type:** native **MTP block (block 40)** drafter; **BF16 PLE n-gram table** (~38 GiB, the pack-author's "~40 GiB host RAM at serve time" expectation); trunk int8/5-bit trellis, routed experts 4-bit trellis + W4NL (IQ4R-V4 rung); built with `rad-convert` from radiance 2.9.0.
- **Pack-truth triple (D43):** `modelPath` = `RADIANCE_MODEL_PATH` = `/models/radiance/swift-qwen4-iq4r-v4-bf16ple.rad`; the fetch `url` + `lfsSha` + `marker` above. Both pair instances stage the SAME file — **shared marker, no double fetch** (the q435 pair precedent: the TP2 sibling's `radianceFetch` is byte-identical to the TP1's).

**FALLBACK pack (dated) — `dbstraffin/Swift-Qwen4-35B-A3B-Radiance` `iq4r-v4/swift-qwen4-iq4r-v4-df2.rad`** (42,312,105,984 B / 39.41 GiB, sha256 `c05ad18bdc5292d22d1799da635fbcd645562f36b6c9b834fe7090eaabe463f2`, DFlash2 drafter). Converted with radiance **2.6.0** → requires the **mandatory 2.9.0 load-verify boot gate** before adoption; kept documented as the dated fallback only. A swap to it is a one-edit pack-truth-triple move (owner/coord leg).

**Size consequence (recorded honestly, owner directive):** 58.30 GiB > the 48 GB W7900 VRAM. Radiance STREAMS — the BF16 PLE table is disk-placed and streams through the bounded O_DIRECT row cache (no host-RSS term, the q435 precedent); the GPU-resident weights (~21.5 GiB, IQ4R-V4 rung) fit the card. The **TP2 R9700 pair holds it comfortably**; **TP1 W7900 feasibility is boot-print-adjudicated by the owner at boot (a deferred leg)** — recorded as a dated risk rider in the lane-block prose, NOT a chunk AC.

**Deployment shape (owner, verbatim):** "We actually need 2 instances of the deployment tp2 for the R9700s and tp1 for the w7900" → TWO radiance releases cloning the `radiance-q435` / `radiance-q435-tp2` pair shapes:

| | TP1 | TP2 |
|---|---|---|
| roster key / lane | `radiance-swift` | `radiance-swift-tp2` |
| Application / Service | `gpu-radiance-swift` | `gpu-radiance-swift-tp2` |
| served id | `swift-qwen4-35b-radiance` | `swift-qwen4-35b-radiance-tp2` |
| pool / claim | `amd.com/gpu-w7900` 1/1 | `amd.com/gpu-r9700` 2/2 |
| ctx `RADIANCE_MAX_MODEL_LEN` | **1048576** (owner: 1M on both) | **1048576** (owner ruling — NOT the q435-tp2's 262144) |
| KV `RADIANCE_KV_CACHE_DTYPE` | i4r | i4r |
| seqs `RADIANCE_MAX_NUM_SEQS` | 12 (mirror q435 D54) | 16 (mirror q435-tp2 D55) |
| spec `RADIANCE_NUM_SPECULATIVE_TOKENS` | 0 (mirror q435 TP1) | 3 (mirror q435-tp2) |
| memory req/lim | 24Gi / 40Gi (mirror q435 D40-A) | 40Gi / 60Gi (mirror q435-tp2 D57) |
| TP_WIRE | absent (one card splits nothing) | `wht6` (pair precedent) |
| replicas | 0 (parked) | 0 (parked) |
| catalog trio | `{urgent 1, default 0, low 0}` | `{urgent 1, default 0, low 0}` (mirrors TP1 — shared rung) |

All sizing is **boot-print-adjudicated** (deferred legs); the plan proposes the q435-pair mirrors re-priced for the 58.30 GiB pack. **Host-pool re-pricing resolves to NOT AUTHORED** — the q435 family (same `qwen4_moe` arch, IQ4R-V4 rung) keeps the routed experts inside the resident weights; `RADIANCE_HOST_POOL_MIB` / `RADIANCE_PLACEMENT` are in the ABSENCES contract (the inert-lever class the suite refuses), and the BF16 PLE table is `ngram-placement: disk`, not a host-pool term. The pack author's own serve config uses `placement: expert_tiered` + `expert-pin-top: 0.2` + `kv-cache-dtype: i8` + `max-model-len: 393216` + `max-num-seqs: 4` + `num-speculative-tokens: 2` — the FLEET's q435 pair precedent + the owner's 1M/i4r rulings win; the divergence is a boot-print-adjudicated rider.

**Served ids (owner example, taken as ruled):** `swift-qwen4-35b-radiance` + `swift-qwen4-35b-radiance-tp2` — mirror the `qwen4-35b-radiance` / `-tp2` grammar. The one-hop-per-served-id law forces TWO ids, TWO peers hops, TWO litellm lane rows + aliases.

**Priority ladder (owner ruling):** trio `{urgent 1, default 0, low 0}` on BOTH ids — the FIFTH named no-cheap-queue lane, ruled as written. Arithmetic (recorded in DECISIONS.md): the urgent ladder reads 9/8/7/6/5/4/3/2 across the eight landed trios (q435 and q435-tp2 tie at 2 by the D55 mirror), so the strict next rung is 1; the Swift PAIR shares rung 1 by the mirror precedent (one model family, like q435/q435-tp2 sharing rung 2); default 0 == low 0 needs the dated NAMED no-cheap-queue amendment (it carries the Swift addition). Peers floors 0 on both hops (each lane's own default-class rung; D45/D-22 floor law).

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | The Swift PAIR — Radiance registration + gpu-ai catalog (TP1 + TP2) | L | 1 | [] | none — the pair is the root; the litellm chunk registers it |
| C02 | The Swift pair — LiteLLM reachability | M | 2 | [C01] | C02's two litellm rows register the lanes C01 creates; the census counts both |

**Why two chunks (the owner's structure):** the owner's batched round ruled "C01 grows
to the pair" and "catalog trios IN C01 for both ids (D18 parity row+hop together)". So
C01 is the PAIR — both lanes (`radiance-swift` TP1 + `radiance-swift-tp2` TP2), both
evidence fixtures, both golden hops, both catalog trios (each trio landing with its own
hop, the D18 parity) — and C02 is the LiteLLM surface (its own golden + suite). C01 is
large (the pair doubles the registration surfaces, ~12 files per lane); the chunk file
carries a SIZE NOTE + a sanctioned SPLIT FALLBACK (move the TP2 lane + trio to a C03,
waves renumbered) in case the pair proves too large for one dev session — the owner's
"split C03 if a chunk stops being one-session-sized — your call" discretion. Waves stay
valid: C01 → C02.

## Wave order

1. **C01** — the Swift PAIR (`radiance-swift` TP1 W7900 1/1 + `radiance-swift-tp2`
   TP2 R9700 2/2) + both catalog trios. Mergeable alone: both lanes are served +
   reachable via the llama-swap public chain; green on their own (parked).
2. **C02** — the LiteLLM reachability: TWO lane rows + TWO aliases + golden
   re-capture + census. Depends on C01 (the lanes must exist to be routed). Mergeable
   on top of C01.

The D18 parity (peers floor ↔ catalog trio ↔ lane prose) locks each trio into C01 with
its own hop (both trios land together, per the owner's "both ids' trios IN C01"). The
litellm-catalog parity arbiter (`tests/litellm-catalog/surface.sh` c1/c2) compares ONLY
`route:*` rows, so the trios and the litellm lane rows are independent surfaces and
split cleanly across the two chunks.

## Boot-receipt adjudication (DEFERRED owner leg — NOT a chunk AC)

A lane boot is cluster-side and is a **pure post-review OWNER leg** (owner ruling: disk deferred). ArgoCD applies the merged branch — **never `kubectl apply` from this repo**. Both lanes land at `replicas: 0`; their hops answer the loud 502 while they rest (the idle law — expected, never "fixed" by hiding the hop). When the owner later (a) resolves the disk face and (b) rules boot-now:

- **The receipt** is the engine startup print: composed-argv echo, the placement line naming the PLE table read from disk, the kv-tiers line (cached tokens at i4r, 1M window), the pool-backs line (M against bar), the load line (GiB held, seconds), the ready line. The **2.9.0 load-verify** is implicit — the djeddyau primary is 2.9.0-built, so the first print is a normal boot receipt (the dbstraffin fallback would carry the explicit load-verify gate).
- **Who verifies:** the owner at boot; the coord / `agent-dev-deploy-pr` (the deploy fixer, the launch surface for deploy-leg defects) reads the pod via the `readonly-gpu-kubernetes` MCP (`pods_list` + `pods_log`) — no kubectl writes; for a pod-deleted historical receipt, Loki via `readonly-global-grafana` (structured-metadata field-filter law: `pod="…"`, not the label selector). Deploy/CI reads ride the `-pr` lane (`readonly-forgejo`).
- **The gate bars:** each lane joins `receipt_gate.LANES`; the M bar resolves through each lane's authored `RADIANCE_MAX_NUM_SEQS` env (TP1 → 12, TP2 → 16; D-16 per-lane law). These are documented as owner follow-ups, not chunk ACs.

## Risks / assumptions (dated riders — boot-print-adjudicated)

- **TP1 W7900 feasibility (owner-deferred).** The 58.30 GiB pack exceeds the 48 GB W7900 VRAM; radiance streams the BF16 PLE table from disk and the ~21.5 GiB GPU-resident weights fit, but TP1 feasibility is boot-print-adjudicated by the owner at boot (deferred leg). Recorded as a dated risk rider in the TP1 lane-block prose.
- **TP2 R9700 at 1M is tight.** The owner ruled 1M on both; the q435-tp2 analysis prices native-1M at ~13.1 GiB KV/rank + ~10.5 GiB weights against 29.30 claimable on a 32 GiB card — declare-solvable but tight against the buffers (the q435-tp2 shipped 262144 for this reason). The Swift TP2 runs the full 1M per the owner ruling; the boot print adjudicates, and being terminal at 1M it takes NO `context_window_fallbacks` hop (unlike its 262144 q435-tp2 sibling).
- **Native-MTP drafter spec is unverified.** The primary pack's drafter is native MTP (block 40), NOT DFlash2 — the q435 pair's spec numbers (TP1 0 / TP2 3) were priced for a DFlash2 pack. The MTP head's depth-2 optimum (docs + the djeddyau serve config) and its libr3d/libr4d row availability are unverified in-repo; the plan mirrors q435 (0/3) as the starting shape and the boot print adjudicates (depth 0 is always safe — the drafter is never declared).
- **BF16-table host-RAM.** The pack author expects ~40 GiB host RAM for the table; the fleet's disk placement streams it through a bounded row cache (the q435 precedent keeps the e4m3 table out of RSS), but the wider BF16 row cache + I/O buffers may need a band raise — boot-print-adjudicated (the q435-tp2 D57 precedent: a boot exceeded its ceiling and was raised).
- **Community-repo trust.** djeddyau is a fresh 2026-12-12 repo; same trust model as the fleet's existing packs (sha256 gate + boot smoke), owner vets before production traffic. The sha256 is confirmed by the repo's own SHA256SUMS.
- **Disk face binds the boot, not the registration.** Both lanes land parked; the pack fetches at boot on the cluster PVC. The owner's disk answer (expansion or U-3 delete) gates the Deployment-stage boot only.

## Open questions

**The first draft's 7 questions are CLOSED by the owner's batched-round answers** (lane shape = pair; disk deferred; djeddyau primary; two served ids / two hops / two litellm rows; ctx 1M both; trio `{urgent 1, default 0, low 0}` on both; catalog trios in C01, the pair chunk).

**No genuine NEW blocking questions.** The owner's answers opened only boot-print-adjudicated DEFERRED legs (TP1 W7900 feasibility, native-MTP spec depth, seqs/memory re-pricing, the disk answer) — these are owner follow-ups recorded as dated risk riders above, NOT plan-blocking questions. The djeddyau pack facts (filename, ungated URL, sha256, size, head type) are all published in RESEARCH.md §Q2(B), so no VERIFY-BEFORE-DEV placeholder is needed.

RESULT
status: DONE
chunk: plan
files_changed: [plan of record + chunks/C01.md + chunks/C02.md + DECISIONS.md + STATE.json (this folder)]
commands_run: [re-read RESEARCH.md djeddyau pack facts => pass (all published, no VERIFY-BEFORE-DEV needed), re-read owner batched-round answers => pass]
deviations: none — reworked to the owner's answers; the first draft's best guesses (dbstraffin primary, 262144 ctx, single lane) are superseded by the owner rulings and recorded as such in DECISIONS.md
friction: none
open_questions: none blocking — the 7 first-draft questions are closed; the answers opened only boot-print-adjudicated deferred legs (TP1 W7900 feasibility, native-MTP spec, seqs/memory re-price, disk answer), recorded as dated risk riders, not questions
next_suggested: coord runs plan approval (set plan_status approved), then agent-test writes every chunk's test files (two evidence fixtures, testlib/receipt_gate constants for both lanes, the suite re-pins, the litellm golden CAPTURE) before any dev
