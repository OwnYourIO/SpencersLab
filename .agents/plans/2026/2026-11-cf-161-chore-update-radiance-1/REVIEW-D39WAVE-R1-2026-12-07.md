# REVIEW D39-WAVE — round 1 — 2026-12-07

**VERDICT: APPROVED.** No blockers, no majors. Battery re-run entirely fresh by this
reviewer (subagent-driven law: nothing taken on trust from the DEV/TEST handoffs —
every claim line below was machine-proved or filed). Three teeth re-owned; all
restores md5-verified; control runs EXACT green after the last plant.

Scope referee: DECISIONS.md `## D39` (2026-12-07) + `D39 SCOPE AMENDMENT` (owner
batched answer, same date) — ruling A image 2.4.1 -> 2.6.0 at the sole composing
site; ruling B all THREE 27B lanes requests 20Gi / limits 40Gi.

## 1. Claim ledger vs tree (file-set audit)

`git diff --stat HEAD` at `96a8fb2d1`: 22 files, zero untracked additions beyond the
ledger's union.

- Deploy tree (7): `charts/radiance/values.yaml`, `charts/radiance/Chart.yaml`,
  `services/gpu/prod/values.yaml`, `services/monitoring/prod/values.yaml`,
  `.agents/notes/radiance-on-target-acceptance.md`, `-multi-instance-roster.md`,
  `-q27-boot.md` — every one named in DEV r1 / DEV-micro handoffs.
- Test surface (9 pytest): `radiance_testlib.py`, `test_c03_generic_shell.py`,
  `test_d10_no_memory_move.py`, `test_q27_lane.py`, `test_renovate_ledger.py`,
  `test_resting_lanes.py`, `test_runbook_note.py`, `test_w7900_reprice.py`,
  `receipt_gate.py` — TEST r1's '11 files' union (9 here + the two .sh guards below).
- Guards (3): `tests/notes/radiance-roster.sh`, `tests/notes/radiance-runbook.sh`,
  `tests/services/radiance-relocation.sh`. `runbook.sh` is comment-riders-only (no
  logic byte); `test_runbook_note.py` is an assertion-message derivation + dated
  rider — both attributed inside the handoff set.
- Bookkeeping (3): the ticket folder's `STATE.json` / `DECISIONS.md` / `RESEARCH.md`.
- NO extra file, NO missing file. `charts/radiance/templates/NOTES.txt` untouched —
  consistent with DEV r1's recorded deviation (its two 40Gi cites sit at `:113`/`:329`
  inside self-labeling dated D27 brackets; the only 2.4.1 cite at `:20` is the C02
  era marker. Re-verified this round: no current-tense falsity in NOTES.txt).

## 2. NON-COMMENT TREE DELTA AUDIT (the wave's shape law)

`git diff` filtered to non-comment lines across the four deploy-tree YAMLs returns
EXACTLY the six sanctioned data bytes — zero extras:

1. `charts/radiance/values.yaml` `tag: "2.4.1"` -> `tag: "2.6.0"` (the one data byte)
2. `charts/radiance/Chart.yaml` `appVersion: "2.4.1"` -> `"2.6.0"` (`version: 2026.12.19` untouched)
3.-5. `services/gpu/prod/values.yaml` three x `memory: "40Gi"` -> `"20Gi"` — the
  requests lines of `radiance-q27` (:2436), `radiance-q27-tp2` (:2855),
  `radiance-q27-i4r` (:3041); limits stay 40Gi; claims stay EQUAL (1/1, 2/2, 2/2); cpu untouched
6. `services/monitoring/prod/values.yaml` dashboard url `.../raw/tag/v2.4.1/...` -> `v2.6.0` (+ its :686 comment)

Minus-line survival: every removed token re-appears inside a dated bracket in the
same file — `2.4.1` in the chart D39-A rider, the `2.6.0@sha256:faa9d6fd...` example
line, the monitoring D39-A rider and the acceptance `:425` D39-A rider; `40Gi` in
each lane's D39-B / AMENDMENT bracket. The Chart.yaml appVersion byte carries no
inline rider — precedent-checked: the C02-era move `1.17.0 -> 2.4.1` (commit
57249dd8b) shipped the same bare one-liner; the survival home is the chart-values
rider + DECISIONS. Not a finding.

Renovate annotation: the `# renovate: datasource=docker depName=docker.io/stilldeadcode/radiance`
line above the tag is byte-untouched.

## 3. Digest-ledger cross-verification (the wave's heart, legal face)

Full 64-hex `sha256:faa9d6fdc7cccf7dd180270893461c48e81061db1df3e2df60a49045daaf8f6a`
(amd64 IMAGE MANIFEST) and `sha256:b613c28243102b0f748582cd52a9bdac086789f50e0d5ff370016fd152a39c4e`
(tag INDEX) appear IDENTICALLY in:

- `charts/radiance/values.yaml:495/:500` (the ledger) — which-is-which labeling intact,
  manifest beside the tag line, INDEX described as the manifest-list wrapper;
- `.agents/notes/radiance-on-target-acceptance.md:425` (Engine-image row trio);
- `RESEARCH.md` round 6 [S16] (the sourced read, Docker Hub, 2026-12-07);
- the DEV r1 and TEST r1 handoff strings in `STATE.json`.

Zero stale 2.4.1 digest references in any live surface (`grep -rn` over
charts/ services/ tests/ .agents/notes — the abbreviated `31011253/35eeee19`
mentions are dated-bracket history only, and they sit OUTSIDE the
`REFUSED_IMAGE_DIGESTS` short-prefix needles' `sha256:`-anchored match by design —
verified against the leg code).

## 4. Battery — reviewer-run, EXACT outputs

| command | result |
|---|---|
| `python3 -m json.tool STATE.json` | rc 0 (FIRST-BLOCKER standing step — clean) |
| `helm lint charts/radiance` | rc 0, 0 failed (1 INFO: icon) |
| `helm template charts/radiance` | rc 0 |
| `pytest charts/radiance/tests -q` | **392 passed / 0 failed** EXACT (count unmoved) |
| `pytest charts/llama-swap/tests -q` | **521 passed, 9 skipped** EXACT zero-delta |
| `receipt_gate.py --commands` | rc 0 |
| `receipt_gate.py --gate` | rc 1 **DESIGNED** — exactly 7 lane-log absences (D49) |
| `tests/notes/radiance-roster.sh` | rc 0 (5 ok) |
| `tests/notes/radiance-runbook.sh` | rc 0 (5 ok) |
| `tests/services/radiance-relocation.sh` | rc 0 (8 ok — p5+ tail re-exposed clean) |
| `tests/notes/radiance-q27-boot.sh` | rc 0 (6 ok) |
| `tests/notes/radiance-tp2.sh` | rc 0 (3 ok) |
| `tests/notes/radiance-host-tuning.sh` | rc 0 (4 ok) |
| `tests/services/amd-gpu-naming.sh` | rc 0 (5 ok) |
| `tests/notes/coder-template-push-runbook.sh` | rc 0 (8 ok) |
| `tests/pipeline-models/surface.sh` | rc 0 (9 ok) |
| `tests/pipeline-models/surface.sh M9` | rc 0 (1 ok) |
| `npx aislop ci --changes` | rc 0 — 0 errors / 0 warnings / 0 fixable, 163 files |

Ten rc-0 guard runs (9 scripts + the M9 arm) — matches the brief's 'ALL ten'.

Quoted reds, resolved at HEAD (detached temp worktree at `96a8fb2d1`, removed after —
raw `git archive` cannot host either guard, both resolve their repo root through git,
the D36-review law re-confirmed here):

- `tests/notes/cf160-pointers.sh` at HEAD: **rc 1, FAIL: p3 line byte-identical** to
  the worktree's (`grep: .agents/loops/pipeline-dispatch.md: No such file or
  directory` — the subject was deleted by cf-140 before base). PRE-EXISTING: CONFIRMED.
- `tests/notes/argocd-fanout-runbook.sh` at HEAD: **rc 0 (green)** — so the worktree's
  rc 1 is NOT 'pre-existing' in the cf160 sense: it is the r7 change-set fence
  tripping on the wave's sanctioned chart bytes by construction. GENRE proven
  mechanically: a benign one-comment plant on `charts/radiance/values.yaml` in the
  clean HEAD worktree reddened r7 with the identical FAIL shape (file listed, rc 1),
  then reverted. The brief's 'fail IDENTICALLY at HEAD' wording is exact for cf160
  only; the fanout claim as stated in the handoffs ('GENRE ARTIFACT ... trips by
  construction') is the true class — handoff-accurate, brief-wording imprecise.

## 5. Seven-lane render purity (git-archive base + vendored tgz copied in)

All seven CI-shape renders rc 0 on both trees. Image: `stilldeadcode/radiance:2.6.0`
in all seven current renders, zero `radiance:2.4.1` image references in composed
output (the residual 2.4.1 bytes are the FORM-comment cite-era class, covered by the
chart rider's cite-era clause). Per-lane raw-stdout diff vs HEAD render:

- `radiance-q27` / `radiance-q27-tp2` / `radiance-q27-i4r`: EXACTLY two deltas each —
  the image line, and requests-side `memory: 40Gi -> 20Gi`. Parsed per-side: requests
  `{memory 20Gi, cpu 8, claim equal}` / limits `{memory 40Gi, cpu 8, claim equal}`.
- `radiance` / `radiance-flash-tp1` / `radiance-i4r` / `radiance-long-context`: EXACTLY
  the image line (2 delta lines = one changed byte-pair); bands stay 110/110 and
  120/120 uniform, everything else byte-identical. Note on the brief's 'OTHER FOUR
  lanes byte-identical' wording: with the image byte global, literal identity is
  arithmetically impossible; the machine-proved meaning — no wave-specific drift
  beyond the ruling's own one image byte — holds exactly.

## 6. Live-import law check (imported library, runtime, not reading alone)

`import radiance_testlib` (PATH law set):

- `Q9_PAIR_TABLE`: `radiance-q27`, `radiance-q27-tp2`, `radiance-q27-i4r` all
  `== ('20Gi','40Gi')` — and the source shows every trio cell written as
  `(Q27_REQUEST, Q27_MEMORY)`, zero literals in the cells (brief's 'per-side,
  derived-from-constants' law: PASS).
- `Q27_REQUEST = '20Gi'` NEW constant; `Q27_MEMORY = '40Gi'` re-labeled LIMIT face with
  the dated rider; `Q27_TP2_MEMORY is Q27_MEMORY -> True`; `Q27_I4R_MEMORY is Q27_MEMORY
  -> True` (aliasing, not re-typing: PASS).
- Request-face consumer grep: the two alias scalars feed ONLY `LANES[...]['memory']`;
  that key's readers are `test_resting_lanes.py:283` (boot-face class read — only ever
  sees the booted lane, long-context) and the c05 `.get`-fallback (table-miss only — the
  trio rows are IN the table, so the alias never serves a request expectation). PASS.
- `test_resting_lanes` c05 arm READ: per-side expects from `Q9_PAIR_TABLE`; rows outside
  complete uniformly from the ceiling scalar; `req == lim` map-equality asserted ONLY
  where the ruled pair agrees; split rows keep the residual (cpu + claim) equality arm.
  Derived-or-split expressed exactly as claimed: PASS.
- `test_d10_no_memory_move`: `HELD_MEMORY = dict(R.Q9_PAIR_TABLE)` + the two 120-class
  constant completions (pair-shaped); leg ids derived `f'{lane}-{req}-{lim}'` — no id
  literals; the q27-i4r constant-completion override retired with the row's table join.
- `test_c03_generic_shell`: per-column check `ruled_pair[0] if m == 'requests' else ruled_pair[1]`.
- `test_w7900_reprice`: `res_maps` now `(side, map)`-tagged; asserts
  `req_mem == {ruled_req} and lim_mem == {ruled_lim}` — derived, not uniformity-pinned.
- `receipt_gate.py::_HELD_BAND`: limit-face re-derivation RUNTIME-checked:
  `{radiance:110, radiance-q27:40, flash-tp1:110, q27-tp2:40, q27-i4r:40, i4r:120, long-context:120}`
  — the split lane reads 40 (the `limit - printed >= 4` law's face), not 20. Correction: CONFIRMED.
- `test_renovate_ledger`: pin line must read `tag: {R.IMAGE_TAG}` (derived), digests in
  full form, refused-needle set `('sha256:6fb0e99b','sha256:c2acbaa3','sha256:31011253','sha256:35eeee19')`.

## 7. Teeth re-owned (cp backup + `md5sum -c` restore + `rm -rf __pycache__` between
cycles per the FRICTION law; all 33-file baselines OK after every restore)

| tooth | plant | reddened (EXACT) | stayed green |
|---|---|---|---|
| (a) q27-i4r split | `services/gpu/prod/values.yaml:3041` requests `20Gi->40Gi` | `test_d10[radiance-q27-i4r-20Gi-40Gi]` ('requests.memory is 40Gi, want 20Gi' — both sides named), `test_resting_lanes::c05[radiance-q27-i4r]`, roster `T2` rc 1 ('gpu values memory pair 40Gi/40Gi != the batched-Q9 re-pin table 20Gi/40Gi' — the bound row NAMES the lane: the DEV-micro asymmetry closed by the bind, re-proved), relocation `p4` rc 1 (same both-side text) | q27, q27-tp2 legs; 390P |
| (b) digest one-char | `charts/radiance/values.yaml:495` `faa9d6fd c7cc -> 17cc` | `test_renovate_ledger::test_both_digests_ledgered_and_labeled` (names the missing full hex + 'valid for 2.6.0@<digest>'), `test_scrape_annotations::test_t5_digest_ledger_region_byte_stable` (prints the exact absent line), `tests/notes/radiance-runbook.sh` `T3` rc 1 | everything else; 390P |
| (c) FOREIGN fn band | `services/gpu/prod/values.yaml:1947` fn requests `110Gi->99Gi` | `test_c03[radiance-gpu-radiance]`, `test_d10[radiance-110Gi-110Gi]`, `test_render::test_ac2_guaranteed_pair_with_named_pool`, roster + relocation rc 1 naming `radiance: pair 99Gi/110Gi != 110Gi/110Gi` | ALL trio legs (zero q27* reds) — the trio law did NOT swallow the fleet; 389P |

Control after final restore: `392 passed` + `521 passed, 9 skipped` + roster/relocation/runbook
rc 0 — EXACT. Restores md5-verified 33/33 each cycle; worktree file md5s at review end:
`services/gpu/prod/values.yaml e3d35e06...0dfd`, `charts/radiance/values.yaml 71a1f6e1...4abd`,
`radiance_testlib.py 8aa74a4f...1841`, `radiance-roster.sh 067f3524...ec8d`,
`radiance-relocation.sh 9671fc62...af56`.

## 8. Bracket + rider-date censuses

- Bracket net-shift (per-file added-minus-removed, square/round/curly): **0 on all 19
  work files**; whole-file balances byte-identical to HEAD for every file (the pre-existing
  imbalances, e.g. gpu values `[5,1,0]`, are the files' own and unmoved). SHIFT-0: CONFIRMED.
- Rider-date census: every new `[2026-...]`-dated bracket added in the wave reads
  **2026-12-07**; zero 2026-12-08 stamps (workspace clock still Dec 07 — no rollover
  drift either way). Per-file 12-07 counts: chart values 2, gpu values 7, monitoring 2,
  Chart.yaml 0 (bare coupling byte, precedent §2), notes 3+4+2, testlib 13, c03 2, d10 9,
  q27_lane 4, renovate 2, resting 2, runbook_note 1, w7900 3, receipt_gate 1, guards 9+2+8.
  The only non-12-07 dated strings on `+` lines are era brackets re-carried verbatim inside
  rewritten roster rows / test headers — the annotate-never-rewrite law working, not drift.

## 9. Comment-slop pass over the wave's added prose (riders across the 10 files)

Three-clause test run on each added block, with the sibling paste-test and noun heuristic:

- **keep (the mass)**: the riders carry ruling provenance (owner 'Do 20GB', option-a trigger
  receipt `shape this kernel does not serve`, pool-advertised C04 7448/00 receipt, U-44/U-51
  status, [S16] digest sourcing, HTTP-200 URL verification) and invariant statements the
  bytes cannot carry (Burstable BY RULING, claim-pair EQUAL law, single-source/derive law,
  reservation-vs-limit face separation, 162.60/172.65 re-derivation). None restate adjacent
  code; none are equally-true-paste onto untouched siblings.
- **era records respected**: every superseded sentence keeps its dated bracket and the new
  rider names it as the cited era ('STAY sentence above is the q27-alone-era record',
  'request==limit expectation above is the same-day pre-split record', the roster 'cells
  above price the 40/40 era'). The interim 're-pin on the next test-lane touch' riders are
  immediately followed by `[2026-12-07 cf-161 TEST-micro, dated: LANDED ...]` closure riders —
  provenance chains, the house pattern, not dangling future claims.
- **no future claims**: mechanical scan for will/going-to/planned/TODO/FIXME on added lines —
  zero hits.
- **no lane-name typos**: mechanical radiance-* token census against the seven-key roster +
  known artifact names — zero unknown tokens.
- Single-source discipline honored inside the prose too: the tp2/i4r riders POINT to the
  q27 bracket's one funded statement instead of re-deriving it; the roster pair riders same.

## 10. Findings

- BLOCKER: none.
- MAJOR: none.
- MINOR: none.
- NIT-1: `test_resting_lanes.py::test_c05_lane_pair_is_guaranteed_on_the_renamed_pool` — the
  function name now also passes the three ruled-SPLIT lanes; 'is guaranteed' is the era
  spelling. The leg's docstring rider states the era-name retention on purpose (cross-handoff
  id stability), and d10's `held_memory_pair_is_unmoved` name carries the same precedent.
  No action; a rename is a code change and needs its own ruling-day.
- NIT-2 (process, not tree): the launch brief's 'verify those two fail IDENTICALLY at HEAD'
  is exact only for cf160 p3 (confirmed byte-identical at base); argocd-fanout is GREEN at
  base and its r7 trip is constructional. The handoffs classify both correctly — recorded so
  the next brief wording can be tightened and nobody re-runs the archive method that cannot
  host these guards.

## 11. Deviations (this review run)

- Optional Docker-Hub re-fetch of the 2.6.0 digests was unreachable from this session
  (empty response); the law check ran per the brief's wording — chart == acceptance ==
  handoffs == RESEARCH [S16] cross-verification — which passed byte-exactly.
- The 'OTHER FOUR byte-identical' clause is reported with its machine-shape qualifier
  (§5): one global image byte is the delta, zero other drift.
- No file edited except this record + one STATE handoff line; no git add/commit; worktree
  left UNCOMMITTED atop `96a8fb2d1` exactly as received (the coordinator is the sole
  committer for a no-Worktree-Creation-free board flow — and this wave was dispatched
  uncommitted by design).

RESULT
status: DONE
chunk: D39-WAVE
files_changed: [.agents/plans/2026/2026-11-cf-161-chore-update-radiance-1/REVIEW-D39WAVE-R1-2026-12-07.md, .agents/plans/2026/2026-11-cf-161-chore-update-radiance-1/STATE.json]
commands_run: [json.tool STATE => pass, git diff --stat HEAD => pass (file set = ledger), non-comment delta audit => pass (exactly 6 bytes), helm lint charts/radiance => pass, helm template charts/radiance => pass, 7-lane renders cur+base => pass, pytest charts/radiance/tests -q => pass 392P/0F, pytest charts/llama-swap/tests -q => pass 521P/9S, receipt_gate --commands => pass, receipt_gate --gate => rc 1 DESIGNED x7, 9 guards + surface M9 => pass rc 0, cf160-pointers at HEAD worktree => rc 1 identical (pre-existing CONFIRMED), argocd-fanout at HEAD => rc 0 + benign plant trips r7 => genre CONFIRMED, npx aislop ci --changes => pass 0/0 163 files, bracket/rider-date censuses => pass SHIFT-0 all 12-07, teeth a/b/c + md5 restores + control => pass, dockerhub re-fetch => unreachable (recorded)]
deviations: Docker Hub live re-check unreachable (S16 cross-verify used per brief); fanout 'fail identically at HEAD' brief wording resolved as genre-trip-by-construction (handoff-accurate); byte-identical clause reported with its global-image-byte qualifier.
friction: none new — the archive-cannot-host-guards class and the pycache/md5 laws were already logged; both applied cleanly.
open_questions: none
next_suggested: coordinator commits the D39 wave on the ticket branch; D40 dispatch brief stays READY per the STATE last_verdict row; pr_leg (sync-merge + push) stays owner-gated.
