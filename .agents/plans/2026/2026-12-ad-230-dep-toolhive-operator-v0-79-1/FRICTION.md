# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-14 · test(C01) · aislop has no bash engine — the repo quality gate scores shell test files vacuously · resolution: comment-slop self-review + vacuous pass recorded in RESULT · ignored
- 2026-12-14 · test(C01) · forgejo-renovate.sh t8 red at branch base (pin 38 vs 39 rules — AD-221 #296 landed without re-pin) · resolution: coord ruled the 38→39 re-pin rides the C01 wave (DECISIONS 2026-12-14) · fixed
- 2026-12-14 · dev(C01) · coord's re-pin ruling vs agent-dev-pr's `tests/**: deny` floor — the implementer structurally cannot write the test file it was told to re-pin · resolution: mechanical-repair law — routed the re-pin to the test session (test_session), coord commits it with the ticket bookkeeping · fixed
- 2026-12-14 · coord(C01) · PR-body.json has no natural writer lane — coord edit grant is pinned to STATE/DECISIONS/FRICTION and agent-dev-pr denies `.agents/plans/*/*` · resolution: the test lane (which writes into the ticket folder by its own grant) wrote it verbatim, coord commits · open
