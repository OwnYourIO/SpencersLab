# EXPLORE — post-merge defect: snapcast dbus/Avahi (AD-403 run 2)

## Ask

Ground the fix for the deployed dev pod `dev-snapcast-6cff6b75dc-98n4d`
(2026-12-24, owner report): shairport-sync sidecar died on
`dbus-daemon[11]: Failed to start message bus: Failed to bind socket
"/run/dbus/system_bus_socket": Permission denied` then stream closed EOF;
main (snapserver, reported 0.28.0) logged
`[Error] (Avahi) Failed to create client: Daemon not running`.
Read-only scout; no edits. Branch self-verified:
`git branch --show-current` => `ad-403-chore-audio-stack-follow-ups-1`,
`HEAD 0b8c5a099`, clean tree. This is a worktree off main, not the main
checkout, so this file write is sanctioned.

## 1. Chart: `charts/snapcast/` (values-only app-template, no `templates/` dir)

`Chart.yaml`: name `snapcast`, version `2026.12.2`, appVersion `1.0.3`,
single dependency `app-template 5.0.1`. All behaviour lives in
`charts/snapcast/values.yaml` (151 lines).

**Pod-level security context — the load-bearing fact** (`values.yaml:49-55`):
```yaml
pod:
  securityContext:
    runAsUser: 1000
    runAsGroup: 1000
    runAsNonRoot: true
    fsGroup: 1000
    fsGroupChangePolicy: OnRootMismatch
```
This applies to **both** containers. Rendered, the Deployment has no
`initContainers`, `hostNetwork: false`, volumes = 2 ConfigMaps + the
`tmp` PVC only (verified by `helm template snapcast charts/snapcast`).

**Main (`values.yaml:8-26`)**: image `ghcr.io/ownyourio/snapcast:main`
(`pullPolicy: Always`, comment says no pinned `:v<run>` tag exists yet),
env only `TZ: Etc/UTC` + `HOME: /tmp/`. **No `command`, no `args`, no
`entrypoint`, no container `securityContext`, no
`readOnlyRootFilesystem`** — so the image's `CMD /usr/bin/snapserver` and
`USER snapserver` govern, and nothing in the chart starts any daemon.

**Shairport-sync sidecar (`values.yaml:30-48`)**: `dependsOn: main`
(main starts first), image `docker.io/mikebrady/shairport-sync:5.8.2`
(`IfNotPresent`), container `securityContext` only
`allowPrivilegeEscalation: false` + `capabilities.drop: [ALL]` — **no
`runAsUser` (inherits pod uid 1000), no `readOnlyRootFilesystem`, no
`command`, no `env`** (so the image's `ENABLE_AVAHI=1` default applies).
Resources 10m/64Mi → 256Mi.

**`snapserver.conf`** (`values.yaml:93-104`, ConfigMap
`snapserver-conf`, `globalMounts` → `/etc/snapserver.conf` on **all**
containers, so the sidecar also mounts it — harmless): only a `[stream]`
block (`roc-recv`, `squeezelite`, `tcp://0.0.0.0:4953`,
`pipe:///tmp/snapfifo?name=default`, meta stream, `buffer = 200`) and
`[http] doc_root`. **There is no `[server]` section and no `announce`,
`mdns_enabled`, or `publish_*` setting anywhere in the chart.**

**Shared `/tmp` wiring** (`values.yaml:119-130`): persistence `tmp`,
`existingClaim: snapcast-tmp`, `advancedMounts` mounts the same PVC at
`/tmp` in both `main` and `shairport-sync`. The shairport config
(`values.yaml:108-117`) is `general.name = "snapcast-dev"`,
`audio_backend = "pipe"`, `pipe.name = "/tmp/snapfifo"` — matching the
snapserver pipe source. The PVC itself is created by
`services/dev/prod/templates/pvc-snapcast-tmp-default.yaml` (RWO, 1Gi,
namespace `default`); the dev trio is
`services/dev/prod/values.yaml:152-154` (`charts.snapcast`) and
`:199-201` (`ingress.subdomains.snapcast`, port 1780).

## 2. What the images provide (registry-verified, not inferred)

### Shairport-sync `5.8.2` — Docker Hub manifest/config + layer tar listings

- Config: `Entrypoint: ["./run.sh"]`, `WorkingDir: /`, `Env:
  ENABLE_AVAHI=1`, **no `User`** (root by default). The `apk add` history
  layer includes `avahi dbus glib … pipewire libpulse`.
- `run.sh` (1422 bytes, last layer) is the whole story — `set -e`, and
  when `ENABLE_AVAHI` is unset or `1`:
  ```
  rm -rf /run/dbus/dbus.pid; rm -rf /run/avahi-daemon/pid
  dbus-uuidgen --ensure
  dbus-daemon --system
  avahi-daemon --daemonize --no-chroot
  ```
  then starts `nqptp` in the background and **unconditionally** loops
  `while [ ! -f /var/run/avahi-daemon/pid ]; do sleep 5; done` before
  `exec /usr/local/bin/shairport-sync "$@"`. Consequences, both verified
  from the script: (1) the entrypoint starts dbus + avahi itself, as
  root, in-container; (2) **`ENABLE_AVAHI=0` alone hangs forever** —
  the wait loop is outside the `ENABLE_AVAHI` guard.
- Image filesystem: `/run` and `/run/dbus` are `0755 root:root`;
  `/var/lib/dbus` is `0755 root:root` with **no** `machine-id` file;
  `/etc/machine-id` exists (`0644`). The observed failure is exactly
  this shape: uid 1000 (pod `runAsUser`) cannot create
  `/run/dbus/system_bus_socket` in a root-owned `0755` dir. `set -e`
  then kills the script — matching "stream closed EOF".
- **A writable `/run` alone is probably not sufficient** (config-verified,
  runtime-unobserved): the image's `/usr/share/dbus-1/system.conf` has
  `<user>messagebus</user>`, pidfile `/run/dbus/dbus.pid`, listen
  `unix:path=/run/dbus/system_bus_socket` — `dbus-daemon --system` drops
  to the `messagebus` user, which a non-root starter cannot do; and
  `/usr/share/dbus-1/system.d/avahi-dbus.conf` allows only `root` or
  user `avahi` to own `org.freedesktop.Avahi`. So the stock entrypoint
  needs a root starter. (`dbus-uuidgen --ensure` evidently passed in the
  live pod — the error came from the next line — so the machine-id leg
  is a secondary gotcha only if `/etc/machine-id` is absent; it isn't.)

### Snapcast main image `ghcr.io/ownyourio/snapcast:main` — GHCR manifest + layers

- Published `:main` is **stale**: amd64 manifest created
  **2026-12-04**, config `User: snapserver`, `Cmd: ["/usr/bin/snapserver"]`,
  build history still the **0.28.0** all-in-one deb — this is why the
  owner sees 0.28.0. Its layer **does** contain `usr/sbin/avahi-daemon`,
  `usr/bin/dbus-daemon`, `dbus-uuidgen`, systemd units and `init.d`
  scripts, but there is **no entrypoint/init system** — nothing starts
  them in a container.
- The in-repo `containers/snapcast/Dockerfile` now pins
  `SNAPCAST_VERSION=0.35.0` (AD-133, 2026-12-19) and installs only the
  `snapserver` deb + `alsa-utils squeezelite roc vim`. The 0.35.0 deb's
  control (verified from the release asset) has
  `Depends: libavahi-client3, libavahi-common3, …` and only
  **`Recommends: avahi-daemon`**; its data tar carries no avahi binary.
  Whether a rebuilt image contains `avahi-daemon`/`dbus-daemon` is
  **inferred** (Debian apt installs Recommends by default) — not
  verified. A rebuild is also required before any 0.35-only config
  knob exists in the deployed pod.

### Upstream snapserver Avahi behaviour (source-verified)

- **0.28.0**: `server/publishZeroConf/publish_avahi.cpp` calls
  `avahi_client_new(...)`; on failure it logs
  `Failed to create client: …` and calls `poll()` — **no retry, no
  exit**. `server/snapserver.cpp` calls `publish()` **once** at startup,
  unconditionally under `HAS_AVAHI`. So the error is **non-fatal for
  audio** but, if avahi-daemon is not up at main's start, `_snapcast._tcp`
  publishing is dead for the pod's lifetime.
- **No `announce` setting exists in either version.** The 0.28.0 sample
  `server/etc/snapserver.conf` has no `mdns_enabled`/`publish` keys at
  all. 0.35.0 adds `[server] mdns_enabled = true` (default) plus
  `http.publish_http`, `tcp-control.publish`, `tcp-streaming.publish`
  (`server/config.cpp` + sample, verified). An announce-off fix is
  therefore **0.35-only and gated on the image rebuild**.

## 3. Home consumption — no sidecar, different shape

`services/home/prod/Chart.yaml:29-31` + `Chart.lock:17-19`: snapcast
**1.0.14** from `https://ownyourio.github.io/SpencersLab/` — an
umbrella subchart dependency, **not** an appset `charts:` entry.
`services/home/prod/values.yaml:422-458` overrides only `main` env
(`LOG_LEVEL: debug`, `America/Denver`, `HOME: /tmp/`), its own
`snapserver-conf` (own sources, `buffer = 700`), and
`persistence.snapserver.name: "home-snapcast"` (hardcoded, with a TODO
about `{{ .Release.Name }}`). No shairport container, no `persistence.tmp`
override, no security context. The pre-C03 chart
(`git show 6b59fa2b2^:charts/snapcast/values.yaml`) was already
main-only with `persistence.tmp.existingClaim: snapcast-tmp`, served by
`services/home/prod/templates/pvc-snapcast-tmp-default.yaml` (RWO, 1Gi).
So home has **no dbus failure**; its main would log the same Avahi
error class (same image, no daemon starter). If home bumps to the
current chart (2026.12.2) it would inherit the sidecar and the `/run`
defect, and the shairport `name: "{{ .Release.Name }}-shairport-conf"`
template is unproven under umbrella release naming (the C03 review's
deviation-2 lesson for `snapserver`'s name applies).

## 4. Existing tests — `charts/snapcast/tests/test_ad403_sidecar.py`

125 lines, 4 tests, helpers `_render()` (`helm template snapcast
charts/snapcast`), `_deployment()`, `_sidecar()` (asserts **exactly one**
non-main container), `MDNS_DAEMON_RE = avahi|mdns-repeater`.
Arms: (1) sidecar drops `ALL` + mounts `/tmp`; (2) sidecar image
resolved, not a placeholder; (3) `pipe:///tmp/snapfifo?name=default`
survives **and** no `avahi|mdns-repeater` anywhere in the render,
`values.yaml`, or `services/dev/prod/values.yaml`; (4) dev trio
(`charts.snapcast` + `ingress.subdomains.snapcast` port 1780, no
`OVERRIDE`). Baseline re-verified: **4 passed** with
`PATH=$HOME/.local/bin:$PATH` (skipped without helm).

New arms a fix would need:

- Sidecar mounts a writable `/run` (emptyDir) and runs as root
  (`runAsUser: 0` + `runAsNonRoot: false`) with `drop: [ALL]` retained.
- If main shares `/run`: main also mounts the same volume, and exactly
  **one** dbus/avahi starter exists in the pod (sidecar or a dedicated
  starter) — the current arm 3 ban on any `avahi` string must be
  rewritten to allow exactly-one-starter and still ban a second daemon
  / `mdns-repeater`.
- If the 0.35 announce-off path is chosen: rendered `snapserver.conf`
  carries `[server] mdns_enabled = false` (and only then — it is a
  no-op key on 0.28).
- `_sidecar()` breaks if a dedicated avahi/dbus sidecar is added
  (it asserts exactly one non-main container) — the helper must become
  name-based. A starter-before-main ordering arm is needed for the
  shared-daemon shape (`dependsOn: main` currently starts main first,
  and 0.28 `publish()` is one-shot).

## 5. Precedents in-repo

- **Shared `emptyDir` via `advancedMounts`**: the pattern already used
  by `persistence.tmp` in this chart; generic examples:
  `charts/mosquitto/values.yaml:88-95` (`type: emptyDir` +
  `globalMounts`), `charts/audio-ad-detection/values.yaml:189-196`,
  `charts/llama-swap/values.yaml:867-874` (shm `emptyDir` with
  `advancedMounts`). **No existing `/run` volume anywhere** — the only
  `/run/dbus` hit is commented-out LMS entrypoint lines at
  `services/home/prod/values.yaml:595-597`.
- **Avahi as a sidecar/initContainer: none.** The only in-repo
  `avahi-daemon` is ledfx's entrypoint-override ConfigMap
  (`services/home/prod/values.yaml:486-493`:
  `avahi-daemon --daemonize --no-drop-root` inside the ledfx image's
  own entrypoint, mounted via `globalMounts` to `/app/entrypoint.sh`).
  The C03 test arm 3 encodes the card's no-second-daemon rule.
- **InitContainers**: `controllers.<name>.initContainers.*` in
  `charts/forgejo-runner/values.yaml:249` (dind with
  `restartPolicy: Always` — the k8s 1.29+ sidecar-via-initContainer
  pattern), `charts/prowlarr/values.yaml:23-42` (root `runAsUser: 0`
  initContainer under a pod-level `runAsNonRoot: true` — the
  container-level override precedent).
- **`hostNetwork: true`**: no precedent in charts/services. C03 review
  notes (`chunks/C03.md:36`, `DECISIONS.md` 2026-12-20) deferred it
  with a port-collision review required (1704/1705/4953 + roc UDP
  10001-10003).

## Likely fix shape

1. **Sidecar (fatal, required regardless)**: add a
   `persistence.<run>` `type: emptyDir` mounted at `/run` for
   `shairport-sync` (via `advancedMounts`, same shape as `tmp`), and
   give the sidecar its own `securityContext.runAsUser: 0` +
   `runAsNonRoot: false` (prowlarr precedent), keeping `drop: [ALL]`.
   A writable `/run` alone is not enough — the dbus/avahi configs
   demand a root starter. `readOnlyRootFilesystem` stays absent.
   Do **not** use `ENABLE_AVAHI=0` (hangs on the pid wait loop).
2. **Main Avahi — a decision, not yet grounded**:
   - (a) **Shared `/run` + one daemon**: mount the same emptyDir at
     `/run` in main and sidecar; the sidecar's root `run.sh` starts
     dbus+avahi once, main becomes a bus client. **Ordering trap**:
     `dependsOn: main` starts main first and 0.28 `publish()` never
     retries, so the starter must precede main — a dedicated
     `initContainers` starter with `restartPolicy: Always`
     (forgejo-runner dind shape), using an image that actually
     contains `avahi-daemon`/`dbus-daemon` (the shairport image does;
     the 0.35 snapcast image only via Recommends).
   - (b) **Announce-off**: add `[server] mdns_enabled = false` to the
     chart `snapserver.conf` — only effective after the 0.35 image
     rebuild lands (published `:main` is still 0.28).
   - (c) **Accept the error**: verified non-fatal; audio and snapweb
     keep working, `_snapcast._tcp` publishing stays absent.
3. No `hostNetwork`, no second mDNS daemon (C03 rule), no
   `readOnlyRootFilesystem` on the sidecar.

## Open questions

1. Is snapserver mDNS publishing (`_snapcast._tcp`) actually required
   (discovery via the OPNsense repeater), or is (b)/(c) acceptable?
   This decides between the shared-`/run` starter and announce-off.
2. Should the fix ride the 0.35 image rebuild (then (b) is available
   and the avahi-daemon presence question must be re-verified), or
   fix against the deployed 0.28 `:main`?
3. Does this cluster's kubelet accept a container-level
   `runAsUser: 0` under pod-level `runAsNonRoot: true` (prowlarr
   precedent suggests yes), and does `fsGroup: 1000` fight a kubelet
   emptyDir mount at `/run`?
4. Home fallout if the chart defaults change: a home bump to
   2026.12.2 inherits the sidecar and the `{{ .Release.Name }}` naming
   risk — separate card, or part of this fix?

## Commands run

- `git branch --show-current; git rev-parse --short HEAD; git status --short`
  => `ad-403-chore-audio-stack-follow-ups-1`, `0b8c5a099`, clean.
- `helm dependency update charts/snapcast && helm lint charts/snapcast`
  => lint pass; `helm template snapcast charts/snapcast` => 249 lines,
  2 containers, no initContainers, `hostNetwork: false`.
- `python3 -m pytest charts/snapcast/tests/test_ad403_sidecar.py -q`
  => 4 passed (with `PATH=$HOME/.local/bin:$PATH`; skipped without helm).
- Registry reads (anonymous, read-only): Docker Hub
  `mikebrady/shairport-sync:5.8.2` amd64 manifest/config + all 5 layer
  tar listings (`run.sh`, `/run` ownership, dbus/avahi configs);
  GHCR `ownyourio/snapcast:main` amd64 manifest/config + layer scan
  (created 2026-12-04, 0.28.0, avahi-daemon/dbus present).
- Upstream pinned sources via `webfetch`/curl: snapcast `v0.28.0` and
  `v0.35.0` `server/etc/snapserver.conf`, `snapserver.1`,
  `server/publishZeroConf/publish_avahi.cpp`, `server/snapserver.cpp`,
  `server/config.cpp`; 0.35.0 `snapserver_0.35.0-1_amd64_bookworm.deb`
  control/data tar listings.
- `docker info` => client present, **no daemon** (`/var/run/docker.sock`
  absent) — all image facts came from registry tar listings instead.