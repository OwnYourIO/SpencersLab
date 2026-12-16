# PLAN: privatebin — fix removed-template config (bootstrap-dark → bootstrap5)
feature: 2026/2026-12-ad-243-dep-privatebin-v2-1-1
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Restore the crash-looping `home-privatebin` service by changing `charts/privatebin/values.yaml`'s `conf.php` `template` from the removed `bootstrap-dark` to `bootstrap5` (the only template PrivateBin 2.1.x ships). The 2.1.0 → 2.1.1 version bump itself needs no action — PR #23 already merged (commit `073bcb12b`), main is at `2.1.1`, and RESEARCH.md closed the changelog-source ask (the `sourceUrl` rule shipped via cf-166 #279; notes were embedded in PR #23).

## Out of scope

- Renovate config work for privatebin — Round 1 closed, rule already shipped (RESEARCH.md).
- Any version-pin change — `2.1.1` already on main; never hand-bump tags anyway.
- Dark-theme restoration (custom template/CSS) — owner decision, follow-up card.
- `discussionrequireauthenticatedids = true` hardening — optional, owner's call, follow-up.
- Deploy/rollout mechanics — ArgoCD applies the merged change; never `kubectl`. Live pod-recovery verification is post-merge, not in this run (see Open questions Q4).
- Posting findings on PR #23 / board comments — coord owns board/PR writes; the run's end-state report carries the findings summary (bump safe-and-merged, changelog source closed, root cause of the outage = removed template, fix = this one-line change).

## Commands

- lint: `helm lint charts/privatebin` (needs `helm dependency update charts/privatebin` first — the upstream dep is not vendored in-repo; export `PATH=$HOME/.local/bin:$PATH`)
- template: `helm template privatebin charts/privatebin` — rendered `conf.php` ConfigMap must carry `template = "bootstrap5"` and no `bootstrap-dark`
- grep: service-trio presence check — `grep -rn privatebin services/home/prod/values.yaml services/proxy-local/prod/values.yaml` (chart entry + appset entry + proxy entry all pre-exist and need NO edit; privatebin has no secrets, so no `custom-values/` entry and no `OVERRIDE_VIA_CUSTOM_VALUES` placeholders to match)

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | values.yaml template fix + validation | S | 1 | [] | — (single chunk) |

## Wave order

1. C01 — one line of config plus its validations; nothing to order against.

## Risks / assumptions

- `bootstrap5` is the only template 2.1.x ships (GitHub contents API at tag 2.1.1 verified in RESEARCH.md) and is also the upstream default — the change cannot point at a missing template.
- The dark-theme look the owner chose on 2026-02-28 (`165949152`) regresses to the light default; recorded as Open question Q1, deliberately not a blocker — the service is down now.
- The chart is a wrapper around the upstream `privatebin` helm chart; the fix lives in our `values.yaml` override only — upstream chart, Chart.lock, Chart.yaml version, services/ entries and proxy entries are all untouched.
- `helm dependency update` needs network access to `privatebin.github.io`; if the agent environment cannot fetch it, that is friction to report, not a silent skip.

## Open questions

All five settled at coord triage (2026-12-15, question-triage ladder rung 3 — reversible: recorded best guesses stand, none reaches the user). Planning is not a HITL stop on this card (checked Human in the Loop set = Final Review only), so no approval pause fired.

- **Q1 (research).** Switch `template` to `bootstrap5` and accept the light default, or chase a dark look (custom template / CSS)? — taken: ship `bootstrap5` now to restore service; dark-theme restoration is a separate owner decision (rung: reversible) — impact: cosmetic only; service restoration must not wait on it.
- **Q2 (research).** Enable `discussionrequireauthenticatedids = true` in the same change? — taken: no, keep the change minimal and mechanical; optional hardening goes in a follow-up if the owner wants it (rung: reversible) — impact: none on function (default `false` preserves old-comment compatibility).
- **Q3 (research).** Was the outage noticed/reported earlier (it predates this card)? — taken: not via this card's channel; irrelevant to the fix (rung: reversible) — impact: none.
- **Q4 (planner).** Should the run prove live recovery (pod Ready / HTTP 200 via `readonly-home-kubernetes`) as part of acceptance? The checked Lifecycle set has no `Deployment` stage, and the fix only takes effect after merge + ArgoCD sync. — taken: chart-level acceptance only (lint/template/grep); no live pod-recovery proof in this run; post-merge verification is coord/human-owned (rung: reversible) — impact: the run does not prove the service is back up; coord may do a read-only pod check after sync if asked.
- **Q5 (planner).** Should this change also add the privatebin entry to the `dependency-management` skill's "Known findings" (tag families match → embedded notes; template-family removal is the config-break class)? RESEARCH.md left it to the coord/dev leg. — taken: out of this chunk's scope (a skill-doc edit is a separate concern); mention it in the end-state report as an optional follow-up (rung: reversible) — impact: documentation only.