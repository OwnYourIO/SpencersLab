# PLAN: AD-278 — debian:13-slim digest research (PR #2 `62bd423a→8aa5a7bf`) + changelog-config fix + bump pair
feature: 2026-12-ad-278-dep-debian-13-slim-8aa5a7b
card: `CARD.yaml` — board run (WeKan AD-278, card FXR7bTtbwCW5b8WXW). The card this run holds; coordinator-written at kickoff, a snapshot never a freeze. Not present yet in this folder (plan role does not write it).

Grounding: `RESEARCH.md` (agent-research) — **coord commissions it before the test wave** (Q0; see Run protocol). Sibling shapes: `2026-12-cf-207-dep-llama-swap-v281-research/` (research-deliverable card), `2026-12-dep-ad-226-dep-ubuntu-v26/` (rule insert + six-site count re-pin law), `2026-12-ad-227-dep-node-exporter-full-v46/` (COMMENT-PR draft + coord-posted comment). Skills: `dependency-management` (standing policy + mechanics), `comment-slop` (comment artifact).

Owner scope answers (2026-12-16 batched round, QUESTIONS.md ledger): the run APPLIES the changelog-config fix (Q1 — not a separate card), re-pins the c2 test (Q2 — "go ahead and make the needed fix too"), comment is decision-first condensed (Q3), no follow-up card (Q4).

## Goal

Research Renovate PR #2 — the `debian:13-slim` digest bump `62bd423a…→8aa5a7bf…` in `containers/coder-workspace/Dockerfile` — in two rounds (Round 1: viable external changelog source + how Renovate changelog tracking can be configured to fill the gap; Round 2: what changes between the digests + risk assessment + recommendation), then LAND the owner-scoped fixes on this branch: the Renovate changelog-config fix for the dep, the digest bump absorbed as a pair with the `image-structure.sh` c2 re-pin, and a decision-first PR #2 comment (`COMMENT-PR2.md`) composed in the ticket folder and posted by the coordinator at run end. Nothing reaches `main` without the owner's PR merge.

## Verified facts at plan time (2026-12-16, evidence noted)

- Current pin: `containers/coder-workspace/Dockerfile:38` — `FROM debian:13-slim@sha256:62bd423aeee912639ca8ee681c2b762cb3e25137e0a92b20be455898a9f034ad` (grep, this worktree).
- PR #2 (open, mergeable, base `main`): single-line diff to `FROM debian:13-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0` (readonly-forgejo `get_pull_request_diff`, 2026-12-16). Body: source link `github.com/debuerreotype/docker-debian-artifacts`, `hub.docker.com/_/debian`, Renovate 44.181.5, **no `### Release Notes` section** (cf-166 EXPLORE §4: PR #2 is in the 46-PR no-RN set; digest pins are "structurally note-less under the landed config").
- GitHub-token half of Round 1 is pre-answered by cf-166 §3: `.forgejo/workflows/renovate.yaml` carries `RENOVATE_GITHUB_COM_TOKEN` (read-only donor, "already wired, sufficient for GitHub changelog fetch"); `fetchChangeLogs` valid values are `off|branch|pr` (default `pr`), never `on`/`auto` (cf-166 probe evidence).
- `tests/coder-workspace/image-structure.sh:46` pins `BASE_IMAGE` to the OLD digest; c2 (lines 89–92) asserts the Dockerfile FROM line matches it exactly — a lone bump OR a lone re-pin reds c2; the pair is forced (pair-whole law, AD-214/AD-221/AD-226 lineage). It is the repo's validation suite, not a CI leg (no `.forgejo` workflow runs `tests/`).
- renovate.json on this branch: **41 packageRules**; catthehacker at index 40 (LAST — tail-position law, AD-221 T2); AD-226's github-runners hold at index 39; AD-227's gnetId-1860 sourceUrl at index 32 (mid-tail insert precedent). No debian/docker-digest changelog rule exists (grep 2026-12-16).
- Count-pin sites reading 41 (six — five suite pins + the AD-226 test's `EXPECTED_RULES` cross-grep): `tests/services/forgejo-renovate.sh:392`, `tests/renovate/chart-yaml-legs.sh:254`, `tests/renovate/forgejo-move-config.sh:214`, `tests/renovate/services-values-pins.sh:156`, `tests/renovate/kubernetes-mcp-version-floor.sh` (k2 comment ~141 + assertion), `tests/renovate/github-runners-hold-rule.sh:35` (`EXPECTED_RULES=41`). A new rule → all six re-pin to 42.

## Out of scope

- **Merging anything / any `main` advance** — human-owned, always (this branch reaches main only via the owner's PR merge).
- **Closing PR #2** — owner/coord post-merge housekeeping (agents never close PRs); once this branch merges, PR #2's content is in main and the owner closes it — the comment names the supersession.
- **The research rounds themselves** — coord-commissioned (`agent-research` → `RESEARCH.md`), not a chunk (pipeline-conventions: research is commissioned, never ad hoc).
- **Any chart / values / Helm surface** — untouched; `helm lint`/`helm template` have no target and do NOT apply (cf-207 idiom: do not invent chart validations).
- **The pre-existing carryover finding** (`services-values-pins.sh` v3 prose "expected 39" vs its 41 assertion, AD-226 final-review minor) — not this run's concern (one-branch-one-concern); the re-pin touches the assertion line, and the dev may extend the adjacent prose to match while there — optional, not an AC.

## Commands

- json-validity: `python3 -m json.tool renovate.json > /dev/null && echo OK`
- test (renovate suite — bash scripts, run per-file from repo root; the scripts cd to the toplevel themselves):
  - `bash tests/services/forgejo-renovate.sh`
  - `bash tests/renovate/chart-yaml-legs.sh`
  - `bash tests/renovate/forgejo-move-config.sh`
  - `bash tests/renovate/services-values-pins.sh`
  - `bash tests/renovate/kubernetes-mcp-version-floor.sh`
  - `bash tests/renovate/catthehacker-changelog-url-rule.sh` (T2 tail-position law must stay green)
  - `bash tests/renovate/github-runners-hold-rule.sh` (EXPECTED_RULES cross-grep leg)
  - `bash tests/renovate/debian-changelog-rule.sh` (NEW — agent-test writes; C01's contract)
- test (bump pair + comment): `bash tests/ad-278-dep-debian-13-slim/bump-pair.sh` and `bash tests/ad-278-dep-debian-13-slim/comment-rubric.sh` (NEW — agent-test writes)
- test (coder-workspace suite): `bash tests/coder-workspace/image-structure.sh` → c2 exact-match leg green with the red set unchanged from base (47 pass / 7 fail, all pre-existing — AD-278 ruling; full green is unreachable in C02's file scope)
- sweep: `grep -rn "len(rules) ==\|rules.length !==\|EXPECTED_RULES=" tests/` — every renovate.json count literal reads 42 (remaining hits count unrelated wekan/pipeline rules)
- lint/quality: `npx aislop ci --changes` → rc 0 (the CI gate shape; `aislop scan <files>` is not runnable — `scan` takes a directory, AD-226 review finding)
- schema (MCP, isolated-FS gotcha — inline `configContent`, never `configPath`; AD-214 friction): `global-renovate` `validate_config` with the full renovate.json text inline; then `test_package_rules` against a synthetic `docker`/`debian` dep to prove the new rule matches and contributes the ruled keys
- helm: N/A — no chart touched; do NOT run or invent chart gates

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | renovate.json debian changelog-config rule (Round-1-ruled shape) + six count re-pins + contract test | M | 1 | [] | gated on `RESEARCH.md` Round 1 (the rule shape is its ruling); pair-whole forces rule + all six re-pins into ONE commit |
| C02 | bump pair: Dockerfile FROM → `8aa5a7bf…` + `image-structure.sh` c2 re-pin, one commit | S | 1 | [] | independent of C01; pair-whole forces both halves into ONE commit (either half alone reds c2) |
| C03 | Compose the PR #2 research comment (`COMMENT-PR2.md`, decision-first) | S | 2 | [C01, C02] | the comment reports the research findings AND what this run landed; it must reflect the final tree |

## Wave order

1. C01, C02 (independent of each other; C01 gated on `RESEARCH.md` existing — dev must not start before it; C02 is not research-gated — both digests are verified facts)
2. C03 (after both land)

## Run protocol (coordinator-owned, NOT chunks)

- **Research**: coord launches `agent-research` (storm + searxng/global-searxng; `dependency-management` skill) BEFORE the test wave — Q0 `Needs research: yes`; `RESEARCH.md` lands next to this plan file. Round 1 rules the C01 rule shape; Round 2 rules the comment's verdict.
- **Plan approval**: DONE without a human pause — the card's Human in the Loop set is Final Review only (Planning not checked), per the coord's rework directive; `plan_status` moves to `approved` in this write.
- **PR comment**: post `COMMENT-PR2.md`'s content as a comment on PR #2 (https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/2) via `global-forgejo` `create_issue_comment` (a PR comment is an issue comment; AD-227 precedent, `-pr` lane write row per owner directive 2026-12-12); the committed draft makes the posted text reviewable.
- **Board end state**: validations green → card to Review → `pipeline_release(outcome:"done")`. HITL = Final Review — the final whole-plan review is the human gate; the PR merge stays human-owned regardless.

## Risks / assumptions

- **C01's rule shape is research-gated.** The chunk carries a `<PLACEHOLDER>` for the ruled keys; RESEARCH.md wins over any guess here. If Round 1 finds NO viable changelog source at all (the likeliest outcome for a digest-only docker update — cf-166: digest pins are structurally note-less; zero tag correspondence kills even sourceUrl), the honest fix is the link-only/`fetchChangeLogs` shape research rules, and the comment says plainly that no config can fabricate notes for a source with no releases/tags.
- **C02 ordering sensitivity.** If PR #2 merges to main before this branch lands, the Dockerfile task becomes a no-op on rebase and the pair collapses to the re-pin alone — coord handles at rebase; the pair-whole commit shape is unchanged.
- **Round-2 veto.** If RESEARCH.md rules the bump HIGH-RISK / NEEDS REVIEW with gates, C02 still lands on the BRANCH (branch ≠ merge) and the comment carries the gates — coord may gate C02's launch on the verdict; the owner decides the merge at the PR either way.
- **PR #2 supersession.** After this branch merges, PR #2's one-line change is already in main; the owner closes PR #2 (agents never close PRs). The comment names this so the PR history reads coherently.
- **One-branch-one-concern.** Pre-existing suite reds outside this dep's blast radius are report-only (AD-221/AD-223 precedent). Ruled 2026-12-16 (planner consult): `image-structure.sh`'s base 7 reds — the c2 annotation leg contradicting C02 AC3 (cf-95 f9a08f133 removed the annotation) + 6 stale c3 pins — are in this class; C02 AC2 amended to the unchanged-red-set gate; suite repair is a separate concern, owner's call (QUESTIONS.md/DECISIONS.md).
- **Fidelity is the quality bar (C03).** The comment must let a PR reviewer act without re-reading `RESEARCH.md`, and must not drift from it or from the landed diff.

## Open questions

None — Q1–Q4 were answered in the 2026-12-16 batched round (ledger: `QUESTIONS.md`); Q0 was a coord action (research commissioning), carried in the Run protocol. The plan rests on no invisible guesses.