# EXPLORE — cf-11 C07 resume grounding (agent-explore, 2026-11-23)

Grounded read-only: ticket folder records, SpencersLab git (this worktree +
read-only refs), fresh /tmp/opencode clone of the site repo, unauthenticated
git.spencerslab.com API, readonly-gpu/infra-kubernetes MCP. No writes outside
this file; no cluster mutations; /home/coder/CuratedForest.com untouched.

## STATE-OF-C07 (one paragraph)

Live today: the SpencersLab repo side is fully landed (tip == origin/main ==
`b89acb5df`; `containers/forgejo-host-runner/` + the chart host-mode delta
merged; `ghcr.io/ownyourio/forgejo-host-runner:main` manifest 200), and the
site-repo side is LIVE ON MAIN — the owner pushed commit `380ffc7`
(2026-11-07 15:52 UTC, "Spencer's Bot (Claud)") directly to
`CuratedForest/CuratedForest.com` main, carrying the round-4 `pipeline.yml`
(single file, sync cron `0 6 * * *` UTC, both jobs `runs-on: cf-host`,
`IMMICH_URL` as repo variable `${{ vars.IMMICH_URL }}`) + empty
`sync-albums.yaml` (verified byte-level shape below), on top of the owner's
two previously-local commits (`6b69726`, `9d28781`) which are now also on
main. No site PR was ever opened (pulls API = 0, zero `refs/pull/*`) — C07's
"branch + PR" leg was effectively superseded by the owner's direct push. The
11-07 note's "stuck site run#2 (push/deploy)" is NOT stuck anymore: it was
cancelled 2026-11-08 20:40:41Z; every subsequent daily schedule run
(11-08→11-22) sits waiting→cancelled (each replaced by the next morning's
run, none ever started a job), and today's run #239 is the sole current
`waiting` run — 16 consecutive days with zero started jobs is public evidence
that no `cf-host` runner has come online. The single remaining blocker is the
cf-88 owner pair (second runner record on git.spencerslab.com + its dedicated
Bitwarden item; the round-2 "reuse the existing runner record" ruling was
ruled out by v15.0.10 server evidence per branch commit `4d3b6ea8d`): the
item UUID fills the pinned-red h6 slot, and — NEW this grounding — the branch
also needs a re-land onto current main before merge, because main's
forgejo-runner chart moved 6 commits (cf-55/cf-6, 11-21→11-23) past the
branch's 11-07 base and h7's docker-regression gate is RED on that drift
(also h8 is currently unreachable, the harness stops at h7; on a clean
re-land h1–h5/h7/h8 go green and h6 is the only red until the fill). Repo
secrets (action 8) remain unverifiable from public surface (secrets/variables
endpoints 401; jobs never started, so no leak either way).

## Q1 — Site repo current truth

Clone: `GIT_LFS_SKIP_SMUDGE=1 git clone https://git.spencerslab.com/CuratedForest/CuratedForest.com` → `/tmp/opencode/explore-cf11/CuratedForest.com`.

**Refs** — `git ls-remote origin`:
```
380ffc757826d4992d8cc8600b21ad311c1f6b40  HEAD
380ffc757826d4992d8cc8600b21ad311c1f6b40  refs/heads/main
```
Exactly one ref: `main` @ `380ffc7`. Zero `refs/pull/*`, zero feature branches.
`GET /api/v1/repos/CuratedForest/CuratedForest.com/pulls?state=all` → `pulls: 0`.

**6b69726 IS reachable** — `git merge-base --is-ancestor 6b69726 origin/main` → YES.
`git log -3`:
```
380ffc7 2026-11-07 15:52:05 +0000 feat: add pipeline workflow, sync config, and home assistant skill updates   (author: Spencer's Bot (Claud) <bot-and-reviewed@spencerslab.com>)
6b69726 2026-09-27 02:19:17 +0000 Move .opencode to a real folder so that it works correctlty
9d28781 2026-09-26 22:44:11 +0000 Update agent context files to be more consistent and support OpenCode/OpenChamber
```
`git diff 6b69726..origin/main --stat`:
```
 .forgejo/workflows/pipeline.yml                    | 179 +++++++++++++++++++++
 .../cutting-big-tech/index.md                      |  10 ++
 .../home-assistant/label-based-features/SKILL.md   | 134 +++++++++++++++
 .../button-label-mapping/index.md                 |  20 +--
 .../label-based-features/production-objects.md     |  95 +++++++++++
 hugo.yaml                                        |  10 ++
 sync-albums.yaml                                 |  15 ++
 7 files changed, 453 insertions(+), 10 deletions(-)
```
**Verdict: the workflow files landed DIRECTLY on main** — `380ffc7` is the
single commit between the 11-06 record's `6b69726` [ahead 2] and today's tip,
authored by the owner's bot, pushed 2026-11-07 15:52 UTC. The four extra files
are owner-side maintenance (content-page edits + the label-based-features agent
skill docs + a `hugo.yaml` `ignoreFiles` block for those skill docs — NOT
pipeline work). The owner's two September local commits also landed with it.
The site repo has been quiet since 11-07 (380ffc7 is HEAD).

**Workflow files on main** — `git ls-tree origin/main .forgejo/workflows/` →
only `pipeline.yml` (blob a1b6b337). `git cat-file -e
origin/main:.forgejo/workflows/{deploy,sync}.yml` → both ABSENT (superseded by
the round-3 combine). `sync-albums.yaml` on main = the schema-doc header +
`albums: []` (ships empty, `page:` required — N3 shape intact).

**Effective shape (extracted verbatim from `origin/main:.forgejo/workflows/pipeline.yml`)** — matches the ticket record's round-4 expectation on every point:
- one workflow, two event-gated jobs; `on:` = push[main] + pull_request[main, opened/synchronize/reopened] + schedule + workflow_dispatch
- sync job `if: github.event_name == 'schedule' || github.event_name == 'workflow_dispatch'`, `cron: "0 6 * * *"`, `runs-on: cf-host`, `timeout-minutes: 30`, `concurrency: group: immich-sync, cancel-in-progress: false`; dispatch inputs `albums` (string) + `force` (boolean)
- deploy job `if: github.event_name == 'push' || github.event_name == 'pull_request'`, `runs-on: cf-host`, `concurrency: group: ${{ github.event_name }}-deploy, cancel-in-progress: false`; prod leg `hugo --gc --minify -b https://curatedforest.com` + `netlify deploy --prod --no-build` on push; farm leg `hugo -D --gc --minify -b https://curatedforest.farm` + `netlify deploy --prod --no-build` on PR
- env/secret names: job env `IMMICH_URL: ${{ vars.IMMICH_URL }}` (repo VARIABLE — placeholder gone from file), `NETLIFY_AUTH_TOKEN`/`NETLIFY_SITE_ID`/`NETLIFY_SITE_ID_FARM` (`${{ secrets.* }}`), `HUGO_CACHEDIR: /data/hugo-cache`; step env `IMMICH_API_KEY`, `ALBUMS_FILE`, `ALBUMS`, `FORCE`, `STATE_DIR: /data/state`, `BRANCH: immich-sync`, `FORGEJO_URL: https://git.spencerslab.com`, `FORGEJO_REPO: CuratedForest/CuratedForest.com`, `FORGEJO_PAT: ${{ secrets.FORGEJO_SYNC_PAT }}`, `GIT_IDENTITY_NAME/EMAIL: immich-sync@curatedforest.com` — the five repo secrets + one variable, exactly user action 8's set
- checkout: sync leg `fetch-depth: 1, lfs: false` + `git lfs install --local`; deploy leg `fetch-depth: 0, lfs: true`
- file header comment cites the round-3 combine + IMMICH_URL variable ruling; cadence comment pins 06:00 UTC = Denver midnight, no watchdog, dispatch as manual override

## Q2 — Forgejo Actions surface (public endpoints only)

Probes (all unauthenticated):
- `GET /api/v1/repos/CuratedForest/CuratedForest.com/actions/runs` → **http 200** (17 runs)
- `GET .../actions/runs/{id}` → http 200 (ids 239/212/2)
- `GET .../actions/tasks` → 200, `total_count: 0` (task queue empty)
- `GET .../actions/runners` → **401 "token is required"** (boundary — runner registration not visible publicly)
- `GET .../actions/secrets` / `.../actions/variables` → **401** (boundary — seed state not visible publicly)
- instance-wide `GET /api/v1/actions/runners` → 404 (not in this API surface); the `/CuratedForest/CuratedForest.com/actions/runs/17` HTML page → 307 (login redirect — UI page auth-gated)

Run history (id, status, created, stopped):
```
2   cancelled 2026-11-07T15:58:03Z  2026-11-08T20:40:41Z   (the 11-07 "stuck site run#2" — the workflow commit's own push run)
9   cancelled 2026-11-08T06:00:15Z  2026-11-09T06:00:41Z
13  cancelled 2026-11-09T06:00:41Z  2026-11-10T06:00:27Z
32  cancelled 2026-11-10T06:00:27Z  2026-11-11T06:00:50Z
… (one per 06:00 UTC, 11-11 → 11-22, each stopped exactly when the next was created)
212 cancelled 2026-11-22T06:00:26Z  2026-11-23T06:00:26Z
239 waiting   2026-11-23T06:00:26Z  — (sole current waiting run; branch/head_branch null, title "pipeline" — the schedule-run shape)
```
**Findings:**
1. **Run #2 is no longer stuck** — it was cancelled 2026-11-08 20:40:41Z (28.7 h after creation; the stop time is NOT a 06:00 schedule trigger, so it was a manual/scheduled cancellation, consistent with the 11-07 note's follow-up). It sits on `workflow_id: pipeline.yml`, event push (the workflow commit itself).
2. **No job has ever started.** All 16 pre-today runs are waiting→cancelled with `duration: null`; the only current run (#239) is `waiting` with an empty task queue. With `cancel-in-progress: false` the morning run's creation cancels the still-waiting predecessor — a 16-day waiting→cancelled cascade is the public signature of "no runner with the `cf-host` label has ever been online." If a runner had registered, each daily run would have STARTED (status running/failure with a duration, first secret use failing loud per the designed shape) instead of waiting.
3. **No `pull_request`-event run exists** — consistent with the immich-sync PR never having opened (the sync job could not run without a runner anyway).
4. Runner/secret/variable state is NOT publicly observable (401/404 boundaries recorded, not failures).

## Q3 — Cluster surface (readonly-* MCP)

**gpu cluster** (`readonly-gpu-kubernetes`):
- `resources_list apps/v1 StatefulSet` (21) → exactly one forgejo-related: `default/gpu-forgejo-runner-gpu` 1/1, age 18d, image `data.forgejo.org/forgejo/runner:13.2.0`
- `resources_list apps/v1 Deployment` (53) → no forgejo/runner deployments (only mcp toolhive proxyrunners match)
- `resources_list v1 Pod` (89) → `default/gpu-forgejo-runner-gpu-0` 2/2 Running (177m)
- STS detail: pod command `["/usr/bin/dumb-init","/bin/forgejo-runner","daemon","-c","/data/config/config.yaml"]`, initContainer `dind` `docker:29.9.2-dind` — the docker-mode (DinD) shape from main's chart; job-routing labels live in the runner config (act set by chart default), not in pod labels
- **NO `gpu-forgejo-runner-gpu-host` StatefulSet/Deployment/Pod exists — the unmerged cf-88 slice has not landed on the cluster (confirmed, not assumed)**
- ArgoCD: `argoproj.io/v1alpha1 Application` list (20 apps) → the only runner app is `gpu-forgejo-runner-gpu` = **Healthy + Synced** (synced 2026-11-23T18:19 by tms@spencerslab.com at repo revision `bc4b2a3fa` — in origin/main history, 16 commits behind tip `b89acb5df`; the gap is post-sync commits incl. the 20:46 release bump, so the app is current as of its last sync); **no `gpu-forgejo-runner-gpu-host` Application exists**

**infra cluster** (`readonly-infra-kubernetes`):
- namespaces: `default kube-node-lease kube-public kube-system system-upgrade`
- forgejo-related pods: `default/infra-forgejo-55c7666785-5zbrl` 1/1 (2d) + `default/pg-forgejo-1` 1/1 (29d) — **no act runner pod of any kind on the infra cluster**
- ArgoCD `infra-forgejo` app = **Healthy but OutOfSync** — inspected: the single drifted resource is `TCPRoute infra-forgejo-ssh` (gateway.networking.k8s.io/v1alpha2) OutOfSync; the forgejo secret + `pg-forgejo` cnpg Cluster are Synced. Instance image `code.forgejo.org/forgejo/forgejo:15.0.10-rootless`; valuesObject carries `bitwardenIds.forgejo-s3` (the cf-104 S3-backed LFS store) — the cf-104 LFS work is live on the instance
- cf-97 work: the `gpu-forgejo-runner-gpu` release above (docker mode, 18d) is the landed runner rollout

## Q4 — cf-88 branch readiness

All via read-only git in this worktree (branch refs; no worktree edits).

**Branch inventory** — `git for-each-ref refs/heads/cf-88*`:
```
cf-88-feat-gpu-host-runner 4d3b6ea8d 2026-11-07 17:57  cf-88 r2: owner rulings — (1) runner url now derived from the pipeline's domain value: chart seam urlFromDomain -> https://git.{{ .Values.domain }} … (2) runner-record reuse NOT implemented — v15.0.10 server source: one ActionRunner row per uuid, Declare overwrites agent_labels last-declares-wins … second record + item still the owner leg (h6 pinned red)
cf-88-feat-gpu-prod-forgejo-runner cd5862e81 2026-11-03 19:58  cf-88 test layer: gpu-forgejo-runner-prod.sh contract (t01-t02 probe re-check, t1-t9 wiring, deferred-red t8) + home-immich-transport.sh contingent C04 gate
```
- `git worktree list`: host branch checked out at `/home/coder/SpencersLab/.agents/worktrees/cf-88-feat-gpu-host-runner`; prod branch at `.../cf-88-feat-gpu-prod-forgejo-runner`
- `git ls-remote origin 'refs/heads/cf-88*'` → EMPTY (neither branch pushed); `git branch -r --merged origin/main | grep cf-88` → NEITHER merged
- Neither is an ancestor of the other (`merge-base --is-ancestor` both ways → NO); merge-base(host, prod) = `eb1ede821`

**`cf-88-feat-gpu-prod-forgejo-runner` = SUPERSEDED.** 28 commits not in origin/main, 567 commits BEHIND origin/main (branched from an old main; its tail = the original 11-02/03 card-#88 planning/rework/test commits + pre-main-era cf-93/mosquitto work that landed on main under different SHAs). Card #88 was CANCELLED with its work riding the cf-11 follow-up (DECISIONS 2026-11-23), so this branch is the orphan of the cancelled plan. It carries TWO files absent from origin/main — `tests/services/gpu-forgejo-runner-prod.sh` (1346 lines; the ORIGINAL docker-mode prod-runner contract) and `tests/services/home-immich-transport.sh` (527 lines) — plus 18 commits of ticket bookkeeping. Nothing unique worth merging (the surviving work is the host branch); the two test files are orphaned artifacts of the cancelled plan (candidate for owner cleanup, like the worktree).

**`cf-88-feat-gpu-host-runner` (the branch of record, `4d3b6ea8d`)** — `git diff --stat origin/main...cf-88-feat-gpu-host-runner`:
```
.../2026-10-31-feat-immich-hugo-pipeline.md        |    2 +
.../STATE.json                                     |   29 +-
charts/forgejo-runner/templates/secret-runner.yaml |    8 +
services/gpu/prod/values.yaml                      |  58 ++
tests/services/gpu-forgejo-host-runner.sh         | 1035 ++++++++++++++++++++
```
- chart seam (the 8-line delta): `{{- if .Values.runner.urlFromDomain }} url: https://git.{{ .Values.domain }} {{- else }} url: {{ index .Values "runner" "url" }} {{- end }}` in `secret-runner.yaml`
- ExternalSecret mapping (branch chart, lines 153–167): `secretKey: uuid ← property: username` and `secretKey: token ← property: password`, both `remoteRef.key: bitwardenIds.runner-token` — i.e. the owner's Bitwarden item is **username = runner uuid, password = registration token**
- `services/gpu/prod/values.yaml` slice `forgejo-runner-gpu-host:` = `urlFromDomain: true`, `backend: host`, `labels: ["cf-host:host"]`, image `ghcr.io/ownyourio/forgejo-host-runner:main` pullPolicy Always, 20Gi RWO /data VCT, docker-only null-outs (dind initContainer etc.), app block under `charts:` with the trio-exemption comment

**The EXACT pending slot** (suite leg h6, read verbatim from `tests/services/gpu-forgejo-host-runner.sh` on the branch, `KEY = 'forgejo-runner-gpu-host'`):
- file: `custom-values/gpu/prod-values.yaml`
- required shape: a NEW **top-level** `forgejo-runner-gpu-host:` block with `bitwardenIds:` → `runner-token: <36-char lowercase UUID>` = the Bitwarden ITEM uuid (suggested item name `forgejo-runner-gpu-host`; username = the runner-record uuid, password = its registration token)
- current state: block **MISSING** (h6 prints `slot state: MISSING (no top-level forgejo-runner-gpu-host block yet)`)
- h8 constrains the edit: `custom-values/gpu` diff must be **exactly** the new `bitwardenIds` entry and nothing else (no other lines added/removed)

**Suite re-run after the fill** — `bash tests/services/gpu-forgejo-host-runner.sh` (repo root; helm via `PATH=$HOME/.local/bin:$PATH`; renders on /tmp scratch). Leg order h1–h5, h7, h8, then h6 LAST (pinned red by design; the harness stops at the first failing leg).
- GOTCHA (observed, not assumed): `DIFF_BASE="${GPU_HOST_RUNNER_DIFF_BASE:-$(git rev-parse --verify origin/main || git rev-parse --verify main || true)}"` — in the owner's worktree `origin/main` is correct (b89acb5df); in a fresh clone of THIS worktree, `origin/main` resolves to the worktree's STALE local `main` (217c49ad7) and the h7 diff base is wrong. My /tmp-clone runs used `GPU_HOST_RUNNER_DIFF_BASE=b89acb5df` explicitly.
- **Live suite state TODAY (my run, /tmp clone of the branch, DIFF_BASE=b89acb5df):** h1–h5 all OK (slice shape complete: app entry + trio comment, `urlFromDomain: true` with no host literal/banned URL form, `backend: host` + verbatim `labels: ["cf-host:host"]`, 20Gi RWO /data VCT no storageClass override, `forgejo-host-runner:main` + Always), then **FAIL h7** — `the docker-mode defaults render moved vs the b89acb5df chart — the url-derivation edit must be byte-transparent for the docker path`. h8 and h6 were NOT reached (harness stops at first failure).

**h7 red adjudicated: main-side chart drift, not a branch defect.** `git log 6f64e30f..origin/main -- charts/forgejo-runner` (branch merge-base = `6f64e30f` 2026-11-07 17:05; branch commits 11-07 17:26/17:57):
```
b89acb5df 2026-11-23 20:46 chore(release): bump forgejo-runner
3303b711d 2026-11-23 18:00 fix(containers): forgejo-runner bake takes tools from digest-pinned OCI stages, not get.helm.sh [cf-6]
8ef4545fe 2026-11-23 03:17 fix(containers,chart): D33 egress hardening — retry budget on bake fetches + dind --mtu=1450 both releases [cf-6]
f236be07f 2026-11-22 17:07 cf-6-debug(run-1): per-release runner job-image labels — each instance registry serves its own runner
1a99f7629 2026-11-22 00:57 feat(cf-6): complete forge runner docker socket contract — enable job containers to docker build
1a99f7629 2026-11-21 22:00 feat(cf-55 fix round): C06 runner labels -> baked image — r1 APPROVED
```
The retained h7 diff (`/tmp/opencode/gpu-forgejo-host-runner.aVlvU9/docker-diff`, 94 lines) is exactly the main-side additions — `dind --mtu=1450` initContainer args, `docker_host: unix:///var/run/docker.sock` mount + comment, and the job-image label map re-pinned from `ghcr.io/catthehacker/ubuntu:act-*` to `git.spencerslab.com/curatedforest/forgejo-runner:26.11.1` (baked-image per-release labels) — with matching comment blocks. The connection `url:` line is byte-identical in both renders (`http://dev-forgejo-http.default.svc:3000` chart default) — the branch's own `urlFromDomain` seam is byte-transparent on the docker path as designed. Consequence: **the branch must be re-landed onto current main (same procedure as the 2026-11-06 cf-11 re-land, FRICTION entry 21) before h7 can go green; on a clean re-land h1–h5/h7/h8 are green and h6 is the sole red until the owner's UUID fill.**

## Q5 — Other material changes to the C07 resume picture

1. **C07's deliverable was satisfied by the owner's direct push, not a PR.** `380ffc7` (11-07 15:52, the owner's bot) is the single commit between the 11-06 record and today's site main, and it carries the exact round-4 shape (Q1). The site repo's 2026-11-07 push predates the cf-88 r2 ruling commit (11-07 17:57) by ~2 h — same owner session. Practical effect: C07's "branch + PR" tasks are void (no PR to open; the artifacts are already on main and reviewed-by-construction via the owner's own push); the cutover checklist that the PR body was meant to carry now lives in the commit + this ticket record. `sync-albums.yaml` on main ships EMPTY as designed.
2. **No runner has ever come online (public inference).** 16 daily waiting→cancelled runs (Q2) + empty task queue + no `gpu-forgejo-runner-gpu-host` workload/ArgoCD app on gpu (Q3) ⇒ the cf-88 owner pair is still the gate; the branch's h6 red + h7 drift (Q4) are the full repo-side state.
3. **Secret/variable seeding (user action 8) is unverifiable from the public surface** — `.../actions/secrets`, `.../actions/variables`, `.../actions/runners` all 401, and the jobs never started (waiting, not failing), so run history leaks nothing either way. Whether the owner has already seeded the five secrets + IMMICH_URL must come from the owner (NEEDS).
4. **The image the host slice will consume is published** — `ghcr.io/v2/ownyourio/forgejo-host-runner/manifests/main` → 200 (anonymous pull token flow); `:latest` → 404 (the chart references `:main` + pullPolicy Always, so this is consistent, not a gap).
5. **The existing docker-mode gpu runner is healthy** (Q3) and its act-label set is disjoint from `cf-host` by the chart's docker default — nothing on the cluster can run the site's jobs today, so no partial/ambiguous state exists.
6. The infra-forgejo ArgoCD OutOfSync is only the `infra-forgejo-ssh` TCPRoute (Q3) — cosmetic to this ticket, but a live drift worth a human look.

## NEEDS (facts only the owner can supply)

1. The SECOND runner record on git.spencerslab.com (org-scoped per the ruling) — its **uuid + registration token**. (The round-2 "reuse the existing runner record" ruling is ruled out by the v15.0.10 server evidence in `4d3b6ea8d`: one ActionRunner row per uuid; Declare overwrites `agent_labels` last-declares-wins; two daemons on one record would flap routing between the act set and `cf-host` and share one task cursor.)
2. The dedicated Bitwarden item for that record (suggested name `forgejo-runner-gpu-host`; username = the record uuid, password = the registration token) — its **item UUID**, which fills `custom-values/gpu/prod-values.yaml` top-level `forgejo-runner-gpu-host.bitwardenIds.runner-token` (the h6 slot; h8 constrains the edit to exactly that entry).
3. Confirmation of the one-shot manual seed (user action 8): the five repo secrets (IMMICH_API_KEY, NETLIFY_AUTH_TOKEN, NETLIFY_SITE_ID, NETLIFY_SITE_ID_FARM, FORGEJO_SYNC_PAT) + the `IMMICH_URL` repo variable (gpu value `https://immich.spencerslab.com` per the cf-88 probe) — not observable from any public surface (Q2 boundaries).
4. (Record question, low stakes) acknowledgment that the 11-07 direct owner push (`380ffc7`) to site main is the accepted final shape, closing C07's PR leg — the live bytes match the round-4 record exactly (Q1), so this is confirmation, not verification.

RESULT
status: DONE
chunk: explore-c07-resume
files_changed: [.agents/plans/2026/2026-10-cf-11-feat-immich-hugo-pipeline/EXPLORE.md]
commands_run: [git for-each-ref/log/diff/merge-base/show (cf-88 branches, origin/main) => pass; git clone (site repo, LFS smudge off, /tmp/opencode) => pass; git log/diff/ls-tree/cat-file on the clone (6b69726..380ffc7) => pass; curl unauth Forgejo API: actions/runs + runs/{id} + tasks => pass (200); actions/runners + secrets + variables => 401 (boundary); /actions (instance) => 404 (boundary); actions HTML page => 307 (login gate); ghcr manifest probes (main 200, latest 404) => pass; readonly-gpu-kubernetes resources_list StatefulSet/Deployment/Pod + Application, resources_get STS + Application => pass; readonly-infra-kubernetes namespaces_list, resources_list Pod, resources_get Application => pass; bash tests/services/gpu-forgejo-host-runner.sh (fresh /tmp clone of cf-88-feat-gpu-host-runner, GPU_HOST_RUNNER_DIFF_BASE=b89acb5df) => h1-h5 ok, h7 FAIL (main-side chart drift — cf-55/cf-6 6 commits past the branch's 11-07 base; diff adjudicated, branch seam byte-transparent), h8/h6 not reached]
deviations: none
friction: fresh-clone artifact: the suite's `origin/main` diff base resolves to the SOURCE worktree's stale local main (217c49ad7) in a clone — first run failed h7 on the wrong base; re-ran with GPU_HOST_RUNNER_DIFF_BASE=b89acb5df, which is the true origin/main tip (b89acb5df is 16 commits past the last ArgoCD sync revision bc4b2a3fa only by post-sync commits)
open_questions: (1) the cf-88 branch needs a re-land onto current main before h7 goes green (h8 then reachable, h6 sole red) — owner UUID fill + merge sequence: re-land → h1-h5/h7/h8 green + h6 green → merge → ArgoCD sync → runner registers cf-host:host → today's waiting run #239 (or the next morning's) auto-pick-up; (2) NEEDS 1-3 are the owner's; (3) NEEDS 4 is a record confirmation; needs research: none
next_suggested: present the 2-leg owner batch (NEEDS 1-2, with the exact h6 slot shape) + the re-land plan for the cf-88 branch (agent-dev-local on the cf-88 worktree, same procedure as the 2026-11-06 cf-11 re-land), then merge + observe the first started run go loud on any unseeded secret

---

# EXPLORE — cf-88 merge-prep scout (agent-explore, 2026-12-01)

Grounded read-only: git plumbing in worktrees (`merge-tree`, `rev-list`, `log`,
`diff`, `show`), branch-file reads at tip, the ticket-folder records, and ONE
live readonly-gpu-kubernetes probe. Nothing edited outside this section; no
cluster mutation; no push/fetch. Measurement base facts: cwd worktree
`cf-159-refactor-build-process` (refs shared with `/home/coder/SpencersLab`);
cf-88 worktree `/home/coder/SpencersLab/.agents/worktrees/cf-88-feat-gpu-host-runner`
reachable and CLEAN at tip `9bad618eb`.

## 1 — The 5 commits (origin/main..cf-88-feat-gpu-host-runner)

`rev-list --left-right --count origin/main...branch` = **29 behind / 5 ahead**
(unchanged from the 11-30 report; local `origin/main` = `6a0cf932c`, 2026-12-01
14:10). Merge-base = `ba51d9788` (the 11-30 rebase base — branch is one day
stale, not weeks).

| sha | what | files |
|---|---|---|
| `f203e6d34` | unblock: gpu prod host-mode runner slice + new contract suite + cf-11 record | services/gpu/prod/values.yaml, tests/services/gpu-forgejo-host-runner.sh (new), plan md, STATE.json |
| `7ef52e000` | r2 owner rulings: urlFromDomain chart seam + record-reuse RULED OUT (v15.0.10 evidence) | + charts/forgejo-runner/templates/secret-runner.yaml, suite, md, STATE |
| `029d04eae` | rebase-sync 2026-11-27: seam ADJUDICATED REDUNDANT + DROPPED (explicit pin); UUID slot filled 22a71ee4 (shared record, re-confirmed knowing 10-replica fleet); g7 resolved to main-side + scope gate | + custom-values/gpu/prod-values.yaml, tests/services/gpu-forgejo-runner.sh, secret-runner.yaml |
| `37afe5604` | host-suite re-pin 26.11.5 (four literals, mirroring main's d28759991 sibling re-pin; attribution corrected) | tests/services/gpu-forgejo-host-runner.sh |
| `9bad618eb` | handover record 2026-11-30: fully green at base ba51d9788 (host 22 ok, branch 22 ok, control 22 ok, charts diff empty) | STATE.json |

Net diff `ba51d9788..9bad618eb`: **6 files, +1150/−22** (measured; the STATE
handover says 1140+ — same shape, minor count drift, immaterial).

## 2 — Conflict forecast: ZERO conflicts, proven twice

- `git merge-tree --write-tree cf-88-feat-gpu-host-runner origin/main` →
  tree `ff6ff289b`, **exit 0, no conflicted files**.
- Also clean vs the *ahead-of-origin local main* (`git merge-tree` vs `main`,
  6 record-commits ahead, tip `c1f43d68b`): tree `87dc66a71`, **exit 0**.
- The expected cf-161 collision did NOT materialize: `ba51d9788..origin/main`
  touches `services/gpu/prod/values.yaml` only 3 commits / +582−4, ALL in the
  radiance-lane regions (`replicas: 0` rests — verified by diff grep); zero
  lines move in the forgejo-runner regions where the branch's two hunks anchor
  (the `charts:` list head ~line 120 and after the docker-twin
  `replicas: 10` block ~line 384). `custom-values/gpu/prod-values.yaml` and
  `tests/services/gpu-forgejo-runner.sh` are **untouched on main since base**;
  `charts/forgejo-runner/` likewise untouched since base (empty
  `git log ba51d9788..origin/main -- charts/forgejo-runner`).
- STATE.json is co-edited by main's 6 local record commits and the branch —
  different regions, still clean (proven by the second merge-tree).

## 3 — What the host slice adds

**services/gpu/prod/values.yaml** (branch tip numbering):
- `:123-132` — `charts:` entry `forgejo-runner-gpu-host` (`namespace: default`,
  `ServerSideApply: "false"` `:131`, `chart: forgejo-runner`) + the trio-
  exemption comment (client-only runner takes no ingress; proxy leg N/A by
  design, same posture as the docker twin).
- `:387-434` — the values slice. Key lines: `url: https://git.spencerslab.com`
  (`:400`, explicit pin — the r2 domain-derivation seam was adjudicated
  REDUNDANT and dropped at `029d04eae`; the chart's per-slice `runner.url`
  key is the surviving pattern), `backend: host` (`:401`),
  **`labels: ["cf-host:host"]` (`:404`)**. Docker-only null-outs per the chart
  contract: **`dind: null`** (`:409`, initContainers),
  **`DOCKER_HOST: null`** (`:425`, env), **`socket: null`** (`:434`,
  persistence); VCT list wholesale-replaced by one 20Gi ReadWriteOnce `data`
  → `/data` (`:416-421`, no storageClass override — gpu default is
  local-path); image `ghcr.io/ownyourio/forgejo-host-runner` **`tag: main`** +
  `pullPolicy: Always` (`:430-432`, rolling is the designed shape).

**custom-values/gpu/prod-values.yaml** `:120-133` — top-level
`forgejo-runner-gpu-host.bitwardenIds.runner-token: 22a71ee4-1b7e-4ad2-ad5c-b4f80175a400`
(`:133`) — byte-identical value to the docker twin's line (`:118`): the SAME
ActionRunner record, owner-ruled 2026-11-23/24, with the fleet-scale WATCH
comment inlined (daemon #11 on one row; last-Declare-wins `agent_labels`;
shared task cursor; e50650f10 is the finding that established this).

**Chart side: NOTHING in the slice** — h8 byte-pins the `charts/` diff empty
(`tests/services/gpu-forgejo-host-runner.sh:833` region, leg map `:10-35`).
Host-mode support already lives on main: `charts/forgejo-runner/values.yaml:111-114`
(null-out contract, `backend: docker` default) and
`charts/forgejo-runner/templates/secret-runner.yaml:18-50` (the null-out
fail-gate naming argo-cd#16312 + its remedies) + `:96-105` (host config
render). `containers/forgejo-host-runner/` merged on main; `:main` published
(CI run #166; ghcr manifest 200 verified 2026-11-23 per EXPLORE §above — NOT
re-probed today, UNKNOWN freshness).

**Tests**: new 1009-line `tests/services/gpu-forgejo-host-runner.sh` (legs
h1–h8; h1 asserts the charts entry incl. SSA "false" `:229-231`; h7 simulates
ArgoCD's null-stripping and demands the fail-gate fire `:608-613`, plus the
docker-path byte-identity regression gate; ACT_LABELS re-pinned to the baked
`forgejo-runner:26.11.5` quartet `:660-664`; h6 value-agnostic UUID-slot leg,
runs LAST). `tests/services/gpu-forgejo-runner.sh` `:986+` — the g7
fifth-class fence is scope-gated to fire only when the exact
`        replicas: 10` line moves, so the host slice (which carries 3 of the
4 scaffold lines) rides its own suite instead of the docker fence. **Contract
legs extend as anticipated: yes — both suites are branch-side and main hasn't
moved either file since base.**

## 4 — Ticket-folder state (there is no standalone cf-88 folder)

`glob .agents/plans/**/*cf-88*` → none; `git ls-tree` on BOTH refs → none. The
cf-88 records ride this cf-11 folder: `STATE.json` `plan_status: "complete"`,
`final_review` **APPROVED** 2026-11-24 (all legs own-hands green; TP2 model per
owner directive), and `handover_round_2026_11_30` is the freshest round record.
`cf88_followup.pending` (11-07 vintage) is superseded by the 11-23/24 reland +
`blocked[]` entries. **Open owner legs per the records**: (a) push (branch was
NEVER pushed — no remote ref, no PR; that is why the owner "didn't see the
work" — handover `root_cause_of_invisibility`), PR + merge; (b) ArgoCD sync;
(c) the shared-record Declare + label-flap WATCH; (d) site Actions seed (5
secrets + IMMICH_URL); (e) card → Review / release, Finished human-owned.
Registration scope is NOT open: ruled **org-scoped** (DECISIONS.md `:41` R3,
"the chart stays scope-agnostic; scope lives in where the owner creates the
record"; EXPLORE.md `:193`), and the reuse record inherits the docker twin's
existing scope. Shared-uuid last-Declare-wins: ruled INTENDED by the owner
2026-11-23/24 (DECISIONS.md `:58-59`) despite the 4d4474a78-era server
evidence that first ruled reuse OUT (STATE `cf88_followup.round2.ruling2`) —
the flip is owner law, watch stands. The old card-#88 plan folder lives only on
the **superseded orphan branch** `cf-88-feat-gpu-prod-forgejo-runner`
(`cd5862e81`, 2026-11-03, ~567 behind; DECISIONS 2026-11-23 item (4): "leave
for owner hygiene").

## 5 — REBASE vs MERGE recommendation

**Merge as-is (PR + owner merge-commit). Zero conflict work; no rebase needed.**
Evidence: merge-tree clean vs origin/main AND vs the ahead-of-origin local
main; recent main lands exactly this way (`72786da8e` "Merge branch
'cf-161-chore-update-radiance'", `593f759a8`, `773a8c2e8`); the branch is
freshly rebased (base ba51d9788, 11-30) and fully green at that base. A rebase
onto `6a0cf932c` would ALSO replay cleanly (main moved none of the branch's
5 other files and only foreign regions of the sixth — incl. the two
intermediate commits' now-reverted `secret-runner.yaml` touch), so if the
owner prefers a FF-shaped PR it is a ~2-minute mechanical `rebase` + suite
re-run, not a conflict session. Human minutes for conflict resolution: **0**
either way. Semantic hot spots to re-verify post-land (not conflicts, drift
sentries): h7's ACT_LABELS pins and g7's replicas-fence — both green against
current main. **Calendar-pin verdict: no drift** — the branch's 26.11.5
re-pin (`37afe5604`, suite `:660-664`) already matches main's baked labels
(`charts/forgejo-runner/values.yaml:154-158`); the slice itself pins
`forgejo-host-runner:main` (rolling, `:430-432`), so nothing in the slice
needs re-pointing. Residual risk only if main bakes 26.12.x before landing:
then re-pin the same four literals (~5 min, same shape as 37afe5604; only
h7 goes red — nothing else). **Validation gotcha (FRICTION.md `:26`, open):**
the host suite resolves its origin/main diff base from the SOURCE checkout's
local `main` ref — local main here is 6 record-commits AHEAD of origin/main
(`c1f43d68b`) — run with `GPU_HOST_RUNNER_DIFF_BASE=<true origin/main tip>`
or land first and re-verify, never trust the ambient ref.

## 6 — Post-merge checklist (distilled from the ticket's own records)

1. **Land**: owner pushes the branch (`git push -u origin
   cf-88-feat-gpu-host-runner` — push is owner-authorized, the coord grant
   denies it; handover `on_green`), opens PR, merges. (Also the owner's call
   whether to first push the 6 ahead local-main record commits; either order
   merges clean — proven.)
2. **ArgoCD sync confirmation**: gpu-appset must spawn Application
   `gpu-forgejo-runner-gpu-host` (live probe 2026-12-01: only
   `gpu-forgejo-runner-gpu` exists among the 25 Applications; no host STS —
   deployment truly pending, confirmed not assumed). Watch the first sync:
   charts entry rides `ServerSideApply: "false"` + inline `valuesObject`
   (`services/gpu/prod/templates/appset.yaml:137,:147-148`), so if the
   null-outs are lost in the K8s/Argo round-trip (argo-cd#16312) the chart
   gate REFUSES the render loudly (`charts/forgejo-runner/templates/secret-runner.yaml:50`)
   — the documented remedy sits in that same message: flip the host
   charts-entry to `ServerSideApply: "true"` or move the slice to an external
   values file. A red first sync is the designed fail-loud, not a revert
   trigger.
3. **Registration scope**: record 22a71ee4 is org-scoped per ruling (DECISIONS
   `:41`); confirm the host daemon appears in the org runner list after
   Declare (public API 401s — check in the instance UI; EXPLORE Q2 boundary).
4. **Label-flap watch** (same runner record as the docker release): the host
   daemon's Declare rewrites `agent_labels` for the WHOLE row
   (last-Declare-wins) — routing alternates between `cf-host` and the act set
   on any daemon (re)start across the fleet. Live note: docker twin shows
   **8/8** ready STS `gpu-forgejo-runner-gpu` today (4d old) vs the records'
   10-replica assumption — one owner scale act happened somewhere since 11-27;
   UNKNOWN which; fleet-watch arithmetic is 8+1 daemons on the row today.
   Post-merge watch both directions + the 06:00 cron; owner may retire the
   docker twin later (DECISIONS `:58`).
5. **Site pickup**: waiting CuratedForest.com run #239 (or the next 06:00
   schedule) should claim cf-host jobs automatically; first real runs fail
   loud on the unseeded Actions surface until the owner seeds the 5 repo
   secrets + `IMMICH_URL=https://immich.spencerslab.com` (STATE `blocked[]`,
   plan user-action 8 `:243`). UNKNOWN today whether #239 still queues
   (API boundary, 401).
6. **Card/close hygiene**: card → Review + `pipeline_release(done)` per
   handover `on_green`; in-work mark stays open until the owner declares the
   ticket complete; hygiene backlog — superseded orphan branch + worktree
   (5e680f) left for the owner.

## UNKNOWN register (honest gaps)

- Why the docker twin runs 8/8 rather than the recorded 10 (no record leg read
  a live scale; owner-side event since 11-27).
- Live board state of cards #11/#88 (not probed; records-based only).
- Queued-state of site run #239 and the live runner-record scope display on the
  infra instance (both behind the 401 auth boundary; EXPLORE Q2 precedent).
- `ghcr.io/ownyourio/forgejo-host-runner:main` freshness today (last proved
  11-23; assumed published given CI cadence).
- Whether the owner wants the 6 ahead local-main record commits pushed before
  or after the cf-88 land (both orders merge-tree-clean).
