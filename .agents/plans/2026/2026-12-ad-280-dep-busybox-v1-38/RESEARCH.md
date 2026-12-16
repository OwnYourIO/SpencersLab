# RESEARCH — AD-280: docker.io/library/busybox 1.36 → 1.38 (Renovate PR #257)

Round: research round 1 (changelog source) + round 2 (version-change analysis).
Researched 2026-12-16 against branch `ad-280-dep-busybox-v1-38`, Renovate 45.x mechanics
(grounded in the `dependency-management` skill's AD-207/AD-214 findings) + live web/registry checks.

## TL;DR

- The bump is a **single pin**: `services/gpu/prod/templates/amd-metrics-exporter.yaml:75`,
  `docker.io/library/busybox:1.36` → `1.38` (the renovate branch's only diff). The init
  container runs a trivial POSIX `sh -c` driver gate — zero exposure to any 1.37/1.38 behavior change.
- Upstream busybox has **no machine-readable changelog** (no CHANGELOG.md, no GitHub Releases
  anywhere); the image carries **zero OCI labels** and Renovate's curated source-urls list has no
  busybox entry → PR #257 can never get embedded Release Notes. Honest ceiling: **link-only
  `changelogUrl` → https://busybox.net/news.html** (the de facto changelog).
- Bump spans 1.36.1 → 1.37.0 → 1.38.0 and is **security-positive** (awk UAF CVEs, archival
  path-traversal CVE-2023-39810, tar hardlink sanitization, httpd hardening).
- **Recommendation: SAFE TO MERGE**, plus the standing-policy changelog rule addition
  (packageRule `changelogUrl`, no `sourceUrl` — nothing fetchable exists) and the
  rule-count re-pin 41 → 42 in `tests/renovate/kubernetes-mcp-version-floor.sh` (AD-214 lesson).

## Round 1 — External changelog source investigation

### Q: Does upstream busybox maintain a changelog?

No machine-readable one. BusyBox has no CHANGELOG.md/RELEASES.md; the only changelog is the
per-version "Changes since previous release" prose lists on **https://busybox.net/news.html**
(1.38.0 entry: 13 May 2026; 1.37.0: 27 September 2024) [S1]. There are no GitHub Releases for
busybox upstream:

- `docker-library/busybox` (the Docker Official Image packaging repo): **0 releases, 0 tags**
  (GitHub API, 2026-12-16) [S2].
- `mirror/busybox` (the GitHub mirror): **0 releases**; its tags are the upstream git tag style
  `1_36_1` (underscores), newest fetched tag `1_36_1` — the mirror lags at 1.36.1 [S3]. Even a
  future `1_38_0` tag would not match version `1.38.0` on any of the four 45.28.5 release-matcher
  paths (`tag.endsWith(version)`, `r.tag === version`, `r.tag === 'v'+version`, gitRef) — the
  AD-207 structural-mismatch class.

### Q: What sourceUrl does Renovate resolve for this dep?

None, by two independent defects (mirroring AD-207/AD-214 mechanics):

1. **No OCI label.** The `busybox:1.38` image config carries an **empty `Labels` map**
   (verified against the Docker Hub registry API, manifest → config blob, 2026-12-16) [S4].
2. **No curated entry.** Renovate's `lib/data/source-urls.json` (main branch, fetched
   2026-12-16) contains **no busybox row** [S5].

So no sourceUrl resolves → the changelog fetcher returns nothing → PR #257 has no Release Notes
and cannot by default. This matches the PR's observed shape.

### Q: Could Renovate fetch changelogs for this dep? Can it be configured?

Fetching/embedding is **structurally unreachable** — there is no supported-platform source with
releases or a known changelog filename. The viable config is **link-only**:

- `changelogUrl` is pure PR-body link rendering (`pr/body/index.ts`, zero lookup impact —
  AD-207/AD-214 findings in the dependency-management skill), so a non-GitHub URL is fine.
- `sourceUrl` would be pointless here: both candidate repos publish nothing fetchable
  (unlike AD-214's alpine/helm, where helm/helm releases existed and the tag families matched).
- Top-level `fetchChangeLogs`: leave untouched — the repo sets nothing and defaults to `pr`
  (enabled); there is nothing to turn on.

Proposed rule (per the standing add-without-asking policy, owner directive 2026-12-14):

```json
{
  "description": "busybox has no machine-readable changelog: no CHANGELOG.md, no GitHub Releases on docker-library/busybox (0 releases, 0 tags) or mirror/busybox (0 releases, 1_36_1-style stale tags that never match 1.38.0), the image carries no OCI source label and Renovate's curated source-urls has no entry — link the upstream news page (the de facto changelog) link-only; zero lookup impact.",
  "matchPackageNames": ["docker.io/library/busybox"],
  "changelogUrl": "https://busybox.net/news.html"
}
```

Validation path: `global-renovate` `validate_config` + `test_package_rules` with **inline
`configContent`** (the isolated-filesystem gotcha — AD-214 friction; transfer via
push-then-`readonly-forgejo get_file_content` if the file is large).

**Count-pin consequence:** `tests/renovate/kubernetes-mcp-version-floor.sh` k2 pins the
packageRules count at **41** (current renovate.json measures 41). Adding the busybox rule makes
it **42** — the k2 literal must re-pin in the same wave (AD-214 lesson: a count re-pin rides
every rule-adding wave or the suite reds out and masks real regressions).

## Round 2 — Version change analysis

### Version span and registry existence (receipted)

- Current pin: `busybox:1.36` (resolves the 1.36 stable line; upstream 1.36.1 = 19 May 2023 [S1]).
- Target: `busybox:1.38` — **verified live on Docker Hub** (tags API 200, `last_updated`
  2026-12-15T07:57Z, digest `sha256:850f8d5d…`) [S6] — the D23 lesson (registry existence
  receipted before any pin is trusted) is satisfied.
- Upstream releases spanned: 1.37.0 (2024-09-27, unstable) and 1.38.0 (2026-05-13, unstable) [S1].
  "Unstable" is upstream's rolling label; the Docker `1.38` tag is actively rebuilt (Dec 2026).

### What changed between 1.36 and 1.38 (from the upstream changelog [S1])

Headline items in the span (full lists in news.html):

- **1.37.0:** awk use-after-free fixes (CVE-2021-42380, CVE-2023-42363); archival path-traversal
  disallowance (CVE-2023-39810); `chown` stops accepting deprecated USER.GROUP syntax; ash
  parser hardening (rejects unknown long options; invalid redirections become runtime, not
  syntax, errors; procargs aligned with recent dash); removal of the non-standard `chdir`
  builtin; sed -i write-error checking; sleep-builtin no-arg exit fixes; ntpd Y2038 readiness.
- **1.38.0:** httpd hardening wave (control-char rejection, request-line/header length caps,
  CGI timeouts, -M MAXCONN); tar strips unsafe hardlink components; libarchive sanitizes output
  filenames (control-sequence attack prevention); udhcpc6 buffer-overflow fix; ash gains
  `<<<here-string`, heredoc/signal-race fixes; new applets (sha384sum, vmstat, lsblk, ssl_server);
  top now shows RSS instead of VIRT; ash `command -v` semantics change.

### Risk assessment for THIS repo's usage

The only affected workload is the `driver-init` init container
(`services/gpu/prod/templates/amd-metrics-exporter.yaml:71-89`): a **privileged, system-node-critical**
DaemonSet init on GPU nodes running exactly

```sh
echo "Checking for AMD GPU driver..."
while [ ! -d /sys/class/kfd ] || [ ! -d /sys/module/amdgpu/drivers ]; do
  echo "amdgpu driver is not loaded"; sleep 2
done
```

- Grammar: `echo`, `while`, `[ ! -d ]`, `sleep 2` — core ash applets, stable grammar across
  1.36→1.38. None of the parser changes (long-option rejection, redirect-error class change,
  procargs) touch this syntax. **No configuration change required.**
- No other Renovate-managed busybox pin exists: `charts/playsms/values.yaml:16-17` uses the
  floating `busybox:stable` tag (untouched by this PR — and it runs `mkdir -p` + a shell
  pipeline, also POSIX-safe); the `services/proxy-local` hit is a commented-out block; the
  radiance BusyBox mentions are the curl-image family-premise law (unrelated to this dep).
- **Security posture:** the bump is net-positive — 1.36.1 predates the awk-UAF and archival
  path-traversal CVE fixes. SUSE-SU-2026:5371-1 lists 8 further CVEs (httpd smuggling
  CVE-2026-88829, udhcpc6 crash, dpkg/libarchive/tar escapes) fixed in SUSE's 1.37 packaging
  [S7]; the tar/libarchive/httpd hardening appears in upstream 1.37/1.38 changelog entries [S1],
  though SUSE's exact backport set is not 1:1 with upstream releases — treat SUSE's list as
  packaging-level evidence, not a claim that image `1.38` fixes all 8. Irrelevant to this pod's
  surface anyway: it runs `sh` only, no httpd/dpkg/udhcpc.
- **Breaking changes:** none affecting this usage. The 1.36-era udhcpc6 helper-script default
  change and the 1.37 chown syntax removal are outside this workload.

### Recommendation

**SAFE TO MERGE** — single trivial-grammar pin, security-positive span, no config coupling.
Config leg (separate from the merge decision, standing policy): add the link-only
`changelogUrl` rule above + re-pin the k2 count 41→42.

## Contradictions / caveats

- Upstream labels 1.37.0 and 1.38.0 "unstable" [S1] while Docker Hub ships `1.38` as a normal
  maintained tag (rebuilt Dec 2026 [S6]) — weighed: the Docker tag's active maintenance is what
  matters for this repo; the "unstable" label is upstream's release-cadence convention, not a
  quality warning for container use.
- SUSE's CVE list [S7] vs upstream changelog [S1]: partial overlap only. Do not claim all 8
  CVEs are fixed by image `1.38`; the ones upstream's changelog visibly addresses are the awk /
  archival / tar / httpd / udhcpc6 families.
- The mirror/busybox tag lag (newest `1_36_1` [S3]) means even a future `sourceUrl` override
  pointing at the mirror would resolve nothing for 1.38 — reinforces link-only as the only shape.

## Implications for the plan

1. **Chunk A (config, standing policy — no question needed):** append the busybox
   `changelogUrl` packageRule to `renovate.json`; validate via `global-renovate`
   (`validate_config` + `test_package_rules`, inline `configContent`); re-pin the k2 rule-count
   literal 41→42 in `tests/renovate/kubernetes-mcp-version-floor.sh`; run the renovate test dir.
2. **Chunk B (merge decision — human-owned):** recommend merging PR #257 as-is. The Renovate
   branch's diff is the single-line pin change; nothing else needs to ride it. (Post findings as
   a PR comment via `global-forgejo` if the coord's end-state calls for it.)
3. No chart/values/test edits: no other busybox pin is affected (`busybox:stable` in playsms is
   a floating tag Renovate did not touch in this PR).

## Open questions

- None blocking. (Optional: whether the owner wants the playsms `busybox:stable` pin annotated
  for Renovate tracking — out of scope for this card; adjacent finding only.)

## Sources

- [S1] https://busybox.net/news.html — upstream release announcements + full per-version change lists (1.38.0 = 13 May 2026; 1.37.0 = 27 Sep 2024; 1.36.1 = 19 May 2023). Fetched 2026-12-16.
- [S2] GitHub API `repos/docker-library/busybox/releases` + `/tags` — both empty ([]), 2026-12-16.
- [S3] GitHub API `repos/mirror/busybox/releases` (empty) + `/tags` (newest `1_36_1`), 2026-12-16.
- [S4] Docker Hub registry API — `busybox:1.38` manifest→config blob: `config.Labels = {}`, 2026-12-16.
- [S5] https://raw.githubusercontent.com/renovatebot/renovate/main/lib/data/source-urls.json — no busybox entry, 2026-12-16.
- [S6] Docker Hub tags API `library/busybox/tags/1.38` — 200, last_updated 2026-12-15, digest sha256:850f8d5d…, 2026-12-16.
- [S7] https://linuxsecurity.com/advisories/suse/suse-2026-5371-1-busybox — SUSE-SU-2026:5371-1, 8 CVEs, 2026-11-18.
- Repo evidence: `git diff HEAD...FETCH_HEAD` on `origin/renovate/docker.io-library-busybox-1.x` (single-file diff); `services/gpu/prod/templates/amd-metrics-exporter.yaml:71-93`; `charts/playsms/values.yaml:13-22`; `renovate.json` (41 packageRules, no busybox rule); `tests/renovate/kubernetes-mcp-version-floor.sh:141` (count == 41 pin).