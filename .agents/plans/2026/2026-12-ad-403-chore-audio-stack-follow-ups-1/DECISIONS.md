# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Files are the bus: every hand-back ends in a RESULT block; coord writes it into STATE.json before anything else.
- The defect record for this run is `EXPLORE.md` plus run 1's frozen `DECISIONS.md` and `chunks/C03.md` in `2026-12-ad-403-chore-audio-stack-follow-ups/`; run 1's folder is history and is never edited.

## Decisions
- 2026-12-23 plan: NOT LARGE — the plan touches 1 chart (`charts/snapcast`) and 1 test file, one service (the dev snapcast pod). Count: 1 (< 4 containers/charts/services ⇒ the `Planning` Human-in-the-Loop stop does not fire; the plan-approval gate does not fire on this run). `Deployment` is the only stop (blank default). Recorded per the Blank-defaults duty.
- 2026-12-23 plan: Lifecycle is the nine-stage default loop (all five standard checklists blank: Kickoff, Exploration — done, Agent Decides Research, Planning, Test Writing, Chunk Development, Chunk Review, Final Review, Deployment). Lane is `-pr`: `agent-test` opens the run's FIRST PR after planning.
- 2026-12-23 plan: type is `debug` (post-merge defect); the minted surfaces keep the `chore` slug (`ad-403-chore-audio-stack-follow-ups-1`, run `-1` of AD-403 — the card's `Sessions` stack's newest line names the completed run 1). Models inherit (blank Model(s), `Provider: Local` assumed); `Interactive` unset → `Async`; `Parallel Sessions` unset → effective 4.
- 2026-12-23 plan: no-second-daemon rule carried from run 1 (DECISIONS 2026-12-20, card item 2): never run standalone `avahi`/`mdns-repeater` anywhere; the OPNsense `os-mdns-repeater` is the one repeater. The only Avahi-shaped allowance in this run is the single starter the folded Avahi decision permits, if any.
- 2026-12-23 plan: sidecar fix is unconditional and required regardless of the Avahi decision — a `persistence.run` `type: emptyDir` mounted at `/run` for the shairport-sync sidecar plus a container-level root security context (`runAsUser: 0`, `runAsNonRoot: false`, drop ALL retained). A writable `/run` alone is insufficient (dbus drops to `messagebus`, Avahi ownership is root/`avahi`-only). `ENABLE_AVAHI=0` alone is banned (the `run.sh` pid-wait loop hangs forever); it is allowed only paired with a starter + shared `/run` (plan Q5).
- 2026-12-23 plan: the main Avahi decision was left open at draft (best-guess shared-`/run` single starter, initContainer, `restartPolicy: Always`) — folded 2026-12-23 by the Q1 ruling below (shared-`/run` single starter, confirmed).
- 2026-12-23 plan: no `Chart.yaml` version bump (CI credit law), no `hostNetwork` (deferred from run 1 C03 review; needs a port-collision review first), no `readOnlyRootFilesystem` on the sidecar, no probes added (the chart has none today; runtime proof is the Deployment stage's read-back).
- 2026-12-23 plan: home is out of scope — `services/home/` consumes snapcast `1.0.14` as an umbrella subchart and stays pinned; no `services/home/` change in this run.

## Rulings folded (2026-12-23 batched question round)
- 2026-12-23 human (Q1): main Avahi decision = SHARED-/RUN SINGLE STARTER — one initContainer starts dbus+Avahi on a shared `/run` emptyDir; snapserver and the shairport-sync sidecar consume it; `ENABLE_AVAHI=0` only ever paired with the starter (alone it hangs — the trap). Rejected: announce-off (`[server] mdns_enabled = false`) and accept-the-error.
- 2026-12-23 human (Q2): IMAGE BASELINE = GATE ON THE 0.35.0 REBUILD. The repo builds it — `containers/snapcast/Dockerfile` pins `SNAPCAST_VERSION=0.35.0` (AD-133, `d7b9fed92`), the `main-sync` → `build-containers` fan publishes it to the enumerated forge-only fleet, and the ledger tag `containers/snapcast/2026.12.2` (peel `108ca1f95`, after the AD-133 merge; mint runs only after every push succeeded) proves the publish. So the build leg is C01 (verify ledger + registry, repoint the chart off the dead `ghcr.io/ownyourio/snapcast:main` 0.28.0 onto the fleet calendar pin), not an external/manual act. Rejected: fixing against the deployed 0.28.0.
- 2026-12-23 human (Q3): container-level `runAsUser: 0` + `runAsNonRoot: false` under pod-level `runAsNonRoot: true` is ACCEPTED (prowlarr precedent, `fsGroup: 1000`) — the sidecar root securityContext stands.
- 2026-12-23 human (Q4): starter image = shairport-sync `5.8.2` foreground starter (dbus+Avahi on the shared `/run`). Rejected: the snapcast image (0.35 carries Avahi only via Debian Recommends, unverified).
- 2026-12-23 human (Q5): the sidecar shares `/run` with the starter and uses `ENABLE_AVAHI=0` (paired with the starter only, never alone).
- 2026-12-23 human (Q6): HOME OUT OF SCOPE — home stays pinned on published 1.0.14; the fix lands on the local chart (dev) only.
- 2026-12-23 human (Q7): `hostNetwork` ADDED NOW, with a port-collision review grounded on live reads (single node `dev`, k3s 1.37.3, IP `10.0.77.12`; the live pod declares no `hostNetwork`/`containerPorts`; the three snapcast `LoadBalancer` Services have live `svclb-*` binders on the host, so C02 flips them to `ClusterIP` and sweeps every pod spec on the node for `hostNetwork` overlaps).
- 2026-12-23 plan (fold): chunking re-cut from one chunk to two — C01 (0.35.0 gate: verify + repoint, wave 1) then C02 (pod shape: starter + `/run` + `hostNetwork`, wave 2, depends_on C01) — so the image pin is reviewable separately from the pod-shape risk. `plan_status: approved`; NOT LARGE (1 chart), Deployment-only stop.

## Deferred
- Home bump to the fixed chart version (would inherit the sidecar and the `/run` fix; umbrella `{{ .Release.Name }}` ConfigMap naming unproven) — separate review.
- Runtime discovery verification post-deploy (iPhone AirPlay / `_snapcast._tcp` via the OPNsense repeater leg) — Deployment stage read-back, not a chunk acceptance criterion.
- LAN clients that used the MetalLB LoadBalancer IPs for 1704/1705/4953/1780 must use the node IP `10.0.77.12` directly after the C02 `ClusterIP` flip — operator note for the Deployment handoff.