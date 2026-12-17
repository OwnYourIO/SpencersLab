# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- 2026-12-16 · dev(C01) · chunk Tests assigned the re-pin family to "dev/review" but the -pr dev lane's tests/** deny floor makes it structurally impossible — only the test session holds tests/** · resolution: NEEDS_INFO routed silently to the test session with the dev's exact 6-item spec · fixed

- 2026-12-16 · plan · the coordinator's session record was not readable from the main-checkout directory listing (`session.list` on `/home/coder/SpencersLab` did not include it); the record was found via the worktree directory — the coord session lives under the worktree path, not the origin · resolution: read it with `directory` set to the worktree path · open