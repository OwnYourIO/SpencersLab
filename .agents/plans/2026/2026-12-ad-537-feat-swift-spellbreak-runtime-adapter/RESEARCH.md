# RESEARCH — AD-537: Spellbreak runtime PEFT adapter on the Swift-Qwen4 IQ4R TP2 lane

Research run 2026-12-31, `agent-research`, board card AD-537 (AI-Dev), branch
`ad-537-feat-swift-spellbreak-runtime-adapter`. Two asks as briefed:
**Ask A** — does Radiance serve runtime PEFT/LoRA adapters for TEXT models (version floor,
config keys, addressing, weight-encoding coverage, TP2, stock-vs-fork)?
**Ask B** — does the Spellbreak PEFT adapter artifact for the Qwen4 base exist as a real
PEFT directory (files, config values, hashes, provenance, pins)?

Method: `global-searxng` survey + `webfetch`/`curl` direct reads. Upstream Codeberg
(`codeberg.org/StillDeadcode/radiance`) is **restricted**: repo root answers 200 but every
tested repo path (raw file, tag tree, issue #1594) 404s — upstream content is therefore read
via first-party *site* docs (`radiance.stilldeadco.de`, rendered for v2.13.0) and GitHub
mirrors, each labelled. Nothing is guessed; unreadable items are stated as such.

Confidence markers: **[first-party-doc]** project site/docs, **[mirror]** upstream content
via a GitHub mirror (fork branches clearly flagged), **[third-party]** someone else's repo
reading, **[direct-read]** artifact bytes fetched in this run, **[unverifiable]**.

## TL;DR

1. **Ask A mostly YES on STOCK.** Runtime text-model LoRA on rotated int8/IQR GEMMs landed
   in Radiance **2.13.0** (fleet image; first-party changelog). The lane's 2.10.0 owner-HOLD
   predates it — moving the HOLD to ≥2.13.0 is the gate.
2. Config keys, `<base>:<adapter>` addressing, `/v1/models` advertising, and the
   load/unload endpoint bodies are all established from first-party docs + mirror source.
3. The handoff's "rank-over-slot is SILENTLY TRUNCATED" claim is **wrong for text models**:
   an adapter above `max-lora-rank` (default **16**) is **refused**; truncation is the
   generator path. Must author `max-lora-rank: 32`.
4. **Ask A encoding nuance:** stock binds `i8a8h` (incl. U5 **TCQ/trellis** rungs — "5-bit
   trellis") and `w4a8i8_asym`; it does NOT bind **U5-asymmetric `w5a8i8`** — which is exactly
   what radiance-omni PR #147 adds. The djeddyau pack's own card says its trunk is
   "int8 (rotated) / 5-bit **trellis**" → stock-bindable per evidence; the live `rad-info
   --weights-dump` probe is the arbiter.
5. **Ask B settled:** `spellbreak/Qwen4-35B-A3B-uncensored` ships a real PEFT dir
   (`lora/adapter_config.json` + `adapter_model.safetensors`, r=32, 100 modules, prefix
   `model.language_model`), public/ungated; **current `lora/` = v2** (sha256 `c7c992c6…`);
   the reported "v2 hash 77df590d…" is actually the **v1** file's SHA256 — a loud flag if
   anything pins it.

## Ask A — Radiance runtime PEFT/LoRA serving for TEXT models

### A1. Version floor — CONFIRMED 2.13.0, with handoff attributions corrected

- First-party changelog, v2.13.0 (23 Dec 2026): "**Runtime LoRA adapter support on text
  models' rotated int8 GEMMs** (#1594) and `rad-convert` PEFT adapter merging at
  `lora_alpha` scale (#1602), by diman8." Also that release: adapter SHA-256 hashes in
  `GET /v1/loras` (#1632), and "Parked host memory is now evicted before refusing LoRA
  snapshot loads on headroom" (#1579). **[first-party-doc]**
  <https://radiance.stilldeadco.de/changelog/>
- Handoff claim "arrived in 2.13.0": **CONFIRMED**.
- Handoff claim "upstream commit `fdf733d9`, changelog item 'V13-05 — Runtime LoRA on
  Rotated Int8 GEMMs & PEFT lora_alpha Merge'": partially corrected —
  `fdf733d9` is the **v2.13.0 release/tag squash commit** ("Upstream radiance-ro squashes
  releases into tag commits; v2.12.0 (`45bdf760`) + v2.13.0 (`fdf733d9`)"), and **"V13-05" is
  the radiance-omni fork's own port-unit label**, not upstream changelog text (upstream names
  are Codeberg #1594/#1602). Attested by fork PR #143 (author-verified `@diman8`); Codeberg
  itself unreachable for independent read. **[third-party]**
  <https://github.com/rkcth/radiance-omni/pull/143>
- **Pre-2.13 history (matters for the 2.10.0 HOLD):** 2.2.0 carried a rotated-int8-trunk
  runtime LoRA that relied on a bf16 detour plugin (`plugin/lora_plain`, "built by hand");
  that plugin was **removed from the tree in 2.5.0** ("Without that plugin the startup failed
  (#587)"); the 2.13.0 change made the projections "keep their i8a8h GEMMs and carry the
  adapter" directly, no detour, no weight copy. Generator-side per-request LoRA is much
  older (1.10.0 tags; 2.10.0 `--lora-merge` on generators; 2.12.0 `--edit-lora`).
  **[mirror]** <https://raw.githubusercontent.com/opengfx1030/radiance/gfx1030/docs/LORA-ROTATED.md>
- **Consequence:** the lane's image HOLD at **2.10.0** (`services/gpu/prod/values.yaml:3558-3559`,
  AD-350 C04) has **no text runtime LoRA**; the fleet chart pin 2.13.0 does. The runtime route
  is gated on the owner moving the HOLD. Docker Hub (direct read): tags `2.10.0`
  (`sha256:b2faff5c…`, 2026-12-16), `2.13.0` (`sha256:0e00ca2f8243da7e35f79df0eb0a57f76e0d1370034456f96bfada9d5ca0c328`,
  2026-12-23), and **`2.14.0`** (`sha256:4ffffc0fc6415aedb17a276ee1eb28c2e49bb73b7756714040c02ae59ef571b2`,
  2026-12-28 — **not yet in the site changelog**, treat as unreviewed).
  **[direct-read]** <https://hub.docker.com/r/stilldeadcode/radiance/tags>

### A2. Serve-config `lora:` key structure — exact, from first-party docs + mirror source

Per-model keys under `models.<id>:` (first-party key reference, v2.13.0 docs:
`lora / max-loras / max-lora-rank` → "Runtime PEFT LoRA adapter slots"; shape/units/defaults
from mirror source `core/lora/config.h`, `core/config.cpp`, `core/fleet/config.cpp`):
**[first-party-doc]** <https://radiance.stilldeadco.de/docs/> + **[mirror]**
<https://github.com/opengfx1030/radiance/tree/gfx1030>

| Key | Shape (YAML) | Default / units | Notes |
|---|---|---|---|
| `lora` | **NAME=PATH pairs** — a list of `"name=/abs/peft-dir"` strings, or a map `name: /abs/peft-dir` (fleet YAML renders map children as `KEY=VALUE`; `lora` is a repeatable key) | off | "A text model takes a **PEFT directory** and serves it as model NAME; a generator takes a .safetensors file … The base stays as it is." Startup order = order given |
| `lora-dir` | a directory string | none | **Generator-only** ("a request may name any NAME.safetensors under it") — NOT the text PEFT knob |
| `max-loras` | int 0..64 | 0 → number of named adapters (2 with `--lora-dir` alone) | slots resident at once; **text slot holds ONE adapter** |
| `max-lora-rank` | int 1..512 | **16 for a text model** (`kDefaultRank`), 64 for a generator | slot rank; lower-rank adapters zero-pad up |
| `lora-target-modules` | comma leaf names (`q_proj,k_proj,…`) | the startup adapters' own `target_modules` | needed with `max-loras` and no named adapter; a PEFT regex/`all-linear` target string is refused |
| `lora-merge`, `edit-lora` | generator-only | off | not relevant to the text lane |

**Handoff correction (asked to confirm):** "a rank larger than the slot is SILENTLY
TRUNCATED not refused" — **false for text models.** Help text: "a text model's larger adapter
is **refused**, a generator's larger combination truncated"; `core/lora/lora.cpp`
`load_adapter` → `RAD_E_FULL: "module %s: rank %lld is above --max-lora-rank %d"` — refuse at
startup (config-armed) or on the load call. The SVD-truncate-with-energy-report
("keeping at worst %.1f%% of the delta") is the generator composition path only. Since the
Spellbreak adapter is **r=32** and the text default slot is **16**, a lane that omits
`max-lora-rank: 32` **fails to boot** (loud, not silent). **[mirror]** + **[third-party]**
live generator-side corroboration: an over-slot rank-96 image LoRA "can never fit whole";
fleet YAML examples `max-loras: 1` / `max-lora-rank: 32` / `max-lora-rank: 192` are real,
working keys. <https://github.com/maxexcloo/studio/issues/4385>

### A3. Per-request naming / selection / endpoints — colon form CONFIRMED

- First-party (v2.13.0 docs, verbatim): "Load LoRAs via **`lora:` in YAML or
  `POST /v1/load_lora_adapter`**, then **address them as `"model": "<base>:<adapter>"`**."
  **[first-party-doc]** <https://radiance.stilldeadco.de/docs/>
- `docs/LORA-ROTATED.md` §3: "A runtime adapter is selected by the model name,
  `"<base>:<adapter>"` (**the per-request `loras` field is image/video only; chat routes by
  `model`**). **Strength is fixed per card at load** — not settable per request in this build.
  A single resident container serves both the base and the adapted card. Loaded adapters are
  children in the fleet view too — `/admin/fleet` lists each as id `base:adapter` with
  `parent` set and no bytes of its own; an adapter is not a model one parks or unloads."
  ⇒ two strengths ⇒ two loaded names (each its own `NAME=/path` entry). **[mirror]**
- **`/v1/models` advertising** — engine `handle_models`: "Runtime LoRA: each loaded adapter is
  a model of its own, whose parent is the served one"; adapter cards carry `id=<adapter
  name>`, `parent=<served id>`; the fleet front rewrites child cards to `id=base:adapter`
  (`card["id"] = row.name + ":" + card.id`). Cards appear only while the model row is held
  (a parked/cold row lists the bare name) — so probe `/v1/models` post-boot. **[mirror]**
- **Adapter name rules:** `lora::valid_name` — letters, digits, space, `_-.()+,` —
  **no colon inside NAME** (colon is the routing separator; fleet config also reserves colons
  in model ids); startup refuses an adapter named exactly like the served id. **[mirror +
  third-party]** <https://github.com/maxexcloo/studio/pull/2046>
- **Endpoint bodies (radiance's own shapes — NOT vLLM's):**
  `POST /v1/load_lora_adapter` body `{"lora_name": "<name>", "lora_path": "<PEFT dir>"}`
  → 200 `{"status":"ok","lora_name","action":"loaded"}`;
  `POST /v1/unload_lora_adapter` body `{"lora_name": "<name>"}` → 200 `action:"unloaded"`, or
  **202 `{"action":"draining","in_flight":N}`** when requests still run;
  errors 400 (bad name/`name == served id`/collides with a control-vector variant name), 404
  (engine started without runtime LoRA, or unknown name), **403 for non-loopback clients when
  no API key** ("loading an adapter reads a path on this machine… a local operator's act"),
  409 (name still draining), 503 (no slot/host room). `GET /v1/loras`, `POST /v1/loras/validate`.
  No vLLM `lora_int_id`/`base_model_name` fields exist. **[mirror]** (`core/server/server.cpp`)
- **Chart consequence (repo-side):** the boot-config arm (`lora: NAME=PATH` under the lane's
  env-fed single-entry FORM) is the natural shape — runtime HTTP loads add the loopback/API-key
  gate and drain semantics; EXPLORE §2's "no chart hook" stands and must be authored.

### A4. Weight-encoding coverage — the decisive nuance

Site wording (first-party): "Adapters bind to **plain fp GEMMs** and to the **rotated int8 /
IQR GEMMs (`i8a8h`, `w4a8i8_asym`)** of text models and generators alike, applied in the
rotated basis with no copy of the weight." **[first-party-doc]**

`docs/LORA-ROTATED.md` §1–2 (the 2.13-era upstream doc): "A rotated int8 **or IQR container
(IQ8R, IQR-V4, W8A8 `fwht128` recipes)** stores most trunk linears as int8 codes, **or narrower
codes that decode to int8**, … multiplies them by `gemm_nt_q` at `i8a8h` (or `w4a8i8_asym` for
a rotated asymmetric **U4** weight)… A runtime PEFT adapter binds to those GEMMs directly."
Accepted sites, verbatim from source `accepts_fwht128_input()`:
1. `gemm_nt_q` `dtype=i8a8h`, transform `fwht128`, weight plane scheme **int8 / trellis /
   affine**, scale group **128 or 256**;
2. `gemm_nt_q` `dtype=w4a8i8_asym`, **U4** affine, f16 scale + u8/u4 zero per 128.
Refused at declare: step-order `w4a8`/`w8a8`/`w2a8`, `gemm_nt_q_bias`, non-`fwht128`
transforms, rotated parts (`pb1`/`pb2`), widened-K reads, and **a slice whose first column is
not on a 128-column block** — "A generator drops such a site and serves its module from the
base; **a text model stops**." **[mirror]**

**The key distinction the handoff collapsed:** "5-bit" arrives in two encodings —
- **U5 TCQ / trellis** (`gptq codes=u5 tcq=16 … scale=f32 transform=fwht128`) — stored as
  trellis codes that **decode to int8 inside the GEMM**; served at `i8a8h` → **bindable on
  stock 2.13.0** (the `trellis` disjunct of branch 1 above);
- **U5 asymmetric** (`codes=u5 zero=u8 group=128 scale=f16 transform=fwht128`) — served at
  **`w5a8i8`** → **NOT in stock's accept list** (stock branch 2 admits only U4); adding
  `w5a8i8` (+ group-aligned column-sliced fwht128, + EXL3/KTQ, + W4A8/W8A8 step-order, + the
  mixed-batch FV-A3 row-gather fix) **is precisely what radiance-omni PR #147 adds** ("Adds
  rotated asymmetric 5-bit (w5a8i8, RAD_U5, fwht128) **alongside i8a8h and w4a8i8_asym**";
  README v3.3.0: "quantization-universal runtime LoRA across IQ4R/5R/6R/8R … PR #147").
  **[mirror + third-party]** <https://github.com/rkcth/radiance-omni/pull/147>

**Applied to this lane's pack** (`/models/radiance/swift-qwen4-iq4r-v4-bf16ple.rad`,
lfs sha `f72cfdae…2100`, built by rad-convert 2.9.0): the publisher's own card states the
trunk split as "**int8 (rotated) / 5-bit trellis per the IQR-V4 recipe**", and the recipe
file uploaded with the pack (`swift-qwen4-iq4r-v4-bf16ple.recipe`, direct read) sets ALL SIX
spellbreaker target families to bindable classes: `blk.*.attn_k/attn_v/attn_output/ssm_out`
→ `rtn codes=i8 … transform=fwht128` (i8a8h); `blk.*.attn_qg/ssm_inz` → `gptq codes=u5
tcq=16 … scale=f32 transform=fwht128` (U5 **TCQ** → i8a8h). Nothing in the target set uses
`codes=u5 zero=u8 scale=f16` (w5a8i8); the recipe's only asymmetric zero-point rule is
`mtp.draft_head.weight` (`rtn codes=u2 zero=u8 group=128 scale=f16`) — the drafter, which
carries no adapter target ("no site is in a drafter"). **[direct-read]**
<https://huggingface.co/djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R/raw/main/swift-qwen4-iq4r-v4-bf16ple.recipe>
+ README <https://huggingface.co/djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R>

Caveat: the pack card records the recipe NAME, and a `.rad` header is the only proof of the
bytes that landed; the 2.9.0-era recipe file cannot be independently read (Codeberg
restricted, mirror branch carries current-era files whose q4-target lines are identical in
form). **So the encoding-bind question is strongly-evidenced YES but remains probe-gated** —
cluster leg: `rad-info --weights-dump` (added 2.13.0, #1626) on the pack's ~100 target
tensors, then `radiance --config <lora candidate> --check`, then the boot A/B. **[unverifiable
remotely → probe]**

**Failure mode asked about (refused bind = hard fail or silent base?):** for TEXT models it is
a **hard refusal at startup** — every targeted weight must have all its readers carry the
delta ("or startup refuses"), any refused target site → `RAD_E_UNSUPPORTED`, refused
rank-over-slot → `RAD_E_FULL`. Silent base-serving is the **generator** behaviour only. So a
mis-guess on stock fails LOUD (pod never boots the adapted entry; the base-only boot is
unaffected unless the arm is booted). **[mirror]**

### A5. TP2 and geometry — known-good by first-party tests, on libr4d

- Upstream test surface (2.13-era docs §4): `lora_test.cpp` covers "sites and refusals on a
  text model's program, **including the alignment rules at one, two and three ranks**";
  `declare_matrix_test.cpp` runs "the real **qwen4exp** and qwen35 plugins over real recipes,
  with an adapter on **q/k/v/o, the delta net's out_proj and the (shared) down_proj, at one
  and two ranks** … **nothing is refused, every adapter op resolves** … libr4d alone in the
  author's [build]"; `engine_e2e_test.cpp` proves base/mixed/parallel-row exactness on a
  rotated-int8 text model; §5 states a measured Qwen4-35B-A3B (IQR-V4, **two ranks**)
  detour-vs-int8 comparison (KL 0.014–0.016). **[mirror]**
- Static alignment arithmetic for this lane at TP=2 (from the adapter tensor shapes +
  recipes): every split dimension is a multiple of 128 — qg/in_proj_qkv 8192→4096,
  k/v 512→256, o/out_proj K 4096→2048, n_embd 2048; so the "first column not on a 128-column
  block" refusal class does not bite at TP2 for these modules. (The fork's group-aligned
  column-slice fix targets mistrallarge5 `ffn_latent_out` geometry, not qwen4exp.)
  **[direct-read + third-party]**
- radiance-omni's PR #147 live gate (fork build, NOT stock): "2x AMD **R9700 (gfx1201)** …
  **Qwen4-35B-A3B TP=2 (IQ4R/IQ5R/IQ6R/IQ8R, 150 sites)** PASS … 12/12 mixed-batch HTTP, 0
  cross-slot bleed". Corroborates that TP2 adapter serving is exercised on the same card
  class, though on the fork. **[third-party]**
- **libr3d / gfx1100:** PR #147 lists AMD `libr4d`, NVIDIA `libbw`, `libavx`, `libref` —
  `libr3d` (RDNA3) is NOT in the fork's validation set, and upstream's declare matrix says
  "libr4d alone in the author's build"; an unlisting kernel library means "declare refuses
  it" (no silent wrong-basis math). RDNA3 runtime text-LoRA is therefore **unproven
  [unverifiable]** — but **irrelevant to this fleet**: the r9700 pair is **gfx1201 →
  `libr4d`**, the one library all sources do validate.
- Perf note from the same doc: with an adapter loaded, fused multi-GEMMs over targeted
  weights (`gemm_nt_q_multi` q|k|v, gated folds) are **declined and run unfused for ALL
  requests, base included** — a boot-print change on the live lane, worth measuring in the
  boot probe.

### A6. radiance-omni vs stock — fork identified; stock is not closed out

- `rkcth/radiance-omni` **is** "a multi-vendor **community fork of
  StillDeadcode/radiance**" with its own release train (v3.3.0 ↔ upstream 2.13.x), its own
  images (`:v3.3.0` / `:cuda-v3.3.0`), `.omni` model bundles, a CLI/auto-updater, NVIDIA
  `libbw`, KTQ/EXL3 plugin families, and its own invariants (HATS/CAST, `omni_*` tools).
  It ports upstream through 2.13.0 (PRs #136–#141, #143) and extends LoRA coverage (PR #147).
  Kernel ABI: it claims `RAD_ABI_VERSION == 53u` — the same number as upstream 2.13.0's
  bump ("Plugin ABI 52→53"), but adopting the fork still **replaces the image, the bundle
  pipeline and the rig** for every lane → the operator's call the brief assumes. **[direct-read]**
  <https://github.com/rkcth/radiance-omni> + PR #143/#147
- **Stock route:** runtime adapters for this adapter's target set are available on **stock
  2.13.0** per first-party docs + the pack's own recipe (A4) — the fork is needed only if the
  live container turns out to carry `w5a8i8`-asymmetric rungs in the target set, or if the
  mixed-batch KTQ fixes matter (they don't for qwen4exp). The instruction "run stock, not the
  fork" is **viable on the evidence**; the probe legs below are the confirmation.

## Ask B — The Spellbreak PEFT adapter artifact for the Qwen4 base

### B1. A real PEFT adapter DIRECTORY exists (not only BF16/GGUF)

- `benthecarman/Qwen4-35B-A3B-uncensored` now **302-redirects to
  `spellbreak/Qwen4-35B-A3B-uncensored`** (org rename; commit "Update repo links from
  benthecarman/ to spellbreak/", 2026-12-21). **[direct-read of the redirect]**
- The BF16 repo contains `lora/adapter_config.json` (**1,114 B**) +
  `lora/adapter_model.safetensors` (**90,470,232 B** ≈ 86.3 MiB) — a standard PEFT
  directory — alongside 33 BF16 shards and `evals/`. README: "the equivalent **PEFT LoRA
  adapter is also included under `lora/`**"; "Only **100 of 1,466 tensors** (attention linear
  projections) were updated and merged in a single `fp64` rounding". **[direct-read]**
  <https://huggingface.co/spellbreak/Qwen4-35B-A3B-uncensored>
- The GGUF sibling repo ships the **llama.cpp-only** `Qwen4-35B-A3B-uncensored-lora-F16.gguf`
  — **53,098,304 B (~51 MiB, handoff figure ✓)**, sha256
  `9a5fc45b190b7ea3d0bf8bffe647cca6af0b4c931cd29a8de58233845b684e6e`; its card describes
  applying it via `llama-server --lora` over "any untouched upstream Qwen/Qwen4-35B-A3B GGUF
  (200/200 attention tensors including fused GDN `attn_qkv_gate` and V-head-permuted
  `ssm_out`)" — remapped layouts, **NOT usable by radiance's PEFT path** (handoff premise ✓).
  **[direct-read]** <https://huggingface.co/spellbreak/Qwen4-35B-A3B-uncensored-GGUF>
- HF collection "Qwen4-35B-A3B Uncensored" (owner org `spellbreak`; 8 items: BF16, GGUF,
  NVFP4, FP8, MLX×4) carries the BF16 item note "**Full BF16 release + PEFT LoRA & held-out
  evals (107 GiB)**" — the handoff's collection phrase, confirmed live. **[direct-read]**
  <https://huggingface.co/collections/spellbreak/qwen4-35b-a3b-uncensored-6b28ced745e4a1484e8faf90>

### B2. adapter_config.json — actual values (direct read), handoff expectations checked

```
peft_type: LORA          r: 32            lora_alpha: 32.0 (top-level)
lora_dropout: 0.0        bias: none       fan_in_fan_out: false
target_modules: [in_proj_qkv, k_proj, o_proj, out_proj, q_proj, v_proj]
base_model_name_or_path: "Qwen/Qwen4-35B-A3B"        spellbreaker_mult: 1.0
spellbreaker_meta: {kind: zerosft_ipo, tag: S2_3, rank: 32, alpha: 64.0,
                    n_modules: 100, step: 174, epoch: 1, seed: 42, …}
```
- `r=32` ✓; `peft_type=LORA` ✓; module families exactly the expected 6 (q/k/v/o on the
  **10** full-attention layers + `in_proj_qkv`/`out_proj` on the **30** GDN layers).
- **The alpha question from AD-519, resolved:** top-level `lora_alpha` is **32.0**, not the
  meta's 64.0 — and that is **by design**: the publisher's export code
  (`benthecarman/spellbreaker`, `src/spellbreaker/distill/targets.py::export_peft_lora`)
  comments "Fold effective scale into B so **adapter_config alpha == r (scale 1.0)** even
  with mult != 1" and multiplies `lora_B` by the effective scale (α/r=2.0 × mult) before
  saving. Radiance's runtime scales by `lora_alpha / r` from this config
  (`core/lora/scaling.cpp`, verified in `lora.cpp`: `scale(aa, rr) = rslora ? a/√r : a/r`)
  → loading the published dir **as-is** reproduces the merged checkpoint's delta; a
  hand-"fix" to alpha=64 would **double-apply**. AD-519's open "owner check item" is closed.
  **[direct-read of both files]**
  <https://raw.githubusercontent.com/benthecarman/spellbreaker/HEAD/src/spellbreaker/distill/targets.py>
- **`base_model_name_or_path` points at STOCK `Qwen/Qwen4-35B-A3B`, not the ukisai Swift
  variant.** The adapter's deltas were trained against stock attention; serving it on the
  Swift-IQ4R container *composes two edits* (Swift's reasoning-effort retune ≈0.1 % relative
  on the same projection families + the spellbreak delta). That is the intended ticket
  semantics (`<base>:<adapter>` = "Swift + spellbreak"), and it is an owner-confirmed
  modelling choice, not a repo fact; radiance only **logs** the adapter's base name
  (`RAD_INFO … base %s`) — it does not enforce a match. **[mirror source + direct-read]**
- Tensor layout (safetensors header, direct read of the live file's first 30 KB):
  **200 tensors = 100 modules × (`lora_A`,`lora_B`)**, all **F32**; names prefixed
  **`base_model.model.model.language_model.layers.N.…`** — so YES, the `language_model.`
  prefix is present. Radiance strips `base_model.model.` at match time and tries both
  `model.X` / `model.language_model.X` spellings for VLM bases (`core/lora/lora.cpp`
  lines ~956, ~1060–1067); 2.10.0 added the same prefix support to `rad-convert --lora`
  (#1257, changelog). The prefix is handled — no artifact surgery needed. **[mirror +
  first-party-doc]**
- Module-shape sanity (TP2 arithmetic, from header shapes): hidden 2048;
  `q_proj` B [8192,32] / `k,v` [512,32] / `o_proj` A [32,4096] / `in_proj_qkv` B [8192,32] /
  `out_proj` A [32,4096] — matches the container's `attn_qg/attn_k/attn_v/attn_output/
  ssm_inz/ssm_out` widths recorded in the recipes; all 128-multiple splits (A5).
- Engine-side refusals to respect (source `lora.cpp::load_adapter`): `peft_type != LORA`,
  `use_dora`, `modules_to_save`, non-`none` `bias`, `lora_bias`, `fan_in_fan_out`,
  `target_parameters`, `trainable_token_indices`, `layer_replication`, `use_qalora`,
  `alora_invocation_tokens`, regex-string/`all-linear` `target_modules` — the published
  config passes all of these (it is a plain causal-LM LORA). **[mirror]**

### B3. Repo + path + gate + sizes + full-SHA pin

- Repo: **`spellbreak/Qwen4-35B-A3B-uncensored`** (alias: `benthecarman/…` redirects).
- Paths: **`lora/adapter_config.json`** (1,114 B), **`lora/adapter_model.safetensors`**
  (90,470,232 B, sha256 `c7c992c663a549979f5536e07e2dd0dadf098685a2f88ee8d6831143eabbd5eb`).
- Gate: `private:false`, `gated:false` — **public, ungated**: no HF token, so **no
  ExternalSecret/Bitwarden leg** for the adapter fetch (unlike the gated-adjacent cases in
  other tickets). **[direct-read of the API]**
- Commits (live `commits/main` API, full SHAs):
  - **HEAD (main) = `18fdff75f84ff1a1a6d236a5d42ba0e83b601dec`** — 2026-12-27, "HF release
    hygiene: language, delete lora/qwen4_v2_s23_ep1.pt, add .eval_results/…" — **this is the
    handoff's "cited v2" short `18fdff75`; confirmed current tip, safe full-SHA pin**.
  - v2 weights commit = `4eeca4ac0b7f690448b82c42d0c86e364354f5cf` (2026-12-15, "Release v2
    (S2.3…)"); `lora/` **byte-identical** between it and HEAD (same size + same LFS oid at
    both revisions — tree API read at each).
  - `0e08e9077b8e7d4b95274ed3f83d9471c4b5aecc` (2026-12-21) = the card-only link-update
    commit — the handoff's "another pin"; harmless but post-v2.
  - `93b439032e12fa54020c76e27670f7589616a408` (2026-12-08) = "Update MTP drafter weights" —
    **v1-era, before the 12-15 v2 commit** — which is why "v2 expectations" pinned to
    `93b43903` were "unreproducible": that revision predates v2. **[direct-read]**
- Recommended pins for the chart fetch list (mirror of the AD-519 file-list shape):
  `lora/adapter_config.json` (size 1114) and `lora/adapter_model.safetensors`
  (size 90470232, sha256 `c7c992c6…`) at `revision 18fdff75f84ff1a1a6d236a5d42ba0e83b601dec`.

### B4. v1-vs-v2 identity — the "77df590d" flag RESOLVED (it is V1, not v2)

- The handoff's "secondary v2 hash reportedly begins `77df590d`" resolves to a real object:
  **`77df590d6711ab41a74e9873f93503670fb6d72d8f00ce017b87b0f842e9ba3b` is the SHA256 of the
  V1 `lora/adapter_model.safetensors`** — read from the repo tree at the v1 commit
  `9f83cfe2197898e749d4f0afbac892d4a687adea` (2026-12-04). The v1-era tree also held
  `lora/qwen4_r2_kl4_step60.pt`; v2 replaced it with `qwen4_v2_s23_ep1.pt`
  (sha256 `af662ccd…`, deleted 2026-12-27), and the v1 config was 1,024 B vs v2's 1,114 B.
- **Current `lora/` is V2** (`c7c992c6…`, identical at 4eeca4ac and HEAD) — i.e. the runtime
  route serves the same model the published v2 BF16/GGUF cards describe. **Loud-flag rule
  stands:** both versions' `adapter_model.safetensors` are exactly 90,470,232 B, so **size
  alone cannot distinguish them — gate on SHA256 `c7c992c6…`; anything carrying
  `77df590d…` is v1 and must not be staged.** (v1 adapter targets a different training run —
  r2/kl4/step60 vs v2 S2.3/step174 — so it would serve a measurably different model: v1 KL
  0.167 vs v2 0.126 per the card.) **[direct-read of the tree API at both revisions]**
- v2's `MANIFEST.json` (direct read) records `edited_tensors: 100`, `unchanged_tensors:
  1366`, per-tensor `sha256_orig`/`sha256_merged` for the 100 edited BF16 tensors (e.g.
  `model.language_model.layers.32.linear_attn.in_proj_qkv.weight`), `adapter_meta` matching
  the config, `adapters: [{… S2_3_ep1.pt, mult: 1.0}]`, `elapsed_s: 5.82` — useful if a
  bake-form rebuild (`rad-convert --reuse … --lora …`) is ever cross-checked against the
  merged release. **[direct-read]**

### B5. Swift base license / provenance

- `ukisai/Swift-Qwen4-35B-A3B` (direct reads of `commits/main`):
  - created 2026-12-07; original card added "ukisai Swift Open License v1.0" (12-07).
  - **`702605d0…` 2026-12-11T18:02:26Z "Relicense under Apache License 2.0"** — handoff's
    "Apache-2.0 since 11 Dec" ✓; repo `cardData.license: apache-2.0` now.
  - `883127eb3383e2c5f9d08e11709f26e09218d7ee` 2026-12-10T09:52:55Z — the **Dec-10 BF16
    weights upload**.
  - `633b5c20c0cbbb5d61283efbd0e3076c8a9e4855` 2026-12-11T18:02:46Z — **"Upload updated
    Swift-Qwen4-35B-A3B BF16 weights (with MTP + vision)"** — the Dec-11 weight change.
  - `c8c2d5b5…`/`729a0671…` 2026-12-11T18:12–18:13Z — "Fix MTP self_attn weights in
    model-00032/00033.safetensors to exact Dec-8 Qwen4-35B-A3B" (more tensor changes).
  - **`bb9d7d22ea2e500a52e9d7248ed3befd091d734b` 2026-12-11T18:16:52Z — "Separate PLE shards
    (00001-00011 pure PLE, 00011-weights + 00012-00033 non-PLE; 00001-00010 exact Base
    SHA256)"** — the **last tensor-touching commit**; handoff's "shards 00001–00010 carry the
    base SHA256 per bb9d7d2" matches the commit title verbatim.
  - `b4be5d497ee6c2ac6312aa32f88fdfead364422e` 2026-12-11T19:23:10Z — card-only ("Link GGUF
    and GSQ-RCO GGUF repos; remove Enterprise licensing link") — the handoff's
    "card-only commit" ✓. (Repo tip later moved once more, card-only: `1b5a2e9e…` 2026-12-18
    "Add Buy Me a Coffee link".)
- **Which weights does the lane's container carry?** `djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R`
  was created **2026-12-12T21:05Z** — *after* the entire Dec-11 rework — and its README pins:
  container `swift-qwen4-iq4r-v4-bf16ple.rad`, sha256 `f72cfdae26f5f1dca2c2d664078aa88905a00681ed5e4f81d14fb542a94f2100`
  (== the lane's `radianceFetch.lfsSha` ✓), "Built with rad-convert from **radiance 2.9.0**,
  `data/recipes/qwen4-35b-a3b-iqr-v4.recipe` plus `--quant 'blk.*.ple_ngram.weight=cast:dtype=bf16'`",
  PLE kept BF16 "because the scale shipped with Qwen's FP8 release is tuned to the base
  model's table". **The card does NOT pin the source revision.** If the builder pulled HF
  at build time (the normal flow), the container derives from the **Dec-11 (633b5c2→bb9d7d2)
  state**, i.e. the fixed-MTP + re-sharded layout — not the Dec-10 `883127e` upload — but
  that is inference from build date, not a recorded fact. A container from `883127e` would be
  a *different model* (pre-MTP-fix, pre-reshard) **and** carry the pre-Apache license.
  **Settling it needs the cluster-leg weights check (rad-info weights-dump / MTP self_attn
  bytes against both revisions).** **[direct-read + inference]**
- Provenance context (sibling card, davetha's same-family TP1 pack): "Comparing Swift with
  stock Qwen4-35B-A3B tensor by tensor, **161 of 1,466 tensors differ: 130 attention and
  delta-net projections** (each about 0.1 % relative change) and 31 in the MTP head. The
  routed experts, shared experts, routers, n-gram table, embeddings and lm_head are
  bit-identical to stock" — the origin of the gptr records' "130-tensor" figure (that is
  Swift-vs-stock; the spellbreak adapter is the separate 100-module/200-tensor set).
  License chain: stock Qwen4 base license + Swift Apache-2.0 (post 12-11) + spellbreak
  adapter Apache-2.0 → the repo-side legs are Apache-clean **provided the container's Swift
  source is the post-relicense revision** (the open question above). **[direct-read]**
  <https://huggingface.co/davetha/Swift-Qwen4-35B-A3B-Radiance-IQ4R-V4-DFlash2>
- `spellbreak.ai` — root reachable via search but the brief's
  `spellbreak.ai/how-spellbreaker-works` path returned **404** in this run; not relied on.
  **[unretrievable]**

## Contradictions and how they were weighed

1. **Handoff "silent truncation" vs source "refused for text"** — source + first-party help
   text win (two independent mirror files + generator-only truncation reports). Lane MUST set
   `max-lora-rank: 32`.
2. **Handoff "V13-05 changelog item" vs upstream changelog wording** — reconciled: V13-05 is
   the omni fork's port label; upstream = #1594/#1602 at 2.13.0 by diman8; `fdf733d9` = the
   2.13.0 squash/tag commit. Version-floor claim stands.
3. **"IQ4R = w5a8i8 = fork-only" (ticket framing) vs the pack's own recipe** — the pack's
   5-bit rungs are **TCQ/trellis** (`scale=f32`), which the engine serves at `i8a8h` and
   stock binds; only **asymmetric** U5 (`zero=u8 scale=f16`) is `w5a8i8`/fork-only. Both
   statements are true about *different encodings*; the container bytes decide which applies.
   Weighed: recipe artifact > inference; live `rad-info --weights-dump` settles it.
4. **Handoff "77df590d = v2 secondary hash" vs the v1 tree** — v1/v2 discrimination done by
   reading the tree API at BOTH commits; `77df590d…` is v1's file. Loud-flag rule recorded.
5. **`93b43903` "unreproducible"** — explained: it's the pre-v2 MTP-drafter commit; pinning
   it cannot reproduce v2 expectations.
6. **AD-519's open alpha question** — closed by the publisher's export code (B2).
7. **Mirror vs upstream divergence** — `rkcth/radiance` main branch still carries the OLD
   lora_plain-detour doc ("Runtime LoRA on a W8A8 (rotated) trunk", pre-2.5.0 mechanism);
   `opengfx1030/radiance` branch `gfx1030` carries the current 2.13-era doc/source (branch
   head 2026-12-30, upstream-tracked; its extra `libgfx1030` RDNA2 work is the fork's own).
   Current-era upstream statements were taken from the gfx1030 mirror **only where the
   first-party site docs agree**, and site docs exist for: key table, guide §2/§3/§4,
   changelog. Divergent/unreachable items are marked.

## Implications for the plan

1. **Engine floor:** the runtime route requires the lane image at **≥2.13.0** — today's
   2.10.0 HOLD (AD-350 C04) is the *first* owner leg; without moving it nothing else is
   authorable. (Fleet chart pin 2.13.0 already exists; 2.14.0 is in the registry, unreleased
   on the changelog — don't chase it in this ticket.)
2. **Authorable config surface (chart work, per EXPLORE §2):** new conditional arms emitting
   `lora:` NAME=PATH (+ `max-loras`, **`max-lora-rank: 32`**) into the boot-rendered
   `radiance.yaml`; the served id law is unchanged — the colon id is **engine/fleet
   behaviour**, not a `RADIANCE_SERVED_ID` re-spelling: `/v1/models` lists adapter cards as
   `base:adapter` with `parent` (fleet front), so the litellm `model:` byte would be
   `hosted_vllm/swift-qwen4-35b-tp2:spellbreak` — the EXPLORE §3/§4 colon-through litellm
   probe remains owed, and the cf178-H1 honest-id needle must be satisfied by the base entry
   id (the adapter id is a child card, not a second `models:` entry).
3. **Staging:** the adapter is TWO named files into one directory — the `build:`-style
   file-list (`safetensors:`'s rfilename/url/sha256/size rows) generalized to a plain
   `files:`/`adapter:` sub-map, marker-gated; pins: config 1,114 B + safetensors
   90,470,232 B / `c7c992c6…` at revision `18fdff75f84ff1a1a6d236a5d42ba0e83b601dec`. No HF
   token (ungated). `/models` is 500 Gi and mounted read-only by serve — fits posture
   unchanged (EXPLORE §2).
4. **Gate semantics (plan-safe):** wrong-encoding or over-rank adapters fail **loudly**
   (startup refuse / load refuse), so a plan error cannot silently serve base-as-adapted.
   The reverse risk — serving the **old v1** artifact — is silent, and is prevented only by
   the SHA256 gate in (3).
5. **Probe legs (refine EXPLORE cluster-legs with the new certainty):**
   - `rad-info --weights-dump` (2.13.0) on `swift-qwen4-iq4r-v4-bf16ple.rad`: confirm the six
     target families are `i8a8h` (int8 / U5-TCQ) sites and NOT `w5a8i8`; this is THE
     stock-vs-fork decider.
   - `radiance --config <candidate> --check` with a `lora:` arm (2.13.0 image): key spellings
     + refusal report per site/module.
   - Boot A/B on the lane pair (after owner ramp): `/v1/models` shows
     `swift-qwen4-35b-tp2:spellbreak` child; chat with the colon byte vs base byte; measure
     the unfused-qkv/all-requests penalty (A5) and the slot-pool cost
     (`max-loras × max-lora-rank` pools, logged at boot: "N slots of rank R, X a slot").
   - litellm colon-`model:`-byte pass-through probe (unchanged from EXPLORE §7-4).
   - Optional fidelity belt: compare adapter-route output vs the published v2 merged
     expectations on a refusal-probe prompt (the `max_rel_delta 2.26 %` edit is behavioural;
     LORA-ROTATED's own "base refuses while the adapter does not" check transfers).
6. **If the dump shows `w5a8i8` (or another refused encoding) on any target family:** runtime
   on stock is CLOSED for the full target set; owner's choice then is (a) radiance-omni
   v3.3.0+ (whole-rig move) or (b) an approval-gated bake (`rad-convert --reuse <base .rad>
   --lora <PEFT dir>` — PEFT merge at `lora_alpha` scale landed exactly at 2.13.0, #1602) or
   (c) the AD-519 C05-style BF16-safetensors+recipe rebuild. Narrowing
   `lora-target-modules` to the i8 rungs (k/v/o/out_proj only) is NOT a safe fallback — it
   would serve a partially-applied edit silently mislabelled.

## VIABILITY VERDICT

**(i) Is the runtime route authorable on STOCK radiance at a version the fleet can run, with
known config keys and a real PEFT artifact?** — **YES, conditionally.** First-party docs +
2.13-era mirror source give the exact surface (`lora:` NAME=PATH per `models.<id>`,
`max-loras`, `max-lora-rank` **must be ≥32**, `<base>:<adapter>` model byte, load/unload
bodies, refuse-not-truncate text semantics, hard-stop on refused sites). The artifact is
real, public, size/hash-pinnable (B3), and its r=32/F32/`language_model`-prefixed form is
directly supported. The one fleet-version condition: **the owner must lift the lane's 2.10.0
image HOLD to ≥2.13.0** (fleet pin already 2.13.0). Everything else EXPLORE §7 listed
(chart arms, directory staging shape, litellm colon probe) stays as authored work.

**(ii) Single biggest remaining unknown that only a live/cluster probe can settle:** the
**actual per-tensor weight encoding of the container** at the six spellbreaker target
families — i.e. whether `swift-qwen4-iq4r-v4-bf16ple.rad` really stores `attn_qg`/`ssm_inz`
as **U5-TCQ (i8a8h, stock-bindable)** versus any **U5-asymmetric (`w5a8i8`, fork-only)** rung
(the card/recipe say TCQ; only `rad-info --weights-dump` proves the bytes), plus the
same-boot `radiance --config … --check` confirmation that TP2's 128-column slices on this
exact container declare clean under libr4d. Secondary probe items: litellm colon-byte
pass-through and the post-boot `/v1/models` child-card shape (both already in EXPLORE
cluster-legs).

**(iii) If stock ≤2.13.0 cannot bind the IQ4R target tensors:** state plainly — **the runtime
route is CLOSED on stock**; the operator's choice then becomes (a) adopting the
**radiance-omni fork** (`rkcth/radiance-omni` v3.3.0+ — a whole-rig image/pipeline move:
different image series, its own bundles/plugins/CLI, PR #147 being the LoRA reason) or (b) an
**approval-gated rebuild/bake** (`rad-convert --reuse --lora` at 2.13.0's `lora_alpha`-scale
merge, #1602, or the AD-519 C05 BF16-recipe build FORM), with no chart serve-time `lora:` arm
shipped. Given (i)+(ii) the recommended path is: move the HOLD, run the two probe legs, and
only then open the chart chunk.

## Open questions (for coord / owners)

1. **Owner leg:** rule the 2.10.0 HOLD move for `radiance-swift-tp2` (runtime LoRA does not
   exist at 2.10.0; 2.13.0 is the floor — AD-350 C04's "not to be copied" test pin also keeps
   any silent bump red).
2. **Owner/modelling call:** serving an adapter trained against **stock** Qwen4 attention on
   the **Swift** container (base_model_name_or_path = `Qwen/Qwen4-35B-A3B`) composes two
   edits — intended? The eval numbers on the spellbreak card are stock-based, not
   Swift-based. (The v1 "Swift spellbreaker overlay" gptr records show the same composition
   was already contemplated, so likely yes — needs the ruling.)
3. **Probe leg:** `rad-info --weights-dump` result on the six target families (stock-vs-fork
   decider, verdict (ii)).
4. **Unverified-but-cited items** (carry as caveats, not facts): `fdf733d9`/`45bdf760` tag
   commits (fork attestation only — Codeberg restricted); the exact 2.9.0-era recipe file
   bytes (current-era mirror read only); djeddyau pack's source revision (build-date
   inference).
5. Radiance **2.14.0** exists in the registry (12-28) with no changelog entry read yet — if
   the HOLD moves, ask whether the fleet pin should target 2.13.0 or wait for the 2.14
   changelog (renovate rides the chart pin, not this lane's override).

## Sources

First-party docs (site, v2.13.0):
- https://radiance.stilldeadco.de/changelog/ (2.13.0 runtime-LoRA items #1594/#1602/#1632/#1579; 2.2.0 #479 + lora_plain note; 2.10.0 `--lora-merge`/`max_loras` generator entries; 1.10.0 generator LoRA; 2.6.0 libr3d LoRA wiring, RAD_INFO items)
- https://radiance.stilldeadco.de/docs/ (key table `lora / max-loras / max-lora-rank`; guide §3 colon addressing + bind list; §4 endpoint table; `rad-yaml` conversion note)

Mirrors of upstream source/docs (branch/era noted):
- https://raw.githubusercontent.com/opengfx1030/radiance/gfx1030/docs/LORA-ROTATED.md (2.13-era: sites/refusals, §3 addressing, §4 TP1–TP3 tests, §5 history) — branch head 2026-12-30, upstream-tracking (fork's own libgfx1030 additions excluded from reads)
- https://raw.githubusercontent.com/opengfx1030/radiance/gfx1030/{core/lora/config.h,core/lora/lora.cpp,core/lora/declare.cpp,core/lora/scaling.cpp,core/server/loras.cpp,core/server/server.cpp,core/fleet/config.cpp,core/config.cpp,core/engine_lora.cpp,arch/common/rad_linear.h,docs/GUIDE.md,docs/MULTIMODEL.md,data/recipes/qwen4-35b-a3b-iqr-v4.recipe,data/recipes/qwen4-35b-a3b-swift-iqr-v4.recipe}
- https://raw.githubusercontent.com/rkcth/radiance/main/docs/LORA-ROTATED.md (2.1-lineage era — the OLD lora_plain detour doc; used only for the history contrast)

Fork (radiance-omni):
- https://github.com/rkcth/radiance-omni/pull/147 (merged 2026-12-27; adds w5a8i8 U5-asym + KTQ/EXL3 + W4A8 step-order + group-aligned column-slice + FV-A3 fix; libr4d/libbw/libavx/libref; live R9700 gates)
- https://github.com/rkcth/radiance-omni/pull/143 (V13-05 label; fdf733d9 = v2.13.0 squash commit; 45bdf760 = v2.12.0)
- https://raw.githubusercontent.com/rkcth/radiance-omni/main/README.md + docs/LORA-ROTATED.md (omni-era site list)

Registry:
- https://hub.docker.com/v2/repositories/stilldeadcode/radiance/tags/ (2.10.0 / 2.13.0 / 2.14.0 digests + dates)

Hugging Face (direct API/file reads):
- https://huggingface.co/api/models/spellbreak/Qwen4-35B-A3B-uncensored (+ tree/main, tree/main/lora, tree/4eeca4ac…/lora, tree/9f83cfe2…/lora, commits/main, raw adapter_config.json, Range-read of adapter_model.safetensors header)
- https://huggingface.co/spellbreak/Qwen4-35B-A3B-uncensored/raw/main/MANIFEST.json
- https://huggingface.co/api/models/spellbreak/Qwen4-35B-A3B-uncensored-GGUF/tree/main (lora-F16 53,098,304 B sha256 9a5fc45b…)
- https://huggingface.co/api/collections/spellbreak/qwen4-35b-a3b-uncensored-6b28ced745e4a1484e8faf90
- https://huggingface.co/api/models/ukisai/Swift-Qwen4-35B-A3B/commits/main (702605d0 relicense; 883127e / 633b5c2 / bb9d7d2 / b4be5d49 with dates+titles)
- https://huggingface.co/djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R (README, recipe file, SHA256SUMS, serve yaml, repo dates)
- https://huggingface.co/davetha/Swift-Qwen4-35B-A3B-Radiance-IQ4R-V4-DFlash2 (161/130/31 tensor-delta record)
- https://huggingface.co/api/models/TensorRay/Qwen4-35B-A3B-Uncensored (independent re-run: r32/alpha64 training meta, 100 tensors, merge formula)

Third-party repos:
- https://github.com/benthecarman/spellbreaker — src/spellbreaker/distill/targets.py (export_peft_lora scale-fold comment), distill/release.py (PEFT-dir validation), .agents/skills/uncensor-run/references/release-and-quants.md (MIT license, "Uncensor language models", pushed 2026-12-31)
- https://github.com/Code000-211/R9700Training/issues/53 (solved via PR #128: step-order int8 LoRA serve on R9700, 21/21 host+gpu; Nov 2026 — training-side repo, pre-upstream-2.13 corroboration of the mechanism) — issue #4 did **not** render through the fetch path in this run (unrelated proxy page); not relied on.
- https://github.com/maxexcloo/studio/pull/2046 (HF LoRA/model download sidecar beside a Radiance pod; valid_name rules; lora-dir pickup; gated-HF needs HF_TOKEN flag)
- https://github.com/maxexcloo/studio/issues/4385 (live fleet YAML `max-loras`/`max-lora-rank` examples; /v1/loras/validate 503 class; rank-96-over-slot; `/admin/reload` flow)
- https://github.com/maxexcloo/studio/pull/3217 + issues/4453 (max_loras/max_lora_rank card fields, request-defaults `loras`, radiance-mx 2.13.0-mx.x live checks)

In-repo (grounding): this folder's `EXPLORE.md` §1/§2/§5/§7 + cluster-legs;
`2026/2026-12-ad-519-feat-glimmer-spellbreak-gguf-import/RESEARCH.md` + `DECISIONS.md`;
`2026/2026-12-feat-gptr-embedding-lane/EXPLORE.md` §6 records.

Not retrieved / stated honestly: Codeberg repo paths (`issues/1594`, raw files, tag trees) —
**404 under restriction**; `github.com/rkcth/radiance` GUIDE/MULTIMODEL were fetched but are
2.1-lineage-era (superseded for A2/A3 by the gfx1030 mirror + site docs); `spellbreak.ai/
how-spellbreaker-works` — 404; upstream `NOTICE` author table (Codeberg-only) — unread.