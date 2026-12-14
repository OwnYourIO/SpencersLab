# PLAN: AD-166 Renovate Release Notes
feature: 2026/2026-12-cf-166-feat-renovate-release-notes
card: BOARD RUN — the coordinator recorded the card intake in `STATE.json` `kickoff` (no `CARD.yaml` was written for this run; card `CWWz87QBW83x2B4wv`, slug `cf-166-feat-renovate-release-notes`). Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Make open Renovate PRs carry the release notes they structurally cannot compute today: add 23 packageRules to `renovate.json` (20 `sourceUrl` rules pointing the changelog fetcher at known upstreams, 2 curated `changelogUrl` links — Grafana dashboards + Loki — for deps with no fetchable source, 1 documented digest hygiene rule), retire the proven-inert `# changelog:`/`# sourceUrl:` regex manager (#9) plus its three Chart.yaml annotations, and repair the baseChartVersion adjacency so the three blind appsets (`dev`, `gpu`, `gpu-ai`) track base-chart bumps too (OQ9 question-round ruling, chunk C02). Acceptance item (a) — the fix inventory recorded before any config change — is already satisfied: EXPLORE.md §4 + `STATE.json.fix_inventory` (108 open PRs, 63 with `### Release Notes`, 45 without).

**Rework round (owner fork D33, ruled 2026-12-06 — chunk C03, wave 2):** research round 2 corrected the PR-87 causality (D32: wekan already had `sourceUrl` from the helm datasource; the missing section is ZERO TAG CORRESPONDENCE, which in 44.181.5 suppresses the whole section, compare links included). Per the owner ruling ("Go for it" = 1A/2A/3A): the wekan rule gains `versioning: "semver-coerced"` (38/38 tag pairs resolve; compare-links-only expected — CHANGELOG headings are 2-segment), the provably no-op golang `sourceUrl` rule is DELETED (datasource already supplies the URL; packageRules 34→33), and the ledger is RE-BASELINED onto the Dec-5 110-PR / 46-NO-RN inventory with a per-dep tag-correspondence audit under each dep's real datasource versioning (the ledger re-cut + expectations below are its output; the Dec-3 ledger stays as the historical record).

## Out of scope
- The AD-167 sibling agent loop; merging/landing and the post-merge nightly spot-check (owner-owned, AGENTS.md git law).
- Renovate version bumps (PR #124 offers 45.x): this config lands on the pinned `44.181.5` (D: the verified contract); re-validate after any future bump.
- PRs that can never carry notes (digest/commit pins) and tag-misaligned families — they are the carry-over ledger below, input for AD-167.
- The baseChartVersion adjacency fix (EXPLORE gotcha 6: `services/dev/prod`, `services/gpu/prod`, `services/gpu-ai/prod` invisible to the baseChartVersion manager) was ruled IN scope by the question round (OQ9): it is chunk C02. What stays out of it: landing its nightly PRs (owner-owned, like every other PR).
- No chart code, no image tags/Chart versions bumped, no top-level config keys added, nothing outside `renovate.json` + the Chart.yaml comment lines + the plan folder (+ `tests/renovate/*` via agent-test only).

## Commands
Validation = the repo's designed net (no unit-test suite). `agent-test` runs these as red-first contracts; `dev` runs them while implementing; `agent-review` re-runs ALL as its first step.

```bash
bash tests/renovate/chart-lock-consistency.sh
bash tests/renovate/chart-pin-extraction-guard.sh
bash tests/renovate/chart-yaml-legs.sh
bash tests/renovate/dockerfile-pins.sh
bash tests/renovate/forgejo-move-config.sh
bash tests/renovate/kubernetes-mcp-version-floor.sh
bash tests/renovate/services-values-pins.sh
bash tests/renovate/system-upgrade-controller.sh
export PATH=$HOME/.local/bin:$PATH && helm lint charts/mariadb-operator   # comment-only Chart.yaml edit smoke
export PATH=$HOME/.local/bin:$PATH && helm lint services/home/prod
```

MCP legs (`global-renovate`, exact bundled CLI `renovate: 44.181.5`), dev runs + review repeats:
- `check_setup(repoPath=<worktree root>)`, then `validate_config` and `lint_config` against the changed `renovate.json` — both must be clean (this is acceptance item (b)'s hard leg).
- `resolve_config` before/after + `resolve_config_diff` — the blast-radius evidence (expected changed surface: +23 packageRules, −1 customManager, nothing else).
- `test_package_rules` per representative dep (see chunk AC) — the offline proof that each new rule matches its PR's dep and emits its `sourceUrl`/`changelogUrl` (this is the pre-merge "notes WILL be fetched" evidence).
- `dry_run` — attempt once. Agent sessions have no `RENOVATE_TOKEN`; if it fails on platform auth, the DESIGNED PASS SHAPE is `dry_run => env-limited (no platform token in agent session), acceptance on validate_config + lint_config + test_package_rules` (precedent: `docker build => no-daemon, CI-deferred`, cf-77). The live "PR shows notes" leg is the first nightly after merge re-rendering open PR bodies in place (RESEARCH Q4/D09) — owner-owned, tracked in the final summary as the carry-over evidence note.

C03-only legs (rework, PRE baseline = `git show deb2270cf:renovate.json`, POST = worktree `renovate.json`; global-renovate is FS-ISOLATED — every leg takes `configContent` inline with the fnv1a64 compact-canonical fidelity proof per payload per the C01/C02 method; the `global-renovate`/`dev-renovate` namespaces churn across harness restarts — retry once after a restart before declaring outage):
- `validate_config` on POST valid + `lint_config` PRE/POST attribution: the 4 pre-existing `automerge-without-automerge-type` warnings byte-identical PRE≡POST, zero findings attributable to C03.
- `resolve_config_diff` PRE→POST — exactly **−1 packageRule** (the golang/go rule), **+1 changed rule** (wekan: `versioning` inserted + description reworded), `fieldsChanged 0`, customManagers and top-level keys untouched, nothing else.
- `test_package_rules`: (a) wekan@`services/home/prod/Chart.yaml` → wekan rule matches, emits `sourceUrl` AND `versioning: semver-coerced`; (b) wekan OUT-of-scope file → still no match (OQ4 law intact); (c) golang representative `{depName:"golang", packageName:"golang", datasource:"golang-version", currentValue:"1.27.3"}` (`packageName` mandatory — 44.181.5's `matchPackageNames` matches `packageName`, so without it the PRE-side leg matches nothing and proves nothing; review C03 minor) → matches NO config rule emitting `sourceUrl` under POST, while PRE shows the deleted rule matching — proves the dep resolves via the datasource (D33-2A).
- `dry_run` once → designed env-limited shape (cf-77).

C03 audit probes (T3, chunk C03 "Tasks" owns the method) run from repo root: anonymous `git ls-remote --tags` + `github.com` web endpoints + `releases.atom` + `raw.githubusercontent.com` + the datasource's own index (helm `index.yaml` curl-to-file + targeted parse); `api.github.com` budget is scarce (FRICTION 2026-12-03) — anonymous only, prefer tag-list greps. Compiled 44.181.5 versioning semantics via `npm i renovate@44.181.5` in a `/tmp/opencode` scratch dir (the RESEARCH R2 rig). No docker daemon; no GitHub token; `PATH=$HOME/.local/bin:$PATH` for the helm smokes.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Release-notes packageRules + retire inert manager #9 | M | 1 | [] | — |
| C02 | baseChartVersion adjacency: dev/gpu/gpu-ai appsets | S | 1 | [] | independent of C01 (file-disjoint; no shared test legs) — same wave, id order |
| C03 | D33 rework: wekan `semver-coerced`, golang no-op rule deleted, 46-PR ledger re-baseline + tag-correspondence audit | M | 2 | [] | rides the landed HEAD `deb2270cf` (C01+C02 done — its byte-identity baseline); no open chunk precedes it, hence wave 2 only because the owner ruling and the test re-pins post-date wave 1 |

## Wave order
1. `agent-test` (test-writing stage, whole plan, before any dev): re-pin `forgejo-move-config.sh` m5 (11→34 rules, 13→12 legs), `services-values-pins.sh` v3 (11→34), rework `chart-yaml-legs.sh` k1–k6 per C01 "Tests", add the appset g5 leg to `chart-pin-extraction-guard.sh` per C02 "Tests" (suites are designed-RED between this session and the chunk commits — the documented posture).
2. C01, then C02 (wave 1, independent chunks — separate dev sessions, coordinator commits each). Final whole-plan review re-runs every command above.
3. **test-wave-2 (D33 re-pins, before any C03 dev):** `agent-test` re-pins m5/v3/k2 counts 34→33, k11 census 20/2/1→19/2/1 + `NOTES_KEYS` gains `versioning` + exactly-one-versioning sub-leg, k14 gains the wekan `versioning == "semver-coerced"` pin, k15 message 20/2/1→19/2/1 (exact leg list in chunks/C03.md "Tests"; designed-RED between this commit and the C03 commit — same documented posture, cf-96/D26 precedent).
4. C03 dev (T1 wekan edit → T2 golang deletion → T3 audit into chunks/C03.md "Audit results"), then C03 chunk review (re-runs everything incl. the C03 MCP legs and recounts the 46-row audit). The final whole-plan review re-runs all Commands and, if the audit moved any row, the coordinator re-prints the plan-file ledger from the signed audit table.

## What lands (specs in `chunks/C01.md`, `chunks/C02.md`)
- 23 packageRules appended at the END of `packageRules`: 4 helm `sourceUrl` (wekan compare-links-only, external-dns, seaweedfs, reloader) + 15 docker/golang-version `sourceUrl` + 1 npm `sourceUrl` (`@openchamber/web` — registry has no repository field, D22) + 2 `changelogUrl` links (`custom.grafana-dashboards` templated dashboard page; Loki docs release-notes page, link-only, D21) + 1 digest hygiene `fetchChangeLogs: "off"`.
- customManager #9 ("Override changelog/source URL") deleted — provably inert in 44.181.5 (the regex manager's `validMatchFields` whitelist silently drops the `sourceUrl` capture; RESEARCH Q2).
- Annotation sites retired: `services/home/prod/Chart.yaml:42,47` (`# changelog:` ×2), `charts/mariadb-operator/Chart.yaml:12` (`# sourceUrl:`), and the now-stale prose at `charts/base/Chart.yaml:13-19` reworded to name packageRules as the new override mechanism.
- Three appset files comment-reordered (C02) so the baseChartVersion manager sees them; the first nightly after merge opens **up to 3 new base-chart bump PRs** (dev 1.0.201, gpu 1.0.198, gpu-ai 1.0.198 → latest; NOT automerged — the base automerge family's `chart/base` matchFileNames does not cover these files).
- Counts move: `packageRules` 11→34, `customManagers` 13→12 (pair-whole law: the count re-pins in `tests/renovate/*` by agent-test ride the same wave). **C03 amendment (D33-2A): the golang rule is deleted as a provable no-op → final `packageRules` is 33 (wave-2 test re-pins), and the wekan rule alone gains `"versioning": "semver-coerced"` (D33-1A — no other rule).** **D35 stamp (ruled pair, landed): the config carries exactly two `versioning`-bearing notes rules — {wekan, seaweedfs}, both `semver-coerced`** (audit confirmed seaweedfs wekan-class: helm 0/6 → coerced 6/6; owner ruled LAND; counts stay 33/12, census 19/2/1).**
- No top-level keys added: `fetchChangeLogs` already defaults to `pr` (D07); adding it would break the 13-key top-level keyset `forgejo-move-config.sh` m5 pins.

## Acceptance criteria (review-runnable)
1. All 8 `tests/renovate/*` suites + both `helm lint` smokes pass (after C01+C02; the designed-red window is only between the test session and the chunk commits).
2. `validate_config` + `lint_config` report clean on the final `renovate.json` (44.181.5 schema).
3. `resolve_config_diff` before/after shows exactly the intended surface (+23 rules, −1 manager, no other delta).
4. `test_package_rules` proves, for each of the 20 `sourceUrl` rules and the 2 `changelogUrl` rules, a match with the expected emitted value for a representative dep of the family.
5. The 45-PR ledger below accounts every no-notes PR exactly once as FIXED(22) / LINKED(5) / CARRY-OVER(18); the carry-over list is the AD-167 hand-off. *(Dec-3 scope — SUPERSEDED for measurement by AC9: the Dec-6 re-baseline counts 46 NO-RN rows; the Dec-3 ledger stays as the historical record. The STATE `explore_rework` phrase "AC7 recount becomes 46" refers to this recount — it rides AC9.)*
6. C02: the baseChartVersion manager extracts 11/11 appsets with the correct triples (pins unchanged 1.0.201/1.0.198/1.0.198); the diffs are comment-moves only; the ≤3-new-PRs blast radius is stated in the final summary for the owner.
7. C03 diff purity: vs `deb2270cf` the `renovate.json` delta is EXACTLY the wekan-rule change (one `versioning` key + reworded description) and the golang-rule deletion; the other 32 rules, the 12 customManager legs and the 13 top-level keys are byte-identical (`resolve_config_diff` = −1 rule / 1 changed rule / `fieldsChanged 0`).
8. C03 config shape: `packageRules` == 33 and `customManagers` == 12; the wekan rule (`matchPackageNames:["wekan"]`, `matchFileNames:["services/home/prod/**"]`) carries `"versioning": "semver-coerced"`; NO rule names `golang`; k11 census 19 `sourceUrl` / 2 `changelogUrl` / 1 digest-off; the ruled `versioning` pair is exactly {wekan, seaweedfs}, both `semver-coerced` (D33-1A extended by the D35 owner ruling — the landed config carries exactly these two; enforced by k11's pair sub-leg + the k14 wekan/seaweedfs pins).
9. Every one of the 46 Dec-5 NO-RN rows (EXPLORE.md §4 rework table) is classified EXACTLY once — FIXED-EMBEDDED / FIXED-COMPARE / LINKED / CARRY-OVER — with evidence, in both `chunks/C03.md` "Audit results" and the plan-file Dec-6 re-baseline below; the corrected AD-167 carry-over list is the final CARRY-OVER set.
10. All 8 `tests/renovate/*` suites green after C03 (C03-aware k11/k14/k15 + the 34→33 re-pins), 2 helm lints still pass.

## The 45-PR ledger (Dec-3 HISTORICAL RECORD — kept as landed per D33; the Dec-6 re-baseline below supersedes it from C03 onward. EXPLORE.md §4 is the authoritative inventory; classes per RESEARCH + this run's live tag-alignment probes. Round-2 counts (D25): 45 = 22 FIXED + 5 LINKED + 18 CARRY-OVER; the 108-row table's one blank-marked row, PR 31, is RESOLVED — no rule needed, see the npm note below)
**FIXED in place by a new rule (22 PRs)** — nightly re-render grows a `### Release Notes` section, no rebase needed:
95 external-dns · 61 seaweedfs · 17 reloader · 87 wekan (compare-links-only, D10) · 117+29 postgres-meta · 73 realtime · 71 gotrue (→supabase/auth) · 72 supabase/postgres · 74+75 toolhive(+crds) (→stacklok/toolhive) · 22 neo4j (tags-only → compare links) · 97 crawl4ai · 39 actual-server · 38 erpnext image · 42 postiz · 23 privatebin · 21 playwright-mcp · 41 kubernetes-mcp-server · 118 audiobookrequest · 5 golang · **30 @openchamber/web (→openchamber/openchamber, rule 23 — root cause fixed: registry carries no repository field, D22)**.
**LINKED, no fetchable notes exist (5 PRs)** — gain a `[changelog]` link, notes impossible: 79, 120, 121, 122 (Grafana dashboards, rule 20) · **58 loki (rule 22 → `https://grafana.com/docs/loki/latest/release-notes/`, probed 200; no GitHub tag line for the chart 7.x anywhere, D21)**.
**CARRY-OVER for AD-167 (18 PRs)** — structurally or alignment-wise unfixable by packageRules in 44.181.5:
- digest/commit pins (notes impossible, versions equal early-return): 1, 2, 3, 106
- tag-vs-version misalignment (probed; GitHub has no tag/release line matching the image/chart version): 131 llama-swap (tags are `v278`, image tag `unified-vulkan-278`), 24 python + 129 minuspod + 35 docker-dind + 91 Node-major (version strings carry `-slim-bookworm`/`-cpu`/`-dind`/`-bookworm-slim` suffixes), 78 tika (no `3.4.0.0` tag at all), 128 mariadb (sparse mirror, `server-*` tags), 18 seaweedfs-csi-driver (no `0.2.4x` GitHub release/tag found), 15 erpnext chart (`8.0.x` line vs frappe `v16.x` releases; frappe/helm tags stop at 1.0.x)
- no usable upstream source: 80 ubuntu, 125 dotnet monorepo, 70 ilias, 8 magiccodingman/vllm-radiance (repo has no aligned tags), 81 stilldeadcode/radiance (repo 404)
**FIXED+LINKED+CARRY-OVER = 22+5+18 = 45** — every NO-RN PR accounted exactly once. PR 31 @opencode/cli (the blank-marked row, counted RN by EXPLORE's headline) is RESOLVED with no action: registry carries `repository: anomalyco/opencode` and tags `v2.4.3`/`v2.1.4` exist, so the npm auto-derivation already feeds it; review re-checks its body as the closer (D22).

## The 46-PR ledger, Dec-6 re-baseline (D33-3A; inventory = EXPLORE.md §4 rework table: 110 renovate PRs, 64 RN, 46 NO-RN). Classes amended per RESEARCH Round 2 / D32: **zero tag correspondence ⇒ NO section at all** (the "compare-links-only fallback" does not exist), and a rule duplicating the datasource's own `sourceUrl` is a NO-OP. Row classes: **FIXED-EMBEDDED** = ≥2 in-range refs resolve under the dep's REAL versioning AND ≥1 in-range version matches a GitHub release (`tag===version` or `'v'+version`) or a CHANGELOG heading ⇒ notes text lands; **FIXED-COMPARE** = refs resolve, no notes match ⇒ compare-links-only section; **LINKED** = curated `[changelog]` link only (notes impossible by construction); **CARRY-OVER** = no section under this config — AD-167 hand-off. Classes below are planning-time expectations (probes cited); **T3 must confirm every row through the compiled 44.181.5 versioning rig** and the coordinator re-prints this table if the audit moves anything (AC9).
Delta vs Dec-3: PRs 30/31 GONE (closed — the FIXED @openchamber/web row and the resolved watch row drop out); PR 131 GONE (superseded by #146); NEW NO-RN rows 69, 146, 147. D10-class expectation amendments: wekan stays FIXED **only because of** the T1 `semver-coerced` edit (pre-D33 the rule was a no-op); golang, neo4j, external-dns, seaweedfs, reloader move FIXED→CARRY-OVER (zero correspondence — the `go*` / `-community` / `external-dns-helm-chart-*` / `chart-v*` tag forms and the 2-segment seaweedfs line do not resolve under the real versioning; seaweedfs is the one WEKAN-CLASS candidate, see below). **D35 stamp:** the audit confirmed seaweedfs as that candidate and the owner ruled the one-key amendment LANDED — PR 61 is back inside FIXED as FIXED-COMPARE, so the final D10-class demotion set is golang, neo4j, external-dns, reloader.

| PR | Dependency (from→to) | Class | Expected section | Evidence / audit status |
|---|---|---|---|---|
| 87 | wekan 12.99.0→13.44.0 | FIXED | COMPARE | T1 `semver-coerced`: R2 compiled run 0/29 helm → 38/38 coerced; CHANGELOG headings 2-seg ⇒ no embedded text (D33-1A) |
| 117 | supabase/postgres-meta v0.100.0→v1.1.0 | FIXED | EMBEDDED | v-prefix exact tag matches; T3: endpoint tag v1.1.0 + releases in range |
| 29 | supabase/postgres-meta v0.100.0→v0.100.1 | FIXED | EMBEDDED | same upstream; T3 endpoint check |
| 73 | supabase/realtime v2.147.3→v2.186.0 | FIXED | EMBEDDED | D12 probed v2.180.3; T3 endpoint v2.186.0 |
| 71 | supabase/gotrue v2.197.0→v2.199.0 | FIXED | EMBEDDED | →supabase/auth, D12 probed v2.199.0; T3 confirms |
| 72 | supabase/postgres 17.11.0.007→17.12.0.006 | FIXED | EMBEDDED | D12 probed 17.12.0.005; T3 endpoint .006 |
| 74 | toolhive-operator 0.56.0→0.76.0 | FIXED | EMBEDDED | →stacklok/toolhive, D12 probed v0.70.1; T3 endpoint v0.76.0 |
| 75 | toolhive-operator-crds 0.56.0→0.76.0 | FIXED | EMBEDDED | same upstream as 74; T3 confirms |
| 97 | unclecode/crawl4ai 0.9.5→0.9.6 | FIXED | EMBEDDED | D12 probed v0.9.6; T3 confirms |
| 39 | actual-server 26.10.0→26.12.0 | FIXED | EMBEDDED | →actualbudget/actual, D12 probed v26.11.0; T3 endpoint v26.12.0 |
| 38 | frappe/erpnext v16.52.1→v16.62.0 | FIXED | EMBEDDED | D12 probed v16.61.0; T3 endpoint v16.62.0 |
| 42 | postiz v2.25.3→v2.26.1 | FIXED | EMBEDDED | D12 probed v2.26.0; T3 endpoint v2.26.1 |
| 23 | privatebin/nginx-fpm-alpine 2.1.0→2.1.1 | FIXED | EMBEDDED | D12 probed 2.1.1; T3 confirms (cheap registry list) |
| 21 | playwright/mcp v0.0.83→v0.0.86 | FIXED | EMBEDDED | D12 probed v0.0.86; T3 confirms |
| 41 | kubernetes-mcp-server v0.0.69→v0.1.3 | FIXED | EMBEDDED | D12 probed v0.1.3; T3 confirms |
| 118 | audiobookrequest 2.0.1→2.0.3 | FIXED | EMBEDDED | D12 probed v2.0.3; T3 confirms |
| 79, 120, 121, 122 | Grafana dashboards | LINKED | link-only `[changelog]` | rule 20 templated dashboard-page URL (C01 signed; D07/D21 class) |
| 58 | loki chart 7.5.0→7.7.0 | LINKED | link-only `[changelog]` | rule 22 → grafana.com release-notes page (D21: no repo carries the 7.x line) |
| 1, 2, 3, 106 | digest/commit pins | CARRY-OVER | none | structurally note-less (`current==new` early return; rule 21 hygiene) |
| 24, 129, 35, 91 | python `-slim-bookworm` / minuspod `-cpu` / dind `-dind` / node `-bookworm-slim` | CARRY-OVER | none | suffix tag lines, Dec-3 probes stand (OQ2 class) |
| 78 | apache/tika 2.9.2.1-full→3.4.0.0-full | CARRY-OVER | none | no `3.4.0.0` tag line (Dec-3 probe) |
| 128 | mariadb 13.0.2→13.1.2 | CARRY-OVER | none | sparse mirror, `server-*` tags (Dec-3 probe) |
| 18 | seaweedfs-csi-driver 0.2.42→0.2.48 | CARRY-OVER | none | no `0.2.4x` tag/release (Dec-3 probe; T3 spot-recheck) |
| 15 | erpnext chart 8.0.89→8.0.95 | CARRY-OVER | none | no `8.0.x` line anywhere (Dec-3 probe; coerce cannot conjure absent tags) |
| 80, 125, 70, 8, 81 | ubuntu / dotnet / ilias / vllm-radiance / radiance | CARRY-OVER | none | no usable upstream source (Dec-3 probes; 81 repo 404) |
| 146 | llama-swap unified-vulkan-266→279 | CARRY-OVER | none | PR-131 class (tags `v<N>` vs `unified-vulkan-<N>`); idx-8 rule enables updates only — correspondence stays zero |
| 69 | n8n 2.45.3→2.50.7 | CARRY-OVER | none (expected) | NEW: was RN Dec-3, FLIPPED NO on re-render (Gotcha 2 — notes not sticky); no rule; T3 classifies the correspondence shape for AD-167 |
| 147 | ownyourio/traefik-mqtt-allowlist 0.0.12→26.12.1 | CARRY-OVER | none | own image, calendar major; no upstream GitHub release line |
| 22 | neo4j 5.26.32→5.26.34-community | CARRY-OVER | none | audit-demoted (exp.): `-community` suffix never equals the engine repo's bare tags; rule's redirect cannot bridge it; T3 confirms |
| 95 | external-dns 1.23.0→1.24.0 | CARRY-OVER | none | audit-demoted (exp.): chart-line tags only `external-dns-helm-chart-<version>` (planning ls-remote); prefix breaks every versioning incl. coerce |
| 61 | seaweedfs 4.50.0→4.56.0 | FIXED | COMPARE | **D35 stamp (ruled + landed, commits 052f3cf7b/770878343):** tags `4.50…4.56` 2-seg vs 3-seg chart versions → helm 0/6 pairs; ruled `semver-coerced` resolves **6/6 (7 refs)** and the rule is the effective fetch path (index `sources` 0/111); no notes match (release `4.56` ≠ `4.56.0`, no CHANGELOG.md) ⇒ compare-links-only. History: printed CARRY-OVER + WEKAN-CLASS CANDIDATE at D34 (planning ls-remote) — owner ruled LAND, row re-classified in place |
| 17 | reloader 2.2.18→2.2.21 | CARRY-OVER | none | audit-demoted (exp.): chart tags `chart-v<version>` only (planning ls-remote); prefix breaks every versioning incl. coerce |
| 5 | golang 1.27.3→1.27.4 | CARRY-OVER | none | rule DELETED (D33-2A, no-op); datasource supplies sourceUrl; tags `go<version>` parse under nothing |

**Totals (D35 FINAL):** FIXED 17 + LINKED 5 + CARRY-OVER 24 = 46 — every Dec-5 NO-RN row accounted exactly once. (Audit signed 16/5/25 at D34; D35's seaweedfs amendment moved PR 61 CARRY-OVER→FIXED-COMPARE — DECISIONS D35, commits 052f3cf7b/770878343.)
**Corrected AD-167 carry-over list (24 rows, D35-final):** 1, 2, 3, 106 · 24, 35, 91, 129 · 78, 128, 18, 15 · 80, 125, 70, 8, 81 · 146, 69, 147 · 22, 95, 17, 5. (61 seaweedfs dropped from this list per D35 — now FIXED-COMPARE.)
**Audit-method note (D10-class amendment):** a tag merely EXISTING (the Dec-3 D12 probe standard) is not correspondence — resolution runs through `findTagOfRelease`/`getExactReleaseMatch` under the dep's real versioning; docker-versioning deps tolerate the `v` prefix, helm does not; docker version strings carrying a suffix (`-community`) or prefixed tag forms (`go*`, `chart-v*`, `external-dns-helm-chart-*`) match nothing. Full rig: RESEARCH R2 Q2b/Q2c + chunks/C03.md T3.

## Risks / assumptions
- Per-dep outcome (embedded notes vs compare links only) depends on tag fit; every entry was probed live this planning run (github web/API, evidence in chunks/C01.md notes). The mechanism itself is research-verified; wrong guesses cost only compare-links, never breakage, and D09's nightly body refresh is self-correcting.
- First post-merge nightly pays a cold changelog sweep (~300–650 GitHub calls) — comfortable against the donor token's 5000/h (RESEARCH Q5). No knob changes needed there.
- PR body inflation keeps its 1,000,000-char Forgejo ceiling (no `fetchChangeLogLimit` exists); accepted, 353 KB precedent.
- Renovate 45.x (open PR #124) is unverified against this config; the bump PR's own body + a re-run of `validate_config`/`lint_config` govern then.
- C02 makes three previously-blind appsets live: expect ≤3 new base-chart PRs on the first nightly (review signs the list; owner reviews them like any base bump).
- C03 wekan `semver-coerced` (owner-ruled D33-1A): versioning also governs update resolution; the accepted risk is bounded because wekan's chart versions are clean 3-segment semver (ranking identical under helm and coerced — T1's sorting leg proves it on the real index) and the rule is file-scoped to `services/home/prod/**`. Expected gain is a compare-links-only section, not embedded notes (2-segment upstream changelog — D33 spec'd, do not expect more).

## Open questions — ALL RESOLVED by the 2026-12-03 batched question round
- OQ1 supabase shape — **RESOLVED (user confirmed best guess): split per standalone repo** (rules 5–8; gotrue → canonical supabase/auth).
- OQ2 suffix/misaligned families — **RESOLVED (user confirmed): carry over** (no rule-anywhere; they are the ledger's misalignment class).
- OQ3 loki — **RESOLVED WITH DEVIATION (user: "look outside GitHub") → decided (D21, probes in DECISIONS)**: no GitHub chart repo carries the 7.x line (`loki-7.5.0`/`loki-7.7.0` trees 404 on grafana/helm-charts AND grafana/community-charts, no `loki-*` releases there); 44.181.5 fetch is platform-bound so grafana.com cannot supply notes → **changelogUrl link-only rule 22** (`https://grafana.com/docs/loki/latest/release-notes/`, probed 200). PR 58: CARRY-OVER → LINKED.
- OQ4 wekan — **RESOLVED (user confirmed): keep rule scoped to `services/home/prod/**`**, compare-links-only accepted (D10).
- OQ5 top-level `fetchChangeLogs` — **RESOLVED (user confirmed): skip** (default `pr`; m5 13-key keyset intact).
- OQ6 digest hygiene rule — **RESOLVED (user confirmed): include** (rule 21).
- OQ7 Grafana dashboard link target — **RESOLVED (user confirmed): dashboard page URL** (`/changelog` and `/versions` 404'd live).
- OQ8 retire manager #9 + annotations — **RESOLVED (user confirmed): yes** (rules/tests rework in-wave per plan).
- OQ9 appset adjacency bug — **RESOLVED WITH DEVIATION (user): FIX IN THIS TICKET** → chunk C02 (S, wave 1, independent); move verified 8/11→11/11 through the manager's own regex (D23).
- OQ10 timing vs Renovate 45.x — **RESOLVED (user confirmed): land on 44.181.5 now**, re-validate after any bump.
- OQ11 npm PRs 30/31 — **RESOLVED WITH DEVIATION (user: probe + rule now) → decided (D22, probes in DECISIONS)**: `@openchamber/web` registry metadata has NO `repository` field (NO-RN root cause) and upstream `openchamber/openchamber` carries releases `v2.8.1`/`v2.5.1` → **sourceUrl rule 23**, PR 30 CARRY-OVER → FIXED. `@opencode/cli`: registry carries `repository: anomalyco/opencode` + aligned tags `v2.4.3`/`v2.1.4` → npm auto-derivation already feeds it, **no rule needed**; PR 31 watch row closed (review re-checks body).
- OQ12 acceptance split (pre-merge MCP evidence vs post-merge nightly) — **RESOLVED (user confirmed): accept**.
