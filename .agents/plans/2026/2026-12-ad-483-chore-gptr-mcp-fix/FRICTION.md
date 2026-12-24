# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

## F1 (open) — c04-embedding sibling guard red on baseline despite plan AC4 expecting green
Cause: AD-437 drift — the guard counted every `openai/`-prefixed row (now 10 after nine legitimate additions), asserting exactly one.
Resolution used: test session diagnosed it as a test fault and repaired mechanically (served-id identification, substantive assertions preserved), own commit f86b41757, revertable if ruled out of scope.

## F2 (open) — readonly-forgejo list_workflow_runs returns a text envelope, not JSON
Resolution used: read back via get_workflow_run / list_action_run_jobs instead.

## F3 (open) — coord compound shell chains denied by the literal-prefix matcher (`git log … && git show …` rejected)
Resolution used: split into separate single-command shell calls.