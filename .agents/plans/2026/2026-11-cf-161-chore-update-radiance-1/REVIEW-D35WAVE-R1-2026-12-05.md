# REVIEW D35-WAVE — Round 1 (2026-12-05, fresh session)

> **SUPERSEDED BY THE ROUND-2 SECTION AT THE END OF THIS FILE: APPROVED (2026-12-05,
> same day).** All blockers below were closed and re-verified; keep reading for the
> round-1 baseline the round-2 confirmation re-ran against.

**Verdict (round 1): CHANGES_REQUESTED** — three MAJORs, all ONE class (truth-site prose left
false-as-live by the wave), zero behavioral defect. The battery re-ran EXACT green in
this review (392P/0F + 521P/9S, seven guards rc 0, surface 9-ok + M9, receipt rc 0 /
rc 1 ×7, aislop 0/0) and the seven-lane render diff against `b2dbedae9` is EXACTLY the
ruled shape: two replicas lines moved plus two authored env pairs, five siblings
byte-identical.

MAJOR-1 is arithmetic, not staleness: the wave's own new fleet count — **"six at 8,
these two at 4"** — is wrong (six + two = eight, the fleet is seven) and **contradicts
the same sentence** ("the other five lanes keep the fallback 8"). Machine count:
five lanes compose 8, two author 4. It propagated to five sites, including the shipped
chart `NOTES.txt` (printed on every `helm install`) and the testlib authority.
MAJOR-2 and MAJOR-3 are the D34-R1 truth-site class recurring: seqs-era claims the flip
falsified, with no dated rider at the site — two of them in the files the wave did not
open (`receipt_gate.py`) and one at the exact docstring D34-R1 already graded MAJOR for
the same reason. Route: **TEST/DOCS lane** (reviewer edits neither code nor validations).

Base: `b2dbedae9`; ALL wave changes uncommitted on the tree (reviewed as `git diff` +
`git status`; **no untracked implementation files** — the only new file is this record).
Wave file set (19 modified): `services/gpu/prod/values.yaml`,
`charts/radiance/templates/NOTES.txt`, `radiance_testlib.py`, `test_i4r_acceptance.py`,
`test_peers_stability.py`, `test_receipt_gate.py`, `test_resting_lanes.py`,
`test_tp2_variants.py`, `charts/llama-swap/tests/{evidence/radiance-peers-expected.yaml,
golden/gpu.config.yaml,test_config_parity.py,test_radiance_peer.py}`,
`tests/pipeline-models/surface.sh`, `tests/services/radiance-relocation.sh`, the two
radiance notes, and the five plan-folder files. **`charts/radiance/values.yaml` (the
FORM), `charts/llama-swap/values.yaml`, `receipt_gate.py` and the six sibling lane
blocks are byte-untouched.**

## Validation battery (reviewer-run, `PATH=$HOME/.local/bin:$PATH`) — all EXACT

| Command | Result |
|---|---|
| `helm lint charts/radiance` | rc 0 |
| `helm template radiance charts/radiance --set domain=… --set clusterName=gpu` | rc 0 (377 lines), zero `OVERRIDE_*` bytes |
| `helm lint charts/llama-swap` / `helm template llama-swap charts/llama-swap …` | rc 0 / rc 0 (1,792 lines), zero `OVERRIDE_*` bytes |
| `helm template charts/base -f services/gpu/prod/values.yaml …` (umbrella) | rc 0 (**51,425 lines** — the same count D34-R1 measured: values churn is comment-only at umbrella scope), 0 `OVERRIDE_*` |
| `pytest charts/radiance/tests -q` | **392 passed / 0 failed — EXACT** (32.70 s) |
| `pytest charts/llama-swap/tests -q` | **521 passed / 9 skipped — EXACT** (35.85 s) |
| `receipt_gate.py --commands` | rc 0 |
| `receipt_gate.py --gate` | rc 1, **exactly 7 refusals** (per-lane no-log — designed shape, receipts never run) |
| guards relocation (8 ok) / roster (5) / runbook (5) / host-tuning (4) / q27-boot (6) / tp2 (3) / amd-gpu-naming (5) | **all rc 0** |
| `tests/pipeline-models/surface.sh` (bare) | rc 0, 9 ok |
| `tests/pipeline-models/surface.sh M9` | rc 0 (seven-trio ladder, two named zero floors, 21 rows intact) |
| `npx aislop ci --changes` | rc 0, **0 errors / 0 warnings** (163 files) |

## Seven-lane render vs base (`git archive b2dbedae9` tree, testlib render idiom:
per-lane block extraction → `helm template gpu-<lane> charts/radiance -f <block>`)

| lane | base==WT | replicas | mem | ngram | ctx/rope | seqs env | env entries |
|---|---|---|---|---|---|---|---|
| radiance | **YES** | 0→0 | 110/110 | disk | 262144 / — | ABSENT | 15→15 |
| radiance-q27 | **YES** | 0→0 | 40/40 | ABSENT | 262144 / — | ABSENT | 7→7 |
| radiance-flash-tp1 | **YES** | 0→0 | 110/110 | disk | 262144 / — | ABSENT | 14→14 |
| radiance-q27-tp2 | **YES** | 0→0 | 40/40 | ABSENT | 262144 / — | ABSENT | 8→8 |
| radiance-q27-i4r | **YES** | 0→0 | 40/40 | ABSENT | 262144 / — | ABSENT | 8→8 |
| radiance-i4r | **NO (ruled)** | **1→0** | 120/120 | **ram** | 262144 / — | **ABSENT→4** | 15→16 |
| radiance-long-context | **NO (ruled)** | **0→1** | 110/110 | disk(kept) | 524288 / yarn:2 | **ABSENT→4** | 16→17 |

Render delta = **8 lines total**, all sanctioned: `-replicas: 1/+replicas: 0` (i4r),
`+ - name: RADIANCE_MAX_NUM_SEQS / + value: "4"` (i4r), `-replicas: 0/+replicas: 1`
(lc), the same pair (lc). **Five siblings byte-identical.** The values-side delta is the
same five data lines plus the one `peers.radiance.proxy` re-point — nothing else in the
repo changes a byte outside comments (`git diff | grep -v '^[+-][[:space:]]*#'` enumerates
exactly those plus the test-authority/guard/fixture moves below).

**Bars are read, never written (D-16):** calling the shipped gate's own resolver
(`receipt_gate.lane_max_num_seqs` over the shipped chart + service bytes) prints
`8,8,8,8,8,4,4` — fn/q27/flash-tp1/q27-tp2/q27-i4r at the FORM fallback, i4r and
long-context at their authored 4. **Five** lanes at the fallback, two at 4 (this is the
machine fact MAJOR-1 contradicts).

## Teeth re-proved by the reviewer (read-only — nothing in the tree was touched)

1. **The structurally re-sensed D29 leg** (`test_resting_lanes.py:253-282`), re-run
   verbatim in-memory against the shipped authorities: **green** on the ship shape
   (`booted == spec_booted == ['radiance-long-context']`) and **REDDENED on all four
   plants** — old identity (i4r 1 / lc 0) → `booted ['radiance-i4r'] vs spec ['radiance-long-context']`;
   zero-boot → `booted []`; double-boot → `booted [i4r, long-context]`; small-lane boot
   → `booted radiance-q27-tp2 holds 40Gi`. No identity digit is hardcoded: the identity
   derives from `D29_DEFAULT_REPLICAS` cross-pinned against `LANES[*]["resting"]`, and
   the only literal is the `>= 110` **class band**, exactly as the brief required. A
   table/spec split (the failure this wave could have shipped by moving one authority)
   is the first plant and it bites.
2. **A tree-only plant** (the D35 flip undone in a copy: `radiance-long-context:
   replicas 0`) run through the relocation guard's own `pair_check` (its p4 python body,
   extracted verbatim, copy passed via `GPU_VALS_ARG`): control on the shipped tree
   **rc 0**; planted **rc 1** — `radiance-long-context: replicas 0, want 1 ([2026-12-05
   D35]: long-context alone boots (i4r rests); the rest park)`. The rendered replicas
   legs (`authored == 1`, rendered `== 1`) and roster T2 (machine-derived replicas cells)
   are the other two paths that name the same plant.

## Expected-shape conformance (brief §1–§5) — item by item

1. **values.yaml** — exactly the five data lines + the one peers proxy line
   (`gpu-radiance-i4r…:8000` → `gpu-radiance-long-context…:8000`); **five sibling lanes
   byte-untouched** (all hunks live in the `llama-swap:` peers block and the two flipped
   lane blocks — hunk headers `@@ -664`, `@@ -666`, `@@ -3049`, `@@ -3238`, `@@ -3454`,
   `@@ -3465`, `@@ -3525`); i4r keeps `ram` + `120Gi` pair + `RADIANCE_MAX_NUM_SEQS "4"`
   authored (resting shape intact, render-verified); the lc lane-header NO-SEQS claim
   carries its era rider (`:3524` bracket: "the NO-seqs-line sentence above is the
   pre-D35 era record"); **six D35 brackets, all dated 2026-12-05** (`:665`, `:3067`,
   `:3268`, `:3499`, `:3524`, `:3591`); `peers.radiance-i4r` byte-untouched (still the
   i4r svc, `:847` region), and the D28 bracket's mechanism is **recited, not
   re-derived**, with its `serves from gpu-radiance-i4r` sentence labelled era.
2. **NOTES.txt** — four D35 riders (`:83` boot column ×2 — i4r RESTS + lc DEFAULT BOOT,
   `:127` fold seqs-leaf-RETURNS with `{kv-cache-dtype, max-num-seqs, ngram-placement}`,
   `:143` depth-pair fifth-ruled-in (`{kv-cache-dtype, max-model-len, max-num-seqs}` +
   the present-vs-absent rope byte), `:310` ladder uniform-8 = record); delta is
   additive — the 3 minus lines are line re-flows whose text re-appears verbatim inside
   the riders; **zero served-id literals** (`grep -c 'qwen3\.8-flash-next' NOTES.txt` =
   0, the `LANE_IDENTITY_LITERALS` law holds — the rider says "the fleet-default public
   id"). One content error: `:316` — see MAJOR-1.
3. **Roster + acceptance console** — replicas cells re-pinned `0` / `1` as
   machine-derived DATA cells (roster T2 re-derives claim/replicas/ids/mem from the
   shipped values: 5 ok, rc 0 — the cells are checked, not decorated) with era sentences
   kept ("Pre-D29 this row's replicas cell read 0" + "this row's replicas cell read 1
   pre-D35"); i4r and lc end-riders carry the flip, the hop-502 class move and the
   scale-up-only boot; the acceptance-part parenthetical is RE-AUTHORED with the D35
   era appended (`…; the 2026-12-05 D35 owner ruling RE-AUTHORS the env at 4 …`).
   Console: PRE-LEG rider states the honest consequence (**the D33 ram PRE-LEG STILL has
   no subject**; ram boots only on a manual owner i4r scale-up) and carries the
   **six-point** lc boot-expectation list (disk echo / no ram echo, D18 receipts, rope +
   524288, `--max-num-seqs 4` with derivatives, M vs bar 4, disk-era duration). **No fn
   lane URL was added anywhere** (all four added `svc.cluster.local` lines are the
   long-context host); the runbook T3 needle (presence law over the untouched runbook)
   holds.
4. **Test authorities** — testlib: `I4R_MAX_NUM_SEQS "8"→"4"`, **new**
   `LONGCTX_MAX_NUM_SEQS "4"`, `D29_DEFAULT_REPLICAS {i4r: 0, lc: 1}` with the dated
   rider, both `resting` flags flipped (so every resting/boot leg follows the data),
   `longctx_profile()` gains `--max-num-seqs` (the refused fifth becomes the ruled
   fifth), `FLASH_PAIR_LAW` fn↔i4r `authored 3→4` + seqs re-joins the leaves, fn↔lc
   `authored 4→5` with the **new `fifth_plant` DATA key**
   `(RADIANCE_NGRAM_PLACEMENT, "ram")`; the ENV_DEFAULTED law now has a FORWARD
   re-author clause (both directions have history). Acceptance: both folds re-derived
   (`_fold_leg` keeps EXACT set equality against the render — no loosening) and the lc
   outside-set tooth legitimately MOVED seqs→ngram-ram (seqs 4 is ruled data now; the
   depth lane keeps fallback disk, so a planted `ram` is a genuine smuggled axis and
   `moved - value_leaves` is non-empty). Receipt: `_DEFAULT_M {i4r: 4, lc: 4}`, AC2 plant
   derives `bar − 1.5` per lane (2.5 under the 4-bar, 6.5 under the 8-bars), AC3 branches
   on the **derived** bar (`bar == floor == 4` ⇒ window closed, refusal names floor and
   bar, at-bar clean), AC6 non-vacuity re-forged on the two classes the tree can still
   produce (fn 4.7 refusal + the lc pin warning) with the in-band producer and its
   prose assert still wired behind `window_open`. Resting: D29 leg re-sensed
   structurally (teeth above). tp2: data flows, the stale `q27 3 / i4r 3 / lc 4` digit
   list in the failure message was truth-fixed to "the rows' counts are DATA". Peers:
   `LONGCTX_PEER_URL` arm + the `!= fn svc` counter-arm kept. Router side: evidence
   header re-pin **supersedes without erasing**, golden byte paired in the same round,
   T1 literal re-pinned, config-parity AC4 exception anchored to `radiance-long-context`
   with the derived-equality tooth intact (a third host still reddens) — and the bash
   twin in `surface.sh` moved the SAME exception in the same wave (twins together ✓).
   Relocation: TABLE cells re-pinned, refusal message re-dated, **comparison logic
   byte-identical**, p4 ok-line re-dated.
5. **Laws** — every D35 rider carries `2026-12-05` (58 dated mentions; the only other
   dates on added lines — 2026-11-30 / 12-01 / 12-02 / 12-03 — are era references inside
   those riders, never new stamps); **zero tier/pool/band/ngram byte moves** (`16384`,
   `24576`, `120Gi`, `40Gi`, `amd.com/*` appear only in comment and note prose — the
   render table above is the machine proof, and i4r keeps `ram`, lc keeps disk); no
   main-touching or destructive content in any added line (`git merge|push|rebase`,
   `HEAD:main`, `--force`, `kubectl apply` → zero hits); no secret-shaped strings; test
   counts UNCHANGED at **392 + 521/9** (the structural re-sense moved no parametrised
   leg: `RESTING_LANE_NAMES`/`BOOTED_LANE_NAMES` still partition 4+1 out of the same
   five `NEW_LANE_NAMES`).

## MAJOR-1 — the fleet seqs count is wrong and self-contradicting (5 sites)

The fleet is **seven** lanes: two author 4 (`radiance-i4r`, `radiance-long-context`), so
**five** compose the fallback 8. The wave states "six at 8" in five places, in three of
them **inside the same sentence that correctly says five**:

| site | text |
|---|---|
| `services/gpu/prod/values.yaml:3276` | "the other five lanes keep fallback 8 — fleet seqs is NO LONGER UNIFORM: **six at 8**, i4r and long-context at 4" |
| `services/gpu/prod/values.yaml:3598` | "the other five lanes keep fallback 8 — fleet seqs is no longer uniform: **six at 8**, i4r and this lane at 4" |
| `charts/radiance/templates/NOTES.txt:316` | "the other five lanes keep the fallback 8. Fleet seqs is no longer uniform: **six at 8**, these two at 4." |
| `charts/radiance/tests/radiance_testlib.py:988` | "The fleet is NO LONGER seqs-uniform: **six lanes at the fallback 8**, i4r and long-context each author 4" |
| `.agents/plans/…/DECISIONS.md:718` (D35) | "fleet seqs no longer uniform: **six at 8**, these two at 4" |

Why it matters: `NOTES.txt` is printed on every `helm install` of a radiance lane, the
`values.yaml` brackets are the per-seat law an operator reads before a seqs move, and
the testlib comment is the authority a future test-lane re-pin reads. The count is
machine-checkable in one line (the gate resolver prints `8,8,8,8,8,4,4`), and it is the
one number a future seqs ruling is sanity-checked against. Fix: change `six`→`five` at
all five sites (the D34-D35 "six fallback lanes" phrasing is the carry-over — that
count belonged to the D34 era, when the phrase meant "the six lanes other than i4r").
This is prose-only; no assertion depends on it.

## MAJOR-2 — `charts/radiance/tests/receipt_gate.py` (the in-band producer, untouched
by the wave) documents a seqs world the wave ended

| line | text as it now reads | truth on the tree |
|---|---|---|
| `:41` | "…8 again with the [2026-12-05 D34] env retirement — **era list complete]); the six fallback lanes are unchanged]**" | the era list is not complete (D35 adds 4) and the fallback class is five lanes |
| `:80` | "…**so NO lane authors a seqs env and all seven bars resolve from the chart fallback 8**; the 12/20 wordings above are the lane's only env-authoring window, now record" | two lanes author `RADIANCE_MAX_NUM_SEQS "4"`; the bars resolve `8,8,8,8,8,4,4` |
| `:81` | `"radiance-long-context", # flash TP2 depth lane: i4r KV + 524288 via yarn:2` | silent on the lane's first authored seqs env — the per-lane comments are this file's own bar documentation |

Why it matters: this is the file the **owner** runs for the receipt leg (`--commands`,
`--gate`) on the next sync, and its documentation now promises a uniform-8 bar set while
the machine resolves 4 for both flipped lanes — exactly the "docs say one thing, the
gate says another" reading the ticket has been closing all run. The D34 wave is the
precedent that this file's per-lane seqs prose is a maintained truth site (its delta was
exactly one rider line here, `:80`), and DECISIONS D34 carries the residue forward.
Fix: one dated `[2026-12-05 D35, dated: …]` rider at `:80` (env re-authored at 4, the
depth lane joins with its own authored 4, bars `8,8,8,8,8,4,4`), a matching clause at
`:41` replacing "era list complete … the six fallback lanes are unchanged", and four
words on the `:81` comment. No behaviour change — the resolver is already correct.

## MAJOR-3 — `charts/radiance/tests/test_receipt_gate.py:215-218` (the D34-R1 MAJOR-1
site) is false-as-live again with no D35 rider

`test_receipt_gate_passes_on_a_complete_synthetic_print`'s docstring still states the
live fixture shape as: *"M at each lane's own bar at 41% — **the fallback 8 EVERYWHERE,
radiance-i4r included**, since [2026-12-05 D34: the capacity ruling retired the lane's
seqs env, so its print IS the fallback]; era record — the lane authored seqs 12 … 20
…"*. After D35 that is false twice over: `_DEFAULT_M` is now `{"radiance-i4r": "4",
"radiance-long-context": "4"}`, so two lanes' positive-control prints are **not** the
fallback 8. The file's other five sites were given dated D35 riders; this one was not —
which is precisely the discriminator D34-R1 used to grade this class MAJOR ("the
dates in the parenthesis label the two digits, not the existence claim"). Fix: the
same one-line rider shape — "…the fallback 8 EVERYWHERE as of [D34]; **both flipped
lanes print their authored bar 4 since [2026-12-05 D35, the capacity cap — `_DEFAULT_M`
gained its second INTEGER entry]**; era: 12 D24 / 20 D26 / 8 D34".

## MINOR-1 — `test_receipt_gate.py:84` lead sentence, count unlabeled

"**the six lanes that author no seqs env keep the fleet integer 8**" is now five. It is
the undated lead prose of the `_DEFAULT_M` block; the block's own D35 rider sits four
lines below and says the right thing ("The five no-env lanes keep the class default 8"),
so the reader recovers — hence MINOR, not MAJOR. Fix: `six`→`five`, or tag the sentence
"(pre-D35 count; see the D35 rider)".

## MINOR-2 — `test_i4r_acceptance.py:317` docstring vs the re-forged plant

`test_c04_long_context_pair_plants_redden_both_ways`'s docstring still ends "**planting
a seqs move must fall out of the value set**", while the leg now plants
`RADIANCE_NGRAM_PLACEMENT=ram`. The dated rider directly below the docstring explains
the move ("the outside-set plant moves to the ngram axis"), so the leg is honest end to
end — but the docstring is what a test-name browser reads. Fix: two words in the
docstring's last clause (or a `[D35]` tag on it).

## MINOR-3 — `receipt_gate.py:38-41`, the D34-carried broken bracket is still broken

Machine check of the PER-LANE bracket block: `]` opens 3 / closes 4 and `(` opens 1 /
closes 2 — one unmatched `])` pair, the artifact D34-R2 recorded as **NIT-2** and
DECISIONS D34 carried as "one-char bracket fix rides next test-lane touch". This wave
*was* a test-lane touch and the file was not opened, so the carry-forward was passed
over. Fix: delete the stray `]` before `the six fallback lanes…` (or close the paren
pair correctly) — do it in the same edit as MAJOR-2's riders.

## NIT-1 — `test_i4r_acceptance.py:249-250`, nested-bracket style in the new rider

`# [2026-12-05 owner ruling D34, dated — arm re-sensed; [2026-12-05 D35,` … `dated —
the split class RETURNS]:` — the inner D35 bracket is closed by the `]` before the
colon and the outer D34 bracket never closes. Cosmetic, but it is the same bracket
hygiene MAJOR-2/MINOR-3 are about; use one bracket per ruling.

## Deferred (not part of this verdict)

- Console boot-expectation arithmetic (`queue 8×4=32`, `--max-n 8` at its floor,
  checkpoint `9/seq = 36`) is print-adjudicated; nothing repo-side can verify it, and
  the rider says so.
- `--prefill-room-gate` stays the separate owner-pending ticket (D34 §4) — the wave
  correctly did not author it.
- Owner legs unchanged and correctly untouched by the wave: the ArgoCD sync, the
  six-point long-context boot read, and the ram PRE-LEG (open until an owner scales
  i4r up manually).

## Verdict

**CHANGES_REQUESTED.** Route all three MAJORs (plus MINOR-1/2/3 and the NITs, which ride
free) to the DOCS/TEST lane — every one is a dated-rider or word-level fix in prose
authorities; none is a code or validation-semantics change. The wave's machine shape is
exactly the owner ruling: five sibling lanes byte-identical, the two flipped lanes moved
by eight render lines, bars read not written, the exactly-one-110+-class law still
mechanical and now identity-independent. Nothing here contradicts DECISIONS D28/D29/D33/D34/D35.

---

# REVIEW D35-WAVE — Round 2 CONFIRMATION (2026-12-05, fresh session)

**Verdict: APPROVED.** All three MAJORs, all three MINORs and NIT-1 are closed and each
was re-verified on the tree; the confirmation battery re-ran EXACT green; the seven-lane
render diff vs `b2dbedae9` reproduced round 1's machine shape byte-for-byte (five siblings
identical, delta exactly the 8 sanctioned lines). The one new observation is bracket
hygiene (NIT-2, prose-only, non-blocking — D34 precedent) and it does not touch the
verdict. Wave file set is now **21 modified** (`receipt_gate.py` and `test_rope_channel.py`
joined in round 2 — both comment/docstring-only, machine-proven below); still zero
untracked implementation files, zero commits, reviewer edited nothing but these records.

## Claim-by-claim verification

| claim | verdict | evidence (reviewer-run) |
|---|---|---|
| (a) fleet-count prose fixed at all 5 sites, forbidden phrases only inside labeled dated fix/era brackets | **VERIFIED** | `grep 'six at 8'` → **0 hits repo-wide**; `grep 'EVERYWHERE, radiance-i4r included'` → **0 hits**. Sites: `values.yaml:3276`+`:3598` now "five lanes compose the fallback" each carrying a `[2026-12-05 D35 review-R1 count fix: …]` bracket; `NOTES.txt:316` "five lanes compose the fallback 8, two author 4" + the same dated count-fix bracket naming the miscount ("an eight-lane sum the seven-lane fleet cannot fund"); `radiance_testlib.py:988` "FIVE lanes compose … TWO … author 4 [2026-12-05 D35, dated count fix: … seven = five + two is the fleet truth]"; `DECISIONS.md:718` "[2026-12-05 review-R1 count fix — five compose the fallback 8, these two author 4; fleet is seven]". Surviving forbidden-phrase occurrences re-checked **one by one, all inside labeled dated brackets**: `DECISIONS:485` (inside the dated 2026-12-02 D24 ruling body — true-as-written era record), `test_receipt_gate.py:66` (inside the `[2026-12-02: …]` era bracket, D35 rider "FIVE fallback lanes now" directly follows), `NOTES.txt:267` (inside `[2026-12-02 owner ruling, dated: …]`), `receipt_gate.py:127` (inside `[2026-12-02 owner ruling, dated: …]`, D35 rider "the six-no-env count above is era; FIVE lanes ride the fallback" closes the chain), `testlib:990` (the count-fix bracket itself quoting its own first draft), `test_receipt_gate.py:37` (inside `[cf-161 re-anchor, 2026-11-30 — dated …]`) |
| (b) `receipt_gate.py` describes the D35 world honestly + bracket census balanced | **VERIFIED in substance** | `:41` — "the five no-env lanes compose the fallback 8 now; [2026-12-05 D35, dated: two capped lanes author 4, the six-lane count above is era]"; `:80` (i4r row) — nested `[2026-12-05 D35, dated: the capacity cap RE-AUTHORED this lane's env at 4 … the bar resolves to 4 THROUGH that env while the five no-env lanes ride the fallback 8…]`, closed `]]`; `:81` (lc row) — gained its D35 rider (first authored seqs line, bar 4, default-boot identity). Region `:31-45` machine check: `[` 4 / `]` 4, `(` 1 / `)` 1 — **round-1 MINOR-3 (the stray `])`) is FIXED**; module docstring 4/4 and 15/15. Token-level: WT vs base diff is **docstring/comment-only** (see (d)). Census honesty note: their numbers (13/50/63 scans, 0 unbalanced) do not reproduce under my scanner definitions (48/167 comment-block+docstring scans; 7/23 flagged) — but **every flagged block maps to an identical base-side flag** (pre-existing prose noise; WT-vs-BASE set-equality on the flags), i.e. **zero new bracket imbalance in these two files**, which is the claim's substance. Their "+2 one-char closes in `i4r_profile()`" confirmed in the opcode walk (the `]` added before the D34 rider at `testlib:1737`, closing the previously-unclosed era bracket — base-side unclosed 1697 is gone). |
| (c) MAJOR-3 site names the two-capped-lanes truth + era chain 12/20/8/4 | **VERIFIED** | `test_receipt_gate.py` positive-control docstring now: "FIVE lanes print the fallback 8 and the two capped lanes (radiance-i4r, radiance-long-context) print THEIR OWN bar 4 since [2026-12-05 D35…]; era record — … 12 at owner ruling 2026-12-02, 20 since [2026-12-03, D26], 8 at D34, 4 since D35". The falsified "EVERYWHERE, radiance-i4r included" sentence is gone from the repo. |
| (d) extras are dated riders only, zero semantic change | **VERIFIED** | Token-stream equality vs base (comment/NL/indent-insensitive): `receipt_gate.py` and `test_rope_channel.py` — **every non-comment token identical** (the only changed STRING tokens are the module/leg docstrings carrying the dated riders; rope `:164` site read: "[2026-12-05 D35: seven lanes now — six no-rope plus the depth lane's ruled rope, the count law unchanged]" — arithmetic correct). `testlib:1573` rider "the six fallback lanes are unchanged (five since [2026-12-05 D35])" and `test_receipt_gate:64-68` dated rider confirmed in context. Full opcode walk of `testlib` vs base: 4 comment-only + 11 real opcodes, and **every real opcode is a round-1-approved D35 semantic** (constants, resting flips, D29 table, pair-law rows) — no round-2 semantic move. |
| (e) services/** delta vs base still exactly the 8 sanctioned render lines | **VERIFIED** | Seven-lane render vs `git archive b2dbedae9` (testlib idiom: lane subtree dumped with `yaml.safe_dump` — top lane key stripped — → `helm template gpu-<lane> charts/radiance --set domain=… --set clusterName=gpu -f <sub>`): **5 lanes byte-identical**; i4r delta 4 (`replicas: 1→0` + `RADIANCE_MAX_NUM_SEQS "4"` pair, rendered env value pinned 4); lc delta 4 (`replicas: 0→1` + its pair). **TOTAL 8 lines — identical to round 1.** The round-2 values.yaml edits are all comment prose and render to zero, as designed. |
| (f) battery EXACT | **VERIFIED** | `pytest charts/radiance/tests -q` **392 passed / 0 failed** (32.67 s); `pytest charts/llama-swap/tests -q` **521 passed / 9 skipped** (36.27 s); `receipt_gate.py --commands` rc 0; `--gate` rc 1 with header "7 refusal(s)"; relocation guard **8 ok rc 0**; roster guard **5 ok rc 0**; surface.sh bare 9 ok + `M9` rc 0; `helm lint` radiance + llama-swap rc 0; `npx aislop ci --changes` **0 errors / 0 warnings** (163 files, rc 0). |

Also closed from round 1's minor list: **MINOR-1** (`test_receipt_gate.py` lead now "the
five lanes that author no seqs env keep the fleet integer 8" + dated rider), **MINOR-2**
(`test_i4r_acceptance.py:317` docstring now says "planting an **ngram** move must fall out
of the value set" with the dated bracket explaining the seqs→ngram plant migration),
**NIT-1** (`:249-250` now two separately-closed brackets: `[…D34, dated — arm re-sensed]
[2026-12-05 owner ruling D35, dated — the split class RETURNS]:`). Coordinator ledger
confirmed: DECISIONS D35 carries the in-bracket count fix; STATE.json handoff records
"REVIEW-R1 FIX, COORD (DONE)" and parses as valid JSON (its `]`-imbalance delta is inside
strings).

## NIT-2 (NEW, family) — the wave's dated riders consumed 9 closing brackets

Machine census (nesting-aware scan: every dated `[2026-…` rider must close before EOF):
**base already ships 11 unclosed outer riders** (values.yaml×3, receipt_gate×2,
testlib×1, test_i4r_acceptance×4 — the repo's era-rider style predates this wave), and
the wave's rider insertions **append inside the previous rider and consume its `]`**,
adding **9 new unclosed outer brackets**: `NOTES.txt:310` (the ladder rider — its own
round-2 count-fix bracket ate the outer close), `radiance_testlib.py:996` (the
`I4R_MAX_NUM_SEQS` tail — the D35 rider closed itself inside the D34 bracket, same
round-2-edit class), `test_radiance_peer.py:52`, `radiance-on-target-acceptance.md:220`,
`test_i4r_acceptance.py:175`, `test_receipt_gate.py:64` + `:730`,
`test_resting_lanes.py:248`, `test_tp2_variants.py:180` — while closing one base-side
site (the i4r_profile fix). File-wide `[]` deltas (+1/−1 per file across 11 files)
confirm; `git diff` line-wise pairs pair everything else. **Zero behavioural impact**
(every suite green, JSON parses, renders clean); this is the class DECISIONS D34 already
ruled "one-char bracket fix rides next test-lane touch" — cosmetic prose. Not blocking;
the ten one-char closes (nine new + keeping the base-side style honest) ride the next
touch, and a future wave that appends a rider inside a bracket should add the second `]`.

## Reviewer-harness honesty note

Two of my own render attempts were defective before the clean one: first pass used
per-side release names (leaked 22 phantom lines/lane), second passed the lane subtree
**with the lane's top-level key attached** (chart ignored it → all lanes "identical"
with base-default replicas). Neither is a tree defect; the third pass (subtree dumped,
shared release name) is the one whose numbers are quoted above, and it independently
reproduces round 1's exact 8-line delta.

## Verdict

**APPROVED.** MAJOR-1/2/3, MINOR-1/2/3 and NIT-1 are closed and machine-verified; the
machine shape is unchanged and exact (392/0, 521/9, seven refusals, 8 render lines, five
identical lanes, aislop 0/0). NIT-2 is a non-blocking cosmetic family the repo itself has
ruled as ride-along. Owner legs stay as before: the ArgoCD sync, the six-point
long-context boot read, the ram PRE-LEG (open until a manual i4r scale-up), and
`--prefill-room-gate` as its own ticket.
