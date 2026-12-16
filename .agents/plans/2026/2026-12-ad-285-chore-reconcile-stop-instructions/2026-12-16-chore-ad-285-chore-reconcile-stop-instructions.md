# PLAN: Reconcile-agent stop instructions (quiet exit for working ticks)
feature: 2026/2026-12-ad-285-chore-reconcile-stop-instructions

## Goal

Give the scheduled reconcile session (`agent-card-reconcile`) an honest instruction for ending a WORKING tick without firing the question-notify completion push: after all tick writes are complete, end the turn by self-interrupting (`opencode api post /api/session/<own-id>/interrupt` — a grant the agent already holds, and `session.execution.interrupted` is test-pinned on the push predicate's ignored list). Deliverable: one posture paragraph in the agent SOURCE (`.rulesync/subagents/agent-card-reconcile.md`), regenerated via rulesync.

## Out of scope

- Any edit to `.opencode/plugin/question-notify/` (push behavior) — HARD SCOPE BOUND, owner-ruling only (card).
- Any edit to the boards skill's No-op marker doctrine, the six-token reason vocabulary, or any new marker token — fenced by the same bound + the census-test surface (RESEARCH ask 2(b)).
- Any permission-row change (body-only edit; the interrupt grant already exists at source L92-94).
- Hand-editing the generated twin `.opencode/agents/agent-card-reconcile.md` — regenerate, never edit.
- The engine-side marker via `ctx.session.update` (boards skill Honest-limit deferral) — recorded as the owner-ruling ask in RESEARCH, not designed here.
- The loop file `.agents/loops/card-reconcile.md` (byte-frozen; next-tick lookup wrinkle carried as OQ-4, not solved here).

## Commands

Run from the worktree root (`export PATH=$HOME/.local/bin:$PATH` first, per repo tooling law):

- generate: `rulesync generate` — then run it a SECOND time; `git status` must show no new diff (idempotence, agents-sync law).
- check: `rulesync generate --check` — exit 0 ("All files are up to date") after the first generate. Verified passing at baseline tip a17d59505 (2026-12-16).
- test: `bash tests/card-reconcile/surface.sh` — the agent-surface suite; all 7 checks green at baseline (measured 2026-12-16). The edit is body-additive; every pinned arm must stay green.
- guard: `! grep -n 'pipelineNoop' .rulesync/subagents/agent-card-reconcile.md .opencode/agents/agent-card-reconcile.md` — the marker literal must never appear in the agent source or its twin (N3 strays-scan law; refer to "the boards skill's No-op marker subsection" instead).
- quality: `npx aislop ci --changes` — must clear the score floor with no error-severity findings (AGENTS.md comment-quality law).
- Known pre-existing reds — REPORT, do not chase (FRICTION F2): `tests/noop-marker/surface.sh` N3 (7-vs-5 homes, card-runner readers) and `tests/cf140-retire/surface.sh` j9 are red at this tip before the edit; re-run only to confirm the delta is unchanged.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Stop/exit instruction in the reconcile agent source + regenerate | S | 1 | [] | — |

## Wave order

1. C01 (only chunk; research is done — RESEARCH.md carries the leg-2 answer).

## Risks / assumptions

- **Early-application risk (the one that matters):** a model that interrupts mid-tick silently truncates working work — a dead-quiet half-tick with no alert (crash pushes still fire on `failed`, but an interrupt is not a failure). The wording must be unambiguous: interrupt is the LITERAL LAST action, after every board write, spawn, comment, marker leg and the tick report.
- **Fire-and-forget race:** the interrupt kills the execution running the shell command; the response may never arrive and no assistant text follows it. Everything must complete before the call; the instruction must say the response is not awaited.
- **`resume` omitted:** upstream semantics of the query parameter are undocumented (OQ-2); boards law is "never `resume:true`, if in doubt omit" — the wording says omit.
- **Terminal record posture changes:** a self-interrupted reconciler record reads `outcome: "interrupted"` (upstream enum; `recordTerminal` counts it terminal) instead of `"succeeded"`. Safety rests on the reconciler's ABSENCE from the registry (it never claims), so it can never be dead-verdicted; it stays resumable via inbox/wake. Owner-fence confirmed (Q1/OQ-5 resolved YES, owner-delegated 2026-12-16).
- **Honest limit unchanged:** a tick that crashes or wedges before the interrupt still pushes — the design quiets only clean working-tick ends; the wording must not claim otherwise.
- **Crash/question pushes untouched:** the quiet exit rides an ignored event; it must never widen silence to `failed` or question/approval pushes.
- **Assumption:** the deployed build stamps `outcome: "interrupted"` and emits `session.execution.interrupted` on self-interrupt — settled as best-guess-yes on the repo/test evidence (Q3/OQ-1 resolved, owner-delegated 2026-12-16: no live probe leg; smoke on the first manual reconcile tick after landing).

## Open questions

All four settled in the batched round; owner had no independent answers and directed "Lets take your suggestions" (owner-delegated 2026-12-16, in-session). Each entry carries the taken answer and its provenance; nothing here is open.

- **Q1 (RESEARCH OQ-5 — owner fence; the batched round's headline). RESOLVED — YES.** Is self-interrupt-as-quiet-exit inside the no-plugin-change fence? — taken: YES (ignored event + existing grant, zero plugin bytes touched); owner-delegated on the plan's recommended answer, 2026-12-16. The deliverable proceeds as planned.
- **Q2 (RESEARCH OQ-4 — next-tick lookup). RESOLVED — either posture, no loop-file change.** Does the next hourly tick forward to the terminal-but-present interrupted record or spawn a fresh reconciler? — taken: the lookup lives in the loop file (out of scope, byte-frozen) and pins no liveness read; EITHER outcome is push-silent, so no deliberate choice is forced; the forward-vs-fresh preference stays owner-deferred (recorded in DECISIONS); owner-delegated 2026-12-16.
- **Q3 (RESEARCH OQ-1 — live server behavior). RESOLVED — best guess yes, smoke deferred.** Does self-interrupt actually stamp `outcome: "interrupted"` + emit the ignored event on the deployed build? — taken: YES on the repo/test evidence (upstream OpenAPI enum, event vocabulary and the repo pins all agree — RESEARCH ask 1); no live probe leg; smoke on the first manual reconcile tick after landing, owner-delegated 2026-12-16.
- **Q4 (RESEARCH OQ-2 — `resume` parameter). RESOLVED — OMIT.** Confirm omitting `resume` schedules nothing. — taken: OMIT (boards law: never `resume:true`, if in doubt omit; upstream undocumented); owner-delegated 2026-12-16. The C01 wording follows.

## Read order

`STATE.json` → `chunks/C01.md` → this plan → `DECISIONS.md` → `RESEARCH.md` (the leg-2 answer, ask 2(c) is the deliverable's spec) → `EXPLORE.md` → `FRICTION.md`. Skills: `agents-sync` (source-vs-generated law, idempotence), `comment-slop` + `aislop` (wording quality).