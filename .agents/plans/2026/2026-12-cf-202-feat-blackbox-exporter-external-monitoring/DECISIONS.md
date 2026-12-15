# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|coord|human), decision, alternatives rejected, why.

## Conventions

- The chart is an **app-template bundle** (ANTI-HYBRID): all workload config nests under the
  `app-template:` key; no parent-side `templates/common.yaml` loader, no top-level
  `controllers:`/`service:`/`persistence:` at the chart root, no `catalogVersion`. Permitted at
  the root: `domain:`, `app-template:`, and the chart's own auxiliary root values (the `probe:`
  block). Parent-side templates are allowed for non-app-template objects (the Probe CRD, secrets,
  PVCs) — `templates/probe.yaml` is such a template.
- New chart `version:` is the current calendar stamp `2026.12.1` (brand-new chart; the build lane
  owns subsequent bumps — never hand-bump).
- No secrets ⇒ no `bitwardenIds`, no ExternalSecret, no `custom-values/` entry (the trio's
  custom-values leg exists only when the chart carries `OVERRIDE_VIA_CUSTOM_VALUES`).

## Decisions

- 2026-12-11 plan: **Scrape shape = Probe CRD** (`monitoring.coreos.com/v1`, kind `Probe`), placed
  in proxy-local and consumed by proxy-local's k8s-monitoring Alloy, which remote-writes the probe
  metrics to the monitoring Prometheus. Rejected: ServiceMonitor (default-discovered but cannot fan
  out to N probe targets — endpoint-scoped); ScrapeConfig (works only after flipping
  `prometheusOperatorObjects.scrapeConfigs.enabled: true`, and the repo's mktxp ScrapeConfig is
  consumed by the monitoring Prometheus's own selector, a different mechanism — not a true Alloy-side
  precedent). Why: the Probe is blackbox-native, discovered by default (`probes.enabled: true` in
  k8s-monitoring 4.5.5), and natively expands a target list (RESEARCH §1c).
- 2026-12-11 plan: **Probe object lives in the chart** (`charts/blackbox-exporter/templates/probe.yaml`,
  parent-side template — common 5.0.1 has no native Probe class). Rejected: service-umbrella template
  (`services/proxy-local/prod/templates/`) — splits the scrape wiring from the workload it scrapes.
  Why: the chart owns its scrape wiring (exporter-mikrotik in-chart `serviceMonitor` precedent); one
  ArgoCD Application deploys workload + Probe atomically.
- 2026-12-11 plan: **DNS route = A (`hostAliases`)**, pod-scoped. The host list lives once at
  `app-template.defaultPodOptions.hostAliases[0].hostnames`; the Probe template derives its
  `staticConfig.static[]` targets from that same list (single source of truth). Rejected: B
  (dnsConfig + dnsmasq sidecar — true wildcard but adds a sidecar container + `dnsPolicy: None`
  failure surface; kept as the documented zero-drift alternative); C (probe-level override — awkward
  per-target Host/SNI for the http prober). Why: simplest, no sidecar, one list feeds DNS + targets,
  satisfies the card's pod-scoped constraint. NOTE: app-template subcharts cannot see top-level
  values, so the host list must live in the app-template subtree (not a root `probe.hosts` key) —
  the Probe template reads it from there.
- 2026-12-11 plan: **Target list = static** (`staticConfig.static[]`), the proxy-local Ingress hosts
  minus the `clusterBase` ones. Rejected: `targets.ingress` auto-discovery — with Route A the host
  list must be enumerated for the DNS override anyway, so auto-discovery does not remove the drift
  and it adds the clusterBase/path-regex gotchas (RESEARCH §1e). Why: one enumerated list, two
  consumers; drift is a single values edit per new service (the trio ritual carries it). OQ-3 confirms.
- 2026-12-11 plan: **clusterBase hosts excluded** from the probe set (`cluster`, `traefik` render as
  `<name>.<clusterName>.spencerslab.com` — outside the `*.spencerslab.com` wildcard surface the card
  targets; not public edge hosts). OQ (clusterBase) confirms.
- 2026-12-11 plan: **Module = one `http_2xx`** (http prober) with `preferred_ip_protocol: ip4` +
  explicit `timeout`. Rejected: importing `ssl_expired`/`drop_2xx` (NOT upstream module names —
  RESEARCH corrections); a separate `tls_connect` module (only needed for non-HTTP targets; the whole
  target set is HTTP(S)). Why: the http prober on `https://` targets emits `probe_success`,
  `probe_http_status_code`, `probe_duration_seconds` AND `probe_ssl_earliest_cert_expiry` — one module
  covers the whole card (RESEARCH §2c).
- 2026-12-11 plan: **Image = `ghcr.io/prometheus/blackbox-exporter:v0.30.0`** (release 2026-12-05).
  **Corrects RESEARCH.md's "latest v0.29.0"** — v0.29.1 (2026-10-21) and v0.30.0 (2026-12-05) shipped
  after the research snapshot; v0.30.0 is feature/security/bugfix with NO breaking module-config
  change (verified against the GitHub release notes + the ghcr tag list at planning time). Why: repo
  convention pins the newest published version tag; the module config schema is stable across
  0.28→0.29→0.30.
- 2026-12-11 plan: **Alert rules = `PrometheusRule` in the monitoring cluster**
  (`services/monitoring/prod/templates/blackbox-alerts.yaml`): target-down (`probe_success == 0`) +
  cert-expiring-within-N-days (`probe_ssl_earliest_cert_expiry - time() < N*86400`). Rejected:
  placing the rules in the blackbox-exporter chart (proxy-local) — proxy-local has no Prometheus to
  evaluate them (Alloy only scrapes + remote-writes); the rules must ride the monitoring cluster where
  the remote-written series + Alertmanager live. Why: the monitoring Prometheus selects all rules
  (`ruleSelector: {}` + `…NilUsesHelmValues: false`). N is OQ-5 (owner; recommendation N=14).
- 2026-12-11 plan: **No new Grafana dashboard** — gnetId 7587 ("Prometheus Blackbox Exporter") is
  already provisioned twice (`network.blackbox-exporter` + `default.blackbox-exporter`,
  `services/monitoring/prod/values.yaml:422,497`). The card's "dashboard/panel additions" deliverable
  is satisfied by the existing provisioning; a post-deploy check confirms it renders the new series.
  A custom spencerslab.com-specific panel is an optional follow-up, not required.
- 2026-12-11 plan: **Trio leg 3 (proxy values entry) omitted** — the exporter is an internal metrics
  workload; `/probe` must not be public. Rejected: a public proxy entry (exposes `/probe`); a
  cluster-internal ingress (unnecessary — Alloy scrapes the exporter via its Service in-cluster, no
  ingress needed). Why: the documented internal-exporter exception to the trio rule (exporter-mikrotik
  precedent — no proxy subdomain). OQ-4 confirms (the card literally asks for a proxy entry, so this
  is flagged for the owner).
- 2026-12-11 plan: **Chunking = 2 chunks** — C01 (chart + proxy-local trio, M, wave 1) and C02
  (alert rules, S, wave 2, depends_on C01). Rejected: one chunk (crosses two subsystems — proxy-local
  + monitoring — with a clean reviewability boundary between them); three chunks (the trio is an S task
  coupled to the chart — splitting it would mint a chunk a single S task could have joined). Why: one
  subsystem per chunk; C02's dependency on C01 is operational (the alerts fire on C01's metrics), not a
  build break.

## Deferred

- 2026-12-12 coord (from C01 round-2 review, non-blocking): `templates/probe.yaml:48-49` comment says
  the scifi.farm drop matches "any subdomain" — relabel engines fully-anchor regexes
  (`^(?s:regex)$`), so it matches the apex `scifi.farm` ± port only; inert today (the proxy-local
  `domain:` override yields whole hostnames — no scifi.farm subdomain target can exist). Follow-up:
  correct the comment or broaden to `(.+\.)?scifi\.farm(:[0-9]+)?$`.

- Custom spencerslab.com-specific Grafana panel/dashboard (optional follow-up; the generic gnetId 7587
  already renders the probe metrics).
- Route B (dnsConfig + dnsmasq wildcard) zero-drift upgrade path, if the owner prefers auto-discovery
  + true wildcard over the static-list simplicity (would revisit the DNS route + OQ-3 together).
- Scraping the exporter's own `/metrics` (operational health) as a second target — optional; the card
  is about probe results (RESEARCH open question, low priority).

## Owner answers — batched plan-question round (2026-12-11)

The owner answered the batched round and **approved the plan**. Two answers override the plan's
recommendations; the owner's choices govern (append-only — the earlier plan-side decisions above
stand as the recommendation record, these supersede them where they conflict):

- 2026-12-11 human (OQ-2): **YES — no new public ingress.** The exporter probes the existing
  `*.spencerslab.com` hosts; it adds no public ingress of its own. (Matches the plan recommendation.)
- 2026-12-11 human (OQ-3): **`targets.ingress` auto-discovery** — OVERRIDES the plan's static-list
  recommendation. The Probe auto-discovers the proxy-local Ingress objects (selector
  `external-dns: enabled`); no static target list. Consequence recorded: with Route A `hostAliases`
  the DNS-override list is a **static snapshot of the current hosts** (the explicit pod-scoped pin),
  while future auto-discovered hosts resolve to the same edge IP via public DNS (the wildcard CNAME)
  — so the external path holds for new services without a hostAliases edit. The zero-drift Route B
  (dnsmasq wildcard) remains the Deferred alternative if the owner later wants every future target
  explicitly pinned.
- 2026-12-11 human (OQ-4): **cluster-internal ingress** — OVERRIDES the plan's omit-leg-3
  recommendation. Trio leg 3 is an Ingress **not published to external-dns** (in-cluster only);
  `/probe` stays non-public. Implementation: a chart-owned `templates/ingress.yaml` (or service
  template) rendering an Ingress WITHOUT the `external-dns: enabled` label / target annotation — the
  proxy-local `proxy.subdomains` mechanism always publishes (its label is unconditional), so leg 3 is
  NOT a `proxy.subdomains` entry. Dev grounds the in-cluster hostname.
- 2026-12-11 human (OQ-5): **N = 14 days.** Cert-expiry alert:
  `probe_ssl_earliest_cert_expiry - time() < 14*86400`. (Matches the plan recommendation.)
- 2026-12-11 human (clusterBase): **EXCLUDE** the `cluster`/`traefik` clusterBase hosts from the probe
  set. (Matches the plan recommendation.)
- 2026-12-11 human (approval): **APPROVED.** `plan_status: approved`. Coord proceeds to agent-test
  (writes C01/C02 test files), then C01 dev.

## Owner rulings — Final Review stop (2026-12-12)

- 2026-12-12 human (scope, scifi.farm): **EXCLUDE scifi.farm — strict `*.spencerslab.com` scope.**
  The Probe set and the hostAliases snapshot drop every scifi.farm host (drop relabelingConfig +
  removal from hostAliases) — C01 fix round 2. Why: the card's scope is `*.spencerslab.com`; a
  non-scope host firing BlackboxProbeTargetDown would page for something the card never asked to
  monitor.
- 2026-12-12 human (Final Review + Deployment): **APPROVED**, with explicit directive: pull `main`
  into the ticket branch (it moved along), then **push the branch and create the PR** — the explicit
  user request the `pipeline-push-pr` contract requires; merge stays owner-owned.
- 2026-12-12 coord (registry hygiene): second RUN SUPERSEDED after the HITL Form wait — the takeover
  row had vanished from the registry. Owner's explicit continue directive is the sanctioned answer
  (never a second question); re-registered fresh under the same card + session,
  setId 6fa02ff7-b2b0-4f05-a80b-3d63dee547b0.
