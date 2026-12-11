# RESEARCH-SSO — cf-179 follow-on: SSO for the LiteLLM Admin UI (`/ui`)

Owner ruling that opened this lane: connect LiteLLM Proxy **v1.113.0**'s Admin UI to the
self-hosted Keycloak, **behind Traefik**, with **two equal public alias hosts**
(`ai-router.spencerslab.com` + `litellm.spencerslab.com`, DECISIONS D37) on one release
(`gpu-litellm`, chart `charts/litellm`).

**Coord relay during this run (2026-12-10): the Postgres flip is ruled to happen NOW — T2
`store_model_in_db` runs in this ticket, not a later card.** Every verdict below is weighted
for "the DB exists", and §5 re-weights against the DB-less posture the frozen RESEARCH.md and
D14 were written under.

This file does **not** touch `RESEARCH.md` (frozen). Citations: `[Sx]` = upstream source/docs,
`[Rx]` = this repo's own files as they sit on this branch. Full source table in §6.
Claims marked `[inferred]` are my reading, not a source statement.

---

## 0. Headline (read this first)

1. **DB-less, there is no Admin UI login at all — SSO or otherwise.** At v1.113.0 the SSO entry
   point `/sso/key/generate` bails before contacting the IdP when no database is connected: it
   returns an HTML "add `DATABASE_URL`" page `[S1 ui_sso.py:1204-1207][S3 admin_ui_utils.py:11-30]`,
   and even the plain `UI_USERNAME`/`UI_PASSWORD` path raises
   `No Database connected. Set DATABASE_URL in .env` (500) `[S6 login_utils.py:352-375]`. The docs
   say it plainly: Admin UI "Requires proxy master key to be set / Requires db connected"
   `[S12]`, OIDC SSO prerequisites are "a master key and database connection" `[S11]`.
   **So the SSO decision was unreachable — and with the owner's DB-now ruling it becomes
   reachable inside this same ticket.**
2. **LiteLLM has no Keycloak switch and no well-known discovery.** The path is the *generic OIDC*
   client: `GENERIC_CLIENT_ID`/`GENERIC_CLIENT_SECRET`/`GENERIC_AUTHORIZATION_ENDPOINT`/
   `GENERIC_TOKEN_ENDPOINT`/`GENERIC_USERINFO_ENDPOINT` (+ `GENERIC_SCOPE`), all **env-var backed**,
   with the three endpoints written out explicitly — there is no issuer/`.well-known` field in the
   v1.113.0 SSO field table `[S2 config_resolvers/sso.py:25-41][S11][S13]`.
3. **The UI's own session is a master-key-signed JWT in a host-scoped `token` cookie** — not a
   server-side store `[S5 proxy_server.py:20303][S1 ui_sso.py:3260-3275]`. Two alias hosts therefore
   mean two independent UI sessions, and by default each new sign-in **ends that user's other
   Admin UI sessions** (`LITELLM_UI_ALLOW_MULTIPLE_SESSIONS` default off) `[S13]`.
4. **An ingress-level SSO wall does not log anyone into LiteLLM's UI.** The hub `keycloakopenid`
   plugin gates the door with its own `AUTH_TOKEN` cookie `[S19][R8]`; LiteLLM still demands its
   own sign-in behind it, because handing an identity over from a front proxy is the *header-auth*
   path — `enable_oauth2_proxy_auth`, documented as an **Enterprise** feature, plus
   `trusted_proxy_ranges` naming the proxy CIDRs `[S13:449][S4:3286-3289]`.
5. **License band, verified in both docs and source:** UI SSO is an Enterprise feature, "from
   v1.76.0, SSO is free for up to 5 users" `[S11]`; source agrees — non-premium SSO sign-ins only
   auto-create users while `_count_billable_users(...) < 5` `[S9][S1:3016-3029]`, and the SSO debug
   route raises the explicit "You must be a LiteLLM Enterprise user to use SSO … unset
   `MICROSOFT_CLIENT_ID`, `GOOGLE_CLIENT_ID`, or `GENERIC_CLIENT_ID`" 403 `[S1:5217-5231]`. The lab
   has one operator → inside the free band, with a hard cliff at 5 UI users.
6. **Recommendation (§4/§5):** native generic-OIDC SSO against Keycloak, driven by chart env rows,
   with `PROXY_BASE_URL` pinned to **one** alias (`ai-router` stays primary per D37); keep the hub
   chain on the API hosts exactly as it is (crowdsec + user-allowlist, **no** hub SSO on the whole
   host); do **not** add a third `litellm-ui` host or an oauth2-proxy deployment now.

---

## 1. Lane 1 — LiteLLM-native OIDC: exact keys, DB-less viability, proxy/base-URL behavior

### 1.1 The exact config surface at v1.113.0

There is **no `general_settings.google_oauth` block** and no OIDC sub-map in `config.yaml` at this
version. SSO is configured through process env vars, and the authoritative field↔env table lives in
the resolver that reconciles the DB row with the environment `[S2]`:

| Purpose | Env var (v1.113.0 `SSO_DESCRIPTORS`) | Notes |
|---|---|---|
| Client id / secret | `GENERIC_CLIENT_ID`, `GENERIC_CLIENT_SECRET` | secret is `is_secret=True` (encrypted at rest on the DB row) `[S2]` |
| Endpoints | `GENERIC_AUTHORIZATION_ENDPOINT`, `GENERIC_TOKEN_ENDPOINT`, `GENERIC_USERINFO_ENDPOINT` | **explicit URLs; no discovery doc** `[S2][S11]` |
| Scope | `GENERIC_SCOPE` (default `openid email profile`) | `[S2]` |
| Public origin | `PROXY_BASE_URL` | also in the descriptor table `[S2]`; docs: "the exact origin users see in their address bar" `[S13:1608]` |
| Other providers | `GOOGLE_CLIENT_ID/SECRET`, `MICROSOFT_CLIENT_ID/SECRET/TENANT`, `SAML_*` | same table `[S2]` |

Identity/role mapping (read live from env in the generic handler):
`GENERIC_USER_ID_ATTRIBUTE` (default `preferred_username`), `GENERIC_USER_DISPLAY_NAME_ATTRIBUTE`
(`sub`), `GENERIC_USER_EMAIL_ATTRIBUTE` (`email`), `GENERIC_USER_FIRST_NAME_ATTRIBUTE`,
`GENERIC_USER_LAST_NAME_ATTRIBUTE`, `GENERIC_USER_PROVIDER_ATTRIBUTE`,
`GENERIC_USER_ROLE_ATTRIBUTE` (default `role`), `GENERIC_USER_EXTRA_ATTRIBUTES`,
`GENERIC_ROLE_MAPPINGS_ROLES` / `_GROUP_CLAIM` / `_DEFAULT_ROLE`, `GENERIC_SSO_HEADERS`,
`GENERIC_INCLUDE_CLIENT_ID`, `GENERIC_INCLUDE_TOKEN_CLAIMS`, `GENERIC_CLIENT_USE_PKCE`,
`GENERIC_CLIENT_STATE`, `PKCE_STRICT_CACHE_MISS` `[S1:1305-1320, 1434-1439, 1554-1556, 1587, 1611,
1689, 3683, 4343]`.
Admission/authorization knobs: `ALLOWED_EMAIL_DOMAINS` `[S1:3969-3971]`,
`general_settings.ui_access_mode: admin_only` `[S13:434][S14]`, `PROXY_ADMIN_ID` `[S1:2302][S14]`,
`disable_password_login_when_sso_enabled` `[S4:3332-3337]`, `disable_env_credential_login`
`[S13:320]`, `LITELLM_UI_SESSION_DURATION` (default `24h`) `[S13:1390]`,
`max_ui_session_budget` `[S13:301]`.

**Correction to the brief's assumption:** `LITELLM_UI_ADDRESS` does not exist at v1.113.0 — it is
absent from the config-settings env reference `[S13]` and from every fetched v1.113.0 source file.
The base-URL/UI-location knobs that *do* exist are `PROXY_BASE_URL`, `SERVER_ROOT_PATH`,
`LITELLM_UI_PATH` (on-disk UI files, for read-only rootfs) and `LITELLM_UI_API_DOC_BASE_URL`
(the API-reference origin "when the admin UI runs on a different host than the proxy")
`[S13:1388-1390,1608,1663][S7:10575-10582]`.

Keycloak side (the platform's own IdP, `https://login.<domain>`, realm from `custom-values` `[R8]`):
an OIDC client with client authentication ON (confidential), standard flow only, **Valid redirect
uris = the exact `<origin>/sso/callback`**, and — from LiteLLM's own warning — set
`GENERIC_USER_ID_ATTRIBUTE=sub`, because the default `preferred_username` is user-editable and a
rename turns the next login into "a different person with a separate set of keys, teams, and
spend" `[S11][S14]`. `PKCE` is off by default in LiteLLM and needs `GENERIC_CLIENT_USE_PKCE=true`
only if the Keycloak client requires it `[S1:1611][S11]`.

### 1.2 Does any of it work DB-less? No — three independent hard blocks

| # | Block | Evidence |
|---|---|---|
| 1 | `/sso/key/generate` runs `show_missing_vars_in_env()` first; `prisma_client is None` ⇒ HTML form "add `DATABASE_URL`" (HTTP 200), **no redirect to Keycloak at all** | `[S1:1204-1207][S3:11-30]` |
| 2 | Username/password sign-in: the admin-credential branch raises `ProxyException("No Database connected. Set DATABASE_URL in .env")` code 500 when `DATABASE_URL` is unset (the UI-session key is minted through `generate_key_helper_fn`, DB-only) | `[S6:344-375]` |
| 3 | SSO sign-in *provisioning* is DB-bound: `upsert_sso_user(... prisma_client: PrismaClient)` "Connects the SSO Users to the User Table in LiteLLM DB"; user creation runs inside `free_sso_user_creation(...)` on the user repository | `[S1:3737-3760][S1:3004-3029][S9]` |

Docs agree: OIDC SSO "Prerequisites — A running LiteLLM proxy with a master key and **database
connection**" `[S11]`; Admin UI Quick Start "Requires db connected" `[S12]`; virtual keys need
Postgres `[S15]`.

**Consequence for today's deployment:** the chart ships `store_model_in_db: false` and a commented
`DATABASE_URL` `[R1:128,751-764][R2:54-69]`, so today `/ui` on the two public aliases is a
reachable page that **nobody can log into**. The UI surface is exposed with only crowdsec + the
MQTT-fed `user-allowlist` at the hub `[R5]` — no `DISABLE_ADMIN_UI` is set `[R1:740-745]`. That is
the actual current risk the owner is asking about, and it disappears the moment the DB lands (which
is now).

### 1.3 Redirect URI, `PROXY_BASE_URL`, and the two-alias-host problem

Callback construction, verbatim path: `get_redirect_url_for_sso()` → `get_custom_url(request.base_url)`
→ `get_proxy_base_url()` (i.e. `PROXY_BASE_URL`) **if set, else the request's own base URL**, joined
with `sso/callback` `[S1:3715-3734][S7:10536-10572]`. Docs: register exactly
`<PROXY_BASE_URL>/sso/callback`, and a mismatch is the documented `redirect_uri` error `[S11]`.

With `ai-router.<domain>` and `litellm.<domain>` both hitting one pod `[R3][R5]`:

| `PROXY_BASE_URL` | Behavior with two aliases | Consequence |
|---|---|---|
| **Set to one host** (e.g. `https://ai-router.spencerslab.com`) | Both aliases' `/ui` logins send `redirect_uri=https://ai-router…/sso/callback`; Keycloak returns the browser to **that** host, and the session `token` cookie is set there (cookie has no `Domain` ⇒ host-scoped) `[S1:3269-3275]` | Predictable: one canonical UI origin, alias B always bounces to A after login. Keycloak needs **one** registered redirect URI. This is the docs-endorsed shape (`PROXY_BASE_URL` = "the exact origin users see in their address bar") `[S13:1608]` |
| **Unset** | `redirect_uri` is derived per-request from the Host the admin typed ⇒ two different callback URLs from the same client | Keycloak must register **both** `https://ai-router…/sso/callback` and `https://litellm…/sso/callback` (exact-match URIs), and sessions become per-host: signing in on A and then opening B re-authenticates, and — because the default ends the user's other UI sessions `[S13:1391]` — each login signs the other alias out `[inferred from both]` |

Cookie/`Secure` correctness behind Traefik: `is_request_https()` resolves the public origin as
(1) `PROXY_BASE_URL`'s scheme, (2) `X-Forwarded-Proto` **only if the direct peer is a trusted
proxy**, (3) the literal scheme `[S8:200-227]`. TLS terminates upstream (hub → gpu traefik,
`forwardedHeaders.trustedIPs: 10.42.0.0/16` `[R9]`), so without `PROXY_BASE_URL` **or** the
`use_x_forwarded_for: true` + `mcp_trusted_proxy_ranges` pair `[S13:380,488]`, LiteLLM sees plain
`http` and marks the session cookie **not** `Secure` `[S1:3269-3272]`. Setting `PROXY_BASE_URL` to
the `https` origin fixes this for free — one more reason to pin it.

Also two-host-relevant: the dashboard reads the session cookie from JavaScript
(`httponly=False` **by design** `[S1:3263-3266]`), and `/v2/login` deliberately returns the token in
the body because "a reverse proxy (e.g. nginx-ingress) adds HttpOnly to the server-set cookie,
which would otherwise cause an infinite login redirect" `[S5:20404-20407]` — a documented proxy
footgun class in this exact area.

### 1.4 What native SSO buys the UI that a front-door wall cannot

Per-user identity in `LiteLLM_UserTable` (so per-user keys/audit/spend, which is exactly what T2's
virtual keys hang off), role from a Keycloak claim (`GENERIC_USER_ROLE_ATTRIBUTE`, nested paths
supported; values `proxy_admin` / `proxy_admin_viewer` / `internal_user` / `internal_user_viewer`),
team grants from a groups claim, domain restriction via `ALLOWED_EMAIL_DOMAINS`, and
`ui_access_mode: admin_only` `[S1:1056,3990][S14]`.

---

## 2. Lane 2 — Ingress-level SSO alternative (Traefik + Keycloak), path split, cookie scope

### 2.1 What this platform actually runs today

* Hub SSO is a **Traefik plugin**, not forward-auth: `github.com/jmcarbo/keycloakopenid` **v0.1.40**
  `[R9]`, rendered as Middleware `oidc-keycloak` in `kube-system` with `KeycloakURL:
  https://login.<domain>`, `KeycloakRealm` from values, `Scope: openid`, `TokenCookieName:
  AUTH_TOKEN`, `UseAuthHeader: "false"`, client id/secret read from files at `/run/secrets/oidc`
  `[R8]`. Those files come from ExternalSecret `traefik-sso`, one Bitwarden **login** item
  (`username`→client-id, `password`→client-secret) `[R10]`.
* Router default chain: `entrypoint: kube-system-crowdsec@kubernetescrd`,
  `userAuth: kube-system-oidc-keycloak@kubernetescrd`, `allowList: user-allowlist{,-remote}@file`
  `[R5]`. Selection precedence in the hub template: explicit `middlewares` > `ssoRedirectPath` chain
  (`entrypoint` + `default-redirect-<name>` + `allowListRemote`) > `entrypoint` + `userAuth` `[R6]`.
* The plugin's own mechanics: it looks for the `AUTH_TOKEN` cookie, validates it, and on an OIDC
  `code` it exchanges it for a token, sets the cookie and redirects back to the original URL `[S19]`
  — i.e. an RP session **per host the browser used** (cookies are host-scoped).
* The gpu cluster's own renderer (`services/gpu/prod/templates/generic-ingress.yaml`) emits **one
  Ingress per host with a single `/` Prefix path** and a whole-router
  `traefik.ingress.kubernetes.io/router.middlewares` annotation taken from `$config.middlewares`
  `[R4]`. The chart's two alias seats are `ai-router` and `litellm`, both `clusterBase: true`, both
  `service: gpu-litellm:4000` `[R3]`.
* The two API hosts deliberately carry **no** SSO today: hub entries for `ai-router` and `litellm`
  are crowdsec + `user-allowlist-remote`, "deliberately NO `ssoRedirectPath`/`loginSubDomain`:
  API-only host" `[R5]`, and the `llama` entry (same chain, SSO'd) carries the platform's own
  unresolved TODO: *"It'd be nice to split this into 2 ingress kinda like we do for sso. That'd
  enable us to allow login redirects on the `/ui/` while skipping it for the `/v1` + other
  endpoints."* `[R5]` — this lane is that TODO, named.

### 2.2 Traefik mechanics that decide the shape

* **Middlewares attach to routers or services, never to a path inside a router.** "Router-level:
  Applied to all requests matching the router's rule"; service-level applies "regardless of which
  router forwards the request"; router middlewares run first `[S18]`. So `/_ui_` -vs- `/v1` auth
  cannot be expressed as "one router, two paths, two middleware sets" — it needs **two routers**
  (or a service-level trick that would apply to every router hitting that service, which is the
  opposite of what we want).
* The repo already owns that pattern: the `-sso-ingress` template renders a **separate Ingress**
  with `router.priority: "15"` (above the catch-all) matching the login path as `pathType: Exact`,
  plus `ssoAllowedPaths` as `Prefix` entries, so a specific path can take a different chain than the
  host's `/` route `[R7]`. A `/ui` split for LiteLLM is the same object shape with a `PathPrefix`
  (`/ui`, `/sso`, and whatever the UI calls, e.g. `/key/info` API calls stay under `/v1`… `[inferred]`).
* If forward-auth is preferred over the plugin: `forwardAuth` "delegates authentication to an
  external service. If the service answers with a 2XX code, access is granted"; useful options are
  `authResponseHeaders` (copy identity headers in), `authSigninURL` (redirect on 401),
  `addAuthCookiesToResponse`, `authRequestHeaders`, `tls.insecureSkipVerify`, and
  **`forwardBody` — "As body is read inside Traefik before forwarding, this breaks streaming"**
  `[S17]`. On this front streaming is the product (2 h SSE, `request_timeout: 7200` `[R1]`), so
  `forwardBody` must stay off and `maxBodySize` set if bodies are ever forwarded. `trustForwardHeader`
  is deprecated in favor of entryPoint `forwardedHeaders.trustedIPs` `[S17]`, which the hub already
  sets to `10.42.0.0/16` `[R9]`. The proxy receives `X-Forwarded-Method/Proto/Host/Uri/For` `[S17]`.
* oauth2-proxy is the canonical forward-auth OIDC service and does path exemptions natively
  (`--skip-auth-route`, `--skip-auth-regex` deprecated) `[S20]` — but the lab runs **no**
  oauth2-proxy: adopting it means a new workload + new Bitwarden item + a new lane in every
  deployment, duplicating a job the `keycloakopenid` plugin already does `[R8][R9]`.

### 2.3 Why a whole-host ingress wall is ruled out here (three in-repo incidents)

The platform has already been bitten by hub OIDC on machine-token paths — same failure class
LiteLLM's `/v1` + `/mcp` + `/health` would hit:

* Forgejo/git: "hub Keycloak forward-auth **breaks git-over-HTTPS**, so crowdsec-only" `[R5]`.
* ODK forms: "public survey links and ODK Collect mobile clients **must not hit hub Keycloak**" `[R5]`.
* ArgoCD hub host: made "OIDC-exempt, structural … the hub keycloakopenid chain had **307'd**" its
  API logins; app-token flows run through ArgoCD's own SSO instead `[R5]`.

A 307 to Keycloak on `POST /v1/chat/completions` is exactly the same bug, and it would hit every
OpenCode / Open WebUI / Pictaria / `gpu-ai-mcp` client (the MCP client entry is already wired to
`https://ai-router.spencerslab.com/mcp`, D29). **Any ingress-level auth for this release must be
scoped to the UI paths only.**

### 2.4 LiteLLM's own stance on an auth proxy in front

* Trusting a front proxy's identity headers is first-class, but **paid**: `enable_oauth2_proxy_auth`
  — "(Enterprise Feature) If true, enables oauth2.0 authentication" `[S13:449]` — and
  `custom_ui_sso_sign_in_handler` is also Enterprise (`EnterpriseCustomSSOHandler`)
  `[S1:1228-1236]`. Both are gated on `trusted_proxy_ranges`: "CIDR ranges of trusted reverse
  proxies allowed to provide identity headers for header-based auth paths such as
  `enable_oauth2_proxy_auth` and `custom_ui_sso_sign_in_handler`, and whose `X-Forwarded-For` is
  used to attribute Admin UI sign-in attempts" `[S4:3286-3289][S13:489]`.
* Free and still worth setting regardless: `use_x_forwarded_for` (client IP + public origin for
  `Secure` cookies behind TLS termination) `[S13:380]`, `trusted_proxy_ranges` (enables the
  per-source Admin UI sign-in limit `max_failed_login_attempts_per_source`, which is otherwise
  off/username-only `[S4:2973]`, tested at `[S10:588-612]`), and `SERVER_ROOT_PATH` when the app is
  mounted under a prefix `[S13:1663]`.
* LiteLLM does **not** document "put an SSO proxy in front and the UI inherits it" — the UI session
  is its own JWT cookie `[S1:3260-3275]`. `[inferred]` the docs' silence + the Enterprise header-auth
  switch together mean: ingress SSO = door lock, app login still required.

---

## 3. Lane 3 — Hybrid, and the real T2 interaction (with the DB-now ruling)

### 3.1 Where UI sessions actually live

* The browser session is a **JWT signed with the master key** (`encode_ui_session_jwt(token_object,
  master_key)`) set as the `token` cookie — stateless, so it survives pod restarts as long as the
  master key is stable `[S5:20301-20305]`. Not an in-process dict.
* What *is* DB-side is the session's key: with `DATABASE_URL` set, the sign-in path mints a
  LiteLLM key for the dashboard (`generate_key_helper_fn`, duration `LITELLM_UI_SESSION_DURATION`
  default `24h`, `max_ui_session_budget`, `team_id: litellm-dashboard`) `[S6:344-360][S13:301,1390]`,
  and there is a dedicated expired-UI-session-key cleanup manager in the tree
  (`litellm/proxy/common_utils/expired_ui_session_key_cleanup_manager.py`) `[S1 tree]`.
* In-process caches that **do** care about workers/replicas: the PKCE verifier store and the
  SSO/`/v3/login` one-time codes. The shipped boot warning is explicit — `GENERIC_CLIENT_USE_PKCE=true`
  without Redis logs "Redis is not configured", and more broadly "Login codes (SSO and /v3/login)
  will not be shared across instances — the `/v3/login/exchange` call may land on a different pod
  and fail with 401" `[S5:7283-7307]`. `/v3/login` itself only exists on workers with
  `control_plane_url` `[S5:20453-20463]`.
* **`num_workers: 1` relevance** `[R1:725-731]`: with one worker and one replica there is exactly one
  cache to share, so SSO logins are correct without Redis. The moment replicas > 1 or PKCE is turned
  on, SSO logins need Redis `[S5:7283-7307]`. Keeping `--num_workers 1` and 1 replica is therefore
  what makes DB-backed SSO safe here without adding Redis — same posture as the Prometheus
  single-worker decision D9.

### 3.2 Does ingress-level SSO now *reduce* or *duplicate* T2 work?

**Duplicates, and buys nothing the UI can use.** Concretely, once `store_model_in_db` is true:

| Concern | Native OIDC (Lane 1) | Ingress-only (Lane 2) |
|---|---|---|
| Who the UI thinks you are | per-user `LiteLLM_UserTable` row from Keycloak `sub` `[S1:3737-3760]` | anonymous — every admin shares the env-credential login (`UI_USERNAME`/`UI_PASSWORD`, master key accepted when `UI_PASSWORD` unset) `[S12][S13:1714-1715]` |
| Roles | claim-mapped (`GENERIC_USER_ROLE_ATTRIBUTE`, `GENERIC_ROLE_MAPPINGS_*`) `[S1:1056,1554-1556][S14]` | none — hub cookie carries no LiteLLM role; identity handoff is Enterprise header-auth `[S4:3286][S13:449]` |
| Virtual keys / spend (T2's point) | per-user keys, teams, budgets, audit | impossible: one shared admin identity |
| Password-policy + break-glass story | docs path: create DB admin, set `disable_env_credential_login: true`, keep a `/fallback/login` break-glass user `[S12][S13:320]` | still needs a LiteLLM login anyway (duplicate credential to manage) |
| Work when T2 lands | ~8 env rows + one Bitwarden item + one Keycloak client | the wall, **plus** the same LiteLLM credentials |

So: ingress-level-only = pay now, pay again at T2, and end up with shared cleartext admin
credentials in the env (the exact thing the docs tell you to retire `[S12:59]`). Ingress SSO as
**defense in depth on the UI path only** is a legitimate later add-on, not a substitute.

### 3.3 The GitOps-drift trap that the DB-now ruling activates (new, high severity)

`resolve_sso_config()` reconciles "the dedicated `sso_config` DB row (lowercase, per-value
encrypted keys)" with the process environment, and resolves **stored row first, then env**
`[S2:1-12, resolve_sso_config]`; the row is `LiteLLM_SSOConfig` `[S4:221]`. Meaning: if anyone saves
SSO settings from the Admin UI, the DB copy **overrides the Git-rendered env values** and the next
render will not look like the running config. Same class as the v1.103.0 YAML-vs-API ownership
trap already recorded for `store_model_in_db` (frozen RESEARCH S34, DECISIONS D19-T2). Repo doctrine
("config authority must be Git") ⇒ configure SSO only via chart env, and treat `LiteLLM_SSOConfig`
content as drift to be reconciled or deleted (a live-probe item, §7).

---

## 4. Lane 4 — Verdict matrix

Scored 1 (bad) … 5 (good). "Chart effort" is in **this** chart's shape: root `domain`/
`bitwardenIds`/`config` + everything under `app-template:`, env rows at
`app-template…containers.main.env`, secrets via `templates/secret-litellm.yaml`, trio = chart entry
+ ApplicationSet values entry + proxy values entry (`custom-values` UUID when secrets) `[R1][R11]`.

| # | Option | Config surface | DB dependency | Two-host / cookie risk | Effort in this chart | Identity it gives the UI | License risk | T2 duplication | Verdict |
|---|---|---|---|---|---|---|---|---|---|
| A | **Native generic OIDC on the existing pair, `PROXY_BASE_URL` pinned to `ai-router`** | small: ~8 env rows (`GENERIC_*`, `PROXY_BASE_URL`, optionally `GENERIC_USER_ID_ATTRIBUTE=sub`) + 1 `litellm-sso` Bitwarden login item | **wants a DB** → satisfied by the DB-now ruling `[S11][S12]` | low-medium: cookie lands on the pinned host; opening `/ui` via the other alias bounces to the pinned one `[S1:3715-3734][S7]` | **lowest**: values-only + one ExternalSecret leg; no new host, no new template | per-user, Keycloak-claim roles `[S14]` | free ≤5 UI users, then Enterprise `[S11][S9]` | **none** — this *is* the T2 path | ✅ **Recommended** |
| B | **A + dedicated `litellm-ui.<domain>` host** (UI-only host, API hosts unchanged) | A's rows + a third ingress seat | same | lowest (one host owns the UI + cookie) | **high**: full trio leg — gpu `ingress.subdomains.litellm-ui` block + proxy-local hub entry + external-dns follow `[R3][R4][R5][R11]`; stretches the D37 two-alias ruling into three public names | same as A | same | none | Hold — only if the owner wants the alias hosts to stay strictly API-only |
| C | **Ingress-level SSO on the UI paths only** (extra per-path router on each host, `keycloakopenid` or a new `forwardAuth`) | hub/umbrella values + new Middleware objects; **not chart-side** | none | medium: hub `AUTH_TOKEN` is per-host ⇒ two SSO sessions for the two aliases `[S19]` | **medium-high**: gpu `generic-ingress.yaml` has no per-path capability `[R4]` → needs a new template (IngressRoute w/ `PathPrefix(/ui)`, priority, like the existing `-sso-ingress` idiom `[R7]`) on **two** Traefik tiers | **none** — LiteLLM still asks for its own login unless Enterprise header-auth `[S13:449][S1:3260]` | none | **duplicates**: LiteLLM credentials must exist anyway | Optional hardening, later |
| D | Hub SSO on the **whole** host (drop `middlewares`, inherit `userAuth`) | trivial (delete one line) | none | **fatal**: browser 307s for every API call; `/v1`, `/mcp`, `/health` clients break — three in-repo precedents `[R5]` | low | none | none | duplicates | ❌ Reject |
| E | **oauth2-proxy deployment** (forward-auth service) | new chart + trio + secrets | none | medium (own cookie scope, `--skip-auth-route` needed for `/v1`) `[S20]` | **highest**: new workload + new `containers/`or chart lane; `forwardBody` must stay off (streaming) `[S17]` | none | none | duplicates | ❌ Reject (duplicates the plugin the hub already runs) |
| F | **Status quo**: no UI login possible (DB-less), `/ui` public-but-unusable, `NO_DOCS/NO_OPENAPI` on | zero | n/a | n/a | zero | none | none | 100% deferred | ❌ Obsolete — the DB-now ruling makes the UI login-capable, so leaving it unsso'd would expose a real admin wall with one shared cleartext credential `[R1:740-745][S12:48-59]` |

---

## 5. Repo-constrained recommendation (re-weighted for the owner's DB-now ruling)

**Do native LiteLLM SSO (option A), configured entirely as Git-rendered env rows, with
`PROXY_BASE_URL` pinned to one alias.** With Postgres arriving in this same run, the one hard blocker
that made this lane theoretical `[S3][S6]` is gone, and A is the only option that gives the UI the
per-user identity T2's virtual keys, spend and audit need. Concretely, in this chart's shape:

1. **Keycloak**: one confidential OIDC client (platform naming `litellm`), standard flow, Valid
   redirect uri `https://ai-router.spencerslab.com/sso/callback` (exact), sign-out redirect
   `https://ai-router.spencerslab.com` `[S11]`. Owner legs: create the client, mint the secret into
   a **dedicated** Bitwarden login item (`litellm-sso`, per the skill's `<service>-sso` rule `[R11]`),
   return its UUID for `custom-values/gpu/prod-values.yaml` `[R1:34-38]`.
2. **Chart values**: add `bitwardenIds.litellm_sso`, one ExternalSecret leg in
   `templates/secret-litellm.yaml` (client-id/client-secret, the `traefik-sso` idiom `[R10]`), and
   container env rows: `GENERIC_CLIENT_ID`, `GENERIC_CLIENT_SECRET` (secretKeyRef),
   `GENERIC_AUTHORIZATION_ENDPOINT` / `GENERIC_TOKEN_ENDPOINT` / `GENERIC_USERINFO_ENDPOINT`
   (`https://login.<domain>/realms/<realm>/protocol/openid-connect/{auth,token,userinfo}` —
   transcription from the realm's discovery doc, since LiteLLM does no discovery `[S2][S11]`),
   `GENERIC_SCOPE="openid email profile"`, `GENERIC_USER_ID_ATTRIBUTE=sub`,
   `PROXY_BASE_URL=https://ai-router.spencerslab.com` `[S1:1305-1320][S11]`. Realms/hosts must come
   from values/sentinels, not literals, per the domain-in-secrets rule `[R11]`.
3. **Hardening that is free at this version** (no license): `ui_access_mode: admin_only` while only
   operators have UI roles `[S13:434][S14]`, `ALLOWED_EMAIL_DOMAINS` `[S1:3969]`,
   `LITELLM_UI_SESSION_DURATION` (shorter than the 24 h default for a public host) `[S13:1390]`,
   `use_x_forwarded_for: true` + `trusted_proxy_ranges` (the cluster/hub CIDRs, e.g. `10.42.0.0/16`
   `[R9]`) so `Secure` cookies, source-IP attribution and the per-source sign-in limit behave
   `[S8:200-227][S4:2973,3286]`, and — after a DB admin with a password exists —
   `disable_env_credential_login: true` to kill the shared cleartext admin `[S12:62-77][S13:320]`.
   **Leave `disable_password_login_when_sso_enabled` off**, or the break-glass `/fallback/login`
   account stops working `[S4:3332-3337][S12:95,117]`.
4. **Ingress posture: change nothing on the two API hosts.** Keep crowdsec + `user-allowlist`
   exactly as D37 shipped them `[R5]`; the UI is now authenticated by LiteLLM itself. Do not add a
   per-path hub router in this ticket (option C is a separate, owner-visible hardening card; it
   needs a new umbrella template `[R4][R7]`).
5. **Explicitly deferred**: a third `litellm-ui` host (B), oauth2-proxy (E), Enterprise header-auth
   (`enable_oauth2_proxy_auth`) and `LITELLM_LICENSE`.
6. **Record the two facts the owner may not want to hear**: (a) ≤5 SSO users without a license
   `[S11][S9]`; (b) anyone who saves SSO in the Admin UI shadows the Git-rendered env via the
   `LiteLLM_SSOConfig` row `[S2]` — declare the DB row out of bounds (or add a drift check).

**Two-host acceptance consequence to state in the runbook:** after this change, opening
`https://litellm.spencerslab.com/ui` and signing in lands the browser (and its `token` cookie) on
`https://ai-router.spencerslab.com/ui`. That is the intended D37 outcome (alias hosts serve the API;
one origin owns the UI). `[inferred]` If the owner instead wants both aliases to hold independent UI
sessions, that requires `PROXY_BASE_URL` unset **and** both redirect URIs in Keycloak, and each login
signs the other alias out `[S13:1391]`.

---

## 6. Sources

### Upstream v1.113.0 source (full paths, `https://raw.githubusercontent.com/BerriAI/litellm/v1.113.0/<path>`)

- **S1** `litellm/proxy/management_endpoints/ui_sso.py` — `/sso/key/generate` +1174 (UI-disabled
  gate :1198-1202, DB gate :1204-1207, redirect build :1210-1213, enterprise custom-SSO :1228-1236),
  generic env reads :1305-1320 / :1434-1439 / :1554-1556 / :1587 / :1611 / :1689, `state` :3683,
  `/sso/callback` :2362, UI-settings env :3087-3100, SSO user creation `free_sso_user_creation`
  :3004-3029, `set_session_token_cookie` :3260-3275, `_persist_return_to_cookie` :3278-3301,
  `SSOAuthenticationHandler` :3355+, `get_redirect_url_for_sso` :3715-3734, `upsert_sso_user`
  :3737-3760, role attribute :3990, PKCE strict cache miss :4343, debug route premium gate
  :5201-5231.
- **S2** `litellm/proxy/config_resolvers/sso.py` — `SSO_DESCRIPTORS` field↔env table :25-41,
  `SSO_SECRET_FIELDS`/`SSO_FIELD_ENV_VARS` :44-46, `resolve_sso_config` ("stored row first, then
  process env"), `_decrypt` via `decrypt_value_helper`, `_STRUCTURED_KEYS` role/team mappings.
- **S3** `litellm/proxy/common_utils/admin_ui_utils.py` — `is_admin_ui_disabled()` (`DISABLE_ADMIN_UI`),
  `show_missing_vars_in_env()` (`prisma_client is None` ⇒ `DATABASE_URL` HTML form, 200).
- **S4** `litellm/proxy/_types.py` — `SSO_CONFIG_TABLE_NAME = "LiteLLM_SSOConfig"` :221,
  `max_failed_login_attempts_per_source` (requires `trusted_proxy_ranges`) :2973,
  `mcp_trusted_proxy_ranges` :3273, `mcp_xff_num_trusted_hops` :3280, `trusted_proxy_ranges`
  :3286-3289, `store_model_in_db` :3290, `disable_password_login_when_sso_enabled` :3332-3337,
  `SSOUserDefinedValues` :4504.
- **S5** `litellm/proxy/proxy_server.py` — `fallback_login_link` :1373, DATABASE_URL→Prisma at
  startup :1905-1915, PKCE/Redis + cross-instance login-code warnings :7283-7307,
  `custom_ui_sso_sign_in_handler` wiring :7355-7359, `/fallback/login` :20242-20253, `/login`
  :20266-20357 (JWT via `encode_ui_session_jwt(..., master_key)`, redirect from `get_custom_url`),
  `/login/resume` :20360-20385, `/v2/login` :20387-20420 (nginx-HttpOnly comment), `/v3/login`
  control-plane-only :20453-20540, `mcp_trusted_proxy_ranges` type table :21600.
- **S6** `litellm/proxy/auth/login_utils.py` — `authenticate_user` :228-295 (master key required,
  SSO-disable gate, throttle), `_sign_in` :298-400 — env-credential branch with
  `if os.getenv("DATABASE_URL") is not None: generate_key_helper_fn(...) else: raise ProxyException
  ("No Database connected. Set DATABASE_URL in .env", 500)`; `EXPERIMENTAL_UI_LOGIN` sits after that
  branch.
- **S7** `litellm/proxy/utils.py` — `get_custom_url` :10536-10566, `get_proxy_base_url`
  (`PROXY_BASE_URL`) :10568-10572, `get_server_root_path` :10575-10582.
- **S8** `litellm/proxy/auth/ip_address_utils.py` — `_DEFAULT_INTERNAL_NETWORKS` :60-67,
  trusted-range/hop logic + `use_x_forwarded_for`-without-ranges warning :153-190,
  `is_request_https` :200-227 (PROXY_BASE_URL → trusted-peer `X-Forwarded-Proto` → literal scheme).
- **S9** `litellm/repositories/user_repository.py` — `_FREE_SSO_CREATION` ContextVar +
  `free_sso_user_creation` :46-55, non-premium cap `_count_billable_users(...) >= 5`.
- **S10** `tests/unit/proxy/proxy_server/test_routes_login_sso.py` — shipped login/SSO route tests;
  `trusted_proxy_ranges` cases :588-612 (spray blocked only with ranges configured, incl. `[]`).
- Also inspected (tree at tag `v1.113.0`, `api.github.com/.../git/trees/v1.113.0?recursive=1`):
  `litellm/proxy/auth/oauth2_check.py`, `oauth2_proxy_hook.py`, `litellm/proxy/custom_sso.py`,
  `litellm/proxy/common_utils/expired_ui_session_key_cleanup_manager.py`.
  **Negative result:** no `LITELLM_UI_ADDRESS` symbol in any fetched v1.113.0 file.

### LiteLLM docs (fetched 2026-12-10)

- **S11** OpenID Connect (OIDC) SSO — `https://docs.litellm.ai/docs/proxy/admin_ui_sso` (`.md`):
  Enterprise note "From v1.76.0, SSO is free for up to 5 users" :21; prerequisites (master key +
  **database connection**) :29; `PROXY_BASE_URL` with protocol; register `<PROXY_BASE_URL>/sso/callback`
  :45,:60-61,:123-144,:169-170; generic required env block; Default Login/Logout URL table
  (`/sso/key/generate`, `/sso/callback`, logout default = `PROXY_BASE_URL`, `PROXY_LOGOUT_URL`);
  Redirect-URI-errors section :286-303 (registered URI "exactly `<proxy_base_url>/sso/callback`");
  `GENERIC_USER_ID_ATTRIBUTE` stability guidance; `GENERIC_CLIENT_USE_PKCE`; `/sso/debug/callback`.
- **S12** Admin UI Quick Start — `https://docs.litellm.ai/docs/proxy/ui.md` :19-27 ("Requires proxy
  master key… Requires db connected"), env login `UI_USERNAME`/`UI_PASSWORD` (master key as password
  when unset) :48, shared-cleartext warning :59, `disable_env_credential_login` :62-77,
  break-glass `/fallback/login` :95-117, sign-in-limit knobs :132-141, `DISABLE_ADMIN_UI` :167.
- **S13** Config reference — `https://docs.litellm.ai/docs/proxy/config_settings`:
  `use_x_forwarded_for` :380, `max_ui_session_budget` :301, `disable_env_credential_login` :320,
  `ui_access_mode` :434, `max_failed_login_attempts_per_source` :435, `enable_oauth2_proxy_auth`
  (Enterprise) :449, `mcp_trusted_proxy_ranges` :488, `trusted_proxy_ranges` :489,
  `DISABLE_ADMIN_UI` :1128, `LITELLM_UI_API_DOC_BASE_URL` :1388, `LITELLM_UI_PATH` :1389,
  `LITELLM_UI_SESSION_DURATION` (default `24h`) :1390, `LITELLM_UI_ALLOW_MULTIPLE_SESSIONS` :1391,
  `PROXY_BASE_URL` ("exact origin users see in their address bar") :1608, `PROXY_LOGOUT_URL` :1621,
  `SERVER_ROOT_PATH` :1663, `UI_PASSWORD`/`UI_USERNAME` :1714-1715, the `GENERIC_*` rows.
- **S14** SSO permissions — `https://docs.litellm.ai/docs/proxy/access_management/sso_permissions.md`:
  `ALLOWED_EMAIL_DOMAINS` :21, `ui_access_mode: admin_only` :34, `PROXY_ADMIN_ID` flow :41-59,
  generic OIDC role mapping (`GENERIC_USER_ROLE_ATTRIBUTE`, nested paths) :100-108, teams/groups
  :174-184, `key_generation_settings` :186-197.
- **S15** Virtual keys — `https://docs.litellm.ai/docs/proxy/virtual_keys.md` :31-40 (Postgres
  required, `DATABASE_URL` setup).
- **S16** *(carried from the frozen RESEARCH.md, not re-fetched this run)*
  `docs.litellm.ai/docs/proxy/model_management` — `LITELLM_SALT_KEY` immutability once DB objects
  exist; UI/API-created vs config-owned model ownership (the v1.103.0 trap).

### Traefik / oauth2-proxy / Keycloak

- **S17** Traefik v3 ForwardAuth reference —
  `https://doc.traefik.io/traefik/reference/routing-configuration/http/middlewares/forwardauth/`:
  2XX grants access; options `address`, `authRequestHeaders`, `authResponseHeaders`,
  `addAuthCookiesToResponse`, `authSigninURL`, `preserveLocationHeader`, `maxBodySize`,
  `tls.insecureSkipVerify`; **`forwardBody` "breaks streaming"**; `trustForwardHeader` deprecated in
  favour of entryPoint `forwardedHeaders.trustedIPs`; forwarded request headers
  `X-Forwarded-Method/Proto/Host/Uri/For`.
- **S18** Traefik v3 HTTP Middleware Overview —
  `https://doc.traefik.io/traefik/reference/routing-configuration/http/middlewares/overview/`:
  middlewares attach at **router level** ("all requests matching the router's rule") or **service
  level**; router first, then service.
- **S19** `keycloakopenid` Traefik plugin README —
  `https://raw.githubusercontent.com/jmcarbo/keycloakopenid/master/README.md`: checks the cookie named
  by `TokenCookieName` (default `AUTH_TOKEN`) for a `Bearer …` value and validates it; on an auth
  `code` it exchanges it for a token, sets the cookie, and redirects to the original location;
  `ClientID`/`ClientSecret` or `ClientIDFile`/`ClientSecretFile`; `UseAuthHeader` default false.
- **S21** Traefik v3 Kubernetes Ingress provider reference —
  `https://doc.traefik.io/traefik/reference/install-configuration/providers/kubernetes/kubernetes-ingress/`:
  the provider "derives the corresponding dynamic configuration … which in turn creates the resulting
  routers, services, handlers"; the `router.middlewares` / `service.serverstransport` annotations are
  the cross-provider-referenced knobs (see `crossProviderNamespaces`); `strictPrefixMatching` changes
  prefix semantics. Note the page documents the annotations, **not** the per-path router derivation.
- **S20** oauth2-proxy configuration reference —
  `https://oauth2-proxy.github.io/oauth2-proxy/configuration/overview/`: `--skip-auth-route`
  (`--skip-auth-regex` deprecated) path exemptions, cookie/CSRF-expiry options.
- Keycloak endpoint shapes (`/realms/<realm>/protocol/openid-connect/{auth,token,userinfo}`,
  discovery at `.well-known/openid-configuration`, exact-match redirect URIs, Credentials tab for the
  secret) as used by this repo's own hub config `[R5][R8]` and by LiteLLM's SSO docs `[S11]`.

### This repo (branch `cf-179-feat-implement-litellm`, as it sits now)

- **R1** `charts/litellm/values.yaml` — root/app-template split :1-6; `bitwardenIds`
  `litellm`/`litellm_salt_key`/`litellm_database_url` :34-38; `mcpServers` :59-76; `config`
  (`general_settings.master_key`, health checks) :104-128 (`store_model_in_db: false` :128);
  container `args` `--num_workers 1` :725-731; env rows `LITELLM_MASTER_KEY` (secretKeyRef),
  `NO_DOCS`/`NO_OPENAPI`, `LITELLM_LOCAL_MODEL_COST_MAP`, `LITELLM_SALT_KEY` landed, **`DATABASE_URL`
  commented/parked** :732-764.
- **R2** `charts/litellm/templates/secret-litellm.yaml` — ExternalSecret legs, salt :39-49,
  **commented `DATABASE_URL` leg** :54-69 (the exact place a DB-now + SSO leg lands).
- **R3** `services/gpu/prod/values.yaml` — `ingress.subdomains.ai-router` (clusterBase, `serviceName:
  ai-router`, `service: gpu-litellm`, `port: 4000`) and `ingress.subdomains.litellm` (D37 alias twin),
  both commented "API-only … no SSO redirect" :356-384.
- **R4** `services/gpu/prod/templates/generic-ingress.yaml` — one Ingress per host, single `/`
  `pathType: Prefix`; `router.middlewares` only from `$config.middlewares` :16-19; second Ingress for
  the public `serviceName` host with the same whole-router middleware annotation :44-52; homepage
  keys gated by `dashboardProvider`/`homepageEnabled`.
- **R5** `services/proxy-local/prod/values.yaml` — `proxy.middlewares` (`entrypoint` crowdsec,
  `userAuth: kube-system-oidc-keycloak@kubernetescrd`, allowLists) :62-66; `llama` entry with
  `ssoRedirectPath` (Keycloak auth URL, `client_id=traefik`, redirect to `…/ui/`), `loginSubDomain`,
  and the **2-ingress-split TODO** :300-316; `git`/`forgejo` "hub Keycloak forward-auth breaks
  git-over-HTTPS" :108-118; `forms` "must not hit hub Keycloak" :103-108; ArgoCD "OIDC-exempt,
  structural… the hub keycloakopenid chain had 307'd" :354-361; `ai-router` :325-337 and `litellm`
  :339-352 hub entries (crowdsec + `user-allowlist-remote`, no SSO).
- **R6** `services/proxy-local/prod/templates/proxy/proxy-ingress.yaml` :14-38 — middleware selection
  precedence (manual `middlewares` > `ssoRedirectPath` chain with `router.priority: "10"` > `entrypoint`
  + `userAuth`); `/` Prefix; ExternalName-capable backends on 443.
- **R7** `services/proxy-local/prod/templates/proxy/proxy-ingress-sso.yaml` :1-50 — the repo's
  per-path pattern: a **separate** `-sso-ingress` object, `router.priority: "15"`, `pathType: Exact`
  for the login path plus `ssoAllowedPaths` `Prefix` entries; comment "Be aware this only matches the
  path. It ignores everything ? and after."
- **R8** `charts/traefik/templates/middleware-oidc-keycloak.yaml` — plugin middleware
  `oidc-keycloak` (kube-system): `ClientIDFile`/`ClientSecretFile`, `KeycloakRealm` from values,
  `KeycloakURL: https://login.{{ .Values.domain }}`, `Scope: openid`, `TokenCookieName: AUTH_TOKEN`,
  `UseAuthHeader: "false"`; plus `login-cors` headers middleware.
- **R9** `charts/traefik/values.yaml` — `experimental.plugins.keycloakopenid:
  github.com/jmcarbo/keycloakopenid v0.1.40` (+ crowdsec, geoblock, traefik-mqtt-allowlist sidecar);
  `volumes` mounting secret `traefik-sso` at `/run/secrets/oidc`; entrypoints
  `forwardedHeaders.trustedIPs`/`proxyProtocol.trustedIPs: 10.42.0.0/16`;
  `serversTransport.insecureSkipVerify=true`; `--experimental.abortonpluginfailure=true` (a plugin
  that fails to download takes **every** router using it down); `providers.kubernetesCRD.allowCrossNamespace`
  + `allowExternalNameServices`.
- **R10** `charts/traefik/templates/secret-traefik-sso.yaml` — the platform's SSO-credential idiom:
  one Bitwarden **login** item → `client-id` (`property: username`) + `client-secret`
  (`property: password`) in Secret `traefik-sso`.
- **R11** `AGENTS.md` + `skills/helm-chart-creation` (SKILL.md loaded this run) — the trio law
  (chart entry + ApplicationSet values entry + proxy values entry, `custom-values` UUID only when
  secrets), `<service>-sso` dedicated Bitwarden item, "domain references live in secret templates",
  ANTI-HYBRID `app-template:` nesting, `OVERRIDE_VIA_*` sentinels, ArgoCD-only (never `kubectl apply`),
  gpu cluster is git-only for this run (FRICTION plan entry).
- **R12** Ticket ledger: `DECISIONS.md` D14 (parallel host, `/ui`-vs-`/v1` SSO TODO), D19 (T2 scope:
  virtual keys, salt immutability, `/ui` host split), D29 (MCP client entry at
  `ai-router…/mcp`), D31/D34 (salt pinned, DSN parked), D33 (chart renamed `litellm`), D37 (equal
  alias host, no redirect); `FRICTION.md` (gpu cluster git-only; no docker daemon);
  `RESEARCH.md` (frozen) S20/S34 + the Q6 decision table.

---

## 7. Live-probe checklist (for the deploy/owner leg — nothing here was asserted offline)

All of these need the running pod + a Keycloak client; the offline lanes cannot answer them.

1. `GET https://ai-router.spencerslab.com/ui` today → expect the login page (200) with **no** working
   login DB-less; after the DB flip + `GENERIC_*` env, `GET /sso/key/generate` must 302 to
   `login.<domain>` (before the flip it returns the `DATABASE_URL` HTML page — the proof of §1.2)
   `[S1][S3]`.
2. `GET /sso/get/ui_settings` (route present in the v1.113.0 route table `[S4:641]`) — confirms which
   providers LiteLLM thinks are configured and what `PROXY_BASE_URL` it advertises.
3. After one sign-in: the browser must carry **one** `token` cookie on the pinned origin and no
   session cookie on the other alias (validates §5's stated consequence) `[S1:3260-3275]`.
4. Check the `Secure` flag on `token` (expect `Secure` once `PROXY_BASE_URL` is https) `[S8:200-227]`.
5. Query `LiteLLM_SSOConfig` (and count `LiteLLM_UserTable` rows) to prove nobody has saved UI-side
   SSO settings that would shadow the Git-rendered env `[S2][S4:221]`, and that the SSO-user count
   stays inside the 5-user free band `[S9][S11]`.
6. Confirm the per-source sign-in limit is actually active (it is off until `trusted_proxy_ranges`
   names the proxy CIDR) `[S4:2973][S10:588-612]`.
7. Re-confirm `/v1/chat/completions` streaming and `/mcp` still pass untouched (they must never gain
   a hub OIDC router) `[R5][S17 forwardBody]`.

---

## 8. Reliability notes (storm self-review)

- **Confidence 9/10 — "DB-less blocks every Admin UI login path, SSO included."** Two independent
  code paths plus three doc pages `[S1][S3][S6][S11][S12]`.
- **Confidence 8/10 — the exact v1.113.0 env-var set.** Directly from the source descriptor table
  `[S2]` and corroborated by the docs env reference `[S13]`.
- **Confidence 7/10 — the ≤5-user enforcement semantics.** The cap is in source (`_count_billable_users
  >= 5` for non-premium SSO-created users `[S9]`) and the docs state the 5-user free band `[S11]`, but
  I read `free_sso_user_creation`'s consumer path, not every admission branch, and the hard 403 text
  I quoted lives on the **debug** route `[S1:5225-5231]`. Weakest claim: what exactly happens to the
  *6th* non-premium user on the normal (non-debug) `/sso/callback` path. Verify with probe 5 or by
  reading the `_SSOUserAdmissionError` handler `[S1:3027]`.
- **Confidence 7/10 — "Traefik needs two routers for a path-level auth split."** Well grounded in the
  middleware-attachment model `[S18]` and the repo's own `-sso-ingress` idiom `[R7]`, but I did not
  test a two-path Ingress against this Traefik build; the Ingress provider page I read documents the
  annotations, not the per-path router derivation `[S21]`.
- **Blind spot none of the lanes covered:** LiteLLM's OIDC **API** auth (`enable_jwt_auth`, Keycloak
  as an API-token issuer via `/realms/<realm>/protocol/openid-connect/certs`) — a different feature
  from UI SSO and out of the brief's scope, but it is the natural follow-on once virtual keys arrive
  `[inferred from S13/S14 naming]`.
- **Perspective weighting:** the GitOps-config-authority lens drove the drift warning (§3.3) and the
  "config only via env" recommendation; the SRE/edge lens drove the whole-host-SSO rejection (three
  in-repo incidents `[R5]`). The **security-officer** perspective (why a public admin wall needs
  per-user auth + audit at all) was implicit rather than interviewed; the strongest unsampled
  6th angle would be an audit/compliance view on logging who did what in the UI.

---

# 9. 2026-12-10 follow-up micro-research — SSO works; why the identity lands low, and how to make it admin

Owner status relayed through coord: **native generic OIDC sign-in against Keycloak WORKS** at
v1.113.0 on this deployment (D39 Option A landed, DB landed per D38), but the new identity arrives as
**viewer / internal_user**. Two questions answered from v1.113.0 source + docs; new sources **S22-S31**
in §10. Nothing outside this file was touched.

## 9.0 Root cause, in three lines

1. A brand-new SSO user's row is written with `user_role` = whatever the IdP response yielded, and
   **falls back to the hard-coded `LitellmUserRoles.INTERNAL_USER_VIEW_ONLY`** when the IdP gave no
   valid role — `ui_sso.py:3001-3002`, again at `ui_sso.py:4145` `[S1]`. That insert also pins
   `models=[]`, `max_budget=litellm.max_internal_user_budget`,
   `budget_duration=litellm.internal_user_budget_duration` `[S1:2572-2579]`.
2. LiteLLM looks for the role in the claim named by `GENERIC_USER_ROLE_ATTRIBUTE` (**default `role`**)
   `[S1:1056,1314]` — Keycloak's default userinfo response carries no such claim, and LiteLLM's own
   docstring says exactly that about Keycloak: role extraction has to come off the **access token**
   because "some SSO providers (e.g., Keycloak) do not include role claims in the UserInfo endpoint
   response" `[S22 process_sso_jwt_access_token, ui_sso.py:977-1012]`.
3. `internal_user_viewer` is **DEPRECATED** in the docs' own role table ("Use team/org specific roles
   instead") `[S24]` — so the default landing spot is the weakest, deprecated role, not a misconfig.

## 9.1 Q1 — Manual promotion (master-key login, `/user/update`, Users page)

**Is the master-key UI login still available with SSO enabled? YES — by default.**
`_admin_credentials_match()` returns true whenever `general_settings.disable_env_credential_login` is
not `True` and the entered username/password match the env credentials
`[S23 login_utils.py:170-176]`, and `is_env_credential_login_enabled()` documents the only two ways
that path dies: `disable_env_credential_login: true` unconditionally, or
`disable_password_login_when_sso_enabled: true` **as a side effect when SSO is fully configured**
`[S23 login_utils.py:185-198]`. Both default `false` `[S26]`; the login itself is `UI_USERNAME`
(default `admin`) + `UI_PASSWORD`, and "If `UI_PASSWORD` is unset, the master key itself is accepted
as the password. Anyone who signs in this way is a proxy admin" `[S25]`.
**Sequencing consequence for this run:** do the promotion **before** applying
`disable_env_credential_login: true` (which §5 step 3 recommends once a DB admin exists). After that
flag, the only logins are DB users and SSO; the documented break-glass is a DB `proxy_admin` user with
a password signing in at `/fallback/login` `[S25][S3]`.

**`/user/update` shape (tag-verified).** `POST /user/update`, `dependencies=[Depends(user_api_key_auth)]`
+ `@management_endpoint_wrapper`, body `UpdateUserRequest`
`[S23 internal_user_endpoints.py:2000-2006]`; the route's own curl example is exactly the promotion call
`{"user_id": "…", "user_role": "proxy_admin_viewer"}` with `Authorization: Bearer $LITELLM_MASTER_KEY`
`[S23:2011-2017]`; documented fields include `user_id`, `user_email`, `user_role`, `teams`,
`max_budget`, `budget_duration`, `models`, `password`, `auto_create_key`, `user_alias`
`[S23:2020-2046]`. A DB is mandatory (`prisma_client is None` → `Not connected to DB!`)
`[S23 _update_single_user_helper]`, and the row is located by `user_id` first, else by `user_email`.
Authorization, verbatim from the tag `[S23:1620-1645]`:
* `user_role` in the payload ⇒ caller must be `proxy_admin`, else **403 "Only proxy admins can modify
  user roles."** `[:1626-1627]` (same rule on `/user/bulk_update` `[:2238]`);
* updating somebody else's row without being them ⇒ 403 `[:1629-1637]`;
* unknown user + non-admin caller ⇒ 404 "Only PROXY_ADMIN can create users via /user/update; use
  /user/new instead" `[:1638-1645]` (no silent create).
The master key authenticates as proxy admin, so `curl -H "Authorization: Bearer $LITELLM_MASTER_KEY"
-$PROXY_BASE_URL/user/update -d '{"user_id":"<sub>","user_role":"proxy_admin"}'` is the promotion call.

**`user_id` semantics — it is the LiteLLM user row id, and for an SSO user that IS the IdP identity
value, not the email.** Docs: "SSO users get their `user_id` from the identity provider. Copy the ID
from the UI and set it as `PROXY_ADMIN_ID`" `[S27]`. With the §5-recommended
`GENERIC_USER_ID_ATTRIBUTE=sub`, that id is the **Keycloak `sub` UUID**; the email is written into the
same row as `user_email` `[S1:2196-2199]`, so `"user_email": "<keycloak email>"` is an acceptable
alternative key for `/user/update` (email lookup). Note the docs' warning about the *email* being the
login-match key for invite/break-glass users — "Give it an email that no account in your SSO provider
uses, since an SSO sign-in with the same email is matched to this user and can change its role"
`[S25]` — i.e. e-mail matching is real, so prefer `sub`.

**Users-page role edit** is the same endpoint: "To change the admin later, update the user role through
`/user/update` or the **Internal Users** page" `[S27]`, and the documented bootstrap is
`Internal Users → + Invite User`, set role `proxy_admin` `[S25]`. The dropdown's contents come from
`GET /user/available_roles`, which exposes exactly the four UI-assignable roles
(`proxy_admin`, `proxy_admin_viewer`, `internal_user`, `internal_user_viewer`) `[S23]`.

**Role values and who gets Admin UI access** (enum source `[S22 litellm/types/proxy/auth/user_roles.py:5-36]`
+ docs role table `[S24]`):

| Value | Source enum | Grants |
|---|---|---|
| `proxy_admin` | `PROXY_ADMIN` | Everything: orgs, teams, **all users, role changes**, all keys, all spend `[S24]`. The only role that can call `/user/update` with `user_role` `[S23:1626]` |
| `proxy_admin_viewer` | `PROXY_ADMIN_VIEW_ONLY` | Login, view all keys/spend; **cannot** create/delete keys or add users `[S24]` |
| `internal_user` | `INTERNAL_USER` | Login, view/create/delete **own** keys, own spend; cannot add users `[S24]` |
| `internal_user_viewer` | `INTERNAL_USER_VIEW_ONLY` | Login, read own keys/spend; **DEPRECATED** `[S24]`. ← the SSO default landing spot `[S1:3001-3002]` |
| `org_admin` | `ORG_ADMIN` | Org-scoped admin, **Premium** feature; not in the UI dropdown `[S22][S23][S24]` |
| `team`, `customer` | `TEAM`/`CUSTOMER` | JWT-scope / external-customer roles, not Admin UI admin roles `[S22]` |

`general_settings.ui_access_mode: "admin_only"` narrows *who may sign in to the UI at all* to
`proxy_admin` + `proxy_admin_viewer` (field `Literal["admin_only","all"]` default `all`
`[S28 _types.py:2969]`, enforced at `[S1:4153-4156]`, docs `[S27]`).

**⚠ Durability caveat the owner must know (this is the trap):** a manual promotion is **overwritten on
the next SSO login whenever the IdP supplies a valid role**. `_build_sso_user_update_data` writes
`user_role` into the existing row on every sign-in if `_should_use_role_from_sso_response()` passes —
"if SSO provides valid role" in `upsert_sso_user`'s own docstring, `update_many(where={"user_id": …})`
`[S1:2177-2212, 2138-2149, 3737-3763]`. So: with today's Keycloak claim set (no role claim) a manual
promotion **sticks**; the moment §9.2's mapping is enabled for the same user, the mapping wins every
login. Pick one mechanism per user.
Side effect worth noting: setting `user_role: internal_user` via `/user/update` also resets
`max_budget`/`budget_duration` to `max_internal_user_budget`/`internal_user_budget_duration`
`[S23 _internal_user_role_defaults][S29]`.

## 9.2 Q2 — Automatic claim mapping: the exact v1.113.0 keys, and where they live

**There is no `GENERIC_ALLOWED_ROLE_IDS` and no `general_settings.default_user_role` at this tag** —
negative results: neither appears in the generic SSO path's env reads `[S1 role-key sweep]` nor in the
config-settings env reference `[S26]`. The whole generic role surface is these four env vars
(presence column = where the value is read from at runtime):

| Exact key (v1.113.0) | Lives in | Read at | Meaning |
|---|---|---|---|
| `GENERIC_USER_ROLE_ATTRIBUTE` | **env only** | `[S1:1056, 1314, 3990]` | Claim path whose value must be a LiteLLM role string (`proxy_admin`, …). Default `role`; **nested paths supported** (`attributes.litellm_role`) via `get_nested_value` `[S1:1057][S27]`. Values that aren't valid roles are silently ignored `[S1:2143-2148]` |
| `GENERIC_ROLE_MAPPINGS_ROLES` | **env only** | `[S1:1554-1577]` | Python-dict string, parsed with `ast.literal_eval`: `{"proxy_admin": ["litellm-admins"], "internal_user": ["litellm-users"]}` `[S26]` |
| `GENERIC_ROLE_MAPPINGS_GROUP_CLAIM` | **env only** | `[S1:1555, 1568]` | Claim **on the decoded access token** holding the user's groups (`get_nested_value(access_token_payload, group_claim)` `[S1:1035]`); accepts a list or a comma-separated string `[S1:1038-1044]` |
| `GENERIC_ROLE_MAPPINGS_DEFAULT_ROLE` | **env only** | `[S1:1556, 1569]` | Role when no group matches — and it is also what `determine_role_from_groups` returns when `roles` is empty `[S1:951-953, 968-974]`. **This is the configurable answer to "what role does a new SSO user get"** |
| `PROXY_ADMIN_ID` | **env only** | `[S1:2302-2315]`, called `[S1:4145-4149]` | If it equals the SSO user's `user_id`, LiteLLM itself writes `user_role = proxy_admin` into the DB row at login and returns admin — one-line answer for a single operator, no Keycloak mappers `[S27]` |

Mechanics that decide the outcome:
* Role-mapping construction: DB `role_mappings` are loaded first, then — **if `GENERIC_ROLE_MAPPINGS_ROLES`
  is set — the env values build the `RoleMappings` object and the function returns immediately**
  `[S1:1540-1577]`. Group matching picks the **highest-privilege** role in
  `LITELLM_USER_ROLE_HIERARCHY` (`proxy_admin` > `proxy_admin_viewer` > `internal_user` >
  `internal_user_viewer`) `[S1:931-966]`.
* Group/role claims are read from the **access token**, not from userinfo, by
  `process_sso_jwt_access_token` (unconditional call site `[S1:1835-1837]`), which decodes the JWT
  without signature verification `[S1:1003-1012]`. **Consequence for Keycloak: the mapper must put the
  roles/groups into the Access Token** (client scope / protocol mapper on the token), not only into
  userinfo — otherwise LiteLLM never sees them.
* `GENERIC_INCLUDE_TOKEN_CLAIMS=true` is a *different* knob (merge id-/access-token claims into the
  user identity when userinfo is incomplete `[S1:1689, 1703-1711][S30]`); it is **not** what enables
  role mapping, though it is the right extra switch if `GENERIC_USER_ID_ATTRIBUTE`/email must also come
  from the token.

**How the D39 shadowing rule applies — it is per-surface, and the polarity flips.** D39's drift law (the
`LiteLLM_SSOConfig` DB row shadows Git-rendered env) is true for the **scalar** SSO fields, because the
resolver "stored row first, then process env" `[S31 config_resolvers/sso.py resolve_sso_config; row name
`LiteLLM_SSOConfig` from S4:221]` — that set is `GENERIC_CLIENT_ID/SECRET`, the three endpoints,
`GENERIC_SCOPE`, `PROXY_*`, `GOOGLE_*`, `MICROSOFT_*`, `SAML_*`. The **role/team mappings are
`_STRUCTURED_KEYS` on that same row** `[S31]` but are resolved the other way round — env wins over the
DB copy `[S1:1557-1577]`. And the four role keys above are **not SSO-row fields at all**, so saving SSO
in the Admin UI can never shadow them. Second, bigger drift surface: the `general_settings` keys used
here (`ui_access_mode`, `disable_env_credential_login`,
`disable_password_login_when_sso_enabled`) can also be DB-persisted — the source's own recovery note
says "unset the setting in config.yaml (**or the DB-persisted general_settings**) and restart the
proxy" `[S23 login_utils.py:260-268]`.

### Recipes (pick one per person)

| Goal | Do this |
|---|---|
| **One operator admin, zero Keycloak surgery** (recommended now) | `GENERIC_USER_ID_ATTRIBUTE=sub`; `PROXY_ADMIN_ID=<your Keycloak sub>` → login self-promotes `[S1:2302-2315][S27]`. Sign out/in once so the cached token picks the role up `[S27]` |
| Group-driven roles (several admins/viewers) | Keycloak: realm/client role (e.g. `litellm_admin`) + a **token** mapper exposing it (e.g. `groups`, or `resource_access.<client>.roles`); then `GENERIC_ROLE_MAPPINGS_GROUP_CLAIM=groups`, `GENERIC_ROLE_MAPPINGS_ROLES='{"proxy_admin": ["litellm_admin"], "internal_user": ["litellm_user"]}'`, `GENERIC_ROLE_MAPPINGS_DEFAULT_ROLE=internal_user` `[S1:1554-1577][S26]` |
| Role literally in a claim | `GENERIC_USER_ROLE_ATTRIBUTE=attributes.litellm_role` with the claim value exactly one of the four role strings `[S1:1056-1062][S27]` |
| Nobody-but-admins can even reach the UI | `general_settings.ui_access_mode: "admin_only"` `[S28][S27]` — and keep a DB `proxy_admin` break-glass user, since `disable_password_login_when_sso_enabled` would block it too `[S4:3332-3337][S25]` |
| One-time manual fix, no IdP change | `/user/update` with the master key (`user_id` = Keycloak `sub`, `user_role: proxy_admin`) `[S23]` — but it is re-written at each login **if** a mapping starts producing a role `[S1:2177-2212]` |

Free-band reminder while mapping groups: automatic role mapping makes it easy to cross the
**≤5-SSO-user non-premium cap** for user *creation* `[S9][S11]` — users beyond five will not be
admitted without `LITELLM_LICENSE` (owner accepted that band in D39).

### Verify live (4 probes)

1. After login, `GET $PROXY_BASE_URL/user/available_roles` (master key) → the four assignable roles;
   then the Users page row for the operator: `user_id` must equal the Keycloak `sub`,
   `user_role` = expected `[S23][S27]`.
2. Second login, then re-read the row: unchanged ⇒ no claim is producing a role (manual promotion is
   safe); changed ⇒ the mapping owns the role `[S1:2177-2212]`.
3. To see what the IdP actually put in the token, temporarily set `ENABLE_SSO_DEBUG=true` and register
   the extra redirect `<PROXY_BASE_URL>/sso/debug/callback` — the debug routes 404 without that flag
   `[S1:5201-5215][S30]`.
4. Confirm `PROXY_ADMIN_ID` fired: the log/DB row flips to `proxy_admin` on login
   `[S1:2304-2313]`.

---

## 10. Added sources for §9 (same numbering convention)

Upstream v1.113.0 source (`https://raw.githubusercontent.com/BerriAI/litellm/v1.113.0/<path>`):

- **S22** `litellm/types/proxy/auth/user_roles.py` — `LitellmUserRoles` enum :5-36
  (`proxy_admin`, `proxy_admin_viewer`, `org_admin`, `internal_user`, `internal_user_viewer`, `team`,
  `customer`) + descriptions; re-exported by `litellm/proxy/_types.py:202-204`.
- **S23** `litellm/proxy/management_endpoints/internal_user_endpoints.py` — `/user/update` route +
  docstring/curl/params :2000-2046; `_check_user_update_authz` :1620-1645 (403 role rule :1626-1627,
  403 other-user :1629-1637, 404 silent-create guard :1638-1645); bulk-update role rule :2238;
  `/user/available_roles` (four UI roles); `_internal_user_role_defaults`;
  `_update_single_user_helper` (DB required, lookup by `user_id` then `user_email`).
  Plus `litellm/proxy/auth/login_utils.py` — `_admin_credentials_match` :170-176,
  `is_env_credential_login_enabled` :185-198, DB-persisted-general_settings recovery note :260-268.
- **S24** LiteLLM docs — Role-based Access Controls `https://docs.litellm.ai/docs/proxy/access_control`
  :24-44 global role table (`internal_user_viewer` **DEPRECATED**), :60-109 "What Can Each Role Do".
- **S25** LiteLLM docs — Admin UI Quick Start `https://docs.litellm.ai/docs/proxy/ui` (:48 env login /
  master key as password; :62-77 `Internal Users → + Invite User` with role `proxy_admin`,
  `disable_env_credential_login`; :95-117 break-glass DB admin + `/fallback/login` + the
  "email matched by SSO sign-in can change its role" warning).
- **S26** LiteLLM docs — config reference `https://docs.litellm.ai/docs/proxy/config_settings`
  `GENERIC_USER_ROLE_ATTRIBUTE` :1223, `GENERIC_ROLE_MAPPINGS_DEFAULT_ROLE` :1227,
  `GENERIC_ROLE_MAPPINGS_GROUP_CLAIM` :1228, `GENERIC_ROLE_MAPPINGS_ROLES` :1229 (dict-string example),
  `disable_env_credential_login` :320, `ui_access_mode` :434, `PROXY_ADMIN_ID` :1602,
  `UI_PASSWORD`/`UI_USERNAME` :1708-1709.
- **S27** LiteLLM docs — SSO Permissions
  `https://docs.litellm.ai/docs/proxy/access_management/sso_permissions` (:28-34 `ui_access_mode:
  admin_only`; :41-59 `PROXY_ADMIN_ID` = "SSO users get their user_id from the identity provider" +
  role change via `/user/update` or the Internal Users page + re-login to refresh the cached token;
  :100-108 generic OIDC role attribute incl. nested paths; :174 groups-claim-in-access-token note).
- **S28** `litellm/proxy/_types.py` — `ui_access_mode: Literal["admin_only","all"] | None = Field("all")`
  :2969 (and the dict form accepted at runtime `[S1:2395-2399, 3813-3832]`).
- **S29** LiteLLM docs — Internal user budgets
  `https://docs.litellm.ai/docs/proxy/internal_user_budgets` (`/user/update` setting
  `user_role: internal_user` resets `max_budget`/`budget_duration`).
- **S30** LiteLLM docs — OIDC SSO page `https://docs.litellm.ai/docs/proxy/admin_ui_sso`
  (`GENERIC_INCLUDE_TOKEN_CLAIMS`, `/sso/debug/login` + `ENABLE_SSO_DEBUG`, additional debug redirect
  URI).
- **S31** `litellm/proxy/config_resolvers/sso.py` — `SSO_DESCRIPTORS` scalar set +
  `_STRUCTURED_KEYS = ("role_mappings", "team_mappings")` + `resolve_sso_config` ("stored row first,
  then process env"); table name `LiteLLM_SSOConfig` from `litellm/proxy/_types.py:221`.

Repo context: **D38** (Postgres pulled forward — the DB that makes all of §9 reachable) and **D39**
(Option A native generic OIDC + the drift law §9.2 refines) in `DECISIONS.md`, as ruled 2026-12-10.

### Reliability note for §9

High confidence (source-line-verified at the tag, not from docs alone): the enum values `[S22]`, the
`/user/update` route + authz messages `[S23]`, the four role keys and their read sites, the
access-token claim source, `PROXY_ADMIN_ID` self-promotion, and the hard `internal_user_viewer` default
`[S1]`. Medium confidence: whether Keycloak's out-of-the-box client carries a `role` claim in *your*
realm (realm-dependent — probe 3 decides) and the exact behaviour of the DB-persisted `general_settings`
store for `ui_access_mode` (only documented indirectly by `[S23:260-268]`) — treat as drift-surface
suspects, not as settled facts.
