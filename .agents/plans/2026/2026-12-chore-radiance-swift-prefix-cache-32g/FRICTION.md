# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-14 · agent-test(C01) · fresh worktree lacked the radiance chart dependency, pytest's helm-guarded legs would mass-skip · resolution: `helm dependency build charts/radiance` before suite runs (cf-218 pattern; charts/**/charts gitignored) · open
- 2026-12-14 · agent-test(C01) · 16 pre-existing suite failures on this tip from a retired `.github/workflows/radiance-render-tests.yaml` reference — unrelated to C01 · resolution: recorded in test_results.json baseline so review does not misattribute them · open
- 2026-12-14 · agent-dev-pr(C01) · plan C01 tasks 2-6 assign edits to charts/radiance/tests/** (radiance_testlib.py, receipt_gate.py) but the agent-dev-pr floor denies edit there — plan-vs-permission-matrix contradiction, 2 denied attempts · resolution: coord routes tasks 2-6 to the test session (owns charts/**/tests/**), dev finishes the single commit — mechanical routing, no user question · fixed (routing landed, chunk APPROVED)
- 2026-12-14 · agent-review(final) · fresh worktree also lacked charts/base dependencies — scrape_annotations legs red until `helm dependency build charts/base` · resolution: built the dep, legs green; same class as the radiance dep-gap item above · fixed
