# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Model routing for this run is fixed by the owner directive of 2026-12-11: `gpu-ai/qwen4-35b-radiance` for EVERY tier (coord and all subagents). The card's Model(s) checklist was empty, so the directive overrides the default routing; the bare `qwen3.8-flash-next-radiance` literal is never used.

## Decisions
- 2026-12-11 cord: Feature folder created at kickoff (before planning) because the checked `Agent Decides Research` stage runs ahead of `Planning` and `RESEARCH.md` must land next to the plan file. The `worktree_create` opencode tool is absent from this session's namespace, so the worktree was minted with `git worktree add --detach` + the sanctioned `kickoff-mint-branch.sh`.
- 2026-12-11 cord: This card is a research-spec card WITHOUT the `Research` board label, so it runs the standard checked-stage loop (not the research-only loop); research is the substance, the deliverable is a PR comment.
- 2026-12-11 plan: One chunk (C01) — the deliverable is a single cohesive comment artifact and the analysis is already done in RESEARCH.md, so composition is one S task. Rejected: splitting Round 1 / Round 2 into separate chunks (artificial — one comment, one review).
- 2026-12-11 plan: The comment is written as `PR240-COMMENT.md` in the ticket folder (the deliverable artifact); the posting leg is NOT a chunk — no Forgejo MCP/write surface is in this session's fleet, so posting is open question OQ-1 (owner/coord leg). Rejected: a contingent "post the comment" chunk (would assume a surface that does not exist).
- 2026-12-11 plan: Validation is a content rubric + grep anchors against the comment, not helm/pytest — there is no code/chart change. Rejected: inventing chart validations (the launch forbids it; there is no chart diff).
- 2026-12-11 plan: STATE.json left untouched (coord-owned per pipeline-conventions and the launch's coord-ownership note); the coord registers the chunk and flips plan_status. Rejected: writing STATE.json (would violate coord ownership).
- 2026-12-12 cord: Plan APPROVED on the owner's proceed directive — the owner dismissed the batched question round and directed "pull in main, after doing that you should be able to create a PR". Treated as approval to proceed with the single-chunk plan; the dismissed questions fall to their recorded best guesses (OQ-1 posting: the `global-forgejo` write tier is now reachable per the owner directive of 2026-12-12, so the run reaches the PR end state — compose, commit, push, open the PR, and post the research comment to PR #240; OQ-2 comment shape: decision-first condensed; OQ-6 changelog fix: deferred, comment presents both). The branch was rebased onto main `7dabf7a61` first. Owner to correct if the approval reading is wrong.
- 2026-12-12 cord: RUN SUPERSEDED takeover — the original registration row (setId 92fb9c98) went DEAD while the session was idle between actions (no competing run; it was the only row for AD-207). The zombie firewall stopped a write; the one sanctioned question "may I continue anyway?" was asked and the owner answered YES. Fresh registration setId 201c11e2 (takeover:true) resumes the run; the card stayed in Executing throughout and no superseded-generation work was lost (files are the bus).

## Deferred