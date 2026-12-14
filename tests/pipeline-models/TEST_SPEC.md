# TEST_SPEC — `tests/pipeline-models/surface.sh`

Contract notes for the routing/catalog surface suite. The suite header carries
the per-leg AC trace; this file records only the decisions a reviewer or a dev
must not have to re-derive: where a pinned number came from, which ruling retired
an older needle, and what each arm's red posture means.

Sections are cited by number from inside `surface.sh` — keep the numbering
stable when you extend it.

## 1. The radiance context axis (two figures, one honest pair)

The catalog row and the pod disagree about context length ON PURPOSE, and this
suite pins both ends instead of forcing one number:

| Surface | Figure | Whose ruling |
|---|---|---|
| `.opencode/opencode.jsonc`, all twelve radiance-family rows (fn trio, q27 trio, flash-TP1 trio, 27b-TP2 trio) | `limit.context: 262144` | the owner's catalog edit `b3d7fada8` (2026-11-22) set the six then-live rows, protected by DECISIONS D27 ("never those six context values"); owner ruling D47 (2026-11-23) moved the six C05 rows to the same figure — it is the trained window the CLIENT budgets against, on every row |
| `charts/radiance/values.yaml` → `app-template.maxModelLen`, and the `--max-model-len` the chart renders | `200000` | D17 FULL profile — what the engine ADMITS per request **[pre-move state — kept as dated history; re-pinned below]** |

**Row census — dated 2026-11-24 (fp8v4-lane V-11/D-9; cf-161 C03 re-anchor,
dated: the fifth trio is now the rebased i4r trio, landing with C03-dev rather
than the U-6 Landing step — the census arithmetic is unchanged):** the radiance family is
TWELVE rows since C05 and becomes FIFTEEN once the fifth trio lands (fn/q27/flash-TP1/27b-TP2 trios byte-untouched; the three new
rows carry `limit.context 262144` at the family figure, exactly as the existing
twelve). Rows carry TOKEN counts only — NO `pages`/`pagesize`/page-shaped field
appears in any radiance row (the cf-131 page-unification trap: a prior draft's
`1696×4096` bf16 PAGE figure was mistaken for the model MAX and strided-padded
every group; the engine page figures ~200.00 KiB/16-token block live ONLY in
boot-print expectations, never in the catalog). The census count itself is not
machine-gated: M8-A2/M9-B pin the frozen delta (added == the six C05 rows, the
fifth trio re-frozen into the base), and a seventh ADDED row refuses.

**[2026-11-23 re-pin, bug-radiance-27b-context-window D4/D9/D11 — the served
figure moves per lane, by ruling.]** The table above is the PRE-MOVE state.
D1/D2 move the 27b lanes (the boot print adjudicates the TP1 attempt), D5
moves flash-TP1, D9 moves fn (informed, risk accepted: its 200000 was the one
MEASURED value in this ticket and the ruling overturns that measurement on the
live default route). Post-C02 every radiance lane serves 262144 PROVISIONAL
until the C04 D8 receipt gate closes it.

**The per-lane served column (four lanes):**

| Lane | Pre-move served | Post-move served | Authority |
|---|---|---|---|
| `radiance` (fn-TP2) | 200000 — MEASURED (the cf-143 D28(1)/D30(1) boot print; the raise overturns it) | 262144 PROVISIONAL | D9 (M ≥ 8 bar, D9(a); eight-admitted-sessions smoke, D9(b)) |
| `radiance-q27` (27b-TP1) | 200000 — transcribed, never measured (V4) | 262144 PROVISIONAL | D1/D2 (the boot print adjudicates the attempt) |
| `radiance-flash-tp1` | 200000 — a serving choice, not an empirical bound (F1) | 262144 PROVISIONAL | D5 |
| `radiance-q27-tp2` | 200000 — transcribed, never measured (V4) | 262144 PROVISIONAL | D1 (the fit is MEASURED — V3/S10, ~100 MiB headroom per card) |

**[2026-11-24 re-pin, 2026-11-feat-radiance-fp8v4-lane D-16/R2 — dated, the fn
Authority cell above is SUPERSEDED for fn by this ticket; the context column is
NOT.]** seqs became per-lane (owner R2): fn's receipt bar is now `M >= its
configured 5` and its smoke is FIVE-admitted, superseding the D9(a)/D9(b)
counts recorded in the fn row's Authority cell (those counts stay quoted as
history — the eight-session ruling was real, it is now replaced, not erased).
The MEASURED provenance still stands: fn's flash-TP2 print 52% / M ~4.1 is the
recorded basis, and R5 keeps the bar honest — 4.1 still refutes even a 5 bar,
so no leg sells "5 fixes funding". This ticket adds a FIFTH lane,
`radiance-q27-fp8v4` (served context 262144, seqs 8, dtype fp8_v4): the
served/context column is UNCHANGED for it (no context move anywhere in the
ticket), and its own ladder trio lives in §3.

**The D4 restated pairing law — per lane `trained >= served`, EQUALITY LEGAL —
applied per lane. VERIFIED, not assumed (plan fact 13, the jsonc row census
2026-11-23):** post-C02 ALL FOUR radiance lanes end with served == trained ==
262144; the D47 unequal pair COLLAPSES to equality on every radiance lane (the
twelve family rows are already `limit.context 262144`, owner `b3d7fada8`). The
unequal catalog context figures (131072 `qwen38-humanlike`; 16384 ×45; 8192
×2; 1010000 ×2) exist ONLY in non-radiance strata/llama.cpp rows — M9-A2's
scope is the twelve-row family and never governs them, so the D47 unequal pair
survives only OUTSIDE the family.

**M8-B description, re-pinned (2026-11-23):** the fn needle at 262144 post-C02
(designed-red naming C02 while the env stands at 200000; PROVISIONAL until
C04). The both-figures commentary teeth are PRESERVED: the stale comment names
the pre-move 200000 (green pre- and post-C02; the restatement is the owner's
C04 leg — a restatement that drops 200000 from the prose re-pins that needle
in a recorded C04 follow-up, not pre-authored), and the window carries 262144
via the row value + the comma-normalised comment spelling. Post-C02 the
divergence-reconciliation rationale retires with the collapse to equality: the
200000 needle then locks the stale comment in place rather than reconciling a
gap — that is its recorded post-move meaning.

The cf-143 needle asserted the two were EQUAL (`ctx == maxModelLen`, the
"catalog mirrors served truth" law). The owner's edit retired that equality by
ruling, so M8-B is now three teeth rather than a dropped leg: the served scalar
stays 200000, the catalog figure stays above it, and the catalog COMMENT must
name both figures where the rows sit. An unexplained gap between what the client
plans and what the pod admits is exactly the drift class this suite exists to
catch — the numbers may differ, the prose may not go silent.
[2026-11-23 dated annotation, bug-radiance-27b-context-window D4]: the "served
scalar stays 200000 / the catalog figure stays above it" half is the PRE-MOVE
state. Post-C02 the served scalar is 262144 on every radiance lane and the
pair COLLAPSES to equality (D4: `trained >= served` per lane, EQUALITY LEGAL —
the "stays above it" half retires with the divergence). The "both figures
named" teeth stay: 200000 survives in the stale commentary as the pre-move
served figure until the owner's C04 restatement leg — see the M8-B description
re-pin above.

Rejected alternative, recorded so nobody re-files it: re-pinning the six rows to
200000. D27 puts those bytes outside this ticket (and outside every later one
until the owner moves them), and M3/M8 would then be editing owner catalog
policy rather than testing it.

**Consequence for new lanes (M9) — rewritten by owner ruling D47 (2026-11-23).**
The family is UNIFORM: the six rows C05 authored at `200000` were flipped to the
family figure `262144` by D47, and the served `200000` survives as a separate,
named figure in the commentary governing those rows — the M9-A2 ctx leg pins both
halves (per-row `limit.context == 262144`, AND both figures named in the
governing prose, with planted-drift teeth on each half). The dissent D47 records
rather than buries, in one line: 200000 was defensible because it EQUALS the
served admission of all four lanes (no truncation class exists there; the risk
runs the other way — a catalog above served means over-budgeted requests meet a
loud server refusal); the owner chose one family-wide meaning for the field, a
convention decision, not a bug fix. The split this paragraph used to describe
(six at 262144, six at 200000) is closed history.

## 2. The 2026-11-22 routing move (D4/D16/D20) and the flipped M8-F

`gpu-ai/qwen3.8-flash-next-radiance` becomes every tier's default and the
scheduled runner's model; explicit `Qwen Dense + Local` becomes
`gpu-ai/qwen3.8-27b-radiance` (D20, with its accepted 502-loud consequence —
that lane rests at `replicas: 0`); the `10+`/background leg of the class table
STAYS `gpu-ai/qwen3.8-27b-q4`, which is why M7's background row leg and M4's
27b-q4 serving leg survive the move unedited.

The Strata lane is DEMOTED, not deleted, and M8-F flipped to match:

* pipeline-models keeps the `qwen3.8-flash-next-strata-q4` id (one documented
  alternate sentence + the favorited inventory row) and must NOT carry it as the
  routed form — M1 and M8-F both bar the routed string;
* pipeline-kickoff and boards must not name it at all — the single-authority bar
  the q3 alternate has always had;
* the catalog rows stay live (M3 HOLD) and served (M4), so the lane still answers
  when a human routes to it.

Red posture: M1/M2/M5/M8-F/M8-H are the designed reds naming C02; M3/M4/M6/M7
are HOLD and must stay green across the window.

## 3. The priority ladder (D19's four lanes resolved by the coordinator's follow-up ruling on the test author's D-3; widened to FIVE by 2026-11-feat-radiance-fp8v4-lane D-22, AUTHORIZED 2026-11-24)

Owner ruling D19 adopts the sibling's starting shape (`flash-tp1 7/3/2`,
`27b-tp2 6/2/1`), states laws (full trios, strictly-below-live per class column,
unique per class column), and names the shipped collision — 27b-tp2's `low 1`
duplicating fn's `low 1` — as the test author's to resolve. The test author's
first resolution extended the low column below zero (`7/3/-1`, `6/2/-2`) to keep
all three laws literally; the coordinator REJECTED the negative rungs and the
plan's starting shape stands:

| Lane (rank order) | urgent | default | low | peer floor |
|---|---|---|---|---|
| fn (live) | 9 | 5 | 1 | 5 |
| q27 (live) | 8 | 4 | 0 | 4 |
| flash-TP1 (C05) | 7 | 3 | 2 | 3 |
| 27b-TP2 (C05) | 6 | 2 | 1 | 2 |
| fp8_v4 (C01, D-22) | 5 | 1 | 0 | 1 |

**[2026-11-24 — the fifth trio, AUTHORIZED by D-22 (OQ-2), not merely deferred]:**
`5/1/0` floor 1 — `urgent 5` unique and strictly below 27b-TP2's 6, `default 1`
below 27b-TP2's 2, `low 0` ties q27's shipped `0` and is admitted as the SECOND
NAMED low tie in `ACCEPTED_LOW_TIES`. There is no collision-free fifth trio under
the laws (RESEARCH §6.1: urgent ≤ 5, default ≤ 1 forcing low 0), so the tie is
the ruled resolution, not a slip. **Binding invariant: the twelve existing rows
NEVER move** — no live-lane re-rank, no existing-row `limit.context` edit (D27).
The tie leg greens on C01's own authoring (the ruling is given); the M9 catalog
legs stay owner-gated red until Landing step 6 lands the rows (R-6).

**Why the negatives were rejected** (the coordinator's citation, kept because a
resolution is only as honest as its evidence): the catalog has ONLY ever shipped
non-negative `body.priority` — the six live rows at ruling time span 0..9 (the
family is twelve rows since C05; the class is unchanged) — and cf-143 already
records `priority-0` SEMANTICS as UNVERIFIED with the CI smoke as the receipt
(`charts/llama-swap/tests/evidence/radiance-q27-peers-expected.yaml:28`,
`charts/radiance/tests/radiance_testlib.py:317`). An authoring session does not
extend an already-unverified behaviour class into untested negatives on its own
authority; **rejected: the negative-rung ladder `7/3/-1` + `6/2/-2`**, and M9-A2
bars any negative rung on its face.

**The laws as enforced** (surface.sh M9-A2, stated generally for any future
lane): full trios registered per lane; the `urgent`/`default` columns are
cross-lane law — pairwise unique and strictly decreasing in lane rank (every new
lane below both live lanes); every trio strictly decreasing WITHIN its lane; no
rung negative. The `low` column is per-lane law: the lanes are separate engines
with separate queues (four in D19's era, five now — fp8v4-lane D-22 extends the
"four engines, four queues" justification literally), each peer's `priority?` floor is
per-lane, and no M8 leg requires cross-peer uniqueness — so fn's `low 1` and
27b-TP2's `low 1` are an **ACCEPTED CROSS-PEER TIE, not a collision** (and so is
q27's `low 0` with the fp8_v4 lane's `0`, the second named tie). The tie
is enumerated in the suite (`ACCEPTED_LOW_TIES`); a further, unnamed tie reddens,
and the teeth plant exactly one (`flash-tp1 low := 0` vs q27's shipped `0`).

**Peer floors vs the chunk text (the D-2 law, unchanged).** chunks/C05.md says
"floor = 5 fn-class floor for the flash lane, 4 for the 27b lane". Those numbers
pre-date D19's trio shape: a floor ABOVE the lane's own default row would land
non-priority clients above the lane's default class, which is what the cf-143
per-lane M8 coherence law forbids (`peers.<lane>.filters.setParams "priority?"`
== the lane's default-class row — fn 5, q27 4, flash-TP1 3, 27b-TP2 2). The
evidence YAMLs carry 3 and 2; recorded as a test deviation for the coordinator.

**Receipt, not claim.** The rungs ship inside the non-negative class the catalog
has always used — `low 1` is fn's own shipped value, `0` stays q27's — so nothing
new is claimed about engine behaviour; the on-target smoke read remains the
receipt for the values AS SHIPPED, and a correction re-pins here through a
DECISIONS line, never a silent retarget.

## 4. The boards blank-Model(s) default (RESOLVED by the coordinator's ruling, 2026-11-22)

A card with no `Model(s)` item checked resolves exactly as today's defaults, with
the radiance move applied to the FLASH size and NOT to the big-context background
leg:

* blank → the default selection is `Qwen Flash + Local` →
  `gpu-ai/qwen3.8-flash-next-radiance` (the same move the Model(s) checklist's
  default-checked row rides);
* blank + the `10+` (≥100k context) item → `gpu-ai/qwen3.8-27b-q4` via the outer
  swap — the sentence that has never moved (the `:750-751` requirement the M7 leg
  correctly KEPT green through this ticket).

**Why the 10+ leg does not move.** Routing the pipeline's big-context default
onto the parked q27 RADIANCE lane would 502 it while that lane rests — a silent
pipeline default landing on a replicas-0 engine. And D16 already concentrates
every other tier on the single live fn lane; the same surface must not gain a
second silent failure mode. The q4 outer-swap engine is live today and stays the
blank+10+ answer.

This closes the test wave's open question: the earlier §4 wording ("the leg
accepts either honest resolution") is superseded — dev and review read ONE law
here, and a boards surface teaching a blank default of `27b-q4`/strata, or of
`Qwen Dense` onto the parked radiance q27 lane, is drift. The radiance lane names
and the cite-don't-restate posture stay as the leg already enforces them.

## 5. The runner-literal pairing law (M8-H)

Six surfaces carry the scheduled runner's model byte:
`.agents/loops/pipeline-worker.md`, `.rulesync/rules/overview.md`, generated
`AGENTS.md`, `.agents/loops/card-reconcile.md` (the C17 re-point — the Q-A
end-state carrier; it replaced the lease-era tick test, deleted with the
plugin in C15),
`tests/provider-loops/surface.sh` (t1 + t3) and
`tests/agent-board-coord/agents-md.sh` (c11). The cf-143 leg was an empty-diff
inventory that failed on ANY touch of the rules/loop pair — it blocked precisely
the edit the 2026-11-22 ruling ordered. The bar is now PAIRING: all six carry the
same byte (currently `gpu-ai/qwen3.8-flash-next-radiance`), the ruling chain is
cited where the literal lives, and a planted single-surface drift must be caught
(the leg re-runs its own comparison against a mutated copy, so an inventory that
cannot fail cannot pass either). `CF143_BASE_SHA=<merge-base>` adds the range
half: over a review range, the six move together or not at all.

## 6. Run matrix

| Run | Command | Posture |
|---|---|---|
| any read-only review before C05 | `bash tests/pipeline-models/surface.sh` (M1–M7) | M1/M2/M5 red naming C02; M3/M4/M6/M7 green |
| C02 review | `bash tests/pipeline-models/surface.sh M1 M2 M3 M4 M5 M7 M8` | all green once C02 lands (M6 is a WRITE arm — regenerate leg, never in a read-only run) |
| C05 review + final | `bash tests/pipeline-models/surface.sh M1 M2 M3 M4 M5 M7 M8 M9` | M9 green only with the six catalog rows, the two peers and both evidence files |
| review-time pairing | `CF143_BASE_SHA=$(git merge-base main HEAD) bash tests/pipeline-models/surface.sh M8` | range half of the pairing leg |

`bash -n` is not a check: every arm runs `python3`/`node` heredocs, so a leg that
never executed is indistinguishable from a green one. Run the arms, read the
`ok:` lines.

**Coverage split (settles the test wave's D-10).** M4 is the serving-authority
leg for the two ROUTED-TO ids only (`qwen3.8-flash-next-radiance`,
`qwen3.8-27b-radiance`); the two NEW lane ids are deliberately out of M4's loop
and pinned by M9 — M9-E extends the serving-fact guard to them and M9-C is their
peers↔evidence unit.

**M6 is a WRITE arm — and a conditional one (settles the test wave's D-8).** In
THIS suite M6 regenerates: after the pair-sync reads it runs `rulesync generate
--check` and then `rulesync generate` TWICE (the second proving idempotency) —
real writes into `.opencode/` whenever rulesync resolves; only when it does not
resolve does the arm take its documented skip path (read-only pair checks,
warning). In the test-wave sweep rulesync DID resolve, the generated twins were
already in sync, and both generates were no-ops — that is why the arm reads green
with zero file changes, not because the arm is read-only. Repo law therefore
keeps M6 out of bare read-only runs; review sessions run it only when a
regeneration is intended.

## 7. The 2026-12-11 cf-205 class-lane re-rule (M8-E re-pin, M8-E205, M8-NOTE)

Owner ruling D-P14 (cf-205 batched round, Q5) RE-RULES the `pipeline-models`
Class-lane model table rather than annotating it: six body rows — the five tier
names (`1 Interactive`, `2 Urgent`, `3 High`, `4 Normal (default class)`,
`5 Low`) plus the kept `10+`/background leg — a live-lane column carrying the
Option-A engine rungs (`3 / 2` on the three top tiers, `0 / 0` on the two lower
ones, i.e. each live lane's own top rung / its unstamped default) and a
`q27 ledger rung` column whose cells (`8`, `8`, `8`, `4`, `0`) stay byte-identical
to the q27 catalog trio the doctrine table has always cited. Only the doctrine
table moved: the catalog trios, every ladder byte and both `charts/llama-swap`
goldens are untouched, and M8-A/M8-B/M9 prove that unchanged as before.

**The one needle designed to die.** M8-E's urgent-row interval regex
`1\s*[–\-—]\s*3` cannot survive a cut where `1`, `2` and `3` are three separate
rows, so it is re-pinned to the tier-2 row's Priority cell (`^\|\s*2\s*\|`) with
its Model-row (`qwen3.8-27b-radiance-urgent`) and ledger (`| 8 |`) cells still
required, and tier 1 / tier 3 gain their own asserts (same ledger rung, same
`3 / 2` live cell). Everything else in the leg SURVIVES by design and was
re-verified, not touched: the Normal row's `default` + `unset` + `| 4 |`, the
low row's `8–9` + `| 0 |`, the `10+` background marker (also M7's
single-authority needle), the stale bars that reject a flash-next id in the
Model-row column, and the polarity/floor sentences.

**Two new legs, both in M8 (never in the bare set).** `M8-E205` grades the
class-lane SECTION, not scattered rows: header columns, exactly five tier rows
in ascending order, the Option-A arithmetic read off the table itself, the
ledger rung cells, the background leg, and the no-flash-next Model-row law.
`M8-NOTE` greps the card's deliverable 5 (`.agents/notes/
2026-12-11-cf-205-urgency-tier-design-note.md`) for the queue order law, the
bought/never-bought pair (`max-num-seqs`, the priority-blind 429), Option B as
the owner-decision alternative, the PENDING levers (`--sched-policy`,
`--prefill-room-gate`, D-P20), the polarity inversion and class-local aging —
and REJECTS a `max-num-seqs` value or edit instruction, because the parallel-
session cap is the owner's. M8-E205 carries four planted-drift teeth
(stripped tier-1 row, a flash-next Model-row cell, a deleted `10+`, a `4 / 2`
rung nobody owns) and M8-NOTE one (renamed Option B), each re-running the
shipped checker rather than a copy of its logic.

**Red posture.** cf-205 C01..C04 review the bare M1..M7 set, which stays green
across the whole ticket (chunks/C02.md AC4 and C03.md AC3 both run it and expect
zero edits here). C05 and the final review run `bash tests/pipeline-models/
surface.sh M8 M9` on top of it: M8 is designed-red from this test act until the
table re-rule and the design note land, and every red names the cf-205 chunk
that owns it. `tests/kickoff-branch/surface.sh` m6's class-table anchor moved in
the same act (literal header row → structural Card-`Priority` + engine-scoped
column predicate) because the ruling rewrites that row; its strip-check proves
the predicate still fires.

## 8. The cf-205 C11 doctrine-rewrite era (2026-12-13, owner ruling D-P34): M1 re-pins, E205 verified, E205B new

C11 rewrites the pipeline-models doctrine to the 70-row grammar. The test act here
touches NO doctrine byte (source or mirror) — it re-pins the two M1 legs that read
the alias table, VERIFIES M8-E205 survives the rewrite, and adds one M8-only leg
for the composed addressing. Everything was proven against the simulated end state
(`.agents/plans/2026/2026-12-cf-205-feat-urgency-and-model-updates/chunks/C11.md`;
sim home /tmp/opencode/cf205-c11-sim/, built to the chunk's row template: 70
unique live-shaped grammar rows, owner order, 16 dated retirement rows, the
composed ladder, the lane-law table) — green on the sim, green-or-designed-red on
the current file, plants biting in both eras.

- **M1 tier-table leg era-tolerant re-pin.** The planning-lineage key is read as
  `route:plan` when the table carries it, else `route:planning` (D-P34 supersession,
  dated in-line). The leg's law is untouched — the owner's "for everything" ruling
  (D4/D16) still means planning and code resolve to the same served long-context
  lane — and the bare M1..M7 set holds green across the rewrite window both ways.
- **M1[AC4] window needle-set RE-ANCHOR (not a widening).** The old pair
  (`dense` + `openrouter/qwen/qwen3.8-27b`) was the placement probe: its duty was
  the dense-row↔hosted-row adjacency (span 594/600 — the number that ordered the
  C04/C07 rows to land ABOVE `route:dense-local`, an insertion measured 3736).
  D-P34 retires the dense row itself, the pair re-measured **4647** on the sim, so
  the adjacency is gone by ruling; the placement law moved to
  `charts/litellm/tests/test_alias_surface.py::test_cf205_alias_trio_parity`
  (grammar rows strictly above `(hosted)`, owner order, census, dated ledger).
  The window now pins what it always also pinned — the `Qwen Dense`↔`qwen/qwen3.8-27b`
  picker mapping at its own home (measured min span **19** in BOTH eras; the 600
  window size kept, so no needle got easier) — and gained teeth: a copy stripped of
  every `qwen/qwen3.8-27b` line must close the window (proven on both files).
- **M8-E205 verified-survives (the scope-confirmation duty).** The class-lane
  section checker printed `cf205-class-ok` on the sim untouched: chunks/C11.md
  Tasks-4 rules the five-tier Priority cut SURVIVES byte-coherent (intervals,
  q27 ledger ids, the `10+` background leg, the Option-A arithmetic), and the
  tier-ADDRESS re-pointing happens in the GRAMMAR-section ladder, which E205
  never read. No E205 edit was owed; none was made. The M8-E row-needle legs and
  the favorited/polarity/floor sentences likewise verified green on the sim.
- **M8-E205B (new, M8-only): the composed per-role tier addressing.** Sections,
  not scattered needles: the grammar-section window (heading as content anchor)
  must carry the five-row ladder in D-P14 order with the composed `route:<role>-<tier>`
  addressing (template or literal roles) for interactive/urgent/high/low, the
  Normal row re-pointed to the role's BASE row (no `-normal` — D-P34), no
  standalone/`-q435` alias addressing left anywhere in the ladder, the Option-A
  rung cells kept (`3 / 2` top tiers, `0 / 0` below), and the "urgency addresses
  PER ROLE" sentence present. Five plants (restore-standalone, normal-composed,
  ladder-rung-borrow, drop-composed, drop-tier-word) re-run the SHIPPED checker;
  pre-dev the ladder reads designed-red naming C11 (the standalone addressing is
  still in it) and the plants report the honest nothing-to-yet skip. Like every
  cf-205 M-leg it is NOT in the bare set, and M8's live run still stops at the
  documented PRE-EXISTING M8-B ctx needle (owner's restatement leg) — the E205B
  legs were therefore exercised out-of-band against the extracted checker text
  (clean on the sim, red on the current file, all five plants bite).
- **cf179 c3 era re-pin lives in that suite** (`tests/cf179-router-doctrine/`,
  header note dated): planning-lineage-tolerant existence tuple
  (plan↔planning) + kept keys (code/coord/coord-hard/dev) + the D17 runner law
  read from the dated retirement row once the live row retires. cf178-model-routes,
  kickoff-branch m6, legacy-agent-routes t5 and rulesync-surface c11 verified
  GREEN zero-edit on the sim (the retirement rows keep the served-id law via the
  line-join reader; the m6 table anchors and Card-`Priority` header survive; the
  c11 boards windows read the untouched boards pair).
- **Red posture for the C11 review.** Bare `bash tests/pipeline-models/surface.sh`
  green (9 ok) BEFORE and AFTER the rewrite; `M9` green before and after; `M8`
  stops at M8-B (pre-existing) in both eras. The designed-red C11 inventory is:
  pytest `test_cf205_alias_trio_parity` (doctrine legs, one arm) + the M8-E205B
  legs (M8-gated). At the dev bytes + rulesync regen everything flips green and
  the trio closes: chart == catalog == doctrine, 70 each.
