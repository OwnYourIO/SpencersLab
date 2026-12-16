# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open

- 2026-12-15 · research(plan) · `pods_list_in_namespace` answers a columnar table (Name/Status/Restarts rows), not k8s objects — a first filter pass expecting object fields missed every hit · resolution: read the columnar shape and re-query with a name regex · fixed
- 2026-12-15 · dev(C01) · `readonly-forgejo list_issue_comments` wraps its payload under a top-level `Result` key — a read keyed on items/comments saw 0 comments · resolution: read the raw response envelope shape · fixed
