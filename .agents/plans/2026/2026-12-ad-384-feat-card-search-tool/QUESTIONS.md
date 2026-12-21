# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- 2026-12-19 · user(batched) · Type checklist unchecked — slug incomplete without it — options: `feat` | `bug` | `chore` — taken: `feat` (adds a new tool; slug carries it) — carried from coord intake into the plan's batched round · resolved
- 2026-12-19 · user(batched) · Q2 row shape — options: card's four keys | four + `archived` — taken: keep `archived` on rows (best guess confirmed) · resolved
- 2026-12-19 · user(batched) · Q3 comment-text search — options: out | in — taken: IN SCOPE (best guess OVERTURNED); design = conditional `fields=` trim on the same single export GET, per-card fan-out rejected; cost recorded in the plan's Design section · resolved
- 2026-12-19 · user(batched) · Q4 labels shape — options: id→name map | name list — taken: id→name map (best guess confirmed) · resolved
- 2026-12-19 · user(batched) · Q5 archived default — options: `None` all-rows | exclude — taken: exclude-by-default (best guess OVERTURNED); implemented as `include_archived: bool = False`, opt-in inclusion · resolved
- 2026-12-19 · user(batched) · Q6 README drive-by — options: fix | leave — taken: fix in this chunk (confirmed) · resolved

Plan-round questions Q2–Q6 above were recorded in the plan file's `## Open questions`
section at draft time; that section now carries the same outcomes.