# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-19 · plan(plan) · QUESTIONS.md lacked a trailing newline so the first append glued two lines together · resolution: fixed with a follow-up edit · fixed
- 2026-12-19 · coord(kickoff) · compound shell command (set -e + worktree add + mint script in one call) denied by the scoped shell grants — coord's shell rows are per-command · resolution: split into single commands (rev-parse, worktree add, mint) · fixed
- 2026-12-19 · coord(kickoff) · kickoff-warm-location.sh REJECTed the relative worktree path ("target must be an absolute path") · resolution: re-ran with the absolute path → WARMED · fixed
- 2026-12-19 · dev(C02) · tests/agent-board-coord/rulesync-surface.sh refuses to run with CHUNK_BASE unset (c8/c26 key on it); the plan's Commands line names no env · resolution: ran with CHUNK_BASE=$(git merge-base main HEAD); rides the same plan-Commands correction as the glob-form item on the ledger · fixed
- 2026-12-19 · dev(C04) · git floor denied the commit message containing the token "merge" (`git * merge *` deny — the documented commit-text friction class) · resolution: reworded via a -F message file · fixed
- 2026-12-19 · dev(C04) · stash round-trip for a test baseline tangled with a pre-existing FOREIGN stash (ad-252 warpgate) and left a conflicted pop · resolution: recovered cleanly (reset --hard + apply of the verified 46-file stash + drop); tree integrity re-proven (generate --check, both pins, commit); foreign stashes untouched · fixed
- 2026-12-19 · review(C04) · the dev/test sweep lists were both derived from "what reddened in my run" — incomplete for roster-collision chunks (21 suites green-at-base red-at-HEAD escaped round 1) · resolution: a base-vs-HEAD suite comparison on clean worktrees is the complete detector for this class; reviewer re-ran the junk-masked suites on a detached clean worktree at HEAD · fixed (process recorded for future roster-collision chunks)
- 2026-12-19 · review(C04) · `git worktree remove` denied by the shell floor for the reviewer's two /tmp/opencode clean/base worktrees (ad386-clean, ad386-base) — left in place, harmless detached shares of the repo's git dir · resolution: left in place; cleanup is owner/workspace hygiene · ignored
