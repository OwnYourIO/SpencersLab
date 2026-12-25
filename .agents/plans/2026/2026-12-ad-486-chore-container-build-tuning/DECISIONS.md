# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|coord|human), decision, alternatives rejected, why.

## Conventions

- Every file location and line number in the plan comes from
  `EXPLORE.md` (scout grounding, read-only) and was re-verified
  against the checkout at plan time (2026-12-23). Where the scout
  cited a value, the plan cites the scout's line, not a fresh read.
- `agent-test` writes every chunk's test amendments in the single
  pre-dev session (blank Lifecycle default loop); dev never edits
  tests, so the suites' pins move once, before any source edit.

## Decisions

- 2026-12-23 plan: D1 — The four owner scope items land as three
  chunks, not four. C01 (timeout pair), C02 (registry cache backend),
  C03 (store/GC/dind). Alternatives rejected: one mega-chunk (the
  buildx change would be unreviewable inside a storage change), and
  four chunks with the timeout split from its runner cap (the two
  caps are one invariant — `secret-runner.yaml:92-101` — and must
  never land apart). Why: C01/C03 are independent and wave-1; C02
  sequences after C01 only because both edit
  `.forgejo/workflows/build-containers.yaml` and
  `tests/services/forgejo-build-containers.sh`.
- 2026-12-23 plan: D2 — The run's slug is
  `ad-486-chore-container-build-tuning` on every surface (folder,
  branch, worktree, session). The spawn metadata carried
  `ad-486-chore-container-build-speed`; the launch brief carried no
  slug. Alternatives rejected: honouring the spawn-metadata slug
  (it would name surfaces the brief never ratified), or asking live
  (no-questions rule; the slug is auto-accepted from card content).
  Why: one consistent slug; resume parses the `Sessions` stack.
- 2026-12-23 plan: D3 — `builder.gc` target is `20GB` against the
  new 30 GiB `docker-data` volume (Q3). Alternatives rejected:
  `10GB` (unchanged — still a third of the volume, and the audit's
  ~90%-of-store finding was about the 10 GiB volume, not the cap
  ratio), `25GB` (leaves only ~5 GiB for images on the same store).
  Why: a bounded fraction (~two-thirds) with real image headroom;
  single-line reversible, dockerd-restart-gated either way.
- 2026-12-23 plan: D4 — Docuum is deleted, not re-tuned. Owner:
  "I don't think docuum is working" — its 20 GiB threshold can never
  fire on a 10 GiB volume, and the 30 GiB store + `builder.gc` cap
  replaces its hygiene role. Alternatives rejected: raising the
  threshold to a reachable value (keeps a second evictor racing
  BuildKit GC), deleting only the threshold (leaves the sidecar
  running for nothing). Why: the mechanism was unreachable by
  construction; the removal sanction in g7 (C03) makes the fence
  enforce the deletion instead of the addition.
- 2026-12-23 plan: D5 — The cache backend is `docker buildx build`
  on the **docker driver** (Q5). Plain `docker build` cannot express
  `--cache-to` (no such flag exists on the classic client), so the
  inline-only shape was a hard ceiling, not a preference.
  Alternatives rejected: plain `docker build` + `--cache-from
  type=registry` only (imports but never exports — the cache never
  populates), docker-container driver + `--push` (rewrites the
  fleet push and mint steps for no gain). Why: the docker driver
  loads into the dind store, so push + mint stay byte-unchanged;
  buildx is present in job containers via the act-base inheritance
  (`containers/forgejo-runner/Dockerfile:10-11`).
- 2026-12-23 plan: D6 — The `:cache` ref is a single image on the
  instance registry, derived from the existing `probe_base` jq
  selection (Q6). Alternatives rejected: one cache ref per fleet
  destination (WAN pulls of the cache image, new derivation
  surface), a ghcr cache ref (the WAN uplink is the slow leg the
  whole lane was re-pointed off). Why: LAN pull, no new credential
  or host literal; per-destination refs remain a reversible add.
- 2026-12-23 plan: D7 — `--cache-to` is unconditional; only the
  `--cache-from` legs are probe-gated, and the `:cache` pull is
  tolerated-failure before the build (Q7, moby#39003).
  Alternatives rejected: gating `--cache-to` on the same probes
  (a first fan would create no cache and the second fan would read
  nothing), letting a failed `docker pull` fail the step (a first
  fan must degrade, not die). Why: the first fan creates the cache
  the second fan hits, and the probe decides imports, never
  exports.
- 2026-12-23 plan: D8 — Dind memory stays 4Gi and the runner
  container's limits stay `cpu: 2` / `memory: 4Gi` (owner scope:
  "memory stays 4Gi unless evidence says otherwise"; no evidence
  exists — the scout found no test or doc pinning dind memory as a
  constraint). Alternatives rejected: raising both limits together
  (the runner container is not the throttle; the dind sidecar is),
  raising dind requests too (requests are scheduling, limits are
  the cap being raised). Why: the throttle is the dind CPU limit
  alone; changing the runner container would oversubscribe the pod
  for no measured gain.
- 2026-12-23 plan: D9 — `build-pr` is untouched in every respect:
  `timeout-minutes: 30` frozen, no cache flags, plain `docker build`
  (owner freeze, repeated in the workflow header at lines
  142–143). Alternatives rejected: giving the PR lane the same
  cache backend (owner-frozen lane; the four ~30m19s PR failures
  were accepted as the freeze's cost). Why: the card's scope is
  release-only; the frozen lane's pins (t19/t25) assert exactly
  this.
- 2026-12-23 plan: D10 — The Harbor-vs-Forgejo-registry research is
  a separate track and blocks nothing here. The plan assumes the
  Forgejo instance registry as the cache home (today's fleet) and
  records no dependency on the research outcome. Alternatives
  rejected: gating C02 on the research (the card says findings land
  as a card comment and the scope work must not wait). Why: the
  cache ref derivation is registry-agnostic beyond `probe_base`;
  if Harbor wins, the ref moves without a shape change.

- 2026-12-23 coord: D11 — No research round commissioned by this run:
  the card's side investigation (Harbor vs Forgejo registry) already
  ran on a separate track and its findings landed as a card comment
  (STAY FORGE-ONLY + four config moves), which D10 already assumed.
  The comment carries a RISK FLAG that rides every C02 hand-off:
  Forgejo issue #13359 — buildx `--cache-to type=registry` pushes
  reported failing even with `image-manifest=true`, resolution
  UNVERIFIED. The coord's cache-push verification is the go/no-go
  test; if it reproduces, pin Forgejo/BuildKit versions and check
  that issue before designing around `:buildcache`. Alternatives
  rejected: commissioning a duplicate research round (the card says
  do not block; findings are already in hand).
- 2026-12-23 coord: D12 — Plan approved without an approval pause:
  board run, `Planning` not in the checked Human in the Loop set
  (all checklists blank), so the pause does not fire. The batched
  question round (Q1–Q9) rides the card comment (Interactive Async,
  no PR mid-plan — the question-channel table's cell) and the run
  continues on the recorded best guesses; any card answer can still
  redirect before merge.

- 2026-12-23 coord: D13 — Deployment stage on this commit-only run reports "ready — commits local" and stops: the chart/workflow changes reach a cluster only after an owner merge + ArgoCD sync, so there is no deployment to verify and no broken-initial-deployment for the step-8b fixer (which also stays definition-only until first fire). Owner legs recorded, not claimed: PVC expansion to 30Gi + dind pod restart for builder.gc 20GB after merge, and the first live build-release fan as the #13359 cache go/no-go. Alternatives rejected: launching agent-deploy against an unmerged tree (nothing deployed to fix), pushing for PR CI (no -pr instruction on the launch).

- 2026-12-24 coord: D14 — Merge of origin/main (AD-485 #595, overlapping scope) INTO the ticket branch, owner-ruled item by item 2026-12-25: (1) build-pr timeout keeps MAIN's 60 (AD-485 superseded the PR-lane freeze — this amends the card's "build-pr stays 30" scope line by owner ruling); (2) cache shape keeps the BRANCH's two-tier (:cache + tolerated pull + inline :main secondary); (3) storage keeps the BRANCH's 30Gi/20GB; (4) docuum stays REMOVED (branch). AD-485's non-conflicting extras (pipecat CPU-wheel, PROBE.md, prose fixes, probe/pipecat suites) ride in un-reverted. Alternatives rejected: keeping main's numbers wholesale (would discard the owner's AD-486 rulings and the two-tier cache), rebase+force-push of the branch (rewrites published history — merge direction only).

## Deferred

- Per-destination cache refs (Q6 alternative) — only if a WAN
  destination ever needs a warm cache of its own.
- PVC expansion verification and the `builder.gc` dockerd restart
  after merge — owner legs (plan "Owner legs"), not code.
- Any `build-pr` cache or timeout work — owner-frozen lane; a
  separate ruling would be needed.
- 2026-12-25 dev (post-merge debug follow-up, owner-requested): the
  post-merge release-lane failure (run 3598, all five release cells
  red) is fixed on the ticket branch with a sanctioned deviation from
  the test-read-only chunk law — no live test session exists to route
  a repair through, and the suites needed NO amendment (nothing pins
  the removed builder-management line; t1/t6/t8/t19/t22/t29/t31 all
  green after the edit). Root causes, both from the job log: (1) the
  `docker buildx create --use --driver docker --name release-cache ||
  docker buildx use release-cache` line AD-486 C02 added — the docker
  driver refuses additional named instances, the fallback then dies on
  the never-created instance, killing the step under set -e; dropped
  entirely (a bare `docker buildx build` rides the default docker
  driver builder, whose registry --cache-to export is proven working
  on this dind by the green upstream run 3575). (2) the
  `PUSH_CONTAINER_FREE_FILE: parameter null or not set` line is
  pre-existing NOISE, not the killer: the build step's env block never
  declared the variable (only the belt step does), and a failed ${VAR:?}
  inside a command substitution does not trip set -e — the same line
  printed on the green run 3575 too; the union-max loop silently read
  nothing. Declared in the build-step env so the free-N union actually
  runs. Alternatives rejected: a named non-docker builder (would need
  --load plumbing and a builder instance per pod), keeping the line
  with a guard (a docker-driver named instance is unexpressible at any
  buildx version).
