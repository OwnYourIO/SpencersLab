# EVALUATION — SSH-exec MCP server candidates (AD-252 C04, AC1)

The runbook (Phase 7) names three candidate projects and tells us to read each
at a pinned commit, then write our own if none meets every requirement. Each was
read at its HEAD on 2026-12-17. A requirement is disqualifying on its own.

The requirements, from the runbook's Phase 7 list and `chunks/C04.md`:

| # | Requirement |
|---|---|
| R1 | Tool surface is `run_command(target, command)` and `list_targets()` only — no file transfer, tunnel, session, credential or approval tool |
| R2 | `target` is checked against a fixed allowlist; the host, port and user are fixed in configuration, never tool arguments |
| R3 | Each call spawns one OpenSSH process with the runbook's argv (`BatchMode=yes`, `ControlMaster=no`, `ControlPath=none`, `ForwardAgent=no`, `StrictHostKeyChecking=yes`, pinned `UserKnownHostsFile`, `-- <command>`), never a local shell |
| R4 | The known-hosts file pins that instance's SSH host key |
| R5 | 330 s call timeout enforced on the child process group |
| R6 | Returns stdout, stderr and the exit code; 77/78/79 map to a do-not-retry statement |
| R7 | Non-root, read-only root filesystem, key from a Secret written only to a memory-backed volume |
| R8 | Built from a pinned base image |

## lomehong/agent-ssh — `ae05eead37bb86b395df43355f5984f5100a2c0e` (2026-10-17)

TypeScript; `package.json` depends on `ssh2` / `@types/ssh2`.

- **R1 — fail.** Beyond `run-command` there are `src/tools/file-tools.ts` (file
  transfer) and `src/tools/forward-tools.ts` (tunnels), and `src/ssh/sftp.ts`.
  `run-command` takes a `session` argument that "run[s] in an existing
  interactive session (stateful)" — persistent session state.
- **R2 — fail.** The endpoint is a `profile` **tool argument**; the caller picks
  the host per call, which is exactly what R2 forbids.
- **R3 — fail.** `ssh2` is an in-process JavaScript SSH client, not the OpenSSH
  binary, so the runbook's argv cannot be produced at all; commands are built with
  a shell-quoting sanitizer (`src/guard/sanitizer.ts`), not a fixed argv.

**Verdict: disqualified** — R1, R2 and R3 each disqualify.

## tufantunc/ssh-mcp — `cd9118c3d7cc2531940fac7d95195e495fef382c` (2026-12-14)

TypeScript; `package.json` depends on `ssh2` / `@types/ssh2`.

- **R1 — fail.** `src/ssh/session-manager.ts`, `src/ssh/reaper.ts` and
  `src/ssh/connection-registry.ts` are persistent session/connection machinery —
  session state and connection reuse on the agent path.
- **R3 — fail.** Again `ssh2`, not the OpenSSH argv; a `ConnectionRegistry` reuses
  one connection across calls, which is multiplexing/state — forbidden by hard
  rule 5 (one command, one process, no reuse). `src/policy/shell-grammar.ts`
  parses the command as a shell grammar rather than carrying it as one argv
  element.
- **R2 — fail.** `src/config/ssh-config/*` reads and resolves the user's
  `ssh_config`, so host/port/user are merged per-host from arbitrary config rather
  than one fixed Warpgate endpoint.

**Verdict: disqualified** — R1, R2 and R3 each disqualify.

## bvisible/mcp-ssh-manager — `023093854cc5378a557d6ea8f94bd16e8f5adacc` (2026-12-17)

JavaScript; depends on `ssh2`.

- **R1 — fail.** `src/tool-registry.js` states "Total: 37 tools across 6 groups",
  including `ssh_upload` / `ssh_download` / `ssh_sync` (file transfer),
  `ssh_session_start` / `ssh_session_send` / `ssh_session_close` (sessions),
  `ssh_tunnel_create` / `ssh_tunnel_list` / `ssh_tunnel_close` (tunnels),
  `ssh_key_manage` (credential access) and `ssh_execute_sudo` (privilege
  escalation).
- **Hard rule 5 / R1 — fail.** `src/approval.js` is a human-in-the-loop approval
  control plane the surface can consult ("pause an action and ask a person"). That
  is an agent-reachable approval capability, which the runbook forbids outright.
- **R3 — fail.** `ssh2` plus `src/shell-quote.js` / `src/shell-segments.js` — shell
  parsing, not one fixed OpenSSH argv.

**Verdict: disqualified** — R1, the approval capability, and R3 each disqualify.

## Outcome

All three fail multiple single-disqualifying requirements. They share the same
root cause for R3: every one is a Node `ssh2` client that speaks SSH in-process,
so none can emit the runbook's OpenSSH argv (`BatchMode`, `ControlMaster=no`, the
pinned `UserKnownHostsFile`, `-- <command>`) that the hard rules depend on; all
three carry file-transfer/tunnel/session tools and persistent connection state, and
one ships an approval control plane. RESEARCH left this row open and the runbook
prescribes the fallback: **the server is written here** (`warpgate_ssh_mcp/`), one
argv per command around the OpenSSH client, with the two-tool surface and the
allowlist gate the candidates could not meet.
