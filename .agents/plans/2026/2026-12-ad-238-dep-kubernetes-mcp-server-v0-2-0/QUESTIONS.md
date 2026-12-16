# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- 2026-12-15 · research · Q1 (card timing): PR #41 already merged — proceed retrospectively? — options: proceed retrospectively | drop the card — taken: proceed; research confirmed the findings-on-merged-bump framing and phrased the verdict as a soundness check · resolved
- 2026-12-15 · reversible · Q2 (scope): fix the stale v0.0.69 test PIN + doc line in this ticket (C02) or a follow-up card? — options: fix here | follow-up card — taken: fix here; the suite is red without it and the fix is two test lines plus one doc line, easy to unwind · resolved
- 2026-12-15 · research · Q3 (research scope): verify post-merge fleet runtime health of both tiers? — options: yes via readonly-kubernetes | skip — taken: yes; research ran the read-only cluster sweep (8 clusters, both tiers Running/Ready on v0.2.0, logs clean) · resolved
- 2026-12-15 · research · Q4 (renovate config): any renovate.json change for Round 1? — options: none | add changelog config — taken: none; research PROVED the cf-166 sourceUrl rule already embeds the upstream GitHub Releases notes in the PR body (owner NOTE honored: existing source utilized, nothing reconstructed) · resolved
- 2026-12-15 · reversible · Q5 (behavior change): target-compat-filter default-on shrinks tools/list — pin the key explicitly or report only? — options: pin explicitly | report only — taken: report only; the filter key is owner-owned configuration and the current surface is healthy, the finding rides the PR #41 comment · resolved
- 2026-12-15 · placeholder · Q6 (watch): dev+gpu readonly pods restarted ~2026-12-15 16:29 UTC (self-recovered, healthy) — options: owner glance | ignore — taken: placeholder; not plan-blocking, rides the PR #41 comment as a watch item · open
- 2026-12-15 · placeholder · Q7 (adjacent): gpu mcp-wekan-{readonly,admin} CrashLoopBackOff (lab's own wekan-mcp image, unrelated to this dep) — options: separate card | ignore — taken: placeholder; owner decision whether to file a tracking card · open