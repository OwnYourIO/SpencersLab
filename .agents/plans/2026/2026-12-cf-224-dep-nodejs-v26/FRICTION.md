# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-14 · coord(kickoff) · first agent-research session died before writing anything (folder created, empty) · resolution: owner-directed fresh relaunch on the full brief · fixed
- 2026-12-14 · coord(kickoff) · claim-time preload_board timed out; get_card_details comments block absent on the deployed build (cf-169 lag) · resolution: degraded to direct reads (get_card/get_board/list_lists/get_checklist) + list_comments fan-out for the thread; every claim fact resolved, gate satisfied (zero edges) · fixed
- 2026-12-14 · research · global-searxng returned 503 "Server busy" on a 4-way parallel batch · resolution: sequential retries + direct webfetch of authoritative sources (nodejs.org, api.github.com, npm registry, raw.githubusercontent) — every claim covered · fixed
- 2026-12-14 · plan · container-suite t4 (hugo 0.151.0 assertion vs 0.172.2 pin) and forgejo-renovate t8 (36 rules vs 34 expected) red at the branch base, fail-fast hiding t5..t11 behind t4 · resolution: planner ran the t5-t11 subset to prove no latent reds; t8 repaired by C02's re-pin; t4 drive-by re-pin ruled into C01 by the user (batched round Q3 override) · fixed
