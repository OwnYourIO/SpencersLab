# Research findings — golang 1.27.3 → 1.27.5 (AD-250)

**Recommendation: SAFE TO MERGE.** Patch-line bump within the supported 1.27 minor, zero breaking-change or migration surface (Go 1 compatibility promise; both images use Go only as a build/toolchain stage), and it pulls in **18 security fixes** across two security releases. Reviewer actions: none beyond the normal merge — optionally let the container CI rebuild land so the images actually carry the fixed stdlib (see the rebuild note below).

---

## Round 2 — what changed between 1.27.3 and 1.27.5

The bump spans **two** upstream releases; both are `[security]` point releases announced on golang-announce. No PR skipped 1.27.4 — Renovate simply proposes the latest patch (1.27.5 since 2026-12-08).

### go1.27.4 (2026-11-10) — 12 security fixes

- **11 of 12 are build-time/cgo/toolchain issues**: a cluster of `cmd/go`/`cmd/cgo`/`cmd/compile`/`cmd/link` fixes where **building a malicious module** could achieve code execution at build/link time (cgo flag smuggling via `--sysroot`, `-target`, `-isysroot`, `-Wl,-syslibroot`, `-x`, GCC spec files, `-gen-*`/`-gnat*`, darwin `-l to_library`, split `-Wl,` flags, crafted `.syso` files, `pkg-config` bypasses, escaped quotes in `//go:cgo_ldflag`). Relevance here: this repo **builds** with this toolchain (hugo modules in forgejo-host-runner, workspace tooling in coder-workspace) — building untrusted third-party Go code with a pre-1.27.4 toolchain was the exposed pattern; 1.27.4 closes it.
- **1 runtime fix**: CVE-2026-97054 — HTTP/1 server crash (panic) from a `MaxBytesReader` header race.
- Plus bug fixes: assembler, compiler, runtime, toolchain bootstrapping, crypto/fips140, crypto/hkdf, crypto/rsa, crypto/tls, net.

### go1.27.5 (2026-12-08) — 6 security fixes

| CVE | Package | Issue |
|---|---|---|
| CVE-2026-97053 | net/http | HTTPS-proxy connection pooled under target authority — proxy could read later HTTPS requests (data exposure; needs `https://` proxy + mixed plain/HTTPS to one host) |
| CVE-2026-97044 | net/http | Excessive CPU in IDNA processing of long invalid hostnames |
| CVE-2026-97050 | encoding/json, encoding/json/v2 | Excessive memory/CPU from unused JSON errors when decoding hostile input (GO-2026-7038; v1 affected from 1.27.0 — this repo's line) |
| CVE-2026-97049 | mime/multipart | Large Content-Disposition header pinned in memory via small field names |
| CVE-2026-97048 | net/http, httputil, mime/multipart | Excessive allocations from RFC 2231 continuation-parameter abuse |
| CVE-2026-97047 | net/http/httputil | ReverseProxy CPU exhaustion via many trailers |

Plus bug fixes: cgo, go command, compiler, runtime, crypto/fips140, crypto/tls, encoding/json, net, net/http, time.

### Risk assessment for this repo

Usage surface (verified in-repo): golang is pinned in exactly two Dockerfiles, both **build/toolchain stage** — `containers/coder-workspace/Dockerfile:54-55` and `containers/forgejo-host-runner/Dockerfile:31-32` (`ARG GO_VERSION=1.27.3`). No chart pins; no runtime service depends on the Go version.

- **LOW risk**: patch-line bump; the ARG expands into the tarball URL, so bump and download move as one (fail-loud at `sha256sum -c` on any drift).
- **POSITIVE (upside)**: Go compiles the stdlib into each binary — the 18 CVE fixes only reach artifacts when **rebuilt** with the new toolchain (every advisory repeats: installing the new toolchain alone is not enough). The coder-workspace image is long-lived; its built-in tools keep the old stdlib until rebuilt. Merging this PR + the CI container build is the remediation leg; the go1.27.4 cgo build-time RCE cluster specifically hardens any future build of untrusted Go code in these images.
- **NONE**: breaking changes, deprecations, migration requirements, configuration changes.

## Round 1 — changelog source (why this PR has no Release Notes)

**There is no source Renovate can embed notes from — the missing section is structural, not a config bug.** github.com/golang/go publishes **zero GitHub Releases** (API returns `[]`, `/releases/latest` 404s, tags only) and **no root CHANGELOG.md** (404). Verified against the serving Renovate **45.37.0** source: the `golang-version` datasource parses versions/dates only and hardcodes `sourceUrl = https://github.com/golang/go`; with an empty release list, no matcher behavior — on any version — can produce an embedded section. (This also confirms the earlier cf-166 finding that a `sourceUrl` rule for this dep is a provable no-op.)

**The existing changelog source** — the one the 2026-12-12 owner note prefers over reconstruction — is **https://go.dev/doc/devel/release** (canonical release history, per-release anchors like `#go1.27.5`). Renovate cannot embed an arbitrary HTML page, so the maximum achievable configuration is a **link-only `changelogUrl` rule** rendering a `[changelog]` reference in the PR body (zero lookup impact; same class as the repo's existing grafana-dashboards and loki link rules). That rule is being added separately on the ticket branch — expected to render on the **next** golang PR, confirmable then; it does not change this PR.

## Post-merge note (discretionary, not a gate)

`tests/renovate/dockerfile-pins.sh` pins the golang extraction at `currentValue: '1.27.3'`; it reddens locally after this merge (CI does not run that suite). A one-line re-pin to `1.27.5` is the discretionary follow-up.

---

*Sources: go.dev/doc/devel/release; golang-announce `[security]` threads for 1.27.4 (c/iY8TY0wWgbM) and 1.27.5 (c/m-SiZ8ZdQyI); pkg.go.dev/vuln/GO-2026-7038; go.dev/doc/go1.27 (compatibility promise); github.com/golang/go releases/tags probes; Renovate 45.37.0 sources (`golang-version` datasource, `release-notes.ts` matcher); `.forgejo/workflows/renovate.yaml` pin. Full research: AD-250 ticket folder `RESEARCH.md`.*