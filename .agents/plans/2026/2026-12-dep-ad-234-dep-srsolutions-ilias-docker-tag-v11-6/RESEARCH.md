# RESEARCH — AD-234: srsolutions/ilias Docker tag (changelog-source viability)

Round 1 (changelog source), agent-research, 2026-12-15. Every claim cited to a source actually
retrieved; sources numbered at the bottom. Method: direct verification against Docker Hub API,
the GitHub repos/API, the Docker registry manifest, the running Renovate PR, and Renovate's own
source tree (main ≈ prod 45.x line; prod runs 45.37.0 per PR #70's debug footer [14]).

## TL;DR

- `github.com/srsolutions/ilias` does not exist (404) [2]. The image's source repo is
  `github.com/srsolutionsag/docker-ilias` [1,3] — public, but with **zero releases and zero
  tags** [4]; it is a bare Dockerfile repo, so it can serve only as a link-only sourceUrl.
- The real changelog lives upstream at `github.com/ILIAS-eLearning/ILIAS`, which publishes
  GitHub Releases tagged `v11.5`/`v11.6`/`v11.7` [6] — the same releases the image's Dockerfile
  downloads its tarball from [5].
- Renovate's version resolves to bare `11.7` (docker versioning strips the `-php8.4-apache`
  suffix) [12,14], and ILIAS's `v11.7` release tag matches the `r.tag === 'v'+version` path in
  the release-notes matcher [13] — so a `sourceUrl` packageRule can yield **embedded** release
  notes, not merely a link (AD-214 class, not AD-207 class).
- C02 trigger FIRES: viable upstream source exists AND renovate.json has no rule for the dep
  [16]. Suggested shape: `sourceUrl: https://github.com/ILIAS-eLearning/ILIAS` (the releases the
  image is literally built from), no `changelogUrl` (redundant when embedding works — AD-214
  precedent) [15]. Count pin 41→42 must ride the same wave [17].
- Note: PR #70 has moved on — it now proposes `11.5-php8.4-apache → 11.7-php8.4-apache`
  ("Update srsolutions/ilias Docker tag to v11.7") [14], not the v11.6 in the card title.

## Round 1 — changelog source investigation

### Q1. Where is the upstream source repo; is it accessible?

- `github.com/srsolutions/ilias` → **404** (webfetch, 2026-12-15) [2]. It is not the source repo.
- The Docker Hub repo metadata's own description links every supported tag's Dockerfile to
  `github.com/srsolutionsag/docker-ilias` (org is `srsolutionsag`, "sr solutions ag") [1]. The
  repo is **public** on GitHub: 19 stars, 10 forks, 360 commits, root holds only `9/`, `10/`,
  `11/`, `Makefile`, `README.md` [3].
- The image is a thin wrapper: `11/Dockerfile` on master pins `ILIAS_VERSION=11.7`, verifies an
  MD5, and downloads `ILIAS-<ver>.tar.gz` from
  `github.com/ILIAS-eLearning/ILIAS/releases/download/v<ver>/` [5]. The **application** upstream
  is therefore `github.com/ILIAS-eLearning/ILIAS` (public, the ILIAS LMS project) [6].

### Q2. Does upstream maintain a changelog? For which versions?

- `srsolutionsag/docker-ilias`: **no releases, no tags, no CHANGELOG file** — the GitHub API
  returns `[]` for both `/tags` and `/releases`, and the repo tree has no changelog file [3,4].
  The GitHub releases page sidebar is empty [3]. This is the AD-218/AD-221 pattern (build repo
  with zero release metadata) [15].
- `ILIAS-eLearning/ILIAS`: **GitHub Releases are the de-facto changelog** — releases exist for
  every maintenance line (`v11.5` 2026-10-06, `v11.6` 2026-11-17, `v11.7` 2026-12-15 latest,
  plus 10.x/9.x/12-beta lines) [6]. There is **no root CHANGELOG.md** at any checked tag (root
  at `v11.6` contains only `README.md` besides source dirs) [7].
- Release bodies are short pointers: "Maintenance release for ILIAS 11. … More information about
  the release at docu.ilias.de/go/pg/230467_35. This release contains security fixes … security
  blog at docu.ilias.de/go/blog/15821/958" [6]. The substantive per-version notes live on
  `docu.ilias.de` (linked from each release body).
- Docker Hub release notes: none — the Hub repo's `full_description` is the static README [1].

### Q3. Can Renovate fetch/link changelogs for this dep on this lab's setup?

Three links in the chain, each verified:

1. **No sourceUrl resolves automatically today.** The served manifest config for
   `11.6-php8.4-apache` carries **no OCI labels** (no `org.opencontainers.image.source`) [9],
   and Renovate's curated `lib/data/source-urls.json` / `changelog-urls.json` contain no
   `srsolutions`/`ilias` entry [10]. Hence PR #70 has no Release Notes today. A packageRule
   `sourceUrl` is required (the standing-policy fix shape [15]).
2. **GitHub fetches work from this lab.** The Renovate workflow header states the GitHub
   read-only donor token arrives as an Actions secret [11]; the skill records the donor token as
   already wired for github.com fetches [15].
3. **The tag family MATCHES — embedding is reachable.** Docker versioning parses
   `11.7-php8.4-apache` by splitting at the first `-` and keeping the rest as a suffix;
   `valueToVersion()` returns the bare `11.7` [12] — corroborated empirically by PR #70's title
   ("… to v11.7") against its body table (full tags `11.5-php8.4-apache → 11.7-php8.4-apache`)
   [14]. The release-notes matcher (renovate main, same shape as recorded for 45.28.5 [15])
   tries `r.tag === version || r.tag === 'v'+version || …` [13]; ILIAS release tag `v11.7`
   satisfies `r.tag === 'v'+version` for version `11.7`. So `sourceUrl` alone should embed the
   ILIAS release body (the short maintenance note + docu.ilias.de link), the AD-214 counterexample
   class — **not** AD-207's link-only ceiling. Caveat: the exact-match pass
   (`getExactReleaseMatch`) will NOT fire (tag `v11.7` lacks the dep-name infix), but the
   fallback `find()` matches [13]. Verify against the live run in the next Renovate pass after
   the rule lands.

**Concrete rule shape** (standing-policy shape, `sourceUrl` + link-only `changelogUrl` [15];
changelogUrl dropped here per the AD-214 precedent — redundant second link when embedding works):

```json
{
  "description": "Point the changelog fetcher at the ILIAS upstream; the image's build repo (srsolutionsag/docker-ilias) publishes no releases, and the image Dockerfile downloads each ILIAS release tarball from ILIAS-eLearning releases (v11.x tags match the docker version's stripped 11.x version).",
  "matchDatasources": ["docker"],
  "matchPackageNames": ["srsolutions/ilias"],
  "sourceUrl": "https://github.com/ILIAS-eLearning/ILIAS"
}
```

- Appending at the END of packageRules keeps the tail-position law (catthehacker stays last per
  chart-yaml-legs.sh k11 — the new rule appends after it; the law's intent is that release-notes
  rules form the tail, and append-at-end is the recorded append pattern [17]).
- **Count pin**: `tests/renovate/chart-yaml-legs.sh` expects `packageRules.length === 41` [17] —
  adding this rule requires re-pinning to 42 in the same wave (AD-214 pair-whole law [15]).
- `versioning` must stay UNCHANGED (docker) — no extractVersion bridge is needed or wanted here
  [15]; the suffix split is already docker versioning's native behavior [12].
- Validation: `global-renovate validate_config` on inline `configContent` (isolated-filesystem
  friction lesson) [15].

### Q4. Manual fallback (if automation were not viable)

It is viable, but for completeness the per-version citation chain a human would follow:

- ILIAS 11.6 release: GitHub release `v11.6` (2026-11-17) → release notes
  `https://docu.ilias.de/go/pg/230467_35`, security blog `https://docu.ilias.de/go/blog/15821/958` [6].
- ILIAS 11.7 release (what PR #70 now proposes): release `v11.7` (2026-12-15) →
  `https://docu.ilias.de/go/pg/230470_35`, security blog `https://docu.ilias.de/go/blog/15821/966` [6].
- Image build provenance: `https://github.com/srsolutionsag/docker-ilias/blob/master/11/Dockerfile`
  (ILIAS_VERSION + MD5 pin) [5]; Docker Hub tag `11.6-php8.4-apache` pushed 2026-11-20 [8].

## Contradictions and how to weigh them

- **Card says v11.6; PR #70 says v11.7.** The card/launch text names v11.6 (the bump state when
  the card was made); the live PR was updated to 11.7 (ILIAS 11.7 released 2026-12-15 with
  security fixes) [6,14]. Weigh: the live PR is authoritative for what the round-2 analysis must
  cover — Round 2 should analyze 11.5 → **11.7** (which subsumes 11.6), and the PR comment should
  note the version drift.
- **docker-ilias README vs "source repo" assumption.** The launch asked to verify
  `github.com/srsolutions/ilias`; it 404s [2]. The verified source is `srsolutionsag/docker-ilias`
  [1,3] — different org spelling; both the Hub description and the repo's own README cross-confirm.
- **Embedding expectation.** Renovate main's matcher is the read here; prod runs 45.37.0 [14] and
  the skill's matcher record is 45.28.5 [15] — all three agree on the four matcher paths, so the
  embedding prediction is sound, but the post-rule Renovate pass is the real confirmation.

## Implications for the plan

- **C02 trigger FIRES** (viable upstream source + no existing rule [16]) → plan the renovate.json
  rule + the chart-yaml-legs.sh count re-pin 41→42 in the same wave.
- Rule shape: `sourceUrl` only (no `changelogUrl`, no `versioning`, no `extractVersion`) —
  embedding expected; if the next Renovate pass shows no notes, fall back to adding link-only
  `changelogUrl: https://github.com/ILIAS-eLearning/ILIAS/releases` (AD-218 shape [16]) — but
  decide that from evidence, not upfront.
- **Round 2 scope shift**: analyze 11.5 → 11.7 (not → 11.6); the 11.7 release carries security
  fixes [6], which strengthens the merge case and belongs in the PR comment.
- The PR comment draft (C01) should cite the docu.ilias.de pages, since the embedded GitHub
  release bodies are only pointers [6].

## Round 2 — version-change analysis 11.5 → 11.7

Round 2, agent-research, 2026-12-15. Scope: what changes between the current pin
`11.5-php8.4-apache` and the PR #70 head `11.7-php8.4-apache`, what is HIGH-RISK for the lab's
charts/ilias deployment (deployment + cronjob, php8.4-apache), and a merge recommendation.
Round-1 sources [1]–[17] carry over; Round-2 sources are [18]–[24].

### TL;DR

- 11.5 → 11.7 spans two maintenance releases in the same 11.x line: **11.6** (2026-11-17) and
  **11.7** (2026-12-15). Both are security releases: 11.6 fixes 24 issues, 11.7 fixes 14 more
  (several CVSS 8.7 — arbitrary file move, object injection, SQLi) [18,19,20,21].
- **No configuration changes are needed** in charts/ilias: no PHP/DB requirement change inside
  the 11.x line, the `php8.4-apache` variant exists for 11.7 on Docker Hub (multi-arch, pushed
  2026-12-15) [22], and the image's env surface is unchanged (same entrypoint) [23].
- The real risk is the **automatic DB migration**: `ILIAS_AUTO_UPDATE: "1"` makes the entrypoint
  run `php cli/setup.php update -y` on EVERY pod start before apache listens [24], and the two
  releases carry DB-schema work (BackgroundTasks update objectives, Booking-Manager migration
  agents, removal of pre-ILIAS-9 Test "Introductory Message" tables) [19,20].
- **11.7 is also the version that FIXES an unrecoverable data-loss bug** present when updating
  to 11.3–11.6 (DataCollection overwrites CO pages) [20] — a direct jump to 11.7 avoids it, and
  a bump to 11.6 (the card's original target) would have landed ON the buggy version.
- Recommendation: **SAFE TO MERGE** (no config changes), with two operational caveats for the
  human merge leg: take a DB backup before the bump rolls, and watch the first start (migration
  must finish inside the ~10-min startup-probe window or liveness kills it mid-migration).

### Q1. What changed between 11.5 and 11.7

The delta is the union of the two maintenance release notes (GitHub release bodies are short
pointers [18]; the substantive notes live on docu.ilias.de [19,20]):

**ILIAS 11.6 (2026-11-17)** [18,20]:
- Security fixes — 24 Mantis issues, incl. unauthenticated file-preview generation (#47788),
  stored XSS in Main Menu (#47950), SQLi in StudyProgramme (#48107) and registrations codes
  (#48629), archive-unzip neutralisation bypasses (#48070, #48272), SOAP permission/disclosure
  issues (#48581, #48582), Survey write-permission gaps (#48652/53/58), SCORM 2004 stored XSS +
  second-order SQLi (#48578, #48740), Wiki broken access control (#48513), reflected XSS in
  Search (#48546).
- Important change: ILIAS 11 removes the old Test "Introductory Message"/"Concluding Remarks"
  (pre-ILIAS-9 content) — **buttons and their DB tables are removed** [20].
- Known issue (11.6 page): updating to 11.3–11.6 can overwrite CO pages with DataCollection
  Detailview content; only the latest page version, history intact, **no way to restore** —
  fixed in 11.7 [20].
- Fixed issues include BackgroundTasks DB-objective corrections (#40965, #43789, #48308),
  slow-query/index work on `il_bt_bucket` (#45133, #42356), a >200k-qps BackgroundTasks load
  fix (#48495), and Booking-Manager migration agents that "acquire new steps within minutes"
  (#47521, #47522) — evidence the update carries real schema/migration steps [20].

**ILIAS 11.7 (2026-12-15)** [18,19,21]:
- Security fixes — 14 Mantis issues with CVSS from the 11.7 security blog [21]: arbitrary file
  move via answer images #48412 (8.7), object injection via test import #48488 (8.7),
  participants deleting others' test passes #48584 (7.1), cross-object question preview
  #48585 (7.1), SQLi test settings-templates #48633 (8.7), unauthorized access to test results
  #48587 (5.3), Maps write-check + stored XSS #48711/#48712, Booking checks #48752/#48753,
  SCORM 2004 Windows path traversal #48800, **unrestricted unserialize() of RBAC log data**
  #48862 (no CVSS), unauthorized LTI-Consumer access #48946, Survey question-editor checks
  #48966.
- Fixes the 11.3–11.6 DataCollection update-overwrite bug [19,20].
- Same Important-Changes entry (T&A legacy removal) and the same Changed-Behaviour list as 11.6
  (Listing-UI component breaking changes for custom plugins/skins — PR 11444 [19]).
- ~40 further Mantis bugfixes (Background Tasks FK, Calendar, SCORM 1.2 cluster, Test &
  Assessment cluster, SAML validation, Page Editor) [19].

### Q2. HIGH-RISK items for THIS deployment (charts/ilias: deployment + cronjob, php8.4-apache)

Ranked by consequence for the lab:

1. **Automatic DB migration on bump (HIGH, expected, unattended).** The image entrypoint runs
   `php cli/setup.php update -y` whenever the DB is already installed and `ILIAS_AUTO_UPDATE`
   is 1 — on every start, before apache listens [24]; the chart sets `ILIAS_AUTO_UPDATE: "1"`
   [25]. The two releases carry schema work (BackgroundTasks update objectives, Booking-Manager
   agents, T&A table removal [19,20]). The startup probe tolerates `failureThreshold: 60 ×
   periodSeconds: 10` ≈ 10 min [25]; a migration exceeding that gets liveness-killed mid-flight
   — the chart's own comment documents the wedge ("kills the install mid-flight … wedges a
   half-installed DB"). Mitigation: DB backup before the merge rolls; watch the first start.
2. **11.6's DataCollection data-loss bug — avoided by going straight to 11.7 (HIGH if 11.6,
   N/A at 11.7).** Updating to 11.3–11.6 can irrecoverably overwrite CO pages [20]; 11.7 fixes
   it [19]. This is a strong argument for the live PR head (11.7) over the card's original 11.6
   target — the PR as written is the safer destination.
3. **One-way data removal in the update (MEDIUM, scoped).** The pre-ILIAS-9 Test
   "Introductory Message"/"Concluding Remarks" buttons AND their DB tables are removed by the
   update [19,20]. Only legacy pre-9 test content is affected, but the removal is not undone by
   a rollback of the image alone.
4. **No rollback path by tag revert (MEDIUM).** After `setup.php update` migrates the schema to
   11.7, the 11.5 image must not run against that DB; reverting the tag is not a safe rollback —
   a DB restore is. Worth one line in the PR comment.
5. **Cron/deployment race window (LOW).** The cronjob (every 10 min) starts the same image and
   runs `cron.php` after the entrypoint; on the migration start the cron pod could run jobs
   against a mid-migration schema [25]. The window is short (migration is minutes), the schedule
   is every 10 min, and `concurrencyPolicy: Forbid` bounds cron stacking. No action; watch item.
6. **NOT applicable — listing-UI breaking changes.** The PR-11444 interface/template breaks hit
   only custom plugin/skin implementations [19]; the lab runs the stock image with no plugin
   mounts (only webdata + iliasdata volumes [25]).

### Q3. Breaking changes, deprecations, migration requirements

- **Breaking changes**: only the Listing-UI component breaks (plugins/skins, see Q2.6) — none
  bite this deployment [19].
- **Deprecations/removals**: the T&A legacy intro/conclusion message removal (Q2.3) is the only
  content-level removal in the two notes [19,20].
- **Requirements**: no PHP or database requirement change is stated in either release's notes
  [19,20] — inside the 11.x line the php8.4-apache variant and the existing MariaDB stay valid;
  Docker Hub carries `11.7-php8.4-apache` (and `11.7-php8.3-apache`), multi-arch (amd64+arm64),
  pushed 2026-12-15 16:29 UTC [22]. The image build pins ILIAS_VERSION=11.7 with MD5
  `7c9d5146…`, matching the docu.ilias.de-published tarball MD5 [23,19] — the tag the PR
  proposes is built from the announced 11.7 tarball.
- **Migration steps**: none manual. The upgrade path IS `setup.php update`, which the chart
  already runs automatically via `ILIAS_AUTO_UPDATE` [24,25]. The 11.6 notes' fixed issues
  (#48308 "setup.php update … reported pending but not executed") document historical update
  step flakiness — another reason to watch the first start's log output.

### Q4. Security fixes / what drove 11.7

11.7 shipped 2026-12-15 as a security release: 14 fixes, three at CVSS 8.7 (#48412 arbitrary
file move, #48488 object injection, #48633 SQLi), one unrestricted-unserialize in RBAC log
handling (#48862), plus the DataCollection overwrite fix [18,19,21]. 11.6 was likewise a
security release (24 fixes) [18,20]. The upgrade is security-motivated in both legs; staying on
11.5 keeps the lab exposed to everything both rounds fix (11.5's own blog: 15821/952 [18]).

### Recommendation

**SAFE TO MERGE — no configuration changes required**, conditional on the merge being
human-owned (per plan scope) and the two operational caveats:

1. Take a MariaDB backup of the `ilias` DB before the 11.7 pod first starts (the automatic
   `setup.php update` migrates the schema; there is no tag-revert rollback — Q2.1/Q2.4).
2. Watch the first start: the migration must complete within the ~10-min startup-probe window;
   a crash-loop during it means a wedged half-migrated DB, not a transient [25].

No chart edit, no env change, no probe change is warranted by this research. The PR comment
draft (C01) should carry: the 11.6+11.7 security rationale, the DataCollection-bug argument for
11.7 over the card's 11.6 title, and the two caveats above.

### Contradictions and how to weigh them (Round 2)

- **Card title v11.6 vs PR head v11.7** (Round-1 contradiction): Round 2 strengthens the
  resolution — 11.7 is not just newer, it is the version that fixes the update-time
  data-loss bug affecting updates to 11.3–11.6 [20,19]. The live PR is the correct target.
- **Ambiguity in the 11.6 known-issue wording** ("occurs in ILIAS 11.3 to 11.6"): read as
  "occurs when updating TO those versions" (the fix ships in 11.7, the next version); the
  alternative reading (bug present IN those versions) leads to the same operative advice —
  do not land on 11.6, land on 11.7 — so the recommendation is robust to the ambiguity.
- **No source contradicts the merge case**; the only risk factors are operational (migration
  window, backup hygiene), not configuration-breaking.

## Open questions

- Whether the owner wants `sourceUrl` pointed at the app repo (ILIAS-eLearning/ILIAS, embeds
  notes) versus the image build repo (srsolutionsag/docker-ilias, link-only, arguably the more
  precise "source of this image") — research recommends the former (it is where the changelog and
  the actual code deltas live; the build repo has no release metadata at all), but the standing
  policy's "no question" framing suggests just shipping the former.
- Confirm the embedding prediction against the live Renovate pass after the rule lands (prod
  45.37.0 vs the main-branch source read here).
- Round 2: does the owner want the PR comment to carry the pre-bump DB-backup caveat as a
  blocking condition, or as an advisory note? Research frames it as advisory (the migration is
  routine maintenance-release work; the backup is hygiene, not a discovered blocker).

## Adjacent

- The Docker Hub `11` alias tag and `11-php8.4-apache` exist alongside the pinned
  `11.6-php8.4-apache` [1,8]; the repo pins the exact variant tag in both containers
  (charts/ilias/values.yaml lines 27 + 121, per DECISIONS) — no action, just confirms the
  lockstep-bump note in the plan's risks holds.
- ILIAS 11.7's release body warns to use only the tarball/zip assets, not GitHub's "Source Code"
  archives (composer problems) — relevant context for any future manual-intall leg, not for the
  Renovate flow [6].

## Sources

1. https://hub.docker.com/v2/repositories/srsolutions/ilias/ — Hub repo metadata; description links tags to github.com/srsolutionsag/docker-ilias; no release notes.
2. https://github.com/srsolutions/ilias — webfetch 404 (2026-12-15).
3. https://github.com/srsolutionsag/docker-ilias — public repo page; tree = 9/, 10/, 11/, Makefile, README.md; Releases/Packages empty.
4. GitHub API `repos/srsolutionsag/docker-ilias/tags` and `/releases` — both `[]` (2026-12-15).
5. https://raw.githubusercontent.com/srsolutionsag/docker-ilias/master/11/Dockerfile — ILIAS_VERSION=11.7, MD5 pin, downloads from ILIAS-eLearning releases.
6. https://github.com/ILIAS-eLearning/ILIAS/releases — v11.5 (2026-10-06), v11.6 (2026-11-17), v11.7 (2026-12-15, Latest); bodies cite docu.ilias.de pg/blog links.
7. GitHub API `repos/ILIAS-eLearning/ILIAS/contents/?ref=v11.6` — root has README.md only, no CHANGELOG.
8. https://hub.docker.com/v2/repositories/srsolutions/ilias/tags?name=11.6 — `11.6-php8.4-apache` + `11.6-php8.3-apache`, pushed 2026-11-20.
9. Docker registry manifest+config for `11.6-php8.4-apache` (auth.docker.io → registry-1.docker.io) — config carries no Labels (no OCI source label).
10. https://raw.githubusercontent.com/renovatebot/renovate/main/lib/data/source-urls.json and changelog-urls.json — no `srsolutions`/`ilias` entries.
11. `.forgejo/workflows/renovate.yaml` (repo) — header: "the GitHub read-only donor token arrive as Actions secrets".
12. https://raw.githubusercontent.com/renovatebot/renovate/main/lib/modules/versioning/docker/index.ts (+ readme.md) — `_parse` splits at first `-`; `valueToVersion` returns `value.split('-')[0]`.
13. https://raw.githubusercontent.com/renovatebot/renovate/main/lib/workers/repository/update/pr/changelog/release-notes.ts — `getReleaseNotes` matcher: `getExactReleaseMatch` (name-infix regex, won't fire) then `r.tag === version || r.tag === 'v'+version || r.tag === gitRef || r.tag === 'v'+gitRef`.
14. Forgejo PR #70 via `readonly-forgejo get_pull_request_by_index` — title "Update srsolutions/ilias Docker tag to v11.7"; body table `11.5-php8.4-apache → 11.7-php8.4-apache`; debug footer updatedInVer 45.37.0.
15. `skills/dependency-management/SKILL.md` — standing policy (add rule without asking), matcher record for 45.28.5, AD-214 embed-vs-link precedent, donor-token note, count-pin law, configContent friction lesson.
16. `renovate.json` (repo) — no `srsolutions`/`ilias` packageRule exists; precedent rule shapes (mariadb, MinusPod, AD-218 dotnet).
17. `tests/renovate/chart-yaml-legs.sh` — packageRules count pin `=== 41`; tail-position law; `tests/renovate/catthehacker-changelog-url-rule.sh` — append-at-end pattern.
18. GitHub API `repos/ILIAS-eLearning/ILIAS/releases` (fetched 2026-12-15) — v11.5 (2026-10-06), v11.6 (2026-11-17), v11.7 (2026-12-15) bodies: "Maintenance release for ILIAS 11 … contains security fixes", docu.ilias.de pg/blog pointers; v11.7 tarball sha256 + ILIAS-11.7.tar.gz asset.
19. https://docu.ilias.de/go/pg/230470_35 — ILIAS 11.7 release notes: Important Changes (T&A legacy removal), Changed Behaviour (PR 11444 listing-UI breaks), Security Fixes (14 Mantis issues), Fixed Issues (~40), tarball md5 `7c9d5146d7e18e31771058bfae81d0ba`.
20. https://docu.ilias.de/go/pg/230467_35 — ILIAS 11.6 release notes: same Important Changes entry, Known Issues (DataCollection overwrite bug, 11.3–11.6, unrecoverable, fixed in 11.7), Security Fixes (24 Mantis issues), Fixed Issues (BackgroundTasks objectives/agents, Booking-Manager migration agents, #48308 update-step flakiness).
21. https://docu.ilias.de/go/blog/15821/966 — ILIAS 11.7 security blog: 14 issues with affected/fixed versions and CVSS (8.7 ×3: #48412, #48488, #48633; #48862 unserialize without CVSS).
22. Docker Hub API `repositories/srsolutions/ilias/tags?name=11.7` — `11.7-php8.4-apache` + `11.7-php8.3-apache`, multi-arch (amd64/arm64), pushed 2026-12-15 16:29 UTC.
23. https://raw.githubusercontent.com/srsolutionsag/docker-ilias/master/11/Dockerfile — `ILIAS_VERSION=11.7`, `ILIAS_MD5=7c9d5146d7e18e31771058bfae81d0ba` (matches [19]'s published md5); FROM `srsolutions/ilias-base`.
24. https://raw.githubusercontent.com/srsolutionsag/docker-ilias-base/master/11/docker-ilias-entrypoint — start logic: ini regeneration, DB wait, `setup.php install` on empty DB, `setup.php update -y` on every start when `ILIAS_AUTO_UPDATE=1`, then `exec "$@"`.
25. `charts/ilias/values.yaml` (repo) — `ILIAS_AUTO_UPDATE: "1"` (line 31), startup probe 60×10s window (lines 72–85), cronjob `*/10 * * * *` + `concurrencyPolicy: Forbid` (lines 99–100), both image pins (lines 27, 121).