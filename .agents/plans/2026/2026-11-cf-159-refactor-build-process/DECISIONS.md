# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|coord|human), decision, alternatives rejected, why.

## Conventions

- Contract suites for this ticket follow the established
  `tests/services/forgejo-*.sh` shape: bash + embedded python3 (pyyaml), purely
  offline, one leg per invariant with mutation teeth, `set -euo pipefail`, YAML
  1.1 note (`on:` parses as boolean True — read `doc.get(True) or doc.get('on')`).
  A suite leg that a chunk's legitimate change reddens routes to the test
  session (validation-at-fault channel, cf-55 D50/D51 precedent) — never fixed
  by dev or review.
- `forgejo.*` event-context fields are adoptable only with live fleet precedent
  on the same Forgejo 15.0.10 instance (build-containers.yaml is the precedent
  carrier); top-level fields without a proven `forgejo.*` sibling (the `ref`
  family) keep the `github.*` compat name as a documented fallback.
- The `DEBUG` variable is an instance-side repo-scoped Actions variable (owner
  runbook item, the ROLE / RENOVATE_GIT_AUTHOR placement class); workflows read
  it via inline var reference (`vars.DEBUG` renders empty when unset — unset →
  false, per the card).
- Standing laws every chunk must keep green (cf-55 D52-D59 / cf-6 / D45):
  `fetch-depth: 0` on every diffing job, the marker-orphan red-with-owner-verbs
  shape, the `${GITHUB_OUTPUT:-$FORGEJO_OUTPUT}` output idiom, the per-file
  ROLE guard polarity (narrow on unset, the build-containers widen the
  documented exception), the build-charts `on:` exactly `{workflow_call}` pin,
  versions CI-only (no hand-bumps), ArgoCD-applies-only (never `kubectl apply`).
- Run posture: see D5 below — the ORIGINAL in-place posture was superseded by
  the owner's worktree override 2026-11-27T14:45Z. Landing (merge/PR + the
  cf-55 D66(6) runner unstick sequence) stays an owner leg. Baseline suite
  state 2026-11-27: dev-forgejo-runner 67 ok, gpu-forgejo-runner 24 ok,
  forgejo-build-charts 34 ok, forgejo-main-sync 18 ok, forgejo-build-containers
  50 ok, forgejo-builder-bootstrap 20 ok, forgejo-renovate 10 ok,
  forgejo-ci-surface RED t4 (admitted pre-existing, `skills/seaweedfs-debug`
  prose — cf-55 D44 class, excluded from chunk gates).

## Decisions

- 2026-11-27 plan D1 (C18 relationship): CARRY the C18 chart + test delta into
  this ticket's working tree (chunk C01), not reference-only. Rationale: the
  C18 delta is the designed, reviewed-APPROVED fix (cf-55 D66; branch
  commits 3d2159dca / 67569ebfe, review r1 APPROVED); reference-only would
  leave the runners broken until a separate merge of the rebuilt branch.
  Rejected: reference-only (the fix's landing is not guaranteed by this
  ticket's landing); re-deriving the fix from the decision prose (the branch
  file is the source of truth; re-derivation is the drift class). OQ6 (landing
  vehicle) since RULED — this ticket's tree lands, the branch's C18 content is
  the duplicate to drop.
- 2026-11-27 plan D2 (the DEBUG reading): KEEP `set -euo pipefail` always (43
  run blocks + 3 scripts untouched) and gate the VERBOSE OUTPUT on `DEBUG`
  (unset → false): the `docker info` / `env | grep ACTIONS_` / `docker buildx
  version` diag dumps and the renovate `LOG_LEVEL` (chunk C02). Rationale:
  errexit emits nothing — the card's "set -e makes logs chatty" hypothesis does
  not hold on the evidence (EXPLORE §1.4), and gating errexit weakens the
  failure gate in load-bearing bump/push/publish steps (the 5-attempt bump loop
  and the staged-content guard assume `set -euo pipefail`). SUPERSEDED target
  set by the batched-round OQ1 answer (below): the gate list is evidence-driven
  (LOGSPAM.md), errexit stays untouched.
- 2026-11-27 plan D3 (the touched-charts scope): NARROW the `cr package
  charts/*/` publish legs (release + forgejo-publish) to the changed set (chunk
  C03); the full-tree `helm dependency update` lock self-heal STAYS (D47.1 —
  deliberate ruling: one drifted lock outside the changed set would poison the
  publish legs; byte-no-op on a fresh lock, cheap on churn); the detection and
  the per-chart test-build matrix are already touched-scoped and stay; renovate
  chart-dep churn stays untouched (cf-55 round-4 rulings' domain). Rejected:
  scoping the self-heal too (breaks D47.1's named rationale). RULED in the
  batched round exactly as drafted.
- 2026-11-27 plan D4 (the unification split): UNIFY in scope (chunk C04) —
  (a) the marker-gate shape (build-charts' `push` legacy belt retired; the
  three builders read one `workflow_call` skip shape), (b) the event-context
  family (fleet-proven fields only, per the conventions), (c) the triple-
  duplicated helm repo-add loop (extracted to `scripts/forgejo-helm-repo-add.sh`
  — the D45 fix had to be applied at three sites; the extraction kills the
  drift class). DOCUMENT-AND-KEEP (comments + this record, no behavior change):
  the guard polarity (build-containers widen on unset — the deliberate
  builder-class ruling), the registry walk shapes (two-registry union vs the
  single-registry bootstrap walk — OQ-1=B), the exit postures (warn-and-skip
  green vs red-on-setup-error — two halves of one doctrine), the concurrency
  postures, the inline-vs-script detection split, the `github.ref` fallback and
  the renovate `github.server_url` / `github.repository` compat reads (no
  proven `forgejo.*` siblings — betting the fleet's sync on an unproven context
  field is the class this plan refuses).
- 2026-11-27 human D5 (posture override, in-session): the card left
  `Worktree Creation` unchecked (D28 in-place, zero-commit posture) — the
  owner directed "you missed the worktree and branch step. Please do so".
  Human instruction supersedes the card default: kickoff mint ran complete —
  worktree `.local/share/opencode/worktree/e32e19/cf-159-refactor-build-process`,
  branch `cf-159-refactor-build-process` (MINTED a91627e06 off local main, then
  `git rebase origin/main` → branch == origin/main tip 1d46d1c84, honouring the
  OQ5 ff ruling after the `git merge --ff-only` forms denied on the coord shell
  floor), warm + session_move ran. Posture reverts to the STANDARD pipeline
  shape: coordinator commits each approved chunk on the ticket branch; the
  never-advance-main law is honoured by the branch itself. Consequences: the
  ticket folder was rebuilt in the worktree (main-checkout reads deny
  `external_directory` post-move, cp/mv deny — dump-leg carry for EXPLORE.md +
  chunks via the still-located scout session); the stray duplicate worktree
  `cf-159-refactor-build-process-2` (created by a replayed mint before the
  state was re-checked; `worktree_remove` denied out of step-10 scope) is
  removed at run cleanup; `coord_session` is captured
  (ses_de48b8d53ffeX58xO2I6x47B2k, via the session_move return + lock holder —
  the Session Rename leg itself stays unchecked, the id is recorded because it
  is legitimately known), so the `slug`-stack line lands as the combined
  `[<slug>](<session link>)` form at write-back.

## Batched question round — human rulings (2026-11-27, coord session)

- 2026-11-27 human OQ1 (the DEBUG reading): RE-DIRECTED both readings — the owner
  ruled "look at the logs and identify what makes them spammy". Neither the
  planned best guess nor the literal errexit gate stands as drafted: C02's target
  set must come from EVIDENCE in live Forgejo workflow-run logs (scout pass ->
  LOGSPAM.md in this folder), then gate those actual spam sources under DEBUG.
  The errexit-untouched posture itself is untouched by the redirect (nothing in
  the answer endorses gating `set -e`). DECISIONS D2 re-aims to the findings.
- 2026-11-27 human OQ2: RULED — narrow packaging only (D3 stands as drafted:
  `cr package` publish legs scoped to the changed set; D47.1 full-tree lock
  self-heal stays; renovate churn untouched).
- 2026-11-27 human OQ3: RULED — the C18 chart IS already applied out-of-band to
  dev and gpu. Consequences: the C01 chart hunk duplicates live state (harmless,
  keeps the tree self-contained); the D66(6) unstick sequence's chart-merge
  premise is satisfied already — what remains is landing + the owner-side STS
  recreate/verify legs. Recorded tension: EXPLORE §3.2 observed 0/10 ready on
  both clusters ~05:30Z, consistent with C17 live — C01's dev pass must
  re-observe the clusters read-only and reconcile (pods may predate the apply or
  the recreate may still be pending) rather than assume.
- 2026-11-27 human OQ4: RULED — dev node capacity OUT of scope; separate
  capacity ticket (Deferred stands).
- 2026-11-27 human OQ5: RULED — base the work on the true tip before chunks.
  Executed per D5: ticket branch rebased to origin/main (1d46d1c84); local
  `main` ref untouched (its ff denied on the coord shell floor — moot now).
- 2026-11-27 human OQ6: RULED — the owner lands THIS ticket's tree; the rebuilt
  branch's C18 content becomes the duplicate to drop. D66(6) unstick runs once,
  after that landing.
- 2026-11-27 human OQ7: RULED — renovate `LOG_LEVEL` default stays `info`
  (status quo); `DEBUG=true` raises it to `debug` only.
- 2026-11-27 human OQ8: RULED — the cheap single-line diag echoes stay ungated;
  DEBUG gates only the heavy dumps (as C02's evidence-driven scope decides).

## Rework decisions (plan, 2026-11-27 — post-batched-round rework)

- 2026-11-27 plan D6 (the same-file collision, the wave re-order):
  build-charts.yaml is now owned by THREE chunks — C02 (the (a)(b)(c)
  quiet/capture legs, per the OQ1 evidence redirect), C03 (the packaging scope),
  C04 (the unification) — so the draft's wave-2 C02/C03 parallelism would have
  interleaved same-file edits. Re-ordered: 1=C01, 2=C03, 3=C04 (depends C03),
  4=C02 (depends C03+C04); the coordinator's suite-green gate between chunk
  commits keeps the file sequential. Rationale: C03 lands the cr-package step
  shape change first, so C02(c)'s echo capture wraps the final scoped loop; C04
  extracts the triple-duplicated repo-add loop to
  `scripts/forgejo-helm-repo-add.sh` next, so C02(b)'s output capture wraps the
  single script invocation per leg (the one-line-summary-per-leg shape LOGSPAM
  recommends) instead of an inline loop a later chunk would move; C02's (a)
  fetch-quieting is orthogonal but same-file and lands last, so all of C02's
  suite re-aim happens once against the final shape with no re-aim of later
  chunks. Rejected: the leg split (C02's (d)+(e) diag/renovate legs — the
  draft's entire C02 scope — as a wave-2 parallel with C03, the build-charts
  noise legs as a new C05 in wave 4). Why rejected: it mints a fifth chunk for
  one logical change (the DEBUG-gate + quiet-by-default doctrine) and splits
  one review gate across two waves of the same change; the (d)/(e) gates are
  the smallest log targets (≤72 ln, LOGSPAM) and the card's priority order
  (runner fix > packaging scope > log noise) defers them cheaply; fewer
  cohesive chunks is the planning rule.
- 2026-11-27 plan D7 (the C02 evidence re-aim, mechanism findings): the gate
  set is the LOGSPAM.md ranking, D2's errexit-untouched law unchanged (OQ1's
  redirect endorses nothing about `set -e`): (a) the build-charts git-fetch
  ref enumeration + progress block (~976 ln/fan-push) — the two explicit
  `git fetch --tags` (build-charts.yaml:447/:507) take a DEBUG-gated `-q`
  form (empirically verified: `git fetch -q` is fully silent; a non-tty fetch
  WITHOUT `--progress` still emits the per-ref summary); the five full-depth
  `actions/checkout@v7` steps take `show-progress: false` (input default true;
  v7 source-verified: the action's fetch args are `--no-tags --prune
  --no-recurse-submodules` + `--progress` only when `show-progress` is true —
  no `--quiet`/refspec surface) — removing the `remote:` progress block only;
  the checkouts' per-ref summary lines are a DOCUMENTED RESIDUAL (the action
  cannot quiet them); the `fetch-depth: 0` lines stay byte-unchanged (law).
  (b) the `helm dependency update` / `repo add` chatter (~700 ln) — output
  capture to a per-leg log file + one summary line per leg; the full-tree
  self-heal loop's BEHAVIOR is unchanged (D47.1), only its output is captured.
  (c) the `cr` package/upload/index echo (~250 ln) — output capture + one
  summary line per leg; the registry `curl` push leg stays (real work).
  (d) the heavy diag dumps in build-containers + builder-bootstrap (the 72-ln
  release legs — the smallest target) — DEBUG-gated; the one-line echoes stay
  ungated (OQ8). (e) renovate `LOG_LEVEL` default STAYS `info` (OQ7 — the
  scout's `warn` recommendation is overruled); `DEBUG=true` → `debug`. The
  act-runner platform noise is not gateable from workflow YAML — out of scope,
  recorded.
- 2026-11-27 plan D8 (the C01 source fix + the main-moved finding + the
  baseline re-measure): the cf-55 r8 round (14:39–14:40Z, concurrent with the
  batched round) landed on main: `6ffeeb87e` (D67: the owner's REVERT
  directive — pull the merged C17 refactor out, restore the previously working
  state, single commit as requested; C18 NEVER landed main — the re-anchor
  dropped the C18 commits from the rebuilt branch ref, which now points at
  main's tip `5bea6160b`) + `5bea6160b` (the plans record: the r8 revert
  record, D67, the fence-trip law). Consequences: (1) the C01 port source is
  the commit objects 3d2159dca (the red-first contracts) / 67569ebfe (the chart
  delta), NOT the branch ref (its files now carry the reverted state —
  porting from the ref would import the revert, not the fix); the objects
  were verified resolvable at rework time, C01's dev pass re-verifies at run
  start and stops with NEEDS_INFO if GC'd (D1: never re-derive). (2) The
  ticket branch is 2 commits behind the moved main (the revert touches the
  same chart/test files the C01 port owns); OQ5's "base on the true tip"
  principle collides with D1's no-re-derivation law (a rebase onto
  `5bea6160b` would move the C18 port onto the reverted registration shape) —
  the base holds at 1d46d1c84; the chart-hunk fate at landing (D67 repo
  revert vs OQ3 live out-of-band C18 parity) is the owner's landing-leg call
  (OQ6 mechanism owner-chosen), surfaced as plan open question 9 for the
  approval round. (3) The C01 read-only cluster-reconcile observation leg
  (OQ3's recorded tension): the dev pass re-observes the dev+gpu runner pods
  read-only and records which state is live (healthy-after-apply vs pods
  predating the apply vs degraded) — fix nothing. (4) Suite baseline
  re-measured at rework time on the branch tip 1d7979c1e (base 1d46d1c84 =
  a91627e06 + 2 file-disjoint CI-bump commits; all offline): dev-forgejo-
  runner 67 ok, gpu-forgejo-runner 25 ok (corrects the 24 recorded at
  planning — the a91627e06 tree also reports 25; the earlier handoff number
  was stale), forgejo-build-charts 34 ok, forgejo-main-sync 18 ok,
  forgejo-build-containers 50 ok, forgejo-builder-bootstrap 20 ok,
  forgejo-renovate 10 ok, forgejo-ci-surface t1–t3 ok / t4 admitted red
  (unchanged); `helm lint charts/forgejo-runner` + the hermetic `helm template`
  pass.

## Landing merge (2026-11-27, coord, owner-ruled)

- 2026-11-27 human D10 (merge-conflict ruling, verbatim: "So if you have a fix
  for the issue I raised, include that, otherwise leave the reverted and
  functional chart." + "No merge pending there" for the main checkout):
  the landing merge of origin/main INTO cf-159-refactor-build-process takes
  MAIN's side for charts/forgejo-runner/values.yaml + dev/gpu-forgejo-runner.sh
  (+ auto-merged gpu suite force-restored to theirs): the card's runner issue
  was resolved by the owner's cf-55 r8 REVERT (6ffeeb87e, D67) — this ticket's
  C18 port fixes the C17 SHAPE, which no longer exists on main, so C01's
  chart delta and its t23/t24/g12/g13 legs are DROPPED (superseded, not
  failed; D66/D67 records keep the Force/Replace + content-guard law for any
  future re-landing). C02/C03/C04 (workflows + repo-add script) fully survive:
  they answer the card's other three asks and are the ticket's shipped value.
  The build-charts.yaml conflict (owner's cf-133 C09 dead-run/empty-before
  arm + bootstrap no-marker full-set fix on the SAME resolver area vs our
  C02/C03/C04 hunks) is INTEGRATED, both sides' semantics preserved.
- 2026-11-27 coord (step-5a escape hatch): conflict integration in
  build-charts.yaml launched on `code` (file edits + live merge state in one
  session); coordinator commits the merge after re-verifying the full suite;
  no commit by code.

## Owner rounds post-landing (2026-11-27, coord session)

- 2026-11-27 human D11 (C05 approval): "Approve C05 (Recommended)" — the
  marker-fix delta (F1 empty-sha= write + byte-faithful port of the
  owner-landed 2c3a2d301 sanitizer + suite gap legs t46/t47/t19 + t15
  re-aim) runs as planned. Owner answered via message (the question tool
  aborted twice — answers treated as authoritative, same channel).
- 2026-11-27 human D12 (follow-up cards): "No cards" — the three triage
  findings (media/dev/infra shared-egress RCA from 05:16Z with the
  merge exonerated; media ArgoCD dex/notifications v3.2.3-vs-v3.5.6 tag
  drift; gpu repo-server 206-restart chronic pattern) are NOT carded;
  they ride the final summary comment for the owner. Lifecycle
  'Follow-up cards created' stays unchecked — no Inbox cards created.

## C06 owner rulings (2026-11-27, push-model change — answered in-message)

- 2026-11-27 human D13 (guard scope, verbatim: "The guard should be prod OR
  dev, except for push-gh which stays prod."): every `main-sync.yaml` job
  guard becomes contains-based membership over {prod, dev} — the
  `dev,prod` comma-list form the ROLE law already provides — so the fan's
  work jobs run when the executing instance carries either role;
  `push-gh` alone stays `contains(vars.ROLE,'prod')` (only prod writes
  GitHub). No job is dev-ONLY: it is (prod OR dev) everywhere except push-gh.
- 2026-11-27 human D14 (push targets, verbatim: "I mean push the main branch
  on prod forgejo to the upstream branch on dev and proxy-backup. To be
  clear, these pushes should actually remain prod only."): the current
  `push-dev` main→main shape is REPLACED by two prod-only push jobs taking
  prod-main content to the branch named `upstream` on (1) the dev instance
  repo CuratedForest/SpencersLab.git (remote `dev` =
  ssh://git@git.scifi.farm:22222/...) and (2) the separate Proxy-Backup repo
  CuratedForest/Proxy-Backup.git (remote `proxy-backup`, same dev-forge
  host) — deliberate cross-repo backup per owner. Both jobs guarded
  `contains(vars.ROLE,'prod')`. Credentials per the secret law (planner
  picks the reuse-vs-new-secret shape from the file's current push-gh/
  push-dev mechanism; proxy-backup is a distinct repo → its own
  owner-minted write PAT placeholder rides the runbook-comment pattern).
- Sequencing: C06 depends C05 (same file main-sync.yaml; C05 owns the
  advance-marker region next). Test legs fold into the SAME test session.

## C06 design decisions (2026-11-27, plan — D13/D14 cited, not restated)

- 2026-11-27 plan D15 (the C06 design decisions):
  (1) **Job shape: TWO separate prod-only jobs** (not one job with two
  steps) — the file's house shape is one job per push destination (the
  push-gh / push-dev precedent); a red mirror push stays isolated from the
  other (a dev-upstream refusal does not mask a successful proxy-backup
  push and vice versa), and the suite pins each job's guard / env /
  refspec separately.
  (2) **Names**: the `push-dev` job is REPLACED by `push-dev-upstream`
  (the destination is explicit in the name — the `upstream` branch of the
  dev instance repo, not its main); `push-proxy-backup` is new. The old
  `push-dev` main→main mirror is gone (D14).
  (3) **Guard idiom: ONE consistent shape** — the house
  `contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev')` for the five
  work jobs; the three push jobs (push-gh + the two backup pushes, D14:
  "these pushes should actually remain prod only") stay byte-exactly
  `contains(vars.ROLE, 'prod')`. No job is dev-only; NO `vars.ROLE == null`
  widening enters the file — unset ROLE renders empty → nothing fires, the
  same fail-safe as today (the per-file polarity law holds; build-
  containers' widen stays the documented exception, untouched).
  (4) **Credentials (the reuse-vs-new-secret shape, from the file's current
  mechanism)**: the dev-repo upstream push REUSES the existing placement
  `vars.PUSH_URL_DEV` + `secrets.PUSH_TOKEN_DEV` (same repo the old push-
  dev targeted — only the refspec changes main→upstream; no new key). The
  distinct Proxy-Backup repo gets its own placement pair `vars.PUSH_URL_
  PROXY_BACKUP` + `secrets.PUSH_TOKEN_PROXY_BACKUP` (its own owner-minted
  write PAT — a distinct repo cannot ride the dev repo's PAT; the runbook
  comment joins the header's placement documentation, the `PUSH_URL_*` /
  `PUSH_TOKEN_*` naming pattern; minted on the prod instance, the only
  writer). D14's ssh URLs (ssh://git@git.scifi.farm:22222/...) are the
  LOCAL git remotes identifying the repos/hosts for the runbook only — the
  workflow keeps the file's established `https://x-access-token`
  composition and the no-instance-URL-literals law (the minted var must be
  the https form the `${PUSH_URL#https://}` strip expects).
  (5) **Push posture**: plain, never force, ONE push statement per backup
  job, refspec exactly `HEAD:refs/heads/upstream`; a refusal (diverged
  target / non-FF) exits the step red under `set -euo pipefail` naming the
  step — the loud-red class; a successful push on an already-current
  target is the calm-green (the plain push succeeds — the up-to-date case
  is not a refusal). The D54-era classify law is honored at the push level;
  no `--force` / `+refs` / `push -f` anywhere.
  (6) **Marker interaction — assessed SAFE, the law untouched (not
  re-derived)**: `advance-marker` is Forgejo-local — it pushes
  `ci/last-built` to the EXECUTING instance's own repo (same-repo
  credential, no PAT) and reads nothing cross-instance. On a dev-role fan
  the dev instance develops its OWN local marker: the dev-role builders are
  prod-guarded no-ops (build-charts' five jobs all `contains(prod)`;
  build-containers' release job is prod-or-null → skipped on `dev`), so
  `bump_sha` is empty → the C05 sanitizer's event-sha fallback → the first
  dev fan CREATES the dev-repo-local `ci/last-built` (a plain push to a
  missing ref succeeds); subsequent dev fans run the normal `marker..sha`
  dance against the dev-local ref. Builder-side resolvers on the first dev
  fan see a missing marker → the designed no-marker arm (full-set
  detection on the empty tree), and the dev-role publish jobs are
  prod-guarded no-ops — nothing published, nothing red. The D53/D54
  endpoint/classify law is byte-untouched; the new surface is one
  dev-repo-local ref — a runbook note, not a mechanism change.
  (7) **Double-publish — assessed SAFE**: every shared destination keeps a
  single writer — GitHub main: push-gh (prod-only); the dev repo's
  `upstream` branch: push-dev-upstream (prod-only); the Proxy-Backup repo:
  push-proxy-backup (prod-only); the dev repo's `main`: written by the dev
  instance's own pushes — the old prod→dev `main:main` mirror is GONE (D14
  replaced it with the `upstream`-branch mirror), so no ref has a prod/dev
  writer pair; the pushes cannot ping-pong (the header law, now carried by
  the three prod-only push jobs). The FF-guard law (plain push, never
  force, refusal-classify) is intact on every push. The dev stage's own
  new surfaces (its local marker, its ArgoCD fan-out — the designed
  unset-vault warn-and-skip-green posture covers a dev instance without
  its own key pairs, runbook note: the dev instance's ArgoCD key pairs
  must target the dev-stage clusters — the fleet-blind shape cannot
  distinguish, instance-side config is the placement; its Coder template
  publish — the coder workflow's EXISTING `contains(dev) || contains(prod)`
  internal guard, which the flip activates on the dev Coder — the designed
  shape, not a C06 invention) are the D13 design intent. No guard-leg
  beyond the suite pins is needed.
  (8) **Landing interaction (b)**: C06 edits our branch's pre-rework
  `main-sync.yaml` (the guard lines, the push jobs, the header re-truths);
  origin/main's cf-139 rework has already restructured sync-fanout there —
  at landing, main's side wins the rework region and the C06 surface must
  be re-applied on top of the reworked shape; C06 ADDS to the recorded
  reconciliation surface (the t3 job-set / t5 credential-matrix pins are
  the re-aim carriers either way). Reconciliation stays the owner landing-
  leg note (the DECISIONS post-landing record).

## C06 approval (2026-11-27, coord question round)

- 2026-11-27 human D16: "Approve as drafted (Recommended)" — C06 executes as
  planned (D13/D14/D15 shape, incl. the three runbook consequences:
  dev-local marker, dev fan-out going live with dev-stage ArgoCD key pairs,
  dev-main de-mirroring). Owner-side pre-first-fire: mint the Proxy-Backup
  write PAT as PUSH_TOKEN_PROXY_BACKUP (+ PUSH_URL_PROXY_BACKUP placement)
  on the prod instance. plan_status -> approved (C05+C06).

## Drift record (2026-11-27, coord)

- 2026-11-27 coord D17 (origin/main moved AGAIN): during C05 dev, local
  `main` advanced to `51ab56ae0` (cf-133 merge 22:09Z) — past both the
  19:30Z landing-review point and the `2c3a2d301` tip C05/C06 planned
  against. Consequence: gpu-forgejo-runner **g7 reds as baseline drift**
  (services/dev calendar hunk 26.11.5 on main vs 26.11.1 on our pre-dated
  branch — dev proved the branch's own diff touches zero g7 inputs). NOT a
  C05 defect; the owner landing-leg reconciliation now covers: (a) the
  forgejo-main-sync.sh re-pin union, (b) g7/calendar-pin drift vs moved
  main. Resolution path = the branch re-syncs origin/main at landing (next
  integration commit) or the owner lands via PR where CI runs against the
  true base.

## Deferred

- The dev node capacity issue (5/10 runner pods unschedulable, EXPLORE §3.2) —
  OQ4 ruled out of scope, a separate capacity ticket.
- The renovate chart-dep churn reduction (OQ2 second rejected arm) — separate.
- The runner image pin / `appVersion` (cf-97 deferred class) — untouched.
- `skills/seaweedfs-debug` stale `docker-build.yaml` prose (the base ci-surface
  t4 red) — the admitted-red class, another ticket's sweep card.
- Stale duplicate ticket folder left in the MAIN CHECKOUT
  (`/home/coder/SpencersLab/.agents/plans/2026/2026-11-cf-159-refactor-build-process/`,
  frozen at ~14:45Z, unreachable from this session post-move) — owner-side
  cleanup or a future run there; the worktree copy is authoritative.
- Duplicate worktree `cf-159-refactor-build-process-2` — removed at step-10
  cleanup (D5).

## Post-landing delta (2026-11-27, plan — the C05 fix cycle)

- 2026-11-27 human D9 (post-merge ruling, verbatim via coord): F2 =
  "Keep skip + F3 belt only" — the bump job stays needs-skipped on no-op
  fans; the fix is F1 (the explicit empty `sha=` write on the `nothing to
  bump` branch, the 1ada03a50 no-write lineage) + the F3 consumer-side
  sanitizer in `main-sync.yaml`. EXPLICITLY ACCEPTED CONSEQUENCE: the D47.1
  full-tree self-heal stays skipped on no-op fires (and on red-smoke
  fires, the bump job stays needs-gated on test-build). Rejected: the F2
  always-run bump re-aim (`needs: [changes]`; release + forgejo-publish
  `needs: [bump, test-build, changes]` — the red-smoke would let the
  version walk land before the blocked publish, the D47.2-adjacent sub-
  question the owner declined) and the `needs.*.result` gate (no fleet
  precedent on this 15.0.10/act instance; the context-adoption convention
  refuses betting a workflow on an unproven context field). The F3 belt's
  CANONICAL SHAPE = the owner-landed `2c3a2d301` sanitizer (single-quoted
  `RAW=` capture of the `needs.build-charts.outputs.bump_sha` expression;
  `case "$RAW" in ""|*'{{'*)` → the `$GITHUB_SHA` fallback; 40-hex win
  arm; resolved-malformed LOUD `exit 1` naming bump_sha — pinned by main's
  t14 contract + 4-scenario sim): C05 ports it BYTE-FAITHFULLY into the
  branch rather than minting a sibling shape (the post-port region is
  byte-identical to origin/main → zero conflict surface on the fix region
  at landing; the owner already landed and reviewed this exact belt; the
  silent calm fallback satisfies the calm posture, and the loud class is a
  strict superset of §8 F3's silent fall-through — a resolved-but-
  malformed value must go RED, never fall back quietly).
- 2026-11-27 plan (the `event_name` watch note — owner ruling "Record and
  watch", no hardening chunk, no research): act 13.2.0's `forgejo.event_
  name` resolves INCONSISTENTLY in the inline called-job context (`workflow_
  call` in fan #364, the outer `push` in #366/#367 — same platform, same
  files, consecutive fires); on the outer-event fires the marker step's
  non-call early-exit branch (build-charts.yaml:65-68) fires, silently
  bypassing the marker anchor and degrading detection to the `before..sha`
  arm (functionally benign on the observed fires — the arm covers the push
  range). WATCH FOR: a chart-changing fan landing on the `empty changed set
  on a real before..sha range` warning instead of the `changed set verified
  empty: marker..sha` line (the marker anchor un-bypassed) — if observed
  repeatedly, source-level act context-resolution analysis is the follow-up
  candidate (DIAGNOSE-MERGE §8 F4). No chunk, no research — the ruling
  stands.
- 2026-11-27 plan (the P1 runbook note — owner ruling: runbook note only,
  no workflow change): on this Forgejo 15.0.10 / act 13.2.0 fleet, a
  `uses:` job in the fan (build-containers / build-charts / push-coder-
  templates) ALWAYS displays exactly [Set up job, Complete job]; the called
  workflow's full step list is visible (a) INLINE in the wrapper job's log
  (the called jobs execute there — see healthy fan #362's 8m22s build-
  charts log) and (b) in the called workflow's own standalone runs, which
  appear as separate "Called from main-sync" runs. The 2-step rows on a
  no-op fan are the correct platform shape, not a regression. The real
  signal of a broken fan is the `advance-marker` red + ~27s duration, not
  the 2-step rows.
- 2026-11-27 plan (origin/main moved past the landing — recorded, NOT
  re-based/merged: git writes are the coordinator's, the landing leg is
  the owner's): the tip is `2c3a2d301`, 20 commits beyond the b7db9a59f
  landing — the cf-139 ArgoCD fan-out rework chain (the 22-row org key-
  pair env enumeration C10, the fleet-blind blobs + inline filter C13/C14,
  the `EVT_REF` fold, the runbook/contract adaptations) + the deploy-
  incident sanitizer `2c3a2d301` (the F3 belt C05 ports). The post-landing
  delta touches `main-sync.yaml` (the rework region + the sanitizer hunk)
  and RE-PINS `tests/services/forgejo-main-sync.sh` (a 940-line rewrite
  carrying t14); ZERO delta on `build-charts.yaml` / `forgejo-build-
  charts.sh`. At landing: main's side wins the cf-139 rework region
  (separate landed ticket — the D10 "the functional side" precedent); the
  advance-marker region is byte-identical on both sides after C05's port;
  the `forgejo-main-sync.sh` landing reconciliation (our t1–t19 vs main's
  re-pinned suite) is an owner landing-leg call. The ticket branch stays
  at b555e1120; no rebase/merge by the pipeline.
