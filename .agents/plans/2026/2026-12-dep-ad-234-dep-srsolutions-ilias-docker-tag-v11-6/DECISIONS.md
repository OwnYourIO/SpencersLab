# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Research-only dep card: deliverable is RESEARCH.md + a committed PR-comment draft; no chart edits, no pin bump (merge is human-owned).

## Decisions
- 2026-12-15 plan: pins located by grep at planning time — `charts/ilias/values.yaml` lines 27 + 121 (`tag: 11.5-php8.4-apache`, one image, two containers: `ilias` deployment + `ilias-cron` cronjob); repo-wide sweep confirms no other pin (services/, containers/, custom-values/ clean except proxy target reference). Alternatives rejected: an Exploration stage (UNCHECKED on the card) or a research-round pin hunt — a single grep settles it.
- 2026-12-15 plan: C02 is CONDITIONAL on the Round-1 changelog-source finding, per the dependency-management standing policy (owner directive 2026-12-14: add the rule without asking) + the AD-214 pair-whole law (count re-pin rides the same wave). Alternatives rejected: a mandatory renovate.json chunk (would edit config for a dep whose source viability is unverified) and a pure follow-up card (the standing policy says add it as part of the work).
- 2026-12-15 plan: PR comment shipped as a committed draft (`COMMENT-PR70.md`), coord posts at run end via `global-forgejo create_issue_comment` — AD-227 precedent. Alternatives rejected: dev posting mid-run (PR write is the coord's end-state leg) and no draft (unreviewable posted text).

- 2026-12-15 coord: slug divergence — the reconciler spawn metadata carried `ad-234-dep-ilias-docker-v11-6`, the coord minted worktree/branch/session from `ad-234-dep-srsolutions-ilias-docker-tag-v11-6` (derived from the card title per the slug law). Kept the coord-derived slug: all surfaces agree on it and the metadata value is an unenforced hint. The reconciler's dump/refresh resolution follows the session record, which names this folder.
- 2026-12-15 coord: research timing — both agent-research rounds run before plan approval (planner Q3 best guess accepted): RESEARCH.md informs the batched question round, and C01's draft is complete on first pass.
- 2026-12-15 coord: Round-1 findings recorded — C02 trigger FIRES (viable source ILIAS-eLearning/ILIAS embedded release notes; build repo has zero release metadata; no existing renovate rule); Round 2 + PR comment re-scoped 11.5 → 11.7 per the live PR #70 head (scope drift reported by the researcher, not a coord choice); the count re-pin 41→42 in tests/renovate/chart-yaml-legs.sh rides C02's wave per the pair-whole law.
- 2026-12-15 human (batched plan round): plan APPROVED with best guesses — Q1 research-only scope (no pin bump in this run; bump/merge human-owned via PR #70); Q2 C02 renovate sourceUrl rule in scope; Q4 committed COMMENT-PR70.md draft posted by coord at run end; Q5 DB backup framed advisory.
- 2026-12-16 coord: owner asked for main pulled in before merging PR #341 — rebased the ticket branch onto origin/main (main had landed AD-250's golang rule + count re-pin at the same slot); conflicts resolved by the C02 dev session (both rules kept, counts re-pinned 42→43, tail-order law intact), full suite green post-rebase; force-push of the ticket branch authorized by that owner request.

## Deferred
- C02 deferred-with-reason is a valid end state when Round 1 finds no viable upstream changelog source; the PR comment then records the negative finding.