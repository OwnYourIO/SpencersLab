# RESEARCH — AD-224: "Update Node.js to v26" (Renovate PR #91, docker.io/library/node)

Researched 2026-12-14 by the AD-224 research session (branch `renovate/docker.io-library-node-26.x`,
card jpJzqiApgp5R9yP8M). Scope per launch: Round 1 changelog-source viability + Renovate
configurability; Round 2 version-change risk analysis + merge recommendation.

## TL;DR

- The PR bumps ONE line: `containers/forgejo-host-runner/Dockerfile:17`
  `node:22-bookworm-slim` → `node:26-bookworm-slim` (major, cross-two-LTS-generation jump).
- PR #91 has no Release Notes because the label-derived sourceUrl (`nodejs/docker-node`) has
  **zero GitHub releases** — and even a `sourceUrl` override to `nodejs/node` cannot embed
  notes: the docker tag family (`26-bookworm-slim` → version `26`) never matches nodejs/node's
  release versions (`26.15.0` etc.). Honest config ceiling = **link-only `changelogUrl`**.
- Node 26 ("Lithium") is Active LTS (entered Oct 2026, LTS until 2029-04); Node 22 is in
  Maintenance until 2027-04. Bump is good hygiene, not security-urgent (the 2026-12-09 CVE
  batch hit all supported lines).
- **Recommendation: NEEDS REVIEW, mergeable with two repo-side legs** — re-pin the t1 test
  (`node:22` assertion) and refresh the stale Dockerfile comment (lines 33–34) in the same
  change; netlify-cli 27.29.0 engines (`>=22.13.0`, open-ended) admits Node 26, runtime
  behavior verified only by the CI build + a real deploy smoke.

## Round 1 — External changelog source

### What upstream maintains

- **nodejs/node** (the runtime) keeps its release notes in **GitHub Releases** (full notes in
  the release body, e.g. `v26.15.0` "Lithium" LTS, 2026-12-09 security release) and in
  `nodejs.org/en/blog/release/vX.Y.Z` posts. It also carries a root `CHANGELOG.md`, but that
  file is an **index** pointing at `doc/changelogs/CHANGELOG_V26.md` etc. — not a
  Renovate-readable per-release changelog (Renovate's github fetcher reads Releases metadata,
  not a root CHANGELOG index).
  Sources: https://api.github.com/repos/nodejs/node/releases (read 2026-12-14);
  https://raw.githubusercontent.com/nodejs/node/main/CHANGELOG.md (read 2026-12-14).
- **nodejs/docker-node** (the image build repo, and what Renovate resolved as `[source]` in
  the PR body) has **zero GitHub releases** — API call returned `[]`. Nothing to fetch,
  nothing to embed. This is the direct cause of PR #91's note-less body.
  Source: https://api.github.com/repos/nodejs/docker-node/releases (read 2026-12-14).

### How Renovate resolves the sourceUrl here

The docker datasource reads `org.opencontainers.image.source` from the image config; the
official node images carry `https://github.com/nodejs/docker-node`, and PR #91's body shows
exactly that resolution. So the label-derived source is **not wrong-repo** in the AD-207
sense — docker-node IS the image's build repo; it simply publishes no release metadata.
(PRV body: https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/91.)

### The tag-vs-version mismatch blocks embedding even with a sourceUrl override

Grounded in the running line's source (renovate 45.28.5, `lib/workers/repository/process/lookup/index.ts`):

- Docker versioning (`lib/modules/versioning/docker/index.ts`, 45.28.5) parses
  `26-bookworm-slim` → release `[26]`, suffix `bookworm-slim`, and `valueToVersion()` strips
  the suffix → version **`26`**.
- Changelog embedding (lookup/index.ts:637–684, 45.28.5) converts `newVersion` through
  `valueToVersion` and then finds the release by **exact** match:
  `dependency.releases.find(r => r.version === res.updates[0].newValue)`. nodejs/node's
  releases carry versions `26.0.0` … `26.15.0` — `"26"` equals none of them.
- Result: even with `sourceUrl: https://github.com/nodejs/node`, the PR body gets **no**
  Release Notes section — the AD-207/wekan structural-mismatch ceiling, same shape as
  `unified-vulkan-N` vs `vN`, only here major-only docker tags vs full-semver release tags.

This matches the dependency-management skill's verified matcher behavior (45.28.5:
`tag.endsWith(version)`, `r.tag === version`, `r.tag === 'v'+version`, `r.tag === gitRef` —
none bridges `26` to `v26.15.0`). **`extractVersion` is NOT a bridge here** (AD-207 trap:
it transforms only the datasource releases, never `currentValue`; a mismatched extract can
empty `allVersions` and delete the update PR itself).

### What configuration would look like (validated)

Link-only, zero-regression-risk (AD-207/AD-214 pattern; `changelogUrl` is pure PR-body link
rendering, no lookup impact):

```json5
{
  matchPackageNames: ["docker.io/library/node"],
  changelogUrl: "https://github.com/nodejs/node/releases",
  description: "node base: runtime changelog lives in nodejs/node GitHub Releases; the OCI-label sourceUrl (nodejs/docker-node) has no releases and the docker tag family (26 -> version 26) never matches v26.x.y release versions, so link-only is the honest ceiling (AD-207/AD-214 pattern).",
}
```

Schema-validated via `global-renovate validate_config` (inline configContent, 2026-12-14:
valid). Notes for the planner:

- **No `sourceUrl` override recommended**: the label-derived docker-node URL is accurate for
  the image; overriding it to nodejs/node would be misleading and buys nothing (embedding is
  blocked by the version match anyway).
- **No `versioning`/`extractVersion` change** (AD-207 danger; none needed — docker versioning
  parses the tag fine).
- **No top-level `fetchChangeLogs`** (default `pr` already on; the repo sets nothing).
- The repo's renovate.json has **no existing node-image rule**; the only node-related surface
  is the custom-manager regex narrowing ARG pins to `node-version|golang-version|forgejo-releases|npm`
  (renovate.json:124–129) — untouched by this dep. A count re-pin of
  `tests/services/forgejo-renovate.sh` t8 (rule count) rides the wave **if** a new packageRule
  is added (AD-214 lesson).
- PR-body caveat: the `<!--renovate-debug:-->` footer says created/updated in **44.181.5**
  (PR last touched 2026-11-27), while the skill records prod running **45.28.5** (AD-207,
  Dec). The body is stale relative to the running version; mechanics above are grounded in
  45.28.5 source. A rebase/re-run would regenerate the body.

## Round 2 — Version change analysis (22 → 26)

### Where the pin lives and what consumes it

- Single pin: `containers/forgejo-host-runner/Dockerfile:17`. The image is the host-backend
  Forgejo runner's job surface for the Immich→CuratedForest Hugo pipeline: git/git-lfs,
  curl/jq, zstd, python3 (sync tooling), hugo extended, go, **node + netlify-cli@27.29.0**
  (deploys). The forgejo-runner daemon itself is a static ELF harvested from
  `data.forgejo.org/forgejo/runner:13.3.0` — unaffected by the node base.
- The `node22` act label (`charts/forgejo-runner/values.yaml:182`) points at the **baked
  act image** `curatedforest/forgejo-runner:26.11.5` — a different container, NOT this base
  image; disambiguate in the plan so nobody "fixes" the label.
- Repo-wide grep: no other live `library/node` pins (all other hits are historical plan
  folders). No chart values pin node.

### Node 26 facts (sources: nodejs.org v26.0.0 release notes; nodejs/node GitHub releases; nodejs/node CHANGELOG index)

- Released 2026-05-05 as Current; entered **LTS October 2026** as "Lithium", LTS until
  **2029-04** (CHANGELOG index table). Latest 26.x at research time: **26.15.0** (2026-12-09
  security release, 17 CVEs across http2/tls/crypto/fs/net/http/https/permission).
- Node 22 is in Maintenance until **2027-04** and received the same CVE batch on its own
  line (22.24.0 in the changelog index) — so staying on 22 is not an open security hole;
  the bump is lifecycle hygiene + V8/TLS/Undici currency.
- Notable 26.0.0 changes: Temporal enabled by default; **V8 14.6**; **Undici 8**; OpenSSL
  3.5 line; ICU 78.3; NODE_MODULE_VERSION 147. Removals/EOLs: `http.Server.writeHeader()`,
  legacy `_stream_*` modules, DEP0182 crypto, `--experimental-transform-types`; runtime
  deprecations DEP0201/0203/0204, `module.register()`.
- The jump crosses 23/24/25 as well (24 "Krypton" LTS until 2028-04; 23/25 EOL) — cumulative
  breaking surface is the 26.0.0 list plus whatever 24/25 removed along the way.

### Repo-specific risk assessment

| Risk | Assessment |
|---|---|
| netlify-cli@27.29.0 engines | `>=22.13.0`, **open-ended** (npm registry, read 2026-12-14) → Node 26 satisfies; no EBADENGINE failure at `npm install -g`. Runtime behavior on 26 is unverified — the removals (`writeHeader`, `_stream_*`) are the kind a large CLI could trip. **Verification = CI build + one real Hugo-pipeline deploy run.** |
| Native modules | NODE_MODULE_VERSION 147 breaks prebuilt ABI-bound natives; netlify-cli's deps ship prebuilt/optional binaries (esbuild-style), ABI-independent — low risk, same smoke test covers it. |
| Image shape | `26-bookworm-slim` exists (Renovate resolved it); same Debian bookworm userland, same `node` user, `/data` ownership contract unchanged. |
| Test suite | `tests/containers/forgejo-host-runner.sh` **t1 asserts `node:22[-a-z]*`** (lines 89–90) — reddens on the bump; must be re-pinned to `node:26` in the same change (AD-214 re-pin lesson). Note CI does not run this suite, so it will not block a merge — it is a human/discretion leg. |
| Stale comment | Dockerfile lines 33–34 explain the netlify floor against "22.23.4 … while the 22.x line stays at/above 22.13" — goes stale at 26; refresh in the same chunk (comment-slop: the why-comment must stay true). |
| Build lane | `containers/forgejo-host-runner` rides the per-object tag ledger in `.forgejo/workflows/build-containers.yaml`; a merged bump triggers the normal fan. No docker daemon locally — CI-primary per repo law. |
| PR hygiene | PR body warns "Some dependencies could not be looked up" (Dependency Dashboard issue #92 exists) — pre-existing, not caused by this bump; worth a glance but out of scope. |

### Recommendation

**NEEDS REVIEW — mergeable with repo-side legs, not a blind "safe to merge":**

1. Re-pin `tests/containers/forgejo-host-runner.sh` t1 (`node:22` → `node:26`) in the same change.
2. Refresh the Dockerfile lines 33–34 comment (and line 17's base) together.
3. Optionally add the link-only `changelogUrl` packageRule above (schema-validated) so future
   node bumps carry a releases link; if added, re-pin the forgejo-renovate.sh t8 rule count.
4. Merge decision is human/owner-owned; the functional gate is the CI build + one deploy smoke
   of the Hugo pipeline on the rebuilt image.

Upside argues for merging soon-ish (Node 22 hits EOL 2027-04; 26 is Active LTS to 2029-04 and
carries the current CVE fixes); downside is bounded (single-line pin, isolated CI job image,
open-ended engines floor).

## Contradictions / cautions

- PR footer version (44.181.5) vs recorded prod version (45.28.5): the PR body predates the
  current Renovate; mechanics cited are from 45.28.5 source. Immaterial to the recommendation.
- "CHANGELOG.md exists in nodejs/node" is true but **misleading** — it is an index, not a
  fetchable changelog; the viable source is GitHub Releases, and even that is link-only here.

## Adjacent

- The `node22` act label name is historical (points at the act-baked image); a future card
  could rename labels if Node generations ever matter there — out of scope.
- Dependency Dashboard issue #92 ("some dependencies could not be looked up") deserves its own
  look sometime; not this ticket.

## Open questions

- None blocking. (Merge/automerge decision and any `changelogUrl` adoption are owner-owned.)

## Implications for the plan

- Chunks should treat the Dockerfile line, the t1 test re-pin, and the comment refresh as ONE
  atomic change (a split leaves the suite red in between).
- If the planner adopts the `changelogUrl` rule, remember the t8 count re-pin.
- Validation commands: `bash tests/containers/forgejo-host-runner.sh` (t1 green at 26),
  hadolint per t9, `global-renovate validate_config` for any renovate.json edit.