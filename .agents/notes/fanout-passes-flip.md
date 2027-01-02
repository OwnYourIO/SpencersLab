# Fan-out `--passes` fleet flip — owner sign-off runbook (AD-530 C06)

AD-530 ships this procedure and does NOT execute it: the push-path fleet default
stays `--passes 3` until the owner signs off the flip (DECISIONS D14/H2 — no
Argo CD 3.6 signal makes a single pass provably enough, RESEARCH R1 impl #4).
What landed: C02's post-root-sync convergence poll, fleet-wide, and C01's
de-inline as a pilot (owner directive H12, 2026-12-30) EXTENDED by owner
directive H13 (2027-01-01) to a **TRIO — `services/dev`, `services/gpu` and
`services/grow`** carry `values: {}` (AD-530 C07); the other eight category
appsets keep the legacy inline blob on purpose until AD-542's rollout (§2's
step 2). Nothing here enables automated sync on any cluster: the fan-out stays
the only caller (`services.<cat>.selfHeal` untouched, cf-139 OQ1).

## 1. The flip is one line

`.forgejo/workflows/push-argocd.yaml`, inside the `sync-fanout` fan-out step's
passes resolution (line 200 at the time of writing):

```sh
PASSES=3        # → PASSES=1
```

Both invocation arms (the whole-fleet call and the `select` list call) thread
`--passes "$PASSES"`, so that one default governs every called and pushed fire
— `main-sync.yaml`'s two sync call jobs (`push-argocd` early,
`push-argocd-release` late) reach it as the callee's own default.

- **Plan-wording correction (dated 2026-12-30).** The plan and the chunk text
  name "`--passes 3 → 1` at `push-argocd.yaml:190,:237`". Those were the two
  literal call sites BEFORE C02; C02 replaced them with `"$PASSES"` precisely
  so the flip has one site, and its own suite leg bans a numeric
  `--passes N` at an invocation. Read the line from the current file, never
  from the plan.
- The `workflow_dispatch` `passes` input keeps `default: '3'` unless the owner
  also wants a manual fire to fan 1 by default. On a dispatch Forgejo fills the
  declared default, so after the flip a **blank** dispatch still fans 3 while
  the pushed path fans 1: state the number in the input instead of trusting
  the blank.
- `scripts/argocd-fanout.py` keeps its own `--passes` default of 3 (pinned by
  `tests/argocd-fanout/behavior.sh` t17). The flip is a workflow-default move,
  not a script-semantics move — a local fire that omits the flag is unchanged.
- **Revert:** one line back to `PASSES=3`. No cluster state depends on the
  value: every fire is a plain non-force `prune=false` sync sequence and the
  sweep is SHA-agnostic, so the next fire at either value covers it.

## 2. Preconditions (all four recorded before the flip PR)

1. **The dev pilot proof is green** — C02 AC5, owner/human-executed POST-merge
   (D13: nothing on dev auto-syncs, and the umbrella templates reach dev only
   through main via the owner's mirror-sync). Fire at `--passes 1` with
   `select: dev` and read §4 back; record the run in the flip PR. Since C07
   (H13) dev, gpu and grow are the categories whose chain this proof can
   satisfy once their own post-merge read-backs land; the remaining eight ride
   AD-542.
2. **The fleet de-inline has ROLLED OUT** (owner directive H12 re-order: dev
   proof → rollout → flip). The rollout is card **AD-542** (`8areEsWTqcoDxizZe`,
   Inbox at the time of writing, filed as AD-530's follow-up): per-category PRs,
   sequenced by risk, each carrying that appset's de-inline, its home-class
   exceptions, its pinned-suite re-homes and its own live read-back. It is DONE
   when the blob census reads zero hits FLEET-WIDE — `grep -rn 'index $ "Values"'
   services/*/prod/templates/appset.yaml` naming no file — and that census, not
   the dev pilot, is what makes this flip's precondition true. Until then the
   obvious claim is false: the eight root apps still rewrite their own `valuesObject`
   after each root sync, so a single pass leaves them OutOfSync against the
   revision they just applied and their children chase a later pass.
   `converged=true` on those targets is a ROSTER statement, not a chain
   statement — see §4's group split. A flip before the rollout therefore buys
   one-round verdicts over a fleet that structurally needs three.
3. **The owner ruling.** This file is the ask; the flip PR is the answer. No
   agent lane opens it (H2).
4. **The suite re-home rides the same PR** — the legs that pin the default on
   purpose are the tripwire, listed below.

The flip PR must also re-home the legs that pin the default on purpose — they
are the tripwire, not an obstacle:
`tests/services/forgejo-push-argocd.sh` a10 static (exactly one literal
`PASSES=3`) and its executed lanes (blank/called → 3, out-of-range → 3, leaked
literal → 3), plus the dispatch-input leg that pins `default: '3'` and the
description wording; and `tests/notes/argocd-fanout-runbook.sh` r1, which pins
this runbook's §4 invocation quote byte-equal to the landed workflow line (its
`--passes "$PASSES"` re-pin landed with AD-530 C06 — a default-wording change
in the workflow moves that quote too). A flip that edits the workflow without
moving them reddens CI: the fleet default changes *and* re-pins in one change,
never silently.

## 3. Where to fire `passes: 1` today (no flip needed)

Three routes, all live since C02:

- **Dispatch on the fan itself**: Actions → `push-argocd` → Run workflow, with
  `passes: 1` and `select` blank (the whole delivered fleet) or a cluster name
  (`select: dev`). The list arm threads the same `PASSES`, so a single-target
  rehearsal touches nothing else. This is the route the dev proof uses.
- **Local human fire against one cluster**: source the pair keys as in the
  cf-139 runbook §2.3 (`.agents/notes/2026-11-17-argocd-sync-fanout.md` —
  values never on a command line), then
  `python3 scripts/argocd-fanout.py --config scripts/argocd-fanout.json --ref refs/heads/main --passes 1`.
  Discovery enforces the pair law, so an environment carrying only `dev`'s pair
  cannot quietly fan the fleet.
- **`--dry-run` is not one of the proof routes**: it opens zero POSTs and
  therefore has no convergence semantics. It proves reachability and
  eligibility only.

With `--passes 1` the single round IS the verdict round: any target that ends
failed or unexplained-skipped reddens the run (owner ruling 2026-12-10), and
there is no later pass to converge the trouble away. That is the honest meaning
of the flip — the fleet accepts one-round verdicts.

## 4. What the AC5 dev read-back looks like

One converge line per polled target, before its audit line:

```
converge target=dev lane=roster converged=true ack=unavailable(HTTP 404) roster=match missing=none reads=2
```

(The `ack` reason string is whatever the refusal answers: a gateway/RBAC refusal
prints `unavailable(<reason>)` — 404 and 403 both land there, and 404 is the
expected answer on today's dev (§5) — while a root with no managed ApplicationSet
prints the BARE `ack=no-appsets`, no wrapper. Grepping
`ack=unavailable(no-appsets)` finds nothing.)

- **`converged=true` on every target the fire drives — and what it does NOT
  claim per group (H12; group set moved to the trio by C07/H13 on 2027-01-01).** A
  `converged=false` line does NOT fail the run — the
  poll is capped by `settle_seconds` (roster `10.0`) and fails OPEN to the sweep,
  so the verdict can read GREEN while the completion signal never appeared. For
  the flip proof, read the falses: they mean the pass-1 evidence is the sweep's
  own sync results rather than convergence. And read the trues by group: on the
  de-inlined pilots (dev, gpu, grow) a true line means the chain finished in one
  pass; on a legacy blob-carrying category it only means the child roster matched
  twice —
  the root app is still free to rewrite itself afterwards, which is exactly what
  the extra passes exist to catch.
- `lane=roster` with `roster=match missing=none` on **`reads=2`**: the
  ownerRef-keyed child list equalled the roster parsed from the checkout
  (`charts/base/values.yaml`'s cluster-wide defaults merged UNDER the
  category's `charts:` map, `enabled:` gate mirrored) on two consecutive equal
  reads. `missing=<names>` names the children the appset had not generated at
  the cap. A larger `reads` is the poll waiting inside the cap.
- `lane=ack` + `ack=consumed` is the strongest single-pass evidence — the
  controller removed the refresh annotation, i.e. it finished a reconcile that
  bypassed the repo-server revision cache. Expect `lane=roster` instead on
  today's dev (§5). `lane=settle` means no signal was observable at all for
  that target (fixed-settle fallback lane, `roster=unavailable`).
- Conditions never appear in this verdict: `ResourcesUpToDate`/`ErrorOccurred`
  are error gates only. A green condition is not a completion signal, and
  `status.resources` / `resourcesCount` are not oracles (upstream #23985,
  #30848, count truncation).
- The run closes with `fan-out summary: targets=N ok=N skipped=N failed=N
  disabled=N passes=1 verdict=GREEN`, and each target's audit line reads
  `root <phase>, <n> children synced`.
- **The B.2 absence check, run per group.** Read the root Application's
  `status.history` after the fire (`readonly-dev-kubernetes`) and confirm NO two
  adjacent entries carry the SAME source revision id. On the de-inlined pilots
  (dev, and gpu/grow once C07 merges) that absence is the flip's mechanism
  evidence — the pre-rollout same-revision pairs (dev: `status.history` ids
  144/145 at `c08bda1`, 151/152 at `d6ede7ed`; gpu/grow: the D.2/D.3 fan-out
  triples, last-10-capped) must have no successor for this revision. The absence
  claim is for a `--passes 1` PROOF fire: a default-3 fire still posts three
  legs per revision even once the self-rewrite cycle is dead (the fan-out's
  no-early-exit law, DECISIONS D18) — on those, read REAL-vs-NO-OP plus the
  root `metadata.generation` delta (D18's oracle), never the entry count. On a legacy
  blob-carrying category a same-revision pair is
  the EXPECTED shape until the rollout reaches it: the appset rewrites the root
  after its own sync, so the second sync is the mechanism working as designed
  today, not mirror lag and not a proof failure.

## 5. Live capability truth at Argo CD 3.6.6 (dated 2026-12-30)

The refresh-annotation handshake needs a metadata PATCH on ApplicationSets.
Dev reads at 3.6.6 (AD-530 C02 grounding, DECISIONS H9): the gateway exposes
**no** ApplicationSet PATCH route and `argocd-rbac-cm` carries **no**
`applicationsets` grants — so the operative lane on every real fire today is
roster-equality with `ack=unavailable(<reason>)`. That is a designed passing
lane (D12), not a degradation: the ack lane ships implemented and mocked, and
is inert until the surface widens.

- Re-verify with any fire: `lane=ack` / `ack=consumed` appearing means the
  gateway or the RBAC widened — the poll gets the stronger ack with no script
  change (capability detection is in-design by ruling).
- **Revisit marker:** per-condition `observedGeneration` on ApplicationSets
  (upstream PR #30359, merged to master 2026-12-08, absent through 3.6) is the
  cleaner ack than the annotation trick. When dev's ArgoCD moves past 3.6,
  re-read RESEARCH R1's implications (`.agents/plans/2026/2026-12-ad-530-refactor-appset-sync-ingress/RESEARCH.md`
  §Implications #1/#7) and retire the annotation handshake deliberately rather
  than by drift.

## 6. Rollout notes: the bug class, the deferred half, the frozen lanes

- **Stale-tree caveat (upstream #30848, open at 3.6.6).** ApplicationSet
  conditions can read all-green while a child is MISSING — the report covers a
  foreground-deleted child never repaired for ~26 minutes while the controller
  reconciled happily every 30 s, with `status.resources` itself stale. That is
  why this design reads children by ownerReference and treats conditions as
  error gates. If a fire shows green conditions with `roster=mismatch`
  persisting past the cap, the operator answer is the refresh-annotation
  handshake, or an applicationset-controller pod restart — NOT a bigger
  `--passes`: extra rounds re-dial a controller whose cache is wrong, not slow.
  Backstops that stay true regardless: `applicationsetcontroller.requeue.after`
  (unset on dev → default 3m) self-heals missed events, and the
  two-consecutive-equal-reads guard covers #30473's transient prune window.
- **AD-531 pointer (the ingress half).** The ingress work that this ticket
  started is deferred, not resolved: H1 cut it, D11 froze the base, and the
  follow-up card is **AD-531**. Its intake material is
  `chunks/C03.md`–`chunks/C05.md` (DROPPED banners, never executed),
  `DECISIONS.md` D3–D6/D9/D10 (the canonical chart-local contract, the
  absorb-or-retire fork roster, the latent-bug ban, the object-identity law,
  the umbrella-keeps-what-the-root-owns rule) and `EXPLORE.md` C.1/C.6 (the
  nine forked `generic-ingress.yaml` copies, the host-collision census, the
  registry `version:`-source constraint that killed a base fleet renderer). The
  prod forks stay byte-frozen until AD-531 decides otherwise (D5); nothing in
  AD-530 touched `charts/**` ingress templates or a `generic-ingress*` file.
- **Umbrella-blob transport legs in two suites — catalogued, deliberately NOT
  fixed (wording corrected 2026-12-30 for the H12 pilot).** Round 1 of this
  runbook described these legs as reading "the removed whole-values blob"; that
  was fleet-true wording for a change that is now a dev pilot. The truth at the
  pilot: `tests/services/forgejo-ssh-gateway.sh` t8 (gitSshPort /
  `gateway-api-crds.enabled` "carries the values blob") and
  `tests/services/forgejo-lfs.sh` t9's `app_json` leg read a category umbrella
  element that STILL carries the blob, so their shape holds by construction
  while their category sits in the legacy group. What they cannot survive is the
  ROLLOUT: when their category goes `values: {}` these legs go red on a true
  repo state, which is the same trap C01 round 1 hit across six suites. Re-home
  method at rollout time (C01 round 2's shape): render
  `charts/base -f services/<cat>/prod/values.yaml` and assert on THAT render,
  never on the umbrella element again. Neither leg is currently reachable — each
  sits behind its own pre-existing red below.
- **Suite-wording and live-oracle debts at the pilot tip (dated 2026-12-30,
  C01 round 4).** leg6 of `tests/appset-single-pass/child-parity.sh` clears
  merge-fed content by comparing each flagged path's blob at the range end with
  its blob at the LIVE `origin/main`. If main advances again and a keyed run
  happens before the branch's next base-currency merge, older merge-fed files
  differ from the newer main and leg6 can false-positive at a mid-chunk keying —
  fail-loud only, never a silent pass, and both scheduled paths skip leg6 by
  design (same live-main oracle already governs leg1 and leg4). The same leg
  treats a file the base had that BOTH the tip and main deleted as not
  merge-fed, so a pure-deletion merge errs toward flagging rather than
  subtracting. Neither reading weakens containment; both are worth knowing
  before you trust a red leg6 across a stale base.
- **Fan-out parser residuals the flip PR still owes wording for (dated
  2026-12-30, C02 round-2 review).** `expected_child_roster()`'s merge treats a
  `[]` over a base-map entry as an empty map while helm drops the key ("cannot
  overwrite table with non table"); no live `charts:` block is written that way
  and the error direction is capped-fallback (never an early sweep), and
  `tests/argocd-fanout/behavior.sh` t23 reddens if one is ever shipped. t18 also
  has no arm for the `{}`-over-a-base-map identity-keep class its own branch
  implements — the behaviour is proven by review probe only. Fold both into the
  flip PR's touch of these files rather than leaving them in review history.

- **Pre-existing-red roster (dated 2026-12-30).** Re-verified at the pilot tip
  AND at the pre-C01 base `953c63aec`: every entry below FAILs with byte-identical
  text in both trees, so no AD-530 chunk owns them and none was introduced by the
  change set:
  - `tests/renovate/services-values-pins.sh` v3 — `packageRules` counts 54
    against the suite's pinned 49 (Renovate-config drift from later merges;
    `renovate.json` untouched by AD-530).
  - `tests/renovate/chart-pin-extraction-guard.sh` g3 —
    `services/gpu/prod/values.yaml:467` version/repository pair shape; its g5
    appset leg is unreachable behind that red.
  - `tests/services/forgejo-ssh-gateway.sh` t2 — `charts/base` carries
    `gateway-api-crds` 1.3.1 while the suite pins the 1.2.5 triple (a bump that
    merged on main).
  - `tests/services/forgejo-lfs.sh` t9 — the dev umbrella `OVERRIDE_` count
    baseline (0 vs the pinned 1) was already red before this ticket.
  - `tests/services/dev-mcp-fleet.sh` t10 — `custom-values/dev/prod-values.yaml`
    keeps a `gpt-researcher-llm-key` UUID no sentinel reads (orphaned).
  A fleet lane that reddens on one of these is reading stale state, not new
  damage: re-run against the named parent before opening anything.
- **The dev `baseChartVersion` pin is Renovate-blind (dated 2026-12-30).**
  In `services/dev/prod/templates/appset.yaml` the 2026-12-19 "Forge-first
  cutover" comment sits between the `# renovate: datasource=helm …` annotation
  and `baseChartVersion:`, so the custom manager's single-line-adjacency
  matchString never pairs them — Renovate posts no base-pin update PR for dev.
  AD-530 pinned PRESERVATION only (`tests/appset-single-pass/child-parity.sh`
  leg 2 asserts extraction-before == extraction-after per copy, including
  dev's empty pair); the adjacency repair belongs to the
  chart-pin-extraction-guard lane, not to a values-propagation ticket.
- **Pin-count wording, for the next reader of a plan (dated 2026-12-30).** The
  plan's literal AC2 (`grep -c 'baseChartVersion'` ⇒ 11) counts MENTIONS, and
  the word appears in the templatePatch annotation-refs and the copy's own
  history comments: it reads 5/file on both sides of the change (11 × 5 = 55).
  The substantive contract is what leg 2 executes — one
  `baseChartVersion: <version>` pin line per copy, inside its
  `# appName: base` + `# renovate: datasource=helm` pair, extracting to the
  same `(depName, currentValue)` set the manager produced before the sweep.
  Count extraction, not mentions.

## 7. Where the pilot ends and the fleet begins (dated 2026-12-30 H12; trio-scoped 2027-01-01 by AD-530 C07 / H13)

Three claims, three scopes — do not read one as another:

- **Pilot-true (dev, gpu, grow):** the root app stops rewriting its own
  `valuesObject`, the same-revision second sync disappears, and one pass can
  carry the whole chain. `services/{dev,gpu,grow}/prod/templates/appset.yaml`
  carry `values: {}` and say so in their own dated comments;
  `tests/appset-single-pass/child-parity.sh` pins the canonical trio and the
  eight legacy copies byte-exact to `origin/main`.
- **Fleet-true today:** the convergence poll (C02) runs against every category,
  the fan-out default is 3, and eight categories still carry the inline blob —
  so eight chains still need the extra passes they are getting.
- **Rollout-true (AD-542, pending):** the de-inline everywhere, the B.2 pairs
  gone fleet-wide, and only then a fleet `--passes 1`.

The rollout is **AD-542** (`8areEsWTqcoDxizZe`): per-category PRs sequenced by
risk, complete when the blob census reads zero hits fleet-wide — that census is
§2's precondition 2, not the pilots. It covers EIGHT categories since C07
pulled gpu+grow forward (H13; the card re-title 10→8 is close bookkeeping).
Its own repo debts: the home
static-`subDomain` mirror (the rollout-time paragraph of
`skills/cicd-helm-chart-creation/references/values-and-appset.md`), the two
umbrella-blob transport legs above, and the remaining docs moves. CONSUMED by
AD-530 C07 (2027-01-01, dated there): `gpu-forgejo-runner` g6's sentinel
baseline (moved 1→0 with gpu's de-inline in the same commit, per the suite's
own law) and the runbook suite's r7 SCOPE_ALLOWED docs-law widening
(`.rulesync/`, `AGENTS.md`, `skills/` admitted — the C06-r2 R-R7 carrier).
This file, the AGENTS.md source bullet and the skill reference now read
TRIO-scoped; they go fleet-true only when AD-542's last category lands.
