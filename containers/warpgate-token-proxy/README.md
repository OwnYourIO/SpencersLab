# warpgate-token-proxy

Keycloak client-credentials token proxy for the AD-252 MCP endpoints
(addendum Phase 2 step 4). One small stdlib-only proxy per path: it obtains
a client-credentials token for its own Keycloak client, caches it, refreshes
it before expiry, and stamps it on every request it forwards to one ToolHive
proxy — replacing any `Authorization` header the caller sent. The agent
runtime therefore never holds a bearer token; the client secret never enters
the agent's pod at all (decision D-A: one proxy pod per path in `default`,
not a loopback sidecar — the workspace pod's uid-1000 shell could read any
mode a uid-1000 sidecar secret file could, so the custody clause is met by
keeping the secret in a different pod entirely, at the cost of the literal
`127.0.0.1:8611` loopback address).

Two deployments, one per path (decision D-B), so a compromised dev proxy
holds no admin credential. Ports survive the split: **8611 dev / 8612 admin**.

## Environment roster

Every value is mandatory; a missing or malformed one aborts startup with the
variable named (fail-closed, `config.py`).

| Variable | Meaning |
|---|---|
| `TOKEN_URL` | The Keycloak token endpoint, e.g. `https://login.spencerslab.com/realms/SpencersLab/protocol/openid-connect/token`. The hop is HTTPS and verified with the system trust store. |
| `UPSTREAM_URL` | The one ToolHive proxy this seat forwards to, e.g. `http://mcp-mcp-ssh-dev-proxy.default.svc.cluster.local:8080`. Plaintext in-cluster — D-F: the addendum's "verifies TLS to Keycloak and ToolHive" is honoured wherever TLS exists, and the in-cluster leg has none to verify (the shape every MCP server here runs, C11/C12). |
| `LISTEN_PORT` | The port this seat listens on (8611 dev / 8612 admin). |
| `CLIENT_ID_FILE` / `CLIENT_SECRET_FILE` | Paths to the ESO-written credential files (the addendum's File 2 ExternalSecret). Read once at startup; memory-backed volume, mode 0440, `fsGroup`-readable by the uid-1000 process. |
| `REFRESH_MARGIN_S` | Refresh the token this many seconds before its expiry. |

## Behaviour contract

- **Fail-closed**: an unreachable Keycloak or a failed token fetch is a
  **503 from the proxy** — never a forwarded anonymous request. An upstream
  that cannot be reached is a 502.
- **Streaming**: response bodies are relayed incrementally; chunked/SSE
  framing is preserved with a flush per chunk, so the MCP streamable-http
  `GET` SSE leg delivers events as they are produced.
- **Header policy**: caller headers are copied except the hop-by-hop set
  (`Connection`, `Keep-Alive`, `TE`, `Trailer`, `Transfer-Encoding`,
  `Upgrade`, `Proxy-*`), `Host` (the upstream connection's own) and
  `Authorization` — which is ALWAYS replaced with the fresh token.
  `Mcp-Session-Id` round-trips like any other header.
- **Logging**: one fixed-field line per request — method, path (query
  dropped), status, upstream, latency, token cache age. No header value, no
  body, no token ever reaches the log.
- **`/healthz`**: answers 200 without touching Keycloak or the upstream —
  the kubelet probe's path.
- **Shutdown**: SIGTERM/SIGINT drain the listener; worker threads are
  daemons.

## Layout

The package is stdlib-only (`config.py` env roster, `tokens.py` the cached
single-flight token source, `proxy.py` the forwarding handler, `__main__.py`
the entry). `python3 -m warpgate_token_proxy` is the entry point the test
harness launches; the image's `ENTRYPOINT` is the console script of the same
name. Tests: `python3 -m pytest containers/warpgate-token-proxy/tests -q`.