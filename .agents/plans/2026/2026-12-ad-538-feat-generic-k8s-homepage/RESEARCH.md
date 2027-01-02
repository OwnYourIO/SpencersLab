# RESEARCH — AD-538 generic-k8s + homepage

Deep-research summaries, one named section per ask (the `agents` RESEARCH.md
shape). Every claim cites a source actually read. Primary source for R1: the
official Homepage v2.11.0 tag tarball
(<https://github.com/gethomepage/homepage/archive/refs/tags/v2.11.0.tar.gz>,
extracted at `/tmp/opencode/homepage-2.11.0/`), i.e. the LAB'S DEPLOYED
version, cross-checked against the GitHub releases API, the live docs site and
`global-searxng`. Paths written `docs/...` / `src/...` are inside that tree;
the same docs render at `https://gethomepage.dev/widgets/...` /
`/configs/...` for latest (v2.11.0 IS latest — see Version recency).

## R1 — homepage upstream: layout, tabs, widgets, discovery, secret handling

**TL;DR**
1. Tabs are live and mature at v2.11.0, but the shape is a per-group `tab:`
   field inside `settings.yaml layout:` — there is NO top-level `tabs:` block
   and NO per-tab icons (docs text-only; the upstream `dev` docs are identical).
   The fun-landing + Infra-tab split is buildable today.
2. Every requested widget exists at v2.11.0 with a documented config block;
   `prometheus` is a **services** widget (verified doc path + source), and
   `calendar` sources are *arr widgets + generic `.ics` (iCal) URLs — no CalDAV.
3. Homepage does NOT read Kubernetes Secrets natively: zero `keyRef` /
   `valueFrom` / `secretKeyRef` support in code or docs at v2.11.0 (and none in
   dev docs). The supported secret indirection is `{{HOMEPAGE_VAR_*}}` /
   `{{HOMEPAGE_FILE_*}}` placeholder substitution — and crucially it NOW
   applies to annotation-discovered cards too, so `gethomepage.dev/widget.key:
   "{{HOMEPAGE_VAR_SONARR_KEY}}"` is valid at the deployed version (the repo's
   `homepage-dashboard.md` reference says the opposite — stale, see
   Contradictions).
4. Discovery at v2.11.0 = Ingress + Traefik IngressRoute (both API groups) +
   Gateway API HTTPRoute, all listed CLUSTER-WIDE with no namespace-scoping
   key; the only filters are the `enabled`/`instance` annotations.
5. GitOps-safe widget creds need no chart template hack: name the ESO
   Secret keys `HOMEPAGE_VAR_<X>` and the existing `envFrom` mechanism feeds
   substitution directly; ConfigMaps/annotations stay secret-free.

### A. Layout — services/sections/groupings and tabs

**Config-file model** (`docs/configs/index.md`, `docs/configs/kubernetes.md`):
five files in `/app/config` (`settings.yaml`, `services.yaml`,
`bookmarks.yaml`, `widgets.yaml`, `kubernetes.yaml`) plus optional extras
(`docker.yaml`, `proxmox.yaml`, `custom.css`, `custom.js`). On Kubernetes,
extra files must come from a ConfigMap mounted file-by-file at
`/app/config/<file>` (`docs/configs/kubernetes.md` §Adding extra configuration
files — the proxmox.yaml worked example).

**services.yaml structure** (`docs/configs/services.md`): top-level array of
groups (`- Group A:` → array of services); NESTED groups are supported using
the same shape. Per-service keys: `href`, `icon`, `description`, `target`,
`statusStyle`, `siteMonitor` (HEAD/GET monitor of a URL), `ping` (ICMP, IPv4,
host binary), `server`+`container` (Docker), `namespace`/`app`/`podSelector`
(k8s pod status + CPU/mem stats — CPU and Memory only),
`proxmoxNode`/`proxmoxVMID`/`proxmoxType` (VM/LXC stats, needs `proxmox.yaml`),
`showStats`, and `widget:` (single) or `widgets:` (list).
**`widgets:` multiple-per-service is services.yaml-only — "not yet supported
with Kubernetes ingress annotations"** (explicit note, §Service Widgets).
`podSelector: ""` (blank) selects ALL pods in the namespace, by design (§note).
Widget sub-keys common to all: `type`, `url`, `key`, `username`/`password`,
`headers` (extra HTTP headers — dot-notation works in annotations:
`gethomepage.dev/widget.headers.X-Auth-Key`), `fields` (visibility array; a
widget without `fields` shows everything), per-widget extras (§B), and a
`highlight:` rule block (numeric/string rules tinting card value blocks;
§Block Highlighting).

**settings.yaml layout** (`docs/configs/settings.md` §Layout): map (or
legacy list — `src/utils/config/config.js:91-101` normalizes both) of exact,
case-sensitive group name → `{style: row|column(s), columns, header: false,
icon, tab, initiallyCollapsed, useEqualHeights}`. Group ORDER is controlled
only by `layout:` order; unlisted groups fall after the listed ones (first-
appearance order — same conclusion the repo reference recorded, and the
upstream caveats confirm discovered cards display above services.yaml ones,
`docs/configs/kubernetes.md` §Caveats). Global knobs relevant here:
`iconStyle`, `bookmarksStyle`/`iconsOnly`, `fullWidth`, `maxGroupColumns`
(5-8), `disableCollapse`, `groupsInitiallyCollapsed`, `useEqualHeights`,
`headerStyle` (underlined/boxed/clean/boxedWidgets), `cardStyle: hairline`,
`blockStyle: refined`, `font: plex|plexData`, `language`/locale, `target`,
`providers:` (shared API keys/creds per provider, §Providers — widgets then
take `provider:` instead of inline keys), `quicklaunch:`, `instanceName`,
`hideErrors`, `background` (URL or local path under `/app/public`, container
restart needed for new local images), `theme`, `color`, `startUrl`, PWA
(`pwa.icons`, `pwa.shortcuts`), `hideVersion`, `disableUpdateCheck`.

**TABS — status at v2.11.0 (CONFIRMED)** (`settings.md` §Tabs, verified
against `src/pages/index.jsx:239-288`, `src/components/tab.jsx`):
- Introduced upstream in v0.6.30; mature; no config besides `layout`.
- Activation: set `tab: <TabName>` (string) on at least one layout group.
- Tab set = distinct `tab` values, ordered by FIRST APPEARANCE in the layout
  block (code: `new Set(Object.keys(settings.layout).map(g => layout[g].tab)...)`).
- A group WITHOUT `tab` (and groups unknown to layout) renders on EVERY tab
  (`[activeTab, ""].includes(slugified-tab)` filter, index.jsx:258).
- Per-tab layout: all per-group layout options (style/columns/header/icon)
  still apply inside the tab; nothing is configured per-tab itself.
- Tab labels are TEXT ONLY — no icon field exists in v2.11.0's Tab component
  (tab.jsx renders `{tab}`; `tabIcon` grep over `src/` = 0 hits; the `dev`-
  branch settings doc fetched 2026-12-30 is identical, so this is not a
  newer-version-only omission).
- Switching: client-side click sets a TabContext + URL hash; deep link =
  `https://host/#<tab>` (lowercased, spaces→`-`, URI-encoded —
  `slugifyAndEncode`, tab.jsx:5-11); PWA shortcuts can preselect tabs
  (`pwa.shortcuts: [{url: "/#infra"}]`).
- Cost property (good): inactive-tab groups are filtered server-side before
  the client mounts, so hidden tabs' service widgets do NOT make API calls
  (index.jsx:258-271 + the comment at :266).
- Constraint: header info widgets (`widgets.yaml`) are NOT tab-scoped — the
  filter applies to service/bookmark groups only. An "Infra-only" kubernetes
  or resources header widget cannot be hidden behind a tab; per-cluster
  technical tiles must be service-card widgets or accept the header showing
  on all tabs.

**Empty organized layout template matching proxy-local's 8 groups** — the
D.1 baseline (Players, Apps, Budgets, Infra, Farm, Videos, Music, Downloads)
translates directly. A tabs-ready shape (Home = fun, Infra = technical):

```yaml
# settings.yaml (layout excerpt)
layout:
  Players:    { tab: Home, style: row, columns: 6 }
  Videos:     { tab: Home, style: row, columns: 4 }
  Music:      { tab: Home }
  Apps:       { tab: Home }
  Budgets:    { tab: Home }
  Farm:       { tab: Home }
  Downloads:  { tab: Home, style: row, columns: 4 }
  Infra:      { tab: Infra, columns: 4 }
  # untabbed / unlisted groups render on every tab
```

`services.yaml: []` + `bookmarks.yaml: []` stay valid — every group materializes
from discovery annotations (`gethomepage.dev/group`), and the layout block
pre-declares ordering + tab membership for groups that are still empty
(Sorting + Tabs sections above). The gpu cluster's already-populated
`AI Tools` / `Development` groups (Scout A/D) are a live example of unlisted
groups appending after the listed ones.

### B. Widgets (v2.11.0, one row per requested widget)

Doc URLs follow the card's own pattern
(`https://gethomepage.dev/widgets/services/<name>/`,
`.../widgets/info/<name>/`) — all 24 service-widget pages + 6 info pages +
calendar exist at v2.11.0 (verified by file list). Auth transport columns are
verified in `src/utils/proxy/handlers/{generic,credentialed}.js` + each
`src/widgets/<name>/widget.js`, not guessed.

**Prometheus placement check: `prometheus` is a SERVICES widget** — its doc
lives at `docs/widgets/services/prometheus.md` (site path
`/widgets/services/prometheus/`), source `src/widgets/prometheus/`. It is NOT
an info widget. (Separate: `prometheusmetric` service widget for custom
queries.)

Service widgets (all attach via `widget:` on a service card — inline
services.yaml or per-annotation `gethomepage.dev/widget.*`):

| widget | required | optional | credential transport (source-verified) | endpoint shape | extra deps |
|---|---|---|---|---|---|
| paperlessngx | `url` | `key` (token) **or** `username`+`password` (token wins if both) | `Authorization: Token <key>` else Basic (credentialed.js:127-133) | `{url}/api/...` | fields `total`,`inbox` |
| prometheus | `url` | — | none documented; generic handler ⇒ `username`+`password` Basic works | `{url}/api/v1/targets?state=active` (widget.js) | fields `targets_up/down/total`; Prometheus must expose `/api/v1` (no path-prefix support documented) |
| proxmox | `url`,`username`,`password` | `node` (else cluster-average; widget shows first-node CPU/mem by default) | `Authorization: PVEAPIToken=<username>=<password>`; `username` format `user@realm!tokenid` (credentialed.js:76-77 + doc) | `{url}/2/json/...`, typically `https://pve:8006` | fields `vms`,`lxc`,`resources.cpu`,`resources.mem`; VM/LXC **stats** integration is separate — needs `proxmox.yaml` (see A) + PVEAuditor-role token |
| proxmoxbackupserver | `url`,`username`,`password` | `datastore` (else combined all) | `Authorization: PBSAPIToken=<username>:<password>` (credentialed.js:89-91) | `{url}/api/v1/...` (typically `:8007`) | **Audit role required on both user and token** (doc); fields `datastore_usage`,`failed_tasks_24h`,`cpu_usage`,`memory_usage` |
| qbittorrent | `url` | `username`+`password` **or** `key` (WebUI API key, qBittorrent **≥ v5.2.0**); `enableLeechProgress`, `enableLeechSize` | custom handler (session login / API-key header) | `{url}/api/v2/...` | fields `leech,download,seed,upload,complete` (max 4) |
| radarr | `url`,`key` | `enableQueue` | `?apikey=<key>` query param (api template, same as sonarr) | `{url}/api/v3/...` | fields `wanted,missing,queued,movies` |
| sonarr | `url`,`key` | `enableQueue` | `?apikey=<key>` query (`{url}/api/v3/{endpoint}?apikey={key}`, widget.js) | `{url}/api/v3/...` | fields `wanted,queued,series` |
| slskd | `url`,`key` | — | default fallback `X-API-Key` header (credentialed else-branch) | `{url}[:5030]/api/v1/...` | key must be created in slskd.yml `web.authentication.api_keys` with `role: readonly` (+optional cidr); fields max 4 |
| traefik | `url` | `username`+`password` | Basic via generic handler | `{url}/api/overview` (widget.js) | dashboard API must be enabled; fields `routers,services,middleware` |
| yourspotify | `url`,`key` | `interval` (`day/week/month/year/all`, default week); **linuxserver image needs `url` + `/api/` suffix** | default `X-API-Key` fallback | `{url}/api/stats/overview` | key = "Public token" from Your-Spotify settings; fields `songs,time,artists` |
| esphome | `url` | `username`+`password` (if dashboard auth) or `key` | Basic if user/pass, else `Cookie: authenticated=<key>` (credentialed.js:121-126) | ESPHome dashboard API | fields max 4 of `total,online,offline,offline_alt,unknown` |
| grafana | `url`,`username`,`password` | `version: 2` (Grafana **> v10.4**), `alerts: alertmanager\|grafana` | Basic (generic handler; **no API-key auth**) | `{url}/api/admin/stats`, `/api/dashboards`, alertmanager API | field set: `dashboards,datasources,totalalerts,alertstriggered`; admin/stats normally needs org-admin viewer — verify token story (§open questions) |
| healthchecks | `url`,`key` (read-only API key) | `uuid` (single check) — omit for totals | default `X-API-Key` fallback | `{url}/api/v3/checks` or `/api/v3/{uuid}` | fields `status,last_ping` (uuid) / `up,down` (totals) |
| karakeep | `url`,`key` | — | `Authorization: Bearer <key>` (named list, credentialed.js:52-70) | `{url}/api/v1/users/me/stats` | formerly Hoarder (hoarder also in the Bearer list); fields max 4 |
| homeassistant | `url`,`key` (long-lived access token) | `custom:` up to 4 state/template queries (ignored when `fields` set); labels can reference `{attributes.*}` | Bearer (custom proxy) | `/api/states/...`, `/api/template` | fields `people_home,lights_on,switches_on` |
| immich | `url`,`key` | `version: 2` (immich ≥ v1.118) | default `X-API-Key` fallback | `{url}/api/server/{info/statistics,version,stats}` | key must carry `server.statistics` permission (doc); fields `users,photos,videos,storage` |
| jellyfin | `url`,`key` | `version: 2` (Jellyfin ≥ 10.12), `enableBlocks`, `enableNowPlaying` (default true), `enableUser`, `enableMediaControl`, `showEpisodeNumber`, `expandOneStreamToTwoRows` | `?api_key=<key>` query (v1) / custom handler v2 | `{url}/emby/...` v1; v2 direct | fields `movies,series,episodes,songs,albums` |
| mailcow | `url`,`key` | — | default `X-API-Key` fallback | `{url}/api/v1/get/...` (widget.js) | fields `domains,mailboxes,mails,storage` |
| mikrotik | `url`,`username`,`password` | — | Basic | RouterOS REST API | **HTTPS effectively required** per Mikrotik's REST docs (cited by widget doc); fields `uptime,cpuLoad,memoryUsed,numberOfLeases` |
| ntfy | `url`,`topic` | `key` (access token `tk_...`) or `username`+`password` | Bearer if key, else Basic (ntfy branch, credentialed.js:79-84) | `{url}/{topic}/json` latest-message poll | fields `title,message,priority,lastReceived,tags` (max 4 shown); works with ntfy.sh too |
| opnsense | `url`,`username`(=API key),`password`(=API secret) | `wan` (interface name, default `wan`) | Basic | OPNsense API | user privileges must be scoped: "Diagnostics: System Activity" + "Status: Traffic Graph/Reporting: Traffic" (doc recipe); fields `cpu,memory,wanUpload,wanDownload` |
| argocd | `url`,`key` | — | `Authorization: Bearer <key>` (named list) | ArgoCD API | key = local-account token; doc gives Helm values recipe (`configs.cm: accounts.readonly: apiKey`, `rbac policy.csv g, readonly, role:readonly`); fields max 4 |
| audiobookshelf | `url`,`key` | — | custom handler (Bearer token) | `{url}/api/...` (widget.js) | token from ABS user page (admin); fields `podcasts,podcastsDuration,books,booksDuration` |
| calendar | (no creds of its own) | `view: monthly\|agenda`, `maxEvents` (10), `showTime`, `firstDayInWeek` (monday), `timezone`, `previousDays` (agenda) | n/a | n/a | see calendar note below |

**Calendar sources** (`docs/widgets/services/calendar.md` +
`src/widgets/calendar/integrations/`): exactly five integration components —
`ical`, `sonarr`, `radarr`, `lidarr`, `readarr`. The *arr rows reference
already-enabled widgets by `service_group` + `service_name` (the calendar
piggybacks their credentials, with `params.unmonitored` and `baseUrl` links).
`ical` = any **`.ics` URL fetched server-side** (name required; `params.
showName`; color; an Outlook-specific User-Agent workaround in `proxy.js`);
there is **no CalDAV** support — authenticated feeds must carry the token in
the URL. So HA/Nextcloud calendars reach homepage only via their public/
tokenized ICS export URLs.

Info widgets (defined in `widgets.yaml`, rendered in the header; array order
= display order, weather/search/datetime right-aligned — `docs/configs/
info-widgets.md`):

| widget | keys (required/optional) | secrets | dependencies |
|---|---|---|---|
| datetime | `text_size` (4xl..xs), `format:` (passed straight to Intl.DateTimeFormat), `locale` (else settings `language`) | none | none |
| kubernetes | `cluster: {show, cpu, memory, showLabel, label}`, `nodes: {show, cpu, memory, showLabel}` | none | k8s connectivity (`kubernetes.yaml`) + **metrics-server**; API path `/api/widgets/kubernetes` = core `listNode()` + metrics `getNodeMetrics()` (source read) |
| logo | `icon` (same grammar as service icons, optional), `href`+`target` make it a link | none | none |
| openweathermap | `latitude`+`longitude` (optional — falls back to browser geolocation, needs HTTPS), `units metric\|imperial`, `label`, `cache` (min), `format`; either `apiKey` **or** `provider:` pointing at settings `providers.openweathermap` | `apiKey` inline or via `providers:` (still in a configmap unless `HOMEPAGE_VAR`) | **One Call 3.0 API key required** (free tier signup); (keyless alternative upstream: `openmeteo` info widget exists at v2.11.0 — adjacent) |
| search | `provider` (google/duckduckgo/bing/baidu/brave/custom — or an ARRAY for a dropdown, custom excluded), `url` (custom only, must end `?q=`), `suggestionUrl` (custom suggestions), `showSearchSuggestions`, `focus`, `target` | none | suggestions fetched server-side; response must be `[query,[suggestions…]]` (doc shape) |
| resources | `cpu`, `memory`, `disk` (path or array — each disk MUST be volume-mounted into the container), `cputemp` (+`tempmin/tempmax/units`), `uptime`, `network` (true→default iface, or name; Docker needs host `/sys:/sys:ro`), `refresh` ms, `diskUnits`, `expanded`, `label` (grouping) | none | **systeminformation inside the homepage container** — "the cpu and memory resource information are the container's usage" (doc). On Kubernetes that is the homepage POD, not the node. The k8s.md example's `backend: resources` key is not handled anywhere in v2.11.0 source (grep 0 hits) — ignore it. For node/host truth on k8s: use the `kubernetes` info widget (or a `glances` agent + glances widget). |

### C. Discovery at v2.11.0

`kubernetes.yaml` keys (source `src/utils/config/kubernetes.js` + listers):
`mode: disabled|default|cluster`, `ingress: true|false` (default ON),
`traefik: <bool>`, `gateway: <bool>`. All three resource families supported:

- **Ingress** — `networking.k8s.io/v1` via `listIngressForAllNamespaces()`
  (`ingress-list.js`). No namespace-scoping option exists anywhere in the
  discovery path — filtering is only via annotations.
- **Traefik IngressRoute** — gated `traefik: true`; lists BOTH
  `traefik.io/v1alpha1` and legacy `traefik.containo.us/v1alpha1` after a CRD
  existence probe (`traefik-list.js`, uses the `customresourcedefinitions/
  status` get the lab RBAC already grants — that probe is also why an absent
  permission logs 403 advice, `kubernetes.js:49-57`). **`gethomepage.dev/href`
  is REQUIRED on IngressRoutes**, else the route is ignored (doc §Traefik +
  repo law). Matches the hub's live shape.
- **Gateway API HTTPRoute** — gated `gateway: true`; cluster-wide
  `httproutes` list at `gateway.networking.k8s.io/v1` (`httproute-list.js`);
  annotations identical to the Ingress example; href auto-derives from the
  route hostnames + parent Gateway listener protocol (`resource-helpers.js`
  getSchemaFromGateway reads the parent `Gateway` object — hence the role's
  `gateways` get/list). Nothing in-repo declares HTTPRoutes yet (Scout A),
  but the chart's `gateway: false` switch can flip with zero RBAC change.

**Annotation → card-field map** (verbatim from
`src/utils/kubernetes/resource-helpers.js:90-128`, confirms the repo emitter's
key set is complete): `enabled` (must be `"true"`), `instance` (+
`instance.<name>: ""` multi-instance variant — card shows only on named
instances; no instance = all), `app` (fallback = resource name → pod label
`app.kubernetes.io/name`), `name` (fallback = resource name), `group`
(fallback `"Kubernetes"`), `weight` (string; within-group sort, then name),
`icon`, `description`, `href` (fallback derived from the resource spec),
`external` (→ no pod-status tag; the hub's cross-cluster law),
`pod-selector` ("" = all pods in ns), `ping`, `siteMonitor`, `statusStyle`,
and **any `gethomepage.dev/widget.<path>` set via shvl dot-paths** — so
`widget.type`, `widget.url`, `widget.key`, `widget.headers.X-Auth-Key`,
`widget.enableQueue` etc. all work from annotations. Namespace + `app` are
auto-inferred; no need to annotate them.

**`widget.key` secret support — PRECISE ANSWER**: v2.11.0 has **no native
Secret/ConfigMap reference of any kind** (grep `keyRef`, `secretKeyRef`,
`configMapKeyRef`, `secretRef`, `valueFrom` over `docs/` + `src/`: the only
`valueFrom` hit is the standard Kubernetes `fieldRef` in the k8s.md deployment
example; there is no `keyRef` word anywhere). BUT the whole constructed
annotation-service object passes through `substituteEnvironmentVars`
(`resource-helpers.js:131`), so **`{{HOMEPAGE_VAR_*}}` /
`{{HOMEPAGE_FILE_*}}` placeholders inside annotation VALUES are substituted
server-side** at the deployed version. Upstream even flags the consequence
(danger note, `docs/configs/kubernetes.md:84-86`: anyone who can edit
discovered resources should be trusted to configure homepage, "including
widget request destinations and substitution of HOMEPAGE_VAR_* /
HOMEPAGE_FILE_* values"). ⇒ ExternalSecret design decision is settled: ESO
renders a normal Secret; the chart injects it as pod env (or mounted files);
annotations/configmaps carry placeholders only. No template-engine injection
into the configmap render is needed; no inline plaintext is needed.

### D. Secrets / env interpolation

Mechanism (`src/utils/config/config.js:53-81`, docs
`installation/docker.md` §Using Environment Secrets):
- Only env names starting `HOMEPAGE_VAR_` / `HOMEPAGE_FILE_` participate
  (filter uses `includes`, so any name containing the prefix qualifies).
- Substitution is a raw-text replace of `{{NAME}}` BEFORE YAML parsing; file
  prefix = env value is a path, contents get inlined. Literal `$`/secret
  values are preserved (v2.6.0 "preserve dollar sequences" fix + round-trip
  tests in `config.test.js`).
- Applied to EVERY config surface: settings/services/widgets/bookmarks/
  kubernetes/docker/proxmox files, docker labels (`service-helpers.js:150`)
  and k8s annotations (C above).
- Env list is cached in-process (memory-cache) → changed Secret values need a
  pod restart; the chart's `reloader.stakater.com/auto: "true"` + fleet
  reloader covers exactly this (Secret-via-envFrom changes restart the pod —
  Stakater watches env-referenced Secrets too).
- `${SOMEVAR}` in docs examples (e.g. `key: ${SONARR_API_KEY}` in
  services.md) is compose/shell-level interpolation for Docker users, NOT a
  homepage runtime feature — do not put bare `${...}` in ConfigMaps.

GitOps-safe pattern for this repo (composes Scout C's findings with the above):
1. ESO ExternalSecret → Secret whose DATA KEYS ARE LITERALLY NAMED
   `HOMEPAGE_VAR_SONARR_KEY`, `HOMEPAGE_VAR_QBIT_KEY`, … (shape-A ES per C.1;
   one ES per service, or one widget-keys ES with a leg loop like
   warpgate's `$legs` — the generic-k8s `eso_provider` leg list from C.5
   covers it).
2. The pod already does `envFrom: secretRef: homepage`
   (`charts/homepage/values.yaml:64-68`) — envFrom keys pass through verbatim,
   so **prefixed Secret keys land as substitutable env vars with zero extra
   chart env entries**. (Alternative for non-prefixed existing items:
   per-key `env.<NAME>.valueFrom.secretKeyRef` in app-template, or
   `HOMEPAGE_FILE_*` pointing at a mounted Secret file.)
3. ConfigMap YAML + Ingress annotations reference `{{HOMEPAGE_VAR_SONARR_KEY}}`
   — plaintext-free Git at both layers.
The chart's auth trio (`HOMEPAGE_AUTH_SECRET`, OIDC client id/secret) keeps
riding its existing Secret; auth env var roster + OIDC callback path
`/api/auth/callback/homepage-oidc` are documented at
`installation/index.md` §Security & Authentication (per-cluster-host Keycloak
redirect URI must use that path — feeds D.6 constraint 4).
`HOMEPAGE_ALLOWED_HOSTS` law unchanged (v1.0+; localhost:3000 implicit;
NextAuth routes exempt; `*` disables, discouraged).

### E. Icons / misc

Icon grammar (`src/components/resolvedicon.jsx`, v2.11.0 — richer than the
repo reference recorded): absolute `http(s)://…` passthrough; leading `/` =
local path under `/app/public` (k8s: mount a ConfigMap at e.g.
`/app/public/icons` and use `/icons/myicon.png`; never bind all of
`/app/public` — doc warning; restart on new files); `mdi-*` →
jsdelivr `@mdi/svg` and `si-*` → jsdelivr `simple-icons` rendered as CSS
MASKS (so `iconStyle: theme`/gradient/hex-suffix color `mdi-XX-#rrggbb`
apply); `sh-*` → jsdelivr `selfhst/icons` (png default, `.svg`/`.webp`
suffix-selectable); any bare name with `.png`/`.webp`/`.svg` → homarr-labs
`dashboard-icons` at that extension; no extension → `.png`. All prefixed/CDN
icons resolve IN THE BROWSER from jsdelivr — offline/mesh hosts need local
icons or accept breakage. v2.9.1 changelog notes the separate `dashicons`
set was removed upstream with a selfh.st fallback — pin discipline: HEAD-
verify slugs against the exact CDN URL (repo law stays correct, extension
choice now included). Category icons in `layout:` use the same grammar.

### Version recency (what is NOT newer-version-only)

GitHub releases API read 2026-12-30: **v2.11.0 (2026-12-22) is the latest
release**; every fact above therefore holds at the lab's pin. The `dev`
branch's settings/kubernetes docs fetched today are identical on tabs,
discovery and env-substitution — so there is no newer-version-only feature
being withheld by the pin, and nothing here is newer-version-only. Notable
recent history for context: v2.3.0 added OIDC auto-login (the chart already
sets `HOMEPAGE_OIDC_AUTO_LOGIN`), v2.6.0 fixed `$` preservation in var
secrets, v2.7.0 fixed prometheusmetric rendering.

### Contradictions and how to weigh them

1. **Repo reference vs v2.11.0 source (decisive):**
   `skills/cicd-helm-chart-creation/references/homepage-dashboard.md`
   (§Populate) states "`HOMEPAGE_VAR_*` substitution does not apply to
   Kubernetes annotations" and warns a key in an annotation "would be
   plaintext". At v2.11.0 the substitution IS applied to annotation-derived
   services (`resource-helpers.js:131` + the kubernetes.md danger note).
   Weigh the upstream code/docs; the reference line must be corrected (plan
   fold-in alongside its known `homepage.$(DOMAIN)` staleness). The
   "plaintext in GitOps values" caution remains true for LITERAL keys —
   that's what the placeholder path fixes.
2. **Card wording vs upstream shape:** the ask says tabs = "`tabs:` block,
   per-tab icon/layout" — upstream has neither a `tabs:` block nor tab icons;
   it's the per-group `tab:` string. The intended UX (fun landing + Infra
   tab) is achievable; icon-per-tab is not (text labels only).
3. **k8s.md example `backend: resources`** in widgets.yaml — unhandled key in
   v2.11.0 code; treat as doc noise, don't copy it into the chart template.
4. Multiple widgets per service: services.yaml yes / annotations no
   (explicit doc note) — no upstream conflict, but it silently splits
   feature parity between the two authoring paths; plan should say which
   surface carries multi-widget cards.

### Implications for the plan

1. The chart's five-file ConfigMap must become values-driven AND gain a
   widget-keys env channel: ESO Secret keys named `HOMEPAGE_VAR_*` + the
   existing `envFrom` = complete, template-free secret plumbing; annotations
   may now carry placeholders (so the three ingress emitters'
   `homepageWidgetKey` values can be placeholders repo-wide, retiring the
   inline-secret smell Scout C flagged).
2. Tabs are safe to design on now: 8-group empty layout with `tab: Home` /
   `tab: Infra`, deep-linkable `#infra`, hidden-tab widgets don't fetch;
   header info widgets are tab-global — Infra stats go in the header anyway
   (or as card widgets), not as a pretend tab-scoped block.
3. Per-cluster instances: kubernetes info widget needs nothing beyond the
   chart's current ClusterRole (verified against the API routes' exact calls);
   skip the resources widget on k8s (container-scoped); proxmox/pbs/grafana/
   opnsense/mikrotik widgets imply owner-minted creds and two auth-hostile
   cases (Grafana admin/stats under OIDC-only auth; qBittorrent ≥5.2 for API
   key) — the secrets-list deliverable the card asks for can be built from
   §B's credential-transport column.

### Open questions (genuinely ambiguous upstream)

- Grafana widget uses Basic auth on `/api/admin/stats` — whether a Grafana
  configured for Keycloak-only login (the lab's `graphs` hub entry pattern
  P2/P5) still accepts basic creds is Grafana-side config (users can keep a
  password; disable-form-password setting), not answerable from homepage
  docs. Needs a live probe when the grafana widget is wired.
- `providers:` indirection (shared keys in settings.yaml) is documented only
  for a handful of widgets (openweathermap/finnhub/longhorn examples); the
  credentialed handler special-cases only `stocks`/`longhorn`-style lookups —
  so providers ≠ a general secret store. Fine to skip; noted for completeness.
- Calendar `ical` fetch sends no auth headers (plain URL fetch;
  `widgets/calendar/proxy.js`); tokenized URLs are the only authenticated
  feed path — whether the lab's calendar sources (HA? Nextcloud?) expose
  token-bearing ICS URLs is a repo-side owner question.
- No upstream mechanism to ORDER tabs independently of layout-block first
  appearance beyond literally ordering the layout map — trivial, but means
  the template must interleave groups to get the tab bar order (Home, Infra)
  right; acceptable.

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-ad-538-feat-generic-k8s-homepage/RESEARCH.md]
commands_run: [git branch --show-current => pass (ad-538-… worktree, not main), curl GitHub v2.11.0 tarball => pass, tar -xzf extract => pass, find docs tree census (all 24+6+calendar widget pages present) => pass, greps docs/src (keyRef|valueFrom|HOMEPAGE_VAR|HOMEPAGE_FILE|secretKeyRef|gethomepage.dev/|tabIcon|backend.*resources|substituteEnvironmentVars) => pass, reads settings/services/kubernetes/docker/installation/proxmox/info-widget widget docs + resource-helpers/config/tab/index.jsx/credentialed/generic handlers/resolvedicon/k8s api routes => pass, webfetch GitHub releases API => pass (v2.11.0 latest, 2026-12-22), webfetch dev-branch settings doc => pass (identical tabs text), global-searxng searches => pass (corroboration only; no conflicting claims)]
deviations: The ask said "web research via global-searxng against gethomepage.dev docs + the dashed/homepage GitHub repo"; I grounded primarily on the official gethomepage/homepage v2.11.0 TAG tarball (exact deployed version, including implementation source — stronger than the site docs, which track latest) and cross-checked with searxng + the live/dev docs + releases API. The docs repo is `gethomepage/homepage` (dashed is the maintainer's fork namespace the reference docs point at; upstream is authoritative).
friction: none material — tarball/network worked from the Coder workspace; shell compound-command limits avoided via simple single commands.
open_questions: (for coord/plan) (1) Grafana widget Basic-auth vs the lab's OIDC-fronted Grafana — needs a live probe or owner ruling at wire time; (2) calendar iCal sources must be tokenized public .ics URLs (no CalDAV/auth-header path upstream) — which feeds the owner wants needs an owner answer; (3) the repo reference homepage-dashboard.md now has TWO stale lines (allowed-hosts list, annotation substitution claim) — recommend folding both corrections into a cleanup chunk; (4) plan must decide whether multi-widget services (services.yaml-only feature) are in scope, since annotation cards are single-widget.
next_suggested: plan consumes R1 with Scout C's ESO idiom: mint the widget-keys Secret leg list with literal HOMEPAGE_VAR_* key names, the tabs-enabled 8-group layout template, and the fun/Infra split table from §A/§B; then the card's directive-3 research round (bjw-s app-template capability) can proceed.

## R2 — SSO/redirect patterns: consolidation for generic-k8s

Grounded 2026-12-30 on branch `ad-538-feat-generic-k8s-homepage` (verified with
`git branch --show-current`). Ask: verify and deepen Scout A's six SSO/redirect
patterns (EXPLORE §A.3) into the FACTS a planner needs to spec the gateway
object's sso/redirect surface — per-pattern mechanics, the per-cluster
`start.<CLUSTER>.<DOMAIN>` requirements, proxy-remote compatibility, upstream
corroboration (plugin vs forwardAuth, Keycloak wildcards, cookie scope), and a
per-role decision table. Scout A's enumeration is CONFIRMED at source level;
this section adds the owner-vs-chart ownership split, the per-role templatability,
and the Keycloak-side provisioning facts. Sources: direct file reads (cited
`path:line`), the AD-521 ticket RESEARCH (source-level read of the pinned
`keycloakopenid` v0.1.40, cited "[AD-521 §n]"), and web sources (§D).

**TL;DR**
1. Every IdP-facing Traefik middleware exists ONLY in the hub (`charts/traefik`
   → proxy-local kube-system; the six plugins, the OIDC middleware, the crowdsec
   bouncer, the MQTT-fed `@file` allowlist); per-cluster k3s Traefiks carry
   **zero** Middleware CRs and zero plugins (AD-252 measured; re-verified:
   middleware values-usage is proxy-local/proxy-remote only), and the edge
   `charts/traefik-zerotrust` declares only `geoblock` + `rewritebody`.
2. So per-cluster `start.<cluster>.<domain>` instances authenticate by the app
   alone (homepage's own OIDC = P5) — this works standalone; the hub stack is
   not reachable there without a NEW per-cluster plugin deployment (owner call).
3. Keycloak has no host-wildcard redirect URIs (still open upstream, Nov 2026):
   each `start.<cluster>` host needs its own redirect-URI entry on the
   `homepage` client (path wildcards `https://host/*` are allowed; host
   wildcards are not) — a finite, enumerable list (~11 hosts), owner-provisioned
   via the sanctioned `kcadm`-script/console shape (`scripts/warpgate-keycloak/`).
4. The realm answer is already settled repo-wide: ONE realm `SpencersLab` fronts
   everything (even dev's scifi.farm hosts were rewired to it); no realm import
   exists as code — realm/clients are operator-managed live state.
5. For proxy-remote the accepted posture is exactly today's: geoblock+https at
   the edge, identity decisions on the hub hop; no auth pattern from P1–P5 is
   even expressible at the edge (no plugins, no ESO, no CRs).

### 0. Where the auth machinery lives (ownership map, verified)

| Piece | Lives in | Deployed on | Evidence |
|---|---|---|---|
| Hub Traefik + 6 plugins (`keycloakopenid` v0.1.40, `crowdsec` bouncer v1.3.5, `traefik-plugin-redirect-on-status` v1.0.1, `geoblock` v0.3.9, `rewrite-password-with-char-req` v0.3.1, `theme-park` v1.4.2) | `charts/traefik` (upstream chart 42.4.3 lock) | **proxy-local only**, `kube-system` | `charts/traefik/values.yaml:97-116`; seat `services/proxy-local/prod/values.yaml:49-54`; grep `^  traefik:` over `services/*/prod/values.yaml` → only that file |
| Edge Traefik + 2 plugins (`geoblock`, `rewritebody`) | `charts/traefik-zerotrust` | **proxy-remote only**, `kube-system` | `charts/traefik-zerotrust/values.yaml:42-49`; seat `services/proxy-remote/prod/values.yaml:5-9` |
| Per-cluster Traefik | k3s-bundled, configured by `charts/base/templates/traefik-config.yaml` (v3.7, Gateway provider for TCPRoute only) | every cluster | EXPLORE §A.1-C; AD-252 C26 record: "no `kind: Middleware` … measured zero hits" on gpu; `grep middlewares: services/*/prod/values.yaml` → hits ONLY in proxy-local + proxy-remote |
| Keycloak 26.8.4 | `charts/keycloakx` | **infra only** (`default` ns) | `services/infra/prod/values.yaml:56-60`; product-only chart (no realm import — see §B.2) |
| MQTT broker for the Keycloak→Traefik event | Home Assistant cluster (`mqtt.spencerslab.com:1883`) | home (consumer) | `charts/keycloakx/values.yaml:27-29` comment |
| ESO + Bitwarden stores | `charts/external-secrets-bitwarden` | all clusters **except proxy-remote** | EXPLORE D.2 (`services/proxy-remote/prod/values.yaml:10-13` law) |

`theme-park` is declared but referenced by no Middleware anywhere repo-wide
(grep `theme-park|themepark` → plugin declaration + nothing else) — don't
template against it (vestigial or parked).

### A. Per-pattern mechanics and the generic-k8s surface

What every pattern needs from a SERVICE chart today: **nothing** — all gateway
objects are rendered by the umbrella (`services/<cat>/prod/templates/`), and
service charts carry only the rare chart-local Ingress precedents (hivetools,
gpt-researcher, seaweedfs volumes, blackbox-exporter). The card's
generic-k8s gateway object flips this: the chart carries the per-service
DEFINITION, the umbrella (or base) renders it. Per pattern:

**P1 — hub Keycloak plugin auth (the DEFAULT hub posture).**
- Owner files: Middleware CR `kube-system/oidc-keycloak` from
  `charts/traefik/templates/middleware-oidc-keycloak.yaml:1-17` (plugin
  `keycloakopenid`; `ClientIDFile`/`ClientSecretFile` under
  `/run/secrets/oidc`; `KeycloakRealm` from `keycloak.realm` values →
  `custom-values/proxy-local/prod-values.yaml:30-31` = `SpencersLab`;
  `KeycloakURL: https://login.<domain>`; `Scope: openid`;
  `TokenCookieName: AUTH_TOKEN`; `UseAuthHeader: "false"`). Same file renders
  the `login-cors` headers middleware (19-38). Credentials: ExternalSecret
  `traefik-sso` (`secret-traefik-sso.yaml:15-37`, login item
  `traefik-sso-secret`, `username→client-id`, `password→client-secret`)
  mounted by `charts/traefik/values.yaml:203-209`.
- Selection is a LADDER in the hub templates — `proxy-ingress.yaml:24-41`:
  manual `middlewares:` string wins; else `ssoRedirectPath` renders the P2
  chain; **else default = `entrypoint + userAuth`** (crowdsec+oidc-keycloak).
  So P1 is what every hub entry gets when it sets neither key — including the
  hub dashboard `start` (`services/proxy-local/prod/values.yaml:600-602`, no
  auth keys — EXPLORE A.3). LAN mirror ladder identical plus the
  `ingressRoute.middlewares` override (`proxy-ingress-local.yaml:52-64`).
- Keycloak client: `traefik` (from the redirect literals
  `values.yaml:96` and `:617`); its registered redirect URIs must cover every
  host P1 fronts — AD-521 C03 states the owner leg "verify the live `traefik`
  client's redirect-URI set allows `homepage.<domain>`/`start.<domain>`".
- Capability envelope at the pin [AD-521 §2, source-level on
  `jmcarbo/keycloakopenid` v0.1.40 `config_parser.go`/handlers]: gate =
  "any active token" (introspection); **no group/role/claim checking**;
  cookies host-only (no `Domain` attr, `SameSite=Lax`, `Path:/`) → each host
  re-runs the flow silently inside a live Keycloak SSO session [AD-521 §3];
  `ClientIDFile`/`ClientSecretFile` read once at construction → rotation
  needs a Traefik restart.
- generic-k8s surface: the chart CANNOT emit the P1 middleware (hub-side,
  shared). Its gateway leg carries only the CHOICE (`sso: hub-default` ⇒ the
  umbrella emits `entrypoint,userAuth` + LAN mirror) and nothing more. For
  `cluster`-role hosts P1 does not exist (no plugins on the k3s Traefik);
  making it exist = deploying the plugin middleware stack into every cluster
  (new base-side machinery; plan decision, see E).

**P2 — redirect-on-403 (per-app SSO with one Keycloak client each).**
- Owner files: Middleware `default-redirect-<name>` rendered by the hub
  umbrella `templates/proxy/proxy-middleware.yaml:1-26` for every entry with
  `redirect` or `ssoRedirectPath`: plugin `traefik-plugin-redirect-on-status`,
  `status` default `["403"]` (override `redirect.status[]`), `redirectCode`
  default `307`, redirect target
  `https://<loginSubDomain|redirect.subdomain|name>.<domain><finalPath>` where
  the path value may embed the LITERALS `$.Values.domain` /
  `$.Values.authRealm`, expanded by `regexReplaceAll` (`proxy-middleware.yaml:4-6`)
  — a per-umbrella-render string substitution of the umbrella's own values
  (`domain`, `authRealm`; `authRealm: OVERRIDE_VIA_CUSTOM_VALUES`
  `values.yaml:6` → live `SpencersLab`).
- Chain + bypass routes: public Ingress gets
  `entrypoint,default-redirect-<name>@kubernetescrd,user-allowlist-remote@file`
  at router priority 10 (`proxy-ingress.yaml:28-34`); the OIDC callback gets a
  dedicated Exact-path Ingress `<name>-sso-ingress` priority 15, `entrypoint`
  middleware only, wildcard-cert, query string stripped from the match
  (`proxy-ingress-sso.yaml:2-38`, the missing-secretName BadConfig fix comment
  :20-26); `ssoAllowedPaths` ride as Prefix routes on the same object (:39-49).
  LAN: IngressRoute pair, base priority 100, `-local-sso` Exact +
  `ssoAllowedPaths` Prefix routes at 150 with `allowList` (LAN) instead of
  `allowListRemote` (`proxy-ingress-local.yaml:21-23,57-60,65-107`).
  The priority law (LAN IngressRoute must beat ingress-shim rule-length
  defaults; llama-moe 403 incident) is documented in-file at
  `proxy-ingress-local.yaml:40-45`.
- Three redirect-target sub-shapes (all P2): (a) **direct Keycloak auth URL**
  with `client_id=<app>` + `redirect_uri` = app callback —
  audiobook-player (`values.yaml:196`), boards/wekan (:253), graphs/grafana
  (:265), posts/postiz (:277), polls/rallly (:289), the three budget hosts
  (:355,367,379), registration (:96); (b) **the app's own native SSO-start
  path** — player/jellyfin `/sso/OID/start/login.$.Values.domain` (:184,
  Jellyfin-native OIDC route); (c) **the app's own login page** (which then
  runs its P5 client) — pictures/immich `/auth/login` (:214).
- Consumers today (active chains): player, audiobook-player, pictures, boards,
  graphs, posts, polls, bri-budget, wuulf-budget, budget — matches Scout A.
  `llama` keeps an inert `ssoRedirectPath` (:617) but its ACTIVE chain is the
  manual P4 pair (:621, the redirect chain kept commented at :622 with the
  dated pivot). ai-router/litellm/ssh deliberately carry NO `ssoRedirectPath`
  (:641,657,670 comments).
- Multi-host one-client precedent: `actualbudget` client serves
  bri-budget+wuulf-budget+budget with three distinct `redirect_uri`s →
  **one Keycloak client, N hosts, one Bitwarden item** is the established
  shape (feeds §B.2).
- Precondition: the app returns **403** when unauthenticated. Homepage never
  does (pages → `/auth/signin`, APIs → 401) — [AD-521 §3/D10], which is why
  `start` carries no P2 keys. generic-k8s P2 leg: templatable per entry as a
  pure function of `{ssoRedirectPath|redirect{subdomain,path,status[]},
  loginSubDomain, ssoAllowedPaths, redirectCode}` → middleware + callback route
  + LAN mirror (the hub-side objects stay hub-rendered; only the hub renders
  these templates today).
- Regression teeth to keep: `tests/ad-438-bug-rallly-guest-session-bypass/
  surface.sh:135` asserts the `/realms/.*/protocol/openid-connect/auth` Exact
  callback arm — a generic-k8s rewrite must keep that shape or move the test.

**P3 — crowdsec-only (self-auth/API apps).**
- Not a separate plugin install: the `crowdsec` bouncer Middleware
  (`charts/traefik/templates/middleware-crowdsec.yaml:1-20`, LAPI
  `traefik-service.kube-system:8080` with mTLS client auth from the
  `crowdsec-keys` ES ← `crowdsec-secret` item) is ALSO the `entrypoint`
  middleware of every hub route (`proxy.middlewares.entrypoint`
  `values.yaml:73`). P3 = an entry whose chain stops there: `login`
  (`values.yaml:81-85`), `help`, `scifi-farm`, `forms`, `git`, `paste`,
  `cluster` (:100-131, :402-405, :703-706). Rationale in-file: hub forward-auth
  breaks git-over-HTTPS / mobile clients / self-auth apps (:113-117, :132-137).
- generic-k8s surface: same as P1 — the middleware object is hub-owned; the
  chart's leg chooses `sso: none` ⇒ umbrella emits `entrypoint` only.

**P4 — MQTT-fed user-allowlist IP walls.**
- Mechanism (all hub): traefik **file provider** over `/data/`
  (`charts/traefik/values.yaml:24,64-66`) on PVC `proxy-allowlist`
  (`pvc-proxy-allowlist.yaml`; `persistence.existingClaim` values:52-54);
  the `user-allowlist-mqtt` sidecar (`values.yaml:76-90`, image
  `ghcr.io/ownyourio/traefik-mqtt-allowlist:0.0.12`, creds via Secret
  `traefik-mqtt` ← `traefik-mqtt` item) WRITES `/data/user-allowlist.yaml`,
  rendering two ipAllowList middlewares (`containers/traefik-mqtt-allowlist/main.py:143-156`):
  `user-allowlist` (base `10.0.0.0/16`, anchor) and `user-allowlist-remote`
  (same ranges via `*allowlist` + `ipStrategy.depth: 1` — pops one XFF hop so
  the check sees the REAL client through the proxy-remote tunnel, not the
  edge's address). It subscribes MQTT `keycloak/events/LOGIN` (:53); a LOGIN
  event appends the client IP with a 30-day expiry (default
  `IP_EXPIRY_DAYS=30`, :55,192-221) inside marker comments, optional SMTP
  admin notify (:239-286).
- Events source: the Keycloak SPI `LoginEventListenerProvider`
  (`src/java/keycloak-to-traefik/.../LoginEventListenerProvider*.java`, plus a
  custom-email twin; jar loaded via the `keycloak-providers` PVC mount
  `charts/keycloakx/values.yaml:112-114,128-132`); broker
  `mqtt.spencerslab.com:1883` with a bespoke liveness watchdog because the
  paho client wedges on broker restart (values:20-66 comment, verified
  2026-09-27).
- Consumers: `llama, ai-router, litellm, ssh`
  (`values.yaml:617-690`) — semantics: "you must have logged into Keycloak
  recently from this IP" (API-ish surfaces where per-request browser auth is
  wrong); LAN always passes.
- generic-k8s surface: pure chain-string choice (`sso: ip-wall` ⇒
  `entrypoint,user-allowlist-remote@file` public / `user-allowlist@file` LAN).
  The whole mechanism (sidecar, PVC, SPI, broker, items) is hub-owned; the
  `@file` reference is only meaningful where the file provider exists (hub
  only) — invisible to charts, invisible to the edge.

**P5 — app-native OIDC secret wiring (THE chart-side pattern).**
- This is the only pattern a SERVICE chart emits itself: a per-chart
  ExternalSecret pulling one Bitwarden LOGIN item. Canonical item layout,
  three store legs off ONE item id (verified over `secret-traefik-sso.yaml`,
  `charts/base/templates/secret-argocd-sso.yaml`,
  `services/home/prod/templates/secret-wekan-sso.yaml`):
  - `bitwarden-login` property `username` → **client-id** ; `password` →
    **client-secret** (`secret-argocd-sso.yaml:15-37`,
    `secret-traefik-sso.yaml:15-37`, `secret-wekan-sso.yaml:26-50`);
  - `bitwarden-uri` (property-less, item's URI field) → **issuer**
    (`secret-argocd-sso.yaml:38-50`, comment: "lets one shared SSO item serve
    every consumer without custom fields" — the coder pattern twin);
  - `bitwarden-fields` property = field name (e.g. `realm`) → realm when the
    app needs the realm split from the issuer
    (`secret-wekan-sso.yaml:51-62`; the paperless `server_url` + wekan
    endpoint legs use the same field).
  All legs carry the boilerplate quartet + `refreshInterval: 1h` +
  `creationPolicy: Owner` (Scout C law, re-verified).
- Render shapes in use: bare `data:` → `envFrom` (traefik-sso, argocd-sso,
  homepage's `homepage` Secret with `HOMEPAGE_OIDC_CLIENT_ID/_SECRET`);
  v2 template composing the app's whole OIDC config block (wekan `OAUTH2_*`
  `secret-wekan-sso.yaml:10-25`; immich `immich-config.yaml` oauth block;
  mediamanager endpoints `secret-mediamanager.yaml:24`; litellm `GENERIC_*`
  `secret-litellm.yaml:50-52` realm-templated from `keycloak.realm` values);
  env-var naming for the app (grafana `GF_AUTH_*` — endpoints plaintext in
  `services/monitoring/prod/values.yaml:144-147`, creds ES per Scout A's
  `secret-grafana-sso.yaml`); forgejo consumes via chart config
  (`existingSecret` + `autoDiscoverUrl` literal
  `charts/forgejo/values.yaml:240-250`).
- Consumers (item keys, from Scout C C.3 + this round's greps):
  `argocd-sso-secret`, `traefik-sso-secret`, `homepage-sso`, `coder-sso-secret`,
  `immich-sso-secret`, `actualbudget-sso-secret`, `litellm_sso`,
  `mediamanager-sso`, `postiz-sso`, `temporal-sso`, `rallly-sso`,
  `wekan-sso-secret`, `karakeep-sso`, `paperless-sso-secret`, `forgejo-sso`,
  `warpgate <path>-warpgate-sso-client-id/-secret`, hivetools `mcp-sso`
  (shared client `mcp`, issuer from `keycloak.realm` values,
  `charts/hivetools/templates/mcpoidcconfig-keycloak.yaml:16`).
- Standardization targets for generic-k8s `eso_provider`: (i) naming drift —
  `<app>-sso` vs `<app>-sso-secret` is inconsistent (homepage-sso/karakeep-sso
  vs traefik-sso-secret/wekan-sso-secret…); (ii) the realm source drifts —
  values `keycloak.realm` (traefik/hivetools/litellm) vs literals baked into
  ES/configmap templates (homepage `configmap-homepage-env.yaml:7`,
  mediamanager `:24`, monitoring `:144-147`, forgejo `:250`, warpgate
  `values.yaml:754`); (iii) the 7+ hand-rolled copies of the same trio
  (Scout C C.6.3) collapse to one leg-list generator:
  `{clientId, clientSecret, issuer?, realm?} × {login|uri|fields stores}`.
- P5 is also the pattern the per-cluster homepage instances will run (§B).
  Keycloak-side per-app client + Bitwarden item creation stays an owner leg
  (the client is not code-managed — §B.2).

**P6 — public edge (proxy-remote).**
- Owner files: `kube-system/geoblock` middleware
  (`charts/traefik-zerotrust/templates/middleware-geoblock.yaml:1-23`, US/CA
  allow, geojs.io API, `allowLocalRequests: true`) +
  `default-redirect-to-https` (twin in both traefik charts) + niche
  `default-password-req-rewrite` (rewritebody,
  `services/proxy-remote/prod/templates/password-req-rewritte-middleware.yaml`,
  used on `login` only). Edge DEFAULT chain:
  `proxy.middlewares.entrypoint = "kube-system-geoblock@kubernetescrd,default-redirect-to-https@kubernetescrd"`
  (`services/proxy-remote/prod/values.yaml:17-19`), applied by
  `templates/proxy-ingress.yaml:30` when the entry sets no `middlewares`.
- The edge template differs from the hub one structurally: renders EVERY map
  entry regardless of `enabled` (nil-key guard :2-6), multi-`paths[]` per
  entry (:40-42), per-host `<name>-cert` via ingress-shim +
  `cert-manager.io/cluster-issuer: letsencrypt-prod` (:29-35 — HTTP-01 only,
  no wildcard cert at the edge, AD-521 §4), backend default
  `proxy-service:443` = the autossh tunnel exit to the hub.
- generic-k8s surface: templatable per entry as `{paths[], middlewares?}` —
  the chart leg contributes the host + paths; the sso choice for
  proxy-remote-only hosts has exactly one honest value today (§C).

### B. What a per-cluster `start.<CLUSTER>.<DOMAIN>` homepage needs

**B.0 Host/cert/DNS — all free.** Nothing renders `start.<cluster>…` today
(EXPLORE D.2, re-verified). The `clusterBase: true` mechanism already yields
`start.<clusterName>.<domain>` under `cluster-wildcard-cert` with NO
external-dns publication (`proxy-ingress.yaml:3-16,42-44`; the wildcard cert is
base-rendered `*.clusterName.domain` wherever the Cloudflare solver token
custom-value exists — every umbrella cluster, AD-521 §4). So the gateway leg
per cluster role is the existing clusterBase shape; no DNS, cert or external-dns
work.

**B.1 Chart env must learn `clusterName`.** `charts/homepage` today bakes the
hub into three places: `HOMEPAGE_ALLOWED_HOSTS` literals
(`values.yaml:59-60`: `start.$(DOMAIN),$(POD_IP):3000,proxy-local-homepage{,.default,.default.svc.cluster.local}:3000`),
`HOMEPAGE_EXTERNAL_URL: https://start.{{ .Values.domain }}` and the
`realms/SpencersLab` literal issuer
(`templates/configmap-homepage-env.yaml:6-8`). The chart already RECEIVES
`clusterName` as an appset helm parameter and uses it nowhere (EXPLORE D.6.2)
— the clean fix is templating all three from `domain`+`clusterName` (per
instance: allowed hosts `start.$(CLUSTER).$(DOMAIN)` + its own release/service
names; external url `https://start.<cluster>.<domain>`). `HOMEPAGE_ALLOWED_HOSTS`
is the NextAuth Host guard (R1 §D): every served hostname must be listed —
a per-cluster instance therefore CANNOT inherit the hub list verbatim.

**B.2 Keycloak client provisioning (owner leg, script-shaped).**
- No realm or client is managed as code: `charts/keycloakx` ships the product
  (providers via PVC, commented-out realm-secret volume
  `values.yaml:115-127`); the repo's sanctioned pattern is the operator-run
  idempotent `kcadm` script + `--i-am-the-operator` gate + secrets never via
  argv (`scripts/warpgate-keycloak/create-mcp-clients.sh:1-26` header —
  "this repo manages no Keycloak realm … objects ship as a reviewable,
  operator-run idempotent artifact"), with the Bitwarden handoff convention
  "item username = client id" (`:437-441`; same convention documented on the
  `homepage-sso` item, `custom-values/proxy-local/prod-values.yaml:12-14`).
- The browser-client spec homepage needs is already pinned by AD-521 C03 +
  [AD-521 §3]: confidential, standard flow ON, PKCE S256, direct/implicit OFF,
  scopes `openid email profile`, **exact** redirect URI
  `https://<host>/api/auth/callback/homepage-oidc`, issuer
  `https://login.<domain>/realms/SpencersLab`. Per-cluster hosts add entries
  to that client's `redirectUris` — nothing else changes (client id/secret
  reuse across hosts is proven: the `homepage-sso` item backs the hub already;
  item reuse across clusters is vault-safe, Scout C C.3; the `actualbudget`
  three-host precedent shows the shape).
- **Wildcards: path-only.** Keycloak's matching allows trailing wildcards in
  the PATH (`https://host/api/auth/*`, even a bare `*`) but NOT in the
  hostname — the host-wildcard feature is still open upstream (§D.2; PR
  #47570 open since 2026-03, "still no progress" per a 2026-11 comment).
  Practical options for the ~11 per-cluster hosts, in increasing blast radius:
  (a) exact per-host callback URIs (AD-521's precedent; 11 lines, done once);
  (b) per-host path wildcard `https://start.<cluster>.<domain>/*`; (c) bare `*`
  — permitted by Keycloak but an OIDC-spec violation and an open-redirect
  grant (§D.2); the plan should choose (a) or (b). Web origins (CORS) only
  matter for browser-to-Keycloak XHR (JS logout/account endpoints); homepage's
  NextAuth flow is server-side redirect, so no web-origin requirement follows
  for it; if ever needed the field accepts `*` (§D.2). Audience: browser-app
  clients need none (nothing in homepage validates `aud`); the audience+scope
  machinery the repo builds (`create-mcp-clients.sh` `aud-*` scopes) is the
  service-account/MCP shape, not this one.
- Realm choice is already settled: ONE realm `SpencersLab` fronts everything.
  Every issuer literal in-repo and in tests pins `/realms/SpencersLab`
  (`services/monitoring/prod/values.yaml:144-147`, `charts/forgejo/values.yaml:250`,
  warpgate fixtures, `tests/ad-252…/surface.sh:1252`, the edge's
  `/realms/SpencersLab/` path list `services/proxy-remote/prod/values.yaml:26`,
  `custom-values/proxy-local/prod-values.yaml:31,43,50`). Even the dev
  cluster's distinct apex (scifi.farm) was deliberately REWIRED from its
  planned own realm to the lab realm (`2026-10-12-feat-add-dev-service.md`
  P3 line 459 — dev-specific clients still `OVERRIDE_NEEDED` until created
  there). Per-cluster `start.*` instances follow the same realm; per-cluster
  realms would be a NEW owner decision, not a repo default.
- Reachability: the issuer `login.spencerslab.com` is the hub/edge-published
  host (infra resident `infra-keycloakx-http`, hub entry crowdsec-only,
  edge path-pinned) — every cluster can reach it over the mesh/public route,
  as forgejo-on-infra and coder-on-dev already do.
- The `traefik` hub-plugin client needs NO per-cluster additions: P1 never
  fronts cluster-scoped hosts (§0). If the plan later puts P1 in front of
  per-cluster hosts (owner choice E-row "cluster+P1"), that client's redirect
  set joins the same provisioning leg.

**B.3 Secret wiring per cluster instance = P5 standard.** Each new homepage
seat needs, in `custom-values/<cat>/prod-values.yaml`: a
`homepage: {bitwardenIds: {homepage, homepage-sso}}` block (1:1 sentinel law,
Scout C C.2.4) + the cluster's `services.<cat>.customValuesUrls` annotation
leg (owner-side) — the same UUIDs proxy-local uses are fine vault-wide
(Scout C C.3). One ES per instance (the chart template already renders it,
`secret-homepage.yaml`); ESO store availability follows Scout C (thin
per-namespace store if the instance ever leaves `default`, whose RBAC the
chart pins — EXPLORE D.6.1).

**B.4 Double-auth is hub-only.** At the hub, `start` runs P1 (default ladder)
AND app OIDC — accepted, with the recorded costs (two code exchanges,
two cookies, logout non-propagation) [AD-521 §3/D10]. Per-cluster instances
face only app OIDC (nothing else fronts them), i.e. one auth layer, one flow.
If the plan wants parity at the hub, adding `middlewares:
"kube-system-crowdsec@kubernetescrd"` to the `start` entry would drop P1 there
(a one-line owner-visible posture change, not silent); if it wants parity at
the cluster, it needs the §E "cluster+P1" machinery.

### C. proxy-remote: what is incompatible and the accepted posture

- **Expressible at the edge:** P6 only (geoblock + redirect-to-https +
  rewritebody). The edge chart declares exactly those two plugins
  (`charts/traefik-zerotrust/values.yaml:42-49`) and renders exactly two
  middleware CRs (plus the serviceumbrella rewritebody).
- **Not expressible at the edge:** P1 (plugin + secret volume live only in the
  hub chart's Traefik), P2 (redirect plugin absent), P3 (crowdsec bouncer +
  LAPI are hub-side), P4 (file provider + sidecar + PVC + MQTT are hub-side;
  the `@file` name would resolve to nothing). Middleware CRs never cross
  clusters — a `kube-system-oidc-keycloak@kubernetescrd` string on an edge
  Ingress is a Traefik BadConfig, not a fallback.
- **Also absent:** no ESO operator (values law :10-13), so nothing edge-side
  can even hold a P5 secret; and no in-cluster backend — the edge proxies
  exactly to the tunnel (`proxy-service:443`), so identity enforcement is the
  hub's by architecture.
- **Accepted posture (documented in-file, not folklore):** the edge does geo
  + TLS + tunnel; auth happens on the hub hop — "No auth except geoblok"
  (`services/proxy-remote/prod/values.yaml:31`), "Services with no account
  support. (Auth should be added at proxy-local)" (:65), the "Just SSO" /
  "apps & SSO" grouping comments (:40,:57) naming which hub entries bring
  their own auth. Every edge entry today mirrors a hub entry; there is NO
  edge-only-exposed host (the `homepage: enabled: true` orphan :96-97 is the
  one entry without a hub counterpart after the `start` rename, and it serves
  nothing — cleanup fold-in, EXPLORE D.2). The plan's honest generic-k8s edge
  leg is therefore: `gateway.proxy-remote {enabled, paths[], edge:
  geoblock+https}` — no sso knob, or an sso enum whose only edge value is
  `inherited-from-hub`. An edge-only exposure would be a NEW posture
  requiring owner ruling (what authenticates behind the tunnel?).

### D. Upstream corroboration (web, read this session)

1. **Traefik: plugin vs forwardAuth.** OSS Traefik's native delegation
   middleware is `forwardAuth` (external service answers 2xx→allow, else the
   auth response is returned; `authResponseHeaders` copies identity headers) —
   it is NOT Hub-gated: the current v3.8 docs middleware list carries the
   Traefik-Hub badge on JWT/OIDC/LDAP/WAF/HMAC/APIKey/OPA/DistributedRateLimit
   but NOT on ForwardAuth
   (https://doc.traefik.io/traefik/reference/routing-configuration/http/middlewares/forwardauth/,
   fetched 2026-12-30; v3.5-era page identical shape; homelab surveys confirm
   the same OSS/Hub split, e.g. prohomelab.com 2026-08, techwebmagazine
   2026-11). forwardAuth has been OSS since the v2 line and is how
   oauth2-proxy/Authelia attach
   (oauth2-proxy.github.io …/traefik/; mdmhost guide 2023). Traefik version
   line: 3.5 GA 2025-07, 3.7 2026-05, 3.8 2026-11
   (doc.traefik.io/traefik/deprecation/releases) — the lab's live binaries are
   the v3 line (charts/base comment records traefik 3.7; `traefik.io/v1alpha1`
   is the v3 API group; note `charts/traefik/Chart.yaml:4 appVersion: 2.11.10`
   is stale metadata against the 42.4.3 upstream lock — hygiene, not function).
   ⇒ The repo's choice is deliberate, not forced: forwardAuth means RUNNING an
   auth service (oauth2-proxy/Authelia — the repo runs neither, zero references);
   the `keycloakopenid` plugin is in-process with no extra service, at the
   documented costs (per-boot plugin re-download guarded by
   `--experimental.abortonpluginfailure=true`, `charts/traefik/values.yaml:29-37`;
   no claim checks at the pin; host-only cookies; restart-to-rotate). A
   generic-k8s design should NOT invent a forwardAuth leg — adopting
   oauth2-proxy is a fleet-scale owner decision, and the pinned plugin
   already covers hub SSO for every pattern above.
2. **Keycloak redirect-URI wildcards.** Wildcards are allowed by default
   **in the path**: valid client redirect URIs include `*` and
   `https://example.com/app/*`; OAuth 2.1 BCP moves toward strict string
   equality, and a trailing wildcard "violates the OpenID Connect
   specification" even though Keycloak permits it
   (github.com/keycloak/keycloak/discussions/9278, maintainer-stated, fetched
   2026-12-30 — the thread stays the home of the HOST-wildcard ask: PR #14118
   closed in favor of #25637, the KC-24 `Secure Redirect Uris Enforcer` client
   policy only VALIDATES configured URIs at client-edit time (domain regex) and
   "doesn't enable wildcard subdomains during login flow" (comment
   andrew-definely 2024-05), PR #47570 opened 2026-03, and a 2026-11 comment
   still reports "no progress" + notes the JWT/cookie bloat of long URI lists).
   The official kcadm docs use the path-wildcard form
   `redirectUris=["http://localhost:8080/myapp/*"]`
   (keycloak.org/docs/latest/server_admin, kcadm "Updating a client", fetched
   2026-12-30). ⇒ Multiple hostnames of one app = enumerate hosts (per-host
   trailing `/*` allowed); no host wildcard exists today. The lab's own
   precedents are both shapes: exact URIs (AD-521 C03) and one-client-many-
   hosts (actualbudget).
3. **Cookie/session scope for cross-subdomain SSO.** The hub plugin sets its
   `AUTH_TOKEN` + `Authorization` cookies **host-only** (Secure, HttpOnly,
   Path:/, SameSite=Lax, no `Domain` attribute — source-verified [AD-521 §2]),
   so hub "SSO across hosts" is NOT cookie-domain sharing: it is each host
   silently re-running the OIDC code flow inside ONE live Keycloak SSO session
   (one realm session, per-client sessions; a second client's auth request
   inside the session skips the login page — [AD-521 §3], Keycloak server-admin
   sessions model). Keycloak's own session cookie lives only on the
   `login.<domain>` host and is never read by apps. ⇒ A per-cluster
   `start.<cluster>.<domain>` instance needs no cross-domain cookie config:
   NextAuth's session cookie is host-scoped, and the user's single Keycloak
   login makes every host's flow silent (first visit may show the login page
   once if the Keycloak session expired). No cookie-Domain parameter exists
   in `keycloakopenid` v0.1.40 to configure anyway [AD-521 §2].

### E. Decision table — pattern × role (templatable / hub-owned / owner-provisioned)

| Pattern | cluster role | proxy-local role (hub) | proxy-remote role (edge) | Rationale (one line) |
|---|---|---|---|---|
| P1 hub plugin auth | **N/A today** (no plugins/CRs on k3s Traefik; enabling = hub plugin stack in `charts/base`, owner ruling) | **hub-owned** object; generic-k8s emits the CHOICE (`sso: hub-default` → `entrypoint,userAuth` + LAN mirror) | **incompatible** (no plugin, CRs can't cross clusters) | middleware + client secret are one shared hub object; the chart selects, never emits |
| P2 redirect-on-403 | **N/A** (same reason as P1) | **templatable** (hub templates are a pure per-entry function of the P2 key set) **+ owner-provisioned** Keycloak client & redirect URIs | **incompatible** | plugin exists only on hub; the per-entry chain/callback/LAN trio is exactly what a gateway definition leg should generate |
| P3 crowdsec-only | **N/A** (no in-cluster bouncer; LAPI is hub) | **hub-owned** object; chart chooses `sso: none` → `entrypoint` only | **incompatible** | crowdsec bouncer+LAPI are hub machinery; "none" is a legitimate enum value |
| P4 IP allowlist | **N/A** (file provider + sidecar + SPI are hub-only) | **hub-owned** mechanism; chart chooses `sso: ip-wall` → `…,user-allowlist-remote@file` | **incompatible** (string resolves to nothing; BadConfig) | `@file` middlewares exist only where the hub sidecar writes the file |
| P5 app-native OIDC | **templatable** — THE generic-k8s win (leg-list ES generator: login/uri/fields stores, quartet, `1h`, `Owner`) **+ owner-provisioned** client + Bitwarden item | templatable too (apps resident on the hub) | **incompatible in practice** (no ESO; edge runs no apps) | the only pattern the chart itself owns end-to-end; standardizing `<app>-sso` naming + realm source removes the 7+ hand-rolled copies |
| P6 edge geoblock | **N/A** (not needed on mesh hosts) | n/a (hub chain is P1/P2/P3) | **templatable** (`{paths[], edge: geoblock+https}`; no sso knob — posture `inherited-from-hub`) | edge chart renders exactly these two plugins; auth-by-architecture lives on the hub hop |
| homepage per-cluster instance (special case) | **templatable**: clusterBase host + P5-only auth + `clusterName`-templated env trio + custom-values block **+ owner-provisioned** redirect-URI list on the `homepage` client | already shipped (AD-521) | **skip** (no ESO → chart cannot run; or secret-less variant + no auth, owner ruling) | homepage's NextAuth stands alone (AD-521); the hub keeps P1+P5 double-auth unchanged |

### Contradictions and how to weigh them

1. **Scout A's phrasings vs the source.** "P3 crowdsec-only" reads as a
   separate wall — actually crowdsec is the `entrypoint` middleware of EVERY
   hub chain (P1/P2 include it); P3 just stops there. "No … ipAllowList
   Middleware CRs exist" is true for CRs; the two ipAllowList middlewares DO
   exist as file-provider objects (`main.py:143-156`). Weigh the source:
   plan the enum as "which middleware NAMES the chain references", not
   "auth yes/no".
2. **`theme-park` declared, never referenced** — treat as vestigial (like the
   inert `ssoRedirectPath` on llama's P4 entry): do not template against
   declared-but-unused surfaces.
3. **`charts/traefik/Chart.yaml appVersion: 2.11.10` vs live v3.7** — metadata
   staleness, not a runtime fact (upstream lock 42.4.3 + traefik.io API group
   + base-chart comments establish v3); worth a hygiene note in the plan, no
   design impact.
4. **Upstream direction vs lab pragmatism on wildcards**: OAuth 2.1 BCP wants
   exact URIs; the homelab reality (and the `homepage-sso`/`actualbudget`
   precedent) runs client-credentialed confidential clients where trailing
   path-wildcards are low-risk. Plan recommendation: exact per-host callback
   URIs (option B.2(a)) — cheap, future-proof if Keycloak ever tightens
   defaults (the discussion's stated direction).

### Implications for the plan

1. The gateway object's sso surface should be an ENUM per role, not a free
   string: `cluster: [none|app-oidc(p5)]`; `proxy-local:
   [hub-default(p1)|redirect(p2)|none(p3)|ip-wall(p4)|app-oidc(p5)]` where the
   p2 variant also carries `{redirect_path|path+status[], login_subdomain,
   allowed_paths[], redirect_code}`; `proxy-remote: [inherited]` (+`paths[]`).
   The umbrella/base renderer maps enum → middleware chain string + the P2
   helper objects; free-string `middlewares:` stays as the escape hatch (it is
   already the ladder's first branch everywhere).
2. Per-cluster homepage = chart changes (clusterName-templated
   `HOMEPAGE_ALLOWED_HOSTS`/`HOMEPAGE_EXTERNAL_URL`/issuer realm via values),
   NOT Keycloak redesign: one realm, one `homepage` client, exact redirect URIs
   per cluster host (owner leg, kcadm-script shaped), one Bitwarden item reused,
   one custom-values block per category.
3. Any "protect the cluster-scoped hosts" ambition (P1 on every cluster, or
   per-cluster crowdsec) is a SEPARATE, large owner decision (deploy the
   plugin stack via base, per-cluster `traefik-sso` items, cert reachability) —
   out of the generic-k8s default definition's reach; say so in the plan and
   park it.
4. Standardize P5 now: the leg-list ES generator (Scout C C.5 prior art:
   warpgate `$legs` + hivetools loop) with the fixed naming law `<app>-sso`
   items `{username, password, uri?, realm?}` removes the naming/realm drift
   found in §A-P5 — homepage's `configmap-homepage-env.yaml` realm literal is
   the loudest instance to fix while its own chart is rewritten anyway.
5. Fold-in candidates confirmed in this round: orphan `homepage:` edge entry;
   llama's inert `ssoRedirectPath` (delete the key, keep the commented chain);
   `theme-park` unused declaration; stale traefik `appVersion` line.

### Open questions (owner/coord)

1. **Realm for `start.<cluster>`** — settled by repo evidence (SpencersLab,
   one realm, §B.2); needs only the owner's confirmation as a RULING since the
   card asked. Any per-cluster realm = new owner design, reject-by-default.
2. **Redirect-URI form for the ~11 per-cluster hosts**: exact callback URIs per
   host (recommended) vs per-host `/*` path wildcard vs bare `*` (reject) —
   owner's provisioning comfort decides; Keycloak supports all three, upstream
   direction favors exact.
3. **Hub `start` double-auth posture** (P1+P5): keep as shipped (AD-521 D10)
   or drop hub userAuth from `start` (one-line `middlewares:` set) for a single
   flow? Cosmetic for users, one fewer client-URI maintenance burden if dropped.
4. **proxy-remote homepage seat**: skip the cluster (recommended — no ESO), or
   ship a secret-less auth-disabled variant on the edge? Auth-disabled
   dashboard on a public host is a hard no by default here; confirm skip.
5. **Edge-only exposure posture**: does generic-k8s need an
   `proxy-remote-only` gateway concept at all (today zero hosts exist), or is
   the edge leg always a mirror of a hub entry? Plan default says mirror; an
   edge-only service is an owner ask.

RESULT
status: DONE
chunk: plan (research round R2)
files_changed: [.agents/plans/2026/2026-12-ad-538-feat-generic-k8s-homepage/RESEARCH.md (R2 section appended; R1 untouched)]
commands_run: [git branch --show-current => pass (ad-538-… worktree, not main), greps over charts/ services/ custom-values/ containers/ src/ (middleware/plugin/realms/sso/middlewares: censuses, theme-park, default-llama-timeouts, keycloakx seats) => pass, reads middleware-oidc-keycloak/proxy-middleware/proxy-ingress/proxy-ingress-sso/proxy-ingress-local/traefik-values/zerotrust-values/keycloakx-values/main.py/create-mcp-clients.sh/warpgate-runbook O-4/secret-traefik-sso/secret-argocd-sso/secret-wekan-sso/configmap-homepage-env/homepage-values/AD-521 RESEARCH §2-4 => pass, webfetch Traefik forwardAuth docs + keycloak discussion 9278 + keycloak server-admin (kcadm redirectUris example) => pass, websearch traefik forwardAuth OSS-vs-Hub + releases table => pass, global-searxng searches => pass (plugin catalog, wildcards, forwardauth corroboration)]
deviations: primary web grounding used webfetch/websearch directly for the three corroboration targets (docs pages) with global-searxng as discovery; no scope change.
friction: keycloak server_admin fetch returns the 1.2 MB single-page doc (anchor sections not separable via this client) — resolved by citing the kcadm client-update example from the fetched body; first cookies.adoc raw fetch 404'd — path moved upstream; no blocker.
open_questions: (1) owner ruling-confirm realm = SpencersLab for start.<cluster> instances (evidence-backed default, §B.2); (2) owner choice redirect-URI form per cluster host: exact URIs (recommended) / per-host /* / reject bare * (§E, §B.2); (3) keep vs drop hub userAuth double-auth on hub `start` (§B.4); (4) confirm proxy-remote is SKIPPED for homepage seats (no ESO) rather than a secret-less variant (§C); (5) whether an edge-only (proxy-remote-without-hub) gateway concept is ever wanted — zero hosts exist today (§C).
next_suggested: coord proceeds to R3 (widget/secret inventory) per the in-series order; the plan should consume §E as the gateway-leg enum spec and the §B per-cluster checklist, and fold the §E.5 one-line cleanups into a hygiene chunk.

## R3 — widget→secret inventory: existing vs owner-mint

Grounded 2026-12-30 on branch `ad-538-feat-generic-k8s-homepage` (verified via
`git branch --show-current`). Ask: the definitive per-widget credential
inventory the card requests — "I suspect you'll be able to find existing
secrets for many, but I expect you to have a list of more that I'll need to
provide." Cross-references: R1 §B's credential-transport table, Scout C's ESO
census (EXPLORE §C.3), live greps of `charts/`, `services/`, `custom-values/`
(all cited paths verified this session), and web corroboration for the six
auth stories R1 left soft. UUIDs are quoted only where already committed in
git (they are identifiers, not credentials — the repo's own law,
`custom-values/gpu/prod-values.yaml:162-164`).

**TL;DR**
1. **Only 3 credentials are truly free for re-wire (no owner action): mikrotik,
   mailcow, lidarr** — existing Bitwarden items, same credential, new
   HOMEPAGE_VAR leg. Five widgets need NO credential at all (prometheus,
   traefik×-insecure, search, kubernetes, logo/datetime/resources).
2. **The media stack is the biggest gap: sonarr, radarr, jellyfin,
   audiobookshelf, yourspotify (+ the app itself), esphome (+ external
   instance) have NO Bitwarden surface at all.** Scout C's NEW list is
   confirmed at source, and expands with grafana (blocked, not just missing),
   ntfy (existing token is publish-only), paperless, karakeep, healthchecks,
   opnsense, pbs, openweathermap.
3. **Grafana is a two-decision row, not a mint row**: the widget is Basic-auth
   only (`/api/admin/stats` needs a server-admin Basic user per Grafana docs),
   and the monitoring umbrella explicitly sets `auth.basic.enabled: false`
   (`services/monitoring/prod/values.yaml:190-191`). The existing
   `grafana-mcp-token`/`grafana-mcp-admin-token` SA tokens are **not usable**.
4. Reuse-vs-dedicated resolves cleanly under the repo's actual law (one item
   per CONCERN, many readers allowed — `cert-manager-solver-token` in 9 files,
   `immich-analyze` item read by pictaria, warpgate one-item-two-readers): an
   EXISTING credential value consumed by homepage = new ES leg, no mint; a
   NEW credential value (dedicated read-only key the owner generates in-app) =
   its own item `<service>-homepage`.
5. Net owner action list: **~14 direct mints + 5 existence confirmations (+ the
   mediarium-qb URI look) + 2 posture rulings + 1 feed choice** (full list at
   §E); every minted item feeds ONE ExternalSecret per homepage instance whose
   Secret keys are literally `HOMEPAGE_VAR_*` (R1 §D), envFrom already wired
   (`charts/homepage/values.yaml:64-68`).

### A. Master inventory table

Columns: **Widget | Credential (transport) | Existing? (evidence) or NEW |
Owner-mint spec (item → store/property → env name) | Where consumed.**
Env names follow the substitution law (R1 §D: ESO Secret keys literally named
`HOMEPAGE_VAR_*`, consumed via the existing `envFrom.secretRef: homepage`;
ConfigMaps/annotations carry `{{HOMEPAGE_VAR_*}}` only). Item shape =
Bitwarden LOGIN item unless noted; store legs are `bitwarden-login`
(`username`/`password` properties) per Scout C's dominant idiom.

| # | widget | credential (transport) | existing? path or NEW | owner-mint spec | where consumed |
|---|---|---|---|---|---|
| 1 | paperlessngx | app API token (`Authorization: Token`) | **NEW** — home file carries only `paperless-sso-secret` (OIDC), `paperless-pg`, `paperless-samba-secret` (`custom-values/home/prod-values.yaml:20-25`; `services/home/prod/templates/paperless-secrets.yaml`) | item `paperless-homepage` → login/`password`=token (make a read-only user in Paperless admin → its token) → `HOMEPAGE_VAR_PAPERLESS_KEY` | hub + home-cluster instances (app on home) |
| 2 | prometheus | none | **NO CRED** — kube-prometheus-stack on monitoring serves the API unauthenticated in-cluster (grafana datasource uses `http://monitoring-kube-prometheus-prometheus.default:9090` plain, `services/monitoring/prod/values.yaml:306`) | — (url-only widget; LAN route, §C) | hub (+ monitoring instance) |
| 3 | proxmox | PVE API token (`PVEAPIToken=user@realm!tokenid=secret`; username=`user@realm!tokenid`, password=secret) | **NEW** — zero PVE credential surface repo-wide (measured: only a pve-hosts mention in an alloy comment, `services/monitoring/prod/templates/configmap-alloy-external-config.yaml:44`) | one item per PVE cluster: `proxmox` → login/`username`=tokenid, login/`password`=secret → `HOMEPAGE_VAR_PVE_USER`/`HOMEPAGE_VAR_PVE_PASS`. Create Datacenter→Permissions→API Tokens, role **PVEAuditor**, on the user's own realm (`pve` or the SSO realm — tokenid realm must equal the user's realm; pve.proxmox.com/wiki/Proxmox_VE_API) | hub (+ whichever cluster's instance shows PVE) |
| 4 | proxmoxbackupserver | PBS token (same format, `PBSAPIToken=user!name:secret`; **Audit role on both user and token**, homepage doc) | **NEW + existence confirm** — no PBS surface at all in `charts/`/`services/`/`custom-values/` (grep 0 hits for pbs/8007) | item `proxmoxbackupserver` → login pair → `HOMEPAGE_VAR_PBS_USER`/`HOMEPAGE_VAR_PBS_PASS`; owner confirms which PBS host (the "backups" cluster is SeaweedFS-side; a LAN PBS box is not evidenced in Git) | hub |
| 5 | qbittorrent | WebUI username+password (session login) — image pinned 5.0.4, **below the 5.2.0 API-key floor** (`charts/qbittorrent/values.yaml:23-25`) | **PARTIAL** — `mediarium-qb` item `e32aebd3` (login username/password + URI) exists and IS a qBittorrent WebUI cred (`custom-values/media/prod-values.yaml:84-90`; `charts/mediarium/templates/secret-mediarium-qb.yaml:17-49`), but the **hub** qb instances carry no BW leg (`charts/qbittorrent/values.yaml:1-2`: creds live only in the PVC config; entries at `services/proxy-local/prod/values.yaml:794`, `:892`) | owner first confirms which instance `mediarium-qb`'s URI names. If it IS the hub qb → reuse that item, new legs only. Otherwise read each WebUI's creds from the app and mint `qbittorrent-homepage` (+ `backup-gpu-qbittorrent-homepage` if it gets a card) → login/`username`+`password` → `HOMEPAGE_VAR_QBIT_USER`/`HOMEPAGE_VAR_QBIT_PASS`. Note: WebUI creds are admin-equivalent; optional later ruling — bump ≥5.2 for scoped API keys | hub (+ media/grow cards for other qbs) |
| 6 | radarr | API key (`?apikey=` query) | **NEW** — no item (media census `custom-values/media/prod-values.yaml:51-90` has no radarr/sonarr key; `arr.secret` is a `randAlphaNum 32` pre-install hook, `services/media/prod/templates/_secret.yaml:12`, referenced only from a commented-out block; real keys sit in each app's `config.xml` on the PVC) | copy the key from Settings→General (or `kubectl exec … cat /config/config.xml`), item `radarr` → login/`password`=key → `HOMEPAGE_VAR_RADARR_KEY`. One key covers radarr **and** radarr-4k (same backend service, `services/media/prod/values.yaml:116-118`) | hub (url must bypass the SSO-fronted public host — §C) |
| 7 | sonarr | API key (`?apikey=`) | **NEW** — as row 6 | item `sonarr` → login/`password`=key → `HOMEPAGE_VAR_SONARR_KEY`; covers sonarr-4k too (`:140-142`) | hub |
| 8 | slskd | X-API-Key | **EXISTING, but role `readwrite`** — item `f59b9a35`, password renders as api_key `tubifarry` with `role: readwrite`, cidr `0.0.0.0/0` (`charts/slskd/templates/secret-slskd.yaml:20-26`; `custom-values/media/prod-values.yaml:56,70-72`) | preferred: add a SECOND api_keys entry in that chart template with `role: readonly` sourced from a new leg + item `slskd-homepage` → login/`password`=new key → `HOMEPAGE_VAR_SLSKD_KEY` (chart edit, owner mints the key value). Fast path: reuse `f59b9a35` verbatim (same item, new consumer — legal under the one-item-many-readers precedent, but hands the dashboard a readwrite key) | hub (+ media instance) |
| 9 | traefik | none needed (optional Basic) | **NO CRED** — dashboard API is INSECURE (unauthenticated) on the hub AND on every k3s cluster: `--api --api.dashboard=true --api.insecure=true` (`charts/traefik/values.yaml:20-22`; `charts/base/templates/traefik-config.yaml:10-12`) | — url-only widget; each homepage instance points at its OWN traefik service `:8080` | hub + every cluster instance (zero mints) |
| 10 | yourspotify | X-API-Key = the app's Public token | **NEW + app absent** — zero Your-Spotify surface repo-wide (grep 0 hits outside the card). The widget also presupposes the stack (Spotify dev app `SPOTIFY_PUBLIC`/`SPOTIFY_SECRET` + user OAuth + optional lastFm; `docs.linuxserver.io/images/docker-your_spotify/`) | owner first decides where Your-Spotify runs (deploy = separate work). Then: Public token from Settings→Account→Public token (the part after `?token=`) → item `yourspotify` → login/`password`=token → `HOMEPAGE_VAR_YOURSPOTIFY_KEY`; the Spotify app creds are the APP's secrets, not the widget's | hub Music group |
| 11 | esphome | Basic (dashboard users) or `Cookie: authenticated=<key>` (fragile session cookie — prefer Basic) | **NEW + instance external** — repo has only commented proxy stubs (`services/proxy-local/prod/values.yaml:240`, `services/proxy-remote/prod/values.yaml:63`); the ESPHome dashboard lives in the HomeAssistant-repo estate, not this GitOps repo | owner confirms dashboard URL + whether auth is enabled. If unauthenticated → url-only, zero mints. If authed → dedicated dashboard user or the admin pair → item `esphome` → login pair → `HOMEPAGE_VAR_ESPHOME_USER`/`_PASS` | hub (+ home/grow instance) |
| 12 | grafana | Basic only (`/api/admin/stats`, requires a Grafana **server-admin** user; no API-key path — R1 §B source-verified) | **BLOCKED — existing items NOT usable** — `grafana-mcp-token` `7e393c36` + `grafana-mcp-admin-token` `d37bc58e` (`custom-values/gpu/prod-values.yaml:80-82`) are service-account tokens (Bearer/API-key auth), which the homepage widget never sends; and the deployed Grafana disables Basic outright: `auth.basic.enabled: false` (`services/monitoring/prod/values.yaml:190-191`); server also has `GF_SECURITY_DISABLE_INITIAL_ADMIN_CREATION: true` (`:148`) | TWO owner rulings first: (a) flip `auth.basic.enabled: true` in the monitoring umbrella (humans keep `oauth_auto_login`, `:188`) or DROP the widget (its facts duplicate the prometheus + kubernetes widgets); (b) if flipped: create a local user with the server-admin role + strong password (existing admins can create users despite the initial-admin guard) → item `grafana-homepage` → login pair → `HOMEPAGE_VAR_GRAFANA_USER`/`_PASS` | hub |
| 13 | healthchecks | X-API-Key **read-only** (project key; `healthchecks.io/docs/api` — read-only vs read-write keys in project Settings) | **NEW + existence confirm** — no healthchecks app in the repo (grep hits are Traefik's own healthcheck ports only) | owner confirms the instance (self-hosted? which cluster? or healthchecks.io). Project Settings → API access → **read-only** key → item `healthchecks` → login/`password`=key → `HOMEPAGE_VAR_HEALTHCHECKS_KEY` (+ `HOMEPAGE_VAR_HEALTHCHECKS_URL`) | hub |
| 14 | karakeep | Bearer user API key | **NEW** — `karakeep-secret` `bc65b74a` carries `encryption_key` (login/password) + custom fields `open_ai_base_url`, `meilisearch_master_key` (`services/home/prod/templates/secret-karakeep.yaml:24-56`) — no API token anywhere | create key in Karakeep Settings→API keys → item `karakeep-homepage` → login/`password`=key → `HOMEPAGE_VAR_KARAAKEEP_KEY` (a field added to `karakeep-secret` also works and matches that item's existing multi-leg shape, but the dedicated item keeps the app-internal vs dashboard-read concerns split per S&S law) | hub (+ home instance) |
| 15 | homeassistant | Bearer **long-lived access token** | **EXISTING PATTERN, dedicated mint due** — the repo law is one HA token item per consumer: `homeassistant-mcp` `84d06d73` (login password=token + URI=HA URL; `services/gpu/prod/templates/secret-homeassistant-mcp.yaml:17-35`, `custom-values/gpu/prod-values.yaml:79`) and `pipecat-ha-voice-token` `25146464` (`:335`). Reusing the MCP token would couple rotation across consumers and likely carries admin scope | per HA instance shown: create a **Viewer-role** HA user → long-lived token → item `homeassistant-homepage` → login pair (+ URI field/leg for the URL) → `HOMEPAGE_VAR_HA_URL`/`HOMEPAGE_VAR_HA_TOKEN`. HA instances: **grow** is the fleet's assistant (`services/grow/prod/values.yaml:20-25` chart entry `assistant:` → chart home-assistant) and **dev** runs its own (`services/dev/prod/values.yaml:256`, own-vault items); dev's homepage card needs a dev-side twin item (dev vault distinctness law, `custom-values/dev/prod-values.yaml:6-8`) | hub + grow + dev instances |
| 16 | immich | X-API-Key with `server.statistics` permission | **EXISTING, dedicated recommended** — item `8ef66a15` holds an immich API key already read by two seats (`charts/immich-analyze/templates/secret-immich-analyze.yaml:15-22`; `pictaria-immich` same UUID, `custom-values/home/prod-values.yaml:68,135`) — but that key serves AI analysis (write scope), not dashboard-read | immich admin → Settings→API keys → NEW key scoped to `server.statistics` only → item `immich-homepage` → login/`password`=key → `HOMEPAGE_VAR_IMMICH_KEY` (reuse of `8ef66a15` is the zero-mint fallback, precedent-supported) | hub (+ home instance) |
| 17 | jellyfin | API key (`?api_key=` query / `X-Emby-Token`) | **NEW** — `charts/jellyfin/values.yaml:1-4`: "No bitwardenIds… own user database on the config PVC"; `custom-values/media/prod-values.yaml:60-62` only says the audiomuse item MAY carry `jellyfin_user_id/jellyfin_token` (no repo leg reads them) | Jellyfin admin → API Keys → new key → item `jellyfin-homepage` → login/`password`=key → `HOMEPAGE_VAR_JELLYFIN_KEY` (keys are per-user; a dedicated dashboard user keeps the card read-only) | hub (+ media instance) |
| 18 | mailcow | X-API-Key | **EXISTING — direct reuse, no mint** — item `082a5ebe` password holds the mailcow API key the exporter already uses (`services/monitoring/prod/values.yaml:117-119`; `services/monitoring/prod/templates/secret-mailcow-api-key.yaml:14-20`), host `mail.spencerslab.com`. mailcow's own docs make the exporter key a READ-ONLY key and the homepage widget uses the identical header + `/api/v1/get/...` endpoints (docs.mailcow.email) | add a leg on the SAME item (`bitwarden-login`/`password`) → `HOMEPAGE_VAR_MAILCOW_KEY`. If the owner prefers belt-and-separate (mailcow supports multiple keys per admin + IP whitelist), a second read-only key as item `mailcow-homepage` is equally cheap | hub |
| 19 | mikrotik | Basic user+password (RouterOS REST) | **EXISTING — direct reuse, no mint** — item `87082494` login pair consumed by `charts/exporter-mikrotik/templates/secret-mikrotik.yaml:14-26` (`custom-values/monitoring/prod-values.yaml:17-19`), router `10.0.99.253`; the user already needs `read`+`api` groups (`charts/exporter-mikrotik/values.yaml:122`) | add legs on the SAME item → `HOMEPAGE_VAR_MIKROTIK_USER`/`_PASS`. Config-check, not a mint: REST is served through the router's api/api-rest service (HTTP Basic; HTTPS effectively required per `manual.mikrotik.com` REST-API + the homepage widget doc) — owner verifies the service is enabled on 10.0.99.253 | hub |
| 20 | ntfy | Bearer access token (`tk_…`) or Basic — topic poll needs SUBSCRIBE rights | **NEW — existing token is the WRONG SCOPE** — `ntfy-publish-token` `369ff483` is publish-only, minted via `ntfy user add` + `ntfy token add` (`custom-values/gpu/prod-values.yaml:149-167`), and the server defaults everything to deny (`auth-default-access: deny-all`, asserted in `charts/ntfy/tests/test_ntfy_surface.py:417`; auth file law `charts/ntfy/values.yaml:39-52`) → anonymous topic reads and the publish token both fail | owner runs (exec leg, no pod-exec grant here): create/reuse a dashboard user on the ntfy server + `ntfy token add` **read-only** for the chosen topic → item `ntfy-homepage` → login/`password`=tk_… (+ URI=server) → `HOMEPAGE_VAR_NTFY_TOKEN` + non-secret `topic:` value in the card | hub |
| 21 | opnsense | Basic: username=API key, password=API secret | **NEW + existence confirm** — zero OPNsense surface repo-wide (grep 0 hits; the lab edge router evidenced in Git is the Mikrotik) | owner first: does an OPNsense box exist / is it in scope? If yes: dedicated user, API key added at System→Access→Users→API keys (secret shown ONCE; no plugin required for the core endpoints the widget reads — corroboration §D.3), privilege recipe per R1 §B → item `opnsense-homepage` → login pair → `HOMEPAGE_VAR_OPNSENSE_KEY`/`_SECRET` | hub |
| 22 | argocd | Bearer local-account API token | **PARTIAL** — the base ArgoCD config already defines a token-auth local account repo-wide (`accounts.mcp-bot: apiKey` + read/refresh RBAC, `charts/base/values.yaml:152-169`) but only the MEDIA cluster has a token item (`argocd-mcp` `5783b79e`, `custom-values/media/prod-values.yaml:4-6`) | recommended: add `accounts.homepage-bot: apiKey` + `p/ g, homepage-bot, role:readonly` to the same base block (ONE chart edit; the homepage widget only GETs), then per cluster with a homepage seat: mint token (`argocd admin backend account generate-token --id homepage-bot` — operator leg), store item `argocd-homepage-<cluster>` (per-cluster item-naming precedent: `argocd-mcp-media`) → login/`password`=token → `HOMEPAGE_VAR_ARGOCD_TOKEN`. Scope call: hub shows which ArgoCD — hub's own, or a fleet roll-up needs N tokens | hub (start) + every cluster instance for its own ArgoCD |
| 23 | audiobookshelf | Bearer API token | **NEW** — app deployed on media with NO secret surface (`services/media/prod/values.yaml:434-486`; the `audiobookshelf-secret` env block is commented out, `:451-455`) | ABS admin → create/choose a non-privileged user → its page → "Generate API Token" → item `audiobookshelf-homepage` → login/`password`=token → `HOMEPAGE_VAR_ABS_KEY` (tokens inherit the user's permissions — keep the user read-only) | hub (+ media instance) |
| 24 | calendar | (none of its own; piggybacks enabled widgets) | **MIXED** — *arr legs reuse rows 6/7 + the EXISTING lidarr item `a72c6761` (`custom-values/media/prod-values.yaml:59,77`, "API key (password field)"); ical legs need tokenized URLs (no CalDAV upstream, R1 §B) | owner picks the feeds. Each authenticated .ics URL is itself a secret (token in URL) → item `calendar-ics-<name>` → login/URI or password → `HOMEPAGE_VAR_ICS_<NAME>`; public feeds go inline in the ConfigMap. HA calendar is the likely source — its ICS share URL embeds a long-lived token (HA-side, HomeAssistant-repo leg) | hub |
| 25 | info openweathermap | One Call 3.0 API key | **NEW** — no weather item anywhere (census greps, all 19 custom-values files) | free OWM signup → OneCall 3.0 key → item `openweathermap` → login/`password`=key → `HOMEPAGE_VAR_OWM_KEY` (lat/lon are non-secret config). **Keyless alternative worth the owner's consideration: upstream ships an `openmeteo` info widget at v2.11.0** (R1 §B) — choosing it removes this mint entirely | hub header (one item, every instance can read it — one vault, §C) |
| 26 | info search | none | **ALREADY WIRED** — the live widgets.yaml is exactly the search widget (`charts/homepage/templates/configmap-homepage.yaml:27-33`); the `searxng` items exist for the app itself but the widget needs nothing | — | all |
| 27 | info kubernetes | none (k8s auth only) | **NO CRED** — the chart's read-only ClusterRole already covers the widget's exact calls (R1 §B/§C; `charts/homepage/templates/rbac-homepage.yaml`) | — | every cluster instance |
| 28 | info logo / datetime | none | **NO CRED** | — | all |
| 29 | info resources | none — SKIP per-cluster | **NO CRED** (and container-scoped on k8s — R1: measures the homepage pod; plan keeps it off the fleet template) | — | (not placed) |

### B. Reuse-vs-dedicated reconciliation (ask 4)

The S&S "one dedicated item per concern" law and Scout C's observed reality
agree once **concern** is read as *the credential value's purpose*, not *the
consumer count*. The repo already ships both halves of the pattern:

- **Same value, new reader → new leg, NO mint.** Precedents:
  `cert-manager-solver-token` one item in 9 category files
  (Scout C C.6.1); `immich-analyze` key read by immich-analyze AND
  pictaria-immich (rows 16's evidence); warpgate mcp-key "one item, two
  readers" (`custom-values/gpu/prod-values.yaml:145-146`); the documented
  MCP-role items REUSING app DB items (`mcp-pg-*` = same UUID as the app's
  `-pg`, C.3). This is exactly the mailcow, mikrotik and lidarr rows — and the
  legitimate fast path for slskd/immich if the owner chooses it.
- **New value → dedicated item, consumer-suffixed name.** The repo already
  names this way: `grafana-mcp-token`, `homeassistant-mcp`,
  `pipecat-ha-voice-token`, `forgejo-mcp-readonly-token`, `argocd-mcp-media`.
  So every row where the DASHBOARD credential is a NEW app-side secret is a
  NEW item named `<service>-homepage` — a dashboard read-only key is its own
  item even where the app already has admin keys (grafana, slskd-readonly,
  immich-stats, jellyfin, ABS, paperless, karakeep, HA-viewer).
- **Over-shared items stay warned-about**: rows never point at the general
  admin item `f7b628ec…` ("do not unshare from here" is owner-recorded,
  `custom-values/gpu/prod-values.yaml:219-223` — the widget legs must not
  join it either).

Naming: `*-homepage` also extends the S&S trio law (`<service>`,
`<service>-db`, `<service>-sso`) with the dashboard-consumer suffix the fleet
already uses for mcp. All rows are bitwarden-login items (single-secret rows
park the value in the PASSWORD property, the established shape for API keys:
lidarr "API key (password field)", argocd-mcp, ntfy-publish-token). Store
semantics per Scout C C.5: the generic-k8s `eso_provider` leg emits per-entry
`sourceRef.storeRef` + the boilerplate quartet + `refreshInterval: 1h` +
`creationPolicy: Owner`.

### C. Use-location and cross-cluster notes (ask 3)

- **One vault, cross-cluster fetch is a non-issue** (Scout C C.3, re-verified:
  the bw-cli backend serves items by ID from every cluster's namespace-local
  stores; `custom-values/{media,home,gpu…}` files already reference identical
  UUIDs). The honest caveat rides along: one bw-cli outage strands every
  widget's refresh everywhere; existing Secrets survive until first rotation
  (`creationPolicy: Owner` + `refreshInterval: 1h`).
- **Where each credential is CONSUMED**: each homepage instance (hub + each
  `start.<cluster>`) renders its OWN widget-keys ExternalSecret from the items
  its cards reference — the same item ID can back the hub's card AND the app's
  home-cluster card (rows 1/14/15/16/22 are exactly the both-places rows).
  Per-category `bitwardenIds` blocks must match every sentinel 1:1 (C.2.4
  test-enforced law), so each new `*-homepage` key appears in every category
  file that gets a homepage seat — the duplication is what the generic-k8s
  leg-list generator collapses (C.6.3).
- **URL-vs-SSO interaction (matters to the mint plan, not the values)**: hub
  cards fetching media-cluster apps (rows 5/6/7/8/17/23) must NOT target the
  public `*.spencerslab.com` hosts — those ride the hub's default P1
  entrypoint+userAuth chain (R2 §A-P1), which a server-side widget fetch
  cannot pass. LAN/mesh URLs are the widget targets, proven shapes in-repo:
  the mikrotik exporter's direct `10.0.99.253`, and grafana's datasource
  `http://monitoring-kube-prometheus-prometheus.default:9090` for same-cluster
  service DNS. Cross-cluster LAN addressing is a plan-side choice (§F).
- **Grafana/HA/prometheus are monitoring/grow-cluster facts**: the hub header
  info widgets are per-instance config; the kubernetes info widget on a
  per-cluster homepage sees ONLY its own cluster (R1 §C cluster-wide list is
  that cluster's API) — fleet-wide health = the hub card + the Infra tab, and
  the hub's own credentials cover it.

### D. Web corroboration (ask 5 — only where R1 left the story soft)

1. **Proxmox token format** — `Authorization: PVEAPIToken=USER@REALM!TOKENID=SECRET`
   is the literal one-header value; token = id (username+realm+tokenname) +
   secret returned only at creation (pve.proxmox.com/wiki/Proxmox_VE_API;
   pve.proxmox.com/pve-docs/pveum-plain.html; vormox.com guide, fetched
   2026-12-30). R1's username/password key mapping (username=`user@realm!tid`,
   password=secret) is therefore the exact right storage shape.
2. **Mailcow API key location + read-only** — System → Configuration → Access
   → Administrators → API card → Add API key; header `X-API-Key`; the official
   Prometheus-exporter doc prescribes a READ-ONLY key (docs.mailcow.email
   `/manual-guides/mailcow-UI/u_e-mailcow_ui-api/` +
   `/third_party/prometheus_exporter/…`, fetched 2026-12-30) — confirms the
   exporter item and the widget want the SAME credential class, so row 18's
   reuse is sound.
3. **OPNsense** — no plugin needed for the core endpoints: API key+secret are
   per-user (System→Access→Users→edit→API keys; secret shown once), auth is
   HTTP Basic key-as-username; community integrations uniformly scope a
   read-only user for the same diagnostics endpoints the homepage widget
   documents (docs.opnsense.org/development/how-tos/api.html + integration
   READMEs, fetched 2026-12-30). OPNexus explicitly notes "no os-firewall
   plugin exists or is required" for the core API surface.
4. **Mikrotik REST** — RouterOS serves REST over HTTP Basic via the api/
   api-ssl (and newer dedicated `api-rest`) service, requires a user whose
   group grants the API policy; HTTPS is the documented posture
   (manual.mikrotik.com REST-API + help.mikrotik.com REST+API, fetched
   2026-12-30). The existing exporter user's `read`+`api` grants
   (`charts/exporter-mikrotik/values.yaml:122`) cover it; the owner-side
   check is the SERVICE enable + port choice on the router.
5. **Grafana Basic + admin stats** — the Admin HTTP API (`/api/admin/stats`)
   "requires Basic authentication and the Grafana user must have the Grafana
   server administrator permission" (grafana.com docs Admin HTTP API + API
   Reference, fetched 2026-12-30); service-account tokens authenticate via the
   API-key/Bearer paths the homepage widget never uses (R1 source-verified),
   and `[auth.basic] enabled=false` shuts the whole Basic path — the repo's
   current setting is therefore a hard blocker, not a soft one.
6. **Healthchecks keys** — project Settings → API access offers read-only and
   read-write project keys in the `X-Api-Key` header; the read-only key is the
   documented exporter/dashboard choice (healthchecks.io/docs/api +
   /docs/configuring_prometheus, fetched 2026-12-30). Row 13's spec matches.
7. **Your-Spotify** — widget key = the app's Public token (Settings→Account→
   Public token, use the part after `?token=`); the APP needs a Spotify dev
   app (client id/secret) with `<APP_URL>/api/oauth/spotify/callback`
   registered (docs.linuxserver.io/images/docker-your_spotify +
   getdashboard.dev/widgets/collection/yourspotify.html, fetched 2026-12-30) —
   row 10's two-layer split is correct: Spotify creds belong to the app's own
   future ES, not to homepage.

### Contradictions and how to weigh them

1. **Scout C's "qBittorrent creds = NEW owner mints" vs the `mediarium-qb`
   item existing**: both are true once the instance is named — the item
   exists for A qb (Mediarium's target), no item exists for THE HUB's qb. The
   row-5 spec resolves it by an owner URI-confirm instead of guessing; do not
   wire the hub card to `mediarium-qb` blindly.
2. **R1 §B's grafana "verify token story" open question is now CLOSED with a
   harder answer**: not a probe question — the deployed chart value disables
   Basic at the source (`services/monitoring/prod/values.yaml:190-191`).
   Weight the repo config over a live probe: the probe would just re-confirm.
3. **"many existing secrets" expectation vs measured reality**: the owner's
   suspicion is right for the MONITORING/NETWORK edge (mailcow, mikrotik,
   lidarr, searxng, HA-token-shape, immich-key-shape) and right that a
   substantial list is needed — the dashboard-read class specifically is
   almost unreferenced in Git because the fleet's BW items were minted for
   APPS (SSO/pg/mcp), not for a dashboard. 3 free re-wires + 5 no-cred rows
   vs ~14 mints is that split, quantified.
4. **slskd password-overloading** (`custom-values/media/prod-values.yaml:56`:
   "its password doubles as slskd api_key") means the row-8 reuse fast path
   also hands the dashboard the app's login password. Weight the dedicated
   read-only key higher than for the other rows.

### Implications for the plan

1. The generic-k8s `eso_provider` leg-list shape is validated end-to-end:
   every row above is exactly `{secretKey: HOMEPAGE_VAR_X, item: <id-key>,
   property: password|username, store: bitwarden-login}` — one ES per homepage
   instance rendered from a per-category leg list (R1 §D pattern), with the
   `bitwardenIds` keys added to `charts/homepage`'s map + each consuming
   category file (1:1 sentinel law).
2. Owner legs should be ONE batched runbook card ("mint these items, paste
   UUIDs here"), grouped by table row: 3 no-decision mints (paperless,
   sonarr, radarr), the dedicated-read-only set (slskd, immich, karakeep,
   jellyfin, ABS, HA, ntfy, grafana-if-kept, argocd, openweathermap), and the
   confirm-first set (pbs, opnsense, healthchecks, yourspotify, esphome, qb).
   Until an item lands, its leg can ship guarded-off: an unfilled sentinel is
   a documented NotReady-and-wait, or the plan omits the card row — the
   guard-shape choice is C.1-G's.
3. Two scope rulings feed directly from the plan-approval round: grafana
   widget keep-or-drop (needs a Basic-auth flip on the monitoring umbrella),
   and argocd per-cluster vs hub-only (base chart account addition + N token
   mints vs 1). Openweathermap can be de-minted by swapping to the keyless
   `openmeteo` widget (R1 §B) — recommend the plan carries both and the owner
   picks at card-populate time.
4. The plan should emit a `WIDGETS.md`-style populate checklist per instance
   (hub vs cluster): rows that are cluster-local wins (traefik, kubernetes —
   zero creds) go on EVERY instance's template first; credential rows land
   only where their item is referenced in that category's custom-values file.

### E. Owner action list (the card's deliverable)

**No action needed (already covered):** prometheus, traefik, search,
kubernetes, logo, datetime — no secrets anywhere.

**Free re-wires — existing items, add a leg, no new vault entries:**
mailcow (`082a5ebe`, read-only key), mikrotik (`87082494` — plus confirm the
REST service is enabled on 10.0.99.253), lidarr (`a72c6761`, calendar/*arr
integration).

**Mints to create in Bitwarden (item → generate where; ~10-15 min each,
following rows §A):**
1. `paperless-homepage` — Paperless admin UI token
2. `sonarr` — Settings→General API key (media cluster)
3. `radarr` — ditto (covers both 4K aliases)
4. `slskd-homepage` — read-only api key added to slskd.yml (chart edit + value)
5. `karakeep-homepage` — in-app API key
6. `immich-homepage` — admin UI key scoped `server.statistics`
7. `jellyfin-homepage` — admin UI API key
8. `audiobookshelf-homepage` — token from a read-only user's page
9. `homeassistant-homepage` — long-lived token from a Viewer user on grow's
   HA (dev instance: twin item in the dev vault set, only if dev gets a card)
10. `ntfy-homepage` — read-only `tk_` token via `ntfy token add` (owner exec
    leg; also pick the topic)
11. `proxmox` — PVEAuditor API token id+secret (Datacenter→API Tokens)
12. `openweathermap` — One Call 3.0 key (or accept the keyless openmeteo
    alternative and skip)
13. `argocd-homepage-hub` (+ per cluster later) — token for the new
    `homepage-bot` local account (base chart edit, then one token mint each)
14. `grafana-homepage` — ONLY if the owner keeps the widget: flip
    `auth.basic.enabled` true + create a local server-admin user (this is the
    one item with a config-posture cost — see §F ruling 2)

**Confirmations needed first (do these before the mints):**
- Does a **PBS** host exist (item 4 row), an **OPNsense** box (row 21), a
  **healthchecks** instance (row 13), an **ESPHome dashboard** + its URL/auth
  (row 11), and is **Your-Spotify** actually running anywhere (row 10)? The
  repo evidences NONE of these; the card lists all widgets.
- Which qBittorrent instance does `mediarium-qb`'s URI name; are hub qb
  WebUI creds worth reusing for row 5, or new items per instance?

**Posture rulings:**
- Grafana widget: enable Basic (chart edit) vs drop the widget (its numbers
  duplicate prometheus/kubernetes cards).
- ArgoCD widget scope: hub-only token vs per-cluster token fan (N mints).
- Calendar ical feeds: which tokenized .ics URLs (HA calendar shares are the
  in-ecosystem source; each becomes `calendar-ics-<name>`).

### F. Open questions (coord/owner)

1. Instance existence answers for §E's confirmations block — five widgets
   (pbs, opnsense, healthchecks, yourspotify, esphome) cannot proceed past
   spec without them.
2. Grafana keep-or-drop ruling (§E posture) — gates whether row 12's mint +
   an umbrella edit join this run's chunk set or a follow-up.
3. Whether the owner prefers the strict dedicated path (slskd/immich get
   `*-homepage` read-only keys) or the reuse fast path (existing items, fewer
   steps, broader-scope dashboard creds) — both are precedent-supported;
   this section recommends dedicated for both, matching the S&S law.
4. Hub-qb vs media-qb: `mediarium-qb` URI content is vault-side (not in Git);
   one owner look decides row 5's mint count (1 item vs 2).
5. Cross-cluster widget URL addressing for hub cards (LAN host vs per-cluster
   service names) is plan-side; no credential answer needed, but the mint
   runbook should be written AFTER the URL choice so per-cluster instances
   don't need creds they'll never reference.

RESULT
status: DONE
chunk: plan (research round R3)
files_changed: [.agents/plans/2026/2026-12-ad-538-feat-generic-k8s-homepage/RESEARCH.md (R3 section appended; R1/R2 untouched)]
commands_run: [git branch --show-current => pass (ad-538-… worktree, not main), greps over custom-values/ (19 files: bitwardenIds UUID census, *arr/jellyfin/qb/slskd/audiobookshelf/yourspotify/mailcow/grafana/ntfy/argocd/paperless/karakeep/immich/weather/passwd sweeps) => pass, greps over charts/ + services/ (homepageWidget* census = 0 set sites, secret-* ES templates: mailcow/mikrotik/mediarium-qb/homeassistant-mcp/grafana-mcp-token/karakeep/slskd/immich-analyze/argocd-mcp/secret-homepage, charts qbittorrent+jellyfin+home-assistant+prowlarr no-bitwardenIds headers, traefik api flags charts/traefik + charts/base/traefik-config.yaml, configmap-homepage.yaml widgets) => pass, reads EXPLORE.md §C/RESEARCH.md R1+R2 + STATE/CARD/DECISIONS/QUESTIONS/FRICTION => pass, websearch+corroboration: proxmox API-token format, mailcow API-key location/read-only, mikrotik REST enablement, opnsense per-user API keys (no plugin), healthchecks read-only key, grafana admin-stats Basic requirement, yourspotify public-token + app creds => pass (all fetched 2026-12-30)]
deviations: The ask listed web corroboration targets including "esphome native vs token" and "slskd API key config path" — both were answered from stronger sources than web: the slskd key path is proven in-repo (charts/slskd/templates/secret-slskd.yaml renders web.authentication.api_keys directly), and the esphome transport is source-verified in R1 (credentialed.js:121-126); the remaining esphome unknown (does the lab even run a dashboard) is unanswerable from either side, so it became a confirmation item §E instead.
friction: none material — shell compound-command limits avoided by using the grep tool per pattern; the 200-line grep-result cap forced a second pass on dev/gpu-ai custom-values files, no misses.
open_questions: (1) five widgets (pbs, opnsense, healthchecks, yourspotify, esphome) have zero repo evidence of their instances — owner confirmations gate their mints (§F.1); (2) grafana keep-or-drop posture ruling needed before row 12's umbrella edit + mint is scheduled (§F.2); (3) dedicated-vs-reuse call for slskd/immich dashboard keys (§F.3, recommendation: dedicated); (4) mediarium-qb URI target (§F.4).
next_suggested: coord records §E as the owner-legs list (batched runbook candidate) and proceeds to R4 (bjw-s app-template capability audit) per the in-series order; the plan then consumes §A as the widget-keys leg-list spec and §C's URL-vs-SSO constraint for the hub card shape.

## R4 — bjw-s app-template capability audit (owner-ordered final round)

Grounded 2026-12-30 on branch `ad-538-feat-generic-k8s-homepage` (verified via
`git branch --show-current`). Ask (card directive 3, owner standing question):
**can bjw-s app-template already handle the generic-k8s requirements, or
what should be borrowed?** Owner suspects not. Sources, strongest first: the
pinned chart's own source — `app-template-5.0.1.tgz` from the local helm
repository cache (digest `sha256:0ea7893a…` matches `charts/homepage/Chart.lock`,
extracted to `/tmp/opencode/at-5.0.1/`), read file-by-file and then RENDERED
through a requirement-by-requirement probe chart (`/tmp/opencode/r4-test/probe/`,
render evidence cited below); the current upstream `app-template-5.5.2.tgz` and
`5.4.0.tgz` pulled via OCI (`helm pull oci://ghcr.io/bjw-s-labs/helm/app-template`);
the bjw-s-labs/helm-charts GitHub Releases API (changelogs read 2026-12-30);
the live docs site (values-reference nav + app-template overview, "Last updated:
Dec 28, 2026"); and the repo's own tree (Chart.lock census, ANTI-HYBRID law in
`skills/cicd-helm-chart-creation/SKILL.md:306-320,504-507`, appset mechanics).
Paths written `common/…` are inside `app-template/charts/common/templates/…`
of the extracted trees.

**TL;DR**
1. **The answer is partial-yes, not full-no**: app-template 5.0.1 ALREADY renders
   every OBJECT CLASS the card's definition needs — N Ingresses, Gateway-API
   Routes (HTTPRoute/TCPRoute/UDPRoute/TLSRoute/GRPCRoute — native `route:` key,
   live in 5.0.1, not only upstream-new), PVCs (dynamic + `existingClaim` +
   `volumeName`/`storageClass:"-"` static bind), ConfigMaps/Secrets from values,
   RBAC/SA/NetworkPolicies, and **arbitrary CRDs via `rawResources`** — ESO
   ExternalSecrets, Traefik IngressRoutes, Traefik Middlewares and SeaweedFS
   PersistentVolumes all rendered correctly at 5.0.1 in the probe.
2. **What does NOT exist anywhere in upstream 5.x**: Traefik IngressRoute as a
   first-class class (only rawResources — verified grep: zero `traefik`/
   `ingressroute` hits in the 5.0.1 and 5.5.2 trees), any homepage-dashboard
   concept (zero `gethomepage` hits in both trees; docs values-reference has no
   such key), native ExternalSecrets BEFORE 5.2.0 (`externalSecrets:` top-level
   key exists only from common 5.2.0, 2026-09-16), and any cross-cluster/role
   semantics — those are generic-k8s's own definition layer.
3. **The repo's own pins are already split**: 57 charts on app-template 5.0.1,
   SIX on 5.4.0 (`warpgate`, `ntfy`, `litellm`, `pipecat`, `blackbox-exporter`,
   `wyoming-openai` Chart.locks) — the launch's "5.0.1 everywhere" is off by
   those six, and the 5.0.1↔5.4.0 spread is exactly the drift risk §C weighs.
4. **Composition answer**: generic-k8s should NOT rebuild or wrap the renderer —
   it should sit alongside app-template (sibling dep, no common, verified clean
   render) as the DEFINITION compiler, keeping app-template's own keys
   (`controllers`/`service`/`ingress`/`route`/`persistence`/`configMaps`/
   `secrets`/`rawResources`) as the workload + plain-Ingress + Gateway-API
   machinery; the second-dependency-pulls-common shape is a proven crash at
   5.0.1 (sprig `dig` type error in `common/lib/pod/_getOption.tpl:11`, fixed
   upstream only in common 5.4.0) and stays forbidden by ANTI-HYBRID anyway.

### 0. Version landscape (measured, not remembered)

| Fact | Evidence |
|---|---|
| Repo pins: app-template `5.0.1` × 57 charts, `5.4.0` × 6 charts (83 Chart.locks, 84 chart dirs) | Chart.lock census run this session (`name: app-template` → version counter) |
| Upstream latest: **5.5.2, published 2026-12-28** (common 5.5.2 same day); NO 6.x exists — full version list `5.5.2, 5.5.1, 5.4.0, 5.3.0, 5.2.1, 5.2.0, 5.1.0, 5.0.1, 5.0.0 … 0.1.0` | `~/.cache/helm/repository/bjw-s-labs-index.yaml` (fetched 2026-12-28) + GitHub Releases API (both read 2026-12-30) |
| app-template depends on `common` at its own version (5.0.1→common 5.0.1, bundled in the tgz) | `app-template/Chart.yaml:12-15` (pinned tree) |
| Feature timeline: `rawResources` pre-5.0, restructured to the `manifest:` wrapper key in **common 5.0.0** (breaking) — already the wrapper shape at the pinned 5.0.1 | common-5.0.0 release notes ("Restructured rawResources to use a manifest wrapper key") + `common/classes/_rawResource.tpl:7` reads `.object.manifest` |
| Gateway-API `route:` — present AT 5.0.1 (not upstream-new) | `common/loader/_generate.tpl:21` renders routes; `common/classes/_route.tpl` (5.0.1 tree); probe rendered HTTPRoute+TCPRoute from the pinned version |
| Native `externalSecrets:` (+ `defaultExternalSecretStoreRef`) — common **5.2.0** (2026-09-16); `referenceGrant` auto-generation on routes — common 5.1.0; `listenerSets`, `namespace`, Secret `data` keys — 5.2.0/5.5.1 | common-5.2.0 release notes ("Added support for ExternalSecret resources"); 5.1.0 notes; `app-template-5.5.2/values.schema.json` TOP-LEVEL keys vs the 5.0.1 list |
| The exact cross-chart loader bug reproduced below ("loader.generate failing when .Values is Helm's own Values type") — fixed in common **5.4.0** | common-5.4.0 release notes (Fixed bullet) |
| Upstream churn rate: 5.0.0 (2026-05-04) → 5.5.2 (2026-12-28), all minor/patch, no new major — kubeVersion still `>=1.28.0-0` at both pins | release dates from GitHub API; `app-template/Chart.yaml:18` both trees |

### 1. Object lists per release, and EXTEND-vs-REPLACE — native

Every resource family is an **identifier-keyed map**, default-enabled, `enabled:
false` to suppress, and the loader ranges the map keys (`render/_ingresses.tpl`,
`render/_pvcs.tpl`, `common/lib/*/enabled_*.tpl` — same pattern for
controllers/services/configMaps/secrets/route/rawResources). "N objects,
possibly zero, from a LIST in values" = N map entries; an absent/empty map key
renders nothing (probe: omitted `ingress` renders 0 Ingresses; `offbydefault`
entry with `enabled: false` suppressed, verified).

EXTEND works for map keys and dies for list entries — Helm deep-merges maps,
replaces lists:
- Probe overlay test: `-f values.yaml -f overlay.yaml` ADDED a third ingress
  entry (`extra-third`) while preserving `lan`+`public`, and re-pointed
  `global.clusterName` — rendered exactly that (§8 of the render evidence).
  This is the same merge semantics the repo's per-app values blocks use today
  (Scout B B.4: gpu re-points `langflow.app-template.persistence.knowledge.existingClaim`
  per cluster, `services/gpu/prod/values.yaml:1579-1583`).
- Consequence for the design: keep every extendable surface a MAP (identifiers,
  annotations, labels); anything modelled as a LIST (`hosts[].paths[]`,
  `rules[]`, `globalMounts[]`, `parentRefs[]`) is replace-wholesale from any
  downstream override.
- Multi-deploy is already solved repo-side: the `charts:` map + `chart:`
  override key deploys one chart N times per cluster (`external-secrets-bitwarden`
  + `external-secrets-bitwarden-kube-system`, `services/proxy-local/prod/values.yaml:38-43`,
  consumed at `charts/base/templates/appset-charts.yaml:30-32,91`), so a
  generic-k8s definition used "multiple times per chart" rides that pattern,
  no app-template feature needed.

### 2. Gateway leg — Ingress YES, IngressRoute NO (rawResources only), Gateway API YES

- **networking v1 Ingress**: native. The class is hard-wired to
  `networking.k8s.io/v1` (`common/classes/_ingress.tpl:19-20` at BOTH pins;
  no type switch exists — the "type: ingress" question resolves to
  ingress-vs-route being two SEPARATE top-level keys, `ingress:` and `route:`).
  Per-entry `className` → `spec.ingressClassName` ✓ (probe rendered
  `className: traefik`); per-entry `annotations`/`labels` maps with arbitrary
  keys and **`tpl` applied to values** (`_ingress.tpl:26,31`) — the probe
  carried `traefik.ingress.kubernetes.io/router.entrypoints|middlewares`,
  `cert-manager.io/cluster-issuer` and the external-dns LABEL cleanly
  (render1: `start.gpu.spencerslab.com` ingress with full middleware-chain
  annotation); `tls[].secretName/hosts` templated ✓ (`cluster-wildcard-cert`
  vs `wildcard-cert` both render — the cert switch is a values key).
- **Traefik IngressRoute / Middleware CRDs**: NOT supported natively at any
  5.x (grep `traefik|ingressroute` over both trees: zero template hits;
  docs values-reference has no such key). They render via `rawResources` —
  probe rendered the LAN route with the P2 priority-100 `match` expression
  and a redirect Middleware verbatim (§-below render1). Caveats vs the
  first-class classes: no service-identifier auto-resolution (backend name
  must be written out, or tpl'd), no schema validation of spec content (that
  is both the flexibility and the risk), and `manifest.metadata.name` is
  IGNORED — the object name comes from the common naming rules
  (`<fullname>-<identifier>` when several entries, `forceRename` for exact
  names, `common/lib/common/_determineResourceNameFromValues.tpl`) — verified:
  `lan-ingressroute` with `forceRename: start-local` rendered `start-local`,
  while the unnamed `widget-keys-eso` rendered as
  `probe-homepage-widget-keys-eso`.
- **Gateway API**: native `route:` key at 5.0.1 — kinds GRPC/HTTP/TCP/TLS/UDP
  (`common/lib/routes/_validate.tpl:28-31`), `hostnames`/`parentRefs`
  (name/namespace/sectionName/port)/`rules` with `backendRefs` by service
  identifier or name, matches/filters/timeouts pass-through, and apiVersion
  auto-selection v1alpha2→v1beta1→v1 from `Capabilities.APIVersions`
  (`_route.tpl:10-16`). Probe: default render was `gateway.networking.k8s.io/v1alpha2`;
  with `--api-versions gateway.networking.k8s.io/v1/HTTPRoute` the SAME values
  rendered `…/v1` (and `v1beta1/TCPRoute` when declared). ArgoCD passes the
  cluster's discovered API versions into its helm render, so the lab's
  gateway-api-crds 1.2.5 clusters (which serve HTTPRoute v1) get v1 — worth a
  plan-time render check rather than a values workaround. This makes the
  repo's one hand-rolled TCPRoute (`charts/forgejo/values.yaml:252-261`,
  inside the upstream FORGEJO chart's own `tcpRoute:` block, not app-template)
  replaceable by the generic `route:` key in any generic-k8s HTTPRoute/TCPRoute
  leg. `referenceGrant` is 5.1.0+ only — at 5.0.1 cross-namespace route refs
  need the grant as a rawResource (all lab routes are same-ns today).
- **Host composition (clusterBase vs serviceName) in values alone**: YES —
  hosts are `tpl`'d, but in **app-template's own `.Values` scope** (§6 for the
  boundary). The probe composed `start.{{ .Values.global.clusterName }}.{{
  .Values.global.domain }}` and both the cluster-scoped and public docs from
  keys placed INSIDE the `app-template:` subtree. Out of the box the appset
  feeds `domain`/`clusterName` as TOP-LEVEL chart values
  (`charts/base/templates/appset-charts.yaml:83-91` parameters block) —
  invisible there. Two proven repo mechanics close it: dotted helm parameters
  (the appset already sets `k8s-monitoring.cluster.name` — same file :93-95)
  so per-app `app-template.global.domain` parameters can be added; and/or
  custom-values files carrying an `app-template:` block (deep-merged via the
  valueFiles/valuesObject chain, appset-charts.yaml:98-126). It is expressible
  in values — but only after a one-line appset-parameters or custom-values
  convention change; the default injection point does NOT reach the tpl scope.

### 3. PVC leg — claims render, PVs don't; the repo ban is a choice, and it survives

- What `persistence.<id>` renders at 5.0.1 (schema oneOf list, `values.schema.json`
  + probe): `existingClaim` (consume-only, no object emitted — verified: no PVC
  in render1 for the `config:` entry), dynamic `persistentVolumeClaim` with
  `accessMode`/`size`/`storageClass` (the literal `"-"` renders
  `storageClassName: ""` — verified in the static-binding render)/`volumeName`
  (static bind ✓)/`retain` → `helm.sh/resource-policy: keep` annotation ✓/
  `dataSource`/`dataSourceRef`; plus `configMap`, `secret`, `nfs`, `emptyDir`,
  `ephemeral`, `hostPath`, `image`, and `custom` (raw volumeSpec pass-through).
  The probe bound `media-shared` (claim, storageClass "", volumeName media-pv)
  to a `rawResources`-rendered SeaweedFS CSI PersistentVolume with the full
  volumeAttributes block — i.e. **the whole B.3 shared pair IS expressible at
  5.0.1: PV via rawResources, claim via persistence**.
- Namespace: the class pins `metadata.namespace: {{ .Release.Namespace }}`
  (`_pvc.tpl:40`) — fine repo-wide because the appset sets each child release's
  namespace (chart-entry `namespace:` knob), but it removes the option the
  hand-written idiom has of naming a namespace different from the release's.
- **The repo ban — verified wording**: `charts/ntfy/values.yaml:232-235`
  ("consumed through `existingClaim` — never the library `type:
  persistentVolumeClaim` render") + `templates/pvc-ntfy-default.yaml:1-9`
  (why: static name survives renames, deploy-time namespace, explicit class) +
  ANTI-HYBRID bullet `skills/cicd-helm-chart-creation/SKILL.md:504-507`
  ("0/75 charts carry … the library `type: persistentVolumeClaim` + `size:` PVC
  render"). Measured: upstream DOES render exactly that object (probe), so the
  ban is a repo-policy choice, not a capability gap. **Satisfiable with
  upstream mechanics**: keep hand-written `pvc-*.yaml` parent templates
  (the universal idiom) and consume via `existingClaim` — that is what all 57
  app-template charts do today; a generic-k8s `pvc: default|shared` leg must
  therefore emit the CLAIM via its own templates (or rawResources) to honour
  the ban, while `existingClaim` consumption and the mount side (`globalMounts`/
  `advancedMounts`, `subPath` templated) are pure borrows. Note the ban's
  stated rationale does NOT cover rawResources-rendered PVCs; the plan should
  say so explicitly if the shared-pair half goes that route, or keep the
  existing hand-written PV+PVC templates (infra pattern) and have generic-k8s
  only wire `volumeName` references.

### 4. ESO leg — rawResources today, native from 5.2.0

- At the 5.0.1 pin there is **no ExternalSecret concept** (not in the loader
  list, not in the schema). The rawResources form passes the whole `spec`
  through verbatim, so Scout C's exact shape-A idiom — per-entry
  `sourceRef.storeRef` + `remoteRef` + the boilerplate quartet
  `conversionStrategy/decodingStrategy/metadataPolicy` + `refreshInterval: 1h`
  + `creationPolicy: Owner` (the live form in
  `charts/homepage/templates/secret-homepage.yaml:10-24`) — lands
  byte-identical through a `rawResources.<id>.manifest` entry; the probe
  rendered an ESO with a templated item-key leg that way (render1).
  `rawResources` survives the schema: `manifest` requires only
  apiVersion+kind, `additionalProperties: true` below (`values.schema.json`
  rawResources block) — the probe's full ESO/IngressRoute/Middleware/PV specs
  all validated. Survives Renovate: rawResources content is inert values YAML;
  the repo's pin-tracking managers (regex "Update Charts" pair managers +
  built-in helmv3 for Chart.yaml deps; no app-template hold in renovate.json)
  never parse inside it, and image pins nested in a manifest remain the
  helm-values manager's reach like any other values tag.
- Upstream ≥5.2.0 has native `externalSecrets:` — full ESO surface
  (`data`/`dataFrom`/`target`/`refreshInterval`/`refreshPolicy`/`syncWindows`/
  `secretStoreRef` + chart-wide `defaultExternalSecretStoreRef`; 5.5.2 schema
  read). Probe against 5.5.2: `data`/`dataFrom`/`target` pass through
  verbatim (`classes/_externalSecret.tpl:60-64` toYaml), so the repo's exact
  per-entry `sourceRef.storeRef` + `remoteRef.{key,property}` shape — which
  the native validator demands for entry-level store placement (my first
  attempt placing storeRef under `remoteRef` failed with an error naming the
  `data[n].sourceRef.storeRef` path) — lands unchanged. Adopting it is an
  upgrade decision, not a rewrite: same objects, schema-validated instead of
  raw.

### 5. Annotation library — upstream has nothing (verified); three workable shapes

- Zero `gethomepage|homepage` references in the 5.0.1 or 5.5.2 trees, no such
  docs key — the "there is none" premise is CONFIRMED with citations.
- No native mechanism injects annotation maps across objects — but three
  mechanics carry the snippets, all upstream-sanctioned:
  1. **values-side pre-computation**: `ingress.<id>.annotations` is an
     arbitrary map, values are `tpl`'d (`_ingress.tpl:31`) — a service chart
     can spell the full `gethomepage.dev/*` set there; the leg-list generator
     then just fills those keys from `homepage:` sub-keys (this repo's
     19-key map already IS such a shape, EXPLORE §D.4).
  2. **parent-side named-template library**: a `type: library` dep (Helm
     library charts are explicitly "include this chart as a dependency" —
     common README) exposes `define "gk.homepage-annotations"` to the parent's
     own templates; nothing in `charts/` is a library chart today (measured:
     zero `type: library`), so this would be the repo's first — legal Helm,
     new idiom.
  3. **generic-k8s sibling templates** (recommended home): since the objects
     needing homepage annotations are either app-template Ingresses (shape 1
     covers) or generic-k8s-rendered IngressRoutes/Ingresses (its own
     templates compose the block), the annotation library can be plain
     `_helper.tpl` files inside generic-k8s — no library chart needed.

### 6. Cross-cluster / role behaviour and the values boundary

- **Subchart reachability law holds** (repo-verified, upstream-normal):
  app-template's templates see only the `app-template:` subtree + its own
  chart values; the parent's top-level `domain`/`clusterName` (appset
  parameters) are invisible — exactly the recorded workaround in
  `charts/homepage/values.yaml:49-53` ("app-template tpl's env in its own
  .Values scope, where the top-level domain is invisible") and the
  ANTI-HYBRID gotcha (`SKILL.md:299-305`, searxng's empty-base-URL live
  example). app-template provides NO cross-subchart injection hook beyond
  that boundary; the two closing mechanics are in §2 (dotted parameters /
  custom-values nesting under `app-template:`).
- **Global propagation inside app-template's own scope**: `global.nameOverride`/
  `fullnameOverride` (→ the `&chartName` anchor trick across all charts,
  Scout B B.4), `global.labels`/`global.annotations` (chart-wide, applied to
  every object incl. rawResources — verified: probe's `app.game` label and
  `owner` annotation landed on the PV/ESO/Ingress),
  `global.propagateGlobalMetadataToPods`, `createDefaultServiceAccount`,
  `alwaysAppendIdentifierToResourceName`.
- **"Consume a SECOND values file per deployment"**: not an app-template
  feature and not needed — the layering already exists at the Application
  level: the chart-appset gives each child `valueFiles` (chart `values.yaml`
  + per-app customValuesUrl, `appset-charts.yaml:98-103`) plus a deep-merged
  `valuesObject` (per-app annotation customValues → service-wide → base,
  merge precedence documented at :105-116). custom-values therefore reach
  ANY key — including inside the `app-template:` subtree — as long as the
  nesting is written that way (the gpu langflow per-cluster existingClaim
  re-point is the live precedent). Requirement satisfied by repo machinery,
  no upstream change.
- Role/`local` flag semantics: nothing upstream models them; they are the
  generic-k8s definition vocabulary (§B verdict).

### 7. Precedents and the sibling-dependency mechanics (rendered, not assumed)

- **bjw-s' own stance**: app-template is "a ready-to-use wrapper that uses the
  resource rendering functions of the Common Library" (docs overview); the
  library is published FOR third-party chart use ("Include this chart as a
  dependency" — common README, both pins), while app-template's README points
  at the same common values file as the config surface. There is no upstream
  "don't extend" ban — the ban is this repo's: **ANTI-HYBRID**
  (`SKILL.md:306-320`: parent-side `templates/common.yaml` calling the loader
  = 0/75 charts; workload keys at chart root = 0/75; the cf-133 C04 precedent
  settled the outcome). So "could generic-k8s BE a common-loader chart" —
  upstream: yes, that's what app-template itself is; repo law: no.
- **Dual-dep prior art exists**: `charts/postiz` = [app-template, temporal],
  `charts/warpgate` = [warpgate, app-template] (the owner-confirmed D-S/A-Q22
  two-dep pairing, `charts/warpgate/Chart.yaml:33-40`); `charts/erp-next`
  wraps the upstream erpnext chart + hand-written templates (NOT an
  app-template chart — earlier framing corrected: its only dep is
  `erpnext 8.0.98`).
- **Sibling render tests** (probe charts this session):
  - parent [app-template 5.0.1 + dep-less sibling with its own templates] →
    clean (both trees rendered; render3). This is the safe generic-k8s shape.
  - parent [app-template 5.0.1 + sibling bundling its OWN app-template copy
    calling the loader] → **fails**: Helm hoists/dedups the duplicate dep and
    the loader runs the top-level copy against the sibling's context →
    `dig: interface conversion: interface {} is chartutil.Values, not
    map[string]interface{}` (`common/lib/pod/_getOption.tpl:11` — the exact
    bug common-5.4.0's notes later fixed). At 5.5.2 the same shape fails
    differently (`_namespace.tpl` nil-pointer — the sibling's values never
    got common's defaults). Verdict: never depend on a second app-template;
    if anything needs the library, depend on `common` DIRECTLY at the exact
    version app-template bundles (parentb/parentc rendered clean at matched
    versions) — but ANTI-HYBRID forecloses that anyway.
  - version-SKEWED direct-common sibling (5.5.2 + 5.4.0) rendered in the test,
    but with two compiled copies of same-named defines the effective library
    is path-order-dependent — silent, unsafe. Another reason the dep-less
    sibling wins.
- **Name collisions**: none material — app-template prefixes everything from
  `global.nameOverride`/release name, and a dep-less generic-k8s names its
  objects in its own templates (repo idiom already lives alongside:
  `charts/homepage` renders 4 parent-object templates next to app-template).
  Dependency render ORDER inside app-template is fixed (loader/_generate.tpl:
  pvcs → SA → configMaps → controllers → services → ingresses → monitors →
  routes → secrets → netpol → rawResources → rbac); cross-chart order is moot
  under ArgoCD (kind-ordered apply), and `existingClaim` references to
  parent-rendered PVCs already work repo-wide today.

### A. Capability matrix

| # | Requirement | app-template 5.0.1 (pinned) | Gap | Workaround with upstream mechanics? |
|---|---|---|---|---|
| 1a | N gateways/PVCs/ESs per release from values maps (possibly empty) | YES — every class is an enabled-by-default identifier map | none | native |
| 1b | Consumers EXTEND (not replace) those maps | YES for map keys (deep merge; overlay verified); NO for list fields (replace) | lists un-appendable | design maps, not lists (native) |
| 1c | Same chart deployed N times | repo mechanism, not app-template: `charts:` + `chart:` override | none | native repo pattern |
| 2a | networking v1 Ingress, className, per-entry annotations/labels, tls secretName, tpl hosts | YES (probe full-shape render) | none | native |
| 2b | Traefik IngressRoute CRD | NO class; rawResources renders it | no validation, no service auto-ref, name via forceRename | YES (verified render) |
| 2c | Gateway API HTTPRoute | YES native `route:` (5 kinds, apiVersion auto-select incl. v1 via Capabilities) | ReferenceGrant 5.1.0+ (cross-ns only; lab is same-ns) | native |
| 2d | clusterBase/serviceName host composition | expressible via tpl — but tpl scope = app-template subtree; top-level `domain` invisible | injection convention | YES: dotted appset parameters (`app-template.global.*`) or custom-values nesting — both already repo patterns |
| 3a | static pre-named PVC render | YES mechanically (persistence pvc + forceRename + storageClass ""/'-') — repo BAN makes it policy-off (0/75) | ban rationale stands (rename-survival, ns) | YES: keep hand-written templates + `existingClaim` (universal idiom, verified) |
| 3b | SeaweedFS PV+PVC pair | PV: NO class; PVC side native (`volumeName`+`storageClass: "-"` verified) | PV only via rawResources | YES (verified pair render) |
| 3c | existingClaim consumption | YES (mount, no object emitted) | none | native |
| 4a | ExternalSecret native | NO at 5.0.1; native `externalSecrets:` from 5.2.0 (verified at 5.5.2) | pin gap | rawResources NOW (schema-clean, verified); native on pin bump |
| 4b | rawResources survives schema + Renovate | YES both (manifest additionalProperties true; managers never parse inside) | none | native |
| 4c | values-driven Secret vs ESO distinction | both exist: `secrets:` renders real Secrets from stringData; ESO = rawResources/native | none | native |
| 5 | homepage annotation library | NONE upstream (verified zero references at both pins) | the whole feature is generic-k8s-side | YES three ways: annotations maps (tpl'd), parent-side helpers in generic-k8s, or a first type:library dep |
| 6a | global propagation inside the subtree | nameOverride/fullnameOverride/labels/annotations/… | none | native |
| 6b | second values file per deployment | not app-template's job — repo appset layers valueFiles + valuesObject INTO every child subtree incl. app-template's | none | native repo machinery |
| 6c | cross-cluster/role/local semantics | NONE — no concept | definition vocabulary | generic-k8s's own layer |
| 7 | generic-k8s as app-template SIBLING dep | renders cleanly when dep-less (verified); crashes if it drags its own app-template/common (verified at 5.0.1 and 5.5.2; upstream fixed the 5.0.1 variant at 5.4.0; ANTI-HYBRID forbids the loader shape regardless) | version-skew silent hazard | sibling WITHOUT common dep = zero-risk shape |

### B. Verdict on the owner's question

**Partial-yes with listed reuse — not full-no, not "just use app-template".**
The owner's suspicion ("can't handle this") is right about the DEFINITION
LAYER — Traefik CRDs as first-class, homepage annotations, roles/local/cross-
cluster semantics, the per-cluster host convention, the ESO leg-list generator:
none of that exists upstream and none of it will be accepted upstream (opinion
limit). It is WRONG about the OBJECT layer — app-template 5.0.1 already renders
every K8s object class the card's definition would ever emit (workload, N
services, N Ingresses, N Gateway-API routes, N claims, N configmaps/secrets,
N RBAC, and N arbitrary CRDs through rawResources, all map-mergeable and
tpl-able), which is exactly why generic-k8s must not re-implement them.
**WHAT TO BORROW (concrete keys):** `controllers`/`service` (incl. `type:
ExternalName` for the hub's cross-cluster services), `ingress` for the plain
networking-v1 leg (className/annotations/tpl-hosts cover P2/P3 chain strings,
cert and DNS label switches), `route` for any Gateway-API leg, `persistence
… existingClaim`/`globalMounts`/`advancedMounts` (+ `type: custom` when a
volume source surprises you), `configMaps`/`secrets` (values-driven homepage
config files replace the static `configmap-homepage.yaml` half of the ask),
`rawResources` for ESO/IngressRoute/Middleware/PV at today's pin, `global.nameOverride`
naming, `forceRename`/`prefix`/`suffix`, and the `enabled: false` toggle idiom.
**WHAT TO BUILD (generic-k8s's honest scope):** the definition vocabulary (roles,
`gateway/pvc/eso` legs, sso enum from R2 §E, homepage annotation composer) as
(a) a documented values compiler the service charts' `app-template:` blocks
already express, plus (b) a dep-less sibling chart with parent-side templates
for what the ban keeps outside app-template (static-named claims/legacy shapes)
and for leg-list → rawResources/native-externalSecrets composition. Do NOT
adopt: a common-loader generic-k8s (ANTI-HYBRID + measured breakage), or a
wrapper-around-app-template (impossible shape — the app-template chart's
render is fixed to its own values subtree).

### C. Risk notes

1. **5.0.1 pin vs 5.5.2 upstream.** Features the design might want are
   version-gated: native externalSecrets + defaultExternalSecretStoreRef
   (5.2.0), route referenceGrant (5.1.0), listenerSets/namespace (5.2.x/5.5.x),
   recursive `templateEvaluation` (5.3.0), many-object render perf (5.4.0 —
   directly relevant to N-gateway fan-outs), loader robustness (5.4.0). The
   repo is ALREADY split 57×5.0.1 / 6×5.4.0, so a pin bump is a Renovate-lane
   sweep across 63 Chart.yamls, not a single edit — plan either (a) designs
   against 5.0.1 capabilities only (rawResources carries the ESO leg; the
   probe proved it), or (b) schedules the bump as its own chunk with the
   `helm lint/template` per-chart validation sweep. Don't let generic-k8s
   depend on ≥5.2 keys without doing (b) first.
2. **ANTI-HYBRID law.** The loader-chart shapes are repo-forbidden (0/75,
   cf-133 precedent) and the sibling-duplicate-common shapes are measurably
   fragile (version-skew = silent, app-template-duplicate = hard crash). A
   dep-less sibling chart is the only composition that is simultaneously
   lawful, proven clean, and collision-free.
3. **rawResources naming gotcha.** `metadata.name` inside the manifest is
   ignored — forgetting `forceRename` on cross-referenced objects (PV ↔
   `volumeName`, ES ↔ app `envFrom` names) yields `<fullname>-<identifier>`
   names that break hand-written references. Plan validations should grep for
   rawResources entries whose consumers use literal names.
4. **tpl scope trap** — the searxng empty-`SEARXNG_BASE_URL` incident is the
   standing warning: any host/DSN tpl string must reference keys that exist
   INSIDE the app-template subtree; a `{{ .Values.domain }}` written against
   the chart's top level renders EMPTY, silently.
5. **Helm/kube floors**: app-template 5.0.x declares `kubeVersion >=1.28`
   (Chart.yaml:18; the 5.0.0 notes raised the floor to 1.31 for the common
   library) and the k3s fleet is comfortably above; ArgoCD's helm ≥3.18 is a
   release-notes requirement of common 5.0.0 — worth confirming the ArgoCD
   image's helm minor during Initial Deployment, not a blocker today given the
   fleet already runs 5.0.1 charts in production.
6. **Schema strictness cuts both ways**: the probe's shorthand keys failed
   loudly (good — leg-list generators must emit the exact 5.0.1 shapes), but
   rawResources skips ALL validation for the riskiest objects (ESO/IngressRoute):
   spec typos surface only at cluster apply. Plan AC should include
   `helm template` greps for every rawResources-rendered kind.

### Contradictions and how to weigh them

1. **Launch brief vs measurement** — "repo pins 5.0.1 everywhere": six charts
   are on 5.4.0 (lock census). Weigh the locks; the brief's capability framing
   ("rawResources escape hatch") is correct and was verified at the pin.
2. **"app-template is opinionated, library chart is internal" vs upstream docs**:
   the common library README explicitly INVITES dependency use ("Include this
   chart as a dependency"); the internal/external split the brief recalls is
   the repo's ANTI-HYBRID law, not bjw-s'. Weigh both: upstream permits the
   loader shape, the repo forbids it — the repo law governs.
3. **"pvc leg can't be done natively" (per the ban's shorthand) vs the probe**:
   it CAN (forceRename + "-" + volumeName render) — the ban exists for
   data-survival/naming reasons the plan should carry forward, not because of
   a capability gap. Weigh: keep the hand-written idiom, borrow everything else.
4. Docs sub-pages (rawResources/route) 404'd from the old site paths this
   session; the values-reference nav (retrieved) enumerates them — treat the
   tarball sources as canonical (they are what renders), the docs as map.

### Implications for the plan

1. Composition call (the card's architecture sentence): generic-k8s as a
   **dep-less sibling chart + an app-template-values convention**, both fed by
   one definition block per deployment; NOT a wrapper or loader chart. Service
   charts keep the single `app-template:` dep and gain `generic-k8s:` as a
   second dep only where definitions need parent-rendered objects.
2. The plan's object vocabulary should cite §A's matrix rows as native-vs-build
   per leg; the ESO leg ships as rawResources at today's pins (C.1 choice (a))
   with the native-key migration named as an upgrade-follow-up card.
3. Add to the validation Commands: the sibling-shape render test (two-dep chart
   template lint) and the rawResources forceRename/name grep from §C.3.

### Open questions

1. Does the owner want the app-template pin bump (5.0.1→≥5.2.0, repo-wide
   Renovate sweep) inside this ticket, or generic-k8s on rawResources-only ESO
   with a follow-up dep card? (§C.1 — plan-shaped, one-line owner ruling.)
2. Should generic-k8s expose the Gateway-API route leg at all in v1 (nothing in
   the fleet uses HTTPRoute today; TCPRoute exists only inside the forgejo
   subchart's own block) — carry the native `route:` key in the definition
   vocabulary as a dormant value, or omit the leg until a real consumer lands?
   (Card's "gateway (currently all ingress)" line reads as dormant-yes.)
3. First `type: library` chart in the repo (§5.2) — only needed if the plan
   wants annotation snippets shared with the umbrella `services/*` templates
   too; otherwise plain `_helpers.tpl` inside generic-k8s suffices (§5.3).

RESULT
status: DONE
chunk: plan (research round R4)
files_changed: [.agents/plans/2026/2026-12-ad-538-feat-generic-k8s-homepage/RESEARCH.md (R4 section appended; R1/R2/R3 untouched)]
commands_run: [git branch --show-current => pass (ad-538-… worktree, not main), Chart.lock version census (57×5.0.1, 6×5.4.0) => pass, tar-extract pinned app-template-5.0.1.tgz from ~/.cache/helm/repository => pass, reads of Chart.yaml/READMEs/values.schema.json/classes/_ingress.tpl/_pvc.tpl/_route.tpl/_rawResource.tpl/render/*/_validate.tpl/_names.tpl/_getOption.tpl/_valuesToObject.tpl/_determineResourceNameFromValues.tpl => pass, grep traefik|gethomepage|external-secret over 5.0.1 tree => pass (0 hits), helm template probe chart (N ingress/route/pvc/rawResources/secrets/rbac shapes, overlay EXTEND test, --api-versions v1 test) => pass (renders verified), helm pull oci ghcr app-template 5.5.2+5.4.0 + schema/render census (externalSecrets/listenerSets/namespace keys) => pass, probe re-rendered against 5.5.2 incl. native externalSecrets sourceRef leg => pass, sibling-dependency collision tests: dep-less clean; nested app-template copy FAILS 5.0.1 (dig type error) and 5.5.2 (namespace nil); matched direct-common OK; skewed common versions renders but unsafe => pass, helm dep up + helm template charts/homepage (7 objects: workload+ES+2 CM+RBAC) => pass, GH Releases API + helm repo index + docs values-reference nav (externalSecrets/route/rawResources present; no 6.x) => pass, renovate.json manager census (no app-template hold; regex chart managers; config:recommended) => pass, appset-charts.yaml parameters/valueFiles/valuesObject merge-chain reads => pass]
deviations: Primary grounding was the on-disk pinned source + live renders rather than web docs (web used to confirm version landscape and upstream stance only) — stronger than the ask assumed. Corrected two premises the launch carried: "5.0.1 everywhere" (6 charts on 5.4.0) and the erp-next wrapper framing (erp-next wraps the upstream erpnext chart, not app-template; postiz/warpgate are the true dual-dep priors). The ask said "gateway leg: ingress TYPE support" — there is no type switch; ingress and route are separate top-level keys (reported as found).
friction: webfetch on docs.bjw-s.dev values sub-pages returned transport errors/404s (the site is behind an intermittently-proxying client here) — resolved by fetching the docs root successfully once (nav confirms every values key) and citing the tarball sources as canonical instead; the GitHub search API returned 0 hits for ingress-route issues (search_type lexical — treated as absence-of-evidence, the tree grep is the evidence of record).
open_questions: (1) pin-bump ruling inside this ticket vs rawResources-ESO now + dep-lane follow-up (§C.1); (2) route leg dormant-in-v1 vs omit (§Open 2); (3) whether a first type:library dep is wanted for the annotation library (§Open 3).
next_suggested: planner composes generic-k8s as a DEP-LESS SIBLING chart plus the app-template-values convention (borrow controllers/service/ingress/route/persistence-existingClaim/configMaps/rawResources; build only the definition vocabulary + role switches + the homepage annotation composer) — NOT a standalone re-renderer and NOT a common-loader chart.
