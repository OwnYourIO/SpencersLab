# RESEARCH — AD-218 dotnet monorepo 10.0 → 11.0 (Renovate PR #125)

Research run: 2026-12-14, agent-research (fresh). Ground truth used: PR #125 read via
`readonly-forgejo` (body, files), live MCR registry probes (anonymous manifest/config-blob
fetches of `mcr.microsoft.com/dotnet/{runtime,sdk}` at tags 10.0/11.0), GitHub API probes of
`dotnet/runtime`, `dotnet/sdk`, `dotnet/dotnet` (releases, tags, root files), Renovate
44.181.5 curated data files (`lib/data/source-urls.json`, `lib/data/monorepo.json` at tag
`44.181.5`), the repo's own pins/tests, and the `dependency-management` skill's AD-207
precedent (Renovate 45.28.5 matcher mechanics). Config recommendation schema-validated with
`global-renovate` `validate_config` (inline `configContent`; `valid: true`; the `re2`
MODULE_NOT_FOUND warning is the known MCP-env artifact, not a config fault).

## TL;DR

- PR #125 bumps exactly two pins — `mcr.microsoft.com/dotnet/sdk:10.0` (build stage) and
  `mcr.microsoft.com/dotnet/runtime:10.0` (final stage) in `containers/audio-ad-detection/Dockerfile`
  — to `11.0`. Nothing else in the repo pins dotnet images.
- Round 1: **no viable embedded-changelog source exists.** Renovate already resolves the right
  sourceUrls (curated `source-urls.json`, not labels — the images carry no source label), but
  `dotnet/runtime` has published **no v11 GitHub release** (tags only), the tag families can
  never match docker version `11.0`, and no CHANGELOG file exists in any of the three repos.
  Only fix: a link-only `changelogUrl` rule (validated).
- Round 2: merging the PR **alone breaks the live worker** — the app targets `net10.0` and
  framework-dependent roll-forward does not cross major versions, so it fails to start on an
  11.0-only runtime image. The base OS also jumps Ubuntu 24.04 → 26.04, and the test suite's
  version pins (t1, t5) go red.
- **Recommendation: NEEDS CONFIGURATION CHANGES** (paired csproj retarget + test-pin update,
  CI-build verified) — never merge PR #125 in isolation.

---

## Round 1 — External changelog source investigation

### 1.1 What the PR actually is

PR #125 (`renovate/major-dotnet-monorepo`, open, created 2026-11-27, Renovate 44.181.5 per its
debug footer) updates two docker deps in one PR — the only changed file is
`containers/audio-ad-detection/Dockerfile` (2 additions, 2 deletions):

| Package | Type | Update | Change |
|---|---|---|---|
| mcr.microsoft.com/dotnet/runtime | final | major | `10.0` → `11.0` |
| mcr.microsoft.com/dotnet/sdk | stage | major | `10.0` → `11.0` |

The PR body carries **no Release Notes section** — only the per-package links
(`github.com/dotnet/runtime`, `github.com/dotnet/sdk`) and the standard
"some dependencies could not be looked up" warning (other deps, unrelated).

Why one PR titled "dotnet monorepo": Renovate's curated `lib/data/monorepo.json` has a
`repoGroups.dotnet` group whose sourceUrls include `https://github.com/dotnet/runtime` and
`https://github.com/dotnet/sdk`; `config:recommended` pulls in `group:monorepos`, so both
deps are auto-grouped into the "dotnet monorepo" branch. (Renovate 44.181.5
`lib/data/monorepo.json` + `lib/data/readme.md`; docs.renovatebot.com noise-reduction page.)

### 1.2 Does upstream maintain a changelog? Is the source accessible?

Probed live (GitHub API, 2026-12-14):

- **No CHANGELOG file anywhere.** Root listings of `dotnet/runtime`, `dotnet/sdk`,
  `dotnet/dotnet` contain no `CHANGELOG*`/`RELEASE*`/`HISTORY*`/`NEWS*` file. Release notes
  live in GitHub Releases / the docs repo, not in-tree files.
- **`dotnet/runtime`** publishes GitHub Releases with substantive notes per servicing release
  (e.g. `v10.0.16` ".NET 10.0.16", 5,064 chars; `v10.0.15`, `v9.0.23`, `v8.0.34` …). But
  **no v11 release exists**: `releases/tags/v11.0.0` → 404 and `releases/tags/v11.0.1` → 404,
  while the git *tags* `v11.0.0`/`v11.0.1` do exist (200). The release-notes fetcher reads
  releases, not bare tags → nothing to embed for 11.0 today.
- **`dotnet/sdk`** releases are SDK-band-tagged (`v11.0.101`-style names on the `dotnet/dotnet`
  repo; the sdk repo's own releases are band-tagged `v10.0.405` etc.) with short notes.
- **`dotnet/dotnet`** (the monorepo) publishes unified releases `v11.0.100` (2026-11-10) and
  `v11.0.101` (2026-12-08) — but their bodies are build-from-source boilerplate ("clone the
  release tag…", PGP signature notes), ~600–1,150 chars, **not release notes**.
- The lab's github.com fetch path works: `fetchChangeLogs` defaults to enabled (`pr`) and the
  repo sets nothing; per the AD-207 precedent the lab's GitHub donor token is wired for
  github.com fetches (`dependency-management` skill). Fetching is not the blocker.

### 1.3 Would a `sourceUrl` override help? (AD-207 trap check)

No wrong-repo trap here — the opposite of AD-207. The MCR images carry **no**
`org.opencontainers.image.source` label (probe: `runtime:10.0` config labels = only
`org.opencontainers.image.version: 24.04`; `runtime:11.0`/`sdk:11.0` carry Ubuntu base labels
only), so the docker datasource falls back to Renovate's curated `source-urls.json`, which
already maps `docker:mcr.microsoft.com/dotnet/runtime → https://github.com/dotnet/runtime` and
`…/sdk → https://github.com/dotnet/sdk` — the correct product repos. **No `sourceUrl` rule is
needed**; adding one would be redundant.

### 1.4 Would any versioning/extractVersion trick embed notes?

No — this is the wekan-class tag mismatch, with no safe bridge:

- Docker version `11.0` vs release tag families `v11.0.x` (runtime) / `v11.0.1xx` (sdk bands).
  Under the 45.28.5 matcher (`tag.endsWith(version)`, `r.tag === version`, `r.tag === 'v'+version`,
  `r.tag === gitRef`): none bridge `11.0` ↔ `v11.0.1` / `v11.0.101` (AD-207 matcher facts).
- Even `semver-coerced` (the wekan D33-1A fix) would coerce `11.0` → `11.0.0`, which matches a
  `v11.0.0` *release* — and dotnet/runtime publishes none (404 above). So even the perfect
  versioning fix has zero correspondence today.
- `extractVersion` is banned for this class per AD-207 (transforms releases only, never
  `currentValue`; mismatched tag families → dep skipped, PR disappears).

### 1.5 Round-1 recommendation (validated)

The honest, AD-207-shaped improvement: **link-only `changelogUrl`**, zero lookup impact,
pointing at the monorepo releases page (the one place that carries v11.0.x releases for both
deps in one list):

```jsonc
{
  "description": "AD-218: dotnet runtime+sdk images carry no OCI source label; Renovate's curated source-urls.json already resolves them to github.com/dotnet/{runtime,sdk}, but dotnet/runtime publishes no v11 GitHub release (tags only) and the tag families (docker 11.0 vs v11.0.x / SDK-band v11.0.101) never match, so embedded notes are unreachable — link the monorepo releases page instead (link-only, zero lookup impact).",
  "matchDatasources": ["docker"],
  "matchPackageNames": ["mcr.microsoft.com/dotnet/runtime", "mcr.microsoft.com/dotnet/sdk"],
  "changelogUrl": "https://github.com/dotnet/dotnet/releases"
}
```

Schema-validated `valid: true` via `global-renovate` `validate_config` (inline configContent,
44.181.5). Do **not** touch `versioning`, do **not** add `extractVersion`, do **not** add a
`sourceUrl` override, and leave `fetchChangeLogs` at its default (enabled). Expectation to
set with the owner: this dep's PRs will keep shipping without an embedded Release Notes
section — that is upstream's release-publishing shape, not a config defect. If
`dotnet/runtime` ever starts publishing `v11.0.x` releases, revisit the wekan-style
`semver-coerced` option then (recorded as an open question, not acted on).

---

## Round 2 — Version change analysis (10.0 → 11.0)

### 2.1 What 11.0 is

- .NET 11 shipped 2026-11-10; it is an **STS** release, end of support **2028-11-14** —
  the *same* end date as .NET 10 (LTS, released 2025-11-11). Moving to 11 therefore costs
  **zero support runway** today (dotnet.microsoft.com support policy, retrieved 2026-12-14;
  .NET 12 — the next LTS — lands November 2027).
- Runtime images: `runtime:11.0` → DOTNET_VERSION 11.0.1; `sdk:11.0` → SDK 11.0.101
  (live MCR config-blob probes).

### 2.2 HIGH-RISK findings for this repo (config-breaking)

1. **Roll-forward does not cross majors — the PR alone kills the worker at startup.**
   `containers/audio-ad-detection/src/AudioAdDetection.csproj` targets `net10.0` with
   `Microsoft.Extensions.{Hosting,Logging,Logging.Console}` 10.0.15, and the Dockerfile
   publishes framework-dependent (`--self-contained false`). The default `Minor` roll-forward
   policy binds to the requested **major**; "roll-forward doesn't cross major version
   boundaries… if an application can't find an appropriate runtime, it fails to run"
   (learn.microsoft.com versions/selection + runtime-discovery/troubleshoot-app-launch).
   The `runtime:11.0` image contains only 11.0.x. SDK 11 will happily *build* the net10.0
   app (the build stage is safe), so the forge CI build passes green and the image then
   CrashLoops in production — `charts/audio-ad-detection` is live (referenced by
   `services/home/prod/values.yaml`). The PR must be paired with: `<TargetFramework>net11.0`,
   M.E.* → 11.0.x (none of the three referenced packages is among the nine that moved into
   the shared framework, so the references stay, versions bump), and a re-verify of the
   worker's smoke shape.
2. **Base OS jumps Ubuntu 24.04 → 26.04.** MCR labels: `runtime:10.0` = `image.version 24.04`
   (noble); `runtime:11.0`/`sdk:11.0` carry full Ubuntu base labels, `image.version 26.04`.
   Consequences to re-verify in the forge build (no docker daemon locally): the bookworm
   snapclient `.deb` + `apt-get install` on Ubuntu 26.04 (glibc generation jump), the ffmpeg
   version from Ubuntu 26.04 repos, and the Dockerfile/test comments that claim "noble"
   (already stale for 10.0 — the moving tag now resolves 10.0.16, Dockerfile comment says
   10.0.15).
3. **The test suite's pins go red on merge.** `tests/containers/audio-ad-detection.sh` t1
   asserts `FROM mcr.microsoft.com/dotnet/sdk:10.0` / `runtime:10.0` and t5 asserts
   `net10.0` + `M.E.Logging 10.x`. CI does not run the containers suite (helm lint/package
   smoke only), so this will not block a merge mechanically — but repo convention is that
   the pins move in the same change; a merge without the test update leaves a knowingly-red
   suite.
4. **Renovate does not track the csproj.** No nuget manager exists in `renovate.json`; the
   TFM/package bumps are manual legs of the paired change (the PR will never propose them).

### 2.3 Breaking changes in .NET 11 relevant to this worker (from the official lists)

Source: learn.microsoft.com `core/compatibility/11` (+ per-item pages) and the ASP.NET list
(N/A here — no ASP.NET/Kestrel/EF/Blazor in this worker; HttpListener-based health surface).

- **Nine `Microsoft.Extensions.*` packages moved into the shared framework** (Hosting.
  Abstractions, Logging.Abstractions, Options, Primitives, DI/Config/Caching/Diagnostics/
  FileProviders Abstractions): direct references now warn **NU1510** (error only under
  `TreatWarningsAsErrors`); the worker's three direct refs (Hosting, Logging,
  Logging.Console) are **not** among the nine → no NU1510 expected; transitive abstractions
  prune automatically. (learn.microsoft.com extensions/11/extensions-in-shared-framework.)
- **M.E. behavior changes**: `scope.Dispose()` throws `AggregateException` when several
  services fail disposal; chained-configuration empty-string precedence; async options
  validation contract. The worker uses Generic Host + env config — low exposure, review at
  retarget time.
- **Runtime baseline raised to x86-64-v2** (CX16/POPCNT/SSE4.1/4.2…): .NET 11 refuses to run
  on older x86-64 hosts. Modern k3s nodes are near-certainly fine; one `grep flags /proc/cpuinfo`
  check on the target node closes it. (learn.microsoft.com compatibility/11 + upgrade guides.)
- **Core-library behavior changes** — Math.Round exact-rounding (audio RMS metrics could
  shift in the last digit; cosmetic), DateOnly/TimeOnly TryParse throwing on invalid
  *arguments*, CRC32 ZIP validation, CborReader depth cap, named-mutex Unix scope,
  `Nullable.GetUnderlyingType`, `Assembly.GetCallingAssembly`: none match this worker's
  surface (no ZIP/CBOR/mutex/DateOnly usage found in the src shape).
- **Kestrel/ASP.NET/EF/SqlClient/Blazor changes**: all N/A (no web stack, no EF).

### 2.4 Security posture

No CVE forces this bump. .NET 10.0.16 (current LTS servicing, 2026-12-08) is supported and
the worker's exposure surface is small. The notable .NET 11 security-adjacent items
(Kestrel HTTP request-smuggling tightening, TLS channel-binding default) target ASP.NET Core /
HttpSys — not this worker. Upside of moving: staying on a line that shares .NET 10's exact
EOL date with one year fewer forced decisions (both end 2028-11-14), and the shared-framework
slim-down.

### 2.5 Risk assessment summary

| Risk | Severity | Gate |
|---|---|---|
| net10.0 app on 11.0-only runtime → startup failure | **HIGH (merge-blocking if PR merged alone)** | paired csproj retarget in the same change |
| Ubuntu 24.04 → 26.04 base (snapclient deb, ffmpeg, glibc) | HIGH until CI-build verified | forge build + pod smoke |
| Test pins t1/t5 red | MEDIUM (convention, not CI-blocking) | update pins in the same change |
| x86-64-v2 CPU baseline | LOW | one /proc/cpuinfo check on the node |
| M.E. 11 behavior changes (Dispose/config) | LOW-MED | review at retarget |
| Support-lifecycle regression | NONE (same 2028-11-14 EOL) | — |

### 2.6 Recommendation

**NEEDS CONFIGURATION CHANGES** — not "safe to merge" (the PR alone CrashLoops the live
worker via the roll-forward law), and not merely "needs review": the correct shape is a
**paired change** — Dockerfile 11.0 pins + csproj `net11.0` + M.E.* 11.0.x + test-pin updates
(t1/t5, and the stale noble/10.0.15 comments) — verified by the forge CI build (the
authoritative compile, per the cf-133 precedent) plus a pod smoke on the noble→26.04 base.
The Renovate PR itself can then be merged as part of (or superseded by) that change; the
link-only `changelogUrl` rule from Round 1 rides along in `renovate.json`.

---

## Contradictions / weighing

- **cf-166 vs now**: cf-166 (Dec-3) classified PR 125 "no usable upstream source" (CARRY-OVER)
  — this run **confirms** that verdict with fresh evidence (no v11 runtime release, no
  CHANGELOG files, tag-family mismatch) and adds the mechanism (curated source-urls.json,
  monorepo grouping). No conflict; cf-166's llama-swap tag-match claim stays refuted and was
  not relied on.
- **STS-vs-LTS framing**: two secondary sources (InfoQ: "two years of support"; NippySoft:
  "no less patch time than staying on 10") initially read as a downgrade; the official policy
  table settles it — .NET 10 and .NET 11 share the 2028-11-14 EOL, so there is no runway
  loss. Weigh the official table over both.
- **"10.0.15 noble" in the Dockerfile comment** is stale against the live registry (10.0 →
  10.0.16, base 24.04) — a moving-tag artifact, not a contradiction of the PR.

## Implications for the plan

1. Do not merge PR #125 as-is; plan a paired chunk (Dockerfile + csproj + M.E. bumps + test
   pins + comment refresh), CI-build verified.
2. Add the validated `changelogUrl` rule to `renovate.json` in the same change.
3. Set the expectation that this dep will never carry embedded Release Notes (upstream shape),
   so no further changelog-config rounds are needed.
4. Owner decision point (not blocking): whether to move at all — .NET 10 LTS is equally
   supported until 2028-11-14; the move buys the shared-framework slim-down and one fewer
   forced decision, at the cost of the STS label and a one-time retarget.

## Open questions

1. Will `dotnet/runtime` ever publish `v11.0.x` GitHub releases? If yes, a wekan-style
   `semver-coerced` rule becomes worth revisiting for embedded notes (recorded, not acted on).
2. Owner's call: move to 11 now, or stay on 10 LTS until .NET 12 (LTS, Nov 2027)? Both EOL
   2028-11-14; this research recommends moving only if the paired change is wanted anyway.
3. Node CPU x86-64-v2 confirmation (one `grep -o 'cx16\|popcnt\|sse4_2' /proc/cpuinfo | sort -u`
   on the target node) — trivial, fold into the paired change's verification.
4. NAudio.Core 3.3.0 / SoundFingerprinting 18.0.0 / MQTTnet 5.2 on net11.0 — no documented
   incompatibilities found, but only the CI compile + runtime smoke can certify; flagged, not
   resolvable from research.

## Adjacent

- The PR body's "Some dependencies could not be looked up" warning refers to other deps
  (Dependency Dashboard issue #92) — out of scope here.
- `charts/audio-ad-detection` chart values do not pin any dotnet version (only the container
  image reference) — no chart-side leg to this bump beyond the normal image-tag flow.