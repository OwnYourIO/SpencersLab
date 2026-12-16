<!-- AD-234 C01 draft comment for Renovate PR #70 — coordinator posts at run end
     via global-forgejo create_issue_comment (PR comment = issue comment).
     Draft only; nothing is posted by dev. Content sourced from RESEARCH.md
     (agent-research Rounds 1+2, 2026-12-15) — findings and the SAFE TO MERGE
     recommendation. -->

## Dependency research: srsolutions/ilias `11.5-php8.4-apache` → `11.7-php8.4-apache`

Research backing this PR (https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/70),
two rounds: changelog-source viability, then version-change risk analysis. Both pins live in
`charts/ilias/values.yaml` (lines 27 + 121, both `11.5-php8.4-apache` — one image, two
containers: the `ilias` deployment and the `ilias-cron` cronjob; a bump moves both in
lockstep).

### Round 1 — changelog source

**This PR has no Release Notes because no source resolves today — and a fixable source
exists.** The image's build repo (`github.com/srsolutionsag/docker-ilias`, linked from the
Docker Hub description) publishes zero releases and zero tags, so it can serve only as a
link-only source. The real changelog lives upstream at `github.com/ILIAS-eLearning/ILIAS`,
whose GitHub Releases (`v11.5`/`v11.6`/`v11.7`) are exactly the tarballs the image Dockerfile
downloads. The tag families match: docker versioning resolves `11.7-php8.4-apache` to bare
`11.7` (suffix split at the first `-`), and ILIAS's `v11.7` release tag satisfies Renovate's
`r.tag === 'v'+version` matcher path — so a `sourceUrl` packageRule
(`sourceUrl: https://github.com/ILIAS-eLearning/ILIAS` on `matchPackageNames:
["srsolutions/ilias"]`, no `changelogUrl`, no `versioning`/`extractVersion` change) should
yield **embedded** release notes on the next Renovate pass, not merely a link. The release
bodies are short pointers, so the substantive per-version notes live on docu.ilias.de:
11.6 → `docu.ilias.de/go/pg/230467_35` (security blog `docu.ilias.de/go/blog/15821/958`),
11.7 → `docu.ilias.de/go/pg/230470_35` (security blog `docu.ilias.de/go/blog/15821/966`).
(The rule itself is a tracked follow-up on this branch's wave, not a blocker for this PR.)

### Round 2 — what changes in 11.5 → 11.7

The delta is two maintenance releases in the same 11.x line — **11.6** (2026-11-17) and
**11.7** (2026-12-15) — and both are security releases: **24 fixes in 11.6** (incl.
unauthenticated file-preview generation, stored XSS in Main Menu and SCORM 2004, SQLi in
StudyProgramme, broken access control in Wiki) and **14 in 11.7**, three at **CVSS 8.7**
(arbitrary file move via answer images, object injection via test import, SQLi in test
settings-templates) plus an unrestricted `unserialize()` in RBAC log handling. Staying on
11.5 keeps the lab exposed to everything both rounds fix.

**Why 11.7 (the PR head) is the right destination over this ticket's original 11.6 title:**
the 11.6 release notes carry a Known Issue — updating to 11.3–11.6 can overwrite Content
Object pages with DataCollection Detailview content, with no way to restore (latest page
version kept, history intact); 11.7 **fixes** that bug. Landing on 11.6 would have parked
the instance on the buggy version. The live PR head is the safer target.

**Config risk: none.** No PHP/DB requirement change inside the 11.x line; `11.7-php8.4-apache`
exists on Docker Hub (multi-arch, pushed 2026-12-15, built from the announced 11.7 tarball —
MD5-verified); the image env surface is unchanged. The only breaking-change content (Listing-UI
component breaks, upstream PR 11444) hits custom plugins/skins — this deployment runs the
stock image with no plugin mounts.

### Verdict: SAFE TO MERGE

No configuration changes required; merge stays human-owned. Two operational caveats for the
merge leg (advisory, not blockers):

1. **Take a MariaDB backup of the `ilias` DB before the new pod first starts.** The chart sets
   `ILIAS_AUTO_UPDATE: "1"`, so the entrypoint runs `setup.php update -y` on every start — the
   migration is routine maintenance-release work, but after it migrates the schema, reverting
   the image tag is NOT a safe rollback; a DB restore is.
2. **Watch the first start.** The startup probe tolerates ~10 minutes
   (`failureThreshold: 60 × periodSeconds: 10`); a migration exceeding that gets
   liveness-killed mid-flight and can wedge a half-migrated DB — a crash-loop during migration
   is not a transient. (Minor watch item: the 10-minute cronjob could run jobs against a
   mid-migration schema; `concurrencyPolicy: Forbid` bounds it, window is minutes.)
