# D27-WAVE — confirmation review, round 3 (2026-12-03, solo)

Reviewer: fresh session, no history. Scope (per launch brief): the round-3
TEST-lane micro-fix on the UNCOMMITTED D27 wave (`cf-161-chore-update-radiance-1`,
worktree = session dir) — R2-MAJOR-1 (held literals + import-time cross-check)
and the R2-MINOR-1 calibration disposition, verified in `receipt_gate.py` vs
HEAD, both teeth OWNED-re-run, behavior inertness, battery smoke, disposition
match. This review planted twice (brief-directed, §2) and restored both files
byte-identically (md5-proven); it wrote only this file.

## Verdict

**APPROVED — the D27 wave is COMMIT-READY as it stands.**

R2's stated condition was: "three digits + an import-time
held-vs-Q9_PAIR_TABLE cross-check, then the wave is commit-ready as-is."
Both halves landed exactly, both teeth are proven in both directions, the
executable surface is byte-inert everywhere else, the battery is exact, and
the round-2 rider that R2 found false (`radiance-q27-boot.md:351` — "console
and gate moved to 40Gi/16384 together") is now TRUE at the arithmetic it
cites. No blocker, no major, no minor. Three nits (§6), all non-blocking and
none requiring a wave edit.

## 1. Diff-scope of `charts/radiance/tests/receipt_gate.py` vs HEAD — EXACT

`git diff --numstat` = **50/8**, exactly **four hunks** (arithmetically
closed: 1+4+3+0 = 8 deletions; 1+9+10+30 = 50 additions). AST diff of the
module body: HEAD 44 → CUR 50 statements; the ONLY changed nodes are the two
string-valued Assigns (`ITEMS` — the R1-approved item-4 description; and
`RECEIPT_COMMAND_BLOCK`) plus SIX new statements forming the cross-check
(try-import, four `_HELD_BAND` assigns, validation for-loop). Nothing else in
the file differs.

- **(a) Three held rows 24→40 + dated comment, inside the script string —
  VERIFIED inert.** Per-line extraction of `RECEIPT_COMMAND_BLOCK` (HEAD vs
  worktree, AST-parsed string values, unified diff with zero context) shows
  the block's changed lines are EXACTLY: the spec-paragraph comment extension
  (six bash-`#` lines — shell-inert, and the "24 -> 40" prose it adds is
  comment text that the `_specs` regex cannot match — the regex needs the
  quoted `name|digits|id|digits` shape), the three spec data rows
  (`radiance-q27|24→40`, `radiance-q27-tp2|24→40`, `radiance-q27-i4r|24→40`
  — for-loop DATA, not commands), the item-6 comment bracket (nine inert
  comment lines), and the WARN_MISSING echo wording (§c). The executed command
  bytes are untouched: the **whole item-4 section, comment through both awk
  invocations, is byte-identical** (`'BEGIN { print (h - p >= 4) ? "y" : "n" }'`
  and the diff-print awk: 1 occurrence each, HEAD and current; section
  string-equality verified programmatically). Held rows ARE data — confirmed
  by extraction, not by eye.
- **(b) The new import-time cross-check — VERIFIED present and shaped as
  prescribed.** `receipt_gate.py:415-443`: guarded `import radiance_testlib`
  whose `except ImportError` re-raises a NAMED `ImportError` ("absence is not
  a pass (D49)" — no import, no gate); `_HELD_BAND` built from
  `Q9_PAIR_TABLE` + the three lane MEMORY constants (`Q27_I4R_MEMORY` 40Gi,
  `I4R_MEMORY` 110Gi, `LONGCTX_MEMORY` 110Gi) — line-for-line the SAME mapping
  `test_d10_no_memory_move.py:67-72` uses (table comprehension + the same
  three keyed overrides), with `int(x[:-2])` casting the `Gi` scalars. Then
  per-row enumeration: a membership assert (names the orphan lane) and an int
  equality assert with a named fix message ("fix the literal or the table,
  never both wrong"). Derived band = {110, 40, 110, 40, 40, 110, 110} == the
  seven spec rows exactly (program-checked). This is the ctx-precedent shape
  (the C01 AC6 cross-check immediately above it) applied to the `held` field —
  exactly the fix R2 specified, and it retires R1's NIT-3 worry for this table.
- **(c) Item-6 calibration — markers byte-identical, echo wording only.**
  `echo "ITEM6: WARN_OK $wline"` byte-identical (1 occurrence each side); the
  WARN_MISSING echo's marker-and-message prefix `echo "ITEM6: WARN_MISSING no
  prefix-cache tier warning in the boot log` byte-identical (1 each side);
  ONLY the trailing parenthetical changed: `(expected at $ctx)` →
  `(print-pending calibration, ctx $ctx)`.

No `24Gi/110Gi` literal survives anywhere in the file (grep-verified).

## 2. Both teeth — OWNED re-run, both die naming the row, restores clean

Procedure per the round's FRICTION law: `rm -rf __pycache__` before EVERY
planted and restored import (both plants are deliberately same-size —
`40→24` and `40Gi→36Gi` — so the mtime+size trap is live on both).

- **Tooth (a) — plant held row `radiance-q27|40→24`** in receipt_gate.py:
  import dies: `AssertionError: D27: the block spells radiance-q27 held 24
  GiB but the ruled band says 40 — fix the literal or the table, never both
  wrong`. Restore: md5 `8defa86082bc026ab43b388946b9444c` — matches pre-plant.
- **Tooth (b) — plant table `"radiance-q27": ("40Gi→36Gi","…")`** in
  radiance_testlib.py: import of receipt_gate dies, python rc=1:
  `AssertionError: D27: the block spells radiance-q27 held 40 GiB but the
  ruled band says 36 — fix the literal or the table, never both wrong`.
  Restore: md5 `76b82ff2d03a81b8944d101a5131204d` — matches pre-plant.
  Import green after restore (`import OK` printed).

Drift on EITHER spelling of the fact — the block literal or the ruled table —
dies at import, naming the lane and quoting both numbers. The class R2-MAJOR-1
was made loud-by-construction, confirmed by my own hands.

## 3. Behavior inertness — EXACT

- `lane_max_num_seqs`, `chart_seqs_fallback`, `gate`, `_item_line` — and all
  ten other module functions (`lane_ctx`, `_pool_diags`, `_fn_smoke_diags`,
  `_read_chart_text`, `_read_services_doc`, `lane_authors_rope`,
  `_lane_env_entries`, `read_configured_max_num_seqs`, `main`,
  `_default_logs_dir`) — **byte-identical vs HEAD** (AST source-segment
  equality, all 14).
- `--commands` rc **0**; the printed block shows all three trio rows at
  `held 40` and the header echo `held $held GiB` is dynamic — R2's stale
  header echo rides the corrected data.
- `--gate` rc **1**, exactly **7** per-lane refusals (seven lanes,
  absence-not-a-pass — the shape R1/R2 certified).
- Held=40 arithmetic across the funded band: the shipped awk's own clause
  returns y (PIN_OK) at 27.25, 28, 30, 32, and 36 — 40−36 = 4 still holds;
  no false PIN_OK at the top of the band either.
- Import cost: warm `radiance_testlib` import **29.6 ms** — the in-code
  "0.03 s at import" claim verified; the cross-check adds six module
  statements of integer dict lookups.

## 4. Battery smoke — solo, `export PATH=$HOME/.local/bin:$PATH`, all exact

| Command | Result |
|---|---|
| `pytest charts/radiance/tests -q` | **391 passed / 0 failed** (29.6 s) |
| `tests/notes/radiance-q27-boot.sh` | rc **0** |
| `tests/notes/radiance-runbook.sh` | rc **0** |
| `tests/notes/radiance-roster.sh` | rc **0** |
| `npx aislop ci --changes` | **0 errors / 0 warnings / 0 fixable**, 163 files |
| `helm lint charts/radiance` | rc **0** |

(The llama-swap suite and the remaining guards are byte-frozen since R2's
exact re-run — round 3 touched only receipt_gate.py — so the brief's smoke
set is the right scope; this review ran it solo and every figure matches.)

## 5. Item-6 disposition vs the R2 prescription — MATCH

R2-MINOR-1 prescribed: "Fix with R2-MAJOR-1's touch or as an explicit
first-run calibration note; do not leave the block asserting a fleet-wide
expectation the rulings contradicted." Round 3 took BOTH branches in the one
touch: the script comment now carries an explicit D27/R2-MINOR-1
PRINT-PENDING + first-run-calibration bracket (WARN_MISSING = calibration
observation, not lane defect, until the print adjudicates PER LANE — the
long-context 524288 may legitimately still print it; a WARN_OK at a 16384
lane is record-only until calibrated), and the only executable assertion of
the expectation — the `(expected at $ctx)` parenthetical in the WARN_MISSING
receipt line — is gone, replaced by `(print-pending calibration, ctx $ctx)`.
The D49 law is untouched: the gate still refuses on WARN_MISSING (absence is
never a pass) — what changed is the artifact's CLAIM about that marker, from
expectation to pending calibration, which is exactly the posture the file's
docstring has always declared ("the first owner run calibrates the greps").

## 6. Nits (non-blocking; no wave edit wanted)

- **NIT-1 (pre-existing, next test-lane touch):** two stale fleet-count
  phrases survive in strings round 3 did not need to touch — ITEMS item 3's
  "…is the machine bar — all five lanes" and the PASS print's "held on all
  five lanes" (the fleet is seven since C04). Era wording, pre-dates D27,
  rides the next legitimate touch with a dated rider — NOT this wave.
- **NIT-2:** `int(req[:-2])` assumes the repo's exact `Gi` suffix; a `GiB`/
  `Mi` spelling would raise ValueError at import — a loud, import-dying
  failure (the right direction), so this is wording-fragility only.
- **NIT-3 (coord-owned, re-riding R2):** `STATE.json` D27-WAVE still carries
  `dev_rounds: 1`, `review_rounds: 0`, the round-1 `last_verdict` — coord
  stamps at this gate. (STATE numstat 18/0 vs R2's 14/0 is exactly those
  handoff lines landing — clean.)

## Deferred (unchanged)

R1's and R2's deferred lists stand verbatim (stale release names in the
acceptance note's commands, tp2/acceptance labeled records, `.pytest_cache`,
llama-swap evidence-fixture seqs riders, the gpu-ai fleet's own 24GiB lane
description, allocatable-fixture next-touch, the D26 next-touch riders).
Nothing new to add.

## Commands run

`git diff HEAD --numstat`/hunk-audit receipt_gate.py ⇒ 50/8, 4 hunks ·
AST function-byte-identity ×14 vs HEAD ⇒ all IDENTICAL · RECEIPT_COMMAND_BLOCK
line-diff ⇒ 4 classes, all declared · item-4 awk section string-equality ⇒
identical · module AST stmt-diff ⇒ 44→50, changed nodes exactly ITEMS +
block + 6 new · `_specs`/`_HELD_BAND` programmatic equality ⇒ 7/7 · tooth (a)
plant/restore ⇒ AssertionError names radiance-q27, md5 8defa860… restored ·
tooth (b) plant/restore ⇒ rc 1, names radiance-q27, md5 76b82ff2… restored ·
warm import 29.6 ms · `--commands` ⇒ rc 0, trio rows 40 · `--gate` ⇒ rc 1, 7
refusals · awk clause at held=40 over 27.25–36 ⇒ PIN_OK band-wide ·
`pytest charts/radiance/tests -q` ⇒ 391P/0F · q27-boot/runbook/roster ⇒ rc 0
×3 · `npx aislop ci --changes` ⇒ 0/0/0, 163 files · `helm lint
charts/radiance` ⇒ rc 0 · numstat cross-check vs the R1/R2 records ⇒
round-3 byte-scope = receipt_gate.py alone · `git status` ⇒ 17 wave files +
review files only, plants left zero residue.
