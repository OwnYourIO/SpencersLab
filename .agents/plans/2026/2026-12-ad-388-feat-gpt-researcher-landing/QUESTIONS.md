# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- YYYY-MM-DD · <rung: research|placeholder|reversible|planner|user> · <the question> — options: <a | b | c> — taken: <the answer picked + one-line why> · <open|resolved>
- 2026-12-19 · user · gptr-mcp image-pin routing — the hivetools entry pins `ghcr.io/ownyourio/gptr-mcp:main`, but the fleet enumeration has NO ghcr leg (forge-only) and ghcr probe shows the tag absent (403; siblings 200 via out-of-band owner publishing) — options: (a) owner publishes gptr-mcp to ghcr out-of-band before merge (sibling precedent, entry shape stands) | (b) repin entry to `git.spencerslab.com/curatedforest/gptr-mcp:main` (forge fleet output) | (c) add a PUSH_CONTAINER_GHCR leg (owner-side) — taken: **OWNER RULED (b), "use the git.spencerslab.com repo"** (owner-direct message) — agent-dev repinning the entry, riding PR #476 · resolved
- 2026-12-19 · reversible · base catch-up path (branch was 4 behind origin/main, mergeable=true) — options: coord merges origin/main into the branch | sanctions FETCH_HEAD | accept behind-but-clean — taken: coord ran `git merge origin/main` (the coord git row covers base-into-branch), clean auto-merge, pushed d7736df09 · resolved
- 2026-12-19 · user · Q4 seat fill — owner supplied the real Bitwarden item UUID `459f86be-…002b1aaa` for the `gpt-researcher-llm-key` seat (owner-direct message) — taken: agent-dev swapping the placeholder in custom-values/dev, riding PR #476 · resolved
