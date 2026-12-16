# PLAN: kubernetes-mcp-server v0.2.0 dep research — changelog source + risk assessment (AD-238)
feature: 2026/2026-12-ad-238-dep-kubernetes-mcp-server-v0-2-0
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.
research: `RESEARCH.md` (agent-research, 2026-12-15/16) — verdict **SOUND**; read it before acting.

## Goal
Research the already-merged Renovate bump of `ghcr.io/containers/kubernetes-mcp-server` v0.0.69 → v0.2.0 (PR #41, merged 2026-12-14 as e8aa560bb): confirm a viable external changelog source feeds Renovate's Release Notes, and assess config-breakage / breaking-change / security risk of the bump against this repo's deployment contract. Deliver the findings as a comment on PR #41 (the card's explicit ask) plus the retrospective soundness verdict — research landed it: **SOUND** (config-compatible, security-positive, fleet green on all 8 clusters).

## Out of scope
- Changing the image pin itself — v0.2.0 is already on `main` (charts/hivetools/values.yaml:110,159); no new bump is proposed.
- Changing `renovate.json` — research PROVED zero diff needed (Q4): the cf-166 `sourceUrl` rule embeds the upstream GitHub Releases notes; PR #41's body proves it; owner NOTE honored (existing source utilized, nothing reconstructed).
- Fleet operations (rollbacks, restarts, owner rulings on the target-compat-filter default) — findings go to the owner via the PR comment; config edits are owner-owned (Q5: report only).
- The `charts/hivetools` chart itself — the bump touched only the two image lines; no chart/template change is expected.
- The gpu `mcp-wekan-*` CrashLoopBackOff (Q7) — adjacent, the lab's own wekan-mcp image, unrelated to this dep; a separate-card candidate for the owner, never this ticket's work.

## Verified facts (evidence — planner survey + RESEARCH.md, all re-confirmed)
- PR #41 MERGED 2026-12-14 15:21 UTC, commit e8aa560bb, diff = 2 lines in `charts/hivetools/values.yaml` only (`git show e8aa560bb --stat`). Its body embeds full Release Notes for all 5 in-range releases (v0.1.0–v0.2.0), verbatim-identical to the upstream GitHub release pages [RESEARCH S3/S4].
- Round 1 mechanism: upstream has NO changelog file — GitHub Releases ARE the changelog; `renovate.json:506-515` `sourceUrl` rule (cf-166, #279, landed 50 min before the merge) points at it; tag families match, so notes EMBED [RESEARCH S2–S4].
- Round 2 config compat: the lab's TOML contract (`port = "8080"` quoted string, `stateless = true`, `read_only = true`, `--config /etc/kubernetes-mcp-server/config.toml`) is schema-valid at v0.2.0 (vectors table [S1]); the range does NOT cross the v0.0.68 config-rework boundary (lab was already past it); env renames inert (`--config` wins) [RESEARCH].
- Round 2 behavior change: `enable_target_compatibility_tool_filters` default-on at v0.2.0 (#1650) — tools/list surface change, not a crash risk; lab never set the old key, no deprecation warning [S1].
- Round 2 security: the only advisory in range, GHSA-xq9m-mrj7-jv98 (Moderate 6.8, kiali-toolset bearer-token leak), affected v0.1.0–v0.1.1 only — the lab jumped straight to v0.2.0 and never ran a vulnerable version, and enables no kiali toolset; the bump is a security IMPROVEMENT [S5].
- Fleet health (2026-12-16 ~04:45 UTC, ~37 h post-merge): both tiers Running/Ready 1/1 on all 8 clusters; live pod image confirmed v0.2.0; logs clean (pre-existing posture WARNs only); transient proxy-local rollout race benign; watch item: dev+gpu readonly restart blip 2026-12-15 ~16:29 UTC, self-recovered (Q6) [S6].
- STALE PINS left by the merge — TWO test lines plus one doc line (research correction to the plan's original one-line cite): `tests/services/hivetools-kubernetes-mcp-toml.sh:418` (`PIN = …:v0.0.69`, t5) AND `:585` (`EXPECT_IMAGE = IMG + ':v0.0.69'`, the repo-wide sweep), plus `skills/helm-chart-creation/references/mcp-servers.md:397` ("The pin stays `v0.0.69`"; the same bullet's "do not fix the floor down to v0.0.68" guidance remains TRUE and must survive the edit). No other `v0.0.69` pins exist outside tests/docs/plan-history.
- The floor rule `allowedVersions: ">= v0.0.68"` (renovate.json:291-295) is unaffected; `tests/renovate/kubernetes-mcp-version-floor.sh` asserts the floor rule shape — untouched by the merge.
- Prior art in-repo: `storm-runs/kubernetes-mcp-server-flag-removal-toml-config-migration/` (the 2026-10 v0.0.65→v0.0.69 incident research) and the `dependency-management` skill's Known-findings sections (AD-207, AD-214, cf-166).

## Commands
- test: `bash tests/services/hivetools-kubernetes-mcp-toml.sh` (after the re-pin; needs `export PATH=$HOME/.local/bin:$PATH` for helm)
- test: `bash tests/renovate/kubernetes-mcp-version-floor.sh`
- test: `bash tests/services/hivetools-kubernetes-mcp-docs.sh`
- lint: `helm lint charts/hivetools`
- smoke: `helm template hivetools charts/hivetools --set domain=test.example.com --set clusterName=testcluster` then grep the render for `kubernetes-mcp-server:v0.2.0` (both tiers) and absence of `OVERRIDE_` sentinels in the kubernetes entries
- (C01 deliverable) `global-forgejo` `create_issue_comment` on PR #41 — a PR comment is an issue comment; no local command proves it, the posted comment id does.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Post Round 1 + Round 2 + fleet-health findings comment on PR #41 | S | 1 | [] (RESEARCH.md in place) | The card's deliverable; content is fully sourced by RESEARCH.md |
| C02 | Re-pin the stale v0.0.69 references (two test lines + doc line) | S | 1 | [] | Independent of C01; rides the same branch |

## Wave order
1. C01, C02 (independent; run in id order)

## Risks / assumptions
- The verdict is RETROSPECTIVE (merged 2026-12-14, ArgoCD already applied fleet-wide — hivetools ships from `main` by path, no canary); research already verified runtime health, so the soundness verdict rests on config-compat + advisory analysis + the 8-cluster sweep together.
- If a suite run in C02 reddens on something beyond the stale pins, that is a NEEDS_INFO report — never a weakened assertion to force green.
- `global-renovate` runs isolated-filesystem (validate inline `configContent`, never `configPath`) and bundles 44.x while prod runs 45.31.0 (RESEARCH S4) — ground mechanics claims in the live version. Not load-bearing here: Q4 is proven from the PR body itself.

## Open questions
CLOSED — all five settled by the coord's question-triage ladder; recorded answers in `QUESTIONS.md` (read it; never re-ask). Research added Q6/Q7 as watch/placeholder items, also recorded there.

- **Q1 (card timing) — RESOLVED (research rung).** Proceed retrospectively on the merged bump: yes — research confirmed the findings-on-merged-bump framing; verdict phrased as a soundness check (`QUESTIONS.md` Q1).
- **Q2 (scope) — RESOLVED (reversible rung).** Fix the stale references here (C02): yes — suite is red without it; fix is two test lines + one doc line, easy to unwind (`QUESTIONS.md` Q2).
- **Q3 (research scope) — RESOLVED (research rung).** Fleet runtime health verified: research ran the read-only sweep — 8 clusters, both tiers Running/Ready on v0.2.0, logs clean (`QUESTIONS.md` Q3; RESEARCH Round 3).
- **Q4 (renovate config) — RESOLVED (research rung).** Zero renovate.json change: PROVEN — the cf-166 sourceUrl rule embeds the upstream GitHub Releases notes in PR #41's body; owner NOTE honored (existing source utilized, nothing reconstructed) (`QUESTIONS.md` Q4).
- **Q5 (behavior change) — RESOLVED (reversible rung).** Report only: the target-compat-filter finding rides the PR #41 comment; the key is owner-owned configuration (`QUESTIONS.md` Q5).
- **Q6 (watch) — OPEN placeholder.** dev+gpu readonly restart blip ~2026-12-15 16:29 UTC, self-recovered — rides the PR #41 comment as a watch item; owner glance optional (`QUESTIONS.md` Q6).
- **Q7 (adjacent) — OPEN placeholder.** gpu `mcp-wekan-*` CrashLoopBackOff — separate concern/card candidate; rides the PR #41 comment so it is not mistaken for bump fallout (`QUESTIONS.md` Q7).