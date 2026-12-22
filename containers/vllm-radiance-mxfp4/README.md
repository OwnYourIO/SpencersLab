# vllm-radiance-mxfp4 — thin re-export of the 0.34 Radiance stack (cf-131 C01)

A digest-pinned re-export of the upstream `magiccodingman/vllm-radiance`
0.34 image under the repo's `ghcr.io/ownyourio` namespace. The upstream
image is a self-contained terminal build (RESEARCH R3 L1.2): the 35
release overlays, the R4D/MXFP4 kernels and the RDNA4-tuned block-FP8 GEMM
configs are already baked. Since D34 (2026-11-09, the owner's flash-attn
install ruling) the build shape is "copy + FA layer" (R5.4), not a pure
digest copy: the Dockerfile adds exactly ONE sanctioned flash-attn pip
layer and nothing else, so the CI build stays minutes-class — the
base-layer copy plus a pure-Python install with no CK/HIP compilation —
with the final cost and size delta CI-owned (cf-77). The cluster pulls the
in-repo artifact because the forge `build-containers.yaml`'s first-build
calendar-tag law (the first build covering this directory mints the image's
first `:yy.mm.N` tag) needs one (D23); the interface contract C02 builds
against is below.

## Tag -> digest ledger (manual)

| What | Pin | Digest / SHA | Verified (probed 2026-12-16; FA row: D35 probes 2026-11-09) |
|---|---|---|---|
| Radiance image | `docker.io/magiccodingman/vllm-radiance:1.0.736` (= `latest` = `1.0` = `sha-4f576cb329c3`) | `sha256:bb1989fbfd55f2c5c7b862c6ac75e7e29d6f5fa1a28855f0b06cf6cb4f166069` | Docker Hub tags API: `full_size` 4,244,977,756 B, `tag_last_pushed` 2026-12-05T16:14Z, `tag_status` active, amd64/linux; source commit `4f576cb329c32d3d3a522a87da1717ad548cf6ad` (config-blob `org.opencontainers.image.revision` label); engine vLLM **0.34.0 @ `62d4bc3c7e33b1b6c906e233e6af2d3506c482ca`** (the fork Dockerfile's engine pin — build-authoritative; the fork's own DOCKERHUB.md at the same revision is stale at 0.33.0) |
| flash-attn layer (D34; source re-pinned by D35) | the official PyPI release `flash-attn==2.8.3.post2` behind `ARG FLASH_ATTN_VERSION`, renovate-tracked by the required `datasource=github-tags depName=Dao-AILab/flash-attention` directive (the Dao tags mirror the PyPI releases) | sdist sha256 `d0f9f0b08a986cdeadbffcf5ec8b3a8f514366c68ad1853d3ab061bc83cc340b` (8,453,127 B; sdist-only — no wheel exists) | D35 probes 2026-11-09, PyPI JSON API + upstream tag `v2.8.3.post2` (sdist files byte-identical to the tag): the Triton port's `utils.py` `is_rdna` whitelist carries **gfx1201** — the pod probe's enumeration — and gfx1250 is in NEITHER arch list (residual: if the node ever enumerates gfx1250 this pin fails it and the jpvillam pin `aa743c5933560d097d8aa5e833ca10153ed7f6bb` returns as the recorded fallback, DECISIONS D35); installed `--no-deps --no-build-isolation` with the build-time-inline Triton flag (pure-Python wheel, no CK/HIP compilation) |

Four-source corroboration of the pin (R3 L1.1), each re-verified at the dev
probe: the
Hub tags API `digest`; the registry manifest probe (anonymous pull-scope
token + manifest fetch — HTTP 200, single-arch docker manifest v2,
sha256-of-manifest-bytes equals the Hub digest); the sibling tags
`sha-4f576cb329c3` and `latest` resolving to the same digest; and the
config blob's OCI revision label naming the source commit. The Hub digest and
the OCI label are re-run live by `tests/containers/vllm-radiance-mxfp4.sh` t6.

Stack record baked inside the image (AD-249 RESEARCH, the fork Dockerfile
ARGs at `4f576cb3` — build-authoritative): vLLM 0.34.0 · torch 2.13.0 ·
triton 3.8.0 · AITER 0.1.26 · transformers 5.18.0 · xgrammar 0.2.8 ·
flydsl 0.4.0 · ROCm userspace 10.0.0-full. Stack policy: "treat as a coordinated
compatibility stack; do not independently bump members" — a reason the pin
is the whole-image digest, never a rebuilt member.

## Lineage — what this pin continues and supersedes

- This line **continues** the stilldeadcode vLLM/R9700 story: magiccodingman
  tracks and credits DeadCode's vllm-radiance + libr4d work and additionally
  ports the native Quark MXFP4/W4A8 work (R3 L1.1).
- **SUPERSEDED base (record only, R3 L1.5):** the re-plan pinned
  `stilldeadcode/vllm-radiance:0.9.3` @
  `sha256:45694209177a55a1ab3ba6702fe6e978b1b66a6e66ae3fc066f8d579f7bc4c25`
  with the GGZ14 launcher — that line is deprecated, frozen, and its
  start-time patch machinery does not run against the 0.30 image (R3 L1.3).
  It survives as the runbook's recorded alternative, not a build input.
- **Predecessor in this repo:** the retired GGUF overlay built on
  `vllm/vllm-openai-rocm:v0.33.0-rocm100` @
  `sha256:4fcd39b758b660c4e9c345c021e2ea8f0ccdb31e3c32507d676cc3005ae83fba`
  (cf-105). The GGUF format and its plugin die with the 0.30 stack, which
  supersedes the whole engine story. The central Grafana vLLM dashboards
  stay pinned to the upstream repo tag `v0.33.0` — **stale by design**: the
  dashboards re-import is owner/central-stack territory (the recorded
  follow-up of the D-T2 disposition), and
  `tests/services/vllm-dashboards.sh` t4 keeps coupling that pin to this
  ledger row until the owner re-imports.
- The standalone stilldeadcode `radiance` successor engine stays **out of
  scope** — it is not an OpenAI-shaped surface, so it cannot sit behind the
  llama-swap hop this roster serves (R3 L1.1).

## Tag<->commit law and the release-branch watch

Publishes run on the `release` branch only (`$CI_COMMIT_BRANCH ==
"release"`): the job stamps `VERSION=1.0.<pipeline-IID>` and tags each
build `1.0.<n>` + `1.0` + `sha-<short commit>` + `latest`, labelling the
image `org.opencontainers.image.revision = <commit>` (R3 L1.1). So
`1.0.736` is pipeline #736 of the release line and pairs with
`sha-4f576cb329c3`.

**Bump trigger: the next release-branch `1.0.<n>`/`sha-...` pair.** GitHub
`main` movement is NOT the trigger — main carries test-only merges that
never reach an image (R3 conflict #4). Also do not conflate the two version
schemes: the source `VERSION` file tracks `1.2.0-rc1.vllm0.34.0` while the
published tags are the release line's `1.0.<n>` series.

## Manual-bump procedure

The base `FROM` pin carries **no auto-update directive** by contract:
the release-branch sha-pair publishes have no datasource an auto-updater
can track (D12-amended), so the base ledger row is manual and the CI
build is the authority. (The FA layer carries the dir's one sanctioned
renovate directive — the pin law below.) Bumping the base is three
steps; every edit lands together:

1. **Watch the Hub tags API** for the next release-branch publish:

   ```sh
   curl -s https://hub.docker.com/v2/repositories/magiccodingman/vllm-radiance/tags/1.0.736
   ```

   The `digest` field is the ledger value; record `full_size` and
   `tag_last_pushed` alongside it.
2. **Re-probe the registry before editing** — anonymous pull-scope token
   from `auth.docker.io`, then
   `GET /v2/magiccodingman/vllm-radiance/manifests/<tag>` with the manifest
   `Accept` types: expect HTTP 200 and sha256-of-manifest-bytes equal to
   the Hub `digest`. Then read the config blob's
   `org.opencontainers.image.revision` label (the fourth corroboration) and
   cross-check the `1.0.<n>` <-> `sha-<...>` pair against the `release`
   branch tip (pipeline-IID cross-check). A digest drift against the
   ledger means stop and re-record — never ship a drifted pin.
3. **Edit the three surfaces together, then re-bench on target**: the
   Dockerfile `FROM` line + the ledger comment, this table, and the chart's
   image comment (the values-side mirror in `charts/vllm/values.yaml`). The
   bump is not done until the runbook's first-serve step and benchmark step
   pass on the R9700.

**The flash-attn pin law (D35, superseding D34's source).** The layer is
renovate-tracked by the required `# renovate: datasource=github-tags
depName=Dao-AILab/flash-attention` directive above
`ARG FLASH_ATTN_VERSION`. D34's "no auto datasource" clause is retired:
its bar — a `git-refs` datasource following `_wip`-branch churn (R5.2) —
cannot govern a released version. The installed artifact is the PyPI
sdist, but no Dockerfile ARG-pin manager in the repo's `renovate.json`
parses a `datasource=pypi` directive: the managers parse
github-tags/github-releases, git-refs, and a narrow tool enum. So
renovate tracks the Dao GitHub tags, which mirror the PyPI releases,
and bumps `FLASH_ATTN_VERSION`. Every base bump carries the FA
re-verify duty (R5.4): the layer still builds against the new base,
the built image still imports `flash_attn`, and the runbook step-3 ViT
marker line still logs.

### The 0.34 config-edit list (AD-249 C02, recorded 2026-12-16 — DEFERRED to lane re-enable, NOT applied)

The staged bump re-pins the image only; `charts/vllm/values.yaml` IS the
re-enable surface, and the owner staged the bump without ruling the re-enable
in scope (AD-249 DECISIONS). Before any first boot at 1.0.736, carry:

1. `AITER_ROOT_DIR` → `AITER_JIT_DIR` (values `:324` + the testlib exact
   env-set re-pin) — the 0.34 rename; the fork's own compose sets
   `AITER_JIT_DIR: /cache/aiter`.
2. Drop the `--mamba-cache-mode` pair (values `:193` + the `:157` comment) —
   the flag is ignored at 0.34.
3. Drop `VLLM_USE_V2_MODEL_RUNNER` (values `:359`) — the verify-or-drop
   verdict: at 0.34 the env at `"1"` is warning-only redundant (Model Runner
   V1 removed); the fork's compose no longer pins it either way.
4. Re-read the block-size/grouped-sizing + gpu-util capacity law at first boot
   (D37 print-is-authority) — default `--block-size` 64 (was 16), extensible
   KV cache default ON with `gpu_memory_utilization` default 1.0.

## Interface contract (what C02 builds against)

- **Port 8000** — serve = health = metrics on one port; the chart probes
  `/health` and scrapes `/metrics` from it. The upstream image declares no
  ExposedPorts, so the record is the `EXPOSE 8000` line here.
- **Entrypoint** — `/opt/radiance_entrypoint.sh`, whose tail is
  `exec vllm serve "$@"` (R3 L1.3). The pod args START WITH THE MODEL PATH
  — no `vllm serve` tokens; that prefix would double the verb on this base.
- **`/models`** — read-only at serve time; the C03 setup init container is
  the only rw writer (weights staging lands there).
- **`/cache`** — mount expectation: the entrypoint defaults the cache vars
  to `/root/.cache/...` + `/tmp/torchinductor` unless re-declared
  (R3 L3.1), so C02's pod env re-declares the four `/cache/{vllm,inductor,
  triton,aiter}` targets onto the cache PVC.
- **Root posture** — the image config has `User: null` (runs as root). The
  pod's `runAsUser: 0` is the GID-486 device-group law, not the image's
  choice; the upstream compose records the same posture: "the image runs as
  root, so mapped devices do not require host-specific supplemental GIDs"
  (R3 L1.3). The writable root FS is intrinsic — AITER JIT-compiles inside
  the image.
- **First-use AITER JIT boot cost** — the release stage deliberately keeps
  the toolchain (g++/hipcc/Python.h) and there is NO pre-bake counterpart
  at 0.30 (the 0.9.3-era `bake_aiter_core.py` step has no successor, R3
  L1.2): the first boot pays the JIT, and a warm `/cache` amortizes it on
  re-boots.
- **Chat-template absence** — the 0.30 default is the checkpoint-native
  template; no jinja ships in the image (the release stage copies only the
  probe/preamble/entrypoint files). The enhanced templates are
  compose-side private overrides we do not mount (R3 L1.2).
- **Baked `RADIANCE_*` flag set** — the image ENV is the recipe baseline:
  the config-blob dump carries ~50 `RADIANCE_*` vars (the
  `RADIANCE_MXFP4*`, `RADIANCE_GDN_*`, `RADIANCE_FAST_DRAFT`,
  `RADIANCE_USE_R4D*`, `RADIANCE_QUARK_BF16_MTP` families +
  `RADIANCE_VERSION=1.0.736`, R3 L1.1). C02's env law re-declares only
  what the recipe varies — an unset flag means the baked value stands.

## Provenance

- cf-131 C01 — plan `2026-11-07-cf-131-feat-vllm-fp8-official.md`,
  DECISIONS D23 (the 0.30 pin set + thin-overlay collapse: round-2 Q10
  base move, round-3 R3-Q1 thin-overlay confirmation).
- RESEARCH R3 L1.1 (pin + four-source corroboration + tag<->commit law),
  L1.2 (terminal-build stack), L1.3 (pairing + entrypoint/args law),
  L1.5 (three-stack lineage table), L3.1 (what dies, what survives, cache
  defaults).
- Container contract suite: `tests/containers/vllm-radiance-mxfp4.sh`
  (t1-t6, incl. the live registry probes).
