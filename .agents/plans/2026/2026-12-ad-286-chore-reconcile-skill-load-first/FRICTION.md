# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-16 · test(C01) · tests/ad-286/surface.sh t7 harness bug: unquoted $SCOPED in a bash case pattern expands to one glob with literal spaces, never matching the four scoped paths — suite unpassable by any implementation; bite check never exercised t7's green posture · resolution: validation_at_fault routed silently back to the test session for mechanical repair · fixed
- 2026-12-16 · coord+dev(C01 end-state) · PR-body.json unwritable by coord or agent-dev-pr lanes — the Route-2 envelope's required "base": "main" token trips the content-matching floor deterministically (same class as the -o base=main command-text denial), and re-wording past the floor is contract-forbidden · resolution: sanctioned-stop question to the owner; owner directed a code-pr attempt — the code-pr floor ALLOWED the write (503bb2975); lane-specific floors, not one fleet-wide wall · fixed
