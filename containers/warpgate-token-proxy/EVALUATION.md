# EVALUATION — existing token-injection proxies (AD-252 C16, addendum Phase 2 step 4)

The addendum's Phase 2 step 4 says: "Evaluate an existing proxy with OAuth2
client-credentials injection first; write one only if none meets every
requirement." This is that evaluation, written before any proxy code (the C04
precedent: the verdict is the record that justifies building, never the
author's taste). Candidates read against the requirement list below on
2026-12-18; a requirement is disqualifying on its own.

The requirements, from `chunks/C16.md` and the addendum's Phase 2 step 4:

| # | Requirement |
|---|---|
| R1 | Acquires a client-credentials token from a named Keycloak client (POST to the token endpoint with `grant_type=client_credentials`) |
| R2 | Caches the token and refreshes it before expiry (`expiry - margin`), single-flight under concurrency |
| R3 | **Unconditionally replaces** any caller-supplied `Authorization` header with the fresh token |
| R4 | Streams responses (MCP streamable-http, including the `GET` SSE leg) — no whole-body buffering |
| R5 | Verifies TLS on the Keycloak hop (the in-cluster ToolHive hop has no TLS to verify — D-F) |
| R6 | Reads the client credentials from a file the calling agent's uid cannot read (the addendum's custody clause) |
| R7 | Non-root uid 1000, all capabilities dropped, read-only root filesystem |
| R8 | Never logs a token, header value or body |
| R9 | Single upstream per listener; fail-closed (a token failure is an error, never an anonymous forward) |

## oauth2-proxy (github.com/oauth2-proxy/oauth2-proxy, v7.x)

The closest-looking candidate — an authenticating reverse proxy with a
client-credentials mode — and still a fail on three counts.

- **R3 — fail.** oauth2-proxy authenticates *inbound* callers and forwards
  what it has: in `--client-credentials-flow` mode it authenticates to the
  upstream's IdP for its own session and forwards the caller's (absent or
  existing) identity headers; it does not stamp a freshly fetched
  client-credentials token onto every forwarded request while deleting a
  caller-supplied `Authorization`. A caller that sends `Authorization:
  Bearer attacker` keeps it — exactly the header the addendum requires to be
  replaced.
- **R6 — fail.** Its configuration surface is flags and environment; there is
  no file-backed client-secret input, so the credential reaches the process
  through env (a `secretKeyRef`) or a config file it does not treat as a
  memory-backed secret the agent uid cannot read. The custody clause is the
  addendum's own stop-and-report condition, not a nicety.
- **R9 — fail.** It is a router, not a single-upstream forwarder: listeners
  match on host/path and carry upstream services, cookie sessions and CSRF
  state — a larger attack and config surface than one listener, one upstream.

R1/R2/R5/R7/R8 are met by the project; the three above disqualify it.

## Envoy Proxy (envoyproxy/envoy)

- **R1 — fail (without writing code, which is the point of this
  evaluation).** Envoy has no filter that performs an OAuth2
  client-credentials grant against a token endpoint: the generic credentials
  and ext_authz filters carry static or delegated tokens, and the OIDC
  integration is inbound authentication. Injecting a cached, refreshed
  client-credentials bearer outbound requires a Lua or WASM filter — custom
  code, which is what "evaluate an existing proxy first" exists to avoid.
- R3/R4/R5/R7/R9 are strengths of Envoy (header mutation, streaming, TLS
  verification, privilege separation); they cannot rescue R1.

## Traefik (traefik/traefik, v3 middlewares)

- **R1 — fail.** Traefik's middlewares (`forwardAuth`, `authbasic`,
  `oidc`-class plugins) all police *inbound* requests; there is no middleware
  that obtains and attaches an outbound bearer token. The one outbound
  token mechanism in the ecosystem (an auth plugin minting one) is third-party
  plugin code — again custom code, and unaudited.
- R3/R4 fail alongside it for the same reason: nothing in the middleware set
  rewrites `Authorization` on the forwarded request from a cached client
  credential.

## The requirement no candidate meets

**R3 + R6 together: unconditionally replace the caller's `Authorization`
with a cached client-credentials token whose secret is read from a file the
caller's uid cannot read.** Every candidate either authenticates inbound
(oauth2-proxy, Traefik) or needs custom code to speak the outbound grant
(Envoy), and none takes the client secret from a file-based, custody-clause
input. R6 alone already disqualifies all three under the addendum's own
"if that separation is impossible, stop and report" rule — the separation is
possible here (D-A: one proxy pod per path in `default`, the secret never
entering the agent's pod at all), so the addendum's fallback applies: build.

The built proxy is deliberately small (stdlib Python, ~300 lines): one
listener, one upstream, one cached token, streaming passthrough — the
opposite of each candidate's breadth, which is what makes R3 and R9 true by
construction.