# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Model routing for this run is fixed by the owner directive of 2026-12-15 (standing): EVERY
  subagent runs its -easy cell — plan/final-review `route:plan-easy`, research `route:research-easy`,
  test `route:test-easy`, dev `route:dev-easy`, chunk review `route:review-chunk-easy`; provider
  gpu-ai (Local). The card's Model(s) checklist is empty, so the directive overrides default routing.

## Decisions
- 2026-12-16 plan: PR #3 is a DIGEST-only bump of `node:26-bookworm-slim` in
  `containers/renovate-mcp/Dockerfile:21` (title's "4a58077" = short form of the new digest
  `4a580776…`, not a version) — verified via readonly-forgejo `get_pull_request_by_index` +
  `get_pull_request_diff` + `list_pull_request_files` at plan time. The plan is structured around
  that fact: Round 2 resolves what the digests ARE (node/Debian versions inside), never diffs
  version strings. Rejected: treating it as a version bump (would mis-scope both research rounds).
- 2026-12-16 plan: ONE chunk (C01) — compose `PR277-COMMENT.md` from the coord-commissioned
  `RESEARCH.md` — following the cf-207 precedent for research-comment cards. Posting to Forgejo
  is the coord's `-pr` end-state leg (dev has no `global-forgejo` row), not a chunk. Rejected:
  splitting Round 1 / Round 2 into chunks (one comment, one review); a "post the comment" chunk
  (wrong lane's write surface).
- 2026-12-16 plan: no renovate.json work this run — the standing link-only `changelogUrl` rule
  for `docker.io/library/node` already exists (cf-224 C02; renovate.json ~line 601), so the
  add-changelog-rule-without-asking policy is already satisfied. A Commands grep proves it at
  run time. Rejected: adding another rule (duplicate); deferring the check to review (the grep
  is cheap and gates the assumption).
- 2026-12-16 plan: research is commissioned by coord (pre-chunk leg, scope brief in the plan's
  "Pre-chunk" section), NOT planned as NEEDS_INFO — the chunk structure does not depend on
  research findings, only C01's input does. Rejected: returning NEEDS_INFO now (the cf-207 shape
  works with RESEARCH.md landing before C01 without a replan).
- 2026-12-16 plan: validation is a content rubric + grep anchors against the comment artifact,
  not helm/pytest — zero code/chart change (cf-207 discipline). Rejected: inventing chart
  validations.
- 2026-12-16 coord: C01 delivery routes through `code-pr` (cf-106 OQ-10 sanctioned second implementer), not the dev-pr session or a coord hand-edit — the chunk's artifact lives in the ticket folder, which the dev-pr edit floor denies, and coord never writes docs/artifacts itself; the content is finished and rubric-green, staged at the worktree root, so the code-pr leg is a move+validate+commit, not authorship. Rejected: coord `mv`+commit (outside coord's write contract), relaunching agent-dev-pr (same floor), asking the user (pipeline-internal contradiction, ladder rung 3/4).
- 2026-12-16 coord: plan APPROVED without a user batched round — all five planner questions
  (Q1–Q5, QUESTIONS.md) settled at the triage ladder (planner consult / reversible / research),
  none a genuine gap; the board run's plan-approval pause does not fire (`Planning` unchecked in
  the card's Human in the Loop). `plan_status` set `approved` by coord. Rejected: an
  Interactive=Async question round on five already-answered process questions.

- 2026-12-16 plan (replan): Q5 REFUTED by RESEARCH.md Round 1 finding 4 — the cf-224 rule
  exists but `matchPackageNames: ["docker.io/library/node"]` does not match PR #3's bare `node`
  packageName (global-renovate test_package_rules, 44.181.5). C02 ADDED: extend the existing
  rule in place (add `node` to matchPackageNames + `matchDatasources: ["docker"]` guard, one
  description clause) under the standing add-changelog-rule-without-asking directive
  (owner 2026-12-14) — no user question, per the replan consult. C01 amended: the comment
  reports the coverage gap as MEASURED and notes the extension ships in this branch.
  Rejected: deferring the extension (consult: standing policy is explicit); appending a new
  rule (would re-pin the 41-count in FIVE suite surfaces — the extension is in-place, count
  stays 41, verified by grep at replan time: no test pins the rule body).

## Deferred
- Merging PR #3 and any post-merge runtime proof (image rebuild + renovate-mcp MCP smoke) —
  human/owner legs, like every dep-card merge decision.