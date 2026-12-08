# REVIEW — D38-WAVE, round 1 (fresh reviewer, 2026-12-06)

Verdict: **APPROVED** (see "Verdict" at the end for the summary; findings 2-5
are non-blocking prose/record edits). Record written first and appended per
step, storm-unstable harness law; nothing in the round was skipped or NOT-RUN.

Scope: STATE.json D38-WAVE handoffs (SCOUT / DEV round 1 / TEST attempts 1-5),
DECISIONS.md D38 + "D38 DECIDED" + the print-figure note, EXPLORE §D38
(:2543-2836, the authority-move lists), FRICTION.md. Surface = the 11 dirty
files (`git status --porcelain` matches the claim exactly, nothing staged).
Reviewer is read-only: teeth via cp+md5 plants only, no git checkout, no
commits (the coordinator is the sole committer); the only file this session
writes is this record.

## First finding written (durable-before-conclusion), now numbered 1

- **BLOCKER-1 (RESOLVED same round, re-verified by the reviewer)** —
  `STATE.json:68` did not parse: `json.decoder.JSONDecodeError: Expecting ','
  delimiter: line 68 column 1427 (char 8745)`, cause an UNESCAPED double-quoted
  phrase (`- DECISIONS "D38 DECIDED".`) inside the D38-WAVE `last_verdict`
  string. A tolerant full-file rescan found no second defect. The coordinator
  applied the prescribed fix (inner quotes → single quotes) during the round and
  the reviewer re-verified `json.load` (17 chunk rows, `updated_at
  2026-12-06T14:59:22-07:00`). Full text and the re-verification evidence live
  in finding 1 of the Findings section.


## Validations (reviewer-run, `export PATH=$HOME/.local/bin:$PATH`, repo root)

| # | command | result |
|---|---|---|
| 1 | `python3 -c "json.load(STATE.json)"` | **FAIL at round open** (BLOCKER-1) → coord-fixed same round → **re-run at review close: PARSE OK** (17 chunks) |
| 2 | `helm lint charts/radiance` | rc 0 (1 chart linted, 0 failed) |
| 3 | `helm template radiance charts/radiance --set domain=spencerslab.com --set clusterName=gpu` | rc 0, `OVERRIDE_` count 0 |
| 4 | `helm lint charts/llama-swap` / `helm template llama-swap charts/llama-swap` | rc 0 / rc 0 |
| 5 | `python3 -m pytest charts/radiance/tests -q` | **392 passed / 0 failed EXACT** (32.3 s) — claim proven |
| 6 | `python3 -m pytest charts/llama-swap/tests -q` | **521 passed / 9 skipped EXACT** (35.8 s) — zero-delta claim proven |
| 7 | `python3 charts/radiance/tests/receipt_gate.py --commands` | rc 0 (227-line block) |
| 8 | `python3 charts/radiance/tests/receipt_gate.py --gate` | **rc 1 DESIGNED**, "7 refusal(s)", one per lane, all `no log file … absence is not a pass, D49` — the rc1×7 shape |
| 9 | six guards (`tests/services/radiance-relocation.sh` p1..p8 · `tests/notes/radiance-roster.sh` T1..T5 · `tests/notes/radiance-tp2.sh` · `tests/notes/radiance-runbook.sh` · `tests/notes/radiance-q27-boot.sh` · `tests/services/amd-gpu-naming.sh`) | **all rc 0** (8 ok / 5 ok / 3 ok / 5 ok / 6 ok / 5 ok); the runbook `16384` needle still passes on the fn-lane witness text |
| 10 | `bash tests/pipeline-models/surface.sh` | **PASS 9 ok**, rc 0 (M6 twin intact) |
| 11 | `npx aislop ci --changes` | **0 errors / 0 warnings / 0 fixable, 163 files** |

No command was denied, skipped or weakened; nothing re-run needed a PATH fix-up
(helm was on PATH from the first step).

## Machine shape (reviewer-run, NOT taken on trust)

Recipe: `git archive HEAD | tar -x -C /tmp/opencode/head-tree`, the vendored
`charts/radiance/charts/app-template-5.0.1.tgz` copied in (untracked, so absent
from the archive), then per lane extract the lane subtree from HEAD's and the
worktree's `services/gpu/prod/values.yaml` and render
`helm template gpu-<lane> <tree>/charts/radiance -f <subtree> --set
domain=spencerslab.com --set clusterName=gpu`; raw stdout diffed per lane.

- `radiance` / `radiance-q27` / `radiance-flash-tp1` / `radiance-q27-tp2` /
  `radiance-q27-i4r` / `radiance-i4r`: **byte-identical** (6 lanes, rc 0).
- `radiance-long-context`: **exactly one line** — render :352
  `value: "16384" -> "30720"`, and its key line reads
  `name: RADIANCE_PREFIX_CACHE_MIB`. Nothing else in the whole render moved:
  band, replicas, seqs, ngram, host pool, TTL, rope, ids, resources, all inside
  identical renders.
- Non-comment diff of `services/gpu/prod/values.yaml` (comment/blank lines
  stripped, HEAD vs worktree): **exactly the 2-line hunk**
  `@@ -1138 +1138 @@ - value: "16384" / + value: "30720"` — 5 diff lines total.
- Fleet tier census (mechanical, all seven lanes): `radiance` :1856 `16384`,
  `radiance-q27` :2320 `16384`, `radiance-q27-tp2` :2770 `16384`,
  `radiance-q27-i4r` :2946 `16384`, `radiance-i4r` :3379 `16384`,
  `radiance-long-context` :3797 **`30720`**; `radiance-flash-tp1` authors no
  tier byte (only the :2492 comment naming its absence). **Five + one + one =
  seven** — the census every rider states.
- The byte's line is :3797 (DEV/STATE cite "≈:3797"; the DECISIONS/EXPLORE
  ":3745/:3746" cites are the pre-rider positions — the riders inserted above it
  moved it, both point at the same entry).

Removed-line audit (all 11 files, all 21 `-` lines; mechanical token-survival
probe + line-by-line read): every removed token appears again in an added line
of the same file, with exactly ONE exception — `STATE.json`'s old `updated_at`
digit `2026-12-06T10:39:07-07:00` (a stamp, replaced by a newer stamp: DATA).
The 20 minus lines that are not that stamp or the tier byte are all re-wrapped
or extended prose whose words survive: the two long one-line table rows
(roster :76, NOTES/acceptance lane rows) grow by an appended dated rider, the
`FLASH_PAIR_LAW` / `_fold_leg` lines re-wrap the same set with the new leaf, and
the four python docstring minus-lines re-appear verbatim inside the added
riders. No sanctioned prose was rewritten away (annotate-never-rewrite holds
everywhere the wave touched).

Bracket census (whole-file `[`/`]` HEAD vs worktree): every one of the 11 files
has shift **0** — 51/50→53/52, 58/57→60/59, 22/21→22/21, 140/140→142/142,
59/62→64/67, 38/37→42/41, 343/342→348/347, 134/134→136/136, 98/98→104/104,
64/64→66/66, 142/137→147/142. Each new rider opens and closes; the nonzero
deltas are the banked byte-at-base classes, unchanged from HEAD.

## Law at bytes (machine-proved via the test library, not by reading alone)

Imported `charts/radiance/tests/radiance_testlib.py` and read the live objects:

- `LONGCTX_PREFIX_CACHE_MIB = "30720"` (radiance_testlib.py:1129-1141, dated
  2026-12-06 rider); `FULL_PROFILE["--prefix-cache-mib"]` stays `"16384"` — the
  fleet default is NOT moved.
- `longctx_profile()` returns `--prefix-cache-mib: 30720`; its diff against
  `FULL_PROFILE` is exactly kv-cache-dtype, max-model-len, max-num-seqs,
  ngram-placement, **prefix-cache-mib**, served-model-name + the added
  `--rope-scaling` leaf. Docstring carries "the refusal class shifts seventh ->
  eighth" (:1873) with the band explicitly excluded ("The band move is NOT this
  ruling — 120Gi rides resources untouched").
- `FLASH_PAIR_LAW[("radiance", "radiance-long-context")]`:
  `value_leaves = {kv-cache-dtype, max-model-len, max-num-seqs,
  ngram-placement, prefix-cache-mib}`, `added_leaves = {rope-scaling}`,
  **`authored: 7`**, and the live fold re-derives it:
  `len(moved)=5 + len(added)=1 + 1 = 7` — the 5+1+1 count law holds at runtime,
  not just in the rider text.
- `fifth_plant` on that row is **unchanged**:
  `("RADIANCE_HOST_POOL_MIB", "43000")`, with the dated rationale rider
  (:2410-2419) explaining why the axis was NOT re-forged (the tier is now
  declared, so planting it would collide with real authored state; the pool is
  the byte no ruling has ever let a lane author). The other three rows are
  byte-untouched: fn↔i4r `authored: 4` (no prefix-cache leaf), q27 rows 3 and 2,
  `fifth_plant` absent on the q27 pair rows as before.
- `receipt_gate.py` ITEM6 census rider (:338-347): five named 16384 lanes +
  lc 30720 + flash-tp1 no byte; states the gate reads band ROWS and the boot log,
  never a tier digit, and carries the **U-42** law sentence (park past the
  ceiling = accepted tail-recompute, `--checkpoint-slots` has no FORM arm,
  D34 class). The `LANES` lc row (:85) carries its own D38 rider.
- **U-42** sentence present at four byte-homes: values.yaml:3779 (the byte
  rider), radiance_testlib.py:1138, receipt_gate.py:344, acceptance note :384.
- Print tension is BOTH-SIDED at every site that prices the print — nothing
  silently picks one: values.yaml:3767-3769 ("Tier print expectation 16.00 ->
  ~28.00 GiB per the ruling's quote; 30720 MiB is 30.00 nominal"),
  radiance_testlib.py:1139-1140 ("~30.00 GiB nominal / ~28 conservative
  prose"), acceptance note :378-379 ("~(28.00-30.00 GiB, ~955,800 entries,
  ~3,823,000 tokens"), roster :76 ("~28-30 GiB tier print expected"), and
  DECISIONS' Print-figure note is the named home. Arithmetic re-checked:
  30720/16384 = 1.875; 509,848 × 1.875 ≈ 955,965 and 2,039,392 × 1.875 =
  3,823,860 — the quoted ~955,800 / ~3,823,000 are the same scaling (8.2275
  KiB/token ⇒ 32.91 KiB per 4-token entry ⇒ 955,858 entries), print adjudicates.
- fn and radiance-i4r tiers **NOT harmonized**: both bytes still `16384`
  (:1856, :3379), the q27 trio untouched, and every rider names the decline of
  O2-alt ("do not harmonize").
- Date census: every D38 rider opener in the added lines is stamped
  **2026-12-06** (45 dated hits); the only 2026-12-05 / 2026-11-30 hits inside
  added lines are re-quotes of the earlier riders on the same physical line
  (era chain), never a D38 stamp with a stray date.
- Rider count: the wave carries **27** D38 dated rider blocks across the 8
  shipped files (values 5 :3499/:3649/:3763/:3839/:3879, testlib 5
  :1094/:1130/:1869/:2397/:2416, test_i4r_acceptance 5 :123/:304/:319/:356/:416,
  test_tp2_variants 2 :192/:226, receipt_gate 2 :85/:338, NOTES 4 :87/:120/:172/:365,
  roster 2 :76/:209, acceptance 2 :366/:809). The DEV handoff's "13 riders"
  counts edited SITES, not blocks; the material claim — every falsified sentence
  carries a rider — is what I tested instead, by the sweep below.
- Every figure the big byte-rider (values.yaml:3763-3795) quotes traces to the
  scout's O2 row (EXPLORE §D38 Q6 table): "demand 107.9 vs 128.05 (margin
  20.2); cgroup room ~118 (the face is `room ≈ limit − ~2 ≥ 77.87 + T`); pin
  102.2, slack 17.8; requests 142.60 unchanged; boot +~1–3 s arena pin
  (ESTIMATE)". The rider transcribes them faithfully, keeps the ESTIMATE label,
  and re-derives the park math correctly (7 × 524288 = 3,670,016 ≤ 3,823,432;
  3,823,432 / 300,000 = 12.7 parks; 8.2275 KiB/token = 32.91 KiB ÷ 4).

Stale-claim sweep (fleet-tier sentences repo-wide, excluding `.agents/plans/`):
`grep 16384` + `grep "fleet tier|all seven lanes|seven lanes author|uniform
tier"` over `charts/`, `services/`, `tests/`, `.agents/notes/`. Every survivor is
either (a) a lane that really keeps 16384 (fn/i4r/q27 rows, the q27 boot note,
the strata `--conversation-cache-mib 16384` family — a different engine and
flag), (b) an era sentence whose site now carries a D38 rider (NOTES :108/:112/
:117/:320/:329 → riders at :120/:366; roster :71-:76 rows; acceptance :760/:807 →
rider at :809; receipt_gate :330 → rider at :338), or (c) a captured live witness
block (acceptance :747 fn block, annotated "stays byte-true for ITS lane").
`charts/radiance/values.yaml` (the FORM home of the optional key) and
`.agents/notes/radiance-host-tuning.md` (EXPLORE's "grep, dated riders only"
site) contain no fleet-tier census claim at all — the latter carries no `16384`
hit, so nothing was owed there. `test_rope_channel.py`'s four 16384 fixtures are
the fn/q27 lanes only (no long-context row) — untouched and green.

## Teeth re-owned (read-only law: cp backup + cp restore + md5, no git verbs,
`rm -rf __pycache__` before every plant; restores md5-verified)

Baseline md5 (identical to the TEST handoff's post-teeth stamps, which proves the
tree was static between TEST and this review): `services/gpu/prod/values.yaml`
`138122830e2c5dfa3cd893bafce39fb4`, `charts/radiance/tests/radiance_testlib.py`
`91ba63f019dbaf88ba65d2f9ac4c340d`.

**(a) REVERT PLANT — lc byte `value: "30720"` -> `"16384"` (values.yaml:3797,
single-occurrence anchor).** => **5 red legs EXACTLY = the DEV/TEST table**:
`test_c03_generic_shell::test_c03_composed_argv_equals_the_ruled_profile[radiance-long-context]`,
`::test_c03_rendered_env_is_the_single_sizing_authority[radiance-long-context]`,
`test_i4r_acceptance::test_c04_long_context_pair_fold_kv_ctx_rope_and_identity`,
`test_resting_lanes::test_c05_lane_composes_its_transcribed_profile[radiance-long-context]`,
`test_tp2_variants::test_c04_pair_delta_sets_are_generalized_data_all_pairs_green_at_once`
(5 failed / 387 passed). The claim ">= 5 named legs" holds, and the wave's five
D38-home reds are exactly the live binding set.
Restore => md5 `138122830e…` **IDENTICAL** (verified before the next plant).

**(b) ONE-SIDED CONSTANT — `radiance_testlib.LONGCTX_PREFIX_CACHE_MIB`
"30720" -> "16384", values byte untouched.** => **4 red legs**:
c03 argv-equals-profile[lc], c03 rendered-env-authority[lc],
`test_c04_long_context_pair_fold…`, resting transcribed-profile[lc]
(4 failed / 388 passed). **Cross-check names both sides** on the live binding —
the fold leg's message prints
`'prefix-cache-mib': ('16384', '30720')` (rendered pair) `!= ('16384', '16384')`
(wanted, from the planted constant), i.e. the rendered 30720 and the planted
16384 together. The three generic env-vs-profile legs print only the RULED side
(`missing/incorrect: {'RADIANCE_PREFIX_CACHE_MIB': '16384'}`) — that is those
legs' pre-existing message shape (both files are outside the wave's 11), and the
pair-scoped DATA legs correctly stayed GREEN because they read the RENDERED fold,
not the constant: exactly the TEST open_q3 note the dispatch flagged ("the live
binding is the c04 fold leg"), judged accordingly — the tooth is real.
Restore => md5 `91ba63f019…` **IDENTICAL**; post-restore suite 392P/0F.

**(c) FOREIGN PLANT — fn lane `RADIANCE_PREFIX_CACHE_MIB` "16384" -> "30720"
(values.yaml:1856, line-anchored, unique).** => **8 red legs**:
c03 argv[radiance], c03 rendered-env[radiance],
`test_c03_flash_i4r_pair_fold_allows_kv_seqs_and_identity_only` (the fn↔i4r fold
refuses a leaf outside its declared set), `test_c04_long_context_pair_fold…`
(the declared tier leaf VANISHES when both sides equal → authored 7 vs the fold's
6 deltas), `test_rope_channel::…[radiance]` (the fn fixture pins the 16384 byte),
`test_serve_args::test_ac3_composed_vector_is_the_full_profile_set`,
`::test_ac3_env_is_the_single_sizing_source`, and
`test_tp2_variants::…all_pairs_green_at_once` (the pair-delta count leg).
A foreign lane's tier byte is therefore bound by 8 independent legs including
BOTH pair folds — stronger than the "pair/fold legs" claim it had to prove.
Restore => md5 `138122830e…` **IDENTICAL**.

Tree after all three teeth: exactly the 11 wave files modified, **nothing
staged** (`git diff --cached` empty), both md5s at baseline.

Harness note (honest record): `/tmp` was wiped once mid-teeth by a server
restart — the same storm-attrition class DEV and the TEST attempts logged. The
live plant was detected by md5, reversed in place, and md5-verified back to
baseline before continuing; no file other than the two planted ones was touched.

## Guard-mask claim (coord's FRICTION candidate) — NOT REPRODUCED

STATE records "runbook+q27-boot guards print FAIL: then exit rc0 when T2 render
self-aborts (masked failure)". Independent re-test with the self-abort forced
(`PATH=/usr/bin:/bin`, helm off PATH, so `R.helm_ready()` asserts):
`tests/notes/radiance-runbook.sh` => **rc 1** with `FAIL: T2: …`,
`tests/notes/radiance-q27-boot.sh` => **rc 1** with `FAIL: T2: …`. The `fail()`
helper is `exit 1` and every heredoc is guarded by `|| rc=$?` +
`if [ "$rc" -ne 0 ]; then fail …`, so no mask exists on this route. The logged
candidate does not reproduce as stated (it names no other route); the rc 0
verdicts in the battery above are trustworthy.

## Comment-slop pass (the 27 D38 riders + the ~131 added comment lines)

Every added block states a WHY the bytes cannot carry: the ruling + date, what
moved, what is ruled to STAY, the count law and where its live value lives, the
physics (8.2275 KiB/token, 32.91 KiB/entry, the 1.875 tier scaling), the gate
faces, and the adjudicator (the boot print). Against the three clauses:

- **No wrong-layer comment**: the riders that mention the testlib / NOTES / roster
  do so as an AUTHORITY POINTER ("the live count lives in FLASH_PAIR_LAW"), which
  is the mechanism this repo uses to keep prose from forking the DATA — not a
  description of a callee's behavior.
- **No restated-code comment**: nothing added says what the adjacent line
  plainly says; the closest cases ("the seqs leaf stays declared at 3 — the digit
  moves, the sets do not", "This is DATA only: no `if lane ==` branch") state
  invariants the code cannot show.
- **No history/plan narration** in the shipped surfaces: a marker sweep over the
  added lines (`now we`, `updated to`, `TODO`, `will be`, `for future`, `note
  that`, `simply`, `this leg checks`) returns ONE hit, inside a quoted live boot
  print ("a full store retires the least recently used"), i.e. data, not prose.
  `npx aislop ci --changes` corroborates: 0 errors / 0 warnings over 163 files.
- **Era discipline**: annotate-never-rewrite held at every one of the falsified
  sites (the D26 "all seven author 16384", the D36 "UNTOUCHED per ruling"
  recitations ×3, the D26 "pair-invariant against fn", the roster pair-count,
  the fn-block witness) — the old words survive verbatim inside dated brackets.
- Three blemishes only, all prose-grade: the pipeline-process clause
  "the TEST lane's re-pin" printed into operator-facing NOTES (NIT-1), one
  stale digit asserted as current (MINOR-2), and one loose connective
  (NIT-2). The `~28.00`-vs-`~30.00` pair is carried BOTH-SIDED at all five
  pricing sites with the boot print as adjudicator — no silent pick, and the
  "(estimate)" label on the arena-pin figure is kept.

## Findings (numbered, severity order; reviewer never fixes)

1. **BLOCKER-1 — RESOLVED (reviewer-caught 2026-12-06, coord-fixed same round,
   reviewer re-verified).** `STATE.json:68` carried an UNESCAPED double-quoted
   phrase — `... - DECISIONS "D38 DECIDED". DEV round 1 DISPATCHED ...` — inside
   the D38-WAVE `last_verdict` string, so the file died on `json.load` with
   `Expecting ',' delimiter: line 68 column 1427 (char 8745)`; a tolerant
   full-file rescan found no second defect. It mattered because STATE.json is
   read-order step 1 for every pipeline agent and is read programmatically by the
   coord/reconciler tooling. The handoff's claim that the two earlier comma slips
   were repaired is true — this quoting defect was the live one when the round
   opened. **FIX APPLIED as prescribed** (inner quotes → single quotes) and
   re-verified by the reviewer: parse OK, 17 chunk rows, `D38-WAVE.status:
   in-progress`, `updated_at 2026-12-06T14:59:22-07:00`, context now
   `- DECISIONS 'D38 DECIDED'. DEV round 1 DISP…`. Kept dated, not deleted.
2. **MINOR-1 — STATE.json:69 (`chunks["D38-WAVE"].handoffs`, last two entries):
   the TEST lane's DONE is attributed to the wrong session.** The attempt log
   names `ses_db2095c7b` as **attempt 4** ("verify-only … cancelled in restart
   #2, zero writes") and `ses_db208dd1affeDyWFxwKEhNk1up` as **attempt 5**
   ("FINISH-PASS … IN FLIGHT"); the next entry then reads "**TEST attempt 5
   verify-and-close (ses_db2095c7b) RETURNED DONE**". One id is wrong, so the
   audit trail for who closed TEST — and which session the "may still be alive as
   a validator" note points at — is self-contradictory. Non-blocking: every byte
   that session claimed is independently machine-proven above. FIX: correct the
   session id on the DONE entry (or append one dated reconciliation line naming
   the returning session and the fate of the other).
3. **MINOR-2 — services/gpu/prod/values.yaml:3654-3655: a fresh dated rider
   states a count the tree contradicts.** "The entry COUNT is unchanged at
   **sixteen** — a value moved, no new channel." The `radiance-long-context`
   env block (:3656-3851) authors **seventeen** `- name:` entries (machine count:
   fn 15, radiance-i4r 16, lc 17 = fn's fifteen + this lane's rope + this lane's
   D35 seqs line), and the bracket's own chain says so — D26 stacked "to
   sixteen", the D35 rider two lines above states "The env projection grows by
   this one entry". No byte, gate or render depends on it (no test binds the
   count; the suite is green), hence MINOR. FIX: "...unchanged at **seventeen**
   (fn's fifteen + this lane's rope and D35 seqs lines) — a value moved, no new
   channel."
4. **NIT-1 — charts/radiance/templates/NOTES.txt:130: pipeline-process narration
   in operator-facing rendered output.** "(the TEST lane's re-pin)" reaches the
   `helm install` NOTES a human reads; it names an internal pipeline lane the
   reader cannot act on, while the same sentence's real pointer
   (`radiance_testlib.FLASH_PAIR_LAW`) already carries the fact. The clause's
   other three sites (values.yaml:3508, roster :76/:213) are repo-internal and
   tolerable. FIX: drop the parenthetical from NOTES.txt:130, keep the
   FLASH_PAIR_LAW pointer.
5. **NIT-2 — charts/radiance/tests/test_tp2_variants.py:195-196: non-sequitur
   connective.** "fn↔radiance-i4r STAYS 4 (both tiers 16384 — the raise is
   lc-only), **so** the 6 above is the D36/D37-era print" — the i4r row staying 4
   is not what makes the 6 era; the depth pair moving 6 → 7 is (the rider's own
   first clause). FIX: replace ", so the 6 above is" with "; the 6 above is".

No MAJOR findings. Every D38-WAVE handoff claim the reviewer was told to
machine-prove came out true: the single value byte, the six-lane byte-identity,
the five-plus-one-plus-one census, the pair-law 7 with the prefix-cache-mib leaf,
the eighth-refusal class, the untouched `fifth_plant` axis, the U-42 sentence, the
both-sided print tension, the non-harmonized fn/i4r tiers, the exact battery
figures, and all three teeth with md5-clean restores.

## Deferred (out of wave scope, no action owed by D38)

- Two independent "eighth" ordinals now live in the repo: this wave's
  `longctx_profile()` refusal class (radiance_testlib.py:1873) and the
  pre-existing q27 env-entry count (values.yaml:2696, "the OPTIONAL TTL channel
  authored 0 makes the eighth"). Both correct in place; a future consolidation
  could qualify one.
- The three generic env-vs-profile legs print only the RULED side of a mismatch
  (test_c03_generic_shell.py:127/:490, test_resting_lanes.py:521). Printing both
  sides would make tooth (b) self-explanatory; both files sit outside this wave.
- NOTES :108/:112 and the roster D26/D27 cells are now twice-era-annotated; a
  lawful future re-lead could state them current-first (same note the D37 record
  made for the seqs era sentences).
- The scout's §D38 line cites (:3745/:3746) predate the riders it recommended;
  the landed byte is :3797 (STATE/DEV cite it correctly). Planning-doc drift, no
  shipped surface affected.

## Verdict

**APPROVED** — D38-WAVE, round 1.

- **Validations:** 11 reviewer-run commands, all green — radiance **392P/0F
  EXACT**, llama-swap **521P/9S EXACT**, `helm lint`/`template` rc 0 on both
  charts (no `OVERRIDE_` in output), `receipt_gate.py --commands` rc 0 /
  `--gate` rc 1 DESIGNED with exactly 7 lane absences, six guards rc 0,
  `surface.sh` 9-ok rc 0, `npx aislop ci --changes` 0/0 (163 files). Nothing
  skipped, weakened, or NOT-RUN; STATE.json re-parses after the coord's fix.
- **Machine shape:** six lane renders byte-identical vs HEAD, the lc render
  exactly one value line (`RADIANCE_PREFIX_CACHE_MIB "16384"→"30720"`), the
  services non-comment diff exactly the 2-line hunk, tier census 5×16384 +
  1×30720 + one lane with no byte, all 21 removed lines DATA or re-wrapped with
  their words surviving, bracket-census shift 0 on all 11 files.
- **Law at bytes:** proved through the imported library, not by reading alone —
  `authored: 7` re-derived at runtime as 5+1+1, `fifth_plant` still
  `(RADIANCE_HOST_POOL_MIB, "43000")`, `FULL_PROFILE` 16384 while
  `longctx_profile()` reads 30720, fn↔i4r and both q27 rows byte-untouched,
  eighth-refusal class, U-42 at four byte-homes, every rider dated 2026-12-06,
  fn/i4r not harmonized, and a repo-wide stale-claim sweep clean.
- **Teeth:** (a) 5 legs, (b) 4 legs with the wave-owned fold leg naming both
  sides, (c) 8 legs including both pair folds; every restore md5-identical, tree
  left at exactly the 11 wave files with nothing staged.
- **Findings:** 1 BLOCKER (fixed + re-verified, kept dated) + 2 MINOR + 2 NIT —
  none blocking (all prose/record edits, no byte, gate or render effect).

Open items for the coordinator: findings 2-5 (mechanical edits to STATE's handoff
line and three comment sites), plus the wave's own standing landing reminders —
the U-39 drain-first sync order and the post-sync `I kv tiers:` boot print as this
row's receipt (tier ~28.00-30.00 GiB / ~955,800 entries / ~3,823,000 tokens, pin
~102 class), both owner legs.

### Tree-final proof (last actions of the round, after every tooth)

`python3 -c json.load(STATE.json)` => OK (17 chunks, D38-WAVE in-progress) ·
`python3 -m pytest charts/radiance/tests -q` => **392 passed / 0 failed**
(pycache purged first) · `values.yaml` md5 `138122830e2c5dfa3cd893bafce39fb4` ·
`radiance_testlib.py` md5 `91ba63f019dbaf88ba65d2f9ac4c340d` · `git status`
exactly the 11 wave files modified, nothing staged, this record the only
untracked path. The verdict therefore reads the tree at its final bytes; a late
wake or DONE from the parallel finish-pass validator changes nothing here.

