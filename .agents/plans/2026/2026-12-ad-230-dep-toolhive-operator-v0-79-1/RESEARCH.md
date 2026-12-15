# RESEARCH — AD-230: toolhive-operator Docker tag → v0.79.1 (Renovate PR #74)

Research agent hand-back, 2026-12-14. Card: WeKan AI-Dev AD-230 (E3NP2ubC2TzEvcCSJ).
PR: https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/74 (branch
`renovate/toolhive-operator-0.x`, CuratedForest/SpencersLab on git.spencerslab.com).

**Headline finding (changes the shape of this ticket):** the bump this PR proposes is
**already on `main`** — cf-251 (#260, merged ~2026-12-11) moved both toolhive deps
0.56.0 → 0.79.1 by owner ruling, and Renovate **auto-closed PR #74 on 2026-12-13**.
There is nothing left to merge from PR #74; this research is informational and feeds
a findings comment on the closed PR (coord-owned per the standing policy) plus a
forward-looking note for the NEXT Renovate cycle (upstream is now at v0.80.0).

---

## 1. Every pin for toolhive-operator in this repo (grep-verified)

| Surface | Location | State |
|---|---|---|
| Chart dependency pins | `charts/hivetools/Chart.yaml:11-16` — `toolhive-operator-crds` and `toolhive-operator`, both `version: 0.79.1`, `repository: oci://ghcr.io/stacklok/toolhive` | **Already 0.79.1** (landed via 9887086f7, cf-251 #260) |
| Chart lock | `charts/hivetools/Chart.lock` — both deps 0.79.1, lock digest matches | In sync with Chart.yaml |
| Chart floor comment | `charts/hivetools/Chart.yaml:7-10` — floor 0.63.0 is load-bearing (ToolHive #6684 tool-filter fix; filtered forgejo tiers depend on it) | 0.79.1 ≥ 0.63.0 ✓ |
| Renovate rule | `renovate.json:425-435` — packageRule `matchDatasources:["docker"]`, `matchPackageNames:["toolhive-operator","toolhive-operator-crds"]`, `sourceUrl: https://github.com/stacklok/toolhive` | **Already exists** (entered via 4afd0c037, cf-166 #279, merged 2026-12-14 14:31 UTC — AFTER PR #74's last body update and its 2026-12-13 autoclose) |
| Chart values | `charts/hivetools/values.yaml:80-92` — `toolhive-operator-crds.enabled: true`, `toolhive-operator.enabled: true` + argocd sync-wave + rbac scope; no version strings here | version-free (versions live in Chart.yaml deps) |
| Dockerfile pins | none — `containers/` has no toolhive directory (grep clean) | n/a |
| Version-pinned tests | `tests/services/forgejo-mcp.sh:1061-1073` (t10) asserts both deps pinned exact `>= floor_s` (0.63.0) and Chart.lock matches; `tests/services/forgejo-build-charts.sh:1671-1672` uses `0.56.0` only as **fixture data** for the build-charts smoke, not a pin | t10 green at 0.79.1 |
| CRD/apiVersion usage | `charts/hivetools/templates/*` all use `toolhive.stacklok.dev/v1beta1` | cf-251 C02 ruling kept v1beta1 served+storage at 0.79.1 — no template change needed |

**CURRENT repo pin: 0.79.1** (both deps, Chart.yaml + Chart.lock, chart release 2026.12.4).
The PR's target v0.79.1 **equals the current pin** — that is why Renovate autoclosed it.
PR #74's Updates table read `toolhive-operator | minor | 0.56.0 → 0.79.1` (the pin cf-251
later moved by hand). No `renovate.json` versioning rule touches these deps; the only
rule is the sourceUrl one above.

## 2. PR #74 facts (readonly-forgejo reads)

- Title: "Update toolhive-operator Docker tag to v0.79.1 - **autoclosed**"; state `closed`,
  closed_at 2026-12-13T06:35:07Z; created 2026-11-19 (title/Updates table reflect a later
  update — v0.79.0/0.79.1 were only published 2026-12-11).
- Body: Updates table (0.56.0 → 0.79.1), a "⚠️ Some dependencies could not be looked up"
  warning pointing at Dependency Dashboard issue #92, **no Release Notes section**.
- `<!--renovate-debug:-->` footer decodes to createdInVer **44.181.5**, updatedInVer
  **45.28.5** (the prod running version), labels `["dependencies"]`, targetBranch `main`.
- Files changed (at its head sha 66586f41): `charts/hivetools/Chart.lock` (3+/3-) and
  `charts/hivetools/Chart.yaml` (1+/1-) — the two dep pins only.
- Sole comment (2026-11-20): Renovate "Edited/Blocked Notification" — will not auto-rebase.
- Why no Release Notes: the sourceUrl rule entered renovate.json on 2026-12-14 (cf-166
  #279) — one day AFTER the PR autoclosed. The note-less body is a timing artifact, not a
  fetcher failure. (See §4 for the one unverified caveat.)

## 3. Upstream identity + release/changelog situation (verified)

- **Upstream repo: `github.com/stacklok/toolhive`** (org is `stacklok`, NOT
  stacklightinc — verified live). Public, active, bot-published releases
  (`toolhive-release-app[bot]`).
- **No root `CHANGELOG.md`** — `GET api.github.com/repos/stacklok/toolhive/contents/CHANGELOG.md`
  → **404** (verified). The **GitHub release notes ARE the changelog**: rich, structured
  bodies with What's Changed / Breaking Changes / migration guides / full commit log.
  Renovate's github sourceUrl fetcher reads exactly that — viable source: **yes**.
- **Tag family vs version string:** release tags are `v0.79.1`-style (`v` + semver); the
  dep version is bare `0.79.1`. Renovate's 45.28.5 matcher paths hit on two of four:
  `tag.endsWith(version)` and `r.tag === 'v'+version` — **families MATCH** (the AD-214
  counterexample pattern: sourceUrl alone should embed notes, no extractVersion bridge,
  no AD-207-style structural mismatch).
- Image/chart artifacts: OCI helm charts at `oci://ghcr.io/stacklok/toolhive`
  (Chart.lock-verified); release assets carry `toolhive-<ver>.tar.gz` chart bundles,
  cosign/sigstore + SBOM. Source-URL label question moot — the renovate.json rule
  overrides sourceUrl explicitly ("stacklok is the live org (containers/toolhive is a
  404)" per the rule's own description).
- **Newer release exists:** v0.80.0 published 2026-12-14T18:16Z (after this PR closed and
  cf-251's pin). The next Renovate cycle will propose 0.79.1 → 0.80.0; that PR will be
  the first with the sourceUrl rule in place — the empirical test of §4's caveat.

## 4. Round-1 answer: changelog source config

- **Is a viable external changelog source available?** YES — github.com/stacklok/toolhive
  GitHub Releases (no CHANGELOG.md, but the release bodies are the changelog and are what
  the github fetcher embeds).
- **Is a sourceUrl/changelogUrl packageRule warranted?** It **already exists** —
  `renovate.json:425-435` carries `sourceUrl: https://github.com/stacklok/toolhive` for
  both package names (cf-166 #279, 2026-12-14). The standing add-without-asking policy is
  **already satisfied**; no new rule, no `changelogUrl` (redundant second link per the
  AD-214 precedent), no top-level `fetchChangeLogs` (default `pr` already on).
- **Validated-shape sketch:** the existing rule's shape is exactly the shipped pattern —
  `{description, matchDatasources:["docker"], matchPackageNames:["toolhive-operator",
  "toolhive-operator-crds"], sourceUrl:"https://github.com/stacklok/toolhive"}`.
  **Unverified caveat (open question, do not act on it speculatively):** the rule is
  scoped `matchDatasources:["docker"]` while the deps are OCI *helm-chart* dependencies;
  whether Renovate files these under the docker datasource (the PR title says "Docker tag",
  which suggests it does) — or whether a helm-datasource dep escapes a docker-scoped rule —
  was not tested. Empirical answer arrives with the next Renovate PR for this dep: if its
  body embeds the release notes, the rule fires; if not, the rule's matchDatasources (or
  depName shape) needs a follow-up. global-renovate `test_package_rules` against an OCI
  chart dep is the offline check for the dev leg if it matters.

## 5. Round-2 answer: version change analysis 0.56.0 → 0.79.1

Range: 23 minor releases (0.56 → 0.79). The two releases adjacent to the target carry the
material risk content (release bodies read live via api.github.com):

- **v0.79.0 (2026-12-11) — the heavy one.** Seven documented breaking changes:
  1. SPIFFE/token-exchange actor binding (strict `actor_token.sub`, `spiffe:` client-ID
     rejection) — **not used by this repo** (credential-free posture, cf-156 ruling).
  2. Per-workload Redis session keys (sessions reset once on upgrade) — only if a
     workload uses Redis session storage; none configured in-repo (unverified at config
     level — flagged below).
  3. **Egress proxy refuses private destinations under allow-any-host profiles** —
     RELEVANT RISK: any MCPServer whose pod egress relies on `insecure_allow_all` /
     built-in `network` profile / wildcard `allow_host` now gets 403 to loopback,
     link-local (IMDS), cloud metadata and bridge subnets. The fleet's postgres/wekan/
     grafana/HA MCP servers reach in-cluster DBs/services — whether any run an
     allow-any-host profile was NOT verified in this research (operator-side config);
     cf-251's AC9 post-sync fleet smoke (every MCPServer Ready + tiers answering) is the
     designed catch for this and any other post-upgrade breakage.
  4. `thv skill install` source checks — no skill installs in this repo's usage. n/a.
  5. Remote MCP OAuth PRM validation — no remote-MCP OAuth clients configured. n/a.
  6. OBO audit event reshape — no OBO audit consumers. n/a.
  7. **Operator ownership/RBAC narrowing** — RELEVANT RISK: the operator now refuses to
     adopt/modify unowned child objects (`ResourceNotOwned` → `Phase=Failed`) and the
     proxy-runner Role is narrowed. If GitOps/ArgoCD ever prunes or rewrites the
     operator-managed StatefulSets/Services (`mcp-<name>`, `-headless`), resources go
     Failed. ArgoCD manages the MCPServer CRs, the operator manages children — the
     interaction is exactly what the AC9 smoke reads. Also: do not reuse the
     proxy-runner ServiceAccounts elsewhere (none do in-repo).
  - **Security content:** multiple private-advisory hardening fixes (multi-upstream
    callback RFC 9207 `iss` binding, remote-MCP OAuth iss validation, JWS header cap,
    device-flow rate limits, session-like query-param rejection) and `golang.org/x/net`
    → v0.64.0 (GO-2026-7051 / GO-2026-7052). The bump carries real security upside.
- **v0.79.1 (2026-12-11) — patch.** Sigstore Rekor v2 signing (fixes the failed v0.79.0
  release) + CIMD discovery groundwork. Its one "breaking change" — Rekor v2 verification
  requiring Cosign ≥ v3.0.5 — affects **signature verification only**; this repo does not
  verify cosign signatures anywhere (no sigstore policy-controller/Kyverno admission in
  ArgoCD path), so **no impact here**.
- Also relevant (already recorded in cf-251's PR friction): ToolHive hardening surfaces
  `audit`, `authzConfig` (Cedar), `rateLimiting` are **unused at 0.79.1** — future
  hardening candidates, not risks of this bump.
- **CRD/API:** cf-251 C02 ruling kept `v1beta1` served+storage at 0.79.1; all repo
  templates use `toolhive.stacklok.dev/v1beta1` — no template changes required. The
  floor-0.63.0 #6684 tool-filter fix is satisfied (0.79.1 ≫ 0.63.0), which is the reason
  the filtered forgejo tiers were the driver.

**How this repo deploys the dep:** OCI helm-chart subchart deps of `charts/hivetools`
(operator + CRDs), consumed by the dev/infra hivetools Applications via ArgoCD; the
operator runs the whole MCP fleet (forgejo tiers included). No Dockerfile pins, no
binary harvests, no vendored schemas — the pin surface is Chart.yaml/Chart.lock only,
both already at 0.79.1 and mutually in sync (t10 green).

## 6. Recommendation

**NO ACTION on PR #74 — it is closed and its change already landed on `main`** (cf-251,
owner ruling: fleet-side #6684 fix instead of the `protocol: legacy` client workaround).
For the record:

- The 0.56.0 → 0.79.1 jump itself: **needs-review-class in principle** (seven breaking
  changes, security-heavy), but the review already happened in cf-251 (owner ruling +
  AC9 post-sync fleet smoke as the Deployment-stage receipt covering ResourceNotOwned /
  egress-profile / session-reset fallout). Retroactively: **safe to merge, already
  merged** — do not reopen, do not re-bump.
- **Forward look:** upstream is at **v0.80.0** (2026-12-14); the next Renovate PR on this
  dep will carry the first chance to confirm the sourceUrl rule embeds release notes
  (§4 caveat). If a future 0.80.x bump lands, re-run this two-round shape against its
  release body before merging.
- Findings comment on PR #74 (closed) is coord's call per the skill's delivery shape —
  research deliverable is this file; posting was not performed here (write scope).

## 7. Sources

- Repo: `charts/hivetools/Chart.yaml:7-16`, `charts/hivetools/Chart.lock`,
  `charts/hivetools/values.yaml:80-92`, `renovate.json:425-435`,
  `tests/services/forgejo-mcp.sh:1055-1073`, `tests/services/forgejo-build-charts.sh:1671`,
  git: `git log -S 'stacklok/toolhive' -- renovate.json` → 4afd0c037 (cf-166 #279,
  2026-12-14 14:31 UTC); `git log -S '0.79.1' -- charts/hivetools/Chart.yaml` →
  9887086f7 (cf-251 #260).
- Forge (readonly-forgejo MCP): PR #74 `get_pull_request_by_index` (state/autoclose/
  debug footer/Updates table), `list_pull_request_files` (Chart.yaml + Chart.lock),
  `list_issue_comments` (single rebase-block notification).
- GitHub (webfetch, api.github.com): `repos/stacklok/toolhive/releases?per_page=10` —
  v0.80.0 / v0.79.1 / v0.79.0 / v0.78.1 / v0.78.0 release bodies read in full;
  `contents/CHANGELOG.md` → 404 (no root changelog).
- Prior art: `skills/dependency-management` (AD-207 structural-mismatch class, AD-214
  matching-family ⇒ embedded-notes-with-sourceUrl-alone, cf-166 mechanics),
  cf-251 PR bodies in `.agents/plans/2026/2026-12-feat-cf-251-feat-pr-support/`
  (C02 0.56.0→0.79.1 ruling, AC9 smoke, hardening-unused friction).

## 8. Open questions (recorded, not asked — coord/human decide)

1. Does the docker-scoped sourceUrl rule (renovate.json:426 `matchDatasources:["docker"]`)
   actually fire for these OCI helm-chart deps? Untested; empirical answer = the next
   Renovate PR for this dep (offline check: global-renovate `test_package_rules`).
2. Egress-private-destinations (v0.79.0 breaking #3): do any fleet MCPServers run an
   allow-any-host network profile that reaches private addresses? Not verified in this
   research; cf-251 AC9 smoke is the designed catch — confirm its receipt covered the
   post-0.79.1 fleet.
3. PR #74 is closed: should coord still post the findings comment on the closed PR (the
   skill's delivery shape says PR comment; the PR being closed may argue for the card
   comment instead)? Coord's call.