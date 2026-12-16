# vLLM Radiance 0.34 re-export for the gpu-ai R9700 (cf-131 C01): the repo's
# first-build-law artifact for the magiccodingman/vllm-radiance 0.34 stack.
# The upstream image is a SELF-CONTAINED terminal build (RESEARCH R3 L1.2):
# vLLM 0.34.0 @ 62d4bc3c7e33b1b6c906e233e6af2d3506c482ca + the R4D/MXFP4
# kernels + the RDNA4-tuned block-FP8 GEMM configs (device_name=
# AMD_Radeon_R9700), all baked (the stack record: the ledger comment below). There is no build story left to transcribe: apart from the one
# sanctioned flash-attn layer below (D34, source re-pinned by D35), the
# overlay adds NOTHING — we re-export it under the repo's ghcr namespace
# because the cluster's pull target must be an in-repo-ledgered artifact and
# the forge build-containers.yaml's first-build calendar-tag law (the first
# build covering this directory mints the image's first `:yy.mm.N` tag)
# needs its target (D23). The
# chart-direct upstream pin stays rejected: it would orphan that artifact and
# move the ledger home out of README.md.
#
# Pin law: the DIGEST is the pin, written tag+digest (the maintainers' own
# sha-pinned tag convention, guide Part 2.3 / R2 L1.3). Tag<->commit law
# (R3 L1.1): publishes are release-branch-only -- each build pairs a
# `1.0.<pipeline>` tag with a `sha-<commit>` tag at one digest, and the
# config blob's org.opencontainers.image.revision label records the source
# commit. WATCH: the bump trigger is the next release-branch 1.0.<n>/sha
# pair, NOT GitHub main movement -- test-only main merges never reach an
# image (R3 conflict #4). The pin bumps manually; the release-branch sha
# pairs have no auto-update datasource (D12-amended). Bump procedure and
# interface contract: README.md.
# ledger: magiccodingman/vllm-radiance 1.0.736 (= latest = 1.0 =
#         sha-4f576cb329c3) @
#         sha256:bb1989fbfd55f2c5c7b862c6ac75e7e29d6f5fa1a28855f0b06cf6cb4f166069
#         (Docker Hub tags API + registry manifest probe, re-verified
#         2026-12-16: 4,244,977,756 B compressed, pushed 2026-12-05T16:14Z,
#         amd64/linux single-arch, tag_status active; source commit
#         4f576cb329c32d3d3a522a87da1717ad548cf6ad read from the OCI revision
#         label; engine vLLM 0.34.0 @ 62d4bc3c7e33b1b6c906e233e6af2d3506c482ca;
#         stack record ROCm 10.0.0-full / torch 2.13.0 / triton 3.8.0 /
#         AITER 0.1.26 / transformers 5.18.0 / xgrammar 0.2.8 / flydsl 0.4.0)
FROM docker.io/magiccodingman/vllm-radiance:1.0.736@sha256:bb1989fbfd55f2c5c7b862c6ac75e7e29d6f5fa1a28855f0b06cf6cb4f166069

# flash-attn for the ViT FLASH_ATTN path (owner ruling 2026-11-09, D35 — the
# install-source switch on the D34 layer; the install itself and the D33
# overturn stand): the OFFICIAL released package from PyPI — the same
# pure-Triton AMD port vLLM's own gfx1250 recipe builds
# (docker/Dockerfile.rocm_base_gfx1250 @ v0.30.0), in its released form.
# D34 pinned jpvillam-amd/flash-attention branch jpvillam/gfx1250_wip @
# aa743c5933560d097d8aa5e833ca10153ed7f6bb only because the PyPI arch list
# omits gfx1250; the owner's pod probe enumerated the Triton target as
# gfx1201 (RDNA4) — whitelisted by this release — so the fork reason fell
# away and R5's licensed PyPI substitution was ruled in. Residual: if the
# node/stack ever enumerates gfx1250, this release's arch list fails it and
# the jpvillam pin above returns as the recorded fallback (DECISIONS D35).
# With FLASH_ATTENTION_TRITON_AMD_ENABLE=TRUE at build time the sdist
# compiles NO HIP/CK extension (setup.py SKIP_CK_BUILD default) — kernels
# JIT via Triton at runtime; the flag is deliberately inline-only, the
# runtime var stays chart-owned (20-var law). --no-deps --no-build-isolation
# protect the stack-pinned torch/triton (stack.yaml atomicity law); setup.py
# imports torch+packaging+setuptools+wheel, hence the prep. Renovate tracks
# the version: the Dao GitHub tags mirror the PyPI releases (the repo's
# ARG/directive pin pattern).
# renovate: datasource=github-tags depName=Dao-AILab/flash-attention
ARG FLASH_ATTN_VERSION=2.8.3.post2
RUN python3 -m pip install --no-cache-dir setuptools wheel packaging \
 && FLASH_ATTENTION_TRITON_AMD_ENABLE=TRUE python3 -m pip install \
      --no-cache-dir --no-deps --no-build-isolation \
      "flash-attn==${FLASH_ATTN_VERSION}"

# serve = health = metrics on one port: the chart probes /health here and
# scrapes /metrics from it. The upstream image config declares no
# ExposedPorts, so the port record lives here (as on the retired GGUF
# overlay this re-export replaces).
EXPOSE 8000
