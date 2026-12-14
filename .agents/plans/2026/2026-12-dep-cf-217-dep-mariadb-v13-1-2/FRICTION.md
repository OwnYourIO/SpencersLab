# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-14 · research(plan) · global-searxng timed out on the first parallel batch (server reconnect); single research round lost its first search wave · resolution: retried single-call and succeeded — no workaround needed · ignored
- 2026-12-14 · coord(kickoff) · an OWNER NOTE comment (2026-12-12, prefer existing changelog sources) rode the card but was invisible at intake: the launch brief carried no comments and the deployed get_card_details build ships no comments block · resolution: surfaced by the post-plan list_comments read; content agrees with the Round 1 stance (C02 uses existing sources, reconstructs nothing) — no replan · ignored
