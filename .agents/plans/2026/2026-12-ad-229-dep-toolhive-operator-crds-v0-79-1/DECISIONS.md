# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Plan folders and STATE.json per `pipeline-conventions`; RESULT block per `pipeline-conventions`.

## Decisions
- 2026-12-14 plan: **plan_status "approved" at mint, no approval pause** — owner launch directive pre-authorizes continuation to the PR end state and waives the Human-in-the-Loop Final Review stop (question handling: owner-policy). Alternative rejected: mint as "draft" and pause — would stall a run the owner already released.
- 2026-12-14 plan: **scope = renovate.json rule fix only**; no version bump (v0.79.1 already on main via AD-251 C02, hard rule never-hand-bump), no #302/#303 merge (human-owned). Alternative rejected: re-planning a bump — the card's premise is stale; RESEARCH.md contradiction #3 records the weighing.
- 2026-12-14 plan: **replace the toolhive rule in place**, exact corrected shape from RESEARCH.md (full OCI packageNames `ghcr.io/stacklok/toolhive/toolhive-operator{,-crds}`, sourceUrl only — no changelogUrl/extractVersion/versioning). Alternative rejected: adding a new rule — would leave the dead rule in place AND break the t8 count pin (38). Standing policy (owner directive 2026-12-14, dependency-management skill) makes the add-without-asking.
- 2026-12-14 plan: **no suite re-pin needed** — verified by reading `tests/services/forgejo-renovate.sh:383` (t8 asserts `len(rules) == 38`, count-only) and grepping `tests/` for any toolhive rule-shape pin (none). Replace-in-place keeps 38. Rejected: assuming without verifying — the launch explicitly required verification, and it is now verified.
- 2026-12-14 plan: **coord-side end-state actions named in the plan, not as chunks** — PR #75 findings comment (global-forgejo create_issue_comment, degrade to card comment) + branch push + this ticket's PR per `pipeline-push-pr` with the Open questions / Friction blocks and card-link footer. Single S chunk stays a single S chunk.

## Deferred
- Live verification that the fix embeds Release Notes (next Renovate tick's toolhive PR body — #302/#303 are the natural witnesses): post-merge, human/coord observed; out of this run's gate.