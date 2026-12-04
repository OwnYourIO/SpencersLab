# Debug: OpenChamber desktop slow page loads (2026-12-04)

## Symptoms

- OpenChamber **desktop app** (Linux "Laptop" client) loads pages slowly, sometimes never.
- OpenChamber **web UI** (Coder app-proxy URL) feels responsive.
- Coder pod restart did not help. Desktop and server both on the latest release (2.8.2).

## Environment as verified

- Workspace pod `coder-9539094a-…` on Coder; inside it:
  - `opencode serve` v2.4.4 on 127.0.0.1:4096 (startup script pins versions; the live
    Coder template vars run ahead of the repo's `terraform.tfvars` pin of
    openchamber 2.1.0 — known owner-side drift, recorded in cf-140 research).
  - `openchamber serve` (@openchamber/web 2.8.2, released 2026-11-30) on 127.0.0.1:3000,
    `OPENCODE_SKIP_START=true`, no UI password (Coder app proxy handles auth).
- Pod itself healthy post-restart: load ~1.5, no memory pressure, loopback API
  timings all single-digit ms (`/config`, `/api/config`, `/api/git/worktrees` 180 ms).

## Root cause (confirmed): desktop traffic rides the public relay

- `GET /api/client-auth/clients` → the only paired desktop client has
  `usesRelay: true`, `lastTransport: "relay"`, `relayUrl: wss://relay.openchamber.dev/ws`.
- `GET /api/openchamber/relay/status` → `state: "connected"`, `connectedClients: 1`.
- The pairing (created 2026-10-12) was redeemed with a loopback request origin, and
  `pairingServerCandidates` (core-routes.js) skips loopback origins — so the pairing
  carries **only the relay candidate**; no direct URL was ever handed to the desktop.
- Measured cost of that path from the pod side: `relay.openchamber.dev` TLS
  handshake 0.40–0.77 s, full request 0.47–0.92 s per cold connection, vs the
  direct Coder origin (`openchamber--…spencerslab.com`) at **34 ms**. Every desktop
  API call pays relay hops in both directions on top of that.
- The relay server-side client reaps idle data sockets after **90 s**
  (`DATA_SOCKET_IDLE_TIMEOUT_MS = 90_000`, swept every 30 s in
  `build/server/lib/relay/host-client.js`). Returning to the desktop after any
  idle gap therefore triggers teardown + re-dial (old logs:
  `[Relay] data socket closed … code=1005 after=120s`); with the hosted relay's
  worker-hibernation behaviour (2.5.2 cost change), re-dials can stall →
  "page takes ages / doesn't load". The web UI never touches the relay, which is
  why only the desktop degrades.
- Pod restart cannot fix this: the transport choice is stored in the pairing, not
  the process.

## Aggravating factors (server side, secondary)

- Message-search DB bloat: `~/.config/openchamber/message-search.sqlite` 317 MB +
  **319 MB never-checkpointed WAL** for only 336 sessions / 15 048 messages. Any
  search/index read drags the OpenChamber event loop, multiplying per-request
  latency on the slow transport.
- Worktree/branch sprawl regrown since the 2026-10-27 cleanup of the same failure
  class: SpencersLab has **60 worktrees** (2.0 GB under
  `~/.local/share/opencode/worktree`) and 94 local branches; `opencode.db` 1.9 GB;
  disk 84 % used. The sidebar/worktree listing is the known slow surface.
- The Coder startup script exits 255 every boot (long-lived children keep the
  output pipe open — coder kills on the 10 s grace; services survive because of
  `setsid`, but the workspace shows "startup script failed"). Not today's cause,
  worth fixing in the template later.

## Recommended fixes (user-owned actions, in order)

1. **Give the desktop a direct route.** Re-pair from the web UI opened at the
   public origin (`https://openchamber--spencerslab-claud--thehackmeister-coder.spencerslab.com`)
   so the pairing carries the `https` direct candidate (priority 20) instead of
   relay-only; or edit the saved Laptop connection in the desktop to that URL.
   Same path the responsive web UI uses (34 ms class).
   - Alternative if Coder auth in the desktop is awkward: `coder ssh` port-forward
     (`ssh -L 3000:localhost:3000 coder…`) and connect the desktop to
     `http://localhost:3000` — a "direct instance arrives as an injected endpoint".
2. If relay transport must stay, **self-host the relay** (`openchamber-relay`,
   `npx wrangler deploy`) and point `privateRelay.relayUrl` at it — removes the
   far/cold hosted edge and its hibernation stalls.
3. **Trim the server-side bloat** (matches 2026-10-27 plan, same checklist):
   - Stop OpenChamber, delete `message-search.sqlite*` (index rebuilds; only 336
     sessions), or toggle Settings → Chat → Message search off/on.
   - Prune merged `cf-*` worktrees/branches; `~/.local/share/opencode/worktree`
     and `snapshot` reclaim ~2.5 GB; consider pruning old opencode sessions
     (1.9 GB `opencode.db`).
4. Optionally file/check upstream: relay-only pairings surviving as the sole
   candidate for a server that *has* a reachable `publicOrigin` looks like a
   pairing UX gap in 2.8.x.

## Appendix: the "0.0.0.0" exposure precedent (dev cluster)

Asked what was done on the dev server to allow external traffic, the
answer is a four-layer pattern already in main (not on the `dev`
remote — that branch carries no commits origin/main lacks; `dev/main`
is behind, not ahead):

1. **App binds all interfaces** — `services/dev/prod/values.yaml`:
   playwright MCP args `--host 0.0.0.0` + `--allowed-hosts "*"`
   (DNS-rebinding guard), searxng MCP `MCP_HTTP_HOST: "0.0.0.0"` +
   `MCP_HTTP_PORT: "8080"`.
2. **Transport must be HTTP-native** — stdio→`streamable-http` migration
   per `2026-09-27-debug-mcp-servers-longterm-fix.md` (ToolHive stdio
   re-attach zombies); a bind alone is unroutable without it.
3. **Ingress + TLS** — coderd gets the workspace-app subdomain wildcard
   via `services/dev/prod/values.yaml` key `coder.coder.ingress.host`
   (`"*.dev.scifi.farm"`) + `cluster-wildcard-cert`; MCP hosts ride the
   chart-owned `generic-mcp-ingress.yaml` (`mcp.dev.<domain>/<name>`),
   no per-server ingress entries.
4. **Public leg** — `services/proxy-local/prod/values.yaml` autossh
   `SSH_BIND_IP: 0.0.0.0` (line 400; first landed as commit `f537716e9`
   "Bind remote IP to 0.0.0.0", Nov 2024, `recovery` branch)
   reverse-tunnels lab Traefik to `proxy-remote.spencerslab.com:443`;
   the matching sshd `GatewayPorts` allowance on the remote VPS is host
   config, **not in git** (repo-wide grep finds nothing).

**Relevance to the desktop fix:** re-pairing via publicOrigin needs none
of this — that URL's whole chain (wildcard DNS → proxy-remote edge →
autossh 0.0.0.0 bind → lab Traefik → coderd wildcard ingress → loopback
openchamber) already exists and answers (303 in 34 ms). The 0.0.0.0
question only becomes live if openchamber is exposed *bypassing* the
Coder proxy (LAN bind of :3000): the startup script binds
`--host 127.0.0.1` deliberately ("Coder's app proxy handles auth") and
`OPENCHAMBER_UI_PASSWORD` is unset — so a direct bind must pair with
that password or an auth middleware, or the pod is an open LAN shell.

## Validation performed

- Loopback API timings (opencode 4096 / openchamber 3000) — all fast; rules out
  server capacity.
- `relay/status`, `client-auth/clients`, `client-auth/connection/candidates` —
  relay-only desktop transport confirmed live.
- RTT comparison pod→relay (0.5–0.9 s) vs pod→coder-origin (0.03 s).
- `systematic-debugging` phase order followed; no source changes made — read-only
  investigation; this note is the deliverable.
