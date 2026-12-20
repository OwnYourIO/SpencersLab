# warpgate-ssh-mcp

The SSH-exec MCP server for the AD-252 Warpgate gate (runbook Phase 7). It gives
an agent exactly two tools and nothing else:

- `run_command(target, command)` — runs `command` on `target` through Warpgate and
  returns the outcome.
- `list_targets()` — returns the configured target allowlist.

The server holds one capability and no more: the Warpgate service user's private
key, mounted at run time. It has no file-transfer, tunnel, session, credential or
approval tool, so an agent cannot answer its own pending approval through this
surface (runbook hard rule 5).

## Why it exists

The three candidate servers in the runbook (see `EVALUATION.md`) all speak SSH
through the Node `ssh2` library, expose far more than two tools, keep persistent
connections, and one ships an approval control plane — none can emit the OpenSSH
argv the hard rules depend on. This is the prescribed fallback: a minimal server
around the OpenSSH client.

## What one call does

Each `run_command` spawns **one** `ssh` process — no local shell, no multiplexing,
no connection reuse — with the runbook's fixed argv:

```
ssh -T -p <WARPGATE_PORT> \
  -o BatchMode=yes -o ControlMaster=no -o ControlPath=none -o ForwardAgent=no \
  -o StrictHostKeyChecking=yes -o UserKnownHostsFile=<KNOWN_HOSTS_PATH> \
  <WARPGATE_USER>:<target>@<WARPGATE_HOST> -- <command>
```

The host, port and user come from configuration, never from a tool argument, so a
caller can pick a target but can never redirect the connection. `<command>` is the
last argv element behind `--`; a command containing quotes, a pipe, `$()` or a
newline reaches the target as one argument. `target` is checked against the
allowlist **before** any process is spawned, and an empty allowlist refuses
everything rather than allowing everything.

`<command>` is passed as an argument, not interpolated into a shell string. The
Warpgate target wrapper (`scripts/warpgate-target/approve-exec`, C05) is what
returns exit 77/78/79; this server maps them to a plain "do not retry or rephrase"
statement, so an agent stops instead of trying again:

| exit | result |
|---|---|
| 77 | the command was denied |
| 78 | the approval path failed |
| 79 | the approval request timed out |
| 0 | stdout |
| any other | stdout, stderr and the exit code |

The call timeout is `CALL_TIMEOUT_S` (default 330 s — strictly longer than the 300 s
approval window) and is enforced on the child **process group**, so a hung ssh
cannot outlive the call.

## Configuration (all environment)

| Variable | Meaning |
|---|---|
| `WARPGATE_HOST` | the Warpgate SSH endpoint (fixed) |
| `WARPGATE_PORT` | **required, no default** — 2222 admin, 2223 dev share one address on gpu, so there is no safe default |
| `WARPGATE_USER` | the Warpgate service user; the SSH username becomes `<WARPGATE_USER>:<target>@<WARPGATE_HOST>` |
| `TARGET_ALLOWLIST` | comma list of permitted targets; empty = refuse everything |
| `SSH_KEY_PATH` | path to the service user's private key (mounted from a Secret) |
| `KNOWN_HOSTS_PATH` | known_hosts pinning this instance's host key (read from its admin UI) |
| `CALL_TIMEOUT_S` | per-call timeout, default `330` |

The server refuses to start on a missing or malformed value rather than guessing.

## Runtime hardening

- Runs as uid/gid 65532; the image has no writable state for this process, so C11
  runs it `readOnlyRootFilesystem: true` with a tmpfs (`emptyDir`) at `/tmp` for the
  per-process SSH home.
- The private key is **never** baked into an image layer: it is mounted from a
  Secret volume (tmpfs) at `SSH_KEY_PATH`. C11 mounts it `defaultMode: 0400`; as a
  belt, if the mounted file is group/world-accessible ssh will not use it, so the
  server copies it to a `0600` path under the tmpfs SSH home and selects it with
  `IdentitiesOnly` via `$HOME/.ssh/config` — keeping `-i` out of the fixed argv.
  Only the file's mode and path are ever touched; the key's bytes are never logged.
- The command's bytes and the key never enter a log: the SDK log level is WARNING
  and the child's streams are returned to the caller, not written to the server log.

## Transport

`streamable-http` on `0.0.0.0:8080` at `/mcp`, stateless per request. ToolHive (C11)
proxies it and carries the MCP session; the endpoint stays cluster-internal
(`noIngress`), guarded by the audience-bound ServiceAccount token, and the client
request timeout must exceed `CALL_TIMEOUT_S` (C12 records the option).

## Run / build

```
python3 -m pip install -e .
WARPGATE_HOST=... WARPGATE_PORT=2223 WARPGATE_USER=... TARGET_ALLOWLIST=a,b \
SSH_KEY_PATH=... KNOWN_HOSTS_PATH=... python3 -m warpgate_ssh_mcp
```

The authoritative image build is the lab's
`.forgejo/workflows/build-containers.yaml` fan on the pushed branch (there is no
docker daemon in agent sessions — see the chunk's Review notes). `hadolint` passes
on the Dockerfile. Tests run per directory:

```
python3 -m pytest containers/warpgate-ssh-mcp/tests -q
```
