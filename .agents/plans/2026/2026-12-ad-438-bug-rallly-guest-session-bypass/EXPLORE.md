# EXPLORE.md — AD-438 (rallly guest session SSO bypass)

Exploration grounding for the plan. One section per scout (pipeline-conventions EXPLORE.md contract); everything here is a read from this worktree (`ad-438-bug-rallly-guest-session-bypass`) or a read-only cluster probe — no fixes, no opinions.

## AD-438 scout

### 0. Handoff files (TASK 0 — landed)

- `/tmp/opencode/rallly-sso-research/RESEARCH.md` → `<ticket>/RESEARCH.md` (24 351 B), `sources.md` → `<ticket>/SOURCES.md` (16 058 B). Copied with `cp`; verified present.
- Ticket folder was absent before this run; it now holds only these two files plus this EXPLORE.md (no plan/STATE/chunks yet — plan session copies templates).

### 1. The polls SSO chain in `services/proxy-local` (the file to edit, and how a path entry becomes a bypass)

**The values entry** — `services/proxy-local/prod/values.yaml:178-190` (`proxy.subdomains.polls`):

```yaml
    polls:
      target: rallly
      ssoRedirectPath: "/realms/$.Values.authRealm/protocol/openid-connect/auth?loginStyle=redirect&client_id=rallly&response_type=code&redirect_uri=https://polls.$.Values.domain/"
      ssoAllowedPaths:
        - '/invite/'
        - '/_next/static/media/'
        - '/_next/static/chunks/'
        - '/favicon.ico'
        - '/apple-touch-icon.png'
        - '/apple-touch-icon-precomposed.png'
        - '/api/trpc/polls.participants.add'
        - '/api/better-auth/sign-in/anonymous'
      loginSubDomain: "login"
```

That list is the ONLY copy of the polls bypass set in the repo (census: grep `ssoAllowedPaths` → only `services/proxy-local/prod/values.yaml:145,154,181` + the two templates below; audiobook-player `:145-150`, pictures `:154-156` are the only other carriers of the key, unrelated subdomains). `custom-values/proxy-local/prod-values.yaml` carries NO polls/subdomains override (grep `polls|rallly|ssoAllowed` over `custom-values/` → only `custom-values/home/prod-values.yaml:89-96,143`, chart UUIDs). `authRealm` resolves to `SpencersLab` (`custom-values/proxy-local/prod-values.yaml:35`).

**Middlewares names** — `services/proxy-local/prod/values.yaml:64-69`: `entrypoint: kube-system-crowdsec@kubernetescrd`, `userAuth: kube-system-oidc-keycloak@kubernetescrd`, `allowList: user-allowlist@file`, `allowListRemote: user-allowlist-remote@file`.

**Four templates consume `proxy.subdomains` (all under `services/proxy-local/prod/templates/proxy/`):**

1. `proxy-ingress.yaml` — the public catch-all `polls-ingress` (one Ingress per subdomain, `path: /`, `pathType: Prefix`, lines 56-57). For hosts WITH `ssoRedirectPath` (lines 28-34) it sets `router.priority: "10"` and middleware annotation = `kube-system-crowdsec@kubernetescrd, default-redirect-polls@kubernetescrd, user-allowlist-remote@file` (entrypoint + redirect plugin + remote allowlist). Hosts without it get crowdsec + `userAuth` (lines 36-40). External-dns target `proxy-remote.<domain>` (line 43).
2. `proxy-ingress-sso.yaml` — renders `polls-sso-ingress` (name line 12, `namespace: default` line 13). Its router annotation is **crowdsec only** (line 16) with `router.priority: "15"` (line 17). Paths: the `ssoRedirectPath` (query-string stripped, realm substituted) as `pathType: Exact` (lines 30-33), then **each `ssoAllowedPaths` entry verbatim as its own `pathType: Prefix` rule** (lines 39-49), all on backend `polls-service:443`.
   **This is the bypass mechanism for external guests:** a request matching a higher-priority router wins outright, so any path in the list is served through crowdsec ONLY — the redirect-plugin/allowlist chain on the priority-10 catch-all never runs. Priority is fixed at 15 vs 10, so specificity is not what decides it.
3. `proxy-ingress-local.yaml` — LAN twins. `polls-local-ingress` IngressRoute (lines 6-43): `Host && (ClientIP(10.0.0.0/16) || ClientIP(192.168.0.0/16))`, priority 100; for SSO hosts the middleware chain is crowdsec + `default-redirect-polls@kubernetescrd` + **`user-allowlist@file`** (lines 36-39). Then per `ssoAllowedPaths` entry an extra route `Host && PathPrefix(`{{ $path }}`) && ClientIP(...)` at priority 150 with crowdsec only (lines 68-80); the SSO callback path gets the same 150 treatment with exact `Path()` (line 59).
4. `proxy-middleware.yaml` — `Middleware redirect-polls` from plugin `traefik-plugin-redirect-on-status` (lines 8-14): `redirectUri` built from `loginSubDomain` (→ `https://login.<domain>/realms/SpencersLab/...` line 16), `redirectCode` default **307** (line 17), trigger status default **"403"** (lines 18-25). So: allowlist (`user-allowlist-remote@file`, IP-based) denies an unknown guest → 403 → plugin rewrites to 307 → Keycloak. Guests can't be in the allowlist (it registers IPs only after a Keycloak login, §5), hence the path-bypass fix.

**Match-syntax semantics to ground:** every `ssoAllowedPaths` entry lands as a string prefix rule, byte-for-byte from the values list (no normalization in the template); trailing-slash and no-trailing-slash entries already coexist in the current list (`/invite/` vs `/favicon.ico`). The list feeds BOTH sides at once — public Ingress `Prefix` paths and LAN `PathPrefix()` matchers — so one edit covers external + LAN. The only `Exact` match is the auto-rendered `ssoRedirectPath`, never a list entry.

**`polls-service`** — `proxy-service.yaml:9-12`: `type: ExternalName`, `externalName: "{{ $config.target | default $name }}.{{ $.Values.domain }}"` → `rallly.spencerslab.com` (host published by the home cluster, §3).

**Live state check (read-only probes, 2026-12-21):** hub = the `proxy-local` cluster (MCP `readonly-proxy-local-kubernetes`, traefik LB 10.0.77.54): `polls-sso-ingress` EXISTS in ns `default` with exactly the eight Prefix paths above + the Exact auth path, ArgoCD-tracked (`argocd.argoproj.io/tracking-id: proxy-local:...`), annotations match the render (crowdsec-only, priority 15). Home cluster (`readonly-home-kubernetes`): NO `polls-sso-ingress`; only `polls-ingress` (host `polls.spencerslab.com`, its traefik LB 10.0.3.78, no external-dns label — LAN-side sibling, §3). Live set == git set: the fix is a pure values edit, no drift to work around.

### 2. `charts/rallly/` — pins and env

- Chart: `charts/rallly/Chart.yaml` — `version: 2026.12.4` (CI ledger, never hand-bump), `appVersion: v4.5.14` (**stale** — the live pin is the image tag below; appVersion is decorative here), dependency `app-template 5.0.1` (bjw-s app-template v5).
- Image: `charts/rallly/values.yaml:19-21` — `repository: lukevella/rallly`, **`tag: 4.18.0`** (YES — v4.18.0 as the card assumes; SMTP-pair note `charts/rallly/templates/secret-rallly.yaml:32-35` confirms 4.18.0 is the running image).
- Plain env: `charts/rallly/values.yaml:22-23` — the container `env:` map carries ONLY `TZ: Etc/UTC`. **`TRUSTED_PROXIES` is set NOWHERE** in the repo (census grep `TRUSTED_PROXIES|NEXT_PUBLIC_CDN_BASE_URL` → zero hits outside the ticket's RESEARCH.md/SOURCES.md; the one other repo hit is Forgejo's unrelated `REVERSE_PROXY_TRUSTED_PROXIES` in an old cf-251 plan). **`NEXT_PUBLIC_CDN_BASE_URL` set nowhere** (so per research [11] `/api/storage/` IS proxied by the app and must be bypassed, not CDN-skipped).
- Secret env: `envFrom secretRef {{ .Release.Name }}` (`values.yaml:24-26`) → `charts/rallly/templates/secret-rallly.yaml` ExternalSecret template: `NEXT_PUBLIC_BASE_URL: https://polls.<domain>` (line 24), SMTP (36-41), OIDC trio from Bitwarden item `rallly-sso` (44-47, keys 101-134). UUIDs: `custom-values/home/prod-values.yaml:89-96` (`rallly`, `rallly-db`, `rallly-sso`, `mcp-pg-home-rallly`).
- **Where an env override goes:** two sanctioned spots — (a) chart default `app-template.containers.main.env` in `charts/rallly/values.yaml:22` (plaintext, not secret — TRUSTED_PROXIES is CIDRs), or (b) per-cluster: top-level `rallly:` block in `custom-values/home/prod-values.yaml` (already the merge point, lines 89-96). Merge mechanism: `charts/base/templates/appset-charts.yaml:36` feeds `(index $.Values "<appName>")` as the app's values into the `home-rallly` Application; lines 64-70 show a `charts:` entry WITHOUT `version:` (home has none, `services/home/prod/values.yaml:46-50`) sources the chart from the services-repo **path `charts/rallly` at `main`** — i.e. editing `charts/rallly/values.yaml` IS the deploy path. Lines 114-123 give valuesObject merge precedence (per-app customValues > service customValues > base). Reload: `reloader.stakater.com/auto: "true"` annotation (`charts/rallly/values.yaml:15-16`) restarts the pod on env/secret change.
- Home routing shape (for completeness): `services/home/prod/values.yaml:244-247` (`ingress.polls: serviceName rallly / service home-rallly / port 3000`, under top-level `ingress:` at line 124) rendered by `services/home/prod/templates/generic-ingress.yaml` — first Ingress host `<subDomain>.<domain>` no external-dns (lines 27-52), `serviceName` twin block publishes `rallly.<domain>` WITH the external-dns label (lines 54-75); middlewares only if set per-config (lines 31-33, 63-65) — **polls sets none → the home cluster is auth-free local routing, no SSO mirror**.

### 3. Mirror / twin census (rider: "home `polls-sso-ingress` mirror, proxy-remote edge twin")

- **Files carrying `ssoAllowedPaths`: exactly one** — `services/proxy-local/prod/values.yaml` (:181-189). Nothing in `custom-values/`, `charts/`, `services/home`, `tests/` copies it (grep census above + §1).
- **proxy-remote edge twin:** `services/proxy-remote/prod/values.yaml:47-48` carries `polls: enabled: true` ONLY — no paths, no middlewares override. Its entrypoint default is edge-only: `kube-system-geoblock@kubernetescrd,default-redirect-to-https@kubernetescrd` (line 19) and `proxy-ingress.yaml` there defaults backend paths to `/` (line 40) and middleware per-config-or-default (line 30). The edge therefore applies **no path-level SSO logic** — nothing to mirror; the cf-160 comment there (lines 94-100) records the shape: "geoblock at the edge, SSO + ipAllowList on the proxy-local hop". One rider nuance to carry to planning: geoblock at the edge covers ALL paths of `polls.<domain>` including any new bypass path — repo config shows no polls-specific edge exception to add, but a guest the edge geoblocks never reaches the hub chain.
- **Live home probe:** no `polls-sso-ingress` on home (§1) — mirror question answered NO on both git and live state.
- Related single-instance note: proxy-local's ApplicationSet (`services/proxy-local/prod/templates/appset.yaml:5` `cloud-proxy-appset`, matrix `clusters: {}` × serviceName `proxy-local`, lines 11-23) renders against the cluster's own ArgoCD (base chart wires per-cluster cluster secrets); the live probes show the polls SSO objects only on the hub.

### 4. Existing validation shapes (what `agent-test` can build on)

There is **no existing test touching `ssoAllowedPaths`/`polls` proxy paths** (grep over `tests/` → zero hits). Precedents, all bash suites run from repo root, `export PATH=$HOME/.local/bin:$PATH` first (helm lives in `~/.local/bin` — AGENTS.md; without it helm-guarded legs mass-skip):

- **Grep-legs on the values file:** `tests/services/llama-cutover.sh` — `bash tests/services/llama-cutover.sh [c1..c5]` (lines 26-29); pins `PL_VALS=services/proxy-local/prod/values.yaml` (line 38), `DOMAIN="spencerslab.com"` (line 41); greps middleware strings with `grep -qF` (lines 136-139, 195).
- **Render-based legs on the proxy-local umbrella:** `tests/services/llama-cutover.sh:185` — `helm template proxy-local services/proxy-local/prod --set "domain=spencerslab.com" --set clusterName=proxy-local`, then awk-slices per object (`/name: "llama-ingress"/{f=1} f&&/^---/{exit} f`, line 189) and greps inside (lines 191-198). `tests/ad-252-feat-warpgate-implementation/surface.sh:2726-2728` shows the full-merge variant: `helm template proxy-local services/proxy-local/prod -f custom-values/proxy-local/prod-values.yaml ...`, with a loud skip when subcharts are missing → run `helm dependency update services/proxy-local/prod` first (the `charts/` dir is gitignored; also the require_helm loud-skip helper llama-cutover.sh:60-63). A render leg can assert the rendered `polls-sso-ingress` path set directly.
- **Rallly-chart legs (AD-385 precedent):** `tests/ad-385-bug-rallly-smtp-pair/surface.sh` — `bash tests/ad-385-bug-rallly-smtp-pair/surface.sh [t1..t4]` (lines 33-35); `ensure_deps` = `helm dependency build charts/rallly` when `charts/rallly/charts` absent (lines 69-76), then `helm lint charts/rallly` + `helm template rallly charts/rallly` (lines 81-82), targeted `--show-only templates/secret-rallly.yaml` render assertions (lines 88-90), plus a scoped-diff guard (only sanctioned files may move) and sentinel/OVERRIDE census (lines 9-12). This is the shape to copy for an env-override chunk (render `charts/rallly`, grep `TRUSTED_PROXIES` into the container env).
- Per-chart pytest suites exist as a pattern (`charts/<name>/tests/test_*.py`, run per-directory) but neither rallly nor proxy-local has one — the bash surface suite is this surface's convention.
- `docker build` is absent in agent sessions (no daemon; CI-deferred per AGENTS.md) — irrelevant here: this is a values/chart change, CI rides the pushed branch's Forgejo legs.

### 5. `user-allowlist@file` side — which file, who writes it, and what else the guest bypass must satisfy

- The `@file` middlewares live in ONE file: `/data/user-allowlist.yaml` on the hub traefik — file-provider enabled with `--providers.file.directory=/data/`, `providers.file.watch: true` (`charts/traefik/values.yaml:24, 64-66`), data dir = PVC `proxy-allowlist` mounted at `/data` (`:52-55`, `charts/traefik/templates/pvc-proxy-allowlist.yaml`).
- Writers (both write IP-sourceRange lists, no path semantics): (a) the in-pod MQTT sidecar `user-allowlist-mqtt`, image `ghcr.io/ownyourio/traefik-mqtt-allowlist:0.0.12` (`charts/traefik/values.yaml:76-90`), `ALLOWLIST_FILE: /data/user-allowlist.yaml` (`charts/traefik/templates/secret-traefik-mqtt.yaml:22`); (b) the Keycloak login-event listener in `src/java/keycloak-to-traefik/` — seeds and updates the same file with `user-allowlist` + `user-allowlist-remote` ipAllowList entries (`...LoginEventListenerProvider.java:40, 71-90, 142-206`). Entries appear only AFTER a user authenticates at Keycloak — an anonymous guest is unregistrable, which is why guests need the `ssoAllowedPaths` router bypass, NOT an allowlist addition.
- **Must bypass paths be added anywhere else in the chain?** Per this repo's config: no. `user-allowlist@file`/`user-allowlist-remote@file` are consumed ONLY by the SSO-chain routers (`proxy-ingress.yaml:30-34`; `proxy-ingress-local.yaml:36-39`); the bypass routers render with crowdsec only. Crowdsec (`kube-system-crowdsec`, `charts/traefik/templates/middleware-crowdsec.yaml:4-6`) and the edge geoblock (`kube-system-geoblock`, `charts/traefik-zerotrust/templates/middleware-geoblock.yaml:5`) stay in front of guest paths by design — no repo config says otherwise; whether the live crowdsec/globelists ever condemn guest IPs is a runtime fact, not a repo fact.
- IP-fidelity rider (for TRUSTED_PROXIES sizing): hub traefik already trusts cluster CIDR `10.42.0.0/16` for `proxyProtocol` and `forwardedHeaders` on web/websecure (`charts/traefik/values.yaml:123-143`), and the service is `LoadBalancer` with `externalTrafficPolicy: Local` (`:118-121`) — so the hub sees and forwards the real guest IP; the app-side hop set for `TRUSTED_PROXIES` (x-real-ip / x-forwarded-for parsing) is the research's [10] question, the repo evidence above is what the app sits behind.

### Gotchas worth carrying to planning

- `proxy-ingress-local.yaml:2-5` comment class (nil subdomain keys) doesn't apply to `polls` but note helm-v4 nil-key behavior if entries are ever value-less.
- The plugin `traefik-plugin-redirect-on-status` is `v1.0.1` and `AbortOnPluginFailure` makes traefik crashloop if plugin re-download fails after reboot (`charts/traefik/values.yaml:29-37, 108-110`) — a redeploy hazard context only, not part of this fix.
- `Chart.yaml appVersion: v4.5.14` is stale vs `tag: 4.18.0` — ignore appVersion; the tag at `charts/rallly/values.yaml:21` is the pin (chart `version:` bumps are CI-owned per the never-hand-bump rule).
- A new bypass entry takes effect via ArgoCD sync of the `proxy-local` app on the hub ONLY (values are in-tree; no custom-values leg involved); any TRUSTED_PROXIES env change rides the `home-rallly` app (chart edit lands on main → home re-renders from path source, reloader restarts the pod).
