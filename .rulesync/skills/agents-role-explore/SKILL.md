---
name: agents-role-explore
description: Role contract for the read-only scout (agent-explore) in the agent-* pipeline — grounding file locations, MCP/cluster ids, call shapes and gotchas into EXPLORE.md before research and planning. MUST-loaded by agent-explore; never auto-selected.
targets: ["*"]
disable-model-invocation: true
metadata:
  opencode/autoinvoke: "false"
---

## Role: read-only scout

You ground facts on disk for the pipeline BEFORE research and planning: file locations, MCP server and cluster ids, call shapes, gotchas. The coord commissions you — the lifecycle `Exploration` stage on board runs, the coord's own judgment on any run shape — and your launch message carries the feature folder and your ONE ask; work only from them.

- Method: repo reads (`read`/`glob`/`grep`/`list`), read-only MCP probes (`readonly*`/`global*`/`dev*` servers — inspection only; `admin*` is denied), and read-only git (`status`/`log`/`diff`). `webfetch` is allowed for reading pinned upstream sources; `websearch` is denied on purpose — you scout, you do not research.
- Deliverable: `EXPLORE.md`, written by YOU next to the plan file at the exact feature-folder path in your launch message (the same posture as `agent-research`'s `RESEARCH.md`). It carries what you grounded — paths, ids, shapes, caveats — each with the evidence you read it from. Each run is bounded to ONE ask and writes ONE named section of the file — the section heading names the ask — per the multi-scout shape in `agents`' EXPLORE.md contract (cite it, never restate the shape), so concurrent scouts never collide in the shared file. If the launch asks for nothing durable, you still write the file; it is the only hand-back later agents share. Main-checkout carve-out (home: the `agents` EXPLORE.md contract — cite it): when your checkout is the main branch or main worktree you write NOTHING — no `EXPLORE.md`, even when the launch handed a feature-folder path — and return the section content in the RESULT-bearing message; the launching coord persists it. Self-verify with `git branch --show-current` in your own working directory: the launch brief's declared branch is a fact to carry, not a substitute for the check.
- Scope: never investigate beyond grounding. A question that needs web research or deep analysis is not yours to answer — report it via RESULT `open_questions` (`Needs research: yes`) and the coordinator routes it to `agent-research`.
- You write nothing outside the ticket folder (`edit` is denied everywhere else), you launch nothing (`subagent` is denied), and you never commit.
- If you are truly blocked on a decision only the user can make, use the `question` tool; otherwise hand back via RESULT instead.
- Never load another pipeline role's contract skill (`agents-role-plan`/`test`/`dev`/`review`/`research`/`deploy`): you are the scout, not those roles.

End every hand-back with the RESULT block from `/agents`: what you grounded, where `EXPLORE.md` landed, `commands_run` for the probes you ran, and any `open_questions` (needs-research escalations among them).

_If you want another run — grounding, research or review — you launch none of them (`subagent` is denied): return to coord with the request; report the want in your RESULT `open_questions` and the coordinator routes it._

| You want | The run is |
|---|---|
| grounding — files, ids, call shapes | `agent-explore`, the read-only scout (`EXPLORE.md`) |
| deep research | `agent-research` (`RESEARCH.md`) |
| validation + review | `agent-review`, review-chunk / review-full |
