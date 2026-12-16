# RESEARCH: AD-238 — kubernetes-mcp-server v0.0.69 → v0.2.0 (PR #41, merged e8aa560bb)

Research round 1 (2026-12-15/16, agent-research). Scope per launch: Round 1 changelog
source, Round 2 version-change analysis, post-merge fleet runtime health, verdict.
All facts below were retrieved live this run; sources listed inline and at the end.

## TL;DR

- **Round 1: no renovate.json change needed.** Upstream keeps its changelog as GitHub
  Releases (no CHANGELOG.md exists); the existing `sourceUrl` rule (cf-166, #279) already
  utilizes it and PR #41's body embeds notes for all 5 in-range releases — proven.
- **Round 2: the bump is config-compatible and a net security improvement.** The range
  does not cross the v0.0.68 config-rework boundary; the lab's TOML contract
  (port/stateless/read_only) survives at v0.2.0; the one Moderate advisory in the range
  (GHSA-xq9m-mrj7-jv98) affected only v0.1.0–v0.1.1, which the lab skipped.
- **Fleet health: green.** Both tiers Running/Ready on all 8 clusters on v0.2.0 since the
  merge; only startup WARNs (pre-existing TLS/auth posture) and transient rollout noise.
- **Verdict: SOUND.** Follow-ups: re-pin stale v0.0.69 references (C02 — note the planner
  cited one stale test line; there are TWO, plus the doc line), report-only the
  target-compat-filter default-on in the PR comment (C01).

## Round 1 — changelog source: mechanism confirmed, zero config gap

**Owner note (binding, 2026-12-12):** "Renovate is already working with changelogs. If
there is a viable changelog file for this dependency, it should be utilized — prefer an
existing changelog source over reconstructing changelog information manually."

Findings:

1. **Upstream changelog surface = GitHub Releases; there is NO changelog file.** The repo
   root (fetched 2026-12-16) contains no CHANGELOG.md/RELEASES.md — only AGENTS.md,
   CONTRIBUTING.md, Dockerfile, LICENSE, Makefile, README.md, SECURITY.md, go.mod/go.sum,
   manifest.json, mcp-config-container-defaults.toml, server.json, smithery.yaml [S2].
   Every release v0.0.65…v0.2.0 has a GitHub Release whose body IS the changelog
   ("What's Changed" + Full Changelog compare link) [S3]. `docs/configuration-changes.md`
   is migration guidance, not a changelog. So the viable source IS the Releases page —
   exactly what the existing mechanism reads.
2. **The existing mechanism utilizes it.** `renovate.json:506-515` carries
   `sourceUrl: https://github.com/containers/kubernetes-mcp-server` for this image
   ("the image carries no OCI source label"), added by cf-166 (#279, commit 4afd0c037,
   2026-12-14 14:31 UTC) — `git merge-base --is-ancestor` confirms it landed 50 minutes
   BEFORE PR #41 merged (e8aa560bb, 15:21 UTC) [local git, S4]. Tag families match
   (docker tag `v0.2.0` ↔ release tag `v0.2.0`), so per the AD-214 precedent
   (`dependency-management` skill) `sourceUrl` alone EMBEDS notes.
3. **Embedding is proven, not inferred.** PR #41's merged body carries full Release Notes
   sections for all five in-range releases — v0.1.0, v0.1.1, v0.1.2, v0.1.3, v0.2.0 —
   verbatim-identical to the GitHub release pages I fetched independently [S3/S4].
   `renovate-debug` footer decodes to createdInVer 44.181.5 / updatedInVer 45.31.0 (prod
   Renovate has moved past the 45.28.5 the skill records; catalog churn, no impact).
4. **No `changelogUrl`, no `fetchChangeLogs`, no `extractVersion` change is warranted** —
   a `changelogUrl` would be a redundant second link (AD-214), and the fetcher default
   (`pr`) is already on. This answers plan Q4: **confirmed, zero renovate.json diff.**

## Round 2 — v0.0.69 → v0.2.0 change analysis

Range = 5 releases: v0.1.0 (Oct 29), v0.1.1 (Oct 29), v0.1.2 (Nov 4), v0.1.3 (Nov 13),
v0.2.0 (Dec 7) [S3].

### Config-surface compatibility (the lab's TOML contract)

- The lab's contract — `args: ["--config", "/etc/kubernetes-mcp-server/config.toml"]`
  with `port = "8080"` (quoted string), `stateless = true`, `read_only = true` (readonly
  tier) — is schema-valid at v0.2.0: all three keys appear in the v0.2.0
  `docs/configuration-changes.md` "Vectors at a glance" table, HTTP mode requires `port`
  in TOML, and `--config` remains [S1]. The lab adds no unknown keys (unknown keys fail
  startup hard — contract preserved).
- **The range does NOT cross the dangerous boundary.** The CLI-flag removal / config
  rework was v0.0.68 (upstream PR #1423 — the 2026-10-25 crashloop incident, PR #704);
  the lab was already on v0.0.69 = past it. The renovate.json floor rule
  (`allowedVersions: ">= v0.0.68"`) is satisfied by v0.2.0 and untouched.
- Env renames in range (`K8S_MCP_CONFIG_PATH` → `MCP_CONFIG_PATH`) do not affect the lab:
  the chart passes `--config` explicitly, which wins over env [S1].

### Behavior change: target-compatibility tool filters default-on (v0.2.0, #1650)

- `experimental_enable_target_compatibility_tool_filters` → `enable_target_compatibility_tool_filters`,
  **default now `true`**. Tools needing an API the target cluster lacks (e.g. `pods_top`
  without a Metrics Server, `projects_list` outside OpenShift) are hidden from
  `tools/list`; the Kiali toolset now checks reachability before registering [S1].
- The lab config never set the old key (neither key appears in
  `charts/hivetools/values.yaml` TOML content), so per the upgrade table the new default
  applies silently: absent/absent → `true` [S1]. No deprecation warning fires (that needs
  the old key present).
- Startup-cost mitigation shipped in the same release: #1730 evaluates the filters
  concurrently under a startup budget [S3].
- Effect is a tools/list surface change, not a crash risk — matches plan risk line and
  keeps Q5's report-only posture (owner-owned config; no repo action).

### Security

- **GHSA-xq9m-mrj7-jv98** ("Kiali Toolset Status Probes can leak Bearer Token", Moderate
  6.8, CWE-319/CWE-918): affects `>= 0.1.0, <= 0.1.1`, **patched in 0.1.2** (#1618)
  [S5]. The lab jumped v0.0.69 → v0.2.0 directly and **never ran a vulnerable version**;
  separately, the lab's TOML enables no toolsets (default `config` + `core` only [S2]),
  so the kiali toolset — the advisory's precondition — is not enabled. Net: the bump is a
  security IMPROVEMENT (lands the #1618 fix + #1617/#1618 denied-resources hardening).
- No other advisories exist for this repo (the advisories page shows exactly this one) [S5].

### Notable non-breaking changes in range (for the PR comment)

v0.1.x: `opt_in_tools` config (v0.1.3 #1597), `api_resources_list` tool (v0.1.2 #1395),
`--config -` stdin support (v0.1.1 #1510), TLS-settings-at-TOML-root helm fix (v0.1.2
#1589), metrics UTF-8 sanitization (v0.1.2 #1586), bearer-token context fix (v0.1.2
#1583), structured Status on resource-tool errors (v0.1.3 #1512). v0.2.0: opt-in
toolsets only (alert-rule/silence management #1621, korrel8r #1643, Kiali namespaces
allowlist #1638, kubevirt run policy #1655) — inert unless toolsets are configured. No
removals touch the lab's surface.

## Round 3 — post-merge fleet runtime health (readonly k8s MCP, 8 clusters)

Snapshot 2026-12-16 ~04:45 UTC (~37 h post-merge):

- `mcp-kubernetes-readonly` and `mcp-kubernetes-admin` pods: **Running, Ready 1/1 on all
  8 clusters** (dev, gpu, grow, home, infra, media, monitoring, proxy-local), namespace
  `default` [S6]. New-generation pod age (37 h) matches the merge-time ArgoCD rollout.
- **Image confirmed v0.2.0** on the live pod: gpu `mcp-kubernetes-readonly-0`
  (`creationTimestamp 2026-12-14T15:26:41Z` = merge time) runs
  `kubernetes-mcp-server:v0.2.0` (digest sha256:2435ffc7…) [S6].
- **Logs clean**: only WARNs are the pre-existing posture lines (listening on all
  interfaces without TLS/auth — OIDC disabled by design in the chart since 2026-09;
  ToolHive proxy origin-validation/no-auth warnings). No panics, no fatal, no unknown-key
  startup failures, no config-load errors [S6].
- Transient ERROR burst in proxy-local readonly at 2026-12-14 15:28 UTC
  (`dial …:8080 connection refused`) = merge-time rollout race (proxy up before the
  server); "workload started successfully" 2 s later [S6]. Benign.
- **Restart note (watch, not a blocker):** dev + gpu readonly pods each restarted around
  2026-12-15 16:28–16:29 UTC (gpu exit 255 "Unknown", dev exit 0 "Completed"; same
  minutes on two clusters suggests a shared node/operator event), all now Running 1/1
  with clean post-restart logs; the other 6 clusters show 0 restarts. Not a crashloop
  (4–15 cumulative restarts over 37 h, steady state healthy). Owner-visible watch item.
- Adjacent (NOT this dep): gpu `mcp-wekan-{readonly,admin}` are in CrashLoopBackOff
  (1200+ restarts) — the lab's own wekan-mcp container image, unrelated to
  kubernetes-mcp-server. Recorded here so it is not mistaken for bump fallout; deserves
  its own card if not already tracked.

## Contradictions / corrections to the plan

- **Stale-pin count (minor, strengthens C02):** the plan cites ONE stale test line
  (`hivetools-kubernetes-mcp-toml.sh:418`, `PIN`). There are **TWO** in that file:
  `:418` (`PIN = …:v0.0.69`, t5 asserts rendered image == PIN) and `:585`
  (`EXPECT_IMAGE = IMG + ':v0.0.69'`, the repo-wide sweep test). C02 must re-pin both,
  plus `skills/helm-chart-creation/references/mcp-servers.md:397` ("The pin stays
  `v0.0.69`" — now false; the same bullet's floor guidance "do not fix the floor down to
  v0.0.68" remains TRUE and must survive the edit). No other `v0.0.69` pins exist outside
  tests/docs/plan-history (repo-wide grep, excluding plans/storm-runs).
- Everything else in the plan's verified-facts list was independently re-confirmed
  (merged commit + 2-line diff, sourceUrl rule provenance, TOML schema compat, target-compat
  default-on, floor rule unaffected).

## Implications for the plan

1. **No renovate.json chunk** — Q4 resolved "none"; the plan already scoped it that way.
2. **C02 scope grows by one line**: two test pins (`:418`, `:585`), not one; doc edit must
   preserve the still-true floor guidance. Suite commands unchanged.
3. **C01 PR-comment content is fully sourced**: Round 1 (releases-as-changelog, rule
   works, no config gap), Round 2 (compat analysis + advisory-skipped + target-compat
   default-on report), fleet-health green verdict.
4. **Verdict to publish: SOUND** (retrospective soundness — merged bump is correct; no
   config changes; security-positive). Owner watch items: dev/gpu restart blip, gpu
   wekan-mcp crashloop (adjacent).
5. No plan-changing contradiction found; Q1–Q5 best-guesses all held.

## Sources

- [S1] `docs/configuration-changes.md` @ v0.2.0 —
  https://raw.githubusercontent.com/containers/kubernetes-mcp-server/v0.2.0/docs/configuration-changes.md
  (fetched 2026-12-16): dropped-CLI-flag table, unknown-keys law, vectors table
  (port/stateless/read_only valid), env renames, "Upgrading from 0.1.z" default-on section.
- [S2] GitHub repo root + README —
  https://github.com/containers/kubernetes-mcp-server (fetched 2026-12-16): no CHANGELOG
  file at root; default toolsets = config + core (✓ column).
- [S3] GitHub Releases page —
  https://github.com/containers/kubernetes-mcp-server/releases (fetched 2026-12-16):
  v0.2.0 (Dec 7, 9d0816d), v0.1.3 (Nov 13), v0.1.2 (Nov 4), v0.1.1/v0.1.0 (Oct 29);
  bodies match PR #41's embedded notes verbatim.
- [S4] Local git: `git show e8aa560bb` (merged PR #41 body + 2-line diff),
  `git log -S` provenance (4afd0c037 cf-166 #279 ancestor of e8aa560bb, 14:31 vs 15:21
  UTC 2026-12-14), renovate.json:291-295 (floor rule), :506-515 (sourceUrl rule).
- [S5] GHSA-xq9m-mrj7-jv98 —
  https://github.com/containers/kubernetes-mcp-server/security/advisories/GHSA-xq9m-mrj7-jv98
  (fetched 2026-12-16): Moderate 6.8, affected >= 0.1.0 <= 0.1.1, patched 0.1.2 (#1618),
  kiali-toolset precondition; advisories tab shows no others.
- [S6] readonly-kubernetes MCP across 8 clusters (2026-12-16 ~04:40–04:45 UTC):
  pods_list name-filter sweep, pods_log samples (gpu/dev/proxy-local readonly),
  resources_get on gpu `mcp-kubernetes-readonly-0` (image v0.2.0, lastState, restart
  reasons).

## Open questions (for coord — none blocking)

- Q6 (watch): dev+gpu restart blip at 2026-12-15 ~16:29 UTC — worth an owner glance
  (node event?), currently healthy; not plan-blocking.
- Q7 (adjacent): gpu `mcp-wekan-*` CrashLoopBackOff — separate concern, separate card
  candidate; out of this ticket's scope.