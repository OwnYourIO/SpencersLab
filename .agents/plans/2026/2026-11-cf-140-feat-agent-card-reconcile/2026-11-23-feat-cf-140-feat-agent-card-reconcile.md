# PLAN: card-runner pivot — agent-card-reconcile replaces the dispatcher; pipeline-locks + board-context retire
feature: 2026/2026-11-cf-140-feat-agent-card-reconcile

## Goal

Replace the `pipeline-locks` + `board-context` plugins with ONE hand-written deterministic
`card-runner` plugin, and pivot `agent-board-dispatch` into `agent-card-reconcile`: a reconcile
loop that each tick reads the board decision context plus live session status and detects
(a) finished runs / objective-met, (b) questions unanswered >15 min (record, move the card to a
new **Awaiting Answers** list, start the next task), (c) human card changes (bounded forward) —
so coordinators stop burning tokens and context on card mechanics. Grouped sibling **AD-73**
(card `_id` `qMMB5XRQpX9JXdbxZ`, inbound `related-to`) rides this plan: the doc/contract sweep
retiring the legacy `session` custom field (its board-level deletion stays owner-owned).

Everything below is grounded in `RESEARCH.md` (the consolidated bus; §7 contradictions are
settled — never re-derive), `REVIEW-existing-plugins.md` (B1–B3 blockers, M1–M8 majors), and the
four `EXPLORE-*.md` scouts. Evidence classes and round cites carry through the chunk files.

## Out of scope

- Merge to `main`, push, PR, deploy fixer — `Deployment` unchecked; commits stay local on
  `cf-140-feat-agent-card-reconcile`. Container CI validation is deferred to the owner's push
  (`docker build => no-daemon, CI-deferred` is the designed passing gate shape, cf-77).
- Webhooks on BOTH platforms (RESEARCH §6.1); the `format: yaml` wekan-mcp argument (§6.2 —
  `get_card_details` is already structured); LLM-judged "objective completed" (§6.3 — explicit
  signals only); per-card forge LABELS and any new WeKan custom field (§6.6, X6); any forge
  WRITE — O4 RULED 2026-11-23: no PAT is minted for this ticket, every forge leg is read-only
  and credential-free, any future writer waits for its own mint + scope ruling; authoring a
  plugin-writing skill inside this ticket (§6.5).
- Board-structure mutations beyond the provision engine's dry-run + owner-confirmed apply:
  list creation, the AD-73 field deletion, checklist/rule edits, label creation and all
  OpenChamber scheduler-task acts (create/enable/fingerprint-approve/retire) are owner-owned.
- `question-notify`'s plugin file: stays owner-disabled and BYTE-UNTOUCHED (O2 = ABSORB ruled
  2026-11-23; card-runner owns question DETECTION via the durable Form read + the C08 hook
  record — no cross-plugin dedupe work, no re-enable-tied re-points).
- Follow-up cards (`Follow-up cards created` unchecked): deferred asks ride the Owner answers
  section's ledger and the final summary — never new board cards.

## Commands

Validation is real for this repo (no unit-test suite beyond these, no docker daemon, no helm
surface in this ticket). Baselines measured 2026-11-23/24 on this worktree (each line carries
its own measurement date; the node baseline is the two-state record below).

- drift: `npx --yes rulesync@37.0.0 generate --check` — RED at HEAD (AGENTS.md stale; C01
  repairs). Green from C01 on, after every chunk that touches `.rulesync/` sources.
  **Bare-generate constraint (planning-session incident 2026-11-23, DECISIONS-recorded —
  HARD RULE):** the mutating `npx --yes rulesync@37.0.0 generate` is BANNED in this worktree
  until C01's `overview.md` repair is STAGED — a pre-repair generate commits the drift in the
  wrong direction (it clobbered ~35 lines of live cf-126 doctrine from the normative file
  every agent reads; twice during planning, both restored + verified). Planning sessions and
  pre-C01 work use `--check` ONLY; output inspection goes through a TEMP COPY (the
  agents-md.sh artifacts pattern), never the worktree. Post-C01: a per-chunk dev runs bare
  `generate` ONLY when its chunk file directs a `.rulesync/` source→mirror regeneration in
  that chunk's own commit (the house law); the double-run idempotence check (run `generate`
  twice, second a no-op, `git status --porcelain` empty) is a coordinator/review action —
  OWNER/coord-post-C01-only, never a planning action.
- runtime tests: `node --test tests/opencode/*.test.ts` — **TWO-STATE BASELINE RECORD**
  (corrected 2026-11-24, plan-author entry in DECISIONS — the pre-Test-Writing number went
  stale when the test surface landed; node-suite expectations are stated as the CURRENT
  designed-red set per chunk tip, never as an absolute historic count):
  - **Historical (pre-Test-Writing) baseline:** 393 pass / 0 fail, measured at `2345be369` —
    kept as a valid historical fact, never as a chunk target.
  - **Dated historical measurement (post-Test-Writing + the localIso re-point repair,
    PRE-C03, measured 2026-11-24): 407 registered / 396 pass / 11 fail.** Per the ADOPTED
    numbers rule (DECISIONS 2026-11-24): absolute counts are measurements with a shelf life,
    never authority — the AUTHORITATIVE tip source is the LATEST CHUNK'S REVIEW NOTES (each
    chunk's review records the measured end-state as the next tip's baseline); post-C03 the
    live node set is the expanded arm-level red set (the nine file-level structural reds
    converted to individually-registered arms when the module landed — the ~201-red set the
    C03-cycle reviews measured), closing chunk by chunk. **The asymmetry, restated once more
    at this exact point so it cannot be re-conflated: the TSC gate CLOSED at C03 (tip
    `3fee7e8cb`) and STAYS exit 0 at every tip after; the NODE ledger still closes chunk by
    chunk, with C15 the first fully-green NODE tip.** The 11 were the DESIGNED-RED ledger at
    that dated tip,
    each owned by the chunk that greens it (every card-runner test file's header names its
    owning chunk): NINE file-level `ERR_MODULE_NOT_FOUND` structural reds — the card-runner
    plugin does not exist until C03 — `card-runner-core` (C03), `card-runner-block` (C04),
    `card-runner-question` (C08), `card-runner-detect` (C12), `card-runner-forge` (C13),
    `card-runner-registry` (C14), `card-runner-compaction` + `card-runner-commands` +
    `card-runner-alerts` (all three C15); plus TWO behavioral reds in
    `pipeline-locks-engine.test.ts` (otherwise 80/82): **X2** (compaction FULL leg + the
    reconciler name) and **X5** (dual-leg wake, WAKE_AGENTS) — both owned by **C06**.
    `board-context.test.ts` is green again standalone (53/53) after its localIso import was
    re-pointed to pipeline-locks (f8bf7b1d2); the interim 355/343/12 state is retired.
  - **THE CASCADE RULE (every chunk's node AC reads against it):** a chunk's expectation is
    stated against the tip it INHERITS (the previous chunk's review notes record the measured
    counts); the designed-red set neither grows nor shrinks, and NO designed red turns green
    except by the chunk that owns it; every existing green stays green; a retired suite gets a
    named successor ledger (migrated arms re-landed and named, mechanism-retired arms named
    with the ruling behind them — coverage migrates, it never vanishes); where a count cannot
    be pre-computed (arms register individually only once a module loads; deletions offset
    migrations), the AC states the SET transition and the dev records the measured end-state
    in review notes as the next tip's baseline. **Making a count green by deleting, skipping,
    or `todo`-ing a suite or arm is a FAILED chunk, not a passed one.** **ATTRIBUTION RULE
    (W1, added 2026-11-24 after the tsc ledger misattributed 16 test-code defects to
    implementation chunks — the same rule governs BOTH ledgers, node and tsc): a designed red
    must be attributed to the chunk that can ACTUALLY clear it. A red in TEST CODE belongs to
    the test author (routed repair), never to the chunk whose subject the test names — an
    implementation chunk inherits a test-code red it cannot fix (dev is tests-read-only), and
    a file-level red that merely swaps error class when the implementation lands
    (`ERR_MODULE_NOT_FOUND` → `SyntaxError`/`TypeError` from a test defect) never turns green
    and must not be counted as that chunk's progress.**
- **Test surfaces are PRE-WRITTEN (the Test Writing stage has run):** every chunk's tests
  already exist at the tip — the nine `card-runner-*.test.ts` files, the
  `tests/{card-reconcile,cf140-ad73,cf140-drift,cf140-forge,cf140-handoff,cf140-intake,
  cf140-retire}/` shell families, the updated fixtures and the re-pointed arms (e.g.
  board-context.test.ts's localIso import, f8bf7b1d2). Each chunk file's "## Tests" section
  and any "Create: tests/…" line is the historical SPEC of those pins, not a dev task: dev
  treats every test surface as READ-ONLY (role-dev law), implements toward the existing pins,
  and never authors, edits, deletes, skips or `todo`s a test — a test judged faulty routes
  through coord (mechanical repair → the test session; functionality-changing → owner
  question), never through the dev session.
- shell contract suites (bash, repo root; per-chunk subsets in the chunk files):
  `tests/agent-board-coord/{gate.sh,rulesync-surface.sh,agents-md.sh}`,
  `tests/dispatcher/surface.sh`, `tests/noop-marker/surface.sh` (N1–N8),
  `tests/cf96-tz/surface.sh`, `tests/cf96-lifecycle/surface.sh`, `tests/agent-perms/surface.sh`,
  `tests/session-origin/script.sh` (b0–b6), `tests/wekan-mcp/{tools.sh,board-context.sh,
  card-details.sh,slug-stack.sh,dependencies.sh,skill-surface.sh,create-list.sh}`,
  `python3 tests/wekan-mcp/registry-parity.py counts|claims|rows`,
  `tests/wekan-board-provision/surface.sh`, `tests/provider-loops/surface.sh`,
  `tests/boards-deps/surface.sh`, `tests/cf106-noop/surface.sh`, `tests/handoff/surface.sh`,
  `tests/coord-inwork/surface.sh`, `tests/agent-narratives/surface.sh`,
  `tests/pipeline-models/surface.sh`, `tests/kickoff-branch/{script.sh,surface.sh}`,
  `tests/multi-repo/hourly-board-check.sh`, `tests/cf90-ledger/surface.sh`,
  `tests/cf96-coord/surface.sh`, `tests/cf96-siblings/surface.sh`, `tests/cf96-deploy/surface.sh`.
- slop: `npx --yes aislop@0.20.0 scan --changes` on touched files (the `aislop-gate` plugin
  auto-appends findings on edits; CI floor = score ≥80 + zero error-severity on touched files).
  Comments follow `comment-slop` (why, never what).
- provision engine: `python3 scripts/provision-board.py --fixture <snapshot.json> --dry-run`
  (offline, deterministic, zero board effect); the zero-action re-run invariant guards applies.
- container (C11 only): `docker build => no-daemon, CI-deferred` recorded honestly in
  `commands_run`; with `Deployment` unchecked the Forgejo `build-containers.yaml` proof defers
  to the owner's push/PR — the chunk says so, it never claims a build it cannot run. (Workflow
  RENAMED from `containers-build.yaml` by upstream cf-55 C15; landed on this branch via the
  2026-11-27 rebase — dated in-place re-point per the doc-truth law, DECISIONS
  2026-11-27T22:45:26Z; chunks/C11.md's frozen cites carry their own amendment, and
  EXPLORE-wekan-mcp.md/RESEARCH-r5 keep theirs as dated evidence.)
- typecheck (O1 = ADOPT, ruled 2026-11-23; active from C20 on — C20 ran before C03, so every
  TS chunk develops under it). **FULL RUN LINE (W6: the precondition leg is part of the
  command contract — on a fresh tree WITHOUT `node_modules` the pinned command alone yields
  `TS2688 Cannot find type definition file for 'node'`, which is NOT a code defect):**
  `npm ci` (from the committed lockfile; exit 0, 4 pkgs) THEN
  `npx --yes --package=typescript@7.0.2 --package=@types/node@26.6.6 -- tsc --noEmit -p
  tsconfig.opencode.json` — pins FROZEN by C20's R-11 probe (dev-measured 2026-11-24):
  `typescript@7.0.2` is the `latest` dist-tag and the native compiler port (full check
  measured at 0.94 s); `@types/node@26.6.6` aligns to the ts7.0 tag and the host's Node v26
  family. The 5.x fallback existed but was NOT triggered — the fixed-shape error sets are
  byte-identical between 7.0.2 and 5.9.3 (diff-verified). NEVER bare `npx tsc` (the
  deprecated 2.0.4 stub-package trap — `--package=typescript@` is spelled explicitly wherever
  this command appears). The npm surface landed in the OWNER-RULED SCOPED shape (ESM-scope
  ruling 2026-11-24T17:26:09Z, W8 correction — the earlier "singular root `package.json`
  carrying `type: module`" prose is superseded): root `package.json` = devDependencies-only
  with the exact frozen pins and NO `type` field (a root `type` would reclassify every `.js`
  in the repo and break the SHA-pinned vendored `render-graphs.js` CommonJS CLI), +
  `package-lock.json`, + TWO scoped `{"type": "module"}` files at `.opencode/plugin/package.json`
  and `tests/opencode/package.json`, + the `.gitignore` `node_modules/` line.
   **Gate expectation — MEASURED TRUTH post-C03 (corrected 2026-11-24, supersedes the
   per-tip composition ledger it replaces): the tsc gate is at clean EXIT 0 from C03's tip
   (`3fee7e8cb`) onward.** The nine import-class TS2307 reds all shared ONE import target —
   `.opencode/plugin/card-runner/index.ts` — so they could only ever close TOGETHER, in the
   one chunk that created it (C03), never spread across C04/C08/C12/C13/C14/C15; and the 16
   test-author-owned test-code repairs (including both latent runtime breakers — the
   `node:crypto` `readFileSync` imports and the zero-arg `supersession(o)` calls) landed in
   the same window. The tsc residual-ownership table therefore COLLAPSES TO ONE HISTORICAL
   LINE: *9 import-class reds closed together at C03 (single shared import target); 16
   test-code reds closed via the routed test-author repair, before C03's tip.* Standing
   expectation from C03 on: **the gate STAYS exit 0 at every tip** — any tsc error appearing
   in a later chunk is NEW drift owned by that chunk (or a routed test-side repair), never an
   inherited designed red; no chunk greens a red by weakening the gate. **THE TWO LEDGERS ARE
   NOT SYMMETRIC — conflating them is how the pessimistic error survived a correction round:
   the TSC ledger closed at C03; the NODE ledger still closes chunk by chunk (C15 remains the
   first fully-green NODE tip), and the node cascade + attribution rules above stand
   unchanged.** Plan-Commands-only — CI addition remains a deferred ask.
- **Measured baseline red ledger (2026-11-23T21:2xZ, clean HEAD — MEASURED, never inferred):**
  (1) `rulesync generate --check` RED — AGENTS.md stale (C01 repairs). The clobber is not
  theoretical: it fired TWICE during this planning session (once from the planning session's
  own bare-generate drift inspection, once concurrently with the coord answer-sweep); both
  were restored via `git checkout HEAD -- AGENTS.md` and verified (porcelain clean on
  AGENTS.md + `.rulesync/` + `.opencode/`, cf-126 tokens re-counted 3/2). Mechanism finding
  (measured): the contract suites run their generate ladders in TEMP COPIES ("artifacts kept
  at /tmp/…"), NOT the worktree — suite runs are clobber-safe; bare worktree generates are
  the only hazard, hence the constraint above. (2)
  `tests/agent-board-coord/agents-md.sh` c13 RED — overview.md lacks the cf-126 wake+delegated
  pairing (C01 repairs). (3) `tests/agent-board-coord/agents-md.sh` c7 + `tests/provider-loops/
  surface.sh` t14/t6 RED — this ticket's own plan-folder paths are outside the scope-admit
  unions (the house pattern: every ticket admits its plan folder in its first chunk — C01
  adds the cf-140 admit lines). (4) `tests/noop-marker/surface.sh` N8 negative arm RED — it
  still expects `pipeline-worker.md` model = strata-q4 while the 2026-11-22 radiance ruling
  flipped the file to radiance and re-pinned the six pairing carriers but MISSED this arm (the
  tick-test assertion sanctions the re-pin: "a re-flip re-pins it, never deletes the
  assertion") — C01 re-pins it to the radiance literal. (5) ALLOWED RED, NOT OURS:
  `tests/pipeline-models/surface.sh` M8[C05] — the pipeline-models SKILL class-table re-pin is
  the radiance-multi-instance ticket's own pending C05; cf-140 must not touch it (one branch,
  one concern) — every suite AC in this plan means "green except the ledgered allowed reds".
  (6) DISPATCHER family — **enumerated PER-ARM** (the test lane's measurement,
  2026-11-24T21:18:18Z; a batch run cannot produce this list — see the method clauses
  below): ALL 15 arms of `tests/dispatcher/surface.sh` red, from TWO DISTINCT CAUSES —
  **D1–D4 + D9–D15 (11 arms): `section "Reconcile" not found` → owned by C07** (the section
  C07 dev creates); **D5–D8 (4 arms): `needle "reconciler" not in section "Card pickup" /
  "Card lifecycle" / "Stage map" / "Provider filtering"`** — the cf-140 C17 cross-ref
  re-pins looking ahead to reconciler wording that C07's doctrine adds to sections that
  ALREADY EXIST (D6 carries the suite's own "C07 cross-ref" label) — TWO-OWNER arms:
  **pinned by C17, satisfied by C07** (greened by C07's wording; C17's re-pin must not
  expect them to green for the section-creation reason). No arm is red for any third cause.
  (7) `tests/agent-perms/surface.sh` A15 STATE TRANSITION (recorded so a guard engaging is
  not misread as damage): A15 now measures **ENGAGED-RED, not SKIP** — card-runner's
  presence in the tree makes A15's C16-window leg run, and its message names the
  `pipeline_*` allow-rows leg, red-before-the-dev-round BY DESIGN. Both SKIP and engaged-red
  are admitted by A15's own law; the subagent dirs are byte-identical to HEAD, so this is
  NOT C04 drift — it is the expected consequence of C04 landing. AUTHORITATIVE for the next
  tip's ledger: stays engaged-red through C16 and greens in C16's dev round. (8)
  `tests/multi-repo/port-brother-ptouch.sh` t5 = **OWNER-OWNED, not a chunk red**
  (`plugin card-runner missing`): held until the owner re-syncs the port; its sibling t4
  pins that nothing may be committed in the target repos. EXCLUDED from every chunk's
  designed-red ownership set (named here so it never drifts into C07's or C17's).
  **LEDGER METHOD CLAUSES (added 2026-11-24, the generalization the dispatcher measurement
  forced — they bind every shell family in this ticket, not just dispatcher):** (i) an
  enumeration taken from a stop-at-first-red suite is a LOWER BOUND, never a complete set —
  a batch run reports the first red and never measures the arms after it, so any ledger
  entry derived from one is structurally incomplete; enumerate per-arm before writing an
  ownership set; (ii) enumerate per-arm and record the CAUSE per arm, not just the owner —
  a set that shares an owner need not share a cause, and a single-cause summary imposed on
  un-per-arm-read data erases the mixed cause set (the correction brief's own first pass
  said "all 15 one cause"; the per-arm measurement split it 11+4 with different
  owners-of-record — the same error class as a stale number, arriving as a false
  consolidation rather than a stale value; (iii) **a green arm must be shown to have EXECUTED
  the mechanism it claims to test** (added 2026-11-26, the eighth pin-defect variant — the
  q2 atomicity arm was broken BEFORE this ticket ever ran it: its same-`now` second delivery
  was preempted by the 15-minute dedupe guard, so the injected rename failure never executed
  and the arm passed while testing nothing — distinct from an arm that cannot fail and from
  an arm that can never pass: this one reports green indefinitely and NO mutation of the
  subject reddens it). Every failure-injection arm therefore needs a control proving the
  injected failure ACTUALLY FIRES (assert the injection's own observable effect — the error
  path taken, the prior state preserved — not merely "the arm did not crash"). Binding on
  the C10/C12 batteries coming up and on every review's non-vacuity pass.
  (9) `tests/wekan-mcp/slug-stack.sh` S5 RED — measured 2026-11-25 during C02's banner
  verification and NOT caused by it: the boards skill is BYTE-IDENTICAL to HEAD (git diff
  empty), so this red pre-exists at HEAD, unledgered until now (the ledger's old
  "wekan-mcp families GREEN" line was a batch-run lower bound — method clause (i) exactly).
  Cause per the arm's own message: the cf-106 roster-contract wording vs the live
  custom-fields bullet (it cites OQ-15/D19-fence reasons and self-labels "red before C01's
  rewording lands" — a rewording that either never landed or landed differently). Ownership
  TBD by coord attribution (candidate classes: a stale test-side arm needing re-pin, or a
  boards-skill reword owned by a later chunk) — deliberately NOT assigned here: per-arm
  cause is measured, owner is not guessed. Sibling arms S1–S4 green; cf140-ad73 a2's
  single-home law green (the retired-posture sentence S5's bullet carries is intact).
  **RESOLUTION (dated, per the numbers rule — annotated, never rewritten): slug-stack measured
  5/5 GREEN at the C06 tip (its review battery); the S5 red was a batch-run lower-bound entry,
  since resolved, unowned by C06.**
  (10) `tests/agent-board-coord/agents-md.sh` c7 + `tests/agent-board-coord/rulesync-surface.sh`
  c8 RED (measured 2026-11-25) — the SCOPE-ADMIT class, routed: the C05 template leg
  (plan-lane, pre-dispatch-rule application #2) legitimately edits
  `.agents/plans/templates/PLAN.md`, a path C05's Files-in-scope DECLARES but the admit
  unions never grew to carry (the C01 admit covers the ticket folder, not `templates/`) —
  the same class as C20's W3 (.gitignore/npm surface). Resolution is the test author
  widening the c7/c8 unions with the declared template path; NOT loosening the arms, NOT
  bending the template line, NOT reverting it. Until the admit lands both suites stop at
  that first red (agents-md c1–c6 green, c8–c13 unreached with the ledgered c13/C17 standing;
  rulesync-surface 9 arms green, remainder unreached) — no arm reads the template's BYTES
  (verified: no template-content or byte-lockstep arm exists in the tree; seaweedfs t7.3
  pins only the dev-policy verdict on the path, unaffected by content).
  **RESOLUTION (dated 2026-11-25): the admit widenings landed via the routed test-author
  repairs — agents-md c7 and rulesync-surface c8 are green at the C06 tip (its review
  battery; c13/C17-designed and c19/owner-flip reds stand behind the stop).**
  **TIP AUTHORITY (the numbers rule, restated where a reader lands): from C06 onward the
  authoritative measured state is the LATEST CHUNK'S REVIEW NOTES — C06's review carries the
  full battery map, the designed-red ownership ledger and the baseline for every later tip
  (node 580/407/173, engine 84/84, tsc exit 0 at its tip). Ledger items (1)–(10) above are
  the dated planning/correction-time record: annotated when resolved, never rewritten.**
  TIP HISTORY (dated line, 2026-11-26): C08 COMMITTED at `d44974470` — node **583/441/142**
  (0 skip/todo; the question suite 39/38/1, registry composition byte-identical), tsc exit 0,
  `--check` green, per the C08 RE-REVIEW notes (the current tip authority). C09 + C11 are
  AWAITING REVIEW and UNCOMMITTED at this record; C09's cascade produced three test-side
  re-pins now in flight. The next tip authority = the C09/C11 review notes when they land.
  (11) `tests/wekan-mcp/skill-surface.sh` t5 RED — **re-attributed by C05's review to C11, not
  owner-owned.** Cause measured: `tools.sh` t2 hardcodes `READS=20` naming
  `list_card_activities`/`whoami` under a "cf-140 C11" comment, and C11's AC owns the registry
  count move; the file still carries 18. The test lane's "owner-owned" label almost certainly
  conflated this with a DIFFERENT suite's genuinely owner-owned `port-brother-ptouch` t5 (item 8).
  Material difference: owner-owned means no chunk clears it; C11-owned means C11 must.
  (12) `tests/handoff/surface.sh` H9 RED — **re-attributed by C05's review: pre-existing on the
  CAUSE, not a C04-window red, and "unowned" is wrong about the FIX.** By ancestry the
  262044/200000 half-move arrived via `54cc84188` (2026-11-22), an ancestor of C03's and C04's own
  commits, and cf-140 never touched the file. The remedy is an owner-side one-line comment retarget
  in `.opencode/opencode.jsonc` (200000 -> 262144) or an owner ruling — ask-class config no lane may
  edit unattended. So it is neither a chunk's to clear nor genuinely unowned; it rides the final
  summary as an owner leg.
  (13) `tests/agent-board-coord/rulesync-surface.sh` c19 RED — owner **C16** (the AD-73 field-count
  flip), confirmed by C05's review, unchanged in reason across every run since.
  (14) **REBASE-ADAPTATION REDS at the post-rebase tip `900674f39`** (measured per-arm by the plan
  lane 2026-11-27; OWNER: the ruling-A delta window — `DELTA-ruling-A-2026-11-27.md` §0/§3; they
  are UNOWNED reds until that window lands, which is why it precedes the C13 dispatch):
  (a) `pipeline-locks-engine.test.ts` X2 fabricated-roster control — engine measured **83/84**, the
  surgical-leg needle asserts `run the pipeline handoff protocol`, a phrase upstream cf-126 C07
  retired from HANDOFF_FULL_NOTE (the demoted-side negative passes but is VACUOUS — re-pointed with
  it, spec T1); (b) `tests/handoff/surface.sh` H5 leg 2 — the section anchor `Dispatcher (shared
  session)` died on cf-140 C07's rename to `Reconcile loop` (spec T2; H1–H4/H6–H8 green, H9 the
  item-(12) owner leg); (c) `card-runner-block.test.ts` b11 — offending set EXACTLY the two
  `tests/agent-board-coord/*` c7/c8 ok-messages the rebase merged back to the board-context spelling
  (ruling 2 re-point, spec T3; the classifier and allow-list arrays are NEVER edited). Unchanged
  beside them: board-context t6 (C17); dispatcher **31/31 GREEN** re-measured at this tip.
  **TIP HISTORY (dated line, 2026-11-27): the REBASE LANDED — tip `900674f39`, 62 commits over
  origin/main, tree clean, `generate --check` green, dispatcher 31/31.** Every pre-rebase SHA cited
  in chunk records (`923bbc0d1`, `0e052e978`, `465ea52d9`, …) is dated history — the rebase rewrote
  them; post-rebase equivalents resolve via the reflog/rebase map, never by citing an old hash as
  live. The delta window's review notes become the next tip authority (numbers rule).
  GREEN at HEAD — DATED (pre-Test-Writing measurement, superseded twice over: the node line
  by the TWO-STATE record above, and the `dispatcher surface` + `agent-perms` lines by
  ledger items (6) and (7) — dispatcher surface is now the 15-arm red set, A15 is
  engaged-red): noop-marker N1–N7, N4,
  session-origin b0–b6, wekan-mcp families, gate.sh t1–t20
  (its scope legs excepted as the runs show).

- **PRE-DISPATCH PERMISSION CHECK (added 2026-11-25 after C02's floor round-trip — the
  fourth plan-side defect that cost an honest lane a round; mechanical, run before EVERY
  chunk dispatch):** coord checks the chunk's Files-in-scope against the executing role's
  ACTUAL edit grants — grep the `action: edit` rows of `.rulesync/subagents/agent-<role>*.md`,
  last match wins — never against what the chunk file asserts. Dev-lane grant map (measured
  2026-11-25, `agent-dev-local.md:10-90`, identical in both dev files): DENY = `tests/**`
  (incl. fixtures + test-file deletions), `.agents/plans/*/*` (per-ticket folders AND
  templates — the matcher's `*` crosses `/`, so depth ≥2; plans-ROOT dated files fall
  through to allow), `AGENTS.md` + `.opencode/{agents,commands,skills}/**` (hand-edit —
  the sanctioned route is `rulesync generate` in shell), `.kilo/**`,
  `.agents/{skills,agents,commands}/**`, `charts/**/tests/**`, `containers/**/tests/**`;
  ASK (unattended runs treat ask as BLOCKED) = `.rulesync/**` EXCEPT `rules/**` + `skills/**`
  (so `subagents/**` and `commands/**` are ask-class), `.opencode/opencode.jsonc`,
  `skills-lock.json`, `rulesync.jsonc`; ALLOW = everything else (plugins, `scripts/**`,
  containers non-tests, `skills/**`, `.rulesync/{rules,skills}/**`, `.agents/loops/**`,
  root files). Any DENY/ASK path in a chunk's Files-in-scope gets its LANE NAMED in the
  dispatch brief: plans-tree → plan/coord; `tests/**` → test author; ask-class → interactive
  approval arranged or coord lane; generated surfaces → `rulesync generate`, never hand-edit.
  **A route existing is not authorization to take it:** the floor is on the `edit` TOOL, and
  shell/python splices into denied paths are physically possible — using one is a
  side channel, not a workaround (the D13 precedent the C02 dev lane correctly cited). The
  correct move on a denial is exactly what that lane did: report `not-run (denied)`
  verbatim, attempt no side channel, leave the tree byte-identical (md5-verified). A denial
  is a DISPATCH defect to route, never the lane's problem to solve.
- **STANDING OPERATIONAL NOTE (2026-11-26, from the C08 dev run — applies to every lane):**
  any lane running a suite that drives a plugin's `setup` MAY WRITE to the MAIN CHECKOUT's
  `.pipeline/` — the plugin resolves its canonical root through the worktree's `.git` file,
  so test-run state (measured example: the registry suite's g9 arm writing a `ses_q` question
  record into the main checkout on every full-suite run since C08's hook landed) lands in
  `/home/coder/SpencersLab/.pipeline/`, invisible to this worktree's `git status`. That
  directory is gitignored and PLUGIN-OWNED under the AGENTS.md ownership rule (agents never
  read, write or delete `.pipeline/` files — the tools/ownership law): it must NOT be deleted
  by an agent — REPORT it instead. **PER-SUITE FIXTURE ROSTER (test-lane pass-5 inventory, 2026-11-26 — replaces the
  class-level generalization with named owners; the requirement is ALSO written into each
  owning chunk so it is not left to a plan-level note a lane may not read):** still LACKING
  the `ctx.location` fixture — `card-runner-compaction` (**13 setup calls — the worst
  offender**), `card-runner-commands` (6, owner C15), `card-runner-block` (5, owners C04/C05),
  `card-runner-alerts` (4, owners C10/C15), `card-runner-core` (3, owner C03),
  `pipeline-locks-core` (5, C03-legacy — LOWER severity: the legacy plugin's setup has no
  `appendAudit`; that debt retires with the file at C15). FIXED this round:
  `card-runner-registry` — fixture landed with composition BYTE-IDENTICAL (36 arms, same
  3 green/33 red, no assertion changed; g9's red reason shifted exactly as predicted, keeping
  its C14 owner). ALREADY fixtured: question-notify, permission-ask-notify, pipeline-locks
  engine/tick/reap. Verification method (the mechanism, measured): residue lands in the MAIN
  CHECKOUT's `.pipeline/` via `resolveRoot`'s worktree `.git`-file derivation — invisible in
  this worktree — so the registry fix was verified by PER-ARM STATE DIFF, not local
  observation; every remaining fixture leg verifies the same way.

## Chunks

Sizes: S/M/L per pipeline-role-plan. L always alone. Twin law: every edit to an alias/twin pair
(`agent-coord*`, `agent-board-coord*`) and every `.rulesync/` source lands with its generated
mirror in the SAME commit.

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | AGENTS.md / overview.md drift repair + Q-A dispatch model-row flip + admit/N8 re-pins (FIRST commit) | S | 1 | [] | gates every later `rulesync generate` — regen currently clobbers the cf-126 dispatcher paragraph (it DID clobber mid-session; restored); also inherits the measured red ledger (admit lines, agents-md c13, N8 stale worker-literal arm) |
| C02 | AD-73 sibling sweep: retire the legacy `session` field from live contract docs | S | 1 | [] | independent doc sweep (sibling `_id` `qMMB5XRQpX9JXdbxZ`); sequence after C01 only if a `.rulesync/` source edit becomes necessary |
| C20 | tsc gate + vendored typescript-strict + plugin-lanes TS skill (O1 = ADOPT, scheduled) | S | 1 | [C01] | the type gate must exist BEFORE the first new TS code (C03) so every TS chunk develops under it; R-11 probe freezes the Commands pins |
| C03 | card-runner skeleton: plugin scaffold, cross-process once-mark, localIso re-home | M | 1 | [C01, C20] | needs green regen + the live tsc gate; once-mark + localIso are the surfaces C04 consumes |
| C04 | Absorb board-context into card-runner; fix symptom (a); delete board-context | L | 1 | [C03] | migrates onto C03's scaffold/once-mark/localIso; the injection fix is the wave's payload |
| C05 | CARD.yaml contract: schema home, coord writer step, plan-file map, three-home rule | M | 1 | [C04] | replaces the retired claim-time card-details block as the card's context home |
| C06 | agent-card-reconcile: agent + loop file + wake re-target + gate liveness set | L | 2 | [C01] | the reconciler is the wave-2 spine; wake/gate/N4/N8 re-pins land with it; loop model row = the Q-A radiance literal |
| C07 | boards skill Reconcile doctrine: tick loop, decision matrix, spawn contract | M | 2 | [C06] | doctrine cites the agent/loop C06 ships; B1/M2 matrix rows are pinned here |
| C08 | card-runner question hook: durable pending-question record | M | 2 | [C03] | plugin-side leg on C03's scaffold; consume-once + call-id tolerance live here; O2 = ABSORB ruled |
| C09 | Awaiting Answers + Timeout provisioning: skill spec bullets + engine ensures + fixtures | M | 2 | [C01] | provision-engine pair (skill + `scripts/provision-board.py`); O3 = BOTH ruled; apply stays owner-run at the Final Review stop |
| C10 | Question-flow wiring: breach + resume procedures, B1 decision-order guarantee | M | 2 | [C07, C08, C09] | joins doctrine (C07), the record (C08) and the list (C09) into the flow the card asks for |
| C11 | wekan-mcp additive reads: `list_card_activities` + `whoami` (container, CI-deferred) | M | 3 | [] | independent container chain; C12 consumes it capability-gated (degrade = snapshot-diff-only); evidence source-only until O6 probes |
| C21 | card-runner index.ts zero-behaviour split — probe-first, barrel seam, neutrality-proven (OWNER-RULED 2026-11-26, R-6 accepted) | L | 3 | [C10] | after C10 (the final wave-2 shape of the file) and before C12 (the first big pile-on); C13/C14/C15 inherit the precedence transitively via C12/C14 — all four add plugin code to this one module |
| C12 | Card-change detection + bounded forwarding (`.pipeline/cards/` store, M6 bounds) | L | 3 | [C05, C07, C10, C21] | forwards rewrite CARD.yaml (C05) and ride the run-state matrix + resume doctrine (C07/C10); the detect leg writes into C21's split shape; classifier source-only until O6 probes |
| C13 | Forgejo awareness: branch→PR lookup (O5 canonical = Forgejo prod), `Card:` trailer doctrine, forge record slot | M | 3 | [C12] | forge deltas forward through C12's bounded-forward machinery; record slot rides its store; read-only per O4 |
| C14 | Run registry + zombie firewall + registration-verb tools (B2/B3) | L | 4 | [C06, C08, C12] | registry joins session↔card for firewall + reconcile; question records and card records feed rows |
| C15 | Retire pipeline-locks: compaction re-home, commands, no-op predicate, T15 untouched | L | 4 | [C14] | the registry must exist before the leases die (firewall + restart-resume replace them); T15 needs NO re-point (verified: it reads only question-notify's source) |
| C16 | Re-pin sweep I: 25 subagent Compaction paragraphs + permission rows + mirrors | L | 4 | [C15] | rewords only after the implementation home moved, so pins name the true owner |
| C17 | Re-pin sweep II: boards skill lock doctrine, overview.md, dispatch retirement (Q-B = RETIRE ruled), N4/N8 | L | 4 | [C15] | same; carries the M7 owner-enforced single-scheduler statement; deletes the file whose model row C01 flipped (Q-A×Q-B interaction, ruled) |
| C18 | Coord intake rewrite: no card-fetch expectation, four intake paths, MCP propose | M | 4 | [C14, C17] | intake wording references registration semantics (C14) and the rewritten doctrine (C17) |
| C19 | Owner handoff: board catch-up dry-run, loop-approval + task-retirement runbook, O6 probes, full sweep | S | 5 | [C18] | the card's final task; every owner leg in one runbook, schedule never claimed live |

## Wave order

**Precondition P-T2 (named, gates the whole implementation phase — owner-ruled lane, measured
counter-evidence):** the code tier (`agent-test` + `agent-dev-local`, ~19 chunks) runs on
`gpu-ai/qwen3.8-27b-radiance-tp2` (the owner's 2026-11-23 override). That lane is documented
parked at `replicas 0` (loud 502, never a silent fallback) and its seam refused a connection
on this host minutes before the ruling (`dial tcp 10.43.64.103:8000: connection refused` —
recorded in DECISIONS). BEFORE launching the Test Writing session, the coord MUST prove the
lane reachable — a live check, either: (a) `readonly-gpu-kubernetes` read of the q27-tp2
serving deployment (replicas > 0 + a ready pod), or (b) a minimal one-token completion against
the gpu-ai provider endpoint (the same seam that refused). Loud 502/refusal/timeout ⇒ STOP and
ask the owner (ONE question, two sanctioned answers: boot the pod, or re-rule the code tier
back to API flash) — never quietly re-route, never launch into a dead lane. No chunk assumes
the lane is up; a mid-run lane death is reported the same way. Honest scale: a dead code tier
stalls the ENTIRE implementation phase, not one session — chunk review, coord and final review
stay on API tiers and keep working, but nothing gets implemented or test-written.

1. **Wave 1 — context hygiene + the type gate** (ships value alone: drift green, symptom (a)
   dead, CARD.yaml contract live, TS gate live): C01 → {C02, C20} → C03 → C04 → C05
   (C20 before C03 — O1 adopted; C02 independent).
2. **Wave 2 — reconcile + question flow**: C06 → C07; C08, C09 (parallel with C06/C07); C10.
3. **Wave 3 — reconciler capabilities**: **C21 (the owner-ruled split, FIRST — its probe
   gate can terminate the chunk legitimately: hold-the-file is an outcome)** → C12 → C13;
   C11 (anytime, independent container chain).
4. **Wave 4 — lock retirement + re-pins** (largest blast radius; deliberately last among code
   waves so every earlier wave tip keeps the proven lock system live): C14 → C15 → {C16, C17}
   → C18.
5. **Wave 5 — handoff**: C19.

**Resumability (P10 confirmed, cut-aware):** every wave tip is a coherent, suite-green,
committable state; a later run resumes at `STATE.json current_wave` with no rework of `done`
chunks. Wave 1 alone fixes both owner-visible injection symptoms' first class; waves 1–2 alone
deliver the reconcile + question pivot with locks still live (transition-coherent: wake targets
BOTH dispatcher and reconciler names); wave 3 is additive; wave 4 is the irreversible retirement
— an owner may hold the branch at the wave-3 tip indefinitely. RV's "prove out in production
between waves" cannot happen inside one run (no deploy, all scheduler tasks owner-disabled):
the proof gate becomes the owner's manual reconciler runs + the C19 handoff runbook before any
schedule is enabled.

## Risks / assumptions

- **Model routing (owner rulings 2026-11-23 — STATE.json `kickoff.models` + DECISIONS.md are
  the authority):** coord/chunk-review = `openrouter/qwen/qwen3.8-flash`; plan/final-review =
  `openrouter/qwen/qwen3.8-2.4t-a95b`; explore/research AND the code tier (agent-test +
  agent-dev-local, ~19 chunks) = `gpu-ai/qwen3.8-27b-radiance-tp2` (the dev/test OVERRIDE —
  not re-argued). The tp2 lane carries the P-T2 precondition (Wave order): parked-at-replicas-0
  documentation + a connection refusal measured minutes before the ruling ⇒ the coord proves
  the lane reachable BEFORE Test Writing and on any lane failure; degraded path = owner boots
  the pod or re-rules the code tier back to API flash; a 502/refusal is REPORTED, never
  quietly re-routed; a dead code tier stalls the whole implementation phase (stated honestly).
  Loop-runner literals are a separate vocabulary: `pipeline-worker.md` (frozen) and the flipped
  `pipeline-dispatch.md` (C01, Q-A) and the new `card-reconcile.md` (C06) all carry
  `gpu-ai/qwen3.8-flash-next-radiance` — moved only by fresh owner ruling. This plan's own
  Post-Research stage expects NO further round (RESEARCH.md §1–10 is comprehensive; residuals
  are owner gates now RULED, plan decisions ruled, and shipping-build re-proofs mapped to
  chunk ACs); if one is commissioned anyway it rides the tp2 lane under P-T2.

- **B1 (blocker, pinned):** the question-paused branch precedes the dead-run branch in the
  reconcile decision order — a paused session stays busy forever (R3) and must never read as
  dead; degrade on a missed ask is conservative (do not spawn; flag owner). **WHERE IT LANDS
  (corrected 2026-11-25, C06 review finding 6): C07 is where the decision-order doctrine
  actually lands in a role text — C06 shipped only the surfaces that CITE it (its texts omit
  the guarantee by the chunk's own cite-never-restate design, not by gap), and until C07 the
  guarantee exists solely as the measured-red suite pins D10 (row order + swap control) and
  W4 (never-spawn-over-pending + injection control), owned C07/C10. The premise that C06
  carried B1 in a role definition is corrected everywhere it appeared; C07's dispatch is the
  highest-stakes launch of wave 2.**
- **B2/B3 (blockers):** the zombie firewall and the durable cross-process run registry ship in
  C14 BEFORE leases die in C15; the firewall's false-positive storm class (RV §2b.5: 8-row
  spurious `stolen` on a live claim) is designed out — idempotent one-shot stop text, never
  per-beat-source re-fires.
- **Two-process topology is a first-class question for every read** (RESEARCH §1.5): all state
  lives on the canonical-root filesystem + the shared db; ZERO `ctx.storage` guards in
  card-runner (grep-pinned); `/api/session/active` absence means "not here", never "idle";
  liveness floor is record timestamps (process-agnostic), active map a supplement.
- **M6:** change-forwarding must not become the new injector — re-write CARD.yaml, forward ONE
  line (<300 chars), hash-dedupe, coalesce, cap 5 per card then a human-visible flag (P3).
- **M7:** dropping leases makes single-scheduler an OWNER-enforced invariant — C17 states it in
  the boards skill + AGENTS.md, and C19's runbook makes task retirement an explicit owner leg.
- **THE CLOCK LAW (named requirement, owner-ruled 2026-11-26 from the measured lock-loss
  incident — DECISIONS 14:12:00Z):** the host wall clock is UNTRUSTED — a ~7h37m FORWARD JUMP
  inside one session (06:29:19Z → 14:06:54Z) fired the timer reap at 08:10:49Z and pruned this
  run's LIVE lease while its heartbeat never stopped: the lease lapsed because the CLOCK MOVED,
  not through inactivity, and the host has form (the plan's first commit records an earlier
  measured-clock correction; DECISIONS now carries stamps from both sides of the discontinuity).
  Every aliveness judgement this ticket ships is wall-clock subtraction — the 2 h stale reap,
  C10's 15-min breach window, the reconciler's dead-run/zombie classification, C15's
  registry-derived liveness, C13's forge TTL — and a forward jump makes every live lease look
  expired SIMULTANEOUSLY (the mass false-zombie case: spawn onto paused-but-live cards, the
  precise accident B1's ordering exists to prevent, which ordering does NOT cover because it
  protects question-pauses, not clock arithmetic); a backward jump is the inverse (a dead run
  stays "fresh" indefinitely). **LAW: no staleness/expiry verdict may be
  `now − lastStamp > threshold` on a single wall clock.** Adopted shape — (1) JUMP-DETECT +
  WITHHOLD as the in-process law: elapsed measured BOTH wall (`Date.now`) and monotonic
  (`hrtime`); the deltas diverging beyond tolerance = the clock moved = the expiry-driven
  action is WITHHELD + a `clock_jump_detected` audit row + reported; NEVER a silent fallback to
  the other clock (a silent fallback is exactly how a mass false-zombie becomes invisible).
  (2) CORROBORATION FLOOR for restart-surviving decisions: the monotonic baseline is
  process-lifetime-scoped, so a jump during downtime or between the two server processes is
  undetectable by cross-check at the first post-restart decision — every expiry-driven action
  therefore ALSO requires ≥1 NON-TIMESTAMP corroborating signal (card list membership, registry
  row status, terminal `outcome`/`time.idle` fields, active-map presence in ANY process);
  corroboration absent or ambiguous = withhold + report. Wall-arithmetic rules (the gate's
  tree-age floor, record `time.*` freshness) can NEVER corroborate wall arithmetic — circular,
  excluded. (3) ASYMMETRY: forward jump fails SAFE toward "ALIVE, do not act" (no reap, breach,
  supersede, dead verdict, or spawn-over — spawns independently protected by the
  Executing-membership pre-spawn re-check, a non-timestamp signal); backward jump fails toward
  "DO-NOT-EXPIRE, ESCALATE" — the withhold must be LOUD (owner-visible escalation, not an audit
  row alone, because silent waiting IS the dead-lease-forever harm), while reclamation backed by
  non-timestamp evidence (the terminal conjunction) PROCEEDS under a dirty clock — the withhold
  applies to arithmetic, never to evidence-backed verdicts. Lane posture when the clock has
  moved: REFUSE TO ACT ON ARITHMETIC AND REPORT — never pick a clock, never silently re-base
  stamps. Homes: C10 AC9 (the breach leg's doctrine-side withhold-on-anomaly), C15 AC12 (the
  plugin-side jump-checked elapsed helper + corroboration floor for registry liveness and every
  card-runner elapsed comparison, binding C14's classification leg retroactively via C15's
  helper home), C12's shape check (detection is hash-delta, jump-safe by construction), C21's
  preservation duty (the split keeps every elapsed comparison identifiable for the retrofit).
  COVERAGE TRUTH: the current pre-written arms do NOT cover clock safety — a green battery does
  NOT mean clock-safe (FRICTION-recorded; the routed arm obligations are named in C10/C15).
- **~3.0 KB session-metadata PATCH limit** (RV m3): all reconciler session-record bookkeeping
  stays small; metadata writes are read-merge-write (whole-replace law).
- **Deployed-surface lag:** every new consumer leg is capability-gated with the family degrade
  law (probe `tools/list`; degrade, one retry, RESULT note; never a hard failure, never a
  stall). Shipping-build re-proofs R-1..R-12 are mapped to chunk ACs (R-1→C14, R-2→C08/C12/C14,
  R-3→C08, R-8→C08/C10, R-11→C20, R-4/R-5/R-9/R-10/R-12→C19 runbook or design law).
- aislop `complexity/file-too-large` on a big card-runner file is an accepted-debt class
  (the 2767-line precedent); warnings don't gate CI, errors + the floor do.
- Checklist-generation ambiguity is live (M3): the reconciler's spawn brief consumes checklists
  per the boards skill's Transition rule — cited, never restated.
- **REBASE-BORNE DOCTRINE CONFLICT — RULED, DELTA SPECCED (added 2026-11-27, DECISIONS
  2026-11-27T22:45:26Z; single home `DELTA-ruling-A-2026-11-27.md`):** upstream cf-126 C07
  (`58b9ec295`) rewrote the compaction doctrine to IN-PLACE RE-GROUNDING ("A coord keeps its lock
  and its card; no successor spawn, no handoff release, no end") while this plan's Reconcile
  surfaces (C07/C10/C12) carried the successor machinery — matrix row 3, the `handoff` release
  outcome in the wake contract, the delivery table's successor row, C14's successor-ordering duty.
  The conflict was invisible from either branch alone; it arrived via the rebase's own measurements
  (three suite arms red at the merged tip — ledger item (14)), which is the standing argument for
  integrating early and ruling before dispatching lanes. **OWNER RULING A: adopt main's in-place
  re-grounding.** Load-bearing consequences for every later lane: matrix row 3 is REDEFINED as the
  strictly-narrower LEGACY-successor case with NO renumbering (D10's ordinal↔identity map, W9's
  unique `5.` line and every shipped "row N" citation stay true — renumbering was weighed and
  rejected as the dangerous option); `handoff` is a DEPRECATED-BUT-ACCEPTED release token (zero
  engine/registry behavior change — the pre-written W2/g4/:959 arms pin its acceptance, so retiring
  it would manufacture unsatisfiable pins); C14's successor-ordering note is VOID (re-point = the
  successor's own fresh claim replaces the tracked row; successor fields are lineage-only, never a
  delivery override); release-wake (C06's re-target, C17's collapse) and the C08 question flow are
  UNCHANGED — orthogonal to compaction; loop file + agent bodies need ZERO edits. The B2/B3
  firewall bullet above STANDS: the superseded population survives ruling A (Rework re-picks, owner
  relaunch-FRESH, takeovers, legacy successors) — only the compaction-successor writer is gone. The
  delta window (dev: six boards-skill fragments + regenerate; test: T1–T3 re-pins) lands BEFORE the
  C13 dispatch; C22 (detect.ts split) stays scheduled after C13, before C14.

## Ticket-folder map (what agents read)

This folder: the dated plan file (this), `STATE.json` (machine state; only coord writes),
`DECISIONS.md` (append-only rulings incl. P1–P10), `FRICTION.md`, `RESEARCH.md` (the bus —
read at run start), `RESEARCH-r1..r5` + `REVIEW-existing-plugins.md` + `EXPLORE-*` (deep
sources, on demand), `chunks/C*.md` (one per chunk). **`CARD.yaml`** (contract lands in C05):
the card this run holds — request text, checklists with tick state, labels, custom fields,
edges, slug stack — written by the coordinator at kickoff, refreshed by the reconciler on
detected human changes; every agent on a board run reads it BEFORE the chunk file (the
read-order line lands in `pipeline-conventions` in C05). C05 dogfoods it: this ticket's own
`CARD.yaml` + the sibling's `CARD-AD-73.yaml` land in this folder as the live example.

## Owner answers — rulings and consequences (batched round, measured 2026-11-23T21:17Z; authority = DECISIONS.md "Batched question round — owner answers")

All ten answers are folded into the plan of record; `open_questions` is EMPTY (no new gaps).
Eight landed as recommended; the two overrides (Q-A, dev/test lane) are the load-bearing ones.

1. **O1 = ADOPT** — the pinned tsc gate ships. **C20 is SCHEDULED** (no longer conditional):
   early wave 1, after C01, BEFORE C03, so every TS chunk develops under the gate. Files C20
   creates: `tsconfig.opencode.json` (repo root, Node-shaped per R1 F5), `.gitignore` gains the
   `node_modules/` line, `.rulesync/skills/typescript-strict/` (vendored, MIT, SHA-pinned +
   `VENDORED.md`, the comment-slop/aislop pattern) and `.rulesync/skills/plugin-lanes-ts/`
   (repo-local) + generated mirrors; a root `package.json` ONLY if the R-11 probe proves the
   npx-flag shape cannot resolve `@types/node` (probe-forced fallback, recorded — IT WAS
   FORCED, and the landed shape follows the owner's ESM-scope ruling 2026-11-24T17:26:09Z:
   root = devDependencies-only + exact pins + NO `type` field; the `"type": "module"`
   declaration is SCOPED to `.opencode/plugin/package.json` + `tests/opencode/package.json`).
   Command shape frozen 2026-11-24: `npx --yes --package=typescript@7.0.2 --package=@types/node@26.6.6 --
   tsc --noEmit -p tsconfig.opencode.json` —
   never bare `npx tsc` (the 2.0.4 stub trap); R-11's 10-second bare-tsc probe ran before the
   pin freeze (the Commands line above now carries the frozen literals — the scheduled flip
   executed by the plan author with the C20 vocabulary correction).
   tsc stays plan-Commands-only — CI addition remains a deferred ask.
2. **O2 = ABSORB** — card-runner owns question detection via the durable Form read;
   `question-notify` stays owner-disabled and BYTE-UNTOUCHED (verified compatible: T15 reads
   only question-notify's own source, so C15's retirement needs NO T15 re-point — the
   single-owner compaction scan lands as a NEW card-runner-suite arm). No cross-plugin dedupe
   work exists anywhere in this plan. Breach/dead-run alerts ride the admin-HA `haNotify`-gated
   channel; transport home is card-runner from C15 — before C15 the interim alert shape is the
   card comment + jsonl row (sequencing recorded in C10, channel now ruled).
3. **O3 = PROVISION BOTH** — C09 carries BOTH spec bullets + engine ensure legs + fixtures
   (`Awaiting Answers`, In Process; `Timeout`); the jsonl paths stay documented as a DEGRADE,
   never permanent design. Owner applies the dry-run at the Final Review stop (lists are
   human-owned — never an agent apply; C19 sequences the presentation into that stop).
4. **O4 = DO NOT MINT** — no Forgejo PAT for this ticket; every forge leg is read-only and
   credential-free (Out of scope updated). Any future writer waits for its own mint + scope
   ruling; no chunk task assumes a token or a delivery location.
5. **O5 = FORGEJO PROD canonical** — `git.spencerslab.com` is the card-link surface; C13's
   `forge.baseUrl` defaults there (a flip is config-only); GitHub stays the main-mirror. The
   split-brain trap is stated in C13's AC: the reconciler's "did it land?" answer is
   trustworthy ONLY against the canonical surface, and `pipeline-push-pr` opening PRs on GitHub
   while pushing to Forgejo is the KNOWN divergence — documented, not fixed by C13.
6. **O6 = owner runs the probes at C19** — C11/C12/C13 ship capability-gated and their
   evidence stamps stay `source-only 2026-11` until the probes run: NO AC or doc line may
   present the WeKan `modifiedAt`-no-bump, the scoped `?fields=activities&cardId=` export, the
   admin export flags, or the Forgejo read/lookup/label facts as pod-proved (R-12; C19's
   runbook lists them as the owner legs that retire the assumed-not-verified cells).
7. **Q-A = OVERRIDDEN: radiance extends to dispatch** — C01 flips
   `.agents/loops/pipeline-dispatch.md`'s model row to the radiance lane and repairs the docs
   to the ruled value; C17 then deletes the file (Q-B). **Interaction ruling (deliberate,
   recorded in DECISIONS):** C01 DOES flip the row that C17 later deletes — justification:
   (a) DECISIONS' answer entry frames it exactly so ("C01 repairs the doc to the ruled value
   and C17 then removes it"); (b) the doc-truth law — between C01 and C17 no doc may cite a
   runner literal the owner has superseded; (c) the flip is the executable satisfaction of
   `tests/noop-marker/surface.sh` N8's designed-red C04-state model arm ("the expected literal
   is the gated radiance value… flips only when C04's gate facts land" — Q-A IS that gate
   fact, the owner fact cf-126 C04 waited on, now ruled rather than pending); (d) the
   fingerprint rotation costs NO owner work: the re-approval leg is SUPERSEDED by retirement —
   C19's runbook says never re-approve the rotated `pipeline-dispatch` fingerprint, just
   retire the task. The two chunks do not contradict: C01's AC = the file carries the radiance
   literal; C17's AC = the file is deleted; `pipeline-worker.md` stays BYTE-FROZEN throughout
   (do not touch it). The surviving scheduled surface inherits the ruling: `card-reconcile.md`
   (C06) ships the same radiance runner literal.
8. **Q-B = RETIRE both at C17** — `agent-board-dispatch` + `.agents/loops/pipeline-dispatch.md`
   deleted; wake tracking collapses to ONE name (`agent-card-reconcile`); N4/N8 re-pin to TWO
   loop files (frozen `pipeline-worker.md` + `card-reconcile.md`); the gate liveness set drops
   to FOUR names (three board-coords + reconciler); the OpenChamber task retirement is an
   explicit owner leg in C19's runbook.
9. **dev/test lane = OVERRIDDEN to `gpu-ai/qwen3.8-27b-radiance-tp2`** — `agent-test` and
   `agent-dev-local` (~19 chunks) run on the local tp2 lane; chunk review, coord and final
   review stay on their API tiers (`openrouter/qwen/qwen3.8-flash`; final review 2.4t). Not
   re-argued. **Operational gate P-T2 (named precondition, see Wave order):** the lane is
   documented parked at `replicas 0` (loud 502, never a silent fallback) AND the radiance seam
   refused a connection on this host at the moment of the ruling (`dial tcp 10.43.64.103:8000:
   connect: connection refused`, recorded in DECISIONS) — so Test Writing MUST NOT launch until
   the coord proves the lane reachable; degraded path = owner boots the pod OR owner re-rules
   the code tier back to API flash. Honest consequence, stated in the plan: a dead code tier
   stalls the ENTIRE implementation phase (the one test session + every dev chunk), not one
   session. A 502/refusal is reported to the owner, never quietly re-routed.
10. **Clock law** — measured stamps only: the coordinator's assumed `2026-11-24` stamps were
    swept to measured `2026-11-23` (`date -u`); every record this plan adds is measured at
    write time. Inventing timestamps is the exact failure class this ticket removes.

Deferred asks riding the final summary (follow-up cards unchecked; NOT board cards): aislop
pin drift 0.20.0→0.22.3 (R1); the b6 parity-ladder gap for `pipeline-boards-pr.md`
(EXPLORE-agents §8.2); a vendored `opencode-plugin-v2` reference skill for the SECOND ticket
that touches plugin code (R2); tsc-in-CI (O1 adopted, CI leg deferred per P9); AD-73's
board-level field deletion; the O6 probe legs + O3 applies + Q-B task retirements (C19
runbook); the wekan-mcp README fastmcp-pin staleness (C11 noted); `pipeline-models` SKILL
class-table re-pin = the radiance ticket's own pending C05 (measured red ledger below — NOT
this ticket's work).
