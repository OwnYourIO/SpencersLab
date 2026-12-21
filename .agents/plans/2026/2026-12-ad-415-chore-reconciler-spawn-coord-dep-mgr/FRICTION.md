# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-20 · test(plan) · feat-step10-deploy-watch t10 reddens on this ticket's untracked folder + new suite dir until committed (the suite hardcodes its own scope list) · resolution: dated scope re-pin in the test commit (AD-310 precedent) · fixed
- 2026-12-20 · coord(plan) · dev-boards build lags source: get_card_details carries no comments block (pre-cf-169) and list_card_attachments is absent from the catalog — CARD.yaml dump rendered with timestamps:unavailable and attachments:[] · resolution: degrade per the schema's fail-visible law, degrade recorded in STATE.json kickoff.card_details · ignored
