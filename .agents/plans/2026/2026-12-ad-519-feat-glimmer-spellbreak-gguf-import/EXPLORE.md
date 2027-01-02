# EXPLORE — AD-519 scout: Glimmer 1.5 + spellbreak Radiance lane, GGUF-import first

Scout section for the single ask: ground the existing Radiance/Glimmer lanes, the
litellm lane rows, the swift-spellbreaker GGUF precedent, the test surfaces a new
lane must join, and the Initial-Deployment `charts:` entry. All facts read from
this worktree (`ad-519-feat-glimmer-spellbreak-gguf-import`), read-only.

## A. The two existing Glimmer lanes (the template for a third)

`services/gpu/prod/values.yaml` — TWO surfaces per lane: a `charts:` roster entry
(appset render) and a top-level release subtree.

- Roster entries `:308-315`:
  ```yaml
  radiance-glimmer-q4-tp2:
    namespace: default
    ServerSideApply: "false"
    chart: radiance
  radiance-glimmer-q8-tp2:
    namespace: default
    ServerSideApply: "false"
    chart: radiance
  ```
  Key = appName half; base generator concatenates serviceName (`gpu`) into the
  Application/Service name. Fullname law (AD-437 RQ9, no `fullnameOverride` pin):
  the key renders `gpu-radiance-glimmer-<qN>-tp2` natively. A new key
  `radiance-glimmer-<slug>-tp2` renders `gpu-radiance-glimmer-<slug>-tp2`; the
  litellm `api_base` bytes must match that host exactly.
- Release subtree q4 `:3858-3969` — C27 FLEET FORM: `app-template.models:` list,
  primary entry carries `RADIANCE_MODEL_PATH`, `RADIANCE_SERVED_ID`,
  `RADIANCE_TP: "2"`, `RADIANCE_MAX_MODEL_LEN: "1048576"`,
  `RADIANCE_KV_CACHE_DTYPE: "i8"`, `RADIANCE_MAX_NUM_SEQS: "8"`,
  `RADIANCE_NUM_SPECULATIVE_TOKENS: "15"`, `RADIANCE_MAX_NUM_BATCHED_TOKENS:
  "2048"`, `RADIANCE_PREFIX_CACHE_MIB: "4096"`, `RADIANCE_GPU_HEADROOM_MIB:
  "256"`, `pin: true`, `priority: 100`, and a `fetch:` sub-map
  (`lfsSha` 64-hex, `url` HF resolve link, `marker: /models/radiance/.staged-$LFS_SHA`).
  q4 also rides a ming3-tts flex entry (priority 80, TP1). Controller carries only
  resources: `cpu 8/8`, `memory 40Gi/60Gi`, `amd.com/gpu-r9700: "2"` in BOTH maps
  (quoted, equal — kubelet rejects request≠limit on extended resources).
- Release subtree q8 `:3988-4106` — OLDER single-entry FORM (`modelPath` +
  `radianceFetch` + container `env:` list); same env bytes. The c06 test's
  `lane_env()` helper reads either shape (`charts/radiance/tests/test_ad437_c06_glimmer.py:54-62`).
- Lane facts that are contract, not cosmetics (comments in-block):
  - KV dtype `i8` on BOTH glimmer lanes — "this model's attention has no rotated
    int4 cache; the IQ4R weight quant and served id stay" (`:3894-3895`). A new
    Glimmer lane authors `i8` KV; i4r KV was refused at boot on q4 (ROUND 6).
  - Window `1048576` is the 1.5 base's TRAINED window — no rope-scaling knob
    (`:3852-3853`, `:4061-4066`).
  - Drafter: packs bundle the DFlash2 assistant; `RADIANCE_NUM_SPECULATIVE_TOKENS: "15"`
    per every published measurement (RQ7, `:4067-4076`).
  - D43 served-path law: `modelPath`/`RADIANCE_MODEL_PATH`/litellm `model` move
    together or not at all (`:4014-4018`).
  - No `RADIANCE_TP_WIRE` (dense model), no host-floor/scheduler knobs (C27 left
    them un-authored for lack of a boot print).
- Claim law: `amd.com/gpu-r9700` ONLY — RDNA3 wall history (PRs #1442/#1443
  shipped v2.12.0; merged rows cover RDNA3 bf16/int8 KV only) makes any other
  pool claim a boot-time failure class (`:3845-3851`, `:3977-3983`). The r9700
  pool is PAIR-EXCLUSIVE: exactly one 2/2 lane UP at a time. Today (AD-441
  flip): `radiance-glimmer-q4-tp2` replicas 1 (UP), q8 0; a new TP2 Glimmer lane
  booting evicts q4 — that flip is a deliberate owner act, and a both-at-1 sync
  leaves the second pod Pending (`:3934-3938`, `:4025-4030`).
- Staging gate precedent (Q2): pack files are PVC-resident, never committed;
  300Gi pack PVC ~291GiB face was an owner space word, never repo arithmetic.
  A new pack re-opens the disk question (owner leg).

## B. charts/litellm lane rows (where a new lane row goes)

`charts/litellm/values.yaml` `config.model_list`:

- Lane rows (D-P38 grammar `lane:<model>-<tp>-<window>`):
  - `lane:glimmer-q4-tp2-1m` `:664-674` and `lane:glimmer-q8-tp2-1m` `:677-687`:
    `model: hosted_vllm/muse-glimmer-30b-<class>`, `api_base:
    http://gpu-radiance-glimmer-<qN>-tp2.default.svc.cluster.local:8000/v1`,
    `api_key: none`, `timeout/stream_timeout: 7200`, `model_info.max_input_tokens:
    1048576`, `supports_reasoning: true`, `reasoning_effort_levels` 5-word set.
  - Lane rows carry NO alias key, NO fallback-chain membership, NO route rows
    (route:* retired with AD-441).
- Tier rows that ride glimmer hosts (do not touch without ruling): `Medium`
  order 1 = `muse-glimmer-30b-i4r` on q4 host (`:425-437`, id
  `medium-glimmer-q4-tp2`); `Experiment` order 1 = `muse-glimmer-30b-i8` on q8
  host (`:841-851`, id `experiment-glimmer-q8-tp2`); `ming3-tts-0.5b`/`Speak`
  bare rows ride the q4 host (`:718-722`, `:748-755`).
- The bare swift-spellbreaker precedent row: `swift-spellbreaker-q6k` `:800-804`
  — BARE model_name = served id (non-lane precedent: no TP geometry, no ruled
  window ⇒ lane grammar has nothing to slot), `api_base` at the gpu-ai
  llama-swap front, no model_info, parked-leg posture. A new Glimmer+spellbreak
  lane is a LANE (TP2, 1M window) — the glimmer lane rows are the shape to copy,
  not this one.
- Golden: `charts/litellm/tests/golden/config.yaml` is compared as parsed YAML
  (`test_config_golden.py`); re-capture recipe is printed in that file's
  `CAPTURE` string (helm render via `airouter_testlib.rendered_config`, needs
  `PATH=$HOME/.local/bin:$PATH` for helm).

## C. The swift-spellbreaker GGUF precedent (GGUF-only artifact handling)

- llama-swap catalog family `charts/llama-swap/values.yaml:231-254`
  (`swift-spellbreaker`, AD-401 C03): `enabled: false`,
  `hfRepo: "<PLACEHOLDER — owner-built Q6_K artifact upload location>"` — the
  artifact DID NOT EXIST in-repo as of 2026-12-21; Stage-A/B build rides plan
  text as owner-executable-outside-repo; a guessed URL was refused (Q5 ruling).
  Rung id `swift-spellbreaker-q6k` = served id (one stable token shared by the
  catalog rung and the litellm wire row). Model: ukisai Swift-Qwen4-35B-A3B +
  benthecarman spellbreaker attention-only edit — i.e. the existing
  "spellbreaker" in this repo is a QWEN 35B, NOT Glimmer. No Glimmer+spellbreak
  combination exists anywhere in the repo (grep `glimmer.*spell` clean except
  unrelated).
- The GGUF-only track vs .rad track precedent (swift-flash family, same file
  `:283-310`): GGUF-direct family and the radiance lane track are SEPARATE
  surfaces for the same model — the GGUF rung stays a disabled placeholder
  while the .rad lane owns enablement. That is the repo's answer to "GGUF-only
  artifact vs .rad pack": do not cross the tracks; each carries its own
  enablement gates.
- Keep-list pins for the llama-swap track: `.opencode/opencode.jsonc`
  `gpu-llama` provider models (`:582-595`, exactly the 4 keep-list ids),
  `tests/pipeline-models/surface.sh:735` `KEEP_LIST`,
  `tests/services/ad-437-consumers.sh:112` `KEEP` set,
  `charts/llama-swap/tests/test_ad437_c04_catalog.py`,
  `charts/llama-swap/tests/llama_swap_testlib.py:443-645`. A Radiance-lane-only
  change touches NONE of these — the GGUF is an import SOURCE, not a llama-swap
  rung.

## D. rad-convert / GGUF evidence in-repo (for the "GGUF-import first" ask)

- Radiance 2.x accepts GGUF containers as an accepted class: GUIDE@v2.12.0
  Troubleshooting — "use IQ8R, IQR-V4, EXL3-V3, BF16 or GGUF containers"
  (`.agents/plans/2026/2026-12-chore-gpu-model-fleet-cleanup/RESEARCH.md:401`
  [W9]; same law quoted in cf-161 RESEARCH `:202`). Radiance "can read GGUF
  containers" (cf-161 RESEARCH `:55`). So engine-side GGUF reading is evidenced;
  whether `rad-convert` has a GGUF-IMPORT mode (or whether "GGUF import" means
  serving the GGUF directly / converting GGUF→.rad) is an UPSTREAM question —
  needs research, see open_questions.
- rad-convert usage precedent (HF pack cards): cf-255 RESEARCH
  (`2026-12-cf-255-feat-swift-qwen4-35b-in-radiance/RESEARCH.md:160-217`) —
  `rad-convert` ships inside the radiance image (`build/bin/rad-convert`),
  takes a checkpoint + recipe, invoked `--cpu --max-spec 3 ...`; recipes ride
  in the HF repo (`.recipe` files); flag authority is `rad-convert --help`
  inside the image (Codeberg blocks automated fetches).
- Image: `docker.io/stilldeadcode/radiance` tag `2.13.0`, renovate-annotated,
  digest ledger in comments (`charts/radiance/values.yaml:655-670`). The
  conversion (if run in-cluster) would ride this image; no docker daemon in
  agent sessions (AGENTS hard rule) — any conversion is an owner/CI leg.
- DFlash2/mmproj/i8-i4r mentions: DFlash2 = the drafter bundled in .rad packs
  (`services/gpu/prod/values.yaml:4069`, cf-161 RESEARCH `:213`); mmproj appears
  only in llama-swap-era plan docs (vision projectors) — nothing in the
  radiance chart; the Glimmer 1.5 base carries a perception/vision encoder
  (fleet-cleanup RESEARCH `:15`) — whether a spellbreak Glimmer GGUF ships an
  mmproj/perception sidecar is a research item.

## E. Test surfaces a new glimmer lane must join (pack-pinning map)

New-lane test pins, by surface (all read-only observations):

1. `charts/radiance/tests/test_ad437_c06_glimmer.py` — the glimmer-lanes
   contract (LANES dict `:33-46`, oid pins `:164-169`, replicas pins `:98`,
   litellm row arm `:182-192`, and the repo-wide "glimmer" stray scan
   `:195-246` whose allowlist sanctions `charts/radiance/tests/test_ad437_*`,
   `tests/services/ad-437-*`, `tests/pipeline-models/surface.sh`,
   `tests/cf178-hop/surface.sh`, `tests/services/ai-router-trio.sh`,
   `charts/radiance/tests/test_cf269_prefix_cache_tier.py` — a NEW test file
   named outside those patterns trips AC1 unless the allow grows).
2. `charts/radiance/tests/radiance_testlib.py` — `GLIMMER_LANES` `:1888-1901`
   (standalone pin, deliberately NOT in `LANES`/`NEW_LANE_NAMES` because both
   glimmer lanes are parked/owner-gated); `GLIMMER_CLAIM`,
   `GLIMMER_CLAIM_COUNT = "2"`, `GLIMMER_REPLICAS = 0`, `GLIMMER_WINDOW`.
   A new lane follows the standalone-pin posture if parked.
3. `charts/radiance/tests/test_cf269_prefix_cache_tier.py:41-42` — per-lane
   prefix-cache bytes table.
4. `charts/radiance/tests/test_ad437_c27_form.py` — the fleet `models:` FORM
   grades (q4's shape is the FORM reference).
5. `charts/litellm/tests/test_alias_surface.py:294-298` — `LANE_ROW_COUNT = 7`
   census (a new lane row ⇒ 8) plus lane grammar/timeout arms;
   `charts/litellm/tests/golden/config.yaml` re-capture;
   `charts/litellm/tests/test_ad441_tier_surface.py:161` and
   `test_ad401_rows.py` name the bare-row census.
6. `tests/pipeline-models/surface.sh:1613-1618` — M8-B `LANE_SERVED` per-lane
   `RADIANCE_MAX_MODEL_LEN` table (new lane ⇒ new row; note the arm reads the
   CONTAINER env list — a `models:`-list lane needs the helper's shape checked
   against it, same dual-read the c06 testlib does).
7. `tests/services/ai-router-trio.sh:78` (`PRE_CHARTKEYS_SHA` freeze — a new
   `charts:` key changes the chart-key set ⇒ re-freeze) and `:354-390`
   surviving-seats sets.
8. `tests/services/ad-437-consumers.sh` — consumer-side KEEP sets (only if any
   llama-swap/catalog surface changes; a pure radiance lane should not touch it).
9. `tests/cf178-hop/surface.sh:287-288` — declared breakout engines set
   (served ids like `muse-glimmer-30b-i4r`; a new served id joins here).
10. `charts/radiance/tests/test_render.py`, `test_resting_lanes.py`,
    `test_serve_args.py` — parameterize over testlib lane tables; joining
    depends on whether the lane joins `LANES` (active census) or stays a
    standalone pin (glimmer posture).

Validation commands (repo law): `helm lint charts/radiance && helm template
charts/radiance` (PATH=$HOME/.local/bin:$PATH), the pytest suites per directory,
`bash tests/services/*.sh` and `tests/pipeline-models/surface.sh` per the
existing CI shapes; `aislop ci --changes` on the PR diff.

## F. Initial Deployment — the one `charts:` entry the plan must name

- Mechanism: `tests/base-appset-revision/surface.sh` — an internal `charts:`
  entry carrying `revision: <branch>` renders a generator element with
  `revision:` (no `version:`), and BOTH sources read it
  (`targetRevision: {{ dig "revision" "main" . }}`); never author as `version:`
  (flips source type, drops values.yaml — D17).
- For this run the entry is the NEW roster key the dev chunks add:
  category `gpu`, appName `<new release key, e.g. radiance-glimmer-<slug>-tp2>`,
  file `services/gpu/prod/values.yaml` (`charts:` block, `:63-315` region).
  GOTCHA for the plan: at step 3 (Initial Deployment, right after plan
  approval) that entry does not exist on the branch yet — the plan must name it
  AND the dev chunk that creates it, so `agent-deploy`'s `revision:` edit and
  the roster entry land in the same PR (either the entry is authored with the
  `revision:` line from the start, or deploy adds it before the chunk runs —
  ordering is the planner's call; flag in the plan's Open questions).
- Card facts: board AD-519, card `gY4ekz6TcBwev2QWS`, board `TNQJ2BrXenZovngTS`.

## G. MCP/cluster ids (names only)

- `readonly-gpu-kubernetes` — gpu cluster inspection (pod/pvc/replica state,
  the live r9700 pair occupancy before any ramp flip).
- `readonly-forgejo` — PR/CI reads on the prod forge (`-pr` lane).
- `global-forgejo` — PR creation (coord's explicit row).
- No admin tier needed for exploration; cluster mutations would be `admin-gpu-kubernetes`
  (owner confirmation law) — none performed.

## H. Open research needs (not answerable by grounding)

1. The published spellbreak GGUF's identity/location (HF repo, quant, size,
   lfs oid) and whether it is a Glimmer-1.5-based spellbreaker or the existing
   Qwen4-35B spellbreaker — the card's premise ("published spellbreak GGUF")
   is NOT grounded in-repo (the in-repo spellbreaker artifact is an
   owner-built Qwen4-35B placeholder that never landed). Needs research.
2. Whether `rad-convert` supports GGUF input (import mode) on the fleet image
   2.13.0, or whether "GGUF import" means engine-side direct GGUF serving —
   upstream Codeberg/docs read. Needs research.
3. Whether the spellbreak Glimmer GGUF carries an mmproj/perception sidecar and
   what the .rad lane's served-id + KV-dtype spelling should be (i8 is forced
   by the attention class; served-id law = dtype-rides-the-served-id).

## I. AD-519 post-merge PLACEHOLDER regression (2026-12-28, read-only scout; live probe skipped per owner instruction)

### 1. origin/main still carries the C01 PLACEHOLDER `fetch:` form — C04 was never merged
- `git fetch origin main` => `984e5dbfd AD-519: remove Initial Deployment revision set-back (#648)` on top of `8e99a83e6 ... (#637)`. Local branch head `eaf584af1` (C04 work) is **not** an ancestor of origin/main: `git log origin/main..HEAD` lists the whole C02–C04 series.
- `git show origin/main:services/gpu/prod/values.yaml:4141-4163`: `radiance-glimmer-spellbreak-tp2` has `app-template.models[0].RADIANCE_MODEL_PATH: "<PLACEHOLDER: built spellbreak .rad filename under /models/radiance — post-build>"` and a `fetch:` sub-map (`lfsSha`/`url` PLACEHOLDERs, `marker: /models/radiance/.staged-$LFS_SHA`); `controllers.radiance.replicas: 0`, no `initContainers:`. No `build:` anywhere.
- Local branch only (`services/gpu/prod/values.yaml:4149,4161-4166,4174-4177`): `RADIANCE_MODEL_PATH: /models/radiance/muse-glimmer-30b-spellbreak-Q4_K_M.rad`, `build: {ggufUrl, ggufSha256, arch: museglimmer, quant: Q4_K_M, output: <same real path>}`, `initContainers.radiance-build.enabled: true`, still `replicas: 0`.
- Conclusion: the merge/set-back did **not** regress a landed build form — #637 landed only the parked C01 form. The owner's `replicas: 1` scale-up therefore boots the merged PLACEHOLDER fetch form, exactly reproducing the reported `radiance-fetch mkdir ... Permission denied` (mkdir of a directory literally named `<PLACEHOLDER: ...`). The local C04 fix is unmerged, unpushed-to-main work.

### 2. Fetch FORM guard: correct on the local branch, absent on origin/main
- Local `charts/radiance/values.yaml:191` — inside `{{- range .Values.models }}` (line 190): `{{- if not .build }}` ... `{{- end }}` (line 226). Scope is the per-entry `range` dot, so `.build` is the entry's own sub-map — same key the spellbreak entry authors (`build:` at services line 4161). Guard is **not** outside the loop and not a `hasKey`/`.Values` scope error.
- `git show origin/main:charts/radiance/values.yaml:182-205`: fetch.sh multi-model FORM has **no** `if not .build` guard at all — every entry unconditionally `required`s `fetch.lfsSha/url/marker` and emits `PACK="{{ $path }}"`. There is no `radiance-build` init container (only `radiance-fetch`, lines 854-886) and no `build.sh` FORM on origin/main.
- So Q2's answer splits by ref: guard exists and is correctly scoped on HEAD; on origin/main it does not exist, so nothing skips the spellbreak entry.

### 3. Render evidence (helm 3.16.4, `helm template charts/radiance -f <extracted spellbreak block>`)
- Local block: `fetch.sh` renders to just `set -e` (zero stages); `build.sh` renders the real `OUTPUT="/models/radiance/muse-glimmer-30b-spellbreak-Q4_K_M.rad"`, `ARCH="museglimmer"`, pinned `GGUF_URL`/`GGUF_SHA256`; initContainers order is `radiance-build` (first, `sh /scripts/build.sh`, radiance:2.13.0, 2000m/8Gi) then `radiance-fetch` (`sh /scripts/fetch.sh`, curlimages/curl:8.24.0). `grep -c PLACEHOLDER` on the render = 0.
- origin/main values rendered (chart from HEAD for the values probe): `fetch.sh` emits `PACK="<PLACEHOLDER: built spellbreak .rad filename under /models/radiance — post-build>"` followed by `mkdir -p "$(dirname "$PACK")"` — the exact failing line. InitContainers: only `radiance-fetch`; no `radiance-build`.
- The C04 test file pins this: `charts/radiance/tests/test_ad519_c04_build.py:112-122, 182-210` (`test_fetch_form_skips_build_entries_entirely`, `test_spellbreak_render_build_init_and_no_placeholder`, source pin asserting no `fetch:` key and `RADIANCE_MODEL_PATH == build.output`).

### 4. Live check — NOT PERFORMED (owner instruction this round)
No `readonly-gpu-kubernetes` read was made; no live pod/Deployment/replica/log facts are claimed. The live pod state is consistent with the static evidence (merged PLACEHOLDER form at replicas 1), but that consistency is inference from the reported error string, not a live read.

### 5. Other PLACEHOLDER paths
- Sole source on origin/main: the one `services/gpu/prod/values.yaml` spellbreak entry (lines 4148, 4161-4162). No second spellbreak `models:` entry exists.
- Chart defaults are empty, not PLACEHOLDER: `charts/radiance/values.yaml:134-144` (`radianceFetch.lfsSha/url/marker: ""`, `modelPath` unauthored) — the single-model FORM's loud `-z` guard, not a writer of the PLACEHOLDER. The serve FORM takes `RADIANCE_MODEL_PATH` from env (same PLACEHOLDER value on origin/main), but `radiance-fetch` runs first and dies at `mkdir`, so serve never reached.
- No `radiance-fetch` default `RADIANCE_MODEL_PATH` exists in chart values.

### Root cause
C04 (the `build:` form + fetch-skip guard + `radiance-build` init) landed only on the unmerged local branch; origin/main merged only #637's parked C01 PLACEHOLDER `fetch:` form. Scaling the merged release to replicas 1 boots that form, whose `fetch.sh` runs `mkdir -p` on the literal PLACEHOLDER path. Fix direction (not executed): merge/land C04, keep replicas 0 until then.
## II. AD-519 post-#649 live probe (2026-12-28/29, read-only scout; PR #649 merged, live probe REQUIRED)

Scope note: section I above is superseded on its merge claim — #649 (e44840a16, "AD-519: C04 ... (#649)", 2026-12-29T01:54:29Z) IS on origin/main. The live failure is therefore NOT "C04 never merged"; it is a live cluster still rendering the pre-#649 form. Evidence below was read live on the gpu cluster via `readonly-gpu-kubernetes` (and `readonly-infra-kubernetes` for ArgoCD) at probe time; nothing was edited or committed by this scout.

### 1. STATIC — origin/main (after `git fetch origin main`, head 0b1345362 "chore(release): bump charts/radiance -> 2026.12.60")

- `git show origin/main:services/gpu/prod/values.yaml` — spellbreak block `radiance-glimmer-spellbreak-tp2:` (line 4141): `app-template.models[0].RADIANCE_MODEL_PATH: /models/radiance/muse-glimmer-30b-spellbreak-Q4_K_M.rad` (real, not PLACEHOLDER); `build: {ggufUrl: https://huggingface.co/spellbreak/Muse-Glimmer-1.5-30B-uncensored-GGUF/resolve/main/Muse-Glimmer-1.5-30B-uncensored-Q4_K_M.gguf, ggufSha256: "5bc019a92110ad1773fd7864ead3852ff8275052b085cd35d4131d8e30482cde", arch: museglimmer, quant: Q4_K_M, output: /models/radiance/muse-glimmer-30b-spellbreak-Q4_K_M.rad}`; `controllers.radiance.initContainers.radiance-build.enabled: true`; `controllers.radiance.replicas: 0`; container resources carry `amd.com/gpu-r9700: "2"` (requests cpu "8"/40Gi, limits cpu "8"/60Gi). No `fetch:` sub-map on this entry.
- `git show origin/main:charts/radiance/values.yaml` — the `{{- if not .build }}` fetch-skip guard IS present inside `{{- range .Values.models }}` (line 191, closed line 226); a `build.sh` FORM IS present (line 282, `{{- if .build }}` at 293, `required` on ggufUrl/ggufSha256/arch/quant/output); `initContainers.radiance-build` default IS present (line 1011, `enabled: false`, `sh /scripts/build.sh`, radiance:2.13.0). `radiance-fetch` default (line 947) unchanged.
- Verdict on static: merged main is correct and complete. Neither static item is missing on main.

### 2. LIVE — gpu cluster (`readonly-gpu-kubernetes`)

- Exactly ONE spellbreak Deployment: `gpu-radiance-glimmer-spellbreak-tp2` in `default` (resources_list by label `app.kubernetes.io/name=radiance` returned 8 radiance Deployments; spellbreak appears once, Age 100m, `Ready: 0/1`, `Up-to-date: 1`; no second spellbreak Deployment). Exactly ONE spellbreak pod: `gpu-radiance-glimmer-spellbreak-tp2-9c6f45fc8-67wr2`, `Init:Error`, `Ready: 0/1`, `Restarts: 4 (54s ago)` in the list snapshot.
- Live Deployment spec (resources_get apps/v1): `spec.replicas: 1` (owner scale-up — main authors 0), `generation: 12`, `observedGeneration: 12`, `metadata.annotations.argocd.argoproj.io/tracking-id: gpu-radiance-glimmer-spellbreak-tp2:...`, `deployment.kubernetes.io/revision: 9`, pod-template `checksum/configMaps: a4c259502b160895683a9219988f3b9111d7e5b92ad95611be4b7e7f497558bd`. `spec.template.spec.initContainers` = ONLY `radiance-fetch` (`sh /scripts/fetch.sh`, curlimages/curl:8.24.0) — NO `radiance-build`. The live `radiance` container shows NO `amd.com/gpu-r9700` claim (requests cpu "1"/40Gi, limits cpu "8"/60Gi) — i.e. the live template is NOT the merged-main render (which carries the "2" claim, cpu "8" requests, and radiance-build). Note: the Deployment's own `kubectl.kubernetes.io/last-applied-configuration` annotation DOES carry the gpu claim / cpu "8" and `replicas: 0`, so the live spec has diverged even from its last-applied record — recorded as observed, cause not determined by this read.
- Live pod (pods_get): `phase: Pending`, `initContainerStatuses[0] = radiance-fetch`, `state.terminated exitCode 1`, `restartCount: 4`, lastState terminated exitCode 1; `radiance` container waiting `PodInitializing`. `pods_log(container=radiance-fetch)` tail: exactly `mkdir: can't create directory '<PLACEHOLDER: built spellbreak .rad filename under /': Permission denied` (the `dirname` of the literal PLACEHOLDER path, truncated by shell word-splitting on the space — the same failure as reported).
- Live ConfigMap `gpu-radiance-glimmer-spellbreak-tp2` (resources_get v1 ConfigMap): data keys = `fetch.sh`, `serve.sh` ONLY — no `build.sh`. `fetch.sh` is the fleet FORM with `PACK="<PLACEHOLDER: built spellbreak .rad filename under /models/radiance — post-build>"`, `LFS_SHA="<PLACEHOLDER: built .rad lfsSha — post-build sha256>"`, `URL="<PLACEHOLDER: built spellbreak .rad URL — owner HF upload location>"`, then `mkdir -p "$(dirname "$PACK")"`. That is byte-for-byte the pre-#649 render (see `git show e44840a16^:services/gpu/prod/values.yaml` spellbreak block: PLACEHOLDER `RADIANCE_MODEL_PATH` + `fetch:` sub-map, no `build:`).
- Conclusion on live: the cluster is serving a pre-#649 render. #649's fix is on main but has not been applied to this release (no `build.sh`, no `radiance-build` init, PLACEHOLDER fetch, stale checksum a4c259… vs the origin/main render's 4a21ed35…).

### 3. ARGO

- No readonly ArgoCD API surface was available to this scout: `readonly-infra-kubernetes` lists only `default/kube-*`/`system-upgrade` namespaces and Applications named `infra-*` (12 items, all `infra-*`/`system-upgrade-controller`); `resources_get` for `Application/gpu-radiance-glimmer-spellbreak-tp2` in `default` and `argocd` returned 404 NotFound on both clusters, and no `argocd` namespace is visible via either MCP. The gpu cluster DOES carry the `gpu-appset` ApplicationSet (generation 285, tracking-id `gpu:argoproj.io/ApplicationSet:default/gpu-appset`) with the `radiance-glimmer-spellbreak-tp2` charts entry present. Sync status / target revision for this Application could NOT be read — stated as unavailable, not inferred. (The Deployment's `argocd.argoproj.io/tracking-id` annotation and the stale live render are the only Argo-side evidence available.)

### 4. Render check — `helm template charts/radiance` with the origin/main spellbreak block extracted

- Extracted the `radiance-glimmer-spellbreak-tp2:` subtree from `git show origin/main:services/gpu/prod/values.yaml` (yaml parse) and rendered `helm template gpu-radiance-glimmer-spellbreak-tp2 charts/radiance -f <extracted> --set domain=spencerslab.com --set clusterName=gpu` (worktree chart is byte-identical to origin/main: `git diff origin/main -- charts/radiance/values.yaml services/gpu/prod/values.yaml` empty). rc=0.
- Rendered ConfigMap keys: `build.sh`, `fetch.sh`, `serve.sh`. `grep -c PLACEHOLDER` = 0. `fetch.sh` contains NO stage for the build entry (skip guard works; it does not contain the real .rad path either — expected, build entries get no fetch stage). `build.sh` contains the pinned HF `ggufUrl` and sha256. Deployment: `replicas: 0`, initContainers = `radiance-build` (`sh /scripts/build.sh`) then `radiance-fetch` (`sh /scripts/fetch.sh`), `amd.com/gpu-r9700: "2"` present, `checksum/configMaps: 4a21ed35161ef2e99aa10ecd7fcc9fda6b9a207c6900ea6c9c4248afc113c4c2`.
- So the merged-main render is clean; the live render (checksum a4c259…) is a different, older render.

### Root cause

Merged main (#649) is correct — `build:` + fetch-skip guard + `radiance-build` all present, and a fresh `helm template` from the merged block renders clean with zero PLACEHOLDERs. The live gpu release has not picked up #649: its ConfigMap, Deployment template, and pod are the pre-#649 PLACEHOLDER `fetch:` render, so scaling to replicas 1 boots `radiance-fetch` against a literal `<PLACEHOLDER: ...>` path and dies at `mkdir`. Next step is ArgoCD-side: confirm the `gpu-radiance-glimmer-spellbreak-tp2` Application sync state / target revision and sync it to main (replicas stay 0 in main; the scale-to-1 flip is the owner's act after the sync). No code fix is indicated by this probe; if the Application already reports Synced to a #649-or-later revision, the divergence is in the ApplicationSet's values path rather than the chart/values.

## III. AD-519 live re-probe — ArgoCD not syncing (2026-12-29, read-only scout; supersedes II's "Argo unavailable")

### 1. STATIC SOURCE PATH — one values file, `targetRevision: main`, no override

- There is NO `services/gpu/prod/appset.yaml`. The ApplicationSet source is `services/gpu/prod/templates/appset.yaml` (kind ApplicationSet `gpu-appset`, generation 285 live). It renders one Application per `charts:` entry in `services/gpu/prod/values.yaml` via the base-chart generator; the spellbreak roster entry is `services/gpu/prod/values.yaml:326` (`radiance-glimmer-spellbreak-tp2: chart: radiance, namespace: default` — the local replicas-flip branch has no `revision:` line on it, unlike the Initial-Deployment authoring noted in section F; the branch is `ad-519-replicas-flip`, head `909ad1b90`).
- Sources (appset.yaml:91-137): first source `services` ref `targetRevision: main` (line 92); third source is the chart source `path: services/gpu/prod` (`$servicePath`, line 99), `targetRevision: {{ $targetRevision }}` where `$targetRevision` is `main` for prod (line 53), `helm.valueFiles: ["values.yaml"]` only (line 108-109, `$serviceValuesFile` = `services/gpu/prod/values.yaml`) plus optional `services.gpu.customValuesUrls` annotation URLs (lines 110-114, not present in the generated Application). Fourth source is the `base` chart, `targetRevision: {{ $baseChartVersion }}` (1.0.198), same single `values.yaml`.
- No second/per-release values file exists (`services/gpu/prod/` contains only `values.yaml` and `Chart.yaml`), and no `values:` override appears in the generated spellbreak Application: its `helm.valuesObject` is exactly the `radiance-glimmer-spellbreak-tp2:` subtree extracted from `services/gpu/prod/values.yaml` (see §3 — stale because the last generation/sync predates #649, not because of a second file). The local `services/gpu/prod/values.yaml:4141` spellbreak subtree on this branch (the #649 form) carries `build: {ggufUrl, ggufSha256, arch: museglimmer, quant: Q4_K_M, output: /models/radiance/muse-glimmer-30b-spellbreak-Q4_K_M.rad}`, `initContainers.radiance-build.enabled: true`, and `replicas: 1` only because this branch IS the PR #652 replicas flip (`909ad1b90`); `origin/main` at probe time (`bf62f326b`, after `git fetch`) has the identical block with `replicas: 0`.
- Verdict on (b): ruled out. No values-path override re-introduces PLACEHOLDER. The PLACEHOLDER reaches the cluster only because the Application's desired state was generated/synced from a pre-#649 revision.

### 2. LIVE — gpu cluster (`readonly-gpu-kubernetes`, re-read 2026-12-29 ~02:11Z)

- Deployment `default/gpu-radiance-glimmer-spellbreak-tp2`: `spec.replicas: 1` (manual scale-up, see §3), `generation: 12`, `observedGeneration: 12`, `deployment.kubernetes.io/revision: 9`, `argocd.argoproj.io/tracking-id: gpu-radiance-glimmer-spellbreak-tp2:apps/Deployment:default/...`. Pod template: `checksum/configMaps: a4c259502b160895683a9219988f3b9111d7e5b92ad95611be4b7e7f497558bd` (pre-#649, cf. §2 of section II), initContainers = ONLY `radiance-fetch` (`sh /scripts/fetch.sh`, `curlimages/curl:8.24.0`) — no `radiance-build`. Live `radiance` container resources: requests `cpu: "1"` / `40Gi`, limits `cpu: "8"` / `60Gi`, NO `amd.com/gpu-r9700` claim in either map.
- Divergence from last-applied: `kubectl.kubernetes.io/last-applied-configuration` on the same Deployment still carries the Argo-applied render — `replicas: 0`, requests `cpu: "8"` + `amd.com/gpu-r9700: "2"`, limits `cpu: "8"` + `amd.com/gpu-r9700: "2"`, same checksum `a4c259…`. So live spec was hand-edited after the last Argo apply (replicas 0→1 and GPU claim/cpu-request stripped — consistent with a manual `kubectl scale` plus a manual resource patch to fit the pod; the 02:10:50 event shows the pod first FailedScheduling `Insufficient cpu` before assignment). Argo has not reverted it, which is itself evidence for §3: no automated/selfHeal correction ran.
- ConfigMap `default/gpu-radiance-glimmer-spellbreak-tp2`: keys `fetch.sh`, `serve.sh` ONLY — no `build.sh`. `fetch.sh` contains the pre-#649 fleet FORM with `PACK="<PLACEHOLDER: built spellbreak .rad filename under /models/radiance — post-build>"`, `LFS_SHA="<PLACEHOLDER: built .rad lfsSha — post-build sha256>"`, `URL="<PLACEHOLDER: built spellbreak .rad URL — owner HF upload location>"`, then `mkdir -p "$(dirname "$PACK")"`. 4 PLACEHOLDER occurrences total.
- Pod `gpu-radiance-glimmer-spellbreak-tp2-9c6f45fc8-492bl` (newest; `pod-template-hash=9c6f45fc8`, matches Deployment revision 9): `Pending`, `Init:Error`, `radiance-fetch` restartCount 3, `radiance` waiting `PodInitializing`. `pods_log(container=radiance-fetch)` is exactly one line: `mkdir: can't create directory '<PLACEHOLDER: built spellbreak .rad filename under /': Permission denied` — the `dirname` of the literal PLACEHOLDER path, word-split at the space. No `radiance-build` log exists because the init container does not exist in the live template.

### 3. ARGO — reachable on the gpu cluster itself (not infra); last sync predates #649

- The Application lives in namespace `default` on the gpu cluster (`readonly-gpu-kubernetes`): `argoproj.io/v1alpha1 Application/gpu-radiance-glimmer-spellbreak-tp2`, generation 75, `status.sync.status: OutOfSync`, `status.health.status: Progressing` (since the manual 0→1 scale at 02:04:45Z), `status.operationState.phase: Succeeded`, `finishedAt: 2026-12-29T01:45:31Z`. The `argocd` namespace read returned 404 — ArgoCD CRs are served from `default` on this cluster; the infra-cluster read was therefore unnecessary and is not claimed.
- Sync history (event log + `status.history`): manual syncs by `mcp-bot`/`tms@spencerslab.com` to `984e5dbfd` (01:12:59Z, #648) at 01:14:15Z and 01:17:59Z, then to `a7390224f` (01:44:14Z, #650) at 01:45:29Z/01:45:31Z. #649 `e44840a16` merged at **01:54:29Z** — 9 minutes AFTER the last sync. No sync operation has run since. The Application's desired `helm.valuesObject` still carries the pre-#649 subtree (`RADIANCE_MODEL_PATH: <PLACEHOLDER: ...>`, `fetch: {lfsSha/url PLACEHOLDER, marker}`, `replicas: 0`, no `build:`), i.e. the last generated desired state is the C01 parked form.
- `spec.syncPolicy` on the spellbreak Application is ONLY `{syncOptions: [CreateNamespace=true, ServerSideApply=false, RespectIgnoreDifferences=true]}` — there is NO `automated` block. The same holds for sibling `gpu-radiance-glimmer-q4-tp2` (Synced, Healthy, last revision `f62cb0e1a`). This matches `services/gpu/prod/templates/appset.yaml:138-143`: `automated: {prune: true, selfHeal: true}` is emitted only when the cluster annotation `services.gpu.selfHeal` defaults to / equals `"true"`; its absence on every gpu Application means the gpu cluster's `services.gpu.selfHeal` annotation is set to something other than `true` (the exact annotation value was not read — Secret/cluster-annotation reads were not needed to establish the consequence, and none is claimed). Consequence: nothing auto-syncs a merged `main` change; every release needs a manual sync, and manual live edits (replicas, resources) are never self-healed.
- Verdict on (a): confirmed. (c) ruled out: the chart guard (`charts/radiance/values.yaml:191`, `{{- if not .build }}`) and `build.sh` FORM (line 282) are on `origin/main` and render clean (section II §4); the live template simply never received them.

### Root cause

(a) ArgoCD not syncing. #649 merged cleanly to `main` (01:54:29Z), but the gpu cluster's Applications carry no `automated` syncPolicy, and the spellbreak Application's last manual sync was 01:45:31Z to pre-#649 revision `a7390224f`. The live ConfigMap/Deployment/pod are therefore still the C01 PLACEHOLDER `fetch:` render; the owner's manual scale to 1 (02:04:45Z, plus a manual resource patch stripping the GPU claim) booted `radiance-fetch` against a literal `<PLACEHOLDER: ...>` path. This is not a replicas problem and not a chart/values defect.

### Concrete fix direction (not executed — read-only scout)

1. Manually sync Application `gpu-radiance-glimmer-spellbreak-tp2` (namespace `default`, gpu cluster) to current `main` (≥ `e44840a16` / `bf62f326b`). That one sync regenerates the desired state from the fixed values, applies `build.sh` + `radiance-build` init, restores `replicas: 0` and the `amd.com/gpu-r9700: "2"` / cpu-`8` resources, and resets the manual edits.
2. Verify post-sync: ConfigMap gains `build.sh`, `grep -c PLACEHOLDER` = 0, pod-template `checksum/configMaps` changes from `a4c259…` to the merged render `4a21ed35…`, initContainers are `radiance-build` then `radiance-fetch`, Application reports Synced/Healthy.
3. Only then flip replicas to 1 (owner act; PR #652 left alone — do not merge it; a manual sync of `main` reverts replicas to 0, so the flip must come after the sync, not before).
4. Optional fleet-level follow-up (owner decision, not a code fix): investigate why `services.gpu.selfHeal` is not `"true"` on the gpu cluster — with `automated` off, every merge waits for a manual sync and manual live edits drift uncorrected, exactly as seen here.

## IV. AD-519 live re-probe after owner's manual sync — sync applied, but to pre-#649 revision (2026-12-29, read-only scout; live probe REQUIRED, `readonly-gpu-kubernetes`)

Probe time ~02:32Z (pod `Age: 54s` in the list read; `radiance-fetch` last terminated 02:32:51Z). All reads live; nothing edited.

### 1. Deployment `default/gpu-radiance-glimmer-spellbreak-tp2` (resources_get apps/v1)

- `spec.replicas: 1` (live, hand-scaled), `generation: 15`, `observedGeneration: 15`, `deployment.kubernetes.io/revision: 11`. Status: `replicas: 1`, `unavailableReplicas: 1`, `updatedReplicas: 1`, last condition `MinimumReplicasUnavailable` at 02:32:10Z.
- Pod-template `checksum/configMaps: a4c259502b160895683a9219988f3b9111d7e5b92ad95611be4b7e7f497558bd` — STILL the stale checksum, NOT the merged-main render `4a21ed35…`.
- `spec.template.spec.initContainers` (as rendered, live): exactly ONE — `radiance-fetch`, `image: docker.io/curlimages/curl:8.24.0`, `imagePullPolicy: IfNotPresent`, `command: [sh, /scripts/fetch.sh]`. NO `radiance-build`.
- Serve container: `radiance`, `image: docker.io/stilldeadcode/radiance:2.13.0`, `imagePullPolicy: IfNotPresent`, `command: [sh, /scripts/serve.sh]`; live resources requests cpu `1` / 40Gi, limits cpu `8` / 60Gi, NO `amd.com/gpu-r9700` claim (the hand-edited live spec, cf. §4).
- `kubectl.kubernetes.io/last-applied-configuration` on the same Deployment still carries the Argo-applied render: `replicas: 0`, requests cpu `8` + `amd.com/gpu-r9700: "2"`, limits cpu `8` + claim `"2"`, same checksum `a4c259…`. So the live spec still diverges from the last Argo apply (replicas/resources hand-edited after it).

### 2. ConfigMap `default/gpu-radiance-glimmer-spellbreak-tp2` (resources_get v1)

- Keys: `fetch.sh`, `serve.sh` ONLY — `build.sh` is NOT present.
- `fetch.sh` is the PLACEHOLDER PACK form, not the build-entry no-op (`set -e` only). Relevant lines, verbatim:
  ```
  set -e
  PACK="<PLACEHOLDER: built spellbreak .rad filename under /models/radiance — post-build>"
  LFS_SHA="<PLACEHOLDER: built .rad lfsSha — post-build sha256>"
  URL="<PLACEHOLDER: built spellbreak .rad URL — owner HF upload location>"
  MARKER="/models/radiance/.staged-$LFS_SHA"
  if [ -z "$PACK" ] || [ -z "$LFS_SHA" ] || [ -z "$URL" ] || [ -z "$MARKER" ]; then
    echo "radiance staging: missing pack scalars for $PACK — models entry must author fetch lfsSha/url/marker"
    exit 1
  fi
  mkdir -p "$(dirname "$PACK")"
  ```
  The `mkdir -p "$(dirname "$PACK")"` is the line that fails (see §3). `serve.sh` likewise embeds the PLACEHOLDER `RADIANCE_MODEL_PATH` (not reached — init fails first).

### 3. Pod `gpu-radiance-glimmer-spellbreak-tp2-9c6f45fc8-5zpnz` (pods_get + pods_log)

- `phase: Pending`, `pod-template-hash=9c6f45fc8`. Init `radiance-fetch`: ready false, `restartCount: 3`, terminated `exitCode: 1` (last 02:32:51Z, previous 02:32:23Z), `imageID: docker.io/curlimages/curl@sha256:7e4453d5b75226300a567e6b7b865d8c0da503d1550bbf5cd57849d69c8d9d4c` (containerd imageID = config digest; the fetch image DID pull/start — no ImagePullBackOff). Serve container `radiance`: waiting `PodInitializing`, `imageID: ""` (never started).
- `pods_log(container=radiance-fetch)` tail is exactly one line:
  `mkdir: can't create directory '<PLACEHOLDER: built spellbreak .rad filename under /': Permission denied`
  (`dirname` of the literal PLACEHOLDER path, word-split at the space, then `mkdir` as uid 65532 on `/`.)
- `pods_log(container=radiance-build)` => unavailable: `container radiance-build is not valid for pod …` — there is no such container in the live template (see §1), so no build log exists.
- Stale-image read: no digest pin is readable on the live spec (tags only, §5). The live fetch imageID above is the only image identity readable; whether it matches the chart comment's amd64 manifest digest `sha256:3fb7e13e…` cannot be decided from this read (imageID is a config digest, not the manifest digest) — stated as not determined, not as stale.

### 4. Application `default/gpu-radiance-glimmer-spellbreak-tp2` (resources_get argoproj.io/v1alpha1, gpu cluster)

- `status.sync.status: OutOfSync`, `status.health.status: Progressing` (lastTransition 02:32:10Z), `reconciledAt: 2026-12-29T02:31:34Z`. `spec.syncPolicy` = syncOptions only (`CreateNamespace=true, ServerSideApply=false, RespectIgnoreDifferences=true`) — NO `automated` block (as in §3 of section III).
- `status.operationState.phase: Succeeded`, `finishedAt: 2026-12-29T02:31:34Z`, initiatedBy `tms@spencerslab.com`, message `successfully synced (all tasks run)`. Sync result: ConfigMap `unchanged`, Service `unchanged`, Deployment `configured`. Revisions applied: `f62cb0e1aad04b6842213d0a3e64a1385fcf86fd` (both sources, `targetRevision: main`).
- History tail: id 6 `mcp-bot` 02:12:12Z → `f62cb0e1a…`; id 7 `tms@spencerslab.com` 02:31:34Z → `f62cb0e1a…` (the owner's manual sync). The owner's sync DID run and DID apply — it applied the `f62cb0e1a` desired state.
- Why that is pre-#649: `git log origin/main` (fetched, tip `bf62f326b`) orders `f62cb0e1a` (#645) BELOW `e44840a16` (#649, the build: FORM + fetch-skip fix); `git merge-base --is-ancestor e44840a16 f62cb0e1a` => NOT an ancestor. `git show f62cb0e1a:services/gpu/prod/values.yaml` spellbreak block is the PLACEHOLDER `fetch:` form; `git show origin/main:…` is the `build:` form (`output: /models/radiance/muse-glimmer-30b-spellbreak-Q4_K_M.rad`, real `RADIANCE_MODEL_PATH`, `initContainers.radiance-build.enabled: true`, `replicas: 0`). The Application's `spec.sources[].helm.valuesObject` (the ApplicationSet-generated desired state, frozen at generation) still carries the PLACEHOLDER subtree (`RADIANCE_MODEL_PATH: <PLACEHOLDER…>`, `fetch: {lfsSha/url PLACEHOLDER}`, `replicas: 0`, no `build:`) — so even a "successful" sync to `f62cb0e1a` reproduces the stale render. `status.sync.comparedTo.sources[].helm.valuesObject` is identical PLACEHOLDER. Root mechanism: the sync resolved `main` to `f62cb0e1a` (the ApplicationSet generation / repo-cache behind it predates the #649 merge), i.e. the sync applied a stale `main`, not a stale image. The `OutOfSync` that remains is the live hand-edit (replicas 1, cpu-1, no GPU claim vs desired replicas 0, cpu 8 + claim `"2"`).
- Not read: whether ArgoCD's repo-server cache is the cause of resolving `main` to `f62cb0e1a` (no repo-server read was available/needed to establish the applied revision); stated as unproven mechanism, applied-revision fact is proven by `status.history`/`operationState`.

### 5. Stale-image hypothesis — chart pins (repo read, `charts/radiance/values.yaml`)

- Serve + build: `repository: docker.io/stilldeadcode/radiance`, `tag: "2.13.0"`, `pullPolicy: IfNotPresent` (lines 749–751, 1021–1023) — tag pin only, NO digest field (chart comment: "DIGEST LEDGER … NO digest field"). Fetch: `repository: docker.io/curlimages/curl`, `tag: "8.24.0"`, `pullPolicy: IfNotPresent` (lines 958–960; the comment carries an amd64 manifest-digest ledger line, but the rendered spec has no digest).
- So a cached node image under the same tag IS possible in principle (`IfNotPresent` reuses a locally cached image), and the live spec carries no digest that would rule that out. BUT the hypothesis does not fit the failure: `radiance-fetch` is not a radiance binary — it runs `sh /scripts/fetch.sh`, a ConfigMap script (proven: it started, pulled, and executed, logging the shell `mkdir` error). The error is produced by the stale ConfigMap's PLACEHOLDER `PACK` value, which any curl image version would hit identically. A stale radiance image is irrelevant until `radiance-build`/`radiance-fetch` (both ConfigMap-driven) render correctly, and the serve container never even started (`imageID: ""`, `PodInitializing`). Live evidence RULES OUT a stale image as the cause of this error; the cause is the stale desired-state render applied by the sync to `f62cb0e1a`.

### Root cause (this probe)

The owner's manual sync succeeded (02:31:34Z, `Succeeded`, Deployment `configured`) but ArgoCD applied `main` as resolved to `f62cb0e1a` — a pre-#649 revision — so the live ConfigMap/Deployment/pod are still the PLACEHOLDER `fetch:` render (checksum `a4c259…`, no `build.sh`, no `radiance-build`). Scale-to-1 boots `radiance-fetch` against the literal `<PLACEHOLDER: …>` path and dies at `mkdir`. Not a stale image (see §5), not a chart/values defect on `origin/main` (the #649 block renders clean — section II §4). Fix direction (not executed): refresh/re-sync the Application (or its ApplicationSet generation) so `main` resolves past `e44840a16`, verify ConfigMap gains `build.sh` + zero PLACEHOLDERs and checksum becomes `4a21ed35…`, then flip replicas — the live replicas-1 hand-edit and the GPU-claim/cpu-1 resource patch will be reverted by a correct sync.

## K. AD-519 `rad-convert` `.gguf.part` failure — build FORM vs C03 import.sh (2026-12-28, read-only scout; all refs `origin/main`)

### 1. `charts/radiance/values.yaml` build.sh FORM, end to end

- Download target is a temp *file*, not a temp directory: `GGUF="$(dirname "$OUTPUT")/.$(basename "$OUTPUT").gguf.part"` (`charts/radiance/values.yaml:310`). With the spellbreak `build.output` `/models/radiance/muse-glimmer-30b-spellbreak-Q4_K_M.rad` (`services/gpu/prod/values.yaml:4165`, `origin/main`), that expands to `/models/radiance/.muse-glimmer-30b-spellbreak-Q4_K_M.rad.gguf.part` — byte-for-byte the path in the reported error (`E /models/radiance/.muse-glimmer-30b-spellbreak-Q4_K_M.rad.gguf.part/model.safetensors.index.json: Not a directory`).
- Download: `curl --fail --location --retry 5 --retry-delay 10 --continue-at - --output "$GGUF" "$GGUF_URL"` (`values.yaml:313`; rc 33 tolerated at :314, other non-zero exits). Resume (`--continue-at -`) writes into the `.gguf.part` file itself; there is **no rename/`mv` anywhere** in the FORM.
- Hash gate on the `.part` file, before conversion: bare `sha256sum`, else `busybox sha256sum`, compared to `GGUF_SHA256` (`values.yaml:318-329`); mismatch exits 1.
- Conversion receives the **`.part` file itself**, never a renamed file: `rad-convert --arch "$ARCH" -o "$OUTPUT" "$GGUF"` (`values.yaml:333`) — `--arch` first, `-o` second, input positional last. Output is `$OUTPUT` (the `.rad`, :300). On success: `[ -s "$OUTPUT" ]` check (:339), `rad-info "$OUTPUT"` (:343), `touch "$MARKER"` (`$OUTPUT.built`, :305/:347), then `rm -f "$GGUF" "$LOG"` (:348). Marker-skip is `if [ -f "$MARKER" ] && [ -f "$OUTPUT" ]` (:306) and is independent of the `.part` name.

### 2. `containers/radiance-glimmer-import/import.sh` (C03) — the invocation that read the GGUF (731 tensors)

Recorded evidence: DECISIONS.md:28 + STATE.json:20-26 — Forgejo run 3908 read the Q4_K_M GGUF (731 tensors, arch `muse-glimmer`, `gguf_ftype_15`) and failed only on `no architecture plugin claims 'muse-glimmer'` (plugins named `museglimmer`). Differences from the build FORM:

| Aspect | import.sh (C03, worked) | build.sh FORM (C04, fails) |
|---|---|---|
| Input path | `$WORK_DIR/$SELECTED` = `/work/Muse-Glimmer-1.5-30B-uncensored-Q4_K_M.gguf` — real HF filename, ends `.gguf` (`import.sh:207-211, 221`) | `…/.muse-glimmer-30b-spellbreak-Q4_K_M.rad.gguf.part` — hidden temp file, ends `.part` (`values.yaml:310`) |
| Binary | `/opt/radiance/bin/rad-convert` (`import.sh:15, 231`) | bare `rad-convert` on PATH (`values.yaml:333`) |
| Flag order | `set -- "$RAD_CONVERT" "$INPUT"` then `-o "$OUTPUT"` appended, then `--arch "$ARCH"` appended (`import.sh:231-240`) — input first, flags after | `rad-convert --arch "$ARCH" -o "$OUTPUT" "$GGUF"` (`values.yaml:333`) — flags first, input last |
| Working dir | `$WORK_DIR` default `/work` (`import.sh:12`) | `dirname "$OUTPUT"` = `/models/radiance` (`values.yaml:310`) |
| Download | plain `curl -fL -o`, no `--continue-at`, no sha256 gate (hash only printed, :217) (`import.sh:208`) | resume download into `.part` + sha256 gate before convert (`values.yaml:313, 318-329`) |
| Extra flags | help-gated, conditionally added: `--recipe`, `--draft-model`, `--tokenizer`, `--chat-template` — none present in the C02/C03 defaults, so none added (`import.sh:244-304`) | none |

The flag-order difference is very likely immaterial (getopt-style parsing accepts either order; unproven in-repo). The input **extension** is the only difference that explains the observed error.

### 3. What rad-convert does with a non-`.gguf` input — proven vs inferred

- **PROVEN (this failure):** given the `.gguf.part` *file*, `rad-convert` did not read it as a GGUF and did not report "not a GGUF file" / "file not found". It appended `/model.safetensors.index.json` to the path and tried to open that inside the file → `Not a directory`. So a non-`.gguf` path is routed into a safetensors/HF-directory input branch that expects a directory containing `model.safetensors.index.json`.
- **PROVEN (positive control, run 3908):** given a path ending `.gguf`, the same binary read 731 tensors and reached arch-plugin dispatch (DECISIONS.md:28; STATE.json:23). So `.gguf` suffix ⇒ GGUF reader; non-`.gguf` suffix ⇒ directory/safetensors reader. The dispatch keys on the path suffix, not on magic bytes (the `.part` file's first bytes are GGUF, yet it was not sniffed) and not on `-d` existence (the path exists as a file, yet it was treated as a directory).
- **PROVEN (repo docs, pre-2.13 fork only):** RESEARCH.md:68-69 — fork `docs/TOOLS.md` says rad-convert "Packs a `.gguf`, `.safetensors`, `index.json`, or Hugging Face checkpoint directory". This corroborates the directory branch existing, but is 2.1-lineage, not 2.13.0.
- **INFERRED, not proven:** that the exact dispatch is a suffix test (vs. a whitelist of known extensions, or a "not `.gguf` and not `.safetensors` ⇒ directory" fallback). No 2.13.0 source/`--help` dump in the repo states the input-format dispatch, and no `--format`/`--input-format` flag is evidenced anywhere (RESEARCH.md:56-74 flag surface is UNCONFIRMED for 2.13.0). The live error + run-3908 control together are strong behavioural evidence for suffix dispatch, but the internal mechanism is inference.
- No repo file (RESEARCH.md, EXPLORE.md, chunks/C04.md:124, tests) mentions the `.gguf.part` name as a rad-convert hazard; chunks/C04.md:287 only warns to keep `.gguf.part` out of the fetch FORM's `.staged-*` marker namespace.

### 4. Minimal fix direction

- **Rename after download, before convert** (preferred): keep the `.gguf.part` download + resume exactly as-is (resume depends on curl writing repeatedly into that one file; the marker-skip at :306 and the `.staged-*` namespace concern at chunks/C04.md:287 are both unaffected by a post-download rename). After the sha256 gate passes, `mv` the `.part` file to a sibling whose name ends in `.gguf` (e.g. `…/.muse-glimmer-30b-spellbreak-Q4_K_M.rad.gguf`), re-run the sha256 check against the renamed file (cheap belt; `mv` is same-inode, so content cannot change — the re-check guards only against a botched rename), then invoke `rad-convert` on the `.gguf` name and `rm` that file on success. This restores the exact input shape run 3908 proved works, with the smallest diff: one rename + one re-check around :329-333, no flag changes.
- **Rejected as primary:** renaming the download target to a `.gguf` name from the start. It also works for the converter, but it discards the atomic `.part` convention (a killed download leaves a plausible-looking `.gguf` that only the sha256 gate saves) and touches the resume path that already works. Acceptable only if the re-check is kept.
- **Rejected:** passing an explicit input-format flag — none is evidenced for 2.13.0 (see §3); inventing one risks a second boot failure.
- Test impact: `charts/radiance/tests/test_ad519_c04_build.py:139` pins the exact string `rad-convert --arch "$ARCH" -o "$OUTPUT" "$GGUF"` and :144-145 pins sha256-before-rad-convert; both will need updating to the renamed variable/sequence (test-only change, no behaviour assertion lost).

### Root cause

The C04 build FORM downloads the GGUF to a hidden temp file ending `.gguf.part` and hands that file directly to `rad-convert` (values.yaml:310 → :333, no rename). `rad-convert` dispatches input format on the path suffix: `.gguf` → GGUF reader (proven by run 3908, 731 tensors), anything else → safetensors/HF-directory reader, which looks for `<path>/model.safetensors.index.json` inside the file → `Not a directory`, rc=1. The download itself succeeded (owner report; sha256 gate at :318-329 passed, otherwise the FORM would have exited before :333). Fix: rename the verified `.part` file to a `.gguf` name (and re-check its sha256) before the `rad-convert` call.

## L. AD-519 `rad-convert` quantisation-descriptor failure — `museglimmer` / `gguf_ftype_15` (2026-12-28/29, read-only scout; no web search — repo evidence was not empty)

Scope: after the `.gguf` rename fix, the live failure is now
`E no architecture plugin claims 'museglimmer' at quantisation 'gguf_ftype_15'. 'museglimmer' is served at: (unquantised), compressed-tensors.`
Current invocation (origin/main `charts/radiance/values.yaml` build.sh FORM, after the rename fix):
`rad-convert --arch "$ARCH" -o "$OUTPUT" "$GGUF_FILE"` — no `--quant`, `--recipe`, `--format`, `--dequant` or `--fp16` flag.
`containers/radiance-glimmer-import/import.sh` (lines 231–304) likewise gates only `-o/--output`, `--arch`, `--recipe`, `--draft-model`, `--tokenizer`, `--chat-template` on the captured `--help`; it has **no `--quant` handling at all**. The Dockerfile (`FROM docker.io/stilldeadcode/radiance:2.13.0`, `USER 65532`, `ENTRYPOINT ["/bin/sh", "/opt/glimmer-import/import.sh"]`) adds no flag surface.

### 1. What the repo knows about rad-convert quantisation / `--help`

- **No captured 2.13.0 `--help` dump exists in the repo.** RESEARCH.md:16, :112–117, :270–275: "no `rad-convert --help` dump was retrieved in any source", flag surface "UNCONFIRMED for 2.13.0 / `muse_glimmer`". The only positive 2.13.0 flag facts are second-hand: `--arch ID` (DECISIONS.md:28, run 3865 capture) and unconditional `-o`/`--arch` in the C04 FORM (chunks/C04.md:86–87, QUESTIONS.md:24, run 3865/3908). No repo file shows `--quant`, `--format`, `--dequant`, `--fp16` for 2.13.0.
- **Pre-2.13 fork surface only** (RESEARCH.md:60–74, `rkcth/radiance` 2.1-lineage, `docs/TOOLS.md`): `--recipe`, **`--quant`**, `--list-quantizers`, `--draft-model`, `--add`, `--tokenizer`/`--tokenizer2`/`--chat-template`, `--imatrix`, `--set`, `--max-ctx`/`--max-tok`, `--kv-cache-dtype bf16|i8`, `--gpus`, `--reuse C --in-place [--replace]`; "Packs a `.gguf`, `.safetensors`, `index.json`, or Hugging Face checkpoint directory"; "Unmatched weights keep their checkpoint encoding"; quantiser list includes `ggml` (19 llama.cpp K-/I-quant formats). RESEARCH.md:72 explicitly: no `--lora` / `--protect-edited` in that list. This cannot prove or refute a 2.13.0 flag in either direction.
- **2.9.0-era docs** (cf-255 RESEARCH, `docs/QWEN4-35B.md`): exact invocation uses `--cpu --max-spec 3 --kernels … --kv-cache-dtype i8 --recipe … -o`, `--reuse` + `--draft-model`, and `--quant 'blk.*.ple_ngram.weight=cast:dtype=bf16'` — i.e. there `--quant` is a **per-weight override expression**, not shown as a global output-quant selector. `--lora` exists by 2.6.0 only as `--reuse <existing .rad> --lora <adapter>` (RESEARCH.md:75–81).
- **`rad-info` output: not captured anywhere in the repo.** Only its expected grep surface is authored: import.sh:367–375 greps `architecture|quant|context|chat-template|drafter` plus `mmproj|vision` in the import log; C02.md:108–121 same (architecture / quant / context / chat-template / drafter presence, "report what `rad-info` says, do not assert expected values"). So "rad-info prints it" (the error hint) is **unproven in-repo**: whether `rad-info` prints the quantisation descriptor, and in what spelling, is itself a probe result. The hint's plain meaning, as written in the error: dispatch is keyed on the `(arch, quantisation-descriptor)` pair; `museglimmer` plugins exist only for descriptors `(unquantised)` and `compressed-tensors`; `gguf_ftype_15` is a descriptor no plugin claims — either the input's descriptor is unserved, or the container was written before the descriptor was recorded (in which case `rad-info` is the tool that would show what was actually recorded). This is inference from the error text; the repo has no second instance of this error.
- **`gguf_ftype_15` = the Q4_K_M file's descriptor — repo-tied, not independently mapped.** DECISIONS.md:28 / STATE.json:23 / chunks/C03.md:8 / C04.md:30 all record run 3908: the file downloaded was the Q4_K_M GGUF (18,430,160,000 B, sha256 `5bc019a9…82cde`) and rad-convert reported "731 tensors, arch `muse-glimmer`, quant `gguf_ftype_15`". The repo nowhere defines the numeric `ftype` enum (no GGML header in-repo). External GGML knowledge (not web-searched; not repo evidence) puts Q4_K_M at ftype 15, consistent with the observed pairing — treat the pairing as evidenced, the enum table as inferred. Either way: `gguf_ftype_15` is a **GGML/K-quant descriptor derived from the GGUF header**, not a Radiance-native quant name (contrast the lanes' `IQ4R`/`IQ8R` pack names below), and pack-as-is import preserves checkpoint encodings (RESEARCH.md:69) — so the descriptor reaching dispatch is the source GGUF's, unchanged.

### 2. Existing glimmer lanes (q4/q8, i4r/i8) do NOT use rad-convert — prebuilt packs

- `services/gpu/prod/values.yaml` (origin/main): `radiance-glimmer-q4-tp2` fetches `Danielkgr/Muse-Glimmer-1.5-30B-IQ4R-Radiance/resolve/main/Muse-Glimmer-1.5-30B-IQ4R.rad` (`fetch:` lfsSha `ab4b0d5d…`, 24,096,296,960 B); `radiance-glimmer-q8-tp2` fetches `Danielkgr/Muse-Glimmer-1.5-30B-IQ8R-Radiance/…/Muse-Glimmer-1.5-30B-IQ8R.rad` (lfsSha `1dcb04ba…`, 36,547,170,304 B). No `build:`, no `rad-convert` anywhere in either subtree.
- Provenance (RESEARCH.md:122–130): every published Glimmer Radiance pack found is **native/BF16-derived** — Danielkgr IQ4R (AtomicChat refusal-direction edit on Meta BF16 + DFlash2), 60k41p IQ8R (GPTQ), StillDeadcode IQ8R, gostar77 IQ4R-V4, Tangenius U5, eniga DynR9D (Meta 1.5 BF16 + assistant). "No Glimmer GGUF→`.rad` conversion" was found; the one GGUF-adjacent precedent (nuvoid Qwen-Image-Edit) **dequantised the GGUF to safetensors first** via `gguf_bridge.py` because rad-convert 2.9.0 had no GGUF reader for that arch (RESEARCH.md:82–90) — a dequantise-then-re-quantize bridge, not a pack-as-is import.
- Known-good museglimmer quantisation path, as evidenced: **`museglimmer_ct` (compressed-tensors) from a BF16 checkpoint via a Radiance recipe** — gostar77 IQ4R-V4 proves the `museglimmer_ct` i8-only constraint and BF16→recipe shape (Glimmer 1.0, TP1), eniga DynR9D proves 1.5 at TP2 on 2.13.0 (bf16 KV measured, i8 explicitly untested) (RESEARCH.md:192–222). No evidence anywhere in the repo of a museglimmer pack built from a GGUF input, at any version.

### 3. Is there a GGUF variant in a served quant (unquantised F16/F32 or compressed-tensors)?

**No — on repo evidence.** The spellbreak GGUF repo file list (RESEARCH.md:94–96, HF API, directly read): IQ3_S, IQ3_XXS, IQ4_XS, Q4_K_M (recommended), Q5_K_M, Q6_K, Q8_0, `mmproj-BF16.gguf` (3.85 GB, vision projector only), `*-lora-F16.gguf` (117.6 MB, llama.cpp `--lora` artifact), `*-imatrix.gguf` (26.8 MB). **No unquantised trunk GGUF** (no F16/F32 full-model file) and no `compressed-tensors` GGUF. The `*-lora-F16.gguf` is not a trunk checkpoint (RESEARCH.md:141–149: Radiance `--lora` form is `--reuse <base .rad> --lora <PEFT adapter>`; the repo's PEFT adapter is `lora/adapter_model.safetensors`, r=32). The merged BF16 checkpoint exists as **safetensors** (12 shards, `spellbreak/Muse-Glimmer-1.5-30B-uncensored`, RESEARCH.md:156–162) — that is the unquantised *safetensors* source, not a GGUF. No web search was run; repo evidence was sufficient for a negative answer on the GGUF file list.

### 4. Fix-direction candidates, ranked (proven vs inferred)

1. **(a) Convert `gguf_ftype_15` → a served descriptor via a rad-convert flag (`--quant` / `--recipe` / `--format` / `--dequant` / `--fp16`).** *Unproven, cheapest to test.* `--quant` exists only in the pre-2.13 fork docs and in 2.9.0 per-weight-override form; **no repo evidence** that 2.13.0 accepts a global quant/dequant/fp16 selector, nor that any such selector maps a GGUF K-quant onto `museglimmer`'s `unquantised` or `compressed-tensors` plugin. If it exists, this is the only direction that keeps the GGUF input (and its imatrix/Q8_0 208-tensor protection, RESEARCH.md:97–98). Do not author a flag from the fork docs.
2. **(c) `--quant` as a descriptor override (alias of (a) in effect).** Same evidence status as (a): nothing in the repo shows a `--quant` value that overrides the *input* descriptor rather than selecting an output quantiser/recipe. The C04 `build:` FORM's `quant: Q4_K_M` is only a **label** rendered into `QUANT=` — it is never passed to rad-convert (values.yaml build.sh FORM). Treating (c) as distinct from (a) is therefore not supported; they collapse into one probe question: "does 2.13.0 have a flag that changes the descriptor dispatch?"
3. **(b) Use a different source: the published merged BF16 safetensors (unquantised) + a Radiance recipe.** *Proven source, unproven recipe-for-this-model.* The BF16 checkpoint + PEFT adapter are settled (RESEARCH.md Q3). This is the documented fallback order (eniga-style 1.5 recipe first; DECISIONS.md:28, RESEARCH.md:216–225) and the only path with a proven `museglimmer_ct` precedent — but it discards the GGUF imatrix/Q8_0 protection unless a recipe recreates it (no published recipe does, RESEARCH.md:135–140), and i8 KV + 1,048,576 window on 2.13.0 remain explicit test gates, not assumptions.

**Root cause (this failure):** the arch-name fix landed (dispatch now reaches `museglimmer`), but pack-as-is import preserves the source GGUF's K-quant descriptor `gguf_ftype_15`, and no `museglimmer` plugin claims that descriptor — the plugins claim only `(unquantised)` and `compressed-tensors`. The build FORM passes no flag to re-describe or convert the input, and neither does `import.sh`.

**One live probe settles (a)/(c) vs (b):** in the radiance-build container (pinned `docker.io/stilldeadcode/radiance:2.13.0`), run `rad-convert --help` (full dump, committed to the ticket folder) **and** `rad-info` on the downloaded Q4_K_M GGUF / on any produced `.rad`. The `--help` dump answers: does a `--quant`/`--format`/`--dequant`/`--fp16`/`--list-quantizers` selector exist, and what values does it take? `rad-info` answers: what descriptor is recorded for the input/container. If `--help` shows no descriptor-changing flag, (a)/(c) are dead and (b) (BF16 + recipe) is the direction; if it shows one, retry the import with it and re-check with `rad-info`.

## M. AD-519 litellm spellbreak mapping vs live fleet — owner-hit class (2026-12-30, read-only scout; live probe REQUIRED, `readonly-gpu-kubernetes`; scope-corrected per owner: spellbreak leg only, flash-tp2/Medium-cooldown leg dropped)

Owner-tested `glimmer-spellbreak` / `flash-tp2` through litellm and hit `Hosted_vllmException — Cannot connect to host <lane>:8000` with "no fallback attempted", plus a Medium all-cooled 429. This section grounds the spellbreak mapping end to end: static row, live fleet, served-id law, fix direction. All file reads are `origin/main` content — `git diff origin/main HEAD` is EMPTY for `charts/litellm/values.yaml`, `charts/radiance/values.yaml` and `services/gpu/prod/values.yaml`, so local line numbers ARE the merged truth (branch `ad-519-build-gpu-claim`, HEAD `8d3125324`, origin/main `46c3b8d96`).

### M1. STATIC — the spellbreak surface in `charts/litellm/values.yaml` (origin/main)

ONE spellbreak row in `model_list`, standalone group, no memberships:

| Byte | Value | Line |
|---|---|---|
| `model_name` | `lane:glimmer-spellbreak-tp2-1m` | charts/litellm/values.yaml:696 |
| `litellm_params.model` | `hosted_vllm/muse-glimmer-30b-spellbreak` | :698 |
| `api_base` | `http://gpu-radiance-glimmer-spellbreak-tp2.default.svc.cluster.local:8000/v1` | :699 |
| `order` | none (single-member group — nothing to order among) | — |
| `model_info` | `max_input_tokens: 1048576`, 5-word reasoning set | :703-706 |

Membership census (all read from origin/main):
- **Tier picks:** NOT a member of any — `Small` (:390) and `Quick` (:407) ride swift-tp1; `Medium` orders 1-3 are glimmer-q4 (`medium-glimmer-q4-tp2`, :425), swift-flash-tp2 (:438), flash-tp2 (:451); `Large` (:473) and `Experiment` order 1-2 (:860, :871) — spellbreak joins neither. `vision` (:837), `Listen` (:758), `Speak` (:767/:775), `Embedding` (:783), bare rows (:720-:747), whisper (:799), `swift-spellbreaker-q6k` (:819, llama-swap, a DIFFERENT model — not this lane).
- **`model_group_alias`** (:341, keys :372-375): the 4 trio keys only — no spellbreak key. `muse-glimmer-30b-spellbreak` is therefore NOT client-addressable as a raw served id through the front; only `lane:glimmer-spellbreak-tp2-1m` is.
- **`context_window_fallbacks`** (:325-327): the 3 entries all land on `lane:swift-tp1-1m`; the 1048576 rung is entry-free/terminal — the spellbreak row joins no chain (by design: parked-leg posture, and top-rung rows never hop).
- **Router keys** (the "no fallback was attempted" config half): `num_retries: 2` (:264), `retry_after: 2` (:265), `max_fallbacks: 3` (:266), `enable_pre_call_checks: true` (:267), `enable_health_check_routing: true` (:339), `cooldown_time: 15` (:340). `allow_fallbacks` is UNSET anywhere in the file (= litellm default allow); there is no `fallbacks:` list — cross-GROUP fallback is configured nowhere, so a request naming `lane:glimmer-spellbreak-tp2-1m` (a 1-member group) has exactly one deployment to try and retries/cooldown it alone. That is the whole "no fallback was attempted" mechanic for a `lane:`-named request: not a config defect, the D-P40/D-P42 parked-leg design the row's own comment carries (:685-694).

**What AD-519 C01 landed** (provenance): commit `8e99a83e6` = PR #637, merged 2026-12-29T00:15:59Z — `charts/litellm/values.yaml` +19 lines (exactly the :685-706 comment+row above) and `services/gpu/prod/values.yaml` +88 (the parked `radiance-glimmer-spellbreak-tp2` roster entry). `git log origin/main --grep AD-519` = 7 commits: `8e99a83e6` (C01+Initial Deployment), `984e5dbfd` (set-back removal), `e44840a16` (C04 build FORM), `f3226b930` (C04-fix), `6d34b31e5` (C05 BF16+recipe), `d46f90324` (C05-fix), `c291118ea` (build GPU claim + `--gpus 0,1`). The litellm row has NOT moved since C01 (`git log origin/main -- charts/litellm/values.yaml` tops out at `8e99a83e6`) — C04/C05 changed only the roster side.

**Roster side (origin/main, `services/gpu/prod/values.yaml`):** block `radiance-glimmer-spellbreak-tp2:` at :4148 — `RADIANCE_MODEL_PATH: /models/radiance/muse-glimmer-30b-spellbreak-museglimmer-ct.rad` (:4155), `RADIANCE_SERVED_ID: muse-glimmer-30b-spellbreak` (:4156), TP "2", window 1048576, i8 KV, spec 15; `build:` = 12 pinned BF16 shards + companions + `recipe: museglimmer-ct-spellbreak` + `output:` same ct path (:4172-4198); `replicas: 0` (:4206); `radiance-build` init ENABLED with the `amd.com/gpu-r9700: "2"` claim (:4207-4223, `c291118ea`). GGUF path closed on live evidence (DECISIONS 2026-12-28; §L).

### M2. LIVE — `readonly-gpu-kubernetes`, namespace `default` (probed 2026-12-30 ~20:4xZ)

Fleet state (Deployments, `resources_list`/`resources_get`):

| Deployment | live spec/ready | git `replicas:` | litellm rows riding this host |
|---|---|---|---|
| gpu-litellm | 1/1 (pod `74f9fb4f7-m6rqk`, started **2026-12-29T00:24:38Z**, 0 restarts) | — | (the front itself) |
| gpu-llama-swap | 1/1 | — | whisper, embedding, q6k rows |
| gpu-radiance-swift-tp1 | 1/1 | 1 (:3408) | Small, Quick, vision, Listen, Speak-2, Embedding, `lane:swift-tp1-1m` |
| gpu-radiance-flash-tp2 | **1/1** | 0 (:2955) — app **OutOfSync** (owner boot) | Medium-3, `lane:flash-tp2-524k` |
| gpu-radiance-glimmer-q4-tp2 | **0/0** | 1 (:3958) — app **OutOfSync** (owner took q4 down; pair-exclusive, spells the lane comment :4129-4131) | Medium-1, `lane:glimmer-q4-tp2-1m`, ming3-tts/Speak-1 |
| gpu-radiance-glimmer-q8-tp2 | 0/0 | 0 (:4050) | Experiment-1, `lane:glimmer-q8-tp2-1m` |
| **gpu-radiance-glimmer-spellbreak-tp2** | **0/0, spec.replicas 0** | 0 (:4206) — app **Synced**, Healthy | `lane:glimmer-spellbreak-tp2-1m` ONLY |
| gpu-radiance-glimmer-swift-tp2 / swift-flash-tp2 / flash-tp1 | 0/0 | 0 | lane rows / Medium-2 (rest, per owner scope, dropped) |

Spellbreak specifics:
- **Service exists and matches the row**: `gpu-radiance-glimmer-spellbreak-tp2` ClusterIP `10.43.140.189`, **Port 8000/TCP**, age 44h (created 2026-12-29T00:25Z with the release) — host+port of the row are correct; with 0 endpoints a request gets exactly the connection-refused class the owner hit.
- **Boot attempt today, read from events** (pod `gpu-radiance-glimmer-spellbreak-tp2-67544cc848-tjtwp`): init containers ran ~20:06:45-46Z (both images "already present"; curl-form fetch + radiance-build — sub-second pass, `radiance-build` init order per the pod spec `["radiance-build","radiance-fetch"]`), then **Startup probe failed 20:06:51Z (`dial tcp 10.42.0.226:8000: connection refused`, ONE occurrence)** — the engine not yet bound, the normal cold-start beat. The Deployment `Available` condition flipped TRUE ("Deployment has minimum availability") at **20:07:01Z** and `Progressing` last updated 19:05:10Z. Then `Killing / Stopping container radiance` at **20:25:12Z**.
- **Read of that timeline (proven vs inferred):** PROVEN — the pod passed BOTH init containers with exit 0 (the startup probe only runs after inits complete) in seconds, and the pod was torn down at 20:25:12Z, ~18 min after the probe event; the last Argo `Application` operation finished **19:05:48Z** (Succeeded), so neither the scale-up nor the 20:25 scale-down was Argo — the gpu fleet carries **no `syncPolicy.automated`** (confirmed on all four checked apps: `automated: null`) and manual `kubectl scale` drift persists (flash-tp2 and glimmer-q4 sit OutOfSync right now). INFERRED (strong): the ~6-second init pass means `rad-convert` did NOT re-run — the marker from an earlier boot skip-path fired, so **the `museglimmer-ct` pack is built** on the PVC, and the `Available` TRUE at 20:07:01 with the kill 18 min later reads as pod Ready→serving→owner scaled down at 20:25 (the alternative "desired went 0 at 20:07" contradicts the 20:25 kill timing). The owner's "mid-conversion" observation belongs to an EARLIER boot of the 4-RS churn (deployment age 44h, generation 57) — consistent with the whole C04→C05→C05-fix→GPU-claim iteration chain.
- **litellm ingest**: the live ConfigMap `litellm-config` contains the `lane:glimmer-spellbreak-tp2-1m` row (verified by content read), and the serving pod started 2026-12-29T00:24:38Z — AFTER the #637 merge (00:15:59Z) — so the B-STALE-BOOT class (AD-437 C10) is NOT the cause here; the running router has the row and routes it to the right Service; the refusal is the parked lane.

### M3. Served id — what the engine advertises for the museglimmer-ct pack vs what litellm names

The D43 carrier law (`tests/notes/radiance-roster.sh:19-21`: "the compose FORM turns RADIANCE_SERVED_ID into `--served-model-name` at runtime") plus the Served-id law R6, restated in the single-model FORM at `charts/radiance/values.yaml:774-775` ("the name is not a setting, it IS the `models:` entry key") and implemented by the C27 fleet FORM at `charts/radiance/values.yaml:538-545` (`printf '  {{ $id }}:'` with `$id := required … .RADIANCE_SERVED_ID`, listener `server.port: 8000` at :536) — the advertised id is the ENV, never the pack filename. So for the built pack `muse-glimmer-30b-spellbreak-museglimmer-ct.rad` the engine serves `/v1/models` id **`muse-glimmer-30b-spellbreak`** (services/gpu/prod/values.yaml:4156), exactly the byte the litellm row names after the `hosted_vllm/` prefix (:698). **The row and the env agree today — no D43 drift on the spellbreak leg.** LIVE corroboration of the mechanic: the running sibling `gpu-radiance-flash-tp2-6784d64c47-6kkx8` serves requests as `model=qwen3.8-flash-next-tp2` — its `RADIANCE_SERVED_ID`, not any path token.
Honest caveat (open, not new): the `dtype-rides-the-served-id` precedent names the siblings `muse-glimmer-30b-i4r`/`muse-glimmer-30b-i8`, while spellbreak carries the artifact-class token with NO dtype (`muse-glimmer-30b-spellbreak`, coord ruling 5 best guess; QUESTIONS.md:9 still open; plan Q1: a fallback-native re-quant renames it, and per this law the rename must move `RADIANCE_SERVED_ID` + the litellm `model:` byte + the cf178-hop/pipeline-models needle sets TOGETHER — the filename `…-museglimmer-ct.rad` changing does NOT by itself require any id move).

### M4. Fix direction — the spellbreak row only

1. **No routing correction is owed: the row's model id, host and port already match the live Service and the served-id law.** The owner-hit error is the parked lane answering, exactly what the row comment documents as designed (:689-692 "INERT until the lane boots… answers its connection failure").
2. **The usable-lane act is operational, not a values edit:** the ramp flip `replicas: 0 → 1` on the roster entry is the owner's act (comment :4144-4146 "until the owner flips the ramp"; pair-exclusive r9700 pool — it evicts q4, which the owner has already done live, OutOfSync). If the flip is done as a Git PR the apps re-Sync to equal footing; the current manual drift (flash-tp2, glimmer-q4 OutOfSync; no automated sync anywhere) is owner-visible board state, not repo state.
3. **Optional client-ergonomic add (plan-call, not a fix):** a `model_group_alias` key `muse-glimmer-30b-spellbreak: lane:glimmer-spellbreak-tp2-1m` would make the raw served id client-addressable like the 4 trio keys (:372-375). Nothing about the owner's error needs it; a request naming the group directly with one deployment gets "no fallback" either way.
4. **If the owner wants spellbreak reachable from a tier pick** (the "better mapped" ask): it joins no group today; the natural seats are `Experiment` (order 3 — but Experiment's order 1 glimmer-q8 is itself at 0, and Experiment-2 is the inert openrouter placeholder) or a new alias — each is a tier-shape decision (AD-441 owns the 18-row surface), coord/planner-owned, not a scout call.
5. **Do NOT chain it:** `lane:glimmer-spellbreak-tp2-1m` sits on the terminal 1048576 rung; the rung-VALUE law keeps the 1M rung entry-free (:262-263 "Terminal rung… entry-free… errors on overflow by design") — adding it to `context_window_fallbacks` would violate the authored chain law; cross-lane rescue, where it exists, already targets `lane:swift-tp1-1m` (the only always-UP lane).

**Probe commands (harness):** `readonly-gpu-kubernetes` `resources_list`/`resources_get`/`pods_list_in_namespace`/`events_list`/`pods_log` over `default`; git reads `git show origin/main:{charts/litellm/values.yaml,…}`, `git log --grep=AD-519 origin/main`, `git diff origin/main HEAD` (empty on the three values files).

## N. AD-519 Medium ~10s pre-first-token — router walk, live-vs-git replica inversion, stickiness knob (2026-12-30, read-only scout; `git fetch origin` + `git show origin/main:…`; live probe `readonly-gpu-kubernetes`, namespace `default`)

### N1. STATIC — `origin/main:charts/litellm/values.yaml` router blocks, verbatim values

- `general_settings:` at **:145** — only two keys: `master_key: os.environ/LITELLM_MASTER_KEY` (:146) and `store_model_in_db: false` (:171). No `use_background_health_checks` / `health_check_interval` (the D41 removal, comment :147-161: the active probe loop is deliberately OFF — probes crashed llama.cpp engines; `use_background_health_checks` is read from THIS block at proxy_server.py:7402 and defaults false). No `allow_fallbacks` anywhere in the file.
- `litellm_settings:` at **:172** — `request_timeout: 7200`, `json_logs: true`, `request_correlation_in_logs: true`, `callbacks: [prometheus]`, `require_auth_for_metrics_endpoint: false`, `drop_params: true`, plus the `prometheus_metrics_config` group list (:191-253). No routing keys live here.
- `router_settings:` at **:254**, complete key set (no `routing_strategy_args`, no `allow_fallbacks`, no `fallbacks:`, no `sticky*`, no `allowed_fails`):
  - `routing_strategy: simple-shuffle` (:255)
  - `timeout: 7200` (:256), `stream_timeout: 7200` (:257)
  - `num_retries: 2` (:264), `retry_after: 2` (:265), `max_fallbacks: 3` (:266), `enable_pre_call_checks: true` (:267)
  - `context_window_fallbacks:` (:324-327) — three 524288-rung lane sources → `lane:swift-tp1-1m` terminal; Medium itself has no entry (it is not a `lane:` source).
  - `enable_health_check_routing: true` (:339), `cooldown_time: 15` (:340)
  - `model_group_alias:` (:341) — four trio keys only (:372-375).
- **Failure treatment / cooldown:** reactive only. The comment at :328-340 is the authority: with the D41 probe feed gone, `enable_health_check_routing` acts on request-time cooldowns only — a failed deployment lapses out of rotation for `cooldown_time` (**15 s**), nothing re-probes it, and a replicas-0 resting lane is rediscovered by the first request that pays its connection refusal. The "memory" of a failure is exactly those 15 seconds; after expiry the next request starts the walk from the top again. (Safety net, header comment :118-120: if every deployment is unhealthy LiteLLM bypasses the health filter and fails loud — never silently swallowed.)
- **`order` is a try-sequence, NOT a preference weight.** `charts/litellm/values.yaml:419-424` (AD-441): "`order` is failover: the lowest `order` present wins." Upstream docs agree: "Lower values = higher priority… If a request to an `order=1` deployment fails the router will automatically attempt `order=2` deployments, then `order=3`, etc. Each order level has its own number of retries before it escalates" (docs.litellm.ai/docs/proxy/load_balancing, Deployment Ordering). The routing strategy only picks *among deployments sharing the same order*; with all four Medium orders distinct (1/2/3/4), `simple-shuffle` never actually shuffles Medium — the walk is deterministic 1 → 2 → 3 → 4. `weight`/`rpm`/`tpm` shuffling (docs routing.md) is a different, unused mechanism here — no Medium row carries `weight`, `rpm` or `tpm`.
- **Medium members in `origin/main` (`charts/litellm/values.yaml:425-483`):** order 1 `medium-glimmer-q4-tp2` → `gpu-radiance-glimmer-q4-tp2` (:432); order 2 `medium-swift-flash-tp2` → `gpu-radiance-swift-flash-tp2` (:445); order 3 `medium-flash-tp2` → `gpu-radiance-flash-tp2` (:458); order 4 `medium-glimmer-spellbreak-tp2` → `gpu-radiance-glimmer-spellbreak-tp2` (:478, C07 seat comment :464-470: tail, reached only when orders 1-3 are all cooled, `max_fallbacks: 3` walks exactly this four-member group).
- **Git replica census (`origin/main:services/gpu/prod/values.yaml`, `controllers.radiance.replicas`):** glimmer-q4 **1** (:3958, "the UP lane — Medium order: 1"); flash-tp2 **0** (:2955, evicted by D-P44 :2946-2954); swift-flash-tp2 **0** (:3779); spellbreak **0** (:4206, parked). On git alone only order 1 is live and orders 2-4 are parked — the inverse of live (N2).

### N2. LIVE — `readonly-gpu-kubernetes` (available; probed 2026-12-30, litellm pod started 23:02:31Z)

- **ConfigMap `litellm-config` (namespace `default`) IS the merged 4-member shape:** `model_name: Medium` × 4, ids in order `medium-glimmer-q4-tp2`, `medium-swift-flash-tp2`, `medium-flash-tp2`, `medium-glimmer-spellbreak-tp2`, orders 1-4. Its `router_settings` block is byte-equivalent to origin/main :254-375 after `toYaml` key-sorting (`routing_strategy: simple-shuffle`, `cooldown_time: 15`, `enable_health_check_routing: true`, `num_retries: 2`, `retry_after: 2`, `max_fallbacks: 3`, `enable_pre_call_checks: true`, same 3-entry `context_window_fallbacks`, same 4 `model_group_alias` keys) — no extra key (no `routing_strategy_args`, `allow_fallbacks`, `sticky*`). `general_settings.store_model_in_db: true` (the `database.enabled` gate override, `templates/configmap-litellm.yaml` — expected, not a drift).
- **Live `gpu-litellm`:** Deployment replicas 1/1 ready 1 (generation 70, revision 67), pod `gpu-litellm-54df69fff8-pl65t` Running 1/1, 0 restarts, started **2026-12-30T23:02:31Z**, image `ghcr.io/berriai/litellm:1.115.1` (`charts/litellm/values.yaml:993-998`; Chart.yaml `appVersion: "1.114.0"` is stale metadata only), args `--config /app/config/config.yaml --port 4000 --num_workers 1`.
- **Live Medium backends (spec.replicas / readyReplicas — INVERTED vs git):**

  | Deployment | live spec/ready | git `replicas:` |
  |---|---|---|
  | `gpu-radiance-glimmer-q4-tp2` (order 1) | **0 / 0** | 1 (:3958) |
  | `gpu-radiance-swift-flash-tp2` (order 2) | **0 / 0** | 0 (:3779) |
  | `gpu-radiance-flash-tp2` (order 3) | **0 / 0** | 0 (:2955) |
  | `gpu-radiance-glimmer-spellbreak-tp2` (order 4) | **1 / 1** | 0 (:4206) |

  Pod census corroborates: the only radiance pod up besides `gpu-radiance-swift-tp1` (Small/Quick, not a Medium member) is `gpu-radiance-glimmer-spellbreak-tp2-67544cc848-dffmw` Running 1/1, age 17m at probe. So at probe time **only order 4 was live and orders 1-3 were all down** — the owner hand-flipped the pair-exclusive r9700 pool again (the §M2 read at ~20:4xZ had flash-tp2 1/1, q4 0/0, spellbreak 0/0; manual `kubectl scale` drift, no automated sync — apps OutOfSync). Git and live disagree on both ends; the live table above is the one that explains the latency.

### N3. Latency mechanism (owner hypothesis confirmed, with the arithmetic)

Every Medium request starts at order 1 (no sticky state survives past a 15 s cooldown). With orders 1-3 down, each level pays its connection refusal plus `num_retries: 2` retries at `retry_after: 2` before escalating, then order 4 answers — ~10 s of pre-first-token spent walking dead members, exactly the owner's "~10 s before the response starts". The walk is not caused by `simple-shuffle` randomness (orders are all distinct, so there is nothing to shuffle) and not by a live member being slow: it is the deterministic order walk over three replicas-0 backends, repeated whenever the last cooldown expires (any query >15 s after the previous one re-pays the whole walk; queries inside 15 s ride the cooled set). The only "memory" the router has today is the 15 s cooldown — there is no last-good-member state anywhere in the config.

### N4. Chart exposure — what a stickiness/health-check mode needs to pass through

- **No sticky knob exists today.** `git grep` over `origin/main -- charts/litellm` for `sticky|allow_fallbacks|routing_strategy_args|lowest_latency|least-busy|usage-based` returns **nothing** (the only hits are `enable_health_check_routing` / `cooldown_time` / `simple-shuffle` pins and TEST_SPEC prose). `charts/litellm/templates/configmap-litellm.yaml` is a pure pass-through: `deepCopy .Values.config`, then only `store_model_in_db` (database gate) and `mcp_servers` overrides, then `toYaml` — so **any valid `router_settings` key added to `charts/litellm/values.yaml:254` reaches the live ConfigMap untouched; no template change is needed**. The constraint is not the template, it is the D36 placement law: unknown/invalid `router_settings` keys raise at boot (repo comment :335-338, :158-161 — `health_check_interval` in `router_settings` is the named-INVALID example), so a new key must be verified against the pinned **1.115.1** `Router.__init__` arg list, not just current docs.
- **Pins that must move with any change (tests, not template):** `charts/litellm/tests/test_fallback_chain.py:164-165` and `test_ad441_tier_surface.py:185-186` both assert `routing_strategy == "simple-shuffle"`; `charts/litellm/tests/golden/config.yaml:445-456` holds the rendered router block; `test_config_golden.py` enforces parsed-YAML parity. `test_fallback_chain.py:102-103` only requires `cooldown_time > 0` (raising it is pin-safe; the golden still has to be re-rendered).
- **Fix direction (plan-owned, not scout-decided):** the current "stickiness" is only `cooldown_time`, so the cheapest memory is a longer cooldown — but that trades rediscovery delay against walk latency and is still not last-good pinning. Real pinning in LiteLLM is `session_affinity` (upstream docs routing.md, Session Affinity): `router_settings.optional_pre_call_checks: ["session_affinity"]` + optional `deployment_affinity_ttl_seconds` (default 3600), keyed on `x-litellm-session-id` / `metadata.session_id` — first request walks as today, later requests with the same session id go straight to the pinned (last-good) deployment, falling through to the strategy only while the pin is cooled, and the pin is kept. Caveats the plan must price: (a) clients that send no session id get no pin, so it does not fix anonymous one-off queries; (b) it is per-session, not global last-good; (c) it must be verified against pinned 1.115.1 before landing (D36). `routing_strategy_args` (e.g. `latency-based-routing` with `ttl`/`lowest_latency_buffer`) is the other candidate, but note it only picks among *same-order* deployments — with distinct orders 1-4 it cannot by itself bypass a down order 1, so it is not a substitute for cooldown/session-affinity. Re-enabling the background health scanner (`general_settings.use_background_health_checks` + `health_check_interval`, D41) would pre-cool parked lanes, but the repo comment :147-161 bans it until an engine fix lands (probes crash llama.cpp) — do not resurrect it as the fix.
- **Not a fix:** flipping replicas in git (the pool is pair-exclusive; a both-at-1 sync Pends — see :3953-3958, :4201-4206), or reordering Medium (order 4-first would just move the walk to whoever is next-down; the walk is the bug, not the order).

**Probe commands (harness):** `git fetch origin`; `git show origin/main:{charts/litellm/values.yaml,services/gpu/prod/values.yaml,charts/litellm/templates/configmap-litellm.yaml,charts/litellm/tests/golden/config.yaml}`; `git grep -n -E 'sticky|allow_fallbacks|routing_strategy_args|…' origin/main -- charts/litellm`; `readonly-gpu-kubernetes` `resources_get` (ConfigMap `litellm-config`, Deployments `gpu-litellm` + four `gpu-radiance-*`), `pods_list_in_namespace`/`pods_get`/`pods_list` over `default`; webfetch `docs.litellm.ai/docs/proxy/load_balancing` + `docs/routing.md` (Deployment Ordering, Session Affinity, Cooldowns).
