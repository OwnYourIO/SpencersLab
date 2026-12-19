# HANDOFF — AD-320 launch brief (coord-written, fallback route AD-252/253)

Provenance: written by the coordinator (agent-board-coord-pr, session ses_d745b3048ffeXcn4a88F7dc60t) at kickoff because the reconciler's plans-tree write grant died mid-session; the launch brief rides this file. Card: [AD-320](https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/fB9RwxpLzQyfomcSq) ("Dep-mgr worktree context: scheduled path has no coordinator — work must land in a worktree"). Session: [ad-320-chore-dep-mgr-worktree-context](https://openchamber--main--spencerslab-claud--thehackmeister-coder.spencerslab.com/?session=ses_d745b3048ffeXcn4a88F7dc60t)

## Resolved answers (consumed, never re-asked)

- Provider: Local (standing default, launch brief). Type: chore. Model tiers: inherit — no model passed for any role.
- Slug: ad-320-chore-dep-mgr-worktree-context; feature folder, worktree, branch and session title all named from it.
- Variant: agent-board-coord-pr (PR end state); parent session ses_d757b172affeiGwGaeYumlwRuQ.
- Checklists: all five blank → standard default loop (Kickoff, Exploration, Agent Decides Research, Planning, Test Writing, Chunk Development, Chunk Review, Final Review, Deployment); HITL default = Deployment (+ Planning only if LARGE — coord judges at plan approval); Interactive unset → Async; Parallel Sessions unset → 4 fan-out.
- Worktree: .agents/worktrees/ad-320-chore-dep-mgr-worktree-context, minted detached at 582cd537777a06134dcb3458790f7beb76496795, branch minted at the same sha.

## Owner directive (card description, verbatim)

> Owner directive, 2026-12-18 — worktree context gap on the dep-mgr scheduled path.
>
> **Finding (audit, 2026-12-18):** coord has the worktree context (kickoff mints it; path rides STATE.json + every launch brief); agent-deploy has it (inherits the coord's worktree via the launch brief; workspace-isolation tool rows + hand-back close in its definition). **agent-dep-mgr is the gap:** on the scheduled nightly path there is NO coordinator — nothing mints or moves a worktree for it (its own permission comment calls the surface "the surfaces their coordinator owns"), its body never tells it to verify it is working in a worktree, yet it holds git-write rows (add/commit/push). A scheduled dep-mgr doing commit work would do it in the loop's checkout — the main checkout.
>
> **Directive:** give agent-dep-mgr the context it needs so its work is in a worktree — the scheduled path included. The run works out the exact mechanism (e.g. a worktree-verification duty before any git write in its contract + body; the sanctioned path when no coordinator exists to mint one — including whether a permission/launch-surface change is needed, which stays owner-owned), and asks only if genuinely unsure.
>
> Rules law: edit the .rulesync/ sources (agent-dep-mgr.md, pipeline-role-dependency) and rulesync generate; never hand-edit generated surfaces.
>
> **Scope addition (owner, 2026-12-18, second round):** ...AND the handoff/questions must FOLLOW the work — the dep-mgr's RESULT hand-off, questions and any follow-up context must be grounded in the worktree where the work actually happened (session location, ticket folder, branch and worktree consistent; a fresh start re-reads the folder through the session's location, never a plans-tree scan). The fix covers both directions: the work lands in the worktree, and the work's handoff/questions follow it there.

## Notes for the planner

- Touch surfaces named by the card: `.rulesync/subagents/agent-dep-mgr.md` (source → generated `.opencode/agents/agent-dep-mgr.md`) and `.rulesync/skills/pipeline-role-dependency/` (the dep-mgr role contract). Twin law: shared rows between agent sources move in one commit; generated surfaces are tracked and committed together with sources (`rulesync generate`, second run a no-op, `rulesync generate --check` clean).
- The card explicitly leaves the exact mechanism to the run, including whether a permission/launch-surface change is needed — permission-block changes stay owner-owned, so the plan should propose contract/body changes the owner can ratify and flag any permission row the mechanism would need as an owner leg rather than editing grants unilaterally.
- Validation for this repo's agent-machinery lane: `rulesync generate --check`, `tests/agent-perms` (the A25-style floor pins), and whatever surface tests exist for agent sources — record the exact Commands.
- The card's comment thread is empty at claim time; no rework context.