# EXPLORE-SSO.md — cf-179 follow-on scout: SSO-connecting the LiteLLM UI

Scout: agent-explore, 2026-12-10. Owner ruling: `https://ai-router.spencerslab.com/ui` must be
SSO-connected. Skills loaded first: `/helm-chart-creation`, `/pipeline-conventions`. This file
ADDS to the frozen `EXPLORE.md`/`RESEARCH.md` (untouched; §5 cites their parked markers instead
of restating them). All paths relative to the worktree root. Labels: **[read]** = file read this
pass, **[probe-deferred]** = live-cluster fact not probed (readonly MCP available if plan wants
confirmation), **[needs-research]** = upstream-app behaviour question for agent-research.

---

## 1. The SSO mechanism — what "SSO is done a lot" concretely means here

There is **no OIDC middleware on any owning cluster**. SSO is a **proxy-local (hub) concern** plus
**app-level OIDC clients**, with Keycloak as the IdP. Four distinct hub postures exist, all rendered
by the same five templates:

| Posture | Hub entry shape | Who authenticates | Live examples |
|---|---|---|---|
| P1 **edge forward-auth** (default chain) | bare entry — no `ssoRedirectPath`, no manual `middlewares` | Traefik plugin `keycloakopenid` (`kube-system-oidc-keycloak@kubernetescrd`), `AUTH_TOKEN` cookie, shared `traefik` client | `pictaria`, `edms`, `training`, `erp`, `backup-*` (`services/proxy-local/prod/values.yaml:190-217,248-255`; chain at `:36-40` of `proxy-ingress.yaml`) |
| P2 **redirect-to-IdP + app-level login** | `ssoRedirectPath` (+ usually `loginSubDomain: "login"`, optional `ssoAllowedPaths`) | the **app itself** — hub only redirects unauthenticated (403) browsers to Keycloak's authorize URL with the **app's own client_id**; the app finishes OIDC and holds its own session | `boards`(wekan), `graphs`(grafana), `posts`(postiz), `polls`(rallly), `bri-budget`/`wuulf-budget`/`budget`(actual), `audiobook-player`, `llama` (`values.yaml:134-217,290-314`) |
| P3 **app-host self-redirect** | `ssoRedirectPath` = a path on the app's own host, no `loginSubDomain` | app's built-in SSO entry route | `player` → `/sso/OID/start/login.$domain` (`:134-136`), `pictures` → `/auth/login` (`:148-153`) |
| P4 **no SSO at all** | manual `middlewares` crowdsec-only, or crowdsec+allowlist | app's own auth / IP wall | `git`/`forgejo`/`forms`/`paste`/`cluster` crowdsec-only (`:107-131,221-226,354-368`); `llama`, **`ai-router`, `litellm`** = crowdsec + `user-allowlist-remote` (see §5/§6) |

**IdP**: Keycloak = `charts/keycloakx` (wrapper), deployed on the **infra** cluster
(`services/infra/prod/values.yaml:50-55` charts key; `:63-66` ingress `subdomains.login` →
`service: infra-keycloakx-http` port 80). Realm `SpencersLab` everywhere:
`custom-values/proxy-local/prod-values.yaml:24` (`traefik.keycloak.realm`), `:33` (`authRealm`),
`services/proxy-local/prod/values.yaml:6` (`authRealm: OVERRIDE_VIA_CUSTOM_VALUES`).
`login.<domain>` is a hub P1-style entry (`proxy-local values.yaml:70-74`, target defaults to the
name per `proxy-service.yaml:12` → `login.<domain>` apex which the **infra** cluster serves).

**Keycloak clients referenced by hub redirects** (authorize URLs in `values.yaml:140,165,169,173,177,208,212,216,304`):
`audiobookshelf`, `wekan`, `grafana`, `postiz`, `rallly`, `actualbudget`, `traefik` (llama +
`registration`/`player` flows). Per-cluster items — the `boards` twin on the dev board uses the
same grammar. **No `litellm`/`ai-router` client id appears anywhere yet** [read].

### What `target: gpu` links get TODAY (the exact current posture, D14/D37)

- `services/proxy-local/prod/values.yaml:325-337` — `ai-router`: `target: gpu`, manual
  `middlewares: "kube-system-crowdsec@kubernetescrd,user-allowlist-remote@file"` (public),
  `ingressRoute.middlewares` = crowdsec + `user-allowlist@file` (LAN). Comment states "deliberately
  NO ssoRedirectPath/loginSubDomain: API-only host, no /ui surface while DB-less; the /ui-vs-/v1
  split stays the dated TODO on llama and a stage-2 decision (D19-T2)".
- `:339-352` — `litellm`: byte-shape twin, D37 alias, same deliberate no-SSO.
- Because `middlewares:` is set manually, `proxy-ingress.yaml:25-26` uses it verbatim — the P1
  `oidc-keycloak` forward-auth and the P2 `default-redirect-*` middleware are **never attached**.
  GPU-side (`services/gpu/prod/templates/generic-ingress.yaml:17-20,48-51`) middlewares render ONLY
  if the subdomain block sets `middlewares:` — `ai-router` (`services/gpu/prod/values.yaml:362-368`)
  and `litellm` (`:379-383`) set none, so the gpu traefik applies **zero auth middleware**; the
  only walls are hub crowdsec + IP allowlist + LiteLLM's bearer master key (`NO_DOCS`/`NO_OPENAPI`
  on, `charts/litellm/values.yaml:741-742`).
- The allowlists are IP walls: `user-allowlist@file`/`user-allowlist-remote@file` come from
  `/data/user-allowlist.yaml` (`ALLOWLIST_FILE` at `charts/traefik/templates/secret-traefik-mqtt.yaml:22`),
  written by the pinned `ghcr.io/ownyourio/traefik-mqtt-allowlist:0.0.12` sidecar
  (`charts/traefik/values.yaml:76-90`) into the `proxy-allowlist` PVC (`values.yaml:52-56`,
  `providers.file.directory=/data/` `:24`, watch `:64-66`). MQTT feed contents = **[probe-deferred]**.
- Reference for the API-exempt precedent: `cluster` (ArgoCD) hub entry `:354-368` +
  `.agents/plans/2026-12-10-bug-proxy-local-argocd-api-oidc-bypass.md:8-10,57` — hub forward-auth
  307s bearer-API clients; self-authenticating apps get crowdsec-only.

## 2. Hub rendering chain: `ssoRedirectPath`/`loginSubDomain` → Traefik objects

All five templates live in `services/proxy-local/prod/templates/proxy/`; they range over
`.Values.proxy.subdomains`:

1. **`proxy-middleware.yaml`** — for every entry with `redirect` or `ssoRedirectPath` (`:2`), emits
   `Middleware redirect-<name>` (ns `default`, so referenced as `default-redirect-<name>@kubernetescrd`)
   using plugin `traefik-plugin-redirect-on-status` (`charts/traefik/values.yaml:108-110`,
   `m-riedel/...v1.0.1`): `redirectUri: https://<loginSubDomain|redirect.subdomain|$name>.<domain><path>`
   (`:15-16`), `redirectCode` default **307** (`:17`), trigger status default **"403"** (`:23-25`)
   — i.e. it fires when the *chain* (allowlist) or the *backend* answers 403. `$domain`/`$authRealm`
   placeholders in the path are substituted by regex (`:5-6`).
2. **`proxy-ingress.yaml`** (public router, priority 10 `:29`) — middleware choice precedence:
   manual `middlewares` (`:25-26`) **wins over** the sso branch (`:28-34`,
   `[crowdsec, default-redirect-<name>@kubernetescrd, user-allowlist-remote@file]`) which wins over
   the P1 default `[crowdsec, kube-system-oidc-keycloak@kubernetescrd]` (`:37-40`).
   **GOTCHA [read]**: adding `ssoRedirectPath` to an entry that keeps a manual `middlewares:` line
   produces the redirect Middleware object but **attaches it nowhere** — exactly llama's state
   (`proxy-local values.yaml:304-309`: sso lines present, manual crowdsec+allowlist line wins, the
   `default-redirect-llama@kubernetescrd` lines sit commented at `:309/:313`).
3. **`proxy-ingress-sso.yaml`** — per sso entry, a second Ingress `<name>-sso-ingress`
   (priority 15 `:17`, middlewares = **crowdsec only** `:16`): `pathType: Exact` on the stripped
   redirect path on host `<name>.<domain>` (`:28-38`) plus every `ssoAllowedPaths` as Prefix
   (`:39-49`). All back onto `<name>-service:443`. This is the "SSO-relevant paths bypass the wall"
   leg (e.g. `audiobook-player`'s `/auth/openid`,`/auth/refresh` `:142-147`; `polls`' invite/API
   paths `:178-186`).
4. **`proxy-ingress-local.yaml`** — LAN `IngressRoute`s (ClientIP 10/8+192.168/16): the general
   local route (priority 100 `:20-27`) with the same manual-wins precedence for
   `ingressRoute.middlewares` (`:32-43`); plus, only when `ssoRedirectPath` is set, a
   `<name>-local-sso-ingress` (priority 150 `:44-78`) serving the SSO path + allowed paths with
   crowdsec only.
5. **`proxy-service.yaml`** — always: `ExternalName <name>-service → <target|name>.<domain>`,
   port 443 (`:9-14`). For ai-router/litellm `target: gpu` = gpu cluster apex (mesh/LB DNS).

GPU-side has **no auth path** in its shared template (§1) — ingress-level SSO exists only at the
hub; anything wanting per-cluster forward-auth would need its own middleware, and the other
clusters' traefik charts deploy the same `middleware-oidc-keycloak.yaml` (charts/traefik is
installed per-cluster; `kube-system-oidc-keycloak@kubernetescrd` is referenced from the hub, and
`services/gpu/prod/values.yaml` never references it [read]).

**P2 with app-level login pairing** (ingress-SSO + app OIDC together) exists today for: grafana
(`services/monitoring/prod/values.yaml:474` keycloak block — Grafana OIDC with its own client),
postiz (`charts/postiz` `postiz-sso`/`temporal-sso`), rallly (`charts/rallly` `rallly-sso`),
actualbudget (`charts/actualbudget` `actualbudget-sso-secret`), wekan/immich/audiobookshelf
equivalents, **open-webui** (the closest gpu-cluster twin, §3), argocd (`charts/base`), coder
(`coder-sso-secret`, currently disabled: `services/gpu/prod/values.yaml:1168-1169` etc. are
hivetools-MCP `# oidc:` blocks, **not** an app UI — flagged so nobody mistakes them for precedent),
forgejo (`forgejo-sso`), mediamanager, hivetools MCPs (`mcp-sso`).

## 3. IdP-client secret precedents (bitwardenIds pattern to copy)

House law (`skills/helm-chart-creation` §5): SSO client creds = **one dedicated LOGIN item named
`<service>-sso`**, username = client_id, password = client_secret, store `bitwarden-login`.

| Chart | key | Secret template | Notes |
|---|---|---|---|
| open-webui (external chart, values in the gpu umbrella) | `open-webui-sso-secret` (`services/gpu/prod/values.yaml:12`) | `services/gpu/prod/templates/secrets-open-webui.yaml` | **The canonical app-OIDC twin.** `:13` `OPENID_PROVIDER_URL = {{ .provider_url }}/.well-known/openid-configuration`; `:14-15` `OAUTH_CLIENT_ID/SECRET` from the LOGIN item's username/password (`:47-70`); `:71-81` **provider URL comes from the item's URI field via the `bitwarden-uri` SecretStore** (so the Keycloak URL is per-cluster data, not Git); `:19-21` `ENABLE_LOGIN_FORM: "false"`, `ENABLE_OAUTH_SIGNUP: "true"`. UUID home: `custom-values/gpu/prod-values.yaml:46` |
| traefik (the hub's own P1 client) | `traefik-sso-secret` (`charts/traefik/values.yaml:6`) | `charts/traefik/templates/secret-traefik-sso.yaml:20-34` | same username→client-id / password→client-secret shape; consumed as **files** mounted at `/run/secrets/oidc/` (`charts/traefik/values.yaml:207-209`) by `middleware-oidc-keycloak.yaml:10-11` |
| base (ArgoCD) | `argocd-sso-secret` (`charts/base/values.yaml:9`) | `charts/base/templates/secret-argocd-sso.yaml` | issuer/clientId/clientSecret injected at `charts/base/values.yaml:82-105` (`$argocd-sso:` placeholders); hub exemption documented §1 |
| hivetools (MCP) | `mcp-sso` (`charts/hivetools/values.yaml:11`) | `charts/hivetools/templates/secret-mcp-keycloak-oidc.yaml` + `mcpoidcconfig-keycloak.yaml:17-21` (`issuer: https://login.<domain>/realms/<realm>`) | OIDC currently `UNREFERENCED` (comment `:5-7`; per-server `# oidc:` blocks parked since 2026-09) |
| immich | `immich-sso-secret` (`charts/immich/values.yaml:2`) | `charts/immich/templates/secret-immich-sso.yaml` | consumed via `name: immich-sso` (`charts/immich/values.yaml:70`) |
| mediamanager | `mediamanager-sso` (`charts/mediamanager/values.yaml:9`) | `charts/mediamanager/templates/secret-mediamanager.yaml:25-26,64-82` | explicit comment: LOGIN item, username=client_id |
| postiz / rallly / forgejo / actualbudget / coder | `postiz-sso`, `temporal-sso`, `rallly-sso`, `forgejo-sso`, `actualbudget-sso-secret`, `coder-sso-secret` | respective `templates/secret-*.yaml` | same grammar; coder also reads a custom field `oidcEmailDomain` (`charts/coder/templates/secret-coder.yaml:31`) — the pattern for any realm attribute that must not live in Git |

**GPU-cluster delivery lane for a new litellm SSO item** (D24 both-homes law, proven live this
ticket): sentinel in `charts/litellm/values.yaml:35-38` `bitwardenIds:` + real UUID in
`custom-values/gpu/prod-values.yaml` (litellm precedent rows `:19-21`) + per-app twin block
(`services/gpu/prod/values.yaml:481-484`). A `litellm-sso` key would ride exactly this lane.
gpu umbrella note: legacy keys there resolve via `OVERRIDE_VIA_CLUSTER_ANNOTATION`
(`services/gpu/prod/values.yaml:12-16`), new keys use `OVERRIDE_VIA_CUSTOM_VALUES` (`:22-33` comment).

## 4. What a LiteLLM-side SSO would plug INTO

- **`general_settings` surface**: `charts/litellm/values.yaml:107-120` — today `master_key`,
  `background_health_checks: true`, `health_check_interval: 300`. This is the mount point for any
  LiteLLM-native auth keys. **D36 landmine law** (ticket `DECISIONS.md:52`; runbook
  `.agents/notes/2026-12-10-cf-179-ai-router-transition-contract.md:334-337`): v1.113.0 reads
  `store_model_in_db` ONLY from `general_settings` (`proxy_server.py:7313`) — the current
  `litellm_settings.store_model_in_db: false` (`values.yaml:128`) is inert-by-seat; any UI/auth
  feature that requires the DB must flip `general_settings` (that's T2, card `DssTEgqFCXNnDbTuX`).
- **Env surface**: `charts/litellm/values.yaml:732-764` — `LITELLM_MASTER_KEY` (secretKeyRef
  `litellm`), `NO_DOCS: "true"`, `NO_OPENAPI: "true"` (`:741-742`), `LITELLM_LOCAL_MODEL_COST_MAP`,
  `LITELLM_SALT_KEY` (`:755-759`), `DATABASE_URL` **commented-parked until T2** (`:760-764`, presence
  opens a Prisma connection at boot). Client-side key leg: `{env:GPU_AI_API_KEY}`
  (`.opencode/opencode.jsonc:137` comment + runbook `:52,198`).
- **UI reality check [read]** (ticket `RESEARCH.md`): `/ui` sign-in needs **proxy_admin + connected
  Postgres** (S48, table row at `RESEARCH.md:712`); model/UI/API share the management API (S48);
  `oidc/` api_key support exists since v1.109.0 (S34, `RESEARCH.md:152`). Stage-1 is DB-less, so
  **LiteLLM-native UI login cannot function before T2** unless LiteLLM v1.113.0 has a DB-less
  UI-auth path — **[needs-research]**.
- **Two alias hosts**: `ai-router.spencerslab.com` + `litellm.spencerslab.com` are EQUAL aliases on
  the same `gpu-litellm:4000` release (D37: `DECISIONS.md:52`; gpu `values.yaml:362-383`; hub
  `:331-352`; runbook `:34-40` — "`/ui` reachable on both hosts", round-6 live-confirmed).
  Consequences for SSO [read]: (a) every hub object is per-`$name` — a SSO posture must be applied
  to BOTH twin blocks or the hosts diverge; (b) any hub cookie (`AUTH_TOKEN`) or app cookie is
  host-scoped — a session established on `litellm.<domain>` does not carry to `ai-router.<domain>`
  (no cookie-domain consolidation exists anywhere in the hub templates [read]); (c) OIDC
  `redirect_uri` must pin ONE canonical host (ai-router is canonical, runbook `:39-40`) or Keycloak
  client redirect-URI allowlists must carry both. (d) Session affinity: no issue at workload level
  (`replicas: 1`, `charts/litellm/values.yaml:699`); no Redis (`RESEARCH.md` decision-E row).
- **/ui passthrough already proven**: gpu ingress is `pathType: Prefix /`
  (`generic-ingress.yaml:32-33,100-101`); hub public Ingress `Prefix /`
  (`proxy-ingress.yaml:56-57`), LAN IngressRoute Host-only (`proxy-ingress-local.yaml:20`);
  D37 live receipt "reachable on both hosts" (runbook `:39`). Nothing new is needed for the path
  itself — only for who may pass.

## 5. Every parked marker (the "/ui-vs-/v1 SSO TODO" trail) — exhaustive

| Where | Cite | What it parks |
|---|---|---|
| Hub live comment | `services/proxy-local/prod/values.yaml:306-307` | "It'd be nice to split this into 2 ingress kinda like we do for sso… allow login redirects on the /ui/ while skipping it for the /v1 + other endpoints." (the original D6-era TODO, on `llama`) |
| Hub commented lines | `:309, :313` | `default-redirect-llama@kubernetescrd` middleware lines, commented — the exact enable-switch shape |
| Hub ai-router entry | `:325-337` (esp. `:327-330`) | "deliberately NO ssoRedirectPath/loginSubDomain… /ui-vs-/v1 split stays the dated TODO on llama and a stage-2 decision (D19-T2)" |
| Hub litellm entry | `:339-352` (`:344-345`) | D37 twin, "deliberately NO ssoRedirectPath/loginSubDomain (API-only host)" |
| DECISIONS D6 | `…/2026-12-cf-179-feat-implement-litellm/DECISIONS.md:18` | "`/ui`-vs-`/v1` SSO TODO stays open-but-moot… management routes cluster-internal" |
| DECISIONS D14 | `:60` | "the new host is API-only — crowdsec + user-allowlist middleware, NO `ssoRedirectPath`/`loginSubDomain`… the UI host/path split decision defers to the Postgres stage-2 card when a UI exists at all" |
| DECISIONS D19-T2 | `:65` | stage-2 card scope: Postgres, virtual keys, spend, "admin UI… `/ui` host split" |
| Ticket plan | `…/2026-12-09-feat-implement-litellm.md` | D6-era scope text (same posture) |
| EXPLORE.md §6 | `EXPLORE.md:263-270, 392` | "A LiteLLM admin UI **forces this decision** (the `/ui/` SSO redirect vs un-authenticated `/v1` traffic on one host)"; §11 names `Services: proxy-local` scope as that hub entry |
| RESEARCH.md | `:712, :724, :778` | UI needs Postgres (S34/S48); option C rejected on "`/ui` vs `/v1` ingress split (EXPLORE §6 TODO)"; public-host attack-surface note re-cites the TODO |
| Runbook | `.agents/notes/2026-12-10-cf-179-ai-router-transition-contract.md:34, :39, :334-336` | "no SSO per D14"; "`/ui` reachable on both hosts"; T2 = "…virtual keys, spend, `/ui` host split (D14 UI deferral)" |
| TEST_SPEC | `charts/litellm/tests/TEST_SPEC.md:644` | AM-21: hub twin asserts "NO SSO lines — HUB-SSO-ALIAS" |
| **Tests with teeth** | `tests/services/ai-router-trio.sh:185-186` | checker FAILS if `ssoRedirectPath`/`loginSubDomain` appear in the litellm hub block ("API-only alias host… (D37)"); `:187-191` additionally freezes the `llama` hub block **byte-for-byte**; `:423-427` teeth-plant proves an SSO line reddens the suite |

**Hard consequence**: any SSO wiring touching the hub twins **must** land together with an AM-era
update to `charts/litellm/tests/TEST_SPEC.md` + `tests/services/ai-router-trio.sh` (the owner ruling
that made the UI SSO-required supersedes the no-SSO twin assertions — that is a ledger/era move,
coord/plan-owned, not a silent test edit). The llama-block byte-freeze (`:187-191`, AC4) means the
fix must NOT "helpfully" fix llama's own parked TODO in the same change.

## 6. Wiring options the repo's own machinery supports

1. **O1 — Hub P2 redirect + app-native SSO (the boards/grafana/polls pattern)** — add to BOTH hub
   twins: `ssoRedirectPath: "/realms/$.Values.authRealm/protocol/openid-connect/auth?loginStyle=redirect&client_id=litellm&response_type=code&redirect_uri=https://ai-router.$.Values.domain/ui/"`
   + `loginSubDomain: "login"` + `ssoAllowedPaths:` (`/v1`, `/health`, `/metrics`, `/mcp`, …) — and
   **remove the manual `middlewares:` line** (or add `default-redirect-ai-router@kubernetescrd` into
   both lines) or the middleware renders unattached (§2 gotcha). Keycloak needs a new `litellm`
   client with the redirect URI. **Fits today's DB-less box ONLY IF** an unauthenticated `/ui`
   visit produces a 403 the plugin can catch — LiteLLM serves its own login page (200) at `/ui`,
   and P2 elsewhere leans on the 403 trigger (`proxy-middleware.yaml:23-25`) with the allowlist as
   the 403 source. **[needs-research/gap]**: with the allowlist kept, non-allowlisted IPs get
   bounced to Keycloak then 403'd again by the IP wall (login-loop class — cf. the retired
   `2026-09-07-traefik-oidc-login-loop.md`); with the allowlist dropped from `/ui` paths the host
   becomes browser-open. This option is mechanically complete repo-side but semantically weak for
   LiteLLM (no app-side OIDC RP for /ui exists pre-T2).
2. **O2 — Hub P1 forward-auth on `/ui` only (the split-traffic option the TODO itself proposes)** —
   the D6-era TODO (`values.yaml:306-307`) is precisely "2 ingress like sso": a router for `/ui`
   carrying `kube-system-oidc-keycloak@kubernetescrd` (transparent Keycloak wall, `AUTH_TOKEN`
   cookie, zero app changes, works DB-less) while `/v1`+`/mcp` stay crowdsec+allowlist+bearer-key.
   The hub machinery ALREADY renders priority-differentiated routers (`proxy-ingress.yaml` priority
   10 vs `proxy-ingress-sso.yaml` 15 vs IngressRoutes 100/150) but has NO generic per-path
   middleware mechanism except the `ssoAllowedPaths` renderer (which attaches crowdsec-only — the
   OPPOSITE of what /ui needs). Closest repo shape: P1 bare entry = whole-host forward-auth — which
   would 307 the `/v1` API clients too (the argocd/git-documented breaker, §1). So O2 needs either
   (a) a SECOND hub subdomain entry name for a dedicated UI host (new public name + trio + Keycloak
   client — D37 already proved the pair-twin machinery), or (b) a small template addition (new
   path-scoped middleware branch). (a) is the zero-template-change route the repo's trio law and
   host-collision law support.
3. **O3 — LiteLLM-native OIDC (app-level, like open-webui)** — `charts/litellm` grows a
   `bitwardenIds.litellm-sso` LOGIN item (client-id/client-secret), a `secret-litellm-sso.yaml`
   ExternalSecret copying `secrets-open-webui.yaml` (`bitwarden-uri` provider URL + login
   username/password), and the creds reach the pod via env or the ConfigMap's `general_settings`.
   **Blocked pre-T2**: v1.113.0's UI/management auth needs the DB (RESEARCH S48/S34) and the exact
   LiteLLM OIDC config keys at this pin are **[needs-research]**. O3 + O2(b)/O1 combined = the
   ERPNext pattern (edge wall + app-level SSO, `2026-09-14-feat-add-keycloak-sso-to-erp-next.md:13,536-545`
   — including that plan's documented forward-auth-vs-OIDC-callback conflict, the exact hazard).
4. **O4 — both**: hub split (O2a/O2b) as the wall now + O3 when T2 lands. Preserves the
   API-only `/v1` posture (D14 survives for the API surface; only `/ui` gains SSO).

**Scout's read of repo-fit** (not a decision — plan's): O2a (dedicated UI host, P1 forward-auth,
crowdsec-only allowlist question per owner) is the only option fully buildable from existing
machinery with zero upstream-app dependency; O1 is the most-decorated precedent but structurally
mismatched (needs app-side OIDC RP); O3 is the end-state but T2-gated and needs research.

## 7. Gaps / live-unprobed

- **[needs-research]** LiteLLM v1.113.0 native SSO/OIDC surface (exact config keys, DB dependency,
  whether `/ui` can be Keycloak-gated app-side; S34 "oidc/ api_key since v1.109.0" is a pointer, not
  an answer; `require_auth_for_metrics_endpoint` is a dead knob at this pin — runbook `:337-338`).
- **[needs-research]** keycloakopenid plugin cookie-scope/`AUTH_TOKEN` domain behaviour if a future
  card wants cross-subdomain session reuse (nothing in-repo consolidates cookies across hosts).
- **[probe-deferred]** live hub traefik config (which routers currently hold which middleware — the
  read above is repo-state truth; the running hub should match via ArgoCD), Keycloak `SpencersLab`
  realm client inventory (does a `litellm`/`ai-router` client already exist? repo says no [read]),
  `user-allowlist.yaml` live contents (MQTT feed), and the infra keycloakx HTTP details.
  readonly-infra-kubernetes / readonly-proxy-local-kubernetes are available; not probed this pass.
- **[read-gap]** `charts/keycloakx` client provisioning is NOT in Git (no realm/client CRs found —
  clients are Keycloak-DB state), so every new app client = an owner mint step; the `*-sso`
  Bitwarden items are the repo-side half only.
- The `-sso-ingress` Exact-path leg renders the *IdP authorize path* on the *app host*
  (`proxy-ingress-sso.yaml:28-38`) — an oddity consistent across all 12+ existing SSO entries
  (harmless extra router); do not "fix" it in an SSO card.
