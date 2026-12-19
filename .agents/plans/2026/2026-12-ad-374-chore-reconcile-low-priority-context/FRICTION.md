# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-19 · plan(plan) · templates/PLAN.md briefly moved during folder mint (self-inflicted path slip); no data lost · resolution: restored byte-identical before any write, git status clean · fixed
- 2026-12-19 · explore(plan) · readonly-global-wekan MCP server unreachable from session (headless service DNS ENOTFOUND) · resolution: probed via dev-boards instead · fixed
- 2026-12-19 · test(C01) · tests/cf194/c09-boards-prose.sh p8 stale-red on main itself (AD-296 #419 Q15 blank-defaults text moved without re-pinning the needle) · resolution: excluded from t3 subprocess legs, S7 pinned directly by t3's exact-count leg; follow-up repair card proposed to owner · open
- 2026-12-19 · test(C01) · rulesync-surface.sh/agents-md.sh refuse to run without CHUNK_BASE and flag the untracked ticket folder · resolution: ran with the harness's suggested CHUNK_BASE invocation, added the once-per-ticket plan-folder admit (AD-314 precedent) · fixed
