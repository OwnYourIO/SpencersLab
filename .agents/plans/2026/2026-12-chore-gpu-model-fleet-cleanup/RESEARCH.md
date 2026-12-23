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

## RESEARCH rework R2 — glimmer 1.5: how to RUN it

Owner ruling driving this round (2026-12-21): "You missed the point on deploying glimmer 1.5. IT IS SUPPORTED. Research how to run it." — the run-1 section's park-everything framing is corrected below. Everything here was re-verified 2026-12-21 against live sources; `[R#]` keys cite this round's ledger.

### TL;DR

- **Glimmer 1.5 RUNS TODAY on the lab's current engine pin (2.11.0) on the two-card r9700 pool** — the IQ8R pack was measured end-to-end on Radiance **2.10.0**, 2× R9700, TP2 [R11], and another r9700 owner reports stock **2.11.0 serving it with the Danielkgr IQ4R file** [R13]. The q8 lane needs NO engine bump to boot: fill the lfsSha, replicas 1, and the chart's fetch FORM stages the pack itself.
- The RDNA3 wall was real but is **resolved**: PR #1442/#1443 were **manually merged** (closed 2026-12-20 with "Closing this PR since it is being manually merged" [R1][R2]) and **shipped in radiance v2.12.0, released 2026-12-21T20:14Z** [R3][R9]. The glimmer-1.5 h128/gqa16 window + decode/prefill rows are verifiably in the release patch, in bf16 and int8 cache forms [R4].
- **2.12.0 is the glimmer 1.5 release**: it adds the 1.5 template/chat-channel/compressed-video fixes, the museglimmer **rotated-KV TP2** support ("replicated KV span for rotated TP") the q4 (i4r) lane needs, the official `museglimmer-1.5-30b-iq8r.recipe` with the DFlash2 drafter, gqa16 chained rows for RDNA4, and the RDNA3 lattice [R4][R5].
- Pack facts are final: both Danielkgr repos are live (302→CDN), oids **re-grounded against the HF tree API this round and byte-identical to C06's recorded ones** — IQ8R `1dcb04ba…` 36,547,170,304 B, IQ4R `ab4b0d5d…` 24,096,296,960 B [R11][R12]. StillDeadcode has published **no official 1.5 pack** (only v1's) [R15].
- Drafter: the pack's DFlash2 is **served** (engine default `num-speculative-tokens: auto` = container drafter; both measurement runs used 15 [R7][R11][R12]) — C06's authored `0` disables it and diverges from the measured shape. Remaining gates are the two owner legs only: the Q2 PVC-space word and the engine-bump lane (fleet renovate vs per-lane override — the swift-tp2 precedent makes the per-lane form in-repo today [R18]).

### Method and evidence locations

STORM round, single-session fallback (spawned run, no subagent fan-out). The run-1 section had cited the wall to the Danielkgr card's own caveat; re-checking the engine's CURRENT state needed the right forge first: the engine repo is **`https://codeberg.org/StillDeadcode/radiance`** (Codeberg, not GitHub — found at `services/monitoring/prod/values.yaml:713`; GitHub API probes 404/block, recorded in friction). Reads used: Codeberg API (PR state, comments, tags, compare, commit patch), the v2.12.0 release patch unpacked at `/tmp/opencode/r212.patch` (31.5 MB, 461 files — kept for audit, session temp), raw source at tag `v2.12.0` (`core/rad_core.h`, `docs/GUIDE.md`, `docs/TP3.md`), Docker Hub tags API + registry manifest read, HF tree/model API + raw model cards + `results.json`, repo bytes on this branch (`services/gpu/prod/values.yaml`, `charts/radiance/values.yaml`, `charts/litellm/values.yaml`, `charts/radiance/tests/test_ad437_c06_glimmer.py`), and a live gpu-cluster read of the radiance Deployments.

Source ledger (all read 2026-12-21):

| id | source |
|---|---|
| R1 | Codeberg PR stilldeadcode/radiance#1442 — "libr3d: libhalo's window lattice: plain, qrow, tree, ahead, anchor and sink rows"; state closed, `merged=false`, `merge_timestamp=null`; ISSUE COMMENT 2026-12-20T18:22:27+01:00: "Closing this PR since it is being manually merged." Body: 92 rows incl. `attn_window_*` head_dim 128/256/512 gqa 1–16, "each in a bf16 and an int8 cache form"; tested on 7900 XTX (gfx1100) atop 2.11.0. `https://codeberg.org/api/v1/repos/StillDeadcode/radiance/pulls/1442` (+ `/issues/1442/comments`) |
| R2 | Codeberg PR #1443 — "libr3d: the h256 4-token-page attention lattice, its gated companions, and the h128 gqa 7/16 pairs"; same closure comment (18:23:38+01:00); adds `attn_{decode,prefill}_h128_gqa{7,16}_*` bf16/int8 |
| R3 | radiance tags API: `v2.12.0` head, then v2.11.0/v2.10.1/…; compare v2.11.0…v2.12.0 = one squash release commit `45bdf760b` (2026-12-21T20:45:37+01:00, "Radiance 2.12.0") |
| R4 | v2.12.0 release patch (fetched via `https://codeberg.org/StillDeadcode/radiance/commit/45bdf760b.patch`) — verified contents: `data/recipes/museglimmer-1.5-30b-iq8r.recipe` NEW ("Muse Glimmer 1.5 30B with DFlash2 assistant … --max-spec 15 … -o muse-glimmer-1.5-30b-iq8r-df2.rad"); `arch/museglimmer/museglimmer.cpp` ±612, `rad_block_museglimmer_vision.h` ±142 (1.5 `video_compression_ratio: 4`, `use_ij_pos_encoding`), `tests/museglimmer_test.cpp` ±595; new r3d rows `r3d_rad_attn_decode/prefill_h128_gqa16_bf16/_i8`, `r3dh_rad_attn_window_h128_gqa16_bf16/_i8` (+110 lattice hits); `libr4d/r4d_attn_paged_h128_gqa16.hip` touched; comment "When the even TP share of n_ff cuts IQ8R's 256-column group (e.g. Muse Glimmer 1.5's 19968 …)"; verify-width comment naming "Muse Glimmer 1.5"; Dockerfile `GPU_TARGETS="gfx1201;gfx12-generic;gfx11-generic;gfx1150;gfx1151;gfx1152"` (gfx1201 present already at 2.11.0 — the diff's minus-line) |
| R5 | v2.12.0 NOTICE diff (in R4) — credits: Kezi "Muse Glimmer 1.5 template, chat channel routing, compressed video, and gqa16 verify support"; AustinM731 "museglimmer block-aligned uneven FFN split and **replicated KV span for rotated TP**"; xominous "libr4d gqa16 chained paged attention rows, and Muse Glimmer 1.5 30B IQ8R recipe"; eniga "plain bf16 linears beside a rotated IQ8R/IQR trunk in museglimmer"; neuromanMD "1.5 fenced ATEM quotation guard"; HeroYun/entry "museglimmer chained launches"; elestril "comprehensive libr3d RDNA3 kernel expansion (…window/h256-bs4 attention…)" |
| R6 | v2.12.0 `core/rad_core.h` (raw at tag) — `int p2p = RAD_P2P_AUTO; /* --p2p auto|on|off */` at :1091; enum RAD_P2P_AUTO=0 at :1051. The measured config's `p2p: auto` IS the engine default |
| R7 | v2.12.0 `docs/GUIDE.md` (raw at tag, /tmp/opencode/guide212.md) — model keys table: `tp-wire` default **exact** (:131); `num-speculative-tokens` default **auto** ("0 disables drafter; auto uses container's drafter"); Speculative Decoding note "Containers with bundled DFlash2, MTP, DSpark or LiliCorr drafters activate automatically"; KV note "i8 halves KV VRAM … i6r and i4r (rotated 6-bit/4-bit) compress further for very long contexts"; admission is throughput-first by default |
| R8 | v2.12.0 `docs/ARCHITECTURES.md` (R4 diff) — `arch/museglimmer` row: "Meta Muse Glimmer 30B (BF16, W4A8, IQ8R, IQR-V4), windowed ViT + video, DFlash2"; Flint row gained "On two R9700s at tp: 2 set num-speculative-tokens: 3" (drafter-depth is per-model measured, glimmer's measured depth is 15) |
| R9 | Docker Hub tags API `hub.docker.com/v2/repositories/stilldeadcode/radiance/tags` — **2.12.0 published 2026-12-21T20:14:49Z; `latest` moved with it**; 2.11.0 = 2026-12-19T14:44Z |
| R10 | Docker registry v2 manifest read (auth token + Accept index) — `stilldeadcode/radiance:2.12.0` is **single-platform**: tag resolves straight to the amd64 OCI image manifest `sha256:492916619739d14bfa5fb972c5e6a87f0d8e0637e65044f7b3daf2873d4460e8`, layer 517,790,285 B (same shape as the 2.10.0 lane-pin note in R18; no manifest-list wrapper) |
| R11 | HF `Danielkgr/Muse-Glimmer-1.5-30B-IQ8R-Radiance` — tree API (file `Muse-Glimmer-1.5-30B-IQ8R.rad`, 36,547,170,304 B, lfs oid `1dcb04ba0680497be7d375e76ef7cd98fe1340496ced504318a0522866307c48`; resolve HEAD 302→CDN); README model card: tested server "Radiance 2.10.0", YAML entry `tp: 2, tp-wire: exact, p2p: auto, max-model-len: 262144, max-num-seqs: 8, max-num-batched-tokens: 2048, kv-cache-dtype: i8, num-speculative-tokens: 15, prefix-cache-mib: 4096, checkpoint-slots: 32, mm-max-patches: 16384, temp 1.0/top-p 0.95/top-k 64, default/max-tokens-cap 16384`, "256 MiB GPU headroom", "settings target two 32 GiB cards"; results.json: `"engine": "Radiance 2.10.0", "gpu": "2 x AMD Radeon AI PRO R9700 32 GiB"`, peak 26.33/26.28 GiB, 48.74 tok/s pooled, draft accepted 28.63% of 3510, 94,901-token session solved, 254,305-token retrieval passed |
| R12 | HF `Danielkgr/Muse-Glimmer-1.5-30B-IQ4R-Radiance` — tree API (`Muse-Glimmer-1.5-30B-IQ4R.rad`, 24,096,296,960 B, oid `ab4b0d5df3a23d80851ef94325d73519c2d259b972a2940c7cf20bf5e6fb5a09`; 302 live); README: TP1 config on one 32 GiB card ("19.93 GiB weights on-card, 2.50 GiB embedding host-side, 9.82 GiB KV → 5.7 sessions at 262,144"), "**For two cards, replace tp: 1 with tp: 2, tp-wire: exact and p2p: auto**", TP2 comparison 20.57/20.52 GiB peak + 77.62 tok/s + 41.40% accepted; RDNA3 caveat verbatim: "RDNA3 cards (gfx11, such as the RX 7900 series) cannot serve this model on Radiance 2.11.0 or earlier, at any KV cache type … The maintainer took the missing kernels for merging on 20 December 2026 (#1442, #1443), so they should arrive in the next release. This file was tested on RDNA4 (gfx1201) only" |
| R13 | HF `spizzerp/muse-glimmer-1.5-r9700-radiance` README + CHANGELOG.md (2026-12-21) — "**radiance 2.11.0 serves the official model as released, with Danielkgr's IQ4R file**"; his tuned build = stock 2.11.0 + PRs #1433/#1500 + two reply-parser patches, one R9700 (32 GB, **gfx1201**); i8 KV, TP1-centric; no weights distributed (patches/recipes/results only) |
| R14 | Codeberg PRs #1433 ("museglimmer: support Muse Glimmer 1.5 template, chat channels, and compressed video") and #1500 ("museglimmer: enable chained launches") — both `state: closed, merged: false`; their NOTICE credits (Kezi template/channels/video; "museglimmer chained launches") appear in the v2.12.0 release patch [R4][R5] → same manual-merge path into 2.12.0 |
| R15 | HF models API — `author=StillDeadcode&search=glimmer` → **only `muse-glimmer-30b-iq8r-dflash` (v1, 2026-11-15)**; 2.12.0 README's Muse row still links the v1 pack + gostar77 v1 IQ4R-V4s [R4]; no official 1.5 pack as of 2026-12-21 |
| R16 | HF `magiccodingman/Muse-Glimmer-1.5-30B-INT4-QAD-IQ4R-V4` — created 2026-12-22T04:57Z; `…-DFlash2.rad` 18,516,574,208 B (17.25 GiB) + target-only 13.38 GiB; RDNA4/gfx1201 tags; TP2 "204.6 tok/s BetterBench"; config tp1.yaml (131072, i8 KV, spec 15, `draft-short-from: 3`, headroom 768); **caveat verbatim**: "These experimental RAD2 weights need the Muse architecture and packed QAD vocabulary plugins from the Radiance work described" (their vllm-radiance fork) — not evidenced on stock upstream engine; hours old, zero provenance |
| R17 | repo: `charts/radiance/values.yaml` — :503–505 pin `docker.io/stilldeadcode/radiance` tag `"2.11.0"` with renovate annotation; "This line is the image's ONLY composing site — the lane subtrees carry no per-release image [override]" as authored (:526–528); digest ledger comment still carries the **2.9.0** pair (e89e74c1/cd312e7a) — no 2.10.1/2.11.0 rider exists anywhere in the file (grep zero): the ledger is stale-by-renovate, two bumps deep; serve FORM :240–389 — REQUIRED five (MODEL_PATH/SERVED_ID/TP/MAX_MODEL_LEN/KV_CACHE_DTYPE), OPTIONAL class incl. tp-wire, max-num-batched-tokens, prefix-cache-mib, num-speculative-tokens, rope-scaling, gpu-headroom-mib; FALLBACK max-num-seqs `:-8`; renders `kv-cache-dtype: "<dtype>"` + opts under `models.<served-id>:` |
| R18 | repo: `services/gpu/prod/values.yaml` — glimmer roster entries :279–286 (`chart: radiance`, ns default, SSA-false); two subtrees :3813/:3915 as shipped (replicas 0 :3844/:3947; `lfsSha: "<PLACEHOLDER…>"` :3834/:3936; SPEC "0" :3881/:3983; window 1048576; `amd.com/gpu-r9700: "2"` both maps; grounded oids already recorded in the comments :3818/:3920); **per-lane image override precedent** :3510–3524 (`radiance-swift-tp2` containers.radiance `image: {tag: "2.10.0"}` — deliberately no renovate annotation, D2-style single-platform digest provenance comment `b2faff5c…`, 459,643,532 B); pool law :3416–3446 — "2-unit amd.com/gpu-r9700 pool", PAIR EXCLUSIVITY "exactly ONE 2/2 lane is UP at a time", "~29.30 claimable on a 32 GiB card"; every r9700 claimant (radiance-flash-tp2 :2893, radiance-swift-tp2 :3497, radiance-swift-flash-tp2 :3722, glimmer×2 :3844/:3947) is parked at replicas 0 — **the pool is currently free** |
| R19 | repo: `charts/litellm/values.yaml` — `lane:glimmer-q4-tp2-1m` / `lane:glimmer-q8-tp2-1m` rows (:500–513, api_base `http://gpu-glimmer-<key>.default.svc.cluster.local:8000/v1`, model `hosted_vllm/muse-glimmer-30b-i4r/-i8`) + the raw-id Experiment row `muse-glimmer-30b-i8` (:1195–1198) already SHIPPED with C06 — no new litellm bytes are needed to run a lane; they answer the moment the Deployment serves (parked-leg posture, D-P40) |
| R20 | repo: `charts/radiance/tests/test_ad437_c06_glimmer.py` — pins a running recipe reddens: `replicas == 0` (:78), `RADIANCE_NUM_SPECULATIVE_TOKENS == "0"` (:104), lfsSha "must stay the marked <PLACEHOLDER> hole" (:119–124); pins that STAY: r9700×2 claim (:87–89), KV/served-id/pack/TP2 (:101–103), window (:117), litellm rows (:145–147), staging-gate-comment (:134) |
| R21 | cluster: live read via `readonly-gpu-kubernetes` (default ns, 2026-12-21) — `gpu-radiance-swift-tp1` **1/1 ready on `radiance:2.11.0`** (AD-408's bump is deployed); `gpu-radiance-flash-tp1`/`-flash-tp2`/`-swift-flash-tp2` 0/0 on 2.11.0; `gpu-radiance-swift-tp2` 0/0 on 2.10.0 (the R18 override); **`gpu-glimmer-q4-tp2` / `gpu-glimmer-q8-tp2` → 404 — the releases are not yet applied to the cluster** |
| R22 | repo: git log `-L 505,505:charts/radiance/values.yaml` — 2.10.1→2.11.0 came via renovate PR #484 (no human rider); fleet-bump precedent chain cf-161 D39-A/D44/D58 (each hand-ruled with dated riders + ledger pairs) |

### Key findings, per the six questions

**1. Engine support — TODAY.** The repo's engine is Codeberg `StillDeadcode/radiance` (not GitHub — run-1's `stilldeadcode/radiance#1442` is a Codeberg PR path). **#1442/#1443 did not merge through the PR verb: they were closed 2026-12-20 as "being manually merged" [R1][R2], and their content is verifiably inside release tag `v2.12.0`** (squash commit 45bdf760b, 2026-12-21; the `r3dh_rad_attn_window_h128_gqa16_*` / `r3d_rad_attn_*_h128_gqa16_*` rows are in the release patch [R4]). `v2.12.0` is on Docker Hub as `2.12.0` since 2026-12-21T20:14:49Z, `latest` with it [R9], single-platform amd64, manifest `sha256:49291661…460e8` [R10]. The repo's pin is **2.11.0** (`charts/radiance/values.yaml:505`, renovate #484 — the AD-408 bump), and the live UP lane confirms 2.11.0 is deployed [R21]. **Is 2.11.0 sufficient?** For the q8 (i8) lane: YES — the pack was boot-measured on 2.10.0 [R11] and stock 2.11.0 serves the IQ4R file per the r9700 owner's working writeup [R13]. For the q4 (i4r) lane at TP2, 1.5-template/ATEM fidelity and any W7900 run: **2.12.0** — the rotated-KV TP2 museglimmer fix ("replicated KV span for rotated TP"), the uneven FFN split at n_ff 19968 (= TP2 9984-column shares), template/channel/video handling and gqa16 chained rows all landed there [R4][R5]. Chart caveat worth a DECISIONS line either way: the D2 digest-ledger comment in `charts/radiance/values.yaml` still describes the **2.9.0** pair — two renovate bumps never updated it [R17]; a 2.12.0 landing should re-anchor it (`2.12.0@sha256:49291661…460e8`, 517,790,285 B [R10]).

**2. The pack.** `Danielkgr/Muse-Glimmer-1.5-30B-IQ8R-Radiance` → `Muse-Glimmer-1.5-30B-IQ8R.rad`, 36,547,170,304 B, lfs oid **`1dcb04ba0680497be7d375e76ef7cd98fe1340496ced504318a0522866307c48`**; `Danielkgr/Muse-Glimmer-1.5-30B-IQ4R-Radiance` → `Muse-Glimmer-1.5-30B-IQ4R.rad`, 24,096,296,960 B, oid **`ab4b0d5df3a23d80851ef94325d73519c2d259b972a2940c7cf20bf5e6fb5a09`** [R11][R12]. Re-grounded against the HF tree API THIS round — identical to C06's comment-recorded oids, and each repo's own `results.json` `model_sha256` matches again (triple-confirmed). Both live, ungated, resolve-URLs 302→CDN. Both packs bundle the tokenizer, BF16 vision tower and the **DFlash2 assistant** (from `meta-models/Muse-Glimmer-1.5-30B-assistant`) in one RAD2 file; fidelity vs BF16: 97.67% top-1 (IQ8R) / 91.36% (IQ4R) [R11][R12]. No official StillDeadcode 1.5 pack exists — the org's only glimmer container is the v1 `muse-glimmer-30b-iq8r-dflash` [R15]; 2.12.0 ships instead the **recipe** (`museglimmer-1.5-30b-iq8r.recipe`) that produces `muse-glimmer-1.5-30b-iq8r-df2.rad` [R4]. Newer candidates: `magiccodingman/Muse-Glimmer-1.5-30B-INT4-QAD-IQ4R-V4(-DFlash2)` (17.25 GiB, TP2 204.6 tok/s claimed, RDNA4) is **hours old and requires its vllm-radiance fork's plugins** — "check that your checkout contains the required code before downloading" [R16] → not eligible for the stock image; spizzerp's repo distributes no weights (patches/results only) [R13]. **The Q1 ruling's pack mapping (q4→IQ4R, q8→IQ8R) stays: Danielkgr is the canonical, measured pair.**

**3. KV-cache dtype.** One engine key: `kv-cache-dtype`, fed by the chart's REQUIRED `RADIANCE_KV_CACHE_DTYPE` env [R17]; 2.x vocabulary bf16/i8/i6r/i4r/fp8 with GUIDE guidance "i8 halves KV VRAM with negligible quality loss; i6r/i4r (rotated) compress further for very long contexts" [R7]. Run-1's "i4r untested" is factually still true — every published glimmer 1.5 measurement (IQ8R [R11], IQ4R [R12], spizzerp [R13], magiccodingman [R16]) ran **i8 KV** — but the support question is answered: 2.12.0 adds the museglimmer rotated-TP machinery (replicated KV span) [R4][R5], the fleet already runs i4r KV on other packs/cards (rad_kv_i4r era since 2.8.0, three lanes) [R17 ledger comments], and dtype-per-card table on RDNA3 for gqa16 ships only in bf16/int8 forms [R1][R4] — i4r on gfx1100 at glimmer's geometry remains the unevidenced cell (moot for this ticket: the lanes claim r9700 only per Q ruling). The q4-vs-q8 KV pair is therefore still the FIRST measurement of its kind — boot-print adjudicated, exactly the card's experiment.

**4. TP2 claim math on the lab's pool.** Pool: the two-card `amd.com/gpu-r9700` (Radeon AI PRO R9700 32 GiB, **gfx1201 / RDNA4** — chip named in [R12][R13]; 2.11.0's image already targets gfx1201 [R4 diff context]). ~29.30 GiB claimable per card (fleet receipt [R18]). Per card at TP2 (KV splits the 2 KV heads; 13 full-attention layers × 2 kv × 128 × 2(K+V); sliding 39 layers cap at the 2048 window):

| lane | weights/card | KV/card | full-length 1M sessions in the remaining pool | measured peak @262k |
|---|---|---|---|---|
| q8 (IQ8R, i8 KV) | 17.02 GiB | 3328 B/token ≈ 3.25 GiB/session @1M | ~3 (pool ≈ 11 GiB) | **26.33/26.28 GiB** (8 slots, spec 15) [R11] |
| q4 (IQ4R, i4r KV) | 11.22 GiB | 1664 B/token split (≈1.7 GiB/session) or ~3.4 GiB if the replicated span applies | ~5–10 (pool ≈ 16.6 GiB) | **20.57/20.52 GiB** (TP2, i8 KV as measured [R12]) |

The engine gives all free card memory to the KV pool (paged, throughput-first admission) [R7][R12], so 8 slots × full 1M is an admission question, not a crash class — the `I kv:` boot line is the receipt (fleet law). **W7900: does it work now?** On 2.12.0 the merged lattice gives gfx1100 every row glimmer's layout asks for in **bf16 and int8** forms (window gqa1-16 incl. gqa16, h128 gqa16 decode/prefill; PR-tested on an RX 7900 XTX — the same gfx1100 silicon as the W7900) [R1][R2][R4]; so the q8 pair's config is kernel-covered on W7900 after the bump (end-to-end unproven there), while **i4r on W7900 at gqa16 is not covered by any merged row** — the q4 lane's r9700-only claim stays law (Q ruling [R18] and this fact agree). Replicas: the pool is 2-unit and PAIR-EXCLUSIVE [R18] — **one glimmer pod UP at a time**; the recipe is replicas 1 on one lane, receipts, scale down, ramp the other (both at 1 = the second pod sits Pending — safe but pointless).

**5. Window/rope + drafter.** 1.5's trained window IS 1048576 (`max_position_embeddings`, run-1 §3) — authored `RADIANCE_MAX_MODEL_LEN "1048576"` needs **no YaRN/rope byte** (the FORM's `RADIANCE_ROPE_SCALING` stays unused; the lane comment already states this). 2.12.0's rope-op changes (`qkv_norm_rope` gains `yarn_*`/`q_mult` options) are op-plumbing, not requirements [R4 OPS hunk]. **MTP vs DFlash2**: glimmer 1.5's drafter is **DFlash2** (Meta's `Muse-Glimmer-1.5-30B-assistant`), merged INTO the pack [R11][R12]; the engine serves it — default `num-speculative-tokens: auto` activates bundled drafters automatically [R7], both measured runs used 15 with 28.63%/30.95% acceptance [R11][R12], and 2.12.0 explicitly adds the 1.5 verify-width rows [R4]. The official recipe builds 1.5 as `iq8r-df2` with `--max-spec 15` [R4]. **C06's authored "0" is a choice that switches the shipped drafter OFF — diverging from every measured configuration published.** Recommendation: author **15** on both lanes (pair symmetry preserved: the lanes still differ only in pack + KV dtype), or omit the byte and let `auto` land on the container's 15 — explicit is the fleet idiom.

**6. The deploy shape — concrete diff recipe (this repo, on the -1 branch bytes).**

**Gate 0 — owner legs (the only real blockers):**
- (a) Q2 staging word — PVC space for 22.44 or 34.04 GiB (or 56.5 GiB if both packs stay). Owner: "I'll make room elsewhere" [DECISIONS Q2]; the STATE closeout still lists the "space exists" word as owed.
- (b) Engine posture — pick ONE: **(E1) fleet bump 2.11.0→2.12.0** (2.12.0 published 1 h ago [R9]; tonight's 06:17 UTC renovate pass opens the PR — merge is the owner's act; hard rule: never hand-bump [R22 chain D39-A/D44/D58]). Required for the i4r TP2 lane's engine fixes + any W7900 leg; also lands the 1.5 template/ATEM fixes fleet-wide. **(E2) per-lane image override** on the glimmer subtrees, `containers.radiance.image.tag: "2.12.0"` — the `radiance-swift-tp2` lane already ships exactly this shape (tag 2.10.0, deliberately no renovate annotation, D2-style single-platform digest provenance comment) [R18]. Keeps the fleet un-exposed to a fresh engine; needs the dated comment: tag digest `sha256:49291661…460e8`, 517,790,285 B, read 2026-12-21 via tags API + registry manifest [R10]. **(E0) q8-only boot on 2.11.0** — zero engine change: the i8 lane's tested floor is 2.10.0 [R11][R13]. Fastest possible go.

**Step 1 — `services/gpu/prod/values.yaml`, subtree `glimmer-q8-tp2:` (runnable under E0/E1/E2):**
```yaml
glimmer-q8-tp2:
  app-template:
    radianceFetch:
      # was "<PLACEHOLDER: HF tree-API grounding fill leg — …>"
      lfsSha: 1dcb04ba0680497be7d375e76ef7cd98fe1340496ced504318a0522866307c48
      # url / marker bytes unchanged
    controllers:
      radiance:
        replicas: 1                       # was 0
        containers:
          radiance:
            env:                          # add these four beside the REQUIRED five:
              - { name: RADIANCE_NUM_SPECULATIVE_TOKENS, value: "15" }   # replaces "0"
              - { name: RADIANCE_MAX_NUM_BATCHED_TOKENS, value: "2048" }
              - { name: RADIANCE_PREFIX_CACHE_MIB, value: "4096" }
              - { name: RADIANCE_GPU_HEADROOM_MIB, value: "256" }
```
Deliberate absences that MATCH the measured shape (do not add): `tp-wire` (default `exact` [R6][R7] = measured), `p2p` (default `auto` [R6] = measured), `max-num-seqs` (FORM fallback renders 8 = measured [R17]), sampler keys (default = model card's own = measured temp 1.0/top-p 0.95/top-k 64 [R17 D48 comment][R11]). `checkpoint-slots: 32` / `mm-max-patches: 16384` / `reasoning-effort-map` / `default-max-tokens` / `max-tokens-cap` have **no env channel in the FORM** — checkpoint slots are inert for this dense full+sliding layout (they fund linear-attention state), and the rest are request-side conveniences; do NOT chart-widen for them (boot print adjudicates). Memory band 40Gi/60Gi and the r9700×2 claim: unchanged.

**Step 2 — subtree `glimmer-q4-tp2:`** — same five edits with its own sha `ab4b0d5df3a23d80851ef94325d73519c2d259b972a2940c7cf20bf5e6fb5a09`; **plus it wants 2.12.0** (E1 or E2) because the rotated-KV TP2 + n_ff-19968 TP-split fixes are that release [R4][R5]. Run it second (pair exclusivity): q8 down → q4 up.

**Step 3 — the lane comes up by itself once merged:** ArgoCD creates the Deployments (they 404 on-cluster today [R21] — the re-applied main hasn't synced them yet), the chart's fetch init stages the pack on first boot (curl-resume + `sha256sum` against the filled lfsSha + `.staged-<sha>` marker — the staged file is never committed), then serve. Receipts, in order: fetch log "radiance staging: complete"; serve line "radiance serve: rendered /tmp/radiance.yaml …"; resolved-options print (names every key + source); the `I kv:` pool line; drafter-active line at depth 15; `/v1/models` answers `muse-glimmer-30b-i8` / `-i4r`; a 1-token chat probe. A refusal class is REPORTED, never guessed (boot-print law).

**Step 4 — litellm rows that follow: NONE.** C06 already shipped `lane:glimmer-q4-tp2-1m` / `lane:glimmer-q8-tp2-1m` + the Experiment raw-id row [R19]; they are inert-until-up by design. The only follow leg is the ticket's existing C10 one: the mounted config already carries the rows — the owner's one gpu-litellm restart (now rolling automatically on config changes via the C10 checksum annotation) makes `route:*`/lane names live in the registry; no glimmer-specific byte changes.

**Step 5 — test-surface re-pin (test session is sole writer, F5 law):** `test_ad437_c06_glimmer.py` arms that the flip reddens by design: replicas-0 (:78) → 1; SPEC-0 (:104) → 15; the PLACEHOLDER-hole arms (:119–124) → invert to a real-64-hex assertion equal to the card oids [R11][R12]. Arms that stay green untouched: r9700×2, no-w7900, KV/served/pack/TP2, window, litellm rows, staging-comment (wording: the gate transitions from "blocked, placeholder" to "space word received, sha filled"). If E2 lands, no radiance-suite era pin moves (the lane tag carries no renovate annotation, per the swift-tp2 precedent's own comment [R18]).

### What run-1 got wrong

1. **Mistook a same-week merge-in-flight for a standing wall.** #1442/#1443 read "pending" at run time; they closed as **manually merged** on 2026-12-20 (API `merged=false` + the maintainer's closure comment — the Gitea API never flips `merged` for manual merges) and shipped in **v2.12.0 on 2026-12-21** [R1][R2][R3][R4]. The run never asked "what lands in the NEXT tag" and never re-checked the tag ledger (v2.12.0 was already cut hours before this round's reads).
2. **Applied the W7900 caveat to the deployment as a whole.** The wall is RDNA3-only; the chosen pool is RDNA4/gfx1201 and was **already proven** on it: IQ8R TP2 measured on 2.10.0 [R11], IQ4R TP2 measured on 2.10.0 [R12], and stock 2.11.0 serving the file per the r9700 owner's writeup [R13]. "Lanes parked at replicas 0 with placeholder lfsShas" was therefore not engine-gated at all for the q8 lane.
3. **Left the grounded oids as prose instead of the fill.** C06 had already recorded both real lfs oids in the subtree comments [R18]; the run-1 output's own recommendation kept them "until the grounding fill leg" — the grounding exists (re-verified this round, triple-confirmed [R11][R12]) and the only remaining gate for the shas is the dev edit itself.
4. **Kept "i4r untested" as a hazard on the wrong axis.** No published run has used i4r KV on glimmer — still true — but the support gap that mattered was **rotated KV + TP2 + museglimmer mechanics**, and those fixes are exactly what v2.12.0 ships [R4][R5]. The q4 lane is the card's own first-measurement experiment, not a lane to fear into parking.
5. **Minor: missed the drafter fact.** Both packs bundle the DFlash2 assistant; the engine auto-serves it and every measured config runs it at 15 [R7][R11][R12]. C06's authored `0` was rationalized (Q7 symmetry) but contradicts the tested shape; symmetry survives at 15 on both lanes.

### What still stands, precisely

- **W7900 + glimmer 1.5**: still impossible on the fleet's CURRENT 2.11.0 (the caveat's "2.11.0 or earlier" clause holds [R12]). On 2.12.0 the required rows exist for **bf16/i8 KV** (PR-tested on 7900 XTX silicon [R1][R4]) — i8 on W7900 moves from "no kernel" to "covered, unproven end-to-end"; **i4r on W7900** has no evidenced row at gqa16 and stays r9700-only. The lanes claim r9700 only per the Q ruling regardless — unchanged.
- **Q2 staging gate**: the owner's PVC-space word is still owed; the fetch init downloads 22.44/34.04 GiB on first boot and the face was ~291/300 GiB [run-1 §5].
- **No official StillDeadcode 1.5 pack** — community pair confirmed, per the Q1 ruling [R15].
- **Pool exclusivity**: one 2/2 pod at a time on the 2-unit r9700 pool [R18] — the pair is sequential, not concurrent.
- Never-advance-main / no-hand-bump / test-session-writes-tests stay binding on every step above.

### Contradictions and how to weigh them

- The Codeberg API says `merged: false` on #1442/#1443 while the release patch contains their exact rows. Weight: the maintainer's closure comment + the release-patch line match [R1][R4] — manual merge, API blind spot (same shape as spizzerp's #1433/#1500 [R14]).
- Danielkgr's card says "cannot serve on 2.11.0 or earlier, at any KV cache type" — true for **RDNA3 cards**; the card's own `results.json` shows the whole measurement program ran on **RDNA4**, where 2.10.0/2.11.0 serve. Read the sentence chip-scoped, not engine-scoped [R12].
- Run-1's "i4r 3.48 vs i8 13.91 KiB/token" is **qwen geometry** (its [14]); glimmer's geometry prices differently (this round's table supersedes it for the glimmer lanes).
- magiccodingman's headline numbers (TP2 204.6 tok/s) dwarf Danielkgr's, but the file needs a fork's plugins and is hours old [R16]; the card's numbers measure a different config (131072 window). Not weighed against the ruling's chosen pair.

### Implications for the plan (the next dev chunk)

1. Ship Step-1 (+Step-2 with E1/E2) as one chunk: sha fills, replicas 1 (q8 first), four env additions, dated comments replacing the wall narrative in both subtree headers (cite: v2.12.0 release, manual merge, measured floor 2.10.0).
2. Take posture E0 for the q8 boot (zero engine motion, measured floor proven), E1/E2 for q4 — the i4r lane is the only piece that actually needs 2.12.0.
3. Order: owner "space exists" word → merge values → ArgoCD sync creates the Deployments (they 404 today [R21]) → watch the boot receipts → scale q8 down, ramp q4 → write both boot-print receipts back into the lane comments (guaranteedMemoryGi precedent) → the Experiment row finally answers.
4. Test session converges `test_ad437_c06_glimmer.py` per Step 5; no litellm byte moves.

### Open questions (coord → owner)

1. Engine posture: fleet bump (E1, tonight's renovate PR) vs per-lane override (E2) vs q8-on-2.11.0 now (E0)? (Recommendation: E0 immediate + E1 for q4 — one bump answers both.)
2. Q2 word: has the PVC space been freed? (Blocks everything; nothing in the recipe runs without it.)
3. Drafter byte: owner sign-off on 15 (measured shape) replacing C06's 0 — DECISIONS Q7's "only the KV dtype differs" survives (pack already differs per Q1), but it revisits an authored choice.

### Reliability notes (self-review)

- Confidence: release carries the merged rows 10/10 (byte-level grep of the official release patch); manual-merge status 9/10 (maintainer comment + release evidence; `merged=false` API quirk explained by pattern, cross-checked on #1433/#1500); q8-on-2.11.0 8/10 (measured floor 2.10.0 + spizzerp's live 2.11.0 report [R13]; the lab's own boot is the missing receipt); i4r-on-2.12.0 7/10 (fixes are in the release verbatim; nobody has published a glimmer i4r boot print yet — ours will be first); per-lane override legality 9/10 (shipped precedent in-file [R18]); litellm no-change 9/10 (rows on shipped bytes [R19] + R1's boot-roster mechanics; the C10 roll leg is already owned).
- Weakest claim: the claim that the `p2p`/`tp-wire` defaults make them unnecessary bytes — GUIDE names defaults for tp-wire [R7] and rad_core.h for p2p [R6], but the rendered-key scope (`p2p` as a models-scope key vs top-level) was not exercised by the suite; if the resolved-options print shows a different effective value, it is a receipt, not a surprise.
- Blind spot: 2.12.0's release patch was read from the squash diff only — commit-author attribution (who exactly merged what) is NOTICE-based; if the owner wants the merge chain itemized, the `mai` branch log is the place.
- Sources read this round; the release patch (`/tmp/opencode/r212.patch`), GUIDE (`/tmp/opencode/guide212.md`) and TP3 excerpts (`/tmp/opencode/tp3.md`) are kept in session temp for audit.

## RESEARCH rework R3 — swift-flash pack: does it exist now?

Ask (owner 2026-12-22, DECISIONS :64): the `radiance-swift-flash-tp2` lane shipped enablement-ready at replicas 0 with three placeholder fetch scalars because "no public .rad pack exists" (R4, read 2026-12-21); owner flags the lane "left incomplete". Does a public radiance .rad pack for the model exist NOW? Feeds the fill-and-enable vs remove vs stay-parked decision.

### TL;DR

- **YES — the R4 read is refuted: public .rad packs for this model have existed since 2026-10-08, including the engine maintainer's own (`StillDeadcode/swift1.5-qwen3.8-next-flash-fp8-iq4r-moe`, 113.65 GiB).** The lane's "no public .rad pack exists" placeholder text is factually wrong at fill time — keep-parked-with-placeholders is no longer a defensible state.
- Identity is pinned from repo + HF: swift-flash = **`ukisai/Swift1.5-Qwen3.8-Flash-Next`** — ukisai's Swift-1.5 finetune of Qwen3.8-Flash-Next (qwen4exp), NOT the 35B "stock Swift" behind swift-tp1/tp2 and not spellbreaker. Four distinct public .rad candidates (113.65–170.48 GiB) + a caowens189 **production 2×R9700 TP2 + yarn:2 + i8 + 524,288 boot receipt** that validates the lane's exact authored shape.
- Fill is scalar-simple (three values + comments + test re-pins), but the **disk leg (AD-401 Q8) was never lifted in-repo** (question 4: confirmed pending), the ~115 GiB file is 2× the glimmer pair against a PVC whose repo-recorded face was already ~291/300 pre-prune, and the r9700 pair is TODAY claim-occupied by glimmer-q8 (replicas 1, RQ5 ramp) — enable means a ramp-order call, not a merge.
- Consequences of RQ3 stand verified: the litellm row `lane:swift-flash-tp2-524k` is definition-only (0 rows merge `&leg-smart`, 0 refs `*mi-smart-524k`, no alias key, no gpu-ai catalog row) — removal would cost routing NOTHING; the only chain byte is its own fallback-source entry.

### Method and evidence locations

STORM round, single-session fallback (spawned run). Repo reads: the lane subtree `services/gpu/prod/values.yaml:3681–3796` + roster entry :252–267, `charts/llama-swap/values.yaml:256–310` (R4 facts + Q6 override), `charts/litellm/values.yaml` (lane row, alias map :352–358, fallback map :318), AD-401 = `2026-12-feat-gptr-embedding-lane/` (DECISIONS Q6 + Addendum C05, QUESTIONS Q6/Q7/Q8, chunks/C04.md), this ticket's DECISIONS/CARD/EXPLORE/STATE. Web: HF model/tree/raw APIs via curl in Code Mode (R2's recipe — the tree API carries full LFS oids), HEAD-liveness on all three candidate resolve URLs (302→CDN each), radiance GUIDE@v2.12.0 (the R2-kept `/tmp/opencode/guide212.md`), `global-searxng` sweep (no central pack index exists — community .rad repos are HF-only). The R4 round's own text is unrecoverable (its `/tmp/opencode/gptr-model-breakouts/` home is gone); R4-as-recorded is what the repo comments cite.

Source ledger (all read 2026-12-22):

| id | source |
|---|---|
| W1 | repo: `services/gpu/prod/values.yaml:3681–3699` — the lane header names the model: "ukisai Swift1.5-Qwen3.8-Flash-Next, the qwen4exp 180B-class post-trained sibling of qwen3.8-flash-next — R4"; TP2 R9700 pair, KV i8, trained 262,144, C05 doubled to 524,288 via `yarn:2`; "NO public .rad pack exists — every pack fact … is an owner/pack-builder leg (djeddyau shape, R4)"; memory band 110Gi/110Gi request==limit "the fn family's 180B-class lanes price it" |
| W2 | repo: `charts/llama-swap/values.yaml:256–310` — AD-401 C04 R4 facts: arch `qwen4_exp`, 512 experts/top-10, MTP head (hybrid, 1 layer), vision tower, 262,144 trained ctx, per-request reasoning_effort (HF API read 2026-12-21); GGUF rung IQ4_M by the Q6 USER OVERRIDE (R4's IQ3_S primary REFUSED); "the IQ4_M GGUF does not exist yet — the repo ships BF16 safetensors only (HF tree API read 2026-12-21)" (true of the finetune repo; the family's GGUF repo exists — W13) |
| W3 | repo: `2026-12-feat-gptr-embedding-lane/` — DECISIONS Q6 ("the flash-swift rung is IQ4_M, NOT IQ3_S… disk-arithmetic enablement gate stays and binds harder (285.90/300 GiB precondition)"); QUESTIONS Q8 "disk ruling — when does the owner rule on the 285.90/300 GiB claim? — taken: PENDING ('It's fine, continue')"; chunks/C04.md:6,12 — "the `.rad` leg deferred (no public pack; owner/pack-builder leg; disk precondition)", "IQ4_M binds the disk gate HARDER than R4's IQ3_S figure" |
| W4 | HF `StillDeadcode/swift1.5-qwen3.8-next-flash-fp8-iq4r-moe` — CREATED 2026-10-08T07:43Z (modified same day); ungated; file `swift1.5-qwen3.8-next-flash-fp8-iq4r-moe.rad` **122,013,646,848 B (113.65 GiB), lfs oid (=sha256) `a29c0d8a580a041a8620d318b1778b40bd2733b43271ce293aa4632b3ae8cf87`**; recipe `swift15-w4nl64-i8-hc8m.recipe` in-repo; README: 4-bit-codebook experts (GPTQ+CD, 1M-tok calibration on THIS finetune, Hessians from its own weights), 16 protected bf16 experts, **trunk INT8 W8A8** (E4M3 only in hc mixers/mtp-fc/ple-ngram), MTP drafter bundled (default depth 3), bf16 vision; "Context 262,144 trained"; "**This file was not measured against its own bf16 weights**" (base-model proxy KL table given, top-1 92.85% all-tokens); serve example `--tp 2 --tp-wire wht6 --max-model-len 200000 --kv-cache-dtype fp8 --placement expert_tiered --host-pool-mib 12288 --num-speculative-tokens 3 --max-num-batched-tokens 2048`, "the routed experts do not fit two 32 GB cards… host needs about 32 GB of free RAM"; build command: `rad-convert ukisai/Swift1.5-Qwen3.8-Flash-Next --tokenizer Qwen/Qwen3.8-Flash-Next/tokenizer.json --recipe swift15-w4nl64-i8-hc8m.recipe -o …rad` |
| W5 | HF `frank8465/Swift-1.5-Qwen3.8-Flash-Next-radiance2-tier-s` — created 2026-12-01; file `tier-s.rad` **126,082,142,208 B (117.42 GiB), oid `aef3b31d0050f8366cc8af3a1b6fd34efcc4602da229d8e6c341b0a141e3ccac`** (README sha256 byte-identical); GPTQ w4nl64 experts + BF16 everything else + fixed-scale fp8 n-gram + u2 draft head; engine pin `radiance:2.3.0@sha256:7d18847e…2cd7`, RDNA4/gfx1201, R9700-named; **measured KL on its OWN weights, 50,235 positions: bf16 KV mean 0.015334/top-1 97.372%, i8 KV mean 0.014393/top-1 97.619% ("i8 measured better on this corpus")**; `scripts/swift15-tier-s-serving.yaml` (measured shape: tp2, tp-wire exact, expert_tiered, host-pool-mib 110000, weights-disk-tier, max-model-len 16384, spec 0; header "2.3.0 only"); recipes + provenance/rad-info artifacts in-repo; sibling `-tier-l` (w6nl64, 146.13 GiB, oid `ac5ea4ea8438a776…ef666`, top-1 98.642%) too heavy for the PVC |
| W6 | HF `wimmmm/swift1.5-qwen3.8-flash-next-radiance` — created 2026-12-02, modified 2026-12-18; file `swift1.5-qwen3.8-flash-next-iqr-v4.rad` **123,683,876,864 B (115.19 GiB), oid `c02a01e98a6f1f498f0600f4a64e062f022d3a7555bff16be13ae55da00998f5`**; recipe in-repo: the fleet's own **IQR-V4** family (4-bit trellis experts + rotated INT8 trunk, ten protected experts, lm_head int8, **vision+MTP bundled, spec 3 configured**) adapted from the base Flash-Next recipe "without the unpublished calibration directories or trellis coordinate descent"; converted via `rad-convert` in 2.4.1; tested image `radiance:2.4.1@sha256:3101125…31f`; "at least 116 GiB for the model, plus cache and runtime space" |
| W7 | HF `caowens189/Swift-1.5-Qwen3.8-Flash-Next-GPTQ-U4W6NL-BF16PLE-Radiance-AMD-R9700` — created 2026-11-27; file `qwen4exp-swift15-u4-w6nl-bf16ple.rad` 183,054,176,256 B (170.48 GiB), oid `c34a07b55fbc9d78…0d9d`; **the production receipt for the lane's exact shape**: 2× R9700 TP2 `tp-wire: wht6`, `rope-scaling: yarn:2` + `max-model-len: 524288`, `kv-cache-dtype: i8`, `placement: expert_tiered`, `host-pool-mib: 28672`, prefix 20480, spec 3, 122 GiB host RAM; boot print: VRAM weights 22.23 GiB, host pool 15.39 GiB, 95.37 GiB BF16-PLE table MAPPED (disk), pinned 63.71 GiB, **29.33 GiB held a card**, load 66.4 s; 124.8 t/s decode on a 132,752-token cold prompt, in production as the author's primary coding model since 2026-11-26; engine 2.3.0. File size is over the PVC for this fleet — reference config, not a fill candidate |
| W8 | HF `rkcth/Swift-1.5-Qwen3.8-Flash-Next-AutoRound-Radiance` — created 2026-11-18; 121,894,895,616 B; card points its users at **`github.com/rkcth/radiance`** ("Radiance with Secondary Models" — a fork) → not eligible for the stock fleet image (the magiccodingman [R16] exclusion precedent) |
| W9 | radiance GUIDE@v2.12.0 [W16] Troubleshooting: "**Block-FP8, MXFP4 trunk, M2XFP4 and ParoQuant 1.x containers are refused by name; use IQ8R, IQR-V4, EXL3-V3, BF16 or GGUF containers**" — the accepted-class list; plus `RADIANCE_HC_QUANT_E4M3` opt-in (E4M3 hc stays opt-in on BF16 containers) |
| W10 | repo: `services/gpu/prod/values.yaml:2484–2516` (flash-tp1 subtree, twin text at :2794–2816) — the fleet's fn-family pack IS `StillDeadcode/qwen3.8-next-flash-iqr-v4` (113.32 GiB, sha `25aff8c950f4b823…`); the dated move: "**the 2.x engine REFUSED the block-FP8 trunk** this lane's transcribed array named (121,969,901,568 bytes, lfs `0af5e962…`), so the pack here is the upstream IQR-V4 replacement" + "fp8 is refused for this family on 2.x, RESEARCH §4" — i.e. the fleet refused the BASE twin of candidate W4, on-record, 2026-11-30 (cf-161 C02) |
| W11 | HF `StillDeadcode/qwen3.8-next-flash-fp8-iq4r-moe` (the base fn twin) — created 2026-10-03, 121,969,901,568 B, oid `0af5e96244e80c21ac8edca1719dae49b8a201b94a2f3994c3e24026ceaa4d20`; README's own words: "4-bit codebook experts + int8 trunk" (E4M3 only in the hc mixers) — the fleet-refused file whose card says i8 trunk; confirms the "fp8" NAME rides the repo even though the trunk is int8 (relevant to W9's refused-by-name class and to the swift1.5 twin's identical naming) |
| W12 | HF org scan `author=StillDeadcode` (59 repos) — the swift1.5 flash twin is the org's ONLY .rad for this model; no org IQR-V4 for swift1.5; org scan `author=Danielkgr` — glimmer packs + Cyber-Frost, nothing swift-flash; search sweeps `Swift1.5-Qwen3.8-Flash-Next` (60 repos: the GGUF/NVFP4/EXL3/MLX ecosystem + five radiance-bearing repos [W4][W5][W6][W7][W8]) |
| W13 | HF `ukisai/Swift1.5-Qwen3.8-Flash-Next` created 2026-09-22 (131 safetensors shards ≈335.3 GiB BF16 — the W5 card's figure), and `ukisai/Swift-1.5-Qwen3.8-Flash-Next-GGUF` created 2026-09-24 (27 rungs; **NO IQ4_M rung** — nearest 4-bit-mids: IQ4_NL, IQ4_XS, Q4_K_M/S/L) + the GSQ-RCO twin at 3.15 M downloads |
| W14 | global-searxng 4-query sweep 2026-12-22 — no central radiance pack index exists (community .rad repos surface per-HF-author; stigma604 precedent: community packs re-baking a StillDeadcode recipe verbatim are normal); unsloth/airllm docs describe Qwen3.8-Flash-Next as 125B MoE with a ~51B n-gram embedding table — R4's "180B-class" reads as the whole-parameter class (125B + PLE + heads), the 256K-context figure agrees with the 262,144 trained window [W1][W4] |
| W15 | repo current-branch reads: `charts/litellm/values.yaml` — the alias map is exactly 4 trio keys (`qwen3.8-flash-next-tp1/tp2`, `swift-qwen4-35b-tp1/tp2` → lanes; **no swift-flash key**, C20 spelling), the lane row `lane:swift-flash-tp2-524k` holds the orphan `&leg-smart`/`&mi-smart-524k` definitions (0 `<<: *leg-smart$` merges, 0 `*mi-smart-524k` refs — the 36 Smart rows merge `&leg-smart-live` on the flash-tp2 row, RQ3), the fallback map keeps `lane:swift-flash-tp2-524k: lane:swift-tp1-1m` (:318); `.opencode/opencode.jsonc` — no gpu-ai row for the lane (the five `swift-flash` hits are the gpu-llama GGUF keep-list row + Q9 comments, which the keep-list ruling keeps out of any removal); replicas census on this branch: glimmer-q8-tp2 **1**, every other r9700 pair claimant (flash-tp2, swift-tp2, swift-flash-tp2, glimmer-q4-tp2) **0**, swift-tp1 UP on the W7900 card |
| W16 | GUIDE@v2.12.0 raw at tag (codeberg, kept at `/tmp/opencode/guide212.md` since R2) — model-keys table incl. `placement`/`host-pool-mib`/`weights-disk-tier` channels; W9's refused-class line at its Troubleshooting section |

### Key findings

**1 (Q1). What "swift-flash" IS — pinned.** `ukisai/Swift1.5-Qwen3.8-Flash-Next`: ukisai's "Swift 1.5" reasoning-efficient finetune of `Qwen/Qwen3.8-Flash-Next` on the qwen4exp arch (512 routed experts/top-10, hybrid 1-layer MTP head, vision tower, per-layer-embedding/n-gram PLE table, 262,144 trained context, per-request reasoning_effort) [W1][W2][W4][W14]. It is the flash family's finetune sibling — NOT the stock `ukisai/Swift-Qwen4-35B-A3B` behind `radiance-swift-tp1/-tp2` (35B class, djeddyau IQ4R pack, roster :193) and NOT `swift-spellbreaker` (35B + attention-only edit). The lane name reads Swift1.5 × Flash-Next (renamed from flash-swift by AD-401 C05). The llama-swap keep-list `swift-flash-iq4m` is the GGUF-direct track of the SAME model — but note the keep-list premise honestly: ukisai's GGUF repo published 27 rungs since 2026-09-24 **without** an IQ4_M rung [W13], so the Q6-ruled rung remains owner-produced while the "no public GGUF at all" flavour of the R4 read is already stale.

**2 (Q2). The .rad pack exists — several, and the lane's premise is an ERRATUM.** Four public, ungated .rad containers for this exact base model live today [W12], resolve-verified 302→CDN this round: StillDeadcode's own **`swift1.5-qwen3.8-next-flash-fp8-iq4r-moe.rad`, 122,013,646,848 B, sha256 `a29c0d8a…e8cf87`**, created **2026-10-08** — 74 days BEFORE R4's 2026-12-21 read [W4]; plus wimmmm's IQR-V4 (115.19 GiB, `c02a01e9…00998f5`) [W6], frank8465's measured tier-s (117.42 GiB, `aef3b31d…1e3ccac`) [W5], caowens189's 170.48 GiB production build [W7] (and a fork-targeting AutoRound [W8]). The three scalars fill verbatim for any of the first three: modelPath `/models/radiance/<file>`, url `https://huggingface.co/<repo>/resolve/main/<file>`, lfsSha = the oid above (the marker line keeps the fleet idiom `/models/radiance/.staged-$LFS_SHA`). Why R4's sweep missed them cannot be recovered (its temp file is gone); the name-scramble (`next-flash` in every official filename vs `flash-next` everywhere else) is a plausible mechanism, recorded as speculation only. The honest statement: **the "no public .rad" text in the roster comment, lane header, both env/fetch scalars, and C04's chunk prose is refuted at every date this round could read.**
- **1M-vs-524k**: trained window 262,144 across every card [W4][W2]; no source claims 1M for this arch (256K class [W14]). The lane's 524,288 = YaRN×2 is not just config-supported — **caowens189 production-deploys exactly `yarn:2 → 524288` on `kv-cache-dtype: i8`, TP2 `wht6`, two R9700s**, with the boot print [W7]; the fleet's fn twin lanes author the same doubling [W10, flash-tp1/tp2 yarn:2 era]. Nothing for this model reaches 1048576 by any published evidence.
- **TP2 claim math vs the R9700 pair**: 113–117 GiB of weights >> 2×29.30 claimable, so experts NEVER sit card-resident — `placement: expert_tiered` + a pinned host pool is mandatory (the maintainer card: "the routed experts do not fit two 32 GB cards… host needs about 32 GB of free RAM" at `host-pool-mib 12288` — the same bytes the fleet's flash-tp2 authors as `24576` MODEL TOTAL under 2.0 semantics [W4][W10]); the published prints put card usage at ~29.3 GiB/rank with the PLE table disk-MAPPED (never RSS) [W7]. The lane's authored 110Gi/110Gi band covers the pinned tier class (the i4r-era "ram" refuses were ~76 GiB private-copy shapes — pool+prefix+store here print a ~35-45 GiB class); the boot print adjudicates (law). Engine-era: all candidates built on 2.3.0–2.4.1, the fleet pin is 2.12.0 [R2/R6] — forward-load of the IQR-V4 class is fleet-proven (the fn lanes run their IQR-V4 file across the 2.9→2.12 bumps [W10]); the fp8-named class carries the W9 refused-by-name warning and the fleet REFUSED its base twin on 2.x on 2026-11-30 [W10][W11].
- **Candidate ranking for the fill** (class-compliance > fleet-lineage > published measurement > provenance): **(1) wimmmm IQR-V4** — engine-guide-blessed class, the fleet's OWN recipe family for this base model, i8 trunk, vision+MTP bundled (the lane header's MTP/PLE facts all land), freshest build era, recipe in-repo [W6][W9][W10]; **(2) frank8465 tier-s** — the only card with a KLD gate measured on THIS finetune at BOTH bf16 and i8 KV plus provenance artifacts, but its measured config is a 16k/spec-0/disk-tier shape on a "2.3.0 only" config and w4nl64+BF16-trunk is not a named-blessed class [W5][W9]; **(3) StillDeadcode fp8-iq4r-moe** — official provenance first-glance, but the name sits in the refused-legacy neighbourhood the fleet already experienced with its base twin, its own card admits no self-weights measurement, and its example config authors fp8 KV the fleet records as refused [W4][W9][W10][W11]; **caowens189** = reference config only (170.48 GiB cannot fit this fleet's face [W7]); **rkcth** = fork-targeted, excluded [W8].

**3 (Q3). The three owner-options, priced.** **(A) Fill + stay parked (replicas 0, scalars real)** — replaces the refuted placeholder text with one of the grounded triples; preserves the D43 law (modelPath/env/scalars move together); leaves the boot to the disk leg + pool law; test legs: the C08 quoting suite's `PLACEHOLDER_LANES` census drops swift-flash (→ empty set, arm retires or folds; era 10→9), `test_ad401_rows` placeholder-lane helper era 1→0, the ad401 lane PLACEHOLDER arms invert to real-64-hex, golden/census re-pins ride the test session (F5). Cost ≈ a C15-sized fill chunk. **(B) Fill + enable** — adds: the owner disk act (~+115–117 GiB staged against the repo-recorded ~291/300 pre-prune face [run-1 §5]; the prune retired catalog families but retirement never deletes files under the DO-NOT-DELETE law — the owner's `du` on the PVC is the only live read), a ramp-order act (glimmer-q8 is replicas 1 on the pair today [W15]; the pair is claim-exclusive, PAIR EXCLUSIVITY "exactly ONE 2/2 lane is UP at a time" [R18]), and the boot-wave env set the published shapes show the MINIMAL-HONEST lane cannot boot without: at least `RADIANCE_PLACEMENT expert_tiered` + `RADIANCE_HOST_POOL_MIB` (the FORM has both channels [W16]; the lane's ABSENCES-are-contract comment is then superseded with a dated note), spec 3 per every card, ngram disk. **(C) Remove** — surfaces: roster entry + subtree (values :252–267, :3681–3796), the commented peers-hop block (:1384–1395), the litellm lane row incl. the orphan anchor defs + the fallback-map entry (charts/litellm :554–566, :318), the round-5 rider comments that name it, the radiance/litellm/llama-swap test arms and censuses (`PLACEHOLDER_LANES`, `AD401_LANE_ENGINES`, the cf178-H1 breakout literal — re-spelled `swift-flash-tp2` by the landed C20, dies with the lane as a set member), the PLACEHOLDER-count era pins, the golden renders. The llama-swap GGUF family and the CARD keep-list are NOT part of it (the card's keep-list ruling stands on its own). Routing cost is literally zero (RQ3 moved the 36 Smart rows onto flash-tp2; the row is lane-only [W15]) — the lane is now optional capacity, and the only chain byte lost is its own source-entry in the fallback map (2 lane entries would remain). **(D) Keep as-is** — ships a known-false comment; the owner already crash-looped it (curl rc=3 on the placeholder URL [DECISIONS :64]); not an option after this round.

**4 (Q4). AD-401 C05 "disk ruling Q8": NOT resolved anywhere in-repo.** The AD-401 ledger rules it PENDING ("It's fine, continue", 2026-12-20) [W3]; AD-437's CARD.yaml:31 and both lane/roster comments still recite "Q8 pending" as of 2026-12-21; the glimmer space acts (Q2 "I'll make room elsewhere", RQ5 "space exists — full ramp", 2026-12-21/22) are named against the **Q2** leg and its 22.44/34.04 GiB pair, and no owner text extends them to a ~115 GiB staging — the scales differ by 2×. Also note the Q8 figure itself (285.90/300) is the cf-255 swift-stock-pair era face: it predates the drops' retirement AND the glimmer staging that followed, so it prices neither what is on the PVC now nor what any candidate needs — the disk leg for ANY enable needs a fresh owner read regardless of which option wins.

### Contradictions and how to weigh them

- **R4 ("no public .rad", 2026-12-21) vs the HF API (created 2026-10-08, ungated, tree-listed)**: the API + three independently-built community cards win; the lane's "djeddyau shape" expectation was a guess at WHO would build the pack, not an existence proof. Weight: direct source [W4] over the recorded prose [W1][W3].
- **Official provenance [W4] vs the engine's own refused-class guide line [W9] and the fleet's 2.x refusal of its base twin [W10][W11]**: the class question outweighs the org name; both twin cards say their trunk is INT8, the fleet record and the GUIDE say the NAME-class was refused — unresolved from cards alone, hence rank-3, and "fill with the official file" should be an owner call made knowing exactly this tension.
- **frank8465's "2.3.0 only" config header vs the fleet pin 2.12.0**: read chip-scoped like R2's RDNA3 lesson — the sentence bounds the measured shape, not the container load; the RAD2 read-by-content law applies; still, tier-s measured at 16k/spec-0 so its bytes carry no big-context claim either way.
- **"the keep-list shows the model exists" (launch premise) vs the repo's own C04 text ("repo ships BF16 only")**: BOTH are half-stale — the finetune repo is BF16-only but the family GGUF repo is 27 rungs deep since September [W13]; the IQ4_M rung itself is genuinely unpublished. The decision does not ride GGUF either way; the .rad existence does the work.

### Implications for the plan (feeds the owner's fill/enable/remove call)

1. The fill scalars are ready for the dev leg the moment the owner names the pack (recommendation: the wimmmm IQR-V4 triple [W6]; the official alternative verbatim in Key findings 2). No new chart mechanism — this is exactly C15's shape plus the oid-provenance caveat the §2 ranking exists to carry. Sequencing note: round-5 C20 has LANDED (served id now `swift-flash-tp2`, litellm model strings radiance-free) and C21 will rename the release key/Service host (`radiance-swift-flash-tp2`→`swift-flash-tp2`, `gpu-radiance-*`→`gpu-*`) — the fill chunk must ride the post-C21 bytes, exactly as the glimmer fill rode its era.
2. If enable is wanted, plan the boot wave as part of it: `placement`/`host-pool-mib` bytes (pair-exclusivity-aware, inside the 110Gi band), spec 3, ngram disk, a dated supersession of the ABSENCES-are-contract comment — the minimal-honest env set was a no-pack fiction retired by this round's cards.
3. Disk is still the gate, freshly priced: ~115–117 GiB onto the shared 300Gi PVC, Q8 never lifted, the repo's face figures stale in both directions — an owner `du` + retire/expand act (the glimmer-precedent path), named as an owner leg under any option.
4. If remove wins, the cascade is real but routing-free [Key findings 3C]; the llama-swap GGUF keep-list family and the Q6 rung legs are NOT part of it.
5. Whatever wins, annotate-never-rewrite: the R4 sentences are dated history, corrected by a dated rider citing this round [W4], not erased.

### Open questions (coord → owner)

1. Which pack: class/lineage-first (wimmmm IQR-V4), measurement-first (frank8465 tier-s), or provenance-first (StillDeadcode fp8-iq4r-moe despite the refused-class tension)? The ranking and the tension are stated; the choice is the owner's ruling.
2. Disk: give the Q8 leg a fresh read — stage one of the ~115 GiB files (what retires, does the PVC expand?), or park the fill (option A) while the pair serves the glimmer ramp?
3. Purpose: post-RQ3 the lane has no route consumers — is it wanted as Smart-tier *capacity* (a future retarget), as the Swift-1.5 experiment leg the card originally named, or not at all (remove)?

### Reliability notes (self-review)

- Confidence: existence + identity of the four packs 10/10 (HF tree API + raw READMEs read directly, resolve URLs 302 live); the R4-refutation dates 10/10 for StillDeadcode (createdAt 2026-10-08T07:43Z) and ≥7/10 for the community ones (creation stamps 2026-11-18→12-02 all predate the 12-21 read; R4's method unrecoverable); lane-only/litellm census 9/10 (direct grep W15; anchor-resolved-render law aside); Q8-never-lifted 9/10 (both ledgers read through the current round; no later owner text found in-repo); expert_tiered+host-pool necessity 8/10 (every published 113+ GiB two-card shape authors it [W4][W5][W7]; nobody booted the lab's chart FORM with this pack — the boot print adjudicates).
- Weakest claim: the candidate ranking — class-compliance (IQR-V4 blessed [W9]) is sourced, but "wimmmm loads on 2.12.0" is inference from the fleet's same-class file surviving the bumps [W10], not a published boot; frank8465's w4nl64+BF16 class sits between the blessed and refused name-lists (the GUIDE names neither).
- Blind spot: the live PVC usage (only an owner `du` prices the 115 GiB landing — the repo's face numbers are era records, pre-prune AND pre-glimmer); and whether the no-calibration IQR-V4 variant [W6] measurably regresses on THIS finetune vs the GPTQ-on-own-weights builds — no card compares against another and no third measurement was found.
- Adjacent (not core): the 35B stock-Swift lane got fresh davetha/dbeddyau-adjacent radiance siblings in the same sweep (`davetha/Swift-Qwen4-35B-A3B-Radiance-IQ4R-V4-DFlash2` etc. [W12]) — not swift-flash material, but the pack ecosystem around the whole Swift family is demonstrably alive, useful context for the swift-spellbreaker GGUF and future .rad owner legs.
## RESEARCH rework R4 — KV i4r support + tier runtime redirect

Date: 2026-12-22. STORM, single-session fallback (spawned research run, no subagent fan-out). Perspectives: (1) engine-source reader — radiance v2.12.0/v2.12.1 source at tag, not docs prose; (2) LiteLLM API/source reader — pinned v1.114.2 tree + current docs; (3) repo-config reader — this branch's litellm/radiance values, chart templates, pipeline-models, coord sources, loop frontmatter. Pinned sources: Codeberg `StillDeadcode/radiance` tags `v2.12.0` (commit 45bdf760b, 2026-12-21T21:13+01:00) and `v2.12.1` (60883f88, 2026-12-22T19:29+01:00) [A1]; LiteLLM `v1.114.2` clone [B1]; repo bytes on this worktree. SearXNG was poor on all three topics (engine-noise hits); every load-bearing claim below is a pinned-source read, not a search snippet. This round **supersedes R2 §3's i4r posture**: R2 said 2.12.0 "adds the museglimmer rotated-KV TP2 support … the q4 (i4r) lane needs" [R2 R4/R5] — that credit was for the rotated-TP *FFN/KV-span* fix, not for rotated-KV *dtype* opt-in. The dtype refusal is unchanged in 2.12.0 and 2.12.1.

### A. KV i4 support in 2.12.0 for museglimmer — what's missing

**TL;DR (A):** i4r is parsed engine-wide but **permanently refused for museglimmer by design** — the plugin calls the non-opt-in helper, there is no flag/env/plugin-option that changes that, and no i4r attention kernel exists at glimmer's h128/gqa16 geometry. The q4 lane's fix is the one already on this branch: `RADIANCE_KV_CACHE_DTYPE: "i8"` (services/gpu/prod/values.yaml:3946-47, with the refusal quoted at :3939-45). Keep the IQ4R pack and the `muse-glimmer-30b-i4r` served id; only the KV dtype was wrong.

**Key findings**

1. **The refusal is a compile-time opt-in gate, not a config gate.** `arch/common/rad_arch.h:1196-1205` (`rad_kv_cache_dtype`): if `kv_dtype` is `RAD_I4R`/`RAD_I6R`, it prints exactly the owner's log line — `"radiance: --kv-cache-dtype %s: this model's attention has no rotated int%d cache; i8 is the 8-bit cache every paged attention serves"` — and returns `RAD_DT_INVALID`, which `rad_decl_kv_group` then refuses. The sibling helper `rad_kv_cache_dtype_i4r` (rad_arch.h:1207-1210) passes i4r/i6r through. The comment at :1191-1195 states the law: rotated caches "are refused here, by name, unless the plugin asks for them through `rad_kv_cache_dtype_i4r`". [A2]
2. **museglimmer does not ask.** `arch/museglimmer/museglimmer.cpp:343` calls the plain `rad_kv_cache_dtype(ctx, RAD_BF16)` — verified identical at tags v2.12.0 and v2.12.1. Only three plugins opt in: `glm5next`, `qwen4exp_fp8`, `qwen35_fp8` [A3]. No `plugin-options` key, env var, or `i4`/`i4q` spelling exists for this plugin — GUIDE v2.12.0 defines `plugin-options` as YAML-only, plugin-declared settings [A4], and the museglimmer plugin declares none for KV dtype (grep of the plugin dir: only `kv_dtype` propagation at :357,710,751,760). The parser (`core/config.cpp:417-430`) accepts only `bf16|i8|i6r|i4r|fp8` — `i4`/`i4q` would fail parsing outright. [A5]
3. **Both groups fail from one cause.** museglimmer.cpp:343-356 derives a single `kvdt` and feeds it to both `rad_decl_kv_group` calls (`kv_sliding` :350, `kv_full` :356); the `if (m.kv_win == 0 || m.kv_full == 0)` guard at :358-361 prints "a KV group failed to declare". So the log's two failures are one refusal, twice. There is **no per-group dtype override** anywhere in the chart FORM: one required env `RADIANCE_KV_CACHE_DTYPE` renders one `kv-cache-dtype` key. No `--kv-cache-dtype-list`, no fallback path in the plugin. [A6]
4. **The geometry confirms it is not a missing flag.** The rotated int4/int6 attention kernels are h256-only: `libr4d/r4d_attn_decode_h256_gqa6.hip:65,139` `static_assert(!I4R || HEAD_DIM == 256, "the rotated int4 cache's transforms are 256 wide")`, and the plugin header restricts i4r to "the same two ratios, 4-token pages" at h256. Glimmer is head_dim 128 (run-1 §1, 32Q/2KV) — no row reads an i4r group at h128. The 2.12.0 lattice additions R2 verified were `h128_gqa16` rows in **bf16 and int8 only** [R2 R4] — i4r was never in that set. [A7]
5. **What 2.12.0 actually added (so the owner's belief is not baseless, just mis-aimed):** the NOTICE diff v2.11.0→v2.12.0 credits AustinM731 with "replicated KV span for rotated TP" and the uneven FFN split at n_ff 19968 — TP2 mechanics for the rotated *trunk*, plus Kezi's 1.5 template/chat-channel/video fixes and the IQ8R recipe [R2 R5]. The `kv-cache-dtype` vocabulary (bf16/i8/i6r/i4r/fp8) and GUIDE wording ("i6r and i4r (rotated 6-bit/4-bit) compress further") pre-date this and describe the engine-wide capability, not museglimmer [A4]. The IQ4R *pack* needs no rotated KV metadata — the pack's weight quant and the KV dtype are independent (R2 §2); the declare failure is dtype-side, not pack-side.
6. **q8 works because i8 never trips the gate:** `i8` passes through `rad_kv_cache_dtype` untouched (rad_arch.h:1204) and the h128_gqa16 int8 rows ship in 2.12.0 [R2 R4]. Same code path, different dtype byte.

**Fix recipe (q4 lane, exact):** `RADIANCE_KV_CACHE_DTYPE: "i8"` — already on this branch. Do **not** try: `i4`, `i4q`, `i6r` (same helper, same refusal), any `plugin-options`/`RADIANCE_*` env, per-group overrides (none exist), or waiting for a 2.12.x bump (2.12.1 byte-identical at the call site). The only route to i4r on glimmer is an upstream plugin change (switch :343 to `rad_kv_cache_dtype_i4r` **and** add h128 rotated attention rows — a kernel project, not a config). Consequence for the plan: the q4/q8 "KV-dtype comparison pair" is now an IQ4R-vs-IQ8R *weight-quant* comparison at i8 KV only; any chunk AC or test asserting i4r KV on glimmer must be re-pinned (cf. R2 Step 5's re-pin list — add this one).

### B. Runtime tier redirect — without editing charts/litellm/values.yaml

**TL;DR (B):** The API route is real but **does not apply to this fleet's rows as shipped**: all 77 `route:*` + Fast/Smart rows are `config.yaml`-owned, and `/model/{id}/update` refuses config-based models ("Store model in DB via /model/new first" — pinned v1.114.2 source). DB-stored models *are* live-updatable, but only after a one-time migration the chart does not do. Recommendation: **config-edit-only** (anchor swap + checksum roll) for tier redirects; API/MCP wrapper only if/when a DB-migration chunk is separately ruled. A one-command `kubectl patch` of the ConfigMap is a trap: it changes no pod template, so nothing rolls.

**Key findings**

1. **DB mode is on at the gpu seat, but config rows stay file-owned.** `services/gpu/prod/values.yaml:1338-39` ships `database.enabled: true`; `charts/litellm/templates/configmap-litellm.yaml:23` then sets `general_settings.store_model_in_db: true` in the rendered ConfigMap. Docs (Model Management, updated 2026-12-21): "config models are owned by the file, so they cannot be edited or deleted from the UI; change them in the config and reload" and the source of truth table: DB = no restart, config = "Yes. Reload or restart the proxy" [B2]. Pinned source agrees: `model_management_endpoints.py:1980-1988` — if `get_db_model` misses but the router knows the model, the PATCH raises 400 "Cannot edit config-based model. Store model in DB via /model/new first." [B3]
2. **What `/model/new` would do here is duplicate, not migrate.** The shipped rows exist in `model_list` (Fast :424, Smart :440/445, lane rows, 77 route rows merging `*leg-fast`/`*leg-smart-live`). `/model/new` with the same `model_name` writes a *second*, DB-owned deployment beside the config one — the group then has two deployments (config + DB), with no source-side "take over" semantics found in the pinned tree. So the API path requires a deliberate migration sequence (create DB rows for all 89 groups, verify, then remove the `model_list` rows from the chart and roll) — a chunk of its own, not a redirect. Once migrated, updates are live: PATCH handler "Clear cache and reload models" (model_management_endpoints.py:2167), docs: "takes effect immediately for new requests" [B2][B3]. Other pods converge via the periodic `add_deployment` job every `proxy_config_reload_interval_seconds` (default 30s fallback, proxy_server.py:11899-11936) plus config-sync pubsub.
3. **No in-process config watcher.** The only hot-reload in pinned v1.114.2 is uvicorn `--reload` (dev-only, `proxy_cli.py:688-705,1495` — watches `--config` and restarts workers). The fleet chart ships the C10 `checksum/config` pod-template annotation (`charts/litellm/values.yaml:1408`, hashing `config`+`mcpServers`+`database` anchors): any chart-file config byte rolls the Deployment (maxSurge 1/maxUnavailable 0, :1413-1419). The chart's own comment (:1397-1401) records the live proof that a ConfigMap-only apply does **not** roll (volume mount, kubelet syncs in place; pod kept serving the old registry, `route:*` 400). A `kubectl patch` of the ConfigMap is therefore exactly that trap: config changes, pod does not restart, and with `store_model_in_db: true` "config rows are ingested at BOOT only" (chart comment :1398). [B4]
4. **MCP exposure: none exists, and the natural one is credential-sensitive.** `charts/hivetools` has **no** litellm MCPServer entry (grep: zero hits) — the fleet's MCP servers are ToolHive CRDs (kubernetes, postgres, etc.) plus LiteLLM's own built-in `mcp_servers:` gateway list in `charts/litellm/values.yaml:81-105` (dev_playwright/renovate/searxng/boards, wuulf pair — read-only-ish, `auth_type: none`). There is no `mcp-litellm` server and no agent-session grant that could call `/model/update`. A minimal wrapper would be a ToolHive MCPServer fronting a small proxy holding the **master key** (required: `auth/route_checks.py` / docs — `/model/new|update|delete` require `store_model_in_db` + master-key auth) — that is a new secret-custody surface (master key currently only in the litellm ExternalSecret, Bitwarden item `litellm`), a new privilege-tier decision, and it still cannot edit config-owned rows (see 1). Not a one-chunk add-on; owner-ruled custody first.
5. **Per-row effort/priority stamps do not follow the tier row.** This is the anchor law, already shipped: Fast/Smart (and the lane rows) define `&leg-fast`/`&leg-smart-live` anchors; each `route:*` row `<<:`-merges the leg core (`model`+`api_base`) and carries its **own** `reasoning_effort`/`extra_body.priority`/`model_info: *mi-fast-1m` (charts/litellm/values.yaml:493-498, 717-721). A tier retarget edits the anchor definition once and flows to all 77 routes + the vision row — the chart comment's "swap-once-at-tier" ruling — but effort/priority bytes stay per-row by design. API-side, the same holds: PATCHing one DB deployment changes only that deployment; there is no "edit anchor" operation, so an API redirect of a *tier* means 36–41 individual PATCHes (each with its own effort/priority preserved), vs one anchor edit in the chart. Group identity (`model_name`) and alias identity (`model_group_alias`, only the 4 trio renames on this branch) are untouched by either path.
6. **Branch state warning (affects B and C):** this worktree's `charts/litellm/values.yaml` contains unresolved merge-conflict markers — `HEAD` puts Smart's `&leg-smart-live` definition on `lane:glimmer-q8-tp2-1m` (glimmer-q8 backend, :651-653) while `origin/main` keeps it on `lane:flash-tp2-524k` (flash, :445-448). `pipeline-models`' dated prose (Smart rides `lane:flash-tp2-524k`) describes the `origin/main` side; HEAD is the glimmer retarget. Resolve before any redirect chunk grades "current" backends.

**Recommendation:** (1) Tier redirects stay **config-edit-only**: edit the single `&leg-fast`/`&leg-smart-live` definition site in `charts/litellm/values.yaml`, commit, ArgoCD rolls via `checksum/config` — no restart command, no API, no per-row work. (2) Defer the API/MCP route until/unless a DB-migration chunk is ruled (migrate all 89 groups via `/model/new`, drop `model_list` rows, then PATCH live). (3) Reject the `kubectl patch` ConfigMap shortcut — proven no-roll. Exact API calls, *if* migration is ever ruled: `GET /model/info` (discover `model_info.id`s) → `PATCH /model/{model_id}/update` with `{"litellm_params": {"model": "hosted_vllm/<id>", "api_base": "http://gpu-radiance-<lane>.default.svc.cluster.local:8000/v1"}}` (PATCH edits `litellm_params`+`model_info`; legacy `POST /model/update` is `litellm_params`-only [B2]); `POST /model/delete {"id": ...}` admin-only. Auth: `Authorization: Bearer $LITELLM_MASTER_KEY`.

### C. Coord → Smart mapping

**TL;DR (C):** No agent definition carries a `model:` row — deliberately (D-P5/D-P18, tests pin model-free). The coord's model is decided at **launch/spawn**: board runs use the spawn brief (reconciler's runner lane today), manual runs use the kickoff picker → `pipeline-models` Agent-types map (`route:coord`). Pointing coord at Smart means changing the **launch mapping**, not an agent file: either add a `gpu-ai/Smart` mapping for the coord base in `pipeline-models` + the `Model: coord` dropdown row in `pipeline-kickoff`, or (spawned runs) change the boards spawn contract so the spawn brief names Smart instead of inheriting the runner lane. The loop frontmatter literal stays owner-gated/report-only.

**Key findings**

1. **Agent sources: no `model:` row.** Grep of `.rulesync/subagents/agent-*.md` for `^model:|model:` returns nothing for `agent-board-coord`/`agent-variant-coord` (frontmatter is targets/name/description/opencode mode+permissions only). This is law, not omission: pipeline-models:160 "no agent definition gains a `model:` row (D-P5/D-P18; tests/cf178-model-routes R1/R7 pin the agent files model-free)". So there is no agent-file edit to make.
2. **opencode.jsonc: no `agents:` block.** The project config carries `provider.gpu-ai` (endpoint ai-router, catalog with the 77 `route:*` picks + Fast/Smart per AGENTS.md) and MCP/permissions — no per-agent `model` override. The machine-global config owns the agent fleet (AGENTS.md record). Changing a model there would be machine-local and invisible to the repo; not the repo-side lever.
3. **The decision points today:** (a) `pipeline-models` Agent types → routes map (:150): coord family → `route:coord`, whose cells ride the Fast leg (swift-tp1-1m, 41 Fast rows) after the tier swap — i.e. coord is on **Fast**, not Smart, in the current grammar. (b) Board routing: `Model: coord` dropdown → `route:coord` (pipeline-models:281). (c) **Spawned runs:** pipeline-models §Spawned runs (:228-230) — "a session the reconciler spawns runs on the **same model the reconciler itself runs on**" (spawn-scoped, owner ruling AD-194 S8), and the loop literal is pre-cascade `gpu-ai/qwen3.8-flash-next-radiance-long-context` (`.agents/loops/card-reconcile.md:5`, owner-gated, byte-frozen). So a reconciler-spawned coord currently runs the runner literal, **not** `route:coord` — the brief's value is what the boards spawn contract checks.
4. **What must change to point coord at Smart (`gpu-ai/Smart`, glimmer-q8 lane, 1048576 served):** (i) `pipeline-models`: change the coord-family row (:150) and the `route:coord` cell family backend prose to Smart — but note the grammar rows are `route:coord*` groups merging `*leg-smart-live` (one anchor flip in `charts/litellm/values.yaml` retargets all 7 coord cells at once, per B5) — or, cleaner and matching the owner's "coord pointed at Smart" wording, add an explicit coord→`gpu-ai/Smart` launch mapping in the Agent-types map / `Model: coord` dropdown row and bypass `route:coord`. (ii) The boards spawn contract (`.rulesync/skills/boards`) spawn-brief model rule: spawned coords must name Smart in the brief instead of inheriting the runner lane — otherwise (c) overrides (i) for every scheduled run. (iii) Tests that pin coord→Fast leg census (`test_c13_route_backend_census` family, litellm route census 41/36) must re-pin: moving 7 coord rows Fast→Smart makes it 34/43. (iv) `pipeline-kickoff` picker mapping if manual launches should default coord to Smart.
5. **Trade-off:** coord on Smart = glimmer-q8 backend (30B dense, DFlash2, 1M window real — HEAD's Smart definition, :440-453), depth over speed; coord on Fast = swift-qwen4-35b-tp1 (UP, 1M). The runner-lane literal in `.agents/loops/card-reconcile.md:5` is **owner-gated, report-only** for this research: changing it rotates the loopFingerprint and needs owner approval + a fresh owner ruling (pipeline-models:154, :230). Do not edit it in a chunk; if the owner wants the reconciler itself on Smart, that is a separate owner act (the spawn-brief change in 4(ii) gets coords there without touching the reconciler's own lane).

### Contradictions and how to weigh them

- **R2 vs R4 on i4r:** R2 ("2.12.0 adds rotated-KV TP2 support the q4 lane needs") vs source (museglimmer still calls the refusing helper). Source wins: the NOTICE credit was for the rotated *trunk* TP fix, and R2's own §3 admitted "no published run has used i4r KV on glimmer". R4 supersedes.
- **pipeline-models prose vs HEAD bytes on Smart backend:** dated prose says Smart rides `lane:flash-tp2-524k`; HEAD's `&leg-smart-live` definition sits on `lane:glimmer-q8-tp2-1m` (unresolved merge conflict in this worktree). Grade HEAD bytes after the conflict resolves; the prose is the pre-merge record.
- **Docs vs source on live updates:** docs say DB changes apply without restart — true only for DB-stored models; pinned source proves config-owned rows refuse PATCH. Both hold; the fleet is config-owned.

### Implications for the plan

1. **A:** re-pin any chunk/test asserting glimmer i4r KV (q4 lane is i8 KV now); the comparison pair is weight-quant-only. No engine-bump leg can fix i4r — upstream kernel work only.
2. **B:** tier redirects are anchor edits + checksum roll; do not plan an API/MCP redirect chunk unless the owner rules a DB migration first (89-group migration + conflict resolution first).
3. **C:** coord→Smart is a launch-mapping change (pipeline-models + boards spawn contract + litellm anchor/census re-pins), not an agent `model:` row; the loop literal stays owner-gated.

### Open questions

1. Owner: rule coord→Smart as (i) `route:coord*` anchor flip to `*leg-smart-live` (7 rows, census 34/43) or (ii) explicit `gpu-ai/Smart` launch mapping bypassing `route:coord`?
2. Owner: is a DB-migration of `model_list` → `/model/new` ever wanted (unlocks live API redirects), or stay config-edit-only?
3. Owner: resolve the `charts/litellm/values.yaml` merge conflict (HEAD glimmer vs origin/main flash for Smart) before grading current backends.
4. Upstream: should a follow-up card ask StillDeadcode for h128 rotated-attention rows / `rad_kv_cache_dtype_i4r` in museglimmer? (Research-only; no flag exists to wait for.)

### Reliability notes (self-review)

- Confidence: A-refusal 10/10 (byte-level source read at two tags, exact log string located); A-geometry 9/10 (h256 static_assert + h128_gqa16 int8-only lattice from R2 patch); B-config-refusal 10/10 (pinned source + docs agree); B-no-watcher 9/10 (uvicorn dev-reload only in pinned tree; chart comment records the live no-roll proof); C-decision-points 9/10 (direct greps of coord sources, opencode.jsonc, pipeline-models spawn section).
- Weakest claim: B2's "duplicate, not migrate" for `/model/new` on an existing `model_name` — inferred from the refusal text ("Store model in DB via /model/new first") + docs' "config models cannot be edited or deleted"; no live probe was run (research is read-only). If `/model/new` actually upserts-by-name and supersedes the config row, the migration cost drops — verify with one probe on a throwaway group before ruling a migration chunk.
- Blind spot: live `proxy_config_reload_interval_seconds` value on the gpu seat (not set in the litellm values read — default path 30s assumed); and whether the litellm DB currently holds any rows (first-boot convergence is recorded as done in the chart comments, but no live DB read was taken).
- Adjacent: `charts/litellm/values.yaml` on this branch carries unresolved `<<<<<<< HEAD` / `=======` / `>>>>>>> origin/main` markers in at least the Smart row and the glimmer lane host lines — a merge-in-progress, not a research artifact; flagged in B6/C for the coord, no file was touched.

## RESEARCH rework R5 — LiteLLM-native tier redirect (no YAML)

Date: 2026-12-22. STORM, single-session fallback (spawned research run, no subagent fan-out). Perspectives: (1) pinned-source reader — LiteLLM `v1.114.2` tree at `/tmp/opencode/storm-runs/litellm-store-model-in-db-route-400-invalid-model-name-for/src/litellm-1.114.2/` (still present; every file:line below is that tag, not docs prose); (2) docs reader — current `docs.litellm.ai` load-balancing / model-management / API-configuration pages (used only where they agree with, or are corrected by, the pinned source); (3) repo reader — this worktree's `charts/litellm/values.yaml`, `charts/litellm/templates/configmap-litellm.yaml`, `charts/hivetools/`, plus R1/R4 above. Owner ask: can the Fast/Smart → backend-lane redirect move out of the YAML anchors (`&leg-fast` / `&leg-smart-live`, `<<:`-merged by the 77 `route:*` rows) into LiteLLM itself, and via an MCP server? Supersedes the C24 DB-migration plan only if a cleaner mechanism exists; does not supersede the C19 anchor shape if none does.

Source ledger (all read 2026-12-22):

| id | source |
|---|---|
| P1 | v1.114.2 `litellm/litellm_core_utils/routing_common_utils.py:198-219` — `resolve_model_group_alias`: single `Mapping.get(model)`, one entry, string or `{model, hidden}` item form; no recursion, no params |
| P2 | v1.114.2 `litellm/types/router.py:1314-1317` — `RouterModelGroupAliasItem(TypedDict)`: exactly `model: str` + `hidden: bool` ("don't return on `.get_model_list`") |
| P3 | v1.114.2 `litellm/proxy/auth/auth_checks.py:676-685` + `litellm/proxy/proxy_server.py:12786-12810` — router resolves an alias "exactly once"; a group that is itself an alias key would follow a second hop "the router never takes" |
| P4 | v1.114.2 `litellm/proxy/auth/user_api_key_auth.py:422-466`, `litellm/proxy/common_request_processing.py:1338-1365` — per-key/team `router_settings.model_group_alias` (hierarchical, Key > Team) rewrites the request before auth; target authorized in its own right |
| P5 | v1.114.2 `litellm/proxy/management_endpoints/model_management_endpoints.py:1924-1988` — `PATCH /model/{model_id}/update` (`patch_model`): refuses when `store_model_in_db` is off, 404s unknown ids, and 400s config-owned rows with "Cannot edit config-based model. Store model in DB via /model/new first."; `PatchModelRequest` (P6) + `clear_cache()` :4319-4375 reloads DB models only, preserving config models |
| P6 | v1.114.2 `litellm/types/proxy/management_endpoints/model_management_endpoints.py:12-36` — `PatchModelRequest(updateDeployment)`: partial `litellm_params` overlay (`exclude_unset`), `litellm_params_to_remove` (required `model` key cannot be removed), plus `model_name` / `model_info` / `blocked` |
| P7 | v1.114.2 `model_management_endpoints.py:3398-3600, 2381-2424` — `POST /model/new` (`add_new_model`) → `add_model_to_db` → Prisma `table.create(data=...)`: **create-only, no upsert-by-name**; a duplicate `model_info.id` is a PK collision, a fresh id beside a config row of the same `model_name` is a second deployment, not a takeover |
| P8 | v1.114.2 `litellm/integrations/custom_logger.py:334-344, 471-485` — `async_pre_call_deployment_hook` (after a deployment is selected, too late to redirect a group) vs `async_pre_call_hook` (may return a modified request dict); callbacks load as local module imports via `litellm_settings.callbacks` (`proxy_server.py:5950-5958` DB-overlay loader; `_configured_db_callbacks` reads string entries only) |
| P9 | v1.114.2 `litellm/types/router.py:174-176, 240-242` — `fallbacks` / `context_window_fallbacks` / `content_policy_fallbacks`: error-triggered only; `routing_groups` are config-declared unions of groups. No "redirect" / "model redirect" setting exists in `router_settings` (grep of the pinned tree: `model_group_alias` is the only name→name map) |
| P10 | repo: `charts/litellm/templates/configmap-litellm.yaml:17-23` — when `database.enabled` is on, the template forces `general_settings.store_model_in_db: true` (the `false` at `charts/litellm/values.yaml:164` is the gate-off default only); `charts/litellm/values.yaml:169-171` — `litellm_settings.callbacks: [prometheus]` only; `charts/litellm/values.yaml:334+` — `router_settings.model_group_alias` holds only the 4 trio renames; `:405` `&leg-fast` on Fast, `:616` `&leg-smart-live` on a lane row, 77 route rows `<<:`-merge one leg and carry their own `reasoning_effort` / `extra_body.priority` / `model_info` (R4 B5) |
| P11 | repo: `charts/hivetools/` + `services/gpu/prod/values.yaml` — zero `litellm` MCPServer entries; the `mcp_servers:` list in `charts/litellm/values.yaml:81-105` is LiteLLM's own gateway server list (playwright/renovate/searxng/boards/wuulf), not a management surface |
| D1 | docs.litellm.ai/docs/proxy/load_balancing — `model_group_alias` shown on `/v1/models`, `/model/info`, `/model_group/info` by default; `hidden: true` excludes from all three; alias "can also point at a routing group" |
| D2 | docs.litellm.ai/docs/proxy/model_management + /docs/proxy/configuration/api — DB model with the same `model_name` as a YAML model "adds a deployment alongside it. It does not replace the file's entry"; `PATCH /model/{model_id}/update` changes `litellm_params` or `model_info`, older `POST /model/update` is `litellm_params`-only; YAML-declared settings win over DB rows (v1.103.0+); DB-stored changes apply "no proxy restart" |
| D3 | docs.litellm.ai/docs/router/learn/names — name kinds table: alias = one name → one group; resolution "swaps the alias for its target before it looks anything else up" |

### TL;DR

- **No runtime mechanism redirects the tier for all callers without the DB migration.** Every candidate either stays in YAML (global alias, fallbacks, routing groups), needs code shipped into the image (custom callback), or only redirects one caller (per-key/team alias). The only mechanism that moves the *group's backend* at runtime is `PATCH /model/{id}/update`, and it refuses every config-owned row — so C24 (migrate `model_list` → DB, then drop the YAML rows) is still the only route to a runtime tier redirect.
- **Per-key/team `model_group_alias` is the one genuine no-YAML redirect that already works** — but it is per-caller, not global: it redirects that key's `Fast`/`Smart` calls only, needs the master key to edit the key row anyway, and drops the source name's own stamps.
- **The stamp law is invariant across every candidate**: aliases and name-rewrites serve the *target group's* deployments; the 77 per-row `reasoning_effort`/`extra_body.priority`/`model_info` bytes live on the route deployments themselves and only survive if the route deployments are patched in place (PATCH, after migration) — never if routes collapse to aliases of one lane.
- **MCP exposure does not exist** and would not help pre-migration: a wrapper would need the master key in a new ExternalSecret custody surface and could only call the same refusing PATCH. Build it only after C24, as a thin allowlisted front, never a generic proxy.

### Verdict per candidate

| # | candidate | verdict | what it actually does |
|---|---|---|---|
| (a) | global `router_settings.model_group_alias` | **works-with-limits** (YAML-only, one-hop, no params) | Renames one caller-facing name to one target group. Chain aliases do not resolve (P1/P3); `hidden` only affects listings (P2/D1). Editing it is a config-file edit — the map is file-declared and file-owned (D2), so there is no DB runtime edit for the global map. |
| (a′) | per-key / per-team `router_settings.model_group_alias` | **works-with-limits** (runtime, per-caller only) | Key/team rows live in the DB; `POST /key/update` (or team update) rewrites `Fast`/`Smart` for that caller only (P4). Survives restarts; shows in listings only via the global map, not this one. Needs master key per caller; a redirect that must cover the whole fleet means touching every D-P48 service-account key. |
| (b) | DB-stored models + `PATCH /model/{id}/update` | **works after C24; impossible today** | PATCH edits `litellm_params` (incl. `model` + `api_base`), `model_name`, `model_info`, `blocked` on a DB row and hot-reloads DB models only (P5/P6). Config-owned rows refuse with 400 (P5) — all 89 current groups are config-owned. PATCHing a lane or tier group does **not** re-resolve the 77 route rows: each route row is an independent deployment with its own `litellm_params` (P10), so a tier redirect = 36–41 PATCHes, one per route deployment, each preserving its own stamps. |
| (c) | custom callback / proxy hook rewriting the model name | **works-with-limits, effectively code-deploy** | `async_pre_call_hook` can return a modified request dict and rewrite `model` before routing (P8); `async_pre_call_deployment_hook` runs *after* selection and cannot redirect a group. But the hook must be Python imported by `litellm_settings.callbacks` — the chart ships only `prometheus` (P10), so this is an image/chart code change + restart, not a config-free runtime redirect; and like an alias it serves the target group's deployments, killing per-route stamps if routes are collapsed. |
| (d) | `router_settings` / `general_settings` redirect features | **impossible** | No redirect setting exists (P9). `fallbacks` fire only on error, `context_window_fallbacks` only on context-window errors, `routing_groups` are YAML-declared unions of existing groups, `default_deployment`/`default_fallbacks` are last-resort error paths (D3). None retargets a healthy tier call. |
| (e) | `/model/new` upsert semantics for a redirect | **impossible as upsert; works as migration seed** | `create()` only (P7); same-name DB row coexists beside the config row (D2). So `/model/new` cannot "take over" a tier — but it is exactly the seed step C24 needs: create DB copies of all groups, verify, delete the YAML rows, roll. Thereafter PATCH (b) works. |

### Does each candidate preserve the stamps, show, survive, break?

- **(a) global alias**: stamps die for the aliased name — the target group's deployments serve, so `Fast → lane:x` drops Fast's own `model_info` and any per-deployment params; the 77 route groups are untouched (they baked their backend at YAML render via `<<:`, not via any runtime lookup — P10). Visible in `/model/info` + UI as an alias entry (D1); `hidden: true` removes it from all three listings (P2). Survives restarts (it is config). Breaks exactly the way YAML breaks: checksum roll needed, and if the target group is config-owned and evicted (R1 F3/F6), the alias dangles to a 400.
- **(a′) per-key alias**: same stamp loss for that caller; other callers unaffected. Not visible as a model — it rewrites the body before auth (P4) — so `/model/info` shows nothing new; the key's `router_settings` JSON is the only record. Survives restarts (DB key row). Breaks if the caller key is re-minted without the `router_settings` byte (D-P48 mint path must carry it), or if the target group is not in that key's allowlist (403, P4).
- **(b) PATCH (post-C24)**: **stamps preserved** — PATCH is a partial overlay; only supplied `litellm_params` keys change, everything else (incl. each route's `reasoning_effort`/`extra_body.priority`) survives (P6). Visible in `/model/info` as ordinary DB rows (badge: DB). Survives restarts (DB). Breaks on: reconcile eviction of DB rows (R1 S10/S12 class — DB rows are the keep-set, so this class is config-row-specific, but a failed-decrypt drop, R1 S13, still silently removes rows), and on multi-replica skew until the 30s `add_deployment` reconcile converges (R1 S3).
- **(c) callback**: stamps die if the hook rewrites `route:x` → a lane (same as alias); preserved only if the hook rewrites to another *route group* that carries them — which is just renaming. Visible: nothing in `/model/info` (hook is invisible to the model registry). Survives restarts only if baked into the image. Breaks on every LiteLLM upgrade that changes hook signatures, and it is the only candidate that adds request-path latency / a failure mode to *every* call.
- **(d)**: nothing to preserve — it does not redirect.

### MCP exposure

No MCP server in this fleet can call `/model/update`: `charts/hivetools` has zero litellm entries (P11), and the fleet's MCP servers are ToolHive CRDs (kubernetes, postgres, HA, …) plus LiteLLM's own `mcp_servers:` gateway list, which is *upstream* servers, not management. A new server is therefore required, and it must hold the **master key** — `/model/new|update|delete` are master-key/admin operations (D2, P5 auth) and the fleet's only custody of that key today is the litellm ExternalSecret (Bitwarden `litellm`). Minimal safe shape, only worth building **after C24**:

- A small Python HTTP/MCP service (own container, own `charts/hivetools` MCPServer entry, OIDC as the other fleet servers), with the master key from a dedicated Bitwarden item → ExternalSecret → env, `reloader.stakater.com/auto: "true"`.
- Tools, allowlisted, no generic proxy passthrough: `list_models` → `GET /model/info` (read-only); `update_model` → `PATCH /model/{id}/update` with a server-side allowlist of fields (`litellm_params.model`, `litellm_params.api_base`, `litellm_params.timeout`, `model_info`); reject `blocked`, `model_name` renames, credential fields, and any path other than `/model/{id}/update` / `/model/info`.
- Cost vs config-edit + checksum-roll: one anchor edit + commit rolls the pod via `checksum/config` (R4 B3) at near-zero new surface. The wrapper is a new image, chart entry, secret custody decision, and privilege-tier ruling — to buy what PATCH already gives any master-key holder via `curl`. **Recommendation: do not build the MCP server for the redirect; if C24 lands, the wrapper is an optional convenience for operators, not a prerequisite.**

### The "no YAML" bar — least-YAML shape that still works

Removing the Fast/Smart *rows* from `model_list` while keeping the 77 route rows does **not** work as a redirect mechanism: the route rows' `<<: *leg-fast` / `*leg-smart-live` merges are resolved at Helm/YAML render time (P10), so the anchor definition must still exist somewhere in the rendered file — today on a lane row (C19 shape). Moving the anchor to a DB-only tier group is impossible: anchors are YAML, not runtime objects. What DB-only tier groups *would* buy is only direct `Fast`/`Smart` callers (2 groups); all 77 routes keep their baked backends until they too are DB rows. Therefore the least-YAML shape that actually redirects the tier is: **all 77 route groups + Fast/Smart as DB-stored deployments, with no `model_list` entries for them at all** — then no anchor, no merge, no YAML tier byte exists, and a redirect is 36–41 PATCHes. That is precisely C24, and it is the only such shape. (A partial variant — Fast/Smart DB-only, routes config-owned — leaves tier edits still needing YAML for every route, and is strictly worse than C19's one anchor edit.)

### Recommended shape + exact calls (C24, then PATCH)

Migration (one-time, owner-legged, master key):

```bash
# 1. Seed DB copies from the rendered config (generate from helm template output,
#    one POST per group; keep model_info.id stable per group for idempotency checks)
curl -s -X POST https://ai-router.spencerslab.com/model/new \
  -H "Authorization: Bearer $LITELLM_MASTER_KEY" -H 'Content-Type: application/json' \
  -d '{"model_name": "route:coord", "litellm_params": {"model": "hosted_vllm/<backend>", "api_base": "http://gpu-radiance-<lane>.default.svc.cluster.local:8000/v1", "api_key": "none", "timeout": 7200, "stream_timeout": 7200, "reasoning_effort": "<per-row>", "extra_body": {"priority": "<per-row>"}}, "model_info": {"id": "<stable-id>", "max_input_tokens": 1048576, "supports_reasoning": true}}'
# 2. Verify: GET /model/info — each group must show BOTH a config and a DB deployment.
# 3. Delete the model_list rows for those groups in charts/litellm/values.yaml (anchors go with them),
#    commit; ArgoCD rolls via checksum/config. Verify: /model/info shows DB-only rows, /v1/chat/completions
#    for Fast, Smart and a sample of route:* answers.

# Redirect a tier after migration (example: one route deployment; repeat per route in the tier):
curl -s -X PATCH https://ai-router.spencerslab.com/model/<model_id>/update \
  -H "Authorization: Bearer $LITELLM_MASTER_KEY" -H 'Content-Type: application/json' \
  -d '{"litellm_params": {"model": "hosted_vllm/<new-backend>", "api_base": "http://gpu-radiance-<new-lane>.default.svc.cluster.local:8000/v1"}}'
# Partial overlay: reasoning_effort / extra_body.priority / model_info on that row are preserved (P6).
# Other replicas converge via the periodic add_deployment reconcile (~30s, R1 S3); verify with /model/info per replica.
```

Single-caller redirect without C24 (already possible, per-key alias — use only when one caller, e.g. one D-P48 service key, must move):

```bash
curl -s -X POST https://ai-router.spencerslab.com/key/update \
  -H "Authorization: Bearer $LITELLM_MASTER_KEY" -H 'Content-Type: application/json' \
  -d '{"key": "<token>", "router_settings": {"model_group_alias": {"Fast": "lane:<target-group>"}}}'
# Target group must be in the key's allowlist or the call 403s (P4). This redirects ONLY this key.
```

### Contradictions and how to weigh them

- **Docs vs pinned source on alias chaining**: D3's docs say resolution "swaps the alias for its target before it looks anything else up" (suggesting a chain could work); the pinned source resolves exactly once and explicitly guards against a second hop (P3). Pinned source wins — alias→alias does not resolve in v1.114.2.
- **Docs vs source on `/model/new` upsert**: current docs (D2) now state plainly that a same-name DB row coexists and does not replace the file entry; older intuition (and R4's flagged weakest claim) was that it might upsert. The pinned `create()` (P7) + D2 agree: no upsert. R4's open question is closed by this round.
- **"DB mode is on" vs "rows are config-owned"**: both true (P10) — `store_model_in_db: true` governs new DB writes and boot ingest; it does not convert existing `model_list` rows into DB rows. The flag alone unlocks nothing for the current 89 groups.

### Implications for the plan

1. **C24 stands as the only route to a runtime tier redirect.** Do not plan an alias/hook/fallback chunk to replace it; the C19 anchor shape remains the correct config-edit path until C24 is ruled and executed.
2. **If the owner wants a no-YAML redirect for one caller only** (e.g. coord on Smart without touching the fleet), the per-key alias is the tool — but it must ride the D-P48 mint script's `router_settings` byte, or it is lost on re-mint.
3. **Do not build the MCP wrapper before C24.** Post-C24 it is optional operator convenience with a dedicated secret-custody ruling; pre-C24 it can only call a refusing PATCH.
4. **Any future "tier redirect" chunk must budget 36–41 individual PATCHes** (one per route deployment) — there is no tier-level PATCH, no anchor operation, and no re-resolution of route rows when a lane/tier group is patched.

### Open questions

1. Owner: rule C24 (migrate all 89 groups to DB, drop YAML rows) or keep config-edit + checksum-roll? This round re-confirms C24 is the only runtime-redirect path; the decision is cost/tolerance, not feasibility.
2. Owner: is a per-key alias for any single caller (coord/Smart) wanted now, as a stopgap that does not touch the fleet?
3. If C24 is ruled: who owns the master-key custody for the optional MCP wrapper, and does it get a dedicated Bitwarden item or share `litellm`?

### Reliability notes (self-review)

- Confidence: alias one-hop/no-params 10/10 (resolver + TypedDict + "exactly once" guard, all pinned); PATCH field set + config refusal 10/10 (handler read end-to-end); `/model/new` create-only 9/10 (Prisma `create()` read; a live duplicate-name probe would close the last point — research is read-only); per-key alias runtime 9/10 (hierarchical settings + pre-auth rewrite read; no live probe); callback feasibility 8/10 (hook signatures read; whether the proxy invokes `async_pre_call_hook` before router selection for every route type was not traced exhaustively); no-redirect-feature claim 9/10 (grep of pinned tree + types).
- Weakest claim: that `async_pre_call_hook` rewrites apply before deployment selection on all LLM routes — the hook exists and returns a modified dict (P8), but a route-specific bypass (pass-through) was not exhaustively traced; the verdict is unaffected because the candidate needs code deployment regardless.
- Blind spot: live `proxy_config_reload_interval_seconds` on the gpu seat (R4 blind spot stands) — the ~30s convergence figure is the pinned default path, not a live read.
- Adjacent: `charts/litellm/values.yaml` on this branch carries an unresolved `<<<<<<< HEAD` / `>>>>>>> origin/main` merge conflict in the Smart/`&leg-smart-live` region (flagged in R4 B6/C); R5 verdicts do not depend on which side wins, but C24's seed generation must run on the resolved file.

## RESEARCH rework R6 — qwen3-asr, ming3-tts, qwen3-embed: Radiance packs + deploy shape

Date: 2026-12-22. STORM, single-session fallback (spawned research run, no subagent fan-out). Perspectives: (1) pack-ledger reader — HF models/tree/raw APIs for the three families and every author the handoff named; (2) engine-source reader — Codeberg `StillDeadcode/radiance` at tags `v2.12.0` (45bdf760b) and `v2.12.1` (60883f88), plugin sources, kernel-library listings, server routes, `docs/MULTIMODEL.md` / `docs/GUIDE.md` / `docs/ARCHITECTURES.md`; (3) repo reader — `origin/main` (AD-441 landed: 18-row tier surface, `Small`/`Medium`/`Large`/`Experiment`, no YAML anchors), `charts/radiance/values.yaml` FORM, `charts/litellm/values.yaml` bare rows, `services/gpu/prod/values.yaml` lane shapes; (4) LiteLLM pinned-source reader — `v1.114.2` tree + GitHub issue #41238. The handoff's Fast/Smart names are retired on main; nothing below is designed against them. The forward model is `gpu-ai/Medium`.

Source ledger (all read 2026-12-22):

| id | source |
|---|---|
| H1 | HF models API — `search=qwen3-asr`, `radiance qwen3-asr`, author-filtered `StillDeadcode` / `Danielkgr` / `nuvoid` / `gostar77` listings |
| H2 | `nuvoid/radiance-qwen3-asr-1.7b-bf16` — HF tree API + raw `README.md` + `.rad.sha256` (created 2026-12-15, 0 downloads) |
| H3 | `Qwen/Qwen3-ASR-1.7B` — HF tree API, raw `config.json`, `preprocessor_config.json` (Apache-2.0) |
| H4 | `gostar77/ming-3.0-tts-0.5b-bf16-radiance` — HF tree API + raw `README.md`, `ming3-tts-bf16.recipe`, `config.json` (MIT, created 2026-12-09, 252 downloads) |
| H5 | `inclusionAI/Ming-3.0-tts-0.5B` — HF tree API, raw `config.json` + `README.md` (MIT; `license: mit` on the pack and the base) |
| H6 | `nuvoid/radiance-qwen3-embedding-{0.6b,4b,8b}-iq8r` — HF tree API + raw READMEs + `.rad.sha256` files (created 2026-12-16, 0 downloads each) |
| H7 | `Qwen/Qwen3-Embedding-{0.6B,4B,8B}` — HF tree API + raw `config.json` (Apache-2.0) |
| E1 | Codeberg `StillDeadcode/radiance` tags API — `v2.12.1` head (60883f88), then `v2.12.0` (45bdf760b), `v2.11.0`, `v2.10.1`, `v2.10.0`, `v2.9.0`, `v2.6.0` |
| E2 | `arch/qwen3asr_bf16/qwen3asr_bf16.cpp` @ v2.12.0 (57,227 B) — declare, KV group, 30 s pass, TP posture |
| E3 | `arch/ming3tts/ming3tts.cpp` @ v2.12.0 (119,477 B) — `world_size > 1` refusal, talker KV, voice/language tables, `voc-chunk` |
| E4 | `arch/qwen3_embed/qwen3_embed.cpp` @ v2.12.0 (18,554 B) — `world_size > 1`/`rank` refusal, pooled prefill, no KV group, `ctx->max_ctx > meta->n_ctx_train` refusal |
| E5 | `arch/common/rad_arch.h` @ v2.12.0 — `rad_kv_cache_dtype` (refuses i4r/i6r, passes bf16/i8/fp8) vs `rad_kv_cache_dtype_i4r` |
| E6 | `docs/ARCHITECTURES.md` @ v2.12.0 — the only `/v1/realtime` row is `qwen3asr_bf16`; `ming3tts` → `/v1/audio/speech`; `qwen3_embed` → `/v1/embeddings`, `/v1/rerank` (0.6B/4B/8B) |
| E7 | `core/server/realtime.cpp` @ v2.12.0 — OpenAI transcription-form WS protocol, session cap = `max_seqs`, 30 s turn cut |
| E8 | `core/server/audio_gen.cpp` + `speech_stream.cpp` @ v2.12.0 — `POST /v1/audio/speech` (wav/pcm only, `speed` must be 1.0, SSE `speech.audio.delta`/`speech.audio.done`), WS `/v1/audio/speech/stream`, `GET /v1/audio/voices` (library only) |
| E9 | `docs/MULTIMODEL.md` @ v2.12.0 — one process, `models:` entries with `tp`/`priority`/`pin`/`park`/`flex`, fixed-vs-flex card ledger |
| E10 | Kernel-library listings @ v2.12.0 — `libr3d` (gfx11-generic): `r3d_attn_paged_h128` (gqa {1,2,4,8}, bf16/fp8 cache only); `libr4d` (gfx1201): h128 gqa1/2/3/4/6/7/8/16 + h64 dense rows; `Dockerfile` `GPU_TARGETS="gfx1201;gfx12-generic;gfx11-generic;gfx1150;gfx1151;gfx1152"`; GUIDE:468 — unresolved ops fall back to `libgeneric` |
| R1 | repo: `origin/main` — `charts/litellm/values.yaml` (18-row tier surface, bare `qwen3-embedding-0.6b` / `whisper-large-v3` rows: `openai/<id>` + `api_base`, **no `model_info`**), `.opencode/opencode.jsonc` (gpu-ai 4 tier picks; gpu-llama keep-list of 4 incl. `qwen3-embedding-0.6b`), `charts/radiance/values.yaml` (pin `2.12.0`; FORM renders exactly one `models:` entry; 5 required `RADIANCE_*` envs; `Recreate` strategy), `services/gpu/prod/values.yaml` (`radiance-swift-tp1`: 58.30 GiB pack, `amd.com/gpu-w7900: "1"`, replicas 1, mem 24Gi/40Gi, `RADIANCE_PREFIX_CACHE_MIB 16384`) |
| L1 | LiteLLM `v1.114.2` — `proxy/proxy_server.py` (`/v1/audio/speech` → `route_type="aspeech"`, `/v1/audio/transcriptions` → `"atranscription"`, `/embeddings` → `"aembedding"`), `main.py` `speech()`/`transcription()` (both `get_llm_provider` + OpenAI transport for `custom_llm_provider == "openai"`), `types/router.py` `ModelGroupInfo.mode` Literal (`chat`, `embedding`, `completion`, `image_generation`, `audio_transcription`, `rerank`, `moderations` — **no `audio_speech`) |
| L2 | GitHub `BerriAI/litellm#41238` (closed) — separate `custom_llm_provider: openai` field is ignored on the audio routes ("LLM Provider NOT provided"); the working workaround is the prefix form `model: openai/<name>`; fix PR #36756 was closed unmerged |

### TL;DR

- **All three packs exist.** qwen3-asr: one pack, `nuvoid/radiance-qwen3-asr-1.7b-bf16` (4.38 GiB, bf16). ming3-tts: one pack, `gostar77/ming-3.0-tts-0.5b-bf16-radiance` (2.78 GiB, MIT, measured on R9700). qwen3-embed: **all three sizes**, `nuvoid/radiance-qwen3-embedding-{0.6b,4b,8b}-iq8r` (0.87 / 5.03 / 9.12 GiB). No StillDeadcode or Danielkgr pack exists for any of the three.
- **All three arches are in the fleet pin 2.12.0** (and 2.12.1), all **TP1-only** by plugin law, all author `kv-cache-dtype: "bf16"` on first boot (i4r/i6r are refused by the plain `rad_kv_cache_dtype` helper; i8 passes but has no evidenced RDNA3 paged row). W7900 boots for all three are **first-boot receipts**, not evidenced — the only published boot is ming3 on gfx1201.
- **qwen3-asr is the only streaming ASR Radiance serves** (`/v1/realtime`, OpenAI transcription form). Pipecat should target Radiance directly; no evidence the LiteLLM proxy forwards that WS surface.
- **Fleet fit:** the three weights total 8.03 GiB (0.6B embed) or 12.19 GiB (4B embed) — arithmetically trivial against the 48 GiB W7900. But the chart FORM renders **one** `models:` entry per release and the W7900 pool is 1 card, so co-residency with swift-tp1 needs a chart FORM extension to a multi-model fleet file (`pin: true` on swift, `flex: true` on the voice/embed entries) — or separate TP1 releases on the R9700 pair. The engine supports the one-process shape; the chart does not yet.
- **LiteLLM:** bare rows, `openai/<served-id>`, `api_base` at the Radiance host, **no `model_info`** — dispatch is endpoint-driven, and `mode: audio_speech` is not even a valid `ModelGroupInfo` mode in 1.114.2. Never use a separate `custom_llm_provider` field (#41238).

### 1. qwen3-asr (Qwen3-ASR 1.7B)

**Pack — EXISTS (one, community).** `nuvoid/radiance-qwen3-asr-1.7b-bf16` → `qwen3-asr-1.7b-bf16.rad`, **4,705,308,672 B (4.38 GiB)**, LFS oid **`97777c985c37ef888540580268fa1cfd9a54e17c239f2f4d73acd6a90856e179`** (tree API + repo `.sha256` file agree) [H2]. Converted 2026-12-09 with `rad-convert` from `stilldeadcode/radiance:2.6.0`, source `Qwen/Qwen3-ASR-1.7B-hf` @ `bcd2b5b7`, "converted as-is (no recipe)". Author-filtered HF sweeps: **no StillDeadcode and no Danielkgr ASR pack** [H1]. 0 downloads — unvetted provenance, same class as spizzerp's glimmer repo; the boot print + WER check is the receipt. Base model Apache-2.0 [H3].

**Architecture / windows.** Thinker: 28 layers, hidden 2048, 16Q/8KV heads, head_dim 128, `max_position_embeddings` 65536 [H3]. Audio encoder: 24 layers, d_model 1024, 16 heads of 64, 128 mel bins, Whisper-style 30 s `chunk_length` [H3]. The plugin stages one pass per 30 s (`kPassSeconds = 30`, `kMerge = 8` frames/row) and cuts longer clips [E2]. nuvoid's fleet example authors `max-model-len: 4096`, `max-num-seqs: 8`, `tp: 1` [H2] — adopt 4096 as the lane window (realtime turns are ≤30 s; the trained 65536 buys nothing here).

**Engine support at 2.12.0 — YES, TP1.** `arch/qwen3asr_bf16` ships in v2.12.0 and v2.12.1 [E1][E2]. The main declare declares one full-attention KV group via the plain `rad_kv_cache_dtype(ctx, RAD_BF16)` helper [E2] — i4r/i6r refused, bf16/i8/fp8 pass [E5]. The decoder's `rad_block_attn_q` path uses `attn_paged` at h128/gqa2, which `libr3d` serves on gfx11-generic at bf16 cache [E10]; the audio tower uses `attn_dense` h64. No gfx guard exists in the plugin source, so W7900 support is a kernel-row question, not a plugin question — **unproven until first boot** (the glimmer precedent: boot print adjudicates).

**Streaming — VERIFIED, and it is the only one.** `docs/ARCHITECTURES.md` lists `/v1/realtime` for exactly one plugin: `qwen3asr_bf16` [E6]. The next ASR, `cohereasrv2_bf16`, is batch-only (`/v1/audio/transcriptions`, `/v1/chat/completions`) [E6]. `core/server/realtime.cpp` implements OpenAI's realtime **transcription** form over WS: client sends `session.update` (`session.type: "transcription"`) + `input_audio_buffer.append`/`commit`/`clear`; server sends `session.created`/`.updated`, `input_audio_buffer.committed`/`.speech_started`/`.speech_stopped`, `conversation.item.input_audio_transcription.delta`/`.completed`/`.failed`, plus a Radiance-only `radiance.input_audio_transcription.tentative` event [E7]. Audio is PCM16 mono, base64 or binary frames, 24 kHz default (resampled to the model). Sessions are capped at `max_num_seqs` (one thread + one pass at a time); a turn is cut at the encoder's 30 s clip length [E7]. Batch `POST /v1/audio/transcriptions` is multipart, `temperature` must be 0, no word timestamps [E7-adjacent speech.cpp read]. **LiteLLM gap:** the pinned proxy routes chat/realtime types but nothing in the 1.114.2 tree forwards a transcription-form `/v1/realtime` WS — Pipecat must hit the Radiance host directly (or a pass-through must be verified first). Open question, §6.

**Claim math (TP1).** Weights 4.38 GiB. Decoder KV at bf16: 28 layers × 8 KV heads × 128 × 2 (K+V) × 2 B = **112 KiB/token**; at the 4096 window that is 448 MiB per full-length session — 8 seqs ≈ 3.5 GiB worst case, realistically far less (a 30 s pass is a few hundred tokens). Claim: **1 of `amd.com/gpu-w7900`** (or 1 of the r9700 pair). Fits trivially.

**Naming.** Release key `radiance-qwen3-asr-tp1` (RQ9: release identities keep `radiance`) → host `gpu-radiance-qwen3-asr-tp1`. Served id (radiance-free, C20 law): **`qwen3-asr-1.7b`**. LiteLLM: bare row `qwen3-asr-1.7b`, `openai/qwen3-asr-1.7b` [L1].

### 2. ming3-tts (Ming-3.0-TTS 0.5B bf16)

**Pack — EXISTS (one, measured).** `gostar77/ming-3.0-tts-0.5b-bf16-radiance` → `ming3-tts-bf16.rad`, **2,982,453,248 B (2.78 GiB)**, LFS oid **`eb797fd5bb38fbea81bbeea82d5c8b6ac1c6f759b678fb8545a7b867fd55e807`** (tree API) [H4]. `config.json` declares RAD2 + the `ming3-tts-bf16.recipe` shipped in-repo [H4]. **MIT confirmed twice**: `license: mit` in the pack cardData and the base `inclusionAI/Ming-3.0-tts-0.5B` card (which ships a `LICENSE` file) [H4][H5]. No StillDeadcode/Danielkgr TTS pack [H1]. gostar77's benchmarks are on **Radeon AI PRO R9700 (`gfx1201`) only**: peak **3,286 MB at `max_seqs=4`**, plain TTS RTF 0.117 (~52 ms TTFA), clone RTF 0.122 (79 ms) [H4]. The handoff's "first-audio claims (U6)" are therefore **sourced, but RDNA4-only** — they do not transfer to gfx1100 without a boot.

**Engine support at 2.12.0 — YES, TP1-only by hard law.** `arch/ming3tts` ships in v2.12.0 [E1][E3]. `declare()` refuses `ctx->world_size > 1` outright ("Ming-3.0-tts is served on one card (--tp 1)") [E3]. Talker KV (24 layers, 2 KV heads, head_dim 64) also uses the plain `rad_kv_cache_dtype` helper → bf16 first boot, i4r/i6r refused [E3][E5]. Talker geometry: 24 layers, 14 heads over 2 KV heads of 64, ff 4864; flow head + aggregator 8 blocks of 1024; AudioVAE decoder 24 layers of 896, window 65, 44.1 kHz mono, `kCap` 512 frames, `kMaxPrompt` 448, max 4 lanes [E3]. The h64 paged-attention rows exist in `libr4d` (gfx1201) but **no h64 paged row was found in `libr3d`** [E10] — the RDNA4 tag on the pack card is a kernel-coverage statement, and a W7900 boot is a first-boot receipt, not a prediction.

**API shape.** `POST /v1/audio/speech`: `model`, `input`, `voice`, `instructions`, `language`, `references` (`[{"audio", "text"}]`), `response_format` **wav or pcm only** (no mp3/opus), `speed` must be exactly 1.0 [E8]. Streaming: `stream: true` → SSE `speech.audio.delta` (base64 PCM) + `speech.audio.done`; `stream_format: "audio"` → raw bytes; WS `/v1/audio/speech/stream` (vLLM-Omni form) also exists [E8]. Voices: the 14 OpenAI names (`alloy`, `ash`, `ballad`, `cedar`, `coral`, `default`, `echo`, `fable`, `marin`, `nova`, `onyx`, `sage`, `shimmer`, `verse`) all map to Ming's default voice; any built-in `ip` name (e.g. `US_Emma`, `UK_George`, `灵小柔`) passes through as an IP caption [E3]. `GET /v1/audio/voices` lists only `--voice-dir` library voices, never the built-ins [E8]. Languages: zh/en/ja/ko/de/fr/es/yue (+ names) [E3].

**Claim math (TP1).** Measured peak 3,286 MB at `max_seqs=4` on R9700 [H4]; talker KV is 12 KiB/token (24×2×64×2×2 B) — negligible at the 448-token prompt cap. Claim: **1 card** — `amd.com/gpu-w7900` if the h64 rows fall back, `amd.com/gpu-r9700` proven today. Weights 2.78 GiB.

**Naming.** Release key `radiance-ming3-tts-tp1` → host `gpu-radiance-ming3-tts-tp1`. Served id: **`ming3-tts-0.5b`**. LiteLLM bare row `ming3-tts-0.5b`, `openai/ming3-tts-0.5b` [L1].

### 3. qwen3-embed (Qwen3-Embedding family)

**Packs — EXIST for all three sizes (the handoff's U14 is answered).** `nuvoid/radiance-qwen3-embedding-{0.6b,4b,8b}-iq8r`, all RAD2, all converted 2026-12-16 with the stock `qwen3-retrieval-ffn-iq8r-rtn` recipe from `radiance:2.9.0`, all 0 downloads [H6]:

| Pack | File | Bytes | LFS oid | Base |
|---|---|---|---|---|
| 0.6B IQ8R | `qwen3-embedding-0.6b-iq8r.rad` | 935,968,768 (892.61 MiB) | `2d090798a9a2a3fe42119272246d18000a7b3a0fb70ed21f2c87a0eba578135e` | `Qwen/Qwen3-Embedding-0.6B` |
| 4B IQ8R | `qwen3-embedding-4b-iq8r.rad` | 5,400,674,304 (5.03 GiB) | `e3f417c14b52a2597d35f34a3f087212159b5e0e0bbf23a2e469ce6879bf9e19` | `Qwen/Qwen3-Embedding-4B` |
| 8B IQ8R | `qwen3-embedding-8b-iq8r.rad` | 9,788,178,432 (9.12 GiB) | `4bfa9cd19f02494d6737d0202e0567c736be5f589f311f165b3249690f026b2b` | `Qwen/Qwen3-Embedding-8B` |

Each repo's `.sha256` file agrees with its tree-API oid [H6]. IQ8R quantises only the FFN (`gate_up`/`ffn_down`); attention, token table, norms stay bf16; last-token pooling [H6]. Bases are Apache-2.0 [H7]. **No pack-builder leg is needed** — the fallback question is moot; the only gap is provenance (0 downloads, unvetted).

**Engine support at 2.12.0 — YES, TP1-only, no KV.** `arch/qwen3_embed` ships in v2.12.0 [E1][E4]. `declare()` refuses `world_size > 1` or `rank != 0` [E4]; it declares a **pooled** graph (`rad_declare_pooled`) with **no KV group at all** — prefill-only, whole sequences, `attn_dense` h128 [E4]. It refuses `ctx->max_ctx > meta->n_ctx_train` [E4], so windows are trained-window law: **0.6B = 32768**, **4B/8B = 40960** [H7] (nuvoid's example authors 32768 for all three — an under-configuration for 4B/8B, flagged). The chart FORM still requires `RADIANCE_KV_CACHE_DTYPE`; author `"bf16"` — the plugin never reads it, the FORM emits it regardless.

**Which size fits the 0.6B-class slot?** The 0.6B pack, unambiguously: same served id, same 32768 window, 892.61 MiB — a drop-in replacement for the llama-swap keep-list rung (`qwen3-embedding-0.6b`, `gpu-llama` pick, `limit.context: 8192` on the GGUF row — the Radiance row can serve the full 32768) [R1]. The 4B (5.03 GiB) and 8B (9.12 GiB) packs are quality step-ups, not slot fits: each is 5.8×/10.4× the 0.6B pack bytes, and the 8B is 9.12 GiB of weights before activation buffers. No KV cost at any size (pooled prefill); activation buffers are `T × E` bf16 rows (40960×4096 = 335 MiB per buffer at 8B, FFN chunked at the `ffn-chunk` default 8192) [E4].

**Naming.** Release keys `radiance-qwen3-embedding-0.6b-tp1` (and `-4b-` / `-8b-` if stepped up) → hosts `gpu-radiance-qwen3-embedding-*-tp1`. Served ids: `qwen3-embedding-0.6b` / `qwen3-embedding-4b` / `qwen3-embedding-8b`. The existing LiteLLM bare row `qwen3-embedding-0.6b` (today `openai/qwen3-embedding-0.6b` → `gpu-llama-swap:8080`) is **repointed, not duplicated**: one `api_base` line moves it to the Radiance host [R1].

### 4. Fleet fit — one process on the W7900 (D2)

**The engine supports it; the chart does not yet.** `docs/MULTIMODEL.md`: one process behind one port, `models:` entries with `tp` / `priority` / `pin` / `park` / `flex`, a card ledger where fixed memory (weights + activations + min KV floor) is protected and flex memory (extra KV) shrinks before any resident model is evicted, so "multiple smaller models [can] share a card simultaneously" [E9]. `host-floor-mib` defaults to 8192 for a multi-model fleet, and `scheduler.swap-hold` is the pairing for fleets that switch models [E9][GUIDE]. The pinned-host-memory rule is process-wide: the amdgpu driver caps total pinned memory at roughly `RAM - RAM/64 - 1.5 GiB` [GUIDE], and the chart's `Recreate` strategy exists so a second pod never double-pins [R1]. One process, one pinned budget — exactly the handoff's D2.

**But the chart FORM renders exactly one `models:` entry** (one `printf` spine, one `RADIANCE_SERVED_ID`) [R1]. Separate releases are claim-blocked on the W7900: the pool is `amd.com/gpu-w7900: "1"` and at most one TP1 lane is UP (the swift-tp1/flash-tp1 alternation law) [R1]. On the R9700 pair, TP2 lanes claim 2 of 2; a TP1 lane claiming 1 of 2 is pool-legal but no current lane does it, and the pair is treated as exclusive by convention. **So D2 needs a chart FORM extension** (multi-entry render, one release claiming 1 W7900, `pin: true` on swift-tp1, `flex: true` + lower priority on the voice/embed entries) — a chart chunk, not a values-only edit. Until then, the honest deploy shape is: voice/embed lanes as separate TP1 releases, parked (`replicas: 0`), ramped one at a time on the R9700 pair, or on the W7900 only when swift-tp1 is down.

**VRAM arithmetic (48 GiB W7900).** Weights: ASR 4.38 + TTS 2.78 + embed 0.87 (0.6B) = **8.03 GiB** (12.19 GiB with the 4B embed instead). KV/activations: ASR ≤3.5 GiB worst case at 8 full-window seqs (realistically <1 GiB), TTS ~3.3 GiB measured peak total on R9700, embed pooled buffers only [H4][E4]. swift-tp1's pack is 58.30 GiB but streams via disk/host tiers (`ngram-placement: disk`, 16384 MiB prefix cache inside the pod, 24 GiB request / 40 GiB limit) [R1] — its card-resident footprint is a boot-print fact, not in any source read here. **Verdict: the voice/embed weights fit any reading of the budget; whether swift-tp1 leaves room is adjudicated by its boot print, and the fleet's flex ledger is the mechanism that makes co-residency safe once the FORM can express it.**

### 5. Naming (recommended, matching current lane conventions)

| Model | Release key (RQ9: keeps `radiance`) | Host | Served id (C20: radiance-free) | LiteLLM `model_name` | `litellm_params.model` |
|---|---|---|---|---|---|
| qwen3-asr | `radiance-qwen3-asr-tp1` | `gpu-radiance-qwen3-asr-tp1` | `qwen3-asr-1.7b` | `qwen3-asr-1.7b` (bare) | `openai/qwen3-asr-1.7b` |
| ming3-tts | `radiance-ming3-tts-tp1` | `gpu-radiance-ming3-tts-tp1` | `ming3-tts-0.5b` | `ming3-tts-0.5b` (bare) | `openai/ming3-tts-0.5b` |
| qwen3-embed | `radiance-qwen3-embedding-0.6b-tp1` | `gpu-radiance-qwen3-embedding-0.6b-tp1` | `qwen3-embedding-0.6b` | `qwen3-embedding-0.6b` (bare, existing row — repoint) | `openai/qwen3-embedding-0.6b` |

Optional `lane:` rows (`lane:qwen3-asr-tp1-4096`, `lane:ming3-tts-tp1-512`, `lane:qwen3-embedding-0.6b-tp1-32768`) follow the `lane:<model>-<tp>-<window>` grammar if the dev leg wants debuggability, but the bare rows are the precedent for non-chat deployments (AD-388 C04, AD-403 C02) and are what consumers address [R1]. No `model_group_alias` entries (bare names are already client-addressable; a self-alias would shadow the group).

### 6. LiteLLM entry shapes (1.114.2, verified)

Dispatch is **endpoint-driven, not `model_info`-driven**: `/v1/audio/speech` → `route_type="aspeech"`, `/v1/audio/transcriptions` → `"atranscription"`, `/embeddings` → `"aembedding"` [L1]. `speech()`/`transcription()` resolve `openai/<id>` through `get_llm_provider` and take the OpenAI transport with `api_base` [L1]. Consequences:

- **Use the prefix form, never a separate `custom_llm_provider` field.** #41238: the separate field is ignored on the audio routes ("LLM Provider NOT provided"); the prefix form is the issue's own confirmed workaround and the fix PR was closed unmerged [L2].
- **No `model_info` needed.** The existing bare rows carry none and work [R1]. `mode: audio_transcription` is a valid `ModelGroupInfo` Literal; **`mode: audio_speech` is not in the Literal at all** [L1] — the handoff's §8.7 `mode:` bytes would be dropped on listing and buy nothing at dispatch. Omit `model_info` entirely.
- **Anchor question: moot.** The AD-441 tier surface is anchor-free literal rows [R1]; these three rows ride as independent bare rows beside it, touching nothing (no `Small`/`Medium`/`Large`/`Experiment` byte moves). C24 (DB migration) stays held — config-edit only.
- **`/v1/realtime` is not a LiteLLM route.** Pipecat's WS session goes to the Radiance host directly; the proxy's realtime types cover chat-style sessions, not the transcription form [L1][E7].

### Deploy-shape sketch (for the planner)

One release per model (parked, `replicas: 0`), `services/gpu/prod/values.yaml` subtrees on the existing FORM — the five required envs, `bf16` KV, TP1:

```yaml
radiance-qwen3-asr-tp1:
  app-template:
    modelPath: /models/radiance/qwen3-asr-1.7b-bf16.rad
    radianceFetch:
      lfsSha: 97777c985c37ef888540580268fa1cfd9a54e17c239f2f4d73acd6a90856e179
      url: https://huggingface.co/nuvoid/radiance-qwen3-asr-1.7b-bf16/resolve/main/qwen3-asr-1.7b-bf16.rad
      marker: /models/radiance/.staged-$LFS_SHA
    controllers:
      radiance:
        replicas: 0
        containers:
          radiance:
            env:
              - { name: RADIANCE_MODEL_PATH, value: /models/radiance/qwen3-asr-1.7b-bf16.rad }
              - { name: RADIANCE_KV_CACHE_DTYPE, value: "bf16" }
              - { name: RADIANCE_SERVED_ID, value: qwen3-asr-1.7b }
              - { name: RADIANCE_TP, value: "1" }
              - { name: RADIANCE_MAX_MODEL_LEN, value: "4096" }
              - { name: RADIANCE_MAX_NUM_SEQS, value: "8" }
            resources:
              requests: { amd.com/gpu-w7900: "1" }   # or amd.com/gpu-r9700: "1"
              limits:   { amd.com/gpu-w7900: "1" }   # claim must be equal in both maps
# ming3-tts: same shape — pack ming3-tts-bf16.rad, lfsSha eb797fd5…55e807,
#   RADIANCE_SERVED_ID ming3-tts-0.5b, RADIANCE_MAX_MODEL_LEN "512",
#   RADIANCE_MAX_NUM_SEQS "4" (gostar77's measured shape), RADIANCE_KV_CACHE_DTYPE "bf16".
# qwen3-embedding-0.6b: pack qwen3-embedding-0.6b-iq8r.rad, lfsSha 2d090798…135e,
#   RADIANCE_SERVED_ID qwen3-embedding-0.6b, RADIANCE_MAX_MODEL_LEN "32768",
#   RADIANCE_MAX_NUM_SEQS "32", RADIANCE_KV_CACHE_DTYPE "bf16" (plugin ignores it).
```

Litellm (three bare rows, no `model_info`, no anchors):

```yaml
  - model_name: qwen3-asr-1.7b
    litellm_params:
      model: openai/qwen3-asr-1.7b
      api_base: http://gpu-radiance-qwen3-asr-tp1.default.svc.cluster.local:8000/v1
      api_key: none
  - model_name: ming3-tts-0.5b
    litellm_params:
      model: openai/ming3-tts-0.5b
      api_base: http://gpu-radiance-ming3-tts-tp1.default.svc.cluster.local:8000/v1
      api_key: none
  # qwen3-embedding-0.6b: EXISTING row — change only its api_base to
  # http://gpu-radiance-qwen3-embedding-0.6b-tp1.default.svc.cluster.local:8000/v1
```

Sequence: (1) chart FORM extension for multi-model fleet **or** separate parked releases; (2) first-boot receipts on the R9700 pair (proven ground for ming3; ASR/embed are first boots anywhere in this fleet); (3) W7900 co-residency only after the boot print prices swift-tp1's resident footprint.

### Contradictions and how to weigh them

- **Handoff "ming3 first-audio claims (U6 unverified)"** vs gostar77's README: the ~52 ms TTFA / RTF figures are real and sourced — but measured on **gfx1201 only** [H4]. The claim is verified for R9700 and unverified for W7900; the RDNA4 tag on the pack card is the tell. Weigh: accept the numbers as an R9700 receipt, not a W7900 prediction.
- **Handoff "qwen3-asr … the only streaming ASR Radiance serves"** vs `docs/ARCHITECTURES.md`: confirmed — exactly one `/v1/realtime` row in the whole table [E6]. No contradiction.
- **Handoff §8.7 `mode: audio_speech` / `mode: audio_transcription`** vs pinned 1.114.2: `audio_transcription` is a valid mode, `audio_speech` is not in the Literal, and dispatch is endpoint-driven anyway [L1]. Weigh: drop `model_info` entirely; the handoff's shape is harmless but wrong in detail.
- **nuvoid example `max-model-len: 32768` for 4B/8B embed** vs base `config.json` (`max_position_embeddings: 40960`) and the plugin's `n_ctx_train` refusal [E4][H7]: the example under-configures; the trained window governs.

### Implications for the plan

1. **No pack-builder leg for any of the three** — all packs exist with oids grounded against the HF tree API this round. Disk: 4.38 + 2.78 + 0.87 = 8.03 GiB (0.6B embed) is small against the PVC face; the 4B/8B step-ups are the only disk-heavy option.
2. **All three lanes author `kv-cache-dtype: "bf16"`** and TP1. i8 is legal for ASR/TTS but has no evidenced RDNA3 paged row; i4r/i6r are refused by the helper for both [E5].
3. **D2 co-residency is a chart chunk, not a values edit** — the FORM renders one `models:` entry. Either extend the FORM (multi-entry, `pin`/`flex`) or ship three parked TP1 releases and ramp sequentially on the R9700 pair.
4. **LiteLLM rows are bare, prefix-form, model_info-free**, and the embed 0.6B row is repointed, not duplicated. Pipecat's `/v1/realtime` bypasses the proxy.

### Open questions (for coord → owner)

1. **W7900 or R9700 first?** ming3 is proven only on gfx1201; ASR/embed are unproven on either chip in this fleet. Ramp all three on the R9700 pair (proven ground, pair is claim-exclusive) and treat W7900 co-residency as the FORM-extension chunk — or boot ming3 on the W7900 first as the kernel test?
2. **Embed size**: 0.6B drop-in (same id, 32768 window) or step up to 4B (5.03 GiB, 40960) as the voice-stack's default? The 8B (9.12 GiB) is a quality leg, not a slot fit.
3. **Pipecat → Radiance direct** for `/v1/realtime` (WS bypasses LiteLLM), or is a LiteLLM pass-through for the transcription-form WS wanted? No evidence the proxy forwards it.
4. **D2 FORM extension**: author the multi-model fleet render now (one W7900 release, swift pinned, voice/embed flex), or defer and ship three parked TP1 releases?

### Reliability notes (self-review)

- Confidence: pack existence/identity + oids 10/10 (HF tree API + repo `.sha256` files agree on all four packs); engine presence at 2.12.0 10/10 (plugin files read at tag); TP1-only laws 10/10 (refusals read verbatim in `declare()`); `/v1/realtime` uniqueness 9/10 (one row in the ARCHITECTURES table; a second streaming ASR could hide behind a different route name — none found); ming3 R9700 numbers 8/10 (single author, self-reported, no independent measurement); W7900 kernel coverage 5/10 (op-library listings only — no boot print exists for any of the three on gfx1100; the h128/gqa2 RDNA3 row is the strongest evidence, for the ASR decoder only).
- Weakest claim: that ASR's `attn_dense` h64 audio-tower path resolves on gfx1100 via `libgeneric` fallback (GUIDE:468) — the fallback's existence is documented, its per-op coverage is not itemised. A W7900 ASR boot print is the only adjudicator.
- Blind spot: swift-tp1's card-resident VRAM footprint (boot-print only, not in any file read here) — the co-residency verdict is therefore conditional on the flex ledger, not on a measured free-VRAM figure. Also: whether LiteLLM 1.114.2 forwards `/v1/realtime` WS at all was not traced exhaustively; the claim is "no evidence in the pinned tree", not a proof of absence.
- Adjacent: `nuvoid` also ships `radiance-nomic-embed-text-v2-moe-bf16` and `radiance-nemotron-3.5-embed-1b-bf16` (2026-12-16) — embed alternatives exist if the Qwen3 family disappoints; not in scope.
