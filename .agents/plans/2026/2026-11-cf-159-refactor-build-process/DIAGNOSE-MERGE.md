# DIAGNOSE-MERGE — post-merge fan failures (P1 two-step jobs, P2 advance-marker bad substitution)

Written by `agent-explore` (read-only diagnosis) 2026-11-27, ticket cf-159.
Scope: owner merged the ticket branch into main; the first post-merge fan showed P1
(the three called-builder jobs display only "Set up job" + "Complete job") and P2
(`advance-marker` step failed: `/var/run/act/workflow/1.sh: line 12: ${{ steps.bump.outputs.sha }}:
bad substitution`). Verdicts below; no edits made anywhere.

## Headline verdicts

- **The merge is exonerated for both problems.** origin/main at landing (b7db9a59f) is
  byte-identical to the ticket HEAD on `.forgejo/workflows/` (clean fast-forward, zero
  delta), and the P2 failure signature already occurred in fan #364 (f3c6976c3,
  2026-11-27 18:25:01Z) — *before* the merge landed (19:34:54Z). The post-merge fan
  #366 (b7db9a59f8, 19:34:54Z) and the latest fan #367 (b0e1a9356, 20:22:44Z — the
  cf-139 tip, landed while this diagnosis ran) both repeat the identical 27-second
  failure with the identical error line.
- **P1 is the platform UI shape, not step loss.** On this Forgejo 15.0.10 / act 13.2.0
  fleet, a `uses:` job always displays exactly [Set up job, Complete job]; the called
  workflow's work executes *inline inside the wrapper job's log* (proven in the healthy
  fan #362: build-charts row = same 2-step shape, 8m22s, full work visible in its log).
  The 2-step rows in #364/#366/#367 are correct no-op-fan behavior (nothing under
  `charts/` moved), not a regression.
- **P2 is a real bug, but pre-existing and latent**: the D54-era bump-output chain
  (cf-55 C14/C15) assumes GitHub's "missing step output → empty string" semantics.
  act 13.2.0 instead leaves an unresolvable `steps.<id>.outputs.<key>` expression as a
  LITERAL when the referencing job was skipped (the no-op-fan skip chain), and the
  literal propagates through the 3-hop output chain into the `advance-marker` script,
  where bash dies on `bad substitution` before the D54 `TARGET=${TARGET:-$GITHUB_SHA}`
  fallback can run. Every no-op chart fan reds until this is fixed; the marker stays
  put (correct D54 posture) and the next chart-changing fan re-covers.
- **A second act quirk (finding F3)**: in the inline called-job context,
  `forgejo.event_name` resolved to the outer event ("push") in fans #366/#367 but to
  "workflow_call" in #364 — so the marker step's non-call branch (which emits `sha=`
  unconditionally) can fire inside the fan, degrading detection from `marker..sha` to
  the `before..sha` fallback arm. Functionally benign on the observed runs (arm 5 covers
  the push range), but it silently bypasses the marker anchor on those fires.

## 1. Git state

- `git fetch origin` run at start: `origin/main` tip = b7db9a59f == ticket HEAD
  (b7db9a59f); `git merge-base --is-ancestor HEAD origin/main` → true. The owner's
  landing was the clean fast-forward the landing record predicted (STATE merge
  handoff: "owner's merge into main = clean fast-forward, zero conflicts").
- `git diff origin/main HEAD -- .forgejo/workflows/` → **empty** (at landing time).
  The merge took nothing else's side in the workflows; the D10 integration touched
  `build-charts.yaml` only (cf-133 C09 dead-run/empty-before arms on the *detect*
  side, byte-preserved beside our C02/C03/C04 hunks — merge commit 3e18457a1's delta
  on the `bump_sha` / `steps.bump` / `nothing to bump` / `needs: [test-build` tokens
  is **empty**).
- While this diagnosis ran, main moved: cf-139 commits landed (…→ fb84921f3,
  a1191129f, b0e1a9356, now the tip). b7db9a59f remains an ancestor of the new tip;
  the cf-139 delta touches `main-sync.yaml` (96 ± lines, the ArgoCD fan-out
  rework) — **zero** delta on the advance-marker region (TARGET/needs lines
  byte-identical) and **zero** delta on `build-charts.yaml`.

## 2. YAML structure audit (live files)

All six `.forgejo/workflows/*.yaml` on origin/main (both the b7db9a59f landing tree
and the b0e1a9356 tip) loaded with a duplicate-key-detecting SafeLoader (errors on any
duplicate mapping key at any nesting level; pyyaml's default keep-last flattening is
thus ruled out) plus a per-job step inventory:

| workflow | top-level | on: | job inventory (count, first→last) |
|---|---|---|---|
| main-sync.yaml | on, jobs | push, workflow_dispatch | push-gh 3, push-dev 3, build-containers 0 (uses:), build-charts 0 (uses:), push-coder-templates 0 (uses:), advance-marker 2, sync-fanout 3 |
| build-charts.yaml | name, on, jobs | workflow_call | changes 3 (ids: marker, detect), test-build 4 (matrix over `fromJSON(needs.changes.outputs.charts)`, line 175), bump 2 (id: bump; outputs `bump_sha: ${{ steps.bump.outputs.sha }}`), release 5, forgejo-publish 5 |
| build-containers.yaml | name, on, concurrency, jobs | pull_request, workflow_dispatch, workflow_call | detect-changes 4, build-release 6, build-pr 4 |
| coder-template-push.yaml | name, on, concurrency, jobs | workflow_dispatch, workflow_call | detect-changes 4, push 3 |
| builder-bootstrap.yaml | on, concurrency, jobs | workflow_dispatch | publish 4 |
| renovate.yaml | name, on, jobs | schedule, workflow_dispatch | renovate 2 |

**Verdict: no workflow was flattened by merge or parse.** No duplicate keys anywhere;
every job's step list matches the file's intent (all named steps present, step ids
intact — `id: bump` at build-charts.yaml:271-272, marker/detect ids intact). The
`on: workflow_call` block is exactly `{outputs: {bump_sha: {value: ${{ jobs.bump.outputs.bump_sha }}}}`
(lines 35-39). P1 is therefore not a file-structure defect.

## 3. Live run evidence (git.spencerslab.com, public API + UI logCursors method)

| fan | sha | started | outcome | builders (wrapper rows) | advance-marker |
|---|---|---|---|---|---|
| #362 (api 383) | e8dd572f04f3 | 17:11:10Z | **success** 318s | build-containers 6m19s, **build-charts 8m22s** (real work, inline), coder 17s | **success** 8s (marker → b50a5395c) |
| #364 (api 385) | f3c6976c30bc | 18:25:01Z | **failure** 27s | 17s / 17s / 16s (no-op) | **failure** — the P2 error, **pre-merge** |
| #366 (api 387) | b7db9a59f841 | 19:34:54Z | **failure** 26s | 17s / 17s / 16s (no-op; event before=f3c6976c3, after=b7db9a59f8 = the merge push) | **failure** — identical P2 error |
| #367 (api 388) | b0e1a9356ad2 | 20:22:44Z | **failure** 27s | 17s / 17s / 16s (no-op) | **failure** — identical P2 error |

- #364's `advance-marker` step log (fetched): `/var/run/act/workflow/1.sh: line 12: ${{ steps.bump.outputs.sha }}: bad substitution` / `⚙️ [runner]: exitcode '1': failure` — the owner's P2 quote, one hour **before** the merge. #366 and #367: byte-identical error.
- All three wrapper rows in every fan (including healthy #362) display exactly
  `['Set up job', 'Complete job']` — the 2-step shape is constant; the difference is
  duration (8m22s of inline work in #362 vs 17s no-op in #364/#366/#367).
- #366's build-charts wrapper log (268 lines, fetched): the called `changes` job
  executes inline under "Set up job" — marker step `Setting output sha=` (empty),
  detect `::warning::empty changed set on a real before..sha range`, `CHARTS=[]`,
  `HAS_CHANGES=false`, then `Skipping job 'bump' due to 'contains(vars.ROLE, 'prod')'`
  (likewise release + forgejo-publish). The "due to" text is act's misleading phrasing
  for a **needs-skip**: the real chain is `CHARTS=[]` → test-build's matrix
  (`fromJSON([])` → empty matrix) skipped → bump skipped (`needs: [test-build, changes]`,
  line 251) → release/forgejo-publish skipped (`needs: [bump, changes]`, lines 456/570).
  ROLE=prod,dev in the fan (the push-gh diag echo), so the guard is true — the skip is
  the needs chain, not the guard.
- #364's wrapper log: marker step `Setting output sha=b50a5395c…` (ref present),
  `changed set verified empty: marker..sha` — the same skip chain via the
  marker-anchored verified-empty path.
- Other short failures are different modes, not this bug: #327 (push-gh red, builders
  green, advance-marker **success** — marker advanced), #373 (build-containers red →
  advance-marker skipped by the plain needs-gate, the D54 aggregate working as designed).
- Marker state: `git ls-remote … refs/heads/ci/last-built` → **b50a5395c** — #362's
  bump commit. #364/#366/#367 all failed before advancing (red fan leaves the marker
  put — correct D54 posture), so the next chart-changing fan re-covers from #362.

## 4. P2 root cause (exact chain, file:line on the live tree)

1. No-op chart fan: `CHARTS=[]` → test-build empty-matrix skip → **bump job skipped**
   (needs `[test-build, changes]`, build-charts.yaml:251) → its steps never run → the
   step-output key `sha` is **missing** (not empty).
2. act 13.2.0 (the Forgejo 15.0.10 runner, per the runner logs) leaves an
   unresolvable `steps.<id>.outputs.<key>` expression **literal** in the job's output
   value instead of substituting an empty string (the GitHub semantic the D54 design
   assumes). So the bump job's output value becomes the raw text
   `${{ steps.bump.outputs.sha }}` (the expression at build-charts.yaml:253).
3. The literal propagates the 3-hop chain: bump job output (build-charts.yaml:253) →
   `on.workflow_call.outputs.bump_sha: value: ${{ jobs.bump.outputs.bump_sha }}`
   (build-charts.yaml:38-39) → main-sync `TARGET=${{ needs.build-charts.outputs.bump_sha }}`
   (main-sync.yaml:177 at the b0e1a9356 tip; :167 at the b7db9a59f landing — line
   content byte-identical).
4. act substitutes the literal into the step script (1.sh line 12); bash hits
   `${{ … }}` → `bad substitution`, exit 1 — **before** the D54 fallback line
   `TARGET=${TARGET:-$GITHUB_SHA}` (main-sync.yaml:178) can execute. The designed
   "else the event sha" branch is unreachable under act's literal-leak.
5. Secondary contributor (same no-op path, executed rather than skipped): the bump
   step's `nothing to bump` branch (build-charts.yaml:422-425) exits 0 **without
   writing `sha=`** — only the push-success path emits `sha=$(git rev-parse HEAD)`
   (line 446). So even an executed no-op fire would leave the key missing; the
   empty-value write the D54 fallback relies on does not exist on any non-bump path.

**Commit attribution** (`git log -S`):
- `steps.bump.outputs.sha` (build-charts.yaml:253) + the whole marker mechanism:
  **aab9c2728** "feat(cf-55 r5): C14 shared ci/last-built marker + build-charts
  adoption" (2026-11-26) — the D54-era wiring. Not this ticket, not cf-133.
- `on.workflow_call.outputs.bump_sha` (build-charts.yaml:38-39): **eca699c33**
  "feat(cf-55 r5): C15 … workflow_call orchestration".
- The `nothing to bump` no-write branch: **1ada03a50** (cf-55 first build) — oldest
  shape.
- cf-159 (base 1d46d1c84 → final 459f39892): **zero** diff on these tokens.
  Merge 3e18457a1: **zero** diff on these tokens (it integrated cf-133 C09's
  detect-side dead-run arm only). The cf-139 commits since the landing: zero diff on
  `build-charts.yaml` and on the advance-marker region.
- First observed trigger: fan #364 (f3c6976c3, 18:25:01Z) — the first no-op chart fan
  in the sampled history (all earlier green fans carried real chart work; the Nov-22
  short failures are the runner-down era per EXPLORE §3).

## 5. Finding F3 (secondary act quirk): `forgejo.event_name` in the inline context

- #364: marker step took the `ls-remote` branch (output `sha=b50a5395c`) →
  `forgejo.event_name` resolved to `workflow_call`.
- #366/#367: detect ran the final `else` arm (`before..sha`, warning at line
  "empty changed set on a real before..sha range") — that arm is only reachable when
  `EVENT_NAME != workflow_call` (the `workflow_call` no-marker arm would instead print
  "first called run … full-set detection over the empty tree" and was not seen), and
  the marker step emitted `sha=` → in #366/#367 the context resolved to the outer
  event ("push"), firing the marker step's non-call early-exit branch
  (build-charts.yaml:65-68) which unconditionally emits `sha=`.
- Same platform, same files, two different resolutions across consecutive fans.
  Consequence: on those fires the marker anchor is silently bypassed and detection
  degrades to the event's `before..sha` range. Benign here (the merge/cf-139 pushes
  carried no `charts/` changes, so both arms converge on `CHARTS=[]`), but it is a
  second instance of the same class — act's inline called-job context is not a true
  `workflow_call` context.

## 6. Contrast vs the D53/D54 design record (cf-55 DECISIONS.md :872/:902)

- D53: endpoint = the bump commit, never the event sha, when a bump was minted;
  `marker==sha` verified-empty info line; loud empty-before die. **Implemented**
  (build-charts detect arm + bump step line 446 emission).
- D54: "the FINAL advance is a SINGLE AGGREGATE `advance-marker` job under
  main-sync.yaml, needs = both called builders, **target = build-charts's `bump_sha`
  output else the event sha**" + plain needs-gate (no result functions) + plain push
  with the C14 refusal classify. **Implemented exactly** (main-sync.yaml:156 needs
  triple; :177-178 the bump_sha-or-event-sha chain; the classify body at :179-189;
  suite t15 byte-pins all of it).
- The design's "else the event sha" branch presupposes the empty `bump_sha` expands to
  the empty string (GitHub semantics). The live wiring deviates from nothing; **the
  platform (act 13.2.0) deviates from the design's assumed semantics** — it substitutes
  a literal. The D54 chain is correct for the semantics it was ruled against; the fix
  must make the chain resolvable under act's semantics (see §8).

## 7. Why 45/45 + 18/18 stayed green (suite gap)

- The suites are static text pins + executed single-step extractions; **none models
  act's expression resolution for a skipped job** (the platform behavior that leaked
  the literal is not a property of any file's text).
- **t33** (build-charts, "bump_sha output plumbing") pins: the `bump_sha` key exists,
  it maps `steps.<declared-id>.outputs.sha`, the id is declared in the same job, and
  the step body emits `sha=$(git rev-parse HEAD)` **on the push-success path**. It does
  not pin (a) an empty-value write on the `nothing to bump` exit-0 branch (there is
  none to pin — that is the defect), nor (b) that the bump job's output is resolvable
  when the job is needs-skipped (the no-op-fan case), nor (c) the needs-graph shape
  that makes the bump job skip on an empty matrix.
- **t16** (main-sync, executed battery) stages the advance-marker step and substitutes
  the `outputs.bump_sha` expression with an explicit value **or `""`** (empty) — it
  bakes in the GitHub "value-or-empty" assumption as the platform model, and its
  unnormalized-interpolation check covers the suite's own staging, not act's behavior.
  t15 pins the `TARGET=${TARGET:-$GITHUB_SHA}` chain shape. Main-sync's side was never
  the fault — so main-sync legs staying green is correct, not a gap.
- The leg class that would have caught it pre-merge: a leg pinning the **empty-value
  write on every exit-0 path** of the bump step (executed with an empty `CHARTS_JSON`
  stub — the suite already carries stub patterns: t35 stub cr, t42 stub helm), plus a
  needs-shape leg (the §8 countermeasure), plus a main-sync leg that stages the
  **leaked literal** as the `bump_sha` value and asserts the script still lands on the
  event-sha fallback (directly models the observed production failure).

## 8. Fix design input (findings, not edits)

**F1 — build-charts.yaml, bump step (line 422-425 branch):** on `nothing to bump`,
write the explicit empty value before exit 0:
`echo "sha=" >> "${GITHUB_OUTPUT:-$FORGEJO_OUTPUT}"` (the t16 idiom). Closes the
executed-no-op path: the D54 "else the event sha" branch then consumes a real empty
value. (The 5-attempt `exit 1` path needs nothing: the job is red, the plain
needs-gate skips the advance, and a red fan leaves the marker put by design.)

**F2 — build-charts.yaml, needs graph (the 364/366/367 skip path — the load-bearing fix):**
the bump job must *run* on a no-op fan so `steps.bump.outputs.sha` resolves.
Proposed re-aim: bump `needs: [test-build, changes]` (line 251) → `needs: [changes]`;
release (line 456) and forgejo-publish (line 570) `needs: [bump, changes]` →
`needs: [bump, test-build, changes]`. Rationale: D47.2's own stated rationale — "a
drift-carrying push's aborting smoke would make the bump job's self-heal unreachable
exactly when it is needed" — wants the bump's full-tree self-heal (D47.1) reachable
independent of the smoke; the smoke still gates the **publish** legs. A red test-build
then blocks release/forgejo-publish (needs-skip, no publish) while the bump's self-heal
still runs. Open sub-question for the owner (D47.2-adjacent ruling): a red smoke now
also allows the bump commit (version walk) to land before the publish is blocked — see
open_questions. (Rejected alternative: a `needs.test-build.result` gate — no fleet
precedent for `needs.*.result` on this 15.0.10/act instance, and this repo's
context-adoption convention refuses betting a workflow on an unproven context field.)

**F3 (defense-in-depth) — main-sync.yaml, advance-marker (after line 178):** a
sha-shape guard that turns any future unexpanded-expression leak (any act quirk class)
into the event-sha fallback instead of a `bad substitution` red — e.g.
`[[ "$TARGET" =~ ^[0-9a-f]{40}$ ]] || TARGET="$GITHUB_SHA"`. Additive: t15's byte-pins
and t16's staging remain green (the guard is plain shell; the pinned chain lines are
untouched).

**F4 — the F3-context quirk (§5):** no file fix proposed. The marker step's
`!= workflow_call` early-exit branch (build-charts.yaml:65-68) is, in a
`workflow_call`-only workflow, only reachable via the act context quirk; when it fires
the run degrades to the `before..sha` arm, which covers the push range (functionally
safe). Recorded, not fixed — a candidate for a follow-up card if the owner wants the
marker anchor un-bypassable in the fan.

**P1 verdict consequence:** no workflow change for P1. Runbook note for the owner: the
fan's `build-containers`/`build-charts`/`push-coder-templates` rows are the platform's
shape for `uses:` jobs (always [Set up job, Complete job]); the called workflow's full
step list is visible (a) in the wrapper job's log (the called jobs execute inline —
see #362's 8m22s build-charts log and #366's inline `changes` job) and (b) in the
called workflow's own standalone runs. The real signal of a broken fan is the
`advance-marker` red + ~27s duration, not the 2-step rows.

**Suite additions (feed the fix's test legs):**
- `tests/services/forgejo-build-charts.sh`: new leg (t46) — executed: bump-step
  extraction run against stubs (git/curl/helm no-ops, suite precedent t35/t42/t43) with
  empty `CHARTS_JSON`; assert the output file contains `sha=` (the empty-value write);
  mutation teeth: delete the write → red. Static: pin the F2 needs-shape (bump `needs:
  [changes]`; release + forgejo-publish `needs: [bump, test-build, changes]`); the
  t33 push-success emission pin stays.
- `tests/services/forgejo-main-sync.sh`: new leg (t17) — extend the t16 staging with a
  third arm: substitute the `outputs.bump_sha` expression with the **leaked literal**
  (`${{ steps.bump.outputs.sha }}`); assert the script exits 0 with `TARGET=$GITHUB_SHA`
  (the F3 guard absorbs the observed failure class); plus a static pin of the guard
  line. This is the leg that models the production failure directly.

## Open questions

1. **F3-event-name quirk depth (Needs research: yes — if the owner wants it pinned).**
   act 13.2.0's `forgejo.event_name` resolution in inline called jobs differs between
   #364 (`workflow_call`) and #366/#367 (outer `push`). Source-level act analysis is
   the follow-up; the F4 note + the suite legs above do not depend on it.
2. **F2's red-smoke interaction (owner ruling, D47.2-adjacent).** Does the owner accept
   the bump commit landing on a red smoke (publish blocked, self-heal reachable — D47.2's
   stated intent), or must a red smoke also block the version walk (which would require
   an unproven `needs.*.result` gate or keeping the skip path + relying on F3 alone,
   where no-op fans go green via the event-sha fallback but the D47.1 full-tree
   self-heal stays skipped on no-op fires)?
3. **Fan #366's marker-absence timing.** The marker ref (=b50a5395c, #362's bump
   commit) was absent per the marker step at 19:34:5xZ but present per the
   advance-marker checkout in the same 26s run, and is present now at the same value.
   Either a transient `ls-remote` blip or an owner reset during the run — confirm with
   the owner; low priority (current state re-covers correctly).

## Commands (evidence trail)

- `git fetch origin` + `git log --oneline -5 origin/main` + `git merge-base --is-ancestor HEAD origin/main` → pass (landing verified; later re-checked after cf-139 moved the tip: b7db9a59f still ancestor)
- `git diff origin/main HEAD -- .forgejo/workflows/` → empty (landing); `git diff b7db9a59f origin/main --stat` → 19 files, only main-sync.yaml under `.forgejo/` (cf-139 fan-out rework), advance-marker region + build-charts.yaml untouched
- `git show origin/main:.forgejo/workflows/{main-sync,build-charts,build-containers,coder-template-push,builder-bootstrap,renovate}.yaml` → six files; python3 duplicate-key-detecting SafeLoader audit + per-job step inventory → all CLEAN (this file §2)
- `git grep -n 'steps\.bump'/'bump_sha'/'advance' origin/main -- .forgejo/ scripts/` → the single `steps.bump` site (build-charts.yaml:253) + the main-sync chain (main-sync.yaml:177/178)
- `git log --oneline -S 'steps.bump' -- .forgejo/workflows/` → aab9c2728 (cf-55 r5 C14); `-S 'bump_sha'` → eca699c33 + aab9c2728; `-S 'nothing to bump'` → 1ada03a50; cf-159 range + merge-commit token diffs → empty
- `git show e8dd572f04f3/f3c6976c3/b7db9a59f8 --stat` + `git diff e8dd572f04f3 f3c6976c3` → the healthy→broken fan delta = STATE.json + Chart.yaml only (no workflow files)
- Forgejo public API + UI `logCursors` POST (LOGSPAM method): run list + job inventories + step logs for fans #362/#364/#366/#367 (jobs, wrapper step lists, advance-marker failure logs, build-charts wrapper inline logs) → pass (this file §3)
- `git ls-remote https://git.spencerslab.com/CuratedForest/SpencersLab.git refs/heads/ci/last-built` → b50a5395c (pass)
