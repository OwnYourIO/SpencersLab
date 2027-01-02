# Homepage dashboard (SpencersLab)

The Homepage deployment family (AD-538): one local wrapper chart
(`charts/homepage`) serves the hub dashboard on proxy-local and a
per-cluster `start` seat on every in-repo appset category except
proxy-remote, which runs no ESO operator. Each instance feeds
Kubernetes discovery from its own cluster; per-instance config rides
the category's custom-values `homepage:` block over chart defaults.
Read this before adding a Homepage seat, changing the population, or
wiring a widget credential.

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

`charts/homepage/Chart.yaml` declares two dependencies: app-template
at the repo-uniform pin (`5.5.2`, AD-538 owner ruling Q1) and
`generic-k8s` as a `file://../generic-k8s` sibling dep — the latter
renders the widget-keys ExternalSecret from the chart's
`generic-k8s:` subtree (see `references/generic-k8s.md`). Everything
workload-shaped lives under `app-template:`.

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
  cluster-wide, so a namespaced `Role` cannot satisfy it. The SA is
  pinned to `default`, so a seat keeps `namespace: default` unless the
  RBAC is templated first.
- **ExternalSecrets**: two homes. `templates/secret-homepage.yaml`
  hand-writes the auth trio — `HOMEPAGE_AUTH_SECRET` from the
  `homepage` item's password, `HOMEPAGE_OIDC_CLIENT_ID`/`_SECRET`
  from the `homepage-sso` item's username/password. The widget-keys
  Secret `homepage-widgets` is rendered by the generic-k8s dep from
  the `generic-k8s.eso` leg roster (§Widget keys).
- **Parent-context ConfigMaps**: `templates/configmap-homepage.yaml`
  renders the five config files from the root `homepageConfig:` block
  — plain data, no `tpl` call, so `{{HOMEPAGE_VAR_*}}` placeholders
  land in the ConfigMap verbatim; only the `__DOMAIN__` token
  interpolates (the appset-invisible `.Values.domain` problem again).
  `templates/configmap-homepage-env.yaml` renders the env facts —
  start host, OIDC issuer, allowed-hosts static half — from the
  appset helm parameters `domain`/`clusterName`/`subDomain`/
  `serviceName`, which the app-template subchart cannot see.

### Config delivery: five files, no PVC

Homepage reads separate YAML files under `/app/config`, not one
`config.yaml`. The chart renders all five in `homepage-config`:

| File | Content |
|---|---|
| `settings.yaml` | `title`, `background`, `layout:` (§Tabs) |
| `kubernetes.yaml` | `mode: cluster`, `ingress: true`, `traefik: true`, `gateway: false` |
| `services.yaml` | per-seat default cards (a compact Infra group today) |
| `bookmarks.yaml` | `[]` |
| `widgets.yaml` | the header info-widget roster (§Per-cluster seats) |

Mount them as read-only `subPath` file mounts over a writable
`emptyDir` base at `/app/config`. The emptyDir is where Homepage
skeleton-copies any missing file and writes logs; a whole-directory
read-only ConfigMap mount would break both, and a PVC is pointless —
Homepage has no database or user store to persist. Read-only
`subPath` mounts only work because every file is supplied.

The five bodies are values (`homepageConfig.{settings,kubernetes,
services,bookmarks,widgets}`), and `services`, `bookmarks`, `widgets`
and the `settings.layout` list are Helm LISTS: a custom-values
overlay REPLACES the whole list — a seat adding one card must re-list
the defaults it keeps (the hub block re-lists the search entry
verbatim). `layout` is an ordered list of single-key maps because
group order IS layout order and Helm sorts plain map keys.

### `HOMEPAGE_ALLOWED_HOSTS` and the start host

The NextAuth host guard must list every hostname the instance is
served under (plus the Service names traffic arrives through). Set it
as a container `env` entry, not via `envFrom`, because only a
container env `value:` string gets kubelet `$(VAR)` expansion at pod
start — `envFrom` values never do, and explicit env wins over
`envFrom` for the same name.

- The static half comes from the `homepage-env` ConfigMap key
  `HOMEPAGE_ALLOWED_HOSTS_BASE`: this instance's start host plus the
  release-local Service trio (`<release>:3000`,
  `<release>.<namespace>:3000`,
  `<release>.<namespace>.svc.cluster.local:3000`) templated from
  `.Release.Name` — the hub proxies to the pod through the Service
  name, so the trio must stay listed.
- The pod-IP half composes in the env entry:
  `HOMEPAGE_ALLOWED_HOSTS: "$(HOMEPAGE_ALLOWED_HOSTS_BASE),$(POD_IP):3000"`
  with `dependsOn: [POD_IP, HOMEPAGE_ALLOWED_HOSTS_BASE]`.
- Start-host law (AD-538 owner Q19): every seat serves
  `start.<base>.<domain>`, base = subDomain-if-set-else-clusterName —
  the umbrella's clusterBase formula — EXCEPT the hub, which keeps
  `start.<domain>`. The hub is NOT identifiable by an empty
  `clusterName`: the live proxy-local Application receives
  `clusterName=proxy-local` as an appset helm parameter (parameters
  outrank custom-values), so the env template keys the hub form off
  `serviceName=proxy-local`. `HOMEPAGE_EXTERNAL_URL` composes from
  the same `$start`.

### Auth baseline

The hub instance runs `userAuth` plus app OIDC (double-auth):
`HOMEPAGE_AUTH_ENABLED: "true"`, OIDC issuer and external URL from
the parent ConfigMap, client credentials from the auth
ExternalSecret. `ssoRedirectPath` does not apply — Homepage answers
unauthenticated pages with a sign-in redirect and APIs with `401`,
never the `403` the redirect middleware waits for. Neither the hub's
`keycloakopenid` plugin nor Homepage does claim-based authorization,
so an admin/user split needs a second instance and host, not a
setting on this one.

Per-cluster seats ride the same realm (`keycloak.realm`, default
`SpencersLab`) and the one `homepage` Keycloak client; the issuer
host is `keycloak.host` when the seat sets one (dev's apex publishes
no Keycloak front, so its block names the real one), else
`login.<domain>`. The client's registered redirect URIs must cover
each seat's start host — an owner leg: per-host
`https://start.<base>.<domain>/*` wildcards (AD-538 Q6, the exact hub
entry untouched).

## Discovery and the emitter

Discovery is single-cluster only: Homepage watches exactly three
resource kinds — Ingress, Traefik `IngressRoute`, and Gateway-API
`HttpRoute` — in the one cluster its ServiceAccount can reach. A
seat therefore cannot see other clusters' Ingresses; cross-cluster
cards are services.yaml entries on the hub, not discovery.

The three live umbrella emitters (proxy-local
`templates/proxy/proxy-ingress.yaml`, the gpu and grow
`generic-ingress.yaml` copies) map the `homepage*` values keys to
`gethomepage.dev/*` annotations when `dashboardProvider: homepage`,
per-key truthiness:

- Core: `homepageEnabled` (`"true"` exactly), `homepageGroup`,
  `homepageName`, `homepageDescription`, `homepageIcon`,
  `homepageWeight`, `homepageInstance`, `homepageHref`.
- Status: `homepageApp`, `homepageSiteMonitor`, `homepagePing`,
  `homepageStatusStyle`, `homepageExternal`, `homepagePodSelector`.
- Widgets: `homepageWidgetType`, `homepageWidgetUrl`,
  `homepageWidgetKey`, `homepageWidgetHeaders` (map, one annotation
  per header), and `homepageWidgetExtra` (generic scalar passthrough
  to `gethomepage.dev/widget.<key>`).

generic-k8s carries the same 19-key map as the centralized composer
`gk.homepage.annotations` (§Chart shape; the card's "one place" line)
for definition-leg authors; the umbrella copies keep their inline
blocks until a later migration (plan out-of-scope).

`keywords` is not a discovery key; do not add one. IngressRoute
discovery additionally requires `gethomepage.dev/href`.

`weight` sorts services inside a group only (ascending, then name).
There is no group weight and no group-weight annotation. The only
group-order control is `layout:` in `settings.yaml` — ordered
exact, case-sensitive group names. Unlisted groups fall after the
listed ones in first-appearance order from the Ingress list, so list
every group or accept that drift. The current default order is
Players, Apps, Budgets, Infra, Farm, Videos, Music, Downloads.

## Tabs

At v2.11.0 there is no `tabs:` config block and no per-tab icon: a
tab exists because at least one layout group carries a
`tab: <Name>` string (upstream since v0.6.30; the card's "`tabs:`
block, per-tab icon" wording has no upstream counterpart).

- Tab set = distinct `tab` values, ordered by first appearance in the
  layout block; the shipped default puts Home first, Infra second.
- A group WITHOUT `tab` (and unlisted groups) renders on EVERY tab.
- Switching is a URL hash: deep link `https://host/#<tab>`
  (lowercased, spaces→`-`); PWA shortcuts can preselect a tab.
- Hidden tabs cost nothing: inactive-tab groups are filtered
  server-side before the client mounts, so their service widgets
  make no API calls.
- Header info widgets (`widgets.yaml`) are NOT tab-scoped — the
  filter applies to service/bookmark groups only. An "Infra-only"
  kubernetes or search header widget cannot hide behind a tab;
  per-cluster technical tiles are service-card widgets instead.
- The hub split (plan ruling 8): Players, Apps, Budgets, Farm,
  Videos, Music, Downloads carry `tab: Home` (the FUN landing),
  Infra carries `tab: Infra`. Per-group style/columns still apply
  inside a tab; nothing is configured per-tab itself.

## Per-cluster seats

A seat is the trio (AD-538 C05):

1. `services/<cat>/prod/values.yaml` `charts:` —
   `homepage: {namespace: default, ServerSideApply: "false"}`, no
   `revision:`/`version:`/`repository:` (internal-chart shape; the
   child Application and release name are `<serviceName>-homepage`).
2. `services/<cat>/prod/values.yaml` `ingress.subdomains.start:` —
   `clusterBase: true`, `service: <cat>-homepage`, `port: 3000`. NO
   homepage annotation keys (the entry IS the dashboard — the
   `start` exclusion precedent), and no `serviceName:` key ⇒ no
   public host, no external-dns: a mesh-only clusterBase ingress with
   `cluster-wildcard-cert`.
3. `custom-values/<cat>/prod-values.yaml` `homepage:` block — the
   `bitwardenIds` pair plus `generic-k8s: {domain, clusterName,
   subDomain?}` mirror facts. The subchart cannot see appset
   top-level parameters (AD-538 ruling 1), so each seat restates
   its own host facts inside the subtree. Where the umbrella honors
   a top-level `subDomain` (dev, home today), the block MUST mirror
   it — the pod host guard and the rendered ingress host have to
   agree (Q19), and the redirect-URI leg is minted against the
   subDomain host (home's real host is
   `start.home-lab.<domain>`, not `start.home.<domain>`).

The seat runs chart defaults: a compact Infra group (Traefik live —
`--api.insecure` :8080 is fleet law on base-managed seats; the hub's
own Traefik exposes only web/websecure, so the hub card stays
commented) plus header widgets logo, kubernetes, search, datetime.
The kubernetes info widget sees its OWN cluster only, needs nothing
beyond the chart's ClusterRole, and `resources` is skipped
fleet-wide (container-scoped on k8s). The search widget's hub hop is
the one sanctioned public host in seat config; the gpu seat overrides
it with its in-cluster service.

Carve-outs: proxy-remote gets no seat (no ESO operator — the chart
cannot render its Secret, Q9; the law's dated comment lives in
`services/proxy-remote/prod/values.yaml`); backups/personal have no
in-repo inclusion surface (external published appsets — owner legs,
Q5). The pre-AD-538 constraint list (EXPLORE D.6) is superseded
where the chart now derives hosts and Service names from the release
instead of hub literals; the `namespace: default` pin is the surviving
one (RBAC literals).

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
and a credential the seat resolves (§Widget keys) — never a literal
key in values or annotations. Annotation values DO substitute
`{{HOMEPAGE_VAR_*}}` at v2.11.0 (`resource-helpers.js:131`): the same
env substitution applied to config files runs on annotation-derived
services, so an annotated card can carry a placeholder instead of a
secret (the pre-AD-538 claim that annotations were exempt from
substitution was wrong). The consequence is upstream's
danger note: anyone who can edit a discovered resource configures a
widget request made from the homepage pod — the discovery RBAC and
who may annotate Ingresses is the security boundary. Every public
`href` is auth-gated at the hub or by the app, so a monitor on it
measures the auth gate, not the service. Populating `widget.type`
alone renders a broken widget.

## Widget keys and the `HOMEPAGE_VAR_*` roster

Homepage has ZERO native secret references — it substitutes
`{{HOMEPAGE_VAR_*}}` / `{{HOMEPAGE_FILE_*}}` from its own process
env before parsing any config surface (v2.11.0
`src/utils/config/config.js`; names only, and `$` sequences in
values are preserved). So the GitOps-safe credential path is: ESO
renders a Secret whose DATA KEYS ARE LITERALLY the `HOMEPAGE_VAR_*`
names, the pod's existing `envFrom` makes them env vars, and
ConfigMaps and annotations carry placeholders only — plaintext-free
Git at both layers.

- The roster lives in the chart's `generic-k8s.eso` block: `legs:`
  maps each literal env name to `{itemKey, store, property}`;
  `items:` maps each itemKey to its Bitwarden UUID. Legs are
  authored ONCE in chart defaults, items POPULATED per seat — the
  card's "default definition in the chart, user variables via
  custom-values" split. One ExternalSecret per instance
  (`target: homepage-widgets`, `refreshInterval: 1h`,
  `creationPolicy: Owner`, per-entry `storeRef`), consumed via
  `envFrom` with `optional: true` so a pre-mint pod starts.
- Guard law (plan ruling 6): an item still at its
  `OVERRIDE_VIA_CUSTOM_VALUES` sentinel renders NO leg, and the card
  that would use it ships COMMENTED with an `# OWNER-MINT:` marker
  naming its owner-legs runbook row — the hub never renders an
  unfilled sentinel (v2.11.0 substitutes only names present in env,
  so an un-minted placeholder reaches the tile verbatim and the
  widget shows a visible error state). Flipping a commented card is
  uncomment-the-card plus, for cards parked under an empty flow node
  (`Players: []`), dropping the `[]` in the same edit.
- Item law (R3 §B reconciliation): Bitwarden LOGIN items, single
  secret in the PASSWORD property; paired creds use
  username/password, instance URLs ride the item's URI field via the
  property-less `bitwarden-uri` store. Reuse-vs-dedicated reads the
  concern as the CREDENTIAL VALUE's purpose, not the consumer count:
  an existing item whose read-only scope already fits a widget is
  re-wired as-is — new leg, no mint (the mailcow/mikrotik/lidarr
  free re-wires carry committed UUIDs) — while a widget needing a
  scope the existing item lacks (write-scoped or admin-equivalent
  keys) gets a dedicated `<service>-homepage` mint. Over-shared
  items are the one hard ban: no leg points at the general admin
  item (`f7b628ec…` class, runbook-recorded law).
- The env list is cached in-process: a rotated Secret value needs a
  pod restart — the reloader annotation covers env-referenced
  Secrets, which is exactly this Secret.
- Widget `url:` law (plan ruling 10): fetched SERVER-side by the pod.
  Same-cluster widgets ride in-cluster Service DNS; hub cross-cluster
  widgets ride the owning cluster's own hop name (the mesh/split-
  horizon name the hub's ExternalName fan targets — auth-transparent,
  no middlewares); the SSO-fronted public alias would 401 a
  server-side fetch, so it stays href-only, a browser click path.
- Weather pair: `openmeteo` is the keyless live card the hub block
  carries; `openweathermap` ships COMMENTED behind its
  `HOMEPAGE_VAR_OWM_KEY` leg until the key is minted. The coords rule
  covers BOTH cards (upstream `options.latitude &&
  options.longitude`): `latitude: 0.0` is falsy, so a card without
  OWNER-VALUE coordinates renders the geolocation-prompt button, not
  weather — the shipped `lat/lon` pair is an `# OWNER-VALUE:` slot,
  not decoration (geolocation also needs the HTTPS seat host).
- Calendar: each `*arr` integration references an ALREADY-ENABLED
  service widget — an integration pointing at a commented card
  produces a visible error row, so integration lines flip together
  with their cards. The WeKan feed (AD-538 Q11) is an `ical`
  integration whose URL IS the secret:
  `GET /api/boards/<boardId>/calendar.ics?authToken=<loginToken>`
  stored whole in the `wekan-homepage` item's PASSWORD →
  `{{HOMEPAGE_VAR_ICS_WEKAN}}`; homepage fetches it server-side with
  no auth header (no CalDAV, no auth-header path upstream). Each
  further owner feed adds one `items` key plus one
  `HOMEPAGE_VAR_ICS_<NAME>` leg.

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
  Service directly. Example: `start` →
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
gate. `start` has an edge entry; the pre-rename `homepage` edge entry
was an orphan with no hub backend once `start` existed and was
removed (AD-538 C03).

## Search field

The search field is an info widget in `widgets.yaml`, not a
`settings.yaml` key (there is no `search:` key there). `provider:
custom` requires a `url` ending in `?q=`; the suggestion fetch goes
through Homepage's server-side proxy, so `suggestionUrl` uses the
same host's `/autocompleter?q=`. The widget lives in
`homepageConfig.widgets` as plain data — Go template braces are
inert there — so the host carries the `__DOMAIN__` token that
`configmap-homepage.yaml` replaces with `.Values.domain`:

```yaml
- search:
    provider: custom
    url: https://search.__DOMAIN__/search?q=
    target: _self
    suggestionUrl: https://search.__DOMAIN__/autocompleter?q=
    showSearchSuggestions: true
```

The URLs go through the hub `search` host, whose entry is
`search: {target: searxng}` — the hub ExternalName hop to the
owning-cluster SearXNG, reached through the hub auth chain. Seats
without a local SearXNG keep this hop (the sanctioned exception);
the gpu seat overrides both URLs with its in-cluster service.

## Icons

A bare `*.png` icon resolves to the dashboard-icons CDN
(`cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png/<name>.png`).
Verify the slug with a `HEAD` request against that exact URL:
`200 image/png` ships, `404` does not. Use the underlying
application's slug (e.g. `jellyfin.png` for `player`), never a
guessed `<hub-key>.png`. `ResolvedIcon` has no `onError` fallback —
a bad slug renders a broken image, so omit the icon when no verified
slug exists.

The wider v2.11.0 grammar: `mdi-*` and `si-*` resolve from jsdelivr
(@mdi/svg / simple-icons) as CSS masks, so `iconStyle: theme` and
hex-suffix colors apply; `sh-*` from selfhst/icons; absolute
`http(s)://` passes through; a leading `/` is a local path under
`/app/public` (mount a ConfigMap per-file at e.g.
`/app/public/icons`, never all of `/app/public`; new files need a
pod restart). CDN icons resolve IN THE BROWSER, so mesh-only hosts
need local icons or accept breakage.

## Bitwarden sentinels

The chart owns two sentinel homes: chart-root `bitwardenIds`
(`homepage` and `homepage-sso`, the auth trio) and the nested
`generic-k8s.eso.items` roster (widget legs, §Widget keys), both read
by `index .Values "bitwardenIds"` / the eso templates. Real UUIDs
live nested under the app name in each seat's
`custom-values/<category>/prod-values.yaml`:

```yaml
homepage:
  bitwardenIds:
    homepage: <uuid>
    homepage-sso: <uuid>
  generic-k8s:
    domain: <apex>
    clusterName: <cat>
    eso:
      items:
        mailcow: <uuid>   # only resolved mints; the rest stay chart sentinels
```

The appset `valuesObject` merge feeds that nested block into the
chart root. Every `OVERRIDE_VIA_CUSTOM_VALUES` in the auth pair needs
a matching UUID in every consuming seat, or the render is not ready
(the 1:1 parity law, test-enforced). Widget items are the guarded
exception: an unfilled sentinel is the DESIGNED inert state, not a
readiness failure. `services/proxy-local/prod/values.yaml` carries no
homepage sentinels.
