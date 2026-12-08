# REVIEW D40-WAVE — ROUND 1 (2026-12-08)

Reviewer: fresh-context subagent, whole uncommitted D40 wave (eighth radiance
release `radiance-q435` + the `radiance-q27` pack swap). Ticket cf-161, wave 17,
worktree `/home/coder/.local/share/opencode/worktree/e32e19/cf-161-chore-update-radiance-1`,
branch `cf-161-chore-update-radiance-1`, tree UNCOMMITTED (33 modified + 1
untracked = 34 paths; `git diff --stat` = 2835 insertions / 180 deletions).
Acceptance criteria = `DECISIONS.md` `## D40` (owner batched round 2026-12-08).
No tree mutation by this review except plants with cp-backup + `md5sum -c`
restore (all verified OK). Reviewer edited no code, no test, no validation file;
the only writes are this record and the `STATE.json` pointer.

## VERDICT: CHANGES-REQUESTED

**Zero MAJOR in the data/form plane.** Every ruled byte is exact, every
validation is green, and all three fail-open law catches the TEST lane claims
were re-owned and have real teeth. The one MAJOR is in rider PROSE: the wave
states, at operator-facing truth sites (including `charts/radiance/templates/NOTES.txt`,
printed on install) that q435 is "the first release whose git default boots it"
and that "SEVEN of EIGHT" releases rest at 0. The tree contradicts both —
`radiance-long-context` has carried git default `replicas: 1` since D35 and
`radiance-i4r` since D29, and the machine census is SIX of EIGHT at 0. The same
notes carry the D35/D29 riders a few lines away, so the wave self-contradicts at
the sites this ticket has repeatedly graded (D34 MAJOR-1/3, D35 MAJOR-1). Two
MINORs (a false shared-claim arithmetic line; three surplus `]` rider closers
that contradict the wave's own bracket-census claim) and four NITs.

Fix scope is comment/prose only — no ruled byte moves, so an R2 confirmation can
be cheap.

---

## 1. Validation re-run (reviewer-run, `PATH=$HOME/.local/bin` exported, `rc=$?` on its own line)

| # | Command | rc | Result | vs TEST handback |
|---|---|---|---|---|
| 1 | `python3 -m pytest charts/radiance/tests -q` | 0 | **418 passed** | 418P/0F EXACT |
| 2 | `python3 -m pytest charts/llama-swap/tests -q` | 0 | **521 passed, 9 skipped** | 521P/9S EXACT |
| 3 | `tests/notes/radiance-roster.sh` | 0 | 5 ok (T1 eight claimants, T2 eight value-bound, T5 TP1×3) | matches |
| 4 | `tests/notes/radiance-runbook.sh` | 0 | 5 ok | matches |
| 5 | `tests/notes/radiance-q27-boot.sh` | 0 | 6 ok (T2 now the whole-witness arm) | matches |
| 6 | `tests/notes/radiance-tp2.sh` | 0 | 3 ok | matches |
| 7 | `tests/notes/radiance-host-tuning.sh` | 0 | 4 ok | matches |
| 8 | `tests/notes/coder-template-push-runbook.sh` | 0 | 8 ok | matches |
| 9 | `tests/services/amd-gpu-naming.sh` | 0 | 5 ok | matches |
| 10 | `tests/services/radiance-relocation.sh` | 0 | 8 ok (p1 eight, p4 v4 pack + q435 row, p8 eight appNames) | matches |
| 11 | `tests/pipeline-models/surface.sh` (default set) | 0 | 9 ok (M1–M7) | matches |
| 12 | `tests/pipeline-models/surface.sh M9` | 0 | 1 ok — "eight-trio fleet, five strict + three named" | matches |
| 13 | `tests/pipeline-models/surface.sh M8` | 1 | **PRE-EXISTING** `M8[C05]` `.rulesync/skills/pipeline-models/SKILL.md` class-table divergence (deferred rulesync pass) | matches |
| 14 | `receipt_gate.py --commands` | 0 | command block prints | matches |
| 15 | `receipt_gate.py --gate` | 1 | DESIGNED — **EIGHT** lane-log absences (radiance, -q27, -flash-tp1, -q27-tp2, -q27-i4r, -i4r, -long-context, **-q435**) | matches (was seven) |
| 16 | `helm lint charts/radiance` | 0 | 0 failed | matches |
| 17 | `helm template charts/radiance` | 0 | 377 lines | matches |
| 18 | `python3 -c json.load(STATE.json)` | 0 | parses; D40 status `awaiting-review` | matches |
| 19 | `node -e` jsonc strip-eval | 0 | **24** radiance rows; q435 trio `0/2/0`; `limit.context 1048576` | matches (key path is `providers`, not `provider`) |
| 20 | `npx aislop ci --changes` | 0 | **score 100, 0 errors / 0 warnings**, 164 files | matches |
| 21 | `tests/notes/argocd-fanout-runbook.sh` | 1 | **PRE-EXISTING genre artifact** (r7 fences any values-bearing wave; today it names the new evidence file) | quoted, not fixed |
| 22 | `tests/notes/cf160-pointers.sh` | 1 | **PRE-EXISTING** (p3 greps the retired `.agents/loops/pipeline-dispatch.md`; `ls .agents/loops/` = `card-reconcile.md`, `pipeline-worker.md` only) | quoted, not fixed |

No deviation from the TEST handback's numbers anywhere. Honesty note on method:
the first suite pass captured `rc` through a pipe (the D40 `RC-CAPTURE TRAP`
this wave's FRICTION names); both suites were re-run standalone and the table
above carries the standalone rcs.

### Render purity (reviewer's own, HEAD-vs-worktree, CI extraction pattern)

Six frozen lanes BYTE-IDENTICAL: `radiance`, `radiance-flash-tp1`,
`radiance-q27-tp2`, `radiance-q27-i4r`, `radiance-i4r`, `radiance-long-context`.
`radiance-q27` differs in EXACTLY the ruled pack bytes: `PACK=`, `LFS_SHA=`,
`URL=`, the env `RADIANCE_MODEL_PATH` value, and the derived
`checksum/configMaps` — nothing else (10 diff lines). `radiance-q435` renders
replicas 1, image `docker.io/stilldeadcode/radiance:2.6.0`, requests
`cpu 8 / memory 24Gi / amd.com/gpu-w7900 1`, limits `cpu 8 / memory 40Gi /
amd.com/gpu-w7900 1`, EXACTLY nine env entries with `RADIANCE_MAX_NUM_SEQS`
ABSENT and `RADIANCE_MAX_MODEL_LEN 1048576`, no rope/tp-wire/placement/
host-pool/kv-resident byte anywhere.
`gpu` appset render (`helm template gpu charts/base -f services/gpu/prod/values.yaml`)
carries EIGHT radiance appName entries and its whole delta vs the same render on
HEAD values is THREE hunks (q435 entry, q27 fetch JSON + new peer JSON in the
valuesObject, q435 element block).

---

## 2. Independent byte audit vs DECISIONS D40

| Ruling | Verdict | Evidence |
|---|---|---|
| (a) q435 replicas 1 | PASS | render + parse: `replicas: 1`, dated boot-now rider at `services/gpu/prod/values.yaml:4103-4124` |
| (a) pack TRIPLE + env MODEL_PATH one file | PASS | `modelPath`/`radianceFetch.url`/`lfsSha 22a77600f3848e6697bef8ca68754bc30a5f8e51a539c4a38ae07a61c35d2c43`/env path all `qwen4-35b-a3b-iq4r-v4-df2.rad`; sha byte-matches RESEARCH:2469 + EXPLORE §Q2 |
| (a) env EXACTLY the nine | PASS | parse + render agree; no tenth entry, no absent required input |
| (a) `RADIANCE_MAX_NUM_SEQS` ABSENT | PASS (**BLOCKER-class guard met**) | machine-enforced, not just authored: PLANT A below reddens the moment a fallback-equal byte appears |
| (a) resources 8/24Gi req + 8/40Gi lim + w7900 1/1 | PASS | render |
| (a) schedulability rider arithmetic | PASS | `120 + 24 + 22.60 = 166.60 <= 172.65`, `120 + 40 + 22.60 = 182.60` (Pend class), cpu `24.94 - 8 + 8 = 24.94 <= 28`, q435↔q27 alternation — all recomputed, all correct; repeats at NOTES MEMORY MATH and the roster steady-state rows |
| (b) appset entry + hop grammars | PASS | entry key set `== {namespace, ServerSideApply, chart}` identical to the lc sibling; Application `gpu-radiance-q435` == hop host `http://gpu-radiance-q435.default.svc.cluster.local:8000` (no `/v1`); hop keys `{filters, models, proxy, timeouts}` clone the siblings, 1800/30, `"priority?": 0` |
| (c) catalog trio | PASS | `modelID == served id` on all three rows (node eval), priorities default 0 / -urgent 2 / -low 0, ctx 1048576; the NAMED-exception rider is present AND widened in the enforcers (`surface.sh:1690-1692` `NAMED_NO_CHEAP_QUEUE` three lanes; `test_catalog_family.py:209` `named_zero` three lanes) |
| (d) q27 four bytes together | PASS | `modelPath`, env value, `url`, `lfsSha 474cb9fc49714a56455a26c0ab3049bd029dc1abae31e4eb9cc66026f0edf04d` moved in one hunk set; 29,618,270,208 B; the constant split (`Q27_*` v4 / `Q27_DFLASH_*` retired) keeps the dual-edit legs live |
| (d) q27-tp2 / q27-i4r pack pins UNCHANGED | PASS | both keep `qwen3.8-27b-iq8r-dflash.rad` + `9388f4c0…`; their renders are byte-identical to HEAD; their only hunks are comment riders |
| (e) six frozen lanes comment-only or zero | PASS | zero `-` lines in those subtrees; the ONLY four `-` lines in the whole `services/gpu/prod/values.yaml` are the q27 pack bytes |
| (f) `charts/radiance/values.yaml` | PASS | 3-line delta, comment-only; the "one byte moves all seven releases" stale prose DID get its dated rider ("one byte moves all eight releases (seven until the 2026-12-08 cf-161 D40 eighth, `radiance-q435`)"); `t5_digest_ledger_region` green in the suite; **the IMAGE tag/digest ledger did NOT move** (still `2.6.0` + the D39 pair) — no BLOCKER-class surprise |

Extra checks the brief named:
- `RESTING_RADIANCE_LANES` stays **five** (`llama_swap_testlib.py:960-961`) and
  `BOOT_NOW_RADIANCE_LANES = ("radiance-q435",)` + derived
  `EVIDENCED_RADIANCE_LANES` exist as claimed; the union feeds the phantom-allowlist,
  the parity hop loop, the blast-radius carve and the golden loop, while every
  resting-posture leg still reads the five.
- **No Step-0 boot-receipt section for q435 exists** — `tests/radiance-receipt/`
  is absent entirely and the acceptance note gained only the count rider. Correct:
  receipts follow events. (adjudication (b) satisfied)
- Golden re-capture is **surgical**: 10 added lines in
  `charts/llama-swap/tests/golden/gpu.config.yaml`, the q435 peers block only.
- `evidence/radiance-q435-peers-expected.yaml` shape matches the seven siblings
  key-for-key (`filters, models_allowed, models_must_include, models_states,
  proxy, timeouts`) and lands FIRST in law order per the DEV handback.
- Riders all dated **2026-12-08** (107 stamps). The 3 `2026-12-05` and 2
  `2026-12-07` hits in added lines are era CITES inside pre-existing riders and
  guard strings (D36 cell comment, the p4 replicas message, the p4 ok-line),
  not new rulings. Correct.

---

## 3. Pressure-test of the three fail-open law catches (plants + proofs)

Plants ran on tree files with `cp` backup and `md5sum -c` restore; every restore
printed `OK`. Baselines: `values.yaml fef6f9bb9ead93673a9dcd90c3cb166f`,
`radiance_testlib.py` md5 restored identically.

**(1) authorship-by-env-parsing (`lane_authored_env_names`) — TEETH PROVEN.**
- PLANT A: authored `RADIANCE_MAX_NUM_SEQS "8"` (fallback-equal) into q435 →
  `418P` became **2 failed / 416 passed**, exactly the right two legs:
  `test_c03_rendered_env_is_the_single_sizing_authority[radiance-q435]`
  (`extra (second-channel or unmapped): {'RADIANCE_MAX_NUM_SEQS': '8'}`) and
  `test_c05_lane_composes_its_transcribed_profile[radiance-q435]`. No collateral
  red, no fail-open: authoring the fallback digit is machine-refused, so the
  BLOCKER condition (a fallback-equal 8 in the tree) cannot ship quietly.
- PLANT B: authored a REAL rope env (`RADIANCE_ROPE_SCALING "yarn:2"`) on q435 →
  `test_c04_lane_block_windows_partition_the_file` reddens
  (`Left contains one more item: 'radiance-q435'`) plus the c03 env leg. So the
  rope-authorship read is not merely prose-tolerant — it still refuses a lane
  that actually authors the token, and the ABSENCES paragraph no longer forges
  authorship (the green baseline with the paragraph present proves the
  fail-open class is closed).
- Verified the third consumer really moved to a parsed read:
  `test_receipt_gate._lane_authors_rope` now delegates to
  `receipt_gate.lane_authors_rope` (`receipt_gate.py:628-631`, parsed doc +
  `_lane_env_entries`), not a block substring.

**(2) q27-boot T2 whole-witness — TEETH PROVEN, tolerance NOT widened.**
Reviewer independently parsed the note's fenced witness and compared it to
`R.lane_rendered_config('radiance-q27')['cfg']`: `EQUAL: True` over the whole
document (`server.port/host`, and the model entry's `model` (v4), `tp`,
`max-model-len`, `max-num-seqs`, `kv-cache-dtype`, `prefix-cache-mib`,
`prefix-cache-ttl`). The leg also carries a self-proving tooth
(`tests/notes/radiance-q27-boot.sh` D40 arm): it plants
`/models/radiance/planted-stale.rad` into its own copy and exits 1 if that plant
produces no `models.*` drift — so an inert comparison cannot survive a run.
Reviewer's independent stale-path diff confirms the drift key would be reported.

**(3) D29 one-boot law as "one-110+-class + small-class exception AS DATA" — TEETH PROVEN.**
- PLANT C1 (tree only): `radiance-i4r` replicas `0 → 1` →
  `test_c05_lane_rests_at_zero_replicas[radiance-i4r]` reddens
  ("a resting lane that boots steals the cards").
- PLANT C3/E (authority + spec kept consistent, so a second LARGE boot is legal-
  looking): `I4R_APP_NAME: 1` in `D29_DEFAULT_REPLICAS` + its `resting: False` →
  `test_d29_default_shape_boots_exactly_one_lane` reddens at the CLASS assert:
  `booted lanes ['radiance-i4r','radiance-long-context','radiance-q435'] carry 2
  110+-class rows, want EXACTLY one` (`test_resting_lanes.py:323`), plus the
  per-lane default leg. The law is NOT satisfied by "any replicas-1 combination".
- PLANT D: `radiance-q27` (a TP1 lane whose ruled default is 0) flipped to 1 →
  THREE legs redden (`test_c03_render_holds_the_pinned_invariants[q27]`,
  `test_c15_q27_pod_rests_at_zero_replicas`,
  `test_c04_no_lane_marked_up_for_the_w7900_move`) — the new
  `ruled = R.D29_DEFAULT_REPLICAS.get(lane, 0)` exemption is derived and admits
  ONLY the ruled byte.
- PLANT F: the ruled byte itself drifts (`q435 replicas 1 → 0`) →
  `test_d29_booted_lane_defaults_to_one_replica[radiance-q435]` reddens AND both
  bash guards redden (roster T2 drift, relocation p4) — the exception is bound in
  three independent authorities, not recited.
- PLANT G: `q435 requests 24Gi → 22Gi` →
  `test_d10_held_memory_pair_is_unmoved_in_the_values_file[radiance-q435-24Gi-40Gi]`
  + `test_c05_lane_pair_is_guaranteed_on_the_renamed_pool[radiance-q435]` redden,
  roster + relocation guards rc 1. The ruled Burstable pair is pinned.
- PLANT H: stripped the `502` sentence from a lane's block AND hop →
  `test_c05_lane_region_carries_the_idle_and_scale_laws[radiance-q27-tp2]`
  reddens, so the widened read (block OR hop) still refuses a lane silent on
  both surfaces.

**27.58-vs-27.59 tolerance leg (`test_q27_lane.py:462-483`) — claim VERIFIED in
code.** `gib_exact = 29_618_270_208 / 2**30 = 27.58416`; the arm accepts a GiB
figure only within `0.01`. Reviewer computed the refusals: `27.58`/`27.59` pass,
the retired `28.76` and `18.05` pairs fail the window (1.18 / 9.53 away) — the
handoff's claim is exactly what the code does, and the raw-byte arm is a real
`re.search` on the comma-tolerant constant.

---

## 4. Findings

### MAJOR-1 — false boot-now superlative and false never-default count at operator-facing truth sites (comment-only fix)

The tree's machine census is **SIX lanes at 0, TWO at 1** (`radiance-long-context`
since D35, `radiance-q435` since D40; verified by parsing
`services/gpu/prod/values.yaml`). These sentences are therefore false, and each
is contradicted by the D29/D35 riders carried by the same file a few lines away:

- `charts/radiance/templates/NOTES.txt:46-47` — "It is also the first release
  whose git default boots it: replicas 1 by owner ruling, **where every earlier
  release rested at 0** until an operator scaled it up." (long-context reached 1
  by ruling, in git, at D35 — not by an operator scale act; NOTES:97 itself
  carries "THIS lane is the DEFAULT BOOT now — replicas 0 -> 1".)
- `charts/radiance/templates/NOTES.txt:102` — "and the first release whose git
  default boots" (same claim inside the printed-on-install release list).
- `.agents/notes/radiance-multi-instance-roster.md:362-363` — "the count is now
  **SEVEN of EIGHT at 0**" and "`radiance-q435` is the fleet's **one** release
  whose git default boots it BY RULING" (the roster's own table reads
  `| radiance-long-context | 2 | 1 |` at :84).
- `.agents/notes/radiance-multi-instance-roster.md:48` — "the first row whose
  Replicas cell reads 1 as a git default BY OWNER RULING rather than after a
  scale act" (the long-context cell already reads 1 by owner ruling).
- `.agents/notes/radiance-multi-instance-roster.md:86` (q435 row) — "the FIRST
  row in this table to ship booted by rule rather than by a later scale act".
- `charts/radiance/tests/radiance_testlib.py:1287` and `:1469` — "the fleet's
  first lane to ship at 1 by ruling" (twice, in the `Q435_REPLICAS` and `LANES`
  riders).
- `services/gpu/prod/values.yaml:4062` ("the first booted at replicas 1 by owner
  ruling rather than by a later scale act") and `charts/radiance/templates/NOTES.txt:101`
  ("the first model on a pack no other lane fetches" is true; keep it).

**Byte-level ask.** State the fact the tree supports: q435 is the first lane
whose **landing commit** carries `replicas: 1` (D29/D35 flipped existing lanes);
the fleet now boots **two** lanes — `radiance-long-context` (the one 110+-class
boot) and `radiance-q435` (the small-class boot-now) — so the never-default law
reads "**SIX of EIGHT** at 0". Keep every existing word as dated era record and
add the correction in-bracket (annotate-never-rewrite), at: NOTES.txt:46-47,
NOTES.txt:102, roster :48, :86, :362-363, radiance_testlib :1287, :1469, values
:4062. `test_resting_lanes.py:316-318`/`test_w7900_reprice.py:178-184`/the two
guard ok-lines already say the TRUE shape ("one 110+-class + one dated
small-class boot-now") — align the prose to them, not the reverse.

### MINOR-1 — false shared-claim arithmetic in the q435 pack paragraph

`services/gpu/prod/values.yaml:4089-4091`: "**210.19 GiB written, 181.43 GiB of
it served** by the lanes that exist." `181.43 = 210.19 − 28.76`, i.e. the line
treats the retired `qwen3.8-27b-iq8r-dflash` pack as unserved — but D40 leaves
`radiance-q27-tp2` and `radiance-q27-i4r` ON that file (the rider 60 lines
earlier and at :2775/:2975 says so, and their renders prove it), so all four
packs are served and written == served == 210.19 GiB of the 300 GiB claim.
**Ask:** replace the served figure with 210.19 (or state "210.19 written, all of
it still served — the dflash file by the two TP2 siblings"), and drop the
"kept on disk until the owner's U-3 df-check retires it" framing for that file,
which only fits a genuinely unclaimed file. Same sentence family at :4090.

### MINOR-2 — three surplus `]` rider closers; the wave's bracket-census claim is not met there

`radiance_testlib.py` is the only touched file whose bracket census is NOT
net-shift 0 (added lines: 17 `[` / 20 `]`). Each of the three new riders closes
its bracket right after the date tag (`# [2026-12-08 cf-161 D40, dated]: …`) and
then closes AGAIN at the rider's end — an unmatched closer at:
`radiance_testlib.py:413` (`… the two TP2 siblings still serve.]`), `:1472`
(`… (q435 UP == q27 REST on the one card).]`), `:1518`
(`… boot-now — the shape leg derives the split.]`). This is exactly the
D34-CARRIED / D35-CLOSED class (`MINOR-3 receipt_gate :38-41 unmatched ]`,
"one-bracket-per-ruling"). Comments never parse and no gate catches it — the
FRICTION law puts it in the reviewer battery. **Ask:** one-char fix at each site
(either open the rider as `[2026-12-08 cf-161 D40, dated: …]` or drop the
trailing `]`), then re-state the census in the R2 hand-back.
All other touched files are net-shift 0 per class (verified whole-file balances
HEAD vs worktree for `[]` and `()` on all 34 paths).

### NIT-1 — the pack size is quoted as `27.59 GiB`; the exact quotient is `27.58`

`services/gpu/prod/values.yaml:2224` ("Size moves 28.76 -> 27.59 GiB"), `:4090`
("the 27.59 GiB v4 replacement"), `radiance_testlib.py:419` (`# ~27.59 GiB`).
`29,618,270,208 / 2^30 = 27.5842`. `.agents/notes/radiance-q27-boot.md:96`
already discloses both figures honestly, and the ledger leg tolerates the
hundredth by design, so this is presentation only. **Ask (optional, next touch):**
write `~27.58 GiB` or carry the boot note's "(exact quotient 27.58)" clause at
the three sites. No test change.

### NIT-2 — planning narration in shipped comments

`services/gpu/prod/values.yaml:918` ("the evidence file lands in this wave's
test lane, law order first") and the trio-scope riders at `:2231-2233`,
`:2775-2780`, `:2970-2976` ("a trio move rides/is one later wave", "the ledger"
of a wave that does not exist yet), plus
`.agents/notes/radiance-multi-instance-roster.md:355` ("the guard-side re-pin is
the same wave's test-lane authority move"). That is the author's roadmap, not a
fact about the bytes it sits on, and the durable home is DECISIONS/STATE.
**Ask:** keep the ruled scope sentence ("the ruling names the q27 block; these
two keep the dflash file", which is true at this layer) and drop the
future-wave/who-edits-what clauses. Non-blocking.

### NIT-3 — `lane_authored_env_names` has one caller

FRICTION's law says "authorship questions read the PARSED env
(`radiance_testlib.lane_authored_env_names`)"; the helper is called once
(`test_rope_channel.py:185`) while `test_lane_prose_authority.py:333` uses its
own `re.search(r"name:\s*ROPE…")` over block text and `test_receipt_gate.py:164-179`
routes through `receipt_gate.lane_authors_rope`. All three reads are correct
(PLANT B proves it) — this is only a note that the single-source wording is
looser than the law text suggests. No action required in this wave.

### NIT-4 — guard ok-line length drift

`tests/notes/radiance-roster.sh:419` and `tests/services/radiance-relocation.sh:326`
ok-lines grew past the ~160-column house norm while staying single-line (no
continuation risk). Cosmetic.

---

## 5. Deferred (outside the wave diff — quoted, NOT fixed, per role law)

All three are PRE-EXISTING and none of their files appears in `git status`:

1. `tests/pipeline-models/surface.sh M8` → `M8[C05]`:
   `.rulesync/skills/pipeline-models/SKILL.md` (+ `.opencode` twin) still carry
   the pre-C04 route cells — the deferred rulesync pass (same class graded at
   D36/D39). `git status --porcelain .rulesync .opencode/skills` = EMPTY.
2. `tests/notes/argocd-fanout-runbook.sh r7` → genre artifact: it fences any
   change set beyond notes+plans+tests, so any values wave trips it by
   construction; today it names the new evidence file.
3. `tests/notes/cf160-pointers.sh p3` → greps the retired
   `.agents/loops/pipeline-dispatch.md` (deleted by cf-140 Q-B).

Reviewer re-ran all three and quoted the exact failure text; no fix attempted.

---

## 6. Commands run (RESULT mirror)

`pytest charts/radiance/tests -q` => pass (418/0) · `pytest charts/llama-swap/tests -q`
=> pass (521/9S) · 8 guards (roster, runbook, q27-boot, tp2, host-tuning,
coder-template, amd-gpu-naming, relocation) => pass · `surface.sh` default =>
pass (9 ok) · `surface.sh M9` => pass · `surface.sh M8` => fail PRE-EXISTING ·
`receipt_gate --commands` => pass · `receipt_gate --gate` => fail DESIGNED
(eight absences) · `helm lint`/`template charts/radiance` => pass · `json.load`
STATE => pass · jsonc node eval => pass (24 rows, 0/2/0, 1048576) · `npx aislop
ci --changes` => pass (100, 0e/0w, 164 files) · 8 lane renders HEAD-vs-WT =>
pass (6 byte-identical, q27 = 4 pack bytes + derived checksum, q435 new) · gpu
appset render vs HEAD => pass (three hunks, eight radiance entries) · plants
A/B/C1/C3-E/F/G/H => all failed-as-designed, all md5 restores OK ·
`argocd-fanout r7` + `cf160-pointers p3` => fail PRE-EXISTING (quoted).
