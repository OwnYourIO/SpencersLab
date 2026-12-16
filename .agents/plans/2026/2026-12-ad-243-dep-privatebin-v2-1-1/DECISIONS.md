# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- One plan of record per ticket: `2026-12-15-dep-ad-243-dep-privatebin-v2-1-1.md` in this folder; RESEARCH.md (2026-12-15, agent-research) is the grounding read at run start.

## Decisions
- 2026-12-15 plan: treat AD-243 as a config-fix ticket, not a bump-review ticket — PR #23 (2.1.0 → 2.1.1) is already merged (`073bcb12b`) and the changelog-source ask is closed (sourceUrl rule shipped via cf-166 #279); the deliverable is the `bootstrap-dark` → `bootstrap5` values fix. Rejected: re-reviewing the bump or adding renovate config — RESEARCH.md rounds 1–2 verdicts say both are done/no-work.
- 2026-12-15 plan: single chunk C01 (one S task + its validations). Rejected: splitting test-writing and the one-line fix into separate chunks — one file, one validation path; chunking finer would mint a chunk a single S task could have joined.
- 2026-12-15 plan: `bootstrap5` is the template value — the only template 2.1.x ships and the upstream default (GitHub contents API at tag 2.1.1, per RESEARCH.md). Rejected: a custom dark template or CSS shim in this change — the dark-theme look is an owner decision (Q1), and the service outage must not wait on it.
- 2026-12-15 plan: no chart version hand-bump, no `Chart.yaml`/`Chart.lock`/`services/**` edits — the calendar-tag lane owns releases and the trio entries already exist; the change is values-only.
- 2026-12-15 plan: plan acceptance is chart-level (lint/template/grep); live pod-recovery verification is post-merge (no `Deployment` stage checked) and carried as Q4 rather than folded into C01.
- 2026-12-15 coord: the five carried questions (Q1–Q5) settled at question-triage ladder rung 3 (reversible) — recorded best guesses stand, none reaches the user; plan_status flipped draft → approved with no approval pause, because the card's checked Human in the Loop set is Final Review only (Planning is not a HITL stop on this board run).

## Deferred
- Dark-theme restoration for privatebin (owner decision, Q1).
- `discussionrequireauthenticatedids = true` hardening (Q2).
- Optional `dependency-management` skill "Known findings" privatebin entry (Q5).