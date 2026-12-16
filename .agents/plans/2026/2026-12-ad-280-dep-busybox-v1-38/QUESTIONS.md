# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- YYYY-MM-DD · <rung: research|placeholder|reversible|planner|user> · <the question> — options: <a | b | c> — taken: <the answer picked + one-line why> · <open|resolved>
- 2026-12-16 · user · Q1: post the Round 1+2 findings comment on PR #257 itself, or record it owner-leg? — options: <post + read-back | owner-leg text> — taken: post + read-back (user batched round; fallback = unposted text if write denied) · resolved
- 2026-12-16 · user · Q2: re-pin all six renovate count literals, or only the research-named one? — options: <all six | one> — taken: all six (partial re-pin reds the suite) · resolved
- 2026-12-16 · user · Q3: busybox rule placement — options: <index 40 before catthehacker | append at end> — taken: index 40 (tail-position law); SUPERSEDED by the F1 ruling (index 39) then the F3 base ruling (index 43 on main's shape) · resolved
- 2026-12-16 · user · Q4: dedicated tests/renovate/busybox-changelog-url-rule.sh, or count pins only? — options: <dedicated + re-pins | count pins only> — taken: COUNT PINS ONLY (deviated from the recommendation) · resolved
- 2026-12-16 · user · Q5: annotate the playsms floating busybox:stable pin for Renovate tracking? — options: <out of scope | annotate in this run> — taken: ANNOTATE IN THIS RUN (deviated from the recommendation; folded into C01) · resolved
- 2026-12-16 · planner · F1: github-runners T2 adjacency vs index-40 placement — options: <busybox@39 | amend T2 | user> — taken: index 39 (Q3's rationale was catthehacker's tail law only; mid-tail insertion has precedent); SUPERSEDED by F3 · resolved
- 2026-12-16 · planner · F3: base invalidation (PR #257 merged mid-run, main at 46 rules) — options: <rebase + re-adapt | replan against main | keep stale base> — taken: replan against origin/main 92f719189, busybox@43 (busybox==hold-1, AD-240 precedent), 46→47, census 14→15 · resolved
- 2026-12-16 · planner · F4: C02 target PR #257 merged — options: <post as retrospective record | moot> — taken: still POSTS on the merged PR as the safety record (the card's ask + Q1 survive the merge) · resolved
