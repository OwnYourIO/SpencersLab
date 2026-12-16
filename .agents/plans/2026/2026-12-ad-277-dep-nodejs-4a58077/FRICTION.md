# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open

- 2026-12-16 · research(pre-chunk) · Renovate source-urls.json path guess `data-files/` 404'd; blob fetch needed `-L` for the 307 CDN redirect · resolution: real path `lib/data/source-urls.json` found via git-tree listing; `-L` on the fetch · ignored (worked around inline)
- 2026-12-16 · dev-pr(C02) · C02-tests.md's "paste T3 evidence here" instruction is unwritable under the same `.agents/plans/*/*` floor (paste-shaped repeat of the C01 item) · resolution: outputs carried in the dev RESULT + STATE.json `c02_t3_evidence`; reviewer re-runs the tools as independent proof · open
- 2026-12-16 · dev-pr(C01) · chunk's artifact path (`.agents/plans/<ticket>/PR277-COMMENT.md`) is denied by the agent-dev-pr edit floor (`.agents/plans/*/*` deny) — plan wrote the path without the floor check; cf-207 precedent had no ticket-folder artifact · resolution: artifact staged at worktree root (dev-writable), NEEDS_INFO escalation, coord routes the move+commit through `code-pr` (cf-106 OQ-10 sanctioned second implementer) · open
