# P5 — GitOps conversion operator (chart-side breakage)

- serve FORM (charts/radiance/values.yaml:235-251): composes an argv and `exec radiance "$@"`.
  2.x **refuses any pre-2.0 CLI start** (GUIDE §2; v2.0 §4) → every lane of the current FORM
  fails at boot on 2.x. Fix = emit `radiance.yaml` (ConfigMap-rendered) and exec
  `radiance --config …`; `rad-yaml` exists in-image for translation. The profile law
  ("each flag exactly once; extra as fatal as missing", values.yaml:98-103) and the suite that
  replays the FORM per block must be re-authored as YAML-content assertions.
- Pack law: 2.x refuses block-FP8/MXFP4 (also M2XFP4/NVFP4/ParoQuant) 1.x containers AT
  STARTUP. The repo's two packs are exactly those shapes:
  `qwen3.8-next-flash-fp8-iq4r-moe.rad` (services/gpu/prod/values.yaml:1351/1949) and
  `qwen3.8-27b-mxfp4.rad` (:1730/2078) → both REFUSED. Upstream replacements:
  `StillDeadcode/qwen3.8-next-flash-iqr-v4` (IQR-V4 experts + int8 trunk, the 2.0 "new
  Flash-Next container") and `StillDeadcode/qwen3.8-27b-iq8r-dflash` / `qwen3.8-27b-iqr-v4`.
  New packs ⇒ new sizes/sha256/LFS pins + receipt-gate/M-bar re-verification (memory pairs).
- Version surfaces that must move together (per D2 ledger law + EXPLORE §1):
  values.yaml tag `1.17.0` (+renovate comment intact), digest-ledger comment (amd64 + tag-index),
  Chart.yaml appVersion. The existing Renovate branch `renovate/docker.io-stilldeadcode-radiance-2.x`
  (f6390b599) pins tag 2.3.0 ONLY — one line; merging it alone yields boot refusal (flags + packs).
- Defaults drift that silently re-sizes lanes: max-num-seqs engine default 256 (1.x, per the
  chart's own fallback-law comment) → 32 (2.x table); fp8 fallback byte is now a refused value
  for these models → fallback must re-author (i8); host-pool-mib is model-total in 2.x
  (chart ships 12288/rank ⇒ 24576 to hold); `--served-model-name` → model entry key (+`aliases`).
- Unchanged seams: `/health` (llama-swap peer check), `/metrics` Prometheus + D-8 scrape pair,
  keyless serving (api-key optional), listen host `::`, seccomp-Unconfined need (io_uring n-gram
  disk tier), /dev/kfd+/dev/dri injection, Recreate strategy.
- 2.x can park/restore several models in ONE process (MULTIMODEL) — the lab's five-lane shape
  COULD collapse, but peers/claims/catalog contract are per-release; conversion should keep
  one model per release (2.x supports single-model configs natively). Park→restore bug fixed
  only in 2.4.1 — an argument against 2.4.0 if parking is ever used.
- W7900 path (item 2, cross-cutting): pool creation needs the `7448,00,<token>` row added to
  charts/amd-gpu's patched amdgpu.ids BEFORE any claim on it (minimality law); VRAM premises
  (32 GB→48 GB cards) and host-pool/prefix-cache math re-price.

Sources: p5.sources.tsv
