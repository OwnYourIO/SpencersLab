# PLAN: Container build tuning — 60m release ceiling, registry BuildKit cache, 30 GiB dind store without docuum, 4-vCPU dind
feature: 2026/2026-12-ad-486-chore-container-build-tuning
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Raise the container release lane's ceiling from 45 to 60 minutes and stop the
three self-inflicted slowdowns that made 45 minutes insufficient: the
inline-only cache that cannot carry multi-stage intermediate state, the
10 GiB dind store whose GC cap and docuum threshold fought each other, and
the 2-vCPU dind cap throttling BuildKit's parallel steps. The runner's own
job cap moves level with the workflow cap so the two ceilings stop
disagreeing, and the docuum sidecar — whose 20 GiB threshold could never
fire on a 10 GiB volume — is removed rather than re-tuned.

Grounding: `EXPLORE.md` in this folder (scout-read, read-only; every file
location and line number below comes from it and was re-verified against
the checkout at plan time).

## Out of scope

- **build-pr stays byte-frozen**: `timeout-minutes: 30` and no cache of any
  kind (owner-frozen; four overnight PR-lane runs died at ~30m19s and the
  owner still froze the lane — the ceiling raise is release-only).
- **Empirical pre-checks** (owner: "don't worry about this"): containerd
  image-store verification, MTU check, cgroup `nr_throttled` measurement.
  The plan argues from file evidence only.
- **apt cache mounts / pre-baked base images** (owner out-of-scope).
- **Harbor vs Forgejo-registry research** — a separate track; its findings
  land as a card comment. Nothing in this plan blocks on it, and no chunk
  changes the registry fleet, the push destinations, or the ledger.
- Runner container resource limits, dind memory (stays 4Gi), dind
  requests, the `data` VCT (2Gi), service-slice overrides (neither
  `services/dev` nor `services/gpu` overrides any key this plan touches —
  chart defaults govern both releases), and the builder-bootstrap lane.
- No hand-bumped versions, no new tags, no `kubectl apply` — ArgoCD
  applies the chart; the forge fan applies the workflow.

## Commands

Validation per repo convention. `helm` lives at `~/.local/bin` — prefix
every helm invocation with `export PATH=$HOME/.local/bin:$PATH`. Run the
shell suites per-file (they are independent; test basenames duplicate
across chart suites). `agent-test` writes every chunk's test amendments
in one session before any dev; dev and review re-run these.

- chart: `export PATH=$HOME/.local/bin:$PATH && helm lint charts/forgejo-runner`
- chart render: `export PATH=$HOME/.local/bin:$PATH && helm template charts/forgejo-runner`
- timeout + cache suites: `bash tests/services/forgejo-build-containers.sh`
  (t19 TIME grid at line 4369; t22 cache wiring at lines 3955–3977)
- timeout blast-radius: `bash tests/services/forgejo-main-sync.sh`
  (t25 build-containers row at lines 1640–1641)
- runner chart suites: `bash tests/services/dev-forgejo-runner.sh`
  (t2 VCT pair at line 352; t22 daemon.json at line 2240) and
  `bash tests/services/gpu-forgejo-runner.sh` (g2 VCT at line 295; g7
  `GC_KEY` at line 1011, docuum seventh class at lines 1092–1106,
  timeout swap comment at lines 751–756)
- workflow YAML sanity: `python3 -c "import yaml; yaml.safe_load(open('.forgejo/workflows/build-containers.yaml'))"`
  (t19/t25 parse the file too; this catches a break before the suites run)
- grep fences (this ticket's own):
  `grep -n 'timeout-minutes: 60' .forgejo/workflows/build-containers.yaml`
  (exactly one hit, build-release; `build-pr` still 30),
  `grep -n 'timeout: 60m' charts/forgejo-runner/templates/secret-runner.yaml`,
  `grep -rn 'docuum' charts/forgejo-runner/` (no hits after C03),
  `grep -n 'cache-to' .forgejo/workflows/build-containers.yaml` (build-release
  step only, after C02)
- quality: `npx aislop ci --changes` (CI gate; run before hand-back)

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Release ceiling 45 → 60: workflow `build-release` + runner `timeout`, and the three timeout-grid suites | M | 1 | [] | — |
| C02 | Registry BuildKit cache backend for `build-release`: `docker buildx build` (docker driver) with `--cache-to type=registry,ref=…:cache,mode=max` + `--cache-from` (registry `:cache`, then inline `:main` secondary) | L | 2 | [C01] | Same workflow file and same `forgejo-build-containers.sh` suite as C01 — C01's timeout-grid re-pin settles first so the two edits to one file and one suite land sequentially, not interleaved |
| C03 | dind store 30 GiB + `builder.gc` 20GB, docuum sidecar removed, dind CPU limit 2 → 4 | M | 1 | [] | Independent of C01/C02: chart values + runner suites only. It shares `gpu-forgejo-runner.sh` with C01's g7 leg, but `agent-test` writes both amendments in the single pre-dev test session, so no dev-time overlap |

## Wave order

1. C01, C03 (independent; run in id order)
2. C02 (depends on C01 — same file/suite sequencing, above)

## Risks / assumptions

- **Buildx driver choice is the load-bearing C02 decision.** Plain
  `docker build` cannot express `--cache-to` at all (verified: no
  `cache-to`/`type=registry`/buildx anywhere in the live lane, EXPLORE §1).
  The baked job image inherits docker CLI + buildx from the act base
  (`containers/forgejo-runner/Dockerfile:10-11`, pinned by
  `tests/containers/forgejo-runner.sh` t6), so buildx is present in job
  containers. The plan uses the **docker driver** (`docker buildx create
  --use --driver docker`) so the built image lands in the dind store and
  the existing `scripts/container-push-fleet.sh push` + ledger-mint steps
  stay byte-unchanged — no `--push`/`--load`, no push-step rewrite. If the
  docker driver rejects a registry cache exporter on the dockerd in the
  pod (29.10.2-dind), C02 falls back to the docker-container driver and
  the push step must be reworked in the same chunk (recorded as Q5).
- **PVC expansion is cluster-side, not repo-side.** The repo carries no
  StorageClass definition; `local-path` expansion depends on the class's
  `allowVolumeExpansion` on the live clusters. C03 edits the
  `volumeClaimTemplates` size 10Gi → 30Gi; the deployment leg must verify
  the existing `docker-data` claims expand, and if the class refuses, the
  fallback is recreating the claims (cache loss is acceptable — the
  registry cache from C02 is the warm path now). This is a deployment
  verification, not an empirical pre-check, and it does not block the
  code.
- **Fleet totals.** Six runner pods × 30 GiB `docker-data` = 180 GiB of
  `local-path` claims on the gpu node (28 CPU / 225 GiB per card
  background), versus 60 GiB today. The owner ruled the 30 GiB size; the
  deployment leg owns confirming the pool absorbs it. dind CPU limits
  likewise total 6 × 4 vCPU of limit — limits are ceilings, not
  reservations (requests stay 100m), so scheduling is unaffected.
- **`builder.gc` needs a dockerd restart, not just a ConfigMap edit**
  (template comment, `configmap-dind-config.yaml:10-12`): the cap change
  lands via ArgoCD but only applies when the owner restarts the dind
  pods. Same for the timeout/values changes' pod rollout — deployment
  verification, not a code gate.
- **Registry cache is one ref, on the instance registry.** The `:cache`
  ref derives from the existing `probe_base` jq selection (LAN pull,
  same as `:main`). WAN destinations in the fleet get no cache image;
  builds still read the LAN cache. No new credential, host literal, or
  ledger surface.
- **First-fan behaviour changes deliberately.** Today a probe miss builds
  plain with no cache flags. After C02, a miss on both `:main` and
  `:cache` still adds no `--cache-from`, but `--cache-to` is always
  present, so the first fan creates the `:cache` image the next fan reads.
  The t22 first-fan scenario is re-aimed, not weakened (C02 Tests).
- **Docuum removal is a fresh ruling, and the g7 fence knows it.** The
  seventh class in `gpu-forgejo-runner.sh` is add-side only and reddens
  on any docuum-line removal — C03's test amendment replaces that leg
  with a whole-block-removal sanction (see C03 Tests). Its stale
  `tag: 0.27.4` pin (chart carries 0.27.5) dies with the set; do not
  re-arm it (Q4).

## Owner legs (not agent-executable)

1. After merge + ArgoCD sync: verify the six `docker-data` PVCs expand
   to 30 GiB (recreate claims if `local-path` refuses expansion), then
   restart the dind pods so the new `builder.gc` 20GB cap applies.
2. The separate Harbor-vs-Forgejo-registry research track — findings
   land as a card comment; no action in this run.

## Open questions

One line per entry: every question planning raised and continued past
rather than parked on, with the guess the plan was built on. The
plan-approval round presents this list whole, in one batch; the answers
come back the same way.

- **Q1 (kickoff, Type checklist blank).** What type is this card? —
  recommended/best-guess taken: `chore`, from the title prefix `chore(ci)`
  — impact: slug/type naming only; the slug was auto-accepted from card
  content.
- **Q2 (kickoff, spawn metadata).** Spawn metadata carried slug
  `ad-486-chore-container-build-speed` while the launch brief carried no
  slug — which slug do the surfaces name? — recommended/best-guess taken:
  the content-derived `ad-486-chore-container-build-tuning`, used
  consistently for folder, branch, worktree and session — impact: none
  functionally; resume parses the `Sessions` stack. Recorded in
  `DECISIONS.md` D2.
- **Q3 (C03 design, `builder.gc` target).** What `keep-storage` value
  reconciles with the new 30 GiB `docker-data` volume? — recommended/
  best-guess taken: `20GB` (about two-thirds of the volume, leaving
  ~10 GiB headroom for images on the same store; the old 10GB was 100%
  of the 10 GiB volume and the audit showed the cache at ~90% of the
  store) — impact: one values line + two daemon.json pins; reversible by
  a single edit, and the cap needs a dockerd restart either way.
- **Q4 (C03 tests, scout gotcha).** The gpu g7 `DOCUUM_VALUES` set pins
  `tag: 0.27.4` while the chart carries `0.27.5` — re-arm the set or let
  the removal kill it? — recommended/best-guess taken: the set dies with
  the docuum block; the seventh class becomes a whole-block-removal
  sanction and the stale tag is not re-armed — impact: g7 fence rework
  only; a tag-bump re-arm would be dead code.
- **Q5 (C02 design, cache mechanism).** Plain `docker build` cannot do
  `--cache-to` — switch `build-release` to `docker buildx build` on the
  docker driver, or keep plain `docker build` with only `--cache-from`?
  — recommended/best-guess taken: buildx with `--driver docker` (image
  lands in the dind store, fleet push + mint unchanged); a `--cache-from`-only
  plain build never populates a cache — impact: C02 is L, not S; if the
  docker driver rejects the registry exporter, the fallback
  (docker-container driver + push-step rework) stays inside C02.
- **Q6 (C02 design, cache ref).** Where does the `:cache` image live —
  one ref on the instance registry (LAN), or one per fleet destination?
  — recommended/best-guess taken: one ref, `probe_base/<CELL>:cache`,
  reusing the existing `:main` probe derivation — impact: WAN
  destinations carry no cache image; builds still read the LAN cache.
  Reversible by adding per-destination refs later.
- **Q7 (C02 design, first fan).** Should `--cache-to` run on a first fan
  where neither `:main` nor `:cache` exists? — recommended/best-guess
  taken: yes — always `--cache-to`, gate only the `--cache-from` legs on
  their `docker manifest inspect` probes, and `docker pull` the `:cache`
  ref first (tolerated failure) per moby#39003 — impact: the first fan
  creates the cache the second fan hits; the t22 first-fan scenario is
  re-aimed to assert exactly this.
- **Q8 (C03 deployment, PVC expansion).** Does the live `local-path`
  StorageClass allow in-place expansion of the existing `docker-data`
  claims? — recommended/best-guess taken: edit the VCT size and verify
  at deployment; fall back to recreating the claims if expansion is
  refused — impact: deployment only; cache loss on recreate is
  acceptable because the registry cache (C02) is the warm path.
- **Q9 (C01, runner cap).** Must `runner.timeout` move with the workflow
  cap, or is the workflow number alone enough? — recommended/best-guess
  taken: both move (45m → 60m) — `secret-runner.yaml:92-101` states
  `act_runner` ends jobs at `runner.timeout` whatever the workflow asks,
  and the g7 comment at `gpu-forgejo-runner.sh:751-756` pins the two
  level — impact: C01 touches the template as well as the workflow;
  leaving the runner at 45m would kill jobs the workflow allows to 60m.

## Decisions & alternatives

See `DECISIONS.md` (D1-D10).