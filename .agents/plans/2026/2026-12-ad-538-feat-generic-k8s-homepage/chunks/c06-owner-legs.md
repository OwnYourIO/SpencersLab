# AD-538 C06 — owner-legs runbook (widget mints, Keycloak, ArgoCD, grafana, post-merge)

Paste-ready batch, per plan §Owner legs + R3 §E with the owner-round changes folded
(grafana KEPT Q4, wekan ics NEW Q11, OWM live Q16, qb dedicated Q14, hub-only argocd Q15).
Every leg name matches `charts/homepage/values.yaml` `generic-k8s.eso` (21 items / 28 legs);
unfilled items render NO leg (guard), so every row below is additive and safe to land in any
order. Item law: Bitwarden LOGIN items, single secret in the PASSWORD property, naming
`<service>-homepage` (R3 §B). Fill each UUID under the seat's `homepage:` block in the named
custom-values file, key path `generic-k8s.eso.items.<item-key>`.

## 1. Mints (16)

| # | Bitwarden item (chart items key) | Generate where | store/property → HOMEPAGE_VAR_* | fill in |
|---|---|---|---|---|
| 1 | `paperless-homepage` | Paperless admin → users → read-only user → set password; API token in that user's Paperless settings | login/password → `HOMEPAGE_VAR_PAPERLESS` | proxy-local, home |
| 2 | `sonarr` | Sonarr (media) → Settings → General → API Key | login/password → `HOMEPAGE_VAR_SONARR` | proxy-local, media |
| 3 | `radarr` | Radarr → Settings → General → API Key (one key covers radarr + radarr-4k, same backend) | login/password → `HOMEPAGE_VAR_RADARR` | proxy-local, media |
| 4 | `slskd-homepage` | Generate a random key; add as a SECOND `api_keys` entry `role: readonly` in slskd's config (the C06 chart edit renders it from this item; existing `tubifarry` readwrite untouched) | login/password → `HOMEPAGE_VAR_SLSKD` | proxy-local, media |
| 5 | `karakeep-homepage` | Karakeep (home) → Settings → API keys → new key | login/password → `HOMEPAGE_VAR_KARAAKEEP` | proxy-local, home |
| 6 | `immich-homepage` | Immich admin → Settings → API keys → NEW key scoped `server.statistics` ONLY (existing `8ef66a15` is the write-scoped analyze key — do not reuse) | login/password → `HOMEPAGE_VAR_IMMICH` | proxy-local, home |
| 7 | `jellyfin-homepage` | Jellyfin admin → API Keys → new key (per-user: a dedicated dashboard user keeps it read-only) | login/password → `HOMEPAGE_VAR_JELLYFIN` | proxy-local, media |
| 8 | `audiobookshelf-homepage` | ABS admin → a non-privileged user → its page → Generate API Token (tokens inherit user perms — keep that user read-only) | login/password → `HOMEPAGE_VAR_ABS` | proxy-local, media |
| 9 | `homeassistant-homepage` | Grow HA: create a **Viewer**-role user → long-lived access token; put the token in PASSWORD and the HA base URL in the item's **URI** field (HA_URL leg reads bitwarden-uri). Dev twin item only if dev gets the card | login/password → `HOMEPAGE_VAR_HA_TOKEN`; uri → `HOMEPAGE_VAR_HA_URL` | proxy-local, grow (dev: own-vault twin) |
| 10 | `ntfy-homepage` | Owner EXEC leg (§3): read-only `tk_` token; pick the topic (§2 row 7) — the topic itself is non-secret card config | login/password → `HOMEPAGE_VAR_NTFY_TOKEN` | proxy-local |
| 11 | `proxmox` | PVE → Datacenter → Permissions → API Tokens: role **PVEAuditor** (tokenid realm MUST equal the user's realm — `pve` or the SSO realm); USERNAME = `user@realm!tokenid`, PASSWORD = secret | login/username → `HOMEPAGE_VAR_PVE_USER`; login/password → `HOMEPAGE_VAR_PVE_PASS` | proxy-local |
| 12 | `grafana-homepage` | AFTER the C06 flip (`auth.basic.enabled: true` on monitoring): create a LOCAL server-admin user (existing admins may create users despite `GF_SECURITY_DISABLE_INITIAL_ADMIN_CREATION`) + strong password | login/username → `HOMEPAGE_VAR_GRAFANA_USER`; login/password → `HOMEPAGE_VAR_GRAFANA_PASS` | proxy-local |
| 13 | `wekan-homepage` | WeKan (AI-Dev board `TNQJ2BrXenZovngTS`): a WeKan account → its login token; PASSWORD = the FULL tokenized URL — the URL IS the secret. **C07 NQ1 probe (2026-12-31, live): route EXISTS on the deployed build** — `https://wekan.spencerslab.com/api/boards/TNQJ2BrXenZovngTS/calendar.ics` answers 401 unauthenticated and 401 with an invalid token (a 404-shaped miss would have meant no route), and `wekan-ingress` → `home-wekan:8080` on the home cluster is the hop the hub `boards` proxy already uses (readonly-home ingress read). Verified URL shape: `https://wekan.spencerslab.com/api/boards/TNQJ2BrXenZovngTS/calendar.ics?authToken=<loginToken>` | login/password → `HOMEPAGE_VAR_ICS_WEKAN` | proxy-local (other seats: card commented) |
| 14 | `openweathermap` | Free OWM signup → My API keys → **One Call 3.0** key | login/password → `HOMEPAGE_VAR_OWM_KEY` | proxy-local (+ any seat that gets the weather card) |
| 15 | `argocd-homepage` (per-cluster item name: `argocd-homepage-hub` etc.) | ONLY after the base lane advances on the cluster (the C06 `accounts.homepage-bot` edit ships inside charts/base; per-cluster effective at the next baseChartVersion bump — never hand-bump): `argocd admin backend account generate-token --id homepage-bot` on the hub | login/password → `HOMEPAGE_VAR_ARGOCD_TOKEN` | proxy-local first (hub-only per Q15) |
| 16 | `qbittorrent-homepage` | Hub qb WebUI creds (dedicated per Q14; WebUI creds are admin-equivalent — a ≥5.2 bump for scoped API keys is a recorded later option). Owner first does the mediarium-qb URI look (§2 row 4) — if that item IS the hub qb, reuse its UUID instead | login/username → `HOMEPAGE_VAR_QBIT_USER`; login/password → `HOMEPAGE_VAR_QBIT_PASS` | proxy-local |

**Already-filled (no action):** `mailcow` `082a5ebe-78b1-4a1e-aefb-b101003c1765`,
`mikrotik` `87082494-47f1-4efc-926e-b1df016b9428`, `lidarr` `a72c6761-d069-4374-bb6f-b4cb01769a89`
— committed UUIDs re-wired into `custom-values/proxy-local/prod-values.yaml` (free re-wires).
Never point any widget leg at the general admin item `f7b628ec…` (R3 §B warned law).

## 2. Confirmations FIRST (before the dependent mints)

| # | ask | consequence |
|---|---|---|
| 1 | Does a **PBS** host exist and where (charts/services/custom-values grep 0 hits)? | if not: the `proxmoxbackupserver` items key + PBS_* legs stay sentinel'd forever (harmless, no render) and C07 ships no PBS card |
| 2 | Does an **OPNsense** box exist in scope (the evidenced edge router is the Mikrotik)? | no C06 leg ships for it (the chunk roster names none) — mint + add the items/legs pair when confirmed |
| 3 | Is a **healthchecks** instance running (self-hosted? which cluster? healthchecks.io)? | mint read-only project key → item `healthchecks`: PASSWORD = key, URI field = instance URL → feeds HEALTHCHECKS + HEALTHCHECKS_URL legs |
| 4 | Which qBittorrent instance does `mediarium-qb` (`e32aebd3-…`) URI name; and are the hub qb WebUI creds worth reuse? | decides row 16 = mint vs re-wire (1 item vs 0) |
| 5 | **Your-Spotify** deployed anywhere? **ESPHome dashboard** URL + auth enabled? | no C06 legs ship for either (chunk roster); each needs the owner's add-the-pair note above before C07 can place the card |
| 6 | **Mikrotik REST enablement**: is the api/api-rest service enabled on 10.0.99.253 (HTTPS effectively required for the widget)? | config-check, not a mint — the MIKROTIK_* legs are already live on hub |
| 7 | ntfy **topic choice** (the server is deny-all: the read-only token must cover exactly the polled topic) | card config + row 10 |

## 3. ntfy exec leg (pod exec is not grantable to agent sessions — operator runs it)

```
kubectl -n <ntfy-ns> exec deploy/ntfy -- ntfy user add --ignore-existing homepage
kubectl -n <ntfy-ns> exec deploy/ntfy -- ntfy token add -d homepage <topic-or-**>
# read the tk_… token from output; grant subscribe on the topic per the pick
```
Then store as item `ntfy-homepage` (row 10).

## 4. Keycloak redirect leg (owner directive Q6 — wildcards; realm SpencersLab; hub exact entry UNTOUCHED per NQ2)

Run against the hub Keycloak (repo shape per `scripts/warpgate-keycloak/create-mcp-clients.sh`):

```
kcadm.sh config credentials --server https://login.spencerslab.com \
  --realm SpencersLab --user admin
for h in dev.scifi.farm gpu.spencerslab.com gpu-ai.spencerslab.com \
         grow.spencerslab.com home-lab.spencerslab.com infra.spencerslab.com \
         media.spencerslab.com monitoring.spencerslab.com proxy-backup.spencerslab.com; do
  # add the per-host path wildcard for start.<h>; keep the existing exact hub entry
  # 2026-12-31 correction (C06 review r1 MAJOR): home entry is home-lab.spencerslab.com —
  # the home seat's real start host is start.home-lab.spencerslab.com (custom-values/home subDomain).
  kcadm.sh update clients/<homepage-client-id> -s "redirectUris+=[\"https://start.${h}/*\"]"
done
```

Recorded risk (owner accepted 2026-12-30, Q6): trailing `/*` deviates from OAuth 2.1 strict-
equality redirect-URI BCP; Keycloak has no host wildcards, hence per-host entries
(upstream PR #47570 open). The existing exact `https://start.spencerslab.com/...` hub entry
stays as-is. Dev host is `https://start.dev.scifi.farm/*` (dev carries `subDomain: dev`).

## 5. dev-vault / issuer confirms

- **Issuer host** (C06 `keycloak.host`): `custom-values/dev/prod-values.yaml` ships
  `homepage.keycloak.host: login.spencerslab.com` **OWNER CONFIRM** — dev's apex publishes no
  Keycloak (C05 finding); verify this is the intended dev issuer before the seat signs in.
- **Dev-named items option**: dev reuses the hub `homepage`/`homepage-sso` UUIDs under the
  one-vault law (C05, OWNER CONFIRM comment). If dedicated dev items are minted, swap the two
  UUID lines in `custom-values/dev/prod-values.yaml` — no chart change.

## 6. Weather owner-values (Q16, NQ3)

- OWM key: row 14. Lat/long are NON-SECRET card config — the C07 weather card carries the
  `# OWNER-VALUE:` marker pair; state the seat's site coords at card-populate time.

## 7. Post-merge / deploy-watch legs

- Drop `revision: ad-538-feat-generic-k8s-homepage` from `services/proxy-local/prod/values.yaml`
  `charts: homepage` once this PR merges (main rides; one line, owner-side at close-out).
- Base lane timing: the `accounts.homepage-bot` + `g, homepage-bot, role:readonly` edit lands on
  each cluster only when its base Application advances its baseChartVersion pin (renovate/main
  lane — never hand-bumped in this run). ArgoCD token mint (row 15) waits for the HUB advance.
- gpu-ai + proxy-backup seats have no readonly-kubernetes MCP: first live verification rides
  the step-10 deploy watch (recorded C05 leg).
- The grafana flip changes the deployed hub Grafana's auth surface (login form keeps
  oauth_auto_login; Basic enabled globally) — owner-visible, reversible one line (PR body note).
