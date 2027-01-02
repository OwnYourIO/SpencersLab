# RESEARCH — AD-530 single-pass appset sync

> Written by `agent-research` rounds on this ticket's launch brief; storm method
> (survey → grounded interviews → contradiction map), live web research via
> `global-searxng` + direct upstream fetches (source files, issue tracker).
> Every claim below was read at the cited location on 2026-12-30; 3.6-era facts
> were verified against the `release-3.6` branch specifically, not `master`.

## R1 — ArgoCD 3.6 ApplicationSet propagation semantics

Round R1 (feeds chunk C02; answers plan risk R4 / plan Q9). Scope: upstream Argo CD
v3.6 (dev runs 3.6.6 [8]) ApplicationSet propagation/convergence signals.

### TL;DR

1. **3.6 ApplicationSet status has NO `observedGeneration` field at all** — it was merged
   upstream only on 2026-12-08 into master (post-3.6) [18]; the conditions'
   `lastTransitionTime` is only bumped on a *transition* (identical status/reason/message
   keeps the old timestamp) [2]. A poll keyed on "condition timestamp newer than my sync
   start" is therefore **provably unsound** for detecting a regeneration [2][3]. Q1: flaky.
2. `ResourcesUpToDate=True` means "this reconcile created/updated the Applications from the
   controller's (possibly stale) cached view" — not "children exist-and-converged": open bug
   #30848 shows all conditions green while a deleted child was not recreated for ~26 min,
   with `status.resources` itself stale [15]; #23985 shows `status.resources` empty until a
   resync even though the apps are Synced/Healthy [16]. Use conditions only as an *error gate*,
   never as a completion oracle [15][16][17].
3. Sync waves order resources **inside one Application sync** [13]; the Applications an
   ApplicationSet generates are NOT parent-application resources, so no parent-side
   wave/hook/`Wait` mechanism can order or await their creation [7][23][28] — and the one
   mechanism that does gate child *Applications* (classic app-of-apps waves on
   parent-rendered app objects) has an open regression since v3.3.9→v3.4.2 [23].
4. ApplicationSet progressive syncs (`spec.strategy: RollingSync`) are **Beta, not GA** in
   3.6 (banner "Beta since v3.3.0" [7]; GA-tracker #28927 still open [20]); 3.6 fixed a
   major out-of-order blocker but also *added an extra all-apps refresh hop* before
   progressing [8], and a roster of race bugs around the health barrier remains open [21][22].
5. Upstream's blessed convergence primitives are event-driven, not timeout-shrinking:
   an appset spec change requeues essentially immediately via the informer [3];
   `argocd.argoproj.io/application-set-refresh: "true"` forces a regeneration that
   **bypasses the repo-server revision cache** and is removed by the controller at the end of
   the reconcile — a built-in trigger *and* ack [9][11]; `argocd app sync` waits by default
   and `argocd app wait -l` is the documented CI-side waiter [14][27].

### Q1 — trustworthiness of appset `status.conditions` / `observedGeneration`

**Verdict: flaky for "complete-and-stable regeneration"; settled (as usable) for
"error signal".** Evidence, from the 3.6 sources themselves:

- **No `observedGeneration` in 3.6.** `ApplicationSetStatus` (release-3.6 types) carries only
  `conditions`, `applicationStatus` (progressive-sync per-app step state), `resources`,
  `resourcesCount`, `health` [2]; grepping the full 3.6 install manifest finds zero
  `observedGeneration` occurrences — for ApplicationSet *or* Application [1]. (Scout B's live
  read "observedGeneration absent in API reads", EXPLORE B.6, is the expected shape, not a
  dev-cluster quirk.) The fix — per-condition `observedGeneration` — merged to **master** on
  2026-12-08 (PR #30359, closing the 2023 naming/semantics complaint #12950 "ErrorOccurred is
  confusing…"), after an earlier attempt #28186 was closed unmerged [18]. So the signal C02
  would want does not exist in 3.6.x and arrives in whatever releases next (3.7 line).
- **Conditions are transition-tracked, not heartbeat-tracked.** `SetConditions` explicitly
  preserves the old condition (and its `lastTransitionTime`) when type/status/reason/message
  are unchanged [2]. On the steady AllAtOnce path the controller sets the *constant*
  `ResourcesUpToDate=True / reason=ApplicationSetUpToDate / message="All applications have
  been generated successfully"` at the end of every clean reconcile [3] — so after a spec
  change, an unchanged condition carries a *stale* timestamp; conversely a stale True from
  before the sync is indistinguishable from a fresh True after regeneration, because nothing
  resets conditions to Unknown on a spec edit (there is no generation to compare against).
  Polling "condition timestamp > sync start" can both hang (regeneration happened, condition
  textually identical) and pass falsely (stale True never flipped).
- **The condition can be green while the cluster is wrong.** #30848 (open, bug, Nov 2026):
  foreground-deleting an appset child was never repaired for ~26 minutes while the controller
  reconciled happily every 30 s and reported exactly
  `ErrorOccurred=False / ParametersGenerated=True / ResourcesUpToDate=True "All applications
  have been generated successfully"` — and `status.resources` still listed the deleted app,
  Synced/Progressing, ~10 min after deletion; only a controller pod restart fixed it (stale
  informer/tree cache; a follow-up of #17312 whose 3.5-era fix #28645 doesn't cover this
  case) [15]. #23985 (open, `version:3.0`): `status.resources` stays *empty* from first
  create until a manual resync despite the apps being Synced/Healthy — conditions included
  [16]. #23799 (open): child-resource health not refreshed, only Application health [17].
  Additionally `status.resources` is truncated at
  `applicationsetcontroller.status.max.resources.count` (default 5000) while
  `resourcesCount` may be higher [26] — a membership oracle with a documented hole.
- **Message strings churn across versions.** `ParametersGenerated`'s success message was
  changed on master in Oct 2026 (PR #30438 fixing #30405 "ApplicationSet messages are
  inconsistent") [19]; 3.6 says "All parameters have been generated successfully", the
  upgrade text shows the 2023 wording was "Successfully generated parameters for all
  Applications" [19]. Never key a poll on message text.
- **What the appset controller watches (latency model).** Reconcile is enqueued immediately
  on appset spec/label/finalizer changes and on *newly added* refresh annotation; a child
  Application update requeues the parent **only if its spec/labels/annotations/finalizers
  changed** — child *status* churn (ReconciledAt etc.) is deliberately ignored unless
  progressive syncs are enabled [3]. The end-of-reconcile requeue comes from
  `getMinRequeueAfter` (generator-driven; git generator = `requeueAfterSeconds` else
  `applicationsetcontroller.requeue.after`, **default 3m, min 1s**) [3][4][5][26]; a 3m
  fallback also applies on validation errors (`ReconcileRequeueOnValidationError = 3m`) [3].
  So: spec-change propagation is event-driven (sub-second to seconds), git-*content*
  discovery is worst-case 3-minute-poll-bound [4][5][9], and a 3m re-reconcile is the
  bounded-staleness backstop that also self-heals missed events (see #30848 for when even
  that can be stale).

**What to poll instead / additionally** (synthesis of the above; no single upstream
recipe exists — see Q4): (a) trigger certainty via the refresh annotation and treat *its
removal* as "a reconcile completed" [9][11][3]; (b) ground truth per child: list
`Application`s owned by the appset (ownerReference to the ApplicationSet kind/name is set on
generated apps — the controller's own index function keys on it [3]) and compare to the
expected roster; (c) freshness per child: `Application.status.reconciledAt` ("reconciled
using the latest git version") — and note `status.observedAt` is **deprecated in 3.6, "the
controller no longer updates [it]"** [1]; (d) use `ErrorOccurred=True` /
`ResourcesUpToDate=False` only as fail-fast gates (they are also what the built-in
ApplicationSet health check reads: `ResourcesUpToDate=True → Healthy`, no conditions →
perpetual `Progressing` [6]). The knobs: `applicationsetcontroller.requeue.after` (1s–1y,
default 3m) bounds worst-case regeneration latency for git-driven sets [4][26]; it is a
staleness cap, not a latency dial — latency on the AD-530 chain comes free from the informer
[3].

### Q2 — application-level sync propagation (app-of-apps, waves, hooks, hydrate)

**Verdict: mechanisms settled; the ordering story upstream is flaky-in-practice; source
hydrator is a non-factor for this ticket.**

- **Waves are intra-Application.** A sync operation applies an Application's resources wave
  by wave, waiting for each wave's resources to become Synced+Healthy before the next
  [13]. The ApplicationSet *CR itself* is a parent resource and can be wave-gated; the
  Applications the appset controller creates afterwards are owned by the appset and are not
  part of any parent sync operation — nothing in the parent's sync (waves, `Wait` sync
  option, PostSync hooks) can order their creation or await their convergence [7][23][28].
  The feature request to make a parent "Application" wait on appset children (#12444, open
  since 2023) is still open [23]; maintainer-adjacent guidance says so plainly:
  "ApplicationSets fix the toil, not the ordering" [28].
- **Classic app-of-apps waves (parent renders child Application objects directly) do gate
  on child health** — Application has built-in aggregated health (no lua; native — the
  `resource_customizations/argoproj.io/Application` dir ships only *actions* in 3.6 [1]) —
  **but this is the flakiest part of the 3.x story**: #27917 (open, bug, May 2026) reports a
  regression across v3.3.9→v3.4.2 where the parent starts higher-wave child syncs while
  lower-wave children are still Progressing [23]; #29649 (open) asks the *docs* to warn that
  wave ordering races stale child status; #5585 has asked for working app→app dependency
  ordering since 2021 [23]; #30531 (open, 2026-10) notes the 2 s inter-wave delay
  (`controller.sync.wave.delay.seconds`, default 2 / `ARGOCD_SYNC_WAVE_DELAY` [26][13])
  sleeps on an operation processor — waves add latency, they don't remove it [23].
- **`syncPolicy.syncOptions`** relevant to a fan-out: `Wait=true` (+`timeout`) makes a sync
  operation itself wait for resource health (per-application only); `Prune`, `Validate` and
  the confirm-variants (`Prune=confirm`) change what a sync does, not what it awaits;
  nothing appset-crossing exists. (Wave/wait semantics as above [13][27].)
- **Hooks:** PreSync/Sync/PostSync/PreDelete/PostDelete run *inside* one app's operation
  [13]. There is no hook that fires "after my appset's children converged"; the appset docs
  explicitly steer staged behaviour into progressive syncs or in-app hooks only [7].
- **`argocd.argoproj.io/hydrate` / `spec.sourceHydrator` in 3.6**: this is the (beta since
  v3.5.0, disabled-by-default, commit-server-requiring) *rendered-manifest pattern*, entirely
  separate from multi-source `valuesObject` apps [12]. It **cannot apply to this ticket's
  chain at all**: sourceHydrator is an Application *spec* feature, ApplicationSets don't
  support it (open feature request #24578 [25]), and `hydrator.enabled` is off unless someone
  flips it plus restarts [26][12]. When it IS on, it does add reconcile hops with real
  timing knobs: hydration is re-checked on app refresh / dry-source webhook, and a failed
  hydration waits ~`ARGOCD_RECONCILIATION_TIMEOUT` (default **120 s**) before the automatic
  retry, bypassable with `--refresh`/`--hard-refresh` (which set the `hydrate` annotation,
  `normal`/`hard`, consumed-and-removed with a companion `hydrate-timestamp` so queued
  requests aren't dropped) [12][11]. The 3.6 `argocd app wait` CLI even has a dedicated
  `--hydrated` flag [14]. For AD-530: the root-app `valuesObject` churn in B.2 is an
  ApplicationSet-controller rewrite (the inlined blob), *not* hydration — no extra
  hydrator hops exist or must be waited for; C01 kills the hop outright.

### Q3 — progressive syncs for ApplicationSets in 3.6.6

**Verdict: settled — Beta (not GA), opt-in, orders child *sync* staging around an appset;
do not adopt in C02; also adds an extra refresh hop in 3.6 itself.**

- Maturity: the 3.6 docs page opens "Beta Feature (Since v3.3.0) … generally considered
  stable, but there may be unhandled edge cases" [7]; it must be explicitly enabled
  (`--enable-progressive-syncs` / `ARGOCD_APPLICATIONSET_CONTROLLER_ENABLE_PROGRESSIVE_SYNCS`
  / `applicationsetcontroller.enable.progressive.syncs`) [7][26]; the GA-promotion umbrella
  issue #28927 is **open** as of this research, itself crediting "out-of-order sync blocker
  resolved in #27467 for v3.6" [20].
- What it orders: the *ApplicationSet controller's* create/update (and delete, via
  `deletionOrder: Reverse`) of its generated Applications, grouped by child labels
  (`rollingSync.steps`, `maxUpdate`), gated on every app in a step reaching Healthy; syncs
  are triggered as if the user clicked Sync (respects sync windows; preserves per-app retry
  policy); it **forces auto-sync off** on all generated Applications and logs warnings for
  automated children; apps matching no step are *never* synced; invalid `maxUpdate` yields
  an `InvalidRolloutConfig` condition [7]. So it orders appset→app *update/sync staging*,
  and by construction it does not touch repo→appset apply, non-matching apps, or
  cross-appset ordering [7][28].
- Known interaction issues around 3.6 (all open unless noted): the health barrier itself is
  racy — #31130 (marks an app Healthy while its sync operation is still Running, hooks
  ignored), #29410 (step completion evaluated against stale app status, TOCTOU), #29347
  (out-of-order when app refreshes land out of order); revision/membership holes — #29840
  (misses mutable-HEAD revision change, app OutOfSync while appset records it Healthy),
  #30556 (app modified mid-Progressing stuck OutOfSync, blocks later steps), #30376
  (spec-only changes marked Healthy without syncing), #29240 ("progressive sync stopped
  syncing" since v3.5.1), #29307 (syncs despite a denying sync window), #16881
  (`maxUpdate` not respected), #13331 (deleted apps linger in
  `status.applicationStatus`), #28515 (deleting-apps reconcile loop); plus #31568 (Dec 2026:
  `InvalidRolloutConfig` condition can be lost or land on the wrong ApplicationSet) [22].
  A formal-verification campaign by a longtime contributor (#31585, Dec 2026) reproduced and
  root-caused several of these (28 issues analysed, 18 reproduced, full diagnosis on 20 —
  "Maintainer agrees: 0, Fix merged: 0" on the new findings) [21].
- 3.6-specific behavioural change to know: to fix stale-data decisions, **3.6 made
  progressive syncs add the refresh annotation to ALL owned Applications and wait for every
  app to finish reconciling before any step progresses** — the upgrade notes warn this
  *delays* step progression for large sets [8]. I.e. upstream's own convergence fix is a
  wait-for-all-refresh barrier: exactly the hop C02 wants to make deterministic, but paid for
  cluster-wide when enabled.

### Q4 — blessed "sync once, wait, sweep" pattern + timing knobs

**Verdict: settled as a primitives-stack; no single upstream end-to-end recipe for an
external orchestrator.**

- **Refresh-vs-reconcile timing map (3.6 defaults, all documented):**
  - Application repo/Git polling: `timeout.reconciliation`, FAQ: "Argo CD checks (polls) Git
    every 3 minutes… 120 seconds + up to 60 seconds of jitter"; `0` disables polling
    (webhooks/manual refresh only — FAQ explicitly discourages 0; pairs with
    `timeout.reconciliation.jitter` and `ARGOCD_DEFAULT_CACHE_EXPIRATION`) [10]. Dev's live
    120s+60s read (EXPLORE B.5) equals the documented default, no special config.
  - ApplicationSet git-content polling: 3m default (`applicationsetcontroller.requeue.after`,
    min 1s) [4][26], per-set `generators[].git.requeueAfterSeconds` [5][9]; **a 3.6
    interlock**: the git generator reads through the repo-server revision cache, so if that
    cache outlives the git poll interval, new files may not appear until it expires [9].
  - Immediate, cache-free triggers: appset refresh annotation — "triggers an ApplicationSet
    refresh… forces the Git provider to resolve Git references directly, **bypassing the
    Revision Cache**. The ApplicationSet controller removes this annotation after
    reconciliation" [9][11]; per-app `argocd.argoproj.io/refresh: hard` (invalidates manifest
    + target-cluster caches; consumed, with `refresh-timestamp` guarding dropped requests)
    [11]; `argocd app sync` performs the refresh as part of the operation and **waits for the
    sync to finish unless `--async`** [27]; webhooks: the API server webhook refreshes
    affected Applications; the ApplicationSet controller runs its **own** webhook service
    (`/api/webhook`, separate Ingress needed) — dev already has the :7000 receiver per
    EXPLORE B.5 [9][10].
  - Sync-operation pacing: waves wait per-wave Synced+Healthy inside an app, 2 s inter-wave
    delay knob [13][26]; workqueue rate-limiter dials under heavy fan-out:
    `applicationsetcontroller.wq.bucket.size/qps/basedelay.ns/maxdelay.ns/backoff.factor`
    [26].
- **Closest thing to a blessed waiter pattern:** `argocd app wait [APP…] / -l selector
  [--sync] [--health] [--hydrated] [--operation] [--timeout N]` — the CLI reference literally
  demonstrates the app-of-apps use case by label selector (`-l
  app.kubernetes.io/instance=my-app`) [14]. For appset children this requires the appset
  template to stamp a stable label on generated Applications (the instance-label trick applies
  to parent-*rendered* children, not appset-created ones, since generated apps carry their own
  tracking labels [3][14]); alternatively watch the `Application` objects via the K8s API
  keyed on the appset ownerReference [3].
- **No upstream docs claim an appset-level "wait until regeneration settles" command/field
  exists in 3.6** — not in `argocd appset` CLI usage, not in the appset docs surface
  [7][9][11][14][26][27]; community material consistently routes people to progressive
  syncs, in-app waves, or CI-side polling/waiters [23][28]. The tens-of-seconds target is
  therefore reachable on the event chain (sync-apply → informer → appset reconcile → child
  spec change → app-controller refresh; seconds each [3]), NOT by shrinking the 120s/3m
  reconcilers — those are only the backstops for missed events, and the documented failure
  mode at low `timeout.reconciliation` values is exactly why [10].

### Contradictions and how they were weighed

- *Docs/UI "all applications have been generated successfully" vs #30848's green-conditions
  while a child stayed deleted 26 min* [3][15]: code+issue over marketing — the condition is
  the controller's assertion about its **cached** generation pass. Weighted to the tracker.
- *K8s-convention expectation of `observedGeneration` vs its total absence in 3.6* [1][18]:
  resolved by direct CRD inspection; the operator-CRD docs that show it (e.g. nine.ch)
  describe their own wrapper or post-3.6 upstream.
- *"Beta = generally considered stable" vs a dozen open race bugs incl. TLA+ confirmations*
  [7][21][22]: the GA tracker #28927 is upstream's own admission the list isn't done; treated
  as not-production-trustworthy for C02's purpose.
- *Wave ordering "works" (tutorials, older behavior) vs #27917 regression* [13][23]: both are
  true at different versions; no upstream fix is merged as of this writing, so the
  cross-application ordering path is version-flaky, matching the plan's D2 rejection of
  waves.

### Implications for C02

1. **Drop any reliance on condition *timestamps* as the regeneration event.** R4's "observable
   trio" survives, but the "status.conditions timestamped regen" leg is unsound on 3.6
   [2][3]: a regeneration after a spec change may leave `ResourcesUpToDate` byte-identical
   (same True/message/reason, old timestamp). Key the poll instead on: appset refresh-annotation
   *consumption* (added by the poller, removed on reconcile-completion [9][11][3]) + child-list
   equality + per-child `status.reconciledAt`/spec stability [1].
2. **The refresh-annotation handshake is the strongest upstream-blessed lever** — it converts
   the poll from "guess when regeneration settled" to "wait until the controller consumed its
   own ack", *and* bypasses the revision-cache interlock. Cost: C02's poller needs a
   metadata-patch write channel on ApplicationSets (kubectl/API), which no agent tier holds;
   the fan-out (CI/human-executed) does. Worth calling out in the C02 design note as the
   deterministic path, with plain child-roster polling as the read-only fallback.
3. **Do NOT use `status.resources` (or `resourcesCount`) as the child roster oracle** —
   documented empty-initially [16], stale-under-cache-failure [15], health-lag [17], and
   5000-item truncation [26]. List `Application` objects by ownerReference → appset (the
   controller keys its own index on exactly that [3]) or by a template label the base appset
   already stamps.
4. **Keep the bounded settle fallback and the attempt-ALL/last-pass-verdict sweep, and keep
   a second stabilizing read of the roster before the child sweep**: #30473 documents a
   non-atomic window (new generator data × old template) inside one commit that can transiently
   prune roster entries — a single membership read right after regeneration can observe that
   intermediate set; "two equal consecutive roster reads" is the cheap guard [24]. This also
   strengthens the Q2 owner-ask (keep `--passes ≥ 2` on prod lanes until signed off): with
   C01 the second pass is cheap, and no upstream signal makes a single pass provably enough.
5. **Progressive syncs: confirmed not-the-answer** (D2's rejection now has citations) — beta
   + open races + auto-sync conflict with the repo's no-automated posture (it force-disables
   auto-sync and triggers syncs itself, which collides with the fan-out's ownership of child
   syncs [7][20][22]), plus a 3.6-added all-apps refresh barrier that *adds* latency instead of
   replacing the poll [8].
6. **Hydration is a red herring for this ticket** — off by default, appset-incompatible
   [12][25][26]; no extra hops to design around; C01's root-self-update removal stays the
   right kill for the third sync pass.
7. **Revisit on the 3.7 line**: per-condition `observedGeneration` (merged 2026-12-08, master)
   will make generation-lag polling sound on ApplicationSets and should replace the
   refresh-annotation trick then; also track the GA tracker #28927 before ever reconsidering
   RollingSync [18][20].
8. **Latency budget**: the chain "root sync applies appset → appset reconcile → child spec
   update → child refresh (spec-change event, not the 120 s poll) → sweep syncs" is
   seconds-class end to end *given* the event chain; the 3m `requeue.after` and 120 s
   `timeout.reconciliation` defaults are backstops for missed events, not the path — so C02's
   tens-of-seconds acceptance is consistent with upstream behavior and needs no timeout
   surgery [3][4][10].

### Open questions (for coord)

- Does the fan-out's service account already hold patch rights on ApplicationSets (needed for
  the refresh-annotation handshake, implication #2)? If not, C02 ships roster-equality polling
  only — acceptance unchanged, determinism one notch lower.
- #30848 (and the TLA+ batch) are unfixed at 3.6.6: if a future read-back on dev ever shows
  "appset green, child missing", it is a known upstream bug class — the correct answer is the
  annotation handshake or a controller restart, not more polling; worth one line in C06's
  rollout checklist.

### Sources (all read at the cited location, 2026-12-30)

1. Argo CD 3.6 install manifest (ApplicationSet + Application CRD schemas; no
   `observedGeneration` anywhere; Application `status.reconciledAt`, deprecated `status.observedAt`;
   `summary.isAppOfApps`) — github.com/argoproj/argo-cd/blob/release-3.6/manifests/install.yaml
2. `ApplicationSetStatus` + conditions + `SetConditions` — github.com/argoproj/argo-cd/blob/release-3.6/pkg/apis/application/v1alpha1/applicationset_types.go
3. ApplicationSet reconciler (condition writes, refresh-annotation removal, watch predicates,
   appControllerIndexer ownerReference, 3m validation requeue) — github.com/argoproj/argo-cd/blob/release-3.6/applicationset/controllers/applicationset_controller.go
4. Generators shared interface (`DefaultRequeueAfter = 3m`, `ARGOCD_APPLICATIONSET_CONTROLLER_REQUEUE_AFTER` 1s–1y) — github.com/argoproj/argo-cd/blob/release-3.6/applicationset/generators/interface.go
5. Git generator `GetRequeueAfter` — github.com/argoproj/argo-cd/blob/release-3.6/applicationset/generators/git.go
6. Built-in ApplicationSet health check (conditions→health mapping, no-conditions→Progressing) — github.com/argoproj/argo-cd/blob/release-3.6/resource_customizations/argoproj.io/ApplicationSet/health.lua
7. Progressive Syncs docs (Beta since v3.3.0; enable keys; steps/maxUpdate semantics; force-autosync-off; unmatched apps) — argo-cd.readthedocs.io/en/stable/operator-manual/applicationset/Progressive-Syncs/ (identical banner in release-3.6 `docs/operator-manual/applicationset/Progressive-Syncs.md`)
8. v3.5→v3.6 upgrade notes (all-apps refresh barrier before step progression; Helm 4.3.3 at 3.6.6) — github.com/argoproj/argo-cd/blob/release-3.6/docs/operator-manual/upgrading/3.5-3.6.md
9. Git generator docs (3-minute poll, `requeueAfterSeconds`, revision-cache interlock, refresh annotation bypass + removal, appset webhook service/Ingress) — argo-cd.readthedocs.io/en/stable/operator-manual/applicationset/Generators-Git/
10. FAQ (release-3.6 `docs/faq.md`: git polling 120s+jitter60s default, disable-with-0 caveats, hard-refresh over cached errors) — github.com/argoproj/argo-cd/blob/release-3.6/docs/faq.md
11. Annotations & labels (application-set-refresh; refresh/refresh-timestamp, hard; hydrate/hydrate-timestamp normal|hard) — argo-cd.readthedocs.io/en/stable/user-guide/annotations-and-labels/
12. Source Hydrator docs (Beta since v3.5.0, disabled by default, commit server, 120s retry cooldown, refresh bypass) — argo-cd.readthedocs.io/en/stable/user-guide/source-hydrator/
13. Sync Phases and Waves (within-app ordering; waves wait Synced+Healthy; 2s wave delay `ARGOCD_SYNC_WAVE_DELAY`; prune order reversed) — argo-cd.readthedocs.io/en/stable/user-guide/sync-waves/
14. `argocd app wait` CLI reference (default synced+healthy; `-l` app-of-apps example; `--hydrated`, `--timeout`) — argo-cd.readthedocs.io/en/stable/user-guide/commands/argocd_app_wait/
15. issue #30848 (open): stale tree cache; healthy conditions + stale `status.resources` while child not recreated — github.com/argoproj/argo-cd/issues/30848
16. issue #23985 (open, version:3.0): `status.resources` empty until resync — github.com/argoproj/argo-cd/issues/23985
17. issue #23799 (open): child-resource health not refreshed — github.com/argoproj/argo-cd/issues/23799
18. PR #30359 (MERGED to master 2026-12-08, per-condition observedGeneration) + PR #28186 (closed unmerged) + issue #12950 (closed by #30359) — github.com/argoproj/argo-cd/pull/30359, /pull/28186, /issues/12950
19. PR #30438 (merged 2026-10-28, ParametersGenerated message consistency) + issue #30405 — github.com/argoproj/argo-cd/pull/30438, /issues/30405
20. issue #28927 (open): "Promote Progressive Sync to Stable"; #27467 out-of-order blocker fixed for v3.6 — github.com/argoproj/argo-cd/issues/28927
21. issue #31585 (open, alexec): TLA+/Lean-4 diagnosis campaign — 28 issues analysed, 18 reproduced, RollingSync + cache races confirmed, no merged fixes — github.com/argoproj/argo-cd/issues/31585
22. RollingSync open bug roster: #31130, #29410, #30556, #29840, #31568, #29240, #30376, #16881, #29307, #13331, #28515, #29347 (+ fix PRs #30749, #30945, #29439, #31405 all open) — github.com/argoproj/argo-cd/issues
23. App-of-apps ordering: #27917 (open, wave regression v3.3.9→v3.4.2), #29649 (open, docs guard), #5585 (open since 2021), #30531 (open), #12444 (open) — github.com/argoproj/argo-cd/issues
24. issue #30473 (open): appset template × git-generator data non-atomic on one commit; transient prune — "working as designed" — github.com/argoproj/argo-cd/issues/30473
25. issue #24578 (open): Source Hydrator for ApplicationSets (unsupported) — github.com/argoproj/argo-cd/issues/24578
26. `argocd-cmd-params-cm.yaml` example (applicationsetcontroller.requeue.after "3m"; status.max.resources.count 5000; wq.* limiter keys; controller.sync.wave.delay.seconds 2; hydrator.enabled beta default false; enable.progressive.syncs) — argo-cd.readthedocs.io/en/stable/operator-manual/argocd-cmd-params-cm-yaml/
27. `argocd app sync` CLI reference (waits unless `--async`; `--retry-refresh`) — github.com/argoproj/argo-cd/blob/release-3.6/docs/user-guide/commands/argocd_app_sync.md
28. Akuity (Argo maintainers' company) "Application Dependencies: 4 Patterns" — "ApplicationSets fix the toil, not the ordering" — akuity.io/blog/application-dependencies-with-argo-cd
29. ApplicationSet Controlling-Resource-Modification docs (policies, ignoreApplicationDifferences — adjacent, not needed by C02) — github.com/argoproj/argo-cd/blob/release-3.6/docs/operator-manual/applicationset/Controlling-Resource-Modification.md
