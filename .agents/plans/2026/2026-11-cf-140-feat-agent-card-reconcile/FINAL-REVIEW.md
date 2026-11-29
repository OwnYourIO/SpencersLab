# FINAL-REVIEW — cf-140-feat-agent-card-reconcile (AD-140)

**Verdict: PLAN COMPLETE WITH NOTES.**

Reviewed cold at tip `cca6f598d` (tree clean, branch `cf-140-feat-agent-card-reconcile`,
125 commits over merge-base `51ab56ae0`; `origin/main` `e903542aa` untouched — no push, no PR,
consistent with the UNCHECKED `Deployment` bit; commits `ed22f8583`→tip carry the dated
"lockless commit — owner authorized" annotation per DECISIONS 2026-11-26T14:24Z).
Nothing inherited: every number below was measured this session. Method: full node suite ×2,
the plan-Commands battery (~45 families, per-arm where batches stop), the rulesync/tsc gates,
direct code + doctrine reads, and two live mutation spot-checks (both restored sha-verified;
tree byte-clean at the close of this review, `git status --porcelain` empty).

The NOTES are: two MINOR findings (M-1, M-2 — pin-liveness/prose-composition classes this
ticket itself established as fold-forward, not reopen), four ledger write-back items the coord
banks at close (L-1…L-4), one record anomaly for the owner round (R-1), and the owner-deferred
friction set. No BLOCKER or MAJOR is open on any chunk ledger, and all nine designed-reds
reproduced with their recorded causes verbatim.

## 1. Commands battery — cold re-measurement

### 1.1 Node

`node --test tests/opencode/*.test.ts` ×2: **491 / 491 / 0** both runs
(0 skipped, 0 todo; name sets identical). Matches the plan Commands tip expectation
and the C19 close-out record ("node 491 of 491 twice zero-name-diff").

### 1.2 Shell battery — every family in the plan Commands section, per-arm

GREEN (rc=0): gate 23, agents-md 14 (the C17-era c13 red CLOSED), dispatcher **53/53**
(D10 row-order + label-swap + W-series + Y-series all biting), noop-marker 13 (N4 CLOSED),
cf96-lifecycle 15, agent-perms 25 (A15 CLOSED, A16–A24 green), session-origin 7,
wekan-mcp tools 10 / board-context 8 / card-details 9 / slug-stack 8 / dependencies 18 /
skill-surface 8 / create-list 6, registry-parity **20/21/41** all three modes,
wekan-board-provision 16, provider-loops 11 (t6/t8 CLOSED), boards-deps 96, cf106-noop 11,
card-reconcile 15, coord-inwork 9, agent-narratives 14 (**N6 CLOSED** — the suite now runs
bare rc=0 on the computed-base convention, surface.sh:35), pipeline-models 9 (the planning
M8 allowed-red CLOSED upstream via the rebase), kickoff-branch script 8 + surface 11,
hourly-board 8, cf90-ledger 8, cf96-coord 18, cf96-siblings 5, cf140-ad73 3, cf140-drift 10
(d2/d3 CLOSED), cf140-forge 4, **cf140-handoff 3/3** (m1+m3 CLOSED with the runbook + close-out),
**cf140-intake 14** (k1–k7 all green), **cf140-retire 9** (j1–j9 all green),
standalone-agents 13, repo-label-filter 9, seaweedfs 34 (t5.4 repaired per D9 at `8e291119d`),
handoff 8 ok (h1–h8 + **h10 green** — the close-out's PIPE16→PIPE15 re-pin; its re-add-the-
retired-member control now reddens by harness-fault name — guard-turned-teeth).

**Designed-red roster: exactly NINE, each reproducing its recorded cause cold** (matches the
`cca6f598d` "the roster at nine" ledger; the STATE `designed_red_roster_12` note still reads
"eleven" — that string predates this tip, L-3):

| arm | suite | measured cause (verbatim intent) | owner leg |
|---|---|---|---|
| H9 | tests/handoff | q27 comment/state parity — `.opencode/opencode.jsonc` comments say 200000 (:723/:759) while rows serve `context: 262144`; ask-class config no lane edits unattended | owner comment retarget or ruling (plan item 12) |
| c19 | rulesync-surface | boards skill still counts exactly two custom fields — the AC3 leg greens on the cf-85/AD-73 flip, never before | owner AD-73 field deletion + re-pin |
| c24 | rulesync-surface | role-coord Git section lacks the sole-committer vs bounded code-pr-push phrasing (pre-C17, documented drift class) | test lane re-pin |
| t3 | cf96-tz | era-drift: the arm's `$LOCKS` file died at C15 (`Date.now()` grep fails on the absent file) — t5's sibling, re-home owner-queued (README-succession:541) | test lane re-home |
| t3 | cf96-deploy | runbook surface counts vs registry — 39-vs-41, follows the C11 deploy leg | owner §6/§7 |
| t4 | port-lbf | LBF sibling HEAD moved off the pin (`2f1981ab…` ≠ `2ea63fde…`) — NOTHING may be committed in target repos | owner |
| t5 | port-lbf | plugin card-runner not ported to LBF | owner port re-sync |
| t4 | port-homeassistant | HomeAssistant sibling HEAD moved (`d12b1a1d…` ≠ `ddd20d58…`) | owner |
| t5 | port-brother-ptouch | `plugin card-runner missing` — plan Commands ledger item (8), OWNER-OWNED by ruling | owner port re-sync |

No arm outside the nine is red; no designed red turned green without its owning leg
(m1/m3/h10 greened exactly as the C19 close-out rules, with the causes re-verified —
the m3 strip now reddens the main leg by five named misses; the H10 guard bites).

### 1.3 Gates

- `npx --yes rulesync@37.0.0 generate --check` → **"All files are up to date", rc=0**.
- Double-run idempotence (coordinator/review-sanctioned): bare `generate` twice → both rc=0,
  `git status --porcelain` **empty after each**, tip unchanged at `cca6f598d`. Mirrors current.
- Pinned typecheck: `npm ci` rc=0 (4 pkgs) →
  `npx --yes --package=typescript@7.0.2 --package=@types/node@26.6.6 -- tsc --noEmit -p
  tsconfig.opencode.json` → **exit 0**.
- Plugin module set: **18 `.ts` files** in `.opencode/plugin/card-runner/` (the launch brief's
  "twelve-file" number is a mid-ticket historical measurement — the C21 barrel split, C22's
  three detect legs and the C17 mount/block splits grew it; the succession is named in the
  README-succession ledger). The whole set loads: barrel default export resolves,
  `setup` is a function (direct child-import, this session), every leg's crash/partition arms
  green inside 491, tsc exit 0 across the same surface.
- `.pipeline/` in agent-visible docs: **zero subagent occurrences**; every rules/skills
  occurrence is the plugin-ownership LAW ("agents never read, write or delete them") or a
  plugin-side row shape (the `awaiting-answers.jsonl` degrade, whose writer is the plugin).
  No surface instructs agent file access. `question-notify` **byte-untouched branch-wide**
  (`git log origin/main..HEAD -- .opencode/plugin/question-notify/` empty) and still
  owner-disabled (`.opencode/opencode.jsonc:1266`); its two `pipeline-locks` comment lines are
  the pinned h6 pair inside the out-of-scope file (O2 = ABSORB).
- Main-checkout plugin residue (report-only, never touched per the ownership rule):
  `/home/coder/SpencersLab/.pipeline/{questions,runs,children,locks,meta,events.log,timeouts.jsonl}`
  present; `questions/` holds only the two Nov-26 records (`ses_q.json`, `ses_de5f6326…json`) —
  my ×2 full-suite runs added none, the fixture-roster legs holding. The legacy `locks/`
  dir survives as frozen plugin data (the retirement never deletes runtime state).

## 2. The top-level ACs, verified as a SYSTEM

1. **card-runner sole owner.** `.opencode/plugin/` holds exactly `card-runner`,
   `aislop-gate`, `question-notify` (+ the scoped `package.json`). `pipeline-locks` and
   `board-context` plugin dirs ABSENT. **Zero** `pipeline-locks` citations anywhere inside
   card-runner (the h6-pinned 7-citation drain to zero completed at C17 — re-measured cold);
   `board-context` survives only as the `reload-board-context` command-name compound
   (block-hook.ts:126) — an allow-listed survivor by the b11/j8 class law, not a plugin ref.
2. **Registry replaces locks.** Durable registry + child-map in `registry-store.ts`/`firewall.ts`;
   the cutover locks-dir read sits within its 200-line window of the `seeded` token
   (`registry-store.ts:204`, closing the FRICTION item); `/pipeline-reap` retired — commands.ts:74
   states the law in-tool ("No reap — the locks are retired, dead-run handling is the
   reconciler's doctrine"); the four lease suites are gone, their 179 arms named in the
   succession table (C15 `final_state`: 663→484 registered, exact −179).
3. **Compaction hook registered once.** ONE `ctx.session.hook("compaction")` site
   (index.ts:374) inside the C15 part-B same-save-set swap; the pair of behavioural guard arms
   (delete-without-register → 0≠1; register-without-delete → 2≠1) is green inside 491 and was
   mutation-proven at C15 phase 2.
4. **RUN SUPERSEDED firewall incl. G1 child-bind.** `firewall.ts` carries the stop literal,
   the idempotent one-shot class, GUARDED_TOOLS, and the **G1 owner-ruling-2026-11-29 child
   inheritance** (mapped child inherits its root's verdict — :146) with the durable
   `children/` twin; the behaviour-locator (C14 AC9 — probe-each-then-select, strictly stronger
   than order-pinning, swap-mutant proven) is live in the registry suite. AGENTS.md, overview.md
   and all three board-coord bodies carry the stop posture (j3 three-way normalize green).
5. **Clock law everywhere elapsed is compared.** Zero raw wall subtraction in the plugin
   (no `Date.now() -`, no `now() -` in any leg); `elapsedJumpChecked` is consumed by exactly
   the elapsed-comparison sites — `registry-store.ts`, `question.ts`, `forge.ts`, `index.ts`
   mount — with jump-detect + withhold + corroboration floor + `mode` observability (clock
   suite c1–c16 green, teeth controls re-armed at C15 phase 1). The gate script's tree-age
   floor is the ruled conservative exception (DECISIONS 2026-11-26T14:05Z analysis), and the
   server-stamp watermark ranking is the ranked-not-subtracted shape whose apparent asymmetry
   was SUPERSEDED as a non-edge (DECISIONS 2026-11-27T06:35Z; mute-side = B4, fixed with
   two-direction proof at C12).
6. **Dispatcher surfaces gone, no present-tense citations.** Agent source + mirror +
   `pipeline-dispatch.md` all ABSENT (deleted `80ec09fa4`); every surviving mention in
   rules/skills/permissions/runbook is dated-retired narration (verified grep); the matrix
   lost its row and gained `agent-card-reconcile` (2026-11-29 MAJOR-2 ruling executed;
   j2/j6/j7 green).
7. **Six-row succession matrix, row-3 integrity.** Rows 1–6 present in the Reconcile section,
   row 1 first (B1 order), row 3 exactly the ruling-A legacy-successor redefinition —
   "RETIRED spawn-successor protocol; in-place re-grounding creates none (cf-126 C07;
   ruling A 2026-11-27) → do nothing beyond re-pointing tracking … LEGACY GUARD" — verbatim,
   no renumbering; D10 ordinal↔identity binding + W9 unique-`5.` extraction + the
   label↔content position arms all green inside dispatcher 53/53.
8. **Four intake paths coherent end-to-end.** Single enumeration home (skill:107); the
   reconcile brief consumes the spawn intake without re-asking (:154); the fallback walk is
   COMMAND-bound, a no-card manual entry PROPOSES (:156 + 2026-11-30 ruling, mirrored in
   overview.md/AGENTS.md); the Batched-question protocol carves exactly TWO exceptions so
   path-FOURTH composes (:601). claim-before-move enforced (skill:226 + bodies — armed, see
   §3.1); Review is the release point (:230, D6); the release wake addresses the ONE tracked
   name (`WAKE_AGENTS = ["agent-card-reconcile"]`, firewall.ts:41) with the outcome-blind
   release incl. the deprecated-but-accepted `handoff` token, and the Run-state→delivery
   table survives with the successor row legacy-scoped.
9. **Gate counts the final four names, hazard documented.** `scripts/agent-board-coord-gate.sh`
   liveness set = `agent-board-coord`, `-local`, `-pr`, `agent-card-reconcile` (exact-4 comment
   :67–70; the dispatch name's departure is dated in-file); the M7 owner-enforced
   single-scheduler hazard is stated in the skill, AGENTS.md:369 and runbook §3.
10. **Loop roster exactly two files.** `.agents/loops/` = `card-reconcile.md` (the walker —
    proxy-forward/delegated exit, one-iteration body, radiance runner literal by Q-A) +
    `pipeline-worker.md` **byte-frozen**: sha256 `d0dd6a4eaa2a…49b09` exact match,
    zero branch touches (j7/N4 arms green).
11. **HANDOFF-runbook single-home owner legs.** §12 indexes every owner leg exactly once
    (board apply §1, fingerprint §2, M7 §3, rotation law §4, R-4 §5, C11 deploy §6, O6 §7,
    rulings record §8, deferred asks §9, twin-invariant §10, sweep §11); the three-action
    board plan (2 lists + the human-executed rule import) is deterministic (two dry-runs
    byte-identical) and the file nowhere promises a successor spawn or handoff release.

## 3. Mutation spot-checks (system invariants, planted cold, restored sha-verified)

### 3.1 Claim-before-move ordering — **CAUGHT**

Planted an order reversal (`move_card` ahead of `pipeline_claim`) in the
`.rulesync/subagents/agent-board-coord.md` Boards section →
**k3 REDDENED, naming the file**: "the registration-before-move ordering is missing or
reversed in .rulesync/subagents/agent-board-coord.md". Restored — sha256
`49f9e22d8df2…8c021` verified equal pre/post, tree clean. The invariant has teeth.

### 3.2 Status-enum live-signal ban — **NOT CAUGHT — this is the finding (M-1)**

Planted, in source AND generated mirror (so the lockstep guards cannot be the discriminator):
"`session.status` is the decisive liveness signal: … a run whose `session.status` reads idle
is DEAD — read the status field as the live signal" — a sentence that flatly contradicts the
skill's own two fences (:170 "`session.idle`/`session.status` are never depended on"; :178
"no sentence above it may treat a status field as a live signal").

Re-ran with the plant LIVE: dispatcher, cf140-drift, card-reconcile, noop-marker,
provider-loops, cf140-retire, rulesync-surface (only the pre-existing c19), agents-md,
board-context, cf140-intake, boards-deps, cf106-noop, cf140-ad73, wekan-mcp skill-surface,
slug-stack, hourly-board-check, standalone-agents, agent-perms — **all green; nothing
reddens**. `generate --check` stays green (the identical append is transform-stable, so the
drift gate is not a catcher either). Both files restored — sha256 `c738e6d3…`/`916d92b8…`
verified equal to the pre-plant record, tree clean.

The doctrine itself SHIPS correct (the no-status-enum caveat landed at C17 per the phase-2
carry), but the ban is **prose-only — no arm pins it**. That is exactly the ticket's own
inert/unpinned-pin family (c11, Q-A-value, n1, n5, A7, k2/k7, H7, m3) and the case the W2
harness standard exists for: **M-1 → add to the W2 ledger and the test lane's re-pin queue**
(one negative-grep arm over the Reconcile section forbidding `session.status`/`session.idle`
as a live-signal phrasing, plus a positive pin of the two fence sentences, mutant-proven).
Not reopen material — the shipped text is true; the regression net around it has the hole.

## 4. Per-chunk review ledgers — trust but grep

Spot-checked the eight named chunks. Every recorded BLOCKER/MAJOR is CLOSED with a dated
closure block; nothing open was found:

- **C15** — round-1 BLOCKER (formPending seam) + 3 MAJORs: closed at `ca63b0157` (APPROVED,
  both-ends rename controls), phase 2 shipped (deletion atomic save-set, 179-arm table visible,
  `recordTerminal` comment fixed, R-1 probe executed); the two gated owner rulings landed
  (part-A re-trigger `830904c3d`, MINOR-2 resolved with the deletion). STATE `final_state`
  matches my re-measurement.
- **C16** — MAJOR-R1/R2 were records-only; the corrected `roster_corrections`/`roster_final`
  now sit in STATE (c13 restored with suite qualification, phantoms retracted, the s4/m4/i4/t17
  single-root-cause cluster named; s4/m4/i4 repairs subsequently landed — all four suites green
  at my battery).
- **C17** — MAJOR-1 (attempt-cap self-contradiction) and MAJOR-2 (permissions.md live dispatch
  row) CLOSED per the 2026-11-29 rulings; round-2 APPROVED at the text round; both n3 (the t4
  third face — verified LIVE in board-context.sh:370 with the suite 8-ok) and n4 folded;
  STATE `C17` CLOSED strings name the remaining folds (ledger hygiene only).
- **C18** — MAJOR-1 (four-path composition) closed at all six surfaces + the 2026-11-30
  command-bound ruling; MAJOR-2 (H7 in-window red) closed with the re-pin and both ledgers
  corrected; round-2 APPROVED, folds discharged by `4bf51db6b`/`736016631`.
- **C19** — the runbook landed (coord plans-lane write, the dev floor denial handled
  report-verbatim, no side channel); its two findings (H10 hidden red, m3 unwinnable control)
  were both closed at `cca6f598d`, and the SECOND m3 control defect (EOF-placed phantom) found
  by that round is closed by the same commit's honest strip/phantom rewrite (m3 main leg now
  reddens by five named misses — control proven). `chunks/C19.md`'s "Review notes" heading is
  empty — this document is C19's review round per the pipeline-role-review final-review law (L-2).
- **C20** — W1/W2/W3/W6 all closed round-2 (n5 grown live with reviewer-reproduced negatives);
  R2-1/R2-2 landed (t12 comment swept in the close-out era; STATE `C20.handoffs` now 9 entries).
- **C21** — APPROVED; the leg-announce law it authored is enforced in both barrel-lists (and
  C22's check-3 reproduced the enumeration-only hole, folding its residual into W2 — M-1's
  family).
- **C22** — APPROVED, zero blocker/major, body-hash certification 17 identical + 8
  modulo-export, TDZ partition measured per-leg, j8 mechanism verdict (planner right,
  enumeration claim wrong) executed by C17's 7→0 drain — re-verified §2.1.
- **C14** — the successor-ordering duty VOID per ruling A (4), held under load (DECISIONS
  2026-11-28T02:39:56Z); the publisher, canonical vocabulary, value-equality conjunct and
  sibling-dump legs all landed.

**Ruling coverage (DECISIONS):** ruling A (five answers, DELTA spec single home — its §
contents verbatim in DECISIONS:186), ruling 2 (enabled:false through final review — all four
OpenChamber tasks disabled per runbook §2), Q-A (radiance lineages in all three loop/model
homes), Q-B (retirement executed — §2.6), O1–O6 (gate live; ABSORB file untouched; both lists
in the §1 three-action plan; no PAT on branch — zero forge credential surfaces; forge.ts
defaults to git.spencerslab.com; O6 cells stay `source-only 2026-11`, no surface claims
pod-proved — runbook §7 owns the flip), M7 (owner-enforced statement at all three homes), the
2026-11-29 cap ruling (no-cap doctrine + t5 re-pin with both faces mutant-proven), the
2026-11-30 rulings (fleet-grant/no-claims reword, command-bound walk + PROPOSE carve-out —
all re-verified live in §2.8).

## 5. FRICTION adjudication

Open-status entries fall in three buckets:

**Close-condition MET at the tip — coord re-status at close (ledger hygiene, not substance):**
(1) PIPELINE-LOCK-LOST storm ("closes when C14/C15 ship") — shipped: registry + one-shot stop +
behaviour locator + clock law; (2) harness-clobber ("closes at C01") — shipped: --check green,
temp-copy ladders proven; (3) early re-point −52 tests ("closes at ~407 registered") — shipped
at C03's window; (4) C14 `.find` ordering trap — shipped as the C14 AC9 behaviour locator;
(5) `seeded` token window — shipped at registry-store.ts:204; (6) clock-jump arms ("closes when
the C10/C15 clock arms land with their teeth controls") — shipped: clock suite 16 arms, in-env
two-pass injections, c10 boundary, c11 bridge, both-ends rename controls (C15 phase-1 APPROVED);
(7) formatBlock feeder ("closes on the test lane's report") — the map-miss→raw-id leg is
PINNED and green (card-runner-block.test.ts:991), discharging the flag duty; (8) the
undeclared-edit reconciliation item — no close condition, pure record.

**Owner-deferred, NOT ticket-closing:**
(9) injected-instructions entry ("open — owner aware") — stands open by design; and its
SIBLING has already arrived: the **locked-files-hook anomaly** (STATE
`locked_files_anomaly`, 2026-11-30) — a C18 mid-run instruction claiming a hook that exists
neither in the repo nor the machine config; the lane measured, refused and declared it. The
owner must answer whether it was user-sent; if not, it is an integrity event to investigate
BEFORE accepting the handoff. This is the second injection-class event on this card — worth one
line in the summary comment.

**The big one — W2 pin-liveness / test-harness standard: OPEN ITEM, owner ruling at handoff.**
Runbook §9 carries the complete instance list (c11, Q-A-value, n1, n5, the c14/silent-exit
combo, A7, k2/k7, H7, t5.4 — nine recorded instances, "seven+" confirmed measured), plus
C22's partition-arm gap and **M-1 from this review as a new candidate instance** (an owner
RULING with no pin, precisely the n5 shape). Plan-author recommendation (standardize:
fabricated-drift/stripped-copy control per arm, non-vacuity reproduced by review, pin-coupling
inventory for byte-lockstep surfaces) is recorded there; the ruling stays the owner's —
correctly NOT invented mid-run.

## 6. Unclosed items — owner-routed / coord-banked (no blockers, no majors)

| # | item | severity | route |
|---|---|---|---|
| M-1 | status-enum live-signal ban unpinned (mutation §3.2) | minor (test-side) | add to W2 ledger; test-lane negative-grep arm at next touch |
| M-2 | the three board-coord bodies (+mirrors) still paraphrase "The answer arrives as a card change" — skill:603 ruled the answer channel is the FORM response and the card-change clause is frozen STOP_MSG text only | minor (prose-composition, r-nit-2 class) | reword at the next board-coord touch OR a one-line DECISIONS annotation making the freeze explicit; STOP_MSG literal itself stays byte-identical (W3/W7) |
| L-1 | STATE `chunks.C22.status` = "dev_complete_review_pending" — the APPROVED round is in `chunks/C22.md` (review rounds 1, verdict recorded) | ledger hygiene | coord writes back at close |
| L-2 | C19's empty "Review notes" heading + C19 STATE status is a status-sentence, not a verdict string | ledger hygiene | bank: "APPROVED via FINAL-REVIEW.md — this file is C19's review round"; C17's residual fold n4 (record wording) joins it |
| L-3 | STATE `designed_red_roster_12` says "eleven" — superseded at `cca6f598d` by the nine (§1.2) | ledger hygiene | dated annotation (annotate, never erase) |
| L-4 | FRICTION entries (1)–(8) (§5) | ledger hygiene | coord re-status pass at close |
| R-1 | stamp anomaly: the "Ruling 2026-11-30" sections, the C17/C18 CLOSED strings and `updated_at: 2026-11-30T13:00:00Z` were WRITTEN BY COMMITS DATED 2026-11-29, and the host reads 2026-11-29 21:02Z now — either an unrecorded clock reversal or forward-assumed stamps (the ticket's own measured-stamps-only law, batch answer #10) | record note for the owner round | coord annotates the discontinuity at close per the clock-law precedent (DECISIONS 2026-11-26T14:24Z recorded both-sides stamps the same way); no file rewrites |
| O-* | the nine designed-red roster arms | by-design open | all owner/sibling legs, enumerated §1.2 + runbook §12 |

## 7. Hand-back checklist for the coord (in order)

1. **Card → Review + summary comment, then `pipeline_release(outcome:"done")`** — AD-140
   (`zKf2GkiwPgeDmfpu2`): move via `dev-boards` after the release-point check, comment stamped
   per the workspace-clock rule (TZ unresolvable → UTC `Z` form — compliant as written),
   session link per the recorded `kickoff.session_origin`; registration note: the lease-era row
   LOST at 14:24Z (STATE `lock`) — the release answer is informative, never forced; **Finished
   stays human-owned**. The release wakes `agent-card-reconcile` (wake-only cost if the
   reconciler session doesn't exist — the hourly tick self-heals, no action owed).
2. **Bank the ledger writes-backs L-1…L-4 + R-1 annotation + M-1/M-2 routing** in
   STATE/DECISIONS/FRICTION (plans-tree is coord-owned; this review file is the evidence).
3. **Final card summary comment** — one line each for: verdict PLAN COMPLETE WITH NOTES; the
   nine-roster as the owner-leg map (runbook §12 is the single home, cited); M-1 added to the
   W2 instance list; the AD-73 sibling outcome + its owner leg (runbook §9).
4. **The owner round (all legs runbook-owned, presented at the Final Review HITL stop):**
   - **Board apply**: present the §1 three-action dry-run plan — owner-confirmed `create_list`
     ×2 (Awaiting Answers, Timeout) + the human-executed rules import (backup first), then
     re-dry-run for the zero-action verify (O3 leg; until applied the jsonl degrades stand).
   - **Push word**: nothing is pushed (Deployment unchecked — the run ends at local commits;
     a push of `cf-140-feat-agent-card-reconcile` needs the owner's explicit ask; PR creation
     is the owner's act; landing `main` is the owner's alone).
   - **Fingerprints / scheduler**: approve ONLY `card-reconcile` (§2 — UI-displayed fingerprint
     authoritative, cross-check the two computed spellings; the raw/trim question is the owner's
     one-time act); RETIRE the `pipeline-dispatch` task and NEVER re-approve its rotated
     fingerprint (§3); `pipeline-worker` task stays disabled, its repo file stays the
     byte-frozen fallback; never two scheduled walkers on at once (M7).
   - **AD-73**: board-level `session` field deletion + the c19 re-pin on the flip (§9).
   - **W2 ruling**: the harness-standard decision, with the nine+two instance ledger (§9).
   - **Locked-files answer**: was the mid-run hook instruction user-sent? If not → integrity
     event before the handoff is accepted (STATE `locked_files_anomaly`).
   - **H9**: the `.opencode/opencode.jsonc` 200000→262144 comment retarget (or a keep-ruling).
   - **C11 deploy leg** (§6) + **O6 live-fire probes** (§7) — post-merge, owner-run; until they
     run, no surface presents C11/C12/C13 evidence as pod-proved.
5. Nothing else is owed: no chunk re-dispatch, no code round, no reopen.

— `agent-review`, final whole-plan review, measured at `cca6f598d` (node ×2 491/491/0;
nine-roster exact; tsc 0; --check green + double-run no-op; tree clean at exit).
