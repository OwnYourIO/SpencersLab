# D36-WAVE Review — Round 1 (2026-12-05) — VERDICT: APPROVED

Reviewer: fresh session (ses_db6d7c155ffesx18kIBt4FJB1L), no run history. Scope: the
UNCOMMITTED D36-WAVE tree at base `f9b6e1a8b` (dev DATA/FORM + test-lane authorities;
coordinator plan records read as authority, not reviewed for verdict). Judge of the
shape: DECISIONS.md "## D36" (scout findings + OWNER CHOICE D36-A band 120) +
EXPLORE.md §D36 gate math. No code or validation file was edited by this review; the
only file written is this one.

## 0. Machine shape — verified, EXACT

Render comparison worktree vs `git archive f9b6e1a8b` (base archive re-used with the
worktree's vendored `charts/` dep tarballs copied in — no Chart.yaml/Chart.lock is
touched by the wave, proven via `git diff --name-only`; per-lane renders use the CI
extract+`helm template gpu-<lane>` pattern of `.github/workflows/radiance-render-tests.yaml`):

- `gpu-radiance-long-context.yaml` — delta EXACTLY 3 lines: `ngram-placement disk ->
  ram` (1), `memory: 110Gi -> 120Gi` (requests), `memory: 110Gi -> 120Gi` (limits).
  Pair stays EQUAL (Guaranteed).
- `gpu-radiance.yaml`, `gpu-radiance-q27.yaml`, `gpu-radiance-flash-tp1.yaml`,
  `gpu-radiance-q27-tp2.yaml`, `gpu-radiance-q27-i4r.yaml`, `gpu-radiance-i4r.yaml`,
  `chart-defaults.yaml`, `llama-swap.yaml` — ALL BYTE-IDENTICAL. Six siblings +
  chart defaults + llama-swap: zero drift. Host pool 24576 and prefix tier 16384
  render unchanged in every lane (no byte move anywhere; whole-diff grep for
  `24576|43000|16384` outside comment prose = zero).
- Umbrella `helm template charts/base -f services/gpu/prod/values.yaml` rc 0,
  51425 lines BOTH states, delta = EXACTLY the one lc valuesObject line carrying
  the ngram byte + pair ×2 + the `guaranteedMemoryGi: 110 -> 120` umbrella scalar.

## 1. Battery — re-run by this reviewer, EXACT

All from the repo root with `export PATH=$HOME/.local/bin:$PATH`:

| Command | Result |
|---|---|
| `helm lint charts/radiance` / `helm lint charts/llama-swap` | rc 0 / rc 0 |
| `helm template radiance charts/radiance --set domain=spencerslab.com --set clusterName=gpu` | rc 0 |
| `helm template llama-swap charts/llama-swap …` | rc 0 |
| umbrella (`charts/base -f services/gpu/prod/values.yaml`) | rc 0, no `OVERRIDE_*` in output |
| `pytest charts/radiance/tests -q` | **392 passed** / 0F — EXACT, zero count move |
| `pytest charts/llama-swap/tests -q` | **521 passed, 9 skipped** — EXACT |
| `receipt_gate.py --commands` | rc 0 |
| `receipt_gate.py --gate` | rc 1, EXACTLY 7 per-lane refusals (absence-is-not-a-pass block never run — correct shape) |
| `tests/services/radiance-relocation.sh` | rc 0 (8 ok) |
| `tests/notes/radiance-roster.sh` | rc 0 (5 ok) |
| `tests/notes/radiance-runbook.sh` | rc 0 (5 ok) |
| `tests/notes/radiance-host-tuning.sh` | rc 0 (4 ok) |
| `tests/notes/radiance-q27-boot.sh` | rc 0 (6 ok) |
| `tests/notes/radiance-tp2.sh` | rc 0 (3 ok) |
| `tests/pipeline-models/surface.sh` (bare) | rc 0 (9 ok) |
| `tests/pipeline-models/surface.sh M9` | rc 0 (1 ok) |
| `npx aislop ci --changes` | **0 errors / 0 warnings** |

QUOTED, NOT COUNTED (pre-existing red): `bash tests/notes/cf160-pointers.sh` rc 1 —
re-run by this reviewer on a detached temp worktree at `f9b6e1a8b` (raw git-archive
cannot host it — the guard needs a git context; the temp worktree was removed after):
BASE itself fails identically — `grep: .agents/loops/pipeline-dispatch.md: No such file
or directory` → `FAIL: p3 (C05 AC5): the dispatch literal moved …`. The subject was
deleted by cf-140 BEFORE base, and the wave touches neither the guard nor
`.agents/loops/` (git-diff-verified). Deferred[] row, unchanged status.

## 2. Expected shape — item-by-item, all present

**values.yaml (lc lane ONLY for data):** `RADIANCE_NGRAM_PLACEMENT disk -> ram` with
the D36 bracket naming CHOICE-not-mandate + the boot math (`~93.8 = 25.19 + 16.00 +
4.40 + 0.50 + 47.68`, store = keeps 9 / per-seq 10 / 40 slots) + two-ram `RAD_E_INVAL`
law (:3694-3712); pair `120Gi == 120Gi` with the CHOICE bracket (slack 16.2 at 110,
break-evens 15/24, host pool + tier UNTOUCHED recited) (:3735-3760);
`guaranteedMemoryGi: 120` with its CHOICE bracket (:3503-3508); the U-39 boot-order
bracket at the lane's `replicas: 1` (:3548-3560, gate wants ~94.3, owner takes i4r
DOWN + `MemAvailable >~ 100` first, ONE CrashLoop cycle otherwise). Co-boot-law
corrections summing WITH the 22.60 co-tenants vs the exact 172.65 allocatable, sole
schedulable pair = one 120-class + one 40-class on a DRAINED node (160 ≤ 172.65):
three sites in values (fn :1899, q27 :2307, flash-tp1 :2595) + five more in the other
dev files (see below) — eight dev sites total, matching the DEV handoff's "EIGHT
sites". Every arithmetic sum re-computed by this reviewer: 182.60 = 120+40+22.60 >
172.65 ✓; 172.60 = 110+40+22.60 (0.05 margin, NO in practice per §D36 Q3) ✓;
188.6 = 2×94.3 > 172.65 ✓.

**NOTES.txt:** lc boot row gained the D36 rider (120+ram, first ram boot at the
default boot, boot figures labeled arithmetic-off-the-i4r-print, boot print
adjudicates); MEMORY MATH repriced for ONE 110-class + TWO 120-class with all three
TP2 pairs re-summed and the two-ram private-copy closure written in; the schedule
block carries the co-boot-law correction with 182.60 vs 172.65 and the ~171-slip
named. ZERO served-id literals added (grep-proven on the added lines).

**Roster note:** lc band cell `120Gi / 120Gi` with the full CHOICE + boot-math +
two-ram rider; q27 row carries its own co-boot correction inside the cell; the
MEMORY-MATH/schedule block gained the two-part rider (correction + re-price, "closed
a second time by the engine itself"); the epoch-B ledger rider at :232+ carries the
correction; the `~171` slip is fixed in every new bracket (181035592Ki exactly).

**Acceptance console:** Step 0 six-point RAM boot rider re-authored (keeps 9 /
per-seq 10 / 40 slots correction in place, the locked-memory load line, `pinned
~93.8`, `cgroup memory 120.00 GiB` band receipt, M-vs-bar-4 point) + the PRE-LEG
swap ("no subject / stays open until an owner i4r scale-up" closed as pre-D36
record — this lane IS the subject) + the U-39 ORDER leg with the refusal string
quoted; swap cell rider (120Gi cgroup, law unchanged); Step 12 carries the co-boot
correction as the step's operating rule.

**Tests (8 files):** `LONGCTX_MEMORY = "120Gi"` CHOICE bracket (:1065+); NEW
`LONGCTX_NGRAM_PLACEMENT = "ram"` with the mirror-the-i4r-pattern block;
`longctx_profile()` + `"--ngram-placement"` leaf, refusal class sixth -> seventh
with the D33-i4r wording precedent followed; `FLASH_PAIR_LAW[("radiance", LONGCTX)]`
value_leaves `+ ngram-placement`, `authored 6` (count law 4+1+1 stated), `fifth_plant`
RE-FORGED to `(RADIANCE_HOST_POOL_MIB, "43000")` — this reviewer verified 43000 is
`radiance-flash-tp1`'s REAL authored pool byte (`services/gpu/prod/values.yaml:2551`)
and that HOST_POOL_MIB sits strictly outside `value_leaves` and `added_leaves` (both
fn and lc compose 24576, so the pair declares no pool leaf; ctx was correctly
rejected as declared; the U-40 rationale rides the row). d10 carries the "OWNED BAND
MOVE RIDES THE SAME PATH AGAIN" D36 rider (CHOICE naming) + the HELD_MEMORY era
rider (dict DERIVES from `R.LONGCTX_MEMORY`, D33 precedent shape). receipt_gate:
LANES lc comment rider, ITEMS[4] census `+ radiance-long-context 120Gi` (brackets
balanced), lc spec row `|120|` + the D36 import-cross-check bracket; the import
cross-check itself is UNTOUCHED law — this reviewer read the assertions:
`_HELD_BAND[LONGCTX] = int(LONGCTX_MEMORY[:-2])` + per-row `int(_held) ==
_HELD_BAND[_name]` + membership guard: a one-sided band drift dies at import
(rc 1, names the row). **test_receipt_gate AC7 leg: the REPAIR is genuine and a
net-strengthening** — the old `"|110|"/"|24|"` filter selected only 3 of 7 spec
lines at base (q27 trio rode |40| since D27, i4r |120| since D33) making the
"fleet census" a starved-subset pass-on-stale, and at tip it would have selected 2
lines with ZERO 524288s (simulated: red). The new code parses EVERY
`name|held|id|ctx` line, guards EXACTLY 7 lines, and counts the family figure 6×
+ 524288 EXACTLY once — matching the leg docstring that was ALWAYS claimed (docstring
byte-untouched, law honored; strictly more coverage than before). resting lanes:
D29 boot-shape D36 rider (>= 110 bar DERIVES; co-tenant correction; testlib rider
named as ledger home) + the pair-leg error prose gained lc-at-120. relocation.sh +
roster.sh: lc cells 120Gi with dated riders, comparison logic byte-identical, the
Q9_PAIRS array and sed teeth untouched (p4 tooth stays fn-scoped — verified first
`memory: "110Gi"` hit is fn's block). Epoch-B ledger riders landed in the test
domain too (testlib Q9-header correction + FLASH_Q27_COBOOT_SUM rider, roster.sh
guard-header correction).

## 3. LAWS audit

- **Dates:** ZERO `2026-12-06` outside `.agents/plans/` (file-level grep) and zero
  in ADDED lines (the only 12-06 stamps in the diff are EXPLORE.md §D36 live-read
  timestamps — fact-time stamps of the scout's 01:22Z reads in the plan record, the
  sanctioned home; the 3× `2026-12-03` hits are D27-era cites inside new dated
  brackets). All 49 added rider stamps are `2026-12-05`. MINOR-1 law honored.
- **Annotate-never-rewrite:** every superseded era survives inside a dated bracket
  ("The 150 > ~140 row above stands", "110-class sentences … are era record",
  "12-era and 20-era wording … stands as dated record", the D12 mirror sentences
  kept with riders). No rewrites found in the diff.
- **Bracket parity (comment-wave law):** this reviewer ran the dated-rider balance
  scan over all 12 wave files — the wave's OWN riders are ALL closed (zero new
  unclosed). The 7 unclosed dated riders the scan reports (NOTES.txt:334,
  radiance_testlib.py:1022, test_i4r_acceptance.py:170/175/258,
  test_receipt_gate.py:739, test_resting_lanes.py:248) are content-verified
  PRE-EXISTING at base (identical bracket sites; three merely shifted +24/+26/+9
  lines by insertions above them). See NIT-1.
- **Counts:** 392/521+9 EXACT (no test added or removed; the AC7 leg repaired
  in place).
- **No main-touching content** anywhere in the diff; no secrets; no generated-surface
  edits.

## 4. Findings (severity order)

**MINOR-1 — `.agents/notes/radiance-on-target-acceptance.md:367` (swap cell) —
class-count wording.** The D36 rider concludes "so both 110+-class lanes now ride a
120Gi cgroup". As a class statement this is false: `radiance` (110Gi) and
`radiance-flash-tp1` (110Gi) are also 110+-class and ride 110Gi. In context the two
adjacent brackets have just named i4r and long-context, so "both" reads as an
ellipsis of those two and no verdict anywhere flips — which is why this is MINOR,
not the D35 MAJOR count class (there, the sentences carried no antecedent and
self-contradicted five sites). Operator-facing page; one-char-cheap fix: "so both
RAM-placement lanes (i4r, long-context) now ride a 120Gi cgroup". Non-blocking.

**MINOR-2 — plan record contradicts the tree (STATE.json D36-WAVE DEV handoff).**
The ledger sentence "fn-lane U-39 sentence (two ram lanes never co-boot,
RAD_E_INVAL)" describes a site that does not exist: the fn lane received ONLY the
co-boot-law correction bracket (:1899-1908); the U-39 sentence lives at the LONG-
CONTEXT lane (:3548-3560, referenced :3746 and console :339) and the two-ram
RAD_E_INVAL law lives in the lc ngram bracket (:3707-3712), NOTES MEMORY MATH
(:218-223), roster lc row + rider, and testlib :991+/:1090+. The TREE is correct —
D36's authority records U-39 as the i4r→lc boot-order owner leg on the lane that
boots, and the two-ram law is recorded at every truth site the authority names;
only the STATE gloss mislabels the lane. Fix is coordinator-owned (a dated ledger
annotation in STATE.json); no tree change. Recorded per the launch rule (a stale
plan record is a finding only when it contradicts the tree — this one does, about
placement only). Non-blocking.

**NIT-1 — carried unclosed-rider class (rides the next touch, one char each).**
The 7 base-carryover unclosed dated riders listed in §3 are the D35-banked "~10
one-char closes ride the next test-lane touch". This wave's test lane reported
"bracket parity PASS 8 files" — true for the wave's own additions (re-verified),
but the carryovers were not closed on this touch as banked. Comment-only, zero
behavior/test effect, byte-pre-existing. Carried explicitly to the next touch
(NOTES.txt:334 and the two testlib/test_receipt_gate sites are the D35 ladder/
I4R_MAX_NUM_SEQS/shortfall-leg brackets; the three test_i4r_acceptance sites are
the nested-rider class where D34/D35 riders opened inside an unclosed D33 bracket).

## 5. Deferred (out of verdict)

- The NOTES.txt:83 lc boot line is now a stack of three append-only dated brackets
  on one line — a reflow candidate whenever NOTES is next restructured; no action.
- The roster says the i4r+lc pair "is closed a second time by the engine itself"
  while NOTES says "closes a third time" — each is internally consistent with what
  it counts (roster: claims, engine; NOTES: RAM-sum, claims, engine). Not a defect;
  recorded so a later reader does not grade it one.
- cf160-pointers p3 stays the deferred[] owner-row (subject deleted by cf-140),
  machine-confirmed at base this round.

## 6. Reviewer-side process notes (reproducibility)

- Base renders: `git archive f9b6e1a8b` + worktree `charts/*/charts/` dep tarballs
  copied in (untracked deps; no Chart/lock moved in the wave).
- cf160-pointers at base: detached temp worktree at f9b6e1a8b (git-archive alone
  can't host the guard — it resolves its repo root through git); removed after.
- No plant was run this round (the test lane's four teeth are current and their
  claims are consistent with the shipped authorities read here; the reviewer
  re-proved the two law-bearing ones statically instead: the AC7 filter starvation
  by simulation, and the import cross-check by reading the assertions).

## 7. Verdict

**APPROVED.** The machine shape is exactly the owner's D36-A ruling (env ram +
pair 120==120 + mirror, pool/tier untouched, everything else the same-lane riders),
the six co-boot corrections (eight dev sites + three test-domain ledger riders) all
carry the scout's corrected arithmetic against the measured 172.65/22.60, the AC7
repair strengthens rather than weakens the leg, the laws hold, and the full battery
is EXACT green with the one pre-existing quoted red. MINOR-1/MINOR-2/NIT-1 are
non-blocking; MINOR-2 and NIT-1 route to the coordinator ledger and the next test
touch respectively.
