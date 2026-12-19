# RESEARCH.md — AD-350 chore: radiance tp2 containers

Research summaries for board card AD-350 (MmrkZrwqduYCb7raa), one named section per ask.
Method: tarball-diff of the upstream tags (authoritative — upstream publishes no release
notes; see §1) plus docs read at both tags. All code citations are `path@vX.Y.Z` from the
upstream repo `https://codeberg.org/StillDeadcode/radiance` (the repo the Docker Hub image
description names — Docker Hub repo API, fetched 2026-12-18).

## Section: "Upstream radiance 2.9.0 → 2.10.x — release notes, load path, MTP, ngram, KV, memory, W7900" (research round 1)

### TL;DR

Upstream publishes NO release notes anywhere (no Codeberg releases, squashed "Radiance
2.10.x" commits only); every finding below is derived from the v2.9.0 ↔ v2.10.1 source diff
(554 changed files). The container LOAD PATH is byte-identical between the versions — the
slow-W7900-load symptom cannot be a 2.10.x regression or fix. MTP works unchanged (no new
flags); ngram disk placement is semantically unchanged; KV gains a `--kv-streaming` alias
with a bigger auto-sized ring floor (VRAM, not host RAM); nothing in the diff relieves
system-RAM pressure on a single-model fleet.

### 1. Upstream publishes no release notes — documented absence

- Codeberg has no releases for the repo: `GET /api/v1/repos/StillDeadcode/radiance/releases`
  and the `/releases` page both 404; the tag list (50 tags, v1.0.1…v2.10.1) is the only
  published version surface. (codeberg API, fetched 2026-12-18.)
- The compare endpoint `v2.9.0...v2.10.1` returns exactly TWO commits, each a squash with an
  empty message beyond the title: `666dc202 "Radiance 2.10.0"` and `fb0b4a3c "Radiance
  2.10.1"`, both 2026-12-16. There is no per-change history to cite.
- Docker Hub (`hub.docker.com/v2/repositories/stilldeadcode/radiance`) carries no release
  info either; its description points at the Codeberg repo.
- Consequence: the v2.9.0/v2.10.0/v2.10.1 tag tarballs are the evidence base; all claims
  below cite file paths at those tags. 2.10.1-on-2.10.0 is a kernel-fix-only delta (libr4d
  RDNA4, QSA, dflash2, moe_q rows + one new `r4d_attn_qsa_pair_bf16.hip`; zero config.cpp
  changes), so everything below is 2.9.0 → 2.10.0 content.

### 2. Q1a — Load path: zero changes to the container read path

- `core/engine_load.cpp` — the file that emits `radiance I load: X of Y read, Z GB/s, at
  container offset N` (line 1485@both), the sweep windows, the relayout pool, `kSweepRingBytes`
  — is **byte-identical** between v2.9.0 and v2.10.1 (diff = 0 lines).
- `core/device/directio.{h,cpp}` — the O_DIRECT `DirectFile` reader under the sweep — is also
  absent from the changed-file set (identical).
- **Implication (inference, flagged):** the 0.4–0.5 GB/s-vs-6-GB/s load-rate gap between the
  W7900 and peer pods cannot be explained by any upstream change in this version range —
  neither caused nor fixed by 2.10.1. The EXPLORE §3 candidates (page-cache warm/cold, IO
  contention, local-path layout) stand as the only in-scope explanations.
- Peripheral load-time changes that DO exist (none alter the read rate):
  - `pair_ranks_with_links(&devs)` added at bringup (engine_bringup.cpp@2.10.1) — ranks are
    paired with physical links at declare; TP-relevant.
  - `expert-split` help: "the ranks with the most take the cards with the widest links"
    (config.cpp@2.10.1) — link-aware expert placement.
  - Transient `RAD_E_NOMEM` during kernel init now surfaces as NOMEM instead of being
    converted to a permanent `RAD_E_UNSUPPORTED` (engine_bringup.cpp@2.10.1 comment) —
    matters for co-load OOM races on one card, not throughput.
  - Control-vector discovery now fetches `StillDeadcode/radiance-vectors` from HF on cache
    miss (`hf_fetch_vectors`, hf_model.cpp@2.10.1; `data/vectors` removed from the repo) —
    a new network fetch at first bringup of a vector-using model. The fleet's lanes author no
    control vectors (EXPLORE §2 inventories), so this is inert for AD-350 (inference).
  - Single-pass models auto-size `--max-num-batched-tokens` to one step (engine_bringup).
  - kv flex: the VA reservation is now capped at the largest card's total VRAM, preventing
    "hundreds-of-GiB VA reservations and bloated host block tables when max-num-seqs *
    max-model-len exceeds the card" (engine_bringup.cpp@2.10.1) — directly relevant to
    swift-tp2's 1048576-token window × 16 seqs (inference: this is a *reservation* cap; the
    KV pool itself is unchanged).

### 3. Q1b — MTP: supported, unchanged flags, sampling-correctness + perf internals

- No flag/API change: `num-speculative-tokens` (`RADIANCE_NUM_SPECULATIVE_TOKENS`) semantics
  identical; `draft-coupling`, `draft-window`, `checkpoint-draft-window` all pre-existing.
  "2.10.1 with MTP" needs no new knob (inference from the unchanged option surface).
- What changed inside the MTP path:
  - Coupled-draw mode word now carries a per-request temperature (bits 8..31, milli-units;
    bit 0 = sampled-vs-greedy) — `abi/rad_spechub.h@2.10.1`, `plugin/spechub/spechub.h`,
    `core/engine_draft.cpp`: fixes spechub maximal-coupling verification honoring the
    request's temperature instead of the op's `q_temp` only.
  - Greedy/uncoupled batches skip the device confidence readback (host GPU sync) in adaptive
    draft depth, so `issue_ahead` overlaps trunk verify dispatch (engine_draft.cpp@2.10.1) —
    a decode-latency win, not a load win.
  - qwen4exp MTP head: TP6 ragged vocabulary-shard fix (`arch/qwen4exp_fp8/rad_block_mtp_hc.h`)
    — TP6-only; the fleet runs TP1/TP2 (inference: no effect on these lanes).
  - `draft-window: adaptive` is now documented nondeterministic even at temperature 0
    (docs/GUIDE.md@2.10.1) — worth knowing if any lane ever sets it (the fleet's lanes don't).

### 4. Q1c — ngram cache placement: mechanism unchanged, disk internals reworked

- `--ngram-placement` parse function and accepted values (`auto|vram|ram=DIR|disk|disk=DIR`)
  are byte-identical (config.cpp at both tags); disk still requires a direct-I/O filesystem.
- The disk row-cache path (`libavx/avx_ngram.cpp`, 752-line diff) was reworked: per-file
  `OpenFile` keyed by (dev, ino) now shares ONE O_DIRECT fd and the `RowCache`s across
  remaps — fixing an fd/row-cache leak when a table reloads at a new mmap address — plus a
  lock-free fast-path cache lookup (`row_cache_fast`). Cache dimensions unchanged:
  `kRows = 1<<19`, `kWays = 8` at both tags; RowCache buffers are anon-mmap'd and bounded.
- No placement default change, no SSD-usage change: the disk-placed tables remain files on
  the PVC read through the bounded row cache; "high SSD usage" stays a packs-on-PVC fact
  (EXPLORE §2), not a 2.10.x behavior.

### 5. Q1d — KV-cache sizing knobs: renamed + auto-sized ring, floor raised

- `--kv-resident` becomes an ALIAS of the new `--kv-streaming off|on|N` (config.cpp@2.10.1;
  the alias registers in the fleet flag table, fleet/config.cpp@2.10.1), so the fleet's
  `RADIANCE_KV_RESIDENT 32768` (flash-tp1) still parses and still means N.
- `kStreamFloorTokens` 32768 → **49152** (kvstream/plan.h@2.10.1). When streaming, the VRAM
  ring is now sized to the LARGEST of: the 48K floor, the decode-step union bound, the free
  one-layer prefill-stage ceiling (`ctx_blocks / n_layers`), and any explicit N. Consequence
  (inference): flash-tp1's explicit 32768 gets raised to ≥48K on 2.10.1 — a small **VRAM**
  increase on the W7900 card, not host RAM. Boot-print adjudicates the actual ring.
- kvstream staging reworked for correctness: covered-gate / stream-identity tracking,
  in-ring covered-prefill reset that wipes dirty maps and restores prefix blocks at
  block-id identity (kvstream/stage.cpp, mem/kv.h@2.10.1); write-back failure counter caps
  spin-storms (mem/kvtier.h).
- Checkpoint disk mode REMOVED: `--checkpoint-dir`, `--checkpoint-io`,
  `--checkpoint-staging-slots` are gone; checkpoint slots are pinned-host-RAM only again
  (config.cpp, mem/ckpt_store.h@2.10.1 — the header now says "Backs fixed-size checkpoint
  slots in pinned host RAM via HostArena"). **Fleet impact: none** — no lane in
  `services/gpu/prod/values.yaml` sets checkpoint-dir (grep 2026-12-18: only
  `RADIANCE_CHECKPOINT_INTERVAL` appears), and the 2.9.0 default was already pinned RAM.

### 6. Q2 — Memory-footprint changes: nothing that explains ~93% system RAM

- New fleet keys, both inert for this fleet's shape (one model per engine):
  - `memory.host-floor-mib` (default 8192, min 2048) — "a fleet's, **with more than one
    model**: host RAM its loads and parks leave free beside what it pins"
    (spec.md, fleet/config.h@2.10.1). Single-model engines keep the old host margin.
  - `memory.keep-sweep-buffers` — retains the ~1.5 GiB pinned weight-loader sweep staging
    pool between loads; default = enabled only for multi-model fleets, i.e. OFF for these
    single-model pods — the same behavior 2.9.0 had (`sweep_buffers_keep(fc_.models.size()
    > 1)` at fleet.cpp@2.9.0:4241 vs `keep_sweep_buffers_enabled()` @2.10.1).
- The one accounting change: the step batch's pinned host staging
  (`late_step_host_bytes_`, `BatchBuilder::host_bytes` — one ring for every rank, the
  largest not a sum) is now COUNTED in the host budget and the prefix-cache pinning
  decision (engine_bringup.cpp@2.10.1). The allocation itself existed before (the comment
  cites the pre-existing `BatchBuilder::init`); 2.10.1 merely charges it. On a tight host
  this can shift pinning decisions by however large that ring is (inference: bounded,
  one ring's worth, not a new multi-GiB consumer).
- ROCm base unchanged: `ROCM_VERSION=10.1.0-full`, Ubuntu 24.04 at both tags (Dockerfile).
- Image kernel targets gained `gfx1150` (Strix Point) in libhalo/libr3d (Dockerfile
  `GPU_TARGETS`); W7900 (gfx1100) target set unchanged.
- **Conclusion:** no upstream change between 2.9.0 and 2.10.1 adds — or removes — a
  meaningful system-RAM consumer for these single-model pods. The ~93% node usage is the
  pods' own authored tiers (EXPLORE §1: prefix caches, host pools, KV resident, checkpoint
  slots), and the version bump is not a remedy for it.

### 7. Q3 — W7900 / ROCm known issues: none documented

- Grep of README + all docs at both tags for `W7900|gfx1100`: only kernel-table rows
  (libr3d serves `gfx1100..1103`; "the only device library on gfx110x" —
  docs/KERNELS.md@2.10.1) and a plugin-authoring example. No known-issues, no load-
  throughput notes, no ROCm caveats for the W7900. A documented absence.
- libr3d kernels did change internally between the tags (attn decode/prefill,
  `r3d_kv_store_i4r`, r3dh_* ports — many files), with no performance claims documented;
  any decode-behavior change on the W7900 would be observed, not predicted, from this diff.
- One adjacent honesty note from docs/KERNELS.md@2.10.1: libgeneric's rows on gfx110x are
  "only been compiled" for the new d1set ops — irrelevant to the fleet's models (inference).

### 8. Contradictions / weighing

- None found between sources; the single tension is explicit-N vs the new floor (§5): the
  config help text says the ring is the LARGEST of floor and N, so flash-tp1's 32768 does
  NOT stay 32768 on 2.10.1 — the help text (config.cpp@2.10.1) is authoritative over the
  old "raised to 32768" phrasing that survives in spec.md's `kv-resident` row.
- All §2/§5/§6 statements marked "inference" are readings of the diff, not upstream claims;
  the boot print remains the fleet's adjudicator (roster law).

### 9. Implications for the plan

- The flash-tp1 → 2.10.1 bump is an MTP/kernel-refresh move, NOT a load-speed fix: the
  load path is byte-identical, so the plan should not promise (or wait for) faster loads
  from the bump; the load-rate investigation stays an analysis/ops leg (page cache, IO
  contention).
- "2.10.1 with MTP" needs no new env authoring — the MTP surface is unchanged; if the card
  means enabling something, the existing `RADIANCE_NUM_SPECULATIVE_TOKENS 3` already does it
  (coord may want owner disambiguation).
- Expect a small VRAM ring increase on flash-tp1's W7900 card (kv floor 48K ≥ explicit
  32768) and the VA-reservation cap on swift-tp2's 1M window — both boot-print-adjudicated,
  neither host RAM.
- The 28-GB/"93% memory" asks get NO relief from the version bump; they remain authored-knob
  decisions (prefix cache, host pool, KV resident) per EXPLORE §2/§4.
- The fleet never sets checkpoint-dir, so the 2.10.x removal of that mode is safe; if any
  future lane wanted disk-backed checkpoints, it is gone upstream.

### 10. Open questions

- (Carried from EXPLORE, still owner-side) Which pod "flash tp2" names, and what "28 GB
  system memory" means — this round adds no evidence for either.
- Whether the owner expects 2.10.1 to improve load speed: the evidence says it will not
  (§2); worth one line to the owner in the plan-question round if that expectation is on
  the card.

### Adjacent

- ABI bump 50 → 51 (docs/ARCHITECTURES.md@2.10.1) — plugin ABI; the image bundles its own
  kernels/plugins, the fleet mounts none (EXPLORE), so inert.
- 2.10.x adds many new model families (Laguna, Decider, d1set, SeedVR2, FlashVSR+, Z-Image,
  FLUX.2, forced-alignment endpoint) — none touches the text lanes in scope.
- `prefix.cpp` now WARNs (was DEBUG) when a prefix-cache restore is cut by ≥50%, and names
  `prefill-room-gate: on` as the lever — a new log line to expect in swift-tp2/flash-tp1
  logs post-bump, and a possible knob for the 4-5-session KV ceiling investigation.