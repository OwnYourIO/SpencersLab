# PLAN: AD-226 — Renovate `github-runners` hold rule (PR #80 "ubuntu to v26" disposition)
feature: 2026/2026-12-dep-ad-226-dep-ubuntu-v26
card: `CARD.yaml` — BOARD RUNS ONLY. Coordinator-written at kickoff; not present yet in this folder (plan role does not write it).

## Goal
Renovate PR #80 bumps `runs-on:` labels in `.forgejo/workflows/` from `ubuntu-24.04`/`ubuntu-22.04` to `ubuntu-26.04` via the `github-runners` datasource — a category error in this repo, where those labels are Forgejo runner-routing labels (pool: `charts/forgejo-runner/values.yaml:177-182`) and no runner advertises `ubuntu-26.04`; merging strands every Forgejo CI job. Per RESEARCH.md and the answered OQ-1, this plan adds a `matchDatasources:["github-runners"], enabled:false` hold packageRule (cilium/openstack precedent), re-pins every stale rule-count test, and lands the OQ-4 documentation line. Closing PR #80 and the PR findings comment are coord/owner-owned, NOT chunks.

## Out of scope
- Closing/commenting PR #80 (coord + owner-owned; agents never close PRs).
- Branch push + PR creation (pipeline-push-pr owns the run end state; not a chunk).
- Any `.forgejo/workflows/` label change (RESEARCH implication 4 — the labels stay exactly as they are).
- A real act-26.04 base migration (OQ-2 answered NOT NOW; future feat ticket if ever).
- `charts/forgejo-runner/values.yaml` label set (unchanged; OQ-3 keeps `ubuntu-22.04`).
- AGENTS.md / rulesync surface edits (generated surface; the OQ-4 doc rides a `.agents/notes/` file + the rule description instead).

## Commands
- json-validity: `python3 -m json.tool renovate.json > /dev/null && echo OK`
- test (count pins + contract legs, per-file bash — the renovate suite is bash scripts, not pytest):
  - `bash tests/services/forgejo-renovate.sh`
  - `bash tests/renovate/chart-yaml-legs.sh`
  - `bash tests/renovate/forgejo-move-config.sh`
  - `bash tests/renovate/services-values-pins.sh`
  - `bash tests/renovate/kubernetes-mcp-version-floor.sh`
  - `bash tests/renovate/catthehacker-changelog-url-rule.sh` (T2 tail-position law must stay green)
  - `bash tests/renovate/github-runners-hold-rule.sh` (new — agent-test writes)
- lint/quality: `npx aislop scan renovate.json tests/renovate/github-runners-hold-rule.sh .agents/notes/2026-12-14-forgejo-runs-on-labels.md` (touched files; error-severity = 0, score floor 80)
- schema (MCP, isolated-FS gotcha — inline `configContent`, never `configPath`): `global-renovate` `validate_config` with the full renovate.json text inline; then `test_package_rules` against a synthetic `github-runners`/`ubuntu` dep to prove the hold matches and disables.
- sweep (no other stale count pin): `grep -rn "len(rules) ==\|rules.length !==" tests/` — every hit re-pinned or accounted for.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | github-runners hold rule + count re-pins + doc line | M | 1 | [] | — |

Single chunk by design: the pair-whole law (AD-214/AD-221 lesson) forces the rule and every count re-pin into ONE commit — a split leaves the suite red between chunks.

## Wave order
1. C01 (only chunk).

## Run protocol (coordinator-owned, NOT chunks)
- PR #80 findings comment (CLOSE recommendation, per RESEARCH.md) posted at the PR end state via `global-forgejo` — coord-owned deliverable.
- PR #80 close: owner/coord decision leg; agents never close PRs.
- Branch push + PR creation: `pipeline-push-pr` end state.
- Plan-approval pause OVERRIDDEN by owner standing directive (coord self-approves; coord records it in DECISIONS.md).

## Risks / assumptions
- **Pre-existing red:** `tests/services/forgejo-renovate.sh` t8 asserts 38 rules but main carries 39 (AD-221's rule landed without re-pinning that leg — verified RED on this worktree at base). The C01 re-pin to 40 absorbs the drift; the t8 message must name both arrivals (39th AD-221, 40th AD-226).
- **Tail-position law:** `catthehacker-changelog-url-rule.sh` T2 requires the catthehacker rule to be the LAST packageRules entry. The new hold rule therefore inserts at index 38, BEFORE catthehacker (index 38 → 39); catthehacker stays last, all earlier byte-identity pins keep their slots.
- renovate.json is plain JSON (no `//` comments) — `json.tool` is the validity gate; `chart-yaml-legs.sh`'s loader strips comments defensively but the file has none today.

## Open questions
- **Q1 (plan).** Exact `description` wording for the hold rule — best guess taken: "AD-226: .forgejo workflows' runs-on: labels are Forgejo runner-routing labels (pool: charts/forgejo-runner/values.yaml), not GitHub-hosted runner selectors — no lab runner advertises ubuntu-26.04; hold the github-runners datasource (PR #80 class)." — impact: prose only; count/shape pins key on matchDatasources/enabled.
- **Q2 (plan).** New contract-test filename — best guess taken: `tests/renovate/github-runners-hold-rule.sh`, mirroring AD-221's `catthehacker-changelog-url-rule.sh` convention — impact: naming only.
- **Q3 (plan).** Fix the pre-existing t8 red (38 vs 39) inside C01 rather than a separate chore — best guess taken: yes, the re-pin to 40 necessarily passes through it; a separate commit cannot land green either way — impact: none beyond the commit message noting the absorbed drift.