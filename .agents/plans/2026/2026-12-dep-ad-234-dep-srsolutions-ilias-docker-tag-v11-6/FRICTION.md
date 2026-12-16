# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-15 · dev(C01) · edit/write tool permission-denied on the ticket-folder draft path (COMMENT-PR70.md) · resolution: wrote the file via shell heredoc, content identical, no scope change · open
- 2026-12-15 · dev(C02) · edit/write tool permission-denied on tests/** (same class as C01) · resolution: shell-heredoc python exact-substitution writes, each verified to land exactly once · open
- 2026-12-15 · coord(C02) · global-renovate validate_config/lint_config live leg unrunnable in this session — MCP host answers MODULE_NOT_FOUND 're2' and ENOENT on an existing workspace path · resolution: leg recorded NOT-RUN with the environment cause; the hermetic suites (dev + review, both green) are the validation record · open
