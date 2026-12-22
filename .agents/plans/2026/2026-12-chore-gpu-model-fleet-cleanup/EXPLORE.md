# EXPLORE.md — AD-437 gpu-model-fleet-cleanup

Scout: agent-explore, branch `ad-437-chore-gpu-model-fleet-cleanup` (verified via `git branch --show-current`, NOT main). All line numbers are against the worktree HEAD as read 2026-12-21; the gpu values file is 7494 lines and its comments are load-bearing — cite by content, not line, when editing.

## Section: AD-437 full-card grounding (radiance fleet / glimmer / vllm / llama-swap / litellm / consumers)

### 0. File-structure map — `services/gpu/prod/values.yaml` (7494 lines)

Top-level keys (column 0), in order:

| key | lines | what |
|---|---|---|
| `bitwardenIds:` | 11 | cluster-annotation + custom-values UUIDs (untouched by this card) |
| `charts:` | 63 | the roster; radiance entries 184–378 |
| `ingress:` | 531 | `llama:` 553–558 (service gpu-llama-swap:8080), `ai-router:` 569–574 (service gpu-litellm), `litellm:` 588–589 (equal alias) |
| `litellm:` | 1401–1417 | database.enabled true + 4 bitwardenIds (litellm, litellm_salt_key, litellm_pg, litellm_sso) |
| `llama-swap:` | 1436–2132 | `config:` 1451; families enablement 1452–1495; per-ID `models:` override 1496–1608; `peers:` 1622–2131 |
| `open-webui:` | 2133–2186 | consumer leg (see §6) |
| lane subtrees (top-level keys) | | `radiance:` 3170, `radiance-q27:` 3730, `radiance-flash-tp1:` 4153, `radiance-q27-tp2:` 4406, `radiance-q27-i4r:` 4605, `radiance-i4r:` 4818, `radiance-long-context:` 5323, `radiance-q435:` 5751, `radiance-q435-tp2:` 6296, `radiance-swift:` 6708, `radiance-swift-tp2:` 6916, `radiance-nemochonk-tp2:` 7160, `radiance-swift-flash-tp2:` 7311 |
| `k8s-monitoring:` | 7437 | file tail |

Each lane subtree shape: `app-template:` → `modelPath` + `radianceFetch:` (lfsSha/url/marker) + `controllers.radiance:` → `replicas:` + `containers.radiance.env:` (RADIANCE_* entries) + `resources:` (memory pair + GPU claim). The Application/Service name derives `serviceName+appName` = `gpu-<roster key>` (charts/base/templates/appset-charts.yaml hasKey-"chart" path for the `chart: radiance` overrides; the base `radiance:` entry is keyless-internal).

### 1. Radiance fleet — per-release anchors

Roster entries all carry `namespace: default`, `ServerSideApply: "false"`; all but `radiance:` carry `chart: radiance`.

**DROP 8** — roster / subtree / replicas / peers hop / litellm row / opencode trio:

| release | roster | subtree | replicas | peers hop (line, served id) | litellm lane row | alias (model_group_alias) | chain entries | opencode trio rows |
|---|---|---|---|---|---|---|---|---|
| `radiance` (fn base) | 184–186 | 3170–3729 | 0 @3340 | NONE — `peers.radiance` RETIRED cf-178 D35 (noted 176–179 and in the long-context hop's comment ~1852–1873) | `lane:flash-tp2-262k` 486–495 (`hosted_vllm/qwen3.8-flash-next-radiance` @ gpu-radiance) | 437 | 294–295 → lane:flash-tp2-524k | 1162–1176 (`qwen3.8-flash-next-radiance`) |
| `radiance-q27` | 207–210 | 3730–4152 | 0 @3848 | 1677–1687 (`qwen3.8-27b-radiance`) | `lane:27b-tp1-262k` 533–542 | 440 | 302–303 → lane:flash-tp2-524k | 1218–1232 |
| `radiance-q27-tp2` | 225–228 | 4406–4604 | 0 @4459 | 1726–1736 (`qwen3.8-27b-radiance-tp2`) | `lane:27b-tp2-262k` 543–552 | 441 | 304–305 | 1309–1323 |
| `radiance-q27-i4r` | 238–241 | 4605–4817 | 0 @4656 | 1764–1774 (`qwen3.8-27b-radiance-i4r`) | `lane:27b-i4r-tp2-262k` 553–562 | 442 | 306–307 | 1356–1370 |
| `radiance-i4r` | 253–256 | 4818–5322 | 0 @4915 | 1804–1814 (`qwen3.8-flash-next-radiance-i4r`) | `lane:flash-i4r-tp2-262k` 523–532 | 439 | 300–301 | 1416–1430 |
| `radiance-q435` | 285–288 | 5751–6295 | 0 @5852 | 1921–1931 (`qwen4-35b-radiance`) | `lane:35b-tp1-1m` 573–582 — **the chain TERMINAL** | 443 | chain TARGET of 297, 299, 309, 311 and ~50 `route:*` entries 312–422 | 1495–1509 |
| `radiance-q435-tp2` | 301–304 | 6296–6707 | 0 @6413 | 1976–1986 (`qwen4-35b-radiance-tp2`) | `lane:35b-tp2-1m` 598–607 | 444 | (terminal rung — no source entry) | 1541–1555 |
| `radiance-nemochonk-tp2` | 352–355 | 7160–7310 | 0 @7190 | 2089–2099 (`nemochonk-nano-radiance-tp2`) — **LIVE-authored hop** (AD-401 C05 owner choice; sibling swift-flash hop stays commented) | `lane:nemo-tp2-524k` 654–663 | none (parked, no alias key) | 296–297 → lane:35b-tp1-1m | NONE (no trio rows) |

**RENAME 2** (release-key rename moves the Service host `gpu-radiance-<old>` → `gpu-radiance-<new>`; the SERVED id lives in the lane's `RADIANCE_SERVED_ID` env and can stay — the card does not say either way, see open_questions):

| old → new | roster | subtree | replicas now | peers hop | litellm | opencode trio |
|---|---|---|---|---|---|---|
| `radiance-swift` → `radiance-swift-tp1` | 318–321 | 6708–6915 | 0 @6753 → **RESCALE 1** | 2019–2029 (`swift-qwen4-35b-radiance`; proxy host must follow the rename) | `lane:swift-tp1-1m` 620–629 (api_base retarget); alias 457 | 1597–1612 |
| `radiance-long-context` → `radiance-flash-tp2` | 269–272 | 5323–5750 | 0 @5425 (card names no rescale) | 1874–1884 (`qwen3.8-flash-next-radiance-long-context`) | `lane:flash-tp2-524k` 563–572 (api_base retarget); alias 445; chain target of 294–295 | 1437–1451 |

**RESCALE survivors**: `radiance-flash-tp1` replicas 1 @4219 → 0; `radiance-swift-tp2` replicas 1 @6962 → 0; `radiance-swift-flash-tp2` replicas 0 @7333 stays (pack facts PLACEHOLDER, hop commented 2108–2111). Currently-UP lanes are exactly flash-tp1 and swift-tp2; post-card the single UP lane is swift-tp1.

**MTP on swift-tp1 + KV/window law** — env anchors in the `radiance-swift:` subtree (6783–6862): `RADIANCE_KV_CACHE_DTYPE "i4r"` @6796, `RADIANCE_SERVED_ID swift-qwen4-35b-radiance` @6803, `RADIANCE_TP "1"` @6808, `RADIANCE_MAX_MODEL_LEN "1048576"` @6815 (native 1M, NO `RADIANCE_ROPE_SCALING` — absence is contract, 6767–6769), `RADIANCE_MAX_NUM_SEQS "12"` @6824, `RADIANCE_NGRAM_PLACEMENT disk` @6833, `RADIANCE_PREFIX_CACHE_MIB "16384"` @6837, `RADIANCE_NUM_SPECULATIVE_TOKENS "0"` @6849 — drafting currently OFF; the pack carries a native MTP block-40 drafter (6720, 6843–6848), and the swift-TP2 sibling authors depth 3 (6912–6913). "MTP on swift-tp1" = authoring a nonzero depth here (boot-print-adjudicated). The renamed `radiance-long-context` lane is the 524288 side of the law: `RADIANCE_MAX_MODEL_LEN` @5505 (524288) + `RADIANCE_ROPE_SCALING` yarn:2 @5516 (YaRN x2 over the 262144 trained ceiling). The litellm-side expression of the same law: rung values 262144 → 524288 hop → 1048576 terminal (charts/litellm/values.yaml 246–261, D15 chain-budget law).

### 2. Glimmer lanes

`grep -rn "glimmer"` (whole repo): ZERO release/lane/model hits. The only matches are vendored conversion tooling: `charts/llama-swap/scripts/gguf-py/gguf/tensor_mapping.py` (12 `muse-glimmer` arch comments), `charts/llama-swap/scripts/gguf-py/gguf/constants.py` (1367, 6140 — `MUSE_GLIMMER = "muse-glimmer"` arch enum), `charts/llama-swap/scripts/conversion/__init__.py` (218–219, 351 — `MuseGlimmer*` class mappings). So the two new releases are net-new surfaces. Slot pattern (each an existing anchor to append beside):

1. roster entry — `charts:` block, after `radiance-swift-flash-tp2:` (375–378), same 3-field shape + `chart: radiance`.
2. lane subtree — top-level keys after `radiance-swift-flash-tp2:` subtree (ends ~7436), before `k8s-monitoring:` (7437).
3. peers hop — `llama-swap.config.peers` after the nemochonk hop (2089–2099) / commented swift-flash block (2108–2111); live-vs-commented is an owner-choice precedent pair (nemochonk LIVE at replicas 0, swift-flash commented).
4. litellm lane row — `model_list` after `lane:swift-flash-tp2-524k` (680–689); D-P38 grammar `lane:<model>-<tp>-<window>`; served ids / windows NOT specified by the card (open question).
5. test evidence — `charts/llama-swap/tests/evidence/<lane>-peers-expected.yaml` per live hop (D13 single-source law); `charts/radiance/tests/` lane constants.

Both replicas 0 per the card. The TP2 suffix + names suggest R9700 2/2 claimants (claim-EXCLUSIVE class) — the claim table's single authority is `.agents/notes/radiance-multi-instance-roster.md` (exists; also `radiance-host-tuning.md`, `radiance-on-target-acceptance.md`, `radiance-q27-boot.md`, `radiance-second-gpu-tp2.md` in `.agents/notes/`).

**Identity is RESOLVED upstream** — the parallel research round's `RESEARCH.md` (same folder, "glimmer identity + radiance .rad pack" section) grounds it: glimmer = **Muse Glimmer** (Meta's 30B dense agentic model; the vendored `muse-glimmer` arch strings above are that model's llama.cpp support); q4/q8 in the release names = **KV-cache dtype** (i4r vs i8), NOT weight quant — one pack, two lane entries; pack candidates priced (official v1 `StillDeadcode/muse-glimmer-30b-iq8r-dflash` 35.66 GiB; community 1.5 IQ8R 34.04 GiB / IQ4R 22.44 GiB); the v1-vs-1.5 window fork (131072-trained vs 1048576-native) is an owner decision; owner-leg gotchas: the 300Gi pack PVC is ~291 GiB full (disk ruling owed) and W7900/RDNA3 cannot serve glimmer 1.5 on Radiance ≤ 2.11.0 (R9700-only claim until PRs #1442/#1443 merge). Read that section before chunking the glimmer legs.

### 3. vllm

- Chart dir: `charts/vllm/` — Chart.yaml v2026.12.2, appVersion 0.30.0, dep app-template 5.0.1; `templates/pvc-vllm-cache.yaml`; tests `test_contract.py`, `test_render.py`, `test_trio.py`, `vllm_testlib.py`.
- Commented gpu-ai roster entry: `services/gpu-ai/prod/values.yaml` 35–43 (`# vllm:` block, cf-143 C01 disable shape — "commented out rather than deleted so the re-enable stays a locate-and-uncomment").
- `vllm: {}` block: `services/gpu-ai/prod/values.yaml` 801–822 (empty flow map + commented app-template overrides). Its comment (803) cites `.github/workflows/vllm-render-tests.yaml` — a STALE path: `.github/` no longer exists; the workflow lives at `.github_old/workflows/vllm-render-tests.yaml`.
- Commented `peers.vllm` hop: `services/gpu-ai/prod/values.yaml` ~738–745 (uncomments together with the roster entry + the opencode rows).
- opencode rows: `.opencode/opencode.jsonc` 1645–1675 — the three commented `qwen3.8-27b-vllm{,-urgent,-low}` rows inside the **gpu-ai** provider models map (separator-comma trick documented at 1648–1650).
- Retired GitHub workflows: `.github_old/workflows/vllm-render-tests.yaml` + `.github_old/workflows/radiance-render-tests.yaml` (both path-filter on `charts/vllm/**`, `containers/vllm-radiance-mxfp4/**`; inert since the 2026-12-09 Actions retirement — GitHub reads only `.github/`, which does not exist).
- Container dir: `containers/vllm-radiance-mxfp4/` (Dockerfile + README) — referenced by the retired workflows and by `charts/radiance/values.yaml` / `charts/vllm/values.yaml` (renovate ledger mentions).
- Tests pinning the disable contract: `charts/llama-swap/tests/test_vllm_disable_contract.py`, `test_vllm_peer.py`.
- No `.forgejo` workflow names vllm explicitly (build-charts/main-sync detect per-object on `charts/*/Chart.yaml` diffs — the chart dir itself is the reference).

### 4. llama-swap — both clusters

**gpu** (`services/gpu/prod/values.yaml` `llama-swap:` 1436–2132):
- families enablement 1452–1495: qwen3.8-27b (q4/q6/q8/bf16), qwen3.6-27b, qwen3.6-35b-a3b (q6/q8), ornith-1.5-35b-a3b (iq2xxs–q8), home-3b-v3, qwen3-vl-2b/4b/8b/30b-a3b (+thinking), **whisper 1488**, **qwen3-embedding 1493** (AD-388 C04).
- per-ID `models:` override layer 1496–1608: `qwen3.6-35b-a3b-q8` 1519 (gpu-only VRAM fix) + disabled echo entries (qwen3.6-35b-a3b-1m/bf16, qwen3-vl-30b-a3b-bf16, ornith-1.5-35b-a3b-bf16 …).
- `peers:` 1622–2131: `strata` 1623–1636 — the repo's ONE deliberate cross-cluster hop, proxy `https://ai-llama-swap.spencerslab.com`, five strata ids (qwen3.8-flash-next-strata{,-strix,-orca,-q4}, ornith-1.5-122b-strata-q4), timeouts 1800/30; then the 11 radiance hops tabled in §1; commented swift-flash-tp2 2108–2111.
- ingress `llama:` 553–558 publishes this router at `llama.spencerslab.com` (SOLE public llama host since cf-160).

**gpu-ai** (`services/gpu-ai/prod/values.yaml` `llama-swap:` 158–800):
- main controller 162–203 (8060s claim, hf-token env, tools sidecar); **strata controller** 244–338 (enabled, replicas 0 @279, init-container fetch env 313–326) + strata data block 358–375; service/persistence strata entries 339–352.
- `config:` 376: macros 377–424 (q38-common/sampling/think, q36-common/sampling); families 430–468 — the ENTIRE 60-ID catalog enabled (home-3b-v3 … whisper 467); per-ID `models:` override layer 478–645: `qwen3.8-27b-q4` 483, `-q6` 494, `-q8` 540, `qwen3.6-35b-a3b-q8` 560, `qwen3.8-27b-bf16` 574, `qwen38-rana` (~590–620, the sole raw-cmd escape hatch), **`qwen3-embedding-0.6b` 622–631** (AD-401 C01 tuned CPU seat: `-ngl 0 -t 8`); `hooks.on_startup.preload: []` 683–686.
- `peers:` 695–745: `strata` 696–714 — in-cluster hop `http://gpu-ai-llama-swap-strata.default.svc.cluster.local:8080`, same five ids, 1800/30; commented `vllm` 738–745.
- `matrix:` 746–800: `main` set @786, `solo` set @799 (var names chart-side).

**Chart catalog** (`charts/llama-swap/values.yaml`): families — qwen3.8-27b 217, qwen3.6-27b 269, qwen3.6-35b-a3b 282, ornith-1.5-35b-a3b 320, ornith-1.5-122b 357, home-3b-v3 382, qwen3-vl-2b 411, qwen3-vl-4b 430, qwen3-vl-8b 451, qwen3-vl-30b-a3b 472, qwen3-vl-4b-thinking 498, qwen3-vl-30b-a3b-thinking 517, **whisper 559** (large-v3 rung 560–575: whisper-server curl bootstrap, `--inference-path /v1/audio/transcriptions`), qwen38 583, **qwen3-embedding 679** (0.6b rung 686–695, default disabled), qwen36 704, qwen3.8-flash-next 757, qwen3.8-flash-next-orca 806, qwen3.8-flash-next-heretic 853, nemochonk-nano 885, **swift-spellbreaker 920** (q6k rung 936–943, `id: swift-spellbreaker-q6k` @940, hfRepo `<PLACEHOLDER>` — AD-401 C03), **swift-flash 972** (iq4m rung 989–999 — AD-401 C04/C05, renamed from flash-swift); matrix `vars:` 1005–1088 (`wsp: whisper-large-v3` @1043, `emb06: qwen3-embedding-0.6b` @1053, commented `ssbq6k` @1088), `sets:` 1089–1105; strata inner config 1240+.

**Keep-list anchors** (the four the card names): whisper-large-v3 (chart 559/1043; gpu enabled 1488; gpu-ai enabled 467; litellm row 1299–1303; minuspod consumer), swift-spellbreaker-q6k (chart 920–943; litellm row 1319–1323; disabled-echo on both), swift-flash-iq4m (chart 972–999; disabled-echo on both; testlib `AD401_NEW_IDS` 687–691), qwen3-embedding-0.6b (chart 679–695/1053; gpu enabled 1493; gpu-ai enabled 437 + override 622; litellm row 1286–1290).

**Everything else to prune** = gpu families 1452–1493 minus whisper/qwen3-embedding + the gpu models-override layer; gpu-ai families 430–468 minus the same two + the gpu-ai models-override layer + the whole strata controller/data/hop on BOTH sides + matrix sets/vars. Frozen test tables that pin all of it: `charts/llama-swap/tests/llama_swap_testlib.py` — GPU enabled 35-id list (~600–679), `AD401_NEW_IDS` 687–691, `GPUAI_LOCAL_CATALOG_IDS` 696–718, `GPU_ECHO_IDS` 724–753; goldens `charts/llama-swap/tests/golden/gpu.config.yaml` + `gpu-ai.config.yaml` (swift-flash-iq4m echo at gpu 1145 / gpu-ai 1380).

### 5. litellm — `charts/litellm/values.yaml` (1572 lines)

- `config:` 132: general_settings 133–159 (store_model_in_db false), litellm_settings 160–241 (prometheus groups), router_settings 242–458: chain law comment 246–261 (D15: 262144→524288→1048576, max_fallbacks 3 @254), `context_window_fallbacks:` 293–422 (47 entries — lane sources 294–311 incl. `lane:nemo-tp2-524k`→`lane:35b-tp1-1m` 296–297, `lane:swift-flash-tp2-524k`→`lane:35b-tp1-1m` 298–299; then ~40 `route:*`→`lane:35b-tp1-1m` entries 312–422), health-check routing 423–436, `model_group_alias:` 437–458 (11 raw-served-id keys → lane rows; swift pair 457–458).
- `model_list:` 459: **lane rows** 486–689 — the 13 rows tabled in §1, plus the two anchor definition sites: `&leg-flash-tp1` @514 (+ `&mi-flash-524k` @520) on `lane:flash-tp1-524k`, `&leg-swift-tp2` @633 (+ `&mi-swift-1m` @639) on `lane:swift-tp2-1m`. AD-382 note 503–512: Fast tier = flash-TP1 524k leg, Smart tier = Swift-TP2 1M leg; route rows `<<:`-merge the leg core + alias model_info.
- **route:\* rows** 708–1275: 77 route modelIDs (the header comment says 70 picks — count discrepancy noted; `.opencode/opencode.jsonc` mirrors one twin per rendered alias). Census comment 690–707: 40 rows on the flash-TP1 leg, 30 on the Swift-TP2 leg (test `test_c13_route_backend_census` referenced — lives in the tests dir).
- **non-lane rows**: `qwen3-embedding-0.6b` 1286–1290 (api_base gpu-llama-swap:8080/v1), `whisper-large-v3` 1299–1303 (same api_base; AD-403 C02), `swift-spellbreaker-q6k` 1319–1323 (api_base **gpu-ai**-llama-swap:8080/v1). No vision rows — D42a removed the passthrough block 1324–1331 (the note names open-webui/immich-analyze as reaching gpu-llama-swap directly, "a consumer is pointed at the router only under transition card T1" — T1 executed 2026-12-14, cf-205 C15).
- Service: port **4000** @1553–1558; in-cluster Service `gpu-litellm`; ingress hosts ai-router (primary) + litellm (alias).
- Tests: `charts/litellm/tests/` — TEST_SPEC.md, airouter_testlib.py, golden/config.yaml (regenerated golden; whisper rows at 1142/1147), test_alias_surface.py, test_fallback_chain.py, test_config_golden.py, test_uniqueness.py, test_ad388_embedding_row.py, test_ad401_rows.py, test_ad403_whisper_row.py, test_tier_authoring.py, test_render.py, test_mcp_surface.py.

### 6. Consumers — current endpoints

| consumer | file:line | current value | repoint target facts |
|---|---|---|---|
| open-webui | `services/gpu/prod/values.yaml:2149` | `openaiBaseApiUrl: "http://gpu-llama-swap.default.svc.cluster.local:8080/v1"` (enableOpenaiApi true @2148) | litellm front in-cluster: `gpu-litellm` Service port 4000 (chart 1553–1558); public alias `ai-router.spencerslab.com` (ingress 569–574). NOTE: litellm today serves no vision rows (D42a) — open-webui's vision use has no router row unless one is added. |
| immich-analyze | `charts/immich-analyze/values.yaml:23` | `aiHosts: "https://llama.spencerslab.com"` (modelName `qwen3-vl-4b-q4` @14 — a vision id litellm does not serve) | home service block `services/home/prod/values.yaml:1315–1319` OVERRIDES NOTHING (parked replicas 0, owner request 2026-12-05) — the chart default is the live value. |
| opencode gpu-ai | `.opencode/opencode.jsonc:232–259` | baseURL `https://ai-router.spencerslab.com/v1`, apiKey `{env:GPU_AI_API_KEY}`, header/chunk timeouts 7200000 | already the litellm front (T1 executed 2026-12-14). models map @260: 77 `route:*` rows + 33 served-id trio rows (11 ids × base/urgent/low, 1162–1644) + commented vllm trio (1645–1675). The trio keys are the litellm `model_group_alias` keys — DROPped lanes' ids (qwen3.8-flash-next-radiance, qwen3.8-27b-radiance{,-tp2,-i4r}, qwen3.8-flash-next-radiance{,-i4r}, qwen4-35b-radiance{,-tp2}) lose their alias target. |
| opencode gpu-llama | `.opencode/opencode.jsonc:1691–1698` | baseURL `https://llama.spencerslab.com/v1`, NO apiKey | llama-swap direct (llama-swap ids are not names the ai-router front answers — D-P47). models map @1699: the named-83 llama-swap-only picks (home-3b-v3 … whisper-large-v3 moved here by cf-205 C15). |
| **minuspod (HIDDEN — not named by the card)** | `charts/minuspod/values.yaml` (~37–55) | `OPENAI_MODEL: qwen3.8-27b-radiance` (seed; the DROPped q27 lane's served id, alias → lane:27b-tp1-262k), `WHISPER_API_MODEL: whisper-large-v3`, both ride the litellm front (AD-403 Q5) | the seed id's alias dies with the q27 drop; the whisper row survives (keep-list). Flag for the plan. |
| runner literal | `.agents/loops/card-reconcile.md:5,30` + `.agents/loops/pipeline-worker.md:5,20` | `model: gpu-ai/qwen3.8-flash-next-radiance-long-context` (byte-frozen files) | survives the rename ONLY if the served id stays (alias key 445 + lane row 563–572 keep resolving). |
| docs surface | `.opencode/skills/pipeline-models/SKILL.md` 211, 309 | documents the fleet-default row + endpoint topology | generated skill surface — edit the `.rulesync/` source, not the twin. |

custom-values: `custom-values/gpu/prod-values.yaml` carries the litellm Bitwarden UUIDs (30–44) — untouched; `custom-values/gpu-ai/prod-values.yaml` (22 lines) carries llama-swap hf-token — untouched.

### 7. Test/surface breadth (the plan must budget a test session)

Lane names/ids are pinned beyond the chart tests by repo-root surface tests: `tests/cf178-hop`, `tests/cf178-model-routes`, `tests/cf179-router-doctrine`, `tests/litellm-catalog`, `tests/pipeline-models`, `tests/provider-loops`, `tests/services/ai-router-contract.sh`, `tests/services/ai-router-trio.sh`, `tests/services/radiance-relocation.sh`, `tests/services/ad-388-gptr-mcp.sh`, `tests/notes/radiance-*.sh`, `tests/card-reconcile`, `tests/cf140-drift`, `tests/ad-350`, `tests/legacy-agent-routes`, `tests/noop-marker`, `tests/seaweedfs-debug`, `tests/agent-board-coord/*` (grep hit list — not every hit is a lane-name pin; the test session adjudicates). Chart-side arbiters: `charts/radiance/tests/radiance_testlib.py` (per-lane constants, Q27_* block 404–460, memory ledger 625–668), `charts/llama-swap/tests/llama_swap_testlib.py` (frozen enablement tables), goldens + `charts/llama-swap/tests/evidence/*-peers-expected.yaml` (12 radiance peer evidence files + strata), `charts/litellm/tests/golden/config.yaml`.

### 8. Surprises / gotchas

1. **minuspod** is a consumer the card does not name (seed model = a DROPped lane's served id).
2. **Chain terminal rides a DROP**: `lane:35b-tp1-1m` (gpu-radiance-q435) is the fallback target of ~50 chain entries incl. every surviving 524k rung; dropping q435 orphans the ladder's terminal — retarget is forced (likely lane:swift-tp1-1m, the surviving 1048576 lane that comes UP at replicas 1).
3. **nemochonk peers hop is LIVE** at replicas 0 (owner choice AD-401 C05) — dropping the release leaves a live hop answering 502 by design; the drop must also remove the hop (or keep it intentionally, owner call).
4. `.github_old/` workflows are inert; the `vllm: {}` comment cites the dead `.github/` path — a doc-drift fact, not a blocker.
5. opencode.jsonc carries **77** `route:*` modelIDs vs the "70 picks" comment — count the rendered surface, don't trust the comment.
6. RENAME moves the Service host (appName law) but NOT the served id unless the plan says so; the loop literal, alias keys and trio rows all key on the SERVED id — keeping it makes the rename cheap, changing it cascades (opencode trio keys + litellm alias keys + loop files, which are byte-frozen).
7. `charts/radiance` survives (5 lanes remain: flash-tp1, long-context→flash-tp2, swift→swift-tp1, swift-tp2, swift-flash-tp2); its chart + tests are NOT drop material, only the 8 releases' rosters/subtrees/hops/rows.
8. The 12-item Lifecycle/board machinery is out of scope here — this is a pure values/config cleanup; no AGENTS.md hard rule is touched except the usual (no hand-bumps, ArgoCD applies).

```
RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-chore-gpu-model-fleet-cleanup/EXPLORE.md]
commands_run: [git branch --show-current => pass, grep/read repo grounding => pass]
deviations: none
friction: none
open_questions: (1) RENAME semantics — does radiance-long-context→radiance-flash-tp2 (and radiance-swift→radiance-swift-tp1) keep the SERVED ids (qwen3.8-flash-next-radiance-long-context / swift-qwen4-35b-radiance)? Keeping them preserves the litellm alias keys, opencode trio keys and the byte-frozen loop literal; changing them cascades into all three. Needs research: no — owner/coord ruling. (2) Chain terminal retarget: dropping radiance-q435 orphans lane:35b-tp1-1m, the fallback target of ~50 chain entries — retarget to lane:swift-tp1-1m (the surviving 1M lane, rescaled UP to 1)? (3) glimmer version fork: identity is RESOLVED by the parallel RESEARCH.md (Muse Glimmer; q4/q8 = KV dtype i4r/i8 over one pack) — what remains is the owner decision v1 (131072-trained, window-law "otherwise" branch 524288 = 4x extrapolation) vs 1.5 (1048576-native), plus the disk ruling (PVC ~291/300 GiB full) and the R9700-only constraint until the RDNA3 kernels merge. (4) minuspod's OPENAI_MODEL seed (qwen3.8-27b-radiance) loses its alias when q27 drops — in scope or follow-up card? (5) MTP depth on swift-tp1: nonzero value is boot-print-adjudicated (swift-tp2 sibling authors 3; pack native MTP block-40) — confirm the authored byte.
next_suggested: agent-plan against EXPLORE.md §1–§8; budget a test session for the pinned test surface (§7) and resolve open_questions 1–3 before chunking.
```
