# PLAN: llama-swap `unified-vulkan-266 → 281` research — PR #240 comment deliverable
feature: 2026/2026-12-cf-207-dep-llama-swap-v281-research
card: `CARD.yaml` — the card this run holds (AD-207, board run); coordinator-written at kickoff, a snapshot never a freeze. Read order position 2 (after `STATE.json`, before the chunk file).

## Goal
Compose the PR #240 research comment — this card's deliverable artifact — from the completed `RESEARCH.md`, carrying Round 1 (external changelog-source investigation), Round 2 (version-change analysis + risk assessment), and the **NEEDS REVIEW** recommendation, written as a ticket-folder file (`PR240-COMMENT.md`) ready to post. The research is done; the work is faithful, reviewer-actionable composition — not new analysis and not a code change.

## Out of scope
- **The image tag bump itself** (PR #240's `unified-vulkan-266 → 281` code change) — a human/reviewer-owned merge; this card researches and recommends, it does not make the change.
- **The Round-1 Renovate changelog config fix** (sourceUrl override + the UNVERIFIED `extractVersion` bridge) — a separate follow-up card if the owner wants embedded notes; explicitly NOT a rider on #240.
- **Any chart / values / Dockerfile / renovate.json edit** — research found the config schema backward-compatible, so no config change is required; this card changes no code.
- **Performing the pre-merge gates** (the llama-server flag re-audit, the external `/metrics` scrape check, the stale `CF141_SUPERVISOR_TAG` test update) — the comment RECOMMENDS these as reviewer/owner gates; executing them is not this card's work.
- **Posting the comment to Forgejo** — no Forgejo MCP/write surface is in this session's fleet; posting is an owner/coord leg (Open question OQ-1). The plan's chunk work is composition only.

## Commands
This is a research-deliverable card with **no code/chart change**, so the repo's chart gates do not apply. Validation is the comment's content fidelity.
- test: content rubric + grep anchors against `PR240-COMMENT.md` — see chunk `C01` "Tests" (agent-test writes the rubric, agent-review runs it). No pytest suite applies (no code).
- lint: N/A — no code change.
- typecheck: N/A — no code change.
- smoke: N/A — no chart diff; `helm lint` / `helm template` do not apply (there is no chart to lint). Do NOT invent chart validations.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Compose the PR #240 research comment (`PR240-COMMENT.md`) | S | 1 | [] | Single cohesive deliverable — the analysis is already done in `RESEARCH.md`; C01 is faithful composition of one artifact. The posting leg is an open question (OQ-1), not a chunk. |

## Wave order
1. C01 (single chunk; no dependencies).

## Risks / assumptions
- **Fidelity is the quality bar.** The comment must let a PR reviewer act (the three NEEDS REVIEW gates + the upside) without re-reading the 193-line `RESEARCH.md`, and must not drift from it on any load-bearing fact.
- **No posting surface.** Composition is the chunk work; posting to Forgejo is owner/coord-owned (OQ-1). If a write token surfaces later, posting is a trivial follow-on.
- **"Done" = composed + ready to post.** Consistent with the `local` variant and a research-only card: the post itself and the PR #240 merge are owner-owned, like the merge decision generally.
- **Prose quality.** The dev applies comment-slop/aislop discipline (clear, decision-first, no restated-research bloat); the hard `aislop ci` gate targets code files, not this markdown artifact, but the comment should still read clean.
- **Assumption:** the four `RESEARCH.md` open questions are carried by the comment as reviewer/owner checks (not asserted answers), so the comment never overclaims.

## Open questions
Recorded per the no-questions rule (best guess taken; work continues on it). OQ-1/OQ-2 shape the plan; OQ-3…OQ-6 are carried by the comment as open checks and are answered only if the user/owner knows.

- **OQ-1 — posting mechanics.** How does the composed comment reach PR #240? No Forgejo MCP/write surface is in this session's fleet.
  - Best guess: `PR240-COMMENT.md` is the deliverable artifact; posting is a human/owner action (copy-paste) or needs a Forgejo write token the agent lacks. The card's agent-work is done when the comment is composed + ready; the post and the merge are owner-owned.
  - Impact: if no surface appears, the run ends at "comment composed + ready" and the owner posts it; the research substance is complete regardless. A token would make posting a one-call follow-on.
- **OQ-2 — comment shape/length.** Condensed decision-first summary, or fuller reproduction of `RESEARCH.md`?
  - Best guess: decision-first and PR-readable — NEEDS REVIEW + the three gates + the upside up top; Round 1/Round 2 detail and sources below. Condensed vs. `RESEARCH.md`, complete enough to act.
  - Impact: shapes C01's composition. Too long buries the decision; too short forces the reviewer back to `RESEARCH.md`.
- **OQ-3 — external `/metrics` scrape (from RESEARCH.md).** Does any external Grafana/Alloy pipeline scrape `llama-swap:8080/metrics`? (v278 changed metric definitions; no in-repo scrape found.)
  - Best guess: no in-repo scrape (verified); external dependence unknown. The comment carries it as pre-merge gate 2, not an asserted answer.
  - Impact: refines the comment's confidence; does not block composition.
- **OQ-4 — flag re-audit (from RESEARCH.md).** Do the chart's llama-server flags still behave on the v281 bundled llama.cpp (`26f27a09` vs the `b11810`/`e3797b18` they were audited against)?
  - Best guess: flags are standard and the fork "is still llama-server," so breakage is unlikely — but the repo's practice is to re-audit when the engine moves. The comment carries it as pre-merge gate 1.
  - Impact: performing the re-audit is reviewer/owner work, not this card's.
- **OQ-5 — `extractVersion` bridge viability (from RESEARCH.md).** Is the version-bridge viable on Renovate 45.28.5 (tag write-back reconstruction)?
  - Best guess: UNVERIFIED; needs `validate_config` + a live dry-run. The comment presents it as the plausible fix leg, flagged UNVERIFIED, and routes the changelog fix to a separate card.
  - Impact: this card does not validate it; the fix is a separate card.
- **OQ-6 — owner intent on the changelog fix (from RESEARCH.md).** Pursue the Round-1 changelog fix (separate card), or is the link-only `changelogUrl` enough?
  - Best guess: owner decision; the comment presents both options and defers.
  - Impact: "Follow-up cards created" is unchecked, so this run mints no follow-up card; the owner decides later.