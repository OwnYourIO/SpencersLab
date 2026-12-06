# REVIEW D33-WAVE — Round 1 (2026-12-05, fresh session)

**Verdict: CHANGES_REQUESTED** — two MAJORs, both dated-bracket comment fixes in the
test-authority lane (truth-site prose introduced/left false by the wave). Zero behavioral
defect: the full battery re-ran EXACT green in this review, the seven-lane HEAD-vs-worktree
render diff is exactly the three ruled i4r value lines, and both majors are one-line
annotate-never-rewrite riders. Route: TEST lane (reviewer edits neither code nor
validations). Base: ca6510fe9, all wave changes uncommitted on the tree (reviewed as
diff + status; no untracked wave files).

## Validation battery (reviewer-run, PATH=$HOME/.local/bin:$PATH) — all EXACT

| Command | Result |
|---|---|
| `helm lint charts/radiance` | rc 0 (1 INFO icon) |
| `helm template charts/radiance` | rc 0 |
| `helm template charts/base` (umbrella) | rc 0 |
| `pytest charts/radiance/tests` | **392 passed / 0 failed — EXACT** |
| `pytest charts/llama-swap/tests` | **521 passed / 9 skipped — EXACT** |
| `receipt_gate.py --commands` | rc 0 |
| `receipt_gate.py --gate` | rc 1, **exactly 7 refusals** (all per-lane no-log — designed shape, receipts never run) |
| guards relocation / roster / runbook / q27-boot / tp2 / host-tuning | **all rc 0** (runbook 5 ok incl. the fn-URL needle; roster T2/T4 green; needle counts unchanged vs HEAD: acceptance fn-URL 2→2) |
| `tests/pipeline-models/surface.sh` (bare) | rc 0, 9 ok |
| `tests/pipeline-models/surface.sh M9` | rc 0 (seven-trio law intact) |
| `npx aislop ci --changes` | score 100, **0 errors / 0 warnings** |

Spot-render (reviewer's own uniform renderer, each lane block → `helm template
gpu-<lane> charts/radiance -f <block> --set domain=... --set clusterName=gpu`,
md5 HEAD-vs-worktree):

| lane | HEAD==WT | mem | ngram | tier | seqs | pool |
|---|---|---|---|---|---|---|
| radiance | YES | 110/110 | disk | 16384 | fallback | 24576 |
| radiance-q27 | YES | 40/40 | **ABSENT** | 16384 | fallback | ABSENT |
| radiance-flash-tp1 | YES | 110/110 | disk | ABSENT | fallback | 43000 |
| radiance-q27-tp2 | YES | 40/40 | **ABSENT** | 16384 | fallback | ABSENT |
| radiance-q27-i4r | YES | 40/40 | **ABSENT** | 16384 | fallback | ABSENT |
| radiance-i4r | **NO (ruled)** | **120/120** | **ram** | 16384 | 20 | 24576 |
| radiance-long-context | YES | 110/110 | disk | 16384 | fallback | 24576 |

The i4r render delta is exactly three lines (ngram value disk→ram, requests.memory and
limits.memory 110Gi→120Gi) — nothing else in the 14 files changes ANY rendered byte.

## Expected-shape conformance (brief §1–§4) — verified item by item

1. **values.yaml**: i4r-only ngram `ram` with the full dated D32/D33 bracket (47.68
   table, READS-not-capacity, ~94.3 gate demand vs enlarged 172.65/U-35, ~111 anon ⇒
   120 MANDATORY via the ≥4 GiB PIN law, pool 24576 + tier 16384 UNTOUCHED, boot
   +12-40 s, decode +2-8% best ~3%, Recreate on sync) ✓; pair 110Gi→120Gi
   request==limit EQUAL ✓; `guaranteedMemoryGi` 110→120 with its own dated bracket,
   fn's scalar byte-verified at 110 ✓ (three sites: 110/120/110); epoch-B riders at
   the fn D27 bracket, the q27 canonical statement (q27 lane D27 bracket — the fleet's
   one statement) and the flash-TP1 row ✓; replicas-bracket class-digit riders at fn
   and i4r ✓. Six sibling lanes: zero value bytes (hunks comment-only or absent) ✓.
2. **NOTES.txt**: i4r boot-line rider, BOTH MEMORY MATH bracket riders (pair row +
   three-class row), and the q27 schedule-consequence epoch-B block (~171 allocatable,
   160 SCHEDULABLE again, two-110+-class stay blocked, discipline UNCHANGED, 150 >
   ~140 kept as dated ~140-era record) ✓.
3. **Roster + acceptance**: i4r band cell 120/120 (original D12 rationale kept,
   relabelled "Pre-D33 record"), PRE-LEG owner-read (ram echo, no mlock2/RLIMIT
   refusals, +12-40 s, GiB-scale VmLck = D18 receipt) in the i4r cost cell ✓; roster
   epoch-B group riders at both co-boot ledger sites ✓; acceptance PRE-LEG bullet,
   :296→:303 swap-row rider, SCHEDULE-BLOCK epoch-B rider ✓; runbook needle intact,
   fn-URL instances unchanged (2→2 vs HEAD) ✓.
4. **Test authorities**: testlib `I4R_MEMORY="120Gi"` (dated PIN-law comment), NEW
   `I4R_NGRAM_PLACEMENT="ram"`, `i4r_profile()` fourth authored delta
   `--ngram-placement` (refusal class fourth→fifth stated in-leg), FLASH_PAIR_LAW
   fn-i4r row `value_leaves +ngram-placement` `authored: 4` — DATA-only, zero
   if-branches, `fifth_plant` ctx tooth unchanged ✓; epoch-B riders at Q9 header,
   `FLASH_Q27_COBOOT_SUM_GIB` (value 150 unmoved) and the SCALARS RAM-ngram-DEAD
   ledger ✓; **Q9_PAIR_TABLE has NO i4r row (four rows, verified)** ✓; d10 D32/D33
   authority rider, `HELD_MEMORY[i4r] = R.I4R_MEMORY` derived not hardcoded ✓;
   i4r_acceptance fold+profile legs derive from `R.FULL_PROFILE`/`R.I4R_NGRAM_PLACEMENT`
   ✓; resting :277 witness names the RULED 120Gi ✓; receipt_gate spec row `|120|` +
   PIN_OK wording dated, **import-time held-vs-`_HELD_BAND` cross-check INTACT**
   (`_HELD_BAND[i4r]=int(I4R_MEMORY[:-2])`; a one-sided edit dies at import — code read
   and confirmed) ✓; relocation TABLE cell + roster Q9 dict cells 120Gi, comparison
   logic byte-identical, needles untouched ✓.
5. **Law checks**: annotate-never-rewrite holds everywhere (all prior-era prose kept,
   supersession-by-dated-bracket per the D27 ruling); `16384`/`24576` appear in the
   diff ONLY in comments/table prose — zero tier/pool value bytes ✓; `ram` appears on
   i4r only; the q27 trio renders the flag ABSENT ✓; no main-touching content ✓.

## Findings (severity order)

### MAJOR-1 — charts/radiance/tests/radiance_testlib.py:965-966 — false mechanism claim in the NEW D33 comment

The new `I4R_NGRAM_PLACEMENT` block says: *"Every OTHER lane keeps the
absent-means-default disk posture (fn/flash siblings author nothing; the q27 trio BAR
the flag byte — test_q27_lane)."* **False at this layer for the flash family:** fn
(values.yaml:1850), flash-tp1 (:2536) and long-context (:3516) each AUTHOR
`RADIANCE_NGRAM_PLACEMENT: disk` explicitly, and FULL_PROFILE in the same file
(testlib:232) authors `--ngram-placement: disk` — the very constant the fold leg cites
as the pair's fn side. Only the q27 trio omits the env (the `Q27_ABSENT_FLAGS` bar —
testlib:447 — makes presence red there). Why it matters: this is the test authority's
explanation of the ngram channel; a reader who trusts "author nothing" could delete the
fn/flash env lines as "conforming", breaking the pair-law witness and the boot line's
"disk: as asked" honesty. Fix (test lane, comment-only): restate as *"fn/flash siblings
author the disk value explicitly (FULL_PROFILE carries `--ngram-placement: disk`); only
the q27 trio omits the env and BARs the flag byte (test_q27_lane)."*

### MAJOR-2 — charts/radiance/tests/test_d10_no_memory_move.py:75-77 — stale present-tense "i4r mirrors fn's 110Gi"

The HELD_MEMORY block comment still reads: *"the rework-round flash i4r lane mirrors
fn's 110Gi (D12 — same pack, pool and posture)."* The wave made this false as CURRENT
prose (the line two below now resolves to 120Gi via `R.I4R_MEMORY`); the D12 mirror
justification is exactly what the D33 rider in testlib declares "history at the band".
This is the brief's own law-check — "no stale 'i4r 110Gi' as CURRENT outside labeled
historical records" — violated in a file the wave edited (the file-top D32/D33 rider is
~35 lines above, but the inline sentence sits directly above the derivation line and
repeats the retired justification as current fact). Fix (test lane, comment-only,
in-bracket per the D26 sweep precedent): append
`[2026-12-05 D33, dated: i4r now rides its OWN ruled 120Gi (R.I4R_MEMORY, PIN law) —
the mirrors-fn clause above is the D12-era shape]`.

### MINOR-1 — .agents/notes/radiance-multi-instance-roster.md:76/:131/:170 — class-count prose

"THREE 110Gi-class TP2 releases" (long-context cost cell, co-boot table row, prose
line) reads present-tense; the fleet now reads TWO 110-class + ONE 120-class. Covered
by the two dated epoch-B group riders (:144-152, :203-208) which name the move and the
grown sums, and the verdicts are unchanged — NOTES.txt (in the dev lane's scope) got
its per-site rider. Not blocking; a per-site rider rides the next touch.

### NIT-1 — services/gpu/prod/values.yaml:3234-3237

The pre-existing "cloned … the disk n-gram tier (the O_DIRECT table never enters page
cache)" sentence is now i4r-era-superseded; the D33 bracket immediately below
("ENDS the steady-state disk READS") is the sanctioned supersession. Left alone per
the annotate law — correct, recorded for completeness.

## Deferred (pre-existing, outside this wave — NOT findings against it)

- charts/radiance/tests/test_receipt_gate.py:68-70 `HELD_GIB` fixture (i4r=110, q27
  trio=24): verified **inert** — its only consumer is the synthetic-log display header
  at :146; the gate's own held literals ride the receipt_gate.py spec block
  (import-pinned to testlib). Same era-class the D27 wave left; re-pin rides the
  fixture's next legitimate touch.
- test_d10_no_memory_move.py:76 "q27-i4r … holds the 24Gi band" (stale since D27,
  paragraph bracket labels the trio era).
- Brief-side observation (coordinator, not code): the spot-render brief phrase
  "six siblings … no ngram env" for fn is shorthand — fn/flash-tp1/longctx carry
  `disk` PRE-EXISTING and byte-identical; the operative laws (ram on i4r only; q27
  trio flags ABSENT) hold exactly.

## Verdict

CHANGES_REQUESTED — MAJOR-1 + MAJOR-2 (dated-bracket comment riders, test lane, zero
render/value bytes). Everything else conformant; battery exact; the wave's DATA shape
is the ruling to the byte. Round 2 = confirm the two riders + re-run suite + the two
guards + aislop (renders unaffected by comment edits, re-render of the two touched
test files' consumers is covered by the suite).

---

# Round 2 — CONFIRMATION (2026-12-05, same reviewer session)

**Verdict: APPROVED.** Both MAJORs closed comment-only, truth verified at the bytes;
battery re-ran exact; every other wave file byte-identical to the round-1 state.

## Scope check (round-2 delta)

`git diff --stat` vs the round-1 record: only `radiance_testlib.py` (55→62) and
`test_d10_no_memory_move.py` (11→18) moved — +7/+7, comment/prose lines only (the
full non-comment +/- set of both files re-extracted and matches the round-1 verified
value set exactly: `FLASH_Q27_COBOOT_SUM_GIB="150"` reflow, `I4R_MEMORY="120Gi"`,
`I4R_NGRAM_PLACEMENT="ram"`, the i4r_profile leaf, the FLASH_PAIR_LAW row, the two
docstring riders). `STATE.json` +2 is the coordinator's round-2 handoff bookkeeping.
All eleven remaining wave files: unchanged counts; `helm template charts/radiance` rc 0
confirms zero render impact. No untracked implementation files (only this review record).

## MAJOR-1 — CLOSED (radiance_testlib.py:961-973)

The false sentence is replaced by a dated, self-documenting truth fix ("review-R1
truth fix … which was FALSE as written") stating the per-family posture. Every claim
re-verified at the bytes: the four `RADIANCE_NGRAM_PLACEMENT` env sites read
fn **disk** (:1851), flash-TP1 **disk** (:2537), i4r **ram** (:3259), long-context
**disk** (:3517); `FULL_PROFILE` (:232) carries `--ngram-placement: disk` (the same
byte); a per-lane env scan proves the q27 trio's blocks carry NO ngram env (BAR class,
flag in `Q27_ABSENT_FLAGS` :447). The new "PAIR-LAW WITNESSES — do not delete" clause
is exactly the trap-closure round 1 asked for.

## MAJOR-2 — CLOSED (test_d10_no_memory_move.py:76-82)

Original sentence byte-untouched ("the rework-round flash i4r lane mirrors fn's
110Gi (D12 — same pack, pool and posture)." — identical to the round-1 read;
annotate-never-rewrite honored); the appended dated rider labels it as the rework-round
record, names the owner move (110→120, D32/D33, PIN law ~111 GiB anon) and states the
derivation law (`HELD_MEMORY[i4r] = R.I4R_MEMORY`, current truth flows with the
constant) — all three claims verified against the code below it.

## Round-2 battery (reviewer-run) — all EXACT

| Command | Result |
|---|---|
| `pytest charts/radiance/tests` | **392 passed / 0 failed — EXACT** |
| `bash tests/services/radiance-relocation.sh` | rc 0 |
| `bash tests/notes/radiance-roster.sh` | rc 0 |
| `python3 charts/radiance/tests/receipt_gate.py --commands` | rc 0 |
| `helm template charts/radiance` | rc 0 (render unaffected — comment-only delta) |
| `npx aislop ci --changes` | score 100, **0 errors / 0 warnings** |

## Verdict (round 2)

APPROVED — commit-ready as-is. Standing non-blocking carry-overs (next-touch, unchanged
from round 1): roster class-count riders (MINOR-1); `test_receipt_gate.py` HELD_GIB
fixture cosmetic re-pin (verified inert — display-header consumer only); d10:76
"q27-i4r … 24Gi band" pre-existing clause. Landing (PR/merge) and the PRE-LEG owner
read stay owner-owned per the wave's own records.
