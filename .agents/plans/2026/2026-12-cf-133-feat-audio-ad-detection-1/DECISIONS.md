# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Board-driven re-run on card AD-133 (`NPuFqZkaYDtCcCeaB`), slug
  `cf-133-feat-audio-ad-detection-1` (D11 sequential mint over the completed
  prior run); kickoff answers come from the card's checklists + custom fields,
  already handed in the launch — never re-asked (boards Card-driven kickoff).
- Checked-stages-only: stage list = the card's checked Lifecycle items, spelled
  in the legacy `Pre Plan Research` / `Post Plan Research` form per the Stage
  map's transition rule.
- No-questions rule for this planning session: every ask lands in the plan's
  `## Open questions` with its best guess and impact, and goes to the owner in
  one batched round (the boards Batched question protocol); the plan is
  re-launched with the answers before approval.
- Mining rule: the prior run's folder
  (`.agents/plans/2026/2026-11-cf-133-feat-audio-ad-detection/`, tracked on main)
  is history and its rulings are settled input; anything load-bearing is
  re-verified against this tree + the live cluster as EXPLORE.md did. Its
  `chunks/C05.md` stays the plan of record the suite's t31 pins against —
  `PLAN_DIR` in the test script is NOT re-pointed at this folder.

## Decisions
- 2026-12-17 plan: **HOT FIX OVER ANY VERSION MOVE** (RESEARCH.md R5 authority).
  Remove `--volume 100` from the snapclient argv and add an error-class keyword
  to the stderr tail. Alternatives rejected: (a) upgrading snapserver 0.28→0.35
  as the fix — R5 §2 source-proves client 0.35 ↔ server 0.28 is compatible
  (protocol 2 both sides, no version gate in the 0.28 `onHello`), so the server
  is not the cause; (b) downgrading the worker's snapclient to ≤0.31 — the only
  versions that tolerate the bogus flag predate the positional-URL form (0.32.0),
  so it *still* needs an argv change, gains nothing, and keeps the #1563 bug;
  (c) treating it as a liveness-probe problem — the probe churn is a symptom. Why:
  the child throws in `main()` before opening a socket (`exit 1` at 0 s, no
  Hello), which is exactly the live signature, and R5 §4(c1) is the one change
  every other option still needs.
- 2026-12-17 plan: **stderr visibility = keyword add, not a dump.** Extend
  `StderrTailKeywords` with `Exception` and `Fatal`. Rejected: a full dump at
  Debug (a server outage makes the child log ~once a second → pod-log spam, and
  it needs a log-level plumbing decision), and log-level-only changes (they do not
  fix a filter that drops the line before it is ever level-checked). Why: this
  incident's smoking gun was dropped by the filter, and the cheapest durable fix
  is a keyword — recorded as Q5 with the impact so the owner can still deepen it.
- 2026-12-17 plan: **the tap is the detector's own group — verified, assumed
  before.** From the deployed server's own source (snapcast v0.28.0
  `server/server.cpp` Hello path → `Config::addClientInfo` in
  `server/config.cpp`): a client id with no group gets a **new group containing
  only that client**, and its volume comes from `streamingclient.initialVolume`
  (default 100) sent in ServerSettings. Consequences taken into the plan: the
  `Group.SetStream` that `SNAP_STREAM_ID` drives cannot disturb the household
  speakers (so L2.5 is a value-only, low-risk change); no `Client.SetVolume` leg
  is needed (Q4); the muted-group starvation risk is stated rather than guessed
  (`send_to_muted` default false). Rejected: writing L2.5 as "rename the family
  group" — the chart comment's own wording, which is wrong about what the value
  is (a **stream** id, and the stream's `id` is its config `name`).
- 2026-12-17 plan: **L4's consequence is on the table before anyone re-points a
  broker.** SUPERSEDED the same day by the Q3 entry above (verdict (c) shipped) —
  kept because it is the record of why the prior ruling went back to the owner.
  The prior round settled verdict (a) (HA re-points at `home-mosquitto`)
  without carrying that HA's single `mqtt` entry is the source of every mqtt
  entity and they are zigbee2mqtt-sourced (EXPLORE §3), with z2m's broker/creds in
  the Bitwarden `zigbee2mqtt` secret. Decision: do not treat the re-point as a
  one-line UI leg. Q3 carries both the landing shape and the execution axis —
  (i) keep the prior (a) verdict, **owner-run in the HA UI** as a deliberate
  zigbee2mqtt + HA pair (the plan's guess), (ii) switch to verdict (c) with the
  credential plumbing, whose exact files C03 lists so it is executable rather
  than speculative, (iii) defer to its own card. Rejected: silently executing (a)
  because a prior ruling named it — the blast radius was unknown when that ruling
  was made — and an agent-side `admin-*` HA mutation, which moves every zigbee
  entity with no MCP verb promising a clean discovery re-run.
- 2026-12-17 plan: **t-suite shape.** Two new arms by the test session — t32
  (argv option allow-list + no `--volume` anywhere in `src/`) and t33 (the stderr
  keyword list keeps its watchdog keywords *and* gains an error-class one) — plus
  a conditional t29 re-pin when `SNAP_STREAM_ID` gets a real value. Rejected:
  minting a snapcast suite for C02 (the roll's proof is CI + a live version read;
  a static arm asserts nothing), and re-numbering t1–t31 (the existing numbers are
  cited in the prior folder's chunk files and in STATE history). Why: the new arms
  must redden on a regression of the exact class that shipped through review last
  time, without weakening an arm that still holds.
- 2026-12-17 plan: **chunk boundaries.** C01 (S) joins the source fix, the stderr
  keyword and the one chart value — three S tasks, one outcome: the tap goes live
  and reports its own failures. C02 (M) is the optional server roll on a different
  container, ordered after C01 for a clean live signal. C03 (S) is the final
  validation + owner-leg runbook, wave 3 because it must state the rolled version.
  Rejected: one mega-chunk fix+roll (mixes a certain hot fix with a risky roll in
  one review, and blurs which change the `Hello` read-back proves), and three
  chunks for C01's parts (they are S and land together).
- 2026-12-17 plan: **model routing is not this plan's work.** The card's
  `Qwen Dense + Local` answer is already routed by the owner directive of
  2026-12-16 to the NORMAL grammar BASE cells (the q27 lane parks and is
  unconfirmable); `Priority` 5 → default class, `Max sessions` unset → 1,
  `Interactive` unset → Real Time. Recorded so no later role re-derives it.

## Owner round 2026-12-17 — consumed, one entry per answer
- 2026-12-17 human (Q1): **the snapserver 0.28→0.35 roll stays in this ticket.**
  Overrides the plan's own-card guess. C02 loses its scope gate and runs at wave 2,
  C03 stays wave 3. The owner takes the old-client watch window (audio-kitchen
  0.28.0, house-lights 0.27.0) inside this ticket rather than as a separate card,
  and the roll forces the live `:latest`/`:main` drift cleanup.
- 2026-12-17 human (Q2): **the tapped stream is `SpencersStream`** (the roc-recv
  source), not the plan's `Spencer` meta guess. C01 writes it unconditionally and
  the t29 re-pin is unconditional. Recorded consequence, not a re-ask: ads carried
  by `LMS`, `MusicAssistant`, the `default` fifo or the `Spencer` meta are not
  sampled by that group, and widening the tap later is a one-value chart edit.
- 2026-12-17 human (Q3): **verdict (c) — Home Assistant keeps `core-mosquitto` and
  the worker moves to it with Bitwarden-backed credentials.** This OVERRIDES the
  prior run's settled verdict (a) (HA re-points at `home-mosquitto`), which this
  planning had surfaced as zigbee-coupled. Consequences folded: C03 became the
  credential leg (chart env + `envFrom` + a gated `ExternalSecret` + the
  `services` sentinel + the `custom-values` UUID, new arm t34); the zigbee2mqtt
  broker and every zigbee entity are untouched by this run; the fallback the prior
  run planned-but-did-not-build is now the shipped shape; the R4 LAN-exposure
  question is a recorded property of the design rather than a blocker; and
  switching brokers orphans the worker's retained discovery/`online` payloads on
  `home-mosquitto`, so C03's runbook carries the cleanup as an owner leg.
- 2026-12-17 human (Q4): **accept the server-side volume default, no code.**
  Confirms the plan: the connecting client receives `streamingclient.initial_volume`
  (default 100) in ServerSettings and no client flag exists, so no
  `Client.SetVolume` leg is built. The "never lower or mute the detector's group"
  rule moves into C03's runbook pending Post Plan Research 1.
- 2026-12-17 human (Q5): **stderr visibility is the keyword add only.** Confirms
  the plan (`Exception`, `Fatal` in `StderrTailKeywords`); no Debug-tier full dump,
  so no log-level plumbing decision gets made on this ticket. Arm t33 pins it.
- 2026-12-17 human (Q6): **no seeding code.** Confirms the plan: the built
  capture → auto-promote lane (2 sightings / 24 h / 20 per day) and the existing
  `promote --file|--dir` CLI are the seeding surface; the first seed is owner legs.
- 2026-12-17 human (Q7): **close the chart `PIN-ME` this run** at the currently
  published calendar tag, overriding the plan's "bump after the merge" guess.
  C01's task: `tag: main` → `26.12.1` (the **registry** form; the ledger line
  `containers/audio-ad-detection/2026.12.1` is the same stamp with the `20` prefix
  and is NOT pullable) and `pullPolicy: Always` dropped, arm t35.
  **Known-broken-image caveat, on the record:** that tag was minted at `8eaa4292a`,
  which predates this run's fix, and the pod today rides the rolling `:main` — so
  from the merge until the pin is bumped to the tag this run's own fan mints, the
  deployment is pinned to a build whose snapclient exits immediately. C03 carries
  the bump as a named owner leg and C01's live acceptance is read against the
  bumped tag. Nobody re-derives or silently "fixes" the pin.
- 2026-12-17 human (Q8): **no probe change now.** Confirms the plan; the 120 s
  liveness budget stays as sized, and any retune is a follow-up decided on C03's
  restart-counter read-back rather than guessed.
- 2026-12-17 plan (derived from Q3, mechanics the round did not decide): **the
  credential trio lands whole or not at all**, after the owner mints the Bitwarden
  login item. A `services` sentinel without its `custom-values` UUID breaks the
  repo's 1:1 law (`tests/argocd-fanout/disposal.sh` d5, green at 7 ok today), and
  an `envFrom` on a secret the ExternalSecret cannot create leaves the pod in
  `CreateContainerConfigError`. Rejected: landing the sentinel first and the UUID
  later. Also recorded from this round's probe: the readonly Kubernetes tier
  **cannot** read Secrets (`secrets … is forbidden` for `kubernetes-mcp-readonly`),
  so the add-on broker's address is owner-supplied or a zigbee2mqtt startup-log
  read, never a `resources_get` on the secret.
- 2026-12-17 plan (derived from Q3, test sequencing): **the verdict-(a) relic
  assertion is deleted here and its replacement is authored in C03's t34**, not
  flipped inside t29. t29 currently fails on the *presence* of an
  `audio-ad-detection` custom-values entry (it encoded "verdict (a) renders no
  entry"); flipping it to a presence assertion in wave 1 would keep every suite red
  until wave 3 and destroy the per-chunk green gate. Deleting the relic in the test
  session's t29 edit and putting the presence law in t34 (red-for-absence until
  C03) keeps each chunk's suite green and gives each arm one owning chunk.
- 2026-12-17 plan (derived from Q1, declined sub-option): **no `default_source`**
  in the 0.35 config. It sets the stream for every newly created group — i.e. for
  any speaker that joins later — while the worker's startup `Group.SetStream` is
  scoped to the detector's own group and works on both versions. The roll therefore
  touches the Dockerfile only; `services/home/prod/values.yaml`'s `snapserver-conf`
  block stays byte-identical.
- 2026-12-17 plan (rework delta, supersedes the pre-round **t-suite shape** and
  **chunk boundaries** entries above — both stay as the record of what was drafted
  before the round): the t-map is now **t32** (argv allow-list) + **t33** (stderr
  keyword) + **t35** (image pinned: calendar `N.N.N` tag, no `pullPolicy: Always`,
  no `PIN-ME`) owned by C01, the **t29** re-pin unconditional on the value with its
  verdict-(a) custom-values *absence* relic deleted, and **t34** (the verdict-(c)
  credential trio + the sentinel↔UUID pair) owned by C03; t23/t25 change in message
  text only. C03 is **M**, not the S runbook chunk drafted pre-round, because Q3
  put the credential wiring in it; C02 is unconditional. The C01/C02/C03 boundary
  and the wave order (1/2/3) are otherwise unchanged.

## Deferred
- ~~Owner round: Q1–Q8~~ **consumed 2026-12-17** — see the entries above; nothing
  in the plan waits on owner input any more.
- Follow-up card: HA automations (mute/duck) + dashboard cards (prior deferred
  ask #1, still open; this run creates no cards — Follow-up cards stage unchecked).
- Owner legs (post-round set): mint the Bitwarden login item for the add-on
  broker's MQTT account and supply its UUID + the broker host:port (C03's
  credential leg is mint-gated); merge + fan; **the pin bump from `26.12.1` to the
  tag that fan mints** (Q7's follow-through — until it lands the deployment is
  pinned to the pre-fix build); clear the orphaned retained discovery/`online`
  payloads left on `home-mosquitto`; L5–L7 live legs (PVC + CLI + restart
  watchdog); the snapserver-roll old-client watch window.
- snapcast v0.36.0 release → revisit the #1563 watchdog posture and bump
  `ARG SNAPCAST_VERSION` (PR #1571 is merged but unreleased as of 2026-12-17).
- Carried minors from the prior close, unchanged here: `ExecuteAsync` line-count
  hygiene, `aad_snapclient_respawns_total` flap counter, escalation counter's
  natural-exit blindness (ruled by-design).
