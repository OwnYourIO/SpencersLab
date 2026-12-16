# RESEARCH — AD-228: apache/tika Docker tag v3 (Renovate PR #78)

Ticket: AD-228 (dep). PR: https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/78
(branch `renovate/major-tika-monorepo`, Renovate 44.181.5, created 2026-11-19, updated
2026-12-10). Research date: 2026-12-14. Perspectives used: Renovate-mechanics, Apache-Tika
upstream, paperless-ngx-consumer, security-analyst, this-repo-GitOps — each grounded in
live sources (listed at the end); no claim rests on memory alone.

## TL;DR

PR #78 bumps the paperless tika sidecar `2.9.2.1-full` → `3.4.0.0-full` (single line in
`services/home/prod/values.yaml`, digest included; digest verified live against Docker Hub).
No Release Notes because apache/tika publishes **zero GitHub Releases** and its git tags
don't match the 4-segment docker tag family — and no Renovate config can fix the embedding
(source-verified); a link-only `changelogUrl` rule is the honest ceiling and the standing
policy mandates adding it. The bump is **security-positive** (current pin is vulnerable to
critical XXE CVE-2025-54988/66516 and the uncapped-multipart CVE-2026-54225/57819) and
**low-risk for this deployment** (3.x is the line paperless itself ships; Tika 4.x breaks
paperless and is structurally unreachable from a 4-segment pin). Recommendation:
**SAFE TO MERGE with two companion legs** — re-pin the two version-pinned tests and add the
validated changelog rule in the same wave; post-deploy smoke Office ingestion + watch the
sidecar's 700Mi memory limit.

## Round 1 — External changelog source investigation

### 1.1 Does upstream maintain a changelog? Yes — but not on GitHub Releases.

- **GitHub Releases: zero.** `GET /repos/apache/tika/releases` returns `[]` and the releases
  page renders "There aren't any releases here" (both fetched 2026-12-14). Apache Tika
  ships releases as dist artifacts + mailing-list announcements, never as GH Release objects.
- **GitHub tags exist, 3-segment, no `v` prefix** (`3.4.0-rc2`, `3.3.3`, `4.3.0`, …), and
  there is **no final `3.4.0` tag at all** — only `3.4.0-rc1`/`3.4.0-rc2` (Nov 2026); the
  final release was tagged only as rc's. There is no `3.4.0.0` tag either. This re-confirms
  and extends cf-166's Dec-3 finding ("tika has no `3.4.0.0` tag anywhere").
- **The real changelog is `CHANGES.txt` at the repo root** (per-release notes, e.g.
  "Release 3.3.0 - 3/18/2026" with bullet lists) — but the rolling file **omits 3.3.1,
  3.3.2, 3.3.3 and 3.4.0** (it jumps 4.0.0-beta-1 → 3.3.0). The authoritative notes for
  this bump live at **https://www.apache.org/dist/tika/3.4.0/CHANGES-3.4.0.txt** (read in
  full; summarized in Round 2). tika.apache.org/download.html confirms the 3.x line:
  "The 3.x line (3.4.0) remains supported and continues to receive bug fixes and dependency
  upgrades."
- **Source repo reachable:** yes — github.com/apache/tika, active (pushed 2026-12-14).

### 1.2 Why does PR #78 lack release notes?

Two independent defects, both source-verified:

1. **Zero releases to fetch.** Renovate 45.28.5's github changelog source
   (`lib/workers/repository/update/pr/changelog/github/source.ts`) `getReleaseList` queries
   GitHub **Releases only** (GraphQL `queryReleases`) — there is no changelog-file fallback
   on the docker-dep-via-sourceUrl path. Zero releases → nothing to embed, nothing to
   compare-link. (The wekan precedent: no matching release ⇒ no section at all.)
2. **Tag-family mismatch even if releases existed.** Docker tags are 4-segment
   (`3.4.0.0-full`); GitHub tags are 3-segment (`3.4.0`) — and the final `3.4.0` tag doesn't
   exist. None of the matcher paths bridge `3.4.0.0-full` → `3.4.0`.

**Not** a wrong-repo trap: the PR body already carries `[source](https://github.com/apache/tika)`
— the image's OCI `source` label resolves correctly (unlike AD-207's llama-swap). So a
`sourceUrl` override would be **redundant** (AD-214's redundancy lesson cuts both ways).

### 1.3 Why does Renovate target 3.4.0.0-full when Docker Hub's newest is 4.3.0-full?

The docker versioning module's `isCompatible` gate
(`lib/modules/versioning/docker/index.ts`, 45.28.5): a candidate is compatible with the
current value only when **suffix and release-segment count both match**. Current pin
`2.9.2.1-full` = 4 segments + `-full` ⇒ only 4-segment `-full` tags qualify; `4.3.0-full`
(3 segments) is excluded, and `4.3.0-1-full` fails the suffix check. `3.4.0.0-full` is the
max compatible tag. **Consequence:** while the pin stays 4-segment `-full`, Renovate can
never propose 4.x — which happens to be exactly right, because Tika 4 breaks paperless
(§2.3). The PR title "to v3" is this gate's output, not a choice.

### 1.4 Concrete packageRule (validated) and the standing policy

Standing policy (dependency-management skill, owner directive 2026-12-14): a dep with an
upstream changelog source and no renovate.json rule gets the validated rule added without
asking. apache/tika has **no rule at all** (39 packageRules, zero tika matches) and does
have a changelog source → the rule lands. Shape (validated `valid: true` strict +
`lint clean` via global-renovate inline `configContent`, 44.181.5):

```json
{
  "description": "Apache Tika changelog source: upstream publishes no GitHub releases (tags only, 3-segment, and no final 3.4.0 tag exists) while the docker tag family is 4-segment (3.4.0.0-full), so embedded release notes are impossible; link the rolling CHANGES.txt instead (AD-207/AD-214 link-only ceiling).",
  "matchDatasources": ["docker"],
  "matchPackageNames": ["apache/tika"],
  "changelogUrl": "https://github.com/apache/tika/blob/main/CHANGES.txt"
}
```

No `sourceUrl` (label already correct), no `versioning`/`extractVersion` (AD-207 danger
lesson — never bridge; it can delete the PR), no top-level `fetchChangeLogs` (default `pr`
already on). `changelogUrl` is pure PR-body link rendering — zero lookup impact, zero
regression risk. The rule link stays valid for future bumps even though CHANGES.txt lacks a
3.4.0 section today; for THIS bump the accurate notes are the dist file above.

**Rule-count consequence:** `tests/services/forgejo-renovate.sh` t8 pins
`len(packageRules) == 38`, but the file already carries **39** (AD-221's rule landed
without a re-pin — t8 is red on main today, pre-existing). Adding the tika rule makes 40:
the wave re-pins t8 to **40** in the same commit (pair-whole law; AD-214's count-drift
lesson), repairing the existing drift on the way.

## Round 2 — Version change analysis (2.9.2.1 → 3.4.0)

### 2.1 Security (the strong motivator — current pin is vulnerable)

- **CVE-2025-54988 / CVE-2025-66516** (GHSA-p72g-pv48-7w9x / GHSA-f58c-gq56-vjjf):
  **critical XXE** via a crafted XFA file inside a PDF, in tika-parser-pdf-module and
  tika-core **1.13 through 3.2.1** — the current pin 2.9.2.1 is squarely affected. Fixed in
  **3.2.2**. Red Hat rates it Critical (CVSS v4 10.0; NVD/CISA 9.8) with SSRF/data-
  exfiltration potential; OpenCVE lists 4 known exploits. Exposure here is bounded (tika is
  a localhost-only sidecar, not publicly exposed) but the input is semi-untrusted (paperless
  mail-fetch + consume folder).
- **CVE-2026-54225 + CVE-2026-57819**: tika-server multipart/form-data attachment and
  form-parameter caps — fixed in **3.3.3/3.4.0**; the current pin has no caps (upload-DoS
  surface on exactly the endpoint paperless uses).
- 3.4.0 also fixes a **SQLite/GeoPackage SQL-injection** (crafted table names ran as SQL)
  and hardens external-tool invocation (TIKA-5065 lineage).

### 2.2 What changed 2.9 → 3.4 (from CHANGES-3.4.0.txt + CHANGES.txt, read in full)

- **3.0.0 line:** Java 11 baseline (TIKA-4128); TagSoup→JSoup HTML parsing; boilerpipe
  handler repackaged; xerces2 removed; `custom-mimetypes.xml` classpath location change;
  `text/javascript` media type — all library-level; the REST server contract is unaffected.
- **3.3.x:** SAX-based OOXML parsers become **default** (3.3.2 — extraction output may
  differ slightly, generally improved); `tika-server` requires `enableUnsecureFeatures=true`
  to start when `/pipes`, `/async` or `/status` are selected (3.3.2 — paperless selects
  none); `FileSystemFetcher` needs `allowAbsolutePaths=true` for absolute paths (3.3.0 —
  paperless streams uploads, unaffected); poi-ooxml-full switch; attachment caps (above).
- **3.4.0:** **tika-server requires Java 17** (CXF 4.2 / Jetty 12.1 / Jakarta REST 4.0;
  tika-core/parsers stay Java 11) — the docker image bundles its own JRE, so no host-side
  change; zip-bomb ratio default 100→1000 and applied across more paths (net more
  permissive, stricter than the old unbounded /rmeta path); multipart caps (above).
- **3.4.0 is the 3.x maintenance-line head** ("New work goes into 4.x; the 3.x line receives
  bug fixes and dependency upgrades" — tika.apache.org).

### 2.3 Consumer compatibility — paperless-ngx (grounded in this repo's deployment)

How this repo deploys tika: `services/home/prod/values.yaml` L748-749 pins the **tika
sidecar of the paperless controller** (umbrella `home` chart, dep alias `paperless`),
same pod as the paperless webserver; `PAPERLESS_TIKA_ENABLED=1`,
`PAPERLESS_TIKA_ENDPOINT=http://localhost:9998` (L641-643); resources 700Mi limit /
250Mi request. The gpu cluster's `tika:` block (services/gpu/prod/values.yaml L1232) is a
**pipelines feature toggle of the external open-webui chart** — no image pin anywhere in
this repo's charts, not Renovate-tracked (Adjacent §3).

- **3.x is the supported line for paperless:** maintainer stumpylog on "Is Tika 3
  supported?" (discussion #7996): "It's fine"; paperless's own compose files ship
  `docker.io/apache/tika:3.3.1.0` with the same `localhost:9998` endpoint contract.
- **4.x breaks paperless** (issue #13755, Aug 2026): Tika 4 removed `/tika/form/*`
  (tika-client 0.11.0 PUTs `/tika/form/text` → 404 → every Office/.eml parse fails),
  renamed metadata keys (`X-TIKA:content`→`tk:content`), and moved jars to
  `/opt/tika-server/` (old entrypoints crash-loop). 3.4.0 keeps the traditional runnable
  jars and the 3.x REST contract — port 9998 default unchanged.
- The §1.3 isCompatible gate means the 4-segment pin **structurally cannot drift to 4.x**
  while Renovate manages it. If a human later re-pins to a 3-segment tag, 4.x becomes
  reachable and would break ingestion — worth a guard note in the plan.

### 2.4 Risk summary for THIS deployment

| Risk | Level | Basis |
|---|---|---|
| Breaking config change needed | **None** | endpoint/port/resources unchanged; Java 17 lives inside the image |
| Consumer (paperless) compatibility | **Low** | 3.x = paperless's own shipped line; REST contract stable in 3.x |
| Security posture | **Improves** | fixes critical XXE + multipart-cap CVEs the current pin carries |
| Extraction behavior drift | **Low, smoke-test** | SAX OOXML default (3.3.2) may shift output slightly |
| Memory (700Mi limit) | **Watch post-deploy** | Jetty 12/CXF 4.2 server; footprint comparable, OOMKilled check after sync |
| Digest integrity | **Verified** | PR digest == live `docker-content-digest` of `3.4.0.0-full` (registry HEAD probe) |

**Recommendation: SAFE TO MERGE** — with two companion legs landing in the same wave
(the PR alone leaves two test pins stale): (1) re-pin
`tests/services/home-dead-image-refs.sh` (s3 `2.9.2.1-full@sha256:` count string →
`3.4.0.0-full@…`; s4 tag-format expectation likewise) and `tests/services/forgejo-renovate.sh`
t8 count 38→40 (also repairs the pre-existing 39≠38 red); (2) add the §1.4 changelogUrl
rule. Post-deploy: smoke Office/.eml ingestion through paperless consume; watch the tika
sidecar for OOMKilled. Not "needs configuration changes" — nothing in values needs editing.

## Contradictions and how to weigh them

- **cf-166 "no `3.4.0.0` tag" vs the PR existing:** no conflict — cf-166 meant GitHub;
  re-verified true and extended (no final `3.4.0` git tag either). Docker Hub and
  apache.org/dist both carry 3.4.0; only the GitHub tag line is missing it.
- **"Latest is 4.3.0" vs PR targeting 3.4.0.0:** not a contradiction — the isCompatible
  gate (§1.3) excludes 3-segment tags; verified in the 45.28.5 versioning source.
- **"3.4.0 remains supported" (tika.apache.org) vs paperless pinning 3.3.1.0:** both true;
  same maintenance line, one patch ahead; the REST contract that matters to paperless is
  stable across 3.x.
- **CHANGES.txt lacks a 3.4.0 section vs dist has CHANGES-3.4.0.txt:** upstream omits
  patch/line-head releases from the rolling file; the dist file is authoritative for this
  bump, the rolling file is the right persistent rule link.

## Implications for the plan

- The dev wave is **not just the PR's one line**: re-pin both test files (home-dead-image-refs
  s3/s4; forgejo-renovate t8 → 40) and add the validated tika packageRule, all in the same
  commit wave (pair-whole law).
- Keep the pin in the **4-segment `-full` family** — do not "modernize" to a 3-segment tag;
  that opens the door to 4.x, which breaks paperless (#13755).
- Deploy follow-through: ArgoCD sync → smoke-test a .docx/.eml through paperless consume;
  watch the tika sidecar's memory (700Mi limit) for OOMKilled.
- The PR body's "⚠️ Some dependencies could not be looked up" warning is Dependency-Dashboard
  boilerplate (#92), unrelated to tika — no action.

## Open questions

1. Landing shape: rebase PR #78 and push companions onto `renovate/major-tika-monorepo`,
   or land companions as a separate commit on the ticket branch? Best guess: companions ride
   the ticket branch (repo convention keeps Renovate branches pristine); coord decides.
2. t8 is red on main today (39 rules vs pinned 38, AD-221 drift). Best guess: the re-pin to
   40 in this wave is the sanctioned repair (pair-whole law); no separate ticket needed.
3. gpu open-webui `pipelines.tika`: external chart, no tracked pin, Renovate never flags it
   — best guess: no action; recorded here so the plan doesn't chase it.

## Adjacent

- `services/gpu/prod/values.yaml` L1232 `tika:` — open-webui pipelines toggle (external
  chart; `charts/open-webui` does not exist in this repo); no image pin, no Renovate dep.
- Renovate's `constraints` block is helm-only (`3.22.2`); nothing constrains tika.

## Sources

- PR #78 + files + diff: readonly-forgejo `get_pull_request_by_index` / `list_pull_request_files` / `get_pull_request_diff` (CuratedForest/SpencersLab).
- Repo: `services/home/prod/values.yaml` (L641-643, L746-755), `services/home/prod/Chart.yaml` (L35), `services/gpu/prod/values.yaml` (L1232), `renovate.json` (39 rules, no tika), `tests/services/home-dead-image-refs.sh` (L57-114, L214), `tests/services/forgejo-renovate.sh` (t8, L345-390).
- github.com/apache/tika: releases page (empty), tags page, API `/repos/apache/tika` + `/tags` + `/releases` (count 0) + `/contents/` (CHANGES.txt present) — fetched 2026-12-14.
- CHANGES.txt (main) + https://www.apache.org/dist/tika/3.4.0/CHANGES-3.4.0.txt — read in full.
- https://tika.apache.org/download.html — 3.x line status, Java 17 server requirement, 4.x migration note.
- Docker Hub API tags (2.x/3.x/4.x families + push dates) + registry HEAD `3.4.0.0-full` digest probe (`sha256:33d96e4c…` == PR pin).
- Renovate 45.28.5 source: `lib/modules/versioning/docker/index.ts` (isCompatible), `lib/workers/repository/update/pr/changelog/github/source.ts` (releases-only getReleaseList).
- paperless-ngx: discussion #7996 ("It's fine"), issue #13755 (Tika 4 breaks ingestion; compose pins 3.3.1.0), docs.paperless-ngx.com configuration (endpoint defaults).
- CVE records: CVE-2025-54988 (GHSA-p72g-pv48-7w9x), CVE-2025-66516 (GHSA-f58c-gq56-vjjf, Red Hat/NVD/Ubuntu/OpenCVE), CVE-2026-54225 + CVE-2026-57819 (via CHANGES-3.4.0.txt / CHANGES-3.3.3).
- Config validation: global-renovate `validate_config` (valid:true, strict) + `lint_config` (clean) on the inline rule, 44.181.5.