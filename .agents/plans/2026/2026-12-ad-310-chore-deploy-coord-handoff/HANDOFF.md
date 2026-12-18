# HANDOFF.md — AD-310 launch brief (long-form fallback)

The reconciler's HANDOFF brief rode the spawn message's long-form fallback: content
too long for the ~1.2 KB prompt ceiling went to this file, the prompt carried the pointer
(the `boards` Long-form handoff route).

- Card: [AD-310](https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/PwLrWnqTEgk7DefhK) (board TNQJ2BrXenZovngTS)
- Parent (reconciler) session: `ses_d757b172affeiGwGaeYumlwRuQ`
- Provider: Local (standing default) · Type: chore · Difficulty: Easy (whole-run lock; tiers `route:<role>-easy`)
- Coord variant: `agent-board-coord-pr` (PR end-state lane)
- Lifecycle: blank → default nine-stage loop · HITL: blank → Deployment stop only (work is NOT LARGE)
- Slug/branch/worktree: `ad-310-chore-deploy-coord-handoff` (minted at `f1be4340f0f58ba340ba3a64023bc24e47c293e1`)
- Coord session: `ses_d74c3c6f4ffeotsMgP68V9cv8y` (`gpu-ai/route:coord-easy`)
- Directive (owner, 2026-12-18, verbatim in the spawn brief): the deploy watcher's work-goes-back hand-back must MESSAGE the parent coord session via the session-API prompt route (synthetic/queue) — RESULT text alone is not enough. Doctrine homes: `pipeline-role-deploy`, `pipeline-role-coord` (step 8b/10), `boards` deploy-followup; rules law: edit `.rulesync/` sources, `rulesync generate`, never hand-edit generated surfaces.
- Open questions ledger at intake: none — EXPLORE found no gaps needing the user.

**Owner addendum (second round, 2026-12-18 — recorded verbatim on the card description):** "any work the coordinator RECEIVES via this handoff (the deploy agent's findings message asking for further work) is expected to be done UNDER the coordinator and ITS subagents — the coord executes the refinement within its own run (via its own subagent launches as needed), never handing it to another session or spawning an independent top-level run for it."