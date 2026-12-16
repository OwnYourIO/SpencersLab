# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- YYYY-MM-DD · <rung: research|placeholder|reversible|planner|user> · <the question> — options: <a | b | c> — taken: <the answer picked + one-line why> · <open|resolved>

- 2026-12-15 · research · Why does PR #17 embed no Release Notes despite the existing reloader `sourceUrl` rule? — options: (a) Renovate helm-datasource changelog lookup needs the lab's GitHub donor token wired for this repo's Renovate app and/or the `chart-vX.Y.Z` tag family only half-matches; (b) Renovate fetch mechanics gap; (c) nothing to fix, notes simply unavailable — taken: (a/b merged) R1 PROVED the tag-family mismatch is the cause (exact-match regex needs the chart name inside the tag; no plain v-tag; no gitRef; no changelog file); donor token affirmatively ruled out (PR #349 evidence); embedding unreachable by config — C01 added the link-only changelogUrl — resolved
- 2026-12-15 · reversible · Should C01 proactively add a `changelogUrl` for reloader? — options: (a) only if research shows link-only is the honest ceiling (AD-214 shape); (b) never add a second link when sourceUrl can embed — taken: (a) — R1 showed embedding is unreachable by config, so the link-only enrichment IS the honest ceiling; landed in acf78364d with the census re-pin — resolved
- 2026-12-15 · reversible · Pin-test placement/shape? — options: (a) `tests/renovate/reloader-pin.sh` asserting the single `version:` under the reloader key equals 2.2.21 + no stale pin; (b) no pin test — taken: (a) — written by agent-test (T1-T4), red→green transition recorded in C02's dev hand-off — resolved
- 2026-12-15 · placeholder · Anything in scope beyond reporting? — options: (a) no — PR #17 merge/rebase, ArgoCD/cluster actions and the build-charts ledger stay human/CI-owned; run ends at push + PR comment; (b) broader scope on user override — taken: (a) — run ended at push + PR + card Review; PR #17 merge stays human-owned — resolved
