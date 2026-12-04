# Debug: OpenChamber desktop slow page loads (2026-12-04)

## Symptoms

- OpenChamber **desktop app** (Linux "Laptop" client) loads pages slowly,
  sometimes never.
- OpenChamber **web UI** (Coder app-proxy URL) feels responsive.
- Coder pod restart did not help. Desktop and server both on the latest
  release (2.8.2).

## Environment as verified

- Workspace pod `coder-9539094a-…` on Coder; inside it:
  - `opencode serve` v2.4.4 on 127.0.0.1:4096 (the template startup script
    pins versions; the live Coder template vars run ahead of the repo's
    `terraform.tfvars` pin of openchamber 2.1.0 — known owner-side drift,
    recorded in cf-140 research).
  - `openchamber serve` (@openchamber/web 2.8.2, released 2026-11-30) on
    127.0.0.1:3000, `OPENCODE_SKIP_START=true`, no UI password (Coder's
    app proxy handles auth).
- Pod itself healthy post-restart: load ~1.5, no memory pressure, loopback
  API timings all single-digit ms (`/config`, `/api/config`,
  `/api/git/worktrees` 180 ms).

## Root cause (confirmed): desktop traffic rides the public relay

- `GET /api/client-auth/clients` → the only paired desktop client has
  `usesRelay: true`, `lastTransport: "relay"`, paired to
  `wss://relay.openchamber.dev/ws`.
- `GET /api/openchamber/relay/status` → `state: "connected"`,
  `connectedClients: 1`.
- The pairing (created 2026-10-12) was redeemed with a loopback request
  origin, and `pairingServerCandidates` (core-routes.js) skips loopback
  origins — so the pairing carries **only the relay candidate**; no
  direct URL was ever handed to the desktop.
- Measured cost of that path from the pod side: `relay.openchamber.dev`
  TLS handshake 0.40–0.77 s, full request 0.47–0.92 s per cold
  connection, vs the direct Coder origin at **34 ms**. Every desktop API
  call pays relay hops in both directions on top of that.
- The relay server-side client reaps idle data sockets after **90 s**
  (`DATA_SOCKET_IDLE_TIMEOUT_MS = 90_000`, swept every 30 s in
  `build/server/lib/relay/host-client.js`). Returning to the desktop
  after any idle gap therefore triggers teardown + re-dial (old logs:
  `[Relay] data socket closed … code=1005 after=120s`); with the hosted
  relay's worker-hibernation behaviour (2.5.2 cost change), re-dials can
  stall → "page takes ages / doesn't load". The web UI never touches the
  relay, which is why only the desktop degrades.
- Pod restart cannot fix this: the transport choice is stored in the
  pairing, not the process.

## Aggravating factors (server side, secondary)

- Message-search DB bloat: `~/.config/openchamber/message-search.sqlite`
  317 MB + **319 MB never-checkpointed WAL** for only 336 sessions /
  15 048 messages. Any search/index read drags the OpenChamber event
  loop, multiplying per-request latency on the slow transport.
- Worktree/branch sprawl regrown since the 2026-10-27 cleanup of the
  same failure class: SpencersLab has **60 worktrees** (2.0 GB under
  `~/.local/share/opencode/worktree`) and 94 local branches;
  `opencode.db` 1.9 GB; disk 84 % used. The sidebar/worktree listing is
  the known slow surface.
- The Coder startup script exits 255 every boot (long-lived children
  keep the output pipe open — coder kills on the 10 s grace; services
  survive because of `setsid`, but the workspace shows "startup script
  failed"). Not today's cause, worth fixing in the template later.

## Recommended fixes (user-owned actions, in order)

1. **Restore the direct desktop route the way the dev server did it
   (owner-established, 2026-10-21 ruling):** bind OpenChamber on
   `0.0.0.0` with the `OPENCHAMBER_ALLOW_UNAUTHENTICATED_LAN=true`
   waiver, and have the desktop reach the workspace **via the pod IP**
   (coder tailnet), not through the Coder app proxy. Repo template
   `charts/coder/coder-templates/kubernetes/main.tf` patched on this
   branch to mirror the baked `containers/coder-workspace/
   workspace-startup.sh` (lines 160-168, pinned by
   `tests/coder-workspace/startup-script.sh`). Owner-side legs: push the
   updated template to this Coder server (`tests/coder/` push flow) and
   rebuild the workspace; then point the Laptop client at
   `http://<pod-ip>:3000`.
2. If relay transport must stay for other devices, consider
   **self-hosting the relay** (`openchamber-relay`, `npx wrangler
   deploy`) and pointing `privateRelay.relayUrl` at it — removes the
   far/cold hosted edge.
3. **Trim the server-side bloat** (matches 2026-10-27 plan, same
   checklist):
   - Stop OpenChamber, delete `message-search.sqlite*` (index rebuilds;
     only 336 sessions), or toggle Settings → Chat → Message search
     off/on.
   - Prune merged `cf-*` worktrees/branches;
     `~/.local/share/opencode/worktree` and `snapshot` reclaim ~2.5 GB;
     consider pruning old opencode sessions (1.9 GB `opencode.db`).
4. Optionally file/check upstream: relay-only pairings surviving as the
   sole candidate for a server that *has* a reachable `publicOrigin`
   looks like a pairing UX gap in 2.8.x.

## Appendix: the "then" establishment (dev server), recovered 2026-12-04

Owner asked what the dev server needed for this. Trail of evidence:

- 2026-10-12/13: `67152ea4e feat(dev): add Coder, Forgejo, and GPT
  Researcher` + plan `2026-10-12-feat-add-dev-service.md` — dev cluster,
  coder ingress `*.dev.scifi.farm` + `cluster-wildcard-cert`.
- 2026-10-20/21 (ticket `2026-10-feat-coder-workspace-rebuild`,
  DECISIONS + commits `3713c83d1`, `cc1d43883`, `ad66e586f`): workspace
  rebuilt on the baked `containers/coder-workspace` image;
  DECISIONS 2026-10-20 debug — "OpenChamber not loading after the
  0.0.0.0 bind": OpenChamber **exits** when asked to bind outside
  loopback without UI auth. Interim fix: `random_password.openchamber_ui`
  + `OPENCHAMBER_UI_PASSWORD`. Ruled again 2026-10-21 (human):
  `OPENCHAMBER_ALLOW_UNAUTHENTICATED_LAN=true` instead — no prompt.
  Accepted exposure recorded inline: cluster-net UI on :3000; the
  OpenCode agent API stays loopback-only. **Devices reach OpenChamber
  via the pod IP.**
- Older public leg (2024, still in main): `f537716e9 "Bind remote IP to
  0.0.0.0"` → `services/proxy-local/prod/values.yaml` autossh
  `SSH_BIND_IP: 0.0.0.0` reverse-tunnelling lab Traefik to
  `proxy-remote.spencerslab.com:443`; the matching remote sshd
  `GatewayPorts` is host config, never in git.
- Dev MCP bind pattern (`services/dev/prod/values.yaml`): playwright
  `--host 0.0.0.0 --allowed-hosts "*"`, searxng `MCP_HTTP_HOST:
  "0.0.0.0"` — same lesson shape: bind + routable transport + ingress.

**Correction (same day, owner word):** the first reading here said
re-pairing via publicOrigin needs no new bind — wrong for the desktop.
The established pattern is pod-IP direct with bind+waiver. The plain
`kubernetes` template (what this workspace runs, verified from the live
startup script) has never carried that pair; the baked image (dev
server) has. The repo patch on this branch adds it; pushing the template
and rebuilding the workspace are owner legs (this Coder server keeps its
own template copy, per the documented server-side drift).

## Validation performed

- Loopback API timings (opencode 4096 / openchamber 3000) — all fast;
  rules out server capacity.
- `relay/status`, `client-auth/clients`,
  `client-auth/connection/candidates` — relay-only desktop transport
  confirmed live.
- RTT comparison pod→relay (0.5–0.9 s) vs pod→coder-origin (0.03 s).
- Template patch region bash-parsed (`bash -n` on the extracted
  continuation block: OK); no terraform binary in this workspace, so
  HCL check is by inspection — heredoc passes the continuations to bash
  verbatim and no `${` was introduced.
- `systematic-debugging` phase order followed; code change limited to
  the template bind line + this note.
