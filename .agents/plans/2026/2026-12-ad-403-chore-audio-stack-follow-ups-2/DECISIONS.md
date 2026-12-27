# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|coord|human), decision, alternatives rejected, why.

## Conventions
- Files are the bus: every hand-back ends in a RESULT block; coord writes it into STATE.json before anything else.
- The defect record for this run is `EXPLORE.md` (scout-grounded 2026-12-26, agent-deploy collection); runs 1 and 2 (`2026-12-ad-403-chore-audio-stack-follow-ups/`, `…-1/`) are frozen history and are never edited.

## Decisions
- 2026-12-26 plan: NOT LARGE — the plan touches 1 chart (`charts/snapcast`) and 1 test file, one service (the dev snapcast pod). Count: 1 (< 4 containers/charts/services ⇒ the `Planning` Human-in-the-Loop stop does not fire). `Deployment` is the only stop (blank default). Recorded per the Blank-defaults duty.
- 2026-12-26 plan: Lifecycle is the nine-stage default loop (all five standard checklists blank: Kickoff, Exploration — done, Agent Decides Research, Planning, Test Writing, Chunk Development, Chunk Review, Final Review, Deployment). Lane is `-pr`: `agent-test` opens the run's FIRST PR after planning.
- 2026-12-26 plan: type is `debug` (post-merge defect on run 2's starter); the minted surfaces keep the `chore` slug (`ad-403-chore-audio-stack-follow-ups-2`, run `-2` of AD-403 — the card's `Sessions` stack's newest line names the completed run 2). Models inherit (blank Model(s), `Provider: Local` assumed); `Interactive` unset → `Async`; `Parallel Sessions` unset → effective 4.
- 2026-12-26 plan: ONE chunk, not two. The caps fix and the stale-state cleanup are inseparable — caps without cleanup still hit the fatal stale-pid refusal; cleanup without caps still fails avahi's chown/stat check and both privilege drops — and both live in the one `dbus-avahi` block of `charts/snapcast/values.yaml`. A split would mint a half-fix that cannot merge shippably. The scout's one-chunk recommendation is upheld.
- 2026-12-26 plan: starter fix shape per EXPLORE.md §4 — `capabilities.add: [CHOWN, SETUID, SETGID]` under `drop: [ALL]`, and the ordered idempotent command (`rm -f` all four pid/socket files → `mkdir -p` both dirs → `dbus-uuidgen --ensure` → `dbus-daemon --system` → `exec avahi-daemon --no-chroot`). Rejected: `set -e`/`&&` (dbus's parent exit code does not report the child's drop result, so it would not catch the failure that matters); chowning `/run/dbus` to `messagebus` (dbus binds the socket as root before dropping — unneeded); dropping the starter's `mkdir -p` (pre-creating the dir is not the bug; root ownership was).
- 2026-12-26 plan: run-2 shape preserved verbatim — single starter, shared `/run` emptyDir, sidecar `ENABLE_AVAHI=0` pairing (sidecar gains no caps), `hostNetwork`, three `ClusterIP` Services, fleet pin `26.12.2`. No `Chart.yaml` bump, no `services/**`, no `containers/**`, no home change, no second daemon, no probes, no pod-context change.
- 2026-12-26 plan: existing starter test arm passes unchanged under the fix; three new arms (exact cap set, ordered idempotent command, sidecar-no-`add` negative) strengthen it. Arms 1–2 are expected-red at test-write; arm 3 is green-at-test-write by design (preservation). No existing arm is weakened.

## Rulings folded (2026-12-26 batched question round)
- 2026-12-26 human (Q1): Rely on avahi only — DROP the starter's pre-chown of `/run/avahi-daemon`; avahi's own `make_runtime_dir` chown does it, once `CHOWN` is added. The starter command keeps the stale-pid/socket cleanup and the capability set. Rejected: the draft's belt-and-braces pre-chown (keep both).
- 2026-12-26 human (Q2): Exact three capabilities — `capabilities.add` exactly `{CHOWN, SETUID, SETGID}` under `drop: [ALL]`; no `DAC_OVERRIDE`/`FOWNER`. The test arm asserts the exact set. Confirms the draft's guess.
- 2026-12-26 human (Q3): Pod context untouched — `fsGroup: 1000` / `OnRootMismatch` stays. Confirms the draft's guess.
- 2026-12-26 human (Q4): Deployment read-back scope = starter up only (live pid files, no dbus bind error); the snapserver one-shot `_snapcast._tcp` publish check is NOT part of this run's read-back. Recorded as an explicit scope bound, not an oversight. Reverses the draft's guess (include the publish check).
- 2026-12-26 plan (fold): `plan_status: approved`; NOT LARGE (1 chart), Deployment-only stop. Q1/Q4 reversed the draft's guesses; Q2/Q3 confirmed them.

## Deferred
- Live read-back (starter stays up with no 255, live pid files, no dbus bind error) — Deployment stage, scoped to the starter up only (Q4), not a chunk acceptance criterion; pytest cannot prove runtime behaviour.
- Snapserver one-shot `_snapcast._tcp` publish verification — explicitly out of this run's read-back (Q4 scope bound); a separate follow-up if ever wanted.
- Home bump to the fixed chart version — separate review (run-2 Q6 ruling stands).