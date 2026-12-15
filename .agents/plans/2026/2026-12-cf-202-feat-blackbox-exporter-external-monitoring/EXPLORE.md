# EXPLORE.md — cf-202 blackbox exporter (external monitoring)

- **Ticket:** AD-202 · `cf-202-feat-blackbox-exporter-external-monitoring`
- **Role:** `agent-explore` (read-only scout). Nothing here is a decision — routes, shapes and
  placement are grounded for `agent-plan` to choose.
- **Date grounded:** 2026-12-11 (DNS + MCP probes + repo reads all same-day unless dated otherwise).
- **Worktree:** `/home/coder/SpencersLab/.agents/worktrees/cf-202-feat-blackbox-exporter-external-monitoring`
  (branch off main). Every claim below carries the file path / MCP call / resolver it came from.

---

## 1. DNS re-resolution — the owner IP still holds (do NOT trust the card literal; it was re-checked)

Resolver: Google DNS-over-HTTPS (`https://dns.google/resolve?name=<host>&type=A`), 2026-12-11.

| Host | Answer | Reading |
|---|---|---|
| `proxy-remote.spencerslab.com` | **A 5.78.101.168** (TTL 300) | Owner-supplied value **still holds** — has not moved. |
| `llama.spencerslab.com` | CNAME `proxy-remote.spencerslab.com` → A 5.78.101.168 | Wildcard subdomains CNAME to proxy-remote. |
| `graphs.spencerslab.com` | CNAME `proxy-remote.spencerslab.com` → A 5.78.101.168 | Same (public Grafana host). |
| `spencerslab.com` (apex) | A 75.2.60.5, 99.83.231.61 (TTL 138) | **AWS Global Accelerator — a DIFFERENT IP.** The apex is not the probe target; do not conflate. |
| `grafana.spencerslab.com` | **NXDOMAIN** (Status 3) | Not a published name; the public Grafana host is `graphs.spencerslab.com`. |

**Conclusion:** `*.spencerslab.com` is a CNAME wildcard → `proxy-remote.spencerslab.com` → **5.78.101.168**.
The card's literal is current. The DNS override target (5.78.101.168) is the proxy-remote edge's public IP.

**External path is live (verified from the workspace, not from inside a cluster):**
`webfetch https://llama.spencerslab.com/ui/` → body `llama-swap` (the gpu llama-swap router page).
This proves workspace → DNS → 5.78.101.168 → proxy-remote edge → autossh tunnel → proxy-local traefik →
gpu service all serve today. It is a *different vantage point* than the in-cluster probe (see §7).

---

## 2. Repo layout grounding

### 2a. Chart skeleton (bjw-s app-template)

- **Library pin:** every chart depends on bjw-s **`app-template` v5.0.1** from
  `https://bjw-s-labs.github.io/helm-charts/` — evidence `charts/qdrant/Chart.yaml:5-8`,
  `charts/exporter-mikrotik/Chart.yaml:5-8`. app-template 5.0.1 itself depends on **common 5.0.1**
  (extracted `app-template/Chart.yaml`: `dependencies: [{name: common, version: 5.0.1}]`).
- **The library is NOT vendored in-repo.** No `charts/` subdirectory under any chart
  (`charts/qdrant` holds only `templates/`, `Chart.lock`, `Chart.yaml`, `values.yaml`). It is pulled at
  deploy time (`helm dependency update` → `Chart.lock`). A cached copy of the exact pinned version lives at
  `~/.cache/helm/repository/app-template-5.0.1.tgz` (used in §6 to read the authoritative schema).
- **Chart skeleton** (simplest reference `charts/qdrant`):
  - `Chart.yaml` — `apiVersion: v2`, `name`, `version: 2026.12.1` (calendar stamp — set by the build lane,
    never hand-bumped), `appVersion`, `dependencies: [app-template 5.0.1]`.
  - `values.yaml` — `bitwardenIds: {<name>: OVERRIDE_VIA_CUSTOM_VALUES}` (only when secrets exist),
    `domain: OVERRIDE_VIA_APPSET`, then **everything under `app-template:`** (`global.nameOverride`,
    `controllers`, `service`, `persistence`).
  - `templates/` — `secret-<name>.yaml` (ExternalSecret), `pvc-<name>-default.yaml` (if storage).
- **Repo idiom (ANTI-HYBRID, from `helm-chart-creation` skill + qdrant/exporter-mikrotik values):** all
  workload config nests under the `app-template:` key. Never a parent-side `templates/common.yaml` loader,
  never top-level `controllers:`/`service:`/`persistence:` at the chart root, never `catalogVersion`.
  Permitted at the chart root: `domain:`, `bitwardenIds:`, `app-template:`, and the chart's own auxiliary
  root values.
- **Closest analog chart for this ticket: `charts/exporter-mikrotik`** — a monitoring exporter: single
  container + `configMaps` + an **in-chart `serviceMonitor:`** block + one `secret-*.yaml` template. This is
  the shape a `charts/blackbox-exporter` would follow (minus the secret, see §2d).

### 2b. `services/proxy-local/` (the target cluster)

- Path `services/proxy-local/prod/`: `Chart.yaml`, `Chart.lock`, `values.yaml`, `templates/`.
- `templates/`: `appset.yaml` (service umbrella ApplicationSet — `serviceName: proxy-local`,
  `baseChartVersion: 1.0.202`), `proxy/{proxy-ingress,proxy-ingress-local,proxy-ingress-sso,proxy-middleware,proxy-service}.yaml`,
  four `pvc-*.yaml`, `secret-autossh.yaml`.
- `values.yaml` shape:
  - `charts:` map — the ApplicationSet values entries (leg 2 of the trio): `external-secrets-bitwarden`,
    `k8s-monitoring`, `external-secrets-bitwarden-kube-system`, `seaweedfs-csi-driver`, `traefik`, `smtp-relay`.
  - `proxy.subdomains:` map — the proxy values entries (leg 3): each key renders an Ingress + an ExternalName
    Service. Examples: `graphs: {target: grafana}`, `llama: {target: gpu, …}`,
    `cluster: {clusterBase: true, service: argocd-server, port: 80}`,
    `traefik: {clusterBase: true, namespace: kube-system, service: traefik, port: 80}`.
  - `external-dns-external:` — cloudflare provider, `annotationPrefix: external-dns.alpha.kubernetes.io/`,
    `policy: sync`, `sources: [ingress, crd]`, `txtPrefix: k8s.proxy-local`, `serviceMonitor.enabled: true`.
  - `autossh:` — the external tunnel: `SSH_REMOTE_HOST: proxy-remote.spencerslab.com`, `SSH_REMOTE_PORT: 2222`,
    `SSH_TUNNEL_PORT: 443`, `SSH_TARGET_HOST: traefik.kube-system`, `SSH_TARGET_PORT: 443`.
  - Inline app-template service blocks (qbittorrent, backup-gpu-qbittorrent, pinchflat, metube) — proxy-local
    also carries a few services inline rather than as separate charts.
- `proxy/proxy-ingress.yaml` — renders one Ingress per `proxy.subdomains` key; sets
  `external-dns.alpha.kubernetes.io/target: "proxy-remote.{{ $.Values.domain }}"` (line 43) and traefik
  middlewares (crowdsec entrypoint + userAuth/SSO). `proxy/proxy-service.yaml` — renders an ExternalName
  Service `<name>-service` → `<target>.<domain>:443`.
- **External path (grounded):** public DNS `*.spencerslab.com` → `proxy-remote.spencerslab.com` (5.78.101.168)
  → proxy-remote zerotrust edge → autossh tunnel (SSH :2222, remote-forward :443) → proxy-local traefik
  (internal LB 10.0.77.54) → owning cluster/service. Source: `services/proxy-local/prod/values.yaml` (autossh +
  external-dns), `helm-chart-creation` `references/proxying.md` summary, §5 MCP probe.

### 2c. `services/monitoring/` (the existing Prometheus/Grafana stack)

- Path `services/monitoring/prod/`: `Chart.yaml`, `values.yaml`, `templates/`.
- `templates/`: `appset.yaml`, `configmap-alloy-external-{config,setup}.yaml`,
  `exporter-mikrotik-scrape-config.yaml`, `generic-ingress.yaml`, `mailcow-exporter-deployment.yaml`,
  `secret-grafana-sso.yaml`, `secret-mailcow-api-key.yaml`, `self-monitor.yaml`.
- **The stack** (`values.yaml` `charts:`):
  - **Prometheus** = `kube-prometheus-stack` **78.1.0** (`prometheus-community.github.io/helm-charts`).
  - **Collectors** = `k8s-monitoring` wrapper chart → grafana/`k8s-monitoring` **4.5.5** +
    `prometheus-operator-crds` 32.0.2 (`charts/k8s-monitoring/Chart.yaml:5-16`).
  - **Grafana** = `grafana` **10.1.0** (`grafana.github.io/helm-charts`); **Loki**; `exporter-mikrotik` 1.0.24;
    `smtp-relay`; `external-secrets-bitwarden`.
- **Prometheus spec** (`values.yaml:92-115`): `retention: 7d`, `enableRemoteWriteReceiver: true`,
  `scrapeConfigSelector.matchLabels: {prometheus: system-monitoring-prometheus}`,
  `podMonitorSelector: {}` + `podMonitorSelectorNilUsesHelmValues: false`, `ruleSelector: {}` + `…false`,
  `serviceMonitorSelector: {}` + `…false`, `storageSpec` 50Gi. (Empty selectors + NilUsesHelmValues:false =
  Prometheus selects ALL ServiceMonitors/PodMonitors/Rules in all namespaces; ScrapeConfigs are gated by label.)
- **k8s-monitoring** (`charts/k8s-monitoring/values.yaml`): destinations `prometheus` →
  `https://prometheus.spencerslab.com/api/v1/write` (remote-write) and `loki` →
  `https://loki.spencerslab.com/loki/api/v1/push`; `annotationAutodiscovery.enabled: true` (the D-8 pod-annotation
  scrape); `prometheusOperatorObjects.enabled: true` (discovers ServiceMonitor/PodMonitor/Probe — see §5c);
  collectors `alloy-metrics` (statefulset) / `alloy-singleton` / `alloy-logs` (daemonset).
- **Grafana dashboards** are provisioned via `grafana.dashboards.<folder>.<name>` entries
  (`gnetId`/`revision`/`datasource`, or `url`, or inline `json`). Dashboard providers: default, its-alive,
  data, kubernetes, network, storage, system, logs, inference (`values.yaml:197-274`).
  - **The blackbox-exporter dashboard is ALREADY provisioned — twice:**
    `network.blackbox-exporter` (`values.yaml:422-426`) and `default.blackbox-exporter` (`values.yaml:497-501`),
    both `gnetId: 7587` ("Prometheus Blackbox Exporter"), `revision: 3`, `datasource: Prometheus`.
    **The dashboard side is ready; the exporter, scrape wiring, probe targets and alerts are all new.**
  - Grafana datasources (`values.yaml:275-298`): Prometheus uid `prometheus` →
    `http://monitoring-kube-prometheus-prometheus.default:9090`; Alertmanager; Loki.
- **Scrape-wiring shapes present in-repo** (planning will copy one — see §5c for the blackbox-specific fit):
  - **ServiceMonitor** (in-chart, `charts/exporter-mikrotik/values.yaml:173-183`): `endpoints: [{port: "49090",
    path: /metrics, interval: 1m, scrapeTimeout: 1m}]`, `jobLabel`, `selector.matchLabels`, label
    `prometheus: system-monitoring-prometheus`. Live object confirmed via MCP (§5b).
  - **ScrapeConfig** (service template, `services/monitoring/prod/templates/exporter-mikrotik-scrape-config.yaml`):
    labels `{prometheus: system-monitoring-prometheus, release: prom}`, `staticConfigs.targets:
    [monitoring-exporter-mikrotik:49090]`, `params: {host: [Switch]}`. This is the closest shape to a blackbox
    scrape (static target + params) but **lacks the `/probe` path + `module` param + relabelings** blackbox needs.
  - **annotationAutodiscovery (D-8)** — pod annotations `k8s.grafana.com/scrape` + `k8s.grafana.com/metrics.portNumber`
    (vllm/radiance/audio-ad-detection). Scrapes `/metrics` only — **cannot** generate blackbox probe results
    (those require a `/probe` scrape with params; see §5c).
- **Alert rules:** no PrometheusRule templates found under `services/monitoring/prod/templates/` (the 14
  ServiceMonitors are kube-prometheus-stack defaults + exporter-mikrotik + prometheus-self; no blackbox rules).
  Alert rules for this ticket would be new `PrometheusRule` objects (selected by the empty `ruleSelector: {}`).

### 2d. `custom-values/` (the `OVERRIDE_VIA_CUSTOM_VALUES` pattern)

- `custom-values/proxy-local/prod-values.yaml`: top-level `bitwardenIds` (autossh-secret,
  cert-manager-solver-token, argocd-sso-secret), `base.bitwardenIds`, `smtp-relay.bitwardenIds`,
  `traefik.bitwardenIds` (crowdsec/traefik-sso/traefik-mqtt), `authRealm`, `hivetools.bitwardenIds`.
- `custom-values/monitoring/prod-values.yaml`: `bitwardenIds`, `smtp-relay`, `base`, `loki.bitwardenIds`
  (loki-s3), **`exporter-mikrotik.bitwardenIds.exporter-mikrotik: 87082494-47f1-4efc-926e-b1df016b9428`** —
  this resolves the chart's `bitwardenIds.mikrotik: OVERRIDE_NEEDED` sentinel
  (`charts/exporter-mikrotik/values.yaml:1-2`), and `hivetools`.
- **Pattern:** chart `values.yaml` carries `bitwardenIds.<name>: OVERRIDE_VIA_CUSTOM_VALUES`; the category's
  `custom-values/<category>/prod-values.yaml` carries `<chart>: {bitwardenIds: {<name>: <real-UUID>}}` — matched
  1:1. **A blackbox exporter probing public HTTPS needs no secrets** → no `bitwardenIds` → **no custom-values
  entry** (trio rule: the custom-values leg exists only when the chart has `OVERRIDE_VIA_CUSTOM_VALUES`).

### 2e. The service trio rule — grounded on a live example

- **Leg 1 (chart):** `charts/<name>/` (Chart.yaml + values.yaml + templates/).
- **Leg 2 (ApplicationSet values entry):** a `charts:` entry in `services/<category>/prod/values.yaml`.
  Rendered into one Application per key by `charts/base/templates/appset-charts.yaml` (Application named
  `<serviceName>-<appName>`; per-cluster opt-out via `charts.<name>.enabled: false`, line 17-19).
- **Leg 3 (proxy values entry):** `proxy.subdomains.<name>` (proxy-local) / `ingress.subdomains.<name>` (other
  categories), rendered by `proxy-ingress.yaml` / `generic-ingress.yaml`. **Conditional on public exposure** —
  the closest analog (exporter-mikrotik, an internal exporter) has **no** proxy subdomain.
- **custom-values leg:** only when the chart carries `OVERRIDE_VIA_CUSTOM_VALUES` secrets (§2d).
- **Freshest worked example — the ai-router trio:** commit `c733096b8` ("feat(ai-router): C03 service trio +
  proxy-local leg", card AD-179 `cf-179-feat-implement-litellm`, 2026-12-09) touched exactly
  `custom-values/gpu/prod-values.yaml` (+10), `services/gpu/prod/values.yaml` (+29 — `charts:` key + gpu ingress
  subdomain), `services/proxy-local/prod/values.yaml` (+14 — the hub entry, API-only: crowdsec + user-allowlist,
  deliberately no SSO). This is the current template for "new service + proxy-local leg".

---

## 3. Existing blackbox / probe / exporter work — none; the dashboard is the only head start

- Repo-wide grep `blackbox|black-box|probe_success|/probe` → **no blackbox exporter chart, deployment,
  ServiceMonitor, ScrapeConfig or Probe anywhere.** The only hits are the two Grafana dashboard entries
  (`services/monitoring/prod/values.yaml:422,497`) and unrelated plan-file prose.
- Monitoring cluster has **14 ServiceMonitors** (exporter-mikrotik, grafana, kube-prometheus-* ×11,
  prometheus-self) and **2 ScrapeConfigs** (mailcow, mktxp) — none blackbox (§5b MCP).
- proxy-local has **no** blackbox/probe/exporter pod (only `proxy-local-k8s-monitoring-node-exporter-*`) (§5a MCP).
- **`feat-gpu-hw-exporters` branch** (unmerged; `git diff main...feat-gpu-hw-exporters` = 5196 insertions):
  GPU *hardware* metrics (vendored `amd-metrics-exporter` manifests pinned v1.5.4, external-Alloy keep-regex
  `+= node_hwmon_.*, node_rapl_.*`). **Not blackbox / not external probing** — but it is recent exporter work and
  shows the repo's exporter-addition pattern (service templates + Alloy config). Ticket folder
  `.agents/plans/2026/2026-12-feat-gpu-hw-exporters/` (EXPLORE/RESEARCH/DECISIONS) is on that branch, not main.
- **"The generic ingress work in proxy-local"** (card): no ticket named "generic ingress" exists under
  `.agents/plans/` for proxy-local. The `generic-ingress.yaml` / `proxy-ingress.yaml` template family IS the
  generic-ingress mechanism, and the freshest proxy-local leg is the ai-router trio (§2e). **Reading:** the card's
  "ride the generic ingress work, don't fork a parallel ingress path" means the blackbox exporter is an
  **internal metrics workload (no new public ingress)** whose probe targets are the existing external hosts that
  proxy-local/proxy-remote already serve. Flagged as an open question (§8 OQ-2) in case a specific in-flight
  ticket was intended.

---

## 4. (merged into §2/§5 — see below)

## 5. Cluster grounding (read-only MCP, 2026-12-11)

Servers used: `readonly-proxy-local-kubernetes`, `readonly-monitoring-kubernetes` (both expose
`resources_list`/`resources_get` for arbitrary kinds; the list view is a flattened summary — Name/Namespace/
Hosts/Labels/Address; `resources_get` returns the full object). **No `readonly-proxy-remote-kubernetes` server
exists in the fleet catalog** — proxy-remote is grounded via DNS (§1) + proxy-local values (autossh) +
`references/proxying.md`, not a direct probe.

### 5a. proxy-local cluster
- **69 Ingresses**, all `Class: traefik`, `Address: 10.0.77.54`, hosts `*.spencerslab.com`, label
  `external-dns=enabled` (e.g. `ai-router.spencerslab.com` Age 21h, `audiobook-player.spencerslab.com`).
  These 69 hosts are the candidate probe-target set (§8 OQ-3).
- **traefik Service** (`kube-system/traefik`): `type: LoadBalancer`, `status.loadBalancer.ingress[0].ip:
  10.0.77.54` (internal VIP, `ipMode: VIP`), ports web:80 / websecure:443, `externalTrafficPolicy: Local`,
  traefik v3.7.20 (chart `traefik-42.4.3`). **10.0.77.54 is internal; 5.78.101.168 (proxy-remote) is the public
  edge** — the blackbox exporter dials the latter.
- k8s-monitoring is deployed here (node-exporter pod present) → its Alloy is the remote-write path (§5c).

### 5b. monitoring cluster
- 14 ServiceMonitors + 2 ScrapeConfigs (names listed §3). Full **ServiceMonitor** shape
  (`monitoring-exporter-mikrotik`, via `resources_get`): `spec.endpoints: [{interval: 1m, path: /metrics,
  port: "49090", scheme: http, scrapeTimeout: 1m}]`, `jobLabel: monitoring-exporter-mikrotik`,
  `namespaceSelector.matchNames: [default]`, `selector.matchLabels: {app.kubernetes.io/instance|name|service:
  monitoring-exporter-mikrotik}`; labels include `prometheus: system-monitoring-prometheus`.
- Full **ScrapeConfig** shape (`mktxp`, via `resources_get`): `metadata.labels: {prometheus:
  system-monitoring-prometheus, release: prom}`, `spec.params: {host: [Switch]}`,
  `spec.staticConfigs: [{targets: [monitoring-exporter-mikrotik:49090]}]`.
- Prometheus = `monitoring-kube-prometheus-prometheus` (kube-prometheus-stack 78.1.0), Service
  `monitoring-kube-prometheus-prometheus.default:9090` (Grafana datasource uid `prometheus`).

### 5c. Cross-cluster scrape wiring — the key design fact for planning
- The exporter rides **proxy-local** (card); the Prometheus rides **monitoring**. Prometheus has **no
  cross-cluster service discovery** — it cannot directly scrape a proxy-local pod.
- Metrics path: **proxy-local's k8s-monitoring Alloy remote-writes** to the monitoring Prometheus
  (`https://prometheus.spencerslab.com/api/v1/write`; `enableRemoteWriteReceiver: true`).
- **Blackbox probe results** (`probe_success`, `probe_duration_seconds`, `probe_ssl_earliest_cert_expiry`,
  `probe_http_status_code`) are generated by **whoever scrapes the exporter's `/probe` endpoint** with
  `metrics_path: /probe` + `params: {module: [...]}` + relabelings (`__param_target` = the probed URL,
  `__address__` = the exporter). annotationAutodiscovery (D-8) scrapes `/metrics` only and **cannot** produce them.
- **k8s-monitoring v4 discovery defaults** (verified in the extracted `k8s-monitoring-4.5.5.tgz`,
  `charts/feature-prometheus-operator-objects/values.yaml`): `podMonitors.enabled: true`,
  `serviceMonitors.enabled: true`, `probes.enabled: true`, **`scrapeConfigs.enabled: false`**. The repo's
  `charts/k8s-monitoring/values.yaml` sets `prometheusOperatorObjects: {enabled: true, destinations: [prometheus],
  collector: alloy-metrics}` and does **not** override the sub-keys → ScrapeConfig discovery is **OFF** by default.
  (The mktxp ScrapeConfig is scraped by the *monitoring Prometheus's own* `scrapeConfigSelector`, not by
  k8s-monitoring — a different mechanism.)
- **Viable shapes for planning to choose (not chosen here):**
  - **(a) `Probe` CRD** (`monitoring.coreos.com/v1`, kind `Probe`) — the blackbox-native object (prober url +
    module + static targets); **discovered by default** (probes.enabled: true). Cleanest; no repo precedent yet.
  - **(b) `ServiceMonitor`** with `path: /probe` + `params` + relabelings — discovered by default
    (serviceMonitors.enabled: true); the in-chart `serviceMonitor:` feature (exporter-mikrotik) is the precedent,
    but multi-target expansion needs relabelings.
  - **(c) `ScrapeConfig`** (mktxp shape + `/probe` + `module` param + relabelings) — requires enabling
    `prometheusOperatorObjects.scrapeConfigs.enabled: true` in proxy-local's k8s-monitoring values.
- **Alert rules** (target-down, cert-expiring-within-N-days) would be new `PrometheusRule` objects in the
  **monitoring** cluster (where Prometheus + Alertmanager live), selecting the remote-written probe metrics.

---

## 6. Pod-scoped DNS override fit — all three routes are reachable; trade-offs grounded, NOT chosen

Authoritative source: the **common 5.0.1 values schema** that app-template 5.0.1 renders
(`~/.cache/helm/repository/app-template-5.0.1.tgz` → `app-template/values.schema.json`, whose `$id` is
`common-5.0.1/charts/library/common/values.schema.json`). Fields are reachable at **both**
`defaultPodOptions.*` and `controllers.<id>.pod.*`.

- **Route A — `hostAliases`:** schema `hostAliases: [{ip: <string>, hostnames: [<string>…]}]`
  (schema lines 891 / 2733; "add custom entries to /etc/hosts — mapping IP addresses to hostnames").
  Reachable at `defaultPodOptions.hostAliases` and `controllers.<id>.pod.hostAliases`. **No wildcard support** —
  every `*.spencerslab.com` host must be enumerated (the list drifts as services are added). **Zero repo usage**
  (grep `hostAliases` → no matches) — no in-repo precedent. Pod-scoped (only this pod's `/etc/hosts`).
- **Route B — DNS sidecar:** schema `dnsConfig: {nameservers: [<ip>…], options: […], searches: […]}` +
  `dnsPolicy: <string>` (schema lines 843/882/2685/2724; dnsPolicy defaults ClusterFirst). Reachable at
  `defaultPodOptions.dnsConfig/.dnsPolicy` and `controllers.<id>.pod.dnsConfig/.dnsPolicy`. The sidecar is one
  more `controllers.<id>.containers.<sidecar>` entry with `dependsOn` — **repo precedent: `dependsOn` at
  `charts/gpt-researcher/values.yaml:112`, `charts/forgejo-runner/values.yaml:333`**. Shape: `dnsPolicy: None` +
  `dnsConfig.nameservers: [127.0.0.1]` + a dnsmasq/coredns sidecar serving the wildcard zone
  `*.spencerslab.com → 5.78.101.168`. Pod-scoped; supports a true wildcard (no per-host drift).
- **Route C — probe-level override:** not a pod-spec field. The blackbox module dials 5.78.101.168 while sending
  the real hostname as Host/SNI — wired in the blackbox module config + the scrape relabelings (§5c). Fallback
  only if A/B prove unworkable.
- All three are **pod-scoped** (no cluster-wide DNS change, no effect on other pods) — satisfying the card's
  hard constraint. Trade-offs observed: A = simplest but drifts (enumerate every host); B = wildcard-correct but
  adds a sidecar + DNS config; C = no pod change but couples the override into every probe target's config.
  **Planning decides.**

---

## 7. The pod-exec constraint — what I verified vs. what the owner must run

**No MCP tier grants pod exec** (AGENTS.md hard rule: "No tier grants pod exec — if a task needs commands run
inside a pod, present the exact command … and let the user run it"). The card's "verify with a curl from inside
the pod during Exploration" **cannot be done by an agent.**

**Verified myself (from the workspace, read-only):**
- DNS-over-HTTPS resolutions for 5 hosts (§1) — the IP holds; the wildcard CNAMEs to proxy-remote.
- External HTTPS probe `https://llama.spencerslab.com/ui/` → `llama-swap` (the external path serves today).
- All repo/MCP grounding above (file reads, `resources_list`/`resources_get`, extracted chart schemas).

**Owner-run commands (present, never execute) — after the chart is deployed to proxy-local:**
```bash
# 1. DNS override actually resolves *.spencerslab.com -> 5.78.101.168 inside the pod:
kubectl exec -n default deploy/<release>-blackbox-exporter -- getent hosts llama.spencerslab.com
#    (expect: 5.78.101.168  llama.spencerslab.com)   [or: -- nslookup llama.spencerslab.com]

# 2. A probe through the exporter returns probe metrics:
kubectl exec -n default deploy/<release>-blackbox-exporter -- \
  wget -qO- 'http://localhost:9115/probe?target=https://llama.spencerslab.com&module=http_2xx'

# 3. The exporter's own /metrics is up:
kubectl exec -n default deploy/<release>-blackbox-exporter -- wget -qO- http://localhost:9115/metrics

# 4. Remote-written probe metrics land in the monitoring Prometheus (Grafana/PromQL):
#    probe_success{instance=~".*spencerslab.com"}  and  probe_ssl_earliest_cert_expiry
```
(`<release>` = the ArgoCD release name `<serviceName>-<appName>`, e.g. `proxy-local-blackbox-exporter`;
adjust namespace/port to the final chart values.)

---

## 8. Open questions (for coord / `agent-research` / the batched plan round)

- **OQ-1 (Needs research: yes).** Cross-cluster scrape shape (§5c): Probe CRD vs ServiceMonitor vs ScrapeConfig,
  and whether to enable k8s-monitoring `scrapeConfigs` discovery in proxy-local. The Probe CRD is blackbox-native
  and discovered by default but has **no repo precedent**; the ScrapeConfig shape (mktxp) exists but discovery is
  off by default. Research should confirm the k8s-monitoring 4.5.5 Probe/ScrapeConfig discovery behavior and the
  upstream blackbox-exporter module/config shape (http_2xx, http_2xx_non_insecure, ssl_expired, drop_2xx modules;
  the `probe_ssl_earliest_cert_expiry` metric) against the pinned blackbox-exporter image.
- **OQ-2 (coordination).** The card's "generic ingress work in proxy-local": no ticket by that name exists; the
  freshest proxy-local leg is the ai-router trio (`c733096b8`). Confirm whether a specific in-flight ticket was
  intended, or whether it means the generic proxy-ingress mechanism (i.e. the exporter adds NO new public
  ingress and probes the existing external hosts).
- **OQ-3 (planning).** Probe-target list: "ALL `*.spencerslab.com` services — comprehensive or auto-discovered
  from ingress hosts". Grounded candidate set = the **69 proxy-local Ingress hosts** (§5a). Planning decides
  hand-maintained list vs auto-discovery (e.g. from Ingress hosts / the Probe CRD `staticConfig.targets`).
- **OQ-4 (planning).** Trio leg 3 for the exporter: the closest analog (exporter-mikrotik) has **no** proxy
  subdomain (internal exporter). The blackbox exporter is metrics-only and its `/probe` endpoint must NOT be
  public. Planning decides whether leg 3 is omitted, or a cluster-internal ingress is added.
- **OQ-5 (planning/owner).** Cert-expiry alert threshold N days ("TLS expiring within N days") — N is a
  planning/owner decision; the metric is `probe_ssl_earliest_cert_expiry` (blackbox) / `probe_tls_expiry`.

---

## 9. Validation commands planning will need (repo convention — no unit-test suite)

- `helm lint charts/blackbox-exporter` and `helm template charts/blackbox-exporter` (helm at `~/.local/bin` —
  `export PATH=$HOME/.local/bin:$PATH` first).
- Render check: no `OVERRIDE_*` sentinel in output; `--set 'app-template.<path>=…'` for nested gates
  (top-level `--set` cannot reach subchart values).
- Integration greps: `grep -r "blackbox-exporter" services/proxy-local/prod/values.yaml` (the `charts:` entry);
  if a proxy leg is added, the `proxy.subdomains` entry too.
- `helm dependency update charts/blackbox-exporter` to generate `Chart.lock` (app-template 5.0.1).
