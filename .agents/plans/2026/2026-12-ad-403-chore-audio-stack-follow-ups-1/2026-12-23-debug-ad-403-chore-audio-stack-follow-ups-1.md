# PLAN: AD-403 run 2 — dev snapcast pod: shairport-sync dbus death + snapserver Avahi failure

feature: 2026/2026-12-ad-403-chore-audio-stack-follow-ups-1
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Fix the two post-merge failures on the dev snapcast pod (`dev-snapcast-6cff6b75dc-98n4d`, live in CrashLoopBackOff, 1/2 ready): the shairport-sync sidecar dies because `dbus-daemon --system` cannot bind `/run/dbus/system_bus_socket` as uid 1000 in a root-owned `0755` `/run`, and snapserver logs `(Avahi) Failed to create client: Daemon not running` so `_snapcast._tcp` is never published. The fix gates on snapserver 0.35.0 (C01 repoints the chart at the fleet-registry build the repo already published), then gives the pod one shared-`/run` dbus/Avahi starter and `hostNetwork` (C02). One chart (`charts/snapcast/values.yaml`) and its one pytest suite (`charts/snapcast/tests/`) carry the whole fix; no `services/`, `containers/`, or home changes.

## Out of scope

- Building the 0.35.0 image — already built by the repo (see C01). Only the verification read and the chart repoint are this run's work; no `containers/snapcast/Dockerfile` change.
- `services/home/` — home consumes snapcast `1.0.14` as an umbrella subchart dependency and stays pinned (Q6 ruling). No `services/home/` change in this run.
- `services/dev/` trio wiring — landed and approved in run 1 (C03, commit `6b59fa2b2`); nothing here re-touches it (the three snapcast Services' type change in C02 is a consequence of `hostNetwork`, not a trio re-wire).
- Any second mDNS daemon (`avahi`/`mdns-repeater` anywhere except the one starter C02 adds) — the card item-2 ruling stands: the OPNsense `os-mdns-repeater` is the one repeater.
- Chart version bump — CI owns `charts/snapcast/Chart.yaml` version via the per-object credit law; no hand bump in this run.
- Probes, `readOnlyRootFilesystem` on the sidecar, and any `snapserver.conf` `[server]` key — the starter makes publishing work on 0.35.0's default `mdns_enabled = true`; no announce-off key is needed.

## Verified facts (EXPLORE.md + fold-round grounding, scout/live-grounded)

- Chart is values-only app-template 5.0.1; pod-level `securityContext` (`runAsUser`/`runAsGroup`/`fsGroup` 1000, `runAsNonRoot: true`, `values.yaml:49-55`) applies to both containers. The shairport-sync sidecar (`values.yaml:30-48`) inherits uid 1000 and has no `command`, `env`, or `readOnlyRootFilesystem` — the image's `ENABLE_AVAHI=1` default and `./run.sh` entrypoint govern.
- Shairport-sync `5.8.2` (Docker Hub manifest + layer tar listings): `run.sh` runs `dbus-daemon --system` then `avahi-daemon --daemonize --no-chroot` as root, then **unconditionally** waits `while [ ! -f /var/run/avahi-daemon/pid ]`. `ENABLE_AVAHI=0` alone therefore hangs forever — the wait loop sits outside the `ENABLE_AVAHI` guard. The image's `/run`/`/run/dbus` are `0755 root:root`; `dbus-daemon --system` drops to user `messagebus` and `org.freedesktop.Avahi` is ownable only by `root`/`avahi` — a writable `/run` alone is not sufficient; the starter must run as root.
- Snapcast main image `ghcr.io/ownyourio/snapcast:main` (GHCR manifest): still 0.28.0, `User: snapserver`, no entrypoint/init system — nothing starts the `avahi-daemon`/`dbus-daemon` binaries its layer contains. 0.28.0 `publish()` runs once at startup and never retries, so if no daemon is up when main starts, `_snapcast._tcp` publishing is dead for the pod's lifetime (non-fatal for audio/snapweb). 0.35.0 adds `[server] mdns_enabled = true` (default) — no announce-off key is needed once a daemon exists.
- **0.35.0 build leg (grounded 2026-12-23): the repo builds it.** `containers/snapcast/Dockerfile` pins `SNAPCAST_VERSION=0.35.0` (AD-133, `d7b9fed92`, 2026-12-19). `.forgejo/workflows/build-containers.yaml` (called by `main-sync.yaml`'s prod-main fan, `workflow_call`) builds `containers/<name>` on a per-object ledger and publishes `:yy.mm.N` + `:latest` + `:main` to the enumerated `PUSH_CONTAINER_*` fleet — forge-only since the 2026-12-10 enumeration ruling, i.e. `<instance-host>/curatedforest/snapcast`, **not** ghcr. The ledger proves the 0.35 build landed: `containers/snapcast/2026.12.2` peels at `108ca1f95` (2026-12-19 03:38 UTC, after the AD-133 merge), and the mint step runs only after every push succeeded — so `git.spencerslab.com/curatedforest/snapcast:26.12.2` (registry form `yy.mm.N` of the same stamp) is published. The chart never repointed: `charts/snapcast/values.yaml:16-22` still tracks the stale, dead `ghcr.io/ownyourio/snapcast:main` (its comment names the retired GitHub `docker-build` workflow). Fleet-pin precedent: `charts/audio-ad-detection/values.yaml:57-64`, `charts/gpt-researcher/values.yaml:41-52` (`git.spencerslab.com/curatedforest/<name>`, tag `26.12.N`, manual ledger read — no renovate rule covers `curatedforest/*`).
- Existing tests: `charts/snapcast/tests/test_ad403_sidecar.py`, 4 arms, baseline re-verified 2026-12-23 (`PATH=$HOME/.local/bin:$PATH python3 -m pytest charts/snapcast/tests/ -q` → 4 passed). Arm 3 bans any `avahi|mdns-repeater` string in the render, `values.yaml`, or `services/dev/prod/values.yaml`; the `_sidecar()` helper asserts exactly one non-main container.
- Precedents in-repo: `persistence.<id>` `type: emptyDir` + `advancedMounts` (this chart's own `tmp`, `charts/mosquitto/values.yaml:88-95`); container-level `runAsUser: 0` + `runAsNonRoot: false` under a pod-level `runAsNonRoot: true` (`charts/prowlarr/values.yaml:23-43`, initContainer); `restartPolicy: Always` initContainer sidecars (`charts/forgejo-runner/values.yaml:249-282`, dind). No existing `/run` volume and no Avahi sidecar anywhere in the repo.
- **Live node/pod reads (readonly-dev-kubernetes, 2026-12-23):** the dev cluster has exactly one node, `dev` (k3s v1.37.3+k3s1, internal IP `10.0.77.12`, control-plane), and every pod runs on it. The live pod `dev-snapcast-6cff6b75dc-98n4d` (namespace `default`) has no `hostNetwork` field (defaults false), no `containerPorts`/`hostPorts` anywhere, no initContainers, pod-level `runAsUser`/`runAsGroup`/`fsGroup` 1000 with `runAsNonRoot: true`, main on `ghcr.io/ownyourio/snapcast:main`, sidecar uid 1000 with 23 restarts, 1/2 ready, CrashLoopBackOff. The chart renders three `LoadBalancer` Services — `snapcast` (1704/1705/4953 TCP), `snapcast-http` (1780 TCP), `roc-streaming` (10001/10002 UDP, 10003 TCP in the Service render) — and three live `svclb-*` pods in `kube-system` bind those LoadBalancer ports on the host. The chart's `snapserver.conf` binds `0.0.0.0:4953` and roc `0.0.0.0:10001/10002/10003` (UDP in the roc params). No other repo file binds 1704/1705/4953/1780/10001–10003. **HostNetwork collision finding:** with `hostNetwork: true` the containers bind the same ports on the host IP directly, so the three `svclb` LoadBalancer binders would collide with the pod's own `0.0.0.0` binds — C02 therefore flips the three snapcast Services to `ClusterIP` (the ingress 1780 path goes through traefik by Service DNS, and in-cluster consumers use Service DNS; LAN clients use the node IP `10.0.77.12` directly). Remaining collision checks are C02's port-collision review: re-read every pod spec on node `dev` for `hostNetwork: true` + port bindings, and enumerate every socket the pod opens (snapserver/roc set above, Avahi UDP 5353, shairport-sync's AirPlay listener) against host listeners before landing.
- Card read: one `dev-boards get_card_details` call (board `TNQJ2BrXenZovngTS`, card `8dxxQbZmKNYZx89Fr`, AD-403). All five standard checklists are empty (post-plan write-back pruned every unchecked item in run 1); `Sessions` holds only the completed run-1 line, so this is run `-1`; `PRs` null; all routing dropdowns unset. **Degrade:** the deployed build returned no `comments` block (predates the cf-169 comments leg), so `CARD.yaml` is written from the available read (description, checklists, fields) with the degrade noted in its header, and the re-pick defect record is grounded from `EXPLORE.md` and run 1's `DECISIONS.md`/`chunks/C03.md` — frozen history, not edited.

## Kickoff consumption (recorded, not re-asked)

- Lane: `-pr` (`agent-test` opens the run's FIRST PR after planning; the deploy watcher claims the VERIFIED depth at step 10).
- Lifecycle: all five standard checklists blank → the **nine-stage default loop**: Kickoff (rename + worktree), Exploration (done — `EXPLORE.md`), Agent Decides Research, Planning, Test Writing, Chunk Development, Chunk Review, Final Review, Deployment. `Pre Plan Research`, `Post Plan Research`, and `Single Session` are out.
- Human in the Loop: blank → `Deployment` only. `Planning` fires only on a LARGE plan (four or more containers/charts/services). This plan touches **1 chart** (`charts/snapcast`) and **1 test file**, one service (the dev snapcast pod) — count 1, NOT large, so no Planning stop; the plan-approval gate does not fire for this run. `plan_status: approved` on the batched-round fold, per the launch instruction. Recorded here per the Blank-defaults duty.
- Models: inherit (blank Model(s), `Provider: Local` assumed for the unlabeled card); `Interactive` unset → `Async`; `Parallel Sessions` unset → effective 4. Type: `debug` (best guess from the defect shape; the slug keeps run 1's `chore` name).

## Folded rulings (batched question round, 2026-12-23)

- **Q1 — SHARED-/RUN SINGLE STARTER.** One `initContainers` starter starts dbus+Avahi on a shared `/run` emptyDir; snapserver and the shairport-sync sidecar consume it. `ENABLE_AVAHI=0` is only ever paired with the starter (alone it hangs — the trap).
- **Q2 — GATE ON THE 0.35.0 REBUILD.** The fix lands against snapserver 0.35.0. The repo builds it (`containers/snapcast` via the `main-sync` → `build-containers` fan; ledger `2026.12.2` proves the publish), so the build leg is C01: verify the published fleet image and repoint the chart at its calendar pin. No external/manual rebuild act exists.
- **Q3 — runAsUser: 0 ACCEPTED.** Container-level `runAsUser: 0` + `runAsNonRoot: false` under pod-level `runAsNonRoot: true` stands (prowlarr precedent, `fsGroup: 1000`).
- **Q4 — Starter image: shairport-sync 5.8.2 foreground starter** (dbus+Avahi on the shared `/run`).
- **Q5 — Sidecar shares `/run` with the starter and uses `ENABLE_AVAHI=0`** (paired with the starter only, never alone).
- **Q6 — HOME OUT OF SCOPE.** Home stays pinned on published 1.0.14; the fix lands on the local chart (dev) only.
- **Q7 — `hostNetwork` ADDED NOW**, with the port-collision review grounded above (single node `dev`, three `svclb` binders ⇒ Services flip to `ClusterIP` in C02; residual checks in C02's review).

## Commands

- ledger: `bash scripts/forgejo-tag-state.sh latest containers/snapcast` (newest `containers/snapcast/<20yy.M.N>` tag + peel sha; the registry form is `yy.mm.N`)
- registry: anonymous manifest read of `git.spencerslab.com/curatedforest/snapcast:<yy.mm.N>` (config/history must show the 0.35.0 snapserver deb layer; no docker daemon, no local build)
- test: `export PATH=$HOME/.local/bin:$PATH; python3 -m pytest charts/snapcast/tests/ -q` (per-directory; helm-guarded, skips without helm on PATH)
- lint: `export PATH=$HOME/.local/bin:$PATH; helm lint charts/snapcast`
- template: `export PATH=$HOME/.local/bin:$PATH; helm template snapcast charts/snapcast` (inspect: exactly one Deployment, container/initContainer set, `/run` mounts, `hostNetwork: true`, Service types, no `OVERRIDE_*`)
- daemon-grep: `grep -rnE 'avahi|mdns-repeater' charts/snapcast/values.yaml services/dev/prod/values.yaml` and the rendered template output — exactly one starter (`dbus-avahi`); `mdns-repeater` never
- aislop: `npx aislop ci --changes` (every touched file must clear the score floor, no error-severity findings)
- No docker daemon exists in agent sessions: runtime proof (pod starts, no dbus bind error, Avahi client created, `hostNetwork` binds) is the Deployment stage's read-back, not a chunk command.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|-------------------|
| C01 | Gate on 0.35.0: verify the published fleet image and repoint the chart's main image | S | 1 | [] | The 0.35 build already landed via the main-sync fan (ledger proof); this chunk only verifies it and moves the chart's image pin off the dead ghcr `:main` |
| C02 | Pod shape: shared-`/run` starter + root sidecar + `hostNetwork` (with port-collision review) | M | 2 | [C01] | C02's render and acceptance are against the gated 0.35.0 image C01 pins; keeping the pin reviewable separately from the pod-shape risk |

## Wave order

1. C01
2. C02

## Risks / assumptions

- Container-level `runAsUser: 0` + `runAsNonRoot: false` under pod-level `runAsNonRoot: true` is ruled accepted (Q3, prowlarr precedent); `fsGroup: 1000` chowning the `emptyDir` `/run` is harmless for a root starter and uid-1000 main.
- The starter's `avahi-daemon` pid file must appear before the shairport-sync wait loop polls (initContainers precede regular containers; the loop polls every 5 s) — dev must verify the command stays foreground.
- Main (uid 1000) connecting to the root-started dbus socket over the shared `/run` is a runtime property; only the mount is render-checkable here.
- `hostNetwork` on the single node `dev` makes the pod's `0.0.0.0` binds host-wide; the three `svclb` LoadBalancer binders are removed by the `ClusterIP` flip, but C02 must re-verify no other hostNetwork pod or host listener claims 1704/1705/4953/1780/10001–10003/5353 (and shairport-sync's AirPlay listener) before landing.
- The fleet-registry pin is a manual ledger read (no renovate rule covers `curatedforest/*`); C01 pins the newest ledger tag at dev time, and a later fan mints the next `26.12.N` — the pin must be re-read, never assumed from this plan's `26.12.2`.

## Open questions

None — Q1–Q7 were folded in the batched question round (2026-12-23); the answers are recorded in `QUESTIONS.md` and the Folded rulings section above.