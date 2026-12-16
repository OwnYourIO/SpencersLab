# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-15 · dev(C01) · test-vs-test conflict: github-runners-hold-rule.sh T2 dynamically pins hold==cat[0]-1, docker-changelog-rule.sh T2 pins docker==index-40==cat[0]-1 — no insertion position satisfies both; dev blocked, nothing committed · resolution: routed SILENTLY back to test_session (ses_d82bffc94ffem1EPX2L8ZU4a3t) per pipeline-gates validation_at_fault; test session adjudicates the minimal repair · open
- 2026-12-15 · research(plan) · GitHub API rate-limit hit mid-run on the 29.10.2 commit-history leg · resolution: webfetch alternate egress + master-template best guess, recorded as OQ-R1 (merge-time stamp re-discharge re-verifies gid-2375) · ignored
- 2026-12-15 · research(plan) · renovate `data/source-urls.json` path moved to `lib/data/` at 45.28.5 — old path 404s · resolution: recorded in RESEARCH.md Adjacent section · ignored
