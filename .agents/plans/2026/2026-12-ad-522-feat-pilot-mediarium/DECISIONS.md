# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|coord|human), decision, alternatives rejected, why.

## Conventions

- Path B only: new `charts/mediarium` + `charts.mediarium` entry in
  `services/media/prod/values.yaml`; never the umbrella `Chart.yaml`
  (EXPLORE §2). Namespace `default`, release name `media-mediarium`.
- app-template 5.0.1 as the sole dependency, all workload keys nested under
  `app-template:` (anti-hybrid law; `charts/prowlarr` is the exemplar).
  Config PVC is hand-written in the chart
  (`charts/mediarium/templates/pvc-mediarium-default.yaml`), referenced as
  `existingClaim: *chartName`; the shared library is
  `existingClaim: media` mounted at `/media` (persistence key `media`) —
  never recreate the static PV/PVC. qBittorrent already mounts the same
  `media` claim at `/media`, so the same-path assumption holds by
  construction.
- Secrets: ExternalSecret + Bitwarden only, `bitwarden-login` store,
  `OVERRIDE_VIA_CUSTOM_VALUES` placeholders in the chart, real UUIDs only in
  `custom-values/media/prod-values.yaml`. No `kubectl apply`, no
  hand-bumped versions, no real secrets in repo files.

## Decisions

- 2026-12-27 plan: Pin the plain image `ghcr.io/rdborg/mediarium:4.2.2`
  (`pullPolicy: IfNotPresent`), no `-full`, no 58264 Service, no entrypoint/
  command override, in-app self-update disabled. Alternatives rejected:
  `-full` (336 MB, FlareSolverr bundled — Q11), `latest`/`4.2` rolling tags
  (repo pinning rule), an official chart (none exists, RESEARCH §1.1).
- 2026-12-27 plan: Non-root start (`runAsUser`/`runAsGroup`/`fsGroup` 1000,
  `OnRootMismatch`, `supplementalGroups: [2000]`), `PUID`/`PGID` 1000 in env.
  Alternative rejected: root-start with entrypoint `chown` — the repo's
  non-root posture wins; Q6 keeps root-start as the C01 fallback if the
  entrypoint cannot write `/config` as UID 1000 (RESEARCH §1.2).
- 2026-12-27 plan: First-admin bootstrap only via `*_FILE` (Secret volume at
  `/run/secrets`, `MEDIARIUM_ADMIN_USERNAME_FILE`/`_PASSWORD_FILE` from one
  Bitwarden LOGIN item `mediarium`). Downloader/indexer/OIDC secrets are
  never env-injected (RESEARCH §5); qB credentials ride `envFrom` only for
  `${QB_PASSWORD}` substitution at apply-at-start (Q13). No preset
  `MEDIARIUM_ADMIN_API_KEY` (Q7).
- 2026-12-27 plan: Settings file as a parent-side ConfigMap mounted read-only
  with `subPath` at `/config/mediarium-config.yaml`, applied at start;
  CLI/API `config apply` is the C03 fallback if the mount or the
  apply-at-start toggle fails. Alternative rejected: mounting a ConfigMap
  over `/config` itself (shadows the PVC) and UI-only configuration (not
  config-as-code). `usenetClient` has no config-file block (RESEARCH §2.2),
  so SABnzbd routing is never attempted declaratively.
- 2026-12-27 plan: `torrent.enabled` stays unset in the pilot until C06
  proves qB grabs still work with it set. Alternative rejected: setting
  `torrent.enabled = 0` up front — the interaction with an external client
  is unspecified upstream (RESEARCH §2.3).
- 2026-12-27 plan: Public exposure via the full trio (media
  `ingress.subdomains.mediarium` with `serviceName: mediarium`, proxy-local
  `proxy.subdomains.mediarium` with `target: mediarium`, proxy-remote
  `mediarium: enabled: true`) so OIDC has a public `server.public_url`.
  Alternative rejected: mesh-only pilot (no public host for the OIDC
  redirect, and a later hub route without proxy-remote repeats the slskd
  default-cert trap).
- 2026-12-27 plan: OIDC is a UI-only, post-deploy step against an
  owner-created Keycloak client; the chart carries no `mediarium-sso`
  env/ExternalSecret (unlike MediaManager). Metrics uses a gated
  `ServiceMonitor` with a bearer secret created after first boot — never
  the unauthenticated D-8 `k8s.grafana.com/*` annotations.
- 2026-12-27 plan: Music import runs read-only against an owner-made copy
  at `/media/Music-pilot` (`MUSIC_DIR`), with Lidarr and betanin/beets kept
  authoritative and no write role granted until the owner reviews C05.
  Alternative rejected: pointing Mediarium at the live `/media/Music` —
  the card requires a copy and an explicit write-access decision.
- 2026-12-27 plan: Torrent-only pilot; SABnzbd/Usenet deferred (Q1, C06
  gate). Alternative rejected: adding a SABnzbd chart in this run — a
  second service and a second pilot, with no upstream declarative path
  for its routing anyway.

## Deferred

- SABnzbd deployment and Usenet routing (Q1) — follow-up card, decided in C06.
- FlareSolverr pod for Cloudflare-protected indexers (Q11) — only if
  C03/C06 shows a need.
- Granting Mediarium write access to the music library (Q10) — owner
  decision after the C05 comparison.
- Any official upstream Helm chart — plan as if it never arrives
  (RESEARCH §1.1).

## Rework — batched answers (2026-12-27, owner)

The draft's Q1–Q14 were answered in one batched round (recorded in
`QUESTIONS.md`). The entries below supersede the draft decisions above
where they conflict; the draft entries stay as history.

- 2026-12-27 rework: Resources are the owner's larger values —
  requests `250m`/`512Mi`, limits `2` CPU / `2Gi` for the mediarium
  container. Supersedes the draft's `100m`/`256Mi` → `1`/`1Gi`.
- 2026-12-27 rework: First-admin bootstrap presets the admin API key
  at first boot, via `*_FILE` from TWO Bitwarden items: `mediarium`
  (username + password → `MEDIARIUM_ADMIN_USERNAME_FILE` /
  `_PASSWORD_FILE`) and `mediarium-api-key` (password →
  `MEDIARIUM_ADMIN_API_KEY_FILE`). The preset key doubles as the
  `/metrics` admin key, so C04 generates no new UI key. Supersedes
  the draft's single-item, no-preset-API-key decision.
- 2026-12-27 rework: The qBittorrent URL travels with its credential.
  The `mediarium-qb` Bitwarden LOGIN item's URI field is pulled by
  the `bitwarden-uri` SecretStore into the `mediarium-qb`
  ExternalSecret as `QB_URL` (wyoming-openai precedent: the endpoint
  travels with the credential instead of being duplicated as a plain
  value), alongside `QB_USERNAME`/`QB_PASSWORD` from `bitwarden-login`.
  The ConfigMap uses `${QB_URL}` / `${QB_USERNAME}` / `${QB_PASSWORD}`
  substitution at apply-at-start via `envFrom`; no URL or placeholder
  ever appears in the ConfigMap template or `values.yaml`. Supersedes
  the draft's `<PLACEHOLDER>` URL in the ConfigMap template.
- 2026-12-27 rework: Mesh-only exposure. The media Ingress entry
  carries no `serviceName` (one mesh Ingress, no external-dns
  duplicate, EXPLORE §5) and there are NO `proxy-local` or
  `proxy-remote` entries. OIDC's `server.public_url` stays
  `https://mediarium.spencerslab.com`, reachable only from the
  media mesh/LAN — the owner must reach Mediarium from the mesh to
  complete the Keycloak callback (the issuer itself is public).
  Supersedes the draft's full public trio.
- 2026-12-27 rework: Music import runs against the LIVE library
  (`MUSIC_DIR=/media/Music`), not a copy. This raises the risk
  materially: a write by Mediarium would touch the authoritative
  library, so C05's hash/mtime before/after snapshot is a hard BLOCK
  on any difference, and no write role is granted regardless of the
  identification comparison. Supersedes the draft's `/media/Music-pilot`
  copy design.
- 2026-12-27 rework: FlareSolverr ships now, as a same-pod sidecar
  container on `localhost:8191` in the plain `ghcr.io/rdborg/mediarium:4.2.2`
  image. Rejected: the `-full` image (336 MB, Debian/Chromium,
  different entrypoint `dumb-init` + `run-full.sh` — the plain image's
  `su-exec`/`PUID`/`fsGroup` reasoning would not carry over) and a
  separate FlareSolverr pod/Deployment (extra Service and lifecycle
  for a helper that only needs to be reachable from Mediarium; the
  intra-pod `localhost` rule makes the sidecar the repo-shaped choice,
  gpt-researcher frontend/backend precedent). The sidecar pin is the
  newest published immutable tag verified at C01 dev time; the
  Mediarium setting pointing at `localhost:8191` must be confirmed
  from upstream docs in C02, never invented.
- 2026-12-27 rework: `torrent.enabled = 0` ships in the settings file
  from first boot. C03 verifies qB grabs still work with it set;
  reverting to unset is the fix if they break. Supersedes the draft's
  "leave unset until C06" deferral — C06 no longer re-probes it.
- 2026-12-27 rework: Q3, Q6, Q8, Q12, Q13 confirmed as the draft's
  recommended answers (assume ServiceMonitor bearer support and
  verify in C04; non-root 1000 + `fsGroup`; `subPath` mount verified
  in C03; downloadClient only with Prowlarr in the UI; `envFrom`
  ExternalSecret for qB). Q1 and Q4 confirmed as well (torrent-only,
  Usenet deferred; owner creates the Keycloak client in the UI,
  `mediarium-sso` Bitwarden item).

## Replan amendment — C04 OIDC/SSO focused research round (2026-12-28, plan)

Focused research round appended to `RESEARCH.md` (owner question:
do we have to have a local user if we use SSO, and why are there no
OIDC secrets?). Small amendment to `chunks/C04.md` only — no new
chunk, no change to C01/C02/C03/C05/C06, no chart, `STATE.json`,
`FRICTION.md`, or `QUESTIONS.md` edit; `plan_status` stays
`approved`. The amendment records, in C04:

- **Local-admin retention rule.** A local first admin is required
  at first boot only (OIDC is off by default, first-run is never
  auto-redirected, the settings file applies nothing with no
  administrator yet, and `PUT /api/auth/oidc` is admin-gated and
  refuses API keys). After a proven SSO admin sign-in the password
  *form* may go off, but the local admin account must stay
  enabled — deleting/disabling/demoting the last enabled admin is
  refused upstream (`ErrLastAdmin`). The retained local admin is
  the real break-glass: an OIDC-only admin cannot be rescued by
  `MEDIARIUM_DISABLE_SSO=1` and `reset-password` is local-only.
  C04 now requires a break-glass sign-in check before OIDC is
  marked done.
- **No OIDC secret/ExternalSecret in the chart, by upstream
  design.** OIDC is UI-only: `auth.oidc` is an encrypted
  settings-table row, no `OIDC_*` env var exists, and sign-in
  settings are excluded from the settings file — a chart
  `ExternalSecret` would have no consumer. The `mediarium-sso`
  Bitwarden LOGIN item (username = client_id, password =
  client_secret) is a staging/recovery copy only — never
  chart-consumed, never delivered by ArgoCD, with no
  `custom-values` entry. Rotation is manual: regenerate in
  Keycloak, re-enter in the Mediarium UI, update the Bitwarden
  copy. Do not add an OIDC `ExternalSecret` or config-file block.
- **`MEDIARIUM_ADMIN_*` `*_FILE` mounts stay permanently** and the
  preset API key stays: the `*_FILE` vars are first-start-only and
  harmless once an account exists, and C04's `/metrics` gate
  depends on the preset key.
- **Keycloak facts recorded in C04.** Confidential client,
  Standard Flow, PKCE S256, exact redirect
  `https://mediarium.spencerslab.com/api/auth/oidc/callback`; the
  `groups` claim needs a client-scope Group Membership mapper
  (claim name `groups`, default scope, ID-token target) —
  pilot-optional, group roles out of scope; the client may be
  created before or after first boot, only enablement is gated.

**Contradiction resolutions from the research round** (weighed
there; recorded here so C04 does not re-litigate them):

1. C04 AC 4 vs Files in scope on `mediarium-sso` — resolved:
   the Bitwarden item exists as a staging/recovery copy; no chart
   entry consumes it. Not a defect; the distinction was
   undocumented and is now written into C04.
2. Docs "last admin who can sign in" vs the code's guard —
   `otherAdmins` counts enabled admins regardless of whether an
   OIDC-only admin could sign in during a Keycloak outage. Weigh
   the code: retaining the local admin is the break-glass, not
   the guard.
3. "SSO-only" vs deleting the local account — turning the
   password form off is safe and self-healing; deleting/disabling
   the account is a different, guarded operation needing a second
   admin. C04 no longer conflates them.
4. `groups` scope vs `groups` mapper — the UI scope string does
   not create the claim; the Keycloak Group Membership mapper
   does, and it must target the ID token (UserInfo fallback only).
   Prior RESEARCH §3's "client-scope mapper" is verified and
   sharpened.
5. Prior RESEARCH §3 "client secret stored encrypted and never
   returned" — verified and strengthened: the read-back payload
   blanks the secret and the handler refuses API keys outright.

## Replan amendment — PVC into chart; shared-claim mount /media (2026-12-28, plan)

Text-only amendment reflecting two owner-directed changes already
landed in code; no chart/service code, `STATE.json`, `FRICTION.md`,
or `QUESTIONS.md` edit; `plan_status` stays `approved`.

- **PVC into chart.** The `mediarium` PVC moved from
  `services/media/prod/templates/pvc-mediarium-default.yaml` to
  `charts/mediarium/templates/pvc-mediarium-default.yaml` (commit
  `7ec65f6`, review APPROVED). The umbrella render no longer shows
  the `mediarium` PVC — the chart-only render does. The plan
  `## Commands` umbrella-render line, C01 Files in scope, and C02
  AC 4 were updated accordingly.
- **Media path `/media`, not `/data`.**
  `charts/mediarium/values.yaml` now mounts the shared `media`
  claim at `/media`, with `MOVIES_DIR: /media/Movies`,
  `MUSIC_DIR: /media/Music`, `DOWNLOADS_DIR: /media/Downloads/`,
  `TV_DIR: /media/TV`, `EBOOKS_DIR: /media/EBooks`,
  `AUDIOBOOKS_DIR: /media/AudioBooks`, and
  `OTHER_DIR: /media/Other`, and the persistence key renamed
  `data:` → `media:` (commit `cfe5b0e`; env-path case set and the
  three added `*_DIR` vars from commit `5ac61ab`, see the
  amendment below). Every Mediarium `/data` reference in the
  plan file, C01, C02 (AC 2), C03 (task + AC 3), C05, and this
  file was updated to `/media`; qBittorrent's own `/media`
  mounts and Jellyfin's `/config/data` are unchanged. The
  shared-claim mount is `/media`, and qBittorrent already
  mounts the same claim at `/media`, so the same-path assumption
  now holds by construction.

## Replan amendment — env-path case set (2026-12-28, plan)

Text-only amendment reflecting the chart correction already
landed in code (commit `5ac61ab`, awaiting review); no
chart/service code, `STATE.json`, `FRICTION.md`, or
`QUESTIONS.md` edit; `plan_status` stays `approved`.

- **Env-path case set.** `charts/mediarium/values.yaml` now sets
  exactly `MOVIES_DIR: /media/Movies`, `MUSIC_DIR: /media/Music`,
  `DOWNLOADS_DIR: /media/Downloads/` (trailing slash preserved),
  `TV_DIR: /media/TV`, `EBOOKS_DIR: /media/EBooks`,
  `AUDIOBOOKS_DIR: /media/AudioBooks`, and
  `OTHER_DIR: /media/Other` — the upstream-verified `*_DIR`
  names. The four previously lowercase paths are corrected to
  this case set and the three previously unset vars
  (`EBOOKS_DIR`, `AUDIOBOOKS_DIR`, `OTHER_DIR`) are added. The
  forward-looking references in the plan file (Q10), C01 (env
  list), C05, and this file were updated to these seven;
  `EXPLORE.md`'s betanin `/media/Music/automation` reference is
  betanin's path, already correct, and is unchanged.

## Replan amendment — Q9 reversal: proxy-local `library` (2026-12-28, plan)

Plan amendment only — no chart/service code, `STATE.json`,
`FRICTION.md`, or `QUESTIONS.md` edit; `plan_status` stays
`approved`. Adds chunk **C07** (wave 4, `depends_on: [C02]`),
amends the plan file's Goal, Out of scope, Initial Deployment,
Commands (exposure trio + proxy-local render + regression), chunk
table, wave order, Risks, and Q9 entry. The code portion does not
depend on C03's live checks; C07's live read-back is a separate
post-sync leg.

- **2026-12-28 rework: Q9 mesh-only → proxy-local hub access.**
  The owner now wants Mediarium added as a library to
  proxy-local, reachable at `library.spencerslab.com`.
  `proxy-remote` stays out — this is hub access only, not the
  full public trio the draft originally proposed. Supersedes
  the mesh-only exposure decision of the 2026-12-27 rework
  (and the draft's full-trio decision above it); the mesh-only
  media Ingress itself is untouched, and OIDC's
  `server.public_url` stays `https://mediarium.spencerslab.com`.
- **Shape: bare `target` only.** C07 adds one entry —
  `proxy.subdomains.library: target: mediarium` — in
  `services/proxy-local/prod/values.yaml`, beside the
  `music`/`betanin`/`audiomuse` media hops. Grounded in the
  templates, verified by render (`helm template --show-only`
  for the three `templates/proxy/*` files, `music` precedent):
  `proxy-service.yaml` unconditionally renders an ExternalName
  Service `<name>-service` → `<target | default $name>.<domain>:443`,
  so `target: mediarium` makes `library-service` point at
  `mediarium.spencerslab.com:443` (mesh DNS → media traefik);
  `proxy-ingress.yaml` then renders `library-ingress` with
  backend `library-service:443`, `wildcard-cert`, external-dns
  → `proxy-remote.<domain>`, and the default middleware chain
  (crowdsec + `kube-system-oidc-keycloak@kubernetescrd`
  forward-auth); `proxy-ingress-local.yaml` renders
  `library-local-ingress` (priority 100, LAN `ClientIP`) with
  the same pair. Forward-auth therefore applies on both the
  public Ingress and LAN traffic. Alternatives rejected:
  `service: media-mediarium` / `port: 8264` on the proxy-local
  entry (those are media-cluster backend fields — they would
  only override the hub Ingress backend to a Service that does
  not exist on proxy-local, while the ExternalName Service and
  LAN IngressRoute still use `library-service:443`; the
  `service`/`port` form is for proxy-local-local services such
  as `torrents`); `middlewares`/`ingressRoute`/
  `ssoRedirectPath` overrides (the default chain is the
  intended one, as on `music`); an omitted `target` (the
  default `<name>.<domain>` would be `library.<domain>`, which
  no cluster serves).
- **No media-side `serviceName`.** The existing
  `ingress.subdomains.mediarium` (`service: media-mediarium`,
  `port: 8264`, no `serviceName`) already renders exactly one
  `mediarium-ingress` serving `mediarium.spencerslab.com` —
  the `:443` hop the hub ExternalName resolves to (verified by
  `helm template services/media/prod --show-only
  templates/generic-ingress.yaml`). Adding `serviceName:
  mediarium` would only flip the `sameAsService` collapse to
  add an `external-dns: "enabled"` label, which is inert on
  media (no external-dns deployment; the target annotation is
  commented out) — not required. Alternatives rejected: a
  separate `library:` media key with `serviceName: mediarium`
  (the `music`/`lidarr` two-host shape) — it would render a
  second, media-served `library-ingress` bypassing hub
  forward-auth, and `library.` is hub-only by design.
- **No `proxy-remote` entry, accepted latent state.** The hub
  Ingress publishes a `library.<domain>` CNAME →
  `proxy-remote.<domain>` via external-dns even without an
  edge entry, so external clients reach an edge with no
  `library` route/cert — the same accepted baseline as
  `betanin`/`audiomuse` (recorded at the disabled `slskd`
  entry in `services/proxy-local/prod/values.yaml`). LAN
  reachability through the hub is the supported path; a
  `proxy-remote` enablement remains a separate owner decision.
- **Validation shape.** C07 is render-proven
  (`helm dependency build` + `--show-only` proxy-template
  render + `helm lint` on both umbrellas, trio greps,
  `git diff` regression — only
  `services/proxy-local/prod/values.yaml` may change) and
  closed by a read-only MCP read-back
  (`library-service` / `library-ingress` /
  `library-local-ingress` on proxy-local,
  `mediarium-ingress` on media). Unsynced at read time is a
  `BLOCKED` precondition, not a code failure.

## Replan amendment — `library.*` SSO accepted limitation (2026-12-28, plan)

Text-only amendment recording the focused OIDC-host research
round appended to `RESEARCH.md` ("Why SSO fails on
`library.spencerslab.com`"); no chart/service code, `STATE.json`,
`FRICTION.md`, or `QUESTIONS.md` edit; `plan_status` stays
`approved`. Amends `chunks/C04.md` (task, acceptance criterion 1,
Notes for dev) and `chunks/C07.md` (accepted-limitation section,
Notes pointer):

- **Canonical callback, host-only binding cookie.** Mediarium's
  OIDC callback is canonical: `oidcRedirect()` reads the single
  `server.public_url` setting, so starting sign-in on
  `library.spencerslab.com` still sends Keycloak the
  `mediarium.*` callback
  (`https://mediarium.spencerslab.com/api/auth/oidc/callback`).
  The failure on `library.*` is the host-only `mediarium_oidc`
  binding cookie (no `Domain`): the callback on `mediarium.*`
  finds no binding cookie and fails `CodeState`
  (`?signin_error=state`). This is not a Keycloak
  `redirect_uri` mismatch.
- **A `library.*` redirect URI alone is inert.** Adding
  `https://library.spencerslab.com/api/auth/oidc/callback` to the
  Keycloak client does nothing — Mediarium never sends it, so
  Keycloak never returns there. Multi-host SSO needs an upstream
  change (a public-URL allowlist with per-request selection, or
  parent-domain cookies). No Keycloak-only, chart, or proxy
  change is recorded as a fix.
- **Accepted interim state.** SSO is
  `mediarium.spencerslab.com`-only; `library.spencerslab.com` is
  hub forward-auth + password sign-in. C04's SSO acceptance stays
  on `mediarium.*` and the run is not gated on `library.*` SSO.
  The upstream feature-request option is noted only if both-host
  SSO is required.

## Replan amendment — canonical SSO host moves to `library.spencerslab.com` (2026-12-29, plan)

Text-only amendment on owner direction; no chart/service code,
`STATE.json`, `FRICTION.md`, or `QUESTIONS.md` edit;
`plan_status` stays `approved`. Amends the plan file (Status,
Goal, Commands, chunk table, Risks, Q9), `chunks/C02.md`
(ConfigMap task, new task, AC 6, Validation, Notes), `chunks/C03.md`
(config-file task, AC 2, Validation), `chunks/C04.md` (title,
Goal, owner-leg and UI tasks, accepted-limitation task, AC 1,
Validation, Notes), and `chunks/C07.md` (Notes, accepted-
limitation section, one no-change task). `RESEARCH.md` is left
as the evidence record of why `library.*` failed under the old
canonical host; this amendment supersedes its accepted-state
recommendation, it does not rewrite it. The earlier
`mediarium.*`-only SSO acceptance (2026-12-28, above) and the
mesh-only `public_url` decisions are reversed by this entry;
those entries stay as history.

- **Canonical public URL — the one dev change.** The
  config-as-code settings file's public URL moves to
  `https://library.spencerslab.com`: in
  `charts/mediarium/templates/configmap-mediarium-config.yaml`
  line 10, `publicUrl: https://mediarium.{{ .Values.domain }}`
  becomes `publicUrl: https://library.{{ .Values.domain }}`
  (`settings.publicUrl` / `server.public_url`). This is a
  post-done fix round against C02's template — C02's code
  owner — not a new chunk, and no other key, chart, or service
  file changes with it. After ArgoCD syncs it, the owner must
  re-apply the settings file (apply-at-start on restart, or the
  `GET/POST /api/system/config-file` check/apply path) and
  restart so the new canonical URL takes effect in the stored
  settings; a ConfigMap edit alone does not rewrite
  `server.public_url`. C03 verifies the applied value; C04
  gates OIDC enablement on it.
- **Keycloak client (owner leg).** The registered redirect URI
  becomes `https://library.spencerslab.com/api/auth/oidc/callback`.
  The `mediarium.*` callback is no longer needed: Mediarium
  never sends it once `public_url` is `library`, so registering
  it would be inert. C04's owner-leg text and acceptance
  criteria move to `library`: SSO sign-in via
  `library.spencerslab.com` through the proxy-local hub
  (forward-auth + OIDC).
- **Break-glass inversion.** `mediarium.*` becomes the
  password-only host: host-only cookies now make it the host
  where the local-admin password sign-in is the check (a
  `library.*` session is not sent to `mediarium.*`, and SSO
  started on `mediarium.*` sends Keycloak the `library.*`
  callback, whose binding-cookie lookup then fails
  `CodeState` — `?signin_error=state` on the `library.*`
  host). C04's break-glass check is therefore a
  `mediarium.*` password sign-in; the retained local admin
  account rule is unchanged.
- **Unchanged by design.** The proxy-local `library` entry
  (`target: mediarium` only), the media `library` ingress, and
  the ServiceMonitor work are not touched — only the canonical
  public URL and the SSO host expectations move.