# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open

- 2026-12-18 · deploy(deploy-watch) · readonly-forgejo list_workflow_runs labels runs by display id (#2266/#2267) while get_workflow_run's run_id is the database id — first read with database ids returned unrelated runs · resolution: re-read using the display ids from the list response · fixed
