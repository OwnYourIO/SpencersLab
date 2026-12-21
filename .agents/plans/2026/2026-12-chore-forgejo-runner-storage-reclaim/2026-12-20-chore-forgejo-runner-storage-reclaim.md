# PLAN: forgejo-runner storage reclaim — replicas 10→6 + builder.gc cap
feature: 2026/2026-12-chore-forgejo-runner-storage-reclaim
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Shrink both forgejo-runner slices (gpu + dev) from replicas 10 to 6 and render a
Docker `builder.gc` cap (10GB) into the dind daemon.json through the existing
dind-config ConfigMap, reclaiming ~1.4 TiB of ungated docker-data. Owner
rulings 2026-12-20/21: replicas 6 amends D57; the builder.gc block amends the
C22 daemon.json-MINIMAL ruling (owner-approved).

## Out of scope
- The owner's by-hand legs, named below under "Owner legs" — PVC -11/-12
  deletion, per-ordinal dockerd restart, ArgoCD merge/sync.
- The pre-existing dev-suite red at `tests/services/dev-forgejo-runner.sh:369-370`
  (dind image pin `29.9.3` vs chart's `29.10.2`, renovate commit `057e886fe`) —
  folded into C01 as the one-line re-pin that un-blocks the suite gate
  (Q3 answered 2026-12-20); no other renovate follow-up work.
- Job-count autoscaling (Inbox card iaJq5bgWHHDHotcBY owns that dimension),
  runner capacity (stays 1 per pod), chart default replicas (stays 1), the
  `whenScaled: Delete` policy (already correct), host-backend releases.

## Verified facts (scout-grounded; EXPLORE.md §ad-402 scout is the evidence)
- gpu slice `services/gpu/prod/values.yaml:1384-1393` (`replicas: 10` at :1393,
  D57 comment :1387-1389); dev slice `services/dev/prod/values.yaml:190-197`
  (`replicas: 10` at :197 — the card's :190-196 range is one line short, the
  replicas line is :197 — D57 comment :191-193).
- dind-config render: `charts/forgejo-runner/templates/configmap-dind-config.yaml`
  (self-gate `runner.backend == "docker"`, daemon.json line :19); fed by
  `runner.dind.debug` only (`charts/forgejo-runner/values.yaml:142-143`); no
  builder/gc key exists today. `--mtu=1450` (:266-267) is the only dind arg
  that could collide — `builder.gc` is not in that class.
- Red pins (confirmed by planner run of both suites + file reads): gpu g2
  (:290-291, :305), gpu g7 REPS4 (:802-804, consumed by the dev-diff walk
  :875-888 and the gpu leg :1239-1259), gpu g7 DEBUG_VALUES (:995-999) +
  DEBUG_CM (:1003-1007), **gpu g8 (:1289-1309) — planner-found, not on the
  card list nor EXPLORE §3, folded per DECISIONS D3**, dev t2 (:549-560),
  dev t18 (:2036-2062), dev t22 (:2229-2239, scout-found, DECISIONS D2).
  Unaffected: dev t20 + gpu g10 (chart default 1), dev t19 (capacity 1),
  dev t16 (host self-gate).
- Baseline suite state (planner ran both, 2026-12-20): gpu PASS (22 ok);
  dev FAIL at t2 dind-image pin only (pre-existing, `057e886fe`).

## Commands
- test: `bash tests/services/gpu-forgejo-runner.sh` (repo root; the script
  self-exports `PATH=$HOME/.local/bin:$PATH` and builds chart deps internally —
  no manual helm setup needed)
- test: `bash tests/services/dev-forgejo-runner.sh` (same shape; must be
  fully green after C01, including the repaired dind-image pin)
- lint: covered by dev t1 (`helm lint` on a deps-built chart copy); there is
  no vendored `charts/forgejo-runner/charts/` dir, so a bare standalone
  `helm lint` needs `helm dependency update` first — the suites are the
  sanctioned gate.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | replicas 10→6 + builder.gc render + test-pin amendments | M | 1 | [] | — |

Single chunk on purpose: the pins enforce the old values, so test amendments
and the repo edit cannot land in separate commits without an intermediate
red tree; one subsystem, one reviewable diff. agent-test amends the pins
FIRST (red-first), agent-dev lands the repo edit, review re-runs both suites.

## Wave order
1. C01

## Owner legs (named here, NOT chunks — run by the owner after the repo leg merges)
1. ArgoCD merge/sync of the ticket PR — human-owned (never agent-executed).
2. On sync: ordinals 6-9 pods terminate and their `data`+`docker-data` PVC
   pairs auto-delete (`whenScaled: Delete`, chart values :216-217).
3. Owner deletes the pre-policy orphan pairs
   `gpu-forgejo-runner-gpu-11` / `-12` (data + docker-data) by hand —
   probe-and-delete runbook: note §4.
4. builder.gc is NOT in Docker's SIGHUP-reload subset: application needs a
   dockerd restart — owner runs `kubectl delete pod` per surviving ordinal
   (gpu 0-5 and dev 0-5). Until then the ConfigMap carries the block but
   running daemons ignore it.
Expected steady state: ~30 GiB/replica × 6 ≈ 180 GiB ceiling per slice's
docker-data pool.

## Risks / assumptions
- The replicas shrink is safe on the registration side (pods share one
  (uuid, token); capacity 1/pod unchanged) — D57's law, only the count moves.
- Comment re-dates must stay inside the classes g7 sanctions (dated comments
  in services/dev; exact lines in exact files for the C22 byte sets) — the
  test amendments re-pin the byte sets in the same chunk, so no stray fence.
- No docker daemon in agent sessions; nothing here needs one (no container
  chunk).

## Open questions — ANSWERED (batched round 2026-12-20, all four confirmed at the recorded best guess; DECISIONS D6)
- **Q1 (planner). Values-key shape for the gc cap?** — ANSWERED: single key
  `runner.dind.builder_gc_keep_storage: 10GB`; `enabled: true` FIXED in the
  template, no toggle key.
- **Q2 (planner). Does builder.gc render on BOTH releases?** — ANSWERED:
  yes, chart-level under the existing backend-docker self-gate; gpu and dev
  both carry it, no per-slice gate.
- **Q3 (planner). Fold the pre-existing dev t2 dind-image re-pin
  (29.9.3→29.10.2, `057e886fe`) into C01?** — ANSWERED: yes; the re-pin is
  C01 task T1's last bullet, and the dev suite ends fully green.
- **Q4 (planner). gpu g8 (:1289-1309) folds into scope?** — ANSWERED: yes,
  mechanical re-pin, same fold shape as D2.