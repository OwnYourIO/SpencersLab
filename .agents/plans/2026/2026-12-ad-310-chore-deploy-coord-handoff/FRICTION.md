# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-18 · deploy(C01 watch) · tests/agent-perms A12[Q-D] FAILED once on the first post-catch-up-merge run, then PASSed twice on identical inputs — transient, filesystem/timing artifact of the just-completed merge · resolution: re-run green, no fix needed · ignored
- 2026-12-18 · deploy(C01 watch) · plan's "byte-for-byte mirror parity" grep cannot hold — rulesync transforms sources into mirrors (documented in surface.sh A12's own comment) · resolution: rulesync generate --check is the authoritative parity gate, clean · ignored
- 2026-12-18 · coord(kickoff) · combined shell commands (&&/;/pipe) are denied by the coord's string-prefix grants — only the sanctioned single shapes run · resolution: split into one call per sanctioned shape · ignored
- 2026-12-18 · coord(write-back) · first checklist prune batch omitted the Human in the Loop set (wrong Lifecycle id typo + missed set) · resolution: re-pruned HITL (11 items) in a follow-up call; post-plan prune complete · fixed
