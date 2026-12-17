<!-- AD-278 C03 draft comment for Renovate PR #2 — coordinator posts it at run
     end via global-forgejo create_issue_comment (a PR comment is an issue
     comment). Draft only; nothing is posted by dev. Content sourced from
     RESEARCH.md (agent-research, 2026-12-16): findings, the ruled verdict, and
     what this run's branch landed. -->

## Research findings: debian:13-slim digest `62bd423a…` → `8aa5a7bf…`

`containers/coder-workspace/Dockerfile:38` moves from
`sha256:62bd423aeee912639ca8ee681c2b762cb3e25137e0a92b20be455898a9f034ad` to
`sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0`
(Renovate 44.181.5).

### Verdict: SAFE TO MERGE

This bump is a routine in-series package refresh — the **Debian 13.8 point
release** (announced 2026-11-21; the new snapshot is dated two days later):
same suite (trixie), same build tool (debuerreotype 0.17), same single-layer
structure, identical config — and it is security-positive. **Gates: none**
beyond the run's own — the `image-structure.sh` c2 re-pin landed pair-whole
with the bump, and the coder-workspace suite's red set is unchanged from base.
**Upside:** the base image gains the glibc/openssl/sudo/sssd/rsync security
refresh the old snapshot lacks; declining the bump would keep known-vulnerable
glibc in the base. No configuration change is required. The merge decision
stays human-owned.

### Round 1 — external changelog source: none viable

The image's upstream is
[debuerreotype/docker-debian-artifacts](https://github.com/debuerreotype/docker-debian-artifacts),
resolved from the image's OCI annotation. It publishes **zero GitHub releases,
zero tags, and no changelog file** (its `master` tree is exactly `LICENSE`,
`README.md`, `download.sh`,
`generate-stackbrew-library.sh` — GitHub API, verified 2026-12-16). The de
facto changelog is commit history on the per-arch branches, and a digest
update changes no version, so Renovate's release filtering dead-ends even if
releases existed. That is the mechanical reason this PR body has no
Release Notes — no config can fabricate notes for a source with no
releases/tags.

**Config fix applied in this run** (`renovate.json`): a link-only rule at
index 40 (the AD-221 pattern) — `description`, `matchDatasources: ["docker"]`,
`matchPackageNames: ["debian"]`, and
`changelogUrl: https://github.com/debuerreotype/docker-debian-artifacts/commits/dist-amd64`
— so future digest PRs link the branch that actually carries the build
commits. Deliberately no `fetchChangeLogs` key (the repo's rule 33 already
sets it to `off` for every digest update; valid values are `off | branch | pr`,
default `pr` — never `on`/`auto`) and no `sourceUrl` (Renovate already resolves
the annotation-derived source). The six rule-count pins in the test suites
re-pinned 41→42 with the insert.

**GitHub-token leg:** `.forgejo/workflows/renovate.yaml` already carries
`RENOVATE_GITHUB_COM_TOKEN` (read-only donor, sufficient for GitHub changelog
fetch). It buys nothing here: there is nothing on github.com to fetch for this
source.

### Round 2 — what changes between the two digests

The diff content is the Debian 13.8 point release
(debian.org news item `2026/20261121`) plus any DSAs published in the window
(~100 already-published DSAs folded into the announcement). Highlights:

- **glibc** — the load-bearing fix: buffer over-reads, OOB writes, stack
  overflows, UTF-32 decode hangs and a race condition; glibc is in every slim
  image.
- **openssl** (new upstream stable), **sudo** (TZ poisoning), **sssd**
  (UAF/privilege-escalation cluster), **rsync** (unauthenticated resource
  exhaustion), **clamav**, **composer**, **nghttp2**, **freetype**, **tzdata**
  (Olson 2026f), and others named in the announcement.
- Layer size −1,397 B (29,843,579 B → 29,842,182 B); image config (Env/Cmd)
  identical.

**Risk: none found.** No new Debian major/minor (still 13/trixie), no
structural image change, no deprecations or migration requirements — the
announcement states existing installs upgrade in place via mirrors. One
inference, flagged as such: the snapshot is dated 2026-11-23, two days after
the announcement, so full 13.8 mirror state is a sound inference but not
package-level proof (the workspace has no docker daemon; build-time
verification stays CI-deferred per repo idiom).

### Merge requirements

- The `tests/coder-workspace/image-structure.sh` c2 re-pin landed with the
  bump on this run's branch — the pair-whole commit keeps the suite's
  exact-match leg green.
- Once this branch merges, PR #2 is superseded: its one-line change is then in
  `main`, and the owner closes PR #2 as post-merge housekeeping (agents never close PRs).

### Open reviewer check

- The `changelogUrl` is arch-pinned to `dist-amd64` (master is stale since
  2024-11). If coder-workspace ever goes multi-arch and a suite-level link is
  preferred, the repo-root commits page is the fallback. Open micro-choice —
  the ruling stands on the evidence above; no verdict impact.

### Sources

- Docker Hub registry API — both digests, live 2026-12-16
- GitHub API — `debuerreotype/docker-debian-artifacts` releases/tags/tree/commits
- debian.org — 13.8 announcement (news item `2026/20261121`) and security index
- docs.renovatebot.com — key-concepts/changelogs + configuration-options
- Renovate PR #2 — https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/2
- This repo: `renovate.json`, `.forgejo/workflows/renovate.yaml`, and this
  run's `RESEARCH.md` (ticket folder `ad-278-dep-debian-13-slim-8aa5a7b`)
