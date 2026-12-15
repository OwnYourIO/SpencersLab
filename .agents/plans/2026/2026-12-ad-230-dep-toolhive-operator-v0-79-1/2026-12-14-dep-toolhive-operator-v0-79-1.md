# PLAN: AD-230 — toolhive-operator v0.79.1 research findings; fix the dead sourceUrl rule matcher
feature: 2026/2026-12-ad-230-dep-toolhive-operator-v0-79-1
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal

Research (RESEARCH.md) established the PR #74 bump already landed on `main` via cf-251
(owner ruling) — the merge question is NO ACTION — and this planning round proved the one
repo-side gap research left open: the cf-166 `sourceUrl` rule (renovate.json:425-435) is
**dead for these deps**, because `matchPackageNames` matches the OCI `packageName`
(`ghcr.io/stacklok/toolhive/toolhive-operator`), not the chart-name `depName`. C01 fixes the
matcher so the next toolhive Renovate PR actually embeds release notes; the findings-comment
legs (PR #74 + card) are coord-surface writes, not chunks.

## Out of scope

- Reopening, re-bumping or merging anything for PR #74 — closed, its change already on
  `main` (cf-251 #260, owner ruling). NO ACTION per RESEARCH.md §6.
- Any version/pin change — `charts/hivetools/Chart.yaml` + `Chart.lock` are already 0.79.1
  and mutually in sync (t10 green). No chart surface moves, so no helm lint/template legs.
- The other `matchPackageNames` docker rules (supabase/postgres, neo4j/neo4j, alpine/helm
  hold) — plain docker deps carry `packageName == depName`, so those rules fire; only the
  OCI-helm shape diverges. Untouched here; a future dep-research card can sweep if evidence
  ever shows otherwise.
- The upcoming 0.79.1 → 0.80.0 bump itself — a future Renovate cycle; its PR is the
  empirical confirmation of this fix (and re-run the two-round research shape then).
- `changelogUrl` / top-level `fetchChangeLogs` — both redundant per the AD-214 precedent.

## Evidence base (verified this round, 2026-12-14)

- Renovate looks up OCI helm charts with the **docker** datasource (docs: helmv3 manager
  "OCI Helm charts"; source `helmv3/oci.ts` `getOciChartDep` → `datasource:
  DockerDatasource.id`, caller sets `depName` = chart name, `packageName` = `oci`-stripped
  path). So the research's "helm-datasource escape" worry is void — but the dep shape
  (`depName` ≠ `packageName`) is exactly what kills `matchPackageNames`.
- `global-renovate test_package_rules` (faithful matchers, 44.181.5) against the current
  rule: OCI shape (depName `toolhive-operator`, packageName
  `ghcr.io/stacklok/toolhive/toolhive-operator`, datasource docker, manager helmv3) →
  **no match** (decidedBy `matchPackageNames`); same rule with `matchDepNames` → **match**;
  plain-docker shape (depName == packageName) with `matchDepNames` → **match** (no
  regression); ghcr-qualified-name variant of `matchPackageNames` → match (rejected —
  registry-path hardcoding).
- RESEARCH.md: the rule is the ONLY renovate.json rule touching these deps; PR #74's
  "Docker tag" title corroborates the docker-datasource filing.

## Commands

- test: `python3 -m json.tool renovate.json > /dev/null` (JSON validity)
- test: `bash tests/services/forgejo-renovate.sh` — t8 rule-count pin must stay **38**
  (C01 edits one rule in place; count does not move, no re-pin)
- test: `bash tests/renovate/toolhive-oci-depname-rule.sh` — the new rule-shape test
  (agent-test writes; red before the fix, green after)
- validate: `global-renovate` MCP — `validate_config` + `lint_config` + `test_package_rules`
  with **inline `configContent`** of the edited rule (isolated filesystem: `configPath`
  fails; AD-214 transfer law — hand-typed base64 corrupts, use the localhost http.server
  byte-exact fetch only if full-config validation is wanted)
- quality: `npx aislop` on the changed files before hand-back (repo quality gate)
- helm: n/a — no chart surface touched

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Fix toolhive sourceUrl rule to match OCI helm-chart deps by depName | S | 1 | [] | — |

## Wave order

1. C01 — the only chunk.

## Coord-surface deliverables (not chunks; coord writes, no dev session)

- Findings comment on **PR #74** (closed; `global-forgejo create_issue_comment` — a PR
  comment is an issue comment): already-landed verdict, changelog-source answer, risk
  summary, and the matcher-fix note. Card's explicit instruction; answers research OQ3.
- Summary comment on **card AD-230**.
- PR end state per the board family's `-pr` class (owner directive 2026-12-14): branch
  `ad-230-dep-toolhive-operator-v0-79-1`, push + PR the C01 change.

## Risks / assumptions

- Matcher semantics assumed identical between the tool's bundled 44.181.5 and prod's
  45.28.5 for `matchDepNames`/`matchPackageNames` — stable across that span; the empirical
  confirmation is the next toolhive Renovate PR (its body either embeds notes or the rule
  needs a follow-up — stated in the findings comment so the observation is captured).
- `matchDepNames` is a current (non-deprecated) key; `lint_config` catches deprecated
  matchers, so the validation chain proves it.
- No rule is added, so the pair-whole count law (forgejo-renovate.sh t8, 38) is satisfied
  by an in-place edit; the test still runs to prove it.

## Open questions

Recorded per the no-questions rule (owner policy: coord self-answers, records Q&A on the
PR); plan approval is PRE-GRANTED by the owner launch directive of 2026-12-14.

- **Q1 (research OQ2).** Do any fleet MCPServers run an allow-any-host network profile
  reaching private addresses (v0.79.0 breaking change #3)? — best-guess taken: cf-251's
  AC9 post-sync fleet smoke is the designed catch and its receipt covered the post-0.79.1
  fleet — impact: none on this ticket's code; goes into the findings comment as a
  recorded caveat, not a gate.
- **Q2.** Should the edited rule's description carry the OCI-depName rationale? —
  best-guess taken: yes, one clause (why the key changed, per the comment-law) —
  impact: cosmetic; comment-slop keeps a why that names the constraint.
- **Q3.** Where does the rule-shape test live? — best-guess taken:
  `tests/renovate/toolhive-oci-depname-rule.sh`, sibling to the existing per-rule tests —
  impact: minor; dev may conform to whatever the sibling pattern dictates.