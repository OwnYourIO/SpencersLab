# RESEARCH — AD-217: mariadb Docker tag 13.0.2 → 13.1.2 (PR #128)

Round 1 (changelog source) + Round 2 (version-change analysis) for card AD-217
(WeKan AI-Dev ij5Fg6DMaWKoCZuPb), PR https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/128,
branch `renovate/mariadb-13.x`. Written by agent-research, 2026-12-14.

## TL;DR

- PR #128 bumps `mariadb:13.0.2` → `mariadb:13.1.2` (minor) in exactly two pins:
  `charts/ilias/templates/mariadb-ilias.yaml` and `charts/erp-next/templates/mariadb-erp-next.yaml`.
  Both carry `# renovate: datasource=docker depName=mariadb`; no Dockerfile or test pins exist.
- The PR has **no Release Notes** because the resolved source repo (`MariaDB/mariadb-docker`)
  publishes **zero GitHub releases, zero tags, no CHANGELOG.md** — verified live. The viable
  config fix is a `sourceUrl` override to `MariaDB/server` (releases tagged `mariadb-<version>`,
  body = link to the per-version docs notes); matcher verified against BOTH running Renovate
  versions. Exact snippet below — **renovate.json not edited** (research-only).
- **13.1 is a rolling release, not LTS** (13.1.2 = first GA of the branch, 2026-11-23).
- One HIGH-RISK behavior change lands with the bump: `old_mode` default drops
  `UTF8_IS_UTF8MB3`, so `utf8` now means `utf8mb4` (MDEV-30041). The **ilias** chart pins
  `character-set-server = utf8` / `collation-server = utf8_general_ci` precisely because ILIAS
  needs 3-byte utf8 — the bump silently flips that default. Needs a decision, not a blind merge.
- Security: CVE-2026-85748 (critical SYS_REFCURSOR use-after-free) is **already fixed in the
  current 13.0.2 pin**; the bump adds no new security pressure.
- **Recommendation: NEEDS REVIEW** — specifically the ilias utf8/old_mode interaction; the
  operator side (mariadb-operator MariaDB CR image field) needs no config change.

## Repo grounding (current state)

Pins found by repo-wide grep (authoritative set = chart/service/templates + values + Dockerfiles):

| Surface | File:line | Pin |
|---|---|---|
| ilias MariaDB CR | `charts/ilias/templates/mariadb-ilias.yaml:17` | `image: mariadb:13.0.2` (+ renovate comment line 16) |
| erp-next MariaDB CR | `charts/erp-next/templates/mariadb-erp-next.yaml:28` | `image: mariadb:13.0.2` (+ renovate comment line 27) |
| playsms (bjw-s values) | `charts/playsms/values.yaml:56-59` | `repository: mariadb` + `tag: lts` (floating) |

- No `containers/*/Dockerfile` mariadb pin; no version-pinned test; `renovate.json` has **no
  mariadb packageRule** today (no versioning/sourceUrl/changelogUrl rules for it).
- playsms floats on the `lts` tag: the built-in helm-values manager extracts the
  repository/tag pair, but `lts` is not a semver tag, so Renovate never proposes a concrete
  version for it — it silently rides whatever `lts` points at. Not touched by PR #128 (its file
  list confirms only the two CR templates changed).
- Adjacent drift (flag, don't fix here): `charts/erp-next/templates/mariadb-erp-next.yaml:12`
  comment says "MariaDB 10.6 LTS — the series the frappe chart's own mariadb-sts" while the pin
  is 13.0.2; the chart-templates reference (`skills/helm-chart-creation/references/chart-templates.md:402`)
  still shows `mariadb:11.8.8` as the example LTS pin. Comment/reference drift, not a blocker.

## PR #128 facts (readonly-forgejo, get_pull_request_by_index + list_pull_request_files)

- Title "Update mariadb Docker tag to v13.1.2"; table: `mariadb` (hub.docker.com/_/mariadb,
  source `github.com/MariaDB/mariadb-docker`) minor `13.0.2` → `13.1.2`.
- Files: the two CR templates above, 1+/1- each. Mergeable, unmerged, 0 comments.
- Footer `renovate-debug` decodes to createdInVer/updatedInVer **44.181.5** (PR created
  2026-11-29). The dependency-management skill records prod at 45.28.5 as of AD-207 (2026-12-13) —
  the version has churned; all matcher claims below were verified against **both** tags' source.
- Body carries the standard "Some dependencies could not be looked up" warning (Dependency
  Dashboard #92) — unrelated to mariadb, which resolved fine.
- **No Release Notes section in the PR body** — the gap this ticket's Round 1 investigates.

## Round 1 — changelog source

### What upstream actually publishes (all verified live, 2026-12-14)

1. **`MariaDB/mariadb-docker`** (the image build repo, and what Renovate's OCI-label
   source-resolution already points at): GitHub **releases API returns `[]`**, **tags API
   returns `[]`**, root tree has **no CHANGELOG.md** — it is a branch/directory repo (`13.1/`,
   `13.1-ubi/`, `Dockerfile.template`, `RELEASING.md`, `versions.json`). Docker Hub's official
   image is built from it without GitHub release metadata. ⇒ **No changelog fetch can succeed
   against this repo** — that is exactly why PR #128 has no notes. This is NOT the llama-swap
   wrong-repo trap (the label points at the right repo); it is an *empty-repo* trap.
2. **`MariaDB/server`** (the server source repo): publishes GitHub **Releases** tagged
   `mariadb-<version>` — live: `mariadb-13.1.2` (name "MariaDB Community Server 13.1.2",
   published 2026-11-21, body = one line linking to
   `https://mariadb.com/docs/release-notes/community-server/13.1/13.1.2`), plus `mariadb-13.2.1`
   (prerelease), `mariadb-12.3.4`, `mariadb-11.8.10`, `mariadb-11.4.14`. No CHANGELOG.md at
   root either (root-tree grep for changelog/release/news files: none).
3. **mariadb.com docs** (the real changelog home): per-version release notes at
   `https://mariadb.com/docs/release-notes/community-server/<series>/<version>` with a
   downloadable Changelog per version (`.../changelogs/13.1/13.1.2`). GitBook-hosted; Renovate
   has no fetcher for it (only github/gitlab/gitea/forgejo/bitbucket release sources + in-repo
   changelog md files).

### Renovate mechanics (grounded in the running versions' source, not cf-166)

`lib/workers/repository/update/pr/changelog/release-notes.ts` fetched at **both** `44.181.5`
(PR's creating version) and `45.28.5` (skill's prod record) — the match logic is identical in
both: `getExactReleaseMatch` filters `r.tag?.endsWith(version)` then tests
`(?:^|/)(?:<namePatterns>)[@_/-]v?<version>` against the tag, with fallbacks
`r.tag === version`, `r.tag === 'v'+version`, gitRef forms. For depName/packageName `mariadb`
and release tag `mariadb-13.1.2`: `endsWith("13.1.2")` ✓ and `^mariadb` + `-` + `13.1.2` ✓ —
**exact match succeeds on both versions**. (The md-file path 404s on both repos — no
CHANGELOG.md — and falls through to the release path.) `fetchChangeLogs` defaults to `pr`
(enabled); the repo sets nothing, so fetching is already on — the gap is purely the empty
source repo.

### Proposed renovate.json change (write-only proposal — DO NOT edit renovate.json here)

Follows the AD-207 precedent (sourceUrl override + link-only changelogUrl), placed with the
other "Point the changelog fetcher at …" rules:

```json
{
  "description": "Point the changelog fetcher at the MariaDB server upstream; the image's source repo (MariaDB/mariadb-docker) publishes no GitHub releases or tags, so notes can only come from MariaDB/server (releases tagged mariadb-<version>, body links the per-version docs release notes). Exact tag match verified: mariadb-13.1.2 endsWith 13.1.2 and matches the mariadb name pattern in both 44.181.5 and 45.28.5.",
  "matchDatasources": ["docker"],
  "matchPackageNames": ["mariadb"],
  "sourceUrl": "https://github.com/MariaDB/server",
  "changelogUrl": "https://mariadb.com/docs/release-notes/community-server"
}
```

Expected effect: the PR body's Release Notes section gains the matched release — a one-line
body linking the **exact** version's docs notes (`…/13.1/13.1.2`), plus the static index link.
Embedded prose is impossible without upstream change (server release bodies are link-only;
mariadb-docker has nothing). Trade-off to note for the planner: `sourceUrl` also repoints the
Updates-table "source" link from mariadb-docker (the image repo) to server (the version repo);
both are legitimate, the repo's precedent (llama-swap, supabase family) accepts this.
`changelogUrl` alone (zero-risk subset, AD-207 shape) is the fallback if the planner rejects
the sourceUrl repoint — it adds only the index link.

## Round 2 — version change analysis (13.0.2 → 13.1.2)

13.1.2 is the **first GA of the 13.1 branch** (13.1.0/13.1.1 were preview/non-GA), so the
diff 13.0.2→13.1.2 ≈ the whole 13.1 series. Source: the official 13.1.2 release notes page
(fetched, 2026-11-23 release date, "MariaDB 13.1 is a rolling release … evolution of MariaDB
13.0").

### Changes (summary)

- **New features (additive, opt-in):** JSON `->`/`->>` operators (MDEV-13594); `DENY`
  negative grants (MDEV-14443); auto-adding RANGE partitions via `INTERVAL` (MDEV-15621);
  `JSON_TABLE FORMAT JSON PATH` (MDEV-25727); table/index `ADAPTIVE_HASH_INDEX` option
  (MDEV-37070); `XXH3/XXH32` (MDEV-38180); optimizer context record/replay; tablespace-size
  warnings; `INFORMATION_SCHEMA.VECTOR_INDEXES`; PARSEC `parsec_iterations`; Galera SST
  `wsrep_sst_tmp_dir` (irrelevant — single-node grow).
- **Interface/default changes:** `old_mode` default drops `UTF8_IS_UTF8MB3` (MDEV-30041 — see
  risk below); new system variables all default OFF/disabled or additive;
  `optimizer_record_context` now session-only.
- **Tooling:** `mariadb-dump` no longer dumps generated-column *values* (writes `DEFAULT`;
  MDEV-32362) and stops wrapping DEFINER in `/*!50017 */` comments (MDEV-30295); client tools
  drop pre-5.7 version comments.
- **Deprecations/removals:** none listed in the 13.1.2 notes.

### HIGH RISK — ilias `utf8` default flip (the one genuine gate)

`old_mode` no longer defaults to including `UTF8_IS_UTF8MB3`, so the alias `utf8` now resolves
to **utf8mb4** instead of utf8mb3. `charts/ilias/templates/mariadb-ilias.yaml` sets, verbatim:
`character-set-server = utf8` and `collation-server = utf8_general_ci` under the comment "ILIAS
requires a 3-byte utf8 (utf8mb3) server collation". After the bump that config means
server charset utf8mb4 paired with a utf8mb3 collation name — either a mismatch the server
rejects/warns on or a silent charset shift for new objects; existing tables keep their
on-disk collation either way. Release notes give the keep-behavior knob: add `UTF8_IS_UTF8MB3`
to `old_mode`. Plan decision needed: (a) add `old_mode = UTF8_IS_UTF8MB3` to ilias myCnf (or
the equivalent explicit `utf8mb3`/`utf8mb3_general_ci` spelling), or (b) verify ILIAS tolerates
utf8mb4 defaults. Best guess without asking: (a) — preserve the documented ILIAS requirement;
impact if wrong: ILIAS schema/collation misbehavior on a live instance.

### MEDIUM — mariadb-dump generated-column change

Backups/repairs that relied on generated-column values in dumps change fidelity (values now
`DEFAULT`). Affects any restore path for erp-next/ilias dumps; frappe/ILIAS schemas use few
generated columns, so impact is low but real for point-in-time restores.

### Upgrade-path mechanics

Same major (13.0→13.1), both rolling: supported forward path; the mariadb docker entrypoint /
mariadb-operator run the data-dir upgrade on first boot. **Not reversible** — once the 13.1
datadir upgrade runs, rolling back the tag to 13.0.x is not a supported downgrade. Single-node
grow, local-path PVCs: one-way door per instance; take a backup before ArgoCD syncs the bump.

### Security

- CVE-2026-85748 (critical, CVSS 9.9 per Secably; SYS_REFCURSOR use-after-free → potential RCE
  in combination): affects 12.3.1–12.3.2 and is **fixed in 13.0.2 / 12.3.3** — the current pin
  already carries the fix (OSV BIT-mariadb-2026-85748 wording "From 12.3.1 until 12.3.3 and
  13.0.2" reads as affected-range-up-to-fixed; OpenCVE and ismalicious both state 13.0.2
  contains the fix — weighted consensus: fixed). The bump neither adds nor removes this
  exposure.
- CVE-2026-17106 (search-adjacent) is a **Docker/moby go-archive** flaw, not MariaDB — excluded.
- No security-fix section appears in the 13.1.2 notes; MariaDB's consolidated CVE list
  (mariadb.com/docs/server/security/cve/community-server) was not exhaustively re-walked —
  flagged as a coverage gap, low prior of anything affecting 13.0.2→13.1.2 beyond the above.

### Governance flag (adjacent, owner-owned)

13.0 and 13.1 are both **rolling** series; the lab's two production MariaDBs (erp-next, ilias)
plus playsms (`lts` float) all run non-LTS lines, while the repo's own reference doc says
"pin an LTS patch tag (11.8 line)". Staying on rolling releases means continuous churn PRs and
no long support window; whether to converge on 11.8 LTS is an owner decision, not a research
conclusion.

## Contradictions & how they were weighed

- **CVE-2026-85748 affected-range wording** (OSV vs OpenCVE vs ismalicious): resolved as
  "fixed in 13.0.2" — two of three sources state it explicitly; the OSV phrasing is an
  affected-range convention, not a conflict. Current pin is safe either way.
- **Renovate version**: PR footer says 44.181.5; skill records prod 45.28.5. Not a real
  conflict — churn between 2026-11-29 and 2026-12-13; the matcher code was read at BOTH tags
  and is identical for this case, so the proposal is version-robust.
- **cf-166 round-1 claims**: not relied on (already refuted for llama-swap); every mechanics
  claim above is grounded in fetched source, per the skill's caution.

## Implications for the plan

1. Chunk shape: PR #128 merge decision is human-owned; the plan should carry (a) the ilias
   old_mode/utf8 decision as an explicit pre-merge gate, (b) optional renovate.json rule as a
   separate small chunk (validated with global-renovate inline `configContent` — the MCP runs
   44.181.5, matching the PR's creating version), (c) backup-before-sync note for both instances.
2. Validation: `helm lint`/`helm template` on charts/ilias + charts/erp-next after any myCnf
   edit; grep check that both pins moved together (they must — same dep).
3. The planner should decide whether the renovate.json rule ships in this ticket or as a
   follow-up card; the snippet above is ready either way.

## Open questions (recorded, not asked — no-questions rule)

| Question | Best guess taken | Impact if wrong |
|---|---|---|
| Should ilias myCnf gain `old_mode = UTF8_IS_UTF8MB3` (or explicit utf8mb3 collation) as part of this bump? | Yes — preserve the documented ILIAS 3-byte-utf8 requirement | ILIAS collation/charset misbehavior on a live instance if skipped and ILIAS is strict |
| Does the owner want to converge erp-next/ilias/playsms onto an LTS line (11.8) instead of riding rolling 13.x? | Out of scope — record as owner decision | Governance/churn only; no functional break |
| Ship the renovate.json rule now or as follow-up card? | Ship now (tiny, zero-risk shape, precedent exists) | None — deferrable either way |
| Any CVE fixed in 13.1.x that 13.0.2 lacks (beyond the researched set)? | No material one found; consolidated CVE list not exhaustively walked | Low — would only strengthen the merge case |

## Sources

1. PR #128 via readonly-forgejo `get_pull_request_by_index` / `list_pull_request_files` (2026-12-14).
2. https://api.github.com/repos/MariaDB/mariadb-docker/releases → `[]`; /tags → `[]`; root contents (no CHANGELOG.md; branch dirs + RELEASING.md).
3. https://api.github.com/repos/MariaDB/server/releases?per_page=5 → `mariadb-13.1.2` (published 2026-11-21, body = docs link), `mariadb-13.2.1` (prerelease), `mariadb-12.3.4`, `mariadb-11.8.10`, `mariadb-11.4.14`; root contents: no changelog files.
4. https://mariadb.com/docs/release-notes/community-server/13.1/13.1.2 (fetched markdown) — GA date 2026-11-23, rolling-release statement, full new-features/interface-changes/tooling lists incl. MDEV-30041 old_mode change and MDEV-32362 mariadb-dump change.
5. Renovate source at tag 44.181.5 and 45.28.5: `lib/workers/repository/update/pr/changelog/release-notes.ts` (matcher verified identical) + `lib/modules/datasource/git-tags/index.ts` (44.181.5).
6. OSV https://osv.dev/vulnerability/BIT-mariadb-2026-85748; OpenCVE app.opencve.io/cve/CVE-2026-85748; ismalicious.com/cve/CVE-2026-85748 ("Fixed in 13.0.2 · 12.3.3"); secably.com (CVSS 9.9).
7. Repo greps: `charts/ilias/templates/mariadb-ilias.yaml`, `charts/erp-next/templates/mariadb-erp-next.yaml`, `charts/playsms/values.yaml`, `renovate.json`, `skills/helm-chart-creation/references/chart-templates.md`.
8. Search context: lefred.be 13.1 preview announcement; mariadb.org "13.1 Is Now Stable, 13.2 RC"; tproger.ru 13.1.2 GA note.