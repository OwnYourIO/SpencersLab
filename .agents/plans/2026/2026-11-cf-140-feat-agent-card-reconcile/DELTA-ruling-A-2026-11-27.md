# DELTA SPEC — ruling A (in-place re-grounding) + ruling 2 (board-context re-point) + the stale workflow rename
date: 2026-11-27T22:45:26Z (measured `date -u`; $TZ unresolvable → the cf-96 OQ4 UTC-Z form)
author: plan lane (subagent of the coordinator), on the owner's two rulings relayed in-session
status: IMPLEMENTABLE SPEC — no code landed with it, no tests edited, no `rulesync generate` run
base: tip `900674f39` (post-rebase, 62 commits over origin/main, tree clean, `generate --check` green, dispatcher 31/31 re-measured by this lane)

The conflict arrived VIA THE REBASE, not via a plan change: upstream cf-126 C07 (`58b9ec295`, on main)
rewrote the compaction doctrine from spawn-a-successor-and-release-with-handoff to re-ground-IN-THIS-session
("A coord keeps its lock and its card; no successor spawn, no handoff release, no end"), which contradicted
three cf-140 Reconcile-section surfaces (matrix row 3, the `handoff` release outcome in the wake contract,
the delivery table's successor row) and reddened three suite arms at the merged tip. OWNER RULING: **A —
adopt main's in-place re-grounding.** This file is the single home of the exact delta; DECISIONS.md carries
the ruling record, the chunk files carry dated amendments pointing here.

## 0. Measured red state at this tip (the delta window OWNS these three; they are unowned reds today)

| Arm | Measured state | Cause | Fix owner (this window) |
|---|---|---|---|
| `pipeline-locks-engine.test.ts` X2 fabricated-roster control (:1279) | engine **83/84**, sole red; failure at :1293 `expected /run the pipeline handoff protocol/` against the NEW full-note text | upstream cf-126 C07 retired that phrase from `HANDOFF_FULL_NOTE`; the control's surgical-leg identifier needle is stale (the demoted leg at :1287 passes but is now VACUOUS — the phrase exists nowhere, so its `doesNotMatch` cannot fail) | test lane, T1 below |
| `tests/handoff/surface.sh` H5 leg 2 (:207–210) | **FAIL**: section anchor `'Dispatcher (shared session)'` not found | cf-140 C07 RENAMED that section to `## Reconcile loop (agent-card-reconcile)`; cf-126's H5 re-pin (landed upstream pre-rename) anchors the old title | test lane, T2 below |
| `card-runner-block.test.ts` b11 (:857) | **FAIL**, offending set = EXACTLY 2 hits: `tests/agent-board-coord/agents-md.sh` (c7 ok-message) + `tests/agent-board-coord/rulesync-surface.sh` (c8 ok-message) | the rebase merged origin/main's historical cf-75 admit enumerations (board-context spelling) over the branch's own pre-rebase card-runner re-point; agents-md c7 now carries BOTH spellings plus a missing ` + ` separator (`dev 93cb79107)cf-75 …`) | test lane, T3 below (ruling 2) |

Not owned here (unchanged, ledgered): handoff **H9** (owner-leg q27 comment retarget, plan ledger item (12));
board-context **t6** (C17 window, documented); every C15/C16/C17/C18/C19 designed red.

## 1. Ruling A — the five answers

### 1.1 Matrix row 3: KEEP SIX ROWS, REDEFINE ROW 3 AS THE STRICTLY-NARROWER LEGACY-SUCCESSOR CASE. NO RENUMBERING.

Weighed options and why this one:
- **Retire + renumber — REJECTED (the dangerous one).** D10 (`tests/dispatcher/surface.sh:444-459`) binds
  each ordinal 1–6 to its row IDENTITY token (`subjects = {1:'metadata.kind', 2:'retire tracking',
  3:'compaction handoff', 4:'dead run', 5:'card changed', 6:'busy/running'}`) and demands exactly one
  `N.` line per ordinal in ascending physical order; W9 (:1093) extracts the UNIQUE `5.` line in the
  section. Renumbering (4→3, 5→4, 6→5) reddens both and falsifies every shipped prose citation of
  "row 4"/"row 5" — C12's AC9 ("boards-skill matrix row 5 cites the contract"), C10's doctrine cites,
  C14's "doctrine C07 row 4", the review-notes evidence trail. The ordering law lives in the numbers;
  D10's label↔content binding exists precisely to make a renumber illegal. Deleting row 3 WITHOUT
  renumbering also reddens D10 ("matrix ordinal 3 is missing").
- **Fold row 3 into row 4 — REJECTED.** Same renumbering cascade for rows 5–6, plus it merges two
  verdicts into one row and breaks D10's one-token-per-ordinal map (a merged row cannot carry both
  'compaction handoff' at ordinal 3 and 'dead run' at ordinal 4).
- **Keep six rows, redefine row 3 — ADOPTED.** Zero ordinal movement: D10's map, W9's `5.` extraction
  and every "row N" citation in doctrine, chunks and the evidence trail stay TRUE. The row keeps its
  identity token ('compaction handoff' survives inside "legacy compaction handoff") and its D11-pinned
  phrases ('do nothing', 're-point'). And it stays behaviorally necessary: sessions spawned under the
  pre-ruling protocol still exist, their successors can still be live when the reconciler first runs —
  a matrix without row 3 would drop that state into row 4 (dead-run triage + Timeout move) and
  false-zombie a LIVE run, the exact accident class this ticket exists to kill. The row is re-scoped,
  never deleted: it now guards pre-ruling lineage only.

**D10/ordinal consequence (the explicit call): NONE — that is the point.** No suite re-pin for the matrix;
D10 (incl. its three internal fabricated controls), D11, D15, W9 all stay green against the amended text
(verified against each arm's regex, §3). The amended row 3 MUST keep the literal tokens `compaction
handoff`, `do nothing`, `re-point`, and the phrase `successor chain before any spawn` MUST survive
somewhere in the section (it does — row 3's M2 parenthetical and the spawn contract both carry it).

### 1.2 The `handoff` outcome: KEEP AS A DEPRECATED-BUT-ACCEPTED VALUE. `done`/`abandoned`-ONLY IS REJECTED.

`pipeline_release` behavior delta: **ZERO CODE CHANGE.** What it must now do = exactly what it does
today (`.opencode/plugin/pipeline-locks/index.ts` `releaseLockSet` :848–911 + `wakeDispatcher` :826–846):
owner-check the whole set, remove only our holders, audit `{ev:"release", outcome:<verbatim>}`, clean up
claim/storage/pin, then wake the tracked session on every NON-EMPTY released set — outcome-blind.
`RELEASE_OUTCOMES = ["done","abandoned","handoff"]` (:97) stays; the engine never branches on the token.

Why keep, not retire:
1. Rejecting `handoff` would ADD a validation branch to a doomed file and break PRE-WRITTEN GREEN arms:
   `pipeline-locks-core.test.ts` W2 (:964–1005) pins tool-spec acceptance end-to-end (`outcome:"handoff"`
   "must not be refused") including the blurb gloss needles `/handoff/` + `/mid-project successor/`;
   `card-runner-registry.test.ts` g4 (:503) iterates all three outcomes and :959 is the explicit
   "W2 re-home" arm ("the handoff outcome: the wake fires, the audit records the token verbatim, no
   branch"). Retiring the token manufactures unsatisfiable pins — the sixth pin-defect variant.
2. In-flight pre-ruling sessions may still call `release(outcome:"handoff")`; refusal turns a lawful
   legacy exit into a hard error with no recovery path.
3. Audit rows already carry the token; it is DATA (forensics, C14 registry retire rows record it
   verbatim), never doctrine.

The DEPRECATION lands in doctrine + the surviving tool surface, never in the doomed plugin:
- boards skill sites 3/5/6 (§2) mark the token DEPRECATED (accepted, audited, never produced by new
  runs — in-place re-grounding keeps the lock and card, so compaction never releases).
- C14's `pipeline_release` registration-verb DESCRIPTION (the surviving model-facing contract) marks
  handoff deprecated-legacy — see the C14.md amendment. The pre-written registry arms pin behavior
  (acceptance + verbatim audit + outcome-blind wake), NOT description bytes, so the marking is free.
- pipeline-locks' blurb/comments (:91–97, :2210, :2214) are NOT EDITED: they are the historical token
  gloss in a file that dies at C15, pinned green by W2's description arm; editing them reddens a green
  pre-written pin on a doomed surface for zero behavioral gain. W2's arms retire with the C15
  succession ledger (the 177-arm enumeration covers pipeline-locks-core's 48).

**In-flight records that already carry `handoff`:** frozen audit history — `events.log` rows are never
rewritten; C14 registry retire rows record the token verbatim; a card left in **Executing** by a legacy
handoff release is exactly matrix row 3's population (successor resolvable → re-point tracking) or row
4's (no successor → dead-run triage). Nothing migrates, nothing is refused on read.

### 1.3 Delivery table: ALL SIX ROWS SURVIVE; the successor row is re-scoped to legacy. Nothing replaces it.

`running (busy)` / `idle-resumable` / `no-op ended` / `gone-archived` / `wedged` — unchanged bytes.
`handoff successor (matrix row 3)` → re-scoped (site 4, §2). No replacement row is needed: under A the
"compaction happened" delivery case VANISHES — the session is the same one, so `running (busy)` or
`idle-resumable` already covers every post-compaction delivery (a re-grounded coord that stopped
cleanly is idle-resumable; an inbox item starts it). D15's contract tokens (synthetic/queue/
idempotent/question-path) are untouched by the row edit; its measured 1046-char min-window grows by
~90 chars, far under the arm's 2000 ceiling.

### 1.4 C14's brief: the "successor ordering note" is VOID as an obligation; everything else STANDS.

The note (C12.md check 3 :650–653 + M7 duty :863–865 + STATE `residuals_non_gating`): "`rs.kind ===
'gone' || neverWake` precedes the successor substitution, so a GONE original + PRESENT successor would
persist undelivered and never reach the successor — C14 must either re-point `t.sessionID` at the
handoff or run the gone-check against the target actually used." Under A this is **void**, superseded
by the RE-POINT RULING:
- "Re-pointing tracking at the successor" (row 3's action) is the successor's OWN fresh claim /
  registration replacing the tracked row — the interim lock-file join resolves cardId → current holder
  and C14's registry is one-row-per-card, newest registration wins, old setId → `superseded`. The
  reconciler performs NO row write (it cannot — `.pipeline/` is plugin-owned); the re-point is
  automatic in both the interim and the C14 shape.
- Therefore C14 MUST NOT populate `successorOf`/`successorSessionID` as a DELIVERY mechanism: they
  stay optional LINEAGE/forensic fields on the registry row, consumed by nothing in the forward path.
  The gone-vs-successor ordering hazard dissolves — the gone-check always runs against the row's
  sessionID, which IS the post-re-point target.
- detect.ts's shipped `t.successor` substitution (the M1 fix) stays AS IS — measured tolerant no-op
  when the field is absent (target = the row's own sessionID); NO code edit owed. The d8-successor arm
  (delivery to `ses_2` on a present field) stands as a TOLERANCE pin on the shipped reader, not a
  doctrine pin; it stays green and unpinned-by-doctrine.

**C14 STILL OWNS (confirmed standing — the ruling cancels none of these):** (1) the
`agentPublishedHashes` PUBLISHER (M3, coord-ruled home = C14's registry leg; C13 consumes
capability-gated); (2) the canonical-vocabulary ruling incl. the first-non-null/NULL case AND pinning
the projection precedence (camel currently wins every tolerant pair, UNPINNED — round-3 check 4);
(3) the `setCustomField` value-equality conjunct as the widened-payload add (round-3 refusal stands);
(4) the M4 sibling-dump leg — `dumpFile` on the tracked/registry row; (5) no `acts.some` copying (the
B4 watermark-floor law); (6) the pre-existing AC9/AC10 queue (g6/g7/g9 behaviour locator, q1-1
verify-only, the seeded-window layout). Plus the vocabulary-line amendment: registry row 40–43 of
C14.md ("vocabulary `done|abandoned|handoff` kept") gains the deprecation marking in the tool
DESCRIPTION, behavior unchanged. The dead-classification conjunct "terminal+idle+NO-SUCCESSOR → dead"
(C14.md :246–248) survives, legacy-scoped: row 4 keeps "∧ no successor" verbatim, and the plugin's
tick-side classification keeps the conjunct as the legacy guard.

### 1.5 The wake contract: RELEASE-WAKE SURVIVES UNCHANGED; compaction simply stops feeding it.

Who wakes whom after a release, under A: exactly today's shape — every non-empty `pipeline_release`
(done / abandoned / legacy handoff alike) posts the released card + outcome + next-pickable-card
instruction through the plugin's WAKE_AGENTS leg to the tracked session(s) (the two-name transition
set: dispatcher + reconciler until C17 collapses it to one). C06's wake re-target: **UNCHANGED, stands**.
C17's one-name collapse: **UNCHANGED, stands** (its brief gains only the deprecation-wording duties —
C17.md amendment). C08's `question_recorded` path: **UNCHANGED** — the question flow never rode the
compaction/successor mechanism; A makes the resume promise STRUCTURAL: the breached run stops cleanly
holding its claim, and under A nothing can release-or-spawn underneath it at a later compaction — the
"registration/claim never lapsed" sentence is now true by construction, not by timing luck.

**Flagged UNNECESSARY (not changed — populations that vanish):**
1. The compaction-triggered release→wake population (a compaction never releases now; the wake
   mechanism stays outcome-blind, so no wake code cares).
2. Successor-chain resolution as a HOT-PATH mechanism — it is now a legacy pre-spawn GUARD only
   ("handoffs are frequent" is false and is rewritten at sites 1/2).
3. The delivery table's successor row as a live-population row (legacy-only; §1.3).
4. A writer for `t.successor`-as-delivery-override (§1.4 — C14 must not create one).
5. The pipeline-locks wake-prompt's stale cite "(boards skill, Dispatcher section)" (index.ts:841 —
   the section is `Reconcile loop` since C07). UNPINNED (grep-verified: no arm asserts the prompt
   bytes), in a doomed file, and every woken surface carries its own authoritative body cite — so:
   NOT edited now; **C15 duty**: its card-runner wake re-home authors the new prompt text citing the
   Reconcile section. Recorded in C17.md's amendment beside the drain list (C15's own file carries
   the re-home task; the cite truthfulness rides it).

**Loop file `.agents/loops/card-reconcile.md`: ZERO EDITS** — its body is cite-only ("run exactly one
Reconcile iteration per its Reconcile section") and carries no successor/handoff/wake mechanics.
**Reconciler agent body `.rulesync/subagents/agent-card-reconcile.md`: ZERO EDITS** — line 108's
release-wake sentence stays true verbatim; the body never restates the matrix. **Coord/board-coord
agent bodies: ZERO EDITS** — their `## Compaction & fresh-start` sections already carry upstream's
in-place doctrine (landed via the rebase). **overview.md/AGENTS.md: ZERO EDITS NOW** — :336/:338's
"done/abandoned (and the C03 `handoff`) alike" is TRUE as wake behavior (outcome-blind; a legacy
handoff release does wake); its deprecation marking + the dispatcher-era wording drain ride C17's
already-ruled overview.md rewrite (the M-1 precedent: C17 drains, never a window sentence). Duty
recorded in C17.md's amendment.

## 2. Dev-lane payload — boards SKILL source edits (`.rulesync/skills/boards/SKILL.md`), then `rulesync generate`

Twin law: source + mirror in ONE commit via the sanctioned regenerate (`--check` green + second-run
no-op are coord/review actions). SIX fragment edits, minimal spans, line numbers at this tip:

**Site 1 — matrix row 3 (line 178), WHOLE-LINE replacement.**
OLD:
```
3. run finished ∧ card ∈ **Executing** ∧ a fresh successor (a `parentID` chain OR the slug-stack newest line naming a live session) → compaction handoff → do nothing beyond re-pointing tracking at the successor (M2: resolving the successor chain before any spawn is mandatory — handoffs are frequent, the cf-126 lineage).
```
NEW:
```
3. run finished ∧ card ∈ **Executing** ∧ a fresh successor (a `parentID` chain OR the slug-stack newest line naming a live session) → legacy compaction handoff — a successor spawned under the RETIRED spawn-successor protocol; in-place re-grounding creates none (cf-126 C07; ruling A 2026-11-27) → do nothing beyond re-pointing tracking at the successor (M2: resolving the successor chain before any spawn is mandatory — now a LEGACY GUARD: it keeps the reconciler from spawning onto, or dead-verdicting, a pre-ruling successor that is still live).
```

**Site 2 — spawn-contract M2 clause (line 170), FRAGMENT.**
OLD fragment:
```
— resolve the successor chain before any spawn (M2: a handoff successor re-points tracking, it never re-spawns — the matrix's row 3), then create the coord session
```
NEW fragment:
```
— resolve the successor chain before any spawn (M2: a legacy handoff successor re-points tracking, it never re-spawns — the matrix's row 3; in-place re-grounding creates no successors, so the resolution guards pre-ruling lineage only), then create the coord session
```

**Site 3 — Reconcile wake contract (line 187), WHOLE-LINE replacement.**
OLD:
```
The wake contract: every successful release with a non-empty set (done, abandoned, and the C03 handoff release alike) wakes the tracked session through the `pipeline-locks` plugin's WAKE_AGENTS leg (the two-name transition set — the dispatcher leg beside this one until its C17 retirement; the Card lifecycle bullet is the release-side home). A wake that cannot be addressed costs only the wake; the next tick self-heals.
```
NEW:
```
The wake contract: every successful release with a non-empty set wakes the tracked session through the `pipeline-locks` plugin's WAKE_AGENTS leg (the two-name transition set — the dispatcher leg beside this one until its C17 retirement; the Card lifecycle bullet is the release-side home). The wake is outcome-blind: done, abandoned, and a legacy `handoff` release fire it alike — the token is DEPRECATED under ruling A (2026-11-27): in-place re-grounding keeps the lock and the card, so no new run releases with `handoff`; the engine still accepts and audits it for pre-ruling in-flight callers. A wake that cannot be addressed costs only the wake; the next tick self-heals.
```

**Site 4 — delivery-table successor row (line 198), WHOLE-LINE replacement.**
OLD:
```
| handoff successor (matrix row 3) | deliver to the SUCCESSOR once — the re-pointed tracking target |
```
NEW:
```
| legacy successor (matrix row 3 — pre-ruling lineage; in-place re-grounding creates none) | deliver to the SUCCESSOR once — the re-pointed tracking target |
```

**Site 5 — Parallel-pipeline-loops Exit bullet (line 226), FRAGMENT.**
OLD fragment:
```
The release outcome vocabulary is done = the card reached Review, abandoned = the run gave up, handoff = a mid-project successor takes over — the engine never branches on the token (a handoff release is a release; the successor re-claims fresh under the derived set).
```
NEW fragment:
```
The release outcome vocabulary is done = the card reached Review, abandoned = the run gave up, handoff = DEPRECATED legacy token — a pre-ruling mid-project successor release; in-place re-grounding creates none (ruling A 2026-11-27) — the engine never branches on the token (a handoff release is a release; the legacy successor's own fresh claim under the derived set is what re-points tracking).
```

**Site 6 — Card-lifecycle wake bullet (line 488), FRAGMENT.**
OLD fragment:
```
every successful release with a non-empty set (done, abandoned, and the C03 handoff release alike) posts the released card, the outcome and the next-pickable-card instruction to the tracked session through the `pipeline-locks` plugin:
```
NEW fragment:
```
every successful release with a non-empty set posts the released card, the outcome and the next-pickable-card instruction to the tracked session through the `pipeline-locks` plugin — outcome-blind: done, abandoned, and a legacy `handoff` release fire it alike (the token is deprecated under ruling A; the Reconcile section's wake contract is the deprecation's home):
```

**Dev-lane bans for this window:** ZERO edits to `.opencode/plugin/pipeline-locks/index.ts` (behavior
already correct; note text already in-place per upstream; glosses are pinned historical vocabulary of
a doomed file — §1.2), ZERO edits to the loop file, agent bodies, overview.md, `tests/**` (test lane
owns T1–T3), ZERO edits to the Context-handoff section and the Awaiting-Answers subsection (upstream
text, already A-conformant; H1–H4/H6 pin it).

## 3. Test-lane payload — three re-pins (all mechanical, all rebase-adaptation class)

**T1 — X2 fabricated-roster control needles** (`tests/opencode/pipeline-locks-engine.test.ts`).
The mutant machinery (`wakeRosterMutant`) is UNCHANGED — the FULL roster is still reached by the
`...WAKE_AGENTS` spread (index.ts:1421–1431), so the control's premise about roster REACH holds; what
died is its full-leg IDENTIFIER phrase. Two needles + their messages:
- :1287 `assert.doesNotMatch(puts[0].text ?? "", /run the pipeline handoff protocol/, …)` →
  `assert.doesNotMatch(puts[0].text ?? "", /re-ground IN THIS session/i, "no full-leg re-grounding text in the demoted note (cf-126 C07 retired the phrase this negative once keyed — re-pointed, never dropped, so the negative discriminates again)")`
- :1293 `assert.match(surgical.puts[0].text ?? "", /run the pipeline handoff protocol/, …)` →
  `assert.match(surgical.puts[0].text ?? "", /re-ground IN THIS session/i, "the explicit FULL member still takes the full in-place re-grounding note — the mutation is surgical")`
- :1294 `/STATE\.json/` assert KEPT. :1286 `/no pipeline protocol runs in this session/` KEPT.
Discrimination proof (spec'd, reviewer re-proves): `HANDOFF_FULL_NOTE` contains "re-ground IN THIS
session" (index.ts:1453); `HANDOFF_GENERIC_NOTE` does not contain "re-ground" at all (:1457–1459).
Expected: engine **84/84**.

**T2 — handoff H5 leg-2 section anchor** (`tests/handoff/surface.sh:207–210`).
Re-point the anchor `'Dispatcher (shared session)'` → `'Reconcile loop'` in BOTH the sectwin call and
the sectneg call; needles unchanged (`'re-ground' 'marker'`; banned `'successor dispatcher'`); update
the two fail messages + the ok message to say "the Reconcile section (renamed from Dispatcher (shared
session) at cf-140 C07) carries the reworded reset cite". Satisfaction at this tip (measured by this
lane): the section's line 189 sentence carries 're-grounds' + 'marker' inside one sentence (<1400
span) and 'successor dispatcher' is absent from the section — including from the §2 site-1 NEW text
(it says "successor spawned under the RETIRED spawn-successor protocol", never "successor
dispatcher"). H5 leg 1 (Context-handoff window) UNTOUCHED. Expected: H1–H8 green, H9 owner-leg red
unchanged.

**T3 — b11 offenders re-point (ruling 2)** — the two ok-message texts, restoring the branch's own
pre-rebase card-runner spelling (measured: `deedd7364` carried `cf-75 wekan-mcp/card-runner/plan-folder`
and `cf-75 (skills/wekan-mcp, the card runner plugin, own plan folder)`; the functional unions already
admit `.opencode/plugin/card-runner/*` at agents-md.sh:496, gate.sh:1049, rulesync-surface.sh:776 —
the messages lag their own arms):
- `tests/agent-board-coord/agents-md.sh:550` — (i) replace `cf-75 wekan-mcp/board-context/plan-folder`
  with `cf-75 wekan-mcp/card-runner/plan-folder`; (ii) replace `dev 93cb79107)cf-75
  wekan-mcp/card-runner/plan-folder + cf-140 C20 admits` with `dev 93cb79107) + cf-140 C20 admits`
  (dedupe the merge-grafted second cf-75 entry AND repair the missing ` + ` separator). Net: exactly
  ONE cf-75 plugin-scope entry, card-runner spelling.
- `tests/agent-board-coord/rulesync-surface.sh:853` — replace `cf-75 (skills/wekan-mcp, board-context
  plugin, own plan folder)` with `cf-75 (skills/wekan-mcp, the card runner plugin, own plan folder)`.
**BAN:** do NOT touch b11's classifier or allow-list arrays in `card-runner-block.test.ts` — the arm
is correct; the offending TEXT moves. Expected: b11 green with `offending == []`; agents-md c1–c12 /
rulesync-surface c1–c18 states unchanged (c13/c19 designed reds stand behind the stop).

## 4. Ruling 2 — board-context re-point: the site-by-site final classification (deterministic; b11 greens with ZERO classifier change)

b11 scans `tests/ scripts/ .opencode/ skills/ .rulesync/` for `board-context` and classes each hit:
(a) SUCCESSION file-identity {`tests/opencode/card-runner-block.test.ts`, `tests/wekan-mcp/board-context.sh`};
(b) COMMANDS {`reload-board-context`, `wekan-board-context`}; (b') SUITE {`board-context.sh`};
(c) PLUG = exactly 5 comment lines in `pipeline-locks/index.ts`; (d) COMPOUNDS {`board-context
collection`, `board-context block`}. Anything else = offending = red.

| # | Site | Text (sense) | Disposition | Final classification |
|---|---|---|---|---|
| 1 | `.rulesync/rules/overview.md:176` | "card ops, board-context collection, and board reads" — the agent-board ACTIVITY sense | **NO EDIT** — not a live-plugin claim; the block is still collected (by the command + the card-runner hook) | class (d) COMPOUND, already allow-listed |
| 2 | `.rulesync/rules/overview.md:179` | "the `/wekan-board-context` collector command runs as it" | **NO EDIT** — verified true: `.rulesync/commands/wekan-board-context.md` exists, frontmatter `agent: agent-board`, collects via dev-boards calls, cites the wekan-mcp schema home + card-runner's stamp rule | class (b) COMMAND |
| 3 | `.rulesync/subagents/agent-board.md:5` | description frontmatter, same compound | **NO EDIT** (byte-identical pre/post rebase — measured zero diff; it was green-classified all along) | class (d) |
| 4 | `.rulesync/subagents/agent-board.md:75` | body: compound + "(the `/wekan-board-context` collector command runs as you)" | **NO EDIT** | classes (d)+(b) |
| 5 | `tests/agent-board-coord/agents-md.sh:550` | c7 historical admit enumeration: "cf-75 wekan-mcp/board-context/plan-folder" + a duplicated card-runner-spelled cf-75 tail with a missing separator | **RE-POINT to card-runner** (T3) — the enumeration describes what the union admits TODAY (the card-runner plugin dir); an allow-list class for "board-context plugin"-shaped text would gut class (d)'s designed bite ("a name followed by 'plugin' still reddens") | post-edit: zero `board-context` in the file; no class needed |
| 6 | `tests/agent-board-coord/rulesync-surface.sh:853` | c8 enumeration: "cf-75 (skills/wekan-mcp, board-context plugin, own plan folder)" | **RE-POINT to card-runner** (T3, the branch's own pre-rebase spelling `the card runner plugin`) | post-edit: zero hits |
| 7 | `agents-sync/references/permissions.md:138` | "tests/wekan-mcp/board-context.sh's byte-pinned coord-pr settled row" | **NO EDIT** — suite-FILENAME reference; the filename survives by the earlier ruling | class (b') SUITE |
| 8 | `permissions.md:218` | "DEV_DEPLOY_SETTLED re-pin in tests/wekan-mcp/board-context.sh" | **NO EDIT** | class (b') |
| 9 | `permissions.md:244` | "tests/wekan-mcp/board-context.sh byte-froze the coord-local row" | **NO EDIT** | class (b') |
| 10 | `tests/wekan-mcp/board-context.sh` (the file) | the re-pinned suite itself | **NO EDIT, NO RENAME** — filename kept by the earlier ruling | class (a) SUCCESSION |
| 11 | `.opencode/plugin/pipeline-locks/index.ts` ×5 | frozen provenance comments | **NO EDIT** — C15 retires them WITH the file | class (c), count=5 pinned |

Nothing else in the scan roots carries the substring (the measured offending set at this tip is
exactly sites 5+6). After T3 the arm is deterministically GREEN with the classifier byte-untouched.
The c7/c8 UNION code stays untouched — only the descriptive ok-message texts move.

## 5. The stale workflow rename (main brought `containers-build.yaml` → `build-containers.yaml`, cf-55 C15)

Live tree fact: `.forgejo/workflows/` = {build-charts, **build-containers**, builder-bootstrap,
coder-template-push, main-sync, renovate}.yaml; AGENTS.md already cites `build-containers.yaml`.
cf-140 docs citing the dead name — FOUR files: `chunks/C11.md:47` (task text) + `:263` (review note),
plan file `:133` (Commands, container line), `EXPLORE-wekan-mcp.md:111`, `RESEARCH-r5-forgejo-linkage.md:87`.
(Observation only, NOT this ticket's: `tests/containers/audio-ad-detection.sh:11` stale token =
cf-133's, already tracked by cf-56's DECISIONS "ci-surface t8" entry — one branch, one concern; and
the other plan-tree folders' citations are those tickets' frozen history.)

**Disposition: a doc re-point commit NOW (plan lane), NOT riding C19.** Reasons: (a) C19's dev lane
CANNOT edit the plans tree (`edit .agents/plans/*/*: deny`) — "riding C19" would need a plan-lane leg
inside C19's window anyway, i.e. the same edit three waves later; (b) the doc-truth law the Q-A flip
applied ("no doc may cite a literal the owner has superseded" — here an upstream-landed rename, same
class); (c) C19's runbook authoring READS the plan's Commands container line + C11's deploy leg — a
stale workflow name there sends the OWNER to a nonexistent file at the handoff. Form:
- plan file `:133` (LIVE authoritative text): in-place re-point + dated parenthetical (the numbers-rule
  annotation style): ``the Forgejo `build-containers.yaml` proof defers to the owner's push/PR
  (workflow renamed from `containers-build.yaml` by upstream cf-55 C15; landed on this branch via the
  2026-11-27 rebase)``.
- `chunks/C11.md` (DONE chunk — annotate, never rewrite): the dated amendment block (§6) names both
  lines and the rename; original bytes untouched.
- `EXPLORE-wekan-mcp.md` + `RESEARCH-r5-forgejo-linkage.md`: FROZEN DATED EVIDENCE — true at their
  measurement dates; NO byte edits. The DECISIONS entry records the rename against them, and C19's
  O6-probe/deploy runbook legs take the renamed name from the amended plan line (amendment in
  C19.md, §6).

## 6. Record amendments landed with this spec (all dated-appended, never rewritten)

- `DECISIONS.md` — three entries: ruling A (with the rebase-arrival fact + the early-integration
  argument), ruling 2 (the per-site table cite), the workflow-rename disposition.
- `chunks/C03.md`, `C06.md`, `C10.md`, `C12.md`, `C14.md`, `C17.md`, `C19.md`, `C11.md` — dated
  amendment blocks at each file's foot, each pointing at THIS file as the delta's single home.
- Plan file — Commands: container-line re-point + red-ledger item **(14)** (the three rebase-adaptation
  reds of §0, owned by this delta window) + a dated TIP HISTORY line (tip `900674f39`); Risks: one new
  dated bullet (the rebase-borne doctrine conflict + ruling A + the firewall-population confirmation).
- `STATE.json` — tip/rebase-done record, `plan_notes.rebase_gated_on_review` + `rebase_next` marked
  MOOT/CONSUMED (annotated, not deleted), C12 `residuals_non_gating` successor-ordering entry
  annotated VOID-per-§1.4, C22-after-C13 scheduling CONFIRMED, C13 unblocked-once-this-window-lands note.

## 7. Sequencing + validation (the window is ONE coordinated round, landing BEFORE the C13 dispatch)

Why before C13: the three §0 reds are UNOWNED at this tip — the cascade rule forbids an inherited tip
carrying reds with no named owner, and every C13-onward battery would re-report them. The delta is
disjoint from C13's forge leg (SKILL.md + four test files vs detect/forge code), so it cannot conflict.

Lanes: **dev** = §2 (six fragments + regenerate; `.rulesync/skills/**` is allow-class for dev);
**test** = §3 T1–T3 (tests/** floor — dev never touches them); **plan/coord** = §5–6 (already landed
with this spec except the commit staging). Commit shape: one window commit (or dev+test pair) staged
from exactly: `.rulesync/skills/boards/SKILL.md`, `.opencode/skills/boards/SKILL.md`,
`tests/opencode/pipeline-locks-engine.test.ts`, `tests/handoff/surface.sh`,
`tests/agent-board-coord/agents-md.sh`, `tests/agent-board-coord/rulesync-surface.sh` + the
plans-tree record files. Lockless-commit annotation continues per the owner's 2026-11-26T14:24Z ruling.

Validation battery (review re-runs ALL of it; per-arm invocation for stop-at-first-red suites):
1. `bash tests/dispatcher/surface.sh` → **31/31** (D10 + its three internal controls, D11 + strip
   control, D15, W9 + strip control all green against the amended text — D11's regex
   `successor.{0,160}(before|prior to)\s+(any\s+)?(the\s+)?spawn` matches "successor chain before any
   spawn" at sites 1+2; 'do nothing'/'re-point' present; W4's negspawn patterns need BOTH
   spawn-over-ish AND 'pending question' tokens — the new row-3 text carries no 'pending question').
2. `node --test tests/opencode/pipeline-locks-engine.test.ts` → **84/84** (T1).
3. `bash tests/handoff/surface.sh` per-arm → H1–H8 green (T2), H9 red owner-leg unchanged.
4. `node --test tests/opencode/card-runner-block.test.ts` → b11 green, offenders [] (T3).
5. `bash tests/agent-board-coord/agents-md.sh` / `rulesync-surface.sh` / `gate.sh` — c7/c8/t14
   scope-admit states: green-or-the-documented-admit-class only; c13/c19 designed reds unchanged.
   If a union gap appears on this window's paths it is the house scope-admit class → test-lane
   widening with the declared paths, NEVER bending the §2/§3 edits.
6. `bash tests/card-reconcile/surface.sh` per-arm → r2/r3/r4/r6 green unchanged; r1 (C16) / r5
   (C15+C17) reds unchanged. `tests/cf140-retire` j8 untouched (its allow-list is the pipeline-locks
   NAME drain, a different arm — j2 stays C17-red).
7. `npx --yes rulesync@37.0.0 generate --check` GREEN + double-run no-op (coord/review side).
8. `npm ci && npx --yes --package=typescript@7.0.2 --package=@types/node@26.6.6 -- tsc --noEmit -p
   tsconfig.opencode.json` → exit 0 (T1 edits are regex/string literals in a test file).
9. Full `node --test tests/opencode/*.test.ts` — the red set shrinks by EXACTLY the three §0 arms
   (X2-control, H5 is shell, b11); no other movement; measured totals recorded in review notes per
   the numbers rule (this spec states NO absolute node totals — the delta window's review is the tip
   authority for C13's inherited baseline).
10. aislop: n/a for the shell/markdown surfaces (standing rule); scan the engine-test edit → expect
    no new findings; `.aislop/history.jsonl` sha unchanged pre/post (validation-tooling-artifact law).

## 8. What is explicitly NOT in this window (so no lane reaches for it)

C13's forge leg; C22 (the detect.ts split — still scheduled after C13, before C14); every C14–C19
payload except the brief amendments recorded here; the M9 comment-channel owner question (orthogonal
to ruling A — still UNRESOLVED, still owner-class); the clock-law entries (untouched — row 3's
resolution reads session records/parentID/slug-stack, no new elapsed arithmetic; the §2 texts add no
timestamp premise to any matrix ACTION row, so the 2026-11-26T14:26:37Z "C07 owes no edit" analysis
still holds); `question-notify` (byte-untouched law); `pipeline-worker.md` (byte-frozen);
overview.md/AGENTS.md (C17's drain — duty recorded, not executed here); the pipeline-locks plugin
(zero edits — §1.2/§2 bans).
