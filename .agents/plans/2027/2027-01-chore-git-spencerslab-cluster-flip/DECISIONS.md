# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|coord|human), decision, alternatives rejected, why.

## Conventions

- One plan per piece of work; this dated file is the plan of record for
  `chore-git-spencerslab-cluster-flip`. Scout findings were re-verified
  file:line in this worktree (base 60bae793) before baking into chunks;
  corrections are recorded below, not silently absorbed.

## Decisions

- 2027-01-01 human (owner rulings, launch message): scope is the five
  clear flips — gpu, home, grow, media, monitoring — plus proxy-local
  repo-alignment and the infra residual annotation cleanup. Alternatives
  rejected: flipping dev's git source, proxy-backup, proxy-remote,
  gpu-ai, backups/personal/cherry — all excluded, see the plan's Out of
  scope. Why: dev is a separate-instance model; proxy-backup's own
  `git.scifi.farm` repo is intended; gpu-ai has no readable root
  Application. Forge clone access: assume anonymous, verify per cluster
  after each flip.
- 2027-01-01 plan: "pointing at" is two flips, not one. The git-source
  flip (`services.repo`/`values.repo`/`chart.repo`/`customValuesUrls`)
  is annotation-only with zero repo files; the chart-source flip is
  repo-visible via appset `registryUrl`/`baseChartVersion`, values
  pins, and `Chart.yaml`/`Chart.lock`. Alternative rejected: treating a
  repo commit as proof of the git flip. Why: the appsets read cluster
  annotations (re-verified in all eight appsets); only a live read-back
  of the rendered Application proves it.
- 2027-01-01 plan: bump-then-flip ordering law for every cluster —
  verify the target `chart@version` in the forge index by anonymous
  read before flipping the repository/`registryUrl`; jump
  never-published pins (`base@1.0.198`, `external-secrets-bitwarden@1.0.10`)
  to the latest verified forge stamp. Alternative rejected: flipping
  first and fixing after a sync failure. Why: dev field failure
  7af69c56c (#489) — `base@1.0.201` was never published, pin jumped to
  `2026.12.14`; infra precedent (#251) verified `samba@1.0.15` and
  `base@1.0.202` in the index before the repo half.
- 2027-01-01 plan: commented pin pairs flip URL only, versions
  unchanged; active pins bump. Alternative rejected: bumping commented
  versions too. Why: commented pairs are Renovate-tracked templates,
  not live pins — infra (#251) flipped their `registryUrl`/`repository`
  only.
- 2027-01-01 plan: the `customValuesUrls` example comment at each
  `appset.yaml:61` stays untouched. Alternative rejected: rewriting it
  as part of the census cleanup. Why: it is documentation, not a
  source; infra's flipped appset still carries the old example.
- 2027-01-01 plan: initial deployment needs no `charts:` entry and no
  `revision:` edit. Alternative rejected: pointing a `charts:` entry at
  the ticket branch. Why: the deployable is the
  `services/<cat>/prod/templates/appset.yaml` itself, rendered from
  `services.repo` at `main` — branch work is invisible until merge.
  Every live half gates on merge-to-`main` first.
- 2027-01-01 plan: chunks are per-cluster, repo half and live half as
  separate acceptance criteria, read-back gate before the next cluster.
  Alternative rejected: one mega-chunk flipping all five at once.
  Why: a single bad pin breaks one cluster; a serialized read-back
  gate contains it and proves the annotation-patch shape before it is
  reused (gpu first, home's `Chart.lock` work second, then the three
  simple clusters in id order).
- 2027-01-01 plan: scout line-number corrections. The scout cited
  `services/infra/prod/templates/appset.yaml:78,81,84,102` for the
  four sources and `gpu:34-35`; re-verification shows the
  `registryUrl`/`baseChartVersion` pair is at `:21-22` in
  home/grow/media/monitoring/proxy-local and `:34-35` in gpu, while
  the four source lines live in the `templatePatch` further down.
  Substance confirmed (annotation-driven, no hard-coded host); only
  the cited line numbers were wrong. Why recorded: future agents must
  not trust the scout's numbers blindly.
- 2027-01-01 plan: `tests/renovate/chart-pin-extraction-guard.sh`
  (g3, `services/gpu/prod/values.yaml:467`) and
  `tests/argocd-fanout/behavior.sh` (t15 byte-lock vs the
  `tracked_repos` rename) are baseline-red and out of scope — recorded
  in FRICTION.md, not fixed here. Alternative rejected: folding the
  fixes into this ticket. Why: both are pre-existing and unrelated to
  the flip; fixing them would mask the flip's own validation signal.
- 2027-01-01 plan: live annotation patches are dev work only under the
  explicit-confirmation decision in plan Open questions Q1; otherwise
  they degrade to recorded owner legs (the #251/#493 precedent).
  Alternative rejected: assuming agent patches, or assuming owner-only.
  Why: the admin-* tier requires explicit user confirmation, and the
  readonly read-back cannot read cluster secrets — the decision is
  the user's, flagged not assumed.

## Deferred

- dev git source flip (`git.scifi.farm/CuratedForest/Dev.git`) — owner
  ruling: separate-instance model, permanently out of this ticket.
- proxy-backup, proxy-remote, gpu-ai, backups/personal/cherry — out of
  scope (see plan Out of scope); re-dispatch only on a fresh ruling.
- Baseline-red suites `chart-pin-extraction-guard.sh` g3 and
  `argocd-fanout/behavior.sh` t15 — separate hygiene ticket, not this
  one.

- 2027-01-01 human (batched plan-approval round): plan approved with
  two overrides of the planner's best guesses. Q1 — annotation patches
  are OWNER LEGS ONLY (not dev under one confirmation): every chunk
  ships its repo half plus the exact patch text; the live half is done
  only when the owner patches and read-backs, so a chunk's done verdict
  names the repo half as complete and the live half as owner-pending,
  never claims the flip. Q5 — proxy-local always bumps to the latest
  verified forge stamp (not keep-1.0.202-if-present). Q2/Q3/Q4 as
  guessed: latest verified stamp floored at 2026.12.15, anonymous
  assumed with per-cluster read-back, -pr run mode.
- 2027-01-01 coord: review-full APPROVED (repo halves only; every live
  half owner-pending, merge-gated). Two non-blocking bookkeeping minors
  from review-full left as review notes (chunk-file edits are denied to
  the coord): C02's proxy-local `baseChartVersion` drop-or-update hedge
  and C05's spelled-out grow URLs — both already flagged in STATE
  handoffs / dev RESULTs, so the owner legs remain self-contained via
  the chunk dev/review notes. Plan marked complete on repo halves;
  no flip is claimed until its post-merge read-back passes.