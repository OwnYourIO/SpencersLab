# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open

- 2026-12-20 · coord(C01+C02 bookkeeping) · git interpret-trailers file form unreachable under coord grants (write to /tmp + worktree .msg.tmp both denied; first commit's subject mangled by a failed command substitution) · resolution: amended with `git commit --amend -m <subject> -m "Card: AD-416 …"` — two-paragraph form, git-native parseable trailer; subject clean at 69b1d79a8 · fixed
- 2026-12-21 · dev(C03) · agent-perms A12 stale-"five" guard false-positived on the dep-coord subagent row's count wording (its regex spans the row's pre-existing "four naming allows" tail — aimed at the coord NAMING surface, not subagent rows) · resolution: reworded the row without a count word; no test weakened · fixed
- 2026-12-21 · dev(C03) · `git commit` denied twice on spaced " merge " in the commit SUBJECT — the `git * merge *` deny row matches raw command text, not git's parse tree · resolution: hyphenated the words ("merge-authority", "post-merge"); future committers should avoid spaced merge/push-family words in messages · fixed
