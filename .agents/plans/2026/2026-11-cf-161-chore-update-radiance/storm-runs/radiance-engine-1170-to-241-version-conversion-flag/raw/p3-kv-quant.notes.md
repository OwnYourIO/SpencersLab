# P3 — KV-cache quantisation engineer

- 1.17.0 vocabulary (GUIDE @ tag v1.17.0): attention KV via `--kv-cache-dtype`;
  `fp8` = "halve what a token of context costs (a real quantisation)";
  **`fp8_v4` = K in E4M3 + V as int4**, 32-dim groups with f16 scales; token cost 25/32 of fp8
  (`k6_v4` = K also int6, 22/32); drafter cache stays fp8; **kernels are libr4d-only**
  (RDNA4), offered only by the `qwen35_fp8`/`qwen4exp_fp8` attention plugins, refused elsewhere
  by plugin name → fp8_v4 was never an RDNA3 (W7900-class) format.
- 1.17.0 measured fp8 vs fp8_v4 (27B MXFP4 profile, 2×R9700, 60,368 scored positions):
  fp8 → KV pool 518,800 tok, mean KL 0.039963, top-1 94.03%, 41k prefill 9.76 s;
  fp8_v4 → pool 664,400 (+28%), KL 0.040076 (Δ≈0.0001), top-1 94.03% (identical), prefill 9.76 s.
  → accuracy-neutral, capacity +28% on 1.x. (U-6/D-15's measured basis.)
- 2.0.0: "IQ8R … and IQR-V4 replace FP8 and MXFP4 as whole-model formats, with an int8 KV cache
  (`kv-cache-dtype: i8`) **in place of the fp8 one**".
- 2.3.0 GUIDE migration section ("Moving a 1.x deployment", §2): "**`kv-cache-dtype: fp8_v4`
  and `k6_v4` are refused**, and **`fp8` is refused by every model but the few whose plugin
  keeps an E4M3 cache**. `i8` is the 8-bit cache … and `bf16` the other. **An `i8` token costs
  more memory than a `k6_v4` token did**, so the pool holds fewer of them."
- 2.4.0 added rotated 4-/6-bit caches `i4r`, `i6r` (#630/#393/#629) — the new smaller formats
  of the 2.x line. 2.4.1 key table: `kv-cache-dtype` default `bf16`, values
  `bf16 | i8 | i6r | i4r | fp8`; tuning text: "i8 halves KV VRAM with negligible quality loss;
  i6r and i4r … compress further for very long contexts."
- Consequence for the card's mapping: "current KV format = fp8" and "new smaller KV = fp8_v4"
  maps CLEANLY only while pinned to 1.17.0. On 2.x neither lane's flag value survives for the
  repo's two model families: current≈`i8`, smaller≈`i6r`/`i4r` (i6r/i4r need ≥2.4.0);
  fp8_v4 does not exist in any 2.x.
- Precision evidence on 2.x: upstream states i8 "negligible quality loss" vs bf16; no 2.x
  fp8_v4 accuracy reports exist (format refused). 1.x numbers above are the only measured
  fp8/fp8_v4 comparison found.

Sources: p3.sources.tsv
