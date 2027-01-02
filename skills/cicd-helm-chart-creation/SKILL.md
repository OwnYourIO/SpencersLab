---
name: cicd-helm-chart-creation
description: Create or modify Helm charts and ArgoCD service wiring in the SpencersLab GitOps repo. Use this skill whenever creating a new Helm chart under charts/, adding a service to the ApplicationSets under services/, wiring Bitwarden ExternalSecrets for a service, adding proxy/ingress entries, deciding between a custom chart and an external/official chart, or validating chart changes with helm lint/template — even if the user doesn't name this skill directly.
---

# Helm Chart Creation (SpencersLab)

End-to-end workflow for adding services to SpencersLab. Every workload
chart in `charts/` is built on the bjw-s `app-template` library chart
and deployed by ArgoCD ApplicationSets — the one exception is
`charts/generic-k8s`, the dep-less sibling definition chart consumers
pull as a `file://` dep (`references/generic-k8s.md`). **ArgoCD
applies everything — never `kubectl apply` from this repo.**

Related skills:

- `helm-bjw-s-chart` — upstream app-template API reference. Load it alongside
  this skill for any chart work; this skill is the repo workflow, that one is
  the values schema. **Precedence:** for charts under `charts/`, the repo's
  74 other charts (55 app-template nested siblings + 19 wrapper/upstream
  consumers) and this skill override that skill's generic library guidance —
  cross-check it, follow it only where it matches the repo idiom. The
  mislead class, named explicitly: its Quick Start / Core Structure /
  `assets/templates/` document the standalone-`common`-dep +
  parent-side-loader shape (top-level `values.yaml` keys + the one-line
  `templates/common.yaml` loader) — a legitimate upstream consumption of the
  same library, but NOT the repo idiom; do not copy that shape into
  `charts/`. It is hash-pinned in `skills-lock.json` (source
  `obeone/claude-skills`) — provenance-locked, never edit it; this repo
  skill is the sanctioned override surface. What happened: cf-133's C04
  built the 1/75 hybrid under that misguidance; the owner review caught it;
  C06 conformed the chart, so post-C06 `charts/audio-ad-detection` is the
  in-repo exemplar.
- `cicd-container-creation` — build the custom image a chart consumes
  (`containers/`).

Deep-dives in `references/` (read on demand, not upfront):

- `references/chart-templates.md` — Chart.yaml / values.yaml / template bodies,
  custom-vs-external decision, worked examples.
- `references/values-and-appset.md` — three-tier value loading, ApplicationSet
  wiring, the multi-deploy `chart:` field, Go template safety, cluster-wide
  charts via base's `charts:` list (rollout duplicates, per-service
  extensions), subDomain/cluster-scoped hostnames, and moving templates
  between a chart and a service umbrella (ownership-flip races).
- `references/storage-and-secrets.md` — Bitwarden stores, env vars by app type,
  shared SeaweedFS storage pattern.
- `references/mcp-servers.md` — adding MCP servers as `mcp.<name>` entries on
  the ToolHive platform (`charts/hivetools`, deployed cluster-wide via base's
  `charts:` list; service-specific servers under the service's `hivetools:`
  values key). Covers MCPServer CRDs, shared ingress/OIDC, secrets recipe,
  in-repo image pinning, the kubernetes server's RBAC access model, plus
  pattern recipes: read-only Postgres/CNPG, Grafana service-account token,
  and initContainer repo-clone.
- `references/proxying.md` — how traffic reaches services: proxy-remote
  (zerotrust edge, SSH :2222) → autossh tunnel (remote-forward :443) →
  proxy-local hub traefik (crowdsec/geoblock/SSO routing, ExternalName
  fan-out) → owning cluster's traefik. Cluster-scoped host conventions
  (`clusterBase`, subDomain naming), external-dns targets, TLS wildcards.
  Read before adding ingress/proxy entries or exposing anything externally.
- `references/homepage-dashboard.md` — Homepage on proxy-local: the local
  app-template wrapper chart, Kubernetes discovery and the
  `gethomepage.dev/*` emitter, hub forwarding and proxy-remote edge
  publication, the search widget, and the `external`/icon rules for the
  population. Read before adding Homepage entries or changing the hub
  population.
- `references/generic-k8s.md` — the definition-chart workflow pattern:
  gateway/pvc/eso/homepage leg maps (empty renders nothing), the
  role switches and SSO enum, the `file://` sibling-dep consumption
  shape, the custom-values per-app block, and the sentinel/guard law.
  Read before touching `charts/generic-k8s/` or authoring a definition
  block (gateway/pvc/eso legs) in any chart.

## Repo context locations

Standard agent-context layout for this repo (mirrors root `AGENTS.md`):

- `.agents/agents/` — agent definitions (`plan`, `code`, `ask`, `debug`,
  `review`, plus the numbered pipeline agents `0-pipeline`…`7b-docs-dev`).
- `.agents/plans/` — plan documents, named `yyyy-mm-dd-<type>-<short-desc>.md`
  (date prefix, **never** a unix epoch; `<type>` = `feat`|`bug`|`debug`|`dep`|…).
- `.agents/skills/` — third-party skills (gitignored, synced; inventory is
  the root `skills-lock.json`); don't hand-edit those.
- `skills/` — self-written skills (`cicd-helm-chart-creation` — this one,
  `cicd-container-creation`, `llama-swap`).
- `.kilo` — tracked symlink to `.agents/`, so kilo loads the same agents,
  plans, and skills.
- `.opencode/` — real tracked dir holding the rulesync-generated `agents/`
  and `commands/` surfaces (`.agents/agents` and `.agents/commands` symlink
  into them); opencode-only content lives here (`plugin/`, `opencode.jsonc`,
  and the generated `skills/`).
- `.opencode/opencode.jsonc` — version-controlled OpenCode project config
  (the "dev" half): the dev-cluster MCP servers (`mcp.dev.scifi.farm`), the
  gpu-ai provider, permissions, skills paths and the default agent; merged
  over the machine-global config. The regular MCP fleet and the gpu-moe
  provider live in the machine-local global config
  (`~/.config/opencode/opencode.json`, not version-controlled);
  `~/.config/kilo/kilo.jsonc` keeps its own older copy.

## When to use / when not

Use for: onboarding a new service, restructuring an existing chart
(controllers, persistence, secrets), ApplicationSet/proxy wiring, custom-values
plumbing.

**Prefer including a chart in the service over direct implementation.**
Services consume charts through `charts:` entries; application config belongs
in a chart under `charts/`, not inline in service values/templates. Check for
an official chart first, in order: artifacthub.io, kubesearch.dev, the app's
official docs.

- No official chart → custom app-template chart in `charts/<name>/`.
- Official chart exists and is maintained:
  - The service needs repo-side templates (ExternalSecrets, PVCs, extra
    jobs/resources) or substantial config → **wrapper chart** in
    `charts/<name>/` that declares the official chart as a dependency
    (example: `charts/erp-next` wraps frappe/erpnext). Secrets, PVCs and
    jobs live in the wrapper; the service gets a minimal internal `charts:`
    entry.
  - Truly values-only, no secrets and no extra resources → direct
    **external chart** entry under `charts:` in the service values.yaml
    (example: `cloudnative-pg` in grow). See
    `references/values-and-appset.md`.
- Official chart outdated/unmaintained → evaluate fix-upstream vs custom.

## Workflow

Read-before gates: read the `references/` deep-dive named at each
step below before doing the work that step protects — the inventory
above does not substitute for the gate. When a chart is added,
attest each read in `commands_run`, naming the exact
reference path read, e.g.
`read skills/cicd-helm-chart-creation/references/proxying.md => read`.

### 1. Research

- Identify the app type: database-backed? auth-enabled? web app? file storage?
  This predicts the env vars and secrets needed — see "Common env vars by app
  type" in `references/storage-and-secrets.md`.
- Read the app's Docker image docs / docker-compose examples for ports, env
  vars, and storage requirements.
- Pick a reference chart by complexity tier and read it before writing
  anything:

  | Tier | Reference chart | Shape |
  |---|---|---|
  | Simple | `charts/qdrant` | single container, no DB, API-key auth |
  | Medium | `charts/n8n` | single container + CloudNativePG PostgreSQL |
  | Complex | `charts/langfuse` | app + Redis sidecar + PostgreSQL |
  | Very complex | `charts/archon`, `charts/supabase` | 4+ containers, many ports/secrets |
  | Wrapper | `charts/erp-next` | wraps an official external chart (frappe/erpnext dependency); secrets/PVC/jobs in the wrapper |

### 2. Decide custom vs wrapper vs external chart

Custom chart in `charts/<name>/`, wrapper chart in `charts/<name>/` around an
official dependency, or external chart referenced straight from the service
values.yaml `charts:` key. Rule of thumb: as soon as a service needs secrets,
PVCs, or extra resources for an external chart, wrap it in a chart instead of
configuring it directly in the service. Decision tree, task lists, and
comparison table: `references/chart-templates.md`.

**MCP servers are neither**: they are entries in an `mcp:` map on the
ToolHive platform — `charts/hivetools` (deployed on every cluster via base's
`charts:` list, default server `kubernetes`), extended per-service under the
`hivetools:` values key in `services/<category>/prod/values.yaml`. Not
standalone charts. Read before adding MCPServer entries: `references/mcp-servers.md`.

### 3. Scaffold

Read before scaffolding a Chart.yaml: `references/chart-templates.md`
— start from its Chart.yaml and values.yaml templates.

```
charts/<service>/
├── Chart.yaml      # app-template dependency
├── Chart.lock      # generated by helm dependency update
├── values.yaml     # app-template structure
└── templates/
    ├── secret-<service>.yaml        # ALWAYS — app ExternalSecret
    ├── pg-<service>.yaml            # if PostgreSQL
    ├── secret-db-<service>.yaml     # if PostgreSQL
    └── pvc-<service>-default.yaml   # if persistent storage
```

Start from the Chart.yaml and values.yaml templates in
`references/chart-templates.md` (or copy the closest reference chart). Run
`helm dependency update charts/<service>` to generate Chart.lock.

### 4. values.yaml

Non-negotiables (full template in `references/chart-templates.md`):

- `bitwardenIds:` map with `OVERRIDE_VIA_CUSTOM_VALUES` sentinels — only when
  the service has secrets; skip it entirely for secret-free services.
- `domain: OVERRIDE_VIA_APPSET` — domain references are constructed in secret
  templates, never hardcoded in values.yaml.
- Standard security context on every container (see below).
- `reloader.stakater.com/auto: "true"` controller annotation so pods restart
  when secrets change.
- Resource requests/limits per the tiers below.
- **Pinned image tags** — never a default `latest`/`main` (see **Image tag
  pinning** below).

### 5. Secrets

Read before adding ExternalSecrets: `references/storage-and-secrets.md`
— Bitwarden stores, env vars by app type, and the shared storage pattern.

ExternalSecrets + Bitwarden only. Two stores: `bitwarden-login`
(username/password pairs) and `bitwarden-fields` (custom fields: `api_key`,
`jwt_secret`, …). Template bodies and `bitwardenIds` map semantics:
`references/storage-and-secrets.md`.

Bitwarden item naming pattern — one dedicated item per concern, named after
the service: `<service>` (the app's own credential, e.g. its admin password —
queried as a regular LOGIN password, not a custom field), `<service>-db`
(database credentials; username must equal the chart's CNPG initdb `owner`),
and `<service>-sso` (SSO/OIDC client credentials) when the service gets SSO.
Never point a chart at a shared multi-consumer item. Details and rationale:
`references/storage-and-secrets.md`.

### 6. Integrate — the trio

Adding a service requires the first two ALWAYS, the third only when the
service has secrets. (Exception: a **cluster-wide chart** — one listed in
`charts/base/values.yaml`'s `charts:` map, e.g. hivetools — needs no
per-service ApplicationSet entry; see "Cluster-wide charts" in
`references/values-and-appset.md` for that workflow, including transitional
duplicates during the baseChartVersion rollout window.):

Read before adding ApplicationSet wiring: `references/values-and-appset.md` — three-tier value loading, the `charts:` entry shape, and cluster-wide charts. Read before adding ingress/proxy entries: `references/proxying.md` — proxy-remote → proxy-local → cluster traefik, host conventions, and TLS.

1. **ApplicationSet entry** — add an entry under the `charts:` key in
   `services/<category>/prod/values.yaml` (appName is the key; optional
   `version:`/`repository:` for external charts, optional `chart:` when the
   release name differs from the chart name). The shared template
   `charts/base/templates/appset-charts.yaml` renders one Application per
   entry. Details: `references/values-and-appset.md`.
2. **Proxy values entry** — add an `ingress.subdomains.<name>` entry in the
   same service values.yaml with `service: <category>-<appName>` and `port:`.
3. **custom-values entry — only when the service has Bitwarden secrets.** If
   (and only if) the chart's values.yaml contains `OVERRIDE_VIA_CUSTOM_VALUES`
   placeholders, add the real Bitwarden UUIDs in
   `custom-values/<category>/prod-values.yaml` (per-category file; loaded via
   cluster-secret annotations — see `references/values-and-appset.md`).
   Services without secrets get NO custom-values entry.

### 7. Validate

Four levels, in order — fix errors before moving on:

1. **Chart**: `helm lint charts/<name>` and `helm template charts/<name> --debug`.
2. **Rendering**: `helm template <name> charts/<name> --set domain=test.example.com --set bitwardenIds.<name>=test-uuid`
   — valid manifests, and no `OVERRIDE_*` sentinel strings in the output.
3. **Integration**: `grep -r "<name>" services/*/prod/values.yaml` — the
   `charts:` entry and the proxy entry both exist.
4. **File presence**: Chart.yaml, Chart.lock, values.yaml, templates/ — plus
   the custom-values entry, when the service has secrets.

Helm override gotchas hit while testing renders:

- `--set-json 'someKey={}'` does NOT override an existing map in values.yaml
  on helm v3.16 (empty-object no-op; non-empty JSON values do override). To
  empty/null a nested key use `--set 'someKey.subkey=null'` instead.
- `helm template --show-only templates/<file>.yaml` errors with "could not
  find template" when the template renders NOTHING (e.g. gated off) — that
  error is itself a valid way to confirm a gate is closed.
- To test a service-level `<appName>:` block against a chart, extract it to a
  temp file (`python3 -c "import yaml; ..."`) and render with
  `helm template <chart> -f <temp>` — see `references/mcp-servers.md`
  Validation for a worked example.
- A top-level `--set` cannot reach subchart values: `--set
  monitoring.annotations=false` does NOT flip the app-template `monitoring:`
  gate (the map tpl's against the subchart values — the same reachability
  law as the top-level-values gotcha in "Known gotchas"). Gate
  app-template config with the qualified `app-template.<path>`: the repo
  test convention is `--set 'app-template.controllers.runner.initContainers.dind=null'`,
  `--set 'app-template.controllers.runner.containers.runner.env.DOCKER_HOST=null'`,
  `--set 'app-template.persistence.socket=null'`
  (`tests/services/dev-forgejo-runner.sh:828-830`). Top-level `--set` is
  legitimate only for chart-root keys (`domain`, `clusterName`,
  `bitwardenIds.*`, parent-template blocks — `--set bitwardenIds.runner-token=…`
  / `--set runner.backend=host` at `tests/services/dev-forgejo-runner.sh:826-827`).

## Known gotchas (CRITICAL)

- Every workload chart uses the bjw-s **app-template** dependency at the
  repo-uniform pin `5.5.2` (AD-538 owner ruling Q1: 2026-12-31 swept all
  dependents to it; a new chart pins the same and checks bjw-s-labs.github.io
  only when deliberately advancing the fleet). The single exception is
  `charts/generic-k8s` — zero deps by ruling (dep-less sibling, R4 §B); it is
  consumed via `repository: file://../generic-k8s`, never by nesting a second
  app-template copy.
- PostgreSQL clusters use the **CloudNativePG** operator
  (`postgresql.cnpg.io/v1 Cluster`).
- MariaDB/MySQL instances use the **mariadb-operator**
  (`k8s.mariadb.com/v1alpha1 MariaDB`) — operator wrapper chart
  `charts/mariadb-operator` (deployed on grow). Standalone single-instance
  only on single-node clusters; never sidecar a MariaDB container for new
  services. Templates in `references/chart-templates.md`.
- All secrets use **external-secrets + Bitwarden** — no other secret mechanism.
- **Native `externalSecrets:` is on the floor**: app-template ≥5.2.0 (repo pin
  `5.5.2` since AD-538) renders simple ExternalSecrets from the
  `app-template.externalSecrets:` values key — the path for consumers with a
  static roster. Guard-shaped per-leg rosters stay generic-k8s templates (the
  native list is replace-wholesale, no per-leg disable); `rawResources` remains
  the escape hatch for what native classes cannot render (Traefik CRDs, PVs,
  extra SecretStores). Migrating the existing hand-written ES templates is its
  own lane.
- **Domain references live in secret templates**, not values.yaml.
- Use the `OVERRIDE_VIA_CUSTOM_VALUES` sentinel for Bitwarden IDs in
  `services/**/values.yaml`; real UUIDs only in `custom-values/`.
- **Service name == chart name** for proper routing; releases are named
  `<serviceName>-<appName>`.
- **Reserved bare Service names in `default`**: `service`, `enketo`, `pyxform`
  are claimed by `charts/okd` via `forceRename` (upstream ODK configs hardcode
  those hostnames). No other chart may render Services with these names —
  two ServerSideApply Applications owning the same object sync-fight.
- **app-template subcharts cannot see top-level values**: the appset injects
  `domain`/`clusterName` as TOP-LEVEL values, so `{{ .Values.domain }}` inside
  the `app-template:` subtree (e.g. templated container env in values.yaml)
  renders EMPTY (live example: searxng's `SEARXNG_BASE_URL: https://`).
  Domain-dependent env belongs in parent-context templates — an ExternalSecret
  or a small ConfigMap consumed via `envFrom` (see `charts/okd`
  `templates/configmap-okd-env.yaml`).
- **ANTI-HYBRID — the chart is an app-template bundle, not a common-loader
  chart.** The single `app-template` dep bundles the common chart internally
  (it renders no k8s objects of its own); the workload renders from the
  chart's `app-template:` values with no parent-side loader and no second
  dep (the documented form, `charts/radiance/Chart.yaml:14-16`). The 1/75 outlier
  shape a fresh agent can rediscover — parent-side loader + top-level
  app-template keys (cf-133's C04 built exactly this; the precedence rule
  under "Related skills" records the outcome):
  - Never a parent-side `templates/common.yaml` with
    `{{- include "bjw-s.common.loader.all" . }}` — 0/75 charts have one.
  - Never top-level app-template workload keys (`controllers:`/`service:`/
    `persistence:`/`defaultPodOptions:`/`monitoring:` at the chart root) —
    all 56 app-template charts (the 55 siblings +
    `charts/audio-ad-detection` post-C06) nest every workload config under
    `app-template:`. Permitted at the root: `domain:` (+ `bitwardenIds:`
    when there are secrets), `app-template:`, and the chart's OWN auxiliary
    root values consumed by parent-side templates (15 siblings carry them —
    `modelsPvcSize` at
    `charts/llama-swap/values.yaml:11`, the `runner:` block at
    `charts/forgejo-runner/values.yaml:117` — the sanctioned home for
    parent-context values). (11 siblings carry a root `global.nameOverride`
    passthrough, e.g. `charts/snapcast/values.yaml:1-2`; the new-chart norm
    is `app-template.global` — mosquitto/qdrant/radiance set it there.)
  - Never a `catalogVersion` field in Chart.yaml — zero in the repo.
  - Dep stanza spelling: `name: app-template`, `version: 5.5.2`,
    `repository: https://bjw-s-labs.github.io/helm-charts/`
    (`charts/radiance/Chart.yaml:14-16`) — the three-line name/version/repository
    spelling is identical across all dependents, extra fields allowed
    (`charts/home-assistant/Chart.yaml:13` carries a `condition:` line).
    Template: `references/chart-templates.md` Chart.yaml pattern.
  - PVCs: the hand-written idiom — `persistence.<name>.existingClaim` in
    values + `templates/pvc-<service>-default.yaml` (static name,
    `namespace: default`, RWO, `storage: <size>Gi`); 48 app-template charts
    (49 incl. the keycloakx wrapper's `claimName:` variant), the
    `charts/qdrant` exemplar. Never the library `type:
    persistentVolumeClaim` + `size:` PVC render — zero charts use it.
    Template body: `references/chart-templates.md` "Template bodies".
  - The `common:`/`rbac: {}` values stubs are read only by the parent-side
    loader's renderers (dropping `rbac: {}` while the loader is still
    present crashes the render: the common rbac renderer nil-derefs the
    missing `.roles`) — they disappear with the loader.
- Multi-container pods use **localhost** for intra-pod communication — but
  never for cross-pod/service communication (use service names).
- PostgreSQL read-write endpoint is `pg-<service>-rw`.
- Redis sidecars use the standard `redis:8.x` image.
- Every container **drops ALL capabilities**.
- Every `OVERRIDE_VIA_CUSTOM_VALUES` placeholder needs a real UUID in the
  category's `custom-values/<category>/prod-values.yaml`.
- ApplicationSet `valueFiles` must include the service values.yaml — the shared
  appset templates already do this; preserve it.

## Override sentinels

Never leave these strings in a rendered manifest:

| Sentinel | Resolved by | Typical use |
|---|---|---|
| `OVERRIDE_VIA_APPSET` | ApplicationSet at deploy time (cluster annotations) | `domain`, `clusterName` |
| `OVERRIDE_VIA_CUSTOM_VALUES` | `custom-values/<category>/prod-values.yaml` | Bitwarden item UUIDs |
| `OVERRIDE_NEEDED` | You, before merging | must-fill placeholder during chart creation |

If any sentinel appears in `helm template` output, the chart is not ready.

## Image tag pinning

**Pin container images to a concrete version tag.** Do not default to
`latest` or a rolling branch tag (`main`). Pinned tags are what let Renovate
manage the image (its docker datasource needs a concrete current version to
compare against) and they keep deployments reproducible.

Rules, in order:

1. **Default — pin to the newest published version tag** (e.g. `tag: 0.0.12`,
   or the `:yy.mm.N` calendar tag for the repo's own containers — on
   `ghcr.io/ownyourio/*` for existing images, on the fleet registry
   `<instance-host>/curatedforest/<name>` for builds after the
   enumeration-only ruling of 2026-12-10 — check that the newest is
   YOURS: a build that predates the
   merge you ship can already occupy a higher N). Look the actual tag up in
   the registry (ghcr.io `v2/<owner>/<image>/tags/list` API, or the Docker
   Hub tags API; for a fleet-registry image the `containers/<name>/<20yy.M.N>`
   ledger tag is the same stamp) — do not guess or reuse a stale tag from memory.
2. **Use `latest`/a rolling tag only when** the user explicitly asks for it,
   **or** no pinned version exists yet (e.g. a brand-new in-repo container
   that has not had a versioned build). In that case set
   `pullPolicy: Always` and leave a comment noting that a pinned tag should
   replace it as soon as one is published.
3. **Documented exception — `brother-ptouch-automation`**: under active
   development, so it deliberately tracks `latest` with `pullPolicy: Always`
   (see `charts/brother-ptouch-automation/values.yaml`). Do not "fix" this
   one when sweeping for unpinned images.

When you encounter an unpinned image while editing a chart, pin it as part of
the change rather than leaving it for later.

## Standard security context

Every container MUST include:

```yaml
securityContext:
  allowPrivilegeEscalation: false
  capabilities:
    drop:
      - ALL
```

Add `readOnlyRootFilesystem: true` only when the app tolerates it (many write
temp files at runtime).

## Resource allocation tiers

Starting values — tune from observed usage:

- CPU requests: simple apps `10m`–`100m`; DB/complex `100m`–`200m`; sidecars `10m`.
- Memory: simple apps request `140Mi`–`256Mi`, limit `1Gi`–`2Gi`; databases
  request `1Gi`+, limit `4Gi`+; Redis sidecars request `50Mi`, limit `256Mi`.
- PVCs: config-only `1Gi`; app data `5Gi`–`10Gi`; databases `10Gi`–`20Gi`+.

## D-8 scrape-annotation pattern (Prometheus scrape via k8s-monitoring)

Charts that expose a metrics port are scraped by k8s-monitoring v4's
`annotationAutodiscovery` through exactly **two** `k8s.grafana.com/*` pod
annotations — `scrape` + `metrics.portNumber` — gated by one
`monitoring.annotations` flag. The idiom (radiance on port 8000;
`charts/audio-ad-detection` post-C06 on 8080, its health/metrics port):

```yaml
app-template:
  monitoring:
    annotations: true
  defaultPodOptions:
    annotations:
      k8s.grafana.com/scrape: '{{ .Values.monitoring.annotations | ternary "true" "" }}'
      k8s.grafana.com/metrics.portNumber: '{{ .Values.monitoring.annotations | ternary "8080" "" }}'
```

- **Values path**: `app-template.defaultPodOptions.annotations` carries the
  pair — pod annotations, not controller metadata: k8s-monitoring v4
  autodiscovery runs the pod + service roles only, so a
  `controllers.<name>.annotations` copy of the pair is scraping-inert (all
  D-8 charts are pod-only —
  `charts/audio-ad-detection/values.yaml:35-37`,
  `charts/radiance/values.yaml:416-417`).
- **Gate placement**: `monitoring.annotations` must be nested in the SAME
  `app-template:` subtree as the map it gates — app-template tpl's the
  whole annotations map as a whole against the subchart values, so a
  top-level gate is unreachable from the render (the law stated at
  `charts/radiance/values.yaml:388-394`; the same reachability rule as the
  top-level-values gotcha in "Known gotchas").
- **Gate-off behavior**: the ternary keeps the keys with inert (empty)
  values instead of dropping them — an empty value is what disables the
  scrape (`charts/radiance/values.yaml:404-408`).
- **Exactly two keys — no `metrics.scrapeInterval`**: 60 s is the
  k8s-monitoring v4 `annotationAutodiscovery` feature default (cf-143 Q5
  ruling; `charts/radiance/values.yaml:409-413` carries no interval key —
  autodiscovery fills the default). Autodiscovery fills the job
  name from the `app.kubernetes.io/name` label and the path from `/metrics`
  (`charts/radiance/values.yaml:409-413`) — which is why
  `app-template.global.nameOverride` belongs in the same block
  (`charts/audio-ad-detection/values.yaml:19-24`).
- **Test shape**: `helm template <name> charts/<name> --set
  app-template.monitoring.annotations=false` flips the pair to inert values
  — the qualified `app-template.<path>` is the only `--set` that reaches
  the nested gate (the qualified `--set` gotcha in the Validate step).

## Service category matrix

Pick the category whose ApplicationSet should deploy the service:

| Category | Path | Examples | Resources |
|---|---|---|---|
| gpu (AI/ML) | `services/gpu/prod/` | flowise, langflow, n8n, langfuse, archon | higher CPU/mem |
| home | `services/home/prod/` | zigbee2mqtt, paperless, karakeep | moderate |
| infra | `services/infra/prod/` | base, external-secrets-bitwarden | lightweight, HA |
| media | `services/media/prod/` | jellyfin, hyperion, logitech-media-server | variable |
| monitoring, proxy-local, proxy-remote, backups, grow, personal | `services/<category>/prod/` | — | — |

Each category dir holds `templates/appset.yaml` (per-service appset) and
`values.yaml` (`charts:` entries + proxy config).

## Anti-patterns

- ❌ Configuring an external chart directly in the service once it needs
  secrets, PVCs, or extra resources (wrap it in a `charts/` chart instead;
  direct external entries are for values-only cases).
- ❌ Reimplementing in a custom chart what a maintained official chart
  already provides (wrap the official chart as a dependency instead).
- ❌ Domain references directly in values.yaml (use secret templates).
- ❌ `localhost` for cross-pod communication (use service names).
- ❌ Skipping the PVC evaluation (not every service needs persistent storage).
- ❌ Hardcoding Bitwarden UUIDs in `charts/` or `services/` (use sentinels).
- ❌ Ignoring existing ApplicationSet categories (choose the right one).
- ❌ Inventing new patterns when existing ones work.
- ❌ The hybrid common-loader shape: a parent-side `templates/common.yaml`
  loader include, top-level app-template workload keys at the chart root, a
  `catalogVersion` field, or the library `type: persistentVolumeClaim` +
  `size:` PVC render — 0/75 charts carry any of it (see **Known gotchas**,
  ANTI-HYBRID; `helm-bjw-s-chart` documents that shape for standalone
  charts — it is not the repo idiom).
- ❌ Skipping security contexts (always drop ALL capabilities).
- ❌ Sync database drivers (use async, e.g. `postgresql+psycopg`).
- ❌ Forgetting the proxy entry for web-accessible services.
- ❌ Accessing optional fields in Go templates without `hasKey`/`index` guards.
- ❌ Leaving `OVERRIDE_*` sentinels in rendered output.
- ❌ Unpinned `latest`/`main` image tags when a pinned version exists (see
  **Image tag pinning**; `brother-ptouch-automation` is the documented
  exception).

## Reference charts (read these files, not stale docs)

- Simple: `charts/qdrant/` — values.yaml, `templates/pvc-qdrant-default.yaml`,
  `templates/secret-qdrant.yaml`.
- DB-backed: `charts/n8n/` — `templates/pg-n8n.yaml`, `secret-n8n.yaml`,
  `secret-db-n8n.yaml`, `pvc-n8n-default.yaml`.
- Multi-container + Redis: `charts/langfuse/` — complex secret template with
  domain construction, separate DB credentials.
- Very complex: `charts/archon/` (4 containers, domain refs in secrets),
  `charts/supabase/` (6+ containers, multiple JWT secrets).
- Wrapper around an official chart: `charts/erp-next/` — Chart.yaml
  dependency on frappe/erpnext, subchart config under the `erpnext:` values
  key, one-file-per-secret ExternalSecrets, wrapper-owned PVC
  (`resource-policy: keep`), `jobs.custom` replacing a leaky upstream job.
- PG cluster key elements: CloudNativePG, `local-path` storage class,
  `enablePodMonitor: true`, `max_connections`/`shared_buffers`, initdb
  bootstrap.
