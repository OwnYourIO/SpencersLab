# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open

- 2026-12-20 · coord(C01+C02 bookkeeping) · git interpret-trailers file form unreachable under coord grants (write to /tmp + worktree .msg.tmp both denied; first commit's subject mangled by a failed command substitution) · resolution: amended with `git commit --amend -m <subject> -m "Card: AD-416 …"` — two-paragraph form, git-native parseable trailer; subject clean at 69b1d79a8 · fixed
