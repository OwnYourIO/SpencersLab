# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- (none yet)

## Decisions
- 2026-12-19 plan: export-backed backend — ONE board-export GET (`fields=board-header,labels`, attachments off) filtered client-side, NOT the by-list route. Rejected: by-list reads (hard-project away `cardNumber`/`labelIds` — the projection gotcha, EXPLORE §1 — forcing per-card hydration); a new REST route (server is a typed-schema wrapper, no upstream search API to ride). Why: the export's card documents carry every filter field natively; matches `preload_board`'s proven GET pattern.
- 2026-12-19 plan: ONE chunk (C01) carrying server + tests + docs together. Rejected: splitting tests/docs into a second chunk. Why: the registry-parity pins (counts, README rows, call-shapes rows, SKILL.md arithmetic) force all surfaces to land in the same merge — parity-pin cohesion (pipeline-role-plan step 5).
- 2026-12-19 plan: `@mcp.tool` registration (not `_write_tool`) puts `search_cards` on every tier including readonly — that IS the read-only-tier posture; no gate work.
- 2026-12-19 plan: Planning Human-in-the-Loop stop NOT armed — the work touches one container (blast radius 1, well under the 4+ LARGE test); Lifecycle blank ⇒ standard default loop; Deployment stays checked (default), its depth is the checked `Deployment` bit's own meaning.
- 2026-12-19 plan: comment-text search out of scope (card marks it optional; comments are not in the cheap `fields=` trim — selecting them would bloat every search). — SUPERSEDED same day by the batched round (Q3 IN SCOPE) and the rework decisions below.
- 2026-12-19 plan (rework, Q3): comment search rides the SAME one export GET via a conditional `fields=` trim (`board-header,labels` headline; `+comments` only when `comment_query` is given) — `comments` is a proven v12.99 trim name (the `get_card_details` thread join uses `fields=comments`); comment rows carry `cardId` + body, so the match is a client-side join. Rejected: per-card `list_comments` fan-out with a candidate cap (N calls; a cap silently drops matches). Cost accepted and recorded: a comment-query call's payload carries the board's comment text; the headline path never pays it. `query` stays title-only; `comment_query` narrows separately, per the ruling.
- 2026-12-19 plan (rework, Q5): archived default is exclude — implemented as `include_archived: bool = False` (opt-in INCLUSION of archived rows alongside non-archived, not replacement). Rejected: the earlier tri-state `archived=None` draft and a bool that swaps the result set to archived-only. Rows keep carrying the `archived` flag (Q2) so mixed answers stay readable.
- 2026-12-19 plan (rework): chunk count stays at ONE — the comment leg rides the same tool, suite and doc pins; splitting would only break the parity commit.

## Deferred
- (none)