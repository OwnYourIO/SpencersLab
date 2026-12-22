# RESEARCH.md — AD-437 gpu model fleet cleanup

## Section: glimmer identity + radiance .rad pack (research round, 2026-12-21)

### TL;DR

- "glimmer" = **Muse Glimmer**, Meta Superintelligence Lab's 30B dense agentic model (`meta-models` HF org; arch `muse_glimmer` — already vendored in this repo's `charts/llama-swap/scripts/gguf-py`).
- **One official radiance .rad pack exists: `StillDeadcode/muse-glimmer-30b-iq8r-dflash`** (v1 base, 35.66 GiB). For **Muse Glimmer 1.5** (Dec 10 release, 1M context) there are **community radiance packs only** — best-documented: Danielkgr IQ8R (34.04 GiB) and IQ4R (22.44 GiB).
- **Version fork is an owner decision**: v1 window = 131072 (no 1M → law's "otherwise" branch, 524288, which is 4× trained — extrapolation); 1.5 window = 1048576 (1M-capable → configure 1048576). The card's window law reads as if 1.5 was meant; the card never says.
- q4/q8 in the card's release names = **KV-cache dtype**, not weight quant: same pack, `kv-cache-dtype` i4r (q4) vs i8 (q8) — both dtypes already lane-precedented in this repo.
- Hard gotcha: **W7900/RDNA3 cannot serve glimmer 1.5 on Radiance ≤ 2.11.0 at any KV dtype**; and the 300Gi pack PVC is ~291 GiB full — a new 22–36 GiB pack needs a disk ruling.

### Key findings

**1. Identity — RESOLVED with high confidence.** Muse Glimmer: Meta's 30B on-device agentic model, released Aug 2026 (v1) and Dec 10 2026 (1.5); Apache-2.0; dense causal transformer + perception encoder, 52 layers, GQA 32Q/2KV heads, head_dim 128, sliding-window 2048 in 3-of-4 layers [5][7]. The repo's vendored gguf-py already carries `MODEL_ARCH.MUSE_GLIMMER = "muse-glimmer"` and its tensor mappings — llama.cpp-side support landed upstream [15].

**2. HF repos + .rad packs.**

| Pack | Repo / file | Size | Base | Notes |
|---|---|---|---|---|
| **v1 (official)** | `StillDeadcode/muse-glimmer-30b-iq8r-dflash` → `muse-glimmer-30b-iq8r-dflash.rad` | 38,292,385,792 B (35.66 GiB), lfs oid `7f1649d5…f60b` | Muse-Glimmer-30B (v1) | IQ8R trunk + merged DFlash drafter; engine ≥ 2.1.0; "quick conversion… no calibration data" [3][4] |
| **1.5 IQ8R (community)** | `Danielkgr/Muse-Glimmer-1.5-30B-IQ8R-Radiance` → `Muse-Glimmer-1.5-30B-IQ8R.rad` | 34.04 GiB | Muse-Glimmer-1.5-30B | RAD2, tested Radiance 2.10.0, TP2-exact shape; 97.67% BF16 token agreement [9] |
| **1.5 IQ4R (community)** | `Danielkgr/Muse-Glimmer-1.5-30B-IQ4R-Radiance` → `Muse-Glimmer-1.5-30B-IQ4R.rad` | 22.44 GiB | Muse-Glimmer-1.5-30B | fits ONE 32 GiB card at TP1; 91.36% token agreement [10] |
| others (weaker provenance) | gostar77 v1 iq4r-v4 / iq4r-s-v4; Tangenius 1.5 U5-DFlash2; spizzerp 1.5 r9700 (created 2026-12-21, 0 downloads); Foolian 1.5 Unbound IQ4R-V4-DFlash2; Danielkgr 1.5 Uncensored-IQ4R | — | mixed | no measurement records found for these [8] |

**No q4/q8 KV-split packs exist** — KV dtype is a runtime config byte (`kv-cache-dtype: i8` in the serving yaml [3][9]); the card's two releases are two lane entries over ONE pack.

**3. 1M-KV capability — splits on version.** v1: `max_position_embeddings: 131072` [6] → **no 1M**; the law's "otherwise" branch (524288) would be 4× the trained window (extrapolation; the chart's `RADIANCE_ROPE_SCALING` knob exists but is an owner call). 1.5: `max_position_embeddings: 1048576` [7], corroborated "handles 1M+ token contexts" [11] → **1M-capable; window law says configure 1048576**. Note: every measured community run used 262144 ctx, not 1M [9][10] — 1M is config-supported, not field-proven on this engine.

**4. TP2 claim math** (lane-header claim form: "claims 2 of the amd.com/gpu-r9700 pool, authors kv-cache-dtype <dtype>, and serves the <N>-token context" [14]):
- v1 pack, TP2, i8 KV: README claims "Two 32 GB cards"; KV pool 7.4 GiB/card drafter-on, 14.4 GiB/card with `num-speculative-tokens: 0` [3].
- 1.5 IQ8R, TP2 exact + `p2p: auto`, i8 KV, 262144 ctx, 8 slots: measured peak VRAM 26.33/26.28 GiB per card (≈5.7 GiB headroom), 48.74 tok/s pooled [9].
- 1.5 IQ4R, TP2: peak 20.57/20.52 GiB per card, 77.62 tok/s pooled [10].
- Derived (unmeasured, boot print adjudicates): at i8 KV, full-attention layers cost ≈ 6.5 KiB/token pre-sharding (13 full layers × 2 kv heads × 128 × 2(K+V) × 1 B); TP2 halves per card; sliding layers cap at the 2048 window. At 1048576 ctx that is ≈ 3.4 GiB/card per full-length session — 8 full-length sessions would need the engine's host KV tier; the `I kv:` boot line is the receipt [14].

**5. Owner-visible gotchas.**
- **Disk**: packs occupy ≈291 GiB of the 300Gi llama-swap PVC (roster D55, quoted in `2026-12-chore-radiance-tp2-containers/FINDINGS.md` §3). Adding a 22.4–35.7 GiB pack does not fit without retiring packs or an expansion ruling — owner leg.
- **RDNA3/W7900 wall**: glimmer 1.5's attention layout (32q/2kv + 2048 sliding) has no RDNA3 kernel on Radiance ≤ 2.11.0 at ANY KV dtype; PRs #1442/#1443 pending merge (2026-12-20). Glimmer lanes must claim the `amd.com/gpu-r9700` pool only until that lands [10].
- **Boot-print adjudication**: repo law — the boot print is the receipt for every sizing row (kv pool, pinned host, M); first-boot prints feed owner re-pin legs (`guaranteedMemoryGi` precedent) [14].
- **"8-bit KV is faster" is UNVERIFIED**: no source found claims i8 KV beats i4r on speed; repo precedent only prices memory (i4r 3.48 KiB/token vs i8 13.91 KiB/token [14]). The card's comparison pair is itself the test — fine, but the plan should not bake the claim in as fact.
- **i4r KV on glimmer's layout is untested** in every source found (all community runs used i8); engine vocabulary includes i4r/i6r [13] and the repo lanes it on qwen packs [14], but the q4 release should be treated as expected-red until its boot print.
- v1 pack fidelity is self-declared "quick conversion, no calibration" [3]; 1.5 IQ4R is 91.36% vs IQ8R 97.67% token agreement [9][10] — if quality matters, IQ8R/v1-iq8r is the closer pack.

### Contradictions and how to weigh them

- **v1 vs 1.5**: the card says only "glimmer". Weighing: the window law's 1M branch and the Dec-2026 timeframe point at 1.5; the fleet's all-StillDeadcode precedent and the only official pack point at v1. **Unresolvable from sources — owner call** (see open questions). Both branches are fully specified above so the plan can take either.
- Danielkgr's own comparison shows llama.cpp INT4-QAT on ONE card beating radiance IQ8R on two cards for pooled generation (68.25 vs 48.74 tok/s) [9] — relevant only if the owner reconsiders the engine; the card mandates radiance releases.

### Implications for the plan

- The pack ledger must record repo + file + exact byte size + lfs oid, re-grounded against the HF tree API at plan time (cf-161 practice) — the numbers above are the 2026-12-21 read.
- Window scalar follows the version ruling: 1.5 → `RADIANCE_MAX_MODEL_LEN: 1048576`; v1 → 524288 per the law, flagged as 4× extrapolation for owner confirmation.
- Two lanes, one pack each, differing only in `kv-cache-dtype` (i4r / i8); both `replicas: 0` (parked, the existing parked-lane precedent); both claim 2 of `amd.com/gpu-r9700` — **no W7900 pool claim**.
- Disk ruling is a prerequisite owner leg before either pack can stage.

### Open questions (for coord → owner)

1. **v1 or 1.5?** The card names no version; the window law's 1M branch implies 1.5, the official-pack precedent implies v1. Which base model, and if 1.5, is a community pack (Danielkgr IQ8R/IQ4R) acceptable where no StillDeadcode 1.5 pack exists?
2. Disk: retire packs / expand the 300Gi PVC before staging?
3. Is the "8-bit KV is faster" claim worth encoding as the pair's PURPOSE (compare) without asserting it as fact in lane prose?

### Adjacent

- `spizzerp/muse-glimmer-1.5-r9700-radiance` was created 2026-12-21 (today) with zero downloads — if the owner "heard" about a glimmer r9700 pack recently, this may be it; unvetted, no measurements.
- Muse Glimmer 1.5 GGUF ecosystem is large (unsloth 1.5M downloads) [1][15] — a non-radiance fallback exists if the RDNA3/kernel wall ever blocks the lane.

## RESEARCH rework R1 — litellm route:* 400

### TL;DR

The wire 400 is NOT a key-permission answer — in v1.114.2 its exact text exists at exactly one raise site, the request-routing tail, and its predicate is "the name is in neither the live router registry's group set nor the alias map" [S1][S2][S5]. The read-through retry that runs before the 400 leaves (DB-row lookup) means the observed 400 additionally implies **`route:coord` is absent from the DB model table too** [S1][S9]. `store_model_in_db` mode keeps config rows only via BOOT load + identity-based eviction protection — after boot, config-file rows are NEVER added, reconciles add DB rows only, and `model_list` is explicitly excluded from config persistence [S3][S6][S10][S13]. So the discriminator is the BOOT LOG ROSTER: v1.114.2 prints every config model it loaded ("Proxy initialized with Config, Set models:"), and it is agent-readable [S3][S8]. (a) is refuted by the error text; (c) is refuted by resolution mechanics; (b) survives as a boot/load family with three distinguishable sub-branches, each with a named repo-side vs owner-side fix.

### Method and evidence locations

STORM round run inside this session (no subagent fan-out available to a spawned research run; the skill's single-session fallback, file layout identical). Web via `global-searxng` + direct fetches; the decisive sources are the **exact running tag**: the v1.114.2 tree was fetched and unpacked at `/tmp/opencode/storm-runs/litellm-store-model-in-db-route-400-invalid-model-name-for/src/litellm-1.114.2/` (from `https://github.com/BerriAI/litellm/archive/refs/tags/v1.114.2.tar.gz` — the tag exists upstream; every file:line below is that tag). GitHub search API for issue/PR discovery. Repo reads: EXPLORE.md "REWORK scout" §1c carries the live-cluster facts this round reasons about (mounted ConfigMap completeness, boot-window logs, the raw-id control, D-P48 key context) and the chart files cited below.

Source ledger (all read 2026-12-22):

| id | source |
|---|---|
| S1 | v1.114.2 `litellm/proxy/route_llm_request.py` — ProxyModelNotFoundError 272–280; dispatch chain 1215–1311 (`router_model_names = registry().names(kind="group_set")` @1055; raise @1308); read-through retry 1002–1024. Blob: `https://github.com/BerriAI/litellm/blob/v1.114.2/litellm/proxy/route_llm_request.py` |
| S2 | v1.114.2 `litellm/proxy/auth/auth_checks.py` 5235–5270 — key/team/customer model-access denial = `ModelAccessDeniedProxyException`, HTTP **403**, message `"{object} not allowed to access model. This {object} can only access models={models}. Tried to access {model}"`; alias+underlying both checked (5240–5249) |
| S3 | v1.114.2 `litellm/proxy/proxy_server.py` — startup config load 1868–1903 (router built from the mounted file); boot roster print 7555–7577; `load_config` Router build 7648; 30s DB-mode reconcile scheduling 11880–11945; `save_config` 6134–6177; `_CONFIG_PERSISTED_SECTIONS=("general_settings","router_settings","litellm_settings")` + `_CONFIG_UNMANAGED_EXCLUSIONS=("environment_variables","model_list")` 5645–5646; `_delete_deployment` 7946–8029 (DB∪config keep-set, identity match); `_add_deployment` 8044–8088 (adds **DB rows only**); `_update_llm_router` 8124–8211 (boot-time DB-only router build 8157–8186; transient-DB-failure skip 8147–8154); `add_deployment` eviction docstring 8942–8958; `/model/info` 19497–19544 |
| S4 | v1.114.2 `litellm/proxy/proxy_cli.py` 2065–2088 — unrecoverable migration error prints "Database migration cannot proceed" then `sys.exit(2)` (container dies, restarts) |
| S5 | v1.114.2 `litellm/router_rust/surface/registry.py` — config-row stable id via `deployment_id` (1414–1418); `_core_is_recognized_model` = named deployments ∪ model ids ∪ **model_group_alias keys** ∪ routing groups (2286–2293). `deployment_id` itself: `litellm/router_api.py` 211–225 (sha256 over model_group + litellm_params k/v) |
| S6 | docs.litellm.ai/docs/proxy/model_management — "Database storage does not replace your config.yaml. Any models defined there keep working…"; config badge vs DB badge; config-declared `general_settings/router_settings/…` keys are FILE-owned and win over `LiteLLM_Config` DB rows (v1.103.0+); one-source-of-truth production guidance |
| S7 | docs.litellm.ai/docs/proxy/model_access — key `models` list "both hides a model from GET /v1/models and blocks calls to it"; team `models`; `/v1/models?include_metadata=true` fallback discovery |
| S8 | v1.114.2 `litellm/_logging.py` 1138+ — `print_startup_message`: plain stdout; under JSON logs it is still emitted as one INFO record "whole and unredacted" |
| S9 | v1.114.2 `litellm/proxy/common_utils/registry_read_through.py` 1–18 — registry-miss read-through fetches the missing row **from the DB** (`LiteLLM_ProxyModelTable`, `litellm/proxy/schema.prisma` 255–258) before the 400 propagates; 2s negative TTL |
| S10 | litellm#42211 (open) — 30s reconcile `_delete_deployment` evicts deployments that are in neither DB nor the re-read config; keep-guard `db_model is False` only applies when `model_list is None`; quoted loop code matches S3 8006–8028 |
| S11 | litellm#42214 (open PR, fixes S10) — documents the user-visible shape: model present at `/model/info`, vanishes after one reload, calls then answer **400 `Invalid model name passed in model=…`**; proposed keep via `model_info.managed_by` |
| S12 | litellm#60261 (open PR, dated 2026-12-21) — with STORE_MODEL_IN_DB, a config model whose params re-resolve differently at sync time is **deleted ~30s after boot**; fix = recognize config models by boot-time config-entry identity. NOT in 1.114.2 (still open) |
| S13 | litellm#45574 (open) — DB rows that fail to decrypt are **silently dropped at load** (no log, health green, `/v1/models` short, 400 "Invalid model name" for rows visible in the DB/UI); salt-key story matches S6's "never change LITELLM_SALT_KEY once models exist" |
| S14 | litellm#41280 (open PR) — dropped-at-load surfacing ("configured but failed to load" client text, `dropped_deployments` in `/model/info`); NOT in 1.114.2 → our version keeps the silent-drop shape |
| S15 | litellm#52910 (open) — `/v1/models` DISCOVERY-only bug (`all-team-models` keys omit team-scoped models while calls 200): the listing can under-report without any auth block |
| S16 | litellm#59296 (closed 2026-12-18) — v1.114.0 cost-map `-latest` aliases could override `router_settings.model_group_alias`; our `route:*`/lane names are not `-latest`-shaped; read as era-adjacency, not a cause |
| S17 | litellm#9663 + litellm#8821 (via search, 2025-era) — older versions raised the same 400 text in key-restricted situations; pinned to v1.114.2 source (S1/S2), the text is NOT the key path in our running build |
| S18 | repo: EXPLORE.md REWORK §1c (live ConfigMap contains all 77 route rows; boot-window logs incl. the 01:03Z migration crash; raw alias reaches deployment stage; zero `route:*` alias keys pre/post card; image ghcr.io/berriai/litellm:1.114.2; deployment args `--config /app/config/config.yaml`) |
| S19 | repo: git blame `services/gpu/prod/values.yaml:1316–1317` — `database.enabled: true` landed 2026-12-11 in 3aa0f7c42 (PRE-card): DB mode has been live, and route:* calls were served by pipeline runs, since ~cf-205 T1 (2026-12-14) |
| S20 | repo: `charts/litellm/` — templates dir holds only NOTES.txt/configmap/secret; `values.yaml` pod annotations (1247–1255) carry no ConfigMap **checksum annotation** → a ConfigMap-only change does NOT roll the pod; config edits reach the router only when something else restarts it |

### Key findings (mechanism, each cited)

1. **F1 — the error is a routing-tail "unknown to the serving registry" answer, not a key answer.** The observed string `'/chat/completions: Invalid model name passed in model=route:coord. Call /v1/models to view available models for your key.'` matches the single v1.114.2 production site `ProxyModelNotFoundError` (route_llm_request.py:275–280), raised at :1308 after the chain at :1226–1304 failed to route the name. Its predicate set: `route:coord ∉ registry group_set` (:1055/:1233), not a `recognized` name (:1230; recognized = groups ∪ ids ∪ model_group_alias keys ∪ routing groups, S5), no pass-through wildcard (:1236–1245), not a special endpoint type. Key-allowlist denial in this build is a **different, 403, differently-worded** exception (S2). The same-raw-id control that reaches the deployment stage resolves via the alias map at this very dispatch layer (:1230 + S5) — so the control proves the alias path AND auth are healthy while the group is absent. ⇒ **(a) refuted as the cause** (the hint text merely says "check your key's list"; in 1.114.2 the key-denial text differs — S17 shows the text is version-pinned, and v1.114.2 is what runs). ⇒ **(c) refuted**: zero route alias keys exist (S18), and the alias layer demonstrably works for its 4 keys.
2. **F2 — the 400 additionally implies the DB lacks the row.** On that 400, `route_request` retries once through `model_registry_read_through.attempt(model)` (S1 :1002–1024), which fetches the missing **DB** row and hot-loads it (S9); the 400 survives only when the lookup misses. So `route:coord` is in neither the live registry nor `LiteLLM_ProxyModelTable`.
3. **F3 — how models enter the registry in `store_model_in_db` mode (the load model that makes F1/F2 jointly possible).** (i) Config-file rows enter ONLY at boot: lifespan `load_config` builds the Router from the mounted file (S3 :1868–1903, :7543–7577, :7648). (ii) `save_config` NEVER persists `model_list` to the DB (explicit exclusion, S3 :5645–5646; the model-management UI writes rows via `/model/new`, S6). (iii) Every later reconcile (30s, S3 :11923–11945) **adds DB rows only** (S3 :8044–8088) and deletes any live deployment absent from the re-read DB∪config **id union** (S3 :7946–8029) — config rows survive eviction only by re-hashing equal ids (`deployment_id` over group+params, S5); no post-boot path ever ADDS a config row. So a config-only model is served iff it was loaded at boot AND its live-file identity keeps matching every reconcile — the exact seam S10/S12 bugs live in.
4. **F4 — the boot roster is a decisive, agent-readable discriminator.** v1.114.2 prints "LiteLLM: Proxy initialized with Config, Set models:" followed by one line per loaded config `model_name` (S3 :7555–7577), preserved even under JSON logs (S8); `ignore_invalid_deployments=True` (:7657) means a per-row build failure is a log line, not a boot abort. The CURRENT container's start block therefore directly answers "did this boot load the 77 route rows" — which is exactly what F1–F3 left open.
5. **F5 — the boot-window crash forensics are consistent but not exculpatory.** "Database migration cannot proceed … Connection refused" at 2026-12-21T01:03Z is the CLI's hard-exit path (S4) — the pod crash-looped until CNPG was up and then booted again; a running container therefore HAD a reachable DB at its start. The later "Prisma database pool is unreachable" warning is a transient-DB class: reconciles SKIP the router update on fetch failure (S3 :8147–8154 — protective, not evicting). DB mode itself predates the card (S19) and route:* served pipeline traffic pre-card (S18/S19 context) — so the pre-card hypothesis space is about the 2026-12-21 BOOT seeing/keeping the NEW rows, not about DB mode being new.
6. **F6 — silent-drop failure classes are live in 1.114.2.** DB rows that fail decryption are dropped with no log (S13; the surfacing PR S14 is NOT in 1.114.2); the reconcile-eviction class (S10) and the env-re-resolve deletion class (S12) are all open upstream bugs in the running era. Consequence for us: absence of a warning line in logs does NOT exonerate any branch; only the roster + `/model/info` + DB readout discriminate.
7. **F7 — settings ownership protects the alias/fallback maps (file-owned).** With v1.103.0+ semantics, `router_settings` keys DECLARED in config.yaml (ours are mounted from the file) win over DB `LiteLLM_Config` rows (S6) — the 4-key alias map and the fallback map are file-owned; no DB shadow of them can mis-serve the control (it demonstrably doesn't). This is why (c) stays dead even as a contributing story.
8. **F8 — repo-side hygiene fact that feeds the fix decision: no restart trigger on config change.** The chart renders the ConfigMap but the pod template carries no checksum annotation (S20), so ArgoCD applying a new litellm-config does NOT restart the proxy; combined with F3(i) (config rows load only at boot), ANY config-file-only model change is silently inert until something else rolls the pod. This is a standing GitOps bug class this card's failure walked into regardless of which sub-branch the probes select.

### The discriminator (settles (a)/(b)/(c))

One signal, two readers:
- **Boot roster** (F4, agent-readable): lists the groups THIS boot loaded from the mounted file.
- **`/model/info` + DB roster** (owner-readable): what the registry holds NOW and what the DB holds.
With the 400 text itself already excluding (a) (F1) and the working raw-id control excluding (c) (F1/F7), the probe pair only distinguishes the (b) sub-branches: never-loaded-at-boot (B-boot) vs loaded-then-gone (B-evict) vs boot-never-read-the-file (B-stale-boot).

### Decision tree — executable READ-ONLY from the repo (the rework alias chunk runs the agent legs; owner legs are one-shot each)

```
P1 (agent, readonly-gpu-kubernetes — current gpu-litellm container's start block):
   logs, grep "Proxy initialized with Config" block; count "route:" lines;
   also grep: "failed to decrypt", "RouterConfigError", "Skipping"/"invalid deployment"
   warnings in the start block; and pod startTime vs ConfigMap litellm-config
   last-applied time (freshness pair; S20 says a CM update alone never rolls the pod)

   ├─ roster lists route:coord (routes WERE loaded at boot)
   │    → routes present NOW in /model/info (P2)?
   │        ├─ YES  → branch A residual (visibility, not registry): check P3/P4
   │        │        (key models list + team models); fix = owner /key/update (see table)
   │        └─ NO   → branch B-EVICT: a post-boot reconcile removed them.
   │                 Read P5 (DB roster). Fix path: restore = rollout restart
   │                 (owner-side) — and check S12/S10 open-bug exposure;
   │                 permanent = per-row model_info.id pinning OR /model/new DB
   │                 rows OR flip store_model_in_db:false (see fix table)
   ├─ roster present but WITHOUT route:* lines (boot read a file lacking them,
   │    or the route rows were rejected per-row at build — F8+F4)
   │    ├─ pod startTime PREDATES the current ConfigMap apply
   │    │        → branch B-STALE-BOOT: the running pod never booted with the
   │    │          card config. Fix = restart (owner, one kubectl); permanent =
   │    │          chart checksum annotation (repo, S20 gap) — a plain ArgoCD
   │    │          sync-then-restart lands it
   │    └─ pod booted AFTER the apply
   │             → branch B-INVALID-AT-LOAD: per-row warnings name the offender;
   │               a clean render with no route rows and no warnings → build
   │               silently skipped them (ignore_invalid_deployments, S3 :7657).
   │               Fix = repo-side values shape per the warning text; validate
   │               locally with P0 before re-applying
   └─ NO "Set models" block at all (config-router never built; router came from
      DB only — S3 :8157–8186 boot path)
         → branch B-DB-ONLY: P5 decides what the DB holds (lanes-only explains
           the control exactly). Fix = owner-side seed route rows via /model/new
           (hot, ~30s across replicas, S9) or repo-side flip store_model_in_db:false

P2 (owner, master key, ONE call):
   curl -s https://ai-router.spencerslab.com/model/info \
     -H "Authorization: Bearer $LITELLM_MASTER_KEY" |
   jq '{n:(.data|length),
        routes:(.data|map(select(.model_name|startswith("route:")))|length),
        lanes:(.data|map(select(.model_name|startswith("lane:")))|length),
        coord:(.data|map(.model_name)|index("route:coord"))!=null}'
   # registry truth NOW (per-replica: run twice, pods can differ — S13's
   # created_at-order note; note any per-replica difference in the RESULT)

P3 (owner, master key): curl -s .../key/info -H "…$LITELLM_MASTER_KEY" |
   jq '.keys[] | {alias, models: (.info.models // .models)}' | head
   # one affected service-account key's allow-list; expect ["*"]-equivalent or
   # route-containing lists (F1 says it is NOT the raiser; this closes (a) formally)

P4 (agent-or-owner with the WORKLOAD key — cheap, in-repo reach via the
   gpu-ai key env): curl -s https://ai-router.spencerslab.com/v1/models \
   -H "Authorization: Bearer $GPU_AI_API_KEY" | jq '[.data[].id] | length'
   # CAUTION S15: this listing can under-report while calls still work —
   # use it only as the P2-delta check, never as the auth verdict

P5 (owner, DB reach): psql "$DATABASE_URL" -c
   'SELECT model_name, left(litellm_params::text,60), created_at
      FROM "LiteLLM_ProxyModelTable" ORDER BY created_at, model_id;'
   # rows present? route names? lane names? (table+columns: S9/schema.prisma)

P0 (optional, fully offline approximation the chunk CAN run in a venv):
   python -m venv /tmp/l42 && /tmp/l42/bin/pip -q install 'litellm[proxy]==1.114.2'
   helm template charts/litellm … > /tmp/rendered-config.yaml (or reuse the scout's
   ConfigMap extract); then Router(model_list=<rendered rows>,
   ignore_invalid_deployments=True).get_model_names() and diff vs the 77.
   Approximation ONLY (no rust-core parity guarantee for build-time validation);
   P1/P2 are the authority.
```

Interlock with EXPLORE §1c facts already true: routes absent from registry AND DB (F2) with the ConfigMap complete (S18) means exactly one of {B-boot, B-stale-boot, B-invalid-at-load, B-evict, B-db-only} holds — all five are read apart by P1 + P2 + P5. Nothing else in the branch space can produce the observed text pair (route 400 @1308 + raw-id reaching deployment via :1230).

### Fix table (branch → repo-side vs owner-side)

| branch | repo-side fix (GitOps, this ticket) | owner-side (one-shot, agent-unreachable) |
|---|---|---|
| A — key allow-list (residual; P1-routes-present + P2-present + calls still refused) | none (keys are DB objects); mint-script policy note: D-P48 keys must carry `models: ["*"]` or the route set (AGENTS.md gpu-ai entry; S7) | `POST /key/update {"key":"<tok>","models":["*"]}` per affected service key (docs virtual_keys; endpoint live in 1.114.2 — `litellm/proxy/auth/route_checks.py:972`, `litellm/proxy/client/keys.py:266`) |
| B-STALE-BOOT — pod predates current ConfigMap (S20 no restart trigger) | add ConfigMap **checksum annotation** to charts/litellm pod template so every future config roll restarts — the durable GitOps fix for F8 | `kubectl rollout restart deployment/gpu-litellm` (in gpu cluster, ns default) |
| B-INVALID-AT-LOAD — boot warnings reject route rows | fix the offending row bytes in `charts/litellm/values.yaml` (owner ruling-45 surface; P0 lets the chunk prove acceptance locally before ArgoCD applies) | none |
| B-EVICT — loaded then reconcile-removed (S10/S12 class; our params are static so expected only via a non-obvious identity break) | pin per-row `model_info.id` on all 77 route rows (identity-stable across param edits; note it dissolves the two-anchor sharing for model_info — chart + golden-test work); and/or flip the source of truth (below) | restore-now: `kubectl rollout restart` (boot re-loads config rows); if recurrence, keep `model_info.db_model=False` deployments out of scope of the open S10/S12 bugs |
| B-DB-ONLY (no Set-models block; registry = DB rows; S3 :8157) | choose ONE truth per S6: **(t1)** `services/gpu/prod/values.yaml` `database.enabled:false` — file owns models again (keys/spend unaffected — they live in DB regardless); or **(t2)** keep DB mode and let the repo's rows be seeded into the DB via the owner's /model/new once | seed: 77 `POST /model/new` payloads generated from the rendered rows (chunk can emit the script as an artifact; encrypted params land DB-side per S6); live in ≤30s incl. via the S9 read-through |
| C — model_group_alias interaction | REFUTED as cause (F1/F7). Emergency-only vector: add `route:x→lane:y` alias keys — safe to coexist (registered group shadows the alias, S5 recognition order) but DROPS the per-row `reasoning_effort`/`extra_body.priority` bytes — do not ship as the fix | — |

### Contradictions and how to weigh them

- **Docs vs wire**: S6 promises config models "keep working" alongside DB — the wire says otherwise (S18). The docs describe the steady state whose two hinges are F3's boot-load and identity-protection; source-reading (S1–S12) shows every hinge can silently fail in 1.114.2. Weight: source + probes over the doc; do NOT let the doc text talk anyone out of running P1.
- **"for your key" wording vs F1**: the error hint invites the (a) reading and older versions DID raise this text from the key path (S17) — superseded in our running build by the 403 `ModelAccessDenied` text (S2). Version-pinned source wins over both the hint phrasing and decade-old issues.
- **`/v1/models` under-reporting**: S15 proves the listing can be short while calls succeed; S7 says a key `models` list both hides AND blocks. Read P4 only as a delta against P2, never alone.
- **Migration-crash story vs F5**: the 01:03Z crash suggests "boot broke" — but the crash class EXITS (S4), so the live container is a later full boot; a failed-DB transient then degrades to skip-protective (S3 :8147–8154), not evicting. Weight the crash as context, not as the mechanism.

### Implications for the plan (replan / alias chunk)

1. Owner ruling 45 ("the alias surface is wrongly defined… restore so every route:* answers") is **wire-consistent**: at the registry, route answers are missing; the fix must change what a BOOT loads or what the DB holds (F3), not bytes the file already has. The chunk must NOT conclude from the ConfigMap's completeness that litellm "has" the routes.
2. The chunk's first action is P1 (+ the startTime-vs-ConfigMap freshness pair) — it is read-only, in granted reach, and alone picks the branch in most runs. Only if P1 is ambiguous do the owner legs (P2/P3/P5) need batching into the run's single owner-asks round.
3. Whatever branch wins, ship the **checksum-annotation fix** (F8/S20) in this ticket: it is the class-level GitOps repair (a config-only change is otherwise inert), it's chart-side, and it cannot regress current behavior.
4. The store_model_in_db half-state (model_list pinned in the file that also declares the flag, S6 "choose one source of truth") is the standing hazard; the replan should make the repo's choice explicit — recommended default **t1** (file owns models; DB keeps keys/spend) UNLESS the owner already maintains UI-side model rows the file must not shadow (P5 answers this before the choice is made).
5. Do not add route alias keys as a "quick restore" — it is observably safe but functionally lossy (tier/effort bytes) and papers over which hinge broke; keep it only as the table's emergency row.

### Open questions (coord → probes/owner)

1. P1 outcome (which boot branch) — the chunk/owner settles it; this round cannot reach the gpu cluster (readonly-gpu-kubernetes is not in this session's grant).
2. P5: does the DB hold ANY model rows, and what era are they (lane rows? stale pre-cf-205 names)? Affects whether t1 (flip) silently strands operator-precious DB rows — S6 says config wins over UI on declared settings, and with `store_model_in_db:false` DB model rows stop being served (F3) — the owner must confirm nothing valuable lives only in the DB before t1.
3. If B-INVALID-AT-LOAD: the exact per-row warning text decides the values edit — the chunk must quote it into the plan, not guess a shape (P0's local approximation helps but is not the authority).
4. Mint-script posture for D-P48 keys (S7): was the owed mint issued with `models:["*"]`? (P3 readout; cosmetic for THIS failure per F1, but the ticket's key-class record should say so.)

### Reliability notes (self-review)

- Per-finding confidence: F1 9/10 (single-site text match + control-pass observed on our exact tag; 1 pt off: we did not enumerate EVERY HTTPException-mapping wrapper between the raise and the wire, though the 400 text shape is verbatim); F2 8/10 (read-through retry verbatim in source; TTL/budget windows could in principle mask a DB-present row on some calls — five-plus repeats at 00:44–01:00Z make that unlikely); F3 9/10 (all four load/protect/add paths read directly on the tag); F4 9/10 (code read, roster print confirmed in _logging too); F5 8/10 (CLI exit path is source, "boot after DB up" inferred from Running + restart count); F6 8/10 (upstream reports on adjacent versions; the open PRs confirm unfixed at the era tip); F7 8/10 (docs-pinned v1.103.0+ + repo declares the keys in the mounted file); F8 9/10 (direct grep of the chart, S20).
- Weakest claim: F2's "DB also lacks route:coord" — verification is exactly P5 (owner) / a `/model/info` DB-badge readout (P2).
- Over-weighted perspective: none badly; the storage-semantics lens carried most evidence because the question itself is load-semantics. A sixth angle — the **rust-core build path** (deployment construction may differ there; P0's caveat) — could refine B-INVALID-AT-LOAD's exact warning text but could not change the discriminator.
- Sources are all read this round; the v1.114.2 tree at `/tmp/opencode/storm-runs/.../src/litellm-1.114.2/` is kept for audit (session temp, not the repo).