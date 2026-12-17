# RESEARCH.md — AD-278: debian:13-slim digest PR #2 (`62bd423a…` → `8aa5a7bf…`)

agent-research, 2026-12-16. Two rounds per the coord's launch brief; both land here.
Sources: Docker Hub registry API (live, both digests), GitHub API (debuerreotype/docker-debian-artifacts, live),
docs.renovatebot.com (key-concepts/changelogs + raw configuration-options.md, main branch),
renovatebot/renovate `lib/data/source-urls.json` (raw, main), debian.org (news index, 13.8 announcement, security index),
release.debian.org, and this repo's own `renovate.json` / `.forgejo/workflows/renovate.yaml` (this worktree).

## TL;DR

- Round 1: NO viable fetchable changelog exists — the upstream artifact repo publishes **zero GitHub releases, zero tags, and no changelog file** (GitHub API, 2026-12-16), and a digest update carries no version for Renovate's release filtering anyway. The honest fix is the link-only AD-221 pattern; the ruled rule is below.
- Round 2: the bump is the **Debian 13.8 point release** (announced 2026-11-21, two days before the new snapshot): a security-focused package refresh (glibc, openssl, sudo, sssd, rsync, clamav, composer, ~100 DSAs folded in), same image structure, −1.4 KB layer. **Verdict: SAFE TO MERGE** — no configuration-breaking change, no migration, security-positive.

## ROUND 1 — External changelog source viability

### What the image's upstream actually is

- Both digests resolve (Docker Hub registry API, `library/debian`, 2026-12-16) to OCI indexes whose per-arch annotations carry `org.opencontainers.image.source: https://github.com/debuerreotype/docker-debian-artifacts.git`, `org.opencontainers.image.version: trixie-slim`, and `org.opencontainers.image.url: https://hub.docker.com/_/debian`. Renovate's PR body already shows the debuerreotype source link (plan Verified facts), so the docker datasource resolved the source URL from the annotation.
- Renovate's curated source-URL list (`lib/data/source-urls.json`, main branch) has a `docker` map with 37 entries and **no `debian` entry** — so the source URL is annotation-derived, exactly as the PR body shows. [source-urls.json]

### Does the upstream maintain releases/tags/changelog? No — three independent confirmations

1. **Zero releases, zero tags**: GitHub API `/releases` and `/tags` on `debuerreotype/docker-debian-artifacts` both return empty arrays (queried 2026-12-16).
2. **No changelog file**: the `master` tree contains exactly `LICENSE`, `README.md`, `download.sh`, `generate-stackbrew-library.sh` (GitHub API `/git/trees/master`).
3. **The de facto changelog is commit history on per-arch branches**: `master`'s HEAD is `7935fc7d` (2024-11-27, repo-maintenance "Switch to Builder: oci-import"); the image-update commits live on `dist-<arch>` branches — `dist-amd64` HEAD is `865e49bb` "Update to 20261123 for amd64 (debuerreotype 0.17)" (2026-11-23), and the two build revisions compare as `diverged` (1 ahead / 1 behind) on those branches. Commit messages are date-stamp rebuild markers, not prose changelogs.

### Renovate changelog mechanics for THIS dep

Per docs.renovatebot.com/key-concepts/changelogs (fetched 2026-12-16), Renovate populates changelogs by: (1) taking `sourceUrl` from the datasource response, (2) checking its internal sourceUrl data, (3) looking up the URL if on a supported platform, (4) checking for **"Releases" metadata and commonly known changelog file names**, (5) **filtering releases to versions being updated by the current PR**, (6) embedding results in the PR body. For this dep steps 4–5 both dead-end: there are no releases/tags/changelog files to find, and a digest update changes no version, so even a populated release list would filter to nothing. This is the mechanical reason cf-166 EXPLORE §4 called PR #2 "structurally note-less", and it matches this repo's own rule 33 (`matchUpdateTypes: ["digest"]` → `fetchChangeLogs: "off"`, renovate.json index 33 — "Digest-only updates change no version, so the changelog fetcher returns early").

### Configuration levers — what exists and what does not

- `fetchChangeLogs`: valid values `off | branch | pr` (default `pr`) — confirmed in the current configuration-options docs, matching the cf-166 probe; never `on`/`auto`. Docs also state "later rules overriding earlier ones" for packageRule overrides of this key.
- `changelogUrl` (`packageRules.changelogUrl`): does NOT fetch anything — "Renovate will put a *link* to the changelogs in the Renovate PR body… you only get the URL". It is independent of `fetchChangeLogs`: the repo's own catthehacker rule (index 40, AD-221) ships a `changelogUrl` while rule 33 has `fetchChangeLogs: "off"` for the same digest class — the two coexist, proving the link survives the fetch-off.
- **`changelogType` does not exist** as a Renovate configuration option: zero occurrences in the raw `configuration-options.md` (main), and likewise `changelogFile`/`changelogImage`. The card's mention of `changelogType` is a misnomer; the only levers are `fetchChangeLogs` + `changelogUrl`. (Recorded as a correction, not smoothed.)
- GitHub-token leg: `.forgejo/workflows/renovate.yaml:81` carries `RENOVATE_GITHUB_COM_TOKEN` — the read-only donor cf-166 §3 already ruled "sufficient for GitHub changelog fetch". It buys nothing here: there is nothing on github.com to fetch for this source (zero releases/tags/files). The token matters only for sources that DO publish GitHub releases.

### RULING for C01 — the exact packageRule to insert at index 40

```json
{
  "description": "AD-278: debian digest-only updates — upstream debuerreotype/docker-debian-artifacts publishes zero GitHub releases/tags and no changelog file (master tree: LICENSE, README.md, download.sh, generate-stackbrew-library.sh), and digest updates carry no version for release filtering; the dist-amd64 branch commit history (\"Update to YYYYMMDD for amd64\") is the de facto changelog — link it link-only, zero lookup impact (AD-221 pattern).",
  "matchDatasources": ["docker"],
  "matchPackageNames": ["debian"],
  "changelogUrl": "https://github.com/debuerreotype/docker-debian-artifacts/commits/dist-amd64"
}
```

Field-by-field justification:

| Field | Why |
|---|---|
| `description` | Repo convention (all 41 existing rules carry one); records the AD-278 arrival and the evidence (zero releases/tags, no changelog file) so the rule never reads as speculative. |
| `matchDatasources: ["docker"]` | The dep is the docker datasource (Dockerfile `FROM debian:13-slim@sha256:…`); same matcher shape as the catthehacker (index 40) and node (index 38) rules. |
| `matchPackageNames: ["debian"]` | Dockerfile manager extracts library image `debian` as the package name (no registry prefix). **Verified with `global-renovate` `test_package_rules`**: a synthetic docker/debian/digest dep on `containers/coder-workspace/Dockerfile` matches this rule and contributes exactly `description` + `changelogUrl` (faithful match quality, 2026-12-16). |
| `changelogUrl` | The only lever that adds reviewer-visible value at zero lookup cost. Target is the **`dist-amd64` branch**, not `/commits/master`: master's HEAD is a 2024 repo-maintenance commit, so a master link would show none of the image-update history (GitHub API, verified). `dist-amd64` HEAD *is* the new build commit `865e49bb`. |
| (absent) `fetchChangeLogs` | **Deliberately omitted** — rule 33 already sets `fetchChangeLogs: "off"` for every digest update; re-stating `off` at index 40 is a no-op dead key, and C01's contract forbids speculative extras. Turning it back `on`/`pr` would spend fetches on a source that returns nothing (steps 4–5 dead-end, above). |
| (absent) `sourceUrl` | Renovate already resolves the source URL (annotation-derived; PR body proves it). An override would be redundant. |

Schema validation of this rule shape: `global-renovate` `validate_config` → valid (2026-12-16, inline `configContent` per the AD-214 isolated-FS friction). C01 still runs the full-config validation + the six count re-pins per its chunk contract.

## ROUND 2 — What changed between the two digests

### The two snapshots, measured (Docker Hub registry API, 2026-12-16)

| | old `62bd423a…` | new `8aa5a7bf…` |
|---|---|---|
| OCI index `created` | 2026-10-20 | 2026-11-23 |
| image version | trixie-slim | trixie-slim |
| build tool | debuerreotype 0.17 (`debian.sh --arch 'amd64' out/ 'trixie' '@1792531975'`) | debuerreotype 0.17 (`… '@1795392000'`) |
| structure | single squashed amd64 layer, 29,843,579 B | single squashed amd64 layer, 29,842,182 B (−1,397 B) |
| config | Env PATH + Cmd bash, no Labels | identical |

Same suite, same tooling version, same structure, same config — a routine in-series package refresh, not a base-layer change. The old snapshot (2026-10-20) sits between Debian 13.7 (2026-09-12) and 13.8; the new snapshot (2026-11-23) sits two days after the **13.8 point release, announced 2026-11-21** (debian.org/news index, fetched 2026-12-16). So the diff content = the Debian 13.8 point release plus any DSAs published in the window.

### What 13.8 is (debian.org/news/2026/20261121, fetched in full)

"Point release mainly adds corrections for security issues, along with a few adjustments for serious problems… does not constitute a new version of Debian 13." Its own text folds in ~100 already-published DSAs (table runs DSA-6480s–6550s era). Security-relevant packages named in the announcement:

- **glibc** — buffer over-reads (CVE-2026-6238, -97399), OOB writes (CVE-2026-5435, -19542), stack overflows (CVE-2026-6791, -89092, -95818), wordexp state fix (CVE-2026-6368), buffer overflows (CVE-2026-19499, -18374), UTF-32 decode hangs (CVE-2026-77117, -80489), assertion failure (CVE-2026-8674), race condition (CVE-2026-86805). glibc is *in* every slim image — the most load-bearing fix in the set.
- **openssl** — new upstream stable release; **sudo** — TZ poisoning (CVE-2026-96512); **sssd** — UAF/priv-escalation cluster (CVE-2026-12610, CVE-2025-11561, …); **rsync** — unauthenticated resource exhaustion (CVE-2026-119741); **clamav** — new upstream stable + 13 CVEs; **composer**, **mariadb**, **nghttp2** (request smuggling CVE-2026-58055), **freetype** (DoS CVE-2026-95512), **parted**, **patch**, **proftpd-dfsg**, **grub2/SBAT** (secure-boot bypass CVE-2026-97876 — kernel/firmware surface, not present in a slim userspace image), **intel-microcode**, **tzdata** → Olson 2026f.
- Non-security: debian-installer kernel ABI bump to 6.12.117+deb13 (installer-only surface), rustc/docker.io/glibc-driven rebuilds, assorted build-failure fixes.

### Risk assessment

- **HIGH-RISK config-breaking changes: none found.** No new Debian major/minor (still 13/trixie), no structural image change (single layer, identical config/Env/Cmd), no deprecations or migration requirements — the announcement explicitly says existing installs upgrade in place via mirrors. The coder-workspace Dockerfile pins by digest only; nothing in its build depends on a package version that 13.8 moves (the repo's own pins are apt-level, and the Dockerfile installs its own toolchain on top).
- **Security posture improves**: the new snapshot carries the glibc/openssl/sudo/sssd/rsync fixes the old one lacks. Declining the bump would keep known-vulnerable glibc in the base image.
- Inference, flagged as such: the new snapshot is dated 2026-11-23, two days after the 13.8 announcement — that the build's mirror state fully contained all 13.8 packages is a sound inference (the `dist-amd64` HEAD commit is literally "Update to 20261123") but is not package-level proof; the repo has no docker daemon to enumerate rootfs packages (cf-77 CI-deferred idiom applies to any build-time verification).

### RULING for C03 — recommendation

**SAFE TO MERGE.** Gates: none beyond the run's own (the c2 re-pin lands pair-whole with the bump in C02; the coder-workspace suite goes green with the pair). Upside: base-image glibc/openssl/sudo/sssd/rsync security refresh. The comment should carry the 13.8 attribution (announcement URL), name glibc as the load-bearing fix, and state that no configuration change is required.

## Contradictions and corrections (recorded, not smoothed)

1. **Card text vs docs**: the card lists `fetchChangeLogs` values as "off or branch" and asks about `changelogType`. Docs: values are `off|branch|pr`, and `changelogType`/`changelogFile`/`changelogImage` do not exist as options. Weight: official docs win; cf-166's probe already matched the docs.
2. **Third-party vs official Debian version**: debian.club says "currently 13.7.0"; debian.org/distrib says 13.8.0. Weight: official wins; the debian.club page is stale.
3. **Docs version skew**: docs.renovatebot.com serves the v45/main docs; the repo runs Renovate 44.181.5. Weight: both options ruled on (`changelogUrl`, `fetchChangeLogs`) are long-stable and already used by the repo's own config under 44, so the skew does not touch the ruling.
4. **Repo rule 33 already covers this class**: one could argue C01's rule is unnecessary because rule 33 already documents the digest class. Weight: rule 33 turns fetching OFF; it adds no reviewer-visible link. The AD-221 precedent (catthehacker) shows the repo's accepted answer to "digest class with no source" is a link-only rule, and the owner's Q1 answer mandates applying a config fix in this run.

## Implications for the plan

- C01: the `<PLACEHOLDER>` rule keys resolve to exactly the four fields above — `description`, `matchDatasources`, `matchPackageNames`, `changelogUrl`. No `fetchChangeLogs`, no `sourceUrl`, no `matchUpdateTypes`. Insert at index 40 (before catthehacker), six count re-pins 41→42 per the chunk.
- C02: unaffected by research (both digests were already verified facts); Round 2 found no gate on the bump.
- C03: verdict = SAFE TO MERGE; Round-1 section should state the zero-releases/tags/no-changelog-file evidence and that the GitHub-token donor is wired but buys nothing here; carry the 13.8 announcement link.

## Open questions

- None blocking. One noted micro-choice for the dev: the `changelogUrl` is arch-pinned to `dist-amd64` (the branch that actually carries the update commits; `master` is stale since 2024). If the coder-workspace image is ever consumed multi-arch and a reviewer prefers a suite-level link, the repo-root commits page is the fallback — the ruling stands on the evidence above.

## Adjacent

- `release.debian.org` (fetched): next trixie point release 13.9 planned 2027-01-16 (changed from the 9th), then 13.10 (2027-03-13), 13.11 (2027-05-08) — future digest churn from this dep is predictable on that cadence.
- The 13.8 DSA table (announced security fixes folded into the point release) runs roughly DSA-6480–6558+; the security index page's recent list (Dec 2026, DSA-6698+) is *newer* than the snapshot and does not describe this bump — do not cite December DSAs as part of PR #2's content.

RESULT
status: DONE
chunk: research
files_changed: [.agents/plans/2026/2026-12-ad-278-dep-debian-13-slim-8aa5a7b/RESEARCH.md]
commands_run: [global-renovate validate_config (inline configContent, proposed rule shape) => pass, global-renovate test_package_rules (synthetic docker/debian/digest dep) => pass (matched, contributed description+changelogUrl), Docker Hub registry API manifest+config fetch both digests => pass, GitHub API releases/tags/tree/commits/compare debuerreotype/docker-debian-artifacts => pass]
deviations: none
friction: test_package_rules first two calls rejected the dependencies[] wrapper — the tool takes the dependency context as flat top-level params (depName/packageName/datasource/…); resolved by reading the tool signature and retrying flat
open_questions: none blocking — one noted micro-choice: changelogUrl arch-pinned to dist-amd64 (master is stale since 2024-11); fallback noted in Open questions
next_suggested: coord unblocks C01 (rule shape ruled: description + matchDatasources + matchPackageNames + changelogUrl only — no fetchChangeLogs/sourceUrl); C03 verdict SAFE TO MERGE is ready for composition