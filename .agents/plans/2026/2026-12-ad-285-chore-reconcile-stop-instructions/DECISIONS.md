# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions

- Source-only edits: `.rulesync/subagents/**` is edited, `.opencode/agents/**` is regenerated — the generated twin is never hand-edited (AGENTS.md hard rule; agents-sync).
- The literal `pipelineNoop` may not appear anywhere under `.rulesync/` or `.opencode/` outside its two normative homes (N3 strays scan); the agent wording cites "the boards skill's No-op marker subsection" instead.

## Decisions

- 2026-12-16 plan: deliverable is the SELF-INTERRUPT quiet exit (RESEARCH ask 2(a)/(c)) — end a working tick by `opencode api post /api/session/<own-id>/interrupt` as the literal last action. Rejected: archive-with-marker (archive is not a suppressor; writer predicate fails on working ticks), marker route on working ticks (collides with writer-predicate doctrine + census tests; owner-ruling fence), title/rename (predicate reads neither), question-pause end (not an end). Why: only instruction-only mechanism that exists — ignored event, existing grant, zero plugin bytes.
- 2026-12-16 plan: one chunk, S — research is done; the edit is one body paragraph in one source file plus generated output. Rejected: splitting edit and regeneration into separate chunks (one concern, must land in the same commit per rulesync law).
- 2026-12-16 plan: wording carries the ordering law (interrupt last, after all writes), the fire-and-forget posture, the omitted `resume`, and the unchanged honest limit (crashes still alert). Rejected: silent-only wording (RESEARCH: the wording must name the limit, no widening of silence).
- 2026-12-16 plan: the next-tick lookup wrinkle (OQ-4) is carried as an open question, not solved — the loop file is byte-frozen and out of scope; both lookup outcomes are push-silent.

- 2026-12-16 coord/human: the batched round breached (>15 min, sanctioned stop taken); the owner then directed in-session "Lets take your suggestions and find out" — Q1..Q4 settle on the plan's recorded best guesses (Q1 YES in-fence; Q2 either, loop file untouched; Q3 yes, smoke on first manual tick; Q4 omit resume). Owner-delegated, no independent answers; provenance recorded here and in STATE.json `awaiting_answers`.

## Deferred

- Engine-side marker via `ctx.session.update` for working ticks (boards skill Honest-limit deferral): owner-ruling ask, minimal form recorded in RESEARCH ask 2(b); not designed here.
- Next-tick forward-vs-fresh preference against a terminal-but-present interrupted reconciler record (Q2/OQ-4): owner-deferred 2026-12-16 — either posture is push-silent and the loop file stays byte-frozen; a deliberate answer, if ever wanted, is a separate board note.

## Batched-round resolutions (2026-12-16)

- 2026-12-16 cord: the batched round ran; owner had no independent answers and directed "Lets take your suggestions" — Q1 (self-interrupt inside the fence: YES, deliverable proceeds), Q2 (either next-tick posture, no loop-file change), Q3 (best guess yes on repo/test evidence; smoke on first manual tick, no live probe), Q4 (omit `resume`). All owner-delegated on the plan's recorded best guesses; plan of record finalized, `plan_status: approved-ready`.