# perf(coder-workspace): de-bloat the image, split the volatile layers, inline layer cache for the container fan

Branch: `perf-coder-workspace-slim-cache` (off `origin/main` 5b968ceb7).
Card reference: the runs-607/608/609 ceiling kill documented in the
`build-containers.yaml` header (owner fail-early ruling 2026-12-04, raised
to 45). This plan removes the CAUSE, not the ceiling (the ceiling stays
owner-owned).

## Facts (Phase 1, measured 2026-12-08)

Source: `ghcr.io/ownyourio/coder-workspace:latest` (OCI index
`sha256:902e901c…`, amd64 child + docker attestation child), 12 layers,
**1,076,760,314 B compressed**, pulled per-layer via the anonymous
pull-token flow; the npm and apt layer tars were downloaded and
tar-listed (no docker daemon needed — the container-creation sanctioned
offline check).

| # | Compressed | Instruction | Notes |
|---|---|---|---|
| 1 | 28.5 MB | base debian trixie slim rootfs | digest-pinned |
| 2 | 204.2 MB | RUN apt (single consolidated block) | gcc-class 132 MB, git-core 25 MB, vim 39 MB, python3-dev; `--no-install-recommends` + lists cleanup already present; /var/cache/apt ~1.8 MB; strippable doc/man/i18n ≈ 45 MB uncompressed |
| 3 | 64.9 MB | RUN node install | vendor-mtime-preserving |
| 4 | 71.2 MB | RUN go install | vendor-mtime-preserving |
| 5 | 19.0 MB | RUN helm | |
| 6 | 18.1 MB | RUN kubectl | |
| 7 | 17.2 MB | RUN uv | |
| 8 | 8.3 MB | RUN fj | |
| 9 | **644.1 MB** | RUN npm -g opencode+openchamber | **60% of the image.** ~1.09 GB of its 1.46 GB uncompressed is FOUR copies of the ~272 MB opencode binary: npm installs every linux-x64 platform package (glibc-baseline + two musl variants — npm's os/cpu filter cannot separate musl) and postinstall copies one into `bin/opencode.exe`. Plus `tmp/.bun-*.so` 8.9 MB (bun loader temp leaked), `/tmp/node-compile-cache`, `/root/.npm/_logs`; openchamber carries win32/darwin prebuilds 24.2 MB + 7zip-bin mac/arm 6.1 MB cross-platform waste |
| 10 | 3.6 KB | RUN useradd/limits/profile.d | |
| 11 | 7.2 KB | COPY workspace-startup.sh | |
| 12 | 32 B | WORKDIR | |

Upload math: the runner's WAN uplink to ghcr measured through the run-609
record: 9 fresh blobs over ~27–30 min ≈ 0.66 MB/s. A cold fan pushing the
full 1.08 GB set therefore cannot finish inside even 45 min with build
time. Cold is the norm because cells spread across the release's 10 pods
and each pod's dind layer store starts empty (workflow header, Runs.).

## Changes (implemented)

### 1. `containers/coder-workspace/Dockerfile`

- **Measured bump census** (rebuild `3713c83d1` 2026-10-20 → 2026-12-08, the
  file's whole current-form history; `git log -p` `+ARG` census + commit
  subject grep; the 10-25 GitHub-side `renovate/*` merges are the same
  sweep events counted once):

  | change driver | count | cadence weight |
  |---|---|---|
  | fj / kubectl / helm / useradd-block edits | 0 | fj hash-frozen, kubectl tracks the cluster minor, helm the ArgoCD v3 line |
  | NODE_VERSION | 1 | monthly minors |
  | GO_VERSION | 1 | twice-monthly |
  | UV_VERSION | 1 | weekly upstream |
  | OPENCHAMBER_VERSION | 1 bump + 1 pin edit (2 ARG edits) | daily-ish |
  | OPENCODE_VERSION | 2 bumps + 1 pin edit (3 ARG edits) | multi-daily |
  | **workspace-startup.sh** | **5 commits** (10-21, 10-24 ×2, 10-26, 12-06) | the most-edited input in the directory |

  (`@kilocode/cli` is not in this image — removed at the rebuild and a
  forbidden string pinned by `image-structure` c4 — so it is not an
  ordering candidate.)
- **Layer order set to ascending measured frequency** (most-edited last):
  `apt → fj → kubectl → helm → user → node → go → uv → openchamber →
  opencode → COPY`. opencode stays deeper than openchamber (measured 3:2
  ARG edits, multi-daily vs daily cadence — the owner's frequency question
  measured in its favour); the 7 KB startup-script COPY moved below both
  npm layers as the last content instruction, so a script-only fan — the
  single most common change in this directory — re-ships 7 KB instead of
  the 275 MB of npm layers that had stacked above it. Cadence breaks the
  download ties (node monthly → go fortnightly → uv weekly). Node stays
  above the npm pair (npm needs it); every layer keeps its post-prune
  version assert and its prune+cleanup law — RUN bodies byte-identical,
  only the instruction order moved.
- **opencode layer**: after the explicit postinstall copy,
  `rm -rf /usr/local/lib/node_modules/@opencode/cli/node_modules` (the
  three platform packages, ~815 MB uncompressed of dead weight —
  verified from the published layer listing that this subtree contains
  only the platform packages) and `rm -rf /root/.npm /root/.cache
  /tmp/.bun-* /tmp/node-compile-cache`. The version assertion runs
  **after** the prune, so every build proves the runtime resolves from
  the `bin/opencode.exe` copy; a layout change that breaks that dies the
  build (caught by the PR lane before merge).
- **openchamber layer**: platform-shard prune (win32/darwin/freebsd
  names, `*-musl`/`*linuxmusl*`, `arm`/`arm64`/`ia32`/`ppc64`/`riscv64`/
  `s390x` dir names) + the same cache/tmp cleanup, assert after prune.
- `--no-fund --no-audit` on both npm installs (fewer WAN round-trips).
- All suite contracts preserved: single apt RUN, every ARG + exact
  renovate comment line, FJ_SHA256 as the only hardcoded hex, `COPY
  --chmod=0755 …` literal, final `USER 1000:1000` + `WORKDIR /home/coder`.

Expected compressed image: ~608 MB (from 1077) — the npm section ~275 MB
(from 644).

### 2. `.forgejo/workflows/build-containers.yaml` (build-release only)

`docker build` gains, behind a `docker manifest inspect` probe on the
cell's `:main` at the INSTANCE registry (same `$forge_image` derivation and
`forge-push` login the belt/publish code path already uses, host derived
in-workflow from `forgejo.server_url` — no URL literals):
`--cache-from $forge_image:main --build-arg BUILDKIT_INLINE_CACHE=1`.
Cache pulls ride the LAN, not the constrained WAN uplink that made cold
builds slow (owner tweak 2026-12-08 on #194 — the earlier revision sourced
`:main` from ghcr). Design notes:

- Inline cache rides the pushed image's own config: **no new registry
  tag, no cache image, no retention/mirror surface**. Verified against
  every law: `scripts/forgejo-tag-state.sh` matches git refs only
  (`^(charts|containers|templates)/<dns>/<N.N.N>`), the collision belt
  probes only numeric `$month.$N` manifests (never a tag list), the
  retention rule stays `pr-.*`, and the renovate calendar rule
  (`regex:^\d+\.\d+\.\d+$` on `ghcr.io/ownyourio/*`) cannot propose a
  non-numeric cache tag.
- Mechanism choice (docker-container + `type=registry,mode=max` + `--push`
  vs this): the inline path is the only one that (a) keeps the t22-pinned
  six-`docker push` ghcr-first order law byte-green, (b) needs no builder
  bootstrap, cache-ref bootstrap, or docker.io buildkit pull per cold
  job, (c) does not re-push the layer set as a second (cache) manifest,
  and (d) works on the docker driver without the containerd image store.
  The registry backend on the docker driver needs the containerd store
  (docker docs); docker-container + `--push` in dind adds a
  builder-per-job, a new `:buildcache` tag, and a changed push
  topology — declined as risk without an offsetting win for this
  single-stage Dockerfile (mode=max only adds value for multi-stage).
- The probe answers for a cell's first fan (a cache source that does not
  exist is a build error on some code paths, not a warning): plain build
  then, inline cache from the second fan onward. The lane publishes
  `:main` to BOTH registries in the same step, so the forge-side tag
  exists whenever ghcr's does; a transient drift between the two rolling
  tags costs cache hit-rate, never correctness. The probe reads through
  the `forge-push` login the job's belt step establishes, so no new
  credential path exists. `--pull` deliberately absent: the FROM is
  digest-pinned, so re-resolving the base name buys nothing and costs a
  round-trip.
- Generalized to every cell deliberately: the flags are additive to the
  one command all cells share, cells without `:main` take the probe's
  plain path, and the inline config costs every cell a few KB. PR and
  dispatch lanes and the C19 gates are untouched; the release contract
  (belt → build → 6 publishes → mint) is byte-stable.

### 3. `tests/services/forgejo-build-containers.sh` (paired)

t22 executed the changed build-step shape but did not assert the cache
wiring. Extended in place: the docker stub honors `DOCKER_MANIFEST_RC`,
and the green scenario now pins `--cache-from forge.invalid/curatedforest/<cell>:main`
(the executed fixture's instance-registry ref) +
`--build-arg BUILDKIT_INLINE_CACHE=1` on the build line with
probe-before-build ordering, plus a new FIRST-FAN scenario (probe
refused → no `--cache-from`, six-tag mirror still published). Suite
stays 54 ok. t22 needs no pin for the Dockerfile instruction order —
the order lives entirely in the image build, and the six-publish order
law it pins is untouched by this commit.

`tests/coder-workspace/image-structure.sh` gains criterion 8: an
order pin asserting the census contract (last `RUN curl` download <
openchamber npm RUN < opencode npm RUN < startup COPY, and COPY is the
last RUN/COPY instruction). Suite 50/3 → 51/3 with the same 3
pre-existing reds.

### 4. `skills/container-creation/SKILL.md` (paired doc)

The lane description's "persistent dind layer store is the build cache"
sentence went stale; replaced with the inline-cache truth (registry-side
cache is the cache a fan usually hits; the per-pod volume is the warm-pod
bonus).

## Proposed only (behavior-visible or owner-call)

1. **apt docs/man/i18n strip** (`/usr/share/doc`, `/usr/share/man`,
   `/usr/share/i18n`, groff): ~45 MB uncompressed (~15 MB compressed) —
   removes `man` pages from workspaces.
2. **OpenChamber voice stack** (`sherpa-onnx-linux-x64` + `piper-phonemize`
   ≈ 52.9 MB uncompressed): dropping it shrinks the openchamber layer by
   a sixth but disables OpenChamber's on-device voice features — product
   decision.
3. **`.d.ts` (48 MB) / sourcemap (28.6 MB) / `src/**/*.ts` (31.3 MB)**
   strip inside `@openchamber/web`: runtime-inert for the workspace but
   hostile to debugging the installed UI; fragile across version bumps.
4. **npm prune of `openai`/`effect` dist duplication**: needs upstream
   packaging knowledge; not safe blind.
5. **apt volatility sources**: the digest-pinned base already freezes the
   non-apt world; apt moves because `apt-get update` reads the live
   mirror at (re-)build time. With the inline cache the apt layer is
   re-executed only when its instruction line changes, so pinning a
   snapshot.debian.org date is unnecessary complexity; the volatile-last
   ordering is the stabilization actually implemented.
6. **Ceiling**: post-change worst-case cell ≈ full cold re-mint
   (~608 MB upload ≈ 16 min at the measured 0.66 MB/s + ~2 min build +
   LAN leg + mint ≈ 20 min); the recurring single-pin cold fan ≈ import
   parent chain down + ~125–275 MB up ≈ 8–15 min. The 45 min ceiling
   could go back toward 25–30 — owner-owned, not touched here.

## Commands (validation)

```bash
export PATH=$HOME/.local/bin:$PATH
python3 -c "import yaml; yaml.safe_load(open('.forgejo/workflows/build-containers.yaml'))"
bash tests/services/forgejo-build-containers.sh      # 54 ok (t22 extended)
bash tests/coder-workspace/image-structure.sh        # 51/3 — new c8 order leg green; the 3 reds pre-existing
bash tests/coder-workspace/startup-script.sh         # 38/0
bash tests/coder-workspace/startup-sso-behavior.sh   # 22 ok
bash tests/renovate/dockerfile-pins.sh               # 37/1 pre-existing (stale 2.1.4/2.5.1 pins)
bash tests/renovate/chart-yaml-legs.sh               # 12/0
bash tests/renovate/forgejo-move-config.sh           # 8 ok
bash tests/renovate/services-values-pins.sh          # v5 pre-existing red
bash tests/renovate/kubernetes-mcp-version-floor.sh  # k2 pre-existing red
bash tests/templates/coder-hardened.sh               # 40/1 pre-existing (terraform env)
bash tests/templates/coder-move.sh                   # 8/1 pre-existing (terraform env)
bash tests/services/dev-git-auth.sh                  # 36 ok
bash tests/argocd-fanout/disposal.sh                 # 7 ok
bash tests/services/forgejo-packages.sh              # 8 ok
bash tests/coder/coder-template-push.sh              # 16 ok
bash tests/cf140-intake/surface.sh                   # 7 ok
bash tests/cf96-deploy/surface.sh t8                 # ok (SKILL.md carrier)
npx aislop ci --changes                              # 0 errors, 0 warnings
# helm lint/template: N/A — no chart touched
# docker build => no-daemon, CI-deferred (the designed passing shape, cf-77)
```

The PR lane (dev-role `build-pr`) runs the full `docker build` over this
Dockerfile — the post-prune `opencode`/`openchamber` asserts are the
executed build proof before merge.
