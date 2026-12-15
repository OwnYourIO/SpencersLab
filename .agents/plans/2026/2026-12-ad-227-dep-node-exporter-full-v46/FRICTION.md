# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-14 · coord · `git interpret-trailers` invocation misuse corrupted the worktree's `.git` gitfile (a `--in-place … .git` call appended the trailer text into the gitfile itself; the helper then failed on every later invocation with "gitfile does not point to a valid repository"). The bookkeeping commits cba18ea04/2e83236dd could not carry the `Card: AD-227` trailer, and plain git in the worktree needs `--git-dir=/home/coder/SpencersLab/.git/worktrees/ad-227-dep-node-exporter-full-v46 --work-tree=<wt>` until the gitfile is rewritten. Impact: cosmetic — the chunk commit 304f9606fa carries the trailer (dev added it correctly). Owner fix: rewrite `.git` to the single `gitdir:` line (write grants block agents), or `git worktree remove` at cleanup. · resolution: completed all git legs via explicit --git-dir flags; did not hand-type the forbidden trailer footer · open
- 2026-12-14 · coord · WeKan MCP flaky during kickoff: `list_lists` ReadTimeout ×2, `preload_board` 503, succeeded on retry; `get_card_details` comments block absent from the deployed build's answer (pre-cf-169) so CARD.yaml renders `comments: {items: [], timestamps: unavailable}`. · resolution: retried once per the degrade law, rendered honestly · ignored
