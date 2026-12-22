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