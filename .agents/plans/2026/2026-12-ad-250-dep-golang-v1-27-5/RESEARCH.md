# RESEARCH — AD-250: golang 1.27.3 → 1.27.5 (Renovate PR #5)

Agent-research, 2026-12-16. Scope: the plan's Q1/Q2/Q5 (one merged Round 1/Round 2), per the launch brief. Every claim carries a source read this session.

## TL;DR

1. **Serving Renovate version: 45.37.0-full** (workflow pin on main, both forge mirrors agree; 45.x since 2026-12-11). PR #5's 44.181.5 footer is the last body-rewrite version, now stale.
2. **The version debate is MOOT for golang**: github.com/golang/go publishes **zero GitHub Releases** and no root CHANGELOG.md — the changelog fetcher has an empty release list, so no matcher behavior (44 vs 45) can ever embed notes. Confirmed at 45.37.0 source level.
3. **The only viable existing changelog source** is https://go.dev/doc/devel/release, reachable **link-only** via a `changelogUrl` packageRule (repo precedent: rules for grafana-dashboards and loki). No `sourceUrl` rule — that would repeat the D33-2A no-op.
4. **Both 1.27.4 (2026-11-10) and 1.27.5 (2026-12-08) exist and are SECURITY releases** — 12 CVEs and 6 CVEs respectively; the "jump" is just Renovate proposing the latest patch, spanning both.
5. **Recommendation: SAFE TO MERGE.** Patch-line bump, no breaking changes (Go compatibility promise), build-stage-only usage; the bump pulls in 18 security fixes for tools the images build. C02 (link-only changelogUrl rule) clears the D33-2A no-op bar by class.

---

## Round 1 — changelog source + serving facts

### Q1. Which Renovate version serves this repo NOW? → **45.37.0-full**

Evidence (repo-grounded):

- `.forgejo/workflows/renovate.yaml:67` on main: `image: ghcr.io/renovatebot/renovate:45.37.0-full` (with digest comment).
- Pin timeline (`git log -S` on the file): `44.181.5-full` from 2026-11-13 (file creation, `93e37f9d2`) until `4924cbf74` (2026-12-11 14:43 UTC) moved it to `45.28.5-full`; then `45.29.1` (12-11), `45.31.0` (12-13), `45.34.3` (12-14 15:19), `45.35.2` (12-15 00:02), **`45.37.0` (`3af1f1306`, 2026-12-15 13:43 UTC, PR #322** — Renovate's own github-actions self-update lane). The pin is an immutable full-patch tag by design (file header comment lines 21-23).
- Dev-forge mirror cross-check: `dev-forgejo get_file_content CuratedForest/SpencersLab .forgejo/workflows/renovate.yaml@main` → same `renovate:45.37.0-full`. Both instances that can run the daily pass (guard `contains(vars.ROLE, 'dev')`, line 62) are on 45.37.0 now; today's 06:17 UTC run already used it.
- PR #5 debug footer (decoded from `<!--renovate-debug:-->` via `readonly-forgejo get_pull_request_by_index`): `{"createdInVer":"44.181.5","updatedInVer":"44.181.5","targetBranch":"main","labels":["dependencies"]}`.

**Weighing the contradiction:** PR #5's `updated_at` is 2026-12-14T23:34:24Z — AFTER 45.x landed on main (2026-12-11) — yet `updatedInVer` says 44.181.5. The footer records the version that last **rewrote the PR body**, not the last time Forgejo bumped `updated_at` (mirror syncs and other events do that). So the body was last written during the 44.181.5 era (≤ 2026-12-11 14:43 UTC); later runs either found nothing to change or ran on a lagging mirror. Either way the forward-looking fact is settled: **the next golang PR body rewrite runs on 45.37.0**. The skill's "45.28.5 in the AD-207 window" record is consistent — 45.28.5 was pinned 2026-12-11 14:43→16:38 only.

**Does the 44-vs-45 matcher difference matter?** No — see Q2. The endsWith-vs-zero-correspondence question (plan risk "version-drift trap") is answered at the source level and turns out to be downstream of an empty release list.

### Q2. Does github.com/golang/go publish GitHub Releases? → **NO — zero releases, and no CHANGELOG.md**

Live probes (this session):

- `https://api.github.com/repos/golang/go/releases?per_page=5` → **200, body `[]`** (empty array).
- `https://api.github.com/repos/golang/go/releases/latest` → **404**.
- `https://github.com/golang/go/releases` (rendered page) → **"There aren't any releases here"**. golang/go publishes **git tags only** (`go1.27.5`, `go1.27.4`, … — the tags page shows the tag commits; binaries live on go.dev/dl).
- `https://raw.githubusercontent.com/golang/go/master/CHANGELOG.md` → **404** (no root changelog file).

What the Renovate 45.37.0 source does with this (read from the `45.37.0` tag, `raw.githubusercontent.com/renovatebot/renovate/45.37.0/...`):

- **Datasource** `lib/modules/datasource/golang-version/index.ts`: releases are parsed from `golang/website`'s `internal/history/release.go` (version+date only — **no changelog/notes in datasource results**); `sourceUrl = 'https://github.com/golang/go'` is hardcoded (`sourceUrlSupport: 'package'`, `sourceUrlNote: 'We use the URL: https://github.com/golang/go'`). This confirms cf-166's D33-2A finding from the other side: a `sourceUrl` packageRule for golang is a provable no-op — the datasource already supplies the URL.
- **Release-notes fetcher** `lib/workers/repository/update/pr/changelog/release-notes.ts`:
  - `getReleaseList` (line 66) delegates to the source (GitHub Releases API for a github sourceUrl) and **returns `[]` on any failure/empty** — for golang/go that is an empty list, always.
  - `getReleaseNotes` (line 174) matcher chain: (1) `getExactReleaseMatch` — filters `r.tag?.endsWith(version)` (line 243: `"go1.27.5".endsWith("1.27.5")` is TRUE) then requires `(?:^|/)golang[@_/-]v?1\.27\.5` in the tag (name patterns from packageName/depName `golang`) — `"go1.27.5"` contains no `golang`, so even a hypothetical release would fail here; (2) fallback `r.tag === version | 'v'+version | gitRef | 'v'+gitRef` (lines 201-207) — all fail for `go1.27.5`; (3) `extractVersion` bridge (lines 209-220) — not configured.
  - `getReleaseNotesMd` (line 401) — the root-CHANGELOG-file path — finds no file (404 above).
- **Consequence:** with an empty release list, **no matcher behavior — 44.181.5's or 45.x's — can produce an embedded Release Notes section for golang**. cf-166's ledger row ("tags `go<version>` parse under nothing", CARRY-OVER) is confirmed and strengthened: it's not merely a tag-form mismatch; there are no releases to match against at all. PR #5's missing section is structural, not a config bug and not a version regression.

**Owner-note answer (prefer existing changelog source):** an existing source exists — **https://go.dev/doc/devel/release** (the canonical release history; per-release anchors like `#go1.27.5`) — but Renovate cannot **embed** notes from an arbitrary HTML page: its embed paths are GitHub Releases bodies and root changelog files, both absent here. The maximum achievable configuration is a **link-only `changelogUrl`** rule rendering a `[changelog]` reference in the PR body (zero lookup impact). Repo precedent for exactly this class: renovate.json packageRules index 31 (grafana-dashboards — "no fetchable changelog; link the dashboard page instead") and index 34 (loki — "grafana.com cannot be fetched; link the release-notes page"). Candidate rule shape (NOT yet validated — C02's job):

```json
{ "description": "golang/go publishes no GitHub Releases and no CHANGELOG.md; link the go.dev release history (link-only).",
  "matchDatasources": ["golang-version"], "matchPackageNames": ["golang"],
  "changelogUrl": "https://go.dev/doc/devel/release" }
```

Matcher keys follow the cf-166 C03 representative dep `{depName:"golang", packageName:"golang", datasource:"golang-version"}` (matchPackageNames matches packageName). No `sourceUrl` key (no-op, D33-2A), no `versioning`/`extractVersion` keys (neither affects an empty release list).

### Q5. Does go1.27.4 exist / why the jump? → **Both exist; the "jump" is Renovate proposing the latest patch, spanning both**

- go1.27.4 released **2026-11-10**, go1.27.5 released **2026-12-08** (go.dev/doc/devel/release; both announced on golang-announce with `[security]` subjects).
- No PR skipped 1.27.4: PR #5 (opened in the 44.181.5 era, body last rewritten ≤ 2026-12-11) simply tracks latest-patch, which is 1.27.5 since 2026-12-08. cf-166's Dec ledger row was "golang 1.27.3→1.27.4" — by the time the body could have been rewritten to 1.27.5, the 45.x pin had landed and no body rewrite ran (Q1). The plan's instruction stands: cover BOTH releases.

---

## Round 2 — version change analysis 1.27.3 → 1.27.5

Both are **security point releases** on the 1.27 line. Patch releases carry no breaking changes under the Go 1 compatibility promise (go.dev/doc/go1.27: "maintains the Go 1 promise of compatibility"; the 1.27-line language/runtime changes — generic methods, json v2 backend, simd — shipped in 1.27.0 back in August and are irrelevant to a 1.27.3→1.27.5 patch bump). **No migration requirements, no deprecations, no config changes.**

### go1.27.4 (2026-11-10) — 12 security fixes (CVE-2026-97033…97043, -97054)

Source: golang-announce "[security] Go 1.27.4 and Go 1.26.11 are released" (groups.google.com/g/golang-announce/c/iY8TY0wWgbM) + oss-security mirror.

- **11 of 12 are build-time/cgo/toolchain issues**: a cluster of `cmd/go`/`cmd/cgo`/`cmd/compile`/`cmd/link` fixes where **building a malicious module** could achieve code execution at build/link time via cgo flag smuggling (`--sysroot`, `-target`, `-isysroot`, `-Wl,-syslibroot`, `-x`, GCC spec files, `-gen-*`/`-gnat*`, darwin `-l to_library`, split `-Wl,` flags, crafted `.syso` files, `pkg-config` bypasses, escaped quotes in `//go:cgo_ldflag`). Relevance here: this repo **builds** with this toolchain (hugo modules in forgejo-host-runner, workspace tooling in coder-workspace) — building untrusted third-party Go code with a pre-1.27.4 toolchain was the exposed pattern; 1.27.4 closes it.
- **1 runtime fix**: CVE-2026-97054 — HTTP/1 server crash (panic) from a `MaxBytesReader` header race; affects servers using MaxBytesReader/MaxBytesHandler with concurrent body-read + header-write.
- Plus bug fixes: assembler, compiler, runtime, toolchain bootstrapping, crypto/fips140, crypto/hkdf, crypto/rsa, crypto/tls, net (go.dev release history).

### go1.27.5 (2026-12-08) — 6 security fixes (CVE-2026-97044…97050, -97053)

Source: golang-announce "[security] Go 1.27.5 and Go 1.26.12 are released" (…/c/m-SiZ8ZdQyI) + pkg.go.dev/vuln/GO-2026-7038.

| CVE | Package | Issue |
|---|---|---|
| CVE-2026-97053 | net/http | HTTPS-proxy connection pooled under target authority — proxy could read later HTTPS requests (data exposure; needs `https://` proxy + mixed plain/HTTPS to one host) |
| CVE-2026-97044 | net/http | Excessive CPU in IDNA processing of long invalid hostnames |
| CVE-2026-97050 | encoding/json, encoding/json/v2 | Excessive memory/CPU from unused JSON errors when decoding hostile input (GO-2026-7038; v1 affected from 1.27.0 — this repo's line) |
| CVE-2026-97049 | mime/multipart | Large Content-Disposition header pinned in memory via small field names |
| CVE-2026-97048 | net/http, httputil, mime/multipart | Excessive allocations from RFC 2231 continuation-parameter abuse |
| CVE-2026-97047 | net/http/httputil | ReverseProxy CPU exhaustion via many trailers |

Plus bug fixes: cgo, go command, compiler, runtime, crypto/fips140, crypto/tls, encoding/json, net, net/http, time (go.dev release history).

### Risk assessment for THIS repo

Usage surface (verified in-repo): golang is pinned in exactly two Dockerfiles, both **build/toolchain stage**:

- `containers/coder-workspace/Dockerfile:54-55` — `ARG GO_VERSION=1.27.3`, workspace toolchain ("Go from go.dev: the Debian-packaged Go lags…").
- `containers/forgejo-host-runner/Dockerfile:31-32` — `ARG GO_VERSION=1.27.3`, "hugo downloads the site's modules with a `go` binary on PATH, so the toolchain ships pinned from the official tarball".

No chart pins, no runtime service depends on the golang version. Risk items:

- **LOW**: patch-line bump, no behavior changes to worry about at the Dockerfile level; the ARG expands into the tarball URL, so bump and download move as one (Dockerfile comment).
- **POSITIVE (upside)**: Go compiles the stdlib into each binary — the 18 CVE fixes only reach artifacts when **rebuilt** with the new toolchain (repeated in every advisory: "installing the new toolchain is not enough"). The coder-workspace image is long-lived; its built-in tools and anything it builds keep the old stdlib until rebuilt. Merging PR #5 + the CI container build (`.forgejo/workflows/build-containers.yaml` on the branch) is the remediation leg; the go1.27.4 cgo build-time RCE cluster specifically hardens any future build of untrusted Go code in these images.
- **NONE**: breaking changes, migration, config changes. The `dockerfile-pins.sh` test pin (`currentValue: '1.27.3'`) reddens locally post-merge only — CI doesn't run it; discretionary post-merge leg (plan Q6, already scoped out of chunks).

### Recommendation (the card's deliverable shape)

**SAFE TO MERGE.** Patch bump within a supported minor; carries 18 security fixes across two releases; zero breaking-change or migration surface for build-stage-only pins. Reviewer actions: none beyond the normal merge; optionally let the container CI rebuild land so the images actually carry the fixed stdlib.

---

## Contradictions and how to weigh them

1. **PR #5 footer (44.181.5) vs skill record (45.28.5) vs current pin (45.37.0)** — three versions, none wrong: footer = last body-rewrite era; skill = the pin during AD-207's window (45.28.5 lived on main only 2026-12-11 14:43→16:38); current = 45.37.0 since 2026-12-15. Weighed: serving version NOW is 45.37.0; the footer staleness is explained (body rewrites only happen on content change). Residual unknown: why `updated_at` moved 2026-12-14T23:34Z without a footer rewrite — benign Forgejo-side event vs mirror lag; immaterial because both mirrors pin 45.37.0 and the matcher question is moot anyway.
2. **cf-166 "zero tag correspondence" vs the 45.x endsWith path** — cf-166 verified mechanics on 44.181.5; the skill records 45.28.5's `endsWith` first filter. Source check at 45.37.0 shows endsWith passes `go1.27.5` into the filter but the name-pattern regex then rejects it — and upstream of both, the release list is empty. Weighed: cf-166's conclusion (no section) holds under every version; its mechanism description ("parse under nothing") remains accurate for the effective outcome.
3. **Skill's AD-214 "tag families MATCH ⇒ embedded notes"** — does NOT transfer: golang/go has no releases at all, so there is nothing to match even when families align. Flagged so the plan doesn't cite AD-214 as a hope for embedded notes here.

## Implications for the plan

- **Q1 settled**: 45.37.0 serves the repo. The plan's "version-drift trap" risk retires — no mechanics verdict depends on 44-vs-45 anymore, because no release exists to fetch.
- **Round 1 verdict**: NO viable source for embedded notes (structural: zero GitHub Releases, no CHANGELOG.md). The owner-note-preferred "existing changelog source" exists only as a **link**: `changelogUrl: https://go.dev/doc/devel/release`.
- **C02 (contingent)**: a link-only `changelogUrl` rule **clears the D33-2A no-op bar by class** — changelogUrl changes PR-body content (repo precedent rules 31/34 shipped on exactly that basis; the deleted golang rule was a `sourceUrl` no-op, a different key). It is NOT proven render-observable yet; per the no-overclaiming law, C01 must state it expected-with-rationale and the confirmation observable is the NEXT golang PR body. Validation legs stand as the plan's Commands (inline `configContent` → `validate_config` + `test_package_rules`/`resolve_config_diff` on the representative dep; 41→42 count re-pins in `tests/renovate/*` ride the same commit). Whether to spend C02 at all is the planner/owner call — the standing add-without-asking policy supports it (dep has an upstream changelog source, rule lacks changelogUrl, and the move is not a proven no-op).
- **C01 content**: Round 2 above is ready to compose verbatim — both releases covered with CVE tables, risk items, and the one recommendation word: **safe to merge**.
- **Q6** stays as planned: flag the stale `tests/renovate/dockerfile-pins.sh` golang pin in the comment as a post-merge discretionary leg.

## Adjacent

- The Dependency Dashboard "some dependencies could not be looked up" warning on PR #5 concerns other deps (plan already scoped out); nothing in this research touches it.
- Renovate's github-actions self-update lane keeps advancing the runner pin (44.181.5 → 45.28.5 → … → 45.37.0 in five days); future mechanics claims should re-ground on the pin at research time, same as here.

## Sources

In-repo (read this session): `.forgejo/workflows/renovate.yaml`; `git log -S` pin timeline on that file; `renovate.json` (41 packageRules; changelogUrl precedents idx 31/34; customManagers regex idx ~124-129); `containers/coder-workspace/Dockerfile:54-55`; `containers/forgejo-host-runner/Dockerfile:31-32`; `.agents/plans/2026/2026-12-cf-166-feat-renovate-release-notes/` (plan lines 8/41-42/127, DECISIONS D32/D33, EXPLORE); `tests/renovate/dockerfile-pins.sh:88` (via plan's grounded-facts line).

Live probes (this session): `readonly-forgejo get_pull_request_by_index` PR #5 (body + debug footer decode + timestamps); `dev-forgejo get_file_content` renovate.yaml@main (mirror pin); `api.github.com/repos/golang/go/releases` → `[]`; `.../releases/latest` → 404; `github.com/golang/go/releases` page ("There aren't any releases here"); `raw.githubusercontent.com/golang/go/master/CHANGELOG.md` → 404; Renovate `45.37.0` tag sources `lib/modules/datasource/golang-version/index.ts` and `lib/workers/repository/update/pr/changelog/release-notes.ts` (matcher lines 174-248, release-list lines 66-115, md path line 401+); `go.dev/doc/devel/release`; golang-announce threads `c/iY8TY0wWgbM` (1.27.4, 12 CVEs) and `c/m-SiZ8ZdQyI` (1.27.5, 6 CVEs); `pkg.go.dev/vuln/GO-2026-7038`; `go.dev/doc/go1.27` (compatibility promise).