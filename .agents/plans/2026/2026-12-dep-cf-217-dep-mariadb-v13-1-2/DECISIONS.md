# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Plan Commands = the repo's validation shape (helm lint/template + grep + renovate config checks); there is no unit-test suite for chart values.

## Decisions
- 2026-12-14 plan: This branch carries NO pin bump — PR #128 (renovate/mariadb-13.x, human-owned merge) owns the 13.0.2 → 13.1.2 change; this branch ships only the version-agnostic gate (C01) + renovate rule (C02). Rejected: re-bumping both pins here (merge collision with the PR; duplicates a human-owned surface).
- 2026-12-14 plan: ilias gate spelled as `old_mode = UTF8_IS_UTF8MB3` in myCnf. Rejected: explicit `utf8mb3`/`utf8mb3_general_ci` charset/collation spelling (equivalent, but replaces two working lines with a bigger diff and re-types the alias resolution); rejected: verify-ILIAS-tolerates-utf8mb4 (riskier on a live instance, and the chart documents the 3-byte requirement).
- 2026-12-14 plan: renovate rule ships NOW as C02 (full sourceUrl + changelogUrl shape), not a follow-up card and not changelogUrl-only. Rejected: follow-up card (tiny, zero-risk, precedent exists — AD-207); rejected: changelogUrl-only (leaves the release-body gap that is the whole point of the ticket). Fallback if the user rejects the sourceUrl repoint: drop sourceUrl from the rule.
- 2026-12-14 plan: two S chunks, not one. Rejected: single combined chunk (unrelated subsystems — chart template semantics vs renovate config; a reviewer could reasonably reject C01's charset decision while approving C02 outright). Split on reviewability per pipeline-role-plan.
- 2026-12-14 plan: erp-next `10.6 LTS` comment drift and the playsms `lts` float are flagged, not fixed (RESEARCH.md: adjacent drift, not blockers). Recorded as open question Q4 for the user.

## Deferred
- LTS convergence (11.8 vs rolling 13.x) for erp-next/ilias/playsms — owner governance decision, recorded in RESEARCH.md.
- Backup-before-sync for both MariaDB instances at merge time — human/owner operational leg (no Deployment stage checked); re-statused 2026-12-14: the merge that triggers it is now THIS branch (C03 carries the bump), not PR #128.

## Post-question-round rework (2026-12-14, answers folded by plan)
- 2026-12-14 human (Q3, OVERTURN): the pin bump IS re-applied on this branch — both MariaDB CR pins 13.0.2 → 13.1.2 together, as new chunk C03. Supersedes the plan's original PR-#128-only stance (first Decisions block). Acknowledged consequence recorded in the plan's Risks: PR #128 may be closed instead of merged — the human's call at merge time.
- 2026-12-14 human (Q4): the erp-next stale "MariaDB 10.6 LTS" comment IS fixed — folded into C03 (the chunk that touches that file), superseding the flag-only stance above.
- 2026-12-14 human (Q1/Q2/Q5): C01 (old_mode gate), C02 (renovate rule now) and the no-further-CVE-research acceptance stand as planned.
- 2026-12-14 plan: kept three separate S chunks rather than folding C03 into C01 — the gate decision and the bump are independently rejectable, and C03 also carries the erp-next file C01 never touches. C01's pin-invariance ACs reworded to "C01's diff touches no image line" so the two chunks do not contradict.
- 2026-12-14 coord: test session ses_d898680aeffeqRso2XV3H2Fzgs wrote all three suites (tests/services/mariadb-ilias-oldmode.sh, tests/renovate/mariadb-changelog-rule.sh, tests/services/mariadb-pin-bump.sh); red-by-design confirmed pre-implementation, green path proven via simulation (reverted). Sentinel deviation ACCEPTED: the "no OVERRIDE_*" assertion is scoped to the rendered MariaDB CR document, not the full chart render — the charts' ExternalSecrets legitimately render OVERRIDE_VIA_CUSTOM_VALUES placeholders on baseline (measured 4/chart), so a full-render check would fail on code unrelated to C01/C03. C02's MCP-only ACs (global-renovate trio) are validated by review via inline configContent per the chunk's Test notes — never repoPath.