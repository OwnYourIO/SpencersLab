# postmerge LAYER 2 — review-chunk r1 (fence-pair gate)

Reviewer: agent-review (review-chunk r1), fresh session, 2027-01-01.
Subject: 947f84552 (branch ad-538-bug-sibling-pin-range, base 321f0ab07,
tip 999efdbdc — the two tip commits touch .agents/plans/ only; content
diff base..HEAD == 947f84552's 5 files, verified by scoped
`git diff --stat`). Brief: STATE.json `postmerge_2027_01_01.layer2_lane` +
DECISIONS LAYER 2 entry (no chunk sheet).

## VERDICT: APPROVED

## Findings

- **minor-1** — `skills/cicd-helm-chart-creation/references/generic-k8s.md:134`
  cites `charts/homepage/Chart.yaml:14-16` for the live-exemplar dep stanza;
  the commit inserts 4 comment lines above the stanza (it moved to 18-20),
  so the pointer now lands mid-comment. Fix: change the ref to `:18-20` (or
  drop the brittle range). Law text itself is correct at the pointer's site.
- **nit-1** — the added consumer-law comment in `charts/homepage/Chart.yaml`
  links the witness (2026.12.1 exact pin died at credit vs the 2027.1.1 bump)
  without a date; the dated witness lives in the pattern doc (AD-538 fan
  witness, 2027-01-01) and DECISIONS. Acceptable — one dated home per fact;
  record if the next doc touch rebalances.
- Pre-existing (NOT this commit): `charts/homepage/Chart.yaml` carries no
  trailing newline — proven identical shape at 7a4954332 and 321f0ab07
  blobs (567 B, no \n). Fold into any later edit; no action needed here.

## Per-arm evidence (all re-verified fresh; scratch trees under
/tmp/opencode/ad538-l2 — git-archive extractions, so tracked files only;
charts/**/charts is gitignored, dep-vendoring happened inside the scratch)

1. **Fence pair (the gate) — PASS.**
   - C base-proof: at the base blob 321f0ab07 (generic-k8s already 2027.1.1
     from b001f4190, homepage pin exact 2026.12.1),
     `helm dependency update charts/homepage` FAILS with the verbatim CI
     error class: `Error: can't get a valid version for 1 subchart(s):
     "generic-k8s" (repository "file://../generic-k8s", version
     "2026.12.1"). Make sure a matching chart version exists in the repo, or
     change the version constraint in Chart.yaml` (exit 1). Bug live at
     base. At 947f84552 the same command is GREEN (saves both charts,
     "Deleting outdated charts", exit 0) — the real un-block.
   - A range + future sibling: scratch pair with sibling version hand-set
     2099.1.1 + the shipped floor-range => dependency update GREEN;
     regenerated lock resolves `generic-k8s ... version: 2099.1.1`; vendored
     generic-k8s-2099.1.1.tgz present.
   - B exact-pin control: same scratch, homepage constraint reverted to
     exact `2026.12.1`, lock removed => dies with the byte-identical error
     string above. Class fence holds both directions.
2. **Lock integrity — PASS.** `helm dependency update` on a clean
   947f84552 extraction regenerated `charts/homepage/Chart.lock`
   BYTE-IDENTICAL to the committed one (diff empty — digest
   sha256:0f37882b2b062a0983d65bce2dd4b7c775639b053fe78993f472fd40b3a821ee
   is exactly what helm derives from the committed Chart.yaml; the file://
   entry resolves generic-k8s 2027.1.1; app-template 5.5.2 UNCHANGED).
   Chart.yaml diff is exactly the version-constraint line
   (`2026.12.1` -> `">=2026.12.1"`) + 5 rationale comment lines; homepage
   own version 2026.12.9 and app-template stanza untouched.
3. **Render/package equality — PASS.** Baseline: 7a4954332-era pair
   (self-resolving, sibling 2026.12.1, dep-updated in scratch). Bare
   `helm template homepage charts/homepage` HEAD vs baseline =>
   byte-identical (diff empty). `helm package` at HEAD =>
   homepage-2026.12.9.tgz bundles the sibling EXPLODED at
   charts/generic-k8s/ (11 entries — Chart.yaml, values.yaml,
   values.schema.json, 7 templates, README.md — dev's recorded shape
   nuance reproduced; helm 3.16.4 explodes both vendored tgz deps on
   packaging); packaged inner charts/generic-k8s/Chart.yaml reads
   `version: 2027.1.1`, packaged inner Chart.lock = the committed lock.
   Standalone render from /tmp/opencode (neutral dir) with the test eso leg
   (`--set generic-k8s.eso.items.paperless-homepage=<test-uuid>`) emits the
   `homepage-widgets` ExternalSecret sourced from
   `homepage/charts/generic-k8s/templates/externalsecret.yaml` with the
   literal `HOMEPAGE_VAR_PAPERLESS` key and the quartet shape (1h/Owner/
   storeRef). `helm lint` clean (icon INFO only).
4. **Law texts — PASS.** charts/generic-k8s/Chart.yaml diff = COMMENT ONLY
   (`version: 2027.1.1` untouched, zero other lines — blob + diff check).
   `same pin` phrasings: zero hits charts/ + skills/; the 3 tree-wide hits
   (tests/agent-coord, tests/opencode README, tests/renovate) are unrelated
   pin-vocabulary prose. No residual exact-pin consumer example: every
   `- name: generic-k8s` occurrence under charts/ + skills/ now shows
   `version: ">=2026.12.1"` (homepage Chart.yaml, README stanza, pattern
   doc example); the unrelated `version: 2026.12.1` grep hits are 12 other
   charts' OWN calendar stamps. New wording states floor-range + rationale
   + class carve-out (registry deps keep the strict uniform pin per Q1) and
   links the witness; comment-slop standards applied (why-only, true at
   layer, dated home in the pattern doc). app-template strict pin /
   renovate UNTOUCHED — verified zero diff outside the 5 files.
5. **Class coverage — PASS.** `grep -l "repository: file://"
   charts/*/Chart.yaml` => homepage sole consumer (the second
   bare-file:// -l hit is the generic-k8s law comment). renovate.json:
   zero generic-k8s mentions; no customManager fileMatch covers
   charts/*/Chart.yaml (13 pattern sets enumerated; the generic `.ya?ml`
   Grafana manager requires a `# renovate:` annotation absent from the
   line); no enabledManagers/ignorePaths override, so the only parser of
   the file is the built-in helmv3 manager, which resolves dependencies
   through registry indexes — a file:// URL is not a fetchable registry.
   Live corroboration (readonly-forgejo): 200 most-recent PRs incl. 94
   tms-bot update PRs opened after the line merged at 7a4954332 — none
   names generic-k8s or charts/homepage/Chart.yaml, while the exact pin sat
   stale behind 2027.1.1 for a full nightly cycle. No edits needed —
   dev's read confirmed.
6. **Suites/gates/law — PASS.** surface.sh 6 ok; disposal.sh 7 ok (d7
   honest: no appset/charts-base/renovate.json path in scope);
   `npx rulesync generate --check` up to date; `npx aislop ci --changes
   --base 321f0ab07` score 100, 0 errors / 0 warnings / 0 fixable
   (264 files). Commit law: subject `AD-538 bug: ...` (card-id naming
   law), trailer parses via `git interpret-trailers --parse` =>
   `Card: AD-538 ad-538-bug-sibling-pin-range`; message prose is
   why/what-shipped, no narrative-slop vocabulary. `git status` clean;
   `git ls-remote origin ad-538-bug-sibling-pin-range` empty => branch
   NOT pushed, records commits local too (coord design per launch).

## Gate note

The fan-recovery witness (next main fan homepage cell GREEN + publisher
ships the credited-unpublished backlog) is post-merge, deploy-lane side —
rides `layer2_lane.deploy_plan` unchanged. minor-1 can ride the PR as a
one-line amend or the C10-b-class hygiene pass; neither gates this verdict.
