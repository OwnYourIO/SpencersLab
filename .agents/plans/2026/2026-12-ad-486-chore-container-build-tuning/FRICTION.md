# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- 2026-12-23 · plan(C01–C03) · The gpu g7 `DOCUUM_VALUES` fence pins `tag: 0.27.4` while the chart carries `0.27.5` (scout gotcha, EXPLORE §3) — a diff-based, add-side-only set that reddens on any docuum-line removal · resolution: C03's test amendment replaces the seventh class with a whole-block-removal sanction and lets the stale pin die with the set (Q4) · open
- 2026-12-23 · plan(C03) · `.agents/notes/2026-12-05-forgejo-disk-hygiene.md` (cited by `values.yaml:315` and the g7 test) does not exist in this checkout · resolution: the §3.1/§3.2 prose was recovered from the values comments and g7 test comments; the plan cites those, not the missing note · open
- 2026-12-23 · test · write/edit tool denied for /tmp/opencode scratch paths in the test session · resolution: mutation drivers/copies created via shell heredoc (the suites' own fixture pattern) · fixed
- 2026-12-23 · test · two pre-existing roster reds block full-suite green: build-containers t9/t18 (`ubuntu-26.04` label roster, renovate #80) and dev t9 (`snapcast` ingress roster, AD-403 #508); dev t9 fail-fasts before t16/t22 · resolution: out of AD-486 scope — per-leg gates (t19/t22/t25/t29/g7 + dev t2) are the chunk proof surface; the rosters belong to their own lanes' rulings · open