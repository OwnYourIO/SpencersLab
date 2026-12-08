# RESEARCH — cf-161 rework (`cf-161-chore-update-radiance-1`): the flash-lane long-context sibling

Round 1 of this run, `agent-research`, 2026-11-30. Question: add `gpu-radiance-long-context`
serving `qwen3.8-flash-next-radiance-long-context` on kv **i4r** with context "512k (or whatever
ROPE to 2.0 gives us)".

**Evidence classes used throughout — every figure carries one:**
- **[M]** MEASURED — the live fn pod boot print / log (`EXPLORE.md` §"Live deploy receipts", probe
  2026-11-30 ~21:50Z, pod `gpu-radiance-6fc9dcff49-dgwmg`, radiance 2.4.1, i8, tp2 2×R9700).
- **[S#]** SOURCED — a line I read today (2026-11-30) at a pinned upstream ref; register at the bottom.
- **[A]** ARITHMETIC — my own multiplication of [M] and [S] figures; formula shown.
- **[I]** INFERRED — judgement the sources do not settle; always labelled.

### Relationship to run 0 (`.agents/plans/2026/2026-11-cf-161-chore-update-radiance/RESEARCH.md`)

**Extends, does not re-derive:** the 2.x conversion contract (one YAML config, `--config`, pre-2.0
flags refused), the KV dtype vocabulary `bf16|i8|i6r|i4r|fp8`, the pack-refusal table, and the
version lineage all stand as run 0 established them — cited here as **run0 §2/§3/§4**.
**Extends:** run 0 sized nothing (its own confidence on sizing was 2/10). This round lands the
dtype byte formula, the rope knob's exact grammar, and arithmetic anchored on the now-available [M]
boot prints.
**Partially contradicts** the tree's framing at `EXPLORE.md` §5 ("A context raise TODAY = a per-lane
`RADIANCE_MAX_MODEL_LEN` value change"): mechanically true, semantically incomplete — [S1] "A larger
`max-model-len` reserves a larger serving window; **it does not change the model's rotary
embedding**." Beyond 262144 a `max-model-len` bump alone serves garbage positions.

---

## TL;DR

1. **The knob exists and is per-model**: `models.<id>.rope-scaling`, one string, grammar
   `yarn:FACTOR[:ORIG]`, default `container` [S1][S2][S3]. It is NOT a key named `rope-scaling.type`
   / `yarn-factor`; it is a single colon-joined string.
2. **Factor 2 over 262144 = 524288 exactly** — the owner's "512k" and "ROPE 2.0" are the same
   number, twice stated by the docs and again in the engine's own boot line [S1]. The engine does
   **not** clamp or refuse an oversized `max-model-len`; it **warns** [S1].
3. **This exact pack family is on the validation list at factor 2** ("both Flash-Next variants … with
   retrieval at about 500K tokens"), the pack's native ctx is confirmed **262144** (card + boot), and
   **no published long-context variant exists** — the runtime key is the only available route [S1][S4].
4. **The owner's arithmetic question has an uncomfortable answer [M][A]:** measured pool is
   1,233,380 tokens/card. 8 sessions at 524288 demands 4,194,304 — at i4r (~4.12 KiB a token [A])
   that is ~16.5 GiB a card against a measured 9.52 GiB KV envelope. **M ≈ 4.2 at i4r/524288, versus
   the 4.7 already printed today at i8/262144 against an authored bar of 8.** A factor-2 lane makes
   the session ratio worse, not better.
5. Two live facts gate every host-RAM option: `RLIMIT_MEMLOCK is 8.00 MiB` — the 12.59 GiB pinned
   range already fails to lock [M] — and the indexer group is **dense-read and cannot stream** [S5].

---

## 1. Q1 — the serve-side RoPE/YaRN knob (the headline)

**It exists.** Per-model, one scalar string. Verbatim from the 2.4.1-pinned guide, `models.<id>:`
(per-model keys) table [S1] (GUIDE.md @ tag `v2.4.1`, read 2026-11-30):

> | `rope-scaling` | container | Runtime YaRN override: `yarn:FACTOR[:ORIG]` ([`docs/YARN.md`](YARN.md)) |

and the dedicated doc, YARN.md @ `v2.4.1`, §"Serving an existing container: `rope-scaling`" [S2] —
whose worked example is **this pack**:

> ```yaml
> models:
>   qwen3.8-next-flash:
>     model: /models/qwen3.8-next-flash-iqr-v4.rad
>     rope-scaling: yarn:2
>     max-model-len: 409600
> ```

Key facts, each quoted:

| Aspect | Fact | Class |
|---|---|---|
| Path | `models.<id>.rope-scaling` — a per-model entry key, NOT server-level, NOT a `memory:` scope | [S1] |
| Type | one string: `yarn:FACTOR[:ORIG]`; `none` turns a checkpoint's YaRN off; empty = keep container's | [S1][S2][S3] |
| Default | `container` (the container's own rotary metadata) | [S1] |
| What it rewrites | the *first* object the reader consults: for Qwen3.8 that is `text_config.rope_parameters` — [S2] "YaRN written under plain `rope_parameters` would never be read" | [S2][S3] |
| Companion values | sets `rope_type=yarn`, `factor`, `original_max_position_embeddings`; `ORIG` defaults to "the container's own trained length", so bare `yarn:2` is legal | [S2][S3] |
| Erasures | an existing `attention_factor` / `mscale` / `mscale_all_dim` is dropped so the magnitude is re-derived for the new factor | [S2][S3] |
| Drafter | "A drafter gets the same factor over its own trained length" | [S2] |
| Boot print | `rope: YaRN factor 2 over 262144 trained positions -- the rotary reaches 524288; --max-model-len 409600 (--rope-scaling)` | [S2] |

**Refusals that make a wrong value LOUD** (grammar is in `core/format/rope_override.h` @ `v2.4.1`,
`rope_spec_parse` / `rope_override_group` [S3]):
- `FACTOR` must be **> 1** and ≤ 1e6; `yarn:1` and `yarn:0.5` are parse failures; `ORIG` must be a
  positive integer with no trailing junk.
- A non-neutral rotary type already in the container is **refused by name**, with a message that names
  the key: `"the model's rotary is '<type>' (<key>); YaRN over it is not --rope-scaling's to decide"`.
  Only empty / `default` / `mrope` / `yarn` may be overridden [S3]. Our pack says `default` [S2] → accepted.
- Every other type (`llama3`, `longrope`, `dynamic`) and the `mscale*` keys are "refused by name at
  load" [S2]; a GGUF with non-neutral llama.cpp YaRN multipliers is refused on read [S2].
- "A `linear` or other explicit rotary type is refused, not stacked over" [S2]; "Axial rotary with
  YaRN is refused" (vision tower) [S2].
- No resolvable trained length → `"no trained length to scale from; give one: yarn:FACTOR:ORIG"` [S3].

**Beyond-native options the engine offers besides YaRN** (so the planner sees the whole menu, each
sourced): static YaRN baked at conversion via `rad-convert --set text_config.rope_parameters.*` +
`--max-ctx` [S2]; `kv-cache-dtype: i6r|i4r` "compress further for very long contexts" [S1];
`kv-resident` / `kv-host-tokens` host-authoritative KV streaming [S5]; prefill chunking via
`max-num-batched-tokens` [S1]; prefix caching + `checkpoint-interval` [S1]; per-sequence recurrent
state freed by lowering `max-num-seqs` [S1].

## 2. Q2 — what factor 2.0 yields, and what the engine validates

- **2.0 over 262144 → 524288.** [S2] twice: "A checkpoint trained at 262144 positions can request
  static YaRN explicitly for a 524288-token deployment" and "The factor convention is the config's,
  as vLLM and transformers read it: `factor` 2 over `original_max_position_embeddings` 262144
  **reaches 524288 positions**." The boot line repeats it [S2]. So the owner's "512k (or whatever
  ROPE 2.0 gives us)" is **one number: 524288** [S2]. Note the maintainer's own Flash-Next example
  serves **409600**, i.e. below the rotary ceiling [S2] — the doc offers no reason [I].
- **No clamp, no refusal — a warning.** [S2]: "It warns when `max-model-len` is past what the rotary
  covers, and, with no scaling, past the trained length." So the engine will happily serve
  `max-model-len: 999999` with YaRN and only warn; a mis-scaled lane is visible **only if someone
  reads the log** — which is exactly why the repo's receipt gate must grep the `rope:` line [I].
- **No companion key is required**: `ORIG` defaults to the container's trained length [S2][S3]. It
  becomes mandatory only if the trained length cannot be resolved [S3], and the *printed* line is the
  witness of what was resolved.
- **`--check` is available as a non-boot validator**: `radiance --config radiance.yaml --check`
  "validate[s] and print[s] resolved config" [S1]. Whether `--check` needs the cards is **not**
  documented [I] → open question U-4.

## 3. Q3 — legality/known-good for THIS pack, and its real native ctx

| Claim | Evidence | Class |
|---|---|---|
| Native ctx **262144**, served upstream at 200K | card: "Context | 262,144 tokens trained; served at 200K" [S4]; boot: `model: qwen4exp arch=qwen4exp quant=bf16 48 layers 262144 ctx` [M] | [S4]+[M] — the repo's PROVISIONAL marker at `values.yaml:1625-1647` can be resolved to CONFIRMED |
| Family **validated at exactly factor 2** | [S2] "Validated: the Qwen3.8-27B and Qwen3.6-35B-A3B containers and **both Flash-Next variants at factor 2, with retrieval at about 500K tokens**, and TP3 perplexity with `rope-scaling` within about ±1% of the unscaled model at factor 2." | [S2]; "both Flash-Next variants" = `qwen3.8-next-flash-iqr-v4` + `qwen3.8-next-flash-uncensored-iqr-v4`, the only two 2.x-served Flash-Next containers in the author roster [S6] — identification is **[I]** |
| Validation was **TP3**, ours is **tp2** | same line [S2] | [S2] + [M] |
| Doc's own hedge, must be quoted to the owner | [S2] "Whether the extension keeps useful accuracy must be measured on the model and workload"; "Check the startup capacity and real long requests; the configuration guarantees neither concurrency nor accuracy" | [S2] |
| **No published long-context / YaRN variant exists** | author roster fetched 2026-11-30 has no `*yarn*`/`*long*` `.rad`; the project's own bake example writes `qwen3.8-27b-iq8r-yarn2.rad`, i.e. a convention nobody has published under [S6] | [S6] |
| Re-baking YaRN into a container is **not available to us** | [S2] "A `.rad` is not a converter input, so keep the source checkpoints"; the pack card states the calibration corpus and Hessians "is not published" [S4] | [S2]+[S4] ⇒ the **runtime `rope-scaling` key is the only route**, and the doc sanctions it: "Use the key to try a factor… A deployment that settles on a factor can convert it in as above and drop the key" [S2] |
| Kernel support on OUR cards | [S2] `tests/ref_test.cpp` and `r4d_selftest` compare **libr4d** against double-precision YaRN "at positions up to 524287"; live boot shows our machine on libr4d — `2 device(s) [0:gfx1201 1:gfx1201]`, `kernel plugin 'libhalo'/'libr3d' … declines this machine` [M] | [S2]+[M]. Adjacent warning: a **gfx11/W7900** lane would run libr3d/libhalo, for which no YaRN kernel row is attested [S2] — [I] |

## 4. Q4 — KV cost at the target (MEASURED-anchored)

### 4.1 The measured baseline [M]

The 2.4.1 engine's own prints on the live i8/262144 lane:

```
I kv: the cache can grow to 9.52 GiB a card -- 1233380 tokens of context, 4.7 sessions at 262144,
      7.36 KiB a token at kv-cache-dtype i8
I kv: the pool backs 59% of the worst case (8 sequences all at 262144 tokens), 4.7 full-length
      sessions; a larger --host-pool-mib gives the cache more
VRAM/card: claimable 30.02 GiB | experts 17.30 GiB 64% | kv cache 9.52 GiB 36%
```

Two consistencies worth banking, because they validate the model the arithmetic uses [A]:
- `1,233,380 / 262,144 = 4.70` = the printed **4.7**, and `4.70/8 = 58.8%` = the printed **59%** — so
  the engine sizes the id space at `max-num-seqs × max-model-len` and backs what VRAM allows, exactly
  as [S5] §3.1 states (`kvstream_id_blocks: max_seqs x ceil(max_ctx / block_size)`).
- Docs' per-token rates for this exact family at tp2 [S5] §2: `kv_attn` (i8, 2 kv heads, head_dim
  256, 13 layers) **6.55 KiB**/token + `kv_qsa_bkey` (bf16, 1 head, head_dim 16) **0.83 KiB**/token =
  **7.38 KiB**, against the engine's printed **7.36 KiB** [M] — 0.3 % apart. This is the strongest
  cross-check in this document: **the printed per-token figure includes the bf16 indexer group.**
- One unreconciled ~10 %: `1,233,380 × 7.36 KiB = 8.66 GiB` vs the printed `9.52 GiB` envelope [A].
  The envelope therefore carries non-per-token overheads (maps, stage, block rounding) — **treat the
  printed TOKEN count (1,233,380) as the capacity authority, not the GiB ÷ per-token product** [I].

### 4.2 The i4r per-token figure — SOURCED-RATIO × MEASURED

The row formula is published once, in `abi/rad_kv_i4r.h` @ `v2.4.1` [S7]:

> "A token's row in one head of such a group is `head_dim * bits / 4 + 4` bytes (`rad_kv_row_elems`,
> `rad_kvr_row_bytes`): head_dim + 4 at i4r, 1.5 head_dim + 4 at i6r (**260 and 388 at 256**)"

and it holds at 8 bits too — `256 × 8/4 + 4 = 516` — which is exactly the number [S5] §3.9 states
verbatim ("512 bytes a token and head where **the int8 row is 516**"). One row covers **K and V plus
two f16 scales** [S7]. So the dtype ratio is not folklore, it is a sourced formula:

```
ratio(i4r → i8) = 260 / 516 = 0.5039                                   [S7]  SOURCED
dtype-sensitive part  = 7.36 KiB (M) − 0.83 KiB (S5, bf16 indexer)     = 6.53 KiB
i4r kv_attn           = 6.53 × 0.5039                                  = 3.29 KiB
i4r all-in per token  = 3.29 + 0.83 (indexer stays bf16 — assumption A1) = 4.12 KiB   [A]
naive (scale the whole print) = 7.36 × 0.5039                          = 3.71 KiB  [A, understates]
```

**Assumption A1** (flagged, checkable in one boot line): `kv-cache-dtype` does not change
`kv_qsa_bkey`, because [S5] §2 tabulates that group at **bf16** even in an i8 run. If the engine
actually rotates the indexer too, the all-in figure falls to ~3.7 KiB. The boot print names the dtype
per group → U-1.

Backed tokens scale inversely, holding the measured 9.52 GiB envelope fixed (its non-KV overheads
included in the per-token figure cancel out):

```
backed(i4r) = 1,233,380 × (7.36 / 4.12) ≈ 2,203,000 tokens a card     [M]×[S7] = [A]
                             (band 2.20M–2.36M depending on how overhead is held) [A]
```

### 4.3 Does it fit? The owner's actual question

`VRAM to back all` = `max-num-seqs × ctx × per-token`, per card [A]; `M` = backed-tokens ÷ ctx [A].

| config | tokens demanded | per-token | VRAM/card to back all | sessions (M) the measured envelope backs |
|---|---|---|---|---|
| i8 @ 262144, 8 seqs — **live today** | 2,097,152 | 7.36 KiB [M] | 14.7 GiB | **4.7 [M]** (bar authored at 8) |
| i8 @ 524288, 8 seqs | 4,194,304 | 7.36 KiB | 29.4 GiB | **2.35** [A] |
| **i4r @ 524288, 8 seqs — the ask** | 4,194,304 | 4.12 KiB [A] | **16.5 GiB** [A] | **≈ 4.2** [A] |
| i4r @ 262144, 8 seqs | 2,097,152 | 4.12 KiB [A] | 8.24 GiB [A] | ≈ 8.4 [A] |
| **one** session @ 524288, i4r | 524,288 | 4.12 KiB [A] | 2.06 GiB → fits, 22 % of envelope [A] | — |
| **one** session @ 524288, i8 | 524,288 | 7.36 KiB [M] | 3.68 GiB → fits, 39 % of envelope [A] | — |
| ctx that keeps M = 8 at i4r, 8 seqs | — | — | — | **≈ 275k** (2,203,000 ÷ 8) [A] |
| ctx that keeps M = 8 at i8, 8 seqs | — | — | — | **154k** (1,233,380 ÷ 8) [A] |

**Answers.** *One* session at 524288 fits comfortably in both dtypes — at i4r it costs ~2 GiB a card of
a 9.52 GiB envelope [A]. The lane's claimed **8** sessions at 524288 does **not** fit in VRAM at i4r
(16.5 GiB/card needed vs 9.52 available) and not at any dtype: at i8 it would need 29.4 GiB on a
32 GB card whose claimable VRAM is 30.02 GiB [M] before any expert weight [A].

**The 24576 MiB host-pool is the wrong ledger** [S5] §3.8: "**`host-pool-mib` sizes the experts' tier
and cannot make room**" — it is "Total pinned host RAM for tiered weights" [S1], not KV. KV only
touches host RAM through the *separate* streaming path below.

### 4.4 The streaming path (the only way a 512k lane could hold 8 sessions) — and its host bill

`qwen4exp_fp8` **is** a streaming-capable architecture: "`qwen4exp_fp8` and `glm5next` set it"
(`RadArchProbe::kv_stream_ok`) [S5] §4.5. Sourced per-retained-token costs, measured by upstream with
a one-byte E4M3 cache [S5] §3.9: **6.00 KiB host mirror + 0.83 KiB indexer + 0.50 KiB VRAM stage**,
mirror "kept per rank, each rank with its own maps" — their table shows 2.34 GiB/rank for
2 × 204,800 and **4.69 GiB a rank for four 204,800-token sequences** [S5].

```
i4r mirror/retained token ≈ 6.00 KiB × 260/512 = 3.05 KiB   [S5]+[S7] → [A]
8 × 524288 = 4,194,304 retained → 12.2 GiB per rank → 24.4 GiB host total (2 ranks)   [A]
kv-host-tokens floor = max-model-len + one step of max-num-batched-tokens
                     = 524288 + 2048 = 526,336  ("refused at startup" below that) [S5] → 1.53 GiB/rank [A]
```

Hard gates on that path, all sourced unless marked:
- **`RLIMIT_MEMLOCK is 8.00 MiB`** [M] — the mirror is `RAD_MEM_HOST_MAPPED` (pinned) [S5]; today the
  engine already reports "the pinned range … (12.59 GiB) could not be locked against swap
  (mlock2: Cannot allocate memory) … Docker: `--ulimit memlock=-1`" [M]. A stream-based lane inherits
  this unresolved; without pinned RAM the streaming premise is void [I].
- **The indexer cannot stream**: "the **dense-read floor**: a group read over its whole history every
  step … cannot stream, and while a sibling streams its carve is the sibling's id space … **both
  groups run out at the same token count**" [S5] §3.1. So VRAM still owes `N × 0.83 KiB`/rank:
  N = 4,194,304 → **3.3 GiB/card**; N = 526,336 → 0.42 GiB/card [A].
- Ring floors: `kv-resident` is never below 32,768 tokens ("Below about 24,576 tokens the misses cost
  more than the VRAM the ring frees"); "A context under 32,768 tokens cannot stream" [S5] §3.9.
- The prefix cache's host tier is **turned off** when a group streams [S5] §3.8 — which frees the
  4.00 GiB Wilde tier that is today printing "host tier … is full" under real traffic [M].
- Pinned-RAM ceiling: "the `amdgpu` driver limits total pinned memory to roughly
  `RAM - RAM/64 - 1.5 GiB`" [S1]; node allocatable memory is 150,805,900Ki ≈ 143.8 GiB [M],
  container limit 110 Gi (`values.yaml:1713-1720`) — 24.4 GiB mirror + 24 GiB expert pool + arenas +
  `host-headroom-mib` 4096 [S1] lands inside the cap but on top of the owner's cf-160 Q9 ledger [I].
- Prefill cost, not memory: the stage copy is "0.6 GiB a pass at 16k and **45 GiB at 160k**" [S5] ⇒
  ~145 GiB per prefill pass at 512k [A]; its wall-clock cost is **unmeasurable from docs** (link rate
  unpublished) [I].
- Decode: the sparse attention "reads about 13 MiB of `kv_attn` whatever the history" [S5], **but**
  "the indexer is different: `qsa_score` reads every complete block of `kv_qsa_bkey` each step
  (208 MiB at 262K)" [S5] ⇒ **416 MiB/row/step at 524288**, and 8 long rows would be ~3.3 GiB of
  indexer reads a step [A]. **This is the dominant new cost of a 512k lane and it is per decode step,
  not per request** — a token/s collapse at concurrency is plausible [I].

### 4.5 The M-bar consequence (quantified, no fix proposed)

`M` falls with context and rises only with dtype/VRAM/host-streaming: measured **4.7** today at
i8/262144 against the authored bar **8** [M]; **≈4.2** at i4r/524288 [A]; **≈2.35** at i8/524288 [A].
Only i4r near 262144 clears 8 (≈8.4) [A]. The docs' own long-context advice is explicitly *not* rope:
"Capacity is bought with `max-num-seqs`, **inside the trained window**, so no rope change is needed"
[S5] §3.9. So a factor-2 lane knowingly ships **below** the existing bar unless the owner moves the
bar, the sequence count, or the dtype story [I].

## 5. Q5 — interaction with the conversion law (does the 2.x YAML shape change?)

- **Shape: one extra scalar under `models.<id>:`.** `server:` and `memory:` scopes are untouched; the
  `models.<id>:` table is where the key lives [S1]. The rendered block stays
  `server:` / `memory:` / `models.<served-id>:` — the new line is
  `rope-scaling: "yarn:2"` inside the entry. (The doc writes it unquoted — `yarn:2` is a valid YAML
  plain scalar; quoting is belt-and-braces [I].)
- **Boot is loud, in three places** — good for the repo's posture: the STARTUP REPORT echoes every
  option with its config scope (pattern witnessed [M]: `--max-model-len 262144
  [models…max-model-len]`), so a YaRN lane echoes `--rope-scaling yarn:2 [models…rope-scaling]`; the
  dedicated rotary line names factor, trained positions, the reached ceiling and the served
  `--max-model-len` [S2]; and the past-the-rotary / past-trained conditions **warn** [S2]. But
  `150 options at their default` [M] means absence is silent — the gate must assert the `rope:` line
  positively, not its absence [I].
- **A wrong value is refused at load**, naming the key/rotary type [S3] — a boot-time refusal, not a
  silent fallback, matching the repo's LOUD requirement.
- **Fingerprint coupling (new, easy to miss)**: `rope_identity()` in [S3] folds every `rope`/`rotary`
  key into the identity that fingerprints **persisted prefix stores**, "since the same container with
  YaRN has identical names and shapes but cached keys would be at the wrong angles". And [S2]: "With
  YaRN, `scale` must be 1 … Without them an op is declared as for an unscaled rotary, **so op
  identities and tune keys do not change**" — i.e. **with** YaRN they do, and "Rebuild the bundled
  plugins together, because their shared op schemas must match" (the shipped image builds them as
  one; a source build must not mix) [S2]. Practical repo checks [I]: the lane must not share a
  `memory.disk-tier` prefix store or a `$RADIANCE_HOME/tune/<machine>.tune` file with the un-scaled
  fn lane (tune file is per machine, keyed by op identity [S8]).
- **Repo-side companions, not engine companions** [I, from `EXPLORE.md` §2/§5]: a new opts arm in the
  FORM (`charts/radiance/values.yaml` opts list), a per-lane `RADIANCE_ROPE_SCALING` env, the
  fleet-uniform `EXPECTED_SERVED = 262144` in `receipt_gate.py:78` (a different-context lane collides
  with the fleet gate), `limit.context` on the catalog trio (D27-protected), and the seqs-digit
  guardrail: the `_SEQS_*_RE` regexes read only seqs-key shapes, so a `yarn:2` digit should be inert —
  **verify, don't assume** [I].
- **No engine-side companion key.** Beyond `max-model-len` and `rope-scaling`, YaRN needs nothing:
  `ORIG` defaults, `attention_factor` is derived, the drafter inherits the factor [S2][S3].

## 6. Contradictions and how to weigh them

1. **"Cannot make room" vs "a larger `--host-pool-mib` gives the cache more".** [S5] §3.8 says the
   expert tier "cannot make room" (for the host *mirror*); the live boot hint says "a larger
   `--host-pool-mib` gives the cache more" [M]. Both read correctly at different scopes [I]: a bigger
   pinned expert tier evicts cold experts from VRAM, and that freed VRAM grows the KV pool — while it
   buys *nothing* for the host mirror, which competes with the same pinned-RAM budget. Weight: the
   boot hint is the operative one for growing M today; [S5] is the operative one for a streamed lane.
2. **Docs' 6.55 KiB vs the engine's 7.36 KiB a token** — not a conflict once [S5] §2's two groups are
   summed (7.38 KiB ≈ 7.36 KiB). Weight: use 7.36 [M] for i8 totals, and never mix it with a per-group
   figure without adding the indexer back.
3. **GiB × tokens vs per-token** (§4.1) — ~10 % unexplained. Weight: trust the token count.
4. **`max-model-len` as "the context knob"** — the GUIDE lists `max-model-len` with default "model
   max" and no rotary caveat [S1]; only YARN.md states that it does not change the rotary [S2].
   Weight: YARN.md is the specific doc; the tree's "context raise = MAX_MODEL_LEN change" reading is
   correct only inside the trained window.
5. **Which Flash-Next containers are "validated"** — the doc names none, I identify two [S2][S6] [I].
6. **Doc cross-ref rot**: [S5] points at "GUIDE.md §4.4.1" for the operator's view of streaming; the
   2.4.1 GUIDE has no §4.4 (its §4 is the HTTP API) [S1]. Cosmetic, but it warns against trusting a
   cross-reference over the pinned file [I].

## 7. Implications for the plan (what the planner should decide differently)

1. **The knob is real and cheap**: one per-model string, `rope-scaling: "yarn:2"`, plus
   `max-model-len: 524288` on the new lane's entry — no new top-level scope, no pack change, no
   re-conversion [S1][S2][S3].
2. **"512k" and "ROPE 2.0" are the same target: 524288** [S2]. The plan needs no owner guess here.
   (Upstream's own example serves 409600 with factor 2 — a legitimate, more conservative third
   option [S2].)
3. **dtype and context are one coupled decision, priced by [M]:** at i4r the lane holds **1** long
   session with room to spare and **≈4.2** at 8 slots. Any plan that renders `max-num-seqs: 8` +
   `max-model-len: 524288` will print M ≈ 4.2 and the receipt gate will say so — that is the designed
   loud outcome, and the bar/geometry choice is the owner's, not the implementer's [M][A].
4. **Do not price KV against `host-pool-mib` 24576** — that pool is experts [S5]; KV is VRAM unless
   `kv-resident`/`kv-host-tokens` is deliberately turned on, whose host bill is 3.05 KiB/retained
   token/rank at i4r [A] and whose pinned-RAM precondition is **already failing on this pod** [M].
5. **The gate must grep the `rope:` line and the `pool backs` line per lane**, and the fleet-uniform
   262144 expectations (`receipt_gate.py:78`, catalog `limit.context`) must be made per-lane before a
   524288 lane can render green — that is a real test-surface change, not a comment change [I].
6. **Sequence-count-first framing**: [S5] §3.9's own recipe for capacity is `max-num-seqs` inside the
   trained window; a 512k lane is a *different product* (fewer, much longer sessions), and the
   catalog/peers priority story should say so rather than pretending uniformity [I].
7. **Keep the pack byte-identical.** `qwen3.8-next-flash-iqr-v4.rad` (121,678,372,864 B, lfs
   `25aff8c9…`) serves both lanes; YaRN is a load-time metadata rewrite [S2][S3], so the sibling needs
   **no new pack ledger, no new fetch, no new byte pin** — a material simplification versus run 0's
   pack-swap class of risk [I].

## 8. Open questions (only the boot print or the owner can settle these)

- **U-1 [boot]** Does `kv-cache-dtype: i4r` apply to the `kv_qsa_bkey` indexer group too, or does it
  stay bf16 as [S5] §2 tabulates? This is assumption A1: 4.12 vs 3.71 KiB a token (±10 % on every
  capacity figure in §4.3). The boot's per-group KV report answers it.
- **U-2 [boot]** Does the pack's bundled **MTP** drafter get the YaRN factor? [S2] documents the
  override for "a drafter (DFlash2, DSpark)" and says the drafter gets the same factor, while
  [S5] §6.4 says the MTP head binds the same `kv_attn` group and leaves drafter residency "open".
  The rotary line(s) in the boot print settle it.
- **U-3 [boot]** Exact `max-model-len` behaviour at the ceiling: is 524288 exactly covered (no
  warning) and is any `rope:`/`kv:` warning fatal-or-not in practice? [S2] says warn-only; the pod
  log is the receipt.
- **U-4 [owner/boot]** Does `radiance --config X --check` run without the cards (CI leg) or is
  validation boot-only? Docs say "validate and print resolved config" without stating device needs [S1].
- **U-5 [owner]** The M bar: measured 4.7 < authored 8 **today**, and a factor-2 lane prints ≈4.2.
  Re-price the bar, or accept a long-context lane whose declared purpose is depth not breadth?
- **U-6 [owner]** Target figure: 524288 (factor 2 at the rotary ceiling) or upstream's own 409600
  example [S2]? Only the owner's "or whatever ROPE 2.0 gives us" can be read as 524288 — the docs
  support both.
- **U-7 [owner]** memlock: the pod sets no `memlock` limit and the engine prints `RLIMIT_MEMLOCK is
  8.00 MiB` with a 12.59 GiB range staying swappable [M]. Every host-tier option (experts today, a
  KV mirror under streaming) is degraded until that is a decided, owned change [I].
- **U-8 [owner]** Concurrency×indexer at 512k (0.83 KiB/token dense-read ⇒ 416 MiB/row/step): accept
  the measured throughput hit only after a real long-ctx load, as [S2] itself demands?

## Sources (all read 2026-11-30; refs pinned to tag `v2.4.1` unless marked)

- [S1] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.4.1/docs/GUIDE.md — GUIDE @ v2.4.1:
  `--config`/`--check`; `models.<id>:` key table incl. the `rope-scaling | container | Runtime YaRN
  override: yarn:FACTOR[:ORIG]` row; `kv-cache-dtype` list and "i6r and i4r … for very long contexts";
  `host-pool-mib` = "Total pinned host RAM for tiered weights (split evenly across ranks)";
  `memory.host-headroom-mib` 4096; pinned-memory `RAM - RAM/64 - 1.5 GiB` driver limit; OOM
  troubleshooting list; `max-num-seqs` default 32 + hybrid-model note; libr4d=gfx12 / libhalo,libr3d=gfx11.
- [S2] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.4.1/docs/YARN.md — static YaRN: the
  factor convention (`factor 2` over `262144` reaches `524288`), the validation sentence (both
  Flash-Next variants at factor 2, retrieval ~500K, TP3 perplexity ±1 %), the metadata key table,
  the refusals, the `rad-convert` bake recipe and `--max-ctx` caveat, the `rope-scaling` serving
  example (`qwen3.8-next-flash-iqr-v4.rad`, `yarn:2`, 409600), the startup `rope:` log line, the
  warn-only behaviour, the kernel/op contract and libr4d test contract. (Byte-identical at
  `raw/tag/v2.3.0/docs/YARN.md`, fetched same day; the path's last recorded touch is the 2.1.0 commit
  `2a2b75637`, 2026-11-15, per the Codeberg commits API with `path=docs/YARN.md` — so the feature is
  present in every 2.x.)
- [S3] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.4.1/core/format/rope_override.h — the
  parser (`yarn:FACTOR[:ORIG]`, FACTOR > 1 ≤ 1e6, ORIG > 0, `none`), the reader's home search order,
  the refusal messages, the stale-key erasure list, and `rope_identity()`'s prefix-store fingerprint.
- [S4] https://huggingface.co/StillDeadcode/qwen3.8-next-flash-iqr-v4/raw/main/README.md — pack card:
  113.32 GiB file; "**Context | 262,144 tokens trained; served at 200K**"; the serve block
  (`tp: 2`, `tp-wire: wht6`, `max-num-seqs: 8`, `max-model-len: 200000`, `placement: expert_tiered`,
  `host-pool-mib: 12288`, `kv-cache-dtype: i8`, `prefix-cache-mib: 4096`, `num-speculative-tokens: 3`,
  `max-num-batched-tokens: 2048`); "the host needs about 32 GB of free RAM"; measured decode figures;
  the recipe and the note that the calibration corpus and Hessians are not published; speculator =
  MTP head (depth 3).
- [S5] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.4.1/docs/KV-STREAMING.md — §2 the
  per-token table for `arch/qwen4exp_fp8` at tp2 (i8 `kv_attn` 2 kv heads head_dim 256 13 layers =
  6.55 KiB/token, 1.67 GiB at 262144; `kv_qsa_bkey` bf16 = 0.83 KiB/token, 208 MiB at 262K; sparse
  13 MiB/step; indexer dense-read); §3.1 the id-space formula and the "32 × 409,600 … 13.1M tokens,
  about 335 GiB of mirror over four ranks" figure, the `kv-host-tokens` refusal floor and the
  dense-read floor; §3.8 the host gate and "host-pool-mib … cannot make room", prefix-cache host tier
  off under streaming; §3.9 ring floors, "Per retained token: 6.00 KiB of mirror … 0.83 KiB of indexer
  and 0.50 KiB of stage", "Capacity is bought with `max-num-seqs`, inside the trained window, so no
  rope change is needed", the 2/4 × 204,800 streamed table (4.69 GiB/rank), stage volume 45 GiB/pass
  at 160k; §4.5 `qwen4exp_fp8` sets `kv_stream_ok`; §6.4 the MTP head binds `kv_attn`.
- [S6] https://huggingface.co/api/models?author=StillDeadcode&limit=100 — author roster (40 models)
  2026-11-30: two 2.x-served Flash-Next containers (`qwen3.8-next-flash-iqr-v4` created 2026-11-13;
  `qwen3.8-next-flash-uncensored-iqr-v4` 2026-11-16, same `qwen4exp-iqr-v4.recipe`); **no** yarn/
  long-context `.rad` published by the author.
- [S7] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.4.1/abi/rad_kv_i4r.h — the i4r/i6r row
  formula `head_dim * bits / 4 + 4` ("260 and 388 at 256"), one row = K + V + two f16 scales, the
  Walsh–Hadamard rotation and per-head scale search, `RAD_KV_I4R_ROTATE` as a test-only switch.
- [S8] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.4.1/docs/TOOLS.md — `rad-info --meta`
  (verify rope keys after a bake), `rad-convert --max-ctx/--kv-cache-dtype`, `rad-tune` writing
  `$RADIANCE_HOME/tune/<machine>.tune`, `rad-yaml`, `rad-kbench`/`rad-schemas`.
- [S9] https://codeberg.org/api/v1/repos/StillDeadcode/radiance/git/trees/v2.4.1?recursive=true —
  tag tree (1,000 paths): confirms `docs/YARN.md`, `abi/rad_yarn.h`, `abi/rad_kv_i4r.h`,
  `core/format/rope_override.h`, `core/kvstream/*`, `deploy/compose/tp{1,2,4}.radiance.yaml` exist at
  the pinned ref.
- [M] `.agents/plans/2026/2026-11-cf-161-chore-update-radiance-1/EXPLORE.md` §"Live deploy receipts
  (2026-11-30)" — the fn pod's boot print and log lines quoted throughout.
- run0 `.agents/plans/2026/2026-11-cf-161-chore-update-radiance/RESEARCH.md` — the 2.4.1 conversion
  contract, dtype vocabulary, pack refusals (cited, not re-derived).

## Confidence per finding (peer review)

| Finding | Class | Confidence | Weakest point / what would raise it |
|---|---|---|---|
| `rope-scaling` key path, type, per-model scope | SOURCED | 9/10 | Three independent tag-pinned artefacts (guide table, dedicated doc, header source). Boot echo closes it. |
| factor 2 ⇒ 524288; warn-only, no clamp | SOURCED | 8/10 | Stated twice + boot line; not observed here. U-3. |
| This pack family is YaRN-validated at factor 2 | SOURCED (identification INFERRED) | 8/10 | One sentence; "both Flash-Next variants" not enumerated; validation was TP3 not TP2. |
| Native ctx = 262144 | SOURCED + MEASURED | 9/10 | Card + engine print agree. |
| No published long-ctx variant; re-bake unavailable | SOURCED | 8/10 | Roster snapshot is a point-in-time absence argument. |
| i4r/i8 byte ratio = 260/516 = 0.504 | SOURCED | 9/10 | Formula + the doc's own 516 + the measured 7.36 ≈ 6.55+0.83 triangulation. |
| i4r ≈ 4.12 KiB a token a card | MEASURED × SOURCED-RATIO | 6/10 | Rests on A1 (indexer stays bf16) and on tp2 head split. U-1. |
| Backed tokens ≈ 2.20 M at i4r; M ≈ 4.2 at 524288 | ARITHMETIC on MEASURED | 7/10 | Envelope held fixed; ~10 % overhead unexplained; dtype may also change non-KV sizing. |
| 8 × 524288 does not fit VRAM at i4r | ARITHMETIC | 8/10 | 16.5 GiB needed vs 9.52 measured — margin is too wide for the error bands. |
| host-pool is experts, not KV | SOURCED | 9/10 | Two doc statements; the boot hint is about VRAM freed, see §6.1. |
| Streaming host bill ≈ 3.05 KiB/retained token/rank at i4r | SOURCED (E4M3) × ratio | 5/10 | Upstream measured E4M3, not i4r; memlock failure makes it moot until U-7. |
| Indexer dense-read doubles at 512k (416 MiB/row/step) | SOURCED rate × ARITHMETIC | 5/10 | Per-row vs per-step attribution is my reading of [S5] §2. |
| YaRN kernels present for our cards (libr4d/gfx1201) | SOURCED + MEASURED | 7/10 | `r4d_selftest`/`ref_test` rows attest libr4d YaRN; live boot shows libr4d in use. No observed YaRN boot here. |
| Plugin/prefix/tune fingerprint coupling needs per-lane isolation | SOURCED → INFERRED | 5/10 | `rope_identity()` is documented; how the shipped image scopes its files is not. |
| "512k" == factor 2.0 target, so no owner guess needed | SOURCED | 9/10 | Arithmetic identity from the doc's own convention. |

---

# Round 2: memlock & CAP_IPC_LOCK (2026-11-30)

Owner-ordered round (`agent-research`, same session, 2026-11-30, later than everything above).
Question: with the chart's `IPC_LOCK` already on the pod **and verified present in the live pod
spec**, is `RLIMIT_MEMLOCK is 8.00 MiB` + the "(mlock2: Cannot allocate memory)" pin print evidence
of real degradation, of nothing, or of something else — and what is the correct expression path?

**Method note (read this before trusting a citation):** this round worked from **local archives of
the exact pinned versions**, not from memory — `radiance` v2.4.1 (tag tarball, tree sha
`8942c19bb…`), `containerd` **v2.3.4** (the node reports `2.3.4-k3s1.36`), `runc` v1.4.0, and the
Linux kernel at **tag `v7.3`** (the node reports `7.3.0-1-default`) plus `master` (which today reads
`VERSION=7 PATCHLEVEL=4 SUBLEVEL=0 EXTRAVERSION=-rc5`). Every quote below is text I read today in
one of those. Evidence classes as in round 1: **[M]** measured live print, **[K]** kernel/man-page
primary, **[C]** container-runtime source/issue, **[E]** radiance engine source at the pinned tag,
**[A]** my arithmetic, **[I]** inference.

## R2.0 TL;DR (round 2)

1. **The kernel rule is unambiguous and unchanged in the node's own release**: `CAP_IPC_LOCK`
   exempts the holder from `RLIMIT_MEMLOCK` — "Since Linux 2.6.9, no limits are placed on the amount
   of memory that a privileged process can lock" [K1]; `mm/mlock.c` at **tag v7.3** still reads
   `if ((locked <= lock_limit) || capable(CAP_IPC_LOCK))` [K3]. **No kernel ever landed the
   opposite** (the 2023 cgroup-pins series that would have removed the bypass for the cgroup limit is
   not in `mm/Kconfig`/`init/Kconfig` at v7.3 or master) [K4].
2. **The pin print is NOT cosmetic** — it is gated on a real `mlock2()` failure, not on a small
   `getrlimit()` [E1]. The swap-lock genuinely did not happen.
3. **But the rlimit clause in that sentence is the engine's guess, not a verified cause**: the
   failing site appends ", RLIMIT_MEMLOCK is …" whenever `rlim_cur` is finite **without consulting
   `CapEff`** — while a *different* engine function (`lockable_room`) does exactly that check
   (`(caps >> 14) & 1`) [E1][E7]. This is the asymmetry the planner was right to distrust.
4. **The kernel-side logic nevertheless convicts the rlimit**: at v7.3 that `ENOMEM` is reachable
   almost only on the `!capable(CAP_IPC_LOCK)` path — a populate failure is remapped to `EAGAIN`
   (`-ENOMEM → -EAGAIN` in `__mlock_posix_error_return`) [K3]. "Cannot allocate memory" is the
   limit-refusal errno, so **the effective capability is very probably absent in the serve process.**
5. **And there is a sourced mechanism that explains why**: the CRI deliberately clears the ambient
   set — containerd v2.3.4: *"Clear all ambient capabilities. The implication of non-root + caps is
   not clearly defined in Kubernetes. See kubernetes#56374"* [C1] — and the lane runs
   `runAsUser: 65532`; `capabilities(7)`: *"if a process with nonzero user IDs performs an
   execve(2) then any capabilities that are present in its permitted and effective sets will be
   cleared"* [K7]. **The pod's `IPC_LOCK` is real at the spec level and inert for the exec'd
   process.** (Root containers keep it; the same section of the man page says why.)
6. **Kubernetes offers no per-pod expression of this, and the lab's prior note is right about that**
   — no PodSpec field (every ulimit issue closed; #56374 open since 2017) [C5]; containerd v2.3.4
   has **no `default_ulimits` at all** and in fact *strips* spec rlimits ("Remove default rlimits",
   cri#515) so containers **inherit k3s.service's** [C1]; k3s's own unit sets NOFILE/NPROC/CORE and
   **not** MEMLOCK [C3] → the systemd default 8 MiB reaches the pod. Only the node lane fixes it,
   and `systemctl restart k3s` rolls every pod on node `gpu`.
7. **For the long-context lane this is a residency-quality problem, not a boot blocker**: the KV
   mirror's admission check passes `mlocks = false`, so the rlimit never gates it [E8]; the engine
   continues after a refused swap-lock ("the range is used all the same") [E2]; the cost is that
   ~12 GiB/rank of pinned pools (and, on a streamed lane, the mirror) stay swappable, and "a
   reclaimed page makes the driver evict and restore every queue of the process" [E2].

## R2.1 Q1 — kernel semantics, versioned

**The rule (current man-pages, 6.19, page dated 2026-09-09, fetched 2026-11-30)** [K1]:

> ENOMEM (Linux 2.6.9 and later) the caller had a nonzero RLIMIT_MEMLOCK soft resource limit, but
> tried to lock more memory than the limit permitted. **This limit is not enforced if the process is
> privileged (CAP_IPC_LOCK).**

> Since Linux 2.6.8 and earlier, a process must be privileged (CAP_IPC_LOCK) in order to lock memory
> and the RLIMIT_MEMLOCK soft resource limit defines a limit on how much memory the process may lock.
> Since Linux 2.6.9, **no limits are placed on the amount of memory that a privileged process can
> lock** and the RLIMIT_MEMLOCK soft resource limit instead defines a limit on how much memory an
> unprivileged process may lock.

`setrlimit(2)` [K2] scopes the limit itself: "the maximum number of bytes of memory that may be
locked into RAM … affects `mlock(2)`, `mlockall(2)`, and the `mmap(2)` MAP_LOCKED operation" — and
`capabilities(7)` [K7] scopes the capability: "CAP_IPC_LOCK • Lock memory (`mlock(2)`, `mlockall(2)`,
`mmap(2)`, `shmctl(2)`); • Allocate memory using huge pages".

**The code in the release this node runs** — `mm/mlock.c` at tag **`v7.3`** [K3], `do_mlock()`:

```c
	int error = -ENOMEM;
	if (!can_do_mlock())                    /* rlimit != 0 || capable(CAP_IPC_LOCK) */
		return -EPERM;
	lock_limit = rlimit(RLIMIT_MEMLOCK); …
	locked += current->mm->locked_vm;
	if ((locked > lock_limit) && (!capable(CAP_IPC_LOCK)))
		locked -= count_mm_mlocked_page_nr(current->mm, start, len);
	/* check against resource limits */
	if ((locked <= lock_limit) || capable(CAP_IPC_LOCK))
		error = apply_vma_lock_flags(start, len, flags);
	…
	error = __mm_populate(start, len, 0);
	if (error)
		return __mlock_posix_error_return(error);
```
and `mlock2()` at the same tag is exactly `do_mlock` with `VMA_LOCKONFAULT_BIT`; `can_do_mlock()`
returns true when `rlimit(RLIMIT_MEMLOCK) != 0` **or** `capable(CAP_IPC_LOCK)`. Identical text at
`master` (7.4.0-rc5). Charging is **per-mm** (`mm->locked_vm`), not per-UID, on this path.

**Did any version change the rule? No.** What changed is everything *around* it, and it is worth
listing because two of the changes land on this exact kernel:

| Change | Status at v7.3 | Source |
|---|---|---|
| 2.6.9: cap exempts holder from `RLIMIT_MEMLOCK` | in force | [K1][K3] |
| 5.18-line `user_shm_lock()` ucounts fix | still `… && !capable(CAP_IPC_LOCK)` | commit e97824ff663c (2022-03) [K4] |
| 2023 "mm: Introduce a cgroup to limit the amount of locked and pinned memory" (Popple) — would have enforced a cgroup cap **even for cap holders** ("having CAP_IPC_LOCK usually bypasses the rlimit, but this bypass is not allowed for the cgroup") | **NOT MERGED** — no `CGROUP_PINS` in `mm/Kconfig` or `init/Kconfig` at v7.3 or master | [K4] |
| io_uring rings: charged to `RLIMIT_MEMLOCK` ≤ 5.11 → **exempt** 5.12 (`26bfa89e25f4`) → charged again 6.14 (`8078486e1d53`/`81a4058e0cd0`) → **exempt again** by `b59cabf9b4ac` "io_uring: do not charge the SQ/CQ rings to RLIMIT_MEMLOCK" (2026-10-06; stable backport in `releases/6.18.58/`) | **exempt**: v7.3 `io_uring/io_uring.c` carries "ring memory is not charged to RLIMIT_MEMLOCK, hence no user" | [K5] |
| perf's `perf_event_mlock_kb × CPUs` gift used to pollute the shared per-UID `user->locked_vm` "after which every other user of the field fails unconditionally"; separated into `user->perf_mlock` by `78436f3882fb` (2026-10-03) | **fixed**: v7.3 `include/linux/sched/user.h` has both `locked_vm /* pinned pages charged to RLIMIT_MEMLOCK */` and `perf_mlock` | [K6] |

That io_uring commit message is also the cleanest primary statement of the default this ticket keeps
circling: *"a user **without CAP_IPC_LOCK** gets ENOMEM from io_uring_setup() when their rings exceed
the limit, **which is 8 MiB by default**"* [K5].

**Where this still needs an owner-side read** [I]: mainline 7.3 is what the version string names, and
`<version>-<release>-<flavour>` with a `-1-default` tail is the openSUSE (Tumbleweed/Leap) kernel
naming shape — i.e. a distribution build of mainline 7.3.0. Whether that build carries any
non-mainline `mm/mlock.c` patch cannot be read from here (no exec at any agent tier); the read is
`rpm -qf /boot/vmlinuz-$(uname -r)` + `zcat /proc/config.gz | grep -E 'CGROUP_PINS|MEMCG'`, and the
behaviour itself is settled more cheaply by the A/B probe in R2.4 than by reading the changelog.

## R2.2 Q2 — what the engine actually prints, at tag v2.4.1

The line the pod printed comes from **`core/device/aql.cpp:4527-4543`** [E1]:

```c
/* mlock2(MLOCK_ONFAULT) on a pinned range, so the kernel neither swaps nor migrates its pages
 * (lock_to_pool mirrors them through HMM without pinning, and a reclaimed page makes the driver
 * evict and restore every queue of the process). A refusal is the memlock limit, the same for
 * every range, so it is warned once with the limit and how to raise it; the range is used all
 * the same. */
static void lock_against_swap(void* p, int64_t len, const char* what) {
    if (::mlock2(p, (size_t)len, MLOCK_ONFAULT) == 0) return;
    static std::atomic<bool> said{false};
    if (said.exchange(true)) return;
    const int e = errno;
    struct rlimit rl{};
    const bool lim = ::getrlimit(RLIMIT_MEMLOCK, &rl) == 0 && rl.rlim_cur != RLIM_INFINITY;
    RAD_WARN("device: %s %p (%s) could not be locked against swap (mlock2: %s)%s; pinned ranges "
             "past the limit stay swappable, and this is not repeated for them. Docker: "
             "--ulimit memlock=-1; systemd: LimitMEMLOCK=infinity", what, p, humanb(len).c_str(),
             std::strerror(e),
             lim ? fmt(", RLIMIT_MEMLOCK is %s", humanb((int64_t)rl.rlim_cur).c_str()).c_str() : "");
}
```

Answers to the three sub-questions, each closed by that text:

* **Cosmetic or real?** Real. The function returns early when `mlock2()` succeeds; the message is
  only reachable on a failure, and `strerror(e)` is that call's `errno`. It is **not** a
  "getrlimit reads small, print anyway" warning.
* **What does the check actually test?** The syscall's return code — nothing else. It does **not**
  read back `VmLck`, and — the part that matters here — **it does not look at `CapEff`**: the
  ", RLIMIT_MEMLOCK is …" clause is appended whenever the soft limit is finite, whatever the cause of
  the refusal. The comment even pre-decides the cause ("A refusal is the memlock limit").
* **Does the engine know better elsewhere?** Yes, in a different function.
  `lockable_room()` (`core/engine_bringup.cpp:316-337`) reads `/proc/self/status` for **`VmLck` and
  `CapEff`** and only blames the limit when the cap is missing [E7]:
  ```c
  if (mlocks && !((caps >> 14) & 1) && ::getrlimit(RLIMIT_MEMLOCK, &rl) == 0 && …
  ```
  (bit 14 = `CAP_IPC_LOCK`), and `core/engine_hostmem.h:33-37` states the law the engine itself
  believes [E6]: *"for an mlock()ed copy (`mlocks`), RLIMIT_MEMLOCK **unless the process has
  CAP_IPC_LOCK**. Pinned memory a card reads is a driver userptr mapping, which RLIMIT_MEMLOCK does
  not count."* So the two sites disagree about how much to trust the rlimit as an explanation.
* **Bonus, closes an open item in the repo notes**: the engine **never calls `setrlimit`/`prlimit`**
  anywhere in the v2.4.1 tree (`grep` for `setrlimit|prlimit` returns only `getrlimit` sites) [E9] —
  `.agents/notes/radiance-host-tuning.md` §2 ("whether it setrlimits first is an open engine-behavior
  question") can be closed: it does not, and with a hard limit of 8 MiB it could not raise it anyway.

**Which range, and which lock.** `pin_pieces()` (`aql.cpp:4648-4683`) mmaps the **whole** allocation,
issues **one `mlock2` over the whole range** (`"the pinned range"`), and only then takes the *driver*
lock in `kPinPiece` = 1 GiB pieces via `hsa_amd_memory_lock_to_pool` (the userptr pin, chosen because
"on Intel VT-d in scalable mode that mapping fails for any single buffer over ~2.5 GiB") [E3][E4].
Both pinned kinds — `RAD_MEM_HOST_PINNED` **and** `RAD_MEM_HOST_MAPPED` — go through `pin_pieces`
[E5]. So the measured `12.59 GiB` refused range is one per-rank pinned range ≈ the 12 GiB half of
`--host-pool-mib 24576` "split evenly across ranks" plus its extras **[I]**, and the failing call is
the **swap-lock**, which is a *different* lock from the driver pin. Two locks, two limits
[E6][E3]. One more consequence of `static std::atomic<bool> said`: the warning is **once per
process**, so a second refused range (e.g. the KV mirror on a streamed lane) prints nothing [E1][I].

## R2.3 Q3 — did the pin succeed? (observables, and the exact owner commands)

Split the two things the word "pin" covers here:

| Lock | Mechanism | Charged against `RLIMIT_MEMLOCK`? | Status on the live pod |
|---|---|---|---|
| **Driver pin** (card-reachable) | `hsa_amd_memory_lock_to_pool` userptr BO, 1 GiB pieces [E3] | **No** — "a driver userptr mapping, which RLIMIT_MEMLOCK does not count" [E6] | **Succeeded [M]**: `--p2p through pinned host memory [auto]`, `experts 17.30 GiB 64%`, `68.67 GiB placed`, no `host_pool` shortfall, server up |
| **Swap-lock** (kernel mlock) | `mlock2(MLOCK_ONFAULT)` over the whole range [E1] | **Yes**, unless `CAP_IPC_LOCK` [K1][K3] | **Failed [M]** — `mlock2: Cannot allocate memory`; "pinned ranges past the limit stay swappable" |

So the honest one-liner: **the card-facing pin is fine; the anti-swap lock did not happen.** The
engine's own contract says what that costs — "a reclaimed page makes the driver evict and restore
every queue of the process" [E2] — i.e. a latent stall risk under host memory pressure, not a boot
failure.

**What settles each remaining unknown (owner-executed; no agent tier can exec, these are the
deliverable).** All read-only; the block is the same probe the repo note already blesses
(`radiance-host-tuning.md` §2) extended to capabilities:

```bash
# 1. Identify the serve process (node shell; crictl, not kubectl exec)
cid=$(crictl ps --name radiance -q | head -1)
pid=$(crictl inspect "$cid" | python3 -c 'import json,sys;print(json.load(sys.stdin)["info"]["pid"])')

# 2. THE decisive read: is CAP_IPC_LOCK (bit 14) actually in the EFFECTIVE set?
grep -E 'CapEff|CapPrm|CapBnd|NoNewPrivs|Seccomp' /proc/$pid/status
cap=$(awk '/CapEff/{print $2}' /proc/$pid/status)
python3 -c "c=int('$cap',16); print('CAP_IPC_LOCK effective:', bool(c & 0x4000), '| CapEff', hex(c))"

# 3. Did any lock land at all? (VmLck / per-process Locked / node + cgroup witnesses)
grep -E 'VmLck' /proc/$pid/status
grep -E '^Locked:' /proc/$pid/smaps_rollup
grep -E 'Mlocked|Unevictable' /proc/meminfo
cg=$(awk -F: '$1==0{print "/sys/fs/cgroup"$3}' /proc/$pid/cgroup); cat $cg/memory.stat | grep unevictable
cat $cg/memory.max            # the engine's own admission gate reads this (engine_hostmem.h)

# 4. The inherited limits themselves (soft AND hard — hard decides self-raising)
grep -E 'Max locked memory|Max open files' /proc/$pid/limits

# 5. Rule out the only plausible non-rlimit ENOMEM path (VMA-split / holes) [K3]
wc -l /proc/$pid/maps; cat /proc/sys/vm/max_map_count

# 6. Where the 8 MiB comes from, node side
systemctl show k3s -p LimitMEMLOCK -p LimitNOFILE
systemctl show -p DefaultLimitMEMLOCK system
```

Expected, on the hypothesis of R2.0 §5: `CAP_IPC_LOCK effective: False`, `VmLck: 0`, `Locked: 0
kB`, `Max locked memory 8388608 8388608`. If instead it prints `True` with `VmLck: 0`, the rlimit is
**not** the cause and step 5 plus the distro-config read (R2.1) become the live question.

**A/B behaviour probe** (transient systemd scopes on the node host, ~256 MiB locked briefly, no
cluster effect — this answers the kernel-lineage question without reading any changelog):

```bash
# (a) mirrors today's pod: non-root uid, small rlimit, NO ambient caps
systemd-run --wait --pipe --quiet -p User=65532 -p LimitMEMLOCK=8M python3 - <<'PY'
import ctypes
libc = ctypes.CDLL("libc.so.6", use_errno=True)
buf = ctypes.create_string_buffer(256 << 20)
rc = libc.mlock2(ctypes.addressof(buf), 256 << 20, 1)   # MLOCK_ONFAULT
print("no-ambient: rc", rc, "errno", ctypes.get_errno() if rc else 0,
      [l.strip() for l in open("/proc/self/status") if l.startswith(("CapEff","VmLck"))])
PY

# (b) same, but the capability genuinely present (systemd CAN set the ambient set; the CRI cannot)
systemd-run --wait --pipe --quiet -p User=65532 -p LimitMEMLOCK=8M \
  -p AmbientCapabilities=CAP_IPC_LOCK python3 - <<'PY'
import ctypes
libc = ctypes.CDLL("libc.so.6", use_errno=True)
buf = ctypes.create_string_buffer(256 << 20)
rc = libc.mlock2(ctypes.addressof(buf), 256 << 20, 1)
print("with-ambient: rc", rc, "errno", ctypes.get_errno() if rc else 0,
      [l.strip() for l in open("/proc/self/status") if l.startswith(("CapEff","VmLck"))])
PY
```

`(a)` → `errno 12 (ENOMEM)` and `(b)` → `rc 0` with `VmLck: 262144` would prove, **on this kernel**,
that the capability (not the limit value) is the operative lever — which is exactly what [K1][K3]
predict and what the pod's shape currently defeats.

## R2.4 Q4 — where container rlimits come from on k3s, and who can change them

The chain, each link sourced at the pinned version:

1. **Kubernetes: no per-pod expression — the planner's claim is correct.** `PodSpec`/
   `SecurityContext` has no rlimit field; every tracking issue is closed — #92778 *"Enable
   `--ulimit` option to be passed to `docker run` via k8s pods"* (closed 2020-07-03), #30850 (2016),
   #18108 (2015), #5042, #4911. The sibling gap (capabilities for non-root) is still **open**:
   **#56374 "Kubernetes should configure the ambient capability set"**, opened 2017-11-26, 34
   comments [C5].
2. **containerd v2.3.4 does not just omit a knob, it removes rlimits from the spec**:
   `internal/cri/opts/spec_opts.go` → `WithoutDefaultSecuritySettings` carries
   `s.Process.Rlimits = nil` with the comment *"Remove default rlimits (See
   github.com/containerd/cri/issues/515)"*, applied from `container_create.go:755` and the sandbox
   path [C1].
3. **runc applies only what the spec lists**: `libcontainer/container_linux.go:715`
   `if len(process.Rlimits) > 0 { cfg.Rlimits = process.Rlimits }`, then `setupRlimits()` prlimits
   each listed type (`init_linux.go:612-615`) [C2]. Empty list ⇒ **nothing is set** ⇒ the container
   keeps the runtime's inherited limits.
4. **The runtime is k3s's own process, and its unit sets everything except memlock**: k3s's generated
   `k3s.service` [C3] has
   `LimitNOFILE=1048576`, `LimitNPROC=infinity`, `LimitCORE=infinity`, `TasksMax=infinity`,
   `User=root`, `Delegate=yes` — **no `LimitMEMLOCK`** — under the comment *"Having non-zero Limit*s
   causes performance problems due to accounting overhead in the kernel. We recommend using cgroups
   to do container-local accounting."* ⇒ the inherited value is systemd's default, 8 MiB [K5],
   matching the measured `8.00 MiB` **[M]**.
5. **No `default_ulimits` in containerd, at the pinned version.** `grep -rni "ulimit"` over the
   v2.3.4 tree finds only unrelated CRI *metrics* descriptors, and `docs/cri/config.md` contains no
   `ulimit` string at all [C1]. The knob the lab note worried about **does exist in CRI-O**
   (`default_ulimits=[]`, `docs/crio.conf.5.md`, whose help text also states the same inheritance
   law: "If nothing is set here, settings will be inherited from the CRI-O daemon") [C6] — but this
   node is not CRI-O. So `.agents/notes/radiance-host-tuning.md` §2's "containerd's CRI config has no
   default_ulimits key" is **confirmed correct**, and the note's "the node lane is the only route"
   stands, with one exception in R2.5.
6. **Blast radius.** The node route is the repo's own precedent
   (`.agents/notes/strata-host-prep-gpu-ai.md` §1.5): a `k3s.service.d` drop-in +
   `systemctl daemon-reload && systemctl restart k3s`. k3s hosts the container runtime, so the
   restart **rolls every pod on node `gpu`** (all five other radiance lanes, `gpu-llama-swap`, and
   everything else scheduled there) — the same "schedule it" warning the strata note already carries.
   It is node-wide, not lane-scoped, and no per-pod scoping exists.

**Why the capability is the poisoned link [C1][K7] (the round's central finding).** containerd v2.3.4
`internal/cri/server/container_create.go:873-879` [C1], verbatim:

```go
	// Clear all ambient capabilities. The implication of non-root + caps
	// is not clearly defined in Kubernetes.
	// See https://github.com/kubernetes/kubernetes/issues/56374
	// Keep docker's behavior for now.
	specOpts = append(specOpts,
		customopts.WithoutAmbientCaps,
		...
```
with `WithoutAmbientCaps` = `s.Process.Capabilities.Ambient = nil` (`spec_opts.go:241-250`), while
`oci.WithAddedCapabilities` fills only **Bounding, Effective, Permitted** (`pkg/oci/spec_opts.go:1110-1126`)
— never Ambient, never Inheritable [C1]. runc's `ApplyCaps()` capsets exactly those sets and raises
the ambient set *from the spec's ambient list*, which here is empty (`libcontainer/capabilities/capabilities.go:109-149`)
[C2]. Then the entrypoint is exec'd as uid **65532** (`runAsUser`/`runAsGroup`/`fsGroup`,
`charts/radiance/values.yaml:382-384`), and `capabilities(7)` [K7]:

```
P'(permitted)  = (P(inheritable) & F(inheritable)) | (F(permitted) & P(bounding)) | P'(ambient)
P'(effective)  = F(effective) ? P'(permitted) : P'(ambient)
```
> Note: according to the rules above, **if a process with nonzero user IDs performs an execve(2) then
> any capabilities that are present in its permitted and effective sets will be cleared.** For the
> treatment of capabilities when a process with a user ID of zero performs an execve(2), see
> Capabilities and execution of programs by root below.

with the root case: *"If the real or effective user ID of the process is 0 (root), then the file
inheritable and permitted sets are ignored; instead they are notionally considered to be all ones"*
[K7]. Plain ELF, no file capabilities, empty ambient, nonzero uid ⇒ `CapEff = 0` after the exec. That
is the whole story: **`IPC_LOCK` in a non-root CRI container is inert**, and the same man page says
a `setcap`-on-the-binary workaround would also be defeated by no-new-privs
(`allowPrivilegeEscalation: false` in the same block; capabilities(7) notes file caps "may be ignored
(treated as empty) for the same reasons that the set-user-ID and set-group-ID bits are ignored")
**[I]**.

## R2.5 Q5 — does it matter for the long-context lane?

Per source, in order of the lane's actual path:

* **The KV host mirror is not gated by the rlimit at all.** Its admission check calls the cap/limit
  helper with the mlock flag **off**: `core/kvstream/bringup.cpp:148`
  `if (lockable_room(use.sum.host_bytes, still, headroom, false, &why)) return RAD_OK;` [E8] —
  so `MemAvailable`, every memory cgroup, and `--host-headroom-mib` decide it; `RLIMIT_MEMLOCK` never
  enters. Round 1's host bill (≈3.05 KiB per retained token per rank, ≈12.2 GiB/rank at 8 × 524288
  **[A]**) is therefore still the right ledger, priced against memory the *cgroup* allows.
* **The mirror is allocated like every pinned range** (`RAD_MEM_HOST_MAPPED` → `pin_pieces`) [E5], so
  on a streamed lane it inherits exactly the same refused swap-lock — **and silently**, because the
  warning is once-per-process [E1][I].
* **No fallback tier, no refusal, no degraded prefix reuse is triggered by this failure.** The engine
  documents the opposite: "the range is used all the same" [E2], and for the file-mapped variant
  "A tmpfs page is swappable until the lock pins it, so MLOCK_ONFAULT keeps the pages in memory
  meanwhile; **a refusal (the memlock limit) costs only that**" (`pin_pieces_file` header comment)
  [E2]. Streaming itself is decided by `kv_stream_ok`/`kv-resident`/`kv-host-tokens` (round 1 §4.4),
  not by this errno.
* **What a refusal *can* hard-block is the RAM n-gram tier, not KV.** `engine_bringup.cpp:728`
  consults `lockable_room(need, still, host_margin_bytes(), /*mlocks=*/!ngram_device, &ram_why)` and
  `--ngram-placement ram` **refuses to boot** (`RAD_E_NOMEM`, message names the reason) when that
  fails [E8]; a locked table copy likewise fails hard (`table_copy.cpp:81-84` returns `RAD_E_NOMEM`
  with `"mlock2 of X: <errno>"`). The lane ships `--ngram-placement disk` **[M]**, and the repo note
  already records the RAM tier as arithmetically dead — so today's design is unaffected. (Whether
  `ngram_device` is non-null on this machine — which would make even that gate inert — is not in the
  receipts.)
* **`/diagnostics` will not tell you about the pinned ranges.** The built-in check
  `check_memlock` (`diag/checks.cpp:310-318`) emits the `memlock-limited` **Note** only when
  `locked_bytes == 0 && ngram_placement == "disk"`, and `locked_bytes` counts *only locked n-gram
  table copies* (`engine_diag.cpp:122`) [E9]. It is an n-gram-tier statement, not a pool statement —
  a receipt that reads `memlock-limited` as "the pools are unlocked" is reading the wrong counter.
* **Real exposure for a 512k lane**: pinned ranges (expert pool now, expert pool + KV mirror then,
  together plausibly > 30 GiB pinned per node **[A]**) rely on the kernel not reclaiming them while
  the driver mirrors them through HMM. That is fine while `MemAvailable` is comfortable; it is a
  queue-evict/restore storm the moment the node starts reclaiming. The lane's own host arithmetic
  (round 1 §4.4) plus the container's 110 Gi limit is what keeps `MemAvailable` comfortable — the
  swap-lock was only ever insurance.

## R2.6 Verdict table (state of the CURRENT shape — caps in spec, no rlimit raise)

| Aspect | Verdict | Class | Conf. | Basis |
|---|---|---|---|---|
| Kernel exempts a `CAP_IPC_LOCK` holder from `RLIMIT_MEMLOCK` (at 7.3, the node's line) | settled, not applicable-as-shipped | SOURCED | 10/10 | [K1][K3] v7.3 `mm/mlock.c` |
| A pin failure really happened (swap-lock absent) | **DEGRADED (latent)** | MEASURED | 9/10 | [M] + [E1] early-return shape |
| Card-reachable driver pin works | **GOOD** | MEASURED+SOURCED | 9/10 | [M] placement prints + [E6] |
| Cause of the errno = the rlimit (as the engine implies) | **UNKNOWN, probable** (needs the CapEff read) | INFERRED | 6/10 | [K3] errno analysis; alternatives (VMA split, holes) unlikely — step 5 rules them out |
| `CAP_IPC_LOCK` absent from the serve process's effective set | **UNKNOWN, probable** (one command settles it) | INFERRED | 7/10 | [C1] `WithoutAmbientCaps` + [K7] nonzero-uid execve rule + `runAsUser: 65532` |
| Long-context lane can still boot/stream at 512k with this state | **GOOD** (with residency insurance lapsed) | SOURCED | 8/10 | [E8] `mlocks=false`, [E2] "used all the same" |
| Long-context lane under host memory pressure | **DEGRADED** (queue evict/restore, unmeasured cost) | SOURCED→INFERRED | 6/10 | [E2] comment; no local measurement |
| `--ngram-placement ram` under this state | **WOULD REFUSE BOOT** if `ngram_device` is null | SOURCED | 7/10 | [E8]; `ngram_device` value unrecorded |
| Kubernetes/containerd give no per-pod rlimit route | settled | SOURCED | 9/10 | [C1][C2][C5] |
| Node drop-in is the only rlimit fix, and it rolls every pod on `gpu` | settled (already the lab ruling) | SOURCED | 9/10 | [C3] + `.agents/notes/strata-host-prep-gpu-ai.md` §1.5 |

## R2.7 Minimal owner-executed leg (only if the owner wants the swap-lock back)

Nothing here is agent-executable and none of it is a repo change.

1. **Diagnose first** — the R2.3 block. If `CAP_IPC_LOCK effective: True` **and** `VmLck: 0`, stop:
   the rlimit is not the cause and this leg is the wrong fix.
2. **The rlimit route (node-wide, rolls the node)** — the repo's own precedent shape:
   ```
   mkdir -p /etc/systemd/system/k3s.service.d
   printf '[Service]\nLimitMEMLOCK=infinity\n' > /etc/systemd/system/k3s.service.d/20-radiance-memlock.conf
   systemctl daemon-reload && systemctl restart k3s     # ← ROLLS EVERY POD ON NODE gpu
   systemctl show k3s -p LimitMEMLOCK                   # receipt
   ```
   (`systemd.exec(5)`: `LimitMEMLOCK=infinity`, or `soft:hard` form [C4].) It fixes the errno for
   every container on the node, gives no container any capability, and cannot be scoped to a lane.
3. **The capability route (GitOps-only, no node restart)**: give the serve container uid **0**
   (keep `drop: [ALL]` + `add: [IPC_LOCK]`) — root is the one case where the caps survive `execve`
   [K7], and then the 8 MiB value stops mattering entirely. This is **not free**: it reverses the
   dedicated-UID posture of `values.yaml:375-384` and re-opens the staged-tree/`fsGroup` ownership
   reasoning recorded there. Owner ruling, not an implementer choice.
4. **Accept-and-record** is also legitimate: the engine's own contract says the range is used anyway
   [E2], and the lane arithmetic in round 1 already prices host RAM. If chosen, the boot warning
   should become a *known, recorded* line in the lane's receipt rather than an unexplained WARN.

## R2.8 What C05 can honestly witness from CI/git alone

* It **can** witness the spec: `helm template` + the existing `charts/radiance/tests/test_render.py`
  assertion `"IPC_LOCK" in caps["add"]` (C02 AC2) — and that is all it witnesses.
* It **must not** claim effectiveness. Any new assertion or comment of the shape "IPC_LOCK ⇒ mlock
  works / no host drop-in needed" is **false for this pod shape** (R2.4) and should not be written.
* It **can** witness intent-level facts about the fix if the owner takes route 3: a `runAsUser` change
  is a git-visible one-line edit with a render test; route 2 is invisible to git by construction
  (host-side), so its receipt must be a boot/log line, not a diff.
* The pin outcome is reachable only from the pod: `grep 'could not be locked against swap'` on the
  boot log (a WARN today), plus the STARTUP REPORT's cgroup/memlock lines and `/diagnostics` — all
  boot-time surfaces, and `/diagnostics` speaks about the n-gram tier only [E9].
* **Repo-doc corrections this round produces** (planner/dev work, not research work): (a)
  `.agents/notes/radiance-host-tuning.md` §2 — "whether it setrlimits first is an open engine-behavior
  question" is **closed: it never calls setrlimit**, and "the chart's IPC_LOCK capability bypasses the
  rlimit for real mlock() charges" is **true as a kernel rule but inert in this pod** (ambient cleared
  + non-root); (b) `charts/radiance/values.yaml:375-381` — the io_uring rationale is stale for
  kernels carrying `b59cabf9b4ac` (rings exempt again; present at v7.3 [K5]), and "the k3s default
  8 MiB **per UID**" conflates the per-UID `user->locked_vm` *usage* counter with the *process* soft
  limit that is the ceiling [K6]; (c) `radiance-on-target-acceptance.md` step (d)'s "Posture: no
  drop-in needed" is defensible for the *card path* (it is right that userptr pins are not
  ulimit-charged) but rests on the same inert-capability assumption for the **swap-lock** [E6][C1].

## R2.9 Open questions (round 2) — only an owner-side read can settle these

* **U-9 [owner read]** `CapEff` bit 14 of the live serve process (`/proc/$pid/status`, R2.3 step 2).
  Single command that flips the round's central inference to fact.
* **U-10 [owner read]** soft **and** hard `Max locked memory` in `/proc/$pid/limits` — hard = 8 MiB
  means the process could not raise it itself even if it tried (it does not try [E9]).
* **U-11 [owner read]** `VmLck` / `smaps_rollup Locked:` / cgroup `memory.stat unevictable` ≈ 0 ⇒
  confirms no swap-lock is in effect anywhere in the process today.
* **U-12 [owner read]** `vm.max_map_count` vs `wc -l /proc/$pid/maps` — excludes the only non-rlimit
  `ENOMEM` path in v7.3's `do_mlock`/`mlock_fixup` [K3].
* **U-13 [owner ruling]** which of R2.7's routes 2/3/4 to take, knowing route 2 restarts every pod on
  `gpu` and route 3 reverses the dedicated-UID ruling. Nothing in the pipeline may pick for them.
* **U-14 [owner read]** the node kernel's provenance and config (`rpm -qf /boot/vmlinuz-$(uname -r)`,
  `zcat /proc/config.gz | grep -E 'CGROUP_PINS|MEMCG'`) — the only way to say anything firmer than
  "mainline 7.3 shape" about `7.3.0-1-default`.
* **U-15 [plan decision]** the warn-once blind spot: one refused range hides the others (the KV
  mirror's swap-lock refusal would print nothing [E1]) — should a long-context lane's receipt require
  an explicit `VmLck` witness instead of a log grep?
* **Carried from round 1, unchanged and still open:** U-1 (does `kv-cache-dtype: i4r` reach the
  `kv_qsa_bkey` indexer), U-2 (MTP drafter and the YaRN factor), U-3 (524288 exactly-covered, warn
  only), U-4 (`--check` without cards), U-5 (M bar 4.7 < authored 8), U-6 (524288 vs 409600), U-8
  (indexer dense-read at 512k). **U-7 is now answered in shape** by this round and reduces to U-13.

## Round 2 sources (all read 2026-11-30, from local archives/fetches at pinned refs)

* **[K1]** https://man7.org/linux/man-pages/man2/mlock.2.html — man-pages **6.19**, page dated
  2026-09-09: the ENOMEM clause, "Limits and permissions", `MLOCK_ONFAULT` semantics, `VmLck` note.
* **[K2]** https://man7.org/linux/man-pages/man2/setrlimit.2.html — `RLIMIT_MEMLOCK` definition
  (mlock/mlockall/`MAP_LOCKED`/`SHM_LOCK`, page-size rounding).
* **[K3]** `mm/mlock.c` at tag **`v7.3`** (and `master` = 7.4.0-rc5),
  `https://raw.githubusercontent.com/torvalds/linux/v7.3/mm/mlock.c` — `can_do_mlock`, `do_mlock`,
  `mlock2`, `mlock_fixup` (`if (tmp < end) return -ENOMEM`), `__mlock_posix_error_return`
  (`-EFAULT→-ENOMEM`, `-ENOMEM→-EAGAIN`); master `Makefile` for the version stamp.
* **[K4]** master `mm/Kconfig` + `init/Kconfig` (no `CGROUP_PINS`) vs. the 2023 series
  "[PATCH 00/19] mm: Introduce a cgroup to limit the amount of locked and pinned memory"
  (lkml.iu.edu 2302.0/05065 + 2301.3/00025, "having CAP_IPC_LOCK usually bypasses the rlimit, but
  this bypass is not allowed for the cgroup"); commit e97824ff663c "mm/mlock: fix two bugs in
  user_shm_lock()" (5.18-line, `… && !capable(CAP_IPC_LOCK)`).
* **[K5]** `io_uring` accounting: patch "[PATCH] io_uring: do not charge the SQ/CQ rings to
  RLIMIT_MEMLOCK" (Hengyu Liang, 2026-10-06, lore.gnuweeb.org/io_uring/20261006125732.3425762) with
  the 8 MiB-default sentence and the 5.12 exemption `26bfa89e25f4`; the stable backport
  `stable-queue releases/6.18.58/io_uring-do-not-charge-the-sq-cq-rings-to-rlimit_mem.patch`
  (upstream `b59cabf9b4acb65f3f9968087ca0e18010d85076`); and **`io_uring/io_uring.c` at tag v7.3**
  carrying "ring memory is not charged to RLIMIT_MEMLOCK, hence no user" — i.e. fixed at the node's
  release line.
* **[K6]** `include/linux/sched/user.h` at tag **v7.3** (`locked_vm` + `perf_mlock` fields) + commit
  78436f3882fb "perf: Track the perf mlock gift separately" (2026-10-03), which enumerates the
  shared per-UID `user->locked_vm` users (MSG_ZEROCOPY, io_uring, AF_XDP, iommufd, zPCI, secretmem).
* **[K7]** https://man7.org/linux/man-pages/man7/capabilities.7.html — `CAP_IPC_LOCK` bullet;
  "Transformation of capabilities during execve()" (`P'(effective) = F(effective) ? P'(permitted) :
  P'(ambient)`) + the nonzero-UID "will be cleared" note; "Capabilities and execution of programs by
  root"; file-caps-may-be-ignored note.
* **[K8]** `Documentation/admin-guide/cgroup-v2.rst` (master) — `memory.stat` includes
  `unevictable` (line 1647), the cgroup-side witness for mlocked/unevictable pages.
* **[C1]** containerd **v2.3.4** (node reports `2.3.4-k3s1.36`), archive
  `github.com/containerd/containerd/archive/refs/tags/v2.3.4.tar.gz`:
  `internal/cri/server/container_create.go:755,873-879` (`WithoutDefaultSecuritySettings`; the
  ambient-clear comment citing kubernetes#56374), `internal/cri/opts/spec_opts.go:190-194,224,241-250`
  (`s.Process.Rlimits = nil` + cri#515; `WithCapabilities`; `WithoutAmbientCaps`),
  `pkg/oci/spec_opts.go:1110-1126` (`WithAddedCapabilities` → Bounding/Effective/Permitted only),
  tree-wide `grep -rni ulimit` (no `default_ulimits`) and `docs/cri/config.md` (no `ulimit` string).
* **[C2]** runc **v1.4.0**: `libcontainer/container_linux.go:692,715-717`;
  `libcontainer/init_linux.go:600-616` (`setupRlimits` via `prlimit`);
  `libcontainer/capabilities/capabilities.go:109-149` (`ApplyCaps`: EFFECTIVE/PERMITTED/INHERITABLE/
  BOUNDING, then ambient raised one-by-one from the spec's ambient list).
* **[C3]** k3s `install.sh` (master) — the generated `k3s.service` `[Service]` block quoted in R2.4.
* **[C4]** systemd.exec(5) (freedesktop, "latest") — `LimitMEMLOCK=`/`infinity`/`soft:hard` syntax;
  the 8 MiB value itself is stated by [K5].
* **[C5]** GitHub issues API, `kubernetes/kubernetes`: **#56374** "Kubernetes should configure the
  ambient capability set", **open**, created 2017-11-26, 34 comments; ulimit-in-pod issues
  **#92778** (closed), **#30850**, **#18108**, **#5042**, **#4911** (all closed).
* **[C6]** CRI-O `docs/crio.conf.5.md` — `default_ulimits=[]` exists there (contrast with containerd).
* **[E1]–[E10]** radiance **v2.4.1** archive
  (`codeberg.org/StillDeadcode/radiance/archive/v2.4.1.tar.gz`, tree sha `8942c19bb…`):
  `core/device/aql.cpp:4396-4437` (pin model, IOMMU pieces, `kPinPiece`, HMM/SVM), `:4490-4519`
  (`prefer_numa_node`, `warn_if_no_huge_pages`), `:4527-4543` (`lock_against_swap`), `:4648-4683`
  (`pin_pieces`), `:4690-4737` (`pin_pieces_file` + the tmpfs refusal note), `:4768-4802`
  (`pinned_kind`, `a_alloc`, `a_map_file`); `core/engine_hostmem.h:20-40` (`lockable_room` contract,
  userptr-not-charged); `core/engine_bringup.cpp:237-290` (`amdgpu_pin_cap`, `report_pool_refusal`),
  `:316-337` (`lockable_room`: `VmLck`, `CapEff`, bit 14), `:718-734` (n-gram RAM tier hard refusal);
  `core/kvstream/bringup.cpp:148` (`mlocks = false` for the mirror);
  `core/kvstream/mirror.cpp:116` (`RAD_MEM_HOST_MAPPED`); `core/format/table_copy.cpp:68-96`
  (locked-copy `mlock2` → `RAD_E_NOMEM`); `core/diag/sysinfo.cpp:466-480` (`probe_process`:
  `memlock_soft`, io_uring probe); `core/diag/checks.cpp:310-318` + `core/diag/diag.h:175` +
  `core/engine_diag.cpp:122` (`memlock-limited` Note, `locked_bytes` = n-gram copies only);
  `grep setrlimit|prlimit` → no call sites.
* **[M]** unchanged: `EXPLORE.md` §"Live deploy receipts (2026-11-30)" — the `W[0] device: the pinned
  range … (mlock2: Cannot allocate memory), RLIMIT_MEMLOCK is 8.00 MiB …` line, the `--p2p through
  pinned host memory [auto]` echo, `experts 17.30 GiB 64%`, `claimable 30.02 GiB`, `68.67 GiB
  placed`.
* Repo-local prior evidence read this round: `.agents/notes/radiance-host-tuning.md` §2,
  `.agents/notes/radiance-on-target-acceptance.md` step (d), `.agents/notes/strata-host-prep-gpu-ai.md`
  §1.5 + gate 0.12, `charts/radiance/values.yaml:375-384,507-521`.

## Round 2 confidence per finding (peer review)

| Finding | Class | Conf. | Weakest point / what raises it |
|---|---|---|---|
| Kernel at the node's release exempts `CAP_IPC_LOCK` from `RLIMIT_MEMLOCK` | SOURCED | 10/10 | Only risk is a distro patch (U-14); the A/B probe bypasses that |
| No kernel version ever removed that bypass | SOURCED | 8/10 | Absence argument: master Kconfig + man-pages today; a 7.x-only change would likely show in the man page's version notes |
| The boot print comes from a failed `mlock2`, not a limit peek | SOURCED (engine) | 10/10 | Direct code quote [E1] |
| The engine's rlimit clause is appended without checking caps (asymmetric with `lockable_room`) | SOURCED (engine) | 10/10 | Direct code quote [E1][E7] |
| The errno points at the `!capable()` path | INFERRED | 6/10 | v7.3 maps populate-`ENOMEM` to `EAGAIN`, leaving the limit path; VMA-split/holes are the alternatives — U-12 |
| `CapEff` lacks bit 14 in the serve process | INFERRED | 7/10 | Three primary links (CRI ambient-clear, nonzero-uid execve rule, uid 65532) but no read of the live process — U-9 |
| Root-uid would make the capability stick | SOURCED (rule) / INFERRED (applicability) | 6/10 | Man-page rule is clear; whether our other constraints tolerate uid 0 is a design question — U-13 |
| Driver/userptr pin unaffected; pools really placed | MEASURED + SOURCED | 9/10 | [M] prints + [E6]; no direct `/diagnostics` read |
| KV mirror is not rlimit-gated at admission | SOURCED (engine) | 9/10 | [E8] one call site; a second gate elsewhere could exist — grep shows one |
| Consequence is latent (swap/reclaim), not functional refusal | SOURCED + INFERRED | 7/10 | Engine comments, no measured reclaim event |
| No Kubernetes/containerd per-pod rlimit route; node-only fix; node-wide roll | SOURCED | 9/10 | v2.3.4 + runc 1.4.0 + k3s install.sh + issue tracker; a newer containerd could add a knob |
| io_uring rings exempt again at 7.3 (chart comment stale) | SOURCED | 8/10 | v7.3 tag carries the fix; the node build could lag — U-14 |
| Round 1's host-RAM ledger for the 512k lane is unaffected by the memlock question | SOURCED | 8/10 | [E8] `mlocks=false`; cgroup `memory.max` remains the real ceiling |

---

# Round 3: aggregate throughput metrics (2026-12-02)

Owner-ordered round (`agent-research`, 2026-12-02, after `plan_status: complete`). Question: the
engine's logged/served numbers "look per-thread/per-worker" and the owner wants an **aggregate** —
fleet-lane-level tokens/sec, number-running, and their product; worst case a custom panel with
tok/s, num-running, and the product. RESEARCH ONLY — this round designs nothing, builds nothing,
and changes nothing; it ranks the options and names what the owner's direction decision hinges on.

**Method note.** STORM pass with five lenses (engine-semantics reader, Prometheus-aggregation
operator, fleet-SRE for comparable engines, log-pipeline operator, ingest-cost keeper). Every
engine claim was read **today** from the radiance sources at the shipped tag `v2.4.1`
(same pinned ref as rounds 1–2); every fleet-practice claim from a primary
web source read today (register `[W#]`) or the repo (register `[D#]`); prior-round facts are cited,
not re-derived. Evidence classes: **[E]** engine source @ v2.4.1, **[W]** web primary (read
2026-12-02), **[D]** repo file/line or prior ticket, **[M]** measured receipts (rounds 1–2),
**[A]** arithmetic, **[I]** inference.

## R3.0 TL;DR (round 3)

1. **The numbers are not per-worker.** `/metrics` is one registry per engine process with exactly
   the label set `{model_name, engine="0"}` — no worker/rank/device label exists at all — and its
   counters are pulled from the **single Scheduler** of the process, whose step loop counts each
   generated token **once per row per step** regardless of how many cards shard the batch. [E1][E2][E3]
   For a TP2 lane, `sum` across scrapes **does not double-count**: there is one reporter, not two.
2. **What looks per-worker is the LOG surface, and it is deliberately so.** Boot lines emitted by
   rank threads carry a rank tag (`W[0] …`) and state **per-card** figures ("9.52 GiB a card",
   `7.36 KiB a token`); the `… 117.1 tok/s` line is **per finished request** — the engine's own
   comment calls it "this request's share of what /metrics aggregates". [E4][E5][E6][M1] The
   printed **M is a capacity ratio** (pool tokens ÷ ctx, computed once per boot), not a rate and
   not a worker count. [E5]
3. **The aggregate already exists, already scraped.** v2.4.1 serves engine-aggregate throughput
   two ways — the exact counters (`radiance:decode_tokens_total` et al., which the shipped panel
   already turns into tok/s with `rate()`) and **self-reported rate gauges**
   `radiance:decode_tokens_per_second` / `radiance:prefill_tokens_per_second` (a 1-second decaying
   window) that close cf-145's open question O-1 in the positive. [E2][E3][E7][D4] The scrape path
   (annotation pair → job `radiance` → central Prometheus) is shipped and 15 s on gpu; **the
   missing piece is only a lab-owned aggregate VIEW (panels/queries) — zero new series, zero new
   infrastructure.** [D1][D2][D6]
4. **The "product" is a unit trap.** Aggregate tok/s is already the per-lane sum; multiplying it by
   num-running yields `tokens·requests/s²`, which measures nothing. The quantity that product
   shape suggests — per-user tok/s — is the **quotient**: `Σ tokens/s ÷ Σ running` (and THAT is
   what the log-line tok/s is comparable to). [W5][A1]
5. Ranked: **(1)** query-time aggregate panels on the existing series (0 new series);
   **(2)** optional recording rules for last-known-value continuity (few new series);
   **(3)** Loki metrics-from-logs only for a per-request view (0 series, weakest robustness);
   **(4/5)** router-side aggregate and an exporter sidecar — rejected (llama-swap ships no
   Prometheus surface in this repo). Plus one owner receipt: confirm the v2.4.1 target live under
   job `radiance` and the two gauges present (U-16).

## R3.1 Q1 — what the engine exposes, and whether any of it is per-worker

**The HTTP surface.** `GET /metrics` (Prometheus text 0.0.4), plus `GET /stats`, `/load`,
`/version`, `/diagnostics`, `/sessions`, `/history`, and a built-in dashboard at `/` ("live VRAM,
throughput, draft acceptance, queue depth and fleet state") — one HTTP server per engine process,
the same one the chart scrapes on `podIP:8000`. [E8] "Fleet state" here is radiance's own
multi-model fleet mode (`/admin/fleet`, `docs/MULTIMODEL.md`) — **not** this lab's shape: the
fleet runs one release (one pod, one process, one model) per lane, so the engine's fleet concept
is out of scope for the aggregate question. [E8][I1]

**The label set — the crux of "per-thread".** `metrics.h` states the contract: "Names, bucket
boundaries and the label set (`model_name`, `engine`) are copied exactly from vLLM, so existing
vLLM dashboards and alerts work unchanged"; the rendered labels are literally
`labels_ = "{model_name=\"…\",engine=\"0\"}"` — `engine` is a constant `"0"`. There is **no**
`worker_id`, no `rank`, no `device` label on anything: a TP2 lane exposes one series per metric,
engine-aggregated. [E1][E2]

**Where the numbers come from.** `Metrics::sample()` runs at scrape time and pulls the
`SchedMetrics` snapshot **from the scheduler** — `g_running_ ← m.running`, `g_waiting_ ←
m.waiting`, `g_kv_util_ ← m.kv_util`, and every `radiance:*_total` counter via `advance_to(m.*)`;
"the counters beside them are exact". [E2][E3] One scheduler per model per process drives the TP
step loop: `step_decode_tok_ += 1 + a` once **per sequence row per step** (row = request slot,
not device), then `m_.decode_tokens += step_decode_tok_` once per step. [E7] Tokens are therefore
counted once per generation event no matter how many cards computed the step — **the counter is
the lane's output, not a shard's**. The same header notes what is deliberately NOT emitted
(`vllm:iteration_tokens_total`, `vllm:request_queue_time_seconds` — "belong to the scheduler's
step loop … an approximation would mislead"), which is evidence the exposition is curated around
the one engine-level truth, not per-thread plumbing. [E1]

**The rate gauges (cf-145 O-1, answered).** v2.4.1 renders two gauges:

```
radiance:prefill_tokens_per_second  — "Prefill throughput over the scheduler's recent window."
radiance:decode_tokens_per_second   — "Decode throughput over the scheduler's recent window."
```

sourced from `SchedMetrics.{prefill_tps,decode_tps}` — "tokens over wall time in a 1-second
decaying window (Scheduler::step_finished); the counters beside them are exact". [E3][E7] This is
exactly the SGLang-style self-reported instantaneous rate cf-145 recommended upstream and flagged
as absent from the v1.17.0 dashboard JSON — it exists at the shipped tag. [D4][W2] Because it is
an engine-side ~1 s window scraped every 15 s, read it as "instantaneous sample, aliasing risk",
and prefer the counters' `rate()` (or the recording rule, R3.4) for anything steady-state. [I2]

**The metric families the aggregate panel will use** (all verified present in the shipped
dashboard's queries and/or the exposition source): `radiance:decode_tokens_total`,
`radiance:prefill_tokens_total`, `radiance:attn_cached_tokens_total`,
`radiance:linear_cached_tokens_total`, `radiance:engine_steps_total` + `_{prefill,mixed,decode}`,
`radiance:engine_step_seconds_total` + `_decode`, the `radiance:draft_*` family,
`radiance:http_queue_depth`, `radiance:num_requests_preempted`, and the vLLM-compat set
`vllm:prompt_tokens_total`, `vllm:generation_tokens_total`, `vllm:request_success_total`,
`vllm:num_requests_running`, `vllm:num_requests_waiting`, `vllm:kv_cache_usage_perc`,
`vllm:num_preemptions_total`, TTFT/ITL/E2E histograms. [E2][E9]

**The log surface — why it LOOKS per-worker.** Three different line classes, only one of which is
a rate:

| Line | Where | Scope | Class |
|---|---|---|---|
| `W[0] device: …` (pin warning, device lines) | logger rank-tags lines printed by **rank threads**: "Thread-local: the ranks' declare threads run concurrently and each tags its own lines"; tag shape `W[0]` / `[model/rN]` | one line **per rank**, figures **per card** | [E4][M1] |
| `I kv: the cache can grow to 9.52 GiB a card … 4.7 sessions at 262144, 7.36 KiB a token` | boot report | capacity, **expressed per card**, printed once | [E5][M1] |
| `I kv: the pool backs 59% of the worst case (8 sequences all at 262144 tokens), 4.7 full-length sessions` | `core/mem/vram_budget.cpp:364-374` (`RAD_INFO`), "a provisioning choice, **reported**, not warned about" | **capacity ratio** `M = backed-tokens ÷ ctx` (× paged share); engine-level; printed once | [E5][M1] |
| `req <id> done finish=… prompt=… (cache …) gen=… ttft=… 117.1 tok/s 12.34s` | `core/server/server.cpp:~1029-1045`; `rate = (n_gen − 1) / decode_span` | **one finished request's average decode rate** — comment verbatim: "this request's share of what /metrics aggregates" | [E6][M2] |

So the owner's read is half-right in the useful way: the LOGS are per-rank (device lines) and
per-request (tok/s lines), and the boot figures are per-card — but `/metrics` is none of those: it
is one engine-level registry, and the engine documents the relationship between the surfaces
itself (log = one request's share; `/metrics` = the aggregate). The M print the receipt gate
adjudicates is a boot-line capacity statement — it is not a throughput figure and has no aggregate
to take. [E5][E6][D9]

## R3.2 Q2 — how comparable engines do this, and the TP double-count question

**vLLM (the namespace radiance copies).** Metrics are collected **in the API-server/frontend
process** from the `EngineCoreOutputs` stream — the frontend collects the total number of new
tokens generated in this iteration — with the single label `model_name` added to every metric;
multiprocess mode only matters for `--api-server-count > 1`, and TP workers are not metrics
reporters at all. `vllm:num_requests_running` is one gauge per instance ("Number of requests in
model execution batches"). The `LoggingStatLogger` prints the engine-level line every 5 s
(running/waiting, prompt/decode tokens-per-second over 5 s) — an engine aggregate, like radiance's
counters. Notably, vLLM **deprecated and removed its own engine-side throughput gauges**
(`vllm:avg_prompt_throughput_toks_per_s`) in favor of counters + `rate()` — the opposite
philosophy to radiance keeping BOTH, and the reason "sum of rates" is the house convention there.
[W1] vLLM's own dashboards (fetched by cf-145): **no instance variable at all**, `sum
by (model_name)(rate(...))` first-rate-then-aggregate, 12 h default ranges. [D4]

**SGLang.** Engine-level gauges printed as-is: `sglang:gen_throughput` ("The generate throughput
(token/s)", one value per server), `sglang:num_running_reqs`, `sglang:num_queue_reqs`, labelled
`model_name`; per-GPU signals are **explicitly named per-GPU** (`sglang:estimated_flops_per_gpu_total`
"…_per_gpu_total … Use rate() to get per-second values"), and the docs' aggregation example is the
convention: `sum by (model_name, …) (rate(bucket[5m]))` inside `histogram_quantile`, "the gauge is
summed over processes". That naming discipline is exactly the anti-double-count hygiene: per-GPU
series carry `per_gpu` in the name; engine totals do not. [W2]

**TGI.** Exposes `/metrics` "to monitor performance … autoscale … identify bottlenecks"; batch
gauges (`tgi_batch_current_size` etc.) are per **backend shard** (one router fronts N shards) — so
the fleet aggregation there is summing independent shard instances, same as summing lanes here.
[W3]

**llama.cpp.** `llama-server` metrics are **opt-in** (`--metrics`, "enable prometheus compatible
metrics endpoint (default: disabled)") and per-server; slot state (`--slots`) is a per-slot debug
endpoint, not a Prometheus dimension. [W4]

**The explicit answer the brief asks for — does summing a TP2 lane's per-worker tok/s
double-count?** For **radiance**: the question cannot arise — there are no per-worker series to
sum (R3.1); summing across `instance`/`pod` sums distinct lanes and is correct, and summing across
TP shards would be a no-op because the shards expose nothing separately. [E1][E2] As a general
rule for the fleet: in vLLM and radiance the engine exposes ONE metrics stream per engine process
and the TP workers never report, so per-instance sums are safe [W1]; double-counting only bites
when a stack deliberately exposes **per-GPU/per-worker** series (SGLang's `*_per_gpu_*` family;
any hypothetical per-card exporter) and someone sums them as if they were engine outputs — the
"same batch, two shards, counted twice" failure mode. [W2][I3]

**The known pitfalls for THIS fleet** (each previously landed in cf-145, restated with today's
sources): counter resets on lane restart are absorbed by `rate()` but a new pod is a **new series
set** (`instance = podIP:8000` churn, `instance=~"$instance"` panel filters → blanking; vLLM's fix
is dropping the instance filter and grouping by model label — here `model_name` is per-lane
unique, so `sum by (model_name)` IS the per-lane aggregate). [D4][W1] Gauges must never go through
`rate()` (float gauges produce silently nonsensical results). [W5] Absent lanes have **no series at
all** (stale-marker semantics: a series not exported "will disappear from graphs at the times of
their latest collected sample"), so any aggregate is implicitly a sum over BOOTED lanes — resting
lanes contribute nothing, which is the honest reading of a `replicas: 0` fleet. [W5][D4]

## R3.3 Q3 — the repo-local aggregation paths

PromQL below is shape-correct, not a dashboard commit (research only). Today exactly one lane
boots (fn, `replicas: 1`), so every fleet sum currently equals the fn lane — that is the designed
behaviour, not a bug. [D7]

**(a) Native `/metrics` → query-time aggregate panels (the primary path).** Already wired:
`k8s.grafana.com/scrape` + `metrics.portNumber=8000` on every radiance pod (exactly two keys; a
third annotation is banned by test law), annotationAutodiscovery → job `radiance` (label fallback
`app.kubernetes.io/name`), remote-written to the central Prometheus; gpu joins the 15 s umbrella by
owner ruling. [D1][D2][D6] Does it exist today? The DATA does (once the owner's sync/exec receipts
close — U-16); the VIEW does not: the provisioned `radiance` dashboard is the upstream
`radiance.json` fetched by URL at rollout, and it filters **every panel** on `instance` +
`model_name` — no fleet-total panel exists anywhere. [D4][D5][D8] The queries that answer the
owner's ask:

```promql
# fleet (all booted lanes) decode throughput, tokens/s — the primary number
sum(rate(radiance:decode_tokens_total{job="radiance"}[$__rate_interval]))
# same, split per lane — model_name is lane-unique (served-id law R6)
sum by (model_name) (rate(radiance:decode_tokens_total{job="radiance"}[$__rate_interval]))
# instantaneous engine-self-reported variant (gauge; ~1 s window, aliasing at 15 s)
sum(radiance:decode_tokens_per_second{job="radiance"})
# fleet number-running
sum(vllm:num_requests_running{job="radiance"})
# per-user (per-running-request) decode share — the quotient the "product" really wants
sum(rate(radiance:decode_tokens_total{job="radiance"}[$__rate_interval]))
  / clamp_min(sum(vllm:num_requests_running{job="radiance"}), 1)
```

**(b) Router-side aggregate.** Dead end as shipped: the llama-swap chart carries no scrape
annotation, no ServiceMonitor, no metrics wiring (grep-clean across `charts/llama-swap/`), and its
test suites do not assert one; llama-swap upstream extracts per-response TPS from engine responses
(cf-105 [64], cited by cf-145) but exposes no Prometheus surface here. An aggregate at the router
would mean patching/running new exporter code — that is option (e) wearing a costume. Rejected.
[D10][D4]

**(c) Log-based (Loki Metrics-from-Logs).** Infrastructure exists with zero new parts: the shared
k8s-monitoring chart ships `podLogsViaLoki.enabled: true` (alloy-logs DaemonSet → central Loki), so
every radiance pod's stdout — boot prints and request lines — is already in Loki. [D6] LogQL metric
queries need a numeric label first (`| logfmt` / `| regexp` to extract, then `unwrap` — "label
filter expressions are the only expression allowed after the unwrap expression"), e.g. extract the
per-request `tok/s` and average it. [W6] But the semantics decide the verdict: the line is **per
finished request**, so `avg_over_time` over it yields the mean **per-user** rate (useful, and the
one number directly comparable to the log the owner reads [E6]) — NOT the lane throughput, which
would need summing `gen=` over the window and is strictly worse than the counter that already
exists; idle periods emit no lines at all (no zero-traffic heartbeat), so the stream silently
gaps exactly when the lane goes quiet. The boot prints (M, per-card pool) are one-shot lines — a
metric-from-logs "M series" would be an event-extraction curiosity, duplicating what
`receipt_gate.py` already adjudicates honestly. Verdict: viable side-dish for the per-request view
only; never the aggregate source. [W6][E6][D9]

**(d) The owner's worst-case custom panel — with the unit sanity.** This is (a) as a lab-owned
dashboard. The three numbers, then the product, with dimensions flagged:

| Panel | Query (from (a)) | Unit |
|---|---|---|
| Fleet decode tok/s | `sum(rate(radiance:decode_tokens_total[$__rate_interval]))` | tokens/s |
| Fleet number-running | `sum(vllm:num_requests_running)` | requests |
| Per-user tok/s | quotient above | tokens/s per running request |
| Literal product | tok/s × running | **tokens·requests/s² — NOT a quantity [A1]** |

The product of a per-lane rate and the lane's running count is dimensionally meaningless
**because the metrics tok/s is already the lane total** — it does not need multiplying by the
number of sessions to become aggregate; multiplying an aggregate rate by the session count
counts every session's throughput again (the same shape of error as the hypothetical TP2
double-count, self-inflicted at query time). The identity the engine itself draws is
`per-request tok/s × (their count) ≈ lane tok/s` — so if the intent behind "their product" was
"reconstruct the total from the per-thread figure", the right panel pair is (lane total) and
(lane total ÷ running), and their product reproduces the total tautologically. One more honest
caveat: prefill tokens are a separate counter family (bursty, chunked); a "total throughput"
panel should either show decode-only or add `rate(radiance:prefill_tokens_total[…])` as its own
series, never silently mix. [A1][E6][E7]

**(e) Tiny exporter sidecar.** Rejected fast: it would add a scrape target + series per lane, new
maintained code, and a pod-spec change (every radiance pod spec is under render-test watch, cf-161
C06's zero-pod-spec discipline) — all to re-expose numbers the engine already exposes natively and
the umbrella already scrapes. (a)+(d) make it pointless. [D1][D6]

## R3.4 Q4 — price and fit against the cf-145 doctrine

- **(a)/(d): zero new series.** Panels compute at query time over the existing `job="radiance"`
  target — the same ingest already paid for: the 15 s umbrella was ruled with its measured price
  (gpu-ai's identical move: **+7.4 % central ingest, 0.7 → 3 GB per 7 d**; gpu comparable-or-more),
  and the per-pod interval annotation stays banned. A side effect helps the new panels: at 15 s,
  the `$__rate_interval` floor drops ~4 min → ~1 min, so narrow-range rate panels get honest
  resolution faster. [D2][D6]
- **Recording rules (optional follow-on, cf-145's recipe): a handful of series per BOOTED lane.**
  Example `radiance:decode_tokens:rate5m = sum by (job, cluster, model_name)
  (rate(radiance:decode_tokens_total[5m]))` evaluated at 1 m → one series per lane, 1/4 the
  sample rate of a 15 s scrape (cheap next to the raw target), and it gives `last_over_time`
  "last known value" continuity across a lane going quiet (the cf-145 stat-panel pattern). Laws
  from its sources: rules never backfill missed evaluations, and remote-write delay argues for
  windows ≥ a few scrapes — so rules complement, never replace, the raw rate panels. New-series
  count is bounded and explicit (rule outputs × lane label values), the ONLY new series any
  recommended option adds. [D4]
- **(c): zero metric series** (LogQL computes at query time over already-ingested logs — the Loki
  path is on by default fleet-wide, so no new ingest either); cost is query latency on prose
  parsing, charged to Loki, not the metrics receiver. [D6][W6]
- **Resting-lane reality check:** series exist only while a lane is booted and scraped — 7 fleet
  releases, 1 target today; the aggregate is a sum over the booted subset, matching Prometheus
  staleness semantics ("disappear from graphs at … their latest collected sample"). A future
  scale-up (or the two new lanes' first boot) grows the sum with no dashboard change. The
  receipt-gate M figure stays the boot-capacity witness for each lane, orthogonal to throughput.
  [W5][D9]

## R3.5 Ranked options

| # | Option | Effort | Confidence | New series / price | What it cannot do |
|---|--------|--------|------------|--------------------|-------------------|
| 1 | **Lab-owned aggregate dashboard** (new inline-`json:` entry in `grafana.dashboards.inference`, e.g. `radiance-fleet`; leave the upstream `radiance.json` url entry untouched — no rebase duty) with the R3.3(a) queries + vLLM shape (no instance var, `sum by (model_name)`), cf-145 Q4 provisioning law | S (one dashboard JSON; owner loads it at grafana sync) | **High** — every series verified in engine source @ v2.4.1 + shipped dashboard; wiring already ruled and shipped [E2][E7][D1][D4] | **0 series**; query-time only | Show booted lanes only; gauges alias at 15 s; upstream radiance.json stays instance-filtered (blanking bug class stays there — separate overlay decision stays open per cf-145) |
| 2 | **+ recording rules** (`radiance:*:rate5m` @ 1 m, new PrometheusRule under `services/monitoring/prod/templates/` — cf-145 route) for last-known-value stats + cheaper panels | S–M (one manifest + rule tests) | High (documented pattern; cf-145 sources) | few series/lane, 1 m cadence — negligible vs +7.4 % ledger; no backfill | Cannot resurrect rate math across an absence window; gaps during pod absence |
| 3 | **Loki per-request tok/s panel** (Metrics-from-Logs on the `req … tok/s` line, regexp/unwrap) — per-USER rate, complements #1 | S (panel + one LogQL query) | Medium — line is engine prose (reformat risk), no idle lines, extraction needs care [E6][W6] | 0 metric series (logs already shipped) | Not a throughput source; duplicates `vllm:generation_tokens_total` badly; format churn |
| 4 | Router-side aggregate (llama-swap) | M+ | Low | — | No Prometheus surface exists in the shipped chart; would be new code at the router [D10] |
| 5 | Exporter sidecar | L | — | new target+series/lane; pod-spec churn | Redundant — everything it would export is already exported [E2] |

## R3.6 Contradictions and how to weigh them

- **"Engine prints tok/s" vs "engine prints per-card numbers".** Not a conflict: the tok/s line is
  per-request, the capacity prints are per-card, `/metrics` is the engine aggregate — three scopes,
  each documented (R3.1 table). Weigh the code comments over the receipts where they differ: they
  state the contract, the receipts are one build's values. [E5][E6]
- **Two throughput philosophies.** vLLM deleted its rate gauges (counter-only doctrine); radiance
  ships gauges AND counters and its own dashboard uses the counters. Keep radiance's counters as
  the panel source (same math vLLM's dashboards use), keep the gauges as an instant sanity read —
  do not average a 1 s window across a 15 s scrape and call it steady. [W1][E7][I2]
- **Gauge vs counter naming.** vLLM's colon-in-name style is inherited by radiance and is formally
  recording-rule territory per Prometheus's own naming guidance; it works everywhere here — noted,
  not actionable. [W1][D5]
- **Blind spot neither the engine docs nor the fleet dashboards cover:** every fleet number is a
  sum over BOOTED lanes, and this fleet is deliberately 6/7 resting — an aggregate that "looks
  dead" is the fleet being healthy. No metric fixes that; a stat panel showing
  `count(vllm:num_requests_running)` (lanes reporting) beside the sums is the honesty control
  cf-145's consensus asked for. [W5][D4]

## R3.7 Implications for the owner's direction decision

1. Nothing needs to be built in the engine or the pipeline for an aggregate — the ranked top option
   is one dashboard JSON; the plan's repo legs (C01–C07) are unaffected.
2. The "product" panel should be re-aimed: total tok/s + running + **per-user tok/s (quotient)**;
   the literal product is a unit trap (flag it in the panel title if kept). [A1]
3. Per-lane split comes free from `model_name` (lane-unique served ids); lane-labelling via
   `annotationAutodiscovery.pods.labels` (cf-145 Q4's `lane: app.kubernetes.io/instance` idea) is
   the legal wrapper lever if a pod-derived label is ever wanted — the third metrics annotation
   stays banned. [D4][D6]
4. If unbooted-lane history matters ("what was fn doing before"), only recording rules + Grafana
   last-known-value framing help; no option makes `rate()` render across absence. [D4][W5]

## R3.8 Open questions (round 3) — the owner's direction hinges on these

- **U-16 [owner exec — cheap, do first]** Close the loop the cf-145 O-1 left: with the v2.4.1 lane
  serving, `curl :8000/metrics | grep -E 'decode_tokens_per_second|decode_tokens_total'` (or Grafana
  Explore on job `radiance`) and confirm the target is live and both the counter and the two gauges
  appear at scrape time. (The acceptance-note pair-read verified the families on the 2026-11-15
  build; the v2.4.1 boot prints in EXPLORE show the process serving — the live per-scrape receipt
  for THIS pin is the one honest gap between "in the source at the pin" and "in the receiver
  today".) [D3][M2]
- **U-17 [owner ruling] Semantics of "product".** Keep the literal `tok/s × running` panel (with a
  units warning), or re-aim the ask to `total ÷ running` (per-user tok/s, the number comparable to
  the request log)? The research says the quotient is the meaningful one; the panel is one query
  either way.
- **U-18 [owner ruling] Where the aggregate lives.** (i) new lab-owned `radiance-fleet` dashboard
  (additive, no upstream rebase duty — ranked #1), (ii) inside a vendored radiance.json overlay
  (couples to cf-145's open overlay decision and its upstream rebase duty), or (iii) both. Plus:
  recording rules now (U-17 answer independent) or only when the fleet has ≥ 2 booted lanes.
- **Carried, unchanged:** all round-1/round-2 open items stay open (U-1…U-15); none is blocked by
  anything in this round.

## Round 3 sources

**Engine (radiance @ tag `v2.4.1`, all fetched and read 2026-12-02 from
`codeberg.org/StillDeadcode/radiance` raw):**
- [E1] `core/server/metrics.h` — header contract (vLLM label set `model_name`/`engine`; what is
  deliberately not emitted), registry fields incl. the rate gauges and the
  "exact totals behind the rate gauges" comment.
- [E2] `core/server/metrics.cpp` — `labels_ = {model_name, engine="0"}` (:88); `sample()` pulls the
  scheduler snapshot and `advance_to`s every counter (:141+); renders
  `radiance:prefill_tokens_per_second` / `radiance:decode_tokens_per_second` (:399-402).
- [E3] `core/sched/metrics.h` — `SchedMetrics` throughput fields: "tokens over wall time in a
  1-second decaying window (Scheduler::step_finished); the counters beside them are exact"
  (:160-165); step-ns contract (:67-72).
- [E4] `core/util/rad_util.cpp` — logger rank tagging: "Thread-local: the ranks' declare threads
  run concurrently and each tags its own lines" (:63-75), line shape `%s%s%s%s %s\n` =
  level+ranktag+module-msg (:140-152). Explains the `W[0] device:` receipts.
- [E5] `core/mem/vram_budget.cpp:364-374` — the `pool backs … %.1f full-length sessions` RAD_INFO and
  its comment ("a provisioning choice, reported, not warned about"); `core/engine_bringup.cpp` —
  the `cache can grow to … a card … sessions` boot print.
- [E6] `core/server/server.cpp:~1029-1045` — request-close line: `rate=(n_gen−1)/decode`,
  `" %.1f tok/s"`, and the verbatim comment "this request's share of what /metrics aggregates".
- [E7] `core/sched/scheduler.cpp` — `step_finished()` timing bracket (:3742+),
  `step_decode_tok_ += 1 + a` per row (:3582), `m_.decode_tokens += step_decode_tok_` (:3703).
- [E8] `docs/GUIDE.md` — endpoints table (`GET /metrics` (Prometheus), `/stats`, `/load`,
  `/diagnostics`, `/admin/fleet`, `/` dashboard); "Scrape /metrics with Prometheus (a
  Grafana dashboard is in deploy/grafana/)"; fleet docs pointer (`docs/MULTIMODEL.md`).
- [E9] `deploy/grafana/radiance.json` @ v2.4.1 — every panel query enumerated (labels used:
  `instance`, `model_name`, `position`, `depth`, `class`, `finished_reason` only; "Tokens per
  second" = `sum by (instance) (rate(radiance:decode_tokens_total[$__rate_interval]))`; Running/
  Waiting stats = `sum(vllm:num_requests_*)`; variables from `label_values(radiance:engine_steps_total, …)`).

**Web primaries (read 2026-12-02):**
- [W1] https://docs.vllm.ai/en/latest/design/metrics/ — metrics collected in the API-server
  frontend from EngineCoreOutputs; `model_name` label; `num_requests_running` gauge semantics;
  LoggingStatLogger 5 s engine-level line; throughput-gauge deprecation/removal history;
  multiprocess only for `--api-server-count > 1`.
- [W2] https://docs.sglang.io/docs/references/production_metrics — `sglang:gen_throughput` gauge
  (token/s, per server), `num_running_reqs`, explicit `*_per_gpu_total` naming for per-GPU
  counters, `sum by (model_name, …) (rate(...))` house aggregation idiom, "the gauge is summed
  over processes".
- [W3] https://huggingface.co/docs/text-generation-inference/reference/metrics — TGI exposes
  `/metrics` for performance/autoscale/bottleneck monitoring (batch gauges per backend shard).
- [W4] https://github.com/ggml-org/llama.cpp `tools/server/README.md` — `--metrics` opt-in
  Prometheus endpoint (default disabled), `--slots` per-slot endpoint.
- [W5] https://prometheus.io/docs/prometheus/latest/querying/basics/ — staleness ("disappear from
  graphs at … their latest collected sample"), lookback 5 m, gauge-vs-counter flavour warning on
  `rate()`, recording-rule pointer under slow-query guidance.
- [W6] https://grafana.com/docs/loki/latest/query/log_queries/ +
  https://grafana.com/docs/loki/latest/query/metric_queries/ — LogQL parsers/extract, `unwrap`
  rules ("label filter expressions are the only expression allowed after the unwrap"), log-range
  vs unwrapped-range aggregations.

**Repo / tickets:**
- [D1] `charts/radiance/values.yaml:352-384` — the cf-145 D-8 annotation pair (`scrape` +
  `portNumber` 8000, exactly two keys, job fallback `radiance`, path `/metrics`);
  `charts/radiance/tests/test_scrape_annotations.py` (ban list + "no ServiceMonitor/PodMonitor in
  any release shape" law; C07 umbrella teeth).
- [D2] `services/gpu/prod/values.yaml:3087-3113` — gpu umbrella `global.scrapeInterval: 15s`
  (ruling, price, per-pod-interval ban, `$__rate_interval` side benefit); gpu-ai precedent.
- [D3] `.agents/notes/radiance-on-target-acceptance.md:918-1006` — vllm+`radiance:` families
  live-verified by owner pair-read 2026-11-15 (§R15); curl smoke; job `radiance` target
  confirmation as owner manual sync (OE-2/OE-3); `/stats` 404-contingency law.
- [D4] `.agents/plans/2026/2026-11-cf-145-feat-radiance-grafana-metrics/RESEARCH.md` — the
  identity/churn analysis, `radiance:decode_tokens:rate5m` + `last_over_time` recipe, vLLM
  dashboard fetch (sum by model_name, no instance var), SGLang `gen_throughput` precedent,
  recording-rule caveats, O-1 (gauge existence — closed by [E2][E3][E7]), provisioning law
  (inline `json:` vs sidecar CM vs url entry).
- [D5] `services/monitoring/prod/values.yaml:685-691` — the engine dashboard ships as a URL entry
  pinned to tag v2.4.1 (re-fetched only at grafana rollout).
- [D6] `charts/k8s-monitoring/values.yaml:145-159` — `podLogsViaLoki` enabled fleet-wide (alloy-logs
  → central Loki); `services/monitoring/prod/values.yaml:18,57-59,291-292` — central Loki gateway.
- [D7] `services/gpu/prod/values.yaml` (radiance block) + `STATE.json` — fleet 7 releases, only fn
  `replicas: 1` (resting lanes render to zero pods → zero targets).
- [D8] cf-145 EXPLORE/plan receipts — every upstream-JSON panel filters `instance`+`model_name`
  (the blanking class); no fleet-total panel exists.
- [D9] `charts/radiance/tests/receipt_gate.py` + plan `## Boot-time receipts` — M is adjudicated
  boot-line capacity (D4/D5 laws: band record-only, parse repair); orthogonal to throughput.
- [D10] `charts/llama-swap/` grep — no metrics annotation/ServiceMonitor anywhere in the chart;
  cf-145 cites llama-swap's per-response TPS extraction (cf-105 [64]) as engine-side, not
  Prometheus-side.
- [M1] EXPLORE.md §"Live deploy receipts" — `W[0] device:` rank-tagged line; `I kv:` capacity
  prints; VRAM-per-card table (rounds 1–2 quote the same lines).
- [M2] EXPLORE.md — `finish=tool_calls prompt=… 117.1 tok/s …` request-close line; fn serving at
  76–171 tok/s on live traffic.

## Round 3 confidence per finding (peer review)

| Finding | Class | Conf. | Weakest point / what raises it |
|---|---|---|---|
| `/metrics` label set is exactly `{model_name, engine="0"}`; no per-worker series | SOURCED (engine, pinned tag) | 10/10 | Direct quotes [E1][E2]; U-16 adds the live echo |
| Counters are engine-aggregate; TP2 does not double-count | SOURCED (engine) | 9/10 | `step_decode_tok_` accumulation read in scheduler.cpp; the "once per step" claim rests on the single Scheduler-per-process architecture — the rank I/O is device plumbing, not metric reporting. U-16 closes it empirically |
| Log tok/s = per request; boot figures = per-card capacity; M = capacity ratio | SOURCED (engine comments verbatim) | 10/10 | The engine documents the relationship itself [E5][E6] |
| `radiance:*_tokens_per_second` gauges exist @ v2.4.1 (O-1 = yes) | SOURCED (engine) | 9/10 | Code + HELP text read today; live scrape echo = U-16 |
| vLLM/radiance sum-over-instances is safe; per-GPU series are the double-count trap | SOURCED (vLLM+SGLang docs) | 9/10 | Docs read today; radiance has no per-GPU series to trip on |
| Aggregate is zero-new-series over the existing scrape path | REPO + ENGINE | 9/10 | Assumes the owner sync/exec receipts pass (U-16, OE-2/OE-3 legs stay open per cf-161 deferred[]) |
| Product = unit trap; quotient = the meaningful third number | ARITHMETIC (dimensional) | 10/10 | Tokens·requests/s² has no consumer; the engine's own identity backs the quotient reading [E6] |
| Log-based path feasible but inferior as a throughput source | SOURCED (Loki docs) + repo | 8/10 | Robustness of regex-extracting prose is the stated risk; nobody has run the LogQL here |
| Router-side aggregate dead end | REPO (grep-clean) | 8/10 | Absence argument over `charts/llama-swap/`; upstream router metrics would be new code, out of shipped shape |
| Recording-rule price "negligible vs +7.4 %" | INFERRED from cf-145 ledger arithmetic | 7/10 | Rule series × 1 m cadence vs 15 s scrape; bounded and small by construction, but never measured on gpu yet |

---

## Round 4 — multi-agent KV session retention (2026-12-02)

Owner-ordered round (`agent-research`, executed 2026-12-03, after `plan_status: complete`;
the heading keeps the owner's ask date). Question: multi-agent KV/session retention on the
radiance fleet. Owner's observation, verbatim intent: the coord session hands a task to a
subagent and "completes its session"; the subagent works; when it returns to the coord, the
coord's conversation KV appears GONE (re-prefill, cold). Two candidate fixes to evaluate:
(1) "have the sessions stay in kv until it's full then age out"; (2) "keep a cache of
computed KVs in memory — the box has 256GB RAM". The recommendation must also say whether
BOTH / NEITHER / something-else fits. RESEARCH ONLY — the owner rules the direction after.

**Method note.** STORM pass with five lenses (engine-cache-semantics reader working the
radiance tree at the shipped tag; router-config auditor; OS-memory/reclaim auditor;
comparable-engine surveyor; live-metrics ledger keeper). Every engine claim was read
**today** from `codeberg.org/StillDeadcode/radiance` at tag `v2.4.1` (same pinned ref as
rounds 1-3): `core/mem/prefix.h`, `core/mem/kvtier.{h,cpp}`, `core/mem/hostarena.h`,
`core/config.cpp`, `core/rad_core.h`, `core/server/{metrics.cpp,oai.cpp,server.cpp}`,
`docs/GUIDE.md`. llama-swap claims from upstream `docs/config.example.yaml` (main, read
today) plus the repo's rendered golden router config. Comparable-engine claims from
primary docs/blogs read today. Live evidence: read-only TSDB reads
(`readonly-global-grafana`, uid `prometheus`) and `readonly-gpu-kubernetes` reads taken
this session ≈2026-12-03T08:10Z; prior-round [M] prints cited, not re-derived. Evidence
classes: **[E]** engine source @ v2.4.1 (read today), **[W]** web primary (read
2026-12-03), **[R]** repo file:line, **[M]** measured (boot prints / TSDB / k8s reads),
**[A]** arithmetic, **[I]** inference.

### R4.0 TL;DR (round 4)

1. **Option (1) is the shipped behaviour, near-verbatim.** The engine's prefix cache IS
   "stay until memory is wanted, then age out": a finished conversation keeps its VRAM
   blocks referenced with *"no idle threshold for leaving VRAM"*, and is additionally
   copied to a pinned host-memory tier *"as soon as the request that published it
   finishes"* [E-kvtier]. One caveat to the "forever" half: the engine's
   `--prefix-cache-ttl` defaults to **3600 s** — an unused cached conversation is dropped
   from any tier after an hour; `0` literally means "keeps it until the memory is wanted"
   [E-cfg][E-rad]. Minutes-long child tasks never reach the TTL, so today it is inert for
   the owner's pattern.
2. **Option (2) is already built — it is what `RADIANCE_PREFIX_CACHE_MIB` is.** The host
   tier *is* the computed-KV cache the owner describes: pinned host slots holding
   finished conversations' KV, restored over PCIe instead of re-prefilling [E-kvtier]
   [E-hostarena][E-cfg]. The serving lane authors 4096 MiB of it [R-env]. "Keep a cache
   of computed KVs in memory" = raise that one env value — there is no second cache to
   add, and the engine *refuses* the idea one tier lower: `--prefix-cache-dir` /
   `--prefix-cache-disk-mib` were removed ("the prefix cache is kept in VRAM and host
   memory only") [E-cfg].
3. **The prime suspect — router idle-unload — is ruled out twice.** Radiance lanes are
   llama-swap `peers:` entries: the router routes to them and never supervises their
   processes, so no TTL can unload them [W-ls][R-hop]; and the rendered router config
   additionally ships `globalTTL: 0` + per-model `ttl: 0` (never auto-unload) even for the
   locally supervised models [R-golden].
4. **The OS-swap angle is measured dead.** Node `gpu` has **SwapTotal = 0**,
   `pswpin`/`pswpout` rates 0, `MemAvailable` ≈ 77.3 GiB [M-live4]. With no swap device,
   the refused swap-lock (round 2) cannot be pushing KV-tier pages out; the D18
   LimitMEMLOCK drop-in stays valuable insurance, but it is not this fix.
5. **What the live numbers actually show is a healthy prefix cache.** Over the last 3 h
   on the serving lane: attn hit-rate peak **0.963**, linear hit-rate peak **0.951**,
   **93.6 %** of prompt tokens served from cache, KV-pool utilisation peak **0.38** —
   under the ~75 % cliff the engine itself documents [E-prefix][M-live4].
6. **The dominant cold-return mechanism in the measured window is engine-process
   replacement, not eviction policy.** Nine radiance engine generations appear in the TSDB
   over 24 h (`count(count_over_time(up[24h]))` = 9); the current serving pod started
   2026-12-02T23:42Z [M-live4]. The prefix tiers and checkpoint store are process memory —
   *"Nothing goes to disk"* [E-kvtier] — so every lane restart wipes every session's KV.
7. **Verdict on the owner's two options: NEITHER as new work.** (1) is the current
   eviction policy (with the 1 h TTL caveat), (2) is the current architecture (the budget
   just sits at 4 GiB). The something-else that fits this deployment is **restart
   discipline + tier sizing + client-side prefix hygiene**, in that order (§R4.6).

### R4.1 Q1 — mechanism truth: how conversation KV survives (or not) between turns

**(a) The radiance engine** — the retention machine, from the shipped tag, top to bottom:

- **Identity**: full-attention KV is cached in *content-hashed, chained* 16-token-entry
  blocks (128-bit hash, a block's identity includes its whole prefix; token compare on
  lookup makes a wrong hit impossible); linear-attention state rides separate
  *checkpoints* every `checkpoint-interval` (4096 on this lane) with a
  `geometric-backoff` retention ladder [E-prefix][E-guide]. Hits are byte-prefix
  matches on prompt **tokens** — a radix tree would say the same: any divergence point
  cuts reuse from there.
- **Eviction**: *"LRU eviction and copy-on-write on fork"* [E-prefix]. *"There is no idle
  threshold for leaving VRAM: a clean entry costs nothing to keep until the memory is
  wanted and nothing to release once it is"* [E-kvtier]. So "stay until full, then age"
  is not a proposal — it is the design line.
- **Host tier = the computed-KV cache**: *"Copy on idle, free on demand. An entry is
  copied to host memory as soon as the request that published it finishes, and its VRAM
  copy is kept… one that returns later is restored from host and keeps the host copy, so
  its next turn copies only the tokens that turn added"* [E-kvtier]. The tier arena is
  *"fixed-size slots of pinned host memory… every byte is a PCIe transfer endpoint"*
  [E-hostarena]; a slot holds *every rank's shard end to end* [E-kvtier Config] — which
  makes the lane's own boot print arithmetically exact: 4096 MiB ÷ 284,812 tokens =
  14.73 KiB/token = 2 × 7.36 KiB [M][A]. A full tier drops "the least valuable
  host-only entries, one per copy refused: older, or as old and deeper in their chain"
  [E-kvtier] — the recurring `W kv tiers: 2224 entries … host tier … is full` [M] is
  exactly that warning (kvtier.cpp:365) firing under real traffic.
- **TTL / expiry**: `--prefix-cache-ttl S` — *"seconds a cached conversation no request
  uses is kept, in VRAM or host memory (default 3600). 0 keeps it until the memory is
  wanted"* [E-cfg]; `prefix_cache_ttl = 3600` in the shipped defaults [E-rad]; the fleet
  authors **no** TTL env anywhere (grep of the gpu values + FORM: zero hits), so the
  serving lane runs the 1 h default [R-env]. Expiry walks "from the tip inwards… a
  shared system prompt outlives its readers" [E-prefix].
- **Session / pin concepts**: the engine has a *session table* but **no pinning**. Chat
  requests may carry OpenRouter's `session_id` string — "used only as a label on
  /sessions and the dashboard" — and the Anthropic shape labels sessions from
  `metadata.user_id` ("Claude Code puts its session there") [E-oai]. `GET /sessions` and
  `DELETE /sessions/:label` exist; the DELETE calls `release_session(label, id,
  keep_tokens)` and its doc names the owner's exact use case: *"a client that deleted
  it, or replaced everything past a prefix (a compaction) and knows the rest is dead"*
  [E-prefix][E-server]. OpenAI's `prompt_cache_key` is explicitly **inert** (ignored) in
  this engine [E-oai]. Nothing in the config surface pins or exempts a session from LRU.
- **Hybrid-model caveat (this model)**: qwen4exp is a hybrid (13 full-attention layers of
  48) — a reusable conversation needs BOTH its attention blocks AND a reachable linear-state
  checkpoint; *"Once a block was lost for good… this walks every session's chain and
  gives up what nothing can hit"* (`sweep_dead`) [E-prefix]. The snapshot store is a
  separate pinned-host arena (`--checkpoint-slots` auto; the lane ledger prints
  ~8.9 GiB total, ~113.5 MiB per Flash-Next slot [R-env2]) and *"There is no tier below
  the store; a retired snapshot is gone"* [E-prefix].
- **The capacity law the owner should know**: *"The cache holds a KV reference on every
  block it indexes, so pool demand scales with live sessions, not running requests. Hit
  rate falls off a cliff with pool utilisation: intact below about 75 %, half gone by
  about 81 %, and zero once the sessions no longer fit, because each turn evicts the
  prefixes the next one needs. Output is unaffected; TTFT grows 10-100x. A context of T
  tokens occupies about 1.8 × T pool-tokens"* [E-prefix]. Leading indicators shipped:
  `radiance:prefix_cache_evictions_total` ("Above ~75% pool utilisation the cache starts
  evicting prefixes the next turn wants"), `vllm:gpu_prefix_cache_hit_rate`,
  `radiance:linear_prefix_cache_hit_rate`, `radiance:prefix_cache_expired_total`
  [E-m][E-met].
- **No disk tier for KV — deliberate**: *"Nothing goes to disk: a disk tier would be
  written at the prefill rate to save re-prefills only for what outgrows VRAM and host
  memory together"* [E-kvtier]; the old disk flags are hard-refused [E-cfg]. The
  `disk-tier` line in GUIDE.md names the *weights* tier + parked models [E-guide] — the
  n-gram disk tier is likewise a different machine (round 2).

**(b) The llama-swap router — ruled out, twice over.** Upstream: `globalTTL` defaults to
`0` ("never automatically unload"), per-model `ttl` is tri-state (`-1` inherit, `0`
never, `>0` idle-seconds), and `peers:` entries are foreign servers whose models the
router only *routes* to — llama-swap starts and stops only models it supervises
[ls-doc §globalTTL/ttl/peers]. In this deployment the radiance ids arrive exclusively
over peers hops (`peers.radiance*` → cluster-DNS of each lane's Service) [R-hop], so no
router TTL could unload the engine; and the rendered golden config ships `globalTTL: 0`
with every local model at `ttl: 0` anyway [R-golden]. The engine pods are ordinary
Deployments whose lifetime belongs to ArgoCD, not the router. **The "coord idles →
router swaps the lane → cache gone" chain does not exist here.** (The engine-side
analogue — a process replacement wiping the cache — does, and §R4.5-R4 measures it.)

### R4.2 Q2 — the OS-level swap angle: priced, and dead for this node

Round 2 established the mechanics: `mlock2` on the pinned ranges fails (RLIMIT_MEMLOCK
8 MiB, cap inert under `runAsUser: 65532`), the engine proceeds anyway ("the range is
used all the same"), and *"a reclaimed page makes the driver evict and restore every
queue of the process"* [M][E-round2]. The KV host tier and the checkpoint store are
allocated exactly like those pinned ranges [E-hostarena], so a reclaim storm would tax
them too — through queue-evict/restore latency, **not** through data loss (the bytes
stay in RAM; a swap-out would need a swap device).

The node today, measured this session [M-live4]:

| Read (node `gpu`) | Value | Meaning |
|---|---|---|
| `node_memory_SwapTotal_bytes` | **0** | no swap device exists at all |
| `rate(node_vmstat_pswpin/pswpout[15m])` | 0 / 0 | nothing has paged anywhere |
| `node_memory_MemAvailable_bytes` | 82,992,656,384 ≈ **77.3 GiB** | reclaim is nowhere near |

With `SwapTotal = 0`, "swappable" anonymous pages cannot be paged out — kernel reclaim
can take clean page cache, not the engine's anonymous tier bytes. So between two agent
turns there is *no mechanism* by which the OS evicted the coord's KV. The D18
LimitMEMLOCK=infinity drop-in (already RULED, owner-executed leg) changes the
mlock-success print and hardens the node against a future swap-enabled config, but it
**cannot change KV residency here** — there is nothing for it to protect against today.
Price: one node reboot window, zero KV-return improvement. [I: the k3s restart it
requires is itself a full KV wipe for every lane — schedule it OUT of agent waves.]

### R4.3 Q3 — Option 1 ground truth: "stay in KV until full, then age out"

(a) **Already the shipped behaviour** when the cache is under no pressure: LRU-only
eviction, no idle threshold in VRAM, copy-to-host at finish, TTL 3600 s unused [E-kvtier]
[E-cfg]. The owner's phrase differs from the default only in the TTL's 1 h ceiling;
minutes-long child tasks never see it. (b) **The knob to make it literally true**:
`--prefix-cache-ttl 0` on the lane [E-cfg] — but the FORM authors no such env today;
adding it means a new opts arm in `charts/radiance/values.yaml` and every lane's
absence-law re-check [R-form, EXPLORE §5]. Given the measured hit rates (§R4.5) the TTL
is not biting; the honest expectation from this knob is **≈ zero** for the observed
pattern. (c) **What breaks when several agent sessions co-share the lane**: the
capacity law [E-prefix] — pool demand ∝ live sessions; one T-token context costs ≈ 1.8 ×
T pool-tokens (this hybrid); at 4096 MiB the host tier holds ≈ 509 k tokens ≈ **17
conversations of 30 k** at i4r (284,812 at the i8 lane's print [M][A]); the engine keeps
working through churn but past ~75 % pool utilisation "each turn evicts the prefixes the
next one needs" and TTFT inflates 10-100×. The 2026-11-30 boot already logged
`W kv tiers: 2224 entries … host tier … is full` under real traffic [M] — co-tenancy
pressure is real at 4 GiB even while hit rates stay high, and the fleet runs OTHER
traffic on the same lane (open-webui et al. route through the same peer).

### R4.4 Q4 — Option 2 ground truth: host-RAM computed-KV caches

**Radiance already ships the whole idea** — that is what §R4.1(a)'s host tier is. What
comparable engines do, for the sizing argument:

- **vLLM** `OffloadingConnector` / `SimpleCPUOffloadConnector`: offloads *completed* KV
  blocks to pinned CPU DRAM (default 8 GiB pool in the simple connector), async DMA
  beside compute, LRU/ARC eviction, hits promoted back to GPU on demand; ROCm supported;
  a 2026 tiering extension adds fs/object/P2P secondary tiers staged through host
  [W-vllm-docs][W-vllm-blog1][W-vllm-blog2]. (The brief's `vLLM#23270` pointer resolves
  to an unrelated TPU-docker PR when fetched today — the intended class is this
  connector family [W-pr23270].)
- **SGLang HiCache**: L1 GPU / L2 host / L3 external storage over a radix tree;
  `--hicache-ratio 2.0` (host = 2× the GPU pool) or `--hicache-size` GiB; write policies
  `write_through`/`write_back`/`write_through_selective`; hybrid GDN models keep a second
  host pool for recurrent states; **L1/L2 are private per instance — "Host memory cannot
  be pooled across instances or across hosts, not even for two instances on the same
  node"** [W-sgl-best][W-sgl-design]. Session-aware eviction (below, §R4.5e).
- **llama.cpp** (master today): prompt cache `-cram/--cache-ram` budget default **8192
  MiB**, plus `--cache-idle-slots` (default ON: an idle slot's KV is saved to the prompt
  cache when a new task arrives) and `--cache-reuse` for prefix drift [W-llamacpp]. The
  same "keep idle sessions' KV under a RAM budget" shape, in-process.
- **TGI**: token-classifier cache with CPU backup (prefix-cache variant) — same tiering
  direction at the other end of the industry [W-round3-family]. (Not re-fetched today;
  cited for shape only.)

**Bandwidth vs re-prefill arithmetic** (serving lane = radiance-i4r: i4r, TP2, measured
prefill band 887-2185 tok/s [M]; PCIe Gen4 x16 ≈ 31.5 GB/s theoretical / ~25 GB/s
realistic one direction, Gen5 ≈ 63 [W-pcie]; the R9700s are Gen5-capable devices in a
VM — pass-through generation NOT verified, so the box prices Gen4 numbers as the
pessimistic case [I]):

```
Typical coord context T = 30,000 tokens, one return-from-child turn
  KV bytes      30,000 tok × 4.12 KiB/token [round1 A1]  = 120.7 MiB per rank (×2 ranks)
  Host-tier restore   120.7 MiB ÷ 25 GB/s ≈ 4.8 ms per card; + one checkpoint slot
                      (≈ 113.5 MiB [R-env2]) ≈ +4.5 ms  →  ≈ 10-15 ms total [A]
  Re-prefill          30,000 ÷ 2185 tok/s = 13.7 s ;  30,000 ÷ 887 = 33.8 s  [M][A]
  → restore is ~1,000-3,400× cheaper; the engine states the same ratio qualitatively:
    "Restoring a 200K-token prefix over PCIe takes a fraction of a second;
     re-prefilling it takes minutes" [E-kvtier].

Tier capacity per budget (lane slot = both ranks' shards, [M]-verified identity):
  i8  lane: 71,200 tokens / GiB  (4 GiB = 284,812 printed [M])
  i4r lane: 127,300 tokens / GiB (4 GiB ≈ 509 k tokens ≈ 17 × 30 k conversations) [A]

Lane-wide prefix-hit dividend (measured, 3 h window): 115.5 M of 123.4 M prompt tokens
served from cache = 93.6 % [M-live4]; uncached that volume is 56,000-139,000 prefill
seconds against a 10,800 s window — the tier is the only reason the lane serves at all.

Raising the budget 4096 → 16384 MiB (+12 GiB pinned host): +1.53 M tier tokens ≈ +51
coord-sized conversations; cost is +12 GiB inside the pod's 110 Gi envelope against the
owner's cf-160 Q9 host ledger and the driver pinned ceiling (RAM − RAM/64 − 1.5 GiB);
the 256 GB premise is moot — see §R4.5-R3 (node reports 143.8 GiB) [A][R-ledger].
```

**Does radiance have "an equivalent already"?** Yes — `--prefix-cache-mib` *is* it; the
host KV-stream mirror (round 2's `RAD_MEM_HOST_MAPPED` mirror, `core/kvstream/*`) is a
DIFFERENT machine for LONG-context KV streaming (active sequences, `--kv-resident`),
and when a KV group streams the prefix-cache host tier is turned OFF [E-kvtier][round-1
S5 §3.8] — so the streaming mirror and this retention tier are mutually exclusive per
lane. The disk n-gram tier is unrelated to KV.

### R4.5 Q5 — the something-else space, item by item

- **(a) Router keep-alive/pinning — moot.** Peers are never unloaded and TTLs are 0
  (§R4.1b). Nothing to configure; do not add.
- **(b) Bigger prefix-cache budget — the one config lever with real leverage.** §R4.4
  arithmetic: +12 GiB ≈ +51 agent conversations of tier room. Limits: it must stay
  inside the 110 Gi pod envelope + host ledger (owner-owned Q9 math); it does NOT touch
  the VRAM 75 % cliff (pool-side room is a separate ledger the boot prints as the M/N
  lines) and does not survive restarts.
- **(c) Session affinity across lanes — already de-facto, one hop per lane.** Each
  served id rides exactly one peers hop to one lane's Service (routing table fact
  [R-hop]), so a conversation hitting the same model id returns to the same engine while
  that pod exists. The day two lanes serve the same class, the router has NO cross-lane
  cache awareness — SGLang's "host memory cannot be pooled … not even for two instances
  on the same node" applies here too [W-sgl-best]: lane 2 never sees lane 1's KV. Keep
  agent traffic on ONE lane per model id (the catalog already does).
- **(d) Client-side prefix stability — the second real lever, zero engine cost.** Hits
  are token-prefix hashes; the industry rule is identical across OpenAI/Anthropic docs
  read today: one changed token at position k kills reuse from k onward; a volatile
  system-prompt line ("a timestamp, a 'today is' line") can cut reuse to ~0
  [W-oai-guide][W-oai-201]. And **compaction is a documented cache killer**: OpenAI's
  caching guide tells builders to "carefully consider the impact of caching from context
  engineering techniques like compaction" [W-oai-201], and radiance's own
  `release_session` doc names the same event ("replaced everything past a prefix (a
  compaction) and knows the rest is dead") [E-prefix]. The owner's pipeline DOES
  compact coord sessions — so a coord returning to a compacted transcript has, by
  construction, a new prefix; NO engine-side retention can save that turn. What the
  engine DOES offer (today, unused): pass `session_id` on every request (labels the
  conversation on `/sessions` + dashboard), and `DELETE /sessions/:label?keep_tokens=…`
  right AFTER a compaction so the dead chain stops squatting the 4 GiB tier instead of
  ageing out by LRU/TTL. `prompt_cache_key` is inert here — do not build on it [E-oai].
- **(e) Engine session/pin APIs — label-only, no pin.** §R4.1(a). The feature class the
  owner is reaching for exists in the industry as *session-prioritised eviction, not
  pinning*: SGLang's session-aware Unified Radix Cache takes a `session_id`, registers
  each turn's reusable leaves, and evicts unreferenced KV before referenced KV
  ("soft protection, not memory pins"; measured 2.9-16.6 % lower TTFT under pressure),
  plus a `state_cost` policy purpose-built for hybrid-model agent workloads
  [W-sgl-session][W-sgl-unified]. Radiance has no equivalent knob; at most it is an
  upstream feature request, not a lab config.
- **The one that the measurements actually finger — engine restarts = total wipe.** The
  tiers + checkpoint store are pinned-process memory; nothing persists [E-kvtier].
  Measured: 9 radiance `up` series over 24 h; pod names span two i4r ReplicaSets plus the
  fn-era ReplicaSets; the serving pod started 2026-12-02T23:42Z; the router pod and the
  i4r Deployment are ~31 h old [M-live4]. Every generation boundary = every conversation
  cold, exactly the observed symptom. Cause (owner's lane-swap rollout vs eviction vs
  sync churn) is NOT readable read-only — U-27 asks the owner.

### R4.6 Ranked options + the single recommendation

| # | Option | Effort | Confidence | Price | What it CANNOT do |
|---|--------|--------|------------|-------|-------------------|
| O1 | **Restart discipline**: take lane/lane-swap rollouts (and the D18 k3s leg) OUT of agent waves; say so in the runbook | process only | high (the wipe is measured, [M-live4]) | zero | steady-state eviction churn; compaction misses |
| O2 | **Observability first**: panels/alerts on `radiance:prefix_cache_evictions_total`, `vllm:gpu_prefix_cache_hit_rate`, `radiance:linear_prefix_cache_hit_rate`, `vllm:kv_cache_usage_perc` (all already in the TSDB, 15 s scrape) — cf-145 dashboard is upstream-pinned, so a lab-owned view | small (cf-145 pattern) | high | ~0 ingest | fix anything by itself |
| O3 | **Raise `RADIANCE_PREFIX_CACHE_MIB` 4096 → 16384** on the serving lane (+12 GiB pinned host ≈ +51 × 30 k-conversation tier room) | one env line + receipt boot-read | med-high | +12 GiB host inside the 110 Gi pod ledger (owner Q9 math re-read); boot line changes a receipt-gate-read print | restart wipes; compaction misses; the VRAM 75 % cliff (different ledger) |
| O4 | **Client-side prefix hygiene + `release_session`** after compaction; pass `session_id` labels | OpenCode-side integration | med (mechanism certain, gain workload-bound) | zero infra | saves the first post-compaction turn (nothing can); engine restarts |
| O5 | **`--prefix-cache-ttl 0`** (literal "until memory wanted") — needs a NEW chart FORM arm + absence-law re-check | chart change | low value at defaults (1 h ≫ minutes-long gaps) | one lane env + test-lane work | anything the TTL doesn't cause (measured: expired 71.5 k entries/3 h are hour-idle entries, not the agent pattern) |
| O6 | **Upstream ask**: session-referenced eviction priority (SGLang `session_id` soft-protection / `state_cost` class) | upstream engine work | low locally | n/a | it isn't shippable here today |
| — | *Router keep-alive/pinning (Q5a)* | — | ruled out §R4.1b | — | — |
| — | *OS swap residency / D18-for-KV (Q2)* | — | ruled out §R4.2 (no swap exists) | — | — |

**Recommendation (one path): O1 + O2 now (free, aimed at the measured wipe), then O3 as
the single config move if the owner wants co-tenancy headroom; O4 whenever OpenCode-side
integration is cheap; O5 only if hour-scale idle sessions matter; O6 as a wish.**

**Verdict on the owner's two: NEITHER as new work — the box already ships both.** (1)
"stay in KV until full then age out" is the engine's written eviction policy (LRU, no
idle threshold; a 1 h unused-TTL on top that minutes-long child tasks never reach); (2)
"keep a cache of computed KVs in memory" is exactly `--prefix-cache-mib`, already ON at
4 GiB with instant PCIe restore (~10-15 ms vs 13.7-33.8 s re-prefill for a 30 k-token
coord context). What the owner actually observed is best explained by the *something
else*: the engine process being replaced under the conversation (9 generations in the
last 24 h — the lane-swap rollout window), with compaction as the standing per-turn
killer for the coord specifically, and tier churn as the pressure under big agent waves.
The premise gap on "256 GB" is noted: node `gpu` reports capacity == allocatable
150,805,900 Ki ≈ **143.8 GiB** [EXPLORE §2; re-confirmed via MemAvailable + 77 GiB free
now]; a tier raise budgets against THAT number, not 256 GB [M][I: 256 is plausibly the
DIMM total the VM doesn't see].

### R4.7 Contradictions and how to weigh them

1. **93.6 % lane hit rate vs the owner's "KV gone"** — not a contradiction at the lane
   aggregate; they are different populations: the aggregate counts all traffic (many
   short warm-prefix calls), the owner feels the coord's specific turn after
   compaction/after a pod generation. Weigh: trust the counters for the fleet, the
   owner's senses for the per-session pattern; U-27/U-31 split them.
2. **GUIDE.md's `disk-tier` line ("Directory for prefix-cache disk tier and parked
   models") vs `kvtier.h`/`config.cpp` ("the prefix cache has no disk tier"; disk flags
   hard-refused)** — weigh code at the pinned tag over the guide prose: no KV disk tier
   exists in 2.4.1 [E-guide vs E-kvtier][E-cfg].
3. **Owner's 256 GB vs node-reported 143.8 GiB** — the node's own capacity/allocatable
   and the free-memory read are the operating truth; U-28 confirms the hardware story.
4. **Brief's llama-swap "prime suspect" vs the shipped config** — golden config + peers
   semantics retire it; kept in R4.1b so nobody re-litigates from the general
   llama-swap-docs story (which is true of *supervised* models, not this shape).
5. **Round 1's "a larger --host-pool-mib gives the cache more" boot hint vs [S5] §3.8
   "host-pool-mib sizes the experts' tier and cannot make room"** — re-confirmed in the
   engine text read today: the host tier sizes off `prefix-cache-mib`; host-pool is the
   experts ledger [E-cfg]. The boot hint is about VRAM freed by expert tiering. (Round 1
   §6.1 read stands.)

### R4.8 Implications for the owner's direction

- No chart change is required to "keep sessions in KV" — the lane already does; the
  conversation should be about (i) *restart windows*, (ii) *tier size*, (iii) *client
  prefix discipline*, in that order.
- If O3 lands, the boot prints change (`kv tiers:` line + memory ledger) and
  receipt-gate/M-prints must be re-read as usual; the i4r lane already carries a
  predicted-refuse receipt (D24) — don't conflate.
- The compaction interaction is structural: every coord compaction is a cold prefix by
  definition; if the owner wants "child task without losing the coord's cache", the
  invariant to protect is *coord transcript append-only across the child's lifetime*
  (defer compaction past the return), not any engine knob [I, grounded in E-prefix +
  W-oai-201].

### R4.9 Open questions (round 4) — the owner's decision points

- **U-26 [owner, cheap]** Did the D18 LimitMEMLOCK drop-in land? Post-leg receipts
  (boot warning gone, `VmLck > 0`). Insurance, not this fix — and its k3s restart is
  itself a full KV wipe: schedule it deliberately.
- **U-27 [owner, the root-cause question]** What produced the ~9 radiance engine
  generations in the last 24 h (fn→i4r rollout + lane adds planned, or evictions /
  sync churn / OOM)? Each generation cold-starts every conversation. If any were
  unplanned, root-cause THAT before tuning retention.
- **U-28 [owner]** Premise check on RAM: the owner says 256 GB; the node reports 143.8
  GiB capacity == allocatable. Is 256 GB the host's DIMM total (VM sized lower), or is
  the VM memory raisable? Tier sizing budgets against the node number.
- **U-29 [owner ruling]** Tier sizing: raise `RADIANCE_PREFIX_CACHE_MIB` on the serving
  lane (4096 → 16384 recommended shape = +12 GiB ≈ +51 × 30 k conversations)? Who
  re-derives the 110 Gi pod / 24 GiB expert pool / pinned-ceiling ledger — that math is
  owner-owned (cf-160 Q9).
- **U-30 [owner ruling]** TTL: keep the 3600 s default (recommended — measured
  expired-rate is hour-idle traffic, not the agent pattern), or author a
  `RADIANCE_PREFIX_CACHE_TTL` FORM arm (new opts arm + every lane's absence law)? Do
  coord sessions ever legitimately idle > 1 h mid-plan?
- **U-31 [owner, one wire-capture settles it]** OpenCode prefix hygiene: two consecutive
  coord requests differ only by appended content (system prompt byte-stable), and does
  compaction fire between the spawn and the return? Engine affordances if acting:
  `session_id` on requests, `GET /sessions`, `DELETE /sessions/<label>` with
  `keep_tokens` after compaction, `/reset_prefix_cache` as the blunt instrument.
- **U-32 [owner, forward-looking]** Multi-lane: cross-engine KV pooling does NOT exist
  (per-instance private tiers, same in SGLang's docs); keep same-model-id traffic on one
  lane (routing already does) or accept cold returns when lanes swap. Any plan to boot a
  second lane for agent traffic should treat this as a design constraint, not a bug.

### Round 4 sources (all read 2026-12-03)

**Engine (radiance @ tag `v2.4.1`, `codeberg.org/StillDeadcode/radiance/raw/tag/v2.4.1/`):**
- [E-prefix] `core/mem/prefix.h` — chained content-hash blocks, "LRU eviction and
  copy-on-write on fork" (:4-5); Sizing/cliff paragraph (:31-40, "1.8 × T pool-tokens",
  75 %/81 %, "TTFT grows 10-100x"); monitoring paragraph (:42-46); checkpoint policies +
  `geometric-backoff`; `CheckpointSlots` auto sizing; `SessionRelease` +
  `release_session` doc ("a compaction … knows the rest is dead"); `expire()` ("conversations
  expire from the tip inwards and a shared system prompt outlives its readers");
  `sweep_dead`; `demotable`; "There is no tier below the store".
- [E-kvtier] `core/mem/kvtier.h` — header: "where a finished conversation's KV is kept…"
  (1-6); "Copy on idle, free on demand…" (8-16); host tier full → drop least valuable,
  "Nothing goes to disk… Every entry also expires after --prefix-cache-ttl seconds"
  (20-26); "no idle threshold… Restoring a 200K-token prefix over PCIe takes a fraction
  of a second; re-prefilling it takes minutes" (28-30); one-rank-per-slot addressing;
  `Config { host_cap_bytes, entry_bytes, ckpt_bytes, ckpt_slots, block_tokens }`;
  TierJob kinds. `core/mem/kvtier.cpp:365` — the live "host tier … is full of context
  used more" warning (matches the [M] print).
- [E-hostarena] `core/mem/hostarena.h:1-14` — "fixed-size slots of pinned host memory",
  "Pinned, because every byte is a PCIe transfer endpoint", run-batching transfers.
- [E-cfg] `core/config.cpp` — `--prefix-cache-mib` help "copy finished conversations' KV
  to host memory… A full tier drops its least recently used entries. 0 is off. Off
  while a KV group streams" (:146-150); `--prefix-cache-ttl` "default 3600. 0 keeps it
  until the memory is wanted" (:151-153); removed disk flags (:941-949);
  `--checkpoint-slots/--checkpoint-policy` (:226-242, :1017-1048); `--weights-disk-tier`
  (:142-145). [E-rad] `core/rad_core.h` defaults: `prefix_cache_mib = 0 /* off */`
  (:1148), `prefix_cache_ttl = 3600` (:1151), `checkpoint_policy = "geometric-backoff"`
  (:1136), `checkpoint_slots = -1 (auto)` (:1112).
- [E-oai] `core/server/oai.cpp` — `kInert` incl. `prompt_cache_key`, `cache_prompt`,
  `n_cache_reuse` (:306-313); `session_label_of` (:489-497); `session_id` label "OpenRouter's
  … used only as a label on /sessions and the dashboard" (:1015-1019); Anthropic
  `metadata.user_id` "Claude Code puts its session there" (:4390-4397).
- [E-server] `core/server/server.cpp` — routes `/sessions` GET (:231), `DELETE
  /sessions[/:label]` (:252-255); `handle_messages` label wiring (:1634-1646).
- [E-met] `core/server/metrics.cpp` — hit-rate gauges + cached-token counters
  (:336-344, :544-552); evictions/expiries counters + "Above ~75% pool utilisation the
  cache starts evicting prefixes the next turn wants" (:556-566);
  `prefix_cache_ckpt_evictions_by_reason_total` (:577-580).
- [E-guide] `docs/GUIDE.md` — options table `disk-tier` (:106), `prefix-cache-mib`
  "Host RAM budget for evicted prefix-cache blocks & checkpoints" (:137); "Full-attention
  blocks are content-hashed for prefix reuse; linear-attention states checkpointed"
  (:157); endpoints incl. `/sessions`, `/sessions/:label`, `/reset_prefix_cache`
  (:181-182). (Tag-tree census via the Codeberg API, 894 blobs.)

**Web primaries [W] (read 2026-12-03):**
- [W-ls] llama-swap `docs/config.example.yaml` (main) — `globalTTL` default 0 "never
  automatically unload" (:186-189); `unloadTimeout` (:191-196); per-model `ttl`
  tri-state (:505-511); `peers:` semantics (:951-987). Repo twin:
  `skills/llama-swap` "Separate Deployments (llama-swap only routes)… no swapping".
- [W-vllm-docs] docs.vllm.ai `features/kv_offloading_usage` — OffloadingConnector CPU
  pinned tier + tiering secondary tiers; ROCm note; hybrid partial-tail reuse.
  SimpleCPUOffloadConnector source (main): `DEFAULT_CPU_CAPACITY_BYTES = 8 GiB`.
- [W-vllm-blog1] vLLM blog 2026-01-08 "Inside vLLM's New KV Offloading Connector"
  (preemption-avoidance motivation, async CPU backend); [W-vllm-blog2] blog 2026-09-10
  "Tiered KV Cache Offloading in vLLM" (host-centric cascade).
- [W-pr23270] github.com/vllm-project/vllm/pull/23270 — fetched: "Reduce VLLM TPU docker
  image size" — unrelated to KV; recorded as a pointer correction.
- [W-sgl-best] docs.sglang.io HiCache best practices — hicache-ratio 2.0 default,
  hicache-size, write policies, hybrid second host pool, "Host memory cannot be pooled
  across instances or across hosts, not even for two instances on the same node".
- [W-sgl-design] docs.sglang.io hicache_design — L1/L2/L3 model, write policies.
- [W-sgl-session] docs.sglang.io session_radix_cache — `--enable-session-radix-cache`,
  session_id registration, "soft protection, not memory pins", /close_session.
- [W-sgl-unified] lmsys.org blog 2026-08-11 "Unified Radix Cache" — session-aware
  eviction 2.9-16.6 % lower TTFT; PR #29173; docs.sglang.io radix_eviction_policy
  `state_cost` for hybrid agent workloads.
- [W-llamacpp] llama.cpp `tools/server/README.md` (main) — `-cram/--cache-ram` default
  8192 MiB (:169), `--cache-idle-slots` default enabled (:171), `--cache-reuse` (:228).
- [W-oai-guide] openai.com "Prompt Caching in the API" (1024-token floor, 128-token
  increments, "cleared after 5-10 minutes of inactivity… always removed within one
  hour") + developers.openai.com prompt-caching guides ("keep the prefix unchanged",
  prompt_cache_key routing-not-guarantee) + honeyhive.dev provider comparison
  (Anthropic 5-min/1-h TTLs). [W-oai-201] developers.openai.com "Prompt Caching 201" —
  "Carefully consider the impact of caching from context engineering techniques like
  compaction."
- [W-pcie] PCIe Gen4 x16 ≈ 1.97 GB/s/lane → ≈ 31.5 GB/s/direction theoretical
  (Rambus, binarycon, pciesimulator, cloudspress tables, read today); Gen5 ≈ 63 GB/s.
- [W-round3-family] TGI metrics/caching shape — shape citation only (round 3 register).

**Repo / live [R]/[M]:**
- [R-env] `services/gpu/prod/values.yaml` — serving lane block `radiance-i4r:` :2702,
  env `RADIANCE_HOST_POOL_MIB "24576"` :2868-2869, `RADIANCE_PREFIX_CACHE_MIB "4096"`
  :2872-2873; NO `RADIANCE_PREFIX_CACHE_TTL` anywhere in values or FORM (grep, today).
- [R-env2] same file :1726-1727 — "~8.9 GiB checkpoint-slot line, ~113.5 MiB per
  Flash-Next slot". [R-form] `charts/radiance/values.yaml` opts arms (no ttl arm — EXPLORE
  §5 absence law). [R-hop] peers hops `llama-swap.peers.radiance*` (:612-744 era;
  `peers.radiance-i4r` live per :215 comment). [R-golden]
  `charts/llama-swap/tests/golden/gpu.config.yaml:2` `globalTTL: 0`, per-model `ttl: 0`
  (:92-801). [R-ledger] cf-160 Q9 host ledger (values :1432-1523 era prose).
- [M-live4] TSDB + k8s reads 2026-12-03 ≈08:10Z (readonly-global-grafana uid
  `prometheus`; readonly-gpu-kubernetes): 3 h window — hit-rate max 0.9634 (attn) /
  0.9509 (linear), attn_cached 115,486,185 tok vs prompt 123,402,995 tok (93.6 %),
  linear_cached 114,092,478, evictions 1,258,518 entries, expired 71,529, ckpt evictions
  1,838 / expired 24, preempts 0, kv_cache_usage max 0.383; 24 h — evictions 3,883,204,
  expired 355,584, attn_cached 412.7 M / prompt 440.6 M (93.7 %), kv_util max across pods
  0.388, `count(count_over_time(up{job="radiance"}[24h])) = 9`; node `gpu`
  SwapTotal = 0, SwapFree = 0, pswpin/pswpout rates 0, MemAvailable 82,992,656,384 B;
  serving pod `gpu-radiance-i4r-6d6577546f-rrnjj` start 2026-12-02T23:42Z (8 h age,
  restarts 0), router pod + i4r Deployment ~31 h, lane pods seen across 24 h span RS
  `6f555cbdfc` + `6d6577546f` (4 pods) + fn-era RSs.

### Round 4 confidence per finding (peer review)

| Finding | Class | Conf. | Weakest point / what raises it |
|---|---|---|---|
| Option 1 = shipped policy (LRU, no idle threshold, TTL 3600 default) | SOURCED (engine, pinned) | 10/10 | Verbatim engine text + config defaults |
| Option 2 = shipped architecture (`prefix-cache-mib` host tier) | SOURCED (engine) | 10/10 | Header docs + option help + lane env |
| Router cannot unload the lanes | REPO + UPSTREAM DOCS | 9/10 | Peers semantics are documented behaviour; golden config is the shipped shape — a live `/running` echo would close it |
| OS swap not a cause (no swap device) | MEASURED | 10/10 | SwapTotal=0 is unambiguous at read time; a future swap-enable re-opens it |
| Engine restart = full KV wipe (no persistence) | SOURCED | 10/10 | "Nothing goes to disk" + no disk tier + process-memory arenas |
| Restart churn caused the observed symptom | MEASURED → INFERRED | 6/10 | The 9 generations and pod ages are measured; the *causal link to the owner's specific observations* is [I] — U-27 + a hit-rate trace at a cold-return moment settles it |
| Steady-state cache healthy (93.6 % token-weighted hits, util ≤ 0.38) | MEASURED (TSDB) | 9/10 | One serving lane, one 3 h/24 h window; counters are engine-exact [round 3] |
| Compaction kills the coord prefix | SOURCED (engine+industry) | 8/10 | Mechanism certain; that OpenCode compaction rewrites the transcript ahead of the return is repo-policy fact + [I] mapping to tokens — U-31's capture closes it |
| Tier arithmetic (509 k tokens @ 4 GiB i4r; +51 conv per +12 GiB; restore ~10-15 ms) | ARITHMETIC on MEASURED+SOURCED | 8/10 | 4.12 KiB/token rests on round-1 A1; slot=both-ranks identity is print-exact; real restore has per-run copy overhead the engine bounds qualitatively |
| 256 GB premise gap (node sees 143.8 GiB) | MEASURED | 10/10 | capacity == allocatable, twice |
| Bigger tier is the one config lever that helps co-tenancy | SOURCED+ARITHMETIC | 7/10 | Assumes host ledger can pay; M-bar/receipt interactions unpriced (owner ledger) |
| SGLang-style session-priority eviction is the feature class radiance lacks | SOURCED (both trees) | 9/10 | Radiance grep shows no priority knob; an unmapped 150-defaults option could exist — `/diagnostics` dump would confirm |

---

## Round 5 — the n-gram (PLE) table: what it is, the RAM mode, and a sourced perf estimate (2026-12-05)

Brief: D31 — "radiance ngram table in RAM + performance estimate". Method: v2.4.1 source FIRST
(whole tree at the D26 Codeberg ref — `https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.4.1/<path>`,
and the full tarball via `…/archive/v2.4.1.tar.gz`: the archive route takes the BARE tag, the raw
route takes `tag/v2.4.1`; a wrong mix returns `unrecognized repository reference`), then targeted
web search (`global-searxng`) for the n-gram-table literature, then live readonly TSDB/k8s reads.
Inline keys: `[path:line]` = tag-v2.4.1 engine source; `[repo path:line]` = this repo;
`[W<n>]` = the web sources listed at the end; `[L]` = my own arithmetic on measured numbers.

### R5.0 TL;DR (round 5)

1. **The n-gram table is a MODEL WEIGHT, not a drafter artifact.** It is Qwen4-Exp's **Per-Layer
   Embedding (PLE)**: one layer carries a second embedding table addressed by a hash of the last
   three tokens — 320,001,536 rows × 160 E4M3 bytes = **51.2 GB = 47.68 GiB**, read **16 rows per
   token**, mixed into the residual stream [arch/common/rad_block_ple.h:1-49]. 51 of the
   checkpoint's 125 B parameters live in it.
2. **The metric family the brief named is a DIFFERENT subsystem.** `lookup_*` = the *prompt-lookup
   drafter* (`--spec-ngram`, default 0 = off) and `suffix_*` = `--draft-suffix`
   [core/server/metrics.cpp:499-520]. The table has **no Prometheus series at all**. Live proof
   they are separate paths: on the serving lane `lookup_*`/`suffix_*` are all **0** while
   `decode_rows_unspeculated_total` is **0** with 882,453 draft tokens proposed — i.e. the drafter
   n-gram path is DORMANT and the table is read on every token, by construction.
3. **The RAM knob EXISTS and is first-class**: `--ngram-placement auto|vram|ram|ram=DIR|disk|disk=DIR`
   [core/config.cpp:132-141, 847-890]; the chart already carries the channel
   (`RADIANCE_NGRAM_PLACEMENT` → `ngram-placement:`) [charts/radiance/values.yaml:309-310] and the
   lanes ship `disk` [services/gpu/prod/values.yaml:3200-3201]. So "configure ngram in RAM" is a
   SUPPORTED knob — but an explicit `ram` that does not fit **refuses the boot**
   [core/engine_bringup.cpp:729-734].
4. **On the i4r lane as shipped it refuses today, on the pod's own cgroup**, because D26 funded the
   prefix tier: the gate is `110 − (tp×24576 MiB + 16384 MiB + host_late) − 4 GiB margin`
   = ~42 GiB < 47.68 GiB. Pre-D26 (4 GiB tier) it fits the cgroup and the binding test becomes the
   NODE's `MemAvailable`, which is 49.69 GiB right now — also a refusal with the co-tenants up, a
   pass on a quiet node.
5. **Perf: the gain is real but second-order — decode +2-8% (best ~3%), prefill +1-4%.** Grounded
   by the engine's own numbers (a card-idling 47-row decode gather = 380 µs against a live mean
   decode step of 15.75 ms; "~30 ms per chunk on NVMe" against a 0.94-2.5 s prefill chunk), the
   community band 3-10% this repo already carries [cf-143 RESEARCH], and Engram's published
   1.9-2.8% penalty for a 100 B n-gram table **entirely in host DRAM** [W1] — the ceiling once
   reads are overlapped is small. **Not worth breaking the D26 KV ledger for.**

### R5.1 WHAT the table is (source, v2.4.1)

Three distinct "n-gram" objects exist in this engine; the brief's premise merges two of them.

| Object | What it is | Lives where today | Sized |
|---|---|---|---|
| **PLE n-gram table** (`embed_lookup_q`) | model weight: hashed-n-gram second embedding of ONE layer | the container's mmap, read by a HOST kernel (`disk` tier) | 47.68 GiB, one copy per engine process |
| **`NgramIndex`** (`core/sched/ngram.h`) | prompt-lookup DRAFTER's per-sequence recurrence index | process RAM always, grown incrementally per sequence | ~8 B per token per pattern length (16 MiB for 400 k tokens at n=2..4) [core/sched/ngram.h:10-14] |
| **`--spec-ngram` drafter** | the drafter that uses that index | n/a — OFF by default | n/a [core/config.cpp:248-256] |

The table, in the engine's own words [arch/common/rad_block_ple.h:1-49]:

```
ids  = ngram_ids(tokens)                     [T, 16]   a hash of the last 3 ids, per head
e    = embed_lookup_q(ids, table, scale)     [T, 2560]  16 x 160, flattened
k    = key_proj(e)   v = value_proj(e)
gvn  = ple_gate(k, h, v, ...)     out = ple_conv(gvn, resid = gv, ...)     h += out
```

* **"One layer has a second embedding table addressed by a hash of the last three tokens.
  Qwen3.8-Flash-Next's is 320,001,536 rows of 160 (51 of the checkpoint's 125 billion parameters),
  read sixteen rows per token and mixed into the residual stream"** [arch/common/rad_block_ple.h:5-8].
  The layer comes from the checkpoint's `ple_layer_ids` (one-indexed)
  [arch/qwen4exp_fp8/qwen4exp_fp8.cpp:671-682] — this is a **single-layer** module, not per-layer
  traffic. The row count is derived (`ngram_table_rows(base, heads, divisor)`, prime-padded)
  [arch/qwen4exp_fp8/qwen4exp_fp8.cpp:285-304].
* **Why a host kernel**: "The 51.2 GB table cannot be staged onto a card, so `embed_lookup_q` reads
  it where `--ngram-placement` put it … The result reaches the card through the host arena,
  **5 KB per token at decode**" [arch/common/rad_block_ple.h:23-26]; the op is placed on the host
  because all its weight operands are `Site::Host` [arch/common/rad_block_ple.h:28-32,
  core/place/planner.cpp:296-321]. libavx registers it `RAD_DOMAIN_HOST`
  [libavx/avx_registry.cpp:2819-2826].
* **Storage layout**: row-major E4M3 with ONE bf16 scale for the whole table, stored as is "so it
  can be read in place from the container's mapping (a relayout would copy 51 GB)"
  [libavx/avx_ngram.cpp:1323-1335]. It is 128 checkpoint tensors concatenated
  [arch/common/rad_block_ple.h:34-35].
* **Per-model, not per-lane, and not per-rank**: `ngram_bytes = max over ranks of wf.ngram` with the
  comment "once where not (the n-gram table, read by every rank from one mapping)"
  [core/engine_bringup.cpp:2057-2059]. TP2 does NOT double it; **a second booted engine does**
  (unless `ram=DIR` sharing, which this model's kernel set may not use — R5.3).
* **Grown at runtime? No.** It ships inside the `.rad` container (the pack is 113.32 GiB total)
  [services/gpu/prod/values.yaml:2939-2941]; nothing is built from served prompts. The only
  build-once variant is `disk=DIR`, which extracts the table to `DIR/ngram-<id>.bin` on first start
  (temp name + rename, sample-checked later) [core/engine_bringup.cpp:462-489,
  core/format/table_copy.h:40-46].
* **Its own metrics: none.** `core/server/metrics.cpp` has no n-gram family; the counters the brief
  named are the drafter's (`radiance:lookup_proposals_total` "Prompt-lookup proposals made, with
  prompt lookup the only drafter"; `radiance:suffix_*` "…a `--draft-suffix` chain…"
  [core/server/metrics.cpp:499-520]). `decode_rows_unspeculated_total` counts "Decode rows that took
  no draft, for any reason" [core/server/metrics.cpp:451]. The table's only visibility is the boot
  `placement:` line [core/engine_bringup.cpp:762-765], `/diagnostics`
  `ngram_placement: {asked, resolved}` [core/engine.cpp:3429, core/engine_diag.cpp:122-123], the
  `memlock-limited` Note (fires only when `locked_bytes == 0 && ngram_placement == "disk"`)
  [core/diag/checks.cpp:310-318], and the libavx-internal `avx_ngram_reads()` counter, which is
  consumed by `rad-avx-check`, not exported [libavx/avx_ngram.cpp:1249-1261,
  libavx/avx_check_rows.cpp:363-370].

### R5.2 WHERE it lives TODAY, and what the lookup/suffix counters really say

`--ngram-placement disk` is the shipped posture (live boot echo
`I placement: n-gram table (47.68 GiB) disk: as asked`, and `4 weight(s), 95.37 GiB, read in place
from the container's mapping — not copied and charged to no pool`)
[repo .agents/plans/2026/2026-11-bug-radiance-flash-tp2-perf/EXPLORE.md:215; value at
services/gpu/prod/values.yaml:3200-3201].

Mechanics of the disk tier, from source:

* `radfile.cpp` mmaps the container, "so the table already sits at a host address backed by an NVMe
  file. The gather runs on the host over that mapping and only the `[T, n_embd]` bf16 result crosses
  the link" [libavx/avx_ngram.cpp:5-10]. The gather finds the file behind the mapping through
  `/proc/self/maps` and opens it **`O_DIRECT`** [libavx/avx_ngram.cpp:210-266]; a filesystem without
  direct I/O is REFUSED (ext4/XFS/btrfs are fine) [libavx/avx_ngram.cpp:258-265].
* **The page cache is deliberately excluded**: "a buffered miss costs the submitting thread ~4 µs
  (page allocation, insertion, block mapping, bio) … and it keeps a 4 KiB page per 160-byte row
  (pages average ~1 useful row out of 25). So `RowCache` … holds rows, shared by every gathering
  thread, and a miss is an O_DIRECT read of the aligned span holding the row (**~2 µs to submit,
  512 bytes instead of 4096**)" [libavx/avx_ngram.cpp:16-23].
* `RowCache`: set-associative, `kRows = 2^19`, `kWays = 8`, CLOCK eviction, anonymous `MAP_NORESERVE`
  arrays → **2^19 × 160 B = 80 MiB, a compile-time constant with no knob**
  [libavx/avx_ngram.cpp:271-298, 383-400]. And a bigger cache is NOT the lever: "with eight varied
  sequences a 2^19-row cache (80 MiB) misses **51.0%** of rows against **50.6%** for an unbounded
  one" [libavx/avx_ngram.cpp:20-23] — at decode about half the rows a step wants are simply new.
  Full residency removes the *I/O*, not the miss rate.
* **Read-ahead exists**: one process-wide reader thread takes the *next* chunk's ids
  (`RadBatch::n_ahead` / `ngram_ids`' `ahead_ids`) and pre-claims them a step ahead — at most
  `kAheadRows` = ¼ of the cache = 131,072 ids, in jobs of 8,192 keys, with `kReaderBatch = 128`
  reads in the drive [libavx/avx_ngram.cpp:910-944, 1174-1237]. Throughput measured in the
  comment: **40 k reads/s when waiting for whole batches, 46 k/s streamed**
  [libavx/avx_ngram.cpp:946-951]. Per-rank-thread `io_uring` rings
  (`IORING_SETUP_SINGLE_ISSUER | DEFER_TASKRUN`) [libavx/avx_ngram.cpp:442-555]; a refused ring
  (seccomp/sysctl) falls back to synchronous `pread` and says "the table reads slower"
  [libavx/avx_ngram.cpp:433-440, 578-599, 1376-1396] — which is why the chart ships
  `seccompProfile: Unconfined` [charts/radiance/values.yaml:461-465].
* **Cost figures the source itself prints** (all Flash-Next):
  * prefill: "A prefill chunk gathers `heads` rows per token (**32,768 for a 2048-token chunk**);
    on unseen text most are file reads (**~30 ms per chunk on NVMe**), during which the issuing
    thread waits and the card idles" [libavx/avx_ngram.cpp:912-914];
  * decode: "A direct read costs its thread a few microseconds … (**47 rows, 380 µs, on Flash-Next
    at one sequence under the draft head**, longer than the first layer runs: the card idled)"
    [libavx/avx_ngram.cpp:726-733];
  * the row cache's own value: "Flash-Next decode at c4 **lost 2.5%** when these reads were never
    cached" [libavx/avx_ngram.cpp:656-662];
  * regime warning: "repeated prompts hit the cache and read nothing, while varied serving makes
    about half of each step's rows new NVMe reads. A benchmark that repeats one prompt only
    measures the first. `/proc/<pid>/io` shows which regime applied" [libavx/avx_ngram.cpp:1268-1270].
* The 4 KiB vs 512-byte span question is settled in-tree: on the lab's btrfs the engine cannot get
  `STATX_DIOALIGN` (implemented by ext4/f2fs/xfs only), so it uses conservative 4 KiB spans
  [repo .agents/notes/radiance-host-tuning.md:570-580]; moving `/models` to XFS/ext4 is the owner's
  storage lane and "the expected win is small" because span policy is the engine's choice
  [repo .agents/notes/radiance-host-tuning.md:600-605].
* **What the drafter counters say today (they do NOT describe the table)** — see R5.5: `lookup_*`
  and `suffix_*` are all zero (`--spec-ngram` is unset, default 0), while the MTP draft head does all
  the speculation. So a reviewer who reads "lookup_* is zero" as "the n-gram path is dead" repeats
  the exact conflation this repo already corrected once: "**THE `--spec-ngram` CORRECTION
  (D51, §R16) — drafter ≠ table**… The MODEL itself keeps reading the table 'a few rows a token'"
  [repo .agents/notes/radiance-host-tuning.md:606-612].

### R5.3 RAM MODE — the exact knob, and what gates it

**The knob exists. It is not an inert lever; it is a boot-gated one.**

| Face | Source |
|---|---|
| `--ngram-placement auto (default) \| vram \| ram \| disk` **plus `ram=DIR` and `disk=DIR`**; help: "ram copies it into host memory at load, pinned for the cards to read (locked, where only a host kernel reads it); disk reads its rows from the container on the host. auto takes the first of the three that holds it. `ram=DIR` makes the pinned copy a file in DIR (a tmpfs) mapped shared, so two engines on separate cards hold one table: the first fills it, the last to exit deletes it" | [core/config.cpp:132-141]; parse + `ram=`/`disk=` dir handling [core/config.cpp:847-890]; defaults `ngram_placement = Auto` [core/rad_core.h:1023-1030] |
| Chart channel already wired: env `RADIANCE_NGRAM_PLACEMENT` → `ngram-placement: $RADIANCE_NGRAM_PLACEMENT` in the serve-argv FORM | [charts/radiance/values.yaml:309-310]; lanes ship `value: disk` [services/gpu/prod/values.yaml:3200-3201] |
| Resolution ladder `vram → ram → disk`, each tier refused where no kernel reads it; explicit `ram` that cannot be held → `RAD_E_NOMEM`, boot refused | [core/engine_bringup.cpp:618-782], refusal at :729-734 |
| The RAM test is `lockable_room(need, still, margin, mlocks = !ngram_device)`: RLIMIT_MEMLOCK (unless `CapEff` bit 14), then `MemAvailable`, then every memory cgroup, each less `still` and the `--host-headroom-mib` margin (default 4096 MiB) | [core/engine_bringup.cpp:316-356, 622-628], [core/engine_hostmem.h:32-37], [core/engine_hostmem.cpp:10-41] (`room = limit − (usage − page-cache)`) |
| What the copy is: `ngram_device` → `rad_dev_alloc(RAD_MEM_HOST_MAPPED)` pinned for the cards (RLIMIT_MEMLOCK does not count driver userptr); else `table_copy_make` → **huge-page region locked with `MLOCK_ONFAULT`**, filled by parallel positional reads, checked against the container | [core/engine_bringup.cpp:381-460], [core/format/table_copy.h:1-10] |
| `ram=DIR` (shared tmpfs file) is **refused** when no device kernel reads the table: "only the pinned copy a card reads is shared, and no loaded kernel plugin reads an n-gram table on a card (`embed_lookup_q` has host kernels only)" | [core/engine_bringup.cpp:630-637, 702-709] |
| Upstream's own summary: "`--ulimit memlock=-1`: where no device kernel gathers the n-gram table…, `ngram-placement: ram` locks a copy of it in RAM (47.7 GiB for Qwen3.8-Flash-Next, far past Docker's default memlock limit). **Without the limit raised, `auto` reads the table from the container and `ram` refuses the start.** On the cards the copy is pinned memory the cards read, which the limit does not count" | [docs/DOCKER.md:115-120 of the v2.4.1 tree] |

**Is the memlock rlimit in play on THIS box?** It hinges on one boolean, `ngram_device`
= "`mu.ngram && !mu.mapped`", `mapped = host_only && (direct || !host_backend)`, `host_only` = no
`RAD_DOMAIN_DEVICE` kernel resolved for the gather [core/place/planner.cpp:225-237,
core/place/planner.h:306-311, core/place/planner.cpp:139-166]. libr4d ships a device kernel for
exactly this op — `embed_lookup_q_bf16`, `RAD_DOMAIN_DEVICE`, "an E4M3 table with a bf16 or f32
scale…, bf16 output" [libr4d/r4d_rows.cpp:7052-7059, libr4d/r4d_plugin.h:889-891] — while `libhalo`
and `libr3d` decline this machine (no gfx1201 code) [EXPLORE §3 boot warnings]. So **if libr4d
loads on the R9700s (it serves the lane, so it does), `ngram_device` is TRUE**: `ram` becomes a
driver-pinned copy that RLIMIT_MEMLOCK does not charge, `vram` becomes legal-but-impossible
(47.68 GiB per card), `ram=DIR` sharing becomes legal, and the D18/D30 memlock question stops
mattering for this tier. That reading is also what the repo note asserts ("the gate is FREE RAM not
memlock (D45)") [repo .agents/notes/radiance-host-tuning.md:606-612]. The opposite reading (host
gather only) would make the 8.00 MiB rlimit a hard veto — and this ticket's round 2 already recorded
that reading as a conditional verdict ("WOULD REFUSE BOOT if `ngram_device` is null", conf. 7/10)
[R2.6]. **Source alone cannot settle it; the boot print and `/diagnostics` can** (R5.7).

Sizing and gate arithmetic for the i4r lane as shipped (TP2, `--host-pool-mib 24576`,
`--prefix-cache-mib 16384`, `--prefix-cache-ttl 0`, no `--kv-resident`, `--max-num-seqs 20`,
110 Gi request==limit, no `--host-headroom-mib` authored → the 4 GiB default)
[services/gpu/prod/values.yaml:3090-3230]:

* `still` at the decision point = `tp × host_pool_total_mib × MiB + prefix_cache_mib × MiB +
  host_late(= checkpoint slots + host arenas)` [core/engine_bringup.cpp:545-546, 622-623, 2336] —
  **note the `tp` multiplication**: the flag counts 48 GiB, not 24, in this test (cf.
  `--host-pool-mib` help's "N / --tp each" wording [core/config.cpp:142-143]; the code sites
  [core/engine_bringup.cpp:292, core/engine.h:116] sum `tp ×`, so I price 48 and name the print as
  the adjudicator).
* cgroup face: `room ≈ 110 − ~1` GiB used at boot; `110 − 48 − 16 − 4 = 42 GiB` **< 47.68 GiB →
  REFUSE**. Restoring `--prefix-cache-mib 4096` (the pre-D26 value) gives
  `110 − 48 − 4 − 4 = 54 GiB ≥ 47.68` → the cgroup passes.
* node face (`MemAvailable`, live today): **49.69 GiB available of 143.83 GiB** with this lane at a
  62.40 GiB working set [L] — `49.69 − 48 − 4 < 47.68`, so a mid-life boot with the co-tenants up
  refuses on `MemAvailable` too; only a quiet node (`MemAvailable` ≈ 135 GiB) passes. This is the
  D27 schedule law again, in a new costume: the RAM tier is a **sole-tenant** configuration.
* `ram=DIR` would additionally need a tmpfs of ≥48 GiB: the chart's only memory-medium volume today
  is `/dev/shm` at **2 Gi** [charts/radiance/values.yaml:704-711], and two engines sharing one
  pinned table need `amdgpu.no_system_mem_limit=1` ("the driver counts the shared page once per
  pinning process") [repo .agents/notes/radiance-second-gpu-tp2.md:§10 item 4].
* The tier also trades **host-pool room for the table**: the pool is what holds hot experts under
  `--placement expert_tiered`, so funding `ram` is exactly the "profile negotiation with an owner
  sign-off" the note warns about — and D26's `prefix-cache-mib 16384` raise consumed precisely the
  slack this tier needs [repo .agents/notes/radiance-host-tuning.md:581-586; DECISIONS D26].

### R5.4 SIZING + PERF ESTIMATE

Sizing (for the ~262 k-context flash lane):

| Item | Bytes | Note |
|---|---|---|
| PLE n-gram table, resident copy | **51,200,245,760 B = 47.68 GiB** per engine process | 320,001,536 × 160; `max` over ranks → **not ×tp** [core/engine_bringup.cpp:2057-2059] |
| Row cache (today's disk tier host footprint) | **80 MiB** (+ per-thread rings/bounce) | `2^19 × 160` [libavx/avx_ngram.cpp:286-298] |
| Drafter `NgramIndex`, if `--spec-ngram` were on | ~8 B/token/length ≈ 9.6-16 MiB per 400 k-token sequence | [core/sched/ngram.h:10-14] — irrelevant while the drafter is off |
| Node ledger, live | total 143.83 GiB; **MemAvailable 49.69 GiB**; this pod's working set **62.40 GiB** of its 110 Gi pair | [L] node-exporter + cadvisor, 2026-12-05 |

Per-token traffic: 16 rows × 160 B = **2.5 KB of table reads per token**, and **5 KB of bf16 result
per token** crossing the link [arch/common/rad_block_ple.h:23-26]. At the live aggregate
259 tok/s that is ~6.4 k rows/s → ~3.2 k misses/s ≈ **7 % of the reader's 46 k reads/s ceiling**
[L]; at a sustained 2 k tok/s prefill it is 32 k rows/s → ~16 k misses/s ≈ **35 % of the ceiling** —
i.e. the exposure concentrates in prefill of unseen text, exactly where the source puts it.

Mechanism-level deltas, from the engine's own numbers [L, against live step times]:

| Class | Source figure | Live step | Share |
|---|---|---|---|
| decode, 1 sequence under the draft head | 380 µs gather, card idles [libavx/avx_ngram.cpp:726-733] | mean 15.75 ms (2391.173 s / 151,816 decode steps), best 10.83 ms | **2.4-3.5 %** |
| prefill, 2048-token chunk, unseen text | ~30 ms [libavx/avx_ngram.cpp:912-914] | chunk wall 0.94-2.5 s (2048 tok ÷ 2185…814 tok/s) | **1.2-3.2 %** |
| row cache's own contribution (already banked) | +2.5 % decode at c4 [libavx/avx_ngram.cpp:656-662] | — | shows the read-path term is a few-percent class |

Literature comparables:

* **Engram (DeepSeek, arXiv 2601.07372)** — the same module class ("modernizes classic *N*-gram
  embedding for O(1) lookup"). §2.5: deterministic addressing → "asynchronously retrieve embeddings
  from abundant host memory via PCIe… leveraging the computation of preceding layers as a buffer to
  prevent GPU stalls", and a Zipf-motivated **HBM / host DRAM / NVMe** tiering
  [W1]. §6.4 measures a **100 B-parameter Engram layer entirely in host DRAM** on H800:
  4B 9,031.62 → 8,858.28 tok/s (**−1.9 %**), 8B 6,315.52 → 6,140.02 (**−2.8 %**) [W1]. That is the
  *ceiling* for this whole lever: once the reads are prefetched and overlapped, even a much larger
  table in host memory costs very little — which bounds the upside of moving 47.68 GiB from an
  overlapped O_DIRECT path into DRAM at a few percent, and matches the engine's own 380 µs/30 ms
  numbers.
* **Per-Layer Embeddings** in shipping models (Gemma 3n / Gemma 4) confirm the module family and
  its "big side table read every step" access pattern [W2][W3]; the Qwen3.8-Flash-Next card
  describes the checkpoint as "48 layers, 512 routed experts, MTP drafter, **n-gram embedding
  table**" [W4].
* ***N*-gram / prompt-lookup speculation literature** (for the DORMANT drafter, not the table):
  llama.cpp's prompt-lookup drafting reports very high speedups only on copy-heavy prompts
  (the widely-quoted 42× draft-throughput figure is drafting-only, and end-to-end gains on varied
  text run ~1.0-2.4×, collapsing when acceptance falls) [W5]. Live here the lane already speculates
  with the MTP head at **0.484 acceptance**, so this literature prices a path the lane does not use.

**Estimate (my band).** Replacing the disk tier with a RAM-resident table on this lane:

* **decode: +2 % to +8 %, best estimate ~+3 %** — at today's 259 tok/s gauge that is **+5 to +21
  tok/s aggregate, best ~+8**; at the single-card-era 11.2 tok/s reference it is **+0.2 to +0.9
  tok/s**, which is exactly the "0.3-1.2 tok/s" band the repo already carries
  [repo .agents/notes/radiance-host-tuning.md:586-589].
* **prefill: +1 % to +4 %** typical, up to ~10 % for cold, single-stream, long-prompt traffic on
  unseen text (where the reader thread cannot run ahead).
* **Startup cost: +12-40 s** (a 47.68 GiB parallel positional read + check at load; the band the
  repo carried from cf-143 EXPLORE [repo .agents/plans/2026/2026-11-cf-143-feat-radiance-replaces-strata/EXPLORE.md:1362]).
* **Cross-check against the published band**: this repo's earlier round carried "**3-10 %** decode"
  from bigcherry ("about 10 %") vs L1T voices ("~3 %")
  [repo .agents/plans/2026/2026-11-cf-143-feat-radiance-replaces-strata/RESEARCH.md:304-306, 773-774].
  My mechanism arithmetic lands at the LOW end of that band (2-8 %), because the shipped disk tier
  is not a naive mmap — it already has O_DIRECT + a shared row cache + a step-ahead reader, which is
  precisely the machinery Engram's paper shows makes host-residency nearly free.

### R5.5 LIVE SANITY (2026-12-05, read-only, cheap)

Pod `gpu-radiance-i4r-76465c6555-976qc` (10.42.0.233:8000, `model_name=qwen3.8-flash-next-radiance-i4r`,
cluster `gpu`), Grafana datasource uid `prometheus`, instant queries at run time:

| Series | Value | Reading |
|---|---|---|
| `radiance:lookup_proposals_total` / `lookup_held_total` / `lookup_held_drafts_total` / `lookup_held_hits_total` | **0 / 0 / 0 / 0** | prompt-lookup drafter DORMANT (`--spec-ngram` unset) |
| `radiance:suffix_steps/rows/accepted/held_ahead_total` | **0 / 0 / 0 / 0** | `--draft-suffix` unused |
| `radiance:decode_rows_unspeculated_total` | **0** | every decode row carried a draft |
| `radiance:draft_tokens_total` / `draft_accepted_total` / `draft_acceptance_ratio` | 882,453 / 427,459 / **0.4844** | the MTP head is the active drafter |
| `radiance:engine_steps_total` / `engine_steps_decode_total` | 155,122 / 151,816 | |
| `radiance:engine_step_seconds_decode_total` | 2391.173 s → **15.75 ms mean decode step** | `best` 10.83 ms, `recent` 13.11 ms |
| `radiance:decode_tokens_per_second` / `prefill_tokens_per_second` | 259.2 / 814.0 | 3 requests running at read time |
| node `gpu` `node_memory_MemTotal_bytes` / `MemAvailable_bytes` | 154,414,604,288 B (**143.83 GiB**) / 53,359,734,784 B (**49.69 GiB**) | the D26 143.8 GiB figure, re-printed |
| `container_memory_working_set_bytes{pod=gpu-radiance-i4r-…}` | 67,009,368,064 B (**62.40 GiB**) | of its 110 Gi pair → ~47.6 GiB of cgroup slack, and that slack is what the tier needs almost exactly |

**The D26 inert-lever test, answered**: the *drafter* n-gram counters are the inert-lever class
(hard zero, and raising anything on that path buys nothing). **The table is NOT a lever you can make
inert** — the model reads it every token regardless of every metric — but it is also **uninstrumented
by design**, so any claim about its cost is an estimate until measured.

### R5.6 Verdict table (D31)

| Knob / state | Exists? | Engages on this lane? | Estimated impact | RAM cost |
|---|---|---|---|---|
| `--ngram-placement disk` (**shipped**) | YES [core/config.cpp:132-141] | YES — live boot echo `disk: as asked` | baseline | ~80 MiB row cache + rings |
| `--ngram-placement ram` | YES | **NO as shipped today** — `lockable_room` fails on the pod cgroup (`110 − 48 − 16 − 4 = 42 < 47.68`) and on `MemAvailable` (49.69 GiB) with tenants up [core/engine_bringup.cpp:622-628, 729-734] | decode **+2-8 %** (best ~3 %), prefill +1-4 %, startup +12-40 s | **+47.68 GiB per booted engine** (not ×TP) |
| `ram` after reverting `prefix-cache-mib` to 4096 | knob unchanged | FITS the cgroup (54 ≥ 47.68); still needs a node with ~52 GiB `MemAvailable` at boot → sole-tenant | as above, **paid for by the D26 tier raise the owner just funded** | same + the forfeited 12 GiB tier |
| `ram` + memlock raised (D18 node drop-in / effective IPC_LOCK) | owner leg | only matters in the host-gather reading; if `ngram_device` is TRUE the rlimit is not consulted at all [core/engine_hostmem.h:32-37] | buys 0 tok/s by itself | unchanged |
| `ram=DIR` (shared tmpfs table) | YES, code-complete | **NO for this model unless a device kernel gathers the table** — refused outright otherwise [core/engine_bringup.cpp:630-637]; also needs a ≥48 GiB tmpfs (chart ships `/dev/shm` 2 Gi) and `amdgpu.no_system_mem_limit=1` for the share | lets 2 engines hold ONE table (each would otherwise pay 47.68) | 47.68 GiB total instead of 2× |
| `--ngram-placement vram` | YES | **NO — impossible**: 47.68 GiB on every card, refused if the card cannot hold it [core/engine_bringup.cpp:702-716] | n/a | VRAM, not RAM |
| `--ngram-placement auto` | YES (engine default) | not shipped (the chart pins `disk`) | resolves to `ram` on a roomy node — i.e. `auto` IS the owner's "RAM if it fits" policy | conditional |
| `--spec-ngram K` (drafter, for contrast) | YES | OFF today (`lookup_*` = 0) | separate lever entirely; do not price it as the table | ~16 MiB/400 k-tok seq |

**Recommendation-shaped summary**: the knob is real, the number is 47.68 GiB per booted engine, the
expected win is a few percent of decode (best ~3 %), and as the lane is configured today it does not
boot with it. Funding it means un-funding something the owner funded this week (D26's
`prefix-cache-mib` 16384, or D27's band) and booting as the node's sole large tenant. Against the
Engram result (1.9-2.8 % for a table twice this size in host DRAM) that is a **poor trade**;
the better use of the same reading is to keep `disk`, keep the reader-ahead warm (Unconfined seccomp
is already shipped), and revisit only if a measurement (R5.7) puts the lane at the top of the band.

### R5.7 What is NOT knowable from source (say it plainly)

1. **`ngram_device` on this machine** — decided at declare from kernel-band resolution. The tree
   ships a device kernel (`embed_lookup_q_bf16`, `RAD_DOMAIN_DEVICE`) and only `libhalo`/`libr3d`
   decline gfx1201, which points to TRUE (⇒ pinned, rlimit-exempt, `ram=DIR` legal), but the honest
   answer needs one of: the boot line's wording, `/diagnostics` →
   `memory.ngram_placement.{asked,resolved}` + `locked_bytes`, or `--debug-placement`.
   Adjudicator: `kubectl -n default exec deploy/gpu-radiance-i4r -- sh -c 'wget -qO- http://127.0.0.1:8000/diagnostics'`
   (owner leg — no agent tier grants exec [AGENTS.md § MCP servers]).
2. **The tier's real cost on THIS lane** — there is no n-gram metric. A/B is the only truth:
   `radiance:decode_step_seconds_best` + `prefill_tokens_per_second` + request rates, with
   `/proc/<pid>/io` distinguishing the "repeated prompt" regime from the "varied serving" regime
   [libavx/avx_ngram.cpp:1268-1270], and `rad-avx-check`'s row counter for rows-per-prefill
   [libavx/avx_check_rows.cpp:363-370]. The engine's own benchmark caveat ("A benchmark that repeats
   one prompt only measures the first") means a synthetic run will UNDER-state the disk tier.
3. **`host_late` (checkpoint slots + host arenas) at the decision point** — printed, not computable
   from git; it eats into the 42 GiB figure above [core/engine_bringup.cpp:622-623, 2336].
4. **Whether the lane's `--host-pool-mib 24576` is per rank or in all** for this gate: the code
   multiplies by `tp` [core/engine_bringup.cpp:545, 622; core/engine.h:116; the print at :292] while
   the flag help says each rank pins `N / tp` [core/config.cpp:142-143]. I priced the pessimistic
   (tp-multiplied) face; the boot's printed pool total settles it.
5. **Acceptance-rate interaction**: with the MTP head at 0.484 acceptance, faster host gathers widen
   the verify window, so the decode delta could exceed my band at low batch (drafts make each step
   read MORE rows — the source's 47-row example is itself "under the draft head"). Unmeasured.

### R5.8 Implications for the plan / the owner's decision

* D31's ask is **answerable as a knob** (not the D26 inert-lever class), and its blocker is
  **arithmetic, not memlock** — echoing D45's "the gate is FREE RAM not memlock".
* If the owner still wants the tier, the honest funding menu is: revert `prefix-cache-mib`
  16384 → 4096 (−12 GiB), or lower `host-pool-mib`, or move the band up again (D27 class), and boot
  as the node's sole large tenant. Each of those is a re-trade of a decision taken 2026-12-03/04.
* `--ngram-placement auto` is the shape that expresses "RAM when it fits" without a second ticket —
  one value change in the lane env — but it changes boot determinism (the placement, and therefore
  the boot-time memory print, moves with whatever else is on the node).
* Chart/test blast radius if a lane flips: `--ngram-placement` is a guarded flag with suite teeth
  [repo charts/radiance/tests/radiance_testlib.py:228, 443, 1461, 1927; test_q27_lane.py:159;
  test_rope_channel.py:58, 96] — flipping a lane re-frees those witnesses, as with every D26-style
  scalar.
* Nothing in this round changes a values file. The one durable repo consequence: the n-gram tier
  should get its first **metric-adjacent** receipt (the boot line + `/diagnostics` pair) in
  `radiance-host-tuning.md`, so the next reader does not re-derive it from C++.

### R5.9 Open questions (round 5)

* U-32 (owner, 2 commands): does `ngram_device` read device or host on the R9700s — i.e. is the RAM
  copy pinned-uncounted or `mlock2`-charged? Settles whether the D18 drop-in is on the critical path
  for this tier at all.
* U-33 (owner, A/B): one lane, `disk` vs `ram` on a quiet node, same prompt set, ≥3 runs — is the
  decode delta in the 2-8 % band or at its top (draft-head amplification)?
* U-34 (n/a to agents): does libr4d's device gather beat the host gather at `vram`-class residency?
  Moot on 32 GiB cards; noted for a future card.

### Round 5 sources

Engine, all at tag v2.4.1 (`…/raw/tag/v2.4.1/…`, tree from `…/archive/v2.4.1.tar.gz`, sha
`8942c19bb745dc6bf25e80a0db9d61dc2bef91a6`): `arch/common/rad_block_ple.h`;
`arch/qwen4exp_fp8/qwen4exp_fp8.cpp`; `core/config.cpp`; `core/rad_core.h`;
`core/engine_bringup.cpp`; `core/engine_hostmem.{h,cpp}`; `core/engine_diag.cpp`;
`core/diag/checks.cpp`; `core/place/planner.{h,cpp}`; `core/format/table_copy.h`;
`core/server/metrics.cpp`; `core/sched/ngram.{h,cpp}`; `libavx/avx_ngram.cpp`;
`libavx/avx_registry.cpp`; `libavx/avx_check_rows.cpp`; `libr4d/r4d_rows.cpp`;
`libr4d/r4d_plugin.h`; `docs/DOCKER.md`; `docs/ARCHITECTURES.md`.

Repo: `charts/radiance/values.yaml`; `services/gpu/prod/values.yaml`;
`.agents/notes/radiance-host-tuning.md` (§2, §3, D45/D51); `.agents/notes/radiance-second-gpu-tp2.md`
(§7, §10); `.agents/plans/2026/2026-11-cf-143-feat-radiance-replaces-strata/{RESEARCH,DECISIONS}.md`;
`.agents/plans/2026/2026-11-bug-radiance-flash-tp2-perf/EXPLORE.md`; this ticket's
`EXPLORE.md` §U-16 + §3 boot receipts and `RESEARCH.md` rounds 1-4.

Web:

| Key | Source | Used for |
|---|---|---|
| [W1] | Cheng et al., **"Conditional Memory via Scalable Lookup: A New Axis of Sparsity for Large Language Models"** (Engram), arXiv:2601.07372 (v2, 2026-07-12) — https://arxiv.org/abs/2601.07372, §2.5 + §6.4/Table 4 | n-gram-lookup table in **host DRAM** with prefetch-and-overlap: **−1.9 % / −2.8 %** end-to-end at 100 B table on H800; HBM/DRAM/NVMe tiering rationale |
| [W2] | Google, **Gemma 4 / Gemma 3n model docs** (ai.google.dev/gemma/docs/gemma-3n; huggingface.co/docs/transformers/model_doc/gemma4) | PLE is a shipping module class ("a second embedding table that feeds a small residual signal") |
| [W3] | runtimewire.com Engram explainer (Hugging Face on hashed n-gram embeddings) | plain-language corroboration of the hashed-n-gram table class |
| [W4] | Hugging Face, `Qwen/Qwen3.8-Flash-Next` + `trymirai/Qwen3.8-Flash-Next-S-experimental` model cards | the checkpoint's shape: 48 layers, 512 routed experts, MTP drafter, **n-gram embedding table** |
| [W5] | llama.cpp **prompt-lookup decoding** writeups (jadidbourbaki.github.io; nextvector.rhasan.online) | the DRAFTER's literature (drafting-side speedups, copy-heavy dependence) — priced as comparables only |

### Round 5 confidence per finding (peer review)

| Finding | Class | Conf. | Weakest point / what raises it |
|---|---|---|---|
| The n-gram table = PLE weight, 47.68 GiB, 16 rows/token, one layer | SOURCED (v2.4.1) | 10/10 | Verbatim header + arch plugin; row count derived from meta at boot |
| `lookup_*`/`suffix_*` are the drafter, NOT the table; drafter dormant live | SOURCED + MEASURED | 10/10 | Help text + zeros vs. draft counters on the same scrape |
| `--ngram-placement` exists, chart channel exists, `ram` refuses the boot if it cannot be held | SOURCED | 10/10 | Help, parse, refusal site |
| Today's host footprint is ~80 MiB (O_DIRECT, no page cache) | SOURCED | 9/10 | Code + `rad_kernel_fetches_rows`; a `/proc/<pid>/io` read would nail bytes/s |
| RAM tier refuses on the i4r lane as shipped (cgroup ~42 GiB < 47.68) | ARITHMETIC on SOURCED+MEASURED | 7/10 | `host_late` unprinted; the per-rank-vs-total reading of `--host-pool-mib`; boot print settles both |
| Node `MemAvailable` 49.69 GiB ⇒ mid-life boot also refuses | MEASURED | 9/10 | One instant; co-tenancy changes it minute to minute |
| Impact band decode +2-8 % (best ~3 %), prefill +1-4 %, boot +12-40 s | INFERRED (source micro-costs + [W1] + carried 3-10 %) | 6/10 | No metric exists; draft-head amplification and cold corpora could push it higher — U-33 is the closer |
| libr4d ships a device kernel ⇒ `ngram_device` true ⇒ rlimit-exempt pinned copy | SOURCED (tree) → INFERRED (this box) | 6/10 | Band resolution at declare is not observable without `/diagnostics` — U-32 |
| `ram=DIR` sharing is refused for this model as configured | SOURCED | 8/10 | Conditional on `ngram_device` being false; the error text is explicit either way |
| Engram's 1.9-2.8 % bounds the lever | SOURCED | 8/10 | Different hardware/module placement; direction and order of magnitude transfer, magnitude does not exactly |

---

## Qwen4-35B on radiance / W7900 research round (2026-12-07)

Round 6 of this run (`agent-research`, 2026-12-07). Brief: evaluate running **Qwen4 35B** on the
radiance engine as a NEW dedicated **TP1 lane on the Radeon Pro W7900** (48 GB), stood up the same
way the seven existing radiance releases are (chart entry + values block + the documented trio),
and answer five questions: model/architecture status, `.rad` build availability + the plane-layout
lesson, 48 GB sizing math and honest throughput, the engine-version support matrix, and a lane
design sketch with its test-surface blast radius.

**Method note.** STORM pass, five lenses (model-card reader, pack-ledger auditor, engine-release
historian, sizing accountant, repo-law auditor). Every engine claim was read **today (2026-12-07)**
from `codeberg.org/StillDeadcode/radiance` at the pinned tags named per source; every pack fact
from the live `huggingface.co` cards/API; every repo fact from this worktree at `file:line`.
Evidence classes continue the register: **[S#]** SOURCED (web primary, read 2026-12-07),
**[R path:line]** REPO file fact, **[M]** measured receipts carried from rounds 1–5 (cited, not
re-derived), **[A]** my arithmetic, **[I]** inference.

### R6.0 TL;DR (round 6)

1. **The lane idea is sound — but the brief's model assumption was not.** "Qwen4 35B" is
   **Qwen4-35B-A3B**: an **MoE** (35B total, **3B active** per token, 256 routed experts top-8+1,
   plus 20B n-gram-embedding + 2B MTP), hybrid Gated-DeltaNet + sparse attention, **native
   1,048,576-token context, vision tower, Apache-2.0**, released ~2026-12-04 [S1][S2]. The brief's
   "dense 35 GB at 8-bit → 14–15 tok/s ceiling" framing is void: decode reads ~3B active params,
   and the 8-bit container's resident part is ~35.4 GiB **with the 19.07 GiB n-gram table streamed
   from disk** [S4][S5].
2. **Model files exist and are ready to fetch the way every lane already fetches.**
   `StillDeadcode/qwen4-35b-a3b-iqr-v4` ships a 15-rung `.rad` ladder (iq2r → iq8r, **every file
   DFlash2-drafter-in-pack, TP1/TP2/TP4-compatible**, ungated) [S4][S6]; `StillDeadcode/qwen4-35b-a3b-iq8r-rtn`
   ships the calibration-free 54.19 GiB IQ8R (2.5.0+) [S5]; community IQ4R/IQ8R builds exist too
   [S3]. Exact byte/SHA ledger for the lane's `radianceFetch:` block is captured in R6.2.
3. **radiance 2.4.1 cannot run this model — full stop — and that is what the owner hit today.**
   Qwen4-35B support **landed in 2.5.0** (2026-12-04: "Qwen4-35B-A3B support. Full serving on
   arch/qwen4exp_fp8 (qwen4_moe) … TP1/TP2/TP4 … all four KV cache formats"), expanded in **2.6.0**
   (2026-12-05, current `latest`) [S7][S8]; the iqr-v4 packs state **"Needs radiance 2.6.0 or
   newer"** [S4]. `qwen4_moe` maps onto the **same arch plugin (`qwen4exp_fp8`) the fn family
   already runs** [S8]. 2.5.0 also carries the gfx10/gfx11 coherence fixes, the libr3d R3dTab
   zero-init fix and the TP-sharding fix for BF16-protected MoE experts — the exact refusal class
   of today's "shape this kernel does not serve" (`abi/rad_planes.h`) — and rotated i6r/i4r KV for
   the q27 family [S7]. **A W7900 TP1 lane therefore requires the image bump as a hard
   precondition**, and the 2.6.0 digests for the chart ledger are recorded below.
4. **The card math is better than the brief assumed — in both directions.** The W7900 is
   **864 GB/s** (384-bit @ 18 Gbps, Navi 31/gfx1100) [S10][S11], not ~512, and the R9700 is
   **640 GB/s** [S12][S13], not ~576 — so the W7900 lane is the **bandwidth king** of the pool
   (1.35×) with 1.5× the VRAM, but it is one GPU generation older (RDNA3: `libr3d` is "the only
   device library on gfx110x", the image ships gfx11-**generic** code, no FP8 hardware path)
   [S8][S9]. On ~44.7 GiB usable: `iq8r-v4` (est. ~35.4 GiB resident) fits with ~2–3 i8 sessions at
   262144 or ~5–6 at i4r; `iq4r-v4` (est. ~21.5) leaves ~7 i8 sessions of room [A]. Upstream
   measured **one R9700 TP1: 138 tok/s, 215 with MTP depth 2** on iq4r — the honest W7900 band is
   ~110–215 (iq4r) / ~95–190 (iq8r) per stream, print-gated, since the repo carries ZERO W7900 perf
   data (round-6 U note; test law forbids encoding throughput into profiles) [S3][R
   services/gpu/prod/values.yaml:2376, charts/radiance/tests/test_w7900_reprice.py:1-14].
5. **The blockers are not model-side — they are pool-side and law-side.** The node at the last
   live read advertises **NO `amd.com/gpu-w7900`** key (the card is not passed through into the gpu
   VM; the 7448/00 ids row shipped, the advertisement did not) [R DECISIONS.md:196-199,
   EXPLORE.md:286,302-305,397] — the owner's hardware leg gates everything. And an eighth release
   shifts EVERY count-named guard in the test bed (roster "seven claimants" grammar, `ALL_LANE_NAMES`
   tuples, the "seven radiance hops" parity leg, the receipt-gate lane map, and the FULL catalog
   ladder M9) — design sketch + blast-radius list in R6.5. **Recommendation: yes, plan it** —
   TP1, `iq8r-v4-df2` preferred rung (or `iq4r-v4-df2` for KV headroom), `tp: 1`, i8 KV, 262144
   first window, `ngram-placement: disk`, `num-speculative-tokens: 2`, replicas 0, W7900 claim 1 —
   as the EIGHTH release of `charts/radiance`, resting, UNROUTED until its boot receipts, on 2.6.0.

### R6.1 Q1 — Qwen4 35B: release status, architecture, context, MoE-vs-dense, vision

| Aspect | Fact | Class |
|---|---|---|
| Identity | **Qwen4-35B-A3B** — Qwen Team, released **December 2026** (announcement blog "Welcome Qwen 4" ≈2026-12-04; bibtex month=December year=2026) [S1][S2] | SOURCED |
| Openness | Apache-2.0 open weights (`Qwen/Qwen4-35B-A3B`); flagship **Qwen4-Max** stays API-only; Qwen4 arch already shipped in Qwen3.8-Flash-Next lineage ("Built on the same architecture and training techniques") [S1][S2] | SOURCED |
| MoE vs dense | **MoE, not dense.** 35B total / **3B activated**; 256 routed experts, **top-8 routed + 1 shared**, expert intermediate 512; hidden dim 2048; 40 layers [S1][S4] | SOURCED |
| Extra params | +**20B n-gram embedding** (PLE: "N-gram Embedding: 10,000,000 bigrams/trigrams at layer 2"; the containers stream a 160M × 128 E4M3 table = **19.07 GiB**) + **2B MTP** layer (block 40) [S1][S4][S5] | SOURCED |
| Layout | Hybrid: `10 × (3 × (Gated DeltaNet → MoE) → 1 × (Qwen Sparse Attention → MoE))` — 30 linear-attention (GDN) layers + **10 QSA sparse-attention layers**; QSA: 16 Q / **2 KV heads**, head_dim 256, indexer MQA 4Q/1 shared-K, budget 512 blocks / 2048 tokens [S1] | SOURCED |
| Context | **1,048,576 native** ("Context Length: 1,048,576 natively"; pack ladder serve example uses `max-model-len: 1048576`) [S1][S4] | SOURCED |
| Vision | **Yes** — "Causal Language Model with Vision Encoder"; the radiance containers bundle the **full BF16 vision tower (333 tensors)**; HF pipeline tag `image-text-to-text` [S1][S4][S5] | SOURCED |
| radiance arch name | `model_type: qwen4_moe` **maps to `qwen4exp`** — same plugin `arch/qwen4exp_fp8` the fleet's fn/flash lanes run (2.4.1 boot prints `arch=qwen4exp` [M rounds 1–5]). ARCHITECTURES @ v2.6.0: "Qwen4-35B-A3B (the same architecture at hidden 2048, 40 layers, 256 experts … QSA on 4-token pages at 4, 6, 8 and 12 queries a KV head, **so any of TP1/2/4**)" [S8] | SOURCED |
| 2.4.1 support | **None.** The Qwen4-35B support statement first appears in the **2.5.0** release commit; the 2.4.1-era plugin list the fleet sees (incl. the `qwen35_w8a8@0.1.0` thin-wrapper) has no `qwen4_moe` claim. 2.5.0 even DELETED `arch/qwen35_w8a8/*` (multi-claim `RadArchClaim` consolidation) [S7][S8] | SOURCED (2.5.0/2.6.0 refs) + [I] for the exact 2.4.1 refusal wording |
| Drafter | **DFlash2 merged in every published container** (`RadixArk/Qwen4-35B-A3B-Dflash2`, MXFP4 linears + 2-bit draft head; the iqr-v4 files are all `*-df2.rad`) **plus the native MTP** layer; the TP1 perf table is MTP-depth-driven [S3][S4][S5] | SOURCED |

### R6.2 Q2 — model-file availability and the plane-layout lesson

**The fetch endpoints the fleet already uses resolve fine for Qwen4.** The fetch FORM substitutes
`radianceFetch.url` verbatim (`charts/radiance/values.yaml:153-196`, `services/gpu/prod/values.yaml:2146`
— `https://huggingface.co/StillDeadcode/<repo>/resolve/main/<file>.rad`); I probed both Qwen4 repos
via the same HF API today with no auth — **ungated, public, LFS-resolvable** [S5][S6].

**Builds that exist (StillDeadcode, the fleet's pack author):**

| repo (created) | files | engine req | note |
|---|---|---|---|
| `qwen4-35b-a3b-iq8r-rtn` (2026-12-04) | `qwen4-35b-a3b-iq8r-df2.rad` — **58,201,735,168 B (54.19 GiB)**, lfs `0d1e5635e201971665c6e304e85fe039d8a2bbbe8d857a19f70318e9b0428494` | **2.5.0+** [S5] | data-free RTN int8 + Hadamard, DFlash2 merged, bf16 vision, serve example is `tp: 2`, i8, `max-model-len: 200000`, `max-num-seqs: 16`, `checkpoint-slots: 32` |
| `qwen4-35b-a3b-iqr-v4` (2026-12-05) | **15-rung ladder** iq2r/iq2r-l/iq3r-s/iq3r/iq3r-l/iq4r-s/iq4r/iq4r-l/iq5r-s/iq5r/iq6r-s/iq6r/iq6r-l/iq7r/iq8r — every `*-v4-df2.rad`, GPTQ-calibrated on 12.32M tokens incl. four ~1M-context agentic traces | **2.6.0+** [S4][S6] | size + published quality ladder (file GiB / est. VRAM GiB / KL / top-1): iq4r 40.52/**~21.5**/0.0216/95.12 % · iq5r 44.26/~25.2/0.0150/95.94 % · iq6r 46.75/~27.7/0.0139/96.11 % · iq7r 49.91/~30.8/0.0126/96.29 % · **iq8r 54.50/~35.4/0.0122/96.35 %** — est. VRAM = file minus the 19.07 GiB streamed PLE table [A-verified on the tree bytes] |

**Ledger rows for the lane's `radianceFetch:` (tree API, read today)** [S6]:
- `qwen4-35b-a3b-iq8r-v4-df2.rad` — 58,520,846,336 B, lfs `8992ff09e47b95135af4a12f24722be0d100519fc85200b172105831dbd54ca3`
- `qwen4-35b-a3b-iq4r-v4-df2.rad` — 43,512,446,976 B, lfs `22a77600f3848e6697bef8ca68754bc30a5f8e51a539c4a38ae07a61c35d2c43`
- `qwen4-35b-a3b-iq5r-v4-df2.rad` — 47,526,395,904 B, lfs `e6abbefcff71b7fb0978d29cb52947af217eaa1bb7818e1537804e0abdd6c536`
(PLE table 19.07 GiB streamed from the container at `ngram-placement: disk` — same host-read machine
as fn's 47.68 GiB table, half the size, round-5 [M]; fetch + BusyBox hash at 1000m ≈ hash-class
2.8–6.5 min for 54.5 GiB [A on [M]'s §D4 scaling].)

**Plane layout — what a W7900 TP1 lane actually needs.** Read `abi/rad_planes.h` @ v2.6.0 today
[S9]: `rad.planes` is **not a TP-shard format** — it is the *joined form of one weight operand that
takes several planes* ("scale,zero", "codes,table", "every plane of an fp8 lm head"); the entries
carry "this rank's extents", and **"a selection of one plane is not joined"** (single-plane is
stored as-is). `rad_moe_cb_check` in the same header validates exactly the 2-plane
`codes`+`table` / `scale`+`scale.1` forms for `moe_gemm_q` against libref/libavx rows. So: the
published containers are **TP-degree-agnostic by design** — ARCHITECTURES "any of TP1/2/4" [S8],
the iqr-v4 card's "**TP1/TP2/TP4 compatible**" line (for the 32 measured BF16 super-outlier
experts, but in the sense of one file serving any degree) [S4], and the 2.5.0 commit "…for
TP1/TP2/TP4" [S7]. **The owner's crash today is therefore best read as an ENGINE-VERSION refusal,
not a file-format dead end:** on 2.4.1 the kernel catalogue has no qwen4_moe rows at all, and the
plane-joined `moe_gemm_q` shapes that Qwen4's IQR-V4 experts use arrive with the 2.5.0 libgeneric
refit ("Extracted libgeneric … sinking behind libr4d, libhalo and libr3d", new
`libr3d/r3dh_moe_gemm_q.hip` + `r3dh_iqr_layout.cpp` + `r3dh_i8_layout.cpp`, `abi/rad_planes.h`
touched in the same commit) [S7]. Which exact file the owner pointed at a TP1 lane today, and
whether it was a pre-sharded TP2 export (none is published by StillDeadcode that I could find),
stays **U-43**. The repo's own precedent frame: the "refuses at startup by the name of the first
such weight" pack-refusal class (run0, cited round 1 §Relationship) [M] — a stale-kernel boot is
LOUD by design, so the first boot on the right image IS the receipt (Q6 compute-and-go law, [R
.agents/notes/radiance-multi-instance-roster.md:9-10]).

### R6.3 Q3 — sizing math on 48 GB, KV budgets, honest throughput

**Card facts (corrected against the brief):**

| | Radeon Pro W7900 | Radeon AI PRO R9700 | Class |
|---|---|---|---|
| Silicon | Navi 31, **gfx1100**, RDNA3 | gfx1201, RDNA4 | [S10][S12] |
| VRAM | **48 GB** GDDR6 ECC | 32 GB GDDR6 | [S10][S12] |
| Bus × speed | 384-bit @ 18 Gbps eff. | 256-bit @ 20.1 Gbps eff. | [S10][S12] |
| Bandwidth | **864 GB/s** (0.384×18/8… = 384·18/8; Tom's HW datasheet figure) | **640 GB/s** | [S10][S11][S12][S13] |
| radiance kernel lib | `libr3d` — "the only device library on gfx110x", libhalo-ported; image ships `gfx11-generic` | `libr4d` (the fleet's live path [M]) | [S8][S9] |

The brief's ~512 GB/s (W7900) and ~576 GB/s (R9700) are both wrong; the ratio W7900:R9700 is
**1.35× bandwidth, 1.5× VRAM** [A]. RDNA3 counterweights: no FP8 tensor path (fp8 KV is off the
table for this family anyway — the fleet pair is i8/i4r), gfx11-**generic** codegen in the image
(not gfx1100-tuned), and zero measured radiance throughput on W7900 anywhere ("zero W7900 perf
data exists (RESEARCH §6, confidence 2/10)" [R services/gpu/prod/values.yaml:2376]).

**Weights-side fit** (claimable ~44.7 GiB [R services/gpu/prod/values.yaml:2372]; est.-VRAM column
[S4], which excludes the streamed 19.07 GiB PLE table):

| rung | resident weights | 44.7 − weights | i8 sessions @262144 (~3.2 GiB ea [A]) | i4r sessions (~1.62 GiB ea [A]) |
|---|---|---|---|---|
| iq4r-v4 | ~21.5 GiB | ~23.2 | **~7** | ~14 (VRAM-persists past the M-bar story) |
| iq6r-v4 | ~27.7 | ~17.0 | ~5 | ~10 |
| iq8r-v4 | ~35.4 | ~9.3 | **~2–3** (tight, print-gated) | **~5–6** |
| iq8r-rtn (54.19) | ~35.1 (same split [A]) | ~9.6 | as iq8r-v4 | — |

**KV per-token estimate [A, boot-print-gated — the rounds' standing law]:** TP1 puts BOTH kv heads
on the one rank (the [M] fleet print 7.36 KiB/token is a **per-rank TP2** figure — the one-kv-head
per rank 516 B i8 row × 13 layers + 0.83 KiB indexer reproduces it exactly, round 1 §4.1; TP1
doubles the attn part to 2 × 516 B/layer). For qwen4_moe: 11 kv_attn-binding layers (10 QSA + the
MTP head — the flash doc's "12 QSA layers plus the MTP head" pattern at 40-layer geometry [S14 §2])
→ i8 ≈ 11 × 2 × 516 = **11,352 B ≈ 11.1 KiB** + indexer ~0.7 KiB ≈ **~12 KiB/token at i8 TP1**;
at i4r ≈ 11 × 2 × 260 + 0.7 ≈ **~6.3 KiB/token** (row formula 260/516 — round 1 [S7]). So one
262144 session ≈ **3.1–3.4 GiB (i8)** or ~1.6 GiB (i4r); one **1,048,576** session ≈ **12–14 GiB
(i8)** / ~6.3 GiB (i4r) [A]. (±: the indexer group's per-layer digest for the 128-dim indexer is
unmeasured — the boot print names it, round-1 A1 class.)

**Does 262144-ctx i8 KV fit?** Yes on any rung up to iq8r — but the honest comparison for the
owner is the **q27 contrast**: the dense q27 family costs ~64 KiB effective per token (16 full
attention layers) — one 262144 q27 session ≈ 16 GiB and the lane's pool only funded ~335–409K
aggregate tokens [R services/gpu/prod/values.yaml:2189-2212]. Qwen4's hybrid attention is ~5×
cheaper per session — **that is what the W7900 lane is FOR**: it buys DEPTH (multi-session long
context, up to the native 1M) rather than weight bytes on silicon. 48 GB at 8-bit with a ~12
KiB/token KV profile is the first single-card configuration in the lab where an 8-bit 35B-class
model coexists with several 262k sessions, or one ~1M session (35.4 + 12–14 ≈ 47.4–49.4 —
**over** 44.7 at i8; a 1M session wants either the i4r rung (35.4 + 6.3 ≈ 41.7 fits [A]) or
`kv-resident` host streaming, which the arch supports (§4.5 `qwen4exp_fp8` sets `kv_stream_ok`;
only tp:1/tp:2 streamed paths are tested [S14]; host mirror ~6.8 KiB/retained-token/rank [S14 §3.9]
≈ 7.2 GiB for one 1M i8 session — and the **D18 memlock drop-in landed**, `memlock unlimited` +
Unevictable 88.21 observed at the lc boot [R DECISIONS.md §D38 DECIDED boot-read note], so the
round-2 pinned-RAM blocker is closed for this lane).

**Decode throughput — honest expectations [A][I]:** bandwidth-bound single-stream ceiling =
active-bytes-per-token ÷ card bandwidth. ~3B active params: iq8r reads ≈ 3.1–3.4 GB/token →
W7900 ceiling ≈ **255–280 tok/s**; iq4r ≈ 1.6–1.7 GB → ceiling ≈ 510. Real efficiency at
single-stream decode lands ~35–55 % of the naive ceiling — anchored by the ONLY comparable upstream
TP1 measurement: **one R9700, iq4r-v4: 138 tok/s unspeculated, 215 at `num-speculative-tokens: 2`,
204 at 3** [S3] (138 ÷ 640-vs-1.65-GB ceiling ≈ 35 %). Scaling by bandwidth and discounting RDNA3
(libgeneric-sunk shared kernels help, but gfx11-generic codegen + older WMMA path hurt): W7900
iq4r ≈ **110–215 tok/s**, iq8r ≈ **95–190 tok/s** per stream [I]; the DFlash2/MTP uplift is a
measured ×1.5–1.6 on this model [S3]. Fleet comparables for the owner's judgement: fn/i4r at TP2
serve ~117 tok/s per-request lines / 259 aggregate [M round 3 R3.5], and the long-context lane's
profile is 524288-window depth at cap-3 [R roster row 7]. **The repo test law forbids encoding any
throughput figure into a lane profile** [R test_w7900_reprice.py:1-14] — the band above is
decision-support only, adjudicated by first boot (Q6 compute-and-go).

### R6.4 Q4 — engine-version support matrix (Qwen4, rad_planes, gfx1100; q27-relevant changelog)

Release chain (Codeberg tags, all fetched today) [S7][S8][S15]:

| tag | date | Qwen4 / plane / gfx11-relevant content |
|---|---|---|
| **2.4.1** (current pin) | 2026-11-29 | no `qwen4_moe` support; `arch/qwen35_w8a8` thin wrapper still present (matches the fleet boot list [M, brief]); libr3d exists but the joined-plane MoE rows are narrower |
| **2.5.0** | 2026-12-04 | **"Qwen4-35B-A3B support. Full serving on arch/qwen4exp_fp8 (qwen4_moe)"** — tokenizer-compat auto-discovery, 4-token-page QSA at gqa 4 and 8 **across all four KV formats (bf16/i8/i6r/i4r) for TP1/TP2/TP4**; DFlash2 drafter support (`h128_gqa8w` attention + df2 recipe); IQR-V4 recipe + Gram calibration script; IQ8R recipe "with checkpoint-slots guidance"; **libgeneric extraction sunk behind libr4d/libhalo/libr3d** (new `libr3d/r3dh_moe_gemm_q.hip`, `r3dh_iqr_layout.cpp`, `r3dh_i8_layout.cpp` + wa16/w2a8 rows); **ABI 47** (`RadArchClaim` multi-claim; qwen35_w8a8/qwen35moe_* wrapper dirs collapsed); **fixes: gfx10/gfx11 chained-kernel scalar GL1 coherence, libr3d R3dTab padding zero-init (closes #764), TP sharding of BF16-protected MoE experts (#693), Qwen3.8-Flash-Next GDN decode band-ceiling shape check**; **rotated i6r/i4r KV on Qwen3.8-27B (`qwen35_fp8`) (#771)** — the q27 lanes' ruled i6r fallback dtype lands on the dense-27B family here too |
| **2.6.0** (latest; `latest` moved with it 2026-12-05) | 2026-12-05 | QWEN4-35B.md expansion (validated TP1 generation+vision check, **R9700 TP1 decode table, "Set num-speculative-tokens: 2 for this model rather than leaving it at auto"**); new `libcdna` (CDNA1/MI100) + `libv20`; QSA shape additions `r4d_attn_paged_h256_gqa1.hip`, `halo/r4d_attn_paged_h256_gqa{4,8}_bs4.hip`; `tools/pad_tp.py`/`pad_verify.py` touched (TP padding verification); checkpoint-store / prefix-file / parcel modules; DISAGG + CPU-TAIL docs |

Docker Hub image ledger for the chart's DIGEST-LEDGER shape (tag pin + digests-in-comment law, [R
charts/radiance/values.yaml:486-503]; both fetched today) [S16]:
- `2.6.0` amd64 IMAGE MANIFEST `sha256:faa9d6fdc7cccf7dd180270893461c48e81061db1df3e2df60a49045daaf8f6a`; tag INDEX `sha256:b613c28243102b0f748582cd52a9bdac086789f50e0d5ff370016fd152a39c4e`
- `2.5.0` manifest `sha256:25cdef937223b303d6c8657c902da018179a4af2bc97e3ad2c20450027cb82d1`; index `sha256:8d34f9aeff9848da8b3bb7a0f5bccc69293bb238c43f9aca82286343834ce30d`

**Support verdict:** `qwen4_moe` serving = **2.5.0 minimum** (rtn pack states 2.5.0+) [S5],
**2.6.0 for the published IQR-V4 ladder** (pack states 2.6.0+) [S4]. The image bundles kernels for
`gfx1201, gfx12-generic, gfx11-generic, gfx1151` [S8] — the W7900 (gfx1100) runs the
**gfx11-generic / libr3d** path, which is shipped and README-listed ("AMD RDNA3 (`gfx110x`):
`libr3d`") but has **no Qwen4-specific validation published** (all Qwen4 perf/quality checks are
R9700) [S3][S8]. That is the honest residual risk of this lane, not the model or the file.
The q27-crash-adjacent image bump (the owner's parallel ask) rides the same facts: 2.5.0+ is the
plane/gfx11 fix wave, 2.6.0 adds the QSA shape rows; ABI 47 means everything in the image rebuilds
together — no mixed-ABI exposure inside one `docker.io/stilldeadcode/radiance` tag.

### R6.5 Q5 — lane design sketch (ready to plan) + everything else a new release must move

**Recommended profile block — EIGHTH release of `charts/radiance`, resting, unrouted-first.** Shape
faithful to the q27 block ([R services/gpu/prod/values.yaml:2092-2399]) — chart is mechanism, the
lane subtree is data:

```yaml
# services/gpu/prod/values.yaml — charts: map (beside radiance-long-context, :237-240)
radiance-q435:                      # owner names the lane; appset derives gpu-radiance-q435
  namespace: default
  ServerSideApply: "false"
  chart: radiance                   # one chart, eight releases — no chart dir is created

# lane subtree (foot of file, after radiance-long-context):
radiance-q435:
  app-template:
    modelPath: /models/radiance/qwen4-35b-a3b-iq8r-v4-df2.rad
    radianceFetch:
      lfsSha: 8992ff09e47b95135af4a12f24722be0d100519fc85200b172105831dbd54ca3
      url: https://huggingface.co/StillDeadcode/qwen4-35b-a3b-iqr-v4/resolve/main/qwen4-35b-a3b-iq8r-v4-df2.rad
      marker: /models/radiance/.staged-$LFS_SHA
    controllers:
      radiance:
        replicas: 0                 # resting-lane law; owner scale act flips it
        containers:
          radiance:
            env:                    # REQUIRED five + the lane's authored leaves
              - {name: RADIANCE_MODEL_PATH,  value: /models/radiance/qwen4-35b-a3b-iq8r-v4-df2.rad}
              - {name: RADIANCE_KV_CACHE_DTYPE, value: "i8"}     # i4r open per R6.3
              - {name: RADIANCE_SERVED_ID,   value: qwen4-35b-radiance}
              - {name: RADIANCE_TP,          value: "1"}         # EQUALS the pod claim
              - {name: RADIANCE_MAX_MODEL_LEN, value: "262144"}  # 1M open question U-47
              - {name: RADIANCE_NGRAM_PLACEMENT, value: "disk"}  # the 19.07 GiB PLE table
              - {name: RADIANCE_NUM_SPECULATIVE_TOKENS, value: "2"}  # upstream TP1 ruling [S3]
              - {name: RADIANCE_PREFIX_CACHE_MIB, value: "8192"}     # OWNER-RULE — see band note
              - {name: RADIANCE_PREFIX_CACHE_TTL, value: "0"}       # fleet TTL-0 era [R D26]
            resources:
              requests: {cpu: "8", memory: "40Gi", amd.com/gpu-w7900: "1"}
              limits:   {cpu: "8", memory: "40Gi", amd.com/gpu-w7900: "1"}   # Guaranteed pair law
```

No `RADIANCE_HOST_POOL_MIB`/`RADIANCE_PLACEMENT` (all ~16.25 GiB of experts are inside the
resident weights — no host tiering needed at TP1-iq8r [A on S4/S5]); no `RADIANCE_TP_WIRE` (TP1);
no `RADIANCE_ROPE_SCALING` (native 1M trained, no extension needed — the YaRN question is moot for
this model, and round-1's "no YaRN kernel row attested for gfx11" warning [M] never fires here).
The FORM's five-required-env guards and the fallback-8 seqs byte are unchanged
[R charts/radiance/values.yaml:242-246, 363]. **Missing FORM arms to decide at planning:**
`checkpoint-slots` (both pack cards serve with `checkpoint-slots: 32`; the FORM has NO arm —
accept the engine-auto slots instead, or author a new OPTIONAL arm = chart change with suite
teeth) and `kv-host-tokens` (needed only under the 1M streaming profile, U-47) [R
charts/radiance/values.yaml:288-337].

**Sizing verdicts:**
- **PVC:** the 300 GiB `llama-swap` claim holds fn 113.32 + q27 28.76 = 142.08 GiB [R
  services/gpu/prod/values.yaml:2132-2136]; +54.5 (iq8r-v4) → **196.6 / 300** — fits with ~103 GiB
  headroom [A]; first boot downloads + hashes once, marker-skip after (fetch FORM law). U-3's
  owner df-check rides the same boot.
- **Host RAM:** node allocatable **172.65 GiB**, standing co-tenant requests **22.60 GiB** (46
  pods), long-context pair **120 GiB booted by default** (D35/D36 law) [R values D27/D33/D36
  brackets, roster :71-76]. A 40Gi pair beside the booting lc lane sums **182.60 > 172.65 —
  SCHEDULE-blocked as the fleet stands**, exactly the D36 co-boot class; the lane therefore ships
  replicas 0 and co-boots only with the owner's deliberate scale-down (the switch law is
  load-bearing for scheduling). A ≤28Gi band that would co-exist is NOT recommended: the pack's
  load path + prefix tier + checkpoint store price 40Gi-class by the q27 D27 precedent [R
  values:2274-2277]. **Band print adjudicates (D28(6)/D30 law).**
- **Pool:** `amd.com/gpu-w7900` claim "1" — but the live advertisement at the last read is
  **ABSENT** (7448 card not visible in the VM; ids row shipped, node still exposes only
  `amd.com/gpu` + `amd.com/gpu-r9700`) [R DECISIONS D8/D10 :186-199, EXPLORE :286, :302-305, :397].
  **Owner hardware leg first** (passthrough + reboot window); the Q5/Q6 compute-and-go discipline
  then verifies at deploy: no `gpu-w7900` print → lane Pends LOUD, row re-ruled, never guessed.

**The trio, stated exactly:** (1) **chart entry** — the `charts:` map stanza above; NO new
`charts/<name>` dir (the roster `chart: radiance` override is the sanctioned one-chart-many-lanes
law [R values:159-181]); (2) **values block** — the subtree above (the appset's `index $.Values
$appName` channel [R values:1529]); (3) **proxy entry** — **the documented SKIP**: radiance lanes
carry no ingress host (keyless cluster-internal posture; a host would publish the surface the
peers hops exist to keep private) [R values:285-291, charts/radiance/values.yaml:658-663]; the
route to the engine is the llama-swap `peers:` hop. No secrets → no custom-values leg (trio law's
skip) [R values:149-152].

**What ELSE must change (the count-law blast radius of release #8) — every guard that enumerates:**
- `tests/notes/radiance-roster.sh` — the SEVEN-claimant grammar (`:10-11,38-45,332-343`), the
  seven-lane claim table bound at three surfaces (`:465-507`), T2 re-derives every claim count /
  replicas / served id / memory pair from the tree — all shift SIX→EIGHT-era re-pin (the C04
  precedent wave).
- `charts/radiance/tests/radiance_testlib.py` — `NEW_LANE_NAMES`/`ALL_LANE_NAMES`
  (`:1269,1317`), `TP1_LANE_NAMES` += this lane (`:1334`, it joins the W7900 pool tuple),
  `LANE_POOL_CLAIM`/`LANE_CONTEXT`/`LANE_KV_AUTHORED` asserts (`:1338-1372`), and the fleet-count
  prose the suite pins ("all seven bars ride the fallback" `:1009-1017`; the `FLASH_PAIR_LAW` data
  row `:1864-1873`).
- `charts/radiance/tests/receipt_gate.py` — `LANES` tuple + `EXPECTED_SERVED` map (six lanes at
  262144 + the depth lane's 524288 `:98-103,227`) gains an EIGHTH row keyed to this lane's
  profile; the seqs-bar law (fallback 8 here — the lane authors nothing) and the NEAR_FULL item
  (`:190`) re-target per-lane; `test_w7900_reprice.py` premise legs (pool token + 48 GB figure
  named beside the lane's bytes) apply by shape.
- `charts/llama-swap/tests/` — "seven radiance hops + one strata hop" parity (`test_config_parity.py:334`)
  → eight hops IF routed; `test_new_roster.py:186` "main alternation += all seven"; a new
  `evidence/radiance-q435-peers-expected.yaml` per the D13 per-peer-key law (evidence files exist
  one-per-hop). **The UNROUTED precedent is sanctioned and recommended first:** radiance-i4r
  "Shipped UNROUTED: no catalog row carries the id yet, so the peers floor 1 is inert — C04 lands
  the trio and flips floor and rows together" [R roster :75] — the q435 lane can boot, prove its
  receipts, then route.
- `tests/pipeline-models/surface.sh` M9 (the catalog ladder) — **rungs are FULL** (urgent
  9/8/7/6/5/4/3, default 5/4/3/2/1/0/0; the single named `default==low==0` exception is already
  spent on radiance-long-context; a second non-strict trio reddens by design, and an eighth
  strict trio is arithmetically impossible — negative rungs barred) [R DECISIONS D11]. Routing
  decision is the owner's: re-rank all eight, widen the named list by a dated NAMED amendment, or
  ship UNROUTED (recommended).
- `.agents/notes/radiance-multi-instance-roster.md` — SEVEN→EIGHT claimants, the row, the
  steady-state bookings (this lane spans pools vs the TP2 tier: claims never contend with R9700
  lanes once the pool exists; the RAM rows above bind), and the never-default law (six of seven
  rest at 0 → seven of eight).
- `charts/radiance/templates/NOTES.txt` — the era-marker grammar ("SEVENTH release" wave,
  `:25-42`) gains its EIGHTH marker + the TP1-on-W7900 booking sentences.
- Renovate note: the `# renovate: datasource=docker depName=docker.io/stilldeadcode/radiance` pin
  at `charts/radiance/values.yaml:483-484` manages the image bump fleet-wide in ONE place — a new
  release adds no pin, it inherits the chart's (this is why the image-tag question is chart-side,
  not lane-side, and why the parallel freshness answer lands on every lane at once).

### R6.6 Contradictions and how to weigh them

1. **Brief's "~512 GB/s / 35 GB dense / 14–15 tok/s"** vs [S10][S11] (864 GB/s) and [S1][S3] (MoE,
   138–215 tok/s measured on the slower R9700 at 4-bit). Weight: **sources win**; the brief's frame
   understates the lane by ~10×. Kept the arithmetic visible so the owner can see exactly which
   premise moved.
2. **"57B params"** (orcarouter blog [S17]) vs the model card's "35B with 3B activated, plus 20B
   n-gram embedding and 2B MTP" [S1]. Weight: card is authority; 57 = 35+20+2 reads as the
   third-party's total-params sum [I].
3. **iq8r-rtn's `tp: 2` serve example** vs "TP1/TP2/TP4 compatible" (iqr-v4 card) / "any of TP1/2/4"
   (ARCHITECTURES) [S5][S4][S8]. Weight: the rtn card is WIP-updated (README 1,631 bytes; the doc
   calls the same recipe) and the ARCHITECTURES line is arch-level, not file-level; the ladder card
   is the one that names TP-compat explicitly. **Recommend the ladder file for the lane; rtn
   stays the fallback** [I].
4. **2.5.0 vs 2.6.0 requirement** — two different packs, two different stated minima [S4][S5];
   consistent, not conflicting: pin **2.6.0** and both are satisfiable.
5. **README "libr3d … the only device library on gfx110x"** vs every Qwen4 number measured on
   RDNA4 [S8][S3]. Weight: support is real (arch + kernels shipped); **validation on gfx1100 is
   not published** — the honest risk statement for the plan, closed only by the lane's own boot +
   receipts (U-45).

### R6.7 Implications for the plan (what the planner should decide differently)

1. The lane is a **real candidate, not a research dead end** — files, engine support, host fit, and
   the trio shape all exist; the two gates are the **owner's hardware leg** (gpu-w7900
   advertisement) and the **image bump** (2.6.0), neither of which is code-shaped.
2. **Pack choice = rung choice = product choice**: iq8r-v4 = quality-first with a tight 2–3-session
   i8 envelope; iq4r-v4 = the measured 138/215-tok/s profile with ~7-session room. One lane per
   rung, family law (the q27 i8↔i4r pair precedent) says the repo tolerates twin-lane families —
   but the W7900 pool has ONE slot, so **at most one TP1-35B lane, and it contends the pool with
   q27/flash-tp1** (today's absent-pool mootness aside).
3. **Author `num-speculative-tokens: 2`** (upstream's dated TP1 ruling [S3]) — and note the q27
   contrast: on this family the flag DOES own the MTP drafter depth (unlike q27's "the flag simply
   doesn't own the drafter" [R values:2180-2182]); the DFlash2 head rides in-pack regardless.
   Interaction of MTP-depth vs the in-pack DFlash2 on one boot is UNPUBLISHED — U-46.
4. `max-model-len: 262144` first (fleet-uniform with the receipt gate and every `limit.context`
   expectation), the 1M window only after receipts — a 1M-authored lane hits the round-1 §7.5
   per-lane-gate problem (`EXPECTED_SERVED`/catalog-context collisions) plus the untested-ish
   streamed path on RDNA3: **two owner rulings, not one** [I].
5. The lane authors **its own prefix-cache tier** (the pod-cgroup math is its own; do not
   harmonize with the flash pair — D38's "do not harmonize" precedent) and inherits the TTL-0 era
   byte [R roster :76, DECISIONS D26/D38].
6. Ship **resting + UNROUTED** first (replicas 0, no catalog trio, no peers hop, or an inert-hop
   row per the i4r precedent); the trio-flip-with-receipts sequence (C03→C04) is the rehearsed
   path and dodges the M9 ladder fight until the owner has a boot print to rank by.
7. **All count guards re-pin in one wave** (the C04 "SEVEN→" precedent wave): roster note,
   roster.sh grammar, radiance_testlib tuples, receipt_gate map, NOTES.txt markers, (if routed)
   llama-swap parity + evidence file. A plan that adds the subtree without them is designed-red
   BY CONSTRUCTION — the suite re-derives from the tree every run [R roster note :19-21].

### R6.8 Open questions (round 6)

- **U-43 [owner]** What exact file + lane produced today's "shape this kernel does not serve"
  crash — the rtn 54.19 GiB file, a community build, or a TP2-sharded export from somewhere
  outside the StillDeadcode roster? The published ladder is TP-flexible [S4][S6], so if a
  TP2-only export exists it is not from the pack author; this determines whether the lesson
  generalizes beyond "2.4.1 ≠ qwen4".
- **U-44 [owner, hardware]** Is the W7900 passed through (or planned to be) into the gpu VM? Every
  live read says NO (virtio GPU only, pool absent, both existing TP1 lanes un-schedulable today)
  [R DECISIONS D8/D10, EXPLORE :302-305, :397]. The q27 + flash-tp1 rows ride on this same answer —
  one leg closes three lane premises.
- **U-45 [boot receipt]** Does the gfx11-generic/libr3d catalogue SERVE every `qwen4_moe` row the
  boot plan requests (no host-kernel fallback for the hot path)? All published Qwen4 evidence is
  RDNA4 [S3]. The boot's kernel-plugin lines + `/diagnostics` answer it in one read (round-1
  receipt-gate idiom).
- **U-46 [boot receipt]** On a pack with BOTH the in-pack DFlash2 head and the native MTP: does
  `num-speculative-tokens: 2` drive MTP (per [S3]'s table), coexist, or conflict with the df2
  weights (the q27 law "the flag simply doesn't own the drafter" was about a DIFFERENT drafter
  class)? The boot's drafter line names it.
- **U-47 [owner ruling]** Window: 262144 first (recommended, fleet-uniform), and does the lane
  ever author 1M — and if so via i4r-KV-resident (fits: est. 41.7 GiB [A]) or `kv-resident`
  streaming (needs a new FORM arm for `kv-host-tokens`, and [S14 §6.3] says the streamed path is
  tested at tp1/tp2 — fine for this shape)?
- **U-48 [owner ruling]** `checkpoint-slots: 32` appears in both pack serve examples but the FORM
  authors no such channel [R charts/radiance/values.yaml:288-337] — accept engine-auto slots
  (recommended first boot) or commission a new OPTIONAL arm (chart change + suite teeth)?
- **U-49 [owner ruling]** Memory band 40Gi pair + replicas 0 + deliberate scale-up (D36 co-boot
  math says 182.60 > 172.65 while lc boots); the boot print adjudicates, the D28(6)/D30 law holds.
- **U-50 [owner ruling]** Routing: ship UNROUTED first (recommended — i4r precedent), or re-rank
  the M9 catalog for an eighth trio / widen the named default==low==0 exception [R DECISIONS D11].

### R6.9 Sources (all read 2026-12-07; tags pinned per item)

- [S1] https://huggingface.co/Qwen/Qwen4-35B-A3B (card) — December 2026 release, Apache-2.0,
  "35B with 3B activated, plus 20B n-gram embedding and 2B MTP", 40 layers, `10 × (3 × (GDN → MoE)
  → 1 × (Qwen Sparse Attention → MoE))`, 256 experts / 8+1, hidden 2048, QSA 16Q/2KV head 256 +
  indexer 4Q/1KV head 128, "Budget: 512 blocks or 2048 tokens", **context 1,048,576 native**,
  vision-encoder model type, Qwen4-Max pointer, reasoning_effort levels.
- [S2] https://huggingface.co/blog/qwen4 ("Welcome Qwen 4", ≈2026-12-04) — multimodal MoE,
  1M-token window; llama.cpp/ollama/unsloth/mlx support lines.
- [S3] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/docs/QWEN4-35B.md —
  `qwen4_moe`→`qwen4exp` plugin mapping, tokenizer-compat, IQR-V4 + IQ8R recipes,
  42,168,680,448 B / 39.27 GiB validated export, "All 20,992 routed projections matched their
  expected plane layouts", "the RDNA4 kernel catalogue provides this combination", TP1 int8-KV
  generation+vision check, **R9700 TP1 decode table (138/215/204/192/173 at spec 0/2/3/4/5)** and
  "Set num-speculative-tokens: 2", davetha community builds, PLE table 19.07 GiB.
- [S4] https://huggingface.co/StillDeadcode/qwen4-35b-a3b-iqr-v4/raw/main/README.md — "Needs
  radiance 2.6.0 or newer", full rung table (size / est. VRAM / KL / top-1), "32 measured BF16
  super-outlier routed experts … TP1/TP2/TP4 compatible", "Rungs up to iq5r-v4 / iq6r-s-v4 fit
  comfortably on a single 32 GB card (tp: 1, ngram-placement: disk)", serve example (`tp: 1`,
  `max-model-len: 1048576`, `checkpoint-slots: 32`, `num-speculative-tokens: 3` on 2×R9700),
  bf16 vision tower (333 tensors), DFlash2 in every file.
- [S5] https://huggingface.co/StillDeadcode/qwen4-35b-a3b-iq8r-rtn/raw/main/README.md — 54.19 GiB
  file, "radiance … (2.5.0+, AMD RDNA4 / ROCm)", RTN+Hadamard composition table, serve example
  (`tp: 2`, `max-num-seqs: 16`, 200000, `checkpoint-slots: 32`), "Context | 262,144+ tokens
  (trained up to 1M)".
- [S6] https://huggingface.co/api/models/StillDeadcode/qwen4-35b-a3b-iqr-v4/tree/main?recursive=true&blobs=true
  and …/qwen4-35b-a3b-iq8r-rtn/tree/main?recursive=true&blobs=true — exact byte sizes + LFS oids
  (ledger rows in R6.2); https://huggingface.co/api/models?author=StillDeadcode&limit=150 — full
  author roster, both Qwen4 packs created 2026-12-04/05, trending top-2.
- [S7] https://codeberg.org/api/v1/repos/StillDeadcode/radiance/commits?sha=v2.6.0&limit=40 —
  the **v2.5.0 commit message** (Qwen4 support text, libgeneric extraction, ABI 47, the
  gfx10/gfx11/libr3d fixes, #693/#764/#771/#801/#802/#808 PR attributions, i6r/i4r on Qwen3.8-27B)
  and the v2.6.0 file lists (`libcdna/`, `libv20/`, `r4d_attn_paged_h256_gqa1`,
  `halo_attn_paged_h128_gqa8w` modified, `pad_tp.py`, ckpt_store, DISAGG/CPU-TAIL).
- [S8] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/docs/ARCHITECTURES.md —
  `qwen4exp_fp8` row (arch ids `qwen4exp`,`qwen4_moe`; "any of TP1/2/4"; QSA page grammar),
  ABI 47, the `linear_retired` refusal rule, full plugin table.
- [S9] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/abi/rad_planes.h — joined-plane
  form: `rad.planes` header/entries ("this rank's extents"), **"a selection of one plane is not
  joined"**, `rad_moe_cb_check` (moe_gemm_q 2-plane codes+table / scale+scale.1 validation,
  libref+libavx); https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/docs/KERNELS.md —
  libr3d = "AMD RDNA3 (gfx1100..1103 …), libhalo's, ported; the only device library on gfx110x".
- [S10] https://www.techpowerup.com/gpu-specs/radeon-pro-w7900.c4147 — W7900: Navi 31 RDNA3,
  48 GB GDDR6, **384-bit @ 2250 MHz (18 Gbps effective)**;
  https://www.tomshardware.com/.../radeon-pro-w7900-dual-slot... — "**864 GB/s**" datasheet figure;
  https://www.amd.com/en/products/graphics/workstations/radeon-pro/w7900.html — 48 GB GDDR6, RDNA3.
- [S11] bandwidth arithmetic [A]: 384 × 18e9 / 8 = 864 GB/s (and 512 GB/s would need 10.7 Gbps —
  refuted by both sources).
- [S12] https://www.techpowerup.com/gpu-specs/radeon-ai-pro-r9700.c4290 — R9700: 32 GB,
  256-bit @ 20.1 Gbps = 640 GB/s, RDNA4;
  [S13] https://localaimaster.com/blog/radeon-ai-pro-r9700-local-ai — "32GB of GDDR6 on a 256-bit
  bus at **640 GB/s** … RDNA 4" (cites Phoronix + AMD datasheet).
- [S14] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/docs/KV-STREAMING.md — §2
  per-token tables ("12 QSA layers plus the MTP head bind kv_attn"; 6.55 + 0.83 KiB per rank at
  tp2), §3.8 host gate + "host-pool-mib sizes the experts' tier and cannot make room", §3.9 floors
  + "only tp: 1 and tp: 2 have run" (§6.3), §4.5 `qwen4exp_fp8` sets `kv_stream_ok`, decode-table
  arithmetic.
- [S15] https://codeberg.org/api/v1/repos/StillDeadcode/radiance/tags?per_page=60 — tag chain +
  dates (v2.5.0 2026-12-04, v2.6.0 2026-12-05, v2.4.1 2026-11-29).
- [S16] https://hub.docker.com/v2/repositories/stilldeadcode/radiance/tags?page_size=60 — image
  digests for 2.5.0/2.6.0 (both forms, chart-ledger shape), `latest` == 2.6.0 since 2026-12-05.
- [S17] https://www.orcarouter.ai/blog/qwen4-35b-a3b-open-weights-release — third-party
  "57B params / 106 GiB BF16" framing (weighed against [S1] in R6.6.2).
- Repo [R], read this session: `.agents/plans/2026/2026-11-cf-161-chore-update-radiance-1/`
  {RESEARCH.md rounds 1–5, DECISIONS.md D8/D10/D11/D26/D27/D34–D38, EXPLORE.md §Live receipts/
  §D26/§D38, STATE.json}; `.agents/notes/radiance-multi-instance-roster.md`;
  `services/gpu/prod/values.yaml` (charts: map :150-241; q27 block :2092-2399; fn/flash/lc blocks;
  ingress skip :285-291; fetch URLs :1588/:2146/:2453/:2662/:2842/:3040/:3547);
  `charts/radiance/values.yaml` (FORM :204-368, image/digests :480-503, init :586-650, persistence
  :665-711); `charts/radiance/tests/` {receipt_gate.py :92-227, radiance_testlib.py :1009-1372,
  test_w7900_reprice.py :1-60}; `tests/notes/radiance-roster.sh` :10-507;
  `charts/llama-swap/tests/` {test_config_parity.py :334, test_new_roster.py :186, evidence/};
  `charts/radiance/templates/NOTES.txt` :25-42.

### R6.10 Confidence per finding (peer review)

| Finding | Class | Conf. | Weakest point / what raises it |
|---|---|---|---|
| Qwen4-35B-A3B = MoE (3B active), 1M native ctx, vision, Apache-2.0, Dec-2026 | SOURCED (card+blog+qwencloud) | 9/10 | Model card is first-party; blog corroborates; one third-party "57B" sum reconciled. |
| radiance support: none in 2.4.1, full TP1/TP2/TP4 in 2.5.0, packs want 2.5.0+/2.6.0+ | SOURCED (tag msgs + 2.6.0 docs + pack cards) | 9/10 | Four independent sources agree; the exact 2.4.1 refusal string isn't in the docs — U-43. |
| Published pack ledger (files/bytes/LFS shas, ungated) | SOURCED (HF API, today) | 10/10 | Direct tree reads; sha values are the API's `lfs.oid`. |
| TP-flexibility of the published files (what the W7900 TP1 lane needs) | SOURCED (card + ARCHITECTURES + 2.5.0 msg) | 8/10 | "TP1/TP2/TP4 compatible" is explicit for the ladder; rtn card silent — ladder preferred; boot verifies. |
| rad_planes = joined weight-operand form, not TP-degree format | SOURCED (v2.6.0 header) | 9/10 | Verbatim header text; the owner's crash mapping is [I]. |
| W7900 864 GB/s / 48 GB / gfx1100; R9700 640 GB/s | SOURCED (TechPowerUp + Tom's HW + AMD page) | 9/10 | Three-source agreement; brief's 512 refuted arithmetically. |
| iq8r fits one 48 GB card (~35.4 est. + ~3.2 GiB/session i8); 1M needs i4r or streaming | SOURCED (pack table) + ARITHMETIC | 7/10 | est.-VRAM is the author's number; my ~12 KiB/token KV estimate has the indexer-head uncertainty (U-45); boot print closes. |
| Throughput band 95–215 tok/s (rung-dependent), spec-2 uplift ~1.5× | MEASURED-on-R9700 × bandwidth scaling, INFERRED for gfx1100 | 5/10 | Zero W7900 Qwen4 data anywhere (repo law even forbids encoding it — deliberately decision-only); [S3]'s 35 % efficiency anchor is one build. |
| Pool premise: gpu-w7900 currently absent on node gpu | REPO (live receipts, 2026-11-30/12-02) | 8/10 | Receipts are 7 days old; the owner's today-crash hints a card may now be visible — U-44 settles it. |
| Count-law blast radius of release #8 (7→8 everywhere incl. FULL M9 ladder) | REPO (guards enumerated by content) | 9/10 | Read the suites directly; the UNROUTED-first path demonstrably shrinks the llama-swap half (i4r precedent). |
| Host-RAM: 40Gi pair co-boot-blocked at 182.60 > 172.65 while lc boots | REPO + ARITHMETIC | 9/10 | D36 co-tenant census is fresh (2026-12-05); resting-lane discipline resolves it. |

**Adjacent (not core):** the same 2.5.0 wave lands rotated i6r/i4r KV on Qwen3.8-27B (#771) —
directly relevant to the q27 lanes' ruled "one-line edit to i6r" fallback, which the fleet note
today sources to 2.4.0; an image bump silently strengthens that fallback [S7] (owner's parallel
freshness question, cited here for the record only).
