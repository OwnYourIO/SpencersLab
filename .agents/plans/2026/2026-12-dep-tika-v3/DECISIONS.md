# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Research of record is `RESEARCH.md` (both rounds answered); this run executes it — no re-research.
- Pair-whole law (AD-214): every rule-adding wave re-pins the affected test counts in the same commit.
- Renovate branches stay pristine — companions land as ticket-branch commits (Q1).

## Decisions
- 2026-12-14 plan: ONE dev chunk (C01) carrying values bump + renovate rule + both test re-pins in a single commit — alternatives rejected: splitting rule vs test re-pins (a split leaves the suite red between commits; pair-whole forbids it).
- 2026-12-14 plan: C01 reproduces PR #78's values.yaml tag line on the ticket branch (Q4 best guess) — alternative rejected: companions-only branch (s3/s4 re-pins would be red without the bump; the ticket branch would not be a shippable wave). Digest is read from the PR diff at dev time, never transcribed from RESEARCH.md's truncated prefix.
- 2026-12-14 plan: C02 posts the findings comment via `global-forgejo create_issue_comment` on PR #78 — alternative rejected: letting this run's own ticket PR carry the findings (the card's deliverable is a comment ON PR #78; the run's PR lane owns only its own PR).
- 2026-12-14 plan: PR #78 merge (and the ticket-branch merge) is HUMAN-OWNED — no agent merges, modifies or pushes to the Renovate branch.
- 2026-12-14 plan: owner note (2026-12-12, prefer existing changelog source) is satisfied by the link-only `changelogUrl` rule pointing at upstream CHANGES.txt; rejected: reconstructing release notes manually, and a `sourceUrl` override (label already correct — AD-214 redundancy lesson).
- 2026-12-14 plan: t8 re-pin 38→40 doubles as the sanctioned repair of the pre-existing AD-221 drift red (Q2); no separate ticket.
- 2026-12-14 plan: gpu `pipelines.tika` gets no action (Q3) — external chart, no tracked pin.
- 2026-12-14 coord: plan approval routed owner-pre-approved (launch directive: no stop until push + PR); Q1-Q4 self-answered per the owner question policy, ledger in STATE.json `open_question_ledger`, riding the PR's Open questions block.
- 2026-12-14 coord: the test session's s9 gotenberg baseline retake (home-dead-image-refs.sh, drifted since PR #301 landed 9.14.0 unrepinned) rides C01's pair-whole commit as sanctioned drift repair — same class as the t8/AD-221 repair and the AD-214 two-reds-in-one-wave precedent; test-session open question answered yes.
- 2026-12-14 coord: C01's four test-file re-pin edits route to the TEST SESSION (agent-dev-pr floor denies edit tests/** — a chunk-vs-permission contradiction, dev stopped at the floor correctly); the coordinator then makes the ONE pair-whole C01 commit (values + renovate + tests) with the AD-228 trailer — dev's uncommitted values/renovate edits ride it. Alternative rejected: dev shell-routing around its floor (forbidden).
- 2026-12-14 coord: lint_config clean:false (4 pre-existing automerge-without-automerge-type warnings, packageRules 0-3) is pre-existing drift, out of C01's AC (no findings on the new rule — holds); noted for a future hygiene card via the PR's Friction block, not worked here.
- 2026-12-14 coord: the end-state push/PR bundle (write PR-body.json, push the ticket branch, create the PR via Route 2, read-back) delegates to code-pr — the sanctioned second implementer for a chunk needing file edits AND branch handling in one session; coord's edit grant covers only STATE/DECISIONS/FRICTION (PR-body.json write denied at the coord floor, as designed).

## Deferred
- Post-deploy legs (ArgoCD sync, ingestion smoke, OOMKilled watch) — no checked Deployment stage; handed to the human via the C02 comment.