# EXPLORE.md — AD-275 reconcile budget: Awaiting Answers parked runs excluded from N

Scout grounding only — no design. Every location below was read on this branch
(`ad-reconcile-budget-awaiting-exclusion`, 2026-12-15).

## 1. Doctrine text — the sentence to amend and its mirrors

### The running-set / spawn-budget paragraph (THE target)

- **SOURCE (edit surface):** `.rulesync/skills/boards/SKILL.md:208` — paragraph
  "**Running set and spawn budget.**" The counting sentence, verbatim:
  > A question-paused or otherwise blocked run still counts in `N`: matrix row 1
  > precedes every dead verdict, so a paused run is never displaced by a fresh
  > spawn while its card holds the slot.
  Surrounding pinned facts in the same paragraph: `N = |running set|`,
  `budget = max(0, cap − N)`, at-most-`budget` spawns per tick, surplus cards
  stay put, never spawn over an **Executing** card, tick report shape
  `running=<N>/<cap> cap_source=<control|default> pipeline_filter=<control|all-active>`.
- **GENERATED mirror (never hand-edit):** `.opencode/skills/boards/SKILL.md:243`
  — byte-identical paragraph. Regenerate via `rulesync generate`; commit source
  and generated together (AGENTS.md hard rule).

### Matrix row 1 — precedence stays, counting does not

- Source `.rulesync/skills/boards/SKILL.md:230` (matrix intro: "the order is law
  (B1): row 1's question branch PRECEDES every dead-run verdict…") and `:232`
  (row 1 text). Generated mirror: `.opencode/skills/boards/SKILL.md:265` / `:267`.
  The card ruling amends **budget counting only** — row 1's dead-verdict
  precedence must stay byte-touched (see tests §4).

### Other places that touch paused-run posture (adjacent, do NOT silently change)

- Source `SKILL.md:216` (gen `:251`) — liveness floor: "A blocked
  (question-paused) session stays busy and active forever and never self-times-out,
  so liveness never reads pause as death." Liveness fact, not budget counting.
- Source `SKILL.md:266` (gen `:301`) — Awaiting Answers clock paragraph: "The B1
  order as procedure: … a run with a pending question never spawns a replacement,
  whatever tree-age says." This is the never-spawn-replacement law — distinct
  from counting a parked run against N; the card ruling speaks to counting.
- `.rulesync/skills/pipeline-role-coord/SKILL.md:20` — cites the boards skill's
  layer law (`Max sessions` vs board-wide coord-RUN cap) as citation-never-restate;
  it does NOT restate paused-counts-in-N. Nothing to amend here.
- `.rulesync/skills/pipeline-gates/SKILL.md` — nothing (its only cap is the
  per-chunk retry cap).
- `.agents/loops/card-reconcile.md` — no budget/counting text at all; delegates
  wholesale to the boards skill's Reconcile section. **Byte-frozen**: any body
  edit rotates the task's approved loopFingerprint (owner re-approval leg). No
  edit needed for this ticket.
- `.rulesync/commands/pipeline-boards-hourly.md:26` / `.opencode/commands/pipeline-boards-hourly.md:24`
  — "A card counts against THIS run" is the Repo-eligibility test, a different
  concept; not in scope.
- Historical ticket records that restate the old law (do NOT edit — dated history):
  `.agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning/chunks/C06.md:19`
  ("a question-paused/blocked run still counts against the cap"),
  `.../RECONCILE-SCOPE.md:19` (S5 row).

## 2. card-runner plugin — where N's running-set is derived

Plugin dir: `.opencode/plugin/card-runner/` (hand-written, NOT rulesync-generated;
TypeScript on the plugin-lanes-ts contract — erasable syntax only, `.ts` import
extensions, `type` keyword law, `node:` prefixes).

- **scope:running derivation:** `.opencode/plugin/card-runner/reconcile.ts:616-635`
  (`readReconcileState`). Default scope resolution at `:622`; the running filter
  at `:633`: `if (scope === "running") return !rowTerminal(row);` — non-terminal
  registry rows only. **Card-list membership (Awaiting Answers) is never
  consulted here.**
- **`rowTerminal`:** `reconcile.ts:96-103` — registry-row terminality only
  (`status` ended/dead, terminal stamps `endedAt/abandonedAt/releasedAt/handoffAt`,
  terminal `lastEvent`). No board state.
- **runningCount count key:** `reconcile.ts:376-387` (`overflowCounts`) —
  `:382` `runningCount: allRows.filter((row) => !rowTerminal(row)).length`;
  `:383` `awaitingCount` derives from parked-Form presence, not list membership.
  Same predicate as `:633` — any semantics change must move both or fork them.
- **The plugin does NOT read the board on the read path:** `reconcile.ts:651-657`
  comment — "The board id is never resolved here — a read that opens the board
  transport would make network calls the doctrine assigns to the board legs."
  `boardId` comes only from `env.boardId` (set at `mount.ts:68` from the mounted
  board client's own resolution) or `cfg.board.boardId` (default `null`,
  `core.ts:72` `BOARD_DEFAULTS`); `cardLink` at `reconcile.ts:577` answers null
  when neither resolves (announced via logNote at `:657`). Today the doctrine
  puts membership on the doctrine side (boards SKILL.md verdict rule: "The site
  never reads the board, so the membership leg is doctrine").
- **Only plugin-owned evidence a card is parked:** the append-only
  `.pipeline/awaiting-answers.jsonl` row — writer `recordAwaitingAnswer`
  (`alerts.ts:209-222`, `AWAITING_FILE` at `alerts.ts:31`), reached through the
  `record-awaiting` write leg (`reconcile.ts:703-717`, dispatch `:870`). Grep
  confirms append-only: no removal/clear path anywhere in the plugin
  (`clear-question` removes the C08 question record, not the jsonl row), so the
  jsonl is NOT a reliable live-membership signal (rows outlive resumes) — and
  `.pipeline/**` is plugin-owned and agents never read it (Transport law).
- **Schema description that documents the current semantics** (must move with
  any change): `registry.ts:364` — scope enum description "running (the default)
  = the set the Reconcile walk acts on: non-terminal rows plus the marked
  reconciler…"; also `registry.ts:379` (the long verb description).

## 3. Tests covering the reconcile read / running-set

- `tests/opencode/card-runner-registry.test.ts` — the main suite. `g16`
  (describe at `:963`, "pipeline_reconcile_state read leg — shape, cap,
  liveness, links (C01)") drives scope `all`/`running`/`cards`, the five flat
  counts (`registryCount/runningCount/awaitingCount/sessionsCount/cardsCount`,
  pins at `:1114`, `:1181`, `:1241`, `:1408`, `:1516`), the rung ladder
  (`:1139`, `:1191`, `:1318`, `:1355`), pure-read (`:1618`). Row-1 precedence
  behavior pin at `:2646` ("the pending Form outranks the timestamps"). Prose
  cross-check at `:2199-2203`: asserts `.rulesync/skills/boards/SKILL.md` and
  `.rulesync/rules/overview.md` still name `pipeline_reconcile_state`.
- `tests/opencode/card-runner-liveness.test.ts:413` — "a pending question Form
  still precedes the dead verdict (row 1 stays first)".
- Validation commands for a chore change here:
  - plugin/test lane: `node --test tests/opencode/*.test.ts` (the runtime floor)
    plus the pinned tsc gate (`tsconfig.opencode.json` at repo root; never bare
    `npx tsc` — `plugin-lanes-ts` skill, read before editing plugin-lane TS).
  - prose lane (SKILL.md edit): `rulesync generate` then
    `rulesync generate --check`, and the shell suites below.

## 4. Prose pins the change must keep green

- `tests/cf178-reconcile/surface.sh` **K3** (`:219-249`) — pins the budget-law
  paragraph in BOTH source and mirror: literal `max(0, cap − N)`, at-most-budget
  clause, never-spawn-over-Executing clause, tick-report `running=<N>/<cap>`
  shape. It does **not** pin the paused-counts sentence — amending that sentence
  is K3-safe as long as the pinned tokens survive.
- `tests/dispatcher/surface.sh` **D10** (`:416-565`) — pins matrix ORDER: row 1
  (question) precedes every dead-run row, ordinal↔content binding 1-6, in source
  AND mirror; row-swapped/label-swapped copies must redden. **Untouched by this
  ticket — keep row 1 byte-intact.** Also **W4** (`:839`) pins the "B1 order as
  procedure" sentence in the Awaiting Answers subsection, and **W5** (`:899-900`)
  pins the R-8 conservative-degrade wording ("do not spawn over a possibly-paused
  run") — both adjacent to, not part of, the counting sentence.
- `tests/cf96-coord/surface.sh` **t14** (`:432-444`) — byte-freezes the
  `pipeline_cap` paragraph (SKILL.md:202, the cap-source-of-truth paragraph —
  a DIFFERENT paragraph from :208) against base `CF259_CAP_BASE`. Not in scope,
  but do not let edits drift into it.

## 5. Gotchas

1. Two homes, one truth: edit `.rulesync/skills/boards/SKILL.md`, regenerate
   `.opencode/skills/boards/SKILL.md`; the generated line numbers (§1) shift.
2. The plugin's `runningCount` and scope:running share `!rowTerminal(row)` —
   changing one without the other forks the count from the row set.
3. The plugin cannot see Awaiting Answers membership today (no board read on
   the read path; jsonl is append-only degrade evidence). Any membership-aware
   derivation is a design decision for the planner (doctrine-side vs plugin-side).
4. `registry.ts:364`/`:379` schema descriptions document current semantics —
   they are contract text the host shows callers; they move with a semantics change.
5. The never-spawn-replacement law (SKILL.md:266) and the liveness floor
   (SKILL.md:216) are separate doctrines; the card ruling is budget counting
   only. Matrix row 1 dead-verdict precedence is explicitly out of scope.
6. `.agents/loops/card-reconcile.md` is byte-frozen (loopFingerprint); it needs
   no change — it delegates to the skill.

## 6. Open questions (for plan/coord, not answered here)

- Where should the exclusion live: doctrine-only (reconciler derives N from
  board membership — the walk already reads **Executing** membership per the
  running-set paragraph) vs plugin-side (scope:running / runningCount change)?
  The plugin today has zero board reads on the read path — a plugin-side change
  either adds a board call (breaks the reconcile.ts:651-657 law) or repurposes
  the append-only jsonl (stale rows make it unreliable as live membership).
- Does "otherwise blocked" (the sentence's second class) survive in amended
  form, and what does it mean for counting once Awaiting Answers is excluded?
- Resume path: when a parked card moves back to Executing, nothing removes its
  awaiting jsonl row — confirm the derivation the planner picks does not read
  that file.