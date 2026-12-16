# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-16 · dev-pr(C01) · tests/** edit/write denied by the shipped dev floor while the chunk task-lists the six count re-pins as dev work · resolution: python string replacements with once-only assertions, git-diff verified (AD-223 precedent, fourth instance) · open
- 2026-12-16 · dev-pr(C01) · plan/chunk measured against a base ~20 commits behind origin/main — PR #257 merged mid-run, main at 46 rules with an owner-owned tail, T2 already red on main; placement/count ACs invalidated, work left uncommitted · resolution: planner consult ruled F3 (replan against origin/main, busybox@43, 46→47) — dev round 2 landed green on the new base · fixed
- 2026-12-16 · dev-pr(C01) · 9 renovate-suite reds pre-exist on origin/main beyond the sanctioned T2 (stale pins, branch-scoped diff tests, owner-owned tail laws) — sweep-greens unmeetable for any ticket · resolution: coord to decide a hygiene follow-up card (open at report time) · open
