# EXPLORE — AD-537 scout: swift-spellbreak runtime PEFT adapter

Persisted copy of the scout's in-band hand-back (card AD-537, board AI-Dev, ticket
slug `ad-537-feat-swift-spellbreak-runtime-adapter`, worktree branch
`ad-537-feat-swift-spellbreak-runtime-adapter`). The scout ran on a feature branch
with no ticket folder at hand-back time and returned the section in-message per the
launch handshake; the coordinator persisted it verbatim into this file on this
follow-up leg. The scout's own `git branch --show-current` read, model note, probes
and RESULT are reproduced at the end of the section exactly as handed back.

## EXPLORE — swift-spellbreak runtime adapter

Scout section for the single ask: ground the Swift Qwen4 IQ4R radiance lane(s) at TP2, the radiance chart serve FORM's ability to express a **runtime PEFT adapter**, the litellm tier/group surface for two new "Small/Medium Uncensored" groups, the served-id ↔ model-name resolution chain, the test surfaces a change here touches, and the Initial-Deployment entry. All reads from this worktree (branch `ok-so-we-put-together-a-spellbreak-glimmer-on-radi-openrouter-qwen-qwen3-8-flash`, HEAD `60bae793f`; `git diff origin/main HEAD` **empty** for `charts/litellm/values.yaml`, `charts/radiance/values.yaml`, `services/gpu/prod/values.yaml` — local line numbers ARE merged truth, incl. AD-519 #692/C07). No files written (ticket folder pending); board not touched. AD-519 (`2026-12-ad-519-feat-glimmer-spellbreak-gguf-import/EXPLORE.md`, STATE.json) read in full — its lane is a baked GGUF/CF rebuild of **Glimmer**; this ticket's Swift-base runtime-adapter ask is a different surface and is kept separate throughout.

### 1. The Swift Qwen4 IQ4R radiance lane(s) as they exist today

`services/gpu/prod/values.yaml` — **a real TP2 Swift lane already exists**: `radiance-swift-tp2`. Answer to the CRITICAL QUESTION: "reuse the existing swift tp2 setup" means a **real, complete, parked TP2 entry** — not a conversion of a TP1 one, not a new entry. The `agents-models` Small tier (`lane:swift-tp1-1m`, `.rulesync/skills/agents-models/SKILL.md:40`) rides the *TP1* lane; that only says which lane the tier picks, not which lanes exist.

Every `swift`-named surface (three lanes — the third is a DIFFERENT model):

| roster key | `charts:` entry | release subtree | model | form | replicas |
|---|---|---|---|---|---|
| `radiance-swift-tp1` | `:249-252` | `:3291-3446` | ukisai Swift-Qwen4-35B-A3B IQ4R | **C27 fleet `models:` list** (5 entries) | **1** (`:3408`) |
| `radiance-swift-tp2` | `:265-268` | `:3482-3714` | SAME pack, TP2 R9700 pair | **older single-entry FORM** (`modelPath`+`radianceFetch`+env list) | **0** (`:3532`) |
| `radiance-swift-flash-tp2` | `:293-296` | `:3743+` | Swift1.5-**Qwen3.8-Flash-Next** (different model) | single-entry FORM | 0 |

Roster entries are all the same shape (`radiance-swift-tp2:` `:265-268`):
```yaml
  radiance-swift-tp2:
    namespace: default
    ServerSideApply: "false"
    chart: radiance
```
Key = appName half; fullname law renders host `gpu-radiance-swift-tp2` (roster comment `:258-260`: "a drift here silently sends that hop to a Service that never renders").

**`radiance-swift-tp2` subtree facts (the ticket's target lane):**
- Pack: `modelPath: /models/radiance/swift-qwen4-iq4r-v4-bf16ple.rad` (`:3495`) — djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R, 62,602,891,264 B (58.30 GiB), lfs sha `f72cfdae…2100` (`:3487-3488`, `:3500`). Built with rad-convert on radiance 2.9.0.
- Staging: top-level `radianceFetch:` sub-map (`:3499-3502`): `lfsSha` (64-hex) / `url` (HF resolve) / `marker: /models/radiance/.staged-$LFS_SHA` — the **single-file** form. NO `fetch:` per-entry sub-map, NO `build:` block (those exist only on fleet-`models:` lanes).
- `app-template.models:` — **absent on this lane** (TP1 has it, `:3313-3390`; TP2 predates the C27 conversion; the c06 testlib's dual-read helper exists precisely for this split, `charts/radiance/tests/test_ad437_c06_glimmer.py:66-74`).
- Container env list (`:3589-3685`), 15 entries verbatim keys: `RADIANCE_MODEL_PATH` `…/swift-qwen4-iq4r-v4-bf16ple.rad` (`:3592-3593`), `RADIANCE_KV_CACHE_DTYPE: "i4r"` (`:3598-3599`), `RADIANCE_SERVED_ID: swift-qwen4-35b-tp2` (`:3606-3607`), `RADIANCE_TP: "2"` (`:3611-3612`), `RADIANCE_TP_WIRE: wht6` (`:3619-3620`), `RADIANCE_MAX_MODEL_LEN: "1048576"` (`:3629-3630`), `RADIANCE_MAX_NUM_SEQS: "16"` (`:3637-3638`), `RADIANCE_NGRAM_PLACEMENT: disk` (`:3648-3649`), `RADIANCE_PREFIX_CACHE_MIB: "32768"` (`:3661-3662`), `RADIANCE_PREFIX_CACHE_TTL: "0"` (`:3665-3666`), `RADIANCE_NUM_SPECULATIVE_TOKENS: "3"` (`:3672-3673`), sampler `1.0/0.95/20/0.0` (`:3678-3685`).
- **Image HOLD**: `containers.radiance.image.tag: "2.10.0"` (`:3558-3559`) — owner ruling AD-350 C04 holds THIS lane at 2.10.0 against the fleet pin (chart pin is 2.13.0; `test_ad437_c15_glimmer_r3.py:182` records "the swift-tp2 2.10.0 precedent is NOT to be copied"). Values-layer deep-merge, tag only; deliberately outside Renovate's reach (`:3544-3547`). **Any engine-version-gated feature (runtime LoRA) must be proven at 2.10.0 or the HOLD is an owner move.**
- Resources (`:3703-3710`): cpu "8"/"8", memory 40Gi/60Gi, `amd.com/gpu-r9700: "2"` EQUAL in both maps. No per-release `initContainers:` (`:3711-3714` — staging init is chart mechanism).
- Boot state: parked at 0 (AD-437 C01 rescale reversal, `:3528-3532`); **pair-exclusive** — claiming 2 of the 2-unit r9700 pool, "boots only after the lane holding the pair is DOWN" (`:3513-3516`).

The TP1 sibling's fleet-form entry (`:3314-3333`) is the shape reference for the per-entry `fetch:` sub-map form; the AD-519 spellbreak subtree (`:4148-4248`) is the reference for `build:` (see §2).

### 2. The radiance CHART serve FORM — and the runtime-adapter verdict

`charts/radiance/values.yaml`. Serve config is authored **nowhere as a mounted radiance.yaml** — it is a **chart-owned shell-script FORM inside one ConfigMap carrier** (`configMaps.radiance-fetch`, `:170-176`, D35/D43 script-form carrier: "configMap DATA is tpl'd, which is what lets the FORM stay chart-owned and PACK/LFS_SHA/… stay roster-block data", `:124-128`). The carrier holds three FORMs — `fetch.sh` (`:183`), `build.sh` (`:293`), `serve.sh` (`:525`) — and the pod renders `radiance.yaml` to `$TMPDIR` **at boot**, then `exec radiance --config "$cfg"` (`:612-613`, `:793-794`). Container command is invocation-only (`:1034-1036`).

Two FORM branches:
- **Fleet FORM** (when `.Values.models` present): `{{- range .Values.models }}` emits one `models:` entry per member, entry key = `RADIANCE_SERVED_ID` (`:538-544`: `printf '  {{ $id }}:'` at `:544`). Fixed emitted keys: `model`, `tp`, `max-model-len`, `max-num-seqs`, `kv-cache-dtype` (`:545-549`), then conditional arms ONLY for `pin/park/flex/priority` (`:550-561`) and the optional `RADIANCE_*` knobs `tp-wire/host-pool-mib/kv-resident/prefix-cache-mib/prefix-cache-ttl/placement/ngram-placement/num-speculative-tokens/max-num-batched-tokens/checkpoint-interval/temp/top-p/top-k/min-p/rope-scaling/gpu-headroom-mib` (`:562-609`).
- **Single-entry FORM** (absent `models:`): five loud `:?` guards (`:652-656`) then one entry keyed from `$RADIANCE_SERVED_ID` (`:785`), optional class composed from env into `kv-cache-dtype: "%s"%s%s` (`:698-763`, `:786-790`). Served-id law (`:774-776`): "the name is not a setting, it IS the models: entry key".

**PEFT/LoRA verdict: the chart has NO runtime-adapter hook of any kind.** Repo-wide greps for `lora|adapter|peft` in `charts/radiance/**` hit only the AD-519 C04/C05 tests **banning** such keys on the build entry (`test_ad519_c05_build.py:284,439`, `test_ad519_c04_build.py:254` — `for banned in (…, "lora", "draft")`), and the AD-519 plan records (`RESEARCH.md:26-27,75-81,141-149`): radiance `--lora` is evidenced **only as a build-time form** — `rad-convert --reuse <existing .rad> --lora <adapter>` (davetha Qwen4-IQ8R precedent at 2.6.0) — which **bakes** the edit, never serves it. No `RADIANCE_LORA*` env, no `lora:` config arm, no `<base>:<adapter>` entry-key machinery exists repo-side.

Where a lora/adapter mapping **would have to be added**:
- If the engine (2.10.0, or a moved pin) supports a serve-time adapter key at `models.<id>` scope, a new conditional arm in the fleet FORM beside `:562-609` (and/or an env arm in the single-entry FORM beside `:698-763`) emitting the engine's exact key spelling. The key vocabulary is suite-pinned and hostile to guesses: "each rendered KEY exactly once, an extra key as fatal as a missing one" (`:110-117`), and the engine itself "refuses unknown keys" at `radiance --config <file> --check` (`:732-734`). The `<base>:<adapter>` name would be authored as the entry's `RADIANCE_SERVED_ID` byte (`:544`/`:785`) only if the engine actually advertises that colon id — unproven in-repo.

**Artifact staging (adapter = a DIRECTORY: `adapter_config.json` + `adapter_model.safetensors`):**
- The **fetch FORM cannot stage a directory** — either shape is strictly single-file: fleet per-entry `PACK`/`LFS_SHA`/`URL`/`MARKER` + one curl + one sha gate (`:194-229`), single-entry identical against `modelPath`/`radianceFetch` (`:240-277`).
- A directory-staging shape **already exists in the chart**, but welded to pack-building: the C05 `build.safetensors` branch (`:306-387`) downloads N named files (`rfilename/url/sha256/size`), `.part`-resume each, double sha256-gates, `mv` into `$STAGE/<name>`, verifies `model.safetensors.index.json` + shards, converts, `rad-info`-gates, `touch "$OUTPUT.built"`, `rm -rf "$STAGE"` (`:409`). Worked example: the AD-519 spellbreak entry `build: {safetensors: [12 shards], companions: [7 files], arch, recipe, kvCacheDtype, maxCtx, output}` at `services/gpu/prod/values.yaml:4172-4198`, with `initContainers.radiance-build.enabled: true` + its own r9700 claim (`:4207-4223`).
- So a runtime-adapter plan needs **a new staging shape** (e.g. an `adapter:`/`fetchFiles:` sub-map generalizing the safetensors file-list down to a plain named-file directory, marker-gated like the fetch FORM) — OR reuses `build.safetensors`' file-staging leg without the convert (chart change). No precedent exists for "stage files, serve them as-is" on the radiance chart. (Secondary, cross-chart precedent: `charts/llama-swap/scripts/llama_tools.py:76-81,368-372` fetches exactly `adapter_config.json`+`adapter_model.safetensors` into an `ADAPTER_DIR` — different chart, llama.cpp track, not reachable from a radiance pod today.)
- Mount law: `/models` = existing 500Gi `llama-swap` claim; **serve container mounts it `readOnly: true`** (`:1225-1231`), fetch/build inits write it (`:1232-1235`). An adapter dir staged by an init and read by the engine at boot fits this posture unchanged; a runtime *hot-load from outside* does not.

### 3. The litellm tier/group structure

`charts/litellm/values.yaml` `config.model_list` (comment `:385-389`: every row literal, no anchors post-AD-441). Tier→lane mechanic: rows sharing a `model_name` form one client-facing group; `litellm_params.order` orders failover ("the lowest `order` present wins", `:423`); `model_group_alias` (`:341`) makes raw served ids client-addressable by mapping them onto group names (`:372-375`, the trio keys — verbatim):
```yaml
      qwen3.8-flash-next-tp1: lane:flash-tp1-524k
      qwen3.8-flash-next-tp2: lane:flash-tp2-524k
      swift-qwen4-35b-tp1: lane:swift-tp1-1m
      swift-qwen4-35b-tp2: lane:swift-tp2-1m
```

**Small / Medium tier rows verbatim** — Small is a 1-member group that duplicates its lane's backend bytes (`:390-400`):
```yaml
  - model_name: Small
    litellm_params:
      model: hosted_vllm/swift-qwen4-35b-tp1
      api_base: http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1
      api_key: none
      timeout: 7200
      stream_timeout: 7200
    model_info:
      max_input_tokens: 1048576
      supports_reasoning: true
      reasoning_effort_levels: ["none", "low", "high", "xhigh"]
```
(`Quick` `:407-418` = Small + `reasoning_effort: "none"`.) **Medium is currently a FOUR-member group** — order 1 `muse-glimmer-30b-i4r` @ glimmer-q4 host, `id: medium-glimmer-q4-tp2` (`:425-437`); order 2 `swift-flash-tp2` @ swift-flash host, 524288 (`:438-450`); order 3 `qwen3.8-flash-next-tp2` @ flash-tp2 host, 524288 (`:451-463`); **order 4 = AD-519 C07's seat, `muse-glimmer-30b-spellbreak` @ `gpu-radiance-glimmer-spellbreak-tp2`** (`:471-483`, GLIMMER served id — not Swift):
```yaml
  - model_name: Medium
    litellm_params:
      model: hosted_vllm/muse-glimmer-30b-spellbreak
      api_base: http://gpu-radiance-glimmer-spellbreak-tp2.default.svc.cluster.local:8000/v1
      api_key: none
      timeout: 7200
      stream_timeout: 7200
      order: 4
    model_info:
      id: medium-glimmer-spellbreak-tp2
      max_input_tokens: 1048576
      supports_reasoning: true
      reasoning_effort_levels: ["none", "low", "medium", "high", "xhigh"]
```
Seat law in the C07 comment (`:464-470`): "a tier seat never re-spells its lane's served id" (D43) and parked lanes go to the failover TAIL so live members don't pay a refusal.

**Lane rows** (D-P38 grammar `lane:<model>-<tp>-<window>`, `:505-506`), 8 total: `lane:flash-tp1-524k` `:551`, `lane:flash-tp2-524k` `:586`, `lane:swift-tp1-1m` `:608-618`, `lane:swift-tp2-1m` `:628-638` (verbatim `model: hosted_vllm/swift-qwen4-35b-tp2`, `api_base: http://gpu-radiance-swift-tp2.default.svc.cluster.local:8000/v1`, 1048576), `lane:swift-flash-tp2-524k` `:662`, `lane:glimmer-q4-tp2-1m` `:684`, `lane:glimmer-q8-tp2-1m` `:697`, `lane:glimmer-spellbreak-tp2-1m` `:717-727` (AD-519). Lane rows carry no alias key, no chain membership (`:678-679`, parked-leg posture `:514-526`).
Other groups (do-not-touch census): Large `:493-500` (openrouter placeholder), Experiment ×2 (~`:881,:892`), bare rows `:741-:840` incl. `swift-spellbreaker-q6k` `:840` (llama-swap Q6_K rung — the baked artifact, NOT this ticket), Listen/Speak/Embedding, vision `:858`. `context_window_fallbacks` `:324-327` (three 524k sources → `lane:swift-tp1-1m`; 1M rung entry-free `:262-263`+`:318-323`). Router keys: `num_retries 2/retry_after 2/max_fallbacks 3/enable_pre_call_checks` `:264-267`, `enable_health_check_routing true/cooldown_time 15` `:339-340`, `allow_fallbacks` unset, no `fallbacks:` list (AD-519 M1).

**Colon-in-served-id verdict:** a colon is proven **in `model_name` group names** (`lane:*` rows; the booted router "already serves the colon form (the route:* precedent)" `:282-284`) — but **no `litellm_params.model:` byte anywhere carries a colon after the provider prefix** (grep `model: .*:` → zero matches; every row is `hosted_vllm/<hyphen-id>` or `openai/<hyphen-id>`). Whether litellm passes `hosted_vllm/swift-qwen4-35b-tp2:spellbreak` through as the wire model name unmangled and matches what the engine advertises has **no in-repo precedent** — a probe item (§7, cluster leg). Note `test_uniqueness.py:108-114` additionally forbids tier names as alias keys, and an alias-key-with-colon was design-refused in the AD-437 era (`charts/litellm/values.yaml:349-352`, R1 fix-table "refuses route:x alias keys").

**Where "Small Uncensored"/"Medium Uncensored" would be authored:** new `model_name` rows in the same `model_list` (`charts/litellm/values.yaml`, after the tier block, i.e. the `:390-500` region or beside the lane rows — the planner's layout call), riding the adapter-served lane: either a new lane row `lane:swift-tp2-1m-uncensored`-style name is **not** grammar-legal (D-P38 slots are model/tp/window; the colon-suffix served id would sit after `hosted_vllm/`), or the uncensored groups point their `model:` byte at `<base>:<adapter>` (or whatever the engine advertises) on the **same** `gpu-radiance-swift-tp2` host:port — one release serving both base and adapter ids (fleet `models:` form supports N entries per pod, `:538`; the single-entry form renders exactly one, and `test_ad437_c27_form.py:197-210` pins swift-tp2's FORM class as env-fed single-entry until a plan converts it). Repo-side the name "Uncensored" is new at the litellm surface (it exists only in llama-swap/strata-land: `charts/llama-swap/values.yaml:1052-1053`, cf-86 records).

### 4. Served-id ↔ model-name resolution (litellm → engine)

Chain: client names a group (`Small`, `lane:swift-tp2-1m`, or alias key `swift-qwen4-35b-tp2`) → litellm deployment row → `litellm_params.model: hosted_vllm/<SERVED-ID>` is the `model` field sent to `api_base` + `/v1` → radiance HTTP front matches it against its **advertised ids**, which are the `models:` entry keys of the boot-rendered `radiance.yaml` — the entry key is `RADIANCE_SERVED_ID`, structurally (`charts/radiance/values.yaml:544` fleet, `:785` single-entry; served-id law `:774-776`), **never** a path or filename token. Live corroboration (AD-519 M3): the flash-tp2 pod serves `model=qwen3.8-flash-next-tp2` = its env id.

Coupling constraint (D43 served-path law, restated at `services/gpu/prod/values.yaml:3590-3591` and AD-519 §A `:51-52`): `modelPath` / `RADIANCE_MODEL_PATH` / litellm `model:` byte move together or not at all; plus the `-tpN` id law (`:3600-3605`: the id "must stay distinct" — one id advertised by two peers gets no route) and the honest-id test pin (`tests/cf178-hop/surface.sh:273-304`: every lane's `RADIANCE_SERVED_ID` must be a catalog-declared gpu-ai id or a named breakout exception `:288-289`). For a `<base>:<adapter>` runtime serve, the practical question the plan must settle first: **does the engine advertise the colon name as the `models:` key (→ RADIANCE_SERVED_ID byte = `swift-qwen4-35b-tp2:spellbreak`, and the cf178-H1/pipeline-models/`gpu-ai` catalog needle sets must carry that colon byte), or a separate alias knob (→ key stays plain, new chart arm needed)?** Either way the litellm `model:` byte must equal what `/v1/models` answers.

### 5. Test surfaces a new/adapted lane + new litellm groups must join

Radiance chart (`charts/radiance/tests/`):
- `test_ad437_c06_glimmer.py` — glimmer-lane contract: `LANES` dict `:36-58` (3 lanes incl. spellbreak `pack: None`), dual-form readers `lane_env`/`lane_fetch` `:66-82`, parametrize `:97`, litellm-row arm + repo-wide "glimmer" stray scan with allowlist (AD-519 §E pins `:195-246`) — a Swift-served-id rename or new stray test file trips AC1 unless the allowlist grows.
- `radiance_testlib.py` — swift pins: memory band `:623-624`, `SWIFT_APP_NAME` `:1640`, `SWIFT_TP2_APP_NAME` `:1776`, `SWIFT_TP2_REPLICAS = 0` `:1815`, peers evidence path `:1832`; glimmer **standalone-pin posture** `:1877-1906` ("NOT a LANES/NEW_LANE_NAMES entry"); active census `LANES` `:1915` (swift-tp2 inside, `:2015`), `NEW_LANE_NAMES` `:2020`, `ALL_LANE_NAMES` `:2073`. A new per-entry knob (adapter sub-map) must be render-graded.
- `test_ad437_c27_form.py` — FORM grades `:1-10` (five required + fetch scalars fail loud); `test_c27_single_entry_lanes_stay_env_fed` `:197-210` pins swift-tp2's current class (converting it to `models:` moves this needle).
- `test_cf269_prefix_cache_tier.py:40` — per-lane prefix-cache table (`"radiance-swift-tp2": "32768"`).
- `test_render.py` — `_STAGING_LANES` `:298-301` (flash pair only), `ALL_LANE_NAMES` param legs `:636,:713,:755`; `test_resting_lanes.py:307,:348,:748` — swift-tp2 park/exclusivity legs; `test_serve_args.py` — full profile-set/env-source/absence-needle legs (`:63,:91,:158,:186` dual-edit guard, `:212` config-not-argv); `test_ad437_c01_fleet.py:40,:68` (swift-tp2 census + replicas 0); `test_receipt_gate.py:85,:129,:233` + `receipt_gate.py:84,:102,:261` (per-lane M/spec/served-id needles); `test_ad437_c15_glimmer_r3.py:182` (2.10.0 HOLD "not to be copied"). New FORM arms → new/adapted pins in these files (dev/review judgment; all listed as must-re-run).

Litellm chart (`charts/litellm/tests/`):
- `test_alias_surface.py` — trio alias want-map `:72-77` (exactly 4 keys — a new alias-key row fails `:76`), `LANE_ROW_COUNT = 8` `:294-300`, radiance-only census `:313-357`: `want_counts` `:344-347` (`Medium: 4`, per-name ×1 singles), hard totals `len(ml) == 29 / 24 unique` `:351-354`, lane-count `:355-356`. **Every new group/lane row moves 29/24/8.**
- `test_ad441_tier_surface.py` — `LANE_NAMES` set `:116-121` (8 lanes, membership-equality assert `:170-171`), census `:162` (29 rows), per-tier counts `:166-169`, alias + fallback maps `:374-382`.
- `test_uniqueness.py:4-5,:51-65` — sanctioned duplicate set **exactly** `{Medium, Experiment, Speak}` (`:63`); a multi-member "Medium Uncensored" adds a name → the set and teeth controls (`:78-125`) must be re-ruled.
- `test_ad437_c26_bare_rows.py:88`, `test_ad437_c14_alias_f4.py:137,:140,:199`, `test_ad437_c05_restructure.py:159,:234` — the same census restated per era (each carries an "AD-519: 27 → 28 → 29" pin line to extend).
- `test_fallback_chain.py` (e.g. `:47,:559`) — chain/rung laws: new 1M-rung rows must stay entry-free (`values.yaml:262-263` law).
- `test_config_golden.py` — golden `golden/config.yaml` compared as parsed YAML; **re-capture recipe in the file's `CAPTURE` string `:29`** (helm render via `airouter_testlib.rendered_config`; needs `PATH=$HOME/.local/bin:$PATH`). Any row change ⇒ golden re-capture, test-session act (`:47-49`).

Repo-level (`tests/`):
- `tests/pipeline-models/surface.sh` — M1 tier cross-read `:454-462` (chart Small row ↔ agents-models Small backend; Medium order-1 likewise — if the plan also retargets tier 1 or the agents-models table, both legs move); `lane:swift-tp2-1m` in owner-floor sets `:1411,:2764`; **M8-B `LANE_SERVED`** per-lane window table `:1511-1520` with the AD-519 dual read (env list, else `models:` entry, `:1521-1534`) — a converted/renamed lane hits here; `KEEP_LIST` `:635` = exactly the 4 llama-swap ids (untouched by a radiance-only change — AD-519 §C).
- `tests/services/ai-router-trio.sh` — `PRE_CHARTKEYS_SHA` freeze `:81` (33-keys-minus-litellm census; re-freeze ONLY if a new `charts:` key lands; reuse of `radiance-swift-tp2` leaves it still), surviving-seats values arm `:359-364` + appset-render KEEP `:393-396` (both enumerate `radiance-swift-tp2` by name — they only need touching if a key is dropped/renamed), `PRE_GPUAI_SHA` `:82` (**re-freeze if `.opencode/opencode.jsonc` gpu-ai gains rows** — e.g. a colon served id added to the catalog to feed cf178-H1).
- `tests/services/ad-437-consumers.sh:112` — llama-swap KEEP set; untouched unless the q6k rung moves.
- `tests/cf178-hop/surface.sh` — H1 honest-id arm `:273-302`: `CATALOG=".opencode/opencode.jsonc"` (`:64`), declared set = gpu-ai provider model keys + named breakout exceptions `:288-289`; a lane serving `<base>:<adapter>` under a new `RADIANCE_SERVED_ID` must join the catalog or the exception set. **Gotcha:** the H1 reader reads only the container **env list** (`:294-297`) — a fleet-`models:` lane's entry-key id is invisible to it (same dual-read gap AD-519 §E-6 flagged for M8-B before AD-519 fixed it at `surface.sh:1528-1534`).
- `tests/base-appset-revision/surface.sh:2-13,:93-134` — the `revision:` mechanism + the law that no live entry carries `revision:` (D12) and never `version:` on a branch entry.
- `tests/agents-map` (via the MAP in `agents`): the `agents-models` table row itself (`.rulesync/skills/agents-models/SKILL.md:40-41`) is the tier→lane law surface — any new client-facing tier the coord should know about must be authored THERE and regenerated via rulesync (AGENTS.md hard rule; `.opencode/skills/…` is generated).
- `.opencode/opencode.jsonc` gpu-ai catalog: tier picks `"Small"` `:313-316`, `"Medium"` `:318-321`, served-id trio rows `swift-qwen4-35b-tp1*` `:454-471`, `swift-qwen4-35b-tp2*` `:481-496` (each with `-urgent`/`-low` variants) — new uncensored tiers, if exposed to agents, are new catalog rows here + `M1[current-law re-pin]` + `AD437_WHOLE_FILE_TOTAL = 99` (`tests/pipeline-models/surface.sh:1414`) census movement.

Known pre-existing-red baselines (AD-519 STATE.json, verified claims by review): radiance pytest baseline **13 failed / ~313-319 passed / 14 skipped** (C04: 13/313/14; C05: 13/319/14 — FAILED set byte-identical to origin/main, incl. c06 stray-scan/c15/contract/renovate-ledger/resting_lanes/scrape-annotations); `tests/pipeline-models` **M1** and `tests/services/ai-router-trio` **c1** are first-failure-identical pre-existing red on main (C01 dev+review handoffs, STATE `:110-117`); litellm pytest 121 passed (C07); cf178-hop + base-appset-revision pass. Validation law (AD-519 §E): `helm lint/template charts/{radiance,litellm}` (PATH export), per-directory pytest, `bash tests/services/*.sh`, `tests/pipeline-models/surface.sh`, `aislop ci --changes`.

### 6. Initial-Deployment `charts:` entry

- Mechanism (verbatim law, `tests/base-appset-revision/surface.sh:5-9`): an internal `charts:` entry carrying `revision: <branch>` renders a generator element with `revision:` (no `version:`); both sources read `targetRevision: {{ dig "revision" "main" . }}`; a branch-valued `version:` flips the source type (mutant leg `:92`) — never author `version:` (D17/AD-519 §F).
- **Today no roster entry carries a `revision:` line** — repo-wide grep for `revision:` in `services/gpu/prod/values.yaml` matches only the AD-519 comment `:323`; the actual set-back removal landed (#648 → `984e5dbfd`; AD-519 §I/§III confirm the pattern: entry authored with revision, removed post-merge).
- If the ticket **reuses `radiance-swift-tp2`** (per §1 it exists): **no new `charts:` key is owed**, so there is no Initial-Deployment revision target on the gpu side at all — the run's changes ride the existing Application. The entry the plan would name is instead: category `gpu`, appName `radiance-swift-tp2`, file `services/gpu/prod/values.yaml` (roster `:265-268`) — if the deploy leg wants the branch to render early, the `revision:` line would be ADDED to that existing entry and removed after merge (same set-back shape as AD-519). If the plan instead converts the lane (fleet `models:` + per-entry staging) or adds a second release (e.g. `radiance-swift-tp2-spellbreak`), then that new key is the entry to author-with-revision from the start, and every §5 key-enumeration (`ai-router-trio :359-364/:393-396`, chartkeys re-freeze) fires. Ordering gotcha stands from AD-519 §F: at Initial-Deployment the entry doesn't exist yet — the plan must name the entry AND the chunk that creates it in the same PR.

### 7. What BLOCKS the runtime-adapter approach repo-side

1. **No chart serve FORM has any runtime lora/adapter key** — proven absence (§2). The FORM's emitted key vocabulary is closed, suite-pinned, and the engine refuses unknown keys; adding an adapter arm first requires the engine's **exact** 2.x key spelling — not documented anywhere in-repo. The `<base>:<adapter>` serve-name model itself is a card premise with **zero repo grounding** (repo's only `--lora` evidence is the build-time `rad-convert --reuse <base .rad> --lora <adapter>` bake form, davetha/Qwen4 precedent, `charts`-external plan records).
2. **The lane is held at radiance 2.10.0** (`services/gpu/prod/values.yaml:3558-3559`) by explicit owner ruling, deliberately outside Renovate; whatever engine version introduced runtime adapters, the HOLD must be checked/moved by the owner, and `test_ad437_c15_glimmer_r3.py:182` pins that the hold is not to be silently copied.
3. **Directory staging has no as-is-fetch precedent on the radiance chart** — the fetch FORMs are single-file (§2); a new staging shape (or generalizing the `build:` file-list) is needed. The llama-swap `llama_tools.py` adapter-dir fetch is a shape precedent only.
4. **Litellm colon-served-id has no in-repo precedent** as a `model:` target (§3/§4); colon group names are proven, colon wire ids are not. Needs the router probe (and if the id must also be agent-addressable, `.opencode/opencode.jsonc` catalog rows with a colon key — OpenCode model keys with `:` are unexercised here too).
5. **The Swift spellbreaker PEFT artifact is not repo-fixed anywhere**: the gptr breakout records the edit as a 100-tensor / 130-tensor BF16 overlay + the GGUF-side `*-lora-F16.gguf` (51 MiB, llama.cpp form — NOT a PEFT dir) (`2026-12-feat-gptr-embedding-lane/EXPLORE.md:104-107`); "no combined GGUF/.rad exists anywhere". Whether benthecarman's spellbreaker publishes a PEFT dir (`adapter_config.json`+`adapter_model.safetensors`) — the Glimmer one does: `spellbreak/Muse-Glimmer-1.5-30B-uncensored` `lora/`, r=32, 208 modules, AD-519 RESEARCH `:163-169` — is a research item; the adapter HF url/sha256/size triple has to exist before any fetch arm can be authored (guessed-URL refusal precedent: AD-519 §C Q5).
6. **Boot-cost/ownership gates**: r9700 pair-exclusivity means booting swift-tp2 evicts the live 2/2 lane (owner ramp act, §1); the 1M+TP2 geometry is itself tight-KV boot-print-adjudicated (`:3470-3472`); /models face arithmetic (285.90/300 GiB era figure, AD-519 §A) makes the adapter-dir landing an owner space word; and the gpu Applications carry **no `syncPolicy.automated`** (AD-519 §III/§IV) — every merge needs a manual sync before any live effect, and live hand-edits (the owner's flash-tp2/glimmer-q4 drift) persist.

### Cluster-leg reads to record as owner/cluster legs (NOT runnable from a chart PR; none performed here)

1. `rad-convert --help` + `radiance --help` full dumps inside the pinned image (2.10.0 AND fleet 2.13.0) — flag authority law is the image's own `--help` (AD-519 §D; Codeberg blocks automated fetches); answers whether a serve-time `--lora`/adapter flag exists at all.
2. `radiance --config <file> --check` with a candidate lora-key profile (`charts/radiance/values.yaml:732-734` — names each key + source, refuses unknown) — settles the exact config key spelling before any chart arm is authored.
3. Post-boot `/v1/models` dump on the lane with the adapter mounted — settles whether the engine advertises `swift-qwen4-35b-tp2:spellbreak` (colon) or a plain alias id; feeds the litellm `model:` byte, cf178-H1 declared set, catalog rows, and the D43 move-together set.
4. `rad-info` weight-encoding dump of the ~100 spellbreaker-target tensors on `swift-qwen4-iq4r-v4-bf16ple.rad` — the card's **binding gate** (which of q/k/v/o live on int8/5-bit trellis vs BF16-PLE/IQ8 rungs; the bf16ple pack's "trunk int8/5-bit trellis" split is recorded at `services/gpu/prod/values.yaml:3307-3308`; AD-519 §L's dispatch precedent shows descriptor class decides plugin support).
5. `/admin/fleet` child entry read (per the card) + refusal A/B: boot with vs without the adapter arm, capture the refusal class (fleet boot-print-adjudicates law).
6. `readonly-gpu-kubernetes`: live r9700 pair occupancy + the OutOfSync drift state before any ramp flip; PVC `/models` face headroom word for the adapter dir.
7. litellm router probe: one completion naming a colon wire id end-to-end (or the engine's actual adapter id form) to prove pass-through — "no fallback attempted" mechanic already understood (AD-519 M1/M2), this leg only tests colon-name handling.

### Open research needs (not answerable by grounding)

- Does radiance 2.x (any tag ≤ 2.13.0) support a **runtime** PEFT adapter serve (`<base>:<adapter>` model name), and at which config/flag surface, and from which version? (Needs research + probe #1/#2 — repo evidence is build-time-only.)
- Does the Swift spellbreaker (benthecarman edit on ukisai Swift-Qwen4-35B-A3B) ship a **PEFT-dir** adapter publicly (repo+path+sha256+sizes for `adapter_config.json`/`adapter_model.safetensors`), or only GGUF `lora-F16`? (The gptr records say `130` overlay tensors, 2.56 GB BF16.)
- Does litellm v1.11x pass a colon-bearing `hosted_vllm/<id>` through unchanged (config is graded against v1.113/v1.114 behavior — `values.yaml:336-338`)?

### Scout RESULT (handed back with this section, verbatim)

```
RESULT
status: DONE
chunk: explore (new ticket — swift-spellbreak runtime adapter; no folder yet)
files_changed: [] (none — main-checkout-style in-band hand-back per handshake; ticket folder pending)
commands_run: [git branch --show-current => ok (feature worktree, not main); git log/diff origin/main HEAD => ok (diff empty on the three values files, HEAD 60bae793f incl. #692); grep/read sweeps over services/gpu/prod/values.yaml, charts/radiance/values.yaml, charts/litellm/values.yaml, charts/{radiance,litellm}/tests/*, tests/{pipeline-models,services,cf178-hop,base-appset-revision} => ok; curl session-record read => denied (auth) — model stated from the host-injected record instead]
deviations: Per the coordinator handshake I wrote NO files (no EXPLORE.md) despite running on a feature branch — the whole section is in-band above for the coord to persist. No MCP probes run (board unreachable per brief; none needed — all facts are repo-side).
friction: repo-wide `lora` grep swamped by "Exploration" matches — re-run with word-boundary + path scoping (resolved); session API /api/session returned Unauthorized in this worktree — model-read degraded to the injected model line (resolved by reporting honestly).
open_questions: (1) Needs research: yes — radiance runtime-PEFT serve support + exact config key spelling (probe list §cluster-legs 1-2). (2) Needs research: yes — public PEFT-dir artifact for the Swift spellbreaker (url/sha/size) before any staging arm is authorable. (3) Ruling needed: reuse radiance-swift-tp2 (real TP2 lane exists, parked, held at 2.10.0) vs convert it to the fleet `models:` FORM (single pod serving base + `<base>:<adapter>`) — test_ad437_c27_form.py:197 pins the current class. (4) Ruling needed: the uncensored served-id spelling (colon entry-key vs alias knob) drives the whole D43 move-together set (litellm model: byte, cf178-H1, catalog, golden). (5) Owner legs to pre-record: 2.10.0 HOLD move, r9700 pair eviction word, /models face word, manual Argo sync (no automated policy on gpu).
next_suggested: Persist the section into the new ticket's EXPLORE.md, then commission ONE agent-research round (runtime-adapter support in radiance + the Swift PEFT artifact existence — the two blockers) BEFORE plan approval; plan should gate Initial Deployment on the cluster-leg probe set (§cluster-legs 1-3).
```
