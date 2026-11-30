# RESEARCH — cf-161 "Update Radiance" (AD-161)

## Round 1 — version conversion: 1.17.0 → 2.3.x/2.4.x, KV formats, W7900

Written by `agent-research` (round 1 of 2, serial), 2026-11-30. Method: STORM
(5 perspectives); citation keys `[S#]` key against the numbered register in
`storm-runs/radiance-engine-1170-to-241-version-conversion-flag/sources.md`
(the canonical URLs are re-listed at the bottom of this section). Repo-side
claims are file:line from this worktree; `EXPLORE.md` is read and not restated.

### TL;DR

1. Latest stable radiance is **2.4.1** (2026-11-29, a same-day hotfix over
   2.4.0); 2.3.x is exactly one release, **2.3.0** (2026-11-26) [1][4].
2. **2.0.0 deleted every CLI serve flag** ("the command line flags are gone") —
   the chart's `serve.sh` argv FORM fails at boot on any 2.x; the conversion is
   flag→YAML-key, names mostly identical [5][11][13].
3. **`fp8_v4` does not exist in any 2.x** (refused by name) and plain `fp8` is
   refused for our two model families; the 2.x KV pair is **`i8`** (compressed
   default) + **`i6r`/`i4r`** (rotated smaller, added 2.4.0) [8][9][14][11].
   The card's "current fp8 / new smaller fp8_v4" pair maps cleanly ONLY on the
   1.17.0 pin.
4. Both repo packs (`qwen3.8-next-flash-fp8-iq4r-moe.rad`,
   `qwen3.8-27b-mxfp4.rad`) are in the **startup-refused legacy formats**; 2.x
   ships replacement upstream containers [5][18].
5. W7900 = **gfx1100** (Navi 31/RDNA3), PCI **`1002:7448`, revision `00`**,
   officially ROCm-supported; radiance RDNA3 support is real and gained
   gfx1100-specific kernels in 2.3.0/2.4.0 — but **zero W7900 performance data
   exists upstream** [19][20][21][8][9][23].

### 0. Reliability notes (peer review)

| Finding | Confidence | Why / what would raise it |
|---|---|---|
| Version lineage & dates | 9/10 | Two registries agree tag-for-tag (Docker Hub API vs Codeberg tags API) [1][4]. |
| Flag survival table | 8/10 | Built from tag-pinned upstream docs (v1.17.0 vs v2.0.0/v2.3.0/main GUIDE.md) [12][13][14][11]; `radiance --config X --check` on target closes the rest. |
| fp8 refusal breadth | 7/10 | "refused by every model but the few whose plugin keeps an E4M3 cache" [14] — upstream gives no per-model matrix; for flash-next/27B treat as refused, prove with `--check`/boot. |
| W7900 ISA + PCI ids | 9/10 | ROCm matrix + libdrm amdgpu.ids + pciutils pci.ids, three independent DBs [19][20][21]. |
| W7900 perf on radiance | 2/10 | No measurement exists anywhere; owner-boot only. |
| Host driver readiness (ROCm-10.1-class amdgpu on the gpu node) | unverified | Not probeable from this session; EXPLORE's live probe saw no GPU driver facts — owner question. |

Weakest claim: any memory/throughput number for the 2.x KV pair on RDNA3 —
upstream publishes prose ("negligible quality loss") without tables, and every
measured figure in the docs is RDNA4/R9700. Nothing here is strong enough to
skip the repo's receipt-gate re-verification.

### 1. Version lineage (card item 1)

- The engine's home is **`codeberg.org/StillDeadcode/radiance`** (1,322
  commits, 44 tags, Apache-2.0); the Docker Hub repo overview names it as the
  source repo [2][3]. GitHub has no `StillDeadcode/radiance` (API 404) — the
  brief's "github: …" pointer resolves on Codeberg. **Correction to the card's
  framing:** radiance is not a llama.cpp fork and has no Vulkan backend — it is
  a standalone C++20/HIP (ROCm) engine that *speaks* llama-server/vLLM/OpenAI/
  Anthropic APIs and can *read* GGUF containers [3][2]. The llama.cpp-lineage
  fork is the *other* image, `stilldeadcode/vllm-radiance` (the repo's
  `charts/vllm`) [28][29].
- Lineage around the owner's "2.3" (Docker Hub tag dates = Codeberg tag dates;
  45 tags total): 1.17.0 → **2.0.0** (2026-11-14) → 2.1.0 (11-15) → 2.2.0
  (11-19) → **2.3.0** (11-26) → **2.4.0** (11-29 17:30Z) → **2.4.1** (11-29
  23:23Z, `latest` alias) [1][4]. **No 2.3.x exists beyond 2.3.0.**
  1.17.0's amd64 digest `sha256:6fb0e99b…` matches the repo digest ledger
  verbatim (re-verified) [1].
- There is **no releases page** (the project tags only; `/releases` 404s) — the
  release-commit messages are the changelog [3][4].
- 2.3.0 → 2.4.0 deltas (11-26 → 11-29): rotated KV caches `i4r`/`i6r` +
  `kv-host-tokens`; `libhalo` extended to the whole gfx11 family incl. gfx1100;
  libr3d `mla_attn_paged` prefill (+48% Ling prefill on gfx1100);
  `scheduler.max-in-flight` + `POST /admin/max-in-flight`; ERNIE-5.5 /
  MOSS-Image / EXL3-V3 MoE arms; ~84 audit fixes, ABI 46 [9].
- 2.4.0 → 2.4.1 (same day): a **hotfix** — "re-initialise kvstream residency
  maps and control counters on every rank after park→restore, and reset
  stream_prev_…" plus docs [10]. A correctness fix for exactly the multi-model
  park/restore path 2.0 introduced.
- Changelog deltas 1.17.0 → 2.3.x (the ones that bind this repo), condensed:
  - **2.0.0** — multi-model engine (one process/one port, park-in-host-RAM /
    restore, docs/MULTIMODEL.md); **one YAML config file replaces all CLI
    flags** (`radiance --config FILE`, SIGHUP reload); IQ8R + IQR-V4 replace
    FP8/MXFP4 as whole-model formats and **int8 KV replaces the fp8 KV**;
    legacy block-FP8/MXFP4/M2XFP4/NVFP4/ParoQuant containers **refused at
    startup**; new Flash-Next container (IQR-V4 experts, int8 trunk);
    **`host-pool-mib` becomes a model's pool in total, split among its
    ranks**; compose restructured to tp1/tp2 fleet files; ABI 39 [5].
  - **2.1.0** — diagnose mode, `scheduler.stuck-exit`, `mixed-step-target-ms`,
    int8-KV draft-tree fixes; ABI 40 [6].
  - **2.2.0** — Flash-Next IQR-V4 TP2-on-2×R9700 speed series (11.2 ms/step at
    1 stream), opt-in spec-decode keys (`draft-verify`, `draft-depth:
    adaptive`, `draft-suffix`), `models.NAME.cards`, `memory.card-headroom-mib`,
    and **the guide's "moving a 1.x deployment" section** (#463); ABI 43 [7].
  - **2.3.0** — Inkling 2 Mini etc.; **gfx1100 kernels: libr3d packed dense IQR
    GEMM + routed IQR expert rows on gfx1100, libhalo GEMV decode for
    Flash-Next's MoE**; 27B DFlash2 draft trees (+17%/+14%); fp8-named code
    retired; ABI 44 [8].

### 2. The 2.0 conversion contract (load-bearing)

GUIDE.md @ main §2: "Radiance takes a single YAML file… **Pre-2.0 CLI flags
are rejected with their YAML equivalent; use `rad-yaml <flags> >
radiance.yaml` to convert them**" [11]. GUIDE.md @ v2.0.0 §4: "Before 2.0 the
server took these settings as command-line flags **of the same names**
(`--max-num-seqs 8` is `max-num-seqs: 8`… `--served-model-name` **is the
entry's name**). Started with such a command line, **it refuses** and prints
the equivalent file" [13]. The image entrypoint is `radiance`, reading
`--config` [15]; `rad-yaml` ships on PATH in the image [15].

Consequence for the chart FORM (`charts/radiance/values.yaml:235-251` —
`set -- --model … --served-model-name … --port 8000 --host :: … && exec
radiance "$@"`): **every current lane boot-refuses on 2.x.** The serve
"compose"/profile structure as argv **does not parse** in 2.x — there is no
CLI surface to parse it into. The conversion target is a rendered
`radiance.yaml` (ConfigMap → `radiance --config`), whose canonical shape
upstream demonstrates: the 2.4.x reference TP2 fleet profile carries
`tp: 2, tp-wire: wht6, max-num-seqs: 8, max-model-len: 200000, placement:
expert_tiered, host-pool-mib: 16384 ("16 GiB in all, 8 GiB a rank"),
kv-cache-dtype: i8, prefix-cache-mib: 4096, num-speculative-tokens: 3,
max-num-batched-tokens: 2048` [16] — the same knob family the `radiance`
(fn) lane's env already carries.

### 3. Flag-vocabulary survival table (card item 1's load-bearing question)

Status = the KEY in 2.4.1 YAML, with transport changed for ALL rows
(flag→YAML key is itself the rename; per-flag status below is about NAME +
SEMANTICS + VALUE). Evidence = tag-pinned 1.17.0 guide vs main guide [12][11],
2.x key tables [11][13][14].

| Chart FORM (env → 1.17.0 flag) | 2.4.1 status | Detail |
|---|---|---|
| `RADIANCE_MODEL_PATH` → `--model` | **unchanged** → `model:` | required [11] |
| `RADIANCE_SERVED_ID` → `--served-model-name` | **renamed (structural)** → the `models.<id>:` entry key; `aliases:` adds ids | [13][14] |
| FORM-fixed `--port 8000` / `--host ::` | unchanged → `server.port` / `server.host` (upstream ships `"::"`) | [11][16] |
| `RADIANCE_MAX_NUM_SEQS` → `--max-num-seqs` | key **unchanged**; engine default changed 256→**32** (chart fallback comment cites 256) | [11][12] |
| `RADIANCE_KV_CACHE_DTYPE` → `--kv-cache-dtype fp8` (fallback) | key unchanged; **value refused for our models** (§4) | [14] |
| (fp8v4 lane) `--kv-cache-dtype fp8_v4` | **removed** — refused by name, every 2.x | [14] |
| `RADIANCE_TP` → `--tp` | **unchanged** → `tp:` (1/2/3/4/8) | [11][12] |
| FORM-fixed `--max-model-len` | unchanged | [11] |
| `RADIANCE_TP_WIRE` → `--tp-wire` + value `wht6` | **unchanged, value survives**: `tp-wire: exact\|wht6`, gated by `tp-wire-min-kb` | [11][16][25] |
| `RADIANCE_HOST_POOL_MIB` → `--host-pool-mib` | key unchanged; **semantics changed at 2.0: model TOTAL, split evenly across ranks** — chart ships 12288 *per rank*, so 24576 is the total-preserving number | [5][11][16] |
| `RADIANCE_GPU_HEADROOM_MIB` → `--gpu-headroom-mib` | unchanged, scope moved → `memory.gpu-headroom-mib` (default 96; upstream compose example ships 160); new sibling `memory.card-headroom-mib` (2.2+) gives one card its own reserve | [11][7][16] |
| `RADIANCE_KV_RESIDENT` → `--kv-resident` | unchanged → `kv-resident` (paired new key `kv-host-tokens`, 2.4) | [9][11] |
| `RADIANCE_PREFIX_CACHE_MIB` → `--prefix-cache-mib` | unchanged | [11] |
| `RADIANCE_PLACEMENT` → `--placement expert_tiered` | **unchanged, value survives**: `placement: auto\|vram\|expert_tiered` | [11][16] |
| `RADIANCE_NGRAM_PLACEMENT` → `--ngram-placement disk` | unchanged → `ngram-placement` (vram/ram/disk; DOCKER.md: disk reads ride io_uring, hence the seccomp note — chart already runs seccomp Unconfined) | [12][13][15] |
| `RADIANCE_NUM_SPECULATIVE_TOKENS` → `--num-speculative-tokens` | unchanged (2.x default `auto` = container's drafter) | [11] |
| `RADIANCE_MAX_NUM_BATCHED_TOKENS` → `--max-num-batched-tokens` | unchanged (default 8192) | [11] |
| `RADIANCE_CHECKPOINT_INTERVAL` → `--checkpoint-interval` | unchanged (default 2048) | [11] |

No 1.x long-form `--tensor-parallel` exists (1.17 guide has only `--tp`)
[12]. No 2.x renames of any surviving key name were found — the breakage is
transport + values + one scope (`memory:`) + the `served-model-name` structural
move, not vocabulary drift. The chart's profile law ("each flag exactly once,
extra as fatal as missing", `values.yaml:98-103`) and the suite that replays
the FORM against each block's env have no 2.x engine analogue to lean on —
they must be re-authored as assertions over the rendered YAML.
Unchanged seams the plan can keep: `GET /health` and `GET /metrics`
(Prometheus) both still served [11]; API keys optional (`api-key-env`) so the
keyless peers contract stands [11]; `/dev/kfd`+`/dev/dri`, memlock, unconfined
seccomp all match the upstream compose device/ulimit set [15][17].

### 4. KV-cache dtype vocabulary (card item 3)

- **2.4.1 accepts**: `kv-cache-dtype: bf16 | i8 | i6r | i4r | fp8` (default
  `bf16`) [11]. Tuning law: "`i8` halves KV VRAM with negligible quality loss;
  `i6r` and `i4r` (rotated 6-bit/4-bit) compress further for very long
  contexts" [11]. `i6r`/`i4r` were **added in 2.4.0** (#630, closing #393/#629)
  [9].
- **`fp8_v4` is present in NO 2.x.** 2.3.0's migration section: "**`fp8_v4`
  and `k6_v4` are refused**, and `fp8` is refused by every model but the few
  whose plugin keeps an E4M3 cache. `i8` is the 8-bit cache (int8 keys and
  values with a scale per token and head)… An `i8` token costs more memory
  than a `k6_v4` token did, so the pool holds fewer of them" [14]. 2.0.0
  shipped that law as "int8 KV (`kv-cache-dtype: i8`) in place of the fp8
  one" [5]. The 2.4.1 key table keeps the string `fp8` for the few
  E4M3-cache plugins [11]; **no per-model matrix is published** — treat
  `fp8` as unavailable for flash-next/27B and prove it with
  `radiance --config … --check` on target (boot-level refusal, not silent
  fallback).
- **What fp8_v4 was (1.17.0, for the D-15/U-6 record)**: K kept E4M3, **V
  stored int4**, 32-dim groups with f16 scales; token cost 25/32 of fp8
  (`k6_v4`: K also int6, 22/32); drafter cache stayed fp8; **kernels only in
  libr4d (RDNA4)** and only offered by the `qwen35_fp8`/`qwen4exp_fp8`
  attention plugins — refused elsewhere by plugin name, i.e. **fp8_v4 was
  never available on RDNA3 cards** [12]. Measured 1.17.0 pair (27B profile,
  2×R9700, 60,368 scored positions): fp8 = 518,800-token KV pool, mean KL
  0.039963, top-1 94.03%, 41k prefill 9.76 s; fp8_v4 = 664,400 tokens
  (**+28 %**), KL 0.040076 (Δ ≈ +0.0001), top-1 94.03 %, prefill 9.76 s —
  accuracy-neutral capacity gain on 1.x [12].
- **Does the card's mapping survive?** "Current KV format = fp8" + "new
  smaller KV = fp8_v4" maps cleanly onto the two requested TP2 variants
  **only while pinned to 1.17.0** (where both values are accepted for these
  models and fp8_v4's kernels exist on RDNA4). On 2.x it maps to
  **current ≈ `i8`** (the 2.x compressed default — what upstream's own TP2
  reference profile ships [16]) and **smaller ≈ `i4r` (or `i6r`)**, a pair
  that **only exists from 2.4.0** — 2.3.0 offers NO smaller-than-i8 cache at
  all [14][9][11]. Published accuracy for i6r/i4r: none (prose only) — the
  repo's own acceptance test would own that number [11].

### 5. Pack refusals and replacements (silent boot-killers)

2.x refuses "containers whose weights are block FP8, MXFP4, M2XFP4, NVFP4 or
ParoQuant… at startup by the name of the first such weight"; the README keeps
the same law: "Legacy block-FP8, MXFP4 trunk, M2XFP4 and ParoQuant containers
from 1.x are refused at startup; use BF16, IQ8R, IQR-V4, EXL3-V3 or GGUF
containers instead" [5][18] (3 is the same law in main). Both shipped packs
are exactly that shape:

| Repo pack (services/gpu/prod/values.yaml) | Format | 2.x verdict | Upstream replacement (README table) |
|---|---|---|---|
| `qwen3.8-next-flash-fp8-iq4r-moe.rad` (:1351/:1949; HF `StillDeadcode/qwen3.8-next-flash-fp8-iq4r-moe` :1367/:1954) | fp8 trunk + iq4r experts | **refused** | `StillDeadcode/qwen3.8-next-flash-iqr-v4` (IQR-V4 experts, int8 trunk — "a new Qwen3.8-Flash-Next container" is 2.0.0's own line) [5][18] |
| `qwen3.8-27b-mxfp4.rad` (:1730/:2078; HF `StillDeadcode/qwen3.8-27b-mxfp4` :1763/:2082) | MXFP4 trunk | **refused** | `StillDeadcode/qwen3.8-27b-iq8r-dflash` (IQ8R + bundled DFlash2) or `StillDeadcode/qwen3.8-27b-iqr-v4` [18][16] |

New packs ⇒ new byte sizes + LFS sha pins + receipt-gate M-bar/memory-pair
re-verification (the `:1339` byte-count comment, `:1933` twin, and the cf-160
Q9 150 GB host premise are all pack-coupled facts). Note the q27 comment at
`services/gpu/prod/values.yaml:1749` ("DFlash2 head ships inside the .rad") —
the IQ8R-DFlash replacement keeps that property [16][18].

### 6. W7900 hardware facts (card item 2's research half)

- **ISA: gfx1100 (Navi 31, RDNA3).** The ROCm 10.2 compatibility matrix
  (docs.amd.com, latest) lists "AMD Radeon PRO W7900 (gfx1100)" among
  supported products — also W7900D, W7900 Dual Slot, W7800 (48 GB) on gfx1100
  and W7700 on gfx1101 [19]. Secondary tables agree [27].
- **PCI ids: vendor `0x1002`, device `0x7448`.** `pciutils/pci.ids`: `7448
  Navi 31 [Radeon Pro W7900]` (7449 = W7800 48GB, 744a/744b = W7900 family D
  variants, consumer 7900s live at `744c` "Navi 31 [Radeon RX
  7900 XT/7900 XTX/7900 GRE/7900M]") [21][22]. **The amdgpu.ids (device,
  revision) pair** for the repo's patched ConfigMap: libdrm
  `data/amdgpu.ids` (exact file format the chart sanitises —
  `device_id,\trevision_id,\tproduct_name`) ships **`7448,\t00,\tAMD Radeon
  Pro W7900`**; Dual-Slot is `744A,\t00`; consumer XTX is `744C,\tC8` [20].
  The repo's existing `7551,\tC0,\tr9700` row mirrors upstream
  `7551,\tC0,\tAMD Radeon AI Pro R9700`, confirming the mechanism — product
  token becomes the pool name (`7448,\t00,\t<token>` → `amd.com/gpu-<token>`)
  [20; EXPLORE §6]. **The card must be physically verified (`lspci -d 1002:`)
  — a W7900D or Dual-Slot variant is 744A/744B, and the repo's minimality law
  Pending-forevers any unlisted pair** [charts/amd-gpu/values.yaml:211-216].
- **radiance support for the card**: README hardware matrix — RDNA3/3.5
  (`gfx11xx`, `gfx11-generic`, Strix Halo `gfx1151`) is a first-class target
  served by **`libhalo` (WMMA) + `libr3d`** [3]. The published image bundles
  kernels for `gfx1201`, `gfx12-generic`, `gfx11-generic`, `gfx1151`; DOCKER.md
  states the target list is what the bundled libraries are "compiled for,
  **not a limit on the cards the engine runs on**" — gfx1100 executes the
  `gfx11-generic` libr3d build (image libhalo is still gfx1151-only) [15][3].
  gfx1100-specific work landed **after** 2.2: 2.3.0 added libr3d packed dense
  IQR GEMM + routed IQR expert rows **on gfx1100** and libhalo GEMV decode for
  Flash-Next's MoE down; 2.4.0 extended **libhalo to the whole gfx11 family
  (RDNA 3/3.5 including gfx1100)** and added libr3d `mla_attn_paged` prefill
  (+48 % Ling prefill on gfx1100) [8][9]. So "2.3 supports the W7900" is
  directionally right and strictly better at 2.4.1.
- **Caveats**: (a) every upstream benchmark is 2×R9700 (RDNA4/libr4d) — no
  W7900 figure exists anywhere [16][23]; (b) the 1.x "smaller KV" (fp8_v4)
  was libr4d-only, so RDNA3 lanes could never run it even on 1.17.0 [12];
  (c) host-side law from the project's rig guide + README: amdgpu driver
  supporting ROCm 10.1, Above-4G Decoding + ReBAR, `iommu=pt`; **TP>1
  peer access needs the large BAR**, else collectives route through host
  memory (2.3 GUIDE §4.7); P2P needs `CONFIG_HSA_AMD_P2P` [23][3][14]. A
  practitioner TP4 P2P-on/off measurement with this flag family (radiance
  1.4.0, `--tp-wire wht6 --tp-wire-min-kb 128`) is doug.sh [25]. (d) W7900 is
  a 48 GB GDDR6 card [26] — every repo memory pair / host-pool / receipt
  premise is priced for 2×32 GB R9700 and re-prices on a W7900 TP2.
- Adjacent (not core): the lab's sibling engine Strata lists RX 7900 XT/XTX
  (gfx1100) as "Maintainer-tested", i.e. gfx1100 ROCm serving is proven for
  the stack family [24].

### 7. What breaks on the bump — conversion risk table (card item 5 half)

| # | Surface | Breaks how | Severity | Fix |
|---|---|---|---|---|
| R1 | `charts/radiance/values.yaml:235-251` serve.sh FORM (argv compose + `exec radiance "$@"`) | 2.x **refuses every pre-2.0 CLI start** [11][13] | fatal, boot | Re-issue the FORM as a `radiance.yaml` ConfigMap + `exec radiance --config`; keep env channels as YAML renderers; `--check`-validate pattern available [16] |
| R2 | Profile law + suite (`values.yaml:98-103`; `test_serve_args.py`, `test_resting_lanes.py`, `test_receipt_gate.py`) | assert an argv shape that no longer exists | fatal, CI | Re-author as YAML-content assertions; re-stamp every lane profile |
| R3 | Both `.rad` packs (§5) | startup refusal by weight name [5][18] | fatal, boot | Swap to IQR-V4/IQ8R containers (or re-pack via in-image `rad-convert` [15]); re-pin sizes/sha + receipt gates |
| R4 | `RADIANCE_KV_CACHE_DTYPE:-fp8` fallback law (`:224-237`) | fp8 refused for these models on 2.x [14] | fatal, boot | Re-rule fallback to `i8`; D-3/D-16 fallback law re-stamped |
| R5 | `host-pool-mib: 12288/rank` (fn env `:1528-1577`) | 2.x reads it as model **total** [5] | memory story halves silently | Ship 24576 total (preserves 12288/rank); re-verify via startup receipt |
| R6 | `RADIANCE_SERVED_ID` → flag | becomes the `models:` entry key [13] | wrong served id = peers 404 | Form renders the entry key from `RADIANCE_SERVED_ID` |
| R7 | Image pin trio: tag `1.17.0` (`values.yaml:342-346`), digest-ledger comment (`:347-360`), `Chart.yaml:8 appVersion` | D2 ledger law: digests are a DECISIONS line | process | Move all three + DECISIONS line in one commit; the stale Renovate branch `renovate/docker.io-stilldeadcode-radiance-2.x` (`f6390b599`, tag 2.3.0 only, pre-cf-160 merge-base) **must not be merged as the conversion** — its one-line diff ships a boot-refusing pair |
| R8 | fp8v4 lane (U-6 branch design) | dtype `fp8_v4` doesn't exist in 2.x | design | Re-rule the fifth lane as `i4r`/`i6r` (2.4.1) — or land it on 1.17.0 first (§8) |
| R9 | max-num-seqs fallback rationale | engine default 256→32 [11][12]; seqs bar stays env-fed | comment law | Re-stamp the fallback-law comment's rationale (fallback digit stays 8 either way) |
| R10 | `/health` probes, `/metrics` + D-8 scrape pair, keyless peers, seccomp Unconfined (io_uring n-gram disk), device injection | — | **safe** | No change [11][15] |
| R11 | W7900 pool (item 2) | no `7448/00` row in `charts/amd-gpu` amdgpu.ids → Pending-forever (minimality law) | fatal, scheduling | Add `7448,\t00,\t<token>` row + claim lines + roster/tests, gated on a live PCI read |

### 8. Recommendation + open decisions

**Target `2.4.1`, not `2.3.0`.** Rationale: (i) conversion cost is identical
(R1–R7 are 2.0-driven, not 2.4-driven); (ii) 2.3.0 **cannot deliver card item
3's "new smaller KV" at all** — the only 2.x-smaller pair, `i6r`/`i4r`,
appears at 2.4.0 [9]; (iii) the gfx1100 kernel work that makes item 2 real
lands 2.3.0→2.4.0, with libhalo's whole-gfx11 extension (the W7900-relevant
one) at 2.4.0 [8][9]; (iv) 2.4.1 fixes a park/restore correctness bug and is
the `latest` alias [10][1]. Cost: 2.4.x is one day old at research time —
mitigated by `--check` validation + the repo's boot-level receipts before any
lane goes UP. **A legitimate rival plan**: pin 1.17.0, land U-6 exactly as
ruled (fp8 + fp8_v4, both accepted, measured +28 %/KL-neutral [12]) and defer
the version bump — that serves item 3 but not items 1–2; the owner's "2.3
supports [the W7900]" sentence in the card reads as wanting 2.x.

**fp8 ↔ 2.x mapping, one line**: fp8 (1.x current) → `i8`; fp8_v4 (1.x
smaller) → `i4r` (or `i6r`, 2.4.0+); on 2.x the card's TP2 pair becomes
"i8 TP2" + "i4r TP2" and the D-15 dtype matrix is 1.x-only history.

**Owner questions** (feed the batched round):
1. Confirm target `2.4.1` (recommended) — or justify `2.3.0` (which forfeits
   item 3's smaller-KV variant).
2. Re-rule the KV pair (D-15 lineage): accept `i8` + `i4r` for the two TP2
   variants on 2.4.1, with in-repo acceptance measurement (no published
   i4r accuracy tables exist)?
3. Pack strategy for the refusals: pull upstream `qwen3.8-next-flash-iqr-v4`
   + `qwen3.8-27b-iq8r-dflash` (new sizes/sha/receipt chain) vs in-image
   `rad-convert` re-pack of current weights?
4. Item 3 mechanics: land the pair as the U-6 fifth-lane pattern re-based on
   the post-cf-160 gpu layout (recommended) — and does "TWO tp2 versions"
   replace or join the existing fp8 `radiance-q27-tp2`?
5. W7900: is the card physically in a gpu-cluster node, and which variant?
   (`lspci -d 1002:` → device 7448 vs 744A/744B decides the amdgpu.ids row.)
   New pool token name? Is the node's kernel/driver ROCm-10.1-class (radiance
   image host requirement)? [3][20]
6. W7900 memory re-pricing (48 GB vs 32 GB cards) — owner accepts a fresh
   receipt-gate print before any W7900 lane claims?

### Sources

- [1] https://hub.docker.com/v2/repositories/stilldeadcode/radiance/tags — Docker Hub tags API (45 tags; dates/digests; `latest`=`2.4.1`)
- [2] https://hub.docker.com/v2/repositories/stilldeadcode/radiance/ — Hub overview ("modular inference engine for AMD accelerators and x86 cpus"; source repo pointer)
- [3] https://codeberg.org/StillDeadcode/radiance — README @ main (2.4.1): hardware matrix, image targets, format-refusal note, rad-yaml note, ROCm 10.1 host requirement
- [4] https://codeberg.org/api/v1/repos/StillDeadcode/radiance/tags — full v1.0.0…v2.4.1 lineage
- [5] https://codeberg.org/api/v1/repos/StillDeadcode/radiance/commits?sha=v2.0.0&limit=1 — 2.0.0 changelog
- [6] …/commits?sha=v2.1.0&limit=1 — 2.1.0 changelog
- [7] …/commits?sha=v2.2.0&limit=1 — 2.2.0 changelog
- [8] …/commits?sha=v2.3.0&limit=1 — 2.3.0 changelog (commit 3b13fd326)
- [9] …/commits?sha=v2.4.0&limit=1 — 2.4.0 changelog
- [10] https://codeberg.org/StillDeadcode/radiance/commit/fe12b49a610b6b7f57f747a84369441a258fabe3 — 2.4.1 commit
- [11] https://codeberg.org/StillDeadcode/radiance/src/branch/main/docs/GUIDE.md — GUIDE @ main (2.4.1)
- [12] https://codeberg.org/StillDeadcode/radiance/raw/tag/v1.17.0/docs/GUIDE.md — GUIDE @ v1.17.0
- [13] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.0.0/docs/GUIDE.md — GUIDE @ v2.0.0
- [14] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.3.0/docs/GUIDE.md — GUIDE @ v2.3.0 ("moving a 1.x deployment")
- [15] https://codeberg.org/StillDeadcode/radiance/src/branch/main/docs/DOCKER.md — DOCKER @ main
- [16] https://codeberg.org/StillDeadcode/radiance/src/branch/main/deploy/compose/tp2.radiance.yaml — reference 2.x TP2 profile
- [17] https://codeberg.org/StillDeadcode/radiance/src/branch/main/deploy/compose/tp2.yaml — 2.x compose shape
- [18] https://codeberg.org/StillDeadcode/radiance/src/branch/main/README.md — README models table (replacement containers)
- [19] https://rocm.docs.amd.com/en/latest/compatibility/compatibility-matrix.html — ROCm matrix ("AMD Radeon PRO W7900 (gfx1100)" supported)
- [20] https://gitlab.freedesktop.org/mesa/drm/-/raw/main/data/amdgpu.ids — libdrm ids (`7448,\t00,\tAMD Radeon Pro W7900`; `7551,\tC0` R9700 twin)
- [21] https://raw.githubusercontent.com/pciutils/pciids/master/pci.ids — `1002:7448 Navi 31 [Radeon Pro W7900]`
- [22] https://pci-ids.ucw.cz/read/PC/1002/744c — consumer Navi 31 device row
- [23] https://codeberg.org/StillDeadcode/radiance/src/branch/main/docs/PREPARING_YOUR_RIG.md — rig law (iommu/ReBAR/P2P)
- [24] https://github.com/Niko1221/Strata/blob/main/docs/AMD_HIP.md — Strata gfx1100 maintainer-tested
- [25] https://doug.sh/posts/gpu-p2p-tensor-parallel/ — radiance 1.4.0 TP4 P2P + wht6 field report
- [26] https://www.amazon.com/AMD-Professional-Workstation-Rendering-DisplaPortTM/dp/B0C5DK4R3G — W7900 48 GB GDDR6 product facts
- [27] https://datawhalechina.github.io/hello-rocm/00-environment/rocm-gpu-architecture-table — gfx1100 table (secondary)
- [28] https://hub.docker.com/r/stilldeadcode/vllm-radiance — the separate vLLM fork image
- [29] https://ourlocalhost.com/app/7590/radiance-llm — Codeberg maintenance note (secondary)

---
