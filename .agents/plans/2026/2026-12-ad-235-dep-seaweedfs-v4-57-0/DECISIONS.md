# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- ...

## Decisions
- 2026-12-15 plan: Research-only card — no version bump. The run never touches `charts/seaweedfs` Chart.yaml/Chart.lock; PR #61's merge decision is human-owned (dependency-management skill: findings land as a PR comment, not a code change). Rejected: bumping the dep pin here — would pre-empt the owner's merge decision and violate the card's deliverable.
- 2026-12-15 plan: No `agent-research` launch — research embeds in C01. The `dependency-management` skill carries the changelog mechanics; remaining unknowns (PR body, releases API, 45.28.5 matcher source) are live fetches, not storm-style deep research. Rejected: commissioning agent-research — adds a session for work the skill already grounds. Recorded as plan open question Q1 for the batched round.
- 2026-12-15 plan: C02 is conditional with a no-op-with-record branch. If C01's matcher verdict is "notes embed fine", C02 records that verdict and ships nothing (the standing policy only fires on a gap). Rejected: unconditional rule enrichment — enriching a rule that already embeds notes is churn.
- 2026-12-15 plan: C03 (PR #61 comment) runs LAST. The comment reports Round 1 + Round 2 findings and whether a rule change shipped on this branch, so it must follow C02. Rejected: commenting right after C01 — would describe a config state the repo is about to leave.
- 2026-12-15 plan: If the rule enriches, enrich the EXISTING index-14 seaweedfs rule in place (link-only `changelogUrl`), re-pinning the k11 census (9→10) and the D35 leg in the same chunk. Rejected: a new packageRule — the D35 leg pins exactly one seaweedfs rule and the tail-position law protects baseline slots. Recorded as open question Q2.
- 2026-12-15 human (batched round): Q1 OVERRIDDEN — launch `agent-research` (wave 0, `route:research-easy`); its RESEARCH.md is the research stage's output and C01 consumes it. Supersedes the embed decision above; C01 re-scoped to synthesis. Q2 confirmed: in-place enrichment. Q3 confirmed: the comment carries one line about the shipped rule change. Q4 OVERRIDDEN — CSI/mount risk is informational; the recommendation follows the findings, no needs-review gate framing.
- 2026-12-15 cord: C02's test legs are branch-aware and green on BOTH outcomes (derived k11 census, branch-aware k14), superseding the chunk's "red until dev lands" text — the suite must not redden for the designed no-op branch (RESEARCH.md verdict: no rule change needed). Recorded in chunks/C02.md Test notes + test_results.json (agent-test deviation, coord-approved).

## Deferred
- 2026-12-15 cord: C02 review nit — chunks/C02.md labels the AC1 branches oppositely in AC1 vs Test notes ((a)/(b) inverted between the two sections); no work was misrouted (dev disambiguated by name). Relabel deferred; a future reader following letters alone could invert.
- ...