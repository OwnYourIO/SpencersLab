# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Files are the bus: every hand-back ends in a RESULT block; coord writes it into STATE.json before anything else.
- The defect record for this run is `EXPLORE.md` (scout-grounded, run 4 of AD-403); runs 1, 2 and 3 (`2026-12-ad-403-chore-audio-stack-follow-ups/`, `…-1/`, `…-2/`) are frozen history and are never edited.

## Decisions
- 2026-12-27 plan: NOT LARGE — the plan touches 1 chart (`charts/snapcast`) and 1 test file, one service (the dev snapcast pod). Count: 1 (< 4 containers/charts/services ⇒ the `Planning` Human-in-the-Loop stop does not fire). `Deployment` is the only stop (blank default). Recorded per the Blank-defaults duty.
- 2026-12-27 plan: Lifecycle is the nine-stage default loop (all five standard checklists blank on the card, verified by one `get_card_details` read: Kickoff, Exploration — done, Agent Decides Research, Planning, Test Writing, Chunk Development, Chunk Review, Final Review, Deployment). Lane is `-pr`: `agent-test` opens the run's FIRST PR after planning.
- 2026-12-27 plan: type is `chore` per the brief (slug/branch/worktree already minted `ad-403-chore-audio-stack-follow-ups-3`, run `-3` of AD-403 — the card's `Sessions` stack's newest line names the completed run 3). Models inherit (blank Model(s), `Provider: Local` assumed); `Interactive` unset → `Async`; `Parallel Sessions` unset → effective 4.
- 2026-12-27 plan: ONE chunk. The change is one ConfigMap + one persistence mount in the one `charts/snapcast/values.yaml`, proven by three test arms in the one existing test file; splitting would mint a half-fix (config without mount, or mount without proof).
- 2026-12-27 plan: the disable keys are `[server] use-ipv6=no` plus `[publish] publish-aaaa-on-ipv4=no` — never `disable-ipv6=yes`. The brief's key does not exist in Avahi 0.8 (EXPLORE.md §3: absent from upstream source, binary strings and man page; the parser rejects unknown keys with exit 255). `use-ipv6=no` alone stops the IPv6 sockets but the `INET6` interface object is still created while `publish_aaaa_on_ipv4` defaults to yes, so the `fe80::` churn would persist; the second key removes the object entirely.
- 2026-12-27 plan: delivery is shape (b) — `configMaps.avahi-conf` + `persistence.avahi-conf` (`type: configMap`, `name: "{{ .Release.Name }}-avahi-conf"`, `advancedMounts` on `dbus-avahi` only, `subPath: avahi-daemon.conf`) mounted at the daemon's compiled-in default `/etc/avahi/avahi-daemon.conf`, starter command unchanged. Rejected: (a) starter writes the file itself (edits the run-3 command, quoting risk, still ends in `exec` against a possibly bad file) and (c) `--file` on `/run` or a non-default mount (needs both a write step and a flag change; a stale `/run` config would persist). The default-path mount is read before any chroot/drop and a missing file is fatal, so the kubelet pre-start mount makes presence guaranteed or loud.
- 2026-12-27 plan: the ConfigMap carries the full shipped `avahi-daemon.conf` with only the two keys changed — preserving the active `ratelimit-interval-usec=1000000` / `ratelimit-burst=1000` (code defaults are 0/0) and the commented `[wide-area] enable-wide-area` exactly as shipped. Rejected: a minimal `[server]`-only file (silently loses the rate limiting).
- 2026-12-27 plan: run-3 shape preserved verbatim — starter command (`rm -f` → `mkdir -p` → `dbus-uuidgen --ensure` → `dbus-daemon --system` → `exec avahi-daemon --no-chroot`) and capabilities (`drop: [ALL]`, `add: [CHOWN, SETUID, SETGID]`), shared `/run` emptyDir, sidecar `ENABLE_AVAHI=0` pairing, `hostNetwork`, three `ClusterIP` Services, fleet pin `26.12.2`. No `Chart.yaml` bump, no `services/**`, no `containers/**`, no home change, no second daemon.
- 2026-12-27 plan: existing 12 test arms preserved unchanged; three new arms (config present and correct, mount shape starter-only, command unchanged) strengthen the contract. All three are expected-red at test-write; none is green-by-design, because all three assert a ConfigMap/mount that does not exist yet. No existing arm is weakened.

## Rulings folded (2026-12-27 batched question round)
- 2026-12-27 human (Q1): Full shipped `avahi-daemon.conf` with only `use-ipv6=no` + `publish-aaaa-on-ipv4=no` changed — a minimal `[server]`-only file loses the shipped rate limiting (code defaults 0/0). Confirms the draft's guess.
- 2026-12-27 human (Q2): `[wide-area] enable-wide-area` stays commented, exactly as shipped in the image. Confirms the draft's guess.
- 2026-12-27 human (Q3): Deployment read-back = starter up + no `fe80::` churn + IPv4 `_snapcast._tcp` / AirPlay discovery still works (the wider read-back, the symptom's actual contract). Confirms the draft's guess.
- 2026-12-27 human (Q4): `subPath` staleness accepted — a ConfigMap edit needs a pod restart; Argo rolls the pod on chart change. Confirms the draft's guess.
- 2026-12-27 human (Q5): `#publish-a-on-ipv6=no` stays commented as shipped. Confirms the draft's guess.
- 2026-12-27 human (Q6): keep the minted `chore` type/slug (`ad-403-chore-audio-stack-follow-ups-3`). Confirms the draft's guess.
- 2026-12-27 plan (fold): `plan_status: approved`; NOT LARGE (1 chart), Deployment-only stop. All six answers confirmed the draft's guesses; none reversed.

## Deferred
- Live read-back (starter stays up, no `Registering new address record for fe80::…` lines, IPv4 `_snapcast._tcp` / AirPlay discovery still works) — Deployment stage, not a chunk acceptance criterion; pytest cannot prove runtime behaviour. Depth fixed by folded Q3 (wider read-back).
- Home bump to the fixed chart version — separate review (run-2 Q6 ruling stands).