# RESEARCH: AD-288 — n8nio/n8n 3.7.0 → 3.7.1 (C01, agent-research, 2026-12-16)

Covers QUESTIONS.md Q2 (changelog source), Q3 (risk), Q5 (rule shape). Sources: live GitHub API reads (releases, tags, tree, advisories), the Renovate **45.38.0** source at tag `45.38.0`, PR #369 via `readonly-forgejo`, and this repo's `charts/n8n/values.yaml` + `renovate.json`.

## TL;DR

- Upstream prose EXISTS and is rich: GitHub release bodies on `n8n@<ver>` tags are conventional-changelog prose (3.7.1 body verified, release object asserted). Tag form is `n8n@3.7.1`, never bare `3.7.1`.
- Trap **2 (tag-family mismatch)** confirmed against the 45.38.0 matcher source: no matcher arm bridges `n8n@3.7.1` ↔ `3.7.1`. PR #369's missing Release Notes section is the live cf-166 CAR shape. `extractVersion` stays banned.
- Standing add-without-asking policy **FIRES** (prose source exists, renovate.json has no n8n rule): add a **changelogUrl-only** link rule (Q5 prior confirmed — sourceUrl already resolves correctly in the PR body).
- 3.7.0→3.7.1 is a low-risk patch: 2 editor bug fixes + 2 additive features, no breaking changes, no deprecations, no migrations, no security fixes. Repo at 3.7.0 is NOT affected by the five 2026-12-10 advisories (all patched ≤3.6.1). **Recommendation: safe to merge.**

## Round 1 — external changelog source

**Source repo: `github.com/n8n-io/n8n` — correct.** PR #369's body table resolves `[source]` to it (live read via `readonly-forgejo get_pull_request_by_index`, index 369), so this is NOT the AD-207 wrong-repo trap. Renovate version: **45.38.0** (debug footer, decoded).

**Tag form (verified, not assumed):** `api.github.com/repos/n8n-io/n8n/releases/tags/n8n%403.7.1` returns a real release object — `tag_name: "n8n@3.7.1"` asserted (AD-235 CHECK guard honored), `prerelease: true` (bot-published quirk), `target_commitish: release/3.7.1`, body length ~1.6 KB of prose. The tag list shows the monorepo family `n8n-workflow@…`, `n8n@…` — no bare `3.x.y` tags.

**Prose verdict: body-rich.** The 3.7.1 body is a conventional-changelog section (`## [3.7.1](…compare/n8n@3.7.0...n8n@3.7.1)` + Bug Fixes + Features + cubic auto-description). The 3.7.0 body is 45 KB of the same shape.

**CHANGELOG file:** `CHANGELOG.md` exists **at release tags** (2.5 MB at `n8n@3.7.1`, first line `## [3.7.1](…) (2026-12-16)`) but **404s on `main`** (HEAD) — release-please writes it only into the release refs. Renovate's changelog-file path (`getReleaseNotesMd` → `source.getReleaseNotesMd`) fetches the file at HEAD, so it finds nothing. Secondary human-readable source: `docs.n8n.io/release-notes/` exists (200, "Changelog | n8n Docs") — a website, not a Renovate-fetchable repo source.

**Matcher verdict against 45.38.0 source** (`lib/workers/repository/update/pr/changelog/release-notes.ts`, fetched at tag `45.38.0`):
1. `getExactReleaseMatch`: candidate filter `r.tag?.endsWith(version)` DOES admit `n8n@3.7.1` (ends with `3.7.1`) — but the gate regex `(?:^|/)(?:n8nio/n8n)[@_/-]v?3\.7\.1` requires the package name in the tag, and no n8n tag contains `n8nio/n8n`. **Rejected.** (Worth stating explicitly: `endsWith` alone does not save the match — the name-pattern gate is the decider.)
2. Equality arms: `r.tag === version` (`n8n@3.7.1` ≠ `3.7.1`), `r.tag === 'v'+version` (no), `r.tag === gitRef` / `v${gitRef}` (no). **Rejected.**
3. `extractVersion` arm: not configured (and banned per AD-207). → `getReleaseNotes` returns null.
4. `addReleaseNotes` compare-URL fallback: empirically did NOT render a section on PR #369 (live body has no Release Notes section at all — the cf-166 wekan shape, not the AD-235 seaweedfs compare-links shape).

**Classification: trap 2 (tag-family mismatch) with a body-rich source** — same class as cf-166's CAR row for n8n, now re-verified against live 3.x data and the running version's source. Embedded notes are unreachable without an upstream tag-form change; `extractVersion` is not a bridge (banned). The only safe config lever is a **link-only `changelogUrl`**.

**Standing policy: FIRES.** The dep has an upstream prose changelog source (verified above) and renovate.json has **no n8n rule at all** (grep: zero hits). Policy says add the validated rule without asking. Shape per Q5 prior + AD-214 reasoning (sourceUrl already resolves — a second `sourceUrl` would be redundant):

```json
{
  "description": "changelogUrl-only link rule for n8nio/n8n: upstream publishes rich GitHub release notes on n8n@<ver> tags, but the tag form bridges no Renovate matcher arm (45.38.0), so notes cannot embed — surface the releases page as a link-only reference. sourceUrl omitted deliberately: the docker source label already resolves to github.com/n8n-io/n8n (AD-214 redundant-link reasoning).",
  "matchPackageNames": ["docker.io/n8nio/n8n"],
  "matchDatasources": ["docker"],
  "changelogUrl": "https://github.com/n8n-io/n8n/releases"
}
```

Notes for C02: the repo's docker rules use the fully-qualified name form (`docker.io/alpine/helm` precedent, renovate.json index-5 rule) — use `docker.io/n8nio/n8n` and verify with `global-renovate test_package_rules`; `extractVersion`/`versioning` untouched; t8 count pin moves 49 → 50 in the same commit (pair-whole law). If `test_package_rules` shows the bare `n8nio/n8n` form matches instead, either spelling is fine — the validation decides.

## Round 2 — version change analysis 3.7.0 → 3.7.1

**What changed** (release body, source cited above):
- Bug fix (editor): keep inline text-edit text in place when editing starts (#47625).
- Bug fix (editor): tidy Agent Builder chat toggle / header layout / switch alignment (#47631).
- Feature (core): additive `workflow.afterActivate` / `workflow.afterDeactivate` external hooks (#47638).
- Feature (editor): open-item count next to Inbox (#47689).

No `BREAKING CHANGE`, no deprecations, no migration requirements, no env-var/schema changes, no security fixes in the 3.7.1 body.

**Security posture:** n8n published five advisories on 2026-12-10 (one high — stored XSS via credential-field expressions, CVE-2026-154447; four medium — OAuth padding oracle, assistant browser-tool script execution ×2, node-icon endpoint file serving). **Every one is patched at ≤3.6.1** (verified ranges: `< 3.5.6`/`< 3.6.1`/`< 2.50.9` on the docker ecosystem). The repo runs 3.7.0 → **not affected**; 3.7.1 adds no security content but also removes no exposure.

**Grounding in this repo's deployment** (`charts/n8n/values.yaml`): the chart configures env (`N8N_HOST`, `N8N_PORT`, `N8N_PROTOCOL`, `N8N_LOG_LEVEL`, `N8N_METRICS`, `N8N_DISABLE_UI`, `NODE_FUNCTION_ALLOW_EXTERNAL: "*"`, TZ), an `envFrom` secret (bitwardenIds `n8n` + `mcp-pg-n8n`), probes on 5678, PVC mounts `/home/node` + `/data/markdown`, and a crawl4ai sidecar. None of the four 3.7.1 changes touches any of those surfaces; the new hooks are additive and opt-in. The `prerelease: true` flag on the GitHub release is a publishing-bot artifact — the Docker Hub `3.7.1` tag is published (Renovate resolved it) and is what the chart pins.

**Recommendation: SAFE TO MERGE** (merge decision remains human-owned). Low-risk UI/feature patch; no config changes needed; no outstanding security pressure either way.

## Contradictions

None material. Two clarifications recorded rather than smoothed:
- The chunk's expected shape ("`n8n@<ver>` bridges no matcher arm") is confirmed, with the refinement that the `endsWith` candidate filter DOES admit the tag — the name-pattern gate is what rejects it. Anyone re-deriving from the source alone should not mistake `endsWith` for a working match.
- PR #369 shows **no section at all** (wekan/cf-166 shape), not the seaweedfs compare-links shape — the compare-URL fallback evidently did not render for this docker dep. The empirical PR state is the record; the fallback's non-rendering is not further explained here (it does not change the verdict).

## Implications for the plan

- Q2 answered: prose source exists (GitHub release bodies, body-rich) but is unreachable by the matcher → C02 takes the **add-rule** branch, `changelogUrl`-only, shape above.
- Q3 answered: low-risk patch → C03 comment recommends **safe to merge**.
- Q5 answered: **changelogUrl-only** (no `sourceUrl` — already resolves; no `extractVersion` — banned).
- C03 comment should carry: the trap-2 verdict with the 45.38.0 matcher basis, the prose summary of 3.7.0→3.7.1, the advisory-range check (repo not affected), and the recommendation.

## Open questions

None blocking. One observation for the record: the `n8n@3.7.1` GitHub release is flagged `prerelease: true` by the publishing bot — cosmetic for this dep (the Docker tag is what matters), no action.

## Adjacent

- n8n's root `CHANGELOG.md` exists only at release refs (release-please), never on `main` — a future Renovate changelog-file lever would need upstream to keep the file on the default branch; nothing to do now.
- `docs.n8n.io/release-notes/` is a live human-readable changelog page, useful in the PR comment as a reading link alongside the releases page.

## Sources

1. PR #369 live read — `readonly-forgejo get_pull_request_by_index` (CuratedForest/SpencersLab, index 369): body table (3.7.0→3.7.1, `[source]` → github.com/n8n-io/n8n), Renovate 45.38.0 debug footer, no Release Notes section, automerge disabled.
2. `https://api.github.com/repos/n8n-io/n8n/releases/tags/n8n%403.7.1` — release object asserted (`tag_name: n8n@3.7.1`), body prose, prerelease flag, compare URL to `n8n@3.7.0`.
3. `https://api.github.com/repos/n8n-io/n8n/releases/tags/n8n%403.7.0` — body 45 KB prose (conventional commits).
4. `https://api.github.com/repos/n8n-io/n8n/tags?per_page=30` — tag family `n8n-workflow@…`/`n8n@…`; no bare-version tags.
5. `https://raw.githubusercontent.com/n8n-io/n8n/n8n%403.7.1/CHANGELOG.md` (2.5 MB, `## [3.7.1]` first line) vs `…/main/CHANGELOG.md` (404).
6. Renovate 45.38.0 source `lib/workers/repository/update/pr/changelog/release-notes.ts` (raw.githubusercontent at tag `45.38.0`; tree located via `api.github.com/repos/renovatebot/renovate/git/trees/45.38.0?recursive=1`).
7. `https://api.github.com/repos/n8n-io/n8n/security-advisories` + per-advisory detail reads (GHSA-crff-57pm-j5ph, GHSA-3jgj-pgcx-f7g2, GHSA-892g-7hjg-m9qv, GHSA-3gj2-h35g-8228, GHSA-fjj8-gr6h-jqvj) — vulnerable/patched ranges.
8. Repo: `charts/n8n/values.yaml` (env/probes/persistence/sidecar surface), `renovate.json` (no n8n rule; `docker.io/alpine/helm` rule at index-5 as the docker-rule shape precedent).
9. `https://docs.n8n.io/release-notes/` — live docs changelog page (200).

RESULT
status: DONE
chunk: C01
files_changed: [.agents/plans/2026/2026-12-ad-288-dep-n8n-v3-7-1/RESEARCH.md]
commands_run: [readonly-forgejo get_pull_request_by_index(369) => pass, github api releases/tags/tree/advisories reads => pass, renovate 45.38.0 release-notes.ts source read => pass]
deviations: none
friction: none
open_questions: none — Q2/Q3/Q5 answered in RESEARCH.md for coord re-status (Q2: prose exists but trap-2 unreachable → standing policy FIRES, changelogUrl-only rule; Q3: safe to merge; Q5: changelogUrl-only confirmed)
next_suggested: C02 takes the add-rule branch — changelogUrl-only packageRule (shape in RESEARCH.md, docker.io/n8nio/n8n) validated via global-renovate + t8 re-pin 49→50; then C03 posts the combined findings comment on PR #369 with the safe-to-merge recommendation.