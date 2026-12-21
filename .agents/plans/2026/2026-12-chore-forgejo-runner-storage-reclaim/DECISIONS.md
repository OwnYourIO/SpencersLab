# DECISIONS — ad-402-chore-forgejo-runner-storage-reclaim

## D1 (coord, 2026-12-20): no research round commissioned
The `Agent Decides Research` stage decided: NO research round. The card carries the full
owner-audited diagnosis and ruling set (2026-12-20/21 owner audits, prior research artifacts
at /tmp/opencode/forgejo-runner-storage/RESEARCH-gptr.md + RESEARCH-baseline.md, existence
verified by the scout), and EXPLORE.md §ad-402 scout grounded every repo-side landing point.
Nothing left to research read-only; the cluster-side facts (reclaim figure, PVC -11/-12)
are owner legs by the card's own sequence.

## D2 (coord, 2026-12-20): scout-found extra red pin folded into scope
Scout found dev-forgejo-runner.sh t22 (:2229-2239) pins daemon.json to exactly
`{"debug": false/true}` — not on the card's cited test list. Folded into the plan ask:
the test-amendment chunk covers gpu g2/g7, dev t2/t18/t22.

## D3 (plan, 2026-12-20): planner-found third gpu replicas pin folded into scope
Planner run of the suites + file reads found gpu g8 (gpu-forgejo-runner.sh
:1289-1309) statically pins the gpu slice at replicas 10 — not on the card's
list nor EXPLORE §3. Same fold shape as D2: C01's test-amendment task covers
it (re-pin + re-date). Red-first verified: the pin asserts the committed value.

## D4 (plan, 2026-12-20): single chunk; gc key shape; both releases
One chunk (C01): the pins enforce the old values, so test amendments and the
repo edit cannot split without an intermediate red tree — one subsystem, one
reviewable diff. builder.gc shape taken as one values key
(`runner.dind.builder_gc_keep_storage: 10GB`) with `enabled: true` fixed per
the ruling's unconditional wording — no toggle key invented (Q1). The render
rides the chart-level backend-docker self-gate, so BOTH releases carry the
cap; the ruling names no slice exclusion (Q2). Pre-existing dev t2 dind-image
red (`057e886fe`) folded into C01 as a one-line re-pin so the dev suite gate
can prove anything (Q3).

## D5 (plan, 2026-12-20): owner legs stay out of the chunks
PVC -11/-12 deletion, per-ordinal dockerd restart (builder.gc is not in the
SIGHUP subset) and ArgoCD merge/sync are named in the plan's "Owner legs"
section, never as chunks: merge/sync is human-owned by the hard rules, and
the cluster legs need owner-run kubectl.

## D6 (plan, 2026-12-20): batched question round — Q1-Q4 all confirmed at the recorded best guess
The coord's batched round returned 2026-12-20 confirming every planner guess:
Q1 single key `runner.dind.builder_gc_keep_storage: 10GB`, gc `enabled: true`
fixed in the template (no toggle); Q2 builder.gc renders on BOTH gpu and dev
releases, chart-level under the backend-docker self-gate, no per-slice gate;
Q3 the pre-existing dev t2 dind-image re-pin (29.9.3 → 29.10.2, renovate
`057e886fe`) folds into C01's T1; Q4 gpu g8 (:1289-1309) folds into scope.
The plan's Open questions section is closed as answered; no re-planning.

## D7 (plan, 2026-12-20): Planning HITL not triggered — record of the judgment
The card's Human in the Loop checklist is blank, so the boards blank-default
law applies: Planning HITL fires only when the plan spans 4+ containers/
charts/services. This plan touches 2 service slices (gpu, dev) + 1 chart
(forgejo-runner) = 3 surfaces < 4, so the Planning stop does NOT fire and the
plan proceeds without an approval pause; `plan_status` goes straight to
`approved` per the coord's launch. Deployment HITL stays always-on (the
card's stated rule) — the owner legs in the plan section are its content.
Recorded beside the check per the blank-default law's record duty.

## D8 (coord, 2026-12-20): staleness-chain fold routed as a test-round repair
The test leg found a pre-existing staleness chain (t17 pins the dev own-registry labels
override AD-159 retired; t5/t9/t10 pin the same stale dev-forgejo url) that blocks AC2's
"dev suite PASS every leg" beyond AD-402's named scope. Question triage ladder rung 3
(reversible): the four re-pins are the same mechanical class as the owner-confirmed Q3
fold, and the test session sim-verified they are the whole chain — FOLDED into C01 as a
test-round repair via test_session, not a separate follow-up card. Recorded here so the
fold is auditable against the plan's original pin list.