# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-18 · test(C01) · readonly-forgejo get_workflow_run takes the database id while list_workflow_runs prints URLs keyed on the run NUMBER — the two differ, so the first CI read-backs hit the wrong runs · resolution: read the display `#` id as the run_id (2191/2192) · open
