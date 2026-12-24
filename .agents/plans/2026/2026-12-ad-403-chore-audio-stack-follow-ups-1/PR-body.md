First PR of the AD-403 run 2 (`agent-test` lane, AD-296 C10/Q10): the
validation arms for every chunk (C01 image baseline, C02 pod shape),
written from each chunk's `## Tests` list BEFORE any dev lands. The
implementation does not exist yet — these are the checks dev must later
satisfy and review runs.

## What this PR carries

- `charts/snapcast/tests/test_ad403_sidecar.py` — 9 arms total:
  - Preserved run-1 arms, unchanged: sidecar drop-ALL + shared `/tmp`;
    sidecar image resolved, not a placeholder; dev trio entry without
    sentinels.
  - Rewritten arm: `test_snapserver_pipe_source_unchanged_and_exactly_one_dbus_avahi_starter`
    — the run-1 ban on any `avahi` mention becomes exactly-one-starter:
    the `snapfifo` pipe source survives, no `[server]` announce-off key,
    exactly one dbus/Avahi starter in the render and in `values.yaml`,
    `mdns-repeater` still banned in the render, `values.yaml`, and
    `services/dev/prod/values.yaml`.
  - C01: `test_main_image_is_fleet_registry_calendar_pin` — main renders
    as `git.spencerslab.com/curatedforest/snapcast:<26.mm.N>` with
    `IfNotPresent`; no `ghcr.io/ownyourio/snapcast` anywhere.
  - C02: `test_sidecar_shares_run_emptyDir_as_root_consumer` (shared
    `/run` emptyDir, root + `runAsNonRoot: false`, drop ALL retained,
    `ENABLE_AVAHI=0`, no `readOnlyRootFilesystem`);
    `test_exactly_one_dbus_avahi_initcontainer_starter` (one
    `dbus-avahi` initContainer, `restartPolicy: Always`,
    shairport-sync `5.8.2`, both daemons in its command, one shared
    `/run` volume across main/sidecar/starter);
    `test_hostnetwork_and_clusterip_services_pod_context_unchanged`
    (`hostNetwork: true`, all three Services `ClusterIP`, pod-level
    uid/group/`fsGroup` 1000 unchanged, no `hostPort`);
    `test_enable_avahi_zero_is_paired_with_the_starter` (Q5 pairing
    invariant: `ENABLE_AVAHI=0` only ever with the starter).

## Red posture (expected-red before any dev)

Local read-back on this head: `python3 -m pytest charts/snapcast/tests/ -q`
=> **6 failed, 3 passed**. Every failure is expected-red — it asserts
behaviour C01/C02 have not landed yet (fleet pin, `/run` mount, starter,
`hostNetwork`, `ENABLE_AVAHI=0`), failing on the first assertion for
that missing shape, never on a helper error. The 3 passes are the
preserved run-1 arms. No missing-red: every acceptance criterion in
C01/C02 has a failing arm today. `helm lint charts/snapcast` passes;
`helm template snapcast charts/snapcast` renders. Ledger read:
`bash scripts/forgejo-tag-state.sh latest containers/snapcast` =>
`tag=containers/snapcast/2026.12.2`, `sha=108ca1f957728555d409f5253cd03962f8709fc2`.
`npx aislop ci --changes` => 0 errors, 0 warnings, score 100.

## Open questions
- [ ] None open — Q1–Q7 folded in the batched round (2026-12-23) — why: every direction question the plan left open was ruled before test writing; the taken answers are recorded in `QUESTIONS.md` and the plan's Folded rulings.
  - [x] Q1 shared-/run single starter, Q2 gate on 0.35.0, Q3 root accepted, Q4 shairport-sync 5.8.2 starter, Q5 `ENABLE_AVAHI=0` paired, Q6 home out of scope, Q7 `hostNetwork` now

## Friction
- [ ] Deployed `dev-boards` `get_card_details` returned no `comments` block (pre-cf-169 build) — resolution used: `CARD.yaml` written from the available read with the degrade noted; defect evidence grounded from `EXPLORE.md` + run 1's frozen `DECISIONS.md`/`chunks/C03.md`.

Card: [AD-403 — Audio stack follow-ups](https://boards.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/8dxxQbZmKNYZx89Fr) · Coord session: [ses_d69914eafffen9LrJWq7S5UyRg](https://openchamber--main--spencerslab-claud--thehackmeister-coder.spencerslab.com/?session=ses_d69914eafffen9LrJWq7S5UyRg)

wekan-card: AD-403 ad-403-chore-audio-stack-follow-ups-1 · card=8dxxQbZmKNYZx89Fr · https://boards.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/8dxxQbZmKNYZx89Fr