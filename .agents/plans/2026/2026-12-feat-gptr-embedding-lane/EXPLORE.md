# EXPLORE.md — AD-401 gptr-mcp embedding lane

Scout: `agent-explore` (read-only). Branch: `ad-401-feat-gptr-embedding-lane` (linked worktree, not main — verified `git branch --show-current`). Ask: ground the implementation surfaces of card AD-401 (LiteLLM embedding row + gptr-mcp EMBEDDING + R3 CPU-seat delta + R1/R2/R4 model breakouts). Hard constraint honored: no `dev-gptr-mcp` tool was called. Multi-scout shape per `pipeline-conventions` EXPLORE.md contract (cited, never restated): one section per scout; this is the single scout of this run, one section per numbered ask item.

## 1. charts/litellm — model_list shape, served-id vs route rows, the AD-388 C04 embedding row

File: `charts/litellm/values.yaml` (1478 lines). `model_list:` starts at **L446**. Row grammar in force:

- **Lane rows** — `model_name: lane:<model>-<tp>-<window>` (L473–645), each with `litellm_params.model: hosted_vllm/<served-id>`, `api_base: http://gpu-radiance*.default.svc.cluster.local:8000/v1`, `api_key: none`, `timeout/stream_timeout: 7200`, plus `model_info.max_input_tokens` / `supports_reasoning`. Two definition-site anchors exist: `&leg-flash-tp1` + `&mi-flash-524k` (L501, L507) and the swift-tp2 pair (used by `<<:` merges at L1190–1214).
- **Route rows** — `model_name: route:<role>-<variant>` (L647–1214); each `<<:`-merges a leg anchor and may add `reasoning_effort` / `extra_body.priority`; aliases via `model_group_alias` (raw served id → lane name, L257–445; the Swift pair at L444–445).
- **Backend posture** (L460–472, owner rulings D-P40/D-P42): after the cf-205 C13 retargets EVERY grammar route row rides a PARKED leg — 502/429-class until the owner boots them. Relevant to any consumer-side testing of new rows.

**The AD-388 C04 embedding row ALREADY EXISTS** (L1215–1229) — this is the precedent AND the current state:

```yaml
- model_name: qwen3-embedding-0.6b        # BARE served id (no lane:/emb: qualifier)
  litellm_params:
    model: openai/qwen3-embedding-0.6b    # OpenAI-Compatible-Embeddings shape
    api_base: http://gpu-llama-swap.default.svc.cluster.local:8080/v1
    api_key: none
```

No `model_info`, no `model_group_alias` entry, no fallback-chain membership (comment block L1215–1224 records why: bare id keeps gpt-researcher's `provider:model` colon-split clean; a self-alias would shadow the group). The "wire a LiteLLM embedding row" leg is LANDED chart-side; AD-401's remaining legs are the llama-swap side + consumer verification, unless the seat move (item 7) forces an `api_base` revisit.

**AD-388 C04 row-shape precedent artifacts:**
- `.agents/plans/2026/2026-12-ad-388-feat-gpt-researcher-landing/DECISIONS.md` L28–29 — owner rulings: bake DROPPED ("drop the bake, explore running embedding through litellm with llama-swap on gpu"), seat ruled = enable the rung on the gpu box, **gptr-mcp only** (backend repin declined), follow-up card WITHDRAWN (do the work in-ticket).
- Same folder `chunks/C04.md` — the route work record: family flip + matrix set + frozen enablement table + golden on the gpu box; ONE litellm `model_list` row; repin `EMBEDDING` at `openai:<litellm-model-name>`.
- `charts/litellm/tests/test_ad388_embedding_row.py` — shape-based contract test (`EMBED_ID = "qwen3-embedding-0.6b"`, api_base at the gpu llama-swap front, chat surface preserved vs the C02 golden). New embedding-row work must keep this green or amend it deliberately.

## 2. charts/llama-swap — the Qwen3-Embedding row, catalog/matrix patterns, homecpu lane

File: `charts/llama-swap/values.yaml` (2557 lines).

**The qwen3-embedding row today** (family block L673–695):

```yaml
qwen3-embedding:
  enabled: false                 # chart default; boxes flip per enablement table
  hfRepo: Qwen/Qwen3-Embedding-0.6B-GGUF
  quants:
    0.6b:
      tag: Q8_0
      use: [threads]             # macro = `-t 10` (L60-61)
      flags: |
        --embeddings
        -c 8192
        -np 2
        --cache-ram 0
        -ngl 99                  # <-- R3 delta: -> -ngl 0
      ttl: 0                     # always-ready sidecar
```

**R3 delta surface (4 flags)** — from `/tmp/opencode/gptr-model-breakouts/RESEARCH-r3-apu-sidecar.md` §Verdict/Config-deltas: `-ngl 99` → `-ngl 0`; add explicit thread count matching the pod's cgroup allowance (the `[S2]` k8s trap: unset batch-path threads in a cgroup-limited pod = 7000× latency blowup); keep `--embeddings -c 8192 -np 2 --cache-ram 0 ttl 0`; drop the matrix-main conjunct (homecpu-style co-residency, no GPU-set membership needed).
- Thread-pin facts: the `use: [threads]` macro is `-t 10` (L60–61); the chart-default pod asks `requests.cpu: 8` / `memory: 64Gi` (L1291–1293), and the gpu-ai note confirms "requests.cpu 8 ride along untouched" (services/gpu-ai/prod/values.yaml L333). So "cgroup allowance" = 8 cores today; `-t 10` exceeds it. The R3 report also names the batch-path equivalent (`n_threads_batch`) as the [S2]-class fix surface.
- Matrix conjuncts to drop: chart-default `main` set carries `& emb06 & homecpu` (L965); gpu-ai override `main` carries `& emb06 &` too (services/gpu-ai/prod/values.yaml L757). Matrix var `emb06: qwen3-embedding-0.6b` (L923). Matrix law (L872–873): "One GPU model at a time; homecpu (CPU) may run alongside any GPU model." `solo` set (L771, gpu-ai) carries `& homecpu` only.

**Enablement today (two boxes):**
- gpu box (8 GiB Radeon 780M): `services/gpu/prod/values.yaml` L1448–1452 — `qwen3-embedding: {enabled: true}` per AD-388 C04 (accepted ~0.8 GiB co-residency policy change); service `gpu-llama-swap` is what the LiteLLM row's api_base targets.
- gpu-ai box (Strix APU): `services/gpu-ai/prod/values.yaml` L437–438 — enabled inside the frozen 60-rung enablement table (L425–468); per-ID override/escape-hatch `models:` map starts L470.

**Catalog family + matrix pattern the breakouts copy:** `qwen3.8-flash-next:` family at L757ff (R1 cites L757–869): family key + `enabled` + `hfRepo` + `tagCulture` + `use:` macros + `spec: {type: draft-mtp, draft_n_max: 2}` + `flags` + `capabilities` + `ttl` + `quants:` ladder with per-rung `size`/`descTail`. Over-budget rungs get NO matrix var (run-alone; L919–922 note). Test surface a new rung touches together: `charts/llama-swap/tests/llama_swap_testlib.py` id tables, `test_catalog_contract.py`, goldens `tests/golden/gpu-ai.config.yaml` + `tests/gpu.config.yaml` (both carry `& emb06 & homecpu`), `test_ad388_embedding_enablement.py`, `test_flashnext_blast_radius.py` (cf-86 law L199–204: new rung = matrix letter + peers route, or solo run-alone; L403–412 embeds the pre-C04 main expression minus `" & emb06"`).

**homecpu-style lane referent:** `homecpu: home-3b-v3` (L887); family `home-3b-v3` L382–404 — `cpu` quant with `-ngl 0 -c 8192`, `use: [threads]`, `ttl: 0`, `id: home-3b-v3` (consumer-pinned). **This is the ONLY existing `-ngl 0` row in the repo** (verified grep across charts/llama-swap/values.yaml, services/gpu-ai, services/gpu).

## 3. services/gpu-ai + Radiance lane releases — cf-255 C01 template, radiance pin

**Where the lane releases live:** the Radiance lanes relocated to the **gpu** cluster (cf-160 C02) — lane roster keys + lane subtrees are in `services/gpu/prod/values.yaml`; the gpu-ai side keeps only the router peers-hop law and the roster note `.agents/notes/radiance-multi-instance-roster.md` (cross-cited from services/gpu-ai L255).

**cf-255 C01 template (the lane-block shape R4 copies), all in services/gpu/prod/values.yaml:**
- Roster/chart key (L318–337): `radiance-swift:` / `radiance-swift-tp2:` with `namespace: default`, `ServerSideApply: "false"`, `chart: radiance` — the roster `chart:` override is what lets one chart dir render N releases; key = appName half, concatenated with serviceName into `gpu-radiance-swift{,-tp2}` = the host the peers hop routes to (drift law stated in the comment).
- Lane subtree (L6626ff): `modelPath:` (D43 served-path law — modelPath / env / rendered config move together), `radianceFetch:` four scalars (`lfsSha`, `url`, `marker: /models/radiance/.staged-$LFS_SHA`), `controllers.radiance.containers.radiance.replicas: 0` (parked-lane law — boot is an owner leg), then the serving env block (FOURTEEN env entries: five required + nine lane-authored).
- Peers hops: L1978–1992 (`radiance-swift`) and L2026–2029 (`radiance-swift-tp2`) — `proxy: http://gpu-radiance-*.default.svc.cluster.local:8000` + served-id list + `filters.setParams "priority?": 0` floor.
- Catalog trios (default/urgent/low rows): `.opencode/opencode.jsonc` L1597–1640 (swift pair); rung arithmetic + tie law recorded in the cf-255 folder DECISIONS.md L38/L47.
- cf-255 run artifacts to cite: `.agents/plans/2026/2026-12-cf-255-feat-swift-qwen4-35b-in-radiance/` (plan file L90–124 chunk shape, DECISIONS.md, RESEARCH.md, PR-body.json).

**Radiance chart version pin:** `charts/radiance/values.yaml` **L499–500** — `# renovate: datasource=docker depName=docker.io/stilldeadcode/radiance` + `tag: "2.10.1"`. R1's hard precondition is radiance **>= 2.11.0** (`mistrallarge5` arch, PR #1394 merged, shipped 2.11.0 2026-12-19). Bump mechanics: renovate annotation is present, but repo hard rule = never hand-bump image tags; the bump question (renovate PR vs owner) is a plan/owner decision — R1 calls it a blocking dependency, not a rider.

**Base appset shape:** `services/gpu-ai/prod/templates/appset.yaml` — generic base-chart ApplicationSet, `baseChartVersion: 1.0.198` (L31, renovate-picked); service values merge via the `charts:` table at the top of each values.yaml.

## 4. containers/gptr-mcp + hivetools mcp.gptr-mcp entry

**Dockerfile** (`containers/gptr-mcp/Dockerfile`):
- The sentence-transformers/torch bake was **DROPPED 2026-12-19 by owner ruling** (header comment L11–15): "embeddings ride a LiteLLM llama-swap route on gpu later (AD-388 C04). Until that route lands the library falls back to OpenAI embeddings against ai-router, which serves none — degraded research runs, owner-accepted." That fallback sentence is the bug AD-401 fixes.
- Pins: gptr-mcp git ref `63884773685b1f12c7f0d9e283b3d71a5b9b5fda` (renovate git-refs); `gpt-researcher==0.17.0` (pinned 2026-12-20 after the 0.16.0 NameError crash-loop; PyPI-latest drift lane owner-accepted, AD-388 Q3). `fastmcp>=2.8.0`. Non-root uid 65532, `MCP_TRANSPORT=streamable-http`, EXPOSE 8000.

**hivetools entry** — `services/dev/prod/values.yaml` L656–729 (key `gptr-mcp:` at L665):
- `image: git.spencerslab.com/curatedforest/gptr-mcp:main`, `transport: streamable-http`, `mcpPort: 8000`, `imagePullPolicy: Always` (rolling tag until the first calendar build lands).
- Env keys today: `MCP_TRANSPORT`, `OPENAI_BASE_URL=https://ai-router.spencerslab.com/v1` (public ai-router literal, compose-from-domain law scopes to charts/gpt-researcher — AD-388 Q6), `FAST_LLM=openai:qwen3.8-flash-next-radiance-tp1`, `SMART_LLM=STRATEGIC_LLM=openai:swift-qwen4-35b-radiance-tp2` (AD-382 tier anchors; PARKED-lane caveat), **`EMBEDDING=openai:qwen3-embedding-0.6b` (L704–705 — already repinned per AD-388 C04)**, `RETRIEVER=searx`, `SEARX_URL=http://dev-searxng.default.svc.cluster.local:8080`.
- Secrets: `gpt-researcher-llm-key` → `OPENAI_API_KEY` (charts/gpt-researcher ExternalSecret target).
- Consequence for AD-401: the EMBEDDING env is wired to the bare served id; an "update" leg is a no-op UNLESS the served id or the seat moves (item 7 tension) — ground, don't assume.

## 5. Prior-art plan folders (cite, don't rediscover)

- **`.agents/plans/2026/2026-12-ad-388-feat-gpt-researcher-landing/`** — the gptr-mcp landing ticket. DECISIONS.md L28–29 (C04 owner rulings), chunks/C01–C04.md (C04 = the embedding route), RESEARCH.md, EXPLORE.md, QUESTIONS.md, FRICTION.md, PR-body.json, test_results.json. The AD-388 C04 row shape + enablement grammar live here.
- **`.agents/plans/2026/2026-12-cf-179-feat-implement-litellm/`** — the LiteLLM implementation ticket: EXPLORE.md, EXPLORE-POSTGRES.md, EXPLORE-SSO.md, RESEARCH.md, RESEARCH-POOLING.md, RESEARCH-SSO.md, chunks/. Source of the litellm grammar (lane/route rows, alias table, golden parity). Cite for any litellm-side shape question.
- **`.agents/plans/2026/2026-12-cf-255-feat-swift-qwen4-35b-in-radiance/`** — the cf-255 C01 lane-block template ticket (see item 3); its DECISIONS.md carries the rung arithmetic, tie law and parked-lane law a new lane inherits.
- **`.agents/plans/2026/2026-12-cf-207-dep-llama-swap-v281-research/`** — llama-swap engine-version research; relevant to the R1 open question whether the pinned engine carries llama.cpp PR #35025 (`mistrallarge5`) and the R2 qwen4exp-support validation leg.

## 6. Research reports — existence, readability, concrete deltas

All seven files exist and are readable (verified). OUTSIDE the repo — absolute paths:

- **`/tmp/opencode/gptr-model-breakouts/RESEARCH-r1-nemochunk.md`** — NemoChunk = **mistralai/NemoChonk-Nano-95B-A7B-Preview** (95.2B/6.7B-active MoE, MXFP4 experts, MTP head, vision, 1M trained ctx, Mistral-5 modified-MIT). Radiance track: `1337Hero/nemochonk-nano-native-radiance` `.rad` containers — `nemochonk-nano-iq8r.rad` 55.15 GiB (sha256 `d56c59db…61c4da29`, 2026-12-20 rebuild) / `nemochonk-nano-native.rad` 58.79 GiB (`c2d70795…7934e4`); **TP2-only** (TP1 arithmetic-unsupported); benchmarked 2×R9700, load-bearing `vision-tower-placement: ram` + `host-pool-mib: 40960`; container config `max-model-len: 262144`, KV dtype bf16. **Hard precondition: radiance >= 2.11.0** (pin today 2.10.1). GGUF secondary track: `mrfakename/NemoChonk-Nano-95B-A7B-Preview-GGUF` (MXFP4_MOE 53.41 GiB recommended; Q8_0 101.32 GiB); engine support = llama.cpp PR #35025, unverified in the pinned image. Breakout templates: `qwen3.8-flash-next` family (charts/llama-swap L757–869) + radiance lane block (services/gpu). Open: HF **LFS** sha256 (not file sha), `RADIANCE_TP_WIRE: wht6` applicability, native-vs-IQ8R choice, vision scope.
- **`/tmp/opencode/gptr-model-breakouts/RESEARCH-r2-swift-spellbreaker.md`** — swift = ukisai/Swift-Qwen4-35B-A3B (rev `b4be5d49`), spellbreaker = benthecarman attention-only edit (100 tensors). Combined overlay `swiftsb-attn.safetensors` (2,558,543,168 B, 130 BF16 tensors) — **no combined GGUF/.rad exists anywhere**. Q6_K-class Swift ≈ **26.8 GiB GPU-resident** (n-gram table disk-streamed); llama-swap GGUF lane is the natural home; Radiance leg BLOCKED pending a pack. Owner picked **ROUTE 1 requantize** (launch brief; R5 grounds the recipe).
- **`/tmp/opencode/gptr-model-breakouts/RESEARCH-r3-apu-sidecar.md`** — verdict: move emb06 to the **CPU seat on the Strix APU**, always-ready (ttl 0), thread-pinned to the pod allowance; rank CPU ≫ 8060S iGPU > R9700 co-residency. Config deltas (quoted in item 2). Planning figure ~1,000–3,000 t/s pp; 512-token chunk 0.17–0.5 s. Escape hatches recorded (volume growth → iGPU seat; thread contention → raise allowance; slow model → llama-bench re-check).
- **`/tmp/opencode/gptr-model-breakouts/RESEARCH-r4-flash-swift.md`** — "qwen3.8 flash-swift" = **ukisai/Swift1.5-Qwen3.8-Flash-Next** (same qwen4exp 180B-class arch as fn; 262,144 native ctx, YaRN→1M; per-request reasoning_effort). No quant fits full-VRAM (smallest tier Q2_0 = 66.55 GB > 64 GB TP2); GSQ-RCO **IQ3_S 83.74 GB ≈ 78 GiB** fits the 120Gi band (IQ3_XXS 70.7 GiB safer); standard Q4_K_S 113.1 GB ≈ 105.3 GiB at the fn lane's edge. **No public .rad pack exists** — GGUF-direct is the zero-build fallback; `.rad` build = owner/pack-builder leg (djeddyau shape). **Disk precondition: 290.91/300 GiB claim (q435 D55 record) — any .rad leg needs the disk-face arithmetic redone; disk ruling owner-pending.** Breakout = served id beside `qwen3.8-flash-next` + litellm lane rows (one per rung; cf-255 C02 terminal law) + Radiance lane block (cf-255 C01 template) + fresh urgent rung / no-cheap-queue naming (owner levers).
- **`/tmp/opencode/gptr-model-breakouts/RESEARCH-r5-swift-spellbreaker-deep.md`** — grounds the ROUTE 1 requantize recipe: **Stage A** = substitute the 130 overlay tensors by name into ukisai Swift BF16 @ `b4be5d49` (overlay values already final — fp32 add done upstream; `swiftsb_extract.py` is a diff extractor, NOT a merger — R2 correction); overlay variants Swift-Getaway `ed1c8d57…fecd7` / Optimus-Crime `0814ceae…545fd`. **Stage B** = convert with llama.cpp qwen4exp support (b12986+) + `llama-quantize` Q6_K with the **published imatrix** `Qwen4-35B-A3B-uncensored-imatrix.gguf` (371 MiB, eaddario/imatrix-calibration, PPL 14.77); keep the 100 edited tensors + shared experts + embeddings Q8_0 (benthecarman convention). Fallbacks: base+LoRA artifact `Qwen4-35B-A3B-uncensored-lora-F16.gguf` (51 MiB; Swift-base fidelity unmeasured); lab precedent row = commented `qwen38-cyber` (services/gpu-ai L617–634) + `llama_tools.py convert-cyber`. `.rad` rebuild tool-supported (rad-convert) but disk-blocked (285.90/300 GiB face).
- **`/tmp/opencode/gptr-embedding-research/RESEARCH.md`** — Qwen3-Embedding-0.6B validated as the pick (Apache 2.0, 639 MB Q8_0, 1024-dim MRL, 32K ctx); **vector DB NOT needed** (gpt-researcher 0.17.0 has no VECTOR_STORE config — owner's Qdrant-contingent premise void); 32K-context embedding balloons compute buffers (~17–50 GiB scratch) — keep `-c 8192`.
- **`/tmp/opencode/gptr-embedding-research/RESEARCH-alternatives.md`** — verdict **DON'T SWITCH**: keep the pinned Qwen3-Embedding-0.6B-GGUF:Q8_0 row; the leaderboard-beating harrier-oss-v1-0.6b loses on the English-v2 retrieval column + has an open llama.cpp eval bug.

## 7. Strix APU / CPU seat — which instance serves the CPU lane

- **Strix APU = the gpu-ai cluster node.** The gpu-ai llama-swap pod (release key `llama-swap:` at services/gpu-ai/prod/values.yaml L158; main container claims `amd.com/gpu-8060s: 1` at L188–192 — the Strix Halo iGPU partition) is the Strix APU machine: chart-default pod resources `requests.cpu: 8` / `memory: 64Gi` (charts/llama-swap/values.yaml L1291–1293), node RAM 125 GiB (L1296 comment), public host retired cf-160 C03 (cluster hop `llama.gpu-ai.<domain>` only, services/gpu-ai L110–136; service `gpu-ai-llama-swap`).
- **homecpu-style lane referent:** `home-3b-v3` cpu quant (`-ngl 0 -c 8192`, charts/llama-swap/values.yaml L396–404) — the only existing `-ngl 0` row, matrix var `homecpu:887`, co-residency law L873. R3's CPU seat means the embedding rung joins that class inside the gpu-ai instance.
- **The tension to flag (fact, not proposal):** the LiteLLM embedding row's `api_base` today points at **gpu-llama-swap** (the gpu box, 8 GiB 780M, where AD-388 C04 enabled the rung), while R3's CPU seat lives on the **gpu-ai** instance (`gpu-ai-llama-swap`). If the rung's seat moves to the Strix APU CPU lane, the LiteLLM row's api_base (and/or the enablement flip's box) is part of the same decision — the planner must resolve which instance serves the embedder before authoring the row delta. Both instances currently have the family enabled (gpu: services/gpu L1452; gpu-ai: services/gpu-ai L437–438), so a served-id collision question also needs an answer (two llama-swap instances serving the same id behind one LiteLLM row).

## Gotchas / caveats for the planner

- **Never hand-bump** the radiance image tag or chart versions (repo hard rule); the 2.10.1 → >=2.11.0 bump rides renovate or an owner leg.
- Parked-lane law: new Radiance lanes land `replicas: 0`; boot + disk are owner legs (cf-255 precedent).
- `agent-test`/golden surfaces move with any matrix/enablement change: `charts/llama-swap/tests/golden/*.yaml`, `charts/litellm/tests/golden/`, `test_ad388_embedding_row.py`, `test_ad388_embedding_enablement.py`, `test_flashnext_blast_radius.py`, `test_fallback_chain.py`, `test_alias_surface.py`, `test_uniqueness.py`.
- The R1/R2/R4 breakouts are RESEARCH-stage outputs with owner-pending levers (identity confirmation, rung/tier choice, disk ruling, TP shape) — none is a landed decision; the plan presents them, it does not pick (R4 §Implications says so explicitly).
- `dev-gptr-mcp` hard constraint: honored — zero calls this run.