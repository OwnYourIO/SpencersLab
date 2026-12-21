# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-19 · dev(C01) · Q6 drive-by on tests/wekan-mcp/README.md denied — agent-dev's block denies edit on tests/** while the chunk/launch assigned the drive-by to dev · resolution: replacement text drafted, repair routed to the test session (tests/** write surface) · open
- 2026-12-19 · test(C01) · five test batteries carry hard-coded registry counts (delete-checklist.sh, custom-field-mgmt.sh, preload-folds.sh, plus tools.sh/create-card-position.sh) that redden on the sanctioned +1 beyond the AC6 seven — not re-pinned at authoring · resolution: mechanical re-pin round routed silently to the test session · open
- 2026-12-19 · plan(C01) · plan's doc sweep missed skills/wekan-api/SKILL.md, whose count claims the AC6 parity arms scan · resolution: dev added it to the re-pin wave (recorded deviation) · open
