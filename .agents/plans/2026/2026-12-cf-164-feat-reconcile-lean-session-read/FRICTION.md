# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- 2026-12-02 · coord(intake) · Claim-time `preload_board` carried ~216 KB of unconsumed checklist trees: the deployed wekan-mcp build advertises no `with_checklists` arg, so the lean-read the boards skill's per-tick input 1 wants is unavailable on the running build · resolution: recorded as friction evidence for THIS card's subject (AD-164 is the lean session-state read); the new tool must not reintroduce an unbounded read — C01 caps the response with overflow counts. · open
- 2026-12-02 · plan · One read-only scout session (EXPLORE.md) ran for the `Exploration` stage which the LIVE card checklist has UNCHECKED (the launch brief asserted the nine-stage default) · resolution: kept as evidence, treated in the plan's read order as an unsanctioned-by-the-card artifact (see DECISIONS "Exploration-overrun correction"); no writes, cost = one session · open (harmless; recorded so the brief-vs-card gap is not re-hit)
