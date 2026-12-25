---
name: cicd-container-creation
description: Add custom-built images to the SpencersLab repo. Use this skill whenever adding or editing an image under containers/, writing or reviewing a Dockerfile for this repo, ordering layers or trimming image size, publishing to the enumerated PUSH_CONTAINER_* destination fleet (forge registry; owner ruling 2026-12-10), working with the tag-based build-containers Forgejo workflow, or renovate ARG pins for git-pinned build sources — even if the user doesn't name this skill directly.
---

# Container Creation (SpencersLab)

Conventions for adding custom-built container images to SpencersLab. Pair it
with the `cicd-helm-chart-creation` skill — the chart consumes the image this
skill produces.

## When to create a container

Build a custom container when:

- **No upstream image exists** (e.g. you're packaging a project that only ships
  source — like `brother-ptouch-automation`).
- **The upstream image is unusable as-is**: needs different `ENTRYPOINT`, missing
  extras, doesn't run non-root, doesn't expose a `/health` endpoint, etc.
- **You need to bundle a small bit of glue code** (the
  `traefik-mqtt-allowlist` container is a single `main.py` script).

If a usable upstream image exists, **don't** build your own — just point your
chart at it.

## Directory layout

```
containers/
└── <container-name>/
    ├── Dockerfile          # REQUIRED
    ├── requirements.txt    # OPTIONAL — pip deps if you're shipping Python
    ├── main.py             # OPTIONAL — source files if you ship code in-repo
    └── ...                 # any other build-context files
```

The directory name is significant: it becomes the image name. The container
above publishes, with the same tags, to every destination of the
enumerated `PUSH_CONTAINER_<NAME>_*` fleet (owner ruling 2026-12-10: the
enumeration IS the config; the lab's fleet is forge-only, so images land as
`<instance-host>/curatedforest/<container-name>` on the building instance's
own Forgejo registry).

## Build pipeline

`.forgejo/workflows/build-containers.yaml` builds and pushes containers
automatically on lab Forgejo instances; what an instance publishes is
decided by its `ROLE` repo variable — a comma list without spaces over
`{dev, prod}` (e.g. `dev,prod`; unset defaults to both roles), never by an
instance URL. `on:` cannot be conditioned, so the role/event split lives in
job `if:` guards. Images are identified by tags.

**Triggers:** `workflow_call` — `main-sync.yaml`'s prod-main fan calls this
workflow, and that is how a push to `main` reaches it; pull requests
targeting `main` that touch `containers/**` (the forge is where PRs live);
plus `workflow_dispatch`. The file carries no `push` trigger (C15 retired
the arm), so path filtering for `main` lives in the detection below, not in
an `on:` filter.

**Per changed container directory:**

1. Detects changed container dirs per object against that object's own
   ledger:
    - each directory's base is its OWN derived latest — the newest
      `containers/<name>/<20yy.M.N>` tag peeling at an ancestor of
      `HEAD` — answered by `scripts/forgejo-tag-state.sh`, and the
      directory is in the set when a path-scoped diff from that peel to
      `HEAD` moves it. A directory with no tag yet has no lineage and
      takes the full-tree fallback, so the first fan over an empty ledger
      builds every image. A directory whose newest tag does not peel dies
      loud instead of guessing a base. No aggregate range is a read on this
      lane any more: the aggregate ref and its whole reader class were
      retired 2026-12-04 (cf-159 C28/D81), so a directory lagging its own
      ledger simply IS changed, and a build a dead or cancelled run lost is
      re-covered by the next fan. The detect job's checkout carries
      `fetch-depth: 0` because the walk reads history: at the shallow
      default those peel commits are absent locally and the diff dies on
      `bad object` (exit 128) — loud, never a silent partial set. The
      full fetch measured 21.23 MiB / 1,849 ms against the instance from
      a workspace clone; no run of this workflow has executed yet, so
      every number here is offline. Depth-0 is not a correctness verdict:
      a depth-1 checkout plus a targeted fetch of the range endpoint
      measured correct as well (172 ms) and was declined by owner ruling,
      not by fact.
    - a pull request diffs `merge-base..head`, so a base that moved
      after the head branched contributes nothing. The merge base is
      resolved with a hand-rolled `git merge-base` call: the
      `git diff --merge-base` flag would need git ≥ 2.43 and the runner
      image's git version is unverified.
    - no payload range decides the set any more, so the arms that used to
      narrow it are gone: the first push to a branch (the all-zero
      `before`) was deliberately `tip-only` — `HEAD^..HEAD`, announced
      with a `::warning::` line — and a called run with no marker fell
      back to the whole `before..sha` range or, failing that, to the tip.
      What those arms covered is now covered by the ledger: a directory
      introduced anywhere behind `HEAD` lags its own base and enters the
      set.
    - an empty `before` on a push is fatal: no push payload sends one, so
      its arrival means a wrong accessor or a misrouted event. A base
      that does not resolve fails the job loudly too.
    - every run echoes the resolved set with its event and endpoints;
      there is no single base to name, because bases are per-object. An
      empty set on a real push or PR range warns with `::warning::`; a
      no-op push (its `before` equals its `sha`) and an empty
      `workflow_dispatch` list stay un-annotated — emptiness is their
      correct semantics by ruling — and a set empty straight off the
      ledger reads as one plain info line: every directory sits at its
      derived base, which proves nothing was missed. These lines are
      run-log text; this Forgejo build surfaces nothing richer, and none
      of it is live-validated.
    - ledger credit moves per directory and only in step 4: the mint is the
      ledger's only writer,
      it runs only when every push of that build succeeded, and the tags
      are immutable, so no ledger ever moves backwards and a failed
      directory re-covers itself next fan.
    - `total_commits` reads 0 on Forgejo push payloads, so detection
      never counts commits: an empty commit list is not an empty range.
   Only strict DNS-safe names with a `Dockerfile` are accepted — the
   gate applies to every source, a dispatch's named list included.
2. Builds `containers/<name>/Dockerfile` with plain `docker build`; the release
   build first imports the cell's own `<instance-host>/curatedforest/<name>:main`
   as an inline layer cache (`--cache-from … --build-arg BUILDKIT_INLINE_CACHE=1`)
   behind a `docker manifest inspect` probe: a probe miss (a fresh image, and the
   PR lane always) builds plain, no cache bootstrap. Cells spread across the
   release's pods and each pod's dind store starts empty, so this registry-side
   cache is the one a fan hits — unchanged instructions keep their published
   digests and only the changed layers re-upload. The source is the instance
   registry, not ghcr, so the PULL rides the LAN instead of the lab's
   ~0.66 MB/s WAN up that made a cold fan outlive its job ceiling. The cache
   rides the published image's own config — no new tag, cache image, retention or
   ledger surface — and the probe reads through the `forge-push` login the belt
   step established, host derived in-workflow: no URL literal, no new credential.
3. **On a main/dispatch build with `prod` in `ROLE`** it pushes three tags
   — `:yy.mm.N`, `:latest`, `:main` — to **every enumerated destination**
   (the fleet; the lab's fleet is forge-only, so the live base is
   `<instance-host>/curatedforest/<name>`):
   - `:yy.mm.N` — the calendar release, and its `N` comes from the image's
     own git-tag ledger: the newest `containers/<name>/<20yy.M.N>` tag
     answered by `scripts/forgejo-tag-state.sh`, one past it for the
     current month (a new month restarts at `N=1`, a ledger ahead of the
     clock dies loud rather than walking a version backwards). The ledger
     is read ONCE per run, in the detect job — the build jobs check out
     bare and cannot read tags — and reaches each build as the `nmap` job
     output. The registry tag `yy.mm.N` and the ledger tag `20yy.M.N` are
     the same stamp read two ways, so a run reads the clock exactly once
     and a month boundary cannot split a build's pair. Neither registry has
     tag immutability, so a per-side belt survives the move: each side's
     calendar line is walked with manifest HEADs, bounded at 50 advances,
     both walks finished before the first push, and a registry may only
     ever advance `N` past a manifest it already holds — the registries are
     checked, never read as a counter. Every successful build publishes the
     same N everywhere it pushed; failures leave gaps, never clobbers.
   - `:latest` and `:main` — the mutable rolling tags the cluster pulls,
     mirrored to both registries.
4. **On that same path** the build closes by minting its ledger tag
   `containers/<name>/<20yy.M.N>` — the tag IS the build state, so a
   published image with no tag looks unbuilt to the next fan. The lane
   mints no commits, so the tag peels at the run's event sha. Being the
   last step, it only runs when every push succeeded: a half-published
   cell earns no ledger credit and re-covers itself next fan. Tags are
   immutable — a re-fire of the same version at the same sha is the green
   credit path, a different sha under a taken version dies loud naming
   both shas and moves nothing. Step 1's changed set and this counter are
   the same ledger read two ways: the derived base answers "built yet?",
   the newest version answers "what number next?".
5. **On a PR with `dev` in `ROLE`** it pushes `pr-<branch>-<sha>` to the
   instance's own registry only — the `pr-` prefix and build hash can never
   shadow a rolling or calendar tag, ghcr never sees a PR build, and the PR
   lane mints no ledger tag: that event never earns build credit.

Pushing takes human-minted PATs carried as fleet data: each enumerated
destination reads its own `PUSH_CONTAINER_<NAME>_TOKEN` secret from the
pairs file (the forge leg's token is the non-admin `write:package` PAT —
the value `FORGE_PUSH_TOKEN` carries; the Actions job token cannot write
packages). The built-in pair's shared channels retired with the built-in
pair (owner ruling 2026-12-10: the enumeration IS the config). The
instance-registry host
is derived from the instance's own server URL inside the workflow; no URL
literals live in the file.

**Bootstrap lane (recovery).** `.forgejo/workflows/builder-bootstrap.yaml`
(rem)mints the lab's build image — `containers/forgejo-runner` — the
baked job image every other lane schedules on, which is exactly what is
missing when the automatic lanes cannot run. Its job therefore rides the
PUBLIC act-22.04 label instead of the baked image (that inversion is the
whole point: it is the bootstrap paradox the lane exists to break), fires
only on `workflow_dispatch` with no input at all (owner ruling
2026-11-22: the dispatch is the button; it mints exactly this one image),
fires on `prod`- and `dev`-role instances (membership widened to
`{dev, prod}` by owner ruling 2026-12-04, AD-159; the guard stays inert on
an unset ROLE), and
publishes the same three tags to the building instance's own registry
ONLY, walking that registry's calendar tags alone — a bare dispatch
(re)mints exactly this image and nothing reaches ghcr from this lane
(owner ruling 2026-11-22, R-B + OQ-1=B). A recovery lane, not a second
automatic publisher.

`.github_old/workflows/docker-build.yaml` is a `workflow_dispatch`-only manual
rebuild fallback on the GitHub side — its automatic trigger blocks are kept
commented in the file, so it fires on no push and no PR. The 2026-12-09
GitHub Actions retirement archived it: GitHub discovers workflows only under
`.github/workflows`, so a dispatch there no longer runs and the file is a
preserved record.

**There is no manual release process** — merging to `main` is the entire flow.
There is nothing to bump and nothing to tag by hand.

## Dockerfile conventions

Look at `containers/traefik-mqtt-allowlist/Dockerfile` and
`containers/brother-ptouch-automation/Dockerfile` as reference implementations,
and `containers/coder-workspace/Dockerfile` (plan
`.agents/plans/2026-12-08-perf-coder-workspace-slim-cache.md`) as the worked
example: a large multi-tool image whose layer order and prunes were measured.

### Base image

Prefer official slim variants:

- Python: `python:3.11-slim-bookworm` (or current LTS)
- Node: `node:20-bookworm-slim`
- Go: multi-stage with `golang:1.22` → `gcr.io/distroless/static:nonroot`

Pin to a major.minor; let renovate bump patches.

### Layer ordering

```dockerfile
FROM python:3.11-slim-bookworm

# 1. Build-time args / version pins (changes invalidate everything below)
ARG SOMETHING_VERSION=1.2.3

# 2. System deps (apt-get) — cleanup in the same RUN
RUN apt-get update && apt-get install -y --no-install-recommends \
        package1 \
        package2 \
    && rm -rf /var/lib/apt/lists/*

# 3. Language-level deps (pip / npm) — cached separately from app code
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# 4. Application code (changes most often — keep last)
COPY . .

# 5. Runtime user / filesystem prep
RUN useradd -u 65532 -r -m -d /home/app -s /bin/false app \
    && chown -R app:app /app /home/app
USER app

# 6. Interface declaration
EXPOSE 8080
ENTRYPOINT ["python3", "-u", "/app/main.py"]
```

That order is a **measurement**, not a category list: a changed instruction and
everything below it re-runs, and the fan re-uploads every layer that re-ships,
so the most-frequently-changed content goes last. Census first — `git log -p`
over the Dockerfile's own history for `+ARG` edits per pin, `git log` per
build-context file — then break the ties on upstream cadence, never on size. A
tiny file can dominate: `coder-workspace`'s 7 KB `workspace-startup.sh` COPY was
its directory's most-edited input (5 script commits against 3+2 npm pin edits)
and sat above 275 MB of npm layers, so a script-only fan re-shipped 275 MB;
moved to the last content layer, it re-ships 7 KB. Pin the order with a suite
criterion so a reshuffle reddens — `tests/coder-workspace/image-structure.sh`
criterion 8 asserts download `RUN`s < each npm `RUN` < the startup `COPY`, with
the COPY the last content instruction.

### Multi-platform binary bloat

An npm global that ships a native binary installs every platform package npm
resolves for it, and npm's `os`/`cpu` filter cannot separate glibc from musl:
`@opencode/cli` carried four copies of its 272 MB binary in one layer — three
under `node_modules` plus the postinstall copy, 60% of the image. Remove the
non-runtime shards after the install (the CLI's whole `node_modules` tree once
its postinstall has copied the binary out, or a
`win32`/`darwin`/`freebsd`/`*-musl`/`arm*` name-pattern prune where the tree is
needed) and put the version assert **after** the prune: the build then
self-proves the CLI resolves from the copy, and a layout change dies on the PR
lane. One npm `RUN` per CLI keeps a renovate bump to its own ~125 MB layer
instead of one shared 644 MB one. Executed idiom:
`references/image-size-and-cache.md`.

### Measuring a published image

Read the cost off the registry before re-ordering or pruning — no daemon needed,
and an agent session has none. The pull-scoped token flow under "Consuming the
image from a Helm chart" also answers `/v2/ownyourio/<name>/manifests/<tag>`: the
index names the platform children, a child manifest gives `.layers[].size`
(compressed — sum for the image size), and its config blob's `.history[]` minus
the `empty_layer` entries names the instruction behind each layer. Size table
plus bump census is one argument: this read put 60% of `coder-workspace` in one
npm layer. Measure a `:yy.mm.N`, not the rolling `latest`; the instance registry
mirrors the tags and answers anonymously, so the read rides the LAN. Commands:
`references/image-size-and-cache.md`.

### Non-root user

Run as **uid 65532** (matches the `nonroot` distroless convention). The chart
that consumes the image should:

- Drop `ALL` capabilities (`securityContext.capabilities.drop: ["ALL"]`).
- Set `allowPrivilegeEscalation: false`.
- Set `readOnlyRootFilesystem: true` when feasible (mount writable paths as PVCs/emptyDirs).

**⚠️ Username collisions**: some Debian-based images already have system users
that conflict with common app names. Notably, `python:*-slim-bookworm` ships
an `lp` user (uid 7) for the legacy LPR printer system. Use a unique
username and explicitly pin the uid:

```dockerfile
RUN groupadd --system --gid 65532 app \
    && useradd --system --uid 65532 --gid 65532 --shell /bin/false \
       --home /home/app --create-home app
USER app
```

If `useradd` fails with `user 'X' already exists`, pick a different name —
do not try to reuse the existing system user (its shell, home, and supplementary
groups are not what you want).

### Pinning upstream sources

If you're installing a Python package from a Git URL (because upstream hasn't
published to PyPI yet), or downloading a binary at build time, **pin the
version with an ARG + renovate comment**:

```dockerfile
# renovate: datasource=github-tags depName=harteWired/brother-ptouch-automation
ARG LABEL_PRINTER_VERSION=b3fa5f0b19f2a29ad4b88ae65fd6efc9e70117f4

RUN pip install --no-cache-dir \
    "label-printer @ git+https://github.com/harteWired/brother-ptouch-automation.git@${LABEL_PRINTER_VERSION}"
```

The renovate comment is parsed by the custom manager in `renovate.json` and
triggers automatic PRs when the upstream advances.

Supported `datasource` values for the ARG-pin pattern:
- `github-tags` — tracks release tags
- `github-releases` — tracks GitHub Releases
- `git-refs` — tracks branch heads (use for projects without tags/releases)

The version pin is the only pin. Prove a fetched artifact at build time with the
TLS channel plus a version assert (`helm version --short | grep -q
"^${HELM_VERSION}"`), or with a checksum pulled from the vendor's own channel in
the same layer (`kubectl.sha256`, `SHASUMS256.txt`) — a fetched checksum moves
with the version, so it cannot strand a bump.

### Apt deps for common Python extras

When packaging a Python project, watch for these system libs:

| Extra | Apt packages needed |
|---|---|
| `cairosvg` | `libcairo2 libpango-1.0-0 libpangocairo-1.0-0 libgdk-pixbuf-2.0-0 libffi8` |
| `pillow` (advanced) | `libjpeg62-turbo zlib1g libtiff6` |
| `psycopg2` (non-binary) | `libpq5 libpq-dev` (dev only at build time, drop after) |
| `pyusb` | `libusb-1.0-0` |
| `cryptography` (build) | `gcc libffi-dev libssl-dev` (build-only, drop after) |
| `lxml` | `libxml2 libxslt1.1` |
| `git+https://...` installs | `git` |

Use `--no-install-recommends` and `rm -rf /var/lib/apt/lists/*` in the same `RUN`
to keep layers small.

### Antipatterns

- ❌ Running as root (UID 0). Always create a non-root user.
- ❌ `:latest` base images — pin to a specific minor at minimum.
- ❌ A pinned hash ARG (`ARG FOO_SHA256=…` feeding `sha256sum -c`) — a second pin
  for the release the version ARG above it already names. Renovate moves the
  version, not the hash, so the build dies on the stale value until someone
  recomputes it by hand (owner ruling 2026-12-11, after the forgejo-runner coder
  arm failed that way).
- ❌ Mutable `apt-get install` without `rm -rf /var/lib/apt/lists/*`.
- ❌ Baking secrets into layers. Read from env / mounted secrets at runtime.
- ❌ Copying the entire repo with `COPY . .` from the project root —
  set the build context to `containers/<name>/` (the workflow already does this).
- ❌ Multiple `apt-get install` calls in separate `RUN` instructions
  (each one becomes a layer; consolidate).
- ❌ `CMD` over `ENTRYPOINT` for service containers. Use `ENTRYPOINT` so
  Kubernetes args are appended, not replaced.
- ❌ `RUN`-referenced fetcher binaries (`wget`/`curl`) on lean bases —
  prove every `RUN`-referenced binary against the base image's actual
  layer contents (MCR/GHCR anonymous v2 API, layer tar listings) or use
  a zero-binary mechanism (`ADD <url>`; digest-pinned `COPY --from` tool
  image, the forgejo-runner idiom). The dotnet `runtime:10.0` base
  carries neither (cf-133 incident 2, 2026-11-27, exit 127).
- ❌ Layer order assumed instead of censused — a small file edited daily above
  a large one edited never re-ships the bulk on every edit (Layer ordering).
- ❌ An npm global's platform packages left in the image — glibc/musl and
  win32/darwin copies of one binary (Multi-platform binary bloat).

## Consuming the image from a Helm chart

In your `charts/<name>/values.yaml`:

```yaml
app-template:
  controllers:
    main:
      containers:
        main:
          image:
            repository: <instance-host>/curatedforest/<container-name>
            # Pinned to the newest immutable :yy.mm.N calendar tag — the repo
            # standard (see "Image tag pinning" in cicd-helm-chart-creation); the
            # ledger tag containers/<name>/20yy.M.N carries the same stamp.
            # The renovate.json calendar rule still tracks the legacy ghcr
            # names, so a fleet-registry pin is bumped by reading the ledger
            # until the owner re-targets that rule (2026-12-10 follow-up).
            tag: 26.11.1
          securityContext:
            allowPrivilegeEscalation: false
            capabilities:
              drop: ["ALL"]
```

Two ways to reference the image — **pin by default**:

- **`:yy.mm.N`** (default) — an immutable calendar-release tag; pin to the
  newest published one — but check that the newest is YOURS: the calendar
  counter is per image (the `containers/<name>/<20yy.M.N>` ledger line it
  was minted from), so another image's higher N is never your bump target,
  and the fan that built your merge may still be in flight while you look.
  Name your own build's tag. This is the repo standard: reproducible deploys
  and Renovate-managed upgrades (see the pinned-image rule in the
  `cicd-helm-chart-creation` skill). Take the tag from the Forgejo run that
  built your merge, or read the ledger — the newest
  `containers/<name>/<20yy.M.N>` git tag (`scripts/forgejo-tag-state.sh
  latest`) is the same stamp the registry tag carries, so no registry-side
  enumeration is needed; the pre-push belt is the registry cross-check.
  Do NOT enumerate with an untagged `docker buildx imagetools inspect` —
  untagged, it resolves `:latest` (a rolling tag every main build repoints)
  and lists nothing. Legacy images that still live on ghcr carry their tags
  in its `tags/list` endpoint the same way. Charts still on a legacy
  `:v<run_number>` pin stay there until the one-time bump PR moves them
  onto `:yy.mm.N`; meanwhile the calendar versioning rule in `renovate.json`
  makes Renovate skip those deps silently (no downgrade PRs).
- **`:main` + `pullPolicy: Always`** — the mutable rolling tag. Use it only for
  a brand-new container that has no pinned tag yet (or when explicitly asked),
  and leave a note to pin it once a versioned build exists.
  `brother-ptouch-automation` is the standing exception (active development —
  it tracks `latest` + `pullPolicy: Always` on purpose).

The instance registry is the fleet's live destination: images publish as
`<instance-host>/curatedforest/<name>` and allow anonymous pull (the
`curatedforest` org is public) — the pull source for new work. The
`renovate.json` calendar rule still tracks `ghcr.io/ownyourio/*` and older
charts keep ghcr pins; re-targeting those rules and pins to the fleet
registry is an owner follow-up of the 2026-12-10 forge-only ruling (until
it lands, a new image's calendar line is not Renovate-tracked — read the
ledger tag above for bumps).

The change loop when pinned:

1. Edit `containers/<name>/Dockerfile` (or source).
2. Merge to `main` → a `prod`-role instance rebuilds and repushes the
   rolling `:main` and `:latest` plus a fresh calendar `:yy.mm.N` — to
   every enumerated destination of the fleet.
3. Bump `image.tag` in `charts/<name>/values.yaml` to the new `:yy.mm.N`
   (Renovate opens this PR for you once the tag is published).

## Worked example: brother-ptouch-automation

- **Container**: `containers/brother-ptouch-automation/`
- **Chart**: `charts/brother-ptouch-automation/`
- **Pattern**: Python project installed from a git pin, FastAPI service entrypoint,
  non-root uid 65532, single PVC for state, reaches a physical Brother label
  printer on the LAN over TCP:9100 + UDP:161.
- **Renovate**: tracks `harteWired/brother-ptouch-automation` via the
  `github-tags` custom manager + ARG comment in the Dockerfile.

## Checklist

Before merging a new container to `main`:

- [ ] `containers/<name>/Dockerfile` exists; the build gate is CI — agent
      sessions have no docker daemon, so the Forgejo
      `build-containers.yaml` run on the merged main (via the main-sync fan) is authoritative, and
      build-critical facts (base image layout, binary paths, digests) are
      verified locally from the pinned images' GHCR layer tar-listings
      instead
- [ ] Runs as non-root user (UID 65532 or other non-zero uid)
- [ ] Has a clear `ENTRYPOINT`
- [ ] Exposes a `/health` (or equivalent) endpoint for chart probes if it's a service
- [ ] Renovate pin (if installing from a git URL or downloading a versioned binary)
- [ ] No secrets in the image
- [ ] Apt cleanup in the same RUN as the install
