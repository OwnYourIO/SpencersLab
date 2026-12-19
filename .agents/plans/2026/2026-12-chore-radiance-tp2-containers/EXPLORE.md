# EXPLORE.md — AD-350 chore: radiance tp2 containers (version/memory) + load-path & GPU-VM memory investigation

Scout grounding for board card AD-350 (MmrkZrwqduYCb7raa). All paths relative to
worktree root; line numbers read at this worktree's HEAD (2026-12-18).
Multi-scout shape per `pipeline-conventions` EXPLORE.md contract — this run writes
ONE named section pair; a later scout appends its own.

## Section: "Config change + load-path grounding" (original ask)

### 1. The radiance engine image and the 2.9.0 / 2.10.1 version question

- **Single composing site:** `charts/radiance/values.yaml:497-502` —
  `image.repository: docker.io/stilldeadcode/radiance`, `tag: "2.9.0"` with the
  renovate annotation at :499 (`# renovate: datasource=docker depName=docker.io/stilldeadcode/radiance`).
  The digest ledger comment (:503-538) records the 2.9.0 pair: amd64 manifest
  `sha256:e89e74c1…` + tag INDEX `sha256:cd312e7a…` — both re-verified live against
  the Docker Hub tags API this run (2.9.0 index digest still `cd312e7a…`).
- **The version numbers ARE upstream radiance engine release tags** (Docker Hub
  `stilldeadcode/radiance`), not a llama.cpp version, not a Dockerfile ARG.
  `charts/radiance/Chart.yaml:8` carries `appVersion: "2.9.0"`.
- **Fleet pin law (D39-A):** the comment block at `charts/radiance/values.yaml:521-523`
  states this line is the image's ONLY composing site — the lane subtrees carry NO
  per-release image override, so one byte moves all nine releases. The card's split
  ("swift tp2 → 2.9.0, flash tp2 → 2.10.1") therefore implies a per-lane image
  override, which has **no in-repo precedent**; flag for planner (either the fleet
  moves together, or a per-app values override must be introduced — the
  `chart:`-key multi-release pattern in `services/gpu/prod/values.yaml` supports
  per-release values via the per-app subtree, so the mechanism exists even though
  no image override precedent does).
- **Live upstream state (Docker Hub tags API, read 2026-12-18):** `2.10.1` EXISTS —
  pushed 2026-12-16T18:19Z, amd64 digest `sha256:50b818f14d8e54b01948386863575f2a17ca12cd9d0cc19d6ed13c1cdc3f5a85`,
  460,016,955 B, same digest as `latest`; `2.10.0` pushed 2026-12-16T11:25Z
  (digest `sha256:b2faff5c…`); `2.9.0` pushed 2026-12-10. Never-hand-bump law:
  this pin is Renovate-owned (the annotation above); a manual bump here still
  requires the D2 digest-ledger comment update (retire the old pair as CLOSED
  provenance, record the new one) per the ledger law at :503-511.
- **NOT the same thing:** `containers/vllm-radiance-mxfp4/` is a separate vLLM
  re-export artifact (`docker.io/magiccodingman/vllm-radiance:1.0.736`,
  Dockerfile:36) for the R9700 vLLM lane — unrelated to the radiance engine
  versioning in this ticket. Do not conflate.
- Current fleet pin history: 2.4.1 → 2.6.0 (cf-161 D39-A) → 2.7.0 (D44) → 2.9.0
  (D58, 2026-12-10; the 2.8.0 target was overridden by the `hc_write_read_bf16`
  row evidence, `charts/radiance/values.yaml:556-563`). Caveat recorded at
  :577 — "zero boot receipts exist for 2.9.0" was the D58-era state; swift-tp2
  has since booted on it (roster D59 records the owner's post-2.9.0-boot word).

### 2. Workload specs — the tp2 pods

- **Fleet home:** `services/gpu/prod/values.yaml`, per-app lane subtrees (one
  `chart: radiance` release each, Application name `gpu-<lane>`):
  `radiance`:1975, `radiance-q27`:2535, `radiance-flash-tp1`:2958,
  `radiance-q27-tp2`:3211, `radiance-q27-i4r`:3410, `radiance-i4r`:3623,
  `radiance-long-context`:4128, `radiance-q435`:4556, `radiance-q435-tp2`:5101,
  `radiance-swift`:5513, `radiance-swift-tp2`:5721.
- **swift tp2 pod** = release `radiance-swift-tp2` → Application `gpu-radiance-swift-tp2`
  (R9700 pool `amd.com/gpu-r9700` 2/2). Memory band TODAY: requests 40Gi /
  limits 60Gi at `services/gpu/prod/values.yaml:5915` / `:5919` (Burstable by the
  q435-tp2 D57 precedent). **Ambiguity for the planner:** the card's "28 GB system
  memory" is SMALLER than the current 40Gi request — read it against the live
  pods_top reality (swift-tp2 actually uses ~47 GiB RSS, §scope-expansion item 1)
  before treating it as a reduction; it may mean a ceiling raise or a
  misunderstanding. Owner-language, boot-print-adjudicated class.
- **swift-tp2 env inventory** (subtree :5721-5925): `RADIANCE_MODEL_PATH
  /models/radiance/swift-qwen4-iq4r-v4-bf16ple.rad` (58.30 GiB pack, HF
  `djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R`), KV `i4r`, served id
  `swift-qwen4-35b-radiance-tp2`, `RADIANCE_TP 2` + `RADIANCE_TP_WIRE wht6`,
  `RADIANCE_MAX_MODEL_LEN 1048576` (native 1M, TERMINAL lane), `RADIANCE_MAX_NUM_SEQS 16`,
  `RADIANCE_NGRAM_PLACEMENT disk` (:5858), `RADIANCE_PREFIX_CACHE_MIB 32768`
  (:5872 — raised from 16384 by AD-269/cf-269), TTL 0, `RADIANCE_NUM_SPECULATIVE_TOKENS 3`
  (native-MTP drafter, block 40), sampler set 1.0/0.95/20/0.0. Replicas 1 (D-P44).
- **"flash tp2 pod" — naming ambiguity, ground both readings:**
  - The flash TP2 LANES are `radiance` (fn, 110Gi/110Gi at :2379/:2383),
    `radiance-i4r` (120Gi/120Gi at :4061/:4065) and `radiance-long-context`
    (120Gi/120Gi at :4516/:4520); `lane:flash-tp2-524k` routes to
    `radiance-long-context` (`charts/litellm/values.yaml:430`, lane def :540-546).
  - The LIVE flash pod is `radiance-flash-tp1` (W7900 pool, 110Gi/110Gi at
    :3199/:3203, replicas 1) — and the card's load-log quote ("pod hosted on the
    W7900") matches flash-tp1, the W7900 claimant. Planner must resolve which pod
    "flash tp2" names before editing a version byte.
  - flash-tp1 env (subtree :2958-3211): pack
    `/models/radiance/qwen3.8-next-flash-iqr-v4.rad`, KV `i8`, served id
    `qwen3.8-flash-next-radiance-tp1`, TP 1, `RADIANCE_MAX_MODEL_LEN 524288` +
    `RADIANCE_ROPE_SCALING yarn:2`, `RADIANCE_HOST_POOL_MIB 43000`,
    `RADIANCE_KV_RESIDENT 32768`, `RADIANCE_PREFIX_CACHE_MIB 32768` (:3130),
    `RADIANCE_NUM_SPECULATIVE_TOKENS 3` (:3144-3145), ngram `disk` (:3150).
- **MTP knob:** `RADIANCE_NUM_SPECULATIVE_TOKENS` is the engine's speculative
  (MTP/DFlash) depth on every lane; both flash and swift lanes already author 3.
  "2.10.1 with MTP" most likely = the 2.10.1 engine's MTP path; no in-repo fact
  about what changed in 2.10.x (upstream release notes not in repo — research leg
  if needed).
- **Routing surfaces (do not edit blindly):** llama-swap peers hop for swift-tp2 at
  `services/gpu/prod/values.yaml:1190-1194`; litellm alias map :430/:445, lane
  definitions `charts/litellm/values.yaml:540` (`lane:flash-tp2-524k`) and :607
  (`lane:swift-tp2-1m`); catalog trios in `.opencode/opencode.jsonc`
  (`swift-qwen4-35b-radiance-tp2` :1551-1596 block, flash-next trios :1147-1437).
  `charts/llama-swap/` itself hosts NO radiance model entries (grep: swift appears
  only in tests evidence files) — the fleet runs as independent charts/radiance
  releases; cite the radiance chart, not the llama-swap skill (precedent: the
  cf-269 EXPLORE's §0 naming correction).

### 3. Load-path grounding ("radiance I load: … 0.5 GB/s, container offset N")

- **What the offset points at:** the engine reads its pack from `/models`, mounted
  from the **`llama-swap` PVC** — `charts/radiance/values.yaml:746-763`
  (`persistence.models.existingClaim: llama-swap`, serve container read-only,
  fetch init read-write). Live PVC read: 300Gi, `storageClassName: local-path`
  (provisioner `rancher.io/local-path`, selected-node `gpu`, Bound) — i.e. a
  **node-local filesystem volume on the gpu VM's disk**, no network backend.
  Chart default is 300Gi (`charts/llama-swap/templates/pvc-llama-swap-default.yaml`,
  gpu rides the default per its comment).
- **The engine's own load echo** (format from the card + the 2026-11 perf EXPLORE's
  composed-argv receipts): `radiance I load: X GiB of Y GiB read, Z GB/s, at
  container offset N` is engine stdout in the pod log; the "container offset" is
  the read position within the pack file on that mount.
- **Peer facts:** both pods run on the SAME node (`gpu`) — the W7900/peer split is
  GPU-pool, not node. A 12-15x read-rate gap between two pods on one node's local
  disk is therefore NOT a different-disk story at the volume layer; candidate
  causes to investigate (NOT adjudicated here — analysis leg): page-cache warm vs
  cold (the ~6 GB/s peer likely reads a warm/partially-cached file), O_DIRECT vs
  buffered reads (the ngram disk path is documented O_DIRECT), concurrent IO
  contention (node io PSI is nonzero: avg60 ~1.05, `nodes_stats_summary`), and
  per-file layout/fragmentation on local-path. The card's "container offset
  59657482240" (~55.6 GiB into a 58.3 GiB file) suggests a resumed/re-read window,
  not a cold full read.
- **Version/memory interaction:** `RADIANCE_NGRAM_PLACEMENT disk` reads stream
  through a bounded O_DIRECT row cache (roster D55/D57); a 2.10.x engine change to
  the load path would be upstream — no in-repo evidence either way. Not found in
  repo: any load-rate regression record between 2.9.0 and 2.10.x.

### 4. Read-side surfaces (MCP ids, no deep queries)

- **Kubernetes:** `readonly-gpu-kubernetes` (tools used this run: `nodes_top`,
  `pods_list`, `pods_top`, `nodes_stats_summary`, `resources_get`). Label
  `app.kubernetes.io/name=radiance` selects the fleet; namespace `default`;
  node name **`gpu`** (single node, both GPU pools). Live pods at probe time:
  `gpu-radiance-flash-tp1-7c8f58d76-v5qs7` (10.42.0.221),
  `gpu-radiance-swift-tp2-6bc6d75cfb-dkg5d` (10.42.0.223), plus
  `gpu-llama-swap-84655c9bcb-z987c`. Pod logs (the "radiance I load:" lines) via
  `pods_log` or Loki.
- **Grafana:** `readonly-global-grafana`. Prometheus datasource uid **`prometheus`**,
  Loki datasource uid **`P8E80F9AEF21F6940`** (recorded in
  `.agents/plans/2026/2026-11-bug-radiance-flash-tp2-perf/EXPLORE.md` §0 — pre-relocation
  scout, same stack; verify at use). Loki gotcha from that file: `query_loki_logs`
  takes **`startRfc3339`/`endRfc3339`** (plain `startTime` is silently ignored);
  pod identity is in `structuredMetadata.pod`, not a stream label. Dashboards found
  by search: **`radiance`** (uid `radiance`, folder Inference) — engine metrics;
  **`k8s_views_nodes`** (Kubernetes/Views/Nodes) and **`rYdddlPWk`** (Node Exporter
  Full) for node memory/disk-IO. No dedicated GPU/VRAM dashboard exists (searches
  "gpu"/"rocm"/"amd" return nothing relevant) — VRAM history is PromQL against the
  `prometheus` ds (node_exporter hwmon/amd telemetry, feat-gpu-hw-exporters;
  metric shapes in `.agents/notes/2026-12-05-gpu-hw-metrics-receipts.md` and its
  ticket's RESEARCH Ask A).
- **Radiance engine metrics** (for load-window correlation): `radiance:*` and
  `up{job="radiance"}` families, 15s scrape on gpu (D18,
  `services/gpu/prod/values.yaml:5940-5960` block).

### 5. Prior decisions worth the planner reading

- `.agents/notes/radiance-multi-instance-roster.md` — the roster's single prose
  authority: pool law, memory-band ruling chain (D27/D32/D33/D36/D39-B/D57),
  ngram placement law (D55: disk one file for the pod vs ram pins per-rank),
  "do-not-harmonize" tier law (D38), ENV_DEFAULTED/D-20 law (a byte equal to the
  fallback authors nothing).
- `charts/radiance/values.yaml:497-578` — the pin's full dated bump chain with
  evidence (D39-A/D44/D58) and the ledger law.
- `.agents/plans/2026/2026-12-chore-radiance-swift-prefix-cache-32g/EXPLORE.md` —
  the cf-269/AD-269 precedent: exact edit surface + the test-law teeth
  (`charts/radiance/tests/radiance_testlib.py` pair-law re-pin, FLASH_PAIR_LAW
  authored-count) any swift-tp2 env edit trips. Its line numbers are stale (pre-AD-269
  merge); the value it moved (16384→32768) is now live at :5872.
- `.agents/plans/2026/2026-11-bug-radiance-flash-tp2-perf/` and
  `…27b-tp2-perf/` — perf-scout method + Grafana call shapes + composed-argv
  receipts (ai-gpu-era; cluster facts superseded by the cf-160 relocation).
- cf-161 DECISIONS D34 (KV saturation event record), D57 (boot-exceeded-band-raise
  precedent — the shape the "28 GB" ask should follow), D58 (2.9.0 pin evidence).

## Section: "Owner scope expansion" (GPU-VM memory inventory, ngram, KV, ceiling, Grafana)

Owner added mid-run: GPU-VM system-RAM inventory, ngram cache placement, KV
limits, RAM ceiling, Grafana history ids. Grounded facts:

### 1. Where the system memory goes (live reads, `readonly-gpu-kubernetes`)

- Node **`gpu`**, capacity AND allocatable memory **216316448Ki = 206.3 GiB**
  (`resources_get` Node). NOTE: this supersedes the repo's recorded 172.65 GiB
  allocatable (roster D32/D33 epoch-B) — the VM was enlarged again; every
  in-repo RAM sum quoting ~172 is era record. Planner must re-anchor.
- Current usage (`nodes_stats_summary`): usageBytes ~209.7 GB, workingSet
  ~203.5 GB, rss ~182.1 GB, available ~18.0 GB → **~93% used, matching the owner's
  read**. Swap 0.
- Pod reality (`pods_top`): `gpu-radiance-flash-tp1` **111.5 GB (~103.9 GiB)**,
  `gpu-radiance-swift-tp2` **50.5 GB (~47.1 GiB)**, `gpu-llama-swap` 46 MiB;
  every other pod ≤ ~2.7 GB (biggest non-radiance: a coder workspace pod at
  2.67 GB). So the ~93% is **~151 GiB of the two radiance pods' RSS** — not page
  cache (node rss/workingSet gap is ~21 GB at node level, mostly kubelet/system),
  not tmpfs (shm emptyDir capped 2Gi/pod, `charts/radiance/values.yaml:785-790`),
  not image layers (on-disk, ephemeral). Inside the pods the consumers are the
  pod-cgroup-charged classes the roster names: prefix-cache/park tiers
  (32 GiB each lane), checkpoint/slot stores, host pools (flash-tp1
  `RADIANCE_HOST_POOL_MIB 43000`), `RADIANCE_KV_RESIDENT` (flash-tp1 32768), and
  engine anon. The disk-placed ngram tables are NOT RSS (bounded O_DIRECT row
  cache, roster D55/D57).
- Requests-vs-actual gap to reason about: flash-tp1 requests 110Gi and uses
  ~103.9 GiB (fits); swift-tp2 requests 40Gi and uses ~47.1 GiB — **the swift-tp2
  pod is running ~7 GiB ABOVE its request against a 60Gi limit** (the D57
  exceeded-and-raised class; the card's "28 GB" ask interacts with this — see §2
  ambiguity note).

### 2. Ngram placement — swift-tp2 and flash-tp1

- Env knob: `RADIANCE_NGRAM_PLACEMENT` per lane in
  `services/gpu/prod/values.yaml` — live values by lane start line: radiance
  `disk` (:2300), flash-tp1 **`disk`** (:3150), q27-i4r `disk`, i4r `ram`,
  long-context `ram`, q435-tp2 `disk`, swift `disk`, swift-tp2 **`disk`**
  (:5858). (q27 lanes author none.)
- **Both cards' pods (swift-tp2, flash-tp1) sit on DISK today.** The cache/pack
  files live under `/models/radiance/*.rad` + the engine's ngram table files on
  the `llama-swap` PVC — **local-path provisioner, node-local SSD on `gpu`,
  300Gi** (live PVC read; the roster's "290.91 GiB of 300 GiB claimed" disk-face
  note at D55 makes headroom tight — a placement move changes read path, not
  disk usage; the SSD-usage observation is the PACKS on that PVC, ~291 GiB).
- Moving to RAM (`ram`) — the in-repo laws the planner must carry: ram pins a
  PRIVATE locked copy per rank (TP2 doubles it; q435-tp2 precedent: a ~38 GiB
  table would be a ~38 GiB term inside a 40 GiB ceiling — D55); the pack table
  streams through a bounded row cache on disk and "never enters host RSS" (D57) —
  so moving swift-tp2's ngram to RAM ADDS to the ~93%-full node; flash-tp1 at
  110Gi/110Gi has no slack for a table raise. Disk placement requires a
  filesystem with direct I/O (boot refuses otherwise). Boot-print-adjudicated;
  do-not-harmonize law.

### 3. KV limits / concurrent-session knobs

- Per-lane KV/session knobs (all in the lane subtrees above):
  `RADIANCE_MAX_MODEL_LEN` (window: swift-tp2 1048576, flash-tp1 524288+yarn:2,
  i4r/long-context 262144/524288), `RADIANCE_KV_CACHE_DTYPE` (i8/i4r/fp8 — the
  bytes-per-token lever, roster D52), `RADIANCE_MAX_NUM_SEQS` (swift-tp2 16,
  flash-tp1 falls back to 8 — the session-count bar), `RADIANCE_HOST_POOL_MIB`,
  `RADIANCE_KV_RESIDENT`, checkpoint-slot auto-classes (~1/8-host-RAM cap,
  D34/D37 records), prefix tier `RADIANCE_PREFIX_CACHE_MIB`/`_TTL`.
- The roster's D52 (i4r halves KV bytes), D55 (TP2 KV-per-rank math), D34
  (saturation-event record: KV pool 100% at 18-20 slots) and D57 are the KV
  budgeting record; the engine's own pool-backs boot line is the adjudicator
  (fleet law "PRINT ADJUDICATES"). No llama-swap-side KV config exists for this
  fleet (charts/llama-swap hosts no radiance entries).

### 4. RAM ceiling / headroom arithmetic inputs

- Capacity 206.3 GiB; working set ~195 GiB (93%); available ~16.8 GiB at probe.
- Committed requests on the node: flash-tp1 110Gi + swift-tp2 40Gi + standing
  co-tenants (the roster's D36 census of 22.60 GiB is stale — re-derive with
  `pods_list` + requests if the planner prices a co-boot).
- GPU pools on the node: `amd.com/gpu-r9700: 2`, `amd.com/gpu-w7900: 1`
  (capacity == allocatable; device-plugin note:
  `.agents/notes/2026-12-05-gpu-device-plugin-capacity.md`).

### 5. Grafana ids for past usage (see §4 of the first section)

- Node memory + disk-IO history: dashboards `k8s_views_nodes`, `rYdddlPWk`
  (Node Exporter Full); engine/VRAM: dashboard `radiance` + raw PromQL on ds
  `prometheus` (no VRAM dashboard exists); logs: Loki ds `P8E80F9AEF21F6940`.
  All via `readonly-global-grafana`.

## Not found / needs live read (explicit)

- What changed in radiance 2.10.0/2.10.1 upstream (release notes / load-path or
  MTP changes): NOT in repo — research leg if the plan needs it (Needs research:
  yes, small).
- The exact meaning of "28 GB system memory" for swift-tp2 (below its 40Gi
  request; above/below its ~47 GiB actual): owner-language ambiguity — question
  for the coord/owner round.
- Which pod "flash tp2" names (flash-tp1 live pod vs a parked flash TP2 lane):
  same — owner disambiguation.
- Node page-cache/tmpfs breakdown beyond kubelet stats (needs host access — no
  pod-exec tier; owner-run host receipts pattern per
  `.agents/notes/2026-12-05-gpu-hw-metrics-receipts.md`).