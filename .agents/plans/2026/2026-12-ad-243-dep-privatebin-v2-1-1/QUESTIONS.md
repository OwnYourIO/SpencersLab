# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- YYYY-MM-DD · <rung: research|placeholder|reversible|planner|user> · <the question> — options: <a | b | c> — taken: <the answer picked + one-line why> · <open|resolved>

## Carried by agent-plan (2026-12-15, no-questions rule) — settled by coord triage 2026-12-15, rung 3 (reversible); best guesses stand, none reached the user

- 2026-12-15 · research · Switch `template` to `bootstrap5` (light default) or chase a dark look (custom template/CSS)? — options: bootstrap5-now | custom-dark-in-this-change — taken: bootstrap5 now (rung: reversible) — resolved
- 2026-12-15 · research · Enable `discussionrequireauthenticatedids = true` in the same change? — options: yes | no — taken: no (rung: reversible) — resolved
- 2026-12-15 · research · Was the outage noticed/reported earlier (it predates this card)? — options: yes | no — taken: no (rung: reversible) — resolved
- 2026-12-15 · planner · Should the run prove live recovery (pod Ready / HTTP 200 via readonly-home-kubernetes) as part of acceptance, given no `Deployment` stage is checked? — options: chart-level-only | include post-merge read-only pod check — taken: chart-level-only, no live pod-recovery proof in this run (rung: reversible) — resolved
- 2026-12-15 · planner · Add the privatebin entry to the `dependency-management` skill's "Known findings" in this change? — options: yes | no, follow-up mention — taken: no, mention in end-state report (rung: reversible) — resolved