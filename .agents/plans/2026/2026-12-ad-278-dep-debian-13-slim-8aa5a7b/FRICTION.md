# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-16 · test(C02) · tests/coder-workspace/image-structure.sh red at base with 7 pre-existing failures: its c2 leg requires the `# renovate:` Dockerfile annotation cf-95 (f9a08f133) removed without retiring the suite leg, contradicting C02 AC3; plus 6 stale c3 ARG pins — C02's "suite passes" AC unreachable in chunk scope · resolution: planner consult amended C02 AC2 to an unchanged-red-set gate (c2 digest leg green + no NEW red beyond the base 7); suite repair logged as owner's call, offer folds into the run-end report · open
