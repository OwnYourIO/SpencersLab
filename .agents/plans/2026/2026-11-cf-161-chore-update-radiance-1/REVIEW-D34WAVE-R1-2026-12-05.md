# REVIEW D34-WAVE — Round 1 (2026-12-05, fresh session)

**Verdict: CHANGES_REQUESTED** — two MAJORs, both the same class and both in ONE file:
`charts/radiance/tests/test_receipt_gate.py` carries two sites that still state the
seqs-20 era as LIVE fact after the wave retired the env (the file's other four sites
were correctly given dated riders). Zero behavioral defect: the full battery re-ran
EXACT green in this review, the seven-lane HEAD-vs-worktree render diff is EXACTLY the
two-line i4r seqs env pair, and both majors are one-line annotate-never-rewrite riders
of the shape this ticket already used twice (D33-R1 MAJOR-1/MAJOR-2). Route: **TEST
lane** (reviewer edits neither code nor validations).

Base: `ebd0e450c`; ALL wave changes uncommitted on the tree (reviewed as `git diff` +
`git status`; no untracked implementation files — the only untracked file is this
record). Wave file set (11 modified): `services/gpu/prod/values.yaml`,
`charts/radiance/templates/NOTES.txt`, `radiance_testlib.py`, `receipt_gate.py`,
`test_i4r_acceptance.py`, `test_receipt_gate.py`, the two radiance notes, and the five
plan-folder files. `charts/radiance/values.yaml` (the FORM), `charts/llama-swap/**` and
all of `tests/**` are byte-untouched.

## Validation battery (reviewer-run, `PATH=$HOME/.local/bin:$PATH`) — all EXACT

| Command | Result |
|---|---|
| `helm lint charts/radiance` | rc 0 |
| `helm template radiance charts/radiance --set domain=… --set clusterName=gpu` | rc 0, zero `OVERRIDE_*` bytes |
| `helm lint charts/llama-swap` / `helm template llama-swap charts/llama-swap` | rc 0 / rc 0, zero `OVERRIDE_*` bytes |
| `helm template charts/base -f services/gpu/prod/values.yaml …` (umbrella) | rc 0 (51,425 lines) |
| `pytest charts/radiance/tests -q` | **392 passed / 0 failed — EXACT** |
| `pytest charts/llama-swap/tests -q` | **521 passed / 9 skipped — EXACT** |
| `receipt_gate.py --commands` | rc 0 |
| `receipt_gate.py --gate` | rc 1, **exactly 7 refusals** (per-lane no-log — designed shape, receipts never run) |
| guards relocation (8 ok) / roster (5) / runbook (5) / host-tuning (4) / q27-boot (6) / tp2 (3) / amd-gpu-naming (5) | **all rc 0** — none reads seqs; `tests/**` is zero-diff in the range, so every comparison leg is byte-identical to HEAD |
| `tests/pipeline-models/surface.sh` (bare) | rc 0, 9 ok |
| `tests/pipeline-models/surface.sh M9` | rc 0 (seven-trio ladder intact; seqs-blind confirmed) |
| `npx aislop ci --changes` | rc 0, **0 errors / 0 warnings** (163 files) |

## Seven-lane render diff vs HEAD (`git archive ebd0e450c` tree, same helm, per-lane
block extraction → `helm template gpu-<lane> charts/radiance -f <block>`)

| lane | HEAD==WT | mem | ngram | tier | pool | seqs env | env entries |
|---|---|---|---|---|---|---|---|
| radiance | **YES** | 110/110 | disk | 16384 | 24576 | ABSENT | 15 |
| radiance-q27 | **YES** | 40/40 | ABSENT | 16384 | ABSENT | ABSENT | 7 |
| radiance-flash-tp1 | **YES** | 110/110 | disk | ABSENT | 43000 | ABSENT | 14 |
| radiance-q27-tp2 | **YES** | 40/40 | ABSENT | 16384 | ABSENT | ABSENT | 8 |
| radiance-q27-i4r | **YES** | 40/40 | ABSENT | 16384 | ABSENT | ABSENT | 8 |
| radiance-i4r | **NO (ruled)** | 120/120 | ram | 16384 | 24576 | **ABSENT** | **15** |
| radiance-long-context | **YES** | 110/110 | disk | 16384 | 24576 | ABSENT | 16 |

The i4r delta is **exactly two lines** — `- name: RADIANCE_MAX_NUM_SEQS` /
`value: "20"` — nothing else in ANY lane's render changes. Six siblings byte-identical.

**Fallback witness (the wave's central correctness claim):** every lane's render carries
`printf "    max-num-seqs: ${RADIANCE_MAX_NUM_SEQS:-8}\n"` (`charts/radiance/values.yaml:363`,
untouched), and NO lane renders a `RADIANCE_MAX_NUM_SEQS` env entry — so the fleet-uniform-8
claim is machine-true, i4r composes `--max-num-seqs 8` through the fallback, and the i4r env
projection is exactly the 15 entries the lane-header rider says. `test_gate_resolves_every_bar_to_the_chart_fallback_on_the_current_tree`
resolves all seven bars to 8 through `lane_max_num_seqs` against the SHIPPED bytes, so the
bar is read, never written (D-16 intact).

## Expected-shape conformance (brief §1–§5) — verified item by item

1. **values.yaml** — env pair ABSENT from the i4r lane (render + `git diff`); one condensed
   dated env-absence note at the seqs seat (`:3212-3240`) carrying every required element:
   era `12 -> 20 -> retired`, event kernel (23:05:00Z / 16:05 local, pool 100% at 18-20
   slots, 3 preemptions by full recompute + prefix erasure, cards flat 12-15 ms, self-recovered
   23:25Z), why-8 arithmetic (~43% at the event mean, worst case `8 × 262144` ~12% overcommitted,
   derived M ~8.4 print-adjudicated), ENV_DEFAULTED/D-20 why-nothing (with the re-override-trap
   reason), bar resolves 8 from the fallback, pointers to DECISIONS D34 / EXPLORE §D34 / roster
   row, and one clause each for the 120Gi band (stays 120; 72 slots ⇒ anon ~99 GiB) and
   `--prefill-room-gate` (separate owner-pending ticket). Lane-header `:3071` rider, kv-acceptance
   `:3118` rider and the D26 tier-pointer `:3262` rider are all honest post-retirement (the
   pointer-deletion is called out as a retired pointer, not papered over). Other i4r env
   byte-untouched (15 entries); **six sibling lanes byte-unchanged**; **zero added non-comment
   lines in `services/**`** (verified by filtering the diff).
2. **NOTES.txt** — fold rider (`:111-121`): leaf set now `{kv-cache-dtype, ngram-placement}`,
   seqs value leaf VANISHES, one fallback-composed byte on both pair members, "12 -> 20" and
   "leaf SET unchanged" labelled D26-era record ✓. Ladder rider (`:282-292`): ALL SEVEN boot
   seqs 8 by omission, 12-era and 20-era wording labelled ✓. The whole NOTES delta is
   **additive — zero deleted lines**.
3. **Roster + acceptance console** — i4r end-rider states `RETIRED, not authored-at-8` with the
   full event record and the derivative digits (queue 160→64, max-n 8, slots 180→72, −11.7 GiB);
   the acceptance-part parenthetical is re-worded so the era list ends `authored 20; … D34 ends
   the authored era … bar resolves 8 from the fallback` ✓ (word-diff proves the only deleted
   token in the whole roster is `)` → `;` + rider). Console `:283-290` PRE-LEG rider: NO SUBJECT
   at the event (pod booted 22:03Z pre-D33, wave pushed 23:19Z, branch-only), **D18 half PASSED
   live (61.51 GiB process / 61.53 GiB node Unevictable)**, next sync carries D33 + D34 ✓.
4. **Test authorities** — `I4R_MAX_NUM_SEQS = "8"` with the dated CAPACITY-not-12-class comment
   (names the closed sweep class explicitly) + header env-RETIREMENT rider + `i4r_profile`
   docstring rider (key composed via fallback, projection emits no env, DATA flows) ✓;
   `FLASH_PAIR_LAW` fn-i4r row `value_leaves {kv-cache-dtype, ngram-placement}`, `authored` 4→3
   (derived leg `test_tp2_variants.py:206` computes it from the render, so the re-rule is
   machine-checked) with `fifth_plant` still the ctx axis ✓; `test_i4r_acceptance` fold leg is
   now the two-leaf set and `_fold_leg` asserts EXACT set equality against the render (no
   loosening), the seqs arm re-sensed to byte-pins on both sides — a smuggled seqs 20 reddens
   the profile equality, so the tooth is at least as strong as before ✓; `receipt_gate.py`'s
   delta is ONE comment line on the `LANES` tuple — the bar resolver is byte-identical, no digit
   authored into the gate ✓; `_DEFAULT_M` 20→8 keeps the "print AT the lane's own bar, integer
   class" meaning, and the below-bar refusal path stays armed by two live legs (the 6.5 plant
   across every non-band lane, the `3` plant on q27-i4r) so `7.1 < 8` genuinely refuses ✓; the
   q27-i4r-vs-i4r naming-conflation guard is in place ✓; `Q9_PAIR_TABLE` still has no i4r row
   (byte-untouched) ✓.
5. **Laws** — annotate-never-rewrite: the ONLY deleted value-bearing lines in the whole wave are
   the sanctioned env pair plus the four constants/asserts the ruling moves; every other minus
   line re-appears inside its dated rider ✓. No seqs digit authored in `services/**` (the only
   non-comment `RADIANCE_MAX_NUM_SEQS` string in `services/` is the pre-existing Grafana panel
   description at `services/monitoring/prod/values.yaml:1689`) ✓. No tier/pool/band byte moves
   (16384 / 24576 / 120Gi appear only in comment and note prose) ✓. No main-touching content,
   no secrets, no out-of-scope file ✓. Render proves the fleet-uniform-8 claim ✓.

## MAJOR-1 — `charts/radiance/tests/test_receipt_gate.py:207-211`

`test_receipt_gate_passes_on_a_complete_synthetic_print`'s docstring states, as the live
fixture shape: *"M at each lane's own bar at 41% — the fallback 8 **everywhere except
radiance-i4r's authored seqs** (12 at owner ruling 2026-12-02, 20 since [2026-12-03, D26])"*.
After this wave that is false in both halves: `_DEFAULT_M` is `{"radiance-i4r": "8"}` (so
i4r's print IS the fallback 8 — there is no "except"), and the lane **authors no seqs env**
at all. The dates in the parenthesis label the two digits, not the existence claim, so a
reader takes the clause as current. This is the same truth-site class this ticket graded
MAJOR in D33-R1 (test-authority prose left false by the wave), and the same file's sibling
leg at `:463-475` DID get the dated D34 rider — this one was missed.

Fix (one rider, era-text kept verbatim):
`… the fallback 8 everywhere except radiance-i4r's authored seqs (12 at owner ruling
2026-12-02, 20 since [2026-12-03, D26]) — eight admitted on fn) [2026-12-05 D34, dated:
that "except" is gone — the seqs env RETIRED, so every lane including radiance-i4r prints
the fallback 8 and every bar reads 8; the fixture map holds i4r at 8 explicitly to keep
the print-AT-bar meaning]`.

## MAJOR-2 — `charts/radiance/tests/test_receipt_gate.py:699`

The C05 AC2 assertion message reads `f"C05 AC2: radiance-i4r's default print (**20** — its
own bar per D24, raised by D26) must pass like any lane's …"`. The print it quotes is
`_lane_print(R.I4R_APP_NAME)` → `_DEFAULT_M` → **8**, so the message that fires when this
leg reddens names a digit the fixture no longer produces — the worst kind of stale digit,
because it misleads exactly during a failure. The wave already fixed the fact two lines
above (`:697` — `# default rides the lane's bar (20 in the D26 era, 8 since [2026-12-06
D34]), AT it`), which is what makes the miss an inconsistency rather than a judgement call.

Fix (same era form as `:697`): `(8 — its own bar since D34; 12 at D24, 20 in the D26 era,
record)`.

## MINOR-1 — the wave stamps two different dates for one ruling

`DECISIONS D34`, `services/gpu/prod/values.yaml`, `NOTES.txt`, the roster and the acceptance
console stamp **2026-12-05**; `radiance_testlib.py`, `receipt_gate.py`, `test_i4r_acceptance.py`,
`test_receipt_gate.py` and the FRICTION row stamp **2026-12-06** (14 sites) — the split is
exactly dev-lane vs test-lane (UTC crossed mid-wave). The ticket's convention is the
workspace-local date (prior waves, and `git log` is local-timed; `pipeline-conventions`
makes STATE stamps workspace-local for the same reason). It already produces a visible
self-contradiction: `services/gpu/prod/values.yaml:3212` opens `[2026-12-05 …]` and `:3213`
closes the authored era as `2026-12-02..12-06`. Fix: standardise the D34 riders on the
ruling's date **2026-12-05** (or write the range end as the ruling date); D34 is greppable
either way, but the dated riders ARE this repo's record and they should agree.

## MINOR-2 — `radiance_testlib.py:1521-1538` (ENV_DEFAULTED block) closes its history mid-era

This block is the authority the whole landing shape turned on (FRICTION records it), and its
last rider ends at "[2026-12-02: that future arrived for radiance-i4r ALONE — … authors its
seqs 12, 20 since [2026-12-03, D26 …]; **the six fallback lanes are unchanged**]". The block's
law line above it is already correct and general ("A profile value equal to the fallback
projects no env"), but the one move D34 actually made — the *reverse* direction, a lane's env
retiring when its value returns to the fallback — is not named here. One dated clause closes
the loop: `[2026-12-05 D34: the reverse also landed — a value back at the fallback RETIRES the
lane's env line, so no lane authors one and all seven bars read 8]`. Same class, lower stakes
(point is about other lanes, dates present): `radiance_testlib.py:1675-1677` and
`test_resting_lanes.py:442-446` end their riders at "radiance-i4r alone authors seqs 12, 20
since [D26]" — readable as dated record, no action owed.

## NIT-1 — `radiance_testlib.py:991` "preemptions 0->2"

`values.yaml` and the roster both say **3** preemptions (correct: `vllm:num_preemptions_total`
= 3); this rider says 0→2, which is the `radiance:num_requests_preempted` **gauge** (0→1→2).
Both true, different referents — add the word `gauge` so the two surfaces don't look
contradictory.

## NIT-2 — `radiance_testlib.py:1687` / `test_i4r_acceptance.py:214` lead sentences

The fold and profile leg lead lines still enumerate the pre-D33 delta set ("three authored value
deltas (kv input, served id, ruled seqs 20)"), now carried by two stacked dated riders. That is
the established annotate-not-rewrite convention in this ticket (test names and lead enumerations
stay, riders govern), so this is recorded, not owed.

## Deferred (out of scope for this wave; not part of the verdict)

- `STATE.json:8` `updated_at` is still `2026-12-01T10:35:00Z` although the coordinator wrote
  the D34-WAVE row and four handoffs this wave. Pre-existing habit (the D33 wave did the same),
  coord-owned; bump it on the next STATE write.
- Owner legs the wave records correctly and cannot execute: **U-37** sync order (one sync
  carries D33 + D34; do not sync D33 alone), **U-36** zero GPU telemetry, **U-38** unattributable
  22:02Z node reboot, and the `--prefill-room-gate` FORM-arm ticket. The boot print (`M`, 72
  slots, pinned GiB, `+12-40 s`, ram echo) adjudicates the PROVISIONAL-open bar; nothing in the
  repo asserts its outcome.

## Verdict (round 1)

**CHANGES_REQUESTED** — two MAJORs, both one-line dated riders in
`charts/radiance/tests/test_receipt_gate.py` (`:210`, `:699`); MINOR-1 (date standardisation)
and MINOR-2 (ENV_DEFAULTED closure clause) ride the same TEST-lane touch cheaply. Everything
else in the wave conforms exactly: the landing shape (env RETIRED, not authored-at-8) is proven
by render, the six siblings are untouched to the byte, the bar is read not written, and the full
battery is EXACT.

---

# REVIEW D34-WAVE — Round 2 confirmation (2026-12-05, same reviewer contract)

**Verdict: APPROVED.** All five round-1 findings are closed truthfully at the bytes, the two
extra same-law sites the TEST lane declared on its own are correct, and the confirmation battery
re-ran EXACT. One NEW nit surfaced *from* the fix (a broken bracket in `receipt_gate.py`'s module
docstring) — punctuation-only, non-blocking, recorded for the next touch.

## Round-2 delta (reviewer-verified)

| Round-1 finding | Site | Round-2 state | Truth check |
|---|---|---|---|
| **MAJOR-1** | `test_receipt_gate.py:208-212` | docstring now reads "the fallback 8 **EVERYWHERE**, radiance-i4r included, since [2026-12-05 D34: the capacity ruling retired the lane's seqs env, so its print IS the fallback]; era record — the lane authored seqs 12 at owner ruling 2026-12-02, 20 since [2026-12-03, D26]" | ✓ matches the fixture bytes (`_DEFAULT_M = {"radiance-i4r": "8"}`, `:95`) and the resolved bars; the false "except … authored seqs" exception is gone; both era digits kept with dates |
| **MAJOR-2** | `test_receipt_gate.py:699` | "(8 — the fallback, the lane's bar again since [2026-12-05 D34] retired its seqs env; era: 12 at D24, 20 at D26)" | ✓ names the digit `_lane_print` actually emits (`_DEFAULT_M.get → "8"`), era list preserved |
| **MINOR-1** (date split) | 4 test files + `values.yaml` | **zero `2026-12-06` anywhere** outside this review file (grep over `*.py|*.yaml|*.md|*.txt|*.sh|*.json`, `__pycache__` excluded); reviewer census: 24 `2026-12-05`+D34 stamps across 6 wave files (values 4, NOTES 2, testlib 5, receipt_gate 2, i4r_acceptance 4, receipt_gate tests 7) + 3 in the notes | ✓; `values.yaml:3213` era-end now `2026-12-02..12-05`, consistent with its own `[2026-12-05 …]` opener — the round-1 self-contradiction is gone |
| **MINOR-2** (authority closure) | `radiance_testlib.py:1534-1542` | nested `[2026-12-05 D34, dated: the law exercised in REVERSE — … both projection directions — off-fallback authors one line, fallback-equal authors none — now have history.]` | ✓ exactly the missing half of the law; D24/D26 text untouched; brackets balanced at this site |
| **NIT-1** (gauge vs total) | `radiance_testlib.py:989` | "preemptions **GAUGE** 0->2, total 3 per `vllm:num_preemptions_total`" | ✓ matches EXPLORE §D34 Q1/Q2 and the other two surfaces (which say 3) |
| extra (declared) | `test_receipt_gate.py:475-476` | "the seventh **resolved** to its **then-authored** seqs value (12, then 20 — era; …)" | ✓ present-tense "resolves … authored 20" converted to labeled past |
| extra (declared) | `receipt_gate.py:38-40` | "…, 8 again with the [2026-12-05 D34] env retirement — era list complete]" | ✓ content correct (see NIT-2 for the bracket it broke) |

## Round-2 validation battery (reviewer-run, `PATH=$HOME/.local/bin:$PATH`)

| Command | Result |
|---|---|
| `pytest charts/radiance/tests -q` | **392 passed / 0 failed — EXACT** |
| `receipt_gate.py --commands` | rc 0 |
| `receipt_gate.py --gate` | rc 1, **exactly 7 refusals** |
| `tests/services/radiance-relocation.sh` | rc 0 (8 ok) |
| `tests/notes/radiance-roster.sh` | rc 0 (5 ok) |
| `helm template radiance charts/radiance --set domain=… --set clusterName=gpu` | rc 0, zero `OVERRIDE_*` bytes |
| `npx aislop ci --changes` | rc 0, **0 errors / 0 warnings** (163 files) |
| render spot-check `radiance` / `radiance-i4r` / `radiance-long-context` vs the round-1 renders | **BYTE-IDENTICAL** — the round-2 delta is comment-only, renders unaffected |

**Laws re-checked after round 2:** `services/**` still has exactly two minus lines (the sanctioned
`RADIANCE_MAX_NUM_SEQS` env pair) and **zero added non-comment lines** — one date inside a
wave-added comment is the whole round-2 delta there, no value byte moved. Whole-wave minus-line
audit (37 lines): every era digit (12 / 20 / 8) survives inside a dated bracket; the only
re-written sentences are claims that were false-as-written (the round-1 MAJORs) plus two
era-clause relabels — annotate-never-rewrite held, same treatment this ticket used for D33-R1.
Current-tense authored-seqs grep: **14 hits, all triaged accepted** — law wording
(`test_receipt_gate.py:37`, `:471`), generic/mechanism phrasing (`receipt_gate.py:80` line head,
`test_i4r_acceptance.py:167`), and bracketed era records (`NOTES.txt:247`, `values.yaml:3089`,
`radiance_testlib.py:1537/1681`, `test_resting_lanes.py:443`,
`charts/llama-swap/tests/evidence/radiance-q27-i4r-peers-expected.yaml:32/38` — the latter file is
zero-diff and scout-ruled comment-history). No unlabeled live claim remains.

## NIT-2 (NEW, from the round-2 fix) — `receipt_gate.py:38-40`, broken bracket in the module docstring

Inserting "8 again with the [2026-12-05 D34] env retirement — era list complete**]**" consumed the
`]` that closed the long `[2026-12-02: superseded …]` bracket, so the trailing
"the six fallback lanes are unchanged**]**" is now (a) preceded by no opener — one unmatched `]`
in the docstring — and (b) **outside** the dated bracket, where it reads as live and says **six**
where the fallback cohort is seven post-D34. Bracket scan confirms: `[2026-12-02 …]` closes at
"era list complete]", and the `]` after "unchanged" has no matching `[`.
Docstring-only: no syntax, behavior, test or gate effect (suite green, aislop clean). Fix on the
next touch, one character move: `…era list complete, the six fallback lanes unchanged — since D34
all seven ride the fallback]),`.

## Verdict (round 2)

**APPROVED.** MAJOR-1, MAJOR-2, MINOR-1, MINOR-2 and NIT-1 are closed and each was re-verified
against the bytes it describes; the two self-declared extra sites are correct; the round-2 delta is
comment-only with renders byte-identical and the battery EXACT. Carry-overs, none blocking:
**NIT-2** (this file's bracket), the two MINOR-2-class era riders that end at the 20-era
(`radiance_testlib.py:1681`, `test_resting_lanes.py:442-446`), and the Deferred list above
(`STATE.json` stamp, U-36/37/38, the `--prefill-room-gate` ticket). Landing (PR/merge), the sync
order and the boot-print reads stay owner-owned; the receipt bar's `PROVISIONAL-open` question is
adjudicated by the next boot print, which nothing in the repo pre-decides.
