# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- YYYY-MM-DD · <rung: research|placeholder|reversible|planner|user> · <the question> — options: <a | b | c> — taken: <the answer picked + one-line why> · <open|resolved>

- 2026-12-23 · reversible · Which Type item does the unchecked Type checklist route to — options: chore | feat | debug — taken: chore (the launch-minted slug `ad-484-chore-gptr-retrieval-tuning` names it; card content is tuning/cleanup work) · resolved
- 2026-12-23 · research · Can the CURATE_SOURCES curator leg run on the SMALL model tier — options: pin curator to SMALL | report the binding and let the owner rule — taken: the card itself pre-rules this (pin if provable, else report); the research round answers it before wiring · open
- 2026-12-23 · research · Which SearXNG engines produced the four junk sources — options: engine attribution via live in-cluster curl with engine attribution | disable-by-category heuristics — taken: the card names live curl attribution as the settling method; the round answers it · open
- 2026-12-23 · experiment · Are embeddings actually active in the running gptr-mcp pod, and is the llama-swap embedding route live — options: verify in the running pod + probe the embedding route | enable embeddings speculatively — taken: verify first (the card forbids enabling until the route is confirmed live) · open
- 2026-12-23 · placeholder · The sourced tuning research from the board-agent session — how to obtain it — options: read from the parent session's artifacts | re-derive via research rounds — taken: coord has no sanctioned channel to the parent session (session-API grant is coord-session-scoped); the research rounds re-derive from upstream sources and repo/cluster state; the board-agent findings ride the card description itself · open