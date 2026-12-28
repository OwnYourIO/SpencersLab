# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-27 · agent-deploy(Initial Deployment) · git merge origin/main permission-denied, branch left behind main · resolution: left as-is; PR read-back shows mergeable: true, no conflict · open
- 2026-12-27 · agent-deploy(Initial Deployment) · writing PR-body.json into the ticket folder denied · resolution: authored body under /tmp/opencode and POSTed from there; coord to persist into the ticket folder · open
