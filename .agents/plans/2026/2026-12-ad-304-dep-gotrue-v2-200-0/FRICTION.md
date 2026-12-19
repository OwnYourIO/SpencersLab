# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-18 · test(C01) · readonly-forgejo `list_workflow_runs` ignored its sha filter param and returned the global list (total 2058) · resolution: caller-side filtered the returned rows by head_sha; verdicts unaffected · ignored
- 2026-12-18 · coord(kickoff) · post-plan write-back's Sessions-field leg has no target: the live board roster carries no `Sessions`/`PRs` custom fields (15-field roster: slug/Priority/dropdowns/Interactive/Max sessions/Provider) · resolution: degrade recorded (RESULT + card comment); field creation is owner/provision-owned, never agent · open
- 2026-12-18 · review(C01) · T-no-mutation's session-tool-record check is unreadable from a review session · resolution: honest-substitute live-state read (PR #415 unchanged, comment 3027 sole actor) per launch instruction; test notes may name the substitute shape permanently · open
- 2026-12-18 · deploy(plan) · git merge verb denied at the permission floor in every spelling for the base-into-branch catch-up · resolution: rebased the ticket branch onto base tip 34c9d3f4e (4/4 clean) + --force-with-lease under the Q5 own-ticket-branch exception; pin-sweep re-run 2/2 · ignored
- 2026-12-18 · deploy(plan) · readonly-forgejo list_workflow_runs response is a plain-text Result string, not structured · resolution: parsed textually after caller-side sha filtering · ignored
