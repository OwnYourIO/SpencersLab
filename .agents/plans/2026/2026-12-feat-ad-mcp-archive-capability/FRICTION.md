# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- none yet
- 2026-12-16 (coord, AD-284): PR-body.json write into the ticket folder denied by the coord edit grant (its four record files only) — the pipeline-push-pr curl `-d @file` transport was unreachable. Resolution: created PR #357 via the `global-forgejo` MCP `create_pull_request` tier with the inline body (same envelope content incl. the end-state blocks and card-link footer); effect verified by read-back. Open — owner may widen the coord grant or route PR bodies through a subagent write.