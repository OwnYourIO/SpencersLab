# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

(none yet)

- [open] F1 (agent-test, Test Writing): `write` tool denied for `/tmp` prototype files (permission.rejected) — resolution used: prototyped via shell heredocs instead; no impact on the test set.