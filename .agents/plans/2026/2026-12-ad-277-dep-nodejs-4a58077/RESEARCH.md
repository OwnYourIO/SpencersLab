# RESEARCH — AD-277: Renovate PR #3 "Update Node.js to 4a58077" (digest-only bump)

Researched 2026-12-16 by the AD-277 research session (worktree
`ad-277-dep-nodejs-4a58077`). Scope per launch: Round 1 changelog-source viability +
Round 2 digest/version analysis + merge recommendation. Prior art: cf-224 RESEARCH.md
(2026-12-14, same dep family, version-bump framing) and the dependency-management skill.
No docker daemon anywhere in this run — every image fact below is a Docker Hub registry-API
read (index → amd64 manifest annotations → config blob), reported as-is (cf-77 discipline).

## TL;DR

- PR #3 is digest-only on the SAME tag `node:26-bookworm-slim`: `28147155…` → `4a580776…`.
  Resolved: old = **node 26.12.1** (built 2026-10-21), new = **node 26.15.0** (built
  2026-12-09). Same node major, same Debian base (bookworm-slim, newer point snapshot).
- The bump is **security-positive**: it carries node v26.13.1 (16 CVEs) and v26.15.0
  (17 CVEs) fixes, both inside the digest window.
- **Recommendation: SAFE TO MERGE.** One repo-side policy finding rides alongside (does
  not block the merge): the standing changelogUrl rule does NOT cover this dep's bare
  `node` packageName — see Round 1 finding 4.
- cf-224's sourceUrl story needed one correction: the label points at docker-node, but
  Renovate's curated map overrides the displayed source to nodejs/node for bare-`node`
  deps; embedding stays blocked either way (tag-family mismatch, verified on 44.181.5).

## Round 1 — External changelog source

### 1. docker-node publishes zero releases — CONFIRMED

`https://api.github.com/repos/nodejs/docker-node/releases` returned `[]` (HTTP 200,
read 2026-12-16). Nothing to fetch or embed from the image's build repo. (cf-224
re-confirmed, not taken on faith.)

### 2. The label-derived sourceUrl — label says docker-node; PR body says nodejs/node

- Both digests' amd64 manifest **annotations** carry
  `org.opencontainers.image.source = https://github.com/nodejs/docker-node.git#<rev>:26/bookworm-slim`
  (old rev `80f02a54…`, new rev `b2c4882e…`). The image **config** `Labels` are `null` on
  both — the provenance lives in manifest annotations, not config labels.
- But PR #3's body renders `([source](https://github.com/nodejs/node))`. Mechanism,
  verified against the **44.181.5** source tree (PR #3's created/updated version, per its
  `<!--renovate-debug:-->` footer): Renovate's curated `lib/data/source-urls.json` maps
  `docker.node` → `https://github.com/nodejs/node`, and `addMetaData`
  (`lib/modules/datasource/metadata.ts:146`) applies it **unconditionally** over the
  label-derived URL whenever the lookup packageName matches the map key. The dockerfile
  manager keeps packageName = the image ref minus tag/digest, so `FROM node:…` →
  packageName `node` → map hit → nodejs/node.
- Contrast PR #91 (cf-224's version bump): its Dockerfile pin is fully-qualified
  (`containers/forgejo-host-runner/Dockerfile:17` `FROM docker.io/library/node:26-bookworm-slim`),
  packageName `docker.io/library/node` → map key `node` misses → the label-derived
  docker-node URL is what PR #91's body showed. cf-224's "the body shows docker-node"
  was right **for its dep form only**; for PR #3's bare form the displayed source is
  nodejs/node.
- Consequence: for PR #3 the changelog source Renovate would fetch IS nodejs/node
  (which has releases), but embedding still fails — see 3.

### 3. Tag-vs-version mismatch blocks embedding — CONFIRMED on 44.181.5

- Docker versioning (`lib/modules/versioning/docker/index.ts`, 44.181.5)
  `valueToVersion('26-bookworm-slim')` → `26` (splits at `-`).
- Changelog matching (`lib/workers/repository/update/pr/changelog/release-notes.ts`,
  44.181.5): `getExactReleaseMatch` needs `r.tag.endsWith(version)` plus a
  name-pattern regex; nodejs/node tags are `v26.13.0`…`v26.15.0` — none ends with `26`.
  Fallback comparisons `r.tag === '26' | 'v26' | gitRef | 'v'+gitRef` all miss.
  → no Release Notes section, even with the curated sourceUrl pointing at nodejs/node.
  (The skill's 45.28.5 matcher citation differs slightly in shape — it lists a
  `tag.endsWith(version)` path — same outcome; claims above are grounded in 44.181.5,
  the version that actually built PR #3.)
- Digest-only updates make this moot anyway: there is **no version change** to anchor
  notes to (`currentValue` stays `26-bookworm-slim`). Link-only is the honest ceiling.

### 4. The standing rule exists — but does NOT cover this dep (contradicts plan Q5)

- Existence: CONFIRMED — `renovate.json` line ~601, `matchPackageNames:
  ["docker.io/library/node"]`, link-only `changelogUrl: https://github.com/nodejs/node/releases`
  (cf-224 C02). The plan's Commands grep (`'"docker.io/library/node"'`) passes.
- Coverage: REFUTED for PR #3's dep. `global-renovate test_package_rules` (Renovate's
  real matchers, 44.181.5 bundle, read 2026-12-16) on the existing rule:
  - packageName `node` (bare — PR #3's form, `containers/renovate-mcp/Dockerfile:21`):
    **no match** (`decidedBy: matchPackageNames`, unmatched).
  - packageName `docker.io/library/node` (PR #91's form): matches.
  So PR #3's dep carries no changelog link, and the standing add-changelog-rule policy
  (dependency-management skill: "no rule at all → add the validated packageRule, no
  question") is NOT satisfied for this dep. This is the AD-214 lesson in reverse: the
  cf-224 rule was written for the qualified form seen in PR #91; the bare form used by
  `containers/renovate-mcp/Dockerfile:21` and `containers/gpt-researcher-frontend/Dockerfile:17`
  is uncovered.
- Fix shape (for coord/planner to route, NOT executed here — the plan scoped out
  renovate.json edits): extend the existing rule's `matchPackageNames` to also list
  `node`, ideally guarded with `matchDatasources: ["docker"]` so a hypothetical npm
  package named `node` is not swept in. Rule COUNT stays the same (extension, not a
  new rule), so the `tests/services/forgejo-renovate.sh` t8 count re-pin should NOT
  fire — verify at implement time.

### 5. What a digest bump's "changelog" honestly is

No version change to anchor to; the honest content is:
- **docker-node commit range** `80f02a54…` → `b2c4882e…` — 55 commits
  (`api.github.com/repos/nodejs/docker-node/compare/…`, read 2026-12-16). The four that
  matter for this tag: `34e1b0030b` feat v26.13.0, `1274f3ee37` feat v22.23.5/v24.22.3/
  **v26.13.1**, `124c15078a` Update v24.23.0/**v26.14.0**, `b2c4882ec2` **[security]**
  v22.24.0/v24.24.0/**v26.15.0**; the rest are CI/dev-dep churn and an Alpine 3.25
  addition (irrelevant to bookworm-slim).
- **node runtime inside each digest**: 26.12.1 → 26.15.0 (config-blob `Env`
  `NODE_VERSION`).
- **Debian base inside each digest**: `debian:bookworm-slim` both sides; base snapshot
  moved 2026-10-20T21:32:55Z → 2026-11-23T00:00:00Z (base-layer provenance lines +
  `org.opencontainers.image.base.digest` `ec31d744…` → `311f7a19…`). Point movement
  within Debian 12, no major movement.

## Round 2 — Version-change analysis

### What the two digests are (Docker Hub registry API, read 2026-12-16)

Both index digests are OCI image indexes (linux amd64/arm64/ppc64le + attestation
entries). Resolved via amd64 manifest annotations + config blob:

| | old `sha256:28147155…` | new `sha256:4a580776…` |
|---|---|---|
| node runtime | **26.12.1** | **26.15.0** |
| image built | 2026-10-21T11:34Z | 2026-12-09T17:24Z |
| docker-node rev | `80f02a54…` | `b2c4882e…` |
| Debian base | bookworm-slim, snapshot 2026-10-20 | bookworm-slim, snapshot 2026-11-23 |
| config Labels | null | null |

Same tag `26-bookworm-slim`, same node major (26 "Lithium", Active LTS to 2029-04 per
cf-224's grounded nodejs.org read), same Debian major.

### Node releases between the digests (nodejs/node GitHub Releases API, read 2026-12-16)

- v26.13.0 (2026-10-28): LTS transition ("Lithium"), metadata-only beyond 26.12.1.
- **v26.13.1 (2026-11-11): security release — 16 CVEs** (http2 stream handling, TLS
  resumption/SNI/mTLS, remotely-reachable TLS server crash; 9 High, 7 Medium).
- v26.14.0 (2026-11-30): feature release (child_process `subprocess.timedOut`, fs
  `mkstemp()`, http body-span batching); no CVEs in its body.
- **v26.15.0 (2026-12-09): security release — 17 CVEs** (http2 FileHandle/GOAWAY, TLS
  renegotiation/IPv6 identities/PSK resumption, crypto PEM parsing, fs job hardening,
  net blockList; 4 High, 13 Medium).
Net: the bump picks up **33 CVE fixes across two security releases**. cf-224's
2026-12-09 "17 CVEs" fact re-confirmed here independently.

### Blast radius in THIS repo

- Single pin: `containers/renovate-mcp/Dockerfile:21`. `grep -rn 28147155 containers/
  tests/ services/` → that line only (nothing in tests re-pins the digest).
- Consumers pin the BUILT image `ghcr.io/ownyourio/renovate-mcp:v84` —
  `services/dev/prod/values.yaml:334,368`, `services/gpu/prod/values.yaml:1676,1710`
  (grep-verified 2026-12-16). They are **unaffected** by a base-digest change until the
  merge triggers the forge build lane and mints the next `v<run>` tag.
- The MCP server's behavior contract: node major stays 26 (26.12.1 → 26.15.0). The
  Dockerfile's assumptions hold on both digests — `node` user at uid/gid 1000 present in
  both configs' history (`groupadd`/`useradd` lines), glibc bookworm userland retained
  (the reason for Debian over Alpine: re2/better-sqlite3). The image's own
  `apt-get install git ca-certificates` and `npm install -g renovate-mcp@1.4.11 supergateway@4.0.0` layer
  are unaffected by the base digest.
- PR hygiene: base is stale (`5cb0edcc` vs main tip at plan time) but `mergeable: true`;
  posting the comment needs no rebase.

### Recommendation (cf-207 vocabulary)

**SAFE TO MERGE.** Digest patch within the same tag and node major; carries two node
security releases (33 CVE fixes); no config surface changes; consumers pinned to the
built image are untouched until rebuild. The Round-1 rule-coverage finding is a
standing-policy item for coord to route separately — it does not gate this merge.
Merge itself stays human/owner-owned.

## Contradictions / cautions

- **cf-224 vs live PR #3 on sourceUrl**: cf-224 said the body's `[source]` shows
  docker-node; PR #3's body shows nodejs/node. Both true for their own dep forms
  (qualified vs bare packageName + the curated `source-urls.json` override). Weighed:
  the live PR #3 body + 44.181.5 source is authoritative for this card.
- **Plan Q5 assumption refuted**: "the existing link-only rule already satisfies the
  standing policy" — the rule exists (grep passes) but does not match this dep's bare
  `node` packageName (test_package_rules). The plan's grep gate was necessary-but-not-
  sufficient. Coord decides whether to route a rule extension now or defer.
- **Renovate version skew**: PR #3 footer says 44.181.5 (created/updated); the skill's
  mechanics notes cite 45.28.5. Every mechanics claim above names 44.181.5 — the
  version that actually built PR #3 — and was checked in a shallow clone of tag
  `44.181.5` (the 45.28.5 matcher citation in the skill differs in shape, same outcome).

## Adjacent

- `containers/gpt-researcher-frontend/Dockerfile:17` also pins bare `FROM
  node:26-bookworm-slim` (no digest) — same uncovered-dep form; a `node`-matching rule
  would cover it too. Out of scope here.
- Renovate's docker releaseTimestamp caveat (44.181.5 source note): digests inherit the
  tag's `tag_last_pushed`, so digest age reads newer than reality — cosmetic, no action.

## Open questions

- None blocking. Rule-extension routing (extend existing rule vs defer) is coord/planner
  territory; merge decision is owner-owned.

## Sources (all read 2026-12-16)

- Docker Hub registry API (`registry-1.docker.io/v2/library/node`): index/manifest/
  config blobs for `sha256:28147155…` and `sha256:4a580776…` (annotations, base
  digests, NODE_VERSION env, history lines).
- https://api.github.com/repos/nodejs/docker-node/releases (empty),
  https://api.github.com/repos/nodejs/docker-node/compare/80f02a54...b2c4882e (55 commits).
- https://api.github.com/repos/nodejs/node/releases (+ tag bodies for v26.13.0/13.1/14.0/15.0).
- Renovate source tree at tag `44.181.5` (shallow clone): `lib/data/source-urls.json`,
  `lib/modules/datasource/metadata.ts`, `lib/modules/datasource/docker/index.ts`,
  `lib/modules/versioning/docker/index.ts`,
  `lib/workers/repository/update/pr/changelog/release-notes.ts`,
  `lib/modules/manager/dockerfile/extract.ts`.
- `global-renovate test_package_rules` (inline configContent, bare vs qualified packageName).
- readonly-forgejo: PR #3 body/diff, PR #91 body.
- Repo greps: `renovate.json` rule (line ~601), `containers/*/Dockerfile` FROM lines,
  `services/{dev,gpu}/prod/values.yaml` v84 pins, digest-pin grep.

## Implications for the plan

- C01's comment must state the Round-1 finding as measured: rule EXISTS but does not
  cover the bare `node` dep; present the extension shape as a coord-routed option, not
  an asserted fix (the plan scoped out renovate.json edits).
- The comment's recommendation line is **safe to merge**, with the 33-CVE-fix upside
  and the untouched-v84-consumers risk line.
- All mechanics claims in the comment name 44.181.5 as the verified version.