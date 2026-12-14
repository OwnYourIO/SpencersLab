# RESEARCH — AD-166 Renovate Release Notes

Research run: 2026-12-03, agent-research (fresh). Ground truth used: the **actual Renovate 44.181.5 source tree** (tag `44.181.5` downloaded and read file-by-file), the docs bundled **in that same tag** (`docs/usage/…`), and a schema validation pass with the `global-renovate` MCP whose bundled CLI reports **`renovate: 44.181.5`** (exact version match). Live probes: Forgejo API (via EXPLORE), `api.github.com/repos/wekan/wekan/releases`, `codeberg.org/api/v1/repos/wekan/wekan`. Citations: blob links are at tag `44.181.5` (version-exact); `docs.renovatebot.com` links are the live site (45.x-era wording — trust the tag-blob copies for 44.181.5 specifics).

## TLDR (≤10 lines)

1. In 44.181.5 `fetchChangeLogs` is **`off|branch|pr` (default `pr`)** — the old `auto/on/off` values do NOT exist; nothing extra is needed to "enable" notes (launch-brief premise corrected).
2. Notes are driven entirely by the upgrade's **`sourceUrl`** — the platform (`forgejo`) never blocks them; the GitHub **donor token** (wired ✓) is what makes github.com fetches work (tags+releases are fetched via **GraphQL**, which GitHub blocks unauthenticated).
3. There is **no `fetchChangeLogLimit`** in 44.181.5; the only size cap is `platform.maxBodyLength()` = **1,000,000** chars on Forgejo/Gitea (GitHub is 65536) — that is why 353 KB bodies sail through.
4. The wekan `# changelog:` manager fails because the regex manager **silently drops every capture group that isn't in its whitelist** (`sourceUrl` is not whitelisted, and no `sourceUrlTemplate` exists) — the regex itself matches (proven by running it).
5. `customChangelogUrl` does NOT exist in 44.181.5. The working knob to force notes is a **packageRule setting `sourceUrl`** (it is a packageRules-settable option there, schema-verified); `changelogUrl` is a packageRules option that only adds a **[changelog] link** to the body.
6. Digest pins and git-refs commit pins can **never** get notes (versions equal → early return) — structural, not fixable.
7. Grafana dashboards: custom datasource JSONata *can* emit `sourceUrl`/`changelogUrl` (schema allows), but the sane fix is one packageRule with a **templated `changelogUrl`** (`{{packageName}}` = gnetId) — link only, no fetched notes.
8. Retro-fix: **no rebase needed** — every run re-renders every open PR's body and `updatePr`s it in place when the hash changes; the next nightly after merging config changes refreshes all 45 bodies automatically.
9. Donor-token capacity is ample: ≈3–6 GitHub calls per PR cold, ~108 PRs nightly ≈ 300–650 calls vs 5000/h; knobs are `cacheTtlOverride` + per-rule `fetchChangeLogs:"off"`.
10. wekan caveat (live-verified): GitHub tags are `v13.40`-style vs chart versions `13.37.0` → exact release/tag match fails → wekan PRs get a **compare-links-only** Release Notes section, not embedded text.

## Q1 — Changelog mechanics in 44.181.5 on `platform: forgejo`

### `fetchChangeLogs` semantics (correcting the launch brief)

- Option definition: `allowedValues: ['off', 'branch', 'pr']`, `default: 'pr'`, `parents: ['.', 'packageRules']` (settable globally **and** per package rule) — [config/options/index.ts L3684](https://github.com/renovatebot/renovate/blob/44.181.5/lib/config/options/index.ts#L3684), type [`'off' | 'branch' | 'pr'`](https://github.com/renovatebot/renovate/blob/44.181.5/lib/config/types.ts#L577). There are **no `auto`/`on` values** in 44.181.5; a legacy `fetchReleaseNotes` boolean is migrated to `fetchChangeLogs` by [fetch-release-notes-migration.ts](https://github.com/renovatebot/renovate/blob/44.181.5/lib/config/migrations/custom/fetch-release-notes-migration.ts). The tag docs say the same: [docs/usage/configuration-options.md, `fetchChangeLogs`](https://github.com/renovatebot/renovate/blob/44.181.5/docs/usage/configuration-options.md#L1862) (live: https://docs.renovatebot.com/configuration-options/#fetchchangelogs). So EXPLORE's "`fetchChangeLogs: auto` default" note is wrong for this version, and the repo (which sets nothing) already runs `pr` = fully enabled.
- Stage gating: `embedChangelogs({upgrades, stage})` only fetches for upgrades whose resolved `fetchChangeLogs` equals the current stage (`'branch'` in the branch worker, `'pr'` in the PR worker), with **concurrency 10** — [workers/repository/changelog/index.ts](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/changelog/index.ts), callers [branch/index.ts L691](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/branch/index.ts#L691) and [pr/index.ts L301](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/index.ts#L301).

### Fetch pipeline (changelog "factory" architecture in 44.181.5)

[`getChangeLogJSON(config)`](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/index.ts) (per upgrade):
1. Requires `config.sourceUrl && currentVersion && newVersion` and `!equals(currentVersion, newVersion)` — **digest-only and commit-pin updates return null here, always** (no API call, no notes).
2. `detectPlatform(sourceUrl)` ([util/common.ts](https://github.com/renovatebot/renovate/blob/44.181.5/lib/util/common.ts#L22)): hostname in a family `knownHosts` list (github.com→github, **codeberg.org & codefloe.com→forgejo**, gitea.com→gitea, …), else substring heuristics (`…github…`→github, `…forgejo…`→forgejo, `…gitea…`→gitea), else a `hostRules` hostType match.
3. Dispatch through the fetcher map [`api`](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/api.ts) which registers **six** sources: `github`, `gitlab`, `gitea`, **`forgejo`**, `bitbucket`, `bitbucket-server` ([constants/platforms.ts](https://github.com/renovatebot/renovate/blob/44.181.5/lib/constants/platforms.ts)). `ForgejoChangeLogSource extends GiteaChangeLogSource` (same API, own HTTP client) — [forgejo/source.ts](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/forgejo/source.ts).
4. Base `ChangeLogSource.getChangeLogJSON` ([source.ts](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/source.ts)): token check (`hasValidToken`) → `getInRangeReleases(config)` **re-queries the dependency's own datasource** (helm/docker/whatever) for the in-range version list → per release picks tags (`getAllTags` via the family `*-tags` datasource; for github that's **GraphQL** [`queryTags`](https://github.com/renovatebot/renovate/blob/44.181.5/lib/util/github/tags.ts)) and builds **compare URLs** → `addReleaseNotes`.
5. [`addReleaseNotes`](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/release-notes.ts) per release, newest-first: match against the repo **CHANGELOG(.md) file** first (fetched via git trees/blobs; preference sort for `.md`), else the platform **release body** (GitHub: GraphQL [`queryReleases`](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/github/source.ts)), else a **compare-URL-only** note. Results cached in the package cache with TTL **55 min** (release <7 days old) / **~1 day** (<6 months) / **~10 days** (older) — `releaseNotesCacheMinutes()`. Fetch failures are best-effort: logged, notes skipped, PR unaffected.
6. Body rendering: [`### Release Notes`](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/hbs-template.ts) handlebars section (`<details><summary>repo (dep)</summary>` + per-version `### [vX]` + Compare Source + body) — matches the observed PR-127 shape. There is **no `dependencyChangelogsStart` marker** in 44.x (grep: 0 hits) — EXPLORE's detection heuristic (`### Release Notes`) is the right one.

### Which datasources can produce notes

Notes are **datasource-agnostic** — any dependency whose final upgrade config carries a `sourceUrl` on a recognized host gets notes; the datasource's job is only to supply that `sourceUrl` (and version lists). Support flags in-tree (`override readonly sourceUrlSupport`): `'package'` for docker, helm, github-releases/tags, git-tags, git-refs, go, conan, maven, …; `'release'` for npm, pypi, rubygems, deno, hermit, galaxy-collection, bitrise, buildpacks-registry ([datasource dir grep](https://github.com/renovatebot/renovate/tree/44.181.5/lib/modules/datasource)); `custom` datasources may emit `sourceUrl`/`changelogUrl` per result **and per release** ([custom/schema.ts](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/datasource/custom/schema.ts) — this repo's grafana-dashboards transform doesn't emit any). Plus Renovate ships a curated [source-urls.json](https://github.com/renovatebot/renovate/blob/44.181.5/lib/data/source-urls.json) (small: e.g. docker `node→nodejs/node`, `amd64/traefik→traefik/traefik`…) applied as manual metadata — it explains a few notes where the registry itself is silent.

### Does `platform: forgejo` render notes? The actual condition (why 63 PRs have them)

Yes — **the platform never gates changelogs at all**. The real conditions are: (1) `fetchChangeLogs !== 'off'` (default `pr` ✓), (2) the upgrade ends up with a `sourceUrl` whose host `detectPlatform` recognizes, (3) for **github.com sources a github token must exist** — [`hasValidToken`](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/github/source.ts) resolves `hostRules.find({hostType:'github', url:'https://api.github.com/'})`; `RENOVATE_GITHUB_COM_TOKEN` populates exactly this (docs: [running.md, GitHub.com token for changelogs](https://github.com/renovatebot/renovate/blob/44.181.5/docs/usage/getting-started/running.md#L249); [changelogs.md](https://github.com/renovatebot/renovate/blob/44.181.5/docs/usage/key-concepts/changelogs.md): "Fetching changelogs from github.com requires a GitHub token because GitHub blocks unauthenticated GraphQL API use" — GraphQL is used for both releases and tags, so the donor token is load-bearing, not optional), and (4) `currentVersion != newVersion`. The 63 notes-bearing PRs are exactly those whose datasource supplied a sourceUrl: Helm charts whose `index.yaml` has `sources`, Docker images carrying OCI labels `org.opencontainers.image.source` / `org.label-schema.vcs-url` ([docker datasource readme](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/datasource/docker/readme.md)), GitHub-native datasources (github-releases/tags, git-tags — e.g. k3s, system-upgrade-controller PRs 34/101 ✓ have notes), and the curated source-urls.json entries. A `MissingGithubToken` outcome even writes a loud PR-body warning ([pr/index.ts L351](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/index.ts#L351)) — absent from all 108 bodies, confirming the token path works today.
**Contradiction (docs vs code):** the [`fetchChangeLogs` docs platform list](https://github.com/renovatebot/renovate/blob/44.181.5/docs/usage/configuration-options.md#L1862) lists only Bitbucket/GitHub/GitLab, but 44.181.5 code registers `gitea`/`forgejo` changelog sources with cache namespaces (`changelog-forgejo-notes@v2`, …). The code is authoritative: gitea-family sources (incl. codeberg.org) are fetchable too — unverified against a live codeberg dep (wekan isn't there; see Q2).

### Body-size control (`fetchChangeLogLimit` does NOT exist)

`grep fetchChangeLogLimit lib/ docs/` → **0 hits**: no such option (or `changelogFetchLimit`) in 44.181.5. The only mechanisms:
- `addReleaseNotes` stops fetching older versions once collected notes exceed `platform.maxBodyLength()` **when `fetchChangeLogs === 'pr'`** — and Gitea/Forgejo's `maxBodyLength()` is **1,000,000** chars ([gitea/index.ts L1121](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/platform/gitea/index.ts#L1121), re-exported by the [forgejo platform](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/platform/forgejo/index.ts)) vs GitHub's 65536. That's why PR 127 is 353 KB — legitimate under the cap.
- Render-time `smartTruncate` keeps the Release Notes section intact when truncating over-limit bodies ([platform/utils/pr-body.ts](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/platform/utils/pr-body.ts)).
Net: on this instance body inflation is **unbounded in practice** (1 MB ceiling). The real mitigation knobs are *fewer/smaller note fetches* per rule (`fetchChangeLogs: "off"` via packageRules for families where bloat hurts — docs show exactly this recipe for huge-tag repos) or accepting the size.

## Q2 — Does custom-manager `sourceUrl` feed changelog lookup? (wekan diagnosis + working shapes)

### Why the `# changelog:` manager (manager #9) cannot ever work

1. **The regex matches** — I ran manager #9's `matchStrings` regex (flags `gms`) against the real `services/home/prod/Chart.yaml` with node: **2 matches**, groups `{depName:"wekan", currentValue:"12.99.0", registryUrl:"https://wekan.github.io/charts/", sourceUrl:"https://github.com/wekan/wekan"}` for both annotated entries. So file/regex shape is NOT the problem.
2. **The regex manager drops the group.** [`createDependency`](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/manager/custom/regex/utils.ts) copies into the dep **only** the named groups in [`validMatchFields`](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/manager/custom/utils.ts) = `depName, packageName, currentValue, currentDigest, datasource, versioning, extractVersion, registryUrl, depType, indentation`. There is **no `sourceUrl` in that list and no `sourceUrlTemplate` config key** — a `sourceUrl` capture group is silently discarded (only usable to *feed* whitelisted fields via `{{groups}}` in `*Template` fields, and no `sourceUrlTemplate` exists to feed). Root cause proven, matching upstream semantics: this is why PR 87 has no notes despite the annotation.
3. Side-effect: manager #9 still extracts two wekan deps (helm datasource, identical to the built-in `helmv3` ones minus sourceUrl); flatten/branchify dedup collapses them — it currently buys nothing and only adds duplicate work.
4. The generic lookup chain *would* honor a manager-set `sourceUrl` if one survived (`Object.assign(dep, upd)` in [fetch.ts](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/process/fetch.ts) keeps manager values unless the datasource returns its own non-nullish one — [assignKeys](https://github.com/renovatebot/renovate/blob/44.181.5/lib/util/assign-keys.ts) copies only non-nullish) — but with the whitelist in place, custom managers simply cannot deliver the field.

### How `sourceUrl` reaches the changelog fetcher (the fields that survive)

`datasource ReleaseResult.sourceUrl` → lookup `assignKeys(res, dependency, ['sourceUrl','changelogUrl',…])` ([lookup/index.ts L198](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/process/lookup/index.ts#L198)); package rules are re-applied at lookup once `sourceUrl` becomes known ("source-url" stage, [L240](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/process/lookup/index.ts#L240) — so `matchSourceUrls` rules work); then [`flattenUpdates`](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/updates/flatten.ts) merges repo-config + dep + update and runs `applyPackageRules` twice (`datasource-merge`, `update-type-merge`) before the branch upgrade is fixed. Because **`sourceUrl` and `sourceDirectory` are real packageRules-settable options** in 44.181.5 ([options L1870](https://github.com/renovatebot/renovate/blob/44.181.5/lib/config/options/index.ts#L1870); `sourceDirectory` L1879), a packageRule's `sourceUrl` lands on `BranchUpgradeConfig.sourceUrl` → feeds `getChangeLogJSON` → notes. **This is the sanctioned lever.**

Field-name verdicts (44.181.5, grepped against options + source):
- `sourceUrl` — ✅ exists, `parents: ['packageRules']`; **fetches notes** (drives the fetcher directly).
- `changelogUrl` — ✅ exists, `parents: ['packageRules']`, `stage: 'pr'`, but **link-only**: docs ([changelogs.md](https://github.com/renovatebot/renovate/blob/44.181.5/docs/usage/key-concepts/changelogs.md)): "This doesn't help with *fetching* the changelogs, but … Renovate will include a link to this URL in the PR body"; rendered as a `[changelog](…)` link in the Updates table/references ([body/index.ts `massageUpdateMetadata`](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/body/index.ts), templated with `template.compile(changelogUrl, upgrade, true)` → `{{…}}` refs work).
- `customChangelogUrl` — ❌ **does not exist in 44.181.5** (0 hits in options/source). Treat as not-available; do not put it in the plan.
- `gitRef` — not a changelog knob (datasource git ref).
- Datasource-provided `changelogContent` (nuget/nextcloud/etc.) flows through `embedChangelog` but is not user-configurable (no config option) — not a lever here.

### (a) Helm chart whose upstream is GitHub — the wekan case

Working shape (schema-validated, see recommended section): packageRule with `matchPackageNames:["wekan"]` + `matchFileNames:["services/home/prod/**"]` (the helm `helmv3` manager sets `depName = dep.name`, alias ignored for depName — [extract.ts L60](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/manager/helmv3/extract.ts#L60), so both wekan entries match) + `sourceUrl: "https://github.com/wekan/wekan"`.
**Honest caveat (live-verified today):** wekan's GitHub releases are tagged **`v13.40` (major.minor)** while the chart versions are `12.99.0 / 13.37.0` (semver 3-segment). The release-notes matcher needs a release whose tag ends with the chart version ([getExactReleaseMatch + fallbacks](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/release-notes.ts#L155)) — `v13.37` ≠ `13.37.0` → exact/fallback/extractVersion matches fail; wekan has no CHANGELOG.md whose headings carry `13.37.0`; the tag-vs-version **compare URL still builds** (semver coercion finds `v13.37` for `13.37.0`). Expected outcome: wekan PRs gain a Release Notes section with per-release **compare links but no embedded text**. (Codeberg fallback ruled out live: `codeberg.org/api/v1/repos/wekan/wekan` → 404.) Charts whose versions mirror upstream tags (external-dns→kubernetes-sigs/external-dns publishes `v1.24.0`-style tags, seaweedfs→seaweedfs/seaweedfs, loki→grafana/loki, reloader→stakater/Reloader tags `v2.2.21`, seaweedfs-csi-driver) DO get full notes — per-dep tag-format check needed in the plan (UNVERIFIED per dep; the mechanism itself is verified).

### (b) Docker image whose upstream GitHub repo is known

Working shape: one packageRule per upstream repo: `matchDatasources:["docker"]` + `matchPackageNames:[<image names as extracted>]` + `sourceUrl: "<literal repo>"`. Verified examples for the 45-list: `supabase/postgres-meta`→`supabase/postgres-meta`, `supabase/realtime`→`supabase/realtime`, `supabase/gotrue`→`supabase/gotrue`, `supabase/postgres`→`supabase/postgres`, `toolhive-operator`(+`-crds`)→`containers/toolhive`, `neo4j`→`neo4j/neo4j` (releases exist), `python`→`python/cpython` (tags `v3.15.2` match), `crawl4ai`→`unclecode/crawl4ai`, `llama-swap`→`mostlygeek/llama-swap` (tags `unified-vulkan-278` match its odd versioning — tag-equality via fallback `r.tag === version`). Requirements at fetch time: the upstream must have GitHub **releases or tags** whose names equal `v<version>`/`<version>` (plus the prefix forms `name@vX`/`name-vX`), else compare-links only. Literal URLs recommended (the option declares `supportsTemplating`, but packageRule-stage template resolution for `sourceUrl` was not verified live — mark templated forms **UNVERIFIED**).
Long-term correct fix for lab-built images: add `LABEL org.opencontainers.image.source="…"` to the Dockerfiles ([docker datasource readme](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/datasource/docker/readme.md)) — Renovate then auto-detects sourceUrl from the latest-stable tag's manifest labels (also explains why some ghcr images have notes and same-vendor others don't).

## Q3 — Grafana dashboards, digest pins, git-refs pins

- **Grafana dashboards (PRs 120–122, 79)**: no fetchable changelog exists (grafana.com revisions aren't a git platform source). Two link-level options, both schema-verified:
  1. **packageRule `changelogUrl` (recommended)**: `matchDatasources:["custom.grafana-dashboards"]` + `"changelogUrl": "https://grafana.com/grafana/dashboards/{{packageName}}/changelog"` — `{{packageName}}` is the gnetId (manager #7 captures it) and `changelogUrl` is compiled with the upgrade context in the body renderer (verified in body/index.ts). Renders a `[changelog]` link per dashboard in the Updates table. (Exact grafana.com URL path shape — `/dashboards/<id>/changelog` — UNVERIFIED live; `…/versions` is the documented page.)
  2. customDatasource `transformTemplates` emitting `changelogUrl`/`sourceUrl` — the [custom datasource schema](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/datasource/custom/schema.ts) accepts result-level and per-release `sourceUrl`/`sourceDirectory`/`changelogUrl`/`homepage`; JSONata can compose e.g. `{"releases":[{"version": $string(revision)}], "changelogUrl": "https://grafana.com/grafana/dashboards/" & $string(id) & "/versions"}`. Works but puts display metadata in the datasource; packageRules is cleaner.
  - Body knobs for "Release Notes-adjacent" static text: `prBodyNotes` (mergeable, templatable, works in packageRules), `prBodyDefinitions` + `prBodyColumns` (custom table columns), `prBodyTemplate` (section order) — all exist in 44.181.5 ([options L2849/L3423/L3468/L3476](https://github.com/renovatebot/renovate/blob/44.181.5/lib/config/options/index.ts#L2849)). Recommended: don't fake a Release Notes section for dashboards; use the `changelogUrl` link (option 1).
- **Digest pins (PRs 2, 106, 1-part-of)** and **git-refs commit pins (PRs 1, 3)**: `getChangeLogJSON` returns null when `currentVersion` equals `newVersion` ([changelog/index.ts](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/index.ts) — for digest updates `newVersion` is the same version, for git-refs the *branch* is the version) — **structurally impossible to attach notes**; the fallback would have to diff two commit SHAs, which 44.181.5 changelog code never does. Only mitigation: accept-and-document, optionally an explicit documentation rule `"matchUpdateTypes":["digest"], "fetchChangeLogs":"off"` (no API cost either way — the early return precedes any request).
- No `writeChangelogs` / `changelogMessage` / `changelogEntry` options exist in 44.181.5 (options grep) — EXPLORE's guesses should be dropped from the plan.

## Q4 — Retro-fixing the 45 open PRs: exact nightly-run semantics

Every nightly run **re-renders the body of every open PR and updates it in place when the content changes — no rebase, no dependency change, no config-hash gate**:
- The branch worker calls `ensurePr` for every managed branch each run ([branch/index.ts L1029](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/branch/index.ts#L1029)); `ensurePr` runs `embedChangelogs(stage 'pr')`, builds `prBody = getPrBody(...)`, then compares `existingPrBodyHash === hashBody(prBody)`; if title, **body hash**, target branch and labels all match it logs "does not need updating"; **any** body change (new notes section, new `[changelog]` link, new prBodyNotes) calls `platform.updatePr({number, prTitle, prBody})` in place ([pr/index.ts L420–L520](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/index.ts#L420)).
- `hashBody` = SHA-256 over the body with the `<!--renovate-debug:…-->` footer, Reviewable marker, emoji, whitespace and heading hashes removed ([modules/platform/pr-body.ts](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/platform/pr-body.ts)). The `renovate-config-hash` marker exists but is consulted only for the **onboarding** PR ([onboarding/branch/index.ts L65](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/onboarding/branch/index.ts#L65)) — a renovate.json change never forces a rebase of update PRs; it changes the body, which changes the hash, which triggers the in-place update.
- Caveats/exceptions that would skip a PR that run: `stopUpdatingLabel`, pending internal checks (`minimumReleaseAge` pend), Branches/Commits/HourlyCommits limits, dryRun. None apply to this repo's 108 (automerge-family PRs get body updates too; body updates commit nothing).
- Cost of the first post-merge nightly: changelog package caches are cold (TTLs 55 min/1 d/10 d < 24 h cadence), so expect a one-time GitHub sweep over **all** notes-eligible PRs (≈300–650 API calls — see Q5), then ~108×(releases+tags) again the following nights, steady-state small.
- Forced mechanisms exist and **all work on platform:forgejo** (they are body-checkbox/label based, not platform-API based): the PR-body `- [ ] <!-- rebase-check -->` checkbox ([body/controls.ts](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/body/controls.ts) + parsed in [pr-body.ts](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/platform/pr-body.ts)), `rebaseLabel` default `rebase` / `recreateLabel` default `recreate` ([branch/index.ts L82](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/branch/index.ts#L82)), Dependency-Dashboard per-PR checks and the **"Click on this checkbox to rebase all open PRs at once"** control ([dependency-dashboard.ts L614–616](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/dependency-dashboard.ts#L614)), plus global `rebaseAllOpenBranches` (option L3842). **None is needed** for this ticket's config change — body refresh is automatic. Recommendation: keep `dependencyDashboard` state as-is (EXPLORE: not currently enabled — enabling it is a plan decision, not a changelog requirement).

## Q5 — Token / rate-limit adequacy at 108-PR scale

- The donor token is exactly what the GitHub changelog source checks (`hostRules github @ api.github.com`); it needs **read-only** scope only ([running.md L249–254](https://github.com/renovatebot/renovate/blob/44.181.5/docs/usage/getting-started/running.md#L249)). Authenticated core limit: 5000 req/h; GraphQL shares the 5000 point budget (GitHub REST/GraphQL rate-limit docs: https://docs.github.com/en/rest/using-the-rest-api/rate-limits-for-the-rest-api).
- Per notes-eligible PR per cold run: GraphQL `queryReleases` (1–3), GraphQL tags `queryTags` (1, memoized per repo+run), REST repo meta + git tree + blob (≤3, memcached per run + packageCache by TTL); in-range release lookup re-queries the **dep's own registry** (helm/docker), not GitHub. Cold worst case ≈ 500 calls; warm steady state far less (release entries 55 min / notes 1–10 d TTLs). 108 PRs/night is **comfortable** (<15% of an hour's budget in the worst cold night; the big body-refresh night is one-off). The daily `prHourlyLimit: 0` doesn't multiply this (new PRs are bounded by actual releases).
- GitHub **secondary/abuse limits** are handled: [http/github.ts L143–198](https://github.com/renovatebot/renovate/blob/44.181.5/lib/util/http/github.ts#L143) classifies 403 rate-limit / secondary responses; changelog fetches are best-effort (failure → warn, no notes that run, retry after TTL) — a throttled run loses notes for a night, never corrupts PRs. Concurrency is already bounded (10 for changelog embed; 5 default queue concurrency).
- Knobs that actually exist in 44.181.5 (no `fetchChangeLogLimit`/`changelogFetchLimit`/`changelogCacheTtl` — 0 hits):
  - `cacheTtlOverride` (global-only; option L3410) with namespaces `changelog-github-notes@v2`, `changelog-github-release`, `changelog-forgejo-*`, `datasource-docker`, … ([util/cache/package/namespaces.ts](https://github.com/renovatebot/renovate/blob/44.181.5/lib/util/cache/package/namespaces.ts)) — e.g. raise changelog namespaces' TTL to quiet the nightly re-fetch.
  - Per-family `"fetchChangeLogs": "off"` packageRules (docs' own recipe for tag-heavy upstreams like aws-sdk-go-v2).
  - `prBodyColumns` / `changelogUrl` don't change API cost; ordering is cosmetic.

## Recommended config shape (exact keys — validated against the running version)

All keys passed `validate_config` with the **bundled `renovate: 44.181.5`** CLI via `global-renovate` MCP (`Config validated successfully`); `lint_config` clean except one deliberately action-less probe rule. Keys cross-checked in `config/options/index.ts` at tag 44.181.5.

```jsonc
{
  // Explicit about the default; the ONLY changelog "modes" in 44.x (no auto/on/off).
  "fetchChangeLogs": "pr",

  "packageRules": [
    // A) Helm deps whose index.yaml lacks `sources` — point the fetch at upstream GitHub.
    //    matchDatasources guards against same-name docker/image deps (e.g. loki).
    { "description": "wekan: upstream GitHub (chart index has no sources; expect compare-links-only — GitHub tags are vMAJOR.MINOR)",
      "matchPackageNames": ["wekan"],
      "matchFileNames": ["services/home/prod/**"],
      "sourceUrl": "https://github.com/wekan/wekan" },
    { "description": "external-dns", "matchDatasources": ["helm"], "matchPackageNames": ["external-dns"],
      "sourceUrl": "https://github.com/kubernetes-sigs/external-dns" },
    { "description": "seaweedfs", "matchDatasources": ["helm"], "matchPackageNames": ["seaweedfs"],
      "sourceUrl": "https://github.com/seaweedfs/seaweedfs" },
    { "description": "seaweedfs-csi-driver", "matchDatasources": ["helm"], "matchPackageNames": ["seaweedfs-csi-driver"],
      "sourceUrl": "https://github.com/seaweedfs/seaweedfs-csi-driver" },
    { "description": "loki", "matchDatasources": ["helm"], "matchPackageNames": ["loki"],
      "sourceUrl": "https://github.com/grafana/loki" },
    { "description": "reloader", "matchDatasources": ["helm"], "matchPackageNames": ["reloader"],
      "sourceUrl": "https://github.com/stakater/Reloader" },
    { "description": "erpnext", "matchDatasources": ["helm"], "matchPackageNames": ["erpnext"],
      "sourceUrl": "https://github.com/frappe/erpnext" },

    // B) Docker images lacking OCI source labels — one rule PER upstream repo (one literal sourceUrl each).
    //    Planner: verify each upstream tags/releases match the image version strings (see caveats).
    { "description": "supabase suite", "matchDatasources": ["docker"],
      "matchPackageNames": ["supabase/postgres-meta", "supabase/realtime", "supabase/gotrue", "supabase/postgres"],
      "sourceUrl": "https://github.com/supabase/supabase" },
    // NOTE: split this rule if per-image repos differ (postgres-meta/realtime/gotrue each also exist as
    // standalone repos with matching tags — plan decision, both shapes validate).
    { "description": "toolhive operator(+crds)", "matchDatasources": ["docker"],
      "matchPackageNames": ["toolhive-operator", "toolhive-operator-crds"],
      "sourceUrl": "https://github.com/containers/toolhive" },
    { "description": "neo4j", "matchDatasources": ["docker"], "matchPackageNames": ["neo4j"],
      "sourceUrl": "https://github.com/neo4j/neo4j" },
    { "description": "python images", "matchDatasources": ["docker"], "matchPackageNames": ["python", "docker.io/library/python"],
      "sourceUrl": "https://github.com/python/cpython" },
    // … same shape for crawl4ai→unclecode/crawl4ai, getodk→getodk/central-backend, tika→apache/tika,
    //   postiz→gitroomhq/postiz-app, karakeep→karakeep-app/karakeep, vllm-radiance / magiccodingman (verify),
    //   ilias→ILIAS eV (no GitHub releases — skip/verify), minuspod, audiobookrequest, spotdl …

    // C) Grafana dashboards: curated link only (no fetchable notes). `changelogUrl` is templated
    //    with the upgrade context — {{packageName}} = gnetId. Verified render path in body/index.ts.
    { "description": "grafana dashboards: curated changelog link",
      "matchDatasources": ["custom.grafana-dashboards"],
      "changelogUrl": "https://grafana.com/grafana/dashboards/{{packageName}}" },

    // D) Optional hygiene/documentation — digest & commit-pin updates can never produce notes (early return):
    { "description": "digest updates: no changelog fetch (versions equal — structurally note-less)",
      "matchUpdateTypes": ["digest"], "fetchChangeLogs": "off" }
  ]

  // E) customManagers #9 (`# changelog:`/`# sourceUrl:`): proven INERT (capture-group whitelist).
  //    Recommendation: delete manager #9 + the two `# changelog:` lines in services/home/prod/Chart.yaml
  //    (and the mariadb-operator `# sourceUrl:` line after verifying it too) — it can never do what it claims.
  //    Do NOT try to "fix" it: regex managers cannot emit sourceUrl in 44.x.
  //    Caution: tests/renovate/* suites read manager regexes from renovate.json at run time —
  //    removing a manager must land together with its suite updates (agent-test scope).
}
```

UNVERIFIED / flagged:
- Per-dep **tag-format fit** for each B-rule (mechanism verified; per-repo tag equality spot-checks needed — `getExactReleaseMatch` + `v`/prefix fallbacks govern). Where tags don't align the PR still gets compare links.
- Grafana.com exact changelog-page URL shape (`/dashboards/<id>` is verified-existing as a page; `/changelog` suffix not live-probed) — pick in plan.
- Templated `{{…}}` inside packageRule `sourceUrl` — option declares `supportsTemplating` but I did not observe packageRule-stage compilation; use literal URLs.
- `customChangelogUrl`, `fetchChangeLogLimit`, `changelogCacheTtl`, `writeChangelogs`, `changelogMessage`, `prBodyNoteTemplate`, `auto/on/off` values — **all absent in 44.181.5**; any source suggesting them for this version is describing a different (older or future) release.
- **45.x**: PR #124 offers 45.4.0. Nothing here was verified against 45.x (this world's 44.181.5 tree is the contract); if Renovate is upgraded, re-run `validate_config` + this checklist before relying on the notes config (UNVERIFIED for 45).

## Cannot fix retroactively (feeds the sibling-loop carry-over)

1. **PRs 1, 2, 3, 106 (digest / commit pins)** — notes impossible by design (`currentVersion == newVersion` early return). Document; optionally rule D.
2. **PRs 79, 120, 121, 122 (grafana dashboards)** — no fetched notes ever possible; best achievable = curated `[changelog]` link via C-rule.
3. **PR 87 (wekan)** — even with the sourceUrl fix, notes are **compare-links-only** (GitHub tags `v13.40` vs chart `13.37.0`; no CHANGELOG headings match). Accept, or upstream-only fix (wekan publishing 3-segment tags / index.yaml sources).
4. **Vendor images without GitHub releases or with misaligned tags** (neo4j minor releases have tags but sparse release bodies; ubuntu/ilias/magiccodingman-style images: verify or skip) — at best compare links, at worst nothing.
5. **PR bodies already merged/closed** — obviously out; and **already-merged historical PRs** never get notes.
6. **Body-size inflation itself** (353 KB precedent) — not fixable by any 44.x knob below the 1 MB Forgejo ceiling; per-family `fetchChangeLogs:"off"` on the worst offenders is the only dam.

## Contradictions & how they were weighed

- **Launch brief / EXPLORE premise** said `fetchChangeLogs` is `auto/on/off` with default `auto`; the running tree says `off|branch|pr` default `pr`. Weighed: extracted tag source + bundled docs + MCP validator (all 44.181.5) agree — brief premise corrected.
- **Docs platform list** (Bitbucket/GitHub/GitLab only) vs **code** (gitea+forgejo changelog sources, codeberg knownHost, `changelog-forgejo-*` cache namespaces): code wins for capability, docs cited for policy (donor-token requirement).
- **`customChangelogUrl`** (exists in some upstream-forever lore / possibly other releases) vs 44.181.5 grep: absent here — excluded from the recommendation.
- **wekan manager theory** (EXPLORE: "regex misses shape?") vs test: regex matches; the group whitelist is the cause. Settled by direct execution.

## Implications for the plan

1. The feature is **packageRules-only**: no `fetchChangeLogs` change needed (already `pr`), no manager-#9 repair possible (delete it, replace with sourceUrl rules). One or two chunks max.
2. `tests/renovate/*` read renovate.json regexes/manager shapes at run time — a manager removal + rules addition must update the affected suites in the same wave (agent-test first, per pipeline convention).
3. Acceptance test shape: after merge + one nightly, previously-NO-RN PRs in families A/B grow `### Release Notes` or `[changelog]` links **in place** (no rebase); carry-over list above stays NO-RN — don't gate on those.
4. Validation legs available offline: `global-renovate` `validate_config`/`lint_config` (44.181.5 bundled — verified working this run); `resolve_config` diff pre/post; the nightly run itself is the live leg (no local dry_run credentials).
5. Version risk: PR #124 wants Renovate 45.4.0 — the plan should decide whether to land this on 44.181.5 (safe, verified) and re-verify post-upgrade.

## Open questions

1. Per-image upstream/tag audit for the B-rules (list above is researched-shape but not exhaustive; a dev leg should confirm tag alignment per entry before merging — cheap `git ls-remote --tags` / releases API checks).
2. Split the supabase rule per standalone repo (`supabase/postgres-meta` etc. exist with aligned tags) or one umbrella → owner/plan taste.
3. Whether to also drop the now-dead `# changelog:`/`# sourceUrl:` Chart.yaml annotations and which tests/renovate suites reference manager #9.
4. `grafana.com` link target: dashboard page vs `/versions` vs `/changelog` (cosmetic).

---

# ROUND 2 — adversarial re-verification of Q2 (2026-12-03, second `agent-research` round)

Mandate: re-verify Q2's central claim from scratch because the OWNER disputes it. Owner's verbatim counter-position: *"It was working fine? I think the issue was the placement of the tags. There's no way they dropped sourceUrl captures. You need to do more research here."* + a steer toward regex-based solutions instead of the landed 20 literal `sourceUrl` packageRules.

Nothing below reuses round 1's quotes: the 44.181.5 tree was re-downloaded (`codeload` tarball, read file-by-file), the **real published CLI `renovate@44.181.5` was npm-installed and executed** in a temp dir, and the live PR bodies / upstream tag data were re-fetched.

## Round-2 TL;DR (8 lines)

1. **The field-path claim stands, and is stronger than round 1 said**: 44.181.5 does not merely "drop" a `sourceUrl` capture — its config validator **rejects** any `customManagers` entry that carries `sourceUrl` or `sourceUrlTemplate` (`Custom Manager contains disallowed fields`), proven by running the real binary.
2. Manager #9 was doubly decorative: the `# changelog:` matches captured `sourceUrl` and the runner discarded it; the `mariadb` `# sourceUrl:` line **never even matched** (`repository: oci://…` fails the `(?<registryUrl>https?://\S+)` group).
3. **But round 1's ROOT-CAUSE attribution for PR 87 is WRONG, and the owner is right about that part.** PR 87's own body proves the upgrade already had `sourceUrl` (`([source](https://github.com/wekan/wekan))`), which only renders when `sourceUrl` is set — supplied by the **helm datasource** from `index.yaml sources` (446/446 wekan entries carry it), not by the manager.
4. In 44.181.5, **sourceUrl present + zero tag/release correspondence ⇒ NO "### Release Notes" section at all** (not even compare links). Verified in code and by execution over the real wekan tag/version data: 0 compare-URL pairs, 0 release-list matches, 0 CHANGELOG heading matches across the whole 12.99.0→13.37.0 range.
5. So PR 87's empty body is *evidence of tag mismatch*, not of a missing sourceUrl — exactly the owner's "placement of the tags" intuition. 10 more live no-RN PRs show the same provable shape.
6. Corollary that matters for the landed config: the wekan `sourceUrl` rule (and `golang`) are **no-ops** — the datasource already delivers the identical URL; those PRs gain nothing from it.
7. The lever that actually flips wekan from "no section" to "compare-links section" is **`versioning: "semver-coerced"`** (verified: 38/38 adjacent version pairs resolve their tags; default `helm` versioning resolves 0/38). Needs its own validation leg — it changes update resolution too.
8. The owner's regex wish is **not available now or later**: Renovate `main` (latest release 45.14.1) has the identical `validMatchFields` and the identical `customManagers` allowed-keys list.

## Verdict — Q2f

**V3 (partial), with the split stated precisely:**

- **CONFIRMED (and strengthened):** the regex custom manager cannot deliver `sourceUrl` in 44.181.5. Three independent legs: (i) the copy loop is driven by a 10-field whitelist that excludes it and there is no `sourceUrlTemplate`; (ii) config validation hard-errors on `sourceUrl`/`sourceUrlTemplate` inside `customManagers` — observed live from the 44.181.5 binary; (iii) the executed extraction of the real Chart.yaml with manager #9's verbatim `matchStrings` yields deps with **no** `sourceUrl` key while the regex demonstrably captures one.
- **REFUTED:** "…therefore manager #9 is the root cause of PR 87 having no Release Notes section." PR 87 already had `sourceUrl`; the annotation was never in the data path for it.
- **Owner's tag-placement point: TRUE for PR 87** (and ≥10 sibling PRs) — but as the *proximate* cause of the missing section, not as a vindication of the annotation, which never worked.
- **Also corrected:** round 1's TLDR item 10 ("wekan PRs gain a Release Notes section with compare links but no embedded text") is false under 44.181.5's default `helm` versioning — wekan gains nothing from a `sourceUrl` rule.

**Head-on answer to the owner's implicit question** (could the old annotations ever have produced the notes section on PR 87): **No.** 44.181.5 refuses `sourceUrl` inside a `customManagers` block and its regex runner copies only the 10 whitelisted groups, so the annotation could not have reached the changelog fetcher — and the repo's config was *valid*, which itself proves no such field was present. PR 87 in fact ran with `sourceUrl = https://github.com/wekan/wekan` (visible in its own body), and still got no section, because wekan's tags (`v13.37`) can never equal the chart versions (`13.37.0`) under the `helm` versioning in use — the tags, as you said, are the reason this PR has no notes. The annotation was decorative in both directions: it also never matched the mariadb case at all.

## Q2a — the field-copy path, fresh eyes (tag `44.181.5`)

**(1) The direct copy list — the only writer of dep fields.** [`lib/modules/manager/custom/utils.ts` L5–16](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/manager/custom/utils.ts#L5):

```ts
export const validMatchFields = [
  'depName', 'packageName', 'currentValue', 'currentDigest', 'datasource',
  'versioning', 'extractVersion', 'registryUrl', 'depType', 'indentation',
] as const;
```

No `sourceUrl`. [`lib/modules/manager/custom/regex/utils.ts` L55–76](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/manager/custom/regex/utils.ts#L55) is the only place a captured group becomes a dep field — the loop is over that list and nothing else:

```ts
for (const field of validMatchFields) {
  const fieldTemplate = `${field}Template` as keyof RegexManagerTemplates;
  const tmpl = config[fieldTemplate];
  if (tmpl) { …updateDependency(dependency, field, compiled); }
  else if (groups[field]) { updateDependency(dependency, field, groups[field]); }
}
```

`updateDependency` ([L17–43](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/manager/custom/regex/utils.ts#L17)) has three special cases (`registryUrl`, `datasource`, `indentation`) and a `default: dependency[field] = value` — so *any* whitelisted field passes through, and a group whose name isn't in the list is never read at all. [`custom/regex/index.ts` L27–86](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/manager/custom/regex/index.ts#L27) adds nothing but `deps`/`matchStrings`/templates to the result.

**(2) `customFieldTemplates` does not exist in 44.181.5** (the launch brief's premise): `grep -rn customFieldTemplates lib/ docs/` → **0 hits**, and the live docs likewise (`docs.renovatebot.com/configuration-options/` has 0 occurrences of `customFieldTemplates` and 0 of `sourceUrlTemplate`). The template surface is exactly [`RegexManagerTemplates` L8–18](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/manager/custom/regex/types.ts#L8) — `depName/packageName/datasource/versioning/depType/currentValue/currentDigest/extractVersion/registryUrl` — mirrored key-for-key by the config options whose `parents: ['customManagers']` ([`config/options/index.ts` L3542–3682](https://github.com/renovatebot/renovate/blob/44.181.5/lib/config/options/index.ts#L3542)). **No `sourceUrlTemplate` anywhere**: `grep -rn sourceUrlTemplate lib/ docs/` → 0 hits.

**(3) No `extraFields`-like / `definition` / `regexTokens` mechanism in 44.181.5.** `customManagers` accepts exactly two flavours ([`custom/api.ts` L5–8](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/manager/custom/api.ts#L5): `regex`, `jsonata`); `customType.allowedValues = ['jsonata','regex']` ([options L3547](https://github.com/renovatebot/renovate/blob/44.181.5/lib/config/options/index.ts#L3547)). Greps for `regexTokens` and `extraFields` under `lib/` → **0 hits**. The JSONata twin is *equally* closed: [`custom/jsonata/utils.ts` L74–91](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/manager/custom/jsonata/utils.ts#L74) loops the same `validMatchFields`, and its zod result schema [`jsonata/schema.ts` L3–14](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/manager/custom/jsonata/schema.ts#L3) lists the same 10 keys (zod's default object behaviour strips the rest). `grep -rn sourceUrl lib/modules/manager/custom/` → **0 hits**, i.e. no custom-manager code touches the field at all.

**(4) Is there a permissive schema that would carry `sourceUrl` if set?** There is **no `lib/modules/manager/schema.ts` in this tag** (file absent). Extracted deps are plain objects; the only gate is [`checkIsValidDependency`](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/manager/custom/utils.ts#L35) (presence of depName/packageName + currentValue/currentDigest + datasource) — it never strips or reshapes fields — and [`PackageDependency.sourceUrl?: string | null` at `modules/manager/types.ts` L210](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/manager/types.ts#L210) makes the field legal. Downstream a manager-set value would indeed be honoured: [`process/fetch.ts` L172](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/process/fetch.ts#L172) `Object.assign(dep, upd)`, then [`lookup/index.ts` L199–213](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/process/lookup/index.ts#L199) `assignKeys(…'sourceUrl'…)` which copies only non-nullish values ([`util/assign-keys.ts` L10–17](https://github.com/renovatebot/renovate/blob/44.181.5/lib/util/assign-keys.ts#L10) — so a datasource value **overwrites** the manager's), plus the `source-url` package-rule re-apply at [`lookup/index.ts` L240–248](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/process/lookup/index.ts#L240).
**So: the owner's "permissive schema" half is right, the "permissive copy path" half is not** — and on top of the copy loop there is a hard config-validation wall:

**(5) The validator forbids the field outright** — [`lib/config/validation.ts` L679–711](https://github.com/renovatebot/renovate/blob/44.181.5/lib/config/validation.ts#L679):

```ts
if (key === 'customManagers') {
  const allowedKeys = ['customType','description','fileFormat','managerFilePatterns',
    'matchStrings','matchStringsStrategy','depNameTemplate','packageNameTemplate',
    'datasourceTemplate','versioningTemplate','registryUrlTemplate','currentValueTemplate',
    'extractVersionTemplate','autoReplaceStringTemplate','depTypeTemplate'];
  … errors.push({ …, message: `Custom Manager contains disallowed fields: ${disallowedKeys.join(', ')}` });
```

`sourceUrl` is a **`parents: ['packageRules']`-only option** ([`options/index.ts` L1869–1877](https://github.com/renovatebot/renovate/blob/44.181.5/lib/config/options/index.ts#L1869)), which is why the validator's message literally says so (see Q2b run B). This is a *stronger* form of round 1's claim: had anyone ever written `sourceUrl` into manager #9, the repo config would have been **invalid** and Renovate would have made no PRs at all — which contradicts 108 open PRs.

## Q2b — empirical proof with the real 44.181.5 binary (executed, not read)

Environment: `node v26.5.0`, npm registry reachable, `npm i renovate@44.181.5` in `/tmp/opencode/r2bin`, `renovate --version` → `44.181.5`. **Honest caveat:** 44.181.5's `engines` want node `^24.11.0`, so every run logs `Unsupported node environment detected. Please update your node version.` and exits `1` *after* completing the phase — every output below is complete; the non-zero exit is that guard, not a failed leg. No Docker needed or used.

Fixture: `/tmp/opencode/r2/fixture/` built from `git show fab8d374a:` — `services/home/prod/Chart.yaml` (both wekan entries with `# changelog:`) + `charts/mariadb-operator/Chart.yaml` (`# sourceUrl:`), and `renovate.json` = `{"customManagers":[<manager #9 verbatim>]}`.

Run A — `cd /tmp/opencode/r2/fixture && LOG_FORMAT=json LOG_LEVEL=info renovate --platform=local --dry-run=extract --autodiscover=false`:

```
"stats":{"managers":{"helmv3":{"fileCount":2,"depCount":17},"regex":{"fileCount":1,"depCount":2}}}
== manager=regex file=services/home/prod/Chart.yaml
 {"currentValue":"12.99.0","datasource":"helm","depName":"wekan","packageName":"wekan","registryUrls":["https://wekan.github.io/charts/"],"replaceString":"- name: wekan\n  version: 12.99.0\n  repository: https://wekan.github.io/charts/\n  # changelog: https://github.com/wekan/wekan"}
 (×2, identical)
== manager=helmv3 file=services/home/prod/Chart.yaml
 {"currentValue":"12.99.0","depName":"wekan","packageName":"wekan","registryUrls":["https://wekan.github.io/charts/"]}   (×2)
```

The `regex` deps carry **no `sourceUrl` key**, while their own `replaceString` shows the match consumed the `# changelog:` line — i.e. the group was captured and then dropped, not the regex failing. And the extraction stats show `regex.fileCount = 1`: **manager #9 produced nothing at all from `charts/mariadb-operator/Chart.yaml`**. Direct regex check (`node /tmp/opencode/r2/m9check.mjs`, same `matchStrings[0]`):

```
home/prod/Chart.yaml => matches: 2 [{"depName":"wekan","currentValue":"12.99.0","registryUrl":"https://wekan.github.io/charts/","sourceUrl":"https://github.com/wekan/wekan"}, …]
charts/mariadb-operator/Chart.yaml => matches: 0 []
registryUrl sub-pattern https?://\S+ matches "oci://ghcr.io/mariadb-operator/charts": false
```

Run B — same fixture, control config (`depTypeTemplate` + `sourceUrlTemplate` in one manager, manager-level `sourceUrl` in another). Verbatim 44.181.5 output:

```
level 30 "Found renovate config errors" errors=[
  {"topic":"Configuration Error","message":"Custom Manager contains disallowed fields: sourceUrl"},
  {"topic":"Configuration Error","message":"Custom Manager contains disallowed fields: sourceUrlTemplate"},
  {"topic":"Configuration Error","message":"Invalid configuration option: customManagers[0].sourceUrlTemplate"}]
level 40 "Found renovate config warnings" warnings=[{"topic":"customManagers[1].sourceUrl",
  "message":"\"sourceUrl\" can't be used in \"custom.regex[1]\", as it can only be used in `packageRules`."}]
level 40 "Repository has invalid config" → no extraction happened at all
```

Runs D/E — `--dry-run=lookup` (network to `wekan.github.io/charts` worked), reading the `packageFiles with updates` debug record:

| run | repo config | wekan dep at lookup |
|---|---|---|
| E | `{}` (built-in helmv3 only) | `sourceUrl: "https://github.com/wekan/wekan"`, `homepage: "https://wekan.fi"`, `versioning: "helm"`, update `12.99.0 → 13.41.0` |
| D | landed-shape `packageRule{matchPackageNames:["wekan"], matchFileNames:["services/home/prod/**"], sourceUrl:"https://example.com/MARKER-SOURCEURL"}` | **still** `sourceUrl: "https://github.com/wekan/wekan"` at lookup (the datasource value wins there via `assignKeys`; the rule re-applies later at flatten with an identical literal for the real rule) |

Legs that could **not** be run offline and are therefore settled by code + live-data arithmetic instead: the actual GitHub changelog fetch (needs the donor token — no GitHub credentials in agent sessions: `env | grep -i 'github_token|gh_token'` → 0, `gh` absent), and a full PR-body render (the `local` platform forces `dryRun` to `lookup`/`extract`, see [`modules/platform/local/index.ts` L13–21](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/platform/local/index.ts#L13) and its readme).

## Q2c — the tag-placement hypothesis on its own terms

Gate chain in 44.181.5 (all at tag): `getChangeLogJSON` requires `sourceUrl && currentVersion && newVersion` and `!equals(current, new)` ([`changelog/index.ts` L20–26](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/index.ts#L20)) → [`source.ts` `getChangeLogJSON`](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/source.ts#L110) needs ≥2 valid in-range releases (L150–173) and builds a **compare URL only when both refs resolve** (L226–233), where a ref is a tag from [`findTagOfRelease` L271–302](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/source.ts#L271) else `release.gitRef` ([`getRef` L304–325](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/source.ts#L304)) — helm index releases have no `gitRef` → then [`addReleaseNotes`](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/release-notes.ts#L475) starts at `hasReleaseNotes: false` (L488), tries the CHANGELOG-md heading path ([`getReleaseNotesMd` L352–448](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/release-notes.ts#L352): a heading *word* must `include(version)`, L401–410), then the platform release list ([`getReleaseNotes` L157–181](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/changelog/release-notes.ts#L157): `getExactReleaseMatch` plus the fallback `r.tag === version || r.tag === 'v'+version`), and only then *"If there is no release notes, at least try to show the compare URL"* (L523–526) — and it sets `hasReleaseNotes = true` **only if some version got a notes object** (L562–564). Finally [`pr/index.ts` L322–343/L367](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/index.ts#L322) copies that flag onto the upgrade and [`pr/body/changelogs.ts` L8–12](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/body/changelogs.ts#L8) returns **the empty string** when it is false.

**Answer: with zero tag/release correspondence, 44.181.5 emits NOTHING — not a compare-links-only section.** The compare-link fallback is itself gated on a tag hit, so "sourceUrl present + no tag match" ⇒ `hasReleaseNotes:false` ⇒ no `### Release Notes` header at all. Consequently PR 87's empty body **cannot** be used as proof that `sourceUrl` was absent — and it wasn't absent:

- PR 87 body (live, `GET /repos/CuratedForest/SpencersLab/pulls/87`): `| [wekan](https://wekan.fi) ([source](https://github.com/wekan/wekan)) | major | 12.99.0 → 13.37.0 |`. The `([source](…))` suffix is emitted **only if `sourceUrl` is set** — [`pr/body/index.ts` L32–48](https://github.com/renovatebot/renovate/blob/44.181.5/lib/workers/repository/update/pr/body/index.ts#L32).
- Where it came from: the **helm datasource** — [`datasource/helm/index.ts` L42–44](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/datasource/helm/index.ts#L42) (`sourceUrlSupport = 'package'`, "determined from the `home` field or the `sources` field") + [`helm/schema.ts` L46–53/L65](https://github.com/renovatebot/renovate/blob/44.181.5/lib/modules/datasource/helm/schema.ts#L46); `https://wekan.github.io/charts/index.yaml` has `sources: ['https://github.com/wekan/wekan']` on **446/446** entries, including `12.99.0` (2026-11-06) and `13.37.0` (2026-11-29, the PR-87 target). Pre-change config (`git show fab8d374a:renovate.json`) has **zero** `sourceUrl` in packageRules, so no rule supplied it.
- Why no notes anyway (executed, real data, `node /tmp/opencode/r2/tagcheck2.mjs` using the **compiled 44.181.5 versioning modules** + verbatim ports of `findTagOfRelease`/`getExactReleaseMatch`): tags via `git ls-remote --tags https://github.com/wekan/wekan` (2663 refs; recent ones `v13.37 … v13.42`, i.e. **major.minor only**); versions from `index.yaml` in `(12.99.0, 13.37.0]`.

| versioning used by the dep | `isVersion("v13.37")` | `equals("v13.37","13.37.0")` | compare-URL pairs / release matches / md-heading matches over the 29-pair range |
|---|---|---|---|
| `helm` (**what wekan actually uses**) | false | throws→no | **0 / 0 / 0** |
| `semver` | false | throws→no | 0 / 0 / 0 |
| `docker` | true | false | 0 / 0 / 0 |
| `semver-coerced` | true | true | **38 / 0 / 0** |

  (control built into the same script: `findTagOfRelease(external-dns, 1.25.0)` → `v1.25.0`, so the port is sound.) `wekan/CHANGELOG.md` exists but its headings are `# v13.42 2026-12-03 …` — 2-segment, so `word.includes("13.37.0")` never fires.
- Field corroboration (live, 108 open PRs, bodies fetched anonymously): 63 have `### Release Notes`, 45 do not (matches `fix_inventory` exactly). **11 of the 45 carry a `[source](…)` link**, i.e. provably had `sourceUrl` and still got no section: PRs 128 (mariadb), 91 (node `22-bookworm-slim→26-…`), **87 (wekan)**, 78 (apache/tika `2.9.2.1-full→3.4.0.0-full`), 58 (loki, sourceUrl = `grafana/helm-charts`), 35 (docker), 24 (python), 22 (neo4j), 5 (golang), 3, 2 (digest pins). For all of them the blocker is **downstream of `sourceUrl`**: a rule that supplies the *same* URL cannot move them (wekan, golang), and only a rule that **changes the fetch target** can even be tried — e.g. the landed `neo4j` rule redirects from the datasource's `github.com/neo4j/docker-neo4j-publish` (PR 22: `5.26.32-community → 5.26.34-community`, no section) to `github.com/neo4j/neo4j`, an engine-repo target whose correspondence still needs the per-dep tag check below.

## Q2d — was 44.181.5 really the code that ran? Yes, and only it.

- `.forgejo/workflows/renovate.yaml` was added **2026-11-10** already pinning `ghcr.io/renovatebot/renovate:44.181.5` (`93e37f9d2`); the only later pin change is `29b0efcca` (2026-11-25) appending `-full` (`…:44.181.5` → `…:44.181.5-full`); no other version edit exists in that file's history, and `.github/workflows/` contains **no Renovate workflow** (`git log --all --diff-filter=A -- '.github/workflows/*renovate*'` → empty).
- Every one of the 108 open PRs decodes (`renovate-debug` base64 footer) to `createdInVer: "44.181.5"` — including PR 87 (`createdInVer`/`updatedInVer` both `44.181.5`, created 2026-11-19T15:27:56Z). No older Renovate ever touched this repo's cards.

## Q2e — version outlook: can a future Renovate deliver `sourceUrl` from a regex manager?

No, as of today. Latest release is **45.14.1** (`github.com/renovatebot/renovate/releases.atom`), and on `main`: [`lib/modules/manager/custom/utils.ts`](https://github.com/renovatebot/renovate/blob/main/lib/modules/manager/custom/utils.ts) still defines `validMatchFields` as the same 10 names (no `sourceUrl`), [`lib/config/validation.ts` L686–703](https://github.com/renovatebot/renovate/blob/main/lib/config/validation.ts#L686) still carries the byte-identical 15-key `customManagers` allow-list (no `sourceUrl`, no `sourceUrlTemplate`), and [`custom/regex/types.ts`](https://github.com/renovatebot/renovate/blob/main/lib/modules/manager/custom/regex/types.ts) still lists only the 9 `*Template` fields; the live regex-manager docs page contains **zero** occurrences of `sourceUrl`. So "fix the regex manager after an upgrade" is **not** a viable re-plan path — the only upstream-shaped option would be a contributed `sourceUrlTemplate` (those same three files plus the `customManagers` allow-list), which is an upstream PR, not a repo config change.

## Round-2 disagreements with round 1 (loud)

1. **Round 1 §Q2.2's "Root cause proven, this is why PR 87 has no notes" is wrong.** PR 87's upgrade already carried `sourceUrl` from the helm datasource; the missing section is a tag/version correspondence failure. The manager being inert and PR 87 missing notes are two true facts that round 1 welded into a false causality.
2. **Round 1 TLDR item 10 / §Q2(a) "wekan PRs gain a compare-links-only Release Notes section" is wrong for 44.181.5** — with `versioning: helm` wekan resolves 0 tags, so it gains *nothing*; the compare-links outcome needs `versioning: semver-coerced` (38/38).
3. Round 1's whitelist mechanism was described correctly but *understated*: it is not a silent drop at runtime, it is a **config-validation error** — a config that tried it would have blocked the whole run. (Round 1's "silently discarded" phrasing is only true of the capture group, not of an attempted field.)

## Implications for the plan / re-plan decision (round 2)

1. **Two of the 20 landed `sourceUrl` rules are provable no-ops** — `wekan` (rule idx 11) and `golang` (idx 29): the datasource already supplies exactly the same URL today. Keep or drop on taste, but they must not be counted as fixes in any acceptance expectation.
2. **Expect far fewer than 45 PRs to gain a section** after merge. 11 of the 45 provably already have `sourceUrl` and are blocked downstream; digest-pin/commit-pin PRs (structurally impossible, round 1 TLDR item 6) overlap that set. The honest nightly expectation is "the subset whose datasource supplies *no* sourceUrl **and** whose upstream tags equal the versions" — per-dep checks still required (round 1 OQ1 stands, now with a hard negative list).
3. **If the owner wants wekan notes at all**, the candidate is a wekan `packageRule` adding `"versioning": "semver-coerced"` (verified 38/38 tag resolution ⇒ compare-links-only section). Flagged as **needing its own validation leg**: `versioning` also governs update resolution (it makes `13.00.0`-style versions valid), so it changes candidate versions, not just notes. A `changelogUrl` link (`https://github.com/wekan/wekan/releases`) is the zero-risk alternative; both are per-dep and both are `packageRules`-only — which is the structural answer to the regex steer.
4. **Retiring manager #9 stays correct**, but the DECISIONS/plan *rationale* should be restated: "inert by design of 44.181.5 (field forbidden in `customManagers`; mariadb case never matched the regex because of `oci://`) and superseded by packageRules", not "the reason wekan had no notes".
5. **Regex/annotation shape: closed.** Same shape unavailable in 44.181.5 (validator error) and in 45.14.1/main. If per-dep source metadata must live next to the dependency line, the only in-repo mechanism with a working data path is a **generated packageRule list** (i.e. what landed), or OCI `LABEL org.opencontainers.image.source` for lab-built images (round 1 §Q2b).

## Round-2 open questions

1. Does the owner want the wekan `versioning: "semver-coerced"` experiment (compare-links section, touches update resolution) or the `changelogUrl` link, or accept wekan as unfixable — decision at/after Final Review?
2. Do the two no-op rules (wekan, golang) stay in the landed config (documentation value) or go?
3. Should `DECISIONS.md` D-entries about manager #9 be amended with the corrected causality (round-2 Q2c/Q2f), so a future reader doesn't re-learn it the hard way?

## Round-2 sources (all read/queried this run)

- Renovate **tag `44.181.5` source**, downloaded and read: `https://codeload.github.com/renovatebot/renovate/tar.gz/refs/tags/44.181.5` → files cited inline above (`lib/modules/manager/custom/{utils.ts,api.ts,regex/{index,utils,strategies,types}.ts,jsonata/{utils,schema}.ts}`, `lib/config/validation.ts`, `lib/config/options/index.ts`, `lib/modules/manager/{types.ts,custom/jsonata/schema.ts}`, `lib/modules/datasource/helm/{index,schema}.ts`, `lib/workers/repository/process/{fetch,lookup/index}.ts`, `lib/workers/repository/update/pr/{index.ts,body/index.ts,body/changelogs.ts,changelog/{index,source,release-notes}.ts}`, `lib/util/assign-keys.ts`, `lib/modules/platform/local/index.ts`).
- **Real CLI `renovate@44.181.5`** npm-installed (`renovate --version` → `44.181.5`); runs `--platform=local --dry-run=extract` (manager #9 verbatim), the control config (validation errors), `--dry-run=lookup` ×2; `node` scripts using the package's compiled `dist/modules/versioning/{semver,helm,docker,semver-coerced}` modules.
- Renovate **`main`**: `raw.githubusercontent.com/renovatebot/renovate/main/lib/modules/manager/custom/utils.ts`, `…/lib/config/validation.ts`, `…/lib/modules/manager/custom/regex/types.ts`; latest release `45.14.1` via `github.com/renovatebot/renovate/releases.atom`; live docs `docs.renovatebot.com/modules/manager/regex/` and `/configuration-options/`.
- **Live repo**: `GET git.spencerslab.com/api/v1/repos/CuratedForest/SpencersLab/pulls?state=open` (108 PRs, all `createdInVer 44.181.5`), `/pulls/87` body; worktree `git show fab8d374a:…` for pre-change `renovate.json`/`Chart.yaml`s and `git log -- .forgejo/workflows/renovate.yaml`.
- **Upstreams**: `wekan.github.io/charts/index.yaml` (446 entries, all with `sources`), `git ls-remote --tags github.com/wekan/wekan` (2663 refs), `raw.githubusercontent.com/wekan/wekan/HEAD/CHANGELOG.md`.
