# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- RESEARCH.md is the authority for every Renovate/Forgejo mechanism fact; EXPLORE.md for repo grounding — the plan cites both, never restates.
- AD-296 C12 (`.agents/plans/2026/2026-12-chore-agent-fleet-cleanup/chunks/C12.md`) is the dependency-manager design's home — cite, never restate (card §E interlock law).

## Decisions
- 2026-12-18 plan: drafts ride `draftPR` (top-level, global) — rejected `useDraftPR` (does not exist in any Renovate schema, RESEARCH Q1) and shortlist-scoped drafts (the card says "applies to all Renovate-managed PRs", §A).
- 2026-12-18 plan: ready-flip designed as a PR-title edit (`WIP: ` strip) on the agent's existing allowed curl channel — rejected new MCP tool grants (no draft param exists on any forgejo tier, EXPLORE §4) and rejected an owner-side webhook/label bot as primary (adds a moving part RESEARCH Q5c only needs for the label-gate option).
- 2026-12-18 plan: three chunks — renovate.json config (C01), agent-contract change (C02), observability/docs (C03). Rejected one mega-chunk: config, agent contract and docs have different reviewers and different validation surfaces.
- 2026-12-18 plan: Planning HITL NOT triggered — 0 containers/charts/services touched (threshold ≥4); recorded in STATE.json kickoff.
- 2026-12-18 plan: shortlist rules gated on the batched-round answers (Q3/Q4/Q5) — rejected writing the rules now on the best guess alone, because they collide with three live owner rulings (coder-template never-automerge 2026-12-06, renovate-image no-automerge posture, keycloak live automerge).
- 2026-12-18 human: batched round answered — plan APPROVED, type `chore` (Q1). Q2: bounded title-flip grant YES (C02 lands). Q3: ALL FOUR shortlist packages automerge once ready; owner surprised keycloak had live automerge ("I've been merging them") — its rules stay as coverage, renovate image needs a new rule. Q4: card supersedes the colliding rulings for exactly the four named packages. Q6: runbook defaults to existing PR CI lanes. Q7: Actions workflow on `pull_request: closed` ONLY, no webhook.
- 2026-12-18 plan: Q5 (owner asked for community practice) — research taken: the prevailing pattern is per-package opt-in automerge guarded by required checks ("automerge what you'd merge anyway", explicit `automerge: false` for scrutiny packages); no community practice strips existing automerge rules when adding a draft/triage gate. Taken: KEEP the four live rules untouched — the SAFE flip becomes their gate.
- 2026-12-18 plan: AD-206 treated as a contract boundary (one notes file), not an integration — zero AD-206 surface exists in-repo (EXPLORE §5); the email leg is AD-206's by the card's own §D.

## Deferred
- Owner legs (plan "User-owned steps"): branch-protection required checks, AD-206 Actions trigger enablement, PR merge.