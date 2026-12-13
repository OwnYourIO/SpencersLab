# EXPLORE.md — cf-255 "Swift Qwen4 35b in Radiance"

Scout grounding for AD-255: integrate the stock **Swift Qwen4-35B-A3B** model, served as a
Radiance (`.rad`) quant at **IQ4R (NOT IQ6R)**, into the gpu-cluster llama-swap fleet
("Radiance") and the LiteLLM routing front (`charts/litellm`, public name `ai-router`), so
the model is served and reachable. Owner configures consumers afterwards.

- Worktree: `/home/coder/SpencersLab/.agents/worktrees/cf-255-feat-swift-qwen4-35b-in-radiance`
- Branch: `cf-255-feat-swift-qwen4-35b-in-radiance` (HEAD `75c82a35a`, clean tree at scout time)
- Scout date: 2026-12-12. Read-only; this file is the only artifact.
- Skills loaded: `pipeline-conventions`, `llama-swap`. AGENTS.md loaded automatically.
- Line anchors below are content-cited (line numbers drift); quoted bytes are verbatim from
  the files named.

---

## 1. Where the llama-swap / Radiance serve config lives

### 1.1 Two layers: the chart mechanism and the gpu seat data

- **Chart (mechanism + llama.cpp catalog):** `charts/llama-swap/` (Chart version `2026.12.33`).
  - `charts/llama-swap/values.yaml` (2554 lines): `config:` block with the llama.cpp **model
    catalog** authored as `config.families:` (values.yaml:209 ff) — each family has a `quants:`
    ladder, derived id `<family>-<quant>`, merge precedence *family < rung < `config.models`*
    (per-ID override layer; "precedence disabled > cmd > composition", values.yaml:580-581).
    Every family ships `enabled: false` and services flip enablement; not-enabled rungs render as
    fail-fast echo ids (values.yaml:172-175). `startPort: 10001`, `apiKeys: []`, `globalTTL: 0`,
    `unloadTimeout: 30`, `sendLoadingState: true` (values.yaml top).
  - **The Radiance lanes are NOT llama.cpp catalog models.** They reach the gpu router only as
    `config.peers:` hops (peers are "invisible to the solver", services/gpu/prod/values.yaml:742-743).
    There is no `qwen4` family in the llama.cpp catalog today — the only qwen4 mentions in
    charts/llama-swap/values.yaml are arch comments (`qwen4exp`, lines 727, 2476).
  - Render path: `charts/llama-swap/templates/configmap-llama-swap.yaml` (chart values → ConfigMap).
  - Golden render: `charts/llama-swap/tests/golden/gpu.config.yaml` — the rendered gpu peers live
    at its tail (`radiance-q435:` / `radiance-q435-tp2:` / `strata:` blocks, ~lines 863-890).
- **gpu seat (router config + every radiance lane):** `services/gpu/prod/values.yaml` (5215 lines).
  - `llama-swap:` block at **:525** — `config.families` enablement (:540-578), `config.models`
    per-ID overrides/disabled echoes (:579-691), and `config.peers:` (:705-1052).
  - `modelsPvcSize` stays the chart default **300Gi** on gpu (:526-530); the claim is the shared
    weights disk (see §1.4).

### 1.2 The peers hop shape (how a radiance lane is registered with llama-swap)

The eighth-lane hop, `services/gpu/prod/values.yaml:982-991` (verbatim):

```yaml
      radiance-q435:
        proxy: http://gpu-radiance-q435.default.svc.cluster.local:8000
        models:
          - qwen4-35b-radiance
        timeouts:
          responseHeader: 1800
          connect: 30
        filters:
          setParams:
            "priority?": 0
```

Peer laws restated in the file (they bind every hop, cf-161 comments at :735-759, :863-880):
- **NO `/v1` suffix** on `proxy` — request paths append verbatim.
- `models` lists the lane's **one served id EXPLICITLY** (peers is not a blanket URL proxy);
  the id equals the lane's `RADIANCE_SERVED_ID` (honest-id law, D7).
- The id stays **OUT** of the outer matrix/models — peers are invisible to the solver.
- No `apiKey:` — keyless (cf-143 D8). `timeouts` 1800/30 cloned per lane.
- `filters.setParams "priority?": N` is the lane's OWN default class on the higher-wins ladder
  (radiance honors body `priority` with HIGHER-WINS — charts/radiance/values.yaml:42-51); the
  `?` suffix is set-if-undefined. The D47 `max_tokens?` clamp was DELETED on both qwen4 hops
  (cf-161 D56, :997-1003).
- Idle law: a resting (replicas 0) lane's hop answers a **loud 502** peer-proxy error — llama-swap
  neither health-checks nor hides peers (:756-759).
- **Single-source evidence law (cf-143 D13):** every hop conforms to its own evidence fixture,
  `charts/llama-swap/tests/evidence/radiance-<lane>-peers-expected.yaml` (nine exist, one per
  lane; "dev conforms values to it, never the reverse", :731-734). A NEW hop needs its own file.
- Uniqueness law: the pinned router grants NO unqualified route to an id advertised by more than
  one peer (:921-928) — one hop per served id, forever.

### 1.3 The radiance chart and lane data (how a model is actually served)

- **Chart:** `charts/radiance/` (version `2026.12.40`). It is MECHANISM ONLY — "ONE SHELL,
  SEVERAL RELEASES" (charts/radiance/values.yaml:16-27): image pin + digest ledger, fetch/serve
  script FORMs, probes, securityContext, the shared models claim. **LANE DATA ships complete in
  each release's roster block** (modelPath, fetch scalars, env, sizing) — never at chart level.
- **Engine image:** `docker.io/stilldeadcode/radiance`, tag **"2.9.0"** (charts/radiance/values.yaml:498-500),
  the SINGLE composing site for all nine releases (D39-A law, :520-585). Pin history: 2.4.1 → 2.6.0
  (the qwen4-35b-a3b pack floor, D39-A) → 2.7.0 (closed the gfx1100 kernel gaps that gated the q435
  boot, D44) → 2.9.0 (D58, current). The 2.9.0 digest ledger comments are at :502-585.
- **Name-collision law** (values.yaml:1-13): "Radiance" here is the StillDeadcode C++/HIP ENGINE;
  `charts/vllm`'s `vllm-radiance-mxfp4` is a DIFFERENT artifact (magiccodingman vLLM FORK);
  Strata (Niko1221) is unrelated.
- **Fetch mechanism:** init container `radiance-fetch` (curlimages/curl:8.24.0, values.yaml:679-684)
  runs the chart-owned `fetch.sh` FORM (values.yaml:153-196): curl-resume download of the lane's
  `.rad` pack onto the shared claim, **sha256 gate against `radianceFetch.lfsSha`**, success marker
  `.staged-<sha>` written only on match; marker+pack present = skip. Empty scalars trip a loud
  guard (:163-166). MARKER interpolates `$LFS_SHA` at boot.
- **Serve mechanism:** main container runs the chart-owned `serve.sh` FORM (values.yaml:204-384):
  renders `radiance.yaml` from `RADIANCE_*` env and `exec radiance --config <file>` (2.x transport —
  pre-2.0 flags are boot-killers). Required env guards (:242-246): `RADIANCE_MODEL_PATH`,
  `RADIANCE_SERVED_ID`, `RADIANCE_TP`, `RADIANCE_MAX_MODEL_LEN`, `RADIANCE_KV_CACHE_DTYPE`.
  Served id IS the `models:` entry key (:375). KV dtype legal set on 2.x: `bf16 / i8 / i6r / i4r /
  fp8` (:259-261). Optional arms: tp-wire, host-pool-mib, kv-resident, prefix-cache-mib/ttl,
  placement, ngram-placement, num-speculative-tokens, max-num-batched-tokens,
  checkpoint-interval, temp/top-p/top-k/min-p, rope-scaling, gpu-headroom-mib. Fallback:
  `max-num-seqs` 8 (shipped fallback is law, :262-275).
- **Probes/port:** `/health` only, port 8000, startup 180×10s ceiling (values.yaml:600-635).
  Service port 8000 (:734-745); **NO ingress on any radiance lane, by ruling** — the engine is
  reachable only through the llama-swap peers hop / litellm direct api_base (:740-745).
- **Persistence:** `existingClaim: llama-swap` (the 300Gi claim), mounted `/models` read-only for
  serve, read-write for the fetch init (values.yaml:747-765). Packs live at
  `/models/radiance/*.rad` + `.staged-*` markers (:751-753). "DO NOT DELETE anything under /models
  you did not stage" (:753-756).
- **GPU pools** (values.yaml:54-105): the node advertises `amd.com/gpu-r9700` (TWO cards) and
  `amd.com/gpu-w7900` (ONE card, gfx1100, added in the W7900 wave). q435 TP1 claims 1/1 on
  `gpu-w7900`; q435-tp2 claims 2/2 on `gpu-r9700`. W7900 claimants alternate (at most one UP).

### 1.4 The lane roster and the lane-data blocks (services/gpu/prod/values.yaml)

- **Roster** (`charts:` map, :59-297) — nine radiance releases of the SAME chart dir; internal
  shape is three keys (`namespace: default`, `ServerSideApply: "false"`, `chart: radiance`; the
  fn lane is keyless, chart==appName):
  `radiance` (:180), `radiance-q27` (:203), `radiance-flash-tp1` (:214), `radiance-q27-tp2` (:218),
  `radiance-q27-i4r` (:231), `radiance-i4r` (:246), `radiance-long-context` (:262),
  `radiance-q435` (:278), `radiance-q435-tp2` (:294).
  Application name law: `serviceName + appName` → `gpu-radiance-q435` etc. — the host the peers
  hop routes to; a key drift silently breaks the route (:272-274). Keyless chart: no
  bitwardenIds, no custom-values leg (the trio law's documented skip, D8/D54).
- **Lane data** — top-level `<appName>:` keys at the file foot (the appset-charts merge law, §5.2):
  `radiance:` :1700, `radiance-q27:` :2260, `radiance-flash-tp1:` :2676, `radiance-q27-tp2:` :2899,
  `radiance-q27-i4r:` :3098, `radiance-i4r:` :3311, `radiance-long-context:` :3816,
  `radiance-q435:` :4235, `radiance-q435-tp2:` :4765.
- **The q435 lane block is the template to clone** (`radiance-q435:`, :4235 ff):
  - `app-template.modelPath: /models/radiance/qwen4-35b-a3b-iq4r-v4-df2.rad` (:4267)
  - `app-template.radianceFetch:` (:4273-4276) — `lfsSha: 22a77600f3848e6697bef8ca68754bc30a5f8e51a539c4a38ae07a61c35d2c43`,
    `url: https://huggingface.co/StillDeadcode/qwen4-35b-a3b-iqr-v4/resolve/main/qwen4-35b-a3b-iq4r-v4-df2.rad`,
    `marker: /models/radiance/.staged-$LFS_SHA`. Pack: 43,512,446,976 bytes (40.52 GiB), ungated,
    **iq4r rung by owner ruling** (the planning sketch authored iq8r and the ruling cut it,
    :4241-4243), DFlash2 head ("df2" suffix).
  - `controllers.radiance.replicas: 1` (:4328, cf-161 D46 "set the scale for q435 to 1").
  - Memory band: requests 24Gi / limits 40Gi (Burstable BY RULING D40; roster note line 127),
    cpu 8; claim pair EQUAL 1/1 on `amd.com/gpu-w7900`.
  - Container env (:4416 ff, FOURTEEN entries): `RADIANCE_MODEL_PATH` (= modelPath),
    `RADIANCE_KV_CACHE_DTYPE: "i4r"` (:4450-4451, D52 owner ruling — KV i4r, NOT the weights rung;
    "iq4r is weights-pack vocabulary" :4427), `RADIANCE_SERVED_ID: qwen4-35b-radiance` (:4455-4456),
    `RADIANCE_TP: "1"` (:4460-4461), `RADIANCE_MAX_MODEL_LEN: "1048576"` (:4470-4471, native 1M,
    no rotary override), `RADIANCE_MAX_NUM_SEQS: "12"` (D54 "on the 435 w7900 do 12 lanes"),
    vendor sampler set temp 1.0 / top-p 0.95 / top-k 20 / min-p 0.0 (D48/D59, the published
    `Qwen/Qwen4-35B-A3B` thinking-mode numbers), ngram placement disk, prefix-cache mib/ttl,
    spec 0. Absences are contract (no TP_WIRE, no rope, no host-pool, :4353-4369).
  - TP2 sibling (`radiance-q435-tp2:`, :4765 ff): same model at TP2 on the r9700 pair, ctx 262144,
    seqs 16, spec 3 (DFlash2 drafting — the only drafting lane besides the flash family), and it
    **stages the SAME file** the TP1 lane stages (`modelPath: /models/radiance/qwen4-35b-a3b-iq4r-v4-df2.rad`,
    :4851; D55a reverted its iq5r pack to the q435 file, :4824-4843) — marker shared, no second fetch.
- **Disk face gotcha (planning-critical):** the 300Gi llama-swap claim carried 290.91 GiB written
  after the D55 wave — **9.09 GiB headroom** (`.agents/notes/radiance-multi-instance-roster.md`
  line 140; values :4824-4829 census). "the next pack move impossible without a delete" — a NEW
  ~40 GiB pack needs either a stranded-file delete (the U-3 leg frees 27.58 GiB) or an owner
  claim expansion. Never a silent grow from git (:526-530).

### 1.5 Model file acquisition summary

There is **no model-download job, no hostPath, no per-lane PVC**: packs are fetched by the
per-pod init container (curl-resume + sha256 + marker) from ungated HuggingFace `resolve/main`
URLs onto the shared `llama-swap` PVC at `/models/radiance/`. `modelPath` / `RADIANCE_MODEL_PATH`
/ the fetched URL are the D43 "pack truth" — they move together or not at all (:4244-4245).

---

## 2. charts/litellm — the LiteLLM routing front

- **Identity:** chart `charts/litellm/` (Chart.yaml version `2026.12.8`, app-template subchart
  5.4.0). Public name **ai-router**; public host `ai-router.<domain>` + cluster hop
  `ai-router.gpu.<domain>` (ingress seat `services/gpu/prod/values.yaml:369-375`, backend
  Service `gpu-litellm`, port 4000); equal alias `litellm.<domain>` (D37, :378-380 ff);
  proxy-local hub entry `services/proxy-local/prod/values.yaml:325-343` (API-only, no SSO).
  Chart/release identity is LITELLM; ai-router is the PUBLIC name only (tests/services/
  ai-router-trio.sh header).
- **Config shape:** `charts/litellm/values.yaml` (1462 lines). Root `config:` (:130 ff) renders
  through `templates/configmap-litellm.yaml` into config.yaml. Sections: `general_settings`
  (:131-157, master_key from env, `store_model_in_db: false` DB-less default — the root
  `database.enabled` gate overrides it true at the gpu seat, template :22-23), `litellm_settings`
  (:158-239, prometheus label groups, drop_params), `router_settings` (:240-352, routing
  simple-shuffle, 2h timeouts, `enable_pre_call_checks`, `context_window_fallbacks` ladder,
  health-check routing, `cooldown_time: 15`, `model_group_alias`), `model_list` (:353 ff —
  **69 `model_name:` entries**).
- **model_list entry shape** (lane row, :424-433 verbatim):

```yaml
  - model_name: lane-q435
    litellm_params:
      model: hosted_vllm/qwen4-35b-radiance
      api_base: http://gpu-radiance-q435.default.svc.cluster.local:8000/v1
      api_key: none
      timeout: 7200
      stream_timeout: 7200
    model_info:
      max_input_tokens: 1048576
      supports_reasoning: true
```

  - `model: hosted_vllm/<wire-id>` — the wire id is the lane's RADIANCE_SERVED_ID; the
    `hosted_vllm/` prefix is the LiteLLM provider tag (the lanes speak OpenAI on port 8000).
  - **api_base points DIRECTLY at the lane Service** (`gpu-radiance-<lane>.default.svc.cluster.local:8000/v1`)
    — LiteLLM does NOT route through llama-swap. The llama-swap peers hop (§1.2) is the SECOND
    route, for clients hitting the llama-swap router. A new served model needs BOTH seats to be
    reachable by both client classes.
  - `model_info.max_input_tokens` is the rung: 262144 dense / 524288 long-context / 1048576
    q435 terminal. `supports_reasoning: true` on every lane.
- **Aliases:** `router_settings.model_group_alias` (:343-352) maps public ids → lane names;
  `qwen4-35b-radiance: lane-q435` (:351) and `qwen4-35b-radiance-tp2: lane-q435-tp2` (:352)
  already exist. Route aliases (`route:<name>`) are model_list rows themselves (not aliases) —
  e.g. `route:large-context` (:517-526) rides `hosted_vllm/qwen4-35b-radiance` at the 1048576
  terminal rung; `route:coord`/`route:coord-easy` (:579-604) ride q435 with
  `reasoning_effort: high` + `extra_body.priority: 2` (the priority stamps; radiance
  higher-wins, D4/D16 commentary :123-125). The cf-205 role×tier matrix rows (:561-578 comment)
  are the catalog twins; effort words are lane-vocabulary-bound (flash {low,medium,xhigh},
  q435 {low,high,xhigh}, disjoint, :570-572).
- **Fallback chain:** `context_window_fallbacks` (:254-329) — `lane-q435-tp2 → lane-long-context`
  (:267-268); the sixteen q435 rows are TERMINAL on 1048576 and take no hop (:311-313 comment).
  A new lane row needs a chain entry only if it sits on a non-terminal rung.
- **What a new model route needs (grounded checklist from the existing lanes):**
  1. a `model_list` lane row (`lane-<name>`, hosted_vllm wire id, direct api_base, rung);
  2. a `model_group_alias` entry if a public id should resolve to it;
  3. optionally `route:` rows (role/tier/class grammar) with effort words + priority stamps;
  4. a `context_window_fallbacks` entry if non-terminal;
  5. re-capture the golden (see §6);
  6. catalog trio rows in `.opencode/opencode.jsonc` if a new served id is introduced (§3).
- **Secrets:** four Bitwarden LOGIN items (`bitwardenIds:` :37-41) — litellm (master key),
  litellm_salt_key, litellm_pg (DSN password leg), litellm_sso (Keycloak client); real UUIDs ride
  the per-app seat `litellm:` block in `services/gpu/prod/values.yaml:490-512` and
  `custom-values/gpu/prod-values.yaml:21-25`. SSO callback `https://ai-router.spencerslab.com/sso/callback`.
  A model-route change touches NONE of this.
- **No DB-stage surprise:** `database.enabled: true` at the gpu seat (:497-499) with the
  gpu-pg-litellm CR (`services/gpu/prod/templates/pg-litellm.yaml`); the ConfigMap template flips
  `store_model_in_db` accordingly. Irrelevant to routing rows.

---

## 3. Where `qwen4-35b-radiance` appears today (the coord-family id registry)

The id is ALREADY DECLARED on every surface (it is the cf-205 coord-family model):

| Surface | Location | Shape |
|---|---|---|
| OpenCode provider catalog | `.opencode/opencode.jsonc` `provider.gpu-ai.models` **:1853-1877** | trio `qwen4-35b-radiance` / `-urgent` / `-low`, `modelID` == key, `limit.context: 1048576`, `body.priority` 0/2/0; provider `baseURL: https://llama.spencerslab.com/v1` (:220) — the llama-swap PUBLIC host until transition card T1 moves it to ai-router (cf-179 D8/OQ-2, :221-226) |
| Pipeline route law | `.opencode/skills/pipeline-models/SKILL.md` :29-45 | `route:coord`/`route:coord-easy`/`route:dev-easy`/… → `gpu-ai/qwen4-35b-radiance → fail loud` rows (the alias table) |
| LiteLLM | `charts/litellm/values.yaml` :351 (alias), :424-433 (lane-q435), :517+ (route rows) | §2 |
| gpu router peers | `services/gpu/prod/values.yaml` :982-991 | §1.2 |
| gpu lane roster + data | `services/gpu/prod/values.yaml` :278-281 (roster), :4235 ff (lane) | §1.4 |
| Rendered golden | `charts/llama-swap/tests/golden/gpu.config.yaml` :863-872 | peers render |
| Roster note | `.agents/notes/radiance-multi-instance-roster.md` :127 (TP1), :140 (TP2) | the lane census table |
| Prior ticket record | `.agents/plans/2026/2026-11-cf-161-chore-update-radiance-1/` (DECISIONS.md, EXPLORE.md incl. boot receipts) | the cf-161 wave that landed the q435 pair |

The `route:` alias rows in `.opencode/opencode.jsonc` (:242 ff, "cf-179 alias block") are
PROVISIONED-NOT-LAUNCHABLE until T1; the body.priority trios stay live on llama-swap meanwhile.

---

## 4. Existing Swift / Qwen4-35B related entries (search results)

- **"swift" (case-insensitive) — ZERO hits against Qwen4/radiance/litellm/llama-swap.** The only
  Swift hits are Strata-era: "Swift 1.5" / SC117 Swift-1.5-abliterated in
  `.agents/plans/2026/2026-10-cf-86-feat-more-strata-models/RESEARCH.md` (:62, :85, :138, :192 —
  a Strata FAMILIES entry) and one MTP-acceptance aside in
  `.agents/notes/radiance-second-gpu-tp2.md:334` ("the swift1.5 card's pre-upload smoke run").
  Neither is the card's "stock Swift Qwen4-35B-A3B". **The Swift pack identity is NOT grounded in
  this repo — it is a research escalation (§8 OQ-1).**
- **"iq4r"** — exists: the q435 lane's weights rung (pack `qwen4-35b-a3b-iq4r-v4-df2.rad`) AND the
  KV dtype class (`RADIANCE_KV_CACHE_DTYPE: "i4r"`, D52). The card's "IQ4R (NOT IQ6R)" reads as
  the WEIGHTS rung choice; note `i6r` is also a legal KV dtype (:259-261) — planning must not
  conflate the two vocabularies (:4427: "iq4r is weights-pack vocabulary").
- **"iq6r"** — zero hits repo-wide.
- **"rad-convert"** — zero hits repo-wide.
- **"QWEN4-35B.md"** — zero hits as a file; ONE in-repo citation at
  `services/gpu/prod/values.yaml:4437`: "docs/QWEN4-35B.md prices the i8 step at mean KL 0.1366
  vs the bf16-KV reference" — i.e. the upstream radiance engine repo's docs dir. The card's
  "Radiance docs QWEN4-35B.md exists upstream" matches this citation; the file itself is upstream,
  not vendored here (§8 OQ-2).
- **"qwen4"** in-repo surfaces: charts/radiance/values.yaml comments (qwen4exp arch, engine pin
  history), services/gpu/prod/values.yaml (the q435 pair), charts/litellm/values.yaml (§2),
  .opencode/opencode.jsonc (§3), charts/llama-swap arch comments, tests/cf178-* model-route
  surfaces, `.agents/notes/radiance-*` notes, the cf-161 ticket folder.

---

## 5. Image / container conventions (question 4) and ApplicationSet structure (question 5)

### 5.1 Model-serving images

- **Radiance lanes use NO containers/ image.** The engine image is upstream
  `docker.io/stilldeadcode/radiance:2.9.0` (Docker Hub, renovate-annotated pin, single composing
  site §1.3); weights arrive by the curl-resume init fetch (§1.5). There is no "ready-made radiance
  model container" wired anywhere in this repo.
- **`containers/` inventory** (custom images, forge-only push fleet): audio-ad-detection,
  brother-ptouch-automation, coder-workspace, forgejo-host-runner, forgejo-runner,
  gpt-researcher(+frontend), music-assistant, okd-enketo, renovate-mcp, snapcast, **strata**,
  traefik-mqtt-allowlist, **vllm-radiance-mxfp4**, wekan-mcp. The two radiance-adjacent ones are
  the vLLM FORK (`containers/vllm-radiance-mxfp4`, magiccodingman engine — NOT the StillDeadcode
  engine; naming law §1.3) and strata (Niko1221 engine). Neither is a model-serving convention
  for this card.
- **"issac123321" / "issac" — ZERO hits repo-wide.** ghcr references exist fleet-wide but only
  for ordinary app images (actualbudget, archon, …); no ghcr MODEL image is referenced. If the
  card's "ready-made container" refers to an upstream model image (e.g. a Swift-provided container
  bundling the pack), it has no in-repo precedent — research escalation (§8 OQ-4). The repo's
  designed path for a new .rad model is: new roster release + lane block + peers hop + litellm
  row, pack fetched at first boot (§1).

### 5.2 ApplicationSet structure

- **`services/gpu/prod/`** — the gpu cluster seat. `templates/appset.yaml`: ApplicationSet
  `gpu-appset`, matrix generator `clusters: {}` × list `[{serviceName: gpu, baseChartVersion:
  1.0.198, values: <the whole values file>}]`. Every release under the `charts:` map renders from
  THIS repo via `charts/base/templates/appset-charts.yaml`: an internal entry (no `version:` key)
  takes the `path:` branch — `chart:` override wins over appName for the chart dir
  (appset-charts.yaml:67-70 area, "the chart:-key branch", services/gpu/prod/values.yaml:186-190);
  Application name = `serviceName + appName` (`gpu-radiance-q435`); helm params domain /
  clusterName / serviceName / appName are injected; per-app values merge = the top-level
  `<appName>:` key's contents ONLY ("appset-charts.yaml merges ONLY the contents of the top-level
  <appName>: key into the release", services/gpu/prod/values.yaml:487-489, 1727-1728).
  `templatePatch` carries the ServerSideApply / custom-values-URL machinery.
- **Governance for this card:** `services/gpu/prod/values.yaml` governs the llama-swap router
  (`llama-swap:` :525), the litellm seat (`litellm:` :490), the ingress hosts (`ingress.subdomains`
  :331 ff — `llama` public host on gpu-llama-swap:8080, `ai-router` on gpu-litellm:4000), and all
  nine radiance releases (roster + lane blocks). `services/gpu-ai/prod/values.yaml` (826 lines)
  retains ONLY strata + the vllm-radiance FORK history — the radiance family relocated to gpu at
  cf-160 C02 and the gpu-ai side is STRIPPED (enforced by `tests/services/radiance-relocation.sh`
  p2: "gpu-ai carries no ACTIVE radiance entry/subtree/hop — only comments"). Do NOT put anything
  radiance-side in services/gpu-ai.
- **ArgoCD applies everything** — never `kubectl apply` from this repo (AGENTS.md hard rule);
  lane boots at sync carry their git replicas value (no hand-scale; every sync re-applies git).

---

## 6. Validation commands available (question 6)

- **helm:** `~/.local/bin/helm` (v3.16.4+g7877b45) — `export PATH=$HOME/.local/bin:$PATH` first
  (AGENTS.md: without it pytest mass-skips its helm-guarded tests).
- **Per-chart suites (pytest, run PER DIRECTORY — basenames duplicate across suites):**
  - `charts/llama-swap/tests/` — incl. `test_config_parity.py`, `test_new_roster.py`,
    `test_radiance_peer.py`, `test_peer_uniqueness.py`, `test_catalog_contract.py`,
    `test_config_schema.py` (vendored schema `tests/schema/config-schema.v266.json`),
    `llama_swap_testlib.py` (the frozen ENABLEMENT table authority), golden
    `tests/golden/gpu.config.yaml`.
  - `charts/litellm/tests/` — `test_alias_surface.py` (route/lane/priority contracts; derives
    alias names from the RENDERED surface via `airouter_testlib.route_sep`), `test_config_golden.py`
    (parsed-YAML equality against `golden/config.yaml`; **re-capture ONLY through the test session
    via the CAPTURE recipe** in that file — `helm dependency update charts/litellm` +
    airouter_testlib render + `yaml.safe_dump`, golden/README.md), `test_fallback_chain.py`,
    `test_render.py`, `test_uniqueness.py`, `test_mcp_surface.py`, `TEST_SPEC.md`.
  - `charts/radiance/tests/` — `radiance_testlib.py` (the lane-shape authority: I4R_MEMORY,
    LONGCTX_MEMORY, Q9_PAIR_TABLE, LANE_POOL_CLAIM), `test_contract.py`, `test_render.py`,
    `test_resting_lanes.py`, `test_w7900_reprice.py`, `test_tp2_variants.py`, `test_catalog_family.py`,
    `receipt_gate.py`, `test_lane_prose_authority.py` — a new lane must satisfy the render/pool/
    claim suite.
- **Repo-surface shell suites:** `tests/services/radiance-relocation.sh` (p5 pins the NINE
  `appName: radiance` expectations — a tenth release must extend that list, :490-504),
  `tests/services/ai-router-trio.sh` (before-state fingerprints pin the gpu `charts:` key list —
  a new roster key moves the 25-key hash), `tests/services/ai-router-contract.sh` (live-probe
  contract: lane replicas census, litellm metrics), `tests/litellm-catalog/surface.sh` (catalog ↔
  rendered-config parity arbiter, c1/c2), `tests/cf178-model-routes/surface.sh` (model-route law).
- **Quality gate:** `npx aislop` (AGENTS.md; `aislop ci --changes` in CI on touched files).
- **Chart validation for this card:** `helm lint` + `helm template` on `charts/litellm`,
  `charts/radiance`, `charts/llama-swap` (helm is at ~/.local/bin). There is no docker daemon in
  agent sessions (CI-deferred rule applies only to container builds — not needed here).

---

## 7. Upstream references (question 7)

- **Codeberg:** the only in-repo Codeberg content is Forgejo-machinery research
  (`.agents/notes/2026-12-05-run524-long-jobs.md`, cf-11 RESEARCH) — nothing radiance-related.
  If the radiance engine repo (StillDeadcode/radiance) has moved to or mirrors on Codeberg, that
  is ungrounded here — research escalation (§8 OQ-3). In-repo upstream citations of the engine are
  GitHub-shaped (issue numbers #949/#1008-1011/#1038, Docker Hub tags, `docs/GUIDE.md`,
  `docs/QWEN4-35B.md` at services/gpu/prod/values.yaml:4437 and the cf-161 EXPLORE).
- **rad-convert:** zero in-repo hits. The engine-side conversion tooling (if that is what
  rad-convert is) is upstream-only — research escalation (§8 OQ-3).
- **Prior deep grounding to read before planning:** `.agents/plans/2026/2026-11-cf-161-chore-update-radiance-1/EXPLORE.md`
  (~3800 lines: boot receipts, engine transport law, q435 lane authoring) and its
  `DECISIONS.md` (D40-D59 era rulings), plus `.agents/notes/radiance-multi-instance-roster.md`
  (the live lane census) and `.agents/notes/radiance-on-target-acceptance.md`.

---

## 8. Open questions (research / planning escalations)

1. **Needs research: yes — the Swift pack identity.** What "stock Swift Qwen4-35B-A3B" resolves
   to: HF org/repo/file names for the IQ4R rung (and what the IQ6R alternative file would have
   been), lfs sha256, byte size, gated-or-not, whether it carries a DFlash/MTP head or is truly
   stock, and whether the upstream docs table (docs/QWEN4-35B.md) spells a different repo name
   (the existing TP2 lane hit exactly that 307-redirect case: "the docs table spells the repo
   `…-iq5r-df2` and that name 307-redirects", services/gpu/prod/values.yaml:4788-4790). Nothing
   named Swift exists in this repo (§4).
2. **Needs research: yes — upstream docs/QWEN4-35B.md contents.** The in-repo citation (:4437)
   proves it exists upstream and prices KV rungs; the stock-model serving recipe (sampler set,
   KV dtype ladder bf16 > i8 > i6r > i4r, window, drafter legality) should be read from it rather
   than re-derived. Also confirm the engine-version floor for a STOCK (non-df2) pack against the
   fleet pin 2.9.0.
3. **Needs research: yes — rad-convert + "ready-made container".** Where rad-convert lives and
   whether the Swift model needs conversion or ships ready; whether any ready-made radiance model
   container image exists (the card's hint; zero in-repo trace, "issac123321" unknown — §5.1).
4. **Planning decision: new lane vs retarget.** The existing `radiance-q435` lane ALREADY serves
   a Qwen4-35B-A3B at iq4r (StillDeadcode df2 pack). The card's integration is either (a) a NEW
   release + hop + litellm row + catalog trio with a NEW served id, or (b) a pack retarget of the
   existing lane. The fleet's pack-move precedent is a retarget-with-dated-record (D55a: TP2
   reverted to the TP1 file); a new id additionally owes the priority-ladder arithmetic (urgent
   ladder 9/8/7/6/5/4/3/2 fully consumed; new trios need the named no-cheap-queue amendment,
   .opencode/opencode.jsonc:1815-1836 commentary) and the litellm alias grammar.
5. **Planning decision: disk face.** 9.09 GiB headroom on the 300Gi claim (§1.4) — a new ~40 GiB
   pack needs the U-3 delete leg (frees 27.58 GiB) or an owner claim expansion; both are owner
   calls, never silent.
6. **Planning decision: card pool + boot state.** W7900 (1/1, gfx1100, alternation with q27 +
   flash-tp1) vs R9700 pair (2/2, exclusive of five lanes); replicas boot state follows the
   resting-lane law unless the owner rules a boot-now (the D40/D46 dated exceptions).
7. **Planning decision: KV dtype + ctx + seqs for the new lane.** The existing lane runs KV i4r /
   ctx 1048576 / seqs 12 by dated owner rulings (D52/D40/D54); a stock pack may re-price these —
   boot-print-adjudicated, per the fleet's receipt law.

---

## 9. Gotchas (scout-collected, bite-order)

- **litellm golden is test-session-owned:** any config.yaml change reddens
  `charts/litellm/tests/test_config_golden.py` until the golden is re-captured through the
  CAPTURE recipe (§6) — a silent rehash defeats the pin.
- **New peers hop owes its own evidence fixture** (`charts/llama-swap/tests/evidence/
  radiance-<lane>-peers-expected.yaml`, D13 law) and the gpu values conform to it, never the
  reverse; `test_peer_uniqueness.py` + the one-hop-per-id router law (:921-928) are the teeth.
- **`tests/services/radiance-relocation.sh` p5 pins the nine appName list** and p2 forbids ANY
  active radiance text in services/gpu-ai — a tenth release extends p5's `want` list; a gpu-ai
  stray reddens p2.
- **`tests/services/ai-router-trio.sh` before-state fingerprints pin the gpu `charts:` key set**
  — adding a roster key moves the 25-key hash; the suite's falsifier constants move only via the
  test session.
- **pack truth triple:** `modelPath`, env `RADIANCE_MODEL_PATH`, and the fetch URL must move
  together (D43); the marker names the sha, so a retarget re-fetches once.
- **Engine pin is ONE byte for nine releases** (charts/radiance/values.yaml:498-500, D39-A) —
  never author a per-release image override; a pin move is a fleet act with a dated record.
- **`hosted_vllm/` + direct api_base is the litellm convention** — do not point litellm at the
  llama-swap router for a lane; the peers hop serves the llama-swap client class only.
- **priority polarity is HIGHER-WINS on radiance** (charts/radiance/values.yaml:42-51) — the
  retired vLLM 1/5/9 table is the opposite polarity; porting numbers runs the board backwards.
- **idle lanes answer loud 502** — expected, never "fixed" by hiding the hop.
- **ArgoCD applies everything**; lane replicas in git are the boot state; every sync re-applies
  git over a hand-scale.
- **aislop/comment-slop** apply to every comment this work writes (AGENTS.md quality rules);
  the fleet's comment style is dated-rider prose ("annotate, never rewrite") — match it.

---

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-cf-255-feat-swift-qwen4-35b-in-radiance/EXPLORE.md]
commands_run: [grep/glob/read repo searches (radiance, qwen4, swift, iq4r, iq6r, rad-convert, codeberg, issac, QWEN4-35B.md) => pass, git log/status/branch => pass, helm version => pass (v3.16.4 at ~/.local/bin)]
deviations: none
friction: none
open_questions: (1) Swift Qwen4-35B-A3B pack identity — HF repo/file/lfsSha/size/gating, IQ4R vs IQ6R rung files, head type (Needs research: yes); (2) upstream docs/QWEN4-35B.md serving recipe for the stock model (Needs research: yes); (3) rad-convert location + whether a ready-made model container exists (card hint; zero in-repo trace) (Needs research: yes); (4) planning: new lane vs q435 retarget, served-id + priority-ladder arithmetic if new; (5) planning: 9.09 GiB disk headroom on the 300Gi claim — delete leg or owner expansion; (6) planning: card pool + boot state + KV/ctx/seqs re-price
next_suggested: coord launches agent-research for OQ-1..3 (the Swift pack + upstream docs), then agent-plan with this EXPLORE + cf-161's ticket folder as grounding