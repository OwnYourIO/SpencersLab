# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- none — no agent reported friction through C01 (plan Q2's rulesync-deny contingency did not materialize: `rulesync generate` ran clean in both the test and dev sessions)
- 2026-12-18 · deploy-watcher(step-10) · `readonly-forgejo get_workflow_run` keyed by the run NUMBER (the second figure in the list line `#<db-id> (run number <n>)`) silently returns a DIFFERENT run's data — a mis-keyed parse that reads as success · resolution: re-read with the db id (the first figure); the db id is the key · ignored (accepted — forge-side behavior, documented here for future readers)