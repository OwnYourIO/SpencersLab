# REVIEW — D37-WAVE, round 1 (fresh reviewer, 2026-12-06)

Verdict: **APPROVED** — validations pass EXACT, machine shape proven, floor law
verified at the bytes, all three teeth re-owned red/md5-clean. Two non-blocking
findings (1 MINOR, 1 NIT), both prose-only; neither contradicts a gate or a bar.

## Scope read

STATE.json D37-WAVE (chunk tracked in-state; handoffs = DEV round 1 + TEST round 1
including the dead-launch hand-off note), DECISIONS.md D37 + coord addendum
(floor-FOLLOWS-CAP law), FRICTION.md (all 230 lines, incl. the plant-law and
git-verb teeth rows honored throughout), EXPLORE §D36 grounding for the gate-face claim.

Tree shape: `git status` shows exactly the 11 wave files (4 dev: services/gpu/prod/values.yaml,
charts/radiance/templates/NOTES.txt, the two radiance notes; 7 test: radiance_testlib.py,
receipt_gate.py, test_i4r_acceptance.py, test_receipt_gate.py, test_tp2_variants.py,
both radiance-*-peers-expected.yaml evidence files) plus the two coord bookkeeping files
(DECISIONS.md, STATE.json). No half-written file anywhere: 5/5 python files AST-clean,
both evidence YAMLs parse, suite green.

## Validations (reviewer-run, PATH=$HOME/.local/bin exported; helm deps vendored)

1. `python3 -m pytest charts/radiance/tests -q` => **392 passed / 0 failed EXACT** (34.3 s)
2. `python3 -m pytest charts/llama-swap/tests -q` => **521 passed / 9 skipped EXACT** (36.2 s)
3. `python3 charts/radiance/tests/receipt_gate.py --commands` => rc 0;
   `--gate` => rc 1 DESIGNED, 7 lane absences, D49 wording verbatim
4. six guards rc 0: radiance-relocation, radiance-roster, radiance-tp2,
   radiance-runbook, radiance-q27-boot, amd-gpu-naming (re-run post-teeth: still rc 0)
5. `bash tests/pipeline-models/surface.sh` => **9-ok rc 0** (M6 twin intact)
6. `npx aislop ci --changes` => **0 errors / 0 warnings** (163 files)

## Machine shape (D26 recipe, reviewer-run — NOT taken on trust)

`git archive HEAD` tree + worktree tree, per-lane renders (`helm template gpu-<lane>
<tree>/charts/radiance -f <lane-subtree dump> --set domain=spencerslab.com
--set clusterName=gpu`), raw stdout diffed per lane:

- radiance / radiance-q27 / radiance-flash-tp1 / radiance-q27-tp2 / radiance-q27-i4r:
  **byte-identical** (rc 0 diffs)
- radiance-i4r: ONE line — `RADIANCE_MAX_NUM_SEQS value: "4" -> "3"` (render :344)
- radiance-long-context: ONE line — same value move (render :346)
- Whole-tree render delta = **exactly the two seqs value lines and nothing else**.
  KV dtype bytes equal (lc i4r on both sides — the D37 KV question was ANSWERED,
  no change owed, confirmed at the env byte); replicas, bands, ngram, TTL, host pool,
  prefix tier all inside the byte-identical renders.
- `charts/radiance/values.yaml` (the `${RADIANCE_MAX_NUM_SEQS:-8}` fallback home) is
  byte-identical to HEAD.
- services/gpu/prod/values.yaml non-comment diff = exactly `value: "4" -> "3"` twice;
  every other +/- line is comment.

Removed-line audit (all 11 wave files, every `-` line): every miss of the substring
probe is DATA (the 2 seqs lines, `I4R_MAX_NUM_SEQS`/`LONGCTX_MAX_NUM_SEQS` "4"->"3",
`_DEFAULT_M` digits, floor tuple `4,`->`3,`, `assert floor == 4`->`== 3`, plant
`pool_m="3"->"2.9"`, failure-message re-derivations) or re-wrapped/extended prose
whose words survive verbatim (one-line riders, bracket-close moves, table-row appends).
No silent prose re-write found.

## Floor law audit (D37 addendum: floor FOLLOWS cap to 3; floor-4 = dated era record)

- Test authority: `receipt_gate.ACCEPTED_SHORTFALL["radiance-long-context"] = (3, ...)`;
  the ruling string keeps the G2 words byte-intact and appends a `[2026-12-06 cf-161
  D37, dated: ... floor-4 band above is the bar-8 era record (2026-11-30..2026-12-05)]`
  rider — annotate-never-rewrite honored.
- Bars via the SHIPPED resolver (`lane_max_num_seqs` against the live chart text +
  services doc): **[8, 8, 8, 8, 8, 3, 3]**; fallback 8 unmoved.
- `test_receipt_gate`: `assert floor == 3 and "2026-11-30" in ruling`; AC3 below-floor
  plant re-forged `3 -> 2.9` (STRICTLY below 3, with the dated why-comment); AC2
  below-bar plants derive `bar - 1.5` => 1.5 under the 3-bars (strictly below); the
  positive-control `_DEFAULT_M` = {i4r:"3", lc:"3"} rides the bar-at shape.
- Floor-4 sweep: every surviving "floor 4" across the wave files is either a
  ruling-dated historical quote ("floor 4, ruling 2026-11-30"), inside a dated
  bracket with a D37 rider at the site, or an unrelated floor (peer priority floor).
  ONE exception — see MINOR-1.
- Date census: all D37 riders stamped 2026-12-06 (= the ruling date); 53 dated
  hits; no D37 rider carries a stray date; older dates are era-chain references.

## Bracket census (re-adjudicated independently)

Whole-file `[`/`]` counts, HEAD -> worktree: testlib 334/333 -> 343/342 (delta 1,
UNCHANGED: the residual is :1985 `` `cat` (argv/printf/`[` are shell builtins) `` —
backtick literal, genuine false positive); receipt_gate 128/126 -> **134/134 delta 0**
(the two HEAD-era unclosed riders closed by the wave — symmetry claim verified);
test_i4r_acceptance 93/88 -> 98/97 (4 of 5 closed; residual = real defect, NIT-1);
test_receipt_gate 108/106 -> 119/118 (delta 1 = the AC3 docstring half-open interval
`[floor, bar)` — genuine false positive: the LIFO stack reports the rider opener, but
reading the text the D35 rider self-closes and the interval bracket closes on its
`)`; verified line by line); test_tp2_variants 63/62 -> **64/64 delta 0**. NOTES.txt
33/32 -> 38/37 and roster 49/48 -> 51/50: the +1 in each is BYTE-AT-BASE (pre-existing
markdown riders, the banked byte-at-base class), wave deltas symmetric (+5/+5, +2/+2).
receipt_gate.py:84 nested `]]]` structure verified (3 opens 3 closes).

## Evidence YAML era riders

Both `charts/llama-swap/tests/evidence/radiance-{i4r,long-context}-peers-expected.yaml`:
`yaml.safe_load(worktree) == yaml.safe_load(git show HEAD:...)` => **True/True** —
comment-only confirmed; riders correct (era chain, bar 3 via env, floor follows cap,
RESTS note for i4r, era window 2026-11-30..2026-12-05 for the lc floor-4).

## Claims machine-checked, not taken on trust

- Fleet counts "five compose the fallback 8, TWO author 3": matches the rendered envs,
  the resolver bars, and every fleet sentence (NOTES x4 sites, roster x2 rows + the
  strict-exceed paragraph, values x2 riders, testlib, receipt_gate LANES) — every
  surviving "author 4 / seqs 4" wording sits inside a D35-dated bracket whose site
  carries a D37 era rider (checked hit by hit, ~19 sites).
- Slot arithmetic: i4r 3x9=27 slots ~2.97 GiB / 262144 keeps 8 = 9 a sequence
  (EXPLORE :1955/:2234 live print + roster/values agree); lc 3x10=30 slots ~3.30 GiB /
  524288 keeps 9 = 10 a sequence (EXPLORE :2214/:2234 correction); pin 93.8-(4.40-3.30)
  = 92.7; queue 8x3=24; --max-n floor 8 (recorded at acceptance :301 seqs-4 era);
  gate face 94.3 unmoved by the cap because the gate charges the 8-slot
  `kCheckpointSlotsFloor` cap- and ctx-blind (EXPLORE :2208/:2257/:2389 — verified).
- Dead-launch hand-off: coherent whole — the arriving dispatch's named bytes (census,
  bars, floor, plants, riders) all present; the ONLY addendum residue found is
  MINOR-1 below (a DEV-lane rider written pre-floor-ruling); nothing elsewhere says
  the floor stays 4.
- FLASH_PAIR_LAW claims in the new riders verified via import: 4 rows; fifth_plant
  present exactly on the two fn-paired rows (ctx axis :2350, host-pool 43000 :2379),
  absent exactly on the two q27 rows; authored counts 4 (fn-i4r) and 6 (fn-lc) — the
  tp2 rider's "the default plant reaches only the two q27 rows ... planted 4 stays a
  real delta outside their declared sets" is true (q27 rows declare no seqs leaf,
  both lanes compose 8).

## Teeth re-owned (read-only law: cp backup + cp restore + md5, no git verbs,
rm -rf __pycache__ around every plant; staging AFTER wave bytes)

Baseline md5: values.yaml `3de3da9658b2435373d9dbd897db4858`, radiance_testlib.py
`5884b5fab1a71599b5b0a81309992ce4`.

(a) BOTH capped-lane seqs `"3"->"4"` in services/gpu/prod/values.yaml (2 sites,
count-asserted): **15 red legs EXACTLY = the TEST table** — test_c03_generic_shell
argv-equals-profile + rendered-env-authority x2 lanes (4); test_i4r_acceptance
both fold legs (2); test_receipt_gate passes_on_synthetic, passes_clean_fully_funded,
bar-resolution, c01_shape, band_cannot_weaken, band_directions, pin_witness (7);
test_resting_lanes transcribed-profile x2 lanes (2). The reverse-direction superset
of the 10-leg forward class, composition as the handoff explains.
Restore => md5 `3de3da9658...` IDENTICAL.

(b) FOREIGN q27 `RADIANCE_MAX_NUM_SEQS "3"` 2-line insert (unique-anchor verified):
**8 red legs EXACTLY = the TEST table** — q27 argv + q27 sizing-authority +
test_q27_lane composed-vector + refuses_non_fn_underfunded + bar-resolution +
band_cannot_weaken + test_rope_channel q27 leaf + test_tp2_variants pair-delta-sets
(the q27-row default-seqs plant path the new tp2 rider documents).
Restore => md5 `3de3da9658...` IDENTICAL.

(c) ONE-SIDED constant `radiance_testlib.I4R_MAX_NUM_SEQS "3"->"4"`: **5 red legs
EXACTLY = the TEST table, each naming both sides** (constant 4 vs rendered env 3):
c03 argv-equals-profile[i4r], c03 rendered-env-authority[i4r], flash_i4r fold,
bar-resolution, transcribed-profile[i4r].
Restore => md5 `5884b5fab1...` IDENTICAL; post-restore suite 392P/0F EXACT, guards
re-verified rc 0, tree back to 13 modified files.

## Findings

- **MINOR-1 — services/gpu/prod/values.yaml:3494** (inside the lane-header D37 rider,
  `radiance-long-context` block): "...and the G2 floor itself (4) is a receipt-gate
  law, not this lane's bar." — the current-dated rider states the floor as 4, while
  the D37 addendum rules floor 3 and dates floor-4 as the 2026-11-30..2026-12-05 era
  record (every OTHER floor site carries that era tag; this is the single addendum
  residue, pre-dating the coord ruling when the values lane was authored). Non-blocking:
  prose only, the sentence's point (floor is a gate constant, not the lane's bar)
  stands, no authority byte affected. FIX: annotate the digit in-bracket —
  "the G2 floor itself (4 at the ruling, 3 since the D37 addendum — era record)".
- **NIT-1 — charts/radiance/tests/test_i4r_acceptance.py:263-265**: the `[2026-12-05
  D35` rider opened inside the f-string failure message is never closed ("...record,
  3 since [2026-12-06 D37])" closes D37 and the `(`, leaving D35 open). The wave
  adjudicated this site as the "concatenated-literal paren split" census false
  positive; independent re-adjudication says NO — the parens balance independently
  (one `(` at :263, one `)` at :265), the residual `[` is a genuine unclosed rider
  bracket (failure-text only; the wave improved this file 93/88 -> 98/97). FIX:
  `f"[2026-12-06 D37]) and fn's fallback "` -> `f"[2026-12-06 D37]]) and fn's fallback "`.

## Deferred (out of wave scope, no action owed by D37)

- NOTES.txt :345 / roster :76 markdown census +1s are byte-at-base (HEAD-identical),
  the banked byte-at-base class; ride the next legitimate touch.
- The D35-era NOTES ladder sentence "two author 4" at :341-347 and the acceptance
  point-(4) "`--max-num-seqs 4`" block are era-annotated in place; a future prose
  consolidation could re-lead with the live digits, lawfully.

## Comment-slop pass

~30 new riders: all dated, all why/era/law (constraint + consequence + adjudicator),
no narration of process, no restated-code comments; aislop 0/0 corroborates. The
print-adjudicates refrain is the established house law idiom, kept.
