# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- YYYY-MM-DD · <rung: research|placeholder|reversible|planner|user> · <the question> — options: <a | b | c> — taken: <the answer picked + one-line why> · <open|resolved>

- 2026-12-16 · planner · Q1: does coord launch agent-research pre-chunk? — options: yes, gates C01 | no, dev researches inline | skip research — taken: yes — the card checks `Agent Decides Research` and the plan's C01 acceptance gates on RESEARCH.md · resolved
- 2026-12-16 · reversible · Q2: who posts the PR comment? — options: coord via global-forgejo after C01 review | dev posts | user posts — taken: coord — the card instructs posting; dev carries no forge-write row; comment is a released `-pr` end-state verb · resolved
- 2026-12-16 · reversible · Q3: Round-2 depth? — options: node version only | node + Debian/CVE deltas when cheap — taken: node version mandatory, Debian/CVE deltas when cheap — digest-only bump makes the resolved node/Debian versions the substance · resolved
- 2026-12-16 · reversible · Q4: comment shape? — options: decision-first condensed | full narrative — taken: decision-first condensed per cf-207 prior art · resolved
- 2026-12-16 · research · Q5: any renovate.json rule change needed? — options: add changelog rule | none, existing link-only rule covers — taken: none — cf-224 C02 already added the link-only `changelogUrl` rule for docker.io/library/node; grep-proven at plan time, re-proven in C01 Commands · resolved
