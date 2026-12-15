# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- 2026-12-14 · test(C01) · stale plan premise: plan/chunk said packageRules count is 38, live renovate.json carries 39 (AD-221 #296 landed the 39th without re-pinning t8) — suite red against the unedited file · resolution: t8 re-pinned 38→39 (pair-whole law, rides the dev commit); plan-of-record text left alone, chunks/C01.md ## Test notes carry the correction · fixed
- 2026-12-14 · test(C01) · tests/renovate/external-dns-changelog-rule.sh red on main independent of C01 (T3 needs a live base..HEAD diff — its cf-223 edit already merged; T4 census pins 38/8 vs actual 39/9) — stale contract suite from a merged wave, not C01's to fix (one branch one concern) · resolution: left as-is; rides the PR ## Open questions block for the owner's follow-up call · open
- 2026-12-14 · review(C01) · readonly-forgejo get_file_content lost one reply mid-call on a large payload; result shape is {Result: "<file text>"} (the AD-214 "double-JSON-encoded" note) · resolution: plain retry succeeded · fixed
- 2026-12-14 · dev(C01) · `pkill -f "http.server 8767"` matched the invoking shell's own command line and SIGTERM'd the whole command before commit ran · resolution: re-ran with a bracket-escaped pgrep pattern; no state lost (commit re-run clean) · fixed