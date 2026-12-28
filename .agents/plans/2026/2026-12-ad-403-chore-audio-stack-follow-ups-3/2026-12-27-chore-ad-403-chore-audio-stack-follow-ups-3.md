# PLAN: Disable IPv6 in Avahi on the snapcast dbus-avahi starter (AD-403 run 4)
feature: 2026/2026-12-ad-403-chore-audio-stack-follow-ups-3
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Stop the `dbus-avahi` starter's `fe80::` log churn by delivering an Avahi config with IPv6 off to the one place Avahi runs: a chart ConfigMap mounted at the daemon's compiled-in default path, `/etc/avahi/avahi-daemon.conf`. The starter's run-3 idempotent command and capability set stay verbatim — the fix is a new mount, not a new command.

## Out of scope

- The starter command, its `CHOWN`/`SETUID`/`SETGID` capability set, image, resources, `restartPolicy`, and the shared `/run` emptyDir (run 3's shape, pinned by existing test arms).
- `main`, the `shairport-sync` sidecar, pod-level security context, services, `hostNetwork`, and the fleet image pin `26.12.2`.
- `Chart.yaml` (the build lane bumps it), `services/**`, `containers/**`, home, a second dbus/Avahi/mDNS daemon, `mdns-repeater`, pod/host-level IPv6 sysctls, and any `snapserver.conf` change.
- Runs 1–3 of AD-403 (`2026-12-ad-403-chore-audio-stack-follow-ups/`, `…-1/`, `…-2/`) — frozen history; read for context, never edited.

## Commands

- dependency (first, always): `helm dependency update charts/snapcast` (the vendored `app-template` tarball is gitignored; without it `helm template`/pytest fail on the missing dependency, not on chart content — EXPLORE.md §5 baseline: 11 failed / 1 passed).
- lint: `export PATH=$HOME/.local/bin:$PATH; helm lint charts/snapcast`
- smoke: `export PATH=$HOME/.local/bin:$PATH; helm template snapcast charts/snapcast`
- test: `export PATH=$HOME/.local/bin:$PATH; python3 -m pytest charts/snapcast/tests/ -q` (per-directory; 12 preserved arms + 3 new arms = 15)
- quality: `npx aislop ci --changes` (0 errors, 0 fixable warnings on every touched file)

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Avahi IPv6-off ConfigMap mounted on the starter only | S | 1 | [] | — |

## Wave order

1. C01

## Risks / assumptions

- `disable-ipv6=yes` does **not** exist in Avahi 0.8 and is fatal (`Invalid configuration key … exit 255`) — EXPLORE.md §3, source- and binary-grounded. The evidence-backed keys are `[server] use-ipv6=no` plus `[publish] publish-aaaa-on-ipv4=no`; the second key is required or the `INET6` interface object is still created and the `fe80::` churn persists.
- A missing or unreadable `/etc/avahi/avahi-daemon.conf` is fatal to `avahi-daemon` (exit 255), so a wrong `persistence.avahi-conf` `name:` fails loudly at pod mount time rather than silently at `exec` time — the kubelet pre-start mount makes presence guaranteed or loud.
- `subPath` mounts do not live-update when the ConfigMap changes; a pod restart picks up edits. Acceptable — Argo rolls the pod on chart change (folded Q4).
- The shipped file's active rate limiting (`ratelimit-interval-usec=1000000` / `ratelimit-burst=1000`) is not a code default (0/0), so a minimal hand-written config would silently lose it; the ConfigMap therefore carries the full shipped file with only the two keys changed (folded Q1/Q2).
- pytest proves the render, not runtime behaviour: that `fe80::` churn stops is the Deployment stage's live read-back, not a chunk acceptance criterion. The read-back is the wider one (folded Q3): starter up, no `fe80::` churn, and IPv4 `_snapcast._tcp` / AirPlay discovery still works.

## Folded rulings (batched question round, 2026-12-27)

All six answers match the draft's best guesses; no guess was reversed.

- **Q1 — Full shipped file.** Carry the full shipped `avahi-daemon.conf` with only `use-ipv6=no` and `publish-aaaa-on-ipv4=no` changed. A minimal `[server]`-only file loses the shipped rate limiting (code defaults 0/0).
- **Q2 — Wide-area stays commented.** `[wide-area] enable-wide-area` stays commented, exactly as shipped in the image.
- **Q3 — Wider Deployment read-back.** The read-back covers the starter up, no `fe80::` churn, and IPv4 `_snapcast._tcp` / AirPlay discovery still working — the symptom's actual contract, not starter-up alone.
- **Q4 — `subPath` staleness accepted.** A ConfigMap edit needs a pod restart to take effect via `subPath`; Argo rolls the pod on chart change.
- **Q5 — `publish-a-on-ipv6` stays commented.** `#publish-a-on-ipv6=no` is left commented as shipped; with `use-ipv6=no` the key is inert either way.
- **Q6 — `chore` type kept.** The minted `chore` type/slug stands (`ad-403-chore-audio-stack-follow-ups-3`).

`plan_status` is now `approved` (folded). Not LARGE (1 chart), so no Planning stop fired; `Deployment` is the only stop.

## Open questions

None — Q1–Q6 were folded in the batched question round (2026-12-27); the answers are recorded in `QUESTIONS.md`, `DECISIONS.md`, and the Folded rulings section above. All six confirmed the draft's best guesses.