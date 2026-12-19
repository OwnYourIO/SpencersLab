# PLAN: Audio Ad Detection — live-lane completion (AD-133 re-run)
feature: 2026/2026-12-cf-133-feat-audio-ad-detection-1
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

> **Status: the batched owner round of 2026-12-17 landed.** All eight planning
> questions are answered and folded in (the ledger is the `## Open questions`
> section); three answers overrode the plan's guesses — Q1 the roll stays in this
> ticket, Q2 the tap is `SpencersStream`, **Q3 the worker moves to the add-on
> broker (verdict (c)), overriding the prior run's settled (a) re-point** — and Q7
> closes the image pin this run. Nothing here is open or awaiting input.

## Goal

Make the already-deployed ad detector actually receive audio and get its event
into Home Assistant: delete the `--volume 100` argument that kills the snapclient
child in argument parsing before it ever opens a socket (snapclient 0.32+ treats
an unknown option as fatal, and `--volume` has never existed), make a fatal child
startup visible in the pod log so that class can never be swallowed again, point
the tap at the `SpencersStream` stream, and ship the credentials that let the
worker publish to the broker Home Assistant actually uses. The snapserver
0.28.0→0.35.0 roll rides in this ticket as well, after the client fix is verified.

**Re-run posture:** nothing here rebuilds what the prior run shipped — its
container, chart, services wiring and t1–t31 suite are on main and deployed
(EXPLORE §1). This run changes behaviour and finishes live legs.

## Out of scope

- Home Assistant automations (mute/duck) and dashboard cards — the prior run's
  deferred ask #1, still a follow-up card; this run creates no cards.
- Re-pointing Home Assistant's `mqtt` integration, and the zigbee2mqtt broker
  question it implied. **Resolved by Q3: HA stays on its add-on broker and the
  worker moves to it**, so the zigbee leg is untouched by this run.
- snapcast #1563: watchdog-only posture stands. PR #1571 merged to `develop`
  2026-11-25 but **no release contains it** (newest is v0.35.0), so every
  installable deb still has the bug. Revisit trigger: **v0.36.0 released** — then
  bump `ARG SNAPCAST_VERSION` and keep the watchdog.
- Catalogue seeding code (Q6: none — the existing capture → auto-promote lane and
  the `promote` CLI are the seeding surface) and probe retuning (Q8: none now).
- Carried hygiene minors from the prior close: `ExecuteAsync` line-count split,
  `aad_snapclient_respawns_total` flap counter, escalation counter's
  natural-exit blindness (ruled by design).
- Any hand-bumped `Chart.yaml version:`; any merge, push to `main`, or
  force-push. Landing is the owner's alone. (The `image.tag:` pin in C01 is the
  owner's explicit ruling — Q7 — and it is a *published* tag, never invented.)

## Commands

```bash
# fresh-worktree precondition (the app-template tgz is gitignored; without this
# the render arms t25-t28 + the t30 whole-plan arm read red for the wrong reason)
export PATH=$HOME/.local/bin:$PATH && helm dependency build charts/audio-ad-detection

bash tests/containers/audio-ad-detection.sh                     # t1..t35; exit 0 once C03 lands (t34 is red-for-absence until then)
bash tests/containers/audio-ad-detection.sh t6 t29 t32 t33 t35   # per-arm (C01)
bash tests/containers/audio-ad-detection.sh t25 t34              # per-arm (C03)
bash tests/argocd-fanout/disposal.sh                             # the sentinel↔UUID 1:1 law (d5)
helm lint charts/audio-ad-detection
helm template charts/audio-ad-detection > /tmp/opencode/aad-render-default.yaml
helm template charts/audio-ad-detection --set app-template.monitoring.annotations=false \
  > /tmp/opencode/aad-render-off.yaml
# the (c) leg's gated render — qualified --set, the repo idiom
helm template charts/audio-ad-detection --set bitwardenIds.audio-ad-detection-mqtt=00000000-0000-0000-0000-000000000000 \
  > /tmp/opencode/aad-render-creds.yaml
helm lint charts/snapcast && helm template charts/snapcast      # C02
hadolint --failure-threshold error containers/audio-ad-detection/Dockerfile
hadolint --failure-threshold error containers/snapcast/Dockerfile
grep -rn -- '--volume' containers/audio-ad-detection/src         # must be empty
grep -n 'SNAP_STREAM_ID\|tag:\|pullPolicy' charts/audio-ad-detection/values.yaml
grep -n 'audio-ad-detection' custom-values/home/prod-values.yaml # the (c) UUID leg
bash scripts/forgejo-tag-state.sh latest containers/audio-ad-detection   # the pin's source of truth
npx --yes aislop ci --changes                                    # quality gate
```

`docker build` / `dotnet build` have no daemon or SDK in agent sessions: report
`docker build => no-daemon, CI-deferred` (the designed passing shape, cf-77). The
forge `build-containers.yaml` run on the pushed branch is the authoritative
compile — this ticket's history shows ten C# rule classes no static sweep caught.
Live read-backs are read-only MCP only: `readonly-home-kubernetes` (`pods_get`,
`pods_log`) and `readonly-global-homeassistant`; **no tier grants pod exec, and
the readonly tier cannot read Secrets** (verified this round: `secrets
"home-zigbee2mqtt-secret" … is forbidden` for
`system:serviceaccount:default:kubernetes-mcp-readonly`) — so anything that needs
a secret value is an owner leg.

**Commands verified by planning** (this worktree @ `32d542f0b`, re-run after the
owner round on 2026-12-17): the dependency build then
`bash tests/containers/audio-ad-detection.sh` reads **31 ok / 0 failed / 0
skipped, exit 0**; `bash tests/argocd-fanout/disposal.sh` reads **7 ok** (so the
sentinel↔UUID pair C03 adds must keep d5 green); `helm lint` passes on both
charts and both chart renders run; `grep -rn -- '--volume'` hits exactly
`SnapClientSupervisor.cs:343` (t32's designed red-for-absence baseline);
`scripts/forgejo-tag-state.sh latest containers/audio-ad-detection` answers
`tag=containers/audio-ad-detection/2026.12.1 sha=8eaa4292a0a2…`; and the qualified
creds render (`--set bitwardenIds.audio-ad-detection-mqtt=<uuid>`) answers
**zero** `kind: ExternalSecret` today — the chart's gated template is C03's to
write, so that is t34's red-for-absence baseline and AC1's present-day proof.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Make the child connect: drop `--volume 100`, add an error keyword to the stderr tail, tap `SpencersStream`, close the image pin | S | 1 | [] | — |
| C02 | snapserver 0.28.0 → 0.35.0 roll | M | 2 | [C01] | Verification ordering, not an interface: the roll restarts the shared server and would confound C01's `Hello from audio-ad-detection` read-back |
| C03 | The verdict-(c) MQTT credential leg (chart + ExternalSecret + custom-values) + whole-plan validation + the live-leg runbook | M | 3 | [C01, C02] | The credential leg needs the add-on broker address the owner supplies and the Bitwarden item they mint, and the runbook must state the rolled version and the broker the read-backs expect |

## Wave order

1. **C01** — the whole live failure plus the two chart-value changes (tap value,
   image pin) in one mergeable change with its regression arms.
2. **C02** — the snapserver roll, independent of C01's files (a different
   container), held to wave 2 so the client fix is verified first.
3. **C03** — the credential leg, the final validation pass, and the owner-leg
   hand-back. Grows to M because Q3 put real wiring in this run.

## Post Plan Research focus

The card checks `Post Plan Research`; two facts still carry weight and everything
else in this plan is source-verified in RESEARCH.md R5:

1. **Does the client's mixer attenuate the file player's stdout?** The server
   sends the group/client volume in ServerSettings (verified) and Q4 ruled no
   `Client.SetVolume` leg, so the server-side default is the only volume the tap
   ever sees. If the mixer does scale the PCM before `file` writes it, then a
   turned-down detector group degrades matching — the rule "never lower or mute
   that group in snapweb" belongs in C03's runbook either way.
2. **Does a freshly created group play anything before `Group.SetStream`
   lands?** The group-creation path is verified; the stream a brand-new group
   receives is not. Q2 fixed the target (`SpencersStream`) and C02's roll does not
   add `default_source` (declined, see C02 notes), so the startup RPC stays the
   only assignment mechanism — if the answer is "it plays nothing", the tap is
   silent until the RPC lands, which is worth knowing when reading a fresh pod.

## Risks / assumptions

- **The root cause is source-deterministic, its confirmation is live.** R5 §1
  proves the argv cannot reach a socket on 0.32+. If `Hello` still does not appear
  after the fix, the `[Fatal]` line C01 makes visible is the next input — which is
  why the keyword rides in the same chunk rather than a later one.
- **The pin C01 closes points at a pre-fix build (owner-ruled, Q7).** The only
  published calendar tag is the build minted at `8eaa4292a`, which predates this
  run's fix, and the pod today runs the rolling `:main`. After C01 merges the
  chart pins `26.12.1`, so **the deployed image is the pre-fix one until the pin
  is bumped to the tag this run's own fan mints** — the repo's normal pinned-image
  loop (Renovate or an owner bump). C03 carries that bump as a named owner leg and
  C01's live acceptance is only dischargeable after it. This is the owner's
  explicit call, recorded in DECISIONS; nobody re-derives it.
- **Tag-form trap:** the registry tag is `26.12.1` (`yy.mm.N`) and the ledger tag
  is `containers/audio-ad-detection/2026.12.1` — the same stamp read two ways
  (container-creation skill). Only the registry form is pullable; `2026.12.1` in
  `image.tag` is an `ImagePullBackOff`.
- **The tap is `SpencersStream`, the roc-recv source only** (Q2). Ads carried by
  `LMS`, `MusicAssistant`, the `default` fifo, or the `Spencer` meta are not
  sampled by that group. Changing the scope later is a one-value chart edit.
- **The tap is the detector's own group.** Verified in the deployed server's
  source: on Hello, an unknown client id gets a **newly created group holding only
  that client** (`server/config.cpp` `addClientInfo`), and its volume comes from
  `[streaming_client] initial_volume` (default 100). With the pinned `hostID` the
  id is stable, so `Group.SetStream` never re-points the household speakers.
- **Muted group = silent tap.** The 0.28 default is `send_to_muted = false`; a
  muted detector group still gets silence ticks from the file player, so the
  watchdog stays quiet while nothing is detected (see Post Plan Research 1).
- **The (c) leg is mint-gated and must land whole.** A `services` sentinel with no
  `custom-values` UUID reddens the repo's 1:1 law (`disposal.sh` d5), and an
  `envFrom` pointing at a secret the ExternalSecret cannot create leaves the pod
  in `CreateContainerConfigError`. So: the owner mints the Bitwarden login item
  and supplies its UUID first, then the sentinel + UUID + template land in one
  commit. A partial landing is a defect, not a stage.
- **Switching brokers orphans retained payloads.** The worker's retained discovery
  and `online` payloads already sit on `home-mosquitto`; after the move they stay
  there as stale records while HA reads the add-on broker. C03's runbook carries
  the cleanup as an owner leg.
- **Old-client half of the roll matrix.** audio-kitchen (0.28.0) and house-lights
  (0.27.0) against a 0.35 server are expected fine on the protocol-2 evidence but
  are the risk C02 names; the roll is revertible by a `main` revert.
- **The catalogue is empty** (`tracks=0`): detection stays silent until capture →
  auto-promote (2 sightings / 24 h / 20 per day) or a manual `promote` lands.
- **Routing is already resolved** (owner directive 2026-12-16: the q27 lane is
  parked/unconfirmable, so the card's Dense + Local answer maps to the NORMAL
  grammar BASE cells). This plan carries no model work.

## Open questions

**None open.** The batched owner round of 2026-12-17 answered all eight; recorded
here as the ledger, with what each answer changed in this plan (the pre-answer
guesses are in DECISIONS.md and git history):

- **Q1 — snapserver roll: in this ticket** (overrode the plan's own-card guess).
  C02 lost its scope gate and is unconditional at wave 2; C03 stays wave 3.
- **Q2 — the tapped stream is `SpencersStream`** (the plan guessed `Spencer`).
  C01 task 4 writes that value; the t29 re-pin is unconditional; the tap-scope
  consequence is a risk line, not a question.
- **Q3 — verdict (c): HA keeps `core-mosquitto`, the worker publishes there with
  Bitwarden-backed credentials** (the owner overrode the prior run's settled (a)
  re-point, which is what this planning had surfaced as the zigbee-coupled option).
  C03 grew from a runbook chunk into the credential leg (chart env + `envFrom` + a
  gated `ExternalSecret` + the `services` sentinel + the `custom-values` UUID), new
  arm t34, and the mint-first ordering rule. The prior run's verdict (c) fallback —
  planned, unbuilt — is now the shipped shape.
- **Q4 — accept the server-side volume default, no code** (confirms the draft).
- **Q5 — stderr keyword add only, no Debug dump** (confirms the draft).
- **Q6 — no seeding code, existing capture/promote legs** (confirms the draft).
- **Q7 — close the `PIN-ME` this run at the published tag** (overrode the plan's
  post-merge guess). C01 gains the pin task; the pre-fix-build consequence is a
  named risk plus C03's post-merge bump leg.
- **Q8 — no probe change now** (confirms the draft; revisit only on C03's
  restart-counter read-back).

## Deferred / owner legs

- Mint the Bitwarden login item for the add-on broker's MQTT account and supply
  its UUID (Q3's credential leg cannot land before it), plus the broker host:port
  the cluster uses to reach it — the readonly tier cannot read Secrets, and z2m's
  startup log line is the agent-side read if the owner prefers not to paste it.
- Merge the branch and let the fan build; then the C03 read-backs, **and the pin
  bump from `26.12.1` to the tag that build mints** (Q7's follow-through).
- Clear the stale retained discovery/`online` payloads left on `home-mosquitto`
  after the broker switch.
- L5–L7 live legs (candidate files on the PVC, promotion observation, graceful
  shutdown, snapserver-restart watchdog) — all need exec or the CLI, so owner-run.
- The follow-up card for HA automations + dashboard; the `renovate.json`
  calendar-rule re-target to the fleet registry (an owner roll from the
  2026-12-10 forge-only ruling — which is also why a fleet-registry pin is not
  Renovate-tracked today, so the pin bump above is a manual leg).
- snapcast **v0.36.0 release** → revisit the #1563 watchdog posture and bump
  `ARG SNAPCAST_VERSION`.
