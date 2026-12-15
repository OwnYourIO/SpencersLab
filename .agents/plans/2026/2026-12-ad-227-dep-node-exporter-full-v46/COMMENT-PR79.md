<!-- AD-227 C01 draft comment for Renovate PR #79 — coordinator posts at run end
     via global-forgejo create_issue_comment (PR comment = issue comment).
     Draft only; nothing is posted by dev. Content sourced from RESEARCH.md
     (agent-research, 2026-12-14) — Rounds 1+2 findings and the SAFE TO MERGE
     recommendation. -->

## Research findings: Node Exporter Full dashboard rev 45 → 46 (AD-227)

### Round 1 — changelog source

**No fetchable upstream changelog exists.** grafana.com carries a `description`
field for every revision of dashboard 1860 and it is empty for all 46 revisions;
the upstream source repo (github.com/rfmoz/grafana-dashboards,
`prometheus/node-exporter-full.json`) has no CHANGELOG file and no GitHub
releases/tags — the commit log is the de facto changelog, which Renovate's
github-releases fetcher cannot read. The repo's existing class rule
(`matchDatasources: ["custom.grafana-dashboards"]` + link-only `changelogUrl`)
already satisfies the standing changelog policy, and this PR body's
`[changelog]` link shows it working. **Owner directive 2026-12-15 (Q1
reversed):** the optional per-dep `sourceUrl` rule — originally skipped on the
Q1 best guess — WAS added (renovate.json packageRule at index 32, right after
the class rule: `matchDatasources: ["custom.grafana-dashboards"]`,
`matchPackageNames: ["1860"]`,
`sourceUrl: https://github.com/rfmoz/grafana-dashboards`), so PR bodies link
the upstream repo; the class rule's `changelogUrl` is untouched and no other
renovate.json content changes.

### Round 2 — what changes in rev 46 (~40 upstream commits, 2026-04-11 → 2026-10-31)

**Fixes (the substantive upside):**
- Grafana v13 stat-text-size regression fix (upstream #224).
- Memory Pages In/Out units corrected Ops → Bps.
- Dead-metric removals: 3 PPS panels (`node_timex_pps_*`), `node_netstat_Tcp_MaxConn`,
  `node_memory_Bounce_bytes`; rows merged (140 → 137 panels).
- New panels: Zswap, CPU throttling, network link flaps, power supply, ECC memory
  errors, IPv6 series, kernel hung tasks, exporter RSS — panels for metrics the
  lab's node-exporter doesn't export simply render empty; no failure mode.
- IRQ aggregation, zero-denominator guards, rootfs filter and axis cleanups.

**One cosmetic regression to flag:** rev 46 ships **5 stat panels with empty
titles** (ids 14, 15, 18, 23, 75 — the top "Quick CPU / Mem / Disk" row),
almost certainly an accidental drop in the 2026-10-20/21 section rework.
Display-only: queries and values are intact. Options if it bothers: one-line
revert to rev 45, or await an upstream rev 47 (post-46 commits suggest one is
coming; Renovate will open it automatically).

### Verdict: SAFE TO MERGE

Zero configuration risk — no required-config changes, no new panel plugins, no
security content either way; the only defect found is cosmetic and trivially
reversible. **Merge decision stays human-owned.** Post-deploy note: after ArgoCD
sync, eyeball the Quick CPU/Mem/Disk row in Grafana (the rev-46 empty-titles
check).
