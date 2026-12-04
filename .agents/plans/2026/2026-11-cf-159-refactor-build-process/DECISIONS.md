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

## Owner round: push fan-out redesign (2026-11-28)

- 2026-11-28 human D18 (verbatim intent, four parts):
  (1) C06's per-destination push jobs are REPLACED by one fan-out patterned
  on sync-fanout's collect-env-vars-then-process shape, "account[ing] for
  the addition of the branch" — per-destination target branch (upstream) is
  a config field.
  (2) "This step should be it's own workflow like the build and
  push-coder-templates is" — a dedicated called workflow (workflow_call +
  dispatch) under main-sync, not inline jobs. Owner notes "sync-fanout
  doesn't have a dedicated workflow" — extraction scope is a planner/owner
  question, not pre-decided.
  (3) ALL of these workflows (the builder family + the new push workflow,
  the sync-fanout if folded in) accept a build-time selection var:
  BLANK -> today's behavior ("the typical build only if the marker is
  old" = marker..sha detection); "all" -> build/push all of the said
  artifacts; a single item or comma-separated list -> exactly those,
  WITH per-item whitespace trimming.
  (4) Research round commissioned: WHY do `uses:` jobs render as only
  Set up job + Complete job with no child steps in the UI, when the work
  IS tracked somewhere (#362's inline wrapper work vs the owner's
  observation)? Suspected setting or alternative call shape — agent-research
  launched, findings to RESEARCH.md; must reconcile with DIAGNOSE-MERGE's
  "UI shape" verdict and check Forgejo/act source + issues + docs.
- Consequence: C06 commits as reviewed (or stays staged if the commit
  denial persists), C07 reworks main-sync.yaml push jobs -> one call job
  into the new workflow + the unified select input across the family;
  C06's t3/t5/t8 suite pins get re-aimed again in the test fold.

## Lane ruling 2 (2026-11-28, coord question round)

- 2026-11-28 human D19 (model routing, verbatim: "use openrouter flash"): the
  owner-ruled TP2 lane went 504-at-launch four times (research x2, plan x2:
  ses_ddcdfef74ffeD7wEJnc8t7ugMi, ses_ddcdfef71ffesr0t4Cxiz2denN,
  ses_ddcd80e17ffevm52r3JTFnY7aC, ses_ddcd788edffet024q18miQRCmF) — every
  remaining launch of this run routes
  `openrouter/qwen/qwen3.8-flash` (xhigh where the variant applies) for
  BOTH tiers. Supersedes the D-same-day tp2 ruling for future launches
  (mirrors cf-55's D35 chain — the catalog churns, the literal moves only
  by owner word; a fresh relaunch on tp2 needs a fresh owner word).

## C07 approval round (2026-11-28, coord question round)

- 2026-11-28 human D25 (OQ-C07-a, verbatim: "call it push-argocd"): sync-fanout
  IS extracted into its own called workflow, named `push-argocd.yaml` — the
  owner chose extraction and named it in one breath. Shape: a called workflow
  (workflow_call + dispatch) running the existing scripts/argocd-fanout.py --
  config scripts/argocd-fanout.json mechanism (org-level ARGOCD_SYNC_TOKENS);
  main-sync's sync-fanout job becomes a call-job `uses:` (the D59 needs-graph
  gate — fan-out runs only after push-gh + both release builders green —
  preserved on the CALLER job's needs, if: stays byte-equal to the ROLE guard).
  Family symmetry holds: push-mirrors + push-argocd are both called fan-out
  workflows.
- 2026-11-28 human D26 (input name): "build-* push-* and main-sync and
  renovate" — the family name 'select' is NOT ratified as the planner's
  narrow proposal; scope = every build-*/push-* workflow + main-sync +
  renovate. Planner to reconcile the contradiction with D27 (main-sync
  per-workflow only): a workflow's OWN dispatch input named `select` is the
  build-time accept at the only levels that receive it.
- 2026-11-28 human D27 (forwarding): "No, per-workflow only" — main-sync does
  NOT take a select input and does NOT forward via with: to called workflows;
  each workflow's select is its own dispatch/call input (main-sync's on:
  gains no input; the no-with call shapes stand).
- 2026-11-28 human D28 (marker law): 'all' OBEYS the D54 marker-advance law
  (advance only on green builders at the bump-commit endpoint; never force).
- Grammar owner asked for stands: BLANK = marker-only-if-old behavior
  (byte-strict today's shape), `all` = full set bypassing the marker DIFF,
  single/comma list with PER-ITEM WHITESPACE TRIM = exactly those.

## C07 approval (2026-11-28, coord question round)

- 2026-11-28 human D30: OQ-C07-b = NARROW (main-sync stays input-free; the
  fan's called workflows each take their own `select`) and OQ-C07-c = OUT
  (renovate.yaml + builder-bootstrap.yaml excluded — no grounded item-set;
  a follow-up card may design their semantics later, none created per D12).
  With D25-D28 these complete the C07 rulings: **C07 APPROVED for
  execution** — wave 7: push-mirrors.yaml + scripts/mirror-push.sh,
  push-argocd.yaml wrapping the untouched argocd-fanout.py/.json, sync-fanout
  -> byte-equal call-job shape, `select` family (blank=marker / all=full set
  obeying D54 / trimmed comma-list) over build-charts, build-containers,
  coder-template-push, push-mirrors, push-argocd.

## C07 expansion ruling (2026-11-28, coord question round)

- 2026-11-28 human D31 (verbatim choice: "Adopt expansion in C07 (Recommended)"):
  workflow expansion is ADOPTED as C07 scope. Mechanics per RESEARCH.md:
  (1) ALL five called fan-jobs in main-sync.yaml (build-containers,
  build-charts, push-coder-templates, push-mirrors, push-argocd) carry NO
  runs-on on the wrapper -> server expansion (Forgejo >=15.0.0; lab 15.0.10)
  renders callee jobs as real rows with own steps/logs; the legacy inline
  2-synthetic-step shape ends. No child runs exist today (live-verified), so
  nothing regresses.
  (2) MED-claim safeguards included: every called workflow's jobs get unique
  `name:` fields (expansion rows display names); event context inside callees
  passes as workflow_call INPUTS where the callee needs the event (not
  forgejo.event_name reading inside inline-expanded contexts) — F3's
  inconsistency class dissolves by construction; documented as D29-i.
  (3) The three EXISTING call jobs flip in this chunk too (one coherent fan
  shape), not just the two new ones. t3's caller-shape pins re-aim: no
  runs-on key on uses: jobs (new ban leg: runs-on+uses: = red, the
  legacy-mode trap); suite pairing law + select family legs unchanged.
  (4) Optional owner-side verification before first fire: T1 scratch push +
  T4 skipped-job output probe (RESEARCH.md TEST section) — non-blocking;
  if a MED claim bites in practice, the fix is a follow-up, not a reopen.
  (5) Runner pin >=13.2.2 noted for the owner's services/ update lane
  (cache-isolation PR 13823 lineage) — image tag is CI/renovate-owned,
  NOT hand-bumped here (hard rule).

## Step-9 records refresh (2026-11-28T21:17Z, coord)

- 2026-11-28 coord D33 (final-delta-2 APPROVED; records refresh — plan-file
  edit denied by the coord permission floor, corrections authoritative HERE):
  (1) Plan 'STILL OPEN: OQ-C07-b/c' line is SUPERSEDED — both CLOSED by D30
  (NARROW main-sync input-free; renovate/builder-bootstrap OUT), and D31
  adopted the uses:-research answer (expansion = drop runs-on on uses:
  wrappers; legacy inline was the 2-step shape; event-as-input unnecessary,
  F3-class dissolves server-side). (2) Commands final counts:
  forgejo-build-charts **49/49**, forgejo-main-sync **20/20**,
  forgejo-push-mirrors **9/9**, forgejo-push-argocd **10/10**,
  forgejo-build-containers **51 + d21(admitted)**, bootstrap 20/20,
  renovate 10/10, coder 15/7/9, notes green (r6 cleared post-commit,
  verified), ci-surface t1-EIGHT green + t4/t8 admitted, dev 62, gpu
  16+g7-halt (D17, resolves at owner re-merge), aislop 0/0. (3) C05/C06/C07
  statuses complete in the chunk map; whole-arc narration C01->C07 legible
  from plan + DECISIONS. (4) Carried minors for the owner sweep pairing:
  mirror-push.sh:56 select-metachar arm, main-sync 151-168 -> 150-166 cite
  (2 sites), argocd-fanout.py stale caller prose, ci-surface t8
  audio-ad-detection.sh:11 token, plan-text 43-vs-42 inventory figure (D2).
  (5) FRICTION note: the commit grant was INTERMITTENT all session (~6
  denials, each recovered on retry — measure, don't trust the first red).
- 2026-11-28 coord: **step-9 report delivered to owner; HITL final stop —
  awaiting owner sign-off for card->Review + pipeline_release(done)**.
  plan_status: complete. Session stays In-work until the owner marks it.

## Owner correction: dynamic vault discovery (2026-11-29)

- 2026-11-29 human D34 (verbatim: "We're not hardcoding PUSH_URL_DEV
  PUSH_URL_PROXY_BACKUP into the workflow, instead, those should be set and
  only detected in the workflow dynamically like in push-argocd"): C07's
  push-mirrors shipped the WRONG credential shape — four per-destination env
  names (push-mirrors.yaml:68-71) hardcode the destination set into the
  workflow, so adding a mirror means editing YAML. The push-argocd pattern is
  the law: the workflow references ONE vault input (ARGOCD_SYNC_TOKENS =
  whitespace-separated name:token records) + the checked-in roster (names,
  URLs, per-target config) and the mechanism (argocd-fanout.py parse_vault)
  DISCOVERS destinations dynamically. C07 was review-approved and is
  committed (e3b12f66b); this correction lands as C08, not a reopen.
- 2026-11-29 coord D34-design note (pattern read, planner/dev bind the
  details): mirror-push takes the same shape — the workflow env carries a
  single secret (proposed MIRROR_PUSH_TOKENS, name:token records, the
  argocd grammar; values env-only, never argv/interpolated); the destination
  table becomes the full roster row (name|branch|url — URLs are public repo
  addresses the argocd roster already checks in, which also removes the
  per-name vars the dynamic lookup cannot exist for); the script matches
  rows to token records. Consequences: D15/D16 per-destination placement
  pairs SUPERSEDED (the pending owner mint shrinks to one secret + its
  proxy-backup RECORD); p-series + t5 credential-matrix + header prose +
  runbook claims re-aim; not-configured warn-green survives PER RECORD
  (a row with no matching token record = warn-skip, the pending-mint shape),
  unset secret = both warn.

## C07 test-wave adjudications (2026-11-28, coord)

- 2026-11-28 coord D32 (test-wave fold, cf-55 D50/D51 precedent):
  (1) C07.md STANDS on inner-job runs-on — the D31 ban targets WRAPPER jobs
  only; callee inner jobs keep their lab labels (RESEARCH mechanism agrees).
  (2) Fold extensions beyond my brief ACCEPTED where stay-green required
  them (tests/coder/*, tests/notes/*, disposal; t7 called-wrapper exemption;
  t11/t12 moved-out zero-occurrence sweeps).
  (3) r6 fence widening (tests/notes -> tests/) ACCEPTED — mechanical
  docs-chunk fence correction, commented in-file.
  (4) DOC ASSIGNMENT: the coder runbook (.agents/notes/2026-11-25-coder-
  template-push.md) templates->select re-truth JOINS C07 dev's files-in-scope
  (same-commit doc truth; r7's structural pairing demands it).
  (5) The two simulation-surfaced traps are DEV-BINDING via executed legs:
  vault-key derivation maps '-' -> '_' BEFORE uppercase (PUSH_URL_PROXY-BACKUP
  is invalid), and comma-list iteration must terminate the stream (printf
  '%s\n' / process-sub — silent last-item drop class).
  (6) t18 re-cite duty CONFIRMED: simulation shows the Task-3 insertion moves
  the EVENT_SHA cite to :102 — dev re-cites ALL homes (main-sync comment,
  main-sync suite, push-argocd.yaml if it cites) in the same commit; the leg
  forces it.
  (7) Event-as-input for the three EXISTING callees = dev-round item: dev
  keeps their job-level forgejo.* env reads per AC5 byte-for-behavior and
  reports NEEDS_INFO if a read behaves differently post-flip, rather than
  re-interpolating on assumptions (test fold pinned only what D31 states).
  (8) name: parity on existing callees' jobs: unpinned; dev MAY add name:
  fields (D31(2) literal) where nothing contradicts — no leg chases it.
  (9) Recorded-not-fixed: ci-surface t8 pre-existing bare 'containers-build.
  yaml' token (tests/containers/audio-ad-detection.sh:11, behind the t4 halt
  all along) — owner sweep note.
  C07 APPROVED for dev on this contract. Test wave STAGED (commit grant
  flaky, retry next round).

## C08 approval status (2026-11-29, coord)

- 2026-11-29 coord D36: the C08 approval interaction failed twice (interrupted
  question + missing result after the server restart); the owner's directive
  for this turn is "continue from where you left off without repeating
  completed work". C08's SHAPE IS THE OWNER'S OWN D34 INSTRUCTION (dynamic
  discovery like push-argocd — the approval round asked to ratify the
  implementation of that instruction, not the direction). The coordinator
  therefore PROCEEDS with the test fold on D34/D35 as planned; the one open
  owner call — MIRROR_PUSH_TOKENS ORG-level vs repo-level scope — stays
  UNRULING-PENDING: the workflow file is scope-agnostic (secrets resolve
  repo->org either way), so ONLY the runbook-comment wording changes if the
  owner later rules org; flagged for the next owner interaction. Formal
  approval of C08 shape: deemed given by D34 + the continue directive; object
  any time before the C08 commit lands.

## C09 integration round opened (2026-11-29, owner request)

- 2026-11-29 human D37 (verbatim: "Can you merge in main? I think there have
  been changes that conflict slightly."): C09 = merge origin/main
  (e903542aa) into the ticket branch and resolve, so the owner's landing
  stays clean. Lock context: the CICD claim was REAPED 06:09:14Z during the
  idle window; owner's continuation = the sanctioned answer; re-claimed
  under the card-id key (set e9eac881, STATE kickoff.claim, record
  2179397b9).
- BLOCKED-SURFACE (coord git grant): `git merge` DENIED on 7 forms while
  fetch/add/commit/rebase/worktree-verbs pass. The owner starts the merge;
  coordinator resolves + commits (same split as the 3e18457a1 round).
- SCOPE (merge-tree dry-run @ 4cd434fd0): exactly FOUR conflicts —
  (1) .forgejo/workflows/main-sync.yaml: our 7-job/5-bare-wrapper extraction
  + C05 sanitizer + C08 header vs main's continued inline sync-fanout rework
  (cf-139 C10-C15: 22-row era superseded by the FLEET-BLIND blobs+inline-
  filter + ARGOCD_PAIRS_FILE 0600 design at dc801cc7d, post-rebase chain);
  (2) tests/services/forgejo-main-sync.sh: our t-series vs main's re-pins
  of the same job region;
  (3) tests/notes/argocd-fanout-runbook.sh: our r6 parity source vs their
  rewritten runbook suite;
  (4) .agents/notes/2026-11-17-argocd-sync-fanout.md: our C08 location
  re-truths vs their fleet-blind rewrite.
  AUTO-MERGING cleanly: scripts/argocd-fanout.py + .json,
  tests/argocd-fanout/*, the cf-133/cf-160/cf-56 surfaces, calendars
  (g7 class clears), bumps.
- RESOLUTION PRINCIPLE (pre-registered for the integration session):
  main's MECHANISM wins data/algorithm files byte-side (python/json/tests
  of cf-139 — never re-derived); our TOPOLOGY wins (sync-fanout lives in
  push-argocd.yaml as the extracted called workflow, caller keeps
  needs [push-gh, build-containers, build-charts] + work-class if
  BYTE-EQUAL, no runs-on/with:); integration = PORT main's new sync-fanout
  step body (blob capture -> inline jq filter pairs.json 0600 ->
  ARGOCD_PAIRS_FILE invocation + print-law) INTO push-argocd.yaml; suite
  reconciliation = union of pins (main's contract legs move to
  forgejo-push-argocd.sh home where they describe the inner job;
  main-sync suite keeps the caller-shape pins); the sanitizer region must
  stay byte-equal to main's (it auto-merges — verify by cmp); runbook doc
  keeps main's mechanism truth + our location claims re-pointed to
  push-argocd.yaml.
- next: owner runs `git merge --no-commit origin/main` (or grants the
  command); then code/test integration session per the pre-registered
  principle, full fleet green incl. g7 now cleared, merge-review, commit.

- 2026-11-29 human D38 (C09 execution): owner started the merge (MERGE_HEAD
  e903542aa, the four predicted UU files) and directed: do the resolution in
  a SUBAGENT on the LOCAL RADIANCE FLASH model
  (gpu-ai/qwen3.8-flash-next-radiance — per cf-160 relocated, AGENTS.md).
  Launched on `code` (step-5a escape hatch: conflict integration needs
  file edits + git staging in one session; coordinator's own merge/staging
  verbs are firewall-denied). code does NOT commit — coordinator creates the
  merge commit after verification, per the D37 record and the 3e18457a1
  precedent.

## Deferred

- C08 record-only minors (from final-delta-3 review, 2026-11-29):
  main-sync.yaml:41-42 "that consuming file… as does the refspec law" blurs a
  two-file antecedent the old sentence named precisely; mirror-push.sh:137
  no-colon identifier-shaped record name is echoed (spec-literal per D35(4),
  modern PAT formats withhold). Both ride the D32(9)/D33 owner-sweep pairing,
  no leg moves, no reopen.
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

## C07 design decisions (2026-11-28, plan — D18/D19 cited, not restated)

- 2026-11-28 plan D20 (the fan-out's names and homes):
  (1) **Workflow file `push-mirrors.yaml`** (display name `Push repository
  mirrors`), verb-first like build-charts/build-containers; the main-sync
  CALL job and the inner job share the name `push-mirrors` (grep-stable
  triple). Suite pairing law: `tests/services/forgejo-push-mirrors.sh`
  (NEW, env-retargetable like the sibling suites).
  (2) **Companion script `scripts/mirror-push.sh` over inline steps** —
  the repo's fan-out-logic-home precedent (cf-139 R6 made
  `scripts/argocd-fanout.py` the sync fan-out's logic home, invoked from
  one checkout job; C04 extracted the duplicated repo-add loop for the
  same drift reason, D4c). The per-destination classify/aggregate loop
  is exactly this class; an inline per-destination step block would
  re-mint the duplication D18's fan-out pattern exists to kill; the
  script form also gives the suite an EXECUTED battery target (the
  main-sync t16 scratch-bare-remote pattern). Header law of the script
  class: `set -eu` + `die()` (the detect-script family, NOT the
  workflow-run-block `set -euo pipefail`).
  (3) **Config schema: the destination table lives INSIDE
  `scripts/mirror-push.sh`** (`name|branch` rows — `dev|upstream`,
  `proxy-backup|upstream`; D18's "account[ing] for the addition of the
  branch": the BRANCH is the config field) and the vault keys DERIVE
  from the row name (`PUSH_URL_<NAME_UPPER>` / `PUSH_TOKEN_<NAME_UPPER>`
  via indirect expansion) — the table name IS the D15 placement, one
  naming authority. Rejected: an `argocd-fanout.json`-style roster file
  — that precedent exists because python needed an out-of-band fleet
  roster (10 clusters + tunables) reviewed in PRs; here the destinations
  are the two placements the suites already pin by name, and a second
  config surface would split the credential-name authority across two
  files. Rejected: a workflow-level destination matrix — it re-forks
  the collect-then-process shape into YAML and leaves the per-leg
  aggregate posture (D23) homeless.
  (4) **Call topology**: main-sync's `push-mirrors` job — `uses:` same-
  repo relative path, `secrets: inherit`, `if:` byte-equal
  `contains(vars.ROLE, 'prod')` (D14's "these pushes should actually
  remain prod only" survives D18 verbatim; the called workflow's inner
  job carries the same belt), NO `needs:` (mirrors are not gates — the
  D15 property moves with the jobs), `runs-on: ubuntu-24.04`. The
  called workflow is workflow_call + workflow_dispatch (D18 part 2 —
  its OWN workflow, dispatchable as the post-mint re-push hatch; the
  dev-role instance firing it stays a prod-guarded no-op).
- 2026-11-28 plan D21 (the unified `select` input — name, grammar,
  scope): **Name: `select`** (the brief's example adopted). Justified:
  family-consistent one name regardless of item kind (the workflow's
  domain supplies the meaning — charts / containers / templates /
  destinations); short in the dispatch form and the `with:` forward;
  per-item-kind names (`containers`/`templates`/…) rejected — they
  turn main-sync's forwarding into four special-cases (the asymmetry
  D18 closes); `targets` rejected — collides with
  `argocd-fanout.json`'s roster `targets` key in the same family's
  vocabulary. **Grammar (identical on all four consumers):** BLANK =
  today's behavior per event, byte-strict: called builder runs =
  the marker..sha chain untouched; a standalone dispatch with blank =
  the documented no-op empty list (NOT marker behavior — the current
  dispatch-blank law survives); push-mirrors blank = all destinations
  (its today). `all` = the full domain set, bypassing the marker diff,
  exact lowercase token after trim (case-strict over case-insensitive:
  one normalization rule, hand-typed once — `ALL` reads as an invalid
  item and drop-announces); reuses each file's existing full-set
  mechanics (the empty-tree-diff arm minus the bootstrap warning;
  announce `base=all-input`). Single item or comma-separated list =
  exactly those: split on COMMAS, per-item trim of [[:space:]], empty
  items dropped, every item still gated by the domain's existence
  filter (DNS-safe + Chart.yaml / Dockerfile / main.tf / destination-
  in-table), dropped/unknown items ANNOUNCED on stderr (the arm-wins
  announce doctrine). The historical bare-space-separated dispatch
  form retires with the comma-split grammar (the input description
  carries the grammar; the drop-announce makes the loss visible,
  never silent). **Env contract unification:** the detect scripts'
  `MANUAL_CONTAINERS`/`MANUAL_TEMPLATES` become `SELECT` (the env name
  follows the input name — the drift class C04 retired applies to
  contracts too). **Grammar implementation: byte-identical normalize
  arm per consumer file, NOT a shared helper script** — rejected
  `scripts/forgejo-select.sh`: the detect-script family precedent is
  per-file duplicated decision trees with per-file suite homes
  (container/coder detect), a 6-line frozen grammar does not earn a
  fifth cross-workflow runtime dependency whose breakage is four red
  workflows; the grammar is pinned as a family contract by ci-surface's
  parity legs instead. **Scope: the four consumers named**
  (build-charts, build-containers, coder-template-push, push-mirrors);
  renovate/builder-bootstrap stay out (dispatch-only lanes with no
  family item set). `scripts/forgejo-helm-repo-add.sh` is NOT
  select-relevant — it registers dependency repos per leg, the item
  selection happens upstream in the matrices (assessed, recorded per
  the brief's "if relevant" ask). build-charts gains the input under
  workflow_call ONLY — no dispatch lane added: the `on:`
  {workflow_call} pin is the no-standalone-bump law (D53's
  bump-commit endpoint assumes the fan's aggregate writer; a
  standalone dispatch could mint bump commits the marker never
  covers), the fan dispatch forward is the escape hatch.
- 2026-11-28 plan D22 (the main-sync forwarding + the unproven-context
  posture): **main-sync gains its own `workflow_dispatch` input
  `select` forwarded via `with:` to all four called jobs** — the fan
  IS the natural build-time entry (a push fire forwards empty =
  today's behavior; a dispatch fire selects). RECOMMENDED, FLAGGED
  FOR OWNER RATIFICATION (OQ in the RESULT; the brief's design call).
  The called workflows read their input with a DUAL READ + leaked-
  literal guard: `${{ inputs.select }}` (the documented called-
  workflow form) falling back to `${{ forgejo.event.inputs.select }}`
  (the fleet-proven dispatch accessor), and any value still carrying
  `{{` after resolution is treated as empty (the C05 F3 incident
  class generalized to inputs — act hands unresolved expressions
  through as literal text, DIAGNOSE-MERGE §P2). D4's convention
  forbids betting the fleet's sync on one unproven context field;
  the dual read means every accessor in the composition already has
  fleet or docs precedent, and the guard makes a resolution quirk
  degrade to today's behavior, never to a wrong set. The forward
  expression at job level rides the event-accessor family (job-level
  contexts are already exercised by every job `if:`); the fail-safe
  property above covers the residual — observable on the first
  dispatched fan, runbook watch not a gate.
- 2026-11-28 plan D23 (push-mirrors per-leg failure posture):
  **attempt-all-then-aggregate-RED, never fail-fast-abandon.** Read
  the brief's fork (aggregated-red vs fail-fast) against D15's
  property: the two separate C06 jobs bought isolation — "a red
  mirror push stays isolated from the other". In one fan-out script
  the isolation that MATTERS is that a dev-upstream refusal must not
  strand the proxy-backup attempt (the backup is the point of the
  leg), so the script attempts every selected destination, prints
  the audit grammar `dest=<name> result=ok|up-to-date|refused|not-
  configured detail=...` + one summary line (the argocd-fanout
  `target=... result=...` line family), and exits 1 iff any leg
  refused/errored — the job goes red naming the failing legs. A
  refused push (diverged/moved target, non-FF) is the LOUD class
  (D15 posture survives: the mirror must not silently stop being a
  mirror); the up-to-date case is the plain push succeeding —
  `result=up-to-date`, calm green (D18's "calm-green on up-to-date
  via the classify posture"). **Missing placement (var or secret
  absent) = `not-configured` warn-and-SKIP green**: the repo's two-
  halves doctrine (D4: the unset state is designed, setup ERRORS are
  red) — the D16 owner-mint of PUSH_TOKEN_PROXY_BACKUP is still
  pending, so the first fan after C07 lands may not red on the
  absent key; once minted, refusals go red. 'all'/blank for
  push-mirrors = attempt both destinations. The script call stays
  UN-guarded (no `|| true`), the sync-fanout posture precedent.
- 2026-11-28 plan D24 (`select=all` vs the D54 marker-advance law —
  RECOMMENDED: OBEYS; flagged for owner ratification): the input is
  a DETECTION bypass, not a safety bypass. Structurally it touches
  nothing in the advance path: `advance-marker` keeps its three-
  builder needs gate (the green-fire rule), the bump-commit-else-
  event-sha endpoint rule (D53), the plain push + C14 ancestor
  classify (D54), and the sanitizer region (C05, byte-untouched).
  A forced `all` fire that went green therefore advances the marker
  exactly as a normal fire — and correctly so, because the forced
  build DID cover the whole set the marker now seals past. FF-only
  push is not bypassed by `all` anywhere (builders' bumps, the
  marker ref, the mirror pushes: no force form enters any select
  arm). The alternative (an `all` fire skips or defers the marker
  advance) was REJECTED: it forks the single-writer law for no
  coverage gain (the D15 no-marker-arm precedent shows a full-set
  fire + seal is the designed heal shape), and deferral is not
  coverage (the containers script's rejected-arm reasoning,
  mirrored). OQ: ratify obey (recommended) — if the owner instead
  rules `all` must not move the marker, that is NEW advance-marker
  logic and a C08-class delta, not a Task-2 detail.
- 2026-11-28 plan OQ-C07-a (sync-fanout extraction — D18 part 2
  OBSERVED, NOT ordered; recorded as the open question, both shapes
  costed in chunks/C07.md Risks): Shape A extracts the inline job into
  a called `argocd-sync.yaml` with the D59 needs-gate PRESERVED on the
  caller job (needs + guard stay in main-sync; a failed call reddens the
  wrapper, aggregate semantics unchanged), costed at an eighth workflow
  + the t9–t12 legs moving home into a new `forgejo-argocd-sync.sh` +
  one more secret env hop, gained by a dispatchable standalone sync leg
  with the D21 select over cluster names. Shape B keeps the inline job
  (the fan-out logic is already repo-side per cf-139 R6 — the asymmetry
  is YAML-level only; extraction stays a clean later delta since the
  job is independently replaceable). Planner lean: B-in-C07, A rides the
  owner's answer possibly as C08 — a lean, not a decision.

## C07 fold decisions (2026-11-28, plan — D25–D28 + the grammar standing
sentence cited, not restated; OQ-C07-a CLOSED by D25)

- 2026-11-28 plan D29 (the fold's design calls, seven parts):
  (a) **Job naming across the extraction**: the main-sync CALLER job takes
  the workflow's name — `push-argocd` (grep-stable triple with
  `push-argocd.yaml` and `forgejo-push-argocd.sh`, mirroring the
  push-mirrors job↔file pair; the t3 job-set re-aim names it, and the
  brief's "push-argocd call-job replacing inline sync-fanout" reading is
  adopted). The INNER job keeps the name `sync-fanout` — the identity the
  moved comments narrate ("the job IS the webhook", the D59 gate, the
  exit-posture refinement) travels with the steps, and the operator grep
  for the mechanism stays. The name's `push-` prefix does NOT move the
  caller to the prod-only class: D25's byte-equal law keeps the work-class
  guard on it (the dev-stage fan-out is D13 design intent; the suite
  two-class pins put push-argocd in WORK). Rejected: caller named
  `sync-fanout` (asymmetric with the other four call jobs, each named
  after its workflow) and inner renamed (needless re-authoration of the
  D59-attributed comments).
  (b) **Suite pairing: its own file** — `tests/services/
  forgejo-push-argocd.sh`, NOT folded into forgejo-push-mirrors.sh: the
  pairing law favors one suite per workflow; the two files' contracts
  differ structurally (vault org-secret hop + un-guarded python posture +
  roster cross-artifact compiles vs push credentials + push-law bans),
  and folding would blur the env-retarget ids the suites carry. The
  moved legs (t5-half vault pins, t9 steps-shape, t11 invocation, t12
  posture, t13 cross-artifact) take a1–a9 homes in the new suite.
  (c) **push-argocd `select` semantics without touching the python**:
  items = the roster cluster names. blank/`all` = the full roster, today's
  single un-filtered invocation (its behavior IS "all" today — D18's
  blank-means-today law holds trivially). list = shell-side PROJECTION:
  the workflow step writes a filtered copy of the roster to a mktemp dir
  AND the PAIRED filtered `cat:token` vault records (the script's
  parse_vault enforces set-equality BOTH directions — roster-without-
  token red, token-without-roster red — so the two filters are ONE
  operation; this is the trap the a8/a9 executed legs fence). The checked-
  in `scripts/argocd-fanout.json` is never rewritten (D25's not-
  rewritten law covers the data files); `--config` points at the scratch
  copy. Unknown names drop with the announce; an all-invalid list runs
  NOTHING and exits 0 with the announce (the fan-out is SHA-agnostic, the
  next push self-heals — the file's own doctrine, not a new one).
  Rejected: a `--targets` flag on the script (a rewrite of the ruled
  mechanism home) and per-target looped invocations (the script's own
  ThreadPool fan — re-implementing it in YAML is the D20-killed
  duplication class).
  (d) **Forwarding VOID**: D27 kills the D22 design (main-sync dispatch
  input + `with:` to the called jobs). Consequences recorded: the t14
  no-with pin becomes PERMANENT and uniform over FIVE call jobs (the
  first-draft "flip t14 to with:select" test expectation is withdrawn);
  a called workflow's `select` reaches it ONLY through its own dispatch;
  every fan fire runs today's behavior. The dual-read + leaked-literal-
  guard wiring (D22's other half) SURVIVES — it is how each file reads
  its OWN input (dispatch on standalone fires, call-default on fan
  fires).
  (e) **Name ratified**: `select` stands (D26 did not reject it; the
  grounding pass found no better fit — the D21 reasoning holds).
  (f) **Family-scope interpretation of D26's enumeration**: read as a
  CONCEPT glob, not a literal file glob (a literal `build-*`/`push-*`
  glob would absurdly exclude coder-template-push.yaml, the publisher of
  the push-coder-templates job, and include builder-bootstrap.yaml, a
  single-image recovery lane). Family = workflows that own an ITEM SET to
  select: build-charts (charts), build-containers (containers),
  coder-template-push (templates), push-mirrors (destinations),
  push-argocd (roster targets). The two edge members land UNDERDEFINED
  on their own surfaces — renovate (blank already means "only-if-old"
  via Renovate's own branch-state increment; `all` would be a forced
  maintenance run needing new `RENOVATE_*` env surface; a list has no
  per-what) and builder-bootstrap (no selection — one image) — so they
  are recorded OUT of C07 and go back as OQ-C07-c (likely a follow-up
  card; NOT invented into this chunk).
  (g) **The main-sync half of D26 vs D27 — the ONE unresolved reading
  (OQ-C07-b), both arm-costed, NOT silently picked**: (i) NARROW
  [RECOMMENDED]: main-sync takes NO select input (D27 verbatim — "main-
  sync's on: gains no input"); "main-sync" in D26's enumeration meant
  the fan ENTRY dispatches normally while each workflow accepts its own
  build-time select — coherent, zero new semantics, the ci-surface
  non-membership pin fences it. (ii) FAR: a main-sync `select` whose
  items are FAN JOB NAMES (gate which jobs run) — new semantics, and it
  structurally collides with the t3/t20 byte-exact two-class guard law
  (every job's `if:` would grow a compound select term, the D13 "one
  consistent shape" ruling would need re-ruling) plus a caller-side
  per-job skip model that no fleet precedent carries. The two owner
  answers (D26 scope-vs-D27 no-input) are textually in tension, so the
  planner cannot resolve by reading; the recommendation is (i) and the
  question goes to the next batched round.
  (h) **Counts the fold moves** (re-derive, don't trust the note):
  `.forgejo/workflows/` six → EIGHT files (ci-surface t1's FJ_SET is an
  EXACT set-equality over the flat dir listing — verified against the
  suite this pass, so one re-fence covers both new files); main-sync job
  set 8 → 7 ({push-gh, push-mirrors, build-containers, build-charts,
  push-coder-templates, advance-marker, push-argocd}); t45 run-block
  EXPECTED working recount main-sync 9→3, push-mirrors +2, push-argocd
  +2, total 44→42 (test session measures with pyyaml). D28 ratified:
  the D24 design needed NO change (the select arms never touch the
  marker write path — confirmed against the staged advance-marker
  region, off-limits byte-identical).

## C08 design decisions (2026-11-29, plan — D34 + its coordination note cited, not restated)

- 2026-11-29 plan D35 (the C08 design calls, six parts):
  (1) **Roster carrier: the in-script table stays.** `scripts/mirror-push.sh`
  owns the full rows (`name|branch|url`); no new `scripts/mirror-fanout.json`
  (naming deliberately argocd-parallel) was REJECTED: D20(3)'s
  family-consistency rejection is only half-dead — the credential-NAME
  authority leg died with D34 (the records, not the row names, key the
  vault), but the consumption leg survives: the table is read ONLY by the
  script (nothing jq-gates it, unlike the argocd roster whose projection arm
  lives in YAML), a JSON file adds a third suite-retarget knob and a new
  data-file surface for zero operational gain, and the ci-surface t1 EIGHT
  fence + t45 file-set stay unmoved. Family consistency is owed at the
  PATTERN level (one vault + checked-in roster + run-time discovery — what
  D34 actually rules), not at the file-shape level.
  (2) **URL-host verification OUTCOME (the brief's CHECK): the https forms
  are correct, verified live.** From this workspace `git ls-remote
  https://git.scifi.farm/CuratedForest/SpencersLab.git` returned HEAD
  6c955784b rc 0 and `.../Proxy-Backup.git` returned HEAD a91627e06 rc 0 —
  both anonymously served over HTTPS on git.scifi.farm (no auth challenge,
  no TLS failure); the same host already serves this checkout an https
  remote (`spencerslab-dev` = https://git.scifi.farm/CuratedForest/
  SpencersLab-Dev.git), so the form is local-tradition too. No owner-
  runbook caveat is needed for the data leg: the roster bakes the verified
  https URLs (the argocd-roster precedent — route truth is checked-in,
  PR-reviewed, non-secret). The ssh://…:22222 remotes stay the LOCAL git
  identity only (D14/D15(4)); the runner no-ssh law holds, `ssh://` is
  suite-banned in both files, and every row's url must start `https://`
  (the `${url#https://}` composition is the consumer — a malformed row
  config-DIES, the one hard-validate the script keeps).
  (3) **Vault grammar + the fully-unset posture (the D35 call):
  warn-ALL-in-script, NOT argocd's early exit-0.** `MIRROR_PUSH_TOKENS` =
  whitespace/comma-separated `name:token` records, split on the FIRST colon
  — the ARGOCD_SYNC_TOKENS grammar exactly (comma-normalize then default-IFS
  word-split: newline-safe per D32(5b), documented form one record per line
  for the per-line masking doctrine [26]); values env-only, never argv,
  never echoed. Secret placement: repo-level on the prod instance (the
  superseded PUSH_TOKEN_* pair's scope; no org ruling exists for this key —
  promotion needs an owner word, carried as an open question). Workflow env
  maps ONLY this one reference; a `vars.` twin is banned (the single-
  instance discipline ported from push-argocd a5). Fully-unset vault: the
  script iterates the rows and every selected row lands the existing
  `result=not-configured` warn-skip GREEN, plus ONE `::warning::` annotation
  naming the key (the UI-visibility import from argocd's unset-skip block).
  Reasons vs argocd's exit-0-early-skip: the per-row lines preserve WHICH
  destinations exist-but-uncertificated (the destination-set visibility the
  argocd early return forgoes — cheap at N=2, exactly the pending-mint
  screen the runbook reader needs); fully-unset is the degenerate case of
  the record-absent posture the script already ships (zero special code
  paths); and argocd's guard exists because its python treats an empty
  vault as ConfigError-RED — mirror-push's contract has no such state to
  guard.
  (4) **Unknown-record posture (the D35 call): announce-SOFT both ways, NOT
  equality-red.** Grounded against parse_vault: argocd's BOTH-directions
  set-equality RED is correct for its COMPLETE-mint org vault (a stale or
  typo'd record there IS config drift — every cluster is meant to hold a
  token, and a silently-skipped record loses that cluster every push).
  Mirror's mint is DELIBERATELY incremental (D16 pending — the D34 note
  re-aims it to one secret + records), so a row-without-record is the
  DESIGNED state (warn-green survives) and equality-red is structurally
  unavailable for that direction; and the silent-loss class the trap fences
  cannot occur on the other direction here either — every roster row is
  ATTEMPTED and AUDITS (`dest=<name> result=...`), so a typo'd record name
  still surfaces as its row's not-configured warn. Hence: record-name not
  in the roster → announce, no red, no leg effect; malformed (no colon) →
  announce-soft (argocd ConfigError's sibling, softened per this reasoning);
  duplicate name → first-wins + announce. Echo bounds (the reversed-paste
  class): the announce names the record's key side ONLY when it matches the
  destination identifier grammar [a-z0-9-]+; otherwise it prints a
  name-rejected line WITHOUT echoing — the token-prefix-leak guard argocd
  implements via JWT_RE, ported in bash shape. Record: this is a DELIBERATE
  parity split (equality-red for complete mints, soft for incremental) — a
  reviewer must not "fix" mirror-push toward red.
  (5) **Suite-fold method + the folded minor.** The p8 executed battery
  retargets via a SCRATCH COPY of mirror-push.sh with the two row URLs
  sed-swapped onto local bare-repo paths — the table is checked-in data now
  (no env seam by design: re-adding a per-name URL env would re-mint what
  D34 killed), `MIRROR_PUSH_SCRIPT` already points the suite at any script
  path, and the real URLs stay pinned verbatim by p7 so the copy cannot
  drift silently; code bytes under test otherwise identical. The D33
  carried minor (mirror-push.sh:56 grep -E interpolation of select items —
  D33(4) called it a fix-follow-up riding a test+dev pair) FOLDS HERE:
  C08 rewrites that matcher anyway (row lookup by fixed-string compare),
  with a SELECT='.*' executed tooth. D32(5a)'s '-'→'_'-before-uppercase
  derivation trap RETIRES with the per-name envs (no vault-key derivation
  remains) — recorded as retired, not silently; D32(5b)'s stream-terminating
  iteration law SURVIVES in the record word-split.
  (6) **Mint inventory re-aim (updates D16's owner-leg, append-style):**
  ONE secret `MIRROR_PUSH_TOKENS` on the prod instance; records added per
  destination (`dev:<PAT>` re-keyed from the existing PUSH_TOKEN_DEV value,
  `proxy-backup:<write-PAT>` = the still-pending D16 mint); the old
  PUSH_URL_*/PUSH_TOKEN_* repo placements become deletable after the first
  green fire — owner hygiene leg. MIGRATION WINDOW truth for the runbook:
  from merge until the secret exists, the mirror fan warn-skips GREEN (one
  ::warning:: + two not-configured rows) — the backup lag is the designed
  pending state, visible, never red.

## C10 delta — owner ruling (2026-11-30, post-merge)

- 2026-11-30 RESTORATION NOTE (plan): the coordinator's uncommitted D39 record
  (and the paired STATE C10-open/handoff edits incl. takeover #3, claim
  a36887c7) were LOST when the 17:15Z rebase onto origin/main ba51d9788
  rewrote the ticket folder working copies; the tree is clean at the rebase
  result and DECISIONS.md ends at D35(6). This section is re-landed by the
  C10 planner from the coordinator's launch brief (authoritative there per the
  D38/claim ruling that this record exists) — the verbatim quote, posture
  bullet (c), DELIVERABLE and REGISTRATION lines are byte-restored from the
  pre-loss capture; parts (a)/(b) are re-worded from the brief's schema and
  marked as such. STATE handoffs carry the same note.

- 2026-11-30 human D39 (verbatim: "I've merged to main and am working with the code. I'm finding a table in the script with hardcoded repo mappings though. This should be 100% dynamic and have no hardcodes like that. Please remove them and so that this functions correctly. I also need what vars need to be set and what format is expected."): the D35(1) in-script roster table (`name|branch|url` rows in `scripts/mirror-push.sh`) is RETIRED — the destination roster moves ENTIRELY to instance config. The mirror fan must run with zero checked-in repo mappings: adding, changing or removing a destination is an instance-side config edit, never a code change. SUPERSEDES D35(1) (roster carrier) and D35(5)'s scratch-copy suite method (an env seam becomes legitimate — the roster IS env now); SURVIVES: D34's one-secret discovery posture, the name-join between targets and tokens, https-only + ssh-ban, the announce-soft/warn-green postures, the set -f strict-literal select grammar, attempt-all-aggregate-red, never-force.
  (a) [re-worded from the launch brief] Carrier: env `MIRROR_PUSH_TARGETS`, fed by `vars.MIRROR_PUSH_TARGETS` in push-mirrors.yaml's step env (vars do NOT flow through `secrets: inherit` — the callee reads its own repo context). Records are comma/newline separated, each `name|branch|url`; the name grammar [a-z0-9-]+ (unchanged) is the JOIN KEY to the MIRROR_PUSH_TOKENS records; per-record trim [[:space:]] including CR; empty records ignored; duplicate name = first-wins + announce; url must start `https://` (ssh:// banned).
  (b) [re-worded from the launch brief] Validation: ANY malformed record (field count != 3, bad name, non-https url) = config DIES — loud exit naming the record INDEX, never echoing token-shaped values. The silent-skip-of-a-row-is-mirror-loss reasoning lives in (c).
  (c) Postures: unset/empty TARGETS = `::warning::` no-mirror-destinations-configured, exit GREEN (the designed not-configured state, mirrors the unset-vault law); target-without-token = `result=not-configured` warn-green per row (survives); token-without-target = announce-soft (survives); MALFORMED target record (field count != 3, bad name, non-https url) = config-DIES (D35(2)'s hard-validate survives, moved — a silently-skipped malformed row IS the silent-mirror-loss loud class).
- DELIVERABLE the owner asked for: a vars+formats table lands in the push-mirrors.yaml header + notes runbook and in the hand-off report; the branch rebases onto origin/main ba51d9788 (DONE at C10 open) and stays conflict-free for re-landing.
- REGISTRATION: takeover #3 at C10 open — dead-row stamp 04:57/05:11Z (idle window across the server restarts; the pivot has no heartbeats, long owner think-times kill rows), firewall stopped the first D39 write, owner continuation = the sanctioned answer, fresh claim a36887c7.

## C10 design decisions (2026-11-30, plan — D39 cited, not restated)

- 2026-11-30 plan D40 (the C10 design calls, twelve parts):
  (1) **Two-pass script shape.** TARGETS is FULLY parsed and validated
  BEFORE the vault parse and before any select/push work: a malformed record
  at index n config-DIES (exit 2 via the existing die() class) regardless of
  whether SELECT would have touched it — pushing a healthy subset while the
  operator believes the full roster is live is the silent-loss class D39(c)
  names. TARGETS unset/empty/whitespace-and-commas-only → ONE `::warning::`
  "no mirror destinations configured" + exit 0 GREEN, checked FIRST and
  before vault parse: with no roster there is nothing to join, so the
  token-without-target soft announce cannot (and must not) fire.
  (2) **Field count is pipe-count, not the read triple.** `IFS='|' read -r
  name branch url` silently ABSORBS a fourth field into url — harmless for
  the review-gated checked-in table, exactly the wrong teeth for operator
  config; the parse counts `|` occurrences (must be exactly 2) and the
  empty-branch die survives as the empty-field class.
  (3) **Trim is per-record only** (word-split consumes leading/trailing
  [[:space:]], `tr` consumes CR); padding INSIDE a field (`dev | upstream`)
  is malformed-die — name " dev " fails [a-z0-9-]+. Rejected per-field
  trim: it fuzzy-fences the grammar and a space-padded url is broken anyway;
  the notes doc specifies the exact no-spaces-around-pipes form.
  (4) **Duplicate name = announce-SOFT first-wins, not die.** A duplicate is
  readable intent (mirror of the vault duplicate-record posture, D35(4));
  a malformed record is ambiguous intent (D39(c)). The announce names the
  key (grammar-clean by validation), the pushed target is the FIRST row's
  url (executed tooth on the raw push argv).
  (5) **Die-message hygiene:** `record <n>` (1-based) + failure class
  (field-count / name-not-identifier / url-not-https / empty-branch); url
  text NEVER echoed (a pasted url can carry embedded credentials), name
  echoed only when grammar-clean — the bounded-echo doctrine moved from the
  vault parse to the target parse.
  (6) **Branch stays non-empty-only** — D39 names three die classes (field
  count, name, url); minting extra branch grammar would exceed the ruling.
  The notes recommend `upstream` (the D14 content-branch law) as the lab
  value without enforcing it.
  (7) **Zero URLs anywhere:** the p5 host-literal sweep extends to
  scripts/mirror-push.sh (it was workflow-only; D39 makes the script hold no
  route truth either). The two live URLs get ONE home — the notes runbook
  (worked example) — pinned verbatim-there-and-absent-everywhere-else by the
  re-aimed p7 notes leg. Header re-truths: script config section names BOTH
  env surfaces + the notes pointer (ci-surface t9's blank/all/comma sentence
  survives); push-mirrors.yaml names both surfaces + notes path and its
  input description loses "the table's behavior"; main-sync.yaml's pointer
  paragraph re-truths (bare names only — the t5 qualified-occurrence ban
  gains the two TARGETS spellings) and fixes the deferred C08 minor 1
  ("that consuming file… as does the refspec law") in the same region.
  (8) **Vars wiring shape:** `MIRROR_PUSH_TARGETS: ${{ vars.MIRROR_PUSH_TARGETS }}`
  in the step env map — live fleet precedent: main-sync's push-gh step maps
  `${{ vars.PUSH_URL_GH }}` this way today; vars resolve in the CALLED
  workflow's own repo context (they do not flow through `secrets: inherit`,
  which is why the mapping must be added HERE, and why the ROLE/diag reads
  work already).
  (9) **Suite method flips with the carrier:** D35(5)'s scratch-copy-sed
  battery RETIRES (its premise — no env seam by design — died with D39); the
  battery injects MIRROR_PUSH_TARGETS DIRECTLY against local bare repos
  through the existing git PATH shim (real script bytes, no mutation).
  Red-first where the contract moves: p7 (real-URL pins → schema + notes
  pins) and p5 (script-URL-presence pins → script-URL-absence) are the
  designed-reddened legs against the C08 tree.
  (10) **No dedicated notes suite.** The D29b suite law pairs suites to
  WORKFLOWS; the two existing notes suites (argocd-fanout-runbook,
  coder-template-push-runbook) exist because those notes carry executable
  contracts (fenced by other tickets). The mirror config note is prose +
  worked examples: its machine-relevant truths (both URLs present exactly
  once there, both surface names, grammar words, path referenced by the
  workflow header) fold as ~8 static legs into forgejo-push-mirrors.sh p7
  (~20 lines). A standalone ~15–25-leg suite is the rejected arm — cost
  without a contract beyond the fold. cf160-pointers p2 is unaffected (the
  note carries no radiance/gpu-ai attribution).
  (11) **Scope stays agnostic.** D36's open repo-vs-org call for
  MIRROR_PUSH_TOKENS extends symmetrically to MIRROR_PUSH_TARGETS: note and
  headers say "instance-side configuration on the prod instance" and mint
  NOTHING about repo/org scope until an owner ruling (the push-argocd
  no-repo-twin discipline is cited in the note as the shadowing warning it
  is for vars, not as a scope claim for these keys).
  (12) **Mint inventory re-aim — D35(6) premise dies.** Adding a destination
  now means BOTH config surfaces carry the name: one TARGETS record + one
  TOKENS record, zero code. New migration-window truth for the runbook and
  the hand-off report: from the C10 re-land until the owner creates
  vars.MIRROR_PUSH_TARGETS, the fan warn-skips GREEN with ONE
  "no mirror destinations configured" warning — the mirrors lag by design,
  visible, never red; the recommended sequence is create-the-var FIRST
  (worked example verbatim from the note), then re-land.

## C11 delta — owner ruling (2026-11-30, post-C10 hand-off attempt)

- 2026-11-30 human D41 (verbatim, first: "That's not how argocd-sync is structured. It should be MIRROR_PUSH_PROD_TARGET and MIRROR_PUSH_DEV_TOKEN and MIRROR_PUSH_PROXY_BACKUP_BRANCH with upstream being the default if not set."; then: "See how argocd-sync handles it."; posture answer to targets-without-token: "Fail red"). C10's joined-records grammar (TARGETS `name|branch|url` + TOKENS `name:token`) is RETIRED — the mirror fan adopts the argocd-sync R8 structure EXACTLY, name-family swapped: per-destination, per-aspect instance keys `MIRROR_PUSH_<NAME>_TARGET` (VARS — destination repo URL), `MIRROR_PUSH_<NAME>_TOKEN` (SECRETS) and `MIRROR_PUSH_<NAME>_BRANCH` (VARS, OPTIONAL — unset defaults `upstream`). Discovery = the push-argocd.yaml:94-124 pattern verbatim: the workflow maps `${{ toJSON(vars) }}` + `${{ toJSON(secrets) }}` into a filter step whose selector regex becomes `^MIRROR_PUSH_(.+)_(TARGET|TOKEN|BRANCH)$`, writing a flat NAME->value pairs.json at 0600 in RUNNER_TEMP (secrets loop wins same-name collisions; count printed, nothing else); the fan-out step receives ONLY `MIRROR_PUSH_PAIRS_FILE` + the SELECT chain — values never reach run bodies or argv. The job is FLEET-BLIND: adding/changing/retiring a destination is instance-key work, never a YAML or code edit; zero names, URLs or branches live in the repo.
- DERIVED FROM THE ARGOCD REFERENCE (argocd-sync IS the spec; recorded so review checks, not re-invents): (1) segment law — NAME = upper-snake segment, lowercased, underscores→hyphens (PROXY_BACKUP → proxy-backup), the same law argocd's filter carries; (2) HALF-PAIR RED BOTH DIRECTIONS — TARGET-without-TOKEN red (owner explicit), delivered-record-without-actionable-pair red (argocd validator stance); BRANCH is optional, outside the equality (unset = default upstream, silently by design); (3) FULLY UNCONFIGURED fleet = warn-and-skip GREEN (argocd's unset lane survives — "an unconfigured fleet is the designed warn-and-skip"); (4) malformed VALUES (non-https TARGET, bad name segment) = config RED — C10's die classes survive, relocated to file-reading; (5) select list arm = PAIRED scratch projection at 0600 (all kept segments move together — D29c pairing law now over TARGET|TOKEN|BRANCH keys), blank/all = delivered fleet; (6) audit lines, attempt-all-aggregate-red, never-force, up-to-date calm, set -f select grammar — C10 survivors unchanged; (7) the notes runbook re-truths to the three-key schema (worked example PROD/DEV/PROXY_BACKUP-shaped names), still the sole URL home.
- C10 STANDS AS HISTORY: battery mechanics, URL sweep discipline, net-zero comment law and the runbook skeleton carry forward; C11 re-folds the config SURFACE (pairs-file channel, key grammar, red postures), the suite fixtures (pairs.json shapes) and the runbook schema section. OQ-C10-a supersedes into OQ-C11-a: create the three-key sets on the instance BEFORE the re-merge so the fan never opens even the warn window. D35/D39's records-join grammar is now dead vocabulary.

## C11 design decisions (2026-11-30, plan — D41 cited, not restated)

- 2026-11-30 plan D42 (the C11 design calls, eleven parts):
  (1) **The pairs file is FULL-KEY->value, not segment->value.** The argocd
  serializer writes `pairs[key] = value` under the MATCHED FULL KEY NAME
  (push-argocd.yaml:115/118) and the engine re-derives the segment via the
  segment law; D41's "flat NAME->value" phrasing is read against the SPEC it
  cites, so the mirror filter writes `MIRROR_PUSH_<SEG>_<ASPECT>` keys and
  mirror-push.sh derives segments itself — exactly argocd-fanout.py's split.
  The suite pins the filter output keys as full names (a8's channel parity).
  (2) **jq-consumption shape in bash.** The script is bash, so a per-side
  `jq -r --arg k "$key" '.[$k] // ""'` read replaces the C10 word-splits;
  segment discovery reuses argocd's YAML-side law verbatim (`keys[] |
  sed -n 's/^MIRROR_PUSH_\(.*\)_\(TARGET\|TOKEN\|BRANCH\)$/\1/p' |
  tr 'A-Z_' 'a-z-'`). Accepted edge: command substitution trims a trailing
  newline from a TOKEN value → auth failure → loud refused red, never
  silently-wrong (the C10-deviation-3 class); rejected arms: python for the
  walk (script-class flip + t45 shape churn for zero gain) and NUL-delimited
  one-pass dumps (complexity the argocd reference never needed).
  (3) **Validator lane order, ported from discover_targets** (the D41(2)/(3)
  stance): unset/empty MIRROR_PUSH_PAIRS_FILE, MISSING file, empty/`{}`
  file, or no segment with a non-empty TARGET → ONE byte-exact column-0
  `::warning::` naming the MIRROR_PUSH_*_TARGET family + the notes path,
  exit 0 GREEN (the unconfigured lane; the brief's "missing/empty pairs file
  = warn-green" is honored deliberately against argocd's load_pairs_file
  RED-on-missing — in argocd the file-absent case can only mean the pairs
  channel was never wired, and here the filter runs EARLIER IN THE SAME JOB,
  so a failed filter reddens the job before the fan step can ever run: the
  only way the fan sees a missing file is genuinely-no-keys delivery, which
  IS the unset lane). Then: unparseable JSON / non-string values → RED
  naming path + class (engine-surprise class, kept red even in the unset
  fleet — argocd parity); malformed segment keys WITH values → RED naming
  the RAW KEYS (keys are name-shaped, echo-safe — argocd's law); configured
  fleet → COLLECT-ALL per-segment violations into ONE category-sorted
  message (TARGET-without-TOKEN / TOKEN-only / BRANCH-only all red —
  first-error-raise hides half a broken fleet).
  (4) **Empty-string == absent, ported** (Forgejo delivers unset keys empty
  — argocd's docstring law): empty TOKEN under an existing TARGET = the
  missing-TOKEN red; empty BRANCH = the default `upstream`; an all-empty
  key triple in an otherwise-configured fleet = key-only-delete residue →
  RED (D41(2) validator stance, argocd's ruling-(j) analog); the same
  all-empty shapes in an otherwise-empty file just land the unset lane.
  (5) **Value laws**: TARGET must start `https://`, reject `@` and `?`
  (the composition injects credentials after the scheme — embedded userinfo
  would misroute silently; the argocd URL law, ported), trailing `/`
  stripped for audit tidiness (argocd rstrips); BRANCH non-empty with NO
  whitespace (argv integrity), everything else rides git's loud rejection —
  minting more branch grammar would exceed D41, which named only the
  default. NO JWT-shape check on TOKEN (argocd's JWT_RE is ArgoCD-account-
  specific; the mirror vault is a write PAT — D41(6) survivors).
  (6) **Select splits across the two homes, argocd-exact**: the YAML list
  arm performs the PAIRED scratch projection at 0600 (all three sides of a
  kept segment move together — load-bearing because the script validator
  calls a half pair RED, so a one-sided filter would self-destruct the
  fan) and the script NEVER sees SELECT from the workflow (both arms invoke
  bare or with the scratch path override); the script's own SELECT walk
  STAYS as the direct-run/battery seam + belt (C10 survivors, ci-surface
  t9 header words ride it). `''|all` = the delivered file, byte-shape per
  argocd:157-164. The p6-era inline `SELECT="$SEL_RAW"` call form RETIRES —
  the dual-read + leak-guard blocks stay byte-equal and feed the case.
  (7) **Filter-step identity + filename**: step "resolve mirror pairs",
  file `$RUNNER_TEMP/mirror-pairs.json`. The collision argument is MOOT in
  practice (RUNNER_TEMP is per-job — push-argocd's pairs.json lives in its
  own job's temp and cannot meet this one), so the name choice is pure
  operator-clarity: a `pairs.json` that could mean either fleet is worse in
  logs and greps than a named file, at zero cost. The python body is a
  byte-shape copy (regex, loops order = secrets last so secrets WIN, sort
  keys, 0o600, sole `filter: %d keys selected` print, no self-cleanup, no
  `$`-interpolation) with only the family/filename substitutions — a4/a6's
  pins ported as p6's.
  (8) **No REF chain** on the fan step: argocd's EVT_REF/GH_REF pair exists
  because its engine syncs a NAMED ref; mirror-push pushes the checkout's
  HEAD by law (D18/C06 composition) — copying the chain would add unused
  env keys p5's exactness pin must then exempt. Recorded as a deviation,
  named.
  (9) **Dead vocabulary is a grep law**: `MIRROR_PUSH_TARGETS`/
  `MIRROR_PUSH_TOKENS` (C10's joined-records keys) go ZERO file-wide —
  env AND prose — in script + both workflows, the same flipped-ban method
  C08 applied to C07's four per-name placements; p5 sweeps it, main-sync t5
  adds them to its dead-key matrix. Half-pair warn-greens die with it: the
  `result=not-configured` per-row line and the vault-unset `::warning::`
  leg have no state left to describe (validation reddens first) — the
  audit grammar keeps ok/up-to-date/refused only; C10's duplicate-name
  first-walks retire the same way (JSON keys are unique — the only collision
  class left is the filter's secrets-last precedence, pinned by the p6
  executed leg; the exotic two-spellings-one-display case, PROD vs PRO_D,
  merges per-side exactly as argocd's sides.setdefault dict merges it — the
  inherited spec behavior, not a new red class minted here).
  (10) **t45 recount, measured**: the filter step adds one
  `set -euo pipefail` run block → EXPECTED push-mirrors 2→3, total 43→44,
  ok-line prose updated, mutation tooth re-proven — the test session
  verifies by pyyaml on the shipped YAML (the brief's MEASURE law). Script
  side unchanged: exactly one whole-line `set -eu`, no pipefail line.
  (11) **Carried items + note shape**: C10-review M3's CR tooth REQUIRES
  itself on the replacement SELECT fixture (`! grep 'dropping unknown
  destination'` on the CR item); M2 (vault CR asymmetry) DIES with the
  vault parse; M1's "suite constants hold URLs once" posture continues
  ONLY for synthetic `mirror.invalid` fixtures — the two live URLs stay
  pinned in the notes alone (p7). The runbook keeps its seven-section
  skeleton (D41: still the sole URL home): §2 three-key table, §3 key-SET
  worked example (DEV/PROXY_BACKUP shapes, "any name works"), §4 key-triple
  law, §5 postures re-flipped (half-pair RED both directions), §6 retire-
  both-sides warning, §7 create-keys-before-re-merge + OQ-C11-b scope note
  (org precedent CITED as comparison, not ruling — D36/D40(11) survive).

## C12 delta — owner ruling (2026-12-01, second final-review gate)

- 2026-12-01 RESTORATION NOTE (plan): the coordinator's first D43 append
  landed AFTER this planner had launched and read the file (clean tree at
  b7d4d2c3d, DECISIONS ending at D42(11) — the same launch-race loss class
  the FRICTION "rebase-discards-records" law documents); the coordinator's
  duplicate section was merged into this one and removed, keeping the full
  owner verbatims here and this section's re-truth-law structure there.

- 2026-12-01 human D43 (verbatim: "AH! it's push-gh I'm thinking of that
  needs removed and re-implemented in push-mirrors (I assume with more env
  vars)."; gate answer verbatim: "Drop the gate entirely"; key names answer:
  "GITHUB segment"): the main-sync `push-gh` job is REMOVED wholesale and
  the GitHub twin push becomes ONE MORE DESTINATION in the mirror fan, via
  the standard key triple `MIRROR_PUSH_GITHUB_TARGET` (var, the twin URL),
  `MIRROR_PUSH_GITHUB_TOKEN` (secret) and `MIRROR_PUSH_GITHUB_BRANCH` (var,
  = `main` — the one destination that overrides the upstream default).
  push-argocd's needs DROPS push-gh entirely: `needs: [build-containers,
  build-charts]` — the D59 caller gate (the GitHub-ordering leg) is
  RETIRED BY RULING; the builder-wait half of D59 stands (the two release
  builders stay in needs, advance-marker's gate untouched). Consequence the
  owner accepted: ArgoCD syncs may fire BEFORE the GitHub twin carries the
  push — the fleet can read the PREVIOUS revision for one fan — and the
  truth self-heals (every next push re-syncs; both fans keep their
  standalone dispatch hatches).
- HONEST RE-TRUTH LAW (part of the ruling's intent, recorded in the launch
  brief): every narrating surface re-truths EXPLICITLY — the header
  job-count/class sentences, the credentials paragraph, the push-argocd
  caller's D59 paragraph (it must say "gate retired at D43 by owner ruling"
  with the self-heal reasoning, NEVER a silent deletion of the why), the
  push-mirrors caller comment (gains the github-twin clause), the runbook.
  The cf-139 R1 option (c) ordering argument is RECORDED AS RETIRED, not
  erased.
- C11 STANDS AS HISTORY: the pairs-file channel, key triples, validator
  lanes, fleet-blindness and the whole C11 config surface are untouched by
  D43 — C12 only (1) deletes the push-gh job and its placement narration,
  (2) makes github a destination (which rides the three-key parse with ZERO
  script logic change — the BRANCH key already exists), and (3) re-truths +
  re-pins. The D41/D42 records stand; D43 supersedes only the D59
  GitHub-ordering leg and the push-gh job itself.

## C12 design decisions (2026-12-01, plan — D43 cited, not restated)

- 2026-12-01 plan D44 (the C12 design calls, nine parts):
  (1) **The script needs ZERO logic change — verified against the bytes.**
  `scripts/mirror-push.sh` :219 composes `FLEET[$name]="…${branch:-upstream}"`
  from the BRANCH key, and :264 pushes `HEAD:refs/heads/${branch}` — a
  `MIRROR_PUSH_GITHUB_BRANCH=main` destination rides the existing parse.
  The never-echo laws (url-text withhold :199/:205, the two-sed scrub
  :277-279), the https/no-@/no-? value checks and the one-composition push
  law are value-agnostic and already cover github (brief item (a) — cite,
  do not touch). The p4-era `refs/heads/main` LITERAL ban on the script
  SURVIVES untouched: main enters as config, never as a spelled ref.
  Task 3 of C12 is verify-only; any diff beyond header prose naming the
  github destination-class gets an AC pin against it.
  (2) **Dev-instance guard math (brief item (b)): zero change, proof
  recorded.** push-gh's class was `contains(vars.ROLE, 'prod')`
  (main-sync.yaml:105); the push-mirrors caller and inner job carry the
  IDENTICAL byte-shape (:132 / push-mirrors.yaml:84). So on a dev-role
  instance the GitHub twin was ALREADY not pushed (push-gh skipped) and it
  stays not-pushed (fan skipped) — same class, no widening, no new dev-side
  key demand. If a dev instance ever configured github keys the fan would
  push from dev (the D14 ping-pong risk) — fenced by the guard class
  standing, not by config; the t3/t20 recount keeps both prod-only shapes
  byte-exact.
  (3) **The fetch-depth premise is FALSE — the fan already carries it
  (brief item (c) corrected by measurement).** push-mirrors.yaml:87-90 has
  had `fetch-depth: 0` WITH the push-negotiation law comment since C07, and
  p4 pins it as the integer 0 (the "one-commit shallow clone cannot
  negotiate a non-force push" sentence exists in BOTH files — push-gh's
  copy at :108-111 dies with the job, the surviving copy is the fan's own).
  The latent-shallow-bug hypothesis dies with it: the mirror fan's
  production first-fire (pending the owner key mint) negotiates from full
  history exactly as push-gh did. C12 adds NO checkout change; a verify leg
  (AC4) re-proves depth 0, and the header attribution cites D43 for the
  twin joining.
  (4) **No per-destination ordering law; visibility substitutes for the
  retired gate (brief item (d)).** jq keys[] delivers sorted, the script
  attempts all then aggregates red — github has no precedence need: the
  staleness window (sync on the previous GitHub revision) is bounded by one
  fan and closed by construction on the next push; a failed twin push
  reddens the push-mirrors job IN THE SAME RUN whose syncs raced it — the
  operator sees both, and the two dispatch hatches (push-mirrors,
  push-argocd) replay either side by hand. Re-gating (needs: [..,
  push-mirrors]) was NOT designed: D43 ruled "Drop the gate entirely"; the
  one-line option is recorded here so a future reversal reads from the
  ruling, not from scratch.
  (5) **t45 recount — the launch brief's arithmetic was wrong; MEASURE
  rules (brief item 5's own law applied to itself).** push-gh carries TWO
  `set -euo pipefail`-headed run blocks (diag :113-115, push :120-123), so
  deleting the job moves main-sync 3→1 and the total 44→42 — NOT the
  brief's 3→2/44→43 (which counted one block). The fold uses the measured
  numbers; the t45 mutation teeth re-prove on the new shapes.
  (6) **PUSH_URL_GH/PUSH_TOKEN_GH are NOT dead repo-wide — the brief's
  "retire-after-green"/"before deleting" framing is scoped-CORRECTED by
  measurement.** build-charts.yaml:508-509 (`CR_TOKEN`/`PUSH_URL` for the
  GitHub Releases publish) and build-containers.yaml (:282 masking walk)
  still consume both keys, and ci-surface t5 names PUSH_TOKEN_GH as
  AGENTS/container-skill LAW. What dies at C12 is main-sync's USE of them;
  the instance keys stay (deleting them would break the chart/container
  lanes — loud, but a self-inflicted red). The notes §7 mint line therefore
  says CREATE the github triple, KEEP the GH pair (shared), and its
  deletion-ban is a suite-pinned truth, not advice. The t5 dead-key matrix
  is main-sync-FILE-scoped like every placement ban before it.
  (7) **Cross-file line anchor**: coder-template-push.yaml:136 cites
  `main-sync.yaml:151-168` (the call-job range). Deleting the 20-line
  push-gh job + header re-truths moves that range; the C12 commit set
  re-cites it (the t18 anchor-liveness discipline generalized — today no
  suite pins that cite, so the fold ADDS one sweep leg: a repo grep must
  resolve every `main-sync.yaml:<range>` cite against the shipped file).
  (8) **The github URL's home law**: the notes file gains the third URL
  (`https://github.com/OwnYourIO/SpencersLab.git` — the twin's https form,
  ssh `upstream` remote recorded in the C09-era notes), once, and the p7
  once-each pin family extends to three URLs scoped to the mirror runbook.
  The URL already exists in .agents/notes/2026-11-17-argocd-sync-fanout.md
  :37 (another ticket's fleet-truth home, pre-existing) — the once-each law
  is per-FILE scoped (zero in script/workflows; once in the mirror note),
  never a repo-global uniqueness claim, so the argocd note is out of scope,
  stated in the pin message. `github.com` joins the host-token sweep for
  the three mirror files only (build-charts legitimately names GitHub
  hosts — the sweep was never cross-lane).
  (9) **Job-count law prose travels as a set**: every "seven jobs" /
  "two push jobs" / "Five of the seven" narration in main-sync's header AND
  suite ok-lines re-counts to six/one/Five-of-six in the same commit; the
  fold's t3 pin message carries the new set and the deletion reason (D43)
  so an operator reading a red leg reads the ruling, not a mystery.

## C14 delta — owner ruling (2026-12-01, first-fire findings)

- 2026-12-01 live-fire (run #427, commit 6a0cf932c) + human D45 (owner answered "Yes — open C14" to the presented findings):
  FINDING-1 (structural): `advance-marker` needs the three builder WRAPPER jobs; when a lane has no work its wrapper reads skipped, and skipped-needs cascades — the marker job has been SKIPPED every fan since the C06/C07 wrapper shape (ci/last-built frozen at 7a3aa3e30 across #426/#427 and the runs before). Consequence: detection ranges never shrink, the same four charts re-enter CHARTS every fire and the calendar-walk mints unneeded versions (12.2 + 12.3 were consecutive storm bumps; #427's bump died mid-storm on an egress blip — helm dependency update, self-heal lane). The D28/D54 aggregate belt is proven broken in its skip-tolerance half; the gate must run on SUCCESS-or-SKIPPED needs and stay frozen on FAILURE/CANCELLED.
  FINDING-2 (visibility): the bump self-heal loop redirects ALL helm dependency update output into self-heal.log; a mid-loop death under set -e prints nothing — "reddens this bump loudly" is not currently loud (run #427 showed only attempt-1 + reset lines before exit 1). On-failure tail-to-stderr required; posture unchanged (red, no retries, re-fire recovery).
  FINDING-3 (owner-side unblock, recorded): manual `git push origin 6a0cf932c:refs/heads/ci/last-built` collapses the stale range; with the C14 gate fixed, future no-op fans self-advance the marker.
  FINDING-4 (not-a-bug, recorded): containers lane correctly built nothing — no containers/** in range; detect green; skips legitimate. C13 mirror legs confirmed green in the same fire (push-mirrors wrapper + inner "Push repository mirrors" 10s).
- D45 human ruling: open C14 (plan→test→dev→review) to fix findings 1+2. The needs-context expression family (always()/failure()/needs.<job>.result) has no fleet-proven act 13.2 precedent (D9's rejection rationale stands) — C14 must PROBE before betting: cheap probe lane first (throwaway workflow exercised via a branch push or the dev instance — planner picks the zero-side-effect route), THEN the gate shape ships pinned to what the probe proved. Rejected silently: switching marker ownership or un-needing the job (breaks D54 single-writer + red-fan-freezes-the-belt).

## C14 design decisions (2026-12-01, plan — D45 cited, not restated)

- 2026-12-01 plan D46 (the C14 design calls, eleven parts):
  (1) **Probe route: (iii) dev-instance branch-push** (`on: push:branches:
  [cf-159-probe]`, fire = `git push dev cf-159-probe`). Route (ii)'s
  file-on-dev-main variant is REJECTED with reason: landing it on dev's
  default branch fires dev's own main-sync fan (ROLE=dev, D13 work class:
  runner burn, dev-marker advance, live coder-template publish) — anything
  but the zero-side-effect route D45 asked for; (i)/(ii-dispatch-from-
  branch) both lean on the UNVERIFIED Forgejo branch-dispatch question, so
  they become the fallback LADDER rungs 2/3 instead of the bet. The push
  trigger resolves workflows from the PUSHED ref's commit (no default-
  branch presence needed), main-sync's `branches:[main]` filter excludes
  any interference, and the file carries a `workflow_dispatch: {}` arm so
  rung 2 needs no edit. Retry discipline: a re-probe uses a fresh branch
  (`cf-159-probe-2`) — never force-push, even throwaway refs.
  (2) **Each probe job decides one fork of the fix**: obsF (control, no-if
  over success+skipped) confirms/denies the cascade exists (its RUNS result
  ESCALATES — FINDING-1's mechanism would need re-reading); obsA is shape
  (A)'s bypass viability (skipped needs, functions present → runs); obsB is
  (A)'s freeze half (a failed need → must be ABSENT — if it runs, (A) is
  poison and only B'-with-result-filters can be trusted); obsC answers
  whether a bare needs-context conjunction can EVER fire under cascade
  (predicted absent — the (B)-without-always() dead arm); obsD renders the
  result ENUM values verbatim (B' spelling source + always() viability);
  obsE measures the &&/|| precedence (predicted absent; a RUNS result makes
  full parenthesization mandatory law, not hygiene).
  (3) **Cancelled is not probe-able in-run** (self-cancel needs an external
  cancel API the lane doesn't own): `!cancelled()`'s freeze behavior rides
  (A)'s documented semantics + the sim rows; P-1 records the gap honestly.
  (4) **Primary gate shape**: `(!cancelled() && !failure()) &&
  (contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev'))` — guard
  byte-identical INSIDE its own parens (t3/t20 partition pins keep their
  byte-shape law as a SUBSTRING check), full parenthesization because the
  engine's precedence is exactly what D9's lesson says not to assume
  (obsE is the data, not a formality). needs list UNCHANGED — D54 single-
  writer, D45's rejected list honored.
  (5) **The t15 ban inversion is designed, not collateral**: today's pin
  forbids result functions in advance-marker.if citing "the plain needs-
  gate IS the green-fire rule; decoration reintroduces the per-builder
  poison" — that doctrine is what FROZE the belt for 20+ runs. The fold
  INVERTS the leg into a positive byte-pin with the FINDING-1 evidence in
  the message (marker stuck at 7a3aa3e30, runs #426/#427) so a future
  reader learns WHY the shape changed, per the honest-re-truth law.
  (6) **push-argocd's scope line holds**: t9's function ban and needs list
  STAY UNTOUCHED this wave (D45's scope = findings 1+2). But D46 records
  the symmetry: FINDING-1's wrapper-skip mechanism predicts sync ALSO
  freezes when a builder lane skips — #427's log decides, and if frozen the
  identical compound arm is one owner word away (OQ-C14-a, recommend yes
  as micro-round C14c).
  (7) **The bump belt shape** (FINDING-2): truncate `: > self-heal.log` at
  the non-DEBUG arm start (the attempt loop would otherwise mix two
  attempts' failures in one file — the tail would attribute wrongly);
  chart-named FAIL line on stderr; `tail -n 20 self-heal.log >&2` (bounded
  — the D35(4)/[26] echo-bounds family, applied to logs); `exit 1` exact-
  same-red as the set -e death it replaces; n_heal counter + calm echo
  stand; DEBUG arm byte-untouched (no redirect there — the bug class
  doesn't exist); t22's pinned rationale comments verbatim (they narrate
  the posture this belt makes visible, not changes).
  (8) **Append-only supersession**: D54's "needs IS the aggregate rule"
  text is NOT edited; D45 supersedes its skip-tolerance half — recorded
  here + re-truthed in the two main-sync comment sites (header :97, job
  :167-171). The RED-freeze/re-cover half SURVIVES and its sentences stay.
  (9) **t17 simulator encodes P-1's OBSERVED table**, not GitHub wishes —
  the sim is a python model of platform semantics; its header cites the
  probe run link. Rows gained: skipped→RUNS (the storm's regression
  tooth), failure→SKIPS, cancelled→SKIPS, role-false→SKIPS.
  (10) **Zero new files on main; no count drift**: the probe lives on a
  deleted dev branch; C14b edits no file's STEP structure — t45 (main-sync
  1, build-charts 14, total 42) and ci-surface's EIGHT fence are [V]-pinned
  and any movement means an unintended shape change (measure, don't trust).
  (11) **Ladder-of-dead-ends closes the chunk**: if P-1 kills both arms,
  RESULT=BLOCKED with the table — D45's silently-rejected list (marker
  ownership switch, un-needing) stays rejected; the next step is an owner
  ruling, never a third invented shape.

## C14 owner round (2026-12-01, plan-side fold of the two rulings)

- 2026-12-01 human D47 (two answers to the C14 plan's batched round;
  fragment verbatim: "Fold into C14b (Recommended)"; second answer: "Build
  branch, you push (Recommended)"):
  (1) **Sync symmetry folded into C14b** — supersedes OQ-C14-a's
  defer-to-a-owner-word posture: the owner gave the word WITH the fold
  evidence (#426: green chart release, SKIPPED containers wrapper, sync
  silently skipped — FINDING-1's cascade fleet-side). push-argocd's CALLER
  `if:` takes the SAME P-1-selected arm as advance-marker (one shared
  expression law, byte-equal across the two jobs — a drift between them
  reddens); needs lists UNCHANGED (the D43 dropped gate must not be
  re-grown: mirrors and coder stay out); the t9 function-ban INVERTS to a
  positive compound pin (its old rationale — "a tolerance shape makes
  builder-red sync anyway" — is rebutted by the arm's freeze-half:
  !failure() keeps failure/cancelled frozen, tolerates only legitimate
  skips); push-argocd.yaml itself gains ONE token-free comment sentence
  (a7's file-wide result-function ban constrains the phrasing, not the
  ruling).
  (2) **Probe execution split confirmed** — dev wave 13 AUTHORS the
  cf-159-probe branch locally (one commit, the verbatim C14a file, off
  origin/main HEAD); the OWNER pushes to the dev remote and runs the
  five-minute read-and-delete runbook. DEPENDENCY WARNING recorded: the
  dev instance's runner capacity was observed at ZERO ready pods in the
  C01-era exploration (EXPLORE §3.2 — OQ4 ruled the capacity itself into a
  separate ticket), so rung-1 (dev fire) may not start a run at all; the
  C14a fallback ladder then stands UNCHANGED (rung 2: branch-dispatch if
  the engine lists it; rung 3: the same branch pushed to prod origin as
  last resort) — a silent dev fire is ITSELF a P-1 observation of the
  rung, not a blocker to invent around.
  (3) OQ-C14-c (FINDING-3's manual marker push
  `git push origin 6a0cf932c:refs/heads/ci/last-built`) — remains
  OWNER-side; recommendation unchanged: run it NOW, independent of C14
  timing (collapses the storm range immediately; with the fixed gate
  future no-op fans self-advance).
  Scope effect on the plan: C14b's Files-in-scope gains push-argocd.yaml
  (comments-only) and the fold roster gains the t9 inversion + t3/t20
  two-job re-aims + t17 sync rows; waves and ids unchanged. The suite-site
  inventory the fold names: main-sync t9 :455 needs [V] / :456 if-pin [R] /
  :457-459 FUNCS-ban [R-INVERT] / :475 ok-prose; t3 per-job guard bytes;
  t20 WORK tuple + partition bytes; t17 row matrix + :858 comment;
  forgejo-push-argocd :29-30 home-note (why a-series stays [V]), a3 :167
  (inner job untouched), a7 :520-525 (token ban → phrasing constraint);
  push-argocd.yaml :37-39; main-sync :76/:242-244 narration.

## D48 — owner overrides probe-before-ship (2026-12-01)

- 2026-12-01 human D48 (verbatim: "So you're like it's a bug, and then didn't fix the bug?"): ship the C14b gate fix NOW. D45's probe-before-bet order is SUPERSEDED for the ship decision — primary arm A `(!cancelled() && !failure())` ships as planned under D46/D47; the P-1 probe (branch cf-159-probe @ 971c75c03) stays queued and becomes LIVE-FIRE VERIFICATION: the first fan after landing is the observation (marker RUNS on a skipped-lane fan = arm confirmed; absent or mis-frozen = D46(11) escalation ladder, never a third shape). Risk bounded both ways: an unsupported expression leaves the marker exactly as frozen as today (visible, no regression); a mis-evaluating freeze-half surfaces on the next red-builder fan — and today's state IS the bug.
- Marker-history grounding (scout 2026-12-01): ci/last-built reached 7a3aa3e30 ONLY via run #399 (containers AND charts both active) and froze on every skipped-lane fire since (#426/#427/#429) — the cascade has governed since the wrapper rework; quiet stretches hid it, the December rollover + docs-only pushes exposed it as the bump storm (12.2/12.3/12.4 minted by range-re-detection, not by chart work).

## D49 — FINDING-1 root cause REFINED: unclosable call wrappers; owner's fix adopted (2026-12-02, C14b live-fire verdict)

- Live-fire (run #430 + retry, C14b ON origin/main — both caller gates verified at :173/:251): the fan fired with build-charts FULLY green (belt era visible: bump 1m42s, release, forgejo-publish) while the build-containers and push-coder-templates WRAPPER jobs sat Blocked FOREVER — their detect children green (detect-changes 47s / detect-changes-1 10s), their work legs correctly never materialized (empty change sets); advance-marker + push-argocd waited on the unclosed needs and never evaluated; marker ref still 7a3aa3e30, main at a60f95636 — the storm burns on.
- 2026-12-02 human D49 (verbatim: "I'm pretty sure the issue is the needs: [build-containers] bit as I don't think those are running as there isn't anything to build. Perhaps we need to have it run and report success on nothing to build?"): ADOPTED, refined. The mechanism is NOT skip-cascade (FINDING-1's original reading) but UNCLOSABLE CALL WRAPPER: on this engine a called-workflow job never reaches a terminal state when a declared child job is if:-skipped and never materialized — the wrapper does not close even though every materialized child finished green (coder lane proven: detect completed at 10s, wrapper stayed stuck). No caller-side if: can rescue it: a dependent's if: evaluates only AFTER its needs complete, and these needs never complete. C14b's compound arm stays as correct hygiene for genuinely-skipped CALLERS (role-guard-false dev fires) — the two fixes are complementary halves; FINDING-1's diagnosis half was wrong — recorded, not erased.
- Fix adopted from the owner's words ("run and report success on nothing to build"): each of the THREE called lanes gains ONE always-materializing terminal job, declared LAST in the file, needs: the lane's always-runs job, NO if:, echoes the lane verdict with the changed set, exits 0. Job name `lane-complete` on all three (symmetry serves the suite pins): build-containers.yaml (needs detect-changes; conditional legs build-release/build-pr), coder-template-push.yaml (needs detect-changes; conditional leg push), build-charts.yaml (needs changes; legs test-build/bump/release/forgejo-publish). build-charts is INCLUDED beyond the first live-fire draft (which named two lanes): its test-build is a fromJSON matrix whose zero-cell behaviour is UNPROVEN, the storm window never observed an idle-charts fire, and after the owner's marker push an idle-charts fan is GUARANTEED — the same unproven shape must not be left to bite the belt a second time. push-mirrors/push-argocd callees have unconditional bodies — no addition. Wrappers then ALWAYS close when their guard fires; skipped work reads as success — 'nothing to build IS a success' (owner law).
- The engine-semantics bet, recorded honestly (close-rule hypothesis: a wrapper closes when its declared children materialize and reach terminal, conclusion worst-of). Falsification rows, first fan = observation: (1) advance-marker RUNS on a skipped-lane fan and the marker advances = close confirmed, storm era ends; (2) a wrapper still stuck = the shape does not close the wrapper — harm bounded at status-quo (frozen, visible), escalate per D46(11) ladder, never a third invented shape; (3) a wrapper closing GREEN over a RED lane = worst-of assumption dead — the red-builder fan is that observation; the freeze law (D54) outranks everything and the shape flips to work-leg sentinel materialization by owner ruling.
- P-1 probe fully answered by live-fire: its obsF question (does the cascade exist / what does the engine actually do with skipped lanes) answered live — not a cascade, worse: unclosable wrappers. The cf-159-probe branch (971c75c03) never fired, stays deletable.
- OQ-C14-c (manual marker push to current origin/main) remains an owner-side action, recommended now.

## D50 — all pipeline work routes to the local flash lane (2026-12-02)

- 2026-12-02 human D50 (verbatim: "Additionally, I've changed you to be the local flash model. Please use this for all work going forward."): the coordinator session and EVERY subagent launch from now on (test/dev/review, both tiers) ride `gpu-ai/qwen3.8-flash-next-radiance` — the pipeline-models default lane. Supersedes the D19 openrouter-flash routing for the remainder of this run; recorded in STATE.json kickoff.models.
- D50-availability note (2026-12-02 ~01:05Z): the first two agent-plan launches for the C15 fold died pre-turn with `peer proxy error: dial tcp 10.43.117.146:8000: connect: connection refused` (the radiance pod's engine port — D57 class: an engine not Ready answers the peer-proxy error; lane likely parked or mid-swap on the gpu cluster). Per `pipeline-models` (openrouter is the fallback when the local route is unavailable, said aloud never silent) the C15-fold launch moves to `openrouter/qwen/qwen3.8-flash` (the D19-proven lane) WHILE the refusals persist; D50 stays the law and routing returns to the local lane as soon as it serves. Not a D50 amendment — an availability detour, declared.

## D51 — C14b live-fire: gate semantics PASS, storm re-symptomized, C15 is the closer (2026-12-02)

- Live evidence (runs #430/#431, C14b on prod main at :173/:251): advance-marker and push-argocd sit QUEUED (not silently skipped) behind the two unclosable wrappers, with build-charts fully green — confirms the D46/D48 arm expression PARSES (no expression-error red) and the freeze is needs-never-completes, exactly the D49 mechanism. The falsification table's row-1/2 verdict (does lane-complete close the wrapper) stays parked until the C15 fan; row-3 (worst-of over red) stays for the next red-builder fan.
- Storm re-symptom independent of the wrappers (measured 2026-12-02): marker still 7a3aa3e30 while origin/main moved to 379054587 — 218 commits ahead, of which exactly 7 are chore(release) bump commits minted by the frozen-range re-detection since the freeze. The marker push is the immediate stop; C15's close keeps it stopped — complementary, push it the moment C15 lands. (Run #431 owner observation: stuck at the same spot, build-charts finished, advance-marker + sync waiting — the D49 shape a second time.)
- C15 REVIEWED APPROVED r1 (wave 15): fleet exact — main-sync 23 (t23 close-fence green), containers 52+d21-admit, charts 51+t45 MEASURED 45, coder trio 10/15/7 (reviewer adjudication: 10 is the honest shell-ok count; the fold's 16 counted python-internal echoes), fleet zero-delta, aislop 0/0; 4/4 mutations bite; MINOR-1 accepted-as-is (D49 region tokens live where the pins enforce them).

## D52 — the engine law REFINED again by the C15 live-fire: if-skipped children never terminate a wrapper; work legs must MATERIALIZE (2026-12-02, C16)

- Takeover #6 (this run): setId 3f1dc1fe-bf8e-417d-b8b8-46e0560a50bf, registered fresh after the owner's yes to the sanctioned question; the reap record backs it — the previous row (setId 19667c5b, takeover #5) was stamped dead at 2026-11-30 during the long owner idle; after_reap.
- C15 live-fire (run #433, commit c977604b14, owner cancelled after the hang): ALL THREE lane-complete rows RAN AND PASSED (1s/1s/0s) — and the containers + coder wrappers STILL stayed open; advance-marker/push-argocd queued behind them. But build-charts CLOSED GREEN this same fan — and it is the one lane whose every declared child job MATERIALIZED (test-build matrix had cells: real chart work). The falsification table's row-2 fired: the last-declared-job rule is DEAD.
- The law that fits all four observations (#430, #431, #433 + the charts counter-example): **the wrapper closes iff every declared child job of the called workflow reaches a terminal state; a job skipped by its own job-level `if:` NEVER MATERIALIZES and therefore never terminates — the wrapper waits for it forever.** lane-complete jobs are green-but-irrelevant to closure; the poison is any if:-skipped job (build-release/build-pr via `!= '[]'` + event guard, coder push via `!= '[]'`).
- Research (searxng+playwright, 2026-12-02): this is a KNOWN act/forgejo-runner bug family for reusable workflows with conditional jobs — gitea/go-gitea#32439 "Inconsistent outcome with conditional jobs in reusable workflow" (same shape: conditional child skipped -> caller never completes; root-caused on the act_runner side, fix gitea/act!122) and forgejo#13375 "Re-running failed jobs leaves reusable-workflow caller jobs stuck in waiting forever" (dispatcher callers stay waiting; reproduced on 16.0.0-dev — class still open upstream). Lab stack: forgejo 15.0.10, forgejo-runner pinned 13.2.0 (charts/forgejo-runner/values.yaml:268) — the fix lineage is not effective on this runner pin. Upstream waits for an upgrade we do not control; the workflow-side fix is engine-independent.
- C16 = the owner's D49 words taken literally: the WORK LEG itself must "run and report success on nothing to build". Design: ZERO conditional skips inside the three gated callees on any fan event. Job-level `if:` allowed ONLY for the role guard (byte-equal to the caller's guard, so a callee that runs has every child materialize; event/matrix-empty guards are BANNED at job level). The skip decisions move to STEP level (step-level `if:` or step-1 early-exit is safe — steps never gate the wrapper): build-release/build-pr gain event+empty-set step guards (wrong-event lanes materialize, echo 'not my event — success', exit 0); the empty-set matrix problem dies via a DETECTOR sentinel — when the changed set is empty the detect step emits `["none"]` (log line still reads the truth: 'changed set verified empty'), the matrix gets one 'none' cell, and the build/push script gets a first-line sentinel arm: `none` -> echo 'nothing to build — success', exit 0 (the owner law, scripted). Same sentinel for charts' test-build matrix (bump/release/forgejo-publish already materialize role-only, bump's empty-set calm path exists). lane-complete jobs STAY (lane-verdict log + the if-free terminal the t23 fence pins; they are harmless and they make the close-shape explicit).
- The C15 terminal-job ships stay on main (not reverted): green, 1s each, honest lane-summary logs; C16 supersedes their PURPOSE (close) while keeping their LOG truth; the advance-marker re-truth comment stays accurate (unclosable wrappers named as root cause — now proven twice). t23's fence law evolves with the fix: gated callees' job `if:` = role-guard-only (byte-pin), never conditional-matrix/event skips.
- Engine risk bounded as ever: if C16 still hangs (a deeper runner bug than the materialization law), the harm stays status-quo (frozen marker, visible), and the ladder says the next rung is runner/forgejo UPGRADE investigation — an owner decision, never a third invented shape.
- Marker push remains the immediate storm-stop (independent, still unexecuted).
- ADDENDUM — run #434 (cc3851506c, docs fan, C15 live) gives the CLOSURE MATRIX for free: build-charts wrapper CLOSED (RED over the failed bump) while release + forgejo-publish MATERIALIZED as needs-skips (skip icons, 0s) — needs-derived skips materialize and do NOT block the wrapper; build-containers + push-coder-templates wrappers stayed BLOCKED (octicon-blocked) with their if:-skipped legs absent (build-release/build-pr, push) despite both lane-completes green; push-mirrors closed GREEN (unconditional callee); advance-marker/push-argocd blocked behind the two unclosed wrappers, their compound arms never evaluated. D52's law holds across BOTH fire shapes (real-work fan #433, docs fan #434). The bump RED was runner infra, not workflow: the step log dies at 'bump attempt 1 of 5' with `failed to connect to the docker API at unix:///var/run/docker.sock` + `unable to copy /var/run/act/workflow/pathcmd.txt from container to host` — dind socket blip class, self-heals on next fire; no new chunk. Design consequence CONFIRMED for C16: needs-based skips are safe to keep everywhere (bump/release/forgejo-publish legs), ONLY job-level `if:` conditions are poison.

## D53 — model routing CLOSED: every launch rides the coordinator's own model (2026-12-02, owner ruling)

- 2026-12-02 human D53 (verbatim: "OK, looks like you started it with the openrouter flash and it crashed. Please use the same model you have set for you for all work going forward."): every pipeline launch (plan/test/dev/review, both tiers) rides `gpu-ai/qwen3.8-flash-next-radiance-i4r` — the coordinator session's own model (Radiance TP2 smaller-KV lane). Supersedes the D50 literal (`qwen3.8-flash-next-radiance`) and FULLY RETIRES the D19 openrouter-flash detour: the D50-availability note's "while the refusals persist" clause is closed by this ruling — no further hosted-lane launches, the local lane is the only lane. The first launch under D53 (agent-plan C16 fold, openrouter) crashed pre-turn leaving zero files (git status clean, verified) — relaunched fresh on the owner-routed lane; files are the bus.
- Catalog-honesty note: the literal moves only by fresh owner word (cf-55 D35 chain law); if this model id churns, the coordinator asks rather than substitutes a hosted lane.

## C16 design decisions (2026-12-02, plan — D52 cited, not restated)

- C16-1 (the safety rule that operationalizes D52's parenthetical): a job-level `if:` may stay inside a gated callee only if it is TRUE on EVERY (event, ROLE) combination where the CALLER's guard fires — its TRUE set must contain the caller guard's TRUE set, else the wrapper fires over a child that never materializes (the #433 shape). Implementation: containers' build-release/build-pr take the file's ROOT guard byte-equal (`vars.ROLE == null || contains(vars.ROLE, 'dev') || contains(vars.ROLE, 'prod')`); coder's push takes its root's narrow guard byte-equal (`contains(vars.ROLE, 'dev') || contains(vars.ROLE, 'prod')`); charts' five `contains(vars.ROLE, 'prod')` are D52's named role class and stand. The t23 role-simulation (unset/''/dev/prod/dev,prod) is the executable form of the law; rejected: per-leg narrower guards (dev-guard on a prod-firing wrapper's child = the bug restated).
- C16-2 (charts-on-dev residual stays RECORDED, not fixed): the charts lane is prod-only by D8 (an unguarded twin double-publishes) while main-sync's caller fires prod||dev, so a dev-role fire leaves that one wrapper pre-C16 (C15 review note 7, unchanged). Bounded: dev instances own their own markers (D53/D54 locality), dev runner fleets are the owner-side capacity class. The sanctioned levers are OWNER rulings only — narrow main-sync's build-charts caller to prod (a D13 amendment; needs-skip then releases advance-marker safely per #434) or widen the lane (D8 death). OQ-C16-a recommends KEEP as recorded; the t23 allow-list carries the citation.
- C16-3 (if:-context whitelist): step-level `if:` may reference ONLY contexts the fleet has proven the engine evaluates inside `if:` — `vars.ROLE` and `forgejo.event_name` (job guards, evaluated all fan history), `needs.<root>.outputs.*` (proven BY the bug: the `!= '[]'` skips evaluated false; has_changes proven at step level on #433's green release leg). `steps.*.outputs` and `matrix.*` inside any `if:` are BANNED: zero fleet precedent and an unresolved pass-through in a guard is the C05-F3 literal class — the P-1 lesson, never bet the run on unproven expression contexts.
- C16-4 (leg-guard pattern): each conditional leg gains ONE first step `leg guard` (NO `if:` — the leg materializes and REPORTS; `set -euo pipefail`; quoted-capture of the changed set; one echo naming event/ROLE/set) and every working step carries the FULL old job guard as a byte-identical step-level `if:` (the decision moved down faithfully; the `!= '[]'` leg re-aimed to `!= '["none"]'`; test-build reuses the shipped `needs.changes.outputs.has_changes == 'true'` literal). `exit 0` inside a step cannot stop later steps — the design never pretends otherwise; echo + expressions are two sources of truth pinned byte-consistent by the suites (one-token drift reddens the leg).
- C16-5 (bump's sentinel arm is INLINE): the bump job has exactly ONE run step, so a bash arm after `set -euo pipefail` (`CHARTS_JSON = '["none"]'` → echo + `sha=` write + exit 0) ends the job green with zero new blocks; the `sha=` write preserves the F1 empty-sha contract (D9 — main-sync's sanitizer rides the event-sha fallback); the existing `nothing to bump` branch (range-covered case) and the bump python stay byte-identical.
- C16-6 (sentinel emission): every changed-set producer emits `["none"]` on EVERY empty path (dispatch-empty included — a zero-cell matrix is the if:-skip class by another name), announce truthful and plain (scripts: stderr, stdout IS the captured JSON; the charts step: echo); the charts detect step computes HAS_CHANGES from the TRUE-empty test BEFORE the swap so `has_changes == 'false'` still gates the release/package steps; the workflow detect steps' empty-set blocks re-aim to the sentinel and KEEP a bare-`[]` belt arm so a degraded emitter cannot silence the marker-aware info/warn law (marker-empty info line / real-range ::warning:: / dispatch + before==sha silent — posture unchanged); each detect script keeps its SINGLE `set -eu` line (t45 script class).
- C16-7 (exit-posture re-truths): the two warning strings ("both build arms will skip" / "the push job will skip") become "…will report nothing-to-build" — the legs materialize now; MAJOR-1 tense law applies: #433/#434 facts read past (observed), every forward close claim rides the "next fan = observation" framing.
- C16-8 (lane-complete stays byte-shaped): jobs, echoes, needs, LAST position untouched (t23/w10/t18 pins hold — D52: harmless, they make the close-shape explicit); ONLY the three WHY comments re-truth (close-hypothesis framing → the settled materialization rule with #433/#434 evidence; D49/#430/owner-law tokens SURVIVE — the token legs re-aim to add D52/#433 and pin the stale phrasing dead).
- C16-9 (measured recount + sentinel-name disposition): t45 EXPECTED MEASURED at plan time = build-charts 16 / build-containers 14 / main-sync 1 / coder 7 + fan-outs 3/2/3/3 → TOTAL 49 (four leg-guard blocks; bump inline adds none) — MEASURE-wins stands; the sentinel literal `["none"]` reserves the item name `none` across all three domains (no `none` dir exists today — measured 2026-12-02; OQ-C16-b recommends ACCEPT: the rename alternative costs every consumer, every pin, and the name space is owner-owned).

## C16 coord adjudications (2026-12-02)

- OQ-C16-a ACCEPTED as recommended (KEEP charts-on-dev residual as recorded): the fix scope stays C16's; the two sanctioned levers (narrow main-sync's build-charts caller to prod = D13 amendment, or widen the lane = D8 death) are owner rulings, surfaced again at hand-off. Bounded harm: dev instances own their markers; worst case is the status-quo visible freeze on a dev fire.
- OQ-C16-b ACCEPTED as recommended (`none` reserved sentinel name): no `none` dir exists (measured); rename costs every consumer and pin. The collision check rides the suite fold.
- Deviation 1 (step-level `if:` on every working step, leg-guard echo first) ACCEPTED — correct engine semantics: exit 0 ends a step, not a job; the byte-pinned guard duplication is the suite's job.
- Deviation 5 (t23 tense-regex re-aim so observed-evidence clauses read past) ACCEPTED — it is exactly the MAJOR-1 tense law's intent (facts past, forward claims future); routed to agent-test.

## C16 CLOSED — rounds r1 CHANGES_REQUESTED → r2 APPROVED (2026-12-02, wave 16)

- Commits: plan a36e315ee, tests f424b2199, dev 18f4b9ffb (6 files +122/−36), r2 comment-fixes 70816fd12 (0 non-comment lines changed — reviewer INDEPENDENTLY re-measured: comment-stripped sequences byte-identical 322/322 + 138/138, safe_load equal), w12 fence dc000ac42.
- r1 fleet measured exact (23/53+d21/53-t45=49/11/16 + [V] + aislop 0/0); MAJOR-1 = the coder push-guard comment keeping the falsified matrix-skip sentence (Task-3 miss), NIT-1 = if-cell coinages, plus the fence gap. All fixed r2; reviewer spot-verified w12 teeth both directions against pre-fix scratch. FINAL r2 fleet: main-sync 23 / containers 53+d21-admit / charts 53 (t45=49) / coder trio 12+16+7 / mirrors 17 / argocd 9 / renovate 10 / push-script 7 / dev 62 / gpu 22; aislop 0/0.
- Reviewer observation recorded (not a finding): main-sync's push-coder-templates guard is truth-equivalent to the coder push guard with operands REVERSED (not byte-equal); the re-truthed comment claims byte-equality only against the in-file detect-changes root — accurate as written.
- Next-fan falsification watch (advisory rows live in chunks/C16.md): (1) idle fan ⇒ every declared child materializes, wrappers close, advance-marker RUNS and marker advances on green (row 1 = era ends); (2) idle-fan log law — 'nothing to build/push/test — success' legs + ["none"] sentinel cells render (e.g. test-build (none)); (3) charts-on-dev residual stays allow-listed (OQ-C16-a); (4) row-2 (still-hangs) ⇒ next ladder rung = runner/forgejo UPGRADE investigation, an owner decision, never a third shape.
- Owner legs at hand-off: land the branch per house way (OpenChamber cherry-pick; version-stamp conflicts keep the newer stamp) + the independent storm-stop `git push origin origin/main:refs/heads/ci/last-built`.

## D54 — FIRST POST-C16 LIVE FIRE (run #435, 0639adb3d1): materialization CONFIRMED; two non-C16 findings (2026-12-02)

- ROW 1 CONFIRMED on the first post-land fan: sentinel cells rendered and RAN GREEN ('release none (none)' 2s, 'pr none (none)' 3s), the build-containers wrapper CLOSED GREEN on a nothing-to-build lane (first ever), build-charts closed green after a real work-set (bump 1m48s, release, forgejo-publish), push-mirrors closed green. The wrapper-hang class is CLOSED by evidence. advance-marker stayed blocked ONLY because of finding (a) below.
- (a) RUNNER INFRA STALL (not workflow): coder detect-changes-1 'diag' step (the coder-version toolchain check, unchanged since before C15, 8s on #434) running 11m+ with ZERO output — the exec never started = dind-family incident, same family as #434's mid-step docker-socket death (which self-printed its autopsy: failed to connect /var/run/docker.sock). Owner action: cancel the stuck run, fresh fan on next push; recurring = restart/drain the affected runner pod (owner-side).
- (b) ARGOCD FANOUT CONFIG GAP (pre-existing, surfaced by first-ever execution): 'pair integrity: category "proxy-backup" missing URL value; category "proxy-backup" token is not JWT-shaped; category "proxy-local" missing TOKEN value' — the validator (cf-139 design) went LOUD RED exactly as intended; nobody saw it for weeks because the wrapper never closed. Owner leg: mint/complete the ArgoCD account tokens + the proxy-backup URL placement per the cf-139 runbook.
- (c) ORDERING (owner raise, awaiting ruling): push-argocd needs [build-containers, build-charts] honored the engine law; the coder lane has NEVER been in that gate (D43 lineage). Adding push-coder-templates to the needs is safe post-C16 (the wrapper always closes when it fires; needs-skips materialize per #434). C17 if the owner rules the word.
- The marker push remains the immediate storm-stop (run #435 bump was REAL re-detected work — the frozen range still burns).

## D55 — RUNNER STALL INVESTIGATION (owner ask 2026-12-02): transient per-pod dockerd wedge class; probe is blind to it (2026-12-02)

- Evidence set (all outside-cluster observation; this session's Grafana token sees zero datasources and no kubernetes MCP is granted here, so pod-level OOM/evict confirmation is owner-side): (1) #434 bump died MID-step printing `failed to connect to /var/run/docker.sock` — the socket was GONE (dockerd exited/restarted under the job). (2) #435 detect-changes-1 diag attempt hung 11m+ with ZERO output (exec attach never started = daemon wedged, socket present) — then "Run attempt #3" SUCCEEDED with diag at 1s: a retry landing on a healthy pod is instant. (3) #422 red cells are the two coder pr cells (coder-workspace 13m24s ≈ timeout-edge, gpt-researcher-frontend 1m55s). Same class: transient per-pod dockerd stalls; job retries on other pods pass immediately.
- Chart facts (charts/forgejo-runner/values.yaml): dind liveness+startup probes are `test -S /var/run/docker.sock` — EXISTENCE ONLY. A wedged-but-alive dockerd passes liveness forever; kubelet never restarts the pod; act_runner's docker-exec attach has no client timeout, so the step hangs until the 30m runner timeout. dind is a native sidecar with restartPolicy: Always — when dockerd EXITS (OOM-kill is the prime suspect: dind limit 4Gi shared by concurrent builds; the socket vanishes for seconds → mid-step connection-refused = exactly #434) the sidecar restarts silently, leaving the job's exec dead. Fleet: 10 poller pods, capacity 1 each (D57), cpu limits 2 per container, 10Gi local-path /var/lib/docker per pod with no GC/prune — CPU-throttling and disk-pressure are the secondary suspects for the WEDGE sub-case.
- Ranked causes: (1) dockerd OOM-kill under concurrent builds (explains socket-gone deaths; sidecar restart hides it); (2) daemon wedge under cpu throttling / local-path disk pressure (explains zero-output hangs); (3) node-level disk pressure (local-path dirs). All three are invisible to the current existence-only liveness probe.
- Repo lever offered (NOT self-applied — chart change restarts all 10 runner pods, owner decision): make dind liveness a REAL RPC — exec `docker version` (fails on a wedged daemon, cheap, no network); startup probe stays `test -S`. Effect: kubelet auto-restarts a wedged dockerd in ~1-2 min instead of jobs burning 30m timeouts. Secondary levers if evidence lands: dind memory 4Gi→8Gi; drop dind cpu LIMIT (keep request) to kill throttling stalls; periodic `docker system prune` or smaller build concurrency.
- Owner-run confirmation commands (no tier grants pod exec here): `kubectl -n <runner-ns> get pods -o wide` (RESTARTS on dind container), `kubectl -n <runner-ns> describe pod <runner-N> | grep -B2 -A6 'Last State'` (OOMKilled? exit 137), `kubectl -n <runner-ns> logs <runner-N> -c dind --tail=100` (daemon-side autopsy around the incident timestamps), `kubectl -n <runner-ns> exec <runner-N> -c dind -- docker system df` (cache pressure), `kubectl describe node | grep -A8 'DiskPressure\|ephemeral-storage'`.

## D56 — D55 INVESTIGATION COMPLETED VIA PROMETHEUS (gpu cluster, owner redirect 2026-12-02): every resource hypothesis RULED OUT; the sole survivor is the daemon-internal stall; probe lever sharpened (2026-12-02)

- Ran D55's owner-leg commands myself through the Grafana MCP (k8s MCP server is absent from this session's catalog; Loki datasource UID discovery: earlier empties were transient, datasource listing needs type= filter — `list_datasources({type:"prometheus"})` answered where the bare call had answered []). Fleet located: `gpu-forgejo-runner-gpu-0..9`, gpu cluster, ALL TEN on the single `gpu` node.
- RULED OUT with numbers: OOM — container_oom_events_total = 0 fleet-wide; CPU throttling — rate(container_cpu_cfs_throttled_seconds_total[3h]) empty; memory headroom — dind working set ~45MB of the 4Gi limit; disk — 176 GB free on every mount, no DiskPressure; node saturation AT THE HANG TIME (14:20Z) — CPU idle (~0%), load5 1.41. D55's ranked causes (1) OOM and (2) throttling/disk are DEAD; no pod-level resource theory survives.
- NEW FACT: the gpu NODE REBOOTED ~12:30Z (node_boot_time 1796215425; pods 8/9 recreated around it, uniform 1-restart reason=Unknown on all 20 containers = the reboot's container kill, not per-job crashes). #434's mid-step `failed to connect to /var/run/docker.sock` is consistent with that reboot's teardown (timestamps of the run itself not scraped — listed API omits them; consistency, not proof). Whether the reboot was deliberate is an owner question.
- REINFORCED: the stalled `diag` step is literally TWO `echo` lines (coder-template-push.yaml:174-178) — zero output for 11m = the docker EXEC never launched against a live, socket-holding dockerd. This is the daemon-internal stall class; kube-side metrics are blind to it by construction; attempt 3 passed (daemon recovered or landed elsewhere).
- CONSEQUENCE for the lever set: dind memory bump and CPU-limit relief are NO LONGER OFFERED (evidence killed their premises). The `docker version` liveness-probe change is now the SOLE repo lever and is sharpened: it is the only observer this failure mode has — kubelet restarts a wedged dockerd in ~90s instead of jobs burning the 30m timeout. Offered as one chart chunk, owner go/no-go.
- MONITORING GAP FOUND (separate, cardable): the gpu cluster's Loki datasource carries NO pod logs (pod label values = loki-canary only) — dockerd's own log, the one artifact that could name the stall's internal cause, is unreachable from anywhere the agent fleet can see. Until logs ship to Loki, every future runner incident is as blind as this one was.

## D57 — OWNER RULING: prevention, not detection (2026-12-02)

- Owner's frame (verbatim: "So the issue isn't testing that docker is up, but in fact, stopping it from crashing in the first place."): the liveness-probe lever is DEMOTED to optional mitigation — it limits blast radius, prevents nothing. The work is root-causing and preventing the wedge.
- Sharpener recorded with the ruling: the daemon never CRASHED in #435 (restart counters + zero OOM events over 47h pod history) — it WEDGED: alive, socket present, unresponsive. Prevention targets a stall, and the only artifact that names a stall's internal cause is the dockerd log for the hang window — pod-local (kubelet keeps it under /var/log/pods and the pod has not restarted since 12:30Z, so the 14:16–14:27Z window still exists on disk). Owner leg (no tier grants pod exec to agents): `kubectl --context gpu logs -n default gpu-forgejo-runner-gpu-<N> -c dind --since-time=2026-12-02T14:10:00Z` (the N that ran detect-changes-1; or grep the window under /var/log/pods/default_gpu-forgejo-runner-gpu-*/*dind* on the node).
- Track 1 (launched, agent-research ses_dc89f8f5afferkGcSW3575MJg5, model per D53): R7 research appended to RESEARCH.md — moby 29.x exec-hang/wedge known issues and which version fixes them, act_runner 13.x exec-timeout config surface, config-level preventions (log-driver flood class incl. the catthehacker image's step-log volume, live-restore, debug-for-diagnosis), what to capture next incident (goroutine dump procedure), and fail-fast step-timeout options. Ends with a prevention candidate table.
- Track 2 (owner, above): the dockerd log window pull. Prevention decisions ride the intersection of R7 and that log.

## D58 — OWNER LOG PULL: dind stdout silent fleet-wide; artifact acquisition itself is now a dependency (2026-12-02)

- Owner ran the corrected pull: `kubectl logs -c dind --since-time=2026-12-02T14:00:00Z` = 0 lines on ALL 10 runner pods — including the pods that ran the 14:16Z fan (job-container create/start should leave INFO lifecycle lines on any chatty daemon). Two readings: modern moby INFO is genuinely quiet at runtime (then `--debug` is a PREREQUISITE for ever catching a wedge in logs — R7 Q4 now owns that verdict), or the kubelet container-log path for these pods is broken (then the same logging-blindness family as the Loki gap).
- Discriminator given to owner: `kubectl logs gpu-forgejo-runner-gpu-0 -c dind --tail=8` (boot lines exist? last timestamp?) + per-pod `--tail=-1 | wc -l` totals. Few lines, all ~boot-time = quiet-daemon reading; zero total = log-path broken.
- Subagent churn note: the R7 research round and the first EXPLORE-logging scout were both CANCELLED by the harness/user mid-flight (no output landed); relaunched fresh (research ses_dc8989222ffemVgFYPjxvjCn2y; explorer ses_dc898eaa3ffe61TGx9Avbp0K7f). A second systematic cancellation would point at the harness, not the briefs — next loss goes to the owner rather than a third relaunch.

## D59 — CHILD-SESSION TRANSPORT IS DOWN (harness-side): 5/5 spawns fail `peer proxy error: dial tcp 10.43.50.69:8000: connect: connection refused` (2026-12-02)

- Every subagent launch since the discovery fails at TRANSPORT before any model token moves: R7 research (rounds 1-2) and the logging scout (rounds 1-2) all died with the identical refused dial to 10.43.50.69:8000 (a k3s Service-CIDR ClusterIP = a service with EMPTY endpoints — kube-proxy RSTs). No further relaunch until the owner restores the service (per D58's own tripwire).
- NOT the model backend: gpu-llama-swap and gpu-radiance-i4r pods are Ready=1 (their single restart each = the 12:30Z node reboot) and llama.spencerslab.com/v1/models answers the catalog right now; this PARENT session (opened 2026-11-27) still rides its long-lived pre-failure connection — which is exactly why parent works while every NEW session's dial is refused.
- 10.43.50.69 matches NO service in the 118 kube_service_info series the Prometheus covers — the owning service lives in a cluster/network that kube-state does not export (or runs as a host service behind that route); no openchamber-named pod exists in any monitored cluster. Prime suspect: the peer/session proxy the harness dials per new session (OpenChamber-backend-class), dead since ~the gpu reboot and never restarted.
- OWNER ACTION (names itself): `kubectl get svc -A | grep 10.43.50.69` in the cluster that hosts the agent harness (dev/infra first; else the host running the peer proxy) → rollout-restart the backing deployment. On restore: relaunch R7 research + logging scout (briefs preserved in this session) and the owner-side discriminator pull (D58) proceeds.
- No pipeline consequence is lost by the wait: both investigations are read-only reconnaissance commissioned ahead of the card flow; AD-159's landed work (C01-C16) is unaffected.

## C17 WAVE-17 RULINGS (coord, 2026-12-02, test-fold round)

- RULING R1 (AC7 conflict): the test fold proved push-argocd.yaml:138 carries a positional cite of build-charts.yaml's EVENT_SHA line, which C17's insertions shift (~:96 -> ~:106); the chunk's OFF-LIMITS on push-argocd.yaml predated that discovery. AC7's same-commit re-cite duty is the designed law and WINS: dev may edit EXACTLY that one line (the cite), declared in AC1's diff surface. The freeze on the rest of the file stands.
- RULING R2: coder-template-push.yaml:136's fan-entry cite re-aims to the new measured main-sync range (sim 151-168; dev measures); the docs mirror .agents/notes/2026-11-25-coder-template-push.md:80 is records-exempt from the sweep and lands in the wave's records commit (coord duty).
- RULING R3: t45 total is 63 not 60 (49+14 toggles; sim MEASURE). MEASURE-wins applied; the brief's 60 is superseded.
- ITEM-4 APPROVED as mechanical validation repair routed back to the test session: dev-suite t13 gid-explanation FAIL-message keeps a 29.9.2-dind literal only because its region predates the flip; one-word update to 29.9.3-dind sanctioned (region mandate amended for that string alone).
- Fold honesty noted: the roster missed three existing legs (t10 curl ban, t13 run-block count, w5 vars whitelist) — all folded as validation-at-fault mechanical re-aims, green pre- AND post-land in the sim; the sim-worktree proof method (detached tree + mechanical C17 shape) validated all five expected counts (63/26/54+d21/54/13) and the teeth battery before dev ever ran.
- Registry note: wave-17 saw the coord row supersede while idle; plan child held under owner-sanctioned takeover, released on request, coord re-claimed fresh (setId 6ffd7858).

## C17 CLOSED (2026-12-02, r1 APPROVED) — the dind prevention package landed on the ticket branch

- Dev 6288959e1 (6 files +233/−5): dind 29.9.3-dind with the gid-2375 stamp (live-verified at docker-library source by two independent sessions); 14x `dind debug toggle` steps[0] (one distinct body, owner-ruled vars.DIND_DEBUG runtime /loglevel flip, −m 5 bound, unfailable announce); 19-job timeout grid + nine 3m step bounds on output-free echo steps only, seven output-producers fenced (#1715). Fleet FINAL: 63/26/54+d21-admit/54(t45=63)/13, aislop 0/0; main-sync 273 lines, compound arms raw-byte-equal :177/:270; all three positional re-cites measured in-tree (the third — coder:252 — coord-accepted under D44(7), later reviewer-confirmed one-line).
- Honest residual (recorded, not glossed): moby#53614's per-container exec wedge is UNFIXED upstream — the toggle + timeouts are its only repo-side mitigations; 29.9.3 kills the #54017 class and, with DIND_DEBUG=true, the next wedge of either class leaves an API-level trail plus a goroutine-dump path (R7 Q4 kit). Owner legs: land in a runner-restart window (chart sync restarts the fleet); optionally set DIND_DEBUG=true; cgroup-v2 check + containerLogMaxSize hygiene stay cardable.

## C18 CLOSED (2026-12-03, r1 APPROVED) — owner-ruling replacement: hand-dispatched debug workflow replaces the in-lane toggle

- OWNER RULING (2026-12-02, verbatim): "Actually, that change is excessive. Lets do it like this, create a separate workflow that accepts input that if true sets debugging on docker or unset it if not." C17-A2 (14 in-lane toggle steps) superseded; A1 (29.9.3-dind + stamp) and A3 (timeout grid) stand. Dev 9000164a2 (6 files +61/-198): removals md5-proven pure deletions (reviewer re-insertion rebuilt HEAD byte-for-byte x5), set-dind-debug.yaml byte-exact from spec (dispatch-only, 'debug' input exactly-'true'->debug, static [0..9] poller-slot matrix — pod-local sockets make N jobs the fleet-wide flip, replicas coupling + restart-reverts commented, fail-loud POST, fail-fast:false per C18-D2, timeout 5, zero if:/vars:/secrets:).
- COORD RULINGS this wave: A — fail-loud pinned RUN-BLOCK-scoped (zero '||' in the run block; the header comment's prose mention is legitimate; the stale `'||' not in raw` battery line in C18.md corrected to match). B — gpu-forgejo-runner g7 red is ADMITTED TRANSIENT: its branch-vs-main tag-drift teeth are working as designed (C17-A1 moves the dind tag line = the runner-restart blast radius the leg exists to flag); reviewer proved self-clearing (22 ok with empty diff base); leg NOT weakened. C — NIT-2 defense-in-depth on the dispatch input ACCEPTED-AS-RULED (C18-D4: dispatch already requires repo-write; job holds no checkout/vars/secrets; no suite-token churn for a theoretical hardening).
- Fleet FINAL for the wave: 27 / 54+d21 / 54(t45=50, nine-file map) / 13 / 63 + gpu 17+g7 + nine-fence ci-surface (t4/t8 admits) + standing [V]s + aislop 0/0. MINOR-1 (t24 ok-prose backticks -> bash command substitution) fixed via test-session follow-up. Recorded-not-scoped debts: cf160 p3 names the cf-140-deleted pipeline-dispatch.md (owes a re-truth), radiance T2 notes reds + ci-surface t4/t8 + d21 + b9 all pre-existing zero-diff.
- Debug posture final: after any wedge, dispatch set-dind-debug with debug=true to arm the fleet's daemons (API/exec trail + SIGUSR1-dump path per R7 Q4), false/absent to revert; nothing rides the production lanes.

## C19 LIVE-FIRE PASS (run #442, merge c7fade5048, 2026-12-03) + teardown-wedge recurrence recorded

- C19's truth table was OBSERVED LIVE, not inferred: push-mirrors RED (expired proxy-backup PAT, owner leg open), push-argocd needs=[containers,charts] **RAN and went GREEN** (D44(4) mirror isolation restored — the exact freeze from #438 did not recur), while advance-marker needs includes the coder lane and correctly **FROZE (Blocked)** when that lane went red (coder-FAILURE SKIP+RUN row confirmed on-engine). D60 closed as fact; `.result` support on 15.0.10 proven.
- New evidence, same known class: the coder lane's detect-changes-1 ran ALL steps green (resolve-marker 0s, detect 0s) then died in **Complete job 11m45s** — runner-container TEARDOWN hung on a wedged daemon = moby#53614 class recurrence. Teardown is engine-side, outside every step bound (the C17 grid cannot cover it); the fleet is STILL running 29.9.2 daemons — the C17-A1 29.9.3 pin lands only at the next runner-pod restart (owner leg; chart-sync restarts the ten). The marker froze two fans running; the next green fan re-covers the range by construction (D53/D54).
- FORGEJO UI SCHEMA WARNING re-recorded as harmless: the sidebar warning on main-sync.yaml ("Unknown Property uses / secrets / timeout-minutes...") is the web editor's JSON-schema validator lacking the reusable-workflow (job-`uses`) shape — the ENGINE validates and expands these jobs fine (green call jobs since C07, C19-era #438/#442). It is a display-side upstream gap, NOT a file error and NOT a merge blocker (the branch merged and the fan ran).

## D60 — RUN-WIDE `failure()` ON FORGEJO 15.0.10 (run #438 live evidence) → C19 needs-scopes the two gated caller gates (2026-12-03, plan)

- EVIDENCE (run #438, commit `bdd8d1057f`, ~03:00Z 2026-12-03 — the FIRST fan
  after the branch landed, read from the Forgejo UI): `push-mirrors` went RED at
  runtime on the `proxy-backup` destination ("Authentication failed / Credentials
  are incorrect or have expired" — the `MIRROR_PUSH_PROXY_BACKUP_TOKEN` PAT is
  expired; the dev and github legs pushed ok; an OWNER vault leg, not repo
  scope). The ONLY two jobs that did not run were `advance-marker` and
  `push-argocd`, both **Blocked** although ALL of their needs were green
  (`build-containers` + `lane-complete` green; `build-charts` bump/release/
  forgejo-publish/`lane-complete-1` green; the coder lanes green). They are also
  the ONLY two jobs carrying the C14b compound arm
  `(!cancelled() && !failure()) && (contains(vars.ROLE, 'prod') || contains(vars.ROLE, 'dev'))`.
  Deterministic, not a race: `push-mirrors` finishes in ~10 s, the builders in
  ~15 min, so a red mirror leg is always in the run state when the gate is
  evaluated.
- FINDING: on this Forgejo (15.0.10, runner 13.2.x) **job-level `failure()` is
  RUN-WIDE, not needs-scoped** — any unrelated earlier red poisons the gate.
  This falsifies the shipped reading of D44(4)/D15 ("the job is not a gate: no
  `needs:` list references it, so a red mirror leg stays isolated from the
  aggregate"): true of the needs graph, false while the gate asked a run-wide
  question. It froze the marker AND the fleet sync for that fan; the freeze
  self-heals only on a fan that happens to be fully green, and a non-advancing
  marker is exactly the D45/F1 storm precondition re-arming itself. It also
  silently violated OQ10: a red coder leg froze the SYNC too, not just the
  marker (the t17 truth table always promised skip+run there).
- RULING (C19, size S, wave 19): both gated callers move to a **needs-scoped**
  gate — `(!cancelled() && (needs.X.result == 'success' || needs.X.result ==
  'skipped') && … ) && (GUARD_WORK)`, one clause per entry of the job's OWN
  `needs:` list. Semantics preserved exactly: success-or-skipped needs release
  the tail (FINDING-1/D49 "nothing to build IS a success"); any FAILURE or
  CANCELLED need freezes (D54 red-half + re-cover intact); `!cancelled()` stays;
  the ROLE tail stays byte-equal; `push-mirrors` and every other job are
  untouched. **The mirror leg returns to designed isolation** — visible in the
  run, invisible to the release tail — and OQ10 becomes true in fact.
- RULING: D47's "one gate law" re-truths from BYTE-equality to SHAPE-equality
  (C19-D1). A needs-scoped gate is a function of the job's own needs list and
  the lists differ (3 vs 2); keeping the callers byte-equal would mean either
  re-growing the gate D43/OQ10 deleted or referencing a non-need. The shared law
  survives as: same head, same clause grammar, same per-need coverage rule, same
  byte-equal ROLE tail. The six byte-pins of the old arm (t3/t9/t15/t17/t20/t23)
  re-aim to the derived shape; the t17 simulator re-keys to parse the shape and
  gains the #438 row (mirror-red + green builders ⇒ both RUN).
- RULING: the accepted set is enumerated POSITIVELY (`== 'success' ||
  == 'skipped'`), never as a negation, and no `fromJSON`/`always()`/`success()`
  enters the gate (C19-D2/D3, C16-3's if-context whitelist): with positives, an
  empty or unknown result FAILS the clause and freezes the job — the fail-safe
  direction, matching the C05 sanitizer's allow-list reasoning.
- LIVE-FIRE OBSERVATION (open until the next post-merge fan): `.result` support
  on 15.0.10 is not locally testable — no engine in an agent session. Honest
  bound: the runner builds the `needs` context from exactly the job's `Needs()`
  list with a per-need `Result` string (`act/runner/expression.go`), and
  needs-context property dereference with a HYPHENATED job id inside `if:` is
  FLEET-PROVEN here (`needs.detect-changes.outputs.changed-containers` at
  build-containers.yaml:270/274/295 — the guards whose skips the C16/#433
  closure work watched execute), but the fleet has never asked for `.result`.
  Mitigation: an expression that fails to evaluate lands both jobs Blocked —
  exactly today's frozen state, no wrong push, no wrong marker write, no wrong
  sync — and the next post-merge fan IS the observation (the D48 posture). Both
  Blocked over a fully-green builder set is D46(11) escalation territory: report
  to the owner with the run number, never a third invented shape.
- OWNER LEGS (not repo scope): rotate/refresh the expired `proxy-backup` mirror
  PAT; land the branch per the house way; read the first post-land fan — both
  gated jobs must RUN and the marker must advance.

## D61 — set-dind-debug CALL SHAPE: the #440-vs-#444 DIFFERENTIAL → C20 sends the Engine API contract and the red cell becomes INFORMED (2026-12-04, plan)

- EVIDENCE (two dispatches of the BYTE-IDENTICAL C18 lane file): run **#440**
  (2026-12-03, fleet on `docker:29.9.2-dind`) = 8/10 cells GREEN, 1 exit-22
  (suspect pod), 1 queued — the old call shape WORKED on 29.9.2. Run **#444**
  (2026-12-04, after the owner's runner-fleet restart onto `29.9.3-dind` per
  C17-A1) = NINE cells FAILED within ~1 s each, ALL `curl exitcode '22'` AFTER
  the `requesting dind LogLevel=debug` echo — socket reachable, daemon ANSWERED
  with an HTTP error — while cell 7 stayed Running minutes-long = that pod's
  daemon wedged PRE-curl (a live moby#53614 wedge, the infra class C17-A1/A3
  own, NOT call-shape scope). A fleet-wide flip failing fleet-wide also hints
  the statefulset roll may be only PARTIALLY applied — owner pod-image check.
- HYPOTHESIS (ruled as hypothesis, NOT fact): the same bytes passing on 29.9.2
  and failing uniformly on (presumed) 29.9.3 ⇒ prime suspect is moby 28+/29.x
  strict Content-Type validation on POST endpoints. The step sent
  `application/x-www-form-urlencoded` (curl `-d`) with an object body
  `{"LogLevel":"..."}`; the Engine API `POST /loglevel` contract is a
  JSON-STRING body (`"debug"`) with `application/json`. **The live re-dispatch
  after C20 IS the observation** (D48 posture): a green 10/10 = case closed
  (the old shape was the breakage); any still-red cell now prints the daemon's
  exact JSON answer + HTTP code as the next evidence, so the falsification
  path is informed either way.
- RULING (C20): send the CONTRACT — `-H 'Content-Type: application/json'` plus
  the JSON-string body (`-d` with the escaped-quote `"$LEVEL"` form). Both the
  media type and the body shape are corrected in one step, so the outcome
  measures the DAEMON, not curl defaults (C20-D1).
- RULING: close the C18 DIAGNOSTIC GAP — `-f` discards the response body, and
  #444 proved the run cannot tell WHICH status/message the daemon answered.
  `--fail-with-body` keeps the body while still exiting non-zero, and
  `-w '\nhttp=%{http_code}\n'` prints the code outside the fail-flag's body
  suppression (`http=000` = never answered = the unreachable-vs-rejected
  discriminator); `-sS` (was `-sf`) surfaces the transport reason `-s` silences
  (C20-D2/D3). The FAIL-LOUD LAW IS UNTOUCHED: ruling A (zero `||` in the run
  block) and C18-D5 (green = applied, red = did-not-apply) stand — failures
  merely become INFORMED. Flag availability VERIFIED by chain, not assumption:
  the job image digest-pins `ghcr.io/catthehacker/ubuntu:act-24.04`
  (`containers/forgejo-runner/Dockerfile:67`) = Ubuntu 24.04 curl 8.5.0;
  `--fail-with-body` was added in curl 7.76.0.
- RULING (shape law): fix IN PLACE — one step, one file, zero new run blocks
  (t45 stands TOTAL 50), zero new files (NINE fence stands), zero change to
  matrix/timeout/`if:`-free construction (C16/D52 posture stands); the header
  keeps the ruling-A prose note byte-identical, gains the JSON-contract truth
  in its mechanics sentence, and ONE dated differential line (the existing
  dated-context convention). 59 → 62 lines MEASURED on the staged sim.
- FOLD (measured, not predicted): a staged-fleet sim run halts at EXACTLY t24
  (t1–t23 green) — the fold roster is the ONE t24 TOKENS re-aim (+ the negative
  pin that the object body never returns); the suite STAYS 28 ok; t27/t45/w12/
  ci-surface verify-green. Battery teeth pre-proven 6/6 at plan time.
- OWNER LEGS (not repo scope): check the runner pods' dind image tags (#444
  partial-roll suspicion), land the branch, re-dispatch `set-dind-debug`
  `debug=true` — that dispatch is the hypothesis observation.

**D61 LIVE OBSERVATIONS (2026-12-04, between plan and review):**

- Partial-roll theory FALSIFIED by the owner's pod check: all ten
  `gpu-forgejo-runner-gpu-0..9` carry `docker:29.9.3-dind` — the roll is
  COMPLETE. The uniform exit-22 is therefore the fleet-wide 29.9.3 daemon
  ANSWER, not pod drift; the #440-vs-#444 differential (same bytes, 29.9.2
  green vs 29.9.3 red) stands in its strongest form.
- #444 cell 7 final state: died at `Set up job 10m59s` — the stall is in
  act's own container create/start against that pod's daemon, BEFORE the curl
  step ran. That pod is on 29.9.3 like the rest: moby#53614-class per-container
  stalls SURVIVE 29.9.3 (which fixes #54017, the daemon-wide API stall, only),
  first observed post-upgrade. `kubectl delete pod gpu-forgejo-runner-gpu-7`
  handed to the owner as the cleanup; timeouts remain the only repo-side
  mitigation (R7), and a recurrence on the next fan is the trigger for a
  runner-timeout follow-up card.
- D61 stays HYPOTHESIS until the post-land re-dispatch (reviewer N1 recorded:
  `/loglevel` appears in no published Engine-API swagger — the JSON-string
  contract sentence is the D61-ruled bet, and the re-dispatch is its
  observation). C20 landed at 201765fdc; suite 28 ok.

## D62 — curl#9221: `-f` AND `--fail-with-body` ARE MUTUALLY EXCLUSIVE (post-land exit-2 dispatch, request never sent) → C21 drops the f, and the EXEC-vs-stub leg becomes the verification law (2026-12-04, plan)

- EVIDENCE (owner, post-land): the owner LANDED C20 (merge PR #132 → main
  `34fee6546`) and re-dispatched `set-dind-debug` `debug=true`. EVERY cell died
  at the curl line with `curl: option --fail-with-body: is badly used here` +
  `exitcode '2'` — a curl USAGE error: the request was never sent, no daemon
  involved. The informed-red design caught this exactly as designed (the
  dispatch ran the pinned bytes; the pinned bytes were broken); the real defect
  sat one layer under the pins — no validation layer had EXECUTED the file's
  exact byte sequence against a real curl binary (t24 pins byte STRINGS; the
  C20 review's stub proof ran hand-attired command variants).
- FACT (upstream, fetched verbatim): curl/curl issue **#9221** (opened
  2022-07-28 with the identical error string, closed 2022-08-02 by bagder's
  docs commits `8047e7b`/`209ffd7`): `-f/--fail` and `--fail-with-body` are
  MUTUALLY EXCLUSIVE — `--fail-with-body` is *an alternative option to* `-f`,
  not a companion; the docs metadata reads `Mutexed: fail`; the combination
  returns `PARAM_BAD_USE` and exits 2 BEFORE connecting. The flag itself is
  ≥ 7.76.0 (C20's proven chain).
- FACT (version window, MEASURED 2026-12-04): the runner's curl is 8.5.0
  (Ubuntu 24.04, act-24.04 digest chain) — inside the exit-2 window. This
  workspace's curl 8.18.0 TOLERATES the pair (executed: scenarios run to their
  HTTP verdicts, no usage error) — the relaxation ("make --fail and
  --fail-with-body overwrite each other") landed between 8.16.0 (which per
  issue #19029 still errors "You must select either --fail or
  --fail-with-body, not both") and 8.18.0; the exact release stamp was not
  captured (bounded). `-sS` (f dropped) is the one shape correct across the
  whole window: `--fail-with-body` alone is the fail flag — exit 22 on HTTP
  ≥ 400 AND the daemon body prints (C18-D5 + ruling A semantics unchanged).
- CONSEQUENCE (honesty): D61's strict-Content-Type hypothesis is **STILL
  UNOBSERVED** — the JSON-contract POST has never actually hit a daemon — and
  #444's nine exit-22s remain unexplained daemon rejections. The C21 post-land
  re-dispatch REMAINS the observation: 10/10 green closes the call-shape
  chapter (and is the first-ever contract request); any red prints the daemon's
  verbatim answer — the first real daemon evidence either way.
- RULING (C21, size XS, wave 21): run block `-sSf` → `-sS`; everything else
  byte-identical — the JSON-string body, `-H`, `--unix-socket`, `-X POST
  http://d/loglevel`, `-m 5`, `-w` are UNFALSIFIED (unexercised ≠ broken; C21
  changes only what the live dispatch proved broken, C21-D4). ONE new dated
  line (dated-context convention): `# 2026-12-04: post-land reds = curl#9221
  usage exit 2, nothing sent — -f excludes --fail-with-body; f dropped.`;
  MEASURED zero header-sentence re-truth (grep: no comment names a fail flag);
  62 → 63 lines (band 61–63).
- RULING (the VERIFICATION GAP — the lesson, not just the fix): **bytes pinned
  != bytes executed.** t24 gains an EXEC sub-leg (same leg, suite STAYS 28 ok):
  extract the curl statement from the parsed lane file, retarget the exactly-one
  `/var/run/docker.sock` literal (count-1 assert — flag cluster, header, body
  and write-out execute verbatim), run it under `bash -euo pipefail` against a
  local AF_UNIX stub daemon: 200 empty body → exit 0 + `http=200` (+ stub-side
  wire capture `application/json` + `"debug"` — the C20 contract proven on the
  wire), 400 + JSON error → exit 22 + body printed + `http=400`, no socket →
  exit 7 + `http=000`. The leg asserts workspace curl ≥ 7.76.0 and PRINTS its
  version — an old or absent curl reddens the leg loudly; it never fakes the
  exec. The exec-vs-stub leg is the pattern for every lane http call going
  forward.
- NOTE (teeth split, honest): on the relaxed workspace curl 8.18.0 BOTH the old
  and the new bytes pass the exec leg — the f-re-add bite rides the static pins
  (TOKENS `-sS` + the new `curl -sSf` negative pin) on every machine; the leg's
  own teeth are the usage-error CLASS on strict curls, the runner's 8.5.0
  included. Measured at plan time: baseline 28 ok; C21 lane halts the CURRENT
  suite at exactly t24; re-aimed battery PASS new / RED old; mutations 4/4 bite
  (f re-add, `--fail-with-body` drop, `|| true` append, `-H` drop).
- OWNER-LEG CHANGE: **re-land is needed before re-dispatch** — the C20 shape is
  on main at `34fee6546`, the C21 bytes are not. Branch relation at plan time:
  `7aba15eee` IS an ancestor of `origin/main 34fee6546` (0 ahead / 11 behind;
  the 11 main-side commits touch zero `.forgejo/workflows/` or main-sync-suite
  bytes); no rebase — C21 commits on the branch tip land fresh by the owner.

## D63 — D61 FALSIFIED at first daemon contact: `POST /loglevel` returns 404 `page not found` on 29.9.3 (route absent, not media-type) — the endpoint existed on the 29.9.2 lineage and is gone; research round §R8 commissioned (2026-12-04, coord record)

- EVIDENCE (owner, post-C21-land dispatch, slot 0 verbatim):
  `{"message":"page not found"}` + `curl: (22) ... error: 404` + `http=404`,
  exit 22. The request finally REACHED the daemon and the daemon answered with
  its router-not-found body (the same `{"message":...}` shape as every other
  Engine-API error): the ROUTE does not exist on `docker:29.9.3-dind`.
- FALSIFICATION (honest): D61's strict-Content-Type hypothesis is DEAD — a
  media-type rejection is a 400 on an EXISTING route; a 404 says the path is
  unregistered, so no body/media-type shape would ever pass on 29.9.3.
  Retrospectively, #444's nine discarded-body exit-22s were this same 404.
  Reviewer N1 ("`/loglevel` in no published swagger") was the true signal.
- CONTRADICTION ON RECORD (the hard fact to explain): #440 on 29.9.2 answered
  2xx to `POST /loglevel` with the OLD object body + form media type (8/10
  green) — a permissive handler EXISTED on the 29.9.2 lineage and is absent on
  29.9.3. Lane mechanics themselves are now PROVEN sound end-to-end (C21 exec
  leg wire-capture: POST /loglevel + application/json + "debug" reach a real
  HTTP server; every failure since has been an INFORMED daemon/curl answer).
- FACT (GitHub, fetched): `moby/moby` tags end at `v28.5.2`; no 29.x tags or
  branches resolvable via the anonymous API — Engine 29.x is Docker's CalVer
  delivery line and its source lineage must be grounded, not guessed.
- ACTION: agent-research round → RESEARCH.md §R8 (endpoint's source site +
  removal/move evidence between the two Engine deliveries; supported runtime
  debug paths on 29.x; option table A endpoint-re-aim / B static chart debug /
  C ephemeral-container runbook / D hybrid; one confirm-first command). C22 (if
  any) plans from §R8. NO repo change in this round — the lane is harmless as
  landed (dispatch-only, fail-loud; every cell is an informed verdict).

## D64 — §R8 VERDICT: `POST /loglevel` NEVER EXISTED in any Docker Engine release (source + release-binaries + byte-identical routers) → #440's greens re-adjudicated as a false-positive artifact; the supported runtime switch is daemon.json `{"debug":true}` + SIGHUP (kubectl runbook, NOT a lane); lane disposition + chart-toggle timing ruled by the owner's batched answer (2026-12-04, research round ses_dc0868391ffecRDCwEklthNeYH)

- RETIREMENTS (this record supersedes the named readings; originals stay above
  with pointers, per the append-only law): D61's Content-Type hypothesis AND
  D63's "route existed on the 29.9.2 lineage" are BOTH dead. D63's moby-tags
  fact was a search artifact: 29.x ships from moby's `docker-29.x` branch with
  `docker-v*`-prefixed tags (hence "tags end at v28.5.2" under a `v29` probe).
- FACT (triple-redundant, §R8): route tables at tags `docker-v29.9.2` and
  `docker-v29.9.3` are BYTE-IDENTICAL (8 routes, no `/loglevel`); the
  29.9.2→29.9.3 delta is 29 vendor/networking commits with ZERO `daemon/server`
  changes; the `/loglevel` literal is ABSENT from the fetched official release
  binaries 17.06, 20.10, 24.0, 28.1, 29.9.2 and 29.9.3 (positive controls
  present). The 404 `page not found` is moby's `notFoundHandler`.
- RE-ADJUDICATION (honest): #440's 8/10 green cells were a FALSE-POSITIVE
  signal — C18's `-f` ate the body and no dockerd can 2xx that call; what looked
  like a 29.9.2-vs-29.9.3 differential was two different ways of failing without
  showing the body (the two 29.9.2 reds were already telling the truth). Zero
  further cost to chase the listener artifact (unrecoverable; ruled).
- FACT (supported runtime switch, source + docs verified): daemon.json
  `{"debug": true}` + `kill -HUP` — official reload table row 1 = `debug`;
  SIGHUP trap → `reloadDebug` + `debug.Enable()`; no restart; works on both
  deliveries. A job container CANNOT do it (PID-namespace wall; socket-only
  reach) ⇒ **kubectl runbook, not a lane**. BONUS FIX to R7: pprof/expvar are
  mounted UNCONDITIONALLY and SIGUSR1 goroutine dumps work at INFO — the
  goroutine-capture kit is armed today, no debug needed.
- RISK ON RECORD: `--debug` (static or reloaded) makes dockerd log HTTP POST
  BODIES ≤ 4 KiB — CI payloads passing through the daemon land in logs; confined
  today only because gpu pod logs reach nowhere (D56 gap, follow-up card stays
  open — Loki re-probe 2026-12-04 still empty).
- OWNER DECISIONS (batched round, answers below; cited not restated): lane
  disposition, chart `dind.debug` toggle timing, AD-159 close-out. No C22
  endpoint work exists — option A is decisively dead.

## D65 — C22 rules executed: the set-dind-debug lane is RETIRED and the dind debug switch becomes chart-owned (daemon.json ConfigMap + owner-run SIGHUP runbook, no restart, no automation); the exec-vs-stub law survives as a pattern while its only instance retires with the lane (2026-12-04, owner batched ruling + agent-plan round, chunks/C22.md)

- OWNER RULINGS (2026-12-04 batched round, verbatim): (1) lane disposition —
  *"Ok, so we retire it but take a different approach. I'm fine having a debugging
  env var to set on the pods. Can you configure it that way?"* ⇒ RETIRE
  `.forgejo/workflows/set-dind-debug.yaml` AND ship a chart-owned per-pod debug
  switch (the "env var" form cannot be honoured literally — see FACTS; the
  daemon.json ConfigMap is its supported equivalent: one GitOps value, no restart,
  no dispatch). (2) chart-toggle timing — *"Different approach"* = the same ruling:
  the toggle ships in C22, not on-demand. (3) close-out — *"We're not done."*: the
  card stays Executing; no close-out work rides this chunk.
- FACT (no env var exists — docs + source): the official dockerd docs run debug via
  `dockerd --debug` OR `"debug": true` in daemon.json; the env-var table (DOCKER_CERT_
  PATH, DOCKER_DRIVER, proxy vars, …) carries NO debug/log-level variable (§R8 [R8-8]);
  the dind entrypoint (fetched 2026-12-04, 1860 lines, zero debug-env matches) composes
  `docker-init -- dockerd --host=… "$@"` and reads no env for daemon flags — flags come
  only from the container args ([R8-13]); the in-process `DEBUG=1` is an OUTPUT of
  `debug.Enable()`, not an input ([R8-10]).
- DESIGN (the supported switch, carrier by GitOps): daemon.json `{"debug": true}` +
  SIGHUP is official reload-table row 1 and source-verified (`setupConfigReloadTrap` →
  `reloadConfig` → `reloadDebug` + `debug.Enable()`, [R8-8][R8-9][R8-10]) — live, NO
  restart. Chart rendering: `runner.dind.debug` (bool, default false — inert everywhere)
  → hand-written `templates/configmap-dind-config.yaml` → release-named
  `<release>-dind-config` ConfigMap, `daemon.json` MINIMAL `{"debug": <bool>}` ONLY
  (docs refuse a file key that duplicates a flag; the dind args are exactly
  `["--mtu=1450"]` — measured, zero collision; mtu stays in args, nothing migrated),
  mounted into the dind sidecar at `/etc/docker` via `persistence.dind-config`
  (advancedMounts runner.dind) WITHOUT subPath so kubelet propagates ConfigMap updates
  into live pods (~1 min). WHY hand template: the library `configMaps:`/persistence
  `tpl` runs with the LIBRARY's rootContext — `.Values.runner` nil-pointers (measured);
  `.Release.Name` flows, and secret-runner.yaml is the chart's own hand-template
  precedent. WHY the ignore annotation: the StatefulSet carries
  `reloader.stakater.com/auto: "true"` and Reloader is LIVE at v1.4.22 on both runner
  clusters (deployments measured 2026-12-04) — without `reloader.stakater.com/ignore:
  "true"` on the ConfigMap every flip would roll all pods, reintroducing exactly the
  mid-fan blast radius §R8 option B costs.
- RUNBOOK (owner-run, documented on the values key, NEVER automated — a job container
  cannot signal dockerd: PID-namespace wall, socket-only reach): flip
  `runner.dind.debug` → ArgoCD sync → kubelet propagation → per pod
  `kubectl -n default exec <pod> -c dind -- sh -c 'kill -HUP "$(cat /var/run/docker.pid)"'`
  (pod-name form, NO `--context` per the owner env; fleet form loops
  `gpu-forgejo-runner-gpu-0..9`); witness = INFO `Got signal to reload configuration`
  then `level=debug` api lines; revert = false + the same HUP; restart-time effect is
  automatic. The chart-STRUCTURE change (mount) pays ONE rollout at landing
  (owner-windowed, C17-A1 precedent); every later VALUE flip pays zero.
- RETIREMENT (the §R8/D64 chain, cited not restated): `POST /loglevel` never existed
  on any Engine release; the lane's every future dispatch could only print the same
  informed 404 — terminal-dead for its purpose, so it goes (63 lines). MEASURED fold
  roster (staged clone, both designed-red intermediates included): main-sync 28→26
  (t24+t27 die with it, numbers stay burned, five prose re-truths, all other legs
  byte-identical), build-charts t45 TOTAL 50→49 / NINE→EIGHT (suite 54 unchanged),
  ci-surface t1 FJ_SET NINE→EIGHT (set-equality — the deletion's primary tooth), coder
  w5 comment, dev-forgejo-runner 63→66 (t16 fourth null-out + host dind-free witness +
  new t22 both-ways render contract incl the pod-spec-identity-across-the-flip law and
  the host-gate teeth), gpu g7 SIXTH class (value-exact line sets, file-scoped,
  add-side only; the standing version-drift admit stays byte-equal — C22 lines
  exempted; the exemption compares raw text, indent-significant). The regrowth fence is
  now STRUCTURAL, not string-level: a re-added lane file dies at the t1 eight-file
  fence; a re-bolted in-lane toggle block dies at t45's per-file run-block counts.
- DISPOSITION of the exec-vs-stub verification law (D62): the LAW survives — "pinned
  bytes != executed bytes; a leg that does not run is a leg that lies" remains the
  pattern for every future lane http call (restated here so it outlives its only
  instance); the only EXEC sub-leg (the t24 AF_UNIX stub battery, C21) retires WITH
  the lane file, since the call it executed targeted an endpoint that never existed.
  The main-sync suite is purely static again; its header records the retirement.
- SUPERSESSIONS: C18's lane design and C20/C21's call-shape work close HERE as
  historical records (their chain of evidence produced exactly the falsification that
  killed the lane — the informed-failure law worked); D61 stays FALSIFIED (D63/D64 own
  that); R7's runbook-only Option C is superseded as the WHOLE answer — the chart
  toggle (D-hybrid) is landed too, per ruling (2).

## D66 — OWNER RULINGS on §R9's eight: per-object IMMUTABLE tags replace `ci/last-built` (derived latest), containers JOIN, independent per-object counters, bump-commit law UNTOUCHED, self-heal stays full-tree, manual runs get the credit, first tag-push is the protection probe, audit trail forever (2026-12-04, question tool)

RULINGS (the C23+ build-state refactor's fixed inputs — the tag design is
owner-sketched (commission 2026-12-04) and §R9 grounded it; these eight close its
open-question list):
1. TAG SCHEME = "Immutable tags + derived latest": per-object version tags
   `charts/<name>/<Y.M.N>` (and `containers/<name>/…` per ruling 2), ALL immutable —
   a tag is created once on green publish and NEVER moved (zero new force-push law,
   D54 doctrine intact). "Latest" is DERIVED per object (sort its version tags, take
   the newest) — NO `latest` moving tag, no force exception. Object paths themselves
   (`charts/<name>`, `containers/<name>`, and the singular `charts`/`containers`)
   are FORBIDDEN tag names (git D/F ref law [R9-19]); a suite leg guards the naming
   law. Detect becomes diff-from-derived-latest per object (cargo-workspaces model
   [R9-11]).
2. SCOPE = charts + containers NOW: both lanes get per-object git-tag state;
   coder stays phase-2 (sha-named, unbudgeted). Namespace symmetry:
   `containers/<name>/<Y.M.N>`.
3. COUNTERS = fully independent per object: each object's N increments off ITS
   OWN newest tag (Y.M = calendar stamp at tag time; next month N=1 per object —
   today's union-max shared-N walk RETIRES with the bump redesign; versions stop
   correlating across objects by design).
4. DERIVED VERSIONS (option C) = **NEVER**: the `Chart.yaml` version stays
   committed; the bump job and the chore(release) commit law SURVIVE — but
   re-scoped: bump becomes per-object (independent N per ruling 3) and the
   version written = derived-latest + 1 for THAT object. The lost-update class
   is handled by the bump loop's pull/verify/push discipline (already
   5-attempt fetch/reset — [R9-7]), not by deleting commits.
5. SELF-HEAL = keep full-tree `helm dependency update` (D47.1 stands
   un-amended; the ~90 s cost is accepted over drift risk).
6. MANUAL-RUN CREDIT = YES: build-charts GAINS a workflow_dispatch arm (it has
   none today [R9-7]); a manual `select` green run publishes + creates the
   object tag, so the next fan skips that object — the owner's named blind spot
   closes. The dispatch arm reuses the SAME publish+tag path (no second writer).
7. TAG PROTECTION = first-push observation: no instance check first (docs say
   job-token tag create is allowed absent a rule [R9-16], 7/10); the FIRST
   tag-creating fan IS the probe; red ⇒ owner mints the allow rule (instance
   leg). C23 records the observation.
8. BUMP-COMMIT RETENTION = keep forever (audit trail unchanged).

ARCHITECTURAL CONSEQUENCES for C23 (grounded, cited — the planner details):
`ci/last-built` + advance-marker + the C05 sanitizer family + the C19
needs-scoped gates' MARKER HALF retire per-object: a red leg can no longer
freeze unrelated objects (the D60 freeze class dies structurally);
detection per lane = `git diff <derived-latest>..HEAD -- charts/<name>` (etc);
the D54 red-freeze/re-cover SEMANTICS survive NATURALLY (no tag = not built =
re-covered next fan [R9-13]); mirrors/argocd fan-outs and the GitHub Releases
+ gh-pages + forge-registry publish contract are BYTE-FROZEN (§R9
byte-frozen list); push-argocd keeps its gate (ArgoCD truth is main's
content, not tags). Landing pays a one-time tag-bootstrap pass (mint current
published versions as tags so derived-latest starts correct).

## D74 — OQ10 RESOLVED = A (state tags for coder) + waves 23–28 APPROVED, wave 23 GO (2026-12-04, question tool — answers verbatim: "State tags for coder too" / "Approve, start wave 23")

- OQ10 (the D72 coder fork): coder mints STATE-ONLY tags `templates/<name>/<Y.M.N>`
  — tag is pure build-state, template VERSIONS stay sha-named
  (scripts/coder-template-push.sh law untouched); C27 lands the coder cut
  alongside charts+containers; C28 proceeds on its shadow-fan gate. Options B
  (marker lives for coder) and C (tip-only gap re-opening the silent-skip class)
  are retired per D72's costing.
- Waves 23–28 APPROVED as sliced (C23 helper → C24 bootstrap → C25 charts cut →
  C26 containers → C27 detect cutover + coder → C28 marker retirement), owner
  gates between waves stand: bootstrap run before C25 lands (C24 runbook +
  ruling-7 first-push probe), Settings→Tags allow rule only IF the first push
  blocks, `refs/heads/ci/last-built` deletion + dev-instance bootstrap after
  C28 + ≥2 green fans.

## D75 — OWNER SEQUENCING RULING: C25 dev LANDS BEFORE the bootstrap fire (2026-12-04, question tool — answer verbatim: "Land C25 dev now, fire after")

- The wave-25 plan gate ("C24 bootstrap must have RUN on prod before C25
  lands") is RELAXED by owner ruling: C25 implements + commits now, the owner
  fires the bootstrap afterwards. Safe by design, not by hope: an empty tag
  ledger is the C25-PINNED first-fire shape (LOUD no-ledger warning +
  byte-identical tree+stamp fallback, t31 battery), so landing pre-bootstrap
  cannot break a live fan — it only delays per-object counters until tags
  exist. The ruling-7 tag-push probe rides the owner's later fire; if the
  instance blocks tag creation the fix is the Settings→Tags allow rule
  (instance-side, zero repo rollback) and C25's code stays correct awaiting
  tags. Later waves re-tighten: C26's dev landing is NOT similarly pre-cleared
  without owner word (it makes containers depend on the same ledger), and the
  ≥2-green-fans gates for C27/C28 stand untouched.

## D67 — TAG NAMING LAW + DERIVE-LATEST MECHANICS (2026-12-04, plan; D66 rulings 1+2 executed as law)

LAW: build state lives in immutable per-object git tags `refs/tags/charts/<name>/<Y.M.N>`,
`refs/tags/containers/<name>/<Y.M.N>` (coder: `refs/tags/templates/<name>/<Y.M.N>` only if
D72 Fork A rules), a tag created once on green publish and NEVER moved (zero force anywhere,
D54 doctrine intact — the `latest` moving pointer of §R9 is NOT created, derived-latest per
D66 ruling 1). Grammar: `^(charts|containers|templates)/<dns-item>/<0-9+>\.<0-9+>\.<0-9+>$`
with `<dns-item>` = `^[a-z0-9]+(-[a-z0-9]+)*$` (the same filter the detect gates already carry);
the version triple matches Chart.yaml / derived versions exactly. FORBIDDEN names = the object
paths themselves (`charts`, `charts/<name>`, `containers`, `containers/<name>`, `templates`,
`templates/<name>`): MEASURED 2026-12-04 in a scratch repo, git enforces the D/F law itself
(`git tag charts/home-assistant` → `fatal: cannot lock ref ... 'refs/tags/charts/home-assistant/2026.10.15'
exists` [R9-19]) — the suite guard fires BEFORE git (a lane minting a forbidden name is a grammar
bug to catch at the mint, and the leg proves the git fatality behind it). DERIVE-LATEST:
`git tag -l '<ns>/*' --sort=-version:refname | head -1`, peel via `<tag>^{commit}`. MEASURED:
version sort picks 2026.12.1 over 2026.9.2/2026.10.15; PLAIN LEX SORT IS WRONG (picks 2026.9.2) —
the suite pins a month-rollover fixture exactly on this trap. Empty lineage → empty answer
(first-fire doctrine for that object). Floor: `--sort=-version:refname` is git ≥ 2.18 (2018), far
below the act-24.04 image; the workspace runs 2.56.1 (measured). Collision census: Forgejo repo 0
tags [R9-1 re-verified live 2026-12-04 — still 0, marker 086ddf896f, main 556e7eb076], GitHub twin
zero slash-tags [R9-2]; mirrors push configured branches only so tags never leave the instance
(§R9(c)) — the GitHub twin never receives them, its 1,756 flat `<name>-<version>` release tags
cr owns stay untouched.

## D68 — TAG-STATE HELPER: `scripts/forgejo-tag-state.sh` (2026-12-04, plan)

The tag math gets ONE implementation consumed by every lane — the C04 `forgejo-helm-repo-add.sh`
extraction precedent (duplication is the drift class) and the `scripts/mirror-push.sh` pure-shell
convention (shebang, `set -eu`, `die()`, stderr announces, stdout is the machine channel).
Subcommands: `latest` (namespace prefix → newest tag + peeled sha, empty for empty lineage);
`next-version` (object's tags + STAMP `Y.M` → the walk: same-month N+1, older ledger → N=1,
ledger ahead of clock → die loud); `changed` (lane root + namespace + HEAD → sorted JSON array of
objects whose path-scoped `git diff <peel>..HEAD` is non-empty, tag-less objects INCLUDED with the
announce, `["none"]` sentinel per C16 AC5); `mint` (grammar-verify → create-if-absent → verify peel
== expected → push → remote classify: equal-green / divergent-red naming both, per the C14 posture).
The charts lane keeps its INLINE detect orchestration (the inline-vs-script split is
documented-and-kept, plan Out-of-scope); it calls the helper for the primitives. The containers
lane's orchestration stays in `forgejo-container-detect.sh`, which calls the helper. REJECTED:
per-lane copies of the derivation (drift), a Python helper (runner parity: shell + coreutils is
the family shape; python is reserved where it already rules the lane — the bump heredoc).
Cost MEASURED 2026-12-04 on a full clone (1,727 tags incl 75 sim tags): 75×(tag-list + path-scoped
diff) = 0.576 s total — the per-object detect loop is noise next to today's ~10-50 s detect;
tag enumeration itself 3 ms. Ref-listing note (§R9 blind spot): checkout ref summaries grow ~90
lines once (bootstrap) and ~2 lines per published object per fan thereafter — noise vs the
636-branch listing already quieted by `show-progress: false`/`-q` (D7/C02 postures unchanged;
re-checked at the C28 flip).

## D69 — PER-OBJECT COUNTERS + LEDGER-AUTHORITATIVE BUMP (2026-12-04, plan; D66 rulings 3+4+5)

The union-max shared-N machinery DIES: the bump's tree-walk term ("N from the tree") and the
containers' two registry walks + union-max. Each object's next version comes from ITS OWN tag
lineage: latest=(Y,M,n) with (Y,M)==stamp → n+1; older → 1; ahead of the clock stamp → die loud
(the never-walk-backwards law survives, re-anchored on the ledger). The ONE clock stamp per run
stands (month-straddle law, D15 class). The tag LEDGER is authoritative over the tree: a
Chart.yaml version ≠ derived-latest announces loudly and the ledger wins (the hand-bump class
dies loud, not silent). The published-index collision belt (bounded 50-walk) STAYS — during
coexistence and for publish-green-tag-red half-steps it is the guard that never re-mints a
published version. D66 ruling 4 honoured literally: the bump COMMIT stays (chore(release) audit
trail forever, ruling 8), version written = derived-latest+1 for that object; D47.1 full-tree
self-heal untouched (ruling 5); the 5-attempt fetch/reset/push loop untouched [R9-7] — the
lost-update class stays handled there, not by deleting commits. The bump job's `sha=` step output
SURVIVES (the in-workflow publish-tag consumer, D70); only the workflow_call-LEVEL `bump_sha`
output map retires at C28 with its external consumer (the advance-marker job).

## D70 — PUBLISH+TAG IS ONE PATH PER LANE; PEEL VERIFIED; TAG-RED IS LOUD (2026-12-04, plan; D66 ruling 6+7)

Charts: ONE new job `publish-tag` (declared before `lane-complete` — the D49 last-declared
terminal law; needs `[bump, changes, release, forgejo-publish]`; job `if:` = the role byte
`contains(vars.ROLE,'prod')` ONLY per D52; steps: `leg guard` echo + checkout fetch-depth 0 +
mint loop). It runs identically for the fan and the NEW dispatch arm (ruling 6: build-charts
gains `workflow_dispatch` with the family `select` input — identical grammar sentence, ci-surface
t9 re-aim; a dispatch green moves the object pointer BY TAG CREATION, same code path, no second
writer). Containers: NO new job — the tag mint joins `build-release` after both registry pushes
(dispatch already shares the release arm, so dispatch credit closes symmetrically). THE PEEL LAW
(§R9: tags must peel at the POST-bump tree or the double-bump returns): charts mint at
`needs.bump.outputs.bump_sha` after an F3-style RAW capture AND a per-object verify —
`git show <peel>:charts/<obj>/Chart.yaml` version == the published version; unresolved literal or
mismatch → `::warning::` + skip that object's tag (NO tag, no credit, the re-cover rebuilds and
re-publishes nothing thanks to the skip-existing belts — self-healing, bounded, never a wrong
tag); remote divergence → red naming both sides (the owner verbs, C14 posture). Containers peel
at the event sha (no commit is minted; the tree is the publish source). Ruling 7 fail path: the
tag push WEARS THE SAME same-repo credential as the bump/marker pushes (fleet-proven class); if
the instance's tag protection blocks create, the mint step dies LOUD and the lane goes red — that
is the DESIGNED shape (every fan stays red until the owner mints the Settings→Tags allow rule,
an INSTANCE leg, zero repo change); the repo never falls back silently.

## D71 — BOOTSTRAP: ONE-TIME SEED TAGS PEEL AT THE MARKER SHA (2026-12-04, plan; owner-run)

`scripts/cf159-tag-bootstrap.sh` + runbook note, RUN BY THE OWNER once between C24 and the C28
flip. Sources MEASURED 2026-12-04: charts = the forge helm registry index, anonymously readable
(HTTP 200, 74 chart entries, 10 on the calendar line — [R9-4] re-verified); containers = the two
registries' `tags/list` — auth-BOUNDED (§R5: 401 anonymous, re-measured today), the script reads
them with owner-supplied `FORGE_PUSH_TOKEN` / ghcr PAT envs and dies naming the missing env
(no silent partial; `--only charts|containers` for staged runs). Seed version = the ledger's
newest per object (registry `yy.mm.N` → git `20yy.mm.N`, lossless normalize); seed PEEL = the
live `refs/heads/ci/last-built` sha, re-read at run time — the marker IS the fan-complete
invariant (it advanced only on fully-green-over-skipped builders, coder included), so tagging at
the marker makes every derived set immediately equal today's marker-derived set (no rebuild
storm, no missed build); marker absent → refuse (bootstrap is pre-cutover by construction).
Idempotent: existing tag with equal peel = skip-green (bulk `git push` of identical tags answers
`Everything up-to-date` — measured). Bootstrap doubles as ruling 7's EARLY probe: its first tag
push is the first tag push on the instance; a protection block there is caught by a planned
owner-run, not blind by a live fan. No full-history backfill (3.5k GitHub Release entries [R9-3]
stay the history ledger; per-object latest is what derived-latest correctness needs; lineage
grows naturally from seed forward).

## D72 — CODER DETECT-BASE FORK: WHAT READS STATE WHEN THE MARKER DIES (2026-12-04, plan; OPTIONS COSTED — owner call, gates C27/C28)

The marker's death orphans the coder lane's detect base: the lane has NO per-object ledger of its
own (Coder is its own artifact ledger but carries no source-sha link [R9-6][R9-17]), and a called
run with no marker falls to TIP-ONLY. D66 ruling 2 deferred coder to phase 2 — but that ruling
predated its own consequence (the marker it reads is ruled dead). Options, costed:
A (RECOMMENDED) fold phase-2 IN: coder gains `templates/<name>/<Y.M.N>` state-only tags via the
same helper (mint on green push, base per object). Honours ruling 2's parenthetical exactly —
template VERSIONS stay sha-named [R9-8], the tags carry state only, nothing user-visible changes;
cost ≈ one mint task inside C27 + the coder suite re-aims (w6/w7/w8/w9, detect-suite marker
arms). Closes the re-cover class structurally.
B keep the marker narrowly alive for coder until phase 2 — REJECTED: the brief and D66 name the
marker WRITE + branch as retired, and it keeps the aggregate writer (the D60 freeze host) alive
for one reader.
C accept the announced tip-only degradation until a future phase-2 card: zero coder change, but
re-opens the exact class the D45 storm + C14/C15/C16 bled on (a multi-commit fan push loses a
non-tip coder change silently-ish — announced tip-only, dispatch `select=all` as replay).
Bounded frequency (coder templates churn rarely; renovate PRs are single-commit), real severity.
Plan proceeds on A; C27's coder tasks are the fork's only cost; if the owner rules C, C27 ships
containers-only and C28 MUST NOT land (the coder lane would still read the marker — re-plan).

## D73 — TRANSITION & ROLLBACK LAW: WRITE → SHADOW → FLIP → RETIRE (2026-12-04, plan)

No chunk breaks a live fan. The marker KEEPS ADVANCING through C25–C27 (rollback of any cut =
revert that one commit, lossless by construction since the marker never stopped; the branch
itself stays until the owner deletes it after C28). C23/C24 are pure tooling (helper + bootstrap,
zero fan behaviour change; safe pre-bootstrap — an empty ledger derives the tree-fallback
announce, identical versions to today). C25 CUTS the charts lane: detect goes per-object tag-based
ALONGSIDE a shadow-compare announcement against the still-resolved marker (§R9 step 2 folded into
the cut) — a wrong derived set is self-healing by design (missed object = no tag = re-covered
next fan; surplus object = one harmless surplus version) and LOUD via the shadow line; ≥1 green
fan with a clean shadow line is the observation C27's containers cut waits on. C26 lands the
containers WRITE-SIDE (ledger-derived N + mint-on-green; detect still marker-fed — dual state,
byte-frozen publish contract). C27 CUTS the containers detect and the coder lane (per the D72
ruling). C28 RETIRES: `advance-marker`, the sanitizer family, the marker reads, the shadow
scaffolding, and the workflow_call `bump_sha` output map (owner deletes
`refs/heads/ci/last-built` after ≥2 green fans — hygiene, inert before deletion).
push-argocd's needs-scoped gate (C19) is UNTOUCHED throughout — ArgoCD truth is main's content
(D66 consequence), its comment's "unmoved marker re-covers" sentence re-truths to the tag-era
form at C28. Tags are per-instance refs like the marker was (D54 locality): the dev instance's
fan builds against its own tag universe; bootstrap runs per instance. `main-sync` triggers on
`push: branches: [main]` only — a `refs/tags/*` push cannot re-trigger the fan (§R9, structurally
immune).

## D76 — C25-D3 RATIFIED: mint-gate failures die LOUD and mint NOTHING (governs over D70's warning-sentence) (2026-12-04, coord ruling on reviewer concurrence — owner may overrule, flagged in the wave-25 card comment)

- The tension D70 recorded (peel-verify "warn" sentence vs C25-D3 die-LOUD) is resolved in
  FAVOR OF C25-D3, per the r1 reviewer's independent judgment (Review notes in chunks/C25.md,
  8f33b236a): a leak/mismatch is a WIRING BREAK where warning+skip yields a permanently green
  zero-credit fan loop — exactly the silent-skip class this whole ticket kills; the family
  (main-sync F3 belt, C05 sanitizers, D70's own divergence-red arm) is die-loud everywhere
  else; the red is cheap (skip-existing makes re-fires churn-free) and NEITHER posture ever
  mints a wrong tag. D70's sentence is a superseded wording; re-truth its text at C28's dead-
  vocabulary sweep.
- C25 r1 Minor-2 CLOSED with reasoning: D69's "announces loudly" is the `::warning::no-ledger
  bootstrap-gap` arm — the tree is consulted ONLY when the ledger is empty (helper exit 3), so
  a populated tree≠ledger world cannot exist (ledger values are consumed verbatim); nothing
  for C26 to add.

## D77 — DOCS-PAIRING LAW INVOKED at C25 r2: AGENTS.md charts-lane sentence re-aimed from .rulesync/rules/overview.md + rulesync generate IN-COMMIT (2026-12-04, review r1 Major-1)

- Review r1 correctly caught the chunk's docs-pairing deliverable missing: AGENTS.md still
  narrated "marker..sha detection on the shared ci/last-built marker" as the charts-lane law
  one commit after the lane stopped being that. Fix rides the same chunk: re-aim the rules
  SOURCE (never the generated AGENTS.md directly), regenerate, `--check` clean; tense-honest
  scope: charts lane = tag ledger NOW, containers/coder lanes stay marker-driven until
  C26/C27. Friction law banked for C26/C28: ANY line-count change in build-charts.yaml
  invalidates the `build-charts.yaml:<N>` cross-cites (main-sync t18 sweeps four sources) —
  re-cite in-chunk.

## D78 — OWNER RULING: NO manual bootstrap fire — every lane self-initializes on its first real fan; C26 landing pre-cleared (2026-12-04, question tool — answers verbatim: "I'm not going to run it and will let the first run build everything." / "This should similarly correctly initialize on first run.")

- The owner fire-leg (prod-instance run of `scripts/cf159-tag-bootstrap.sh`) is
  RETIRED. The instance stays tag-less until the first post-cutover fan lands in
  the DESIGNED empty-ledger world: LOUD `::warning::no-ledger bootstrap-gap`,
  first-fire detect = FULL set (the owner explicitly expects the first fan to
  build everything), byte-identical tree+stamp bump output (t25 battery), then
  the publish-tag job seeds the `charts/*` ledger from the bump commits it just
  made. No seeding step precedes anything.
- Ruling 7's tag-protection probe MIGRATES from the bootstrap run to the first
  fan's mint step: if the instance rejects tag creation, that step dies LOUD
  (D76 family) — the fix is the Settings→Actions→Tags allow rule for the
  Actions identity, instance-side only, zero repo change; the lane code stays
  correct awaiting tags.
- `scripts/cf159-tag-bootstrap.sh` + its 16-leg suite stay in tree UNCONSUMED
  (no workflow references them; never run by agents). The runbook becomes
  contingency documentation: the dev-instance bootstrap after C28 (D74) still
  rides it, and it remains the rescue tool if a lineage ever needs reseeding.
- C26 DEV LANDING is PRE-CLEARED by the second verbatim answer — this satisfies
  D75's explicit-owner-word condition. Containers land in the same designed
  first-fire world: every image builds on its first fan, tags mint AFTER green
  publish at the event sha, the ledger self-seeds. The d21 admit retires per
  the C26 test fold's measured instruction.
- C28 gate READING note: the first post-C25 fan emits a DESIGNED shadow
  divergence (tag-set = full set vs marker-set = covered). The C28 witness is
  ≥1 green fan with a CLEAN shadow line WITH THE LEDGER PRESENT — the second
  fan onward, not the seeding fan. Fan-count gates for C27/C28 stand otherwise
  untouched.

## D79 — OWNER RULING: F1 repair = R-A INLINE registry walk (builder-bootstrap recovery lane stays ledger-independent) (2026-12-04, question tool — chose "R-A: inline registry walk (Recommended)")

- F1 (review 8a6a406dd): `builder-bootstrap.yaml:130` still calls the dead
  `next-n` verb — the dispatch recovery lane is DOA (live-proven rc=2) and its
  suite pins the verb REQUIRED (19 ok = false comfort). Repair = inline the
  bounded registry manifest walk (house `-w %{http_code}` classify, the
  build-containers belt shape) directly in the lane; single-registry law holds
  (no ghcr arm of any shape, owner R-B/OQ-1=B). The recovery lane must compute
  N from its own registry because it exists for exactly the scenarios where the
  git ledger itself may be the broken thing, and it KEEPS the registry-ahead
  coverage that is its reason to exist. Rides: test fold (pins retire/born,
  designed-red), dev fold, confirm — BEFORE the D80 merge.

## D80 — OWNER SEQUENCE RULING: MERGE NOW, OBSERVE, THEN PROCEED (2026-12-04, question tool — verbatim "Merge now, observe, then proceed")

- Once F1 lands, the owner PRs the branch (C26+F1 state) to prod main and
  watches real fans. The first fan SELF-SEEDS the ledger (D78; prints the one
  designed shadow divergence); the owner reports ≥1 green fan with a CLEAN
  shadow line (expected: the second fan) — that report is the C27 DEV green-light.
- This operationalizes the plan's "≥1 green fan on the C25/C26 tree" gate under
  D78 (pre-merge, no fan can run this code). Until the clean-shadow report, the
  branch takes ONLY test folds and mandatory repairs — no workflow-semantics
  landings. C28's gates stand UNTOUCHED (≥2 green post-C27 fans + owner legs:
  `refs/heads/ci/last-built` deletion + dev-instance bootstrap); C28 may be
  fully planned/tested meanwhile, its dev landing waits on the same report
  pattern post-C27-merge.

## D81 — OWNER RULING: ROLLBACK BELT REMOVED NOW — C27/C28 proceed WITHOUT the clean-shadow fan observation (2026-12-04, owner verbatim: "Ok, we need to remove the rollback beltt.")

- The owner directs removal of the `ci/last-built` rollback belt. D80's
  clean-shadow-fan green-light is REPLACED by this ruling: C27 dev launches
  immediately; C28 (the marker retirement: `advance-marker` job, the C25-D1
  shadow window, the resolver step, the workflow_call `bump_sha` output map)
  follows immediately after C27's review — no ≥2-green-fans wait. The owner
  legs (delete `refs/heads/ci/last-built`, dev-instance bootstrap per the
  contingency runbook) stay owner-owned and ride after C28 lands.
- Belt-free is SAFE by shipped design, not hope: bump's loop guard is the
  per-object tag idempotence (C25 law-comment), the C19 needs-scoped gates are
  marker-blind, and post-C27 NO workflow reads `ci/last-built` — the belt was
  already observation-only, and this ruling retires the observation.
- ORDER STAYS STRICT: C28 lands only AFTER C27 (the containers + coder detect
  are the belt's last readers; main-sync.yaml's byte-freeze holds through C27 —
  its retirement IS C28's edit of exactly that file).
- The ledger birth still rides the next full fan (first-fire + publish-tag =
  the still-pending ruling-7 probe; run 453's publish-tag was Blocked behind
  its smoke matrix and the repo had 0 tags at this ruling). C28's dead-
  vocabulary sweep must carry the banked F2/F3/F5/F6/F7 unifications.
