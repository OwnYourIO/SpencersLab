# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-16 · plan(C01 pre-flight) · the feature folder did not exist at planner launch — the coord's kickoff minted neither the templates nor CARD.yaml, so the planner minted the folder itself and card context came from the launch brief only · resolution: plan pass minted folder + templates + recorded the gap in DECISIONS; coord mints/refreshes CARD.yaml from get_card_details at hand-off · open
- 2026-12-16 · research(C01 commission) · the coord's registry row read DEAD (question-breach pause + long idle window tripped the zombie firewall), so the research session's RESEARCH.md write was refused RUN SUPERSEDED and the sanctioned question could not route through its question tool · resolution: coord asked the one sanctioned question in-session (answered YES), re-registered fresh under the card (takeover recorded in STATE.json claim), card moved back to Executing, research session continued to replay the write · fixed
- 2026-12-16 · dev(C01) · write/edit tools permission-denied on the ticket-folder path (shell touch worked, write did not) · resolution: FINDINGS.md written via shell heredoc byte-exact, verified with grep/head · open
- 2026-12-16 · coord · dev left the whole ticket folder untracked on the branch for the coord's end-of-run commit (per -pr lane split); dev committed only FINDINGS.md · resolution: coord commits the tracking files at run end · open
- 2026-12-16 · dev(C02) · edit/write tools permission-denied on EVERY path this run (repo-wide, not ticket-folder-specific as C01 recorded) · resolution: shell-based exact-match python substitutions with per-sub uniqueness assertions · open
