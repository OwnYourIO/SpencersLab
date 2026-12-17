# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- YYYY-MM-DD · <rung: research|placeholder|reversible|planner|user> · <the question> — options: <a | b | c> — taken: <the answer picked + one-line why> · <open|resolved>
- 2026-12-16 · reversible · Q1: plan_status approved vs draft on a no-HITL-Planning board run — options: approved | draft — taken: approved; the plan-approval pause does not fire (Planning not in HITL), planner's guess stands, bookkeeping only · resolved
- 2026-12-16 · research · Q2: does n8n 3.x have a prose changelog source reachable by Renovate — options: yes (embeddable) | no (CAR class, compare-links/none) — taken: C01 answered — prose EXISTS (body-rich n8n@<ver> releases) but trap-2 tag mismatch makes it unreachable by the matcher; standing policy FIRES → changelogUrl-only rule in C02 · resolved
- 2026-12-16 · research · Q3: is 3.7.0→3.7.1 a low-risk patch — options: safe to merge | needs review | needs config changes — taken: C01 answered — safe to merge (2 editor bug fixes + 2 additive features, no breaking changes, advisories all ≤3.6.1) · resolved
- 2026-12-16 · reversible · Q4: one combined comment vs several on PR #369 — options: one | several — taken: one structured markdown comment; trivially reversible by posting a follow-up · resolved
- 2026-12-16 · research · Q5: changelogUrl-only rule shape (no redundant sourceUrl since PR body already resolves the source link) — options: changelogUrl-only | sourceUrl+changelogUrl | no rule — taken: C01 confirmed changelogUrl-only (source already resolves correctly; extractVersion banned) · resolved
