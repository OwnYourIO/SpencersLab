# Rallly SSO / allowlist research — participant auth surface, Keycloak event payloads, external-IP accuracy

Research ask from the coordinator (2026-12-21), for the two WeKan fix cards on
polls.spencerslab.com (Rallly v4.18.0 behind the Traefik-hub allowlist→307→Keycloak chain).
Method: STORM (five lenses — Rallly frontend, better-auth route surface, Keycloak events,
forwarded-headers operator, sidecar maintainer), every claim grounded in the pinned live
sources numbered in `sources.md` (same folder). Companion files: `perspectives.md`,
`contradictions.md`.

## Reliability notes

- Confidence Q1: **9/10** — read against the exact deployed commit (v4.18.0 =
  20338b57ef64c1f360e6e1b0d8e3a423cadebcde) and the exact better-auth tag (1.7.9).
  Weakest point: the "307 loop surfaces as cookie failure" step involves browser fetch
  semantics (redirect-following of the JSON XHR) inferred, not measured here — the Rallly
  arms around it are all sourced.
- Confidence Q2: **9/10** — every event-shape claim is 26.8.3 source-level; the
  silent-SSO-fires-LOGIN conclusion is code-traced (CookieAuthenticator →
  finishedRequiredActions → event.success()). Weakest point: I did not execute a live
  silent SSO against this Keycloak to see the stored row — verify with one external login
  (see Open questions). The lab's actual event LISTENER payload (MQTT provider) is matched
  by its exact config-key fingerprint, not by reading the jar deployed on
  `keycloak-providers` PVC.
- Confidence Q3: **7/10 mechanism, 5/10 live values** — the header-resolution chain
  (Traefik trust → XFF leftmost → Vert.x remoteAddress → EventBuilder.ipAddress) is fully
  sourced; what IP THIS chain actually produces for an external user depends on the
  hub's upstream hop (autossh tunnel / PROXY source address vs the trusted 10.42/16 Pod
  CIDR), which is topology-dependent and must be read off one live event. No source
  on this machine resolves it.
- Perspective weighting: the operator lens (lens 4) carries the report's main
  uncertainty (live IP values); the Rallly/better-auth lenses are effectively certain.
- A sixth angle (Rallly organizer experience on hub-gated routes) would not change any
  answer — organizer pages are SSO-gated by design; noted only where relevant.

## TL;DR

1. Q1: `GET /api/better-auth/get-session` is the client-side session bootstrap and
   its failure is exactly what renders the "cookies blocked" message; the anonymous
   participant's full bypass set is two better-auth paths (`/api/better-auth/get-session`,
   `/api/better-auth/sign-in/anonymous` — the latter already bypassed), the page/action
   path `/invite/…` (voting is Next server actions to the page URL, NOT tRPC), static
   chunks/media/favicon, plus `/api/asset-load`, `/api/storage/` and the og-image route;
   the existing `/api/trpc/polls.participants.add` entry is **dead config** in 4.18.0.
   Never bypass `/api/better-auth/` wholesale — `admin()` is enabled server-side and the
   prefix holds credential login, OTP send, password reset and all admin routes.
2. Q2: `CODE_TO_TOKEN` carries `userId`, `sessionId`, `clientId`, `ipAddress` and
   grant details — but **no username anywhere** (source-proven); the sidecar's hard
   `details.username` requirement is what makes it unusable as-is. The brief's premise
   "silent SSO = no LOGIN" is **wrong for 26.8**: reusing the Keycloak session still
   completes the browser flow via CookieAuthenticator and fires a successful LOGIN event
   with `details.username` + `ipAddress`. CODE_TO_TOKEN is still worth subscribing
   (extra signal per client), REFRESH_TOKEN carries even less (no user binding).
3. Q3: Keycloak's event IP is the Vert.x socket address, which behind
   `KC_PROXY_HEADERS=xforwarded` (what the chart already sets) becomes the **leftmost
   X-Forwarded-For** value as computed by the hub Traefik — correct external IP only if
   every upstream hop actually feeds Traefik a real client IP Traefik will believe
   (trustedIPs/proxyProtocol both restricted to 10.42/16 on the hub). If it logs the
   internal hop IP instead, everything degrades **silently**: the sidecar allowlists an
   already-internal IP, external users stay in the 403→307 loop, and the audit trail
   points at the proxy.

---

## Q1 — Rallly participant/anonymous auth surface (v4.18.0)

### (a) get-session as session bootstrap, and the failure UX — CONFIRMED

- The Next app mounts better-auth's whole server under
  `apps/web/src/app/api/better-auth/[...all]/route.ts` via `toNextJsHandler(authLib)`
  with GET+POST exported; the client is created with
  `baseURL: absoluteUrl("/api/better-auth")`, so every client call hits
  `/api/better-auth/<endpoint>` [2][3][4][12].
- `/get-session` is a better-auth core route accepting **GET and POST** [12]. On the
  guest invite page it is fired from:
  1. `SessionKeepAlive` — `authClient.useSession()`, "Fires /get-session on mount (and
     on tab focus, via better-auth defaults)"; `SessionRefresher` mounts it on the public
     layouts only when an existing session (guest OR authed, read server-side from the
     cookie cache) is ≥ 1 day old [5]. The invite page mounts `SessionRefresher` [5].
  2. `ensureSession()` on every write: saving a vote and posting a comment each run
     getSession → if no session, `signIn.anonymous()` → getSession read-back ("only
     reading the session back proves" cookies work) [6][7].
  3. `createGuestIfNeeded()` (same two endpoints) on the legacy guest flows [8].
- First load by a brand-new visitor (no cookie) fires **no** better-auth XHR from the
  page itself — the loop the brief observed starts at the first action (or immediately
  on load/focus for a ≥1-day-old guest cookie). Precision note, not a contradiction:
  the app then repeats the attempt on each action/focus, which is what reads as a loop.
- Failure behaviour when the JSON fetch gets redirected-to-HTML / unparseable:
  `ensureSession`'s try/catch turns it into `reason:"sessionUnavailable"`, and the ballot,
  comments sheet and participant modal render i18n `guestSessionUnavailableError`:
  **"We couldn't start a session for you. Check that cookies are enabled and try
  again."** — the exact "cookies blocked" state the brief describes. A 4xx/401-classed
  failure instead maps to "We couldn't verify your session. Please refresh the page and
  try again." [6]. For an *authenticated* user, `useSession()` failing simply resolves
  `session:null` — signed-out UI [5].
- The 307-loop shape follows from the hub: the un-bypassed `get-session` gets allowlist
  403 → `traefik-plugin-redirect-on-status` 307s it to the Keycloak auth URL [28][30].
  Keycloak itself is never allowlist-gated on the hub (only crowdsec) [30], so an
  account-holder's XHR follows the redirect and silently authenticates at Keycloak
  (Q2) — yet the fetch still hands the app Keycloak's **HTML**, which is the reported
  symptom; for anonymous participants (no Keycloak session at all) the redirect chain
  yields a login page and nothing is ever allowlisted: the loop is unresolvable.

### (b) Minimal public bypass set for anonymous participants (decides Card A)

Exact paths an anonymous participant touches (everything else on the instance may stay
behind the hub gate):

| Path | Why | Evidence |
|---|---|---|
| `/invite/` (PathPrefix, keep) | page load **and** all Next server actions (they POST to the page URL): `recordPollInviteOpenAction` (load, first interaction), `addParticipantAction`, `updateParticipantVotesAction`, `deleteParticipantAction`, `renameParticipantAction`, `requestResponseEditLinksAction`, comment add/delete | [7][8] |
| `/api/better-auth/get-session` (add — **missing today**) | session bootstrap (keep-alive mount/focus + `ensureSession`) | [5][6][12] |
| `/api/better-auth/sign-in/anonymous` (keep) | creates the guest session better-auth's anonymous plugin issues | [3][6][12] |
| `/_next/static/chunks/`, `/_next/static/media/`, `/favicon.ico`, `/apple-touch-icon*.png` (keep) | app shell | [30] |
| `/api/asset-load` (add) | unauthenticated per-tab failure telemetry; Rallly's own comment: the visitors this is for "could not load the app at all" — leaving it gated blinds the operator to exactly this incident | [11] |
| `/api/storage/` (add, or CDN-ize) | organizer/participant avatars and uploaded images when `NEXT_PUBLIC_CDN_BASE_URL` is unset (resolve → `/api/storage/<key>`) | [11] |
| `/api/og-image-poll` (+ the event og route) (consider) | link-unfurl previews when an invite is shared over chat/email crawlers — not needed by the browser app itself | [11] |
| `/api/event/` (consider, RSVP only) | unauthenticated ICS / add-to-calendar redirects, used on scheduled-event RSVP pages (`/e/[id]`) — include only if events are exposed publicly | [11] |

- **Remove `/api/trpc/polls.participants.add`**: no `polls.participants` tRPC procedure
  exists in v4.18.0 (vote flow moved to server actions); the entry is dead config from an
  older Rallly. The `/invite/` prefix already covers the real transport [8][9].
- The tRPC endpoint `/api/trpc/*` overall is **organizer-side** on this version (dashboard
  mutations; only `polls.get` is public) — keep it gated [9].
- Server-side note for whoever lands this: Rallly rate-limits its own auth endpoints by
  client IP, reading `x-real-ip`/`x-forwarded-for` with the hop list trusted only via the
  `TRUSTED_PROXIES` env — once the bypass exists, set `TRUSTED_PROXIES` to the hub
  addresses so guest rate buckets use real IPs instead of one shared proxy bucket [10][3].

### (c) Why bypassing the whole `/api/better-auth/` prefix is wrong

Rallly's server config enables `admin()`, `emailOTP()`, `lastLoginMethod()`, `anonymous()`,
conditional `captcha` + `genericOAuth`; the catch-all exposes ALL of them plus core
credentials [3][2]. Under the prefix:

- Core credential surface: `/sign-in/email`, `/sign-up/email`, `/forget-password`,
  `/reset-password`, `/change-password`, `/sign-out`, session management
  (`/list-sessions`, `/revoke-session*`, delete-account class) — password guessing /
  account-takeover primitives open to the whole internet without the hub gate.
- `emailOTP` plugin: `/email-otp/send-verification-otp` (mail-spray primitive; Turnstile
  is conditional on env, so may be off on this instance), `/sign-in/email-otp`,
  `/email-otp/request-email-change`, `/email-otp/change-email`, `/email-otp/reset-password` [3][12].
- **`admin()` plugin routes are mounted live** (`/admin/set-role`, `/admin/get-user`,
  `/admin/create-user`, impersonate, ban/delete, …): server-side role-checked, but
  unmasking them from the gate is exactly the attack-surface growth the hub exists to
  prevent [3][12].
- Better-auth's own rate limiter (enabled in Rallly's config) becomes the only defence
  once an endpoint is public [3]; keep the bypass list to the two guest paths.

## Q2 — Keycloak event payloads (CODE_TO_TOKEN / REFRESH_TOKEN / silent SSO)

### Payload shapes (admin-events / MQTT user-event JSON, 26.8.3)

- Every event's `ipAddress` is set once, at EventBuilder construction, from
  `clientConnection.getRemoteHost()` — the (possibly XFF-resolved) socket peer [18][21];
  Q3 owns its accuracy.
- The admin-event representation (what the REST API and the JPA store expose) is
  `{id, time, type, realmId, clientId, userId, sessionId, ipAddress, error, details}` —
  **there is no username field**; LOGIN carries a username only as
  `details.username` [19].
- **CODE_TO_TOKEN** (authorization_code grant at the token endpoint):
  type set by `grant.getEventType()`; `details.grant_type=authorization_code` from
  TokenEndpoint; the grant success path calls `event.session(userSession)` then
  `event.user(userSession.getUser())` — which sets **userId only** (EventBuilder.user
  never touches username); the grant adds no `Details.USERNAME` on success [15][16][18].
  ⇒ fields available to the sidecar: `ipAddress`, `userId`, `sessionId`, `clientId`,
  `realmId`, `time`, grant/code/token details. Identifying a human from the event needs
  a `userId → username` lookup (admin REST `GET /admin/realms/{realm}/users/{id}`) or
  simply logging `userId`+`clientId` instead.
- **REFRESH_TOKEN** (refresh_token grant): type `REFRESH_TOKEN`, same builder
  ipAddress/clientId/grant details; the handler contains **no `event.user()`** at all in
  26.8.3 — no userId, no username ⇒ strictly less identifying than CODE_TO_TOKEN [15][17].
  (It is still the only event an *active* long-lived session emits on its own, without
  any re-auth — useful as keep-alive evidence of an IP.)
- The lab's MQTT provider republishes exactly the user-event fields
  `{clientId,error,ipAddress,realmId,sessionId,time,type,userId,details}` to the single
  configured topic (`keycloak` as deployed) — so the sidecar never sees a username on
  token events no matter what the UI shows, and admin-management events ride the same
  topic with a different shape (their `ipAddress` is flattened `authDetails`) [29][30][24].

### Does silent SSO produce a LOGIN event? — YES (26.8.3), premise corrected

Trace: `/realms/{realm}/protocol/openid-connect/auth` builds the request with
`event.event(EventType.LOGIN)` [20]. With a valid SSO session (KEYCLOAK_IDENTITY +
AUTH_SESSION/root session) and no `prompt` requirement, the browser flow still runs;
`CookieAuthenticator` finds the session, attaches the user and calls `context.success()`
— no form is shown, no credentials checked; completion goes through
`AuthenticationManager.finishedRequiredActions`, which does
`AuthenticationProcessor.attachSession(...)` (setting `details.username` + userId +
session) then **`event.event(EventType.LOGIN); … event.success();`** [20]. The
prompt=none (passive) path likewise completes and calls `finishAuthentication` →
`event.success()` [20]. ⇒ On Keycloak 26.8, a returning user's silent reuse **does** add a
successful LOGIN event carrying `details.username` and `ipAddress`, followed by
CODE_TO_TOKEN at the token exchange [16].
What does NOT fire anything user-shaped: pure token refreshes (REFRESH_TOKEN only, no
username), client-credentials/service flows (CLIENT_LOGIN, no human), and — decisively for
the observed failure — **anonymous Rallly participants never touch Keycloak at all**, so
no event type whatsoever can ever allowlist them; that is why Card A (path bypass) and
not the event feed is the guest fix.

### Reliable "this IP just authenticated" signal set for the sidecar (decides Card B)

1. Keep **LOGIN** — full username+IP, and now known to include silent SSO completions [19/20].
2. Add **CODE_TO_TOKEN** as a second arm: each OIDC client auth round-trip from a
   returning session produces it (and it is the only *token* proof the browser
   interaction completed); accept it without a username by keying on `ipAddress` and
   logging `userId`/`clientId` (admin-API lookup optional) [16].
3. Optionally **REFRESH_TOKEN** for allowlist freshness on long-lived sessions — accept
   `clientId`+`ipAddress` only, no user identity [17].
4. Practical: relax the sidecar's validation from "username AND ipAddress" to
   "ipAddress AND (username OR userId)", keep a type allow-set {LOGIN, CODE_TO_TOKEN,
   REFRESH_TOKEN} (today it hard-drops everything non-LOGIN [31]); note the deployed
   MQTT topic is the shared `keycloak` topic (all event types arrive; payload `type` is
   the filter) [24][29][30][31]. The legacy default topic `keycloak/events/LOGIN` in the
   image would match nothing on the current publisher — another silent-failure trap to
   fix or document [31][24].
5. If external users still fail the loop *after* Q1's bypass and Q3's IP check, the
   likely cause is event **absence**, not shape: a user whose Rallly session was created
   before the hub chain exists (staff cookie) authenticates at Keycloak only on the
   token path they actually use — CODE_TO_TOKEN/REFRESH_TOKEN arms are what close that.

## Q3 — External IP accuracy in Keycloak admin events behind this chain

### Where the IP comes from (source chain, KC 26.8 / Quarkus)

- `EventBuilder.ipAddress = clientConnection.getRemoteHost()` →
  `QuarkusClientConnection.getRemoteHost() = request.remoteAddress()` — pure Vert.x
  socket address; no header parsing at Keycloak's layer [18][21].
- That Vert.x address is rewritten to the **leftmost X-Forwarded-For value** when
  Quarkus proxy-address-forwarding is on: `--proxy-headers=xforwarded` maps to
  `quarkus.http.proxy.proxy-address-forwarding=true` + `allow-x-forwarded=true`
  (+ host/prefix/trusted-proxy-header flags); `--proxy-trusted-addresses` maps to
  `quarkus.http.proxy.trusted-proxies` ("by default all addresses are trusted" — headers
  from any peer are believed unless restricted); `--proxy-protocol-enabled` maps to
  `use-proxy-protocol` and is **mutually exclusive** with proxy-headers (PROXY protocol is
  for passthrough, where no XFF exists) [22][13][23].
- The lab: `proxy.enabled=true, mode=xforwarded` renders `KC_PROXY_HEADERS=xforwarded`
  verbatim ⇒ Keycloak takes the leftmost XFF Traefik handed it, from **any** TCP peer
  (no `KC_PROXY_TRUSTED_ADDRESSES` is set) [29][13]. The commented-out legacy
  `PROXY_ADDRESS_FORWARDING` in values is the dead Wildfly-era spelling — correctly kept
  off [29].
- Traefik v3's contribution: backends receive `X-Forwarded-For` = (trusted incoming XFF
  preserved) + Traefik's own view of the client appended
  (`forwardedHeaders.notAppendXForwardedFor=false` default); from an **untrusted** peer
  Traefik deletes all incoming `X-Forwarded-*`/`X-Real-Ip` first, so the backend sees a
  single-value XFF = the connection IP Traefik observed (socket peer, replaced by the
  PROXY-protocol client address only when the peer is in `proxyProtocol.trustedIPs`)
  [25][26][27]. The `ipAllowList` middleware itself judges by that same resolved Remote
  address at depth 0 (or by XFF-from-right with `ipStrategy.depth>0` — the hub's
  `-remote` variant uses depth 1) [26][30].

### What must hold end-to-end here

The hub trusts forwarded headers and PROXY protocol **only from 10.42.0.0/16** [28].
The brief's PROXY-protocol hop lives upstream of/into the hub; traffic also reaches the
hub through the autossh tunnel (repo proxying model: remote zerotrust edge → SSH tunnel
→ hub) [30-context, repo `skills/helm-chart-creation/references/proxying.md`]. So the
chain yields the real external IP iff, for each request class: (1) the immediately
upstream hop sends a PROXY header **or** XFF **from a source inside the trusted ranges**,
carrying the client's real IP; (2) Traefik's resolved client IP therefore equals the real
client; (3) Traefik's appended `X-Real-IP`/XFF reaches Keycloak (it does; `xforwarded`
reads leftmost XFF). If the tunnel source is *not* in 10.42/16 (e.g. a LAN node IP from
10.0/16 — allowed by the *middleware* base list but NOT trusted for headers), the real
client never even enters the picture: XFF is stripped and the app/KC see the tunnel
host's IP [27][28].

### What breaks silently when KC logs the internal hop IP

- The event still stores, still looks well-formed (`ipAddress` present!) — the sidecar
  happily "adds" an internal IP (already inside the base 10.0/16), logs a success line,
  maybe emails an admin — **no error anywhere**, yet no external user is ever
  allowlisted and the 403→307 behaviour persists verbatim [31].
- Same silent-wrongness radiates: ipAllowList/-remote decisions, Rallly's own IP-keyed
  rate-limit buckets and abuse telemetry, and `org.keycloak.events:DEBUG` audit lines —
  the debug log is already enabled, which is what makes the one-login verification cheap
  [29][3][10].

### Verification / fix list for the fix card

1. Live check (decides everything else): from an external IP, log in; read the admin
   event (console Events, REST, or the DEBUG log) — `ipAddress` must be the real client.
2. If it is an internal IP: fix Traefik's client-IP view first (trusted proxyProtocol /
   forwardedHeaders must cover the actual peer address of the tunnel/edge hop — e.g.
   include the node/tunnel source range or move the tunnel peer into the trusted Pod CIDR
   path), not Keycloak.
3. Then harden the trust line: set `KC_PROXY_TRUSTED_ADDRESSES` to exactly the hub-proxy
   addresses/CIDRs (chart has no key for it → `extraEnv` entry; docs option
   `proxy-trusted-addresses` is only honoured with proxy-headers set) [13][22].
   Current config trusts XFF from any pod/peer that can reach the KC port.
4. The brief's option spellings `proxy-mode` / `XFORWARDED-EXCLUDED-PRIVATE-IP` do not
   exist on this stack: KC 26.8's surface is `proxy-headers` / `proxy-trusted-addresses`
   / `proxy-protocol-enabled` [13][22]; Quarkus takes the **leftmost** XFF (newer
   releases add `x-forwarded-for-index` for right-counting) — there is no
   "exclude private IPs" knob, so internal values are believed verbatim if they arrive in
   XFF [23]. Correct the card text so it doesn't chase a flag that isn't there.

## Contradictions and how they were weighed

- "Silent reuse = no LOGIN" (brief premise) vs source: weighted to source — the
  26.8.3 flow demonstrably completes LOGIN on cookie reuse [20]; the premise still
  *feels* true operationally because guests never hit Keycloak and refreshes produce no
  LOGIN — both are separate, sourced facts, not a contradiction of the trace.
- "get-session on load" (observed) vs "get-session on action/keep-alive" (source):
  both hold — the loop the operator saw is an action- or focus-triggered call; first-load
  fire is only for ≥1-day-old cookies [5][6].
- v4.18.0 surface vs the hub bypass list: the `/api/trpc/polls.participants.add` entry
  and the implicit assumption that voting is tRPC are outdated — weighted to source [8][9].
- Nothing encountered where two sources disagreed about the same fact; the only gaps are
  the live-chain values (Q3) and the exact deployed jar, both flagged below.

## Implications for the plan (the two cards)

1. **Card A (hub config)**: replace Rallly's `ssoAllowedPaths` with —
   `/invite/`, `/_next/static/chunks/`, `/_next/static/media/`, `/favicon.ico`,
   `/apple-touch-icon.png`, `/apple-touch-icon-precomposed.png`,
   `/api/better-auth/get-session`, `/api/better-auth/sign-in/anonymous`,
   `/api/asset-load`, `/api/storage/`, (+ `/api/og-image-poll`, event og route;
   `/api/event/` only if public RSVP events are in scope); **delete**
   `/api/trpc/polls.participants.add`; never prefix-bypass `/api/better-auth/` (admin +
   credential routes live there [3][12]). Rallly-side follow-up worth its own line:
   set `TRUSTED_PROXIES` on the app so its per-IP rate limits key real guests [10].
2. **Card B (sidecar)**: accept LOGIN (as today), CODE_TO_TOKEN and REFRESH_TOKEN;
   make `username` optional (log/annotate `userId`/`clientId` when absent) [16][17];
   subscribe/verify against the real single-topic `keycloak` payload shape, not the
   default `keycloak/events/LOGIN` (which matches nothing this provider publishes) [24][29][31].
3. **Both cards share one gate (Q3)**: the allowlist fix is only meaningful if
   `ipAddress` is the real external IP — run the one-external-login verification first;
   if wrong, the fix is on the Traefik trust/tunnel side plus `KC_PROXY_TRUSTED_ADDRESSES`
   hardening, and the card text should drop the non-existent `proxy-mode` /
   `XFORWARDED-EXCLUDED-PRIVATE-IP` names in favour of the 26.8 spellings [13][22][23].

## Open questions

- O-1: What `ipAddress` do live admin events show for an external login on this chain
  (real client vs tunnel/edge IP)? One test login + admin-events read answers it; only
  the operator can run it externally.
- O-2: Confirm the deployed MQTT jar is
  `softwarefactory-project/keycloak-event-listener-mqtt` (config keys match exactly, but
  the jar on the `keycloak-providers` PVC wasn't read from here).
- O-3: Are Turnstile captcha envs set on this instance (captcha is conditional)? Only
  matters if OTP endpoints were ever considered for bypass — they should not be [3].
- O-4: Does the hub expose `/api/trpc/*` to *organizers* behind SSO only — intended?
  (v4.18.0 makes it organizer-side [9]; no change proposed, just confirm intent.)
