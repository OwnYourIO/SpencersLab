# PLAN: AD-519 — Muse Glimmer 1.5 spellbreak via GGUF rad-convert import (Radiance .rad lane, gpu TP2)
feature: 2026/2026-12-ad-519-feat-glimmer-spellbreak-gguf-import
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Add Muse Glimmer 1.5 + spellbreak as a third Radiance .rad lane on the gpu cluster
(`radiance-glimmer-spellbreak-tp2`, AMD R9700 TP2, i8 KV, 1048576 window), taking the
owner-directed GGUF-import-first path: `rad-convert` import of the published
spellbreak GGUF (`spellbreak/Muse-Glimmer-1.5-30B-uncensored-GGUF`) BEFORE any
HF/BF16 regeneration, with fallback paths armed only by recorded evidence.

## Out of scope
- The pack build/upload/ramp flip itself — no docker daemon in agent sessions;
  no agent executes a conversion locally and no agent uploads a built pack or
  flips the r9700 ramp (AGENTS hard rule). The import ATTEMPT is now a workflow
  leg, not an owner leg (owner direction 2026-12-28, DECISIONS below): C02
  authors `.forgejo/workflows/radiance-glimmer-import.yaml`, and the coord/deploy
  dispatch after C02 review runs the attempt in CI against the pinned
  Radiance 2.13.0 image and records the evidence.
- The r9700 pair-exclusive ramp flip (new lane UP evicts q4) — a deliberate owner
  act, never a repo edit (EXPLORE §A).
- llama-swap track: the GGUF is an import SOURCE, not a catalog rung; no llama-swap,
  keep-list, or `gpu-llama` provider surface is touched (EXPLORE §C).
- Tier rows riding existing glimmer hosts (Medium/Experiment/Speak) — untouched
  without a ruling (EXPLORE §B).
- `version:`/image-tag edits of any kind — no hand-bumped versions (repo law);
  ArgoCD applies everything.
- Fallback pack paths: the GGUF path is CLOSED on live evidence (DECISIONS
  2026-12-28 — both `--quant` probes fail on `gguf_ftype_15`), so fallback
  (a) is now chunked as C05: BF16-safetensors + chart-owned
  `museglimmer-ct` recipe, PEFT adapter baked into the merged checkpoint
  (not re-applied). Fallback (b) `rad-convert --reuse --lora` and (c)
  `--peft` regeneration remain unchunked (regeneration is redundant as a
  training step — the merged BF16 + `lora/` PEFT adapter, r=32, 208
  attention modules, are both published in
  `spellbreak/Muse-Glimmer-1.5-30B-uncensored`; (b) is the Radiance form
  `--reuse <existing .rad> --lora <PEFT adapter>`, not "Meta BF16 +
  lora-F16.gguf" in one step). Recipe precedents for C05: gostar77
  wildcard shape + eniga k/v-bf16/head rules (RESEARCH.md Q4).

## Commands
All with `export PATH=$HOME/.local/bin:$PATH` first (helm lives in `~/.local/bin`;
without it the helm-guarded tests mass-skip).
- lint: `helm lint charts/radiance`
- lint: `helm lint charts/litellm`
- template: `helm template charts/radiance`
- template: `helm template charts/litellm`
- test: `pytest charts/radiance/tests -q` (per-directory; basenames duplicate)
- test: `pytest charts/litellm/tests -q`
- test: `bash tests/services/ai-router-trio.sh` (PRE_CHARTKEYS_SHA freeze + seats)
- test: `bash tests/pipeline-models/surface.sh` (M8-B LANE_SERVED table)
- test: `bash tests/cf178-hop/surface.sh` (declared breakout engines)
- test: `bash tests/base-appset-revision/surface.sh` (revision: mechanism)
- gate: `npx aislop ci --changes` on the PR diff (score floor + no error findings)
- CI read-back (−pr lane): `readonly-forgejo` reads of the ticket-branch workflow
  runs for every command above that CI mirrors.
- C02 workflow validation (local, static only — no docker daemon in agent
  sessions, so no local `docker pull`/`docker run`): YAML parse —
  `python3 -c 'import yaml; yaml.safe_load(open(".forgejo/workflows/radiance-glimmer-import.yaml")); print("YAML OK")'`;
  only-action check — `grep -nE 'uses:' .forgejo/workflows/radiance-glimmer-import.yaml`
  (exactly one hit: `actions/checkout@v7`); ROLE-guard check —
  `grep -n 'contains(vars.ROLE' .forgejo/workflows/radiance-glimmer-import.yaml`;
  no-secrets/no-push check — `grep -nE 'secrets\.|docker push|git push' .forgejo/workflows/radiance-glimmer-import.yaml`
  (no hits); shell syntax — extract each `run:` block from the workflow with
  python3/yaml to temp files and run `bash -n` on each (all must parse; if the
  extraction is not feasible, record why instead of skipping silently).
- C02 dispatch read-back (coord/deploy leg only, after C02 review — never a
  dev task): dispatch `radiance-glimmer-import.yaml` via the Forgejo API on the
  ticket branch, read the job logs, and write `IMPORT-ATTEMPT.md` into this
  feature folder with the verbatim evidence plus a G-IMPORT verdict update in
  `DECISIONS.md`.
- C04 build-form validation: `helm lint charts/radiance` + `helm template
  charts/radiance`; `pytest charts/radiance/tests/test_ad519_c04_build.py -q`;
  `pytest charts/radiance/tests -q` (pre-existing baseline 13 failures —
  no new ones); `npx aislop ci --changes`. No live boot claim: the
  `replicas: 1` flip is an owner act.
- C03 container validation (local, static only — no docker daemon in agent
  sessions): `sh -n containers/radiance-glimmer-import/import.sh`;
  `pytest containers/radiance-glimmer-import/tests -q` (per-directory);
  `grep -nE 'FROM|renovate:|ENTRYPOINT|USER|COPY|apt-get|apk'
  containers/radiance-glimmer-import/Dockerfile`; no-reference grep for the
  deleted workflow. The build gate is the Forgejo `build-containers.yaml`
  PR lane on the pushed branch (`docker build => no-daemon, CI-deferred`).
- C05 build-form validation: `helm lint charts/radiance` +
  `helm template charts/radiance`; `pytest
  charts/radiance/tests/test_ad519_c05_build.py -q`; `pytest
  charts/radiance/tests/test_ad519_c04_build.py -q`; `pytest
  charts/radiance/tests -q` (pre-existing baseline 13 failures — no
  new ones); `npx aislop ci --changes`. No live conversion claim: the
  `replicas: 1` flip and the conversion receipt are owner acts.
- C08 Medium-cooldown validation: `helm lint charts/litellm` +
  `helm template charts/litellm`; `pytest charts/litellm/tests -q`
  (baseline 121 passed); `pytest charts/radiance/tests -q`
  (pre-existing baseline 13 failures — no new ones); `npx aislop ci
  --changes`; `npx rulesync generate --check` (no rulesync change
  expected — C08 touches no `.rulesync/` source). The blocking
  live-probe leg (coord/deploy, after the config lands and litellm
  restarts, orders 1–3 down / order 4 up) is separate from dev's
  Commands: one `Medium` call, then a second immediate call read back
  for cooled-member skip + pre-first-token latency. Does-not-cool →
  `plan_status: needs-replan`, never a green on render/tests alone.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Import-path spellbreak lane: radiance release block + litellm lane row + pack-pinning tests | L | 1 | [] | — (gated by G-IMPORT, which is a coord gate, not a chunk) |
| C02 | GGUF import attempt workflow: `rad-convert` in the pinned Radiance 2.13.0 image, evidence either way | M | 2 | [C01] | C01 landed the parked lane and the open PR branch the workflow is added to and dispatched from; the dispatch reads back against that branch, and no import-ok claim may precede the evidence |
| C03 | Containerised import attempt: `containers/radiance-glimmer-import/` (Dockerfile + `import.sh` entrypoint) with the `--arch museglimmer` retry, deleting the C02 workflow | M | 3 | [C02] | C02's run 3908 proved the GGUF reads but the arch name mismatches (`muse-glimmer` vs plugin `museglimmer`); the retry is a container run, not a workflow dispatch, and C03 supersedes the workflow form |
| C04 | Boot-time import as a `radiance-build` init container: chart-owned `build.sh` FORM + `build:` sub-map for the spellbreak entry, fetch FORM skips `build:` entries, `radiance-build` initContainer (radiance image, `sh /scripts/build.sh`) | M | 4 | [] | Owner direction 2026-12-28 supersedes the C03 container as the boot path: the live spellbreak pod dies in the fetch init on PLACEHOLDER pack facts; the import must be an init container like `radiance-fetch`, not a standalone container/Job/workflow. C04 is independent of C01–C03's artifacts (it edits only the chart + spellbreak block) and needs no evidence beyond run 3908's `--arch museglimmer` retry shape. C01–C03 stand done and untouched. |
| C05 | BF16-safetensors + Radiance-recipe import as the build FORM (GGUF path closed): safetensors+recipe branch of `build.sh` (12-shard sha256-gated download loop, chart-owned `museglimmer-ct` recipe), spellbreak `build:` replaced by the safetensors source | M | 5 | [C04] | The GGUF pack-as-is path is PROVEN dead on live evidence (both `--quant` probes fail identically on `gguf_ftype_15`; `museglimmer` serves only `(unquantised)` / `compressed-tensors` — DECISIONS 2026-12-28). C05 builds on the C04 `build:` FORM and the C04-fix `.part`→`.gguf` rename (head `6b3f8e37c`, PR #653); the GGUF branch is preserved byte-identically for other entries. |
| C06 | Build-init GPU claim: `amd.com/gpu-r9700: "2"` in both requests and limits of the spellbreak build-init override + `--gpus 0,1` on the safetensors `rad-convert` invocation only (GGUF branch byte-preserved) | S | 6 | [C05] | Owner report 2026-12-30: the overnight BF16 recipe build ran on the host backend (~19 h) because the `radiance-build` init container was CPU-only. **Done** (STATE C06, review APPROVED). |
| C07 | Seat the spellbreak lane as the `Medium` order-4 failover member (litellm row byte-identical to the lane row, census pins + golden re-capture, docs) | M | 7 | [C05] | Owner direction 2026-12-30: the four-member group needs the tail seat; a head seat would make every `Medium` call pay a refused connect before a live member, and `max_fallbacks: 3` is exactly the hop budget a 4-member group needs. **Done** (STATE C07, review APPROVED; PR #692 open). |
| C08 | Medium cooldown shape (RESEARCH round 3 §4): `model_info.allowed_fails: 0` + `model_info.cooldown_time: 60` on all four Medium members, `litellm_params.num_retries: 0` on orders 1–3 only (order 4 inherits global `2`); golden re-capture + shape test; blocking live-probe leg | M | 8 | [C07] | C07 seated order 4, so the group is the four-member walk the owner pays ~10 s on (orders 1–3 down live, order 4 up, and `allowed_fails` unset means a refused lane never cools). The probe must run against the four-member shape C07 landed — on a 3-member group it would prove nothing about the tail. |

## Wave order
1. **Gate G-IMPORT (coord, pre-chunk — not a chunk). RE-AUTHORED at replan
   (coord ruling, DECISIONS 2026-12-27).** Post Plan Research landed
   `RESEARCH.md` (research_id 00f393be-8723-4146-abbf-1d95e651e801): verdict is
   **import-unproven** — not import-ok (no 2.13.0 `rad-convert --help` dump, no
   museglimmer GGUF-import example; the generic GGUF claim weakened on direct
   reading), not import-failed (no attempt was run). Plan Q6 is OVERTURNED.
   The gate is now DECOUPLED from C01's launch:
   - **Required owner/CI import-attempt leg** (coord dispatches before Initial
     Deployment, via card comment + follow-up card): capture `rad-convert
     --help` from the pinned 2.13.0 image; attempt the Q4_K_M GGUF import;
     check `rad-info` (offline), vision (sourced and verified EXPLICITLY —
     vision is pack-internal in native `.rad` packs; the GGUF `mmproj-BF16.gguf`
     is a llama.cpp-side projector, coord ruling 4), DFlash2, chat template,
     and TP2+i8 boot.
   - The leg's result lands in `DECISIONS.md` as a G-IMPORT verdict update:
     `import-ok` / `import-failed` / `import-unproven`. `import-failed` →
     follow-up replan authoring the fallback chunks then (never now; owner
     direction: no assumption that regeneration is necessary); fallback (c) is
     redundant as a training step and fallback (b) is corrected to the Radiance
     form `--reuse <existing .rad> --lora <PEFT adapter>` (RESEARCH.md Q2/Q3).
   - **C01 launches WITHOUT an import-ok claim**: it is parked (`replicas: 0`),
     PLACEHOLDER pack identity, repo-side wiring only. C01's first commit cites
     the `import-unproven` verdict and the dispatched owner/CI import-attempt
     leg. C01 must not claim the import passes, and must not author fallback
     artifacts.
2. C01. **Done** — parked lane wiring, PR #637 open, CI green on head
   `8b52daa22`; G-IMPORT remains `import-unproven`.
3. C02 — the workflow file only (`.forgejo/workflows/radiance-glimmer-import.yaml`).
   Dev authors and statically validates it; dev does **not** dispatch it.
4. Dispatch leg (coord/deploy, after C02 review — not a chunk): coord
   dispatches the workflow via the Forgejo API on the ticket branch, reads the
   job logs, writes `IMPORT-ATTEMPT.md` into this feature folder with the
   verbatim evidence, and records the G-IMPORT verdict update in
   `DECISIONS.md` — `import-ok` (import exit 0 + output `.rad` + sha256 +
   `rad-info` success recording architecture/quant/context/chat-template/
   drafter + vision/mmproj evidence present; an import proof, not a TP2+i8
   boot proof), `import-failed` (import or `rad-info` exits non-zero with a
   structured failure summary, or no `.rad` after a "successful" import), or
   `import-unproven-with-evidence` (diag/pull/`--help`/HF/download failure,
   timeout, missing tool/binary — infrastructure, not import failure). A
   failure verdict triggers a follow-up replan with fallback chunks — never
   authored before the evidence lands.
   Form superseded 2026-12-28 (owner direction, DECISIONS below): the attempt
   runs **in a workflow**, not as an owner leg. A red run with evidence is a
   successful leg, not a failed chunk.
5. C03 — containerised attempt (`containers/radiance-glimmer-import/`,
   Dockerfile + `import.sh` entrypoint, `USER 65532`, `/work` volume),
   deleting `.forgejo/workflows/radiance-glimmer-import.yaml`. The
   `--arch museglimmer` retry (default `ARCH=museglimmer`, help-gated)
   runs as a `docker run` leg after C03 review; no chart/ApplicationSet
   entry (one-shot tool, no trio). Base-image tool inventory grounded
   from the pinned 2.13.0 layer listing: busybox-only applets
   (`sha256sum`/`stat`/`df`/`free` via `busybox <applet>`), real
   `curl` + `jq`, no python3.
6. C04 (replan follow-up, owner direction 2026-12-28) — the import moves
   into the pod: `charts/radiance` gains a `build.sh` FORM (same
   `radiance-fetch` ConfigMap carrier, per-`models:`-entry `build:`
   sub-map: `ggufUrl`/`ggufSha256`/`arch`/`quant`/`output`) and a
   `radiance-build` init container on the radiance image itself
   (`sh /scripts/build.sh`, writable `/models`), enabled only by the
   spellbreak release block; the fetch FORM skips `build:` entries, so
   no PLACEHOLDER fetch attempt fires. The spellbreak block replaces its
   PLACEHOLDER `fetch:` with the pinned `build:` block (sha256
   `5bc019a9…82cde`, `arch: museglimmer`, Q4_K_M) and
   `RADIANCE_MODEL_PATH` becomes the real output path. `replicas:` stays
   0 in Git — the ramp flip is an owner act, and the live pod anomaly
   (a pod running despite `replicas: 0`, dying in the fetch init) is
   recorded in DECISIONS, not papered over. The C03 container and the
   C02 workflow deletion stand; C04 does not resurrect either. The
   boot itself is a live receipt on the owner's `replicas: 1` flip —
   C04 claims render + tests only.
7. C05 (replan follow-up, GGUF path closed on live evidence) — the
   build FORM gains a safetensors+recipe branch (presence of
   `build.safetensors` is the discriminator; the C04 GGUF branch is
   byte-preserved). The FORM downloads the published merged BF16
   checkpoint (12 shards, per-shard sha256 + size gates, HF tree-API
   table in `chunks/C05.md`), materialises the chart-owned
   `museglimmer-ct-spellbreak.recipe` (gostar77 wildcard trunk shape
   + eniga k/v-bf16 and head rules, no `calib=`, no `dflash.*`),
   and runs `rad-convert --arch museglimmer --recipe … --kv-cache-dtype
   i8 --max-ctx 1048576 -o … <checkpoint-dir>`. The spellbreak block
   replaces `build.ggufUrl`/`build.ggufSha256` with the safetensors
   source; the PEFT adapter is baked into the merged checkpoint and
   is NOT re-applied; no drafter in C05 (gated source — Q16).
   `replicas:` stays 0 in Git; the conversion is a live receipt on
   the owner's flip. C05 claims render + tests only.
8. C06 — build-init GPU claim (done). C07 — spellbreak seated as the
   `Medium` order-4 failover member (done; PR #692 open).
9. C08 (wave 8, depends_on C07) — Medium cooldown shape, RESEARCH
   round 3 §4: `model_info.allowed_fails: 0` + `model_info.cooldown_time:
   60` on all four Medium members, `litellm_params.num_retries: 0` on
   orders 1–3 only (order 4 inherits the global `2`), golden re-capture
   and a shape test; `order` / `max_fallbacks` / `fallbacks` /
   `context_window_fallbacks` / `simple-shuffle` / global
   `cooldown_time: 15` untouched, `session_affinity` and
   `background_health_checks` explicitly out (D41). Dev claims render +
   tests only; the blocking live-probe leg (coord/deploy, orders 1–3
   down / order 4 up) decides done vs `needs-replan`.

## Initial Deployment (the ONE `charts:` entry)
- Entry: category `gpu`, appName `radiance-glimmer-spellbreak-tp2`, file
  `services/gpu/prod/values.yaml` (`charts:` roster block, the `radiance-glimmer-*`
  region ~:308-315). Created by **C01**.
- Ordering gotcha (EXPLORE §F): the entry does not exist at step 3, so
  agent-deploy's `revision:` edit has nothing to point at. **Ruled here: C01
  authors the roster entry with `revision: ad-519-feat-glimmer-spellbreak-gguf-import`
  from the start** — the entry and its `revision:` land in the same commit/PR.
  Never authored as `version:` (flips source type — D17). The plan states
  agent-deploy's Initial-Deployment `revision:` edit is a **no-op for this run**;
  the watcher still opens the run's FIRST PR (coord bookkeeping). C01's AC pins
  the `revision:` line's presence.

## Lane facts C01 must carry (contract, from EXPLORE §A/§B — cited, not restated)
- Roster key `radiance-glimmer-spellbreak-tp2`; fullname law renders
  `gpu-radiance-glimmer-spellbreak-tp2` natively (no `fullnameOverride`); the
  litellm `api_base` bytes must match that host exactly.
- Release subtree in the C27 FLEET FORM (`app-template.models:` list, q4's shape):
  `RADIANCE_TP: "2"`, `RADIANCE_KV_CACHE_DTYPE: "i8"` (Glimmer attention class —
  i4r KV was refused at boot), `RADIANCE_MAX_MODEL_LEN: "1048576"` (trained window),
  `RADIANCE_NUM_SPECULATIVE_TOKENS: "15"` (DFlash2-in-pack), served id
  `muse-glimmer-30b-spellbreak` (coord ruling 5 — unchanged best guess),
  served-dtype env per
  the served-id law; controller resources `cpu 8/8`, `memory 40Gi/60Gi`,
  `amd.com/gpu-r9700: "2"` quoted and equal in BOTH maps.
- Parked posture: `replicas: 0` (glimmer lanes park/owner-gate; the ramp flip is
  the owner's). Test pins follow the standalone-pin posture (`GLIMMER_LANES`-class,
  not the active `LANES` census) if parked — C01 decides by that rule, not by taste.
- litellm lane row: D-P38 grammar `lane:glimmer-spellbreak-tp2-1m`, glimmer lane
  row shape (timeout/stream_timeout 7200, max_input_tokens 1048576, reasoning
  five-word set), no alias key, no fallback-chain membership.
- Pack identity is PLACEHOLDER until the owner build lands:
  `<PLACEHOLDER: built spellbreak .rad URL — owner HF upload location>` and
  `<PLACEHOLDER: built .rad lfsSha — post-build sha256>` at EVERY future site
  (fetch: sub-map url + lfsSha + marker). Tests pin structure and parked replicas;
  the 64-hex oid assertion arms apply once real hashes exist (C01 notes).
- Test surfaces the lane joins (EXPLORE §E, full map — C01 file list): radiance
  c06 glimmer test + testlib standalone pin, cf269 prefix-cache table, litellm
  `LANE_ROW_COUNT` 7→8 + golden re-capture (`airouter_testlib.rendered_config`),
  pipeline-models M8-B row, ai-router-trio `PRE_CHARTKEYS_SHA` re-freeze + seats,
  cf178-hop breakout-engines set. A new test file named outside the c06 stray-scan
  allowlist trips AC1 — extend the allow in the same commit if needed.

## Risks / assumptions
- **Upstream unknown (still open after research):** the 2.13.0 `rad-convert`
  flag surface for `muse_glimmer` and the fate of blocks/imatrix/mmproj/
  DFlash2/chat-template on a GGUF import are UNCONFIRMED (RESEARCH.md Q1) —
  the dispatched owner/CI import-attempt leg owns the answer; the plan assumes
  nothing either way.
- G-IMPORT `import-unproven` does NOT block C01 (coord ruling 2): the parked,
  PLACEHOLDER wiring is decoupled from the import proof. A later
  `import-failed` verdict triggers a follow-up replan, not a C01 edit.
- Research findings changing served-id/KV/window spelling trigger replan, not a
  silent chunk edit (`plan_status: needs-replan`). Q1's served-id remains a
  repo-local naming choice; a fallback-native re-quant would rename the served
  id to its quant family — that change alters chunk shape and goes to coord.
- Disk/PVC space for a new pack re-opens the owner space word (EXPLORE §A Q2
  precedent) — owner leg, flagged in Open questions.
- Pair-exclusion: a both-at-1 sync leaves a Pending pod; the plan never ramps.
- C02 dispatch is evidence-first: a red run is the expected outcome half the
  time (the import is unproven), and its value is the structured failure
  summary, not a green check. A green dispatch still does not prove TP2+i8
  serving — `import-ok` here means import + `rad-info` only (wave 4).
  Timeout/disk/tool failure at dispatch records `import-unproven-with-evidence`,
  never `import-failed` — infrastructure failure is not import failure.

## Open questions
One line per entry: every question planning raised and continued past rather than
parked on, with the guess the plan was built on. The plan-approval round presents
this list whole, in one batch; the answers come back the same way. `None` when the
plan carries no open input.

- **Q1 (EXPLORE H.1/H.3; RESEARCH.md adjudication: keep as best guess).** Exact served-id spelling for the spellbreak lane under the dtype-rides-the-served-id law? — recommended/best-guess taken: `muse-glimmer-30b-spellbreak` (no published `.rad` id exists to correct it; repo-local naming choice for the parked wiring) — impact: litellm `model:` bytes, cf178-hop engines set, RADIANCE_SERVED_ID; a fallback-native re-quant would rename it to the quant family — chunk-shape change, coord-bound.
- **Q2 (card facts; RESEARCH.md adjudication: confirmed).** Which quant of the spellbreak GGUF repo to import? — recommended/best-guess taken: Q4_K_M (18.43 GB, the repo's own recommendation; imatrix, 208 tensors Q8_0-protected) — impact: settles the import INPUT only; with a recipe the source quant is discarded, without one serving GGML K-quants at TP2/i8 is unproven (owner-leg checks).
- **Q3 (new-lane logistics; unchanged by research).** Where does the BUILT .rad live so the roster `fetch:` sub-map can pull it? — recommended/best-guess taken: owner uploads to HF like the existing packs, row `fetch: url` follows the sibling pattern; PLACEHOLDERs mark both url and lfsSha until the owner build lands — impact: placeholder resolution is an owner leg after the PR; repo shape does not change.
- **Q4 (EXPLORE H.3; RESEARCH.md adjudication: narrowed, coord ruling 4).** Does the spellbreak GGUF's mmproj need .rad-lane representation? — recommended/best-guess taken: no C01 env-shape change — vision is PACK-INTERNAL in native `.rad` packs; the GGUF `mmproj-BF16.gguf` is llama.cpp-side — impact: the owner/CI import-attempt leg must source and verify vision explicitly (a silently-dropped mmproj is a checked failure mode), not the lane.
- **Q5 (EXPLORE §A).** PVC/disk space word for staging a new pack on the 300Gi pack PVC (~291GiB face already)? — recommended/best-guess taken: owner space word, raised as a card comment when the build leg is dispatched — impact: staging feasibility only; no repo arithmetic (Q2 precedent).
- **Q6 (GATE MECHANICS — OVERTURNED by coord ruling 1, DECISIONS 2026-12-27).** Whether RESEARCH.md alone could ground the G-IMPORT verdict — taken at replan: NO; verdict is `import-unproven`, the owner/CI import-attempt leg is REQUIRED before Initial Deployment, and C01 is decoupled from the import proof (launches on the `import-unproven` citation, never claiming import-ok).
- **Q7 (RESEARCH.md open question 3 — fallback-leg only).** Does `rad-convert --reuse --lora` accept the published spellbreak PEFT adapter (`lora/`, r=32) on a Glimmer base `.rad`, and which `lora_alpha` governs (config 32.0 vs training-meta 64.0)? — recommended/best-guess taken: attempt it on the fallback leg with the config's 32.0 and record the outcome; alpha mismatch is an owner check item — impact: none on C01; decides fallback (b) at the follow-up replan.
- **Q8 (C02 runner inventory).** Does the `ubuntu-26.04` baked runner provide `curl`, `jq`, `python3`, `sha256sum` and the dind `docker` socket as proven in `builder-bootstrap.yaml`/`build-containers.yaml`? — recommended/best-guess taken: yes — `jq`/`python3`/`curl` are used by sibling workflows and `docker info`/`docker build` run on the same label; C02's diag step must check each tool + `docker info` and fail loud if any is missing, never assume silently — impact: a missing tool at dispatch is `import-unproven-with-evidence`, not a workflow defect.
- **Q9 (C02 binary location).** Where are `rad-convert`/`rad-info` inside `radiance:2.13.0`? — recommended/best-guess taken: `build/bin/rad-convert` (EXPLORE §D, cf-255 precedent) with `rad-info` beside it — impact: C02 must discover, not hardcode blindly — probe `build/bin/`, fall back to a bounded `find`, print the search, fail loud if absent; a missing `rad-info` degrades step 6 to output listing + import-log grep, verdict still recorded.
- **Q10 (C02 flag surface / attempt modes).** Does 2.13.0 `rad-convert` accept a GGUF positional pack-as-is, or does it need a recipe/`--draft-model`/`--tokenizer`/`--chat-template` surface? — recommended/best-guess taken: pack-as-is first, adding flags only if present in the captured `--help` text, logging the exact command — impact: dev must not invent flags; the workflow branches at runtime on the `--help` capture; `attempt_mode` takes `full` (default, all six steps) or `help-only` (stop after the `--help` capture, green iff help captured); any other value fails loud.
- **Q11 (C02 download/timeout).** Does an 18.43 GB Q4_K_M download + image pull + import fit the 60-minute runner ceiling? — recommended/best-guess taken: probably, with diag `df -h`/`free` printed first and no unbounded retries — impact: 60 is the runner ceiling, not a choice; a timeout at dispatch is `import-unproven-with-evidence`, not `import-failed`, unless the import step itself exits non-zero with an error.
- **Q12 (C05, GGUF path closed — RESOLVED by live evidence).** Is the GGUF pack-as-is path dead? — taken: YES, proven — live `rad-convert --plan-only --arch museglimmer --quant '*=cast:dtype=bf16'` and `--quant '*=ggml:type=q4_K'` both fail identically (`no architecture plugin claims 'museglimmer' at quantisation 'gguf_ftype_15'`); dispatch keys on the input's recorded descriptor before quant rules apply, and `museglimmer` serves only `(unquantised)` / `compressed-tensors` — impact: C05 builds from the merged BF16 checkpoint + recipe; the GGUF `build:` branch stays for other entries only.
- **Q13 (C05, PEFT adapter).** Is the published merged BF16 checkpoint already the LoRA merge, so the adapter must NOT be applied again? — recommended/best-guess taken: YES — README states the 208 edited tensors are merged (fp64 CPU merge) and the other 1,228 tensors are bit-for-bit upstream; the `lora/` adapter (r=32, `lora_alpha` 32.0 vs training-meta 64.0) is the same edit in standalone form — impact: C05 downloads no adapter and passes no `--lora`; a double-apply would corrupt the pack. Dev verifies the README statement against the repo before authoring; a contradiction stops the chunk.
- **Q14 (C05, 208-tensor Q8_0/imatrix protection).** Does the recipe preserve the GGUF's 208-tensor Q8_0 protection? — recommended/best-guess taken: NO — the recipe quantises q/o by gptq and k/v by bf16 cast; the imatrix and Q8_0 protection are properties of the GGUF source and are dropped with it (no published Radiance recipe recreates diff-vs-base protection — RESEARCH.md Q2). Best guess on effect: k/v bf16 is higher fidelity than Q8_0 for those two projections, so the loss concentrates on q_proj/o_proj — impact: recorded as an explicit open question in DECISIONS; quality receipt is the owner's live conversion + serve check, not a chunk gate.
- **Q15 (C05, flag surface).** Does 2.13.0 accept `--recipe`, `--kv-cache-dtype i8`, `--max-ctx 1048576`, and `--set quantization_config.quant_method=compressed-tensors` on a safetensors-dir input? — recommended/best-guess taken: pass exactly the brief's invocation (`--arch --recipe --kv-cache-dtype --max-ctx -o <dir>`) and NO `--set` — `--recipe`/`--kv-cache-dtype`/`--max-ctx` are evidenced in pre-2.13 fork docs and cf-255 2.9.0 usage only; `--set` is gostar77-only evidence — impact: a rejected flag fails loud at boot (live receipt), never silently serves a wrong pack; adding `--set` is a follow-up if the receipt shows a descriptor mismatch.
- **Q16 (C05, drafter).** Where does a DFlash2 drafter come from for the `museglimmer_ct` pack? — recommended/best-guess taken: NO source pinned in C05 — `meta-models/Muse-Glimmer-1.5-30B-DFlash2` returned 401 (gated) on planner read — so C05 ships a trunk-only recipe (no `dflash.*` rules, no `--draft-model`) and keeps `RADIANCE_NUM_SPECULATIVE_TOKENS: "15"` byte-identical — impact: if a trunk-only pack cannot serve with spec tokens 15, the owner flips spec to 0 and a follow-up adds `build.draft:` + `dflash.*` rules once a non-gated source is pinned; the follow-up shape is pinned in `chunks/C05.md`.
- **Q17 (C08, BLOCKING).** Does a connection-refused `hosted_vllm` lane cool under `allowed_fails: 0` in pinned 1.115.1, or does `_is_cooldown_required` suppress cooldown on an `APIConnectionError` string? — recommended/best-guess taken: config lands and the live-probe leg decides (second immediate `Medium` call must skip the cooled members with reduced pre-first-token latency); does-not-cool → `plan_status: needs-replan`, never a green on render/tests alone — impact: C08 cannot be marked done without the probe; a probe with orders 1–3 not actually down is inconclusive, never a pass (see QUESTIONS.md 2026-12-30 C08 entries).
- **Q18 (C08, order 4 retries).** `num_retries: 0` on all four Medium members or orders 1–3 only? — recommended/best-guess taken: orders 1–3 only; order 4 gets no `num_retries` key and inherits the global `2` — impact: the live tail keeps its last-resort retry budget if it itself fails.
- **Q19 (C08, cooldown length).** Per-deployment `cooldown_time` for Medium — `60` (RESEARCH §4) or a longer "parked" period? — recommended/best-guess taken: `60` on all four, global `15` untouched — impact: a parked lane stays out long enough to stop the walk but recovers hands-off; the global move would lengthen every other group's hold-out.
- **Q20 (C08, session affinity).** Does `x-litellm-session-id` survive the ai-router ingress to `gpu-litellm` (#50029)? — recommended/best-guess taken: unproven, `session_affinity` explicitly OUT of C08 — impact: enabling it on an unproven header path fails silently, and without working cooldowns it re-orders the walk instead of removing it; a header-forwarding probe + `session_affinity_repin_on_failover` existence check in 1.115.1 gate any follow-up.