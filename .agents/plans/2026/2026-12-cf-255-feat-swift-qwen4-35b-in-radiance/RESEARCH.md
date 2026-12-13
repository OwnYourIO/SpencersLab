# RESEARCH.md — cf-255 "Swift Qwen4-35B-A3B in Radiance" (IQ4R acquisition path)

Research round for AD-255 / cf-255. Scope: the **stock Swift Qwen4-35B-A3B IQ4R acquisition
path and serve recipe** — answer the scout's OQ-1..3 (EXPLORE.md §8). Method: STORM-style
grounded retrieval — every claim below carries a source actually read (HF JSON API, HF raw
files, Codeberg raw, web-search-fetched pages). Citations are numbered `[n]`; the full source
list is at the foot. Research date 2026-12-12/13. Read-only; this file is the only artifact.

Skills loaded: `storm`, `pipeline-conventions`, `pipeline-role-research`. Grounding read first:
`EXPLORE.md`, `CARD.yaml`, `STATE.json`.

---

## TL;DR (paste-on-card block)

> **A ready-made IQ4R stock-Swift Radiance `.rad` EXISTS — no DIY conversion required.** The
> card's premise ("only IQ6R exists ready-made") is superseded: as of 2026-12-12 two complete,
> **ungated** HuggingFace repos ship IQ4R-V4 containers of the **stock** `ukisai/Swift-Qwen4-35B-A3B`:
> **`dbstraffin/Swift-Qwen4-35B-A3B-Radiance`** (best: calibrated on the Swift finetune's own
> No-Robots corpus, MTP 39.33 GiB + DFlash2 39.41 GiB) and
> **`djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R`** (built on radiance **2.9.0** = the fleet pin,
> BF16-PLE 58.30 GiB). The owner-named IQ4R repos (`StillDeadcode/…-iqr-v4`, `rkcth/…`) all
> quantize the **ORIGINAL `Qwen/Qwen4-35B-A3B`**, NOT the Swift finetune — they are the recipe
> source, not the artifact. `issac123321/…-iq6r-mtp-radiance` is a **HF model repo (not a
> container image)**, IQ6R-only, and its author has **no IQ4R sibling**. `davetha`'s Swift-IQ4R
> repo is an **empty placeholder** (no `.rad`). **Recommendation: adopt dbstraffin's
> `swift-qwen4-iq4r-v4-df2.rad` (39.41 GiB, sha256 `c05ad18b…`) behind a mandatory load-verify
> gate on the fleet's radiance 2.9.0** (the repo was converted with 2.6.0 and warns against
> newer serve images); fall back to djeddyau's 2.9.0-built pack if 2.9.0 rejects it. **Plan-changing
> corrections:** the fleet's "W7900" is **48 GB**, not 192 GB (192 = its AI-accelerator count);
> a NEW Swift lane is a distinct model from the existing q435 (original-Qwen) lane and the 300 Gi
> claim has only 9.09 GiB free — owner disk decision required.

---

## Q1 — What exactly is `issac123321/qwen4-35b-a3b-swift-iq6r-mtp-radiance`?

**It is a HuggingFace *model repo* hosting a `.rad` weight pack — NOT a Docker/container image.**
This resolves EXPLORE.md §5.1/OQ-4 ("issac123321 — zero in-repo hits; ready-made container?"):
there is no container image anywhere on this path. In Radiance vocabulary a "container" *is* the
`.rad` pack (the repo's own README titles it "IQ6R radiance container") [3]. The fleet's designed
path fetches such a pack with the per-pod curl-resume init container from an **ungated HF
`resolve/main` URL** onto the shared `llama-swap` PVC (EXPLORE.md §1.5) — exactly how this repo
would be consumed.

Identity and files (HF API + tree) [1][2]:
- **Host/repo:** HuggingFace, `issac123321/qwen4-35b-a3b-swift-iq6r-mtp-radiance`, `gated: false`
  (ungated), `private: false`, created 2026-12-12T11:27Z, last modified 2026-12-12T12:04Z [1].
- **Base model (the decisive field):** `base_model: ukisai/Swift-Qwen4-35B-A3B`,
  `base_model_relation: finetune` [1][3]. So this IS a conversion of the **stock Swift** weights —
  the same lineage the card wants. It is **not** the "Uncensored-Heretic" abliterated variant
  (that is `OS-Software/Swift-Qwen4-35B-A3B-Uncensored-Heretic`, a sibling-card base) [12].
- **Quant rung:** **IQ6R** (tags `iq6r`; config.json `"quantization": "IQ6R radiance container
  (.rad, RAD2)"`) [1][6]. **Not IQ4R** — the rung the card explicitly rejects.
- **Drafter:** **native MTP block** (UkisAI ships the base model's MTP head; "no DFlash2" per the
  README) [3]. Recipe confirms `mtp.draft_head.weight rtn codes=u2` and "No DFlash2 drafter in
  this file" [5].
- **Pack file:** `qwen4-35b-a3b-swift-iq6r-long-mtp.rad` — **72,504,414,208 bytes (67.52 GiB)**,
  LFS oid (= file sha256) `39286dd0f0c6f1d9eb0ec3a59ab639c8a4a11e4d2fbbf634a62c4854a2b7d95a`,
  xetHash `aedf39ffc72c413c985cb2862a13dc1addbd350dcd46d0f716755413513e3c48` [2].
- **Other files:** `config.json`, `convert-summary.txt`, `qwen4-35b-a3b-iq6r-mtp.recipe`,
  `README.md`, `LICENSE`, and a `results/` tree (A/B battery JSONs, speed logs, stats) [2].
- **Conversion record** (`convert-summary.txt`) [4]: source `/ckpt` (1,466 tensors), recipe 64
  rules, plan 22,149 weights (21,353 quantised, 796 kept), written in 3,132 s (~52 min), output
  "67.43 GiB of weights, 248,077 vocab tokens". Built 2026-12-12 on **4× RDNA4 (gfx1201)** with
  **radiance 2.6.0's `rad-convert`** (`--max-ctx 262144 --max-tok 4096`), using **gostar77's
  published recipe + their `grams-long` calibration Hessians** [3].
- **Author has no IQ4R sibling:** the `author=issac123321` model listing returns exactly **one**
  model (this IQ6R repo) [7]. So issac123321 cannot supply the IQ4R rung.

**Who publishes "Swift Qwen4-35B-A3B"?** The org is **`ukisai`** on HuggingFace:
`ukisai/Swift-Qwen4-35B-A3B` [8]. It is a **bf16 finetune of `Qwen/Qwen4-35B-A3B`**
(`base_model: Qwen/Qwen4-35B-A3B`, `base_model_relation: finetune`), Apache-2.0, multimodal
(`pipeline_tag: image-text-to-text`, `Qwen4MoeForConditionalGeneration`), 33 safetensors shards
(~236.7 GB storage; safetensors param count BF16 56.8B incl. the 333-tensor vision tower),
311 likes / 829 downloads, created 2026-12-07, arxiv 2608.07935 + 2611.11901 [8]. dbstraffin's
provenance note describes it as "a full bf16 HF checkpoint (1,466 tensors, ~105 GiB, 33 shards),
arch `qwen4_moe`, multimodal … with a native MTP head" and marks the source repo **"(gated)"**
[20]; the HF API top-level reports `gated: false` while its `cardData.gated: true` [8] — treat the
**base** as consent-gated (relevant only to a DIY re-conversion; the derived `.rad` packs below are
ungated). **Stock-vs-abliterated line:** stock = `ukisai/Swift-Qwen4-35B-A3B`; the abliterated
sibling-card base is `OS-Software/Swift-Qwen4-35B-A3B-Uncensored-Heretic` (finetune of the stock
Swift) [12]. This card is the **stock** line only.

---

## Q2 — Does an IQ4R build of the SAME stock Swift weights already exist?

**YES.** This is the round's headline, plan-changing finding. The card anticipated possibly having
to report "only IQ6R exists ready-made" and scope a DIY IQ4R path; in fact **two complete, ungated,
ready-made IQ4R-V4 stock-Swift Radiance containers exist as of 2026-12-12**, plus a third (empty)
repo. A broad HF search (`search=qwen4-35b-a3b-iq4r` and `search=swift-qwen4`) [12][13] surfaces
them; the owner-named IQ4R repos do **not** contain them (those quantize the original Qwen — see
the mapping table below).

### The base-weights mapping (the nuance the card flagged)

The card's warning is correct and decisive: **the owner-named IQ4R repos quantize the ORIGINAL
`Qwen/Qwen4-35B-A3B`, not the Swift finetune.** Only four repos touch the stock Swift weights, and
only two ship a usable IQ4R:

| HF repo | Base weights quantized | Rung | Drafter | PLE table | Calibration source | Engine | `.rad` size | gated | Usable for this card? |
|---|---|---|---|---|---|---|---|---|---|
| `issac123321/qwen4-35b-a3b-swift-iq6r-mtp-radiance` | **ukisai/Swift (STOCK)** | **IQ6R** | native MTP | BF16 (38.15 GiB, host) | base-Qwen grams (gostar77 `grams-long`) | 2.6.0 (loads 2.7–2.9) | 67.52 GiB | no | yes, but **IQ6R** (card wants IQ4R) [1][3] |
| `davetha/Swift-Qwen4-35B-A3B-Radiance-IQ4R-V4-DFlash2` | **ukisai/Swift (STOCK)** | IQ4R-V4 | DFlash2 | — | — | — | **EMPTY (0 B)** | no | **NO — no `.rad` shipped** [17] |
| `djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R` | **ukisai/Swift (STOCK)** | IQ4R-V4 | native MTP | **BF16** (~40 GiB host) | base-Qwen grams (gostar77) | **2.9.0** | 58.30 GiB | no | **YES** [18][24] |
| `dbstraffin/Swift-Qwen4-35B-A3B-Radiance` | **ukisai/Swift (STOCK)** | IQ4R-V4 | **MTP + DFlash2** | fp8_e4m3 (finetune scale) | **SWIFT-finetune grams (No Robots 1M)** | 2.6.0 | 39.33 / 39.41 GiB | no | **YES** [19][20] |
| `StillDeadcode/qwen4-35b-a3b-iqr-v4` | Qwen/Qwen4-35B-A3B (**ORIGINAL**) + RadixArk Dflash2 | IQ2R–IQ8R ladder | DFlash2 | E4M3 | 12.32M-token BF16 | ≥2.6.0 | 32–54 GiB | no | recipe source only — **original Qwen, not Swift** [9][34] |
| `gostar77/qwen4-35b-a3b-iq6r-radiance` | Qwen/Qwen4-35B-A3B (**ORIGINAL**) | IQ6R (+MTP) | MTP/DFlash2 | BF16 | base grams | — | ~63–67 GiB | no | recipe + Hessian source — **original Qwen, not Swift; no IQ4R** [10] |
| `rkcth/Qwen4-35B-A3B-Radiance-IQ4R-v4` | Qwen/Qwen4-35B-A3B (**ORIGINAL**) | IQ4R-v4 | MTP/DFlash2 | E4M3 | BF16-KLD verified | — | ~40.5 GiB | no | recipe source only — **original Qwen, not Swift** [11][15][16] |

### The two usable ready-made IQ4R stock-Swift containers

**(A) `dbstraffin/Swift-Qwen4-35B-A3B-Radiance` — strongest provenance** [19][20][21][22][23]:
- Two packs in an `iq4r-v4/` subdirectory, both ungated:
  - `swift-qwen4-iq4r-v4-mtp.rad` — **42,233,421,824 B (39.33 GiB)**, native MTP blk.40 draft block,
    22,149 weights, sha256 `42d55ed2a51a1ba40a88b9613740d9edba43b61c36423258eeaeb8f38f8bfed8`,
    xetHash `56bd75cff1d2d7f9a8a5671ce6ccbb7ecc4658ed2053be4cf084e8ba0184c952` [19].
  - `swift-qwen4-iq4r-v4-df2.rad` — **42,312,105,984 B (39.41 GiB)**, RadixArk DFlash2 drafter
    merged via `--reuse`, 21,685 weights, sha256 `c05ad18bdc5292d22d1799da635fbcd645562f36b6c9b834fe7090eaabe463f2`,
    xetHash `4fa1c5380bcb18ced7b14e615e27053303cbd55c4a51da215c01f6c4edf4baed` [19].
- **Calibration is on the Swift finetune's OWN distribution** — No Robots `train_sft`, 3,906
  sequences × 256 tokens = **999,936 tokens**, seed 3540, on GPU; 41 logical layers, 9,150 expert
  down-grams (RADGRAM2) [20]. This is the key fidelity advantage: issac123321 (IQ6R) and djeddyau
  both calibrated on **base-Qwen** generations and carry an explicit "approximation for a finetune"
  caveat [3][24].
- **Finetune-specific outlier census:** 24 routed experts kept bf16 across 9 layers, re-measured
  from the finetune's own census (never copied from StillDeadcode's base-model overlay); dominant
  outlier layer 39 (10.98B down-energy, expert 251 alone 27.6%) [20][23].
- **PLE n-gram scale recomputed for the finetune** (`0.0087158203125`, ~1.7× headroom; the
  StillDeadcode exact-fit scalar was `0.005126953125`) [22].
- Quality (KL) measured against the finetune's **own bf16 radiance container** (105.85 GiB),
  500 held-out `test_sft` docs (zero prompt_id overlap with calibration), 156,497 positions:
  IQ4R-V4 mean KL 0.1097, top-1 88.08%, **stable-position mean KL 0.0172**, PPL ×1.0075 [20].
- Speed (realistic No-Robots prompts, one R9700, tp1, int8 KV): no-spec 145 tok/s; **MTP depth 2
  241 tok/s; DFlash2 depth 7 (adaptive) 245 tok/s** (best overall, ~1.65× realistic speedup — the
  author explicitly debunks an earlier ~500 tok/s predictable-prompt artifact) [20].
- Serve config ships (`swift-qwen4-iq4r-v4-df2-tp1.radiance.yaml`): tp1, `kv-cache-dtype: i8`,
  `max-num-seqs: 4`, `max-model-len: 262144`, `prefix-cache-mib: 2048`, `num-speculative-tokens: 7`,
  `draft-window: adaptive` (MTP variant: `num-speculative-tokens: 3`, no draft-window) [21].
- **Requirements/caveat:** "radiance >= 2.6.0 — convert and serve with the same image
  (`stilldeadcode/radiance:2.6.0`). **Do not serve with a newer image than converted with.**" The
  packs were converted with **2.6.0**; the fleet pins **2.9.0** (EXPLORE.md §1.3). This is the one
  real risk on the primary candidate (see Contradictions + Open questions) [20].
- Single-card (tp1) layout; PLE n-gram table (~19 GiB fp8_e4m3) + token embedding pin to host RAM
  under `placement: auto` — host needs **~23 GiB free + unlimited memlock**; vision tower kept bf16
  (333 weights, multimodal) [20].

**(B) `djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R` — engine-version-safe** [18][24][25][26][27]:
- One pack: `swift-qwen4-iq4r-v4-bf16ple.rad` — **62,602,891,264 B (58.30 GiB)**, 22,149 weights,
  sha256 `f72cfdae26f5f1dca2c2d664078aa88905a00681ed5e4f81d14fb542a94f2100` (confirmed by the repo's
  own `SHA256SUMS` [27]), xetHash `17fe92ec4e2c232894692a70191f9c0ea087e888d0a4443913c6938df9a8cdb7` [18].
- **PLE n-gram table kept BF16** (not the recipe's fixed-scale FP8) to sidestep the finetune-scale
  question — "Expect **~40 GiB of host RAM** for the table at serve time" [24].
- Routed experts 4-bit trellis (gate/up) + W4NL codebook (down), GPTQ; trunk int8 (rotated) / 5-bit
  trellis per IQR-V4; **native MTP block (block 40)** drafter; BF16: PLE table, token embedding,
  hyper-connections, vision tower [24].
- **Calibration on the BASE model** (gostar77 `qwen4-35b-a3b-hessians`, short-corpus set) — same
  finetune-approximation caveat as issac123321 [24].
- **Built with `rad-convert` from radiance 2.9.0** (`data/recipes/qwen4-35b-a3b-iqr-v4.recipe` +
  `--quant 'blk.*.ple_ngram.weight=cast:dtype=bf16'`) — **matches the fleet's engine pin exactly** [24].
- Serve config (`qwen4-swift2-iq4r.yaml`): tp1, `max-num-seqs: 4`, `max-model-len: 393216` (384k),
  `placement: expert_tiered`, `expert-pin-top: 0.2`, `ngram-placement: disk`, `kv-cache-dtype: i8`,
  `num-speculative-tokens: 2` (native MTP, depth 2 measured fastest), `reasoning-effort: xhigh`,
  port 28807 [25].

**(C) `davetha/Swift-Qwen4-35B-A3B-Radiance-IQ4R-V4-DFlash2` — empty placeholder.** HF API reports
`usedStorage: 0` and siblings only `.gitattributes` + `README.md` (no `.rad`); created and modified
within one second (2026-12-12T23:20Z) [17]. davetha is a prolific Radiance quantizer (his
original-Qwen IQ4R-V4 repos are linked from the upstream docs as "calibrated community builds" [28])
and his Swift-IQ4R repo is listed among the docs' community builds [28], but **the Swift `.rad` was
never uploaded**. Not a usable artifact; worth re-checking later if he fills it.

---

## Q3 — If no ready-made existed: the DIY IQ4R path (scoped as fallback)

A ready-made DOES exist (Q2), so DIY is **fallback only** (e.g. if the owner wants a 2.9.0-native
rebuild of dbstraffin's recipe, or the sibling card wants the abliterated weights). The recipe shape
is fully documented upstream and in the candidate repos:

**Exact `rad-convert` invocation** (from the upstream `docs/QWEN4-35B.md`, the authoritative source
[28]; corroborated by rkcth's recipe header [15]):
```sh
export CALIB="$(realpath "$RESULTS/bf16-grams")"          # the RADGRAM2 Gram directory
build/bin/rad-convert "$CHECKPOINT" --cpu --max-spec 3 \
    --kernels libr4d:libavx:libref --kv-cache-dtype i8 \
    --recipe data/recipes/qwen4-35b-a3b-iqr-v4-protected.recipe \
    --recipe data/recipes/qwen4-35b-a3b-iqr-v4.recipe \
    -o qwen4-35b-a3b-iqr-v4.rad
```
- `--gpus 0` (one visible GPU) or `--gpus 0,1` enables the trellis quantizer on those GPUs;
  host-only quantizers still run on CPU [28].
- For a **DFlash2** drafter, bundle at conversion or merge into an existing `.rad` with `--reuse`
  + `--draft-model <RadixArk/Qwen4-35B-A3B-Dflash2>` [28]. dbstraffin's df2 pack was made exactly
  this way ("RadixArk DFlash2 drafter merged via `--reuse`") [20].
- **Required calibration/Hessian inputs:** a RADGRAM2 Gram directory (`calib=$CALIB`). Two options:
  (a) the **published base-model Hessians** `gostar77/qwen4-35b-a3b-hessians` — a **public, ungated**
  HF dataset, Apache-2.0, "Gram matrices (H = XᵀX) for every quantised linear of Qwen/Qwen4-35B-A3B,
  recorded on the BF16 model … TP2 on two R9700s", sets `grams/` + `grams-long/`, ~32 GiB [30]; or
  (b) **self-calibrate on the Swift finetune** with `scripts/experiments/qwen4_35b_calibrate.py`
  (eager Transformers model, replays the MTP block, accepts a chat Parquet with a `messages` column
  such as `HuggingFaceH4/no_robots`; needs PyTorch + transformers 5.26.0 + safetensors + pyarrow;
  `--device cuda` for a ROCm GPU) [28]. dbstraffin chose (b) on No Robots `train_sft` [20].
- **Disk + time class:** the IQ4R-V4 export plans **22,149 logical weights, ~39.14 GiB before expert
  protection** (verified export 42,168,680,448 B = 39.27 GiB; PLE table 19.07 GiB, routed experts
  incl. MTP 16.25 GiB) [28]. Whole-model conversion wall-clock: issac123321's IQ6R conversion wrote
  22,149 weights in **3,132 s (~52 min)** on a 4× RDNA4 build box [4]; per-Gram Hessian
  factorization is ~7.24 s CPU / 1.58 s R9700 [28]. Source weights: the Swift bf16 checkpoint is
  ~105 GiB / 33 shards (gated) [20][8]. So a DIY run needs a ROCm build box with rad-convert,
  ~105 GiB for the source checkpoint, ~40 GiB output, and ~1 h of conversion.
- **Flag authority:** the card notes "Codeberg blocks automated fetches — read `rad-convert --help`
  on the build as authoritative for flags." In practice the Codeberg **raw** file `docs/QWEN4-35B.md`
  fetched cleanly via webfetch [28], and the recipe files fetched from HF [14][15][22]; but the
  **exact flag set should still be confirmed with `rad-convert --help` inside the
  `stilldeadcode/radiance` build image** on a later run leg before any DIY conversion is executed
  (this research did not run rad-convert).
- **Overlap with the sibling card:** the sibling "Convert Swift-Qwen4-35B-A3B-Uncensored-Heretic to
  Radiance IQ4R" card converts the **abliterated** weights
  (`OS-Software/Swift-Qwen4-35B-A3B-Uncensored-Heretic`, found in the landscape search [12]); **no
  Radiance IQ4R of the Swift-Heretic variant exists yet** (the `davetha`/`NeuralNotwerk` Heretic
  Radiance-IQ4R repos target the *original* `Qwen4-35B-A3B-Uncensored-Heretic-v2`, a different base
  [13]). The **tooling/recipe overlaps** (same rad-convert, same IQR-V4 recipe family, dbstraffin's
  recipe is a ready template) but the **source weights differ** (stock vs abliterated). This card is
  **stock only** and does **not** duplicate the sibling's conversion; the sibling can reuse this
  card's recipe/methodology but must convert the Heretic weights.

---

## Q4 — Upstream `docs/QWEN4-35B.md` + changelog (the stock serving recipe)

`docs/QWEN4-35B.md` was read from the Codeberg raw URL
`codeberg.org/StillDeadcode/radiance/raw/branch/main/docs/QWEN4-35B.md` [28] (the docs-site mirror
`radiance.stilldeadco.de/docs/QWEN4-35B/` 404s [—], but the raw file is authoritative). The engine
repo is **`codeberg.org/StillDeadcode/radiance`** (confirmed by issac123321's README link [3] and
the docs/changelog hosts [28][29]).

- **Architecture / engine floor.** Qwen4-35B-A3B declares `qwen4_moe`; 40-layer graph on the
  `qwen4exp` plugin, **256 routed experts, top-8 routing, hidden width 2048, expert width 512**; the
  converter reads BPE vocab + chat template from `tokenizer-compat/` [28]. **Engine-version floor:**
  full Qwen4-35B-A3B (`qwen4_moe`) support — all four KV dtypes (bf16/i8/i6r/i4r) at TP1/TP2/TP4,
  DFlash2 drafter, IQR-V4 recipe — landed in **radiance 2.5.0** (4 Dec 2026) [29]. The fleet pins
  **2.9.0** (EXPLORE.md §1.3), comfortably above the floor. For the **W7900/gfx1100 (RDNA3)** path
  specifically, `libr3d` i4r/i6r rotated KV + `hc_read`/`mtp_enter` + `moe_gemm_iqr` landed in
  **2.7.0** (8 Dec 2026) [29], and PR #869 explicitly runs "Qwen4-35B-A3B … on one RX 7900 XTX
  (IQ4R-V4, MTP 2, 64K)" via libr3d [33] — so the existing q435 W7900 lane's format is supported on
  2.9.0, and a stock-Swift IQ4R-V4 pack (same format family) should follow.
- **KV dtype ladder (bf16 > i8 > i6r > i4r) + KL numbers.** `kv-cache-dtype` legal set is
  `bf16 / i8 / i6r (rotated 6-bit) / i4r (rotated 4-bit) / fp8` [29 docs index]. docs/QWEN4-35B.md
  prices the rungs against the BF16 container on 223 held-out docs / 651,762 positions (radiance
  2.6.0) [28]: **IQ6R** mean KL 0.1566 / stable 0.01386 / top-1 91.15%; **IQ5R** 0.1648 / 0.01495 /
  90.75%; **IQ8R (data-free)** 0.1689 / 0.01443 / 90.77%; **BF16 weights + int8 KV** 0.1366 / 0.00146
  / 91.95%. Guidance: "BF16 weights with only the KV cache in int8 already reach a mean KL of 0.137,
  so compare quants by **median, tail, top-1 or stable-position KL** rather than mean KL alone." The
  in-repo citation (services/gpu/prod/values.yaml:4437, EXPLORE.md §4) — "docs/QWEN4-35B.md prices
  the i8 step at mean KL 0.1366 vs the bf16-KV reference" — matches this table exactly.
- **Sampler set / drafter / window / max-num-seqs.** docs/QWEN4-35B.md does **not** hardcode a
  temp/top-p/top-k/min-p set; the fleet's existing q435 lane already carries the published
  `Qwen/Qwen4-35B-A3B` thinking-mode sampler set (temp 1.0 / top-p 0.95 / top-k 20 / min-p 0.0,
  EXPLORE.md §1.4 D48/D59) — reuse it. What the docs DO prescribe: **`num-speculative-tokens: 2`**
  for this model "rather than leaving it at `auto`" (IQ4R-V4 decoded fastest with MTP depth 2: spec
  0=138, **2=215**, 3=204, 4=192, 5=173 tok/s on one R9700 tp1) [28]; dbstraffin's realistic-content
  measurement agrees (MTP d2 241 vs d3 236 tok/s) [20]. **Drafter legality:** native MTP block (blk.40)
  is the finetune's own head; DFlash2 (RadixArk) is an optional merged drafter — both ship in
  dbstraffin's repo [20]. **Context window:** the Swift finetune's `config.json` declares
  `context_length: 262144` / `max_position_embeddings: 262144` [6]; dbstraffin serves at
  `max-model-len: 262144` [21], djeddyau at 393216 [25]. The existing q435 lane runs the ORIGINAL
  Qwen at the native 1M (`RADIANCE_MAX_MODEL_LEN: 1048576`, EXPLORE.md §1.4) — a stock-Swift lane may
  re-price ctx (boot-print-adjudicated, EXPLORE.md OQ-7). **`max-num-seqs`:** both candidate repos
  ship `max-num-seqs: 4` for a single 32 GB card [21][25]; the fleet's q435 lane runs 12 on the W7900
  (EXPLORE.md §1.4 D54) — the new lane's seqs is a planning re-price, not a fixed fact.
- **Calibration method (for any rebuild).** `scripts/experiments/qwen4_35b_calibrate.py`; a down
  projection gets its own Gram when it saw ≥ 2,048 routed rows, else its layer's pooled Gram; pass
  BF16 outlier-cast rules in a separate "protected" recipe **ahead of** the base recipe (first match
  wins) [28]. dbstraffin ships exactly this pair (`swift-qwen4-iq4r-v4-protected.recipe` +
  `swift-qwen4-iq4r-v4.recipe`) [22][23].

---

## Q5 — Sizing facts for planning

- **IQ4R vs IQ6R `.rad` byte sizes for this family** (all from HF tree APIs [2][18][19] + the
  StillDeadcode ladder table [34] + docs [28]):
  - **IQ4R-V4, E4M3 PLE:** dbstraffin Swift **39.33 GiB** (mtp) / **39.41 GiB** (df2); StillDeadcode
    base iq4r-v4-df2 **40.52 GiB** (the current q435 pack); rkcth base iq4r-v4 **40.50 GiB** [16].
  - **IQ4R-V4, BF16 PLE:** djeddyau Swift **58.30 GiB** [18].
  - **IQ6R:** issac123321 Swift iq6r-long-mtp **67.52 GiB** (BF16 PLE) [2]; StillDeadcode base
    iq6r-v4-df2 **46.75 GiB** [34]; gostar77 base iq6r-df2 **67.19 GiB** (BF16 PLE) [28].
  - Rule of thumb: the **PLE n-gram table dominates the delta** — E4M3 (~19–20 GiB) vs BF16 (~38–40
    GiB) [20][24][28]. IQ4R (E4M3) ≈ 39–41 GiB; IQ4R (BF16) ≈ 58 GiB; IQ6R ≈ 47–68 GiB.
- **VRAM split — and a plan-changing correction.** The launch brief says "one Radeon W7900 192GB".
  **The AMD Radeon PRO W7900 is 48 GB GDDR6 ECC** (RDNA 3, gfx1100/Navi 31, 96 CU, 864 GB/s, 295 W)
  [31] — there is no 192 GB W7900. The "192" is the card's **AI-accelerator count** (192 AI
  accelerators) [31], almost certainly the source of the brief's figure. **Planning must size against
  48 GB VRAM.** (The sibling R9700 / Radeon AI PRO R9700 is 32 GB, RDNA4/gfx1201, with FP8; the W7900
  has **no FP8/FP4 hardware** [31] — but the IQ4R-V4 packs store the PLE table as fp8_e4m3 in *host*
  RAM and use int8 KV, so FP8 GPU compute is not required; the existing q435 lane already proves the
  E4M3-PLE IQ4R-V4 format serves on the fleet's gfx1100 W7900 at 2.9.0, EXPLORE.md §1.4.)
- **What a stock-Swift pack of the same rung needs.** The IQ4R-V4 E4M3-PLE packs need **~21.5 GiB
  GPU-resident weights** (StillDeadcode's table [34]) + the **~19 GiB PLE n-gram table on host RAM**
  (`ngram-placement: disk`/mmap) + KV cache. dbstraffin: host needs **~23 GiB free + unlimited
  memlock** [20]; djeddyau (BF16 PLE) needs **~40 GiB host RAM** [24]. On the 48 GB W7900 the ~21.5 GiB
  weights + KV fit comfortably, and the PLE table streams from host RAM — **the existing q435 lane
  (StillDeadcode iq4r-v4-df2, 40.52 GiB) already runs this exact profile on this card** (EXPLORE.md
  §1.4). A stock-Swift pack of the same rung (dbstraffin 39.41 GiB) is a **near-identical footprint**
  to the current q435 lane.
- **Disk face (binding constraint).** The 300 Gi `llama-swap` claim carried 290.91 GiB written after
  the D55 wave — **9.09 GiB headroom** (EXPLORE.md §1.4). A **new** ~39–58 GiB Swift pack cannot fit
  alongside the existing q435 pack (40.52 GiB) without an **owner claim expansion** or deleting other
  stranded files; even the U-3 delete leg (frees 27.58 GiB) leaves ~36.7 GiB — still short of a 39.41
  GiB pack for a *second* lane. If instead the owner **retargets** q435 (original Qwen → Swift), the
  old pack is deleted and the new one fetched (net ≈ −1 GiB for dbstraffin), which fits the headroom —
  but that changes what q435 serves. **New-lane-vs-retarget is an owner/planning decision (EXPLORE.md
  OQ-4/OQ-5); the sizing facts above bound both.**

---

## Decision table — ready-made IQ4R exists? / else DIY

| Question | Answer | Evidence |
|---|---|---|
| Does a ready-made IQ4R **stock-Swift** `.rad` exist? | **YES — two** (dbstraffin, djeddyau), both ungated, both complete | [18][19][20][24] |
| Is the owner-named `issac123321/…` repo IQ4R? | **NO — IQ6R only**; author has no IQ4R sibling | [1][3][7] |
| Is `issac123321/…` a container image? | **NO — a HF model repo** hosting a `.rad` | [1][3] |
| Do the owner-named IQ4R repos (StillDeadcode/rkcth) carry stock-Swift? | **NO — they quantize the ORIGINAL Qwen** (recipe source only) | [9][11][15] |
| Is `davetha`'s Swift-IQ4R repo usable? | **NO — empty placeholder** (no `.rad`) | [17] |
| Is a DIY conversion required? | **NO** (ready-made exists); DIY is fallback (2.9.0-native rebuild / sibling abliterated weights) | Q2, Q3 |
| Recommended primary artifact | **dbstraffin `iq4r-v4/swift-qwen4-iq4r-v4-df2.rad`** (39.41 GiB) behind a 2.9.0 load-verify gate | [19][20] |
| Fallback artifact | **djeddyau `swift-qwen4-iq4r-v4-bf16ple.rad`** (58.30 GiB, built on 2.9.0) | [18][24] |

## Recommended acquisition artifact (exact)

**Primary — `dbstraffin/Swift-Qwen4-35B-A3B-Radiance`, DFlash2 variant** (best provenance:
Swift-finetune-calibrated, finetune outlier census + PLE scale, two drafter options, smallest
footprint, thorough KL/speed docs):
- **File:** `iq4r-v4/swift-qwen4-iq4r-v4-df2.rad`
- **Ungated resolve URL (what fetch.sh consumes):**
  `https://huggingface.co/dbstraffin/Swift-Qwen4-35B-A3B-Radiance/resolve/main/iq4r-v4/swift-qwen4-iq4r-v4-df2.rad`
- **Size:** 42,312,105,984 bytes (39.41 GiB)
- **sha256 (= `radianceFetch.lfsSha`, the LFS oid):** `c05ad18bdc5292d22d1799da635fbcd645562f36b6c9b834fe7090eaabe463f2`
- **xetHash:** `4fa1c5380bcb18ced7b14e615e27053303cbd55c4a51da215c01f6c4edf4baed`
- **Gating:** ungated (`gated: false`) [19]
- **MTP alternative** (same repo, if MTP drafter preferred): `iq4r-v4/swift-qwen4-iq4r-v4-mtp.rad`,
  42,233,421,824 B (39.33 GiB), sha256 `42d55ed2a51a1ba40a88b9613740d9edba43b61c36423258eeaeb8f38f8bfed8` [19]
- **MANDATORY gate before adoption:** the pack was converted with **radiance 2.6.0** and the repo
  warns "do not serve with a newer image than converted with" [20]; the fleet pins **2.9.0**. Verify
  the pack loads/serves on 2.9.0 (boot-print receipt, per the fleet's receipt law) **before** the lane
  is committed. If 2.9.0 rejects it → fall back to djeddyau, or rebuild dbstraffin's published recipe
  on 2.9.0 (Q3 shape).

**Fallback — `djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R`** (engine-version-safe: built on **2.9.0**):
- **File:** `swift-qwen4-iq4r-v4-bf16ple.rad`
- **Ungated resolve URL:**
  `https://huggingface.co/djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R/resolve/main/swift-qwen4-iq4r-v4-bf16ple.rad`
- **Size:** 62,602,891,264 bytes (58.30 GiB)
- **sha256:** `f72cfdae26f5f1dca2c2d664078aa88905a00681ed5e4f81d14fb542a94f2100` (repo `SHA256SUMS` confirms) [27]
- **xetHash:** `17fe92ec4e2c232894692a70191f9c0ea087e888d0a4443913c6938df9a8cdb7` [18]
- **Gating:** ungated [18]
- **Trade-off:** base-Qwen calibration (gostar77 grams) + BF16 PLE (larger file, ~40 GiB host RAM),
  but zero engine-version risk.

---

## Plan-changing findings (explicit)

1. **A ready-made IQ4R stock-Swift exists — the card's central assumption is superseded.** The card
   said "if only IQ6R exists ready-made, report that and scope the IQ4R path." IQ4R **does** exist
   (dbstraffin, djeddyau). **No DIY conversion is needed for the stock path.** The planner should
   drop the "scope a conversion" branch and plan an **acquisition + integration** instead. [18][19][20][24]
2. **The fleet's "W7900" is 48 GB, not 192 GB.** VRAM sizing in the plan must use 48 GB; the "192"
   in the brief is the W7900's AI-accelerator count. [31]
3. **Stock Swift is a NEW model, not a q435 retarget.** The existing q435 lane serves the ORIGINAL
   `Qwen/Qwen4-35B-A3B`; this card's Swift has different base weights → a new lane + new served id
   (D7 honest-id law), not a pack swap on q435 — UNLESS the owner explicitly wants Swift to replace
   the original Qwen on q435. [9][11] vs [1][18][19]
4. **Disk face is binding for a new lane.** 9.09 GiB free on the 300 Gi claim cannot host a second
   ~39–58 GiB pack alongside q435's 40.52 GiB; a new lane needs an owner claim expansion (or deleting
   other packs). A retarget fits the headroom. Owner decision. (EXPLORE.md OQ-5, bounded here.)
5. **Engine-version risk on the primary candidate.** dbstraffin's packs are 2.6.0-converted and warn
   against newer serve images; the fleet is 2.9.0. The 2.9.0 load-verify gate is mandatory before
   adoption; djeddyau (2.9.0-built) is the drop-in fallback. [20][24]
6. **Sibling-card separation confirmed.** Stock (this card) vs abliterated
   (`OS-Software/Swift-Qwen4-35B-A3B-Uncensored-Heretic`, sibling card) are distinct bases; tooling
   overlaps, weights do not. No Radiance IQ4R of the Swift-Heretic variant exists yet. [12][13]

## Contradictions and how to weigh them

- **dbstraffin "do not serve with a newer image than converted with" (2.6.0) vs issac123321 "it loads
  on 2.7–2.9" (2.6.0-converted).** Both are 2.6.0-converted RAD2 containers; one warns against newer
  serve images, the other reports forward-compatibility to 2.9.0. Weigh: the issac123321 statement is
  direct evidence a 2.6.0 RAD2 pack loads on 2.9.0, so dbstraffin's warning is likely conservative
  boilerplate — but it is **unverified for dbstraffin's specific pack**, so it resolves to a **boot
  test, not an assumption** (Open question OQ-2). If the test fails, djeddyau (2.9.0-built) is the
  safe pick.
- **Calibration fidelity: dbstraffin (Swift-finetune grams) vs djeddyau/issac123321 (base-Qwen
  grams).** dbstraffin is the only candidate calibrated on the actual finetune's distribution, with a
  finetune-specific outlier census and recomputed PLE scale [20][22][23]; the others explicitly caveat
  the base-grams approximation [3][24]. Weigh: for a card whose whole point is serving the **stock
  Swift** faithfully, dbstraffin's provenance is the stronger quality signal — *if* the engine-version
  gate passes. This is why dbstraffin is primary and djeddyau fallback, not the reverse.
- **HF gating of the Swift base.** API top-level `gated: false` vs `cardData.gated: true` [8] vs
  dbstraffin's "(gated)" [20]. Weigh: the **base** weights repo should be treated as consent-gated
  (matters only for a DIY re-conversion); the **derived `.rad` packs** (dbstraffin/djeddyau) are
  unambiguously ungated (`gated: false`, resolve URLs public) [18][19], which is what the fleet fetches.

## Open questions (recorded per the no-questions rule; NOT asked — best guesses given)

1. **MTP vs DFlash2 drafter for the served lane?** Best guess: **DFlash2** (dbstraffin's own serve
   yaml recommends it, depth 7 adaptive, fastest at 245 tok/s [21][20], and the existing q435 lane is
   a DFlash2/df2 pack — parity); MTP depth 2 is a close second (241 tok/s) and simpler. Owner/planner
   call.
2. **Will dbstraffin's 2.6.0-converted pack load on the fleet's 2.9.0?** Best guess: **yes** (issac123321's
   2.6.0 pack "loads on 2.7–2.9" [3]), but **must be boot-verified** before the lane is committed
   (receipt law). Fallback: djeddyau (2.9.0-built) or a 2.9.0 rebuild of dbstraffin's recipe.
3. **New lane vs q435 retarget vs owner intent?** Best guess: **new lane** (distinct model, distinct
   served id) — but the 9.09 GiB disk headroom makes a new lane require owner expansion; a retarget
   (Swift replaces original Qwen on q435) fits the headroom but changes q435's served model. Owner
   decision (EXPLORE.md OQ-4/OQ-5).
4. **Served id + priority-ladder arithmetic?** Best guess: a new id (e.g. `swift-qwen4-35b-radiance`);
   the urgent ladder is fully consumed, so a new trio needs the named no-cheap-queue amendment
   (EXPLORE.md OQ-4). Coordinator/planner call.
5. **Host RAM for the PLE table on the gpu node?** dbstraffin needs ~23 GiB free + memlock unlimited;
   djeddyau ~40 GiB (BF16 PLE) [20][24]. Best guess: the node already streams a ~19 GiB PLE for the
   q435 lane (EXPLORE.md §1.4), so dbstraffin's ~23 GiB profile is compatible — verify node host RAM.
6. **Trust/vetting of fresh community repos.** dbstraffin/djeddyau are 2026-12-12 repos with low
   download counts. Best guess: same trust model as the fleet's existing StillDeadcode/gostar77/rkcth
   packs; dbstraffin's thorough documentation (KL, speed, provenance, recipes) is a strong positive
   signal. Owner should still vet (sha256 gate + boot smoke) before production.

## Adjacent (out of core scope, noted briefly)

- **ukisai publishes official non-Radiance quantizations** of the stock Swift — GGUF
  (`Swift-Qwen4-35B-A3B-GGUF`, `-GSQ-RCO-GGUF`), Basalt (NVFP4/MXFP8), FP8, MLX 4/6/8-bit [12] — but
  **no Radiance `.rad`**; the Radiance rung is community-supplied (issac123321/davetha/djeddyau/
  dbstraffin). Not relevant to a Radiance-lane card, noted for completeness.
- **The Swift base is multimodal** (image-text-to-text, 333-tensor vision tower); all candidate packs
  keep the vision tower in bf16 [20][24]. Harmless overhead for text-only serving; available if the
  owner later wants vision.
- **`davetha` may fill his empty Swift-IQ4R repo later** (he is the prolific Radiance quantizer the
  upstream docs cite for community IQ4R-V4 builds [28][17]) — worth a re-check if the owner prefers
  his lineage.

---

## Sources

1. HF API — `issac123321/qwen4-35b-a3b-swift-iq6r-mtp-radiance` (metadata, base_model, gated, siblings): https://huggingface.co/api/models/issac123321/qwen4-35b-a3b-swift-iq6r-mtp-radiance
2. HF tree API — same repo (file sizes, LFS oid, xetHash): https://huggingface.co/api/models/issac123321/qwen4-35b-a3b-swift-iq6r-mtp-radiance/tree/main
3. issac123321 README.md (raw): https://huggingface.co/issac123321/qwen4-35b-a3b-swift-iq6r-mtp-radiance/resolve/main/README.md
4. issac123321 convert-summary.txt (raw): https://huggingface.co/issac123321/qwen4-35b-a3b-swift-iq6r-mtp-radiance/resolve/main/convert-summary.txt
5. issac123321 qwen4-35b-a3b-iq6r-mtp.recipe (raw): https://huggingface.co/issac123321/qwen4-35b-a3b-swift-iq6r-mtp-radiance/resolve/main/qwen4-35b-a3b-iq6r-mtp.recipe
6. issac123321 config.json (raw): https://huggingface.co/issac123321/qwen4-35b-a3b-swift-iq6r-mtp-radiance/resolve/main/config.json
7. HF API — author listing `issac123321` (single model): https://huggingface.co/api/models?author=issac123321
8. HF API — `ukisai/Swift-Qwen4-35B-A3B` (base weights, publisher, gating): https://huggingface.co/api/models/ukisai/Swift-Qwen4-35B-A3B
9. HF API — `StillDeadcode/qwen4-35b-a3b-iqr-v4` (base = original Qwen + RadixArk Dflash2): https://huggingface.co/api/models/StillDeadcode/qwen4-35b-a3b-iqr-v4
10. HF API — `gostar77/qwen4-35b-a3b-iq6r-radiance` (base = original Qwen): https://huggingface.co/api/models/gostar77/qwen4-35b-a3b-iq6r-radiance
11. HF API — `rkcth/Qwen4-35B-A3B-Radiance-IQ4R-v4` (base = original Qwen): https://huggingface.co/api/models/rkcth/Qwen4-35B-A3B-Radiance-IQ4R-v4
12. HF search API — `search=swift-qwen4` (Swift landscape incl. abliterated variants): https://huggingface.co/api/models?search=swift-qwen4&limit=50
13. HF search API — `search=qwen4-35b-a3b-iq4r` (IQ4R landscape incl. the three Swift-IQ4R repos): https://huggingface.co/api/models?search=qwen4-35b-a3b-iq4r&limit=50
14. StillDeadcode iq4r-v4-df2 recipe (raw): https://huggingface.co/StillDeadcode/qwen4-35b-a3b-iqr-v4/resolve/main/recipes/qwen4-35b-a3b-iq4r-v4-df2.recipe
15. rkcth iq4r-v4 recipe (raw, incl. rad-convert invocation): https://huggingface.co/rkcth/Qwen4-35B-A3B-Radiance-IQ4R-v4/resolve/main/qwen4-35b-a3b-iq4r-v4.recipe
16. rkcth SHA256SUMS (raw): https://huggingface.co/rkcth/Qwen4-35B-A3B-Radiance-IQ4R-v4/resolve/main/SHA256SUMS
17. HF API + tree — `davetha/Swift-Qwen4-35B-A3B-Radiance-IQ4R-V4-DFlash2` (empty, usedStorage 0): https://huggingface.co/api/models/davetha/Swift-Qwen4-35B-A3B-Radiance-IQ4R-V4-DFlash2
18. HF API + tree — `djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R` (size, LFS oid, xetHash): https://huggingface.co/api/models/djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R
19. HF tree API — `dbstraffin/Swift-Qwen4-35B-A3B-Radiance` subdir `iq4r-v4` (both .rad sizes, LFS oids, xetHashes): https://huggingface.co/api/models/dbstraffin/Swift-Qwen4-35B-A3B-Radiance/tree/main/iq4r-v4
20. dbstraffin README.md (raw — provenance, calibration, KL, speed, requirements): https://huggingface.co/dbstraffin/Swift-Qwen4-35B-A3B-Radiance/resolve/main/README.md
21. dbstraffin serve yaml (raw): https://huggingface.co/dbstraffin/Swift-Qwen4-35B-A3B-Radiance/resolve/main/iq4r-v4/swift-qwen4-iq4r-v4-df2-tp1.radiance.yaml
22. dbstraffin base recipe (raw): https://huggingface.co/dbstraffin/Swift-Qwen4-35B-A3B-Radiance/resolve/main/iq4r-v4/swift-qwen4-iq4r-v4.recipe
23. dbstraffin protected overlay recipe (raw): https://huggingface.co/dbstraffin/Swift-Qwen4-35B-A3B-Radiance/resolve/main/iq4r-v4/swift-qwen4-iq4r-v4-protected.recipe
24. djeddyau README.md (raw): https://huggingface.co/djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R/resolve/main/README.md
25. djeddyau serve yaml (raw): https://huggingface.co/djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R/resolve/main/qwen4-swift2-iq4r.yaml
26. djeddyau recipe (raw): https://huggingface.co/djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R/resolve/main/swift-qwen4-iq4r-v4-bf16ple.recipe
27. djeddyau SHA256SUMS (raw): https://huggingface.co/djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R/resolve/main/SHA256SUMS
28. Radiance upstream `docs/QWEN4-35B.md` (Codeberg raw — conversion recipe, rad-convert, calibration, KL table, num-speculative-tokens): https://codeberg.org/StillDeadcode/radiance/raw/branch/main/docs/QWEN4-35B.md
29. Radiance changelog (web-search-fetched, radiance.stilldeadco.de/changelog — version floors 2.5.0/2.6.0/2.7.0/2.9.0): https://radiance.stilldeadco.de/changelog/
30. HF dataset API — `gostar77/qwen4-35b-a3b-hessians` (public base-model Grams): https://huggingface.co/api/datasets/gostar77/qwen4-35b-a3b-hessians
31. AMD Radeon PRO W7900 datasheet + product page (web-search-fetched — 48 GB GDDR6 ECC, RDNA3 gfx1100, 192 AI accelerators): https://www.amd.com/content/dam/amd/en/documents/products/graphics/workstation/radeon-pro-w7900-datasheet.pdf
32. Codeberg PR #807 (web-search-fetched — rkcth IQ8R/IQ4R-v4/IQ3R-v4 KL table, pre-built containers): https://codeberg.org/StillDeadcode/radiance/pulls/807
33. Codeberg PR #869 (web-search-fetched — libr3d hc_read/mtp_enter, Qwen4-35B-A3B IQ4R-V4 on RX 7900 XTX/gfx1100): https://codeberg.org/StillDeadcode/radiance/pulls/869
34. StillDeadcode/qwen4-35b-a3b-iqr-v4 README (web-search-fetched — IQ2R–IQ8R ladder size/VRAM/KL table): https://huggingface.co/StillDeadcode/qwen4-35b-a3b-iqr-v4

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-cf-255-feat-swift-qwen4-35b-in-radiance/RESEARCH.md]
commands_run: [HF API/tree/raw fetches (issac123321, ukisai, StillDeadcode, gostar77, rkcth, davetha, djeddyau, dbstraffin, gostar77-hessians) => pass, HF search API (swift-qwen4, qwen4-35b-a3b-iq4r) => pass, Codeberg raw docs/QWEN4-35B.md => pass, websearch (radiance changelog/docs, W7900 spec, Codeberg PRs) => pass, ls feature folder => pass]
deviations: none — research completed via the storm method (grounded multi-source retrieval, contradictions mapped, every claim cited); no storm-runs/ scaffolding written since the deliverable is the feature-folder RESEARCH.md per pipeline-role-research
friction: radiance.stilldeadco.de/docs/QWEN4-35B/ 404s (docs-site mirror) — resolved by fetching the authoritative Codeberg raw docs/QWEN4-35B.md instead; dbstraffin df2-recipe filename guess 404'd (actual names are swift-qwen4-iq4r-v4.recipe + qwen4-35b-a3b-df2.recipe) — resolved by fetching the correct base + protected recipes
open_questions: (1) MTP vs DFlash2 drafter for the served lane (best guess DFlash2, parity with q435); (2) will dbstraffin's 2.6.0-converted pack load on fleet 2.9.0 (best guess yes per issac123321 forward-compat, MUST boot-verify; fallback djeddyau 2.9.0-built); (3) new lane vs q435 retarget vs owner intent (best guess new lane, but 9.09 GiB disk headroom binds — owner call); (4) served-id + priority-ladder arithmetic (best guess new id, no-cheap-queue amendment); (5) gpu-node host RAM for the PLE table (best guess ~23 GiB compatible, verify); (6) trust/vetting of fresh 2026-12-12 community repos (best guess same model as existing fleet packs, owner vet)
next_suggested: coord adopts dbstraffin swift-qwen4-iq4r-v4-df2.rad (39.41 GiB, sha256 c05ad18b…) as the primary acquisition behind a mandatory radiance-2.9.0 load-verify gate (djeddyau 2.9.0-built pack as fallback), then agent-plan resolves the new-lane-vs-retarget + disk-face owner decisions and the served-id/priority-ladder arithmetic