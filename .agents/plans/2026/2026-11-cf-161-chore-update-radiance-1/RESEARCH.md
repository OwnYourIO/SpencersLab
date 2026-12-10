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

## ROUND 7 (2026-12-08): q27 plane-crash fix paths (U-43 adjudication)

Round 7 of this run (`agent-research`, 2026-12-08). Brief: adjudicate **U-43's fix path for the
q27 lane**. `radiance-q27` (TP1, W7900 pool, `qwen3.8-27b-iq8r-dflash.rad`) died its first-ever
boot on 2.4.1 with `shape this kernel does not serve` — `dflash.blk.*` stored 2-plane, host
`avx_gemm_nt_q` "no layout that joins them (abi/rad_planes.h)". Fleet bumped to 2.6.0 (D39-A,
merged); the re-boot is STILL crash-looping exit 1 (log tail with the owner in parallel — both
branches covered in R7.5). Five questions: repo bytes (Q1), pack inventory (Q2), engine join
support + pad tools (Q3), drafter shape + runtime escape hatches (Q4), ranked verdict table (Q5).

**Method note.** Repo bytes read from this worktree at `file:line`; HF facts from the live API
(no auth, ungated); engine facts read **today** from `codeberg.org/StillDeadcode/radiance` raw at
the pinned tags (the commits API list route works; the single-commit detail route 404s
anti-scraper — header history was therefore proven by **byte diffs of the same file across tags**,
which is stronger than a file list anyway; the archive download is also anti-scraper-blocked, so
source reads were per-file raw fetches). Evidence classes continue: **[S##]** SOURCED (external,
read 2026-12-08 — the register extends round 6's numbering), **[R path:line]** REPO file fact,
**[M]** measured receipts from rounds 1–6, **[A]** arithmetic, **[I]** inference.

### R7.0 TL;DR (round 7)

1. **Q1:** All three 27B lanes pin the **same file**, `StillDeadcode/qwen3.8-27b-iq8r-dflash` →
   `qwen3.8-27b-iq8r-dflash.rad` (30,876,340,224 B, lfs `9388f4c0…fcc`), byte-identical
   modelPath/url/lfsSha at [R services/gpu/prod/values.yaml:2112,2162-2163 / :2705,2708-2709 /
   :2894,2898-2899]. `radiance-q27` is TP1 + `amd.com/gpu-w7900: 1` + i8 KV; the two siblings are
   TP2 on `amd.com/gpu-r9700: 2` [R :2250/:2774/:2970]. The fetch FORM curls that URL verbatim and
   sha256-gates it [R charts/radiance/values.yaml:156-196] — a crash-looping **engine** container
   therefore means staging already passed; the refusal is engine-side.
2. **Q2:** There is **no published single-plane build of the dflash 27B anywhere** — the pack's
   repo carries exactly one `.rad` [S18]. The 16-level `table=` recipe line on every
   `dflash.blk.*` IS the crash: that encoding is **`w4nla8h`** (`codes=u4[1x1],
   scale=bf16[1x128], table=f32{1x16}/fwht128`) [S33][S19] — a codebook-TABLE form. Sibling
   ladder files (`*-iqr-v3/v4`) merge the **same DFlash2 drafter but as OCP-MXFP4** linears and
   are **served TP1 by example** ("`--tp 1`", "files up to IQ5R fit one 32 GB card") [S21];
   `qwen3.8-27b-iq8r.rad` carries **no dflash at all — an int8 MTP head** [S22].
3. **Q3:** `abi/rad_planes.h` changed in exactly one window commit — **2.5.0** (8,747→11,692 B,
   the single hunk adds `rad_moe_cb_check`, the 2-plane `codes`+`table` validator **for
   `moe_gemm_q`/`moe_gemm_q_mod4` only**, libref+libavx); **2.6.0 does not touch it**
   (byte-identical) [S25][S24]. Host `gemm_nt_q` join acceptance in 2.6.0 (`host_layout_gemm_q`,
   new `abi/rad_host_planes.h`) is `scale`+`scale.1` or `scale`+`zero` — **not `codes`+`table`**
   [S35]; the device side carries `w4nl` table handling **only in the MoE family** (`r4d.moew4*`)
   [S36], and libr3d/libhalo/libr4d ship **no plain-gemm table-code row** [S37]. `tools/pad_tp.py`
   is NOT a re-sharder: it pads **HF safetensors** (bf16) with zero heads/rows so dims divide by
   a TP world, runs pre-conversion, and TP3.md says in terms **"radiance needs neither"** — it
   cannot touch a `.rad`'s plane layout and is a DEAD fix path for q27 [S26][S28].
4. **Q4:** On a TP1 qwen35 boot the drafter's linears ride the `gemm`/`gemm_nt_q` family (its
   draft-head ops `dflash_*` have device rows, incl. on gfx11) — the refusal has no *device*
   alternative to move to. But there IS a proven **runtime escape hatch**: `num-speculative-tokens:
   0` ("`0` disables drafter" [S30]) and the plugin source gates the whole drafter on
   `ctx->max_spec > 0` — taps, `declare_dflash2`, and the MTP head are **declared only when the
   deployment speculates** ("its ~0.5 GB of weights would otherwise be loaded and never issued")
   [S39][S38]. Undeclared ⇒ not planned ⇒ the plane refusal cannot fire. One caveat: the core
   erases `drafter_` only AFTER `declare:` (bringup:2006) — it is the **arch plugin's**
   `max_spec>0` gate (828/1084/1371), not the core's erasure, that skips the weights; verified in
   the 2.6.0 bytes. Drafts only ever changed speed, never output [S19][S21].
5. **Q5 verdict (ranked):** O1 = **one env byte** `RADIANCE_NUM_SPECULATIVE_TOKENS: "0"` on the
   q27 lane (sourced escape, no download, costs the drafter speed); O2 = **file swap to
   `qwen3.8-27b-iq8r-v4.rad`** (29,618,270,208 B, lfs `474cb9fc…04d`) — restores the drafter via
   its MXFP4 channel and matches the ladder card's explicit TP1 serve [S20][S21]; O3 = file swap
   to `qwen3.8-27b-iq8r.rad` (MTP int8, lfs `db3929b9…ff`) keeps speculation on int8 rows; O4 =
   upstream re-export ask (correct ASK re-framed: "serve `w4nla8h` on plain gemm / publish a
   gfx11-served dflash 27B", not "a TP1 shard"); O5 = park (git already renders replicas 0).
   pad_tp.py is REJECTED outright. A zero-byte A/B — scale the **TP2** sibling on R9700 with the
   same file — discriminates "file unserved everywhere" from "gfx11-only coverage gap" in one boot.

### R7.1 Q1 — repo truth: the three 27B lanes, at bytes

All three 27B releases of `charts/radiance` fetch the **same pack** (values are D43-shape:
modelPath / env `RADIANCE_MODEL_PATH` / composed `--model` move together or not at all):

| lane (subtree) | modelPath | radianceFetch.url | lfsSha | TP | KV | pool claim | replicas |
|---|---|---|---|---|---|---|---|
| `radiance-q27` (:2103) | `…/qwen3.8-27b-iq8r-dflash.rad` (:2112, env :2244-2245) | `…/StillDeadcode/qwen3.8-27b-iq8r-dflash/resolve/main/qwen3.8-27b-iq8r-dflash.rad` (:2163) | `9388f4c0d1a050b1254f5a9c0e47b7fbf753248792a29b5072f9698957badfcc` (:2162) | **1** (:2250) | i8 (:2246) | `amd.com/gpu-w7900` 1/1 (:2437/:2441) | 0 (:2171) |
| `radiance-q27-tp2` (:2684) | same (:2705, env :2768) | same (:2709) | same (:2708) | 2 (:2774) + wire wht6 | i8 | `amd.com/gpu-r9700` 2/2 | 0 |
| `radiance-q27-i4r` (:2878) | same (:2894, env :2941) | same (:2899) | same (:2898) | 2 (:2970) | i4r (:2962) | `amd.com/gpu-r9700` 2/2 | 0 |

All three ride `marker: /models/radiance/.staged-$LFS_SHA` (sha-keyed — file-swap-safe) and the
262144 window; the trio shares the D39-B Burstable band (requests 20Gi / limits 40Gi).
**The HF repo path is `StillDeadcode/qwen3.8-27b-iq8r-dflash`** (the fetch FORM substitutes the
URL verbatim: `PACK=<modelPath>`, `URL=<url>`, curl-resume + `sha256sum` equality gate against
`lfsSha`, marker touched only on match [R charts/radiance/values.yaml:152-196]). The image is the
D39-A bump `docker.io/stilldeadcode/radiance:2.6.0`, single composing site, digest ledger
`faa9d6fd…`/`b613c282…` [R charts/radiance/values.yaml:481-516]. **Boot-sequence inference:** a
pod that crash-loops with the engine exiting 1 has passed the fetch sidecar (staging failures die
in the initContainer with `radiance staging:` lines and never exec the engine) — so the current
crash-loop is an engine-side refusal, class to be named by the log tail.

### R7.2 Q2 — pack inventory: every published 27B variant, and the drafter-channel map

**The crashing pack's repo holds exactly ONE `.rad`** — no ladder, no tp-suffixed variants, no
drafter-off sibling in-repo [S18]: `qwen3.8-27b-iq8r-dflash.rad`, 30,876,340,224 B (28.76 GiB),
lfs `9388f4c0…fcc`, plus `q38-27b-iq8r.recipe` (4,676 B), README, LICENSE. README facts that
matter here [S19]:

* Speculator: "DFlash2, its linears on a **16-level integer codebook (four bits)** in the same
  rotated domain … its vocabulary head as **2-bit codes**". Recipe lines: every `dflash.blk.*` =
  `rtn table=-127;-97;-75;-58;-43;-30;-18;-6;6;18;30;43;58;75;97;127 group=128 scale=bf16
  transform=fwht128`; `dflash.draft_head.weight` = `rtn codes=u2 zero=u8 group=128 scale=f16`;
  `dflash.fc.weight` also tabled. The trunk is plain `gptq codes=i8 … scale=u8 scale2=bf16
  transform=fwht128` — served by the i8 rows (the crash named only `dflash.blk.*`).
* Serve example **`tp: 2`**; "Tested on 2× Radeon AI PRO R9700 at 200K … the drafter on" — the
  pack's only published validation is TP2/RDNA4 [S19].
* "The drafter's depth … `num-speculative-tokens: N` states one, **`0` turns speculation off**."
* Needs-statement is stale ("built from main after 1.17.0") — predates the 2.x refactor wave.

**StillDeadcode 27B roster (HF author API + search, 2026-12-08)** [S23][S20][S22]:

| repo | drafter channel | file(s) relevant to q27 | engine floor | TP statement on the card |
|---|---|---|---|---|
| `qwen3.8-27b-iq8r-dflash` | **DFlash2, 16-level table codebook** (the crash class) | 28.76 GiB single file | "after 1.17.0" (stale) | `tp: 2` example; "2×R9700 tested" |
| `qwen3.8-27b-iqr-v4` (15-rung ladder) | DFlash2 merged, linears **OCP-MXFP4**, vocab head 2-bit | `iq8r-v4` 29,618,270,208 B `474cb9fc…04d`; `iq7r-v4` 27,535,077,376 `1b790efa…`; `iq6r-v4` 24,234,201,088 `35f022d7…`; `iq5r-v4` 20,854,829,056 `91b626df…`; `iq4r-v4` 17,626,689,536 `65e224ec…` | "after 1.16.0" | **`--tp 1` serve example**; "files up to IQ5R fit one 32 GB card … use `--tp 2` for the larger ones" |
| `qwen3.8-27b-iqr-v3` (15-rung) | same OCP-MXFP4 channel | `iq8r-v3` 29,618,270,208 B `3af53024…` … | 1.15.0+ | `tp: 2` example; "smaller files fit one 32 GB card (`--tp 1`)" |
| `qwen3.8-27b-iq8r` | **NO dflash — int8 MTP head** | `qwen3.8-27b-iq8r.rad` 30,007,828,480 B (27.95 GiB) `db3929b95e4e66514b8f157252ee117b951c0e0bbebbe5a73e2cc4f393fbcaff` | 2.x-era fine (plain i8 rows) | `tp: 2` example (int8 MTP = int8 rows) |
| `qwen3.8-27b-fp8`, `-mxfp4`, `-uncensored-*`, `swift1.5-*` | retired formats / fine-tunes | the MXFP4 trunk container is what 2.x refuses outright (the lane's PRE-C02 pack, run0 precedent) | — | — |

**Is there any published single-plane build of the dflash 27B? NO.** A full HF search
(`dflash`, `qwen3.8-27b`, author sweeps) finds `.rad` builds with the dflash drafter only from
StillDeadcode [S23]; `z-lab/Qwen3.8-27B-DFlash2` (+ GGUF) and `incoai`/`syvai` are
safetensors/GGUF, not `.rad`. The plane-count lesson: "2-plane joined" is a property of the
**codebook-TABLE encoding** (`w4nla8h`), not of TP degree — round 6 already proved `rad.planes`
is the joined-form of one weight operand, "a selection of one plane is not joined", and the
published containers are TP-degree-agnostic by design [round-6 R6.2, S9]. The card text searches
for 'plane'/'tp' return: no plane statements; TP statements only as the serve examples above.
Quality anchors for a swap [S19][S20][S22]: dflash-pack KLD 0.00039 / top-1 99.19 % (public
split, 464k positions) · iq8r-v4 KLD 0.00046 / 99.22 % (PRIVATE split, 1.05M positions) ·
iq8r(MTP) KLD 0.00055 (tier T1, 155k) — **tiers differ; not directly comparable** [I].

### R7.3 Q3 — engine join support in the window, and what pad_tp.py actually is

**`abi/rad_planes.h` history (byte-diff across tags, commits-API list + raw reads)** [S25][S24]:

| tag | size | delta |
|---|---|---|
| v2.4.1 (2026-11-29, `fe12b49a61`) | 8,747 B | — |
| v2.5.0 (2026-12-04, `e96d7d3f0f`) | 11,692 B | **one hunk: adds `rad_moe_cb_check`** — "Shared codebook-expert multi-plane layout validation for `moe_gemm_q` / `moe_gemm_q_mod4` (libref and libavx)"; accepts `codes` TILED u4/u5/u6 + `table` TABLE f32 (extent `1<<bits`), and `scale`+`scale.1`, `transform=fwht128` mandatory, dtype rows `w4nla8h/w4nl64a8h/w4nl32a8h/w5nl64a8h/(w6nl64a8h libref-only)/w4nl64a8i8h/w4nl32a8i8h` |
| v2.6.0 (2026-12-05, `63965a4e2c`) | 11,692 B | **byte-identical to 2.5.0** (`cmp` clean) |

So the window's only plane-ABI change is the 2.5.0 wave — and it **widens the MoE codebook
validators**, not plain gemm. The 2.6.0 changelog (file lists from the tag commit's file touch,
round-6 [S7] + today's listings) ships `libcdna`/`libv20`, QSA shape rows
(`r4d_attn_paged_h256_gqa1`, halo `gqa{4,8}_bs4`), ckpt-store/parcel modules, and EDITS the pad
tools — nothing that adds a table-code plain-gemm row [S24].

**Host side @2.6.0** [S35]: `libavx/avx_planes.cpp` is byte-identical across the whole window
(unchanged 2.4.1→2.6.0); `avx_planes.h` was slimmed to a shim over the new
`abi/rad_host_planes.h` ("shared host-side joined-plane reading & layout hooks for libref and
libavx … identical layout acceptance across both CPU libraries"). Its `host_layout_gemm_q` — the
layout hook behind `avx_gemm_nt_q` — accepts exactly: (`scale`,`scale.1`) with i8 codes (the
iq8r 2-level-scale trunk form), or (`scale`,`zero`) for the zp grid `{w2a8, w4a8_asym,
w4a8i8_asym, w4a16_asym, w5a16, w5a8i8}` (the 2-bit-vocab-head family). The `codes`+`table`
form exists on the host ONLY as `host_moe_cb_layout` — **the MoE ops**. Conclusion [S35][S36][S37]:
**on 2.6.0, a plain-gemm `w4nla8h` (codes+table) weight has no host join and no device row on
any shipped library** — the device libs keep `w4nl` exclusively in the MoE family (`moe_w4_nl()`
feeds `r4d.moew4*` tags; the table must equal `kW4nlTable` or the load refuses it by name
[S36][S33]), while gfx11's device coverage ships rows for exactly the formats the LADDER uses:
`r3d_gemm_iqr.hip`+`r3d_iqr_layout.cpp` (trellis trunk), `r3d_gemm_mxfp4a8.hip` (the v4 ladder's
MXFP4 drafter linears), `r3d_gemm_nt_q_w2a8.hip` (the 2-bit vocab head) [S37][S36]. **Prediction:
the 2.6.0 re-boot of the SAME file hits the SAME class** (possibly re-worded) — which is exactly
what "still crash-looping" is consistent with.

**`tools/pad_tp.py` / `tools/pad_verify.py`** — read at v2.4.1, v2.5.0 and v2.6.0 [S26]:
byte-identical 2.4.1→2.5.0; edited in 2.6.0 (16,399→18,234 B; 5,799→7,182 B) to ADD
per-expert-2-D MoE naming (`moe.experts.N.{gate,up,down}_proj` + MXFP8 `weight_scale_inv` pairs,
Raon/DeepSeek). Docstrings: "pad a Llama/Qwen-style **HF safetensors checkpoint** to a geometry
that divides by a tensor-parallel world size, **with zero weights** … `pad_tp.py SRC DST --heads
36 --kv-heads 9 --ff 8448 --gdn-k 18 --gdn-v 54 --moe-ffn 768 --sparse`" (SRC/DST are checkpoint
dirs; a tiny safetensors reader/writer; rewrites `config.json` head/ff counts), and
`pad_verify.py SRC PADDED` "prove a pad_tp.py output is exactly the source plus zeros". It is
**not a `.rad` re-shard tool, not a plane tool, and not installed** (TOOLS.md: radiance installs
8 `rad-*` binaries; these are repo-side scripts) [S27]. TP3.md names its purpose and dismisses
it: "pads a checkpoint for **an engine without an attention world** (zero heads appended … at the
cost of a second container and of computing zeros) … **radiance needs neither**" [S28]. **Verdict:
option (b) is REJECTED BY CONSTRUCTION** — the q27 weights already divide by 1 (it is TP1), and
nothing in the tool touches plane layout. If a DEV brief ever cites it, this is the citation to
kill it with.

### R7.4 Q4 — drafter shape on a TP1 boot, and the runtime escape hatches

*Which kernels read `dflash.*`:* the drafter's `blk.*` linears ride the same `gemm`/`gemm_nt_q`
family as the trunk (their operands per the schema table: `a`, `a_scale`?, `b`w(+joined planes),
`b_scale`w → `y`) [S29]; the draft-head ops proper (`dflash_markov_greedy(_f32)`, `dflash_select`,
`dflash_tree`, `dflash_conv`) ride the Draft-heads op family and have device rows including
`libgeneric` bf16 kernels and `plugin/spechub` (`^gfx1[12]` — RDNA3 AND 4) [S29][S31][S36]. On
the W7900 the device library is **libr3d — the only device library on gfx110x**; `libavx` is the
production host fallback, `libref` is refused for production [S31]. A joined plane operand that
no selected kernel can read is refused LOUD at startup — the selector's `weight_refusal` names
the weight, its encoding and the tag ("does not read 'X' encoded …"; a DEVICE kernel without a
layout hook refuses n_planes>1 as "reads 'X' as stored, and it is N planes of …") [S40], and the
launch-time variant is the "issued at N, which kernel … does not serve" abort [S38].

*The escape hatch (source-proven at v2.6.0)* [S39][S38]:
`arch/qwen35_fp8/qwen35_fp8.cpp` — the taps the drafter needs are declared **only under
`if (ctx->max_spec > 0)`** (:828, "only when the container carries the drafter AND THE DEPLOYMENT
SPECULATES"); `declare_dflash2(...)` runs **only `if (m.n_taps > 0)`** (:1084); the struct comment
:199 — "The DFlash2 drafter, **declared only when the container carries one and the deployment
speculates**"; and the MTP head at :1371 `want_mtp = … (g.max_spec > 0 || calib_mtp_layer) &&
!m.n_taps` — "Declared only when the deployment speculates, since its ~0.5 GB of weights would
otherwise be **loaded and never issued**". `ctx.max_spec` is the resolved `n_spec`
(bringup:1131 `bc.max_spec = cfg_.n_spec`), and `num-speculative-tokens: 0` is the documented
operator spelling ("`0` disables drafter; `auto` uses the container's drafter") [S30][S19].
Therefore **`num-speculative-tokens: 0` ⇒ `dflash.blk.*` are never declared, never in the kernel
plan, never loaded — the refusal class cannot fire** [I on sourced mechanism, high confidence].
(The core's own `drafter_ = RadDrafterDecl{}` at bringup:2006 runs only after `declare:` and is
NOT the saving arm; the arch-plugin gate is — worth stating because a reader of only the core
would conclude the opposite.) Side facts: `spec-ngram` (prompt-lookup drafting) is accepted once
the drafter is off (the ERR at bringup ~:2040 fires only when a head is declared), but the
chart's serve FORM has no `RADIANCE_SPEC_NGRAM` arm — not a repo option [R charts/radiance/values.yaml:309-315].
There is no `drafter-off` key and no df1-vs-df2 runtime channel; `draft-window: adaptive` /
`draft-coupling` only reshape speculation. **Cost of spec-0:** decode loses the drafter uplift
(this family: upstream's own numbers put IQ8R steps at 22.0 ms chained WITHOUT a drafter vs 26.5
with DFlash2 per step — a step with the drafter accepts ~12.5 tokens, so the drafter is a real
throughput asset; spec-0 keeps EXACT output, drafts "change the speed, never the output")
[S38][S19].

**Runtime escape vs file fix, one line each:** spec-0 = boot on the SAME file minus the drafter
speed; a ladder/iq8r swap = boot WITH a drafter whose formats gfx11 actually ships rows for.
Re-export under the **df2** recipe (MXFP4 linears — the 2.5.0 wave's `df2 recipe` channel) would
produce exactly what the v4 ladder files already are [S21][S24].

### R7.5 Q5 — verdict table (ranked), with per-option boot expectations and both crash branches

Ranking law: boot-proof × product value ÷ byte cost; every option's receipt is the boot's own
print (Q6 compute-and-go law, roster:9-10 [M]).

| # | option | bytes moved | cost / risk | BOOT-TIME EVIDENCE EXPECTATION |
|---|---|---|---|---|
| **O1** | **`RADIANCE_NUM_SPECULATIVE_TOKENS: "0"` on `radiance-q27`** (the serve FORM's existing OPTIONAL arm; "0" is a VALUE under the `[ -n ]` law, same as the TTL arm [R charts/radiance/values.yaml:302-315]) | ONE env entry in the q27 subtree + test re-pin wave (see R7.7) | Loses the drafter's ~1.5× decode uplift on this lane ONLY; zero download; mechanism SOURCED (R7.4); suite fights back (the absence bar + "the flag doesn't own the drafter" prose must be dated-rewritten) | Same file, same config otherwise: startup passes `declare:`, prints the decide/speculation reading with the drafter NOT declared (no `speculation: '<name>' proposes…` line), then `kv: pool backs …`; **no `dflash` weight named**. If it STILL names a plane refusal → the trunk itself (not the drafter) is unserved → escalate to O2 and U-52 |
| **O2** | **Swap the q27 pack to `StillDeadcode/qwen3.8-27b-iqr-v4` → `qwen3.8-27b-iq8r-v4.rad`** — 29,618,270,208 B (27.59 GiB), lfs `474cb9fc49714a56455a26c0ab3049bd029dc1abae31e4eb9cc66026f0edf04d`, url `https://huggingface.co/StillDeadcode/qwen3.8-27b-iqr-v4/resolve/main/qwen3.8-27b-iq8r-v4.rad` | 4 bytes/lane (modelPath :2112 + env :2244-2245 + url :2163 + lfsSha :2162) + ledger/roster/boot-note wave; first boot downloads 27.6 GiB + hashes ~1.4-3.5 min class [M §D4-scaled]; PVC 142.08→~170/300 GiB (old file stays, marker-gated; U-3 df-check) | Drafter RESTORED (MXFP4 linears + 2-bit head — rows shipped on libr3d/libhalo/libr4d); trunk IQR-V4 has libr3d rows since 2.5.0; quality tier ~equal (R7.2 caveat); the v4 card's serve example is `tp: 1` (on RDNA4); W7900 remains an unvalidated arch (round-6 U-45 law holds); the card's fp8 KV example must NOT be copied (repo law: 2.x refuses fp8 for these families [R charts/radiance/values.yaml:259-262]) | `radiance staging: complete` (new marker name = new sha), `declare:` with ~the same op count, then **`speculation: 'dflash2' proposes … ONE block pass …`** (or the auto depth line naming the head) — drafter ACTIVE; no plane refusal; `kv: pool backs` at i8 262144. If it refuses, the named weight tells which row of the ladder's family is missing on gfx11 — new U-line, boot closes it |
| **O3** | **Swap to `StillDeadcode/qwen3.8-27b-iq8r` → `qwen3.8-27b-iq8r.rad`** — 30,007,828,480 B (27.95 GiB), lfs `db3929b95e4e66514b8f157252ee117b951c0e0bbebbe5a73e2cc4f393fbcaff`, url `…/qwen3.8-27b-iq8r/resolve/main/qwen3.8-27b-iq8r.rad` | same 4 bytes/lane shape | Keeps speculation via the int8 MTP head (plain i8/int8 rows — the best-attested rows on gfx11); pre-IQR recipe (KLD tier differs); MTP chains one forward per draft token (slower than DFlash2's block on this arch per the plugin comment) | as O2 but the head names the MTP (serial `drafts N token(s) a step`) |
| **O4** | **Upstream re-export ask** (Codeberg issue / HF ask): "serve `w4nla8h` on plain `gemm` (or publish the 27B dflash pack via the df2/MXFP4 recipe and gfx11 validation)". Template in R7.7 | zero local | Gated: the ask is INDEFINITE; the O2 file already IS the df2 form, so this only pays if the owner specifically wants the codebook drafter or the fixed engine | n/a (local lanes run O1/O2 meanwhile) |
| **O5** | **Hold q27 parked** — git already renders `replicas: 0`; the crash-looper is the owner's manual scale-up | zero repo | Costs the owner their W7900 proof-of-life; nothing else in the fleet depends on q27 booting (the trio rests; routes 502 loud by law) | n/a |
| **R** | ~~`tools/pad_tp.py` route~~ | — | **REJECTED**: pre-conversion HF-checkpoint padding for TP divisibility; "radiance needs neither"; it cannot read or rewrite a `.rad` plane layout (R7.3) | — |

**Free discriminator (zero bytes, run before or between):** scale `radiance-q27-tp2` (same file,
2×R9700). If TP2-R9700 **boots** while TP1-W7900 refuses ⇒ libr4d carries a row I could not name
and the gap is gfx11-specific ⇒ O2 is right for ALL THREE lanes eventually (the TP2 lanes keep
their drafter). If TP2-R9700 **refuses too** ⇒ the file's drafter form is unserved everywhere on
2.x ⇒ the pack README's "tested 2×R9700" is older-engine history, and the trio should share one
format decision. Either answer kills a whole hypothesis class.

**Branch 2 — the re-boot fails with an UNKNOWN (non-plane) error.** Then U-43's plane question is
already CLOSED by the first boot (the 2.6.0 load cleared the join), and the new failure is a
different line to adjudicate. Class map, first read per class [M boot-note receipts; R .agents/notes/radiance-q27-boot.md]:

| signature in the tail | class | first leg |
|---|---|---|
| `radiance staging:` lines in the INIT container, engine never execs | fetch/hash (NOT this bug — bytes are sha-gated) | re-check lfsSha byte |
| `--kv-cache-dtype`/config-parse refusal | YAML/FORM | compare the startup echo `rendered … for model` + the rendered file (receipt item 1) |
| `PSP`, `discovery`, `-2`, small-BAR-adjacent device errors | firmware/passthrough family (U-51 class) | D39 engine law: driver-ownership changes need the full 12V drain; do NOT re-seat by retry |
| `shape … does not serve` naming a NON-dflash weight (e.g. `mtp.draft_head`, trunk band) | engine coverage on gfx11-generic, new row class | name the weight + encoding from the refusal (it is designed to be quotable); that IS the receipt — file the U-line |
| `Out of memory`/cgroup kill (exit 137 vs 1) | band vs print (D30 print-vs-cgroup law) | q27 host side is tier 16384 + slot store + base inside the 40Gi LIMIT (requests 20Gi books scheduling only) — `limit - printed >= 4` is receipt item 4 |
| Pending, no logs | scheduling (the trio's 150-vs-allocatable law is dead since D39-B 20Gi; W7900 advertisement is the live check, `amd.com/gpu-w7900: 1` was RECEIVED 2026-12-07, U-44 closed) | `kubectl describe pod` events |

### R7.6 Contradictions and how to weigh them

1. **Pack card "Tested on 2×R9700, drafter on" [S19]** vs **source truth "no plain-gemm table-code
   row exists on 2.6.0 in any library" [S35-S37]**. Weight: both can be true — the test predates
   the 2.5.0 refactor wave (~133k lines removed; the card's floor "after 1.17.0" [S19] names the
   era, and 2.4.1 already refused this file for the lab). The TP2 discriminator experiment (R7.5)
   resolves which reading the fleet lives by; no claim here rests on it either way.
2. **2.5.0 "libgeneric extraction … plane kernels" (round-6 framing, D39-A note)** vs **the header
   actually only grew the MoE validator in that wave [S25]**. Weight: the bytes win — the 2.5.0
   wave DOES widen `w4nl`/iqr device coverage but strictly in MoE/IQR/MXFP4 op families; round 6's
   "engine-version refusal, not a file-format dead end" is only half right: it is an
   engine-version refusal OF A FILE-FORMAT CLASS that 2.6.0 still does not serve on plain gemm.
3. **Brief's "2-plane dflash export might be TP2-sharded"** vs **rad_planes = joined weight-operand
   form, TP-agnostic [round-6 R6.2, S9] + Q1 bytes (one file, three lanes)**: the shard theory is
   dead — the same file is what the TP2 lanes fetch. No TP2 export exists.
4. **v4 card serve example uses fp8 KV [S21]** vs **repo law fp8 KV refused on 2.x [R
   charts/radiance/values.yaml FORM comment]**: repo law stands — swap changes pack bytes only,
   never the KV byte.

### R7.7 Implications for the plan — byte-level micro-lane recipe (DEV-ready)

**Recommended decision (coordinator/owner):** run the free TP2 discriminator (owner scale act),
then **O1 now** (boots the lane same-day, loses only speed), with **O2 as the follow-up lane**
(restores the drafter with its own TEST/REVIEW wave). O1+O2 compose harmlessly (spec-0 becomes
inert once the file's drafter is served — but if O2 lands first, skip O1 entirely).

**O1 micro-lane (one env byte + re-pin wave).** Homes (all read today):
1. `services/gpu/prod/values.yaml` q27 subtree: add the two env lines after `RADIANCE_MAX_MODEL_LEN`
   area (order in the list is not the composed order — the FORM orders them); the composed line
   `num-speculative-tokens: 0` renders between `prefix-cache-ttl` and `max-num-batched-tokens`
   per serve.sh's opts sequence [R charts/radiance/values.yaml:290-315]; dated rider must cite
   D39/U-43 + R7.4; the ABSENCES comment block ("no RADIANCE_NUM_SPECULATIVE_TOKENS … the flag
   simply doesn't own the drafter" [R services/gpu/prod/values.yaml:2189-2197]) gets the
   supersede-bracket (annotate, never erase).
2. Tests: `charts/radiance/tests/radiance_testlib.py` — add `"--num-speculative-tokens": "0"` to
   `Q27_PROFILE` (:425), DROP the flag from `Q27_ABSENT_FLAGS` (:462) with the reason rewritten
   (:460 comment), and handle the derivation flow: `q27_tp2_profile()`/`q27_i4r_profile()`
   (:1849/:1863/:1867) spread `**Q27_PROFILE` — decide explicitly whether the TP2 siblings TAKE
   the byte (evidence-consistent if the file is unserved everywhere) or pop it (keeps their
   drafter); the lane-scoped `ABSENT_FLAGS_BY_LANE` pattern (:933) shows the sanctioned shape for
   per-lane differences. Re-run: composed-vector equality (executes the shipped FORM), the
   eight-absence bar, `test_q27_lane.py:137-148`.
3. `.agents/notes/radiance-q27-boot.md`: add `num-speculative-tokens: 0` to the witness profile
   block (:252-258) in composed order (after `prefix-cache-ttl: 0`) — the note is machine-diffed
   against the sandbox-rendered booted config [M D26/D27 review precedent].
4. `charts/radiance/tests/test_rope_channel.py` + `tests/services/radiance-relocation.sh`:
   env-list legs re-derive from the subtree; expect green if (1) renders (grep before declaring).

**O2 micro-lane (pack swap).** Four bytes per lane moved TOGETHER (the D43 dual-edit legs red on
any half-move): modelPath (:2112 / :2705 / :2894), env `RADIANCE_MODEL_PATH` (:2244 / :2768 /
:2941), url (:2163 / :2709 / :2899), lfsSha (:2162 / :2708 / :2898); marker stays
`.staged-$LFS_SHA`; Q27 pack ledger comments + pack-name literals live in
`charts/radiance/tests/radiance_testlib.py`, `test_rope_channel.py`,
`tests/services/radiance-relocation.sh`, `charts/llama-swap/tests/evidence/radiance-q27-i4r-peers-expected.yaml`,
`.agents/notes/radiance-q27-boot.md` (grep list machine-produced today); roster row + NOTES
prose ride the same wave. Swap the TRIO or the q27 lane only, per the TP2 discriminator result —
a trio swap keeps the "same pack, three profiles" family law the suite assumes (the tp2/i4r
builders are pure DATA derivations) [I].

**U-43 closure wording (for DECISIONS, coord-owned):** the crash file was
`StillDeadcode/qwen3.8-27b-iq8r-dflash` (`qwen3.8-27b-iq8r-dflash.rad`, lfs `9388f4c0…fcc`),
served TP1 on the W7900; the refusal class is the pack's **codebook-table (`w4nla8h`) drafter
linears**, unserved by plain-gemm rows on 2.6.0 host AND device libraries (byte-verified source);
it is NOT a TP-shard artifact (all three lanes fetch the identical file); 2.6.0 was never going
to boot this file with the drafter on.

### R7.8 Open questions (round 7)

- **U-52 [log tail, in flight]** The 2.6.0 crash-loop's exact tail: plane-error (expected by
  R7.3/R7.5) vs new class → Branch 2 table decides the next line. Owner fetch in parallel with
  this round.
- **U-53 [boot A/B, owner scale act]** Does `q27-tp2` (same file, 2×R9700) boot on 2.6.0? One
  boot discriminates file-unserved-everywhere from gfx11-only gap (R7.5).
- **U-54 [boot receipt, O2-only]** Do the v4-ladder formats (IQR-V4 trunk + MXFP4 drafter + 2-bit
  head) resolve fully on `libr3d/gfx11-generic` on the W7900? Every published v4/df2 number is
  RDNA4; same open class as round-6 U-45, now inherited by the q27 lane.
- **U-43** stays [owner] until the 2.6.0 boot tail (U-52) lands — this round has closed its FIX
  PATH question; the boot print closes the receipt.

### R7.9 Sources (all read 2026-12-08; register continues [S17])

- [S18] https://huggingface.co/api/models/StillDeadcode/qwen3.8-27b-iq8r-dflash/tree/main?recursive=true&blobs=true — 5 files, one `.rad` 30,876,340,224 B, lfs `9388f4c0…fcc`.
- [S19] https://huggingface.co/StillDeadcode/qwen3.8-27b-iq8r-dflash/raw/main/README.md — drafter = 16-level codebook + 2-bit head; recipe lines (`table=…`, fwht128); `tp: 2` example; 2×R9700 test; KLD 0.00039/99.19%; speed 55.0/59.9/70.4 ms; `0` turns speculation off; "after 1.17.0".
- [S20] https://huggingface.co/api/models/StillDeadcode/qwen3.8-27b-iqr-v4/tree/main?recursive=true&blobs=true (+ …/iqr-v3, …/iq8r) — full ladders, bytes + lfs oids (ledger rows in R7.2).
- [S21] https://huggingface.co/StillDeadcode/qwen3.8-27b-iqr-v4/raw/main/README.md — DFlash2 merged, linears OCP-MXFP4; `--tp 1` serve example + "IQ5R fits one 32 GB card"; KL ladder; "after 1.16.0"; recipes/ incl. no-drafter in engine repo.
- [S22] https://huggingface.co/StillDeadcode/qwen3.8-27b-iq8r/raw/main/README.md — int8 MTP head, no dflash; 30,007,828,480 B; KLD 0.00055 (T1).
- [S23] https://huggingface.co/api/models?author=StillDeadcode&limit=200 + search `dflash`/`qwen3.8-27b` — author roster (11 27B repos); non-StillDeadcode dflash hits are safetensors/GGUF; davetha's `.rad` builds are Qwen4-only.
- [S24] https://codeberg.org/api/v1/repos/StillDeadcode/radiance/commits?sha=v2.6.0&limit=25 — `63965a4e2c` 2.6.0 (one-line msg), `e96d7d3f0f` 2.5.0 (FULL message verbatim: Qwen4 support, libgeneric extraction, ABI 47, #693/#764/#771 fixes), `fe12b49a61` 2.4.1. (Single-commit detail endpoint: anti-scraper 404.)
- [S25] raw `abi/rad_planes.h` @ v2.4.1/v2.5.0/v2.6.0 — 8,747 / 11,692 / 11,692 B; one 2.5.0 hunk = `rad_moe_cb_check`; `cmp` clean 2.5.0 vs 2.6.0.
- [S26] raw `tools/pad_tp.py`, `tools/pad_verify.py` @ all three tags — sizes 16,399/16,399/18,234 and 5,799/5,799/7,182; `cmp` 2.4.1==2.5.0 both; docstrings + diffs read in full.
- [S27] raw @v2.6.0 docs/TOOLS.md — installed `rad-*` set; `rad-kbench --model model.rad` resolves container kernels; recipe/quantiser grammar.
- [S28] raw @v2.6.0 docs/TP3.md:207-209 — "radiance needs neither".
- [S29] raw @v2.6.0 docs/OPS.md — `gemm_nt_q` schema (:140), Draft-heads op table (:474-500), env/troubleshooting (§Unresolved ops).
- [S30] raw @v2.6.0 docs/GUIDE.md — config table: `num-speculative-tokens | auto | 0 disables drafter` (:135,:169); qwen3.8-27b serve example (:70-77).
- [S31] raw @v2.6.0 docs/KERNELS.md — library table (libr3d "the only device library on gfx110x"; libavx production host kernels; libref refused in production; spechub `^gfx1[12]`).
- [S32] raw @v2.6.0 docs/DIAGNOSE.md — diagnose mode; conditions/startup-report frame (read; not load-bearing).
- [S33] raw @v2.6.0 docs/MOE-W4.md:91-133 — `w4nla8h` = `codes=u4[1x1],scale=bf16[1x128],table=f32{1x16}/fwht128`; table is a kernel arg; foreign-table loads refused by name.
- [S34] raw @v2.6.0 docs/IQR.md:21,54,62-63 — scalar-codebook form; "with the DFlash2 drafter (the recipe's, on the 16-level codebook) 55.0/59.9/70.4" — ties [S19]'s speed table to the codebook drafter.
- [S35] raw `libavx/avx_planes.cpp` (2.4.1==2.6.0 `cmp`), `avx_planes.h` (both), `abi/rad_host_planes.h` @v2.6.0 — `host_layout_gemm_q` accept list; `host_moe_cb_layout` MoE-only.
- [S36] raw `kernelcommon/rad_gpu_layout.h` @v2.6.0 — `moe_w4_nl()`→`r4d.moew4*`; `moew4_table_is_kernels`/`kW4nlTable`; MXFP4 device layout (`r4d.mxfp4.*`); IQR/trellis rows.
- [S37] contents API listings @v2.6.0: `libhalo/`, `libr3d/`, `libr4d/` (plus root + docs) — `r3d_gemm_iqr.hip`, `r3d_gemm_mxfp4a8.hip`, `r3d_gemm_nt_q_w2a8.hip`, `r3d_iqr_layout.cpp`; no plain-gemm table-code row anywhere.
- [S38] raw `core/engine_bringup.cpp` @v2.6.0 — bc.max_spec (:1131); auto-resolve + "speculation: off — this container carries no draft head" (:1524-1546); IQ8R step note (:1543-1546); `declare:` (:1990); `drafter_ = RadDrafterDecl{}` post-declare (:2006); spec-ngram-vs-head ERR (~:2040); `core/runtime/issue.cpp:762` "does not serve" abort.
- [S39] raw `arch/qwen35_fp8/qwen35_fp8.cpp` @v2.6.0 — :199-203, :828-839 (taps under `ctx->max_spec > 0`), :1084 (`declare_dflash2` iff `n_taps>0`), :1360-1372 (MTP declared only when speculating).
- [S40] raw `core/plugin/select.cpp` @v2.6.0 — `weight_refusal()` message shapes; device-kernels-without-layout-hook refuse joined operands.
- [S41] contents API: `core/`, `core/runtime/`, `core/plugin/`, `abi/` listings @v2.6.0 (file-name evidence for the row-family claims).
- Repo [R], read this session: `services/gpu/prod/values.yaml` (charts map :155-237; q27 subtree :2103-2460 — modelPath :2112, ledger+D39 riders :2135-2160, fetch :2161-2164, ABSENCES :2189-2204, env :2244-2351, D39-B resources :2420-2432; tp2 :2684-2877; i4r :2878-3084); `charts/radiance/values.yaml` (fetch FORM :135-196, serve FORM :204-355, image ledger :481-516); `charts/radiance/tests/radiance_testlib.py` (:234, :425, :448-471, :920-935, :1712, :1849-1870, :1965, :2226); `charts/radiance/tests/test_q27_lane.py` (:137-148); `.agents/notes/radiance-q27-boot.md` (:241-258); ticket folder (STATE.json `d38_d39_pr`, DECISIONS :920-974, FRICTION tail, CARD.yaml, RESEARCH rounds 1-6); grep inventory for `9388f4c0|iq8r-dflash` across charts/tests/scripts/notes.

### R7.10 Confidence per finding (peer review)

| Finding | Class | Conf. | Weakest point / what raises it |
|---|---|---|---|
| Q1 three lanes pin one file, TP/KV/pool table | REPO (bytes today) | 10/10 | Direct `file:line`; worktree = merged D39 state. |
| The crashed form = `w4nla8h` codebook table on `dflash.blk.*` | SOURCED ([S19] recipe + [S33] table + [S34]) | 9/10 | Encoding identity is verbatim; the exact stored plane COUNT inside the `.rad` bytes is unprobed (file not downloaded here) — the boot tail names the weight anyway. |
| 2.6.0 still serves no plain-gemm codes+table (host or device) | SOURCED ([S25][S35][S36][S37]) | 8/10 | Read the accept lists + row listings, not the 2 GB kernel catalogue exhaustively; the TP2 A/B (U-53) or a second boot tail settles it. |
| pad_tp.py cannot fix this | SOURCED ([S26][S28]) | 10/10 | Tool source + docstrings + TP3 sentence. |
| spec-0 skips drafter declaration/weights | SOURCED ([S30][S39]) | 9/10 | Plugin source explicit ("declared only when the deployment speculates"); one notch short of a print — the first spec-0 boot prints the receipt (no dflash weight named). |
| O2 v4 file boots the q27 lane on W7900 | SOURCED formats + INFERRED gfx11 coverage | 6/10 | Rows exist (libr3d iqr/mxfp4/w2a8) but every published validation is RDNA4; U-54 boot closes it — same class as U-45. |
| O1 restores boot with quality unchanged | SOURCED + [I] | 8/10 | Drafts never change output [S19/S21]; W7900 has zero q27 boots at all, so trunk rows on gfx11 are attested only via the fn/flash lanes' R9700 prints + libr3d's shipped i8 rows. |

## ROUND 8 (2026-12-08): D40 host-model + gfx11 drafter residuals

Round 8 of this run (`agent-research` micro-round, 2026-12-08). Brief: two focused questions on the
**q435 lane** (`qwen4-35b-a3b-iq4r-v4-df2.rad`, W7900 TP1). **Q-D** decides the lane's host-RAM
requests floor — does the qwen4exp_fp8 / qwen4_moe PLE table (~19.07 GiB) at `ngram-placement: disk`
use the SAME bounded O_DIRECT row-cache path the flash lane uses (host RSS ~0.1-1 GiB + pinned rows),
or a plain mmap/page-cache form (host gains up to ~19 GiB of reclaimable page cache, possibly
mlock'd)? **Q-E** closes round-7's q435-specific residual — does radiance 2.6.0's **libr3d/libgeneric**
(the gfx11 path the W7900 runs) carry the **MXFP4 drafter rows + host fallback for DFlash2-v4**, i.e.
is the q435 df2 file EXPECTED to boot TP1 on gfx1100?

**Method note.** Engine facts read **today (2026-12-08)** from
`codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/<path>` (per-file raw fetches, which worked in
round 7 and again here) plus the `contents` API listing for `libr3d/` and `libavx/` @v2.6.0 (file
names + `last_commit_sha`, which I map to the tag commits round 7 already established:
`63965a4e2c` = v2.6.0, `e96d7d3f0f` = v2.5.0). Pack facts from the live
`huggingface.co/StillDeadcode/qwen4-35b-a3b-iqr-v4/raw/main/README.md` (no auth). Evidence classes
continue: **[S##]** SOURCED (external, read 2026-12-08 — the register extends round 7's [S41]),
**[R path:line]** REPO file fact, **[M]** measured receipts carried from rounds 1-7, **[A]**
arithmetic, **[I]** inference. **Both verdicts are source-decidable, not boot-gated for Q-D; Q-E's
row/fallback existence is source-decided but the gfx11 QSA-shape coverage stays boot-gated (U-45/
U-54 class).**

### R8.0 TL;DR (round 8) — the two verdicts

1. **Q-D — SAME bounded row-cache path. `requests floor for q435 = ~40 GiB at tier 8192` because** the
   PLE disk placement is **architecture-agnostic**: `arch/common/rad_block_ple.h` is one shared module
   the `qwen4exp_fp8` plugin (which `qwen4_moe` maps onto — round 6 [S8]) instantiates, and its
   `disk`-mode row source is `libavx/avx_ngram.cpp` — the SAME engine_ngram path round 5 priced for
   the 47.68 GiB flash table. At `disk` the gather opens the container's backing file **`O_DIRECT`**
   and reads misses into a **fixed `RowCache`** (`kRows = 1<<19`, `kWays = 8`, CLOCK, anonymous
   `MAP_NORESERVE`) sized **`kRows × row_bytes`** — for q435 the row is **128 B** (E4M3, the 160M × 128
   table = 19.07 GiB — round 6 [S1][S4][S5]), so the cache is **2^19 × 128 = 64 MiB** (not flash's
   2^19 × 160 = 80 MiB). The 19.07 GiB **does not enter host RSS**: per-rank io_uring rings +
   per-thread bounce + the reader's ahead-stream add ~0.05-0.15 GiB total; `rad_kernel_fetches_rows`
   returns TRUE for exactly this row so **the engine is told not to pre-fault the page cache**, and a
   filesystem without direct I/O is **refused** outright. At `disk` the rows are **not mlock'd**
   (MLOCK_ONFAULT pinning is the `ram` path). So the floor is set by the 8 GiB prefix tier +
   checkpoint-slots 32 store + host arenas + i8 KV + resident-weight load — **round 6's 40 Gi pair,
   which already assumed a bounded disk PLE** — and is NOT driven up by the 19 GiB table.
2. **Q-E — YES on the rows and the fallback, boot-gated on the QSA shape. `requests floor` note:
   unaffected by the drafter; the file is EXPECTED to boot TP1 on gfx1100** because (a) **libr3d
   carries the MXFP4 drafter rows**: `libr3d/r3d_gemm_mxfp4a8.hip` = `gemm_nt_q at dtype=mxfp4a8: an
   OCP-MXFP4 weight against an fp8 activation, at both heights` (tiled M≥17 + m16), and its own header
   names the consumer — *"a 16-entry cache was smaller than **a DFlash2 drafter's planes**"* — plus
   `r3d_moe_gemm_mxfp4a8.hip` (MoE), `r3d_gemm_nt_q_w2a8.hip` (2-bit draft head) and
   `r3d_gemm_iqr.hip` (IQR-V4 trunk); the mxfp4 gemm row was last written at the **v2.6.0 commit
   `63965a4e2c`**. (b) **libavx carries the host fallback**: `avx_gemm_nt_q` (and `_bias`, `_gated`)
   list `mxfp4` as an accepted B encoding, and the DFlash2 head ops `avx_dflash_conv / _select /
   _markov_greedy / _markov_greedy_f32 / _tree` are all present; `plugin/spechub` is `^gfx1[12]`
   (RDNA3 AND 4). (c) the pack README serve block is **literally `tp: 1` on `…-iq4r-v4-df2.rad`** and
   QWEN4-35B.md gives **`On one R9700 at tp 1` decode tables**. **Residual (honest):** every published
   number is RDNA4/R9700 (libr4d); QWEN4-35B.md scopes the *"eight query heads per KV head… four-token
   QSA pages"* combination to *"**The RDNA4 kernel catalogue** provides this combination"* — the
   **gfx11 QSA-shape coverage for that exact geometry is the boot-gated unknown**, not the MXFP4
   rows. Boot closes it (one `shape … does not serve` line would name it, if it exists).

### R8.1 Q-D — the PLE host model, from the v2.6.0 placement source

**The module is shared, not per-arch.** `arch/common/rad_block_ple.h` @v2.6.0 is the single PLE
declaration+issue code [S43]. Round 5 established `arch/qwen4exp_fp8/qwen4exp_fp8.cpp` (the plugin
`qwen4_moe`→`qwen4exp` runs) declares the PLE through it; the header's own text names the geometry
that both flash and qwen4 share (`heads` rows per token, one E4M3 table with one scale,
`Tier::Mapped`). The gather op is `embed_lookup_q` (`RAD_OP(b, "embed_lookup_q", …)`), placed on the
host because its weight operands are all `Site::Host` — identical decision for every arch. **There is
no `qwen4_moe`-specific placement branch**: the table host model is a property of
`avx_ngram.cpp` + `rad_block_ple.h`, not of the architecture plugin.

**The disk tier is a bounded row cache, and it is the tier the q435 lane ships.** From
`libavx/avx_ngram.cpp` @v2.6.0 [S42]:
* *"The page cache is the wrong cache: a buffered miss costs the submitting thread ~4 us… and it keeps
  a 4 KiB page per 160-byte row (pages average ~1 useful row out of 25). So `RowCache`… holds rows,
  shared by every gathering thread, and a miss is an **O_DIRECT read** of the aligned span holding the
  row"* (the header block; "160-byte row" is the flash figure, the mechanism is width-general).
* `struct RowCache { static constexpr int kWays = 8; static constexpr uint64_t kRows = 1ull << 19; … }`
  — **a compile-time constant row count**, and `row_cache()` allocates
  `data = anon_array<uint8_t>(RowCache::kRows * (size_t)n)` where **`n = row_bytes`** (the per-call
  row width, `q.row_bytes`). The cache byte size therefore scales with **row width**, **not** with
  table size.
* **O_DIRECT is mandatory and non-negotiable**: `table_file()` does
  `::open(path, O_RDONLY | O_CLOEXEC | O_DIRECT)`; if `direct_granule()` returns 0
  (no direct I/O — a filesystem the engine cannot read that way) it prints *"…cannot be read with
  direct I/O… A local filesystem with direct I/O — ext4, XFS, btrfs — can hold the container"* and
  returns `RAD_E_UNSUPPORTED` — the **boot refuses**, it does not fall back to the page cache.
* Per-rank **io_uring** rings (`IORING_SETUP_SINGLE_ISSUER | IORING_SETUP_DEFER_TASKRUN`), falling back
  to synchronous `pread` (still O_DIRECT) if the ring is refused (the `ring_refusal` text — this is
  why the chart ships `seccompProfile: Unconfined` [M round 5]). One **step-ahead reader thread**
  (`AheadReader::run`, `read_ahead`, `kAheadRows = kRows/4`, `kReaderBatch = 128`) pre-claims the next
  chunk's ids.
* **The page cache is explicitly excluded from RSS** by a contract flag, not by luck:
  `extern "C" int rad_kernel_fetches_rows(int i) { return k && k->init == avx_init_ngram; }` in
  `avx_registry.cpp` [S48] — the row's comment states the reason: *"embed_lookup_q reads a file-backed
  table's rows itself (avx_ngram.cpp: direct reads into its row cache), so **the engine must not read
  them ahead through the page cache as well**."* So the ~19 GiB never accumulates as reclaimable cache.
* **No mlock at `disk`.** The pinned/huge-page `MLOCK_ONFAULT` copy is the `ram`-placement
  `table_copy` path (round 5 [core/engine_bringup.cpp:381-460]); at `disk` the rows live in the
  `MAP_NORESERVE` `RowCache` (committed only as slots fill) and the io_uring reads use ordinary
  (unregistered, unpinned) bounce buffers. So even the `memlock` rlimit is irrelevant for `disk`.

**Requests-floor arithmetic for the q435 lane at tier 8192 (prefix-cache-mib 8192 = the round-6
sketch's `RADIANCE_PREFIX_CACHE_MIB`):**

| host-RAM term | bounded branch (2.6.0 `disk`) | page-cache branch (counterfactual) |
|---|---|---|
| PLE table contribution | **~70-140 MiB** = RowCache 64 MiB (2^19×128) + word/ref/hand ~4.6 MiB + per-thread io_uring ring (4096 entries, `MAP_POPULATE`) + bounce (prefill path ≤ ring_entries × ~2×granule ≈ ~32 MiB/rank, tp=1 → 1 rank) + ahead-stream keys | **up to ~19.07 GiB** reclaimable page cache (cgroup `memory.current` counts it); any mlock'd-row variant also charges RLIMIT_MEMLOCK |
| Prefix tier @8192 | 8 GiB | 8 GiB |
| checkpoint-slots 32 store + host arenas + i8 KV + resident-load working set | ~24-30 GiB (round-6 q27-D27-priced class [M R6.5]) | same |
| **requests floor** | **~40 GiB** (round-6 pair, unchanged — the PLE adds ~0.1 GiB, not 19) | **~40 + ~19 ≈ 59-60 GiB** (to survive the page-cache window without eviction thrash) |

**Verdict (Q-D, exact format):**
* **Bounded branch (what 2.6.0 actually does): `requests floor for q435 = ~40 GiB at tier 8192 because`**
  the `disk` PLE reads through the fixed `RowCache` (`2^19` rows × 128 B = 64 MiB) + O_DIRECT +
  per-thread io_uring rings, `rad_kernel_fetches_rows=1` keeps it out of the page cache and the rows
  are not mlock'd at `disk`, so the 19.07 GiB never enters host RSS — the floor is the prefix-tier (8
  GiB) + checkpoint store + host arenas + i8 KV + load-path, i.e. round 6's 40 Gi pair, **not** inflated
  by the table.
* **Page-cache branch (ruled out by source, given for completeness): `requests floor for q435 =
  ~59-60 GiB at tier 8192 because`** a page-cache-mapped table would surface up to 19.07 GiB in the
  cgroup working set, needing ~19 GiB more scheduling headroom to avoid reclaim thrash — **but radiance
  2.6.0 does not take this branch** (O_DIRECT + `rad_kernel_fetches_rows` + a refused non-DIO
  filesystem), so this number is a bound on the *hypothetical*, not a lane recommendation.
* **Decision implication:** the owner does **not** need to raise the q435 host requests for the PLE
  table. Keep `ngram-placement: disk` (already the round-6 sketch), keep the ~40 Gi pair, keep XFS/
  ext4/btrfs on `/models` (the D2-belt from round 5 — the granule stays 4 KiB on btrfs), and keep
  `seccompProfile: Unconfined` (already shipped) so io_uring is available and the step-ahead reader
  runs. This is exactly the flash lane's host behaviour at half the table size.

### R8.2 Q-E — MXFP4 drafter rows on libr3d + host fallback, from the v2.6.0 bytes

**libr3d (the W7900's gfx1100 device library — "the only device library on `gfx110x`" [S47]) ships
the MXFP4 drafter rows.** The `libr3d/` contents listing @v2.6.0 [S44] shows, with their last-write
commits mapped to the round-7 tag ledger:

| libr3d file | size | last commit | role for the q435 df2 file |
|---|---:|---|---|
| `r3d_gemm_mxfp4a8.hip` | 45,515 B | **`63965a4e2c` = v2.6.0** | `gemm_nt_q` dtype `mxfp4a8` — the **DFlash2 drafter linears** (OCP-MXFP4 e2m1 codes + e8m0 scale) AND the v4 trunk's MXFP4 down-projections; tiled (M≥17) + m16 (M≤16) + weight-stationary mrow variants |
| `r3d_moe_gemm_mxfp4a8.hip` | 9,624 B | `e96d7d3f0f` = v2.5.0 | the MoE-family MXFP4 expert rows |
| `r3d_gemm_nt_q_w2a8.hip` | 29,121 B | `e96d7d3f0f` = v2.5.0 | the **2-bit draft-head** weight (`codes=u2`) — `r3d_gemm_mxfp4a8.hip` says its m16 row is *"One wave per weight row, as in the w2a8 row"* |
| `r3d_gemm_iqr.hip` + `r3d_iqr_layout.cpp` + `r3d_iqr.h` | 5,777 / 11,747 / 2,341 B | `aac92d7ac7` (pre-2.5.0) | the IQR-V4 trellis **trunk** rows |

`r3d_gemm_mxfp4a8.hip`'s header is explicit that this is the DFlash2 path: the e8-reserved-value scan
comment reads *"a 16-entry cache was smaller than **a DFlash2 drafter's planes**"* — the file was
written knowing a DFlash2 drafter reads exactly these `gemm_nt_q`/`mxfp4a8` planes [S45]. The shim
accepts B codes as `RAD_FP4E2M1` or raw `RAD_U8` and the e8 plane as `RAD_E8M0`/`RAD_U8` (one per 32
of K), symmetric (no zero point) — the same OCP-MXFP4 the q435 df2 drafter carries (round 6 R6.1).

**libavx carries the host fallback for both halves.** `libavx/avx_registry.cpp` @v2.6.0 [S48]:
* The `avx_gemm_nt_q` row's dtype string: *"i8 / fp8 / float A; w4, w2, **mxfp4**, i8 or float B; …"*
  — the host `gemm_nt_q` serves the MXFP4 B encoding; `avx_gemm_nt_q_bias` and `avx_gemm_nt_q_gated`
  list `mxfp4` too. (Round 7 [S35] found the host does NOT serve the `codes`+`table` (w4nl) plain-gemm
  form — that was the q27 crash class — but `mxfp4` is a **different** encoding (e2m1 + e8m0 scale)
  and it **is** on the host here.)
* The **DFlash2 draft-head ops** are all on libavx: `avx_dflash_conv` ("DFlash2 grouped dynamic
  depthwise convolution"), `avx_dflash_select`, `avx_dflash_markov_greedy`,
  `avx_dflash_markov_greedy_f32`, `avx_dflash_tree` — the draft-head lattice/Markov kernels (host
  domain, priority 0, as every libavx row). `plugin/spechub` is the device draft-verify set at
  `^gfx1[12]` — RDNA3 **and** RDNA4 [S47].
* `libr3d` is the selected device library on gfx1100 and `libavx` is the production host fallback
  (libref refused in production, [S47]); so for every operand of the q435 df2 drafter the plan has
  either a device row or a host row.

**`--tp 1` evidence, verbatim:**
* Pack README (qwen4-35b-a3b-iqr-v4) serve block [S49]: `model: /models/qwen4-35b-a3b-iq4r-v4-df2.rad`
  with **`tp: 1`**, `kv-cache-dtype: i8`, `ngram-placement: disk`, `num-speculative-tokens: 3`; the
  intro line *"Rungs up to iq5r-v4 / iq6r-s-v4 fit comfortably on a single 32 GB card (`tp: 1`,
  `ngram-placement: disk`)"* and the ladder note *"TP1/TP2/TP4 compatible"* + *"Needs radiance 2.6.0
  or newer"*. So the exact q435 file is documented TP1-served **with the df2 drafter in pack**.
* `docs/QWEN4-35B.md` @v2.6.0 [S46]: *"On one R9700 at tp 1, the IQ4R-V4 build decoded fastest with
  MTP depth 2"* + the decode table (138 / 215 / 204 / 192 / 173 at spec 0/2/3/4/5) and *"Set
  num-speculative-tokens: 2 for this model rather than leaving it at auto"*, plus a **TP1 generation
  check on int8 KV with three speculative tokens** (drafter ACTIVE) and *"All 20,992 routed
  projections matched their expected plane layouts."*

**Honest residual (boot-gated).** Two gaps, both inherited, neither file-format-shaped:
1. **Every published number is RDNA4.** QWEN4-35B.md scopes the *"eight query heads per KV head and
   four-token QSA pages"* combination to *"**The RDNA4 kernel catalogue** provides this combination"*
   [S46]; the 2.6.0 QSA shape rows round 7 [S24] lists (`r4d_attn_paged_h256_gqa1.hip`,
   halo `gqa{4,8}_bs4`) are libr4d/libhalo, **not** libr3d. The gfx11 QSA decode/prefill coverage for
   the exact gqa-8 / 4-token-page geometry is the open item — this is round-6 **U-45 / round-7 U-54**,
   now narrowed: the MXFP4/IQR/W2A8 GEMM rows **are** on libr3d (this round resolves that half), the
   **attention-shape** half is what the first boot must show.
2. The q435 file bytes were not downloaded here, so the exact stored plane layout is asserted from the
   recipe/format contract, not probed (round-7 R7.10 says the same of q27). The boot's own
   `declare:` / `placement:` / kernel-plugin lines are the receipt; a `shape … does not serve` naming
   an `attn.*` weight would be the only bad outcome (a `dflash.blk.*` or trunk GEMM refusal is now
   ruled out by the rows above).

**Verdict (Q-E):** the q435 df2 file is **EXPECTED to boot TP1 on gfx1100** — the device rows
(`libr3d/r3d_gemm_mxfp4a8.hip` + `r3d_moe_gemm_mxfp4a8.hip` + `r3d_gemm_nt_q_w2a8.hip` + `r3d_gemm_iqr.hip`,
the first written at the 2.6.0 tag commit) and the host fallback (`libavx/avx_gemm_nt_q` mxfp4 + the
`avx_dflash_*` head ops + `plugin/spechub` `^gfx1[12]`) are all present, and both the pack README and
QWEN4-35B.md give a `--tp 1` / `tp: 1` serve for this exact file **with the df2 drafter active** — with
the honest caveat that **gfx11 QSA-shape coverage for the gqa-8 / four-token-page geometry is
unvalidated (all published numbers are R9700)** and is boot-gated. The drafter rows are NOT the risk
(the q27 `w4nla8h` table-codebook class has no bearing here — q435 uses the distinct OCP-MXFP4
encoding with a real gfx11 row); the attention-shape coverage and the general "RDNA3 never measured
for Qwen4" gap are.

### R8.3 Contradictions and how to weigh them (round 8)

1. **Round 7 [S35] "host gemm_nt_q has no codes+table (w4nl) join" (read as broadly pessimistic) vs
   [S48] "libavx `avx_gemm_nt_q` serves `mxfp4`."** Not a conflict — different encodings. The
   codes+TABLE form (16-level f32 codebook) is MoE-only on the host and device (the q27 crash class);
   the MXFP4 e2m1 + e8m0-SYMMETRIC-SCALE form has a host row and a libr3d device row. Q-D/Q-E concern
   the MXFP4 form (the v4-recipe df2 drafter), which round 7 already flagged as "distinct encoding
   from the refused w4nla8h table-codebook." Weight: source wins — the mxfp4 rows exist on both sides.
2. **Brief's "host gains up to ~19 GiB of reclaimable page cache" as a live possibility vs [S42]+[S48]
   O_DIRECT + `rad_kernel_fetches_rows` + refused-non-DIO-fs.** Weight: the source is decisive —
   radiance 2.6.0 does NOT take the page-cache branch for the PLE. The page-cache floor in R8.1 is a
   hypothetical bound only; do not fund it.
3. **QWEN4-35B.md `tp: 1` TP1 checks vs "all Qwen4 perf is R9700 (RDNA4)."** Weight: both true — TP1
   *shape* is validated and served; TP1 *on gfx1100* specifically is not published. The row/fallback
   existence this round says the plan resolves (no missing-encoding refusal expected); the throughput
   and the QSA-shape coverage on the W7900 are what the first boot measures. Same open class, narrower.

### R8.4 Implications for the plan (q435 lane)

1. **Do not size host RAM for the PLE table.** Keep `ngram-placement: disk`, the ~40 Gi pair
   (round-6 R6.5), prefix-cache-mib 8192, `seccompProfile: Unconfined`, XFS/ext4 on `/models`. The
   19.07 GiB is streamed via the bounded 64 MiB RowCache, exactly like the flash lane's 47.68 GiB.
   If the owner ever flips a lane to `ngram-placement: ram`, THAT would need ~19 GiB of extra
   pinned/locked room (round 5's `ram` refuses-the-boot analysis) — but `disk` does not.
2. **The q435 file choice (df2 rung) is not blocked by a drafter-encoding gap** (unlike q27's
   `w4nla8h` crash). The df2 MXFP4 linears + 2-bit head + IQR trunk all have gfx11 device rows and
   host fallbacks at 2.6.0 — so no `num-speculative-tokens: 0` escape is needed for q435 the way it
   is for q27's same-file boot (round 7 O1). Follow round 6's `num-speculative-tokens: 2` (upstream
   TP1 ruling [S46]); the DFlash2 head rides in-pack regardless.
3. **First boot is still the receipt and is still the only thing that closes gfx11 QSA coverage**
   (U-45/U-54). Expected boot line: `arch=qwen4exp`, `placement: n-gram table (19.07 GiB) disk: as
   asked`, `4 weight(s) … read in place from the container's mapping — not copied and charged to no
   pool`-shaped line, then `speculation: 'dflash2' proposes …`, then `kv: pool backs` at i8. A
   `shape … does not serve` naming an `attn.*` (QSA gqa-8 / 4-token-page) weight is the single
   plausible bad branch → new U-line; a `dflash.*`/trunk GEMM refusal would contradict [S44][S45][S48]
   and should be treated as an unexpected regression to file.

### R8.5 Open questions (round 8)

* **U-45 / U-54 (unchanged, boot-gated, now narrowed):** the MXFP4/IQR/W2A8 **GEMM** rows on gfx11 are
  RESOLVED-present by this round; what remains is whether the libr3d **QSA attention** coverage
  (gqa-8, four-token pages, int8 KV) resolves for the q435 geometry. First W7900 boot answers it.
* **U-55 [owner hardware, unchanged from U-44]:** no q435 boot can happen until `amd.com/gpu-w7900`
  is advertised into the gpu VM (round-6 U-44). All of this round's Q-E boot expectation is downstream
  of that owner leg.
* No new file-format dead-ends surfaced; the q435 host model and drafter-row questions this round
  asked are closed at the source level.

### R8.6 Sources (all read 2026-12-08; register continues [S42])

- [S42] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/libavx/avx_ngram.cpp — `RowCache`
  (`kRows=1<<19`, `kWays=8`, `data = kRows * row_bytes`, CLOCK, `MAP_NORESERVE`); `table_file()`
  `O_DIRECT` open + `direct_granule()` refusal; per-rank io_uring rings (`SINGLE_ISSUER|DEFER_TASKRUN`)
  + sync-pread fallback; `AheadReader` step-ahead reader (`kAheadRows = kRows/4`, `kReaderBatch=128`,
  40k/46k reads/s); "the page cache is the wrong cache"; row_bytes width-general (160 is the flash
  example in the comment).
- [S43] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/arch/common/rad_block_ple.h —
  shared PLE module; one `embed_lookup_q` op over the E4M3 table + one bf16 scale; host-domain `ids`/`e`
  buffers; the host gather reads misses via the row cache (points to avx_ngram.cpp); device gather only
  under `ram`/`vram` + libr4d; replicated-under-TP, `Tier::Mapped`, all ranks share one row cache over
  the file.
- [S44] https://codeberg.org/api/v1/repos/StillDeadcode/radiance/contents/libr3d?ref=v2.6.0 — full
  libr3d file list with `last_commit_sha`: `r3d_gemm_mxfp4a8.hip` (45,515 B, `63965a4e2c` = v2.6.0),
  `r3d_moe_gemm_mxfp4a8.hip` (`e96d7d3f0f` = v2.5.0), `r3d_gemm_nt_q_w2a8.hip`, `r3d_gemm_iqr.hip`,
  `r3d_iqr_layout.cpp`, `r3d_rows.cpp`/`r3d_plugin.h` (both `63965a4e2c`), `r3d_plugin.h`.
- [S45] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/libr3d/r3d_gemm_mxfp4a8.hip —
  `gemm_nt_q at dtype=mxfp4a8`, OCP-MXFP4 e2m1 codes + e8m0 scale per 32, symmetric, bf16 out; tiled
  (M≥17) + m16 (M≤16) + mrow kernels; header names *"a DFlash2 drafter's planes"*; shim checks
  `RAD_FP4E2M1`/`RAD_U8` codes and `RAD_E8M0`/`RAD_U8` scale; `RADIANCE_R3D_MXFP4_M16_LEGACY` A/B knob.
- [S46] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/docs/QWEN4-35B.md — `qwen4_moe`→
  `qwen4exp`; IQR-V4 recipe; *"eight query heads per KV head… four-token QSA pages… The RDNA4 kernel
  catalogue provides this combination"*; validated 39.27 GiB export, **PLE table 19.07 GiB**, routed
  experts 16.25 GiB, *"All 20,992 routed projections matched their expected plane layouts"*; TP1
  int8-KV + 3-spec generation check; **R9700 tp1 decode table 138/215/204/192/173**, *"Set
  num-speculative-tokens: 2"*.
- [S47] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/docs/KERNELS.md — library table:
  libr3d = "AMD RDNA3 (^gfx11: gfx1100..1103, …); the only device library on gfx110x"; libavx =
  production host; libref refused in production; `plugin/spechub` = "AMD RDNA3/4 (^gfx1[12]) …
  speculative draft verification kernels."
- [S48] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/libavx/avx_registry.cpp —
  `avx_gemm_nt_q` dts lists `mxfp4` (+ `_bias`, `_gated`); `avx_dflash_conv/_select/_markov_greedy/
  _markov_greedy_f32/_tree` host rows present; `avx_embed_lookup_q` row (`avx_init_ngram`/
  `avx_layout_ngram`); `rad_kernel_fetches_rows` returns true iff `init == avx_init_ngram` ("the engine
  must not read them ahead through the page cache as well"); `rad_build_kernel_schema_subset` etc.
- [S49] https://huggingface.co/StillDeadcode/qwen4-35b-a3b-iqr-v4/raw/main/README.md — base
  `Qwen/Qwen4-35B-A3B` + `RadixArk/Qwen4-35B-A3B-Dflash2`; drafter quantised to **OCP-MXFP4 linears +
  2-bit draft head**; PLE E4M3 exact-fit scale `0.005126953125` on the **19.07 GiB** streamed table;
  ladder table (iq4r-v4-df2 40.52 GiB / est. ~21.5 GiB VRAM / KL 0.02164 / top-1 95.12 %; iq8r-v4-df2
  54.50 / ~35.4); **"Needs radiance 2.6.0 or newer"**; serve example `tp: 1` on `…-iq4r-v4-df2.rad`,
  `ngram-placement: disk`, `num-speculative-tokens: 3`; "TP1/TP2/TP4 compatible".
- Repo [R], read this session: this ticket's `RESEARCH.md` rounds 5-7 (R5.1-5.4 PLE mechanics; R6
  q435 sizing/plane-layout; R7.2/7.3 drafter-channel map + join support), cited not re-derived.

### R8.7 Confidence per finding (peer review)

| Finding | Class | Conf. | Weakest point / what raises it |
|---|---|---|---|
| PLE disk placement is arch-agnostic (one `rad_block_ple.h` + `avx_ngram.cpp`) | SOURCED ([S43][S42]) | 9/10 | Read both files at v2.6.0 verbatim; the `qwen4exp_fp8`→this-module join rests on round-5/6 arch-plugin reads [M] not re-opened this round. |
| `disk` = bounded RowCache (2^19 × 128 = 64 MiB), O_DIRECT, page cache excluded | SOURCED ([S42][S48]) | 10/10 | `kRows` is a `constexpr`; `rad_kernel_fetches_rows` + O_DIRECT refusal are explicit; row_bytes=128 from [S1][S4]/pack (19.07 GiB / 160M). |
| q435 host requests floor ≈ 40 GiB, NOT inflated by the 19 GiB table | SOURCED + ARITHMETIC | 9/10 | The other host terms (checkpoint store/arenas/KV) are round-6-class [M]; the boot print (`limit − printed >= 4`) is the final check, but the PLE term itself is now bounded and small. |
| Page-cache branch would need ~59-60 GiB (hypothetical only) | ARITHMETIC ([A]) | 8/10 | Presented as a bound on the branch the engine does NOT take; not a recommendation. |
| libr3d ships the MXFP4 drafter rows (`r3d_gemm_mxfp4a8.hip` + moe + w2a8 + iqr) | SOURCED ([S44][S45]) | 10/10 | File listing @v2.6.0 + the mxfp4a8 source read verbatim; header names "a DFlash2 drafter's planes". |
| libavx host fallback for mxfp4 gemm + dflash head ops | SOURCED ([S48]) | 9/10 | Read the registry rows; did not open `avx_gemm.cpp` to confirm the numeric kernel, only that the row + dtype accept-list exist. |
| q435 df2 EXPECTED to boot TP1 on gfx1100 (rows + fallback + `--tp 1` example) | SOURCED formats + INFERRED gfx11 coverage | 7/10 (up from round 7's O2 6/10) | Rows/fallback/example all present; the ONLY gap is the un-published gfx11 QSA-shape coverage for gqa-8/4-token-pages (U-45/U-54). A W7900 Q435 boot closes it — and is gated on the gpu-w7900 advertisement (U-55). |
| Q435 uses the OCP-MXFP4 df2 channel (distinct from the refused w4nla8h table-codebook) | SOURCED ([S49][S45]) | 10/10 | Pack README states "OCP-MXFP4 linears + 2-bit draft head"; libr3d row dtype check confirms e2m1+e8m0. |

## ROUND 9 (2026-12-08): q435 declare-refusal — spec-block arithmetic + gfx1100 kernel scope (U-45/U-46/U-54 adjudication)

Round 9 of this run (`agent-research`, 2026-12-08). Brief: adjudicate the **FIX PATH for the q435
boot refusal** on the W7900 — the DFlash2 block arithmetic (U-46) and the 81-op declare dump
(U-45/U-54). Evidence home: `EXPLORE.md` §D40 addendum 2026-12-08 ~15:45Z (read first; the verbatim
log block there is this round's input). Five questions: legal spec values (Q1), whether the 81-op
class stops the boot after a spec fix (Q2 — load-bearing), upstream state (Q3), the ranked option
table (Q4), verdict (Q5).

**Method note.** Engine facts read **today (2026-12-08)** from
`codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/<path>` per-file (the route that worked in
rounds 6-8) plus the `contents` API listings and the `commits?sha=main` list; the root README gives
the published image's kernel bundle. Pack facts re-read from the live HF README (no auth). Repo
bytes read from this worktree at `file:line`. Evidence classes continue: **[S##]** SOURCED (read
2026-12-08; the register extends round 8's [S49] — re-read files keep their earlier numbers),
**[R path:line]** REPO file fact, **[M]** measured receipts (rounds 1-8 + the §D40 addendum's pod
reads), **[A]** arithmetic, **[I]** inference. The raw route began returning HTTP 429 late in the
session; every claim below rests on a fetch that returned 200 and was read, not inferred.

### R9.0 TL;DR (round 9) — the Q5 verdict, verbatim

1. **Q5 (the single recommendation):** **do NOT re-boot q435 on the W7900 at 2.6.0 — park it.**
   The byte set that fixes what the log names is `RADIANCE_NUM_SPECULATIVE_TOKENS: "3"` (the shipped
   `"2"` is arithmetically illegal for a DFlash2 head: `block = drafts + 1` must be a power of two
   ≥ 2 [S50]); it is correct, fleet-consistent and pack-documented — and it does **not** boot the
   lane. **Honest probability the lane boots on the W7900 with any byte set at 2.6.0: ≤ 5 %; with
   the spec fix alone: ~0 %.** The stop byte is `replicas: 0` on the lane (owner leg — D40's
   boot-now ruling is owner-owned), because the crash-looper holds the single-card `amd.com/gpu-w7900`
   pool that the q27 O2 wave (D41) needs [R charts/radiance/tests/radiance_testlib.py:1562 TP1_LANE_NAMES,
   :1559 "the ONE TP1 lane shipped at replicas 1"].
2. **Q2 (the load-bearing answer): the 81 op forms are NOT inert declares — they stop the boot
   next, after the spec fix.** All 81 are TRUNK forms (`blk.N.ffn_gate_up_exps.0` /
   `blk.N.ffn_down_exps.0` for the routed experts of every layer + the gated-attention decode form;
   none is a `dflash.*`/`mtp.*` drafter form, which is why spec 0 does not remove them either). Once
   `declare` completes, the core collects the same per-band misses and **refuses startup on any device
   hole**: "A hole refuses startup: the bands come from this run's limits, so a request can land in
   one, and that step would fail at issue and stop the engine" → `not starting: the kernel libraries
   loaded have no kernel for the device band(s) above, and this model needs them` [S58
   core/engine_bringup.cpp:1896-1931]. Expected next print after the byte fix = that ERR block, then
   the STARTUP REPORT, then exit 1.
3. **Q2a — no fallback exists for the trellis MoE.** The only gfx11 kernel for `moe_gemm_q` over
   IQR/trellis experts is the row `moe_gemm_iqr`, and it is compiled only under
   `#ifdef R3D_EXPERT_IQR`, which CMake sets **only when `gfx1100` is in the library's target list**
   [S51 libr3d/r3d_rows.cpp:880-895, 1967-1976; S52 libr3d/CMakeLists.txt:211-218, 232-234]. The
   published `stilldeadcode/radiance` image "bundles kernels for `gfx1201`, `gfx12-generic`,
   `gfx11-generic` and `gfx1151`" [S53 README.md:22] — **no `gfx1100` chip target**, so that branch
   (dense + expert IQR rows) is out of the shipped `libr3d.so`. The boot's own reason list proves it:
   the 6 device refusals are exactly libr3d's other `moe_gemm_q` rows (`fp8a8f32`, `mxfp4a8`, `w4a8`,
   the no-layout-hook `i8a8` row refusing the 3-plane trellis operand, `w4nl*a8i8h`, `w4a4`) with no
   IQR row among them [M §D40 log]. **Host: none** — `libavx` has zero `iqr|trellis|i8a8h` rows and no
   `attn_paged_gate*` row [S48]; **libref: none** (no `i8a8h`/trellis anywhere) [S59], so even
   `--debug-accept-reference-kernels` is empty of use, and the chart's serve FORM has no
   `server.kernels`/debug arm to pass it through anyway [R charts/radiance/values.yaml:288-335].
4. **Q2b — `block_size=4` is model geometry, not our byte.** QSA compresses **4-token blocks** and
   "the plugin asks for 4 through the attention op's `block_size` parameter"; the page size is "a
   kernel constant" and the rows must agree [S55 docs/QSA.md:3-9, 132-140]. **Every attention row in
   libr3d pins `C_EQ("block_size", 16)`** [S51 libr3d/r3d_rows.cpp:1042-1126, ghq rows 2352-2366] —
   including `attn_decode_ghq_h256_gqa8_i8`, which matches our refused form on every other key
   (window 0, head_dim 256, gqa 8, q_len ≤ 8, bf16/i8, group 128, sigmoid). The 4-token geometry IS
   in the gfx11 *family* catalogue — but only in **libhalo** (`attn_decode_ghq_h256_gqa8_bs4_i8`
   [S56 libhalo/halo_rows.cpp:3439-3443]), whose mask is `^gfx115` (gfx1151/1152, Strix Halo), not
   `gfx1100` [S47 KERNELS.md]. There is **no env/YAML channel** for the page size or the attention
   backend, and QSA cannot be turned off: "There is deliberately no force-dense switch, since above
   the bound dense attention is not the trained model" [S50 arch/qwen4exp_fp8.cpp:945-961].
5. **Q3 — nothing is in flight.** `main` after the 2.6.0 tag (`63965a4e2c`, 2026-12-05) carries
   exactly one commit: `9daa52a91e` 2026-12-05 "docs: bring README, spec.md, and docs/ up to date
   with 2.6.0" [S60]. **No 2.6.1/2.7, no gfx11 QSA rows, no gfx1100-bundling change.** The pack card
   is tagged `rdna4` and claims only 32 GB (R9700-class) single-card and 2×R9700 operation — it never
   claims W7900/RDNA3 [S49].

### R9.1 Q1 — the legal spec values, and what the docs recommend for this pack

**The arithmetic, verbatim** [S50 `arch/qwen4exp_fp8/qwen4exp_fp8.cpp`]:

* `:401` `dc.block = ctx->max_spec + 1;` — the query block is drafts + 1.
* `:417-427` *"The query block must be a power of two: the convolution masks a row's position with
  `block_size - 1`, so any other value convolves one sequence's block into the next"* →
  `if (dc.block < 2 || (dc.block & (dc.block - 1)))` prints the §D40 log's sentence and returns
  `RAD_E_UNSUPPORTED`. `:2004` (`RAD_ARCH_TRY(declare_dflash2(...))`) is the frame the log names.
* Therefore **legal `num-speculative-tokens` = {0, 1, 3, 7, 15, 31, …}** (block 2, 4, 8, 16, 32;
  `0` skips the drafter entirely — `if (m.n_taps > 0)` gates `declare_dflash2` at :2003). **`2` is
  not in the set** (block 3), and neither is 4/5/6 — the `QWEN4-35B.md` table's 4 and 5 are
  unreachable with a DFlash2 head [A].
* Away from the trained block is **legal and only a note**: `:428-431` `if (trained > 0 && trained
  != dc.block) rad_note(b, "DFlash2 was trained at block_size %lld (%lld draft tokens) and runs at
  %lld; it accepts less away from its trained block length")`. So byte 3 prints
  `DFlash2 was trained at block_size 8 (7 draft tokens) and runs at 4; …` and continues; byte 7
  prints nothing.

**What the docs recommend.**

* Pack card [S49]: the serve example on this very file is `tp: 1`, `kv-cache-dtype: i8`,
  `ngram-placement: disk`, **`num-speculative-tokens: 3`**; and *"On 2x R9700,
  `num-speculative-tokens: 3` avoids 256E MoE fan-out and the M=8 tile boundary vs `auto` (7)"* —
  i.e. `auto` = 7 drafts (the trained block 8), and upstream's own preference is **3**, for a stated
  MoE/tile reason.
* `QWEN4-35B.md` [S46:76-81] measures *"On one R9700 at tp 1, the IQ4R-V4 build decoded fastest with
  **MTP depth 2**"* (138/215/204/192/173 tok/s at 0/2/3/4/5) and says *"Set
  num-speculative-tokens: 2 for this model rather than leaving it at auto"*. **That sentence is
  about the checkpoint's own serial MTP head**, whose depth is unconstrained: `:1986-1993` declares
  `dd.kind = RAD_DRAFT_SERIAL; dd.depth = ctx->max_spec` with no power-of-two law. The df2 pack
  replaces that head — `:2005-2007` *"the DFlash2 drafter replaces the checkpoint's `mtp.` head,
  which is not loaded"* — so on **this** container the DFlash2 block law governs and **2 is
  unrepresentable**. **U-46 closes on this reading:** the byte drives DFlash2 (not MTP) for
  `…-iq4r-v4-df2.rad`, and the legal neighbours of 2 are 1 and 3.
* **Fleet consistency:** every other radiance lane authors `"3"` [R services/gpu/prod/values.yaml:1920
  fn, :2688 flash-tp1, :3567 i4r, :3999 long-context]; q435 alone authors `"2"` [R :4237-4238], and
  the testlib constant is pinned to it with the note "upstream's dated single-card ruling (RESEARCH
  [S3]); U-46 open" [R charts/radiance/tests/radiance_testlib.py:1277].

**Verdict (Q1):** the best byte is **`RADIANCE_NUM_SPECULATIVE_TOKENS: "3"`** (block 4) — legal, the
pack's documented value, fleet-uniform, and 215-vs-204 tok/s is an RDNA4 MTP measurement with no
bearing on a DFlash2 block; `"7"` (trained block 8) is the only alternative and is *worse* by the
pack card's own 256E-fan-out/M-tile reason [S49]. Expected print with 3: the trained-block `rad_note`
above, then the drafter line for `'dflash2'`. **This byte is required but not sufficient.**

### R9.2 Q2 — the 81-op class: when a form is "needed", and what happens with no kernel

**The three phases, from the source:**

1. **declare-time.** The arch plugin declares ops with geometries; `Builder` builds a **band table**
   per ranged parameter from the *candidate kernels' own constraint values* and resolves each band in
   both domains [S59 core/plugin/bands.cpp — "Declare always completes and reports the full miss
   list … Builder collects the bands' miss strings and reports once per graph"; S61
   core/plugin/select.cpp `row_matches`/`scan_rows`: "Every row considered goes into
   `t.candidates` and each distinct refusal into `misses`"]. A plugin-side refusal
   (`RAD_E_UNSUPPORTED` from `declare_dflash2`) stops the boot **here** — this is the boot we have.
2. **graph time (the next stop).** After declare returns OK, the core prints `declare: N ops, …`
   [S58 :1990], then the miss report [S58 :101-162 `miss_report`] and the **fatal check** at
   :1917-1930: `if (!m.device.empty() && !cfg_.debug_graph) … RAD_ERR("not starting: the kernel
   libraries loaded have no kernel for the device band(s) above, and this model needs them"); return
   RAD_E_UNSUPPORTED`. A band with a host kernel and no device kernel is explicitly **"Not a hole"**
   (host-only ops line, :141-144); a band with **neither** — the §D40 dump's own wording, "no kernel
   in the loaded libraries, on the card or on the host" — is a hole. [I, high] **The spec fix moves
   the death from phase 1 to phase 2; it does not remove it.**
3. **first-run/issue-time.** `core/runtime/issue.cpp:762` "issued at N, which kernel … does not
   serve" (round 7 [S38]) — reachable only when the graph had no hole. Not our case.

**Is any of the 81 drafter-related? No.** The names in the dump are trunk weights
(`blk.0…blk.39.ffn_gate_up_exps.0` / `…ffn_down_exps.0` and the gated-attention decode form); the
drafter's own declarations happen **after** them (`:2003-2008`, and the MTP head at :1986-1993, both
past the trunk), and they would name `dflash.*`/`mtp.*`. Counting: 40 layers × the routed-expert pair
= 80, + 1 gated-attention form = the reported **81** [A]. Every token of every request issues these.

**R9.2.a — `moe_gemm_q … dtype=i8a8h` over 3 planes of trellis: hard-required, no alternative.**
libr3d's registered `moe_gemm_q` rows and their dtype bands [S51]:

| row | dtype band | verdict on our form |
|---|---|---|
| `moe_gemm_q_e4m3` | `fp8a8f32` | refused by dtype |
| `moe_gemm_mxfp4a8` | `mxfp4a8` | refused by dtype |
| `moe_gemm_w4a8` | `w4a8` | refused by dtype |
| `moe_gemm_i8a8` | `i8a8 i8a8h` | **dtype fits, no layout hook** → "reads 'blk.0.ffn_gate_up_exps.0.weight' as stored, and it is 3 planes of trellis:…" |
| `moe_gemm_w4nl` | `w4nl64a8i8h w4nl32a8i8h` | refused by dtype |
| `moe_gemm_w4a4` | `w4a4` | refused by dtype |
| `moe_gemm_iqr` (`#ifdef R3D_EXPERT_IQR`) | `i8a8h` + trellis layout/relayout hooks (`codes` u4 2-6 bits, `tcq_code=mad`, scales f32 a row + f32 a 128-K block) | **serves exactly this form — and is not in the loaded library** |

`cMoeGemmIqr` = `{M≥1, N%16, K%128, 1≤n_expert≤512, top_k≥1, group=128, dtype i8a8h, 128≤a_group≤256}`
[S51:888-891] — our form (N=1024, K=2048, n_expert=256, top_k=8, group=128, a_group=128, M=2048)
satisfies every key [A]; its absence from the printed refusal list therefore means **the row is not
in the loaded `.so`**, and [S52]+[S53] name the build-time reason (no `gfx1100` target in the
published image → `R3D_EXPERT_IQR` off). No runtime fallback exists: `rad-convert`-time quantisation
is the only re-pack route (the engine refuses to quantise at load: "nothing is quantised at load"
[S58 :1975-1986]), the host and oracle libraries carry no trellis expert row [S48][S59], and
`placement`/expert-tiering moves bytes between tiers without changing their form (rounds 5-6 [M]).
**Conclusion: with the shipped image, the `iq4r-v4` routed experts are unservable on `gfx1100`, on the
card and on the host.**

**R9.2.b — `attn_paged_gate_had_quant gqa=8 block_size=4`: ours is not an authored byte.**
`block_size` is `RAD_DERIVED` for paged attention ("the container's cache geometry, admitted by a
constraint that only refuses its absence" [S51:199]) and the plugin *pins* it to 4 for QSA [S55:137-139];
a pinned derived key is matched as a predicate (S61 `unsupplied_derived`/`row_matches` skip rule), so
libr3d's `C_EQ("block_size", 16)` rows refuse it — the log's `gqa == 6, have 8; block_size == 16,
have 4` is exactly the gqa-6 row's and the gqa-8 row's reasons concatenated. `block_size=16` is
**not authorable in this repo**: no `RADIANCE_BLOCK_SIZE`/page env exists in the chart's serve FORM
(the full optional-arm list is tp-wire, host-pool-mib, kv-resident, prefix-cache-mib,
prefix-cache-ttl, placement, ngram-placement, num-speculative-tokens, max-num-batched-tokens,
checkpoint-interval, rope-scaling, gpu-headroom-mib [R charts/radiance/values.yaml:288-335]), and the
engine's page size comes from the resolved kernel, not the operator [S55:137-140, 169-173]. The only
geometry lever is `--max-model-len` at or below the QSA exactness bound (`budget + ratio - 1` ≈ 2051
tokens [S50:945-957][S55:3-5]), which at best trades the lane's reason to exist for nothing: the
routed-expert rows are missing regardless, and it is **not proven** that the page geometry changes
there. **No non-QSA attention family serves this arch either**: libr3d's plain `attn_paged` i8 rows
(`attn_decode_h128_gqa4_i8`, `attn_decode_h256_gqa{2,6,8}_i8`) all pin block 16 as well [S51:1042-1126].

**R9.2.c — is `qwen4exp_fp8` supported on RDNA3 at all?** The docs scope it to RDNA4 for exactly the
two things this pack needs: *"The model has eight query heads per KV head and uses four-token QSA
pages. **The RDNA4 kernel catalogue provides this combination** for BF16 and int8 KV caches"*
[S46 QWEN4-35B.md:39], and QSA's kernels are named as *"libr4d's `qsa_block_key`, `qsa_score`,
`qsa_select`, `qsa_work` and `qsa_tail_store`"* [S55:7-9] — the only `qsa_*` rows outside libr4d are
the **host** rows in libavx [S48:446-460], and `libr3d/r3d_rows.cpp` contains **zero** `qsa` rows
(grep over the whole file). The plugin table itself advertises the family capability without an arch
caveat ("QSA on 4-token pages at 4, 6, 8 and 12 queries a KV head" [S54 ARCHITECTURES.md]), and the
image matrix [S53:7-12] lists RDNA3 = `libr3d` without scoping models; the *hardware* matrix that
matters is the one quoted first. libr3d's own README confirms the library's open edges ("The other
`w4a8` weight forms … outstanding"; **"A draft path that pays"** — on the development part the
drafter does not repay its head read [S57:671-695]). [I] Reading: `qwen4exp` + `iq*r-v4` + QSA is an
**RDNA4 (and Strix-Halo for the page geometry) workload**; RDNA3 desktop cards are not a published
target for it, and nothing in the repo contradicted that until this boot.

### R9.3 Q3 — upstream state (2026-12-08)

* **Commits since v2.6.0:** one, and it is docs — `9daa52a91e` (2026-12-05T19:52Z) *"docs: bring
  README, spec.md, and docs/ up to date with 2.6.0"*; the tag `63965a4e2c` (2.6.0, 2026-12-05T18:53Z)
  is still the last code commit; before it `e96d7d3f0f` (2.5.0) and `fe12b49a61` (2.4.1) [S60].
  **No 2.6.1/2.7 in flight, no in-tree work on gfx11 QSA page rows or a gfx1100-bundled image.**
* **Pack hardware claims** [S49]: tags `radiance rocm amd **rdna4** iqr speculative-decoding dflash2
  vision`; "**Needs radiance 2.6.0 or newer**"; "Rungs up to `iq5r-v4` / `iq6r-s-v4` fit comfortably
  on a single **32 GB card** (`tp: 1`, `ngram-placement: disk`)"; `iq4r-v4-df2` = 40.52 GiB on file,
  **est. VRAM ~21.5 GiB**, KL mean 0.02164 / top-1 95.12 %. **No W7900/RDNA3 claim anywhere** in the
  card, and `QWEN4-35B.md` validates on CPU + R9700 only [S46:43-53].
* **Recovery knobs in the docs/source:** `RADIANCE_DF2_REPL` (drafter KV replication under TP — not
  a scope knob [S50:390]), `RADIANCE_HC_WRITE_READ`, `RADIANCE_CALIB_LAYERS` [S50:318,1655] — none
  touches kernel scope. The scope-side knobs are `--kernels` / `server.kernels` (library hierarchy,
  "first matching kernel row wins" [S47]) and `--debug-accept-reference-kernels` ("Without a device
  kernel library the engine refuses ops only a reference library implements" [S52:10-12]), plus
  `--debug-graph`, which prints the graph and its holes *without serving anything* [S58:1917-1920].
  **None of them can serve these two forms**: libref and libavx carry no trellis `moe_gemm_q` row and
  no `attn_paged_gate*` row [S48][S59], and neither knob is reachable through the chart's serve FORM
  [R charts/radiance/values.yaml:288-335]. `RADIANCE_ALLOW_*` / `--arch-override` **do not exist**.

### R9.4 Q4 — the option table (ranked, costed, honest)

| # | option | byte(s) | cost / risk | BOOT-TIME EVIDENCE EXPECTATION | P(boots) |
|---|---|---|---|---|---|
| **O0** | **Park + stop the bleeding: q435 `replicas: 0`** (owner leg — reverses D40's boot-now by ruling, not by drift) | [R services/gpu/prod/values.yaml:4128 `replicas: 1`→`0`] + [R charts/radiance/tests/radiance_testlib.py:1286 `Q435_REPLICAS = 0`] with the dated supersede-bracket on the D40 rider (:4106-4127) | Costs the owner the Qwen4-35B proof-of-life on the W7900; frees the single-card pool for the q27 O2 wave; catalog row + peers already ride floor 0 (`Q435_PEER_FLOOR = 0` [R testlib:1291]) so routes 502 loud by law | no boot; `Application` returns Healthy, no `BackOff` events, W7900 claim released (pod count 0 on `amd.com/gpu-w7900`) | n/a |
| **O1** | **Spec fix only: `"2"` → `"3"`** (keep replicas 1) | [R services/gpu/prod/values.yaml:4237-4238] + [R charts/radiance/tests/radiance_testlib.py:1277 `Q435_NUM_SPECULATIVE_TOKENS = "3"`] (composed-vector equality test re-derives from the profile; the rider text "upstream's dated single-card ruling" gets the dated rewrite) | One byte, zero download; **dies one phase later**; keeps the W7900 pool hostage for every cycle | `declare: … ops …` **passes**, `DFlash2 was trained at block_size 8 (7 draft tokens) and runs at 4 …`, drafter line `'dflash2'`, then `E …: NN device band(s) resolved to no kernel -- a request that lands in one of them cannot run:` + `E not starting: the kernel libraries loaded have no kernel for the device band(s) above, and this model needs them` → exit 1 | **≈ 0 %** |
| **O2** | **Spec fix + one receipt boot, then O0** (bank the phase-2 print, then park) | O1's two bytes, one sync, then O0's byte | ~1 s of engine time and one pod cycle (init is marker-skip [M §D40: fetch Completed exit 0, marker `.staged-$LFS_SHA`]) | as O1 — and the printed band list is the artifact to attach to the upstream ask (R9.6) | ≈ 0 % (its purpose is the print) |
| **O3** | **Spec-0 (drafter off)** | [R :4237-4238 `value: "0"`] + testlib re-pin | Loses the drafter's uplift for nothing: **the 81 forms are trunk forms, so nothing vanishes** (R9.2). Contrast with q27, where spec-0 DID work because the refused weights were `dflash.blk.*` [round 7 R7.4] | same refuse, and **no** `speculation:`/drafter line; the same `moe_gemm_q`/`attn_paged_gate_had_quant` bands still listed | **0 %** |
| **O4** | **Block_size re-author (4 → 16)** | **no such byte exists** (R9.2.b) | n/a — the page size is QSA kernel geometry pinned by the plugin; no env, no FORM arm, no `--block-size`; a forced 16 would contradict the QSA kernels even if it resolved | — | 0 % |
| **O5** | **Move the lane to the R9700 pool** (RDNA4 — the only pool that CAN serve it) | `RADIANCE_TP: "1"→"2"` + claims `amd.com/gpu-w7900: 1/1` → `amd.com/gpu-r9700: 2/2` [R :4264/:4268] **and** the pool-law edit (`Q435_APP_NAME` out of `TP1_LANE_NAMES`, into `TP2_LANE_NAMES`/`LANE_POOL_CLAIM` [R testlib:1562-1570]) **and** scaling `radiance-long-context` to 0 (it holds 2 of 2 `amd.com/gpu-r9700` at replicas 1 [R services/gpu/prod/values.yaml:4052/4056, :3765]) | **Highest boot odds, highest price.** VRAM is not the blocker: the pack is 40.52 GiB on file but **est. ~21.5 GiB VRAM** with the 19.07 GiB PLE streamed at `disk`, and the card publishes single-32 GB-card TP1 serving + `QWEN4-35B.md` publishes **one-R9700 tp1 decode tables for this exact file** [S49][S46:76-81]. The price: the fleet loses its long-context lane — the 113.32 GiB flash pack's only UP home (TP2, 2×32 GiB) and, per AGENTS.md + this session's own model id, the surface that serves the launcher/agent models. Two TP1-style claims cannot co-boot with it (2+1 > 2, the claim-block the pool map encodes) | on any RDNA4 card: `kernel selection … libr4d`, `QSA: sparse past 2051 tokens …`, `speculation: 'dflash2' …`, then the kv-tiers/plan lines and a served `/health` | **high on RDNA4** (published-validated config), **but only by displacing lc** |
| **O6** | **Upstream ask** (Codeberg issue; the exact two-row ask in R9.6) | zero local | Indefinite wait; O0 while waiting. Note the ask is *two* independent gaps — a bundled-image change (gfx1100 target so `R3D_EXPERT_IQR` compiles) and a libhalo→libr3d port of the `bs4` attention rows | n/a (O0 runs meanwhile) | n/a |

**Rejected by evidence:** `--debug-accept-reference-kernels`/`server.kernels: …,libref` (no trellis
row in libref [S59]; unreachable through the FORM), `placement: expert_tiered`-style expert moves
(tiering does not re-encode [S58:1975-1986]), a `RADIANCE_*` scope switch (no such env exists), and
forcing dense QSA (explicitly refused by design [S50:951-952]).

### R9.5 Contradictions and how to weigh them

1. **Round 8's "q435 df2 EXPECTED to boot TP1 on gfx1100 (7/10)" [RESEARCH R8.7] vs this round's
   ≤5 %.** Weight: **round 8 is REVOKED for the W7900.** Its read was correct as far as it went —
   the MXFP4 drafter rows, the w2a8 head row and the IQR *trunk* rows are on libr3d — but it treated
   the routed experts as trunk-shaped and the QSA page geometry as "unmeasured". Both are kernel-scope
   facts, not measurement gaps: the trellis expert row is compiled out of the shipped image and every
   libr3d attention row pins a 16-token page. The boot print (U-45/U-54) is what downgraded the claim.
2. **Pack card "fit comfortably on a single 32 GB card (`tp: 1`)" [S49] vs the W7900's 47.98 GiB
   refusing to boot.** Both true — "single card" in that sentence is an RDNA4 (R9700) statement; the
   card's `rdna4` tag and the absence of any RDNA3 number settle it [S49][S46:39].
3. **`QWEN4-35B.md` "set `num-speculative-tokens: 2`" [S46:81] vs the engine refusing 2 [S50:417-427].**
   Not a conflict once the head is identified: 2 was measured on the **serial MTP head**; the df2
   container replaces it with DFlash2 (`:2005-2007`), whose block must be a power of two. A doc that
   describes two drafters without restating the block law is the trap this lane walked into — worth
   naming in the upstream ask as a docs nit alongside the kernel asks.
4. **The §D40 rider's own expectation** ("a refusal naming an `attn.*` weight is the only bad branch
   expected — a new U-line, not a pack defect" [R services/gpu/prod/values.yaml:4118-4126]) vs the
   observed dump being 80/81 **MoE**. Weight: the byte is superseded by the log; the defect class is
   *kernel scope on gfx1100*, and it is neither pack-side nor repo-side.

### R9.6 Implications for the plan (byte-level, DEV/owner-ready)

1. **Recommend to the owner (this wave): O0 + O6, with O2 as the optional one-cycle receipt.**
   q435 is not a byte bug and no byte in the repo makes the W7900 serve it at 2.6.0. The pool law and
   the crash-loop interact: while q435 holds `amd.com/gpu-w7900: 1`, `radiance-q27` (D41, the O2 pack
   swap the owner ruled in D40) and `radiance-flash-tp1` cannot take the card, and the Application
   stays `Degraded` with `BackOff` events every cycle [M §D40 pod facts].
2. **O0 byte pair (park):** `services/gpu/prod/values.yaml` q435 subtree `replicas: 1` → `0`
   (:4128) and `charts/radiance/tests/radiance_testlib.py` `Q435_REPLICAS = 1` → `0` (:1286), each
   with the dated supersede-bracket citing ROUND 9 (annotate, never erase: the D40 boot-now rider at
   :4106-4127 and :1286-1290 stays as history). A hand `kubectl scale` is NOT the stop: D40's own
   wording is that the sync "re-applies git over a hand-scaled" lane [DECISIONS:985-988], so the
   repo byte is the only durable one.
3. **If a spec byte is landed regardless (O1/O2), the exact byte is `"3"`, in both homes:**
   `services/gpu/prod/values.yaml:4238 value: "2"` → `"3"` **and**
   `charts/radiance/tests/radiance_testlib.py:1277 Q435_NUM_SPECULATIVE_TOKENS = "2"` → `"3"`;
   the composed vector then matches the fleet (1920/2688/3567/3999 all `"3"`), the serve FORM renders
   `num-speculative-tokens: 3` between `ngram-placement` and `max-num-batched-tokens`
   [R charts/radiance/values.yaml:311-312], and the rider text "upstream's dated single-card ruling"
   must be rewritten with today's citation ([S49] pack example + [S50] block law), keeping the
   legality note ("drafts must satisfy drafts+1 = 2^k").
4. **Upstream ask (O6), two separable rows, quotable as-is:**
   * *Bundling*: publish the image with the `gfx1100` chip target (today `gfx1201`, `gfx12-generic`,
     `gfx11-generic`, `gfx1151` [S53:22]); `libr3d` gates its dense **and** routed IQR rows on
     `"gfx1100" IN_LIST R3D_GPU_TARGETS` [S52:211-218, 232-234], so an RDNA3 desktop card with the
     shipped image cannot read IQR-V4 trellis weights — routed experts included. Ask: state that in
     the docs, or build the chip target.
   * *Port*: libhalo carries the four-token-page gated-attention decode rows
     (`attn_decode_ghq_h256_gqa8_bs4_i8` [S56:3439]); libr3d is "libhalo's, ported" [S47] but its
     attention rows all pin `block_size 16` [S51:1042-1126], so `qwen4exp`'s QSA geometry has no
     gfx1100 attention. Attach the boot's band dump (O2) and the `81 op form(s)` block.
5. **DECISIONS/roster wording the coord should use (coord-owned):** U-45/U-54 close **NEGATIVE for
   `gfx1100`** — the gap is *kernel scope*, proven at v2.6.0 source level (rows compiled out / page
   pin), not an unmeasured shape; U-46 closes **ANSWERED** — the byte drives the DFlash2 head
   (`m.n_taps > 0` replaces the MTP head), legal values are `drafts = 2^k − 1`, and `"2"` was never
   representable; q435 becomes **"pack-landed, engine-scope-blocked, replicas 0"**, with the pack
   bytes (modelPath/url/lfsSha/marker) untouched and re-usable the moment an RDNA4 slot or a new
   image exists.
6. **Adjacent (friction trail for the log):** the illegal `"2"` has a traceable home — round 6's
   q435 sketch authored `RADIANCE_NUM_SPECULATIVE_TOKENS "2"` with the note "upstream TP1 ruling
   [S3]" [RESEARCH.md:2622], i.e. `QWEN4-35B.md`'s "set 2" sentence, which measures the **serial MTP
   head** and was carried onto a container whose head is **DFlash2** (block = drafts + 1 must be a
   power of two). Lesson for future lanes: read the drafter's block law off the pack's drafter type
   (`df2` ⇒ `2^k − 1`), never off a doc table that names a depth without naming its head.

### R9.7 Open questions (round 9)

* **U-56 [owner] Does the fleet park q435 (O0) or displace `radiance-long-context` for it (O5)?**
  Both are owner-owned: O0 reverses D40's boot-now ruling, O5 costs the fleet's only long-context
  lane (and the model the agent sessions themselves ride). Research recommends O0 + O6.
* **U-57 [boot receipt, optional] The exact phase-2 band dump** — one O2 boot turns R9.0/2's
  prediction into a receipt. Not required for the decision; required if the upstream issue should
  quote the engine's own words.
* **U-58 [upstream, indefinite] gfx1100 kernel scope** — image bundle + `bs4` attention port
  (R9.6/4). Repo-side, nothing to do but watch `main` (today: one docs commit past 2.6.0).
* **U-51 unchanged** (small-bar / Resizable BAR firmware, owner firmware, non-fatal) [M §D40].

### R9.8 Sources (round 9; register continues [S49] — re-read files keep their round-7/8 numbers)

- [S50] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/arch/qwen4exp_fp8/qwen4exp_fp8.cpp — 2,510 lines. `:401` `dc.block = ctx->max_spec + 1`; `:417-427` power-of-two block check + the log's verbatim sentence + `RAD_E_UNSUPPORTED`; `:428-431` trained-block note; `:390` `RADIANCE_DF2_REPL`; `:2003-2008` `declare_dflash2` at :2004, "the DFlash2 drafter replaces the checkpoint's `mtp.` head"; `:1986-1995` serial MTP head `dd.depth = ctx->max_spec` (no block law); `:939-961` QSA budget/ratio, exactness bound `budget + ratio - 1`, "There is deliberately no force-dense switch"; `:318`/`:1655` the only other `getenv` arms.
- [S51] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/libr3d/r3d_rows.cpp — 2,981 lines. `:199` block_size is RAD_DERIVED (container cache geometry); `:880-895` `#ifdef R3D_EXPERT_IQR` + `IQR_GATE_CONSTRAINTS` + `cMoeGemmIqr` (dtype `i8a8h`); `:896-902` `cMoeGemmI8A8` (`i8a8 i8a8h`, no layout hook); `:1042-1126` every attention constraint pins `C_EQ("block_size", 16)` (gqa 6/8 h256 i8/bf16, h128 gqa4, window rows); `:1557-1562` dense IQR gemm rows also under `R3D_DENSE_IQR`; `:1967-1976` `moe_gemm_iqr` row (trellis `tcq_code=mad`, codes 2-6 bits, layout/relayout/unrelayout hooks) inside `#ifdef R3D_EXPERT_IQR`; `:2352-2366` `attn_decode_ghq_h256_gqa{6,8}_i8` rows; zero `qsa` rows in the file.
- [S52] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/libr3d/CMakeLists.txt — 255 lines. `:1-14` "libr3d serves RDNA3 only … A build targeting other cards skips libr3d. Without a device kernel library the engine refuses ops only a reference library implements, unless `--debug-accept-reference-kernels`"; `:26-33` `rad_plugin_gpu_targets(R3D_GPU_TARGETS "^gfx11")`; `:211-218` IQR units + layout sources added **only** `if("gfx1100" IN_LIST R3D_GPU_TARGETS)`; `:232-234` `target_compile_definitions(libr3d PRIVATE R3D_DENSE_IQR R3D_EXPERT_IQR)` under the same condition.
- [S53] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/README.md — `:7-12` hardware support list (RDNA4 libr4d; RDNA3 libr3d; RDNA3.5 libhalo; CDNA1; CPU libavx); `:22` "The `stilldeadcode/radiance` image bundles kernels for `gfx1201`, `gfx12-generic`, `gfx11-generic` and `gfx1151`".
- [S54] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/docs/ARCHITECTURES.md — `qwen4exp_fp8` row: "`qwen4exp`, `qwen4_moe` … QSA on 4-token pages at 4, 6, 8 and 12 queries a KV head, so any of TP1/2/4 … IQR-V4 / W4-W6 / int8 experts, PLE n-gram table, vision, DFlash2 / MTP drafter"; EXL3-V3 rows scoped to RDNA4; retire list (legacy block-FP8 / MXFP4 trunk / M2XFP4 / ParoQuant refused at startup).
- [S55] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/docs/QSA.md — `:1-9` "A small **indexer** scores 4-token blocks … The kernels are **libr4d's** `qsa_block_key`, `qsa_score`, `qsa_select`, `qsa_work` and `qsa_tail_store`; the sparse attention is the ordinary `attn_paged`"; `:132-140` "With the full-attention KV group paged at 4 … The page size is a kernel constant … their rows declare `C_EQ("block_size", 4)` … the core takes it from the resolved attention kernel, and the plugin asks for 4 … a row claiming 16 against a kernel compiled at 4 resolves at declare and fails at issue"; `:169-173` group page size from the first later-declared op with a `block_size`.
- [S56] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/libhalo/halo_rows.cpp — `:858-918` `C_EQ("block_size", 4)` attention constraints for gqa 12/6; `:3415`/`:3439` `attn_decode_ghq_h256_gqa8_bs4_{bf16kv,i8}` rows on `attn_paged_gate_had_quant` (the refused op, at page 4 — libhalo's arch mask is `^gfx115`).
- [S57] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/libr3d/README.md — 695 lines; `:157-181` what gfx11 lacks and its software substitutes; `:315-397` the MoE row inventory (bf16, e4m3, mxfp4a8, w4a8, w4a4, mod4 — the trellis/expert-IQR row is absent from the prose list); `:671-695` "What is not here yet" (other `w4a8` forms outstanding; "A draft path that pays" — on the development part the drafter does not repay the head read).
- [S58] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/core/engine_bringup.cpp — re-read at new lines: `:101-162` `miss_report` (device holes / host-only "Not a hole" / host-site-execution lines); `:1896-1931` "Declare always completes and reports the full miss list" + "**A hole refuses startup** … `not starting: the kernel libraries loaded have no kernel for the device band(s) above, and this model needs them`" → `RAD_E_UNSUPPORTED`; `:1975-1988` refused checkpoint weights, "nothing is quantised at load"; `:1990` `declare: … ops, … weights`; `:2006` `if (cfg_.n_spec <= 0 …) drafter_ = RadDrafterDecl{}`.
- [S59] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.6.0/libref/ref_registry.cpp + …/libref/ref_moe.cpp — `ref_moe_gemm_q` exists as a codebook-hook row; **zero** `i8a8h`/`trellis`/`iqr`/`attn_paged_gate` occurrences in either file → the oracle carries no trellis expert or gated-attention row (so no `libref` stand-in).
- [S60] https://codeberg.org/api/v1/repos/StillDeadcode/radiance/commits?sha=main&limit=30 — head `9daa52a91e` 2026-12-05T19:52Z "docs: bring README, spec.md, and docs/ up to date with 2.6.0"; then `63965a4e2c` 2.6.0, `e96d7d3f0f` 2.5.0, `fe12b49a61` 2.4.1. (`releases.rss` fetch failed — not needed: the commit list settles "nothing in flight".)
- Re-read today, numbers kept: [S38] `core/runtime/issue.cpp` abort text; [S40] `core/plugin/select.cpp` (`row_matches`, `unsupplied_derived`, "each distinct refusal into `misses`", fold_key); [S44] libr3d contents listing (`r3dh_moe_gemm_iqr.hip` 40,391 B, `r3dh_moe_iqr.hip`, `r3d_iqr_layout.cpp` present in-tree); [S46] `docs/QWEN4-35B.md` (`:39` RDNA4-catalogue sentence, `:43-53` validated export + TP1 gen check, `:76-81` one-R9700 tp1 decode table); [S47] `docs/KERNELS.md` (libhalo `^gfx115`, libr3d `^gfx11` "the only device library on gfx110x", libavx production host, libref refused in production, spechub `^gfx1[12]`); [S48] `libavx/avx_registry.cpp` (`:446-460` host `qsa_*` rows; `:483` `avx_moe_gemm_q`; zero `iqr|trellis|i8a8h|attn_paged_gate`); [S49] pack README (tags incl. `rdna4`; "Needs radiance 2.6.0 or newer"; ladder `iq4r-v4-df2` 40.52 GiB / ~21.5 GiB VRAM / KL 0.02164 / top-1 95.12 %; serve block `tp: 1`, `num-speculative-tokens: 3`; "On 2x R9700 … 3 avoids 256E MoE fan-out and the M=8 tile boundary vs `auto` (7)"; single-32 GB-card statement); [S31]/[S33]/[S35]/[S36] round-7 join/layout facts, unchanged.
- Repo [R], read this session: `services/gpu/prod/values.yaml` (lane subtrees: fn 1594-2153 claim r9700 1998/2002; q27 2154-2532 claim w7900 2508/2512; flash-tp1 2533-2755 claim w7900 2744/2748; q27-tp2 2756-2954 claim r9700 2932/2936; q27-i4r 2955-3167 claim r9700 3124/3128; i4r 3168-3672 claim r9700 3606/3610; **long-context 3673-4071 replicas 1 at :3765, claim `amd.com/gpu-r9700: 2` at :4052/4056, fn-pack rider :3674-3690**; **q435 4072-4302 pack :4097-4103, boot-now rider :4106-4127, replicas 1 :4128, spec byte :4237-4238, resources/claims :4240-4270**); `charts/radiance/values.yaml` serve FORM optional arms :288-335; `charts/radiance/tests/radiance_testlib.py` (`:234` fleet default "3", `:1250-1297` q435 constants, `:1277` spec pin, `:1286` replicas pin, `:1300-1328` profile, `:1542-1570` pool authority + `TP1_LANE_NAMES`, `:1580-1600` `LANE_CONTEXT`); `.agents/plans/…/EXPLORE.md` §D40 addendum (verbatim log, pod facts, classification); `DECISIONS.md` :976-1002 (D40 block, U-45/U-54 as "the ONLY open kernel item").

### R9.9 Confidence per finding (peer review)

| Finding | Class | Conf. | Weakest point / what raises it |
|---|---|---:|---|
| Legal spec values = `2^k − 1` (1/3/7/15…); `2` illegal for DFlash2; trained block ≠ hard requirement | SOURCED ([S50:401,417-431]) | 10/10 | The check and the note are read verbatim; the log's own sentence is the runtime print of that branch. |
| Best byte for the lane is 3 (fleet-uniform, pack-documented, `auto`=7 is worse by the card's reason) | SOURCED ([S49][S46][R values.yaml]) | 9/10 | The 215-vs-204 tok/s ordering is an RDNA4 **MTP** measurement; no RDNA3 DFlash2 depth sweep exists. Boot-neutrality is certain; speed ranking is not measured here. |
| The 81 forms are trunk forms → spec-0 does not remove them; a spec fix moves the death to the band-hole check | SOURCED + ARITHMETIC ([S50:2003-2008][S58:1896-1931][M dump]) | 9/10 | Weight names are `blk.*` (trunk) and the drafter declares come last; the one unread detail is the exact print site of the "81 op form(s)" line (Codeberg began returning 429 before I located it). Raised by the O2 receipt boot (U-57). |
| `moe_gemm_iqr` (the only trellis expert row for gfx11) is absent from the shipped `libr3d.so` | SOURCED + OBSERVED ([S51:880-895,1967-1976][S52:211-218,232-234][S53:22][M refusal list]) | 9/10 | Proven by elimination (6 printed reasons = the 6 registered rows) + the image's target list; not proven by reading the shipped `.so` (no image pull possible here; 429 blocked the last confirming reads). `r3d_selftest <home>/kernels/libr3d.so --case moe_gemm_iqr` on the card would settle it in one line. |
| No host/oracle stand-in for either class (so no libref or `--debug-accept-reference-kernels` rescue) | SOURCED ([S48][S59]) | 9/10 | Grepped the registries for `i8a8h|trellis|iqr|attn_paged_gate`; all zero. |
| `block_size` is not authorable: QSA pins 4, libr3d pins 16, libhalo has the bs4 row behind a `^gfx115` mask | SOURCED ([S51:199,1042-1126][S55:132-140][S56:3439][S47]) | 10/10 | Read in all three libraries plus the doc sentence "a row claiming 16 against a kernel compiled at 4 resolves at declare and fails at issue". |
| No QSA off-switch; dense-only deployment is refused by design | SOURCED ([S50:945-961]) | 10/10 | Explicit comment plus the note's two branches. |
| Nothing upstream in flight (main = 2.6.0 + one docs commit) | SOURCED ([S60]) | 9/10 | The commits list is the repo's own head; `releases.rss` did not fetch — the commit list is the stronger fact anyway. |
| Pack is viable on ONE R9700 (est. 21.5 GiB VRAM at tp1, published one-R9700 tp1 tables) | SOURCED ([S49][S46:76-81]) | 9/10 | Card's own estimate + upstream's measurement; our 1M-window/16384-tier posture adds KV that the card's number does not price (round 6 [M] sizes the pool, not the row). |
| O0's stop-bleeding byte is `replicas: 0` (a hand scale is re-applied over by the sync) | REPO + DECISIONS ([R values.yaml:4128][R testlib:1286][DECISIONS:985-988]) | 10/10 | The rider states the sync-over-hand-scale law for this lane family. |
| P(boot on W7900 with spec fix alone) ≈ 0 %; ≤ 5 % for any byte set at 2.6.0 | [I] on the sourced mechanism | 9/10 | The residual is the unread print site and the unread shipped `.so` symbol table; both are covered by one O2 receipt boot. |

## ROUND 10 (2026-12-08): gfx1100 35b-support distance — the 27b analogy tested

Round 10 of this run (`agent-research`, 2026-12-08, ~17:00-18:40Z). Brief: quantify **how far out**
radiance is from serving `qwen4-35b-a3b-iq4r-v4-df2.rad` (`qwen4exp_fp8`) on `gfx1100` (W7900), and
adjudicate the owner's bet — *"the 27b model works, so I'll bet it's not much"*. Six questions:
the 27b analogy at op level (Q1), the COMPLETE 2.6.0 gap set from source (Q2), ISA feasibility of
the gated kernels (Q3), upstream intent/velocity (Q4), the DIY-build option (Q5), per-family distance
verdict (Q6). Mid-round the phase-2 spec-3 receipt landed (`EXPLORE.md:3711-3865`, read verbatim)
and the 27b lane booted on the same card — both folded in; the round's upstream reads then discovered
that **radiance 2.7.0 was published DURING this round** (tag 17:06:07Z, Docker Hub push 18:01:29Z,
both verified by this session) and that it closes both gap families for `gfx11-generic` — read with
byte-level diffs.

**Method note.** Engine facts read **today** at `raw/tag/v2.6.0/<path>` AND `raw/tag/v2.7.0/<path>`
(byte-compared across tags), plus the `contents`, `tags`, `commits?sha=main`, **`issues`** (route
WORKS this round — round 9 had not probed it) and the **Docker Hub tags API**. `commits` HTML
route threw the cookie-challenge interstitial once (noted; the API route answered). The 2.6.0 file
reads re-open `r3d_rows.cpp` FULLY (all 8 `#ifdef` regions + every attention constraint),
`libr3d/CMakeLists.txt` (the full gate), `libhalo/halo_rows.cpp` (bs4 inventory + `rad_plugin_open`
decline text), `libhalo/CMakeLists.txt`, `arch/rad_block_attn_gated_q.h`, `arch/qwen35_fp8`,
`arch/qwen4exp_fp8` (full RAD_OP census + `kv_block`), `libr3d/r3d_i8_gemm_rows.h`,
`libgeneric/gen_rows.cpp` + its CMakeLists, the gated `.hip` kernel bodies (ISA reads), and the root
`Dockerfile`/`build.sh`/`CMakeLists.txt` (DIY build). Classes continue: **[S##]** SOURCED (register
extends [S60]; it starts at **[S62]** because R9's prose used [S61] dangling for the file registered
as [S40] — this round claims S62+ to keep both readable), **[R]** REPO file fact, **[M]** measured
receipts (rounds 1-9 + `EXPLORE.md:3568-3709` + `EXPLORE.md:3711-3865` + this session's
`pods_list_in_namespace` re-read ~18:2xZ), **[A]** arithmetic, **[I]** inference.

### R10.0 TL;DR (round 10) — the Q6 verdict, verbatim

1. **Distance per family (2.6.0, the running image), each with its receipt class:**
   * **`moe_gemm_q i8a8h` trellis (80 of the 81 forms, and the whole ~41k-line / 48,347-measured
     phase-2 enumeration)** — distance = **ONE BUILD FLAG**, 10/10 conf. The row `moe_gemm_iqr`
     and its kernel exist, are RDNA3-ISA code (`wmma_i32_16x16x16_iu8_w32`, LDS tiles, a no-matrix
     dot path) and are byte-IDENTICAL between v2.6.0 and v2.7.0 [S66]; 2.6.0 compiled them only
     under `if("gfx1100" IN_LIST R3D_GPU_TARGETS)` and the shipped image's target list
     (`gfx1201;gfx12-generic;gfx11-generic;gfx1151` — note `gfx1151` matches `^gfx11`, `gfx1100`
     never appears) left the flag off [S52][S53][S76]. **v2.7.0 deleted the gate**: sources added
     unconditionally, `R3D_DENSE_IQR R3D_EXPERT_IQR` defined unconditionally [S63]. POLICY, not
     hardware — and upstream itself just moved it, no ISA change anywhere in the files.
   * **`attn_paged_gate_had_quant` h256/gqa8/block_size=4 (the 81st form)** — distance = **A SMALL
     KERNEL PORT (a page-parameter instantiation, not new math)**, 10/10 conf. In 2.6.0 every
     libr3d attention constraint pins `C_EQ("block_size", 16)` (all of `r3d_rows.cpp:1041-1126`,
     re-read whole) and the bs4 rows live only in libhalo (`attn_decode_ghq_h256_gqa8_bs4_i8`
     [S56]), whose `rad_plugin_open` declines gfx1100 by KFD-topology **for loader-ordering
     reasons** — "coming first, [it] would fix the schema of every op it declares. Declining here
     keeps it out entirely, so a gfx110x card gets libr3d" — NOT ISA (its kernels use "the gfx11
     wave32 instructions shared by RDNA3 and Strix Halo"; libr3d already compiles four of libhalo's
     sources verbatim [S52][S76]). **v2.7.0 shipped exactly that port**: `r3d_attn_decode_h256.hip`
     grew 88,606→105,745 B adding `r3d_rad_attn_decode_ghq_h256_gqa8_bs4_i8` entries on the SAME
     split-KV body — "libr4d's split-KV decode on the gfx11 wave matrix, so it compiles for
     gfx11-generic; no retune" — plus the `bs4` row set [S64][S65].
   * **`hc_read/hc_write/hc_write_read/hc_enter/hc_project` + `qsa_score` device rows** — absent
     from 2.6.0 libr3d AND libgeneric (row tables read), host-served at 2.6.0 (their forms are NOT
     among the 81, whose membership rule is "no kernel … on the card OR on the host" [S58][M]) —
     i.e. NOT boot-stoppers, a per-step CPU performance path if the two boot-stoppers were fixed
     alone. v2.7.0 adds all as libr3d device rows [S64]. Distance was the same release.
   * **QSA indexer (`qsa_block_key/select/work/tail_store`), DFlash2 head ops, MoE router/scatter/
     gather, PLE embed** — **ZERO distance at 2.6.0**: libgeneric (`^gfx`, hardware-neutral,
     LOADED on this card per both boot logs) carries the qsa_* and dflash_* device rows [S75][M];
     the drafter's planes are boot-proven (the FULL phase-2 enumeration contains ZERO `dflash`
     lines — weight-backed refusals enumerate ALL tensors, so absence here IS proof) [M]; PLE is
     host-by-design (round 8). No trellis-plane refusal ever names them.
2. **The bet, answered in one paragraph:** **"Not much" is RIGHT — but not because the engineering
   distance was small at the bytes you were running; because it was never an engineering distance at
   all.** On the 2.6.0 image the two boots proved the gap is absolute for any repo byte (no
   `RADIANCE_*` lever can compile a row back into a shipped `.so`): the routed experts' trellis rows
   are absent from the loaded library AND the host (the `343 host band(s) … resolved to nothing`
   banner is the runtime face of round 9's "no host stand-in"), and the QSA page geometry has no
   libr3d row at 2.6.0. That is why round 9 said ≤5 % and re-parked the lane — and it stands for
   2.6.0. But the owner's instinct that the card itself is not the problem was exactly correct:
   the refused kernels are RDNA3 ISA by construction (byte-identical files, gfx11 WMMA + dot2, no
   gfx12-only instructions — upstream's own CMake header names them), and **radiance 2.7.0,
   published ~56 minutes BEFORE the phase-2 receipt boot (image pushed 18:01:29Z vs boot
   18:02:22Z), closed both families for the `gfx11-generic` bundle** — un-gating the IQR rows and
   porting the bs4 attention into libr3d, while an independent RDNA3 owner on a 7900 XTX booted
   THIS EXACT FILE at 142.9/95.9 tok/s on a merged pre-release tree (upstream #989 [S67]). The
   distance today is one image-tag byte plus one owner boot; the 27b analogy then predicts the 35b
   correctly, because q27's LIVE boot on this very card+image (29.6 s, 47.18 GiB, Running 1/1 —
   receipted this round) proves every family the 35b needs EXCEPT exactly those two, and those two
   are now shipped.
3. **Cheapest experiment that most reduces uncertainty (already ranked, R10.5):** bump the chart
   image ledger to `radiance:2.7.0` + re-boot q435 at spec 3 (owner legs; PR #188 already banks the
   park + legal depth). A boot that fails on 2.7.0 would need a NEW refusal class — everything
   predicted is receipted elsewhere.

### R10.1 Q1 — the 27b analogy: per-op requirement set on this exact card+image, and its receipt

The 27b lanes (D41 swap, now LIVE) run `qwen3.8-27b-iq8r-v4.rad` (lfs `474cb9fc…04d`, round 7
[S20]), arch `qwen35_fp8`, boot label `quant=w8a8_fwht128` [M EXPLORE:3403], TP1, i8 KV, the
published 2.6.0 image. Its per-op requirement set, mapped against the 2.6.0 gfx1100-loaded rows:

| 27b requirement | declaring home | gfx1100 row at 2.6.0 | gate state |
|---|---|---|---|
| dense trunk `gemm_nt_q` i8a8/i8a8h (w8a8+fwht128 trunk) | `qwen35_fp8` via `ActQ::declare_qs` | `gemm_nt_q_i8a8`, `gemm_nt_q_iq8r_halo_m16/_tiled`, `halo_i8a8_m16/_tiled`, `native` — **unconditional** units `r3d_gemm_i8a8` + `r3dh_gemm_i8a8` + `r3dh_i8_layout.cpp` [S52][S74] | compiled-present |
| gated attention `attn_paged_gate_had_quant` **h256 gqa6 block_size 16**, i8 KV | shared `AttnGatedQ` (`rad_block_attn_gated_q.h`); 27b geometry named verbatim upstream: "the entry points at the end instantiate it at gqa 6 (Qwen3.8-27B)" [S65] | `attn_decode_ghq_h256_gqa6_i8` (+ gqa8, + plain h256 gqa6/8 i8 decode+prefill, h128 gqa4) — **unconditional** [S51 reread :1041-1126, :2216-2362] | compiled-present |
| page size | `qwen35_fp8` pins `kv_block = 4` ONLY under `RAD_I4R/RAD_I6R` KV [S73 :1222,:1460]; the lane authors **i8** → default `RAD_KV_BLOCK` 16 [S72 :55-66] | matches the bs16 pins of every libr3d attention row | no conflict |
| DFlash2 drafter (v4-ladder: OCP-MXFP4 linears + 2-bit head) | `rad_block_dflash2.h` | `r3d_gemm_mxfp4a8` (unconditional; header names "a DFlash2 drafter's planes"), `r3d_gemm_nt_q_w2a8`, spechub `^gfx1[12]`, libgeneric `dflash_*` [S44][S45][S75] | compiled-present |
| MoE / QSA / PLE / HC | — | **the dense 27b declares none of these** (they are qwen4exp families; `qwen35_fp8`'s RAD_OP census carries no `moe_gemm_q`, no `qsa_*`, no `hc_*`) [S73 grep] | N/A |

**Verdict (Q1):** the premise was **(a) source-proven likely AND (c)-immune** — the 27b hits NONE of
the three candidate secret gaps: no trellis `moe_gemm_q` (no MoE at all), attention at **gqa 6 = the
mirror of the refused gqa-8 row's "have 8"** (its own row exists at bs16), and no `block_size 4`
(page 4 is qwen4exp-QSA-only in the plugin). Round 9 could only say this was UNRECEIPTED ("no
q27-v4-on-W7900 boot has happened"); as of ~18:07Z that statement is superseded by a receipt —
`gpu-radiance-q27-596d57cd58-8vbzc`, `RADIANCE_MODEL_PATH=/models/radiance/qwen3.8-27b-iq8r-v4.rad`,
`I model qwen3.8-27b-radiance: loaded on card(s) 0 in 29.6 s, holding 47.18 GiB … ready`
[M EXPLORE:3845-3853], and this session's own read: **Running 1/1, 0 restarts, age 15m** (~18:2xZ).
The two EARLIER q27 deaths were the OTHER pack (`qwen3.8-27b-iq8r-dflash.rad`, the `w4nla8h`
table-codebook drafter — round 7), a different class, closed by the same v4-ladder swap. So "the 27b
works" is now PROVEN to mean: card, driver, image, i8/mxfp4/w2a8 gemm rows, ghq-h256-gqa6-bs16
attention, the DFlash2 head, host PLE-class ops, the whole non-MoE non-QSA stack — all healthy on
this exact card+image.

### R10.2 Q2 — the complete 35b gap table at 2.6.0 (source), and what phase 2 proved about each row

The `qwen4exp_fp8` plugin's declared families (full `RAD_OP`/`declare_*` census of [S50] + its
shared blocks [S72] + header model map "reused … new: the gated residual (`rad_block_hc.h`), the
n-gram / PLE layer, QSA's indexer (`rad_qsa.h`), gqa 12 …" [S50:1-84]), each mapped to the
2.6.0 libraries loaded on this card (`libavx, libr3d, spechub, libgeneric, libref` — the `--kernels`
line [M EXPLORE:3770]):

| op family (q435 uses) | declaring file:line (2.6.0) | row home on gfx1100 | 2.6.0 gate state | phase-2 receipt |
|---|---|---|---|---|
| `moe_gemm_q` dtype `i8a8h`, 3-plane trellis experts (80 forms; `blk.0..39.ffn_{gate_up,down}_exps.0`, N1024/K2048 + N2048/K512, n_expert 256, top_k 8) | [S50 MoE block `rad_block_moe_q.h` via `moe_eff/moe_hr/moe_sff declare_qs`] | libr3d `moe_gemm_iqr` — **`#ifdef R3D_EXPERT_IQR`**, set only `if("gfx1100" IN_LIST …)` [S51 :1967-1976; S52 :211-218,232-234] | **flag-gated → ABSENT from the shipped `.so`**; libgeneric has ZERO `moe_gemm*` (grep, [S75]); libavx/libref none ([S48][S59]) | **BOOT-PROVEN** the killer: `W declare: 192 device band(s) and 343 host band(s) resolved to nothing` + ~41k `takes 3 planes … trellis … and no op reads it` lines (40×2×256×{weight,scale} = 40,960; 48,347 enum lines measured in one 300 ms window) → `E startup stopped: shape this kernel does not serve` [M EXPLORE:3763-3844] |
| `attn_paged_gate_had_quant` h256 **gqa 8 block_size 4** i8 KV (q435 pins page 4: `lay.attn.kv_block = 4` [S50 :1540, :1946]; every libr3d attn constraint pins `block_size == 16` [S51 reread]) | [S50]+[S72 :504-509] | **ABSENT-IN-SOURCE for libr3d at 2.6.0**; the bs4 row exists ONLY in libhalo (`:3439` row + wrapper unit `halo_attn_paged_h256_gqa8_bs4.hip` = `#define G8_BLOCK_SIZE 4` + `#include "halo_attn_paged_gqa8.hip"`) [S56][S71] | **target-masked** (`^gfx115` + KFD decline) — boot prints `I plugin 'libhalo' declines this machine` [M] | **source-proven; NOT visible in the phase-2 dump** — the enumeration is weight-backed plane refusals, and an attention op has no weight operand, so its absence there proves nothing (brief's caveat, upheld). Its band IS among the 192 (the banner does not itemize; `--debug-graph` would). At phase 1 (spec 2) it IS directly printed: the `gqa == 6, have 8; block_size == 16, have 4` line [M EXPLORE:3607] |
| `qsa_score` (indexer scorer) | `rad_qsa.h` via `m.qsa` [S50 :143,936-944] | libr3d 2.6.0: **zero `qsa_*` rows** (grep whole file); libgeneric rows for `qsa_block_key/select/work/tail_store` but **no `qsa_score`** [S75]; libavx host rows present ([S48] census) | **ABSENT-IN-SOURCE (device)**; host-served → not a hole (its form is not among the 81 = proof the host has it [A on the dump's membership rule]) | silent (not in either dump) |
| `hc_read/hc_write/hc_write_read/hc_enter/hc_project` (gated residual, 96+1 connections) | `rad_block_hc.h` [S50 :34-38] | libr3d 2.6.0: extern decls only, **ROW table: zero `hc_*` rows** (grep `ROW_DEV(…, "hc_` = 0 hits at 2.6.0, 7 hits at 2.7.0 [S64]); libgeneric `mhc_*` is a different family | **ABSENT-IN-SOURCE (device)**; host-served, same 81-absence proof | silent |
| QSA indexer rest (`qsa_block_key/select/work/tail_store`) | `rad_qsa.h` | **libgeneric** device rows `gen_qsa_*` (`^gfx` = every target) [S75] | compiled-present | silent ✓ |
| trunk dense `gemm_nt_q`/`gemm` — BF16 trunk + i8 shared-expert bridge ("BF16-trunk-to-IQR-experts bridge" is exactly what the 2.5.0 changelog ships [S77]) | [S50 :1122-1290 `declare_qs`; header format table :40-58] | unconditional bf16/i8/mxfp4/w2a8 rows (`r3dh_gemm_bf16_*`, `r3d_gemm_i8a8`, halo_iq8r/native rows) [S52][S74] | compiled-present | **BOOT-PROVEN joined** — zero non-`ffn_*_exps` lines in the full enumeration [M] |
| MoE routing/aux (`router_topk`, `router_gemm_topk_scatter`, `moe_scatter`, `moe_gather`, `expert_scale`) | [S50 MoE block] | libr3d units 149-157 unconditional; libgeneric router rows too [S52][S75] | compiled-present | silent ✓ |
| DFlash2 drafter (spec 3: active; MXFP4 linears + 2-bit head) | [S50 :380-553] | `r3d_gemm_mxfp4a8`/`_w2a8` + spechub + libgeneric `dflash_*` (round 8) | compiled-present | **BOOT-PROVEN joined** (zero `dflash.*` enumeration lines at spec 3 [M]) — R8's drafter verdict RE-CONFIRMED at runtime, on the legal block |
| PLE `embed_lookup_q` (19.07 GiB table) | `rad_block_ple.h` | host `avx_embed_lookup_q` by design + libgeneric `embed_lookup_q_bf16` [S48][S75] | host-only = "Not a hole" | silent ✓ (round 8 model unchanged) |
| vision tower (`mm-max-patches 16384 [auto]` printed) | `rad_block_vit.h` — "declared **only when the container carries one and the deployment asked for media**" [S50 :82-83] | (h72/h384/conv rows exist unconditional) | **not declared** (serve FORM requests no media) — zero vision lines in either boot | N/A ✓ |

**The "self-truncates at 16" narrative, corrected as the brief asked:** the 16-line cap was a
**phase-1 artifact** — the declare-time op-form miss dump in the spec-2 boot truncates at 16 of 81.
At spec 3 the boot reaches the weight-plane join check and prints a FULL, untruncated per-tensor
enumeration (~76k lines/boot; every line `blk.N.ffn_gate_up_exps.<0..255>.*` or `…ffn_down_exps.*`,
trellis planes; count of non-MoE enumeration lines across the whole pod life: ZERO) [M
EXPLORE:3833-3844]. So the formerly-unobtainable 65 forms are STILL unobtainable — they were never
hidden lines, they were the same two per-layer MoE shapes repeated to 80 [A]; and the phase-2 print
proves the gap set has **no additional weight-backed missing family at all** (attention/drafter/
trunk/vision tensors are all either absent from the dump for non-weight reasons or proven joined).
U-45/U-54's CLOSED-NEGATIVE status is now boot-proven at BOTH illegal-spec (phase 1) and legal-spec
(phase 2) bytes: nothing in the repo boots `q435` on the **2.6.0** image.

### R10.3 Q3 — ISA feasibility: the exclusions were POLICY, and upstream proved it with bytes

* **The gated expert kernel is RDNA3 code by lineage and by instruction.** `r3dh_moe_gemm_iqr.hip`
  header: "Ported from libhalo/halo_moe_iqr.hip … verbatim … Derived from libr4d/r4d_moe_iqr.hip
  … then ported to gfx1151 … the tile path's unit goes through **gfx11's fragments** (`r3dh_wmma.h`)
  … a run of one or two rows takes no tile at all (`dot_run`: hash·activation byte 'dotted … in one
  instruction'); a longer run … through the wave's LDS … eight WMMA steps" [S71]. Instruction census
  over the file: `wmma_i32_16x16x16_iu8_w32` (the int8 wave-matrix — libr3d's CMake header names
  "the 16x16x16 v_wmma wave-matrix family" as an instruction RDNA3 HAS), zero gfx12-only mnemonics
  (grep `gfx12|global_load_tr` = none). CMake header (both tags): "The kernels do not use gfx12-only
  instructions such as `global_load_tr_b128`, and they **decode every quantised weight in software**:
  the lane map, not a missing instruction, is the reason" [S52:1-7].
* **The libhalo exclusion is loader politics, not silicon.** "RDNA 3 (gfx110x) is libr3d's: it
  carries libhalo's kernels and runs the local models end to end at libhalo's speed on gfx1100";
  the decline text: "the library would still load and, coming first, fix the schema of every op it
  declares. Declining here keeps it out entirely" [S56:4726-4750][S52:1-3,199-205]. Historic receipt:
  2.4.0 ran libhalo "extended to the whole gfx11 family (RDNA 3 / 3.5 including gfx1100)" [S77] —
  the 2.5.0 refactor wave re-scoped it; the ISA never objected.
* **The decisive experiment already ran:** radiance 2.7.0's libr3d diff is **zero kernel rewrites**
  — `r3dh_moe_gemm_iqr.hip`, `r3dh_gemm_iqr.hip`, `halo_attn_paged_h256_gqa8_bs4.hip` are **byte-
  identical 2.6.0→2.7.0** (`cmp` clean [S66]); the CMake `IN_LIST` gate is simply GONE (0 hits
  [S63]); the bs4 attention arrives as new entry points on the existing h256 split-KV body —
  "One body serves every queries-per-KV-head ratio … compiles for gfx11-generic; **no retune**"
  [S65]. Distance answer for the Q3 question *policy vs hardware*: **policy/packaging for the MoE
  rows, and a small (page-parameter) instantiation for the attention** — both now closed upstream
  without touching a single instruction.
* Host side: 343 host bands resolving to nothing confirms at runtime there is no avx/ref trellis
  stand-in (R9's [S48][S59] greps; libgeneric has `embed_lookup_iqr` and `dequant_w4` but no
  `moe_gemm`/`gemm_nt_q` rows [S75]) — the trellis gap is device-only AND host-only-empty, which is
  why the phase-2 stop is fatal rather than a degraded-host boot.

### R10.4 Q4 — upstream intent + velocity (the answer is: same-day)

* **2.7.0 shipped mid-round**: commit `Radiance 2.7.0` created 2026-12-08T18:06:07+01:00 (=17:06:07Z);
  Docker Hub tag `stilldeadcode/radiance:2.7.0` pushed **18:01:29Z**, digest index
  `sha256:bb04d773ddae…`, 435.6 MB compressed [S62][S68] — i.e. ~56 min BEFORE the phase-2 receipt
  boot (18:02:22Z) and ~29 h after 2.6.0.
* **What it changed for us** (reads at `raw/tag/v2.7.0`): the IQR un-gate (R10.3), the full bs4
  attention row family incl. `attn_decode_ghq_h256_gqa8_bs4_i8` + i4r/i6r/gqa4/gqa12 companions, the
  `qsa_score` + `hc_*` libr3d device rows, `r3dh_logits_vocab.hip` + `logits_gemm_vocab_iqr`
  now unconditional, and an `r3dh_hc_layout.cpp` host layout [S63][S64][S65]. Image bundle list
  UNCHANGED (`gfx1201;gfx12-generic;gfx11-generic;gfx1151` [S69]) — the chip target `gfx1100` is
  still not bundled, but is now IRRELEVANT: the rows moved into the family build. libhalo stays
  `^gfx115` [S70]. This lands essentially every ask in `UPSTREAM-gfx1100-q435.md` (asks 2 and 3
  fully; ask 1 mooted by ask 2's shape; ask 4 partially — the README bundle line still doesn't
  spell out what gfx11-generic can now serve).
* **Issue #989 "Qwen4-35B IQ4R-V4 on 7900xtx"** (open, filed 16:22Z today): an independent RDNA3
  user built `docker/build.sh -t gfx1100` on a hand-merged tree (#934 + #866 + #869 + #870 + #860)
  and SERVES the official `qwen4-35b-a3b-iq4r-v4-df2`: load 25 s, **142.9 tok/s short / 95.9 tok/s
  at 8K**, needle found; 18.53 GiB weights + 3.19 GiB KV on-card; names our exact diagnosis —
  "a `gfx11-generic` build — stock or #934 — has **no IQR rows at all**. libr3d/CMakeLists.txt gates
  the IQR sources on the literal gfx1100 target, and the Docker default is gfx11-generic, so the
  shipped image cannot read any trellis weight" — and flags the hc_write_read/qsa_score extras;
  a second user (berturion) corroborates + asks for the published-image target-list flip [S67].
  #989's numbers price our re-boot expectation (the W7900 is ≥ the XTX on VRAM 48 vs 24 GiB, capped
  220 W vs 305 W — decode class ~90-140 tok/s per stream is the honest band [I]).
* Intent read: 2.4.0 already carried gfx1100-wide libhalo; the 2.5.0 scoping comment claimed
  libr3d "runs the local models … on gfx1100"; the Qwen4-on-RDNA3 gap drew a filed issue and a
  same-day release. **The fastest realistic path (image tag) is now open, not theoretical.** No
  roadmap statement was found (no 2.7.0 release-notes text exists in-tree; the tags+diff are the
  record [S62][S77]).

### R10.5 Q5 — the DIY build: still on the table, now unnecessary

Documented build: root `Dockerfile` (multi-stage: custom ffmpeg → **libLLVM rebuilt from ROCm at
the clang-reported commit for byte-reproducible device code** → build on `rocm/dev-ubuntu-24.04:
10.1.0-full` + g++-14 → host ctest gate → scratch runtime) with `ARG GPU_TARGETS="gfx1201;
gfx12-generic;gfx11-generic;gfx1151"` — a gfx1100-included build is ONE build-arg:
`docker buildx build --build-arg GPU_TARGETS="gfx1201;gfx12-generic;gfx11-generic;gfx1100;gfx1151"`
(2.6.0 byte) or `docker/build.sh -t gfx1100` on bare metal (#989's exact invocation). Cost/risk
[S76]: device TU = 2-3 GB RAM/job (the Dockerfile warns to lower `-j` on a serving host); two
toolchain stages before the engine compiles at all (hours on a first build, ccache mounts after);
ROCm userspace pinned 10.1.0-full and "must be supported by the host's amdgpu driver — move both
together" (the VM runs HIP 7.16.26385 with the current image, so same-base = no new driver leg
[M]); and at 2.6.0 the build ALONE was still not sufficient — the bs4 attention rows and the hc/
qsa_score device rows did not exist in libr3d at that tag, so a DIY 2.6.0+gfx1100 image would boot
the experts and still die on the phase-1 attn form (the 81st). **The safe ordering the brief asks
about resolves cleanly:** (1) q27 boot first — DONE, and it was informative in exactly the way Q1
predicted (proved the whole shared family on this card+image; it could never have tested the two
q435-only families); (2) NOT a DIY build — it is now dominated by (3) **the 2.7.0 published image
(one chart ledger byte pair + digest, D39-A precedent; then the owner's replicas byte)**. A custom
build is the fallback only if the lab must stay on 2.6.0 AND gains nothing from a bump — do not
spend it.

### R10.6 Contradictions and how to weigh them (round 10)

1. **R9's predicted phase-2 wording** ("not starting: the kernel libraries loaded have no kernel for
   the device band(s)…") vs the observed (`W declare: 192 device band(s) and 343 host band(s)
   resolved to nothing` + full per-tensor enumeration + `shape this kernel does not serve`). Weight:
   the boot wins — R9 predicted the band-hole fatal (bringup `:1917-1930`), but the weight-plane
   join refusal fires first (the q27-class path), so the band ERR never prints; the W banner is the
   collector, `--debug-graph` the full list. The prediction's SUBSTANCE (boot still dies; ≤5 % for
   any 2.6.0 byte set) is confirmed at both phases; its literal print expectation is corrected.
2. **"81 op forms" (phase 1) vs "192 device + 343 host bands" (phase 2)** — not a growth, two
   counters: op-FORMS (dedup by shape+weight) vs op-BANDS (forms × resolved band tables, split
   device/host domains). [A] 80 forms × 2 M-bands + the attention forms' bands is the right shape of
   arithmetic for 192; the banner does not itemize — family attribution stays source-side.
3. **Absence of attention lines in the phase-2 dump** read as "attention fixed" — REJECTED: weight
   planes are weight-backed; the attn op has no weight operand, so the dump structurally cannot name
   it (the brief's caveat, upheld). The 2.6.0 source read is the authority: page-4 attention is
   still unserved at 2.6.0; it is closed only at 2.7.0 [S51 reread vs S64].
4. **Round 9 "no gfx1100 chip target ⇒ IQR compiled out" vs 2.7.0 shipping with the SAME bundle
   list and IQR present** — no conflict: 2.7.0 moved the gate's CONTENT into the family build
   (the chip target became unnecessary). README:24's list is unchanged in both [S53][S69].
5. **Pack card "rdna4"-tagged / "RDNA4 kernel catalogue provides this combination" [S46][S49] vs
   today's RDNA3 serves** — the docs were describing the 2.6.0 catalogue truthfully; 2.7.0 extends
   the gfx11 catalogue without (yet) a doc sentence — the bundle-line/docs ask (#989 berturion's Q2,
   our ask 4) remains legitimately open for docs.

### R10.7 Implications for the plan (coord/owner-ready)

1. **The upstream ask file (`UPSTREAM-gfx1100-q435.md`) is superseded before filing** — asks 2 and 3
   are IN 2.7.0 as of 17:06Z today. Owner decision: file a THANK-YOU/closure comment on #989 (where
   the same receipts already live) instead of a new issue; optionally keep the docs half (ask 4:
   one line under README:24 saying what gfx11-generic 2.7+ serves). No phase-2 receipt paste needed
   — #989 already carries the RDNA3 class evidence.
2. **The q435 lane's next state changes from "parked, blocked on upstream" to "parked, unblocked by
   an image bump":** bump `charts/radiance/values.yaml` image ledger 2.6.0→2.7.0 (digest
   `sha256:bb04d773…` [S68]; a D39-A-shaped wave: ledger + any testlib pins + digest receipts),
   then the owner's two bytes (`replicas 0→1`) on the spec-3 template #188 shipped. Park law stays:
   the W7900 is single-card — q27 must re-park for q435 to boot (the 18:07 alternation already
   proved the hand-leg works both ways).
3. **Expectation on the re-boot (for the boot note):** past `declare:`, `speculation: 'dflash2' …`
   at block 4 (spec 3), QSA dense-exact ≤2051 tokens; decode in the ~90-140 tok/s band [I on S67];
   a NEW refusal class (anything not named in R10.2) would be the surprise worth filing — otherwise
   U-58 closes on the bump's receipt.
4. **Closures the coord can record (coord-owned wording):** Q1 verdict (a)+RECEIPTED (q27 live, this
   round); U-58 **ANSWERED — closed by upstream v2.7.0** (both gap families, source-proven at
   v2.7.0 bytes; boot receipt pending on the lane's own bump); the owner's bet adjudicated **RIGHT**
   with the mechanism correction in R10.0/2; the "self-truncates at 16" phrasing is now scoped to
   phase 1 only (R10.2).

### R10.8 Open questions (round 10)

* **U-59 [owner, now the one cheap leg] Bump the image ledger to 2.7.0 (fleet-wide wave per D39-A
  law) and re-boot q435 at spec 3 after re-parking q27.** Research recommends; the wave (chart +
  digest + any pins) is dev/test-owned, the scale the owner's. Expected outcome: serves.
* **U-58 CLOSED** by v2.7.0 source state [S62-S66]; re-opens only if the bump boot shows a new class.
* **U-51 unchanged** (small-bar, owner firmware) [M].
* (Residual, cheap-to-close-later) whether 2.7.0's `r3dh_moe_gemm_iqr` path hits the 35b's exact
  `N=1024 K=2048 n_expert=256 top_k=8` via the wide `cMoeGemmIqr` row — #989's successful boot of
  this file at tp1 makes it near-certain [S67]; the lane's own boot print closes it.

### R10.9 Sources (round 10; register extends [S60] from [S62] — [S61] was used in R9 prose for the file registered as [S40]; re-read files keep their numbers)

- [S62] https://codeberg.org/api/v1/repos/StillDeadcode/radiance/tags?limit=10 — head **`v2.7.0`**, then v2.6.0…v1.17.0.
- [S63] raw@v2.7.0 `libr3d/CMakeLists.txt` — IQR units + layouts + `r3dh_logits_vocab.hip` added UNconditionally (:220-225); `target_compile_definitions(libr3d PRIVATE R3D_DENSE_IQR R3D_EXPERT_IQR)` (:239); `IN_LIST` count = 0; comment :217-219 "On every gfx11 target the dense and routed IQR rows add their reversible host weight layouts".
- [S64] raw@v2.7.0 `libr3d/r3d_rows.cpp` (263,663 B vs 2.6.0's 217,538) — `block_size==4` constraint set (gqa 4/6/8/12 × {i8,bf16,i4r,i6r}); `attn_decode_ghq_h256_gqa8_bs4_i8` row on `attn_paged_gate_had_quant` (:2851-2856, entry `r3d_rad_attn_decode_ghq_h256_gqa8_bs4_i8`); `moe_gemm_iqr` :2206; new device rows `qsa_score_bf16` :2866, `hc_enter/hc_write/hc_project/hc_read/hc_read_e4m3/hc_write_read_e4m3` :3195-3241.
- [S65] raw `libr3d/r3d_attn_decode_h256.hip` both tags — 88,606 B (2.6.0) → 105,745 B (2.7.0); header "One body serves every queries-per-KV-head ratio; the entry points at the end instantiate it at gqa 6 (Qwen3.8-27B) … libr4d's split-KV decode on the gfx11 wave matrix, so it compiles for gfx11-generic; no retune"; 9 `gqa8_bs4` symbols at :1860-1898.
- [S66] `cmp` byte-comparisons, this session: `libr3d/r3dh_moe_gemm_iqr.hip`, `libr3d/r3dh_gemm_iqr.hip`, `libhalo/halo_attn_paged_h256_gqa8_bs4.hip` — IDENTICAL v2.6.0 vs v2.7.0.
- [S67] https://codeberg.org/api/v1/repos/StillDeadcode/radiance/issues/989 (+ comments) — "Qwen4-35B IQ4R-V4 on 7900xtx": 7900 XTX (`docker/build.sh -t gfx1100`, merged #934+#866+#869+#870+#860) serves the OFFICIAL `qwen4-35b-a3b-iq4r-v4-df2`: 25 s load, 142.9 tok/s short / 95.9 tok/s 8K, needle found, 18.53 GiB weights + 3.19 GiB KV on card; finding 1 = the gfx1100-literal CMake gate vs gfx11-generic Docker default; berturion comment (24 GB XTX deployment question, DOCKER.md RDNA3-claim citation). Created 17:22:34+01:00 (=16:22Z).
- [S68] https://hub.docker.com/v2/repositories/stilldeadcode/radiance/tags?name=2.7 — tag `2.7.0`, pushed `2026-12-08T18:01:29Z`, index digest `sha256:bb04d773ddae7dd2ad0f4d66b82f8140be32bc5331b3533747ad7cbcc28c4a14`, 435,640,826 B.
- [S69] raw@v2.7.0 `Dockerfile` (:188 `ARG GPU_TARGETS="gfx1201;gfx12-generic;gfx11-generic;gfx1151"` — unchanged) + `README.md` (:24 bundle sentence — unchanged).
- [S70] raw@v2.7.0 `libhalo/CMakeLists.txt` — still `rad_plugin_gpu_targets(HALO_GPU_TARGETS "^gfx115")` (:28); header repeats "RDNA 3 (gfx110x) is libr3d's: it carries libhalo's kernels and runs the local models end to end at libhalo's speed on gfx1100".
- [S71] raw@v2.6.0 kernel headers — `libr3d/r3dh_moe_gemm_iqr.hip` (genealogy libr4d→libhalo→gfx1151→r3dh; dot path no matrix instruction; LDS tile + eight WMMA steps; "about 300 vector instructions a unit and lane" decode cost; `wmma_i32_16x16x16_iu8_w32`) + `libhalo/halo_attn_paged_h256_gqa8_bs4.hip` (wrapper: `#define G8_BLOCK_SIZE 4`, `#include "halo_attn_paged_gqa8.hip"`; "Qwen4-35B-A3B's QSA layers at one or two ranks (16 query heads over 2)").
- [S72] raw@v2.6.0 `arch/rad_block_attn_gated_q.h` — `kv_block` doc (:55-66): "The KV page in tokens; 0 means RAD_KV_BLOCK (16). Qwen4-Exp's QSA selects 4-token blocks … rows must carry a matching C_EQ("block_size", …) or nothing resolves"; ghq op name selection on `q8_rot` (:640, :662); `RAD_INT("block_size", kv_block > 0 ? kv_block : 16)` (:509).
- [S73] raw@v2.6.0 `arch/qwen35_fp8/qwen35_fp8.cpp` — `kv_block = 4` only under `RAD_I4R/RAD_I6R` (:1222, :1460); i6r/i4r geometry check names libr4d's h256 gqa{6,12} bs4 rows (:507-520); zero `moe_gemm_q`/`qsa_*`/`hc_*` declarations (whole-file grep).
- [S74] raw@v2.6.0 `libr3d/r3d_i8_gemm_rows.h` — IQ8R rows `gemm_nt_q_iq8r_halo_m16/_tiled` + `gemm_nt_q_i8a8` + native/halo_i8a8 rows: dtype `i8a8 i8a8h`, unconditional (referenced from kKernels outside any #ifdef; units `r3dh_gemm_i8a8`/`r3d_gemm_i8a8` in R3D_UNITS base list).
- [S75] raw@v2.6.0 `libgeneric/CMakeLists.txt` ("hardware-neutral … gfx9/gfx11/gfx12 … `^gfx`", ranked after the chip lib) + `gen_rows.cpp` (126 KB; `qsa_block_key_bf16`, `qsa_select_i32`, `qsa_work_bf16/_f32`, `qsa_tail_store_bf16/_f32`, `dflash_conv/select/tree/markov_*`, `embed_lookup_iqr`, `embed_lookup_q_bf16`, router family, ple_* , kv_store_i8 — and ZERO `attn_paged*`/`moe_gemm*`/`gemm_nt_q`/`hc_*`/`qsa_score` rows).
- [S76] raw@v2.6.0 root `Dockerfile` + `build.sh` + `CMakeLists.txt:28-77` + `cmake/RadAddPlugin.cmake` — DIY build process, GPU_TARGETS build-arg, ROCm 10.1.0-full pin + host-driver law, libLLVM-rebuild reproducibility stage, "A device-kernel translation unit takes 2-3 GB of RAM under hipcc", `-v /my/plugins:/plugins -e RADIANCE_HOME=` mount note; targets-selection defaults when no card is enumerated.
- [S77] raw@v2.6.0 `libr3d/r3d_rows.cpp` re-read FULLY + `libhalo/halo_rows.cpp` re-read — 2.6.0 attention constraints ALL pin `block_size 16` (:1041-1126); 8 `#ifdef` regions (:49/774/880/1307/1557/1648/1967 — the dense+expert IQR line sets); `libhalo` bs4 row inventory (:3229-3443); `rad_plugin_open` decline rationale + KFD topology test (:4726-4750); 2.4.0 changelog "libhalo extended to the whole gfx11 family (RDNA 3 / 3.5 including gfx1100)" via the commits?sha=main fetch this round (head commit `Radiance 2.7.0` 18:06:07+01:00; full 2.5.0/2.4.0 messages) [commits API worked; HTML commits route threw the cookie challenge once].
- [S78] https://codeberg.org/api/v1/repos/StillDeadcode/radiance/issues?state=open&limit=50 — route WORKS; adjacent open items incl. #987 "libr3d: moe_gemm_i8a8 takes a_group 256 (IQ8R's activation)", #990 idle-VRAM, #966 RDNA2 ask.
- Repo/[M] this session: `EXPLORE.md:3568-3709` (phase-1 + re-capture), **`EXPLORE.md:3711-3865` (the spec-3 phase-2 receipt — cited block throughout)**, `UPSTREAM-gfx1100-q435.md` (ask superseded per R10.7/1), and a live `pods_list_in_namespace` read (~18:2xZ): `gpu-radiance-q27-596d57cd58-8vbzc` **Running 1/1, 0 restarts, age 15m** (+ lc Running; q435 absent/parked).

### R10.10 Confidence per finding (peer review)

| Finding | Class | Conf. | Weakest point / what raises it |
|---|---|---:|---|
| 27b premise (a): no secret gap; every 27b family unconditional on gfx1100 | SOURCED ([S52][S65][S71-S74]) + BOOT RECEIPT ([M]) | 10/10 | Live pod + engine's own "gqa 6 (Qwen3.8-27B)" header; two prior deaths were the other pack's class. |
| 2.6.0 hard gap set = exactly trellis `moe_gemm_q` (80 forms) + ghq h256 gqa8 bs4 (1 form); hc/qsa_score host-only; QSA-core/drafter/PLE/router served | SOURCED (whole-file row reads) + BOOT (both phases) | 10/10 | Enumeration completeness (all tensors printed, zero non-expert lines) + the 81-count arithmetic; attn family's proof stays source-side by its nature (R10.6/3). |
| Distance = one build flag (MoE rows) / small page-parameter instantiation (attn), NOT ISA | SOURCED ([S52:1-7][S63][S65][S66]) | 10/10 | Byte-identical kernel bodies 2.6.0→2.7.0 while the gate vanished is the proof; instructions named. |
| v2.7.0 closes both families for the published gfx11-generic image | SOURCED ([S62-S70]) + third-party boot of THIS file on gfx1100-class hardware ([S67]) | 9/10 | Not yet booted on THIS W7900 by us; #989 booted the exact file on a 7900 XTX with the same row set. Our bump-boot closes it. |
| The bet ("not much") adjudicated RIGHT, with the 2.6.0-absolute-gap correction | [I] on R9 + this round's receipts | 9/10 | The bet was unverifiable at authoring time (2.6.0 gap was absolute); it is right as of the 2.7.0 byte — the paragraph states both readings so no decision rode on luck. |
| Re-boot expectation ~90-140 tok/s decode band | [I] on [S67] (XTX 305 W) | 6/10 | Different card/cap (W7900 220 W owner cap, 48 GiB); lane's own boot is the receipt. |
| DIY 2.6.0+gfx1100 build would NOT suffice (no bs4/hc rows at that tag) | SOURCED ([S51 reread] — rows ABSENT-IN-SOURCE at 2.6.0) | 9/10 | #989 needed the five-PR merge stack, corroborating exactly this. |
| Ask-file supersession + U-58 closure wording | SOURCED ([S63-S69]) | 9/10 | Owner still decides whether/where to say thanks on #989; docs ask 4 stays partially open. |

## ROUND 11 (2026-12-08): q435 fast-death on 2.7.0 — candidate causes pre-derived

Round 11 of this run (`agent-research`, 2026-12-08). Brief: q435 now **boots on the new image
`radiance:2.7.0` and dies within ~1 s** (exit Error, 8 restarts, CrashLoopBackOff). Pre-derive the
candidate causes **from source** so the coord acts the instant the owner's log lands. The exact log is
fetched separately; nothing here reads it. Context that gates the reasoning: the long-context lane
booted 2.7.0 CLEAN on the same FORM globals, so the image, shared globals and dense-family paths are
fine and the cause is q435-SPECIFIC; ROUND 10 established 2.7.0 closes the kernel gap and upstream
#989 booted this exact file on a 7900 XTX, so "the gap" is not the default theory — the brief asked to
suspect a 2.7.0 **config-interface** change.

**Method note.** Engine facts read **today** by `curl` of `…/raw/tag/v2.6.0/<path>` and
`…/raw/tag/v2.7.0/<path>` **into local files and byte-diffed with `diff`/`cmp`** (the routes proven in
rounds 8-10; **no 429 this round — every fetch returned 200**), plus the `contents`/`commits`/`issues`
APIs and the full #989 body+comment re-read. Repo bytes read from this worktree at `file:line` and the
git ledger from `git merge-base`/`git log`. Classes continue: **[S79…]** SOURCED (register resumes
after [S78]), **[R path:line]** REPO file fact, **[M]** measured receipts (rounds 1-10 + the §D40
phase-1/phase-2 verbatim blocks), **[A]** arithmetic, **[I]** inference.

### R11.0 TL;DR (round 11) — the ranked verdict, verbatim

1. **The strongest prior (Q2: 2.7.0 rejects spec depth 3) is REFUTED at source, and the ONLY
   q435-specific <1 s fast-kill left once the gap is closed is the DFlash2 block arithmetic — which
   fires iff the byte is still `2`.** The 2.7.0 DFlash2 guard (`arch/qwen4exp_fp8/qwen4exp_fp8.cpp:415-429`)
   is **byte-identical** to 2.6.0's `:417-431` [S79][S80]: only `block < 2 || (block & (block-1))`
   returns `RAD_E_UNSUPPORTED`; a trained-block mismatch (`trained != dc.block`) is a non-fatal
   `rad_note`. So **depth 3 (block 4) is legal on 2.7.0** and does not stop the boot; the
   "must equal trained-1 = 7 / auto-adapt" theory is **false**. #989's depth-7 line is davetha's
   drafter observation, not a requirement. **The fatal byte is `2` (block 3)** — and **this branch
   still ships it**: `services/gpu/prod/values.yaml:4238 value: "2"`, `replicas: 1` at `:4128`,
   `radiance_testlib.py:1277 Q435_NUM_SPECULATIVE_TOKENS = "2"`, and **PR#188 (merge `4de54e3f5`, the
   spec-3 + park byte D42 ruled) is NOT an ancestor of HEAD `5b764fed2`** (`git merge-base
   --is-ancestor` = NO) [R]. **If the tree that synced to 2.7.0 carries this lane subtree, the ~1 s
   deterministic death is the SAME phase-1 DFlash2 arithmetic refusal on the new image — an image bump
   does not fix an illegal byte.** This is candidate #1 and it is not a 2.7.0 change at all.
2. **Every OTHER config-interface candidate the brief asked about is ruled out for q435's composed
   flags.** `core/config.cpp` 2.6.0→2.7.0 adds exactly three new options — `--reasoning-effort-budgets`
   (opt_custom), `--draft-depth-lawless` (opt_int_z, default 0 = off) and `--control-vector-file`
   (opt_str, default `discovery`) — **none composed by the serve FORM**; the names, macros, types and
   numeric bounds of all ten options q435 actually renders (`tp, max-model-len, max-num-seqs,
   kv-cache-dtype, prefix-cache-mib, prefix-cache-ttl, ngram-placement, num-speculative-tokens,
   checkpoint-interval, mm-max-patches`) are **byte-identical across the tags** [S81]. No rename, no
   removal, no retyping, no newly-REQUIRED companion, no tightened range. The two new *cross-option*
   refusals (`--control-vector-file` with `--control-vector disabled`, and `--draft-verify` requires
   `--draft-coupling`) fire only on options the FORM never sets [S81]. **So there is no 2.7.0
   arg-rejection that would print "unrecognized option" or "requires X" for q435.**
3. **Pack/format-version bump (Q4) is ruled out by the byte-diff; `RAD_ABI_VERSION 48→49` is NOT it.**
   `core/format/radfile.cpp` is **byte-identical** 2.6.0 vs 2.7.0 (`cmp` clean) [S84]; the reader gate is
   `hdr_->version != RAD_FORMAT_VER` against the `.rad` header `version` field, and that constant is
   unchanged, so the pack opens exactly as the phase-2 receipt already proved it does. `abi/rad_abi.h`
   `RAD_ABI_VERSION` moved 48→49 [S85] but that is the **engine↔plugin ABI** (both baked into the one
   image and self-consistent), not the container format. #989 opening the same official `…-df2` file
   corroborates. **No `rad-convert` re-run is needed.**
4. **The new 2.7.0 startup machinery (plugin-options resolver, checkpoint-dtype, sparse-prefill
   `gather_rows` op, drafter-coupling, vision-tower sizing) is present but INERT for q435's profile,
   and cannot fast-kill it** (Q3/Q5, detail in R11.2/R11.4). The `resolve_plugin_options` block refuses
   only options the operator **sets** — q435's FORM composes zero plugin-options, so it returns OK and
   prints `plugin options:` lines [S82][S83]. The new `gather_rows` device op resolves on gfx1100 via
   `libgeneric` `gather_rows_bf16` (`^gfx`, loaded) [S86][S87]. No `RADIANCE_*` env was renamed or
   flipped; the only new arch `getenv` is `RADIANCE_CALIB_DIR` (additive, default off) [S79].
5. **The kernel-scope class can only SHRINK, and on the published image both former stoppers are now
   served** — so a 2.7.0 boot at spec 3 SHOULD get PAST `declare` into load. `moe_gemm_iqr`
   (`cMoeGemmIqr`: `i8a8h`, group 128, a_group 128-256, N%16, K%128, n_expert≤512) serves q435's exact
   `N=1024/2048 K=2048/512 n_expert=256 top_k=8 a_group=128`, and `libr3d/CMakeLists.txt:220-239` now
   adds the IQR `.hip` sources and `R3D_EXPERT_IQR` **unconditionally** (the `gfx1100 IN_LIST` gate is
   gone) [S88]. `attn_decode_ghq_h256_gqa8_bs4_i8` (`cAttnDecodeGqH256G8Bs4I8`: window 0 / head_dim 256
   / gqa 8 / block_size 4 / causal≥0 / q_len≤8 / bf16 / i8 / group 128 / sigmoid) matches q435's
   refused 81st form **key-for-key** [S89]. A row table can fill a band, never re-open one (a hole needs
   zero rows device AND host). **Therefore: if the log shows the phase-2 MoE banner again, the running
   container is NOT actually 2.7.0** (stale tag/digest) — that is candidate #2, an image-identity
   problem, not a values.yaml change.
6. **Net ranked action (top-3)**:
   **(1)** confirm the booting Deployment's `--num-speculative-tokens` and `image` from the log's
   `STARTUP REPORT`/`CONFIGURATION` block; if `2` → land the #188 spec-3 byte on the syncing branch
   (one-byte, values.yaml + testlib); **(2)** if `3` but the MoE `…trellis… resolved to nothing` banner
   still prints → the image did not actually move to the 2.7.0 digest `sha256:bb04d773…` — reconcile the
   deployment image, not the env; **(3)** if spec 3 AND image 2.7.0 AND it still dies <1 s on a string
   NOT in this round's LOG-SHAPES key → genuinely-new class, paste it and re-open research.

### R11.1 The four q435-only paths, and which are closed on 2.7.0 (why lc-clean proves little)

lc is a **dense `qwen35_fp8` pack**: `kv-cache-dtype i4r`, `tp 2`, `rope-scaling yarn:2`,
`placement expert_tiered`, `ngram-placement ram`, `host-pool-mib 24576`, `prefix-cache-mib 30720`,
`max-num-batched-tokens 2048`, `checkpoint-interval 4096` [R services/gpu/prod/values.yaml:3823-4003]
— a *different arch and a different value set* from q435 (`i8`, `tp 1`, `disk`, no placement/host-pool/
batched/checkpoint) [R :4175-4238]. lc booting clean at 2.7.0 therefore validates only: the image pulls
and runs, the `server:` scope + `tp/max-model-len/kv-cache-dtype` render parses, and the dense row set
resolves. It exercises **none** of the four q435-only families. Those four, and their 2.7.0 state:

| q435-only path | 2.6.0 state (receipted) | 2.7.0 source state | verdict for a <1 s death |
|---|---|---|---|
| **DFlash2 block arithmetic** (`declare_dflash2`, arch `:415-429`) | fatal at spec 2 (block 3) — the phase-1 stop | **byte-identical guard**; spec 3→block 4 legal, trained-block is a note | **the only q435-specific <1 s killer left** — fires iff byte = `2` [S79][S80] |
| **MoE trellis `moe_gemm_q i8a8h`** (80/81 forms) | hole — row compiled out (gfx1100 gate off) | row **served** (`cMoeGemmIqr`), `.hip` + `R3D_EXPERT_IQR` compiled **unconditionally** on gfx11-generic | CLOSED [S88] — a <1 s phase-2 print here ⇒ wrong image |
| **QSA bs4 gated attention** (the 81st form) | hole — every libr3d attn pinned bs16 | `attn_decode_ghq_h256_gqa8_bs4_i8` shipped, constraints match exactly | CLOSED [S89] |
| **QSA indexer / drafter / PLE / router** | served (libgeneric `^gfx`, host) | unchanged, served | never was the killer |

### R11.2 Q3 — new 2.7.0 startup validation, and why none fast-kills q435 (source, item by item)

The 2.7.0 `core/engine_bringup.cpp` grew 240 diff lines and the arch 183; every new guard was checked
against q435's FORM profile (`tp 1`, no `--calib-dir`, no control vector, no media, no
`--draft-coupling`, `checkpoint-interval` unset→default):

* **`resolve_plugin_options`** (new bringup `:1120-1145`; `core/plugin/options.cpp`) — walks
  `cfg_.plugin_options` (operator-set only) against the plugins' declared schema and returns
  `RAD_E_INVAL` for an unknown plugin/option/bad value [S82]. **q435's FORM composes no
  `plugin-options` block, so the settings map is empty → the loop body never runs → RAD_OK.** Inert.
* **`--draft-coupling` guards** (arch `:516`, `:1909`, `RAD_MTP_COUPLE_MAX_ROUNDS`) — enter only under
  `ctx->draft_coupling`; the FORM never sets it, so `drf.kind = RAD_DRAFT_BLOCK` declares normally and
  the depth check is skipped [S79]. (This is the one place a spec depth *could* become fatal — but only
  with coupling ON, which the lane does not use.)
* **new `gather_rows` op** (`hc_out_gather` / `op_gather_h`, arch `:1758-1805`, declared when
  `!m.has_tail_tap`) — resolves on gfx1100: `libgeneric` `gather_rows_bf16` (`cAttnUmt5`/`cGenRows8`,
  dtype bf16, `^gfx`, loaded on this card per `--kernels`) and libr3d `gather_rows_bf16` and libavx host
  all carry it [S86][S87]. **Not a new hole.**
* **`--checkpoint-dtype` + `ck_layer_bytes_per_state`** (bringup `:5854-5876`, `:6018-6029`) — a new KV
  slot **sizing** term, not a declare guard; q435 does not author `checkpoint-interval`, so it runs the
  default path [S83].
* **vision-tower `enc_merge`** (arch `:2568`) — the FORM requests no media, so `VisionTower::present`
  is false and nothing declares (R10.2 unchanged).
* **image-filter `max_tok/max_seqs` override** (bringup `:1470-1486`) — `pb.gen_filter` is false for a
  language pack; skipped.

### R11.3 Q4/Q5 — format version and env/default flips (both negative)

* **Q4:** `radfile.cpp` byte-identical across the tags; `.rad` `version != RAD_FORMAT_VER` → `RAD_ERR …
  -- convert it again with rad-convert`, `RAD_E_FORMAT`, fires at **file open, before `I model:`**
  [S84]. Since the constant is unchanged and the 2.6.0 phase-2 receipt proved the pack opens, the pack
  is fine; `RAD_ABI_VERSION 48→49` [S85] is image-internal.
* **Q5:** no `RADIANCE_*` rename; the arch env census 2.6.0 `{RADIANCE_CALIB_LAYERS, RADIANCE_DF2_REPL,
  RADIANCE_HC_WRITE_READ}` → 2.7.0 adds `RADIANCE_CALIB_DIR` only (additive, calib-mode, default off)
  [S79]. `ngram-placement` / `checkpoint` / `draft-depth-lawless` defaults unchanged (`draft-depth-lawless`
  is the only new numeric default and it is `0`, off). **No flipped default bites MoE/QSA.**

### R11.4 Contradictions and how to weigh them (round 11)

1. **Brief's "suspect a 2.7.0 config-interface change" vs this round's "no such change touches q435".**
   Weight: the diff wins. 2.7.0's config/arg surface is stable for every flag q435 sets; the only
   q435-specific <1 s source path is the DFlash2 block guard, which 2.6.0 already had and which is fatal
   **only at the illegal byte `2`**. The most probable reading is therefore *byte/state*, not *interface*.
2. **ROUND 10 "2.7.0 is the fix, U-58 closed, expected to boot" vs a live <1 s death.** Weight: both
   stand — R10 closed the **kernel-scope** class (true, re-confirmed on the published gfx11-generic
   source here [S88][S89]); a <1 s crash is a *different, earlier* class that R10 did not cover (R10
   assumed spec 3, and the branch still ships spec 2 [R]).
3. **#989 depth 7 vs legal 3.** Not a conflict: 7 is davetha's drafter's chosen depth; legality is the
   power-of-two rule only. And #989 ran a **DIY `-t gfx1100` build on a hand-merged 5-PR tree, NOT the
   published image** (berturion's unanswered Q2 asks exactly whether the *stock* image serves trellis on
   RDNA3) [S90] — so #989 does not prove the published image's digest matches the 2.7.0 source we read.
   That residual is why candidate #2 (image identity) is kept live.

### R11.5 Implications for the coord/owner (byte-level, log-first)

1. **One log line decides everything: read the 2.7.0 pod's `STARTUP REPORT` / `CONFIGURATION` block.**
   `--num-speculative-tokens N` and the report header `radiance X.Y.Z` tell you, together, which branch
   the death is on:
   * `N = 2` → DFlash2 arithmetic refusal (candidate #1). Fix = the #188 byte pair **on the branch that
     syncs** — `services/gpu/prod/values.yaml:4238 "2"→"3"` and
     `charts/radiance/tests/radiance_testlib.py:1277 "2"→"3"`; not on HEAD `5b764fed2` yet [R].
   * `N = 3` + a `device band(s) … resolved to nothing` / `…trellis… no op reads it` line → the running
     image is not the 2.7.0 digest (candidate #2). Fix = reconcile the Deployment image tag/digest to
     `sha256:bb04d773…` [R10 S68]; **not** a q435 env edit.
   * `N = 3` + image `2.7.0` + a **new** refusal string → candidate #3, genuinely new class; re-open
     research with the paste.
2. **Do NOT pre-emptively change any OTHER q435 value.** ctx 1048576, kv i8, i8-at-1M, prefix-cache
   16384/ttl 0, ngram disk are **not** implicated by any 2.7.0 source change (R11.2/R11.3); changing them
   on a fast-death that is actually spec-2 or wrong-image would only add noise and cost a re-sync.
3. **The one-byte fix is spec depth, and the correct value is `3`** (block 4, a power of two; `2` is
   block 3, illegal; `7`/block 8 is legal but the pack card declines it for the 256E fan-out —
   unchanged from R9/D42). The brief's "one-byte fix if 2.7.0 requires 7" is **not** the shape: 2.7.0
   requires a power-of-two block, and 3 satisfies it.

### R11.6 LOG SHAPES TO MATCH (verbatim first-lines, for the owner's paste)

* **A — DFlash2 block arithmetic (spec 2 / block 3) — candidate #1, <1 s, `unsupported`:**
  ```
  radiance: DFlash2's convolution masks the block position with block_size - 1, so the query block has
  to be a power of two. This serve asks for 2 draft tokens, which makes it 3; the checkpoint was trained
  at 8 (7 draft tokens).
  radiance: declare: unsupported, from qwen4exp_fp8.cpp:<NNNN>
  E qwen4exp_fp8: rad_arch_declare returned unsupported
  …
  E startup stopped: unsupported (the reason is said above the startup report)
  ```
  NOTE: the `qwen4exp_fp8.cpp:<NNNN>` line number DIFFERS on 2.7.0 (the file grew ~94 lines) — match on
  the **sentence**, not the digit. The STARTUP REPORT will read `radiance 2.7.0` and
  `--num-speculative-tokens 2`. [M phase-1 shape; [S79]]
* **B — kernel gap still open (wrong/old image) — <1 s, `shape this kernel does not serve`:**
  ```
  W declare: 192 device band(s) and 343 host band(s) resolved to nothing; run with --debug-graph …
  E     'blk.0.ffn_gate_up_exps.0.weight' takes 3 planes … trellis:codes=u4[1x1],… and no op reads it
  E startup stopped: shape this kernel does not serve
  ```
  Report reads `radiance 2.6.0` (or a pre-fix 2.7.0 without the un-gate) → image-identity problem. [M
  phase-2 shape; [S88]]
* **C — pack/format (RULED OUT by byte-diff, listed only to recognise-and-dismiss):**
  ```
  E <model path>: .rad version N, and this build reads only M, which holds encodings rather than
    kernel layouts -- convert it again with rad-convert
  ```
  Fires at file open, **before** `I model:`. Should NOT appear; if it does, the source read is wrong and
  research re-opens. [S84]
* **D — arg/config rejection (RULED OUT for the composed set, to recognise-and-dismiss):** a line like
  `radiance: unknown option '<flag>'` or `…: <flag> is not an option of plugin …` or `--X requires --Y`.
  None can come from the ten flags the FORM composes on 2.7.0 [S81][S82].
* **The success shape (what 2.7.0 + spec 3 SHOULD print, to confirm a boot):**
  `radiance 2.7.0` report, `QSA: sparse past 2051 tokens …`, `speculation: 'dflash2' …` at block 4,
  then the kv-tiers/card-memory plan lines and a served `/health` — none of which the two 2.6.0 deaths
  ever reached. [R10.7]

### R11.7 What the source CANNOT settle (must wait for the owner's log)

1. **Which spec byte the booting Deployment actually runs.** This branch ships `2`; the branch the
   owner synced to 2.7.0 may or may not have taken #188's `3`. Only the log's `CONFIGURATION` line (or a
   Deployment read) decides candidate #1 vs #2/#3.
2. **Whether the running container is the 2.7.0 digest.** Source proves 2.7.0 *closes* both kernel
   families, but cannot see the pod's actual image/digest. #989's DIY `-t gfx1100` tree is not the stock
   image, so a stale pull would masquerade as "2.7.0 didn't help". The `radiance X.Y.Z` report line closes
   it.
3. **Any genuinely-new 2.7.0 refusal class.** The 660 KB of new/changed bringup+arch rows were diffed at
   the guard level and none fires on q435's profile, but that is absence-of-evidence over a large diff,
   not a line-by-line proof against every runtime path. A <1 s crash at spec 3 on a verified 2.7.0 image
   with a string outside R11.6's key A/C/D is exactly the new class to paste back.

### R11.8 Sources (round 11; register resumes after [S78])

- [S79] raw@v2.7.0 `arch/qwen4exp_fp8/qwen4exp_fp8.cpp` — 2,604 lines (156,850 B). `:399` `dc.block =
  ctx->max_spec + 1`; `:415-429` the DFlash2 power-of-two guard + `RAD_E_UNSUPPORTED` + the trained-block
  `rad_note` (non-fatal); `:409-414` selector-geometry guard (unchanged); `:516`/`:1909`
  `--draft-coupling` `RAD_MTP_COUPLE_MAX_ROUNDS` guards (coupling-only); `:1758-1805` new `gather_rows`
  sparse-prefill op; `:2568` vision `enc_merge`; env census adds `RADIANCE_CALIB_DIR`. 183-line diff vs
  2.6.0 (drafter_geom TP-replication refactor, calib-ctx, cvec-cast row-gates, sparse-tail mixer, vision).
- [S80] raw@v2.6.0 `arch/qwen4exp_fp8/qwen4exp_fp8.cpp` — 2,510 lines. `:417-431` block guard region —
  **`diff` shows the trained/block region byte-identical to v2.7.0 `:415-429`.**
- [S81] raw@v2.6.0 & v2.7.0 `core/config.cpp` (125,906 B → 130,440 B) — full `diff` = 103 lines: new
  `parse_reasoning_effort_budgets` + `opt_custom("--reasoning-effort-budgets")`,
  `opt_int_z("--draft-depth-lawless", 0, RAD_MTP_COUPLE_MAX_ROUNDS, "off")`,
  `opt_str("--control-vector-file")`, `--allow-open-loopback` text, `--control-vector-file`×disabled
  refusal. `comm -13`/`comm -23` over all `opt_*("--name")`: **zero renames/removals**; every q435 flag's
  macro+bounds identical (`max-num-seqs` 1..INT64_MAX, `max-model-len` 0..INT64_MAX,
  `num-speculative-tokens` auto 0..INT32_MAX, `prefix-cache-mib`/`ttl` 0..INT32_MAX,
  `checkpoint-interval` 0..INT64_MAX).
- [S82] raw@v2.7.0 `core/plugin/options.cpp` + `contents/core/plugin` — `resolve_plugin_options`
  `:180-252`: refuses unknown plugin (`:197`)/unknown option (`:211`)/bad value (`:220`) **only for
  operator-set keys**; empty settings → OK.
- [S83] raw@v2.6.0 & v2.7.0 `core/engine_bringup.cpp` (393,543 → 400,617 B) — 240-line diff: new
  plugin-options block `:1120-1145`; `--control-vector-file` + CAST/token-gate refusals
  (`:1262`, `:1860`); sidecar `added_entries`; image-filter `max_tok/max_seqs` override `:1470-1486`;
  `checkpoint-dtype`/`ck_layer_bytes_per_state` sizing `:5854`, `:6018-6029`; kv_ceiling `fixed_up`; D2D
  bandwidth `kTimed` loop; mover stream rebind. No new declare-time refusal on q435's profile.
- [S84] raw@v2.6.0 & v2.7.0 `core/format/radfile.cpp` — **`cmp` IDENTICAL (68,620 B)**. Version gate
  `:207-216` (`magic != RAD_MAGIC` → `not a .rad container`; `version != RAD_FORMAT_VER` → `…convert it
  again with rad-convert`, `RAD_E_FORMAT`).
- [S85] raw@v2.6.0 & v2.7.0 `abi/rad_abi.h` — `RAD_ABI_VERSION` 48 → 49 (engine↔plugin ABI).
- [S86] raw@v2.7.0 `libgeneric/gen_rows.cpp` (126,364 B) — `gather_rows_bf16` `:1559` + `:2151`,
  constraints `cAttnUmt5` `:123` (`bf16`) and `cGenRows8` `:150` (`bf16`, n%8); still zero
  `attn_paged*`/`moe_gemm*`/`gemm_nt_q`/`hc_*`/`qsa_score` device rows (matches R10 [S75]).
- [S87] raw@v2.7.0 `libr3d/r3d_rows.cpp` (263,663 B) — `gather_rows_bf16` `:3497`.
- [S88] raw@v2.7.0 `libr3d/r3d_rows.cpp` + `libr3d/CMakeLists.txt` — `cMoeGemmIqr` `:889-892` (`i8a8h`,
  group 128, a_group 128-256, N%16, K%128, n_expert≤512); `moe_gemm_iqr` row `:2202` inside `#ifdef
  R3D_EXPERT_IQR` (`:2202-2211`); CMake adds `r3d_gemm_iqr.hip`/`r3dh_moe_iqr.hip`/`r3dh_moe_gemm_iqr.hip`
  `:220-223` and `target_compile_definitions(libr3d PRIVATE R3D_DENSE_IQR R3D_EXPERT_IQR)` `:239`
  **unconditionally** (no `IN_LIST gfx1100`); `r3d_attn_decode_h256|` in the family target list `:87`.
- [S89] raw@v2.7.0 `libr3d/r3d_rows.cpp` — `attn_decode_ghq_h256_gqa8_bs4_i8` row `:2851` on
  `attn_paged_gate_had_quant`; constraints `cAttnDecodeGqH256G8Bs4I8` `:1298-1302` (`window 0`,
  `head_dim 256`, `gqa 8`, `block_size 4`, `causal≥0`, `q_len≤8`, `q_dtype bf16`, `kv_dtype i8`,
  `group 128`, `act sigmoid`) — the refused form exactly. Family inventory: 2.7.0 ships 14
  `attn_paged_gate_had_quant` rows (2.6.0: only gqa6_i8 + gqa8_i8); `qsa_score_bf16` `:2866`; `hc_*`
  device rows `:3195-3241`.
- [S90] Codeberg issues API — `/issues/989` body + `/issues/989/comments` (re-read). Official
  `qwen4-35b-a3b-iq4r-v4-df2` line: load 25 s, 142.9/95.9 tok/s, 18.53 GiB + 3.19 GiB KV; "DFlash2
  drafter (davetha's): **depth 7**"; build `docker/build.sh -t gfx1100 -j 8` on hand-merged
  #934+#866+#869+#870+#860 (NOT the published image). berturion comment 18:26Z asks whether a stock
  `docker pull` serves trellis on RDNA3 (unanswered).
- Repo [R], read this session: `services/gpu/prod/values.yaml` q435 subtree env `:4175-4238` (i8 / tp 1
  / ctx 1048576 / ngram disk / prefix 16384 / ttl 0 / **`RADIANCE_NUM_SPECULATIVE_TOKENS "2"` at
  :4237-4238**), `replicas: 1` `:4128`; lc subtree env `:3823-4003` (i4r / tp 2 / yarn:2 /
  expert_tiered / ram / host-pool 24576 / prefix 30720 / batched 2048 / checkpoint 4096); q27 lane anchor
  `:2017`. `charts/radiance/values.yaml` serve FORM: REQUIRED guards model/id/tp/ctx/kv `:242-246`,
  OPTIONAL arms `:288-337` (tp-wire, host-pool-mib, kv-resident, prefix-cache-mib/-ttl, placement,
  ngram-placement, num-speculative-tokens, max-num-batched-tokens, checkpoint-interval, rope-scaling) +
  memory block `:334-337`, printf spine `:356-368` (server: port 8000/host `::`; models/<id>:
  model/tp/max-model-len/max-num-seqs `${:-8}`/kv-cache-dtype). `charts/radiance/tests/radiance_testlib.py`
  `:1277 Q435_NUM_SPECULATIVE_TOKENS = "2"`, `:1286 Q435_REPLICAS = 1`, `:1326` composed-vector entry.
  **Git:** branch `cf-161-chore-update-radiance-1`, HEAD `5b764fed2`; `git merge-base --is-ancestor
  4de54e3f5 HEAD` → **NO** (PR#188 spec-3+park is not in this branch); `--num-speculative-tokens`-line
  history shows the lane added at `5b764fed2`.
- [M] this ticket's `EXPLORE.md §D40` phase-1 (`:3596-3626`, spec 2, `unsupported`, 81 forms incl.
  `attn_paged_gate_had_quant … block_size=4 → have 4`) and phase-2 (`:3749-3813`, spec 3, `shape this
  kernel does not serve`, `radiance 2.6.0`) verbatim blocks — the shapes the LOG-SHAPES key matches
  against.

### R11.9 Confidence per finding (peer review)

| Finding | Class | Conf. | Weakest point / what raises it |
|---|---|---:|---|
| 2.7.0 does NOT reject spec 3; the DFlash2 block guard is byte-identical & fatal only at block 3 (spec 2) | SOURCED (byte `diff` of the guard region) [S79][S80] | 10/10 | Read verbatim at both tags; `rad_note` vs `RAD_E_UNSUPPORTED` distinction is explicit in the source. |
| No 2.7.0 config-interface change rejects q435's composed flags (no rename/remove/retype/retighten/newly-required) | SOURCED (full `diff` of config.cpp option registrations) [S81][S82] | 10/10 | `comm` over every `opt_*("--name")` = zero delta; the three new options are none-in-FORM; the plugin-options resolver refuses only operator-set keys. |
| Pack-format theory (Q4) ruled out; `RAD_ABI_VERSION` is not the `.rad` version | SOURCED (`cmp` byte-identical radfile.cpp; version gate reads `RAD_FORMAT_VER`) [S84][S85] | 9/10 | `RAD_FORMAT_VER` literal not isolated as a `#define` (not needed — the whole reader file is byte-identical, so its value cannot have changed); #989 opening the same file corroborates. |
| New 2.7.0 startup surfaces (plugin-options / checkpoint-dtype / gather_rows / coupling / vision) are inert on q435's profile | SOURCED (guard-level diff of bringup + arch + libgeneric rows) [S82][S83][S86][S87][S89] | 8/10 | Diffed the guard conditions, not every downstream use; residual = a runtime path inside 660 KB of changed code that fires only at q435's exact values. Raised by the owner's log. |
| The kernel-scope class can only shrink; both former stoppers served on gfx11-generic 2.7.0 | SOURCED (`cMoeGemmIqr`/`cAttnDecodeGqH256G8Bs4I8` constraints vs the refused forms; CMake un-gate) [S88][S89] | 9/10 | Source-level only — does not prove the *pulled* digest carries it (#989 was a DIY -t gfx1100 tree, berturion's Q2 open). The pod's `radiance X.Y.Z` line closes it. |
| This branch still ships spec `2` + replicas 1; PR#188 not an ancestor of HEAD | REPO + git ([R], `merge-base` NO) | 10/10 | Direct file read + git query. Does NOT prove what the *synced* cluster ran — that is the owner's Deployment/log (R11.7 #1). |
| Most-probable cause is byte/state (spec 2, or wrong image), not a 2.7.0 interface change | [I] on the above | 8/10 | Two-of-three: strongly constrained by what the source rules OUT; the actual log is the tie-breaker the brief already has en route. |

## ROUND 12 (2026-12-08): 2.7.0 single-band refusal — windowed attn at draft depth

Round 12 of this run (`agent-research`, 2026-12-08, ~13:15-14:10Z). Brief: the q435 boot on the **stock
`radiance:2.7.0`** image at `--num-speculative-tokens 3 --kv-cache-dtype i8 --max-model-len 1048576
--max-num-seqs 8 --prefix-cache-mib 16384 --ngram-placement disk` printed `declare: 1726 ops`, resolved
**every** expert band (the ROUND 10/11 MoE-trellis finding is boot-confirmed closed) and refused on
exactly **one device band** plus 341 non-hole bands. Six questions: enumerate the `attn_paged` row
table (Q1), the `q_len` band arithmetic and what each spec depth asks for (Q2), whether the 341 host
bands are a latent runtime hole (Q3), every other repo-settable knob plus the post-2.7.0 upstream state
(Q4), what #989 actually ran (Q5), and one ranked byte verdict (Q6).

**Method note.** Engine/library facts read **today** by `curl` of
`codeberg.org/StillDeadcode/radiance/raw/tag/v2.7.0/<path>` into `/tmp` (routes proven R8-R11; **every
fetch returned 200, no 429 this round**), then the row/constraint tables were **parsed and evaluated in
Python against the refused band** — i.e. the refusal list below is *computed* from the source's
constraint arrays with the engine's own first-failing-constraint rule, and matched against the owner's
paste [S91][S92]. Plus the Codeberg `tags`/`commits?sha=main`/`issues/989`(+comments)/`pulls/<n>` APIs,
the Docker Hub tags API, and the #989 reporter's fork branch source. Repo bytes read from this worktree
at `file:line`. Evidence classes continue: **[S91…]** SOURCED (register resumes after [S78]/[S90]),
**[R path:line]** REPO file fact, **[M]** measured receipts (rounds 1-11 + the owner's 2.7.0 paste),
**[A]** arithmetic, **[I]** inference.

### R12.0 TL;DR (round 12) — the Q6 verdict, verbatim

1. **Q6 (the single recommendation): `RADIANCE_NUM_SPECULATIVE_TOKENS: "3" → "0"`** on the branch that
   syncs (plus `radiance_testlib.py` re-pin and the rider rewrite) — **it is the ONLY byte that boots
   this lane on the stock 2.7.0 image at the ruled `i8` cache**, because the band belongs to the
   **DFlash2 drafter's own attention** and at spec 0 the drafter is never declared (`ctx->max_spec > 0`
   gates the tap parse, `m.n_taps > 0` gates `declare_dflash2`) [S99][S96]. Cost: DFlash2 drafting,
   i.e. decode speed only (#989 measured the drafter at 2.66 tok/step, 33.5 % accepted at depth 7)
   [S109]; output correctness is untouched.
2. **The row-table evidence line (the decision):** for the refused geometry
   `head_dim 128 · gqa 8 · window 2048 · block_size 16 · causal 1 · q_dtype bf16 · kv_dtype i8`,
   libr3d @v2.7.0 yields **NO ROW at q_len = 1, 2, 4, 5, 8, 16, 17 or 32**, and the computed
   first-failure set is **exactly the six strings in the paste, in the paste's order**:
   `kv_dtype in {bf16}, have i8` (`attn_paged_bf16_decode`) · `kv_dtype in {fp8_e4m3}, have i8`
   (`attn_paged_fp8_decode`) · `window == 0, have 2048` (the 16 h256 window-0 rows) · `head_dim == 256`
   (`attn_decode_h256_gqa2_*`, `attn_window_h256_gqa2_*`) · `head_dim == 512` (`attn_window_h512_gqa8_*`)
   · `gqa == 4, have 8` (`attn_decode_h128_gqa4_{bf16kv,i8}`) [S91].
3. **Q2: `q_len` is NOT the discriminator, so spec 7 does not fix it.** `q_len` never appears among the
   refusals; the drafter's band range is `RAD_RANGE("q_len", 1, block)` with `block = max_spec + 1`
   [S96][S99], and band edges come only from candidate rows' own `q_len` values [S93]. Spec 1 → one band
   at `q_len=2` (hole), spec 3 → one at 4 (observed), **spec 7 → two bands (5 and 8), both holes — the
   log gets WORSE**, spec 15 → four. The only depth that removes the band is **0**, and only because it
   removes the drafter. The brief's "trained block 8 ⇒ rows exist at 8" is **REFUTED**: no h128/gqa8/i8
   row exists at 8 either [S91].
4. **The missing row is a libr3d registration gap, not a missing kernel — and someone has already
   written it.** libhalo @v2.7.0 carries `attn_decode_h128_gqa8w_i8` / `attn_prefill_h128_gqa8w_i8`
   (`window >= 1, head_dim 128, gqa 8, block_size 16, q_len <= 8 / >= 17, kv i8`) with the comment
   *"A DFlash2 drafter's sliding window: head_dim 128, 8 queries per kv head … RadixArk/Qwen4-35B-A3B-
   Dflash2, 16 over 2, window 2048"* [S100]; libr3d has **zero** `gqa8w` rows (its `R3D_WIN_ROW` list
   instantiates only (256,2) and (512,8), "as Gemma 4 asks") [S91]. The #989 reporter's fork branch
   `roblem/radiance:rdna3-934-stack` **adds exactly those two rows to libr3d on op `attn_paged`, riding
   the already-compiled generic kernel `r3d_rad_attn_decode_h128` / `r3d_rad_attn_prefill_h128`** — the
   same kernels the stock bf16/fp8 rows use — "the window is a launch argument, so one kernel serves
   every window >= 1" [S111][S91].
5. **Q5: #989 ran `tp 1, int8 KV, greedy` with the DFlash2 drafter at `depth 7`** — same cache dtype as
   us, deeper drafting — but on a hand-merged 5-PR tree they built themselves (`docker/build.sh
   -t gfx1100 -j 8`), "no single PR produces it", and libhalo is **not even built** for a `gfx1100`
   target (`HALO_GPU_TARGETS "^gfx115"`) [S109][S101][S102]. So their boot passed because their **libr3d
   carried the h128 gqa8 rows**, not because of a depth or dtype choice; the maintainer closed #989 at
   21:16+01, i.e. **after** the v2.7.0 tag commit (18:06+01), saying *"the fix will be released with the
   next update"* [S109]. There is **nothing newer to pull**: `main`'s head IS the v2.7.0 tag commit, the
   newest tag is v2.7.0 (no 2.7.1), and Docker Hub carries 48 tags with 2.7.0/latest newest — no nightly
   channel [S106][S107][S108].
6. **Q3: the 341 is benign by construction.** `Program::device_holes` returns a device miss as a hole
   only when no host kernel stands in **or** the op carries no weights; a HOST miss is never a hole
   ("No host kernel only removes host-site execution for this op; its weights may still live in the host
   and SSD tiers") [S93][S94]. Our band got the suffix *"its host kernel cannot stand in…"* precisely
   because libavx resolves `attn_paged` for it (`cPagedBlock` = `block_size >= 1` only) while the
   drafter's declare is `RAD_NOWEIGHTS` [S103][S96]. And the `W declare:` line exists only because
   `dev != 0` — with zero holes it drops to Debug, so **the line's absence is the boot-proof** [S94].
7. **Q4: the other levers are dead ends, one at a price.** `--prefill-interleave` is scheduler pacing
   (decode-only steps after a prefill chunk), zero geometry [S105]. `block_size` is `RAD_KV_BLOCK = 16`,
   an enum inside the arch plugin, and the drafter's declare pins it; `window` comes from the pack
   metadata — and a hypothetical window **0** still has **no row** for h128 gqa8 i8 [S97][S91].
   `kv-cache-dtype fp8` is refused twice over (no fp8 leg at the trunk's h256 geometries → new holes;
   and this repo bans it: `KV_DTYPES_REFUSED = ("fp8", …)`) [R charts/radiance/tests/radiance_testlib.py:1333-1341][S91].
   `kv-cache-dtype bf16` **does** boot (the generic `attn_paged_bf16_decode` has no `window`/`gqa` key,
   and the trunk has bf16 rows at h256/bs4/gated) but doubles every KV byte on the fleet's 1M-token lane
   — ~12.3 KiB/token today [R services/gpu/prod/values.yaml:4213] — and `bf16` is this suite's
   *sentinel* value, "accepted by the engine, ruled by NO lane" [R radiance_testlib.py:1343-1346].
   `i4r`/`i6r` cannot help: `drafter_kv_group` **forces the drafter to i8** under a rotated trunk
   [S97]. **Rejected: (a) spec 7, (c) any dtype swap. Recommended: (b) spec 0**, with (d) park staying
   valid as the zero-churn alternative and a DIY/next-release image as the only route that keeps the drafter.

### R12.1 Q1 — the `attn_paged` row table for the gfx11-generic bundle (the decision)

The refused op is the **plain `attn_paged`** (not `attn_paged_gate_had_quant`, not `_qrow`/`_tree`).
Libraries loaded on this card at 2.7.0: `libr3d` (`^gfx11`, "the only device library on gfx110x"),
`libgeneric` (`^gfx`), `libavx` (host) [M R9/R11][S103][S104]. `libgeneric` @v2.7.0 has **zero**
`attn_paged` rows (grep count 0) [S104], `libhalo` is `^gfx115` and is not in the shipped image for
gfx1100 [S101][S102] — and `scan_rows` skips device rows with no code object for this device *before*
they can even register a refusal, so **the candidate set is libr3d's 44 `attn_paged` rows** [S92].

Refused band (the paste, verbatim keys): `head_dim=128 gqa=8 causal=1 window=2048 n_head=16
block_size=16 max_seqs=8 max_ctx=1048576 q_dtype=bf16 kv_dtype=i8 q_len=4`.

Every candidate row, its constraint tuple, and the FIRST failing key for this band (the engine reports
one reason per row, deduped — `row_matches` returns at the first failure; `scan_rows` pushes each
distinct string into `misses`) [S92]:

| row (libr3d @v2.7.0, line) | head_dim | gqa | window | block_size | q_len | kv | first refusal for our band |
|---|---|---|---|---|---|---|---|
| `attn_paged_bf16_decode` :2418 (c :1308) | 128 | — | — | — | ≤ 16 | **bf16** | `kv_dtype in {bf16}, have i8` |
| `attn_paged_bf16_prefill` :2424 (c :1310) | 128 | — | — | — | ≥ 17 | **bf16** | `kv_dtype in {bf16}, have i8` |
| `attn_paged_fp8_decode` :2430 (c :1312) | 128 | — | — | — | ≤ 16 | **fp8_e4m3** | `kv_dtype in {fp8_e4m3}, have i8` |
| `attn_paged_fp8_prefill` :2436 (c :1315) | 128 | — | — | — | ≥ 17 | **fp8_e4m3** | `kv_dtype in {fp8_e4m3}, have i8` |
| `attn_decode_h256_gqa6_i8` :2447 | 256 | 6 | **== 0** | 16 | ≤ 10 | i8 | `window == 0, have 2048` |
| 12 × `attn_{decode,prefill}_h256_gqa{4,6,8,12}_bs4_i{4,6}r` :2453-2543 | 256 | var | **== 0** | 4 | var | i4r/i6r | `window == 0, have 2048` |
| `attn_decode_h256_gqa{8,12}_i8`, `attn_prefill_h256_gqa{6,8,12}_i8` :2597-2621 | 256 | var | **== 0** | 16 | ≤ 8 / — | i8 | `window == 0, have 2048` |
| `attn_prefill_h256_gqa{8,12}_bf16kv`, `attn_decode_h256_gqa{8,12}_bf16kv`, `attn_{prefill,decode}_h256_gqa6_bf16kv` :2627-2721 | 256 | var | **== 0** | 16 | var | bf16 | `window == 0, have 2048` |
| `attn_decode_h256_gqa8_bs4_i8` :2827, `attn_prefill_h256_gqa8_bs4_i8` :2833 (+bf16 twins :2839/:2845) | 256 | 8 | **== 0** | 4 | ≤ 8 / — | i8/bf16 | `window == 0, have 2048` |
| `attn_decode_h256_gqa2_i8` :2651 (c :1190) | 256 | 2 | ≥ 0 | 16 | ≤ 32 | i8 | `head_dim == 256, have 128` |
| `attn_decode_h256_gqa2_bf16kv` :2657 | 256 | 2 | ≥ 0 | 16 | ≤ 32 | bf16 | `head_dim == 256, have 128` |
| `attn_window_h256_gqa2_{bf16kv,i8kv}` :2696-2697 (c :1204-1205) | 256 | 2 | ≥ 0 | 16 | any | bf16/i8 | `head_dim == 256, have 128` |
| `attn_window_h512_gqa8_{bf16kv,i8kv}` :2698-2699 (c :1206-1207) | 512 | 8 | ≥ 0 | 16 | any | bf16/i8 | `head_dim == 512, have 128` |
| **`attn_decode_h128_gqa4_bf16kv` :2742 / `attn_decode_h128_gqa4_i8` :2748** (c :1181/:1186) | **128** | **4** | **≥ 0** | **16** | **≤ 16** | bf16 / **i8** | **`gqa == 4, have 8`** |

* Computed refusals for the band = the six distinct strings, and their **order matches the paste
  exactly** (bf16, fp8, window, 256, 512, gqa 4), which is the scan-order signature of `misses` — the
  enumeration is therefore complete, not partial [S91][S92][M].
* **Answer to "which `q_len` values does it cover / is there ANY row at ANY `q_len`?"** The rows that
  reach the `q_len` test are refused earlier; the probe ran `q_len ∈ {1,2,4,5,8,16,17,32}` and every one
  is **NO ROW**, with the same refusal set. **There is no `attn_paged` row for (h128, gqa 8, i8) at any
  q_len, windowed or not** — setting `window = 0` only drops the `window == 0` string and still returns
  NO ROW [S91].
* **Answer to "is there a row at q_len=4 for h256?"** Yes, several: `attn_decode_h256_gqa8_i8`
  (`window 0, bs 16, q_len ≤ 8`), `attn_decode_h256_gqa8_bs4_i8` (`window 0, bs 4, q_len ≤ 8`) and the
  gated `attn_decode_ghq_h256_gqa8_bs4_i8` (`q_len ≤ 8`) all admit q_len 4 — that is exactly the trunk's
  QSA geometry being served at draft depth (the trunk's own bands resolve). **Draft-block-depth rows
  exist only at the trunk's h256 geometries; at h128 the only q_len ≤ 16 rows are gqa-4 or
  cache-pinned-bf16/fp8.** The `attn_paged_qrow` family does not rescue it either: libr3d registers qrow
  rows only at (h256, gqa 2) [S91].

**Whose op this is (identity proof, so the fix is not mis-aimed).** The plain-`attn_paged` declare with
`n_head=16 · head_dim=128 · gqa=8 · window=2048 · block_size=16 · max_ctx=1048576 · q_len range 1..block`
and **no weights** is the DFlash2 drafter's, from `dflash_decl_attn_paged`:
`RAD_PARAMS(RAD_RANGE("q_len", 1, block), RAD_INT("head_dim", …), RAD_INT("gqa", …),
RAD_INT("causal", causal), RAD_INT("window", window), RAD_INT("n_head", …),
RAD_INT("block_size", RAD_KV_BLOCK), RAD_INT("max_seqs", …), RAD_INT("max_ctx", …), …)` with
`RAD_NOWEIGHTS`; `window` is the drafter's `dc.window` (the checkpoint's `swa_window_size`, 2048) and the
KV group is `drafter_kv_group` [S96][S99][S97]. The trunk's own declare uses
`RAD_RANGE("q_len", 1, g.max_tok)` at the trunk geometry [S98].

### R12.2 Q2 — the `q_len` band arithmetic, and what each depth would request

Bands are built **from the candidate kernels' own constraint values**, clamped to the declared range,
and each band is resolved at its **upper bound** ("The bucket boundaries are the candidate kernels' own
constraint values"; `case RAD_C_LE: add(c.ival); RAD_C_GE: add(c.ival - 1); RAD_C_EQ: add(v-1); add(v)`;
`if (b >= lo && b < hi)`) [S93].

| `--num-speculative-tokens` | `block = max_spec+1` [S99] | drafter `q_len` bands (edges from {5, 8, 10, 16, 17-1} clamped under `hi`) | resolves? |
|---|---|---|---|
| **0** | — (drafter never declared: `max_spec > 0` gates the tap parse, `n_taps > 0` gates `declare_dflash2`) [S99] | **no such op instance** | **YES — the band ceases to exist** |
| 1 | 2 | one band, resolved at `q_len=2` | NO — same six refusals |
| **3 (now)** | 4 | one band, resolved at `q_len=4` | NO — the observed refusal |
| 7 (trained block) | 8 | **two** bands: `[1,5]` @5 and `(5,8]` @8 (edge 5 from the gqa-12 rows' `q_len ≤ 5`) | NO — **two** device bands, strictly worse |
| 15 | 16 | three bands @5, @10, @16 | NO — three device bands |

* So the arithmetic the brief asked for holds (`q_len band upper bound = 1 + num-speculative-tokens`,
  `build_bands` appending `hi` and cutting at candidate values), and it explains why the log shows
  **exactly one** device band at `q_len=4`: with `hi = 4` no candidate `q_len` value falls inside `[1,4)`,
  so the table collapses to one band [S93][A].
* **Which spec values produce a band that resolves: only 0.** Spec 7 does not "keep the drafter" — it
  doubles the hole count. This is the round's decisive negative.
* Related knobs checked: `--draft-window fixed|adaptive` and `--draft-depth0` choose the drafting depth
  **per step at run time**; the declare still covers the full block, so the band still exists [S105].
  `--draft-depth-lawless` (new in 2.7.0, default off) touches the coupling-depth bound, not rows [R11 [S81]].
  `--max-num-batched-tokens` moves `g.max_tok` (the **trunk's** `q_len` range), never the drafter's
  `block` [S98][S96].

### R12.3 Q3 — the 341 "host band(s) resolved to nothing": verified non-fatal, with two wording caveats

* The line itself: `RAD_LOG_AT(dev ? Log::Warn : Log::Debug, "declare: %zu device band(s) and %zu host
  band(s) resolved to nothing; run with --debug-graph for the full list", dev, prog_.misses.size() - dev)`
  where `dev = prog_.device_holes(device_is_host()).size()` and the comment says **"Host-only misses are
  not a hole"** [S94]. Two consequences: **(i)** the count printed in the "host" slot is
  `total misses − holes = 342 − 1 = 341`, i.e. *misses that are not holes*, dominated by host-domain
  bands (a device miss a host kernel covers also lands in there); **(ii)** with `dev = 0` the line is
  **Debug**, i.e. invisible at default verbosity — that absence is the boot proof [S94][M].
* Why a host miss is never fatal, in the engine's own words: *"No device kernel is fatal. No host kernel
  only removes host-site execution for this op; its weights may still live in the host and SSD tiers and
  stage to the device"* [S93]; `device_holes` skips a device miss when `host_kernel &&
  (host_backend || !weightless)` [S94]; `miss_report` prints the host line at INFO as *"Their weights may
  still be tiered to host or SSD — only the arithmetic is pinned to the device"* [S95]. **No latent
  runtime hole**: the arithmetic for those bands can only run on the card, and the card resolves them.
* Our band got the *"(its host kernel cannot stand in: the op has no weights for the planner to place on
  the host)"* suffix **because a host kernel DOES exist for it**: `avx_attn_paged` is constrained only by
  `cPagedBlock = { block_size >= 1 }` ("paged causal / sliding-window attention, any query length") — and
  the drafter's declare is `RAD_NOWEIGHTS`, so `weightless` is true and `host_backend` false → hole
  [S103][S96][S94]. This is the only clause of the paste that was not already understood, and it confirms
  the hole is *device-shaped*, not "no kernel anywhere" as in the 2.6.0 phase-2 print.
* Spot classification of the 10 named ops (numerator caveat: `host_ops` is a **name**-deduped list, the
  denominator counts declared instances, so "10 of 1726" = ten distinct op **names** with ≥1 host-missed
  band). Checked against libavx @v2.7.0's registry: `gdn_conv_recurrent_update_had`,
  `gated_had_quant_i8g`, `gate_had_quant_i8g`, `ngram_hint`, `qk_norm_rope_gate`,
  `qk_norm_rope_gate_kv_store`, `attn_paged_gate_had_quant`, `qkv_norm_rope_kv_store`, `add_rmsnorm` have
  **zero** host rows (9 of 10); `moe_gemm_q` has one host row whose constraints refuse the bands it
  cannot serve. All ten are device-only arithmetic (quantiser epilogues, fused norm+rope+kv-store, the
  gated attention, the delta-net conv update, the PLE hint) [S103][M].
* Not reachable from the chart: the per-band split needs `--debug-graph`, and the serve FORM composes no
  such arm (its whole optional set is tp-wire, host-pool-mib, gpu-headroom-mib, kv-resident,
  prefix-cache-mib/-ttl, placement, ngram-placement, num-speculative-tokens, max-num-batched-tokens,
  checkpoint-interval, rope-scaling) [R charts/radiance/values.yaml:288-340].

### R12.4 Q4 — every other repo-settable knob, and the post-2.7.0 state

| knob | can it reshape the band? | evidence |
|---|---|---|
| `--prefill-interleave N\|auto[:S]` | **No.** Scheduler pacing ("decode-only steps after each prefill chunk, at most 64"), no geometry key involved | [S105:400-412, 721-731] |
| attention `block_size` (16 vs 4) | **No, and it wouldn't help.** The drafter's declare pins `RAD_KV_BLOCK`, an enum `= 16` in the plugin; the trunk's is read back from the resolved kernel (`rad_kv_block_size`). Probe at `block_size=4` on the drafter geometry: still **NO ROW** | [S97:913][S96][S91] |
| `window` (2048) | **No.** It is pack metadata (`draft.use_sliding_window` → `draft.dflash_config.swa_window_size` → `draft.sliding_window`), no CLI/YAML arm; and the band with `window = 0` also has **no row** (only the `window == 0` string disappears) | [S99:405-407][S91] |
| `n_head` / `gqa` / `head_dim` | **No.** Drafter geometry comes from `draft.*` metadata via `drafter_geom`, with divisibility refusals under TP; no override | [S97:2020-2047] |
| `--kv-cache-dtype fp8` (E4M3) | **No, doubly.** It serves the drafter band (`attn_paged_fp8_decode`) but the trunk's h256 rows have no fp8 leg (`attn_paged` covers bf16/fp8_e4m3/i4r/i6r/i8, `attn_paged_gate_had_quant` only bf16/i4r/i6r/i8 → the trunk holes instead), and the repo bans it: `KV_DTYPES_REFUSED = ("fp8", …)` "E4M3-plugin families only — NONE of ours" | [S91][R radiance_testlib.py:1333-1341] |
| `--kv-cache-dtype bf16` | **Yes it boots** — `attn_paged_bf16_decode` carries no `window`/`gqa`/`block_size` key (so window 2048 and gqa 8 are admitted) and the trunk has bf16 rows at h256/bs4 plain+gated. **Price:** doubles every KV byte on the 1M lane (~12.3 KiB/token today, so the 16 GiB tier parks ~0.68M instead of ~1.36M tokens), against the reason the lane exists; and `bf16` is the suite's `KV_SENTINEL` — "accepted by the engine, ruled by NO lane", planted to prove a value is *sourced*, so making it a real lane byte collides with the C03 AC3 sweep idiom | [S91][S97:2061][R services/gpu/prod/values.yaml:4210-4216][R radiance_testlib.py:1343-1346] |
| `--kv-cache-dtype i4r` / `i6r` | **No.** `drafter_kv_group` forces the drafter's cache to `RAD_I8` under a rotated trunk ("the rotated rows are at the trunk's geometry only") → the same band, the same hole | [S97:2053-2069] |
| `--kernels LIST` / `--debug-*` | Unreachable: the serve FORM composes no such arm, and the shipped image's `libhalo` has no gfx1100 code object to point it at anyway (default `GPU_TARGETS='gfx1201;gfx12-generic;gfx11-generic;gfx1151'`, libhalo gate `^gfx115`, and `scan_rows` skips device rows with no object for this device) | [R charts/radiance/values.yaml:288-340][S102][S101][S92] |
| **newer than 2.7.0** | **Nothing published.** `commits?sha=main` head = `d6be929d09` *"Radiance 2.7.0"* = the v2.7.0 tag commit (2026-12-08T18:06+01) → **zero commits after the tag**; `tags` newest = v2.7.0 (no 2.7.1); Docker Hub = 48 tags, newest `2.7.0`/`latest`, no nightly/dev channel. But #989 was closed 2026-12-08T21:16+01 with *"This issue has been fixed and the fix will be released with the next update"* — the fix exists **outside** every published surface, and the reporter's branch already carries the rows | [S106][S107][S108][S109][S111] |

**The exact upstream ask, now with its diff already written.** Add to `libr3d/r3d_rows.cpp` (op
`attn_paged`, priority band `R3D_PRIO_ATTN_DECODE + 5` / `R3D_PRIO_ATTN_PREFILL`, kernels
`r3d_rad_attn_decode_h128` + `r3d_rad_attn_prefill_h128`, shape `r3d_shape_attn_paged_i8`):

```
cAttnDecodeH128G8wI8  = window >= 1, head_dim == 128, gqa == 8, block_size == 16,
                        causal >= 0, q_len <= 16, q_dtype bf16, kv_dtype i8
cAttnPrefillH128G8wI8 = window >= 1, head_dim == 128, gqa == 8, block_size == 16,
                        causal == 1,              q_dtype bf16, kv_dtype i8
```

— the two rows libhalo already ships as `attn_{decode,prefill}_h128_gqa8w_i8` and the #989 fork already
ported into libr3d (`attn_decode_h128_gqa8w_i8` :2922, `attn_prefill_h128_gqa8w_i8` :2928, plus the
`attn_qrow_h128_gqa8_*` trio) [S100][S111]. No new kernel: the generic h128 decode/prefill kernels are
in the shipped `libr3d.so` today, used by the bf16 and fp8 rows, and the window is a launch argument
[ S91][S111].

### R12.5 Q5 — #989 verbatim, and why their boot is not a counter-example

> "Tried: #934 merged with #866, #869, #870 and #860. … I resolved the merge by hand … The numbers below
> come from that tree; **no single PR produces it**." · "**Built `docker/build.sh -t gfx1100 -j 8`**." ·
> "**tp 1, int8 KV, greedy.** Qwen4 places 18.53 GiB of weights on card plus a **3.19 GiB KV pool**; the
> rest in the pinned host pool." · "**DFlash2 drafter (davetha's): depth 7, 2.66 tok/step, 33.5 %
> accepted**, per-position 0.70/0.71/0.57/0.63/0.73/0.60/0.50, step 15–26 ms." · their row list for
> stock+#934 names "`qsa_score`/`hc_write` M=2048 and `attn_paged` h256 gqa8 block_size=4" (the trunk,
> which stock 2.7.0 now carries) [S109].

* **Depth 7 + int8 KV** — they ran *deeper* drafting on the *same* cache class we are ruled to, so the
  difference is not depth (which R12.2 proves cannot help) and not dtype. It is the **libr3d row set**.
* A `-t gfx1100` build does **not** produce libhalo (`HALO_GPU_TARGETS "^gfx115"` → "not built"), so
  their drafter can only have been served by **libr3d** rows — and their branch carries exactly the
  h128 gqa8 rows stock lacks [S101][S111].
* berturion's follow-up (stock `docker pull` + trellis on RDNA3) and the maintainer's close ("fixed, …
  released with the next update") date the fix **after** the 2.7.0 tag [S109].
* Residual honesty: I did not diff their whole branch against v2.7.0; what I read is the row tables of
  stock `libr3d`, stock `libhalo` and their `libr3d`. That is enough to settle "which rows", not to
  reconstruct their whole tree.

### R12.6 Q6 — ranked byte verdict, each with its boot-time expectation

| # | option | byte(s) | verdict | BOOT-TIME EXPECTATION | boot? |
|---|---|---|---|---|---|
| **O-a** | **spec 3 → 7** (keep the drafter) | `values.yaml` spec `"7"` + testlib re-pin | **REJECTED by the table**: no row at q_len 8, and `hi=8` cuts **two** bands | `E rank 0: 2 device band(s) resolved to no kernel` (bands `q_len=5` and `q_len=8`, same six refusals) → `E not starting: …` | **0 %** |
| **O-b** | **spec 3 → 0** (RECOMMENDED) | `values.yaml` `"3"→"0"` + testlib `Q435_NUM_SPECULATIVE_TOKENS = "0"` + rider rewrite | Drafter never declared → the op instance, and with it the only hole, does not exist | **The `W declare: 1 device band(s) …` line is ABSENT** (it drops to Debug at `dev = 0`); `E …device band(s) resolved to no kernel` absent; `I declare: N ops, N weights, N buffers, N KV groups` appears; `I host-site execution: 10 of 1726 …` stays (informational); no `speculation`/`dflash2` drafter line; then `load: …` and `kv tiers: …` lines and a served `/health` | **high for the declare gate**; the load/tier legs are a first-time receipt (R11.7 caveat stands) |
| **O-c1** | **kv → fp8 (E4M3)** | `RADIANCE_KV_CACHE_DTYPE: "fp8"` | **REJECTED twice**: trunk h256 plain+gated rows have no fp8 leg (moves the hole from 1 drafter band to the whole trunk), and the repo's ban list refuses the byte | `E … device band(s) …` with `kv_dtype in {bf16}\|{i4r}\|{i6r}\|{i8}, have fp8_e4m3` and `window == 0, have 2048`-shaped reasons at h256; CI also fails the `KV_DTYPES_REFUSED` sweep | 0 % |
| **O-c2** | **kv → bf16** | `RADIANCE_KV_CACHE_DTYPE: "bf16"` | **Boots, at a real price**: doubles every KV byte on the 1M lane (tier parks ~half the tokens), abandons the ruled i8 posture, and hijacks the suite's `KV_SENTINEL` value; also forfeits the lane's stated reason to exist | same "W line absent" proof as O-b, plus ~2× the printed KV pool (`#989`'s 3.19 GiB at i8 ⇒ ~6.4 GiB at their size) and `kv tiers:` holding fewer tokens | yes (not recommended) |
| **O-e** | **custom image carrying the rows** (DIY `-t gfx1100`, e.g. the #989 branch, or the maintainer's next release when it lands) | an image tag/digest byte, not a serve byte | **The only route that keeps i8 AND the drafter.** Third-party code and a container-creation lane; watch `tags` + Docker Hub (today: nothing newer than 2.7.0) | with the rows present, `I declare: …` passes with 0 device bands **and** the `speculation: 'dflash2' …` line at block 4 or 8 | yes, pending an image |
| **O-d** | **none — park pending the upstream row** | `replicas: 0` (already D42's ruling) | Zero churn, zero risk; keeps the W7900 pool free for the q27 wave; the pack stays staged so a future scale-up downloads nothing | no boot; Application Healthy, no `BackOff`, card stays as ruled | n/a |

**Recommendation: O-b — author `RADIANCE_NUM_SPECULATIVE_TOKENS: "0"`** (boot the lane at the ruled i8/1M
posture, drafting off), **and keep O-d as the owner's equally valid alternative** if a drafting-less q435
proof-of-life is not worth a boot cycle; **file O-e as the tracked upstream item** (U-58's successor),
since it is the only way the drafter returns on this card. **Do not** touch the cache dtype.

### R12.7 Contradictions and how to weigh them

1. **This brief's own hypothesis** ("q_len=4 IS the gap; spec 7 → rows exist at 8, the keep-the-drafter
   fix") **vs the computed table.** Weight: **the table wins** — the engine's refusal set contains no
   `q_len` reason at any depth, and the h128 i8 lattice simply has no gqa-8 entry. The brief's premise
   that "the trained block" is what the catalogue reserves rows for is true for the **trunk** (h256
   bs4, `q_len ≤ 8`) and false for the **drafter's windowed h128** geometry.
2. **ROUND 9's "spec-0 loses the drafter's uplift *for nothing* (the 81 forms are trunk forms)" vs
   round 12's "spec 0 is curative".** Both stand, scoped: on **2.6.0** the holes were trunk MoE forms
   that no depth removes; on **2.7.0** the MoE class is closed and the *only* remaining hole is
   drafter-shaped, so depth 0 now removes the whole hole. Cite forward with the version attached — the
   sentence is not portable across images.
3. **ROUND 11's "kernel-scope class CLOSED" vs this refusal.** Partially revoked: R11 read
   `attn_decode_ghq_h256_gqa8_bs4_i8` ([S89]) as closing "the 81st form", but that row is the **trunk's
   gated** attention; the boot's remaining band is the **drafter's plain `attn_paged` at h128/gqa8/
   window 2048**, a different op-and-geometry that R11 never enumerated. R11's candidate #1 (spec 2) and
   #2 (wrong image) are both closed out by the paste (`--num-speculative-tokens 3`, `radiance 2.7.0`) →
   candidate #3 ("genuinely new class") is what landed, and this round names it.
4. **"`libr3d` carries libhalo's kernels and runs the local models at libhalo's speed on gfx1100, so the
   two libraries no longer overlap"** (libhalo's CMake header) **vs a row libr3d does not carry.** Both
   true: the *kernels* are ported (the generic h128 decode/prefill pair is in libr3d and the window is a
   launch argument); the **row registrations** for (h128, gqa 8, i8, windowed) were not. That is exactly
   the failure mode the upstream comment cannot see [S101][S111][S91].

### R12.8 Implications for the coord/owner (byte-level)

1. **If O-b is ruled, the byte pair and its rider (both homes, on the branch that syncs):**
   `services/gpu/prod/values.yaml` q435 subtree `RADIANCE_NUM_SPECULATIVE_TOKENS` → `"0"` (this branch's
   copy still reads `"2"` at :4237-4238) and `charts/radiance/tests/radiance_testlib.py:1277`
   `Q435_NUM_SPECULATIVE_TOKENS = "0"`; the composed-vector test re-derives from the profile, so the
   pair is mandatory. The rider sentence *"— … which is why this lane needs no depth-0 escape"*
   (values.yaml:4229-4234) is **now falsified by the boot and must be rewritten**, annotated not erased:
   depth 0 is exactly the escape this card needs, because libr3d registers no h128/gqa8 windowed i8
   attention row for the DFlash2 head (cite this round [S91][S96][S99]).
2. **Sync-target drift is now confirmed twice over.** The booted engine printed `radiance 2.7.0` and
   `--num-speculative-tokens 3`, while this worktree (HEAD `5b764fed2`) still carries chart image tag
   `"2.6.0"` [R charts/radiance/values.yaml:484] and spec `"2"`, and `git merge-base --is-ancestor
   4de54e3f5 HEAD` is **NO** (PR#188's spec-3+park bytes are not in this branch) [R]. Any fix byte must
   land on the branch the cluster syncs from, or it will not be the byte that boots.
3. **Byte census after O-b:** the lane serves the 35B at `i8`/1M/`max_seqs 8` with no drafter. #989's
   measurement prices what is given up (2.66 tok/step, 33.5 % accepted **at depth 7**; libr3d's own README
   says the draft path does not repay its head read on the development part [R9 [S57]]) — decode speed
   only, output unchanged.
4. **Upstream bookkeeping (coord-owned wording).** U-58 (gfx1100 kernel scope) should be re-scoped, not
   closed: the **MoE/expert leg is CLOSED on 2.7.0** (this boot resolved all expert bands at 1726 ops) and
   a **new leg opens**: "libr3d lacks the DFlash2 drafter's windowed h128 gqa8 attention rows; the row
   spec and a working port are public (#989 branch); maintainer promised the fix in the next update".
   Suggested U-numbers: **U-59** owner — land spec 0, or stay parked (D42) until the rows ship? **U-60** —
   which branch is the sync target for the 2.7.0+spec-3 bytes? **U-61** — optional receipt that
   load/`kv tiers` complete at 1M/i8 once declare passes (source cannot settle it).
5. **Do not** pre-emptively change ctx (1048576), kv dtype (i8), prefix tier (16384) or ngram placement:
   none of them is implicated by the row table — every one of those bytes leaves the same six refusals.

### R12.9 What source cannot settle

1. **Whether the boot completes past declare at spec 0.** The refusal stops the engine before any load
   line, so the 40 GiB cgroup vs the 40.52 GiB pack / 18.53 GiB-on-card + KV-pool arithmetic at 1M ctx +
   a 16 GiB prefix tier remains a receipt, not a reading (rounds 6-8 sized the pool, not this row).
2. **The exact band split of the 341 non-hole misses** (needs `--debug-graph`, which the FORM cannot
   pass) and, with it, the confirmation that every one of those bands is device-resolved.
3. **Whether #989's depth-7 run declared the drafter at (h128, gqa 8, window 2048) or at a variant** —
   the fork's rows prove what they *added*, and their log line ("depth 7 … 2.66 tok/step") proves the
   drafter ran; only their tree's full diff would close the chain end to end.
4. **When "the next update" ships.** Tags and Docker Hub are checked for today (2026-12-08): v2.7.0 is
   both the newest tag and `main`'s head; no 2.7.1, no nightly.

### R12.10 Sources (round 12; register resumes after [S90])

- [S91] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.7.0/**libr3d/r3d_rows.cpp** (263,663 B,
  fetched 200 today). Attention constraint sets: `cAttnDecodeH128G4Bf16` :1181, `cAttnDecodeH128G4I8`
  :1186 (`window ≥ 0, head_dim 128, gqa 4, block 16, causal ≥ 0, q_len ≤ 16, q bf16, kv bf16|i8`),
  `cAttnDecodeH256Gqa2I8` :1190, `R3D_WIN_C` macro :1199-1203 + its four instantiations :1204-1207
  ((256,2),(512,8) only — "as Gemma 4 asks"), `cAttnBf16Decode` :1308 / `cAttnBf16Prefill` :1310 /
  `cAttnFp8Decode` :1312 / `cAttnFp8Prefill` :1315 (each: `q_dtype`, `kv_dtype`, `head_dim 128`, `q_len`
  band — **no `window`, no `gqa`, no `block_size` key**). Rows: :2418/:2424/:2430/:2436 (generic h128
  decode/prefill, bf16 + fp8), :2447-2543 (h256 window-0, bs16/bs4 i8/i4r/i6r), :2597-2621 (h256 gqa8/12
  i8), :2627-2645 + :2715-2725 (h256 bf16), :2651/:2657 (h256 gqa2, `window ≥ 0`), :2663/:2669
  (`attn_paged_qrow` h256 gqa2), `R3D_WIN_ROW` macro :2676 + instantiations :2696-2699 ("libhalo's
  windowed kernels (`r3dh_attn_window.hip`) under `attn_paged`"), :2742/:2748 (`attn_decode_h128_gqa4_*`
  — "window taken from the launch argument (0 = full attention)"), :2755-2857 (`attn_paged_gate_had_quant`
  family), :2827-2851 (`attn_{decode,prefill}_h256_gqa8_bs4_{i8,bf16kv}`). **Zero `gqa8w` hits; zero
  `h128 … gqa 8` rows.** Op→kv coverage census (parsed): `attn_paged` bf16/fp8_e4m3/i4r/i6r/i8;
  `attn_paged_gate_had_quant` bf16/i4r/i6r/i8; `attn_paged_{qrow,qrow_tree,tree}` bf16/i8; `kv_store*` and
  `qk_norm_rope_gate_kv_store*` i4r/i6r only.
- [S92] …/raw/tag/v2.7.0/**core/plugin/select.cpp** (536 lines). `row_matches` returns at the **first**
  failing constraint (one reason per row) :24-56; `scan_rows` "Every row considered goes into
  `t.candidates` and each distinct refusal into `misses`" :66-70, dedup `if (std::find(misses->begin(),
  misses->end(), whynot) == misses->end())` :215, device rows with no code object for this registry
  skipped **before** accounting :191-194, other-domain rows "neither candidates nor refusals" :195-196,
  hierarchy break only once a match exists :198-203; `Registry::select` joins `misses` with `"; "` :139.
- [S93] …/raw/tag/v2.7.0/**core/plugin/bands.cpp** (181 lines). "The bucket boundaries are the candidate
  kernels' own constraint values. There is no power-of-two ladder or bucket-count policy here" :6-9;
  `collect()` clamps `b >= lo && b < hi` and treats `LE→v`, `GE→v-1`, `EQ→v-1,v` :60-95; `assemble()`
  resolves each band at `b.hi` in both domains :100-121; the closing law "No device kernel is fatal. No
  host kernel only removes host-site execution for this op; its weights may still live in the host and SSD
  tiers and stage to the device (§5.1)" :163-167.
- [S94] …/raw/tag/v2.7.0/**core/build/rad_builder.cpp** (166,238 B). `Program::Miss::line()` (the
  `%-22s %s [%s] -> %s` band line) :41-44; `Program::device_holes(bool host_backend)` :47-64 —
  `host_kernel = no_host.count({index, span}) == 0`, `weightless = ops[index].weights.empty()`,
  `if (host_kernel && (host_backend || !weightless)) continue;`; the declare report :2985-2995 —
  `const size_t dev = prog_.device_holes(...).size();` then
  `RAD_LOG_AT(dev ? Log::Warn : Log::Debug, "declare: %zu device band(s) and %zu host band(s) resolved to
  nothing; …", dev, prog_.misses.size() - dev)` with the comment "A device miss a host kernel stands in
  for is not a hole … Host-only misses are not a warning".
- [S95] …/raw/tag/v2.7.0/**core/engine_bringup.cpp** (400,617 B). `MissReport` :87-101; `miss_report`
  :103-160 — the device-hole suffix *"(its host kernel cannot stand in: the op has no weights for the
  planner to place on the host)"* :118-121, the `host-only ops … Not a hole` line :140-152, and
  *"host-site execution: %zu of %zu declared ops have no host kernel (%s). Their weights may still be
  tiered to host or SSD — only the arithmetic is pinned to the device"* :159-161 (numerator
  `host_ops.size()` — a **name**-deduped list :130-137, :155-158, capped at 16 names); the refusal block
  :1999-2023 (`"%s: %zu device band(s) resolved to no kernel — a request that lands in one of them cannot
  run"` :2004, `"not starting: the kernel libraries loaded have no kernel for the device band(s) above,
  and this model needs them"` :2021); `RAD_INFO("declare: %zu ops, %zu weights, %zu buffers, %zu KV
  groups")` :2084; `load:` progress lines :4443/:4457/:5054; `kv tiers:` lines :5712-5751.
- [S96] …/raw/tag/v2.7.0/**arch/common/rad_block_dflash_common.h**. `dflash_decl_attn_paged` :143-163 —
  the `attn_paged` declare quoted in R12.1, `RAD_RANGE("q_len", 1, block)`,
  `RAD_INT("block_size", RAD_KV_BLOCK)`, `RAD_NOWEIGHTS` (and the `attn_paged_sink` twin when a sink
  weight exists).
- [S97] …/raw/tag/v2.7.0/**arch/common/rad_arch.h** (114,253 B). `enum { RAD_KV_BLOCK = 16 };` :913;
  `Geom::kv_dtype` default `"bf16"` :994; `rad_kv_cache_dtype` :1140-1160; `drafter_geom` head/KV
  division from `draft.*` metadata :2020-2047; `drafter_kv_group` :2053-2071 — *"Its dtype is
  --kv-cache-dtype, like every attention cache … Under a rotated trunk (i4r / i6r) the drafter keeps the
  int8 cache"*, `d.dtype = (ctx->kv_dtype == RAD_I4R || ctx->kv_dtype == RAD_I6R) ? RAD_I8 :
  rad_kv_cache_dtype(ctx, RAD_BF16)`, `d.kind = window > 0 ? RAD_KV_WINDOW : RAD_KV_FULL`.
- [S98] …/raw/tag/v2.7.0/**arch/common/rad_block_attn_q.h**. The trunk's paged-attention declare
  :236-252 — `RAD_RANGE("q_len", 1, g.max_tok)`, `RAD_INT("window", src.window)`,
  `RAD_INT("block_size", RAD_KV_BLOCK)`; the `kv_store` side reads back the resolved `block_size` :236,
  :261, :280.
- [S99] …/raw/tag/v2.7.0/**arch/qwen4exp_fp8/qwen4exp_fp8.cpp** (156,850 B). `:399` `dc.block =
  ctx->max_spec + 1;`; `:405-407` the drafter window from `draft.use_sliding_window` /
  `draft.dflash_config.swa_window_size` / `draft.sliding_window`; `:415-429` the block power-of-two law +
  trained-block `rad_note`; `:442-443` `drafter_kv_group(b, nm, ctx, dg, dc.window, base_layer,
  &m.kv_draft)` — *"The window bounds the cache: the drafter's 2048-token window, not the context
  length"*; `:540` `drf.depth = ctx->max_spec`; `:1331` `if (ctx->max_spec > 0) { … m.n_taps =
  parse_layer_ids(…) }`; `:2060-2061` `if (m.n_taps > 0) { RAD_ARCH_TRY(declare_dflash2(...)); }`.
- [S100] …/raw/tag/v2.7.0/**libhalo/halo_rows.cpp** (356,177 B). The DFlash2 drafter window rows :700-720
  (`cAttnDecodeH128Gqa8wI8` = `window ≥ 1, head_dim 128, gqa 8, block 16, causal ≥ 0, q_len ≤ 8, i8`;
  `cAttnPrefillH128Gqa8w{I8,Bf16}` = `window ≥ 1 … causal 1`), declared as rows at :2861-2883; the
  `attn_paged_qrow` h128 gqa8 trio :644-657 + :2919-2935 with the comment *"The 31B's DFlash drafter: 64
  heads over 8 kv heads, sliding layers over 2048 … at a block of 16. Under `attn_paged_qrow`, which no
  host library declares, so a drafter asking for it learns whether a card serves it"*; the window-row
  instantiation list :3077-3087 (libhalo covers (128,1),(128,4),(128,16),(256,1/2/4/8),(512,1/2/4/8),(512,16)).
- [S101] …/raw/tag/v2.7.0/**libhalo/CMakeLists.txt** :1-6 and :28 — *"libhalo serves RDNA 3.5 (gfx115x …)
  only … RDNA 3 (gfx110x) is libr3d's: it carries libhalo's kernels and runs the local models end to end
  at libhalo's speed on gfx1100"*; `rad_plugin_gpu_targets(HALO_GPU_TARGETS "^gfx115")`.
- [S102] …/raw/tag/v2.7.0/**docker/build.sh** :13, :29, :39, :74 — default
  `TARGETS='gfx1201;gfx12-generic;gfx11-generic;gfx1151'`, overridden by `-t`.
- [S103] …/raw/tag/v2.7.0/**libavx/avx_registry.cpp** (58,459 B). `cPagedBlock[] = { RAD_CGE("block_size",
  1) }` :30 and the "Every row is domain HOST … unconstrained, except `block_size` on `attn_paged` and
  `kv_store`" note :34-37; `avx_attn_paged` :376-379 ("paged causal / sliding-window attention, any query
  length"); op-availability census for the 10 named ops: 9 with **zero** host rows, `moe_gemm_q` with 1.
- [S104] …/raw/tag/v2.7.0/**libgeneric/gen_rows.cpp** (126,364 B) — `grep -c 'attn_paged'` = **0** device
  rows (matches R10 [S75]/R11 [S86]).
- [S105] …/raw/tag/v2.7.0/**core/config.cpp** (130,440 B). `parse_kv_cache_dtype` :415-428 (accepts
  `bf16, i8, i6r, i4r, fp8`; `fp8_v4`/`k6_v4` refused: "the packed caches are no longer served; i8 is the
  8-bit cache"); the `--kv-cache-dtype` help (default `bf16`) :795-802; `parse_prefill_interleave`
  :400-412 + `opt_custom("--prefill-interleave", …)` :721-731 ("decode-only steps after each prefill
  chunk … at most 64"); `--draft-window fixed|adaptive` :1147; `--draft-depth0` :1168-1174 ("under
  --draft-window adaptive the window may also choose depth 0 … The output is the same"); `opt_custom("--kernels", LIST)` :650.
- [S106] https://codeberg.org/api/v1/repos/StillDeadcode/radiance/commits?sha=main&limit=25 — head
  `d6be929d09` *"Radiance 2.7.0"* 2026-12-08T18:06+01, i.e. **the tag commit itself**; before it
  `9daa52a91e` (docs), `63965a4e2c` (2.6.0) … → **zero commits after v2.7.0**.
- [S107] …/repos/StillDeadcode/radiance/tags (30 entries) — newest `v2.7.0` (2026-12-08T18:06+01), then
  v2.6.0, v2.5.0, v2.4.1 … **no 2.7.1**.
- [S108] https://hub.docker.com/v2/repositories/stilldeadcode/radiance/tags — `count 48`; newest entries
  `latest`, `2.7.0`, `2.6.0`, `2.5.0` … → no nightly/dev tag channel.
- [S109] Codeberg issues API `issues/989` + `issues/989/comments` — title *"Qwen4-35B IQ4R-V4 on
  7900xtx"*, **CLOSED**. Body lines quoted in R12.5 ("tp 1, int8 KV, greedy", "depth 7, 2.66 tok/step,
  33.5 % accepted", "Built `docker/build.sh -t gfx1100 -j 8`", "no single PR produces it", the 18.53 GiB
  + 3.19 GiB split, finding 1 (image bundles no `gfx1100`) and finding 2's row list. Comments:
  berturion 2026-12-08T18:26+01 (stock-image question, MX3.2/MX2.8 question, "i8 KV");
  roblem 20:57+01 (fork branch `rdna3-934-stack`); **StillDeadcode 21:16+01: "This issue has been fixed
  and the fix will be released with the next update."**
- [S110] Codeberg `pulls/{860,866,869,870}` — #860 *"libr3d: QFN rows (hc, gqa12 attention, qsa_score) and
  IQR on every gfx11 target"*, #866 *"arch: guard optional hc_write_read…"*, #869 *"libr3d: hc_read and
  mtp_enter, ported from libhalo"*, #870 *"libr3d: gqa 8 h256 attention over a 4-token page
  (Qwen4-35B-A3B)"* — all `state: closed`, API `merged_at` unset. **None of the four titles claims an
  h128 gqa8 windowed row**, which is consistent with stock 2.7.0 carrying #870's h256 bs4 rows and still
  lacking the drafter's.
- [S111] https://codeberg.org/roblem/radiance/raw/branch/rdna3-934-stack/**libr3d/r3d_rows.cpp** (285,124
  B, fetched 200). Adds to libr3d: `cAttnDecodeH128G8wI8` = `window ≥ 1, head_dim 128, gqa 8, block 16,
  causal ≥ 0, q_len ≤ 16, q bf16, kv i8` :1113-1116 and `cAttnPrefillH128G8wI8` :1117-1120; rows
  `attn_decode_h128_gqa8w_i8` :2922 and `attn_prefill_h128_gqa8w_i8` :2928 on op **`attn_paged`**, kernels
  `r3d_rad_attn_decode_h128` / `r3d_rad_attn_prefill_h128` (the same generic kernels the stock bf16/fp8
  rows use), shape `r3d_shape_attn_paged_i8`, with the header comment *"The DFlash2 drafter's windowed gqa
  8 (RadixArk/Qwen4-35B-A3B-Dflash2, 16 heads over 2, window 2048) … the window is a launch argument, so
  one kernel serves every window >= 1, and the rows are the generic entries with the decode and prefill
  bands' q_len bounds"* :2916-2920; plus `attn_decode_h128_gqa8_i8` :2989 / `attn_prefill_h128_gqa8_i8`
  :2995 (`window == 0`) and `attn_qrow_h128_gqa8_{bf16kv,i8}` :2737/:2743.
- Repo [R], read this session in the `cf-161-chore-update-radiance-1` worktree (HEAD `5b764fed2`):
  `services/gpu/prod/values.yaml` q435 subtree — KV-class rider :4170-4176 (`i8`, "a REQUIRED per-lane
  input (owner 2026-11-30, 'pass the kv value in like the model')"), parking-tier rider with the
  **~12.3 KiB/token** figure :4210-4216, TTL 0 :4222-4224, the spec rider whose "needs no depth-0 escape"
  sentence this round falsifies :4229-4236, `RADIANCE_NUM_SPECULATIVE_TOKENS value: "2"` :4237-4238,
  `replicas: 1` :4128; `charts/radiance/values.yaml` image `tag: "2.6.0"` :484 and the serve FORM's
  REQUIRED (:242-246) / OPTIONAL arms (:288-340); `charts/radiance/tests/radiance_testlib.py`
  `Q435_KV_DTYPE = "i8"` :1270, `Q435_NUM_SPECULATIVE_TOKENS = "2"` :1277, `Q435_REPLICAS = 1` :1286,
  `KV_DTYPES_ACCEPTED = ("bf16","i8","i6r","i4r")` :1333, `KV_DTYPES_REFUSED = ("fp8", …)` :1341,
  `KV_SENTINEL = "bf16"` with "accepted by the engine, ruled by NO lane" :1343-1346, the composed profile
  :1316-1330; `.agents/plans/…/DECISIONS.md` D40 :976-1022, D42 *"owner ruling O2: spec 3 + park"*
  :1023-1062; git (read-only): `merge-base --is-ancestor 4de54e3f5 HEAD` → **NO**.
- [M] the owner's 2.7.0 paste (this brief): `W declare: 1 device band(s) and 341 host band(s) resolved
  to nothing`; the single `E` band line with its six reasons and the "cannot stand in" suffix;
  `I host-site execution: 10 of 1726 declared ops have no host kernel (gdn_conv_recurrent_update_had,
  moe_gemm_q, gated_had_quant_i8g, ngram_hint, qk_norm_rope_gate, qk_norm_rope_gate_kv_store,
  gate_had_quant_i8g, attn_paged_gate_had_quant, qkv_norm_rope_kv_store, add_rmsnorm)`;
  `STARTUP REPORT -- radiance 2.7.0 | --num-speculative-tokens 3 | --kv-cache-dtype i8 |
  --max-model-len 1048576 | --max-num-seqs 8 | --prefix-cache-mib 16384 | --ngram-placement disk`;
  and the prior rounds' §D40 phase-1/phase-2 blocks.

### R12.11 Confidence per finding (peer review)

| Finding | Class | Conf. | Weakest point / what raises it |
|---|---|---:|---|
| The refused band is the DFlash2 drafter's plain `attn_paged` (h128 gqa8 window 2048 page 16, weightless) | SOURCED (`dflash_decl_attn_paged`, `drafter_kv_group`, the paste's key-by-key match) [S96][S97][M] | 10/10 | Every printed key is emitted by that one declare site; the trunk's declare differs in range and geometry. |
| NO row serves it at any `q_len`, and the six printed reasons are the complete first-failure set | SOURCED + COMPUTED (parser over all 44 `attn_paged` rows × {1,2,4,5,8,16,17,32}) reproducing the paste's set **and its order** [S91][S92][M] | 10/10 | Reproduced the runtime string set exactly; the only assumption is that `libr3d` is the sole device candidate source, itself checked [S104][S101][S92]. |
| `q_len` band upper bound = 1 + spec depth; spec 7 → **two** holes, spec 15 → three; only spec 0 removes the band | SOURCED + ARITHMETIC [S93][S96][S99] | 10/10 | Edges are candidate values clamped to `[1, hi)`; the observed single band at `q_len=4` is that arithmetic's own confirmation. A `--debug-graph` run at depth 7 would raise it to a receipt. |
| Spec 0 removes the drafter's ops (so the boot passes the declare gate) | SOURCED (`max_spec > 0` gate, `n_taps > 0` gate) [S99] | 9/10 | The two gates are read verbatim; what is not proven is the *rest* of the boot (load, tiers, VRAM) — R12.9 #1. A receipt boot raises it. |
| bf16 cache would also boot; fp8 would move the hole to the trunk; i4r/i6r force the drafter back to i8 | SOURCED (row census + `drafter_kv_group` + `parse_kv_cache_dtype`) [S91][S97][S105] | 9/10 | Row-level, not runtime: a bf16 boot's KV/quality cost is arithmetic and fleet policy, not kernel scope. `fp8` → `fp8_e4m3` geometry spelling is [I] from the flag help + the row vocabulary. |
| The 341 host bands are not a latent runtime hole; the `W declare:` line vanishes at 0 holes | SOURCED [S93][S94][S95] | 10/10 | `device_holes` cannot return a host miss; the log level is `dev ? Warn : Debug`. |
| The fix is a libr3d row registration, already written publicly; nothing newer than 2.7.0 is published | SOURCED [S100][S111][S106][S107][S108][S109] | 9/10 | Fork branch read directly; the maintainer's "next update" is a promise, not a tag. Re-check `tags`/Docker Hub before any "is it out yet" claim. |
| #989 booted the drafter at depth 7 + int8 because its tree carried these rows (not because of depth/dtype) | SOURCED + [I] [S109][S101][S111] | 8/10 | Their libhalo cannot build for `gfx1100`; stock libr3d has no serving row; their branch adds exactly the needed rows. Not proven: that their run used the same `swa_window_size`/head geometry (their log line is quoted, their band dump is not). |
| This worktree is not the sync target (image tag 2.6.0, spec "2", PR#188 not an ancestor) | REPO + git [R] | 10/10 | Direct reads; the booted engine's own report line contradicts this tree. |
| O-b is the right single recommendation (boot now, drafting off) | [I] on the sourced options | 8/10 | It is a judgement call over fleet value, and D42 already parks the lane — the owner may prefer O-d. Both are byte-cheap; neither can be settled from source. |

## ROUND 13 (2026-12-08): q435 spec-0 load-phase refusal — hc_norm on the mapped tier

**TLDR.** Declare passing at spec 0 is real; the death is ONE kernel row short. `hc_write_read`
(the fused gated-residual op `qwen4exp` declares) has NO bf16 device row in **libr3d** — the
library the W7900/gfx1100 runs — so it resolves host-only, `pin_mapped` then drags that op's four
operand weights (incl. `blk.N.ffn_hc_norm.weight`) onto the **mapped tier**, and the mapped tier
reads the container in place while the hc_norm gain is stored BF16 and declared **F32** (widened at
load) → `RAD_E_STATE`. The fix is ONE engine process-env line on the q435 lane:
**`RADIANCE_HC_WRITE_READ: "0"`** (the pair runs unfused; #989's own reporter names this knob). No
`--placement` / host-pool / ngram value CAN fix it — `pin_mapped` runs before every strategy and
budget (`preplaced()`), so placement is causally irrelevant here. Owner question: author
`replicas: 1` in the SAME wave, or the boot receipt has no subject after the sync.

### R13.1 Q1 — MECHANISM: the exact chain, sourced at v2.7.0

The error string is `core/engine_bringup.cpp:4804-4810`; its `(widened at load)` argument is
`w.widen ? "widened at load" : …` [S115]. Four links, each read in source:

1. **`blk.N.ffn_hc_norm.weight` is declared F32 and stored BF16 ⇒ `w.widen = true`.**
   `HyperConn::declare`: `/* F32 like every norm gain in this tree. */ w_norm = decl_w(b, nn,
   RAD_F32, {HN}, RAD_ACCESS_PER_TOKEN, RAD_SHARD_NONE, grp_model());` [S118:284-285]. The
   container plane is bf16 — the pack card states "**Pure BF16 hyper-connection mixers**
   (`*_hc_down.weight`, `*_hc_up.weight`)" (the norm gain rides the same bf16 hyper-connection
   family) [S126], and the engine's own `(widened at load)` text is the direct confirmation.
   `rad_builder.cpp:203-205` sets `const bool widen = w.n_sel == 1 && d->dtype == RAD_F32 &&
   (p0.dtype == RAD_BF16 || p0.dtype == RAD_F16);` and `:222` stores it [S117]. Therefore
   `weight_file_direct()` is FALSE: `return w.identity && !w.widen && !w.narrow &&
   w.row_order.empty() && (shard NONE || world_size <= 1)` [S114:266-272] — the one predicate the
   mapped tier and the file tier both gate on ("the bytes can be read where they lie").
2. **"Mapped tier" = the mmap of the `.rad` container**, not a fallback tier: "A weight no device
   kernel can read is pinned to the container's mapping before any budget is consulted … This is
   not a fallback tier: these bytes are never copied into a pool, so no pool is charged for them"
   [S112:298-306]; the load publishes `w.ptr` straight out of the plane ("The mapped tier is
   published, not loaded: the container stays mmapped for the engine's life") [S115:4827-4841]. A
   mapped weight therefore MUST be container-direct — and hc_norm is not.
3. **Why placement routed it there: `hc_write_read` is declared but device-unserved on gfx1100.**
   `qwen4exp` folds the previous connection's write into the next read (`declare_wread`, operands
   `wts[4] = { w_norm, w_down, w_up, w_inj }` [S118:426-429]) and at 2.7.0 declares it with
   `RAD_STR("mix", mix_e4m3 ? "e4m3" : "bf16")` [S118:437]. This pack keeps the mixing matrices
   bf16 ⇒ `mix = "bf16"`. **libr3d registers `hc_write_read` under `cHcReadE4m3` ONLY** —
   `C_IN("mix", "e4m3")` [S120:1661-1665, 3237-3241]; there is NO `hc_write_read_bf16` row (libr4d,
   the RDNA4 library, has one: `r4d_rows.cpp:4351` [S121]). `libavx` registers the host row
   (`ROWL("avx_hc_write_read", "hc_write_read", …)`) [S123], so the op resolves HOST-ONLY and the
   engine prints exactly the scout's line: `host-only ops: hc_write_read resolved a host kernel and
   no device one, so the planner places that op's arithmetic on the host and its weights in the
   container's mapping. Not a hole.` [S115:138-147]. `resolve_sites` then clears `device_ok_` for
   EVERY operand of that op [S112:153-168] and `pin_mapped` marks the unit `Tier::Mapped /
   Site::Host`, reason "no device kernel for its op; read from the container's mapping"
   [S112:311-330]. **The routing is placement-proof:** `mapped_unit(host_only, direct, host_backend)
   { return host_only && (direct || !host_backend); }` [S113:313-315] — on a device backend a
   host-only unit is mapped *regardless of `direct`*; `pin_mapped` runs before `build_classes` /
   `assign_*` ("Before build_classes and assign: mapped units get no class and no budget")
   [S112:1264-1267]; and every strategy skips it (`preplaced() { return tier == Tier::Mapped ||
   host_forced; }`, honoured by `assign_all_vram` and the tiered fill) [S113:89-91][S112:579-581,
   735-739].
4. **The kill.** Load walks each rank's weights and refuses the mismatch: `if ((w.tier ==
   Tier::Mapped && (!direct || !e)) || …) RAD_ERR("rank %d: '%s' was placed on the %s tier, which
   reads the container where it lies, and its stored form is not the container's (%s)", …,
   w.widen ? "widened at load" : …); return RAD_E_STATE;` [S115:4802-4812], and `RAD_E_STATE`
   formats as "called in the wrong phase" [S116]. That is the observed `E startup stopped: called in
   the wrong phase` → exit 1 — deterministic, not OOM, not racy.

**Why this appeared AT THE BUMP (U-58's re-open clause, answered).** 2.6.0's `declare_wread` began
`if (!c.inject || !mix_e4m3 || …) return RAD_OK;` and hardcoded `RAD_STR("mix", "e4m3")` — for a
bf16-mixer pack the fused op was **never declared**, so nothing could be pinned. 2.7.0 dropped the
`!mix_e4m3` precondition, made `mix` conditional, and guarded with `rad_op_declared` + `RAD_OP_OPT`
(the #866 shape) [S118:422-429][S124]. But `rad_op_declared` only asks whether *any row for the op
name survives the device filter* [S117:934-945] — libr3d's `hc_write_read_e4m3` row does survive on
gfx1100 (it is a `^gfx11` row), so the op IS declared and then resolves host-only. The guard catches
"no row at all", not "a row that cannot match the declared geometry". #989's tree escaped because
the reporter's merged libr3d carries hc_read rows and NO hc_write_read row at all (`grep
'"hc_write_read"'` = 0 there) [S130], i.e. `rad_op_declared` answered false — exactly why their note
reads "needs no `RADIANCE_HC_WRITE_READ=0` knob once #866's guard is in: the pair runs unfused"
[S129]. Corollary: this class was **latent on every gfx11 card with a bf16-mixer qwen4exp pack**;
the bump only got the boot far enough to reach LOAD.

**Cheap next-boot witness.** The planner also records the unfit note (planner.cpp:355-357, "…and its
stored form is not the container's (a relayout, a dtype conversion or a shard)"), aggregated into
the plan report's `DID NOT FIT` block [S112:350-357, 1488-1496]; the scout's tail did not show it.
`--debug-placement` is a real 2.7.0 option [S131] — the full report or that flag names the pinned hc
units in one line.

**Byte arithmetic corroboration (the print agrees with the source).** Pinned hc units = the
`hc_ffn`/`hc_mix` connections' {norm, down, up, inject} at `n_embd` 2048, `hc_count` 4, `hc_lowrank`
256 [S119:606-612][S127 recipe note]: per connection ≈ 4 MiB down + 4 MiB up + 32 KiB norm + 64 KiB
inject ≈ 8.19 MiB; 40 layers × 2 connections ≈ 80 units ≈ **0.64 GiB**. The print's mapped tier is
19.70 GiB minus the 19.07 GiB n-gram table = **0.63 GiB** [M]. And the refusal naming
`blk.0.ffn_hc_norm.weight` (NOT `attn_hc_norm`) is predicted too: `declare_wread` is called for
`hc_mix` and `hc_ffn` only, never `hc_attn` [S119:1541-1544, 1678-1679].

### R13.2 Q2 — the placement/region knob space of 2.7.0, and what each candidate would do

Every placement/region channel the 2.7.0 engine accepts (read from the `core/config.cpp` option
table [S131]; the chart's serve FORM renders the config-flag ones from `RADIANCE_*` env,
`charts/radiance/values.yaml` OPTIONAL arms [R]):

| knob | accepted values | effect on THIS refusal |
|---|---|---|
| `--placement` / `RADIANCE_PLACEMENT` | **`all_vram` \| `layer_offload` \| `expert_tiered` \| `auto`** (`strategy_parse` planner.cpp:66-73) — those four, nothing else | NONE. `pin_mapped` precedes the strategy and `preplaced()` makes every strategy skip the unit. Expert tiering moves ROUTED EXPERTS, not a host-only op's weights. |
| `--host-pool-mib` / `RADIANCE_HOST_POOL_MIB` | model total, split by tp (`N / --tp` each) | NONE. The mapped tier is charged to no pool by design; a pool cannot receive a unit the planner pinned first. |
| `--ngram-placement` / `RADIANCE_NGRAM_PLACEMENT` | `auto \| vram \| ram [\=DIR] \| disk [\=DIR]` | NONE for hc_norm (different unit). Only moves the 19.07 GiB table. |
| `--embedding-placement` | `ram` (default) \| `vram` (`auto` was REMOVED, config.cpp:434-437) | NONE; already `ram [auto]` (970 MiB pinned). |
| `--vision-tower-placement` | `vram` (default) \| `ram` | NONE; already `vram [auto]` (852 MiB). |
| `--weights-disk-tier` (file tier) | flag | WORSE — the SSD branch of the same check refuses a non-direct, non-relaid unit, and `weight_file_relaid` is false for `widen` (rad_core.h:626-632). |
| `--draft-expert-placement` (`auto\|host`), `--copyless-residents`, `--expert-pin-top/-split/-profile`, `--kv-resident`, `--prefix-cache-mib/-host-mib/-ttl`, `--gpu-headroom-mib`, `--gpu-memory-mib`, `--host-headroom-mib` | per help text | NONE; none touches a preplaced unit. |
| **`RADIANCE_HC_QUANT_E4M3=1`** (process env; `getenv` in arch + builder) | `1` or unset | **FIXES IT.** Declares the mixing matrices E4M3 ⇒ `mix:"e4m3"` ⇒ libr3d's `hc_read_e4m3`/`hc_write_read_e4m3` device rows match (`n % 512 == 0` → 2048 ✓, `lowrank % 64 == 0 && ≤ 512` → 256 ✓, `hc 2..4` ✓) ⇒ hc_write_read gets a DEVICE kernel ⇒ no host-only op ⇒ hc family lands in the weights pool and is widened there. |
| **`RADIANCE_HC_WRITE_READ=0`** (process env, qwen4exp arch) | `0`, or unset = ON | **FIXES IT.** `hc_wread_on()` false ⇒ `declare_wread` never runs ⇒ no `hc_write_read` op exists ⇒ `w_norm/w_down/w_up/w_inj` keep `device_ok_` (rows `hc_read_bf16` + `hc_write_bf16` DO exist in libr3d) ⇒ weights pool, widened there, **zero numerics change**. |

**There is NO `--hc-*` / `--hyper-connection-*` / `--ple-*` / mapped-tier flag in 2.7.0** — the full
option dump contains no `--hc-…` name, and the two HC switches above are environment variables read
directly by the engine process, not config keys [S125][S131]. Repo consequence: no serve FORM arm is
possible or needed (`exec radiance --config "$cfg"` inherits the container env — verified: no
`env -i`, no `unset` anywhere in the FORM), BUT the suite's single-source env law
(`test_c03_generic_shell.py:475-497`: "extra (second-channel or unmapped)" + `unmapped = [k for k in
got if k.startswith(R.ENV_PREFIX) and k not in R.ENV_TO_FLAG]`) REDDENS any `RADIANCE_*` name
outside the ruled contract → the wave must add an **engine-env (passthrough, no flag) class** to
`radiance_testlib.py` with its own teeth. A "helpful" `--hc-write-read` opt arm would be a lie: no
such flag exists. And **`NGRAM_PLACEMENT=ram` is not even a candidate**: a 19.07 GiB pinned copy
inside this pod's 40 GiB cgroup is the D30/D36 PIN-law class this ticket already refused — and it
does not touch hc_norm at all.

### R13.3 Q3 — who runs qwen4exp now; pack/doc serve examples; #989; upstream state

- **Pack card serve example for OUR exact file** (`StillDeadcode/qwen4-35b-a3b-iqr-v4`,
  `qwen4-35b-a3b-iq4r-v4-df2.rad`, 40.52 GiB, est. VRAM ~21.5 GiB) [S126]:
  ```yaml
  models:
    qwen4-35b-a3b:
      model: /models/qwen4-35b-a3b-iq4r-v4-df2.rad
      tp: 1
      max-model-len: 1048576
      kv-cache-dtype: i8
      ngram-placement: disk
      checkpoint-slots: 32
      num-speculative-tokens: 3
  ```
  **No `placement`. No `host-pool-mib`.** The lane's authoring matches the card (spec 0 is our R12
  move), and the card is an RDNA4/R9700 story — as written it cannot boot on RDNA3. The card also
  states "Needs radiance 2.6.0 or newer" and "**Pure BF16 hyper-connection mixers**
  (`*_hc_down.weight`, `*_hc_up.weight`)" — the premise of this refusal, from the pack itself.
- **`docs/QWEN4-35B.md`**: conversion/calibration/quality only — no serve block, no placement or
  host-pool guidance; its only serve-side sentence is the dated `Set num-speculative-tokens: 2 …
  rather than leaving it at auto` (already superseded for `…-df2` packs by R9/R10) [S125].
- **`#989` verbatim** (their gfx1100 stack; "Built `docker/build.sh -t gfx1100 -j 8`") [S129]:
  "tp 1, int8 KV, greedy. **Qwen4 places 18.53 GiB of weights on card plus a 3.19 GiB KV pool; the
  rest in the pinned host pool.**" — their on-card figure ≈ our post-fix ~18.7 GiB (18.04 + the
  ~0.6 GiB hc family), i.e. **their hc weights were device-resident: exactly what the fix restores**.
  And: "**`hc_write_read` needs no `RADIANCE_HC_WRITE_READ=0` knob once #866's guard is in: the pair
  runs unfused and the model still serves at the speeds above.**" — upstream's own reporter names our
  byte. Numbers: official container 25 s load, 142.9 tok/s short decode, 95.9 tok/s at 8K, needle
  found; davetha's container 169.9/105.4. Finding 2 also: "#934 alone stops at `hc_write_read`
  (72×, then prefill needs `qsa_score`/`hc_write` M=2048 and `attn_paged` h256 gqa8 block_size=4)".
  **No hc_norm / mapped-tier line appears anywhere in their report**, and the maintainer's last
  comment is "This issue has been fixed and the fix will be released with the next update" (= 2.7.0).
- **Known-issue search: nothing.** Codeberg exposes no issues-search endpoint (`/issues/search` →
  HTTP 404 [S129]), so the negative is a walk of the 50 most recent open+closed issues: no `hc_norm`,
  `mapped tier`, `widened`, `wrong phase` or `ffn_hc_norm` report. Nearest titles: **#995 open**
  "2.7.0: Flash-Next prefill about a third slower than 2.6.0 on dual R9700 (tp 2, expert_tiered)",
  and closed #964 / #973. **Nothing is published after the tag**: `commits?sha=main` head is
  `d6be929d09 "Radiance 2.7.0" 2026-12-08T18:06+01` = the tag commit itself, zero commits after it,
  no 2.7.1 tag and no nightly channel [S129] (re-read today; same reading as R12 [S106][S107][S108]).
  `pulls/{860,866,869,870,934}`: 860/866/869/870 `state: closed, merged: false` (#866 = "arch: guard
  optional hc_write_read with `rad_op_declared` and `RAD_OP_OPT`"), #934 `open` — i.e. the tag took
  those rows only PARTIALLY (libr3d got `hc_read_bf16` but not `hc_write_read_bf16`).

### R13.4 Q4 — healthy-lane contrast (the answer is NOT "expert_tiered")

- `arch/qwen4exp_fp8` serves **both** Qwen3.8-Flash-Next and Qwen4-35B-A3B (`model_type: qwen4_moe →
  qwen4exp`; ARCHITECTURES.md:14 — "the same architecture at hidden 2048, 40 layers, 256 experts")
  [S125], so the healthy `radiance-long-context` lane IS this architecture and DOES carry
  `ffn_hc_norm` tensors. It escapes for TWO independent reasons: (i) it runs on the **R9700 /
  gfx1201 → libr4d**, which registers `hc_write_read_bf16` [S121], and (ii) its pack stores the
  mixing matrices as **E4M3** ("…the lm_head int8; **hyper-connection mixing matrices E4M3**";
  recipe `*_hc_down.weight rtn codes=fp8_e4m3 group=128 scale=f32`, `*_hc_up … group=80`) [S127] —
  which matches `hc_write_read_e4m3`, a row BOTH libraries have. Either alone prevents the pin.
- Repo bytes [R]: `radiance-long-context` authors `RADIANCE_PLACEMENT: expert_tiered` (:3960) and
  `RADIANCE_HOST_POOL_MIB: "24576"` (:3898) — and per R13.2 those two bytes have ZERO causal bearing
  on this class. **"expert_tiered keeps the hc weights in VRAM/host pool" is FALSE**; `pin_mapped`
  ignores placement entirely. The contrast explains nothing about this refusal.
- The three q27 lanes are `qwen35_fp8`/`qwen35_bf16`, which declare **no hyper-connections at all** —
  grep for `hc_norm` / `HyperConn` / `hyper_connection` in both arch files returns **0 hits** (their
  norms are `input_layernorm` / `post_attention_layernorm`, qwen35_fp8.cpp:458/:1010/:1023).
  `HyperConn` appears only in `deepseek41`, `ernie55`, `glm5next`, `hyv4flash`, `raon1mini` and
  `qwen4exp_fp8`, and `declare_wread` is called ONLY from `qwen4exp_fp8` [S118][S119]. So the 27b
  lanes can never see an `ffn_hc_norm` tensor: **the refusal is qwen4exp-only, and inside qwen4exp
  only on a `^gfx11` card with a bf16-mixer pack** — exactly one lane in this fleet: q435. (And the
  q27 lane authors no placement either, exactly as the record says; that fact is irrelevant here.)
- Carry-forward: any future qwen4exp-rung move onto the W7900 pool inherits this byte, so the lane
  comment should state WHY, not just that.

### R13.5 Q5 — verdict table + ONE recommended wave

| # | repo byte(s) | source evidence | expected placement-print change | risk / cost (1M math) | boot expectation |
|---|---|---|---|---|---|
| **1 (RECOMMENDED)** | `RADIANCE_HC_WRITE_READ: "0"` on the q435 lane | [S119:321-324][S120:3237-3241][S123][S125:335][S129] | `I host-only ops:` line **gone**; `mapped` 19.70 → **~19.07 GiB** (n-gram only); `VRAM 18.04 → ~18.7 GiB`; `mover took … static vram` up ~0.64 GiB | +1 launch per connection at decode steps ≤16 rows (`kHcWreadRows = 16`); **zero numerics change**; the ~0.64 GiB of new statics comes off the KV plane (≈5 % of one full window at ~12.3 KiB/token); if the card cannot fund the statics the engine refuses with the shortfall named [S132] | **Boots past LOAD.** The next unknown is the KV/session ledger and the serve gate, not the tier law (7/10) |
| 2 | `RADIANCE_HC_QUANT_E4M3: "1"` | [S117:208-212][S118:272-282][S120:1661-1665][S125:334] | as #1, **and `hc_write_read` resolves device** (fusion kept) | Quantises the mixing matrices BF16→E4M3 at load = a served-numerics change against a container whose published KL table was measured with BF16 mixers; the arch gate needs `hc 2..4 && n%512==0 && lowrank%64==0 && ≤512` (inferred satisfied: 4 / 2048 / 256) | Boots; halves the HC weight stream (upstream's stated 640→320 MiB/step) — keep as the perf A/B, owner-ruled, NOT the boot byte |
| 3 | `RADIANCE_PLACEMENT: expert_tiered` (clone the lc lane) | [S112:1264-1267][S113:313-315, 89-91] | unchanged; mapped still 19.70 GiB | **Identical crash**, plus a host-pool byte and real pinned-RAM cost; at TP1 with all experts resident it is also the inert-lever class the suite refuses | **Dies at the same line** (9/10) |
| 4 | author / grow `RADIANCE_HOST_POOL_MIB` | as #3 | unchanged | A pool can never receive a preplaced unit; and this lane has no host expert tier to size | **Dies the same way** (9/10) |
| 5 | `RADIANCE_NGRAM_PLACEMENT: ram` (the 19.07 GiB table) | [S112:319-349][S131:854-869] | hc_norm still mapped; only the table tier moves | 19.07 GiB pinned inside a 40 GiB cgroup (D30/D36 PIN-law class) + the engine's `lockable_room` node gate (D32) | **Dies the same way, and worse** (9/10) |
| 6 | `--weights-disk-tier` (file tier) | [S114:626-632][S115:4802-4803] | — | The SSD branch refuses a widened, non-relaid unit for the same reason | refuses (8/10) |
| 7 | nothing repo-side (park) | U-58 clause | — | lane stays `replicas: 0`; the owner's hand-scale dies at the next sync | no boot |

**RECOMMENDED WAVE — one env line (plus the test authority it implies).** On the q435 lane's `env:`
block, after `RADIANCE_NUM_SPECULATIVE_TOKENS` (main @ `services/gpu/prod/values.yaml`:4347-4348):

```yaml
              - name: RADIANCE_HC_WRITE_READ
                value: "0"
```

WHY-comment content: `hc_write_read` has no bf16 device row in libr3d (the `^gfx11` library this
W7900 runs) ⇒ host-only ⇒ `pin_mapped` pins the hyper-connection weights into the container mapping
⇒ the F32-declared / BF16-stored `blk.*.ffn_hc_norm.weight` is widened at load and the mapped tier
cannot widen ⇒ `RAD_E_STATE`. Cite GUIDE.md:335 (the engine documents the switch), #989 (the
reporter's own unfused-pair RDNA3 receipt, 18.53 GiB on card) and RESEARCH §R13. Pair it with
`radiance_testlib.py` work: a `Q435_HC_WRITE_READ = "0"` constant, an engine-env class in the env
contract (name allow-list + `0|1` value teeth + `expected_env` projection — these names map to NO
flag), and the lane's ABSENCES paragraph noting this byte is a process env, not a FORM arm.

**Standing owner question (one line, batched).** Does `replicas: 0 → 1` ride the SAME wave? Git keeps
0 (`origin/main`:4195; `Q435_REPLICAS = 0` in the testlib), the live Deployment is a hand-scale, and
the Application has no automated `syncPolicy`, so the running pod survives only until the next manual
sync re-applies 0. **Recommendation: same wave** — the HC byte exists to buy a boot receipt and a
parked lane prints nothing, and the owner already said "set the scale to 1" (D40's boot-now ruling is
the precedent for a ruled 1 riding its landing commit, dated so the fleet census reads the exception,
not a new default). Conditions to carry: the W7900 is a one-card pool shared with `radiance-q27` and
`radiance-flash-tp1` (both 0 in git) so the switch law (live lane DOWN first) still governs;
`Q435_REPLICAS` and every resting-census/prose leg that reads it move with the byte; and a pre-sync
VRAM-slack read is worth it, since #1 raises the statics floor ~0.64 GiB while U-51's small-bar WARN
keeps card-side capacity an open variable.

**If the wave boots, still owed:** the `kv tiers:` / `pool-backs` receipt (this lane's PROVISIONAL
opener), and the drafter stays OFF (`spec 0`) until a release ships BOTH the libr3d h128-gqa8
windowed attention row (R12) and `hc_write_read_bf16` (this round).

**Upstream ask (only if the owner wants it filed — it is NOT needed to boot).** One paragraph, on
#989 or as a new issue: *"Stock 2.7.0 on gfx1100 refuses to load a qwen4exp container that keeps its
hyper-connection mixing matrices in BF16 (e.g. `qwen4-35b-a3b-iq4r-v4-df2.rad`):
`HyperConn::declare_wread` now declares `hc_write_read` with `mix:"bf16"` (2.6.0 gated it on
`mix_e4m3`), but `libr3d` registers `hc_write_read` only under `cHcReadE4m3`
(`C_IN("mix","e4m3")`, r3d_rows.cpp:3237) while `libr4d` has `hc_write_read_bf16`
(r4d_rows.cpp:4351). The op therefore resolves host-only (libavx `avx_hc_write_read`), `pin_mapped`
puts its operands on the mapped tier, and `blk.*.ffn_hc_norm.weight` — declared F32, stored BF16, so
`w.widen` and `weight_file_direct()` is false — dies the mapped-tier in-place check: `'…' was placed
on the mapped tier, which reads the container where it lies, and its stored form is not the
container's (widened at load)` → `E startup stopped: called in the wrong phase` (RAD_E_STATE), exit
1. `rad_op_declared` guards 'no row for the op', not 'no row matching the declared geometry', so the
#866 guard does not cover this. Two candidate fixes: register `hc_write_read_bf16` in libr3d (the
`cHcRead` row — one line, mirroring libr4d), or make `pin_mapped` treat a non-direct host-only unit
as pool-bound instead of mapping it. `RADIANCE_HC_WRITE_READ=0` is the working workaround and is what
we run."* **Park guidance if the owner declines both:** keep `replicas: 0`, leave the pack staged
(marker-skip ⇒ no re-download), and re-test at the next tag — no repo byte other than #1 or #2 can
boot this.

### R13.6 Contradictions, implications, opens

- **Corrects the dispatch's own premise.** Candidates (a) `expert_tiered` and (b) "host-pool catches
  hc_norm" are FALSE against source (R13.2), and (c) `NGRAM_PLACEMENT=ram` is a different
  (already-refused) problem. Only the two `RADIANCE_HC_*` process envs move the tier at all.
- **Refines R12.9/R12.11.** "Spec 0 → the boot passes the declare gate" stands, and this round
  discharges R12's stated residual ("what is not proven is the rest of the boot") with a named cause
  and a byte. R12's O-b recommendation is now overtaken: the lane has a second, independent blocker.
- **Fleet lesson for bump waves.** A tag bump can change WHICH OPS the arch declares (2.6.0→2.7.0
  dropped `declare_wread`'s `!mix_e4m3` precondition), so a bump-boot receipt must read the
  `host-only ops:` line and the tier table, not merely the absence of `unsupported`. Bank it in the
  wave runbook: "declare PASS + load refusal" is a placement/tier class, not a kernel-holes class.
- **Pack-choice implication (owner-optional, not this wave).** Any q435-rung container whose recipe
  quantises the HC mixers to E4M3 (as the in-tree `data/recipes/qwen4-35b-a3b-iqr-v4.recipe:26-27`
  and the whole flash family do) is immune on RDNA3 by construction; `RADIANCE_HC_QUANT_E4M3=1` is
  the load-time equivalent of that recipe line. Worth a later A/B, not a boot byte.
- **Opens.** O-1: the scout's full plan report / `--debug-placement` tail (expected `DID NOT FIT: N x
  blk.*.ffn_hc_norm.weight … must be read from the container's mapping`) — one read raises R13.1 to
  10/10. O-2: the container's real `qwen4exp.hc_count` / `hc_lowrank` / hidden width (R13.2's e4m3
  gate check is inferred from recipes/docs: 4 / 256 / 2048). O-3: whether the ~0.64 GiB statics rise
  moves the printed session count on the W7900 (the boot print adjudicates, per the standing law).

### R13.7 Sources (round 13; register resumes after [S111] — the real tail; re-read files keep their earlier numbers)

- [S112] https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.7.0/**core/place/planner.cpp**
  (76,976 B, HTTP 200 today). Mapped-tier header :298-306; `Planner::pin_mapped` :307-365
  (`host_only`/`stored` :311-318, `Tier::Mapped` + `Site::Host` + reason :326-330, unfit note
  :350-357, "grouped with a weight only a host kernel can read" WARN :358-363); `resolve_sites`
  :149-176 (`device_ok` cleared per operand :162-168; host-only-op rationale :145-148);
  `weight_footprint` :180-283 (mapped excluded from statics :220-253); `strategy_parse` /
  `strategy_name` :59-73; `assign_all_vram` :577-595 (preplaced skip :579-581, `RAD_E_NOMEM`
  shortfall note :586-592); tiered fill skips preplaced :731-794; `note_unfit` :874-899; plan() order
  `resolve_sites → build_units → pin_mapped → build_classes` :1264-1267; report `DID NOT FIT` block
  :1488-1496.
- [S113] …/v2.7.0/**core/place/planner.h** (27,941 B). `MoveUnit::preplaced()` :89-91; `pinned` /
  `host_forced` :85-91; `file_direct` :100-105; **`mapped_unit()`** :313-315 (verbatim
  `return host_only && (direct || !host_backend);`); `host_ok_` / `device_ok_` :329-331;
  `assign_all_vram` / `assign_expert_tiered` :345-347; `Plan::ngram_copy_*` :251-256.
- [S114] …/v2.7.0/**core/rad_core.h**. `weight_plane_bytes` :260-264; **`weight_file_direct`**
  :266-272; `weight_file_relaid` :626-632 (returns false for `widen`).
- [S115] …/v2.7.0/**core/engine_bringup.cpp** (400,617 B). `miss_report` host-only line :138-147;
  host-site-execution line :147-161; **the refusal :4795-4812** (sidecar variant :4795-4801, the
  Mapped/SSD condition :4802-4803, the `(widened at load)` argument list :4806-4810, `return
  RAD_E_STATE` :4811); mapped-tier publish path :4827-4841; `w.tier/site/slab_slot` copied from
  `Plan::weight[]` and `file_offset` set :4778-4792.
- [S116] …/v2.7.0/**abi/rad_types.h** :38 (`RAD_E_STATE = -16, /* called in the wrong phase */`) and
  :76 (`case RAD_E_STATE: return "called in the wrong phase";`).
- [S117] …/v2.7.0/**core/build/rad_builder.cpp** (166,238 B). widen / narrow / `RADIANCE_HC_QUANT_E4M3`
  detection :203-223; identity + `stored_dtype`/`stored_bytes` :256-267; **`Builder::op_declared`**
  :934-945 (device filter, `rows_for(op)` emptiness only); `rad_op_declared` :3060-3063; unresolved
  optional op → null handle :928-932.
- [S118] …/v2.7.0/**arch/common/rad_block_hc.h** (34,153 B). `Src {norm, mix_down, mix_up, inject_w}`
  :105-110; mixing dtype read :262-271; `RADIANCE_HC_QUANT_E4M3` gate :272-282 (`c.hc 2..4 &&
  n_embd % 512 == 0 && lowrank % 64 == 0 && lowrank <= 512`); **`w_norm` declared `RAD_F32`**
  :284-285; operand list :300-301; `hc_read` declare incl. `RAD_STR("mix", mix_e4m3 ? "e4m3" :
  "bf16")` :319-329; `declare_wread` :422-446 (guards `rad_op_declared` + `RAD_OP_OPT`, operands
  `{w_norm, w_down, w_up, w_inj}`).
- [S119] …/v2.7.0/**arch/qwen4exp_fp8/qwen4exp_fp8.cpp** (156,850 B). `kHcWreadRows = 16` :319-320;
  **`hc_wread_on()` reading `RADIANCE_HC_WRITE_READ`** :321-324; hc geometry from
  `qwen4exp.hc_count` / `hc_lowrank` :606-612; `declare_wread` call sites :1541-1544 (`hc_mix`,
  `l > 0`) and :1678-1679 (`hc_ffn`); hc weight maps :1529 (`attn_hyper_connection.hc_norm.weight` →
  `hc_attn_norm.weight`), :1658 (`mlp_hyper_connection…` → `hc_ffn_norm.weight`), final mixer
  :1774-1786.
- [S120] …/v2.7.0/**libr3d/r3d_rows.cpp** (263,663 B). `cHcPlain` :1640-1642; `cHcRead` :1656-1660
  (`C_IN("mix","bf16")`); `cHcReadE4m3` :1661-1665 (`C_DIV("n",512)`, `C_DIV("lowrank",64)`,
  `C_LE("lowrank",512)`, `C_IN("mix","e4m3")`); rows `hc_enter_bf16` :3195, `hc_write_bf16` :3201,
  `hc_project_bf16` :3207, `mtp_enter_bf16/e4m3` :3213/:3219, **`hc_read_bf16` :3225**,
  `hc_read_e4m3` :3231, **`hc_write_read_e4m3` :3237-3241 — the ONLY `hc_write_read` row in libr3d**
  (`grep -c 'ROW_DEV_NOTUNE("hc_'` = 6; no bf16 fused row).
- [S121] …/v2.7.0/**libr4d/r4d_rows.cpp**. `cHcRead` :1431-1435; `hc_read_bf16` :4339,
  `hc_read_e4m3` :4345, **`hc_write_read_bf16` :4351-4355** (`R4D_PRIO_ONLY, cHcRead,
  r4d_rad_hc_write_read`), `hc_write_read_e4m3` :4357-4360; row-name census :5936-5937.
- [S122] …/v2.7.0/**libr3d/CMakeLists.txt** :11-31 ("libr4d is the kernel library for gfx12, libr3d
  for gfx11"; `rad_plugin_gpu_targets(R3D_GPU_TARGETS "^gfx11")` — `^gfx11` matches gfx1100 …
  gfx1151 and `gfx11-generic`) and …/**libr4d/CMakeLists.txt** :1-20 (`"^gfx12"` only).
- [S123] …/v2.7.0/**libavx/avx_registry.cpp** (58,459 B): `ROWL("avx_hc_read", "hc_read", …)` :125,
  `SIMPLE("avx_hc_write", …)` :129, **`ROWL("avx_hc_write_read", "hc_write_read", …)` :131-134** —
  the host row that makes the op resolvable-but-host-only on gfx1100. The SAME file at **v2.6.0**
  has `hc_read` :124 and `hc_write` :128 only — NO `hc_write_read` row.
- [S124] …/raw/tag/**v2.6.0**/arch/common/rad_block_hc.h :421-433 — `declare_wread` began
  `if (!c.inject || !mix_e4m3 || !inj_prev_ || …) return RAD_OK;` and hardcoded `RAD_STR("mix",
  "e4m3")`; plus …/raw/tag/v2.6.0/libr3d/r3d_rows.cpp — **zero** `hc_*` rows
  (`grep -c '"hc_read"\|"hc_write_read"\|"hc_write"'` = 0). The 2.6.0→2.7.0 delta is the regression
  surface for R13.1's last paragraph.
- [S125] …/v2.7.0/**docs/GUIDE.md** :334 (`RADIANCE_HC_QUANT_E4M3=1: opt-in load-time
  BF16-to-E4M3 quantisation for hyper-connection hc_read weights`) and :335
  (`RADIANCE_HC_WRITE_READ=0: disable the fused hc_write_read hyper-connection op in qwen4exp_fp8
  (enabled by default)`); :330-340 the env/troubleshooting block (no `--hc-*` flag);
  **docs/ARCHITECTURES.md** :14 (qwen4exp_fp8 ↔ `qwen4exp`/`qwen4_moe`, "Qwen3.8-Flash-Next MoE and
  Qwen4-35B-A3B … the same architecture at hidden 2048, 40 layers, 256 experts"); **docs/QWEN4-35B.md**
  (full text read: convert/calibrate/KL + "On one R9700 at tp 1 … Set num-speculative-tokens: 2";
  no serve block, no placement/host-pool); **docs/PLUGIN.md** :74 (the mapped tier named as "a table
  read in place from the container").
- [S126] https://huggingface.co/StillDeadcode/qwen4-35b-a3b-iqr-v4/raw/main/README.md (the q435 pack
  card, read today): "Pure BF16 hyper-connection mixers (`*_hc_down.weight`, `*_hc_up.weight`)"; the
  file table row `qwen4-35b-a3b-iq4r-v4-df2.rad | 40.52 | ~21.5`; "Needs radiance 2.6.0 or newer";
  the Serve yaml quoted in R13.3 (tp 1, 1048576, i8, `ngram-placement: disk`, `checkpoint-slots: 32`,
  `num-speculative-tokens: 3`; NO placement, NO host pool); "Rungs up to iq5r-v4 … fit comfortably on
  a single 32 GB card".
- [S127] https://huggingface.co/StillDeadcode/qwen3.8-next-flash-iqr-v4/raw/main/README.md +
  `qwen4exp-iqr-v4.recipe` (the fleet's flash pack): "…the lm_head int8; **hyper-connection mixing
  matrices E4M3**"; recipe `*_hc_down.weight rtn codes=fp8_e4m3 group=128 scale=f32`,
  `*_hc_up.weight rtn codes=fp8_e4m3 group=80 scale=f32`. Repo side:
  `data/recipes/qwen4-35b-a3b-iqr-v4.recipe:26-27`, `data/recipes/qwen4-35b-a3b-iq8r.recipe:3`
  ("hidden 2048, 40 layers, 256 experts of 512 at top-8, **hc_lowrank 256**"),
  `qwen4moe35b-w4nl64-i8-gptq.recipe:14` ("hc_lowrank is 256, not 320"), and every `qwen4exp-*.recipe`
  (all E4M3 for `*_hc_down`/`*_hc_up`).
- [S128] …/v2.7.0/**arch/qwen35_fp8/qwen35_fp8.cpp** and **arch/qwen35_bf16/qwen35_bf16.cpp** — grep
  `hc_norm|HyperConn|hyper_connection` = **0 hits** in both (norms are `input_layernorm` /
  `post_attention_layernorm`, qwen35_fp8.cpp:458/:1010/:1023); `grep -c HyperConn` across `arch/*`:
  qwen4exp_fp8 24, every other arch 0; `declare_wread` call sites exist only in `qwen4exp_fp8`.
- [S129] Codeberg API reads today: `commits?sha=main&limit=8` → head `d6be929d09 "Radiance 2.7.0"
  2026-12-08T18:06+01:07`, behind it `9daa52a91e` (docs) and `63965a4e2c` (2.6.0) ⇒ **zero commits
  after v2.7.0**; `issues?state=all&limit=50` → no hc_norm / mapped-tier / widened / wrong-phase
  title, nearest **#995 open** ("2.7.0: Flash-Next prefill about a third slower than 2.6.0 on dual
  R9700 (tp 2, expert_tiered)") and closed #964/#973; `issues/search?q=…` → **HTTP 404** (no search
  endpoint ⇒ the negative results are list-walks, not searches); `issues/989` + `/comments` (quotes
  in R13.3; StillDeadcode 2026-12-08T21:16+01 "This issue has been fixed and the fix will be released
  with the next update"); `pulls/{860,866,869,870,934}` → 860/866/869/870 `state: closed,
  merged: false`, #934 `open`.
- [S130] https://codeberg.org/roblem/radiance/raw/branch/rdna3-934-stack/**libr3d/r3d_rows.cpp**
  (285,124 B, HTTP 200): `hc_read_bf16` :3537, `hc_read_e4m3` :3543, `hc_enter_bf16` :3549,
  `hc_write_bf16` :3555, `hc_project_bf16` :3561 and **no `hc_write_read` row at all**; that branch's
  `libavx/avx_registry.cpp` also has no `hc_write_read` row (grep = 0). Explains why #989's tree
  never hits the mapped-tier pin: `rad_op_declared` answers false, so the op is never declared.
- [S131] …/v2.7.0/**core/config.cpp** (130,440 B). `--placement` :971-977 (`all_vram | layer_offload
  | expert_tiered | auto`); `--host-pool-mib` :822-830; `--host-headroom-mib` :832;
  `--embedding-placement` :834-840 with its parser's "`auto` was removed" :434-437;
  `--vision-tower-placement` :841-849; `--ngram-placement` :854-869
  (`auto|vram|ram|ram=DIR|disk[=DIR]`); `--weights-disk-tier` :871-875; `--copyless-residents` :1022;
  `--draft-expert-placement` :1691-1697; the complete option dump contains **no `--hc-*` name**;
  `getenv` in this file only for `--api-key-env` :524, `RADIANCE_HOME` :1808 and `RADIANCE_KERNELS`
  :1814 ⇒ the HC switches are arch/builder process env, never config keys.
- [S132] …/v2.7.0/**core/mem/vram_budget.h** :18-45 — "Static weights come off the top … They are a
  floor, not a share … If they do not fit, startup refuses with the shortfall named", plus the
  `mapped_unit` cross-reference at :43. Backs R13.5's cost note (new statics trade against the KV
  plane, and an unfundable statics floor is a loud refusal, never a silent stall).
- Repo [R], read this session (coord worktree `cf-161-chore-update-radiance-1`, HEAD `5b764fed2`;
  `origin/main` = `5b968ceb7` over `68a5eba6f` "fix(gpu): q435 spec 0 — boot the lane (drafter row
  absent until 2.7.1)"): `services/gpu/prod/values.yaml` — the q435 lane authors `RADIANCE_MODEL_PATH
  / KV_CACHE_DTYPE / SERVED_ID / TP / MAX_MODEL_LEN / NGRAM_PLACEMENT(disk) / PREFIX_CACHE_MIB(16384)
  / PREFIX_CACHE_TTL(0) / NUM_SPECULATIVE_TOKENS` and **no `RADIANCE_PLACEMENT`, no
  `RADIANCE_HOST_POOL_MIB`, no `RADIANCE_HC_*`** (worktree :4229-4245; main :4235-4348);
  `replicas: 1` in this worktree (:4128) vs **`replicas: 0` on main (:4195)**;
  `radiance-long-context` authors `RADIANCE_HOST_POOL_MIB "24576"` (:3898) + `RADIANCE_PLACEMENT
  expert_tiered` (:3960); `radiance-i4r` the same pair (:1872/:1916); `radiance-flash-tp1`
  `expert_tiered` + `host-pool 43000` (:2667/:2669); the three q27 lanes author neither.
  `charts/radiance/values.yaml` — image `tag: "2.6.0"` here (:484) vs **`"2.7.0"` on main**; serve
  FORM REQUIRED guards (:242-246) and the OPTIONAL `opts` arms (:288-340 — ten arms, none HC);
  `exec radiance --config "$cfg"` (:368) ⇒ container env reaches the engine unscrubbed (no `env -i`,
  no `unset` in the FORM). `charts/radiance/tests/test_c03_generic_shell.py:475-497` — the
  single-source env leg and its `unmapped` assertion; `charts/radiance/tests/radiance_testlib.py` —
  `ENV_PREFIX` / `ENV_REQUIRED` / `ENV_OPTIONAL` / `ENV_TO_FLAG` / `expected_env` /
  `lane_authored_env_names` (worktree :1657, :1895-2000; main :1926-1951) and the `Q435_*` block
  (main :1284-1336: `Q435_REPLICAS = 0` :1325, `Q435_NUM_SPECULATIVE_TOKENS = "0"` :1301,
  `Q435_PACK` :1288-1293).
- [M] the coord's round-13 brief, verbatim evidence (pod `gpu-radiance-q435-5c6748fb57-ljffr`,
  radiance 2.7.0, deterministic, previous==current): `I declare: 1594 ops, 42205 weights, 271
  buffers, 8 KV groups`; `attn_paged_gate_had_quant → attn_decode_ghq_h256_gqa8_bs4_i8`; NO
  `unsupported` anywhere; `--placement all_vram [auto] — 18.07 GiB of weights fit the 18.12 GiB
  weights pool`; `I placement: n-gram table (19.07 GiB) disk: as asked`; `--embedding-placement ram
  [auto]` (970 MiB); `--vision-tower-placement vram [auto]` (852 MiB); `I host-only ops: hc_write_read
  resolved a host kernel and no device one, so the planner places that op's arithmetic on the host
  and its weights in the container's mapping. Not a hole.`; `I mover: 0 slab slots, 1 pinned pool
  slots, 18.07 GiB static vram`; `I load: rank 0, mover took 18.07 GiB, weights pool 52.47 MiB free
  of 18.12 GiB`; `E rank 0: 'blk.0.ffn_hc_norm.weight' was placed on the mapped tier, which reads the
  container where it lies, and its stored form is not the container's (widened at load)` → `E startup
  stopped: called in the wrong phase` → exit 1 (~4 s); `weights by tier VRAM 18.04 GiB, host pool
  970.00 MiB, container on disk 0 B, mapped 19.70 GiB (rank 0)`; lane env census (MODEL_PATH
  iq4r-v4-df2, KV i8, TP 1, MAX_MODEL_LEN 1048576, NGRAM_PLACEMENT disk, PREFIX_CACHE_MIB 16384,
  TTL 0, SPEC 0, no RADIANCE_PLACEMENT authored); cgroup 40 GiB, NOT OOM, node RAM fine.

### R13.8 Confidence per finding (peer review)

| Finding | Class | Conf. | Weakest point / what raises it |
|---|---|---:|---|
| hc_norm is F32-declared, BF16-stored ⇒ `w.widen` ⇒ not container-direct | SOURCED (`rad_block_hc.h:284`, `rad_builder.cpp:203-222`, `rad_core.h:266-272`) + the engine's own `(widened at load)` string [S112-118][S126][M] | 10/10 | That text is emitted from exactly one branch; no inference involved. |
| It reached the mapped tier because `hc_write_read` is host-only (libr3d has no bf16 fused row) | SOURCED (`r3d_rows.cpp:3237` vs `r4d_rows.cpp:4351`; `avx_registry.cpp:131`; `pin_mapped`; `mapped_unit`) + the printed `host-only ops: hc_write_read` [S115][S118-123] | 10/10 | Printed line, row census and pin code agree; the 0.63 GiB mapped residual and the `ffn`-not-`attn` naming corroborate independently. |
| No `--placement` / host-pool / ngram value can move it (pin precedes strategy; `preplaced()`) | SOURCED (`planner.cpp:1264-1267, 579-581, 731-739`; `planner.h:89-91, 313-315`) [S112][S113] | 10/10 | Code path, not behaviour inference. |
| `RADIANCE_HC_WRITE_READ=0` boots it (pair unfused, zero numerics change) | SOURCED (`qwen4exp_fp8.cpp:321-324`, GUIDE.md:335) + [S129]'s unfused-pair gfx1100 receipt at 142.9 tok/s + [S130] (their tree never declares the op) | 9/10 | Nobody has run THAT env on stock 2.7.0 — #989 reaches the identical state by having no row at all. A boot raises it to 10/10; residual risk is only "what is the next gate". |
| `RADIANCE_HC_QUANT_E4M3=1` would also boot it | SOURCED (`rad_block_hc.h:272-282`, `rad_builder.cpp:208-212`, `r3d_rows.cpp:1661-1665`); gate values INFERRED (4 / 256 / 2048 from recipes+docs) | 7/10 | `hc_count`/`hc_lowrank` are container metadata, unread here; if the gate fails the byte is INERT — the class the suite refuses. |
| The 2.6.0→2.7.0 delta (`!mix_e4m3` precondition dropped) is why the class surfaced at the bump | SOURCED (v2.6.0 vs v2.7.0 `rad_block_hc.h`, `libavx/avx_registry.cpp`, `libr3d/r3d_rows.cpp`) [S123][S124] | 9/10 | 2.6.0 could never be observed booting this file (declare died on the MoE rows), so "could not occur there" is source-based, not receipt-based. |
| No upstream issue or commit fixes this; nothing published after v2.7.0 | SOURCED (Codeberg commits/issues/PRs APIs; `issues/search` 404 ⇒ list-walk) [S129] | 8/10 | Negative from a 50-issue walk plus a dead search endpoint; a tag published tomorrow moves it. Re-check `tags` + Docker Hub before any "is it out yet". |
| Long-context / i4r / fn are immune via chip (libr4d `hc_write_read_bf16`) AND pack (E4M3 mixers); the q27 lanes carry no hc tensors at all | SOURCED [S121][S126][S127][S128] + repo bytes [R] | 9/10 | The flash pack's mixer format is read from its card/recipe, not from the served container's tensor table. |
| Cost of the fix: ~0.64 GiB statics move mapped→VRAM, the KV plane gives up the difference; +1 launch/connection at decode ≤16 rows | SOURCED (`weight_footprint`, `vram_budget.h`) + ARITHMETIC on the print's tier figures [S112][S132][M] | 8/10 | The byte estimate comes from geometry (hc 4, lowrank 256, n 2048) landing on the print's 0.63 GiB; the boot print adjudicates. |
| Same-wave `replicas: 1` is the right call | [I] on the owner's "set the scale to 1" + D40's precedent + no `syncPolicy` [R] | 7/10 | Owner's decision; the one-card W7900 pool law (q27 / flash-tp1) must be honoured at the sync either way. |

## ROUND 14 (2026-12-09): served-but-looping — router probe waves + non-stopping degenerate prompt

### R14.0 TL;DR (round 14)

1. **The router is NOT the caller — there is no llama-swap probe to switch off.** The running
   binary is llama-swap **v265 / commit `d1e743f`** (its own `/api/version`; the image tag says
   `unified-vulkan-266`) [S133]. Grep of that exact commit — and of tags v266 and `main` (v280)
   — finds **no test-generation, no watchdog, no probe-prompt, no self-issued chat completion**:
   the only requests llama-swap originates are `GET checkEndpoint` (default `/health`) and
   `GET /v1/models` catalog reads [S134][S135]. So **no config key can disable it, because the
   feature does not exist** — and per-model probe-disable (Q1's ask) is not a thing in this
   router.
2. **Live proof the waves bypass the router's request path**: the wave of 16 q435 requests that
   died at `107.86 s` left **no access-log line** in the router (longest logged request 40.02 s,
   all `200`), and the router's activity store holds **0 rows** for `qwen4-35b-radiance` against
   **112 rows** for the long-context peer over the same window [S139][S140]. The router logs every
   request except `/wol-health|/api/performance|/metrics` prefixes [S136], so a proxied chat POST
   always leaves a line. `/running` is `[]` — the pod has **no child processes** — and the pod has
   exactly one container [S141]. The calls come from the llama-swap pod's network namespace
   (`10.42.0.195`) without going through its HTTP server; **who exactly, source cannot settle**
   (see R14.6, owner leg named there).
3. **The token burn is engine-side and self-limiting at the router's deadline**: `max_tokens=256000`
   in the engine line is NOT the caller's number and NOT llama-swap's default — no llama-swap code
   path writes `max_tokens` unless a filter does [S134][S137] — so it is radiance's own default for
   an omitted `max_tokens` at `--max-model-len 1048576` (1024000/4; R14.2). The probe omits
   `max_tokens`; that is the whole reason one runaway turn costs 15–25 k tokens.
4. **Kill switch 1 (router, zero cost to real traffic)** — `peers.radiance-q435.filters.setParams`
   gains the **soft** key `"max_tokens?": 2048`. `?` = *set-if-undefined* (issue #1052): applied
   only when the request body does not carry the parameter [S137][S138], so a real client that
   sends `max_tokens: 32000` is untouched, while every probe that omits it self-limits at 2048.
   Byte + placement in R14.4.
5. **Kill switch 2 (engine)** — radiance-side stop/sampling knob: see R14.2 verdict (docs
   prescription for `qwen4exp` chat + `--reasoning-effort-budgets`), byte in R14.5.
6. **Verdict on the owner's real question** ("does the runaway threaten real requests?"): **yes,
   conditionally, and it is already doing it** — while a wave holds all `--max-num-seqs 8` slots,
   a real q435 turn queues (the wave's own tail shows `gen=0 … ttft=-`: requests that never got a
   slot), and the hop's `responseHeader: 1800` means a queued real request waits up to 30 min
   before the router gives up. Real traffic that we OBSERVED finishing was traffic to the
   long-context peer, not to q435. Boundary conditions in R14.5.

### R14.1 Q1 — the router-side probe: what it is, and what key would tame it

**Answer: nothing in llama-swap does this; the ask has no key.** Verified three ways.

*(a) The deployed binary.* `GET /api/version` on the live router answers
`{"build_date":"2026-10-14T08:30:34Z","commit":"d1e743f","version":"v265"}` [S133] — one release
*behind* the `unified-vulkan-266` tag the image is named after, which is the same content-mutable
tag behaviour cf-bug-llama-swap-echo-proxy-port recorded for `unified-vulkan-262` [R].

*(b) That commit's source.* Grepping the whole tree at `d1e743f` for
`testgeneration|test_generation|TestPrompt|probe|warmup|smoke|sanity|dummy request` returns, in
server code, only `internal/capcompat` **capability probers**, and those are documented and coded
as GET-only: `capcompat.Client.GetBody/GetJSON` issue `http.MethodGet` [S134]. Enumerating every
outbound call in the server package of that commit:

| Call site | Method | Purpose |
|---|---|---|
| `internal/process/process_command.go:628` | GET `checkEndpoint` | "is the child up" gate; default `/health`, set to `"none"` to skip [S134] |
| `internal/capcompat/capcompat.go:272` | GET | capability probe of a *local* upstream (`/props`, `/v1/models`) [S134] |
| `internal/router/peer_catalog.go` | GET | peer `/v1/models` catalog read [S135] |
| `internal/server/api.go` | GET `/` | internal shutdown drain request [S135] |

The only code in the repository that **constructs** a chat-completion body is `cmd/` tooling that
is not the server: `cmd/misc/benchmark-chatcompletion` (`max_tokens:100`, non-stream, a fixed
9-word prompt) and `cmd/test-concurrency` (`-max-tokens` default 256) [S134]. Neither is a server
feature, neither is started by `run.sh` (the entrypoint maps only
`config|config-dir|listen|tls-*|listen-tailcat|watch-config`, and explicitly refuses to map
`-validate`/`-version`) [S134]. `grep '"messages"'` over the server tree at that commit: **zero
hits** [S134]. Same in v266 and in `main` [S135].

*(c) The live router.* Three independent reads, all negative for the router as caller:

- **Access log** (`logToStdout: proxy,http`, `logLevel: info`): its middleware prints **one line
  per request** — including client-abandoned ones, which it marks 499 — and skips only the
  `requestLogPathSkips` prefixes `/wol-health`, `/api/performance`, `/metrics` [S136]. The last
  400 lines of the running pod contain 0 lines matching the in-flight wave's duration (`107.86 s`)
  while the engine had just printed 16 `done … 107.86s` lines for `qwen4-35b-radiance`; every POST
  line is `200` from `10.0.77.54` and ≤ 40.02 s [S140].
- **Activity store** (`/api/metrics/activity`, SQLite-backed): `?model=qwen4-35b-radiance` → **0
  rows**; unfiltered → 112 rows, all `qwen3.8-flash-next-radiance-long-context`, every one
  `src:"xff:10.0.77.54"` [S139]. Peer traffic IS recorded under the plain model id (the
  long-context lane is also a peer), so the empty result is not a naming artifact.
- **Process table**: `GET /running` → `{"running":[]}` and the pod has a single container `main`
  (no sidecar, no shared-process-namespace companion) [S141].

**What this leaves.** The connections genuinely originate in the llama-swap pod's netns
(`::ffff:10.42.0.195:<ephemeral>`, and `.195` is `gpu-llama-swap-7669c844c8-wnfmc`'s podIP [S141])
but not through its request chain. Since llama-swap's own code is excluded (b) and the pod has no
other supervised process (c), the caller is a process inside that container that the pipeline has
no way to name from outside — **`pod exec` is granted to no MCP tier in this repo**, so naming it
is an owner leg (exact command in R14.6). The overlapping-pod-CIDR alternative (a *dev*-cluster pod
also numbered `10.42.0.195`) is checked and **not supported by the pod inventory**: the dev cluster
has no pod at `.195` and its `default`-ns pods sit at `.2`–`.254` in a visibly different allocation
[S141].

**The two keys the brief asked about, for the record** (both are *router→upstream* health knobs,
neither is the wave):

| Key | Where it goes | What it does |
|---|---|---|
| `checkEndpoint` | per **model** only (`models.<id>.checkEndpoint`), default `/health`, `"none"` to skip | the only self-issued upstream request llama-swap makes for a model it starts [S134] |
| `healthCheckTimeout` | top level (ours: `3600`) | how long to wait for that GET to answer 200 during a load [S142] |

`peers.<id>` entries have **no** `checkEndpoint` and no health prober at all — a peer is a URL, not
a supervised process — so the q435 hop, being a **peer** (`peers.radiance-q435`, rendered at
ConfigMap lines 1214-1221 [S142]), is not probed by llama-swap in any shape. That is the sentence
to carry into the plan: **"turn off the llama-swap probe" is not an available action.**

### R14.2 Q2 — radiance-side docs pass: UNRESOLVED (lane attrition, recorded)
Five research dispatches died silently in this window (three full rounds, one fill, one strict 5-fetch micro) while a concurrent read-only probe completed — dispatch path healthy, research-class workloads failing; retry when lanes recover. Deferred: --reasoning-effort-budgets semantics/recommended chat values; docs sampling for qwen4exp; whether request-level stop lists are honored. Already established WITHOUT docs: the engine auto-adds 248044 as end-of-generation (its own boot line exists to stop 'runs on' for that token); real templated traffic terminates (finish=tool_calls); the runaway is confined to template-less degenerate prompts that OMIT max_tokens, capped by radiance's own context/4 default (R14.0 item 3). The D47 decision does not block on this section (R14.5).

### R14.3 Q3 — repo-side knobs, costed [coord synthesis of R14.0/1]
(a) Router SOFT clamp (RECOMMENDED, zero cost to evidenced real traffic): peers.radiance-q435.filters.setParams gains "max_tokens?": 2048. Soft ? = set-if-undefined (llama-swap #1052 [S137][S138]); observed real clients send explicit max_tokens (opencode lines; healthy shape gen=207), untouched. Runaway wave cost caps ~2,048 tok (~40 s) vs 15-25k (~108-300 s). (b) checkEndpoint 'none': NOT applicable — q435 is a peer, never probed (R14.1). (c) stop-list injection: UNRESOLVED (hinges on R14.2; engine self-handles EOG, may be moot). (d) Authoring max-num-seqs > 8: declined — owner ruled 8 (= fallback, ENV_DEFAULTED/D-20) and (a) bounds waves to seconds. (e) Lowering hop responseHeader 1800: declined as primary — fails clients sooner, doesn't stop waves. (f) Engine byte (reasoning budget/sampling): DEFERRED pending R14.2 retry — no authoring from unverified semantics (depth-2 lesson).

### R14.4 Byte spec for the clamp [coord synthesis]
Home: services/gpu/prod/values.yaml, llama-swap config peers.radiance-q435.filters.setParams (today {'priority?': 0}, ~:936-945). Add "max_tokens?": 2048. Re-pin homes: charts/llama-swap/tests hop-shape constants + evidence/radiance-q435-peers-expected.yaml filter block + golden if it carries filters; grep-the-PHRASE for needle pairs (D33). Boot proof: rendered ConfigMap carries the key; runtime proof: engine req line prints max_tokens=2048 where 256000. No engine env change, no replicas change.

### R14.5 Ranked actions + boundary conditions [coord synthesis]
1. NOW (D47): router clamp (R14.3a/R14.4) — ends token burn + starvation, zero cost. 2. Owner leg (independent): name the caller in the llama-swap pod (R14.6) — root-cause before further configure-around-mystery. 3. DEFERRED: R14.2 retry, engine byte only with cited semantics. 4. PARKED: metrics (R14.7), U-58/2.7.1 drafter depth, U-3 df-check (incl. stranded iq8r-v4), U-51 ReBAR, U-53 sibling A/B. Boundary: runaway threatens real q435 requests WHILE waves live (up to 8 concurrent hold ALL slots; queue-tail gen=0 ttft=-; queued client waits up to 1800 s hop); long-context peer unaffected (112 clean rows). Post-clamp starvation window ~seconds.

### R14.6 Owner legs (exact commands)
1) kubectl -n default exec deploy/gpu-llama-swap -- sh -c 'ps auxww' 2) kubectl -n default exec deploy/gpu-llama-swap -- sh -c 'ss -tnp 2>/dev/null | grep :8000 || cat /proc/net/tcp | head -30' 3) helper named => report cmdline; decision disable vs keep-clamped; crude interim pause: kubectl -n default rollout restart deploy gpu-llama-swap. 4) Optional upstream courtesy (radiance): context/4 default for omitted max_tokens makes omitting clients expensive at 1M ctx — worth a line in the #989-adjacent thread.

### R14.7 Metrics gap (one paragraph, parked)
up{job='radiance'} zero targets despite k8s.grafana.com/scrape annotations and historical radiance:* series in the TSDB (scout, LIVE-Q435-LOOP file): next wave — check whether 2.7.0 needs an explicit metrics flag the serve FORM does not pass (same posture on lc lane = fleet-wide, not q435-specific), and whether the scrape target port/path drifted at the cf-160 relocation. One docs grep + one Application diff; no action this round.

### R14.8 Engine default-sampling keys (research retry, budgeted)

Budgeted retry (hard cap 4 fetches, run 2026-12-08) of the question: which radiance 2.7.0 config keys carry **server-side default sampling** and **default max-tokens** inside the `models.<id>:` scope our chart renders.

**Fetch ledger**
- F1 `docs/OPENAI-API.md` @ `v2.7.0` → **404 — file does not exist on the tag** [S143].
- F2 `docs/` contents listing @ `v2.7.0` (the sanctioned 404-fallback call) → files present: `ARCHITECTURES.md`, `CPU-TAIL.md`, `DIAGNOSE.md`, `DISAGG.md`, `DOCKER.md`, `GUIDE.md` (25.8 kB), `IMPLEMENTATION.md`, `IQR.md`, `KERNELS.md`, `KV-STREAMING.md`, … (listing truncated at the 10 kB read cap; no `OPENAI-API.md`/`QWEN4-35B.md` in the visible alphabetical head) [S144].
- F3 `docs/GUIDE.md` @ `v2.7.0` (first 10 kB) → **hit**: §2 *Configuration (`radiance.yaml`)* carries scope tables `server:`, *Top level*, `memory:`/`cards:`, `scheduler:` and **`models.<id>:` (per-model keys)**; the per-model table's last visible row is ``temp`, `top-p`, `top-k`, `min-p` | model | Default sampler…`` — window cuts mid-sentence [S145].
- F4 HF pack README (`Radiance-Qwen/qwen4-35b-a3b-iqr-v4`) → **refused**: body `Invalid username or password.` (29 B); skipped per plan, not hunted [S146].

**(1) Engine config keys for default sampling** — only four are seen in source, all in the **`models.<id>:`** scope (the exact scope our chart renders), hyphen-spelled, with `temp` — **not** `temperature` [S145]:

| Engine key | Scope | Default (docs col.) | Accepted range | Per-request override | Cite |
|---|---|---|---|---|---|
| `temp` | `models.<id>:` | `model` (= model-card/built-in) | not shown in window [S145] | request `temperature` wins over the server default [I] | [S145] |
| `top-p` | `models.<id>:` | `model` | not shown | request `top_p` wins [I] | [S145] |
| `top-k` | `models.<id>:` | `model` | not shown | request `top_k` wins [I] | [S145] |
| `min-p` | `models.<id>:` | `model` | not shown | request `min_p` wins [I] | [S145] |

`presence_penalty` / `repetition_penalty` / `frequency_penalty` / `seed` are **not seen** as config keys in any fetched window — treated as unavailable, not guessed [S143–S146]. (The `server:` table portion fetched shows no sampling keys either.)

**(2) Server-side default max-tokens: ABSENT-IN-SOURCE/DOCS.** No `max-tokens`/`max_tokens` key occurs anywhere in the fetched GUIDE.md window (server/top-level/scheduler tables + most of the per-model table), and the two planned sampling docs files do not exist on the tag. Caveat: GUIDE.md is 25.8 kB and only 10 kB was fetched, plus unlisted docs exist past the truncated directory listing — "absent" is proven only for the window [S144][S145]. **Consequence: the observed runaway (no client `max_tokens` + reasoning) cannot be hard-capped by these keys — a sampler default never bounds token count; the cap stays client/router-side.**

**(3) Prescribed chat sampling:** none named in any fetched source (no model-specific numbers in the GUIDE.md window; pack README refused; no `QWEN4-35B.md` fetched). No numbers to quote.

**(4) D48 byte proposal (kept to keys actually seen; OPTIONAL class, absent-means-absent):**

```yaml
# inside models.qwen4-35b-radiance: — rendered ONLY when the env is set
temp: <RADIANCE_TEMPERATURE>   # engine key spelling is `temp`
top-p: <RADIANCE_TOP_P>
top-k: <RADIANCE_TOP_K>
min-p: <RADIANCE_MIN_P>
```

Env channel (serve FORM): `RADIANCE_TEMPERATURE` → `temp:`, `RADIANCE_TOP_P` → `top-p:`, `RADIANCE_TOP_K` → `top-k:`, `RADIANCE_MIN_P` → `min-p:`; empty/unset env omits the key entirely, leaving the docs default `model`. Env-name spellings are our choice [I]; key spellings and scope are [S145]. **Rejected-on-absence (do NOT render):** `max-tokens`/`default-max-tokens` (no server key seen), `presence_penalty`, `repetition_penalty`, `frequency_penalty`, `seed`, `temperature` (wrong spelling — `temp`). No doc-prescribed values exist, so the chart ships no values — owner picks them at deploy.

**(5) Boot print to confirm:** on next boot the model-load config dump must show the four sampler values for the lane equal to the rendered ones rather than the `model` fallback — the exact line format is not seen in the fetched window [I]; any per-model line naming `temp`/`top-p`/`top-k`/`min-p` (or a "Default sampler" echo) is the check.

*(Register: [S143] raw@v2.7.0 `docs/OPENAI-API.md` → `Not found.`; [S144] Codeberg contents API `docs?ref=v2.7.0` (GUIDE.md 25 782 B; listing truncated at read cap); [S145] raw@v2.7.0 `docs/GUIDE.md` bytes 1–10 000, §2 Key Reference; [S146] HF raw README refused. All four budgeted fetches used.)*

---

## ROUND 15 (2026-12-09): coding tuning for qwen4-35b-a3b — recommended server-side sampling

**Question:** one defensible `(temp, top-p, top-k, min-p)` recommendation for running `qwen4-35b-a3b`
(the `StillDeadcode/qwen4-35b-a3b-iqr-v4` pack, arch `qwen4exp` / `model_type: qwen4_moe`, base
`Qwen/Qwen4-35B-A3B`) for **agentic coding** on radiance 2.7.0, plus a fallback set. The four keys are
proven engine-accepted at `models.<id>:` scope [S145]; the owner authors whatever we recommend.

### R15.0 TLDR — the verdict

**RECOMMENDED (agentic coding, thinking mode — the model's default):**

| key | value | why |
|---|---|---|
| `temp` | `1.0` | Qwen's own published Thinking-Mode number [S149] — the base model is RL-trained expecting it |
| `top-p` | `0.95` | same card [S149] |
| `top-k` | `20` | same card [S149] |
| `min-p` | `0.0` | same card [S149]; no anti-loop belt needed in thinking mode (pp 0.0 there) |

**FALLBACK (when loops appear, or non-thinking / `reasoning_effort: "off"` runs):**
`temp: 0.7`, `top-p: 0.8`, `top-k: 20`, `min-p: 0.05` — the card's Non-thinking numbers [S149] with
`presence_penalty: 1.5` **replaced** by `min-p: 0.05`, because radiance 2.7.0 has no penalty keys at
`models.<id>` scope [S145][S143–S146] and the card itself says support "varies according to inference
frameworks". The min-p substitution is [I] (see R15.3).

**AVOID:** temp ≤ 0.5 or ≥ 1.3 (near-greedy feeds repetition degeneration on RL'd MoE-reasoning families
[I:9/10]; >1.2 leaves the trained envelope); `top-p` < 0.7 (crushes tool-call tail); `min-p` > 0.1
[eats the low-probability tail tool grammars need] [I:7/10]; hand-porting the card's
`presence_penalty`/`repetition_penalty` into radiance config — keys do not exist there [S145].

**Confidence:** HIGH that the recommended set is the vendor-correct baseline for this exact base model
(direct quote from `Qwen/Qwen4-35B-A3B`, the pack's declared base_model [S147]); MEDIUM on the fallback
min-p belt [I]; the pack card itself ships NO sampler guidance [S148].

*(Skeleton written before further fetches; sections below refined per source.)*

### R15.1 Evidence table (per brief source)

| # | Source (fetched 2026-12-09, live) | What it says | Weight |
|---|---|---|---|
| S-a [S147] | `https://huggingface.co/api/models/StillDeadcode/qwen4-35b-a3b-iqr-v4` (correct org — R14.8's 404 was the wrong path; the *file* that refused then is readable now) | `cardData.base_model: ["Qwen/Qwen4-35B-A3B","RadixArk/Qwen4-35B-A3B-Dflash2"]`, apache-2.0, updated 2026-12-06; 15-rung ladder siblings | fixes the base model = `Qwen/Qwen4-35B-A3B` |
| S-a [S148] | `https://huggingface.co/StillDeadcode/qwen4-35b-a3b-iqr-v4/raw/main/README.md` (3 949 B, read whole) | **NO sampling guidance at all.** Serve example carries only `tp/max-model-len/kv-cache-dtype/ngram-placement/checkpoint-slots/num-speculative-tokens`. Only sampler-adjacent line: "On 2x R9700, `num-speculative-tokens: 3` avoids 256E MoE fan-out and the M=8 tile boundary vs `auto` (7)" — that IS our hardware | sampler authority passes to the BASE card |
| S-b [S149] | `https://huggingface.co/Qwen/Qwen4-35B-A3B/raw/main/README.md` (16 kB) — API-usage tip + §Best Practices 1, verbatim, twice | "Thinking Mode: `temperature=1.0`, `top_p=0.95`, `top_k=20`, `min_p=0.0`, `presence_penalty=0.0`, `repetition_penalty=1.0`" / "Non-thinking Mode: `temperature=0.7`, `top_p=0.80`, `top_k=20`, `min_p=0.0`, `presence_penalty=1.5`, `repetition_penalty=1.0`"; repetition belt: "adjust the `presence_penalty` between 0 and 2 to reduce endless repetition… may occasionally result in language mixing and a slight decrease in model performance"; "support for sampling parameters varies according to inference frameworks"; `reasoning_effort` default `high` (xhigh/high/low/off); agentic caution: "lower reasoning effort does not always reduce overall task completion time… insufficient analysis, more failures, repeated retries"; output-length rec: 262 144 reasoning / 131 072 final. **No separate coding sampler set** — coding runs under the Thinking numbers | PRIMARY |
| S-b2 [S155] | `https://carteakey.dev/blog/local-inference/running-qwen4-35b-a3b-on-an-rtx-4070/` | Independent operator of the SAME base model (Unsloth UD-Q4_K_XL + Q8_0 PLE, Strata): "my real sampling (**temperature 1.0**)"; code probes deliberately **greedy**; draft depth 3 beats 5 once sampled prose joins (acceptance 72→77 %) | corroboration |
| S-c [S151] | `https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.7.0/docs/GUIDE.md` — **FULL 25 782 B fetched** (closes R14.8's 10 kB-window caveat) | `models.<id>` table verbatim: "`temp`, `top-p`, `top-k`, `min-p` — default `model` — Default sampler parameters"; default `model` = model-card/built-in sampler. **No** `presence_penalty`/`repetition_penalty`/`frequency_penalty`/`seed` keys, **no** server default max-tokens anywhere in the full file (`max_tokens` occurs only as request field and inside `reasoning-effort-budgets`). Resolution order: "the model's own value, the server-wide value, the plugin's declared default"; `radiance --config radiance.yaml --check` "prints each model's resolved options and where each value came from", rerun before server start / on reload / on engine start, and it refuses unknown keys | engine authority |
| S-c2 [S150] | `https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.7.0/docs/QWEN4-35B.md` (10 136 B, whole; file DOES exist on v2.7.0 — R14.8's truncated listing hid it past `KV-STREAMING.md`) | Family doc: tokenizer-compat, QSA, TP; **zero sampling numbers** (grep temp/top_p/min_p/penalty/repetition — no hits); says `num-speculative-tokens: 2` "rather than leaving it at auto" (vs pack card's 3-for-2×R9700 — pack is hardware-specific, and [S155] independently found 3 > 5; not our deliverable, noted); `reasoning-effort-budgets` example `high: {min-tokens: 512, max-tokens: 8192}` = the ONLY thinking-token bound at model scope | engine per-family guidance = none |
| S-d [S152] | Codeberg API `/issues/989` + `/issues/989/comments` (re-read: 66-line body + 3 comments) | **Zero sampler mentions** — no temp/top_p/min_p/sampling/penalty/repetition/loop tokens anywhere. Reporter's usage is throughput + needle only. Confirms R14's note: nobody on the thread reported numbers beyond greedy | empty |
| S-e [S153] | searxng → `https://ollama.com/MobiusDevelopment/Qwen4-35B-A3B-Uncensored-A8E4-128K` | Community Claude-Code config for a third-party abliterated repack: "Default sampling: temperature 0.6, top_p 0.95, top_k 20, min_p 0" — llama.cpp-convention floor, NOT vendor numbers; treat as the low-temp edge of the community band | weak (different weights) |
| S-e2 [S154] | searxng → 'radiance qwen4 sampling …' | No radiance-engine sampling discussion exists yet (engine too young) — second search: nothing concrete | empty |

### R15.2 Authoring shapes + boot-print expectation

The four keys render at `models.qwen4-35b-a3b:` (chart env channel `RADIANCE_TEMPERATURE` → `temp:` etc.,
per R14.8 [S145]):

```yaml
models:
  qwen4-35b-a3b:
    temp: 1.0     # top-p: 0.95  top-k: 20  min-p: 0.0
```

Boot print: `radiance --config radiance.yaml --check` — which also runs before the server starts and on
every engine start [S151] — "prints each model's resolved options and where each value came from". The
four lines `temp` / `top-p` / `top-k` / `min-p` will therefore show in that per-model resolved-options
report with source `model` (the model scope) instead of the `model`-card default. Exact line formatting of
that print is NOT byte-established in the fetched window [I]; the docs sentence is the evidence. The known
`model: qwen4exp arch=qwen4exp … ctx` boot line is unaffected. A typo'd key dies at `--check` (refuses
unknown keys), so an authored set cannot silently half-apply.

### R15.3 What the sources did NOT establish (the honest leaps)

1. **Nobody published numbers for THIS pack.** The pack card ships none [S148]; we extrapolate the BASE
   model's published set to the quant — the leap is small ([I]: IQR-V4 measured top-1 agreement 93–96 % on
   the ladder [S148], sampler behavior follows the argmax envelope), but a quantized MoE CAN loop earlier
   than BF16; that is exactly what the fallback set is for.
2. **No coding-specific vendor numbers** — Qwen publishes ONE set per thinking-mode, no coding section
   [S149]. "Coding = thinking set" is [I] from the card's agentic framing + default `reasoning_effort: high`.
3. **The repetition belt cannot be ported**: the card's loop lever is `presence_penalty` (0–2), radiance has
   no penalty keys [S151]. Substituting `min-p: 0.05` in the fallback is **[I], not sourced anywhere** — it is
   the common community tail-trim, untested on this stack. First sourced lever that DOES exist:
   `reasoning-effort-budgets` bounds the thinking leg, and R14 already ruled the runaway cap client-side.
4. **No live measurement on our pods** — recommendation is doc-level; owner authors, boot verifies.

### R15.4 Implications for the plan

- Chunk authoring set: `temp: 1.0`, `top-p: 0.95`, `top-k: 20`, `min-p: 0.0` at the model scope — keys and
  hyphen spellings already proven [S145][S151]. Values from [S149], rendering shapes from R14.8.
- Ship the fallback set as a documented alternative (comment or values knob), not as the default.
- R14's non-stopping runaway is NOT fixed by these keys — sampler defaults never bound token count [R14.8];
  the `reasoning-effort-budgets` row [S150][S151] is the model-scope knob that at least bounds the thinking
  leg if the owner wants a server-side belt (`high: {min-tokens: 512, max-tokens: 8192}` is the docs' own
  example shape [S150]).

*(Fetch ledger: 10 network calls, all ≤20 s — HF API, pack README, Qwen card, GUIDE.md full,
QWEN4-35B.md, #989 body, #989 comments, 2× searxng, 1 blog grep.)*
*(Register: [S147] HF API `models/StillDeadcode/qwen4-35b-a3b-iqr-v4`; [S148] raw README of the pack
(3 949 B, whole); [S149] `Qwen/Qwen4-35B-A3B` raw README (16 181 B, sampling windows :115–119, :251–268);
[S150] raw@v2.7.0 `docs/QWEN4-35B.md` (10 136 B, whole); [S151] raw@v2.7.0 `docs/GUIDE.md` FULL 25 782 B
(bytes 10 001–25 782 examined — closes [S145]'s window caveat); [S152] Codeberg API `issues/989` + comments
re-read — zero sampler tokens; [S153] searxng hit ollama.com `MobiusDevelopment/Qwen4-35B-A3B-Uncensored-A8E4-128K`;
[S154] searxng second query — no engine-side discussion; [S155] `carteakey.dev` RTX-4070 run log (temp 1.0,
greedy code, spec 3).)*

## ROUND 16 (2026-12-09): loop-penalty surfaces — what radiance actually offers

**Owner question:** is there a flag that penalizes loops SPECIFICALLY on radiance?

**F-TIME headline:** no newer tag. Codeberg git-tags newest = **v2.7.0**; Docker Hub
`stilldeadcode/radiance` newest = **2.7.0** (+ `latest`, nothing above). All verdicts below pin to **v2.7.0**.

### R16.0 TLDR — YES/NO per surface

| Surface | Verdict | One line + cite |
|---|---|---|
| config-scope penalty key (`models.<id>.…`) | **NO** (confirms R15) | `models.<id>` carries only temp/top-p/top-k/min-p + reasoning-effort-budgets; GUIDE whole-file grep `penalt\|presence\|frequenc\|repetit` = **0 hits** [S160][S151] |
| per-request penalty fields (`/v1/completions`, `/v1/chat/completions`) | **NOT WIRED** | the OpenAI front `core/server/front.cpp` (58 kB) parses **zero** penalty/dry/ngram/xtc/typical JSON keys; GUIDE request examples expose only `max_tokens` + `reasoning` → an OpenAI `presence_penalty` is **not honored** [S161][S160] |
| server-wide scope (`server:` block) | **NO sampler keys** | `server:` table = host/port/api-key/log/max-body-mib/… only — no penalty/temp-class key; server-wide tier is built-in/plugin, not YAML [S160] |
| ngram-based internal suppression | **YES in the engine, but OFF + unwired** | sampler implements a **windowed no-repeat n-gram ban** (`ngram_ban_n`>0, default 0=off) **plus** rep/freq/pres penalties + **DRY** + **XTC** + **typical_p** — genuine anti-loop stages — none reachable from config/front in v2.7.0 [S159] |
| `reasoning-effort-budgets` as practical belt | **YES — and the only injectable one** | bounds the reasoning leg; per-request override `"reasoning":{"min_tokens":N,"max_tokens":M}` **is** documented, so the router CAN inject this belt even though it cannot inject a penalty [S150][S160] |

**Net answer to the owner:** a per-request/config **loop-penalty flag that radiance acts on does not exist in v2.7.0** — the penalties/DRY/ngram-ban/XTC math is compiled into the sampler but has no surface switch yet. The one loop-shaped lever the router hop *can* set is the per-request `reasoning.max_tokens` bound, not a penalty.

### R16.1 Sampler-source hunt — the engine DOES implement loop penalties

File: `core/sample/sampler.cpp` @v2.7.0 (79 490 B) [S159]. The `SamplingParams` the sampler consumes
carries, and validates (`refuse(...)`), the following **anti-loop** knobs — none of which appear in any
doc surface:

- **repetition / frequency / presence penalties + window** — gate at L470–472:
  `penalties_on(sp) = sp.penalty_last_n != 0 && (sp.rep_penalty != 1.0f || sp.freq_penalty != 0.0f || sp.pres_penalty != 0.0f)`;
  L515 `rep_penalty must be > 0`; GPU op `sample_penalties` (L291). L469 comment: *"requires a positive
  multiplier; a negative one would reward repetition."* So the classic llama.cpp trio
  (`repetition_penalty`/`frequency_penalty`/`presence_penalty` + `penalty_last_n`) is a **real sampler
  stage**, values copied to device at L913–921.
- **DRY** (Don't Repeat Yourself — an explicit repetition-suppression sampler) — L476
  `dry_on = dry_multiplier > 0 && dry_base >= 1.0 && dry_penalty_last_n != 0`; device op via the DRY
  history path L722–731.
- **windowed no-repeat n-gram ban** — L479–484 *"The windowed no-repeat-ngram ban: n-gram length 0 is off
  (the request default). A window <= 0 searches the whole history"*; gate `ngram_ban_on(sp) = sp.ngram_ban_n > 0`;
  op `sample_ngram_ban` (L293), buffers `sampler.ngram` / `sampler.ngram_wl` (L215–218). **This is a
  dedicated loop-killer** — it bans any n-gram already seen in the window.
- **XTC** (remove high-probability non-top candidates to break loops) — L504–507 `xtc_probability`,
  `xtc_threshold` ∈ [0,1], op `sample_xtc` (L302).
- **typical_p** (locally-typical sampling) — L501, op `sample_typical` (L301).

So the answer to the brief's KEY QUESTION is a qualified **YES**: the engine implements multiple loop
penalties (rep/freq/pres, DRY, an **n-gram ban**, XTC), *not* only speculative-draft ngram. The blocker is
exposure, not implementation (R16.2/R16.3).

### R16.2 Per-request API params — the OpenAI front parses NONE of them

There is **no `docs/OPENAI-API.md`** (R15's guess that 404'd was correct — the `docs/` listing has 21
files, none an API reference) [S160]. The request surface is therefore `core/server/front.cpp` @v2.7.0
(58 182 B) — the handler for `POST /v1/chat/completions` + `POST /v1/completions` — grepped for the exact
JSON keys `presence_penalty`/`frequency_penalty`/`repetition_penalty`/`rep_penalty`/`penalty_last_n`/
`ngram_ban*`/`ngram_window`/`dry_*`/`xtc_*`/`typical_p` and for the loose tokens `penal|ngram|dry|xtc|typical_p|
presence|frequenc|repetit`: **zero hits** [S161]. The GUIDE's request examples likewise carry only
`max_tokens` and a `reasoning` object [S160]:

- `curl ... /v1/chat/completions ... "max_tokens": 128` (GUIDE L249–253).
- reasoning per-request override (GUIDE L269–271): *"override either bound with
  `"reasoning":{"min_tokens":128,"max_tokens":2048}` … `max_tokens: -1` means no thinking maximum."*

**Verdict — honored / accepted-ignored / refused:** the OpenAI front **does not read any penalty field**, so a
client-sent `presence_penalty` (an OpenAI standard) is **not honored**. Whether it is silently *ignored* or
*rejected* depends on the strictness of the JSON body reader in `core/server/http.cpp`/`iface.h`, which this
round could not fetch (budget cap) — but on either behaviour it has **no effect on sampling**. The sampler's
`SamplingParams.penalty*` fields therefore look populated from a path **outside** the OpenAI front (engine-
side defaults = all-off, per `ngram_ban_on`/`penalties_on`), or from a control-vector/admin surface not on the
documented request. **No byte exists today for the router (D47 `setParams`) to inject a loop penalty that
radiance acts on.** Do not author one into the YAML filters — it would be inert.

### R16.3 Server-scope block — infrastructure only, no sampler keys

GUIDE.md `#### \`server:\`` table [S160], verbatim keys and nothing else:
`host`, `port`, `api-key`/`api-key-env`, `radiance-home`, `kernels`, `download-dir`, `log`,
`max-body-mib`, `allow-host`, `trusted-proxy`, `no-cors`,
`DO_NOT_USE..._enable_remote_dashboard_access_without_apikey`, `live`. **No** `temp`/`top-p`/any `*penalty*`
lives here. This closes the round-15 resolution-order loose end: the tiers are *"model → server-wide →
plugin default"*, but the **server-wide tier is not a user-editable YAML key** — it is the engine/plugin
built-in, and nothing penalty-shaped can be placed there. (`plugin-options:` at GUIDE L180 is the *plugin*
tier, likewise not a sampler-penalty surface.) → **Server scope is not a loop-penalty lever.**

### R16.4 ngram machinery — drafting vs suppression (both exist, separate systems)

Two unrelated n-gram systems; the brief's `ngram_hint`/`ngram-placement` are the drafting pair:

1. **Speculative drafting** — `core/sched/ngram.cpp`/`ngram.h` (scheduler side) + the pack-card's
   `ngram-placement`/`num-speculative-tokens` [S148]. Draft-token prediction only; no repetition penalty.
2. **Sampler no-repeat ban** — `sampler.ngram` / `sampler.ngram_wl` buffers + `sample_ngram_ban` op +
   `ngram_ban_n`/`ngram_window` in `SamplingParams` [S159]. This **is** repetition suppression (bans any
   n-gram already in the window), the true anti-loop n-gram lever. Default `ngram_ban_n = 0` = off, and
   (per R16.2/R16.3) not reachable from config or the OpenAI front in v2.7.0.

So: n-grams are used for **both** drafting and, separately, suppression — the suppression path exists but
is dark.

### R16.5 reasoning-effort-budgets + other loop-shaped brakes (one line each)

- **`reasoning-effort-budgets`** (model scope) — exact accepted shape is the docs' own example
  `high: {min-tokens: 512, max-tokens: 8192}` [S150][S151]; keys are hyphenated `min-tokens`/`max-tokens` at
  the model scope and snake-case `min_tokens`/`max_tokens` inside the per-request `"reasoning":{...}` object
  [S160]. **Function as a loop brake?** Partially — it bounds only the **thinking leg** (reason~*gen*
  runaway's *reason* half). For the family's observed non-stopping shape (R14) it caps the reasoning burst but
  not a final-answer loop; it is a **token bound, not a repetition penalty** — it stops "too much," not
  "same thing again." It is, however, the **only** loop-shaped lever the router CAN set per-request today.
- **Draft-depth "lawless" semantics** (`num-speculative-tokens`) — not a brake; raising it can *amplify* a
  loop's visible length (drafts repeat faster). Not recommended as a loop control [S148][S155].
- **Chained launches / MTP couple** (`mtp_couple_evidence.h` in the sampler dir) — speculative-draft coupling,
  drafting-only, not an anti-loop brake.
- No other loop-shaped brake surfaced in the fetched sampler/GUIDE windows.

### R16.6 Definitive negative table + paste-ready upstream-ask paragraph

| Surface | Searched where | Result |
|---|---|---|
| `models.<id>` penalty key | GUIDE.md full (25 782 B) + its `models` table [S160][S151] | **absent** — only temp/top-p/top-k/min-p + reasoning-effort-budgets |
| per-request penalty field | `core/server/front.cpp` full (58 182 B) grep [S161]; GUIDE request examples [S160] | **absent / not honored** — front parses no penalty/ngram/dry/xtc/typical |
| `server:` block penalty | GUIDE `#### server:` table [S160] | **absent** — infra keys only |
| `plugin-options:` penalty | GUIDE L180 [S160] | **not a sampler-penalty surface** (plugin tier) |
| sampler ngram = suppression? | `core/sample/sampler.cpp` [S159] | **present but dark** — engine implements it, no config/front switch |
| a newer tag changed any of this | Codeberg git-tags + Docker Hub tags [S156][S157] | **no** — v2.7.0 is newest; verdicts pin to v2.7.0 |

**Upstream-ask paragraph (paste into #989 — do NOT rewrite the superseded `UPSTREAM-gfx1100-q435.md`; this is
additive).** It is stronger than "add a penalty": the math already ships, only the plumbing is missing.

> radiance's sampler already implements repetition/frequency/presence penalties with a window
> (`core/sample/sampler.cpp` op `sample_penalties` → `rep_penalty`/`freq_penalty`/`pres_penalty`/
> `penalty_last_n`), a **windowed no-repeat n-gram ban** (`ngram_ban_n`/`ngram_window`), **DRY**, **XTC** and
> **typical_p** — but none are wired to a config key or the OpenAI request body in v2.7.0
> (`docs/GUIDE.md` `models`/`server` tables expose only temp/top-p/top-k/min-p; `core/server/front.cpp`
> parses no penalty field). For loop-prone reasoning-MoE quants like Qwen4-35B-A3B, whose base model card
> recommends `presence_penalty` 0–2 to curb endless repetition (noting support "varies according to
> inference frameworks"), could these existing sampler stages be exposed as optional per-request fields
> (`repetition_penalty`/`presence_penalty`/`frequency_penalty`/`penalty_last_n`) and/or `models.<id>` keys,
> defaulting off? That would give operators an engine-side anti-loop belt with no router-side hack.

### R16.7 Boot/log expectation

Nothing to change on boot for a penalty today (no surface). `radiance --config radiance.yaml --check`
still prints only the four resolved sampler rows `temp`/`top-p`/`top-k`/`min-p` (source `model`) + the
`reasoning-effort-budgets` bounds [S150][S151] — a penalty key would be **refused as an unknown key** at
`--check` (refuses unknown keys [S151]), so an authored penalty cannot half-apply. **If** upstream wires a
lever, the expectation is: (a) a new row in the `--check` resolved-options report naming the penalty +
source tier, and (b) — only then — `SamplingParams.penalty*`/`ngram_ban_n` non-default in the per-request
trace at `log: debug`. Until both appear, treat any injected penalty as inert.

### R16.8 Evidence table + register + fetch ledger

| # | Source (fetched 2026-12-09, live) | What it says | Weight |
|---|---|---|---|
| S156 | `https://codeberg.org/api/v1/repos/StillDeadcode/radiance/tags?limit=50` | newest git tag = **v2.7.0** (then 2.6.0, 2.5.0, …) — no 2.7.1+ | time-pin |
| S157 | Docker Hub `auth.docker.io` token + `registry-1.docker.io/v2/stilldeadcode/radiance/tags/list` | tags end `…2.6.0, 2.7.0, latest` — **no 2.7.1** image | time-pin |
| S158 | `…/git/trees/v2.7.0?recursive=true` (grep paths) | sampler lives at `core/sample/sampler.{cpp,h}`; ngram at `core/sched/ngram.*` (drafting); server at `core/server/front.cpp` | map |
| S159 | raw@v2.7.0 `core/sample/sampler.cpp` (79 490 B) | engine **implements** rep/freq/pres penalties + DRY + **no-repeat ngram ban** + XTC + typical_p; each gated by its own `*_on(sp)`; `ngram_ban_n` default 0 = off | PRIMARY |
| S160 | raw@v2.7.0 `docs/GUIDE.md` (25 782 B, whole-file grep this round) | **0 hits** for penalt/presence/frequenc/repetit; `server:` table infra-only; request shows only `max_tokens` + `reasoning{min_tokens,max_tokens}` | engine authority |
| S161 | raw@v2.7.0 `core/server/front.cpp` (58 182 B, grep) | **0 hits** for any penalty/ngram/dry/xtc/typical JSON key or token | engine authority |

*(Fetch ledger: 12 network calls total this round, all ≤20 s with head/tail windows or /tmp-local grep —
Codeberg tags, releases/latest (empty), Docker auth, Docker tags/list, docs/ contents, root contents ×2
(both empty), git/trees recursive ×2, sampler.cpp, GUIDE.md, front.cpp. F-COMMUNITY (searxng) was skipped at
the 12-call cap; R15 [S154] already established no radiance-engine sampling/penalty discussion exists yet —
engine too young — so no concrete community answer was expected.)*
*(Register continues: [S156] Codeberg `…/tags?limit=50` (newest v2.7.0); [S157] Docker Hub tags/list (newest
2.7.0); [S158] `…/git/trees/v2.7.0?recursive=true` path grep; [S159] raw@v2.7.0 `core/sample/sampler.cpp`
(79 490 B; penalties_on L470-472, dry_on L476, ngram_ban_on L483-484, validate/refuse L493-525, device copy
L913-923, ops L291-302); [S160] raw@v2.7.0 `docs/GUIDE.md` whole (0 penalty hits; `server:` table L~86-100;
request `reasoning` override L269-271); [S161] raw@v2.7.0 `core/server/front.cpp` (58 182 B; 0 penalty hits).
Reuse: [S150][S151] for reasoning-effort-budgets shape & resolution order; [S148][S149][S155] for the pack/
base-card drafting-vs-sampling facts.)*

**Round-16 verdict (pin v2.7.0):** the engine *contains* real loop penalties (rep/freq/pres, DRY, an
explicit no-repeat n-gram ban, XTC, typical_p) but **exposes none** on config / request / server surfaces —
so "a flag to penalize loops on radiance" is **NO today, YES-pending-upstream-plumbing**; the only live,
router-injectable loop-shaped brake is per-request `reasoning.max_tokens`.

## ROUND 18 — KV-cache dtype vocabulary + gfx1100 row coverage (v2.7.0 source lane, 2026-12-09)

*(Numbering note: ROUND 17 (the q435 loop coherence-audit + PLE source fold) lives in the coordinator
worktree copy and is deferred to a future append-only fold, two-copies law; its register slots [S162]-[S164]
are RESERVED here - this round continues the register at [S165]. The PLE verdict's compact form is restored
in DECISIONS D50 on this branch.)*

**Why asked:** the owner's ruling "going to iq4r to improve the output" was clarified as KV-cache, not
weights ("I'm talking about iq4r for the KV not the weights"). Authoring a quant byte from an unverified
vocabulary is the FRICTION-banked depth-2 mistake class, so the wave rode a source read of radiance
@v2.7.0 (clone d6be929 Radiance 2.7.0, tag v2.7.0) before any byte. [S165][S166]

**Q1 vocabulary (parser parse_kv_cache_dtype, core/config.cpp:415-428 [S165]):** the complete legal
kv-cache-dtype set is {bf16, i8, i6r, i4r, fp8}; anything else is a parse error; legacy fp8_v4 / k6_v4 are
explicitly refused (:416-420). String-to-dtype mapping at core/engine_bringup.cpp:1188-1191: i8 to RAD_I8,
i4r to RAD_I4R, i6r to RAD_I6R, fp8 to RAD_F8E4M3, default RAD_BF16 (abi/rad_types.h). i4r is rotated int4
(abi/rad_kv_i4r.h; row = head_dim+4 bytes: 260 B at h256). NO 'iq4r' / 'iq4' / 'q4' KV string exists - IQ4R
is weights-pack vocabulary only (IQR.md tables, recipe names [S166]). state-cache-dtype (config.cpp:803-807)
has the DISJOINT vocabulary {f32 (default), f16} - no i8/4-bit on the GDN state side.

**Q2 gfx1100 rows (libr3d, RDNA3 ^gfx11 build; README.md:1-5 [S165]):** geometry CORRECTED from source - the
q435 TRUNK band is head_dim 256, gqa 8, window 0 (full attention + QSA; RAD_INT("window",0) at
arch/common/rad_block_attn_gated_q.h:565), block_size 4 (QSA page, forced at
arch/qwen4exp_fp8/qwen4exp_fp8.cpp:1568,:2515). The 'window 2048 / block 16' constants belong to the DFlash2
drafter group (qwen4exp_fp8.cpp:442) - and the drafter KEEPS i8 AUTOMATICALLY under a rotated trunk
(arch/common/rad_arch.h:2059-2062), so a trunk KV switch touches only the trunk group. At the true trunk
geometry libr3d registers rows for bf16, i8, i4r, i6r (decode + prefill + fused-gate; r3d_rows.cpp:1281-1306
'gqa 8 over a 4-token page (Qwen4-35B-A3B's QSA pages)', rows :2831/:2837/:2843/:2849/:2855/:2861 i8/bf16,
:2481/:2529/:2783 i4r, :2493/:2541/:2795 i6r). fp8 is REFUSED at this geometry (fp8 attn rows are
head_dim-128-only, :1312-1317, plus the engine probe gate engine_bringup.cpp:1561-1569). No per-SKU gating
inside libr3d - rows are family-wide across gfx1100..1103 (CMakeLists.txt:23-28, KERNELS.md:11). Refusal
mechanics if a row were missing: rotated dtypes on non-opted archs die at declare BY NAME
(rad_arch.h:1148-1155); no row -> attention unresolved -> group block_size 0 -> RAD_E_NOKERNEL
(core/mem/kv.cpp:162-168).

**Q3 docs [S166]:** GUIDE.md:133 vocabulary table; :210 'i8 halves KV VRAM with negligible quality loss; i6r
and i4r (rotated 6-bit/4-bit) compress further for very long contexts'; :339 OOM lever; config help: i6r/i4r
are '3/4 and half of i8's bytes'. Quality order documented: bf16 > i8 > i6r > i4r - rotated caches are
justified by BYTES, never by fidelity. QWEN4-35B.md: int8-KV control on this model = mean KL 0.1366 vs the
BF16-KV reference, 'the model amplifies any perturbation'. NO shipped doc carries any RDNA3/gfx11 i8-KV
caveat (the upstream-thread 'fails as expected' anecdote is undocumented and contradicts libr3d's family-wide
rows - recorded, not adopted). No doc names an iq4r-like KV format.

**Q4 the table the ruling was made against (lane anchor i8 = 40.31 KiB/token = 80 head-layers x 516 B,
abi/rad_builder.h:97-100):**

| value | legal | gfx1100 rows @ q435 trunk | fidelity vs i8 | KiB/token |
|---|---|---|---|---|
| bf16 | yes | yes | HIGHER (reference) | 80.00 (~2x) |
| i8   | yes | yes (was live) | baseline | 40.31 |
| i6r  | yes | yes | lower | 30.31 |
| i4r  | yes | yes | lower | 20.31 |
| fp8  | yes* | NO (h128-only) | - | (40.00) |
| iq4r | parse error | - | - | - |

Legal + row-covered + documented-higher-than-i8 = {bf16} ONLY; a 4-bit KV exists (i4r) but can only save
VRAM, never improve output vs i8. The owner saw this table and RULED i4r anyway (DECISIONS D52): window lever
~2x, fidelity trade by ruling.

*(Register continues: [S165] radiance clone @v2.7.0 source - core/config.cpp:415-428,803-807;
core/engine_bringup.cpp:1188-1191,1561-1569; abi/rad_types.h, abi/rad_kv_i4r.h, abi/rad_builder.h:97-100;
arch/common/rad_block_attn_gated_q.h:565, arch/common/rad_arch.h:1148-1155,2059-2062;
arch/qwen4exp_fp8/qwen4exp_fp8.cpp:442,1568,2515; libr3d r3d_rows.cpp:1281-1317,2481-2861;
core/mem/kv.cpp:162-168; CMakeLists.txt:23-28; KERNELS.md:11; README.md:1-5. [S166] shipped docs @v2.7.0 -
docs/GUIDE.md:133,210,339; docs/QWEN4-35B.md int8-KV KL 0.1366 + perturbation warning; IQR.md + recipe names
for the weights-only IQ4R naming. Banked full write-up: /tmp/opencode/cf161-d52-kv-answer-r2.md (lead copy;
the FIRST cancelled lane's /tmp draft proved UNTRUSTED - FRICTION 2026-12-09).)*

**Round-18 verdict (pin for D52):** i4r is legal, gfx1100-row-covered at the true trunk geometry, and
boot-safe by named-row evidence; the drafter stays i8 untouched; price = documented fidelity below i8, reward
= ~2x cached window (20.31 vs 40.31 KiB/token). Boot prints adjudicate (kv tiers ~2x 1.57M).

## ROUND 19 — ngram dtype control surface + gfx1201 TP2 readiness + fleet capacity (v2.7.0 source lane, 2026-12-10)

*(This round is the D55 authoring authority; the full write-up artifact is /tmp/opencode/cf-161-d54-facts.md.
Source lane: radiance clone @v2.7.0 - /tmp/opencode/r17x @ d6be929 "Radiance 2.7.0"; fleet cites are
services/gpu/prod/values.yaml, this branch. Register continues at [S167] - S162-164 stay RESERVED for the
deferred ROUND 17, S165-166 were used by ROUND 18.)*

**Q1 ngram/PLE dtype control surface - verdict: a 16-bit (bf16) ngram is PACK-domain, never serve-time;
bf16-PLE recipes exist for qwen4-35b-a3b: iq5r-df2/iq6r-df2.** The table dtype is decided at DECLARE time
by the container's stored encoding, period. Control surface enumeration (complete):
- ONE serve-time config key touches the ngram/PLE table: `--ngram-placement WHERE` (core/config.cpp:854-870),
  parser `parse_ngram_placement` core/config.cpp:445-470. Full value vocabulary:
  `auto | vram | ram | disk | ram=DIR | disk=DIR` (error string core/config.cpp:465; shared word parser
  `parse_table_placement` core/config.cpp:44; enum `TablePlacement { Auto, Vram, Ram, Disk }`
  core/rad_core.h:142). Placement is LOCATION, never dtype (help text core/config.cpp:855-864: auto = first
  of vram/ram/disk that holds it; vram = full table on every card; ram = pinned host copy, ram=DIR makes it
  a shared file in a tmpfs so two engines hold ONE table; disk = rows read from the container file on the
  host). Related but non-ngram: `--embedding-placement` (ram|vram, core/config.cpp:432-440),
  `--tower-placement` (:848-853). Speculative-decoding `--spec-ngram*` (core/config.cpp:1135-1146) is the
  prompt-lookup matcher (token-id history), NOT the PLE table. Not a dtype knob.
- Env knobs: the COMPLETE tree-wide getenv audit (all .cpp/.h, incl. arch/, core/, libr3d/, libr4d/,
  libavx/, libhalo/, libgeneric/, kernelcommon/, tools/) returns ZERO names mentioning ngram or ple.
  Nearest-misses, the full env-name audit list (neither touches the table): `RADIANCE_DF2_REPL`
  (arch/qwen4exp_fp8/qwen4exp_fp8.cpp:390 - DFlash2 drafter layer replication under TP),
  `RADIANCE_HC_QUANT_E4M3` (arch/common/rad_block_hc.h:275, core/build/rad_builder.cpp:210 - HC stream
  quant), `RADIANCE_KV_I4R_ROTATE` (abi/rad_kv_i4r.h:135 - KV i4r rotation). This closes the hidden-knob
  question permanently: no env exists today, and every env site is enumerated above for the audit trail.
- The BF16 branch is NOT selectable at runtime for an e4m3 container: arch/common/rad_block_ple.h:214-225
  sets `table_bf16` by READING the weight encoding (`weight_enc(b, tn, &te) && rad_enc_is(&te, "plain") &&
  te.n_planes == 1 && te.plane[0].dtype == RAD_BF16`); :217-219 declares `RAD_BF16` weights when the
  container stores plain bf16 ("Or the checkpoint's own bf16 table (102 GB) when the container holds it as
  shipped", :212-213); the else branch :220-225 declares the e4m3 codes view + the 1-element bf16 scale
  view. There is no third option, no conversion, no "decode-and-keep-bf16-resident" mode: the layout hook
  `rad_layout_embed_q` (kernelcommon/rad_gpu_fp8_layout.h:932-936) "reads the table as stored" and accepts
  exactly the two stored forms (`fp8_e4m3*bf16[*x*]` or plain bf16); libavx host gather accepts the same
  two forms (libavx/avx_rows.h:48, avx_layout_ngram libavx/avx_ngram.cpp:1401). The RowCache stores the
  ROW AS STORED (`c->data = anon_array<uint8_t>(RowCache::kRows * (size_t)n)`, avx_ngram.cpp:435 - n =
  stored row bytes; 160 B for e4m3) and decodes every gather ("Decoding a row takes a few dozen cycles;
  fetching it is the cost", :17-18). Gather output is bf16 either way: "only the [T, n_embd] bf16 result
  crosses the link" (:12-13).
- Answer shapes: (a) config/env on the existing iq4r-v4-df2 pack: IMPOSSIBLE. (b) a different pack storing
  bf16 PLE: POSSIBLE, recipes already exist for THIS model (qwen4-35b-a3b):
  data/recipes/qwen4-35b-a3b-iq5r-df2.recipe:36 and data/recipes/qwen4-35b-a3b-iq6r-df2.recipe:76 both
  `blk.*.ple_ngram.weight cast dtype=bf16` (the other-model file the brief worried about,
  data/recipes/qwen4exp-u4-w6nl-bf16ple.recipe, is not the only bf16-PLE recipe). (c) authoring: NOT
  required for bf16 PLE on qwen4-35b-a3b (see b); bf16 PLE specifically on the iq4r-v4 quantization is a
  one-line recipe edit (data/recipes/qwen4-35b-a3b-iqr-v4.recipe:31 `rtn codes=fp8_e4m3 ...` ->
  `cast dtype=bf16`) + pack rebuild - the engine reads either without change. Size math for the owner:
  bf16 doubles the table exactly (e4m3 = 1 B/elem, bf16 = 2). The fleet's disk-streamed 19.07 GiB e4m3
  plane => ~38.1 GiB on disk and in the shared ram= copy; row-cache footprint doubles (80 MiB -> 160 MiB
  at 2^19 rows); disk gather per-miss I/O roughly doubles (O_DIRECT spans scale with row bytes). Gather
  speed itself stays host-bound on fetch, and the GPU-facing result is bf16 unchanged.

**Q2 gfx1201/libr4d row coverage for the q435 trunk geometry - verdict: q435 iq4r-v4-df2 + KV i4r
DECLARE-RESOLVES on gfx1201; all FOUR kv dtypes (bf16, i8, i4r, i6r) have decode AND prefill rows (plus
both fused-gate variants) at the trunk geometry on gfx1201; libr4d is developed on the R9700 - our exact
card.**
- Row registry (libr4d/r4d_rows.cpp). Constraint tables, exactly window=0, head_dim=256, gqa=8,
  block_size=4: bf16 :972-983, i8 :985-996, i4r :998-1009, i6r :1011-1022 (each = prefill causal=1,
  decode q_len<=8, decode_gq +group128/sigmoid; i4r decode caps q_len 8 at :1004/:1008). G4 twins at
  :946-969 for the TP4 geometry. Registrations
  attn_prefill/decode/decode_gq/decode_ghq _h256_gqa8_bs4_{bf16kv,i8,i4r,i6r} at :3852-3931 (bf16/i8)
  and :3936-4009 (i4r/i6r), kernels r4d_rad_attn_{prefill,decode}_h256_gqa8_bs4_{bf16,i8,i4r,i6r} +
  scratch. Write side: kv_store_i4r / kv_store_i6r rows :2983-2993, constraints cKvStoreI4r/I6r
  :2482-2485 (block_size>=1, head_dim %64==0 and <=256 -> 256 OK); qk_norm_rope_gate kv i4r/i6r rows
  constraints :2085-2091. i4r row bytes: K and V rotated to 4-bit midrise codes + one f16 scale per
  token per head (:2986; abi/rad_kv_i4r.h) = 256*0.5*2 + 4 = 260 B per token/KV-head/layer.
- Architecture-agnostic: YES. The block_size-4 force is ARCH-side:
  arch/qwen4exp_fp8/qwen4exp_fp8.cpp:1568 `lay.attn.kv_block = 4;` (comment :1564-1567: "the attention
  rows must declare the same 4 or nothing resolves"); the QSA key check at :2515
  `if (layer.attn.kv_block != 4) return 0;`. Arch code is backend-neutral; rows come from the loaded
  plugin registry. :2519-2520 comment: "gqa 4 and 8 are Qwen4-35B-A3B's (TP4, TP1/2)" - TP1/TP2 serve at
  gqa 8, TP4 at gqa 4 (KV heads split 2->1 at TP2, replicated at TP4; geom attn_world handling
  arch/common/rad_arch.h:928-937). head_dim check i4r/i6r requires head_dim==256 exactly
  (qwen4exp_fp8.cpp:1001-1004) - q435 is 256 OK.
- gfx1201-specific gates: libr4d/CMakeLists.txt:1-2,20 (`rad_plugin_gpu_targets(R4D_GPU_TARGETS
  "^gfx12")`), :23 refuses other targets. libr4d/README.md:3: "developed on gfx1201, the Radeon AI PRO
  R9700". README:273 records gfx1201 ISA quirks already handled in the kernels. docs/KERNELS.md:9:
  libr4d = production RDNA4 (gfx1200/gfx1201/gfx12-generic).
- Reporter receipts (RDNA4 / q435): docs/QWEN4-35B.md:39: "The RDNA4 kernel catalogue provides this
  combination [8 q-heads per kv head, 4-token QSA pages] for BF16 and int8 KV caches. With --max-ctx 4096
  --max-tok 128 --max-spec 3 --plan-only, both cache types resolve offline... The eight GQA8 kernel
  entries passed the device numerical checks for prefill, decode and both fused gate variants." (upstream
  receipts confirm GQA8-Bs4 numerics on R9700 for bf16+i8; i4r/i6r rows are present in the 2.7.0
  registry - the docs sentence predates them). docs/QWEN4-35B.md:50: Radiance IQR-V4 on R9700 KL 0.03972
  vs BF16-CPU reference (193/217 top-1). docs/QWEN4-35B.md:102-107: IQ4R-V4 on one R9700 tp1 decode table
  (138/215/204/192/173 tok/s at n_spec 0..5); "Set num-speculative-tokens: 2". docs/ARCHITECTURES.md:14:
  "QSA on 4-token pages at 4, 6, 8 and 12 queries a KV head, so any of TP1/2/4". docs/KERNELS.md:43:
  multi-rank collectives (allreduce/allgather/reduce_scatter) are NOT kbench-covered; verified by
  multi-GPU `ctest --preset gpu`.

**Q3 TP2 mechanics for qwen4-35b-a3b - verdict: experts HALVE per rank by the parity split; the PLE layer
is REPLICATED, all ranks gathering through ONE shared row cache; the hc env stays ABSENT (fused on) -
libr4d registers hc_write_read_bf16 alongside the e4m3 twin our pack needs. No blocking TP2 refusal in
the declare path.**
- Config keys (core/config.cpp): `tp` world size {1,2,3,4,8} (docs/GUIDE.md:128; CLI --tp),
  `--tp-wire exact|wht6` (:656-659) + `--tp-wire-min-kb` (:660-661), `--placement
  all_vram|layer_offload|expert_tiered|auto` (:971), `--host-pool-mib` (expert pool),
  `--ngram-placement` (Q1), `kv-cache-dtype`, `max-model-len`/`max-ctx`,
  `checkpoint-slots`/`checkpoint-interval` (docs/GUIDE.md:212).
- Split law (arch/qwen4exp_fp8/qwen4exp_fp8.cpp header :64-65): "the router is replicated so both ranks
  route alike, each rank computes its slice of every routed expert" - parity split, "each rank takes three
  blocks of the experts of one parity and two of the other's" -> experts HALVE per rank: 15.16/2 =
  ~7.58 GiB/rank on-card (iq4r-v4). Shared expert: uneven block split shared_place() :356-365 (extra
  tiles to first ranks). Attention: column/row split with KV heads per rank (1 of 2 at TP2, gqa stays 8,
  qwen4exp_fp8.cpp:2519-2520). Router + HC gains + PLE layer REPLICATED.
- PLE table on TP2 (arch/common/rad_block_ple.h:176-195, THE citation): the whole PLE layer is
  REPLICATED, no collective ("The table is addressed by a token hash every rank computes identically, so a
  vocabulary shard is useless"); Tier::Mapped; "all ranks gather through one shared row cache over the
  same file"; "Ranks share that cache: each claims and reads the misses it reaches first... each miss is
  read once without a cross-rank barrier" (+ libavx/avx_ngram.cpp:26-29). ONE reader per miss
  process-wide, not two; the 19.07 GiB stays one on-disk file (disk placement) or one shared tmpfs file
  (ram=DIR). ~63 MiB/rank of replicated PLE projections (:182).
- hc env on gfx1201: RADIANCE_HC_WRITE_READ (arch/qwen4exp_fp8/qwen4exp_fp8.cpp:321-324) - fused
  hc_write_read is ON UNLESS env=="0". libr4d registers BOTH fused rows: hc_write_read_bf16
  (libr4d/r4d_rows.cpp:4351) and hc_write_read_e4m3 (:4357; the form our pack needs:
  data/recipes/qwen4-35b-a3b-iqr-v4.recipe:26-27 store *_hc_down/up as fp8_e4m3); both are in the
  row-priority list :5936-5937. Constraints "n multiple of 512 up to 7552, hc 2..4" hold at hidden 2048.
  => TP2-on-r9700 can leave the hc env ABSENT (fused on). (libr3d has only the e4m3 twin,
  libr3d/r3d_rows.cpp:3237, no bf16 fused row - the W7900 lane's hc_write_read=0 is a fleet-ops fact,
  not re-litigated here.)
- TP2 refusals found in the declare path: none blocking. RADIANCE_DF2_REPL gate
  (qwen4exp_fp8.cpp:390-396): drafter layer replication auto-on when world>1 AND n_embd<=2048 (q435
  hidden IS 2048, docs/QWEN4-35B.md:3 -> repl_layers=true; set RADIANCE_DF2_REPL=0 only if you want the
  plain sharded drafter). divide_or_fail (rad_arch.h:1165-1171) refuses non-divisible head counts;
  attn_world replication fallback covers world>n_head_kv (rad_arch.h:928-937). MAX_RANKS check :571.
- KV per rank @262144 ctx, i4r: pure paged full-attention KV = 262144 tok x 10 full-attn layers x
  1 kv-head/rank x 260 B = ~0.63 GiB/rank (TP1 halves the byte total differently: 2 kv heads = 1.27 GiB;
  1M ctx TP1 paged KV = ~5.1 GiB - the lane's measured 26.13 GiB "KV plane" is the whole cache ledger
  incl. GDN states/indexer/checkpoint slots, which scale with checkpoint-slots too: docs/GUIDE.md:212
  320 slots = 19.8 GiB at tp 2, 32 slots = 1.97 GiB tp1 - cap checkpoint-slots).

**Q4 fleet/capacity for the 'play' posture (all cites services/gpu/prod/values.yaml, this branch) -
verdict: the r9700 pool is 2 units and a new 2/2 claimant is claim-EXCLUSIVE of every other 2/2
claimant - the claimant list is fn, q27-tp2, q27-i4r, i4r and long-context (the currently-UP one); the
TP2 memory band class is 20Gi req / 40Gi lim; honest co-boot sums at scale 1 beside q435 UP (long-context
necessarily DOWN by pool law) give RAM 22.60 + 120 + 20 = 162.60 <= 172.65 OK.**
- Today (git-resting): 8 radiance releases (roster :158-256). Per-lane claim bytes: fn (radiance)
  replicas 0 (:1717) amd.com/gpu-r9700 "2" 110Gi/110Gi (:1949-1956); radiance-q27 replicas 0 (:2225)
  amd.com/gpu-w7900 "1" (:2499-2503); radiance-flash-tp1 replicas 0 (:2580) amd.com/gpu-w7900 "1"
  (:2735-2739); radiance-q27-tp2 replicas 0 (:2799) amd.com/gpu-r9700 "2" 20Gi req / 40Gi lim
  (:2905-2912); radiance-q27-i4r replicas 0 (:2996) amd.com/gpu-r9700 "2" 20Gi req / 40Gi lim
  (:3097-3104); radiance-i4r replicas 0 (:3255) amd.com/gpu-r9700 "2" 120Gi/120Gi (:3594-3601);
  radiance-long-context replicas 1 (:3756) amd.com/gpu-r9700 "2" 120Gi/120Gi (:4041-4047) <- UP on r9700;
  radiance-q435 replicas 1 (:4172) amd.com/gpu-w7900 "1" 120Gi-class (:4467-4471) <- UP on W7900. The
  tree holds FIVE 2/2 r9700 claimants - fn, q27-tp2, q27-i4r, i4r, long-context - and long-context is
  the currently-UP one; schedulability line at :4170: "120 + 24 + 22.60 = 166.60 of 172.65 allocatable,
  cpu 24.94 of 28 with q27 resting".
- Pool law: the r9700 pool is 2 units (node has the pair since cf-144 C01, :1926-1929); every 2/2
  claimant is claim-EXCLUSIVE of every other 2/2 claimant (2+2 > 2 Pends). A NEW radiance-q435-tp2
  authoring amd.com/gpu-r9700 "2"/"2" is EXCLUSIVE of fn, q27-tp2, q27-i4r, i4r AND long-context boots -
  yes, q27-tp2/q27-i4r included (they author "2" too, :2923, :3115). Co-boot is possible only with the
  W7900 (1-of-1, separate pool) claimants: q27, flash-tp1, q435 - and the W7900 pool itself admits at
  most ONE of those at a time (:1915-1917, :4168 "at most one W7900 lane is UP").
- Memory band for the new lane: the TP2 on-card class precedent is q27-tp2/q27-i4r's requests 20Gi /
  limits 40Gi (:2907-2912, :3099-3104) - NOT the 110/120 GiB host-pinned class (the 120Gi lanes pin host
  pools; q435-tp2 on disk ngram placement + all experts on-card pins nothing comparable). CPU pair
  "8"/"8" per every radiance lane. Honest sums at scale 1 beside q435 UP (long-context necessarily DOWN
  by pool law): RAM 22.60 + 120 + 20 = 162.60 <= 172.65 OK; CPU standing+q435+new ~= 24.94 + 8 = 32.94 >
  28 ONLY IF long-context stays counted - with long-context down the UP set is q435(8) + new(8) +
  standing(~8.94) = ~24.94 <= 28 OK. checkpoint-slots caution: docs/GUIDE.md:212 - 320 slots = 19.8 GiB
  pinned "on Qwen4-35B-A3B at tp 2"; the 20/40 band covers it but cap slots if the boot print shows
  drift.
- On-card weight math per rank (iq4r-v4 pack, from the lane's measured TP1 numbers + split law): experts
  15.16/2 = 7.58 GiB/rank (parity split, qwen4exp_fp8.cpp:64-65); static 2.96 GiB splits with
  attention/shared expert but router + PLE projections (~63 MiB, rad_block_ple.h:182) are replicated ->
  ~9.5-11 GiB/rank on-card (the brief's 10-11 honest). KV i4r: measured plane 26.13 GiB @ 1,048,576 ctx
  at TP1 -> linear: 262,144 ctx = ~6.53 GiB total, ~3.3 GiB/rank at TP2 (KV heads 2 -> 1 per rank, gqa
  stays 8, qwen4exp_fp8.cpp:2519-2520). Pure paged full-attention check: 262144 x 10 layers x 260
  B/token/layer/kv-head x 1 head = ~0.63 GiB/rank (the rest of the plane is the other cache groups incl.
  GDN-state checkpoints). 1M-ctx variant priced: ~13.1 GiB KV/rank + ~10.5 weights ~= 23.6 GiB/rank
  against 29.30 claimable / 31.86 usable per 32 GiB card (figures at :2001-2002) - DECLARE-solvable but
  tight with buffers; 262144 is the comfortable first window, matching q27-tp2's RADIANCE_MAX_MODEL_LEN
  262144 (:2841-2847 shape).

**D55 authoring facts (lane radiance-q435-tp2, parked scale 0; env vector = q435's 14 entries
(:4176-4420) with the TP2 idiom applied, every entry gated on the cites above).**
RADIANCE_MODEL_PATH: /models/radiance/qwen4-35b-a3b-iq4r-v4-df2.rad (same pack; it declare-resolves on
gfx1201: docs/QWEN4-35B.md:39,:50,:102 receipts + full r4d row set). RADIANCE_TP: "2" (MUST equal the
claim pin, per-lane law :3039-3040,:4260). RADIANCE_TP_WIRE: wht6 (the TP2 tensor-split idiom;
:2593-2594 "no wire on TP1"). RADIANCE_KV_CACHE_DTYPE: "i4r" (rows confirmed: r4d_rows.cpp
:998-1009,:3936-3975). RADIANCE_MAX_MODEL_LEN: "262144" (comfortable; "1048576" is the priced-tight
variant). RADIANCE_NGRAM_PLACEMENT: disk (keep; the PLE layer is replicated w/ ONE shared row cache over
the file on TP2 - rad_block_ple.h:176-195 - disk stays one 19.07 GiB file, no per-rank copy; ram=DIR
would be the shared-pinned variant, ram plain would pin per lane). RADIANCE_HC_WRITE_READ: ABSENT (fused
on: libr4d has hc_write_read_bf16+_e4m3 rows r4d_rows.cpp:4351,:4357; every r9700 lane omits it; only the
W7900/libr3d lane authors "0" because the fused pair faults there - fleet record :4201-4205,:4386-4392).
RADIANCE_PREFIX_CACHE_MIB "16384", PREFIX_CACHE_TTL "0", NUM_SPECULATIVE_TOKENS - follow
q27-tp2/q435 precedent; note docs/QWEN4-35B.md:108 "Set num-speculative-tokens: 2 for this model"
(upstream optimum, MTP depth 2; q435 currently authors 0). RADIANCE_SERVED_ID: new id (tp2 sibling -
q27-tp2 precedent "...-tp2" suffix, :2843 area). Sampler set (TEMPERATURE/TOP_P/TOP_K/MIN_P) as q435's.
resources: cpu "8"/"8"; memory band 20Gi req / 40Gi lim (q27-tp2/q27-i4r class); claims
amd.com/gpu-r9700: "2"/"2" (extended resources REQUIRE the equal integer pair, :1920-1923). Pool law:
exclusive of every other 2/2 claimant UP.

**Q1-owner-answer (ask A, 16-bit ngram on the W7900 q435 lane):** NOT a serve-time change. The
e4m3->bf16 move requires a pack rebuild: either author bf16-PLE into the v4 recipe (one line,
data/recipes/qwen4-35b-a3b-iqr-v4.recipe:31 -> `cast dtype=bf16`) or adopt an existing bf16-PLE pack
(IQ5R/IQ6R, 63.31/67.19 GiB, docs/QWEN4-35B.md:68-77). Cost: table doubles 19.07 -> ~38.14 GiB on disk
(and in any ram placement copy); gather output and GPU-side bytes unchanged (host gather always emits
bf16 - avx_ngram.cpp:12-13). At today's disk placement the owner's stated gain is pack-domain, not
VRAM-domain. The ask is POSSIBLE (path b/c) but never via config/env.

*(Register continues: [S167] radiance clone @v2.7.0 source (clone d6be929 "Radiance 2.7.0",
/tmp/opencode/r17x) - core/config.cpp:44,432-440,445-470,465,656-661,848-870,971,1135-1146;
core/rad_core.h:142; core/build/rad_builder.cpp:210; arch/common/rad_block_ple.h:176-195,182,212-225;
arch/common/rad_block_hc.h:275; arch/common/rad_arch.h:928-937,1165-1171;
arch/qwen4exp_fp8/qwen4exp_fp8.cpp:64-65,321-324,356-365,390-396,571,1001-1004,1564-1568,2515,2519-2520;
kernelcommon/rad_gpu_fp8_layout.h:932-936; libavx/avx_rows.h:48; libavx/avx_ngram.cpp:12-13,17-18,26-29,
435,1401; libr4d/r4d_rows.cpp:946-969,972-983,985-996,998-1009,1011-1022,1004,1008,2085-2091,2482-2485,
2983-2993,3852-3931,3936-4009,4351,4357,5936-5937; libr4d/CMakeLists.txt:1-2,20,23;
libr4d/README.md:3,273; libr3d/r3d_rows.cpp:3237; abi/rad_kv_i4r.h:135;
data/recipes/qwen4-35b-a3b-iq5r-df2.recipe:36; data/recipes/qwen4-35b-a3b-iq6r-df2.recipe:76;
data/recipes/qwen4-35b-a3b-iqr-v4.recipe:26-27,31; docs/QWEN4-35B.md:3,39,50,68-77,102-108;
docs/KERNELS.md:9,43; docs/ARCHITECTURES.md:14; docs/GUIDE.md:128,212; plus
services/gpu/prod/values.yaml (this branch) - :158-256,1717,1915-1929,1949-1956,2001-2002,2225,
2499-2503,2580,2593-2594,2735-2739,2799,2841-2847,2843,2905-2912,2907-2912,2923,2996,3039-3040,
3097-3104,3099-3104,3115,3255,3594-3601,3756,4041-4047,4168,4170,4172,4176-4420,4201-4205,4260,
4386-4392,4467-4471. Banked full write-up: /tmp/opencode/cf-161-d54-facts.md.)*

**Round-19 verdict (pin for D55):** a 16-bit ngram is PACK-domain, never serve-time (bf16-PLE recipes
already exist: iq5r-df2/iq6r-df2); q435 iq4r-v4-df2 + KV i4r DECLARE-RESOLVES on gfx1201 - all four KV
dtypes decode+prefill-row-covered at the trunk geometry, libr4d developed on the R9700; TP2 is clean on
mechanics (experts parity-split ~7.58 GiB/rank, PLE replicated over one shared row cache, hc env ABSENT,
no blocking refusals); and a radiance-q435-tp2 lane is schedulable - 2/2 r9700, exclusive of fn/q27-tp2/
q27-i4r/i4r/long-context boots, 20Gi/40Gi band class, RAM 162.60 <= 172.65 with q435 UP and
long-context DOWN. Boot prints adjudicate.
