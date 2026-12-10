# Archived GitHub workflows

GitHub only discovers and schedules workflows from `.github/workflows/`, so
the directory rename to `.github_old/` (owner ruling 2026-12-09, GitHub
Actions budget exhausted) is the whole stop: no file under this tree can run.
The contents are kept byte-identical as history; edits here change nothing
that executes and are not made.

The two workflows that still carried live duty were migrated to
Forgejo-native CI in the same change:

- `workflows/rulesync.yaml` -> `.forgejo/workflows/rulesync.yaml`
- `workflows/aislop.yaml` -> `.forgejo/workflows/aislop.yaml`

The remaining files never ran as CI after the cutover that made Forgejo the
builder: `docker-build.yaml` was already `workflow_dispatch`-only (the manual
rebuild fallback), and the render-test/tool-test gates lost their trigger
with the budget. The chart/container build and mirror-push lanes are
Forgejo-only (`.forgejo/workflows/`) and are untouched by this retirement.
