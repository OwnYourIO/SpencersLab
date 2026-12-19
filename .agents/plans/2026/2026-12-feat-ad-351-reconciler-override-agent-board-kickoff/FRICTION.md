# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- YYYY-MM-DD · <role>(<chunk>) · <what happened + impact> · resolution: <what the agent did> · open
- 2026-12-18 · plan(C01-C03 fold) · coord's STATE.json `updated_at` stamp (22:25) ran ~5 min ahead of the workspace clock the planner read (22:20/22:21) — coord stamps drifted, display-only, no verdict depended on it · resolution: planner kept the coord's newer stamp rather than regressing it; coord stamps henceforward from a fresh `date` read · ignored
- 2026-12-18 · dev(C03 r2) · round-2 revert used `git checkout -- .` — broader than the dev's own edits — and discarded the coord's uncommitted STATE.json edit (the C03 round-1/2 records) · resolution: unrecoverable from git; coord re-recorded C03 state from the dev hand-backs; dev instructed henceforward to revert only its own paths · open
- 2026-12-18 · dev(C03 r2) · round-1 probe omitted agent-perms from its battery, so A15's conflict was invisible until round 2 · resolution: full battery run in round 2, complete red list established · ignored
- 2026-12-18 · test(plan) · forge list endpoints ignore their sha/run filters on this build — a sha-scoped `list_workflow_runs` returned all 2230 runs, and the MCP `get_workflow_run` run_id differs from the list run number · resolution: per-run REST reads on the top run ids, keyed on commit_sha + prettyref for the binding proof · ignored
