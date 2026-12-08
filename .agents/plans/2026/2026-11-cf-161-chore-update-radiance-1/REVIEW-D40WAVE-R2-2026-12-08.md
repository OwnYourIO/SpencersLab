# REVIEW D40-WAVE — ROUND 2 (confirmation pass, 2026-12-08)

Reviewer: fresh-context subagent. Scope: confirm R1's three findings CLOSED and
prove the DATA PLANE DID NOT MOVE in the prose fix round. Ticket cf-161, wave 17,
worktree `/home/coder/.local/share/opencode/worktree/e32e19/cf-161-chore-update-radiance-1`,
branch `cf-161-chore-update-radiance-1`, tree UNCOMMITTED (33 modified + 2
untracked: `charts/llama-swap/tests/evidence/radiance-q435-peers-expected.yaml`
and the R1 record). `git diff --stat` = 2857 insertions / 180 deletions.
Acceptance = `DECISIONS.md` `## D40`; R1 asks = `REVIEW-D40WAVE-R1-2026-12-08.md`.
Reviewer wrote NOTHING but this record and the `STATE.json` review pointer; no
git checkout/stash/restore/clean was run; guards run as `bash <path>` (mode 0644).

## VERDICT: APPROVED

All three R1 findings are CLOSED at the bytes, the two self-found extra sites are
truthful, the false-superlative class has **zero live survivors** in the tree, the
bracket census is repaired (net-0 per class on every touched file, no new negative
excursion), and the data plane is machine-proven unmoved: the whole-wave non-comment
change set is EXACTLY the sanctioned list, the parsed-document deltas are 37 added +
4 changed + 0 removed leaves in `services/gpu/prod/values.yaml` and 24 added + 0
changed + 0 removed in the jsonc, six frozen lanes render BYTE-IDENTICAL to my own
HEAD-baseline renders, and the chart-default render is byte-identical too.
Battery EXACT. Three new presentation NITs (hundredth-of-a-GiB class), non-blocking.

---

## 1. Closure table

| Finding | Status | Verified how (at the bytes) |
|---|---|---|
| **MAJOR-1** false boot-now superlative / false never-default count | **CLOSED** | Read every site: `NOTES.txt:43-55` era marker now reads "the first release whose LANDING COMMIT carries 1 (D29 and D35 raised two existing releases from 0 to 1 by ruling in later commits…)" and "The fleet therefore boots TWO releases by default — radiance-long-context, the one 110+-class boot, and this lane, the dated small-class boot-now — and SIX of the eight rest at 0"; `NOTES.txt:102-107` release-list line carries the same landing-commit form + "(the depth lane has carried the git default 1 since D35)"; roster `:45-53` heading rider "first row whose Replicas cell reads 1 in its LANDING COMMIT BY OWNER RULING"; roster `:87` q435 row "the FIRST row in this table whose landing commit ships it booted by rule (the long-context cell moved 0 -> 1 by the D35 ruling and the i4r cell by D29…)"; roster `:363-369` never-default rider "the machine census is SIX of EIGHT at 0 — radiance-long-context has carried the git default 1 since D35 — and radiance-q435 is the first release whose LANDING COMMIT carries 1 BY RULING"; `radiance_testlib.py:1286-1290` (`Q435_REPLICAS`), `:1469-1474` (`LANES` resting rider), `:1511-1521` (`D29_DEFAULT_REPLICAS`) all in the landing-commit form; values `:4058-4067` eighth-release header; `.opencode/opencode.jsonc:1047-1052`. The wording matches the guards' own truth (`surface.sh` M9 ok-line "five strict trios + three named", `test_resting_lanes` one-110+-class + dated small-class boot-now). Machine census independently re-derived by parsing `services/gpu/prod/values.yaml`: 8 radiance lanes, SIX at 0, TWO at 1 (`radiance-long-context`, `radiance-q435`) — the prose now states exactly this. |
| MAJOR-1 extra site 1 — values boot-state rider | **CLOSED** | `services/gpu/prod/values.yaml:4106-4109`: "This is the first time a radiance lane's LANDING COMMIT carries replicas 1 BY RULING (D29 and D35 raised existing lanes from 0 to 1 in later commits, not by a scale act)". Truthful against the census. |
| MAJOR-1 extra site 2 — jsonc "only release that BOOTS at 1" | **CLOSED** | `.opencode/opencode.jsonc:1047-1050`: "it is one of TWO releases that BOOT at replicas 1 by owner ruling (radiance-long-context since D35, this lane since D40) and the first whose LANDING COMMIT carries 1". |
| MAJOR-1 — the 'loud 502 peer-proxy error' clause (dropped by the fix's own rewrite, re-added) | **PRESENT** | `jsonc:1050-1052` "so its hop serves from the first sync rather than answering the loud 502 peer-proxy error / its resting siblings do." The repair is a separate lane script (`/tmp/opencode/fix_jsonc_idle.py`, prose-only, anchor-count-1 guarded) — read and confirmed. |
| False-superlative class, tree-wide | **NO SURVIVOR** | Grep of the five named patterns + 17 sibling phrasings ("first lane whose git default", "only lane that boots", "seven of the eight", "every earlier release rested", "first booted at replicas 1", "fleet's first lane to ship at 1", `(first|only)…booted by rule|landing commit`) over `charts/`, `services/`, `.agents/notes/`, `.opencode/`, `tests/`: zero live hits. Whole-repo sweep returns only two DOC-PLANE quotes of the finding itself — `STATE.json:353` (the R1 pointer) and `REVIEW-D40WAVE-R1-2026-12-08.md:19,214` — which are records, not claims. The one `seven of eight` hit elsewhere (`test_receipt_gate.py:394-396`) is the near-full-SESSION admission smoke, not the replicas census. |
| **MINOR-1** false shared-claim arithmetic | **CLOSED** | `services/gpu/prod/values.yaml:4088-4093`: "both 27B files (the 28.76 GiB iq8r-dflash pack, still the live pack of radiance-q27-tp2 and radiance-q27-i4r — this ruling moves only the q27 lane off it — plus the 27.58 GiB v4 replacement) and this pack's 40.52 GiB: 210.19 GiB written, and all of it served, because every file on the face is at least one lane's live pack." The "kept on disk until U-3" framing is gone here and survives ONLY where it is true: `values.yaml:2225-2226` (the q27 lane's own pack-swap rider) — repo-wide grep for `kept on disk|stays on the|df-check` returns that site, the q27 boot note `:101` (same true claim, doc plane), and unrelated files. Renders back the claim: `radiance-q27-tp2` and `radiance-q27-i4r` both still carry `qwen3.8-27b-iq8r-dflash.rad` + lfs `9388f4c0…`. |
| **MINOR-2** three unmatched `]` rider closers | **CLOSED** | The three sites now end without the surplus closer: `radiance_testlib.py:413` ("…the two TP2 siblings still serve."), `:1474` ("…(q435 UP == q27 REST on the one card)."), `:1521` ("…the shape leg derives the split."). Each rider's `[` is closed by its own date tag (`[2026-12-08 cf-161 D40, dated]:`), so the one-bracket-per-ruling shape holds. Census re-run by the reviewer (see §2). |
| **NIT-1** 27.59 → 27.58 at three sites | **CLOSED** | `values.yaml:2224` ("Size moves 28.76 -> 27.58"), `values.yaml:4091` ("the 27.58 GiB v4 replacement"), `radiance_testlib.py:419` ("~27.58 GiB (exact quotient; HF tree API)"). RESEARCH.md untouched (append-only law). |
| **NIT-2** planning narration in the jsonc trio commentary | **CLOSED at the briefed site** | The "ACCEPTED_LOW_TIES and the M9 frozen delta re-freeze in this wave's test lane" clause is gone from `jsonc:1023-1036` (the commentary now runs "…which the ruling declined. The zero-low set is five lanes, so…"). The values.yaml `:2230`/roster `:356` later-wave clauses were explicitly outside this round's brief and remain — NITs never block, and R1 graded them non-blocking. |
| NIT-3 / NIT-4 | **REFUSED per brief** | Not re-litigated in R2 (helper-caller wording, guard ok-line length). |

## 2. Bracket census (reviewer-run, whole-file counts + depth trace)

Per-class open/close/min-depth/end-depth on the current bytes, and the delta vs HEAD:

| File | `[]` cur | `()` cur | `{}` cur | delta vs HEAD (open,close,end-depth) |
|---|---|---|---|---|
| `charts/radiance/tests/radiance_testlib.py` | 379/378 min0 end1 | 1408/1408 min0 end0 | 253/253 min0 end0 | `[]` (17,17,0) · `()` (75,75,0) · `{}` (11,11,0) |
| `charts/radiance/tests/receipt_gate.py` | 137/137 min0 end0 | 485/485 min0 end0 | 130/129 min0 end1 | (2,2,0) · (6,6,0) · (0,0,0) |
| `services/gpu/prod/values.yaml` | 158/153 min0 end5 | 969/968 min0 end1 | 37/37 min0 end0 | (3,3,0) · (56,56,0) · (0,0,0) |
| `charts/radiance/values.yaml` | 34/34 min0 end0 | 161/162 **min-1** end-1 | 32/32 min0 end0 | (0,0,0) · (1,1,0) · (0,0,0) |
| `charts/radiance/templates/NOTES.txt` | 48/47 min0 end1 | 90/90 min0 end0 | 11/11 min0 end0 | (6,6,0) · (6,6,0) · (0,0,0) |
| `.agents/notes/radiance-multi-instance-roster.md` | 61/60 min0 end1 | 227/228 **min-1** end-1 | 1/1 min0 end0 | (5,5,0) · (20,20,0) · (0,0,0) |
| `.opencode/opencode.jsonc` | 102/102 min0 end0 | 186/186 min0 end0 | 366/366 min0 end0 | (6,6,0) · (9,9,0) · (12,12,0) |

Read: the wave's added brackets are net-0 per class in every file (equal opens and
closes), every whole-file end-depth equals its HEAD value, and **no negative
excursion was introduced**. The two `min-1` traces are HEAD content, byte-for-byte:
`charts/radiance/values.yaml` at HEAD already reads `160/161 min-1 end-1` and the
roster note `207/208 min-1 end-1` — the wave added a balanced pair to each.
`radiance_testlib.py`'s whole-file `[]` +1 (end depth 1) is likewise HEAD's own
shape (HEAD `362/361`); its added count is now 17/17 where R1 found 17/20 — the
exact repair MINOR-2 asked for.

## 3. DATA PLANE DID NOT MOVE — the load-bearing proof

A prose round on an UNCOMMITTED tree has no pre/post snapshot of its own, so the
proof is two-sided and both sides are machine-run by this reviewer:

**(a) The whole-wave non-comment change set is EXACTLY the sanctioned list.**
Machine classification of every `+`/`-` line in `git diff` (comment = line whose
first non-space token is `#` / `//`):

| File | non-comment `+`/`-` lines | What they are |
|---|---|---|
| `services/gpu/prod/values.yaml` | 62 | q435 `charts:` entry · q435 peers hop · q435 lane subtree · the 4 q27 pack lines — nothing else |
| `.opencode/opencode.jsonc` | 21 | the three `qwen4-35b-radiance*` catalog rows only |
| `charts/radiance/values.yaml` | **0** | comment-only |
| `charts/radiance/templates/NOTES.txt` | 0 template-action lines | prose only (grep for `{{`/`}}`/`$` in the diff: no hit) |
| `.github/workflows/radiance-render-tests.yaml` | 1 added step | the eighth extraction+render pair (`python3` subtree dump → `helm template`), same grammar as the seven siblings, trigger paths untouched |

Parsed-document deltas (independent of line shape — `yaml.safe_load` / comment-stripped
`json.loads`, HEAD vs worktree):

- `services/gpu/prod/values.yaml`: **4 changed leaves** (all four q27 pack bytes:
  `modelPath`, env `RADIANCE_MODEL_PATH`, `radianceFetch.url`, `radianceFetch.lfsSha`),
  **0 removed leaves**, **37 added leaves** = `charts:` entry 3 + peers hop 5 +
  lane subtree 29. No other leaf in the file moved.
- `.opencode/opencode.jsonc`: **0 changed**, **0 removed**, **24 added** — every one
  inside the three new `qwen4-35b-radiance*` rows. So the fix's jsonc lines are
  provably comment-only (this independently confirms the fix round's own sha-equality claim).

**(b) Every ruled byte re-verified at the current tree (reviewer's own renders).**
`helm lint charts/radiance` rc 0; `helm template charts/radiance` rc 0 (377 lines),
and that default render is **BYTE-IDENTICAL** to the same render on my HEAD chart
copy. Eight CI-shape lane renders (the shipped extraction idiom) all rc 0:

- **Six frozen lanes BYTE-IDENTICAL** vs my own HEAD-baseline renders (built from the
  verified HEAD tree copy at `/tmp/opencode/d40-head`, md5-matched against
  `git show HEAD:` on three files): `radiance`, `radiance-flash-tp1`, `radiance-q27-tp2`,
  `radiance-q27-i4r`, `radiance-i4r`, `radiance-long-context`.
- `radiance-q27`: delta = `PACK=`, `LFS_SHA=`, `URL=`, the env `RADIANCE_MODEL_PATH`
  value and the derived `checksum/configMaps` — nothing else. v4 triple confirmed:
  `qwen3.8-27b-iq8r-v4.rad` + lfs `474cb9fc49714a56455a26c0ab3049bd029dc1abae31e4eb9cc66026f0edf04d`.
- `radiance-q27-tp2` / `radiance-q27-i4r`: still carry the dflash pin
  (`qwen3.8-27b-iq8r-dflash.rad`, lfs `9388f4c0…`), replicas 0 both.
- `radiance-q435`: `replicas: 1`, image `docker.io/stilldeadcode/radiance:2.6.0`,
  requests `cpu 8 / memory 24Gi / amd.com/gpu-w7900 1`, limits `cpu 8 / memory 40Gi /
  amd.com/gpu-w7900 1`, **exactly 9 env entries** (`MODEL_PATH`, `KV_CACHE_DTYPE i8`,
  `SERVED_ID qwen4-35b-radiance`, `TP 1`, `MAX_MODEL_LEN 1048576`,
  `NGRAM_PLACEMENT disk`, `PREFIX_CACHE_MIB 16384`, `PREFIX_CACHE_TTL 0`,
  `NUM_SPECULATIVE_TOKENS 2`), `RADIANCE_MAX_NUM_SEQS` **ABSENT**, no rope/tp-wire/
  host-pool/kv-resident/headroom byte anywhere, pack lfs `22a77600f384…c35d2c43`.
- gpu appset render (`helm template gpu charts/base -f services/gpu/prod/values.yaml`)
  rc 0: radiance `appName` entries **7 → 8**, and the whole delta vs the same render on
  HEAD values is **exactly 3 hunks** (peers JSON with the q435 hop, the q27 values JSON,
  the new q435 element block).
- `charts/llama-swap/{values.yaml,templates}` untouched (empty `git status` on both);
  the q27 boot note's fenced witness moved to v4 and `radiance-q27-boot.sh` rc 0
  machine-checks that witness against the lane's rendered config.

**Conclusion:** the fix round could not have moved a data byte without it appearing in
(a) or contradicting (b); neither happened. Supplementary (not load-bearing): mtimes
place every post-R1 edit in the five prose files only (`services values`, roster note,
`radiance_testlib.py` 05:24:33-34; `NOTES.txt` 05:33:34; `opencode.jsonc` 05:34:15), and
the lane's own applier `/tmp/opencode/apply_d40wave_r1.py` (17 anchor-guarded pairs) plus
its two follow-up scripts (`reflow_notes.py`, `fix_jsonc_idle.py`) are comment/prose
strings only — read in full.

## 4. Battery (reviewer re-run; `PATH=$HOME/.local/bin` exported; `rc=$?` on its own line)

| # | Command | rc | Result | vs the fix round's claim |
|---|---|---|---|---|
| 1 | `python3 -m pytest charts/radiance/tests -q` | 0 | **418 passed**, 0 failed | EXACT |
| 2 | `python3 -m pytest charts/llama-swap/tests -q` | 0 | **521 passed, 9 skipped** | EXACT |
| 3 | `bash tests/notes/radiance-roster.sh` | 0 | 5 ok (T5 eight-lane claim table) | matches |
| 4 | `bash tests/services/radiance-relocation.sh` | 0 | 8 ok (p1/p8 eight appNames) | matches |
| 5 | `bash tests/notes/radiance-runbook.sh` | 0 | 5 ok | matches |
| 6 | `bash tests/notes/radiance-q27-boot.sh` | 0 | 6 ok (whole-witness T2 green at the v4 bytes) | matches |
| 7 | `bash tests/notes/radiance-tp2.sh` | 0 | 3 ok | matches |
| 8 | `bash tests/notes/radiance-host-tuning.sh` | 0 | 4 ok | matches |
| 9 | `bash tests/services/amd-gpu-naming.sh` | 0 | 5 ok | matches |
| 10 | `bash tests/notes/coder-template-push-runbook.sh` | 0 | 8 ok | matches |
| 11 | `bash tests/pipeline-models/surface.sh` | 0 | 9 ok (M1-M7) | matches |
| 12 | `bash tests/pipeline-models/surface.sh M9` | 0 | 1 ok — eight-trio fleet, 5 strict + 3 named, census 24 = 15→21→24, ctx 262144×6 / 524288 / 1048576 | matches |
| 13 | `bash tests/pipeline-models/surface.sh M8` | 1 | **PRE-EXISTING** `M8[C05]` `.rulesync/skills/pipeline-models/SKILL.md` class-table divergence | quoted |
| 14 | `python3 charts/radiance/tests/receipt_gate.py --commands` | 0 | command block, 230 lines | matches |
| 15 | `python3 charts/radiance/tests/receipt_gate.py --gate` | 1 | **DESIGNED — EIGHT absences** (radiance, -q27, -flash-tp1, -q27-tp2, -q27-i4r, -i4r, -long-context, **-q435**) | matches |
| 16 | `helm lint charts/radiance` | 0 | 0 failed | matches |
| 17 | `helm template charts/radiance` | 0 | 377 lines | matches |
| 18 | `python3 -c json.load(STATE.json)` | 0 | parses; D40 `awaiting-review-R2`, `review_rounds 1`, `fix_round 1` | matches |
| 19 | `node -e` jsonc strip-eval | 0 | **24** radiance rows; trio `0/2/0`; ctx `1048576`; `modelID == served id` on all three | matches |
| 20 | `npx aislop ci --changes` | 0 | **score 100, 0 errors / 0 warnings**, 164 files | matches |
| 21 | `helm template gpu charts/base -f services/gpu/prod/values.yaml` | 0 | 51431 lines; 8 radiance appNames; 3 hunks vs HEAD | matches R1 |
| 22 | `bash tests/notes/argocd-fanout-runbook.sh` | 1 | **PRE-EXISTING genre artifact** | quoted |
| 23 | `bash tests/notes/cf160-pointers.sh` | 1 | **PRE-EXISTING** | quoted |

No count deviates anywhere in the battery.

## 5. New findings from this round (all NIT-class, non-blocking)

- **NIT-R2-1** `services/gpu/prod/values.yaml:4088-4093` — the shared-claim line still
  totals **210.19**, but its own spelled-out components now sum to 210.18 once NIT-1
  moved the v4 figure to 27.58 (113.32 + 28.76 + 27.58 + 40.52). The total was built
  from the 27.59 rounding. Pure presentation (a hundredth of a GiB), inside the class
  FRICTION 2026-12-08 item 3 already ruled "presentation vs authority" on; the byte
  constants stay the authority. Next-touch: write 210.18, or keep 210.19 and say "≈".
- **NIT-R2-2** `.agents/notes/radiance-q27-boot.md:96` and `:310-311` — "the ledger and
  this note state the size as 27.59 GiB" / "= 27.59 GiB as the ledger states it" were
  written by DEV when the service ledger read 27.59; that ledger line now reads 27.58,
  so the cross-reference is one step stale (the note's own figure is unchanged and it
  discloses the exact quotient two lines earlier). The boot note was outside this
  round's brief scope. Next-touch.
- **NIT-R2-3** `charts/radiance/tests/test_q27_lane.py:464` and `:478` — the dated rider
  comment quotes the rider it validates as `"Size moves 28.76 -> 27.59 GiB"`; the values
  rider now says 27.58. The leg itself is tolerance-based (`abs(v - 27.5842) <= 0.01`,
  re-run green), so only the prose quote drifted. Next-touch.

Deferred (outside this wave's diff, quoted not fixed): the three standing pre-existing
items in §6.

## 6. Pre-existing reds — restated as NOT-this-wave

1. `surface.sh M8` → `FAIL: M8[C05]: .rulesync/skills/pipeline-models/SKILL.md diverges
   from the re-pinned radiance tables/polarity` (diagnostics: the class table still
   carries the pre-C04 route cells `['urgent','qwen3.8-flash-next-radiance-urgent']`,
   `['low','…-low']`, the fn default row, and the un-re-pinned floor sentence). The
   deferred rulesync-source pass owns it: `git status --porcelain .rulesync .opencode/skills`
   is EMPTY for this wave. Same class graded at D36/D39.
2. `tests/notes/argocd-fanout-runbook.sh` → `FAIL: r7: runbook-scope change set reaches
   beyond notes + plans + the test surface …: charts/llama-swap/tests/evidence/radiance-q435-peers-expected.yaml`.
   Genre artifact: the leg fences any values/evidence-bearing wave by construction, so
   every services wave trips it; the guard file is untouched by this wave.
3. `tests/notes/cf160-pointers.sh` → `FAIL: p3 (C05 AC5): the dispatch literal moved —
   it keeps resolving through gpu's cross-cluster strata hop`. Its subject
   `.agents/loops/pipeline-dispatch.md` was deleted by cf-140 Q-B — `git ls-tree HEAD
   .agents/loops/` lists only `card-reconcile.md` and `pipeline-worker.md`, so the red
   is HEAD's, not the wave's. Guard file untouched.

## 7. Rulings on the fix round's open questions

- **OQ-a** — CONFIRMED HEAD content: the `# boots by default; the five-zero shape holds)`
  line (`radiance_testlib.py:1510`, inside the D35-era `LONGCTX_APP_NAME` rider) is
  present at HEAD (line 1369 there) and appears ZERO times in this wave's diff for that
  file. It is therefore correctly left alone for an owner ruling on the D35-era wording,
  not touched by a prose round that did not author it.
- **OQ-b** — LEAVE. The doc-plane bracket deltas (`EXPLORE.md`, `STATE.json`, and this
  ticket's review records — flagged ADDED-UNBALANCED/UNBALANCED by the lane's own census)
  are markdown/JSON prose quoting bracketed examples; none is parsed as YAML/Go-template/
  JSONC data, no rider reads them, and rewriting them to balance would churn records that
  quote the findings verbatim. No rider risk. (This R2 record inherits the same property.)

## 8. Honesty notes on method

- The `write` tool answered `Permission denied: edit` twice in a row for the
  `/tmp/opencode` census script (the FRICTION `dev D40-fix` WORKTREE TOOLBOX
  DEGRADATION class), so every CENSUS and every validation in this record was run
  through `shell` instead (`python3`/`node` heredocs, `bash <guard>`, `git show HEAD:`
  for the HEAD baselines) — no repo mutation, no fabricated run, nothing skipped. The
  tool did accept this record file on its own path; the `STATE.json` update went through
  `python3` load/dump (the machine-bus law) with `json.load` re-run after.
- The fix round's claim "the parsed documents are sha-IDENTICAL before and after this
  round" is not independently reproducible (no pre-fix snapshot of the tree exists). It
  is replaced by the two-sided proof in §3, which reaches the same conclusion from
  HEAD-relative evidence only.
- Minor ledger-ordering observation: `STATE.json`'s mtime (05:30:15) precedes the
  `NOTES.txt` (05:33:34) and `opencode.jsonc` (05:34:15) edits, so the hand-back was
  written before the last two prose repairs landed. Everything in §1 and §4 is read from
  the CURRENT bytes, so the ordering costs nothing here.

## 9. Commands run (RESULT mirror)

`pytest charts/radiance/tests -q` => pass (418/0) · `pytest charts/llama-swap/tests -q`
=> pass (521/9S) · 8 guards => pass (roster 5, relocation 8, runbook 5, q27-boot 6, tp2 3,
host-tuning 4, amd-gpu-naming 5, coder-template 8) · `surface.sh` => pass (9 ok) ·
`surface.sh M9` => pass · `surface.sh M8` => fail PRE-EXISTING · `receipt --commands` =>
pass · `receipt --gate` => fail DESIGNED (eight absences) · `helm lint`/`template
charts/radiance` => pass (377 lines) · gpu appset render => pass (8 radiance appNames,
3 hunks vs HEAD) · 8 CI-shape lane renders + 7 HEAD-baseline renders => pass (6 lanes
BYTE-IDENTICAL, q27 = 4 pack bytes + derived checksum, q435 new and exact) ·
chart-default render HEAD-vs-WT => byte-identical · parsed-doc diffs (values + jsonc) =>
sanctioned set only · STATE `json.load` => pass · `node` jsonc eval => pass (24 rows,
0/2/0, 1048576) · `npx aislop ci --changes` => pass (100, 0e/0w, 164 files) · bracket
census + depth trace (7 files, HEAD vs WT) => net-0 per class, no new negative excursion ·
false-superlative grep (22 patterns, whole repo) => no live survivor ·
`argocd-fanout r7` + `cf160-pointers p3` => fail PRE-EXISTING (quoted).
