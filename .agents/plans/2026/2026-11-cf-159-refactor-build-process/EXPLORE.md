# EXPLORE — forgejo-runner release wiring & advertised labels (targeted scout, cf-159)

Written by `agent-explore` 2026-12-01 in the cf-159 worktree
(`.agents/worktrees` path: worktree e32e19, branch `cf-159-refactor-build-process`).
Scope: the coordinator's question "which Forgejo Actions runner RELEASES are wired and
what labels do they advertise". The pre-existing `EXPLORE.md` in the MAIN checkout's
copy of this folder (2026-11-27, build-process scout) is untouched; this file is a
separate, narrower scout record. All paths relative to the worktree root unless
marked. No speculation; unknowns marked UNKNOWN.

## 1. Wired application entries under `services/**` (merged tree)

`grep -rn forgejo-runner services/` returns exactly two releases. The infra cluster
(that hosts the Forgejo instance itself — `services/infra/prod/values.yaml:27`
`forgejo:`, ingress aliases `git:`/`forgejo:` → `infra-forgejo-http`, lines 94–99)
has **no** runner entry at all (`grep runner services/infra` → no matches); the chart
header confirms "the infra alias is un-wired pending the 2026-10-25 relocation"
(`charts/forgejo-runner/values.yaml:3-6`).

### 1a. `forgejo-runner-dev` — dev instance (git.scifi.farm)
- App alias: `services/dev/prod/values.yaml:116-119` (`chart: forgejo-runner`,
  namespace default, ServerSideApply "false").
- Slice: `services/dev/prod/values.yaml:178-209`:
  - `replicas: 10` (`:181-184`, owner ruling cf-55 D57).
  - `runner.url: http://dev-forgejo-http:3000` (`:187`) — in-cluster dev Forgejo.
  - **backend: unset → chart default `docker`** (`charts/forgejo-runner/values.yaml:114`).
  - `runner.labels` (list replaced wholesale, `:203-209`), exact strings:
    - `ubuntu-latest:docker://git.scifi.farm/curatedforest/forgejo-runner:26.11.5` (`:205`)
    - `ubuntu-24.04:docker://git.scifi.farm/curatedforest/forgejo-runner:26.11.5` (`:206`)
    - `ubuntu-22.04:docker://ghcr.io/catthehacker/ubuntu:act-22.04` (`:207`)
    - `docker:docker://git.scifi.farm/curatedforest/forgejo-runner:26.11.5` (`:208`)
    - `node22:docker://git.scifi.farm/curatedforest/forgejo-runner:26.11.5` (`:209`)
- Identity: `custom-values/dev/prod-values.yaml:92-96` `runner-token:
  d3dafd1a-3d88-454e-88d4-b4ec010ae2c2` (item `dev-forgejo-dev-runner`); the infra
  runner's item was un-wired from dev 2026-10-25 (`:97-99`).

### 1b. `forgejo-runner-gpu` — dials the INFRA/prod instance (git.spencerslab.com)
- App alias: `services/gpu/prod/values.yaml:119-122` (`chart: forgejo-runner`).
- Slice: `services/gpu/prod/values.yaml:397-406`:
  - `runner.url: https://git.spencerslab.com` (`:399`).
  - `replicas: 10` (`:406`).
  - **backend: unset → docker. labels: unset → chart defaults**
    (`charts/forgejo-runner/values.yaml:153-158`), exact strings:
    - `ubuntu-latest:docker://git.spencerslab.com/curatedforest/forgejo-runner:26.11.5`
    - `ubuntu-24.04:docker://git.spencerslab.com/curatedforest/forgejo-runner:26.11.5`
    - `ubuntu-22.04:docker://ghcr.io/catthehacker/ubuntu:act-22.04`
    - `docker:docker://git.spencerslab.com/curatedforest/forgejo-runner:26.11.5`
    - `node22:docker://git.spencerslab.com/curatedforest/forgejo-runner:26.11.5`
- Identity: `custom-values/gpu/prod-values.yaml:109-119` `runner-token:
  22a71ee4-1b7e-4ad2-ad5c-b4f80175a400`; comment `:112` — record created **on the
  INFRA instance (git.spencerslab.com)**, instance-specific pair.

### 1c. Host backend: ZERO wired releases (merged tree)
`grep -rn 'backend: host|cf-host|forgejo-host-runner' services/ custom-values/` →
**no matches**. Corroborated upstream: cf-135 `RESEARCH.md:43` (F13: host backend is a
chart capability "with no deployed release"); cf-6 `EXPLORE.md:117`; cf-55
`EXPLORE.md:153,172` (host-mode DEV release `forgejo-runner-dev-host` REMOVED by owner
review 2026-11-06 — the MODE ships in the chart, inert; dev-runner = separate ask).

### 1d. `forgejo-runner-gpu-host` — EXISTS ONLY ON AN UNMERGED BRANCH (card #88)
- Branch `cf-88-feat-gpu-host-runner`, worktree
  `/home/coder/SpencersLab/.agents/worktrees/cf-88-feat-gpu-host-runner`
  (`status -sb`: **ahead 5, behind 29** vs origin/main; `git merge-base --is-ancestor
  33f51293d origin/main` → NOT-MERGED). Tip `9bad618eb` (2026-11-30): "re-verified
  fully green at new base ba51d9788 — host suite 22 ok (h1–h8), branch suite 22 ok,
  pure-main control 22 ok, chart diff empty".
- On that branch: app alias `services/gpu/prod/values.yaml:129-132`; slice
  (same file, from `forgejo-runner-gpu-host:` line 390-block): `runner.url:
  https://git.spencerslab.com`, `backend: host`,
  **`labels: ["cf-host:host"]`** (verbatim), image
  `ghcr.io/ownyourio/forgejo-host-runner` `tag: main` `pullPolicy: Always`, 20Gi RWO
  `/data` VCT (replaces [data, docker-data]), null-outs `dind`/`DOCKER_HOST`/
  `persistence.socket` per the chart's slice contract
  (`charts/forgejo-runner/values.yaml:21-58`).
- Identity: `custom-values/gpu/prod-values.yaml:120-134` (branch) —
  `runner-token: 22a71ee4-1b7e-4ad2-ad5c-b4f80175a400`, i.e. **deliberately the SAME
  ActionRunner record as the docker twin** (owner rulings 2026-11-23 AND 2026-11-27;
  WATCH comment: host daemon is "daemon #11" on that row, last-Declare-wins
  `agent_labels` overwrite + shared task cursor — site jobs and gpu act-jobs compete
  for one record's routing; the owner may retire the docker twin).
- Registration scope: org-scoped is the ruling (cf-11 `DECISIONS.md:41` R3;
  `EXPLORE.md:193` "the SECOND runner record on git.spencerslab.com (org-scoped per
  the ruling)") — the record lives on **git.spencerslab.com = the same instance that
  hosts CuratedForest/CuratedForest.com**; scope is owner-side UI, chart is
  scope-agnostic (`charts/forgejo-runner/values.yaml:51-54`).

## 2. `containers/forgejo-host-runner` — exists, full toolchain baked

`containers/forgejo-host-runner/Dockerfile` (merged):
- forgejo/runner **13.2.1** daemon binary copied to `/bin/forgejo-runner`
  (`:14-15,82`) on a **node:22-bookworm-slim** base (`:17`) — matches the site
  pipeline's node22 needs.
- **git + git-lfs** (`:45-54`), curl, jq, python3, **zstd** (actions cache), dumb-init.
- **hugo extended 0.151.0** (site's exact netlify.toml pin, sha256-verified)
  (`:22-27,57-64`).
- **go 1.27.3** tarball, sha256-verified, on PATH for hugo module download
  (`:31-36,66-77`; added by cf-11 C08 after the live "no go in PATH" finding,
  cf-11 `FRICTION.md:22`).
- **netlify-cli 27.16.2** npm-global (`:39-40,79`).
- **immich sync tooling**: `sync/` package at `/opt/immich-hugo-sync` + wrappers
  `/usr/local/bin/immich-hugo-sync` and `/usr/local/bin/immich-hugo-publish`
  (`:84-119`).
- `/data`: `ENV HOME=/data`, USER node (uid 1000) (`:121-125`) — sync state writes
  under `$HOME` land on the **release PVC** (`:101-103`); there is no separate
  `/data/state` PVC, the path rides the one `/data` claim (20Gi RWO in the host slice).
- Image published: `ghcr.io/ownyourio/forgejo-host-runner:main` manifest 200
  (cf-11 `EXPLORE.md:187; :57` "CI #166"). `:latest` 404 by design (chart references
  `:main`).

## 3. Plans/notes on #88's deployment state

- cf-11 `DECISIONS.md:60`: "(3) gpu cluster today has ONLY the docker-mode
  gpu-forgejo-runner-gpu (no host workload, no app — **the cf-88 slice never
  deployed**)"; card #88 itself CANCELLED, its work rides the cf-88 branch.
- cf-11 `STATE.json:12` (open OWNER leg): "merge cf-88-feat-gpu-host-runner
  (33f51293d) -> ArgoCD sync -> cf-host registration -> run #239 / 06:00 pickup;
  Actions seed (5 secrets + IMMICH_URL)".
- cf-11 `EXPLORE.md:114`: site runs are a 16-day waiting→cancelled cascade — "no
  runner with the `cf-host` label has ever been online".
- cf-11 `DECISIONS.md:58,60`: same-record sharing INTENDED (watch: post-restart
  wrong-daemon label flap); Actions seed NOT YET as of 2026-11-23.
- Label disjointness law: `charts/forgejo-runner/values.yaml:55-58` — labels are
  instance-scoped; each release on an instance must advertise a disjoint set (act set
  vs `cf-host`). The docker gpu slice carries **no** label override → chart defaults
  name `git.spencerslab.com/curatedforest/forgejo-runner:26.11.5` (the gpu release
  rides the infra-registry build; the dev release overrides to its own registry).

## 4. Conclusion — schedulable labels on git.spencerslab.com

Per the merged, ArgoCD-wired values (facts on disk):
- Only ONE runner release targets git.spencerslab.com: `forgejo-runner-gpu`
  (docker backend, 10 pods). Its advertised label NAMES: `ubuntu-latest`,
  `ubuntu-24.04`, `ubuntu-22.04`, `docker`, `node22` (five `…:docker://…` runtime
  labels, chart defaults `values.yaml:153-158`).
- **A `cf-host`-labeled runner does not exist on any deployed release anywhere.**
  The only `cf-host:host` advertisement in the repo is on the **unmerged**
  `cf-88-feat-gpu-host-runner` branch. The site's `runs-on: cf-host` therefore has no
  matchable runner — consistent with the cancelled/waiting runs. It is NOT an
  instance mismatch: the branch slice dials `https://git.spencerslab.com`, the same
  instance as the site repo; it is simply un-merged/un-synced (plus the shared-record
  label-flap hazard the owner accepted).
- UNKNOWN (not readable from this repo): live Actions-admin state on
  git.spencerslab.com (whether record 22a71ee4 exists / what `agent_labels` it
  currently shows after last Declare), current ArgoCD health of the gpu runner pods —
  the main-checkout cf-159 `EXPLORE.md:18-22` recorded 0/10 pods crash-looping on
  both dev and gpu as of 2026-11-27 (C17 chart shape, C18 fix unmerged then), and the
  site Actions seed (5 secrets + IMMICH_URL) status "NOT YET" as of 2026-11-23
  (cf-11 `DECISIONS.md:60`).
