# EXPLORE — disable IPv6 in Avahi (AD-403 run 4, follow-ups-3)

## Ask

The `dbus-avahi` starter stays up after run 3 (idempotent command +
`CHOWN`/`SETUID`/`SETGID`), but its logs churn on veth IPv6 link-local
addresses (`fe80::…`). The owner does not use IPv6 and wants it disabled
in Avahi. Ground the mechanism: current chart state, the shipped image's
Avahi config and CLI surface, the exact disable key and what it stops,
the delivery shapes that can carry the config into the starter, the
existing test arms, and prior art. Read-only scout; no edits outside
this file.

Branch self-verified: `git branch --show-current` =>
`ad-403-chore-audio-stack-follow-ups-3`, `HEAD 3d4366bcf`, clean tree.
This is a worktree off main, not the main checkout, so this file write
is sanctioned.

## TL;DR — the brief's key is wrong; the delivery shape is a ConfigMap

1. **`disable-ipv6=yes` does not exist in Avahi 0.8.** It appears
   nowhere in the upstream 0.8 source, the shipped binary's strings, or
   the man page. Setting it is **fatal**: the parser rejects unknown
   keys with `Invalid configuration key "disable-ipv6" in group
   "server"` and the daemon exits 255 (see §3). The real key is
   **`use-ipv6=no`** in `[server]`.
2. **`use-ipv6=no` alone stops the IPv6 socket, the IPv6 multicast
   join, and IPv6 packets — but not necessarily the `fe80::` log
   churn.** Avahi still creates an `INET6` interface object per
   hardware interface whenever `publish_aaaa_on_ipv4` is on, and that
   defaults to **yes** in code (the shipped conf leaves it commented).
   Every netlink `RTM_NEWADDR`/`RTM_DELADDR` then still logs
   `Registering new address record for fe80::…` / `Withdrawing …`.
   The complete fix needs a second key: **`publish-aaaa-on-ipv4=no`**
   in `[publish]`. With both, no `INET6` interface is ever created and
   IPv6 addresses are ignored at the netlink handler (§3).
3. **Delivery: a chart-rendered ConfigMap mounted at the default path
   `/etc/avahi/avahi-daemon.conf`, starter command unchanged.** This
   is the only shape the evidence supports that needs no command
   edit, no quoting, and no `--file` flag — the daemon reads the
   default path automatically, before any chroot/drop, and a missing
   file is fatal, so the kubelet's pre-start mount makes presence
   guaranteed or loud (§4, §6). Writing from the starter command or a
   `--file` on `/run` both work but are strictly worse (§4).

## 1. Current chart state — `charts/snapcast/values.yaml`

Values-only app-template 5.0.1 chart (`Chart.yaml`: name `snapcast`,
version `2026.12.4`); all behaviour lives in `values.yaml` (213
lines). The starter is run 3's shape, verbatim:

```yaml
initContainers:
  dbus-avahi:                                   # values.yaml:63-94
    image: docker.io/mikebrady/shairport-sync:5.8.2   # pullPolicy IfNotPresent
    restartPolicy: Always
    command:                                    # values.yaml:74-77
      - sh
      - -c
      - "rm -f /run/dbus/dbus.pid /run/dbus/system_bus_socket /run/avahi-daemon/pid /run/avahi-daemon/socket; mkdir -p /run/dbus /run/avahi-daemon; dbus-uuidgen --ensure; dbus-daemon --system; exec avahi-daemon --no-chroot"
    securityContext:                            # values.yaml:78-88
      runAsUser: 0
      runAsNonRoot: false
      allowPrivilegeEscalation: false
      capabilities:
        drop: [ALL]
        add: [CHOWN, SETUID, SETGID]
    resources: 10m/32Mi → 128Mi
```

Facts that constrain the fix:

- The starter is the pod's **only** daemon launcher. The sidecar
  (`values.yaml:32-58`) sets `ENABLE_AVAHI: "0"` and never invokes
  `avahi-daemon`; `main` (snapserver) is an Avahi *client*, not a
  daemon. Any Avahi config delivery therefore needs only the starter
  — mounting it into `main` or the sidecar would be dead weight.
- The starter has **no `readOnlyRootFilesystem`** (the only
  `readOnlyRootFilesystem` mention in the chart is a sidecar test
  assertion at `tests/test_ad403_sidecar.py:282-284`), so its
  container-private root filesystem *is* writable — shape (a) in §4
  is physically possible. It is not needed.
- The starter's only volume is the shared `/run` emptyDir
  (`persistence.run`, `values.yaml:168-181`, `advancedMounts` at
  `/run` on `main`, `shairport-sync`, and `dbus-avahi`). Nothing else
  is mounted into the starter today.
- Existing daemon config in this chart is already ConfigMap-based:
  `configMaps.snapserver-conf` (`values.yaml:142-156`, mounted via
  `globalMounts` at `/etc/snapserver.conf`) and
  `configMaps.shairport-conf` (`values.yaml:157-166`, mounted via
  `advancedMounts` on the sidecar alone at
  `/etc/shairport-sync.conf` with `subPath`). The naming law is
  pinned in the comments at `:193-202`: the persistence entry's
  `name: "{{ .Release.Name }}-shairport-conf"` must match the
  app-template-rendered ConfigMap `<release>-<configMap id>`, because
  the dev appset deploys the chart directly with release
  `dev-snapcast`. A new `avahi-conf` entry follows the same law.
- No Avahi config, `use-ipv6`, `disable-ipv6`, or `fe80` reference
  exists anywhere in `charts/snapcast/` today (grep, clean).

## 2. Image facts — `mikebrady/shairport-sync:5.8.2`, registry-verified

Anonymous Docker Hub reads, no Docker daemon (`/var/run/docker.sock`
absent). Index digest `sha256:f1529bba…`; amd64 manifest
`sha256:4ef22b3b…` (matches run 2's read); config
`sha256:f84af13f…`; all 5 layers tar-listed and extracted. Image
config: `Entrypoint: ["./run.sh"]`, `WorkingDir: /`,
`Env: ENABLE_AVAHI=1`, no `User`, no `Cmd` — root by default, and a
Kubernetes `command:` replaces the entrypoint, so the starter's
`sh -c …` never runs `run.sh` (run 2 `EXPLORE.md` §2).

Packages (`lib/apk/db/installed`, layer 2): `avahi 0.8-r23`,
`dbus 1.16.6-r0` on Alpine 3.23.4. Binaries: `usr/sbin/avahi-daemon`
(129,368 bytes), `usr/bin/dbus-daemon`, `usr/bin/dbus-uuidgen`.

**`/etc/avahi/avahi-daemon.conf` ships, in layer 2, and no later
layer whiteouts it** (layer 3 only whiteouts
`etc/avahi/services/*.service`). It is `0644 root:root`, 1,807
bytes, and is byte-identical to upstream Avahi 0.8's template except
`[wide-area] enable-wide-area` (commented here; upstream ships it
`yes`). Its relevant content:

```ini
[server]
use-ipv4=yes
use-ipv6=yes          # ← the only IPv6 line, and it is ACTIVE
#allow-interfaces=eth0
#deny-interfaces=eth1
ratelimit-interval-usec=1000000
ratelimit-burst=1000

[publish]
publish-hinfo=no
publish-workstation=no
#publish-aaaa-on-ipv4=yes     # ← commented: code default (yes) applies
#publish-a-on-ipv6=no
```

There is **no `disable-ipv6` line — commented or otherwise** — and
no other IPv6-disabling key. Today the starter therefore runs with
IPv6 fully on: both sockets, `INET6` interfaces, AAAA publishing.

**`avahi-daemon --help`:** the binary is musl-dynamic and cannot run
on this glibc host (interpreter `ld-musl-x86_64.so.1` missing), so
the help text was taken from the binary's strings and cross-checked
against upstream `avahi-daemon/main.c` (v0.8 tag, same text):

```
    -f --file=FILE     Load the specified configuration file instead of
                       /etc/avahi/avahi-daemon.conf
       --no-chroot     Don't chroot()
       --no-drop-root  Don't drop privileges
    -D --daemonize     Daemonize after startup (implies -s)
    -s --syslog        Write log messages to syslog(3) instead of STDERR
    -k --kill          Kill a running daemon
    -r --reload        Request a running daemon to reload static services
    -c --check         Return 0 if a daemon is already running
    -V --version       Show version
    -h --help          Show this help
```

So: **`--file` exists** (short `-f`, `FILE` as a separate or
`--file=FILE` argument). There is **no environment-variable or
command-line substitute for a config key** — no `--use-ipv6` /
`--disable-ipv6` flag, and the only `getenv()` calls in the daemon
are `DBUS_SYSTEM_BUS_ADDRESS` and systemd socket-activation
variables (`sd-daemon.c`), never config. Configuration is
file-only, via the default path or `--file`.

**Default-path reading with `--no-chroot`:** yes. The compiled-in
default is `/etc/avahi/avahi-daemon.conf`
(`-DAVAHI_CONFIG_FILE="$(pkgsysconfdir)/avahi-daemon.conf"`,
`Makefile.am:35`; the string is present in the binary). It is read
by `load_config_file()` at `main.c:1607`, before `run_server()`,
before any `chroot()`/`drop_root()` — `--no-chroot` only gates the
chroot step, never the config read. A missing or unreadable config
file is **fatal**: `avahi_ini_file_load()` returns `NULL`
(`ini-file-parser.c:42-44`), `load_config_file()` returns `-1`, and
the daemon exits with its initial return code 255.

## 3. The disable mechanism — what stops, what does not

Source-grounded on the Avahi 0.8 tag (shallow clone, read-only),
cross-checked against the shipped binary's strings.

### The key is `use-ipv6=no`, not `disable-ipv6=yes`

`avahi-daemon/main.c:652-655` parses exactly two family keys in
`[server]`:

```c
else if (strcasecmp(p->key, "use-ipv4") == 0)
    c->server_config.use_ipv4 = is_yes(p->value);
else if (strcasecmp(p->key, "use-ipv6") == 0)
    c->server_config.use_ipv6 = is_yes(p->value);
```

`is_yes()` (`main.c:540-544`) accepts `y`/`Y`/`1`/`t`/`T` as true,
everything else as false, so `use-ipv6=no` is the correct spelling
(man page `avahi-daemon.conf(5)`: "If set to 'no' avahi-daemon will
not use IPv6 sockets. Default is 'yes'"). The pre-config default is
`use_ipv6 = 1` (`avahi-core/server.c:1628`). There is no
`disable-ipv6`/`disable_ipv6` anywhere in the 0.8 tree, and the
binary contains the strings `use-ipv4`/`use-ipv6` but no
`disable-ipv6`. Every other unknown key hits the parser's
`else` branch: `avahi_log_error("Invalid configuration key \"%s\" in
group \"%s\"")` then `goto finish` (`main.c`, `[server]`/`[publish]`/
`[wide-area]`/`[reflector]`/`[rlimits]` branches). **A
`disable-ipv6=yes` line would CrashLoop the starter with exit 255
and `Invalid configuration key` — the exact failure shape run 3
just fixed.**

### What `use-ipv6=no` stops

- No IPv6 multicast socket: `setup_sockets()` sets
  `s->fd_ipv6 = s->config.use_ipv6 ? avahi_open_socket_ipv6(...) : -1`
  (`avahi-core/server.c:1379`), so the IPv6 watch is never created
  (`server.c:1399-1400`).
- No IPv6 multicast join or announcement: `interface_mdns_mcast_join()`
  returns `-1` immediately when `protocol == AVAHI_PROTO_INET6 &&
  fd_ipv6 < 0` (`avahi-core/iface.c:185`), so `announcing` never
  becomes true and `interface_check_relevant()` never announces;
  packet sends are gated on `fd_ipv6 >= 0` (`iface.c:603`).
- No IPv6 unicast wide-area socket (`avahi-core/wide-area.c:581`).

### What `use-ipv6=no` does NOT stop by itself — the second key

`avahi_hw_interface_new()` creates an `INET6` interface object
whenever `fd_ipv6 >= 0 || publish_aaaa_on_ipv4` (`iface.c:407`).
`publish_aaaa_on_ipv4` defaults to **1** in code
(`server.c:1650`) and the shipped conf leaves it commented, so it
stays on. The `INET6` object is therefore still created per hardware
interface, and every netlink `RTM_NEWADDR`/`RTM_DELADDR` on an
`INET6` interface still runs `avahi_interface_update_rrs()`
(`avahi-core/iface-linux.c:315-318`), which logs
`Registering new address record for <addr> on <iface>.*` /
`Withdrawing address record for <addr> on <iface>.`
(`iface.c:74`, `:93`) whenever the address is "relevant" — and a
link-local `fe80::` address on a veth with no global address *is*
relevant (`avahi_interface_address_is_relevant()`, `iface.c:709-725`:
link-local/deprecated publishes when it is the only address on the
link). The address RR is created with protocol `UNSPEC`
(`iface.c:70-71`) and never sent (no announcing, no `fd_ipv6`), but
the log churn the owner sees persists.

With **`publish-aaaa-on-ipv4=no`** in `[publish]`, the
`iface.c:407` condition is false and no `INET6` interface object is
ever created. The netlink handler then drops IPv6 addresses at its
first lookup — `avahi_interface_monitor_get_interface()` returns
`NULL` for a protocol with no interface and the handler returns
(`iface-linux.c:194-195`) — so no `fe80::` address is ever tracked,
no RR is ever logged or created. That is the complete stop.

So the config needs exactly two changes from the shipped file:

```ini
[server]
use-ipv4=yes
use-ipv6=no                    # was: use-ipv6=yes

[publish]
publish-hinfo=no
publish-workstation=no
publish-aaaa-on-ipv4=no        # was: commented out (default yes)
```

Preserve the rest of the shipped file verbatim, including
`ratelimit-interval-usec=1000000` / `ratelimit-burst=1000` (code
defaults are `0`/`0`, i.e. unratelimited — a minimal hand-written
config would silently lose the shipped rate limiting) and the
commented `[wide-area]` line. A full copy of the shipped file with
these two edits is the evidence-backed content; a minimal
`[server]`-only file is *not* equivalent.

### No env/CLI alternative

Confirmed above (§2): no flag, no environment variable sets a config
key. `dbus-daemon` is not involved — this is Avahi-only.

## 4. Delivery shapes — which the evidence supports

| Shape | Works? | Requirements / gotchas |
|---|---|---|
| **(b) ConfigMap mounted at `/etc/avahi/avahi-daemon.conf`** | **Yes — recommended** | `configMaps.avahi-conf` data + `persistence.avahi-conf` (`type: configMap`, `name: "{{ .Release.Name }}-avahi-conf"`, `advancedMounts` on `dbus-avahi` only, `subPath: avahi-daemon.conf`). Kubelet mounts the file before the container starts, so the daemon's fatal-if-missing read sees it or the pod fails to start loudly. Read-only mount is correct — the daemon only reads the file. **No command change at all**, so all run-3 command/caps arms stay green verbatim. Gotcha: `subPath` mounts do not live-update when the ConfigMap changes; a pod restart picks up edits (acceptable — Argo rolls the pod on chart change anyway). |
| (a) Starter writes the config itself (`mkdir`/`printf`/`sed` into `/etc/avahi/avahi-daemon.conf`) | Yes, physically | Starter runs as uid 0 with a writable root filesystem (no `readOnlyRootFilesystem`), and the shipped file is `0644 root:root`, so `printf … >` / `sed -i` can overwrite it; the container-private `/etc` is recreated from the image on every restart, so a rewrite each run is idempotent in practice. But it edits the run-3 command (quoting risk inside the YAML double-quoted `sh -c` string), must re-create the *whole* shipped file (or use `sed` on the one line — busybox `sed -i` support ungrounded, do not assume), and a failed write under the `;` chain still ends in `exec` against a bad/missing file → exit 255. No benefit over (b). |
| (c) `--file` flag to a path on the shared `/run` or a mounted volume | Yes | `avahi-daemon --no-chroot --file=<path>` (flag verified, §2). But `/run` is an emptyDir that outlives the starter, so a stale config would persist if the write step were skipped, and the starter would need *both* a write step and a flag change. A ConfigMap mounted at a non-default path plus `--file` works too, but adds a flag for no reason when the default path is mountable directly. Strictly dominated by (b). |

**Recommended: (b).** Shape, following the `shairport-conf`
precedent in the same file exactly:

```yaml
configMaps:
  avahi-conf:
    data:
      avahi-daemon.conf: |-
        <full shipped file, with use-ipv6=no and publish-aaaa-on-ipv4=no>

persistence:
  avahi-conf:
    type: configMap
    name: "{{ .Release.Name }}-avahi-conf"
    advancedMounts:
      snapcast:
        dbus-avahi:
          - path: /etc/avahi/avahi-daemon.conf
            subPath: avahi-daemon.conf
```

Production diff is confined to `charts/snapcast/values.yaml`
(`configMaps` + `persistence` blocks only): no starter command,
securityContext, image, `/run` volume, sidecar, pod context, or
`services/**` change; no `Chart.yaml` bump (the build lane bumps it).

## 5. Existing tests — `charts/snapcast/tests/test_ad403_sidecar.py`

12 tests, one file. Helpers: `_render()` (`helm template snapcast`),
`_deployment`, `_container_by_name`, `_volume_for_mount` (looks a
volume up by `mountPath`, never by name), `_is_daemon_starter` /
`_starter_occurrences` / `_values_starter_occurrences` (starter =
named `dbus-avahi` or a command containing `dbus-daemon` /
`avahi-daemon`).

**Starter-touching arms and what a (b) change does to them:**

- `test_exactly_one_dbus_avahi_initcontainer_starter` (`:291-335`):
  exactly one initContainer named `dbus-avahi`, `restartPolicy:
  Always`, image `docker.io/mikebrady/shairport-sync:5.8.2`, root,
  `drop: [ALL]`, command contains both daemons, one shared `/run`
  volume. **Passes unchanged** under (b) — the new mount adds a
  second volume to the starter, but the arm only asserts the `/run`
  volume is shared, not that it is the starter's *only* volume.
- `test_starter_capabilities_are_exactly_the_daemon_set` (`:428-440`):
  `add` is exactly `{CHOWN, SETUID, SETGID}`. Unchanged.
- `test_starter_command_cleans_stale_run_state_in_order`
  (`:444-484`): `rm -f` first segment (all four stale paths),
  `mkdir -p` order, no `chown`, `dbus-uuidgen --ensure` before
  `dbus-daemon --system`, and `segments[-1] ==
  "exec avahi-daemon --no-chroot"` exactly. **This arm is the
  guard against shapes (a) and (c)** — any `printf`/`sed`/`--file`
  edit fails it. Under (b) it passes verbatim, which is part of the
  recommendation's evidence.
- `test_sidecar_gains_no_capabilities_add` (`:488-502`) and
  `test_enable_avahi_zero_is_paired_with_the_starter` (`:384-395`):
  sidecar negative/preservation arms. Unchanged; a new arm should
  extend the same negative to the config mount (starter only).
- `test_snapserver_pipe_source_unchanged_and_exactly_one_dbus_avahi_starter`
  (`:161-197`): exactly one starter in render and values,
  `mdns-repeater` banned. Unchanged — a ConfigMap is not a starter.

**New arms a disable-ipv6 change needs (3, all expected-red at
test-write under (b)):**

1. **Config present and correct.** Exactly one rendered ConfigMap
   with key `avahi-daemon.conf`; parse it section-wise and assert
   `[server] use-ipv6=no` (uncommented), `[server] use-ipv4=yes`
   preserved, `[publish] publish-aaaa-on-ipv4=no`. Assert
   `disable-ipv6` appears **nowhere** in the rendered output or
   `values.yaml` (the wrong-key guard — a future edit reintroducing
   it would otherwise pass a substring check on `ipv6` alone), and
   that the shipped `ratelimit-interval-usec=1000000` /
   `ratelimit-burst=1000` survive (full-copy, not minimal).
2. **Mount shape.** The starter mounts the ConfigMap volume at
   `/etc/avahi/avahi-daemon.conf` with `subPath: avahi-daemon.conf`
   (via the existing `_volume_for_mount` helper; assert
   `configMap` type and the rendered name
   `snapcast-avahi-conf`, i.e. `<release>-avahi-conf`). Negative:
   `main` and `shairport-sync` do **not** mount it — the starter is
   the only Avahi daemon.
3. **Command unchanged otherwise.** The starter's `sh -c` payload
   is still exactly the run-3 form: assert no `--file`, no
   `printf`/`sed`/`>` write to `avahi-daemon.conf` in the
   invocation, last segment still `exec avahi-daemon --no-chroot`
   (this is already pinned by the run-3 arm, but a dedicated arm
   states the intent so the (b) shape is not later "simplified"
   into (a)/(c) without a test failing).

**What pytest cannot prove:** that `fe80::` churn stops. That is
the Deployment stage's live read-back: starter stays up, no
`Registering new address record for fe80::…` lines, IPv4
`_snapcast._tcp` / AirPlay discovery still works.

**Baseline in this worktree:** `helm lint charts/snapcast` passes
(dependency warning only); `pytest` is 11 failed / 1 passed, all 11
failures the missing vendored `app-template` dependency
(`charts/snapcast/charts/` absent — read-only scouting forbids
`helm dependency update`). Same state as run 2; the plan's first
Commands step is `helm dependency update charts/snapcast`.

## 6. Prior art in the repo

- **The shape to follow is in this chart:** `shairport-conf`
  (`values.yaml:157-166` + `:193-202`) — a daemon config as a
  chart `configMaps` entry, mounted with `advancedMounts` +
  `subPath` into exactly one container, with the
  `{{ .Release.Name }}-<id>` naming law. `snapserver-conf`
  (`:142-156` + `:203-213`) is the same pattern via
  `globalMounts` (all containers). `charts/mosquitto/values.yaml:81-88`
  is the cross-chart precedent: `type: configMap`, `name:
  "{{ .Release.Name }}-config"`, `globalMounts` with `subPath`.
- **No Avahi config precedent exists anywhere.** The only other
  `avahi-daemon` invocation in the repo is ledfx's entrypoint-override
  ConfigMap (`services/home/prod/values.yaml:489-493`,
  `avahi-daemon --daemonize --no-drop-root` inside the ledfx image's
  own entrypoint — stays root, private `/run`, no drop, no sharing;
  not a precedent for this shape), plus commented-out LMS entrypoint
  lines (`:595-597`). No repo file sets `use-ipv6` or
  `publish-aaaa-on-ipv4`.
- **No other chart mounts a single file at a daemon's compiled-in
  default config path** — this would be the first, which is why
  the fatal-if-missing behaviour (§2) is worth stating in the plan:
  a wrong `name:` in the persistence entry fails the pod at mount
  time, not the daemon at `exec` time. Loud either way.

## Commands run

- `git branch --show-current; git rev-parse --short HEAD; git status`
  => `ad-403-chore-audio-stack-follow-ups-3`, `3d4366bcf`, clean.
- Registry reads (anonymous, read-only): Docker Hub
  `mikebrady/shairport-sync:5.8.2` index + amd64 manifest + config
  + all 5 layer tar listings/extractions (`etc/avahi/avahi-daemon.conf`
  with tar metadata, `usr/sbin/avahi-daemon` strings for the help
  text / `--file` / default path / `use-ipv6` presence and
  `disable-ipv6` absence, `lib/apk/db/installed` versions,
  `bin/sed` presence). The binary itself could not be executed
  (musl interpreter absent on this glibc host) — help text taken
  from strings and cross-checked against upstream.
- Upstream source (shallow clone, v0.8 tag, read-only): avahi
  `avahi-daemon/main.c` (config parse, `is_yes`, unknown-key fatal,
  `load_config_file` ordering, `--file`/`--no-chroot` handling),
  `ini-file-parser.c` (missing file → `NULL`), `avahi-core/server.c`
  (`setup_sockets`, config defaults `use_ipv6=1`,
  `publish_aaaa_on_ipv4=1`), `avahi-core/iface.c` (`fd_ipv6` gates,
  `iface.c:407` INET6 creation condition, address RR logging),
  `avahi-core/iface-linux.c` (netlink address handling, interface
  lookup drop), `man/avahi-daemon.conf.5.xml.in` (`use-ipv6` /
  `publish-aaaa-on-ipv4` docs).
- `helm lint charts/snapcast` => pass (app-template dependency
  warning only). `python3 -m pytest charts/snapcast/tests/test_ad403_sidecar.py -q`
  => 11 failed / 1 passed, all failures the missing vendored
  app-template dependency.
- Greps: `avahi-daemon\.conf|disable-ipv6|avahi` across the repo
  (only the starter, the tests, and ledfx's unrelated entrypoint);
  `type: configMap` across `charts/` (prior-art shapes).