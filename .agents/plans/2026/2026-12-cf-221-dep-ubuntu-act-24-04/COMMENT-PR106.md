# Dependency research — PR #106

**PR:** https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/106
**Dependency:** `ghcr.io/catthehacker/ubuntu:act-24.04`, digest `7bf3a8a` → `b619571`

Findings from the changelog-source investigation and the version-change analysis behind this digest bump.

## Round 1 — external changelog source

**Verdict: no viable external changelog source exists.** There is nothing for Renovate to fetch.

- The upstream repo `catthehacker/docker_images` (github.com) is public but has **zero GitHub releases, zero tags, and no CHANGELOG/RELEASES file** — its last code commit is 2026-10-23. The de facto changelog is the commit history itself.
- The images' OCI source label is **malformed**: `org.opencontainers.image.source: https://github.com/catthehacker/catthehacker/docker_images` — a doubled-owner URL that 404s. This is an upstream build bug: the Dockerfile LABEL template `github.com/${BUILD_OWNER}/${BUILD_REPO}` receives `IMAGE_LABEL_REPO=${{ github.repository }}`, which already includes the owner. Renovate derives its source URL from that label, so any auto-derivation lands on a dead URL — and Renovate's curated `source-urls.json` has no catthehacker entry.
- This dependency is pinned **by digest**, and a digest update changes no version — so even with a working source URL the changelog fetcher has no version to match releases against. The repo's renovate config already encodes this class correctly: the `matchUpdateTypes: ["digest"] → fetchChangeLogs: "off"` rule is the structurally right documentation of digest-only updates, not a misconfiguration.

The one honest gap-filler is a **link-only `changelogUrl`** rule pointing at the upstream commit history (`https://github.com/catthehacker/docker_images/commits/master`). `changelogUrl` renders a `[changelog]` link in the PR body unconditionally — no lookup, no fetch, zero regression risk. The rule has been adopted in this repo as part of the same dependency ticket (C02), so future PRs for this dep carry the link; the PR itself still needs no config change. A `sourceUrl` override to the corrected repo URL was assessed and rejected — it would fix the dead link in the PR body but buy nothing, since there are no releases or tags to fetch.

## Round 2 — what changed between `7bf3a8a` and `b619571`

Three changes, each traced to its source (config-blob comparison of the two digests):

1. **Refreshed base layer.** The act image builds on a `base-24.04` layer built `FROM buildpack-deps` (noble), re-pulled by the upstream weekly scheduled rebuild — so every apt package in the base layers picked up ≈3.5 weeks of Ubuntu noble updates, security included. (Image config `created` 2026-11-15 → 2026-12-08.)
2. **One apt package added: `libcrypt-dev`.** Provenance chased to ground: it is not in the `actions/runner-images` toolset (checked at three relevant commits, zero hits), it comes from docker-library/buildpack-deps commit `5b1345eb26` (2026-12-01, "Add `libcrypt-dev` explicitly (#172)") — squarely inside the build window. Additive dev-header package; nothing removed.
3. **Node tool cache 24.22.3 → 24.23.0.** `act.sh` resolves the latest `v24.x` from nodejs.org at build time; v24.23.0 was released 2026-11-30. Node 20 remains installed alongside.

**What did NOT change:** the upstream build-script revision is identical in both configs (`b84b223`) — zero script-level changes; no apt package or tool removed; identical history shape (38 entries, 32 empty). The security posture improves: the refreshed layers carry the base-OS/security updates and nothing regresses.

## Risk assessment

- **No configuration-breaking change** — additive-only delta, identical build shape; the Dockerfile's `COPY --from` tool stages and version-assert steps are unaffected.
- The pinned digest **equals the live `act-24.04` tag head** (GHCR `docker-content-digest` verified), so the PR is current.
- `tests/containers/forgejo-runner.sh` t1 accepts any 64-hex digest pin — **no test re-pin needed**.
- **Runtime effect is deferred by design:** merging moves only the build input. Jobs see the new base only after `build-containers` rebuilds `containers/forgejo-runner` and the chart label pin is hand-bumped — owner/CI legs, no immediate behavior change to monitor.
- The PR reports `mergeable: true`; the branch sits on an older main but the changed line is untouched there, so a squash merge applies cleanly.

## Recommendation

**SAFE TO MERGE.** No configuration-breaking change, additive-only delta, current digest, test-safe.

Strategic context (not a merge gate): the Gitea core team has declared `catthehacker/ubuntu` unmaintained (last feature commit 2026-10-23) while the weekly scheduled rebuilds continue, and successor runner images (`act-26.04`-line tags) now exist upstream. A future base migration is a strategy consideration, irrelevant to this digest bump.
