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

## Round 3 — Icon and annotation data for the grouped dashboard

Scope: the owner's re-specified grouping for the proxy-local Homepage
population, verified entry by entry against the live
`services/proxy-local/prod/values.yaml` in this checkout
(`ad-521-feat-homepage-proxy-local`) and against upstream icon/widget
sources. Repo facts are cited `path:line`; upstream facts are cited
`[R3-S#]` against the Sources list at the end of this section. No code
or values were changed. This round supersedes C04's icon rule
(`<kebab-key>.png`, DECISIONS D13) and its core-6+`href` population
shape for the 34 named services below; C04's verification gate
(widget `.*` passthrough, monitor/`href`/`app`/`statusStyle`/`external`
reading, `fields` JSON-string form) stands.

### TL;DR

- The live census is **54** active (uncommented) `proxy.subdomains`
  entries, not 53 as the C04 reviews stated: **42** populated with
  `homepage*` keys (weights `10`–`420`) + **12** unpopulated. The
  one C04 missed is `library` (target only, no `homepage*` keys).
  The owner's list names **34** services (the brief's "28" is a
  miscount: 3+2+7+8+2+4+5+3), plus 6 `backup-*` removals and 14
  other exclusions — 34+6+3+11 = 54. `library` is an **add**;
  the other 33 named entries are already populated.
- **Almost every `<key>.png` icon is wrong.** Only 2 of the 34
  hub keys are correct as-is (`betanin`, `forgejo`); 2 more
  resolve but are the wrong slug (`music` and `git` exist
  generically — `lidarr`/`forgejo` are correct). 28 entries
  need a different verified underlying-app slug and 4 have
  **no upstream icon at all** (`library`, `training`, `forms`,
  and `erp` in dashboard-icons — `sh-frappe-erpnext` exists
  as a selfhst adjunct). A missing `.png` is not a graceful
  fallback: `ResolvedIcon` has no `onError` branch and always
  builds the CDN URL from the value, so a guessed slug renders
  a broken image.
- **No `widget.*` is grounded for any of the 34.** 13 entries
  have an upstream Homepage widget (10 distinct types,
  including `gitea` for Forgejo), but no widget
  `url`/`key`/`username`/`password` is
  present in repo values/charts: keys live in app `/config` PVCs
  or Bitwarden, and the internal URLs live in owning-cluster
  values that a proxy-local Homepage cannot reach. The one
  Bitwarden-grounded key (`lidarr`, via `charts/explo`) cannot
  ride an annotation (plaintext secret; no annotation
  env-substitution). Populating `widget.type` alone would render
  broken widgets.
- **`siteMonitor`/`ping`/`statusStyle`/`external` are omitted for
  all 34**, with one candidate to verify live (`streams` /
  Pinchflat, the only resident with a grounded unauthenticated
  probe path). Every public `href` is auth-gated at the hub or
  by the app; the two LAN-only `ssoAllowedPaths` probe endpoints
  (`/ping`, `/api/server/ping`) are `ClientIP`-gated and do not
  prove a Homepage-pod monitor works. `app` is grounded (via
  `nameOverride`) for 19 entries and matters only for the three
  proxy-local residents, since discovery is single-cluster.
- Display-name correction: the owner wrote **"Metanin"**; the
  entry is `betanin` / **Betanin** everywhere in the repo (zero
  `metanin` hits). `shows-4k`/`movies-4k` share the `shows`/
  `movies` backend Service in the media ingress, so their
  distinction is hub-level only.

### 1. Census and grouping verification

`proxy.subdomains` in `services/proxy-local/prod/values.yaml:78`
contains 54 active keys (verified by an indentation-aware listing;
commented-out `home`, `esphome`, `ai-llama-swap`, `slskd`,
`ebooks`, `audiobooks` excluded). 42 carry exactly the 7 C04 keys
(`homepageEnabled/group/name/description/icon/weight/href`); the
12 unpopulated are `login`, `registration`, `help`, `scifi-farm`,
`library`, `homepage`, `start`, `llama`, `ai-router`, `litellm`,
`cluster`, `traefik`.

Owner grouping, verified against the live keys (entry key in
parentheses where display name differs):

| Owner group | Entries (key) | Current state |
|---|---|---|
| Players | Player (`player`), Audiobook Player (`audiobook-player`), Music Player (`music-player`) | all populated |
| Downloads | Library / Mediarium (`library`), Torrents (`torrents`) | `library` **unpopulated** (`target: mediarium` only, `values.yaml:578-579`); `torrents` populated |
| Apps | Pictures (`pictures`), Documents (`documents`), Boards (`boards`), Posts (`posts`), Polls (`polls`), Labels (`labels`), Paste (`paste`) | all populated |
| Video | Shows (`shows`), Shows 4k (`shows-4k`), TV (`tv`), Movies (`movies`), Movies 4K (`movies-4k`), Streams (`streams`), Stream (`stream`), Audiomuse (`audiomuse`) | all populated |
| Music | Music (`music`), Betanin (`betanin` — owner wrote "Metanin") | all populated |
| Farm | EDMS (`edms`), Training (`training`), ERP (`erp`), Forms (`forms`) | all populated |
| Infra | Graphs (`graphs`), Git (`git`), Forgejo (`forgejo`), Draw (`draw`), SSH (`ssh`) | all populated |
| Budgets | Budget (`budget`), Bri Budget (`bri-budget`), Wuulf Budget (`wuulf-budget`) | all populated |

All 9 group names above are the owner's, used verbatim. The
current values use the old groups (`Infrastructure`/`Home`/
`Media`/`AI & Development`, weights `10`–`420` in hub order);
the rework must reassign both group and weight (sequential
`10`, `20`, … in owner-group order, `10`–`340`).

### 2. Icon method

Homepage resolves a bare `*.png` icon through `ResolvedIcon` to
`https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png/<name>.png`
(the `svg`/`webp` forms use the same repo's `svg/`/`webp/` dirs)
[R3-S1][R3-S2]. The icon set is **homarr-labs/dashboard-icons**
(3,400+ icons; the old `walkxcode`/`gethomepage` repos are
superseded — the `gethomepage` org now holds only `homepage` and
`.github` [R3-S3]). Every slug below was checked against the
repo's `main` git tree via the GitHub API (4,988 `png/` files,
`truncated: false`) and, for every resolved slug and every
hub-key slug tested, by a `HEAD` request to the jsDelivr CDN
URL `ResolvedIcon` actually builds (200 `image/png` vs 404).
Substring searches over the same tree ruled out near-miss
variants (`ilias`, `erpnext`, `frappe`, `odk`, `mediarium`,
`audiomuse`, `ptouch`, `actualbudget` …). The selfhst set
(`sh-` prefix, `selfhst/icons@main/png/<name>.png` [R3-S1])
was checked only as an adjunct for slugs missing from
dashboard-icons; it adds exactly one hit (`frappe-erpnext`).

`ResolvedIcon` has no `onError` handler and no fallback icon —
the "fallback" is a broken image on a 404 [R3-S1]. Therefore:
a verified slug is used, or the icon is omitted / replaced by a
local `/icons/` file; never a guessed `<key>.png`.

### 3. Per-service findings (owner group order)

Annotation shorthand: **omit** means no `homepage*` key for that
field. `app` = grounded `app.kubernetes.io/name` value (see §4
for the derivation caveat). Monitor auth shape is the hub
chain from the live entry: `default userAuth` (no
`middlewares`/`ssoRedirectPath`), `ssoRedirectPath` (app OIDC),
or `crowdsec-only` (explicit `middlewares`, no `userAuth`).

#### Players

- **`player`** — Player; "Jellyfin media player" (grounded:
  `jellyfin/jellyfin` 10.11.11, `media-jellyfin:8096`,
  `services/media/prod/values.yaml:206-208,228-229,83-84`).
  Icon: `player.png` **404** → **`jellyfin.png`** (200).
  `app: jellyfin` (nameOverride). Monitor/statusStyle/external:
  omit — `ssoRedirectPath` (app OIDC), public `href` auth-gated,
  no internal unauthenticated URL grounded. Widget: `jellyfin`
  exists (`url`, `key`, `version`, … [R3-S4]) but no API key
  exists in the repo (`charts/jellyfin/values.yaml:1-2`: no
  `bitwardenIds`, own user DB on PVC) and the internal URL is
  media-cluster only. Omit.
- **`audiobook-player`** — Audiobook Player; "Audiobookshelf
  audiobooks" (`ghcr.io/advplyr/audiobookshelf` 3.0.1,
  `media-audiobookshelf:8080`, `services/media/prod/values.yaml:429-431,446-447`).
  Icon: `audiobook-player.png` **404** → **`audiobookshelf.png`**
  (200). `app: audiobookshelf`. Monitor: omit — `ssoRedirectPath`;
  the `ssoAllowedPaths` `/ping` etc. (`values.yaml:187-192`) are
  LAN-only (`ClientIP(10.0.0.0/16, 192.168.0.0/16)`, priority
  150, `proxy-ingress-local.yaml`) — candidate only, Homepage-pod
  ClientIP unproven. Widget: `audiobookshelf` exists (`url` +
  admin-account token [R3-S4]); no token in repo, cross-cluster
  URL. Omit.
- **`music-player`** — Music Player; "Logitech Media Server
  (Squeezebox)" — `home-logitech-media-server:9000`,
  `serviceName: lms`, `services/home/prod/values.yaml:172-175`;
  chart `toertel/logitech-media-server` with the
  `squeezeboxserver` user (`charts/logitech-media-server/values.yaml:27-32`).
  The `music-assistant` entry is commented out in the home
  ingress, so `music-assistant.png` would be the **wrong**
  backend. Icon: `music-player.png` **404** →
  **`squeezebox-server.png`** (200). `app: logitech-media-server`
  (chart `global.nameOverride`). Monitor/statusStyle/external:
  omit — default `userAuth`, public `href` auth-gated. Widget:
  none upstream (no logitech-media-server/squeezebox doc in
  the 165 service widgets [R3-S5]). Omit.

#### Downloads

- **`library`** — Library / Mediarium; "Mediarium media
  manager — search, download and organise movies, TV, music,
  ebooks and audiobooks" (`ghcr.io/rdborg/mediarium` 4.2.2,
  `media-mediarium:8264`, probes `/api/version`,
  `charts/mediarium/values.yaml:78,102-110`; upstream
  self-description [R3-S6]). **No `homepage*` keys exist yet.**
  Icon: `library.png` and `mediarium.png` both **404**, no
  variant in dashboard-icons or selfhst — **no upstream
  icon**. `app: mediarium` (chart nameOverride). Monitor:
  omit — default `userAuth`; `/api/version` is a media-cluster
  internal probe. Widget: none upstream. Omit.
- **`torrents`** — Torrents; "qBittorrent downloads" (resident:
  `proxy-local-qbittorrent-main:8080`, `ghcr.io/onedr0p/qbittorrent`
  5.0.4, `values.yaml:802-804,825-826`). Icon:
  `torrents.png` **404** → **`qbittorrent.png`** (200).
  `app: qbittorrent` — one of the three residents whose status
  lookup can actually run in proxy-local. Monitor: omit —
  internal `service`+`port` is grounded, but the WebUI root
  requires WebUI credentials kept in the config PVC
  (`charts/qbittorrent/values.yaml:1-2`), no unauthenticated
  endpoint grounded. Widget: `qbittorrent` exists
  (`username`/`password`, or `key` for ≥ v5.2 [R3-S4]); this
  repo pins 5.0.4 and grounds no credential. Omit.

#### Apps

- **`pictures`** — Pictures; "Immich photo library"
  (`ghcr.io/immich-app/immich-server` v4.0.1,
  `home-immich-server:2283`, `charts/immich/values.yaml:12-13`,
  `services/home/prod/values.yaml:155-157`). Icon:
  `pictures.png` **404** → **`immich.png`** (200).
  `app`: not grounded (upstream-style Immich chart, no
  `nameOverride` in repo). Monitor: omit — `ssoRedirectPath`;
  `ssoAllowedPaths` `/api/server/ping` is LAN-only (above).
  Widget: `immich` exists (`url` + `server.statistics` API
  key [R3-S4]); the repo's Immich keys belong to
  `immich-analyze`/`pictaria` consumers, neither grounded as a
  Homepage widget key. Omit.
- **`documents`** — Documents; "Paperless-ngx document
  management" (`ghcr.io/paperless-ngx/paperless-ngx` 3.6.3,
  `home-paperless-main:8000`, `nameOverride: paperless`,
  `services/home/prod/values.yaml:630,636-637`).
  Icon: `documents.png` **404** → **`paperless-ngx.png`**
  (200). `app: paperless`. Monitor/statusStyle/external:
  omit — default `userAuth` and SSO-only
  (`PAPERLESS_DISABLE_REGULAR_LOGIN`, `services/home/prod/values.yaml:664-666`).
  Widget: `paperlessngx` exists (`username`/`password` or
  `key` [R3-S4]); admin creds live in `paperless-secrets`,
  regular login disabled. Omit.
- **`boards`** — Boards; "WeKan boards" (external WeKan chart,
  two instances `wekan` + `boards`, `home-wekan`/`home-boards:8080`,
  `services/home/prod/values.yaml:283,136-138`). Icon:
  `boards.png` **404** → **`wekan.png`** (200).
  `app`: not grounded (only `wekan-mongodb` nameOverride, for
  the MongoDB subchart). Monitor: omit — `ssoRedirectPath`.
  Widget: none upstream. Omit.
- **`posts`** — Posts; "Postiz social posting"
  (`ghcr.io/gitroomhq/postiz-app` v2.31.0, `home-postiz:5000`,
  `nameOverride: postiz`, `charts/postiz/values.yaml:14,25-26`).
  Icon: `posts.png` **404** → **`postiz.png`** (200).
  `app: postiz`. Monitor: omit — `ssoRedirectPath`. Widget:
  none upstream. Omit.
- **`polls`** — Polls; "Rallly polls" (`lukevella/rallly`
  4.18.0, `home-rallly:3000`, `nameOverride: rallly`,
  `charts/rallly/values.yaml:11,24-25`). Icon:
  `polls.png` **404** → **`rallly.png`** (200).
  `app: rallly`. Monitor: omit — `ssoRedirectPath`; the
  `ssoAllowedPaths` list is asset/`get-session` routes, not a
  health probe. Widget: none upstream. Omit.
- **`labels`** — Labels; "Brother PT-750 label printing"
  (`ghcr.io/rpedde/pt750`, `home-pt750:5000`,
  `nameOverride: pt750`, `L_PRINTERS` from Bitwarden,
  `charts/pt750/values.yaml:15,31-35`). Icon:
  `labels.png` **404** → **`brother.png`** (200) — the only
  dashboard-icons hit; no `ptouch`/`pt-750`/`brother-ptouch`
  variant exists. `app: pt750`. Monitor: omit — default
  `userAuth`; the `/` probe is home-cluster internal.
  Widget: none upstream. Omit.
- **`paste`** — Paste; "PrivateBin paste sharing"
  (`privatebin/nginx-fpm-alpine` 2.1.1, `home-privatebin:8080`,
  `name = "SpencersLab Paste"`,
  `charts/privatebin/values.yaml:9-10,25-28`). Icon:
  `paste.png` **404** → **`privatebin.png`** (200).
  `app`: not grounded (upstream `privatebin` subchart, no
  `nameOverride` in the wrapper). Monitor: omit — hub is
  crowdsec-only, so the public `href` is hub-unauthenticated,
  but a HEAD/GET measures the paste form, not service health;
  no internal unauthenticated URL is grounded. Widget: none
  upstream. Omit.

#### Video

- **`shows`** — Shows; "Sonarr TV management" (`media-sonarr:8989`
  via the mediamanager umbrella, `services/media/prod/values.yaml:135-138`).
  Icon: `shows.png` **404** → **`sonarr.png`** (200).
  `app`: not grounded per-app (mediamanager chart
  `nameOverride: mediamanager`; the `*arr` Deployments are
  rendered by `services/media/prod/templates/_deployment.yaml`
  with no per-app `nameOverride`). Monitor: omit — default
  `userAuth`; the `/ping` liveness/readiness probe is
  media-cluster internal (`_deployment.yaml:54-64`). Widget:
  `sonarr` exists (`url` + `Settings > General` key [R3-S4]);
  no key in repo (the `api-key` Secret generation is
  commented out, `_deployment.yaml:38-43`). Omit.
- **`shows-4k`** — Shows 4k; "Sonarr 4K TV management".
  **Backend is `media-sonarr` (same as `shows`)** —
  `media-sonarr-4k` is commented out
  (`services/media/prod/values.yaml:139-143`). Icon:
  `shows-4k.png` **404** → **`sonarr-4k.png`** (200, distinct
  upstream variant). `app`/monitor/widget: as `shows` — a
  widget would duplicate the same backend. Omit.
- **`tv`** — TV; "TVHeadend TV" (`lscr.io/linuxserver/tvheadend`,
  `media-tvheadend:9981`, `nameOverride: tvheadend`,
  `charts/tvheadend/values.yaml:8,28-29`). Icon:
  `tv.png` **404** → **`tvheadend.png`** (200).
  `app: tvheadend`. Monitor: omit — default `userAuth`.
  Widget: none upstream. Omit.
- **`movies`** — Movies; "Radarr movie management"
  (`media-radarr:7878`, `services/media/prod/values.yaml:109-112`).
  Icon: `movies.png` **404** → **`radarr.png`** (200).
  `app`: not grounded (as `shows`). Monitor/widget: as
  `shows` (`radarr` widget exists, no key grounded). Omit.
- **`movies-4k`** — Movies 4K; "Radarr 4K movie management".
  **Backend is `media-radarr` (same as `movies`)** —
  `media-radarr-4k` is commented out
  (`services/media/prod/values.yaml:115-119`). Icon:
  `movies-4k.png` **404** → **`radarr-4k.png`** (200).
  `app`/monitor/widget: as `movies`. Omit.
- **`streams`** — Streams; "Pinchflat streams" (resident:
  `proxy-local-pinchflat:80`, `ghcr.io/kieraneglin/pinchflat`,
  `values.yaml:979-981,987-998`). Icon:
  `streams.png` **404** → **`pinchflat.png`** (200; png/webp,
  no svg). `app: pinchflat` (resident). Monitor: **the one
  candidate** — internal `service`+`port` and the
  unauthenticated `/healthcheck` probe are both grounded in
  hub values (`values.yaml:998-1011`), so
  `http://proxy-local-pinchflat.default.svc.cluster.local:80/healthcheck`
  is the only internal monitor URL this round can even
  propose; **verify live (HEAD/GET 200 from the Homepage
  pod) before populating**. StatusStyle only if that monitor
  lands. Widget: none upstream. Omit widget.
- **`stream`** — Stream; "MeTube stream downloads" (resident:
  `proxy-local-metube:8081`, `ghcr.io/alexta69/metube`
  2024-05-28, `values.yaml:1066-1068,1078-1079`). Icon:
  `stream.png` **404** → **`metube.png`** (200).
  `app: metube` (resident). Monitor: omit — internal
  `service`+`port` grounded, but no probe/auth endpoint is.
  Widget: none upstream. Omit.
- **`audiomuse`** — Audiomuse; "AudioMuse-AI (Jellyfin
  media-server type, AI)" (upstream `audiomuse-ai` chart,
  `neptunehub/audiomuse-ai` 1.1.6,
  `media-audiomuse-ai-flask-service:8000`,
  `charts/audiomuse-ai/values.yaml:8-15`,
  `services/media/prod/values.yaml:184-189`). Icon:
  `audiomuse.png` **404** → **`audiomuse-ai.png`** (200).
  `app`: not grounded (wrapper around the upstream chart, no
  `nameOverride`). Monitor: omit — default `userAuth`. Widget:
  none upstream. Omit.

#### Music

- **`music`** — Music; "Lidarr music management"
  (`media-lidarr:8686`, `lscr.io/linuxserver/lidarr` nightly,
  `services/media/prod/values.yaml:98-101,279-281`). Icon:
  `music.png` **exists but is generic** → **`lidarr.png`**
  (200) is the correct app slug. `app`: not grounded (as
  `shows`). Monitor: omit — default `userAuth`. Widget:
  `lidarr` exists (`url` + key [R3-S4]) and — uniquely in
  this set — a key **does** exist in Bitwarden: the `lidarr`
  item's password field, consumed only by
  `charts/explo/templates/secret-explo.yaml:74-76`. It still
  cannot ride an annotation (plaintext secret in GitOps
  values; Homepage substitutes `HOMEPAGE_VAR_*` only for
  Docker labels, not Kubernetes annotations [R3-S7]), and
  the URL is cross-cluster. Omit.
- **`betanin`** — Betanin; "betanin + beets write-only music
  tagging pipeline" (`docker.io/sentriz/betanin` v0.6.3,
  `media-betanin:9393`, `nameOverride: betanin`,
  `charts/betanin/Chart.yaml:3`, `values.yaml:12,37-38`).
  The owner wrote "Metanin": zero `metanin` hits repo-wide;
  key and display name are `betanin`/`Betanin`. Icon:
  **`betanin.png` (200)** — the only hub-key icon in the
  whole population that is correct as-is; `metanin.png`
  is 404. `app: betanin`. Monitor: omit — default
  `userAuth`. Widget: none upstream. Omit.

#### Farm

- **`edms`** — EDMS; "Mayan EDMS document management"
  ("free open source electronic document management system",
  `charts/mayan-edms/Chart.yaml:3`, 4.12.1,
  `grow-mayan-edms:8000`, `nameOverride: mayan-edms`,
  `services/grow/prod/values.yaml:99-102`). Icon:
  `edms.png` **404** → **`mayan-edms.png`** (200).
  `app: mayan-edms`. Monitor: omit — default `userAuth` and
  own Mayan admin login. Widget: none upstream. Omit.
- **`training`** — Training; "ILIAS learning platform"
  (`srsolutions/ilias` 11.8, `grow-ilias:80`,
  `nameOverride: ilias`, `charts/ilias/values.yaml:16,37-38`).
  Icon: `training.png` and `ilias.png` both **404**, no
  variant in dashboard-icons or selfhst — **no upstream
  icon**. `app: ilias` — the only entry with an explicit
  `app.kubernetes.io/name: *chartName` selector in repo
  values (`charts/ilias/values.yaml:113`). Monitor: omit —
  default `userAuth` and ILIAS login. Widget: none upstream.
  Omit.
- **`erp`** — ERP; "ERPNext ERP" (wrapper around the official
  `frappe/erpnext` chart, `frappe/erpnext` v16.64.1,
  `erp-next:8080`, `charts/erp-next/values.yaml:11-17`).
  Icon: `erp.png` and `erpnext.png` both **404** in
  dashboard-icons — **no dashboard-icons icon**; adjunct
  only: `sh-frappe-erpnext` exists in selfhst/icons.
  `app`: not grounded as `app.kubernetes.io/name` (the
  subchart sets `fullnameOverride: erp-next`, not a
  `nameOverride`). Monitor: omit — default `userAuth` and
  Frappe auth. Widget: none upstream. Omit.
- **`forms`** — Forms; "ODK Central forms" (`ghcr.io/getodk/central-nginx`
  v2026.4.1 + `central-service`, `grow-okd:80`,
  `nameOverride: okd`, hub comment `values.yaml:112-116`:
  the grow cluster keeps the internal name `okd` and
  accepts both hosts). Icon: `forms.png`, `odk-central.png`
  and `odk.png` all **404**, no variant — **no upstream
  icon**. `app: okd`. Monitor: omit — crowdsec-only hub
  chain, ODK's own auth. Widget: none upstream. Omit.

#### Infra

- **`graphs`** — Graphs; "Grafana dashboards" (upstream
  `grafana` chart 10.5.15, `monitoring-grafana:80`,
  Keycloak OAuth `GF_AUTH_GENERIC_OAUTH_ENABLED`,
  `services/monitoring/prod/values.yaml:25-27,132-140`).
  Icon: `graphs.png` **404** → **`grafana.png`** (200).
  `app`: not grounded (upstream chart, no `nameOverride` in
  repo). Monitor: omit — `ssoRedirectPath`. Widget:
  `grafana` exists (`url`, `username`/`password`, `version`,
  `alerts` [R3-S4]); the repo grounds only MCP
  service-account tokens (`services/gpu/prod/values.yaml:49-50`),
  no basic-auth creds, and the URL is cross-cluster. Omit.
- **`git`** — Git; "Forgejo git hosting" (infra Forgejo,
  `infra-forgejo-http:3000`, the canonical host; hub comment
  `values.yaml:131-136`). Icon: `git.png` **exists but is
  generic** → **`forgejo.png`** (200) is the correct app
  slug. `app`: not grounded (official Forgejo OCI subchart).
  Monitor: omit — crowdsec-only hub chain, Forgejo auth.
  Widget: the `gitea` widget explicitly notes "Forgejo is
  compatible" [R3-S4], but no API token is grounded in the
  repo. Omit.
- **`forgejo`** — Forgejo; "Forgejo code hosting"
  (`infra-forgejo-http:3000`, same instance as `git`,
  `services/infra/prod/values.yaml:104-106`). Icon:
  **`forgejo.png` (200)** — hub key correct as-is.
  `app`/monitor/widget: as `git`. Omit.
- **`draw`** — Draw; "Draw.io diagrams" (`jgraph/drawio`
  33.0.9, `gpu-drawio:8080`, `nameOverride: drawio`,
  `charts/drawio/values.yaml:2,15-16`). Icon:
  `draw.png`, `drawio.png` and `diagrams.net` all **404** →
  **`diagrams-net.png`** (200). `app: drawio`. Monitor:
  omit — default `userAuth` (hub comment: "Has no auth
  (Use Keycloak's middleware)"). Widget: none upstream.
  Omit.
- **`ssh`** — SSH; "Warpgate SSH admin front door"
  (`gpu-warpgate-admin:8888`, `clusterBase: true`,
  Warpgate's own Keycloak login, crowdsec +
  `user-allowlist-remote`, no `ssoRedirectPath`,
  `services/gpu/prod/values.yaml:680-684`,
  `values.yaml:676-698`). Icon: `ssh.png` **404** →
  **`warpgate.png`** (200). `app`: not grounded (the chart
  explicitly does **not** set `global.nameOverride`,
  `charts/warpgate/values.yaml:903-906`). Monitor:
  omit — Warpgate login and IP allowlist. Widget: none
  upstream. Omit.

#### Budgets

- **`budget`** — Budget; "Actual Budget" (`ghcr.io/actualbudget/actual-server`
  26.12.0, `home-actualbudget:5006`, `nameOverride: actualbudget`,
  multiuser, OIDC, `services/home/prod/values.yaml:894,901-902`).
  Icon: `budget.png` and `actualbudget.png` both **404** →
  **`actual-budget.png`** (200). `app: actualbudget`.
  Monitor: omit — `ssoRedirectPath`. Widget: none upstream.
  Omit.
- **`bri-budget`** — Bri Budget; "Actual Budget (Brianna's
  budget)" (second instance, chart `actualbudget`,
  `nameOverride: bri-budget`, `home-bri-budget:5006`,
  `services/home/prod/values.yaml:961-965,200-202`). Icon:
  `bri-budget.png` **404** → **`actual-budget.png`** (200).
  `app: bri-budget`. Monitor: omit — `ssoRedirectPath`.
  Widget: none upstream. Omit.
- **`wuulf-budget`** — Wuulf Budget; "Actual Budget (wuulf's
  budget)" (third instance, `nameOverride: wuulf-budget`,
  `home-wuulf-budget:5006`,
  `services/home/prod/values.yaml:971-974,203-205`). Icon:
  `wuulf-budget.png` **404** → **`actual-budget.png`**
  (200). `app: wuulf-budget`. Monitor: omit —
  `ssoRedirectPath`. Widget: none upstream. Omit.

### 4. `app`, `siteMonitor`/`ping`, `statusStyle`, `external` — why the verdicts

**`app`.** Homepage defaults `app` to the Ingress resource
name and uses it only to select pods by
`app.kubernetes.io/name=<app>` for status/stats
[R1-S13][R3-S7]. In this repo the grounded derivation is
`app-template` `global.nameOverride` (chart or service
values) where present; 20 of the 34 entries carry one
(§3). The rest are upstream charts/wrappers with no
`nameOverride` in the repo (Immich, WeKan, PrivateBin,
Grafana, Forgejo, ERPNext subchart, AudioMuse-AI, Warpgate)
and their `app` value is **not asserted** here. Crucially,
discovery and pod status are single-cluster (Round 1 §2):
a proxy-local Homepage can only ever see proxy-local pods,
so `app` is actionable only for the three residents
(`torrents` → `qbittorrent`, `streams` → `pinchflat`,
`stream` → `metube`). For the other 31, populating the
grounded `nameOverride` is harmless but buys nothing;
omitting it is equally defensible. The dev may populate
all grounded values; no value in §3 is invented.

**`siteMonitor`/`ping`.** `siteMonitor` is a HEAD/GET that
"will not, for example, login if the URL requires auth"
and "usually requires the use of an 'internal' URL"
[R3-S2]; `ping` is an ICMP ping on the Homepage host
[R3-S2]. Every named entry's public `href` is auth-gated
at the hub (`userAuth` or `ssoRedirectPath`) or by the app
itself (crowdsec-only entries: `forms`, `git`, `forgejo`,
`paste`), so no public-href monitor is usable. The two
candidate probe paths (`audiobook-player` `/ping`,
`pictures` `/api/server/ping`) are `ssoAllowedPaths`,
rendered only on the LAN `IngressRoute` with a `ClientIP`
condition (`proxy-ingress-local.yaml`) — they do not prove
a Homepage-pod monitor works, so they stay omitted pending
a live check. The only fully internal, in-cluster candidate
is `streams` (above). `statusStyle` (`dot`/`basic`) is only
meaningful beside a monitor/status [R3-S8], so it is
omitted everywhere with the monitor.

**`external`.** Defaults to `false`; only the exact string
`"true"` parses [R3-S7]. All 34 are hub-routed internal
services, so `external` is omitted everywhere.

**`widget.*`.** The upstream service-widget list contains
165 docs [R3-S5]. Exactly 13 of the 34 entries map to one
(`jellyfin`, `audiobookshelf`, `immich`, `paperlessngx`,
`grafana`, `sonarr` ×2, `radarr` ×2, `qbittorrent`,
`lidarr`, `gitea` for `git`+`forgejo`); the other 21 have
no widget at all. For the 12, every parameter is
ungrounded in repo values/charts: internal URLs are
owning-cluster `service`+`port` pairs (media/home/grow/
monitoring) that a proxy-local Homepage cannot reach, and
keys/credentials live in app `/config` PVCs (Jellyfin,
`*arr`, qBittorrent, Immich, Paperless, Grafana) or in
Bitwarden items consumed by other components (only Lidarr,
via `charts/explo`). Putting a key into a
`gethomepage.dev/widget.key` annotation would publish a
plaintext secret in GitOps values, and Homepage substitutes
`HOMEPAGE_VAR_*` only for Docker labels, not Kubernetes
annotations [R3-S7]. Verdict: **omit `widget.*` for all
34** — a grounded omission, not a gap. `widget.fields`
(JSON-array string form) and `widget.headers.*` /
`widget.<extra>` remain available through the C02 emitter
if a future round grounds a parameter; `widget.options.*`
stays dropped (C04 review).

### 5. Exclusion audit (20 entries — new population is the 34 only)

**Removed — `backup-*` (6, owner-directed, all populated
today):** `backup-gpu-torrents` (proxy-local resident
`proxy-local-backup-gpu-qbittorrent-main:8080`), and the
five `target: proxy-backup` duplicates `backup-torrents`,
`backup-player`, `backup-stream`, `backup-streams`,
`backup-prowlarr` — backup-cluster copies of named
services, out of the new population.

**Not named by the owner (3, populated today):**
`requests` — hub `target: requestarr`, but the media
ingress entry is disabled (2026-10-06, Jellyseerr chart
removed, `services/media/prod/values.yaml:91-96`): stale,
and `jellyseerr.png` must not be guessed for a Requestarr
backend; `sms` — PlaySMS (`home-playsms:80`), a real
user-facing app the owner did not name; `pictaria` —
Pictaria web app (`home-pictaria:4080`, own `APP_PASSWORD`,
hub comment `values.yaml:296-297`), also not named.
Exclusion is by the owner's population, not by app type.

**Unpopulated, correctly excluded (11):** `login` —
Keycloak identity host; `registration` — Keycloak
registration redirect (`target: login`); `help` — Hugo
help site whose home backend was disabled 2026-09-07
(dangling); `scifi-farm` — `scifi.farm` Hugo site, chart
disabled 2026-09-07; `homepage` — the dashboard itself;
`start` — alias of `homepage` (same
`proxy-local-homepage:3000`); `llama` — llama-swap
inference API+UI on gpu; `ai-router` — LiteLLM front,
API-only (no `/ui` surface); `litellm` — LiteLLM alias,
API-only; `cluster` — ArgoCD (`clusterBase: true`);
`traefik` — Traefik dashboard in `kube-system`
(`clusterBase: true`).

### 6. Implications for the plan

1. **Icons:** replace `<key>.png` with the verified slug
   in §3 for 28 entries; keep `betanin.png` and
   `forgejo.png` (the generic `git.png` / `music.png`
   resolve but mislabel the app — use `forgejo.png` for
   `git` and `lidarr.png` for `music`). For the
   four no-icon entries (`library`, `training`, `forms`,
   `erp` in dashboard-icons) omit `homepageIcon` — do not
   keep the guessed `.png` (broken image, §2) — or add a
   local `/icons/` file; `erp` may use `sh-frappe-erpnext`
   if the selfhst set is acceptable.
2. **Groups/weights:** reassign to the owner's 9 groups
   with sequential weights `10`–`340` in owner-group
   order; add `library` (Downloads) with the full grounded
   core set; remove the 6 `backup-*` and 3 un-named
   populated entries (`requests`, `sms`, `pictaria`).
3. **Annotations beyond core-6+`href`:** populate
   `homepageApp` only where grounded (§3) — residents are
   the only ones with status value; omit
   `siteMonitor`/`ping`/`statusStyle`/`external` and all
   `widget.*` for all 34, except verify the `streams`
   `/healthcheck` candidate live before populating it.
4. **Descriptions:** use the grounded one-liners in §3
   (they replace the current generic guesses, e.g.
   Betanin's "Betanin web app", Audiomuse's "Audiomuse
   web app", Mediarium's missing entry). `shows-4k` /
   `movies-4k` descriptions stay 4K-flavoured but the
   backend is the un-suffixed instance — do not claim
   separate instances.
5. **Display names:** `Betanin` (not "Metanin"); all other
   owner display names match the live `homepageName`
   values except `library` ("Library / Mediarium", new).

### Open questions

1. `streams` monitor: does
   `http://proxy-local-pinchflat.default.svc.cluster.local:80/healthcheck`
   return 200 unauthenticated from the Homepage pod? (Live
   check before populating `homepageSiteMonitor`.)
2. `audiobook-player` `/ping` and `pictures`
   `/api/server/ping`: is the Homepage pod's source IP
   inside `10.0.0.0/16` for the LAN `IngressRoute`
   `ClientIP` condition? (Unproven — do not populate on
   the `ssoAllowedPaths` evidence alone.)
3. No-icon entries (`library`, `training`, `forms`, `erp`):
   local `/icons/` files, `sh-` adjuncts, or omitted
   icons? (Owner/dev decision; this round only proves no
   dashboard-icons slug exists.)
4. `app` population for non-resident entries: populate all
   grounded `nameOverride` values, or residents only?
   (Both are defensible; §4 explains why residents are the
   only actionable ones.)

### Sources

- [R3-S1] Homepage — `src/components/resolvedicon.jsx`
  (CDN URL construction per icon set; no `onError`
  fallback) and Services docs, Icons section (dashboard-icons
  / `mdi-` / `si-` / `sh-` prefixes):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/components/resolvedicon.jsx
  and
  https://raw.githubusercontent.com/gethomepage/homepage/dev/docs/configs/services.md
- [R3-S2] Homepage — Services docs, Ping and Site Monitor
  sections (ICMP `ping`; `siteMonitor` HEAD/GET, no login,
  internal URL required behind auth):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/docs/configs/services.md
- [R3-S3] GitHub API — `homarr-labs/dashboard-icons`
  (repo metadata, default branch `main`), its recursive
  `main` git tree (`png/` 4,988 files, `truncated: false`),
  and the `gethomepage` org repos (only `homepage` +
  `.github`):
  https://api.github.com/repos/homarr-labs/dashboard-icons
  and
  https://api.github.com/repos/homarr-labs/dashboard-icons/git/trees/main?recursive=1
- [R3-S4] Homepage — service widget docs (parameter
  shapes, key provenance, `gitea` Forgejo compatibility
  note): `docs/widgets/services/{jellyfin,audiobookshelf,immich,paperlessngx,grafana,lidarr,radarr,sonarr,qbittorrent,gitea}.md`:
  https://raw.githubusercontent.com/gethomepage/homepage/dev/docs/widgets/services/jellyfin.md
  (and the same path for the other nine)
- [R3-S5] GitHub API — `docs/widgets/services` contents
  (165 widget docs; presence/absence per service):
  https://api.github.com/repos/gethomepage/homepage/contents/docs/widgets/services?ref=dev
- [R3-S6] Mediarium upstream — self-description (self-hosted
  media manager for movies, TV, music, ebooks and
  audiobooks) and release 4.2.2 (`ghcr.io/rdborg/mediarium`):
  https://github.com/rdborg/Mediarium
  and
  https://github.com/rdborg/Mediarium/releases/latest
- [R3-S7] Homepage — `src/utils/kubernetes/resource-helpers.js`
  (`constructedServiceFromResource`: `app` default,
  `external` only `"true"`, `ping`/`siteMonitor`/
  `statusStyle` reads) and `src/utils/config/service-helpers.js`
  (`HOMEPAGE_VAR_*` substitution only for Docker labels):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/utils/kubernetes/resource-helpers.js
  and
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/utils/config/service-helpers.js
- [R3-S8] Homepage — Settings docs, Status Style section
  (`dot`/`basic`, only beside monitor/ping/status):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/docs/configs/settings.md
- [R3-S9] jsDelivr CDN `HEAD` checks on
  `https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png/<slug>.png`
  for every resolved slug (200 `image/png`) and every
  hub-key slug tested (404) — performed live for this
  round; repo-local evidence cited inline as
  `path:line` in §3.

## Round 4 — Not Found status detection and suppression

Scope: the owner's live report — the proxy-local dashboard shows
many "Not Found" status warnings, expected because most listed
services live in other clusters. This round answers, from upstream
source at the pinned **v2.11.0** tag (verified identical to `dev`
for every file cited here, [R4-S1]–[R4-S5]), exactly what makes a
card render "Not Found", whether populating `homepageApp` for
cross-cluster services causes it, and what suppresses it. Repo
facts are cited `path:line` in this checkout
(`ad-521-feat-homepage-proxy-local`); upstream facts are cited
`[R4-S#]` against the Sources list at the end of this section.
No code or values were changed.

### TL;DR

- **Every** Kubernetes-discovered card gets a pod-status tag, by
  construction: `constructedServiceFromResource` always injects
  `app` (annotation, or the resource name as fallback) and
  `namespace`, and `Item` renders `KubernetesStatus` whenever
  `service.app && !service.external` [R4-S1][R4-S3]. There is no
  href-only discovered card.
- "Not Found" is the zero-pod result: the status API lists pods in
  the Ingress's namespace (`default` here) with
  `app.kubernetes.io/name=<app>` and returns HTTP 404
  `{status: "not found"}` on an empty list [R4-S2]; the SWR
  fetcher parses JSON without checking `res.ok`, so the 404 body
  becomes `data` and renders as an uppercase orange **NOT
  FOUND** [R4-S4][R4-S5]. "Unknown" is only the pre-fetch state;
  "Error" is only a failed fetch / 5xx.
- **`homepageApp` is not the cause.** Omitting it defaults `app`
  to the Ingress name (`<host>-ingress`, `proxy-ingress.yaml:21`);
  populating it queries the owning cluster's `nameOverride`
  instead. Both miss in proxy-local — the 14 entries without
  `homepageApp` show the same warning as the 17 cross-cluster
  entries with it. The cause is unconditional `app` injection
  plus a single-cluster pod lookup.
- **The only upstream suppression is `external: "true"`** — it
  removes the status tag entirely and touches nothing else.
  `statusStyle: basic` does not hide it (the K8s component only
  special-cases `dot`, which merely de-texts it into an orange
  dot); there is no settings-level or per-service disable flag.
- Recommendation: add `homepageExternal: "true"` to all **31**
  cross-cluster entries and drop their `homepageApp`; keep
  `homepageApp` and no `external` on the **3 residents**
  (`torrents`/`qbittorrent`, `streams`/`pinchflat`,
  `stream`/`metube`), whose pod labels genuinely match. No
  emitter, chart, or `settings.yaml` change is needed.

### 1. Current population (repo census)

`services/proxy-local/prod/values.yaml` carries **34**
`homepageEnabled` entries, **20** `homepageApp` values, and
**zero** `homepageExternal`, `homepageStatusStyle`,
`homepageSiteMonitor`, `homepagePing` or `homepagePodSelector`
(verified by grep count in this checkout). The 34 split into:

- **3 proxy-local residents** — `torrents` (`service:
  proxy-local-qbittorrent-main:8080`, `homepageApp:
  qbittorrent`), `streams` (`service: proxy-local-pinchflat:80`,
  `homepageApp: pinchflat`), `stream` (`service:
  proxy-local-metube:8081`, `homepageApp: metube`). These are
  the only entries with a `service:` backend in proxy-local.
- **31 cross-cluster entries** — all `target: <cluster>` hops.
  Of these, **17** carry a grounded `homepageApp`
  (Round 3 §3's `nameOverride` derivation) and **14** carry
  none.

All 34 render on hub Ingresses in namespace `default` with
resource names `<subDomain>-ingress`
(`proxy-ingress.yaml:21-22`), and the emitter already renders
`gethomepage.dev/app` (`:70-72`), `gethomepage.dev/external`
(`:82-84`), `gethomepage.dev/statusStyle` (`:79-81`) and
`gethomepage.dev/pod-selector` (`:94-96`) when the matching
`homepage*` value is present. The gap is population, not
emitter capability.

### 2. How Homepage decides a status — the full chain

**Discovery always sets `app` + `namespace`.**
`constructedServiceFromResource` builds every discovered
service with `app: annotation || resource.metadata.name` and
`namespace: resource.metadata.namespace`, and defaults
`external: false`; `external` becomes `true` only when the
annotation's lowercased value is exactly `"true"`; `ping`,
`siteMonitor`, `statusStyle` and `pod-selector` are copied
only when present [R4-S1]. `cleanServiceGroups` preserves
these top-level keys verbatim (its whitelist applies to
widget keys only) [R4-S6], so what discovery builds is what
the card renders.

**The card renders the K8s status tag unconditionally on
`app`.** `Item` computes `statusStyle` as per-service,
falling back to `settings.statusStyle`, then renders
`KubernetesStatus` iff `service.app && !service.external`
[R4-S3]. The sibling tags are independent and presence-gated
only: `Ping` iff `service.ping`, `SiteMonitor` iff
`service.siteMonitor`, Docker status iff `service.container`
— none of which any current entry sets. Since `app` is
always truthy for a discovered service, **all 34 cards get a
pod-status tag**, whether or not `homepageApp` was populated.

**The status API is a pod-phase check in one cluster.**
`KubernetesStatus` fetches
`/api/kubernetes/status/<namespace>/<app>[?podSelector=…]`
[R4-S5]. The handler uses `podSelector` when supplied, else
the selector `app.kubernetes.io/name=<app>`, lists pods in
that namespace, and returns 404 `{status: "not found"}` when
the list is empty; otherwise it returns `running` (all pods
`Running`/`Succeeded`), `partial` (some), or `down` (none)
based solely on `pod.status.phase` [R4-S2]. The stats API
shares the selector and 404s the same way on zero pods
[R4-S7]. There is no readiness, health, HTTP, or
cross-cluster logic anywhere in the chain.

**Why the text is "NOT FOUND", not "Unknown" or "Error".**
The app-wide SWR fetcher is `fetch(...).then(res =>
res.json())` with no `res.ok` check [R4-S4], so the 404
JSON body becomes `data`, not `error`. `KubernetesStatus`
then maps `not found` / `down` / `partial` to the raw status
string in orange, uppercased by CSS; `docker.unknown`
("Unknown") is only the pre-fetch initial state, and
`docker.error` ("Error") only the fetch-failure branch
[R4-S5][R4-S8]. The owner is therefore seeing the zero-pod
state specifically — not a transient or an API outage. (The
server also logs `no pods found with namespace=… and
labelSelector=…` per card load [R4-S2], which is the same
fact in the pod log.)

**The residents can match; nobody else can.** The vendored
app-template 5.0.1 sets pod selector labels from
`global.nameOverride` (falling back to `nameOverride`, then
chart name) [R4-S9], and all three residents carry exactly
that `nameOverride` (`charts/qbittorrent/values.yaml:8`,
`charts/metube/values.yaml:8`, umbrella `pinchflat:`
`nameOverride: "pinchflat"` at `values.yaml:941`) in
namespace `default`. Their `homepageApp` values therefore
select real pods. Every other entry's `app` — whether a
`nameOverride` from another cluster or a `<host>-ingress`
resource name — selects nothing in proxy-local.

### 3. The `app` annotation — refuting the `homepageApp` hypothesis

When `gethomepage.dev/app` is set but no pods with that
`app.kubernetes.io/name` label exist in the cluster, the UI
shows the orange **NOT FOUND** tag described above — the
annotation changes only *which* selector misses, never
*whether* one runs. The brief's hypothesis (populating
`homepageApp` for cross-cluster services causes the
warnings) is therefore **refuted**: the 14 entries with no
`homepageApp` query `app.kubernetes.io/name=<host>-ingress`
and warn identically; the 17 with it query
`app.kubernetes.io/name=<owning-cluster nameOverride>` and
warn identically. Round 3 §4 called cross-cluster `app`
"harmless but buys nothing" — that stands for discovery, but
the sharper statement is that `app` presence is not a
variable in the warning at all: the warning is produced by
the unconditional default in `resource-helpers.js`, so
omitting `homepageApp` cannot suppress it, and adding it
cannot cause it. The correct lever is `external`, below.

### 4. Suppression options, grounded

**(a) Omit `app` for non-residents — fails.** Proven in §2:
the fallback is `resource.metadata.name`, i.e.
`<host>-ingress`, which is an even worse selector than the
`nameOverride` it replaces. Omitting `homepageApp` is
neutral, not a fix.

**(b) `external: "true"` — the fix, and the only one.**
Parsing is exact: only a case-insensitive `"true"` flips
`external` from its `false` default [R4-S1]. With it, the
`Item` gate `service.app && !service.external` fails, so
`KubernetesStatus` is never rendered and the status API is
never called for that card [R4-S3]. Upstream's own test pins
exactly this: an `app`-carrying service marked `external`
renders no K8s status tag [R4-S10]. A third-party fleet
uses the same shape for off-cluster targets, commenting
that `gethomepage.dev/external` "skips the pod status: no
pods back these targets" [R4-S11]. `external` changes
nothing else found in upstream source: `href`, name, icon,
group, weight, widgets, `ping` and `siteMonitor` are
rendered by independent presence gates. One residual
caveat: the expanded stats panel below the tag is gated
only on `service.app` (not `!external`) plus
`showStats`/`statsOpen` [R4-S3]; with the current
`settings.yaml` (no `showStats`, [repo:
`charts/homepage/templates/configmap-homepage.yaml:6-8`])
and no status button to open it, `external` cards show no
stats either. If a global `showStats: true` is ever set,
`external` cards would still mount the K8s stats widget
(and 404) — keep global `showStats` off for this dashboard.

**(c) `statusStyle: basic` vs `dot` — cosmetic only, never
suppression.** `KubernetesStatus` special-cases only
`style === "dot"`: it renders a 3 px dot instead of text,
still coloured orange for `not found`/`down`/`partial`, with
the status in the `title` attribute [R4-S5]. `basic` is not
handled by the K8s component at all — it falls through to
the identical uppercase text label as the default. The
settings docs' "`basic` shows either UP or DOWN" is true
only of the `Ping` and `SiteMonitor` components, which do
branch on `style === "basic"` [R4-S12][R4-S13]; the docs'
claim that `statusStyle` covers "docker or k8s status,
site monitor and ping" overstates the K8s case. A global
`settings.yaml` `statusStyle: "dot"` would de-text all 34
cards but leave orange dots and the 404 traffic; a
per-service `dot` does the same for one card. Neither hides
the warning. Do not use `statusStyle` as the fix; if a
dot-only resident display is wanted later, set it on the
residents only.

**(d) Settings / `kubernetes.yaml` — no kill switch
exists.** `kubernetes.yaml` offers only `mode`
(`disabled`/`default`/`cluster`) and the `ingress` /
`traefik` / `gateway` discovery toggles [R4-S14]; the
current file sets `mode: cluster`, `ingress: true`,
`traefik: true`, `gateway: false`. `mode: disabled`
would disable discovery (and the kubeconfig the status
APIs need) — it kills the dashboard, not the warnings.
`settings.yaml` has no hide/disable-status option; its
only status-adjacent keys are `statusStyle` (style, §4c)
and `showStats` (expanded stats panel only) [R4-S15].
The `instance` annotation filters which *instance* sees a
service, not whether it shows a status.

**(e) Per-service disable — none exists.** The complete set
of annotation reads in `constructedServiceFromResource` is
`app`, `namespace`, `href`, `name`, `group`, `weight`,
`icon`, `description`, `external`, `pod-selector`,
`ping`, `siteMonitor`, `statusStyle` and `widget.*`
[R4-S1]. There is no `status`, `disableStatus`, or
`hideStatus` annotation. `pod-selector` is not a disable
either: any value replaces the selector, a blank string
selects **all pods in the namespace** (docs: "a useful way
to capture the resource usage of a complex application
siloed to a single namespace" [R4-S14] — here it would
falsely report the health of unrelated `default`-namespace
pods), and an impossible selector still yields NOT FOUND.
Do not use a `pod-selector` trick.

**`siteMonitor` / `ping` are not substitutes, and adding
them does not remove the K8s tag.** Both render as
separate tags alongside `KubernetesStatus` [R4-S3].
`siteMonitor` makes a server-side HEAD, falling back to
GET when the status is > 403, and never logs in behind
auth [R4-S16]; `ping` runs an ICMP probe from the server
host against a hostname [R4-S17]. Against this hub every
public `href` is auth-gated (Round 3 §4), so a public-href
monitor would measure the auth gate, not the service —
and even a working monitor leaves the NOT FOUND K8s tag in
place unless `external` is also set. If a real external
health signal is wanted later, the grounded shape is
`external: "true"` + a verified internal `siteMonitor` —
a separate chunk, not this fix.

### 5. `href` alone — no status, but only for static entries

A `services.yaml` entry with only `href` has no `app`,
`namespace`, `ping`, `siteMonitor`, `container` or
`proxmoxNode`, so `Item` renders no status tags at all
[R4-S3] — `href` alone produces no status display.
**Kubernetes discovery cannot reproduce that**: the
annotation path always injects `app` + `namespace` (§2),
so an Ingress with only `gethomepage.dev/href` (plus the
core keys) still gets a pod-status tag. `homepageHref`
alone is therefore not a suppression mechanism in this
repo's emission model.

### 6. Recommendation — concrete population for the next dev round

Values-only change in `services/proxy-local/prod/values.yaml`;
the emitter, `charts/homepage`, and `settings.yaml` need
nothing. (C04's file scope already names exactly this
file; this round's fix is the same shape.)

**Cross-cluster (31 entries): add `homepageExternal:
"true"` to every one, and drop `homepageApp` from the 17
that carry it.** With `external: true` the `app` value is
inert — the status button is never rendered, and the
stats panel is unreachable while `showStats` stays unset
(§4b) — so keeping it would only leave dead metadata that
implies a pod lookup that will never run. Dropping it also
closes the `showStats`-future hole above. The 14 entries
without `homepageApp` need only the new `external` line.
Result per card: link, icon, description and group only —
no status tag, no API call, no server-side "no pods
found" log.

**Residents (3): keep `homepageApp`, add nothing.**
`torrents`/`qbittorrent`, `streams`/`pinchflat` and
`stream`/`metube` stay non-`external` so their genuine
pod-phase status shows (`RUNNING` green when the pod is
Running). A NOT FOUND on a resident after this change is
a real fault (label/namespace mismatch or a down pod),
not noise — that distinction is the point of keeping
them. Do not add `statusStyle` to them either; default
text is the most legible resident signal.

**Everything else: untouched.** `homepage`/`start` and the
11 excluded entries keep no `homepage*` keys; no
`siteMonitor`/`ping`/`statusStyle`/`pod-selector` is
added anywhere in this fix; `settings.yaml` keeps no
`statusStyle`/`showStats` and `kubernetes.yaml` keeps
`mode: cluster` + `ingress`/`traefik` on, `gateway` off.

**Validation the next dev round should run:** `helm lint
services/proxy-local/prod`; `helm template` hub render
with `grep -c 'gethomepage.dev/external'` == 31 and
`grep -c 'gethomepage.dev/app'` == 3 (residents only);
then the live read-back: 31 cards show no status tag and
the 3 residents show `RUNNING` (or a genuine
`DOWN`/`PARTIAL`).

### Contradictions and how to weigh them

- **Owner hypothesis vs source (§3):** "`homepageApp` causes
  the warnings" is refuted by the fallback in
  `resource-helpers.js` — omission and population warn
  identically. Trust the code over the hypothesis; Round 3
  §4's "harmless but buys nothing" is compatible, but this
  round sharpens it: `app` is not a variable in the warning
  at all.
- **C04 review's "omitting `app` is a grounded omission":**
  true as a population-completeness claim, but it did not
  notice (and this round corrects) that omission does not
  suppress the status tag — the default re-injects `app`.
  Do not cite the C04 review as evidence that the current
  population is status-clean.
- **Settings docs vs `KubernetesStatus` (§4c):** the docs
  describe `basic` as UP/DOWN and claim `statusStyle`
  covers K8s status; the component handles only `dot`.
  Trust the component.
- **`external` semantics:** upstream documents no
  `external` annotation in the Kubernetes docs page; its
  meaning is established by code alone (parse rule +
  `Item` gate + the upstream test) [R4-S1][R4-S3][R4-S10].
  That is sufficient — the gate is unambiguous — but the
  next dev should still verify the rendered annotation is
  the exact string `"true"` (any other value parses to
  `false`).

### Implications for the plan

1. The next chunk is values-only: 31 `homepageExternal:
   "true"` additions + 17 `homepageApp` deletions in
   `services/proxy-local/prod/values.yaml`. No emitter,
   chart, RBAC, or settings work; the acceptance census is
   `external` == 31 and `app` == 3 in the hub render.
2. Resident status becomes a diagnostic signal again:
   after this fix, a NOT FOUND can only be one of the 3
   residents, i.e. a real pod problem. Do not re-add
   `external` to a resident to silence it.
3. Do not promise `siteMonitor`/`ping` health for
   cross-cluster cards in this ticket — they are additive
   tags, not replacements, and no unauthenticated internal
   URL is grounded for them (Round 3 §4, §6 open Q1–Q2).
   The `streams` `/healthcheck` candidate remains a
   separate, live-verified follow-up.
4. Keep global `showStats` off permanently for this
   dashboard unless a future round re-checks the
   `external`-stats-panel caveat in §4b.

### Open questions

1. Live read-back (next dev/deploy leg, not research):
   do the 3 residents render `RUNNING` after the fix?
   (Proved by label derivation, §2, but not yet observed
   on the live dashboard.)
2. `streams` monitor: does the internal `/healthcheck`
   URL return 200 unauthenticated from the Homepage pod?
   (Round 3 open Q1 — only if a resident monitor is ever
   wanted.)
3. Should the 31 cross-cluster cards stay link-only
   forever, or does the owner want a hub-edge health
   signal (e.g. `external` + `siteMonitor` on the public
   host) as a later chunk?

### Sources

- [R4-S1] Homepage — `src/utils/kubernetes/resource-helpers.js`
  at tag `v2.11.0` (`constructedServiceFromResource`: `app`
  fallback to resource name, `namespace`, `external`
  only `"true"`, `ping`/`siteMonitor`/`statusStyle`/
  `pod-selector` reads):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/utils/kubernetes/resource-helpers.js
- [R4-S2] Homepage — `src/pages/api/kubernetes/status/[...service].js`
  (label selector, `app.kubernetes.io/name`, 404
  `{status: "not found"}` on zero pods, phase-only
  `running`/`partial`/`down`):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/pages/api/kubernetes/status/%5B...service%5D.js
- [R4-S3] Homepage — `src/components/services/item.jsx` at
  tag `v2.11.0` (`service.app && !service.external` gate,
  per-service `statusStyle` fallback, presence-gated
  `ping`/`siteMonitor`/`container` tags, stats panel
  gated only on `service.app`):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/components/services/item.jsx
- [R4-S4] Homepage — `src/pages/_app.jsx` (SWR fetcher
  `fetch(...).then(res => res.json())`, no `res.ok`
  check):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/pages/_app.jsx
- [R4-S5] Homepage — `src/components/services/kubernetes-status.jsx`
  at tag `v2.11.0` (fetch URL, `docker.unknown` initial,
  `docker.error` branch, `not found`/`down`/`partial`
  orange text, `dot` only special case):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/components/services/kubernetes-status.jsx
- [R4-S6] Homepage — `src/utils/config/service-helpers.js`
  (`cleanServiceGroups` spread-preserves top-level keys;
  widget whitelist only):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/utils/config/service-helpers.js
- [R4-S7] Homepage — `src/pages/api/kubernetes/stats/[...service].js`
  (same selector, 404 on zero pods):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/pages/api/kubernetes/stats/%5B...service%5D.js
- [R4-S8] Homepage — `public/locales/en/common.json`
  (`docker.unknown` = "Unknown", `docker.error` =
  "Error", `docker.not_found` = "Not Found"):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/public/locales/en/common.json
- [R4-S9] bjw-s app-template 5.0.1 (vendored
  `services/proxy-local/prod/charts/app-template-5.0.1.tgz`):
  `templates/lib/metadata/_selectorLabels.tpl`
  (`app.kubernetes.io/name` from
  `bjw-s.common.lib.chart.names.name`) and
  `templates/lib/chart/_names.tpl` (name = `global.nameOverride`
  || `nameOverride` || chart name) — extracted and read
  locally for this round.
- [R4-S10] Homepage — `src/components/services/item.test.jsx`
  ("does not render the app status tag when the service is
  marked external"):
  https://github.com/gethomepage/homepage/blob/dev/src/components/services/item.test.jsx
- [R4-S11] Third-party precedent only (not upstream):
  Tanguille/cluster — `gethomepage.dev/external: "true"`
  with comment "skips the pod status: no pods back these
  targets":
  https://github.com/Tanguille/cluster/blob/main/kubernetes/apps/network/external-service/resourceset-http.yaml
- [R4-S12] Homepage — `src/components/services/ping.jsx`
  (`style === "basic"` → UP/DOWN text; `dot` branch):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/components/services/ping.jsx
- [R4-S13] Homepage — `src/components/services/site-monitor.jsx`
  (`style === "basic"` → UP/DOWN text; `> 403` handling):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/components/services/site-monitor.jsx
- [R4-S14] Homepage — Kubernetes docs (`mode` /
  `ingress` / `traefik` / `gateway` only; blank
  `pod-selector` selects all pods in the namespace):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/docs/configs/kubernetes.md
- [R4-S15] Homepage — Settings docs (`statusStyle`,
  `showStats` — no hide/disable-status option):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/docs/configs/settings.md
- [R4-S16] Homepage — `src/pages/api/siteMonitor.js`
  (HEAD, GET fallback when status > 403):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/pages/api/siteMonitor.js
- [R4-S17] Homepage — `src/pages/api/ping.js` (ICMP
  `ping.probe` on the hostname):
  https://raw.githubusercontent.com/gethomepage/homepage/dev/src/pages/api/ping.js
- [R4-S18] Repo-local: `services/proxy-local/prod/templates/proxy/proxy-ingress.yaml`
  (Ingress name `{{ $subDomain }}-ingress`, namespace
  default, `homepageApp`/`homepageExternal` emitter gates),
  `services/proxy-local/prod/values.yaml` (34 / 20 census,
  resident `service:` backends, `pinchflat` `nameOverride`),
  `charts/qbittorrent/values.yaml:8` and
  `charts/metube/values.yaml:8` (`nameOverride`),
  `charts/homepage/templates/configmap-homepage.yaml`
  (current `settings.yaml` / `kubernetes.yaml`).

## Round 5 — Group ordering

Scope: the owner's live report — dashboard groups were
reassigned (`homepageGroup` + `homepageWeight` in
`services/proxy-local/prod/values.yaml`) and services
*within* groups reordered, but the CATEGORY (group) order
on the rendered page did not change. This round answers,
from upstream source at the pinned **v2.11.0** tag
(`charts/homepage/values.yaml:32`), how Homepage orders
groups, whether any supported control exists, and what
change lands the owner's order
(Players, Apps, Budgets, Infra, Farm, Videos, Music,
Downloads). Repo facts are cited `path:line` in this
checkout (`ad-521-feat-homepage-proxy-local`); upstream
facts are cited `[R5-S#]` against the Sources list at the
end of this section. No code or values were changed.

### TL;DR

- Groups are **not** sorted by group name, by lowest
  member weight, or by anything in `settings.yaml` by
  default. With no `layout` block (the current chart
  renders only `title` + `background`,
  `charts/homepage/templates/configmap-homepage.yaml:6-8`),
  groups render in **first-appearance order** in the
  Kubernetes Ingress list Homepage receives — a stable
  order unrelated to `gethomepage.dev/weight`. That is
  why the owner's weight reorder moved services inside
  groups and left categories untouched.
- `weight` is a **service-only** sort, applied inside
  each group only (`weight` ascending, then `name`
  `localeCompare`). There is no group weight, no
  `gethomepage.dev/group-weight` annotation, and no
  per-group weight read anywhere upstream.
- The **only** supported group-order control is
  `settings.yaml` `layout:` — an ordered list of exact
  group names. Listed groups render first, in layout
  order; any unlisted group falls after them in
  first-appearance order. All 8 groups must be listed
  to pin the full order.
- Fix is one block in the chart's rendered
  `settings.yaml` (`configmap-homepage.yaml`): add
  `layout:` with the 8 groups in owner order. **No**
  change to `services/proxy-local/prod/values.yaml` —
  the current `homepageGroup`/`homepageWeight` values
  already encode the desired membership and intra-group
  order.

### 1. How groups are ordered on the rendered page

**Discovery groups by first appearance — no sort.**
`servicesFromKubernetes()` in
`src/utils/config/service-helpers.js` lists Ingresses,
Traefik IngressRoutes and HttpRoutes, then reduces the
discovered services into groups with
`groups.find(g => g.name === serverService.group)`,
pushing a new group only when the name is first seen
[R5-S1]. `listIngress()` returns
`listIngressForAllNamespaces()` `.items` verbatim —
no sort, no reordering [R5-S2]. `Promise.all` preserves
resource order, so the group array's order is exactly
the first appearance of each `gethomepage.dev/group` in
that list (Ingresses first, then Traefik, then
HttpRoutes).

**Merging preserves that order; only services sort.**
`servicesResponse()` in `src/utils/config/api-response.js`
builds `mergedGroupsNames` as a `Set` in the fixed
sequence Docker → Kubernetes → configured
[R5-S4]. With no `settings.layout`, every merged group
goes to `unsortedGroups` in that sequence and the
result is `[...sortedGroups, ...unsortedGroups]` —
i.e. discovery order, unsorted. The only sort in the
file, `compareServices` (weight, then name), is called
on `mergedGroup.services` alone, never on the groups
array [R5-S4]. `cleanServiceGroups` likewise parses
`weight` per service only [R5-S1].

**The frontend does not re-sort either.** `index.jsx`
renders `layoutGroups` (from `Object.keys(settings.layout)`)
first, then `serviceGroups` — the groups whose name is
absent from `layout` — in API order, filtered only by
tab [R5-S8]. `group.jsx` renders `group.name` verbatim
and `list.jsx` maps `services` in array order
[R5-S8][R5-S9]. Upstream's own Kubernetes docs concede
"there currently is no rigid ordering to discovered
services" [R5-S7].

**What this means on this dashboard, concretely.** A
live read in this round (`readonly-proxy-local-kubernetes`
`resources_list`, `networking.k8s.io/v1` Ingress,
namespace `default`) returned Ingresses alphabetical by
`metadata.name` (`<subDomain>-ingress`,
`proxy-ingress.yaml:21`). Filtering to the 34
`homepageEnabled` entries in that order, first-appearance
group order is:

1. **Players** — `audiobook-player-ingress`
2. **Videos** — `audiomuse-ingress`
3. **Music** — `betanin-ingress`
4. **Apps** — `boards-ingress`
5. **Budgets** — `bri-budget-ingress`
6. **Infra** — `draw-ingress`
7. **Farm** — `edms-ingress`
8. **Downloads** — `torrents-ingress`

This is neither alphabetical by group name (that would
be Apps, Budgets, Downloads, Farm, Infra, Music,
Players, Videos) nor the owner's weight order. It is
stable only because the same API list order recurs; the
Kubernetes API makes no ordering guarantee and Homepage
performs no sort to stabilise it. The owner's report —
categories unchanged after a weight reorder — is exactly
what this pipeline predicts.

### 2. The supported control: `settings.yaml` `layout:`

The Settings docs state it directly: "Groups will sort
based on the order in the layout block" [R5-S6]. The
code agrees, at both layers:

- **Server:** when `definedLayouts` (`Object.keys(initialSettings.layout)`)
  exists, `servicesResponse()` places each merged group
  at `sortedGroups[layoutIndex]` if its name is in the
  layout, otherwise in `unsortedGroups` appended after
  the sorted block [R5-S4]. A partial layout therefore
  pins only the listed groups, in layout order, and
  leaves the rest in first-appearance order.
- **Client:** `layoutGroups` is built from
  `Object.keys(settings.layout)` in order and rendered
  before all non-layout `serviceGroups` [R5-S8].

`getSettings()` parses `settings.yaml` as plain YAML
and only converts the legacy array form of `layout`
into a mapping, preserving entry order [R5-S5]. There
is **no settings schema** — `api/validate.js` checks
only that the YAML parses [R5-S12] — so `layout` keys
are free-form group names, matched case-sensitively
(`findIndex(layout => layout === group.name)`).

**No other control exists.** The full annotation read
set in `constructedServiceFromResource` is per-service
only (`group`, `weight`, `name`, `icon`, …) — `weight`
defaults to `"0"` per service and no group-level field
is read [R5-S3]. The emitter likewise emits only
`gethomepage.dev/group` and `gethomepage.dev/weight`
(`proxy-ingress.yaml:49-63`); there is no group-weight
key to populate. The Docker docs' `weight` ordering
(default `0` for discovered, name tie-break) is the
same service-only rule [R5-S10]. The `1. Players`
prefix trick does not work either: it changes only the
rendered header text (`group.jsx` prints `group.name`
verbatim), first-appearance order is still keyed on the
Ingress list, and a later `layout:` would have to use
the prefixed names exactly. Do not rename groups.

### 3. The min-weight hypothesis is false — disproved twice

**By source:** `compareServices` is invoked once, on
`mergedGroup.services` [R5-S4]. Nothing computes a
group's minimum, first, or average weight, and the
groups array is never passed to any comparator.

**By the live population:** the current weights already
encode the owner's group order as non-overlapping
ranges — Players `10`–`40` (`player` `10`,
`values.yaml:174`; `library` `40`, `:548`), Apps
`50`–`110` (`pictures` `50`, `:204`; `paste` `110`,
`:392`), Budgets `120`–`140` (`budget` `120`, `:369`;
`wuulf-budget` `140`, `:357`), Infra `150`–`190`
(`graphs` `150`, `:255`; `ssh` `190`, `:664`), Farm
`200`–`230` (`edms` `200`, `:311`; `forms` `230`,
`:123`), Videos `240`–`310` (`shows` `240`, `:499`;
`audiomuse` `310`, `:489`), Music `320`–`330`
(`music` `320`, `:455`; `betanin` `330`, `:465`),
Downloads `340` (`torrents`, `:418`). If groups sorted
by lowest member weight, the rendered order would
already be exactly the owner's order. It is not (§1).
Weights only reordered services *inside* each group —
e.g. Videos: `shows` (`240`) before `audiomuse`
(`310`) despite `audiomuse-ingress` preceding
`shows-ingress` in the API list. No weight assignment
can fix group order; do not re-tune weights for this
purpose. Keep them as-is — they are the correct
intra-group mechanism.

### 4. Recommendation — one block, in the chart

`settings.yaml` is rendered by the chart, not fed from
values: `charts/homepage/templates/configmap-homepage.yaml`
is the only place `settings.yaml` is produced, and no
values key feeds it (grep of `charts/homepage` for
`settings.yaml`/`layout` finds only the mount at
`values.yaml:119-120` and the template block). The fix
is therefore **chart-template-only**, not values-only:

In `charts/homepage/templates/configmap-homepage.yaml`,
extend the `settings.yaml` block (currently lines 6-8,
`title` + `background` only) with:

```yaml
  settings.yaml: |
    title: Homepage
    background: https://unsplash.com/photos/SrASYZZpywj/download?force=true
    layout:
      Players:
      Apps:
      Budgets:
      Infra:
      Farm:
      Videos:
      Music:
      Downloads:
```

Notes on the shape:

- The 8 keys are the exact live group names
  (`homepageGroup` values), case-sensitive — `Videos`,
  not `Video` (Round 3's shorthand; the live values use
  `Videos`, e.g. `values.yaml:485`). Bare (null) values
  are safe: `convertLayoutGroupToGroup` guards on the
  value being present, and the client reads
  `layout?.header`/`?.tab` optionally [R5-S4][R5-S8].
  The list form shown in the docs' Sorting example
  (`layout:` then `- Players:` …) is also accepted —
  `getSettings()` converts it to a mapping in order
  [R5-S5] — but the mapping form above is preferred.
- All 8 must be present. Listing only, say, `Players`
  would pin Players first and leave the other seven in
  first-appearance order (Videos, Music, Apps, …).
- No change to `services/proxy-local/prod/values.yaml`
  (groups/weights are already correct), no emitter
  change, no `kubernetes.yaml` change. The controller
  already carries `reloader.stakater.com/auto: "true"`
  (`charts/homepage/values.yaml:14-15`), so the
  ConfigMap change restarts the pod on ArgoCD sync and
  the in-memory dashboard cache is rebuilt.
- Adjacent, not part of this fix: `library` currently
  sits in **Players** (`homepageGroup: "Players"`,
  weight `40`, `values.yaml:545-548`), so Downloads
  renders as a single `Torrents` card. If the owner
  intended `library` in Downloads (Round 3 §1), that is
  a membership change (`homepageGroup` + `homepageWeight`)
  to decide separately — the `layout:` block above
  orders groups only.

**Validation the next dev round should run:**
`helm lint charts/homepage` and
`helm template charts/homepage` with a grep proving
the rendered `settings.yaml` carries `layout:` with the
8 names in the order above; then the live read-back:
`/api/services` (or the rendered page) shows groups in
exactly Players, Apps, Budgets, Infra, Farm, Videos,
Music, Downloads order, with intra-group order still
by weight (e.g. Videos starts `Shows`, ends
`Audiomuse`).

### Contradictions and how to weigh them

- **Owner's weight model vs source:** the implicit
  "weight orders groups too" model is refuted both by
  the single `compareServices` call site and by the
  live counterexample in §3. Trust the code; the
  weights were never a group mechanism.
- **"Alphabetical" vs first-appearance:** the live
  Ingress list happens to be alphabetical by
  `metadata.name`, which can look like alphabetical
  group sorting. It is not: groups follow first
  appearance of their *first Ingress by name*, which
  produces Players → Videos → Music → … — a
  subdomain-name accident, not a group-name sort.
- **Discussion #2946's bot answer vs code:** the bot
  answer ("use `layout`") [R5-S11] is corroborated by
  the docs and by both code layers above; cite the
  code, not the bot.

### Implications for the plan

1. The next chunk is a **one-block chart edit** in
   `charts/homepage/templates/configmap-homepage.yaml`
   (§4). No values, emitter, or research rework.
2. Do not re-tune `homepageWeight` values to chase
   group order, and do not add a group-weight
   annotation or rename groups with numeric prefixes —
   none of those mechanisms exist.
3. Any future group added to the population must also
   be added to the `layout:` block, or it will fall
   after all listed groups in first-appearance order.

### Open questions

1. Live read-back (next dev/deploy leg, not research):
   does the rendered page show the 8 groups in layout
   order after the ConfigMap change + pod restart?
2. Membership only: does `library` belong in Players
   (current, weight `40`) or Downloads (Round 3
   grouping)? Decide separately from ordering.

### Sources

- [R5-S1] Homepage — `src/utils/config/service-helpers.js`
  at tag `v2.11.0` (`servicesFromKubernetes` first-appearance
  `find`/`push` reduce, no group sort; `cleanServiceGroups`
  per-service weight parse):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/utils/config/service-helpers.js
- [R5-S2] Homepage — `src/utils/kubernetes/ingress-list.js`
  at tag `v2.11.0` (`listIngressForAllNamespaces` `.items`
  returned verbatim, no sort):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/utils/kubernetes/ingress-list.js
- [R5-S3] Homepage — `src/utils/kubernetes/resource-helpers.js`
  at tag `v2.11.0` (`constructedServiceFromResource`:
  per-service `group`/`weight` only, weight default `"0"`,
  no group-level field):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/utils/kubernetes/resource-helpers.js
- [R5-S4] Homepage — `src/utils/config/api-response.js`
  at tag `v2.11.0` (`compareServices` on `mergedGroup.services`
  only; `servicesResponse` `mergedGroupsNames` Docker →
  Kubernetes → configured, `sortedGroups[layoutIndex]` /
  `unsortedGroups`, `convertLayoutGroupToGroup`):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/utils/config/api-response.js
- [R5-S5] Homepage — `src/utils/config/config.js`
  at tag `v2.11.0` (`getSettings`: YAML parse only, array
  `layout` converted to mapping in order; no schema):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/utils/config/config.js
- [R5-S6] Homepage — Settings docs, Layout and Sorting
  sections ("Groups will sort based on the order in the
  layout block"):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/docs/configs/settings.md
- [R5-S7] Homepage — Kubernetes docs, Caveats ("no rigid
  ordering to discovered services") and `gethomepage.dev/weight`
  per-service annotation:
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/docs/configs/kubernetes.md
- [R5-S8] Homepage — `src/pages/index.jsx` at tag
  `v2.11.0` (`layoutGroups` from `Object.keys(settings.layout)`
  rendered first; `serviceGroups` residual in API order)
  and `src/components/services/group.jsx` (renders
  `group.name` verbatim, no sort):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/pages/index.jsx
  and
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/components/services/group.jsx
- [R5-S9] Homepage — `src/components/services/list.jsx`
  at tag `v2.11.0` (maps `services` in array order):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/components/services/list.jsx
- [R5-S10] Homepage — Docker docs, Ordering section
  (service-only `weight`; default `0` for discovered,
  name tie-break):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/docs/configs/docker.md
- [R5-S11] Homepage discussion #2946 "Change order of
  auto-discovered groups" (corroboration only — bot
  answer pointing at `layout`; the code above governs):
  https://github.com/gethomepage/homepage/discussions/2946
- [R5-S12] Homepage — `src/pages/api/validate.js`
  at tag `v2.11.0` (YAML-parse check only, no settings
  schema):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/pages/api/validate.js
- [R5-S13] Repo-local: `charts/homepage/values.yaml:32`
  (image pin `v2.11.0`), `charts/homepage/templates/configmap-homepage.yaml:6-8`
  (current `settings.yaml`: no `layout`), `charts/homepage/values.yaml:14-15`
  (`reloader` auto annotation) and `:119-120` (settings
  subPath mount), `services/proxy-local/prod/templates/proxy/proxy-ingress.yaml:21`
  (Ingress name) and `:49-63` (`group`/`weight` emitter),
  `services/proxy-local/prod/values.yaml` (34 entries,
  weight ranges cited in §3), and a live
  `readonly-proxy-local-kubernetes` `resources_list`
  read of `networking.k8s.io/v1` Ingresses in namespace
  `default` (alphabetical by `metadata.name`, used for
  the §1 first-appearance derivation).

## Round 6 — Search field and bookmarks piping

Scope: two owner corrections on this checkout
(`ad-521-feat-homepage-proxy-local`). (A) SearXNG as a
search *field* on the Homepage dashboard, not an icon
card — how Homepage supports a search field, and the
exact minimal change querying the lab's SearXNG
instance. (B) Karakeep/bookmarks piping on proxy-local —
exactly what is missing for `bookmarks.<domain>` on the
public edge, and whether the hub entry needs any
middleware/SSO shape beyond its current form. Repo
facts are cited `path:line`; upstream facts are cited
`[R6-S#]` against the Sources list at the end of this
section. No code or values were changed.

### TL;DR

- **(A) Homepage does support an external search field —
  but not via `settings.yaml`.** There is no top-level
  `search:` / `searchProvider` key in `settings.yaml` at
  v2.11.0. The field is an **info widget** (`search`) in
  **`widgets.yaml`**, with `provider: custom` and a
  `url:` ending in `?q=`. It renders in the top widget
  area (right-aligned) and submits client-side. One
  `widgets.yaml` entry also feeds Quick Launch, which
  inherits the widget provider when `quicklaunch` sets
  none. The current chart renders `widgets.yaml: []`
  (`charts/homepage/templates/configmap-homepage.yaml:27-28`),
  so the fix is one block in that ConfigMap template.
- **(A) The lab's SearXNG host exists, but is not
  publicly exposed.** `services/gpu/prod/values.yaml:611-614`
  serves `searxng.<domain>` → `gpu-searxng:8080`, and the
  hub alias exists (`services/proxy-local/prod/values.yaml:170-179`,
  `target: searxng`). `services/proxy-remote/prod/values.yaml`
  has **no `searxng` entry at all**, so the public edge
  has no router for it — LAN/split-horizon access works,
  internet access does not. Since the search field opens
  the URL in the browser, external users need the same
  one-entry proxy-remote addition as bookmarks.
- **(B) Bookmarks piping is missing exactly one thing:
  the proxy-remote edge entry.** The hub entry
  (`services/proxy-local/prod/values.yaml:418-427`,
  `target: bookmarks`) and the home ingress
  (`services/home/prod/values.yaml:207-212`,
  `bookmarks` → `home-karakeep-app:3000`) both exist and
  are complete. `services/proxy-remote/prod/values.yaml`
  has **no `bookmarks` entry**, so the public edge has
  no Ingress for the host; adding the two-line entry
  publishes it immediately (cert minted by
  ingress-shim, Round 2 §4).
- **(B) The hub entry needs no `middlewares` or
  `ssoRedirectPath`.** With neither set it already gets
  the default hub chain — crowdsec + Keycloak `userAuth`
  on both the public Ingress and the LAN IngressRoute —
  which is the established shape for home apps with
  their own auth (`pictaria`/`edms`/`training`/`erp`).
  Karakeep redirects unauthenticated users to `/signin`
  (never 403), so the `ssoRedirectPath` 403-bounce
  cannot fire for it, and its `NEXTAUTH_URL` is
  `karakeep.<domain>`, not `bookmarks.<domain>` — an
  `ssoRedirectPath` on the bookmarks host would
  mismatch the registered callback host. Keep the
  default chain; Karakeep's own OIDC is the second
  layer.

### 1. (A) How Homepage supports a search field

#### 1.1 No `settings.yaml` search key

The complete `docs/configs/settings.md` at tag
`v2.11.0` contains **no `search:` and no
`searchProvider` key** [R6-S1]. The only search-adjacent
settings are `quicklaunch:` (type-to-search, §1.3) and
`disableIndexing:` (search-engine indexing). A
`search:` block added to `settings.yaml` would be
parsed as free-form YAML and ignored — there is no
settings schema to reject it and no code reads it.
Do not put the search field in `settings.yaml`.

#### 1.2 The search info widget (`widgets.yaml`)

The Search widget is documented as an info widget:
"add a search bar to your top widget area that can
search using Google, Duckduckgo, Bing, Baidu, Brave or
any other custom provider that supports the basic
`?q=` search query param" [R6-S2]. Info widgets are
defined in `widgets.yaml`, rendered in order in the
top-of-page widget area, with `search` right-aligned
among weather/datetime [R6-S3][R6-S4].

The source confirms the shape and the submission
mechanism at v2.11.0 [R6-S5]:

- `searchProviders` has exactly five built-ins
  (`google`, `duckduckgo`, `bing`, `baidu`, `brave`)
  plus `custom`, whose entry is `url: false` — a
  `custom` provider therefore **requires** the
  `url` option, and uses `options.url` directly.
- `doSearch()` does `window.open(url + encodeURIComponent(query), options.target || "_blank")`
  — a **pure client-side navigation**. Homepage
  proxies nothing for the main search; the browser
  goes straight to the provider URL. Only *suggestions*
  go through Homepage's server (`/api/search/searchSuggestion`,
  §1.4).
- Options: `provider` (string, or a list for the
  provider dropdown — `custom` excluded from lists),
  `url`, `target` (`_self`/`_blank`/`_parent`/`_top`),
  `focus` (autofocus on load), `showSearchSuggestions`
  (default false), `suggestionUrl` (optional).

`widgetsFromConfig()` parses `widgets.yaml` as a list
of single-key objects (`- search: {...}`) into
`{type, options}` [R6-S6]. The chart already mounts
`widgets.yaml` read-only via `subPath`
(`charts/homepage/values.yaml:131-133`) from the
`homepage-config` ConfigMap whose current content is
an empty list (`configmap-homepage.yaml:27-28`).

#### 1.3 Quick Launch inherits the widget — one entry covers both

`quicklaunch:` in `settings.yaml` is a separate
type-to-search overlay (start typing on the page) [R6-S1].
Its provider resolution, in order [R6-S7]:

1. `settings.quicklaunch.provider === "custom"` with a
   `url` → use quicklaunch settings directly;
2. a named `quicklaunch.provider` → that built-in;
3. **otherwise, fall back to the search widget** — a
   `custom` widget's `options` are used as-is (and
   `showSearchSuggestions` is inherited from the
   widget when quicklaunch does not set it).

So adding the `widgets.yaml` search entry alone gives
the header search bar **and** Quick Launch internet
search against the same SearXNG instance. A duplicate
`quicklaunch: {provider: custom, url: ..., ...}` block
in `settings.yaml` is redundant — only add it if the
owner wants quicklaunch-only tweaks
(`hideInternetSearch`, `searchDescriptions`, …).
The `searchSuggestion` API likewise resolves a
`Custom` provider from `widgets.yaml` first, and only
falls back to quicklaunch settings when no search
widget exists [R6-S8].

#### 1.4 SearXNG URL shape: `/search?q=` and `/autocompleter?q=`

SearXNG's documented API is `GET /` and `GET /search`
with a required `q` parameter [R6-S9]. The lab's
settings (`charts/searxng/templates/secret-searxng.yaml:28-38`)
use `use_default_settings: true` and enable `html`
and `json` formats; no `search.autocomplete` override
is set, so the upstream default autocomplete backend
applies. The `/autocompleter` route reads only `q`
and returns an OpenSearch-shaped
`[prefix, [results], [], [], relevances]` payload
when the request carries no `X-Requested-With`
header [R6-S10]. Homepage's server-side suggestion
proxy (`cachedRequest`) sends only `User-Agent` and
`Accept` headers — no `X-Requested-With` [R6-S11] —
so the 5-tuple shape is exactly what the client
consumes (`[0]` query, `[1]` suggestions). The
`?type=list` form used in one upstream discussion
[R6-S12] is not a SearXNG parameter and is ignored;
use plain `?q=`. Suggestions are best-effort: a
failure degrades silently to no suggestions and the
main search still works client-side. Note the
suggestion fetch is made **server-side by the
Homepage pod**, so `searxng.<domain>` must resolve
from the proxy-local cluster (split-horizon/mesh
DNS, the same mechanism the hub ExternalName hop
uses) — a live check is owed if
`showSearchSuggestions: true` is set.

#### 1.5 The exact minimal change

In `charts/homepage/templates/configmap-homepage.yaml`,
replace the empty `widgets.yaml` block (currently
lines 27-28) with:

```yaml
  widgets.yaml: |
    - search:
        provider: custom
        url: https://searxng.{{ .Values.domain }}/search?q=
        target: _blank
        suggestionUrl: https://searxng.{{ .Values.domain }}/autocompleter?q=
        showSearchSuggestions: true
```

Notes:

- The chart template is a Helm template in the chart
  root (`.Values.domain` is the appset-injected
  top-level value, as used by the sibling
  `configmap-homepage-env.yaml`); the current
  `configmap-homepage.yaml` happens to use no
  templating, so the dev should render-verify the
  `{{ .Values.domain }}` form. If the dev prefers to
  keep this file literal, the hub's hardcoded
  `https://searxng.spencerslab.com/` precedent
  (`services/proxy-local/prod/values.yaml:177`) is
  equally acceptable.
- `target: _blank` follows the docs' custom example
  and keeps the dashboard open; `_self` (used in
  discussion #5847) also works. Not load-bearing.
- `focus: true` is omitted on purpose: it steals
  focus on every page load.
- **No `settings.yaml` change, no emitter change, no
  chart code change.** The controller already
  carries `reloader.stakater.com/auto: "true"`
  (`charts/homepage/values.yaml:14-15`), so the
  ConfigMap edit restarts the pod on sync.
- **The existing SearXNG icon card is a separate
  decision.** The search field does not remove it.
  If the owner wants the field *instead of* the
  card, delete the `homepage*` keys from the
  `searxng` entry in
  `services/proxy-local/prod/values.yaml:170-179`
  (keeping `target: searxng` — routing is unchanged;
  the emitter simply stops annotating the Ingress).
  Keeping both is harmless: the card is a link to
  the SearXNG home page.

#### 1.6 Public exposure of `searxng.<domain>`

- Owning cluster: `services/gpu/prod/values.yaml:611-614`
  — `searxng: {serviceName: searxng, service:
  gpu-searxng, port: 8080}`. The gpu
  `generic-ingress.yaml` second Ingress (gated on
  `serviceName`, lines 40-137) renders the public
  host `searxng.<domain>` → `gpu-searxng:8080` with
  `wildcard-cert`.
- Hub: `services/proxy-local/prod/values.yaml:167-179`
  — `searxng: {target: searxng, ...}` with no
  `middlewares`/`ssoRedirectPath`, i.e. the default
  crowdsec + `userAuth` chain (same template rules
  as §2). The hub `ExternalName` is
  `searxng.<domain>:443` (`proxy-service.yaml:13`)
  and external-dns publishes the public CNAME to
  `proxy-remote.<domain>`.
- **Edge: absent.** A grep for `searxng` in
  `services/proxy-remote/` returns nothing. The
  edge template renders only map entries in
  `proxy.subdomains` (`proxy-ingress.yaml:1,6`), so
  there is no router (and no shim-minted
  `searxng-cert`) for the host on the public edge.
  LAN clients reach it via split-horizon DNS to
  the gpu traefik; internet clients hit
  `proxy-remote` and get no route. Because the
  search field navigates the **browser** to
  `https://searxng.<domain>/search?q=...`, external
  users need this entry; LAN-only use does not.

Exact addition, if public exposure is wanted (same
shape as every other edge entry; edge default is
geoblock + redirect-to-https, no `middlewares`
needed):

```yaml
    searxng:
      enabled: true
```

in `services/proxy-remote/prod/values.yaml` under
`proxy.subdomains`. It publishes immediately on
ArgoCD sync and the shim mints `searxng-cert`
(HTTP-01, Round 2 §4). The hub `userAuth` chain
still gates the results page — the search box is
only reachable on an authenticated dashboard, and
the host-only hub cookie (Round 2 §2) means the
searxng host re-runs the hub OIDC flow silently
inside a live Keycloak SSO session.

### 2. (B) Karakeep/bookmarks piping

#### 2.1 Census: hub and home present, edge missing

**Hub — present and complete.**
`services/proxy-local/prod/values.yaml:415-427`:

```yaml
    bookmarks:
      homepageEnabled: "true"
      homepageGroup: "Apps"
      homepageName: "Bookmarks"
      homepageDescription: "Karakeep bookmark manager"
      homepageIcon: "karakeep.png"
      homepageWeight: "120"
      homepageHref: "https://bookmarks.spencerslab.com/"
      homepageExternal: "true"
      target: bookmarks
```

No `middlewares`, no `ssoRedirectPath`. The templates
then give it, with no further input:

- `proxy-service.yaml:2-15` — `bookmarks-service`
  `ExternalName` → `bookmarks.<domain>:443`
  (`externalName: "{{ $config.target | default
  $name }}.{{ $.Values.domain }}"`).
- `proxy-ingress.yaml:36-40` — public Ingress chain
  `entrypoint + userAuth` (crowdsec +
  `kube-system-oidc-keycloak@kubernetescrd`); plus
  the external-dns label and
  `target: proxy-remote.<domain>` (lines 42-44,
  108-109), which publishes the public CNAME.
- `proxy-ingress-local.yaml:61-63` — LAN
  `IngressRoute` (priority 100, ClientIP-gated)
  with the same `entrypoint + userAuth` chain.

**Home — present and complete.**
`services/home/prod/values.yaml:207-212`:

```yaml
    bookmarks:
      service: home-karakeep-app
      port: 3000
    karakeep:
      service: home-karakeep-app
      port: 3000
```

Neither entry sets `serviceName` or `middlewares`,
so `services/home/prod/templates/generic-ingress.yaml`
renders the first Ingress only: host
`<key>.<domain>`, `wildcard-cert`, backend
`home-karakeep-app:3000` (lines 1-53). The home
traefik therefore serves both `bookmarks.<domain>`
and `karakeep.<domain>`; no home change is needed
for the bookmarks host to reach the app.

**Edge — the one gap.** `services/proxy-remote/prod/values.yaml`
(`proxy.subdomains`, lines 21-115) contains no
`bookmarks` key — grep returns zero hits. The edge
template (`services/proxy-remote/prod/templates/proxy-ingress.yaml:1,6,30,35,44-51`)
renders an Ingress **only** for map entries in
`proxy.subdomains`, defaulting `middlewares` to
`proxy.middlewares.entrypoint` (geoblock +
redirect-to-https), `secretName` to
`{{ $name }}-cert` with the `letsencrypt-prod`
issuer annotation, and the backend to
`proxy-service:443` (the sshd tunnel). With no
entry, the public edge has no router and no cert
for `bookmarks.<domain>`: the hub's CNAME points
at `proxy-remote.<domain>`, and the request dies
there. LAN/split-horizon access to the home
traefik still works — which is why the gap is
invisible from inside the lab.

**Exact addition** (the whole of the piping fix):

```yaml
    bookmarks:
      enabled: true
```

in `services/proxy-remote/prod/values.yaml` under
`proxy.subdomains` — e.g. in the "These have apps
& SSO" group next to `player`/`posts`/`pictures`
(lines 40-52). Placement is irrelevant to the
template (map range); no `middlewares`, `paths`,
`service` or `port` keys are needed. Adding the
entry publishes immediately on ArgoCD sync — the
template never checks `enabled` (Round 2 §4) —
and cert-manager's ingress-shim mints
`bookmarks-cert` automatically. Sequence it
deliberately: there is no staging gate.

Adjacent, not part of this fix: `documents:`,
`music-player:` and `git:` in the same file are
bare nil placeholders, and the template's
`kindIs "map" $config` guard (line 6) skips them —
so they are also unpublished at the edge despite
having hub entries. Do not copy the bare-key
form; use the `enabled: true` map form above.

#### 2.2 Auth: default `userAuth` is the correct shape

Karakeep has its own OIDC, wired through the
`karakeep-sso` Bitwarden login item:
`OAUTH_WELLKNOWN_URL` / `OAUTH_CLIENT_ID` /
`OAUTH_CLIENT_SECRET` from the `karakeep-sso`
ExternalSecret (`services/home/prod/values.yaml:1028-1042`,
`services/home/prod/templates/secret-karakeep-sso.yaml`).
But the current env also sets
`DISABLE_SIGNUPS: false` (`values.yaml:1015`) and
sets neither `DISABLE_PASSWORD_AUTH` nor
`OAUTH_AUTO_REDIRECT` — local email/password auth
remains available next to the OAuth button.

Unauthenticated behaviour, from Karakeep source:
the root page redirects to `/signin` when there is
no session [R6-S13], and the API middlewares
return **401** (admin-only routes 403, but only
for a signed-in non-admin) [R6-S14]. The hub's
`ssoRedirectPath` shape is a
`traefik-plugin-redirect-on-status` Middleware
that 307s only on **403** (`proxy-middleware.yaml:18-25`,
default status `["403"]`), so it cannot fire on
Karakeep's root redirect or its 401s. Adding
`ssoRedirectPath` to the bookmarks entry would
install a bounce that never triggers and drop the
`userAuth` gate in its place — strictly worse.

The default chain is also the repo precedent for
exactly this situation. The hub comments say it
verbatim for sibling home apps: `pictaria` —
"Own auth (APP_PASSWORD) + hub Keycloak
forward-auth (default userAuth)" (`values.yaml:315-317`);
`edms`, `training`, `erp` — the same sentence
(lines 318-352). The bookmarks entry already sits
in that shape. The result is double-auth (hub
Keycloak `userAuth` with the `traefik` client,
then Karakeep's own sign-in with the `karakeep`
client) — the second flow is silent inside a live
Keycloak SSO session, and it is the same baseline
Round 1 §4 / Round 2 §3 accepted for Homepage.
An explicit `middlewares: "kube-system-crowdsec@kubernetescrd"`
(crowdsec-only) would remove the hub gate
entirely and is wrong here: Karakeep's own
sign-in is not a substitute for a perimeter
auth check on a public host.

**Do not add `ssoRedirectPath` (or `loginSubDomain`
/ `ssoAllowedPaths`) in this fix.** A single-flow
shape would additionally require a Keycloak auth
URL whose `redirect_uri` is
`https://bookmarks.<domain>/api/auth/callback/custom`,
while the app's registered callback is built from
`NEXTAUTH_URL`, which is
`https://karakeep.<domain>` (`services/home/prod/templates/secret-karakeep.yaml:13`;
Karakeep docs: redirect URL = `<KARAKEEP_ADDRESS>/api/auth/callback/custom`
from `NEXTAUTH_URL` [R6-S15]). The home cluster
does serve both hosts, but the callback host
mismatch is a pre-existing auth-configuration
question, not a piping gap — if OAuth via the
bookmarks host fails a live check, the fix is a
`NEXTAUTH_URL` / Keycloak-redirect-URI decision,
not a hub `ssoRedirectPath`.

### Contradictions and how to weigh them

- **"Hub entry present ⇒ piping done" vs edge
  absence (§2.1).** The hub entry only makes the
  host reachable from inside the lab (LAN
  IngressRoute + split-horizon ExternalName hop).
  Public reachability additionally needs the
  proxy-remote Ingress, because the hub's
  external-dns CNAME terminates at the edge.
  Trust the template census, not the hub entry.
- **"Other public hosts all have a proxy-remote
  entry" vs bare placeholders (§2.1).** Most do,
  as `enabled: true` maps. `documents`,
  `music-player` and `git` are bare nil keys and
  render nothing under the current template's
  `kindIs "map"` guard — they are unpublished
  too, but that is pre-existing and out of scope
  here. Bookmarks is the only *fully absent*
  host this round was asked about.
- **`search:` in `settings.yaml` (brief hypothesis)
  vs upstream (§1.1).** The settings doc has no
  such key; the search field lives in
  `widgets.yaml`. Trust the v2.11.0 docs and the
  component source.
- **`?type=list` in discussion #5847 vs current
  SearXNG (§1.4).** The current `/autocompleter`
  route reads only `q`; `type=list` is a
  DuckDuckGo convention that SearXNG ignores.
  Use plain `?q=` — the shape also matches the
  `searchSuggestion` API's contract.
- **Karakeep has `karakeep-sso`, so the hub entry
  "should mirror" the `ssoRedirectPath` apps
  (§2.2).** Having an OIDC client is necessary
  but not sufficient: the `ssoRedirectPath`
  shape needs a 403 from the app, and Karakeep
  gives a redirect/401 instead. The `pictaria` /
  `edms` precedent (own auth + default
  `userAuth`) is the grounded analogue.

### Implications for the plan

1. **(A) One ConfigMap block** in
   `charts/homepage/templates/configmap-homepage.yaml`
   (`widgets.yaml`, §1.5) — no `settings.yaml`
   change, no emitter or chart code. If the owner
   wants SearXNG public, add the one
   `searxng: {enabled: true}` entry to
   `services/proxy-remote/prod/values.yaml`
   (§1.6); if LAN-only is acceptable, skip it.
   Removing the SearXNG icon card is a separate,
   optional values edit (§1.5).
2. **(B) One entry only:**
   `bookmarks: {enabled: true}` in
   `services/proxy-remote/prod/values.yaml`
   (§2.1). **No** hub change, **no** home change,
   **no** `middlewares` / `ssoRedirectPath` /
   `loginSubDomain` on the hub entry. The
   `karakeep-sso` OIDC wiring already exists.
3. **Validation the next dev round should run:**
   `helm lint charts/homepage
   services/proxy-remote/prod` and `helm template`
   of both; grep the chart render for the
   `widgets.yaml` search block (custom provider,
   `searxng.<domain>/search?q=`) and the edge
   render for `bookmarks-ingress` with
   `secretName: bookmarks-cert`, the
   `letsencrypt-prod` issuer annotation, and
   backend `proxy-service:443`. Then live
   read-back from **outside** the LAN (the edge
   leg is the point of the fix): the search bar
   appears top-right on `homepage.<domain>`,
   a query opens `searxng.<domain>/search?q=…`,
   and `bookmarks.<domain>` reaches Karakeep's
   sign-in after hub auth.

### Open questions

1. `target: _blank` (docs example) or `_self`
   (discussion #5847)? Cosmetic; pick one.
2. Keep the SearXNG icon card alongside the
   search field, or remove its `homepage*` keys?
   (Owner decision; §1.5.)
3. Is SearXNG meant to be public (proxy-remote
   entry) or LAN-only? The search field works
   either way for LAN users; external users need
   the edge entry (§1.6).
4. `showSearchSuggestions: true` — does the
   Homepage pod resolve `searxng.<domain>`
   (split-horizon) for the server-side
   `/api/search/searchSuggestion` fetch? If not,
   suggestions silently degrade; the main search
   still works (§1.4).
5. Karakeep OAuth via `bookmarks.<domain>` given
   `NEXTAUTH_URL=https://karakeep.<domain>`: does
   the callback succeed live, or does it need a
   `NEXTAUTH_URL` / Keycloak redirect-URI change?
   Unverified — not a piping question (§2.2).

### Sources

- [R6-S1] Homepage — Settings docs at tag
  `v2.11.0` (full key list; no `search:` /
  `searchProvider`; `quicklaunch:` and
  `disableIndexing:` only):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/docs/configs/settings.md
- [R6-S2] Homepage — Search info-widget docs at
  tag `v2.11.0` (`provider: custom`, `url`,
  `suggestionUrl`, `showSearchSuggestions`,
  `target`, `?q=` requirement):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/docs/widgets/info/search.md
- [R6-S3] Homepage — Information Widgets docs at
  tag `v2.11.0` (defined in `widgets.yaml`,
  top-of-page, search right-aligned):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/docs/configs/info-widgets.md
- [R6-S4] Homepage — `src/pages/index.jsx` at tag
  `v2.11.0` (`rightAlignedWidgets` includes
  `search`; info-widget rendering):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/pages/index.jsx
- [R6-S5] Homepage — `src/components/widgets/search/search.jsx`
  at tag `v2.11.0` (`searchProviders`, `custom`
  with `url: false`, `doSearch` =
  `window.open(url + encodeURIComponent(query))`,
  suggestion fetch via `/api/search/searchSuggestion`):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/components/widgets/search/search.jsx
- [R6-S6] Homepage — `src/utils/config/widget-helpers.js`
  at tag `v2.11.0` (`widgetsFromConfig`: YAML
  list → `{type, options}`):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/utils/config/widget-helpers.js
- [R6-S7] Homepage — `src/components/quicklaunch.jsx`
  at tag `v2.11.0` (provider resolution order:
  quicklaunch custom → named provider → search
  widget fallback; `showSearchSuggestions`
  inheritance):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/components/quicklaunch.jsx
- [R6-S8] Homepage — `src/pages/api/search/searchSuggestion.js`
  at tag `v2.11.0` (Custom provider resolved from
  `widgets.yaml` first, quicklaunch fallback):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/pages/api/search/searchSuggestion.js
- [R6-S9] SearXNG — Search API docs (`GET /` and
  `GET /search`, required `q` parameter):
  https://docs.searxng.org/dev/search_api.html
- [R6-S10] SearXNG — `searx/webapp.py`,
  `autocompleter()` route (`/autocompleter`,
  reads only `q`; OpenSearch 5-tuple without
  `X-Requested-With`):
  https://github.com/searxng/searxng/blob/master/searx/webapp.py
- [R6-S11] Homepage — `src/utils/proxy/http.js` at
  tag `v2.11.0` (`cachedRequest` sends only
  `User-Agent` + `Accept` headers):
  https://raw.githubusercontent.com/gethomepage/homepage/v2.11.0/src/utils/proxy/http.js
- [R6-S12] Homepage discussion #5847 "SearXNG
  search engine Post support" (corroboration only:
  user working config with `/search?q=` and
  `/autocompleter?type=list&q=`; the `type=list`
  form is not a SearXNG parameter):
  https://github.com/gethomepage/homepage/discussions/5847
- [R6-S13] Karakeep — `apps/web/app/page.tsx`
  (root redirects to `/signin` when unauthenticated):
  https://github.com/karakeep-app/karakeep/blob/main/apps/web/app/page.tsx
- [R6-S14] Karakeep — `packages/api/middlewares/auth.ts`
  (unauthenticated API requests → 401; admin-only
  → 403 for a signed-in non-admin):
  https://github.com/karakeep-app/karakeep/blob/main/packages/api/middlewares/auth.ts
- [R6-S15] Karakeep — configuration / environment
  variables docs (`NEXTAUTH_URL` builds the OAuth
  redirect URL `<address>/api/auth/callback/custom`;
  `DISABLE_PASSWORD_AUTH` / `OAUTH_AUTO_REDIRECT` /
  `DISABLE_SIGNUPS`):
  https://docs.karakeep.com/configuration/environment-variables
- [R6-S16] Repo-local: `charts/homepage/templates/configmap-homepage.yaml:6-28`
  (current `settings.yaml` / `widgets.yaml: []`),
  `charts/homepage/values.yaml:14-15, 119-133`
  (reloader, `subPath` mounts), `charts/searxng/templates/secret-searxng.yaml:28-38`
  (lab SearXNG settings), `services/gpu/prod/values.yaml:611-614`
  and `services/gpu/prod/templates/generic-ingress.yaml:40-137`
  (public `searxng` host), `services/proxy-local/prod/values.yaml:71-77, 167-179, 315-352, 415-427`
  (hub `proxy.middlewares`, searxng/bookmarks
  entries, own-auth precedent comments),
  `services/proxy-local/prod/templates/proxy/{proxy-service,proxy-ingress,proxy-ingress-local,proxy-middleware}.yaml`
  (ExternalName hop, default `userAuth` chain,
  403-only redirect middleware),
  `services/home/prod/values.yaml:207-212, 994-1042`
  and `services/home/prod/templates/{generic-ingress,secret-karakeep,secret-karakeep-sso}.yaml`
  (bookmarks/karakeep ingresses, `NEXTAUTH_URL`,
  `karakeep-sso` OIDC wiring),
  `services/proxy-remote/prod/values.yaml:17-115`
  (no `bookmarks`/`searxng` entry) and
  `services/proxy-remote/prod/templates/proxy-ingress.yaml:1-54`
  (map-only render, `enabled` unchecked,
  `proxy-service:443` default).