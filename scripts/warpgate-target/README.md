# Target-side artifacts for the Warpgate gate (AD-252 runbook Phase 5/6)

These files are the enforcement point of the whole design: on each SSH
target, they decide whether a command runs. Nothing here runs in the
cluster — an operator installs them as root, one target at a time, with a
root console open. If everything in the cluster were destroyed tomorrow,
these files are still what decides.

## Per-target order of operations (addendum Phase 5)

Run the steps in this order, one target at a time, with a root session open
until a new connection is proven to work (hard rule 6). `bootstrap-target.sh
--state migration` performs steps 1 through 6 in one pass; step 7 is the
Warpgate-side flip.

1. **clock** — confirm the offset is under 10 s (`chronyc tracking`, or
   `timedatectl show -p NTPSynchronized --value` plus a manual check). The
   installer refuses at ≥ 10 s: a five-minute certificate plus a drifting
   clock is V-7 passing at install time and every login failing afterwards.
2. **CA** — install the two CA public keys that C15's
   `openbao-ssh-setup.sh` printed under `/etc/ssh/ca/`, root-owned 0644, via
   `--dev-ca` / `--admin-ca`. The installer refuses any file that is not one
   `ssh-ed25519` line and prints each fingerprint. The keys are never in
   Git.
3. **principals** — the installer writes `/etc/ssh/principals/agent-dev`
   and `/etc/ssh/principals/agent-admin` (one line each) from `principals/`,
   root-owned, dir 0755, files 0644.
4. **drop-in** — install the migration drop-in as
   `/etc/ssh/sshd_config.d/90-agents.conf`. It carries `LogLevel VERBOSE`
   globally (Phase 5 step 4), and its two address-matched blocks name only
   their own path's CA key and principals file.
5. **sshd -t** — the installer runs it before touching the running daemon
   and refuses on failure: nothing goes live and nothing is removed on a
   config that fails.
6. **reload** — `systemctl reload sshd`, then read the shape back with
   `bootstrap-target.sh --check-sshd` (V-7 and V-9 answered from the host,
   no live session needed).
7. **switch** — flip the target in Warpgate to certificate authentication
   (C18's values flip). Open one session; V-8's log line must read
   `ED25519-CERT … ID warpgate:<user>:<session>`.

Gate: V-7, V-8 and V-9 pass on the target, and the base runbook's Phase 6
gate still passes.

## Files in this directory

| File | What it is |
|---|---|
| `approve-exec` | The `ForceCommand` wrapper. Asks the approval service to authorize one exact command, runs the approved bytes, and refuses everything else. Exit codes: `0` ran, `77` denied, `78` approval path failed, `79` nobody answered. |
| `sshd-90-agents-migration.conf` | The MIGRATION-state drop-in: the two `Match` blocks trust each path's CA and still read the static key file, so keys and certificates work side by side until the burn-in ends. |
| `sshd-90-agents.conf` | The FINAL-state drop-in: the same two blocks with `AuthorizedKeysFile none`. The two files differ in exactly those two lines and nothing else. |
| `principals/principals-agent-dev`, `principals/principals-agent-admin` | One line each; installed to `/etc/ssh/principals/%u`. |
| `bootstrap-target.sh` | Creates `agent-dev`/`agent-admin`, their keys, the sudo rules and the cron/at denial; installs the CA keys, the principals files and the drop-in for the state you name; reports the runbook's negative checks. |
| `agent-admin.sudoers` | The I-6 allowlist as two placeholder entries with the shape `NOPASSWD` needs. |
| `README.md` | This procedure and the phase gates. |

## Rollback, at every point before Phase 6

Switch the target back to its stored key in Warpgate: the key file is still
on the target until Phase 6 step 2, and the migration drop-in still reads
it. That is the whole rollback — no console access needed, and the
`restrict,from=` authorized_keys prefix story in
`.agents/notes/warpgate-network-ground.md` stays true for as long as the
static key does; it dies with Phase 6 step 2, when the CA story above takes
over.

## Burn-in (Phase 6 step 1, BURN_IN = 7 days default)

Watch, per target:

- failed signs in the OpenBao audit log,
- certificate rejections in the target's sshd logs (the `VERBOSE` level is
  what makes V-8's line and any rejection visible),
- clock offsets (the ≥ 10 s gate applies to the running target too, not
  only at install),
- `77`/`78`/`79` from the wrapper — `78` and `79` mean the approval path or
  nobody answered, and the command did not run.

## Phase 6, per target (finalization)

Only after the burn-in ends (hard rule 1):

```sh
./bootstrap-target.sh --paths both --state final --i-have-a-console-open
./bootstrap-target.sh --paths both --check-sshd   # rerun V-9
```

`--state final` is the only path that removes anything: it swaps the drop-in
to the final file, runs `sshd -t`, and only then removes the two agent
`authorized_keys` files, printing exactly what it removed (path, line count,
sha256). `--state migration` never deletes a key file. After every target is
final: remove the old client keys from both Warpgate instances (runbook
O-13), restrict the Warpgate users to their MCP pod source range, and set up
the 30-day MCP key rotation.

## Before you start

* **Web front door (admin path).** The admin UI and the browser web-SSH
  are served at `https://ssh.spencerslab.com` (the public alias, AD-252
  C27 — web front door only; the SSH CLI stays on the node address at
  2222/2223). The LAN host `https://warpgate-admin.gpu.spencerslab.com`
  also still answers.
* **One target at a time.** Keep a root console or an out-of-band session
  open for the whole operation (runbook hard rule 8), and prove a *second*
  SSH connection works before you close the first.
* `<PLACEHOLDER: …>` tokens mark what the operator or another chunk
  supplies. The script refuses to install while any is left in place. The
  public client keys come from C10's export out of each Warpgate instance;
  the target list is I-5; the sudo list is I-6; the console method and the
  window are I-13.
* **The pinned address is the gpu node's LAN address**, `10.0.22.205`, and
  it is one address for both paths: both bastions leave the cluster from
  there. It refuses every other source on the LAN. The dev/admin path split
  now lives in the certificates — each `Match` block names only its own
  path's CA key (D-7/D-G, with the live reads in
  `.agents/notes/warpgate-network-ground.md`). It is a node address, not a
  reserved VIP: **verify it live at apply time**, and again after any
  renumber.
* `shellcheck` is not installed in agent sessions, so CI or the operator
  runs it: `shellcheck scripts/warpgate-target/*`. The local legs are
  `bash -n` plus `bash scripts/warpgate-target/approve-exec selftest`.

## Wrapper and host token (unchanged from C05)

1. **Wrapper and config.** The wrapper runs as the connecting agent account,
   not as root; the file is root-owned so the account cannot edit it.

   ```sh
   install -d -m 0755 -o root -g root /etc/approve-exec
   install -m 0755 -o root -g root approve-exec /usr/local/sbin/approve-exec
   install -m 0644 -o root -g root /dev/null /etc/approve-exec/config   # then edit it
   ```

   `/etc/approve-exec/config` holds four values and no secret:

   ```sh
   APPROVAL_URL="https://approvals.gpu.spencerslab.com"
   CA_FILE="/etc/approve-exec/ca.crt"
   TOKEN_FILE="/etc/approve-exec/warpgate-shared/<hostname>.token"
   TIMEOUT_S=300
   ```

   `TOKEN_FILE` is named `<host>.token` because that name *is* the host
   identity the approval service checks the presented token against; a file
   whose name and token disagree is refused by the service and the wrapper
   exits `78`.

2. **The host token.** It is the `warpgate-shared` per-target token from
   Bitwarden — created by the operator, never written to this repository,
   never generated here. The group that may read it contains only the two
   agent accounts:

   ```sh
   getent group warpgate-exec >/dev/null || groupadd warpgate-exec
   usermod -aG warpgate-exec agent-dev
   usermod -aG warpgate-exec agent-admin
   chown root:warpgate-exec /etc/approve-exec/<hostname>.token
   chmod 0640 /etc/approve-exec/<hostname>.token
   ```

   The token can create and poll requests for this host and nothing else. It
   cannot approve anything, which is why holding it is not an approval
   capability.

## Base Phase 6 gate, per target

Run each leg from the matching Warpgate instance, and record the command,
its output and a timestamp. An unanswered request must never have run
anything: write a marker file in the command and check that it never
appears.

| Check | Expected |
|---|---|
| `ssh -T -p 2222 mcp-admin:<target>@10.0.22.205 true` → tap Approve | waits, returns `0` |
| same, tap Deny | `77`, `DENIED` on stderr |
| same, nobody answers | `79` after 300 s, no marker file |
| stop the approval service, then run a command | `78`, no marker file |
| stop ntfy, then run a command | `78` (publish refused → `502`), command never ran |
| `ssh -tt … true` | no PTY; the wrapper still gates it |
| `sftp`, `scp` | fail: a subsystem request names no command, so the wrapper refuses it before asking |
| `ssh -L`, `-R`, `-D` | fail |
| `ssh` as `agent-dev` from any other address | authentication fails |
| dev path, approved `sudo -n true` | fails |
| admin path, approved `sudo -n <allowlisted command>` | succeeds |
| admin path, approved `sudo -n /bin/sh` | fails |
| approved `printf x > ~/.shrc` and `> /etc/ssh/authorized_keys/agent-dev` | both fail |

Legacy `scp -O` is the one transfer path that reaches the wrapper as an
ordinary command (`scp -t …`), so it appears in a notification rather than
being refused outright: deny it, and prefer the SFTP-backed default on both
ends.

## What the wrapper guarantees, in the runbook's words

> The approver sees one string, and that string can be a whole program
> (`sh -c`, a pipe to an interpreter, an encoded payload). The wrapper
> guarantees the approved bytes are the bytes that run; it does not make
> them safe.

The selftest pins the first half: the argv handed to `/bin/sh -c` is the one
string whose SHA-256 was sent, including quotes, pipes, `$()` and newlines,
and the hash is computed before anything touches the bytes. The second half
is what the `Match` blocks, the locked password, the unwritable home, the
group membership report and the sudo rules are for.

Every failure path denies. There is no path that approves a command without
the approver's token, no command that is exempt, nothing remembered between
runs, and no behaviour that changes when the approval service is down — an
unreachable service, a certificate that will not verify, a non-2xx answer or
an unparseable body all exit `78`.

## Reading the exit codes

The MCP server maps `77`/`78`/`79` to a do-not-retry statement, so the agent
sees a plain refusal and stops. `78` and `79` mean the same thing about the
target: the command did not run. `77` means a human read it and said no.