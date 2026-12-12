---
name: pipeline-worker
schedule: 0 * * * *
enabled: false
model: gpu-ai/qwen3.8-flash-next-radiance-long-context
agent: agent-board-coord-pr
---

<!--
RETIRED HISTORY (cf-178 rulings 5 + 6, 2026-12-07): this was the second live
walker — a double-taker. D11's evidence: both files fired the same hourly slot
on 2026-12-04 04:00 UTC and the live scheduler carries zero enabled tasks. Do
NOT re-enable this loop or its OpenChamber task without a fresh owner ruling
(this retirement lands as the AC6 owner leg; the legacy "Hourly Pipeline call"
daily task, enabled:false per the 2026-11-07 probe, is the precedent). The
"byte-untouched at its 2026-10-29 verification" wording was written in that
era and is superseded — the freeze was lifted while in it.

Model row: the served runner literal
gpu-ai/qwen3.8-flash-next-radiance-long-context (ruling 6). The
2026-12-07 record retired the id gpu-ai/qwen3.8-flash-next-radiance as
superseded (D35: its deployment rode the repointed peers.radiance hop, whose
engine checks the requested model by name and rejects the bare id). Chain of
the row: cf-106 OQ-14 2026-11-03 -> strata-q4 2026-11-09 -> 2026-11-22
2026-11-feat-radiance-multi-instance D16, confirmed in-session; the catalog
churns, so the row moves only by a fresh owner ruling.

Body edits rotate the task's approved loopApprovals fingerprint; a
fingerprint-mismatched task sits loopApproval:"outdated" with enabled forced
false until the owner re-approves. permissionAutoAccept ("Always Allow") is
UI-only, survives loop re-sync; ledger card L1 tracks removing the need.

Swap target: if a live smoke ever proves slash dispatch from loop text,
replace the body with the bare command /pipeline-tick and nothing else.
Operand row: a loop must name a loadable agent — two authorized moves on this retired row, both dated: cf-197 Q-A (2026-12-11) deleted the agent-board-coord alias source and the row moved to its surviving -local lane; the owner directive of 2026-12-12 made the PR class the board family's default — a board run reaches the cf-251 PR end state and the -local class cannot push — so the row now carries agent-board-coord-pr. The enabled/schedule/model rows stay byte-untouched (cf179-c4 scheduler seal).
-->

Load the boards skill and run exactly one Parallel pipeline loops iteration. First call pipeline_status, then follow the skill. This one scheduled task serves both Provider flavors — the card's `Provider: API` or `Provider: Local` label routes the model inside the run, per the boards skill's Provider filtering section, and a run that takes an unlabeled card asks the user which provider applies before any routing. The run starts with the structural board-context block and receives the claimed card's details on the claim answer, so the first turn does not spend round-trips; a no-work tick takes the marked, archived exit the boards skill's No-op marker section defines.