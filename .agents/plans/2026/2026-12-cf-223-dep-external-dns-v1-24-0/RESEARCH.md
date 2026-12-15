# RESEARCH — cf-223 / AD-223: external-dns chart 1.23.0 → 1.24.0 (Renovate PR #95)

- Card: AD-223 (id `j9qiAd8hbAhQHsAoM`), type `dep`, "Update Helm release external-dns to v1.24.0".
- PR: https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/95, branch `renovate/external-dns-1.x`, head `a26036f7`, base `main` @ `4c9c745a`, state open, mergeable, automerge disabled.
- Method: dependency-management skill + storm grounding rule (every claim carries a source). Renovate mechanics grounded in the **45.28.5** source tree (prod's running version), per the brief; PR #95's debug footer decodes to `createdInVer/updatedInVer: 44.181.5` (the PR was generated before any 45.x run touched it).
- Research date: 2026-12-14. Research only — nothing posted to the PR, no files touched outside this folder.

## Dep classification (the skill's first trap check)

This is a **helm-chart datasource** dep, not a docker image: `services/proxy-local/prod/Chart.yaml` dependencies block, `name: external-dns`, `version: 1.23.0`, `repository: https://kubernetes-sigs.github.io/external-dns/`, `alias: external-dns-external` [S1]. The chart's image (`registry.k8s.io/external-dns/external-dns:v0.24.0`) is supplied by the chart itself — no in-repo Dockerfile or image pin consumes it [S2 grep sweep: only Chart.yaml/Chart.lock carry a version].

**Repo correction to the brief:** upstream is `github.com/kubernetes-sigs/external-dns` (not `github.com/external-dns/external-dns`). App releases use `v0.X.Y` tags; **chart releases use `external-dns-helm-chart-<version>` tags** — the renovate.json rule description already says exactly this [S3: releases page for tag `external-dns-helm-chart-1.24.0`].

## Round 1 — changelog source investigation

### Upstream source viability

| Question | Answer | Evidence |
|---|---|---|
| Does upstream maintain a changelog source? | **GitHub Releases only — no CHANGELOG.md.** `CHANGELOG.md` 404s at both the chart tag and `master`; every chart release carries a rich structured body (Added/Changed/Contributors) | [S4] raw 404s; [S3] release body |
| Is the source repo accessible? | Yes — public `kubernetes-sigs/external-dns`, releases visible unauthenticated | [S3][S5] |
| Are release tags fetchable per chart version? | Yes — one release per chart version, tag `external-dns-helm-chart-1.24.0` (commit `fcb2415`, 2026-11-19) | [S3] |

### What renovate.json already has

The rule **already exists** (renovate.json lines 353–362): `matchDatasources: [helm]`, `matchPackageNames: [external-dns]`, `sourceUrl: https://github.com/kubernetes-sigs/external-dns` — correct repo, no wrong-repo trap, no `versioning`/`extractVersion` override [S6]. It was added **2026-12-14** in commit `4afd0c037` (cf-166 PR #279) [S7: `git log -S`], i.e. **24 days AFTER PR #95 was created (2026-11-20T06:20:37Z)** [S8]. That timing explains the observed fact: PR #95's body has **no Release Notes section at all** (not even compare links) [S8] — it was generated pre-rule.

### The matcher ceiling: embedded notes are NOT reachable (wekan/cf-166 class, not AD-214 class)

Verified against the 45.28.5 source `lib/workers/repository/update/pr/changelog/release-notes.ts` [S9]:

1. `getExactReleaseMatch` (lines 229–248): candidates are `r.tag?.endsWith(version)` — `external-dns-helm-chart-1.24.0`.endsWith(`1.24.0`) is **true**, so a candidate exists — but the exact regex `(?:^|/)(?:external-dns|…)[@_/-]v?1\.24\.0` requires a single separator directly between the name and the version; the `-helm-chart-` infix fails it. **No match.**
2. Fallback equality paths (lines 201–207): `r.tag === version` / `r.tag === 'v'+version` / `r.tag === gitRef` / `r.tag === 'v'+gitRef` — none match (`external-dns-helm-chart-1.24.0` ≠ `1.24.0`; helm-datasource releases carry no `gitRef`). **No match.**
3. `extractVersion` path (lines 209–220): unset in this repo. N/A.

→ `matchedRelease` undefined → no embedded text. The only remaining fallback is the compare-URL link (lines 588–589 of `addReleaseNotes`), i.e. a **compare-links-only section at best** — exactly the wekan ceiling documented in the renovate.json wekan rule and cf-166 round 2. AD-214's "tag families match ⇒ sourceUrl embeds notes" does **not** transfer: there the full tag satisfied the name regex (`helm` + `v3.22.2`); here the infix breaks it.

### extractVersion is NOT the bridge (AD-207 trap re-confirmed for this dep shape)

`extractVersion` transforms the **datasource's** releases during lookup filtering. For a helm dep the datasource releases are the chart-index version strings (`1.24.0`); a prefix-expecting regex (`^external-dns-helm-chart-…`) extracts nothing from them → allVersions empty → **the update PR itself disappears**. Same failure class as AD-207. Do not reach for it.

### Config verdict (what a delivery chunk could/should do)

- **Keep the existing sourceUrl rule as-is.** It is correct and enables the compare-link fallback + notes-source resolution.
- **Optional, zero-regression:** add a link-only `changelogUrl: "https://github.com/kubernetes-sigs/external-dns/releases"` to the same rule (packageRules link rendering only — `pr/body/index.ts`, zero lookup impact per the dependency-management skill). Value is modest here since sourceUrl already yields the compare-link path; AD-207 shipped it because that dep had *nothing* — this dep has the compare fallback.
- **No config exists that embeds the release notes** for this dep without an upstream tag change (chart tags would have to be `external-dns-<version>`-shaped or plain `v<version>`). That is an upstream ask, not a repo ask.
- `fetchChangeLogs`: repo sets nothing; default `pr` is already on — nothing to do.

## Round 2 — version change analysis

### Pin inventory (this repo)

| Surface | Location | Current |
|---|---|---|
| Chart dependency pin | `services/proxy-local/prod/Chart.yaml:8` | `version: 1.23.0` |
| Lockfile | `services/proxy-local/prod/Chart.lock` (external-dns entry + top-level digest) | `1.23.0`, digest `sha256:f650aaba…` |
| Consumer values | `services/proxy-local/prod/values.yaml:375-412` (`external-dns-external:` block) | provider cloudflare, `policy: sync`, `annotationPrefix: external-dns.alpha.kubernetes.io/`, extraArgs `--crd-source-apiversion=externaldns.k8s.io/v1alpha1 --crd-source-kind=DNSEndpoint --label-filter=external-dns=enabled`, sources `[ingress, crd]`, `txtPrefix: k8s.proxy-local`, serviceMonitor on |
| Dockerfile / image pin | none — chart supplies the image | — |
| Version-pinned tests | none found (tests/ hits are ingress label/annotation assertions, no chart-version constant) | — |

No `OVERRIDE_VIA_CUSTOM_VALUES` involvement; no third pin surface. **A bump is a two-file change: Chart.yaml + Chart.lock.**

### PR #95 as it stands is INCOMPLETE

PR #95 changes **only `Chart.yaml`** (1 line, `1.23.0`→`1.24.0`) [S10: list_pull_request_files]. The two prior external-dns bumps in this repo (`10fb60401` v1.20.0, `02254db7d` v1.23.0) each updated **Chart.yaml + Chart.lock** [S11]. Merging #95 as-is would leave Chart.lock at 1.23.0 with a stale digest — a `helm dependency build` mismatch. **The delivery leg must run `helm dependency update` in `services/proxy-local/prod/` and commit the refreshed lock (or have Renovate regenerate the PR); do not merge the PR unmodified.**

### Chart 1.23.0 → 1.24.0 (app v0.23.0 → v0.24.0)

Chart-level changes [S3][S5 chart index]:

- **Added (all opt-in no-ops for this repo — defaults verified against the 1.24.0 `values.yaml` [S12]):** `.fqdnTemplates` (`[]`), `eventsEmit` (`[]`, RBAC only when set), `hostUsers` (null → K8s default).
- **Changed:** bundled `DNSEndpoint`/`DNSRecord` CRDs gain admission validation (#6620) — **the one chart change that touches this deployment** (see risk table).
- **Changed:** `provider.webhook.securityContext` hardened to restricted-PSS defaults — inert here (`provider: cloudflare`, no webhook sidecar).
- **Changed:** OCI image v0.23.0 → v0.24.0.

App v0.24.0 breaking/important changes vs THIS deployment [S5]:

| Upstream change | Relevance here | Verdict |
|---|---|---|
| `DNSEndpoint`/`DNSRecord` CRDs validated at admission; "Re-apply the CRDs. Existing objects violating the new rules cannot be updated until fixed" | Repo runs `sources: [ingress, crd]` with `--crd-source-kind=DNSEndpoint`. Repo defines **no** DNSEndpoint CRs (grep: only the extraArgs line). CRD apiVersion stays `externaldns.k8s.io/v1alpha1` at the 1.24.0 tag [S13] → the repo's `--crd-source-apiversion` arg stays valid. **Could not verify existing cluster DNSEndpoint objects**: the readonly MCP SA is RBAC-forbidden from listing `dnsendpoints` | ⚠️ Only genuine risk; needs a one-command human/kubectl check (`kubectl get dnsendpoints.externaldns.k8s.io -A`) before/at deploy |
| `--namespace` multi-value (`Config.Namespaces []string`) | Go importers only; no helm-value surface used by the repo | inert |
| gateway-tcproute → Gateway API v1; skipper-routegroup informers; gateway-httproute listener-fallback suppression; scaleway ALIAS; coredns TXT delete | Sources/providers not in use (ingress + crd, cloudflare) | inert |
| `.Metadata` in `--fqdn-template` deprecated | Repo sets no fqdn-template | inert |
| `$KUBECONFIG` honored; `--server` no longer ignored in-cluster | No `--server` arg in repo; in-cluster behavior unchanged/improved | benign |
| Endpoints without targets skipped instead of crashing providers | Stability fix, favors the bump | positive |
| Go 1.27.2 | internal | inert |
| chart 1.22.0's "policy now required" breaking change | **Already absorbed** — repo pins 1.23.0 and sets `policy: sync` | done |

`annotationPrefix` pin: the values comment (2026-10-25 outage guard — GA prefix has no fallback, hub ingresses carry legacy alpha annotations) remains in force; nothing in the v0.24.0 release notes changes annotation-prefix behavior, and the 1.24.0 chart default stays `null` [S12], so the repo override keeps applying. **Keep the pin; do not "clean it up" in this bump.**

Security: no CVE-flagged fixes in v0.24.0's notes; the security-relevant items are hardening (CRD admission validation, webhook securityContext defaults — the latter unused here). Upstream's own playbook recommends a `--dry-run=true` first pass for v0.24.0 [S5].

### Recommendation

**NEEDS REVIEW** — not "safe to merge" as the PR stands, and not "needs configuration changes" (repo values are fully compatible):

1. **Blocking:** PR #95 is missing the Chart.lock update — the delivery chunk must `helm dependency update` and commit the lock (both files, one commit) before merge.
2. **Pre-deploy check:** confirm no existing `DNSEndpoint` objects in the proxy-local cluster violate the new admission validation (RBAC-forbidden via readonly MCP — human/kubectl leg; the repo itself defines none, so expected-clean).
3. Optional cosmetic: `changelogUrl` addition to the existing renovate.json rule (Round 1 verdict) — may ride the same chunk or be skipped; the existing sourceUrl rule already gives the compare-link path on the next PR regeneration.

Upside is modest (stability fix + hardening; no urgency driver), risk is low once the lock is fixed and the CRD check passes.

## Sources

- [S1] `services/proxy-local/prod/Chart.yaml` (worktree, this branch) — dependency pin 1.23.0, alias `external-dns-external`.
- [S2] Repo-wide grep for `external-dns` / `DNSEndpoint|DNSRecord` — pin surfaces + consumer values only.
- [S3] https://github.com/kubernetes-sigs/external-dns/releases/tag/external-dns-helm-chart-1.24.0 — chart release body (Added/Changed lists, commit `fcb2415`, 2026-11-19).
- [S4] https://raw.githubusercontent.com/kubernetes-sigs/external-dns/external-dns-helm-chart-1.24.0/CHANGELOG.md → HTTP 404; same path at `master` → HTTP 404.
- [S5] https://github.com/kubernetes-sigs/external-dns/releases/tag/v0.24.0 — app release notes (breaking changes, dry-run recommendation, Go 1.27.2); chart index https://kubernetes-sigs.github.io/external-dns/index.yaml (1.24.0 entry: appVersion 0.24.0, created 2026-11-19, digest `ebd3e13e…`; 1.23.0 entry: appVersion 0.23.0, created 2026-09-30, digest `6d149b9b…`).
- [S6] `renovate.json` lines 353–362 (worktree) — existing external-dns sourceUrl rule.
- [S7] `git log -S 'kubernetes-sigs/external-dns' -- renovate.json` → `4afd0c037` 2026-12-14 (cf-166-feat-renovate-release-notes #279).
- [S8] readonly-forgejo `get_pull_request_by_index` #95 — body (no Release Notes section), created 2026-11-20T06:20:37Z, head `a26036f7`, debug footer `44.181.5`.
- [S9] Renovate 45.28.5 source: `lib/workers/repository/update/pr/changelog/release-notes.ts` (getReleaseNotes L174–227, getExactReleaseMatch L229–248, addReleaseNotes compare-fallback L588–589) and `.../changelog/index.ts` (sourceUrl gate L20) via raw.githubusercontent.com.
- [S10] readonly-forgejo `list_pull_request_files` #95 — single file `services/proxy-local/prod/Chart.yaml`, +1/−1.
- [S11] `git show --stat 02254db7d` / `10fb60401` — prior bumps touched Chart.yaml + Chart.lock.
- [S12] https://raw.githubusercontent.com/kubernetes-sigs/external-dns/external-dns-helm-chart-1.24.0/charts/external-dns/values.yaml — defaults `hostUsers:` (null), `fqdnTemplates: []`, `eventsEmit: []`, `annotationPrefix:` (null).
- [S13] GitHub tree API at tag `external-dns-helm-chart-1.24.0` — `charts/external-dns/crds/dnsendpoints.externaldns.k8s.io.yaml` + dnsrecords: `v1alpha1`, validation present.

## Unverified / open questions

1. **Existing DNSEndpoint objects in the proxy-local cluster** — RBAC-forbidden via `readonly-proxy-local-kubernetes` (list on `dnsendpoints.externaldns.k8s.io` denied); the in-repo grep shows none defined, but out-of-repo objects are unverified. Human/kubectl leg: `kubectl get dnsendpoints.externaldns.k8s.io -A`.
2. **Currently deployed external-dns app version** — could not locate the running pod via the readonly MCP within budget (no `external-dns`-named pod in `default`'s 168 pods; namespace list came back empty through the MCP shape). Baseline is taken from the repo pin (chart 1.23.0 / app v0.23.0), which is authoritative for the diff regardless.
3. **Whether a Renovate rebase/retry regenerates PR #95's body with the (now-existing) sourceUrl rule** — release notes are fetched at PR creation/update; a plain rebase may not refresh the body. Empirically observable on the next Renovate run; not load-bearing for the merge decision (the lock fix is the delivery chunk's job either way).

RESULT
status: DONE
chunk: research
files_changed: [.agents/plans/2026/2026-12-cf-223-dep-external-dns-v1-24-0/RESEARCH.md]
commands_run: [grep external-dns|DNSEndpoint repo sweep, webfetch kubernetes-sigs.github.io/external-dns/index.yaml, webfetch github releases external-dns-helm-chart-1.24.0 + v0.24.0, raw.githubusercontent CHANGELOG.md 404 checks (chart tag + master), readonly-forgejo get_pull_request_by_index #95 + list_pull_request_files #95 + list_repo_pull_requests (293 PRs scanned, only #95 matches external-dns), git log -S renovate.json rule origin (4afd0c037 2026-12-14) + git show --stat prior bumps, renovate 45.28.5 source fetch (release-notes.ts, changelog/index.ts, helm datasource, trees API), chart 1.24.0 values.yaml + CRD apiVersion checks, readonly-proxy-local-kubernetes resources_list probes (DNSEndpoint RBAC-denied; pod/namespace probes inconclusive)]
deviations: brief said tags live at github.com/external-dns/external-dns — actual repo is kubernetes-sigs/external-dns with chart tags `external-dns-helm-chart-<version>` (app tags `v0.X.Y`); recorded as a correction in RESEARCH.md
friction: readonly-proxy-local-kubernetes SA cannot list dnsendpoints (RBAC) and returned an empty namespace list through the MCP shape — cluster-side verification of the CRD-admission risk is deferred to a human/kubectl leg, recorded as open question 1
open_questions: [1. existing DNSEndpoint objects vs new admission validation — kubectl get dnsendpoints.externaldns.k8s.io -A (human leg); 2. currently deployed app version unconfirmed via MCP (repo pin 0.23.0 used as baseline); 3. whether a Renovate rebase refreshes PR #95's body with the post-hoc sourceUrl rule — observable next run, not load-bearing]
next_suggested: plan the delivery chunk as: (a) apply PR #95's Chart.yaml bump + `helm dependency update` in services/proxy-local/prod (Chart.lock refresh — the PR alone is incomplete), (b) pre-deploy kubectl check of DNSEndpoint objects (open question 1), (c) helm lint/template validation per repo Commands convention, (d) optional cosmetic changelogUrl addition to the existing renovate.json external-dns rule; recommendation recorded: NEEDS REVIEW, merge after (a)+(b)