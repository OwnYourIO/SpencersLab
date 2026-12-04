# PLAN: Improve build process (AD-159)
feature: 2026/2026-11-cf-159-refactor-build-process

## Goal
Bring the broken dev+gpu Forgejo runner story to a close by carrying the reviewed
C18 chart+test delta (commits 3d2159dca / 67569ebfe — the rebuilt branch was
re-anchored by the cf-55 r8 revert, D67; the commit objects are the port source)
into this ticket's tree, reconciling the live cluster state read-only (OQ3), then
bring the six-workflow build/sync threads to matching approaches: evidence-driven
quiet-by-default / DEBUG-gated output (errexit untouched), changed-set-scoped chart
packaging, and unification of the marker-gate / event-context / repo-add
divergences — all validated by the `tests/services/` contract suites.

Reopened scope (2026-12-04, D66 owner commission): the shared `ci/last-built` marker is being
REPLACED by per-object immutable git tags (`charts/<name>/<Y.M.N>`, `containers/<name>/<Y.M.N>`,
coder `templates/<name>/<…>` pending the D72 fork ruling) — chunks **C23–C28** (helper →
bootstrap → charts cutover → containers join → detect cutover → marker retirement), design law
in DECISIONS D67–D73, migration shape WRITE → SHADOW → FLIP → RETIRE (D73). The byte-frozen
publish contract (GitHub Releases, gh-pages index, forge helm registry, registry tag sets), the
fan-out gates (C19 needs-scoped), the D49/D52 materialization law and the role guards are
unchanged throughout; every chunk lands without breaking a live fan, the marker stays advanced
until the C28 retirement as the lossless rollback belt.

Run posture: STANDARD pipeline shape (owner override D5) — work in the worktree
`/home/coder/.local/share/opencode/worktree/e32e19/cf-159-refactor-build-process`,
branch `cf-159-refactor-build-process` at base 1d46d1c84 (the origin/main tip at
mint; the OQ5 ff ruling executed as a rebase of the empty ticket branch after both
`git merge --ff-only` forms denied on the coord shell floor). The coordinator
commits each approved chunk on the branch; the never-advance-main law is honoured
by the branch itself. Landing (merge/PR + the D66(6) runner unstick sequence) stays
an owner leg. Recorded at rework time: origin/main has moved past the branch base
by `6ffeeb87e` (cf-55 r8: the D67 REVERT of the merged C17 refactor — C18 never
landed main, the re-anchor dropped the C18 commits from the rebuilt branch ref,
which now points at main's tip `5bea6160b`) + `5bea6160b` (plans record); see open
question 9 and DECISIONS D8.

## Out of scope
- Merging, pushing, or touching `main` in any form (repo hard rule; owner leg).
- The dev node capacity issue (5/10 runner pods unschedulable, EXPLORE §3.2) —
  OQ4 ruled out of scope; a separate capacity ticket (Deferred).
- Runner image pin / `appVersion` bump (cf-97 deferred class).
- The shared `ci/last-built` marker mechanism itself: sole-writer advance
  topology (D54), `fetch-depth: 0` law, marker-orphan red-with-owner-verbs law,
  the `${GITHUB_OUTPUT:-$FORGEJO_OUTPUT}` idiom — all preserved, not re-ruled.
  **[SUPERSEDED-NOTE 2026-12-04 (D66, owner commission): the marker is
  REPLACED by per-object immutable tags — chunks C23–C28 below; the D54
  NO-FORCE/immutable doctrine SURVIVES verbatim (D67), the
  `${GITHUB_OUTPUT:-$FORGEJO_OUTPUT}` idiom and `fetch-depth: 0` law ride
  every new leg unchanged, and the marker-orphan class reappears by design
  as the tag-unreachable class (C23 helper). The bullet stands as the
  C01–C22-era record; D66/§R9 govern.]**
- Renovate chart-dep churn reduction, `lockFileMaintenance`, new-chart seed law
  (cf-55 round-4 owner rulings — untouched).
- No brand-new charts, so no `Y.M.1` seeding; no version hand-bumps (CI-only).
- The inline-vs-script detection split (build-charts inline vs two detect
  scripts) — documented-and-kept, not merged into a third shared detector.
- The act-runner platform noise (~21% of the biggest job: `##[]` / `[command]` /
  `##[endgroup]` markers, the Complete-job cleanup blocks, the checkout-action
  internals beyond the progress lines, registry-login warnings) — not gateable
  from workflow YAML (LOGSPAM verdict); recorded, not fixed.
- Re-basing the ticket branch onto the moved main tip (open question 9 — the
  approval round's call, not a chunk task).

## Commands
- path: `export PATH=$HOME/.local/bin:$PATH` (helm at `~/.local/bin`; required
  before any helm run)
- lint: `helm lint charts/forgejo-runner`
- template (hermetic — the chart's `charts/` dir is empty by repo convention, so a
  bare `helm template` needs a copy-side dependency update):
  `rm -rf /tmp/opencode/forgejo-runner-tpl && cp -r charts/forgejo-runner /tmp/opencode/forgejo-runner-tpl && (cd /tmp/opencode/forgejo-runner-tpl && helm dependency update . && helm template forgejo-runner .)`
- test (contract suites, run per-directory — no unit-test suite in this repo;
  baseline = the POST-LANDING tree b7db9a59f per the merge review, all green
  except the admitted reds; re-verified on the branch tip b555e1120 at C05
  planning time — the two post-landing commits are docs-only, file-disjoint —
  `forgejo-build-charts` 45/45 and `forgejo-main-sync` 18/18 re-run green at
  b555e1120. **C06 adds legs** (to `forgejo-main-sync.sh` in the same test
  session fold: the t3/t5/t8/t9 guard/credential re-aims + the refspec /
  guard-class legs — the C05 legs stay untouched). **C07 (folded to the
  approved scope, D25–D29) adds TWO suites** — `forgejo-push-mirrors.sh`
  and `forgejo-push-argocd.sh` (new, each paired to its workflow) — and
  re-aims `forgejo-main-sync.sh` for the SEVEN-job / five-uniform-no-with-
  call shape (t2/t3/t5/t8/t9/t14/t17/t20 + the t18 re-cite duty),
  `forgejo-ci-surface.sh` (t1 six→EIGHT inventory + t6 auto-sweep verify +
  the family `select` grammar/non-membership legs), `forgejo-build-charts.sh`
  (select legs on the changes job + t45 recount over the two new files),
  and `forgejo-build-containers.sh` (the dispatch-input rename + select
  grammar legs). **C08 (D34) re-aims** `forgejo-push-mirrors.sh` (p5 to the
  one-vault pin + the retired-per-name grep law, p7 to the full-row roster
  schema, p8 to fake RECORDS over the executed scratch-bare battery with a
  scratch-copy retarget method + the new unset-vault / unknown-record /
  never-echo / metachar-gate legs) and the `forgejo-main-sync.sh` t5 area
  (header-pointer + retired-name zero pins; t3 verify-only). ci-surface and
  build-charts t45 are VERIFY-UNCHANGED: no new files (the roster stays in
  the script), push-mirrors keeps 2 run blocks; the p-suite ok-count moves
  with the new legs — measure, don't trust. **C10 (D39) re-aims again:**
  `forgejo-push-mirrors.sh` p5/p7 REWRITTEN (the script-URL-presence pins
  flip to zero-URL schema + notes pins; the scratch-copy battery method
  dies with D35(5) — direct `MIRROR_PUSH_TARGETS` injection against local
  bare repos, new executed legs targets-unset warn-green / field-count red
  / non-https red / CR-trim tolerance / dup-name first-wins / name-join
  matrix), p4 re-aimed, p8 x1–x11 + p9 survive re-keyed;
  `forgejo-main-sync.sh` t5 re-aim (both mirror keys bare-named in the
  pointer, qualified occurrences stay zero; t3/t18 verify);
  `forgejo-ci-surface.sh` t9 re-aim, t1 EIGHT + t3 + t5 verify-unchanged;
  `forgejo-build-charts.sh` t45 verify-unchanged (the script keeps exactly
  one `set -eu` line, push-mirrors keeps 2 run blocks); `tests/notes/`
  gains NO new suite (D40(10) — the new runbook's machine truths fold
  into p7; cf160-pointers must stay green over the added file). The
  p-suite ok-count moves again with the new legs — measure, don't trust.
  **C11 (D41) re-aims a THIRD time**: `forgejo-push-mirrors.sh` p5/p6/p7
  REWRITTEN (joined-records names flip to a dead-vocabulary zero-sweep; the
  filter-step contract + an EXECUTED shipped-python selector simulation incl.
  the secrets-last collision win; notes pins re-aimed to the three-key
  schema), p8's fixtures flip from env strings to jq-built pairs.json files
  (half-pair/TOKEN-only/BRANCH-only RED both directions, branch-default and
  PROXY_BACKUP segment law executed, four unconfigured warn-green fixtures,
  corrupt-JSON red; the C10 warn-green missing-token legs INVERT to red),
  p4 strip-source re-aim, p9 survives; `forgejo-main-sync.sh` t5 dead-key
  matrix GAINS the two C10 spellings (t3 verify, t18 re-cite);
  `forgejo-ci-surface.sh` t9 re-aim, t1/t3/t5/t10 verify (no new .forgejo
  files — the filter is a step, argocd-parity); **`forgejo-build-charts.sh`
  t45 RECOUNT: push-mirrors 2→3 run blocks, total 43→44 — pyyaml-measured,
  not asserted** (the brief's MEASURE law); `tests/notes/` still gains no
  suite; cf160-pointers green over the rewritten note. Counts move again —
  measure, don't trust. **C12 (D43) folds again**: `forgejo-main-sync.sh`
  t3/t5/t7/t8/t9/t13/t17/t20 RE-AIMED (six-job set + push-gh into the GONE
  names; GH pair exactly-once pin INVERTS to file-scoped zero; needs
  `[build-containers, build-charts]` byte-pin with the retired-gate
  message; truth-table rows prove sync runs unconstrained by push jobs;
  t18 EXTENDS to a live-cite sweep incl. coder-template-push's re-aimed
  `main-sync.yaml:<range>`), t1/t2/t4/t6/t10/t11/t12/t14/t15/t16/t19
  verify; `forgejo-push-mirrors.sh` p5/p7 doc-pin re-aims + GITHUB-shaped
  executed legs (BRANCH=main push lands refs/heads/main on the scratch
  remote; half-pair github red) — p1–p4/p6/p8/p9-verify; **`forgejo-build-
  charts.sh` t45 RECOUNT main-sync 3→1, total 44→42 — pyyaml-MEASURED
  (D44(5): the C12 launch brief's 3→2/44→43 was a miscount — push-gh
  carried TWO pipefail-headed blocks)**; ci-surface verify (t1 EIGHT
  unchanged — no file moves); notes: no new suite, three-URL pins ride p7.
  **C14 (D45/D46) folds once more**: C14a moves NO suite (probe lane, zero
  production diff; fleet verify-unchanged — the P-1 TABLE is the artifact,
  RESEARCH.md append); **C14b INVERTS `forgejo-main-sync.sh` t15** (the
  result-function BAN becomes a positive byte-pin of the P-1-selected gate
  arm with the FINDING-1 evidence in the message — frozen marker at
  7a3aa3e30), re-keys t17's simulator to the OBSERVED table (skipped→RUNS
  is the storm's regression tooth; failure/cancelled/role-false→SKIPS),
  re-aims t3/t20 partition pins to the compound `if:` (GUARD_WORK stays
  byte-identical as the parenthesized tail), verifies t16/t19/t9 (its
  function ban STANDS — OQ-C14-a territory); `forgejo-build-charts.sh` t22
  EXTENDS (belt static-shape pin + EXECUTED stub-helm failure sim: chart-
  named stderr, bounded tail, exit 1) and t45 VERIFIES **main-sync 1,
  build-charts 14, total 42 — MUST NOT MOVE (any drift = unintended shape
  change)**; ci-surface EIGHT fence verify (no file lands on main; the
  probe lived on a deleted dev branch). **C15 (D49) moved the counts
  itself** (job-set pins trio→quartet / 2→3 / 5→6 + per-lane shape legs;
  t45 recount 42→45 — those numbers live in the Chunks-table row + delta
  narrative below). **C16 (D52) folds again**: t45 RECOUNT — build-charts
  15→16, build-containers 12→14, coder-template-push 6→7, main-sync 1,
  TOTAL 45→49 (four `leg guard` blocks; the charts bump sentinel arm is
  INLINE — zero new blocks; pyyaml-MEASURED at plan time, MEASURE-wins
  stands); re-aimed pins = role-only job guards (containers RELEASE_IF/
  PR_IF INVERT, the `!= '[]'` short-circuit pin dies), 17 byte-pinned
  step-level guards, the `["none"]` sentinel on every executed empty-set
  leg (both detect scripts, the charts detect cases + the t46 fixture),
  t23 gains the role-roster + closure-simulation tooth.
  **C17 (the dind prevention package, owner GO 2026-12-02) folds once more**:
  t45 RECOUNT — build-charts 16→22, build-containers 14→18, main-sync 1→2,
  coder-template-push 7→10, TOTAL 49→60 (fourteen `dind debug toggle`
  blocks; pyyaml-MEASURED at plan time, MEASURE-wins stands); re-aimed pins
  = the dev-forgejo-runner dind-tag literals (t2 rendered-parse + t13
  grant-coupling, `29.9.2-dind`→`29.9.3-dind`) + a NEW gid-2375 re-check
  stamp leg, the `leg guard` steps[0] pins → steps[1], the lane-complete
  `len(steps)==1` pins → 2, and the t18 EVENT_SHA / t21 fan-entry live-cite
  re-cites (insertion shift, same-commit duty); NEW sweep legs = the toggle
  roster (shape invariants + counts 1/4/6/3) and the full timeout grid
  (19-job byte-map + exactly nine step-level 3-minutes + zero on the seven
  output-producing steps).
  **C18 (owner ruling 2026-12-02 — the dind debug LEANE) folds once more**:
  C17-A2 SUPERSEDED — the fourteen `dind debug toggle` blocks (md5-identical
  ×14, 14 lines each) are REMOVED byte-exactly (−196 lines across the four
  lane files: main-sync 273→259, containers 613→557, charts 866→782, coder
  393→351); ONE new dispatch-only `set-dind-debug.yaml` (~59 lines, string
  input `debug`, 10-cell static matrix, fail-loud curl, job timeout 5) joins
  the fleet. Re-aimed pins = leg guards back to `steps[0]`, lane-completes
  back to `len(steps)==1`, main-sync t10 (zero-curl returns) / t13 (1 run
  block) / coder w5 (vars whitelist `{ROLE, CODER_URL}`), t24 EVOLVES to the
  new-workflow leg (replaced, not added), t25 grid legs UNCHANGED, NEW t27
  (new-file job timeout 5), ci-surface t1 EIGHT→NINE fence, and the two
  positional re-cites (push-argocd:138 → build-charts:**97**; coder 268→**254**
  citing build-containers:**212-218**; coder:136 → main-sync:151-168
  unchanged). MEASURED counts: t45 TOTAL 63→**50** (nine files, 16/14/1/7/
  3/2/3/3/1), main-sync suite 26→**27**, the other four lane suites UNCHANGED
  (54/54/13) + dev-forgejo-runner 63 UNTOUCHED (chart zero-diff; C17-A1
  stands), timeout grid stands byte-for-byte (C17-A3 stands).
  **C19 (the D60 gate-scope fix) folds once more**: `forgejo-main-sync.sh`
  re-aims the SIX byte-pins of the old compound arm — **t3, t9, t15, t17, t20,
  t23** (measured at plan time by running the battery against a simulated C19
  tree: baseline 27 ok, exactly those six legs RED on the new shape, every other
  leg green) — to the NEEDS-SCOPED expressions `(!cancelled() &&
  (needs.X.result == 'success' || needs.X.result == 'skipped') && …) &&
  (GUARD_WORK)`, one clause per entry of each job's OWN `needs:` list, and ADDS
  **t28** (the gate-scope fence: zero `failure(`/`always(` in the file including
  prose, `!cancelled()` exactly twice, per-need coverage derived independently
  from `needs:`, byte-equal ROLE tails, `push-mirrors` in no `needs:` list AND in
  no gate clause). Suite 27 → **28**; **t21 goes RED until dev's one-line re-cite
  lands** (`main-sync.yaml:151-168` → `157-175`, file 259 → 274) — a dev duty,
  not a test edit. t45 does NOT move (main-sync 1 run block, TOTAL 50: zero new
  run blocks, zero new files, the ci-surface NINE fence intact); the other four
  lane suites and dev-forgejo-runner are UNCHANGED.
  **C20 (the /loglevel call-shape fix, runs #440/#444) folds once more**:
  `forgejo-main-sync.sh` **t24 ONLY** (measured at plan time with a staged
  fleet + `MAIN_SYNC_WF`: the proposed lane file halts the suite at exactly
  t24, t1–t23 green, the FAIL naming the dead curl token) — the TOKENS tuple
  re-aims the curl-flags byte-pin to `curl -sSf --fail-with-body -m 5 -H
  'Content-Type: application/json'`, adds the JSON-string-body token (`-d`
  with the escaped-quote `"$LEVEL"` form) and the write-out token
  (`-w` with `http=%{http_code}`), plus the negative pin that the old
  escaped-quote LogLevel object body is gone; the `||`-ban, `if:`-walk,
  vault and supersession sweeps pass over the new bytes unchanged. Suite
  STAYS **28 ok** (no leg added); t27, t45 (set-dind-debug 1 block, TOTAL
  50), the ci-surface NINE fence and the coder w12 sweep are
  verify-UNCHANGED. Mutation teeth pre-proven 6/6 (object-body revert, `-H`
  drop, `--fail-with-body` drop, `-w` drop, `|| true` append, `-sSf`→`-sf`).
  The lane file moves 59 → **62** lines measured (dispatch-only, matrix,
  timeout-5, fail-loud construction all stand — ruling A unchanged).
  **C21 (the flag-cluster fix, curl#9221 post-land evidence) folds once more**:
  `forgejo-main-sync.sh` **t24 ONLY** — the post-land re-dispatch died with
  `curl: option --fail-with-body: is badly used here` exit **2** (USAGE error,
  request never sent: `-f` and `--fail-with-body` are mutually exclusive,
  curl/curl#9221, and the runner's curl 8.5.0 sits in that window). The TOKENS
  curl byte re-aims `-sSf`→`-sS`; the negative pin `'curl -sSf' not in run`
  joins the object-body and plain-`-sf` fences (the f is banned); and the leg
  gains the **exec sub-leg** — the new verification law: the lane's EXACT curl
  statement is extracted from the parsed file, the ONE `/var/run/docker.sock`
  literal retargeted (count-1 assert), and the bytes EXECUTED under
  `bash -euo pipefail` against a local AF_UNIX stub daemon — 200 empty body →
  exit 0 + `http=200` (+ wire capture application/json + `"debug"`), 400 + JSON
  error → exit 22 + body printed + `http=400`, no socket → exit 7 + `http=000`;
  the leg asserts curl ≥ 7.76.0 and prints the version (workspace 8.18.0 at
  plan time), never faking the leg. Measured: baseline 28 ok; C21 lane halts
  the CURRENT suite at exactly t24; re-aimed battery PASS on the new bytes /
  RED on the f-carrying file; mutations 4/4 bite (f re-add, --fail-with-body
  drop, `|| true` append, `-H` drop). Suite STAYS **28 ok** (leg INSIDE t24,
  no t29); t27, t45 (TOTAL 50 unmoved), w12 and the NINE fence verify-UNCHANGED
  (build-charts 54, coder 13 measured green at plan time). Lane file **62 →
  63** lines measured (+1 dated line; MEASURED zero header-sentence re-truth —
  no comment names a fail flag; ruling-A note + both dated lines byte-kept).
  **C22 (owner ruling 2026-12-04 — the lane RETIREMENT + the chart debug switch)
  folds once more**: `set-dind-debug.yaml` is DELETED (§R8/D64: POST /loglevel
  never existed — the lane could only ever print informed 404s) and the lever
  becomes the chart's `runner.dind.debug` daemon.json switch + the owner-run
  SIGHUP runbook (DECISIONS D65). `forgejo-main-sync.sh` DELETES t24 (lane pins +
  the C21 exec sub-leg — the exec-vs-stub LAW survives as a pattern in D62/D65,
  its only instance retires with the lane) AND t27 (lane timeout), plus FIVE
  prose re-truths (header C18/C22 paragraphs, the purely-static paragraph loses
  its exec-leg exception, the t10 python message + ok line, the t28 fragment-join
  cite): suite 28 → **26 MEASURED**, every other leg byte-identical.
  `forgejo-build-charts.sh` t45 drops the lane from FILES/EXPECTED (NINE→EIGHT)
  and TOTAL 50→**49 MEASURED** (suite STAYS 54). `forgejo-ci-surface.sh` t1
  FJ_SET NINE→EIGHT — set-equality is the deletion's primary tooth (designed-RED
  pre-deletion measured; a re-added lane file dies here and a bolted-in toggle
  block dies in t45 — the regrowth fence is now STRUCTURAL).
  `coder-template-push.sh` re-truths the w5 whitelist comment (13 ok unchanged).
  `dev-forgejo-runner.sh`: t16 gains the 4th null-out
  (`app-template.persistence.dind-config=null`) + the host-render dind-free
  witness, and NEW **t22** renders BOTH ways (daemon.json exactly-minimal +
  ignore annotation + non-subPath /etc/docker mount + pod-spec identity across
  the flip + host-gate teeth): **63 → 66 ok MEASURED**. `gpu-forgejo-runner.sh`
  g7 gains the SIXTH class (the debug-switch value-exact line sets, file-scoped,
  add-side only; the g7 version-drift standing admit stays byte-equal — C22
  lines exempted). Chart: values.yaml `runner.dind.debug` + `persistence.dind-
  config` (378→412), NEW `templates/configmap-dind-config.yaml` (20 lines),
  secret-runner gate +3; renders MEASURED: debug=false adds EXACTLY 3 hunks
  (CM doc + dind 2-line mount + 3-line volume), debug=true moves the daemon.json
  value line ONLY. Landing pays ONE structural rollout (the mount; owner-
  windowed); every later flip is restart-free; automation zero.
  Again: measure, don't trust:
  `bash tests/services/dev-forgejo-runner.sh` (62 ok — main's reverted suites,
  green at landing)
  `bash tests/services/gpu-forgejo-runner.sh` (22 ok — main's reverted suites,
  green at landing)
  `bash tests/services/forgejo-build-charts.sh` (45 ok)
  `bash tests/services/forgejo-main-sync.sh` (18 ok; 21 ok lines at the
  C06-staged shape — C07 re-aims to the seven-job set)
  `bash tests/services/forgejo-push-mirrors.sh` (C07's new paired suite —
  static pins + the executed mirror-push battery)
  `bash tests/services/forgejo-push-argocd.sh` (C07's second new paired
  suite — the moved vault/invocation/posture legs + the executed
  select-projection legs)
  `bash tests/services/forgejo-build-containers.sh` (49 ok + **admitted red d21**
  — byte-inherited from main, the owner-roll content at b4c51d0e7; admitted,
  excluded from chunk gates)
  `bash tests/services/forgejo-builder-bootstrap.sh` (20 ok)
  `bash tests/services/forgejo-renovate.sh` (10 ok)
  `bash tests/services/forgejo-ci-surface.sh` — **admitted pre-existing red t4**
  (stale `docker-build.yaml` prose in `skills/seaweedfs-debug/` — cf-55 D44
  admitted-reds class, unrelated to this thread; t1–t3 green); review gates a
  chunk on the legs that chunk's change owns, not on these base reds.
  **C23–C28 plan-round re-note (2026-12-04, tip f7f50e60f — MEASURED, outputs in
  `/tmp/opencode/cf159-c23-plan/`):** `forgejo-main-sync.sh` **26 ok**;
  `forgejo-build-charts.sh` **54 ok** (t45 TOTAL **49**/eight files);
  `forgejo-build-containers.sh` **54 ok + admitted d21**; `forgejo-ci-surface.sh`
  **3 ok, halt-t4 admitted**; `forgejo-builder-bootstrap.sh` 19 ok + admitted b9
  (external wekan-mcp README); `forgejo-renovate.sh` 10; `forgejo-push-mirrors.sh`
  17; `forgejo-push-argocd.sh` 9; `tests/coder/coder-template-push.sh` **13**;
  `tests/coder/coder-template-detect.sh` 16; `tests/coder/coder-template-push-
  script.sh` 7; `dev-forgejo-runner.sh` 66; `gpu-forgejo-runner.sh` 18, halt on the
  g7 version-drift admit. aislop 0/0 at tip. Executed tag-law sims (real git
  2.56.1): version-sort/rollover, empty lineage, peel, git-enforced D/F fatality,
  tag push + identical re-push classify — all in the D67/D68 evidence. Live
  probes: forge repo **0 tags**, `ci/last-built` = 086ddf896f (re-read at seed
  time — never pin), main 556e7eb076, forge helm index anonymous-200/74 entries,
  container registries anonymous-401 (bootstrap containers half = owner
  credential). Per-chunk fold rosters live in `chunks/C23.md`…`chunks/C28.md`;
  measure, don't trust.
- quality gate: `npx aislop` (CI: `aislop ci --changes` — every touched file must
  clear the score floor with no error-severity findings)
- docker build: `docker build => no-daemon, CI-deferred` (no container changes in
  this ticket; the line is the designed passing shape, cf-77)

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Carry the C18 runner fix into the working tree (+ cluster-reconcile observation leg) | M | 1 | [] | the urgent breakage; file-disjoint from the workflow chunks; the card's priority orders it first |
| C03 | Scope chart packaging to the changed set | M | 2 | [] | independent of C01 (chart+tests vs build-charts.yaml); first owner of build-charts.yaml in the re-ordered sequence |
| C04 | Unify the builder family (gate shape, context, repo-add) | L | 3 | [C03] | same file (build-charts.yaml) + the package-leg comment re-truth; sequential review gates keep the suite green between chunks |
| C02 | Quiet-by-default / DEBUG-gated output (evidence-driven; errexit untouched) | M | 4 | [C03, C04] | its build-charts.yaml legs (fetch-quiet, output capture) must wrap the settled package-step shape (C03) and the extracted repo-add script (C04) so the suite re-aims once against the final shape (DECISIONS D6) |
| C05 | Post-landing delta: the no-op-fan marker fix (F1 empty-`sha=` write + the F3 sanitizer port, owner-ruled) | M | 5 | [] | content-disjoint from the settled chunks; file-level sequence on `build-charts.yaml` lands on the C02/C03/C04 settled shape (the bump job region is otherwise untouched by C05 — the `nothing to bump` branch is outside the C02 capture and C04 gate shapes), so the settled pins (t22/t37 heal, t42 capture, t6 repo-add) must stay green |
| C06 | main-sync push-model change (D13 guard flip to prod-or-dev + D14 two prod-only `upstream`-branch backup pushes replacing `push-dev`) | M | 6 | [C05] | same-file sequence on `main-sync.yaml` after the C05 sanitizer region lands — C06 owns the header / guard lines / push jobs, C05 owns the advance-marker region (disjoint regions; C06's suite re-aims run against the C05-ported tree, D15 design decisions recorded) |
| C07 | D18 push fan-out redesign (as approved): TWO new called fan-out workflows — `push-mirrors.yaml` (+`scripts/mirror-push.sh`) replacing C06's two push jobs, `push-argocd.yaml` extracting sync-fanout with the D59 gate byte-equal on the caller — + the unified build-time `select` input across the five item-set workflows (D20–D29; OQ-C07-b/c open) | L | 7 | [C06] | same-file sequence on `main-sync.yaml` atop the C06-STAGED tree — C07 deletes the two push jobs C06 authored, converts the inline sync-fanout job to a call job, and lands the `select` family grammar across the builders + both new workflows; one cohesive family change, one review gate |
| C08 | D34 dynamic vault discovery for push-mirrors: the four per-name envs are replaced by ONE `MIRROR_PUSH_TOKENS` vault (name:token records) + the checked-in roster full rows (name\|branch\|url) in `scripts/mirror-push.sh` | M | 8 | [C07] | reworks the C07-SHIPPED fan-out: the workflow env block, the script table/matching and the p-series/main-sync t5 pins are one contract that must move in one commit set; D34 supersedes the D15(4)/D16 per-destination placements, so the suites re-aim together with the files (design calls D35) |
| C10 | D39 config-driven mirror roster: the checked-in `name\|branch\|url` TABLE is RETIRED — destinations come from `vars.MIRROR_PUSH_TARGETS` joined by name to the unchanged `MIRROR_PUSH_TOKENS` vault; zero URLs in script+workflows; NEW owner runbook `.agents/notes/2026-11-30-mirror-push-config.md` | M | 10 | [C08] | same-file sequence on `mirror-push.sh` + `push-mirrors.yaml` over the C08-shipped contract: the TARGETS parse/postures, the env mapping, the header truths and the p-series re-aim are one contract moving in one commit set; D39 supersedes D35(1)/(5), so the suite method (scratch-copy → direct env injection) re-aims with the files (design calls D40; C09 was the wave-9 integration round — merge, no chunk file) |
| C11 | D41 argocd-R8 config structure: the joined-records grammar is DEAD VOCABULARY — per-destination key triples `MIRROR_PUSH_<NAME>_TARGET`/`_TOKEN`/`_BRANCH` (vars/secret/optional-var, default `upstream`) discovered via the push-argocd toJSON filter step into a 0600 pairs file; fleet-blind; half-pair RED both directions | M | 11 | [C10] | supersedes C10's config surface ON TOP (the C08-over-C07 pattern, owner-ruled): the script parse, the new filter step + case-gating, the notes schema and the p-series fixtures are one contract that must move in one commit set; the t45 recount (push-mirrors 2→3, total 43→44) rides the same fold (design calls D42) |
| C12 | D43 push-gh job DELETED — the GitHub twin becomes a mirror destination (`MIRROR_PUSH_GITHUB_TARGET/_TOKEN/_BRANCH=main`); push-argocd needs drops push-gh ([build-containers, build-charts] — the D59 ordering gate RETIRED BY RULING, builder-wait half stands); honest re-truths everywhere | M | 12 | [C11] | operates on the C11-shipped fan: the twin rides the three-key surface with ZERO script logic (D44(1)), so the job surgery, the main-sync narration, the runbook §3/§7 update, the coder-template-push anchor re-cite and the t-series recount are one contract in one commit set; t45 recount main-sync 3→1, total 44→42 MEASURED (D44(5) corrects the brief's 3→2/44→43) (design calls D44) |
| C14a | PROBE P-1: the needs-context expression family (skip cascade, !failure()/always(), needs.*.result values, precedence) measured on the dev instance via a throwaway branch-push workflow — zero production change | S | 13 | [C12] | pure data-gathering for C14b (D45's probe-before-bet: the gate shape ships PINNED to what the probe proved — this chunk exists so C14b never bets on unproven act/Forgejo semantics, the D9 trap); owner fire leg, branch self-deletes |
| C14b | THE FIX: advance-marker gate runs on success-or-SKIPPED needs, frozen on failure/cancelled (FINDING-1 — belt frozen at 7a3aa3e30, bump storm); bump self-heal dies LOUD (chart-named stderr tail, FINDING-2) | M | 14 | [C14a] | the gate arm is SELECTED FROM THE P-1 TABLE (primary (A) `(!cancelled() && !failure()) && (guard)`, fallback B'-via-always, escalation if both die — D46(2)/(11)); the t15 function-ban INVERTS to a positive byte-pin, t17 sim re-keys to the observed table, t22 gains the belt legs; t45/EIGHT counts must NOT move [V] (design calls D46) |
| C15 | THE WRAPPER CLOSE (D49): each called lane gains ONE always-materializing terminal `lane-complete` job (no if:, needs the lane root, echoes the changed set, exits 0 — "nothing to build IS a success"); main-sync advance-marker comment re-truth ONLY (root cause = unclosable call wrappers, run #430); C14b arms byte-frozen | M | 15 | [C14b] | the close shape rides the C14b-LANDED tree — its arms/needs (main-sync :172-173/:250-251) are byte-frozen [V] pins of this fold, and the re-truth lands on the C14b-narrated advance-marker comment region; suite fold: three job-set pins +1 (containers 3→4, coder 2→3, charts 5→6) + per-lane shape legs + t45 MEASURED recount 42→45 + main-sync's ONE new cross-file structural tooth (every gated callee ENDS in a no-if: terminal needing the always-runs root); D49 falsification table + tense law in the chunk (design is owner-ruled — recorded, not re-designed; routing per D50) |
| C16 | THE MATERIALIZATION FIX (D52 + #434 addendum): ZERO conditional skips inside the three gated callees — job `if:` role-guard-only (containers/coder work legs byte-equal to their root guard; charts' prod guards stand), every skip decision STEP-level (`leg guard` echo step + 17 byte-pinned step `if:`s), the `["none"]` detector sentinel kills the zero-cell matrix (both detect scripts + the charts inline detect; bump inline arm keeps F1); lane-completes stay byte-shaped (comment re-truth only); main-sync comments-only | M | 16 | [C15] | the poison roster AND the fence both ride the C15-shipped tree: the lane-complete terminals + the t23 close-fence that C16 re-truths/evolves are C15's, the C14b arms stay byte-frozen, and the coder live cite `main-sync.yaml:148-164` must keep resolving; the sentinel moves the two detect scripts + the charts detect producer + their executed legs as ONE contract with the step-guards and the guard byte-pins (one commit-set contract, C08-over-C07 pattern; design calls C16-1..C16-9; #434 law: every `needs:` byte-untouched — needs-skips materialize; bump-red = dind blip, not scope) |
| C17 | THE DIND PREVENTION PACKAGE (owner GO 2026-12-02, full package): chart dind pin `29.9.2-dind`→`29.9.3-dind` + the gid-2375 re-check evidence stamped in the supplementalGroups comment (moby#54017 daemon-wide API stall FIXED in 29.9.3, R7 Q1); ONE `dind debug toggle` step (`vars.DIND_DEBUG`→dockerd `/loglevel` runtime flip, unfailable `-m 5`+announce, NO chart `--debug` — owner ruling) as FIRST step of all 14 step-bearing jobs across the four workflows; job-level `timeout-minutes` on all 19 jobs (p95×1.5, call jobs 90 owner-call, 10-min floor); step-level `timeout-minutes: 3` on ONLY the nine output-free echo steps (5 `diag` + 4 `leg guard`) — NEVER on the seven output-producing steps (forgejo/runner #1715 drops a killed step's output writes — the C05 unresolved-literal class) | M | 17 | [C16] | the toggle/timeout roster IS the job+step roster C16 shipped: the leg-guard `steps[0]` pins re-aim to `steps[1]`, the lane-complete `len(steps)==1` pins → 2, t45 recounts 49→60 (+14 toggle blocks), and the t18 EVENT_SHA / t21 fan-entry live cites shift and re-cite in the same commit; the C14b compound arms, every `needs:` line, the C05 sanitizer region, the 17 C16 step-guard bytes and the lane-complete bodies stay byte-frozen; main-sync's five `uses:` call jobs cannot carry steps (engine truth — pinned so nobody "fixes" it); design calls C17-1..C17-8 recorded in chunks/C17.md (the launch brief scoped DECISIONS.md out of this round — coord may mirror) |
| C18 | THE dind DEBUG LEANE (owner ruling 2026-12-02: "that change is excessive"): REMOVE all 14 in-lane `dind debug toggle` steps (C17-A2 SUPERSEDED — byte-exact 14-line blocks, md5-identical ×14; −196 lines) and replace them with ONE dispatch-only `set-dind-debug.yaml` (string input `debug`: exactly 'true'→`{"LogLevel":"debug"}`, anything else→info; 10-cell static matrix over the capacity-1 poller slots, fail-loud `curl -sf -m 5` POST with NO `||` arm, `fail-fast: false`, no `if:` anywhere, no ROLE guard, job timeout 5). C17-A1 (dind pin + stamp) and C17-A3 (timeout grid) STAND UNCHANGED | M | 18 | [C17] | the removal roster IS the C17-shipped step roster and every pin it re-aims (leg guards → `steps[0]`, lane-completes → 1 step, t10/t13/w5, t24→new-workflow leg, t45 63→50 NINE files, ci-surface EIGHT→NINE) is a C17 shape; the two positional re-cites (build-charts :111→:97, coder 268→254 citing 212-218) move in the same commit under D44(7); design calls C18-D1..D8 in chunks/C18.md (DECISIONS.md scoped out — coord may mirror) |
| C19 | THE GATE SCOPE FIX (D60): job-level `failure()` is RUN-WIDE on Forgejo 15.0.10 (run #438: `push-mirrors` red on an expired mirror PAT froze `advance-marker` AND `push-argocd` with every need green) — both gated callers move to NEEDS-SCOPED `if:` expressions, one `(needs.X.result == 'success' || needs.X.result == 'skipped')` clause per entry of the job's own `needs:` list, `!cancelled()` and the byte-equal ROLE tail preserved | S | 19 | [C18] | same-file sequence on `main-sync.yaml`: it rewrites the two C14b compound arms inside the tree C18 landed, and the six byte-pins the fold re-aims (t3/t9/t15/t17/t20/t23) are exactly the C14b/C15-era shapes as C18 left them; the one-line fan-entry re-cite in `coder-template-push.yaml` moves in the same commit under D44(7) (design calls C19-D1..C19-D6 in chunks/C19.md; DECISIONS D60) |
| C20 | THE /loglevel CALL-SHAPE FIX (runs #440 vs #444, byte-identical lane file): 8/10 green on `29.9.2-dind`, uniform `curl exitcode '22'` reds on (presumed) `29.9.3-dind` — prime suspect moby 28+/29.x strict POST Content-Type (HYPOTHESIS; the post-C20 dispatch is the observation). `set-dind-debug.yaml` sends the Engine API contract (`Content-Type: application/json` + JSON-string body `"debug"`) and the red cell becomes INFORMED (`--fail-with-body` + `-w '\nhttp=%{http_code}\n'` — the C18 `-f`-discards-body gap closed); fail-loud ruling A + C18-D5 semantics UNCHANGED; 59→62 lines | XS | 20 | [C19] | the lane file and the ONE t24 leg whose TOKENS tuple pins the curl bytes ARE the C18-shipped, C19-left shape — measured: the staged new file halts the suite at exactly t24, everything else verify-only (t27/t45/w12/NINE fence unmoved) (design calls C20-D1..D4 in chunks/C20.md; DECISIONS D61) |
| C21 | THE FLAG-CLUSTER FIX (curl#9221, post-land evidence): the owner's post-C20 re-dispatch died at `curl: option --fail-with-body: is badly used here` exit 2 — `-f` and `--fail-with-body` are MUTUALLY EXCLUSIVE (an alternative, not a companion) and the runner's curl 8.5.0 usage-exits BEFORE sending. Run block `-sSf`→`-sS` (the f dropped; `--fail-with-body` IS the fail flag — 22 on ≥400 + body printed); everything else byte-identical; ONE new dated line; and the NEW VERIFICATION LAW: t24 EXECUTES the lane's exact curl bytes against a local AF_UNIX stub daemon (200/400/no-socket) — pinned bytes != executed bytes | XS | 21 | [C20] | the lane file and the ONE t24 leg are the shape C20 landed — measured: the C21 lane halts the current suite at exactly t24; re-aimed battery PASS new / RED old; mutations 4/4 bite; the fold is one leg and the suite STAYS 28 ok (exec leg inside t24, no t29); the exec leg additionally proves the C20 JSON contract on the wire (design calls C21-D1..D4 in chunks/C21.md; DECISIONS D62) |
| C22 | THE LANE RETIREMENT + CHART DEBUG SWITCH (owner ruling 2026-12-04 on the §R8 verdict — `POST /loglevel` never existed on any Engine release): DELETE `set-dind-debug.yaml` (63 lines, terminal-dead — every dispatch could only print the same informed 404) and move the lever to the chart: `runner.dind.debug` (bool, default false) renders the release-named `<release>-dind-config` ConfigMap daemon.json `{"debug": <bool>}` (MINIMAL by law — a file key duplicating a flag is refused at reload; dind args stay exactly `[--mtu=1450]`) mounted into the dind sidecar at /etc/docker WITHOUT subPath (kubelet propagation) + `reloader.stakater.com/ignore` (live v1.4.22 — auto-reload must not roll the fleet on a flip) + the owner-run SIGHUP runbook, documented, never automated (PID-ns wall) | S | 22 | [C21] | same-file sequence on the lane + the six suites + the settled chart: every folded pin (t24/t27, t45's 50 and the NINE fence, w5, t16, g7's class list) is the C18/C20/C21-shipped shape this chunk re-aims in one commit set; the host-mode gate, the render legs and the g7 class must move WITH the 3-file chart hunk (one contract; design calls C22-D1..D6 in chunks/C22.md; DECISIONS D65) |

| C23 | THE TAG-STATE HELPER (D67/D68): `scripts/forgejo-tag-state.sh` — ONE implementation of the D66 tag law (`latest` derive-latest with `--sort=-version:refname` (lex sort MEASURED wrong), `next-version` per-object walk (same-month N+1 / older→STAMP.1 / ahead-of-clock die loud / empty→exit 3), `changed` per-object path-scoped diff set with first-fire include + `["none"]` sentinel, `mint` grammar-verified create-if-absent + peel verify + push + remote-divergence red, zero force) + a NEW executed scratch-repo suite (real tags, real bare remote, lex-trap fixture, D/F git-fatality leg) + the t45 script-roster gain (TOTAL 49 unmoved — zero workflow bytes) | M | 23 | [] | a new file + a new suite: zero production behaviour change, independent of the C22 closure (different files); every later chunk consumes this helper, so it lands first |
| C24 | THE BOOTSTRAP (D71): `scripts/cf159-tag-bootstrap.sh` — seed `charts/<name>/<latest>` from the anonymously-readable forge helm index ([R9-4] re-verified 200/74 entries) and `containers/<name>/<20yy.M.N>` from the two registries' tags/list (credential-bounded [R9-5], owner-run), ALL peeling at the LIVE marker sha (re-read, never pinned; marker absent → refuse), idempotent, `--only` staged, `--dry-run`; the runbook note carries the per-instance law + the ruling-7 tag-protection early probe; executed suite over `file://` remotes with fixture index/tags | M | 24 | [C23] | the script calls the C23 helper's mint/grammar (shared law, zero drift); touches no workflow — landing-order-free beside C25 |
| C25 | THE CHART LANE CUTS OVER (D66 rulings 1/3/4/6, D69/D70): per-object detect (`git diff <derived-latest> HEAD -- charts/<name>`, first-fire include, shadow-compare announce vs the still-live marker = the flip witness), per-object ledger bump (union-max/tree-walk dies; the bump COMMIT stays ruling 4/8; empty-ledger tree fallback + announce; collision belt stays), ONE new `publish-tag` job (last-declared before `lane-complete`, needs the publishers, mints at `bump_sha` with RAW capture + per-object Chart.yaml peel verify, role-guard-only `if:`), `build-charts` GAINS the `workflow_dispatch`+`select` arm (ruling 6 — dispatch green moves the pointer BY TAG); `advance-marker` byte-untouched (rollback belt) | L | 25 | [C23] | the bump/detect/mint steps are helper consumers; coord-gated owner leg: the C24 bootstrap RUN (prod instance) precedes this landing; the ledger pattern lands here first so C26 is a precedent-follow |
| C26 | THE CONTAINERS JOIN (D66 ruling 2/3): detect resolves the ledger once → `nmap` job output (build jobs stay shallow — the t12 wall); the ghcr+forge union-max N-walk DIES (registries become checked, not read), the bounded per-side manifest belt SURVIVES (publish-green/mint-red race); calendar tags `:yy.mm.N`/`:latest`/`:main` byte-frozen; new final step mints `containers/<name>/<20yy.M.N>` at the event sha on green (dispatch hatch already exists — ruling 6 free); `forgejo-container-detect.sh` loses `next-n`; SKILL + rulesync/AGENTS re-truth in-commit | M | 26 | [C25] | same ledger pattern second, review-settled first (detect-shape, mint posture, suite method); disjoint files but deliberate sequencing |
| C27 | THE DETECT CUTOVER COMPLETES + CODER JOINS (D73 flip; D72 fork executed per owner ruling): containers detect drops the marker/payload chain for the per-object base; coder adopts `templates/<name>/<20yy.M.N>` state-only tags (sha-named template versions UNTOUCHED — ruling-2 parenthetical; Fork A planned, owner's call gates the chunk); after this chunk NO workflow reads the marker (it keeps advancing — the C28 belt); docs pairing rides (notes, SKILL, rulesync) | L | 27 | [C26] | same-file sequence on `build-containers.yaml` + `forgejo-container-detect.sh` whose C26 shape this re-aims; landing gates: ≥1 green fan with a clean C25 shadow line + the recorded D72 ruling |
| C28 | THE MARKER RETIREMENT (D66 consequences, D73 step 4): `advance-marker` DELETED (main-sync six→five jobs, zero `git push` in the file), the C05 sanitizer family dies (successor = the C25 peel-verify), the build-charts resolver + shadow scaffolding + workflow_call `bump_sha` output die (bump's step output stays), dead-vocabulary sweep to three pinned survivor classes, `push-argocd`'s needs-gate byte-unchanged (D66's named consequence), rulesync re-truth; owner legs: delete `refs/heads/ci/last-built` after ≥2 green fans, bootstrap the dev instance | M | 28 | [C27] | same-file sequence on `main-sync.yaml`; the zero-reader precondition is C27's; the ≥2-green-fans observation is coord-enforced before landing |

Ids keep the draft names; the table is listed in wave order.

## Wave order
1. C01
2. C03
3. C04
4. C02
5. C05
6. C06
7. C07
8. C08
9. — C09 was the wave-9 integration round (D37/D38: merge origin/main, no chunk file; landed by the owner — cf-159 + cf-140 + cf-161 are all in main at ba51d9788, the C10 base)
10. C10
11. C11
12. C12
13. C14a
14. C14b
15. C15
16. C16
17. C17
18. C18
19. C19
20. C20
21. C21
22. C22
23. C23
24. C24
25. C25   (coord-gated: the C24 bootstrap must have RUN on the prod instance first — owner leg)
26. C26
27. C27   (coord-gated: ≥1 green fan with a clean C25 shadow line + the owner's D72 coder-fork ruling recorded)
28. C28   (coord-gated: ≥2 green post-C27 fans with tag pushes landed; owner deletes the marker branch after)

## Post-landing delta (C05 + C06 + C07 + C08 + C10 + C11 + C12 (+C13 micro) + C14 + C15 + C16 + C17 + C18 + C19 + C20 + C21 + C22 + C23 + C24 + C25 + C26 + C27 + C28 — added at the owner's reopen after the merge landed; C09 was the integration round; C13's record lives in chunks/C12.md; C23–C28 are the D66 tag-era PLANNED paragraphs (2026-12-04) — fold with MEASURED numbers at landing)

The owner merged the ticket (clean fast-forward at b7db9a59f) and the first
post-merge no-op chart fan red on `advance-marker` — diagnosed in
`DIAGNOSE-MERGE.md` (P1 = the platform's `uses:` job UI shape, runbook note
only; P2 = a REAL but PRE-EXISTING marker bug: act 13.2.0 leaves an
unresolved `steps.bump.outputs.sha` chain as a literal that bash dies on
before the D54 event-sha fallback can run; every no-op fan reds until fixed).
Owner rulings (DECISIONS D9): **F2 = "keep skip + F3 belt only"** (the bump
job stays needs-skipped on no-op fans; D47.1 full-tree self-heal stays
skipped there — accepted consequence); the fix = F1 (the explicit empty
`sha=` write on the `nothing to bump` branch, the 1ada03a50 no-write
lineage) + the F3 consumer-side sanitizer in `main-sync.yaml`, ported
BYTE-FAITHFULLY from the owner-landed `2c3a2d301` (the same fix already on
origin/main, pinned by its t14 — see the DECISIONS D9 record for the shape
ruling). `event_name` inconsistency = record-and-watch (DECISIONS watch note
only, no chunk, no research).

**origin/main moved past the landing** (recorded, NOT re-based/merged — git
writes are the coordinator's, the landing leg is the owner's): the tip is
`2c3a2d301`, 20 commits beyond b7db9a59f — the cf-139 ArgoCD fan-out rework
chain (22-row env enumeration C10, fleet-blind blobs+filter C13/C14, the
`EVT_REF` fold) + the deploy-incident sanitizer `2c3a2d301`. The delta touches
`main-sync.yaml` (the rework region + the sanitizer hunk) and re-pins
`tests/services/forgejo-main-sync.sh` (a 940-line rewrite carrying t14);
**zero** delta on `build-charts.yaml` / `forgejo-build-charts.sh`. At
landing, main's side wins the cf-139 rework region (a separate landed ticket,
the D10 precedent); the advance-marker region is byte-identical on both sides
after C05's port; the `forgejo-main-sync.sh` landing reconciliation (our
t1–t19 vs main's re-pinned suite) is an owner landing-leg call.

**C06 — the push-model change (owner rulings D13/D14, recorded in-message
during the C05 test wave):** (D13) every `main-sync.yaml` job guard becomes
contains-based membership over {prod, dev} so the fan's work jobs run on
either stage — `push-gh` alone stays prod-only; unset ROLE still fires
nothing (the file's narrow polarity law). (D14) the `push-dev` main→main
mirror is REPLACED by two prod-only push jobs taking prod-main content to
the `upstream` branch on the dev instance repo and the separate Proxy-
Backup repo (deliberate cross-repo backup, owner-ruled) — never force, the
D54-era classify posture, credentials instance-side (the dev repo reuses the
existing `PUSH_URL_DEV` / `PUSH_TOKEN_DEV` placement; the distinct Proxy-
Backup repo gets its own owner-minted write-PAT placement — D15).
**[SUPERSEDED-NOTE 2026-11-29: D34 replaced the per-name placement pairs (the
`PUSH_URL_*`/`PUSH_TOKEN_*` shape of this paragraph) with the one-vault +
checked-in-roster discovery shape — see the C08 paragraph below and DECISIONS
D34/D35; the paragraph stands as the C06-era record.]** Design
decisions (job shape, names, credential split, the marker + double-publish
assessment) are in DECISIONS D15. The marker interaction is assessed SAFE
(the marker is Forgejo-local per instance — the dev instance develops its
own local `ci/last-built`; the D53/D54 law is untouched, not re-derived)
and double-publish is assessed SAFE (every shared destination keeps a single
prod-only writer; the FF/classify law intact) — both recorded in D15 + the
chunk, no open question minted.

**C07 — the push fan-out redesign + the unified build-time select input
(owner ruling D18, recorded after the C06 review round; C06 commits as
reviewed or stays staged — the commit denial is on record, FRICTION
2026-11-28 — C07 is authored on top of the staged tree).** D18 part 1/2:
C06's two per-destination push jobs are REPLACED by ONE fan-out in its own
called workflow — `.forgejo/workflows/push-mirrors.yaml` (workflow_call +
workflow_dispatch), structured on sync-fanout's collect-then-process shape
with the target BRANCH as a per-destination config field; main-sync keeps
one `push-mirrors` call job in the prod-only guard class (D14's
"pushes remain prod only" survives; the D13 five-work-job flip STANDS; the
C05 sanitizer region byte-untouched). D18 part 3: all four family
workflows (build-charts, build-containers, coder-template-push,
push-mirrors) gain ONE unified `select` input — blank = today's behavior,
`all` = the full set bypassing the marker diff, a single item or comma-
separated list (per-item whitespace trim) = exactly those; main-sync's own
dispatch input forwards to all four (the fan as the natural build-time
entry — recommended, flagged for ratification). Design decisions are
DECISIONS D20–D24 (names/homes, the select spec, the forwarding shape, the
attempt-all-then-aggregate-red per-leg posture, and the `all`-obeys-the-
marker-advance recommendation); the `uses:`-rendering research round (D18
part 4) runs separately and C07 does not design around its outcome — a
call-topology follow-up is possible (Risks in the chunk). **Approval round
(D25–D28): OQ-C07-a CLOSED — sync-fanout IS extracted into
`.forgejo/workflows/push-argocd.yaml` (D25's name), the D59 needs-gate and
the work-class guard staying BYTE-EQUAL on the caller job; the `select`
family scope is the five item-set workflows (build-charts, build-containers,
coder-template-push, push-mirrors, push-argocd) with per-workflow inputs
only — main-sync takes no input and forwards no `with:` (D27, voiding the
D22 forwarding design); `all` OBEYS the D54 marker law as ratified (D28).
Fold decisions in DECISIONS D29. STILL OPEN: OQ-C07-b (D26 named main-sync
in the scope, D27 bars it an input — the narrow reading recommended, the
far job-name-gating reading costed, not silently picked) and OQ-C07-c
(renovate + builder-bootstrap are underdefined edge members — recommended
out of C07, follow-up-card territory).**
**[SUPERSEDED-NOTE 2026-11-29: D34 corrected C07's push-mirrors CREDENTIAL
shape — the four per-destination envs D20(3) derived from the table names are
replaced by ONE `MIRROR_PUSH_TOKENS` vault + the roster full rows; the D20
fan-out home, the D23 posture and the table's authority SURVIVE, re-keyed —
see DECISIONS D34/D35 and C08 below. The paragraph stands as the C07-era
record.]**
**[SUPERSEDED-NOTE 2026-12-01 (the D59 leg): D43 retired the GitHub-ORDERING
half of the D59 caller gate — "Drop the gate entirely" — the caller needs are
now [build-containers, build-charts] with the BUILDER-WAIT half and the
work-class byte-equal-if law STANDING (and the gate-retired re-truth lands in
main-sync's header); see the C12 paragraph below. The needs-gate clause above
stands as the C07–C11-era record.]**

**C08 — the owner's credential-shape correction (D34, 2026-11-29).** C07's
push-mirrors shipped the wrong discovery shape: four per-destination env
names (`push-mirrors.yaml:68-71`) hardcode the destination set into the
workflow, so adding a mirror means editing YAML. D34 rules the push-argocd
pattern as law: the workflow references ONE vault secret
(`MIRROR_PUSH_TOKENS`, `name:token` records on the ARGOCD_SYNC_TOKENS
grammar), the checked-in non-secret roster carries the full rows
(name|branch|url), and `scripts/mirror-push.sh` matches rows to records —
the destination set is DISCOVERED at run time. C08 (wave 8, depends C07)
lands this as a delta on the review-approved, committed C07 run, not a
reopen. Survivors, unchanged: the D20 script-home doctrine, D23
attempt-all-aggregate-red + per-missing-thing warn-green (now PER RECORD —
the pending D16 mint shrinks to one secret + its proxy-backup record),
never-force, the select grammar, both D32 traps in their surviving halves.
Design calls (DECISIONS D35): the roster STAYS the in-script table
(no JSON file — re-grounds D20(3) minus the dead naming-authority leg); the
two git.scifi.farm https URLs are VERIFIED live from the workspace
(`git ls-remote` rc 0 both — no runbook guess needed); fully-unset vault =
warn-ALL in the script with one `::warning::` annotation, NOT argocd's
early exit-0; unknown/malformed/duplicate records = announce-SOFT, NOT the
argocd parse_vault equality-red (that trap fits a complete-mint fleet; the
mirror's mint is deliberately incremental and the row-side warn already
closes the silent-loss class). The four per-name tokens disappear from
push-mirrors.yaml (env + header prose) and from main-sync.yaml's pointer
paragraph.
**[SUPERSEDED-NOTE 2026-11-30: D39 retired the checked-in roster CARRIED by
this shape — the in-script `name|branch|url` TABLE and its live URLs moved to
instance config (D35(1) carrier and D35(5) suite method die; the one-vault
secret, the name-join and the postures survive); the in-script table stood as
the C08-era record and the re-landed DECISIONS D39 section carries the
ruling.]**

**C10 — the owner's config-driven roster ruling (D39, 2026-11-30,
post-merge).** Working with the landed code the owner found the hardcoded
roster table in `scripts/mirror-push.sh` and ruled it dead: "This should be
100% dynamic and have no hardcodes like that … I also need what vars need to
be set and what format is expected." The mirror fan becomes 100%
instance-config driven: destinations arrive on `vars.MIRROR_PUSH_TARGETS`
(comma/newline-separated `name|branch|url` records, name grammar
`[a-z0-9-]+` as the join key to the unchanged `MIRROR_PUSH_TOKENS` vault,
per-record trim incl. CR, empty records ignored, duplicate name
first-wins-announce, url https-only/ssh banned); ANY malformed record
config-DIES naming the record index (silent-skip-of-a-row IS mirror loss);
unset/empty TARGETS is the designed not-configured state — one
`::warning::`, exit GREEN. Zero URLs remain in script or workflows: the two
live destinations get exactly one home, the owner runbook
`.agents/notes/2026-11-30-mirror-push-config.md` (vars+formats table, join-key
law, posture table, config-only add-a-destination, and the D35(6) mint
inventory re-aim — a destination now needs its name on BOTH config
surfaces). Everything else survives byte-strict in behavior: the select
grammar, attempt-all-aggregate-red, never-force, warn-green per missing
record, bounded echoes, secret-env-only. C10 (wave 10, depends C08) lands on
the rebased-at-ba51d9788 branch as the fifth post-landing delta; design
calls DECISIONS D40 (the D39 record itself was lost in the 17:15Z rebase —
restored by the C10 planner, see the DECISIONS restoration note).
**[SUPERSEDED-NOTE 2026-11-30: D41 retired the joined-records config grammar
THIS shape shipped (`MIRROR_PUSH_TARGETS` records + `MIRROR_PUSH_TOKENS`
name:token, now dead vocabulary — the C10 implementation stands at
d1972d766 as history and its survivors, per the D41 derived list, carry into
C11 below; the paragraph stands as the C10-era record.)]**

**C11 — the owner's argocd-structure ruling (D41, 2026-11-30, post-C10
hand-off attempt).** "That's not how argocd-sync is structured. It should be
MIRROR_PUSH_PROD_TARGET and MIRROR_PUSH_DEV_TOKEN and
MIRROR_PUSH_PROXY_BACKUP_BRANCH with upstream being the default if not set."
followed by "See how argocd-sync handles it." and, on the targets-without-token
posture, "Fail red." The mirror fan adopts the push-argocd R8 structure
EXACTLY, name-family swapped: per-destination per-aspect instance keys
(`_TARGET` vars, `_TOKEN` secrets, optional `_BRANCH` vars defaulting
`upstream`), discovered through a toJSON-context filter step writing a 0600
pairs file at `$RUNNER_TEMP/mirror-pairs.json` (push-argocd.yaml:94-124
byte-shape; secrets-last collision law, count-only print), the fan-out step
receiving ONLY the pairs path + the SELECT chain — values never reach run
bodies or argv and the workflow carries ZERO per-key secrets/vars references,
making the job FLEET-BLIND. Postures flip per the ruling where argocd differs
from C10: half-pair config-RED BOTH directions (the warn-green
target-no-token row dies), fully-unconfigured stays warn-green (argocd's
unset lane), malformed values red (the die classes relocate to file-reading);
survivors unchanged (attempt-all-aggregate-red, never-force, up-to-date calm,
set -f select grammar, audit lines, bounded echoes, the notes runbook as sole
URL home — its schema section rewrites to the three-key table). The select
list arm gains the paired 0600 scratch projection (all sides of a kept
segment move together — load-bearing under the half-pair-red validator).
C11 (wave 11, depends C10) lands on the committed C10 tree d1972d766; design
calls DECISIONS D42 (pairs file full-key shape, jq consumption, validator lane
order incl the missing-file→unset-lane deviation with reasoning, byte-exact
kill line, no REF chain, the t45 recount 2→3/43→44 — measured, not asserted).
**[SUPERSEDED-NOTE 2026-12-01: C11's config SURFACE stands untouched by D43
— this delta only makes the GitHub twin one more destination on it; the C11
record stands as the shipped-shape truth (see C12 below).]**

**C12 — the owner's push-gh death + gate ruling (D43, 2026-12-01, second
final-review gate).** Working the landed shape, the owner ruled the main-sync
`push-gh` job OUT: the GitHub twin push becomes ONE MORE MIRROR DESTINATION
via the standard C11 key triple — `MIRROR_PUSH_GITHUB_TARGET` (var),
`MIRROR_PUSH_GITHUB_TOKEN` (secret), `MIRROR_PUSH_GITHUB_BRANCH` (var,
`main` REQUIRED — the one destination overriding the upstream default) —
and push-argocd's needs drop push-gh entirely: `[build-containers,
build-charts]`. On the ordering question the owner chose "Drop the gate
entirely": the D59 GitHub-ordering leg is RETIRED BY RULING (the builder-
wait half stands), accepting that syncs may fire before the twin carries the
push — worst case one fan of previous-revision syncs, self-healing on the
next push with both dispatch hatches as manual replay. Honest re-truth is
part of the ruling: every narrating surface re-reads TRUE with the WHY
(gate retired at D43, never a silent deletion). The C11 surface absorbs the
twin with ZERO script logic (D44(1) verified the `${branch:-upstream}`
default already honors it); the chunk is job surgery + narration + pins:
main-sync's header job-count/class law (7→6 jobs, five-of-six call jobs,
ONE prod-only pusher), the credentials paragraph (the file now wires NO
push credentials), the D59/caller paragraph, the runbook §3/§7 (github key
set, three-URL once-each, the D44(6) correction — `PUSH_URL_GH`/
`PUSH_TOKEN_GH` STAY ALIVE, build-charts/build-containers consume them),
and the coder-template-push `main-sync.yaml:<range>` anchor re-cite
(D44(7), with a new t18-extended live-cite sweep leg). t45 recount
MEASURED main-sync 3→1, total 44→42 (D44(5) — the launch brief's 3→2/43
was a miscount: push-gh carried two pipefail-headed blocks). C12 (wave 12,
depends C11) rides the tree at b7d4d2c3d; design calls DECISIONS D44; the
D43 record itself fell to the lost-records class AGAIN and was restored
from the launch brief (DECISIONS restoration note — the FRICTION law names
it).
**[SUPERSEDED-NOTE 2026-12-01: C12's gate work was RIGHT about the GitHub
ordering and left the marker's fire-rule FROZEN — the plain needs-gate it
preserved is exactly what D45 FINDING-1 proved broken (wrapper skips
cascade, `ci/last-built` stuck at 7a3aa3e30, the 12.2/12.3 bump storm).
C14 replaces that belt's fire-rule; the red-freeze/re-cover half survives.
See C14 below and DECISIONS D45/D46.]**

**C14 — the first-fire findings fix (D45, 2026-12-01, TWO chunks).** Run
#427 (a partially-minted first real fire) surfaced: **F1** advance-marker
has SKIPPED every fan since the C06/C07 wrapper rework — a no-work lane's
wrapper reads SKIPPED, the default needs-cascade skips the consumer, the
marker froze at 7a3aa3e30, the detection range never shrinks and the
calendar walk re-mints bumps (12.2/12.3 were storm bumps; #427's own died
mid-loop on an egress blip); **F2** the bump self-heal loop buries all
`helm dependency update` output in self-heal.log — the mid-loop death exits
red SILENTLY ("reddens this bump loudly" was prose, not behavior); **F3**
the owner's manual marker push (`6a0cf932c:refs/heads/ci/last-built`)
collapses the stale range — recommended NOW, independent of the fix
(OQ-C14-c); **F4** containers-lane skips legitimate (recorded). D45's
discipline: the needs-context family has no fleet-proven act-13.2 precedent
(D9's rationale stands) — PROBE before betting. **C14a (wave 13, S,
depends C12)**: the owner fires a throwaway probe workflow (exact YAML
recorded in the chunk) on the DEV instance via `git push dev cf-159-probe`
(branch-push trigger — the chosen zero-side-effect route, dispatch/prod as
fallback rungs, D46(1)); output = RESEARCH.md "Probe P-1": cascade
existence (obsF), the `(!cancelled() && !failure())` bypass + freeze
(obsA/obsB), `needs.<job>.result` enum rendering + always() (obsD/obsC),
&&/|| precedence (obsE); production diff ZERO, branch self-deletes.
**C14b (wave 14, M, depends C14a)**: advance-marker's `if:` ships the
P-1-selected arm — primary `(!cancelled() && !failure()) &&
(contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev'))` (guard
byte-identical INSIDE its parens, needs UNCHANGED — D54 honored; full
parenthesization is law per D46(4)) — with the B'-via-always() fallback
spelled and an escalation rung (never a third invented shape, D46(11));
honest re-truths of the two narrating comment sites; the bump belt gains the
`: > self-heal.log` per-attempt truncation + chart-named FAIL line +
bounded `tail -n 20` to stderr + exit 1 (posture unchanged, DEBUG arm
untouched, D46(7)); suite fold INVERTS t15's function ban (it pinned the
broken doctrine — the pin message now carries FINDING-1's evidence),
re-keys t17's simulator to the OBSERVED table (skipped→RUNS = the storm's
regression tooth), re-aims t3/t20 partition pins to the compound, and t45
(main-sync 1 / build-charts 14 / total 42) + the EIGHT fence MUST NOT MOVE
(measure — drift means an unintended shape change). push-argocd's function
ban STANDS untouched (D45 scope = findings 1+2); the sync-SYMMETRY question
(the same mechanism predicts syncs freeze when a builder lane skips) is
OQ-C14-a, one owner word from the identical fix. Design calls DECISIONS
D44→D46; the D45 record commit `3146237a2` was rebased — reachable twin
`6f8ed2625` verified on disk (no restoration needed this round).

**C15 — the D49 wrapper-close fix (owner ruling 2026-12-02, verbatim:
"Perhaps we need to have it run and report success on nothing to build?";
wave 15, depends C14b — design RECORDED, not re-designed).** D49 live-fire
(run #430) refined FINDING-1's root cause: not skip-cascade but UNCLOSABLE
CALL WRAPPERS — a called-workflow job never reaches terminal when a declared
child is if:-skipped and never materialized, so no caller-side `if:` can
rescue it (C14b's arms stay as correct hygiene for genuinely-skipped CALLERS).
The fix: each of the three called lanes (build-containers,
coder-template-push, build-charts — the third INCLUDED because its
test-build fromJSON zero-cell behaviour is unproven and an idle-charts fan is
guaranteed after the owner's marker push) gains ONE always-materializing
terminal job `lane-complete`, declared LAST, needs the lane root
(detect-changes / detect-changes / changes), NO `if:`, one
`set -euo pipefail` step echoing the lane verdict + the changed-set output,
exit 0 — "nothing to build IS a success"; push-mirrors/push-argocd callees
have unconditional bodies, no change. main-sync gains ONLY the
advance-marker comment re-truth (arms + needs byte-frozen, D54 re-cover
sentences kept). The engine bet rides D49's falsification table (in
chunks/C15.md: close-confirmed / still-stuck-bounded-per-D46(11) /
green-over-red-worst-of-dead→owner-ruling sentinel flip), tense-honest per
the C14b MAJOR-1 law — the FIRST LIVE FAN IS the observation, nothing claims
verified before it. Suite fold: containers trio→quartet (:435/:1576), coder
2→3 (:251), charts 5→6 (:226) + per-lane shape legs; t45 MEASURED recount
14→15/11→12/5→6, total 42→45; main-sync gains ONE new cross-file structural
tooth (every gated callee ENDS in a no-if: terminal needing the always-runs
root) + D49/wrapper narration tokens; ci-surface EIGHT, push-mirrors 17,
push-argocd 9, C14b compound-arm pins — all [V]. Design home: DECISIONS D49;
routing per D50.

**C16 — the D52 materialization fix (owner ruling 2026-12-02 + the #434
addendum; wave 16, depends C15 — design RECORDED, per C16-1..C16-9).** The
C15 live-fire (#433) fired falsification row 2: all three lane-completes ran
green and the containers + coder wrappers stayed BLOCKED — build-charts closed
because it is the lane whose every declared child MATERIALIZED; the #434 docs
fan completed the closure matrix (charts closes RED over a failed bump with
release/forgejo-publish as materialized NEEDS-skips; the if:-skipped legs are
the only absentees; needs-skips are safe, job-level `if:` conditions are the
only poison). The fix, engine-independent while the upstream fix lineage waits
on a runner upgrade (forgejo 15.0.10, forgejo-runner 13.2.0): ZERO conditional
skips inside the three gated callees — job `if:` survives only as a role guard
whose TRUE set contains the caller's (containers work legs + coder push take
their root guard BYTE-EQUAL; charts' five prod guards stand, D8), every event/
role/set decision moves to STEP level (`leg guard` echo step first — the owner
law "runs and reports", scripted — + byte-pinned step-level `if:` expressions
using only engine-proven contexts), and the empty changed set emits the
`["none"]` sentinel from every producer so no matrix is ever zero-cell
(HAS_CHANGES computed pre-swap; bump's inline arm keeps the F1 `sha=` write).
lane-completes STAY byte-shaped (t23 pins hold; comments re-truth); main-sync
is comments-only (arms byte-frozen, same-line-count discipline, live cite
resolves); every `needs:` byte-untouched fleet-wide. Verification = the next
fan (row 1 close+marker-advance = confirmed; row 2 still-stuck = bounded
status-quo, next ladder rung is runner/forgejo UPGRADE, owner-owned — never a
third invented shape; row 3 green-over-red ANSWERED: #434 closed RED over the
failed bump). Suite fold: guard-byte inversions + 17 step-guard pins +
sentinel re-aims on every executed empty-set leg + t23 closure-simulation
tooth (charts-dev allow-list recorded) + t45 MEASURED recount 45→49. Design
home: DECISIONS D52 + C16-1..C16-9; routing per D53.

**C17 — the dind prevention package (owner GO 2026-12-02; wave 17, depends
C16 — design recorded per C17-1..C17-8 in chunks/C17.md; the launch brief
scoped DECISIONS.md out of this round, the coord may mirror).** The dind arc
of RESEARCH R7: #435's stalled pure-echo `diag` (11 m+ zero output on a
wedged daemon; the attempt on a fresh pod took 1 s) is the class this stops
three ways. (1) The chart dind pin `29.9.2-dind`→`29.9.3-dind` — moby#54017's
daemon-wide `/version`/`/info`/`/containers/json` stall is fixed in 29.9.3
(R7 Q1), and the chart's own gid-2375 law is satisfied: the re-check evidence
(alpine CLI-base `addgroup -g 2375 -S docker`, dind FROM docker:29-cli,
digest-equal to `29.9.3-dind-alpine3.24`) is stamped into the
supplementalGroups comment with the URLs so the next bumper re-checks in one
glance. (2) A `dind debug toggle` step as the FIRST step of all 14
step-bearing jobs of the four workflows: `vars.DIND_DEBUG` normalized
(`'true'`→debug, else info) POSTed to the pod-local daemon's `/loglevel` —
runtime flip, no restart, unfailable (`curl -sf -m 5` + `|| echo` announce);
dockerd writes its API/exec trail ONLY at debug (R7 Q4), so the capture
posture becomes an owner repo-side switch (Forgejo Settings → Actions →
Variables) instead of a chart `--debug` rollout (owner ruling — the static
flag would need fleet restarts to turn). main-sync's five `uses:` call jobs
cannot carry steps — `advance-marker` holds the file's only toggle. (3) The
blast-radius grid: job-level `timeout-minutes` on all 19 jobs (p95×1.5; the
call jobs' 90 is the owner's call and must exceed the fan, worst serial
chain ≈ 85 m; 10-min floor on non-build lanes) and step-level 3 minutes on
exactly the nine output-free echo steps (five `diag` — the brief said three,
measured five — + four C16 `leg guard`s), NEVER on the seven
output-producing steps (forgejo/runner #1715: a timeout-killed step's
GITHUB_OUTPUT writes are dropped — re-opening the C05 unresolved-literal
class is the failure mode designed out). Timeout kills are terminal states,
so the D52 materialization law holds (#434 proved the red-over-builder
close). Honest limits: moby#53614 (per-container exec wedge) is NOT fixed by
29.9.3 — the toggle + timeouts are its only repo-side mitigations; the mesh
needs no other change. Suite fold: t45 49→60, dind-tag re-aims + stamp leg,
leg-guard steps[1] / lane-complete 2-step re-aims, toggle + timeout sweeps,
t18/t21 cite re-cites; fleet zero-diff otherwise. Owner legs: land in a
runner-fleet-restart window (chart bump restarts the pods via ArgoCD),
optionally set `DIND_DEBUG=true` (the capture posture); first post-land fan
shows the toggle echo line. Design home: chunks/C17.md C17-1..C17-8;
evidence base RESEARCH R7.

**C18 — the dind debug LEANE (owner ruling 2026-12-02; wave 18, depends
C17 — the dependency is the C17-shipped step roster the removal un-builds;
design per C18-D1..C18-D8 in chunks/C18.md).** The owner re-scoped the debug-capture lever: "Actually, that
change is excessive. Lets do it like this, create a separate workflow that
accepts input that if true sets debugging on docker or unset it if not." —
binding interpretation: C17-A2 (the 14 in-lane toggle steps) SUPERSEDED;
C17-A1 (the `29.9.3-dind` pin + gid-2375 stamp) and C17-A3 (the 19-job timeout
grid, nine step-3s, three positional re-cites) STAND. The removal is a
byte-exact subtraction (the block is md5-identical ×14): four lane files lose
14×14 = 196 lines and return to their C17-preimage step lists (leg guards back
at `steps[0]`, lane-completes back to one step, every body byte-frozen); the
replacement is one dispatch-only workflow whose single job matrix (ten static
cells — CAPACITY-1 POLLER SLOTS, not pod ids) rides the ten capacity-1 runner
pollers so every pod's pod-local dockerd gets exactly one `/loglevel` POST per
dispatch; input `debug` normalizes exactly `'true'`→debug, anything else
(empty/unset/false/leaked literal)→info; the curl FAILS LOUD here (no `||`
announce — a red cell is the diagnostic, the deliberate inversion of C17's
unfailable shape); no `if:`, no ROLE guard (the dispatch button is the human
gate; builder-bootstrap is the dispatch-only precedent), no vars/secrets, job
timeout 5, `fail-fast: false` so one unreachable daemon stays one red cell.
Honest trade (C18-D8, owner-ruled not glossed): the capture posture moves from
"automatic every job" to "human dispatch before the wedge" — an unwarned wedge
leaves no API trail unless the level was flipped beforehand. Suite fold:
main-sync 26→27 (t10/t13 re-aims, t24 EVOLVES to the new-workflow leg incl the
zero-`dind debug toggle` fleet sweep + no-`||` pin, NEW t27 grid leg),
ci-surface t1 EIGHT→NINE, t45 63→50 (nine files; the new file's one pipefail
block), containers/charts/coder suites UNCHANGED (54/54/13), dev-forgejo-runner
63 UNTOUCHED. Positional re-cites: push-argocd:138 → build-charts:**97**, coder
268→**254** → build-containers:**212-218**, coder:136 → main-sync:151-168
UNCHANGED; declared line counts 259/557/782/351 + the new file (~59). Design
home: chunks/C18.md C18-D1..D8.

**C19 — the D60 gate-scope fix (run #438 live evidence; wave 19, depends C18 —
same-file sequence on `main-sync.yaml`; design per C19-D1..C19-D6 in
chunks/C19.md).** The first post-land fan (#438, commit `bdd8d1057f`) ran the
C17/C18 shape end-to-end and exposed an engine fact, not a repo bug:
`push-mirrors` went red at runtime on an OWNER-side expired mirror PAT, and the
ONLY two jobs that did not run were `advance-marker` and `push-argocd` — both
Blocked with every need green, and both the ONLY jobs carrying the C14b compound
arm. On Forgejo 15.0.10 **job-level `failure()` is run-wide, not needs-scoped**,
so any unrelated earlier red poisons the gate; deterministically so, because the
mirror leg finishes in ~10 s while the builders take ~15 min. That silently
falsified the D44(4)/D15 isolation promise AND OQ10 (a red coder leg froze the
sync too), and with the PAT expired it froze the marker EVERY fan — the D45/F1
storm precondition re-arming itself. The fix is the smallest one that removes the
coupling: each gated caller lists its OWN needs' results positively
(`(!cancelled() && (needs.X.result == 'success' || needs.X.result == 'skipped')
&& …) && (GUARD_WORK)`), so success-or-skipped releases the tail (FINDING-1/D49),
FAILURE or CANCELLED freezes it (D54 red-half + re-cover), the `!cancelled()` leg
and the byte-equal ROLE tail stand, and every other job — `push-mirrors`
included — is untouched: the mirror leg is visible-but-isolated exactly as
designed and the coder row returns to skip-marker/run-sync. D47's "one law"
re-truths from byte-equality to SHAPE-equality (the clause set is a function of
the needs list and the two lists differ 3-vs-2 — C19-D1); the accepted set is
enumerated positively and no `fromJSON`/`always()`/`success()` enters (C19-D2/
C19-D3, C16-3's if-context whitelist). Honest risk, stated not hidden: `.result`
support on 15.0.10 is not locally testable in an agent session — the runner
builds the needs map per-need with a `Result` string and hyphenated needs
dereference inside `if:` is fleet-proven (`needs.detect-changes.outputs.…`), but
the fleet has never asked for `.result`; an expression that fails to evaluate
lands both jobs Blocked = today's frozen state = fail-safe, and **the next
post-merge fan is the live-fire observation** (the D48 posture; both Blocked over
a green builder set is D46(11) escalation territory, never a third invented
shape). Suite fold (MEASURED at plan time by running the battery against a
simulated C19 tree): six legs re-aim (t3/t9/t15/t17/t20/t23), NEW t28 gate-scope
fence, 27→28 ok, and t21 reddens until dev's one-line re-cite lands
(`main-sync.yaml:151-168`→`157-175`, file 259→274); t45 and the EIGHT/NINE
fences do not move. Owner legs: rotate the expired `proxy-backup` mirror PAT
(vault-side, outside repo scope), land the branch, read the first post-land fan.

**C20 — the /loglevel call-shape fix (runs #440 vs #444 live evidence; wave
20, depends C19 — one file, `set-dind-debug.yaml`; design per C20-D1..D4 in
chunks/C20.md, DECISIONS D61).** The C18 lane shipped byte-exact and fired
twice: #440 (2026-12-03, fleet `29.9.2-dind`) went 8/10 green; #444
(2026-12-04, after the owner's runner-fleet restart onto `29.9.3-dind` per
C17-A1) took NINE cells to uniform `curl exitcode '22'` within ~1 s each —
socket reachable, daemon ANSWERING with an HTTP error — while cell 7 hung
minutes-long pre-curl (a live moby#53614 wedge, the infra class C17-A1/A3
own, and the fleet-wide flip hints the statefulset roll may be partial: owner
pod-image check). Same bytes, different daemon answer ⇒ prime suspect, ruled
AS HYPOTHESIS: moby 28+/29.x validate POST Content-Type strictly, and the
step's `-d` sends `application/x-www-form-urlencoded` with an object body
while the Engine API `POST /loglevel` contract is a JSON-**string** body with
`application/json`. The fix sends the contract (header + `-d "\"$LEVEL\""`)
AND closes the diagnostic gap #444 exposed — `curl -f` discards the error
body, so the run could not name the status — with `--fail-with-body` plus
`-w '\nhttp=%{http_code}\n'` (flag availability proven by chain: the job image
digest-pins act-24.04 = Ubuntu 24.04 curl 8.5.0, the flag is ≥ 7.76.0). The
fail-loud law is NOT touched: ruling A's run-block zero-`||` and C18-D5's
green=applied / red=did-not-apply stand — a red cell merely becomes INFORMED
(the daemon's JSON + the status print; `http=000` discriminates never-answered
from rejected). Zero structural drift: one step, one file, t45 stays 50, the
NINE fence stands, the matrix/timeout/if:-free shape stands; 59→62 lines
(header contract rewrite +1, dated #440/#444 differential line +1, curl
continuation +1 — ruling-A prose note byte-kept). The fold is MEASURED: the
staged-file sim halts the suite at exactly t24 (t1–t23 green), so the roster
is the single t24 re-aim and the suite STAYS 28 ok; the battery's 6 mutation
teeth were pre-proven at plan time. **The post-land re-dispatch IS the
observation** (D48 posture): 10/10 green closes the case; a still-red cell
now prints the daemon's exact answer as the next evidence. Owner legs: check
the runner pods' dind images (partial-roll), land, re-dispatch `debug=true`.

**C21 — the flag-cluster fix (curl#9221 post-land evidence; wave 21, depends
C20 — one file, `set-dind-debug.yaml`; design per C21-D1..D4 in chunks/C21.md,
DECISIONS D62).** The owner LANDED C20 (merge PR #132, main `34fee6546`) and
re-dispatched `debug=true`: every cell died at the curl line with `curl: option
--fail-with-body: is badly used here` + exit **2** — a curl USAGE error, the
request never sent. Upstream curl/curl#9221: `-f/--fail` and `--fail-with-body`
are **mutually exclusive** (`--fail-with-body` is an ALTERNATIVE to `-f`; docs
metadata `Mutexed: fail`; closed 2022-08-02 by the clarifying docs commits).
The runner's curl 8.5.0 (act-24.04, C20's proven chain) sits in the exit-2
window; this workspace's 8.18.0 tolerates the pair (measured; the
overwrite-each-other relaxation landed between 8.16.0 and 8.18.0 — exact stamp
uncaptured, bounded). Consequence stated honestly: **D61's strict-Content-Type
hypothesis is STILL UNOBSERVED** — the JSON-contract POST has never hit a
daemon — and #444's nine exit-22s remain unexplained daemon rejections. The fix
is the one character the live evidence proves broken: `-sSf` → `-sS`
(`--fail-with-body` IS the fail flag — 22 on ≥400 AND the body prints; C18-D5 +
ruling A semantics unchanged); the JSON body/`-H`/socket/`-m 5`/`-w` STAND
unfalsified; ONE new dated line; MEASURED zero header-sentence re-truth (no
comment names a fail flag); **62 → 63 lines** (band 61–63). And the gap that
let #9221 through is closed with a NEW VERIFICATION LAW: **pinned bytes !=
executed bytes.** t24 gains an EXEC sub-leg (suite STAYS **28 ok** — the leg
lives inside t24, no t29): the lane's EXACT curl statement is extracted from
the parsed file, the ONE `/var/run/docker.sock` literal retargeted (count-1
assert; every other byte executes verbatim), and the bytes run under
`bash -euo pipefail` against a local AF_UNIX stub daemon — plan-time MEASURED
on curl 8.18.0: 200-empty → exit 0 + `http=200` + wire capture (`POST
/loglevel`, `application/json`, body `"debug"` — the C20 contract proven on the
wire), 400+JSON → exit 22 + daemon body printed + `http=400` (informed fail-loud,
live-proven on the file's own bytes), no-socket → exit 7 + `http=000`; the leg
asserts curl ≥ 7.76.0 and prints its version — an old/absent curl reddens it,
the leg never fakes. Fold MEASURED: baseline 28 ok; the C21 lane halts the
CURRENT suite at exactly t24; the re-aimed battery PASSes on the new bytes /
REDs on the f-carrying file; mutations 4/4 bite (f re-add, `--fail-with-body`
drop, `|| true` append, `-H` drop). Honest teeth split (C21-D3): on this
relaxed workspace curl BOTH byte sets pass the exec leg — the f-bite rides the
static pins (`-sS` TOKENS + the new `curl -sSf` ban) everywhere; the leg's own
teeth are the usage-error class on strict curls (the runner's 8.5.0 included).
D61 stays HYPOTHESIS; the post-C21 re-dispatch remains the observation (10/10
green closes the call-shape chapter and is the FIRST request ever to reach a
daemon; any red now prints the daemon's verbatim answer). Owner-leg change:
**re-land before re-dispatch** — the C20 shape is on main, the C21 bytes are
not; branch tip `7aba15eee` is an ancestor of `origin/main 34fee6546`
(0 ahead/11 behind, the 11 touch zero lane/suite bytes), no rebase.

**C22 — the lane retirement + the chart debug switch (owner batched ruling
2026-12-04; wave 22, depends C21 — one workflow deletion, three chart files, a
six-suite fold; design per C22-D1..D6 in chunks/C22.md, DECISIONS D65).** §R8
buried the premise: `POST /loglevel` NEVER existed on any Docker Engine release
(byte-identical route tables at docker-v29.9.2/29.9.3, the literal absent from
release binaries 17.06→29.9.3, #440's greens re-adjudicated a false-positive
artifact) — the lane could only ever print the same informed 404, and the owner
ruled: retire it and put the switch on the pods. dockerd ships NO debug env var
(official docs: `--debug` OR daemon.json `"debug": true`; the fetched 1860-line
dind entrypoint reads zero env for daemon flags), so the switch IS the documented
runtime mechanism: daemon.json `{"debug": true}` + SIGHUP (reload-table row 1,
source-verified `reloadDebug`). GitOps carrier = `runner.dind.debug` (bool,
default false) rendering the release-named `<release>-dind-config` ConfigMap —
daemon.json MINIMAL to the debug key (a file key duplicating a startup flag is
refused at reload; the dind args stay exactly `["--mtu=1450"]`, collision measured
zero, nothing migrated) — mounted into the dind sidecar at `/etc/docker` WITHOUT
subPath so kubelet feeds flips into live pods (~1 min), with
`reloader.stakater.com/ignore: "true"` on the ConfigMap (Reloader v1.4.22
LIVE-verified on dev+gpu; without it the workload's auto-reload annotation would
roll all ten pods per flip). The SIGHUP half is an owner kubectl runbook,
documented on the values key, NEVER automated (PID-namespace wall — the retired
lane is its tombstone; exec-vs-stub law D62 survives as a pattern, its only
instance retiring with the lane). Mechanism reality (measured): the library
`configMaps:` `tpl` scope cannot see parent values (nil-pointer), so the ConfigMap
is a hand template (the chart's own secret-runner precedent) and the mount rides
`persistence.dind-config` (advancedMounts runner.dind) — which joins the
host-mode null-out fail-gate (a survived entry = dead volume; both host renders
measured: 4 nulls clean/dind-free, 3 nulls gate-red naming the key). Fold
MEASURED on a staged clone, both designed-red intermediates included: main-sync
28→**26** (t24+t27 die, numbers stay burned, five re-truths, all other legs
byte-identical), build-charts 54 with t45 50→**49**/EIGHT, ci-surface t1
NINE→EIGHT set-equality (the deletion's tooth; the regrowth fence is now
structural: a re-added lane file dies at t1, a bolted-in toggle block dies at
t45), coder w5 comment (13), dev-forgejo-runner 63→**66** (t16 fourth null-out +
host dind-free witness + new t22 both-ways render contract with the
pod-spec-identity-across-the-flip law and the gate teeth), gpu g7 SIXTH class
(value-exact, file-scoped, add-side-only; g7's FAIL stays byte-equal to the
standing version-drift admit). Hermetic renders measured: debug=false = today's
321 lines + EXACTLY 3 hunks (CM doc, 2-line dind mount, 3-line volume);
debug=true moves the daemon.json value line only. aislop 0/0. Landing pays ONE
structural rollout (the mount; owner-windowed like the C17-A1 fleet restart);
every later debug flip is restart-free. Owner legs: land in a quiet window, then
flip-and-SIGHUP (`kubectl -n default exec <pod> -c dind -- sh -c 'kill -HUP
"$(cat /var/run/docker.pid)"'`, pod-name form per the owner env, fleet loop
`gpu-forgejo-runner-gpu-0..9`) and read the `Got signal to reload configuration`
witness. Card law from the ruling: NOT done — no close-out work rides this chunk.

**C23 (the tag-state helper; plan 2026-12-04, D67/D68)** lands
`scripts/forgejo-tag-state.sh` — the ONE implementation of the D66 tag law (derive-latest via
`git tag -l '<ns>/*' --sort=-version:refname`; the lex-sort trap MEASURED real: lex picks
2026.9.2 over 2026.12.1) with `latest`/`next-version`/`changed`/`mint` verbs over scratch repos
+ a scratch bare remote, executed suite `tests/services/forgejo-tag-state.sh` (≥16 ok —
MEASURE), and the ONLY existing-file touch is the build-charts t45 script-roster gain (TOTAL
**49 UNMOVED** — zero workflow bytes). D/F law MEASURED git-enforced (`cannot lock ref`);
per-object detect-loop cost MEASURED 0.576 s over 75 objects on a 1,727-tag clone — the §R9
ref-listing worry closed as noise. **C24 (the bootstrap; D71)** lands
`scripts/cf159-tag-bootstrap.sh` + the runbook note: seed charts from the forge helm index
(anonymous 200, 74 entries, MEASURED) and containers from the two registries (401 anonymous —
credential-bounded, owner-run), ALL seeds peeling at the LIVE marker sha (re-read; absent →
refuse), idempotent, `--dry-run`/`--only` staged, doubling as ruling 7's early tag-protection
probe; executed suite over `file://` remotes with fixture index/tags (≥10 ok — MEASURE); t45
script roster again +1, TOTAL 49 UNMOVED. **C25 (chart lane cuts over; D69/D70)** replaces
build-charts' marker state end-to-end: per-object detect (first-fire include + the D73
shadow-compare announce vs the still-live marker as the flip witness), per-object ledger bump
(union-max/tree-walk dies, the bump COMMIT stays per ruling 4/8, empty-ledger tree fallback +
announce, collision belt stays), ONE new `publish-tag` job (needs `[changes, bump, release,
forgejo-publish]`, role-byte `if:`, mints at `needs.bump.outputs.bump_sha` after RAW capture +
per-object `git show <peel>:…Chart.yaml` verify — unresolved/mismatch dies LOUD), and the NEW
`workflow_dispatch`+`select` arm (ruling 6; ci-surface t9's family grows to five dispatch lanes,
t38/t48 invert). `advance-marker` + the marker branch stay BYTE-UNTOUCHED (rollback belt).
Suite folds per chunks/C25.md with t45 build-charts 16→MEASURE, TOTAL 49→MEASURE (~51).
**C26 (containers join; D66 ruling 2/3)** moves the containers N from the ghcr+forge registry
union-max walk to the per-object git-tag ledger read ONCE in detect (the `nmap` job output — the
shallow build jobs cannot read tags, t12 law), the bounded per-side manifest collision belt
SURVIVES (registries become checked, not read), `:yy.mm.N`/`:latest`/`:main` registry tags stay
byte-frozen, a final step mints `containers/<name>/<20yy.M.N>` at the event sha on green, and
`next-n` dies from `forgejo-container-detect.sh`; the SKILL Calendar-N law + rulesync/AGENTS
re-truth ride the same commit. d7 dies, r2/t11/t15/t19 re-aim, counts MEASURE. **C27 (detect
cutover completes + coder joins; D72/D73)** drops the marker/payload chain from containers'
detect and (planned Fork A, owner's call) gives coder `templates/<name>/<20yy.M.N>` state-only
tags (mint-after-green-push, sha-named template versions untouched); after this chunk NO
workflow reads the marker (it still advances). Gates: ≥1 green fan with a clean shadow line +
the recorded D72 ruling. Docs pairing (notes, SKILL, rulesync) rides. **C28 (the marker
retirement; D73 step 4)** deletes `advance-marker` (main-sync six→five jobs, zero `git push` in
the file), the C05 sanitizer family, the resolver + shadow scaffolding, and the workflow_call
`bump_sha` output map (bump's step output stays for the in-workflow mint); the dead-vocabulary
sweep pins exactly three survivor classes (retirement-record comment, burned-number suite
narratives, the bootstrap's by-design read); `push-argocd`'s needs-gate byte-unchanged per
D66's explicit consequence. main-sync suite 26→23 predicted (t15/t16/t19 die; MEASURE-WINS).
Owner legs: the C24 bootstrap RUN (prod, before C25 lands), tag-protection allow rule if the
first push blocks (ruling 7), marker-branch deletion after ≥2 green post-C28 fans, bootstrap the
dev instance. All C23–C28 numbers are predictions from MEASURED baselines — every fold MEASUREs
on the staged file.

## Open questions
All eight draft questions were ANSWERED in the 2026-11-27 batched round
(DECISIONS.md "Batched question round" section — the authoritative record):
(1) the `set -e`/DEBUG reading → OQ1: re-directed to an EVIDENCE-driven gate set
(LOGSPAM.md); D2's errexit-untouched law stands (nothing in the ruling endorses
gating `set -e`). (2) packaging scope → OQ2: ruled as drafted (D3: narrow the
`cr package` publish legs; D47.1 full-tree lock self-heal stays; renovate churn
untouched). (3) C18 chart applied out-of-band → OQ3: RULED yes (dev+gpu) — C01's
chart hunk duplicates the live state (harmless, keeps the tree self-contained);
the D66(6) unstick chart-merge premise is satisfied; C01's observation leg
re-observes the clusters read-only and reconciles. (4) dev node capacity → OQ4:
out of scope, separate capacity ticket. (5) base on the true tip → OQ5: RULED;
executed via rebase (the ff forms denied on the coord shell floor). (6) landing
vehicle → OQ6: the owner lands THIS ticket's tree; D66(6) unstick runs once,
after that landing. (7) renovate `LOG_LEVEL` default → OQ7: STAYS `info`
(status quo — the scout's `warn` recommendation is overruled); `DEBUG=true`
raises it to `debug`. (8) cheap single-line diag echoes → OQ8: stay ungated.

NEW (surfaced by rework-time fact-check; for the approval round):
(9) The ticket branch is 2 commits behind the moved main tip: `6ffeeb87e` (the
D67 C17 revert — touches the same chart/test files C01 ports) + `5bea6160b`
(plans record). OQ5's "base on the true tip" principle collides with D1's
no-re-derivation law: re-basing onto `5bea6160b` would move the C18 port onto
the reverted registration shape (a re-derivation class). **Recommendation:** hold
the base at 1d46d1c84 (the C18 delta applies cleanly to the C17-state base as
authored); the chart-hunk fate at landing (D67's repo revert vs OQ3's live
out-of-band C18 parity) is the owner's landing-leg call (OQ6 mechanism is
owner-chosen). Confirm at approval.

NEW (D66 tag-era planning round, 2026-12-04; the ONLY open question for C23–C28):
(10) THE CODER DETECT-BASE FORK (D72) — the marker's death orphans the coder lane's detect
base (Coder is its own artifact ledger with no source-sha link [R9-6][R9-17]; D66 ruling 2
deferred coder to phase 2, but that ruling predated its own consequence). Options costed in
DECISIONS D72: **A (recommended, planned)** fold phase-2 in now — coder mints
`templates/<name>/<Y.M.N>` state-only tags via the same helper (template versions stay
sha-named per ruling 2's parenthetical; cost ≈ the C27 coder tasks + coder suite re-aims);
**B** keep the marker narrowly alive for coder — REJECTED (keeps the D60 freeze host alive for
one reader, contradicts the deletion mandate); **C** accept announced tip-only until a future
phase-2 card — zero coder change but re-opens the D45 multi-commit-fan silent-skip class
(bounded frequency, real severity). Plan proceeds on A; if the owner rules C, C27 ships
containers-only and C28 must not land (re-plan). Confirm at approval.

## Risks / assumptions
- The C18 port source is the commit objects 3d2159dca / 67569ebfe, now only
  loosely reachable (the rebuilt branch re-anchor dropped them from the ref; the
  objects existed at rework time — C01's dev pass re-verifies resolvability at
  run start and stops with NEEDS_INFO if GC'd, never re-deriving, D1).
- The branch base (1d46d1c84) is 2 commits behind the current main tip (the D67
  revert + the plans record — open question 9); the 2 commits that moved the
  base past the a91627e06 measurement point are file-disjoint (the two Chart.yaml
  versions), so the re-measured suite baseline holds (Commands).
- `forgejo.*` context fields used by C04 (`event_name`, `event.before`, `sha`,
  `event.ref`) all have live fleet precedent in the same Forgejo 15.0.10
  instance (build-containers.yaml); the top-level `ref` has no proven `forgejo.*`
  sibling, so `github.ref` stays the documented fallback.
- C03 assumes `cr index --push` regenerates the gh-pages index from the
  repository's release assets (unchanged charts' tgz assets persist), so scoping
  the packaging leg drops nothing from the published index.
- The checkout-step quieting is mechanism-limited (DECISIONS D7): `show-progress:
  false` removes the `remote:` progress block only; the per-ref summary lines of
  the five full-depth checkouts are a documented residual (the action has no
  `--quiet`/refspec surface — v7 source-verified), while the two explicit
  `git fetch --tags` calls gate fully (`-q` empirically silent).
- Suite re-aims forced by a chunk's legitimate change route to the test session
  (validation-at-fault channel, cf-55 D50/D51 precedent) — never fixed by dev or
  review.
