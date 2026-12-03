# D26-WAVE — confirmatory review, round 2 (2026-12-03, solo)

Reviewer: fresh session, no history. Scope: the uncommitted D26 wave on
`cf-161-chore-update-radiance-1` (worktree = session dir). Round-1 verdict was
CHANGES_REQUESTED (MAJOR-1 + MINOR-1/2 + NITs); fix rounds DEV-2/3 and TEST-2..6
are the delta under test. Nothing outside `.agents/plans/` was written by this
review.

## Verdict

**APPROVED — commit-ready.** No blockers, no majors, no minors. Four NITs and one
Deferred observation, none blocking.

## 1. MAJOR-1 (q27-boot witness block) — CLOSED, independently re-proved

- `.agents/notes/radiance-q27-boot.md:256` carries `prefix-cache-ttl: 0` immediately
  after `prefix-cache-mib: 4096`; the `4096` HOLD byte is intact (:255).
- Independent re-proof, not a re-read of the lane's claim: rendered the q27 lane
  (`helm template gpu-radiance-q27 charts/radiance -f <lane block>`), executed the
  shipped `serve.sh` FORM from that ConfigMap against the lane's rendered env in a
  sandbox with a stub engine, and compared the booted `radiance.yaml` to the note's
  block: **text-equal and parse-equal, line for line**, including the TTL landing
  last, after `prefix-cache-mib` — the composed order the caption claims.
- Caption truth claims, both directions proven by plants (repo files untouched):
  - "machine-compared against NOTHING … HAND-MAINTAINED" — TRUE: a copy with
    `prefix-cache-mib: 4096 → 8192` in the YAML body still passes the guard
    (`RAD_Q27_NOTE=<drift>` → rc 0, 6 ok). The guard's T2 canon is the
    `flag_multiset` over the block's single `--config` argument
    (`tests/notes/radiance-q27-boot.sh:278-310`), as the caption states.
  - "the runbook note's twin rendered-config block is the machine-diffed twin" —
    TRUE: `RAD_RUNBOOK=<copy with mib re-valued and the ttl key removed>` reddens
    `tests/notes/radiance-runbook.sh` at T2 (rc 1). The equality leg therefore
    already guards the D26 bytes, which is also the runbook guard's stated reason
    for needing no new TTL needle.
- Annotate-never-rewrite holds: the 2026-11-23 and 2026-11-30 brackets are byte-intact,
  the D26 bracket is appended with its dated truth-stamp.
- Guards: `tests/notes/radiance-q27-boot.sh` rc 0 (6 ok), `tests/notes/radiance-runbook.sh`
  rc 0 (T5 last ok).

## 2. MINOR-1 class (stale present-tense seqs-12) — CLOSED, own sweep

- Own wrap-proof sweep over `charts/radiance/tests` (`grep -Pz` for
  `seqs…12`/`12…seqs` across newlines, then a standalone-`12`-token scan with a
  seqs/session/bar/slot context window): **25 candidate sites**, matching the test
  lane's own count in FRICTION exactly. Every one adjudicated:
  - 23 carry an in-sentence or adjacent-line dated rider (`20 since [2026-12-03, D26…]`,
    `12 -> 20`), i.e. no un-ridden present-tense claim survives.
  - `test_i4r_acceptance.py:118-121` — the historical banner — **reads exactly as
    claimed**: it is dated (2026-12-02) and self-labels ("this banner keeps the
    shipped C03 pair's count as its historical wording"), which is the coord's
    upheld exemption shape. Exemption stands.
  - Derived-constant sites interpolate the RIGHT constants:
    `test_i4r_acceptance.py:222-228` uses `R.I4R_MAX_NUM_SEQS` (="20") for the lane's
    authored admission and `R.MAX_NUM_SEQS_DEFAULT` (="8") for fn's fallback — the
    same pair the assertion above it compares; `test_receipt_gate.py:673-674` uses
    `R.MAX_NUM_SEQS_DEFAULT` for the six fallback lanes and `R.I4R_MAX_NUM_SEQS` for
    radiance-i4r, matching the lane-by-lane resolution the gate itself performs.
    Both constants verified in `radiance_testlib.py:923` and `:1431`.
- Structure-count proof of the "one node per derived message" claim: f-string count
  `test_i4r_acceptance.py` 25 → 26 (exactly one new interpolation, :222);
  `test_receipt_gate.py` 69 → 69 (the :673 message was already an f-string — the change
  adds FormattedValue nodes inside one JoinedStr, no new string node).
- Cross-surface residue found OUTSIDE the sweep's declared scope — see Deferred.

## 3. NIT-1 (i4r slot-cap clause) — PRESENT and internally consistent

`services/gpu/prod/values.yaml` i4r seqs bracket carries the honest-digits clause:
`~20.3`/`~+8.4` labelled UNCAPPED (9 slots × 20 at the ~112.73 MiB rate), the ⅛-host-RAM
cap ≈ **17.98 GiB** (143.81 GiB / 8, EXPLORE:930) giving a **~+6 GiB** slot delta
(17.98 − 11.89 = 6.09) and **~+18 all-in** (+12 tier, cap-bound), boot print adjudicating.
Consistency chain checks out: uncapped +8.4 → "~+20 GiB inside the printed budget"
(8.4 + 12); the `~91 GiB` class = 71 + 20, slack 110 − 91 = ~19 ≥ the 4 GiB engine slack;
roster note mirrors the same `~71→~91` figure. Every figure is grounded in EXPLORE:857/:930.

## 4. Full battery (solo, `PATH=$HOME/.local/bin:$PATH`, repo root)

| command | result |
|---|---|
| `helm lint charts/radiance` | rc 0 — 1 chart linted, 0 failed (icon INFO only) |
| `helm template radiance charts/radiance --set domain=… --set clusterName=gpu` | rc 0, 377 docs lines, **0** `OVERRIDE_` hits |
| `helm lint charts/llama-swap` / `helm template llama-swap charts/llama-swap …` | rc 0 / rc 0, 0 `OVERRIDE_` hits |
| base umbrella `helm template base charts/base -f services/gpu/prod/values.yaml …` | rc 0, 0 `OVERRIDE_VIA_CUSTOM_VALUES` literals |
| `pytest charts/radiance/tests -q` | **391 passed, 0 failed** (29.56 s) — exact |
| `pytest charts/llama-swap/tests -q` | **521 passed, 9 skipped** (33.91 s) — exact |
| `receipt_gate.py --commands` | rc 0, block prints, seven-lane spec, three ctx figures |
| `receipt_gate.py --gate` | **rc 1**, exactly **seven** refusals (one per lane, absence-is-not-a-pass) |
| gate's own bar resolution (called directly) | 8,8,8,8,8,**20**,8 — single chart fallback digit = 8 despite the new 256/3600 prose in the FORM |
| guards `radiance-runbook` · `radiance-tp2` · `radiance-q27-boot` · `radiance-roster` · `radiance-host-tuning` · `radiance-relocation` · `amd-gpu-naming` | all **rc 0** |
| `bash tests/pipeline-models/surface.sh` | rc 0, 9 ok (M1–M7) |
| `bash tests/pipeline-models/surface.sh M9` | rc 0, 1 ok (seven trios, 21-row census, ctx per row) |
| `npx aislop ci --changes` | rc 0 — score 100, **0 errors / 0 warnings**, 0 fixable |
| `npx rulesync generate --check` | rc 0 — "All files are up to date" (no-op) |

Quoted pre-existing reds (not re-run as holds, per plan Commands): amd-gpu
calendar-shape 1F, `tests/notes/cf160-pointers.sh` p3, `surface.sh M8` parked arm.

## 5. Byte-scope and the seven composed vectors

`git diff --stat HEAD` → **20 modified files, 0 untracked.**

- Declared set, 19: dev 5 (`services/gpu/prod/values.yaml`, `charts/radiance/values.yaml`,
  `charts/radiance/templates/NOTES.txt`, `.agents/notes/radiance-multi-instance-roster.md`,
  `.opencode/opencode.jsonc`) + test authorities 9 (8 files under `charts/radiance/tests/`
  plus `tests/notes/radiance-runbook.sh`) + `q27-boot` note + 4 plan-folder files
  (DECISIONS/EXPLORE/FRICTION/STATE).
- **The 20th — `.agents/notes/radiance-on-target-acceptance.md` — is not a stray but is
  also not named in the launch brief's enumeration.** It is the runbook guard's
  `RAD_RUNBOOK` operand and the machine-diffed twin the MAJOR-1 caption cites; its
  re-pin is the TEST round-1 handoff's "runbook guard+note re-pin" leg, and its fn block
  MUST move or T2 reddens (proved by the drift plant above). Flagged so the commit
  message names it rather than the reader inferring a stray.

Composed vectors, rendered by this review from `services/gpu/prod/values.yaml` + the
chart (independent of the suite's own harness), matrix sha `58e1197c2fb4`:

| lane | PREFIX_CACHE_MIB | PREFIX_CACHE_TTL | MAX_NUM_SEQS | env entries | other ruled bytes |
|---|---|---|---|---|---|
| radiance (fn) | **16384** | 0 | absent (fallback 8) | 15 | kv i8, 262144, tp 2 |
| radiance-q27 | **4096** | 0 | absent | 7 | kv i8, tp 1 |
| radiance-flash-tp1 | **ABSENT** | 0 | absent | 14 | kv i8, tp 1 |
| radiance-q27-tp2 | **4096** | 0 | absent | 8 | kv i8, tp 2 |
| radiance-q27-i4r | **4096** | 0 | absent | 8 | kv i4r, tp 2 |
| radiance-i4r | **16384** | 0 | **20** | 16 | kv i4r, 262144, tp 2 |
| radiance-long-context | **16384** | 0 | absent | 16 | kv i4r, **524288**, **yarn:2**, tp 2 |

That is the ruled D26 shape exactly — three lanes raised, trio HELD, tp1 mib absent,
TTL 0 on all seven, i4r seqs 20 — and the env-entry counts match the wave's own comment
claims (i4r "SIXTEENTH entry" = 16, "fn now fifteen" = 15, both q27 TP2 siblings "EIGHT
entries" = 8). The gate resolves the seven bars to 8/8/8/8/8/**20**/8 from these bytes.

Proof that rounds 2–6 moved no value byte:

- `services/gpu/prod/values.yaml`: the **parsed** (comment-free) diff HEAD → tree is exactly
  **18 keys** — 7 `RADIANCE_PREFIX_CACHE_TTL` name+value adds (14), 3 `4096 → 16384`
  flips (fn, i4r, long-context), 1 `12 → 20` (i4r seqs). Nothing else in the file parses
  differently, so DEV-3's "+8 comment lines, zero value bytes" holds by construction:
  YAML comments never reach helm, and a 19th value delta would be visible here.
- `charts/radiance/values.yaml`: exactly 1 parsed change — the `serve.sh` ConfigMap body
  (the OPTIONAL numeric `RADIANCE_PREFIX_CACHE_TTL` arm plus the dated `max_seqs = 256`
  correction). Both are DEV-1's sanctioned FORM work; the arm sits after
  `prefix-cache-mib`, which is the order the q27 caption claims.
- `charts/radiance/tests/receipt_gate.py`: **mechanics identical** — comments stripped and
  every string body normalised, the AST dumps are equal. Its executed-line sha moves
  (7e88d580abac → b2bfe2862c74) only because the LANES `"radiance-i4r",` line carries a
  trailing comment; inside the printed `--commands` SCRIPT STRING exactly 3 lines changed
  and all 3 start with `#` (bash-inert). See NIT-D on the ledger's wording.
- Other test files: `test_d10_no_memory_move.py` and `test_tp2_variants.py` are
  mechanics-identical (comment/docstring only); the mechanically-visible changes elsewhere
  are exactly the sanctioned TEST-1 authorities (testlib maps/profiles/`I4R_MAX_NUM_SEQS`,
  `test_rope_channel.PRE_CHUNK_LEAVES`, `test_receipt_gate._DEFAULT_M`) plus exactly one
  new assignment in `test_resting_lanes.py` (`want["--prefix-cache-ttl"]`) and the two
  derived failure messages. No assertion was loosened; the rope shipped-split assert still
  loads green and the fold/pair legs still bite.

## Findings (all non-blocking)

- **NIT-A — uncapped slot arithmetic rounds high.** `values.yaml` i4r bracket (and
  EXPLORE:857, its source) state 180 slots at ~112.73 MiB ⇒ "~20.3 GiB" and "~+8.4 GiB";
  the stated rate gives 180 × 112.73 MiB = **19.8 GiB** and a **+7.9 GiB** delta (today's
  108 × 112.73 MiB = 11.89 GiB checks exactly, so the same rate should carry both ways).
  Immaterial: both figures sit far above the 17.98 GiB cap, so the cap-bound clause
  (~+6 / ~+18) and the print-adjudicates framing are unaffected. Home if the owner wants
  the digits tightened: EXPLORE:857 plus the two comment sites — prose only.
- **NIT-B — STATE ledger counter drift.** `chunks.D26-WAVE.dev_rounds: 2` while the same
  object's handoffs list three DEV rounds (1, 2, 3) and six TEST rounds; `review_rounds: 1`
  is correct. Coord-owned file; flagging, not editing.
- **NIT-C — q27-boot Markdown merge.** The new `[2026-12-03 …]` bracket at :270 has no
  blank line before it, so it renders inside the preceding `**[2026-11-23 …]**` paragraph.
  Guards are text-based and pass; cosmetic only.
- **NIT-D — ledger wording.** TEST-1's "executed-lines byte-identical" for `receipt_gate.py`
  is true at token level, not at line level (the LANES trailing comment). The accurate form
  for the commit message is "mechanics-identical (AST with comments stripped and string
  bodies normalised); the only string-body delta is three bash-comment lines inside the
  `--commands` block".
- **NIT-3 status.** The jsonc insert re-flowed its own lines cleanly; the residual ragged
  pair (`// Nothing routes here by default and` / `// the runner-model literal`) is
  pre-existing context, unchanged from HEAD. Nothing owed here.

## Deferred (outside this wave's scope — not part of the verdict)

- `charts/llama-swap/tests/evidence/radiance-q27-i4r-peers-expected.yaml:32` and `:38`
  state, inside dated D24 brackets, "radiance-i4r ALONE authors seqs 12 … its bar is 12".
  Under the coord's own strictest reading (a dated bracket whose sentence describes the
  current tree takes the rider) these would carry a `20 since 2026-12-03 D26` rider — but
  they are outside the MINOR-1 sweep's declared scope (`charts/radiance/tests`) and inside
  a closed chunk's evidence fixture, so per the D21 deferral law they ride the next
  legitimate touch of that file. Recorded for the next-touch carry-over list in STATE.

## Commit-readiness statement

The D26 wave is **ready to commit** as one commit on `cf-161-chore-update-radiance-1`
(the coordinator is the sole committer). Evidence: the whole-plan battery is green at the
exact expected counts (391P/0F, 521P/9S, seven guards rc 0, surface bare + M9 rc 0,
receipt `--commands` rc 0 and `--gate` rc 1 with seven refusals, aislop 0 errors/0 warnings,
rulesync no-op); the composed seven vectors are the ruled D26 shape and were re-derived
independently; the parsed-value diff is exactly the ruled byte set; both lawful refusals
(q27 tier HELD, tp1 mib ABSENT) hold in the render; MAJOR-1's witness is byte-equal to the
lane's actually-composed config; MINOR-1's class is closed by an independent sweep. Landing
stays owner-owned — no merge, no push, no PR from this run. Open owner legs are unchanged
in `STATE.deferred[]`: the q27 trio's band-gated three-byte raise, the i4r PROVISIONAL-open
receipt at bar 20 (the predicted ~8.4 print still refuses it — closing it is a dated owner
act, never an env or bar edit), the memlock node leg, the receipt-block run, the argocd
diff, and the W7900 advertisement.
