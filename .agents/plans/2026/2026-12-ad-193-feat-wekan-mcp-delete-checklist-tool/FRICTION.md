# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-17 · explore(explore) · card text predates AD-284's 20+21→20+23 registry move (card says 41→42 tools; measured base 20/23/43) · resolution: registry-parity measured evidence in EXPLORE §0; plan adopts 44=20+24 · fixed
- 2026-12-17 · research(research) · docs.meteor.com JS-rendered prose resisted grep · resolution: grounded hook semantics in the API reference line + upstream code itself · fixed
- 2026-12-17 · test(C01) · card-activities.sh a1 + create-card-position.sh t2 carry the same AD-284 count drift (red at stashed base, outside the plan's two-pin list) · resolution: coord ruled ABSORB — D4-style dated re-pin routed back to the test session · fixed
- 2026-12-17 · coord(write-back) · Priority stamp unavailable — the NUMBER field needs raw REST (set_card_custom_field cannot express JSON numbers) and the coord carries no raw-REST grant · resolution: skipped the optional stamp, recorded here · ignored
- 2026-12-17 · coord(bookkeeping) · git interpret-trailers via $(...) command substitution denied by the shell floor · resolution: trailer carried as the final -m paragraph, git parses it as a trailer — verified with git log --format=%(trailers) · fixed
- 2026-12-17 · deploy-watcher(step-10) · get_workflow_run's run_id is the DB id, not the parenthetical run number — first read returned unrelated runs · resolution: use the id before the parentheses · fixed
- 2026-12-17 · deploy-watcher(step-10) · build PR containers (wekan-mcp) job 13306 failed with a docker-daemon 401 (Get https://git.spencerslab.com/v2/: unauthorized) ~0.7s in — registry-auth layer (FORGE_PUSH_TOKEN-class identity), before any build logic; not diff-addressable · resolution: no fix round routed (owner/infra call); PR #386 carries the note; verified-depth claim stands at "PR open, review it there" until a re-read flips green · open
