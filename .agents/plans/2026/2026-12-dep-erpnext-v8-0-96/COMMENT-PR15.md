# COMMENT draft — PR #15 (AD-248 research findings)

Posted verbatim by C03 (coord-executed via `global-forgejo`, `create_issue_comment`
on PR #15). Verification results below are OBSERVED from the C01 dev run
(2026-12-15), not from research memory.

---

## Round 1 — external changelog source

No fetchable changelog exists for the `erpnext` Helm dep:

- The helm.erpnext.com index carries **zero `home:`/`sources:` fields** on this
  entry, so Renovate cannot resolve a source URL and never attempts a fetch —
  the structural reason this PR's body is bare.
- The chart repo (`frappe/helm`) has exactly one GitHub release in its entire
  history (`1.0.1`, 2020, empty body) and no CHANGELOG file anywhere — there is
  nothing to fetch at any 8.0.x version.

The human-meaningful changelog lives in `frappe/erpnext`'s GitHub Releases
(`v16.x` app releases), but Renovate matches releases against the **chart**
version (`8.0.96`) and no `frappe/erpnext` tag carries the 8.0.x line — embedded
notes are impossible without an upstream change.

Config fix: a **link-only** `changelogUrl` packageRule (pure PR-body link, zero
lookup impact). A link-only changelog rule for this dep is landing on branch
`ad-248-dep-erpnext-v8-0-96`.

## Round 2 — changes between versions and risk

8.0.89 → 8.0.96 spans 8 upstream commits: **one feature commit** (#297,
persistence `subPath` support — fully inert for this repo, no
`persistence.*.subPath` is set) plus **seven "Publish" version bumps** (version
stamps only). The config surface is additive-only: no renames, no removals, and
no default change that renders here — this repo overrides the one default that
moves (`image.tag`, and its new default equals the image already pinned).

App side: **zero change**. The chart's `appVersion` field moves
v16.52.1 → v16.63.0 because the chart's metadata caught up to the image this
wrapper already pins (`frappe/erpnext:v16.63.0` is what values.yaml pins today);
no container image moves in this PR.

Verified mechanically (this repo's values): rendering 8.0.89 vs 8.0.96 produced
exactly 14 metadata label-pair changes (`helm.sh/chart` and
`app.kubernetes.io/version` per workload), zero workload-shape drift, no
`OVERRIDE_` sentinels; `helm lint` green; `tests/services/mariadb-pin-bump.sh`
green.

## Recommendation

**Safe to merge.** No configuration change is required or advisable alongside
this bump; no migration or operator step rides it. The merge decision is
human-owned — nothing in this comment requires action.

## Hygiene notes (optional, no action required)

- The wrapper's stale `appVersion: v16.34.2` (`charts/erp-next/Chart.yaml`) is
  untouched metadata; refreshing it is an optional follow-up.
- The immutable-Job delete note in the values file (`erp-next-create-site` /
  `erp-next-conf-bench` after a chart bump) is precautionary only here — the
  rendered Job specs are unchanged, so nothing needs deleting.
