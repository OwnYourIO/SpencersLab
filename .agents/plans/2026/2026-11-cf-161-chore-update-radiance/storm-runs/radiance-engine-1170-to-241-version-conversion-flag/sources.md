# Sources

[1] Docker Hub tags API — stilldeadcode/radiance (45 tags; dates + digests 1.0.0…2.4.1; latest=2.4.1) — https://hub.docker.com/v2/repositories/stilldeadcode/radiance/tags
[2] Docker Hub repo overview — "modular inference engine for AMD accelerators and x86 cpus", source repo = codeberg.org/StillDeadcode/radiance — https://hub.docker.com/v2/repositories/stilldeadcode/radiance
[3] radiance README @ main (2.4.1) — hardware matrix, quickstart, format-refusal note, docs table, rad-yaml migration note — https://codeberg.org/StillDeadcode/radiance
[4] Codeberg tags API — full v1.0.0…v2.4.1 lineage with dates — https://codeberg.org/api/v1/repos/StillDeadcode/radiance/tags
[5] radiance 2.0.0 release commit message (changelog) — https://codeberg.org/api/v1/repos/StillDeadcode/radiance/commits?sha=v2.0.0&limit=1
[6] radiance 2.1.0 release commit message — https://codeberg.org/api/v1/repos/StillDeadcode/radiance/commits?sha=v2.1.0&limit=1
[7] radiance 2.2.0 release commit message — https://codeberg.org/api/v1/repos/StillDeadcode/radiance/commits?sha=v2.2.0&limit=1
[8] radiance 2.3.0 release commit message (3b13fd326) — https://codeberg.org/api/v1/repos/StillDeadcode/radiance/commits?sha=v2.3.0&limit=1
[9] radiance 2.4.0 release commit message — https://codeberg.org/api/v1/repos/StillDeadcode/radiance/commits?sha=v2.4.0&limit=1
[10] radiance 2.4.1 release commit (hotfix: kvstream park→restore re-init; docs) — https://codeberg.org/StillDeadcode/radiance/commit/fe12b49a610b6b7f57f747a84369441a258fabe3
[11] GUIDE.md @ main (2.4.1) — YAML config contract, key reference tables, endpoints — https://codeberg.org/StillDeadcode/radiance/src/branch/main/docs/GUIDE.md
[12] GUIDE.md @ v1.17.0 — 1.x CLI-flag surface, placement tiers, fp8_v4 semantics — https://codeberg.org/StillDeadcode/radiance/raw/tag/v1.17.0/docs/GUIDE.md
[13] GUIDE.md @ v2.0.0 — "Before 2.0 the server took these settings as command-line flags of the same names… refuses" — https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.0.0/docs/GUIDE.md
[14] GUIDE.md @ v2.3.0 — "moving a 1.x deployment" migration section (KV refusal law) — https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.3.0/docs/GUIDE.md
[15] DOCKER.md @ main — entrypoint --config YAML, rad-* tools, GPU_TARGETS, compose files, io_uring/seccomp — https://codeberg.org/StillDeadcode/radiance/src/branch/main/docs/DOCKER.md
[16] tp2.radiance.yaml @ main — reference 2.x TP2 fleet profile (wht6, expert_tiered, i8) — https://codeberg.org/StillDeadcode/radiance/src/branch/main/deploy/compose/tp2.radiance.yaml
[17] tp2.yaml @ main — 2.x compose shape (config → /etc/radiance/radiance.yaml) — https://codeberg.org/StillDeadcode/radiance/src/branch/main/deploy/compose/tp2.yaml
[18] README @ main — Format note: legacy block-FP8/MXFP4/M2XFP4/ParoQuant containers refused at startup — https://codeberg.org/StillDeadcode/radiance/src/branch/main/README.md
[19] ROCm 10.2 compatibility matrix — "AMD Radeon PRO W7900 (gfx1100)" listed supported — https://rocm.docs.amd.com/en/latest/compatibility/compatibility-matrix.html
[20] libdrm data/amdgpu.ids — rows 7448/00 W7900, 744A/00 Dual Slot, 744B/00 W7900D, 744C/C8 XTX…, 7551/C0 R9700 — https://gitlab.freedesktop.org/mesa/drm/-/raw/main/data/amdgpu.ids
[21] pciutils pci.ids — 1002:7448 "Navi 31 [Radeon Pro W7900]", 1002:744c consumer block — https://raw.githubusercontent.com/pciutils/pciids/master/pci.ids
[22] PCI ID repo — 1002:744c Navi 31 [Radeon RX 7900 XT/XTX/GRE/7900M] — https://pci-ids.ucw.cz/read/PC/1002/744c
[23] PREPARING_YOUR_RIG.md — iommu=pt, ReBAR, HSA_AMD_P2P, rocm-bandwidth checks (R9700 rig) — https://codeberg.org/StillDeadcode/radiance/src/branch/main/docs/PREPARING_YOUR_RIG.md
[24] Strata AMD_HIP.md — RX 7900 XT/XTX (gfx1100) maintainer-tested (sibling engine) — https://github.com/Niko1221/Strata/blob/main/docs/AMD_HIP.md
[25] doug.sh — radiance 1.4.0 TP4 P2P on/off; --tp-wire wht6 --tp-wire-min-kb 128 practitioner data — https://doug.sh/posts/gpu-p2p-tensor-parallel
[26] AMD Radeon PRO W7900 product listing — 48GB GDDR6, 96 CUs, 295W — https://www.amazon.com/AMD-Professional-Workstation-Rendering-DisplaPortTM/dp/B0C5DK4R3G
[27] hello-rocm GPU table — W7900 → gfx1100 / RDNA3 (secondary) — https://datawhalechina.github.io/hello-rocm/00-environment/rocm-gpu-architecture-table
[28] vllm-radiance Hub page — the SEPARATE vLLM fork image (not this engine) — https://hub.docker.com/r/stilldeadcode/vllm-radiance
[29] OurLocalHost radiance-LLM entry — official image stilldeadcode/radiance, Apache-2.0, maintained on Codeberg (secondary) — https://ourlocalhost.com/app/7590/radiance-llm
