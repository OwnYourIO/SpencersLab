# EXPLORE.md — AD-147 "Alerting for Forgejo"

Scouted by `agent-explore`, 2026-12-05. Read-only grounding: repo reads + readonly MCP live probes. No live mutations, no claims. Card ask: options for alerting on Forgejo failures — email at least, ideally a Signal message or Home Assistant alert. Services in scope: **dev + infra**.

Paths are repo-relative unless noted. Live facts were probed through the readonly Kubernetes MCP servers listed in §6.

---

## 1. Forgejo deployment in this repo

### 1.1 The chart (wrapper)

- `charts/forgejo/` — wrapper around the **official Forgejo OCI chart** (`oci://code.forgejo.org/forgejo-helm`, dependency `forgejo` chart `17.3.1`, `charts/forgejo/Chart.yaml:12-14`; `appVersion: 15.0.9`). NOTE (Chart.yaml:8-11): the OCI dep is **manually bumped** — renovate cannot track OCI registries.
- Live server version: `code.forgejo.org/forgejo/forgejo:15.0.10-rootless` (infra pod spec, probe P-3; `main-sync.yaml:23` also states "the lab runs 15.0.10").
- `charts/forgejo/values.yaml` — neutral defaults shared by BOTH instances; per-instance identity (APP_NAME, DOMAIN/ROOT_URL, **mailer**, admin email) rides each cluster's `custom-values/<cluster>/prod-values.yaml` under the `forgejo:` app key (header lines 5-8).
- Config injection law (values.yaml:145-151): `gitea.additionalConfigFromEnvs` is the chart's **one static env surface and a slice that overrides it replaces the whole list** — "no custom-values file may ever carry this key". Any new config must ride `gitea.config.<section>` (renders into `<fullname>-inline-config` Secret) or be added to the chart's env list itself.
- Secrets: Bitwarden ExternalSecrets (`templates/secret-forgejo*.yaml`), CNPG DB `pg-forgejo-rw:5432` (`templates/pg-forgejo.yaml`), Keycloak OIDC (`login.spencerslab.com`, realm SpencersLab). Ingress comes from the service umbrella's generic-ingress, SSH via Gateway API `gitssh` listener, port 22222.

### 1.2 The two instances (services entries + custom-values)

| | dev instance | infra instance |
|---|---|---|
| Cluster / MCP | dev cluster (`readonly-dev-kubernetes`) | infra cluster (`readonly-infra-kubernetes`) |
| Release / pods | `dev-forgejo` — live pods `dev-forgejo-c4ccf6fcb-vdplr` + `-zzdbj` (2 replicas observed, probe P-2) | `infra-forgejo` — pod `infra-forgejo-55c7666785-5zbrl` (probe P-1) |
| Namespace | `default` | `default` |
| Service / hosts | `dev-forgejo-http:3000`; `git.scifi.farm` (top-level wildcard, `services/dev/prod/values.yaml:151-153`) | `infra-forgejo-http:3000`; `git.spencerslab.com` canonical + `forgejo` alias (`services/infra/prod/values.yaml:93-100`) |
| Service umbrella | `services/dev/prod/values.yaml` (`charts.forgejo: {namespace: default, ServerSideApply: "true"}`, lines 88-90) | `services/infra/prod/values.yaml` (`charts.forgejo`, lines 27-29) |
| custom-values | `custom-values/dev/prod-values.yaml:62-90` (APP_NAME "SpencersLab Dev", LFS **local**) | `custom-values/infra/prod-values.yaml:44-107` (APP_NAME "SpencersLab", LFS **minio/S3**, `[packages] ENABLED`) |
| ROLE (Actions) | `dev` | `prod` — "the repo variable ROLE (prod on infra, a non-prod value on the dev server)" (`main-sync.yaml:15`) |
| Mailer | **NONE** — "No smtp-relay on dev either (user decision 2026-10-12), hence ... no Forgejo mailer config" (`services/dev/prod/values.yaml:8-10`) | **ENABLED** — `mailer: {ENABLED: true, SMTP_ADDR: "smtp-relay-mail", FROM: "git@spencerslab.com", PROTOCOL: "smtp"}` (`custom-values/infra/prod-values.yaml:81-85`), ruled in `2026-10-feat-forgejo-infra-and-runner` plan A6 |
| Initial admin email | `forgejo@scifi.farm` (custom-values dev:89-90) | `forgejo@spencerslab.com` (custom-values infra:106-107) |

### 1.3 Runners (`charts/forgejo-runner/`)

- One registration per ArgoCD release; two live releases (probe P-2/P-4):
  - `dev-forgejo-runner-dev-0..9` — 10 poller pods, dev cluster `default`, `runner.url: https://git.scifi.farm`, replicas 10 (`services/dev/prod/values.yaml:179-210`; owner ruling 2026-12-04 AD-159 — in-cluster http URL retired, TLS law).
  - `gpu-forgejo-runner-gpu-0..9` — 10 pods on the **gpu** cluster `default`, dialing `https://git.spencerslab.com` (`services/gpu/prod/values.yaml:397-406`).
- Client-only chart: no ingress/proxy entry ("N/A by design", `services/dev/prod/values.yaml:108-116`). Runner image `data.forgejo.org/forgejo/runner:13.2.0`, DinD `docker:29.9.3-dind` sidecar (`charts/forgejo-runner/values.yaml:246,285`).
- **Observability shape (critical for alerting design)**: the runner container ships **no health endpoint at all** ("no --listen flag, no HTTP server", values.yaml:290-292); the pod's observable liveness is only the dind socket probe (`test -S /var/run/docker.sock`, lines 250-270). A runner that silently stops picking jobs is invisible to probes — only Forgejo-side queue metrics / job-failure signals catch it.
- Failure classes documented in the chart header: empty/non-UUID runner identity → daemon fail-fast crash-loop (lines 100-105); action-clone flake `forgejo/runner#1779` (k3s MTU, lines 79-92, mitigated by dind `--mtu=1450`); job-image pull `NAME_UNKNOWN` when the own-registry calendar copy is stale (dev slice note, `services/dev/prod/values.yaml:199-210`); ArgoCD strips inline nulls (argo-cd#16312) → host-mode null-outs can silently resurrect the privileged sidecar (lines 39-53).

### 1.4 `.forgejo/workflows/` — the eight lanes and their failure classes

Trigger facts are from each file's `on:` block; guards from the ROLE law in AGENTS.md ("Forge Actions guards are ROLE membership").

| Workflow | Triggers | Failure classes (evidenced) |
|---|---|---|
| `main-sync.yaml` | `push` (main) + `workflow_dispatch`; 5 call jobs fan to build-containers, build-charts, coder-template-push, push-mirrors, push-argocd | ROLE-guard skips (fail-safe on unset, lines 15-16, 33-35); call-job expansion trap (lines 23-31); every mirror push is plain non-force — a refused FF or any error **fails the job** (37-40) |
| `build-containers.yaml` | `pull_request`, `workflow_dispatch`, `workflow_call` | detect via per-dir tag ledger (`scripts/forgejo-tag-state.sh`); guards **widen on unset ROLE** (lines 138/279 `vars.ROLE == null || ...`); push legs need `FORGE_PUSH_TOKEN` (AGENTS.md); build/push/tag-collision failures |
| `build-charts.yaml` | `workflow_call`, `workflow_dispatch` | calendar-version stamp "a tree ahead of the clock fails loud" (AGENTS.md); cr publish / gh-pages / forge-registry push failures |
| `coder-template-push.yaml` | push/dispatch/call | state-tag ledger `templates/<name>/<20yy.M.N>`; "a red coder leg mints nothing and re-covers on the next fan" (AGENTS.md) |
| `renovate.yaml` | `schedule` + `workflow_dispatch` | daily Renovate pass; narrow on unset ROLE (AGENTS.md table); token/endpoint failures |
| `builder-bootstrap.yaml` | `workflow_dispatch` only | recovery lane re-mints `containers/forgejo-runner` to own registry; membership `{dev,prod}` (AD-159) |
| `push-mirrors.yaml` | `workflow_call` + `workflow_dispatch` | ROLE-agnostic fan (line 57); missing `MIRROR_PUSH_<NAME>_*` key triples → warn-green skip; push refusals fail the step. Runbook `.agents/notes/2026-11-30-mirror-push-config.md` |
| `push-argocd.yaml` | `workflow_call` + `workflow_dispatch` | "The called job IS the webhook: no external webhook exists" (`main-sync.yaml:67-68`); per-cluster `ARGOCD_SYNC_<CAT>_URL/_TOKEN` org keys (cf-139 R7); runbook `.agents/notes/2026-11-17-argocd-sync-fanout.md` |

Failure classes to alert on therefore include: **run/job failures** in these lanes (Actions UI/DB/API), **runner starvation** (no healthy runner with the 5 baked labels: `ubuntu-latest|ubuntu-24.04|docker|node22 → git.spencerslab.com/curatedforest/forgejo-runner:26.11.5`, `ubuntu-22.04 → ghcr.io/catthehacker/ubuntu:act-22.04`, `charts/forgejo-runner/values.yaml:170-175`), and **server-level failures** (forgejo pod, `pg-forgejo-*` CNPG, ingress/SSH).

---

## 2. Existing alerting / notification surfaces in the lab (as deployed from this repo)

### 2.1 Prometheus / Alertmanager (monitoring cluster) — infra present, lab rules absent

- `kube-prometheus-stack` 78.1.0 on the **monitoring** cluster, ns `default` (`services/monitoring/prod/values.yaml:40-44`). Live (probe P-5): `prometheus-monitoring-kube-prometheus-prometheus-0`, `alertmanager-monitoring-kube-prometheus-alertmanager-0`, operator, grafana.
- Rule selection is wide open: `ruleSelectorNilUsesHelmValues: false`, `ruleSelector: {}`, `ruleNamespaceSelector: {}` (lines 73-105) — **any PrometheusRule in any namespace is picked up** by the Prometheus operator there.
- Live (probe P-5): exactly **35 PrometheusRules, all kube-prometheus-stack stock** — zero lab-authored rules; so alert rules exist but currently go nowhere actionable unless a receiver exists.
- Alertmanager config secret `alertmanager-monitoring-kube-prometheus-alertmanager` is **unreadable via readonly MCP** (RBAC forbidden — probe P-6b); chart-default config carries no external receiver. Grafana's Alertmanager datasource points at `http://alertmanager-operated.monitoring.svc.cluster.local:9093` (`services/monitoring/prod/values.yaml:283-289`) — but the live Alertmanager runs in ns **`default`** (probe P-5): the provisioned datasource URL names namespace `monitoring` — verify/flag at plan time.
- **Central metrics/logs**: every cluster deploys `k8s-monitoring` (grafana/k8s-monitoring chart, Alloy) remote-writing to `https://prometheus.spencerslab.com/api/v1/write` and `https://loki.spencerslab.com/loki/api/v1/push` (`charts/k8s-monitoring/values.yaml:18-30`; deployed dev/infra/gpu per their `charts:` entries). So forgejo pod/container metrics + logs from dev AND infra are already queryable centrally on the monitoring cluster — a PrometheusRule there can key on both instances (`kube_pod_*`, `kube_pod_container_status_*`, namespace `default`, releases `dev-forgejo`/`infra-forgejo`).
- AlertmanagerConfig CRDs: readonly SA is **forbidden to list them** (probe P-6a) — check via the admin tier or Grafana instead.

### 2.2 Grafana alerting — email transport READY, no contact points/rules provisioned

- Grafana helm chart 10.1.0, release `monitoring-grafana`, hosts `graphs.spencerslab.com`/`grafana` (`services/monitoring/prod/values.yaml:25-29,46-50,164`).
- **SMTP is enabled**: `services/monitoring/prod/templates/secret-grafana-sso.yaml:20-24` — `GF_SMTP_ENABLED: "true"`, `GF_SMTP_HOST: "smtp-relay-mail:587"`, `GF_SMTP_FROM_NAME: "Alerts"`, `GF_SMTP_FROM_ADDRESS: alerts@<domain>`, `GF_SMTP_SKIP_VERIFY: "true"`.
- BUT the values provision **no alerting contact points and no alert rules** (grep over the whole grafana values block found only the datasource; no `alerting:` contact-point provisioning, no `notification_alerting` config; the sidecar provisions dashboards/datasources only, lines 1772-1786). Grafana-native alerting → email is one provisioning change away (contact point + policy in values).

### 2.3 SMTP — `charts/smtp-relay` (postfix relay, SASL, upstream = mailcow)

- `charts/smtp-relay/values.yaml`: upstream chart with `fullnameOverride: smtp-relay-mail` → in-cluster SMTP service `smtp-relay-mail:587` on every cluster that deploys it; `smtp_tls_security_level: encrypt`, SASL auth via `smtp-secret` (Bitwarden item `876515bc-…` "smtp" across all custom-values).
- Deployed on: **monitoring, infra, home, media, grow, gpu, proxy-local** (`services/*/prod/values.yaml` `smtp-relay:` entries). **NOT on dev** (explicit user decision 2026-10-12, `services/dev/prod/values.yaml:8-10`).
- Upstream mail host: `mail.spencerslab.com` (mailcow — `mailcow_exporter.host`, `services/monitoring/prod/values.yaml:117-119`). Existing SMTP consumers proving the path: Grafana (above), Coder (`CODER_EMAIL_SMARTHOST: smtp-relay-mail:587`, `services/gpu/prod/templates/secrets-coder.yaml:26`), Jellyfin, karakeep, wekan, paperless, and **infra Forgejo itself** (§1.2).

### 2.4 Home Assistant — the proven phone-alert path

- Lab HA runs on the **grow** cluster (`services/grow/prod/values.yaml:25` chart `home-assistant`; DB `readonly-grow-postgres-assistant`). A second dev-flavored HA runs on dev (`dev-home-assistant-*` + `dev-mosquitto-*` live in dev `default`, probe P-2; cf-93) — but the lab's alert consumer is the global one.
- **How the agent pipeline pushes the phone alert** (`agent-explore` launch brief item, now grounded): `.opencode/plugin/question-notify/index.ts` speaks **raw MCP streamable-HTTP** (no HA REST webhook, no HA token in the plugin):
  - Target MCP server key `admin-global-homeassistant` (index.ts:90), URL discovered at runtime from the OpenCode MCP config (no hard-coding, lines 443-488); machine-global config pins it at `http://mcp-mcp-homeassistant-admin-headless.default:8080/mcp` (`~/.config/opencode/opencode.json:393-396`; readonly twin at `.../mcp-mcp-homeassistant-readonly-headless...:8080/mcp`).
  - Handshake `initialize → notifications/initialized → tools/call call_service` with `{domain: "notify", service: "mobile_app_pixel_6", data: {title, message}}` (index.ts:88-90, 514-535).
  - **The admin tier is mandatory**: "the readonly ha-mcp server runs READ_ONLY_MODE and rejects service calls" (header lines 18-19). The ha-mcp pair itself is deployed via the hivetools MCP platform on gpu (`services/gpu/prod/values.yaml:1070-1126`, `homeassistant-readonly`/`homeassistant-admin`, Keycloak-audience auth).
  - So "home assistant alert" in the ask already has a working precedent: `notify.mobile_app_pixel_6` via ha-mcp `call_service` — from a plugin, or in HA itself as automation → notify service.

### 2.5 Signal — **nothing exists**

- Greps for `signal|signal-cli|signal-messenger|gotify|ntfy` across `charts/`, `services/`, `containers/`: zero infrastructure matches (only unrelated words — signal handlers, tag descriptions). A Signal leg would be net-new (common routes: signal-cli bridge container, or HA/ntfy — both owner decisions).

### 2.6 ArgoCD notifications — deployed-but-dormant surface

- Repo law: `charts/base/values.yaml:166-167` sets `notifications: {enabled: false}` for the argo-cd subchart, yet infra runs `argocd-notifications-controller-5f7dfbd785-fkhbx` and ConfigMap `argocd-notifications-cm` exists **empty** (probes P-1, P-4) — stock/unconfigured, effectively dormant (treat as drift; plan-time confirm before wiring it; `admin`-tier or ArgoCD API needed to see beyond the empty CM).
- `.agents/skills/argocd-advanced/References/**` already carry the subscription-annotation pattern (`notifications.argoproj.io/subscribe.on-sync-failed.…`) if that surface is ever enabled.

---

## 3. Forgejo-side notification surfaces — what the repo config reveals today

- **Mailer**: infra-only (§1.2). This is today's ONLY notification setting in either instance's values. It covers account mail and (on infra) workflow notifications if users watch repos; no mail-to-admin on Actions failure exists as a setting today (upstream behavior is a research question).
- **Webhooks**: NO webhook configuration exists anywhere in `charts/forgejo/values.yaml`, the custom-values, or `services/**` (grep `webhook` in custom-values: zero; chart config sections present: database/server/service/lfs/oauth2_client/mailer/packages). Forgejo webhooks are per-repo/org DB objects (UI/API), not chart values — so today's repo-managed config has zero webhooks; what the two instances' DBs hold is only verifiable via the Forgejo API/UI (admin).
- **Admin API access**: dev has a provisioned token — Bitwarden item `forgejo-token` → Secret `forgejo-token` in dev `default` ("Forgejo access token for workspaces: https pushes to git.scifi.farm and `fj` auth", `services/dev/prod/templates/secret-forgejo-token.yaml:1-2`). Whether it is an admin-scope token is not stated in-repo; no repo token exists for infra (its Actions lanes use `FORGE_PUSH_TOKEN`/`GITHUB_TOKEN`-class secrets, not a Forgejo admin token).
- **Server version note**: 15.0.10 (rootless). Chart 17.3.1 wrapper — anything newer than what values prove (e.g. `[cron]` archiver, Actions notifier keys) is upstream research, not repo fact.

---

## 4. Where "prod" vs "dev" role is defined

- ROLE is a **repo-scoped Forgejo Actions variable** (comma list over `{dev, prod}`), never an instance URL (AGENTS.md Hard rules; `.forgejo/workflows/*` headers). `main-sync.yaml:15`: **prod = infra instance, dev = dev instance**; unset defaults differ per workflow (build-containers widens, others fail-safe). Live values themselves live in the Forgejo DB (UI/API), not this repo.
- Instance roles also drive the builders: prod fan publishes ghcr + own registry; dev-role PRs push `pr-<branch>-<sha>` to the local registry (AGENTS.md containers law).

## 5. Gotchas (FRICTION/DECISIONS/notes mining)

- `2026-10-feat-ha-lifecycle-notify/FRICTION.md`: **plugin stderr (`[question-notify]`) does NOT land in `~/.local/share/opencode/log/opencode.log`** — it goes to the server's stdout (coder pod on the **gpu** cluster, ns `default`); read it via `readonly-gpu-kubernetes` `pods_log`, and never trust local log greps (self-pollution).
- `2026-10-feat-forgejo-infra-and-runner/FRICTION.md`: readonly k8s MCP **cannot read `argocd`-ns secrets** (e.g. cluster secret with customValuesUrls) — infer or ask.
- Probes confirm the readonly RBAC is **no `get`/`list` on Secrets, any namespace**, and no `list` on `alertmanagerconfigs.monitoring.coreos.com` (P-6a/P-6b). Any plan step that reads the Alertmanager config secret must run human-side or via admin tier.
- `charts/forgejo/values.yaml:145-151` law (repeat, it's that load-bearing): a custom-values override of `additionalConfigFromEnvs` silently drops the DB/LFS legs. Never put the key in a slice.
- `2026-11-cf-97-bug-forgejo-runner/FRICTION.md`: Bitwarden `bitwarden-cli` sidecar snapshot auto-resync is UNVERIFIED — a vault write may not reflect in a running ExternalSecret consumer promptly (relevant if the fix rotates a token).
- Runner MTU/clone class and ArgoCD inline-null class: §1.3 (chart header text is the authority).
- AGENTS.md law: **no MCP tier grants pod exec** — anything needing in-pod commands is a human-run `kubectl exec` suggestion, and **never `kubectl apply` from this repo** — everything GitOps via ArgoCD.
- Mail on dev is owner territory: deploying `smtp-relay` into dev reverses a named user decision (2026-10-12) — a plan question, not an assumption.

## 6. MCP / cluster ids and call shapes (for research/planning agents)

Servers (per AGENTS.md naming `<priv>-<cluster>-<service>`):

| Server | Use |
|---|---|
| `readonly-dev-kubernetes` | dev cluster: `dev-forgejo`, `dev-forgejo-runner-dev-0..9`, `pg-forgejo-1`, `dev-home-assistant`, ns `default` |
| `readonly-infra-kubernetes` | infra cluster: `infra-forgejo`, `pg-forgejo-1`, `smtp-relay-mail-0`, `argocd-notifications-controller`+`-cm`, ns `default` |
| `readonly-gpu-kubernetes` | gpu cluster: `gpu-forgejo-runner-gpu-0..9`, coder pod (plugin stderr!), ns `default` |
| `readonly-monitoring-kubernetes` | monitoring cluster: prometheus/alertmanager/grafana/loki, ns `default`; where a PrometheusRule lands |
| `readonly-global-grafana` | Grafana API: alert rules, contact points, datasources, `list_*`/`search`/api tools |
| `readonly-gpu-postgres-*` etc. | Postgres MCPs exist for coder/flowise/... — **no forgejo-DB Postgres MCP is configured** (its CNPG DB is reachable only via psql-in-pod = human leg) |

Verified call shapes (Code Mode, `execute`):

```js
// list pods (flattened items: {Name, Namespace, Status, Age, ...})
const r = await tools["readonly-infra-kubernetes"].resources_list({ apiVersion: "v1", kind: "Pod", namespace: "default" });
// get one resource (full manifest incl. .spec/.data when RBAC allows)
await tools["readonly-infra-kubernetes"].resources_get({ apiVersion: "v1", kind: "ConfigMap", namespace: "default", name: "argocd-notifications-cm" });
// CRDs by apiVersion/kind, e.g. PrometheusRules cluster-wide:
await tools["readonly-monitoring-kubernetes"].resources_list({ apiVersion: "monitoring.coreos.com/v1", kind: "PrometheusRule" });
```

RBAC walls: `Secrets` get/list **denied**; `alertmanagerconfigs` list **denied**; `argocd`-ns secrets denied (all probes 2026-12-05). No pod exec at any tier (AGENTS.md).

## 7. Probes run (all read-only, 2026-12-05)

- P-1 `readonly-infra-kubernetes` pods@default → `infra-forgejo-55c7666785-5zbrl`, `pg-forgejo-1`, `smtp-relay-mail-0`, argocd suite (56 pods total).
- P-2 `readonly-dev-kubernetes` pods@default → `dev-forgejo` ×2, `dev-forgejo-runner-dev-0..9`, `pg-forgejo-1`, `dev-home-assistant` ×2, `dev-mosquitto`.
- P-3 `resources_get` infra forgejo pod → image `code.forgejo.org/forgejo/forgejo:15.0.10-rootless`.
- P-4 `readonly-gpu-kubernetes` pods@default → `gpu-forgejo-runner-gpu-0..9`; infra Deployment list → `argocd-notifications-controller` live.
- P-5 `readonly-monitoring-kubernetes` pods@default + PrometheusRules → alertmanager/prometheus/grafana live; 35 rules, all stock.
- P-6 AlertmanagerConfig list → forbidden; Secret get → forbidden; `argocd-notifications-cm` → data empty.
- Plus: repo greps (§1-3), `~/.config/opencode/opencode.json` HA-MCP URL rows (382-396).

## 8. Open questions (hand-up, NOT answered here)

1. Which alert path(s) does the owner want as the deliverable: Grafana-managed alert rules (email via ready SMTP; Signal/notify would need a contact-point plugin or a webhook→HA hop), Alertmanager receivers (no external receiver configured), Forgejo-native mail notifications (infra only), and/or a new Signal bridge container? Needs research: yes.
2. Forgejo 15 Actions-failure semantics (does it mail watchers/admins on a failed run? is there a webhook-per-run or org-webhook?) — repo values prove nothing here; upstream research + a live admin-API probe needed.
3. Should dev get an SMTP path at all (owner reversal of 2026-10-12), or does dev alerting ride the monitoring cluster entirely (metrics side has no dependency on mail)?
4. Is the provisioned Grafana Alertmanager datasource namespace (`monitoring`) wrong vs live (`default`) — cosmetic or an actual broken datasource? Verify via `readonly-global-grafana` health/query.
5. `argocd-notifications-controller` running despite `notifications.enabled: false` — drift to fix or feature to enable? (ArgoCD sync-failed alerts via that controller would cover the push-argocd fan-out's *effects*, not the Actions runs.)
