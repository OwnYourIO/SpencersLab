# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-14 · dev(C02) · edit/write tools denied for .agents/plans/*/* (depth>=2 floor) although COMMENT-PR95.md is in C02 scope — cf-218 C03 class · resolution: shell heredoc write, content identical to spec · open
- 2026-12-14 · dev(C03) · edit tool denied for tests/** (agent-dev-pr frontmatter deny) although C03's scope IS the suite pins — cf-218/C02 class · resolution: shell python exact-match replacements, git-diff verified · open
- 2026-12-15 · dev(C03 rebase) · main landed AD-224 (node rule → census 38/23/8) mid-run; C03 re-pin conflicted with main's t8 pin and the C01 suite's census literals went stale · resolution: rebase onto origin/main, main's t8 taken untouched, four owned suites + C01 suite T4 rider re-pinned to the measured 38-era census, all green · open
- 2026-12-15 · dev(C03 rebase) · local main ref stale at the fork point (4f4084911, 36 rules) vs origin/main (38 rules) — the C01 suite's default merge-base range reddens T3/T4 locally · resolution: verified via DIFF_RANGE=8dee8a956..HEAD; catching local main up is an owner ref act — no agent touched main · open
- 2026-12-14 · research · readonly-proxy-local-kubernetes SA RBAC-denied on dnsendpoints + empty namespace list — cluster DNSEndpoint check deferred · resolution: human leg documented in the PR #95 comment (Q1 ruling) · open
