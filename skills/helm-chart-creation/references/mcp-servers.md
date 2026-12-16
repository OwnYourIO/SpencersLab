# MCP Servers on the ToolHive Platform (`charts/hivetools`)

How to add an MCP server to the lab's ToolHive platform. **MCP servers are
NOT standalone charts and NOT kubectl-applied manifests.** They are entries in
an `mcp:` map that `charts/hivetools` renders into ToolHive CRDs, synced by
ArgoCD like everything else in this repo.

## Platform architecture (every cluster)

`charts/hivetools` is deployed on **every cluster** through the `base` chart's
generic `charts:` list (`charts/base/values.yaml` → `charts: hivetools:`).
Base renders `<serviceName>-charts-appset`, which creates one
`<svc>-hivetools` Application per cluster (`ServerSideApply: "true"`).

- **Default servers:** `mcp-kubernetes-readonly` + `mcp-kubernetes-admin` —
  defined in `charts/hivetools/values.yaml` (see the RBAC access model section
  below).
  All MCPServers are named `mcp-*` (the `mcp-` prefix is part of the server
  name); ToolHive derives Service names as `mcp-<serverName>-{proxy,headless}`,
  so services render as `mcp-mcp-*`. Ingress paths stay `/<name>` /
  `/postgres-<name>` (paths are the external contract and do NOT carry
  the prefix).
- **Ingress host:** `mcp.<subDomain|clusterName>.<domain>` — the repo
  convention for cluster-scoped hostnames (subDomain-if-set-else-clusterName).
  home renders `mcp.home-lab.<domain>` (its subDomain; DNS and the wildcard
  cert both follow the subDomain). TLS from `cluster-wildcard-cert`
  (`charts/base/templates/cert-manager-wildcard-cert.yaml`). Examples:
  `mcp.gpu.spencerslab.com`, `mcp.home-lab.spencerslab.com`.
- **OIDC:** shared Keycloak `MCPOIDCConfig` (`keycloak`), one shared `mcp`
  client. Every cluster reuses the same Bitwarden `mcp-sso` item — the UUID +
  `keycloak.realm` live under `hivetools:` in each
  `custom-values/<svc>/prod-values.yaml`.
  **Status (2026-09): temporarily DISABLED** — every per-server `oidc:` block
  (and the postgres template's `oidcConfigRef`) is commented out so the
  servers are usable without Keycloak sign-in while the OIDC rollout is
  pending. The MCPOIDCConfig + mcp-sso secret stay deployed; re-enabling is
  just uncommenting the `oidc:` blocks (grep for "OIDC temporarily disabled").
- **Service-specific servers** (in-cluster URLs, external-service tokens,
  knowledge PVCs) live under the `hivetools:` key in
  `services/<svc>/prod/values.yaml` — Helm deep-merges chart values < service
  values < custom-values, so `hivetools.mcp` maps merge (lists replace). Their
  ExternalSecret templates live in `services/<svc>/prod/templates/` (the gpu
  umbrella chart), NOT in `charts/hivetools/templates/` — gpu-only templates
  would render broken sentinel ExternalSecrets on every other cluster.

## When to use

Use this recipe whenever you need to expose a new MCP server (upstream image
or an in-repo image from `containers/`) at
`https://mcp.<subDomain|clusterName>.<domain>/<name>`.

First decide the scope:

- **Every cluster** → add the entry under `mcp:` in
  `charts/hivetools/values.yaml`. Only do this for servers with no
  cluster-specific URLs/credentials (the `mcp-kubernetes` server is the model).
- **One service/cluster** (the common case) → add the entry under
  `hivetools.mcp` in `services/<svc>/prod/values.yaml`, with any secret
  templates in `services/<svc>/prod/templates/` and real UUIDs in
  `custom-values/<svc>/prod-values.yaml`. Live example: the 12 extra servers
  + 5 Postgres DB servers on gpu.

Do not:

- Create a new chart under `charts/<mcp-server>/` for an MCP server.
- Ship `k8s/` manifests meant for `kubectl apply` — ArgoCD applies everything.
- Add ApplicationSet entries or `ingress.subdomains` proxy entries — the
  hivetools chart already owns routing for every `mcp.<name>` entry.
- Put service-specific templates in `charts/hivetools/templates/` — they
  render on every cluster.

## Architecture recap

Platform pieces in `charts/hivetools/`:

| File | Role |
|---|---|
| `templates/generic-mcpserver.yaml` | Renders one `toolhive.stacklok.dev/v1beta1 MCPServer` per enabled `mcp.<name>` entry. |
| `templates/generic-mcpconfigmap.yaml` | Renders one `ConfigMap mcp-<name>-config` (key `config.toml`) per enabled `mcp.<name>` entry declaring `configFile`; entries without it render nothing. |
| `templates/generic-mcp-ingress.yaml` | Single shared Traefik `Ingress` on host `mcp.<subDomain\|clusterName>.<domain>` (TLS from `cluster-wildcard-cert`); adds one `path: /<name>` route per enabled server that does not set `noIngress: true`, to the operator-derived Service `mcp-mcp-<name>-proxy:<mcpPort>` (paths do not carry the `mcp-` prefix). |
| `templates/mcp-middleware.yaml` | Traefik middleware `normalize-mcp-path` — strips the `/<name>` prefix (`^/[^/]+(/.*)$` → `$1`) before the request reaches the server. |
| `templates/mcpoidcconfig-keycloak.yaml` | Shared `MCPOIDCConfig` named `keycloak` (issuer `https://login.<domain>/realms/<realm>`, client `{{ .Values.keycloak.clientId }}`, client secret from ExternalSecret `mcp-sso`). Referenced per server via `oidcConfigRef`. |
| `templates/rbac-kubernetes-mcp.yaml` | ServiceAccount + ClusterRole/Binding `kubernetes-mcp` for the kubernetes server (see RBAC section). |
| `templates/secret-postgres-mcp.yaml` | One ExternalSecret per `postgresMcp.databases` entry. |

Service-specific secret templates (gpu today) live in
`services/gpu/prod/templates/`: `secret-github-mcp.yaml`,
`secret-grafana-mcp-token.yaml`, `secret-homeassistant-mcp.yaml`,
`secret-wekan-mcp.yaml`, plus `pvc-knowledge-default.yaml` (10Gi fallback PVC,
gated off on gpu by `shared-storage.knowledge`). They read
`index .Values "bitwardenIds" "<name>"` — sentinels in the umbrella's
top-level `bitwardenIds:` (`services/gpu/prod/values.yaml`), real UUIDs at
the top level of `custom-values/gpu/prod-values.yaml`.

At runtime the ToolHive operator creates, per server:

- a StatefulSet pod `mcp-<name>-0` (the MCP server itself; labels
  `toolhive-name=mcp-<name>`, `toolhive-transport=<transport>`), and
- a proxy Deployment `mcp-<name>-<hash>` plus Service `mcp-mcp-<name>-proxy`
  that the ingress routes to (the operator prefixes service names with `mcp-`).

The server container runs inside the pod alongside ToolHive's proxy; the
container in any `podTemplateSpec` you supply **must be named `mcp`**.

## `mcp.<name>` entry fields

Add an entry under `mcp:` in `charts/hivetools/values.yaml` (all clusters) or
under `hivetools.mcp` in `services/<svc>/prod/values.yaml` (one cluster):

```yaml
mcp:
  <name>:
    enabled: true                 # both templates accept true; see gotcha below
    image: <registry>/<image>:<pinned-tag>   # REQUIRED, never :latest in prod
    transport: streamable-http    # REQUIRED; or stdio
    mcpPort: 8080                 # REQUIRED; container port == proxy Service port
    oidc:
      audience: <name>            # unique per server, usually the entry name
    env:                          # plain (non-secret) env vars
      - name: SOME_URL
        value: "https://..."
    args: []                      # optional container args
    configFile:                   # optional; content → ConfigMap mcp-<name>-config
      content: |                  # rendered verbatim under key config.toml
        <file content>
    secrets:                      # optional; see Secrets recipe
      - name: <externalsecret-name>
        key: <key-in-target-secret-data>
        targetEnvName: <ENV_VAR_NAME>
    serviceAccount: <sa-name>     # optional, for in-cluster API access
    resources:
      limits: { cpu: '200m', memory: '256Mi' }
      requests: { cpu: '50m', memory: '64Mi' }
    podTemplateSpec:              # optional pod/container overrides
      spec:
        containers:
          - name: mcp             # MUST be named "mcp"
            securityContext:
              runAsUser: 65532
              runAsGroup: 65532
              runAsNonRoot: true
              allowPrivilegeEscalation: false
              capabilities:
                drop: [ALL]
```

Field notes:

- **`transport`**: `streamable-http` for servers that already speak HTTP MCP
  (set `mcpPort` to the server's listen port). `stdio` servers get ToolHive's
  proxy wrapper (the common `mcp/*` images use this).
- **`mcpPort`** is both the container port and the port of the generated
  `mcp-mcp-<name>-proxy` Service that the ingress targets. `proxyPort` is rendered
  by `generic-mcpserver.yaml` only when it is set explicitly — normally you
  only need `mcpPort`.
- **`oidc`**: presence of the block opts the server into the shared Keycloak
  `MCPOIDCConfig` (`oidcConfigRef.name: keycloak`) with the given `audience`.
  Omit `oidc` (or set it null) to opt out of OIDC — only do this for
  deliberately public servers.
- **`secrets[].key`** refers to a key in the ExternalSecret's *target* Secret
  data (e.g. `WEKAN_TOKEN` after templating), not the Bitwarden field name.
- **`secrets[]` is a list-map keyed by the Secret `name`** (CRD
  `x-kubernetes-list-type: map`): at most one entry per Secret, or the API
  server rejects the MCPServer at apply time. A Secret that contributes
  several env vars is consumed via the `mcp` container's `envFrom.secretRef`
  in `podTemplateSpec` instead — working example: the gpu `homeassistant`
  entries against the two-key `homeassistant-mcp` Secret.
- **`configFile`**: for servers configured by a mounted file rather than by
  args — kubernetes-mcp-server is the live case (v0.0.68 dropped every
  runtime flag and added no env-var alternative, so the mounted file is the
  only config route). `configFile.content` renders verbatim into ConfigMap
  `mcp-<name>-config` (key `config.toml`) via
  `templates/generic-mcpconfigmap.yaml`; the `mcp` container points at it
  with `--config /etc/kubernetes-mcp-server/config.toml`. The volume must
  ride `podTemplateSpec` because the MCPServer CRD's `spec.volumes` is
  hostPath-only, and mounts the dirname as a **directory, not subPath** —
  subPath projections never refresh on ConfigMap edits. Entries without
  `configFile` render no ConfigMap; the gate is the map's presence, not its
  `content`, so `content: ""` renders an empty `config.toml` that still
  shadows the image-baked default. Tier contract: "Config-file delivery
  (flag-less binaries)" in the Kubernetes access-model section.
- **`enabled`**: both `generic-mcpserver.yaml` and `generic-mcp-ingress.yaml`
  check `ne ($config.enabled | toString) "false"`, so a server is rendered
  unless it is explicitly `enabled: false` (which removes both its MCPServer
  and its ingress route). Keep `enabled: true` explicit for clarity. A service
  can disable a server it inherited by setting `enabled: false` under its
  `hivetools.mcp.<name>` key.
- **`noIngress`**: `true` keeps the MCPServer but publishes no
  `mcp.<subDomain|clusterName>.<domain>/<name>` route on the shared ingress
  (the endpoint stays in-cluster). The host is unauthenticated wherever the
  entry carries no `oidc`, so a tier holding a write credential can set this
  instead of relying on a NetworkPolicy. No entry uses the flag today: the
  cf-251 write tier (`global-forgejo` on infra) was exposed on the shared
  ingress by the owner directive of 2026-12-12, its boundary the PAT's write
  scopes — the flag stays chart-supported for future opt-outs.

## Secrets recipe (ExternalSecret + Bitwarden)

If the server needs credentials:

1. Create the ExternalSecret template. For a service-specific server it goes
   in `services/<svc>/prod/templates/secret-<name>.yaml` (an ExternalSecret in
   `namespace: default`) pulling from the appropriate Bitwarden store:

    - `bitwarden-login` — username/password items; use `property: password`
      (and `property: username` if needed). Example: `secret-wekan-mcp.yaml`,
      `secret-homeassistant-mcp.yaml`.
    - `bitwarden-fields` — custom fields on an item (`property: <field-name>`).
      Example: `secret-github-mcp.yaml`.
    - `bitwarden-uri` — the item's URI value. Example: the `HA_URL` half of
      `secret-homeassistant-mcp.yaml`.

    Template shape (copy the boilerplate lines verbatim — they keep ArgoCD
    from reporting a diff):

    ```yaml
    apiVersion: external-secrets.io/v1
    kind: ExternalSecret
    metadata:
      name: <name>
      namespace: default
    spec:
      refreshInterval: 1h
      target:
        name: <name>
        creationPolicy: Owner
        template:
          engineVersion: v2
          data:
            <ENV_VAR_NAME>: "{{ `{{ .token }}` }}"
      data:
        - secretKey: token
          sourceRef:
            storeRef:
              name: bitwarden-login
              kind: SecretStore
          remoteRef:
            key: '{{ index .Values "bitwardenIds" "<name>" }}'
            property: password
            # Boiler plate needed for ArgoCD to not complain about a mismatch.
            conversionStrategy: Default
            decodingStrategy: None
            metadataPolicy: None
    ```

2. Add the sentinel where the template's `.Values.bitwardenIds` resolves:

    - Service umbrella template → top-level `bitwardenIds:` in
      `services/<svc>/prod/values.yaml` (the gpu pattern).
    - Template inside `charts/hivetools/` (all-cluster server) →
      `bitwardenIds:` in `charts/hivetools/values.yaml`.

    ```yaml
    bitwardenIds:
      <name>: OVERRIDE_VIA_CUSTOM_VALUES
    ```

3. Add the real Bitwarden item UUID in
   `custom-values/<svc>/prod-values.yaml` — top-level `bitwardenIds:` for
   umbrella templates, `hivetools.bitwardenIds:` for hivetools-chart
   templates. The Bitwarden item must exist first — until it does, the
   ExternalSecret stays unready and the server pod cannot start (a visible
   failure, not a silent one).

4. Wire the secret into the server entry: `secrets:` takes **one entry per
   Secret name** (single-key Secret, github pattern); a Secret that
   contributes several env vars is consumed via the `mcp` container's
   `podTemplateSpec` `envFrom.secretRef` (gpu homeassistant pattern).

## What is NOT needed (vs a normal service)

Adding an MCP server skips the usual service trio because hivetools is already
wired into **every cluster via base's `charts:` list** (no per-service
ApplicationSet entry needed for the platform itself):

- No ApplicationSet entry.
- No `ingress.subdomains` proxy entry — `generic-mcp-ingress.yaml` adds the
  `mcp.<subDomain|clusterName>.<domain>/<name>` route automatically for every
  enabled server.
- No `custom-values/` entry unless the server has secrets (then only the
  UUID for its ExternalSecret, placed per the Secrets recipe).

## Kubernetes MCP servers: access model (RBAC)

Every cluster gets TWO kubernetes MCP servers (chart defaults in
`charts/hivetools/values.yaml`, RBAC in
`charts/hivetools/templates/rbac-kubernetes-mcp.yaml`):

| Server | ServiceAccount / ClusterRole | Tier |
|---|---|---|
| `mcp-kubernetes-readonly` | `kubernetes-mcp-readonly` | Read tier only; `read_only = true` in its mounted `config.toml` also hides write tools from `tools/list` |
| `mcp-kubernetes-admin` | `kubernetes-mcp-admin` | Read tier + restart/rollout tier (may be extended later — user decision 2026-09) |

RBAC is the enforcement boundary for both. The read tier is shared (one
`define` in the template); the admin role adds the restart tier on top.

**Read tier** (view-equivalent get/list/watch across the cluster):

- Core: configmaps, endpoints, PVCs(+status), pods(+log/status), services,
  serviceaccounts, namespaces, events, limitranges, resourcequotas, bindings.
- Workloads: deployments/statefulsets/daemonsets/replicasets (+scale/status),
  controllerrevisions, cronjobs/jobs, HPAs, PDBs, ingresses, networkpolicies.
- RBAC: clusterroles/clusterroles/rolebindings/roles (read).
- Metrics: `metrics.k8s.io` nodes + pods (nodes_top/pods_top).
- **Nodes: get/list/watch + `nodes/proxy` get** (kubelet API proxy for
  `nodes_log` / `nodes_stats_summary`).
- **Storage: persistentvolumes + storageclasses** (PVC debugging).
- CRDs used in the lab: argoproj.io (read-only), toolhive.stacklok.dev,
  external-secrets.io, postgresql.cnpg.io, k8s.mariadb.com, traefik.io,
  cert-manager.io, monitoring.coreos.com, upgrade.cattle.io, helm.cattle.io,
  plus CRD discovery itself.

**Restart tier:**

- `pods` **delete** cluster-wide (restart-by-pod-delete) + `pods/eviction`
  create (PDB-safe eviction).
- `patch`/`update` on deployments, statefulsets, daemonsets, replicasets
  (apps) and replicationcontrollers — enough for `rollout restart`-style
  pod-template patches, including Server-Side Apply.
- `get`/`patch`/`update` on deployments/scale, statefulsets/scale,
  replicasets/scale, replicationcontrollers/scale (`resources_scale` tool).

**Denied tier (explicit):**

- **secrets — no verb at all.** Kubernetes `list`/`watch` return full Secret
  objects, `.data` included (the API does no field redaction), so even
  "names only" is impossible via RBAC. Not granting any verb is the only way
  to keep contents private. (This partially reverses the 2026-09 plan, which
  assumed list/watch exposed only names.)
- `pods/exec`, `pods/portforward`, pods `create`
  (`pods_run`), workload create/delete, argoproj.io writes, the helm
  toolset (server runs default toolsets only).
- Note: on the **admin** server, `pods_exec`, `pods_run`, `resources_delete`,
  etc. still APPEAR in the MCP `tools/list` output — kubernetes-mcp-server has
  no per-verb tool gating. Calling them 403s. RBAC is the boundary, not tool
  visibility. The **readonly** server sets `read_only = true` in its mounted
  `config.toml`, which hides the write tools entirely — the same hiding
  semantics as the flag it replaced, never enforcement.

**GitOps mechanics for restarts:**

- **Prefer restart-by-pod-delete.** The owning controller recreates the pod
  from the git-sourced spec — no drift, no second rollout.
- A `rollout restart`-style workload patch adds a pod-template annotation
  (e.g. `kubectl.kubernetes.io/restartedAt`) that git doesn't have. ArgoCD
  selfHeal sees it as drift and reverts it → expect a **second rolling
  update** when it does. Not harmful, but plan for it.
- **ArgoCD syncs cannot be triggered** through this server: argoproj.io is
  read-only, and a literal `argocd app sync` needs ArgoCD's own API/token
  anyway. Deliberately out of scope — revisit separately if wanted.

### Config-file delivery (flag-less binaries)

kubernetes-mcp-server v0.0.68 (upstream PR #1423 "Config rework") removed
every runtime CLI flag: only bootstrap flags remain (`--config`,
`--config-dir`, `--version`), and HTTP mode requires `port` in the TOML —
no env-var route exists for any dropped setting. Both tiers get their config
from per-tier ConfigMaps (`mcp-kubernetes-{readonly,admin}-config`, key
`config.toml`, rendered by `templates/generic-mcpconfigmap.yaml` from
`configFile.content`), volume-mounted through `podTemplateSpec` at
`/etc/kubernetes-mcp-server` and read via
`--config /etc/kubernetes-mcp-server/config.toml`.

readonly tier `config.toml` (admin's is byte-identical minus the
`read_only = true` line):

```toml
port = "8080"
stateless = true
read_only = true
```

The bytes are contractual: `port` is a quoted string, and unknown TOML keys
fail startup hard — do not add `kubeconfig`/`toolsets` keys "for clarity"
(in-cluster config via the ServiceAccount and the default `["core","config"]`
toolsets are already correct). The mount shadows the image-baked
`/etc/kubernetes-mcp-server/config.toml`, which sets `port` only — a
zero-arg boot is stateful with write tools visible, unacceptable for the
readonly tier, so the explicit `--config` always ships. `stateless` applies
at startup only, and MCPServer pods carry no reloader annotation: config
edits roll with the pod restart, not before it. `configuration_view` is
disabled by default in HTTP mode since v0.0.68 — absent from `tools/list`
on both tiers, expected behavior, not drift.

History: before v0.0.68 these settings were runtime args
(`--port 8080 --stateless --read-only` on the v0.0.65-era readonly
tier); a Renovate bump carried that pin across the boundary and
crash-looped both tiers on every cluster (2026-10 incident). Standing
mitigations:

- `renovate.json` floors the image with `allowedVersions: ">= v0.0.68"`.
  The floor bounds downward only — a future config-surface rework (0.0.90,
  0.1.0, 1.0.0) is still proposable; what gates the fleet is that no
  automerge applies to this package (a human merges every bump) and
  `tests/services/hivetools-kubernetes-mcp-toml.sh`, which asserts the
  args/TOML/mount contract and sweeps every `mcp:` entry repo-wide.
- The pin is `v0.2.0` (Renovate PR #41, merged 2026-12-14); do not "fix" the
  floor down to v0.0.68. The multi-arch `v0.0.68` container tag was never
  published (upstream #1560, fixed in v0.0.69) and Renovate only proposes
  forward from the current pin.
- Standing hazard for any config-surface-sensitive MCP image: `charts/hivetools`
  ships from `main` by path with no chart-version pin, so a Renovate image
  bump in chart defaults re-renders and re-deploys on EVERY cluster at
  merge time — no canary, no release PR.

## In-repo images (`containers/<name>`)

If the MCP server is built in this repo (see the `container-creation` skill),
the forge `build-containers.yaml` workflow is tag-based: a `prod`-role main
merge (or a `workflow_dispatch` run) publishes the `:yy.mm.N` calendar tag
plus the rolling `:latest` / `:main` tags to every destination of the
enumerated `PUSH_CONTAINER_*` fleet (owner ruling 2026-12-10: the
enumeration IS the config; the lab's fleet is forge-only, so new builds land
as `<instance-host>/curatedforest/<name>` — older images also exist on
`ghcr.io/ownyourio/<name>`), and a PR pushes
`pr-<branch>-<sha>` to the instance registry only.

- **Pin `mcp.<name>.image` to the newest published `:yy.mm.N` calendar tag** —
  the repo standard (see "Image tag pinning" in the helm-chart-creation
  skill). Renovate proposes the bump when a newer tag is published.
- **Brand-new container with no build yet**: reference the rolling `:main`
  tag and add `imagePullPolicy: Always` to the `podTemplateSpec` `mcp`
  container (the MCPServer top level does not render a pull policy), with a
  note to pin to a `:yy.mm.N` calendar tag once the first build lands.
  Expect a transient ImagePullBackOff until the workflow publishes the image
  — see `hivetools.mcp.renovate` in `services/gpu/prod/values.yaml` for this
  pattern.
- **Ordering dependency**: the container change must merge and the workflow
  must complete before the pin resolves. Verify the actual tag via GHCR
  (`https://ghcr.io/v2/ownyourio/<name>/tags/list` with an anonymous pull
  token) rather than assuming the next calendar N.

## Pattern recipes

Concrete, reusable patterns built on this platform. Live examples are gpu
service values (`services/gpu/prod/values.yaml` under `hivetools:`) and gpu
umbrella templates (`services/gpu/prod/templates/`).

### Read-only Postgres MCP (CNPG)

Expose read-only SQL access to a CloudNativePG database as an MCP server,
without handing the MCP pod the app's write-capable credentials. It is a
list-driven pattern: one `postgresMcp` block renders N servers + N secrets.
Live examples (gpu): `postgres-coder`, `postgres-flowise`,
`postgres-langflow`, `postgres-n8n`, `postgres-open-webui`.

**Security model (defense in depth):**

- *DB layer — the real boundary:* a dedicated `readonly` role granted only the
  PG14+ predefined `pg_read_all_data` role (read everything, write nothing).
  The app's write credentials never reach the MCP pod.
- *App layer:* `enterprisedb/pg-airman-mcp` (maintained successor of the
  unmaintained `crystaldba/postgres-mcp`, final release `0.3.0`) runs with
  `--access-mode=restricted` and `ALLOW_COMMENT_IN_RESTRICTED=false` —
  airman's restricted mode defaults to allowing `COMMENT ON` writes, the one
  place it is looser than crystaldba 0.3.0. One process serves every session
  through a single shared pool (min 1 / max 5, airman's built-in default) on
  the native `streamable-http` transport; the stdio/supergateway
  process-per-session wrapper is gone, and with it the cold-start race that
  failed the first `tools/call` of every new session
  (crystaldba/postgres-mcp#223).

**Three cooperating pieces, all driven by one list:**

| Piece | Where | What |
|---|---|---|
| `postgresMcp.databases` | chart `values.yaml` (empty by default) or a service's `hivetools.postgresMcp.databases` | One entry per DB (`name`, `bitwardenIdKey`, `database`); the shared server settings live once in the `postgresMcp` block. |
| `generic-postgres-mcpserver.yaml` | `templates/` | Ranges the list → one `MCPServer mcp-postgres-<name>` per entry (audience `mcp-postgres-<name>` when OIDC is re-enabled, secret `postgres-mcp-<name>`). |
| `secret-postgres-mcp.yaml` | `templates/` | Ranges the same list → one ExternalSecret per entry composing `AIRMAN_MCP_DATABASE_URL`. |

**Add a database in 3 steps:**

1. **CNPG managed role** in the cluster manifest
   (`charts/<app>/templates/pg-<app>.yaml` or
   `services/gpu/prod/templates/pg-<name>.yaml`):

   ```yaml
   managed:
     roles:
       - name: readonly
         ensure: present
         login: true
         inherit: true
         inRoles:
           - pg_read_all_data
         connectionLimit: 5
         passwordSecret:
           name: pg-<name>-mcp-secret
   ```

2. **Role-password ExternalSecret** next to the cluster. The username is
   hardcoded to the role name; only the password comes from Bitwarden (see the
   "hardcode + fetch" technique below). The LOGIN item's username must equal
   the role name (`readonly`):

   ```yaml
   apiVersion: external-secrets.io/v1
   kind: ExternalSecret
   metadata:
     name: pg-<name>-mcp-secret
   spec:
     refreshInterval: 1h
     secretStoreRef: { name: bitwarden-login, kind: SecretStore }
     target:
       name: pg-<name>-mcp-secret
       creationPolicy: Owner
       template:
         engineVersion: v2
         data:
           username: readonly
           password: '{{ `{{ .password }}` }}'
     data:
       - secretKey: password
         remoteRef:
           key: {{ index .Values "bitwardenIds" "mcp-pg-<name>" }}
           property: password
           conversionStrategy: Default
           decodingStrategy: None
           metadataPolicy: None
   ```

3. **Wire it up:** add the entry to `postgresMcp.databases` (in the service's
   `hivetools:` block), the sentinel `mcp-pg-<name>: OVERRIDE_VIA_CUSTOM_VALUES`
   under the chart's `bitwardenIds`, and the real UUID under `hivetools:` in
   `custom-values/<svc>/prod-values.yaml`.

`AIRMAN_MCP_DATABASE_URL` is composed in `secret-postgres-mcp.yaml`; the host is
deterministic: `pg-<name>-rw.<ns>.svc.cluster.local:5432`. Password escaping
is covered in Techniques below.

**Credential reuse (temporary):** until a dedicated readonly item exists, the
role's `bitwardenIdKey` may point at the app's own DB LOGIN item (same
password). Swap in a dedicated item/UUID when it's created.

### Grafana MCP (service-account token, two tiers)

`grafana/mcp-grafana` authenticates to Grafana with a service-account bearer
token, not the Keycloak OAuth. The server is split into two privilege tiers
(same pattern as the kubernetes/HA servers):

- **`grafana-readonly`** — `--disable-write` flag + a **Viewer** SA token
  (`grafana-mcp-token` secret). Read-only enforced twice: server-side flag and
  token role.
- **`grafana-admin`** — no `--disable-write`, uses a separate **Admin** SA
  token (`grafana-mcp-admin-token` secret). The admin token's Bitwarden item
  must exist before the server can start (ExternalSecret stays unready
  otherwise — a visible failure).

Gotcha (both tiers): **`--allowed-hosts '*'` is required.** mcp-grafana
validates Host/Origin (DNS-rebinding protection); the ToolHive proxy rewrites
Host to the backend ClusterIP, which is otherwise rejected with **403**.

Each token is the `password` field of a Bitwarden LOGIN item
(`bitwarden-login` store), wired via `secrets[]` →
`GRAFANA_SERVICE_ACCOUNT_TOKEN`. `GRAFANA_URL` is the public Grafana ingress
(the monitoring stack may live on another cluster). See
`hivetools.mcp.grafana-readonly` / `grafana-admin` in
`services/gpu/prod/values.yaml` +
`services/gpu/prod/templates/secret-grafana-mcp-token.yaml` and
`secret-grafana-mcp-admin-token.yaml`.

### Home Assistant MCP (two tiers, same token)

`zorak1103/ha-mcp` is split into `homeassistant-readonly` /
`homeassistant-admin`. HA tokens have no roles, so both tiers use the SAME
`homeassistant-mcp` secret (token + URL); the tier is enforced server-side by
ha-mcp's native `READ_ONLY_MODE=true` env on the readonly server (hides write
tools from the catalog and blocks write calls at runtime).

### Private-repo access via initContainer clone

For an MCP server that needs the repo's contents but no runtime GitHub auth
(e.g. `renovate`, which validates/dry-runs `renovate.json`): an initContainer
git-clones the private repo into a shared emptyDir using an existing PAT; the
`mcp` container reads the clone and needs no GitHub credentials itself.

- Reuse an existing PAT secret (e.g. `github-mcp`'s
  `GITHUB_PERSONAL_ACCESS_TOKEN`) via `secretKeyRef` in the initContainer.
- Clone `--depth 1 --branch main` into `/workspace` (an emptyDir shared with
  the `mcp` container).
- **Make the clone idempotent: `rm -rf <dest>` before `git clone`.** The
  emptyDir survives container restarts within the same pod; on any in-place
  restart (node blip, OOM) the init container re-runs against the previous
  clone and `git clone` exits 128 ("destination path already exists") →
  permanent CrashLoopBackOff (seen live with renovate, 2026-09-07).
- stdio transport is single-connection by design (one session at a time).
- Heavy tools (Renovate dry-runs) need real resources (~2 CPU / 4Gi limit) and
  writable scratch dirs (`HOME=/tmp`, `RENOVATE_BASE_DIR=/cache` emptyDirs)
  under `readOnlyRootFilesystem: true`.

See `hivetools.mcp.renovate` in `services/gpu/prod/values.yaml`.

## Techniques & gotchas

- **ESO template inside Helm → backtick-escape it.** ExternalSecret
  `target.template.data` values are Go templates evaluated by ESO at sync time,
  *not* by Helm. Pass them through literally by wrapping in a Helm raw string:
  `password: '{{ `{{ .password }}` }}'`. Without the backticks, Helm evaluates
  `{{ .password }}` itself and renders it empty.
- **Hardcode a value next to a fetched one.** Put the literal in
  `target.template.data` (`username: readonly`) and reference fetched keys with
  the backtick technique; only fetched fields need a `data[].remoteRef`.
- **Percent-encode passwords for URIs.** In an ESO template,
  `{{ .password | urlquery | replace "+" "%20" }}` percent-encodes every
  non-unreserved character — the full charset, unlike a hand-rolled `replace`
  chain. `urlquery` renders spaces as `+` (query-string style), so normalize
  them back to `%20` for the URI userinfo component.
- **`imagePullPolicy` belongs on the pod container, not the MCPServer.** The
  MCPServer top level doesn't render a pull policy; set `imagePullPolicy: Always`
  on the `mcp` container (and any initContainer) in `podTemplateSpec` when the
  tag is mutable (e.g. `:main`).
- **`deletionPolicy: Delete`** on credential/token ExternalSecrets so the target
  Secret is removed when the ExternalSecret is pruned — no orphaned credential.
- **Keep service-specific templates out of `charts/hivetools/templates/`.**
  Everything there renders on every cluster; gpu-only ExternalSecrets would
  render broken sentinels elsewhere (they live in
  `services/gpu/prod/templates/`).

## Validation

1. `helm lint charts/hivetools`
2. Render and inspect:

   ```
   helm template hivetools charts/hivetools \
     --set domain=test.example.com \
     --set clusterName=testcluster \
     --set bitwardenIds.<name>=test-uuid \
     --set keycloak.realm=test
   ```

   Confirm: the `MCPServer mcp-<name>` renders (image, transport, mcpPort,
   `oidcConfigRef` with audience, env/secrets), the `ExternalSecret <name>`
   renders with your test UUID, and the ingress contains
   `host: mcp.testcluster.test.example.com` with `path: /<name>` →
   `mcp-mcp-<name>-proxy` (add `--set subDomain=test-lab` to check the
   subDomain host form). Grep the output for `OVERRIDE_`: no sentinel may
   appear in the new server's rendered resources (hits from other servers'
   sentinels are expected in an isolated render and are resolved by
   `custom-values/` at deploy time).
3. Post-sync: `kubectl get pods -l toolhive-name=<name>` shows `<name>-0`
   and the `<name>-*` proxy Running; check the server log for its startup
   line; exercise `tools/list` through
   `https://mcp.<subDomain|clusterName>.<domain>/<name>/mcp` with a Keycloak
   token for client `mcp` carrying the server's audience.

Worked example of a full in-repo MCP server wired this way: `wekan`
(`containers/wekan-mcp` + `hivetools.mcp.wekan` in
`services/gpu/prod/values.yaml` +
`services/gpu/prod/templates/secret-wekan-mcp.yaml`).
