# AD-522 — Pilot Mediarium on the media cluster

Research round for card AD-522 (card id `qZnJEubXAt23Db6Ej`), slug
`ad-522-feat-pilot-mediarium`. Scope: deployment shape without an official
Helm chart, config-as-code, Keycloak OIDC, `/metrics`, `*_FILE` secrets,
read-only library import, and recent-release breakage. Primary sources were
read directly from `github.com/rdborg/Mediarium` (raw files, GitHub Releases
API, Docker Hub API) and `mediarium.app`; the `gpu-release-notes` /
`gpu-packagetrack` MCP namespaces returned no tools in this session, so
release evidence came from the Releases API + `CHANGELOG.md` instead.
Repo grounding is from this checkout (`charts/qbittorrent`, `services/media`,
`charts/radiance`, `charts/k8s-monitoring`).

## TL;DR

- Pin `ghcr.io/rdborg/mediarium:4.2.2` (amd64+arm64, single binary, entrypoint
  drops to `PUID`/`PGID`); there is no official chart — build a custom
  bjw-s app-template chart `charts/mediarium` with a `/config` PVC and the
  existing `media` claim mounted as `/data`.
- Point torrents at qBittorrent via the `downloadClient` config-file block +
  per-indexer `torrentRoute: client`; point Usenet at SABnzbd via the UI/API
  only — `usenetClient` is **not** in the settings-file format (verified gap).
- OIDC is real and Keycloak-named: confidential client, auth-code + PKCE,
  scopes `openid profile email` (+ `groups`), redirect
  `<public-host>/api/auth/oidc/callback`, issuer
  `https://login.spencerslab.com/realms/SpencersLab`.
- `/metrics` is on the web port, admin-API-key only; the repo's unauthenticated
  D-8 scrape annotations do not fit — a `ServiceMonitor` with a bearer secret
  is required.
- Import existing (movies/TV/music) is registration-only: no move, rename,
  copy or tag write; admin-only, unmonitored by default.

## Perspectives consulted

1. Upstream operator (Docker-first image/entrypoint/volumes).
2. GitOps chart author (bjw-s app-template, ApplicationSet trio).
3. Arr-stack integrator (qBittorrent/SABnzbd/Prowlarr, hardlinks, `/media` PVC).
4. Identity/monitoring operator (Keycloak OIDC, Prometheus scrape auth).
5. Library steward (read-only import, MusicBrainz vs Lidarr/beets).

## 1. Deployment shape without an official Helm chart

### 1.1 No official chart exists (verified, not assumed)

The upstream repo tree (`git/trees/main`) has no `charts/`, `helm/`, `k8s/`
or `deploy/` directory — only `docker/docker-compose.yml` and
`docker/docker-compose.dev.yml`. Docs cover Docker, Synology, Unraid, QNAP
and Linux only; no Kubernetes guide. SearXNG searches for a Mediarium Helm
chart returned nothing upstream. The owner's "chart coming soon" snippet is
consistent with this but was not corroborated by any upstream artefact —
plan as if it never arrives.

### 1.2 Image, tags, entrypoint

- Image: `ghcr.io/rdborg/mediarium` (also mirrored as `rdborg/mediarium` on
  Docker Hub; same repo, `org.opencontainers.image.source` =
  `https://github.com/rdborg/mediarium`). `linux/amd64` + `linux/arm64`.
- Tag families (Docker Hub API, 161 tags): immutable `X.Y.Z` (e.g. `4.2.2`),
  rolling-minor `X.Y` (`4.2`), `latest`, and `-full` variants of each
  (`4.2.2-full`, `latest-full`). Plain image ≈ 38 MB; `-full` (FlareSolverr
  built in, Debian/Chromium) ≈ 336 MB. Pin the immutable `4.2.2`
  (`pullPolicy: IfNotPresent`, never `latest`/`Always`) per the repo's
  pinning rule.
- Latest verified: `VERSION` file = `4.2.2`, GitHub release `v4.2.2`
  published 2026-12-23, image `ghcr.io/rdborg/mediarium:4.2.2`. (The
  mediarium.app home page still says "Version 4.2.0" — stale; pin from the
  release/VERSION file.)
- Runtime stage (plain): Alpine 3.24, `par2cmdline`, `p7zip`, `tini`,
  `su-exec`. `ENTRYPOINT ["/app/docker-entrypoint.sh"]`,
  `CMD ["/sbin/tini", "--", "/app/app"]`. The `-full` image uses
  `dumb-init` + `/opt/mediarium/run-full.sh` + `/opt/mediarium/app`.
  **Do not override entrypoint/command in the chart.** The entrypoint
  selects an installed update in `/config/update/` if present, applies
  `UMASK`, and drops privileges via `su-exec` to `PUID:PGID` (default
  1000:1000). If the pod starts as a non-root UID (entrypoint explicitly
  handles "Kubernetes … `user: 1000:1000`"), `PUID`/`PGID` are ignored and
  volumes must already be writable (use `fsGroup`). This is a real plan
  decision: root-start + `PUID`/`PGID` (entrypoint chowns `/config`) vs
  non-root + `fsGroup` — both are upstream-supported; the repo's usual
  `runAsUser: 1000` posture is compatible only with the second.
- State: SQLite `app.db` + `secret.key` in `CONFIG_DIR` (default `/config`).
  Keep `app.db` and `secret.key` together; a mismatched `secret.key` makes
  stored indexer/downloader credentials unreadable (Health flags them).
  Only `/config` is declared `VOLUME`; media dirs are env-driven mounts.
- Ports: `8264` web/API/metrics (`APP_PORT`), `58264` TCP+UDP torrent
  listen (only for the built-in torrent client). With qBittorrent as the
  torrent client, no `58264` Service is needed; the built-in client is
  unused. If the built-in client is kept as fallback, `58264` needs a
  `LoadBalancer`/`NodePort` Service like `charts/qbittorrent`'s `bittorrent`
  Service (host-port mapping is not possible in a plain Deployment).
- Probes: Docker `HEALTHCHECK` is `GET /api/version` on `APP_PORT`
  (30 s interval, 8 s timeout, 90 s start period, 3 retries). Use the same
  path for readiness/startup probes (generous `startupProbe`).
- Resources: **no upstream CPU/memory figures were found** anywhere in
  docs, releases or the Dockerfile (only a `GOMEMLIMIT` note: when a
  memory limit is set the app self-limits to ~85% of it). Start from the
  repo tiers — request `100m`/`256Mi`, limit `1` CPU / `1Gi` — and tune
  from the pilot. Do not use `-full` for the pilot; add a separate
  FlareSolverr pod (`http://flaresolverr:8191`) only if Cloudflare indexers
  require it.
- In-app self-update: "Update now" / overnight install writes a new binary
  to `/config/update/` and relies on a container restart policy. In
  Kubernetes there is no restart policy — disable the in-app updater
  (`systemOptions` in the settings file: daily check, overnight install)
  and update by image tag (Renovate) instead.

### 1.3 Own-manifests shape in this repo's conventions

Custom app-template chart `charts/mediarium` (no official chart to wrap):

- `app-template` 5.0.1 dep, all workload keys under `app-template:`
  (anti-hybrid law: no parent-side loader, no top-level workload keys).
- One controller, one container, pinned image, `securityContext` drop ALL /
  `allowPrivilegeEscalation: false`.
- Env: `PUID`, `PGID`, `TZ`, `DOWNLOADS_DIR=/data/downloads`,
  `MOVIES_DIR=/data/movies`, `TV_DIR=/data/tv`, `MUSIC_DIR=/data/music`
  (optional, only if the music module is enabled). One parent `/data`
  mount is required for hardlinks: separate mounts for downloads/movies/tv
  force copies (upstream documents this explicitly; qBittorrent/lidarr in
  this repo already use `existingClaim: media`).
- Persistence: hand-written `templates/pvc-mediarium-default.yaml`
  (`/config`, 1 Gi, static name, RWO) + `persistence.config.existingClaim`
  and `persistence.data.existingClaim: media` with `globalMounts` at
  `/config` and `/data` (the `charts/qbittorrent` pattern). No
  `type: persistentVolumeClaim` library render.
- Service: `main` on 8264 only. Add the `charts:` entry + proxy
  `ingress.subdomains.mediarium` entry in `services/media/prod/values.yaml`
  (the trio); `custom-values/media` only if Bitwarden secrets are needed
  (first-admin credentials — see §5).
- Config file: the settings file lives at `/config/mediarium-config.yaml`
  (see §2). In the chart, render it as a parent-side `ConfigMap` mounted
  with `subPath` into the `/config` claim (read-only file mount; the app
  only reads it at start). Do **not** mount a ConfigMap over `/config`
  itself — that would shadow the PVC. Verify `subPath` behaviour on the
  pilot, or fall back to applying via the CLI/API after first boot.

## 2. Config-as-code

### 2.1 Format and location

YAML (JSON also accepted), `formatVersion: 1`, keys in fixed order, lists
sorted by name — diff-stable. Two delivery paths, same format:

1. **Apply at start (GitOps-friendly):** place `mediarium-config.yaml` /
   `.yml` / `.json` in `/config` and enable "Apply the settings file at
   start" (`system.config_file_at_start`, browser-session only). The app
   applies only when the file changed since the last apply (SHA-256 hash
   tracked), add/change only, never removes, bad file never blocks start.
   `${NAME}` / `${NAME:-fallback}` are substituted from the container's
   environment at apply time.
2. **CLI/API:** `/app/app config export|diff|apply <file>` (needs
   `MEDIARIUM_API_KEY`, writes into a mounted folder such as `/config`), or
   `GET/POST /api/system/config-file[/check|/apply]` — check first, then
   apply with the returned `hash`; apply takes a `pre-config-*.db`
   snapshot, rolls back on refusal (except secrets). UI equivalent:
   Settings > System > Backup and restore > Settings file.

The file never contains passwords: exports write `<secret>` ("keep the
one that is saved"); new items need a real value or `${NAME}`.

### 2.2 Blocks — and the Usenet gap

Blocks: `settings`, `downloadClient`, `debrid`, `proxy`, `systemOptions`;
lists: `indexers`, `usenetServers`, `mediaServers`, `qualityProfiles`,
`notifications`. Matched by `name` (case-insensitive); CLI apply adds and
changes only; replace mode exists only in the UI/API check.

**`usenetClient` (SABnzbd/NZBGet routing) is not a block in this format.**
Verified by enumerating the block/list tables in `docs/config-file.md`
and `docs/config-as-code.md`, and by the `usenetclient.*` keys existing
only in `docs/reference/settings-keys.md`. SABnzbd routing must be set in
the UI (Settings > Downloading > Usenet > Use SABnzbd or NZBGet) or via
`PUT /api/usenet-client` (admin; `apiKey`/`password` write-only). Same
for OIDC, accounts, custom formats, import lists, media-type switches and
VPN. The pilot plan must budget a post-deploy UI/API step for SABnzbd
(no declarative path), or accept a manual step.

### 2.3 Disabling built-ins and routing to qBittorrent / SABnzbd

There is no "disable built-in Usenet" toggle and no `usenet.enabled` key.
The switch is `usenetclient.use = 1` ("Send Usenet releases to SABnzbd"):
once on, Mediarium needs no news server of its own and the "No Usenet
provider added" warning goes away. For torrents, the documented routing
order is download client → debrid → built-in, and each torrent indexer
has `torrentRoute: client|debrid|builtin` (config-file field) to force
it. `torrent.enabled = 0` turns torrents off entirely — but whether that
also kills an external download client is not fully specified
(`GET /api/modules` reports `torrentsOn` true when "the built-in client,
a debrid service or a download client" is present). **Pilot-safe
sequence:** set `downloadClient` + per-indexer `torrentRoute: client`,
leave `torrent.enabled` unset (built-in stays but is unused), and only
set `torrent.enabled = 0` after verifying on the pilot that qBittorrent
grabs still work.

`downloadClient` config-file example (from upstream docs, adapted):

```yaml
downloadClient:
  kind: qbittorrent
  url: http://qbittorrent:8080   # in-cluster Service DNS; verify from the media ApplicationSet
  username: <web-ui user>
  password: ${QB_PASSWORD}
  category: mediarium
```

qBittorrent needs: Web UI user/password, a shared download folder mounted
into both containers at the **same in-container path** (hardlinks, no
path mapping) or a path mapping (`downloadclient.remote_path` /
`local_path`). Mediarium never moves/renames client files; it imports
via hardlink/copy and deletes only on stop/remove (`remove_on_stop`,
default on) or `remove_after_import` (default off). SABnzbd needs: URL,
API key (Config > General), a category that **already exists** in
SABnzbd, and path mapping or a shared `/data` mount to its completed
folder. `send_url` (let SABnzbd fetch the NZB itself) is off by default —
keep it off: it leaks the indexer URL (with key) to the downloader and
skips Mediarium's NZB checks.

Indexer entries in the file support `kind: newznab|torznab|cardigann`,
`baseUrl`, `apiKey: ${...}`, `protocol: usenet|torrent`, `priority`
(1–50), `requestsPerDay`, `grabsPerDay`, `manualOnly`, `minSeeders`,
`torrentRoute`, `extraCategories`. Prowlarr linking (URL + API key,
6-hour sync) is a separate UI setting, not a config-file block.

## 3. Keycloak OIDC

Docs name Keycloak explicitly (`internal/oidcauth`, accounts doc issuer
table). Requirements, all from `docs/accounts.md`:

- Prerequisite: **Address of Mediarium** (`server.public_url`, e.g.
  `https://mediarium.example.com`) set first — the redirect URI is built
  from it, never from the browser request. Use a dedicated subdomain at
  the root path (no `URL_BASE`); the redirect is
  `https://<host>/api/auth/oidc/callback`.
- Client type: **confidential**, authorization-code flow, PKCE S256.
  Scopes: `openid profile email`, plus `groups` if group-based roles are
  used. Keycloak must send the `groups` claim (client-scope mapper) —
  docs call this out explicitly.
- Issuer, exactly as the provider reports it:
  `https://login.spencerslab.com/realms/SpencersLab` (lab evidence from
  `services/gpu/prod/values.yaml` `issuer:`; upstream table gives
  `https://keycloak.example.com/realms/<realm>`).
- Flow: admin enters name, issuer, client ID and client secret in
  Settings > People and access > Ways to sign in > Single sign-on (OIDC),
  presses **Test the provider**, then enables it. Client secret is stored
  encrypted and never returned; the settings are browser-session only
  (not API-key settable), so OIDC cannot be enabled from the settings
  file — it is a post-deploy UI step after the Keycloak client exists.
- Identity is keyed on issuer + `sub` claim. Auto-provisioning is **off
  by default**; when on, new accounts come from `preferred_username` (or
  email prefix) with role from "Role for new accounts" (Basic user or
  Viewer), overridden by administrator/viewer groups checked at every
  sign-in. Optional restrictions: "Only this group may sign in" and
  email-domain allowlist. Turning password sign-in off requires a
  successful SSO admin sign-in first and re-enables itself if SSO stops
  working.
- Break-glass: keep a local admin; `MEDIARIUM_DISABLE_SSO=1` forces
  password sign-in and disables SSO/LDAP without changing saved settings.

## 4. `/metrics` scraping

- Path: `/metrics` (alias `/api/metrics`) on the web port (8264). With a
  `URL_BASE` it becomes `/mediarium/metrics` — keep the root path.
- Auth: **admin API key only**, as `Authorization: Bearer <key>` or
  `X-API-Key`. A basic user's key is refused; no key → `401`. Create the
  key in the UI (Settings > Media servers and apps > Other apps >
  "Make a key for other apps", or API keys). Gauges are `mediarium_*`
  (library, queue, disk, `indexer_up`, `usenet_server_up`, …); upstream
  suggests a 60 s scrape interval.
- This repo scrapes unauthenticated targets with the D-8
  `k8s.grafana.com/scrape` + `metrics.portNumber` pod annotations
  (k8s-monitoring `annotationAutodiscovery`, e.g. `charts/radiance`) —
  **that pattern cannot authenticate**, so Mediarium needs a real
  `ServiceMonitor` instead, matching the repo's `monitoring.coreos.com/v1`
  exemplars (`services/gpu/prod/templates/amd-metrics-exporter.yaml`,
  `services/monitoring/prod/templates/self-monitor.yaml`):

```yaml
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: mediarium
spec:
  namespaceSelector:
    matchNames: [default]
  selector:
    matchLabels: {app.kubernetes.io/name: mediarium}
  endpoints:
    - port: http            # 8264
      path: /metrics
      interval: 60s
      bearerTokenSecret:    # field name to verify against the installed prometheus-operator CRD
        name: mediarium-metrics-key
        key: api-key
```

The bearer-token field (`bearerTokenSecret` vs `authorization` with a
secret) is **not verified** against the operator version bundled by
`charts/k8s-monitoring` — no repo exemplar uses authenticated scraping.
Verify before writing the chunk. Which Prometheus scrapes the media
cluster (own `k8s-monitoring` vs the monitoring cluster) is also
unresolved here — confirm in EXPLORE. The key itself is created after
first boot and stored via Bitwarden/ExternalSecret, not in the chart.

## 5. `*_FILE` secret env vars

- Every environment variable except `PUID`, `PGID`, `TZ` and `UMASK`
  (read by the entrypoint script) accepts `NAME_FILE=/path/to/file`
  (generated `docs/reference/environment.md`; `docs/INSTALL.md` "Secrets
  from files"). Plain `NAME` wins over `NAME_FILE`; values are trimmed;
  an unreadable file logs only the path and the variable is treated as
  unset.
- In practice this only matters for the first-admin variables
  (`MEDIARIUM_ADMIN_USERNAME` / `_PASSWORD` / `_API_KEY`, added in
  4.2.1, read only before any account exists) plus `APP_PORT` / `URL_BASE`
  style values. **Indexer, Usenet, downloader (qB/SAB) and OIDC secrets
  are UI/API-only** and stored encrypted in `/config` under
  `secret.key` — there is no env injection for them. Chart approach:
  mount a Kubernetes Secret at `/run/secrets/` and set
  `MEDIARIUM_ADMIN_PASSWORD_FILE` etc., or use `envFrom` for the same
  vars; do not put downloader/indexer keys in env at all. The
  `${NAME}` substitution in the settings file is a separate mechanism
  (container env at apply-at-start time), not `*_FILE`.

## 6. "Import existing" behaviour

Movies/TV and music imports are **registration-only**: no move, rename,
copy or delete. Admin-only endpoints.

- Movies/TV: `POST /api/library/scan` → review → `POST /api/library/import`
  registers every title in one transaction, then a background worker
  enriches via TMDB (resumes after restart). Defaults: unmonitored and
  `noUpgrade` (leave what you have alone) — nothing is downloaded by
  surprise. Two opt-in switches on the review page: monitor for better
  versions, and (shows only) look for missing episodes.
- Music: `POST /api/music/import/scan` reads `Artist/Album/tracks`
  folders, identifies by file **tags first** (read-only; "Your files and
  their tags are never rewritten"), folder names as fallback, then
  MusicBrainz lookup (~1 req/s). It registers albums where they are,
  monitors only the albums found, marks them downloaded, reads quality
  from file headers (unreadable → `Unknown`, automation leaves it
  alone). "Scanning an existing collection writes nothing into your
  folders." Album rescan (`POST /api/music/albums/{id}/rescan`) links
  files read-only the same way.
- Comparison: identification is MusicBrainz-based, like Lidarr — expect
  similar match quality, with Mediarium's disambiguation handling
  (artist folder names, same-name artists). Unlike beets/Lidarr import
  pipelines, Mediarium never organizes files on import; file writes only
  happen on new downloads (hardlink/copy, `library.import_conflict_policy`
  default skip) or explicit admin actions (bulk rename, move-files,
  file delete — all separate, admin-only). There is **no Lidarr
  settings migration**: the read-only "Move from other apps" import
  covers 12 apps (Radarr, Sonarr, Prowlarr, SABnzbd, NZBGet, Jackett,
  NZBHydra2, Overseerr/Jellyseerr, Ombi, Bazarr, Medusa, SickChill) —
  Lidarr is not among them, so only the music folder import carries a
  Lidarr library over.

## 7. Recent releases — breaking / removed / deprecated

Release bodies (GitHub Releases API) are rich; `CHANGELOG.md` has no
`Deprecated`/`Removed` sections for 4.x (the last `Removed` section is
1.4-era). Relevant items:

- **4.2.2 (2026-12-23) — security fix, upgrade target.** A crafted
  Usenet release could make Mediarium remove other torrents from
  qBittorrent/Transmission when "Remove from the client after import"
  was on (off by default). Pin ≥ 4.2.2.
- **4.2.1 (2026-12-19)** added env-based first admin
  (`MEDIARIUM_ADMIN_*`, `_FILE` supported) — the pilot's bootstrap path.
- **Indexer priority semantics changed:** the old Preferred/Normal/Last
  resort values (1/2/3) became 10/25/40; numeric `1`, `2`, `3` now mean
  literal ranks 1–3 of 50. Any imported Prowlarr/old config using 1/2/3
  silently becomes top-ranked. Use the words or 10/25/40.
- **`torrent.listen_port` `0` changed meaning:** previously "any port",
  now `0` = default 58264. **Seed ratio/time `0` changed meaning:**
  previously unlimited, now "do not seed" (existing installs migrated
  `0` → empty). Both are safe for a fresh pilot if values are set
  deliberately.
- `MEDIARIUM_ADMIN_API_KEY` with trailing whitespace/line breaks is now
  trimmed (4.2.2 fix) — relevant if keys are supplied via `_FILE`.
- No breaking changes to `/metrics` names (old names kept), no config
  file `formatVersion` change (still 1), no removed env vars found.

## Contradictions and how to weigh them

1. **Home page "Version 4.2.0" vs `VERSION`/`v4.2.2`.** Trust the
   release/VERSION file (4.2.2).
2. **`settings-keys.md` omits `transmission` from `downloadclient.kind`**
   while `config-file.md` and `downloads.md` document Transmission. The
   generated reference is incomplete; qBittorrent is listed in both, so
   the pilot's path is unaffected.
3. **"Built-in client can stay off" vs `torrent.enabled`.** Docs say an
   external client works with the built-in off, but the exact interaction
   of `torrent.enabled = 0` with an external client is unspecified.
   Weigh by verifying on the pilot; do not set `enabled = 0` blindly.
4. **Owner snippet "chart coming soon"** vs no upstream chart, no
   Kubernetes docs, no issue found. Unverified; the plan must not wait
   for it.
5. **Config-file docs advertise the "torrent client" but omit
   `usenetClient`.** Verified by block enumeration — SABnzbd routing is
   a genuine declarative gap, not a documentation omission.
6. **`FEATURES.md` matrix** was written for 3.0.0 and "kept up to date
   to 4.2.0"; its OIDC row is corroborated by the current `accounts.md`,
   which is the authority for §3.

## Implications for the plan

1. **Pin `4.2.2`, plain image, no `58264` Service** (qBittorrent is the
   torrent client). Decide root-start vs non-root+`fsGroup` before
   writing values; both are upstream-supported.
2. **Chart shape:** custom `charts/mediarium`, `/config` PVC + existing
   `media` claim as `/data`, probes on `/api/version`, ApplicationSet +
   proxy trio in `services/media/prod/values.yaml`. Disable in-app
   self-update; update by image tag.
3. **Config file** via `subPath` mount into `/config` + apply-at-start,
   covering `downloadClient`, indexers (`torrentRoute: client`),
   quality profiles and `systemOptions`. SABnzbd routing and OIDC are
   post-deploy UI steps (no declarative path) — sequence them in the
   plan, do not hide them.
4. **Keycloak client** (confidential, auth-code+PKCE, `openid profile
   email` + `groups`, redirect `<host>/api/auth/oidc/callback`) must
   exist before OIDC can be enabled; issuer
   `https://login.spencerslab.com/realms/SpencersLab`. Keep a local
   admin as break-glass.
5. **Metrics:** `ServiceMonitor` with a bearer-token secret (created
   after first boot), not D-8 annotations; verify the auth field against
   the installed prometheus-operator CRD and which Prometheus scrapes
   media.
6. **First-admin secrets** via `*_FILE` (Secret volume) or `envFrom`;
   downloader/indexer/OIDC secrets stay UI/API-only in `/config`.
7. **Music import is safe to pilot read-only**: admin-only scan,
   unmonitored by default, no file writes. Expect MusicBrainz-rate
   limits (~1 lookup/s) on a large library; no Lidarr settings
   migration exists.
8. **Verify on pilot:** `torrent.enabled = 0` interaction with
   qBittorrent; `subPath` config-file mount; `downloadClient` path
   mapping fields via `PUT /api/download-client` (settings keys exist,
   config-file example does not show them).

## Open questions

1. Is SABnzbd deployed on the media cluster at all (no `charts/sabnzbd`
   or service entry found)? If not, the pilot needs a SABnzbd chart
   first, or Usenet stays on the built-in downloader.
2. In-cluster DNS names/ports for qBittorrent (`charts/qbittorrent`
   uses `ghcr.io/onedr0p/qbittorrent:5.0.4`, Web UI 8080, BT 58462) and
   whether the `media` claim layout (`/media`) can host `/data/*` dirs.
3. Which Prometheus scrapes the media cluster, and does its
   prometheus-operator CRD support `bearerTokenSecret`/`authorization`?
4. Root-start vs non-root `fsGroup` for the chart (entrypoint chown of
   `/config` only works as root).
5. FlareSolverr needed for the pilot's indexers (separate pod vs
   `-full` image)?
6. Keycloak: can the `SpencersLab` realm send the `groups` claim for a
   new confidential client, and who creates the client (owner leg)?
7. Resource requests/limits: no upstream data — measure during pilot.

## Sources

- https://github.com/rdborg/Mediarium (README, `VERSION`, `Dockerfile`,
  `docker/docker-compose.yml`, `docker/entrypoint.sh`, `CHANGELOG.md`)
- https://api.github.com/repos/rdborg/Mediarium/releases (v4.2.2, v4.2.1,
  v4.2.0, v4.1.x bodies)
- https://api.github.com/repos/rdborg/Mediarium/git/trees/main (no
  charts/helm/k8s directory)
- https://hub.docker.com/v2/repositories/rdborg/mediarium/tags (tag
  families, sizes, latest push)
- https://mediarium.app/ and https://mediarium.app/docs/features/
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/INSTALL.md
  (ports, `*_FILE`, Prometheus, safe mode, updates)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/reference/environment.md
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/reference/settings-keys.md
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/config-as-code.md
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/config-file.md
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/accounts.md
  (OIDC/Keycloak, groups, `MEDIARIUM_DISABLE_SSO`)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/downloads.md
  (qBittorrent, SABnzbd/NZBGet, built-in clients, seeding)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/import-library.md
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/music.md
  (music import, MusicBrainz, read-only tags)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/indexers.md
  (indexer priority change, `torrentRoute`)
- Repo grounding: `charts/qbittorrent/{Chart.yaml,values.yaml}`,
  `services/media/prod/values.yaml`, `charts/radiance/values.yaml`
  (D-8 scrape annotations), `charts/k8s-monitoring/values.yaml`,
  `services/gpu/prod/templates/amd-metrics-exporter.yaml` (ServiceMonitor
  exemplar), `services/gpu/prod/values.yaml` (Keycloak issuer
  `https://login.spencerslab.com/realms/SpencersLab`)

## Focused round — Local user vs SSO-only, and why there is no OIDC secret in the chart (owner question, C04)

Owner question: *"Do we have to have a local user if we use SSO? Why
aren't there any secrets for that?"* Evidence is from upstream docs and
source read directly at `main` (tree `67107b9`), the GitHub Releases
API, Keycloak's Server Administration Guide, and this checkout
(`charts/mediarium`, `charts/coder`, `scripts/warpgate-keycloak/`).
SearXNG returned only generic OIDC/Keycloak pages for this niche topic,
so every Mediarium claim below is grounded in a doc or source file read
here, not in search snippets.

### TL;DR

- A local first admin is **required at first boot only**: OIDC is off by
  default, there is no env/config-file/API-key way to pre-seed it, so a
  signed-in local admin must enter it in the UI. After a proven SSO
  admin sign-in the password form can be turned off — the local account
  should still be kept enabled as break-glass.
- OIDC is **UI-only by upstream design**: `auth.oidc` is an encrypted
  settings-table row, read/set only from a signed-in browser session
  (API keys are refused). There is no `OIDC_*` env var and no
  settings-file block, so a chart `ExternalSecret` would have no
  consumer. The missing OIDC secret is by design, not a gap — with one
  real cost: rotation/recovery is manual.
- The only OIDC secrets are the Keycloak `client_id` + `client_secret`
  (confidential client). `mediarium-sso` in Bitwarden is a staging /
  recovery copy for the one UI entry, not a live GitOps source.
- `MEDIARIUM_ADMIN_*_FILE` and the preset API key stay load-bearing:
  they are the non-interactive first-admin path and the preset key is
  what C04's `/metrics` design uses. Omitting them does not help SSO —
  it only forces the wizard and breaks C04's preset-key gate.

### 1. Is a local (username/password) first admin required, or can OIDC be the only sign-in from first boot?

**Required at first boot, not permanently.** The first account is
always created locally: the setup wizard's first step makes the first
account an admin (`docs/accounts.md`, "The account made in the setup
wizard is an admin"), and `handleCreateAdmin` refuses once any admin
exists (`internal/api/handlers_auth.go:78-90`; `CreateFirstAdmin` is
one `INSERT … WHERE NOT EXISTS (SELECT 1 FROM users)`,
`internal/auth/auth.go:198-219`). The env path is the same shape:
`CreateAdminFromEnv` runs once at start and "does nothing once an
account exists" (`internal/api/setup.go:87-130`,
`cmd/app/main.go:235-237`); a bad value is logged and the wizard stays
open. The 4.2.1 release note confirms the trio is first-start-only
("They do nothing once an account exists",
`api.github.com/repos/rdborg/Mediarium/releases`, `v4.2.1`).

There is no way to arrive at a running instance with OIDC already on:
all sign-in methods are "off until an administrator switches them on"
(`docs/accounts.md`, Ways to sign in), the first-run setup is never
auto-redirected to SSO (`docs/accounts.md`, Signing in automatically),
and the settings-file apply-at-start does "Nothing … while there is no
administrator account yet" (`docs/config-as-code.md`). Worse, the OIDC
settings handler itself needs an existing admin browser session: the
routes are in the `admin` group (`internal/api/server.go:1064-1066`)
and `requireSession` returns `403` for any `X-API-Key` request
(`internal/api/access.go`). So the bootstrap order is forced:
local admin → `server.public_url` → Keycloak client → UI OIDC entry →
proven SSO admin sign-in.

**After that, password sign-in can be turned off, but the local
account should stay.** Turning it off requires the current session to
be via OIDC/LDAP/passkey (`CanTurnOffLocal`,
`internal/api/signin_methods.go:309`, `368-374`), and
`localSignInOn()` re-enables the password form automatically whenever
no external method works or `MEDIARIUM_DISABLE_SSO` is set
(`signin_methods.go:187-195`) — sessions and API keys are unaffected
(`docs/accounts.md`, Turning password sign-in off). Deleting,
disabling or demoting the **last enabled admin** is refused outright
(`ErrLastAdmin`; `otherAdmins` counts `is_admin = 1 AND disabled = 0`,
`internal/auth/accounts.go:145-152, 190-200, 317-324`), and group
sync never demotes the last admin (`internal/auth/identity.go:178-182`)
and skips local accounts. So removing the local admin entirely needs
a second, enabled admin first — which in practice means an
`adminGroup` in Keycloak, a `groups` claim, and that user signing in.
C04's "keep the local admin as break-glass" is therefore correct and
should be read as *keep the account enabled*, not just "don't turn
password sign-in off".

**Break-glass.** `MEDIARIUM_DISABLE_SSO=1` forces password sign-in
back on and disables SSO/LDAP without changing saved settings
(`docs/accounts.md`, If you are locked out;
`signin_methods.go:88-89, 188-189`). That rescues only if a local
account still exists: OIDC accounts have no password here and
`Authenticate` refuses non-local/empty-hash accounts
(`internal/auth/auth.go:261-266`), and `reset-password` looks up
`auth_source = 'local'` only (`internal/auth/auth.go`, `ResetPassword`
→ `localIDByName`). So a sole OIDC admin + a Keycloak outage is a real
lockout that `DISABLE_SSO` cannot fix; the retained local admin is
the actual break-glass, with `app reset-password <username>` (shell
access only, no HTTP equivalent) as the forgotten-password path
(`docs/accounts.md`, A forgotten administrator password;
`cmd/app/resetpassword.go`).

### 2. How is OIDC configured — UI only, or config-as-code?

**UI only.** `docs/config-file.md` enumerates the settings-file
blocks (`settings`, `downloadClient`, `debrid`, `proxy`,
`systemOptions`) and lists only `indexers`, `usenetServers`,
`mediaServers`, `qualityProfiles`, `notifications` as lists, adding
"Custom formats, import lists and accounts are not in the file yet";
`docs/config-as-code.md` states the export excludes "accounts,
passwords, sign-in settings". The generated
`docs/reference/environment.md` lists every env var — there is no
`OIDC_*` var at all (only `MEDIARIUM_DISABLE_SSO`). The stored key is
`auth.oidc`: "encrypted; … JSON: enabled, name, issuer, client id and
secret, scopes, claim names, account rules. Off unless enabled is
true. Only a signed-in browser session can read or set it, not an API
key" (`docs/reference/settings-keys.md`). The handler confirms it:
`Settings.Set(settings.KeyAuthOIDC, …, true)` encrypts into the
settings table, and the read-back payload blanks the secret and only
reports `HasClientSecret` (`internal/api/oidc_signin.go:412-418,
486`; `internal/settings/settings.go`, `Set` encrypts when `true`).
A blank secret on save keeps the saved one only for the same issuer
(`oidc_signin.go:425-452`).

The settings keys are the `oidcauth.Config` fields
(`internal/oidcauth/oidcauth.go:36-67`): `enabled`, `name`, `issuer`,
`clientId`, `clientSecret`, `scopes` (default `openid profile email`,
`openid` always added), `usernameClaim` (default
`preferred_username`), `emailClaim` (`email`), `nameClaim` (`name`),
`groupsClaim` (`groups`), `autoCreate` (off by default — docs,
Accounts), `defaultRole` (`member`/`viewer`), `adminGroup`,
`viewerGroup`, `allowedGroup`, `allowedDomains`, `linkByEmail`.
`Check()` refuses to enable without issuer, client ID and client
secret (`oidcauth.go:117-137`). The redirect URI is never taken from
the request: it is derived from `server.public_url` as
`<public_url>/api/auth/oidc/callback`, and enabling requires that
public URL plus a live discovery document
(`internal/api/oidc_signin.go:454-484`). Flow is authorization code
with PKCE S256, `state`/`nonce`, issuer/audience/expiry checks
(`docs/accounts.md`, What is checked on every sign-in).

**Where the secret lives:** encrypted at rest in `app.db` under
`secret.key` — the same protection as every other stored secret, and
the reason a backup zip carries `app.db` + `secret.key` together
(`docs/INSTALL.md`, Backup and restore). It is entered once in the UI
and never returned. If `secret.key` is lost, `reset-key` clears every
unreadable encrypted settings row, including `auth.oidc`
(`cmd/app/resetkey.go`, generic encrypted-settings clearing), so the
secret must be re-entered from a copy kept outside the DB — that is
the one legitimate reason to keep a `mediarium-sso` Bitwarden copy
(see §3).

### 3. What secrets does OIDC actually need here, and why does the chart have no OIDC ExternalSecret?

Only two values come from the provider: `client_id` (an identifier,
not secret) and `client_secret`. Issuer, redirect URI, scopes and
group names are non-secret configuration — but they are also not
injectable, because the handler is browser-session-only (§2). The
repo's normal shape for exactly this pair is a Bitwarden LOGIN item
with `username = client_id`, `password = client_secret`:
`charts/coder/templates/secret-coder.yaml` (`ea_client_id` from
`property: username`, `ea_secret` from `property: password`), the
`cicd-helm-chart-creation` `<service>-sso` convention, and the
`scripts/warpgate-keycloak/README.md` handoff table. C04 already
names the item `mediarium-sso` in that shape.

The chart deliberately adds no `bitwardenIds.mediarium-sso`,
`ExternalSecret` or `envFrom` for it (C01/C02/C04 Files in scope,
verified by grep: no `oidc`/`sso`/`client_secret` anywhere under
`charts/mediarium/`). That is **by design, forced upstream**: with no
env var, no config-file block and an API-key-refusing handler, a
rendered Kubernetes Secret would have no consumer, and a
`mediarium-sso` entry would falsely imply ArgoCD can deliver or
rotate the secret. Contrast the secrets that *do* have a consumer and
therefore do get ExternalSecrets: first-admin `*_FILE` (C01), the
preset API key (C01), qB credentials via `envFrom` for `${QB_*}` (C02).

The real cost is operational, not a missing template: (a) the secret
is typed once by hand, so the Bitwarden copy and `app.db` can drift;
(b) Keycloak secret rotation (Credentials tab, Regenerate — Keycloak
docs, Confidential client credentials) needs a manual UI re-entry in
Mediarium, not a reloader restart; (c) recovery after `secret.key`
loss needs the Bitwarden copy (§2). That reconciles C04's apparent
contradiction — AC 4 requires the `mediarium-sso` item to exist while
the Files-in-scope list adds no `mediarium-sso` entry: the item is a
staging/recovery copy for the UI entry, never a live secret source.

### 4. Keycloak side: client type, redirect URIs, groups mapper, timing

Confidential, authorization code, PKCE S256: Keycloak's Basic
configuration sets client authentication **ON** ("confidential
clients … require client secrets when making an Access Token
Request") with Standard Flow and PKCE method **S256**
(`keycloak.org/docs/latest/server_admin`, Basic configuration);
Mediarium's docs say the same ("type *confidential*, the
authorization code flow") and its code sends the secret in the token
exchange (`internal/oidcauth/oidcauth.go:298-301`), so a public
client fails `Check()` and cannot be enabled. The secret is
auto-generated in the Credentials tab and can be regenerated
(Keycloak docs, Confidential client credentials). Valid Redirect
URIs use exact, case-sensitive matching
(Keycloak docs, Basic configuration), so the one URI to register is
`https://mediarium.spencerslab.com/api/auth/oidc/callback` (C04,
derived from `server.public_url`).

Groups are delivered by a client-scope **Group Membership** mapper
with claim name `groups`, attached to the client as a default scope.
Mediarium reads `groups` from the ID token first and only falls back
to UserInfo when the claim is missing and a group field is set
(`internal/oidcauth/oidcauth.go:459-475`) — a mapper that adds
`groups` only to the access token is invisible to it. Asking for the
`groups` scope in the UI is not sufficient on its own; the mapper
must exist. For the pilot, with group-based roles out of scope
(C04 Notes), a missing mapper blocks role mapping only, not
sign-in. If an `adminGroup` is used, the owner must be in that group
before the first SSO sign-in or that user arrives as a default
`member`/`viewer` and cannot enable OIDC.

Timing is flexible: the client (id + secret + redirect URI + mapper)
can be created before first boot or any time before enabling OIDC —
only the enablement is gated on a booted local admin. Keycloak is
not managed as code in this repo (no operator, no Keycloak-as-code —
`scripts/warpgate-keycloak/README.md`), so the owner UI leg in C04
is consistent with repo practice; the existing `create-mcp-clients.sh`
operator script is the precedent for the few realm objects that do
get scripted, and C04/Q4 already resolved this client as owner-UI.

### 5. First-boot implications: `MEDIARIUM_ADMIN_*` and the preset API key

Both are optional for SSO and load-bearing for the pilot as planned.
`MEDIARIUM_ADMIN_USERNAME`/`_PASSWORD` create the first admin only
when no account exists, need a valid username and 8–72 char password,
and the API key (optional, ≥32 chars, no control characters) is
attached to that account as a hash-only key
(`internal/api/setup.go:83-130`; `internal/auth/auth.go:637-641`).
Setting the API key alone creates nothing — the username/password
check runs first. Once an account exists, changing or removing the
variables does nothing, so leaving the C01 `*_FILE` ExternalSecret in
place permanently is harmless.

If they are omitted, the wizard creates the first local admin
instead — still a local user, still the bootstrap admin required by
§1 — with a one-time `setup_code` from the log when accessed
outside the home network (`internal/api/setup.go:71-81`). The
consequence that matters is the preset API key: C04's `/metrics`
design authenticates with the C01 preset key and forbids a
UI-generated fallback. Omit `MEDIARIUM_ADMIN_API_KEY_FILE` and there
is no preset key, the `/metrics` check fails, and C04 is `BLOCKED`
as written until a separate owner decision creates a UI key and a
new Bitwarden item. Keep the preset key even in an SSO-only end
state: it is automation access independent of Keycloak, and turning
password sign-in off does not revoke API keys.

### Contradictions and how to weigh them

1. **C04 AC 4 vs Files in scope on `mediarium-sso`.** Resolved in §3:
   the Bitwarden item exists as a staging/recovery copy; no chart
   entry consumes it. Not a defect, but the distinction is
   undocumented in the chunk and should be written in.
2. **"Last admin who can sign in" (docs) vs the code's guard.**
   `otherAdmins` counts enabled admins regardless of whether an
   OIDC-only admin could actually sign in during a Keycloak outage
   (`internal/auth/accounts.go:145-152`). Weigh the code: retaining
   the local admin is the break-glass, not the guard.
3. **"SSO-only" vs deleting the local account.** Turning the
   password form off is safe and self-healing; deleting/disabling
   the local account is a different, guarded operation needing a
   second admin (§1). Do not conflate them in C04.
4. **`groups` scope vs `groups` mapper.** Mediarium's UI scope
   string does not create the claim; the Keycloak mapper does, and
   it must target the ID token or UserInfo (§4). Prior RESEARCH §3
   said "client-scope mapper" — verified, and sharpened here.
5. **Prior RESEARCH §3 "client secret stored encrypted and never
   returned".** Verified and strengthened: the read-back payload
   blanks the secret (`oidc_signin.go:412-418`) and the handler
   refuses API keys outright (`access.go`).

### Implications for C04 (no new chunk needed)

1. **Do not add an OIDC `ExternalSecret`, `envFrom` or settings-file
   block.** Upstream makes all three impossible; a template would be
   dead code that implies a delivery path that does not exist.
   C04's UI-only shape stands.
2. **Amend C04 (plan change, not a new chunk)** to record the
   local-admin rule explicitly: keep the local admin account
   enabled after OIDC works; only the password *form* may be turned
   off, and only after a proven SSO admin sign-in. Add a
   break-glass check (sign in with the local admin, or set
   `MEDIARIUM_DISABLE_SSO=1` in a test) before marking OIDC done.
3. **Document `mediarium-sso` as a staging/recovery copy only**:
   owner copies client id/secret from Bitwarden into the UI once;
   on Keycloak secret regeneration, re-enter in the UI and update
   the Bitwarden copy in the same step. Rotation is manual by
   design — state it, don't hide it.
4. **Keep C01's `MEDIARIUM_ADMIN_*_FILE` + preset API key.** They
   are the bootstrap and the `/metrics` gate; dropping them is a
   C04 redesign, not a cleanup.
5. **Groups mapper is pilot-optional.** Only required if an
   `adminGroup`/`viewerGroup`/`allowedGroup` is set; if the owner
   wants group-based admin, the mapper must target the ID token or
   UserInfo and the owner must be in the group before first SSO
   sign-in.

### Open questions

1. Does the pilot want an `adminGroup` (needs the `groups` mapper
   and group membership) or just the single SSO user plus the
   retained local admin? This decides whether the mapper is a
   blocker or a nice-to-have.
2. Who owns Keycloak secret rotation procedure (regenerate →
   UI re-entry → Bitwarden update)? No automation is possible;
   record the owner leg in C04, don't leave it implicit.
3. Kubernetes break-glass for `reset-password`: upstream documents
   only `docker exec`; the K8s equivalent is pod exec, which agents
   must not do — document it as an operator-only step in C04, or
   decide the pilot relies on the retained local admin instead.
4. Keep the `MEDIARIUM_ADMIN_*` `*_FILE` mounts permanently, or
   remove them after first boot? Harmless either way (no-op once an
   account exists); the preset API key must stay regardless.

### Sources (this round)

- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/accounts.md
  (Ways to sign in / OIDC / groups / Turning password sign-in off /
  If you are locked out / forgotten administrator password)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/INSTALL.md
  (Setting up without a browser, Secrets from files, Backup and
  restore, `MEDIARIUM_DISABLE_SSO`)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/config-file.md
  (blocks and lists; accounts not in the file)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/config-as-code.md
  (sign-in settings excluded; nothing applied with no admin yet)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/reference/environment.md
  (no `OIDC_*` var; `MEDIARIUM_ADMIN_*`, `MEDIARIUM_DISABLE_SSO`)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/reference/settings-keys.md
  (`auth.oidc` encrypted, browser-session only; `auth.local_signin`)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/api/setup.go
  (`CreateAdminFromEnv`, setup code, API-key minimum)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/api/handlers_auth.go
  (`handleCreateAdmin` first-run only)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/api/oidc_signin.go
  (`oidcPayload` blanks secret; `PUT /api/auth/oidc` requires public
  URL + discovery; blank-secret keep rule)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/api/server.go
  (OIDC routes in the `admin` group)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/api/access.go
  (`requireSession` refuses API keys)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/api/signin_methods.go
  (`localSignInOn`, `CanTurnOffLocal`, `oidcActive`/`DisableSSO`)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/auth/auth.go
  (`CreateFirstAdmin`, `Authenticate` non-local refusal, `ResetPassword`
  local-only, `AddAPIKey` hash-only)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/auth/accounts.go
  (`ErrLastAdmin`, `otherAdmins`, delete/disable guards)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/auth/identity.go
  (`SyncExternalRole` never demotes the last admin)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/oidcauth/oidcauth.go
  (`Config` fields/defaults, `Check` requires secret, PKCE S256,
  ID-token-then-UserInfo claim fallback, token exchange uses secret)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/settings/settings.go
  (`Set` encrypts; `KeyAuthOIDC` note)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/cmd/app/resetkey.go
  (encrypted settings rows cleared on `secret.key` loss)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/cmd/app/resetpassword.go
  (shell-only, no HTTP equivalent)
- https://api.github.com/repos/rdborg/Mediarium/releases (`v4.2.1`
  first-admin env vars, first-start only)
- https://www.keycloak.org/docs/latest/server_admin/index.html
  (Basic configuration: confidential / Standard Flow / PKCE S256 /
  exact redirect URIs; Confidential client credentials: secret
  generation and regeneration)
- Repo grounding: `charts/mediarium/{values.yaml,templates/secret-mediarium.yaml}`
  (no OIDC entry; first-admin `*_FILE`), `charts/coder/templates/secret-coder.yaml`
  (`ea_client_id` username / `ea_secret` password LOGIN precedent),
  `scripts/warpgate-keycloak/README.md` (Keycloak not managed as
  code; LOGIN handoff), `chunks/C01.md`, `chunks/C02.md`, `chunks/C04.md`

## Focused round — Why SSO fails on `library.spencerslab.com` (second host, owner report)

Owner report: SSO works on `mediarium.spencerslab.com` but not on
`library.spencerslab.com` (same backend `media-mediarium:8264`; the
proxy-local hub preserves the `Host` header, and the media `library`
Ingress now serves that host too). The screenshot was unreadable, so
this round is determined from upstream source read directly at
`main` (tree `67107b9`), plus this checkout's chart/proxy grounding
(`charts/mediarium/templates/configmap-mediarium-config.yaml` sets
`publicUrl: https://mediarium.{{ .Values.domain }}`,
`services/media/prod/values.yaml` `library:` → `media-mediarium:8264`,
`services/proxy-local/prod/values.yaml` `library: target: mediarium`
behind the hub forward-auth chain, `charts/traefik/templates/middleware-oidc-keycloak.yaml`).

### TL;DR

- The callback is built from the single configured
  `server.public_url` (`https://mediarium.spencerslab.com`), never
  from the incoming `Host` — so starting on `library.*` still sends
  the browser to Keycloak with the `mediarium.*` `redirect_uri`, and
  Keycloak correctly returns it to `mediarium.*`.
- That cross-host return is what breaks: the `mediarium_oidc`
  binding cookie is host-only, so the callback on `mediarium.*`
  finds no binding cookie and fails `state` — before any token
  exchange. It is not a Keycloak `redirect_uri` mismatch.
- Mediarium is single-host by design: one scalar `server.public_url`,
  no multi-URL/host list, and the session cookie is host-only too,
  so a session made on `mediarium.*` is not sent to `library.*`.
- Fix: neither an extra Keycloak redirect URI nor a repo/proxy
  change alone fixes it. True multi-host SSO needs an upstream
  change; until then `library.*` is password-only (behind hub
  forward-auth), and SSO stays `mediarium.*`-only.

### 1. How the `redirect_uri` / callback URL is built

`handleOIDCStart` and `handleOIDCCallback` both call
`oidcRedirect()` (`internal/api/oidc_signin.go`), which is
`oidcauth.RedirectURL(s.configuredPublicURL())`.
`configuredPublicURL()` (`internal/api/signin_methods.go`) reads the
single settings row `settings.KeyPublicURL` = `"server.public_url"`,
trims whitespace/trailing `/`, and returns it. `RedirectURL`
(`internal/oidcauth/oidcauth.go`) parses that value, requires
`http`/`https` plus a host, drops user/query/fragment, and appends
`/api/auth/oidc/callback` (a path already present in the public URL
is kept — `TestRedirectURL` in `internal/oidcauth/oidcauth_test.go`).

No `Host`, `X-Forwarded-Host` or request URL is read anywhere on
this path. The header comment in `oidc_signin.go` states the reason
explicitly: "The callback address is made from the public address
in the settings, never from the request, so a forged Host header
cannot make the provider send a code anywhere else." The upstream
test `TestOIDCNextAndRedirectAddress` (`internal/api/signin_oidc_test.go`)
proves it: a start request with `Host: evil.example.com`,
`X-Forwarded-Host: evil.example.com` and `Origin:
https://evil.example.com` still returns `redirect_uri =
<publicURL>/api/auth/oidc/callback`. Hub Host preservation is
therefore irrelevant to the `redirect_uri` — it is never consulted.

Both ends recompute the same canonical value, and `Begin` stores
it in the server-side pending entry while `Finish` refuses if
`pend.redirect != redirect` ("the setup changed during the
sign-in"). So a callback that *did* arrive on a second host would
pass the redirect-string check; the failure below happens earlier,
on the binding cookie.

### 2. What exactly fails on `library.spencerslab.com`

Sequence when the sign-in is started on `library.*`:

1. `handleOIDCStart` sets the `mediarium_oidc` binding cookie on
   the **library** host only (see §4), then redirects the browser
   to Keycloak with `redirect_uri=https://mediarium.spencerslab.com/api/auth/oidc/callback`.
2. Keycloak accepts it — that URI is registered and the
   `mediarium.*` flow works — and sends the browser back to
   **`mediarium.*`**, never to `library.*`.
3. `handleOIDCCallback` on `mediarium.*` reads the
   `mediarium_oidc` cookie: the browser has none for that host.
   It clears (no-op), then `Finish` finds `binding == ""` and
   returns `CodeState` ("the browser that finished the sign-in is
   not the one that started it"). The handler maps that to
   `/?signin_error=state` on the `mediarium.*` host — the docs'
   "started in another browser" wording. The pending state/nonce
   are consumed either way, so retrying the same return cannot
   succeed.

So the failure is **not** a Keycloak `redirect_uri` mismatch
(Keycloak never sees a `library.*` URI from Mediarium, and the
`mediarium.*` URI it does see is valid), and **not** Mediarium
refusing the second host outright or a discovery problem. It is
the host-only binding cookie breaking a deliberately cross-host
return. The second barrier is the session: on success the
`mediarium_session` cookie is set on `mediarium.*` only and the
browser lands on `URLBase + next` (`/`) on that host. A later
visit to `library.*` has no session cookie, so it is
unauthenticated again. Password sign-in works per-host because it
sets its own host-only session cookie on whichever host was used;
OIDC cannot, because its callback is pinned to one host.

If the unreadable screenshot showed a Keycloak "Invalid
parameter: redirect_uri" page rather than the Mediarium
`signin_error=state` page, this model is wrong for that attempt
(e.g. the client did not yet have the `mediarium.*` URI then) —
see Open questions. The checkable prediction from this round is a
Mediarium log line `auth: single sign-on failed` with `code=state`.

### 3. Is more than one public URL / host supported for OIDC?

No — single-host by design. Evidence:

- `server.public_url` is one scalar string: `KeyPublicURL` in
  `internal/settings/settings.go`, `PublicURL *string` in
  `internal/api/handlers_settings.go`, validated as one
  `checkHTTPURL` value in `internal/api/settings_validate.go`,
  shown as a single input in `web/src/components/PublicAddress.tsx`,
  and reported as a single `RedirectURL` in `oidcPayload`.
- There is no `public_urls` list, host allowlist, or
  per-host redirect setting anywhere: `oidcauth.Config` carries
  only one provider (issuer/client/scopes/claims), and enabling
  OIDC (`handlePutOIDC`) requires exactly one parseable public
  URL plus a live discovery document; `oidcActive` re-checks the
  same single value on every start/callback.
- Docs say the same: `docs/accounts.md` (Single sign-on, step 1)
  — "Set the address you open Mediarium at … Mediarium builds the
  return address from it, never from what a browser sends."
  `server.public_url` also drives passkeys (`passkeyOriginOf`:
  rpID = that host; docs: "opened at a different address,
  passkeys don't show up") and notification links.

Adding `https://library.spencerslab.com/api/auth/oidc/callback`
to the Keycloak client therefore does nothing: Mediarium never
sends that URI, Keycloak never returns there, and `Finish`
expects the `mediarium.*` one. Keycloak's exact-match rule
(Keycloak Server Administration Guide, "Valid Redirect URIs")
only matters for the one URI Mediarium actually sends.

### 4. Other host-dependent OIDC behaviour

- **Issuer discovery: not host-dependent.** `providerFor(issuer)`
  (`internal/oidcauth/oidcauth.go`) caches discovery by issuer
  only and go-oidc checks the issuer reported by the discovery
  document against the configured one. The start, callback,
  `Test the provider` and enable-time discovery all use the
  issuer, never the incoming host.
- **State / nonce / PKCE: server-side, not host-keyed.** The
  pending entry is keyed by `state` (10-minute TTL, single-use);
  nonce and PKCE verifier are checked against that entry, and
  the ID-token issuer/audience/expiry checks are unaffected by
  host. Only the browser-binding proof is a cookie, and it is
  the host-dependent part.
- **Binding cookie is host-only.** `setBindingCookie`
  (`internal/api/oidc_signin.go`) sets
  `Name: mediarium_oidc`, `Path: <URLBase>/api/auth/oidc`,
  `HttpOnly`, `SameSite=Lax` (deliberately Lax: the browser
  returns from the provider cross-site), `MaxAge = StateTTL` —
  and **no `Domain` attribute**, so the browser scopes it to the
  host that set it. `TestOIDCBindingCookie` asserts exactly this
  shape (and `Secure` when `X-Forwarded-Proto: https` arrives
  from a trusted proxy).
- **Session cookie is host-only too.** `SetSessionCookieAt`
  (`internal/auth/middleware.go`): `Path: /` (or `URLBase`),
  `HttpOnly`, `SameSite=Strict`, again **no `Domain`**. A
  session made on one host is never sent to the other.
- **`Secure` flag / trusted proxies: secondary, not the failure.**
  `isHTTPS` (`internal/httpsec/proxies.go`) trusts
  `X-Forwarded-Proto`/`Forwarded` only from a trusted proxy
  (`TRUSTED_PROXIES`; empty = `private`, RFC 1918/CGNAT/loopback).
  This chart sets neither `TRUSTED_PROXIES` nor
  `ALLOWED_ORIGINS`, so the default likely covers the Traefik
  hops — but even a non-Secure cookie is sent over HTTPS, and
  the OIDC start/callback are GETs (the CSRF gate passes GETs),
  so this cannot explain the `library.*` failure.
- **Hub forward-auth is a separate gate, not Mediarium SSO.**
  `library.*` on proxy-local carries the
  `kube-system-oidc-keycloak@kubernetescrd` middleware
  (`charts/traefik/templates/middleware-oidc-keycloak.yaml`:
  `keycloakopenid` plugin, `UseAuthHeader: "false"`,
  `TokenCookieName: AUTH_TOKEN`, `Scope: openid`) — a Keycloak
  login for the hub, before Mediarium is reached. Mediarium's
  own reverse-proxy sign-in (`internal/api/proxy_signin.go`) is
  off by default and only signs in when an admin sets a header
  plus the proxy's addresses in the UI; this chart sets
  neither, and `validProxyHeader` rejects `X-Forwarded-*`
  names. So hub authentication does not sign the user into
  Mediarium, does not inject an identity Mediarium trusts by
  default, and does not break the callback (the callback host,
  `mediarium.*`, bypasses the hub). It only explains why
  `library.*` first bounces to `login.*` — a different
  "SSO" from the Mediarium OIDC flow in C04.

### Fix recommendation

- **Owner Keycloak leg alone: no fix.** Adding the `library.*`
  callback URI to the client is harmless but inert (see §3).
  It is only needed if/when Mediarium can actually send it.
- **Repo / proxy change alone: no complete fix.** Pointing the
  chart's `publicUrl` at `library.*` moves SSO capability to
  that host and breaks `mediarium.*` symmetrically. Redirecting
  `library.*` `/api/auth/oidc/*` to `mediarium.*` would stop
  the error but land the session on `mediarium.*` only —
  `library.*` would still be unauthenticated. Do not record
  either as a fix in C04/C07.
- **Both (upstream + owner): the only true multi-host fix.**
  An upstream change is required, either (a) an allowlist of
  public URLs with per-request selection of the matching one
  (trusted-proxy `Host`/`X-Forwarded-Host` validated against
  the allowlist, used for `redirect_uri` and the binding
  cookie), or (b) parent-domain (`Domain=.spencerslab.com`)
  binding/session cookies so a flow started on one host
  completes on the other. Either way the owner then adds both
  redirect URIs to the Keycloak client. This is an upstream
  feature request, not a repo-side patch.
- **Accepted state until then (recommended):** SSO is
  `mediarium.*`-only. `library.*` is hub forward-auth plus
  Mediarium password sign-in (per-host session). Keep
  `server.public_url = https://mediarium.spencerslab.com`
  (the chart ConfigMap already does). Record the `library.*`
  OIDC failure as an expected upstream limitation in C04/C07,
  not a defect to fix by Keycloak or proxy tweaks.
- **Separate design, not a drop-in fix:** enabling Mediarium's
  proxy sign-in trusting the hub's identity header would make
  `library.*` hub-authenticated without the OIDC flow, but it
  needs its own research round (which header the
  `jmcarbo/keycloakopenid` fork actually injects, the proxy
  addresses Mediarium should trust, account-name matching) and
  it applies backend-wide, not `library.*`-only. Do not adopt
  it as the answer to this report without that round.

### Implications for the plan

1. C04 AC 1 stays `mediarium.*`-only; do not add a `library.*`
   sign-in criterion. C07 should state that hub access is
   forward-auth + password, and that Mediarium OIDC on
   `library.*` is expected to fail (`signin_error=state`) on
   the current upstream — not a C07/C04 defect.
2. No Keycloak change and no chart/proxy change is warranted
   for this report. The only new work, if the owner wants both
   hosts to do SSO, is an upstream feature request plus the
   later owner leg adding the second redirect URI.
3. Verify the live symptom once (Mediarium log `code=state`
   vs a Keycloak error page) before closing this as the
   accepted limitation — the screenshot was unreadable, so
   this diagnosis is upstream-evidence-only.

### Open questions

1. Live symptom check: does the `library.*` attempt end on
   `mediarium.*` with `?signin_error=state` (predicted here),
   or on a Keycloak `redirect_uri` error page (which would
   mean the client lacked the `mediarium.*` URI at that time)?
2. Does the owner need `library.*` as a *primary* SSO host
   (then switch the single canonical `public_url` to it and
   accept `mediarium.*` losing OIDC), or both hosts equally
   (then only the upstream change above helps)?
3. Would upstream accept an allowlist of public URLs, or
   parent-domain cookies? The request should cite
   `oidc_signin.go` / `oidcauth.go` and the host-only
   `mediarium_oidc` / `mediarium_session` cookies.

### Sources (this round)

- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/api/oidc_signin.go
  (`oidcRedirect`, `setBindingCookie`/`clearBindingCookie`,
  `handleOIDCStart`, `handleOIDCCallback`, `handlePutOIDC`,
  `handleTestOIDC`)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/oidcauth/oidcauth.go
  (`Config`, `Begin`/`Finish` pending + redirect check,
  `providerFor`, `RedirectURL`, `CookieName`, `StateTTL`)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/api/signin_methods.go
  (`configuredPublicURL`, `oidcActive`, `passkeyOriginOf`)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/settings/settings.go
  (`KeyPublicURL = "server.public_url"`)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/api/handlers_settings.go
  (`PublicURL` single field) and
  https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/api/settings_validate.go
  (single `checkHTTPURL`)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/auth/middleware.go
  (`SetSessionCookieAt` / `ClearSessionCookieAt`: path, Strict,
  no `Domain`)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/httpsec/proxies.go
  (`ParseProxies` default `private`, `IsHTTPS`, `PublicHosts`)
  and `internal/api/security.go` (`isHTTPS`)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/api/proxy_signin.go
  (reverse-proxy sign-in off by default; header/address config)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/api/signin_oidc_test.go
  (`TestOIDCNextAndRedirectAddress`, `TestOIDCBindingCookie`,
  `TestOIDCCallbackAttacks`)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/internal/oidcauth/oidcauth_test.go
  (`TestRedirectURL`)
- https://raw.githubusercontent.com/rdborg/Mediarium/main/docs/accounts.md
  (Single sign-on step 1; passkeys tied to the public address)
- https://www.keycloak.org/docs/latest/server_admin/index.html
  (Valid Redirect URIs: exact, case-sensitive matching)
- Repo grounding: `charts/mediarium/templates/configmap-mediarium-config.yaml`
  (`publicUrl: https://mediarium.{{ .Values.domain }}`),
  `charts/mediarium/values.yaml` (no `TRUSTED_PROXIES` /
  `ALLOWED_ORIGINS`), `services/media/prod/values.yaml`
  (`library:` → `media-mediarium:8264`),
  `services/proxy-local/prod/values.yaml` (`library: target:
  mediarium`), `charts/traefik/templates/middleware-oidc-keycloak.yaml`,
  `chunks/C04.md`, `chunks/C07.md`