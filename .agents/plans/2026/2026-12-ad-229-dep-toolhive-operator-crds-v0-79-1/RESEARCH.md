# RESEARCH — AD-229: toolhive-operator-crds v0.79.1 (PR #75)

Research run 2026-12-15, agent-research (board card AD-229, WeKan dWNZLDRepaP2sZYFA).
Scope: Round 1 changelog-source investigation + Round 2 version-change analysis for
Renovate PR #75 (`renovate/toolhive-operator-crds-0.x`, 0.56.0 → 0.79.1).

## TL;DR

1. **PR #75 is closed (auto-closed), unmerged, and stale**: main already carries 0.79.1
   (landed via AD-251 C02, commit c39254002, merged 2026-12-12). The renovate branch was
   recycled to 0.80.0; open successors are PRs #302/#303.
2. **Round 1 — the changelog source exists and the rule is present, but the shipped
   renovate.json rule is MIS-SHAPED and provably never fires** (bare chart names vs the
   full OCI packageName `matchPackageNames` actually matches). The corrected, validated
   rule shape is below — the run adds it per the standing policy, no question needed.
3. **Round 2 — the 0.56.0 → 0.79.1 span is SAFE for this fleet** (already merged): every
   breaking change and every security advisory in the 28 releases touches subsystems this
   repo does not run (SPIFFE/Cedar, embedded auth server, vMCP code mode, MCPRemoteProxy,
   Redis sessions, Rekor verification). The #6684 filter fix (v0.63.0) is the floor reason.
4. Successor 0.80.0 (#302/#303) is a maintenance release — no breaking changes, no GHSAs.
5. Recommendation: no action on #75 itself; **add the corrected sourceUrl rule**; merge
   decision for #302/#303 stays human-owned.

## Ground state (verified)

- PR #75: state `closed`, `merged: false`, title "…to v0.79.1 - autoclosed"; body's Updates
  table: toolhive-operator-crds `0.56.0 → 0.79.1` (minor); debug footer createdInVer
  44.181.5, updatedInVer 45.28.5; head sha `5ad50634b` = "Update toolhive-operator-crds
  Docker tag to **v0.80.0**" — the branch out-ran the PR. One comment: Renovate
  edited/blocked-notification (2026-11-20). PR files: only `charts/hivetools/Chart.yaml`
  (crds pin) + `Chart.lock`. (readonly-forgejo get_pull_request_by_index/list_pull_request_files;
  diff fetched from the PR .diff URL.)
- Current repo pins: `charts/hivetools/Chart.yaml` — BOTH `toolhive-operator` and
  `toolhive-operator-crds` at **0.79.1**; `Chart.lock` matches (generated 2026-12-11).
  Bumped by AD-251 C02 (commit c39254002 "feat(cf251): bump the ToolHive operator + CRDs
  to 0.79.1", landed via #260 on 2026-12-12). Pin sweep per the dependency-management
  skill's table: chart values ✓, Dockerfile — none (`containers/toolhive` does not exist;
  cf-166 C01: the GitHub repo containers/toolhive is a 404, stacklok is the live org),
  renovate.json rule ✓ (mis-shaped, see Round 1), version-pinned tests — none assert an
  exact toolhive version (`tests/services/forgejo-mcp.sh` t10 asserts a dynamic floor
  ≥0.63.0; `tests/services/forgejo-build-charts.sh` uses 0.56.0 only as synthetic fixture
  data for the detect script — not a re-pin target), no vendored schema.
- Open successors: PR #302 (toolhive-operator → 0.80.0) and #303 (toolhive-operator-crds
  → 0.80.0), both created 2026-12-14T23:39Z on Renovate 45.34.3, head branches
  `renovate/toolhive-operator{,-crds}-0.x`, both open. v0.80.0 published 2026-12-14T18:16Z.

## Round 1 — external changelog source

**Does upstream maintain a changelog?** Yes — GitHub Releases on
`github.com/stacklok/toolhive`, and the releases ARE the changelog: every version
v0.57.0 … v0.80.0 has a release with structured notes (Breaking Changes sections,
migration guides, per-release GHSA advisory lists). There is **no root CHANGELOG.md**
(root contents scan: only `.goreleaser.yaml` matches change/release/news). Legacy
per-component tags exist (`toolhive-operator-crds-0.0.x`, `toolhive-operator-0.5.x`,
pre-0.57 era) but the modern `vN.N.N` line is complete and current.

**Is the source accessible / fetchable?** Yes. Live proof from the same Renovate batch
(2026-12-14 23:34–23:39 UTC, all 45.34.3): PR #297 (@openchamber/web → CHANGELOG.md
embed), #301 (gotenberg → releases embed), #281 (strata → releases embed) all carry
embedded Release Notes sections, so the github.com fetch path and token work in this
deployment. (readonly-forgejo PR bodies.)

**How Renovate sees this dep (the load-bearing mechanic).** `oci://` chart dependencies
are resolved by the `helmv3` manager through `getOciChartDep`
(`lib/modules/manager/helmv3/oci.ts`, 45.34.3): the dep gets **`datasource: docker`**
with **`packageName` = `<registry>/<chart>` = `ghcr.io/stacklok/toolhive/toolhive-operator-crds`**,
while `depName` stays the bare chart name (extract.ts:60 `depName: dep.name`) — which is
what the PR body's Package column shows ("toolhive-operator-crds") and what the
"Docker tag" PR title reflects. Confirmed against Renovate source at tag 45.34.3
(raw.githubusercontent fetches; GitHub code-search/tree APIs were rate-limited mid-run).

**The shipped rule never fires — root cause found.** renovate.json (lines 425–435, added
by cf-166 #279, merged 2026-12-14 14:31 UTC) carries:

```json
{ "description": "Point the changelog fetcher at the toolhive-operator upstream; …",
  "matchDatasources": ["docker"],
  "matchPackageNames": ["toolhive-operator", "toolhive-operator-crds"],
  "sourceUrl": "https://github.com/stacklok/toolhive" }
```

But Renovate's `PackageNameMatcher` (`lib/util/package-rules/package-names.ts`, 45.34.3)
matches `matchPackageNames` against **`packageName`**, not `depName` — and the production
packageName is the full OCI path `ghcr.io/stacklok/toolhive/toolhive-operator-crds`.
Bare-name entries can never match it. Empirical proof with global-renovate
`test_package_rules` (real matchers, production dep identity: depName
`toolhive-operator-crds`, packageName `ghcr.io/stacklok/toolhive/toolhive-operator-crds`,
datasource docker, manager helmv3, 0.79.1→0.80.0 minor):

- shipped rule as-is → **0 matches**;
- corrected rule below → **1 match**, decidedBy `[matchDatasources, matchPackageNames]`.

Live corroboration: PRs #302/#303 were created ~9 h AFTER the rule merged, in a batch
where a sibling rule from the same #279 merge (#297's openchamber sourceUrl) fired —
yet #302/#303 carry no Release Notes section (body length 1049/1054, no "Release Notes",
no "stacklok" anywhere). The fetch path works; the matcher is the defect. cf-166's rig
predicted EMB for PR 75 because it tested the rule against the bare-name identity
(depName-shaped sample), not the production packageName identity — recorded here as the
contradiction and its resolution (see below).

**The corrected rule (validated — `validate_config` valid:true on an inline config
carrying it; `test_package_rules` match proven above). The run adds this shape without
asking, per the standing policy:**

```json
{
  "description": "Point the changelog fetcher at the toolhive-operator upstream; stacklok is the live org (containers/toolhive is a 404), releases named v0.70.1-style. matchPackageNames must carry the FULL OCI package path: the helmv3 manager gives oci:// chart deps depName=<chart name> (what the PR table shows) but packageName=<registry>/<chart> (what matchPackageNames matches), so bare chart names never match in production.",
  "matchDatasources": ["docker"],
  "matchPackageNames": [
    "ghcr.io/stacklok/toolhive/toolhive-operator",
    "ghcr.io/stacklok/toolhive/toolhive-operator-crds"
  ],
  "sourceUrl": "https://github.com/stacklok/toolhive"
}
```

Notes on the shape: replaces the existing rule in place (no new rule; the rule-count
suite pins, if any, stay unchanged — check `tests/services/forgejo-renovate.sh` for a
count re-pin riding the wave, per the AD-214 lesson). No `changelogUrl` (a second link
would be redundant — AD-214 precedent). No `versioning`/`extractVersion` change: the tag
family MATCHES here (dep version `0.80.0` vs GitHub tag `v0.80.0` → `r.tag === 'v'+version`
and `tag.endsWith(version)` both resolve; cf-166 rig proved the same pair, and the AD-207
link-only ceiling does NOT transfer). No top-level `fetchChangeLogs` (default `pr` already
on). Expected end state after the fix lands: the next Renovate run's toolhive PRs carry
embedded Release Notes (final live confirmation = one re-rendered PR body; #302/#303 are
the natural witnesses — a rebase/retry tick or the next version will show it).

## Round 2 — version change analysis, 0.56.0 → 0.79.1 (28 releases; ALREADY MERGED)

Source: per-tag GitHub release bodies for v0.57.0…v0.79.1 (api.github.com, read
2026-12-15) + cf-251 RESEARCH.md (the AD-251 analysis that carried the bump) +
Chart.yaml's own floor comment.

**Why the bump mattered (the upside):**
- **v0.63.0 — #6684 tool-filter fix** (the filtered `tools/list` envelope bug): the exact
  reason Chart.yaml's 0.63.0 floor comment exists; the forgejo MCP tiers depend on it.
- **v0.71.0–v0.75.0 — ~25 GHSA security fixes** across vMCP code mode, the embedded
  authorization server, Cedar authorization, and the k8s operator (v0.76.0's two Medium
  operator advisories: cross-namespace CRD-validation disruption, `actorMatcher` CEL OOM).
  Every one requires subsystems this fleet does not run (see below) — relevant as hygiene,
  not as exposure.
- v0.76.0 also strips deprecated CRD descriptions from the chart (cosmetic).

**Breaking/behaviour changes in the span, weighed against THIS repo's usage**
(hivetools: operator `scope: cluster`, `apiKeys`/auth not configured, MCPServer +
MCPToolConfig stdio workloads behind the proxy, no Redis sessionStorage, no signature
verification in the ArgoCD pull path):

| Release | Breaking item | Applies here? |
|---|---|---|
| v0.67.0 | SPIFFE `resources` required; `act.sub` semantics; `thv run uvx://` defaults stdio; MCPRemoteProxy default resources (one-time restart, 256Mi limit); Go API moves | No — no SPIFFE/Cedar, no uvx, no MCPRemoteProxy |
| v0.64.0 | `embeddedAuthServer.tlsListener` adds 8443 ports | No — embedded auth unused |
| v0.69.0 | auth server refuses `authorization_details` tokens | No — no external IdP tokens |
| v0.72.0 | 2 default-config GHSAs (DNS-rebinding read, content-route fetch) on `thv serve` loopback | Marginal — operator runs in k3s, not `thv serve`; noted for the record |
| v0.76.0 | `actorMatcher`/STS matcher shapes now rejected (`unsupported matcher shape`) | No — no matchers configured |
| v0.78.0 | isolated-HTTP-workload ingress admits only its proxy runner; static OAuth client secret now requires issuer/token URL | No — stdio workloads, no network-isolation profiles, no remote OAuth secrets |
| v0.79.0 | SPIFFE actor binding; **Redis session keys per-workload (one-time session reset)**; egress proxy refuses private destinations under allow-any; `thv skill install` 409; remote-MCP OAuth PRM hard-fail; OBO audit reshape | No — no Redis sessions, no isolation profiles, no skills, no remote OAuth |
| v0.79.1 | **Rekor v2 + RFC 3161 release signatures** (verification needs Cosign ≥3.0.5) | No — ArgoCD pulls the OCI chart unsigned; verification-only |

**CRD surface:** AD-251 C02 verified the rendered CRD set still serves v1alpha1 + v1beta1
with v1beta1 storage (`mcpservers`/`mcptoolconfigs`), and `forgejo-mcp.sh` t10 gates the
floor ≥0.63.0 + exact-pin + Chart.lock parity on every future bump. The v1alpha1→v1beta1
field renames (spec.port→proxyPort etc., cf-251 RESEARCH ref [18]) were already satisfied
by the live specs at bump time.

**Risk assessment / recommendation for the 0.79.1 bump itself: SAFE — and moot** (already
on main via AD-251, which ran its own research + helm lint/template gates). Nothing in the
span requires a configuration change in this repo.

**Successor 0.80.0 (PRs #302/#303, open):** release body scanned — pure maintenance
(test isolation, flaky-test fixes, hardening: loopback-only Host literals, bounded session
IDs/headers, per-backend list exclusions, resource-template caps). No Breaking Changes
section, no GHSA list. **Safe to merge** on its own merits; the merge decision is
human-owned (Automerge disabled by config).

## Contradictions and how to weigh them

1. **cf-166 rig predicted EMB for PR 75/74; live PRs #302/#303 (post-rule) show no
   notes.** Resolved: the rig tested the rule against a depName-shaped sample; production
   matches on packageName (full OCI path), which the bare-name rule misses. Live evidence
   (same-batch sibling rules firing + test_package_rules 0-vs-1 match) outranks the rig.
   The corrected rule above is the fix; expect EMB once it lands (tag family matches).
2. **cf-166's RESEARCH comment "matchDatasources guards against same-name docker/image
   deps (e.g. loki)"** — with full-path packageNames the collision concern is moot; the
   guard stays harmless.
3. **The card's premise ("Update … to v0.79.1") is stale** — the update already landed.
   Weighed: the card's durable value is the Round-1 rule fix + the risk record above;
   recorded, not silently re-scoped (see Questions).

## Implications for the plan

- The plan's actionable deliverable is the **renovate.json rule replacement** (exact
  shape above, validated) + any suite count re-pin it rides (check
  `tests/services/forgejo-renovate.sh` rule-count assertions before/after — AD-214 lesson).
- No chart/values/test changes: 0.79.1 is already pinned consistently (Chart.yaml,
  Chart.lock, floor test).
- #302/#303 (0.80.0) are the live successor PRs: safe-to-merge per this research; merge
  is human-owned. If the coordinator wants the notes-embedding fix VERIFIED live, a
  rebase/retry tick on #303 after the rule lands is the cheapest witness.
- PR #75 needs no action (closed, superseded).

## Questions for the coordinator

1. **Card scope vs reality**: PR #75 is closed and its version already on main — should
   this ticket be treated as "rule-fix + risk record" (my best guess; the standing policy
   makes the rule fix a no-ask add) and optionally extended to #302/#303? Impact: low —
   both rounds are fully answered above either way.
2. **Rule-fix vehicle**: add the corrected rule in this ticket's branch (standing policy
   says the run adds it without asking)? Best guess: yes, one-commit edit replacing the
   existing rule in place. Impact: none on the research; plan should name the commit.
3. **Suite re-pin**: does `tests/services/forgejo-renovate.sh` carry a packageRule count
   assertion that a replacement (not addition) would keep stable? Best guess: a
   replace-in-place keeps any count unchanged; verify in the dev wave. Impact: trivial.

## Adjacent

- `storm-runs/` directory at repo root (kubernetes-mcp-server research leftovers) —
  unrelated cruft, noted only.
- The Dependency Dashboard (#92) warns about nuget/open-webui lookup failures — unrelated
  to toolhive; the toolhive lookups succeed (PRs exist).

## Sources

- readonly-forgejo: PR #75 (body/files/comments/state), PR #302/#303 (bodies, debug
  footers), PR list (batch evidence #281/#284/#285/#286/#287/#297/#299/#301), issue #92.
- PR #75 .diff (fetch): Chart.yaml crds pin 0.56.0→0.79.1, operator left at 0.56.0.
- git: `git log` on charts/hivetools/Chart.yaml (c39254002 AD-251 C02 bump; 4afd0c037
  cf-166 #279 rule merge 2026-12-14T14:31Z), Chart.yaml/Chart.lock/renovate.json current
  content, tests t10 floor + forgejo-build-charts fixture context.
- Renovate 45.34.3 source (raw.githubusercontent): lib/modules/manager/helmv3/{oci.ts,
  extract.ts, index.ts}, lib/util/package-rules/{index.ts, matchers.ts, package-names.ts}.
- GitHub api/raw: stacklok/toolhive releases v0.57.0…v0.80.0 bodies, repo root contents
  (no CHANGELOG.md), releases list (300 entries, 3 pages).
- global-renovate: validate_config (corrected rule config → valid:true), test_package_rules
  (shipped rule 0 matches / corrected rule 1 match on production dep identity).
- Prior art: `.agents/plans/2026/2026-12-cf-166-feat-renovate-release-notes/RESEARCH.md` +
  chunks/C01,C03; `.agents/plans/2026/2026-12-feat-cf-251-feat-pr-support/RESEARCH.md`
  (ToolHive sections); dependency-management skill (AD-207/AD-214 findings, standing policy).