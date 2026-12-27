# EXPLORE — post-merge defect: dbus-avahi starter CrashLoopBackOff (AD-403 run 3)

## Ask

Ground the starter rewrite for the deployed dev pod (read-only investigation,
2026-12-26, agent-deploy collection): the `dbus-avahi` initContainer
(`restartPolicy: Always`, `mikebrady/shairport-sync:5.8.2`) CrashLoopBackOffs
with exit 255, 18 restarts. Its two-line log:

```
dbus-daemon[9]: Failed to start message bus: The pid file "/run/dbus/dbus.pid" exists, if the message bus is not running, remove this file
Failed to create runtime directory /run/avahi-daemon/.
```

The shared `/run` emptyDir makes stale state survive container death. The
shairport-sync sidecar spins on "Warning: avahi is not running, sleeping for
5 seconds before trying to start shairport-sync"; main (snapserver 0.35.0)
logged once "(Avahi) Failed to create client: Daemon not running" at startup.
Read-only scout; no edits. Branch self-verified:
`git branch --show-current` => `ad-403-chore-audio-stack-follow-ups-2`,
`HEAD ef12396b3`, clean tree. This is a worktree off main, not the main
checkout, so this file write is sanctioned.

## TL;DR — the defect is two proven mechanisms, not one

1. **dbus stale pid file** — `dbus-daemon --system` refuses to start if
   `/run/dbus/dbus.pid` exists, with *no liveness check* on Linux. The
   current starter never removes it. First line, exactly.
2. **Avahi runtime-dir ownership check under `drop: [ALL]`** — avahi
   `make_runtime_dir()` mkdirs `/run/avahi-daemon/`, `chown`s it to
   `avahi:avahi` (return value ignored), then *verifies* the ownership.
   `chown` needs `CAP_CHOWN`, which `drop: [ALL]` removes, so the chown
   silently fails, the stat check fails, and avahi exits with its
   initial return code `255` — the second line and the exit code, exactly.
   The starter pre-`mkdir`ing the dir as root is *not* itself the bug
   (mkdir `EEXIST` is tolerated); root-owned is the same failing state
   whether the starter or avahi created it.
3. **Latent third leg (unobserved, high-confidence):** both daemons drop
   privileges after creating sockets/pid files (`messagebus` 100:101,
   `avahi` 86:86). `setresuid`/`setresgid` need `CAP_SETUID`/`CAP_SETGID`,
   also removed by `drop: [ALL]`. Fixing only the stale pid files would
   re-expose this: dbus would write its pid, fail the drop, and leave the
   stale pid behind again. The fix must restore those caps too.

## 1. Current chart state — `charts/snapcast/values.yaml`

Values-only app-template 5.0.1 chart (`Chart.yaml`: name `snapcast`,
version `2026.12.3`); all behaviour is in `values.yaml` (205 lines).

**Starter** (`values.yaml:63-86`) — the pod's only dbus/Avahi starter:

```yaml
initContainers:
  dbus-avahi:
    image: docker.io/mikebrady/shairport-sync:5.8.2   # pullPolicy IfNotPresent
    restartPolicy: Always
    command:
      - sh
      - -c
      - "mkdir -p /run/dbus /run/avahi-daemon; dbus-uuidgen --ensure; dbus-daemon --system; exec avahi-daemon --no-chroot"
    securityContext:
      runAsUser: 0
      runAsNonRoot: false
      allowPrivilegeEscalation: false
      capabilities:
        drop: [ALL]          # ← no `add:` — the caps defect lives here
    resources: 10m/32Mi → 128Mi
```

Gaps vs. the daemons' requirements (all proven in §2/§3): no stale
pid/socket removal, no ownership fix for `/run/avahi-daemon`, no
`capabilities.add`. The `;` chain means a dbus failure does not stop
`exec avahi-daemon` — both log lines in one run prove the sequence.

**Sidecar** (`values.yaml:32-58`): `mikebrady/shairport-sync:5.8.2`,
`dependsOn: main`, `env: ENABLE_AVAHI: "0"`, container `runAsUser: 0` /
`runAsNonRoot: false` / drop ALL, no `command`/`args` (so the image's
`./run.sh` entrypoint runs as root). Comment at `:40-43` states the
pairing rationale correctly: `ENABLE_AVAHI=0` is safe only because the
starter writes the pid file `run.sh` waits for unconditionally.

**Shared `/run`** (`values.yaml:160-173`): `persistence.run`,
`type: emptyDir`, `advancedMounts` at `/run` on `main`,
`shairport-sync`, and `dbus-avahi`. This is the stale-state vector:
emptyDir survives container restarts within the pod (only pod recreation
clears it), so pid/socket files outlive the processes that wrote them.

**Pod context** (`values.yaml:87-97`): `hostNetwork: true`; pod-level
`runAsUser`/`runAsGroup`/`fsGroup` 1000, `runAsNonRoot: true` — untouched
by the container-level root overrides. Services are all `ClusterIP`.

Not re-rendered this run: `helm template` fails in this worktree because
`charts/snapcast/charts/` (app-template) is not vendored and read-only
scouting forbids `helm dependency update`. `helm lint` passes (0
failures). The values file above is the render source; the run-2 scout
rendered the same shape. The test suite consequently skips/fails here
on the missing dependency, not on chart content (see §5).

## 2. Image facts — `mikebrady/shairport-sync:5.8.2`, registry-verified

Anonymous Docker Hub reads (no Docker daemon — `/var/run/docker.sock`
absent; manifest index `sha256:28934601…`, amd64 manifest
`sha256:4ef22b3b…`, config `sha256:f84af13f…`, all 5 layers tar-listed
and extracted). Image config:

- `Entrypoint: ["./run.sh"]`, `WorkingDir: /`, `Env: ENABLE_AVAHI=1`
  (plus `PATH`), **no `User`, no `Cmd`** — root by default.
- `command:` on a container replaces the entrypoint in Kubernetes, so
  the starter's `sh -c …` does **not** run `run.sh`; the sidecar (no
  `command`) does. This is the shape the tests assume.

Packages (apk history layer + `lib/apk/db/installed`):
`avahi 0.8-r23`, `dbus 1.16.6-r0` (Alpine 3.23.4 base). Binaries present:
`usr/bin/dbus-daemon`, `usr/bin/dbus-uuidgen`, `usr/sbin/avahi-daemon`,
plus `/usr/share/dbus-1/system.conf` and
`/usr/share/dbus-1/system.d/avahi-dbus.conf`. Both daemons are present
in one image — the Q4 ruling stands.

**Users (final `etc/passwd`/`etc/group`, 4th layer):**

| user | uid | gid | used by |
|---|---|---|---|
| `avahi` | 86 | 86 | avahi-daemon drop target; `org.freedesktop.Avahi` ownership |
| `messagebus` | 100 | 101 | `dbus-daemon --system` drop target |
| `shairport-sync` | 1000 | 1000 | created by the image build; the chart's pod uid |

`avahi-dbus.conf`: only `root` or user `avahi` may own
`org.freedesktop.Avahi`. `system.conf`: `<user>messagebus</user>`,
`<pidfile>/run/dbus/dbus.pid</pidfile>`,
`<listen>unix:path=/run/dbus/system_bus_socket</listen>`.

**`run.sh` (1422 bytes, last layer — the whole sidecar contract):**

```sh
#!/bin/sh
set -e
if [ -z ${ENABLE_AVAHI+x} ] || [ $ENABLE_AVAHI -eq 1 ]; then
  rm -rf /run/dbus/dbus.pid
  rm -rf /run/avahi-daemon/pid
  dbus-uuidgen --ensure
  dbus-daemon --system
  avahi-daemon --daemonize --no-chroot
fi
# … nqptp handling …
while [ ! -f /var/run/avahi-daemon/pid ]; do
  echo "Warning: avahi is not running, sleeping for 5 seconds before trying to start shairport-sync"
  sleep 5
done
export XDG_RUNTIME_DIR=/tmp
exec /usr/local/bin/shairport-sync "$@"
```

- The `ENABLE_AVAHI` guard wraps **only** the daemon-start block
  (pid cleanup, uuidgen, dbus, avahi). `ENABLE_AVAHI=0` changes
  nothing else: the wait loop below is **unconditional**, tests only
  file *existence* (not liveness), and polls every 5 s.
- The wait path is `/var/run/avahi-daemon/pid`; the base image carries
  `var/run -> ../run`, so on the shared emptyDir mount it is the same
  file as `/run/avahi-daemon/pid`. Consequence: a *stale* pid file
  satisfies the sidecar even if avahi is dead — the starter must remove
  it before starting avahi, which the current starter does not do.
- `run.sh`'s stale cleanup (`rm -rf` of both pid files) exists only
  inside the `ENABLE_AVAHI=1` branch — exactly the branch the chart
  disables. The starter was meant to inherit that duty and does not.

Filesystem defaults: `/run` and `/run/dbus` `0755 root:root`
(build layer `mkdir -p /run/dbus`); `/var/lib/dbus` exists, empty;
`/etc/machine-id` present (`0644`). No tmpfiles.d entries for dbus or
avahi in the image — ownership is each daemon's own job (§3).

## 3. Daemon behaviour — source-grounded

### dbus-daemon 1.16.6 (`--system` ⇒ `/usr/share/dbus-1/system.conf`)

- **Stale pid file is fatal, unconditionally.** `bus/bus.c`
  (`bus_context_new`, 1.16.6 tag): if `<pidfile>` exists,
  `dbus_set_error(... "The pid file \"%s\" exists, if the message bus is
  not running, remove this file")` and `goto failed`. The only
  stale-reclaim branch is `#ifdef DBUS_CYGWIN` (`kill(pid, 0)` check);
  Linux has none — a *live* daemon's pid file is refused exactly like a
  dead one's. **Removal before start is mandatory on every restart.**
  The observed first log line is this error verbatim.
- **Socket/pid before privilege drop.** `process_config_every_time`
  binds the listen socket (and `chmod 0777` on the socket path) before
  `_dbus_become_daemon` forks and before
  `_dbus_change_to_daemon_user("messagebus")` runs; the man page states
  the same invariant: "sockets and PID files can be created in a
  location that requires root privileges for writing." So `/run/dbus`
  needs only to be writable by the root starter — **no
  `messagebus:messagebus` chown of `/run/dbus` is required** (chowning
  it would be harmless but is not evidence-backed as needed).
- **The drop needs caps.** `_dbus_change_to_daemon_user` uses
  `capng_change_id` (setresgid/setresuid). `setuid(2)`: `EPERM` if the
  process lacks `CAP_SETUID` (same for `CAP_SETGID`). Under
  `drop: [ALL]` the starter's permitted set is empty, so a dbus child
  that got past the pid check would fail the drop — after the parent
  already exited 0 and wrote the pid file. The child closes stdout/
  stderr by default (`_dbus_become_daemon`), so this failure is
  *invisible* in container logs; only the stale pid/socket it leaves
  behind is observable. This leg is inferred, not live-observed — but
  the fix (caps) covers it either way.
- **machine-id is not the defect.** `dbus-uuidgen --ensure` sets
  `create_if_not_found`: it writes the default
  `/var/lib/dbus/machine-id` only if missing, copying from the
  present `/etc/machine-id` (fallback read in
  `_dbus_read_local_machine_uuid`). The current starter already calls
  it; it runs as root against the container-private `/var/lib/dbus`,
  not the shared `/run`. Keep it.

### avahi-daemon 0.8 (`--no-chroot`, foreground)

- **Startup order** (`avahi-daemon/main.c`, upstream 0.8):
  `daemon_pid_file_is_running()` pre-check (≥0 ⇒ "Daemon already
  running on PID %u") → `make_runtime_dir()` → `drop_root()` →
  `daemon_pid_file_create()` → `run_server()` (contacts dbus;
  `fail_on_missing_dbus=1` by default ⇒ fatal if dbus is down).
  `r` initialises to **255**; every `goto finish` before `run_server`
  returns 255 — the observed exit code.
- **`make_runtime_dir()` is the second log line.** It does
  `mkdir(AVAHI_DAEMON_RUNTIME_DIR, 0755)` tolerating `EEXIST`, then
  `chown(dir, avahi_uid, avahi_gid)` **with the return value
  unchecked**, then `stat`s and requires `S_ISDIR && uid==86 &&
  gid==86`, else logs `"Failed to create runtime directory
  /run/avahi-daemon/."` (the compiled string, trailing slash + period —
  byte-identical to the observed log). `chown(2)`: only a process with
  `CAP_CHOWN` may change a file's owner. Under `drop: [ALL]` the chown
  fails, the dir stays `root:root`, the stat check fails. Pre-`mkdir`
  by the starter changes nothing: the same root-owned dir fails the
  same check. The fix is the capability (and/or pre-chowning with the
  capability present), not removing the starter's `mkdir -p`.
- **Drop target and `--no-chroot`.** Default `drop_root=1`,
  `use_chroot=1`; `--no-chroot` sets only `use_chroot=0`
  (`use_chroot = use_chroot && drop_root`). `drop_root()` does
  `initgroups` + `setresgid` + `setresuid` to `avahi` 86:86 — needs
  `CAP_SETGID`/`CAP_SETUID`, also dropped. `--no-chroot` is correct and
  stays; it never disabled the drop. The pid file and
  `/run/avahi-daemon/socket` are created *after* the drop, by the
  avahi user — hence the runtime dir must be avahi-owned before drop.
- **Compiled runtime dir** (binary strings): `/run/avahi-daemon/`,
  pid `/run/avahi-daemon//pid`, socket `/run/avahi-daemon/socket`.
- **Stale avahi pid handling is ungrounded.** The pre-check delegates
  to libdaemon's `daemon_pid_file_is_running()` (whether it reclaims a
  dead pid was not fetched — the libdaemon clone failed). The starter
  removing `/run/avahi-daemon/pid` before `exec` sidesteps the question
  entirely, mirroring `run.sh`.

## 4. Fix shape the evidence supports

One file, two changes — starter `securityContext` and starter command.
No sidecar, pod, or volume change: the sidecar never starts daemons
(`ENABLE_AVAHI=0`) and needs no caps; the pod-level 1000 context and
the shared emptyDir stay.

**Capabilities — `drop: [ALL]` + `add: [CHOWN, SETUID, SETGID]`:**

- `CHOWN` — avahi's `make_runtime_dir` chown (and any starter
  pre-chown of `/run/avahi-daemon`).
- `SETUID`, `SETGID` — dbus drop to `messagebus` and avahi
  `drop_root` (`initgroups`/`setresgid`/`setresuid`).
- Nothing else: socket `chmod 0777` is done by the root process as
  owner; no `DAC_OVERRIDE`, `NET_BIND_SERVICE`, or `FOWNER` is needed
  by any evidenced path. Prior art: `charts/prowlarr/values.yaml:37-42`
  (root initContainer, `drop: [ALL]` + `add: [CHOWN, FOWNER]`,
  "Documented deviation"), `charts/slskd/values.yaml:31-37` (drop ALL +
  CHOWN/DAC_OVERRIDE/FOWNER).

**Command — idempotent, stale-state-proof, dbus before avahi:**

```sh
rm -f /run/dbus/dbus.pid /run/dbus/system_bus_socket /run/avahi-daemon/pid /run/avahi-daemon/socket; mkdir -p /run/dbus /run/avahi-daemon; chown 86:86 /run/avahi-daemon; dbus-uuidgen --ensure; dbus-daemon --system; exec avahi-daemon --no-chroot
```

Why each piece, in order:

1. `rm -f` of both pid files **and** both socket files first — dbus
   refuses any existing pid file (§3); a stale socket file blocks the
   bind; avahi's pre-check and the sidecar's existence-only wait are
   both fooled by stale files. `rm -f` (not `rm -rf`) suffices; the
   directories are recreated next. This is the one change that makes
   restarts on the shared emptyDir survivable.
2. `mkdir -p` both dirs (idempotent; EEXIST is fine for both daemons).
3. `chown 86:86 /run/avahi-daemon` — pre-empt `make_runtime_dir`'s
   check. It now succeeds because `CHOWN` is added; avahi's own chown
   would also succeed with the cap, so this is belt-and-braces, not
   the sole mechanism. Do **not** chown `/run/dbus` to `messagebus` —
   unneeded (§3). Do not drop the starter's `mkdir -p` on the theory
   that pre-creating is the bug; it is not.
4. `dbus-uuidgen --ensure` — unchanged, idempotent.
5. `dbus-daemon --system` — unchanged; forks, binds the socket before
   the parent exits, then drops to `messagebus` (now possible).
   No readiness wait is evidenced as needed: the listen precedes the
   fork. `exec avahi-daemon --no-chroot` — unchanged, foreground
   (the `restartPolicy: Always` PID-1 contract); avahi now passes
   `make_runtime_dir`, drops root, writes its pid file, and the
   sidecar's wait loop sees a *live* daemon's pid file.

Keep the `;` chain as-is: `dbus-daemon`'s parent exit code does not
report the child's drop result, so `set -e` would not catch the one
failure that matters; the caps fix removes it instead.

**Still ungrounded / decide at dev time:** (a) whether the starter's
pre-chown is worth keeping vs. relying solely on avahi's own chown
with `CHOWN` added — both are evidence-backed; this report recommends
keeping both for defence in depth; (b) `fsGroup: 1000`
`OnRootMismatch` vs. the emptyDir root — nothing in the observed log
implicates it, and the starter runs as root; (c) snapserver's
one-shot `publish()` miss (run-1 `EXPLORE.md` grounded 0.28 only; the
0.35 publish behaviour was not re-verified here) — the starter
staying up is what makes the one-shot publish succeed, which is why
the live read-back (§5) must check it, not just the starter's log.

## 5. Existing tests — `charts/snapcast/tests/test_ad403_sidecar.py`

395 lines, 9 tests, helpers `_render()` (helm template), `_deployment`,
`_container_by_name`, `_volume_for_mount`, `_is_daemon_starter` /
`_starter_occurrences` / `_values_starter_occurrences` (starter = named
`dbus-avahi` or a command containing `dbus-daemon`/`avahi-daemon`).

**Starter-touching arms and what the fix does to them:**

- `test_exactly_one_dbus_avahi_initcontainer_starter` (:291-335):
  exactly one initContainer named `dbus-avahi`, `restartPolicy:
  Always`, image `docker.io/mikebrady/shairport-sync:5.8.2`, root +
  `runAsNonRoot: false`, `"ALL" in capabilities.drop`, invocation
  contains both daemons, one shared `/run` volume across
  main/sidecar/starter. **The fix passes it unchanged** (drop ALL and
  both daemons stay). It asserts *neither* `capabilities.add` *nor*
  any part of the command beyond the two daemon substrings — it needs
  strengthening, never weakening.
- `test_sidecar_shares_run_emptyDir_as_root_consumer` (:256-287):
  sidecar root/drop-ALL/`ENABLE_AVAHI=0`. Unaffected — and a new arm
  should pin that the *sidecar* gains **no** `add:` caps.
- `test_enable_avahi_zero_is_paired_with_the_starter` (:384-395):
  pairing only. Unaffected.
- `test_snapserver_pipe_source_unchanged_and_exactly_one_dbus_avahi_starter`
  (:161-197): exactly one starter in render and values, `mdns-repeater`
  banned. Unaffected by the command/caps fix.

**New arms a stale-state-proof starter needs:**

1. Starter `capabilities.add` is exactly `{CHOWN, SETUID, SETGID}`
   (exact set — cap creep is the failure mode; a superset assertion
   would let a future edit re-add the full default set unnoticed).
2. Starter command, in string order: `rm -f` of
   `/run/dbus/dbus.pid`, `/run/dbus/system_bus_socket`,
   `/run/avahi-daemon/pid` (and socket) **before** `dbus-daemon`;
   `mkdir -p` both dirs; `chown` of `/run/avahi-daemon` to
   `86:86`/`avahi:avahi`; `dbus-uuidgen --ensure`;
   `dbus-daemon --system`; `exec avahi-daemon --no-chroot` last
   (assert `exec` precedes `avahi-daemon`, not just presence).
3. Negative: sidecar `securityContext` still has no `add:` and still
   `ENABLE_AVAHI=0`; exactly-one-starter count unchanged.

**What pytest cannot prove:** the defect was runtime. The plan needs a
live read-back (agent-deploy collection shape): starter stays up with
no 255, `/run/dbus/dbus.pid` + `/run/avahi-daemon/pid` present, the
sidecar passes its wait and starts `shairport-sync`, and snapserver's
one-shot Avahi publish succeeds. Baseline here: 8 failed / 1 passed
with helm on PATH — all 8 failures are the missing vendored
`app-template` dependency (`helm template` error), not chart content;
without helm on PATH the file skips (9 skipped).

## 6. Prior art in the repo

- **No dbus/Avahi starter, no `/run` volume, no `/run/dbus` or
  `/run/avahi` path anywhere else.** The only other avahi mention is
  ledfx's entrypoint-override ConfigMap
  (`services/home/prod/values.yaml:489-493`:
  `avahi-daemon --daemonize --no-drop-root` inside the ledfx image's
  own entrypoint — stays root, private `/run`, no drop, no sharing;
  not a precedent for this shape). The only other `/run/dbus` hit is
  commented-out LMS entrypoint lines (`services/home/prod/values.yaml:
  595-597`).
- **Drop-ALL + `add:` is the house shape** for root containers that
  must chown/setuid: prowlarr initContainer (above), slskd, radiance
  (`add: [IPC_LOCK]`), tvheadend.
- **`restartPolicy: Always` initContainer** precedent:
  `charts/forgejo-runner/values.yaml` (dind sidecar).
- **`emptyDir` + `advancedMounts`** precedent in this same chart
  (`persistence.tmp`), plus `charts/mosquitto`, `charts/llama-swap`
  (`shm`).

## Commands run

- `git branch --show-current; git rev-parse --short HEAD; git status`
  => `ad-403-chore-audio-stack-follow-ups-2`, `ef12396b3`, clean.
- Registry reads (anonymous, read-only): Docker Hub
  `mikebrady/shairport-sync:5.8.2` manifest index + amd64 manifest +
  config + all 5 layer tar listings/extractions (`run.sh`, `etc/passwd`
  and `etc/group` per layer, `system.conf`, `avahi-dbus.conf`,
  `avahi-daemon.conf`, `etc/machine-id`, `var/run -> ../run`,
  `lib/apk/db/installed` versions, binary strings for the compiled
  `/run/avahi-daemon/` path and error text).
- Upstream source (shallow clones, read-only): dbus `dbus-1.16.6`
  (`bus/bus.c` pid-file refusal, socket-before-drop ordering,
  `bus/audit.c` capng drop; `dbus-sysdeps-unix.c` machine-id fallback,
  `tools/dbus-uuidgen.c` `--ensure` semantics), avahi 0.8 HEAD
  (`avahi-daemon/main.c` `make_runtime_dir`/`drop_root`/startup
  order, initial `r = 255`); Debian man pages for `dbus-daemon(1)`,
  `avahi-daemon(8)`, `chown(2)`, `setuid(2)`.
- `helm lint charts/snapcast` => pass (dependency warning only);
  `helm template` => fails: app-template not vendored in this worktree.
- `python3 -m pytest charts/snapcast/tests/test_ad403_sidecar.py -q`
  with `PATH=$HOME/.local/bin:$PATH` => 8 failed / 1 passed, all
  failures the missing app-template dependency; without helm on PATH
  => 9 skipped.
- `docker info` => no daemon (`/var/run/docker.sock` absent); all
  image facts came from registry tar listings.
- libdaemon `daemon_pid_file_is_running()` source: clone failed
  (GitHub/GitLab auth in this sandbox) — left ungrounded, sidestepped
  by the starter's `rm`.