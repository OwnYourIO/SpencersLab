# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-11-28 · explore(C00) · session catalog lacked readonly-ai-gpu-kubernetes, live gpu-ai state ungroundable (radiance/strata pod status repo-asserted only) · resolution: EXPLORE §7 records repo-asserted state + follow-up-verify list; owner/planner treat gpu-ai live facts as unverified until C02 evidence · open
- 2026-11-28 · explore(C00) · webfetch tool mis-routed URLs (proxy artifact), host probes unreliable through it · resolution: plain curl read-only probes instead; llama/gpu-ai public hosts timed out, recorded as observed · open
- 2026-11-28 · coord(plan) · preload_board scoped payload truncated at coordinator, card count not retained for the STATE board_context stamp · resolution: stamp records cards:null + degraded note; no re-read (exactly-once claim-time rule) · ignored
- 2026-11-28 · coord(plan) · planner RESULT next_suggested named agent-dev-pr, but this run is the commit-only board-coord class · resolution: chunk loop will use agent-dev-local (class rule, pipeline-role-coord step 5a); plan text unaffected · fixed
- 2026-11-28 · test(all) · pipefail+SIGPIPE makes `printf BIG | grep -q` misfire in bash suites · resolution: here-strings/tempfiles instead of big-pipe greps (applied in llama-cutover/relocation) · fixed
- 2026-11-28 · test(all) · pre-existing reds on main HEAD: agents-md.sh c13, rulesync-surface.sh c19, gate.sh t17 (dispatcher-era legs from other unmerged branches) — plan Commands expect these suites green at final review · resolution: final-review gate quotes the named pre-existing reds as out-of-scope unless their landings merge first (DECISIONS line 2026-11-28) · open
- 2026-11-28 · test(all) · aislop ruff formatter/linter unavailable in-workspace (npx aislop otherwise clean 0e/0w) · resolution: accepted; CI leg is authoritative for formatting · ignored
- 2026-11-28 · test(all) · /tmp log-name collisions when running the four surface.sh suites concurrently · resolution: per-suite log names · fixed
