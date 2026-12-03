# D27-WAVE — confirmatory scoped review, round 2 (2026-12-03, solo)

Reviewer: fresh session, no history. Scope (per launch brief): the round-2
prose fix on the UNCOMMITTED D27 wave (`cf-161-chore-update-radiance-1`,
worktree = session dir) — verify MAJOR-1/MAJOR-2 + MINOR-1/2 + NIT-1
landed, re-run the battery, prove render byte-identity vs the round-1
shape, confirm byte-scope. Nothing outside `.agents/plans/` was written by
this review; no repo file was planted or mutated (the wave's files were
read and rendered only; the PIN-arithmetic repro ran in /tmp).

## Verdict

**CHANGES_REQUESTED — one NEW MAJOR, everything else APPROVED.**
Round 2 landed every asked fix exactly (findings 1–3 below verify each
with byte-level evidence), and the battery is exact. But the review's own
wrap of the MAJOR-1 CLASS — the receipt artifact the rider now points at —
surfaced one staleness neither round caught: **the owner-run receipt block
in `charts/radiance/tests/receipt_gate.py` still prices the q27 trio's
PIN_OK arithmetic at the retired 24 GiB limit** (finding R2-MAJOR-1). It is
three data-row digits plus one import-time pin; the prose round itself
needs no rework. Fix lands in the TEST lane's file, then the wave is
commit-ready with no further prose round.

**Not commit-ready until R2-MAJOR-1 lands** — the wave's round-2 rider
currently states a cross-file parity that is false at the executable level
(quote in the finding). Once the three rows move to 40, that rider becomes
true without any prose change, and the DATA/FORM, validation, and prose
surfaces — all verified here as exact — can land together.

## 1. MAJOR-1 fix — `radiance-q27-boot.md` — VERIFIED

All six R1-cited live-instruction sites now carry dated riders; every
required LIVE statement is present and every retired figure is visibly
marked record:

- **Item 3 (:345-353):** pair `40Gi/40Gi`; R19-Q3 bar reads limit 40 ⇒
  printed pinned ≤ ~36; cgroup-TOTAL band = PRINTED 28–32 (tier 16 + slot
  store ~11.25 at fallback seqs 8 + base ~1–5); host tier 16 GiB not 4;
  "The 24 / ~20 / 4 GiB figures above are the pre-D27 record"; names itself
  the PIN_OK receipt item (parity half of that claim is false — see
  R2-MAJOR-1, the rider text itself matches the ruling).
- **Item 5 (:368-373):** tier byte 16384 (16 GiB, ≥ the ~8 GiB one-262144-i8
  conversation — consistent with the values D27 bracket's own digits and a
  sound scaling of the site's derived 6.4 GiB-at-200K); warning RETIRED,
  "a tier warning now appears only as the tier-FULL overflow line"; D57
  subtracts-NOTHING law unchanged; "The 4096 sentences are the pre-D27
  record".
- **Item 6 (:387-389):** LIVE pair is 40Gi request==limit; "the 24Gi above
  AND in the C04 annotation below" are the pre-D27 record — the :396
  `beside the unchanged 24Gi` survivor is covered by name.
- **:421-423:** the report instruction's live digits are now `262144` and
  `40`, the C02 `24 is UNMOVED` bracket left as its dated self.
- **:453-455:** the Step-4 `--prefix-cache-mib 4096` line carries the
  byte-moved rider; "4096 is record".

Structure checks: all five riders sit OUTSIDE fenced blocks (fence map
verified line-by-line); the note's fenced blocks vs HEAD differ in exactly
ONE place — the round-1-sanctioned witness line
`prefix-cache-mib: 4096 -> 16384` (block 5 of 12, diff = that single line,
ttl still last). The :278 `STAYS 4096` survivor sits inside a dated
D26-round-2 bracket closed by the adjacent dated D27 bracket — record, not
live instruction. A full-file grep for `4096|24Gi|24 Gi` returns 13 hits,
each adjudicated: every one is inside a dated bracket or immediately
followed by its dated rider. Guard: `radiance-q27-boot.sh` rc 0, 6 ok.

## 2. MAJOR-2 fix — `radiance-on-target-acceptance.md` — VERIFIED

- Rider lands immediately BELOW the OQ-G paragraph and ABOVE the fenced
  ```bash OWNER-EXECUTED scale block — outside every fence.
- Machine-diffed witness intact: fenced-block extraction HEAD vs worktree =
  **25 blocks, ZERO byte-differences** (regex-verified, all blocks). Runbook
  guard `radiance-runbook.sh` rc 0, 5 ok.
- Rider content: OQ-G 24Gi -> 40Gi trio, print pins against a 40 limit
  (bar ≤ ~36, tier 16, printed 28–32), and the scale-up schedule warning IS
  present and pointed: "the 110 + 40 = 150 SCHEDULE-BLOCK against a
  110-class lane is directly in force here — **scale q27 up only with the
  110-class lanes DOWN**". OQ-F unchanged; 24Gi sentences marked record;
  one-ledger pointer to the values D27 bracket.

## 3. MINOR-1 / MINOR-2 / NIT-1 — VERIFIED

- **MINOR-1** (values.yaml, inside the ONE full statement's D27 bracket,
  :2221-2227): names both bases — `PREMISE_ALLOCATABLE_GIB 137.5` (premise
  total 139.7) vs the node's printed 143.81 — states `~140` is the same
  figure rounded, and closes the verdict dependency: "identical at 137.5,
  139.7 or the rounded 140: 150 > all of them." Inner/outer bracket balance
  verified (`…for SCHEDULING now, not only for KV. [round-2 clause]]`).
- **MINOR-2** (values.yaml:3130-3131, i4r lane): the fn twin's rider is
  copied verbatim — "(the q27 trio's 24Gi band carries its own reason —
  [2026-12-03 cf-161 D27, dated: superseded the same day, the trio moved to
  40Gi/16384])" — and the fn site (:1779-1781) is byte-equal in shape.
  Symmetric now.
- **NIT-1** (DECISIONS D27, :536-541): the lettering exists and matches the
  options as recorded: **A = leave the trio at 4096** (anchored by the
  values D26 bracket's "or rules this tier accept-and-record at 4096" and
  the hold-as-status-quo); **B = move the band AND flip the tier** (STATE
  deferred "move the band" + D26 addendum's pre-authorized "three-byte flip
  when ruled" — B is that closure); **C = accept-and-record at 24Gi with an
  over-cgroup printed budget** (STATE deferred "accept-and-record at the
  printed budget"), marked "rejected standing: the D30 OOM class by
  construction" — which matches D26's own landing pricing (the trio was
  held precisely because +12 crosses the pair-plus-slack ledger, the
  cf-143 D30 class). The ruling's own body (24->40 pair + 4096->16384,
  funded 28–32 inside 40, node 143.8) agrees with all six
  "option B of the D26 hold" sites and with the D10 rider's authority cite.
  Internal consistency: clean. One terminology note (no action): pre-ruling
  records used the phrase "accept-and-record" for BOTH A (values bracket,
  "at 4096") and C (STATE, "at the printed budget"); the lettering resolves
  the collision by binding the phrase to C — a wording fact worth knowing
  when reading the older sites.

## 4. Battery — re-run solo, all exact (`export PATH=$HOME/.local/bin:$PATH`)

| Command | Result |
|---|---|
| `pytest charts/radiance/tests -q` | **391 passed / 0 failed** (29.2 s) |
| `pytest charts/llama-swap/tests -q` | **521 passed / 9 skipped** (33.6 s) |
| `receipt_gate.py --commands` | rc **0** |
| `receipt_gate.py --gate` | rc **1**, exactly **7** per-lane refusals (absence-not-a-pass) |
| `radiance-q27-boot.sh` | rc 0, 6 ok |
| `radiance-runbook.sh` | rc 0, 5 ok |
| `radiance-roster.sh` | rc 0, 5 ok |
| `radiance-tp2.sh` | rc 0, 3 ok |
| `radiance-host-tuning.sh` | rc 0, 4 ok |
| `radiance-relocation.sh` | rc 0, 8 ok |
| `amd-gpu-naming.sh` | rc 0, 5 ok |
| `helm lint charts/radiance` / `charts/llama-swap` | 0 failed each |
| `helm template` (defaults, both charts) | rc 0; **0** `OVERRIDE_*` bytes |
| `charts/base` over `services/gpu/prod/values.yaml` | rc 0; **0** `kind: Application` docs (the single grep hit is `names.kind` inside the applications.argoproj.io CRD schema); seven radiance appNames present |
| `npx aislop ci --changes` | **score 100**, 0 errors / 0 warnings / 0 fixable, 163 files |

- The two helm-guarded notes-checks answered rc 1 WITHOUT the PATH export
  (named cause: helm not on PATH — the known FRICTION law) and rc 0 with
  it; recorded so a future reader does not misread that rc 1 as drift.
- **Render byte-identity (the launch brief's core check):** own recipe —
  `git archive HEAD` into a sandbox (vendored `app-template-5.0.1.tgz`
  copied in — it is gitignored, not drift), same testlib render functions
  both sides (fn `render(service=True)`, q27 `render_q27()`, five resting
  lanes `render_lane`). Unified diff of raw rendered stdout per lane:
  **radiance 0, radiance-flash-tp1 0, radiance-i4r 0, radiance-long-context
  0; each q27 lane exactly 6 diff lines = 3 changed values (requests.memory
  24Gi->40Gi, limits.memory 24Gi->40Gi, RADIANCE_PREFIX_CACHE_MIB
  "4096"->"16384"). TOTAL = the wave's 9 value bytes, nothing else** in any
  lane's rendered output.
- **Seven composed vectors == R1 §5, exact:** fn 110/110 mib16384 ttl0
  seqs8 tp2 replicas1; q27 40/40 mib16384 ttl0 tp1; flash-tp1 110/110
  mib-ABSENT ttl0 tp1; q27-tp2 40/40 mib16384 ttl0 tp2; q27-i4r 40/40
  mib16384 ttl0 tp2 kv i4r; i4r 110/110 mib16384 ttl0 seqs20; longctx
  110/110 mib16384 ttl0 mml524288 yarn:2. Since the round-2 values edits are
  comment-only and the rendered state equals the round-1-certified vectors,
  round 2 moved **zero** value bytes.
- Independent 24Gi sweep across `charts/ tests/ services/ custom-values/`
  (the FRICTION lesson): every surviving hit adjudicated — dated brackets,
  the gpu-ai fleet's own lane description (not this fleet), and the
  receipt_gate spec rows (the finding below).

## 5. Byte-scope — clean

`git diff --numstat HEAD` = **17 files** = round 1's 16 + the acceptance
note (9/0, new). Files whose numstat GREW vs R1's record — exactly the
five declared: `radiance-q27-boot.md` 6/1→29/2, `services/gpu/prod/values.yaml`
113/16→121/17, `DECISIONS.md` 12/0→16/0, `STATE.json` 13/0→14/0, plus the
new acceptance file. The other 12 carry R1's exact counts (validation and
NOTES.txt byte-untouched by the prose round — the dispatch was prose-only
and the fix honoured it). Untracked: the two REVIEW files (pipeline
artifacts). No stray.

---

## Findings

### R2-MAJOR-1 — the owner-run receipt block still computes the trio's PIN law at the retired 24 GiB limit (`charts/radiance/tests/receipt_gate.py:227-230`)

The `--commands` block's per-lane spec table — `<name>|<held GiB>|…`, the
literal `held` that item 4 feeds to the `limit − printed-pinned ≥ 4` awk
(:280-286) — still reads `24` for all three q27 rows:

```
"radiance-q27|24|qwen3.8-27b-radiance|262144" \
"radiance-q27-tp2|24|qwen3.8-27b-radiance-tp2|262144" \
"radiance-q27-i4r|24|qwen3.8-27b-radiance-i4r|262144" \
```

The wave moved the ITEMS *description* (:169, now "…q27 trio 40Gi…") but
not the executable rows it describes. The ruling's own funded ledger
(DECISIONS D27, the values D27 bracket, the item-3 rider) books the trio's
printed pinned at **28–32 GiB**; with `held=24` the shipped awk emits
`ITEM4: PIN_FAIL diff=(24−28…32) = −4 … −8` on all three lanes — reproduced
this review by executing the block's own three commands against synthetic
in-band print lines (28.00 and 30.00 GiB → PIN_FAIL at held=24, PIN_OK at
held=40; deterministic across the whole funded band; even tier+slots alone
≈ 16+11.25 = 27.25 cannot land ≤ 20). The block's header line also echoes
the retired band ("lane radiance-q27 (held 24 GiB …)"). Consequence at the
next owner run: a guaranteed FALSE PIN_FAIL marker on exactly the three
lanes D27 funds → `--gate` counts the FAIL marker → REFUSED forever without
any lane defect. This is R1's MAJOR-1 class — retired value inside an
owner run-command — one file deeper, and it is silent by construction: the
ctx field is import-pinned against LANE_CONTEXT (:215-220) but the `held`
field has NO leg anywhere (grep-verified: no test references the spec rows),
so no red could ever announce its drift. The round-2 rider at
radiance-q27-boot.md:350-351 — "console and gate moved to 40Gi/16384
together" — is currently false at the arithmetic it cites.

*Why MAJOR:* the receipt gate is the artifact that closes PROVISIONAL, the
act it certifies is the one the ruling makes load-bearing (deliberate q27
scale-up), and the wave's own written parity claim depends on it.

*Fix (TEST lane, mechanical):* three fields `24 -> 40` (dated bracket per
the wave's idiom), and while in the file, extend the existing import-time
cross-check — pin `held` against `Q9_PAIR_TABLE` the way field 4 is pinned
against LANE_CONTEXT — so the next ruled band move reddens the block itself
instead of riding dated prose (this also retires R1's NIT-3 worry for this
table). The rider text then needs no change.

### R2-MINOR-1 — item 6 still EXPECTS the tier-smaller-than-one-conversation warning the ruling retires (`receipt_gate.py:298-305`)

The wave's own D27 text retires the warning at 16 GiB (item-5 rider, values
bracket), yet the block emits `ITEM6: WARN_MISSING` — a refusal driver per
the ITEMS triple — where no warning can print. Mitigation is real but
partial: the file's docstring declares the greps PRINT-PENDING and the
first owner run calibrates them, so this is a calibrate-at-first-run
judgment, not deterministic arithmetic. Note the class spans more than the
trio: fn/i4r/long-context at 16384 since D26 are in the same posture (long-
context's 524288 window may legitimately still print it — per-lane). Fix
with R2-MAJOR-1's touch or as an explicit first-run calibration note; do not
leave the block asserting a fleet-wide expectation the rulings contradicted.

### NIT (record, coord-owned)

- `STATE.json` D27-WAVE still carries `dev_rounds: 1`, `review_rounds: 0`,
  the round-1 `last_verdict`, and no DEV-round-2 handoff line — expected
  mid-flight (coord stamps at gate), listed so it is not forgotten when the
  verdict lands.
- The pre-ruling records use "accept-and-record" for both A and C (§3
  note); a one-word disambiguation ("accept-and-record the tier AS-IS" for
  the D26-bracket phrase) could ride the next DECISIONS touch — no edit now.

## Deferred (out of scope, not part of the verdict)

- R1's deferred list stands unchanged (the `gpu-ai-radiance-q27` stale
  release names in the acceptance note's commands, tp2/acceptance 4096-era
  labeled records, `.pytest_cache` artifacts, the llama-swap evidence
  fixture seqs riders).
- `charts/llama-swap/tests/golden/` and the pre-chunk-baseline fixture carry
  `24GiB RAM prompt cache` in the **gpu-ai** fleet's own lane description —
  different fleet, not a q27-trio byte; no action.

## Commands run

`pytest charts/radiance/tests -q` ⇒ 391P/0F · `pytest charts/llama-swap/tests -q`
⇒ 521P/9S · `receipt_gate.py --commands` ⇒ rc 0 · `--gate` ⇒ rc 1 / 7 refusals ·
`radiance-q27-boot.sh` 6 ok · `radiance-runbook.sh` 5 ok · `radiance-roster.sh`
5 ok · `radiance-tp2.sh` 3 ok · `radiance-host-tuning.sh` 4 ok ·
`radiance-relocation.sh` 8 ok · `amd-gpu-naming.sh` 5 ok (all rc 0; the two
helm-guarded ones re-run with the PATH export) · `helm lint charts/radiance|llama-swap`
⇒ 0 failed · `helm template` (defaults ×2) ⇒ rc 0, no `OVERRIDE_*` ·
`charts/base -f services/gpu/prod/values.yaml` ⇒ rc 0, 0 Application docs,
seven radiance appNames · per-lane render diff HEAD-vs-worktree via
`git archive` sandbox ⇒ exactly 9 value bytes, four lanes byte-identical ·
seven composed vectors == R1 §5 · fenced-block diff (acceptance note) ⇒
25 blocks, 0 diffs; (q27-boot) 12 blocks, 1 sanctioned witness line ·
`npx aislop ci --changes` ⇒ 100, 0/0/0 · PIN-arithmetic repro: the block's
own awk on synthetic in-band prints (28/30 GiB ⇒ held24 PIN_FAIL,
held40 PIN_OK) · 24Gi/4096 sweep across charts/tests/services/custom-values,
all sites adjudicated · `git diff --numstat` scope check vs the R1 record.
