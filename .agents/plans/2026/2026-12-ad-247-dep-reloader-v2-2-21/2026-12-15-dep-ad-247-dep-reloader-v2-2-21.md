# dep: Renovate PR #17 — Reloader (stakater) helm chart 2.2.18 → 2.2.21 research + bump

Card: AD-247 (AI-Dev board, card 247). Plan of record for this ticket.
Branch: `ad-247-dep-reloader-v2-2-21` · slug: `ad-247-dep-reloader-v2-2-21` · lane: `-pr`
(pipeline-push-pr end state: push + PR; no Deployment stage checked).

## Goal

Produce the two research deliverables the card asks for — Round 1 (external
changelog source for stakater/Reloader + Renovate fetch config) and Round 2
(version-change analysis 2.2.18 → 2.2.21 with risk assessment and merge
recommendation) — post them as a comment on PR
https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/17 (required
owner deliverable), and land the pin bump itself (single line in
`charts/base/values.yaml`).

Out of scope: merging/rebasing PR #17 (human-owned); any cluster change
(ArgoCD applies everything); touching the reloader values block in
`charts/base/values.yaml:55-70` (reloadStrategy/resources/securityContext stay
as-is unless Round 2 proves a migration is required — then it is a follow-up
question, not a silent edit).

## Grounded facts (verified in this worktree, 2026-12-15)

- **The pin, one occurrence:** `charts/base/values.yaml:46` —
  `reloader.version: 2.2.18` under `charts:` (external chart, repo
  `https://stakater.github.io/stakater-charts`, "key as chart name"
  Renovate manager per the comment at :42-44). No Dockerfile, no test, and no
  other file pins 2.2.18 (repo-wide grep). Cluster-wide deploy on every
  cluster via base's `charts:` list; consumer charts carry only
  `reloader.stakater.com/*` annotations, never the version.
- **PR #17** (readonly-forgejo read): open, `renovate/reloader-2.x` →
  `main`, patch 2.2.18 → 2.2.21, Renovate footer version 44.181.5. Its body
  has an Updates table but **no Release Notes section** — the reason is Round 1's
  subject.
- **renovate.json already has a reloader rule** (index near the seaweedfs
  rule, :375-384): `matchPackageNames: ["reloader"]` +
  `sourceUrl: https://github.com/stakater/Reloader`, description noting
  releases are named `chart-v2.2.21`-style. So the source-repo half of Round 1
  is partly answered in-repo; the open question is why notes still do not
  embed (token, tag matching, or fetch mechanics — research answers).
- **Prior art:** `skills/dependency-management` (AD-207/AD-214 findings):
  Renovate changelog mechanics, the tag-family mismatch trap, the standing
  add-changelog-rule-without-asking policy, and the `global-renovate`
  isolated-filesystem gotcha (validate inline `configContent`, not
  `configPath`).
- **Census pin:** `tests/renovate/chart-yaml-legs.sh:249-250` asserts the
  renovate.json shape census (sourceUrl 24 / changelogUrl 9 /
  fetchChangeLogs-off 1). Any rule the research adds must re-pin these counts
  in the same wave (AD-214 lesson).

## Needs research: yes

The card's Rounds 1 and 2 are commissioned deep research — coordinator
launches `agent-research` (route:research-easy) before C01 dev; findings land
in `RESEARCH.md` next to this file. Distinct asks:

1. **R1 — changelog source:** does github.com/stakater/Reloader maintain a
   changelog (CHANGELOG.md / RELEASES.md) or only GitHub Releases? Is the repo
   publicly accessible? Can this lab's Renovate (Forgejo platform, prod 45.x +
   the PR's 44.181.5) fetch changelogs from a github.com upstream — what are
   the token requirements (GitHub donor token), and why does PR #17 show no
   Release Notes despite the existing `sourceUrl` rule? What exact
   packageRule config (`sourceUrl` / `changelogUrl` / `versioning`) would
   embed or link the notes?
2. **R2 — version change 2.2.18 → 2.2.21:** enumerate the changes (release
   notes + commit log across the three patch releases); flag HIGH-risk
   config-breaking changes, breaking changes/deprecations/migrations, and
   security fixes; assess against THIS repo's usage (`reloadStrategy:
   annotations`, `readOnlyRootFileSystem: true`, hardened securityContext,
   `ServerSideApply`); deliver summary + risk assessment + recommendation
   (safe to merge / needs review / needs configuration changes).

## Chunks

| Chunk | Title | Size | Wave | Depends on | Why |
|---|---|---|---|---|---|
| C01 | Research deliverables: PR #17 comment + changelog-rule fix if prescribed | S | 1 | — (research feeds it) | needs `RESEARCH.md` (agent-research), not another chunk |
| C02 | Bump `reloader.version` 2.2.18 → 2.2.21 + pin test | S | 1 | — | independent of C01 |

Both chunks are wave 1 and mutually independent: C01 changes `renovate.json`
+ the forge PR, C02 changes `charts/base/values.yaml` + a test; no shared
file, no ordering constraint. C01's comment text should state the C02 bump is
landing in parallel (the recommendation informs the human merge decision on
PR #17, which stays human-owned either way).

## Commands (validation)

```bash
export PATH=$HOME/.local/bin:$PATH   # helm lives there; pytest/suite silent-skip without it
# C02 — the bump
helm lint charts/base && helm template charts/base >/dev/null
bash tests/renovate/reloader-pin.sh          # new pin test (C02; red before dev, green after)
bash tests/renovate/chart-yaml-legs.sh       # census — only re-pins if C01 touches rules
grep -n "version: 2.2.21" charts/base/values.yaml   # the pin, exactly one occurrence
# C01 — the comment (read-back; posting is a global-forgejo write at the end of the -pr lane)
# verify via readonly-forgejo: PR #17 issue comments contain the Round 1 + Round 2 sections
```

CI note: editing `charts/base/` values is a `charts/base` change to the
build-charts ledger — the calendar bump/publish is automatic CI (never
hand-bumped); no agent action.

## Open questions

(best guesses taken; batched to the user before final approval — the plan
session is relaunched with the answers)

1. **Why do PR #17's notes stay empty despite the existing `sourceUrl`?**
   Guess: Renovate's helm-datasource changelog lookup against a github.com
   upstream needs the lab's GitHub donor token wired for this repo's Renovate
   app, and/or the `chart-vX.Y.Z` tag family only half-matches — research
   decides. Impact: if a config gap is found, C01 adds the rule under the
   standing add-without-asking policy (+ census re-pin); if it is a token/
   infra gap, the comment says so and no repo edit happens.
2. **Should C01 proactively add a `changelogUrl` for reloader?** Guess: only
   if research shows the link-only shape is the honest ceiling (AD-214
   pattern); if notes can EMBED via sourceUrl alone, no second link. Impact:
   one rule + census counts, or nothing.
3. **Pin-test placement/shape.** Guess: `tests/renovate/reloader-pin.sh`,
   same suite idiom as the neighbors, asserting the single `version:` under
   the reloader key equals 2.2.21. Impact: trivial.
4. **Is anything in scope beyond reporting?** Guess: no — merge/rebase of
   PR #17, any ArgoCD/cluster action, and the loop/CI ledger are all
   human/CI-owned; the run ends at push + PR comment. Impact: none, stated so
   the user can override.

## Risk posture

Low: one-line data pin on an external chart, cluster-wide reloader controller
(annotations reload strategy). The real risk surface is upstream behavior
changes 2.2.18→2.2.21 — exactly what R2 grades. If R2 finds a required
migration, the recommendation flips to "needs configuration changes" and the
comment says so before any merge; C02 still lands (it matches PR #17).