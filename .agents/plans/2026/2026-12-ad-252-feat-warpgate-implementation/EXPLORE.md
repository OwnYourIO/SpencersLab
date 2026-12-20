# EXPLORE.md — AD-252 Warpgate Implementation

Scout grounding for `agent-explore`, board card AD-252 (`get_card_details` on
`board_id TNQJ2BrXenZovngTS`, `card_id fkyABCrAhLdZbM2RT`, 2026-12-16). The
card description IS the full authoritative runbook (Dec 12 2026 handoff) —
phases 0–7, gates, T-1..T-18, inputs I-1..I-13 with the OWNER DIRECTIVE
2026-12-12 placeholder rule. This file does not restate it; it grounds what
is actually on disk and in the clusters, and where the runbook meets this
repo's reality.

Card state at scout time: labels `Pipeline: Local`, `Provider: Local`,
`Bucket: Dev Env`; Services checklist `infra` + `agent context` checked;
Type `feat`; Lifecycle checked from `Kickoff (rename + worktree)` through
`Deployment` (Pre/Post Plan Research unchecked); Human in the Loop: only
`Deployment` checked; `slug` field empty (no prior run); no dependencies.

## 1. Repo layout — how multi-component deployments land here

### The umbrella/service pattern
- Each category is a Helm umbrella chart: `services/<category>/prod/` =
  `Chart.yaml` (may declare direct chart dependencies) + `values.yaml` +
  `templates/` (appset.yaml, per-component templates). Evidence:
  `services/infra/prod/Chart.yaml` (name `infra`, deps:
  `cloudnative-pg 0.30.0` from `https://cloudnative-pg.github.io/charts`,
  `samba 1.0.15` from the forge registry), `services/infra/prod/templates/appset.yaml`
  (`infra-appset`, matrix of `clusters: {}` × list with `serviceName: infra`,
  `baseChartVersion: 1.0.202`).
- Per-chart Applications are generated from the `charts:` map in the
  umbrella values by `charts/base/templates/appset-charts.yaml`. Internal
  charts ride the forge registry
  `https://git.spencerslab.com/api/packages/curatedforest/helm` (version
  comes from CI, the `#version:`/`#repository:` renovate comment lines stay
  commented — see `services/infra/prod/values.yaml:16-64`); external charts
  carry live bare `version:`+`repository:` pairs (e.g. `reloader`
  `charts/base/values.yaml:44-46`, `cloudnative-pg 0.30.0`
  `services/dev/prod/values.yaml:141-144`).
- **Everything deploys to namespace `default` with `<service>-` name
  prefixes** (e.g. `infra-cloudnative-pg`, `dev-forgejo`), not per-component
  namespaces. The runbook's nine namespaces (external-secrets, cnpg-system,
  toolhive-system, warpgate-*, mcp-*, approvals, ntfy) and its
  PSS-restricted labels are NOT how this repo runs — infra's `default`
  namespace has no pod-security labels (live read, 2026-12-16), and only 5
  namespaces exist on each cluster (`default`, `kube-*`, `system-upgrade`).
  A per-namespace SecretStore/consumer split (runbook Phase 1.6) has to be
  re-grounded against this single-namespace convention.

### ESO + Bitwarden (runbook Phase 1 collides with reality)
- `charts/external-secrets-bitwarden/Chart.yaml` wraps
  `external-secrets 2.15.0` from `https://charts.external-secrets.io` —
  exactly the runbook's pinned chart version.
- BUT the integration is NOT the `bitwardensecretsmanager` provider and NOT
  `bitwarden-sdk-server`. The chart renders a `bitwarden-cli` Deployment
  (`templates/bitwarden-cli-deployment.yaml:25`, image
  `tangowithfoxtrot/bw-cli:2025.1.2`) and five **namespaced `SecretStore`s**
  (`templates/bitwarden-secret-store.yaml`) named `bitwarden-login`,
  `bitwarden-uri`, `bitwarden-fields`, `bitwarden-notes`, `bitwarden-item`,
  all using the **webhook provider** against
  `http://bitwarden-cli:8087/object/item/{{ .remoteRef.key }}` — i.e.
  Bitwarden **Password Manager vault LOGIN items addressed by item UUID**,
  not Secrets Manager projects. There is no ClusterSecretStore anywhere in
  the repo (grep, 2026-12-16). ExternalSecrets reference the store as
  `storeRef: { name: bitwarden-login, kind: SecretStore }` with
  `remoteRef.key` = the item UUID and `property: username|password`
  (example `charts/n8n/templates/secret-n8n.yaml`, apiVersion
  `external-secrets.io/v1` — the runbook's "is v1 still served" question:
  yes, `external-secrets.io/v1` CRDs are live on infra, and every repo
  ExternalSecret already uses v1).
- UUIDs are never in chart values: `bitwardenIds: { key: OVERRIDE_VIA_CUSTOM_VALUES }`
  in the service values (`services/infra/prod/values.yaml:1-9`), real UUIDs
  in `custom-values/infra/prod-values.yaml:1-14`. Consuming template reads
  them with `{{ index .Values "bitwardenIds" "<key>" }}`.

### CloudNativePG usage pattern
- The operator arrives either as an umbrella dependency (`services/infra/prod/Chart.yaml:6-8`)
  or as a `charts:` entry (`services/dev/prod/values.yaml:141-144`); per-app
  clusters live in the consuming chart as `charts/<name>/templates/pg-<name>.yaml`.
- Canonical shape: `charts/n8n/templates/pg-n8n.yaml` — `instances: 1`,
  `imageName: ghcr.io/cloudnative-pg/postgresql:17.5-19-bookworm`,
  `primaryUpdateStrategy: unsupervised`, `storage.storageClass: local-path`,
  `monitoring.enablePodMonitor: true`, `bootstrap.initdb.secret.name:
  pg-n8n-secret` (an ExternalSecret-produced app secret), `managed.roles`
  for a read-only MCP role. Also `services/home/prod/templates/pg-paperless.yaml`
  and ~20 more chart templates.
- **No Barman Cloud plugin precedent**: every `barmanObjectStore` block in
  the repo is commented-out in-tree form (e.g. `charts/n8n/templates/pg-n8n.yaml`
  TODO block); no `plugin-barman-cloud` chart, no `ObjectStore` kind in use.
  The runbook's plugin path (in-tree field removed in CNPG 1.32) is new
  ground. Backup targets in play are SeaweedFS S3 (`seaweedfs-s3` Deployment
  live on infra; filer endpoints
  `seaweedfs-filer.infra.spencerslab.com:8880-8884` per
  `custom-values/infra/prod-values.yaml`) or commented R2 examples.
- CNPG external LoadBalancer services exist as precedent: kube-system
  `svclb-pg-dev-home-assistant-external-*` pods on dev.

### Official-chart wrapper + OCI dependency precedents
- HTTP-repo wrapper: `charts/erp-next/Chart.yaml` (dep `erpnext 8.0.96` from
  `https://helm.erpnext.com`).
- OCI wrappers: `charts/hivetools/Chart.yaml` (deps
  `toolhive-operator-crds 0.80.0` + `toolhive-operator 0.80.0` from
  `oci://ghcr.io/stacklok/toolhive`), `charts/forgejo/Chart.yaml`
  (`oci://code.forgejo.org/forgejo-helm`; note: renovate can't track OCI
  helm deps — comment at line 8), `charts/mariadb-operator/Chart.yaml`.
  A `warpgate` wrapper chart under `charts/` depending on
  `oci://ghcr.io/warp-tech/helm-charts/warpgate` follows this pattern; the
  ntfy server has no chart dir yet (0 hits for `ntfy` repo-wide).

### ToolHive MCP servers (runbook Phase 7 lands on a live platform)
- `charts/hivetools` is the platform, deployed on **every** cluster via
  `charts/base/values.yaml:32-38` (`charts: hivetools:`, namespace default)
  except proxy-remote, which disables it
  (`services/proxy-remote/prod/values.yaml:12-16` — no ESO there, and its
  MCP servers have no OIDC).
- New servers are **entries in an `mcp:` map**, not standalone manifests:
  full recipe in `skills/helm-chart-creation/references/mcp-servers.md`.
  Servers are named `mcp-<entry>`; ToolHive derives Services
  `mcp-<serverName>-{proxy,headless}` (so entries render as `mcp-mcp-*` for
  the operator-created object vs the chart entry name — mind the prefix).
  Ingress: one shared `mcp-multi-server-ingress` per cluster at
  `mcp.<subDomain|clusterName>.<domain>` with `/<entry>` paths
  (`charts/hivetools/templates/generic-mcp-ingress.yaml:27-50`), TLS from
  the cluster wildcard cert.
- Per-service extensions go under the `hivetools:` key of
  `services/<svc>/prod/values.yaml` — worked example with image/transport/
  args/secrets(toolsFilter/podTemplateSpec: `services/infra/prod/values.yaml:333-420`
  (the `forgejo-readonly` tier) and `charts/hivetools/values.yaml:88-120`
  (kubernetes-readonly). Secret env injection uses the `secrets:` list
  (name/key/targetEnvName) reading an ExternalSecret-produced Secret.
- **OIDC is fleet-wide disabled right now**: every per-server `oidc:` block
  is commented out ("OIDC temporarily disabled (2026-09)",
  `charts/hivetools/values.yaml:113-117` and `references/mcp-servers.md`).
  The shared Keycloak `MCPOIDCConfig` + `mcp-sso` secret still deploy
  (`generic-mcpoidcconfig.yaml`, `mcpoidcconfig-keycloak.yaml`,
  `secret-mcp-keycloak-oidc.yaml`), and `mcpOidcConfigs: {}`
  (`charts/hivetools/values.yaml:25`) is the hook for extra configs
  (comment names `kubernetesServiceAccount` as an intended source type) —
  the runbook's "unauthenticated endpoint fails the gate" (Phase 7.3)
  requires re-enabling auth on the new servers while the rest of the fleet
  stays open, or a fleet decision. `noIngress: true` per entry keeps an
  MCPServer unpublished on the shared host (values.yaml header comment) —
  relevant for "expose each proxy only to where OpenChamber runs".
- `mcp.postgresMcp` (airman) block shows the podTemplateSpec security
  pattern (runAsNonRoot 1000, readOnlyRootFilesystem, emptyDir /tmp) —
  maps to runbook Phase 7 MCP-image requirements.

### Container examples for the approval service
- `containers/wekan-mcp/` — full example: Dockerfile (non-root, listens
  8080, config purely from env) + `pyproject.toml` + package dir + README.
  `containers/renovate-mcp/` is a Dockerfile-only minimum.
- CI: `.forgejo/workflows/build-containers.yaml` (per-directory
  `containers/<name>/<20yy.M.N>` tag ledger, forge-registry pushes;
  `PUSH_CONTAINER_<NAME>_*` enumeration). No docker daemon in agent
  sessions — build verification is CI-primary (`docker build => no-daemon,
  CI-deferred` is the designed passing gate shape, AGENTS.md / cf-77).

### Proxy/ingress conventions (SSH :2222 + HTTP UIs)
- Three-tier model documented in
  `skills/helm-chart-creation/references/proxying.md`: internet →
  proxy-remote zerotrust edge → autossh tunnel → proxy-local hub traefik →
  owning cluster traefik.
- **Public SSH precedent on the edge**: `services/proxy-remote/prod/values.yaml:112-160`
  runs LinuxServer `openssh-server` with `service.ssh.type: LoadBalancer` +
  `externalTrafficPolicy: Local` (lines 146-152), ssh port 2222 — this is
  the existing "SSH service of type LoadBalancer" shape, but on the
  proxy-remote VPS cluster, not infra.
- **In-cluster non-HTTP port precedent on infra**: git-over-SSH —
  `gitSshPort: 22222` (`services/infra/prod/values.yaml:120-126`) opens a
  Gateway-API `gitssh` listener + svclb port, consumed by the base chart's
  traefik HelmChartConfig; needs the experimental `tcproutes` CRD scoped on
  via the adjacent `gateway-api-crds` block (lines 134-156). This is the
  repo's working answer to "TCP service on a fixed port on the node" for
  Warpgate SSH (2222 collides with the proxy-remote sshd port only on that
  edge cluster, not on infra — infra svclb ports are node-port space).
- HTTP: per-service `generic-ingress.yaml` ranges `ingress.subdomains`
  (`services/infra/prod/templates/generic-ingress.yaml`): `clusterBase: true`
  gives `<name>.<clusterName>.<domain>` with `cluster-wildcard-cert`
  (internal/LAN hosts), else `<name>.<domain>` with `wildcard-cert` (public,
  needs a `proxy.subdomains` entry in `services/proxy-remote` to route).
  The trio rule: chart entry + ApplicationSet values entry + proxy values
  entry (AGENTS.md); in-cluster-only services skip the proxy leg with a
  documented note (example `services/dev/prod/values.yaml:130-137`
  mosquitto).

## 2. Cluster ground (live, readonly MCP, 2026-12-16)

Clusters with readonly kubernetes MCP servers in this session's catalog:
`gpu, dev, grow, home, infra, media, monitoring, proxy-local` (plus
per-cluster postgres MCPs; `proxy-remote` has no readonly k8s server here).

### infra (services checklist's `infra`)
- **k3s single node**, node `infra`, Internal-IP **10.0.77.59**
  (`etcd.k3s.cattle.io/node-address`, `alpha.kubernetes.io/provided-node-ip`
  annotations), containerd `2.3.4-k3s1.36` class.
- **CNI: Flannel vxlan** (node `flannel.alpha.coreos.com/*` annotations);
  NetworkPolicy enforcement is k3s' embedded **kube-router policy agent** —
  "believed to enforce but … unproven here: no agent has pod-exec" is the
  repo's own recorded caveat
  (`services/infra/prod/templates/netpol-mcp-global-forgejo.yaml` header
  comment). The runbook's default-deny NetworkPolicy phases rest on this
  unproven enforcement + no way to test from inside without a human-run
  `kubectl exec`.
- **LoadBalancer = Klipper svclb** (`svclb-*` DaemonSet pods in kube-system
  for traefik/samba/seaweedfs-filer). No MetalLB (no `IPPool`/`Server` API),
  no kube-vip: **a LoadBalancer Service gets the node IP (10.0.77.59) on a
  port** — there is no IP pool and no second IP to hand the two Warpgate
  instances. Both would share 10.0.77.59 (different ports), and default
  pod egress SNATs to the same node IP. The runbook's "two LoadBalancer
  IPs" (I-3) and "stable, distinct egress IPs" (I-4) cannot be met by the
  stock setup; separation there is a mechanism decision (secondary IP,
  egress gateway, or per-instance NodePort + policy routing) that needs
  research/operator input.
- **cert-manager present** (`infra-cert-manager*` Deployments, live) with
  ClusterIssuer `letsencrypt-prod` plus the base wildcard-cert machinery
  (`charts/base/templates/cert-manager-issuer.yaml`,
  `cert-manager-wildcard-cert.yaml`).
- **ESO live**: `infra-external-secrets-bitwarden*` Deployments, image
  `ghcr.io/external-secrets/external-secrets:v2.15.0` (matches runbook pin).
- **CloudNativePG live**: `infra-cloudnative-pg` Deployment, image
  `ghcr.io/cloudnative-pg/cloudnative-pg:1.31.0`,
  `helm.sh/chart=cloudnative-pg-0.30.0` — operator 1.31.0 matches the
  runbook pin exactly. CRD `postgresql.cnpg.io/v1 Cluster` confirmed via
  `api_resources_list`.
- **ToolHive live**: `toolhive-operator` Deployment, image
  `ghcr.io/stacklok/toolhive/operator:v0.80.0` (chart toolhive-operator-0.80.0)
  — above the runbook's 0.77.0 floor. CRDs are
  `toolhive.stacklok.dev/v1beta1` (`MCPServer` confirmed live); proxy pods
  run `proxyrunner:v0.80.0`. Running MCPServers on infra:
  `mcp-kubernetes-readonly/admin`, `mcp-postgres-keycloak`,
  `mcp-forgejo-readonly`, `mcp-global-forgejo`. **No toolhive-operator chart
  exists under `charts/`** — ad-229/ad-230 bumps landed in
  `charts/hivetools` (chart version `2026.12.6`, deps at 0.80.0).
- **warpgate / ntfy / approvals namespaces: absent** (only 5 namespaces
  exist; 0 repo hits for `warpgate|ntfy|approve-exec`).
- Storage: `local-path` provisioner (kube-system) — the CNPG clusters'
  class — plus seaweedfs CSI classes `seaweedfs-extra`,
  `seaweedfs-important`, `seaweedfs-backups`, `seaweedfs-backup-important`
  (`services/infra/prod/templates/pvc-storage-classes.yaml`).
- Debug pod precedent: `services/infra/prod/templates/debug-whoami.yaml`.

### dev (card carries `Bucket: Dev Env`)
- Same shape: k3s single node `dev`, Internal-IP **10.0.77.12**, svclb
  LoadBalancers, local-path, cert-manager + ESO + CNPG (`dev-*` releases) +
  toolhive-operator all in `default`. Runs **Coder** (`coder` Deployment) —
  the agent workspaces (this session included) execute on dev via Coder,
  which grounds I-9 ("where OpenChamber runs"): workstation/OpenChamber-side
  per the card's Provider: Local, with Coder workspaces as the agent host.
- MCP servers on dev: `mcp-kubernetes-readonly/admin`, `mcp-forgejo`,
  `mcp-searxng`, `mcp-playwright`, `mcp-renovate`, `mcp-boards`.

**Cluster ambiguity to resolve at plan:** card checks Services `infra` but
labels `Bucket: Dev Env` and `Provider: Local`. The runbook doesn't name a
cluster. Which of 10.0.77.59 / 10.0.77.12 hosts the bastions changes I-3/I-4
numbers and the sshd `from=` pins; flag for the plan-stage question batch.

## 3. Version facts verified (live or on-disk, 2026-12-16)

| Component | Runbook expects | Lab reality | Evidence |
|---|---|---|---|
| ToolHive operator | chart ≥0.77.0 | **0.80.0** (operator v0.80.0 live on infra+dev) | `charts/hivetools/Chart.yaml:13-17`; live Deployment |
| ESO | chart 2.15.0 | **2.15.0** wrapped + live v2.15.0 | `charts/external-secrets-bitwarden/Chart.yaml:6`; live image |
| CloudNativePG operator | 1.31.0 | **1.31.0** live (chart 0.30.0 pinned) | live image; `services/infra/prod/Chart.yaml:6-8` |
| cert-manager | stable | present both clusters, `letsencrypt-prod` issuer | live; `charts/base/templates/cert-manager-issuer.yaml` |
| Warpgate | 0.32.0 chart 0.2.x | **not in repo at all** — new chart dir needed | grep 0 hits |
| ntfy | stable | **not in repo at all** — new chart dir needed | grep 0 hits |
| Barman plugin | 0.9.0 | **no precedent** (all barman blocks commented) | `charts/n8n/templates/pg-n8n.yaml` TODO block |
| OpenChamber | 2.9.1 | not deployed in-cluster (0 repo hits) — workstation side | grep |

Phase 0 pin confirmation (`helm show`, releases) is beyond a read-only
scout without network pulls; the table above grounds what is *already*
served, which mostly already meets the runbook floors.

## 4. Gotchas for the planner

1. **Secrets model mismatch (biggest)**: the runbook's entire Phase 1
   (Secrets Manager projects, bitwarden-sdk-server, ClusterSecretStore,
   per-project machine tokens, `external-secrets.io` BSM provider) does not
   match the running platform (Password Manager items via `bitwarden-cli`
   webhook, namespaced SecretStores in `default`, one shared set of
   credentials per cluster). I-1 ("confirm the Bitwarden product") is
   therefore load-bearing: if the operator's product is what the repo uses
   today, Phase 1 gets re-expressed against `bitwarden-login`-style stores
   and item UUIDs, and the store-isolation requirement (dev must not read
   admin) becomes a *per-namespace SecretStore* decision (repo precedent has
   a single store per `default` ns — `charts/external-secrets-bitwarden/templates/bitwarden-secret-store.yaml`
   renders into `$.Values.namespace`).
2. **Single-namespace convention vs the runbook's nine namespaces**: CNPG,
   ESO stores, hivetools and the forge PAT pattern all assume `default`.
   Creating per-instance namespaces is *possible* (ToolHive namespaced-mode
   flag exists, `podTemplateSpec`/`serviceAccount` per mcp entry) but every
   repo id (store name, `bitwardenIds` homes, AppSet namespace defaults in
   `services/infra/prod/templates/appset.yaml`) must be re-derived. PSS
   `restricted` labels are not used anywhere today; Warpgate's fsGroup 1000
   pod may or may not pass it — unverified.
3. **Egress/LB IP split is not achievable stock** on single-node k3s +
   Klipper svclb + Flannel (both instances leave via node IP). Distinct
   egress IPs (I-4), which the target-side `from=` address pins depend on,
   need either an operator-supplied secondary-IP/egress mechanism or a
   plan-level fallback (key-only separation, address check dropped — the
   runbook's own Unverified-items table anticipates this).
4. **NetworkPolicy enforcement unproven on these clusters** (kube-router on
   flannel, repo's own comment; no pod-exec for tests). T-11-class tests and
   the Phase 4 gate need a human-run exec or a debug-pod job — plan them.
5. **OIDC-disabled fleet vs Phase 7 gate**: the platform is deliberately
   open right now ("temporarily DISABLED" blocks); `mcpOidcConfigs` +
   `oidc.configRef` plumbing exists to add per-server auth, and
   `noIngress: true` avoids the shared public host. Reconciling "unauth
   must fail" with the fleet posture (and I-10's issuer choice — Keycloak
   already runs on infra, realm `SpencersLab`) is a plan decision.
6. **New HTTP UIs (warpgate admin ×2, ntfy, approvals) need host+cert
   choices per I-7** — the cluster-internal pattern
   (`clusterBase: true` → `<x>.infra.spencerslab.com`, `cluster-wildcard-cert`)
   exists and needs no proxy-remote leg; public exposure would. Approval
   service must be reachable from *external* targets and phones — that is
   the public-side pattern (`wildcard-cert` + proxy-remote `proxy.subdomains`
   entry), and proxy-remote deliberately runs no ESO/hivetools.
7. **`docker build` of the approval-service image is CI-only** (no daemon;
   `no-daemon, CI-deferred` is the passing shape) and the image publishes to
   the forge registry via `build-containers.yaml` on push; MCP/approval
   images referenced by digest per runbook need the digest taken from the
   forge registry post-build (the forgejo-mcp entry
   `services/infra/prod/values.yaml:346-349` shows the digest-pin style).
8. **Renovate/versioning traps**: OCI helm deps aren't renovate-tracked
   (`charts/forgejo/Chart.yaml:8` comment) — a warpgate OCI wrapper needs a
   hand/CI story; keep bare `version:`+`repository:` pairs comment-free in
   `charts:` entries; never hand-bump chart versions (CI lane).
9. **ArgoCD-only**: every manifest story here is chart+values+appset;
   runbook `kubectl apply` shapes and hand-created namespaces have no
   GitOps home yet — namespace objects would come from a chart template
   (no precedent found for agent-created namespaces in this repo).
10. **No test suite**: validation = `helm lint`/`helm template` + grep trio
    checks (AGENTS.md pipeline specifics); the runbook's T-table is runtime
    evidence the *deploy* stage/operator produces, not chunk ACs the dev
    can run locally — plan the split accordingly.

## 5. Paths the planner will want

- New charts go: `charts/warpgate/` (wrapper), `charts/ntfy/`,
  `charts/approvals/` (or an umbrella `charts/warpgate-stack/` — repo has
  both single-app and platform-chart precedents).
- Wiring: `services/infra/prod/values.yaml` (`charts:` entries near lines
  15-64, `ingress.subdomains` near 67-118, `hivetools.mcp` map near 333+)
  + `custom-values/infra/prod-values.yaml` (bitwardenIds UUIDs + per-chart
  overrides) + `services/infra/prod/templates/appset.yaml` untouched for
  existing service (it already generates per-chart apps from `charts:`).
- Approval-service container: `containers/warpgate-approvals/` (model on
  `containers/wekan-mcp/`).
- MCP servers: `hivetools.mcp.ssh-dev` / `.ssh-admin` entries (names will
  render `mcp-ssh-dev` / `mcp-ssh-admin`; services `mcp-mcp-*`-style proxy
  names per references/mcp-servers.md prefix note).
- CNPG: `pg-warpgate-*.yaml` templates per `charts/n8n/templates/pg-n8n.yaml`.
- ExternalSecrets: per `charts/coder/templates/secret-coder-db.yaml` /
  `charts/n8n/templates/secret-n8n.yaml` (basic-auth-style DB secrets:
  see `charts/home-assistant/templates/pg-home-assistant*.yaml` companions
  and the `pg-n8n-mcp-secret` managed-roles pattern).

RESULT
status: DONE
chunk: exploration
files_changed: [.agents/plans/2026/2026-12-ad-252-feat-warpgate-implementation/EXPLORE.md]
commands_run: [get_card_details(dev-boards) => pass; namespaces_list infra+dev => pass; api_resources_list Certificate/Cluster/MCPServer/ClusterSecretStore/IPPool => pass; resources_list Namespace/Deployment/Pod/Node/ClusterIssuer => pass; repo greps (warpgate/ntfy 0 hits, cnpg/oci/ESO/hivetools maps) => pass; ls charts services containers custom-values .forgejo/workflows => pass]
deviations: none
open_questions: (1) Which cluster hosts the bastions — card checks Services `infra` but carries `Bucket: Dev Env`; plan-stage question. (2) Needs research: whether distinct per-instance egress/LB IPs are achievable on single-node k3s + Klipper svclb + Flannel (secondary IP / egress-gateway options) — repo ground says stock setup cannot; the mechanism itself is research/operator territory (I-3/I-4). (3) Needs research: Warpgate official Helm chart value names (setup.*, secret injection, listener toggles) — no repo ground exists; runbook marks them unverified and the live-source check is `helm show values`, which needs a network pull outside scout scope. (4) Bitwarden product question I-1 is sharpened by ground: the lab runs Password-Manager-items-via-bw-cli, not Secrets Manager — plan must resolve which product the operator's inputs assume.
next_suggested: agent-research on Warpgate chart values + egress-IP mechanisms, then plan with the placeholder-directive; include the cluster-choice and OIDC-posture items in the batched plan-question round.
