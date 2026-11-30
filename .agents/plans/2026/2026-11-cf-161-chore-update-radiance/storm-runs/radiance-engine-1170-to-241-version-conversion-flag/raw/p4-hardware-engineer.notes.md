# P4 — AMD driver/ISA hardware engineer (W7900)

- ISA: Radeon PRO W7900 = **Navi 31 / RDNA3 / gfx1100**. ROCm 10.2 compatibility matrix lists
  "AMD Radeon PRO W7900 (gfx1100)" among supported products (also W7900D, W7900 Dual Slot,
  W7800/W7800 48GB gfx1100). (hello-rocm mirror table agrees.)
- PCI ids: pciutils pci.ids (vendor 1002) device block: `7448  Navi 31 [Radeon Pro W7900]`,
  `7449  Navi 31 [Radeon Pro W7800 48GB]`, `744a` (W7900-family D variant),
  `744c  Navi 31 [Radeon RX 7900 XT/7900 XTX/7900 GRE/7900M]`.
  libdrm data/amdgpu.ids (the file format the repo patches, rows
  `device_id,\trevision_id,\tproduct_name`): `7448,\t00,\tAMD Radeon Pro W7900`;
  `744A,\t00,\tAMD Radeon Pro W7900 Dual Slot`; `744B,\t00,\tAMD Radeon Pro W7900D`;
  consumer 7900s live on device 744C with revisions C8/CC/CE/CF. The repo's own r9700 row
  `7551,\tC0,\t…` matches upstream `7551,\tC0,\tAMD Radeon AI Pro R9700` — mechanism confirmed.
  ⇒ **W7900 row = device 7448, revision 00**; product token → pool name.
- Vendor check: PCI vendor 0x1002 (ATI/AMD). VRAM: 48 GB GDDR6 (retail/AMD material);
  vs the repo's 2×R9700 32 GB premises.
- radiance RDNA3 support: README hardware matrix — RDNA3/3.5 (gfx11xx, gfx11-generic, gfx1151)
  served by **libhalo (WMMA) and libr3d**; RDNA4 by libr4d. Published image bundles kernels for
  `gfx1201, gfx12-generic, gfx11-generic, gfx1151`; DOCKER.md: the target list is what the
  bundled libraries are "compiled for, **not a limit on the cards the engine runs on**" —
  gfx1100 executes via the gfx11-generic libr3d build (+gfx1151 libhalo; image libhalo is
  gfx1151-only). 2.3.0 added gfx1100-specific libr3d kernels (packed dense IQR GEMM, routed IQR
  expert rows) + libhalo GEMV decode for Flash-Next's MoE; 2.4.0 extended libhalo to the WHOLE
  gfx11 family incl. gfx1100 and added libr3d mla_attn_paged prefill (+48% Ling prefill on
  gfx1100). No W7900-named bench exists upstream (all benches are R9700/RDNA4; rig guide is
  1002:7551-only).
- 1.x caveat: fp8_v4/k6_v4 KV kernels were libr4d-only → on RDNA3 even the 1.x "smaller KV"
  was unavailable. 2.x i8/i6r/i4r: no stated RDNA3 exclusion; the 2.x line's own reference
  cache is i8.
- Host requirements (radiance docs): amdgpu kernel driver supporting ROCm 10.1 in the image;
  Above-4G Decoding + Resizable BAR (+ `iommu=pt`, P2P via CONFIG_HSA_AMD_P2P for card↔card
  peer access; without large BAR, TP>1 collectives route through host memory). P2P-on/off
  practitioner measurement (radiance 1.4.0 TP4, flags incl. --tp-wire wht6 --tp-wire-min-kb 128):
  doug.sh post.
- Adjacent: sibling engine Strata lists RX 7900 XT/XTX (gfx1100) as "Maintainer-tested" in its
  AMD_HIP.md — gfx1100 ROCm serving is proven ground for the lab's other stack.

Sources: p4.sources.tsv
