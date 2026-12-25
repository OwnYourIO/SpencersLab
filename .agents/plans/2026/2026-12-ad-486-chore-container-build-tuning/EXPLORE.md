# EXPLORE — AD-486 chore(ci): container build tuning

Scout: `agent-explore`, read-only grounding only (no cluster probes, no empirical
checks — out of scope per owner). Checkout verified: `git branch --show-current`
→ `ad-486-chore-container-build-tuning` (not `main`), so the main-checkout
carve-out does not apply and this file is written to the feature folder.

## 1. `.forgejo/workflows/build-containers.yaml` — timeouts, cache shape, registry derivation

Path: `.forgejo/workflows/build-containers.yaml` (687 lines).

### Job `timeout-minutes`

| Job | Line | Value | Notes |
|---|---|---|---|
| `detect-changes` | 195 | `10` | |
| `build-release` | 356 | `45` | The mutable target. Header rationale at lines 110–143: owner fail-early ruling 2026-12-04 set 10, raised as needed to 30 then 45 on 2026-12-08 (runs 607/608 died at 600 s, run 609 spent the full 30 and died at 1800 s); "At 45 the observed worst (~30 min upload + the LAN leg + the mint) fits." |
| `build-pr` | 599 | `30` | Frozen — header line 142–143: "build-pr stays at 30 — the PR lane is byte-frozen by owner ruling." |
| `lane-complete` | 678 | `10` | |

Step-level timeouts are `3` only on the `diag` / `leg guard` steps (e.g.
build-release `leg guard` line 370, `diag` line 415; build-pr `leg guard` line
613, `diag` line 622). No other step carries one.

### Cache shape — plain `docker build`, inline only (no buildx, no `cache-to`)

There is **no** `cache-to`, `type=registry`, `type=inline`, or buildx invocation
anywhere in this file (grep-verified). The only cache mechanism is the
build-release step `build and push ${{ matrix.container }} to the destination
fleet` (step starts line 482):

- Lines 530–546: rationale comment — inline layer cache sourced from `:main` on
  the instance registry (LAN pull), probe keeps first-fan plain, inline export
  rides the pushed image's own config ("no new registry tag, no cache image").
- Lines 547–549: registry host derivation — `inst_host=${FORGE_SERVER_URL#https://}`,
  trailing-slash strip; `probe_base` selected by jq from
  `$PUSH_CONTAINER_FLEET_FILE` (`${{ runner.temp }}/container-fleet.json`, env at
  line 489): prefer the destination whose `base == $inst_host + "/curatedforest"`,
  else `. [0]` (first destination).
- Line 551: existence probe `docker manifest inspect "$probe_base/$CELL:main"`.
- Line 552: on probe success only — `cache_flags=(--cache-from "$probe_base/$CELL:main" --build-arg BUILDKIT_INLINE_CACHE=1)`.
- Line 554: `docker build "${cache_flags[@]}" "${build_args[@]}" "containers/${{ matrix.container }}"`.
- `build_args` built at lines 526–529 from `jq -r '.[].base' "$PUSH_CONTAINER_FLEET_FILE"`:
  per base, the `-t $base/$CELL:$month.$n -t $base/$CELL:latest -t $base/$CELL:main` trio.

`build-pr` has **no cache at all**: plain `docker build -t "$tag" "containers/${{ matrix.container }}"`
at line 668 (tag derived from `forgejo.server_url` stripped of `https://` at
lines 654–655, `forge_registry/curatedforest/<name>:pr-<branch>-<sha>` at line 667).

Related: the runner-side job cap that must stay level with `build-release` —
`charts/forgejo-runner/templates/secret-runner.yaml:101` `timeout: 45m`
(`shutdown_timeout: 240s` at line 109). Raising/lowering the workflow 45 alone
leaves `act_runner` ending jobs at its own 45m cap (see test pin in §3).

## 2. `charts/forgejo-runner/values.yaml` — PVC, docuum, builder.gc, dind limits

Path: `charts/forgejo-runner/values.yaml` (523 lines). All values below are the
**chart defaults**; no service slice overrides any of them (see below).

### docker-data PVC

- Lines 242–248: `volumeClaimTemplates` entry `name: docker-data`,
  `accessMode: ReadWriteOnce`, **`size: 10Gi` (line 244)**, `storageClass: local-path`,
  `advancedMounts: dind: [{path: /var/lib/docker}]` (lines 246–248).
- Sibling `data` VCT at lines 231–236: `size: 2Gi` (line 233), `globalMounts: [{path: /data}]`.

### builder.gc `keep-storage` (BuildKit cache cap)

- Line 151: `runner.dind.builder_gc_keep_storage: 10GB` (under `runner.dind:`
  at line 149; `debug: false` at line 150).
- Rationale comment lines 130–148 (AD-402 owner ruling 2026-12-20/21): the cap
  was ~90% of the dind store in the 2026-12-20 gpu audit; `builder.gc` is **not**
  in Docker's SIGHUP-reload subset, so a ConfigMap edit alone does not apply it —
  a dockerd restart (owner-run pod delete) does.
- Rendered by `charts/forgejo-runner/templates/configmap-dind-config.yaml:24`:
  `{"debug": ..., "builder": {"gc": {"enabled": true, "defaultKeepStorage": {{ .Values.runner.dind.builder_gc_keep_storage | quote }}}}`.
  `enabled: true` is fixed in the template (no toggle). Template self-gates on
  `runner.backend == "docker"` (line 1).

### docuum sidecar

- Lines 335–381: `initContainers.docuum` (native sidecar, `dependsOn: dind` at
  line 346, `restartPolicy: Always` at line 347).
- Image: `repository: docker.io/stephanmisc/docuum` (line 337), **`tag: 0.27.5` (line 342)**.
- Args (lines 348–352): `--threshold 20 GiB`, `--min-age 24h`.
- Env (lines 353–363): `DOCKER_HOST: unix:///var/run/docker.sock`,
  `XDG_DATA_HOME: /data/docuum`.
- Resources (lines 364–370): requests `cpu: 10m` / `memory: 32Mi`; limits
  `cpu: 100m` / `memory: 128Mi`.
- Rationale comment lines 313–334: images-only LRU eviction (never volumes or
  BuildKit cache); `--threshold` is an absolute byte cap because the percentage
  form resolves against a filesystem that does not exist in docuum's mount
  namespace; the `--min-age` floor protects the warm-cache design.

### dind sidecar resource limits

- Lines 306–312: `initContainers.dind.resources` — requests `cpu: 100m` /
  `memory: 256Mi`; **limits `cpu: 2` (line 311) / `memory: 4Gi` (line 312)**.
- Note the identical limits also sit on the `runner` container itself:
  `containers.runner.resources.limits` `cpu: 2` (line 415) / `memory: 4Gi`
  (line 416), requests `cpu: 250m` / `memory: 512Mi` (lines 411–413). A change
  scoped to "the dind sidecar" must not be confused with the runner container.
- dind image: `docker:29.10.2-dind` (lines 276–281), `privileged: true` (line 284),
  args `--mtu=1450` (line 275).

### Service-slice overrides — none for these keys

- `services/dev/prod/values.yaml:211–243` (`forgejo-runner-dev:`): only
  `replicas: 6` (line 219) and `runner.url: https://git.scifi.farm` (line 231).
- `services/gpu/prod/values.yaml:1372–1381` (`forgejo-runner-gpu:`): only
  `runner.url: https://git.spencerslab.com` (line 1374) and `replicas: 6` (line 1381).
- Neither slice touches `docker-data` size, `builder_gc_keep_storage`, docuum,
  or dind/runner resources — chart defaults govern both releases.

## 3. Tests asserting on these values

### Timeout grid — three suites pin the same numbers

- `tests/services/forgejo-build-containers.sh` — `leg_t19` (starts line 4363):
  `TIME = {'detect-changes': 10, 'build-release': 45, 'build-pr': 30, 'lane-complete': 10}`
  at **line 4369**; asserted at lines 4384–4385; step-3 roster (diag/leg-guard
  only) at lines 4388–4390, 4408. Summary ok at line 4413.
- `tests/services/forgejo-main-sync.sh` — `t25` (starts line 1620):
  `build-containers.yaml` row `{'detect-changes': 10, 'build-release': 45, 'build-pr': 30, 'lane-complete': 10}`
  at **lines 1640–1641**; asserted at lines 1677–1684 (the error text at 1684
  restates the 45/30 rationale). Any change to the 45 or the frozen 30 must
  amend **both** suites.
- `tests/services/gpu-forgejo-runner.sh` — g7 tenth-class `timeout` swap pin
  (`30m -> 45m` in `templates/secret-runner.yaml`, lines 751–756) and the
  comment at line 753: "act_runner ends jobs at runner.timeout whatever the
  workflow's timeout-minutes asks, so the cap sits level with the 45m
  build-release file ceiling". `runner.timeout: 45m` itself is
  `charts/forgejo-runner/templates/secret-runner.yaml:101`.

### Inline-cache shape

- `tests/services/forgejo-build-containers.sh`, `t22`:
  - Lines 3955–3958: asserts the build line carries
    `--cache-from forge.invalid/curatedforest/alpha:main` and
    `--build-arg BUILDKIT_INLINE_CACHE=1`.
  - Lines 3959–3962: asserts the `docker manifest inspect …:main` probe precedes the build.
  - Lines 3963–3977 (first-fan scenario): with the probe answering nonzero,
    asserts **no** `--cache-from` and a plain six-tag publish.
  - Lines 3554–3555 (`t29/first-fire-green`): same no-`--cache-from` assertion on the first-fire path.
  - There is no test asserting `cache-to` / buildx — none exists in the live lane (§1).

### PVC sizes, builder.gc, docuum

- `tests/services/dev-forgejo-runner.sh` — `t2` (starts line 340):
  VCT pair `('data', '2Gi'), ('docker-data', '10Gi')` at **line 352**, asserted
  at lines 354–359 (storage, RWO, local-path). No assertion on dind/runner
  resource limits anywhere in this file (grep: only VCT `resources` hits).
- `tests/services/gpu-forgejo-runner.sh` — `g2`: same pair at **line 295**,
  asserted at lines 297–304 (storage, RWO, local-path), ok at line 305.
- `tests/services/dev-forgejo-runner.sh` — `t22` (starts ~line 2230): daemon.json
  render pinned to `{'debug': False, 'builder': {'gc': {'enabled': True, 'defaultKeepStorage': '10GB'}}}`
  at **line 2240** (and the `debug: True` arm at line 2245); ok at line 2280.
- `tests/services/gpu-forgejo-runner.sh` — `g7`: `GC_KEY = '    builder_gc_keep_storage: 10GB'`
  at **line 1011**; `DEBUG_CM_NEW` daemon.json line at **line 1026**; AD-402
  re-arm legs at lines 1065–1080.
- `tests/services/gpu-forgejo-runner.sh` — `g7` seventh class: `DOCUUM_VALUES`
  set at **lines 1092–1106** (docuum block, 29 lines; add-side only, file-scoped
  to `charts/forgejo-runner/values.yaml`). **Staleness gotcha:** the set pins
  `tag: 0.27.4` (line 1094) while the chart now carries `0.27.5`
  (`values.yaml:342`) — the set is diff-based (only bites when docuum lines are
  added to a diff), so a tag bump must re-arm this set. The set does include
  docuum's resources (`cpu: 10m` / `memory: 32Mi` requests, `cpu: 100m` /
  `memory: 128Mi` limits, lines 1100–1102).
- `tests/services/dev-forgejo-runner.sh` — docuum appears only as the host-mode
  null-out (`--set 'app-template.controllers.runner.initContainers.docuum=null'`,
  lines 893, 2203); no value assertions for docuum args/threshold there.
- **No test asserts the dind sidecar's `cpu: 2` / `memory: 4Gi` limits** (or the
  runner container's identical limits) — changing them touches no existing
  render pin; the only resource assertions in the runner suites are the VCT
  sizes and docuum's small limits above.

## 4. Related docs / comments referencing docuum or keep-storage

Live in-repo references (grep `docuum|keep-storage|builder_gc|builder\.gc`):

- `charts/forgejo-runner/values.yaml` — header lines 14, 27, 42–45 (docuum
  sidecar + host-mode null-out law); lines 130–151 (`builder_gc_keep_storage`
  rationale + key); lines 313–381 (docuum block + rationale).
- `charts/forgejo-runner/templates/configmap-dind-config.yaml` — lines 6–15
  (builder.gc rationale) and line 24 (render).
- `tests/services/dev-forgejo-runner.sh` — lines 881–893, 2197–2280 (docuum
  null-out, builder.gc render).
- `tests/services/gpu-forgejo-runner.sh` — lines 736–756, 1003–1127 (docuum
  seventh class, builder.gc re-arm, runner timeout).
- Historical plans only (not live law): `.agents/plans/2026/2026-12-chore-forgejo-runner-storage-reclaim/`
  (AD-402: `builder_gc_keep_storage: 10GB`, replicas 10→6) and
  `.agents/plans/2026/2026-12-ad-240-dep-docker-v29-10-2/RESEARCH.md:206`
  ("docuum is the GC sidecar").

Gaps / caveats for the plan:

- The disk-hygiene note cited by `values.yaml:315` and the gpu test
  (`.agents/notes/2026-12-05-forgejo-disk-hygiene.md §1/§3.1`) **does not exist**
  in this checkout (`.agents/notes/` has no such file) — the §3.1/§3.2 prose is
  only recoverable from the values comments and the g7 test comments.
- `keep-storage` as a literal string appears nowhere; the live spelling is
  `builder_gc_keep_storage` (values key) / `defaultKeepStorage` (daemon.json
  key) / `builder.gc` (Docker daemon config). Grep for those, not `keep-storage`.
- `type=registry` / `type=gha` cache references exist only in vendored/third-party
  skills (`.agents/skills/ci-cd/…`, `skills/container-creation/references/image-size-and-cache.md:130`)
  and retired history (`.github_old/workflows/docker-build.yaml:162`,
  cf-55 chunks) — none is wired into the live `.forgejo` lane. The live lane
  uses plain `docker build` with `BUILDKIT_INLINE_CACHE` (§1).