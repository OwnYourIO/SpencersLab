# RESEARCH — AD-519 Post Plan Research (GGUF rad-convert import)

Post Plan Research, Lifecycle-checked, after Planning and before Initial
Deployment. Card `gY4ekz6TcBwev2QWS` (AD-519), branch
`ad-519-feat-glimmer-spellbreak-gguf-import`. Research run 2026-12-27.

Engine: `dev-researcher` `detailed_research`, requested deep —
`search_engine: searxng`, `strategy: langgraph-agent`, `iterations: 10`,
`questions_per_iteration: 5` — returned `research_id
00f393be-8723-4146-abbf-1d95e651e801`. Its own metadata reported
`iterations_requested: 1` / 5 iterations performed, so the requested depth is
not fully attested by the engine's metadata; the key gaps below were therefore
verified directly (HF API / raw READMEs / fork docs fetched in this run, marked
"directly read"). No fallback engine was substituted: `detailed_research` was
available and was used. Codeberg returned 403 on the API tree fetch, as
EXPLORE predicted; no `rad-convert --help` dump was retrieved in any source.

## TL;DR

1. **Q1 flag surface: UNCONFIRMED for 2.13.0 / `muse_glimmer`.** Generic
   `rad-convert` docs (2.1-lineage fork) say it packs `.gguf` / safetensors /
   HF dirs and that unmatched weights keep their checkpoint encoding, with
   `--imatrix`, `--draft-model`, `--tokenizer` / `--chat-template` — but no
   2.13.0 `--help` dump, no museglimmer GGUF-import example, and no evidence
   on mmproj / DFlash2 / tokenizer fate for a GGUF input exists.
2. **Q2: no new Glimmer GGUF→`.rad` or `rad-convert --lora` example.**
   `--lora` is real, but only as `--reuse <existing .rad> --lora <adapter>`
   (Qwen, built 2.6.0) — not a GGUF input. `--protect-edited` is a
   llama.cpp/NVFP4-pipeline flag, not a Radiance flag. No Radiance recipe
   does 208-tensor diff-vs-base protection.
3. **Q3: SETTLED — no rerun needed.** `spellbreak/Muse-Glimmer-1.5-30B-uncensored`
   contains BOTH a merged BF16 checkpoint (12 safetensors shards, 29.78B
   BF16 params) AND a standalone PEFT adapter (`lora/`, r=32, q/k/v/o,
   208 modules). The 208 edited tensors and the other 1,228 tensors are
   documented bit-for-bit / fp64-merge facts in the repo README.
4. **Q4: TP2+i8 is proven only for native packs, never for a GGUF-imported
   one.** eniga DynR9D proves TP2 on 2.13.0 but with bf16 KV (i8 explicitly
   untested, 262k example). gostar77 IQ4R-V4 proves the `museglimmer_ct`
   i8-only constraint but is Glimmer **1.0, TP1-only**. Tangenius U5 is
   single-card, Radiance 2.10.1, text-only tested.
5. **G-IMPORT: NOT import-ok on this evidence.** This is not a proven
   `import-failed` either — no attempt was run. RESEARCH.md alone does not
   ground the verdict; plan Q6's "yes" is overturned. See §G-IMPORT.

## Established facts carried (not re-litigated)

From prior research_ids `3bb85b3b-9790-4b5f-bb3a-f13d580c6f9e` and
`1602b5c0-0b99-484d-a02d-93edc97d159f`, as briefed: no prebuilt spellbreak
`.rad` exists; the spellbreak artifact is GGUF only; the museglimmer plugin
is i8 KV only; Radiance packs embed DFlash2 while the GGUF drafter is
separate (~1.88 GB); recipe builds from HF/BF16 re-quantize and discard the
GGUF imatrix / Q8_0 protection unless recreated; no published Radiance
recipe does diff-vs-base 208-tensor protection. This round confirms all of
them and adds the Q3 settlement above.

## Q1 — rad-convert 2.13.0 flag surface and GGUF-import behaviour for muse_glimmer

### What is evidenced

- `rad-convert` packs a Hugging Face or GGUF checkpoint into a `.rad`
  container, using recipes from `data/recipes/` — fork README
  "Convert a Checkpoint" (directly read; 2.1-lineage fork `rkcth/radiance`,
  NOT the 2.13.0 fleet image). The fork's `docs/TOOLS.md` (directly read)
  gives the common-flag list: `--recipe`, `--quant`, `--list-quantizers`,
  `--draft-model DIR`, `--add FILE`, `--tokenizer` / `--tokenizer2` /
  `--chat-template`, `--imatrix`, `--set`, `--max-ctx` / `--max-tok` /
  `--kv-cache-dtype bf16|i8`, `--gpus`, `--reuse C --in-place [--replace]`.
  It states: "Packs a `.gguf`, `.safetensors`, `index.json`, or Hugging Face
  checkpoint directory" and, for recipes, "Unmatched weights keep their
  checkpoint encoding." Its quantiser list includes `ggml` (19 llama.cpp
  K-/I-quant formats, `q4_0`..`q8_0`, `q2_K`..`q6_K`, `iq1_s`..`iq4_xs`).
  **No `--lora` and no `--protect-edited` appear in that list.** This is a
  pre-2.13 surface: `--lora` demonstrably exists by 2.6.0 (below), so the
  fork list cannot be used as the 2.13.0 surface in either direction.
- `--lora` exists by 2.6.0, in `--reuse` form only: davetha's Qwen4 IQ8R
  MultilingualFix card (directly read) states it "was converted with
  `rad-convert --reuse qwen4-35b-a3b-iq8r.rad --lora <adapter> --draft-model
  <Dflash2>`", every trunk/expert weight copied byte-for-byte, only the
  merged `lm_head` and drafter quantized; "Needs Radiance 2.5.0 or newer
  (built with 2.6.0)". The input is an existing `.rad`, not a GGUF and not
  a BF16 directory. No Glimmer `--lora` example was found in this round.
- Generic GGUF→`.rad` claims do not survive direct reading. nuvoid's
  Qwen-Image-Edit-2511 card (directly read) advertises "IQ8R-from-GGUF",
  but states: "rad-convert 2.9.0 has no `qwenimageeditplus` reader for
  `gguf_ftype_7`, so `tools/gguf_bridge.py` first dequantises the Unsloth
  Q8_0 GGUF … back into safetensors shards", then runs the same IQ8R RTN
  recipe. That is a dequantise-then-re-quantize bridge, not a direct GGUF
  positional import, and it discards the source encoding. The deep-research
  summary's stronger reading ("proves a GGUF input path exists") is
  corrected here.
- The spellbreak GGUF repo itself (directly read, HF API + README):
  `gguf.architecture: muse-glimmer`, `context_length: 1048576`, embedded
  `chat_template` present in GGUF metadata, `quantize_imatrix_file`
  present. Files: IQ3_S, IQ3_XXS, IQ4_XS, Q4_K_M (18.43 GB, "recommended"),
  Q5_K_M, Q6_K, Q8_0, `mmproj-BF16.gguf` (3.85 GB, "bit-identical to
  upstream"), `*-lora-F16.gguf` (117.6 MB), `*-imatrix.gguf` (26.8 MB).
  All sub-8-bit quants were built with `--protect-edited` (llama.cpp
  quantizer), keeping all 208 edited self-attention projections at Q8_0,
  calibrated with a full 1,652-chunk imatrix. The README's `--lora` /
  `--mmproj` examples are `llama-server` flags, not `rad-convert` flags.
  No DFlash2/drafter file appears in the GGUF repo's file list.

### Component-by-component fate for a museglimmer GGUF import

| Component | Evidence | Fate on GGUF import |
|---|---|---|
| Blocks / imatrix / Q8_0 protection | Fork docs: unmatched weights keep checkpoint encoding; `--imatrix` exists (pre-2.13). A no-recipe pack-as-is import *plausibly* preserves GGML encodings, but serving GGML K-quants under `museglimmer_ct` at TP2/i8 is unproven. With a recipe, re-quantization discards the imatrix/Q8_0 protection (established fact, re-confirmed by nuvoid's bridge). | **Unknown.** No museglimmer GGUF-imported pack exists. |
| mmproj / vision | Native Radiance packs embed a BF16 vision tower in the single `.rad` (gostar77, eniga, Tangenius READMEs, directly read). The GGUF `mmproj-BF16.gguf` is a llama.cpp vision projector, a separate file. Fork docs offer `--add` / `--tokenizer` / `--draft-model` but no mmproj-specific flag. | **Unknown.** Import attempt must source vision explicitly (BF16 base or `--add`) and verify. |
| DFlash2 | `--draft-model` exists in fork docs and in the 2.6.0 `--reuse --lora` example. The GGUF repo ships no drafter file; the drafter is the separate Meta assistant (~1.88 GB, established fact). | **Unknown for GGUF import.** Needs `--draft-model` sourcing + verification. |
| Tokenizer / chat template | GGUF metadata embeds a chat template (HF API, directly read). Fork docs have `--tokenizer` / `--chat-template` overrides. Tangenius (directly read) needed a `muse15.jinja` adaptation because "Meta's own template uses Jinja syntax that Radiance 2.10.1 does not parse" — extraction does not imply acceptance on 2.13.0. | **Unknown for GGUF import.** |

**Q1 verdict:** the exact 2.13.0 flag surface for `muse_glimmer` is still
unretrieved. The import is plausible from generic docs but unproven in the
one form that matters (2.13.0, museglimmer, Q4_K_M GGUF, blocks/mmproj/
DFlash2/template). The owner/CI leg must capture `rad-convert --help` from
the 2.13.0 image and run the import attempt; this round cannot substitute
for it.

## Q2 — Published Glimmer GGUF→.rad / --lora, and 208-tensor / --protect-edited recipes

- **No new Glimmer GGUF→`.rad` conversion and no Glimmer `rad-convert
  --lora` example** were found (deep pass + direct reads). Every Glimmer
  Radiance pack found is native/BF16-derived: Danielkgr IQ4R (AtomicChat
  refusal-direction edit on Meta BF16 + DFlash2 in one RAD2 file),
  60k41p IQ8R (GPTQ in Hadamard domain, ViT-G/14 + DFlash2), StillDeadcode
  `muse-glimmer-30b-iq8r-dflash` (35.7 GiB, Radiance 2.1.0+), gostar77
  IQ4R-V4 (Radiance-native, locally supplied DFlash2), Tangenius U5 (from
  Meta full-precision + DFlash2), eniga DynR9D (from Meta 1.5 BF16 +
  assistant). The spellbreak NVFP4-Basalt pack is a different engine
  (jesdga95/basalt converter), not a `.rad`.
- **`--protect-edited` is not a Radiance flag.** Hits are llama.cpp GGUF
  builds (spellbreak GGUF README, directly read: "built with
  `--protect-edited`") and NVIDIA Model Optimizer NVFP4. No Radiance
  recipe, `rad-convert` command, or museglimmer card uses it.
- **208-tensor protection remains outside Radiance recipes.** The 208
  edited projections are `q_proj`/`k_proj`/`v_proj`/`o_proj` × 52 layers
  (spellbreak BF16 README, directly read; adapter config `n_modules: 208`,
  `target_modules: [k_proj, o_proj, q_proj, v_proj]`). No source
  enumerates a Radiance recipe recreating that set by diff-vs-base. The
  established premise stands.
- **Correction to the plan's fallback (b) wording:** the published
  `lora-F16.gguf` is a `llama-server --lora` artifact. The Radiance
  `--lora` form evidenced is `--reuse <existing .rad> --lora <adapter>`
  (PEFT-style adapter, as in the Qwen example). A Glimmer fallback (b)
  would therefore need a base Glimmer `.rad` first, then `--reuse --lora`
  with the published PEFT adapter — not "Meta BF16 + lora-F16.gguf" as a
  single step. Whether `rad-convert --lora` accepts the spellbreak PEFT
  adapter on `museglimmer_ct` is unproven; the adapter targets only
  attention projections, which is the favourable case.

## Q3 — Usable merged BF16 checkpoint / PEFT adapter in spellbreak/Muse-Glimmer-1.5-30B-uncensored

**Settled by direct HF API read** (`/api/models/spellbreak/Muse-Glimmer-1.5-30B-uncensored`,
fetched in this run; the deep pass had failed to retrieve this file tree):

- Merged BF16 checkpoint: `model-00001-of-00012.safetensors` …
  `model-00012-of-00012.safetensors`, `model.safetensors.index.json`,
  `config.json`, `generation_config.json`, `processor_config.json`,
  `tokenizer.json`, `tokenizer_config.json`, `chat_template.jinja`.
  API metadata: `safetensors.parameters.BF16 = 29,776,626,688`,
  `totalFileSize = 59,553,565,388`, architecture
  `MuseGlimmerForConditionalGeneration`, `model_type: muse_glimmer`.
- PEFT adapter, same repo: `lora/adapter_config.json` +
  `lora/adapter_model.safetensors`. Directly read config: `peft_type:
  LORA`, `r: 32`, `target_modules: [k_proj, o_proj, q_proj, v_proj]`,
  `base_model_name_or_path: meta-models/Muse-Glimmer-1.5-30B`,
  `spellbreaker_meta.n_modules: 208`. (Note: the config's top-level
  `lora_alpha: 32.0` differs from `spellbreaker_meta.alpha: 64.0` — an
  owner check item when using the adapter, not a blocker.)
- Repo README (directly read): "An uncensored attention-only LoRA merge
  of `meta-models/Muse-Glimmer-1.5-30B` (BF16, 29.6B dense causal
  transformer with perception encoder)"; "Edited weights: 208
  self-attention projections …; all 1,228 remaining tensors … are
  bit-for-bit identical to upstream"; "Merge precision: Single-rounding
  `fp64` CPU merge … The standalone PEFT LoRA adapter is included under
  `lora/`."

**Implication:** fallback (a) — a Radiance recipe build directly from the
published merged BF16 checkpoint — is viable without any training rerun,
and fallback (b) — `--reuse --lora` onto a base `.rad` — has a published
PEFT adapter to use. Fallback (c) (`spellbreaker --peft` regeneration onto
Meta BF16) is redundant as a *training* step: the edit already exists in
published form. What (a)/(b) still need is the Radiance re-quantization
step, and recreating the 208-tensor Q8_0 protection inside a Radiance
recipe remains undemonstrated (Q2). The GGUF repo's `lora-F16.gguf` is a
separate, llama.cpp-only form of the same edit.

## Q4 — TP2 / i8 KV for a GGUF-imported pack on 2.13.0; fallback recipe choice

### Proven vs unproven

- TP2 + i8 is proven for **native** museglimmer packs on older Radiance:
  StillDeadcode IQ8R card (`tp: 2`, `kv-cache-dtype: i8`, Radiance 2.1.0+);
  Danielkgr IQ8R (94,901-token session, Radiance 2.10.0, TP2, i8 KV,
  262,144 context).
- **No source shows a GGUF-imported, non-native-quant museglimmer pack at
  any version**, let alone TP2+i8 on 2.13.0. A GGUF pack-as-is import
  would carry GGML encodings, not Radiance-native quant formats; whether
  `museglimmer_ct` serves those at TP2/i8 is exactly the unproven leg.
- Window and KV spelling in the plan are corroborated: GGUF API
  `context_length: 1048576` (directly read); `museglimmer_ct` i8-only
  constraint (gostar77, directly read: "This container's plugin supports
  the i8 KV cache; use `kv-cache-dtype: i8` (E4M3/fp8 KV is not supported
  by this plugin)"). No change to `1048576` / `i8` / TP `"2"` /
  `NUM_SPECULATIVE_TOKENS: "15"` (eniga's 2.13.0 TP2 serving example uses
  15 drafts).

### Fallback comparison (directly read READMEs)

| Recipe | Version | TP2 | i8 KV | Other |
|---|---|---|---|---|
| **eniga DynR9D / IQR5-6** | Glimmer **1.5**; official 2.12.0+, tests used **2.13.0** | Yes — one or two cards tested, 2.13.0, 262k, 8 seqs, 15 drafts | **Not tested** — measured with bf16 KV; card states "Not tested: … an int8 KV cache with this file"; example `max-model-len: 262144`, `tp-wire: exact` | k/v stay bf16; vision tower bf16. Closest 1.5 / 2.13.0 base. |
| **gostar77 IQ4R-V4** | Glimmer **1.0** (`meta-models/Muse-Glimmer-30B`); Radiance 2.1.0+ | **No** — example `tp: 1`, `max-model-len: 131072`, TP1 validation only | Yes as plugin constraint (i8 only, fp8 unsupported); recipe converts from BF16 base + DFlash2, explicit `--tokenizer` / `--chat-template` | Proves i8-only + recipe shape, not a 1.5 TP2 candidate. |
| **Tangenius U5** | Glimmer 1.5; tested on gfx1201 with a **2.10.1** build | No — single 32 GB card | Not documented | Vision tower included but "only text was tested"; Meta chat template not parseable by 2.10.1, needed `muse15.jinja`. Weakest. |

**Fallback ordering (corrected from the deep pass, which ranked gostar77
first on i8 grounds):** start from an eniga-style 1.5 recipe applied to
the published spellbreak merged BF16 (Q3) — it is the only 1.5 recipe
proven at TP2 on 2.13.0 — and make i8 KV + 1,048,576 window an explicit
test gate, not an assumption. Use gostar77 only as evidence that
`museglimmer_ct` is i8-only and for its BF16→recipe conversion shape;
porting it to 1.5/TP2 is unproven work. Tangenius U5 is last resort.
All three are native re-quants from full-precision/BF16, so all discard
the GGUF imatrix/Q8_0 protection unless that protection is recreated —
which no published Radiance recipe demonstrates.

## Contradictions and corrections

1. Deep pass: nuvoid "IQ8R-from-GGUF" proves a GGUF input path. Direct
   read: rad-convert 2.9.0 had no GGUF reader for that architecture; a
   `gguf_bridge.py` dequantised the GGUF to safetensors first. The
   generic GGUF-import claim is therefore weaker than the deep pass
   stated.
2. Deep pass: gostar77 IQ4R-V4 is a TP2/i8 fallback candidate. Direct
   read: it is Glimmer 1.0, TP1-only, 131,072 example. It evidences the
   i8-only plugin constraint, not TP2.
3. Deep pass: eniga DynR9D "dyn8-i8 variant mentioned". Direct read: the
   DynR9D file itself was measured with bf16 KV and i8 is explicitly
   "Not tested" for this file; `dyn8-i8` is a separate, larger (36.3 GiB)
   repo. Do not read i8 support into the DynR9D measurements.
4. Deep pass: BF16 repo file tree unretrieved. Direct HF API read
   settles it (Q3) — merged BF16 **and** PEFT adapter both present.
5. No source contradicts the established facts listed above; none
   contradicts the plan's `i8` KV, `1048576` window, or TP2 geometry.

## Plan Open questions adjudication

- **Q1 served-id `muse-glimmer-30b-spellbreak`:** No published `.rad`
  served-id exists to correct it; it remains a repo-local naming choice,
  not upstream evidence. Keep as best guess for the parked wiring. If the
  pack lands via a Radiance-native re-quant recipe (fallback), the
  served-id should follow that quant family instead — that change would
  alter chunk shape and goes to coord as needs-replan, not a silent edit.
- **Q2 quant Q4_K_M:** Confirmed as the GGUF repo's own recommendation
  (18.43 GB, imatrix, 208 tensors at Q8_0). It settles the *import
  input*, not the served encoding: with a recipe the source quant is
  discarded; without one, serving GGML K-quants at TP2/i8 is unproven.
  Keep.
- **Q3 built `.rad` location (owner HF upload, PLACEHOLDERs):** unchanged
  by research.
- **Q4 mmproj in the `.rad` lane:** plan guess "no" needs narrowing, not
  reversal of the lane shape. Native `.rad` packs carry the vision tower
  inside the container (sourced from the BF16 base in every published
  conversion), while the GGUF `mmproj-BF16.gguf` is a llama.cpp-side
  projector. C01's env shape is unaffected (vision is pack-internal), but
  the owner-leg import command must source vision explicitly and verify
  it; a GGUF-import attempt that silently drops mmproj is a failure mode
  to check, not a lane edit.
- **Q5 PVC/disk space word:** unchanged; owner leg.
- **Q6 RESEARCH.md alone grounds G-IMPORT:** **OVERTURNED.** The plan's
  basis was a `rad-convert --help` flag-surface confirmation plus
  artifact facts. This round retrieved neither a 2.13.0 `--help` dump
  nor a museglimmer GGUF-import example, and corrected the generic
  GGUF claim. RESEARCH.md alone cannot record `import-ok`. The real
  import attempt (owner/CI) is now a required leg, not an optional one.

## G-IMPORT implication

**Verdict: import-unproven — do not record `import-ok`.** The evidence
does not support launching C01 on flag-surface/artifact grounds, because
the flag surface for 2.13.0 / `muse_glimmer` was not confirmed and the
generic GGUF claim was weakened on direct reading. It is also not a
proven `import-failed`: no import was attempted, and generic docs make a
GGUF input plausible (pack-as-is keeps checkpoint encodings; `--imatrix`,
`--draft-model`, `--tokenizer`/`--chat-template` exist in older docs).

Coord options, in order:

1. **Dispatch the owner/CI leg first:** capture `rad-convert --help` from
   the 2.13.0 image, attempt the Q4_K_M import, and check offline
   (`rad-info`), vision, DFlash2, chat template, and TP2+i8 boot. Then
   re-decide G-IMPORT on attempt evidence. This preserves the
   import-first direction without assuming it.
2. If coord wants C01's parked, PLACEHOLDER lane wiring decoupled from
   the import proof, that is a **plan change** (Q6's basis and the gate
   definition in the Wave order) — set `plan_status: needs-replan` and
   re-author the gate; do not launch C01 claiming `import-ok` on this
   research.
3. Do **not** author fallback chunks yet: no failure evidence exists, and
   Q3 shows fallbacks (a)/(b) need no training rerun if the import fails
   — but they remain evidence-gated per owner direction.

A finding that would change the plan if it emerges from the attempt:
served-id spelling, KV/window (both currently corroborated), flag
surface (unconfirmed here), or artifact identity (Q3 settled — merged
BF16 + PEFT adapter present, which *strengthens* the fallback but does
not rescue the import path).

## Open questions (remaining)

1. `rad-convert --help` / source dump for 2.13.0: does it accept a
   `muse_glimmer` GGUF positional input, and what does it do with blocks,
   imatrix, mmproj, DFlash2, tokenizer, and chat template?
2. Does a pack-as-is (no-recipe) GGUF→`.rad` serve at TP2 + i8 KV on
   `museglimmer_ct`? (Owner/CI boot test; no published evidence.)
3. Does `rad-convert --reuse --lora` accept the published spellbreak
   PEFT adapter (`lora/`, r=32) on a Glimmer base `.rad`? And does it
   respect the adapter's `lora_alpha` (config says 32.0, training meta
   says 64.0)?
4. Can a Radiance recipe recreate 208-tensor Q8_0 protection by
   diff-vs-base against `meta-models/Muse-Glimmer-1.5-30B`? No published
   recipe does this; the merged BF16 (Q3) makes the diff computable.
5. eniga DynR9D (or a spellbreak variant of it) at i8 KV and
   1,048,576 window on 2.13.0 — untested in any published source.

## Adjacent

- The BF16 repo's eval claims (audn 97.1% delivered, GPQA 90.4%, MMLU
  88.25% vs base 88.88%) are the publisher's own numbers, not
  independently verified here; they do not affect the lane shape.
- `spellbreak/Muse-Glimmer-1.5-30B-uncensored` was created
  2026-12-22, last modified 2026-12-27; the GGUF repo was created
  2026-12-23, last modified 2026-12-27 (HF API, directly read) — both are
  live, current artifacts, not stale snapshots.

## Sources

Directly read in this run (webfetch):

- HF API `spellbreak/Muse-Glimmer-1.5-30B-uncensored` — file tree,
  BF16 params, architecture: https://huggingface.co/api/models/spellbreak/Muse-Glimmer-1.5-30B-uncensored
- HF API `spellbreak/Muse-Glimmer-1.5-30B-uncensored-GGUF` — file
  tree, `gguf` metadata (architecture, context 1048576, chat template):
  https://huggingface.co/api/models/spellbreak/Muse-Glimmer-1.5-30B-uncensored-GGUF
- BF16 repo README + `lora/adapter_config.json`:
  https://huggingface.co/spellbreak/Muse-Glimmer-1.5-30B-uncensored
- GGUF repo README: https://huggingface.co/spellbreak/Muse-Glimmer-1.5-30B-uncensored-GGUF
- `rkcth/radiance` fork README + `docs/TOOLS.md` (2.1-lineage, not 2.13.0):
  https://github.com/rkcth/radiance
- davetha Qwen4 IQ8R MultilingualFix (`--reuse --lora`, built 2.6.0):
  https://huggingface.co/davetha/Qwen4-35B-A3B-Radiance-IQ8R-DFlash2-MultilingualFix
- nuvoid Qwen-Image-Edit-2511 (GGUF bridge, 2.9.0):
  https://huggingface.co/nuvoid/radiance-qwen-image-edit-2511
- gostar77 IQ4R-V4: https://huggingface.co/gostar77/muse-glimmer-30b-iq4r-v4-radiance
- eniga DynR9D: https://huggingface.co/eniga/Muse-Glimmer-1.5-30B-IQR5-6-DynR9D-DFlash2-IQR3-4
- Tangenius U5: https://huggingface.co/Tangenius/Muse-Glimmer-1.5-30B-U5-DFlash2-Radiance

Via `dev-researcher detailed_research` (research_id
`00f393be-8723-4146-abbf-1d95e651e801`, searxng / langgraph-agent):

- Danielkgr IQ8R / uncensored IQ4R Radiance cards; 60k41p IQ8R; StillDeadcode
  `muse-glimmer-30b-iq8r-dflash`; AMDai serving guide; Codeberg
  `StillDeadcode/radiance` main page (build/run examples only, no flag
  dump); Abiray GSQ-RCO GGUF; vwdubb NVFP4-Basalt; spellbreak Gemma-4
  `--protect-edited` cards. These corroborate the "no published
  museglimmer GGUF→.rad / --lora / 208-tensor recipe" negative findings;
  where the deep pass and a direct read disagreed, the direct read
  governs (see Contradictions).

## Research round 2 — descriptor-changing flag for `gguf_ftype_15` (2026-12-28/29; INCONCLUSIVE)

Question restated: after the `.gguf` rename fix, `rad-convert --arch
museglimmer -o out.rad in.gguf` reads 731 tensors, arch `museglimmer`,
quant `gguf_ftype_15`, then fails: `no architecture plugin claims
'museglimmer' at quantisation 'gguf_ftype_15'. 'museglimmer' is served
at: (unquantised), compressed-tensors.` Does any flag change the
quantisation-descriptor dispatch for GGUF input?

### Verdict: INCONCLUSIVE — no descriptor-changing flag confirmed for 2.13.0

**No** flag (`--quant`, `--list-quantizers`, `--format`, `--dequant`,
`--fp16`, `--recipe`, or any other) is *confirmed* for Radiance 2.13.0
to re-describe, dequantise, or requantise a GGUF K-quant input onto a
served `museglimmer` descriptor. Equally, no primary source was
retrieved in this round that *refutes* such a flag. The verdict is
therefore **inconclusive, not "no flag exists"**: the only `--help`
surface on record is a pre-2.13 fork, and no 2.13.0 `--help` dump,
source tree, or release note was retrieved. Probing was stopped by
coord before upstream source could be settled; this section records
only what is already established, with unproven items marked as such.

### 1. `--help` surface — what is (and is not) evidenced

- **UNPROVEN for 2.13.0.** No captured `rad-convert --help` dump
  exists in the repo or in any source read so far (see Q1 above:
  "no `rad-convert --help` dump was retrieved in any source";
  EXPLORE §L.1: "No captured 2.13.0 `--help` dump exists in the
  repo"). Codeberg returned 403 on the API tree fetch in the
  prior round; no source file for the quantisation dispatch was
  read in this round either.
- **Pre-2.13 fork only (not 2.13.0 evidence).** `rkcth/radiance`
  (2.1-lineage), `docs/TOOLS.md`, directly read in the prior round:
  common flags include `--recipe`, `--quant`, `--list-quantizers`,
  `--draft-model`, `--add`, `--tokenizer`/`--tokenizer2`/
  `--chat-template`, `--imatrix`, `--set`, `--max-ctx`/`--max-tok`,
  `--kv-cache-dtype bf16|i8`, `--gpus`, `--reuse`. It says
  `rad-convert` "Packs a `.gguf`, `.safetensors`, `index.json`, or
  Hugging Face checkpoint directory" and "Unmatched weights keep
  their checkpoint encoding." Whether `--quant` / `--list-quantizers`
  survive into 2.13.0, and what values they take there, is
  **unproven**. Source:
  https://github.com/rkcth/radiance
- **2.9.0-era `--quant` is a per-weight override, not a global
  descriptor selector.** cf-255 RESEARCH records
  `--quant 'blk.*.ple_ngram.weight=cast:dtype=bf16'` — a
  per-weight expression. No source shows `--quant` overriding the
  *input* descriptor (`gguf_ftype_15`) or selecting an output
  quantiser for a GGUF input. **Unproven** that any `--quant` form
  maps a K-quant GGUF onto `(unquantised)` or `compressed-tensors`.
- **Live invocations in this repo pass no descriptor flag.**
  `charts/radiance/values.yaml` build.sh FORM runs
  `rad-convert --arch "$ARCH" -o "$OUTPUT" "$GGUF"` and
  `containers/radiance-glimmer-import/import.sh` gates only
  `-o/--output`, `--arch`, `--recipe`, `--draft-model`,
  `--tokenizer`, `--chat-template` on its `--help` capture — it
  has no `--quant` handling at all (EXPLORE §L, §K). The C04
  `build:` `quant: Q4_K_M` is a label rendered into `QUANT=` only;
  it is never passed to `rad-convert`.

### 2. `museglimmer` dispatch — what `(unquantised)` / `compressed-tensors` mean

- **Established by the live error itself (EXPLORE §L.1, §L root
  cause):** dispatch is keyed on the `(arch, quantisation-descriptor)`
  pair. `museglimmer` plugins exist only for descriptors
  `(unquantised)` and `compressed-tensors`; `gguf_ftype_15` is a
  descriptor no plugin claims.
- **`gguf_ftype_15` is the Q4_K_M file's descriptor — repo-tied.**
  Run 3908 read the Q4_K_M GGUF (18,430,160,000 B, sha256
  `5bc019a9…82cde`) and rad-convert reported 731 tensors, arch
  `muse-glimmer`, quant `gguf_ftype_15` (DECISIONS.md:28;
  STATE.json:23; EXPLORE §L.1). The numeric GGML `ftype` enum
  table is **not** in-repo (external GGML knowledge only, not
  web-verified in this round); the pairing Q4_K_M ↔ `gguf_ftype_15`
  is evidenced, the enum table is inferred.
- **`compressed-tensors` is the `museglimmer_ct` plugin family.**
  gostar77 IQ4R-V4 (directly read, prior round) proves the
  `museglimmer_ct` i8-only constraint and a BF16→recipe conversion
  shape (Glimmer 1.0, TP1); eniga DynR9D proves Glimmer 1.5 at TP2
  on 2.13.0 from BF16 (bf16 KV measured, i8 explicitly untested).
  `(unquantised)` means a full-precision (BF16/F16/F32) checkpoint
  with no Radiance quant applied. What a `compressed-tensors`
  descriptor looks like on the wire, and whether a GGUF could ever
  be described that way, is **unproven** — no source read defines
  the descriptor vocabulary.
- **Pack-as-is preserves the source descriptor.** Fork docs:
  "Unmatched weights keep their checkpoint encoding" (prior round,
  2.1-lineage). On that basis the descriptor reaching dispatch is
  the source GGUF's, unchanged — consistent with the observed
  `gguf_ftype_15` failure, but the preservation claim itself is
  pre-2.13 evidence only and is **unproven for 2.13.0**.

### 3. Published GGUF-import examples — none for museglimmer

- **No published example** of `rad-convert` importing a GGUF (any
  arch) into a `.rad` via a descriptor-changing flag was found in
  the prior round's deep pass plus direct reads. The closest
  precedent, nuvoid Qwen-Image-Edit-2511, is a
  *dequantise-first bridge*: rad-convert 2.9.0 had no
  `qwenimageeditplus` reader for `gguf_ftype_7`, so
  `tools/gguf_bridge.py` dequantised the Unsloth Q8_0 GGUF back
  into safetensors shards, then ran the same IQ8R RTN recipe
  (directly read; prior round Q1). That is a dequantise-then-
  requantise bridge, not a direct GGUF positional import and not
  a `--quant`/`--dequant` flag use. Source:
  https://huggingface.co/nuvoid/radiance-qwen-image-edit-2511
- Every published Glimmer Radiance pack found is native/BF16-derived
  (Danielkgr IQ4R, 60k41p IQ8R, StillDeadcode IQ8R, gostar77
  IQ4R-V4, Tangenius U5, eniga DynR9D) — no Glimmer GGUF→`.rad`
  conversion exists in any version read (prior round Q2).
- `rad-info` is **unproven** as a descriptor readout: no
  `rad-info` output is captured anywhere in the repo; only grep
  expectations (`architecture|quant|context|chat-template|drafter`)
  are authored in `import.sh` (EXPLORE §L.1). Whether `rad-info`
  prints the quantisation descriptor, and in what spelling, is
  itself a probe result.

### 4. If no flag exists — BF16-safetensors + recipe (fallback, conditionally supported)

- **Conditionally supported, not yet proven for this model.**
  The published merged BF16 checkpoint (12 safetensors shards,
  29.78B BF16 params) and PEFT adapter (`lora/`, r=32,
  q/k/v/o, 208 modules) are settled by direct HF API read
  (prior round Q3; source:
  https://huggingface.co/api/models/spellbreak/Muse-Glimmer-1.5-30B-uncensored).
  An eniga-style 1.5 recipe from that BF16 checkpoint is the
  only path with a proven `museglimmer_ct` precedent (eniga
  DynR9D, TP2 on 2.13.0, bf16 KV; i8 KV and 1,048,576 window
  remain explicit test gates, not assumptions).
- **Caveats (unproven / known losses):** re-quantisation discards
  the GGUF imatrix and the Q8_0 protection on the 208 edited
  tensors; no published Radiance recipe recreates that protection
  by diff-vs-base (prior round Q2). `rad-convert --reuse --lora`
  is evidenced only for a non-Glimmer base `.rad` (davetha Qwen4,
  built 2.6.0); whether it accepts the spellbreak PEFT adapter on
  `museglimmer_ct` is **unproven**.
- No GGUF variant in a served descriptor exists in the spellbreak
  GGUF repo (file list directly read, prior round Q1): only
  IQ3_S, IQ3_XXS, IQ4_XS, Q4_K_M, Q5_K_M, Q6_K, Q8_0,
  `mmproj-BF16.gguf`, `*-lora-F16.gguf`, `*-imatrix.gguf` — no
  unquantised trunk GGUF and no `compressed-tensors` GGUF.

### Contradictions and how to weigh them

1. Fork `docs/TOOLS.md` lists `--quant` / `--list-quantizers`, but
   they are 2.1-lineage. They cannot prove or refute a 2.13.0
   flag in either direction. The 2.9.0 `--quant` form on record is
   a per-weight override, which cuts against reading `--quant` as
   a descriptor switch — but that is 2.9.0 evidence, not 2.13.0.
2. Generic "rad-convert packs a `.gguf`" (fork docs) vs. the live
   `gguf_ftype_15` dispatch failure: reading a GGUF and serving
   its descriptor are different steps; the first is proven
   (731 tensors read), the second is not. Do not collapse them.

### Implications for the plan

- **Do not author a descriptor flag from fork docs.** No
  `--quant`/`--format`/`--dequant`/`--fp16` value that changes
  dispatch is evidenced for 2.13.0. The build FORM's
  `quant: Q4_K_M` label must not be mistaken for a flag.
- **The settler is a live probe, and it is the only one:**
  in the pinned `docker.io/stilldeadcode/radiance:2.13.0` image,
  run `rad-convert --help` (full dump, committed to the ticket
  folder) and `rad-info` on the downloaded Q4_K_M GGUF / on any
  produced `.rad`. If `--help` shows a descriptor-changing flag
  (name + values), retry the import with it and re-check with
  `rad-info`. If it shows none, the BF16-safetensors + recipe
  route (§4) is the direction, with i8 KV / 1,048,576 window /
  208-tensor protection as explicit gates.
- G-IMPORT stays **import-unproven** until that probe lands;
  this round does not change the prior verdict.

### Open questions (remaining)

1. `rad-convert --help` dump for 2.13.0: does any flag
   re-describe / dequantise / requantise a GGUF input, and what
   values does it take?
2. `rad-info` on the Q4_K_M GGUF: what descriptor does it record?
3. Descriptor vocabulary: what does a `compressed-tensors`
   descriptor require of the input, and can a GGUF ever carry one?
4. As before: `--reuse --lora` with the spellbreak PEFT adapter
   on a Glimmer base `.rad`; 208-tensor Q8_0 protection in a
   Radiance recipe; eniga-style recipe at i8 KV + 1,048,576
   window on 2.13.0.

### Sources (round 2 — only sources actually read / established)

- `rkcth/radiance` README + `docs/TOOLS.md` (2.1-lineage fork,
  pre-2.13): https://github.com/rkcth/radiance — flag list,
  GGUF packing claim, "unmatched weights keep their checkpoint
  encoding". Read in the prior round; cited here as
  pre-2.13 only.
- nuvoid Qwen-Image-Edit-2511 card (gguf_bridge.py dequantise
  bridge, rad-convert 2.9.0): https://huggingface.co/nuvoid/radiance-qwen-image-edit-2511
- HF API, spellbreak merged BF16 repo (file tree, BF16 params):
  https://huggingface.co/api/models/spellbreak/Muse-Glimmer-1.5-30B-uncensored
- Repo evidence read this round (no new web fetches): EXPLORE.md
  §K, §L; DECISIONS.md:28 / STATE.json run-3908 facts; prior
  RESEARCH.md Q1–Q4 and Sources list above.
- **Not retrieved (stated explicitly):** no 2.13.0 `rad-convert
  --help` dump, no StillDeadcode/radiance source tree, no
  2.13.0 release notes, no `rad-info` output. Upstream probing
  was stopped by coord; those gaps are the reason the verdict is
  INCONCLUSIVE rather than NO.