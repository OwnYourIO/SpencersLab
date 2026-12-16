# EXPLORE.md — ad-285 chore-reconcile-stop-instructions (scout grounding, 2026-12-16)

Read-only scout for ticket folder `.agents/plans/2026/2026-12-ad-285-chore-reconcile-stop-instructions/`.
Card AI-Dev #285 (hcZqdejpHoZsbKkzu): the reconcile session (`agent-card-reconcile`) pushes a
completion notification on EVERY finish; owner wants a quiet-exit path. This file grounds
locations + facts only — no design. All anchors are line numbers at this worktree's tip
(branch `ad-285-chore-reconcile-stop-instructions`).

## 1. question-notify push predicate

File: `.opencode/plugin/question-notify/index.ts` (657 lines, hand-managed — rulesync hooks
feature is OFF, header L7-8).

- **Events that fire a push** (constants L105-108):
  - `FINISHED_EVENT = "session.execution.succeeded"` (L105) → "finished" push.
  - `CRASH_EVENT = "session.execution.failed"` (L106) → "stopped" push.
  - `permission.asked` (L107) / `permission.replied` (L108) → approval leg (pending-only, 15 s).
  - Question leg: `execute.before` tool hook on `tool === "question"` (L567-583, handler L408-433).
- **Topology filter**: `isTopLevel(info)` = `!info.parentID` (L142-145); a missing record
  suppresses on doubt (L139-141 comment). Lifecycle handling: `handleLifecycle` L263-310.
- **FINISHED branch** (L274-292): `noWorkSuppressed(info)` check FIRST (L277-280) → then
  messages fetch → consume-once claim (L287-291) → push (L292).
- **The one suppression** — `noWorkSuppressed(info)` (L154-161), conjunction, both legs off the
  session record the lookup already fetched:
  1. `metadata.openchamber.kind === "scheduled"` (L158) — dual read bare-or-`data`-wrapped (L156).
  2. `metadata.pipelineNoop` is an object with non-empty string `reason` (L159-160); `at` is never
     a gate (OQ2). Any other shape ⇒ false ⇒ push (fail-loud).
- **What the marker never suppresses** (header L40-52, OQ4 ruling 2026-10-29): crash pushes
  (`handleLifecycle` consults `noWorkSuppressed` on the FINISHED event only — L274 vs L293-303),
  question/approval pushes, manual launches even when marked (kind conjunction), scheduled runs
  that did work. "A crash push is never suppressed" (L49-50).
- **Ignored event types** (header L38-39): "legacy `session.idle`/`session.error` and interrupts
  stay ignored on purpose". Pinned by test: `tests/opencode/question-notify.test.ts` L490-509 —
  the ignored list includes **`session.execution.interrupted`**, `session.retry.scheduled`,
  `session.idle`, `session.error`, `session.status`, `unknown.future.event` — "must not push".
- **Suppression matrix test**: same file L572-725 (marker-alone ⇒ push L608; manual kind ⇒ push
  L609; malformed marker ⇒ push L616; five reason values ⇒ suppress L629; child session ⇒
  topology filter first L714).
- **Fan-out dedup**: `claimOnce` over `ctx.storage` (L171-183), 10-min TTL (L103) — mutes copies
  of one event across server instances, never the original.

## 2. card-runner marker/suppression machinery

Dir: `.opencode/plugin/card-runner/` (hand-managed, 20 files).

- **No-op marker contract's writer authority is the boards skill, not the plugin** — card-runner
  only READS the marker keys. `pipelineNoop` occurrences in plugin code: `reconcile.ts` L257
  (`SLIM_METADATA_KEYS`), `registry.ts` L379 (slim-record prose).
- **RUN REGISTRY / terminal reading** (session-record lifecycle evidence):
  - `registry-store.ts` L166-189 `recordTerminal`: POSITIVE terminal evidence only — a terminal
    `outcome` stamp (`record.outcome != null`, L187) OR the record's own **archived stamp**
    (`record.time.archived != null`, L188); plus a host-shape status tolerance (`status ===
    "idle" | "finished"`, L189) that "may never corroborate" (comment L166-186). A merely present
    `time.idle` is activity shape, never ending evidence (retired leg, comment L169-175).
  - `reconcile.ts` L112-124 `recordTerminalFields`/`recordArchived` (`record.time.archived !=
    null`); L474-480: only an ARCHIVED record skips the Form read.
  - `registry.ts` L379: slim session-record field set the reconcile read returns —
    `{id, title, agent, parentID, subagentCount, directory, metadata:{card, cardNumber, slug,
    variant, provider, pipelineDispatcher, pipelineNoop}, time:{created, updated, busy, idle},
    outcome, hasForm, pendingForm}`.
  - `core.ts` L216-239 `sweepOnceMarks`: session states are `"live" | "terminal" | "archived"`.
- **Wake leg** (`firewall.ts`): `WAKE_AGENTS = ["agent-card-reconcile"]` (L36-41) — the roster is
  the reconciler alone since the C15 collapse; a created session with `metadata.pipelineDispatcher
  === true` is tracked as the wake address (L345). Every non-empty `pipeline_release` wakes it.
- **Once-mark** (`block-hook.ts` L23-80): filesystem mark per sessionID; the mark is the ONLY
  suppression state for board-block injection (no in-memory fallback). Not a push suppressor.
- **Compaction pointer** (`compaction.ts`): `HANDOFF_ENTRY_KEY = "pipeline-handoff"` (L27);
  `HANDOFF_FULL_AGENTS` roster (L34-40) includes `agent-card-reconcile`; `compaction.failed`
  listener is record-only (L17-20). Not push-related.
- **Nothing in card-runner suppresses or alters question-notify pushes.** The only push
  suppressor in the repo is the reader conjunction in question-notify §1.

## 3. agent-card-reconcile source + generated twin

- **Source**: `.rulesync/subagents/agent-card-reconcile.md` (184 lines).
  - Frontmatter permissions L1-133: `*` deny baseline; `read *` allow; `skill`, `question`,
    `execute`, `dev-boards*`, `readonly-forgejo*` allows; engine verbs `pipeline_reconcile_state`
    + `pipeline_status` ONLY (L60-65, no claim/release rows); session-API shell rows L71-94 —
    `opencode api get /api/session*`, `patch /api/session/*`, `post /api/session*`,
    `post /api/session/*`, plus the C10 breach trio `delete /api/session*/form*`,
    `post /api/session*/form*`, **`post /api/session*/interrupt*`** (L92-94); `date *`/`ls`/`pwd`;
    `edit` denied except `charts/wekan/rules/**` (L116-118) and `.agents/plans/**/HANDOFF*.md`
    (L127-129); `subagent` denied (L130-132).
  - **The body (L134-184) carries NO "how to end" / stop / exit section.** Exit mechanics are
    cited, never restated: L148 ("the /boards skill's Reconcile section — that section is the
    single authority; this file names your posture, it never restates the section's mechanics"),
    L161 (the `delegated` marker + archived exit for the proxy path — "follow it verbatim"),
    L182 (compaction/fresh-start). No instruction anywhere in the file tells the session how to
    end quietly after a WORKING tick — that gap is the ticket's shape.
- **Generated twin**: `.opencode/agents/agent-card-reconcile.md` (147 lines; `.agents/agents/`
  symlinks to `.opencode/agents/`). Body verified identical to source L134-184; rulesync strips
  frontmatter comments (permission rows carried, cf-254 C03 note: comment-only source edits
  produce no mirror delta).
- **Tick body**: `.agents/loops/card-reconcile.md` — frontmatter `schedule: 0 * * * *`,
  `enabled: true`, `agent: agent-card-reconcile`, model `gpu-ai/qwen3.8-flash-next-radiance-long-context`.
  Body: live-reconciler lookup → forward + `delegated` marker + archived exit; else mark
  `metadata.pipelineDispatcher = true` and run one Reconcile iteration. The working tick ends as a
  normal completion — the push fires there.

## 4. OpenCode session-lifecycle surface (repo evidence only)

- **Terminal evidence on a session record** = `outcome` stamp OR `time.archived` stamp
  (`registry-store.ts` L186-189; `reconcile.ts` L113-123; boards skill verdict rule —
  `.opencode/skills/boards/SKILL.md` L263: "POSITIVE terminal evidence only: a terminal `outcome`
  stamp or `time.archived`. A present `time.idle` is activity shape"). Production records carry no
  documented status enum (R3: `session.idle`/`session.status` never depended on).
- **Native archive**: `opencode api patch /api/session/<id> -d '{"archived": true}'` — boards
  skill Archive-exit paragraph (source `.rulesync/skills/boards/SKILL.md` L349-362; mirror
  `.opencode/skills/boards/SKILL.md` L384-397): "OpenCode's native archive, the very route
  OpenChamber's own archive sends (live-verified)". Archive is exit-side, post-turn; it is NOT a
  push suppressor (question-notify never reads `archived`).
- **Engine-side record write**: boards skill "Honest limit" paragraph (source L364-378; mirror
  L399-413): v2.1.4 plugin context carries **`ctx.session.update`**, a typed session write whose
  input accepts `metadata` AND `archived` in one call — "the mechanism is proven, not assumed";
  "The engine-side marker is therefore shippable as a separate, small, DECISIONS-ruled addition —
  it is not this wording's file, so until it lands the limit stands." This paragraph is the
  closest in-repo precedent for a plugin-side quiet-exit mechanism, and it explicitly defers the
  decision.
- **Interrupt**: the event type `session.execution.interrupted` exists (test ignored-list
  L495) and never pushes (test + plugin header L38-39). The reconciler holds the interrupt grant
  (source L92-94); boards skill uses `interrupt?resume=false` as the optional mid-turn door
  (`.opencode/skills/boards/SKILL.md` L303, breach step 3: "record without scheduling — the R3
  door; never `resume:true`"). **Whether an interrupt ends a session in a terminal state without
  a completed turn — and what `outcome` it leaves — is NOT answered anywhere in the repo: Needs
  research (upstream OpenCode lifecycle), routed via RESULT open_questions.**
- **Launch-kind discriminator**: `metadata.openchamber.kind === "scheduled"` rides OpenChamber
  scheduled launches (evidence: cf-106 C02 chunk `[CF52-1]` + user-confirmed live record
  2026-10-29, `.agents/plans/2026/2026-10-chore-board-tick-cleanup/chunks/C02.md` L11). The
  reconciler is launched by an OpenChamber scheduled task (loop file frontmatter), so its record
  should carry kind `scheduled`; a release WAKE posts a prompt into the existing session — the
  kind rides the record from launch and persists (not separately verified for wake-delivered
  turns).

## 5. Existing docs/notes on quiet exits

- **AGENTS.md** (both copies): "Every no-work end is a marked, archived exit: the two claim-free
  exits, the three tick stops (a gate SKIP verdict, a LIVE verdict with a filtered-in card, or an
  unavailable board check) and the scheduled tick's proxy-forward end (`delegated`) all run the
  same marker + archive recipe, so a no-work tick leaves no alert and no idle row; manual no-ops
  and any crash still push."
- **Boards skill No-op marker subsection** — writer authority, source
  `.rulesync/skills/boards/SKILL.md` L299-378 (`### No-op marker (alert suppression)` L299),
  mirror `.opencode/skills/boards/SKILL.md` L334-413:
  - Marker shape: top-level `metadata.pipelineNoop = { at: <epoch-ms>, reason: … }`, never nested
    under `openchamber.*` (app-owned zod namespace).
  - **Six-token reason vocabulary**: `no-cards`, `no-claimable-cards`, `gate-skip`, `gate-live`,
    `board-check-unavailable`, `delegated` (L338-341). Reader stays reason-agnostic (question-notify
    L44-46: any non-empty string).
  - **Writer predicate (conjunctive)**: ZERO successful `pipeline_claim` registrations AND zero
    board writes (L352-355). A working reconciler tick writes the board by design → predicate
    fails → no marker → push. This is the structural reason the owner hears a push every working
    tick.
  - Recipe: read-merge-write of FULL metadata (PATCH replaces whole), self-rename to
    `no-op <timestamp>`, epoch via `$(date +%s%3N)`; any leg failing ⇒ end cleanly, alert stands.
- **Home census pins** (a change touching the marker's token surface trips these):
  `tests/noop-marker/surface.sh` (N3: exactly 1 `pipelineNoop` in skill src + mirror, ≥1 in the
  plugin reader, zero strays in `.rulesync .opencode skills` — L253-308);
  `tests/cf140-retire/surface.sh` L375-388 (j9: exactly seven live homes — boards pair +
  question-notify + two card-runner readers + two cf-106-era script consumers);
  `tests/cf194/c09-boards-prose.sh` L116-153 + `c10-liveness.sh` L56;
  `tests/cf106-noop/surface.sh` L162-164. Note (cf-254 C04 ledger): the census is a KNOWN
  pre-existing red at 7-vs-5 homes since card-runner joined — report, don't chase.
- **Audit tooling**: `scripts/session-noop-audit.sh` (cf-106 C03a) — read-only per-session verdict
  table; vocabulary `marked-archived | marked-unarchived | unmarked-archived | gate-stop |
  abnormal-end | mcp-surface-absent | did-work` (L36-38). Human/interactive only (OQ-11).
  `scripts/board-preload-probe.sh` LF4 leg (L277, L381-402) live-fires the marker writer.
- **`.agents/notes/`**: no quiet-exit/reconcile-notification note (19 files, all infra/ops).
- **Origin ticket folder**: `.agents/plans/2026/2026-10-chore-board-tick-cleanup/` (C02/C03
  chunks + DECISIONS carry the OQ2/OQ4/OQ5 rulings and the marker design history).

## 6. rulesync generation surface

- Config: `rulesync.jsonc` — targets `["opencode"]`; features `rules, subagents, commands,
  skills`; mcp/permissions/hooks deliberately OFF (hand-managed `.opencode/opencode.jsonc`).
- Path: `.rulesync/subagents/agent-card-reconcile.md` → `rulesync generate` →
  `.opencode/agents/agent-card-reconcile.md` (tracked; `.agents/agents/` is the symlink).
- Verification (AGENTS.md Hard rules + agents-sync skill): `rulesync generate --check` verifies
  committed output is current; agents-sync SKILL.md L62 (commit sources + generated together),
  L64 (run generator twice — second run must be a no-op, idempotence), L76 (diff after generate —
  an unexpected rewrite means an unknown source). Permission ordering law: last-match-wins
  (agents-sync L66; role matrix in `references/permissions.md` — reconciler row at L30).

## Feature-folder check

**No** — no folder for slug `ad-stop-without-completing-research` exists anywhere under
`.agents/plans/` (find over all `2026/*` dirs; the only ad-285 folder is this ticket's own
`2026-12-ad-285-chore-reconcile-stop-instructions/`, which held nothing before this write).
No folder matching `*quiet*` / `*stop-without*` / `*reconcile-stop*` either.

## Gotchas for the research/planning legs

1. **Scope fence**: the card forbids modifying question-notify's push behavior without an owner
   ruling. The reader conjunction (`noWorkSuppressed`) is plugin code; the writer predicate, the
   six-token vocabulary and the archive recipe are boards-skill DOCTRINE (prose). A quiet exit
   that stays inside the fence must work through doctrine (writer side) or upstream lifecycle
   facts — not by editing the reader.
2. **The structural gap**: every existing marked exit satisfies the writer predicate (zero
   claims ∧ zero board writes) because it did NO work. A working reconciler tick does board work
   by design, so today no marked exit exists for "finished the tick normally". Any new reason
   token re-opens the writer-predicate doctrine and trips the home-census tests (§5).
3. **Crash never suppresses** — any quiet-exit design must not accidentally widen to crash
   pushes (plugin header L49-50, owner's answer 13 per boards skill L374-376).
4. **`session.execution.interrupted` never pushes** (test-pinned) and the reconciler holds the
   interrupt grant — but interrupt semantics (terminal? outcome? does the loop task relaunch?) are
   upstream facts this repo does not document: Needs research.
5. **`ctx.session.update`** (boards skill Honest-limit paragraph) is the proven engine-side
   mechanism, explicitly deferred as "a separate, small, DECISIONS-ruled addition" — the natural
   research anchor for leg (1).