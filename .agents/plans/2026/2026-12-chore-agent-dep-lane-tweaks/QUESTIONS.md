# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- YYYY-MM-DD · <rung: research|placeholder|reversible|planner|user> · <the question> — options: <a | b | c> — taken: <the answer picked + one-line why> · <open|resolved>

- 2026-12-20 · planner · How is the AD-296 C12 "never merges, closes or rebases" posture overridden for the dep-mgr approve+merge duty (tweak 3)? — options: <a narrow dated amendment on all three surfaces, scoped to safe-to-merge dep PRs under the AD-297 ready-flip precedent | b full retraction on the dep-mgr lane> — taken: (a) NARROW amendment, owner answer in the batched plan round 2026-12-20 (mirrors the AD-347 amendment pattern, keeps the posture's other teeth) · resolved
- 2026-12-20 · planner · Post-merge red CI: what does the chain do when CI goes red AFTER the merge (planner default: report-and-route)? — options: <a report-and-route | b auto follow-up card | c fix forward on a new branch> — taken: NEITHER — owner redirect: "It should not be merged until ALL stages pass, thus no red possible" — the merge is gated on green BEFORE merging, so post-merge red is designed out; plan reworked accordingly · resolved
- 2026-12-21 · planner · C03 directive 2 (dep-coord calls plan/dev/review) needs subagent rows dep-coord does not carry (AD-379 shipped dep-mgr + deploy ONLY) — options: <a add the three allow rows + roster bullets, amend the "Two rows" sentence with the owner cite, update ad-379-dep-coord.sh P2 in the same commit | b route change-work through dep-mgr (zero new rows, contradicts the directive)> — taken: (a) ADD THE THREE ROWS, owner answer in the batched extension round 2026-12-21 · resolved
