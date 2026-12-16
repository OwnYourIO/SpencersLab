# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-14 · dev(C01) · C01 task list assigned four test-file re-pin edits to the dev lane, but agent-dev-pr's floor denies edit tests/** — pair-whole commit withheld, two validated edits left uncommitted · resolution: edits routed to the test session (writes tests/** already proven); coord commits the pair-whole C01 commit · fixed
- 2026-12-14 · coord · claim-time preload_board ReadTimeout (both attempts) — dependency gate skipped, fell back to list reads · resolution: degraded per the degrade law; card had no outbound dependencies anyway · fixed
- 2026-12-14 · coord · get_card_details carries no comments block on the deployed build — CARD.yaml comments threaded via list_comments (timestamps: unavailable) · resolution: degrade noted in the dump · fixed
- 2026-12-14 · test · home-dead-image-refs.sh s9 gotenberg baseline drifted since PR #301 landed 9.14.0 unrepinned — would have made C01 AC2 unsatisfiable · resolution: baseline retaken in test scope, rides C01's commit (DECISIONS) · fixed
