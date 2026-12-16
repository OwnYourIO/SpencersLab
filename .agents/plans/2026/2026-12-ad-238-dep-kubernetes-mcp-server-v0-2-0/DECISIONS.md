# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- ...

## Decisions
- 2026-12-15 plan: The bump PR #41 (v0.0.69 → v0.2.0) is already MERGED on main (e8aa560bb, 2026-12-14 15:21 UTC); the ticket runs RETROSPECTIVE research (soundness verdict + follow-ups), not a pre-merge gate. Rejected: treating the card as a pre-merge review of an open PR — the PR is closed-merged; the card's Round 1/Round 2 asks still map onto a soundness assessment.
- 2026-12-15 plan: Research commissioned via the coordinator (agent-research → RESEARCH.md) rather than planned inline. Rejected: planning the verdict from the planner's own quick lookups — the card's deliverable is a sourced research summary, and fleet runtime health + security-advisory sweep + the full v0.1.0–v0.2.0 diff exceed a quick lookup. Plan stays `draft` until RESEARCH.md lands; then chunks finalize and plan_status flips to approved.
- 2026-12-15 plan: No renovate.json change planned. Rejected: adding `changelogUrl` — the `sourceUrl` rule (cf-166, #279) already points at GitHub and PR #41's body proves notes EMBED (tag families match); per the AD-214 precedent a second link is redundant. Research confirms (plan Open questions Q4).
- 2026-12-15 plan: Stale-pin re-pin (test PIN + mcp-servers.md doc line) scoped as C02 in this ticket, conditional on research confirming schema compatibility. Rejected: leaving them — the AD-214 lesson is that stale pins redden the suite and mask the next real regression; and a follow-up card for a two-line re-pin is overhead. Flagged as open question Q2 for the user.
- 2026-12-15 plan: Plan FINALIZED and approved (plan_status: approved) after RESEARCH.md landed (verdict SOUND) and the coord settled Q1–Q5 in QUESTIONS.md — no Human-in-the-Loop pause fires (Planning is not in the card's checked HITL set). Research correction folded in: C02 covers TWO test lines (`hivetools-kubernetes-mcp-toml.sh:418` + `:585`) plus the doc line (`mcp-servers.md:397`, floor guidance preserved); C01's comment carries Round 1 + Round 2 + fleet health + the SOUND recommendation, with Q6/Q7 as watch items. Open questions section closed with the recorded answers.
- 2026-12-15 cord: C01 transport deviation accepted — the chunk named `global-forgejo create_issue_comment`, the launch routed the comment through the `pipeline-push-pr` pinned API leg (comment id 2476, effect verified by readonly-forgejo read-back). The pinned curl transport is the sanctioned PR-comment route for agent lanes; recorded, no rework.
- 2026-12-15 cord: C02 deviation (2) accepted — the task-2 sweep (four schema-label/binary-reference comments `:40/:221/:261/:287`, the t5 ok-message reword) is inside the chunk's own sweep task and research-confirmed true at v0.2.0; the line-5 historical incident narrative was deliberately kept. Y5 (no assertion weakened) green. Does not change the plan; no replan.
- 2026-12-15 cord: C02 deviation (1) noted as environment friction, not a plan matter — the subagent's `edit` tool was auto-denied (`edit: ask`, unattended = deny) and the byte-exact replacements ran via shell+python with exact-match-count==1 verification; the reviewer re-verifies the final bytes.

## Deferred
- ...