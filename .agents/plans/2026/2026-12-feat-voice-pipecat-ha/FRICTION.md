# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- 2026-12-23 · plan · coord shell denied + leg-2 not run: no Session origin line, so session origin is UNRESOLVED and coord_session/worktree could not be recorded from live reads. · resolution: recorded honestly as null/UNRESOLVED in STATE.json per the launch instruction; run proceeded uncommitted in place. · fixed
- 2026-12-23 · plan · Bitwarden UUID f850f03a-eeb6-4984-98e6-b529016195b8 appears nowhere in the repo — the custom-values/dev comment says the id "has not been handed off"; the user's 2026-12-23 hand-off is the first record of it. · resolution: C01 filled all three home-assistant keys, verifying against the file comment's one-id-serves-all-three rule before writing. · fixed