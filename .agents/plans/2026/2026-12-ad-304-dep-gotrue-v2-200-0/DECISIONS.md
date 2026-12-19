# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- 2026-12-18 plan: lane `-pr` (agent-board-coord-pr) per kickoff; Local provider (recorded best guess under interactive=none); all roles on `-easy` cells per the 2026-12-15 Low Priority owner directive.
- 2026-12-18 plan: one chunk (C01) — the assess-and-post deliverable is one cohesive unit (read → assess → post → read back); splitting assessment from comment-post would mint a chunk a single S task could have joined.
- 2026-12-18 plan: worker is agent-agnostic between `agent-dev` and `agent-dependency-manager` (AD-296 C12 lane worker); coord picks at launch — same grants, same deliverable.

## Decisions
- 2026-12-18 plan: grounded the plan on live reads at plan time — PR #415 open/unmerged/mergeable/0 comments (readonly-forgejo), single pin at `charts/supabase/values.yaml:86-87` (v2.199.0), renovate.json gotrue rule already carries `sourceUrl: supabase/auth` and the PR body proves embedded Release Notes (ladder rung 1 succeeds), supabase chart disabled in `services/gpu/prod/values.yaml` since 2026-10-20. Alternatives rejected: planning the renovate.json rule work as a committed chunk (rejected — the rule exists and demonstrably works; standing add-without-asking policy does not fire); treating the merged-PR case as a blocker (rejected — Q2 records post-anyway as a late-record note).
- 2026-12-18 plan: `STATE.json` `session_model`/`resolved_models` left null for coord — the model-read law makes coord's hand-off read the sole authority, and the plan session's runtime could not read its own session record; kickoff `models` carries the directed tier ids.
- 2026-12-18 coord: plan approved without a live pause — card's HITL checklist blank (default: Deployment only; Planning pause only on the LARGE test) and C01 touches no containers/charts/services edits (read-only assessment + PR comment), so the plan is not LARGE by the 4+ blast-radius ruling; interactive=none → the three open questions (Q1-Q3) continue on their recorded best guesses, carried to the PR checklist blocks at close-out. `session_model` filled from the coord session record (gpu-ai/route:coord-easy); `resolved_models` plan/code record the directed -easy cells.

## Deferred
- 2026-12-18 plan: external Grafana/Alloy dependence on gotrue `http.server.request.duration` metrics (chi-route label change) — unverified; moot while the chart is disabled, recorded as a re-enable gate in C01's comment shape.