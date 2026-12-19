# FINDINGS.md — AD-350 C01: live-evidence investigation

Deliverable for chunk C01 (board card AD-350). Every claim carries its evidence:
a pod-log line, a metric query + result, or a repo cite. Statements marked
**(inference)** are readings of the evidence, not receipts. Live reads were all
`readonly-gpu-kubernetes` / `readonly-global-grafana`; no `admin-*` call was
made and no cluster object was mutated.

Read-time anchors (all 2026-12-19 UTC): node `gpu` **booted 02:19:52Z**
(`nodes_stats_summary` node `startTime`), so every pod and the page cache was
COLD. `gpu-radiance-flash-tp1-7c8f58d76-v5qs7` created ~02:42Z (age 81m at the
04:03Z probe), `gpu-radiance-swift-tp2-755846c8-s7nsw` created ~03:51Z (age
12m). Running images at probe time (`pods_get`): flash-tp1
`docker.io/stilldeadcode/radiance:2.10.1`, swift-tp2
`docker.io/stilldeadcode/radiance:2.10.0` — the live fleet is already on
2.10.x while this worktree's pin byte still reads 2.9.0 (Renovate PR #371
merged fleet-side; DECISIONS 2026-12-18 coord entry).

## 1. Slow-load finding (W7900 0.4–0.5 GB/s vs peer)

### Receipts

`pods_log gpu-radiance-flash-tp1-7c8f58d76-v5qs7` (tail 300000, filtered),
boot window:

```
I load: 8.04 GiB of 65.48 GiB read, 0.5 GB/s, at container offset 59657482240
I load: 16.08 GiB of 65.48 GiB read, 0.4 GB/s, at container offset 68285468672
... (8 progress lines, 0.4 GB/s from line 2 on) ...
I load: one pass over the container, 65.62 GiB read in 197.4 s (0.4 GB/s) for 1 rank(s); 24.1 s of that was the disk (2.9 GB/s)
I load: 101230 weight(s), 63.18 GiB of planes, rearranged for their kernels by 16 worker(s) behind the read, 615.72 MiB held at most; done 197.4 s after the read began
I load: 101869 weights, 65.48 GiB placed from 65.62 GiB of container read
I load: 2 weight(s), 47.68 GiB, read in place from the container's mapping -- not copied and charged to no pool; 47.68 GiB of the container stays page-cached for them
```

The owner's card quote (offsets `59657482240`, `68285468672`, "65.48 GiB") is
**verbatim this pod's current boot** — the quote is not from an older epoch.

`pods_log gpu-radiance-swift-tp2-755846c8-s7nsw` (tail 20000), same filter:

```
I load: one pass over the container, 20.14 GiB read in 8.6 s (2.5 GB/s) for 2 rank(s); 8.6 s of that was the disk (2.5 GB/s)
I load: 2 weight(s), 76.30 GiB, read in place from the container's mapping ... 38.15 GiB of the container stays page-cached for them
```

Node level (`query_prometheus` ds `prometheus`, `rate(node_disk_read_bytes_total
{cluster="gpu",device="sda"}[1m])`): a 0.5–0.6 GB/s one-minute blip at
03:50–03:51Z — the swift 8.6 s burst averaged out; no device other than sda/sr0
is read-active.

### Finding — the discriminating evidence class

The engine's own wall-vs-disk split discriminates: **the storage layer is not
the bottleneck.** flash-tp1's disk ran at **2.9 GB/s** (65.62 GiB in 24.1 s of
disk-busy time) — healthy, and in the same band as the peer's 2.5 GB/s. What
took 197.4 s was the **placement phase around the read**: 87% of the wall
(~173 s) had the disk idle while the engine placed 65.48 GiB — 33.37 GiB moved
into VRAM pools by the mover, a 43.18 GiB pinned host-pool budget
(`host_pool 43.18 GiB budget` boot line; `RADIANCE_HOST_POOL_MIB 43000`
authored in the flash-tp1 subtree), and 63.18 GiB of planes rearranged by 16
workers — on a node at ~93% memory occupancy with io PSI avg60 ≈ 1.06
(`nodes_stats_summary` node io.psi). swift-tp2's read, by contrast, was fully
disk-bound (wall == disk == 8.6 s) because it moves far less through the pools
(mover took 9.90 GiB/rank; host_pool 485 MiB).

Excluded candidates (EXPLORE §3): **page-cache warm/cold is excluded on the
container-read path** — the sweep reads via the O_DIRECT `DirectFile` path
(RESEARCH §2, `core/device/directio`), which bypasses page cache, and both
pods cold-booted after the 02:19:52Z node restart anyway. **Different-disk is
excluded** — one node, one `local-path` PVC (`llama-swap`, 300Gi, Bound;
`resources_get` PVC), both pods on node `gpu` (`pods_list`). **Disk contention
is second-order** — the disk was idle 87% of flash's load wall.

**(inference)** Within the placement phase the strongest suspect is the pinned
host-memory work (pinning/copying ~43 GiB host pool + the KV-stream mirror
region under memory pressure), with DMA-queue gating as a contributor — the
boot log itself carries `I mover: a DMA batch went to the compute stream
instead (the DMA queue is too far behind; first of possibly many)`. The
receipt that would split mlock cost vs memory-bandwidth vs DMA gating inside
placement is a per-phase engine debug trace or host-level per-process IO/membw
counters during the load window — **neither is reachable read-only** (no
pod-exec tier; engine debug flags are a mutation). Named as the discriminating
receipt AC2 requires.

Two corrections to the card's framing, both evidenced: (1) the peer does not
load at 6 GB/s **on this boot** — swift-tp2 measured 2.5 GB/s; 6 GB/s is an
older-epoch figure, so the live gap is ~6x (0.4 vs 2.5), not 12–15x. (2) The
2.10.x bump neither caused nor fixes this (RESEARCH §2: `core/engine_load.cpp`
byte-identical 2.9.0→2.10.1) — consistent with the observation that flash-tp1
**on 2.10.1** is the slow one.

## 2. GPU-VM memory inventory (~93% system RAM)

### Receipts (`nodes_stats_summary` node `gpu`, 04:03:15Z; `pods_top` default ns)

- Capacity = allocatable **206.3 GiB** (216316448Ki, EXPLORE §scope-1 re-anchor).
- usage 211.19 GB (95.3% of 221.5 GB), workingSet 205.03 GB (**92.6% — the
  owner's ~93%**), rss 182.84 GB, kubelet availableBytes 16.48 GB (**15.35
  GiB**). Swap 0. node_exporter `node_memory_MemAvailable_bytes{cluster="gpu"}`
  reads ~30.9 GB at the same minute — the gap is reclaimable page cache the
  kubelet number does not count as available.
- `pods_top`: `gpu-radiance-flash-tp1` **111525040Ki = 106.4 GiB**,
  `gpu-radiance-swift-tp2` **51243252Ki = 48.9 GiB**, `gpu-llama-swap` 45 MiB;
  all 91 pods sum 172.9 GiB; the two radiance pods are **155.3 GiB of it**.
  Biggest non-radiance: a coder workspace 3.0 GiB; langflow 1.35, litellm 1.15,
  docling 1.15 GiB.
- Requests vs actual (`pods_get`): flash-tp1 req=lim **110Gi**, actual 106.4
  GiB — fits. swift-tp2 req **40Gi** / lim 60Gi, actual 48.9 GiB — **8.9 GiB
  above its request** (the D57 exceeded-band class; EXPLORE §scope-1 said
  ~7 GiB at scout time, now ~8.9).

### Where the RAM actually goes — the arithmetic closes

The owner's premise ("most models being in VRAM") is right about weights
(flash vram_weights 33.37 GiB; swift 9.96 GiB/card) — the RSS is the
**engine's authored pinned-host tiers**, and the boot prints account for it:

| tier (boot-print receipt) | flash-tp1 | swift-tp2 |
|---|---|---|
| pinned host pool (`host_pool … budget`) | 43.18 GiB | 0.47 GiB |
| KV pinned mirror / host tier | 52.41 GiB mirror (`kv streaming: … 52.41 GiB of pinned host mirror`) | 32.00 GiB host tier (`kv tiers: … 32.00 GiB, 1205097 entries`) |
| checkpoint slots (pinned) | 8.79 GiB (80 × 112.48 MiB) | 11.85 GiB (192 × 63.23 MiB) |
| **sum** | **104.4 GiB** | **44.3 GiB** |
| observed pod RSS | **106.4 GiB** | **48.9 GiB** |
| residual (engine anon + bounded row caches) | ~2.0 GiB | ~4.6 GiB |

**(inference — strong):** the ~93% is these tiers, not page cache (node
rss/workingSet gap ~22 GB is kubelet/system/inactive-file), not tmpfs (shm
capped 2Gi), not image layers. flash-tp1's mirror is the single biggest
consumer on the node.

## 3. Ngram placement pricing (SSD → RAM, swift-tp2 + flash-tp1)

### Receipts

- Both lanes are `disk` today, confirmed live in the boot prints:
  `I placement: n-gram table (38.15 GiB) disk: as asked` (swift-tp2) and
  `(47.68 GiB) disk: as asked` (flash-tp1). Env cites:
  `services/gpu/prod/values.yaml:5858` (swift-tp2), `:3150` (flash-tp1).
- Storage is one `local-path` PVC (`llama-swap`, 300Gi, Bound — `resources_get`);
  the roster's ~291 GiB-of-300 disk-face note (D55) is **packs**, and disk-
  placed ngram tables stream through the bounded row cache and "never enter
  host RSS" (roster D55/D57; EXPLORE §scope-2) — the owner's high-SSD
  observation is the packs, not the tables.
- Headroom: **15.35 GiB** kubelet-available (this section's §2 receipts).

### Pricing against headroom — recommendation: KEEP DISK (confirms the plan's evidence point)

- **swift-tp2 (TP2):** `ram` pins a PRIVATE locked copy **per rank** (roster
  D55; the TP2 doubling). 38.15 GiB × 2 = **~76.3 GiB** locked host — 5x the
  node's 15.35 GiB available. Not affordable; it would OOM the node or force
  eviction of the radiance pods themselves.
- **flash-tp1 (TP1):** 47.68 GiB locked host — 3.1x available. Same verdict.
- The move would also not shrink SSD usage (placement changes the read path,
  not disk occupancy — EXPLORE §scope-2).

**Finding:** evidence CONFIRMS the plan/DECISIONS position (DECISIONS
2026-12-18 plan entry): keep `disk` on both lanes. A `ram` move is only
priceable if the node gains ≥ ~60 GiB (swift-tp2 alone) of RAM first — which
§4 prices against the same 15.35 GiB ceiling.

## 4. KV-ceiling quantification (why round 4–5; how much RAM raises it; the ceiling)

### Receipts (boot prints, both pods, 2.10.x)

swift-tp2:
```
I kv: the pool backs 31% of the worst case (16 sequences all at 1048576 tokens), 5.0 full-length sessions; a larger --host-pool-mib gives the cache more
    kv_attn        full    11 layers  block    4 tok  page 11.17 KiB  1317110 blocks = 14.03 GiB  (5268440 tokens)
I kv: the cache can grow to 18.45 GiB a card -- 5268440 tokens of context, 5.0 sessions at 1048576, 3.48 KiB a token at kv-cache-dtype i4r ...
I kv tiers: a finished conversation's KV is copied to host memory at once (32.00 GiB, 1205097 entries, 4820388 tokens of context) ...
```
Runtime traffic on the pod shows sessions growing round over round: prompts
81k → 257k tokens within the first 12 minutes of serving
(`req … prompt=81358` … `prompt=257866` in `pods_log`).

flash-tp1:
```
I kv: the pool backs 100% of the worst case (8 sequences all at 524288 tokens), 8.0 full-length sessions
I kv: the cache can grow to 9.00 GiB a card -- 4194304 tokens of context, 8.0 sessions at 524288, 13.91 KiB a token at kv-cache-dtype i8
W --kv-resident 32768 raised to 65664 tokens: one decode step can select 16416 blocks of 4 tokens (--max-num-seqs 8 x 4 rows x 513), and the ring must hold them
I --kv-streaming: ring of group 'kv_attn' raised to 322636 tokens (80659 blocks), the depth its one-layer prefill stage ... already reserves in vram_kv (no extra VRAM)
I kv streaming: 1 group(s) stream (kv_attn): up to 52.41 GiB of pinned host mirror a rank ... the mirror holds every sequence at full length (4194304 tokens)
```

The 2.10.1 floor: `kStreamFloorTokens` 32768 → **49152** (48K; RESEARCH §5,
`kvstream/plan.h@v2.10.1`). On this boot the floor is **subsumed**: the
union-bound raise (65664 tokens = 8×4×513 blocks×4) exceeds both 32768 and
49152, and the ring (322636 tokens) is reserved by the prefill stage at "no
extra VRAM" — so the floor change costs flash-tp1 nothing on this lane shape.

### The three sub-asks, with arithmetic

**Why round 4–5.** swift-tp2's VRAM pool is **5268440 tokens** (18.45 GiB at
i4r, 3.48 KiB/token). Its own boot headline is **5.0 full-length (1048576-token)
sessions**. Agent sessions on this lane grow every round (observed 55k→257k in
12 min; the lane's terminal window is 1048576), and with prefix retention "the
demand is live sessions, not running requests" (boot line). At ~250k–500k
tokens of accumulated context per session, 4–5 concurrent sessions reach
1.0M–2.5M tokens and the pool + 32 GiB LRU host tier begin evicting live
sessions — **(inference, the one mapping step:)** the owner's "round 4–5" is
swift-tp2's ~5-session full-length ceiling arriving at realistic (not full)
per-session contexts. flash-tp1's equivalent headline is 8.0 full-length
524288 sessions; at the observed ~160–200k agent prompts that is ~20+ sessions
of raw capacity, gated by `RADIANCE_MAX_NUM_SEQS 8` fallback — so if the
owner's 4–5-round pain is on the flash lane, the binding constraint is more
likely the streaming mirror/pinned-host path than the VRAM pool
**(inference)**.

**How much RAM raises it.** Host RAM does **not** raise the VRAM pools —
those are card-bound. RAM buys exactly two things, both priced:
- flash-tp1 mirror: 52.41 GiB holds every sequence full-length (4194304
  tokens) ⇒ **~6.55 GiB pinned host per full-length 524288-token session**
  (52.41/8). Node free = 15.35 GiB ⇒ **at most +2 full-length sessions**, and
  that spends the entire headroom (§2) — not viable as an act.
- swift-tp2 host tier (32.00 GiB, LRU): absorbs *finished* conversations;
  it does not raise live-session capacity at all.
The cheap levers are VRAM-side and RAM-free: flash-tp1 KV dtype **i8 → i4r**
halves bytes/token (13.91 → ~7 KiB), doubling the 4194304-token pool to ~8.4M
(roster D52 precedent); expert-loan rebalance (experts hold 28.72 GiB of
flash's 38.96 GiB elastic) trades decode locality for KV room. swift-tp2 is
already i4r; its levers are `RADIANCE_MAX_MODEL_LEN`/window and
`RADIANCE_MAX_NUM_SEQS 16`.

**The ceiling.** Node: 206.3 GiB, 15.35 GiB kubelet-available, swap 0 — the
RAM-side ceiling is ~+2 full-length flash sessions (§4 arithmetic above) or
nothing; any bigger ask is a node-RAM upgrade decision (owner leg). VRAM-side:
W7900 47.98 GiB (33.37 fixed in weights) and R9700 2×31.86 GiB (9.96/rank in
swift weights) are hard caps; swift-tp2's full-length ceiling stays **5.0
sessions** at 1048576 window regardless of host RAM.

## 5. Grafana past-usage evidence

Dashboards (EXPLORE §scope-5, via `readonly-global-grafana`): node memory +
disk-IO history — **`k8s_views_nodes`** (Kubernetes/Views/Nodes) and
**`rYdddlPWk`** (Node Exporter Full); engine metrics — **`radiance`** (folder
Inference). No VRAM dashboard exists; VRAM history is PromQL on ds `prometheus`.
Logs: Loki ds `P8E80F9AEF21F6940` (gotcha: `startRfc3339`/`endRfc3339`).

Raw PromQL pulled this run (ds `prometheus`, `cluster="gpu"`):

- `node_memory_MemAvailable_bytes` over 02:35–02:55Z (flash load window):
  97.4 → **33.0 GB at 02:37Z** → back to ~96 GB (02:41–02:44) → **31 GB from
  02:45Z** and flat — the flash pod's tiers landing. (The 02:37/02:41
  oscillation predates the pod's ~02:42Z creation: **(inference)** boot-window
  churn of the node-restart pod wave, likely the fetch/init stage — not
  further chased; no read-only receipt separates it.)
- Same metric over 03:45–04:03Z (swift window): 31.2 → **82.4 GB at
  03:47–03:50Z** → 30.7 GB by 03:51Z — the ~50 GB release is the old
  swift-tp2 pod (`6bc6d75cfb-*`, ~47 GiB RSS) terminating and the new pod's
  tiers re-landing within its 8.6 s load.
- `rate(node_disk_read_bytes_total{device="sda"}[1m])`: flash window shows a
  sustained 0.2–0.5 GB/s band 02:35–02:48Z (load burst plus boot-wave IO);
  swift's load is a single 0.5–0.6 GB/s minute-blip at 03:50–03:51Z — an 8.6 s
  burst cannot show more at 1-min rate granularity. Node io PSI avg60 ≈ 1.06
  (`nodes_stats_summary`), steady, not load-window-specific.

KV-limit observations in Grafana history: none isolable — the saturation
events are inside the engine (no `radiance:*` KV-exhaustion series was found
distinct from the pool-back boot lines; the D34 record remains the in-repo
saturation precedent). The boot prints quoted in §4 are the receipts.

## 6. PENDING-BUMP provenance — radiance 2.10.1 digest pair (C02, freshly derived)

Prepared so the pin-time D2 ledger update at `charts/radiance/values.yaml:503-538`
is a transcription, not a re-derivation. The ledger comment is NOT edited by this
run — a 2.10.1 pair beside the live 2.9.0 tag is exactly the ambiguity the ledger
law kills; the pair rides here until the Renovate-owned byte moves.

- API read: **2026-12-19T04:14:18–31Z**, unauthenticated REST (Docker Hub tags API
  for `stilldeadcode/radiance` + registry-1.docker.io manifest HEAD).
- **amd64 image manifest:** `sha256:50b818f14d8e54b01948386863575f2a17ca12cd9d0cc19d6ed13c1cdc3f5a85`
  (460,016,955 B, `application/vnd.docker.distribution.manifest.v2+json`).
  Verified live — matches EXPLORE §1's recorded value, not copied from it.
- **Tag digest:** the SAME value. 2.10.1 is single-platform: the tag resolves
  straight to the amd64 image manifest with no manifest-list wrapper, so the
  ledger's pair collapses to one digest and the pin form is
  `radiance:2.10.1@sha256:50b818f1…`. Contrast re-verified in the same read:
  2.9.0 is NOT that shape — OCI index `sha256:cd312e7a…` wrapping the amd64
  manifest (the live ledger pair, still resolving).
- Index-equals-`latest` verified: `latest` resolves to the same
  `sha256:50b818f1…` manifest.
- Fleet-is-ahead fact (C01 anchor, unchanged): the live fleet runs flash-tp1 on
  **2.10.1** and swift-tp2 on **2.10.0** while this worktree's pin byte reads
  2.9.0 — Renovate PR #371 merged fleet-wide 2.10.1 onto origin/main
  2026-12-19 01:56Z, after this branch was cut (DECISIONS 2026-12-18 coord
  re-status; FRICTION item 3). The byte move is Renovate-owned and already
  landed fleet-side; this run moves no byte.

## 7. swift-tp2 on 2.10.0 — SATISFIED at read time (C03)

Owner directive (card comment MX8BDhZk9XECTqLXt; ledger Q5 / plan OQ5): "make the
swift tp2 pod run radiance 2.10.0 actually." This section is the verdict record
against fresh live evidence — the pod was re-resolved this chunk, never cited from
the planner's or C01's names (pod names churn within hours; this read found a
THIRD name in the s7nsw → kk6pk lineage, confirming the churn law).

### Receipts (fresh reads, `readonly-gpu-kubernetes`, 2026-12-18 ≈21:44–21:47 -07:00; recorded in `tests/ad-350/c03-live-read.receipt`)

- `pods_list` (label `app.kubernetes.io/name=radiance`): two pods —
  `gpu-radiance-swift-tp2-755846c8-lc8wh` (Running 1/1, age 7m43s at read, node
  `gpu`) and `gpu-radiance-flash-tp1-7c8f58d76-v5qs7` (Running 1/1, age 125m).
- `pods_get gpu-radiance-swift-tp2-755846c8-lc8wh`: container `radiance` image
  **`docker.io/stilldeadcode/radiance:2.10.0`**.
- `resources_get apps/v1 Deployment gpu-radiance-swift-tp2` (spec cross-read, the
  authority `spec.template.spec.containers[].image`): **2.10.0**, generation 19
  (the planner's 2026-12-19 grounding read saw generation 17 — the deployment has
  moved on twice since; spec still reads 2.10.0). The object's
  `kubectl.kubernetes.io/last-applied-configuration` carries **2.10.1** — that
  string is the ArgoCD/git-applied history, NOT the spec; its presence is the
  drift evidence: git's last applied state is 2.10.1, the live spec is 2.10.0.
- Contrast: `pods_get gpu-radiance-flash-tp1-7c8f58d76-v5qs7` —
  `docker.io/stilldeadcode/radiance:2.10.1` (the fleet's flash lane stays on the
  Renovate #371 pin).

### Verdict: SATISFIED at read time

The directive's literal ask — the swift-tp2 pod runs radiance 2.10.0 — is
**true of the live cluster at this read**: both the running pod and the
Deployment spec carry 2.10.0. No repo byte was moved to produce or preserve this
state (C03 AC4; suite t3).

### Revert caveat (the record is dated, not durable)

The 2.10.0 state is **not git-backed**: main's pin is fleet-wide 2.10.1
(Renovate PR #371, merged 2026-12-19T01:56Z — see §6 / §anchor), and the
Deployment's own last-applied-configuration reads 2.10.1. The **next ArgoCD gpu
sync reverts swift-tp2 to 2.10.1**. SATISFIED therefore means "satisfied at read
time," with the revert path named above — the record is a dated snapshot of a
live act performed owner-side, outside git.

### Durable-shape residue (NEEDS_INFO for the owner ruling; no shape fabricated)

The only two expressible repo-side shapes for making 2.10.0 durable are both
blocked on an owner decision — no agent shape exists:

- **(a) Revive the per-lane override** — pin swift-tp2 at 2.10.0 while flash
  rides 2.10.1. This is the D39-A rejected shape (no precedent in 9 releases);
  reviving it needs an explicit owner ruling.
- **(b) Fleet-wide downgrade to 2.10.0** — contradicts the card's own
  2.10.1+MTP ask for flash-tp1 (and would walk Renovate #371 backwards).

Until one of those rulings lands, the live 2.10.0 state stands only until the
next gpu sync, and this section stands as the dated evidence of what was true
when it was read.

## 8. C04 — per-lane override landed (owner-ruled)

Authority: owner ruled Q5 option (a) in-session (QUESTIONS.md Q5 Taken line —
"implement the per-lane override pinning swift-tp2 at 2.10.0", explicit ruling
against D39-A; card-comment lineage MX8BDhZk9XECTqLXt → ruling). This section
is the execution record: §7's revert caveat is closed by git-backed state.

### The hunk (diff relative to this worktree's tree, merge-base 582cd5377)

ONE hunk in `services/gpu/prod/values.yaml` — an `image:` block with
`tag: "2.10.0"` ONLY under the `radiance-swift-tp2` lane's container entry
(Helm values deep-merge is the whole mechanism: the chart's `repository` and
`pullPolicy` survive the merge; no copied repository, no `pullPolicy` byte, no
digest field). Above it, the dated comment block: ruling citation, held-pin
semantics (future Renovate bumps move the chart base and every sibling, never
this lane; no renovate annotation on the lane tag by design), the 2.10.0 digest
provenance (comment-only per the D2 ledger law), and the rebase-consequence
line. `charts/` stays byte-untouched (chart base tag reads 2.9.0 at this
worktree; suite t4).

Digest provenance for the comment (freshly derived at dev time, NOT copied from
EXPLORE's truncation): Docker Hub tags API + registry manifest read
2026-12-19T05:20Z — 2.10.0 is single-platform, the tag resolves straight to the
amd64 image manifest
`sha256:b2faff5c248335e575bbbec60327ccfa6848bce42ab2f016a3abe58795acfa44`
(459,643,532 B); the full value matches EXPLORE §1's truncated `b2faff5c…`
prefix, so no rebuild-in-place between the two reads. Same shape as 2.10.1 (§6).

### Render receipts (suite t9, both directions)

- swift-tp2: lane subtree extracted by top-level key boundary → `helm template
  gpu-radiance-swift-tp2 charts/radiance -f <temp>` → rendered Deployment image
  `docker.io/stilldeadcode/radiance:2.10.0` (AC1).
- flash-tp1: same extraction → renders the CHART BASE tag `2.9.0` (this
  worktree's merge-base byte), never 2.10.0 (AC2; post-rebase it reads 2.10.1).

Full suite `bash tests/ad-350/surface.sh`: 10/10 green (t3 scoped-diff guard
green — services/ diff is exactly the one additive hunk; t9 green both legs).

### Rebase consequence

The override block is position-independent inside the lane subtree and Renovate
#371 touched only the chart's tag line — after rebasing onto main no conflict
is expected, and post-rebase swift-tp2 resolves 2.10.0 against a 2.10.1 base.
The owner's rebase/force-push leg stays owner-owned.

### Q5 closure pointer

QUESTIONS.md Q5 "Taken (owner, in-session)" — option (a) ruled, Q5 closed; this
section is its repo-side execution.
