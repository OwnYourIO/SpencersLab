# PLAN: Research the gpt-researcher digest bump (AD-279) and post findings on PR #1
feature: 2026/2026-12-ad-279-dep-gpt-researcher-38bfe68
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Run the card's two research rounds on the open Renovate digest-update PR
<https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/1> (assafelovic/gpt-researcher
git-refs digest `5cdad9c` → `38bfe68`, pinned in `containers/gpt-researcher/Dockerfile`
and `containers/gpt-researcher-frontend/Dockerfile` via `datasource=git-refs`):
Round 1 — does a viable external changelog source exist and how could Renovate
changelog tracking be configured for it; Round 2 — what changed between the two
commits, with risk assessment and a recommendation from the fixed vocabulary
(safe to merge / needs review / needs configuration changes). The findings are
delivered as ONE comment on PR #1 per the card's binding instruction.

## Out of scope
- Merging, closing, rebasing or commenting anything else on PR #1 — the merge
  decision is human-owned; this run posts research findings only.
- Bumping the digest ourselves (editing the Dockerfile `ARG GPTR_VERSION` pins)
  — the Renovate PR is the bump vehicle.
- `renovate.json` edits BEYOND C03's one appended rule — the standing policy
  fired (C01 trigger YES), so C03 carries the `sourceUrl` + link-only
  `changelogUrl` rule with the 41→42 count re-pins; nothing else in
  renovate.json changes (no versioning/extractVersion/fetchChangeLogs edit).
- Charts, services values, deployment — untouched; the chart consumes built
  images, not the upstream commit.

## Commands
- test: `bash tests/renovate/dockerfile-pins.sh` — proves the gpt-researcher
  pin surface (both Dockerfiles' renovate annotations, digests as currentDigest)
  is undisturbed; must stay green (no chunk touches the pins).
- test: the five count-pin suites, green after C03's re-pin:
  `bash tests/renovate/chart-yaml-legs.sh`, `bash tests/renovate/forgejo-move-config.sh`,
  `bash tests/renovate/kubernetes-mcp-version-floor.sh`,
  `bash tests/renovate/services-values-pins.sh`,
  `bash tests/services/forgejo-renovate.sh` (41→42 derivation messages).
- test: `global-renovate` `validate_config` + `lint_config` on the updated
  renovate.json (inline `configContent` — isolated-FS server), and
  `test_package_rules` proving C03's matcher before the edit lands.
- test: the grep validations listed in each chunk's `## Tests` (section
  presence in `RESEARCH.md` / `PR-comment.md`, recommendation vocabulary).
- smoke: PR-comment read-back — `readonly-forgejo` list-comments on PR #1 shows
  the posted body (the comment leg is documented-not-verified per
  `pipeline-push-pr`; verify the effect, never the absence of an error).
- lint: `npx aislop` on the files this run touches (AGENTS.md quality gate; CI
  runs `aislop ci --changes` on the PR).

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Two-round research: changelog source + version-change analysis | M | 1 | [] | done |
| C02 | Deliverable: compose and post the PR #1 findings comment | S | 2 | [C01] | C02's comment body is composed from C01's RESEARCH.md findings |
| C03 | renovate.json: sourceUrl + link-only changelogUrl rule (41→42 re-pins) | M | 2 | [C01] | the rule shape + trigger come from C01's Round 1; matcher must be confirmed against the live config before the edit |

## Wave order
1. C01 (agent-research; `RESEARCH.md` — DONE, trigger YES)
2. C02 + C03 (independent of each other; run in id order): C02 (agent-dev-pr)
   writes `PR-comment.md`, posts it via `pipeline-push-pr`'s pinned curl
   comment leg, read-back verified; C03 (agent-dev-pr) appends the packageRule
   and re-pins the five count suites in the same wave (pair-whole law). Both
   depend on C01 only — no C02↔C03 edge: C02 touches the ticket folder + the
   PR, C03 touches renovate.json + the suites; disjoint files.

## Risks / assumptions
- **PR branch is stale against main.** The PR diff's context lines show
  `FROM python:3.15-slim-bookworm` / `FROM node:24-bookworm-slim`, while main
  has since moved to the run-454 python-3.13 hold and `node:26` — the digest
  lines themselves apply cleanly (`mergeable: true`), but rebase/merge hygiene
  is Renovate's and the human's, not this run's. Research is about the digest
  `5cdad9c`→`38bfe68`, not about the branch's base drift.
- **GitHub egress from the session is unverified.** C01's commit-log leg should
  use the GitHub compare API (`api.github.com/repos/assafelovic/gpt-researcher/compare/5cdad9c...38bfe68`)
  via webfetch/searxng; `git ls-remote`/fetch may also work (CI clones from
  github at build time). If egress fails entirely, record friction and fall
  back to web research — never guess commit contents.
- **Prior art is a lead, not an answer.** cf-166's EXPLORE classified this dep
  changelog-"NO" and structurally note-less; C01 must re-verify against live
  upstream (releases, CHANGELOG files, tag families), not cite cf-166.
- **The comment leg is documented, not verified** (`pipeline-push-pr`): post
  once, then prove it landed by read-back; a second post duplicates the
  deliverable.

## Open questions
All three questions were put to the user in the batched round (2026-12-16) and
answered on the recommended best guesses — all confirmed. Resolved:

- **Q1 (planner).** Should a conditional renovate.json config chunk be
  pre-planned now for the standing-policy case? — **RESOLVED (user, confirmed):**
  NO; the plan of record carries no conditional chunk. If C01's trigger answer
  is YES, coord appends a config chunk with the 41→42 count re-pins in the same
  wave. The standing policy binds either way.
- **Q2 (planner).** Where does the posted comment's body live as a repo
  artifact? — **RESOLVED (user, confirmed):** `PR-comment.md` in the ticket
  folder, committed with C02; the live PR comment is the deliverable, the file
  is its record.
- **Q3 (planner).** One comment or several on PR #1? — **RESOLVED (user,
  confirmed):** ONE structured comment (Round 1 / Round 2 / Recommendation),
  carrying the card link and the full PR URL per the always-link rule.