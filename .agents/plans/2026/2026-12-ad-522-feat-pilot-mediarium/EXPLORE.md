# Exploration — AD-522: Pilot Mediarium on the media cluster

Ask: ground the current media-cluster setup (charts, `services/media`,
proxy values, arr/download wiring, storage, Keycloak OIDC, monitoring)
so planning can wire Mediarium in alongside the existing arr stack
without disturbing it. Read-only only: repo reads + `readonly-media-kubernetes`
probes, 2026-12-27. Branch verified `ad-522-feat-pilot-mediarium`
(`git branch --show-current`), not `main`, so this file is written here.

## Verdict in one paragraph

There is **no Mediarium anywhere** in the repo (see §10), **no SABnzbd
deployment**, and **qBittorrent is not on the media cluster at all** — it
lives on `proxy-local`. The media cluster is a single-node k3s named
`media` where **everything runs in namespace `default`**. Media services
reach the cluster through **two different wiring paths** (umbrella
dependencies in `services/media/prod/Chart.yaml` vs. `charts:` entries
fanned out by `charts/base`), share one static SeaweedFS `media` RWX
PVC mounted at `/media/`, and are exposed via a media-cluster Ingress
plus a two-hop proxy (`proxy-local` hub → `proxy-remote` public edge).
The closest precedents for a new media app are `charts/prowlarr`
(app-template, no secrets) and `charts/mediamanager` (app-template +
ExternalSecret + Keycloak OIDC + CNPG).

## 1. Media-cluster identity and how to inspect it

- Cluster name / `clusterName` value: **`media`** — proven by the live
  node and by render tests, e.g.
  `tests/services/media-lidarr-betanin-mount.sh:45`
  (`--set domain=spencerslab.com --set clusterName=media`).
  Domain: `spencerslab.com` (ArgoCD-injected `domain`/`clusterName`
  parameters in `services/media/prod/templates/appset.yaml:89-92`).
- Live node (via `readonly-media-kubernetes` `resources_list`
  `v1/Node`): **one node only** — `Name: media`, `10.0.77.9`,
  `v1.37.1+k3s1`, openSUSE MicroOS, roles
  `control-plane,etcd,master`. Single-node, so RWO `local-path` PVCs
  are fine and there is no second node to worry about.
- Live namespaces (`namespaces_list`): only `default`, `kube-system`,
  `kube-public`, `kube-node-lease`, `system-upgrade`. **There is no
  per-app namespace**: every ArgoCD `charts:` entry in
  `services/media/prod/values.yaml:9-73` sets `namespace: default`,
  and `services/media/prod/templates/appset.yaml:33` defaults the
  umbrella destination namespace to `default`. A Mediarium pilot
  should also land in `default` (name prefix `media-mediarium`).
- MCP server: **`readonly-media-kubernetes`** (read-only tier; the
  `admin-media-kubernetes` twin exists in the machine-global fleet
  but is denied to this role and was never used). It is defined in
  the machine-local `~/.config/opencode/opencode.json`, **not** in
  the version-controlled `.opencode/opencode.jsonc` (that file only
  carries the dev-cluster, home-wuulf and forgejo servers — see its
  header comment). Prior plans cite the same server, e.g.
  `.agents/plans/2026-09-20-feat-add-music-stack-to-media.md:42`.
- Call shapes that worked (Code Mode, `tools["readonly-media-kubernetes"]`):
  `namespaces_list({limit})`,
  `resources_list({apiVersion, kind, namespace, limit})`,
  `resources_get({apiVersion, kind, name, namespace})`.
  Gotchas measured live:
  - `resources_list` returns a **table projection**
    `{columns, items:[{Name, Status, ...}]}` with capitalised keys
    and no `metadata`/`status` objects — parse the `Name`/`Status`
    columns; use `resources_get` for a full object. (Recorded
    before: `.agents/plans/2026/2026-10-debug-lidarr-music-stack/FRICTION.md:9`.)
  - ArgoCD runs **in `default`, not in an `argocd` namespace**:
    `resources_list` for `argoproj.io/v1alpha1 Application` with
    `namespace: "argocd"` returned nothing; with `namespace:
    "default"` it returned all 20 Applications (19 Synced/Healthy,
    one Degraded — §2).

## 2. How `services/media` deploys: two wiring paths

`services/media` has **only `prod`** (no `dev` folder). The root
ApplicationSet `services/media/prod/templates/appset.yaml`
(`name: media-appset`) generates one root Application `media` from
the `base` chart (`charts/base`, version pinned in
`values.yaml:22` via the `baseChartVersion` renovate annotation),
plus the `services/media/prod` umbrella chart itself. The umbrella
render also produces the `ingress.subdomains` Ingresses
(`templates/generic-ingress.yaml`) and the `pvc-*-default.yaml`
templates. Two paths then deploy actual workloads:

### Path A — umbrella dependencies (`services/media/prod/Chart.yaml`)

- `jellyfin` and `audiobookshelf` are bjw-s **app-template 5.0.1
  aliases**; their full config is the `jellyfin:` / `audiobookshelf:`
  blocks in `services/media/prod/values.yaml:196-245,419-473`
  (`global.nameOverride`, `controllers`, `service`, `persistence`
  with `existingClaim`).
- `lidarr` (0.3.5), `radarr` (0.3.6), `sonarr` (0.3.4) are
  **external Arr-Stack charts** (`https://bubylou.github.io/Arr-Stack`);
  only their `env`/`volumes`/`volumeMounts` live in
  `services/media/prod/values.yaml:264-416`, mounting a per-app
  config PVC (`claimName: lidarr|radarr|sonarr`) and the shared
  `media` claim at `/media/`. Legacy defines
  `templates/_deployment.yaml` (`arr.deployment`) and
  `templates/_secret.yaml` (`arr.secret`) still exist in the
  umbrella but are not the live rendering path for the external
  charts.
- Disabled (commented out in `Chart.yaml:10-31`, PVCs left in
  place): `jellyseerr`, `readarr`, `unpackerr`. Do not re-enable
  them casually — they are dormant on purpose (2026-10-06).

### Path B — `charts:` entries fanned out by `charts/base`

Every key under `charts:` in `services/media/prod/values.yaml:9-73`
becomes a child Application `media-<appName>` in `default`, rendered
by `charts/base/templates/appset-charts.yaml:16-42` (matrix
generator over `.Values.charts`). Local charts (no
`version`/`repository`) resolve to
`chart.repo.path/<appName>` with their own `values.yaml` as a
value file; the service values slice under `<appName>:` in
`services/media/prod/values.yaml` is merged as `valuesObject`.
Entries today: `external-secrets-bitwarden`, `seaweedfs-csi-driver`,
`k8s-monitoring`, `smtp-relay`, `tvheadend`, `prowlarr`,
`cloudnative-pg`, `mediamanager`, `lazylibrarian`,
`audiobookrequest`, `minuspod`, `betanin`, `slskd`, `spotdl`,
`explo`, `audiomuse-ai`. Live confirmation: Applications
`media-prowlarr`, `media-betanin`, `media-mediamanager`, … all
`Synced`/`Healthy` except **`media-seaweedfs-csi-driver`:
Synced but `Degraded` (pre-existing — do not touch it as part of
this pilot)**.

**Adding a new `charts/<name>` app =** (1) new chart under
`charts/`, (2) one `charts:` entry in
`services/media/prod/values.yaml`, (3) optional per-app values
slice under `<name>:` in the same file, (4) ingress entry under
`ingress.subdomains` (§5), (5) custom-values entry if it has
secrets (§6). This is the pattern `charts/prowlarr` and
`charts/betanin` were added with. **No change to the umbrella
`Chart.yaml` is needed for a Path-B app** — that file is only for
Path-A dependencies.

## 3. The existing arr / download / music stack (live + repo)

All live Deployments are named `media-<svc>` in `default`, all
`Ready 1/1`, except platform components. Evidence: live
`resources_list` `apps/v1 Deployment` in `default` (2026-12-27)
cross-checked against the repo files cited.

| Service | Repo home | Image (live) | Port | Ingress host (media) | Config PVC |
|---|---|---|---|---|---|
| Lidarr | umbrella dep + `values.yaml:264` | `lscr.io/linuxserver/lidarr:nightly-version-3.1.6.5078` | 8686 | `music.` (+ `lidarr.`) | `lidarr` (1Gi) |
| Radarr | umbrella dep + `values.yaml:320` | `ghcr.io/hotio/radarr:release-5.21.1.9799` | 7878 | `movies.` / `movies-4k.` (+ `radarr.`) | `radarr` (1Gi) |
| Sonarr | umbrella dep + `values.yaml:366` | `ghcr.io/hotio/sonarr:release-4.0.14.2939` | 8989 | `shows.` / `shows-4k.` (+ `sonarr.`) | `sonarr` (1Gi) |
| Prowlarr | `charts/prowlarr` (Path B) | `ghcr.io/home-operations/prowlarr:3.2.1.5871@sha256:…` | 9696 | `trackers.` (+ `prowlarr.`) | `prowlarr` (1Gi, umbrella template) |
| Jellyfin | umbrella app-template alias | `jellyfin/jellyfin:10.11.11@sha256:…` | 8096 | `player.` (+ `jellyfin.`) | `jellyfin` + `jellyfin-share` |
| Audiobookshelf | umbrella app-template alias | `ghcr.io/advplyr/audiobookshelf:3.0.1` | 8080 | `audiobook-player.` (+ `audiobookshelf.`) | `audiobookshelf` (5Gi) |
| TVHeadEnd | `charts/tvheadend` (Path B) | `lscr.io/linuxserver/tvheadend:latest` | 9981 | `tv.` (+ `tvheadend.`) | `tvheadend` (5Gi) |
| MediaManager | `charts/mediamanager` (Path B) | `quay.io/maxdorninger/mediamanager:1.12.3` | 8000 | `mediamanager.` (mesh only) | `mediamanager` + `mediamanager-images` (10Gi) + CNPG `pg-mediamanager` |
| Betanin (+ beets) | `charts/betanin` (Path B) | `docker.io/sentriz/betanin:v0.6.3` | 9393 | `betanin.` (+ `betanin.`) | `betanin-beets` / `betanin-config` / `betanin-data` |
| LazyLibrarian | `charts/lazylibrarian` | `lscr.io/linuxserver/lazylibrarian:version-58c3b076` | 5299 | `lazylibrarian.` (mesh only) | `lazylibrarian` |
| AudioBookRequest | `charts/audiobookrequest` | `markbeep/audiobookrequest:2.0.3` | 8000 | `audiobookrequest.` (mesh only) | `audiobookrequest` |
| MinusPod | `charts/minuspod` | `ttlequals0/minuspod:2.106.1` | 8000 | `minuspod.` (mesh only) | `minuspod` (10Gi) |
| slskd | `charts/slskd` | `docker.io/slskd/slskd:0.26.2` | 5030 | `slskd.` (public, media-owned) | `slskd` |
| Explo, AudioMuse-AI, spotDL | `charts/explo`, `charts/audiomuse-ai`, `charts/spotdl` | — | 8000 / 8000 | `audiomuse.` (+ `audiomuse.`) | `media-explo-config` (2Gi), bundled Postgres/Redis, `spotdl` (2Gi) |

### qBittorrent — NOT on the media cluster

- Live home: **`proxy-local`**, as an inline app-template alias in
  `services/proxy-local/prod/Chart.yaml:11-14`, configured under
  `qbittorrent:` in `services/proxy-local/prod/values.yaml:493-589`
  (`ghcr.io/onedr0p/qbittorrent:5.0.4`, `QBITTORRENT__PORT 8080`,
  BT port `58462` as a `LoadBalancer` Service, config PVC
  `qbittorrent`, shared `media` claim at `/media`). A second twin,
  `backup-gpu-qbittorrent` (BT `58463`), lives in the same file.
  Host `torrents.<domain>` is a direct proxy-local service
  (`proxy.subdomains.torrents.service: proxy-local-qbittorrent-main`,
  `values.yaml:239-241`) — not a `target` hop.
- `charts/qbittorrent/` is a standalone app-template chart
  (same ports, `existingClaim: *chartName`) used by
  **`proxy-backup`**, not by media or proxy-local.
- Consequence for Mediarium: any Mediarium→qBittorrent API
  integration crosses clusters (media → proxy-local). There is
  **no in-cluster qBittorrent Service** on media to point at.

### SABnzbd — does not exist

`rg -i sabnzbd` hits only two places, both negative:
`charts/mediamanager/templates/configmap-mediamanager.yaml:36,41`
(commented-out `[torrents.sabnzbd]`, "Download clients are out of
scope for now") and the plan
`.agents/plans/2026-09-20-feat-add-mediamanager-lazylibrarian-and-audiobookrequest.md:17`
("Download clients (qBittorrent/SABnzbd) are explicitly out of
scope"). No chart, no PVC, no ingress, no live Deployment.

### Beets — inside betanin, not standalone

`charts/betanin` is "betanin + beets write-only music tagging
pipeline" (`Chart.yaml:3`). Beets runs as part of the betanin
image; its config is rendered by one ExternalSecret
(`charts/betanin/templates/secret-betanin.yaml:30-57`,
`beets-config.yaml` with `directory: /media/Music/automation`,
`library: /b/.config/beets-db/library.db`), its DB is a
`local-path` PVC `betanin-beets` (never the SeaweedFS share —
`charts/betanin/values.yaml:115-117`), and Lidarr triggers it via
a custom script rendered by
`services/media/prod/templates/configmap-lidarr-betanin-script.yaml`
mounted into the Lidarr pod (`values.yaml:292-318`, with an
`optional: true` betanin Secret mount — the subPath-on-optional-
Secret StartError bug there is dated history in the same file).

## 4. Storage

- **Default StorageClass: `local-path`** (`rancher.io/local-path`,
  `WaitForFirstConsumer`, `Delete`, no volume expansion — live
  `StorageClass` list). The other class is `seaweedfs-storage`
  (`seaweedfs-csi-driver`, `Immediate`, `Delete`, expansion
  allowed). Almost every config PVC is plain RWO `local-path`
  with **no `storageClassName` at all** in the template (e.g.
  `services/media/prod/templates/pvc-lidarr-default.yaml`), which
  binds to the default class — live list confirms all config PVCs
  `Bound` on `local-path`, mostly 1Gi.
- **The shared `media` volume is special and static**: a
  hand-written `PersistentVolume` + `PersistentVolumeClaim` in
  `services/media/prod/templates/pvc-media-seaweedfs.yaml` —
  PV `media`, 50Ti, `csi.driver: seaweedfs-csi-driver`,
  `collection: media`, `replication: "001"`, `path: /buckets/media`,
  `diskType: hdd`, `Retain`; PVC request 32Gi,
  `storageClassName: ""`, `volumeName: media`, `ReadWriteMany`.
  Live `resources_get` confirms: `Bound`, capacity 50Ti. It is
  mounted at `/media/` (arrs, jellyfin, prowlarr-adjacent apps)
  or `/data` (mediamanager) via `existingClaim: media`.
  **Do not recreate, resize, or re-point this PV/PVC.** A new
  app that needs the library joins it with `existingClaim: media`
  like every other consumer.
- **PVC ownership convention**: config PVCs for Path-B apps are
  created by templates in the umbrella
  (`services/media/prod/templates/pvc-<svc>-default.yaml`) and
  referenced from the chart as `existingClaim: *chartName` —
  deliberately, so the data volume outlives the Application
  (stated in `charts/prowlarr/values.yaml:101-104` and
  `charts/qbittorrent/values.yaml:65-67`). Exceptions that own
  their PVCs inside the chart: `charts/betanin/templates/pvc-*.yaml`
  and `charts/mediamanager/templates/pvc-*.yaml`.
- SeaweedFS filer endpoints for the CSI driver are in
  `custom-values/media/prod-values.yaml:16-21` (`seaweedfsFiler:
  seaweedfs-filer.infra.spencerslab.com:8880-8884`) — the filer
  runs on **infra**, not media.

## 5. Ingress and proxy (the "trio")

1. **Media-cluster Ingress** — `services/media/prod/templates/generic-ingress.yaml`
   ranges `ingress.subdomains` in `services/media/prod/values.yaml:75-194`:
   one `Ingress` per entry in `default` with `wildcard-cert` TLS.
   An entry with `serviceName` distinct from the subdomain gets
   **two** Ingresses: the mesh host `<subdomain>.<domain>`
   (no `external-dns` label) and the public host
   `<serviceName>.<domain>` (label `external-dns: "enabled"`).
   Entries **without** `serviceName` (mediamanager, lazylibrarian,
   audiobookrequest, minuspod) are mesh-only: one Ingress, no
   external-dns duplicate. Backend is `service: media-<svc>`,
   `port: <n>`.
2. **Hub hop — `proxy-local`** (`services/proxy-local/prod/values.yaml:71-411`,
   `proxy.subdomains`): `target: <app>` renders an `ExternalName`
   Service `<name>-service` → `<target>.<domain>:443`
   (`templates/proxy/proxy-service.yaml:12`) plus an Ingress
   (`templates/proxy/proxy-ingress.yaml`) applying, by default,
   crowdsec + Keycloak forward-auth
   (`kube-system-oidc-keycloak@kubernetescrd`,
   `proxy.middlewares.userAuth`). Media targets today:
   `music→lidarr`, `betanin→betanin`, `shows→sonarr`,
   `movies→radarr`, `tv→tvheadend`, `audiomuse→audiomuse`.
   `torrents` is the exception (direct local Service, §3).
   Entries with `ssoRedirectPath` get a redirect IngressRoute
   instead of forward-auth (e.g. `player`, `audiobook-player`).
3. **Public edge — `proxy-remote`** (`services/proxy-remote/prod/values.yaml:21-100`):
   only `enabled: true` per subdomain (plus geoblock /
   redirect-to-https middlewares; `login` is restricted to
   `/realms/SpencersLab/` and `/resources/`). No ports or
   services there. An `enabled` entry without a matching
   proxy-local route serves the Traefik default cert — the
   slskd incident, `proxy-local/prod/values.yaml:272-285`, which
   is why slskd's hub route was disabled 2026-12-20 and the
   media Ingress owns `slskd.<domain>` directly.

So exposing Mediarium publicly = **three coordinated edits**:
media `ingress.subdomains` entry (with `serviceName` for the
public host) + proxy-local `proxy.subdomains` entry + proxy-remote
`enabled: true`. Mesh-only pilot = media entry alone (no
`serviceName`).

## 6. Secrets: ExternalSecret + Bitwarden

- Store: `charts/external-secrets-bitwarden` renders the
  `SecretStore` named **`bitwarden-login`**
  (`templates/bitwarden-secret-store.yaml:5`), deployed on media
  as `media-external-secrets-bitwarden` (live: `Ready 1/1`).
- Pattern (canonical example `charts/betanin/templates/secret-betanin.yaml`,
  `charts/mediamanager/templates/secret-mediamanager.yaml`):
  an `ExternalSecret` (`refreshInterval: 1h`, `target.creationPolicy:
  Owner`, `template.engineVersion: v2`) whose `data` pulls
  `username`/`password` from a Bitwarden LOGIN item via
  `bitwardenIds.<key>` in the chart's `values.yaml`
  (`OVERRIDE_VIA_CUSTOM_VALUES` placeholder); the real UUID lives
  in `custom-values/media/prod-values.yaml`. Live: 12
  ExternalSecrets in `default`, all `SecretSynced`/`Ready: True`.
- No-secret precedent: `charts/prowlarr/values.yaml:1-2` and
  `charts/qbittorrent/values.yaml:1-2` — API keys / Web UI
  credentials live on the config PVC, no ExternalSecret at all.
- Custom-values plumbing: `custom-values/media/prod-values.yaml`
  is applied through the ArgoCD cluster annotation
  `services.media.customValuesUrls` (consumed in
  `services/media/prod/templates/appset.yaml:58-62,97-101` and
  per-app `services.media.<app>.customValuesUrl` in
  `charts/base/templates/appset-charts.yaml:95-98`). The
  annotation itself lives on the ArgoCD ClusterSecret, outside
  this repo — a new `bitwardenIds` key needs the UUID added to
  `custom-values/media/prod-values.yaml` and the chart's
  `bitwardenIds` block, nothing else.

## 7. Keycloak OIDC for media services

- IdP: **`charts/keycloakx` on the infra cluster**
  (`services/infra/prod/values.yaml:56-60`, `charts:` entry,
  ingress `login` → `infra-keycloakx-http:80`). Realm:
  **`SpencersLab`**. Issuer:
  `https://login.spencerslab.com/realms/SpencersLab`;
  discovery: `https://login.spencerslab.com/realms/SpencersLab/.well-known/openid-configuration`.
- **Clients are UI/owner-managed, not in this repo.** The only
  in-repo client-creation artifact is the operator script
  `scripts/warpgate-keycloak/create-mcp-clients.sh` (AD-252).
  A new app therefore needs an owner leg: create the client in
  Keycloak, register its redirect URI, store it as a Bitwarden
  LOGIN item named `<svc>-sso` (`username` = client_id,
  `password` = client_secret — see
  `skills/cicd-helm-chart-creation/references/storage-and-secrets.md:39`).
- Media precedent: **MediaManager**. Its
  `charts/mediamanager/templates/secret-mediamanager.yaml:19-26`
  feeds `MEDIAMANAGER_AUTH__OPENID_CONNECT__*` env from the
  `mediamanager-sso` Bitwarden item; redirect URI to register:
  `https://mediamanager.<domain>/api/v1/auth/oauth/callback`
  (comment at `:20-21`); UUID in
  `custom-values/media/prod-values.yaml:36-40`.
- Other auth shapes on media: hub forward-auth
  (`kube-system-oidc-keycloak@kubernetescrd`, §5) for apps with
  no app-side SSO; ArgoCD SSO via the base chart
  (`charts/base/values.yaml:109-121`, `$argocd-sso:issuer`);
  MCP OIDC is **dormant fleet-wide** (per-server `oidc:` blocks
  commented out, e.g. `services/media/prod/values.yaml:499-506`).

## 8. Monitoring / scraping on media

- `charts/k8s-monitoring` (grafana/k8s-monitoring v4 wrapper)
  deployed as `media-k8s-monitoring` via the `charts:` entry.
  Alloy ships cluster/host metrics to
  `https://prometheus.spencerslab.com/api/v1/write` and logs to
  Loki (`charts/k8s-monitoring/values.yaml:18-29`), and
  `prometheusOperatorObjects` + `annotationAutodiscovery` are
  enabled (`:137-165`). The scrape-annotation flavor this fleet
  uses is **`k8s.grafana.com/scrape` + `k8s.grafana.com/metrics.portNumber`**
  (see `charts/litellm/values.yaml:871,921-922`,
  `charts/radiance/tests/test_scrape_annotations.py:38-39`) —
  **not** `prometheus.io/*`.
- Live `ServiceMonitor` list in `default` (2026-12-27): only the
  12 kube-prometheus-stack `media-monitoring-agent-kub-*`
  monitors. **No media application ships a ServiceMonitor or
  scrape annotations today** — so a Mediarium pilot that exposes
  `/metrics` would be the first; whether to use the
  `k8s.grafana.com` annotation pair or a bjw-s `serviceMonitor:`
  block is a planning decision, not an existing convention.
  (The bjw-s `serviceMonitor` shape exists in the app-template
  library; the only in-repo `serviceMonitor:` example is
  external-dns in `services/proxy-local/prod/values.yaml:442-443`.)

## 9. Conventions a new chart should copy

- Namespace `default`; Application/Deployment/Service prefix
  `media-`; `global.nameOverride: &chartName <name>` with
  `app-template` 5.0.1 as the sole dependency (see
  `charts/prowlarr/Chart.yaml`, `charts/betanin/Chart.yaml`,
  `charts/mediamanager/Chart.yaml`); `reloader.stakater.com/auto:
  "true"` on controllers whose config comes from ConfigMap/Secret;
  `TZ: America/Denver`; UID/GID 1000 (or 568 for prowlarr-style
  home-operations images), `fsGroupChangePolicy: OnRootMismatch`,
  shared group 2000 where files must be group-readable on the
  SeaweedFS share (`charts/betanin/values.yaml:41-45`,
  `charts/jellyfin` in umbrella values); digest-pinned images
  where the registry offers them (prowlarr pins
  `tag@sha256:…`, `charts/prowlarr/values.yaml:54`); `version:
  2026.12.N` initial stamp, auto-bumped by CI (comment in
  `charts/prowlarr/Chart.yaml:3`).
- Validation shape used by prior media work: `helm lint` +
  `helm template <chart> services/media/prod --set domain=… --set
  clusterName=media …` plus grep checks for the trio
  (chart + ApplicationSet values + proxy entry) — see
  `tests/services/media-lidarr-betanin-mount.sh` and
  `tests/services/media-slskd-conflict.sh`.

## 10. Mediarium absence — confirmed, and what is still unknown

`rg -i mediarium` over the repo (excluding `.git`, whose
worktree pointer merely contains the slug `…-pilot-mediarium`)
returns **zero hits**: no chart, no `charts:` entry, no
custom-values key, no ingress/proxy entry, no PVC, no plan or
note. Everything about Mediarium itself — upstream image,
config surface, database needs, whether it supports Keycloak
OIDC, what APIs it calls (qBittorrent? SABnzbd? Lidarr?) — is
**unresearched here** and needs an `agent-research` round
before planning. The two structural facts planning must design
around regardless: qBittorrent is on a different cluster
(proxy-local) and SABnzbd does not exist yet (§3).

## Gotchas summary for planning

1. Two wiring paths — pick Path B (`charts:` entry) unless there
   is a reason to touch the umbrella `Chart.yaml`.
2. Everything is `default` + `media-*` naming; ArgoCD itself is
   in `default`.
3. Reuse the static `media` SeaweedFS PVC (`existingClaim:
   media`); never recreate it. Config PVCs are RWO `local-path`,
   created in the umbrella, not the chart.
4. Public exposure is a trio (media ingress + proxy-local +
   proxy-remote). A hub route without a proxy-remote entry
   serves a default self-signed cert (slskd incident).
5. Keycloak clients are owner-created in the UI; the chart can
   only consume a `<svc>-sso` Bitwarden item. MediaManager is
   the copyable precedent.
6. `media-seaweedfs-csi-driver` is already Degraded live —
   baseline noise, not a regression signal for this pilot.
7. No media app scrapes today; the fleet's scrape flavor is
   `k8s.grafana.com/*`, not `prometheus.io/*` or ServiceMonitor.