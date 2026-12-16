# RESEARCH — AD-248 round 1: erpnext Helm dependency changelog source

Deep-research round 1 of two (round 2 = version-change analysis, separate session).
Ask: is there a viable source of external changelogs for the `erpnext` Helm
dependency, and how could Renovate be configured to fill the gap?

## TL;DR

- The chart dep (`erpnext 8.0.89 → 8.0.96`, PR #15) has **structurally no
  fetchable changelog**: the helm index carries no `home:`/`sources:` field
  (so Renovate cannot even resolve a sourceUrl), and the chart's upstream repo
  (frappe/helm) has no releases past 1.0.1 (2020) and no CHANGELOG file.
- The **real** changelog lives in frappe/erpnext's GitHub Releases (rich
  bot-generated notes, `v16.x` tags) — reachable, and the fetch token is
  already wired — but Renovate matches releases against the *dep* version
  (`8.0.96`), which no frappe/erpnext tag carries. Embedded notes for the
  chart dep are impossible without an upstream change.
- Viable config: a link-only `changelogUrl` (the repo's existing loki
  precedent) pointing at https://github.com/frappe/erpnext/releases,
  optionally plus `sourceUrl` → frappe/helm for the canonical chart-repo
  link/compare links. Card's `fetchChangeLogs` framing is wrong (default is
  already `pr`; the repo doesn't disable it) and toggling it would change
  nothing — the gap is source/content, not the switch.

## Key findings

### 1. Where `erpnext` lives for this repo

- Wrapper chart `charts/erp-next` depends on the **external** chart
  `erpnext 8.0.89` from `https://helm.erpnext.com`
  (`charts/erp-next/Chart.yaml:6-8`, `charts/erp-next/Chart.lock`). Tracked by
  Renovate's built-in helm manager (commit topic "Helm release {{depName}}").
- Live PR: **#15** on `git.spencerslab.com/CuratedForest/SpencersLab`
  (migrated number), head `renovate/erpnext-8.x`, "Update Helm release
  erpnext to v8.0.96", open since 2026-11-19, last updated 2026-12-10,
  mergeable. Its body is the updates table + dashboard warning only — **no
  Release Notes section** (read via `readonly-forgejo` PR #15 body).
- The **image** `frappe/erpnext:v16.63.0` is pinned at
  `charts/erp-next/values.yaml` (`erpnext.image.tag` line ~19, plus the two
  `jobs.custom` create-site container images at lines ~138 and ~171, each
  marked "keep in sync with erpnext.image.tag"). The docker dep already has a
  `sourceUrl` rule: `renovate.json:466-475` — matchDatasources `docker`,
  matchPackageNames `frappe/erpnext`, sourceUrl `https://github.com/frappe/erpnext`,
  with a description that explicitly scopes it "image only; the erpnext chart's
  8.0.x line has no matching upstream tag line and stays unruled."
- `services/grow/prod/values.yaml` references `erp-next` (the wrapper, version
  line commented out — internal chart, not a Renovate target). No
  `custom-values/` erpnext entry beyond the bitwardenIds sentinels in the
  chart values.
- cf-166's prior audit already classified this dep: chart `8.0.89→8.0.95` was
  "structurally note-less" (index `sources` 0/N; frappe/helm bare tags
  resolve as COMPARE-class only), while the image `v16.52.1→v16.62.0` matched
  a release exactly → EMB
  (`.agents/plans/2026/2026-12-cf-166-feat-renovate-release-notes/chunks/C03.md:186,200`).

### 2. Upstream: is there a changelog, and where?

- **Chart repo** = [`frappe/helm`](https://github.com/frappe/helm) on GitHub —
  repo `homepage` is `https://helm.erpnext.com`, description "Helm Chart
  Repository for Frappe/ERPNext" (GitHub API repo object). It carries **bare
  `8.0.x` tags**; newest is `8.0.96` at commit `fafc5615`, pushed
  2026-12-09T13:52:51Z — the same timestamp as the helm index's `8.0.96`
  `created` field, confirming frappe/helm is the index's source of truth.
- **frappe/helm has nothing fetchable**: exactly **one GitHub release in the
  repo's entire history** — `1.0.1`, published 2020-05-10, empty body (GitHub
  API `/releases`). A full recursive tree listing of `main` shows **no
  CHANGELOG.md anywhere** (root has CONTRIBUTING/LICENSE/README/chartpress;
  `erpnext/` has MIGRATION.md + README.md only). So: no Releases metadata, no
  known changelog filename → nothing for Renovate's github fetcher to embed,
  at any 8.0.x version.
- **App repo** = [`frappe/erpnext`](https://github.com/frappe/erpnext): rich
  GitHub Releases per version, tags `v16.x`, bot-generated (`frappe-release-bot`)
  with Breaking Changes / per-module bug-fix sections and a Full-Changelog
  compare link. Latest: `v16.63.0` published 2026-12-09T13:11Z
  (GitHub API `/releases`). **Chart 8.0.96's `appVersion` is `v16.63.0`**
  (helm.erpnext.com index.yaml) — so the human-meaningful changelog for this
  bump is the frappe/erpnext `v16.62.0...v16.63.0` release notes.
- **The index itself gives Renovate no way there**: `helm.erpnext.com/index.yaml`
  has **zero `home:` and zero `sources:` fields** on the erpnext entry (curl +
  grep, both counts 0). Renovate's helm datasource docs: "Source URL support:
  Yes — determined from the `home` field or the `sources` field in the results"
  (https://docs.renovatebot.com/modules/datasource/helm/). No field → no
  sourceUrl → no fetch attempt at all. This is the structural root cause; the
  missing upstream content is the second wall behind it.

### 3. Renovate configuration — what would actually work here

Mechanics verified against the Renovate docs (which correspond to 45.38.0;
prod runs the `ghcr.io/renovatebot/renovate:45.37.0-full` pin in
`.forgejo/workflows/renovate.yaml` — same 45.x mechanics line; cf-166 verified
44.181.5, the dependency-management skill verified 45.28.5):

- `fetchChangeLogs` (https://docs.renovatebot.com/configuration-options/):
  allowed values `off | branch | pr`, **default `pr`**. This repo sets nothing
  top-level except a digest-only `off` rule (`renovate.json:555-560`,
  "Digest-only updates change no version, so the changelog fetcher returns
  early"). So fetching is already ON; the card's "off or branch" framing and
  the implication that configuring this knob fills the gap are both wrong.
- Platform/token constraint (same page): changelogs fetchable from Azure
  DevOps, Bitbucket, GitHub (.com + Enterprise), GitLab; Forgejo/Gitea per the
  changelogUrl note. "If you are running on any platform except github.com,
  you need to configure a Personal Access Token to allow Renovate to fetch
  changelog notes from github.com." **This repo already satisfies it**:
  `RENOVATE_GITHUB_COM_TOKEN: ${{ secrets.RENOVATE_GITHUB_COM_TOKEN }}` in
  `.forgejo/workflows/renovate.yaml` (the "GitHub read-only donor token" the
  file header describes). The forge-only publishing posture is irrelevant —
  fetching is outbound.
- `changelogUrl` (same page): packageRules-only, **link-only** ("Renovate does
  not show the complete changelogs from the changelogUrl in its PR body text,
  you only get the URL"), templating supported. Zero lookup impact — the
  dependency-management skill's AD-207/AD-214 findings establish this is the
  zero-regression-risk shape.
- `releaseNotes` templating: no use here — there are no fetched notes to
  template from for this dep.

**Candidate rule shapes** (written against this renovate.json; both validate
against the same schema the ~30 existing sourceUrl/changelogUrl rules use):

A. **Link-only changelogUrl — the loki precedent** (`renovate.json:561-568`,
   the closest analogue in the repo: helm dep, no matching upstream tag line,
   "Not version-pinned: no chart-to-app version map is published"):

   ```jsonc
   {
     "description": "erpnext chart: the helm.erpnext.com index carries no home/sources field and frappe/helm has no releases or CHANGELOG past 1.0.1, so no notes can be fetched; link the app's release notes (chart 8.0.96 ships appVersion v16.63.0). Not version-pinned: Renovate matches releases on the chart version, and no frappe/erpnext tag carries the 8.0.x line.",
     "matchDatasources": ["helm"],
     "matchPackageNames": ["erpnext"],
     "changelogUrl": "https://github.com/frappe/erpnext/releases"
   }
   ```

B. **Optionally add `sourceUrl: "https://github.com/frappe/helm"`** to the
   same rule: gives the PR body a canonical chart-repo link, and frappe/helm's
   bare `8.0.96`/`8.0.89` tags make compare links resolve (cf-166 C03 probe:
   6/6 versions resolved, COMPARE class —
   `chunks/C03.md:186`). It will NOT embed notes (no release, no changelog
   file), and the compare-URL `v`-prefix guess is cosmetic — do not promise
   compare links in the PR without a live check.

C. **What must NOT be done**: `sourceUrl → frappe/erpnext` for the helm dep
   (cf-166's RESEARCH.md:135-136 proposed exactly this; its own C03/D12 audit
   refuted it — "erpnext-chart-8.x-absent", D12 in that folder's DECISIONS.md;
   the shipped rule is image-only). And `extractVersion` is unsafe class-wide
   per the dependency-management skill (tag-family mismatch → allVersions
   empty → the update PR itself disappears).

If a rule lands: `tests/services/forgejo-renovate.sh:393` pins packageRules to
**41 entries** — the count re-pin rides the same commit (pair-whole law,
AD-226 precedent recorded at `:389-391`). Validation via `global-renovate`
`validate_config` with inline `configContent` (isolated-filesystem gotcha per
the dependency-management skill; cf-214 C04's push-then-read transfer is the
known workaround).

### 4. Constraints — what makes it work or fail here

- **Content wall (decisive)**: frappe/helm maintains no releases and no
  changelog for the 8.0.x line → embedded release notes for the chart dep are
  impossible, config or no config. Only an upstream change (GitHub releases on
  frappe/helm, or a CHANGELOG.md there) would flip this class.
- **Matcher wall**: even pointing at frappe/erpnext (which HAS rich releases),
  the matcher keys on the dep version (`8.0.96`); no `v8.0.x`-family tag
  exists there. Renovate does not consult the chart's `appVersion` field for
  release matching. The chart↔app mapping is 1:1 but invisible to the
  fetcher.
- **Source-resolution wall**: no `home:`/`sources:` in the index → without a
  packageRule `sourceUrl`/`changelogUrl`, Renovate never even attempts a
  fetch. This is why PR #15's body is bare.
- **Token/platform**: satisfied already (donor token wired; github.com is a
  supported fetch platform). Not the blocker.
- **The image dep is already fine**: `frappe/erpnext` docker bumps match
  `v16.x` release tags exactly (cf-166 C03 row 38: EMB; v16.63.0 release
  exists) and carry the sourceUrl rule — image PRs get embedded notes. The
  gap is chart-side only.

## Contradictions and how to weigh them

1. **Card framing vs docs**: the card says `fetchChangeLogs` is "off or
   branch" and implies configuring it (plus a GitHub token) is the fix. Docs
   say default `pr`, and the repo doesn't disable it (except digest-only).
   Docs + repo win: fetching is on; the gap is structural (no source URL, no
   upstream content). The token premise in the card is correct but already
   satisfied.
2. **cf-166 RESEARCH.md vs cf-166 C03/D12 (shipped state)**: the RESEARCH doc
   proposed a helm-datasource erpnext rule → `sourceUrl:
   https://github.com/frappe/erpnext`; the plan's own tag-alignment audit
   (D12) refuted it for the chart (no 8.0.x tags on frappe/erpnext) and the
   shipped renovate.json rule is image-only with an explicit "chart stays
   unruled" description. The shipped state + audit win; the RESEARCH line is
   a known-wrong proposal (the dependency-management skill already flags
   cf-166's round-1 claims as unreliable where refuted).
3. **cf-166's `sources` count (0/671) vs today's index (0 entries with
   `sources:`/`home:`)**: consistent — same conclusion, refreshed against the
   live index this round (97 `8.0.x` versions, none carrying either field).

## Implications for the plan (what the planner must decide)

1. **Recommended shape**: one new packageRule — loki-style link-only
   `changelogUrl: https://github.com/frappe/erpnext/releases` on
   `matchDatasources:["helm"], matchPackageNames:["erpnext"]`, optionally plus
   `sourceUrl: https://github.com/frappe/helm` (canonical chart link; compare
   links resolve per cf-166's probe but are not promised). The
   dependency-management skill's **standing policy (owner directive
   2026-12-14)** says a dep with an upstream changelog source but no
   sourceUrl/changelogUrl rule gets the validated rule added **without
   asking** — an upstream changelog source exists here (frappe/erpnext
   releases), so the policy points at adding the rule; the planner should
   confirm the link target choice (app releases vs chart tags) and nothing
   else needs a user question.
2. **Do not** attempt embedded notes for the chart dep; record why (content
   wall + matcher wall above) so a later round doesn't retry it.
3. **Rule-count re-pin**: 41 → 42 in `tests/services/forgejo-renovate.sh`
   rides the same commit as any rule addition (pair-whole law).
4. **Validation command**: `global-renovate validate_config` on inline
   configContent (isolated-fs gotcha), plus the repo's renovate test suite
   re-pin check.
5. **Out of scope here**: PR #15's merge decision stays human-owned; the
   research delivery (per dependency-management workflow step 5) would be a
   PR comment on #15 via `global-forgejo` if the coord wants it — that is a
   coord/owner call, not this round's.
6. Round 2 (separate session) owns the version-change analysis: chart
   8.0.89→8.0.96 drags appVersion v16.34.2→v16.63.0 (deployed image is
   already pinned at v16.63.0 in values), so the config-risk surface is the
   chart's own templates/values, with the app-side changelog being the
   v16.63.0 release body cited above.

## Adjacent

- PR #15's body carries a "Some dependencies could not be looked up" warning
  (Dependency Dashboard issues/92) — pre-existing, unrelated to this dep's
  changelog question; noted so the planner doesn't chase it.
- The renovate branch's base is stale (its Chart.yaml shows wrapper
  `version: 2026.12.1` vs main's `2026.12.3`); Renovate's rebase checkbox /
  auto-rebase handles it — merge-conflict risk is cosmetic here.

## Open questions

- Link target preference: `frappe/erpnext/releases` (app notes — what an
  operator actually reads) vs `frappe/helm/tags` (chart repo). Recommendation:
  erpnext/releases as `changelogUrl` + frappe/helm as `sourceUrl`.
- Whether the coord wants the standing-policy rule added in THIS ticket's
  dev leg or parked (the policy says add-without-asking, but this card is
  framed as the v8.0.96 bump itself — the rule is adjacent, not the bump).

## Method note

Ran the storm method inline (survey → grounded interviews → contradiction
map) rather than scaffolding `storm-runs/` intermediate files, because the
launch constraint "write RESEARCH.md only, nowhere else" forbids the skill's
intermediate-file layout; every claim above is grounded in a primary source
read this round (GitHub API, live helm index, Renovate docs, live forge PR,
repo files) — no memory-only claims.
---

# RESEARCH — AD-248 round 2: version-change analysis (8.0.89 → 8.0.96) and config risk

Ask: what changes between the current erpnext pin and the target, and what is
the configuration risk of the bump? Round-1 facts above are upstream grounding
(verified, not re-derived here).

## TL;DR

- The chart bump is **small and safe**: 8 commits over 8.0.89→8.0.96, of which
  exactly ONE is a feature PR (#297, "persistence logs subpath"); the other 7
  are version-bump "Publish" commits. The feature is **fully inert in this
  repo** (every change is gated behind `persistence.{worker,logs}.subPath`,
  which this repo never sets) — rendered manifests are byte-identical.
- Round 1's appVersion framing needs one correction: external chart 8.0.89's
  own appVersion is **v16.52.1**, not v16.34.2 (v16.34.2 is the WRAPPER's
  stale `appVersion` metadata field). The app-side span v16.52.1→v16.63.0 is
  **already deployed** — values.yaml pins the image at v16.63.0 today — so
  PR #15 ships ZERO app-side change; app risk for this PR is nil.
- No CVE/security-labelled items found in any release body across the span
  ("not found" — the frappe release bot writes no security section; the
  permission-hardening items below are the security-adjacent ones).
- **Recommendation: SAFE TO MERGE.** Config surface is additive-only, no
  default changes anything that renders here, no migration step is introduced
  by the chart bump, and the app it "drags" is already running.

## Key findings

### 1. Chart-side diff 8.0.89 → 8.0.96 (the entire real change surface of PR #15)

Source: GitHub API `repos/frappe/helm/compare/8.0.89...8.0.96` — 8 commits,
23 files. Commit list: one feature commit `5ec1b2fd` "Feat/persistence logs
subpath (#297)" (2026-10-25) + seven `Publish` commits (2026-10-28 …
2026-12-09, the version bumps that minted 8.0.90–8.0.96). The seven Publish
commits touch only version stamps/README badges — the substantive diff is all
from #297:

1. **`erpnext/Chart.yaml`**: `version: 8.0.96`, `appVersion: v16.52.1 →
   v16.63.0`. Dependencies block untouched (the `mariadb` subchart condition
   line is context-only in the diff). No `home:`/`sources:` added (round-1
   structural finding still holds at 8.0.96).
2. **`erpnext/values.yaml`** (14 additions, 1 deletion):
   - `image.tag` default `v16.52.1 → v16.63.0` — **inert here**: the wrapper
     overrides `erpnext.image.tag: v16.63.0` already
     (`charts/erp-next/values.yaml:18-21`), so the rendered image does not
     move.
   - NEW key `persistence.subPathPermissions.enabled: true` (default ON).
   - NEW keys `persistence.worker.subPath` and `persistence.logs.subPath`,
     both commented-out defaults (empty string).
3. **`erpnext/templates/_helpers.tpl`**: new `erpnext.subPathInitContainer`
   helper — a root-running `fix-subpath-permissions` init container that
   mkdir/chowns subPath dirs. **Renders nothing unless
   `persistence.worker.subPath` or `persistence.logs.subPath` is set** (the
   helper's own guard: `{{- if or $p.worker.subPath $withLogs }}` inside
   `{{- if $p.subPathPermissions.enabled }}`).
4. **7 deployments (gunicorn, nginx, scheduler, socketio, worker-default/short/long) + 8 job
   templates (configure, create-site, migrate, drop, backup, clear-cache,
   fix-volume-permission, create/drop-multiple-sites)**: each gains
   `subPath:` lines on the `sites-dir`/`logs` volumeMounts, all wrapped in
   `{{- if .Values.persistence.*.subPath }}` conditionals, plus the gunicorn
   deployment's `initContainers:` guard widened from
   `if .Values.worker.gunicorn.initContainers` to `if or ... $subPathInit` —
   with both operands empty the block renders exactly as before.
5. **README.md / README.md.gotmpl**: doc-only (badges + the two new values
   documented). `MIGRATION.md` in the chart was **not touched** anywhere in
   the range (absent from the compare file list).

### 2. Grounding against THIS repo's config surface

What the wrapper actually sets (`charts/erp-next/values.yaml`,
`services/grow/prod/values.yaml:34-38,106-113`,
`charts/erp-next/templates/`):

- `persistence.worker`: `enabled: true`, `existingClaim: erp-next` (own PVC
  from `templates/pvc-erp-next.yaml`) — **no subPath set** → the entire #297
  feature stays dark. `persistence.logs.enabled: false` (emptyDir logs), no
  subPath.
- `image.tag: v16.63.0` + the two `jobs.custom` init/main containers pinned
  `frappe/erpnext:v16.63.0` ("keep in sync" lines ~138, ~171) — matches the
  new chart default, so even a lost override would be a no-op.
- External MariaDB (`dbHost: mariadb-erp-next`, `mariadb-sts.enabled:
  false`), explicit `externalRedis` URLs, `fullnameOverride`-pinned valkey
  subcharts, static job names — **none of these keys were touched by the
  chart diff** (no rename/removal/default-change anywhere in the 23-file
  list).
- Ingress/proxy: the chart renders none of the routing this service uses
  (grow serves it via the `erp-next`/`erp` subdomain pattern at
  `services/grow/prod/values.yaml:106-113`, port 8080) — untouched by the
  diff.
- No `custom-values/` erpnext entry beyond the bitwardenIds sentinels
  (round-1 finding, re-confirmed by grep).

Conclusion: for every value this repo sets, the 8.0.96 templates render
identically to 8.0.89. The bump's only rendered effect is the (overridden)
image-tag default and the Chart.lock digest.

### 3. App-side delta behind the appVersion bump — already deployed, zero PR risk

The image `frappe/erpnext:v16.63.0` is what the cluster already runs
(`charts/erp-next/values.yaml:20`). PR #15 changes no container image. For
completeness, the app span the chart's appVersion moves through
(v16.52.1 → v16.63.0; releases v16.53.0 … v16.63.0, GitHub API
`repos/frappe/erpnext/releases`) is:

- **Shape**: bot-generated notes, per-module bug-fix sections (General,
  Accounts, Selling, POS, Buying, Stock, Manufacturing, Assets, Projects,
  CRM, Setup…), no structural/platform items in the module sections.
- **Breaking-change items in the span** (each a permission/behaviour
  tightening, all shipped already since the image is live):
  - v16.36.0: access checks added to several actions/record lookups; role
    access updated, existing custom rules carried through upgrades
    (PR #59284).
  - v16.50.0: user-permission checks for records used in accounting/stock/
    asset/manufacturing/project actions; role updates for Payment Terms
    Template, POS Invoice, Serial and Batch Bundle, Address (PR #59360);
    tax-template view grants widened for sales/purchasing/stock/manufacturing
    roles (PR #59787).
  - v16.35.0: removes the "Print IRS 1099 Forms" button (US-tax-specific,
    PR #58992).
  - v16.63.0: Custom API rows in Financial Report Template now run only
    methods registered by an installed app; the report stops and names the
    row if unregistered (PR #70229) — the only item in the target release.
- **v16.37.0 → v16.50.0 gap**: no GitHub releases for v16.38.0–49.x exist
  (the bot publishes irregular minors) — the wrapper's stale appVersion
  (v16.34.2) sits below that gap, so theme confidence for v16.38–49 is
  bounded by "no release notes exist", not by anything read here.

### 4. Migration requirements

- **Chart bump**: no migration. Chart 8.0.96's MIGRATION.md is unchanged from
  8.0.89's, and no template in the diff alters job ordering or DB access
  paths. The wrapper's own create-site job is idempotent ("already exists" →
  continue, `charts/erp-next/values.yaml:183-190`).
- **App side**: any DB migration for v16.52.1→v16.63.0 would have run with
  the image bump (already merged and deployed) — PR #15 introduces no new
  migration step, no destructive ordering, nothing operator-run.

### 5. Security fixes / critical patches in the span

**Not found** — no release body between v16.34.2 and v16.63.0 contains CVE
references, "security patch", "vulnerability", XSS or injection language
(swept all 18 release bodies via GitHub API). The security-adjacent items are
the permission-hardening breaking changes listed in §3 (v16.36.0, v16.50.0,
plus v16.53.0's warehouse-scoped valuation-rate visibility). All are already
live in the deployed image; none is gated by this chart bump.

## Contradictions and how to weigh them

1. **Round 1's appVersion framing vs the chart diff**: round 1 (Implications
   #6) said the bump "drags appVersion v16.34.2→v16.63.0". The v16.34.2 side
   is the WRAPPER chart's own `appVersion` field
   (`charts/erp-next/Chart.yaml:4`), which Renovate does not rewrite; the
   external chart 8.0.89's appVersion is v16.52.1 (the compare diff shows the
   exact `-appVersion: v16.52.1` line). The diff wins — it is the primary
   artifact. The practical conclusion round 1 drew (deployed image already
   v16.63.0 → app-side risk nil) is unaffected; only the left endpoint was
   misattributed. The wrapper's stale `appVersion: v16.34.2` is a metadata
   hygiene item, not a risk.
2. **`subPathPermissions.enabled` defaults to TRUE** — a new default-on key
   looks scary at a glance, but the init container it gates renders only when
   a subPath is set, and this repo sets none. Default-on + inert-for-this-
   config is the honest reading; do not flag it as a behaviour change here.
3. Round-1 contradiction #2 (cf-166 RESEARCH.md vs shipped renovate state)
   stands unchanged; round 2 adds nothing to it.

## Implications for the plan (what the planner must decide)

1. **Merge recommendation: SAFE TO MERGE.** The rendered diff for this
   repo's values is empty; the only moving parts (image-tag default,
   Chart.lock digest) are no-ops/expected. No configuration change in this
   repo is required or advisable alongside the bump.
2. **No migration or operator step** rides this PR. If the merge wave also
   syncs ArgoCD, the immutable-Job note in the values file
   (`charts/erp-next/values.yaml:130-132`, delete `erp-next-create-site` /
   `erp-next-conf-bench` after a chart bump) is precautionary only — the
   rendered Job specs do not change, so nothing needs deleting; deleting is
   harmless if done anyway.
3. **Optional hygiene (planner's call, not a gate)**: bump the wrapper
   chart's stale `appVersion: v16.34.2` → `v16.63.0` in the same commit as a
   metadata fix, or leave it — Renovate will not touch it.
4. Round 1's changelog-rule work (link-only `changelogUrl`, standing policy)
   remains adjacent and orthogonal to this verdict.
5. Validation for the merge leg is the repo's standard: `helm lint` +
   `helm template charts/erp-next` after `helm dependency update` picks up
   8.0.96 (helm lives at `~/.local/bin` per AGENTS.md).

## Open questions

- None blocking. (Round 1's two open questions — changelogUrl link target,
  rule-landing placement — are unchanged and still the coord's.)

## Method note (round 2)

Same constraint as round 1: storm method run inline (chart diff → repo config
grounding → app-release sweep), no `storm-runs/` files (write-to-RESEARCH.md-
only). Sources: GitHub API compare + releases for `frappe/helm` and
`frappe/erpnext` (read live this session), repo files cited by path/line. No
memory-only claims; the one "not found" (§5) is an honest sweep result, not a
gap-filled guess.
