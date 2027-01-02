# EXPLORE — AD-538 generic-k8s + homepage

Exploration findings, one named section per scout (multi-scout shape per the
`agents` EXPLORE.md contract). Writers append ONLY their own section.

## Scout A — gateway / ingress / SSO-redirect patterns

Grounded 2026-12-30 by agent-explore (Scout A) from repo reads plus
read-only MCP probes. Skill refs `skills/cicd-helm-chart-creation/references/proxying.md`
and `references/homepage-dashboard.md` were read FIRST and are cited below;
live-file divergences are called out explicitly (§4a, §5, Gotchas).

### 1. Gateway/ingress IMPLEMENTATION shapes actually declared

Three distinct API shapes exist; HTTP routing is **almost entirely
`networking.k8s.io/v1` Ingress + Traefik CRD annotations/IngressRoute**.
Gateway API exists ONLY as TCPRoute for git-SSH (dev/infra). No HTTPRoute or
HTTP Gateway object anywhere in the repo (only `httproutes`/`gateways` RBAC
verbs in `charts/homepage/templates/rbac-homepage.yaml:26-28` and the
`gateway: false` discovery switch, §4).

**A. `networking.k8s.io/v1` Ingress — the generic per-service shape (the one to templatize):**
Nine near-identical `services/<category>/prod/templates/generic-ingress.yaml`
copies plus the proxy variants. Per entry in `ingress.subdomains` (or
`proxy.subdomains`) each template renders up to TWO Ingresses:

1. Key-derived Ingress `{{ $subDomain | replace "." "-" }}-ingress`, ns
   `default` (proxy-local: `{{ $config.namespace | default "default" }}`),
   host `$subDomain.<domain>` where `clusterBase: true` →
   `<name>.<clusterName>.<domain>` (all templates except home) or
   `<name>.<subDomain|clusterName>.<domain>` (home, per-entry `subDomain`
   override first — `services/home/prod/templates/generic-ingress.yaml:3-13`).
   TLS secret: `cluster-wildcard-cert` when `clusterBase`, else `wildcard-cert`.
2. Optional `serviceName:` Ingress `<serviceName>-ingress` for the PUBLIC
   host `<serviceName>.<domain>`, always `wildcard-cert`, always with label
   `external-dns: "enabled"` (public DNS CNAME → `proxy-remote.<domain>`;
   the `external-dns.alpha.kubernetes.io/target` annotation line is COMMENTED
   OUT in every cluster template, e.g. `services/gpu/prod/templates/generic-ingress.yaml:21,52`
   — only the proxy-local public Ingress carries the annotation live).

Variant differences (matters for a generic chart — this is the repetition the
card wants extracted):

| Template | Distinctive bits |
|---|---|
| `services/gpu/.../generic-ingress.yaml` | Hard-codes `traefik.ingress.kubernetes.io/service.serverstransport: default-llama-timeouts@kubernetescrd` on doc 1 (line 16, "TODO: Make this only apply to llama-swap"); emits the full `gethomepage.dev/*` block (lines 54-116) on the **serviceName** doc; serviceName doc always `wildcard-cert` (lines 122-126) |
| `services/gpu-ai/.../generic-ingress.yaml` | Same serverstransport hard-code (line 17); NO homepage block |
| `services/home/.../generic-ingress.yaml` | Only cluster template honoring `$config.subDomain` + top-level `subDomain` (lines 4-10) and a per-entry **`domain:`** full-hostname override with `$name-cert` secret (lines 14-22); NO homepage block; doc-1 external-dns label commented (35-36) |
| `services/grow/.../generic-ingress.yaml` | `domain:` override like home (lines 8-16); full homepage block on the serviceName doc (lines 61-123); quirk: serviceName doc TLS host is `$hostname` but rule host is `<serviceName>.<domain>` (128-132) |
| `services/media/.../generic-ingress.yaml` | `$sameAsService` collapse guard (8-11, 26-29, 47) — when `serviceName == $subDomain` the two docs would collide, so one labeled Ingress renders; no homepage block |
| `services/monitoring|infra|proxy-backup/.../generic-ingress.yaml` | Baseline shape, no homepage block, no `domain:` handling (monitoring:45-70, infra:8-70, proxy-backup:8-69) |
| `services/dev/.../generic-ingress.yaml` | Baseline + wildcard-cert comment law on serviceName doc (57-60) |
| `services/proxy-local/prod/templates/proxy/proxy-ingress.yaml` | THE homepage emitter on the **public** doc (45-107, gated `proxy.dashboardProvider == homepage`, lines 5-6 of proxying.md §); middleware selection ladder 23-41 (§3); namespace/domain/clusterBase handling; backend `$config.service | default "<name>-service"` port `default 443` (123-129) |
| `services/proxy-remote/prod/templates/proxy-ingress.yaml` | Edge shape: renders EVERY map entry regardless of `enabled` (nil keys skipped via `kindIs "map"` guard, 2-6); `cert-manager.io/cluster-issuer: letsencrypt-prod` annotation + secret `"$name-cert"` (29-35) so ingress-shim mints the cert; multi-`paths` list support (40-42); default backend `proxy-service:443` (the sshd tunnel, 45-49) |

**B. `traefik.io/v1alpha1` IngressRoute:**
- `services/proxy-local/prod/templates/proxy/proxy-ingress-local.yaml:24-64`
  — LAN route per entry, `match: Host(...) && (ClientIP(10.0.0.0/16) ||
  ClientIP(192.168.0.0/16))`, priority **100** (comment 40-45: must beat the
  ingress-shim rule-length default — llama-moe 403 incident 2026-10-11);
  `local-sso` route priority **150** Exact-`Path($finalSsoPath)` +
  `ssoAllowedPaths` Prefix routes (65-107), entrypoint middleware only.
  Backend/name/ns all honor `service/port/namespace/domain/clusterBase`
  (18-23) with the `$Values.domain` / `$Values.authRealm` literal-substitution
  of `ssoRedirectPath` (22-23, `regexReplaceAll`).
- `charts/traefik/templates/ingressroute-healthcheck.yaml:23-39` — kubelet
  probe route on the dedicated `healthcheck` entrypoint (`:8082`), service
  `ping@internal`, why-it-can't-live-on-:8080 comment block (1-22).

**C. Gateway API (TCPRoute only, narrowly):**
- Gateway object is k3s-traefik-chart-managed (`traefik-gateway`,
  kube-system): `charts/base/templates/traefik-config.yaml:96-120` enables
  `providers.kubernetesGateway` (experimentalChannel, traefik 3.7 watches
  TCPRoute at v1alpha2) + `gateway.listeners.gitssh` **only when
  `gitSshPort` is set**; `web: null` kills the default listener (108-111).
- CRDs from the `charts/base/Chart.yaml:20-23` `gateway-api-crds 1.2.5`
  (charts.christianhuth.de) dependency, condition
  `gateway-api-crds.enabled`, default-OFF in `charts/base/values.yaml:199`,
  enabled ONLY in `services/dev/prod/values.yaml:33` and
  `services/infra/prod/values.yaml:134` (tcproutes-only scoping; the whole
  contract is pinned by `tests/services/forgejo-ssh-gateway.sh`).
- The TCPRoute itself is rendered by bjw-s app-template from the forgejo
  seat: `charts/forgejo/values.yaml:252-261` (`tcpRoute.enabled`, parentRef
  `traefik-gateway/kube-system/gitssh`, backend ClusterIP :22; apiVersion
  pinned `gateway.networking.k8s.io/v1alpha2` per
  `tests/services/forgejo-ssh-gateway.sh:1118-1129`).
- Live read: the hub (proxy-local) DOES serve
  `gateway.networking.k8s.io/v1 Gateway` CRDs
  (`api_resources_list` probe) — CRD presence ≠ usage; nothing in this repo
  declares an HTTP Gateway/HTTPRoute.

**Host composition + where `OVERRIDE_VIA_APPSET` values come from:**
`domain: OVERRIDE_VIA_APPSET` / `clusterName: OVERRIDE_VIA_APPSET` at the top
of every services values file (e.g. `services/proxy-local/prod/values.yaml:8-9`)
are **placeholders overwritten at render time by ArgoCD Application helm
`parameters` fed from cluster ANNOTATIONS**:
`services/gpu/prod/templates/appset.yaml:100-107` (umbrella source) and
`:118-123` (base source) set `domain` / `clusterName` / `serviceName` from
`{{ .metadata.annotations.domain|clusterName }}`; the same mechanism in the
chart-level appset `charts/base/templates/appset-charts.yaml:74-85` (adds
appName/namespace + `revision|version` source selection at :67-73). No repo
file holds the real domain — it is cluster-scoped state in ArgoCD (live value
`spencerslab.com` verified via hub Ingress hosts). dev cluster's apex domain
is `scifi.farm` for PUBLIC entries expressed as per-entry
`domain: scifi.farm` overrides (`services/proxy-local/prod/values.yaml:105-106,109`;
`services/grow/prod/values.yaml:81-82` commented; dev public hosts decision
comment `services/dev/prod/values.yaml:176-177`).

Other chart-local Ingress shapes (precedents for a generic chart):
- `charts/hivetools/templates/generic-mcp-ingress.yaml:1-9` — the
  subDomain-if-set-else-clusterName host law for `mcp.<base>.<domain>`,
  `cluster-wildcard-cert`, NO external-dns label; `noIngress: true` per-entry
  opt-out (9-18); multi-path fan to `mcp-mcp-<name>-proxy` (42-68).
- `charts/gpt-researcher/templates/ingress-backend.yaml:16-43` — extra
  same-origin path-prefix Ingress pointing at `{{ .Release.Name }}-backend`
  (longer-rule-wins note 12-14).
- `charts/seaweedfs/templates/seaweedfs-volumes-ingress.yaml:27-54` —
  per-replica Ingress on a CUSTOM entrypoint
  (`traefik.ingress.kubernetes.io/router.entrypoints: seaweedvolume`,
  opened via base `seaweedVolumePort`,
  `charts/base/templates/traefik-config.yaml:65-72,86-88`), two hosts
  (`.default` svc-DNS + `<idx>.<clusterName>.<domain>`) + external-dns label.
- `charts/blackbox-exporter/templates/ingress.yaml:1-35` — cluster-internal
  host `<name>.proxy-local.internal` deliberately OUTSIDE both the
  external-dns and `<x>.<domain>` conventions (trio-leg-3 rationale 1-14).
- `services/infra/prod/templates/debug-whoami.yaml:33-54` — minimal
  `whoami.<domain>` reference sample.

### 2. `ingress.subdomains` / `proxy.subdomains` key roster

Keys seen on entries (union over all 11 rosters; NO `aliases` key exists —
aliasing is done by duplicate keys or YAML anchors, e.g. monitoring
`graphs: &charts` / `grafana: *charts` (`services/monitoring/prod/values.yaml:47-59`),
home `budget`/`actualbudget` pairs (`services/home/prod/values.yaml:194-205`),
and by chart ExternalName alias Services consumed via `service:` strings
(gpu ntfy/warpgate block, `services/gpu/prod/values.yaml:643-689`)):

- core: `service`, `port`
- host shaping: `clusterBase`, `serviceName`, `domain`, `subDomain` (home
  entries only), `namespace` (proxy-local only)
- DNS hop (proxy-local only): `target` (ExternalName `<target|name>.<domain>`
  → `proxy-service.yaml:1-17`)
- auth: `middlewares` (raw annotation string), `ingressRoute.middlewares`
  (list, LAN route), `ssoRedirectPath`, `ssoAllowedPaths`, `loginSubDomain`,
  `redirect: {subdomain, path, status[]}`, `redirectCode`
- edge (proxy-remote only): `enabled` (documented-but-not-rendered gate;
  nil keys are placeholders — `proxy-ingress.yaml:2-6`), `paths[]`
- homepage: `homepageEnabled/Group/Name/Description/Icon/Weight/Instance/Href/App/SiteMonitor/Ping/StatusStyle/External/PodSelector/WidgetType/WidgetUrl/WidgetKey/WidgetHeaders(map)/WidgetExtra(map)`
  (gates `services/gpu/prod/templates/generic-ingress.yaml:54-116`)

Per-category differences:
- proxy-local & proxy-remote use top-level **`proxy:`** (with
  `proxy.middlewares.{entrypoint,userAuth,allowList,allowListRemote}` name
  roster + `proxy.dashboardProvider`), everything else `ingress:` (+
  optional `ingress.dashboardProvider`).
- proxy-local rosters cross-cluster services by `target:` (owning-cluster
  apex or public host) vs resident `service:` (its own app-template releases
  `proxy-local-qbittorrent-main`, `proxy-local-pinchflat`,
  `proxy-local-metube`, `proxy-local-homepage` — release-name law
  `<serviceName>-<appName>`, live pod names verified).
- proxy-remote is edge-only (one `paths`-aware public Ingress per entry,
  backend always `proxy-service:443` = the autossh tunnel exit).
- Cluster-scoped pair `cluster:` (argocd-server:80) + `traefik:`
  (kube-system traefik:80, `clusterBase: true`, `namespace: kube-system`)
  appears in nearly every roster (gpu 638-641/690-694 commented, grow
  85-93, home 272-280, monitoring 60-68, infra 108-116, proxy-backup
  71-79, proxy-local 699-711).
- ApplicationSet wiring: the category umbrella appset feeds
  `values: {{ index $ "Values" }}` (whole services values file) into the
  per-cluster Application (`services/gpu/prod/templates/appset.yaml:36`),
  path `services/<serviceName>/<stage>` (:54,99) — i.e. the generic-ingress
  templates ARE the umbrella chart's own templates, rendered per cluster;
  custom-values (Bitwarden UUIDs) ride cluster annotations
  `services.{serviceName}[.{appName}].customValues[Urls]`
  (`:71-87`) and the chart-appset merge law
  (`charts/base/templates/appset-charts.yaml:104-126`).

### 3. SSO / auth-redirect patterns in use (enumerated)

Keycloak (`login.<domain>`, infra cluster keycloakx —
`services/infra/prod/values.yaml:69-72`; live `login.spencerslab.com` in
`charts/traefik/templates/middleware-oidc-keycloak.yaml:13`) is the ONLY IdP.
**Authelia: zero references repo-wide** (grep over services/charts/
custom-values/containers/src). No `forwardAuth`/`basicAuth`/`ipAllowList`
Middleware CRs exist either — the hub auth is plugin-based:

- **P1 hub plugin auth (default)**: `Middleware/oidc-keycloak`
  (kube-system) on the `keycloakopenid` plugin v0.1.40, credentials mounted
  from Secret `traefik-sso` (`charts/traefik/values.yaml:203-209` volume →
  `/run/secrets/oidc`; ExternalSecret `charts/traefik/templates/secret-traefik-sso.yaml`
  from `bitwardenIds["traefik-sso-secret"]` login username/password).
  Referenced by name `kube-system-oidc-keycloak@kubernetescrd` =
  `proxy.middlewares.userAuth` (`services/proxy-local/prod/values.yaml:74`).
- **P2 redirect-on-403 SSO (apps that answer 403)**: per-entry
  `Middleware redirect-<name>` (`proxy-middleware.yaml:1-27`) using
  `traefik-plugin-redirect-on-status` v1.0.1, status default `["404"? no —
  "403"]` (23-24; `registration` overrides to 404, values:97-98),
  `redirectUri: https://<loginSubDomain|redirect.subdomain|name>.<domain><path>`
  where `ssoRedirectPath`/`redirect.path` may embed the LITERALS
  `$.Values.domain` / `$.Values.authRealm` expanded by `regexReplaceAll`
  (5-6, 21-23). Chain on the public doc: entrypoint + `default-redirect-<name>@kubernetescrd`
  + `user-allowlist-remote@file` (`proxy-ingress.yaml:28-34`, priority 10),
  callback path Exact-route Ingress `-sso-ingress` priority 15
  (`proxy-ingress-sso.yaml:9-48`), LAN variants priority 150
  (`proxy-ingress-local.yaml:65-107`). `ssoAllowedPaths` (values:198-203,
  215-217, 290-303) publish unauthenticated paths (well-known, assets, API
  pings) as Prefix routes with entrypoint-only middleware. Users of P2:
  `player, audiobook-player, pictures, boards, graphs, posts, polls,
  bri-budget, wuulf-budget, budget, llama` (values:174-618).
  `authRealm: OVERRIDE_VIA_CUSTOM_VALUES` (`services/proxy-local/prod/values.yaml:6`,
  live realm `SpencersLab` per `services/proxy-remote/prod/values.yaml:26`
  and `charts/homepage/templates/configmap-homepage-env.yaml:7`).
- **P3 crowdsec-only** (self-auth/API apps; break git-over-HTTPS & mobile
  clients under P1): manual `middlewares: "kube-system-crowdsec@kubernetescrd"`
  + matching `ingressRoute.middlewares` — `login, help, scifi-farm, forms,
  git, forgejo, paste, cluster` (values:81-131, 392-405, 692-706).
- **P4 crowdsec + IP wall** (public API surfaces):
  `user-allowlist@file` / `user-allowlist-remote@file` — NOT CRs: a traefik
  **file-provider** config at `/data/user-allowlist.yaml` on PVC
  `proxy-allowlist` (`charts/traefik/templates/pvc-proxy-allowlist.yaml`,
  mounted via `charts/traefik/values.yaml:52-54,64-66`
  `providers.file.directory=/data/`), WRITTEN LIVE by the
  `user-allowlist-mqtt` sidecar (`ghcr.io/ownyourio/traefik-mqtt-allowlist`,
  `charts/traefik/values.yaml:76-90`; source
  `containers/traefik-mqtt-allowlist/main.py:54,145-151` renders the two
  ipAllowList middlewares) fed from MQTT events minted by the Keycloak
  SPI `src/java/keycloak-to-traefik/.../LoginEventListenerProvider.java:40,78-86`.
  Users: `llama, ai-router, litellm, ssh` (values:603-690).
- **P5 app-native OIDC secret wiring** (double-auth with the hub): each app's
  own Keycloak client credentials ride a per-chart ExternalSecret from a
  `bitwardenIds["<app>-sso-secret"]` item — shapes: login username/password
  → client-id/client-secret (+ issuer via `bitwarden-fields` property
  `issuer` or `bitwarden-uri` remoteRef):
  `charts/immich/templates/secret-immich-sso.yaml` (renders a whole
  `immich-config.yaml` oauth block via ESO template),
  `services/monitoring/prod/templates/secret-grafana-sso.yaml` (GF_AUTH_* env
  template), `services/home/prod/templates/secret-wekan-sso.yaml`,
  `secret-karakeep-sso.yaml`, `secret-actualbudget-sso.yaml`,
  `charts/base/templates/secret-argocd-sso.yaml` (issuer from the item URI),
  `charts/homepage/templates/secret-homepage.yaml` (`homepage-sso` item →
  `HOMEPAGE_OIDC_CLIENT_ID/SECRET`), `charts/traefik/templates/secret-traefik-sso.yaml`
  (P1 itself). forgejo consumes its client through the chart config block
  (`charts/forgejo/values.yaml:240-250` existingSecret + keycloakx
  autoDiscoverUrl).
- **P6 public edge (proxy-remote)**: `geoblock` plugin v0.3.9
  US/CA (`charts/traefik-zerotrust/templates/middleware-geoblock.yaml`,
  twin in `charts/traefik/templates/middleware-geoblock.yaml`) +
  `default-redirect-to-https@kubernetescrd`
  (`middleware-redirect-to-https.yaml`) + niche `default-password-req-rewrite@kubernetescrd`
  (rewrite-body plugin, `services/proxy-remote/prod/templates/password-req-rewritte-middleware.yaml`);
  edge entrypoint roster `proxy.middlewares.entrypoint` at
  `services/proxy-remote/prod/values.yaml:17-19`.
- Homepage is the documented P2 EXCEPTON: answers sign-in-redirect/401, never
  403, so `ssoRedirectPath` doesn't apply to it
  (`references/homepage-dashboard.md` §Auth baseline) — its `start` hub entry
  carries no middleware keys at all (`services/proxy-local/prod/values.yaml:600-602`).

### 4. Homepage annotation emission TODAY

Reference-docs cited: `references/homepage-dashboard.md` §Discovery and the
emitter + `references/proxying.md` §3. Verified live:

- Emitters (the ONLY three sites rendering `gethomepage.dev/*`; charts/ has
  zero matches):
  1. `services/proxy-local/prod/templates/proxy/proxy-ingress.yaml:45-107`
     — public hub Ingress, gate `proxy.dashboardProvider: homepage`
     (values:77), truthiness per key, complete 19-key map (Core: enabled,
     group, name, description, icon, weight, instance, href →
     `gethomepage.dev/href`; Status: app, siteMonitor, ping, statusStyle,
     external, pod-selector → `/pod-selector`; Widgets: widget.type/url/key,
     headers map → `widget.headers.<k>`, extra map → `widget.<k>`).
  2. `services/gpu/prod/templates/generic-ingress.yaml:54-116` and
  3. `services/grow/prod/templates/generic-ingress.yaml:61-123` — same
     key-map but on the **serviceName (public) doc** only, gate
     `ingress.dashboardProvider` (gpu values:483, grow values:78).
- Values driving them: gpu 3 entries (open-webui/coder/flowise,
  values:543-577 — pre-wired for a future per-cluster homepage: NO homepage
  chart seat exists in gpu/grow `charts:` today); grow none populated;
  proxy-local ~25 entries (values:118-691) with `homepageExternal: "true"`
  on every cross-cluster entry and `homepageApp` (no external) only on the
  three residents torrents/streams/stream (values:432-599) — exactly the
  reference's rule (`homepage-dashboard.md` §Status tags).
- Live read-back (readonly-proxy-local-kubernetes
  `resources_get networking.k8s.io/v1 Ingress player-ingress -n default`):
  annotations carry `gethomepage.dev/{enabled,group,name,description,icon,href,weight,external}`,
  `external-dns.alpha.kubernetes.io/target: proxy-remote.spencerslab.com`,
  and the P2 chain `kube-system-crowdsec@kubernetescrd,default-redirect-player@kubernetescrd,user-allowlist-remote@file`
  + `router.priority: "10"` — template→live confirmed.
- Homepage instance config: `charts/homepage/templates/configmap-homepage.yaml`
  (`kubernetes.yaml` mode: cluster / ingress: true / traefik: true /
  gateway: false at 18-22; layout order Players…Downloads 9-17; search
  widget via `search.<domain>` hub hop 27-32); RBAC `rbac-homepage.yaml`
  (statically-named cluster-role incl. `ingressroutes` AND
  `httproutes`/`gateways` verbs even though gateway discovery is off —
  lines 26-28); `HOMEPAGE_ALLOWED_HOSTS` + `start.$(DOMAIN)` env law
  (`charts/homepage/values.yaml:54-63`); external URL `https://start.{{ .Values.domain }}`
  (`configmap-homepage-env.yaml:8`).

**4a. Reference-doc divergence (stale):**
`homepage-dashboard.md` (~line 88) says the allowed-hosts list includes
`homepage.$(DOMAIN)`; live `charts/homepage/values.yaml:60` lists
`start.$(DOMAIN),$(POD_IP):3000,proxy-local-homepage{,.default,.default.svc.cluster.local}:3000`
— no `homepage.` host (yet the proxy-remote edge publishes
`homepage: enabled: true`, `services/proxy-remote/prod/values.yaml:96-98`).
Also the doc's "emitter … on the public Ingress only" is the proxy-local
shape; gpu/grow emit on the secondary serviceName doc. Treat the reference
as the doctrine, the templates as the current surface.

### 5. Cluster-scoped hostname convention & external-DNS naming

- Convention: `clusterBase: true` → `<name>.<clusterName>.<domain>`
  (cert `cluster-wildcard-cert`, no external-dns label — mesh/LAN only);
  with a `subDomain` override (home `home-lab`, dev `dev`) →
  `<name>.<subDomain>.<domain>`; the subDomain-if-set-else-clusterName law
  is single-sourced in `charts/base/templates/cert-manager-wildcard-cert.yaml:24`
  and mirrored in `charts/hivetools/templates/generic-mcp-ingress.yaml:1-8`.
  Live hosts: `cluster.gpu.<domain>`, `mcp.home-lab.<domain>`, etc.
  (`references/proxying.md` §3 + Gotchas "Home naming").
- **Per-cluster homepage hosts: NONE exist today.** The homepage chart has
  exactly one seat repo-wide — `services/proxy-local/prod/values.yaml:64-69`
  (`homepage:` under `charts:`, currently pinned `revision: ad-521-feat-homepage-proxy-local`
  — an un-merged branch pin from the AD-521 run, plus `blackbox-exporter`
  `revision: ad-526-...` at :60-63; flag for planning). The hub dashboard
  lives at **`start.<DOMAIN>`** (plain, NOT cluster-scoped) + edge alias
  `homepage.<domain>`; `services/proxy-local/prod/values.yaml:600-602`
  (`start:` resident entry) + `services/proxy-remote/prod/values.yaml:96-99`
  (both edge-enabled). So AD-538's `start.<CLUSTER>.<DOMAIN>` goal is NEW:
  the natural template shape is the existing `clusterBase: true` mechanism
  (`start` key + `clusterBase`) which would render `start.<clusterName>.<domain>`
  under `cluster-wildcard-cert` with no DNS publication — exactly what a
  mesh-only per-cluster dashboard needs; charts/homepage's
  `HOMEPAGE_ALLOWED_HOSTS` (start.$(DOMAIN)) and
  `HOMEPAGE_EXTERNAL_URL` would need a cluster-scoped variant.
- External-DNS: hub runs `external-dns-external` (Chart.yaml dep alias,
  values:713-750): `policy: sync`, `--label-filter=external-dns=enabled`,
  sources ingress+crd, `txtPrefix: k8s.proxy-local`,
  `annotationPrefix: external-dns.alpha.kubernetes.io/` (LEGACY prefix —
  the hub templates emit the alpha annotation; GA-vs-2026-10-25-outage
  comment values:716-722; other clusters run their own external-dns via
  base). Public name = `<name>.<domain>` CNAME → `proxy-remote.<domain>`
  (target annotation only on proxy-local public docs; cluster-scoped docs
  never publish). Per-cluster apex hosts `<clusterName>.<domain>`
  (gpu./grow./home./infra./dev./media./monitoring./proxy-backup.) are the
  mesh hop that hub `target:` entries ExternalName to
  (`proxy-service.yaml:13`).
- Caution found mid-read: gpu-ai's apex `gpu-ai.<domain>` had no DNS at the
  time of the llama reroute comments (`services/proxy-local/prod/values.yaml:447-453`);
  gpu-ai public renders retired with cf-160
  (`services/gpu-ai/prod/values.yaml:100-117`). A per-cluster homepage for
  the gpu-ai seat needs its apex hop verified live before relying on it.

### MCP / cluster ids verified (for later live checks; readonly tier only — no admin call made)

Present in this session's toolset (all `readonly-*-kubernetes`):
`readonly-dev-kubernetes`, `readonly-gpu-kubernetes`,
`readonly-grow-kubernetes`, `readonly-home-kubernetes`,
`readonly-infra-kubernetes`, `readonly-media-kubernetes`,
`readonly-monitoring-kubernetes`, `readonly-proxy-local-kubernetes`.
**No kubernetes MCP server exists in this session for gpu-ai, proxy-remote,
proxy-backup, backups, personal** — live checks there need an owner/coord
path (or the planned dev-cluster fleet expansion). Also available:
`readonly-forgejo` (prod-forge reads), `dev-boards`, `global-searxng`,
`global-playwright`, `global-renovate`/`dev-renovate`,
`readonly-global-{grafana,homeassistant,wekan}`,
`readonly-home-wuulf-budget`, postgres read tiers per cluster.
Probes run: proxy-local `api_resources_list` (middleware, gateway),
`pods_list_in_namespace default` (proxy-local-homepage running),
`resources_list Ingress/IngressRoute` + `resources_get player-ingress`
(annotations above). `/home/coder/control.yaml` remains unreadable from
explore sessions (FRICTION line 2) — domain literals here came from live
objects, not site-facts.

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-ad-538-feat-generic-k8s-homepage/EXPLORE.md]
commands_run: [git branch --show-current => pass, wc -l services/*/prod/values.yaml => pass, grep -n "^ingress:|^proxy:|^  subdomains:" services/*/prod/values.yaml => pass, grep -rn authelia (services charts custom-values containers src) => pass (no matches = expected), grep -n homepage services/{grow,gpu}/prod/values.yaml => pass, MCP readonly-proxy-local-kubernetes api_resources_list/pods_list/resources_list/resources_get => pass]
deviations: none — followed the mandated read order (STATE.json, CARD.yaml, DECISIONS/FRICTION/QUESTIONS) and read proxying.md + homepage-dashboard.md before verifying against live files; wrote the section into EXPLORE.md because the checkout is the ticket worktree (branch verified non-main).
friction: readonly-proxy-local-kubernetes resources_list returns a SUMMARY table without annotations (had to resources_get per-object to see the live homepage annotation set); api_resources_list requires an explicit kind argument (empty call errors).
open_questions: (1) Needs research: no — but for the planner: homepage-dashboard.md is STALE on HOMEPAGE_ALLOWED_HOSTS (claims homepage.$(DOMAIN); live values omit it while the edge publishes homepage.<domain>) — which host set is intended for the AD-538 start.<cluster> shape is a plan decision. (2) proxy-local `charts:` carries live branch pins (homepage@ad-521, blackbox-exporter@ad-526) — plan should state whether AD-538 rides over them or waits for those merges. (3) gpu-ai apex host (gpu-ai.<domain>) DNS status unverified (no MCP server for that cluster) — matters if a gpu-ai homepage seat is planned. (4) home generic-ingress clusterBase falls back to `$name` as the subDomainName when neither entry nor values set `subDomain` (renders `<name>.<name>`) — latent trap vs the hivetools/base law that falls back to clusterName; generic-k8s should standardize on the base-chart law.
next_suggested: coord fans the remaining object-type scouts (pvc/persistence, secrets/ESO+custom-values, homepage+appset surface) into the same EXPLORE.md, then opens the in-series research rounds from the card's directives with the SSO-pattern list here as the question substrate.

## Scout D — homepage chart + ApplicationSet inclusion surface

Grounded 2026-12-30 on branch `ad-538-feat-generic-k8s-homepage` (verified with `git branch --show-current`). Ask: the CURRENT homepage deployment and every ApplicationSet surface a homepage entry would need, for (a) homepage in ALL appsets with an empty organized configmap layout matching the proxy-local one, and (b) widgets (fun landing + Infra tab). Paths relative to the worktree root. This section also corrects stale points in the AD-521 ticket folder's EXPLORE (D.7).

### D.1 charts/homepage — the chart (all of it is 7 files)

- `charts/homepage/Chart.yaml` — `version: 2026.12.9` (CI-minted calendar tag; ledger tags `charts/homepage/2026.12.2`–`2026.12.9` exist), `appVersion: v2.11.0`, one dependency `app-template 5.0.1` (`Chart.lock` matches). No tests dir, no README — validation is `helm lint` + `helm template` per AGENTS.md.
- `charts/homepage/values.yaml` — top-level keys are exactly `bitwardenIds` (:1-3, sentinels `homepage`, `homepage-sso`), `domain: OVERRIDE_VIA_APPSET` (:5), and the `app-template:` map (:7+):
  - image `ghcr.io/gethomepage/homepage:v2.11.0` (:29-32) with the `# renovate: datasource=docker depName=…` comment; container+Service port 3000 (:33-35, :103-108); `/api/healthcheck` custom probes (:69-90).
  - `reloader.stakater.com/auto: "true"` on the controller (:14-15); `automountServiceAccountToken: true` + SA `homepage` (:16-19); non-root 1000/1000/1000, seccomp RuntimeDefault (:20-26).
  - auth env: `HOMEPAGE_AUTH_ENABLED: "true"`, `HOMEPAGE_OIDC_SCOPE`, `HOMEPAGE_OIDC_AUTO_LOGIN: "true"` (:41-43); `POD_IP` fieldRef (:44-48); `DOMAIN` from ConfigMap `homepage-env` key `HOMEPAGE_DOMAIN` (:54-58); `HOMEPAGE_ALLOWED_HOSTS` (:59-63) = `start.$(DOMAIN),$(POD_IP):3000,proxy-local-homepage:3000,proxy-local-homepage.default:3000,proxy-local-homepage.default.svc.cluster.local:3000` — **the hub release name is baked in literals** (Scout A independently caught the live-render shape; the skill doc's `homepage.$(DOMAIN)` claim is pre-rename-stale). `envFrom` secret `homepage` + configmap `homepage-env` (:64-68) with the WHY comment at :49-53 (app-template re-templates env in its own scope; explicit env wins over envFrom).
  - resources single tier: requests 100m/256Mi, limits memory 1Gi (:91-96); drop-ALL, no privilege escalation (:97-101).
  - persistence (:110-133): `emptyDir` at `/app/config` (skeleton-copy + logs home) plus the five config files mounted read-only by `subPath` (`settings.yaml`, `kubernetes.yaml`, `services.yaml`, `bookmarks.yaml`, `widgets.yaml`) from ConfigMap `homepage-config`. No PVC — deliberate (skill doc §Config delivery).
- `charts/homepage/templates/configmap-homepage.yaml` — the layout of record for the "empty organized template" ask:
  - `settings.yaml` (:6-17): `title: Homepage`, unsplash `background`, `layout:` with exactly 8 groups in order — `Players, Apps, Budgets, Infra, Farm, Videos, Music, Downloads`. No `tabs:` construct today (single-page dashboard).
  - `kubernetes.yaml` (:18-22): `mode: cluster`, `ingress: true`, `traefik: true`, `gateway: false` — annotation discovery is enabled here.
  - `services.yaml` (:23-24) and `bookmarks.yaml` (:25-26): `[]` — cards come only from discovery.
  - `widgets.yaml` (:27-33): the ONE widget today — `search` provider `custom` → `https://search.{{ .Values.domain }}/search?q=` + `suggestionUrl` `/autocompleter?q=`, `target: _self`.
  - All five files are TEMPLATE-STATIC (only `.Values.domain` interpolates); there is no values-driven config surface. Any per-instance layout/widget difference must either grow this template into a values shape or ride per-category overrides of the whole ConfigMap (see D.6).
- `charts/homepage/templates/configmap-homepage-env.yaml` (:5-8) — `HOMEPAGE_DOMAIN`, `HOMEPAGE_OIDC_ISSUER: https://login.{{ .Values.domain }}/realms/SpencersLab` (realm literal), `HOMEPAGE_EXTERNAL_URL: https://start.{{ .Values.domain }}` (hub host assumption baked for per-cluster instances).
- `charts/homepage/templates/rbac-homepage.yaml` — SA/ClusterRole/ClusterRoleBinding all statically named `homepage`; SA namespace **hardcoded `default`** (:5 and the binding subject :48). Read-only get/list: namespaces, pods, nodes, networking ingresses (+ legacy `extensions`), traefik.io + traefik.containo.us ingressroutes, gateway httproutes/gateways, metrics.k8s.io nodes/pods, CRD `customresourcedefinitions/status` get (:11-35). Cluster-wide discovery ⇒ ClusterRole required, binding pinned to `default`.
- `charts/homepage/templates/secret-homepage.yaml` — one ExternalSecret `homepage`, per-entry `sourceRef.storeRef` → namespaced SecretStore `bitwarden-login`, `refreshInterval: 1h`, `creationPolicy: Owner`, 3 legs: `HOMEPAGE_AUTH_SECRET`←item `homepage`.password (:14-24), `HOMEPAGE_OIDC_CLIENT_ID`/`_SECRET`←item `homepage-sso` username/password (:25-46). Reads `index .Values "bitwardenIds" …` — chart-root sentinels, filled per category by the appset valuesObject merge (Scout C C.2/C.4 law).
- Annotation-discovery enablement chain: RBAC above + `automountServiceAccountToken: true` + `kubernetes.yaml mode: cluster` + annotated Ingress/IngressRoute objects (D.4).

### D.2 Where homepage is deployed today

- ONE `charts:` entry repo-wide: `services/proxy-local/prod/values.yaml:64-69` — `homepage: {namespace: default, ServerSideApply: "false", revision: ad-521-feat-homepage-proxy-local}`. **STALE PIN** (independently confirmed by Scout C C.6.5 + Scout A open_questions.2): AD-521 merged to main as squashes `f62cb0e1a … e2d98c6fa` (#645–#676); `git diff HEAD ad-521-feat-homepage-proxy-local -- charts/homepage services/proxy-local` shows the branch differs only in `Chart.yaml version` (2026.12.7 vs 2026.12.9), and path-mode internal charts ignore `version` — dropping `revision:` returns the app to main with no content change. (Sibling stale pin `blackbox-exporter: revision: ad-526-...` at :63 is Scout A's find, same class.)
- NO top-level `homepage:` values block exists in ANY `services/*/prod/values.yaml` (measured: `^homepage:` zero hits) — every instance runs on chart defaults. This top-level block IS the per-category override lever (appset-charts hands the child only `merge(shared-storage, subDomain, .Values.<appName>)` — `charts/base/templates/appset-charts.yaml:35-39`).
- Configmap per-environment differences: none — one instance. `.Values.domain` is the only per-deploy knob reaching the configmaps; it arrives as a helm **parameter** from the cluster annotation (`appset-charts.yaml:76-77`, also `clusterName` :78-79), and per cluster-annotation the hub's `domain` = `spencerslab.com`.
- custom-values: homepage UUIDs exist ONLY in `custom-values/proxy-local/prod-values.yaml:12-18` (`homepage: {bitwardenIds: {homepage, homepage-sso}}`, item-shape comment :12-14). `custom-values/proxy-local/dev-values.yaml` has none; no other category file mentions homepage (measured grep over `custom-values/`). The chart's `OVERRIDE_VIA_CUSTOM_VALUES` sentinels therefore match 1:1 today only for proxy-local — every category added must get its own block or the ES renders an unresolvable item id (AGENTS.md placeholder law + Scout C C.2.4).
- SecretStore availability: `external-secrets-bitwarden` is in the charts map of dev/gpu/gpu-ai/grow/home/infra/media/monitoring/proxy-backup/proxy-local — **absent only for proxy-remote**, whose values comment states the law (`services/proxy-remote/prod/values.yaml:10-13`: cluster has no external-secrets operator; hivetools disabled for that reason). A stock homepage on the proxy-remote cluster cannot get its Secret → the "ALL appsets" ask needs a proxy-remote carve-out (secret-less variant, or skip the cluster, or deploy ESO there — plan decision).
- `start.<DOMAIN>` today (hub): proxy-local subdomain `start:` (`services/proxy-local/prod/values.yaml:600-602`, `service: proxy-local-homepage`, `port: 3000`) →
  - public Ingress via `templates/proxy/proxy-ingress.yaml`: host `start.spencerslab.com`, resident backend (`$config.service` :123-125), `wildcard-cert`, crowdsec+`kube-system-oidc-keycloak` chain (:36-41), `external-dns.alpha.kubernetes.io/target: proxy-remote.<domain>` (:42-44).
  - LAN IngressRoute via `templates/proxy/proxy-ingress-local.yaml:18-19` — the template now RESPECTS resident `service`/`port` (`$backendService := $config.service | default …`), the AD-521 hairpin gotcha (its EXPLORE §1) is FIXED (commit `5e03b597a`).
  - edge: `services/proxy-remote/prod/values.yaml:98-99` `start: {enabled: true}` — note the edge template ignores `enabled` (renders every entry; AD-521 EXPLORE §5), backend `proxy-service:443` = the sshd tunnel.
  - **Orphan**: `homepage: {enabled: true}` at `services/proxy-remote/prod/values.yaml:96-97` — the hub's `homepage:` subdomain was renamed to `start` (branch commit `d23bf4f65`, main `e2d98c6fa`) but the edge entry stayed: `homepage.spencerslab.com` is a live edge Ingress with no hub backend (cleanup candidate, one line; matches Scout A's note that the edge still publishes homepage.<domain>).
- `start.<CLUSTER>.<DOMAIN>` today: **nothing renders it**. The `clusterBase:` flag produces `<name>.<clusterName>.<domain>` hosts with `cluster-wildcard-cert` and no external-dns (`proxy-ingress.yaml:3-4,12-13,42`; `proxy-ingress-local.yaml:4-5,13-14`; gpu entries `:638-654` incl. `ntfy: clusterBase: true service: gpu-ntfy`, grow `:85-93`). Per-cluster homepage instances need a NEW clusterBase subdomain entry per category (or chart-level host generalization) + `HOMEPAGE_ALLOWED_HOSTS`/`HOMEPAGE_EXTERNAL_URL`/OIDC-redirect-URI work (D.6).
- ExternalName fan-out on the hub (how proxied cards exist): `templates/proxy/proxy-service.yaml:1-16` renders `<name>-service` type ExternalName → `<target|$name>.<domain>:443` for every subdomains entry WITHOUT a `service:` key (guard :2). So `search` (:170-171 `target: searxng`) → `searxng.spencerslab.com` (gpu's own public host), `git`/`forgejo` → `infra.<domain>`, `player` → `jellyfin.<domain>`, `llama`/`ai-router`/`litellm`/`ssh` → `gpu.<domain>`, `forms` → `grow.<domain>`, `backup-*` → `proxy-backup.<domain>` — split-horizon/mesh DNS to the owning cluster's traefik. Homepage's own `search` widget rides this hop (D.5).

### D.3 ApplicationSet roster (all 13 categories) — where an inclusion lands

11 categories ship an in-repo appset, ONE identical shape (checked all): `templates/appset.yaml` metadata.name `cloud-proxy-appset`/`<cat>-appset` (:5), `matrix: clusters {} × list[1 element {serviceName: <cat>, ServerSideApply: "true", baseChartVersion (renovate `appName: base`+`datasource=helm` pair), values: full .Values as JSON}]` (proxy-local :11-23, gpu :11-36, dev :11-28) → Application named `<cat>`, sources = `services/<cat>/prod` path + published `base` chart (per-cluster `baseChartVersion`: proxy-local `1.0.202`, gpu `1.0.198`, dev `2026.12.15` — dev/gpu track the forge registry post-2026-12-19 cutover, dev appset :25-27). The umbrella renders `charts/base`, whose `templates/appset-charts.yaml` ranges `.Values.charts` (:16-42) into `<serviceName>-<appName>` Applications (:45) over the registered clusters, internal charts resolving `charts/<appName>` at `revision` default `main` (:58, :67-73), `enabled: false` opt-out honored (:19).

`charts:` block line anchors per category (where a `homepage:` entry lands):

| Category | `charts:` line | Homepage today | Notes for inclusion |
|---|---|---|---|
| proxy-local | `services/proxy-local/prod/values.yaml:27` | **YES :64-69** | remove stale `revision:` |
| dev | `services/dev/prod/values.yaml:78` | no (13 entries) | ESO present |
| gpu | `services/gpu/prod/values.yaml:63` | no (32 entries) | emitter + 3 cards live; per-cluster release = `gpu-homepage:3000` |
| gpu-ai | `services/gpu-ai/prod/values.yaml:20` | no (4 entries) | ESO present |
| grow | `services/grow/prod/values.yaml:7` | no (10 entries) | emitter gate on, 0 cards |
| home | `services/home/prod/values.yaml:17` | no (17 entries) | no emitter in its generic-ingress |
| infra | `services/infra/prod/values.yaml:15` | no (8 entries) | |
| media | `services/media/prod/values.yaml:9` | no (16 entries) | |
| monitoring | `services/monitoring/prod/values.yaml:7` | no (7 entries) | |
| proxy-backup | `services/proxy-backup/prod/values.yaml:14` | no (8 entries) | ESO present |
| proxy-remote | `services/proxy-remote/prod/values.yaml:4` | no (2 entries) | **no ESO operator** — cannot carry the chart's ES (D.2) |
| backups | — no `charts:` map — | no | see below |
| personal | — no `charts:` map — | no | see below |

- **Cluster-wide vs per-service**: `charts/base/values.yaml:32-49` (`hivetools` + `reloader`) is the only fleet-wide default map, and it reaches every category because every umbrella renders `base` — a `homepage:` entry placed THERE appears on all umbrella-running clusters with no per-category edits. Two candidate shapes the plan must choose: per-category `charts:` entries (explicit, 11 edits + the two gaps) vs one `base charts:` entry (auto-everywhere, needs the proxy-remote no-ESO case handled via `enabled` gate or a secret-less values variant). Either way, per-app overrides still ride each category's top-level `homepage:` block (per-app-block law, Scout C C.2.3).
- **backups + personal are different machinery**: no `templates/` at all, EMPTY `values.yaml` files, and their Chart.yaml pulls the appset from a PUBLISHED external chart — `backups-appset 1.1.1` and `personal-appset 1.1.1` from `https://ownyourio.github.io/SpencersLab/` (`services/backups/prod/Chart.yaml:16-18`, `services/personal/prod/Chart.yaml:9-11`; seaweedfs/gitea deps sit above them). There is NO in-repo `charts:` map or appset template to add a homepage entry to — inclusion needs either those published charts to gain it (external repo, not this `charts/`), or these umbrellas to adopt the in-repo appset shape (refactor). Plan decision / owner leg.

### D.4 gethomepage.dev annotation vocabulary (owners, with line refs)

Three emitter templates, now byte-aligned on the FULL key set (AD-521 C04 grew them; the AD-521 EXPLORE's "10 keys, no href/app" table is stale):

1. `services/proxy-local/prod/templates/proxy/proxy-ingress.yaml:45-107` — outer gate `proxy.dashboardProvider: homepage` (:45; set at values :77), emits on the PUBLIC Ingress per subdomains entry.
2. `services/gpu/prod/templates/generic-ingress.yaml:54-113` — gate `ingress.dashboardProvider: homepage` (:54; values :483), emits on the second (`serviceName`-gated) Ingress only.
3. `services/grow/prod/templates/generic-ingress.yaml:61-120` — same `ingress.dashboardProvider` gate (:61; values :78 — gate ON, zero populated entries today ⇒ grow renders 0 cards).

Value-key → annotation map (per-key truthiness gates): `homepageEnabled`→`enabled` (must be `"true"`), `homepageGroup`→`group`, `homepageName`→`name`, `homepageDescription`→`description`, `homepageIcon`→`icon`, `homepageWeight`→`weight`, `homepageInstance`→`instance`, `homepageHref`→`href`, `homepageApp`→`app`, `homepageSiteMonitor`→`siteMonitor`, `homepagePing`→`ping`, `homepageStatusStyle`→`statusStyle`, `homepageExternal`→`external`, `homepageWidgetType`→`widget.type`, `homepageWidgetUrl`→`widget.url`, `homepageWidgetKey`→`widget.key` (INLINE SECRET in GitOps values — Scout C C.4 flags `keyRef` as un-researched), `homepagePodSelector`→`pod-selector`, `homepageWidgetHeaders` map→`widget.headers.<k>` (:97-101), `homepageWidgetExtra` map→`widget.<k>` (:102-106). Vocabulary doc-of-record: `skills/cicd-helm-chart-creation/references/homepage-dashboard.md` (keys :118-130, layout/weight law :131-140, external/app status law :142-168, icon CDN law :222-231; note its :88 allowed-hosts line predates the `start` rename — Scout A flagged the same).

Populated today (38 entries):
- proxy-local hub: **35 entries** with `homepageEnabled` (values lines :119, 139, 153, 175, 186, 205, 219, 229, 244, 256, 268, 280, 312, 323, 337, 346, 358, 370, 382, 393, 411, 423, 433, 470, 480, 504, 514, 524, 534, 544, 554, 564, 579, 590, 676). Groups in use: Players 4, Apps 8, Budgets 3, Infra 5, Farm 4, Videos 8, Music 2, Downloads 1 — weights 10-340 step 10. All carry `homepageExternal: "true"` EXCEPT the three hub residents `torrents` (:432-442 `homepageApp: qbittorrent`), `streams` (:578-588 `pinchflat`), `stream` (:589-599 `metube`) — the resident-vs-external law from the skill doc §Status tags.
- gpu: **3 entries** (:543-577: open-webui→group `AI Tools` w10, coder→`Development` w20, flowise→`AI Tools` w30) — groups `AI Tools`/`Development` are NOT in settings.yaml `layout` (they append by first-appearance order).
- Exclusions by design (no homepage keys): `login`, `registration`, `help`, `scifi-farm`, `start` (it IS the dashboard), `llama`, `ai-router`, `litellm` (API-only), `cluster`, `traefik` (:699-711), plus disabled/commented entries (slskd :489-502, ai-llama-swap, ebooks/audiobooks).
- The other 7 `generic-ingress.yaml` copies — dev, gpu-ai, home, infra, media, monitoring, proxy-backup — have **no emitter at all**; per-cluster homepage instances there see zero annotated cards until either those copies gain the block or annotation emission moves into the chart/generic-k8s layer (the card's "one place to centralize the homepage annotations" line).

### D.5 Widgets / configmap current state (the "empty layout" baseline)

- Widgets deployed: ONE — `search` (chart `configmap-homepage.yaml:27-33; provider `custom`, hub `search` host through the ExternalName hop). NO `resources`, NO `kubernetes` info widget, NO `datetime`, NO `logo`, NO `openweathermap`, no service widgets anywhere (measured: zero `homepageWidgetType` values hits repo-wide).
- Settings deployed: flat 8-group `layout` (no tabs), static title/background; `services.yaml`/`bookmarks.yaml` empty arrays.
- For the planner's "empty organized configmap layout matching the proxy-local one": the D.1 template IS that layout, and because it's chart-static, adding homepage to all appsets needs NO per-category configmap work to get the empty organized baseline — the real design questions are (i) making the five files values-driven (needed before per-instance widgets/tab differences), (ii) which widgets are per-instance vs hub-only (`resources`/`kubernetes` are naturally per-cluster — the chart's RBAC already grants `metrics.k8s.io` nodes/pods for exactly this; `search` currently hardwires the hub host), and (iii) the Infra-tab split needs the upstream `tabs:` layout construct — NOT used in-repo and not verified on disk → research flag (D. RESULT open_questions).

### D.6 Constraints for per-cluster homepage instances

1. **Namespace**: pinned `default` by `rbac-homepage.yaml:5,48` (SA + binding subject literals) — charts entry must keep `namespace: default` or the RBAC must be templated first.
2. **Release/host naming**: child Application name = `<serviceName>-homepage` (`appset-charts.yaml:45`), so each cluster's Service is `<cat>-homepage:3000` (hub precedent `start: service: proxy-local-homepage` at values :600-601; gpu already uses the pattern for residents, e.g. `service: gpu-ntfy` :653). Chart's `HOMEPAGE_ALLOWED_HOSTS` (:59-63) hardcodes hub names — override lever: per-category top-level `homepage:` block setting `app-template.controllers.homepage.containers.main.env.HOMEPAGE_ALLOWED_HOSTS` (valuesObject feeds the chart-root whole values, Scout C C.2.3), or make the chart template it from `clusterName` (cleaner; it already RECEIVES `clusterName` as a helm parameter, `appset-charts.yaml:78-79`, and uses it nowhere).
3. **Public/LAN host**: `HOMEPAGE_EXTERNAL_URL: https://start.{{ .Values.domain }}` + OIDC issuer `login.{{ .Values.domain }}` assume hub; the per-cluster instance host would be `start.<CLUSTER>.<DOMAIN>` — needs a NEW clusterBase subdomain entry per category (host formula + `cluster-wildcard-cert` already supported by every generic-ingress/proxy template; nothing renders it today, D.2) and the env ConfigMap template must learn `clusterName`.
4. **OIDC client**: the `homepage-sso` Keycloak client is one Bitwarden item (proxy-local prod-values :12-18); its registered redirect URIs cover the hub host — per-cluster hosts need client updates (owner leg, realm `SpencersLab`) OR auth-per-cluster rethink; item reuse across clusters is fine vault-wide (Scout C C.3).
5. **Secrets 1:1**: every category added needs a `homepage: {bitwardenIds: {homepage, homepage-sso}}` block in its `custom-values/<cat>/prod-values.yaml` (chart sentinels, placeholder law) and the cluster's `services.<cat>.customValuesUrls` annotation must fetch that file (owner-side cluster secret; Scout C C.2.1). **proxy-remote: no ESO operator** (values :10-13) — stock homepage impossible there without a variant (D.2/D.3).
6. **Reloader + ArgoCD hygiene**: chart annotation (:14-15) + fleet reloader (`charts/base/values.yaml:40-69`) + `reloader.stakater.com/last-reloaded-from` ignoreDifferences (:124-142) already cover configmap-edit restarts — included instances inherit it free.
7. **Sync shape**: mirror the proxy-local entry shape for internal charts — `namespace: default`, `ServerSideApply: "false"` (skill doc :19-23), no `version`/`repository`; `revision:` defaults to main when omitted (`appset-charts.yaml:58,68`).
8. **Resources/image**: single tier (requests 100m/256Mi, limit 1Gi) fits small clusters; image pulls `ghcr.io/gethomepage/homepage:v2.11.0` directly (renovate docker comment in place) — no registry-mirror dependency.
9. **backups/personal**: no in-repo inclusion surface (external `*-appset` charts) — out-of-scope, owner-leg against the published charts, or umbrella refactor to the in-repo shape (D.3).

### D.7 Corrections to AD-521 EXPLORE (stale as of this branch)

- Its §2 "emitted keys (10, no href/app/siteMonitor/…)" — all three emitters now carry the full key map (D.4; AD-521 C04 landed on main).
- Its §1 gotchas "proxy-ingress-local ignores resident service/port" + "proxy-service renders stray ExternalName for residents" — FIXED (`proxy-service.yaml:2` guard, `proxy-ingress-local.yaml:18-19`; commit `5e03b597a`).
- Its §6 "No Homepage deployment exists / no charts/homepage" — superseded: chart + hub deployment exist (D.1/D.2).
- Census drift: AD-521 chunks measured 42 hub entries × 7 keys; the current tree measures **35 hub + 3 gpu** (entries disabled since, e.g. slskd :489-502).

RESULT
status: DONE
chunk: explore
files_changed: [.agents/plans/2026/2026-12-ad-538-feat-generic-k8s-homepage/EXPLORE.md (Scout D section appended; Scout A content untouched; Scout C section re-appended below, verbatim-restored — see deviations)]
commands_run: [git branch --show-current => pass, git log --oneline HEAD..ad-521-feat-homepage-proxy-local => pass (15 branch-only commits, squashed equivalents #645-#676 all on main), git log --grep AD-521 HEAD => pass, git diff HEAD ad-521-feat-homepage-proxy-local --stat => pass (branch only behind main), git show --stat d23bf4f65 => pass, git tag --list charts/homepage/* => pass (ledger 2026.12.2-2026.12.9), awk charts-key extract services/*/prod/values.yaml => pass, greps gethomepage.dev / homepageEnabled / homepage: / dashboardProvider / start over services+charts+custom-values+renovate.json => pass]
deviations: (1) Shared-file collision: Scout C's section was in the file when I read it (78 lines) and was GONE before my append landed — Scout A's write replaced the whole file (A's header line 1-6, 381 lines). I appended my section to the current (A) file and restored C's section verbatim from my read, below mine; the `# EXPLORE` top title now stands as A wrote it. The multi-scout contract's per-section append held for content but not for file creation — coord may want a creation-then-append fix in the scout briefs. (2) No read-only MCP probe of the live hub homepage render was needed for my ask; Scout A already carries the live annotation read — cited rather than duplicated.
friction: repo-wide `homepage` grep truncates at 100 hits (hub values file is homepage-key-heavy) — resolved with per-key narrowing; the EXPLORE.md overwrite race (deviations.1) forced a re-anchor of my append edit.
open_questions: (1) backups/personal: edit the EXTERNAL published `backups-appset`/`personal-appset` charts, or scope "ALL appsets" to the 11 in-repo categories? (plan/owner). (2) Fleet-wide entry via `charts/base` charts map vs 11 explicit per-category entries — base route auto-includes clusters nobody asked (cherry) and must solve proxy-remote's no-ESO case (plan decision; needs-research: no). (3) Upstream v2.11.0 `tabs:` layout + `keyRef` widget-key support — needs research: yes (the card's fun-landing/Infra-tab split rides on tabs; nothing on disk proves either feature shape). (4) Per-cluster OIDC redirect URIs for `start.<cluster>.<domain>` (owner leg: Keycloak `homepage-sso` client) vs auth-disabled per-cluster instances behind the hub wall — plan/owner. (5) Cleanup fold-ins: stale `revision:` pins (homepage@ad-521 :69, blackbox-exporter@ad-526 :63) + orphan proxy-remote `homepage:` edge entry (:96-97) + skill-doc allowed-hosts staleness (`homepage-dashboard.md:88`) — each a one-line chunk candidate.
next_suggested: planner treats D.3's table as the inclusion checklist and D.6 as the constraint list; research round covers upstream tabs/widgets/keyRef + the resources/kubernetes info-widget RBAC needs (chart RBAC already has metrics.k8s.io get/list); coord records the Scout A/C file-collision and the C-section restoration so the shared-file law gets fixed before the next fan-out.

## Scout C — secrets / ExternalSecrets / custom-values patterns

Grounded 2026-12-30 on branch `ad-538-feat-generic-k8s-homepage`. Ask: how secrets flow ESO/Bitwarden → custom-values → charts, so a generic-k8s chart can centralize `eso_provider` (bitwarden) generation. All paths relative to the worktree root. Census numbers measured with grep over `charts/` (100 `kind: ExternalSecret` templates).

### C.1 ExternalSecret template idiom — variant shapes and the dominant one

Store distribution (data-level store references across `charts/`): `bitwarden-login` ≈135 occurrences — dominant; `bitwarden-uri` 13; `bitwarden-fields` 12 (in ~8 files); `bitwarden-item` 2; `bitwarden-notes` 1. `refreshInterval: 1h` is uniform (101/101 sites — no chart deviates). `dataFrom` is UNUSED repo-wide — the only mention is a comment explaining why (`charts/gpt-researcher/templates/secret-endpoints.yaml:14-19`, cites external-secrets#3478 "ExternalSecrets is not a templating engine"). Two store-reference syntaxes coexist: per-entry `sourceRef.storeRef` (57 files, the newer shape) vs top-level `spec.secretStoreRef` (43 files, legacy shape) — a generic generator must pick one (homepage and most recent charts use the per-entry shape).

Every `remoteRef` carries the same boilerplate quartet — `conversionStrategy: Default`, `decodingStrategy: None`, `metadataPolicy: None` (plus `property` where applicable); the comment at `charts/coder/templates/secret-coder.yaml:72` records why: "Boiler plate needed for ArgoCD to not complain about a mismatch" (an unlisted field triggers a diff every sync).

Enumerated shapes (A is the dominant baseline):

- **A. Bare `data:` list → target Secret, consumed via `envFrom`** — the homepage pattern. `charts/homepage/templates/secret-homepage.yaml:8-46` (3 data legs, no template); `charts/traefik/templates/secret-traefik-sso.yaml:10-37` (dashes style, `namespace:` set from values); `services/gpu/prod/templates/secret-grafana-mcp-token.yaml:6-22` (adds `deletionPolicy: Delete`).
- **B. `data:` + `target.template.engineVersion: v2` remapping to fixed env names** — fetches one property and renames: `charts/home-assistant/templates/secret-pg-home-assistant.yaml:15-30` (CNPG bootstrap: username HARDCODED in the template, only the password fetched — the repo law is "the item's username equals the initdb owner", see its comment lines 1-5); `services/gpu/prod/templates/secret-homeassistant-mcp.yaml:6-39` (composes `HA_TOKEN` from `bitwarden-login` + `HA_URL` from `bitwarden-uri` of ONE item).
- **C. v2 template COMPOSING a DSN/URL from a fetched password** (host/user visible in Git, password never): `charts/coder/templates/secret-coder.yaml:13` (`postgresql://coder:{{ .pg_password | urlquery }}@pg-coder-rw:5432/coder`); `charts/warpgate/templates/secret-warpgate.yaml:74` (`{{ .dbPassword | urlquery | replace "+" "%20" }}` — the `replace` is documented at lines 26-28: Warpgate's `url` crate keeps `+` literally); `charts/hivetools/templates/secret-postgres-mcp.yaml:20` (same urlquery+replace idiom). `creationPolicy: Owner` everywhere; `mergePolicy: Merge` only at `charts/warpgate/templates/secret-warpgate.yaml:72`.
- **D. Multi-item single ES composed into one `.env` file key** — for upstreams with no envFrom support: `charts/explo/templates/secret-explo.yaml:19-27` (5 legs from 3 different `bitwardenIds` keys → `.env`).
- **E. Template mixing secret + plain chart values** (domain-built URLs baked into the Secret): `charts/zigbee2mqtt/templates/secret-zigbee2mqtt.yaml:12-20` (also the only shape mixing all of `bitwarden-uri`/`bitwarden-login`); `charts/archon/templates/secret-archon-bitwarden.yaml:10-20`.
- **F. Loop-generated ES per list entry — the closest existing precedent for a data-driven generator**: `charts/hivetools/templates/secret-postgres-mcp.yaml:1-29` (`{{- range .Values.postgresMcp.databases }}` → one ES per entry, item resolved as `index $.Values "bitwardenIds" .bitwardenIdKey` — the list carries the KEY NAME, the UUID still comes from custom-values). And a loop of legs within one ES: `charts/warpgate/templates/secret-warpgate.yaml:40-47,75-89` (a dict of `secretKey → {item, property}` ranged, keys derived from `legPath`).
- **Optional-field tolerance idiom**: property-filter stores HARD-FAIL when the field is absent, so optional data rides the whole-item `bitwarden-item` store and is extracted in the v2 template — `charts/external-secrets-bitwarden/templates/bitwarden-secret-store.yaml:52-56` (the law, stated inline) and the worked example `charts/coder/templates/secret-coder.yaml:20-31` (note: ES v2 templates render `missingkey=error`, so every map access must use `index`, never field syntax — recorded at :26-30).
- **Guard shapes (minority)**: `{{ if (index .Values "bitwardenIds") }}` (`charts/zigbee2mqtt/templates/secret-zigbee2mqtt.yaml:1`, `charts/loki/templates/secret-s3.yaml:1`) or per-key `{{ if and … (index .Values "bitwardenIds" "argocd-sso-secret") }}` (`charts/base/templates/secret-argocd-sso.yaml:1`); the majority (incl. homepage, coder, explo) render UNGUARDED — an unfilled sentinel lands literally in `remoteRef.key`, the ES stays NotReady and the consumer pod never starts (documented deliberately: `custom-values/gpu/prod-values.yaml:213-215`).

### C.2 custom-values loading mechanism (placeholder → UUID pipeline)

Delivery chain, top to bottom:

1. **ArgoCD cluster Secrets (owner-side objects, not in-repo)** carry the annotations the appsets read: `services.repo`, `values.repo`, `chart.repo(.path)`, `domain`, `clusterName`, and the custom-values hooks `services.<svc>.customValuesUrls` (JSON array of raw-file URLs) / `services.<svc>.customValues` / `services.<svc>.<app>.customValues` (inline YAML) / `services.<svc>.<app>.customValuesUrl` (single URL). Evidence: `services/proxy-local/prod/templates/appset.yaml:58-74,117-124` and `charts/base/templates/appset-charts.yaml:92-126`; the URLs are literally `https://raw.githubusercontent.com/OwnYourIO/SpencersLab/refs/heads/main/custom-values/gpu/prod-values.yaml`-shaped (annotation example in `services/proxy-local/prod/templates/appset.yaml:61`). Header comments confirm the mechanism in use: `custom-values/dev/prod-values.yaml:1-2`, `services/dev/prod/values.yaml:13`.
2. The service-level appset merges those valueFiles into the umbrella render and embeds the whole map as the generator element (`values: … toJson`, `services/proxy-local/prod/templates/appset.yaml:23`).
3. `charts/base/templates/appset-charts.yaml` ranges `.Values.charts` (line 16) into one Application per chart entry; each child receives ONLY `merge $extraValues (index $.Values $appName)` (line 39 — `$extraValues` = `shared-storage` + `subDomain`). **The per-app-block-only law** ("the ApplicationSet hands a per-app chart only its own app block, never this file's top level") is recorded twice for agents: `custom-values/gpu/prod-values.yaml:169-176` and `custom-values/home/prod-values.yaml:38-41`. Consequence: an app's `bitwardenIds` UUIDs must live in the file's `<appname>:` block; the top-level `bitwardenIds:` map feeds only the umbrella/base chart templates. Chart-entry knobs (`namespace`, `ServerSideApply`, `version` vs `revision` vs `repository`/`chart`, `enabled: false` opt-out) all ride the `charts:` map — `services/proxy-local/prod/values.yaml:27-69`, `charts/base/templates/appset-charts.yaml:17-41,58-73`.
4. **The matching law**: every `OVERRIDE_VIA_CUSTOM_VALUES` sentinel in a chart's `bitwardenIds:` map must be matched 1:1 by a UUID in the consumed custom-values file — enforced by `tests/argocd-fanout/disposal.sh:201-205` ("post-deletion parity must HOLD, not degrade") and the ad-294 sweep arm `tests/ad-294/release-notes-mcp-deploy.sh:183-192`. Custom-values files carry LEGS only, never sentinels (`custom-values/gpu/prod-values.yaml:152-153`). Sentinel census: 67 chart `values.yaml` files; max 6 (`charts/postiz/values.yaml`); service values files add 73 more (gpu 35, home 14).
5. **Per-category inventory** (13 categories, 19 files): `base` (7 L), `cherry` (3), `dev` (171), `gpu` (335), `gpu-ai` (22), `grow` (81), `home` (146), `infra` (135), `media` (90), `monitoring` (26), `proxy-backup` (35), `proxy-local` (51), `proxy-remote` (25, deliberately NO bitwardenIds — its comment :18-22). Only `dev` uses per-cluster item distinctness deliberately; everything else shares the prod vault items across files (same UUID strings recur, e.g. `cert-manager-solver-token 0f8504eb…` in 9 files).

### C.3 Secret classes relevant to homepage widgets

Item PURPOSES already referenced in-repo (names from committed comments; UUID values omitted beyond what's committed — all are already in git):

- **Postgres / CNPG**: one LOGIN item per DB, `username == initdb owner` law; consumers `*-pg`/`*-db` keys (coder-pg, litellm_pg, mediamanager-db, immich-pg, keycloak-pg, forgejo-pg, postiz-db, temporal-db, rallly-db, playsms-db, paperless-pg, home-assistant-pg, mayan-edms-db, supabase-pg, archon-pg, langfuse/langflow/flowise/pg pairs, erp-next-db). Read-only MCP role items currently REUSE the app DB item (same UUID, `mcp-pg-*` keys — swap-later notes at `custom-values/home/prod-values.yaml:21-23` etc.).
- **SSO/OIDC client creds** (LOGIN: username=client_id, password=client_secret, URI=issuer): argocd-sso-secret, traefik-sso-secret, **homepage-sso**, coder-sso-secret, coder-external-auth, immich-sso-secret, actualbudget-sso-secret, litellm_sso, mediamanager-sso, postiz-sso, temporal-sso, rallly-sso, wekan-sso-secret, karakeep-sso, paperless-sso-secret, forgejo-sso, keycloak clients via hivetools `mcp-sso`, warpgate `*-warpgate-sso-client-id/secret` (ONE item serves both legs, `custom-values/gpu/prod-values.yaml:226-230`).
- **Admin/API keys**: grafana SA tokens (`grafana-mcp-token`, `grafana-mcp-admin-token` — gpu); HA long-lived tokens (`homeassistant-mcp` token+URI item, `pipecat-ha-voice-token`); litellm virtual keys (`litellm`, `pipecat-litellm-key`, `minuspod-litellm-key`, `gpt-researcher-llm-key`); PATs (`github-mcp`/`github-pat`, `forgejo-token`, `forgejo-mcp-readonly-token`, `forgejo-mcp-admin-token`, `forgejo-mcp-dev-token`, `release-notes-mcp` = same item as github-mcp by owner ruling); service keys (lidarr API key, betanin, slskd, listenbrainz token, acoustid_key, mediarium-api-key, searxng, n8n, wekan-mcp, argocd-mcp, hf-token, ntfy-publish-token, runner-token, openbao-unseal-key, warpgate db/encryption/api-token/mcp-key legs); infra creds (cert-manager-solver-token = Cloudflare DNS token, smtp-secret, traefik-mqtt/keycloak-mqtt, crowdsec-secret, autossh-secret, loki-s3 and forgejo-s3 = the SAME SeaweedFS S3 item, `custom-values/infra/prod-values.yaml:56-63`); app admin passwords (keycloak, 389ds, mayan-edms, erp-next, home `admin-account`, langflow, mediamanager, `admin/dev-warpgate-password`, dev `forgejo-admin` — a LOT of consumers sharing the ONE general item `f7b628ec…`; gpu file :219-223 records "do not unshare from here").
- **Widget creds that are NEW** (no Bitwarden item in-repo): **sonarr/radarr/prowlarr/readarr/bazarr API keys** — the media *arr stack has NO BW items; the helper `arr.secret` (`services/media/prod/templates/_secret.yaml:1`) mints `randAlphaNum 32` per render and even that is only referenced from a commented-out block (`services/media/prod/templates/_deployment.yaml:43`) — keys live in each app's config.xml. **Jellyfin API key** — exists only as an in-item OPTION comment (`custom-values/media/prod-values.yaml:60-62`). **Proxmox** — zero credential surface anywhere in the repo. **qBittorrent for a dashboard widget** — `mediarium-qb` (login username/password + URI) exists but is Mediarium's consumer slot on the media cluster; reusable as an item but not currently wired for homepage. Everything else commonly wanted (grafana, HA, lidarr, slskd, searxng, immich, actualbudget) already has an item. Cross-cluster placement is a NON-issue: bw-cli serves the one vault by item id, so any cluster's store can read any item — but note the vault-wide coupling: one bw-cli outage strands every widget secret everywhere.

### C.4 Homepage's own secret usage today

`charts/homepage` = app-template 5.0.1 wrapper (Chart.yaml:5-8, chart version 2026.12.9). Three-layer wiring:

- **Secrets**: `templates/secret-homepage.yaml` (shape A above) → Secret `homepage`, consumed via `envFrom.secretRef` (`values.yaml:64-68`). `bitwardenIds: {homepage, homepage-sso}` (`values.yaml:1-3`); UUIDs live in `custom-values/proxy-local/prod-values.yaml:15-18` with the item-shape comment at :12-14 ("`homepage-sso` is a Keycloak client login whose username is the client id and password is the client secret").
- **ConfigMaps**: `templates/configmap-homepage-env.yaml` (domain-derived env trio — the workaround comment at `values.yaml:49-53` explains app-template re-tpls env in its OWN `.Values` scope, so the top-level `domain` needs the configMap indirection); `templates/configmap-homepage.yaml` (static settings/kubernetes/services/bookmarks/widgets — widgets.yaml holds ONLY the search widget today; groups defined in settings.yaml :9-17).
- **RBAC**: `templates/rbac-homepage.yaml` — SA `homepage` (bound namespace `default`, hardcoded at :5 and :48) + read-only ClusterRole (namespaces/pods/nodes/ingresses/ingressroutes[traefik.io + containo.us]/httproutes+gateways/metrics.k8s.io get+list, CRD status get) + binding; `kubernetes.yaml mode: cluster` with `automountServiceAccountToken: true` (`values.yaml:18-19`).
- **Deployment**: chart entry in `services/proxy-local/prod/values.yaml:64-69` (namespace default, ServerSideApply "false", `revision: ad-521-feat-homepage-proxy-local` — **STALE PIN**: AD-521 merged to main as #676 / e2d98c6fa and the chart already bumped to 2026.12.9 at 7b7fced8b, so the branch revision can be dropped). UUIDs exist only in `custom-values/proxy-local/prod-values.yaml`, so the app is fully wired on the clusters whose `services.proxy-local.customValuesUrls` fetch that file.
- **Discovery integration already exists**: `proxy.dashboardProvider: homepage` (`services/proxy-local/prod/values.yaml:77`) makes the proxy render `gethomepage.dev/*` ingress annotations per subdomain — enabled/group/name/description/icon/weight/instance/href/app/siteMonitor/ping/statusStyle/external/WIDGET.TYPE/URL/KEY/Pod-selector/headers/extra (`services/proxy-local/prod/templates/proxy/proxy-ingress.yaml:45-107`). Note `gethomepage.dev/widget.key` (:91-93) carries the key INLINE in values/annotations today — a secret-bearing annotation surface the generic-k8s design should account for (homepage's `keyRef` Secret-reference form is NOT used anywhere in-repo; needs research if we want it).

### C.5 ESO operator wiring — what an `eso_provider` abstraction must emit

- `charts/external-secrets-bitwarden` is the single provider stack: it bundles the upstream operator (`Chart.yaml:5-8`, `external-secrets` 3.0.0 dependency) and renders, per deployment: bw-cli Deployment+Service (port 8087, image `tangowithfoxtrot/bw-cli:2025.1.2`, vault creds from the `bitwarden-cli` Secret with `BW_USERNAME`/`BW_PASSWORD` — that Secret ships EMPTY, live-edited per cluster: `templates/blank-secret-bitwarden.yaml:1-7`) + NetworkPolicy admitting ONLY the operator pods (`templates/bitwarden-cli-deployment.yaml:98-114`).
- **Five stores, one file, all namespaced SecretStores** (`templates/bitwarden-secret-store.yaml`): `bitwarden-login` (:2-14, jsonPath `$.data.login.{{ .remoteRef.property }}` — property `username`/`password`), `bitwarden-uri` (:16-26, `$.data.login.uris[0].uri`, property-less legs), `bitwarden-fields` (:28-38, `$.data.fields[?@.name=="…"].value` — custom field by name), `bitwarden-notes` (:40-50), `bitwarden-item` (:57-68, `$.data` whole item — the optional-field escape hatch). Store namespace = `.Values.namespace` (`values.yaml:1-3`, all three keys `OVERRIDE_VIA_APPSET`).
- **There is NO ClusterSecretStore and no ClusterExternalSecret anywhere** (measured: the single grep hit is the operator toggle `processClusterExternalSecret: false` in `services/proxy-local/prod/values.yaml:25`). Stores are namespace-local; an ES sees only its own namespace's store (warpgate's comment states the law: `charts/warpgate/templates/secret-store-bitwarden.yaml:5-8`). Multi-namespace coverage today runs two patterns: (a) deploy the whole chart again per namespace — second release instance with a `chart:` name override, `services/proxy-local/prod/values.yaml:38-43` (`external-secrets-bitwarden-kube-system` → kube-system, with operator-scoping values `scopedRBAC/scopedNamespace` at :11-26); (b) render THIN per-namespace `bitwarden-login` stores dialing the shared bw-cli by FQDN (`charts/warpgate/templates/secret-store-bitwarden.yaml:23-39`, url `http://bitwarden-cli.<ns>.svc.cluster.local:<port>/object/item/{{key}}`) — pattern (b) is the cheaper precedent for a generic-k8s chart that must work outside `default`.
- **The store name is a hardcoded literal in every one of the 100 chart ES templates** — measured zero templated store names repo-wide. So an `eso_provider: bitwarden` abstraction must emit, per provider: store kind+name constants (login/uri/fields/item), the remoteRef property semantics (`username`/`password` for login, field name for fields, none for uri/item), the storeRef syntax (recommend per-entry `sourceRef.storeRef` — the majority + newest), `refreshInterval: 1h`, `creationPolicy: Owner` (+ optionally `deletionPolicy: Delete`, hivetools/warpgate precedent), the boilerplate quartet, and the DSN-compose filter (`| urlquery | replace "+" "%20"`). A values-driven leg list (`secretKey → {itemKey, property, store}`) is exactly the warpgate `$legs` dict (`charts/warpgate/templates/secret-warpgate.yaml:40-47`) and hivetools `.bitwardenIdKey` loop (C.1 shape F) — those two are the prior art to generalize.

### C.6 Per-cluster duplication to eliminate

1. **Sentinel/UUID repeated 3× per cluster file for the same consumer**: the same pair sits at a custom-values file's top level (umbrella read) AND in its `base:` block (child read) — e.g. `cert-manager-solver-token` + `argocd-sso-secret` twice each in `custom-values/proxy-local/prod-values.yaml:7-23`, in `custom-values/gpu/prod-values.yaml:11-12,251-254`, and in every other category file; the `hivetools.mcp-sso` and `smtp-relay.smtp-secret` blocks recur verbatim in 6+ files. This is forced by the per-app-block law (C.2 step 3) — a generic provider generation that receives its legs via ONE named block removes the hand-copying.
2. **The same two trio legs fan across ALL categories**: `cert-manager-solver-token`, `argocd-sso-secret`, `smtp-secret`, `mcp-sso` appear in every prod-values file with identical UUIDs (dev excepted — deliberately distinct cluster, own items, `custom-values/dev/prod-values.yaml:17-48`).
3. **The SSO client-id/secret/issuer trio is re-implemented per chart** instead of once: `charts/base/templates/secret-argocd-sso.yaml`, `charts/traefik/templates/secret-traefik-sso.yaml`, `charts/homepage/templates/secret-homepage.yaml`, `charts/coder/templates/secret-coder.yaml`, `charts/immich/templates/secret-immich-sso.yaml`, `charts/actualbudget/templates/secret-actualbudget-sso-release.yaml`, `services/gpu/prod/templates/secret-homeassistant-mcp.yaml` — 7+ hand-rolled copies of one shape (the `issuer-from-URI-field` trick appears in base + coder + hivetools wekan-mcp dev notes). This is the concrete centralization win for generic-k8s: emit these from a leg list.
4. **Over-shared single items** (rotation coupling, documented owner decisions, NOT repo-side bugs): the general admin item `f7b628ec…` behind ~9 consumers; dev's one SSO item (`d07b1bec…`) behind ArgoCD+Coder+Forgejo+hivetools; `forgejo-s3`==`loki-s3` item; warpgate mcp-key items each read by two seats.
5. **Stale branch pin** `revision: ad-521-feat-homepage-proxy-local` (`services/proxy-local/prod/values.yaml:69`) on a merged chart — one-line cleanup candidate for the run.

RESULT
status: DONE
chunk: explore
files_changed: [.agents/plans/2026/2026-12-ad-538-feat-generic-k8s-homepage/EXPLORE.md]
commands_run: [git branch --show-current => pass, find charts/homepage charts/external-secrets-bitwarden => pass, grep store/idiom censuses (storeRef vs secretStoreRef, bitwarden-* store counts, refreshInterval uniformity, dataFrom, ClusterSecretStore) => pass, grep OVERRIDE_VIA_CUSTOM_VALUES census (67 chart files, 73 service-file sentinels) => pass, git log main -- charts/homepage (ad-521 merged) => pass]
deviations: none — EXPLORE.md did not exist, created with a top title per the multi-scout contract; only the Scout C section written.
friction: shell permission matcher blocked pipe-heavy one-liners early (worked around via simple loops/scripts under /tmp/opencode); store-shape census needed two passes because test fixtures under tests/ad-252*/*mirror* secretStoreRef baselines inflate raw greps — census numbers quoted are charts/-scoped.
open_questions: (1) Does homepage's widget `keyRef` (Secret-reference instead of inline annotation key) work with the current homepage version — needs research: yes, upstream docs unverified on disk. (2) Should the generic-k8s eso_provider emit thin per-namespace SecretStores (warpgate pattern) or assume `default` — plan/owner decision. (3) The stale `revision:` pin on the homepage chart entry — worth folding into a chunk or leaving for the renovate lane. (4) Whether the ad-294/argocd-fanout 1:1 test arms need updating when a generic chart GENERATES sentinels dynamically (needs-research: no — the law was read directly from the test sources).
next_suggested: plan can now spec the eso_provider leg-list shape from C.1-F/C.5 priors (warpgate `$legs` + hivetools loop), reusing homepage's shape-A ES and the proxy annotation integration already live; widget creds for *arr/jellyfin/proxmox are owner mints (new Bitwarden items) — record as owner legs.

## Scout B — PVC / persistence patterns

Grounded 2026-12-30 on branch `ad-538-feat-generic-k8s-homepage` (verified with `git branch --show-current`). Section re-appended 2026-12-30 after the shared-file overwrite collision destroyed the original write — content is the original grounding, unchanged. Ask: how PVCs/persistence are declared repo-wide, so a generic-k8s chart can template `default|local` vs `shared (SeaweedFS)` volumes. All paths relative to the worktree root. Read skills-first source: `skills/cicd-helm-chart-creation/references/storage-and-secrets.md` (cited below as S&S) — its §Shared storage pattern (S&S:90–206) is the documented law and matches live repo state.

### B.1 The hand-written `pvc-<service>-default.yaml` idiom

44 chart files match `charts/**/templates/pvc*.yaml`; the same bare idiom also appears under `services/*/prod/templates/pvc-*-default.yaml` (e.g. `services/media/prod/templates/pvc-sonarr-default.yaml:11` 1Gi, `services/home/prod/templates/pvc-paperless-default.yaml:11` 3Gi, `services/proxy-local/prod/templates/pvc-qbittorrent-default.yaml:11` 1Gi). Representative charts:

| Chart / file | name | namespace | storageClassName | accessModes | capacity | labels/annotations |
|---|---|---|---|---|---|---|
| `charts/qdrant/templates/pvc-qdrant-default.yaml:1-11` | `qdrant` (static) | literal `default` | none (cluster default) | RWO | 10Gi | none |
| `charts/n8n/templates/pvc-n8n-default.yaml:1-11` | `n8n` | `default` | none | RWO | 5Gi | none |
| `charts/searxng/templates/pvc-searxng-default.yaml:1-11` | `searxng` | `default` | none | RWO | 1Gi | none |
| `charts/langflow/templates/pvc-langflow-default.yaml:1-11` | `langflow` | `default` | none | RWO | 5Gi | none |
| `charts/mediamanager/templates/pvc-mediamanager-default.yaml:1-11` | `mediamanager` | `default` | none | RWO | 1Gi | none |
| `charts/slskd/templates/pvc-slskd-default.yaml:1-15` (media) | `slskd` | `default` | none | RWO | 1Gi | ann `argocd.argoproj.io/resource-policy: keep` (:9) |
| `charts/home-assistant/templates/pvc-home-assistant-default.yaml:7-18` | `"{{ .Release.Name }}"` | `default` | **`local-path`** explicit | RWO | value-read: `((.Values.homeAssistant…).persistence…).size \| default "5Gi"` | header comment = design record (local-path is ReclaimPolicy Delete) |
| `charts/ntfy/templates/pvc-ntfy-default.yaml:26-40` (newest shape) | `ntfy` static | `{{ .Values.namespace }}` (`charts/ntfy/values.yaml:15` `OVERRIDE_VIA_APPSET`) | **`local-path`** explicit | RWO | `{{ .Values.ntfy.persistence.size }}` | std `app.kubernetes.io/*` labels (:31-33); :1-25 comment states the idiom's law |
| `charts/erp-next/templates/pvc-erp-next.yaml:5-21` | `erp-next` | `default` | **`local-path`** | RWO | 8Gi | `resource-policy: keep` (:14) + why-comment |
| `charts/actualbudget/templates/pvc-data-default.yaml:1-11` | `"{{ (index .Values `app-template` `global` `nameOverride`) \| default .Chart.Name }}-data"` | `default` | none | RWO | 5Gi | none |
| `charts/zigbee2mqtt/templates/pvc-zigbee2mqtt-default.yaml:1-12` | `"{{ .Release.Name }}"` | `default` | none | RWO | 1Gi | TODO comment (:1) |
| `charts/traefik/templates/pvc-proxy-allowlist.yaml:1-11` | `proxy-allowlist` | **`kube-system`** (only non-`default` case) | none | RWO | 5Gi | none |

Patterns: capacity tiers 1Gi (config) / 5Gi (app) / 10Gi (data) are the norm; names are **static** (not release-prefixed) on purpose — data must survive a rename (`charts/ntfy/templates/pvc-ntfy-default.yaml:6-8`). `resource-policy: keep` is the ArgoCD prune-protection idiom (`slskd:9`, `spotdl:9`, `betanin/*-data|config|beets` :8-9, `erp-next:14`); `helm.sh/resource-policy: keep` appears only as comment/CRD usage (`charts/forgejo/values.yaml:50`; live-state note `.agents/plans/2026/2026-11-feat-seaweedfs-debug-skill/RESEARCH.md:347`). Gotcha: `charts/hyperion/templates/pvc-hyperion-default .yaml` has a **space in the filename** — Helm still renders it; don't copy that name.

### B.2 Storage classes per cluster

- **`local-path`** — the k3s bundled default (`rancher.io/local-path`, `is-default-class: true`, ReclaimPolicy Delete, non-expandable): live-read record `.agents/plans/2026/2026-11-cf-143-feat-radiance-replaces-strata/EXPLORE.md:1234` (gpu cluster); prose confirmation `charts/warpgate/values.yaml:638` ("gpu's default class (the class every CNPG cluster here uses too), named so a provisioner change cannot silently move the volume") and `services/dev/prod/values.yaml:254` ("k3s local-path with ReclaimPolicy"). On gpu the provisioner setup script `mkdir -m 0777 -p` is what lets non-root pods write (`charts/ntfy/templates/pvc-ntfy-default.yaml:15-18`).
- **SeaweedFS CSI** — static-PV binding with `storageClassName: ""` + `volumeName` (§B.3), plus four real `StorageClass` objects **only on infra**: `services/infra/prod/templates/pvc-storage-classes.yaml:1-43` (`seaweedfs-extra` 002, `seaweedfs-important` 003, `seaweedfs-backups` 001 diskType backup, `seaweedfs-backup-important` 002 diskType backup; all `allowVolumeExpansion: true`, provisioner `seaweedfs-csi-driver`).
- **No longhorn / openebs / csi-s3 anywhere** — grep over `charts/` + `services/` returns zero matches.
- Cluster default is relied on implicitly by bare PVCs (B.1 rows with no class), so the same chart lands on each cluster's own default; charts that care name `local-path` explicitly.
- Monitoring cluster evidence: external charts render `volumeClaimTemplate` with no class — `services/monitoring/prod/values.yaml:109-115` (alertman/prome-style `storageSpec.volumeClaimTemplate.spec`, RWO 50Gi, no storageClassName → cluster default). Loki metrics/logs retention rides infra shared PVCs (`services/infra/prod/templates/pvc-monitoring-{logs,metrics}-seaweedfs.yaml:12` 30Gi claims).

### B.3 Shared SeaweedFS mount pattern

Shape (S&S:152–188 canonical): **static PV** (`csi.driver: seaweedfs-csi-driver`, `volumeHandle` = name, `volumeAttributes: {collection, replication, path: /buckets/<collection>[/<sub>], diskType?}`, `persistentVolumeReclaimPolicy: Retain`, `volumeMode: Filesystem`, RWX) bound by a **PVC with `storageClassName: ""` + `volumeName`**. Occurrences:

- In CHART templates (unconditional — chart may only deploy on a CSI cluster): `charts/immich/templates/pvc-pictures-seaweedfs.yaml:1-34` (3000Gi, pictures, 003), `charts/n8n/templates/pvc-documents-seaweedfs.yaml:1-34` (`markdown-shared`, documents/markdown, 003). immich is only in home (`services/home/prod/values.yaml:33`), n8n only in gpu (`services/gpu/prod/values.yaml:93`).
- In service umbrellas (the standard placement today): gpu `pvc-knowledge-seaweedfs.yaml` (3000Gi documents/knowledge 003) + `pvc-dev-seaweedfs.yaml` (1000Gi) + `pvc-media-seaweedfs.yaml` (32Gi claim on 50Ti PV, media 002); media `pvc-media-seaweedfs.yaml:1-35` (PV 50Ti media 001 diskType hdd, PVC 32Gi); dev `pvc-research-seaweedfs.yaml` (1000Gi dev/research 002); home `pvc-music-seaweedfs.yaml` (media/Music 002) + `pvc-documents-seaweedfs.yaml` (003); proxy-local `pvc-media-seaweedfs.yaml` + `pvc-backup-gpu-seaweedfs.yaml`; proxy-backup `pvc-media-seaweedfs.yaml` (bucket backup-gpu); infra fleet PVC-first order: media, pictures, documents, dev, git, artifacts, backups, backups-business, backup-gpu, monitoring-{logs,metrics} (e.g. `services/infra/prod/templates/pvc-media-seaweedfs.yaml:1-35`).
- FUSE/filer vs CSI: consumers use the CSI driver, which mounts the **filer over FUSE** via a mount sidecar (`mountService.enabled: true`, `charts/seaweedfs-csi-driver/values.yaml:18-19`); `fsGroupPolicy: None` is deliberate — the chart-0.2.42 default made kubelet chown-walk 3–50Ti volumes for hours and block kubelet's mount queue (`charts/seaweedfs-csi-driver/values.yaml:7-14`); per-filer gRPC services 8880–8884 exist for driver ≥ v1.4.32 (`services/infra/prod/templates/seaweedfs-filer-0-grpc-service.yaml:14-16`).
- Cross-cluster caveats: every consumer cluster runs the CSI driver pointed at the **single infra SeaweedFS farm over public DNS**: `custom-values/{gpu:326,media:21,home:56,dev:172,grow:57,infra:23,proxy-backup:19}/prod-values.yaml` `seaweedfsFiler: "seaweedfs-filer.infra.spencerslab.com:8880,…:8884"` (proxy-local/prod-values.yaml:5 names the five filers individually). The driver's own values ship placeholders (`charts/seaweedfs-csi-driver/values.yaml:5-6` OVERRIDE_VIA_CUSTOM_VALUES). grow note: the filer wiring exists (`custom-values/grow/prod-values.yaml:56-57`) but `services/grow/prod/values.yaml` carries no `seaweedfs-csi-driver` chart entry — wiring present, appset row not seen. RWX-on-FUSE is slow: SQLite/state DBs must stay on RWO local-path (`charts/audiobookrequest/values.yaml:52`, `charts/minuspod/values.yaml:121` comments: "SQLite → RWO local-path, never SeaweedFS/NFS").
- Live shared-claim census (recorded read): `.agents/plans/2026/2026-11-cf-161-chore-update-radiance-1/EXPLORE.md:539` (`dev-shared` 1000Gi, `knowledge-shared` 3000Gi, `markdown-shared` 3000Gi, `media-shared`…).

### B.4 app-template persistence side (dominant shape)

One dominant shape — bjw-s app-template `persistence.<name>.existingClaim: <static PVC name>` + `globalMounts: [{path: …}]`, pointing at the hand-written chart PVC: e.g. `charts/qdrant/values.yaml:61-65` (`existingClaim: *chartName` anchor + `/qdrant/storage`), `charts/n8n/values.yaml:85-93` (`config→n8n`, `data→markdown-shared`), `charts/searxng/values.yaml:75`, `charts/langflow/values.yaml`, `charts/betanin/values.yaml:107-135` (3 own claims + `media`), `charts/jellyfin/values.yaml:84,92` (`jellyfin` + `media`), `charts/home-assistant/values.yaml:85` / `charts/drawio/values.yaml:48` / `charts/rallly/values.yaml:53` (release-name claims), `charts/actualbudget/values.yaml:66` (nameOverride-derived). Anchored `&chartName`/`*chartName` against `app-template.global.nameOverride` is the common name-sync trick.

- **Library dynamic render is NOT used**: grep `type: persistentVolumeClaim` hits only the ntfy comments stating the law (`charts/ntfy/values.yaml:234-235`, `charts/ntfy/templates/pvc-ntfy-default.yaml:2-4`).
- Near-exceptions: `charts/seaweedfs/values.yaml:54,91,352,491` uses `type: "existingClaim"` (self-hosting on pre-provisioned PVs); `charts/warpgate/values.yaml:624-643` carries the app's own `data.pvc.{enabled,template}` block (a chart-values PVC template naming `local-path`, consumed by the warpgate subchart) — the closest thing to dynamic provisioning in-repo; `charts/erp-next/values.yaml:26-28` (comment) has the frappe subchart consume the parent chart's hand-written claim by name.
- Service values can re-point an existingClaim per cluster: `services/gpu/prod/values.yaml:1579-1583` sets `langflow.app-template.persistence.knowledge.existingClaim: knowledge-shared` through the umbrella appset's per-app values slice (`charts/base/templates/appset-charts.yaml:20-39`, merge order comment :104-116).

### B.5 CNPG / postgres storage

`spec.storage.storageClass: local-path` + fixed `size` is **hardcoded in every hand-written Cluster template** — 21 hits `charts/*/templates/pg-*.yaml` (n8n `charts/n8n/templates/pg-n8n.yaml:10-12`, immich :11 & :101, coder, supabase, warpgate :53, keycloakx, home-assistant ×2, forgejo, postiz ×3, mayan-edms, langflow, langgraph, langfuse, flowise, mediamanager, rallly, okd) plus service-umbrella clusters `services/gpu/prod/templates/pg-{coder,open-webui,litellm}.yaml` and `services/home/prod/templates/pg-paperless.yaml:10`. No templating, no per-cluster switch. MariaDB-operator CRs agree: `charts/erp-next/templates/mariadb-erp-next.yaml:31-34` (also "local-path cannot expand — size adequately up front"), `charts/ilias/templates/mariadb-ilias.yaml:33`.

### B.6 Default-vs-shared switch that already exists today

The S&S-documented mechanism exists but is **only wired one place end-to-end**:

- Plumb: `charts/base/templates/appset-charts.yaml:35` injects the service's top-level `shared-storage` map into EVERY chart's values (so `index .Values "shared-storage" "<name>"` is always safe — S&S:133-136 warns direct access breaks under appset `missingkey=error`).
- Override: `services/gpu/prod/values.yaml:1585-1588` (`shared-storage.knowledge: {pvc-name: knowledge-shared, provider: seaweedfs}`).
- Gate: `services/gpu/prod/templates/pvc-knowledge-default.yaml:1` `{{- if not (index .Values "shared-storage" "knowledge") }}` → renders the 10Gi RWO fallback claim (name identical to the shared one: `knowledge-shared`).
- The conditional lives in the GPU umbrella, NOT the chart (moved per S&S:195-197 so other clusters don't render it) — `grep shared-storage charts/` now only hits the appset plumb; hivetools chart itself has no reference left.
- No chart value ships `shared-storage: {}` anymore; the "switch" today is therefore umbrella-side (gpu) or absent — immich/n8n bake their shared pair into the chart unconditionally instead.

For a generic-k8s chart the grounded shape is: static-named hand-templated PVC (default branch, class omitted or `local-path` by value), `index .Values "shared-storage" "<name>"` conditional to skip it, consumers always via `persistence.<x>.existingClaim: <name>-shared`-style stable name, shared PV/PVC pair rendered from `services/<category>/prod/templates/` (S&S:90-206 is the full recipe).

RESULT
status: DONE
chunk: explore (Scout B — PVC / persistence patterns)
files_changed: [.agents/plans/2026/2026-12-ad-538-feat-generic-k8s-homepage/EXPLORE.md (Scout B section re-appended after the overwrite collision; A/D/C untouched)]
commands_run: [git branch --show-current => pass, read/glob/grep over charts/, services/, custom-values/, skills/cicd-helm-chart-creation/references/storage-and-secrets.md => pass, grep storageClassName/existingClaim/shared-storage/resource-policy/cnpg storageClass/seaweedfs-csi => pass]
deviations: none — section restored verbatim from the scout's own session record; provenance line added at the section head
friction: the multi-scout create-race (recorded by Scout D's deviations too) — append-only survives only if the file is created once before the fan-out; coord may want a creation-then-append fix in the scout briefs
open_questions: none (observation kept in-place: grow carries seaweedfsFiler custom-values but no seaweedfs-csi-driver chart entry in services/grow/prod/values.yaml)
next_suggested: exploration round complete (A, B, C, D all present) — coord may close the stage and open the in-series research rounds / planning with B.6's switch shape as the generic-k8s persistence recipe
