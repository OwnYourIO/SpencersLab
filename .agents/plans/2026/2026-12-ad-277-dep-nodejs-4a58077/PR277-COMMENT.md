# Research findings — PR #3: Node.js digest bump on `node:26-bookworm-slim`

Research comment for https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/3, composed from the AD-277 dependency-research run, 2026-12-16. Every image fact is a Docker Hub registry-API read (no docker daemon in the research environment), reported as-is.

## Recommendation: SAFE TO MERGE

This PR is digest-only on the same tag `node:26-bookworm-slim`: `sha256:28147155…` → `sha256:4a580776…`. The digests resolve to node **26.12.1 → 26.15.0** — same node major (26), same Debian base (bookworm-slim). The bump carries **33 node CVE fixes across two security releases** (v26.13.1, v26.15.0); no configuration surface changes; the repo's consumers pin the built image (`ghcr.io/ownyourio/renovate-mcp:v84`) and are untouched until the merge triggers a rebuild. The Round-1 rule-coverage finding below rides a sibling change on the research branch and does not gate this merge. The merge decision itself stays human-owned.

## Round 1 — external changelog source

**Verdict: no viable embedded-changelog source; link-only is the honest ceiling, and this PR's dep form currently has no changelog link at all.**

1. **docker-node publishes zero releases.** `api.github.com/repos/nodejs/docker-node/releases` returns `[]` (read 2026-12-16). Nothing to fetch or embed from the image's build repo.

2. **The displayed source is nodejs/node, not the label's docker-node — verified against Renovate 44.181.5**, the version that created and updated this PR (per its debug footer). Both digests' manifest annotations carry `org.opencontainers.image.source = https://github.com/nodejs/docker-node.git#<rev>:26/bookworm-slim`, but Renovate's curated `lib/data/source-urls.json` maps the bare package name `node` → `https://github.com/nodejs/node`, and `addMetaData` (`lib/modules/datasource/metadata.ts`, 44.181.5) applies that map unconditionally over the label-derived URL when the packageName matches. The dockerfile manager derives packageName `node` from `FROM node:…`. The fully-qualified `docker.io/library/node` form misses that map key — which is why PR #91's body showed the label-derived docker-node URL while this PR's shows nodejs/node. Both observations are true for their own dep form.

3. **Embedding stays blocked even with nodejs/node as the source — verified against 44.181.5.** Docker versioning (`lib/modules/versioning/docker/index.ts`) reduces `26-bookworm-slim` to `26`; nodejs/node's release tags (`v26.13.0`…`v26.15.0`) match no path of the 44.181.5 changelog matcher (`lib/workers/repository/update/pr/changelog/release-notes.ts`), so no Release Notes section renders. For a digest-only update this is moot anyway: there is no version change to anchor notes to (`currentValue` stays `26-bookworm-slim`). (The dependency-management skill's notes cite 45.28.5's matcher, which differs slightly in shape — same outcome; every mechanics claim above names 44.181.5, the version that built this PR.)

4. **Rule-coverage gap — measured, not assumed.** The repo's standing link-only rule exists: `renovate.json` carries `matchPackageNames: ["docker.io/library/node"]` with `changelogUrl: https://github.com/nodejs/node/releases`, and the existence grep passes. But it does **not** cover this dep: `global-renovate test_package_rules` (Renovate's real matchers, 44.181.5 bundle, read 2026-12-16) shows packageName `node` (bare — this PR's form, `containers/renovate-mcp/Dockerfile:21`) is **unmatched** (`decidedBy: matchPackageNames`), while `docker.io/library/node` matches. So this PR's dep carries no changelog link. The fix — extend the existing rule in place to also list `node`, guarded with `matchDatasources: ["docker"]` so a hypothetical npm package named `node` stays out — ships on the research run's ticket branch as chunk **C02** (in-place extension; the rule count stays 41, no suite re-pin). `containers/gpt-researcher-frontend/Dockerfile:17` pins the same bare form and is covered by the extended rule too; no work item rides it here.

5. **What a digest bump's "changelog" honestly is:** the docker-node commit range `80f02a54…` → `b2c4882e…` — 55 commits, four of which matter for this tag: `34e1b0030b` feat v26.13.0, `1274f3ee37` feat v26.13.1 (security), `124c15078a` Update v26.14.0, `b2c4882ec2` [security] v26.15.0. The rest is CI/dev-dep churn and an Alpine 3.25 addition irrelevant to bookworm-slim.

## Round 2 — what the two digests are

Resolved via Docker Hub registry API (index → amd64 manifest annotations → config blob), read 2026-12-16:

| | old `sha256:28147155…` | new `sha256:4a580776…` |
|---|---|---|
| node runtime | 26.12.1 | 26.15.0 |
| image built | 2026-10-21T11:34Z | 2026-12-09T17:24Z |
| docker-node rev | `80f02a54…` | `b2c4882e…` |
| Debian base | bookworm-slim, snapshot 2026-10-20 | bookworm-slim, snapshot 2026-11-23 |

**Node releases between the digests** (nodejs/node GitHub Releases API, read 2026-12-16):

- v26.13.0 (2026-10-28): LTS transition ("Lithium"); metadata-only beyond 26.12.1.
- **v26.13.1 (2026-11-11): security release — 16 CVEs** (http2 stream handling, TLS resumption/SNI/mTLS, remotely-reachable TLS server crash; 9 High, 7 Medium).
- v26.14.0 (2026-11-30): feature release (`child_process` `subprocess.timedOut`, fs `mkstemp()`, http body-span batching); no CVEs in its body.
- **v26.15.0 (2026-12-09): security release — 17 CVEs** (http2 FileHandle/GOAWAY, TLS renegotiation/IPv6 identities/PSK resumption, crypto PEM parsing, fs job hardening, net blockList; 4 High, 13 Medium).

Net: **33 CVE fixes across two security releases**. The Debian base is unchanged as a major — `debian:bookworm-slim` both sides; the point snapshot moved within Debian 12 (base-layer provenance plus `org.opencontainers.image.base.digest` `ec31d744…` → `311f7a19…`).

## Blast radius in this repo

- Single live pin: `containers/renovate-mcp/Dockerfile:21`. `grep -rn 28147155 containers/ tests/ services/` hits that line only — nothing in tests re-pins the digest.
- Consumers pin the built image `ghcr.io/ownyourio/renovate-mcp:v84` (`services/dev/prod/values.yaml:334,368`, `services/gpu/prod/values.yaml:1676,1710`, grep-verified 2026-12-16). They are unaffected by a base-digest change until the merge triggers the forge build lane and mints the next tag.
- The MCP server's behavior contract holds on both digests: node major stays 26; the `node` user (uid/gid 1000) is present in both image configs' history; the glibc bookworm userland is retained (the reason for Debian over Alpine: re2/better-sqlite3); the image's own `apt-get`/`npm install` layers are unaffected by the base digest.
- PR hygiene: the PR base is stale (`5cb0edcc` vs main tip at plan time) but `mergeable: true`; posting this comment needs no rebase.

## Recommendation (restated)

**Safe to merge.** Digest patch within the same tag and node major; carries two node security releases (33 CVE fixes); no config surface changes; v84-pinned consumers are untouched until rebuild. The Round-1 rule-coverage finding is a standing-policy item riding the research branch's C02 extension — it does not gate this merge. Merge stays human-owned.

## Sources (all read 2026-12-16)

- Docker Hub registry API (`registry-1.docker.io/v2/library/node`): index/manifest/config blobs for both digests — annotations, base digests, `NODE_VERSION` env, history lines.
- `api.github.com/repos/nodejs/docker-node/releases` (empty); `…/compare/80f02a54...b2c4882e` (55 commits); `api.github.com/repos/nodejs/node/releases` (+ bodies for v26.13.0/13.1/14.0/15.0).
- Renovate source tree at tag `44.181.5` (shallow clone): `lib/data/source-urls.json`, `lib/modules/datasource/metadata.ts`, `lib/modules/datasource/docker/index.ts`, `lib/modules/versioning/docker/index.ts`, `lib/workers/repository/update/pr/changelog/release-notes.ts`, `lib/modules/manager/dockerfile/extract.ts`.
- `global-renovate test_package_rules` (inline configContent; bare vs qualified packageName).
- `readonly-forgejo`: PR #3 body/diff, PR #91 body.
- Repo greps: `renovate.json` rule, `containers/*/Dockerfile` FROM lines, `services/{dev,gpu}/prod/values.yaml` v84 pins, digest-pin grep.