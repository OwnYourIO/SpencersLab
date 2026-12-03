# D27-WAVE — scoped review, round 1 (2026-12-03, solo)

Reviewer: fresh session, no history. Scope: the UNCOMMITTED D27 wave on
`cf-161-chore-update-radiance-1` (worktree = session dir, solo). Owner ruling
DECISIONS **D27** (2026-12-03, human): q27 trio band `24Gi → 40Gi`
(request==limit pair) + `RADIANCE_PREFIX_CACHE_MIB 4096 → 16384` ×3 — option B of
the D26 hold. Dev round landed DATA/FORM, test lane re-pinned the authorities.
Nothing outside `.agents/plans/` was written by this review; every repo file the
review touched was planted and restored (sha256/sha1 verified byte-identical:
`services/gpu/prod/values.yaml` = `a0d05f05ad72…` before, between and after the
three plants).

## Verdict

**CHANGES_REQUESTED** — two MAJORs, both prose, both the same class (a live
instruction that still states the retired byte), both a one-line dated rider each.
No blocker. **The DATA/FORM and validation surfaces are APPROVED and
commit-ready on their own**: the shipped bytes, the derived pins, the teeth and
the whole battery are exact (commands below). Fix MAJOR-1 (and MAJOR-2, or
reclassify it — see its scope note) in one prose-only commit, then the wave is
done. MINORs and NITs do not block.

## 1. The C03 invariance leg → derived-band law — JUDGED SOUND (coverage preserved)

`charts/radiance/tests/test_c03_generic_shell.py:645-669`. Read against the two
fixtures and the table, and plant-proved:

- **Coverage preserved.** `MOVING_LANES` is exactly `{radiance, radiance-q27}`
  (`:63`, both keys present in `Q9_PAIR_TABLE` — no `KeyError` class). The new
  pair of asserts says: render memory == the lane's ruled band from the
  single-source `R.Q9_PAIR_TABLE[key][0]` **for BOTH maps**, and every other
  resources byte (`cpu`, the folded `<POOL>` claim) keeps fixture byte-equality.
  For fn the two asserts *transitively reproduce* the old law byte-for-byte:
  `evidence/pre-move-render-radiance.yaml:102,106` is `110Gi` == the table's
  ruled band. For q27 the fixture keeps `24Gi`
  (`evidence/pre-move-render-radiance-q27.yaml:86,90`) and only the ruled move
  passes — silently-free drift is impossible.
- **Plant (mandated).** q27 shipped pair `40Gi → 32Gi` (values.yaml:2291,2295):
  4 reds — `test_c03_render_holds_the_pinned_invariants[radiance-q27-…]`,
  `test_d10…[radiance-q27-40Gi]`, `test_c144_q27_guaranteed_pair_…`,
  `test_c144_q27_subtree_authors_the_claim_pin_exactly`. Restored, sha verified.
- **Extra plant (mine, not asked):** LIMITS-ONLY drift (`40Gi → 44Gi` at :2295,
  requests left at 40) also reddens all four — so the leg is not
  requests-blind, which was the failure mode the conversion could have had.
- **The one residual, named:** the fixture's own memory bytes are now unchecked
  (memory is popped from both maps before the equality arm). A re-captured or
  hand-edited fixture with a wrong memory byte would pass. Accepted: the capture
  law (`_fixture`'s own message + the C03 docstring) forbids editing or
  re-pointing fixtures, and the render side is the side that ships.
- **Teeth-leg note (NIT-2 below):** `test_c03_invariance_catches_planted_drift`
  still plants claim+probe only — the memory arm's teeth are proven by this
  review's plants, not by a standing leg.

## 2. D10 law integrity — SOUND; exception path is as narrow as it can be

`charts/radiance/tests/test_d10_no_memory_move.py:25-35` (rider), `:60-67`
(derivation), `:78-96` (leg).

- **The rider cites a real owner ruling.** `DECISIONS.md:536-547` — dated
  `2026-12-03`, author `human`, names the three lanes, both byte moves, the
  printed-budget pricing and the ledger consequence. The gate it invokes is
  genuine and pre-existing: D26's landing addendum (`DECISIONS.md:525-533`)
  holds the trio at 4096 and states the raise is "owner-gated on a band ruling,
  a three-byte flip when ruled" — D27 *is* that ruling, dated after it. The
  rider does not self-issue authority.
- **Rider wording is right where it matters:** "the D10 rule bars an *agent*
  moving a memory value"; the pins DERIVE from `Q9_PAIR_TABLE`, and it names the
  pass-on-stale class a 24Gi-demanding leg would now be.
- **Narrow.** There is no exception *branch* in code — the leg applies the same
  derived bar to all seven lanes (`HELD_MEMORY` = 4 table rows +
  `Q27_I4R_MEMORY` + `I4R_MEMORY` + `LONGCTX_MEMORY`). The trio moves because the
  table's only moved rows are the trio's; the three 110Gi-class rows are
  unmoved, verified in the render and by plant.
- **Plant (mandated).** UNRULED lane `radiance 110Gi → 120Gi` (values.yaml:1877,
  1881): reds `test_d10…[radiance-110Gi]` +
  `test_c03…[radiance-gpu-radiance]`, and `radiance-roster.sh` T2 +
  `radiance-relocation.sh` p4 both rc=1. Restored, sha verified. So the
  no-helpful-re-pin teeth still bite every unruly byte at three independent
  authorities (values-derived pin, render fixture leg, two embedded guard
  tables).

## 3. The schedule-blocked ledger — mutually consistent; 134 retirement honest

Statement sites (12 for the `~140` rounding + the 4+2+3+2 tables): the 17 dated
`cf-161 D27` brackets in values.yaml at `1636, 1780, 1833, 2014, 2133, 2201,
2279, 2485, 2565, 2582, 2602, 2644, 2673, 2748, 2764, 2821, 2848` (the ONE full
statement is `2201-2219`); NOTES.txt `90-98` + `235-243`; roster note rows
`:71,73,74` + rider `:174-181`; testlib `:479-483`, `:488-497`,
`Q9_PAIR_TABLE:498-506`; `tests/notes/radiance-roster.sh:92-95,150-156,285-286`.

- Arithmetic checks out everywhere: `110 + 40 = 150` blocks; trio-pair row
  `40 + 40 + ~25 ≈ 105` stays RAM-feasible and stays claim-blocked (`2 + 2 > 2`);
  spans-pool rows `110 + 24 + ~25 ≈ 159 → 110 + 40 + ~25 ≈ 175` (NO either way);
  **no polarity flips** anywhere. `150 > 137.5 > …` holds against every candidate
  allocatable figure the repo carries, so no statement depends on the rounding
  (MINOR-1 is about the label, not the verdict).
- Consistent with D30/D10/Q9: the print stays the adjudicator (D28(6)/D30), the
  pair stays EQUAL (Guaranteed), cpu and both claim bytes are byte-unchanged
  (verified in the render), and the resting-at-0 / deliberate-scale-up discipline
  is re-labelled as schedule-load-bearing — which is exactly what a
  requests-sum-vs-allocatable block means for the scheduler.
- **134 retirement is honest, grep spot-checked by me:** `grep -rn
  FLASH_Q27_COBOOT_SUM_GIB` over the repo returns **one** hit — its own
  definition (`radiance_testlib.py:497`). Zero consumers, so no leg lost coverage;
  the pair tables pin the two inputs and the verdict rides dated prose. The interlock
  that keeps the era row un-erasable also holds: `radiance-roster.sh:285-286`
  still fails if the roster note loses `"134"`, and the note keeps it.

## 4. Ledger arithmetic + the supersession-by-bracket reading — ACCEPT

- **Arithmetic verifies against the wave's own upstream ledger.** `16` (tier) `+
  11.25` (slot store) `+ 1–5` (base) `= 28.25–32.25 ≈ "28-32"`; slack
  `40 − 32 ≈ 8` ✓. The `11.25` is not invented: values.yaml:2237 (pre-D27) books
  the same `80 slots × 144 MiB = 11.25 GiB`, and the trio authors no seqs, so the
  fallback 8 keeps the 80-slot count ✓. The `⅛-host-RAM` cap `~17.98 GiB` =
  `143.81 / 8` (node figure at values.yaml:3086, DECISIONS D26) ✓ and is a
  ceiling, not a draw — at 80 slots it is not binding; even worst case
  (`16 + 17.98 + base ≤ 5 ≤ 38.98`) still lands inside 40, which is worth one
  clause next band, not now.
- **Annotate-never-rewrite holds at every moved byte:** 17 dated `cf-161 D27`
  brackets in values.yaml, 3 in NOTES.txt, 4 in the roster note; the D26 HOLD
  records are byte-intact with their closure bracket immediately after (e.g.
  values.yaml:2187-2219, NOTES.txt:215-243, roster:71).
- **Deviation #1 (supersession-by-dated-bracket) — ACCEPTED.** Reasons:
  (a) `DECISIONS.md` is append-only by contract, so the alternative to bracketing
  is destroying the dated record of the gate the owner actually ruled through;
  (b) the bracket is the fleet's established idiom, already used by D21, C02,
  C04, D26 and the seqs-20 riders, and this round's D26 review certified it
  (`REVIEW-D26WAVE-R2…` §1); (c) every site whose *byte* moved carries its own
  dated bracket at the site — the deviation is not a blanket "era!" over unmoved
  prose. The reading fails only where a **live instruction** keeps the old value
  with no bracket anywhere near it — which is exactly MAJOR-1/MAJOR-2. So: the
  law's reading is accepted; its enforcement must extend one file further.
- **Roster CELLS moved (non-append-only file) — ACCEPTED.** The roster table is
  machine-diffed against the shipped values (`radiance-roster.sh` T2), so keeping
  `24Gi` cells would have been a red guard or a lie; the pre-D27 parentheticals
  survive as labeled "Pre-D27 record" text inside the same cells.

## 5. Battery — re-run solo, all exact (`export PATH=$HOME/.local/bin:$PATH`)

| Command | Result |
|---|---|
| `pytest charts/radiance/tests -q` | **391 passed / 0 failed** (29.3 s) |
| `pytest charts/llama-swap/tests -q` | **521 passed / 9 skipped** (34.0 s) |
| `receipt_gate.py --commands` | rc **0** |
| `receipt_gate.py --gate` | rc **1**, exactly **7** refusals (seven lanes, absence-not-a-pass) |
| `radiance-roster.sh` | rc 0, **5 ok** |
| `radiance-relocation.sh` | rc 0, **8 ok** |
| `radiance-q27-boot.sh` | rc 0, **6 ok** |
| `radiance-runbook.sh` | rc 0, 5 ok |
| `radiance-host-tuning.sh` | rc 0, 4 ok |
| `radiance-tp2.sh` | rc 0, **3 ok** |
| `amd-gpu-naming.sh` | rc 0, pass |
| `tests/pipeline-models/surface.sh` (bare M1–M7) | rc 0, **9 ok** |
| `surface.sh M9` | rc 0, seven trios / 21 rows |
| `helm lint charts/radiance` / `charts/llama-swap` | 0 failed each |
| `helm template` (chart defaults, both charts) | rc 0; **0** `OVERRIDE_*` bytes |
| `charts/base` over `services/gpu/prod/values.yaml` | rc 0, 94 docs, **0** `kind: Application`, seven radiance appNames in the `charts:` map |
| `npx rulesync generate --check` | "All files are up to date" (no-op) |
| `npx aislop ci --changes` | **score 100**, 0 errors / 0 warnings / 0 fixable, 163 files |

- **Seven vectors, extracted by this review** (per-lane `helm template` extract +
  `R.lane_composition`, i.e. the shipped compose FORM executed on the rendered
  env): pairs and tier bytes —
  `radiance 110/110 mib=16384 ttl=0 seqs=8 tp=2`;
  `radiance-q27 40/40 mib=16384 ttl=0 seqs=8 tp=1 W7900=1`;
  `radiance-flash-tp1 110/110 mib=ABSENT ttl=0 tp=1 W7900=1`;
  `radiance-q27-tp2 40/40 mib=16384 ttl=0 tp=2 R9700=2`;
  `radiance-q27-i4r 40/40 mib=16384 ttl=0 tp=2 R9700=2`;
  `radiance-i4r 110/110 mib=16384 ttl=0 seqs=20`;
  `radiance-long-context 110/110 mib=16384 ttl=0 mml=524288`.
  All three q27 pairs are `40Gi/40Gi` EQUAL, cpu `8/8` unchanged, claims
  unchanged (W7900 `"1"` / R9700 `"2"`), replicas fn 1 / six resting at 0.
- **q27-boot witness re-pin independently proven:** the note's fenced block
  parsed and compared to the live composed `radiance.yaml` for the q27 lane →
  **dict-equal**, `prefix-cache-mib: 16384` with `prefix-cache-ttl: 0` still
  LAST, and the `exec radiance --config /tmp/radiance.yaml` line present. (The
  block is hand-maintained by design — T2's canon covers only the single
  `--config` argument, R2-proven; my mib plant `16384→4096` in values left
  `radiance-q27-boot.sh` at rc 0, which re-confirms that limit.)
- **receipt_gate ITEMS diff = data rows only, re-proved:** AST-parse of
  `HEAD:` vs worktree — 11 rows both sides, exactly one field differs: row 4,
  field index 3 (the description). Fields 0–2 (index, `PIN_OK`,
  `PIN_FAIL PIN_MISSING`) byte-identical; the whole-file string-constant
  symmetric difference is exactly that one old/new pair, so every regex and code
  needle is untouched.

## 6. Byte-scope — clean, with the count restated

`git diff --numstat HEAD` = **16 files**, all declared, nothing stray:

- **DATA/FORM (4):** `services/gpu/prod/values.yaml` (113/16),
  `charts/radiance/templates/NOTES.txt` (18/0, pure appends),
  `.agents/notes/radiance-multi-instance-roster.md` (11/3),
  `.agents/notes/radiance-q27-boot.md` (6/1).
- **Validation (9):** `radiance_testlib.py` (39/12), `receipt_gate.py` (1/1),
  `test_c03_generic_shell.py` (23/3), `test_d10_no_memory_move.py` (13/1),
  `test_q27_lane.py` (9/8), `test_resting_lanes.py` (2/1),
  `test_rope_channel.py` (14/7), `tests/notes/radiance-roster.sh` (11/5),
  `tests/services/radiance-relocation.sh` (6/3).
- **Pipeline records (3):** `DECISIONS.md` (12/0), `FRICTION.md` (11/0),
  `STATE.json` (13/0) — coord-owned, append-only. The handoff's "5 dev" is these
  4 + `DECISIONS.md`; the split is worth stating exactly in the commit note.
- **Relocation guard re-pin = 3 cells + rider, verified:** numstat 6/3 — the
  three `mem:` cells (`radiance-q27`, `-q27-tp2`, `-q27-i4r`) plus a 4-line dated
  rider; TP/claim/replicas/pack/lfs columns and all p1–p8 logic untouched. Both
  cells' drift bites (plant: rc 1 at p4). Sanctioned: the guard's rc-0 mandate
  makes the re-pin mandatory, and FRICTION records it.

---

## Findings

### MAJOR-1 — `radiance-q27-boot.md` Step 3/4 receipt list still states 24Gi/4096 as LIVE expectations (touched file, un-annotated)

The wave annotated this note's T2 witness and caption but left the operator's
boot-receipt steps pricing the pre-D27 era. Sites, all in a file the wave
modified, none machine-guarded (§5 note):

- `:336-343` — "**The `pinned by this process` line against the 24 Gi pair.** …
  at 24 that means printed pinned should stay at or under ~20 GiB … the
  16–20 GiB figure … already CONTAINS the 11.25 GiB slot store and the **4 GiB
  host tier**". Post-D27: limit 40 ⇒ the R19-Q3 bar is `≤ ~36`, the cgroup-TOTAL
  band is the printed 28–32, the tier is 16 GiB. This is the receipt the
  `PIN_OK` gate item reads (`receipt_gate.py:169`), so the console and the gate
  now disagree.
- `:349-357` — item 5: "The prefix-cache warning … is EXPECTED and benign:
  `--prefix-cache-mib 4096` sits below one 200K fp8 conversation". The ruling's
  own claim is that this warning **retires** at 16 GiB (values.yaml:2133-2137,
  testlib `Q27_PROFILE:416-423`) — the console tells the owner to expect a print
  that will not appear, and names the retired byte.
- `:369-370` and `:378` — "Expect the claim … and the **24Gi** request==limit
  pair" / "beside the unchanged 24Gi request==limit".
- `:403` — "If any print contradicts `262144` or `24`: report it" (live
  instruction; the digits are now `262144` and `40`).
- `:433` — "`--prefix-cache-mib 4096` subtracts NOTHING from the above" (the
  "subtracts NOTHING" law is unchanged; the byte is not).

*Why it matters:* this is the deploy console for the exact act D27 makes
load-bearing (the deliberate q27 scale-up), and nothing in the suite watches
these lines — drift here is silent by construction.
*Fix:* five one-line dated riders (`[2026-12-03 cf-161 D27: …]`), no rewriting:
item 3 → limit 40 / bar ≤ ~36 / band 28–32 / tier 16; item 5 → warning retires
at 16 GiB, the D57 host-tier law unchanged; item 6 → pair is `40Gi`; `:403` →
`262144` and `40`; `:433` → byte is 16384.

### MAJOR-2 — the ruling did not reach the q27 scale-up console (`radiance-on-target-acceptance.md:1170-1172`) — scope call for coord

"The held values are OQ-F (110, …) and **OQ-G (24Gi, the q27-class pair; the q27
lane's own 24Gi is the cf-144 P05 pin)**; an UP move happens ONLY by a fresh
owner ruling" — present tense, immediately above the OWNER-EXECUTED
scale-up/log-capture step, and the file is outside the wave's declared scope.
The fresh owner ruling D27 *is* now that authority, and the value the print is
pinned against is 40Gi, with the 110 + 40 co-boot block directly relevant at
that step. *Fix:* one dated rider + a pointer to the q27 lane's D27 bracket.
*Scope note:* if coord prefers, this is a legitimate owner-queued follow-up
rather than a D27 leg — but it must be tracked, because it is the second-most
likely place an owner reads a stale band.

### MINOR-1 — the new `~140 GiB node allocatable` label vs the suite's constant

Twelve sites (`values.yaml` ×4, roster ×2, `radiance_testlib.py` ×3,
`radiance-roster.sh` ×2, `NOTES.txt` ×1) round the allocatable to `~140`, while
the repo's authority is `PREMISE_ALLOCATABLE_GIB = "137.5"` /
`PREMISE_TOTAL_GIB = "139.7"` (testlib:483-484) and the node's real figure is
143.81 GiB (values.yaml:3086, D26). `values.yaml:2216-2218` mixes both bases in
one sentence ("150 against the ~140 GiB node allocatable … the 24Gi pair fit
marginally: 134 <= 137.5"). The verdict is unaffected at any of the three
figures. *Fix:* one dated clause at the ONE statement (values.yaml:2216) naming
the constant — "the Q9 premise's 137.5 GiB allocatable-class (premise total
139.7; node prints 143.81); `~140` is the same figure rounded".

### MINOR-2 — asymmetric rider on a cross-lane "trio is 24Gi" reason clause

`values.yaml:3126-3127` (inside radiance-i4r's D26 bracket): "4096 -> 16384 on
the 110Gi-class flash lanes (**the q27 trio's 24Gi band carries its own
reason**)". The fn-lane twin of this exact parenthetical got a D27 rider
(`:1778-1781`: "superseded the same day, the trio moved to 40Gi/16384"); this
one did not, and it reads as a live *justification* for a byte the ruling just
moved. *Fix:* copy the fn rider.

### NIT-1 — "option B" is never lettered

Six sites say "option B of the D26 hold" (DECISIONS:536 + values ×5); `option A`
appears nowhere. The two branches exist only as prose in the q27 lane's D26
bracket (values.yaml:2194-2200: band move vs "rules this tier accept-and-record
at 4096"). *Fix:* one parenthetical in DECISIONS D27 naming both.

### NIT-2 — memory arm has no standing tooth; band indexed from `requests` only

`test_c03_invariance_catches_planted_drift` plants image-retired/claim/probe, not
memory — the new band law's teeth live only in this review's plants (both proved).
And `ruled_mem = R.Q9_PAIR_TABLE[key][0]` is applied to `requests` and `limits`
alike, silently assuming the Guaranteed equality (correct; limits-only drift
still reddens). If the leg is ever touched again: plant a memory arm and index
`[0]`/`[1]` per map. No change now.

### NIT-3 — `FLASH_Q27_COBOOT_SUM_GIB = "150"` is a derived sum with zero consumers

grep-verified (one hit: its own definition). Honest as a dated ledger row and the
wave says so plainly, but a stored sum can drift from its inputs at the next pair
move while nothing recomputes it. Consider deriving it from the pair table, or
retiring the constant with the prose that already carries the fact.

### Deferred (out of scope, not part of the verdict)

- `radiance-on-target-acceptance.md:1176/1182/1202` run
  `kubectl … deploy/gpu-ai-radiance-q27` — a pre-cf-160-C02 release name (the
  release is `gpu-radiance-q27`); the command would fail as written. Pre-existing,
  unrelated to D27.
- `.agents/notes/radiance-second-gpu-tp2.md:269/277/406/417` and
  `radiance-on-target-acceptance.md:740/793/844` keep 4096-era fn recipe bytes;
  all are labeled dated records — no action.
- `charts/radiance/tests/.pytest_cache/` still names pre-move parametrisations —
  gitignored build artifact, not a repo surface.

## Commands run

`pytest charts/radiance/tests -q` ⇒ 391P/0F · `pytest charts/llama-swap/tests -q`
⇒ 521P/9S · `receipt_gate.py --commands` ⇒ rc 0 · `--gate` ⇒ rc 1 / 7 refusals ·
`radiance-roster.sh` ⇒ 0 · `radiance-relocation.sh` ⇒ 0 · `radiance-q27-boot.sh`
⇒ 0 · `radiance-runbook.sh` ⇒ 0 · `radiance-host-tuning.sh` ⇒ 0 ·
`radiance-tp2.sh` ⇒ 0 · `amd-gpu-naming.sh` ⇒ 0 · `surface.sh` ⇒ 9 ok ·
`surface.sh M9` ⇒ 0 · `helm lint charts/radiance|charts/llama-swap` ⇒ 0 failed ·
`helm template` (defaults ×2, seven per-lane extracts, `charts/base` over the gpu
values) ⇒ rc 0, no `OVERRIDE_*` · `rulesync generate --check` ⇒ no-op ·
`aislop ci --changes` ⇒ 100, 0/0/0 · plants: q27 pair 40→32 ⇒ 4 reds · q27
limits-only 40→44 ⇒ 4 reds · fn pair 110→120 ⇒ 2 reds + roster T2 + relocation
p4 · q27 mib 16384→4096 ⇒ 5 reds · all restored (sha verified) ·
`grep -rn FLASH_Q27_COBOOT_SUM_GIB` ⇒ 1 hit (definition) · ITEMS diff via AST
row/field compare ⇒ data row only.
