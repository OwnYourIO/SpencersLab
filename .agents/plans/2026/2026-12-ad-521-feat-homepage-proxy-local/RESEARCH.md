# RESEARCH — AD-521: Homepage on proxy-local (generic)

## Round 2 — Traefik, Keycloak/OIDC and certificates

Scope: the four questions the plan needs answered before it can choose an
ingress shape, an auth chain, and a Keycloak client. Repo facts are cited
`path:line` in this checkout (`ad-521-feat-homepage-proxy-local`); upstream
facts are cited `[S#]` against the Sources list at the end of this section.
EXPLORE.md §1–§5 is taken as given where this section says "confirmed";
where the mechanism behind an EXPLORE finding is missing, it is supplied
here.

### TL;DR

- Classless Ingresses in this repo work through the Traefik Helm chart's
  default `IngressClass` (`isDefaultClass` upstream default, inherited —
  verify at render), reinforced by Traefik's own classless fallback. A
  Homepage entry needs no `ingressClassName` to work, but adding one is
  the safer, explicit form.
- The pinned `keycloakopenid` **v0.1.40 has no group/role checking at
  all** — confirmed from the tag's `Config` struct and `verifyToken`,
  not just from a repo grep. The hub `userAuth` chain can authenticate,
  never authorize. An admin/user split cannot be expressed in the
  Traefik layer as shipped.
- A Homepage OIDC client is a manual, owner-run Keycloak leg (the repo
  has no Keycloak-as-code except one service-account-client script).
  Hub `userAuth` + app OIDC is acceptable (one shared Keycloak SSO
  session), but the repo's `ssoRedirectPath` shape is the single-flow
  alternative — it only works if Homepage answers 403 when
  unauthenticated, which is unconfirmed.
- Certificates and DNS for `home.<domain>` need **no work at all**:
  proxy-local's wildcard covers the hub side, and proxy-remote's
  per-host `<name>-cert` is minted automatically by cert-manager's
  ingress-shim. Adding the proxy-remote entry publishes the host
  immediately — its `enabled` flag is ignored.

### 1. Traefik `kubernetesIngress`: classless Ingresses, default class, Ingress vs IngressRoute

**The repo's classless reliance is real and total.** No
`ingressClassName`/`className` appears in any of the 9
`services/*/prod/templates/generic-ingress.yaml` copies, in
`services/proxy-local/prod/templates/proxy/proxy-ingress.yaml`, in
`services/proxy-remote/prod/templates/proxy-ingress.yaml`, or in any
inline app-template `ingress:` block (EXPLORE.md §2, §4). The single
exception in live code is
`charts/blackbox-exporter/templates/ingress.yaml:24`
(`ingressClassName: traefik`). Both Traefik deployments enable an
`IngressClass` named `traefik` and nothing else:
`charts/traefik/values.yaml:48-50` and
`charts/traefik-zerotrust/values.yaml:23-25` set only
`ingressClass.enabled: true` and `name: "traefik"`.

**Why that works, in two layers:**

1. **Admission default-class stamping.** Upstream, the Traefik Helm
   chart's `ingressClass` block defaults to
   `enabled: true, isDefaultClass: true` [S2], and its
   `templates/ingressclass.yaml` renders
   `ingressclass.kubernetes.io/is-default-class` from that value [S2].
   The repo omits `isDefaultClass`, so it inherits the upstream
   default — *provided chart 42.4.3 (`charts/traefik/Chart.yaml:6-8`)
   retains it*. Kubernetes' `DefaultIngressClass` admission plugin
   then writes the single default class into any new `Ingress` that
   omits `ingressClassName`, before the object is stored [S1]. So by
   the time Traefik sees the object, most classless Ingresses already
   carry `ingressClassName: traefik`.
2. **Traefik's own fallback.** The provider's `ingressClass` option
   is unset in both repo deployments (only `allowEmptyServices` /
   `allowExternalNameServices` are set,
   `charts/traefik/values.yaml:61-63`). With the option empty,
   Traefik processes Ingresses missing the legacy
   `kubernetes.io/ingress.class` annotation, with an empty value, or
   with the value `traefik` [S3]; its `shouldProcessIngress` checks
   an explicit `ingressClassName` against the cluster's
   Traefik-controller `IngressClass` list and otherwise falls back
   to the annotation test [S3]. A classless Ingress therefore
   survives even if admission stamping did not happen (pre-existing
   objects, a second default class, admission disabled).

**Contradiction, weighed:** the Kubernetes docs still state that with
more than one default `IngressClass`, classless Ingresses are
rejected [S1]; newer admission behaviour instead picks the most
recently created default. This does not matter here — the repo runs
exactly one `IngressClass` per cluster, and layer 2 above covers the
residual cases anyway. The plan should not hinge on the docs' rejection
behaviour.

**Ingress vs IngressRoute precedence is numeric priority first,
provider precedence only on a tie.** Default router priority is the
length of the match rule [S5]; an `Ingress` rule always includes
`PathPrefix("/")`, making it longer than the equivalent `Host(...)`-only
`IngressRoute` rule. Only when two routers from different providers
share the *same* numeric priority does `providers.precedence` apply,
and the default order is `kubernetescrd` (2) ahead of `kubernetes`
(3) [S4] — the repo sets no `precedence`. The repo already encodes
this: `proxy-ingress-local.yaml:22-26` pins LAN `IngressRoute`s at
priority 100 (and the SSO variant at 150) because priority 50 lost to
long-named Ingress rules; the public `proxy-ingress.yaml` uses
priority `"10"` for the `ssoRedirectPath` shape and
`proxy-ingress-sso.yaml:17` uses `"15"` for the callback `Ingress`.
A new Homepage `Ingress` + `IngressRoute` pair must keep that scheme;
adding a second router for the same host without an explicit
priority silently loses to the longer `Ingress` rule.

**Implication:** a `proxy.subdomains.home` entry in the existing
shapes needs no class work. Adding `ingressClassName: traefik`
explicitly is still preferable for any *new* hand-written Ingress
(it removes reliance on admission state), but it is not a prerequisite.
One verification is owed before the plan asserts the default-class
mechanism: render `charts/traefik` (with dependencies) and confirm
the `IngressClass` carries `is-default-class: "true"` — the repo
values omit the key, so this is an upstream-default inheritance, not
a repo fact.

### 2. `keycloakopenid` v0.1.40: config surface, cookie scope, secrets, and the admin/user question

The pin is `github.com/jmcarbo/keycloakopenid` v0.1.40
(`charts/traefik/values.yaml:102-104`). Everything below is read from
that tag's source, not from the plugin-catalog summary (which
describes a different fork's lineage) [S6].

**Complete config surface.** `config_parser.go` at v0.1.40 defines
exactly: `KeycloakURL`, `ClientID`, `ClientSecret`, `KeycloakRealm`,
`Scope` (default `openid`), `TokenCookieName` (default `AUTH_TOKEN`),
`UseAuthHeader` (default `false`), `UserClaimName` (default
`preferred_username`), `UserHeaderName` (default `X-Forwarded-User`),
`IgnorePathPrefixes` — plus `*File` and `*Env` variants of each
credential/URL field [S6]. There is **no group, role, audience, or
claim-allowlist field of any kind**. `verifyToken` only calls the
realm's introspection endpoint with basic auth and returns whether
`active` is true [S6]; the only claim the plugin ever reads is the
single configured `UserClaimName`, base64-decoded from the JWT
payload and forwarded as a header (`X-Forwarded-User` by default) [S6].
EXPLORE.md §3's "no group/role claim checking" is therefore
**confirmed at source level**, and a separate fork that adds roles
support (`Julrouxxx/keycloakopenid`) is not the pinned module and
would be a plugin swap, not a config change.

**Cookie scope.** On a successful code exchange the plugin sets two
cookies, both `Secure`, `HttpOnly`, `Path: "/"`, `SameSite=Lax`, and
**neither carries a `Domain` attribute** [S6]: `Authorization:
Bearer <token>` and the plain-token `<TokenCookieName>` (the repo
sets `AUTH_TOKEN`, `charts/traefik/templates/middleware-oidc-keycloak.yaml:15`).
Host-only cookies mean the hub session is **per-host**: signing in at
`home.<domain>` does not authenticate `player.<domain>` and vice
versa; each host re-runs the flow, though the second run is silent
inside a live Keycloak SSO session (§3). The code comment claiming
`SameSite=Lax` allows "sibling domains" is misleading without a
`Domain` attribute — do not rely on cross-host cookie sharing.

**`UseAuthHeader`.** When `true`, the plugin also sets
`Authorization: Bearer <token>` on the forwarded request (both on the
cookie path and after an exchange) [S6]. The repo sets
`"false"` (`middleware-oidc-keycloak.yaml:16`), so backends see no
bearer header — only the forwarded user header. `Scope` in the repo
is `openid` only, so the token carries no `email`/`profile` claims
unless the Keycloak client adds them via scopes.

**Secret handling.** `ClientIDFile`/`ClientSecretFile` are read
**once, at plugin construction** (`readSecretFiles` in `New()`,
trimmed of whitespace/newlines) [S6] — rotation therefore needs a
Traefik restart/reload, not just a secret update. Plain
`ClientID`/`ClientSecret` and `*Env` variants exist in the plugin but
the repo uses neither: it mounts the ExternalSecret `traefik-sso`
(`username` → `client-id`, `password` → `client-secret`, from the
Bitwarden login item behind
`bitwardenIds.traefik-sso-secret`,
`charts/traefik/templates/secret-traefik-sso.yaml`) at
`/run/secrets/oidc` (`charts/traefik/values.yaml:207-209`), which the
Middleware reads via `ClientIDFile`/`ClientSecretFile`
(`middleware-oidc-keycloak.yaml:10-11`). The secret never appears in
the Middleware CR.

**Can the Traefik layer distinguish admin from user? No — not with
this plugin.** The gate is "any active token for this client". A
second `Middleware` with a second Keycloak client still only checks
`active`; Keycloak clients by themselves do not restrict usage to a
group or role — authorization lives in the token's claims
(`realm_access.roles` / `resource_access.<client>.roles` by default
via the `roles` client scope [S8]; a `groups` claim only via a
Group Membership protocol mapper, `full.path` defaulting to `true`
[S9]), and this plugin reads none of them. A supported admin/user
split therefore needs a claim-checking consumer downstream of
Traefik — the app itself, a different OIDC plugin, or IP allowlisting
(`allowListRemote`, already used on the `ssoRedirectPath` chain) —
or a plugin replacement. Do not plan a Traefik-layer role check on
v0.1.40; it does not exist.

### 3. Keycloak/OIDC for a Homepage client; hub + app double-auth; admin vs user dashboards

**Creating the client (manual, owner-run).** The repo manages no
Keycloak realm as code: `charts/keycloakx` ships the product only,
and the one provisioning precedent,
`scripts/warpgate-keycloak/create-mcp-clients.sh`, is an operator-run
`kcadm` script (get-then-create-or-update, `--i-am-the-operator`
gate, admin password piped through the Keycloak pod's stdin) that
creates *service-account* confidential clients with
`standardFlowEnabled=false` and no redirect URIs [repo:
`scripts/warpgate-keycloak/README.md:10-14, 24-35`]. Every browser
client in the repo (`traefik`, `grafana`, `wekan`, `actualbudget`,
`audiobookshelf`, …) is created manually — the only evidence is the
`client_id=` values in `ssoRedirectPath` entries
(`services/proxy-local/prod/values.yaml:143-224`).

A Homepage client, per the app's own docs [S11], is:

- Type: OpenID Connect; **client authentication ON** (confidential,
  secret at the token endpoint [S7]); **standard flow ON**, direct
  access grants and implicit flow OFF; PKCE `S256` (the app's
  NextAuth provider uses `pkce`/`state`/`nonce` checks [S11]).
- **Valid redirect URI (exact, case-sensitive):**
  `https://home.<domain>/api/auth/callback/homepage-oidc` [S11];
  `HOMEPAGE_OIDC_ISSUER=https://login.<domain>/realms/SpencersLab`,
  scopes default `openid email profile`, plus
  `HOMEPAGE_AUTH_ENABLED=true`, `HOMEPAGE_AUTH_SECRET` (≥32 chars),
  `HOMEPAGE_EXTERNAL_URL=https://home.<domain>`.
- Secret handled like `traefik-sso`: a Bitwarden login item
  (`homepage-sso` per the `<service>-sso` naming in
  `skills/cicd-helm-chart-creation/SKILL.md`), surfaced as an
  ExternalSecret into the pod's env. Creating the client itself is
  an owner leg, or a new `kcadm` script modelled on the warpgate
  one — note that script's shape (service-account, no redirect URIs)
  does not transfer directly; a browser client needs
  `redirectUris`, `standardFlowEnabled=true`, PKCE, and a
  `groups`/role scope decision.

**Hub `userAuth` + app OIDC double-auth: acceptable, not free.**
Keycloak maintains one SSO user session per realm with one client
session per client [S10]; a second client's authorization request
inside a live SSO session skips the login page. So a request to
`home.<domain>` would run the hub flow (cookie `Authorization` +
`AUTH_TOKEN`, host-only) and then Homepage's own NextAuth flow
(separate client, separate session cookie). The user sees at most
one credential entry, but the system pays two code exchanges, two
cookies with independent expiry, and logout does not propagate
between them. The repo's alternative shape, `ssoRedirectPath`,
bypasses `userAuth` entirely: the public Ingress (priority `"10"`)
runs crowdsec + `default-redirect-<name>` + `allowListRemote`, the
`redirect-on-status` Middleware 307s on the app's 403 to
`login.<domain>/realms/<authRealm>/...auth?client_id=<app>&redirect_uri=<app callback>`
(`proxy-middleware.yaml:14-25`), and the callback `Ingress` (priority
`"15"`, `Exact` path, `proxy-ingress-sso.yaml:15-38`) hands the code
back to the app — one OIDC flow, app-owned. That shape is used for
grafana, wekan, actualbudget and audiobookshelf today. **It only
works if Homepage returns 403 when unauthenticated**; if it instead
redirects to its own `/auth/signin`, the 403-bounce never fires and
the plan must use the hub+app double-auth (or a plain `middlewares`
chain with the app doing its own sign-in). This is the single most
important unconfirmed fact for the plan.

**User vs admin dashboards.** Homepage grants access to *any*
identity its OIDC provider authorizes for the client and "does not
apply additional claim-based authorization" [S11]; per-user /
per-group dashboards are an explicitly unimplemented feature
(upstream discussions #3008, #6586). So the split must be
structural, not claim-based in the app:

- **Separate hosts / separate Homepage instances**, one per
  audience, each with its own Keycloak client and its own
  `HOMEPAGE_OIDC_*` configuration; the audience boundary is then
  the Keycloak client's scope/role configuration plus, for the
  admin host, the IP allowlist already present on the
  `ssoRedirectPath` chain.
- **Separate clients on one instance** is organisational only: a
  client alone does not gate by group, so this needs a
  claim-checking consumer (which neither the plugin nor Homepage
  is) to be enforceable.
- Realm roles / groups remain the right *vocabulary* for the
  boundary (default `realm_access.roles` / `resource_access`
  [S8]; `groups` via a Group Membership mapper [S9] — the repo
  already consumes such claims downstream in LiteLLM and ToolHive
  Cedar, EXPLORE.md §3), but they must be enforced by something
  that reads the token. The plan should decide the host count
  first; a single-host "admin vs user" requirement is not
  satisfiable as shipped.

### 4. cert-manager / external-dns: wildcard vs per-host, and what `home.<domain>` needs

EXPLORE.md §5 is confirmed, and the missing mechanism is now pinned.

**proxy-local (hub): zero cert work.** The hub's custom-values
carry `bitwardenIds.cert-manager-solver-token`, so
`charts/base/templates/cert-manager-issuer.yaml:4-26` renders the
`letsencrypt-prod` ClusterIssuer with a Cloudflare DNS-01 solver,
and `charts/base/templates/cert-manager-wildcard-cert.yaml:1-15`
renders the `wildcard-cert` Certificate for
`*.{{ .Values.domain }}` in the `default` namespace (plus the
`cluster-wildcard-cert` for `*.{{ clusterName }}.{{ domain }}`). A
plain `home.<domain>` entry therefore gets `wildcard-cert` from
`proxy-ingress.yaml:9-16,48-51` and the hardcoded
`proxy-ingress-local.yaml:17` — no Certificate resource, no
custom-values entry. DNS-01 is what makes a wildcard issuable at
all: HTTP-01 cannot issue wildcard certificates [S13].

**proxy-remote (edge): per-host `<name>-cert`, automatic.**
`custom-values/proxy-remote/prod-values.yaml:18-25` deliberately
carries **no** `bitwardenIds`: the base chart then renders the
`letsencrypt-prod` ClusterIssuer in its HTTP-01 fallback branch
(`cert-manager-issuer.yaml:27-47`) but **no wildcard Certificate**
(the wildcard template is gated solely on the solver token). That
is why every proxy-remote Ingress annotates
`cert-manager.io/cluster-issuer: letsencrypt-prod` and uses
`secretName: "{{ $name }}-cert"` unconditionally
(`services/proxy-remote/prod/templates/proxy-ingress.yaml:29,35`)
while its `$secretName` computation (lines 14-21) is dead code.
cert-manager's ingress-shim watches such Ingresses and creates a
`Certificate` named after `tls.secretName`, with `dnsNames` from
`tls.hosts` and the issuer from the annotation [S12]; the HTTP-01
solver then validates through the edge's `web` entrypoint. So a new
`home` entry in `services/proxy-remote/prod/values.yaml` needs
**nothing else**: the shim mints `home-cert` on first ArgoCD sync.
Two flags: (1) the template never checks `enabled` — every map
entry renders an Ingress, so adding the entry publishes the host
immediately (EXPLORE.md correction 3, confirmed);
(2) HTTP-01 requires public port 80 on proxy-remote, which the
existing hosts already prove.

**external-dns: no work, and only on the hub.** The only
external-dns instance in the repo is proxy-local's
`external-dns-external` (Cloudflare, `policy: sync`, sources
`ingress` + `crd`, legacy prefix
`external-dns.alpha.kubernetes.io/`, `--label-filter=external-dns=enabled`,
`services/proxy-local/prod/values.yaml:412-441`). The hub's
`proxy-ingress.yaml:42-46` stamps every non-`clusterBase` entry with
the `external-dns: enabled` label and
`external-dns.alpha.kubernetes.io/target: proxy-remote.<domain>`;
the Ingress source publishes the rule host as a CNAME to that
target, overriding any load-balancer status [S14]. A new
`home` entry therefore gets its public CNAME automatically from
the hub render; the labels on owning-cluster
`generic-ingress.yaml` second Ingresses are inert (no external-dns
runs in those clusters). If Homepage were ever deployed on
proxy-remote itself, DNS would *not* follow — there is no
external-dns there; that is not this ticket's shape.

**Net for the plan:** the only certificate/DNS decision is the
host form — plain `home.<domain>` (wildcard, automatic CNAME) vs a
`clusterBase` host (cluster-wildcard, no external-dns label). The
plain form needs no cert or DNS artefacts in either cluster.

### Contradictions and how to weigh them

- **Default-class rejection vs newest-wins** (§1): docs say classless
  Ingresses are rejected when multiple defaults exist [S1]; newer
  admission picks the newest default. Irrelevant here (one class,
  plus Traefik's own fallback) — do not design around either.
- **Plugin README vs pinned source** (§2): the README in the
  `jmcarbo` repo still shows the old `Gwojda` moduleName install
  snippet (v0.1.35) and describes the behaviour loosely; the v0.1.40
  `Config`/`main.go` source governs, and it refutes any
  group/role support.
- **`SameSite=Lax` comment vs cookie attributes** (§2): the code
  comment implies sibling-domain sharing; with no `Domain`
  attribute the cookies are host-only. Trust the attributes.
- **`enabled: true` on proxy-remote** (§4): the values file looks
  like a gate; the template ignores it. Adding an entry is
  publication, not a staged enable.

### Implications for the plan

1. Ingress shape: reuse the `proxy.subdomains` templates as-is
   (public `Ingress` + LAN `IngressRoute`); keep the existing
   priority scheme (100/150 local, 10/15 SSO). Verify the rendered
   `IngressClass` carries `is-default-class: "true"` before relying
   on classless Ingresses, or set `ingressClassName: traefik`
   explicitly on any new hand-written Ingress.
2. Auth chain: decide `ssoRedirectPath` (single app-OIDC flow)
   vs hub `userAuth` + app OIDC (double-auth) **only after**
   confirming how Homepage answers when unauthenticated (403 vs
   sign-in redirect). Do not promise Traefik-layer role checks —
   v0.1.40 has none.
3. Admin/user: decide host count (one host = no admin split
   possible; two hosts = boundary is client scope/roles + IP
   allowlist, enforced downstream, never by the plugin or by
   Homepage). Budget a manual Keycloak client leg (or a new
   `kcadm` script) as an owner step; no GitOps path exists.
4. Certificates/DNS: plain `home.<domain>` needs no cert or DNS
   artefacts — hub wildcard + shim-minted `home-cert` on the edge
   + hub external-dns CNAME. Adding the proxy-remote entry
   publishes immediately; sequence it deliberately.

### Open questions

1. Does `helm template` of `charts/traefik` (chart 42.4.3) render
   `IngressClass traefik` with `is-default-class: "true"` when the
   repo values omit `isDefaultClass`? (Render check, not a live read.)
2. Live Keycloak client `traefik`: does its valid-redirect-URI
   set allow arbitrary hosts? The plugin uses the request's own
   URL as `redirect_uri`, so a new host breaks hub auth unless the
   client allows it (e.g. a trailing-wildcard entry). Unverified.
3. Homepage unauthenticated behaviour: 403, or redirect to
   `/auth/signin`? Decides `ssoRedirectPath` vs double-auth.
4. Does anything in the plan want the plugin's forwarded
   `X-Forwarded-User` header (default `preferred_username`) or
   `UseAuthHeader`? Repo sets neither explicitly; Homepage does
   not consume the header as far as Round 1 established.
5. Admin vs user: one host or two, and who enforces the boundary
   if two? (Keycloak client scope/roles + allowlist, vs a
   claim-checking consumer that does not exist yet.)
6. Keycloak client creation: owner manual leg, or a new
   `kcadm` script (the warpgate script's service-account shape
   does not cover a browser client)?

### Sources

- [S1] Kubernetes — Ingress, Default IngressClass:
  https://kubernetes.io/docs/concepts/services-networking/ingress/#default-ingress-class
- [S2] Traefik Helm chart — `ingressClass` values default and
  `templates/ingressclass.yaml`:
  https://github.com/traefik/traefik-helm-chart/blob/master/traefik/values.yaml
  and
  https://github.com/traefik/traefik-helm-chart/blob/master/traefik/templates/ingressclass.yaml
- [S3] Traefik — Kubernetes Ingress provider (`ingressClass`
  option) and `shouldProcessIngress` source:
  https://doc.traefik.io/traefik/v3.4/providers/kubernetes-ingress/
  and
  https://github.com/traefik/traefik/blob/master/pkg/provider/kubernetes/ingress/kubernetes.go
- [S4] Traefik — Providers precedence:
  https://doc.traefik.io/traefik/reference/install-configuration/providers/overview
- [S5] Traefik — IngressRoute priority (default = rule length):
  https://doc.traefik.io/traefik/v3.8/reference/routing-configuration/kubernetes/crd/http/ingressroute
- [S6] `jmcarbo/keycloakopenid` at tag `v0.1.40` — `config_parser.go`,
  `main.go`, `.traefik.yml`, `README.md`:
  https://raw.githubusercontent.com/jmcarbo/keycloakopenid/v0.1.40/config_parser.go
  (and the same paths for `main.go`, `.traefik.yml`, `README.md`)
- [S7] Keycloak — OIDC client basic settings (confidential /
  standard flow / PKCE / redirect URIs):
  https://github.com/keycloak/keycloak/blob/main/docs/documentation/server_admin/topics/clients/oidc/con-basic-settings.adoc
- [S8] Keycloak — OIDC token role mappings (`realm_access` /
  `resource_access`):
  https://github.com/keycloak/keycloak/blob/main/docs/documentation/server_admin/topics/clients/oidc/con-token-role-mappings.adoc
- [S9] Keycloak — Protocol mappers, Group Membership:
  https://www.keycloak.org/admin-api/protocol-mappers
- [S10] Keycloak — Session timeouts (SSO user session, per-client
  sessions):
  https://github.com/keycloak/keycloak/blob/main/docs/documentation/server_admin/topics/sessions/timeouts.adoc
- [S11] Homepage — installation/authentication (OIDC env vars,
  callback URI, "no additional claim-based authorization") and
  NextAuth provider source:
  https://gethomepage.dev/installation/index.html
  and
  https://github.com/gethomepage/homepage/blob/dev/src/pages/api/auth/%5B...nextauth%5D.js
- [S12] cert-manager — Annotated Ingress (ingress-shim creates a
  `Certificate` from `tls.secretName` + `tls.hosts`):
  https://cert-manager.io/docs/usage/ingress/
- [S13] cert-manager HTTP-01 / Let's Encrypt challenge types
  (HTTP-01 cannot issue wildcards; DNS-01 can):
  https://cert-manager.io/docs/configuration/acme/http01
  and
  https://letsencrypt.org/docs/challenge-types
- [S14] external-dns — Ingress source and `target` annotation
  (hostname → CNAME to the annotated target):
  https://kubernetes-sigs.github.io/external-dns/latest/docs/sources/ingress
  and
  https://kubernetes-sigs.github.io/external-dns/latest/docs/annotations/annotations

## Round 1 — Homepage upstream

Scope: the five questions the plan needs answered before it can choose an
install path, an RBAC shape, an annotation emitter, or an auth posture.
Repo facts are cited `path:line` in this checkout
(`ad-521-feat-homepage-proxy-local`); upstream facts are cited `[R1-S#]`
against the Round-1 Sources list at the end of this section (numbered
separately from Round 2's `[S#]`). EXPLORE.md is taken as given where
this section says "confirmed"; where a mechanism behind an EXPLORE
finding was missing, it is supplied here from upstream source.

### TL;DR

- There is **no official Homepage Helm chart** (Dec 2026): the
  `gethomepage` GitHub org has exactly two repos, neither a chart, and
  the current docs mention an "unofficial Helm chart" without linking
  or documenting it. The only current third-party chart found is
  M0NsTeRRR's (OCI, chart `5.13.0`, `appVersion: v2.11.0`), maintained
  as a personal-use chart that its author may remove. The image is
  `ghcr.io/gethomepage/homepage`, latest release **v2.11.0**
  (2026-12-22), port **3000**, config is **multiple YAML files under
  `/app/config`**, not one `config.yaml`.
- Kubernetes discovery reads **only Ingress, Traefik IngressRoute and
  Gateway-API HttpRoute, cluster-wide, via `gethomepage.dev/*`
  annotations**. It never watches Services or ConfigMaps. A
  namespaced `Role` cannot do it; a read-only `ClusterRole` is
  required, and discovery is **single-cluster only** — a Homepage on
  proxy-local cannot see Ingresses in gpu/grow/home.
- All **10 existing emitter keys are current** and read by upstream
  code, but the emitter is missing `href`, `app`, `siteMonitor`,
  `ping`, `statusStyle`, `external` and the generic `widget.*`
  passthrough. `keywords` is **not** a discovery key. Ingress
  annotations alone suffice for a link; pod stats need extra RBAC.
- Homepage **does** support auth since v2.0 (password or OIDC), off by
  default, and grants **any** identity the IdP authorizes for the
  client — no claim-based authorization. Unauthenticated pages
  redirect to `/auth/signin`, APIs return `401` — never `403`, so
  Round 2's `ssoRedirectPath` 403-bounce cannot fire for Homepage.
- Deployment shape: a local **bjw-s app-template wrapper chart**
  (`charts/homepage`) fits this repo's secrets/PVC/RBAC needs best;
  the M0 chart is usable but ships `emptyDir` config, no persistence,
  and only `extraEnv`/`extraEnvFrom` for secrets. An inline
  proxy-local alias is possible but has no RBAC precedent in the
  umbrella.

### 1. Homepage upstream current state (Dec 2026)

**No official chart exists.** The `gethomepage` org contains only
`gethomepage/homepage` and `gethomepage/.github` [R1-S19]. The
current Kubernetes-installation doc opens with "If you don't want to
use the unofficial Helm chart, you can also create your own Kubernetes
manifest(s)…" but gives no chart repo, version or install command —
only the hand-written manifests [R1-S2]. `bjw-s-labs/helm-charts`
likewise has no `homepage` chart (tree search, no match). So "official
Helm chart (repo/version/install)" has no answer to pin: the plan must
either adopt a third-party chart or build a local one.

**The one current unofficial chart is M0NsTeRRR's.** `Chart.yaml`
declares `name: homepage`, `version: 5.13.0`, `appVersion: "v2.11.0"`,
maintainer Ludovic Ortega [R1-S18]. Install is OCI:
`helm install homepage oci://ghcr.io/m0nsterrr/helm-charts/homepage`
(cosign-verifiable) [R1-S18]. Its repo README warns: "I maintain only
the charts I actively use. Charts that are no longer in use will be
removed" — a real abandonment risk for a GitOps dependency. Older
ArtifactHub snapshots (e.g. `1.1.2`, `appVersion: v0.10.6`) are stale;
do not cite them as current. What it assumes/supplies is covered in
§5 below.

**Image.** `ghcr.io/gethomepage/homepage` [R1-S3]. The latest GitHub
release is **v2.11.0**, published 2026-12-22 [R1-S7]. The GHCR tag
list (paginated, read live) contains the semver series
(`v2.11.0`, `v2.11`, `v2.10.0`, …) plus the rolling tags `latest`,
`main`, `dev`, `nightly` and many `feature-*` tags [R1-S8]. The
`v2.11.0` and `latest` manifests resolve to the same multi-arch
(amd64 + arm64) OCI index,
`sha256:4a82cc6e2cd63d709039a9ea8827274751a1bb04575ef354b8f7295c1d5403b3`
[R1-S8]. Pin a concrete semver tag (`v2.11.0`) with the repo's
docker-datasource annotation,
`# renovate: datasource=docker depName=ghcr.io/gethomepage/homepage`,
placed above the image block — the repo idiom used by
`charts/litellm/values.yaml:954` and
`charts/llama-swap/values.yaml:373`. Upstream docs/examples use
`:latest` + `imagePullPolicy: Always` [R1-S2]; do not copy that —
the repo pinning rule exists precisely because the docker datasource
needs a concrete current version to compare against
(`skills/cicd-helm-chart-creation/SKILL.md`, "Image tag pinning").

**Default port: 3000.** The image sets `ENV PORT=3000`, `EXPOSE
$PORT` and a healthcheck against `/api/healthcheck` [R1-S9]; the
upstream manifests use Service `port: 3000` / `containerPort: 3000`
with a liveness probe on `/api/healthcheck` [R1-S2]. Note the M0
chart's `service.port` defaults to `80` (its own Service), while the
container still listens on 3000 [R1-S18] — the plan's `proxy.subdomains`
entry must use the Service port the chosen chart actually renders,
not assume 3000 through the proxy.

**Config model: multi-file YAML, not `config.yaml`.** Configuration
lives as separate files under `/app/config` (`CONF_DIR`, default
`<cwd>/config`; the image `WORKDIR` is `/app` [R1-S9,R1-S15]):
`settings.yaml`, `services.yaml`, `bookmarks.yaml`, `widgets.yaml`,
`kubernetes.yaml`, `docker.yaml`, `custom.css`, `custom.js`, plus any
extra feature files (e.g. `proxmox.yaml`) [R1-S2,R1-S4]. Each file
is read individually and, if missing, copied from a skeleton —
`checkAndCopyConfig` exits the process with code 1 if the config
directory is not writable [R1-S15]. `HOMEPAGE_CONFIG_DIR` overrides
the directory. Values support `HOMEPAGE_VAR_*` / `HOMEPAGE_FILE_*`
environment substitution [R1-S15]. Static `services.yaml` entries
and Kubernetes discovery are **complementary, not alternatives**:
`servicesResponse()` merges Docker-discovered, Kubernetes-discovered
and `services.yaml` services, with discovered services displayed
above configured ones and no rigid ordering [R1-S14]. The
`config.yaml` premise in the brief is wrong; there is no single
config file to mount.

### 2. Kubernetes discovery: resources, scope, RBAC, other clusters

**Watched resources — exactly three kinds, nothing else.**
`servicesFromKubernetes()` runs three listers in parallel [R1-S14]:

- **Ingress** — `NetworkingV1Api.listIngressForAllNamespaces()`
  (all namespaces) [R1-S10].
- **Traefik IngressRoute** — `CustomObjectsApi.listClusterCustomObject`
  for `traefik.io/v1alpha1` *and* `traefik.containo.us/v1alpha1`
  `ingressroutes`, pre-filtered to objects carrying
  `gethomepage.dev/href` [R1-S11].
- **Gateway-API HttpRoute** — `listClusterCustomObject` for
  `gateway.networking.k8s.io/v1` `httproutes` [R1-S12].

No `Service`, `Pod`, `ConfigMap` or `Secret` watch exists in the
discovery path. ConfigMaps appear only as the *delivery mechanism*
for config files (upstream example mounts a `homepage` ConfigMap;
extra feature files must be mounted the same way [R1-S2,R1-S4]) —
they are an input, not a discovery source. Pods/nodes are read only
by the separate status/stats widget APIs (§2, RBAC below), never to
discover services.

**Scope and gating.** Discovery is cluster-wide by construction
(`ForAllNamespaces` / `listClusterCustomObject`), in the one cluster
the pod's ServiceAccount can reach. `kubernetes.yaml` must set
`mode: cluster` (in-cluster SA) or `mode: default` (kubeconfig);
`ingress: true` is the default, `traefik: true` and `gateway: true`
are opt-in — resources of a disabled kind are ignored even with RBAC
[R1-S4,R1-S15]. `getKubeConfig()` builds a single `KubeConfig`
[R1-S15]; there is no multi-cluster configuration anywhere in the
code. **Confirmed: Homepage cannot see other clusters.** Ingresses
in gpu/grow/home are invisible to an instance on proxy-local, so
the generic rollout either needs one Homepage instance per cluster
(or a `services.yaml`/`href` entry per foreign service), not one
proxy-local instance fed by annotations everywhere.

**Ingress annotations alone suffice for a service entry.**
`isDiscoverable()` requires `gethomepage.dev/enabled` to be exactly
`"true"` and the instance to match (`instance` equal, or an
`instance.<name>` key present) [R1-S13]. For Ingress, `href` is
derived from `spec.rules[0]` (host + first path, `https` iff `tls`
present), `app` defaults to the resource name, `namespace` from the
resource, `group` defaults to `"Kubernetes"`, `weight` to `"0"`
[R1-S13]. No `namespace`/`app` annotation is needed for Ingress.
Traefik IngressRoute is the exception: without `gethomepage.dev/href`
the object is filtered out before discovery, and `href` is required
in its docs example [R1-S11,R1-S4]. HttpRoute needs `spec.hostnames`
and a resolvable Gateway parentRef for the scheme [R1-S13].

**RBAC required: a `ClusterRole`, read-only, no `watch`.** The
upstream `ClusterRole` grants `get`/`list` only [R1-S2]:

| apiGroup | resources | verbs |
|---|---|---|
| `""` | `namespaces`, `pods`, `nodes` | `get`, `list` |
| `extensions`, `networking.k8s.io` | `ingresses` | `get`, `list` |
| `traefik.io` | `ingressroutes` | `get`, `list` |
| `gateway.networking.k8s.io` | `httproutes`, `gateways` | `get`, `list` |
| `metrics.k8s.io` | `nodes`, `pods` | `get`, `list` |

A namespaced `Role`/`RoleBinding` cannot satisfy all-namespaces or
cluster-scoped lists, so a `ClusterRole` + `ClusterRoleBinding` to
the pod's ServiceAccount is mandatory (the pod must mount its token:
upstream sets `automountServiceAccountToken: true` [R1-S2]). Two
gaps in that upstream role, both found in source: `checkCRD()` reads
`apiextensions.k8s.io` `customresourcedefinitions/status` (`get`) to
probe the Traefik CRDs and logs a 403 if denied [R1-S15] — the
upstream `ClusterRole` omits it, the M0 chart adds it [R1-S18]; and
the upstream role omits the legacy `traefik.containo.us` group that
`traefik-list.js` also queries [R1-S11]. The `metrics.k8s.io` and
pod rules are needed only for stats/status: the status API
`listNamespacedPod` by `app.kubernetes.io/name=<app>` (or
`pod-selector`), the stats API adds `metrics.k8s.io` pod metrics,
and the `kubernetes` info widget lists nodes + node metrics
[R1-S16]. A link-only deployment needs only the Ingress/IngressRoute/
HttpRoute rows. No `services` or `configmaps` RBAC is needed at all.
The M0 chart ships this ClusterRole behind `rbac.enabled` (default
`true`) [R1-S18].

**Trust caveat (upstream, load-bearing for the emitter):** discovery
annotations are Homepage configuration — anyone who can edit a
discovered resource can set widget destinations and
`HOMEPAGE_VAR_*`/`HOMEPAGE_FILE_*` substitutions [R1-S4]. The
emitter's annotation surface is therefore a trust surface, not just
display metadata.

### 3. Current `gethomepage.dev/*` annotation schema

**The existing 10 keys are all current.** `services/gpu` and
`services/grow` `generic-ingress.yaml` emit exactly
`enabled`, `group`, `name`, `description`, `icon`, `weight`,
`instance`, `widget.type`, `widget.url`, `pod-selector` (EXPLORE.md
§2). Every one is read by upstream code: `enabled`/`instance` gate
in `isDiscoverable()` [R1-S13]; the other six map directly in
`constructedServiceFromResource()` (fallbacks: resource name, group
`"Kubernetes"`, weight `"0"`, icon/description `""`) [R1-S13];
`widget.type`/`widget.url` are the first two of a generic
`widget.*` passthrough — every annotation starting
`gethomepage.dev/widget.` is `shvl.set` into the service object, so
`widget.key`, `widget.headers.X-Auth-Key`, `widget.fields`,
`widget.options.*` and any other nested widget option land in the
object in principle [R1-S13,R1-S5]. Caveat: annotations are flat
strings, while `services.yaml` widget options such as `fields` are
YAML arrays; `resource-helpers` does no array parsing, so
comma-separated `widget.fields` (discussed in upstream discussion
#2821) is unverified — do not assume `fields`/`options` work via
annotations without a live check. Multiple widgets per service are
explicitly unsupported via annotations [R1-S5].

**Keys the emitter should grow** (all read in
`constructedServiceFromResource()` [R1-S13] or documented [R1-S4]):

- `href` — optional for Ingress (derived), **required** for Traefik
  IngressRoute; `app` — optional, needed when
  `app.kubernetes.io/name` differs from the resource name (docs
  example sets it on IngressRoute [R1-S4]).
- `siteMonitor`, `ping`, `statusStyle`, `external` — all read.
  `siteMonitor` is the current monitor field (docs: "formerly
  `ping`"), but both `siteMonitor` and `ping` are still read by
  code, so the emitter may keep `ping` without breaking.
- `pod-selector` (already emitted) — overrides the default
  `app.kubernetes.io/name=<app>` selector for status/stats; a blank
  string selects **all pods in the namespace** [R1-S4], so an empty
  value is a deliberate choice, not a safe default.

**`keywords` is not a discovery key.** `constructedServiceFromResource`
builds a fixed field set plus `widget.*` only; there is no top-level
`keywords` handling in the discovery path. The emitter dropping it
is correct for discovery — do not add a `homepageKeywords` input
expecting it to appear.

**Homepage-side config the emitter presupposes:** `kubernetes.yaml`
with `mode: cluster` plus the `ingress`/`traefik`/`gateway` flags
for the resource kinds actually emitted [R1-S4]; and, only if
`instance` filtering is used, `settings.yaml` `instanceName:` —
read by `servicesFromKubernetes()` and matched against
`gethomepage.dev/instance` [R1-S14]. (The settings doc describes
`instanceName` as a Docker-discovery concept [R1-S6]; the code uses
it for Kubernetes discovery too.) `HOMEPAGE_ALLOWED_HOSTS` is also
required for any non-localhost access [R1-S1]. No `services.yaml`
entry is needed for a discovered service.

### 4. Homepage auth

Homepage **does** support authentication, since v2.0, and it is
off by default [R1-S1,R1-S17]. Enable with
`HOMEPAGE_AUTH_ENABLED=true`, `HOMEPAGE_AUTH_SECRET` (≥32 chars,
random), and `HOMEPAGE_EXTERNAL_URL` (absolute URL, `https://` for
public/TLS deployments). Two providers:

- **Password:** `HOMEPAGE_AUTH_PASSWORD` (required unless OIDC is
  set). No application-level rate limiting — the docs warn to rate
  limit `POST /api/auth/callback/credentials` at the reverse proxy
  [R1-S1].
- **OIDC (overrides password):** `HOMEPAGE_OIDC_ISSUER`,
  `HOMEPAGE_OIDC_CLIENT_ID`, `HOMEPAGE_OIDC_CLIENT_SECRET`;
  optional `HOMEPAGE_OIDC_NAME`, `HOMEPAGE_OIDC_SCOPE` (default
  `openid email profile`), `HOMEPAGE_OIDC_AUTO_LOGIN`. Callback URI
  is `https://<host>/api/auth/callback/homepage-oidc` [R1-S1].

Unauthenticated behaviour, from source: pages redirect to
`/auth/signin?callbackUrl=…`, API routes return `401` JSON
[R1-S17]. It is **never 403** — so Round 2's `ssoRedirectPath`
shape (307 on 403 to Keycloak) cannot fire for Homepage's own
pages; that question is settled by this round. When auth is
disabled (`HOMEPAGE_AUTH_ENABLED` ≠ `"true"`), `withAuth` passes
through unconditionally [R1-S17]. `HOMEPAGE_ALLOWED_HOSTS` is a
host allowlist, not authentication; `/api/auth/*` and `/auth/*`
are exempt from it [R1-S1].

**Implications for user vs admin dashboards.** The docs are
explicit: "Homepage grants access to any identity that the
configured OIDC provider authorizes for this client. Homepage does
not apply additional claim-based authorization" [R1-S1]. There is
no per-user/per-group dashboard, no role check, no admin flag.
Options, weighed:

- **Built-in auth (password or OIDC)** — the only app-level gate;
  every signed-in identity gets the same dashboard. A shared
  password is a single-user secret, not a role system.
- **Reverse-proxy auth only** (hub `userAuth`, no app auth) — the
  dashboard is public to any valid Keycloak session; direct
  Service access (ClusterIP, in-cluster only) bypasses it, and
  there is no second layer if the proxy chain is changed.
- **No auth** — acceptable only on a trusted LAN/VPN path.
- **User vs admin split** requires structural separation: separate
  instances (and hosts/clients) per audience, with the boundary
  enforced at the IdP (client scope/roles) or by IP allowlist —
  never by Homepage itself. One instance cannot express it.

### 5. Deployment shape for this repo

**Option A — upstream chart:** does not exist (§1). Any "direct
external chart" entry in `services/proxy-local/prod/values.yaml`
would mean the M0 chart, not an upstream one.

**Option B — M0 chart direct (external `charts:` entry).** Install
via OCI `ghcr.io/m0nsterrr/helm-charts/homepage` [R1-S18]. What it
supplies: Deployment (containerPort 3000, `PUID`/`PGID` 1000,
`HOMEPAGE_ALLOWED_HOSTS` from `config.allowedHosts`), Service
(port `80` default), `rbac.enabled` ClusterRole mirroring §2
(including the CRD-status rule), probes on `/api/healthcheck`,
`ingress.enabled: false` by default [R1-S18]. What it does **not**
supply: persistence and config. Its Deployment mounts
`/app/config` and `/app/config/logs` as `emptyDir` [R1-S18] —
config is lost on restart unless the consumer adds `volumes` /
`volumeMounts` (generic passthrough) or `extraEnv` /
`extraEnvFrom` for env-based config. There is no inline config
values block (only `config.allowedHosts`), and no auth-specific
values — `HOMEPAGE_AUTH_*`/`HOMEPAGE_OIDC_*` must ride
`extraEnv`/`extraEnvFrom`, which does not fit the repo's
ExternalSecret + Bitwarden idiom without a hand-written template
in the umbrella. Renovate would track the chart version (helm
manager) and the image via `image.tag` defaulting to
`appVersion`, but the chart author's personal-use warning (§1) is
an abandonment risk a wrapper removes.

**Option C — local bjw-s app-template wrapper (`charts/homepage`).**
The repo-standard shape (metube/qbittorrent, `charts/<name>` +
`charts:` entry, `services/proxy-backup/prod/values.yaml:14-24`):
`Chart.yaml` with one `app-template` dependency at the repo's
pinned **5.0.1** (`charts/metube/Chart.yaml:7-9`; the generic
bjw-s skill's 5.1.0 default is overridden by repo idiom —
`cicd-helm-chart-creation` precedence rule), `values.yaml` wrapping
everything under `app-template:`, `global.nameOverride`, container
security context, probes, `existingClaim` persistence plus a
hand-written `templates/pvc-homepage-default.yaml` (the repo's
PVC idiom — never the library `type: persistentVolumeClaim`
render). A wrapper must supply what the upstream manifests do
[R1-S2]: ServiceAccount with `automountServiceAccountToken: true`,
`ClusterRole` + `ClusterRoleBinding` (§2 table, including the
CRD-status `get`), Service on 3000, `/api/healthcheck` probes,
`HOMEPAGE_ALLOWED_HOSTS` (pod IP + public host pattern), and the
`/app/config` files. For RBAC, app-template itself supports
`rbac.roles` with `type: ClusterRole` plus `rbac.bindings`
[R1-S20] — but **no chart in this repo uses that path** (grep:
`rbac:` appears only in `charts/hivetools` and `charts/base`,
both hand-written templates). Hand-written `templates/rbac-*.yaml`
(like `charts/hivetools/templates/rbac-kubernetes-mcp.yaml`,
`charts/openbao/templates/rbac-token-review.yaml`) is the proven
in-repo pattern; using `rbac.roles` is possible but unproven here
and must be render-verified. Config delivery: a GitOps-rendered
ConfigMap mounted per-file (the upstream example's shape
[R1-S2]) or a PVC `existingClaim` (1Gi, RWO, writable — missing
files are skeleton-copied and a read-only mount fails startup
[R1-S15]). Auth/OIDC secrets fit the normal `secret-homepage.yaml`
ExternalSecret + `bitwardenIds.homepage-sso` pattern. This is the
only option that fits the repo's secret, PVC and RBAC idioms
without exception handling.

**Option D — inline app-template alias in `services/proxy-local/prod`.**
The resident shape (`services/proxy-local/prod/Chart.yaml:11-30`,
aliases `qbittorrent`/`metube`/`pinchflat` at app-template 5.0.1,
values directly under the alias key with no `app-template:`
nesting, PVCs as hand-written umbrella templates). It fits the
hub's umbrella and the `proxy.subdomains` resident `service:`/
`port:` entry, but it has **no RBAC precedent in the umbrella**
(EXPLORE.md §4) — a `ClusterRole` template would be new work in
the umbrella, config delivery likewise, and the umbrella's
`proxy-ingress-local.yaml` resident gotcha (EXPLORE.md §1) applies.
Prefer the wrapper; use the alias only if the plan wants Homepage
to be a hub-resident app like `pinchflat`.

**Persistence needs, in all shapes.** Homepage is stateless apart
from its config files: no database, no user store (NextAuth
cookies are client-side), logs are `emptyDir` in the upstream
example [R1-S2]. A 1Gi writable PVC or a rendered ConfigMap is
sufficient; multi-replica needs sticky sessions (upstream gives a
Traefik `IngressRoute` sticky-cookie example [R1-S2]) — plan for
one replica. The one hard requirement is writability of the
config directory if files may be skeleton-copied [R1-S15]; a
read-only `subPath` mount works only when every file is supplied.

### Contradictions and how to weigh them

- **"Unofficial Helm chart" vs current state:** the docs name a
  chart but link none [R1-S2]; the M0 chart is current and
  complete [R1-S18]. Weigh: no upstream endorsement exists; M0 is
  third-party and personal-use. The plan should not describe any
  chart as "the official chart".
- **Upstream `ClusterRole` vs actual code:** the docs' role omits
  the `apiextensions` CRD-status `get` that `checkCRD()` needs
  [R1-S15] and the legacy `traefik.containo.us` group
  [R1-S11]; the M0 chart includes both [R1-S18]. Trust the code
  and the M0 role over the docs' role.
- **`instanceName` scope:** the settings doc calls it a Docker
  concept [R1-S6]; `servicesFromKubernetes()` reads it for
  Kubernetes discovery [R1-S14]. Trust the code.
- **`ping` vs `siteMonitor`:** docs say `siteMonitor` was formerly
  `ping` [R1-S5]; code reads both [R1-S13]. Either works; prefer
  `siteMonitor` as the new name.
- **Upstream `:latest` vs repo pinning:** upstream examples use
  `:latest` + `Always` [R1-S2]; the repo forbids unpinned tags.
  The repo rule wins; `v2.11.0` is pinned and Renovate-tracked.
- **M0 chart ports:** `service.port: 80` vs container 3000
  [R1-S18]. The proxy entry must follow the rendered Service, not
  the container port.

### Implications for the plan

1. **Install path:** decide wrapper (`charts/homepage`, Option C)
   vs M0 direct (Option B) — do not plan an "official chart".
   If M0 is chosen, budget hand-written config/RBAC-adjacent
   templates in the umbrella anyway (config delivery, auth env),
   which erodes its advantage.
2. **Discovery scope is the architecture:** one proxy-local
   Homepage sees only proxy-local Ingresses. The generic rollout
   needs either per-cluster Homepage instances (each with its own
   ClusterRole in its cluster) or static `services.yaml` entries
   for foreign services. The 7 `generic-ingress.yaml` copies
   without emission (EXPLORE.md §2) only matter if those clusters
   run their own Homepage.
3. **RBAC is a `ClusterRole` in the owning cluster**, read-only
   `get`/`list`, including the CRD-status `get` and both Traefik
   groups; link-only discovery can drop the `pods`/`nodes`/
   `metrics.k8s.io` rows. `automountServiceAccountToken: true` is
   mandatory.
4. **Emitter:** grow the 10 keys with `href`, `app`, `siteMonitor`,
   `ping`, `statusStyle`, `external` and a `widget.*` passthrough
   (at minimum `widget.key` / `widget.headers.*`); do not add
   `keywords`. Verify `widget.fields`/`widget.options` scalar
   encoding before promising them.
5. **Auth:** Homepage never returns 403 — `ssoRedirectPath` is
   out; use hub `userAuth` + app OIDC (double-auth) or plain
   `middlewares` + app sign-in (Round 2). No admin/user split on
   one instance; separate instances/hosts if required.
6. **Config:** multi-file `/app/config`, writable or fully
   supplied; 1Gi PVC or rendered ConfigMap, one replica, no DB.

### Open questions

1. `widget.fields` / `widget.options` via annotation — does the
   scalar value survive to the widget component, or is it silently
   dropped/misparsed? (Live/test check, not a docs read.)
2. Does the plan want pod stats/status (needs `pods`, `nodes`,
   `metrics.k8s.io` RBAC and a metrics-server) or link-only
   discovery (Ingress RBAC only)?
3. Config delivery: rendered ConfigMap (per-file `subPath`) vs
   PVC `existingClaim` — and is any static `services.yaml`
   content needed at all if discovery covers the cluster?
4. One Homepage instance per cluster, or one proxy-local instance
   plus static entries for the other clusters?
5. M0 chart adoption: is third-party personal-use chart risk
   acceptable, or is the local wrapper mandatory?
6. `HOMEPAGE_ALLOWED_HOSTS` for the chosen host (public host +
   pod-IP probe pattern from the upstream manifests).

### Sources

- [R1-S1] Homepage — Installation / Security & Authentication
  (auth env vars, callback URI, no claim-based authorization):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/docs/installation/index.md
- [R1-S2] Homepage — Kubernetes Installation (manifests, ClusterRole,
  Service port 3000, ConfigMap, sticky sessions):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/docs/installation/k8s.md
- [R1-S3] Homepage — Docker Installation (image, port 3000):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/docs/installation/docker.md
- [R1-S4] Homepage — Kubernetes configuration (modes, ingress/traefik/
  gateway flags, annotation examples, href requirement, caveats):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/docs/configs/kubernetes.md
- [R1-S5] Homepage — Services configuration (widget fields/headers,
  multiple widgets unsupported via annotations, siteMonitor):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/docs/configs/services.md
- [R1-S6] Homepage — Settings (`instanceName`):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/docs/configs/settings.md
- [R1-S7] GitHub API — gethomepage/homepage releases (v2.11.0,
  published 2026-12-22):
  https://api.github.com/repos/gethomepage/homepage/releases
- [R1-S8] GHCR — gethomepage/homepage tags list (paginated) and
  `v2.11.0`/`latest` manifest digest
  `sha256:4a82cc6e2cd63d709039a9ea8827274751a1bb04575ef354b8f7295c1d5403b3`:
  https://ghcr.io/v2/gethomepage/homepage/tags/list
- [R1-S9] Homepage Dockerfile (`PORT=3000`, `EXPOSE`, healthcheck,
  `WORKDIR /app`):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/Dockerfile
- [R1-S10] `src/utils/kubernetes/ingress-list.js`
  (`listIngressForAllNamespaces`):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/utils/kubernetes/ingress-list.js
- [R1-S11] `src/utils/kubernetes/traefik-list.js`
  (`listClusterCustomObject`, href pre-filter, both Traefik groups):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/utils/kubernetes/traefik-list.js
- [R1-S12] `src/utils/kubernetes/httproute-list.js`:
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/utils/kubernetes/httproute-list.js
- [R1-S13] `src/utils/kubernetes/resource-helpers.js`
  (`isDiscoverable`, `constructedServiceFromResource`, generic
  `widget.*` passthrough):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/utils/kubernetes/resource-helpers.js
- [R1-S14] `src/utils/config/service-helpers.js`
  (`servicesFromKubernetes`, `instanceName` from settings, merge
  order) and `src/utils/config/api-response.js`:
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/utils/config/service-helpers.js
- [R1-S15] `src/utils/config/kubernetes.js` (single `KubeConfig`,
  `checkCRD`) and `src/utils/config/config.js` (`CONF_DIR`,
  `checkAndCopyConfig`, skeleton copy, exit 1):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/utils/config/kubernetes.js
  and
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/utils/config/config.js
- [R1-S16] `src/pages/api/kubernetes/status/[...service].js`,
  `src/pages/api/kubernetes/stats/[...service].js`,
  `src/pages/api/widgets/kubernetes.js` (pods, metrics, nodes):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/pages/api/kubernetes/status/%5B...service%5D.js
  and
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/pages/api/kubernetes/stats/%5B...service%5D.js
  and
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/pages/api/widgets/kubernetes.js
- [R1-S17] `src/utils/auth.js` (`withPageAuth` redirect,
  `withAuth` 401) and `src/utils/env.js` (`isAuthEnabled`):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/utils/auth.js
  and
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/utils/env.js
- [R1-S18] M0NsTeRRR/helm-charts `charts/homepage` — `Chart.yaml`
  (5.13.0 / appVersion v2.11.0), `values.yaml`, `templates/deployment.yaml`
  (`emptyDir` config), `templates/rbac.yaml`, `README.md` (OCI
  install, personal-use warning):
  https://raw.githubusercontent.com/M0NsTeRRR/helm-charts/main/charts/homepage/Chart.yaml
  and
  https://raw.githubusercontent.com/M0NsTeRRR/helm-charts/main/charts/homepage/README.md
- [R1-S19] GitHub API — `gethomepage` org repos (only
  `gethomepage/homepage` and `gethomepage/.github`):
  https://api.github.com/orgs/gethomepage/repos
- [R1-S20] bjw-s app-template — `rbac` / `rbac.roles` reference
  (`type: ClusterRole`):
  https://raw.githubusercontent.com/bjw-s-labs/helm-charts/main/docs/src/content/docs/app-template/reference/rbac/index.mdx
  and
  https://raw.githubusercontent.com/bjw-s-labs/helm-charts/main/docs/src/content/docs/app-template/reference/rbac/roles/index.mdx
- [R1-S21] Repo-local: `services/proxy-local/prod/Chart.yaml`
  (app-template 5.0.1 aliases), `charts/metube/Chart.yaml` +
  `values.yaml`, `charts/hivetools/templates/rbac-kubernetes-mcp.yaml`,
  `charts/openbao/templates/rbac-token-review.yaml`,
  `skills/cicd-helm-chart-creation/SKILL.md` (pinning, wrapper vs
  external, PVC idiom), `charts/litellm/values.yaml:954` /
  `charts/llama-swap/values.yaml:373` (docker-datasource idiom).