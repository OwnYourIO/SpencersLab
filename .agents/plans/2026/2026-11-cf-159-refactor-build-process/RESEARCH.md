# RESEARCH — why job-level `uses:` renders as only [Set up job, Complete job] (cf-159, D18-4 round)

Written by `agent-research` 2026-11-28 (STORM method: live-lab probes + primary sources; source
trail `/tmp/opencode/storm-cf159/`, numbered citations `[n]` resolve in §8). Lane:
openrouter flash per D19. Feeds the owner's C07 topology decision (new push-mirrors called
workflow — acceptable UX or reshape) and reconciles the DIAGNOSE-MERGE.md §3 CONFLICT
(inline child work in the wrapper log vs the owner's 2-step UI).

## TL;DR — the answer to the owner's question

**"I'm sure it's a setting or a different call or something" — it is the second: a different
CALL SHAPE, and it is officially documented.** Forgejo ≥ v15.0.0 performs **workflow
expansion**: when a job calls a reusable workflow and *omits* `runs-on`, the SERVER splits the
called workflow into its inner jobs, which appear in the UI as **separate job rows with their
own step lists and logs** [1][2][4]. The lab's fan wrapper jobs (build-containers /
build-charts / push-coder-templates) all carry `runs-on: ubuntu-24.04`, which selects the
**legacy inline mode**: one task sent to one runner, which executes the child workflow's jobs
inside that task and merges all output into one log stream [4][11][29]. In inline mode the
wrapper job has ZERO declared steps, so the UI shows only the two pseudo-steps the server
synthesizes for a step-less task — "Set up job" (gets the entire task duration and the entire
merged log) and "Complete job" (0s) [9][27]. There is **no app.ini setting** that changes the
display (§3.5); the switch is per-job: delete the `runs-on` line from the `uses:` job.

**The work IS tracked in the parent** — answering "It'd be ok if they were tracked in the
workflow itself": in inline mode the child's every log line lives in the wrapper task's single
log (proven live: 3100 lines / 8m22s in fan #362's build-charts wrapper [29]), the wrapper's
status/duration aggregate the whole called DAG [8][27], and skipped/failed children drive
`needs:` gates downstream [8]. What is NOT tracked is the child's per-step *structure* — it
exists only as `⭐ Run Main <step>` text lines, not UI step rows, and there is **no separate
child run row** (unlike GitHub; zero `workflow_call` runs exist in the lab's entire 388-run
history [25][30]). Expansion restores the per-step/per-job structure; inline never had it.

Ranked options for the lab (detail §5):

| # | Option | Verdict |
|---|--------|---------|
| A | **Drop `runs-on:` from the `uses:` wrapper jobs** (main-sync + the new C07 push-mirrors call job) | Recommended for C07 — the documented default shape [1][2]; per-job rows + logs; one-line-per-job change; caveats in §4.3 |
| B | Keep inline, document as platform shape | Acceptable status quo — work/status IS tracked (above); runbook note already written in DIAGNOSE-MERGE §8-P1 |
| C | Step-level composite actions (`action.yml`) | Supported locally, but steps land in ONE job's log under the single composite step row — no per-job structure; wrong tool for a multi-job DAG (§3.4) |
| D | Flatten to one big workflow with `needs:` | Fully visible steps, zero indirection; ~1.3k-line file, loses dispatch-reusability; last resort |

Evidence strengths: UI mechanism + call-shape gate = HIGH (source code of the exact shipped
tag v15.0.10 + live probes). Expanded-mode UI shape on THIS instance = HIGH-MED (source +
official docs + e2e spec; lab A/B not yet run — §6 tests). Skipped-job output semantics under
expansion = MED (code-read, GitHub-like empty expected; lab test §6 T4 settles it).

## 1. What `uses:` does at the architecture level (Q1)

**Server-side, Forgejo ≥15 has TWO execution shapes for a job-level `uses:`** [4][5]:

- **Expanded (recommended default)**: at run creation the server parses the called workflow
  (via the runner library's `jobparser`), and inserts each inner job as its own `ActionRunJob`
  row **in the SAME run** — plus a synthetic *outer* job that completes when its inners do
  (`tryHandleWorkflowCallOuterJob`, `IsWorkflowCallInnerJob/OuterJob`) [7][8]. Inner jobs run
  on their own `runs-on` labels, on any matching runner, with their own logs/step rows. The
  caller's `needs:` on the wrapper still resolves — to the outer job — and the outer's status
  aggregates the children; `on.workflow_call.outputs` are evaluated SERVER-side from the inner
  jobs' recorded outputs [8]. Gate: `expandForJob = len(job.RunsOn()) == 0` — "if the job has
  defined `runs-on` labels, then we will not expand them — this maintains the legacy behaviour
  from before reusable workflow expansion" [4]. Cross-instance callers
  (`uses: https://host/org/repo/...`/private repos) can't expand → auto-fallback to inline
  [1][2]; matrix-on-the-caller can't distinguish inner jobs pre-namespaces [12; server issue
  #14139 line]. v15.0.10 = runner module **v12** (no namespaces): inner JobIDs are
  dot-qualified `build-charts.changes`, display NAMES stay the callee's job names [12][22];
  namespaces arrived with runner v13 / server v17 [34-mapping: PR #13763 milestone v17.0.0].
- **Inline / legacy (what the lab runs today)**: the wrapper job itself becomes one task; the
  runner's reusable-workflow executor (kept in source, commented **"Obsolete, but not
  deprecated"** — active precisely when the server declines to expand) checks out the repo
  once more, reads the called workflow file, and runs its whole job DAG inside that task —
  per-child containers, one merged log — exactly what nektos/act (the lineage root) does [11][14][15].

**No separate run row is ever created for the called workflow** — not in either mode. Live:
run 383 = fan #362 has exactly 7 jobs (ids 1249–1255) under ONE run [26]; the 388-run list
contains zero `workflow_call` triggers; the only standalone build-charts run (#322) predates
C15's conversion of it to call-only, and every called-workflow row that does exist
(coder-template-push #365/#370, build-containers #372, builder-bootstrap) has
`trigger_event = workflow_dispatch`, i.e. manual runs [25][30]. So there is no GitHub-style
"Called from" child run to look for: the Forgejo Actions run-list filter offers only the
caller's workflow files. **GitHub contrast** [23]: GitHub creates a hidden child run AND
renders the callee's steps inline in the caller job UI, with "called from" lineage — Forgejo
reached equivalent visibility differently (same-run expanded job rows), and only ≥15 with the
runs-on condition met.

**UI step-list mechanism (why exactly 2 rows)**: `ActionTaskStep` rows are created ONLY from
the job's DECLARED steps (`NewTaskForJob`, models/actions/task.go v15.0.10:414–428) — a
wrapper job has none → zero rows; the view layer then renders "steps with Set up job and
Complete job" around them, and for an empty-steps task
(`fullStepsOfEmptySteps`, modules/actions/task_state.go v15.0.10:93–107) the synthetic "Set up
job" receives `LogLength = task.LogLength` (the WHOLE task log) and `Started…Stopped` (the
WHOLE duration); "Complete job" gets 0s. That is fans #362/#364/#366/#367's constant 2-step
shape, to the line [9][10][27].

## 2. act_runner 13.x behavior for job-level uses (Q2)

- The inline executor lives in the RUNNER binary module (`act/runner/reusable_workflow.go`,
  v13.2.0 tag = lab binary): retained "for three cases: `forgejo-runner exec`; the Expand*
  methods returning `ErrUnsupportedReusableWorkflowFetch`; older Forgejo instances" [11].
  With a server ≥15 and a wrapper carrying `runs-on`, the server's fetcher deliberately returns
  exactly that error → the runner's inline path is the live code path on this fleet [4][11].
- Inline = monolith: child jobs execute sequentially/parallel inside the wrapper task (observed
  per-child `docker create` + `Cleaning up network for job changes`, and release +
  forgejo-publish containers starting simultaneously in #362) [29]; one task occupies one
  runner slot for the whole 8m22s; child jobs cannot spread across runners.
- Runner-side expression/context quirks observed by DIAGNOSE-MERGE (skipped-job output
  literal-leak → P2; misleading "Skipping job … due to" for needs-skips; event context
  inconsistency → F3) are properties of THIS path — the legacy act-style runtime, whose
  reusable-workflow support upstream nektos/act still treats as incomplete (job-level local
  relative `uses:` fails upstream schema validation as of issue #5992, 2026-01) [14][15].
  Under expansion the same expressions are resolved by the SERVER (run-creation parse +
  job-emitter re-parse), a different implementation of the same jobparser library [5][8].
- Runner v13.2.2 (2026-11-19) fixed "isolate cache writes of pull-request-triggered reusable
  workflows" [21] — lab on 13.2.0; only matters for PR-triggered call shapes (not the fan's
  push shape), but a reason to pin ≥13.2.2 when adopting.

## 3. Divergences, alternatives, settings (Q3–Q4)

**3.1 Gitea vs Forgejo [13][19]**: expansion is Forgejo work (author mfenniak, issue #9768 →
PR #10525, milestone **v15.0.0**, 2025-12-24). Gitea's main independently grew its own
server-side expansion (`expandReusableWorkflowCaller`, `is_expanded` claim, depth/job caps)
beginning PR #37478 (2026-05-30) — different implementation (runtime one-level expansion,
parent-job chain), same direction. Gitea releases ≤1.25 and any pre-15 Forgejo = inline-only.
So "Forgejo evidently differs" is true but dated: current upstreams both converge on server
expansion; GitHub remains distinct (child-run model).

**3.2 The deferred UI affordances** [18]: Forgejo's expanded UI is FLAT (inner jobs are sibling
rows, no indentation/nesting, no "Called from" text). Tree/indent view was explicitly deferred
("may be put off to the future"). Depth limit: recursion tracking exists (fork-bomb guards) [12].

**3.3 Composite actions (step-level `uses:`)** [3][16]: Forgejo supports `runs.using:
composite` actions, including local (`./dir`) actions (documented in v15.0 line;
`action_composite.go` in runner v12/v13). Rendering: the composite runs inside the PARENT
job's task under its single declared step row — sub-steps appear in the log, not as separate
step rows, and everything still shares one container/one job. Good for factoring a repeated
STEP SEQUENCE (e.g. the marker/detect pair, the repo-add block) into a named inline block; it
cannot replace the builders (needs DAG, matrix, per-job runs-on/guards, outputs-as-needs all
need job scope).

**3.4 `jobs.<id>.container` trap**: the reference documents `container:` as an OBJECT
(image/entrypoint/…) [3-ref §container]. Do NOT emulate "no runs-on" with
`runs-on: <image-name>` (a GitHub idiom Forgejo never had): it parses as a label, is schema-
invalid, and would silently mis-schedule + still disable expansion. Omitting the key entirely
is the trigger [4][5].

**3.5 app.ini**: enumerated `[actions]` in the shipped options list — ENABLED,
DEFAULT_ACTIONS_URL, retention/timeout knobs, SKIP_WORKFLOW_STRINGS, LIMIT_DISPATCH_INPUTS,
CONCURRENCY_GROUP_QUEUE_ENABLED, OIDC, storage. **Nothing touching reusable-workflow display
or expansion** [32]. There is no opt-out flag on v15 (the issue discussion considered one;
the shipped design is: opt-out per job via `runs-on`) [18 comments 2025-12-15/16].

## 4. Consequences for THIS lab

**4.1 Reconciliation of the #362 CONFLICT (Q6)** — resolved, no contradiction remains: both
observations are the same task's two views. The scout fetched the task LOG (one stream, all
inline child output — `fullStepsOfEmptySteps` gives "Set up job" the full `LogLength`); the
owner sees the step LIST (synthesized 2 rows, because child steps are never recorded as
`ActionTaskStep` rows in inline mode) [9][10][27][29]. Verdict: **the WORK and STATUS are
tracked in the parent; the STEP STRUCTURE is not** (inline mode only). DIAGNOSE-MERGE's P1
verdict stands, upgraded: the 2-step shape is a *chosen* mode, not the platform's only shape.

**4.2 Interaction with P2/F3 (already-fixed classes)** [8][16][17]:
- The `advance-marker` `needs:`-chain keeps working in expanded mode (wrapper outer job
  aggregates children; outputs evaluated server-side) — but the **skipped-bump output value
  becomes whatever the SERVER-side `EvaluateWorkflowCallOutputs` yields for a needs-skipped
  job** instead of act's literal leak. Code-read says empty-string (needs-results map with
  nil outputs → interpolate nil → ''), i.e. the D54 "else the event sha" semantics the design
  always assumed. If true (test T4), expansion ALSO structurally defuses the F1/P2 class on
  the fan path — the C05 F3 sanitizer belt should still stay (it guards the inline path and
  any future context leaks).
- F3 event_name inconsistency: in EXPANDED mode `github.event_name` for inner jobs is
  **deterministically `workflow_call`** (server sets it so inputs resolve) [31][16] — the
  marker step's `workflow_call` branch would fire consistently (the #366/#367 marker-anchor
  bypass class disappears). Upstream runner #1496 (open) documents the flip side: inside a
  called workflow you cannot see the OUTER event — pass it as an input instead (the same
  advice fits D18-3's select-input design: make the fan pass `event:`/`select:` inputs
  explicitly rather than reading `forgejo.event_name`). Related closed server issue #14585
  shows a caller `if: github.event_name == ...` on a called job silently skipping children
  in the inline era — guards using `vars.ROLE` (the lab's shape) are unaffected.
- The "Set up job"-attributed duration artifact (§1) was why #362's wrapper looked 8m22s for
  "2 empty steps": no lost time, just attribution.

**4.3 Costs/risks of switching the fan to expanded mode** (the honest counterweights):
- Runner-slot math: the fan's builders become 10 schedulable jobs (5+3+2) instead of 3
  monoliths — better parallelism across the 10-runner pools, but a no-op fan now consumes
  several short slots; queue stalls if pools saturate (EXPLORE §3.2 dev capacity issue is
  relevant).
- The called workflows' OWN top-level `concurrency:` blocks stop applying inside the fan in
  BOTH modes (they're run-scoped; the fan is the run — in inline mode they were never a run
  either) — expansion changes nothing here, but worth a one-time check (T5): the builders'
  cancel-in-progress protection only guards their standalone dispatch runs, same as today.
- Flat sibling rows named `changes/test-build/bump/release/forgejo-publish/detect-changes/
  build-release/…` mix into the fan's own job list; two callees sharing job names collide
  VISUALLY (ids stay distinct `caller.inner` under v15 dot-qualify [12]). Cheap fix: give
  every called-workflow job a unique `name:` prefix ("charts: bump", "containers: release")
  — recommended regardless, also improves the e2e-style discoverability.
- Pre-15 semantics anywhere the fleet lags (the dev instance runs the same charts — both
  instances 15.x per the lab layout; verify version on dev too, T0).

## 5. Verdict ranking (Q5)

1. **(a)+(b) combined — "by design, and the switch is the call shape"**: inline 2-step is the
   documented legacy behavior triggered by `runs-on` + `uses:` on the same job; drop
   `runs-on` → expanded, per-job rows/logs/outputs, server-side expression resolution. Highest
   fit: matches the docs' recommendation, the lab's D18-2 topology wish (dedicated called
   workflows), AND likely removes the P2/F3 expression-quirk class from the fan path (§4.2).
2. **Keep inline + runbook** (status quo): zero change; owner must accept no per-step
   structure in the fan UI.
3. **Composite step-actions**: complementary, not a replacement (§3.3) — candidate for the
   repo-add/detect blocks inside either shape.
4. **One-workflow flattening**: visibility maximal, structure/maintenance worst; rejected.
5. There is NO setting/version flag to name (§3.5) — "a setting" is disproven; "a different
   call" is the answer.

## 6. TEST-ON-THE-LAB (cheap discriminators, ordered)

- **T0** (done): version + shape probes already ran — `GET /api/v1/version` = 15.0.10; run 383
  job rows 1249–1255 single run; wrapper steps [Set up job 8m22s | Complete job 0s]; wrapper
  `/logs` = full inline child log; zero `workflow_call` runs in the history. Dev instance
  (`git.scifi.farm`) version check pending (same curl).
- **T1 — the decisive A/B (scratch repo or throwaway branch, 1 push)**: caller
  `job:{ needs: x, uses: ./.forgejo/workflows/callee.yaml, secrets: inherit }` with NO
  `runs-on` (runner label must exist for the CALLEE's jobs — reuse `ubuntu-24.04`), callee
  with two chained jobs + one output. Expect in the SAME run: rows `caller` (aggregating) +
  both callee jobs with their own step lists/logs. Push twice — second push: same rows minus
  the monolith. Re-add `runs-on: ubuntu-24.04` to the caller, push → exactly the lab's
  2-step/merged-log shape. This converts every "MED" above into lab truth.
- **T2**: run-list workflow filter on the scratch repo — confirm NO child-run rows appear in
  expanded mode either (the child lives in the parent run, not GitHub-style).
- **T3**: caller `if: contains(vars.ROLE,'prod') || …` + callee guard divergence — confirm the
  caller's `if:` is copied onto inner jobs (each inner shows skipped/passed individually [12]).
- **T4 — P2 class probe**: caller consumes `needs.caller.outputs.k` where the callee's
  producing job is needs-SKIPPED; assert the consumer sees EMPTY (fallback works), not the
  `${{ … }}` literal. Determines whether expansion subsumes F1/F3 on the fan path.
- **T5**: dispatch the callee standalone WHILE its fan is running (if a future shape allows) —
  concurrency-block behavior note only.
- No pod-exec needed anywhere; all HTTP + one throwaway repo.

## 7. Open questions (for coord/human)

1. C07 ruling: adopt expansion (drop `runs-on` on the builders' wrappers + the new
   push-mirrors call job) as part of C07, or land C07 inline-shaped and flip later? (Research
   recommends adopting — it's the documented default and probably removes the P2/F3 class —
   but it changes runner-slot behavior under the known dev-capacity issue, EXPLORE §3.2.)
2. If adopting: also add unique `name:`s to every called-workflow job (visual collision, §4.3)
   and pass the event as a `select`-style input rather than reading `forgejo.event_name`
   inside callees (upstream 1496 workaround, §4.2)?
3. F3 record: expansion makes the inline-mode event_name inconsistency MOOT for the fan
   (jobs stop executing inline) — fold that into the C07 rationale instead of a separate
   follow-up card?
4. Runner pin: bump runner to ≥13.2.2 with/after adoption (cache-isolation fix for
   PR-triggered reusable workflows, [21])?

## 8. Sources

[1] Forgejo Actions reference, `jobs.<job_id>.uses` — workflow expansion + runs-on recommendation
    + external-instance auto-disable — https://forgejo.org/docs/latest/user/actions/reference/
[2] Same text on the lab's LTS docs line — https://forgejo.org/docs/v15.0/user/actions/reference/
[3] `jobs.<job_id>.container` object shape (runs-on≠image trap) — reference, same URL
[4] Server `services/actions/reusable_workflows.go` (`expandForJob`; fetched AT tag v15.0.10:
    identical gate, runner/v12 imports) — https://codeberg.org/forgejo/forgejo/src/tag/v15.0.10/services/actions/reusable_workflows.go
[5] Server `services/actions/workflows.go` (:178–195) + `notifier_helper.go` (:424–447 at
    v15.0.10) — Expand* fetchers wired into event + dispatch paths — same repo
[6] Server `models/actions/run.go` `InsertRun` — run row vs jobs
[7] Server `models/actions/run_job.go` — `IsWorkflowCallInnerJob`/`IsWorkflowCallOuterJob`,
    `WorkflowCallParent/ID`, `JobNamespace` (dev; v15 = qualified ids instead)
[8] Server `services/actions/job_emitter.go` (:211–233, :646–695) — outer-job completion,
    server-side `EvaluateWorkflowCallOutputs`, needs-skip→success/skip/failure propagation
[9] Server `modules/actions/task_state.go` (:11–16, :93–107 at v15.0.10) — "Set up job"/
    "Complete job" synthesis + full-LogLength attribution
[10] Server `routers/web/repo/actions/view.go` (:386–460) + `models/actions/task.go`
    (:414–428 at v15.0.10) — step rows from declared steps only; logCursors slicing
[11] Runner v13.2.0 `act/runner/reusable_workflow.go` header comment ("Obsolete, but not
     deprecated", the three live cases) — https://code.forgejo.org/forgejo/runner/src/tag/v13.2.0/act/runner/reusable_workflow.go
[12] Runner `act/jobparser/` (v12.4.0 + main) — inner id `caller.inner`, needs/if rewriting,
     `migrateReusableWorkflowOutputs`, `EnableNamespaces` (main=v17 era), recursion-depth guards
[13] Gitea main `services/actions/reusable_workflow.go` (own expansion; PR #37478 lineage
     2026-05-30, active through 2026-11) — https://github.com/go-gitea/gitea
[14] nektos/act issue #5992 (OPEN 2026-01-13) — upstream act rejects job-level relative `uses:`
     — https://github.com/nektos/act/issues/5992
[15] nektos/act `pkg/runner/reusable_workflow.go` — inline-executor lineage root
[16] forgejo/runner issue **1496 (OPEN, 2026-04-24)** — "forgejo.event_name in expanded
     reusable workflows is always workflow_call"; input-passing workaround —
     https://code.forgejo.org/forgejo/runner/issues/1496
[17] Server issue #14585 (closed dup→1496) — full root-cause writeup incl.
     `generateGiteaContext` EventName override; caller `if:`-on-event_name silent-skip class
[18] Server issue **#9768** (2025-10-20 → closed 2025-12-24 by #10525) — the owner's exact
     complaint upstream; tracking comment 8828016 (full PR matrix: #1209–#1252 runner,
     #10525/#10578/#10614/#10627/#10647/#10666 server); deferred: indented sub-job UI
[19] PR #10525 — milestone **Forgejo v15.0.0**, merged 2025-12-24
[20] Releases: v15.0.0 2026-04-16 … v15.0.10 2026-10-12 (lab) … v15.0.12 2026-11-18
[21] Runner releases v13.2.2 (2026-11-19; PR 1793 PR-reusable cache isolation); lab = v13.2.0
     (banner in [29])
[22] e2e `example-workflow-call-expansion` test.yml (`layer-1: uses:` with no runs-on) +
     Playwright spec asserting separate rows `layer-1`, `callee-1..4` —
     https://code.forgejo.org/forgejo/end-to-end/src/branch/main/actions/example-workflow-call-expansion
[23] GitHub docs — reusing workflow configurations (inline caller rendering; child-run model)
[24] LIVE `https://git.spencerslab.com/api/v1/version` = `15.0.10+gitea-1.22.0`
[25] LIVE runs API (388): no workflow_call trigger rows (this session, runs.json/runs200.json)
[26] LIVE run page `…/actions/runs/362/jobs/0/attempt/2` → embedded jobs JSON: 7 rows,
     ids 1249–1255, one run (this session)
[27] LIVE `…/runs/362/jobs/3/attempt/2` (+/2): currentJob.steps = [Set up job 8m22s | Complete
     job 0s] / [6m19s | 0s]; attempts 1/2 present
[28] LIVE `…/runs/362/jobs/3/attempt/2/logs`: 3,100 lines; "Runner … (version:v13.2.0) received
     task 794 of job build-charts, triggered by event: push"; "Cleaning up network for job
     changes"; per-child `⭐ Run Main <step>` blocks; release+forgejo-publish containers
     interleaved (this session; scout-fetched logs in DIAGNOSE-MERGE §3 corroborate)
[29] = [28] lineage note: inline executor = [11]; mechanism link [4]+[9]
[30] LIVE runs 386/391/393/354 detail: trigger_event workflow_dispatch (NOT fan children)
[31] Server `services/actions/context.go` :87–94 at v15.0.10 — EventName="workflow_call" for
     expanded inner jobs
[32] `custom/conf/app.example.ini` [actions] — no display/expansion setting exists
[33] DIAGNOSE-MERGE.md (this folder) — fans #362/#364/#366/#367 ground truth being reconciled
[34] Mapping commits: 71623b1ab (2025-12-24 expansion), 01abf9aa7 (2026-08-04 runner v13 →
     namespaces, milestone v17.0.0), 4eb686dcb (2026-08-07 >4KiB reader-leak fix, v17.0.0)

## Reliability notes (peer review)

- HIGH: §1/§4.1 UI mechanism (v15.0.10-tagged source + live probes triangulate exactly);
  the runs-on gate (source + docs + e2e); "no child run rows / no Called-from" (code + 388-run
  API sweep); upstream timeline (PRs/milestones/tag histories).
- MED-HIGH: expanded-mode display shape on THIS instance (v15.0.10 dot-qualified ids +
  plain names) — inferred from runner v12 code + e2e spec (written 2026-04-08 against the
  v15 line); not observed live in the lab. T1 settles it.
- MED: §4.2 skipped-job output → empty-string under expansion (code-read of
  EvaluateWorkflowCallOutputs/interpreter; no doc states it). T4 settles it.
- Weak points / what would falsify: a v15.0.x backport disabling expansion (none found in
  release notes; the >4KiB panic fix stayed v17 — a v15-specific expansion panic is
  implausible since the panic was introduced by the v17-era enforcement). A hidden UI flag
  (none in options.ini; none in the issue thread). If T1's inner jobs FAIL to schedule
  (runner-label mismatch), §5-1 needs the runs-on-on-callee precondition checked first.
- Blind spot found: no source documents callee-`concurrency` behavior either way (asserted
  inert-in-both-modes by architecture; T5 + code [12 SingleWorkflow carries no concurrency]).
- Perspective balance: heaviest weight = platform-architecture lens (correct for this
  question); topology-designer lens contributed the C07 cost analysis; upstream-divergence
  lens kept the Gitea/nektos claims from overclaiming Forgejo uniqueness ("both forks moved
  to expansion in 2026 — only the lab's call shape stayed legacy").

## R7 — dind daemon-stall prevention (2026-12-02)

**Method.** STORM round on five lenses (moby daemon internals, act_runner, dind-k8s operator, observability,
reliability) over live web sources; answers the D57 Track-1 questions. Frozen facts D55–D58 stand; nothing
earlier in this file is re-litigated.

**TL;DR**
- Two documented 29.x wedge classes match Symptom A. moby#54017 is a **29.9.2-specific** daemon-wide
  API stall **fixed in 29.9.3** → a version bump is directly indicated. moby#53614 is an **unfixed**
  per-container exec-attach wedge whose code predates 29 → no downgrade escapes it.
- Job-level `timeout-minutes` is enforced on our runner line (no-op until forgejo/runner!982, merged
  2025-09-11) and a timeout aborts in-flight Docker API calls — a minutes-scale fail-fast usable TODAY.
- dockerd at INFO is near-silent at runtime: the all-zero `kubectl logs -c dind` is the NORMAL state
  (D58 discriminator answered) — `--debug` is a prerequisite to ever catch a wedge in logs.
- A `docker version` RPC liveness probe (D56 lever) catches the #54017 class but is BLIND to the
  #53614 class (daemon-level endpoints stay healthy there). Keep it, with that caveat.
- Node cgroup v2 + privileged dind puts nested containers outside the pod cgroup (docker-library!587) — if the gpu
  node is v2, D56's "45 MB of 4 Gi" undercounts real usage.

### Q1 — Known 29.x exec-hang / daemon-wedge issues; is 29.9.2 bad; pin?

- **moby#53614 — exec exit-handler wedge (OPEN, fix PRs #53636/#53813 unmerged as of today).** [1]
  A client attached to an exec stops draining; the exec's exit handler blocks forever in
  `unbuffered.Clean()`; libcontainerd serializes events per container ID → **every later `docker exec`
  into that container hangs** (`POST /exec/{id}/start` never returns) while `ps/inspect/logs/stats`
  and all other containers stay healthy; recovery only when the stuck client goes away. Repro on
  29.8.0; the `unbuffered` code unchanged since ~2019 → same defect on 27.x/28.x. Closest signature
  match to Symptom A (daemon alive, socket present, next step's exec never starts; a retry with a
  FRESH job container is instant — [1] matrix: exec=rc124, ps/inspect=0.11s).
- **moby#54017 — daemon-wide API stall, 29.9.2-specific (CLOSED, fixed 29.9.3).** [2][3] On
  29.9.2 + containerd 2.4.2, `/version`, `/info`, `/containers/json`, `/images/json` stop answering
  30 min–hours after boot; `/_ping` answers; goroutine dump shows 14,712 `images.Get` calls parked in
  grpc `waitOnHeader`; containerd itself healthy. Root cause grpc-level → fix = vendor grpc v1.85.0,
  released in **29.9.3 (2026-11-03, "Fix the daemon hanging on container, image, and system API
  requests under load")**. [3] Our `docker:29.9.2-dind` (2026-10-20) is exactly the known-bad point.
- **moby#53189** — zombie `containerd-shim` (alive, futex-stuck) blocks all API calls to the affected
  containers; daemon accumulates blocked goroutines (open; containerd#13849). [4]
- **moby/buildkit#7409** — dockerd 29.9.2 permanent CPU spin after a buildkit session healthcheck
  fails fatally; only a daemon restart clears it (open; 29.9.2-specific). [5] Relevant because our
  dind build lanes run BuildKit sessions through this dockerd.
- History for contrast: **moby#45595** many-parallel-exec seconds-stall fixed via containerd 1.7.15 [6];
  **moby#41093** exec→shim hang era-2020 [7].
- The **CNID stall / "failed to start watch"** leads: no matching known-issue family surfaced for any
  modern moby line; closest artifact is libnetwork#1113 (2016 — daemon threads stuck in container
  netns → network errors, not exec stalls). [23] The exec-attach path is unix-socket → dockerd →
  containerd fifo; libnetwork/CNID is not in it [1] — see also Q3/mtu.
- **Verdict:** 29.9.2 IS on a known-bad line for the stall class fixed in 29.9.3 → pin
  `docker:29.9.3-dind` (or newer). 29.x fresh installs default to the containerd image store [21][22]
  (unless dockerd args override) — the exact surface #54017 wedged. No version-pin helps #53614.

### Q2 — act_runner 13.x hanging steps + timeout surface

- `jobs.<id>.timeout-minutes` was a **no-op ≤ runner v11** — confirmed "currently a noop" in
  forgejo/runner#979 [9]; **fixed by forgejo/runner!982 merged 2025-09-11** [10] → enforced on our
  13.2.0. Step-level `timeout-minutes` works and is documented [12].
- Enforcement = `context.WithTimeout` wrapping step and job executors (`act/runner/step.go`,
  `run_context.go`) [11].
- **A stalled exec IS killed by it:** the deadline cancels the ctx and in-flight Docker client calls
  on it abort — #1715's own log proves the abort (`GetContainerArchive … context deadline exceeded`)
  [11]. Side effect of that same bug: on a timeout-kill the post-step file-command reads share the
  dead ctx, so the step's GITHUB_ENV/OUTPUT/STATE/SUMMARY writes are dropped.
- Defaults when unset: **~3 h**, not 30 m (server-side job stop [13]; runner `config.yaml` timeout
  key [25]). D55's "30 m runner timeout" is an instance setting, not the upstream default.

### Q3 — Configuration-level preventions (evidence)

- **`dockerd --debug`: diagnosis, not prevention.** API calls + container/exec lifecycle are logged
  ONLY at debug (docs' own example line `level=debug msg="Calling POST …/start"`; attach begin/end at
  debug) [16]; debug = "every API call and every container lifecycle event", CIS keeps prod at info
  [17]. Volume is bounded by kubelet rotation (10 Mi × 5 default), BUT **`kubectl logs` shows only the
  newest file** [18] — a debug wedge window rotates away fast: raise dind containerLogMaxSize or pull
  promptly. Caveat: debug writes API request bodies/env/registry-auth into logs — secrets risk in CI [17].
- **json-file unbounded:** default log driver json-file [14], no size cap → nested build containers
  grow /var/lib/docker forever (D55: no prune). Act STEP output does NOT go through json-file (it is
  the exec attach stream) [1]; the log-flood stall class is the attach-backpressure class
  (#41827/#53614, bytespipe 1 MiB block threshold) [8][1] — so log volume matters mainly as the
  #53614 trigger, and `log-opt max-size`/prune is hygiene, not the fix.
- **live-restore: no benefit here.** Default off [1]; a kubelet restart of the sidecar is a NEW
  container — nested containers die regardless. Only helps in-place daemon restarts.
- **`--mtu=1450`: no interaction with exec attach — confirmed.** `--mtu` sizes the CNID-created
  bridge networks [14]; attach never touches that path [1]. Keep it for flannel hygiene.
- **dind on k8s/cgroup v2:** privileged pods get the NODE ROOT cgroup namespace (containerd CRI skips
  it per KEP-2254) → nested containers run in `/docker/<id>` outside the pod cgroup: pod limits and
  `kubectl top`/cadvisor miss them [19][20]. If gpu node = v2, D56's memory/throttle evidence is
  blind to nested usage (does not resurrect the OOM theory — nested CPU/mem escape is unmeasured, not
  proven involved). docker-library image PR #587 (2026-09) runs dockerd in its own cgroup ns.
- **docker:29.x-dind + k3s 1.36 combo:** no combo-specific reports found (only the general dind-k8s
  classes above).

### Q4 — Capture during a LIVE wedge (root-cause kit)

1. `kill -USR1 $(pidof dockerd)` in the dind container → full goroutine dump into the daemon log;
   safe on a wedged daemon (explicitly documented; #54017's reporter used exactly this) [15][2].
   pprof over the unix socket additionally needs debug mode [5][17].
2. Endpoint differential: `curl -m5 --unix-socket /var/run/docker.sock http://x/` on `_ping`,`/version`,`/info`,`/containers/json`.
   `/ping` ok + `/version` hang → **#54017**; all ok but exec into the job container hangs → **#53614**; one container's
   calls hang while a fresh test container works → **#53189** [2][1][4].
3. `docker system events --since …` + `docker inspect <jobcontainer>` — do `exec_create/exec_start`
   arrive, does the exec ever report ExitCode [1].
4. Node correlation for the window: kubelet journal, `dmesg` hung_task lines, shim process state
   inside the dind ps tree (`containerd-shim` futex-stuck with no children = #53189) [4].
5. **Does 29.x log exec lifecycle at INFO? NO — zero is normal.** INFO carries startup/signals/errors
   only; API calls and lifecycle are debug [16][17]. Pods booted 12:30Z, so `--since-time=14:00Z`
   shows nothing on a healthy quiet daemon → D58 reading A ("modern moby genuinely quiet at INFO")
   is the supported answer; a `--tail=-1 | wc -l` check confirms boot lines exist. Consequence:
   **ship `--debug` (P3) before the next incident or the capture kit has nothing to capture.**

### Q5 — Fail-fast: kill a stalled step in minutes

- **Today on 13.2.0, `timeout-minutes` (job- and step-level) is the working lever** [10][11][12]:
  step-level `timeout-minutes: 3` on trivial steps (the #435 diag step = two echoes, 8 s healthy)
  bounds the wedge to 3 min; job-level on the lanes bounds the blast radius overall.
- Sizing vs legit ~10-min builds: build jobs' job-level **p95×~1.5** (20–30 min — the observed 13m24s legit
  coder-workspace build [#422 fact]); TIGHT budgets on step-level for cheap steps only. False-positive cost = #1715
  side effect (killed step's env/output lost) — a real reason not to sit timeouts razor-close to legit durations.
- Runner `timeout` / server default (3 h) [13][25] stay as the outer net only. The liveness probe
  (P5) converts daemon-wide wedges into ~90 s kubelet restarts but is blind to per-container wedges.

### Prevention candidate list

| # | Candidate | Evidence class | Confidence | What confirms / refutes it here |
|---|-----------|----------------|------------|----------------------------------|
| P1 | Bump dind `docker:29.9.2-dind` → `29.9.3-dind`+ | version-pin (known issue #54017 fixed in 29.9.3) | High | Confirms: wedge dump shows `images.Get` parked `waitOnHeader` / `/version` hangs; no recurrence post-bump. Refutes: next dump matches #53614 signature instead |
| P2 | `timeout-minutes`: job per lane (p95×1.5) + step 3–5 on cheap steps | config (enforced since runner!982; ctx-abort proven) | High | Confirms: a wedged step dies at the limit with `context deadline exceeded`. Refutes: step survives the limit ⇒ enforcement broken on 13.2.0 |
| P3 | dockerd `--debug` + larger kubelet containerLogMaxSize for dind | config (diagnosis prerequisite; INFO is silent) | High | Confirms itself: next wedge leaves an API-level trail + dump has somewhere to land. Watch: request bodies w/ secrets in logs |
| P4 | Incident capture runbook (SIGUSR1, socket endpoint differential, events, kubelet/dmesg) | procedure (documented SIGUSR1; class signatures) | High | Confirms itself by naming the class on the next incident; without it every incident stays blind (Loki gap) |
| P5 | `docker version` exec liveness probe (D56 lever) | config; covers #54017/#53189 only | Medium | Confirms: probe goes red during a daemon-wide wedge → auto-restart ≤~2 min. Blind if our class is per-container #53614 |
| P6 | Verify/adopt dind cgroup-ns fix (docker-library!587); check node cgroup v1/v2 | config + version | Medium | Confirms: on v2 today, `/proc/1/cgroup` root + nested usage missing from pod metrics; fixed image moves nested procs under the pod cgroup |
| P7 | json-file `max-size`/max-file + periodic `docker system prune` in dind | config hygiene | Low-Med | Disk pressure already ruled out (D56); bounds growth only |
| P8 | Downgrade to 27.x/28.x | version-pin | Low — REFUTED | #53614 mechanism predates 29 (unbuffered unchanged since 2019); #54017 is 29.9-only → bump forward, not back |

**Reliability notes.** 5/5: 29.9.2 known-bad + 29.9.3 fixes it [2][3]. 4/5: 13.2.0 enforces
timeout-minutes (PR merged 2025-09 + demonstrated on 13.0.0; not lab-tested here — the C14a-style
probe pattern would settle it). 3/5: which class Symptom A actually was — #53614 fits the zero-log
idle-daemon shape better (no `failed to resolve container image` storm [2] on our pods), #54017 fits
the timing shape; the Q4 differential settles it on the next occurrence. Weakest claim: cgroup-ns
metric-blindness (depends on v2, unverified). Open: (a) does our 29.9.2-dind build include
docker-library!587; (b) gpu node cgroup version; (c) which step streamed big output right before the
#435 wedge (arms the #53614 trigger); (d) does `docker rm -f` complete on a #53614-wedged container
(untested upstream — matters for runner cleanup after a timeout abort).

**Sources (R7, read 2026-12-02).** [1] github.com/moby/moby/issues/53614 · [2] github.com/moby/moby/issues/54017 · [3] docs.docker.com/engine/release-notes/29 ·
[4] github.com/moby/moby/issues/53189 · [5] github.com/moby/buildkit/issues/7409 · [6] github.com/moby/moby/issues/45595 ·
[7] github.com/moby/moby/issues/41093 · [8] github.com/moby/moby/issues/41827 · [9] code.forgejo.org/forgejo/runner/issues/979 ·
[10] code.forgejo.org/forgejo/runner/pulls/982 · [11] code.forgejo.org/forgejo/runner/issues/1715 · [12] forgejo.org/docs/latest/user/actions/reference/ ·
[13] github.com/go-gitea/gitea/issues/30161 · [14] docs.docker.com/engine/reference/commandline/dockerd · [15] docs.docker.com/engine/daemon/troubleshoot/ ·
[16] docs.docker.com/engine/daemon/logs/ · [17] dash0.com/faq/where-to-find-docker-daemon-logs · [18] kubernetes.io/docs/concepts/cluster-administration/logging ·
[19] github.com/docker-library/docker/pull/587 · [20] github.com/moby/moby/issues/45378 · [21] docs.docker.com/engine/storage/containerd ·
[22] docker.com/blog/docker-engine-version-29 · [23] github.com/moby/libnetwork/issues/1113 · [25] github.com/go-gitea/gitea/issues/32694

## R8 — the `/loglevel` endpoint: where it lived, what "changed", and the supported debug path on 29.x (2026-12-04)

**Method.** STORM round (D53 lane, no pipeline calls) on four lenses (moby source archaeologist, Docker release-lineage curator,
daemon-ops config engineer, dind-k8s operator). Primary sources only: moby GitHub API (branches/tags/compare/file contents AT
tags), Docker static release binaries fetched and scanned from `download.docker.com` (extract+hash+literal-grep, sanity-controlled),
docker-library/docker build lineage, Docker's official dockerd docs, and the live D61/D62/D63 dispatch evidence. Citations `[R8-n]`
resolve in the R8 source block; nothing earlier in this file is re-litigated except where R8 falsifies a premise (flagged inline).

**TL;DR**
- **`POST /loglevel` never existed in any Docker Engine release.** The route table is identical at `docker-v29.9.2` and
  `docker-v29.9.3` (byte-for-byte) [R8-3], contains no `/loglevel` at 20.10/28.x/docker-29.x/master [R8-4], and the literal
  `/loglevel` is **absent from the dockerd binaries of 17.06.2, 20.10.24, 24.0.9, 28.1.1, 29.9.2 and 29.9.3** (control
  literals `/_ping`,`/system/df` present in all) [R8-6][R8-7]. The 29.9.2→29.9.3 delta is 29 vendor/libnetwork commits,
  **zero daemon/server changes** [R8-2]. There is nothing to "re-aim at" — no replacement endpoint exists either: the API
  surface has only `/_ping`,`/version`,`/info`,`/events`,`/system/df`,`/auth` + pprof/expvar GETs [R8-3][R8-5].
- The observed `{"message":"page not found"}` + `http=404` is moby's own `notFoundHandler` on the gorilla/mux router —
  both the NotFound and the method-mismatch handlers — so every unmatched POST gets that JSON 404 on BOTH releases [R8-5].
- **D63's premise "the endpoint existed on the 29.9.2 lineage" is falsified** by the above. #440's green cells are a
  false signal (see Q1 — the old C18 bytes could not distinguish a daemon 2xx from any 2xx listener; unrecoverable).
- **The supported runtime switch is `daemon.json {"debug": true}` + SIGHUP to dockerd** — documented ("`debug` — Toggles
  debug mode" in the reload table) AND source-verified (`reloadDebug` + the SIGHUP trap + `debug.Enable()` in the reload
  path) [R8-8][R8-9][R8-10]. It works on 29.9.2 and 29.9.3, needs no restart, and cannot be driven from a job container
  (separate PID namespace; socket-only reach) — it is a **kubectl-exec runbook**, not a lane.
- **Capture at INFO is already armed**: `/debug/pprof/*` + `/debug/vars` are mounted UNCONDITIONALLY (not debug-gated)
  and SIGUSR1 dumps goroutine stacks to a file at any log level [R8-11][R8-12] — corrects R7 Q4's "pprof needs debug" note.

### Q1 — where did `POST /loglevel` live, and what changed between 29.9.2 and 29.9.3?

**Lineage grounded (the "no 29.x tags" fact was a prefix artifact).** Engine 29.x ships from the `docker-29.x` BRANCH of
moby/moby (branch list: `27.x`, `28.x`, `docker-29.x`, `master`) [R8-1]; its releases are tagged **`docker-vX.Y.Z`** — the
matching-refs query for `docker-v*` returns `docker-v29.9.0 … docker-v29.9.3, docker-v29.10.0, docker-v29.10.1` [R8-1]
(the earlier "tags end at v28.5.2" came from searching `v29`/`29` prefixes). `releases/versions.yaml` at the branch tip
reads `docker: last: "29.9.1"` and `releases/scripts/unmerged-tags` filters `'docker-v*'` — the release-tag convention
at source [R8-1]. The `docker:29.9.x-dind` image lineage: docker-library/docker builds `docker:<v>-cli` from the static
tgz `https://download.docker.com/linux/static/stable/<arch>/docker-<v>.tgz` (versions.json/versions.sh; `versions.sh`
enumerates moby tags matching `(docker-)?v<version>`), extracts `docker/docker` (= dockerd + CLI), and the cli template
runs `addgroup -g 2375 -S docker` — exactly the gid stamp the chart records [R8-13]. So `docker:29.9.2-dind`'s dockerd
IS Docker's release build of the moby `docker-v29.9.2` tree (bounded: the tgz-sha chain into the image manifest was not
chased — docker-library does not tag per-version; instead the fetched binaries' routers match the tag source exactly, below).

**The route hunt (all three commission-suggested sites checked).** `daemon/debughandlers.go` no longer exists in the
docker-29.x tree (the debug routes live in `daemon/server/router/debug/`: `/debug/vars` + `/debug/pprof/*` GETs only,
identically in 28.x under `api/server/router/debug/`) [R8-5]; the system router (`daemon/server/router/system/system.go`,
29.x; `api/server/router/system/system.go`, ≤28.x) registers exactly `OPTIONS /{anyroute:.*}`, `GET|HEAD /_ping`,
`GET /events`, `GET /info`, `GET /version`, `GET /system/df`, `POST /auth` — at 20.10, 28.x, docker-29.x, master [R8-4];
and no swarm/kit route or any file named `*loglevel*` exists anywhere in the docker-29.x tree (16,317 paths scanned)
[R8-14]. The historical handler pair `cmd/dockerd/debug` (28.x) / `daemon/command/debug` (29.x) — the only "toggle log
level at runtime" code in the daemon — is NOT API-wired: it is `os.Setenv("DEBUG",…)+log.SetLevel(…)` called ONLY from
the daemon CLI's SIGHUP reload path (Q2) [R8-10]. Docs/deprecation sweep: `/loglevel` appears in NO swagger/openapi
(the repo's `api/openapi.yaml` v1.57-era spec AND docs v1.40 fetched greps: absent — the C20 reviewer's N1, "no swagger
v1.41–1.51", generalizes across the whole lineage) and in `docs/deprecated.md` (never listed as a removed endpoint) [R8-15].

**What changed between the two deliveries: nothing (API-wise).** GitHub compare `docker-v29.9.2...docker-v29.9.3`:
29 commits — grpc v1.85.0 + x/net bumps (the #54017 fix R7 P1), swarmkit v2.1.3, klauspost/compress, buildkit v0.34.2,
firewalld/libnetwork backports, test-flake fixes — and the changed-file list contains **zero `daemon/server/**` or
`api/**` routes** [R8-2]. The two tags' `system.go` fetched raw are byte-identical [R8-3].

**Binary evidence (decisive).** Fetched and extracted the official release binaries: `docker-29.9.2.tgz` (sha256
`9ac22599…`, inner `docker` binary 44,347,864 B, mtime **2026-10-20 12:55**) and `docker-29.9.3.tgz` (`3fb5d1f1…`,
44,320,016 B, mtime **2026-11-03 14:52**) — dates matching the release notes R7 cites [R8-6]. Binary literal-grep:
`/loglevel` = **0 hits in each** (sanity controls `/_ping`=1, `/system/df`=2 in the same scans; `LogLevel`×5 = config
field names). Same scan on the older-line binaries 17.06.2-ce / 20.10.24 / 24.0.9 / 28.1.1: 0 hits in all [R8-7].

**Why the daemon answers 404, verbatim.** `daemon/server/server.go` (docker-29.x): routes mount under
`versionMatcher = "/v{version:[0-9.]+}"` (plus the unversioned originals — our own POST reached the router at the bare
path), `notFoundHandler` writes `httputils.WriteJSON(404, &common.ErrorResponse{Message:"page not found"})`, and BOTH
`m.NotFoundHandler` and `m.MethodNotAllowedHandler` are that handler; gorilla/mux `Router.Match` sends a path-matched/
method-mismatched POST there too [R8-5]. The only 2xx-anywhere handler on the whole router is `optionsHandler`
(OPTIONS `/{anyroute:.*}` → bare 200, empty body) — reachable ONLY by an OPTIONS request; `-X POST` never matches it
[R8-3][R8-5]. **Conclusion: a 2xx to `POST /loglevel` is impossible on any dockerd from 17.06 through 29.10.x.**

**The #440 differential, re-adjudicated.** #440 (C18 bytes, `curl -sf … -X POST http://d/loglevel -d '{"LogLevel":"…"}'`)
showed 8/10 green; the green proves only *the socket answered <400* — `-f` discarded the body and there was no `-w`, so
neither status nor identity was ever seen. Against the evidence chain above, "the 29.9.2 daemon accepted it" is dead
(in particular D61's "permissive media-type handling" and D63's "route existed on 29.9.2 lineage" are both falsified).
The listener that answered #440 green is unrecoverable from the retained evidence and is NOT a moby dockerd; treat #440
as a false-positive artifact (a non-daemon listener on the socket path, or an off-fleet runner answering), closed at
zero further cost — the C21 dispatch (all cells `{"message":"page not found"}` `http=404`) is the true first daemon
contact and matches the source exactly [R8-16]. The mobx alternative the commission asked about (version-prefixed-only
router mount excluding legacy top-level routes) is DEAD on the source: unversioned routes are the registered form and
both forms share the same table; the 404 is route absence, not prefix policy [R8-5].

### Q2 — supported runtime debug paths on Engine 29.x, no restart

- **Engine API: none.** No endpoint (documented or undocumented) sets the log level at runtime on 29.x — see Q1's route
  table + openapi + binary scans. Any "Option A" endpoint-re-aim is moot. There is also **no chicken-and-egg debug gate**:
  `/debug/pprof/*` + `/debug/vars` are registered by `debugrouter.NewRouter()` inside the BASE router list (the
  `HasExperimental()` loop only adds experimentally-flagged routes elsewhere) — pprof runs at INFO [R8-11]; SIGUSR1
  (`daemon/debugtrap_unix.go`) writes a goroutine-stack dump to a file under the data root and logs the path at INFO,
  also at any level [R8-12]. **R7 Q4's parenthetical "pprof over the unix socket additionally needs debug mode" is
  corrected for 29.x source**: `curl -m5 --unix-socket /var/run/docker.sock http://d/debug/pprof/goroutine?debug=1`
  works on an INFO daemon — the wedge-capture kit is armed TODAY without any toggle.
- **`daemon.json` + SIGHUP = the documented, source-verified runtime toggle.** Official dockerd docs: enable debug via
  `dockerd --debug` OR `"debug": true` in daemon.json, and "Configuration reload behavior: … the daemon uses the SIGHUP
  signal in Linux to reload", reloadable-options table row 1: **`debug` — "Toggles debug mode of the daemon"** [R8-8].
  Source chain on docker-29.x: `setupConfigReloadTrap` registers SIGHUP → `cli.reloadConfig()` → `config.Reload(…)`
  (re-reads daemon.json; logs INFO `Got signal to reload configuration`) → `daemon.Reload` runs `reloadDebug` (doc
  comment lists "Daemon debug log level" among reloadable settings) AND the CLI layer then calls `debug.Enable()` /
  `debug.Disable()` on `cfg.Debug` (sets `DEBUG=1` + `log.SetLevel("debug")`) [R8-9][R8-10]. Caveats recorded: (a) a
  daemon.json key that duplicates a startup FLAG makes reload refuse that field (docs "conflicting settings" rule) —
  the chart flags only `--mtu=1450`, so a file carrying only `"debug"` never conflicts; (b) the trap re-validates the
  whole file — keep it minimal; (c) reverting is `{"debug": false}` + SIGHUP (explicit false IS a set value).
- **Env-var paths: none.** dockerd's env table (`DOCKER_CERT_PATH`, `DOCKER_DRIVER`, proxy vars, …) carries no
  debug/log-level variable [R8-8]; the dind entrypoint composes `docker-init -- dockerd --host=… --host=tcp://… "$@"`
  and reads NO env for daemon flags — flags come only from the container args (chart `args:` today) [R8-13]. The
  in-process `DEBUG` env var is an OUTPUT of `debug.Enable()`, not an input the daemon reads at startup [R8-10].
- **Target of the signal in dind:** PID 1 in the dind container is `docker-init` (tini) which *forwards* signals to its
  child, but the precise target is dockerd itself: `-p` default pidfile `/var/run/docker.pid` [R8-8], so
  `kill -HUP $(cat /var/run/docker.pid)`. Tiny's own PID-1 HUP also forwards (README: "signal forwarding") [R8-13].
  `/etc/docker` is writable inside the container (no VCT there; only `/var/lib/docker` is the volume), so the
  runbook can write daemon.json in-place; it reverts on pod restart (ephemeral fs) — the same revert semantics the
  lane header already documents.

### Q3 — options for THIS repo (evidence-weighted)

Fleet facts the table leans on: dind is a native sidecar (`restartPolicy: Always`), args `["--mtu=1450"]`, probes =
socket-existence `test -S` (chart read 2026-12-04); a chart change syncs → statefulset rollout → all 10 pods restart →
in-flight jobs die mid-fan (the C17 g7 tag-drift leg exists exactly to flag this blast radius; D61 owner check proved
roll mechanics). Log persistence: the gpu Loki carries ZERO pod label values over the last 6 h (re-checked live
2026-12-04 via Grafana MCP; D56's finding holds and has decayed further) — daemon logs exist ONLY in kubelet-rotated
pod-local files (10 MiB × 5 defaults), and `kubectl logs` reads the current file only [R8-17]. Job containers cannot
signal dockerd (separate PID namespace — the lane can only speak HTTP to the socket).

| # | Option | Works on 29.9.3? | Fan/restart interaction | Effort | Evidence weight |
|---|--------|------------------|------------------------|--------|---------------|
| A | Re-aim lane at a replacement endpoint (C22) | **NO — no endpoint exists** (API table/openapi/binaries) | n/a | n/a | DECISIVE refutation [R8-2…7]; lane also structurally cannot send SIGHUP (PID-ns wall) |
| B | Static `--debug` in chart dind `args:` (always-on) | yes | **rollout = 10-pod restart = mid-fan in-flight job death** (landing-window cost, C17 g7 precedent) | XS + owner leg | Cost side is source-hard: DebugRequestMiddleware logs EVERY API call incl. **POST bodies ≤4 KiB** (exec-create bodies carry job env → registry/mirror PATs land in logs); noise is disk-bounded by kubelet (10Mi×5) and reaches nothing persistent (Loki gap re-verified) — but during a fan, debug volume rotates fast: a post-hoc `kubectl logs` may already have lost the window (R7 Q3) |
| C | kubectl runbook: per-pod `daemon.json {"debug":true}` + `kill -HUP $(cat /var/run/docker.pid)` | yes (documented + source-verified) | **NONE** — runtime flip, no rollout, no job death | zero repo surface (a runbook note) | HIGH: docs reload table [R8-8] + SIGHUP trap + reloadDebug + debug.Enable [R8-9][R8-10]; reverts on restart; operator latency = one command across the 10 pods |
| D | Hybrid: C as the runbook NOW; optional chart value (e.g. `runner.dind.debug`) that appends `--debug` for deliberate always-armed windows | yes | C: none; chart flip pays B's rollout cost deliberately, in a chosen window | XS (values + gate + runbook doc) | Combines C's zero-blast-radius default with B's pre-arming when the owner chooses |

**Verdict — D (C is the operative mechanism; no C22 endpoint work exists).** The lane as landed is terminal-dead for its
purpose (the endpoint never existed; every future dispatch prints the honest 404) — the coord decides whether to keep it
inert or plan its retirement; the debug-capture goal is served by (i) pprof/SIGUSR1 at INFO for goroutine dumps
(already armed) and (ii) the C runbook for the API-level trail. If the owner later wants zero-operator latency during
a wedge storm, the D chart toggle adds that at the documented noise/secret cost (B row).

**One command that CONFIRMS the recommended path live (owner, before anything is built):**

```
kubectl --context gpu -n default exec gpu-forgejo-runner-gpu-0 -c dind -- sh -c 'printf %s "{\"debug\": true}" > /etc/docker/daemon.json && kill -HUP "$(cat /var/run/docker.pid)"' \
  && kubectl --context gpu -n default logs gpu-forgejo-runner-gpu-0 -c dind --tail=15
```

Expected: `level=info … msg="Got signal to reload configuration"` (verbatim from the reload path [R8-9]) followed by
`level=debug` `module=api` request lines; any subsequent job step then leaves the API/exec trail. Revert = same exec
with `false`. (If the INFO reload line is absent, the SIGHUP never reached dockerd — that IS the discriminator.)

**Contradictions & weights.** The single contradiction is #440-green vs the source chain; weighted hard toward
source+binaries (two independent tag builds, six release binaries, four branch trees, byte-identical route tables) over
one log-swallowed green — the green proved "a 2xx", not "the daemon accepted". No source examined supports a permissive
handler; the "strict Content-Type" (D61) and "route removed in 29.9.3" (D63) hypotheses are both retired.

**Open questions (for coord/human).** (1) #440's 2xx listener is unrecoverable from retained evidence — recommend
closing it as a false-positive artifact (further forensics can't reach it: `-f` ate the body); (2) disposition of the
lane file (inert-but-harmless vs retired in a later chunk) — planning call, C22-sized either way; (3) whether to mint
the D-toggle chart value now or only when an incident demands it; (4) gpu Loki carries no pod logs at all (re-verified
2026-12-04 — even the canary is gone from label values), keeping D56's logging-gap follow-up card the real systemic lever;
(5) the 29.10.x line is current upstream (`docker-v29.10.1`; versions.json head) — any future pin bump re-checks the
gid-2375 stamp (still `addgroup -g 2375 -S docker` in the cli template as of today [R8-13]).

**Sources (R8, read 2026-12-04).**
[R8-1] github.com/moby/moby — branches API (`docker-29.x` exists) + `git/matching-refs/tags/docker-v` (docker-v29.9.0…29.10.1).
[R8-2] GitHub compare API `moby/moby/compare/docker-v29.9.2...docker-v29.9.3` — 29 commits, no daemon/server/api files.
[R8-3] raw.githubusercontent moby `docker-v29.9.2`/`docker-v29.9.3` `daemon/server/router/system/system.go` — byte-identical
        route table (OPTIONS `/{anyroute:.*}`, GET/HEAD `/_ping`, `/events`, `/info`, `/version`, `/system/df`, POST `/auth`).
[R8-4] same path at branches `20.10` (`api/server/router/system/system.go`) and `28.x` — identical registration, no `/loglevel`.
[R8-5] docker-29.x `daemon/server/server.go` (versionMatcher; notFoundHandler `{"message":"page not found"}`; NotFound AND
        MethodNotAllowed → notFoundHandler; gorilla/mux vendored `Router.Match`); `system_routes.go` `optionsHandler` (200
        empty body); `daemon/server/router/debug/debug.go` (vars+pprof GETs only).
[R8-6] download.docker.com/linux/static/stable/x86_64/docker-29.9.2.tgz + docker-29.9.3.tgz fetched; tgz sha256
        `9ac225999fd5e863f7694c728ef23d480616b1e5639328fa309befd4243d69eb` / `3fb5d1f13014c18cc54945bc177c58a9056a482dada031e17d12cf2e6922c973`;
        inner dockerd mtimes 2026-10-20/2026-11-03; `/loglevel` literal = 0 in both (controls `/_ping`,`/system/df` present).
[R8-7] same binary scan on docker-17.06.2-ce, 20.10.24, 24.0.9, 28.1.1 statics — `/loglevel` = 0 in all.
[R8-8] docs.docker.com/engine/reference/commandline/dockerd/ — debug via flag OR `"debug": true`; SIGHUP reload section;
        reloadable table incl. `debug`; env-var table (no debug env); pidfile default `/var/run/docker.pid`; flag-vs-file
        conflict rule.
[R8-9] docker-29.x `daemon/command/daemon.go` `reloadConfig` (INFO "Got signal to reload configuration"; `debug.Enable()/Disable()`
        switch; `config.Reload`) + `daemon/command/daemon_unix.go` `setupConfigReloadTrap` (SIGHUP).
[R8-10] docker-29.x `daemon/reload.go` (Reload doc: "Daemon debug log level"; `reloadDebug`) + `daemon/command/debug/debug.go`.
[R8-11] docker-29.x `daemon/command/daemon.go` `buildRouters` — `debugrouter.NewRouter()` in the BASE list (pprof at INFO).
[R8-12] docker-29.x `daemon/debugtrap_unix.go` — SIGUSR1 → stack dump file + INFO log line.
[R8-13] github.com/docker-library/docker — `versions.json` (29 line → download.docker.com tgz), `versions.sh` (`(docker-)?v`
        tag enumeration; hack/dind), `Dockerfile-cli.template` (tgz→`docker/docker`; `addgroup -g 2375 -S docker`),
        `Dockerfile-dind.template`, `dockerd-entrypoint.sh` (`docker-init -- dockerd --host=… "$@"`; no flag envs),
        krallin/tini README (signal forwarding).
[R8-14] docker-29.x recursive tree scan (16,317 paths): zero files matching `*loglevel*`; debug candidates listed in R8 Q1.
[R8-15] docker-29.x `docs/deprecated.md` (no loglevel); `api/openapi.yaml` (no loglevel); docs.docker.com v1.40 API page (no loglevel).
[R8-16] ticket live evidence: D61/D62/D63 + chunks/C18.md·C20.md·C21.md (runs #440/#444/exit-2/404 dispatches); git shows
        C18 curl bytes (`-sf`, object body) at 45f8c46aa and C21 current bytes.
[R8-17] kubernetes.io/docs/concepts/cluster-administration/logging (kubelet rotation 10Mi×5, `kubectl logs` = current file;
        same as R7 [18]) + LIVE Grafana MCP 2026-12-04: single Loki datasource, `pod` label values = 0 over last 6 h.
