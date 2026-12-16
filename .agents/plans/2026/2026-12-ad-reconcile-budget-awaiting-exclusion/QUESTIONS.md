# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- YYYY-MM-DD · <rung: research|placeholder|reversible|planner|user> · <the question> — options: <a | b | c> — taken: <the answer picked + one-line why> · <open|resolved>

- 2026-12-15 · reversible · Q1 exclusion locus — options: doctrine-side (reconciler derives N from board membership) | plugin-side (scope:running change) — taken: doctrine-side; the plugin read path makes zero board calls and awaiting-answers.jsonl is append-only/stale (DECISIONS D1; confirmed by dev's no-change verification) · open (rides PR ## Open questions)
- 2026-12-15 · reversible · Q2 fate of "otherwise blocked" — options: keeps counting | excluded too — taken: keeps counting; the ruling names parked/question runs only (DECISIONS D2) · open (rides PR ## Open questions)
- 2026-12-15 · reversible · Q3 jsonl read — options: read awaiting-answers.jsonl | never read — taken: never read; forecloses the plugin variant (dev verified: no jsonl reference in reconcile.ts) · resolved
- 2026-12-15 · reversible · Q4 exclusion window — options: from Awaiting Answers move | from pending-Form moment — taken: from the pending-Form moment; "question-paused runs generally" + row-1 discriminator exists at both moments · open (rides PR ## Open questions)
- 2026-12-15 · placeholder · (reviewer, C01) cf197 t19 max_bytes 175000-vs-200000 fails on this branch independent of C01 — options: fix here | owner radar — taken: not a C01 blocker, recorded for whoever owns that config leg · open (rides PR ## Open questions)
