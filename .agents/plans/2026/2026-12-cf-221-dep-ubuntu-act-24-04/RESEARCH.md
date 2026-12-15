# RESEARCH — AD-221 / cf-221-dep-ubuntu-act-24-04

Renovate PR #106: `ghcr.io/catthehacker/ubuntu:act-24.04` digest `7bf3a8a` → `b619571`
(branch `renovate/ghcr.io-catthehacker-ubuntu-act-24.04`, base main `4c9c745a`,
Renovate 44.181.5 per the PR debug footer [S2]).

## TL;DR

- **Round 1: no viable external changelog source exists.** Upstream `catthehacker/docker_images` has zero GitHub releases, zero tags, no CHANGELOG file, and its OCI source label is malformed (404 URL); Renovate's curated source-urls list has no entry. The repo's existing digest-class rule (`fetchChangeLogs: "off"`) is structurally correct; the only gap-filler is a link-only `changelogUrl` rule pointing at the upstream commit history (config snippet below, with the rule-count re-pin law flagged).
- **Round 2: the bump is additive and safe.** Between the two digests: refreshed buildpack-deps/noble base layer (≈3.5 weeks of Ubuntu noble updates, incl. security), one apt package added (`libcrypt-dev`, buildpack-deps PR #172, 2026-12-01), node tool cache 24.22.3 → 24.23.0. Zero removals, identical build-script revision, no config-breaking change. **Recommendation: safe to merge.**
- The pinned digest is the live tag head (verified against GHCR this session), and the repo's container test accepts any 64-hex digest — no test re-pin needed.

## Round 1 — external changelog source for `ghcr.io/catthehacker/ubuntu:act-24.04`

### What upstream looks like (all verified 2026-12-14)

1. **Repo accessible, code frozen, no release machinery.** `catthehacker/docker_images` is public, not archived, last commit `b84b223032` (2026-10-23, "Add Ubuntu 26.04 support and retire arm/v7 builds (#167)"). GitHub API: `releases` → `[]`, `tags` → `[]`; root tree has no CHANGELOG/RELEASES file (only README, LICENCE/LICENSE, build.ps1, linux/, .github/) [S5][S6].
2. **The de facto changelog is the commit history + README policy.** The README's "When updates will be applied to images" section is the closest thing to a changelog policy: packages change when needed for actions to work, plus GHCR/Actions/act maintenance [S7]. The images themselves are rebuilt on a weekly schedule (`.github/workflows/build-ubuntu.yml`, `cron: 0 12 */7 * *`), so the commit history of the *image* (via registry config blobs) carries more change signal than the repo's commit history, which is frozen [S8].
3. **The OCI source label is broken.** Both image configs carry `org.opencontainers.image.source: https://github.com/catthehacker/catthehacker/docker_images` — a doubled-owner URL that 404s (verified). Root cause is upstream: the Dockerfile LABEL template is `github.com/${BUILD_OWNER}/${BUILD_REPO}` while the workflow sets `IMAGE_LABEL_REPO: ${{ github.repository }}` (which already includes the owner) [S9][S10]. Renovate's docker datasource derives `sourceUrl` from that label, so any auto-derivation lands on a dead URL; Renovate's curated `lib/data/source-urls.json` (45.28.5) has **no catthehacker entry** [S11].
4. **Digest-only updates have nothing to match anyway.** This dep is pinned by digest (`containers/forgejo-runner/Dockerfile:70` [S1]); a digest update changes no version, so the changelog fetcher has no version to match against releases — the repo's renovate.json already encodes this class: `matchUpdateTypes: ["digest"] → fetchChangeLogs: "off"` (renovate.json:543–549, "Digest-only updates change no version, so the changelog fetcher returns early") [S12]. In 45.28.5 source, `embedChangelogs` filters upgrades by `fetchChangeLogs === stage` and `getChangeLogJSON` is the only embed path [S13] — the repo's structural "off" is the correct documentation of this class, not a misconfiguration.

### Verdict + concrete config that fills (part of) the gap

**No fetched/embedded changelog is possible** — there is no source to fetch from. The one honest improvement is the AD-218 link-only pattern: `changelogUrl` renders unconditionally in the PR body's updates table (verified in 45.28.5 `lib/workers/repository/update/pr/body/index.ts` `massageUpdateMetadata`: `changelogUrl` → `[changelog](...)` link, independent of `fetchChangeLogs` and of any version matching [S14]), pointing at the upstream commit history — the de facto changelog:

```json
{
  "description": "AD-221: catthehacker/ubuntu act images carry a malformed OCI source label (github.com/catthehacker/catthehacker/docker_images, 404 — upstream workflow bug: IMAGE_LABEL_REPO=${{ github.repository }} doubles the owner) and Renovate's curated source-urls list has no entry; the upstream repo publishes zero releases/tags and no CHANGELOG, and digest-only updates change no version, so embedded notes are unreachable. Link the upstream commit history (the de facto changelog, weekly scheduled rebuilds) link-only — zero lookup impact.",
  "matchDatasources": ["docker"],
  "matchPackageNames": ["ghcr.io/catthehacker/ubuntu"],
  "changelogUrl": "https://github.com/catthehacker/docker_images/commits/master"
}
```

**Re-pin law if adopted:** `tests/renovate/forgejo-move-config.sh:210` and `tests/renovate/chart-yaml-legs.sh:237` both pin `packageRules` at exactly 34 entries — a new rule must re-pin both counts in the same wave (the AD-214 lesson; the suite reds out otherwise) [S15]. Whether to adopt this rule at all is the planner's/owner's call; the PR itself needs no config change.

Note: a `sourceUrl` override to `https://github.com/catthehacker/docker_images` would fix the dead link in the PR body but buys **nothing** for notes (no releases/tags/changelog to fetch) and interacts with the digest-class rule for no gain — not recommended beyond the changelogUrl link.

## Round 2 — what changed between `7bf3a8af…d721` and `b619571…8a006`

### Method and provenance chain

The two index digests resolve (GHCR anonymous probes, amd64 children) to config blobs `9e595a93…` (old) and `dfed53d1…` (new) [S3][S4]. Config-blob comparison is the authoritative content diff (history commands, env, labels, layer digests):

| | old `7bf3a8af…` | new `b619571…` |
|---|---|---|
| image config `created` | 2026-11-15T18:53:30Z | 2026-12-08T23:36:56Z |
| `org.opencontainers.image.version` | 20261115 | 20261208 |
| `org.opencontainers.image.revision` | `b84b223` | `b84b223` (**identical**) |
| node on PATH (`/opt/acttoolcache/node/…`) | **24.22.3** | **24.23.0** |
| base layer (ADD file hash) | `3c41cdb0…` | `99999b00…` (refreshed) |
| history structure | 38 entries (32 empty) | 38 entries (32 empty) — **identical shape** |
| apt package lists | 3 lines | same 3 lines; **one token added: `libcrypt-dev`**, nothing removed |

Layer sizes (amd64): 31.70→31.70 MB, 13.99→16.52, 49.51→47.05, 189.35→194.60, 293.33→294.65 MB; only the final 34-byte layer is byte-identical [S3].

### The three changes, each traced to its source

1. **Refreshed base layer** — the act image builds on `ghcr.io/catthehacker/ubuntu:base-24.04`, itself built `FROM buildpack-deps` (build-ubuntu.yml `build-base` job, `FROM_IMAGE: buildpack-deps`) [S8]. The weekly scheduled rebuild re-pulled buildpack-deps:noble, so every apt package in the base layers picked up noble-updates point releases (this is where the ≈3.5 weeks of OS/security updates ride — the upside of the bump).
2. **`libcrypt-dev` added** — provenance chased to ground: it is *not* in `actions/virtual-environments` toolset-2404.json at any relevant sha (checked 021614ee6c/2026-10-14, c68f528d24/2026-12-01, cbe39fd280/2026-12-07 — zero `crypt` hits in all three arrays) [S16]; it comes from **buildpack-deps itself**: `ubuntu/noble/Dockerfile` line 23 lists `libcrypt-dev`, added explicitly in docker-library/buildpack-deps commit `5b1345eb26` (2026-12-01, "Add `libcrypt-dev` explicitly (#172)") — squarely inside the build window [S17]. Additive dev-header package; no consumer removal.
3. **Node tool cache 24.22.3 → 24.23.0** — `act.sh` resolves the latest `v24.x` from `nodejs.org/download/release/index.json` at build time (lines 129–133) [S18]; nodejs.org records v24.22.3 released 2026-11-10 and v24.23.0 released 2026-11-30 [S19]. The node-24 default on PATH tracks the newer point release; node 20 remains installed alongside (workflow `NODE: '20 24'`).

**What did NOT change:** the upstream build-script revision is identical in both configs (`b84b223`, the 2026-10-23 commit) — zero script-level changes; no apt package removed; no tool inventory change (git/git-lfs, jq, python3, node 20+24, yq, docker CLI+buildx+compose all inherited per the repo's no-regression-law contract [S1][S7]); the repo's own helm/cr/coder bakes are COPY --from stages untouched by the base [S1].

### Risk assessment for this repo's usage

- **Config-breaking changes: none.** Additive-only package delta; identical build shape; the Dockerfile's `COPY --from` tool stages and version-assert RUN are unaffected; `tests/containers/forgejo-runner.sh` t1 accepts any `@sha256:<64-hex>` act-24.04 pin (lines 158–163) — **no test re-pin needed** [S20].
- **The PR is current and clean.** The pinned digest equals the live `act-24.04` tag head (`docker-content-digest` = `b61957198ea9…` verified) [S4]; the diff is the single FROM line. The branch sits on an older main (diff context still shows helm 3.22.1/coder 2.39.5) but reports `mergeable: true` — the changed line is untouched on main, so a squash merge applies cleanly; a rebase is cosmetic (and any force-push of the feature branch is user-owned per repo law).
- **Runtime effect is deferred by design:** merging moves only the build input. Jobs see the new base only after `build-containers` rebuilds `containers/forgejo-runner` and the chart label pin (`git.spencerslab.com/curatedforest/forgejo-runner:<calendar>`) is hand-bumped (AGENTS.md manual-bump law) — no immediate behavior change to monitor.
- **Security posture improves:** ~3.5 weeks of noble base updates ride in the refreshed layers; nothing regresses.
- **Strategic context (not a merge gate):** the Gitea core team declares `catthehacker/ubuntu` unmaintained (last feature commit 2026-10-23; scheduled rebuilds continue) and their successor runner images are buildpack-deps-derived with `act-26.04`-line tags now published upstream (`act-latest` = `act-26.04`) [S21][S7]. A future base migration is an owner-strategy decision, irrelevant to this digest bump.

### Recommendation

**SAFE TO MERGE.** No configuration-breaking change, additive-only delta, current digest, test-safe. The Dockerfile's own law — "refreshing the digest is a deliberate, upstream-verified edit" [S1] — is satisfied by this investigation.

## Contradictions and how to weigh them

1. **"Unmaintained" (Gitea blog, 2026-10-22) vs. actively rebuilt image.** Both true: the repo's code is frozen (last commit 2026-10-23) while the weekly scheduled rebuild continues (cron verified in build-ubuntu.yml; fresh 2026-12-08 build observed). Weigh: the image still tracks base-OS updates, so the digest bump remains meaningful; long-term, the unmaintained status is a migration consideration, not a merge blocker.
2. **Stale prior note:** cf-166's EXPLORE recorded PR #106 as `7bf3a8a→ec71379` [S22]. The live tag head has moved on since (Renovate updates the PR); current truth is `b619571` (PR body + live GHCR probe agree). Weigh: live probe wins.
3. **libcrypt-dev origin — resolved, not a live contradiction:** first plausible source (actions/virtual-environments toolset) was checked and refuted with evidence; the real source is buildpack-deps #172. Recorded so no later agent re-chases it.

## Adjacent

- The PR body carries Renovate's "Some dependencies could not be looked up" warning pointing at the Dependency Dashboard (issue #92) — pre-existing, unrelated to this dep's lookup (which succeeded).
- If the changelogUrl rule is adopted, remember the two 34-count re-pins [S15]; and the dependency-management skill's rule-count lesson applies verbatim.

## Implications for the plan

- Chunk scope is a one-line digest swap + (optionally) a renovate.json changelogUrl rule with dual count re-pins; no test edits required.
- Validation per repo law: `tests/containers/forgejo-runner.sh` (t1 digest-shape gate passes as-is); no chart render impact (the chart label pin is untouched by this dep).
- Merge decision is human-owned (Finished stays human-owned; coord posts the summary).

## Open questions

1. Adopt the link-only `changelogUrl` rule (with the 34-count re-pin wave), or leave the digest class as-is (`fetchChangeLogs: off` already documents it)? Planner/owner call — the PR does not need it.
2. None blocking.

## Sources

- [S1] `containers/forgejo-runner/Dockerfile:70` (this worktree) — the pin `ghcr.io/catthehacker/ubuntu:act-24.04@sha256:7bf3a8af…d721`; header law "the digest below is the authority … refreshing the digest is a deliberate, upstream-verified edit"; COPY --from tool stages (helm/cr/coder).
- [S2] readonly-forgejo `get_pull_request_by_index` + `get_pull_request_diff` on CuratedForest/SpencersLab#106 — title/digest table `7bf3a8a → b619571`, Renovate 44.181.5 debug footer, base main `4c9c745a`, `mergeable: true`, single-line diff, stale-branch context (helm 3.22.1/coder 2.39.5).
- [S3] GHCR registry probes (anonymous token, Accept-header manifest GETs): index digests + per-arch children (old amd64 `d2fabb2c…`, new amd64 `13c3a473…`), layer digest/size lists, config blob digests `9e595a93…`/`dfed53d1…`.
- [S4] GHCR `docker-content-digest` header for tag `act-24.04` = `sha256:b61957198ea993423a935a2014dae245f26deaa90cc60834baab074910e8a006` — the PR's target is the live tag head.
- [S5] GitHub API `repos/catthehacker/docker_images` — public, `archived: false`, `pushed_at: 2026-10-23T17:15:59Z`.
- [S6] GitHub API releases (`[]`), tags (`[]`), root contents (no CHANGELOG/RELEASES); commits list — last commit `b84b223032` 2026-10-23 "Add Ubuntu 26.04 support and retire arm/v7 builds (#167)".
- [S7] `https://raw.githubusercontent.com/catthehacker/docker_images/master/README.md` — "When updates will be applied" policy; tag family incl. `act-26.04`, `act-latest` = `act-26.04`.
- [S8] `.github/workflows/build-ubuntu.yml` (master) — `cron: 0 12 */7 * *`; `BUILD_REF: ${{ github.sha }}`; `IMAGE_LABEL_OWNER/REPO` env; build-base job `FROM_IMAGE: buildpack-deps`; act images `FROM ghcr.io/${{ env.SLUG }}`.
- [S9] Image config blobs (GHCR blob GETs): `org.opencontainers.image.source: https://github.com/catthehacker/catthehacker/docker_images` in both; `linux/ubuntu/Dockerfile` LABEL template `github.com/${BUILD_OWNER}/${BUILD_REPO}`.
- [S10] `curl -o /dev/null -w` on `https://github.com/catthehacker/catthehacker` → **404**.
- [S11] Renovate 45.28.5 `lib/data/source-urls.json` — no catthehacker entry (path located via the 45.28.5 git tree; earlier AD-era paths 404).
- [S12] `renovate.json:543–549` — digest-class rule `matchUpdateTypes: ["digest"]`, `fetchChangeLogs: "off"`.
- [S13] Renovate 45.28.5 `lib/workers/repository/changelog/index.ts` — `embedChangelogs` filters by `fetchChangeLogs === stage`; `embedChangelog` is the only embed path.
- [S14] Renovate 45.28.5 `lib/workers/repository/update/pr/body/index.ts` `massageUpdateMetadata` — `changelogUrl` compiles and renders as a `[changelog]` link unconditionally (lines 56–61, 76–79), independent of fetch/embed.
- [S15] `tests/renovate/forgejo-move-config.sh:210` and `tests/renovate/chart-yaml-legs.sh:237` — packageRules count pinned at 34.
- [S16] `actions/runner-images` (formerly virtual-environments) toolset-2404.json at shas `021614ee6c`, `c68f528d24`, `cbe39fd280` — zero `crypt` tokens in `apt.{vital,common,cmd}_packages` at any of them.
- [S17] `docker-library/buildpack-deps` `ubuntu/noble/Dockerfile` line 23 `libcrypt-dev`; commits API — added by `5b1345eb26` 2026-12-01 "Add `libcrypt-dev` explicitly (#172)".
- [S18] `linux/ubuntu/scripts/act.sh` (master) lines 123–144 — node install resolves `latest-v${ver}.x` from nodejs.org at build time; line 87 toolset.json fetch (checked, not the libcrypt source).
- [S19] `https://nodejs.org/download/release/index.json` — v24.22.3 (2026-11-10), v24.23.0 (2026-11-30).
- [S20] `tests/containers/forgejo-runner.sh:157–164` — t1 gate accepts any `FROM ghcr.io/catthehacker/ubuntu:act-24.04@sha256:<64-hex>`.
- [S21] Gitea blog "Ubuntu 26.04 runner images are available" (2026-10-22) — `catthehacker/ubuntu` declared unmaintained; successor images buildpack-deps-derived; node 20 gone in successors.
- [S22] `.agents/plans/2026/2026-12-cf-166-feat-renovate-release-notes/EXPLORE.md:142` — stale record of PR #106 as `7bf3a8a→ec71379`.