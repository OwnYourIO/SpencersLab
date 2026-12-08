# Upstream ask: gfx1100 (W7900) kernel scope for qwen4exp / QSA (radiance 2.6.0)

Drafted 2026-12-08 by the cf-161 pipeline for filing on
codeberg.org/StillDeadcode/radiance by the owner. Filing + any edits are
owner legs. The optional phase-2 receipt (spec-3 boot print) can be pasted
into the marked slot if the owner runs it.

---

**Title:** qwen4-35b-a3b (qwen4exp_fp8) refuses to boot on gfx1100: no gfx1100 image target, R3D_EXPERT_IQR unset, and libhalo (bs4 gated attention) declines the machine

**Body:**

Running qwen4-35b-a3b-iq4r-v4-df2.rad on radiance 2.6.0 (published image,
--kernels libavx@0.1.0,libr3d@0.1.0,spechub@0.1.0,libgeneric@0.1.0,libref@0.1.0 [auto])
on an AMD Radeon Pro W7900 (gfx1100, 47.98 GiB VRAM, BAR 256.00 MiB, PCIe
passthrough, HIP 7.16.26385, kernel 7.3.0). The card is healthy and seen as
rank 0; startup dies at arch declare. Two independent layers, one of ours, one
kernel-scope:

1. (Ours, fixed on our side) num-speculative-tokens: 2 — block 3 is not a
   power of two. Legal depths confirmed: 0/1/3/7; fleet now authors 3.
2. (The ask) 81 trunk op forms have no kernel on gfx1100 or host, and the
   startup refusal says the loader set ALREADY includes libref/libgeneric:

    I plugin 'glm' declines this machine and is not loaded
    I plugin 'libhalo' declines this machine and is not loaded
    I plugin 'libr4d' declines this machine and is not loaded
    ...
    E  81 op form(s) it declared before stopping have no kernel in the loaded
       libraries, on the card or on the host ...
    E   moe_gemm_q N=1024 K=2048 n_expert=256 top_k=8 group=128 a_order=token
         dtype=i8a8h ... [device] -> dtype in {fp8a8f32}, have i8a8h;
         dtype in {mxfp4a8}, have i8a8h; dtype in {w4a8}, have i8a8h; reads
         'blk.0.ffn_gate_up_exps.0.weight' as stored, and it is 3 planes of
         trellis:codes=u4[1x1],scale=f32[1x*],trellis=i8{65536x1},
         trellis.mad=u32{2x1},scale.col=f32[*x128]/fwht128;
         dtype in {w4nl64a8i8h w4nl32a8i8h}, have i8a8h; dtype in {w4a4}, have i8a8h
         (per-layer: blk.0..blk.39 ffn_gate_up_exps N=1024 K=2048 +
          ffn_down_exps N=2048 K=512)
    E   attn_paged_gate_had_quant q_len=1 head_dim=256 gqa=8 causal=1 window=0
         n_head=16 block_size=4 max_seqs=2048 max_ctx=1048576 q_dtype=bf16
         kv_dtype=i8 group=128 act=sigmoid [device] -> gqa == 6, have 8;
         block_size == 16, have 4
    E startup stopped: unsupported (the reason is said above the startup report)

Source reading at v2.6.0 matching the print (please correct me where wrong):

- The published image bundles gfx1201 / gfx12-generic / gfx11-generic /
  gfx1151 — no gfx1100 target (README.md:22, libr3d/CMakeLists.txt:211-218,232-234).
- The trellis expert row family moe_gemm_iqr is behind #ifdef R3D_EXPERT_IQR,
  set only when gfx1100 IN_LIST R3D_GPU_TARGETS — so it is compiled out of
  every shipped build.
- Every libr3d attention row pins block_size 16 (r3d_rows.cpp:1042-1126),
  while QSA pins 4 (docs/QSA.md:132-140); the bs4 gated-attention decode row
  (attn_decode_ghq_h256_gqa8_bs4_i8 class) lives in libhalo, whose machine
  mask is ^gfx115 — visible above as 'libhalo declines this machine'.
- libavx/libref carry no i8a8h/trellis rows, so there is no host stand-in;
  and there is deliberately no force-dense/QSA-off switch.

Asks, in order of value to us:

1. gfx1100 in the image's chip-target list — the shipped gfx11-generic bundle
   plainly does not cover these rows — or a documented per-architecture image
   matrix; the pack README's tp: 1 example reads as 'one card' without saying
   whether RDNA3 is served.
2. R3D_EXPERT_IQR for gfx1100 if the ISA/perf allow it — the trellis MoE
   rows are the single largest gap (80 of the 81 forms).
3. libhalo on gfx1100, or the bs4 gated-attention row ported into libr3d —
   the last remaining trunk form.
4. If gfx1100 is simply out of scope for QSA/qwen4exp_fp8: a line in the
   hardware matrix saying so. We currently discover it via an 81-form refusal
   that self-truncates at 16 (the other 65 are unobtainable from logs).

Optional phase-2 receipt (spec 3, same card) — paste here if run:

    (expected: DFlash2 line gone; 'DFlash2 was trained at block_size 8 (7 draft
    tokens) and runs at 4'; then 'not starting: the kernel libraries loaded
    have no kernel for the device band(s) above, and this model needs them')

Environment: W7900 passthrough into a VM (q35/OVMF, rombar=0, full vfio-first
binding), 2x 0x1002:0x7551 31.86 GiB each (the lab's R9700 pair) visible not
serving, EPYC 7663, 172.65 GiB RAM, cgroup 40 GiB, memlock unlimited, iommu off.
Model config: tp 1, max-model-len 1048576, kv-cache-dtype i8,
ngram-placement disk, prefix-cache-mib 16384, ttl 0.

---

## Filing notes (ours, not upstream)

- PR #188 merges the park (replicas: 0, spec 3); pack stays staged, catalog
  stays routed — the lane is one byte away from a re-boot once a gfx1100 image
  exists (U-58 watch on upstream main).
- To bank the phase-2 slot above: kubectl -n default set env
  deploy/gpu-radiance-q435 RADIANCE_NUM_SPECULATIVE_TOKENS=3 right after a
  sync (main ships 2 until #188 merges), read logs, then merge the park.
- Unrelated WARN in the same report (owner firmware item U-51): small-bar —
  256 MiB BAR vs 47.98 GiB VRAM; ReBAR/Above-4G in the OVMF face.
