# PLAN: Pilot Mediarium on the media cluster (AD-522)

feature: 2026/2026-12-ad-522-feat-pilot-mediarium
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.
Grounding: `EXPLORE.md` and `RESEARCH.md` in this folder (both DONE this run, 2026-12-27). Cite them by section; do not re-derive their facts.
Status: **approved** — the draft's Q1–Q14 were answered in the owner's batched round (2026-12-27, recorded in `QUESTIONS.md`) and this rework folds every answer in. No open questions remain. Amended 2026-12-29 (canonical SSO host `mediarium.spencerslab.com` → `library.spencerslab.com`; `plan_status` stays `approved`, see DECISIONS).

## Goal

Pilot Mediarium 4.2.2 as a new Path-B app-template chart (`charts/mediarium`) on the
single-node media cluster, alongside — never replacing — the existing arr stack
(Lidarr/Radarr/Sonarr/Prowlarr/betanin-beets all stay authoritative), with torrents
routed to the existing qBittorrent on proxy-local (`torrent.enabled = 0` from first
boot), a FlareSolverr sidecar in the same pod for Cloudflare-protected indexers,
OIDC via the infra Keycloak realm over the canonical `library.spencerslab.com` host (proxy-local hub, forward-auth + OIDC), a config-as-code
settings file applied at start, and authenticated `/metrics` scraping, plus
a proxy-local hub host (`library.spencerslab.com` → the media Ingress,
Q9 reversal, C07; `proxy-remote` still out). Prove the
read-only music-library import against the **live** library — hash/mtime
snapshot before and after, BLOCK on any write — before Mediarium is given any
write role.

## Out of scope

- No SABnzbd deployment, chart, or Usenet downloader wiring in this run — none
  exists anywhere in the repo (EXPLORE §3). Usenet is deferred (Q1, resolved);
  installing SABnzbd would be a second service and a second pilot.
- No change to Lidarr, Radarr, Sonarr, Prowlarr, betanin/beets, qBittorrent, or
  the static `media` SeaweedFS PV/PVC. No disabling, re-pointing, or
  `revision:` change on any existing `charts:` entry.
- No `-full` Mediarium image (FlareSolverr is a sidecar, Q11), no built-in
  torrent Service on 58264, no in-app self-update, no `URL_BASE` (root path
  only), no public edge exposure (`proxy-remote` stays out, Q9 as reversed
  by C07 — proxy-local hub access only).
- No Keycloak client creation from this repo (owner UI leg, Q4), no real
  secrets, no `kubectl apply`, no hand-bumped chart/image versions.
- No Lidarr settings migration (none exists upstream) and no move/rename of
  any library file.

## Initial Deployment

- Category: **media**. appName: **mediarium**. File:
  `services/media/prod/values.yaml`, entry `charts.mediarium`.
- Shape C01 authors (no `revision:`): `namespace: default`,
  `ServerSideApply: "false"` (prowlarr precedent, EXPLORE §2 Path B).
  `agent-deploy` adds `revision: ad-522-feat-pilot-mediarium` to that one
  entry at Initial Deployment. If deploy runs before C01 lands, deploy creates
  the entry in exactly this shape and C01 must not duplicate or reformat it.
  No other entry gets a `revision:` edit. Initial Deployment adds **no**
  `proxy-local` or `proxy-remote` entry — the media-cluster Ingress from
  C02 is the only exposure at deploy time, and no deploy step creates one.
  Hub access is C07's separate, later edit (proxy-local only, Q9 reversal);
  `proxy-remote` stays out.

## Commands

All commands run from the worktree root with `export PATH=$HOME/.local/bin:$PATH`
first (helm is not on the bare PATH). Dev runs them; review re-runs them; on
`-pr`, CI read-back (`build-charts.yaml` helm lint/package smoke via
`readonly-forgejo`) is the final gate for the pushed branch.

- lint: `helm lint charts/mediarium`
- template (chart only, no sentinel in output):
  `helm template mediarium charts/mediarium --set domain=spencerslab.com --set clusterName=media --set bitwardenIds.mediarium=test-uuid --set bitwardenIds.mediarium-api-key=test-uuid --set bitwardenIds.mediarium-qb=test-uuid`
  then `grep -E 'OVERRIDE_VIA_(CUSTOM_VALUES|APPSET)|OVERRIDE_NEEDED' <render>` must be empty, and the render must show the `mediarium` PVC from `charts/mediarium/templates/pvc-mediarium-default.yaml`. The same render must show the canonical public URL — `settings.publicUrl: https://library.spencerslab.com` (`server.public_url`, C02's `charts/mediarium/templates/configmap-mediarium-config.yaml`) — and no `publicUrl: https://mediarium.` value.
- template (service slice, the deploy shape): extract the `mediarium:` block
  from `services/media/prod/values.yaml` to a temp file (python3/yaml, as in
  `tests/services/dev-forgejo-runner.sh`) and render
  `helm template mediarium charts/mediarium -f <temp> --set domain=spencerslab.com --set clusterName=media --set bitwardenIds.mediarium=test-uuid --set bitwardenIds.mediarium-api-key=test-uuid --set bitwardenIds.mediarium-qb=test-uuid`.
- umbrella render: `helm template media services/media/prod --set domain=spencerslab.com --set clusterName=media` must show the single mesh-only `mediarium-ingress` Ingress and **no** `mediarium` PVC (the `mediarium` PVC is now rendered only by the chart-only render above, from `charts/mediarium/templates/pvc-mediarium-default.yaml`), and no other umbrella object changes.
- exposure trio grep (C02's mesh-only check, as amended by C07's Q9
  reversal): `grep -n 'mediarium' services/media/prod/values.yaml`
  (must hit `charts.mediarium`, `ingress.subdomains.mediarium` with
  **no `serviceName`**, and the `mediarium:` slice — unchanged by C07),
  `grep -n 'library' services/proxy-local/prod/values.yaml` (exactly
  one `library:` entry, `target: mediarium` only; `grep -c 'mediarium'
  services/proxy-local/prod/values.yaml` is **1**), and `grep -c
  'mediarium' services/proxy-remote/prod/values.yaml` plus `grep -c
  'library' services/proxy-remote/prod/values.yaml` (both must be
  **0** — no edge entry), and `grep -n 'mediarium'
  custom-values/media/prod-values.yaml` (one `mediarium:` block with
  `mediarium`, `mediarium-api-key`, and `mediarium-qb` keys). Before
  C07 lands the proxy-local counts are both **0** (C02's mesh-only
  state); C07 moves only the proxy-local count, never the media or
  proxy-remote ones.
- proxy-local render (C07): `helm dependency build
  services/proxy-local/prod`, then `helm template proxy-local
  services/proxy-local/prod --set domain=spencerslab.com --set
  clusterName=proxy-local --show-only
  templates/proxy/proxy-service.yaml --show-only
  templates/proxy/proxy-ingress.yaml --show-only
  templates/proxy/proxy-ingress-local.yaml` must show
  `library-service` (ExternalName `mediarium.spencerslab.com:443`),
  `library-ingress` (backend `library-service:443`, middlewares
  `kube-system-crowdsec@kubernetescrd,kube-system-oidc-keycloak@kubernetescrd`,
  `external-dns: "enabled"` → `proxy-remote.spencerslab.com`), and
  `library-local-ingress` (priority 100, same middlewares); plus
  `helm lint services/proxy-local/prod` and `helm lint
  services/media/prod` exit 0.
- custom-values matching: every `OVERRIDE_VIA_CUSTOM_VALUES` in
  `charts/mediarium/values.yaml` has a same-named key under `mediarium:` in
  `custom-values/media/prod-values.yaml`, and no UUID appears in `charts/` or
  `services/` (grep the UUID-shaped value back — must hit only custom-values).
- image pins: `grep -n 'ghcr.io/rdborg/mediarium' charts/mediarium/values.yaml`
  must show `tag: 4.2.2` with `pullPolicy: IfNotPresent`, never `latest`, and
  `grep -n 'ghcr.io/flaresolverr/flaresolverr' charts/mediarium/values.yaml`
  must show the newest published immutable tag verified at C01 dev time
  (record the registry lookup in `commands_run`), never `latest`.
- resources: rendered mediarium container shows requests `250m`/`512Mi`,
  limits `2` CPU / `2Gi`; the FlareSolverr sidecar shows its own requests
  `100m`/`512Mi`, limits `500m`/`1Gi`.
- renovate: `global-renovate` `validate_config` on the **inline** `configContent`
  of the edited `renovate.json` (never a path — the MCP runs isolated), plus
  `test_package_rules` for `ghcr.io/rdborg/mediarium` and
  `ghcr.io/flaresolverr/flaresolverr`.
- regression: `git diff main...HEAD --stat` must touch no `lidarr`/`radarr`/
  `sonarr`/`prowlarr`/`betanin`/`qbittorrent` values, no existing
  `charts:` entry other than the new `mediarium` one, and no
  `services/proxy-remote/**` file at all. The one sanctioned
  `services/proxy-local/**` touch is C07's single `library:` entry
  in `services/proxy-local/prod/values.yaml` — no existing
  `proxy.subdomains` entry, no media file.
- post-deploy (read-only, C03–C06): `readonly-media-kubernetes`
  `resources_list`/`resources_get` for Deployment/Service/Pod/ExternalSecret
  `media-mediarium`/`mediarium` (pod must read Ready 2/2 — mediarium +
  FlareSolverr sidecar), plus the app's own UI/API checks named in each
  chunk. No `kubectl apply`, no admin-tier MCP, no pod exec.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Chart core: workload + FlareSolverr sidecar, `/config` PVC, shared `media` claim, first-admin `*_FILE` secrets (username, password, preset API key), `charts.mediarium` entry, renovate rules | M | 1 | [] | Everything else renders against this chart and entry |
| C02 | Config-as-code + mesh-only exposure: settings-file ConfigMap (`downloadClient` via `${QB_URL}`, `torrent.enabled: 0`, canonical `settings.publicUrl: https://library.spencerslab.com`), mesh-only media ingress, FlareSolverr wiring | M | 2 | [C01] | Needs C01's chart, Service (8264), sidecar, and secret shape to mount the config file and route mesh traffic |
| C03 | First-boot verification (post-deploy, read-only): pod readiness, config-file apply-at-start, qB grab with `torrent.enabled = 0`, FlareSolverr sidecar, preset API key | M | 3 | [C02] | Only meaningful after ArgoCD syncs the ticket branch; proves the config file actually applies and `torrent.enabled = 0` does not break qB grabs before any auth/metrics work |
| C04 | Keycloak OIDC (owner client leg + UI enable over the canonical `library.spencerslab.com` host) and authenticated `/metrics` ServiceMonitor using the preset admin API key | M | 4 | [C03] | Needs a booted admin session to enter OIDC settings (browser-session only) and to prove the preset key authenticates `/metrics` |
| C05 | Read-only music import on the **live** library: snapshot, scan, album-identification comparison vs Lidarr/beets, BLOCK on any write | M | 4 | [C03] | Needs a booted pod with `MUSIC_DIR` on the live library; independent of C04 (no shared repo files) |
| C06 | SABnzbd/Usenet deferral record, resource observation, and pilot go/no-go sign-off | S | 5 | [C03, C04, C05] | Sign-off needs all three verdicts; the `torrent.enabled` outcome is decided in C03, not re-probed here |
| C07 | Hub access: `library.spencerslab.com` via proxy-local (`target: mediarium`), media ingress unchanged, no `proxy-remote` entry (Q9 reversal) | S | 4 | [C02] | Needs C02's media Ingress (the `:443` hop the hub ExternalName resolves to); no dependency on C03's live checks for the code portion — its live read-back is a separate post-sync leg |

## Wave order

1. C01
2. C02
3. C03
4. C04, C05, C07 (independent of each other; C05 touches no repo files, C07 touches only `services/proxy-local/prod/values.yaml` — run in id order or in parallel)
5. C06

## Risks / assumptions

- qBittorrent lives on **proxy-local**, not media (EXPLORE §3) — there is no
  in-cluster DNS name for it. Its URL travels with its credential: the
  `mediarium-qb` Bitwarden LOGIN item's URI field, pulled by the
  `bitwarden-uri` store into the `mediarium-qb` ExternalSecret as `QB_URL`
  and substituted as `${QB_URL}` at apply-at-start (Q2/Q13). Never write a
  qB URL into the ConfigMap template or any `values.yaml`.
- SABnzbd does not exist (EXPLORE §3) and `usenetClient` is not a config-file
  block (RESEARCH §2.2) — Usenet cannot be wired declaratively in this run.
- `/metrics` needs an admin API key (RESEARCH §4); the fleet's unauthenticated
  D-8 `k8s.grafana.com/*` annotations cannot authenticate, so a
  `ServiceMonitor` with a bearer secret is required, and its auth field is
  unverified against the bundled `prometheus-operator-crds` 34.0.0 (Q3 —
  verify in C04).
- `torrent.enabled = 0` interaction with an external download client is
  unspecified upstream (RESEARCH §2.3) — set from first boot per the owner
  answer, and C03 verifies qB grabs still work; reverting to unset is the
  fix if they break, not a re-plan (Q14).
- Exposure (Q9, as reversed by C07 and again 2026-12-29): `mediarium.spencerslab.com`
  still resolves only on the media mesh/LAN, but OIDC's canonical
  `server.public_url` is now `https://library.spencerslab.com`, so the
  owner completes the callback through the proxy-local hub host
  (`library.spencerslab.com`, crowdsec + Keycloak forward-auth,
  ExternalName hop to `mediarium.spencerslab.com:443`); Keycloak's issuer
  (`login.spencerslab.com`) is public, so only the hub host needs LAN
  reachability. If the owner cannot reach the hub host from their browser,
  C04 records OIDC as BLOCKED. C07's hub entry and the media `library`
  ingress are unchanged by the 2026-12-29 amendment — only the canonical
  public URL and the SSO host expectations move; `proxy-remote` stays out:
  the hub external-dns CNAME for `library.` points at an edge with no
  route, the accepted betanin/audiomuse baseline, so LAN is the supported
  path. The host-only binding/session cookies now cut the other way: a
  `library.*` session is not sent to `mediarium.*`, and `mediarium.*` is
  the password-only (break-glass) host.
- The live-library import (Q10) is higher risk than the draft's copy-based
  design: a write by Mediarium would touch the authoritative library.
  C05's hash/mtime snapshot gate is therefore a hard BLOCK, and no write
  role is granted regardless of the comparison outcome.
- FlareSolverr runs as a same-pod sidecar on `localhost:8191` (RESEARCH
  §1.2's separate-pod shape is rejected — see DECISIONS). The Mediarium
  setting that points at it must be confirmed from upstream docs in C02;
  an unconfirmed key is never invented.
- The entrypoint drops to `PUID`/`PGID` via `su-exec` only from root; the
  chart's non-root posture (Q6) relies on `fsGroup` instead.
- `media-seaweedfs-csi-driver` is already Degraded live (EXPLORE §2) —
  baseline noise, not a regression signal for this pilot.
- Human-in-the-Loop is the blank default (Deployment only; one new service,
  not LARGE). The batched question round has run and is folded in above;
  no further Planning stop fires.

## Open questions

All resolved in the owner's batched round (2026-12-27, recorded in
`QUESTIONS.md`). Each entry keeps the question, the owner's answer taken,
and the consequence it carries in this plan — so no guess the plan rests
on stays invisible to the reader.

- **Q1 (SABnzbd absence) — RESOLVED.** No SABnzbd exists anywhere in the repo — should this pilot install one, or stay torrent-only? — owner answer taken: torrent-only pilot; Usenet deferred, nothing installed — consequence: the card's Usenet-at-SABnzbd goal is explicitly unmet this run, recorded in C06, not silently dropped.
- **Q2 (qBittorrent URL) — RESOLVED.** From a media pod, which qBittorrent URL is reachable — and where should it live? — owner answer taken: URL from an env var in a secret/ExternalSecret (the `mediarium-qb` item's URI field via `bitwarden-uri`, substituted as `${QB_URL}`), NOT a placeholder in the ConfigMap template — consequence: C02/C03 verify the substitution and the grab, never a hard-coded URL.
- **Q3 (Prometheus ServiceMonitor bearer support) — RESOLVED.** Does the media cluster's `k8s-monitoring` Alloy consume `ServiceMonitor`s, and does `prometheus-operator-crds` 34.0.0 support `bearerTokenSecret`? — owner answer taken: assume yes, verify in C04 — consequence: C04 verifies the CRD schema read-only before writing the template and falls back to the `authorization` form if the field is absent.
- **Q4 (Keycloak client creation ownership) — RESOLVED.** Who creates the confidential `mediarium` client in the `SpencersLab` realm, and will it send the `groups` claim? — owner answer taken: owner creates it in the Keycloak UI; Bitwarden LOGIN item `mediarium-sso` — consequence: OIDC cannot be enabled until the client exists; a missing `groups` mapper only affects group-based roles, not sign-in.
- **Q5 (Resource requests/limits) — RESOLVED.** No upstream figures exist — what to start with? — owner answer taken: requests `250m`/`512Mi`, limits `2` CPU / `2Gi` — consequence: C01 ships those values; C06 records observed usage for the next bump.
- **Q6 (fsGroup / root-start) — RESOLVED.** Root-start with entrypoint `chown` via `PUID`/`PGID`, or non-root with `fsGroup`? — owner answer taken: non-root `runAsUser`/`runAsGroup`/`fsGroup` 1000, `fsGroupChangePolicy: OnRootMismatch`, `supplementalGroups: [2000]` — consequence: C03 checks first boot as UID 1000; a `readOnlyRootFilesystem` decision stays pending pilot evidence.
- **Q7 (First-admin secret shape) — RESOLVED.** Set a preset `MEDIARIUM_ADMIN_API_KEY` at first boot, or generate keys after boot? — owner answer taken: ALSO preset the admin API key at first boot — two Bitwarden items (`mediarium` username+password, `mediarium-api-key` password), all three delivered via `*_FILE` — consequence: C01 creates both items' plumbing and C04 uses the preset key for `/metrics` instead of generating a new one in the UI.
- **Q8 (Config-file apply-at-start + `subPath` mount) — RESOLVED.** Does a single-file `subPath` ConfigMap mount into the `/config` PVC apply at start, and what are the exact `systemOptions` keys that disable the self-updater? — owner answer taken: `subPath` mount, verify in C03 — consequence: C02 ships the single-file mount; C03 verifies apply-at-start with the CLI/API `config apply` fallback, and dev confirms `systemOptions` key names from upstream docs before writing any.
- **Q9 (Public exposure) — RESOLVED, then reversed in part (2026-12-28).** Mesh-only pilot, or the full public trio (media `serviceName` + proxy-local `target` + proxy-remote `enabled`)? — owner answer taken: mesh-only (NOT the full public trio) — consequence: C02 adds only a mesh-only media Ingress (no `serviceName`, no proxy entries); OIDC's `server.public_url` stays `https://mediarium.spencerslab.com` and the owner must reach it from the mesh (see Risks). **Reversal:** the owner now wants Mediarium as a proxy-local library — C07 adds one `proxy.subdomains.library` entry (`target: mediarium` only) so `library.spencerslab.com` forwards through the hub to the unchanged mesh-only media Ingress. No `serviceName` is added (the existing entry already serves the `:443` hop) and `proxy-remote` stays out, so this is hub access only, not the full public trio. **Second reversal (2026-12-29):** the canonical SSO host moves the other way — `server.public_url` / `settings.publicUrl` becomes `https://library.spencerslab.com` (C02's ConfigMap template, one-line dev change), the Keycloak redirect becomes `https://library.spencerslab.com/api/auth/oidc/callback` and the `mediarium.*` callback is no longer needed, and SSO sign-in is via `library.spencerslab.com` through the hub (forward-auth + OIDC); `mediarium.*` becomes the password-only break-glass host. This reverses the earlier `mediarium.*`-only SSO acceptance (2026-12-28 `library.*` limitation). The proxy-local `library` entry, the media `library` ingress, and the ServiceMonitor work are unchanged.
- **Q10 (Music import target + write gate) — RESOLVED.** Use a *copy* of the music library, or the live library directly? — owner answer taken: use the live library directly (NOT a copy) — consequence: C05 is read-only against the live `MUSIC_DIR=/media/Music` with a hash/mtime snapshot before and after and BLOCKS on any write; the increased risk is recorded in DECISIONS.md and no write role is granted.
- **Q11 (FlareSolverr) — RESOLVED.** Does the pilot need FlareSolverr for Cloudflare-protected indexers, and in what shape? — owner answer taken: add FlareSolverr now — consequence: C01 ships it as a same-pod sidecar container (plain `4.2.2` image kept, no `-full`, no separate pod); C02 wires it at `localhost:8191` and C03 verifies it.
- **Q12 (Indexers / Prowlarr) — RESOLVED.** Ship indexers in the config file, or link Prowlarr in the UI? — owner answer taken: downloadClient only, Prowlarr in UI — consequence: the config file ships `downloadClient` only and no indexers; Prowlarr linking (URL + API key, 6-hour sync) is UI-only, done after qB is proven; indexer priorities use `10`/`25`/`40`, never the legacy `1`/`2`/`3`.
- **Q13 (qBittorrent credential delivery) — RESOLVED.** Deliver qB credentials via `envFrom` for `${QB_*}` substitution at apply-at-start, or via `PUT /api/download-client` after boot? — owner answer taken: `envFrom` ExternalSecret — consequence: the `mediarium-qb` ExternalSecret renders `QB_URL`/`QB_USERNAME`/`QB_PASSWORD` and the main container consumes them via `envFrom`; `PUT /api/download-client` is the fallback if substitution fails.
- **Q14 (`torrent.enabled` interaction) — RESOLVED.** Does `torrent.enabled = 0` break grabs sent to an external download client? — owner answer taken: set `torrent.enabled = 0` now (from first boot), not deferred to C06 — consequence: C02 ships it in the settings file and C03 verifies qB grabs still work; reverting to unset is the fix if they break.