# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- One chunk (C01): the two revision lines, their pin-gate test and the PR-comment draft cannot land separately — splitting a two-line bump into chunks would mint review cycles with nothing to gate.
- Validation gate is the YAML pin check + exactly-2-hits sweep, not helm lint/template: no chart directory is touched (service values file only), so the chart-lint law has no target; RESEARCH.md "Implications for the plan" pins this shape.

## Decisions
- 2026-12-14 plan: NO renovate.json change — the existing class rule (matchDatasources custom.grafana-dashboards + link-only changelogUrl, ≈L536-542) already satisfies the standing add-the-changelog-rule policy's precondition; the optional per-dep sourceUrl rule is skipped (Q1 best guess). Rejected: adding the rule anyway (rule-count re-pin churn per the AD-214 lesson, for a cosmetic PR-body link).
- 2026-12-14 plan: PR #79 findings comment is a coordinator-owned run end-state leg via the pinned transport under pipeline-push-pr (global-forgejo create_issue_comment); C01 commits the draft COMMENT-PR79.md (AD-223 COMMENT-PR95.md precedent) so the posted text is reviewable. Rejected: making the POST a dev task (forge writes are not dev file edits).
- 2026-12-14 plan: rev-46 cosmetic regression (5 untitled stat panels) accepted per Q2 best guess — merge 46, one-line revert to 45 available if the post-deploy eyeball objects.
- 2026-12-14 plan: plan_status set "approved" without a pause — the owner's launch directive pre-authorizes plan approval for this run (coordinator to confirm the ruling).
- 2026-12-14 coord: CONFIRMED — the owner's launch directive ("do not stop until the ticket branch is pushed and the PR is the run's end state"; question policy: coord answers subagent asks, never the user) pre-authorizes plan approval and removes the HITL Final Review pause for this run. Plan approved without a user pause; the batched question round is superseded by the same policy (Q1/Q2 best guesses stand, recorded in the plan's Open questions and riding the PR checklist blocks).
- 2026-12-15 human: OWNER OVERRULES Q1 — the optional per-dep `sourceUrl` rule IS to be added (the 2026-12-14 skip guess is reversed). Worked as chunk C02 on the same branch: the RESEARCH.md-shaped rule applied to renovate.json, the rule-count pin test re-pinned in the same wave (AD-214 lesson), validated, reviewed, pushed. Q2 (merge 46, accept the cosmetic regression) stands.

## Deferred
- Post-deploy human leg: eyeball the Quick CPU/Mem/Disk row in Grafana after ArgoCD sync (rev-46 empty-titles check); flagged in COMMENT-PR79.md.
- Possible upstream rev 47 (post-46 commits 2026-11-04/05): Renovate will surface it automatically; no action now.