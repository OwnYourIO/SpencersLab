# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- F1 (test session, resolved): first PR-list read filtered the wrong response key (`res.data`) and saw 0 PRs — re-read the raw `Result` shape before trusting the negative (D88 negative-result rule); confirmed 48 open PRs, none on this head. Resolution: raw-shape re-read; status: ignored (workaround recorded, no repair owed).
- F2 (deploy watcher, resolved): `list_workflow_runs` prints `#<db-id>` while `get_workflow_run` wants the db id — the web-URL run number resolves to unrelated runs. Resolution: pass the `#<db-id>` value; status: ignored.
- F3 (deploy watcher, OPEN): aislop PR gate logged `Scope: 0 changed vs origin/main file(s)` on a PR with a real 12-file diff — the run was green with a clean 100/100 receipt, but if scope detection under-detects on this forge the gate is vacuously green. Candidate: its own follow-up card (owner's call via the friction ladder).
- F4 (coord, resolved): the pinned curl transport's compound `POST .../issues/446/comments` shape was permission-denied on the coord shell rows twice; the pinned repo-endpoint probe answered 200. Resolution: the close-out comment rode the `global-forgejo` MCP `create_issue_comment` tool (the coord family's explicit write-tier row) instead; status: ignored (worked, recorded for future close-outs).