# EXPLORE — AD-521: Homepage support on proxy-local (generic)

Read-only scout, branch verified: `git branch --show-current` →
`ad-521-feat-homepage-proxy-local` (not `main`). No files changed outside
this ticket folder. Grounding only — no plan, no implementation.

## 1. proxy-local umbrella shape

`services/proxy-local/prod/` is **one umbrella chart**, not a set of
per-app ApplicationSets:

- `services/proxy-local/prod/templates/appset.yaml` — single-element
  matrix, `serviceName: proxy-local`, `baseChartVersion: 1.0.202`
  (`appName: base`, renovate-annotated), two Helm sources: the
  `services/proxy-local/prod` chart itself (`path: $servicePath`,
  `targetRevision: main` for `stage: prod`) and the published `base`
  chart, both fed `services/proxy-local/prod/values.yaml` plus any
  cluster-annotation custom-values URLs. **There is no `charts:` key in
  this file** (see Corrections).
- `services/proxy-local/prod/Chart.yaml` — dependencies:
  `external-dns` 1.24.0 (alias `external-dns-external`, the only
  external-dns deployment in the repo) plus five `app-template` 5.0.1
  aliases, one per resident app: `qbittorrent`, `backup-gpu-qbittorrent`,
  `autossh`, `metube`, `pinchflat`. `Chart.lock` matches.
- `services/proxy-local/prod/values.yaml` — three distinct blocks:
  1. `charts:` (lines 27–62): `external-secrets-bitwarden`,
     `k8s-monitoring`, `external-secrets-bitwarden-kube-system`
     (`chart: external-secrets-bitwarden`, namespace `kube-system`),
     `seaweedfs-csi-driver`, `traefik` (namespace `kube-system`,
     `ServerSideApply: "false"` — "Deployment issues if this is true"),
     `smtp-relay`, `blackbox-exporter`. Consumed by
     `charts/base/templates/appset-charts.yaml`, which ranges
     `.Values.charts`, emits one Application per entry named
     `<serviceName>-<appName>`, and passes
     `merge(shared-storage, .Values[appName])` as `valuesObject`.
     Internal charts (no `version`/`repository`) render from
     `charts/<appName>` on `main`; versioned entries render from a
     Helm repo. `enabled: false` is honoured there.
  2. `proxy:` (lines 64–411): `middlewares` + `subdomains` (below).
  3. Resident-app blocks keyed by Chart.yaml alias — `autossh:`,
     `qbittorrent:`, `backup-gpu-qbittorrent:`, `pinchflat:`,
     `metube:` — written **directly as app-template values** (top-level
     `global` / `controllers` / `service` / `ingress` / `persistence`,
     *no* `app-template:` nesting, unlike standalone `charts/<name>`).
     Plus `external-dns-external:` (lines 412–449).

### Resident (proxy-local) vs owning-cluster service

- **Owning-cluster service**: `proxy.subdomains.<name>` with only
  `target: <cluster-or-app>` (e.g. `player: target: jellyfin`,
  `git: target: infra`). `templates/proxy/proxy-service.yaml` renders
  an `ExternalName` Service `<name>-service` → `<target|name>.<domain>`
  (port 443 only), and `proxy-ingress.yaml` backends to
  `<name>-service:443`. The owning cluster's own
  `templates/generic-ingress.yaml` renders the real backend Ingress.
- **Proxy-local resident service**: `proxy.subdomains.<name>` with
  `service:` + `port:` naming the in-cluster Service directly, e.g.
  `torrents: service: proxy-local-qbittorrent-main, port: 8080`,
  `backup-gpu-torrents: proxy-local-backup-gpu-qbittorrent-main:8080`,
  `streams: proxy-local-pinchflat:80`, `stream: proxy-local-metube:8081`,
  `cluster: service: argocd-server, port: 80, clusterBase: true`,
  `traefik: namespace: kube-system, service: traefik, port: 80`.
  `proxy-ingress.yaml` honours `service`/`port` (defaults port 443,
  namespace `default` unless `namespace` set). Service names follow
  app-template release naming: `<release>-<alias>` normally, suffixed
  `-<serviceId>` when a chart declares more than one Service
  (`proxy-backup/prod/values.yaml:50-52` documents the `*-main` rule).
  PVCs for residents are hand-written templates
  (`templates/pvc-qbittorrent-default.yaml`, `pvc-pinchflat-default.yaml`,
  `pvc-backup-gpu-qbittorrent-default.yaml` — all `default` ns, RWO,
  1Gi, no `storageClassName`; media/backup-gpu are SeaweedFS PV/PVC
  pairs in `pvc-media-seaweedfs.yaml` / `pvc-backup-gpu-seaweedfs.yaml`).

### proxy.subdomains fields actually consumed

| Template | Reads | Notes |
|---|---|---|
| `templates/proxy/proxy-ingress.yaml` | `middlewares`, `ssoRedirectPath`, `service`, `port`, `namespace`, `domain`, `clusterBase` | Catch-all public Ingress, host `<name>.<domain>` (or `<name>.<clusterName>.<domain>` if `clusterBase`, or `$config.domain` verbatim, e.g. `scifi-farm: domain: scifi.farm`). Middleware chain: explicit `middlewares` wins; else `ssoRedirectPath` → `entrypoint + default-redirect-<name>@kubernetescrd + allowListRemote`, priority `"10"`; else `entrypoint + userAuth`. Adds `external-dns.alpha.kubernetes.io/target: proxy-remote.<domain>` + label `external-dns: enabled` unless `clusterBase`. TLS secret: `<name>-cert` if `domain` set, else `cluster-wildcard-cert` if `clusterBase`, else `wildcard-cert`. |
| `templates/proxy/proxy-service.yaml` | `target` only | Always renders `<name>-service` ExternalName → `<target\|name>.<domain>:443`, **even for resident `service:`/`port:` entries** (see Gotcha below). |
| `templates/proxy/proxy-ingress-local.yaml` | `ingressRoute.middlewares`, `ssoRedirectPath`, `ssoAllowedPaths` | LAN `IngressRoute` (priority 100; SSO/allowed-path routes priority 150), `Host(<name>.<domain>) && ClientIP(10.0.0.0/16, 192.168.0.0/16)`. **Hardcodes** `namespace: default`, `tls.secretName: wildcard-cert`, backend `<name>-service:443` — it ignores `service`, `port`, `namespace`, `domain`, `clusterBase`. |
| `templates/proxy/proxy-ingress-sso.yaml` | `ssoRedirectPath`, `path`, `ssoAllowedPaths` | `networking.k8s.io` Ingress, `Exact` path with query stripped, priority `"15"`, `cert-manager.io/cluster-issuer: letsencrypt-prod`, `wildcard-cert`, backend `<name>-service:443`, entrypoint middleware only. |
| `templates/proxy/proxy-middleware.yaml` | `redirect`, `ssoRedirectPath`, `loginSubDomain`, `redirect.status`, `redirectCode` | `traefik-plugin-redirect-on-status` Middleware `redirect-<name>`: on 403 (or `redirect.status` list) redirect to `https://<loginSubDomain\|redirect.subdomain\|name>.<domain><finalPath>`; default `redirectCode: "307"`. The `default-redirect-<name>@kubernetescrd` name referenced from `proxy-ingress.yaml` is this object (namespace `default`). |
| `templates/blackbox-dns-overrides.yaml` | whole `proxy.subdomains` | Headless selectorless Service + EndpointSlice per non-`clusterBase` in-domain host, steering blackbox probes through the external edge (`5.78.101.168`). A new public subdomain automatically gets probe steering — no list edit needed. |

**Gotcha (unverified, flag for plan):** for resident entries
(`torrents`, `streams`, `stream`, `cluster`, `traefik`) the public
`proxy-ingress.yaml` correctly backends to the resident Service, but
`proxy-service.yaml` still renders a stray `<name>-service`
ExternalName and `proxy-ingress-local.yaml` still routes LAN traffic
to `<name>-service:443`. Whether LAN traffic therefore hairpins
through the ExternalName/public DNS or is simply broken for residents
was not verified (no `helm template` run — dependencies not built).
A Homepage entry in the resident shape would inherit this question;
the plan should decide whether to fix the local/ExternalName handling
or use a different shape for Homepage.

**`proxy.middlewares`** (`values.yaml:64-69`): `entrypoint:
kube-system-crowdsec@kubernetescrd`, `userAuth:
kube-system-oidc-keycloak@kubernetescrd`, `allowList:
user-allowlist@file`, `allowListRemote: user-allowlist-remote@file`.
`custom-values/proxy-local/prod-values.yaml` sets `authRealm:
SpencersLab` and the traefik Bitwarden UUIDs (`traefik-sso-secret`,
`traefik-mqtt`, `crowdsec-secret`).

## 2. All `services/*/prod/templates/generic-ingress.yaml` copies

**9 copies** (no `proxy-local`, no `proxy-remote`, no `backups` /
`personal` — those have no `templates/generic-ingress.yaml`):

| Copy | Lines | Homepage emission |
|---|---|---|
| `dev` | 73 | No |
| `gpu-ai` | 76 | No (adds `default-llama-timeouts@kubernetescrd` ServerTransport on first Ingress) |
| `gpu` | 108 | **Yes** |
| `grow` | 112 | **Yes** |
| `home` | 86 | No (has `subDomain` handling + `<name>-cert` for `domain:` entries) |
| `infra` | 71 | No |
| `media` | 79 | No (collapses duplicate when `serviceName == $subDomain`) |
| `monitoring` | 71 | No |
| `proxy-backup` | 70 | No |

Common shape (all 9): `range .Values.ingress.subdomains`, first
Ingress for the key-derived host (`<name>.<domain>`, or
`<name>.<clusterName>.<domain>` when `clusterBase: true`), backend
`service:`/`port:` (both required — no defaults), `namespace:
default`, only `middlewares` annotation, wildcard/cluster-wildcard
TLS, **no `ingressClassName` anywhere**. A second Ingress, gated
solely on `serviceName`, renders `<serviceName>.<domain>` with
`labels: external-dns: enabled` (first Ingress never carries it).

**Homepage emission (gpu + grow only), exact shape:**
- Only on the **second, `serviceName`-gated Ingress** — never on the
  key-derived first Ingress. A service must set both `serviceName`
  and the `homepage*` keys to appear; key-only entries are invisible
  to Homepage.
- Outer gate: `{{- if eq $.Values.ingress.dashboardProvider "homepage" }}`
  (gpu `generic-ingress.yaml:54`, grow `:61`) — read from the
  **umbrella** values, `ingress.dashboardProvider`, not from the
  app chart. Only `gpu` (`values.yaml:469`) and `grow` (`:78`) set it.
- Inner gate per key: `{{- if $config.homepageEnabled }}` etc.
  (plain truthiness — a non-empty `"false"` string would still emit).
- Emitted keys (10, identical in both copies): `gethomepage.dev/enabled`,
  `gethomepage.dev/group`, `gethomepage.dev/name`,
  `gethomepage.dev/description`, `gethomepage.dev/icon`,
  `gethomepage.dev/weight`, `gethomepage.dev/instance`,
  `gethomepage.dev/widget.type`, `gethomepage.dev/widget.url`,
  `gethomepage.dev/pod-selector`. **No** `gethomepage.dev/href`,
  `gethomepage.dev/app`, `gethomepage.dev/siteMonitor`, `keywords`,
  `protractor`, or widget `fields`/`options` — those keys would be
  silently dropped.
- Data today: only 3 entries in `services/gpu/prod/values.yaml`
  (`open-webui` → public `ai`, `coder` → `code`, `flowise` → `flow`,
  lines 533–563, keys `homepageEnabled/Group/Name/Description/Icon/Weight`
  only). `grow` sets `dashboardProvider: homepage` but has **zero**
  `homepage*` entries. No other service sets `homepage*` keys.

Divergences worth noting for a generic rollout: grow's second
Ingress uses `$hostname` (key-derived, incl. custom `domain`) for
TLS hosts but `$config.serviceName` for the rule host; gpu's second
Ingress correctly hardcodes `wildcard-cert` for the public host
with a comment explaining why. Home's second Ingress uses
`cluster-wildcard-cert` when `clusterBase` (likely wrong for a
public host). Media's `sameAsService` collapse is the only copy that
avoids a duplicate-name render when `serviceName == key`.

## 3. Traefik + Keycloak auth

- `charts/traefik/` (chart `traefik` 42.4.3 + `crowdsec` 0.24.3;
  `charts/traefik/Chart.yaml`). Deployed on proxy-local via the
  `charts: traefik` entry, namespace `kube-system`.
- `charts/traefik/values.yaml:97-116`: `experimental.plugins` —
  `keycloakopenid` `github.com/jmcarbo/keycloakopenid` **v0.1.40**,
  plus crowdsec v1.3.5, geoblock v0.3.9,
  `traefik-plugin-redirect-on-status` v1.0.1. Renovate tracks the
  plugin via a `moduleName`/`version` regex manager and a
  `keycloakopenid` automerge packageRule (`renovate.json:225`).
  `--experimental.abortonpluginfailure=true` is a CLI arg (env vars
  are ignored when CLI args exist).
- `charts/traefik/templates/middleware-oidc-keycloak.yaml`: Middleware
  `oidc-keycloak` in `kube-system` — plugin config only:
  `ClientIDFile`/`ClientSecretFile` from `/run/secrets/oidc/`,
  `KeycloakRealm` from `keycloak.realm` (sentinel in chart values,
  real value `SpencersLab` in `custom-values/proxy-local/prod-values.yaml`),
  `KeycloakURL: https://login.<domain>`, `Scope: openid`,
  `TokenCookieName: AUTH_TOKEN`, `UseAuthHeader: "false"`.
  `charts/traefik/templates/secret-traefik-sso.yaml` creates the
  ExternalSecret (`traefik-sso`, username→`client-id`,
  password→`client-secret` from Bitwarden item
  `bitwardenIds.traefik-sso-secret`).
- `proxy.middlewares.userAuth` =
  `kube-system-oidc-keycloak@kubernetescrd` (proxy-local
  `values.yaml:67`). This is the **default** chain for any
  `proxy.subdomains` entry with neither `middlewares` nor
  `ssoRedirectPath`: crowdsec + userAuth, on both the public Ingress
  and the LAN IngressRoute. A bare Homepage entry inherits exactly
  this — any valid Keycloak session (`AUTH_TOKEN` cookie) passes;
  no per-app config needed. Entries with `middlewares` set bypass
  userAuth entirely (crowdsec-only pattern: `git`, `forgejo`,
  `forms`, `paste`, `cluster`).
- `ssoRedirectPath` mechanism (the "app has its own OIDC" shape):
  public Ingress gets priority `"10"` + `default-redirect-<name>` +
  `allowListRemote`; `proxy-middleware.yaml` 307s on 403 to
  `login.<domain>/realms/<authRealm>/...?client_id=<app>&redirect_uri=...`;
  `proxy-ingress-sso.yaml` renders an `Exact`-path Ingress
  (priority `"15"`) for the callback plus `ssoAllowedPaths`
  `Prefix` routes, all entrypoint-only. Local equivalent lives in
  `proxy-ingress-local.yaml` (priorities 100/150).
- **No group/role claim checking anywhere in this path**: grep for
  `groups?Claim`, `role.?claim`, `realm_access`, `client_roles`,
  `forwardAuth` over `charts/` + `services/` returns nothing in the
  Traefik/Keycloak stack. The only claim-based authz in the repo is
  unrelated: LiteLLM's own `groups` mapping off the access token
  (`charts/litellm/values.yaml:1035`, flat realm groups
  `litellm-admins`/`litellm-user`) and ToolHive Cedar policies on
  `claim_roles` (`services/gpu/prod/values.yaml:2106`). So an
  "admin vs user dashboard" split cannot ride on the hub middleware
  as shipped — it would need a new mechanism (Homepage's own auth,
  a second host with a different middleware chain, or Keycloak
  groups consumed by the app itself). The `keycloakopenid` plugin
  config above has no group/role fields.

## 4. bjw-s app-template conventions — closest examples

Closest small resident example is **pinchflat/metube/qbittorrent**
in two shapes:

1. **Inline in the umbrella** (`services/proxy-local/prod/values.yaml`):
   Chart.yaml aliases `app-template` 5.0.1 per app; values are
   app-template values directly under the alias key. E.g.
   `pinchflat:` (lines 670–756): `global.nameOverride`, one controller
   (`pinchflat`, container `app`), `defaultPodOptions.securityContext`
   (`runAsNonRoot`, uid/gid 1000, `fsGroupChangePolicy: OnRootMismatch`,
   `supplementalGroups: [44, 10000]`, seccomp RuntimeDefault), probes,
   `service: app` (port via `&port` YAML anchor), `ingress: app`
   (hardcoded `pinchflat.spencerslab.com`, no `className`, no TLS —
   relies on Traefik defaults), `persistence:` `existingClaim:
   pinchflat` + `type: emptyDir` sidecars.
2. **Standalone chart + `charts:` entry** (`charts/metube/`,
   `charts/qbittorrent/`, `charts/pinchflat-ngx/`; deployed from
   `services/proxy-backup/prod/values.yaml:14-24`): `Chart.yaml`
   declares one `app-template` 5.0.1 dependency (56 of 61 charts use
   5.0.1; 5 use 5.4.0, 1 uses 5.2.1), `values.yaml` wraps everything
   under `app-template:` with `global.nameOverride: &chartName`,
   `domain: OVERRIDE_VIA_APPSET`, `bitwardenIds` only when needed
   (metube/qbittorrent explicitly state none), container `securityContext`
   (`allowPrivilegeEscalation: false`, drop `ALL`), and — notably —
   **no `ingress:` block at all**: ingress comes from the owning
   service's `generic-ingress.yaml`. `persistence:` uses
   `existingClaim: <chartName>` (PVC created by the consuming
   service's `templates/pvc-*-default.yaml`, "kept there on purpose so
   the data volume outlives this Application") plus `existingClaim:
   media` for shared storage.

Proxy-local inline images: `ghcr.io/onedr0p/qbittorrent:5.0.4`
(plain tag, no renovate comment), `ghcr.io/alexta69/metube:2024-05-28@sha256:...`
(digest pin), `ghcr.io/kieraneglin/pinchflat:latest` +
`pullPolicy: Always` with an explicit `# TODO: It'd be nice to pin
this and have it updated automatically.` Chart image pins follow
the same `image: {repository, tag}` shape, usually with a
`# renovate: datasource=docker depName=...` comment above the
container (e.g. `charts/litellm/values.yaml:954`). Chart pins:
`Chart.yaml` dependency versions are tracked by Renovate's built-in
helm manager (no inline annotations needed); the `charts:` entries
in service values carry commented-out
`#version: / #repository:` lines with
`# renovate: datasource=helm registryUrl=...` — the key-as-chart-name
regex manager reads the *uncommented* form, and the appset
`baseChartVersion` manager reads the `appName`/`renovate` pair in
`appset.yaml` (see AGENTS.md "renovate annotations" note: a trailing
comment on a `version:` line breaks the bare pair).

**Ingress class**: no `ingressClassName`/`className` is set in any
`generic-ingress.yaml`, any proxy-local inline `ingress:` block, or
any `charts/*/values.yaml` except `charts/blackbox-exporter/templates/ingress.yaml`
(`ingressClassName: traefik`). `charts/traefik/values.yaml:48-50`
enables the Traefik `IngressClass` named `traefik`, but no repo
evidence pins the default-class mechanism that makes classless
Ingresses work — a plan must verify this against a render/live read.
**RBAC**: the comparable charts have none (no `rbac:`/`serviceAccount`
blocks; `createDefaultServiceAccount: false` in some, e.g. `ntfy`,
`home-assistant`). Homepage's Kubernetes discovery almost certainly
needs read RBAC on Ingresses/Services — there is no existing
app-template RBAC pattern to copy from; `charts/hivetools` builds
its own ServiceAccounts/ClusterRoles in templates instead.

## 5. cert-manager / external-dns patterns

- **Wildcard (default)**: `charts/base/templates/cert-manager-wildcard-cert.yaml`
  creates two `Certificate`s in `default` when
  `bitwardenIds.cert-manager-solver-token` is present:
  `wildcard-cert` for `*.{{ .Values.domain }}` and
  `cluster-wildcard-cert` for
  `*.{{ subDomain\|clusterName }}.{{ .Values.domain }}`, issuer
  `letsencrypt-prod` (ClusterIssuer, `charts/base/templates/cert-manager-issuer.yaml`:
  ACME DNS-01 via Cloudflare when the solver token exists, else
  HTTP-01 ingress). Every `generic-ingress.yaml` and every
  proxy-local proxy template uses `wildcard-cert` for plain
  subdomains and `cluster-wildcard-cert` for `clusterBase` hosts.
  A Homepage host like `home.<domain>` fits `wildcard-cert` with
  zero cert work.
- **Per-host `<name>-cert`**: only when an entry sets a foreign
  `domain:` (proxy-local `proxy-ingress.yaml:10-11`, grow/home
  `generic-ingress.yaml`, proxy-remote). The remote edge
  (`services/proxy-remote/prod/templates/proxy-ingress.yaml:29,35`)
  annotates every Ingress with
  `cert-manager.io/cluster-issuer: letsencrypt-prod` and uses
  `secretName: "<name>-cert"` unconditionally (its `$secretName`
  computation is dead code — the template never uses it).
- **proxy-remote enablement**: `services/proxy-remote/prod/values.yaml`
  lists `proxy.subdomains` with `enabled: true` markers, but the
  template **never checks `enabled`** — every entry renders an
  Ingress (backend `proxy-service:443`, i.e. the sshd tunnel pod,
  unless `service`/`port` set). `enabled: false` in
  `custom-values/proxy-remote/prod-values.yaml` (`shows-4k`,
  `movies-4k`) is therefore decorative in the current template.
  Public exposure of a new host = adding an entry there (geoblock +
  redirect-to-https entrypoint middleware by default).
- **external-dns**: only proxy-local runs it
  (`external-dns-external`, `provider: cloudflare`, `policy: sync`,
  `sources: [ingress, crd]`, legacy
  `annotationPrefix: external-dns.alpha.kubernetes.io/`,
  `--label-filter=external-dns=enabled`, `txtPrefix: k8s.proxy-local`).
  Proxy-local's `proxy-ingress.yaml` is the DNS source of truth for
  hub-routed hosts (label + `target: proxy-remote.<domain>`).
  The `external-dns: enabled` labels on owning-cluster
  `generic-ingress.yaml` second Ingresses are **not** consumed by
  any external-dns instance in this repo (only proxy-local runs
  one, in its own cluster) — they are inert for those clusters.
  No per-host DNS work is needed for a `proxy.subdomains` entry.

## 6. Existing Homepage references — absence confirmed

No Homepage deployment exists: no `charts/homepage*`, no image
(`ghcr.io/gethomepage/*`, `benjkosch`), no `homepage:` values block,
no ConfigMap. The only `gethomepage`/`homepage` hits in live code
are the annotation scaffolding in §2 (`gpu`/`grow`
`generic-ingress.yaml` + 3 gpu entries) and the skill doc
`skills/cicd-helm-chart-creation/references/values-and-appset.md:42`
(`dashboardProvider: homepage  # optional, gpu uses this`). All
other hits are plan/research prose. In other words: the annotation
emitter exists in 2 of 9 copies and is wired to a deployment that
does not exist — the three gpu entries presumably render annotations
nobody consumes.

## Corrections to the brief / card grounding pass

1. "appset.yaml charts: entries" — wrong file. `appset.yaml` has a
   single `proxy-local`/`base` matrix element; the `charts:` list
   lives in `values.yaml:27` and is consumed by
   `charts/base/templates/appset-charts.yaml`. Resident apps are
   neither — they are `app-template` aliases in `Chart.yaml`.
2. "Expanded ingress handling so proxied services can carry Homepage
   annotations" — the proxy-local `proxy-ingress.yaml` has **no**
   Homepage handling at all, and `generic-ingress.yaml` emission
   exists only in gpu/grow, only on the `serviceName` second
   Ingress, with `grow` having zero populated entries. The gap is
   larger than "expand" implies: proxy-local needs a new emission
   point (or a different discovery source), not just new keys.
3. proxy-remote `enabled: true` is not a gate (template ignores it) —
   any claim that a host stays dark until enabled is false as
   rendered today.
4. `proxy-ingress-local.yaml` ignores resident `service:`/`port:`
   (see §1 Gotcha) — resident-shape assumptions about LAN routing
   need verification before reusing the shape for Homepage.

## Open questions / needs research (for agent-research)

- Homepage upstream: current image/chart, default port, config
  layout (config.yaml / Kubernetes discovery vs static services),
  required RBAC (Ingress/Services/ConfigMaps scope), and whether
  discovery reads Ingresses cluster-wide or namespace-scoped —
  decides whether annotations must land in owning clusters (the
  7 copies without emission) or only on proxy-local.
- User vs admin dashboards: Homepage's auth model (no auth by
  default?) and how to gate an admin view when the hub middleware
  offers no group/role checking (§3). Needs a Keycloak/OIDC or
  second-host decision, not a template tweak.
- Widget support: the existing emitter supports only
  `widget.type`/`widget.url` (no `fields`/`options`/`app`) — whether
  that suffices, or the emitter must grow.
- Whether Homepage should be a standalone `charts/homepage` +
  `charts:` entry (proxy-backup shape) or an inline app-template
  alias in `services/proxy-local/prod` (resident shape) — the two
  shapes differ in values nesting, release naming, and PVC handling.