# Contradiction map

## Direct clashes
1. **Engine identity.** The card/launch brief describes radiance as
   "github: stilldeadcode/radiance — the llama.cpp Vulkan/ROCm fork". Reality:
   the home is **Codeberg** (GitHub API 404s for that path; the Docker Hub
   overview names the Codeberg repo), and the README self-describes a
   **standalone C++20 + HIP engine for AMD accelerators** — ROCm device code,
   **no Vulkan path**; it merely *speaks* llama-server/vLLM/OpenAI APIs and can
   *read* GGUF containers. The separate `stilldeadcode/vllm-radiance` image is
   the actual vLLM fork (the repo's charts/vllm). Resolution: primary sources
   [2][3][28][29].
2. **KV mapping vs target version.** The card maps "current KV = fp8" and
   "new smaller KV = fp8_v4". On 2.x, `fp8_v4`/`k6_v4` are **refused outright**
   and `fp8` is refused by every model except the few plugins keeping an E4M3
   cache [14]; the 2.x compressed pair is `i8` + `i6r`/`i4r` [9][11]. The
   mapping holds only if the lanes stay pinned to 1.17.0.
3. **Owner "2.3" vs registry.** Owner belief pins 2.3; Docker Hub/Codeberg
   show 2.4.0 and 2.4.1 already shipped (2026-11-29), with 2.4.1 = `latest`
   [1][4]. Not an error — a decision the owner must re-take with the dates.
4. **"2.3 supports W7900" — true with asterisks.** ROCm officially supports
   the W7900 (gfx1100) [19] and radiance 2.3+ adds gfx1100 kernels [8][9], but
   the published image ships RDNA3 kernels as `gfx11-generic` libr3d (libhalo
   gfx11-wide family support landed at 2.4.0) [15][3][9], and **no W7900
   benchmark exists anywhere upstream** (all benches are 2×R9700) [23][16].

## Universal agreements (likely true)
- Every perspective: a 2.x bump is a **serve-profile conversion**, never a tag
  bump — the CLI-flag transport dies at 2.0 and the 1.x packs are refused.
- Every perspective: tag + digest ledger + appVersion must move in one commit
  (repo D2 law), and the stale Renovate branch alone yields boot refusal.

## Blind spots (nobody covered)
- W7900 decode/prefill throughput on radiance (no data exists).
- Measured accuracy tables for `i6r`/`i4r` (upstream gives prose only).
- The gpu node's kernel/driver state vs the image's ROCm-10.1 driver
  requirement (not probeable from this session).
