---
name: cicd-renovate-changelog
description: Use when a Renovate PR has no Release Notes or shows compare links only, when you need to find the changelog for a dependency bump, or when you need the breaking, removed, deprecated or security changes between two package versions.
---

# Renovate Changelog Hunting

Find out what upstream actually says about a Renovate PR's bump, and report it as links and
version-tagged items. Never invent notes. The trap knowledge behind this skill — why Renovate's
own notes go missing — lives in `skills/cicd-dependency-management/SKILL.md`, in its section
"Renovate changelog mechanics (and the traps)": trap 1 wrong-repo `sourceUrl`, trap 2
tag-family mismatch, trap 3 the compare-links ceiling, and the `extractVersion` danger. Cite
that section; do not restate it. Its standing add-changelog-rule policy applies unchanged when a
hunt finds a source that the dep's `renovate.json` rule does not point at; the duty of applying it
on the renovate walk lives in `agents-role-dependency` (cited, never restated here).

## Inputs

Take the package name, ecosystem, old → new version and the `[source]`/`[compare]` links from
the Renovate PR body. A truncated body (the PR-body character cap) is not a dead end: read the
manifest diff through `readonly-forgejo`'s `get_pull_request_diff`.

## The ladder

Walk the rungs in order. Stop at the first rung that yields real prose. Record every rung you
skipped or that failed — the failed rungs belong in the output contract, not in a footnote.

1. **The PR body's Release Notes section.** Read it through `readonly-forgejo`
   (`get_pull_request_by_index`). A section of compare links only means the matcher failed, not
   that upstream is silent — name the matching trap from `skills/cicd-dependency-management/SKILL.md`
   instead of treating the section as a verdict.
2. **Resolve the source repository.** Use the PR's `[source]` link when present; otherwise the
   ecosystem's own registry metadata: npm `repository.url`, PyPI `project_urls`
   (`pypi.org/pypi/<pkg>/json`), the crates.io API `repository` field, a container image's
   `org.opencontainers.image.source` label, or the Go module path. Trap 1 applies here: a label
   can point at the build repo rather than the upstream.
3. **GitHub Releases plus a changelog file at the new tag**, through release-notes-mcp's
   internal fetch (CHANGELOG-first, then Releases), authenticated by the wired GITHUB_TOKEN.
   Try the tag forms `v<ver>`, `<ver>` and `<pkg>@<ver>` (the monorepo form). Not deployed yet:
   until the server lands, record the rung as failed and move on.
4. **packagetrackdev-mcp `package_changes`** — notes for every version between two versions;
   the rung for version-range sweeps. Not deployed yet: same degrade as rung 3.
5. **renovatebot.com/diffs** — `renovatebot.com/diffs/<ecosystem>/<pkg>/<old>/<new>` renders
   the upstream diff with its notes when the registries above fall silent.
6. **Web search** through `global-searxng` — release announcements, migration guides and
   security advisories for the version range.

## Output contract

Report one of two shapes, nothing else:

- **Found:** the changelog/release links, plus the breaking, removed, deprecated and security
  items with their version tags.
- **No notes found:** the failed rungs and the likely Renovate cause, read against the traps in
  `skills/cicd-dependency-management/SKILL.md`.

Never invent notes. An empty result is a finding; a paraphrase of what a project "usually"
ships is not.