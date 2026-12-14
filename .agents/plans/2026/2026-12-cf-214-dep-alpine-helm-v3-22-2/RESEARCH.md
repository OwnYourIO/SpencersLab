# RESEARCH — AD-214 / cf-214: docker.io/alpine/helm 3.22.1 → 3.22.2 (changelog source + version delta)

Research agent, 2026-12-14. Card: WeKan AD-214. PR #177 (closed/autoclosed, branch deleted); the
version bump itself already landed on main via PR #172 (2026-12-11). Remaining work per owner
directive 3: a renovate config change so changelog reporting CONTINUES for this dep.

## TL;DR

1. **alpine-docker/helm has NO changelog** (no releases, no CHANGELOG file — it is an auto-build
   trigger repo); the image's own OCI label points Renovate there, which is why PR #177 had no
   Release Notes. The only viable changelog source is **helm/helm's GitHub Releases** (tag
   `v3.22.2` matches the dep's `3.22.2` under Renovate's matcher — unlike AD-207's llama-swap,
   embedded notes are achievable here).
2. **Config shape:** add `"sourceUrl": "https://github.com/helm/helm"` to the EXISTING
   docker.io/alpine/helm hold rule (renovate.json index 5). Schema-validated (global-renovate
   validate_config, inline configContent). No count-pin change; no `extractVersion`; no
   top-level `fetchChangeLogs` change (default `pr` already on).
3. **Round 2: v3.22.2 is a SECURITY release** — 6 GHSAs affecting Helm 3 fixed, with 5 documented
   behavioral changes. This repo's helm usage (CI `helm lint/template/package/dependency update`,
   forgejo-runner bake) trips NONE of them. Already landed; safe.
4. **Recommendation: SAFE (bump already landed) + ship the one-line renovate rule extension** on
   the ticket branch.

## Round 1 — external changelog source

### R1.1 What Renovate resolved for PR #177, and why it produced no notes. VERIFIED.

- PR #177 body (read via readonly-forgejo): Updates table links the dep as
  `[docker.io/alpine/helm](https://github.com/alpine-docker/helm)` — sourceUrl = alpine-docker/helm —
  and the body has **no Release Notes section** (only the standard config/rebase footer;
  renovate-debug: created/updated in 44.181.5). State: closed, not merged.
- Mechanism (45.28.5 source, `lib/modules/datasource/docker/index.ts`): the docker datasource reads
  `sourceUrl` from `org.opencontainers.image.source` / `org.label-schema.vcs-url` labels of the
  image metadata (datasource readme + `sourceUrlNote`, L110-112; label lookup `_getLabels`
  L516+). Same mechanism AD-207 traced for llama-swap.
- **The image DOES carry the label** (pulled the amd64 config blob of `alpine/helm:3.22.2` from
  Docker Hub this session): `org.opencontainers.image.source: https://github.com/alpine-docker/helm`,
  `…url` same, `…description: "Auto-trigger docker build for kubernetes helm…"`, `…licenses: MIT`,
  `…version: 56d4e9d` (builder-repo commit), `…created: 2026-12-07T14:39:03Z`. Note: the master
  Dockerfile at alpine-docker/helm contains no `LABEL` directive — the labels are injected by the
  build pipeline — but the SERVED image carries them, and that is what Renovate reads.
- The index digest the tag serves today is `sha256:2dba0a1e8a094be67eeb5e816998dcf21d7ca3b717382f85a14263824bcc2cca`
  — **exactly the pin main's Dockerfile carries** (containers/forgejo-runner/Dockerfile:66). The
  landed pin is current.

### R1.2 Does alpine-docker/helm maintain a changelog? NO. VERIFIED.

- Repo page (github.com/alpine-docker/helm): files are `.github/`, `Dockerfile`, `LICENSE`,
  `README.md`, `build.sh` — **no CHANGELOG.md / RELEASES.md**; the Releases sidebar is **empty**
  (zero GitHub releases). It is a cron/auto-trigger build repo: "Check if there are new
  tags/releases announced via Github REST API … If not matched, build the image … and push".
  94 stars, 73 forks, MIT, maintainer ozbillwang (community; NOT the Helm project).
- Therefore: Renovate fetching changelogs from alpine-docker/helm can never produce notes — there
  is no release object and no changelog file to fetch, at any version. This is not a
  version-mismatch problem (AD-207's trap #2); the source repo simply has nothing.

### R1.3 The viable source: helm/helm GitHub Releases. VERIFIED.

- helm/helm publishes a release per version, tagged `v3.22.2` (github.com/helm/helm/releases/tag/v3.22.2,
  released 2026-12-06 by gjenkins8, immutable release, commit `408a021`), with a rich body:
  security-release preamble, 7 GHSA links, install checksums, "What's Next", and a Changelog
  section (1 test PR #33020 + 6 "Merge commit from fork" security commits + compare link
  v3.22.1...v3.22.2).
- **helm/helm has NO root CHANGELOG.md** (404 at raw.githubusercontent.com/helm/helm/v3.22.2/CHANGELOG.md;
  the v3.22.2 tag's root listing via the GitHub contents API has no CHANGELOG entry). The release
  notes ARE the changelog — and Renovate's fetcher for a github sourceUrl reads GitHub Releases,
  which is exactly the wekan/external-dns/seaweedfs pattern already in force in renovate.json.
- **Tag-family match (the AD-207 lesson, inverted):** the dep's version string is `3.22.2` (docker
  tag, semver-parseable under default docker versioning); helm's release tag is `v3.22.2`.
  Renovate 45.28.5's `getReleaseNotes` matcher tries `tag.endsWith(version)` (true:
  `v3.22.2`.endsWith(`3.22.2`)), then `r.tag === version`, then `r.tag === 'v'+version` (also
  true). AD-207's structural mismatch (`unified-vulkan-N` vs `vN`) does NOT apply here — no
  `extractVersion` bridge is needed, and per the skill's warning none should be added.
- Fetch mechanics: sourceUrl-driven, `fetchChangeLogs` default `pr` (repo sets nothing; already
  on), GitHub donor token already wired for github.com fetches (dependency-management skill;
  cf-166 precedent). The Dockerfile's `ARG HELM_VERSION` pin (`# renovate: datasource=github-releases
  depName=helm/helm`) is a SECOND dep that already fetches helm/helm changelogs natively — it is
  not the card's dep and needs nothing.

### R1.4 The concrete config shape (owner directive 3 answer).

Extend the EXISTING hold rule at renovate.json packageRules index 5 (the docker.io/alpine/helm
rule) with one field — do not add a rule (count pins at 34 in tests/renovate/services-values-pins.sh
and forgejo-move-config.sh stay untouched; the hold's index-5 position law is untouched):

```jsonc
{
  "description": "Hold docker.io/alpine/helm — … (existing text; extend to record the sourceUrl rationale)",
  "matchPackageNames": ["docker.io/alpine/helm"],
  "matchDatasources": ["docker"],
  "allowedVersions": "/^3\\./",
  "sourceUrl": "https://github.com/helm/helm"   // ← the change
}
```

- This is the AD-207 Variant-B pattern (sourceUrl override on the existing rule) with the key
  difference that here the tag families MATCH, so sourceUrl alone should yield EMBEDDED release
  notes (the security-release body), not merely a link. No `changelogUrl` needed (it would be a
  redundant second link; harmless if the owner wants the belt). No `versioning` change. No
  `extractVersion` (unsafe class per the skill; unnecessary here).
- **Validated this session:** global-renovate `validate_config` on the full modified renovate.json
  (fetched from main via readonly-forgejo, field inserted programmatically): `valid: true`
  (44.x validator, schema checkbox per the skill; the resolved rule carries sourceUrl alongside
  the hold). `test_package_rules` on the same config: package matches, no replacement/rename
  triggered by the field.
- Zero-regression argument: `sourceUrl` affects only link/changelog resolution, never lookup,
  versioning, or the allowedVersions hold — same class of change as the 12+ existing
  "Point the changelog fetcher at …" rules in renovate.json.

## Round 2 — version change analysis (3.22.1 → 3.22.2)

### R2.1 What changed. Sources: the v3.22.2 release page + the helm.sh security blog (2026-12-07).

- **Helm v3.22.2 is a security release.** Seven advisories published 2026-12-06; six affect
  Helm 3 (all fixed in 3.22.2), one (GHSA-7jrj-346p-74mh, High 7.0, content-cache poisoning)
  affects Helm 4 only. CVE IDs pending at release time.
- The six v3-affecting advisories: GHSA-2hw7-vh8c-mm54 (unbounded index.yaml/download reads →
  memory exhaustion, Med 6.9), GHSA-93vf-7wpc-3qjq (values.schema.json `$ref` to remote URLs /
  local files → blind SSRF + memory exhaustion, Med 6.9), GHSA-57p9-mwjh-ccg7 (chart archive with
  huge tar-entry count → memory exhaustion, Med 6.9), GHSA-pc4m-vgvp-h97q (`helm dependency
  build --verify` accepted deps with no provenance, Med 6.9), GHSA-h9jf-x595-f46h (deeply nested
  subcharts reset the decompression limit per archive, Med 5.9), GHSA-qjw6-785x-f32h
  (`--username`/`--password` sent to every OCI registry a chart's deps named, Med 5.9).
- Commit-level delta (release Changelog section): 1 test-only PR (#33020, registry credentials
  test) + 6 private "Merge commit from fork" security commits. Full compare:
  github.com/helm/helm/compare/v3.22.1...v3.22.2.
- Exposure context (blog): every issue is reachable only via untrusted charts/repos/registries;
  limited if only trusted charts are used. Post-upgrade actions the blog recommends (rotate
  `--username/--password` creds exposed to untrusted registries; clear the v4 content cache) do
  not apply to this repo's usage (below).
- Lifecycle context: Helm 3 is EOL-track — security fixes only until **2027-02-10**; 3.22.3 will
  be bug-fix-only; next feature release 3.23.2. The lab's v3 holds (D38) age toward archive
  territory; cf-6's RESEARCH already flagged digest-pinning as the archive-stable choice (done).

### R2.2 Breaking-change exposure in THIS repo: NONE triggered. VERIFIED by grep.

The blog documents five behavioral changes. Checked against repo usage (the image is used ONLY as
the forgejo-runner bake's helm tool stage — no chart runs alpine/helm as a workload; grep sweep
confirms only containers/forgejo-runner + tests + plan folders reference it):

1. `--username`/`--password` registry scoping + `--pass-credentials` deprecation → grep: no helm
   invocation anywhere passes `--username`, `--password`, or `--pass-credentials`. CI uses
   `helm dependency update` WITHOUT those flags (build-charts.yaml:360,466,987,1042); the blog's
   own "improvement" note says credential-store logins keep working alongside. Not triggered.
2. External `$ref` in values.schema.json denied → grep: zero `"$ref": "http…"/"file…"` in charts/.
   Not triggered.
3. `helm dependency build --verify` now fails on missing provenance → grep: no `--verify` on any
   helm command (all `--verify` hits are `git rev-parse --verify`, unrelated). Not triggered.
4. Chart-download digest mismatch (Helm 4 only) → N/A for v3.
5. New size/count limits (300 MiB decompressed chart, 50k tar entries, 100 MiB index, 1 GiB HTTP
   body…) → defaults "well above what legitimate charts need"; this repo's charts are far below.
   Not triggered.

The baked helm's consumers are CI validation paths only (`helm lint`, `helm template`, `helm
package`, `helm dependency update` in build-charts.yaml + the Dockerfile's `helm version --short`
assert). ArgoCD renders charts with its OWN embedded helm — the D38 law is about keeping the CLI
on v3 for consistency, not about the baked binary's behavior. The `helm version --short | grep
^v3.22.2` assert (Dockerfile:105) passes with the new binary (cf-6 measured the same shape at
3.22.1).

### R2.3 Risk assessment + recommendation

- **Risk: LOW.** The bump is a security upgrade (6 Medium GHSAs fixed for the v3 line) with
  behavioral changes that this repo's usage provably does not touch. No config/schema/migration
  requirements. The pin already landed on main (PR #172) at the correct index digest.
- **Recommendation: SAFE** — nothing to re-open on the version itself; the actionable work is the
  Round-1 config extension (sourceUrl → helm/helm) so future alpine/helm PRs carry the upstream
  security/release notes. That lands on the cf-214 ticket branch per owner directive 3.

## Contradictions & weighed tensions

- **Coordinator brief vs. measurement:** the brief asked whether Renovate "resolves alpine-docker/helm
  (verify)". Verified: yes, from the image's own OCI labels — and the master Dockerfile shows no
  LABEL directive, so the labels come from the build pipeline, not the Dockerfile text. Immaterial
  to the fix (the served-image label is what Renovate reads), recorded so nobody re-derives it.
- **AD-207's "link-only is the honest ceiling" does NOT transfer:** that ceiling was caused by the
  tag-family mismatch; here `v3.22.2`/`3.22.2` match on two of the four matcher paths. Weighed:
  embedded-notes expectation rests on 45.28.5 source-level matcher analysis (AD-207-verified) plus
  the wekan precedent (releases-only sources DO render sections — compare links at minimum); a
  live dry-run of the next Renovate PR is the final confirmation and is post-merge observable.
- **cf-166's mechanics were verified on 44.181.5; prod runs 45.28.5** (the PR's own debug footer
  says 44.181.5 created/updated it — the lab's renovate version churns). The load-bearing pieces
  (sourceUrl-driven fetch, donor token, packageRules sourceUrl lever, matcher paths) were
  re-checked at 45.28.5 by AD-207 and carry forward; nothing here depends on a 44-only behavior.
- **Owner note "Renovate is already working with changelogs"** — consistent: `fetchChangeLogs`
  defaults to `pr` and the repo sets nothing; the gap was never a disabled fetcher, it was a
  source repo with no changelog. The fix is the source pointer, not the fetcher switch.

## Implications for the plan

1. One-file change: renovate.json — add `sourceUrl` to the existing index-5 hold rule (sketch in
   R1.4); extend its description to record why (label points at the builder repo, which has no
   changelog; helm/helm releases are the source; tag families match so notes embed).
2. Do NOT add a packageRule (count pins 34 in services-values-pins.sh / forgejo-move-config.sh /
   forgejo-renovate.sh stay green on a field-add), do NOT touch `versioning`/`extractVersion`,
   do NOT set top-level `fetchChangeLogs`, do NOT add `changelogUrl` (redundant; optional belt).
3. Validation: global-renovate validate_config (inline configContent — isolated fs), the
   repo's renovate test suites (tests/renovate/*, tests/services/forgejo-renovate.sh) with
   `PATH=$HOME/.local/bin:$PATH`, aislop gate. Helm lint/template N/A (no chart change).
4. The Dockerfile/README/test literals for 3.22.2 are already landed and current (digest
   re-verified against the registry this session) — no re-pin needed.
5. Post-merge confirmation leg: the NEXT Renovate alpine/helm PR (3.23.x line is held; any 3.22.x
   patch) should carry an embedded Release Notes section — observable, no dry-run available
   (MCP dry_run fails on the isolated filesystem).

## Open questions (no-questions rule: recorded, not asked)

1. **Q:** Should `sourceUrl` point at helm/helm (upstream — embedded security notes) rather than
   leaving the label-derived alpine-docker/helm (no notes, ever)? **Best guess:** yes — the owner
   note directs preferring an existing changelog source, and helm/helm's releases are the only
   viable one. **Impact:** low — link/changelog-only field, zero update-behavior change.
2. **Q:** Update the hold rule's `description` to document the sourceUrl rationale (repo convention
   for changelog rules)? **Best guess:** yes, one sentence; tests pin the rule's index and
   matchPackageNames, not its description text (verified for services-values-pins.sh v3; the
   planner should run the suites to be sure). **Impact:** test-maintenance only.
3. **Q:** Is embedded-notes delivery certain enough to promise in the PR body, or should it be
   stated as "expected, confirm on next PR"? **Best guess:** state it as expected-with-rationale
   (matcher paths + wekan precedent), not guaranteed. **Impact:** PR-body wording only.

## Sources

- [S1] https://github.com/alpine-docker/helm — repo page: no CHANGELOG, empty Releases, auto-build README (fetched 2026-12-14)
- [S2] https://raw.githubusercontent.com/alpine-docker/helm/master/Dockerfile — wget of get.helm.sh tarball; no LABEL directive
- [S3] Docker Hub registry API (anonymous token + manifest + config blob for alpine/helm:3.22.2, pulled in-session) — index digest `2dba0a1e…` (== main's pin); amd64 config labels incl. `org.opencontainers.image.source: https://github.com/alpine-docker/helm`, created 2026-12-07, version `56d4e9d`
- [S4] https://github.com/helm/helm/releases/tag/v3.22.2 — release page: security release, 7 GHSAs, checksums, changelog commits, compare link (fetched 2026-12-14)
- [S5] https://helm.sh/blog/security-release-v4.3.3-v3.22.2/ — advisory table + severities + five behavioral changes + post-upgrade actions + Helm 3 EOL-until-2027-02-10 (fetched 2026-12-14)
- [S6] https://api.github.com/repos/helm/helm/contents/?ref=v3.22.2 + raw 404 — helm/helm has no root CHANGELOG.md at the tag
- [S7] https://raw.githubusercontent.com/renovatebot/renovate/45.28.5/lib/modules/datasource/docker/index.ts — sourceUrl from image labels (L110-112 note, `_getLabels` L516+, helm-config special case L602)
- [S8] PR #177 via readonly-forgejo `get_pull_request_by_index` — body: source link alpine-docker/helm, no Release Notes, autoclosed, renovate 44.181.5
- [S9] renovate.json (main, via readonly-forgejo) + in-worktree copy — hold rule at index 5; AD-207 llama-swap sourceUrl+changelogUrl rule; 12 "Point the changelog fetcher" rules; `constraints.helm: 3.22.2`
- [S10] global-renovate validate_config + test_package_rules on the modified config (in-session) — valid: true; rule carries sourceUrl; no replacement triggered
- [S11] containers/forgejo-runner/Dockerfile + README.md + tests/containers/forgejo-runner.sh — the image's only in-repo use; ARG HELM_VERSION github-releases dep; digest-pinned stage
- [S12] .agents/plans/2026/2026-12-cf-207-dep-llama-swap-v281-research/RESEARCH.md + STATE.json — AD-207 precedent: matcher paths at 45.28.5, extractVersion-unsafe law, Variant-B shape, donor token
- [S13] skills/dependency-management/SKILL.md — changelog mechanics, traps, tooling gotchas, AD-207 findings
- [S14] .agents/plans/2026/2026-11-cf-6-feat-builder-bootstrap-4/RESEARCH.md — alpine/helm provenance (community rehost of the official tarball; P1 binary-identity anchor)
- [Grep sweeps in-session] no helm `--username/--password/--pass-credentials`; no helm `--verify`; no external `$ref` in charts/; alpine/helm referenced only by forgejo-runner + tests + plan folders