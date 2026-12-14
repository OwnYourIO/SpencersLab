# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-14 · test(C01) · fresh worktree lacks built helm chart deps — t25-t28 render arms red until `helm dependency build charts/audio-ad-detection` · resolution: test session built the dep in-session before baselining; deps present for dev/review · open
- 2026-12-14 · dev(C03) · `write`/`edit` tools denied for `.agents/plans/**` while shell writes succeed — inconsistent permission surface for the dev agent on the ticket folder · resolution: draft written via shell heredoc (same content, file explicitly in C03 scope) · open
