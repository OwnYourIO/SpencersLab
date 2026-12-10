# Friction

Append-only. Never delete entries — re-status them: open → fixed (cause repaired) or ignored (accepted). Agents read this at run start so known workarounds are not rediscovered.

Friction = anything an agent could not find or had no access to, crashes/tool/MCP failures, stale docs/plans, forced repeats or workarounds — each with the resolution actually used. Agents report via RESULT `friction:`; coord appends (its own items included).

- 2026-11-30 · plan(planning) · the tree's own prose says a context raise is a `RADIANCE_MAX_MODEL_LEN` edit (`charts/radiance/values.yaml:326`, EXPLORE §5) and RESEARCH contradicts it: past the trained window that bump serves garbage positions without `rope-scaling` · resolution: the plan adds a rope env channel (DECISIONS D2) instead of a bare ctx bump; do not plan a context raise from EXPLORE §5's sentence alone · fixed (recorded in DECISIONS)
- 2026-11-30 · plan(planning) · run 0's FRICTION row "gpu cluster live state is git-only" is now STALE for the gpu cluster: `readonly-gpu-kubernetes` is present and probed this session; it stays true for gpu-ai (no server) · resolution: probe gpu live state; do not re-derive run 0's git-only workaround here · fixed (EXPLORE §7 already records it; carried forward so no session re-reads run 0's row as current)
- 2026-11-30 · plan(planning) · `receipt_gate.py:280`'s `_M_RE` cannot read a fractional M: the live fn print `4.7 full-length sessions` parses as **7** (measured this session) · resolution: C04 repairs the parse (verdict-neutral for fn, load-bearing for the new lane); until C04 lands, quote the RAW print line in any receipt, never the gate's parsed figure · open (repair scheduled in C04)
- 2026-11-30 · plan(planning) · the catalog ladder is arithmetically FULL at the bottom: a sixth trio cannot satisfy the M9 law (urgent ≤ 4 forces default 0 forces a negative low, and negative rungs are barred) — a plan cannot author rungs here without a ruling · resolution: recorded as plan D11 + NEEDS_INFO-1 with a recommendation; C03's catalog tasks stay gated until the batched round answers · fixed (RULED 2026-12-01 by D18, with a SWAP: radiance-i4r 4 / 0 / 0, radiance-long-context 3 / 0 / 0)
- 2026-11-30 · plan(planning) · the owner's memlock ask has no pod-level expression: `IPC_LOCK` already ships and the live pod proves it is applied, yet the print persists · resolution: DECISIONS D6 records the design (caps witness + receipt witness + node lane) and the rejected alternatives (sysctls, privileged `prlimit` sidecar); plan NEEDS_INFO-2 asks the owner to confirm the fold-in shape · fixed (D18: owner ruled the NODE DROP-IN; the cap is inert, so the rlimit really bites - see D15)
- 2026-11-30 · plan(planning) · the Coder harness denied inline interpreter one-liners during run 0 (`python3 -c`, `jq`) but accepted heredoc-fed `python3 - <<'PY'` blocks; the fractional-regex probe this session needed a heredoc · resolution: use `python3 - <<'PY' … PY` for interpreter probes; single short commands on matcher denial (run-0 FRICTION row 23 stands) · fixed (workaround recorded)
- 2026-11-30 · plan(planning) · the owner re-scoped mid-planning from one new lane to two ("I
  actually wanted an -i4r and a separate -long-context"), after the artifacts were already on
  disk · resolution: re-chunked to C01–C06 — the receipt-gate chunk moved C04→C05 and the HELD
  memlock chunk C05→C06 by `mv` with contents preserved, so no chunk text was lost to the
  renumber; the two-lane shape and the per-chunk authority map are DECISIONS D12 · fixed
- 2026-11-30 · plan(planning) · the pair-law home was assumed to be `test_tp2_variants.py`; it is
  `charts/radiance/tests/test_i4r_acceptance.py`, which already owns the i8↔i4r METHOD/BAR/-
  FALLBACK law including the capacity arm (the i4r lane's printed M must STRICTLY EXCEED its i8
  sibling's) and the ruled one-line `i6r` fallback · resolution: C03/C04 fold legs and C05's
  extension target that file, and D13 records that "meets bar 8" is not the bar for the new lane
  · fixed (corrected in this plan)
- 2026-11-30 · plan(planning) · the whitespace-tolerant phrase builder `phrased()` lives in
  `tests/pipeline-models/surface.sh` (bash) and is NOT importable from pytest; the python test
  libs have only `re.escape`-based matchers (`radiance_testlib.py:1016`,
  `llama_swap_testlib.py:1055`) · resolution: C02's reader builds ONE tolerant helper
  (`re.escape` per word joined on `\s+`) and every leg uses it — no per-leg regex, no third
  builder · fixed (recorded in C02 Notes for dev)
- 2026-11-30 · plan(planning) · there is no lane-id-keyed profile dict to diff: the accessor is
  `lane_rendered_config(name, env_over=…)` (`radiance_testlib.py:1702`) returning
  `{comp, raw, cfg}`, and the leaf maps come from `config_walk(cfg)`; `ABSENT_FLAGS_BY_LANE`
  (:820) holds FLAG strings, not leaf paths · resolution: C01/C03 name the real shapes so the
  fold and absence legs are authored against the API that exists · fixed
- 2026-11-30 · plan(artifacts) · `aislop` scores this folder's markdown as comment surface, so
  `## Files in scope` path bullets read as "sentence fragments" and a fenced shell literal as an
  over-long comment line · resolution: prose lines kept ≤100 columns and the shell literal kept
  as a code span; the residual findings are plan-format genre artifacts (run 0's chunk files carry
  the same class and merged green), stated in the plan's "Gate hygiene" section rather than
  silently ignored · ignored (accepted, genre)
- 2026-11-30 · plan(planning) · the coordinator's follow-up notes used pre-renumbering chunk ids
  ("re-shape C05" for memlock, "add scrape as C06") while the folder had already moved memlock to
  C06 under the scope change · resolution: kept the folder's ids (renumbering an id already named in
  STATE.json's hold record would make the hold ambiguous), added the scrape chunk as C07, and wrote
  the id map into DECISIONS D17 so no later session guesses · fixed
- 2026-11-30 · plan(planning) · the round-2 research invalidated this plan's own D6 basis mid-pass:
  the cap is requested in the SPEC but INERT in the pod shape, so the 8 MiB rlimit really bites ·
  resolution: D6/D15 and C06 restated with the pinned chain (v7.3 mm/mlock.c, the containerd ambient
  clear, the uid-65532 execve clear, the warning prints RLIMIT without reading CapEff), plus an AC
  forbidding any "IPC_LOCK therefore mlock works" sentence · fixed
- 2026-11-30 · plan(scrape-cadence) · the ask reads as "change the 1m", but no repo-side 1m exists:
  gpu deploys k8s-monitoring (services/gpu/prod/values.yaml:232) with NO top-level valuesObject key,
  so it rides the upstream 60s default, and the per-pod interval annotation is banned in three
  suites · resolution: read as the cf-160 relocation regression it is; C07 mirrors gpu-ai's umbrella
  block; scout findings recorded with file:lines in DECISIONS D16 · fixed
- 2026-11-30 · plan(artifacts) · aislop-gate kept reporting on committed chart/test files OUTSIDE
  this turn's diff (git status shows only the untracked ticket folder changed), including
  RESEARCH.md, which the brief says not to rewrite · resolution: reported to the coordinator as
  out-of-diff noise rather than editing files this planning run does not own · ignored (accepted)
- 2026-12-01 · plan(approval pass) · this plan's own earlier text carried a fabricated M9 authority:
  a "row-count fail text" (sixteen to eighteen / nineteen) and a citation to surface.sh
  `:1827-1828`, past the end of the file; the real M9 law is a frozen delta against
  I4R_C03_BASE_KEYS with wantAdded/wantRemoved sets · resolution: re-derived from the file with
  verified line numbers, C03 restated as base-UNTOUCHED (fifteen rows), C04's re-freeze restated
  (wantAdded empty, fifteen to twenty-one), and the correction recorded as DECISIONS D20 · fixed
- 2026-12-01 · dev(C04, worktree env) · a fresh baseline worktree has no vendored chart deps, and
  the helm-guarded suites SILENTLY SKIP one test per chart (helm_skip guards) instead of failing —
  a green run with a shrunken count is the failure mode · resolution: run `helm dependency update`
  for BOTH charts/radiance and charts/llama-swap before any suite battery (the C04 test session
  did; counts verified against the expected pass/skip totals, not just rc) · fixed (operational)
- [test C05, 2026-12-01, STOMPER]: mid-C05 the on-disk `receipt_gate.py` was
  reverted to its pre-C05 bytes by an external writer while the test session
  held verified edits (import check saw the new map, the next pytest run read
  the old file; mtime came back stamped 03:33:22 — older than the session's
  own write, so a snapshot-style restore, not a git op). All test-owned
  surfaces were audited after every run; only receipt_gate.py was hit; the
  C05 pass was completed against a re-applied write and the file verified
  stable at suite end. The concurrent wave should not keep editor buffers of
  gate-owned files open across the hand-back.
- [test C05, 2026-12-01, AUTHORED-LEG REPAIR]: the C05 roster-law leg
  (`test_c05_flash_pair_acceptance_law_is_published_in_the_roster_note`) was
  authored unsatisfiable: its sentence splitter cut every decimal model id
  ("qwen3.8-...") in half and its first-occurrence match lands on the roster
  table's period-free cells before any prose. Both arms repaired test-side
  (decimal-preserving boundary + existence semantics, dated in place); the
  leg now closes with exactly one published law sentence — routed to the
  doc wave as prose.
- [coord, 2026-12-01, SUITE CONCURRENCY]: running the C05/C06/C07 reviews in
  PARALLEL in one worktree made identical bytes report different red sets (a
  reviewer saw 3F, then 1F, then a clean 391P): concurrent pytest processes
  plus test legs that plant under FIXED names inside the tracked tree
  (`values.yaml.plant-tmp`, `.merge-plant-tmp`) collide across sessions — the
  C07 review's minor 1 names `tmp_path` as the proven-equivalent fix.
  Resolution: per-leg attribution + solo re-run; the FINAL whole-plan review
  runs ALONE; tmp_path rides the next touch of test_scrape_annotations.py.
- [test final-review, 2026-12-01, D21 CASUALTY]: the D21 isolation fix (20d880bb9,
  `e["TMPDIR"] = str(root)` in compose_serve_argv) moved the sandboxed serve FORM's
  config from /tmp/radiance.yaml to $TMPDIR/radiance.yaml; `tests/notes/radiance-q27-boot.sh`
  T2 compared the note block's flag/VALUE multiset against the composed argv, so the
  path rode byte-equality and T2 went deterministically red (5/5) at the tip — the only
  blast-radius hit (runbook T2 twin walks path-free facts["config"]; the 391 suite stayed
  green). Fixed test-side: a narrow sandbox-root canon (tempdir + the harness's own
  radiance-serve- TemporaryDirectory prefix) normalizes the generated root out of the
  compared --config value; the NOTE stays production-truth (pod boots with TMPDIR unset:
  /tmp/radiance.yaml) and was not edited. Teeth re-proven both ways (planted
  --config /elsewhere.yaml red; missing --config red; clean control green). Never
  re-tighten T2 to a literal /tmp equality while compose_serve_argv sets TMPDIR.
- [coord/test seqs-12, 2026-12-02, F-1 DEFINED + CORRECTED]: "F-1" is the seqs-12 test-lane
  apply-review finding that the D24 ruling's OPERATIONAL consequence (predicted print refuses
  the raised bar; lane stays PROVISIONAL-open; env-lowering is not the fix) was disclosed
  nowhere in one place — landed as the dated block at the values.yaml ruling site. The scoped
  review then caught the coord-authored figure itself: "~4.x" is the DEPTH lane's print;
  i4r at 262144 is ~8.4 (RESEARCH 4.3 [A]), which CLEARED bar 8 — the raise flips the lane
  from predicted-pass to predicted-refuse. Lesson: when quoting a predicted print, name the
  lane AND window from RESEARCH 4.3 — never carry a "~4.x"-class figure across lanes.
- [test D26 wave, 2026-12-03, two traps recorded]: (1) the runbook guard's static
  prefix-cache needle could have SURVIVED the tier re-pin by accident — with the block at
  16384 the old `prefix…4096` [^.]{0,220} wrap window still matches through
  `checkpoint-interval: 4096` four lines below the mib key. A numeric needle whose figure
  an adjacent unrelated number can satisfy is silent; the guard now carries that reason in
  its dated block. (2) `receipt_gate.py` embeds its gate as a shell SCRIPT STRING — a code
  string, not a comment — so a "comments-only wording sweep" inside it needs a stronger
  proof than a line-prefix grep: AST-compare modulo docstrings, then diff the one code
  string and show every changed line inside it starts with `#` (bash-inert). Proven this
  wave. Lesson for handoff lists: cite sites by grep-verified file:line, not by era memory.
- [test D26 seqs-12 sweep CLOSED, 2026-12-03, rounds 2-6]: the stale present-tense seqs-12
  class was swept across six rounds to zero (25 rider sites, 1 failure message made derived
  at test_i4r_acceptance:222, 1 more at test_receipt_gate:673 — both interpolate
  R.I4R_MAX_NUM_SEQS so future rulings cannot stale a message). Coord rulings recorded:
  a dated bracket whose sentence describes the CURRENT tree gets the rider (strictest
  reading — radiance_testlib:916, :1427, test_receipt_gate:80), while a dated banner that
  SELF-LABELS its wording historical (test_i4r_acceptance:120-121 "this banner keeps the
  shipped count as its historical wording") is genuine history and stays byte-untouched.
  Sweep lesson: grep the seqs-class MULTI-LINE (grep -Pz) — "seqs\n# 12" line wraps hid
  three sites from three rounds of single-line greps.
 - [coord D26, 2026-12-03, SERIALITY DEVIATION]: fix-rounds DEV-3 (values.yaml comment) and
   TEST-4 (radiance_testlib.py comment) ran OVERLAPPING in time — a break of the strict
   one-writer-at-a-time habit. Harmless by construction (strictly disjoint files, neither
   session commits, sole-committer intact) and recorded rather than smoothed; a provider HTTP
   403 also killed one dev launch before any work landed — plain retry of the same sessionID
   resumed clean (no reconcile needed, verified via clean git status on the target file).
 - [test D27 r3, 2026-12-03, PLANT-TEETH PYCACHE TRAP]: a same-size, same-second sed+cp
   plant/restore cycle left a stale __pycache__ .pyc alive (mtime+size granularity), so the
   first tooth-(b) run printed a MIXED stale message. Law: `rm -rf __pycache__` between
   plant and restore whenever the edit can keep the file size. Caught, purged, tooth
   re-proven clean by the lane itself.
- [test D27 wave, 2026-12-03, three records]: (1) the C03 pre-move fixtures are UNTOUCHABLE
  (capture law: never edited, never re-pointed), so a ruled MEMORY move converts the
  invariance leg, not the fixture: memory now pins the single-source Q9_PAIR_TABLE band and
  every OTHER resources byte (claim pair, cpu) keeps fixture byte-equality — fn's ruled band
  equals its fixture byte, so only the ruled q27 move can pass, silently-free drift cannot.
  (2) FLASH_Q27_COBOOT_SUM_GIB had ZERO suite consumers at retirement (grep-verified): the
  constant is re-pinned 134 -> 150 as the SCHEDULE-BLOCKED ledger; NO leg computes the sum
  itself — the pair tables pin the two inputs, the verdict rides dated prose. (3) A ruled
  memory move reddens a SECOND embedded pair table the handoff did not name —
  tests/services/radiance-relocation.sh TABLE (p4); guard-side staleness re-derived dated
  D27. Lesson: `grep -rn "24Gi" tests/ charts/*/tests/` belongs in every band-move handoff.
- [test D28+D29 wave, 2026-12-03, four records]:
  (1) **GIT-VERB TEETH INCIDENT (recovered, recorded hard)**: tooth (a) restore used
  `git checkout -- services/gpu/prod/values.yaml` — which restored HEAD and destroyed the
  dev's UNCOMMITTED wave block on the same file. Recovery worked only because the full edit
  text survived in the opencode session store (`session_part` tool-input rows); the block was
  re-applied and md5-verified byte-identical against the pre-tooth snapshot. LAW: a file
  carrying another role's uncommitted wave edits gets cp-backup + cp-restore + `md5sum -c`
  teeth ONLY — git checkout/restore/stash see HEAD, never the wave state. Related trap: the
  /tmp staging copies were taken BEFORE my wave edits, so a later cp-restore silently
  reverted my own golden byte — stage backups AFTER the wave edit lands (or snapshot twice).
  (2) **Vacuous-substring class closed**: after D28 every radiance host CONTAINS the retired
  `gpu-radiance` string, so test_radiance_peer T4's substring arm could no longer fail. It
  re-pinned to derived equality (golden peers.radiance.proxy == evidence proxy, parsed, plus
  the evidence URL legible in the text) and was tooth-proven: an evidence-only port drift
  reddens it. A host-family ruling MUST trigger a vacuity audit of every substring arm over
  that family.
  (3) **DERIVED-law sites are the ones a route flip reddens, not just literal strings**: the
  D28 handoff named the literal-URL homes; two more arms fired on law, not bytes — the parity
  AC4 roster-derivation arm (`host == gpu-<key>`, now a D28 NAMED exception where the radiance
  row must equal the radiance-i4r peer host — two peers, one proxy) and radiance's
  test_peers_stability (`evidence proxy == fn-lane svc URL` — that equality WAS one fact
  pre-D28, is two facts post-D28; re-aimed to the i4r URL plus an explicit != fn-svc arm so
  undoing the flip reddens too). Handoff grep law: after any route/proxy ruling, grep for
  DERIVATION assertions, not only the moved literal.
  (4) **Mid-wave ruling arrival is a conversion target, not a regression**: DECISIONS D29
  (fn replicas 1->0, i4r 0->1) landed AFTER the D28 baseline battery had run; its two radiance
  reds were in-wave work. Re-read the DECISIONS tail before every hand-back. The D29 pins
  followed the D27 capture-law precedent verbatim: C03 fixtures byte-untouched, the c03
  replicas arm converted to the new single-source R.D29_DEFAULT_REPLICAS table (testlib,
  dated), the resting parametrisation DERIVES from it, a mirror boots-at-1 leg and a
  one-boot-shape leg added; both teeth planted (fn 0->1 reddens c03; i4r 1->0 reddens the
  boot leg), both md5-restored. radiance count moves 391 -> 392 BY RULING (+boot, +shape,
  -i4r resting param) — the new exact end-state number.
- [test D33 wave, 2026-12-05, three records]: (1) A ruled VALUE delta joining a pair is a
  THREE-surface move at once — the lane profile function (i4r_profile gains the leaf), the
  FLASH_PAIR_LAW row (value_leaves + authored count, the count law authored=len(moved)+
  len(added)+1 makes the row self-consistent), and the fold/profile consumer legs; moving
  one without the others reddens exactly the legs that name it (baseline 7F mapped the
  triangle exactly — no hidden fourth site). The DATA-channel design paid for itself: zero
  if-branches touched. (2) EPOCH-B riders are a wave obligation with FOUR test-domain homes
  (Q9-header ledger, FLASH_Q27_COBOOT row, SCALARS-era "RAM-ngram DEAD" line, D29 shape-leg
  prose) — grep "150" + "~140" + "co-schedule" after any scheduling-law re-compute, prose
  sites carry no red to find them. (3) A band move edits the roster guard's Q9 DICT CELLS
  only — the note-prose NEEDLE strings are comparison logic (the dev lane owns the note;
  the needle pair must keep matching byte-for-byte). Tooling slip recorded: a python-heredoc
  quote-terminator in one edit script emitted `]"'` into a docstring — caught by the
  AST-parse gate after EVERY multi-file edit pass; keep that gate, never trust replace
  chains blind.
- [test D34 wave, 2026-12-05, two records]: (1) **LANDING-SHAPE collision caught by the
  projection law, not by a digit**: the handoff carried dev's seqs-20->8 as an EDITED env
  line, but ENV_DEFAULTED (testlib :1521-1537) is explicit — a fallback-equal value
  projects NO env (the D-20 re-override trap: an authored 8 would pin the lane if the chart
  fallback ever moves). The suite stayed lawful and reddened exactly the two env-shape legs;
  a plant-proof (remove the 2-line env pair -> 392P/0F exact) handed the repair to the dev
  lane as a two-line deletion. Lesson for every future "value returns to the fallback" wave:
  the env line RETIRES — handoffs should say so, and the test session must never bend the
  projection to bless an authored fallback-equal byte. (2) Proof-plant pattern: when the
  remaining reds are dev-side SHAPE, run the fix as a plant, prove the exact green, restore
  by md5, and hand the plant's diff as the remedy — the battery stays honest (2F/390P named)
  while the close-path is demonstrated, not asserted.
- [test D35 wave, 2026-12-05, two records]: (1) **shared-fixture re-pins cross suite boundaries —
  the battery is the net**: the evidence/radiance-peers-expected.yaml proxy move (a llama-swap-side
  fixture) silently reddened radiance's test_peers_stability, which reads the SAME evidence file;
  the mid-wave single-suite green was real but stale an edit later. Law: after touching any file
  under charts/llama-swap/tests/evidence/, BOTH suites re-run before any hand-back — the final
  battery caught it, zero hand-back contamination. (2) **identity is DATA, law is structure**: the
  D29 exactly-one-boot leg hardcoded radiance-i4r; the D35 flip moved the IDENTITY while the LAW
  held. The leg now derives the expected booted lane from the spec dict's resting flags + the 110+-
  class band, so the next identity move heals the leg instead of breaking it — the same
  derive-don't-pin law the pair-law rows already follow. Teeth re-proved it end-to-end (plant a
  foreign replica count -> exactly the right legs redden).
- [test D35 review round, 2026-12-05, one record]: **machine-check your bracket claims before claiming a nit closed** — the D34-round docstring edit at receipt_gate.py:41 left an unmatched `])` that rode through two waves until the reviewer's machine scan named it; prose-patch waves touch comment-bracket-heavy sites and a one-char class slips every AST gate (comments never parse). Law: any wave that edits a bracketed comment runs the cheap AST-docstring count scan (open==close per docstring, whole file) as part of its own battery — the five-line script is in this round's session; add it to the standing battery for comment waves.
- [coord D36, 2026-12-05, DISPATCH-HYGIENE]: dispatching a NEW wave into a LONG-RUNNING session whose compaction summary still describes a PREVIOUS wave got the work DECLINED — the child bootstrapped from its stale summary, concluded "chunk already landed" (true for the OLD wave), verified HEAD green and returned DONE-CLOSED with zero edits. Law: a new wave rides a FRESH session (files are the bus — DECISIONS/EXPLORE carry everything); a resumed session gets used only for a CONTINUATION of the same brief. Recovery was zero-cost (no edits existed to unwind; the battery read was a useful bonus).
- [coord D38, 2026-12-06, STORM ATTRITION]: harness storms cancelled five TEST dispatches in a row — and the cancel-notices proved UNRELIABLE: ses_db2095c7b reported cancelled, later RESURRECTED and returned the DONE hand-back, while ses_db208dd1 never reported at all. Laws: (1) on any cancel-notice, git status the tree BEFORE relaunching — zero-write death and partial-write death need different responses; (2) write every relaunch brief ADOPT-FIRST ("verify at the bytes, complete only gaps, one file at a time") so a kill mid-run leaves an adoptable disk state — this made five deaths cost zero work; (3) late DONEs arriving after a cancel are valid if their claims byte-verify — the reviewer's independent md5 baselines settled attribution.
- [coord D38, 2026-12-06, MACHINE-BUS HYGIENE]: hand-editing STATE.json three times in a rotating-permission session produced TWO trailing-comma slips and one UNESCAPED inner-quote defect (`DECISIONS "D38 DECIDED"` inside a JSON string) — my own python parse attempt was permission-denied, so the defects shipped until the reviewer ran json.load as its step 1 and filed BLOCKER-1. Laws: (1) after ANY hand-edit of STATE.json, get a machine parse before relying on it — if the coord shell cannot run python, the very next lane dispatch carries a parse-check instruction; (2) never place double quotes inside JSON string values — use single quotes for quoted section names; (3) reviewer-run json.load on STATE stays a standing review step for wave R1s.
- [review D38, 2026-12-06, CLAIM-DISCIPLINE WORKS]: the masked-guard FRICTION candidate the coord logged (guards printing FAIL: then exiting rc0) did NOT reproduce under the reviewer's forced-self-abort re-test (rc 1 correct, `fail()` is `exit 1`) — the candidate died before entering the log as law, exactly the cite-and-retest bar. Bonus catch: a harness grep-PREVIEW glitch showed a stale byte value (`16384` where sed/cat -A/live-import all read `30720`) — re-read exact bytes, never trust one preview channel (adopted by the stood-down lane's own record).
- [coord D40, 2026-12-08, DISPATCH-CLASS ROSTER]: three `agent-dev-local` launches answered plain `Permission denied: subagent` before the cause was read — the `-pr` class coord session ships a CLASS-GATED subagent roster (its available list carries `agent-dev-pr`/`code-pr`, NOT `agent-dev-local`; #182's landing lane was the same `agent-dev-pr`), so the refusal was a class mismatch, not churn. Law: when a subagent launch is refused with no reason, check the session's AVAILABLE-subagent list BEFORE retrying; the `-pr`-class `agent-dev-pr` keeps the no-commits law identical (coord stays sole committer), so the wave brief is unchanged except the agent name.
- [dev D40, 2026-12-08, RC-CAPTURE TRAP]: a guard loop printed `echo "$(basename $g) rc=$?"` — the command substitution runs FIRST and resets `$?`, so a genuinely-failing guard (radiance-relocation rc 1) reported rc=0. Law: capture `rc=$?` on its own line immediately after the command, before ANY substitution in the message; the lane re-ran and caught the real rc.
- [dev D40-fix, 2026-12-08, WORKTREE TOOLBOX DEGRADATION]: in this worktree the edit tool answered `Permission denied` on every repo path for one whole lane (writes to /tmp succeeded), and the guard scripts are mode 0644 so a bare-path run answers rc 126 — invoke them as `bash <path>`. Law: when edit is denied repo-wide, fall back to anchor-checked scripts (single-hit assertion per site, then ast.parse / yaml.safe_load / json.loads re-validation after every pass — the D33 'never trust replace chains blind' gate); when a guard answers 126, suspect the mode before suspecting the wave.
- [test D40 wave, 2026-12-08, three records]: (1) **a comment can forge an
  authorship**: three legs asked "does this lane author env X?" with a
  block-text substring read, and the eighth lane's ABSENCES paragraph (it names
  rope/seqs/placement to say they are absent) made every one of them answer YES —
  the rope-authorship leg reddened, and the two others (the receipt-gate fixture's
  rope direction, the rope-absence skip) would have gone FAIL-OPEN: a lane that
  authors nothing would print ROPE_OK, and a lane with no rope would be exempted
  from the no-rope-leaf check. Law: authorship questions read the PARSED env
  (`radiance_testlib.lane_authored_env_names`), never a text scan of a block that
  is full of prose about what the lane does not do. (2) **a machine witness with
  no flags binds nothing**: the boot note's T2 compared the fenced block's flag
  multiset against the composed vector, but since the rad-yaml transport the only
  flag is `--config` — every real serve byte (pack path, tp, ctx, kv, tier, ttl)
  moved into the rendered-config witness where no leg read it, so the owner's pack
  swap sat in the note as present-tense prose naming a retired pack while the
  guard stayed green for three rounds. Law: when a transport moves bytes out of a
  shape a leg reads, the LEG moves too; the re-pin added the config-equality arm
  plus a planted-pack tooth, and the tooth was proven against a stale-path copy.
  (3) **presentation vs authority**: the v4 pack's exact quotient is 27.58 GiB
  while every D40 surface (RESEARCH O2, the values rider, the roster note) quotes
  27.59. The byte constant stays the authority and the ledger leg now accepts the
  size in either unit within 0.01 GiB — the drift is recorded as a DEV-prose nit
  for the owner instead of being smuggled in as a second authority or papered
  over by a loose needle (the retired 28.76 / 18.05 pairs still refuse by 1.18 /
  9.53 GiB).
- [dev D42, 2026-12-08, AUTHORED-BYTE PROVENANCE]: the q435 lane shipped `RADIANCE_NUM_SPECULATIVE_TOKENS "2"` from `docs/QWEN4-35B.md`'s 'set num-speculative-tokens: 2' — a sentence that measures the checkpoint's SERIAL MTP head, while the `…-df2` pack replaces that head with DFlash2, whose query block is `drafts + 1` and must be a power of two. The byte was arithmetically illegal on the container that carried it, so it killed the boot at `declare` one phase BEFORE the kernel-scope stop that actually parks the lane; round 8's 'q435 EXPECTED to boot on the W7900 (7/10)' was revoked by the boot print, not by a new measurement. Law: never author a depth or shape byte from a draft head the fleet does not ship — read the drafter type off the pack (`df2` ⇒ `2^k − 1`) and the constraint off the engine source at the PINNED tag; and every boot-gated unknown ships with a PREDICTED REFUSAL print beside the predicted success, because a predicted refusal turns the next print into a one-cycle decision — this lane's refusal print is exactly what let the owner rule O2 the same day.
- [dev D43, 2026-12-08, RUNG WORD IS NOT A FILE NAME]: the ask 'drop the 27b regular model to i4r' has no single referent — the `qwen3.8-27b-iqr-v4` card publishes a 15-file ladder whose 4-bit band is THREE files (`iq4r-s`, `iq4r`, `iq4r-l`, 16.51 / 17.63 / 18.70 GB), and the same shape sits on the q435 card the fleet pinned a day earlier. A rung word therefore resolves to a byte only after the tree is enumerated: `GET /api/models/<repo>/tree/main?recursive=true&blobs=true` and read the `.rad` rows with size + lfs oid, then read the README's ladder table (bpw / KL / top-1) before choosing. Resolution used here: the wave's own STOP rule (several plausible rungs → owner picks), asked as one question with all three sizes and quality rows, answered `-l` against the plain-rung recommendation the card's `--tp 1` serve example and the q435 precedent both pointed at. Law for the next rung move: never satisfy a band word with a file you liked — the tree list plus a dated owner pick is the byte's provenance, and the sibling q435 choice is precedent for a rung, not permission to reuse it.
- [coord D47, 2026-12-09, RESEARCH-LANE SILENT ATTRITION]: five consecutive `agent-research` dispatches returned completed-without-response AND wrote nothing (full rounds, a fill, and a strict-5-fetch micro alike) while a concurrent read-only probe completed — the same class as the D38 storm entry but total, not partial. Law: when research workloads fail repeatedly under a healthy dispatch path, the coord closes the round by synthesis of banked evidence, marks unverified parts UNRESOLVED in-place, and defers config-by-mystery; do not grind more research dispatches at the same shape.
- [dev D48, 2026-12-09, THE TWO COPIES OF RESEARCH.md ARE NOT THE SAME DOCUMENT]: the coordinator
  worktree's RESEARCH.md and this branch's carry the same ROUND headings at DIFFERENT bytes — the
  coordinator copy still holds `<!--R14.2-->` … `<!--R14.7-->` placeholder comments where the branch
  copy holds the D47 coordinator synthesis. A fold written as "copy the coordinator file" or
  "append from the first differing line" therefore DELETES landed prose and replaces it with
  placeholders, and `git diff` will not shout about it because both sides look like the same
  section list. Resolution used here: diff the two copies over the branch's own line range FIRST,
  take only the coordinator copy's tail past the branch's last line, append it, then prove the fold
  three ways (appended-block md5 equals the source-slice md5, branch tail equals coordinator tail,
  and the diff is insertions-only with zero deletions). Law: before any cross-copy fold, ask which
  copy is ahead WHERE — the coordinator tree is not automatically the fuller record, and a marker
  that reads like a placeholder is evidence of divergence, not of content to adopt.
- [D50/D51, 2026-12-09, RESTORED LEDGER — five findings from the withdrawn-D50 round and the
  correction, first three recorded on the closed branch cf-161-chore-update-radiance-10]: (a) the
  research lanes failed the R17.3/.4 fetches (silent zero-write deaths) while the working dev-pr
  lane completed the same fetch class — when research attrits, route grounded reads into the wave's
  working lane class. (b) agent-dev-pr hard-denies charts/**/tests/**, tests/**, .agents/plans/*/*
  (deny, not ask): a wave that re-pins test authorities is at least a dev+test(+coord-bookkeeping)
  multi-lane wave; do not route test-authority edits into a dev-pr grant (PAID AGAIN at D52 even
  with the law known — the pre-split must happen at dispatch, not in the brief text). (c) sibling
  worktree paths come from `git worktree list` verbatim, never composed relative to the coord's own
  directory. (d) PARAPHRASE DRIFT INVERTED AN OWNER RULING (D51): 'going TO iq4r' shipped as 'going
  OFF iq4r' inside a launch brief and ran a whole three-lane wave before the owner caught it at the
  PR; law: dispatch briefs quote the owner VERBATIM with direction words intact, put any
  interpretation in a clearly-labeled separate paragraph, and a direction-changing interpretation
  gets a one-line confirm before lanes launch. (e) a CANCELLED lane's /tmp scratch draft is
  UNTRUSTED — the first D52 fact-find left a partial heading to a wrong Q2 conclusion (missed the
  bs4/gqa8 row family); the fresh lane caught it by re-verifying from source. /tmp drafts are leads,
  never banked answers.
- [coord D55, 2026-12-10, BRIEF REFERENCES AGE OUT IN HOURS]: the D55 wave brief carried a CI-witness
  leg pointing at .github/workflows/radiance-render-tests.yaml — retired by #208 the DAY before the
  spawn (GitHub Actions -> Forgejo migration; the dir is now .github_old and its README bars edits).
  The dev lane refused to recreate the directory (that would silently re-arm GitHub scheduling the
  owner had just stopped) and enumerated the leg as owner/coord follow-up instead — the correct call.
  Law: at dispatch time re-ground every file-path the brief names against the CURRENT tree; a wave
  brief is a snapshot and the repo moves under it.
- [dev D55, 2026-12-10, LANE REGISTRATION PAIRS THE CLAIM HEADER]: registering a new lane in the
  testlib LANES table makes test_lane_prose_authority demand the C02-G4 header claim block (pool, kv,
  ctx, rungs) ABOVE the lane's top-level key — a lane block authored entirely inside app-template:
  carries ZERO header claims and reddens only AFTER registration, invisible to the dev slice pre-TEST.
  Law: new-lane waves author the dated claim header block in the SAME slice as the lane bytes.
- [test D55, 2026-12-10, UNBOUND AUTHORITIES ONLY TEETH FIND]: the tp2 planted-sha tooth exposed that
  radianceFetch.lfsSha had no machine consumer (comment grep + a dead p4 table column) — the pack
  ledger could drift sha-only and stay green. Closed in-wave by binding lfsSha+url into the pack leg
  and wiring relocation p4 (a test TIGHTENING, dated riders). Law: when adding an authority, name the
  leg that MACHINERY-consumes it; a byte that only comments know is not pinned.
- [coord D55a, 2026-12-10, QUANT RULINGS READ LANE-SCOPED UNLESS FLEET-WIDE IS SAID]: 'I don't want
  ANY i5 or i6 or 8' was briefed fleet-wide (four KV bytes moved before the owner amended: 'just
  meant for 435, leave i8 in q27 and fn'). Mid-flight amendment was absorbed cleanly (targeted
  reverts, diff-line census as proof, zero KV-class reds) but the cheap fix is at BRIEF time: an
  unqualified quant/rung ruling in a conversation about lane X applies to lane X's family; ask the
  one-line scope question BEFORE dispatch when the wording says ANY/ALL/fleet-style absolutes.
