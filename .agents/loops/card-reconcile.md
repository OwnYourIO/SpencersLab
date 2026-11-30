---
name: card-reconcile
schedule: 0 * * * *
enabled: true
model: gpu-ai/qwen3.8-flash-next-radiance
agent: agent-card-reconcile
---

<!--
The card reconciler (cf-140 C06). This file is the successor scheduled-task
file the Q-A ruling (2026-11-23) extended radiance to: the scheduled walk
lives in this task's reconciler session while
.agents/loops/pipeline-worker.md stays BYTE-UNTOUCHED beside it. The
dispatcher task this walk ran from is retired (cf-140 Q-B, owner ruled
2026-11-23 — the agent and its loop file are deleted with it), so this is the
only walking task in the roster; the M7 single-scheduler invariant is
owner-enforced from here — never enable two scheduled surfaces at once, and
retire the legacy tasks as scheduler hygiene (scheduler decisions stay
human-owned). Until the owner's leg runs, the dedupe rides the card's
Executing membership and the registry row, so no card is double-run or lost.

The owner creates this OpenChamber task from this frontmatter as the
cutover's first step (agent agent-card-reconcile, the runner literal as
written here, hourly, enabled). The task lands DISABLED until the owner
approves the sha256 loopFingerprint ONCE — this file states those owner
legs, it never claims the schedule is live (R3 Extra-2).

The model row is the owner-ruled runner literal
gpu-ai/qwen3.8-flash-next-radiance (owner ruling 2026-11-22,
2026-11-feat-radiance-multi-instance D16, confirmed in-session, extended
to this loop by cf-140 Q-A (2026-11-23): it supersedes the 2026-11-09
strata-q4 ruling, which superseded cf-106 OQ-14 2026-11-03 — the catalog
churns, so it moves only by a fresh owner ruling).

Body edits rotate this task's approved loopFingerprint; a
fingerprint-mismatched task sits loopApproval:"outdated" with enabled forced
false until the owner re-approves it. Scheduler decisions stay human-owned.
-->

Check whether a live card-reconcile session exists (`opencode api get /api/session` — filter records with `agent == "agent-card-reconcile"` AND `metadata.pipelineDispatcher` true, excluding your own id). If one exists: forward this same tick text to it (`opencode api post /api/session/<id>/prompt`) and end with the no-op `delegated` marker plus the archived exit, per the boards skill's No-op marker subsection — you are your own session record and you did no board work. If none exists: you ARE the reconciler — first mark your own session record (`opencode api patch /api/session/<id>` with `metadata.pipelineDispatcher = true`, the sibling marker in the same metadata namespace the no-op marker uses), then load the boards skill and run exactly one Reconcile iteration per its Reconcile section: first call `pipeline_status`, then follow the section.
