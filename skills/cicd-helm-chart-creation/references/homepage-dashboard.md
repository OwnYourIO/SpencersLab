# Homepage dashboard (SpencersLab)

The proxy-local Homepage deployment: a local wrapper chart
(`charts/homepage`) fed by Kubernetes discovery from the hub's own
Ingresses, populated from `services/proxy-local/prod/values.yaml`.
Read this before adding a Homepage entry, changing the population, or
reusing the chart on another cluster.

## Why a local wrapper chart

No official Homepage chart exists. The only current third-party chart
found, M0NsTeRRR's OCI chart, is personal-use (its author removes
charts they stop using), ships `emptyDir` config with no persistence,
and exposes secrets only through `extraEnv`/`extraEnvFrom` — no
config files, auth values, or ExternalSecret. It would need hub-side
exception templates anyway.

The local chart avoids all three gaps and is reusable per cluster.
Wire it as an internal `charts:` entry — no `version`/`repository`,
`namespace: default`, `ServerSideApply: "false"` — so a
`revision: <ticket-branch>` edit applies: `appset-charts.yaml` uses
`revision` as the chart source `targetRevision` when no `version` is
present.

## Chart shape

`charts/homepage/Chart.yaml` declares one dependency, app-template
`5.0.1`; everything workload-shaped lives under `app-template:`.
`global.nameOverride: homepage` and
`global.createDefaultServiceAccount: false`.

- **Workload** (`values.yaml`): image
  `ghcr.io/gethomepage/homepage` pinned `v2.11.0` (docker-datasource
  renovate comment above the image block), container and Service port
  `3000`, `/api/healthcheck` liveness/readiness/startup probes,
  `automountServiceAccountToken: true`, non-root UID/GID `1000`,
  drop-`ALL` security context, and the
  `reloader.stakater.com/auto: "true"` annotation so a ConfigMap edit
  restarts the pod.
- **RBAC** (`templates/rbac-homepage.yaml`): hand-written
  ServiceAccount, ClusterRole, and ClusterRoleBinding, all statically
  named `homepage`. Read-only `get`/`list` only (no `watch`, no
  `services`/`configmaps`): core `namespaces`/`pods`/`nodes`,
  `ingresses` (`networking.k8s.io` + legacy `extensions`),
  `ingressroutes` (`traefik.io` + `traefik.containo.us`),
  `httproutes`/`gateways`, `metrics.k8s.io` `nodes`/`pods`, and
  `apiextensions.k8s.io` `customresourcedefinitions/status` `get` —
  the CRD probe upstream's example role omits. Discovery is
  cluster-wide, so a namespaced `Role` cannot satisfy it.
- **ExternalSecret** (`templates/secret-homepage.yaml`): `homepage`
  Secret from the `bitwarden-login` store — `HOMEPAGE_AUTH_SECRET`
  from the `homepage` item's password, and
  `HOMEPAGE_OIDC_CLIENT_ID`/`HOMEPAGE_OIDC_CLIENT_SECRET` from the
  `homepage-sso` item's username/password.
- **Parent-context ConfigMaps**: `templates/configmap-homepage.yaml`
  renders the five config files below; `templates/configmap-homepage-env.yaml`
  renders `HOMEPAGE_DOMAIN`, `HOMEPAGE_OIDC_ISSUER`, and
  `HOMEPAGE_EXTERNAL_URL` from the top-level `.Values.domain`.
  Parent templates can see that value; the app-template subchart
  cannot.

### Config delivery: five files, no PVC

Homepage reads separate YAML files under `/app/config`, not one
`config.yaml`. The chart renders all five in `homepage-config`:

| File | Content |
|---|---|
| `settings.yaml` | `title`, `background`, `layout:` (below) |
| `kubernetes.yaml` | `mode: cluster`, `ingress: true`, `traefik: true`, `gateway: false` |
| `services.yaml` | `[]` (discovery supplies the cards) |
| `bookmarks.yaml` | `[]` |
| `widgets.yaml` | the search widget (below) |

Mount them as read-only `subPath` file mounts over a writable
`emptyDir` base at `/app/config`. The emptyDir is where Homepage
skeleton-copies any missing file and writes logs; a whole-directory
read-only ConfigMap mount would break both, and a PVC is pointless —
Homepage has no database or user store to persist. Read-only
`subPath` mounts only work because every file is supplied.

### `HOMEPAGE_ALLOWED_HOSTS` and the domain

Set it as a container `env` entry, not via `envFrom`, because only a
container env entry expands `$(...)` at pod start. `DOMAIN` is read
from the `homepage-env` ConfigMap key `HOMEPAGE_DOMAIN` and `POD_IP`
from `status.podIP`; `HOMEPAGE_ALLOWED_HOSTS` then lists
`homepage.$(DOMAIN)`, `start.$(DOMAIN)`, `$(POD_IP):3000`, and the
in-cluster Service hostnames, with `dependsOn: [POD_IP, DOMAIN]`.
The sibling `envFrom` refs pull in the OIDC issuer/external URL and
the `homepage` Secret.

### Auth baseline

One instance, one dashboard, hub `userAuth` plus app OIDC
(double-auth): `HOMEPAGE_AUTH_ENABLED: "true"`, OIDC issuer and
external URL from the parent ConfigMap, client credentials from the
ExternalSecret. `ssoRedirectPath` does not apply — Homepage answers
unauthenticated pages with a sign-in redirect and APIs with `401`,
never the `403` the redirect middleware waits for. Neither the hub's
`keycloakopenid` plugin nor Homepage does claim-based authorization,
so an admin/user split needs a second instance and host, not a
setting on this one.

## Discovery and the emitter

Discovery is single-cluster only: Homepage watches exactly three
resource kinds — Ingress, Traefik `IngressRoute`, and Gateway-API
`HttpRoute` — in the one cluster its ServiceAccount can reach. A
proxy-local instance therefore cannot see gpu/grow/home Ingresses;
the hub Ingress is the only annotated emission home it can see. Other clusters
need their own Homepage instance (and their own `ClusterRole`) to see
their own Ingresses.

The emitter is `services/proxy-local/prod/templates/proxy/proxy-ingress.yaml`,
on the public Ingress only. It renders annotations only when
`proxy.dashboardProvider: homepage` and only for keys the entry
populates (truthiness gates per key). The `homepage*` values keys map
to `gethomepage.dev/*`:

- Core: `homepageEnabled` (`"true"` exactly), `homepageGroup`,
  `homepageName`, `homepageDescription`, `homepageIcon`,
  `homepageWeight`, `homepageInstance`, `homepageHref`.
- Status: `homepageApp`, `homepageSiteMonitor`, `homepagePing`,
  `homepageStatusStyle`, `homepageExternal`, `homepagePodSelector`.
- Widgets: `homepageWidgetType`, `homepageWidgetUrl`,
  `homepageWidgetKey`, `homepageWidgetHeaders` (map, one annotation
  per header), and `homepageWidgetExtra` (generic scalar passthrough
  to `gethomepage.dev/widget.<key>`).

`keywords` is not a discovery key; do not add one. IngressRoute
discovery additionally requires `gethomepage.dev/href`.

`weight` sorts services inside a group only (ascending, then name).
There is no group weight and no group-weight annotation. The only
group-order control is `layout:` in `settings.yaml` — an ordered
list of exact, case-sensitive group names. Unlisted groups fall
after the listed ones in first-appearance order from the Ingress
list, so list every group or accept that drift. The current order
is Players, Apps, Budgets, Infra, Farm, Videos, Music, Downloads.

## Status tags: `external` and `app`

Discovery always injects `app` (the annotation, or the resource name
as fallback) and `namespace`, and a card renders its pod-status tag
whenever `app && !external`. There is no href-only discovered card,
and omitting `homepageApp` does not help: the fallback selector
misses in proxy-local just the same.

So populate cross-cluster entries with `homepageExternal: "true"` and
no `homepageApp` — the status tag and its API call disappear, and
nothing else changes. Keep `homepageApp` (and no `external`) only
for the three proxy-local residents whose pods genuinely match the
selector: `torrents` → `qbittorrent`, `streams` → `pinchflat`,
`stream` → `metube`. A `NOT FOUND` on a resident is then a real
fault, not noise. `statusStyle`, `siteMonitor`, and `ping` are
additive tags, never suppression; `statusStyle: dot` only de-texts
the tag.

Populate `widget.*` and monitors only with a grounded internal URL
and credential reachable from proxy-local. An upstream widget
existing is not enough: keys live in owning-cluster `/config` PVCs
or Bitwarden items other components consume, a key in an annotation
would be plaintext in GitOps values, and `HOMEPAGE_VAR_*`
substitution does not apply to Kubernetes annotations. Every public
`href` is auth-gated at the hub or by the app, so a monitor on it
measures the auth gate, not the service. Populating `widget.type`
alone renders a broken widget.

## Hub forwarding and edge publication

Two entry shapes in `proxy.subdomains`:

- **Forwarded** — `target: <owning-cluster application host>`.
  `proxy-service.yaml` renders an ExternalName Service
  `<name>-service` → `<target>.<domain>:443` (mesh/split-horizon
  DNS to the owning cluster's traefik), and the public Ingress
  backends to `<name>-service:443`. Example: `search: {target: searxng}`.
- **Resident** — `service: <name>` plus `port:`. `proxy-service.yaml`
  renders no ExternalName for entries with a `service` key, and both
  the public Ingress and the LAN IngressRoute backend the resident
  Service directly. Example: `homepage` and `start` both use
  `service: proxy-local-homepage, port: 3000`.

The LAN `IngressRoute` (`proxy-ingress-local.yaml`) honours
`service`/`port`/`namespace`/`domain`/`clusterBase`, defaulting to
`<name>-service:443` in `default`. Plain (non-`clusterBase`) hosts
get the hub wildcard cert and an external-dns CNAME to
`proxy-remote.<domain>` automatically.

Public reachability additionally needs a `proxy-remote` edge entry
(`enabled: true` under `proxy.subdomains` in
`services/proxy-remote/prod/values.yaml`). The edge template renders
every map entry regardless of `enabled`, backends to
`proxy-service:443` (the SSH tunnel), annotates
`cert-manager.io/cluster-issuer: letsencrypt-prod`, and uses
`<name>-cert` — so ingress-shim mints the certificate on first sync.
Adding the entry publishes the host immediately; there is no staging
gate. `homepage` and `start` both have edge entries.

## Search field

The search field is an info widget in `widgets.yaml`, not a
`settings.yaml` key (there is no `search:` key there). `provider:
custom` requires a `url` ending in `?q=`; the suggestion fetch goes
through Homepage's server-side proxy, so `suggestionUrl` uses the
same host's `/autocompleter?q=`:

```yaml
- search:
    provider: custom
    url: https://search.{{ .Values.domain }}/search?q=
    target: _self
    suggestionUrl: https://search.{{ .Values.domain }}/autocompleter?q=
    showSearchSuggestions: true
```

The URLs go through the hub `search` host, whose entry is
`search: {target: searxng}` — the hub ExternalName hop to the
owning-cluster SearXNG, reached through the hub auth chain.

## Icons

A bare `*.png` icon resolves to the dashboard-icons CDN
(`cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png/<name>.png`).
Verify the slug with a `HEAD` request against that exact URL:
`200 image/png` ships, `404` does not. Use the underlying
application's slug (e.g. `jellyfin.png` for `player`), never a
guessed `<hub-key>.png`. `ResolvedIcon` has no `onError` fallback —
a bad slug renders a broken image, so omit the icon when no verified
slug exists.

## Bitwarden sentinels

The chart owns its sentinel home: `charts/homepage/values.yaml`
carries chart-root `bitwardenIds` (`homepage` and `homepage-sso`,
both `OVERRIDE_VIA_CUSTOM_VALUES`), read by the chart's own
`secret-homepage.yaml` via `index .Values "bitwardenIds" …`. The
real UUIDs live nested under the app name in
`custom-values/proxy-local/prod-values.yaml`:

```yaml
homepage:
  bitwardenIds:
    homepage: <uuid>
    homepage-sso: <uuid>
```

The appset `valuesObject` merge feeds that nested block into the
chart-root map. `services/proxy-local/prod/values.yaml` carries no
homepage sentinels. Every `OVERRIDE_VIA_CUSTOM_VALUES` in the chart
needs a matching UUID here, or the render is not ready.