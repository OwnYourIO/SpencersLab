# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-20 · plan(plan) · readonly-global-wekan unreachable at plan time (mcp-mcp-wekan-readonly-headless.default ENOTFOUND, two attempts) — the planning-tier's sanctioned wekan read was unavailable · resolution: fell back to dev-boards get_card_details (same board/card ids, identical read shape), single-read contract honored · ignored (transient environment outage; fallback used, nothing to fix)
- 2026-12-20 · dev(C03) · chunks/C03.md edit denied (permission.rejected) though the chunk's Notes-for-dev instructs recording the mDNS finding in its review-notes section · resolution: finding reported in RESULT for coord to route · ignored (by-design permission boundary — coord-owned file; the RESULT ride is the designed channel)
