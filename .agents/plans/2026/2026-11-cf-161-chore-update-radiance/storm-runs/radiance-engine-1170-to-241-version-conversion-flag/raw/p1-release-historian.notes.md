# P1 — Release historian

- Source home: the project lives on **Codeberg** (`codeberg.org/StillDeadcode/radiance`,
  44 tags, 1,322 commits, Apache-2.0). GitHub API returns 404 for `StillDeadcode/radiance`;
  the Docker Hub repo overview names the Codeberg URL as "our source repository".
  A second, DIFFERENT image `stilldeadcode/vllm-radiance` (custom vLLM for R9700s) exists —
  that is the repo's charts/vllm, not this engine.
- Lineage (Codeberg tags API; Docker Hub tag dates agree): v1.0.0 2026-10-04 … v1.17.0
  2026-11-04 (amd64 digest sha256:6fb0e99b… — matches the repo digest ledger verbatim) →
  v2.0.0 2026-11-14 → v2.1.0 2026-11-15 → v2.2.0 2026-11-19 → v2.3.0 2026-11-26 →
  v2.4.0 2026-11-29 (T17:30Z) → v2.4.1 2026-11-29 (T23:23Z, `latest` alias).
  **No 2.3.x releases beyond 2.3.0. 2.4.1 is the latest stable.**
- There is no releases page (codeberg …/releases 404s — the project tags only); the
  release-commit messages ARE the changelog (fetched via commits?sha=vX API).
- v2.0.0 (major): multi-model engine (one process, N models, park/restore, docs/MULTIMODEL.md);
  config becomes ONE YAML file — "the command line flags are gone (`radiance --config FILE`,
  hot reload on SIGHUP)"; IQ8R + IQR-V4 replace FP8 and MXFP4 whole-model formats; int8 KV
  (`kv-cache-dtype: i8`) "in place of the fp8 one"; block-FP8/MXFP4/M2XFP4/NVFP4/ParoQuant
  containers refused at startup; new Flash-Next container (IQR-V4 experts, int8 trunk);
  `host-pool-mib` "is a model's host pool in all, split among its ranks"; compose restructured
  to tp1/tp2 fleet files; Plugin ABI 39.
- v2.1.0: new models (Flint, Muse Glimmer, Ling-3.0-tiny), diagnose mode, scheduler.stuck-exit,
  mixed-step-target-ms; ABI 40.
- v2.2.0: Flash-Next IQR-V4 TP2-on-2×R9700 speed series (11.2 ms/step @1 stream), opt-in spec
  decode keys (draft-verify/draft-depth/draft-suffix), models.NAME.cards, memory.card-headroom-mib,
  "the guide has a section on moving a 1.x deployment (#463)"; ABI 43.
- v2.3.0: Inkling 2 Mini, gfx1100 kernels land ("libr3d's packed dense IQR GEMM and routed IQR
  expert rows **on gfx1100**, and libhalo's GEMV decode for Qwen3.8-Flash-Next's MoE down");
  draft trees for 27B DFlash2; fp8-named code cleaned up ("no longer named after the retired
  fp8 formats"); ABI 44.
- v2.4.0: rotated KV caches **i4r/i6r** + kv-host-tokens added; "**libhalo extended to the whole
  gfx11 family (RDNA 3 / 3.5 including gfx1100)**"; libr3d mla_attn_paged prefill +48% Ling
  prefill **on gfx1100**; scheduler.max-in-flight; ABI 46.
- v2.4.1: HOTFIX over 2.4.0 — re-init kvstream residency maps + counters after park→restore
  (multi-model correctness bug) + docs. Same-day ship.

Sources: p1.sources.tsv
