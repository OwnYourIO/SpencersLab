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
