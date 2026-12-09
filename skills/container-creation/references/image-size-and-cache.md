# Image Size, Bump Census, and the Fan's Layer Cache

Reference material for the `container-creation` skill. Read the sections you
need. Worked end to end by `containers/coder-workspace/` — plan
`.agents/plans/2026-12-08-perf-coder-workspace-slim-cache.md`, PR #194, the
runs-607/608/609 ceiling kill.

## Reading a published image (no daemon)

Layers, sizes and the instruction behind each come off the registry with the
same anonymous pull-scoped token the skill uses for tag enumeration.

```bash
name=coder-workspace tag="$1"                      # the build's :yy.mm.N, not latest
tok=$(curl -s "https://ghcr.io/token?scope=repository:ownyourio/$name:pull" | jq -r .token)
auth=(-H "Authorization: Bearer $tok")
oci='Accept: application/vnd.oci.image.index.v1+json'
man='Accept: application/vnd.oci.image.manifest.v1+json'
# the index names the platform children — amd64 is the one to price
curl -s "${auth[@]}" -H "$oci" "https://ghcr.io/v2/ownyourio/$name/manifests/$tag" \
  | jq -r '.manifests[].digest'
# a child manifest: compressed bytes per layer, sum them for the image size
curl -s "${auth[@]}" -H "$man" "https://ghcr.io/v2/ownyourio/$name/manifests/<child-digest>" \
  | jq -r '.layers[] | "\(.size)\t\(.digest)"'
# and its config blob (-L — ghcr redirects to blob storage) names the instruction
# behind each layer, dropping empty_layer entries so the list lines up with layers[]
curl -sL "${auth[@]}" "https://ghcr.io/v2/ownyourio/$name/blobs/<config-digest>" \
  | jq -r '.history[] | select(.empty_layer | not) | .created_by'
```

Verified against the published `coder-workspace` 26.12.3 — the pre-prune image:
12 layers, 1,076,760,314 B compressed, the number that sized the problem.
Download one layer tar by digest to see what is really in it; that is how the
`node_modules` platform tree was confirmed before deleting it. The instance
registry mirrors the same tag set and answers anonymously, so on a lab network
this read is faster pointed at `<instance-host>/curatedforest/<name>`.

## The bump census

Order layers by how often their input actually changes, measured over the
Dockerfile's own history rather than remembered.

```bash
# pinned inputs: count the +ARG edits in the window since the file's shape (exact)
git log -p --since=2026-10-20 -- containers/coder-workspace/Dockerfile | grep -c '^+ARG OPENCODE_VERSION'
# build-context files: read the commit list, count once per event — merge sweeps
# from a mirror remote repeat a commit, and committer dates drift from author ones
git log --no-merges --format='%h %ad %s' --date=short --since=2026-10-20 \
  -- containers/coder-workspace/workspace-startup.sh
```

Count renovate bumps and hand edits together, then weight the ties by known
upstream cadence — the counts tie at 1 for several pins and cadence separates
them. What that read answered on 2026-12-08, over 2026-10-20 → 2026-12-08:

| change driver | edits | cadence |
|---|---|---|
| fj / kubectl / helm / user-block | 0 | hash-frozen / cluster minor / ArgoCD v3 line |
| `NODE_VERSION` / `GO_VERSION` / `UV_VERSION` | 1 each | monthly / fortnightly / weekly |
| `OPENCHAMBER_VERSION` | 2 | daily-ish |
| `OPENCODE_VERSION` | 3 | multi-daily |
| `workspace-startup.sh` | **5** | the most-edited input in the directory |

The window starts AT the 2026-10-20 rebuild, so that commit is the floor and not
a bump — read the list, not just the count.
Ascending order, most-edited last:
`apt → fj → kubectl → helm → user → node → go → uv → openchamber → opencode → COPY`.
Two results worth remembering: the pair that looked swappable (openchamber vs
opencode) measured in favour of the shape it already had, and the 7 KB startup
COPY — the file people actually edit — had been stacked above 275 MB of npm
layers.

## Pruning the platform shards

The executed pair from `containers/coder-workspace/Dockerfile`. The assert runs
after the prune in both layers, so the build proves the runtime still resolves.

```dockerfile
# tree kept, shards by name
RUN npm install -g --ignore-scripts --no-fund --no-audit "@openchamber/web@${OPENCHAMBER_VERSION}" \
 && find /usr/local/lib/node_modules/@openchamber/web/node_modules \
        \( -name 'win32-*' -o -name '*-win32-*' -o -name 'darwin-*' -o -name '*-darwin-*' \
           -o -name 'freebsd-*' -o -name '*-freebsd-*' -o -name '*-musl' -o -name '*linuxmusl*' \
           -o -name 'linux-arm' -o -name '*-linux-arm' -o -name 'arm' -o -name 'arm64' \
           -o -name 'ia32' -o -name 'ppc64' -o -name 'riscv64' -o -name 's390x' \) \
        -prune -exec rm -rf {} + \
 && openchamber --version | grep -qx "${OPENCHAMBER_VERSION}" \
 && rm -rf /root/.npm /root/.cache /tmp/node-compile-cache

# tree gone: the postinstall copy is the runtime, so the whole tree is dead weight
RUN npm install -g --ignore-scripts --no-fund --no-audit "@opencode/cli@${OPENCODE_VERSION}" \
 && (opencode --version || node /usr/local/lib/node_modules/@opencode/cli/postinstall.mjs) \
 && rm -rf /usr/local/lib/node_modules/@opencode/cli/node_modules \
 && opencode --version | grep -q "${OPENCODE_VERSION}" \
 && rm -rf /root/.npm /root/.cache /tmp/.bun-* /tmp/node-compile-cache
```

One `RUN` per CLI, so a renovate bump re-ships its own layer and not the other
CLI's. Sizes: 1.076 GB total with a 644 MB npm layer is read off the published
pre-prune image; the ~275 MB npm pair and ~608 MB image are the post-prune
figures the plan derives from that layer listing, and the first calendar fan
after the merge publishes them.

## The fan's inline layer cache

`build-containers.yaml`'s release job, behind its probe:

```bash
cache_flags=()
if docker manifest inspect "$forge_image:main" >/dev/null 2>&1; then
  cache_flags=(--cache-from "$forge_image:main" --build-arg BUILDKIT_INLINE_CACHE=1)
fi
docker build "${cache_flags[@]}" "${build_args[@]}" "containers/${{ matrix.container }}"
```

- **Probe before build**: a cache source that does not exist is a build error on
  the runner, not a warning, so a cell's first fan must build plain. No
  bootstrap step and no `:buildcache` tag.
- **Source is the instance registry**: the lane publishes `:main` to both
  registries in one step, so the forge-side tag exists whenever ghcr's does.
  Transient drift between the two costs hit-rate, never correctness.
- **Reuse rules**: derive the ref from the step's own registry derivation and
  read through the `forge-push` login the belt step established — no URL
  literal, no new credential path.
- **No new surface**: inline cache rides the pushed image's own config, so the
  git-tag ledger grammar, the calendar collision belt (numeric `$month.$N`
  manifests only), the `pr-.*` retention rule and the renovate calendar rule all
  stay untouched by construction.
- **Rejected alternative**: `docker-container` driver with
  `type=registry,ref=…:buildcache,mode=max` plus `--push`. It needs a builder
  per job and a docker.io buildkit pull, re-pushes the layer set as a second
  manifest, changes the pinned ghcr-first publish order, and `mode=max` only
  pays off for multi-stage builds. The registry backend on the `docker` driver
  needs the containerd image store, which the runner does not have.
- **Suite pairing**: t22 of `tests/services/forgejo-build-containers.sh` executes
  the build step against a docker stub; the cache wiring landed there with the
  probe rc honored — `--cache-from` on the forge `:main`, probe-before-build
  ordering, and the probe-refused first fan still mirroring the six tags in the
  ghcr-first order the leg pins.
