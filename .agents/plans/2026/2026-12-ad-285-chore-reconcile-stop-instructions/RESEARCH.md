# RESEARCH.md — ad-285 chore-reconcile-stop-instructions (research round 1, 2026-12-16)

Research round for card AI-Dev #285: can an agent STOP without completing — end a session
without firing the question-notify finish/stop push? Goal: discovered stop/exit instructions
for `.rulesync/subagents/agent-card-reconcile.md`. HARD SCOPE BOUND: research only; anything
requiring a question-notify push-predicate change is an OWNER-RULING ask.

Grounding: EXPLORE.md (read first, anchors verified below), the plugin sources and tests read
directly this round, and the upstream OpenCode V2 API surface (fetched
https://opencode.ai/docs/build/api/ + its openapi.json, 2026-12-16).

## TL;DR

1. The question-notify push predicate fires on exactly two events: `session.execution.succeeded`
   ("finished") and `session.execution.failed` ("stopped"). `session.execution.interrupted` is
   test-pinned never-pushing — and upstream's `Session.Info.outcome` enum includes `"interrupted"`,
   so an interrupt ends an execution terminally WITHOUT either push.
2. A WORKING reconcile tick can end quiet today with ZERO plugin edits: self-interrupt
   (`opencode api post /api/session/<self>/interrupt`, a grant the reconciler already holds)
   as the literal last action of the tick. This is the only instruction-only quiet-exit
   mechanism that exists.
3. The marker route (writer-side `pipelineNoop` on a working tick) is NOT available
   instruction-only: the reader is reason-agnostic, but marking a working run contradicts the
   writer predicate + OQ4 ruling intent, a new reason token trips the byte-stable census tests
   (N3 strays scan, j9 seven-home equality), and any reader change is fenced to an owner ruling.
4. Wake-path kind carry: structural yes (wake is a prompt post, never a metadata patch), but
   moot in practice — marked no-op sessions are never woken; wakes only reach unmarked sessions.

## Ask 1 — OpenCode session termination semantics

### The push predicate (repo-verified)

`.opencode/plugin/question-notify/index.ts` (read in full this round):

- Events that push (L105-108): `session.execution.succeeded` → "finished" push;
  `session.execution.failed` → "stopped" push; `permission.asked`/`permission.replied` →
  approval leg (pending-only, 15 s); plus the `execute.before` question hook (L567-583).
- `handleLifecycle` filters on exactly those two event types (L265) — everything else on the
  stream is dropped before any lookup.
- Topology filter `isTopLevel` = `!info.parentID` (L142-145); a missing record suppresses on
  doubt (L139-141). The reconciler is top-level, so it pushes today — the ticket's premise.
- The one suppression is `noWorkSuppressed` (L154-161), consulted on the FINISHED branch only
  (L277-280): `metadata.openchamber.kind === "scheduled"` ∧ `metadata.pipelineNoop` = object
  with non-empty string `reason`. Any other shape ⇒ push (fail-loud).
- The header (L38-39, L49-50) and the test pin
  `tests/opencode/question-notify.test.ts` L490-510 (verified this round) both state the
  ignored set: `session.execution.interrupted`, `session.retry.scheduled`, `session.idle`,
  `session.error`, `session.status`, `unknown.future.event` — "must not push". A crash push is
  never suppressed.

### Upstream termination surface (fetched 2026-12-16, opencode.ai/docs)

From the API reference (https://opencode.ai/docs/build/api/) and its openapi.json:

- Durable session events include the full terminal pair plus `session.execution.interrupted`,
  `session.archived`, `session.unarchived`, `session.deleted`, `session.renamed`,
  `session.inbox.*` — the vocabulary the repo's pins assume exists.
- **`Session.Info.outcome` is `enum ["succeeded", "failed", "interrupted"]`** — the record
  itself names the ending for all three terminal paths. This is the upstream answer to
  EXPLORE §4's open question ("what outcome does an interrupt leave"): `interrupted`.
- `POST /api/session/{sessionID}/interrupt` — "Interrupt session execution";
  `SessionInterruptResponse.interrupted` = "Whether an active execution owned by this OpenCode
  process was interrupted" — i.e. it acts on an ACTIVE execution and answers false when none
  runs. The plugin-side twin is `ctx.session.interrupt({ sessionID, resume })`
  (plugin-server docs). The `resume` parameter's semantics are NOT documented on either page;
  the repo's law is "record without scheduling — the R3 door; never `resume:true`, if in doubt
  omit" (boards SKILL.md breach step 3, verified at source L268).
- `Session.Info.time` carries `created/updated/busy/idle/viewed/archived`; `SessionStatus` is
  `idle | retry | busy` — matching R3's "no documented status enum to depend on".

### What each termination route leaves, and whether it pushes

| Route to end a session | Event | Record evidence | Pushes? |
|---|---|---|---|
| Normal turn completion | `session.execution.succeeded` | `outcome: "succeeded"` | **finished push** (top-level; suppressible only via the marker conjunction) |
| Terminal execution failure / crash | `session.execution.failed` | `outcome: "failed"` | **crash push** (never suppressible) |
| Interrupt (API, TUI, user stop) | `session.execution.interrupted` | `outcome: "interrupted"` | **never** (ignored list, test-pinned) |
| Archive (`patch archived:true` / OpenChamber archive) | `session.archived` | `time.archived` stamp | no push from archive itself; archive is exit-side, post-turn |
| Delete | `session.deleted` | record gone (404) | no |
| Rename | `session.renamed` | title | no |
| idle / status / retry-scheduled | those events | activity shape only | no; never terminal (R3; `recordTerminal` comment) |

Repo-side terminal reading agrees: `registry-store.ts` `recordTerminal` (read this round) —
POSITIVE evidence only, `record.outcome != null` OR `time.archived != null`, plus a
may-never-corroborate status tolerance. An `outcome: "interrupted"` record IS terminal there.

**Consequence that matters for ask 2:** an interrupt is the one route that is simultaneously
(a) terminally recorded and (b) invisible to the push predicate. No marker, no kind, no reader
change needed — the event is ignored before any lookup.

## Ask 2 — the writer-predicate gap

The gap is real and structural (EXPLORE gotcha 2, verified): the no-op marker's writer
predicate is conjunctive — ZERO successful `pipeline_claim` registrations AND zero board
writes (boards SKILL.md No-op marker subsection) — and a working reconcile tick writes the
board by design (dev-boards moves/comments are its day job, agent source L38-43, L153). So no
existing marked exit covers "finished a working tick".

### (a) Can a working tick end quiet TODAY via an existing mechanism? — YES: self-interrupt

- **Grant**: `.rulesync/subagents/agent-card-reconcile.md` L92-94 allows
  `opencode api post /api/session*/interrupt*` (the C10 breach trio row). The shipped matcher
  is flat and `*` spans `/` (the source's own edit-grant comment, L119-129, states this law),
  so `POST /api/session/<self>/interrupt` matches. No permission change is needed — the grant
  is command-shape based, and nothing in it scopes the interrupt to breach usage.
- **Mechanism**: the reconciler, as the literal last action of its turn, interrupts its own
  active execution. The turn ends via `session.execution.interrupted` (ignored, test-pinned)
  instead of `session.execution.succeeded` — no push, no marker, no plugin edit.
- **Record posture**: `outcome: "interrupted"` = terminal (per ask 1). The reconciler holds no
  registry row (never claims — agent source L57-59, L174), and `pipeline_reconcile_state`'s
  gone/dead verdicts need "a terminal session field ∧ a terminal REGISTRY ROW ∧ no fresher
  generation" (registry.ts L379 verb description, read this round) — with no row, a
  self-interrupted reconciler can never be dead-verdicted or dead-run-alerted. It stays
  resumable: a wake or hourly forward posts an inbox item, and "an inbox item on an idle
  session STARTS it" (boards Run-state → delivery table).
- **Honest caveats (name these in the plan)**:
  1. **Fire-and-forget race**: the interrupt call kills the execution that is running the shell
     command issuing it; the tool's response may never be delivered and no final assistant text
     exists after it. Everything the tick must leave behind (board writes, card comments, tick
     report, STATE/HANDOFF files) must complete BEFORE the interrupt call; the instruction must
     bound it as "the last action, after all writes, never mid-work".
  2. **Early-application risk**: a model that interrupts mid-tick silently truncates working
     work — the failure mode is a dead-quiet half-tick with no alert (crash pushes still fire
     on `failed`, but an interrupt is not a failure). The instruction must be unambiguous
     about ordering.
  3. **`resume` parameter**: omit it (boards law: "never resume:true, if in doubt omit");
     upstream semantics of `resume` are undocumented in the fetched pages.
  4. **Next-tick lookup wrinkle** (open question OQ-4): the loop body's live-reconciler lookup
     filters on agent + `metadata.pipelineDispatcher` and says "live" without pinning a
     liveness read; after a self-interrupt the old record is terminal-but-present. Whether the
     next tick forwards to it or mints a fresh reconciler is unpinned — either way no push
     fires (the interrupted session never pushes; a forwarder's `delegated` exit is already a
     marked silent exit), but the plan should choose deliberately.
  5. **The honest limit stands**: a tick that crashes or wedges before reaching the interrupt
     still pushes (crash never suppresses) — this design quiets only clean working-tick ends.

Other existing mechanisms, evaluated and rejected:

- **Archive-with-marker**: archive alone is not a suppressor — question-notify never reads
  `archived` (it fires on the succeeded event regardless; archive is post-turn, EXPLORE §4).
  Marker+archive only works inside the writer predicate, which a working tick fails.
- **Title/rename**: the predicate reads no title; `rename` is record-only per registry.ts's
  own description. No suppression.
- **Ending via `question` pause**: a parked question keeps the session busy forever and the
  breach procedure eventually cancels it — not an end, and question pushes fire on ask. No.

### (b) What the engine-side marker would take — OWNER-RULING ask, not a recommendation

The boards skill's Honest-limit paragraph (source `.rulesync/skills/boards/SKILL.md`
L364-378, verified) names `ctx.session.update` (metadata + archived in one typed call) as the
proven mechanism and defers it as "a separate, small, DECISIONS-ruled addition". Under this
card's scope bound that deferral IS the ruling boundary: any plugin-side writer for a working
tick's quiet exit requires touching push behavior → owner ruling. Further, marking a WORKING
run collides with settled doctrine even reader-side-neutral: the OQ4 ruling's stated intent is
"scheduled runs that did work" keep alerting (question-notify header L47-48), a seventh reason
token trips the byte-stable vocabulary pin (cf140-retire j9's token loop) and the N2
subsection token checks, and N3's strays scan plus j9's exact-seven-home equality mean the
literal `pipelineNoop` may not appear in ANY other file under `.rulesync`/`.opencode` —
including the agent source this ticket wants to edit. Record as the owner-ruling ask; do not
design it.

### (c) Instruction-only deliverable — the realistic answer

One paragraph of posture text in `.rulesync/subagents/agent-card-reconcile.md` (regenerated via
rulesync; body-only edit, no permission-row change — the interrupt grant already exists):
after a working tick's board writes, spawns, comments and tick report are all complete, end the
tick with `opencode api post /api/session/<own-session-id>/interrupt` (bare path, no quoting —
the source's own grant-miss law L157), omit `resume`, treat it as fire-and-forget, and never
interrupt before the work is done. Constraints on the wording itself:

- **Never write the literal `pipelineNoop`** in the agent source — N3's strays scan
  (`grep -rl pipelineNoop .rulesync .opencode skills`) and j9's home-equality would both go
  red. Refer to "the no-op marker" / "the boards skill's No-op marker subsection" instead.
- No new reason token, no boards-skill edit, no census-test surface touched.
- The text must state the ordering law (interrupt last), the fire-and-forget posture, and that
  crash paths still alert (no widening of silence).

## Ask 3 — wake-path kind carry

- The wake is a PROMPT post: `firewall.ts` `wakeOnRelease` (read this round, L73-118) calls
  `env.sessionPrompt({ sessionID, ... })` — no metadata patch anywhere on the wake path.
  `metadata.openchamber.kind` is written by OpenChamber at scheduled launch and only ever
  changes by explicit PATCH; nothing in the wake, resume, or tick paths patches it. So a
  resumed session structurally still carries `kind: "scheduled"`.
- Evidence status: the launch-side write is OpenChamber's (outside the repo; EXPLORE §4 cites
  cf-106 C02 + a user-confirmed live record). The persistence argument is structural (record
  persistence + no metadata writer on the wake path), not a repo test pin — **flagged
  unverified for wake-delivered turns specifically** (OQ-6).
- Practical note that shrinks the question: the suppression conjunction only matters for
  MARKED sessions, and marked no-op exits are archived and NEVER woken (Run-state → delivery
  table: "no-op ended … NEVER wake"). Wakes only ever reach unmarked working sessions, whose
  kind leg is irrelevant to any suppression. Ask 3 is therefore close to moot for this ticket.

## Ask 4 — precedent census (what each pattern suppresses)

| Pattern | Home | Suppresses | Does NOT suppress |
|---|---|---|---|
| No-op marker + archive exit (six reasons: `no-cards`, `no-claimable-cards`, `gate-skip`, `gate-live`, `board-check-unavailable`, `delegated`) | boards SKILL.md No-op marker subsection (writer) + question-notify `noWorkSuppressed` (reader) | the finished push of a SCHEDULED-kind marked session | crash pushes (FINISHED-branch-only consultation, L274 vs L293-303), question/approval pushes, manual launches even when marked, scheduled runs that did work |
| `delegated` proxy-forward exit | same recipe; loop file body + agent source L161 | that forwarder tick's own finished push (it did no work — writer predicate holds by construction) | nothing else; the live reconciler it forwards TO still ends with its own finish push today |
| Interrupt (existing usage: breach mid-turn door `interrupt?resume=false`) | boards SKILL.md breach step 3; grant row agent source L92-94 | nothing by itself — it is a settle-the-form tool | — (its never-push event property is the raw material ask 2 reuses) |
| `haNotify` gating | card-runner `alerts.ts` L43-49 (`haNotifyGate`) | the card-runner DEAD-RUN HA push only (owner answer 13) | question-notify pushes — that plugin has no haNotify gate; separate channel |
| Compaction pointer / once-mark / wake tracking | card-runner `compaction.ts`, `block-hook.ts`, `firewall.ts` | nothing push-related (verified: nothing in card-runner suppresses or alters question-notify pushes — EXPLORE §2, re-confirmed) | — |

Test pins that bound any change: `tests/noop-marker/surface.sh` N1/N2/N3 (reader needles,
subsection tokens, exactly-one-home + strays scan over `.rulesync .opencode skills`),
`tests/cf140-retire/surface.sh` j9 (six byte-stable reason tokens + exact seven-home equality;
known pre-existing red at 7-vs-5 per FRICTION F2 — report, don't chase),
`tests/opencode/question-notify.test.ts` ignored-list (L490-510) and suppression matrix
(L572-725: marker-alone ⇒ push, manual kind ⇒ push, malformed marker ⇒ push).

## Contradictions and how to weigh them

1. **Five-token vs six-token vocabulary**: question-notify's header comment (L44-46) lists FIVE
   reason values; the boards skill and the j9 pin carry SIX (`delegated` joined at cf-126
   OQ10). Harmless — the reader is reason-agnostic (any non-empty string) — but the header is
   stale prose. Weigh: boards skill + tests are authoritative; do not "fix" the plugin comment
   under this ticket (it is plugin-file prose; out of scope).
2. **"Interrupt never pushes" vs "interrupt is terminal"**: not a conflict but a pair of facts
   that together create the quiet-exit window — `recordTerminal` counts `outcome: "interrupted"`
   as terminal evidence while the push predicate ignores the event. Any plan text that says
   "interrupt leaves no terminal trace" would be WRONG (upstream enum + recordTerminal both say
   otherwise); the safety rests on the reconciler's absence from the registry, not on
   non-terminalsim.
3. **EXPLORE §4 open question resolved**: "whether an interrupt ends a session in a terminal
   state without a completed turn — and what outcome it leaves" — upstream answers it:
   terminal (`outcome: "interrupted"`), no completed turn. Residual uncertainty is server-side
   emission behavior on SELF-interrupt (OQ-1), not the record shape.

## IMPLICATIONS — the card's leg-2 question, answered directly

**What stop/exit instructions can honestly be written into `agent-card-reconcile.md` today,
with zero plugin edit:** exactly one — the self-interrupt quiet exit of ask 2(a)/(c): after a
working tick's writes and report are complete, the reconciler ends its turn by interrupting its
own execution (`opencode api post /api/session/<own-id>/interrupt`, bare path, `resume`
omitted, fire-and-forget, never before the work is done). It suppresses the finished push
because the terminal event is on the predicate's ignored list — test-pinned, grant already
held, no reader/writer/census surface touched. Crash pushes, question pushes and the dead-run
HA channel are untouched; a tick that dies before reaching the interrupt still alerts (the
Honest limit is unchanged).

**If the owner wants more than that** (e.g. guaranteed quiet regardless of model compliance,
or a marker on working ticks): that is an engine-side marker via `ctx.session.update` and/or a
reader/predicate change — fenced by the card's HARD SCOPE BOUND to an owner ruling, and it
would additionally need the writer-predicate doctrine revised (seventh reason token) with the
census-test consequences named. The minimal owner ruling, if pursued: "a working reconcile
tick's clean end may carry a no-op-style marker written by the plugin at tick end" — nothing
smaller exists that changes behavior beyond what instruction-only self-interrupt achieves.

**My read on the fence**: self-interrupt is INSIDE the fence (ignored event + existing grant,
zero plugin bytes touched), but it does change the reconciler's terminal record posture
(`outcome: "interrupted"` instead of `"succeeded"`) and leaves the next-tick lookup wrinkle
(OQ-4) — the plan should surface both to the owner rather than bury them.

## Open questions (recorded, not askable from this session)

- OQ-1: Server-side confirmation that self-interrupt of the active execution stamps
  `outcome: "interrupted"` and emits `session.execution.interrupted` on the deployed build
  (OpenAPI enum + event existence + repo pins all agree; a live smoke on the next manual tick
  would close it).
- OQ-2: `resume` query-parameter semantics on `/interrupt` are undocumented upstream; the
  instruction must say OMIT (boards law), and a live check should confirm omission schedules
  nothing.
- OQ-3: Whether a later wake/prompt re-stamps or clears `outcome` (resume-after-interrupt
  record posture) — undocumented; presumed re-stamped by the next terminal execution, unverified.
- OQ-4: Next hourly tick's live-reconciler lookup behavior against a terminal-but-present
  interrupted record (forward vs fresh spawn) — the loop body does not pin a liveness read
  there; either outcome is push-silent, but the plan should choose and say.
- OQ-5: Owner confirmation that self-interrupt-as-quiet-exit is inside the no-plugin-change
  fence (my read: yes) — recommend the plan present it as a discovered instruction, flagged for
  owner nod, given it alters the session's terminal posture.
- OQ-6: Wake-path `openchamber.kind` carry is structural (no metadata writer on the wake path)
  but unverified live for wake-delivered turns; moot for suppression (marked sessions are never
  woken).