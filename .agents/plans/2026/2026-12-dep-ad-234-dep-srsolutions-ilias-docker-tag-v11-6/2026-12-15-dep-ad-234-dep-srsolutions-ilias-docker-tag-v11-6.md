# PLAN: srsolutions/ilias Docker tag 11.5 → 11.6 — dependency research (AD-234)
feature: 2026/2026-12-dep-ad-234-dep-srsolutions-ilias-docker-tag-v11-6
card: `CARD.yaml` — board run (WeKan AD-234, card F8zQNLoj9s5qpNpJ4). The card this run holds; coordinator-written at kickoff.

Grounding: `RESEARCH.md` (agent-research rounds, `Agent Decides Research` checked) — read it
first once it exists; it is the whole research deliverable (Round 1 changelog-source + Round 2
version-change analysis). Skills: `dependency-management` (standing policy + mechanics +
prior art AD-207/cf-166/cf-214), `helm-chart-creation` (repo validation idiom).

## Goal

Research the Renovate PR #70 bump of `srsolutions/ilias` (`11.5-php8.4-apache` → v11.6) in
two rounds — changelog-source viability, then version-change risk analysis — and deliver the
findings as a comment on the PR (the card's own ask), with no chart edits: the pin bump and
the merge decision stay human-owned. Recommendation classes: safe to merge / needs review /
needs config changes.

## Out of scope

- **Bumping the tag in `charts/ilias/values.yaml`** — the pins (lines 27 and 121) stay at
  `11.5-php8.4-apache` in this run; merging Renovate PR #70 and any `main` advance are
  human-owned (per Q1 best guess — see Open questions).
- **PR #70 merge, branch merge, or any `main` advance** — human-owned, always.
- **ILIAS app-level verification** (post-upgrade behavior of the live grow instance) —
  human leg; research may note it as a watch item.

## Commands

No chart edit in C01 (the deliverable is a committed comment draft), so `helm lint` /
`helm template` have no target in this chunk; the chart-lint law applies unchanged IF a
later chunk touches the chart (C02 is renovate.json-only, also no chart target).

- sweep: `grep -rn "srsolutions/ilias" --include="*.yaml" charts/ services/ containers/ custom-values/ | wc -l` → `2` (both pins live in `charts/ilias/values.yaml` — the authoritative pin set; nothing hides in services/containers)
- C01 draft gate: `test -s .agents/plans/2026/2026-12-dep-ad-234-dep-srsolutions-ilias-docker-tag-v11-6/COMMENT-PR70.md` → pass (non-empty draft committed)
- C02 (only if triggered): `global-renovate validate_config` on inline `configContent` (the isolated-filesystem friction lesson — never `configPath`), plus the renovate count-pin suites under `tests/renovate/` if they pin a rule count (AD-214 pair-whole law: the count re-pin rides the same wave)

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Commit the PR #70 comment draft (`COMMENT-PR70.md`) sourced from RESEARCH.md Rounds 1+2 | S | 1 | [] | — |
| C02 | CONDITIONAL (standing policy): add the srsolutions/ilias `sourceUrl` (+ link-only `changelogUrl` only if the tag families mismatch) packageRule to renovate.json, with any count re-pin | S | 2 | [C01] | rides the same branch/PR; the count re-pin must land with the rule per the AD-214 pair-whole law |

C02 fires ONLY when RESEARCH.md Round 1 finds a viable upstream changelog source AND no
`renovate.json` rule exists for `srsolutions/ilias` (verified absent as of planning: grep of
`renovate.json` finds no `srsolutions`/`ilias` entry). The standing policy
(`dependency-management` skill, owner directive 2026-12-14) says add it without asking; the
coord records the trigger evidence in DECISIONS.md or leaves C02 `deferred` with the reason.

## Wave order

1. C01
2. C02 (only if the Round-1 trigger fires)

## Run end-state legs (coordinator-owned, NOT dev file edits)

- **PR comment**: post C01's committed draft (Round 1 + Round 2 findings + recommendation)
  as a comment on Renovate PR #70
  (https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/70) via `global-forgejo`
  `create_issue_comment` (a PR comment is an issue comment), per `pipeline-push-pr`. The
  draft is committed so the posted text is reviewable (AD-227 precedent).
- **Board end state**: validations green → card to Review →
  `pipeline_release(outcome:"done")`. `Deployment` is UNCHECKED: this run's end state is
  PR-open review without the VERIFIED CI depth.

## Risks / assumptions

- The current pin is `11.5-php8.4-apache` at two containers in `charts/ilias/values.yaml`
  (the `ilias` deployment and the `ilias-cron` cronjob — one image, both pinned); a future
  bump must move both lines in lockstep. This run does not touch them.
- The image family `11.x-php8.4-apache` vs upstream release tags is UNVERIFIED at planning
  time — the exact tag-vs-release matcher question (AD-207's structural-mismatch class vs
  AD-214's matching family) is a Round-1 research question, and the plan deliberately does
  not pre-judge it.
- `ILIAS_AUTO_UPDATE: "1"` runs setup.php update on start — a v11.6 image bump may trigger
  an in-app DB schema migration on first boot; Round 2 should assess and the PR comment
  should flag it if present.
- Pre-existing suite reds outside this dep's blast radius are report-only
  (one-branch-one-concern), per the AD-221/AD-223 precedent.

## Open questions

- **Q1 (scope).** Does this run bump the chart pin (`tag: 11.5-php8.4-apache` → the v11.6
  tag) as a code change, or research-only + PR comment? — recommended/best-guess taken:
  research-only; the card title is "Research dependency update" and the merge decision is
  human-owned — impact: if the owner wants the bump in this run, a bump chunk with helm
  lint/template + the two-line grep gate joins wave 2.
- **Q2 (standing policy).** When Round 1 finds a viable changelog source and renovate.json
  has no rule for the dep, may the packageRule be added WITHOUT asking (the standing
  policy of `dependency-management`, owner directive 2026-12-14)? — recommended/best-guess
  taken: yes, it triggers conditional C02 — impact: a renovate.json edit + count re-pin
  rides this branch instead of a follow-up.
- **Q3 (research timing).** `Agent Decides Research` is checked — does the coord run BOTH
  rounds before plan approval (the plan is built on RESEARCH.md), or Round 2 after
  approval? — recommended/best-guess taken: both rounds now, RESEARCH.md in place before
  C01 dev — impact: C01's draft can be complete on first pass; a split would defer the
  PR comment to wave 2.
- **Q4 (transport).** PR comment delivered as a committed draft (`COMMENT-PR70.md` in the
  ticket folder) posted by the coord at run end (AD-227 precedent)? —
  recommended/best-guess taken: yes — impact: cosmetic; reviewability of the posted text.