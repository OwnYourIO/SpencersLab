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