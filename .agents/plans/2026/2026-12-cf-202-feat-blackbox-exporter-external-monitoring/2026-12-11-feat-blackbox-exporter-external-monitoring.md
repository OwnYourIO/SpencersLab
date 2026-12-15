# PLAN: Blackbox exporter — external reachability monitoring for *.spencerslab.com

feature: 2026/2026-12-cf-202-feat-blackbox-exporter-external-monitoring
card: `CARD.yaml` — board run (AD-202). The card this run holds; coordinator-written at kickoff. Snapshot, never a freeze.

## Goal

Add a Prometheus **blackbox exporter** to the **proxy-local** cluster that probes every
`*.spencerslab.com` service **from outside the cluster** — through the proxy-remote public
edge (5.78.101.168) — tracking reachability (`probe_success`), HTTP status, response time
(`probe_duration_seconds`) and TLS cert expiry (`probe_ssl_earliest_cert_expiry`). A new
bjw-s app-template chart ships the exporter plus a **Probe CRD** (the blackbox-native scrape
object) and a **pod-scoped DNS override** that pins every probed host to the external edge so
the probe traverses the real external path, not the in-cluster one.

## Out of scope

- **No new PUBLIC ingress** for the exporter — its `/probe` endpoint stays cluster-internal
  (scraped in-cluster by proxy-local's Alloy; never exposed). Trio leg 3 is a **cluster-internal
  ingress** (OQ-4 answered: an Ingress NOT published to external-dns), not an omitted leg.
- **No cluster-wide DNS change** — the override is pod-scoped (`hostAliases` on the exporter
  pod only); no other pod's resolution is affected.
- **No cross-cluster scrape** — proxy-local's k8s-monitoring **Alloy** discovers the Probe,
  scrapes the exporter in-cluster, and remote-writes the probe metrics to the monitoring
  Prometheus (`prometheus.spencerslab.com/api/v1/write`). The monitoring Prometheus only
  stores/queries. (RESEARCH §1a — this is the binding data-path fact.)
- **No new Grafana dashboard** — the blackbox dashboard (gnetId **7587**) is already
  provisioned **twice** (`network.blackbox-exporter` + `default.blackbox-exporter`,
  `services/monitoring/prod/values.yaml:422,497`). The dashboard deliverable is satisfied by
  the existing provisioning; a post-deploy check confirms it renders the new series. A custom
  spencerslab.com-specific panel is an optional follow-up, not required by the card.
- **No secrets** — the exporter probes public HTTPS with no credentials: no `bitwardenIds`, no
  ExternalSecret, no `custom-values/` entry (the trio's custom-values leg exists only when the
  chart carries `OVERRIDE_VIA_CUSTOM_VALUES`).

## Design (settled by RESEARCH.md + EXPLORE.md; decisions recorded in DECISIONS.md)

- **Scrape shape — Probe CRD** (`monitoring.coreos.com/v1`, kind `Probe`). Blackbox-native,
  discovered **by default** by proxy-local's k8s-monitoring Alloy (`probes.enabled: true` in
  4.5.5), and it natively expands a target list (`staticConfig.static[]`). ServiceMonitor
  cannot fan out to N probe targets; ScrapeConfig discovery is OFF by default. (RESEARCH §1c.)
- **Probe object lives in the chart** (`charts/blackbox-exporter/templates/probe.yaml`, a
  parent-side template — common 5.0.1 has no native Probe class). The chart owns its scrape
  wiring, mirroring the `exporter-mikrotik` in-chart `serviceMonitor` precedent; one ArgoCD
  Application deploys workload + Probe atomically.
- **DNS route — A (`hostAliases`)**, pod-scoped (approved with the plan). `hostAliases` pins the
  enumerated probe hosts to `5.78.101.168`. Chosen over B (dnsConfig+dnsmasq sidecar: true wildcard
  but a sidecar + `dnsPolicy: None` failure surface) and C (probe-level: awkward per-target
  Host/SNI for HTTP). **OQ-3 interaction (owner chose auto-discovery):** with `targets.ingress`
  auto-discovery the Probe targets are dynamic, so the `hostAliases` list is a **static snapshot of
  the current hosts** (grounded from the live Ingress set, minus clusterBase) — it is the explicit
  pod-scoped pin for the current set, while any FUTURE auto-discovered host resolves to the same
  edge IP via public DNS (the `*.spencerslab.com` wildcard CNAME → 5.78.101.168), so the external
  path holds for new services without a hostAliases edit. Route B (dnsmasq wildcard) is the
  zero-drift alternative that pairs more naturally with auto-discovery — recorded in DECISIONS D2
  if the owner later wants every future target explicitly pinned.
- **Target list — `targets.ingress` auto-discovery** (OQ-3 answered). The Probe discovers the
  proxy-local Ingress objects (selector `external-dns: enabled`) and builds one target per
  host/path — no static target list, no target drift. The `clusterBase` hosts (`cluster`, `traefik`
  — `<name>.<clusterName>.spencerslab.com`, outside the `*.spencerslab.com` wildcard surface) are
  **excluded** (OQ clusterBase answered) via the ingress selector/relabeling. Dev confirms no
  proxy ingress uses a traefik path-regex (the path-regex gotcha, prometheus-operator #4629) — the
  proxy ingresses use a clean `path: /` (EXPLORE §2b), so it should not apply.
- **Module — one `http_2xx`** (http prober) covers the whole card on `https://` targets:
  health, status code, response time, and `probe_ssl_earliest_cert_expiry`. Hardened with
  `preferred_ip_protocol: ip4` (upstream default `ip6` would mis-probe an IPv4-only edge) and an
  explicit `timeout`. `ssl_expired`/`drop_2xx` are NOT upstream module names (RESEARCH
  corrections) — the chart defines `http_2xx` explicitly.
- **Image — `ghcr.io/prometheus/blackbox-exporter:v0.30.0`** (release 2026-12-05; **corrects
  RESEARCH's "latest v0.29.0"** — v0.29.1 2026-10-21 and v0.30.0 2026-12-05 shipped after the
  research snapshot; v0.30.0 is feature/security/bugfix with **no breaking module-config
  change**, verified against the GitHub release notes + ghcr tag list at planning time).
- **Alert rules — `PrometheusRule` in the monitoring cluster**
  (`services/monitoring/prod/templates/blackbox-alerts.yaml`): target-down
  (`probe_success == 0`) + cert-expiring-within-14-days
  (`probe_ssl_earliest_cert_expiry - time() < 14*86400`). The rules must ride the monitoring
  cluster (where the remote-written series + Alertmanager live); the monitoring Prometheus
  selects all rules (`ruleSelector: {}` + `…NilUsesHelmValues: false`). N = 14 (OQ-5 owner-confirmed).
- **Service name / prober.url** — release `proxy-local-blackbox-exporter` (serviceName-appName);
  app-template fullname logic renders the Service as `proxy-local-blackbox-exporter` (name is
  contained in the release name). The Probe's `prober.url` = `proxy-local-blackbox-exporter:9115`
  (same namespace); dev confirms the rendered Service name via `helm template`.

## Commands

Validation is repo-convention (no unit-test suite): `helm lint` + `helm template` + grep
checks. `helm` lives at `~/.local/bin` — `export PATH=$HOME/.local/bin:$PATH` first.

- deps: `helm dependency update charts/blackbox-exporter` (writes `Chart.lock`, app-template 5.0.1)
- lint: `helm lint charts/blackbox-exporter`
- render: `helm template blackbox-exporter charts/blackbox-exporter` — must succeed and contain
  **no `OVERRIDE_*` sentinel**; the rendered Probe + `hostAliases` + `blackbox.yml` ConfigMap are
  present and well-formed.
- trio grep: `grep -n "blackbox-exporter" services/proxy-local/prod/values.yaml` — the `charts:`
  entry (leg 2) exists. (Leg 3 is the chart-owned cluster-internal ingress template, not a
  `proxy.subdomains` entry — OQ-4; the `blackbox-exporter:` values block is optional, the hostAliases
  snapshot + Probe live in the chart.)
- sentinel 1:1: `grep -rn "OVERRIDE_VIA_CUSTOM_VALUES" charts/blackbox-exporter/` → **empty** (no
  secrets ⇒ no custom-values leg; the 1:1 rule is satisfied by absence on both sides).
- alerts: render the monitoring service and confirm the `PrometheusRule` + both alert expressions
  (exact command confirmed at implementation — the monitoring service renders via its appset;
  dev/review use a `helm template services/monitoring/prod` render with sentinel overrides or a
  standalone YAML check of `templates/blackbox-alerts.yaml`).

## Chunks

| id  | title                                          | size | wave | depends_on | why the dependency |
|-----|------------------------------------------------|------|------|------------|--------------------|
| C01 | blackbox-exporter chart + proxy-local trio     | M    | 1    | []         | — (core deliverable) |
| C02 | blackbox alert rules (monitoring PrometheusRule) | S  | 2    | [C01]      | the alerts query C01's remote-written probe metrics; the cert threshold N=14 (OQ-5 confirmed) |

## Wave order

1. **C01** — chart + trio (the exporter exists and is scraped). No deps.
2. **C02** — alert rules. Depends on C01 (operational: the alerts fire on C01's metrics; the
   dev/review of C02 reads C01's metric shapes). Code-independent of C01 (the PrometheusRule is a
   valid object on its own), so the dependency is operational, not a build break.

## Risks / assumptions

- **CoreDNS resolution of `*.spencerslab.com` inside the pod is unverified** (RESEARCH blind
  spot). The `hostAliases` override makes it moot for the probed hosts (they resolve to
  5.78.101.168 regardless of CoreDNS), but the owner-run `getent`/`nslookup` check (EXPLORE §7)
  confirms it post-deploy. Assumption: the override is sufficient; no cluster DNS change needed.
- **hostAliases snapshot drift (OQ-3 auto-discovery interaction)** — the Probe targets are
  auto-discovered (no target drift), but the `hostAliases` DNS-override list is a static snapshot of
  the current hosts. A NEW proxy-local service is auto-discovered as a probe target and resolves to
  the edge IP via public DNS (the `*.spencerslab.com` wildcard CNAME → 5.78.101.168), so the external
  path holds without a hostAliases edit; the snapshot only needs a refresh to make the pin explicit
  for the new host. The zero-drift alternative (Route B dnsmasq wildcard + auto-discovery) is
  recorded in DECISIONS Deferred if the owner later wants every future target explicitly pinned.
- **Remote-written series labels** — the alert expressions key off metric names
  (`probe_success`, `probe_ssl_earliest_cert_expiry`); the exact labels (instance/job) the Probe
  generates are confirmed against the live series post-deploy (dev/review adjust the selectors).
- **Probe CRD availability** — the Probe CRD is installed in proxy-local by the k8s-monitoring
  wrapper's `prometheus-operator-crds 32.0.2` dependency (already deployed — node-exporter pod
  present). The chart's Probe object applies cleanly; no CRD-install ordering risk.
- **Image tag** — v0.30.0 verified on ghcr + GitHub releases at planning time; dev re-confirms the
  tag resolves at implementation (repo image-pinning convention: look the tag up, never guess).

## Open questions — ANSWERED (batched plan-question round, 2026-12-11)

The owner answered the batched round; the plan is **APPROVED** with these answers applied
(OQ-3 and OQ-4 differ from the plan's recommendations — the owner's choices govern):

- **OQ-2 (coordination/owner) — YES.** The exporter adds **NO new public ingress** and probes the
  existing `*.spencerslab.com` hosts (the card's "ride the generic ingress work" = probe the
  existing proxy-local ingress surface).
- **OQ-3 (planning) — `targets.ingress` auto-discovery** (owner override of the static-list
  recommendation). The Probe auto-discovers the proxy-local Ingress objects; no static target list.
  See the DNS-route interaction note above (hostAliases is a static snapshot; future hosts resolve
  via public DNS).
- **OQ-4 (planning) — cluster-internal ingress** (owner override of the omit recommendation). Trio
  leg 3 is an Ingress **not published to external-dns** (reachable in-cluster only); `/probe` stays
  non-public.
- **OQ-5 (owner) — N = 14 days.** Cert-expiry alert fires when
  `probe_ssl_earliest_cert_expiry - time() < 14*86400`.
- **clusterBase — EXCLUDE.** The `cluster`/`traefik` clusterBase hosts are not in the probe set
  (outside the `*.spencerslab.com` wildcard surface).
- **Plan approval — APPROVED.** `plan_status: approved`; coord proceeds to agent-test, then C01 dev.
