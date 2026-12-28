# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- 2026-12-27 · plan(C01) · The first AD-504 run's deploy launch flipped the coord session's agent to `agent-deploy` (grants flipped: no subagent, no shell, no pipeline verbs) — root cause is the generic shell row `opencode api post /api/session*` covering the `POST /api/session/{id}/agent` switch endpoint as well as session creation · resolution: this follow-up denies the `/agent*` sub-path by row (C01 workstream B), deploy work stays subagent-only · open