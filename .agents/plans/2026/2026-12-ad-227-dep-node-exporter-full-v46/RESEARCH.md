# RESEARCH — AD-227: Node Exporter Full (grafana.com dashboard 1860) 45 → 46

Renovate PR #79, branch `renovate/node-exporter-full-46.x` (head fadd7fb), prod forge.
Researched 2026-12-14 by agent-research. Skill applied: `dependency-management` (workflow + changelog mechanics).

## TL;DR

- The pin is a **Grafana dashboard revision** (gnetId 1860, `revision: 45` → `46`), consumed by the grafana chart's dashboard sidecar; two blocks in `services/monitoring/prod/values.yaml`. Rev 46 exists and downloads cleanly from grafana.com.
- **No upstream changelog exists in any fetchable form** (grafana.com revision descriptions are all empty; the upstream repo has no releases/tags). Renovate is structurally link-only for this dep class — and the repo's existing class rule already provides the `changelogUrl` link, which the PR body shows working. No new rule required; the standing policy's target is already met.
- Rev 46 is a **large upstream rework** (~40 commits, 2026-04-11 → 2026-10-31): new panels (Zswap, CPU throttling, link flaps, power supply, ECC errors, IPv6 series), dead-metric cleanups, unit fixes, a Grafana v13 stat-text regression fix — **plus one cosmetic regression: 5 stat panels ship with empty titles in rev 46**.
- **Recommendation: SAFE TO MERGE**, with the cosmetic caveat flagged (see Round 2). No configuration changes needed; no security-relevant content either way.

---

## Round 1 — External changelog source investigation

### What the dep is

Not a container/chart dep: a **grafana.com dashboard revision** managed by the repo's
custom Renovate datasource `custom.grafana-dashboards` (renovate.json L171-177):
`defaultRegistryUrlTemplate: https://grafana.com/api/dashboards/{{packageName}}` with
`transformTemplates: [{"releases":[{"version": $string(revision)}]}]` — the API's
revision list is the only release data; nothing else is fetched. The dep is matched by
the class-level regex manager (renovate.json L90-100) from the
`# renovate: depName="Node Exporter Full"` + `gnetId:` + `revision:` annotation trio.

### Does upstream maintain a changelog?

**No, in any fetchable form.**

- grafana.com revision metadata carries a `description` field, and it is **empty for
  every revision 1-46** of dashboard 1860 (verified against
  `https://grafana.com/api/dashboards/1860/revisions` — all 46 items, `"description": ""`).
- The upstream source repo is **github.com/rfmoz/grafana-dashboards**
  (`prometheus/node-exporter-full.json`; the dashboard's own `links` and README point
  there). It has **no CHANGELOG file and no GitHub releases/tags** — the commit log is
  the de facto changelog, which Renovate's github-releases fetcher cannot read.
- PR #79's body already renders the link-only changelog reference
  (`[changelog](https://grafana.com/grafana/dashboards/1860)`).

### Where does sourceUrl resolve from?

Nowhere — **custom datasources carry no labels and no curated source-urls entry**, so
Renovate derives no sourceUrl for this dep class at all (the docker-label and
source-urls.json traps from AD-207/AD-214 do not apply). The only source link possible
is an explicit `sourceUrl` packageRule.

### Existing renovate.json coverage + standing policy

renovate.json **already carries the class rule** (≈L536-542):

```json
{
  "description": "Grafana dashboards have no fetchable changelog; link the dashboard page instead.",
  "matchDatasources": ["custom.grafana-dashboards"],
  "changelogUrl": "https://grafana.com/grafana/dashboards/{{packageName}}"
}
```

The PR body's working `[changelog]` link proves it is live. The standing
add-the-changelog-rule-without-asking policy's precondition ("rule lacks
sourceUrl/changelogUrl") is **not met — the rule exists and functions**. The
AD-207 link-only ceiling applies structurally here (no fetchable changelog text
exists at any source), so embedded notes are impossible without an upstream change
(rfmoz publishing releases), and no `extractVersion` bridge exists or is needed —
versioning is plain `regex:^(?<major>\d+)$` over grafana.com's own revision
numbers, which match 1:1 (AD-207's tag-family mismatch trap does not apply).

**Optional improvement (coordinator's call, not required):** a per-dep
`sourceUrl: https://github.com/rfmoz/grafana-dashboards` rule would give PR bodies a
source-repo link. Shape (validated against the existing class-rule conventions;
must be per-dep — a class-wide sourceUrl would mislabel every other dashboard):

```json
{
  "description": "Node Exporter Full (1860) upstream repo; no releases, commit log only.",
  "matchDatasources": ["custom.grafana-dashboards"],
  "matchPackageNames": ["1860"],
  "sourceUrl": "https://github.com/rfmoz/grafana-dashboards"
}
```

My recommendation: **skip it** — it adds a rule count (the suite's rule-count pin
would need re-pinning, cf. AD-214's lesson) for a cosmetic PR-body link, on a dep
whose changelog discoverability is already solved by the existing rule.

---

## Round 2 — Version change analysis (rev 45 → rev 46)

Method: downloaded both revisions from grafana.com
(`.../revisions/45/download` = 468,600 B; `.../46/download` = 470,325 B — both
parse as valid dashboard JSON, schemaVersion 41 in both, 4 templating vars in both)
and diffed panel trees, titles and every PromQL target; cross-read the upstream
commit log for `prometheus/node-exporter-full.json` in the window
(https://api.github.com/repos/rfmoz/grafana-dashboards/commits?path=prometheus/node-exporter-full.json&since=2026-03-01&until=2026-11-15).

Rev 45 published 2026-04-11; rev 46 published 2026-10-31 (~40 upstream commits between).

### Functional changes (all query/styling-level; dashboard JSON is self-contained)

**Removed panels/metrics** (all dead or exotic-hardware content):
- 3 PPS (pulse-per-second time sync) panels — `node_timex_pps_*` family dropped (commit 982c91dc "Move time sync panels … and drop PPS").
- `node_netstat_Tcp_MaxConn` from TCP Connections — "not in default exporter output" (6ef05b8c).
- `node_memory_Bounce_bytes` — deprecated metric (1927a8ae).
- Rows merged: Memory Meminfo+Vmstat → "Memory Details"; Storage Disk+Filesystem → "Storage"; System Timesync/System Misc/Hardware Misc → "CPU & Scheduler"/"Hardware & Time"; System Processes → "Processes". Net panel count 140 → 137.

**Added panels/metrics:** Memory Zswap (`node_memory_Zswap*`), Network Link Flaps
(`node_network_carrier_down_changes_total`), CPU Throttling
(`node_cpu_core_throttles_total`), Power Supply Status (`node_power_supply_present`),
ECC Memory Errors (`node_edac_*`, reusing id 302 where "Power Supply" lived), IPv6
netstat/sockstat/UDP queue series, kernel hung tasks on Processes Status
(`node_kernel_hung_tasks_total`), exporter RSS (`process_resident_memory_bytes`).
Panels whose metrics are absent in a given node_exporter simply render empty — no
failure mode.

**Fixes (the substantive upside):**
- **Grafana v13 stat-text-size regression fix** — commit 6599fbd7 "Fix #224 - Restore
  stat text size after Grafana v13 regression" (2026-10-21, in rev 46).
- Memory Pages In/Out unit corrected Ops→Bps (`rate(node_vmstat_pgpg*)*1024`, b173daed).
- IRQ rates aggregated across CPUs (`sum without (cpu)`); zero-denominator guards
  simplified (behavior nuance: a zero denominator now yields **no data point** instead
  of a zeroed value — panels go blank rather than showing 0 when idle; cosmetic).
- Filesystem panels' rootfs filter moved `device!~'rootfs'` → `fstype!~'rootfs'`
  (b6dd56d1); on typical labs neither matches anything, so the effective series set
  is unchanged.
- Disk-axis label/negative-Y cleanups, color unification, tooltip sort, legend fixes.

### The one regression to flag

**Rev 46 ships 5 stat panels with empty titles**: ids 14 (CPU Cores), 15 (Uptime),
18 (SWAP Total), 23 (RootFS Total), 75 (RAM Total) — the top "Quick CPU / Mem / Disk"
row. Verified in the downloaded rev-46 JSON (`"title": ""`); rev 45 has them titled.
No upstream commit after 2026-10-31 restores them (the post-46 commits are dash-dot
styling, 2026-11-04/05). This is almost certainly an accidental drop during the
2026-10-20/21 section rework. **Cosmetic only** — the panels keep their queries and
values; the row just shows five untitled gauges. After merge, eyeball the dashboard
in Grafana; if the untitled row bothers the owner, the options are (a) stay on rev 45
(pinning is per-revision, one-line revert), or (b) file/mention upstream (rfmoz repo
issue) and take rev 47 when it lands — Renovate will open it automatically.

### No breaking / security content

- No required-config changes: same templating vars (`$node`/`$job`), same datasource
  wiring (`datasource: Prometheus` in both repo blocks still matches the panels'
  `DS_PROMETHEUS`-style input — unchanged between revisions), no new Grafana panel
  plugins (timeseries/stat/gauge/bargauge/row only), schemaVersion unchanged.
- No security fixes in the window (content is a monitoring dashboard; nothing
  auth/secrets-related).
- The PR body's "Some dependencies could not be looked up" warning is Renovate
  boilerplate about unrelated deps on the dashboard issue, not this pin.

### How THIS repo consumes the dep (risk grounding)

- **Pin locations** (only ones in the repo; verified by repo-wide grep for `gnetId`/`1860`):
  - `services/monitoring/prod/values.yaml:479-483` — `grafana.dashboards.system.node-exporter-full` block (`gnetId: 1860`, `revision: 45` → the PR's first hunk at L482).
  - `services/monitoring/prod/values.yaml:592-596` — `grafana.dashboards.default.node-exporter-full` block (second hunk, `revision` at L595).
  - No Dockerfile, test, or custom-values pin exists for this dep (unlike the AD-207 image dep); no rule-count/test re-pin triggered unless a renovate.json rule is added.
- **Deployment path:** the monitoring ApplicationSet (services/monitoring/prod, chart "base" + the `grafana` chart entry at values.yaml L25-30, grafana.github.io chart 10.5.15) renders the top-level `grafana:` dashboards block into the Grafana chart's dashboard sidecar, which downloads `gnetId 1860` **revision 46** from grafana.com at provision time. Rev 46 is confirmed live and downloadable (470 KB, valid JSON) — provisioning cannot fail on a missing revision.
- Risk surface is display-only: worst case is the cosmetic title regression above.

### Recommendation

**SAFE TO MERGE.** The bump carries real fixes (Grafana v13 stat-text regression,
unit corrections, dead-metric removals) at zero configuration risk; the only defect
found is cosmetic (5 untitled stat panels in rev 46) and is trivially reversible by
staying on/pinning rev 45 or awaiting an upstream rev 47. Merge decision stays
human-owned; suggest the merger eyeball the Quick CPU/Mem/Disk row after ArgoCD sync.

---

## Contradictions / weighting

- None material. The only tension: rev 46's new panels depend on node_exporter
  collectors/metrics the lab may not export (e.g. `node_cpu_core_throttles_total`,
  `node_kernel_hung_tasks_total`) — weighed as non-risk because missing metrics
  render empty panels, and the kube-prometheus-stack 96.2.1 node-exporter is recent
  enough for the edac/power-supply/zswap families.

## Implications for the plan

- The chunk is a two-line revision bump; no test re-pin, no renovate.json change
  required (existing class rule already satisfies the changelog policy).
- Validation: `helm template` on the monitoring values is unnecessary for a scalar
  YAML edit, but a YAML-parse/grep check of both blocks at `revision: 46` is the
  cheap gate; deploy verification is the Grafana UI eyeball (Quick CPU/Mem/Disk row).

## Open questions

(no questions were asked — none required; recorded here per the no-questions rule)

1. **Q:** Should the optional per-dep `sourceUrl` rule (Round 1 shape) be added?
   **Best guess:** No — the existing class rule already satisfies the policy and the
   PR body already links the dashboard page; a rule adds suite re-pin churn for a
   cosmetic link. **Impact:** none on the bump itself; purely PR-body cosmetics.
2. **Q:** Is the rev-46 empty-titles regression acceptable to the owner, or should
   the run hold at 45 pending an upstream fix? **Best guess:** merge 46 and accept
   the cosmetic regression (it carries the v13 stat-text fix); one-line revert to 45
   if it bothers. **Impact:** display-only either way.

## Adjacent

- grafana.com dashboard **12486** ("Node Exporter Full", a fork of 1860 using
  instance labels directly) exists and is unrelated to this pin; no action.
- The upstream repo's post-46 commits (2026-11-04/05, dash-pattern styling) suggest
  a rev 47 may land soon; Renovate will surface it automatically.