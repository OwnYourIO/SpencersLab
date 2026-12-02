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
