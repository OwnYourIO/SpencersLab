# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- 2026-12-27 · plan (run -3) · the launch brief named MUST-load skills `pipeline-conventions` and `pipeline-role-plan`, which do not exist under those IDs in the skill registry · resolution: loaded the equivalents from the system MUST-load list (`agents` + `agents-role-plan`, plus `agents-sync`, `executing-plans`, `helm-bjw-s-chart`, `gitops-workflows`, `cicd`, `cicd-helm-chart-creation`, `writing-plans`) and proceeded · ignored
- 2026-12-27 · plan (run -3) · `charts/snapcast/charts/` (app-template) is not vendored in this worktree, so `helm template`/pytest fail on the missing dependency, not on chart content (EXPLORE.md §5 baseline: 11 failed / 1 passed) · resolution: recorded `helm dependency update charts/snapcast` as the first Commands step (the tarball is gitignored via `charts/**/charts`) · open