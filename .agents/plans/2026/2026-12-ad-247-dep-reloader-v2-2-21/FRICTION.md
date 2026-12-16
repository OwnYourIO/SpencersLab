# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-15 · dev(C01) · agent-dev-pr's deny floor `edit .agents/plans/*/*` blocks writing the chunk's own Files-in-scope artifact (PR-COMMENT.md); the coordinator's grant is likewise narrow (STATE/DECISIONS/FRICTION/QUESTIONS/CARD only), so no role on this lane can create a new .md in the ticket folder mid-chunk · resolution: coord recorded the posted body verbatim in DECISIONS.md D7 as the AC2 equivalence record; the posted PR comment (id 2496) is the deliverable · ignored
- 2026-12-15 · test(plan) · tests/renovate/chart-yaml-legs.sh header comment (:22-33) carries pre-existing stale census figures (23/8 across 38 rules) that diverge further after the re-pin · resolution: left untouched as out-of-scope of the re-pin; flagged for coord · ignored
- 2026-12-15 · test(plan) · tests/renovate/external-dns-changelog-rule.sh is pre-existing red at merge-base (T3/T4 pin cf-223-era counts and expect the external-dns edit inside the branch diff, but it already landed on main) · resolution: red before and after, not this run's to fix · ignored
- 2026-12-15 · dev(C02) · plan's Commands expect `helm template charts/base` to pass directly, but the chart's gitignored subcharts (charts/**/charts) are absent in a fresh worktree and the leg fails at base too (verified via stash) · resolution: `helm dependency build charts/base` before the template leg (gitignored dir, no repo change); plan Commands worth a one-line note for future chart chunks · ignored
- 2026-12-16 · dev(C01 rebase) · origin/main moved twice while the rebase was in flight (concurrent AD-248/AD-228 pipeline merges) · resolution: re-fetched mid-task, rebased onto the true tip 0c80547c6 · ignored
- 2026-12-16 · dev(C01 rebase) · main's chart-yaml-legs.sh k11/k15 was stale/red on main (AD-248/AD-228 re-pinned forgejo-renovate.sh to 45 rules but not the census — pair-whole omission) · resolution: this branch's re-pin to the true post-rebase state (45/26/13/1) repairs it on merge · ignored
