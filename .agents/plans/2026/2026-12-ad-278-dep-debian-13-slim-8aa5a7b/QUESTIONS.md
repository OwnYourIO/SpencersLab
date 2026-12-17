# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- 2026-12-16 · user · Q1: apply the Round-1 Renovate changelog-config fix for the debian digest dep in this run, or leave it a separate card? — options: this run | separate card — taken: THIS RUN (owner batched-round answer: "This card is supposed to handle the changelog-config fix"; plan Q1 best guess of a separate card was reversed) · resolved
- 2026-12-16 · user · Q2: name the tests/coder-workspace/image-structure.sh c2 re-pin as a merge requirement in the comment only, or do the re-pin in this run? — options: comment-only | re-pin as chunk task — taken: RE-PIN AS CHUNK TASK (owner: "Go ahead and make the needed fix too"; plan best guess was comment-only) · resolved
- 2026-12-16 · user · Q3: comment shape — decision-first condensed or fuller RESEARCH.md reproduction? — options: decision-first | full reproduction — taken: DECISION-FIRST CONDENSED (cf-207 OQ-2 precedent; matches plan best guess) · resolved
- 2026-12-16 · user · Q4: mint a follow-up card for the changelog-config fix now? — options: mint | no — taken: NO (owner: "This card is supposed to handle the changelog-config fix"; matches plan best guess) · resolved
- 2026-12-16 · planner · C02 bump-pair absorption: the c2 re-pin only stays green if the Dockerfile digest moves with it — absorb PR #2's one-line bump into this branch as one pair-whole commit? — options: absorb | dual-acceptance test pin | wait for PR #2 — taken: ABSORB (a lone re-pin or lone bump reds c2 either way; the branch reaches main only via the owner's PR merge, so the landing decision stays human; ordering sensitivity recorded in the plan's Risks) · resolved
- 2026-12-16 · planner · C02 AC2 conflict: `tests/coder-workspace/image-structure.sh` is red at base with 7 pre-existing failures (c2 annotation leg requiring the comment cf-95 removed — contradicts AC3 — plus 6 stale c3 pins), so "suite passes" is unreachable in C02's file scope. Options: amend AC2 to unchanged-red-set gate (report-only) | expand scope to repair the suite | defer C02 — taken: AMEND AC2 (test writer's lean; plan's one-branch-one-concern clause covers this class; verified identical 47/7 before and after the pair; suite repair touches six tools' pins unrelated to the debian dep — owner's call) · resolved

- YYYY-MM-DD · <rung: research|placeholder|reversible|planner|user> · <the question> — options: <a | b | c> — taken: <the answer picked + one-line why> · <open|resolved>
