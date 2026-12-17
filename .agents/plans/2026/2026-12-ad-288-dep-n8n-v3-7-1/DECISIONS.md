# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- ...

## Decisions
- 2026-12-16 plan: three chunks (research → conditional rule edit → PR comment) instead of one mega-chunk — the three deliverables ride different surfaces (agent-research launch, repo file + suite re-pin, external forge write) with different gates; a single chunk would mix an L-shaped research task with external writes that must follow the research verdict. Rejected: single-chunk (unreviewable), research/comment split without the rule chunk (the rule edit has its own validation + pair-whole re-pin law).
- 2026-12-16 plan: C02 carries BOTH branches (add-rule / no-op-with-record) chosen by C01's verdict — the standing policy's fire condition is a research outcome, so pre-committing to either branch would be a guess; AD-235's no-op-with-record is the sanctioned no-fire shape. Rejected: deciding the branch now from cf-166's 2.x-era data (stale for 3.x).
- 2026-12-16 plan: expected rule shape is `changelogUrl`-only (no `sourceUrl`) — PR #369's body already resolves `[source]` to github.com/n8n-io/n8n, so a sourceUrl override would be redundant (AD-214 reasoning); `extractVersion` is banned outright (AD-207: can drop the update PR). Rejected: sourceUrl+changelogUrl pair (redundant second link), extractVersion bridge (unsafe).
- 2026-12-16 plan: the tag bump itself stays out of scope — Renovate PR #369 owns `charts/n8n/values.yaml`; this ticket is research + comment (+ rule if policy fires). Rejected: hand-bumping the tag (forbidden by hard rules; duplicates the PR's own change).
- 2026-12-16 plan: `plan_status: "approved"` on creation — Planning is absent from the card's HITL set, so the coord's proceed-on-RESULT is this run's approval law (open question Q1 records the ambiguity).

## Deferred
- ...