# PLAN: AD-403 run 3 — dbus-avahi starter CrashLoopBackOff: stale `/run` state + dropped capabilities

feature: 2026/2026-12-ad-403-chore-audio-stack-follow-ups-2
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Fix the post-merge defect that left the deployed dev snapcast pod's `dbus-avahi` starter initContainer in CrashLoopBackOff (exit 255, 18 restarts): rewrite the starter's command to be idempotent over the shared `/run` emptyDir (stale pid/socket cleanup before starting) and restore exactly the capabilities the two daemons need (`CHOWN`, `SETUID`, `SETGID` under `drop: [ALL]`), so avahi's own `make_runtime_dir` chown succeeds — keeping the run-2 shape otherwise. One chart (`charts/snapcast/values.yaml`) and its one pytest suite (`charts/snapcast/tests/`) carry the whole fix; no `services/`, `containers/`, or home changes.

## Out of scope

- Everything run 2 already ruled and landed, re-verified here only as preservation arms: single starter on the shared `/run` emptyDir, sidecar `ENABLE_AVAHI=0` pairing, `hostNetwork`, the three `ClusterIP` Services, the fleet-registry main pin `26.12.2`, pod-level `runAsUser`/`runAsGroup`/`fsGroup` 1000.
- A second dbus/Avahi/mDNS daemon, an `mdns-repeater`, a `[server]` key in `snapserver.conf` — the card item-2 ruling stands: the OPNsense `os-mdns-repeater` is the one repeater.
- `services/home/` — home stays pinned on published 1.0.14 (run-2 Q6 ruling). No `services/home/` change in this run.
- `Chart.yaml` version bump — CI owns it via the per-object credit law; no hand bump.
- Probes, `readOnlyRootFilesystem`, pod-context changes (`fsGroup`/`OnRootMismatch`), chowning `/run/dbus` to `messagebus` — none is evidence-backed (see Verified facts).
- Runtime proof is the Deployment stage's read-back, scoped to the starter up only (live pid files, no dbus bind error) — snapserver's one-shot Avahi publish check is explicitly NOT part of this run's read-back (Q4 scope bound, not an oversight). pytest cannot prove runtime behaviour either way.

## Verified facts (EXPLORE.md, scout-grounded 2026-12-26)

- Defect, two proven mechanisms plus one latent leg (EXPLORE.md §2–§3, upstream source + registry tar listings, not inference):
  1. **Stale dbus pid file is fatal, unconditionally.** dbus-daemon 1.16.6 `--system` refuses to start if `/run/dbus/dbus.pid` exists, with no liveness check on Linux (`bus/bus.c`; the only reclaim branch is Cygwin-only). The current starter never removes it — the observed first log line verbatim.
  2. **Avahi runtime-dir ownership check under `drop: [ALL]`.** avahi-daemon 0.8 `make_runtime_dir()` mkdirs `/run/avahi-daemon/`, `chown`s it to `avahi:avahi` (return ignored), then verifies `uid==86 && gid==86`. `chown` needs `CAP_CHOWN`, removed by `drop: [ALL]`, so the check fails and avahi exits 255 — the observed second log line and exit code. Pre-`mkdir` by the starter is not the bug (mkdir `EEXIST` is tolerated; root-owned fails identically).
  3. **Latent privilege-drop leg.** Both daemons drop privileges after creating sockets/pid files (`messagebus` 100:101, `avahi` 86:86) via `setresuid`/`setresgid`, needing `CAP_SETUID`/`CAP_SETGID` — also dropped. Fixing only the stale pid files would re-expose this invisibly (child closes stdio on drop).
- The shared `/run` emptyDir (`values.yaml:160-173`) survives container restarts within the pod, so stale pid/socket files outlive the processes that wrote them — the self-perpetuating vector. The sidecar's `run.sh` wait loop tests only pid-file *existence*, so a stale file satisfies it even with avahi dead; the starter must remove stale files before starting.
- Current starter (`values.yaml:63-86`): `sh -c "mkdir -p /run/dbus /run/avahi-daemon; dbus-uuidgen --ensure; dbus-daemon --system; exec avahi-daemon --no-chroot"`, root, `drop: [ALL]`, no `add:`, no stale-state cleanup. The `;` chain means a dbus failure does not stop `exec avahi-daemon` — both log lines in one run prove the sequence. Keep the `;` chain: dbus's parent exit code does not report the child's drop result, so `set -e` would not catch the one failure that matters; the caps fix removes it instead.
- `dbus-uuidgen --ensure` is already present and idempotent (writes `/var/lib/dbus/machine-id` only if missing, container-private); keep it. `/run/dbus` needs only root writability — dbus binds the socket before dropping privileges — so no `messagebus:messagebus` chown of `/run/dbus` is required.
- Fix shape the evidence supports (EXPLORE.md §4, folded Q1/Q2): one file, two changes — starter `capabilities.add: [CHOWN, SETUID, SETGID]` under `drop: [ALL]`, and the idempotent command `rm -f` of all four pid/socket files → `mkdir -p` both dirs → `dbus-uuidgen --ensure` → `dbus-daemon --system` → `exec avahi-daemon --no-chroot`. No starter pre-chown of `/run/avahi-daemon`: avahi's own `make_runtime_dir` chown does it, once `CHOWN` is added. Nothing else: no `DAC_OVERRIDE`/`NET_BIND_SERVICE`/`FOWNER` is needed by any evidenced path.
- Existing tests: `charts/snapcast/tests/test_ad403_sidecar.py`, 9 arms. `test_exactly_one_dbus_avahi_initcontainer_starter` passes unchanged under the fix (drop ALL and both daemons stay) but asserts neither `capabilities.add` nor any part of the command beyond the two daemon substrings — it needs strengthening, never weakening. Baseline in this worktree: `helm template` fails until `helm dependency update charts/snapcast` vendors the gitignored `charts/**/charts` app-template tarball; then 9 arms are the preservation set.
- Card read: one `dev-boards get_card_details` call (board `TNQJ2BrXenZovngTS`, card `8dxxQbZmKNYZx89Fr`, AD-403). All five standard checklists are empty (run 1's post-plan write-back pruned every unchecked item); `Sessions` holds the completed run-1 and run-2 lines (newest names run 2, so this is run `-2`); `PRs` null; all routing dropdowns unset. **Degrade:** the read returned no `comments` block (pre-cf-169 build, same as runs 1–2), so the re-pick defect record is grounded from `EXPLORE.md` plus the frozen run-1/run-2 `DECISIONS.md` and chunks — frozen history, not edited.

## Kickoff consumption (recorded, not re-asked)

- Lane: `-pr` (`agent-test` opens the run's FIRST PR after planning; the deploy watcher claims the VERIFIED depth at step 10).
- Lifecycle: all five standard checklists blank → the **nine-stage default loop**: Kickoff (rename + worktree), Exploration (done — `EXPLORE.md`), Agent Decides Research, Planning, Test Writing, Chunk Development, Chunk Review, Final Review, Deployment. `Pre Plan Research`, `Post Plan Research`, and `Single Session` are out.
- Human in the Loop: blank → default (`Deployment` always). `Planning` fires only on a LARGE plan (four or more containers/charts/services). This plan touches **1 chart** (`charts/snapcast`) and **1 test file**, one service (the dev snapcast pod) — count 1, NOT large, so no Planning stop; the plan-approval gate does not fire for this run. `plan_status` was `draft` until the batched question round folded (see Folded rulings) and is now `approved`.
- Models: inherit (blank Model(s), `Provider: Local` assumed for the unlabeled card); `Interactive` unset → `Async`; `Parallel Sessions` unset → effective 4. Type: `debug` (post-merge defect); the slug keeps the `chore` name from runs 1–2.
- Chunking: **one chunk** (the scout's recommendation, judged and upheld). The caps fix and the stale-state cleanup are inseparable — either alone still CrashLoopBackOffs (caps without cleanup: stale pid refuses dbus; cleanup without caps: avahi chown/drop fails) — and both live in the one `dbus-avahi` block of `values.yaml`, so splitting would mint a chunk that cannot merge shippably. The test arms for both ride the same chunk.
- `plan_status` was `draft` pending this batched round; the fold below sets it to `approved`. Not LARGE (1 chart), so no Planning stop fired.

## Folded rulings (batched question round, 2026-12-26)

- **Q1 — Rely on avahi only.** DROP the starter's pre-chown of `/run/avahi-daemon`; avahi's own `make_runtime_dir` chown does it, once `CHOWN` is added. The starter command keeps the stale-pid/socket cleanup and the capability set. The plan's belt-and-braces guess (keep both) is superseded.
- **Q2 — Exact three capabilities.** `capabilities.add` is exactly `{CHOWN, SETUID, SETGID}` under `drop: [ALL]`; no `DAC_OVERRIDE`/`FOWNER`. The test arm asserts the exact set.
- **Q3 — Pod context untouched.** `fsGroup: 1000` / `OnRootMismatch` stays as-is.
- **Q4 — Deployment read-back scope bound.** The read-back covers the starter up only (live pid files, no dbus bind error). The snapserver one-shot `_snapcast._tcp` publish check is NOT part of this run's read-back — an explicit scope bound, not an oversight.

## Commands

- vendor: `export PATH=$HOME/.local/bin:$PATH; helm dependency update charts/snapcast` (generates the gitignored `charts/snapcast/charts/` app-template tarball; required before `helm template`/pytest — without it pytest fails 8/1 on the missing dependency, not on chart content)
- test: `export PATH=$HOME/.local/bin:$PATH; python3 -m pytest charts/snapcast/tests/ -q` (per-directory; helm-guarded, skips without helm on PATH)
- lint: `export PATH=$HOME/.local/bin:$PATH; helm lint charts/snapcast`
- template: `export PATH=$HOME/.local/bin:$PATH; helm template snapcast charts/snapcast` (inspect: exactly one Deployment, the `dbus-avahi` initContainer's command + capabilities, `hostNetwork: true`, three `ClusterIP` Services, fleet pin `26.12.2`, no `OVERRIDE_*`)
- daemon-grep: `grep -rnE 'dbus-daemon|avahi-daemon|mdns-repeater' charts/snapcast/values.yaml services/dev/prod/values.yaml` and the rendered template output — exactly one starter (`dbus-avahi`); `mdns-repeater` never
- aislop: `npx aislop ci --changes` (every touched file must clear the score floor, no error-severity findings)
- No docker daemon exists in agent sessions: runtime proof (starter stays up with no 255, live pid files, no dbus bind error) is the Deployment stage's read-back, scoped to the starter up only (Q4), not a chunk command.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|-------------------|
| C01 | Idempotent dbus-avahi starter: stale-state cleanup + exact capability set | M | 1 | [] | Single chunk: caps and cleanup are inseparable and land in one `dbus-avahi` block; a split would produce a non-shippable half-fix |

## Wave order

1. C01

## Risks / assumptions

- The caps set is exactly `{CHOWN, SETUID, SETGID}` — cap creep is the failure mode; the new test arm asserts the exact set, not a superset. Prior art (`charts/prowlarr`, `charts/slskd`) adds `FOWNER`/`DAC_OVERRIDE` for different workloads; no evidenced path here needs them (Open questions Q2).
- Avahi's own `make_runtime_dir` chown is the sole ownership mechanism (Q1 folded): it succeeds once `CHOWN` is added, so the starter carries no pre-chown. The caps set is exactly `{CHOWN, SETUID, SETGID}` (Q2 folded) — the new test arm asserts the exact set, not a superset.
- `fsGroup: 1000` / `OnRootMismatch` on the pod is untouched (Q3 folded) — nothing in the observed log implicates it and the starter runs as root.
- Deployment read-back scope bound (Q4 folded): starter up only — live pid files, no dbus bind error. Snapserver 0.35.0's one-shot `publish()` behaviour was not re-verified this run and the publish check is explicitly out of this run's read-back.
- `helm` lives at `~/.local/bin` — export `PATH=$HOME/.local/bin:$PATH` before lint/template/pytest, or pytest silently mass-skips its helm-guarded tests.

## Open questions

None — Q1–Q4 were folded in the batched question round (2026-12-26); the answers are recorded in `QUESTIONS.md`, `DECISIONS.md`, and the Folded rulings section above. Note Q1 and Q4 reversed the draft's best guesses (pre-chown dropped; publish check excluded from read-back); Q2 and Q3 confirmed them.