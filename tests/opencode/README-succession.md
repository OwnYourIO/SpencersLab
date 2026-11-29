# Lease → card-runner succession table (C15 part A′)

Built at tip `2ea087eb7` by the test lane, as the pre-deletion artefact for C15 part B
(`chunks/C15.md` will carry it in the review notes). Law: **coverage migrates, never vanishes**
(DECISIONS 2026-11-24, restated in C14). Every arm of the four lease suites
(pipeline-locks-core 48, -engine 84, -reap 32, -tick 15 = **179**) gets one disposition:

- **MIG** — a card-runner arm already asserts the same law (same subject, same failure mode).
- **NEW(n)** — migrated via a successor arm WRITTEN for this table (S1–S6 below), proven
  two-directionally (planted violation reddens it; honest shape greens it; all reach the seam
  through names production mounts).
- **RET** — retired WITH the lease: the behaviour is the machinery being deleted. Why is stated
  per row; two rows are SUPERSEDED-BY-RULING (flagged ★) — a law CHANGED, not lost; part B's
  reviewer must read those before accepting any "quietly lost" claim.
- **GAP(Gn)** — no successor and none honestly writable; the deletion review must route it.

Six arms were written for this table (all green + mutant-proven at this tip):

| id  | suite | arm |
|-----|-------|-----|
| S1  | card-runner-registry | the own-dead re-claim IS the sanctioned takeover … / FOREIGN claim carries no tag |
| S2  | card-runner-registry | collision, durable form: … the firewall decides the holder |
| S3  | card-runner-registry | session.updated maps the child twin IDENTICALLY … re-delivery claims once |
| S4  | card-runner-registry | g14: the execution-terminal legs — exec_terminal audits the join, a turn end NEVER releases |
| S5  | card-runner-core    | t11: .pipeline/ remains gitignored with the plugin-owned stores |
| S6  | card-runner-alerts  | the dead-run comment AND the timeouts.jsonl row carry the takeover hint |
| S7  | card-runner-registry | g15 ×4: the MAJOR-C trigger — pump event re-classifies end-to-end (a); bounded: same-id never re-kicks, burst = running+1, new id still runs (b); clock law binds the triggered path busy-live (c1) AND terminal-dead (c2, reddens under the withhold-deletion — re-proved this round) |
| S8  | card-runner-alerts  | h3-race ×2: the alertedAt stamp re-read abstains on a mid-flight takeover heal (reddens when the dev's fix is reverted — M2), and still lands on a moved row (second pass silent) |

S8 additionally pins the alerts.ts race correction the trigger exposed; it has no lease
counterpart row (the fix is part A's own), which is why it adds no reclassification —
proven necessary by mutant M2b: every pre-existing arm stays green with the re-read
reverted; S8 is the only arm that sees that bug.

## pipeline-locks-core (48)

| lease arm | D | target / why |
|---|---|---|
| K1 defines LABEL_PREFIX/DEFAULT_PIPELINE/tool names once | MIG | g5 pins the successor's three tool names exactly; the label constants die with the lease (g10 pins their absence) |
| K1 plain-object shape, not Plugin.define | MIG | card-runner-core t1 |
| K1 no hardcoded MCP URLs/hosts/credentials | MIG | core t1/t2 + alerts h3-hygiene (named-constant discovery) |
| K1 gitignores the runtime lock directory | NEW(S5) | core t11: `.pipeline/` line + git check-ignore over runs/children/jsonl/events |
| K2 keeps/trims/dedupes/sorts Pipeline:-remainder | RET | label→set derivation is the lease's identity model; successor identity = one row per card; C17 drains the label surface; g10 positively pins absence |
| K2 default-pipeline fallback | RET | same family — no pipeline sets exist post-lease |
| K2 case-sensitive prefix match | RET | same family |
| K3 sanitize charset for lock filenames | RET | lock filenames die; successor filename safety = safeName + g1/g3 row-name pins |
| K3 canonical leg preferred (resolveRoot) | MIG | card-runner-core t3 |
| K3 worktree .git-file → main checkout | MIG | core t3 (gitdir parse, suffix stripped) |
| K3 falls through on every miss, never throws | MIG | core t3 |
| K4 one lock per member, sorted set | RET | multi-file set model dies with the lease |
| K4 omitted/empty set normalizes to default | RET | same |
| K4 refuses second claim, same session different set | MIG | g4 — a DIFFERENT card is refused (one card per session) |
| K4 records claim through ctx.storage + fallback | RET ★ | the storage seam dies; the successor ships a STRONGER law, positively pinned: core t9 + registry g11 (zero ctx.storage anywhere) |
| K4 arms the claim-time reap + pin | NEW(S7) ★ | the claim-time-reap SHAPE retires; the LAW (verdicts act promptly, not on next load) now has a live arm: g15(a) — the pending-form hold ENDS through the pump alone, no reload |
| K5 overlapping sets: one wins, loser rolls back | NEW(S2) | durable form: one row, newest wins, the firewall blocks the loser — exactly-one-runnable-holder pinned end to end |
| K5 same-set concurrent claims: one wins | NEW(S2) | as above |
| K5 disjoint concurrent sets both win | RET | no sets; per-card independence follows (g4 different-card refusal) |
| K6 atomic write, no .tmp, touches file | MIG | g1 torn-write arm + core t4 |
| K6 tmp-write failure preserves prior content | MIG | g1 (prior row survives a rename boom) |
| K6 readLock null on corrupt/missing, keeps unknown keys | MIG | g1 tolerant decode (unknown-keys half: successor validates what it consumes — g1 full-shape pin) |
| K6 appendEvent parseable JSONL, never rejects | MIG | h3-aa (failing append degrades) + g11 never-throw battery |
| K6 newLockRecord v2 shape, holder entries | MIG | g1 "claim lands the full row (B3 shape)" |
| K7 mismatched owner blocks WHOLE release | MIG ★ | g13 "NEITHER row NOR mapping stays QUIET" + MAJOR-2 arms — the law CHANGED shape (block-whole → per-identity inform-and-touch-nothing), not lost |
| K7 owner deletes set, audits, cleans | MIG | g4 "release retires the row… outcome verbatim" + h4' wake legs |
| K8 status groups claims, names caller's | MIG | g4 "status reads the registry" + commands h2 grouping |
| K8 surfaces reaper meta/lastReap | RET | reaper meta dies; successor forensics = run_dead deadAt + alertedAt rows (g12, h3-verdict) |
| K9 registers FOUR tools under exact names | MIG | g5 — the successor pins exactly THREE; the delta IS the heartbeat retirement, actively asserted |
| K9 degrades on empty ctx, returns cleanup | MIG | core t2 (hostile ctx) + h1 disposal (cleanup contract) |
| cf-96 zone: one formatter, both $TZ geometries | MIG | core t10 localIso parity (+ cf96-tz suite) |
| V1 live foreign holder refuses, writes NOTHING | RET ★ | the refuse-and-write-nothing SHAPE died by the re-point law (C14 reviewed): the row lands for newest-registration, the answer informs; the surviving guarantee = S2 (one holder at the end, firewall decides) |
| V1 shared:true appends holder, reports co-tenants | RET | co-tenancy was lease doctrine; owner: sharing never survived to the registry; g10 pins 'shared' absence |
| V1 shared does not bypass one-claim | RET | guardrail follows its parent law |
| V1 unreadable lock fails CLOSED — refuse, never merge | RET ★ | the successor deliberately chose tolerant decode + reseed (fail-OPEN identity) — C14's ruling, pinned g1; flagged so part B reads a POLICY CHANGE, not a loss |
| V1 card id is a legal pipeline key | RET | key space gone; cardId→row naming pinned g1/g3 |
| V2 release removes only ITS holder, leaves file+co-tenant | RET | per-holder coexistence dies with the lock file model |
| V2 non-holder release refuses, touches nothing | MIG | g13-quiet + S1 foreign side (informative shapes; refusal→quiet is the ruled change, law survives) |
| W1 done release, tracked session, prompts cardId+outcome+walk | MIG | h4' "a tracked reconciler-marked session is woken…" |
| W1 return shape frozen {ok, released, setId} | MIG | successor's own frozen shape pinned verbatim by g13/g14-era release arms ({ok, retired[], staleMappingCleared}) |
| W1 no tracked session: succeeds + fail-loud note | MIG | h4' |
| W1 failing prompt leg degrades, release survives | MIG | h4' |
| W1 empty release wakes nothing | MIG | h4' + g13-quiet |
| W1 two releases queue two wakes | MIG | h4' |
| W1 wake fires with no sessionPrompt collaborator | MIG | h4' (absent-seam leg) |
| W2 handoff frees set, audits token, wakes | MIG | g4 three-outcome loop |
| W2 handoff accepted end-to-end through spec | MIG | g4/h4' (tool-surface acceptance) |
| W2 done/abandoned unchanged by new token | MIG | g4 (loop covers all three, same pins) |

## pipeline-locks-engine (84; loop rows expanded)

| lease arm | D | target / why |
|---|---|---|
| E1 throttle window beats (×1) | RET | heartbeat machinery; successor liveness law positively pinned = derived (g5 absence + c-suite verdicts) |
| E1 forced beats (×1) | RET | same |
| E1 two-pipeline both-files beaten (×1) | RET | same |
| E1 unlocked session beats nothing (×1) | RET | same |
| E2 one member deleted → set-wide lost, maps cleared, STOP pinned, nothing recreated | MIG | g6 "the stop fires ONCE…" + S2 (identity block, no file deletion exists to test — the block is the successor act) |
| E2 strictLockLoss: edit/write/bash only | MIG | g6 (guarded tools throw; read-side free) |
| E2 stolen member takes same path | MIG | g6 "a fresh setId… NOT blocked" inverse + S2 |
| E2 session with no claim never guarded | MIG | g13-P (parked run unblocked) + no-row sessions |
| E2 guard fires through a MAPPED CHILD session | NEW(G1) ★ | CLOSED at C17 (owner ruling 2026-11-29): the child-bind leg RE-ACTIVATED in firewall.ts (readChildTwin, consulted only when the session binds nothing directly) and the closure arm SHIPPED — tests/opencode/card-runner-firewall.test.ts (6 arms, production seam: mounted setup, pump-written twins, behaviour-located guard; child-of-live allowed, child-of-superseded/dead blocked, unmapped fail-open, verdict inherited, once per (cardId, blockedSetId), direct-binding precedence). Mutation-proven both ways: consult disabled → 5 arms redden; consult unconditional → the precedence arm reddens |
| E2 default ON, only explicit false disarms | MIG ★ | g6: the successor has NO off-switch at all (default-ON is absolute; the config leg retired) — strictly stronger |
| E3 session.created maps child + audit | MIG | g7 |
| E3 parentID dual-read (info envelope) | MIG | g7/S3 (shape-agnostic dual read) |
| E3 session.updated behaves identically | NEW(S3) | g7 dual-event arm (CREATED_EVENTS pair pinned through the mount) |
| E3 child of unknown parent maps NOTHING | MIG ★ | S3 third leg: successor DELIBERATELY maps the twin with cardId:null (topology over isolation — the reconciler reads parentID chains); shape changed, law (record truth) survives |
| E3 resolveRoot parent-chain + 60s negative cache | RET | root-walk machinery; successor root resolution = core t3 |
| E4 idle → zero beats; started beats again | RET | beats die; "the clock keeps ticking through stops" is now doctrine (skill) + derived verdicts (g12/c-suite) |
| E4 child's started beats root's set | RET | beats die |
| E4 succeeded clears executing, NEVER releases | NEW(S4) | g14 (turn end ≠ iteration end, pinned at the consumer) |
| E4 failed/interrupted stamps every member + exec_failed | MIG | S4 (exec_terminal audits kind+join; no member files exist — record, don't rewrite the world) |
| E4 releaseOnFailure deletes the whole set | RET ★ | retired by owner ruling quoted in firewall.ts comments: terminal-failure handling IS the dead triple + takeover resume now (g12, g13-BC, S1) |
| E4 child's failure changes nothing on root | MIG | S4 (child sessions → null-join, informative) |
| E4 unknown events ignored, never throw | MIG | S4 degrade leg + h1-wedge + g11 |
| E5 toolAfter beats root, pipeline_* skipped | RET | beats die; tool surface pinned by g5 |
| E6 for-await never reads sessions/storage inline (#55318) | **GAP(G2)** | successor pump AWAITS handleFormCreated, which can await getSessionSafe (question-hook fallback) — the #55318 shape is NOT provably gone; no green arm is writable against current code. Routed: part B must either get a dev fix (kick-style fire-and-forget for transport-bound legs) or record the accepted window. Law rows 2 below share this gap |
| E6 dual-read envelope idiom | MIG | h4'/g7/S3 (all dual-read tolerant) |
| E6 question/permission waiting machinery EXCISED | RET | the successor has no waiting machinery (c-suite + human-stop doctrine live elsewhere); text-guard dies with the file |
| E6 no OS cron / no keep-alive-through-stop | RET | successor carries ZERO timer code (kick re-runs are promise continuations — firewall.ts design note); recommend part-B acceptance grep `setInterval\|setTimeout` over card-runner as the successor check |
| E7 startEngine schedules both timers; stop clears | RET | no timers (see E6 row) |
| E7 reap timer fires with trigger (×1) | MIG ★ | the timer shape retires; the re-arm prompt lives in g15(a) (exec-terminal → pass, no reload), bounded by g15(b) |
| E7 timer callbacks swallow their errors | RET | the never-throw law migrates positively: g11 + core t2 + h4' degrade legs |
| E8 subscribes with signal, NO types filter | MIG | composite: one subscription feeds wake-track (h4'), child maps (g7), wedge records (h1-wedge) — all through the mounted pump, and h1-disposal proves the signal |
| E8 never-settling session read must not stall the loop | **GAP(G2)** | same law as E6 row 1 — successor awaits collaborators inline in the pump; no honest green arm today |
| E8 cleanup aborts the subscription signal | MIG | h1 "disposal on unload" (non-vacuity proven: abort-break strip reddens it) |
| E9 restart-resume rebuild from ctx.storage scan | MIG | g2 (filesystem scan rebuild) + core t9 (storage ban) |
| cf-96 zone formatter | MIG | core t10 |
| U1 co-tenant beats are per holder | RET | coexistence dies with holder lists |
| U2 reaped co-tenant leaves survivor guarded (×2) | RET | same; successor precision = identity binding (g6) |
| U3 lock-lost pin carries takeover instruction | MIG | S1 + g6 (RUN SUPERSEDED + sanctioned-resume question verbatim) |
| U3 no self-reclaim until explicit card-id claim | MIG | S1 (the resume IS a fresh claim; healed row, new setId) + g13-BC |
| U3 STOP literal is ONE constant, extended | MIG | g6 "ONE literal — identical across fires" + locateGuard exactly-one-thrower |
| U3 stop answered by continuation, never lease-extend | MIG | S1/g13-quiet + g6 (no extension verb exists) |
| X1 agent+marker tracks (×1) | MIG | h4' track legs |
| X1 session.created tracks identically (×1) | MIG | h4'/S3 dual-event shape-agnostic |
| X1 one leg short tracks nothing (×1) | MIG | h4' "a WAKE_AGENTS agent WITHOUT the marker" |
| X1 tracking never throws on malformed (×1) | MIG | h4' shapeless leg |
| X2 FULL-roster pointer+note loop (×8) | MIG | compaction h1 FULL loop (7 names) + h4'-retired-dispatcher + h5/h6 (the dispatcher's 8th leg migrates to its OWN retirement pin — ruled by C17 Q-B, not lost) |
| X2 card id rides pointer when claimed (×1) | MIG | h1 (registry-row weave — the successor's join, strictly re-homed) |
| X2 throwing entry seam costs a note (×1) | MIG | h1 "a throwing entry seam…" |
| X2 setup registers the compaction hook exactly once (×1) | MIG† | h1 SAME-named arm — currently one of the three phase-2 survivors RED by design (double-hook window until part B deletes the lease); the successor EXISTS |
| X2 fabricated-roster control (×1) | MIG | h1 composite: FULL loop × generic loop pins the split from both sides (engine's spread mechanism died with the module) |
| X3 generic-roster loop (×8) | MIG | h1 generic loop (incl. undefined/null shapes) |
| X3 missing/unshaped degrade (×1) | MIG | h1 |
| X3 request-free never throws (×1) | MIG | h1 |
| X4 envelope-shape rows, unknown agent, claimed join, child-like-root, two-rows-no-dedupe, shapeless, record-only, non-compaction silent, never-notifies, source-scan | MIG | h1-wedge arms 1:1 (ten rows; "RECORD ONLY" successor asserts row byte-identity — stronger) |
| X4 events.log readers tolerate new ev token | MIG | composite: every successor reader token-filters (clockJumpRows, seamTrustRows, g13 audit filters, h4 note filters) |
| X5 tracked reconciler woken (×1) | MIG | h4' |
| X5 dispatcher-parity wake (×1) | MIG ★ | h4' INVERTED by ruling (retired dispatcher wakes NOBODY) + r5 parity (now legitimately green) — the law flipped by owner decision, recorded |
| X5 one leg short (×1) | MIG | h4' |
| X5 shapeless never throws (×1) | MIG | h4' |
| X5 fabricated-roster wake control (×1) | MIG | h4' + r5 |

## pipeline-locks-reap (32)

| lease arm | D | target / why |
|---|---|---|
| R1 stale → .reaped + reaped audit + lastReap meta; fresh survives | MIG ★ | the dead VERDICT migrates (g12 + c-suite: terminal∧stale∧no-successor); .reaped dir + lastReap meta die with the reaper; successor forensics = run_dead/deadAt/alertedAt audited rows |
| R1 parse-error/old-schema reaps BY MTIME | RET ★ | mtime-as-evidence was explicitly abolished repo-wide (content-hash law); corrupt input → tolerant decode (g1), never an age guess |
| R2 two stale members → one move/comment/alert naming both | MIG | h3 grouping ("ONE PER CARD") — the per-CARD unit survives; per-set naming retires within the same arm |
| R2 partially-reaped set reads COMPLETE (union) | RET | set union dies |
| R2 legacy record without pipelineSet contributes own name | RET | same |
| R3 failing board legs append full row, reap succeeds (×1) | MIG | h3-board "each failing board leg degrades to the jsonl row + board_move_err" |
| R3 no-Timeout-list degrades the same (×1) | MIG | h3-board |
| R3 null client still queues (×1) | MIG | h3-board |
| R4 reaped-but-fresh-heartbeat restores + reap_raced audit | RET ★ | the race itself dies (no beats to refresh); its PROTECTED PROPERTY — never kill a live run on stale timing — lives on positively: unreachable≠dead (g12-M1 proof), fresh record heals (g13/S1), clock-law withhold (c6/c7/c11) |
| R5 concurrent reap skipped under guard (×1) | NEW(S7) ★ | the guard-dir shape retires; the LAW (one pass at a time, late kicks coalesce) is now pinned live: g15(b) counts runs-dir scans ÷3 — the held-pass + burst collapses to running+1 |
| R5 stale guard recovered (×1) | RET | same |
| R5 guard does not leak (×1) | RET | same |
| R6 alert seam rejecting changes nothing (×1) | MIG | h3-ha "rejecting callHA swallowed" |
| R6 call_service pinned shape + 240 (×1) | MIG | h3-ha ×2 (shape + ceiling) |
| R6 rejecting callHA never rejects (×1) | MIG | h3-ha |
| R7 happy move+comment, 2h text (×1) | MIG | h3-board happy (dead-run text builder, single spelling) |
| R7 FLAT/NESTED client shapes identical (×1) | MIG | h3-board |
| R8 no literals, named keys, staleMs = 2 h (×1) | MIG | h3-hygiene + RUN_STALE_MS named (c-suite reads the constant, never a literal) |
| R9 /pipeline-reap + /pipeline-status executors (×1) | MIG | h2 (status groups the registry; reap RETIRED — the negative-inventory leg is the successor's own pin of this verb's death) |
| R10 audit records carry contract fields beside at+ev (×1) | MIG | h3/g13/g14 row-shape assertions (every successor family pins its fields) |
| R11 Timeout-list-absent: comment + row + skipped move (×1) | MIG | h3-board |
| R11 failing comment: one attempt, no storm (×1) | MIG | h3-board (re-pinned this session: attempt log counts failures) |
| R11 comment ONCE PER CARD through the flow (×1) | MIG | h3-board grouping |
| cf-96 zone formatter | MIG | core t10 |
| V3 stale holder pruned, file survives (×1) | RET | holder coexistence dies |
| V3 file reaped only when LAST holder stale (×1) | RET | same |
| V3 row names the pruned card only (×1) | RET | same |
| V4 Timeout comment + row carry continue-anyway hint (×2 rows) | NEW(S6) | alerts: hint text pinned on BOTH surfaces (one builder, no drift) |
| V4 re-claim after reap tagged takeover, record+audit (×1) | NEW(S1) | registry takeover arm |
| V4 card-id claim with NO reap record: no tag (×1) | NEW(S1) | foreign-side leg |
| V4 takeover leaves the reaped record untouched (×1) | RET | co-tenant forensics die |

## pipeline-locks-tick (15)

| lease arm | D | target / why |
|---|---|---|
| T1 baked defaults when no config (×1) | MIG | core t8 |
| T1 legal overrides per-key, rest default (×1) | MIG | core t8 (h4: board keys land) |
| T1 malformed → defaults + exactly one line, never throw (×1) | MIG | core t8 |
| T1 wrong-typed → per-key fallback, NO coercion (×1) | MIG | core t8 |
| T1 unknown keys ignored (×1) | MIG | core t8 (foreign keys DROPPED — stricter) |
| T1 reserved maxWorkers passes through (×1) | RET | the reserved key was never implemented; lease config surface dies |
| T2 loop-file documented fields + decided values (×1) | MIG | commands h2-parity BYTE-UNTOUCHED + tests/card-reconcile r2/r3 (family shape, body) |
| T2 D30 plain-text worker body, never a slash command (×1) | MIG | commands h2-parity (TICK_PROMPT verbatim + contract tokens) |
| T3 reaps THEN prompts once (×1) | MIG ★ | h2 (prompt-EXACTLY-ONCE on the envelope survives; the reap-half retires via the negative-inventory leg — delta recorded) |
| T3 tick audits; degrade legs cannot block the prompt (×1) | MIG | h2 "a degraded board/HA leg must never eat the tick" |
| T4 module never touches sync fs (×1) | MIG | composite: every successor fs leg is fs/promises (core t4/t8, g1 atomic write) |
| T4 setup resolves options through loadConfig (×1) | MIG | core t8 (defaults arrive through the seam; h4 override) |
| TICK_PROMPT ↔ boards parity (×1) | MIG | h2-parity both-sides token arm |
| one-sided edit reddens parity (negative control) (×1) | MIG | h2-parity control arm |
| cf-96 zone formatter (×1) | MIG | core t10 |

## Summary

| | count |
|---|---|
| MIG — existing card-runner successor | **125** |
| MIG — via NEW arms written for this table (S1–S8) + the C17 G1 closure arm | **13** |
| RET — retired with the lease (★ = superseded-by-ruling, law changed shape — read them) | **42 − 3 = 39** |
| GAP | **2 rows / 1 law** (G1 closed at C17; G2 open — see the gaps section) |
| **total** | **179** |

### The gaps, exactly

- **G1 (engine E2, 1 row): mapped-child guard — CLOSED (cf-140 C17, owner
  ruling 2026-11-29).** The lease guarded a superseded root's CHILD sessions
  through root resolution; the registry firewall originally bound rows by
  session identity + lineage only, leaving the hole this table named. The
  ruling RE-ACTIVATED the child-bind leg (firewall.ts readChildTwin + the
  `own === ""` gated consult) and the closure arm shipped in
  card-runner-firewall.test.ts — six arms at the production seam,
  mutation-proven in both directions (see the E2 row's NEW(G1) disposition).
- **G2 (engine E6+E8, 2 rows): the #55318 pump-stall law has no successor.** The lease's event
  loop refused inline session/storage reads; the successor pump AWAITS its legs, and
  `handleFormCreated → recordQuestionAsk → getSessionSafe` can await a host round-trip inline.
  A never-settling host read is reachable by design. Needs a dev decision (fire-and-forget for
  transport-bound legs, mirroring `kickClassifyPass`'s synchronous contract) + then the arm.
  STATUS NOTE (C17 test lane, observation only — not this lane's ruling): the mount leg's
  pump already dispatches every leg fire-and-forget behind an in-flight cap (mount.ts
  startEventPump, #55318 comment block, migrated VERBATIM at the C17 split); whether that
  closes G2 is the owner/part-B call, so the row stays OPEN here rather than silently flipped.

### Part-B closure (2026-11-29, commit `944389426` + this test-side round)

Verified against this table: registered 663→484 = −179 exactly; the 6 new arms (S1–S8 set)
survived the deletion byte-identical; the part-B acceptance items 2–4 closed — both h1
double-hook survivors turned GREEN by the deletion itself, and h6 now ships the C15 AC7
TEMPORARY class as an enumerated per-file count table (58 files / 79 hits, no wildcards;
plant-new-reference and silent-drift both proven red in the part-B mirror; C16 owns the 52
agent rows, C17 the boards pair, overview/AGENTS, question-notify's ruled row, and scripts).
Item 5 of this round's routing: the g14 exec-terminal arm is SET-based now (the pump's
fire-and-forget dispatch makes order timing by design; 5/5 stable runs recorded), and the
two hook-roster pins (core t2, block b2-era) moved to per-name counts + closed sets (planted
duplicates of BOTH names reddened all three registration/count arms in the mirror).

### C16 test-fold round (2026-11-29, this session)

- **h6 shrink executed (table rule 3, first real use):** the 52 enumerated agent paths were
  each verified zero-hit line-by-line (52/52 clean), then their rows deleted in the suite's
  own edit. Table truth after: **6 rows / 20 measured hits** (the part-B note's 58/79 stands
  as history; "79→27" in earlier routing was stale arithmetic — the survivors' own row counts
  sum to 20). Ownership of every surviving row: **C17** — boards pair (7+7, registration
  rewrite), overview.md + AGENTS.md (1+1, doc rewrite), scripts/session-noop-audit.sh (2,
  AC2 comment-only drain), and **question-notify's 2 (O2-protected historical comments — this
  row needs the owner's explicit keep/drain ruling at C17, never a casual delete)**. h6
  green 34/34 in-file; three plants proven this round, files byte-restored: (a) a new
  reference in an UNLISTED file reddens as an offender (`agent-board-coord-gate.sh:289`),
  (b) a reference resurrected in a DRAINED file reddens — deleting rows did not un-fence the
  files (`subagents/dev.md:195`), (c) deleting the row of a STILL-HITTING file reddens it as
  an offender (`AGENTS.md:309`) — rows may only go when the hits go.
- **standalone-agents S3 re-pin (item 2, pre-existing red closed here):** the giteffect
  comparator's sanctioned delta is now a named SET — cf-76's git add/commit effects PLUS the
  single `.rulesync/subagents/**` allow grant row (the A24-pinned C16-window row), accepted
  ONE-directionally: exact dict, exactly once, pipeline side only, at the load-bearing
  position (between the `.rulesync/skills/**` allow and the `AGENTS.md` deny). Proven:
  grant removed / grant moved / grant planted on the standalone / unrelated ISOLATE effect
  flip — each reddens for its named reason; the suite is green with C16's tree.
- **S7 byte-freeze extension (same-suite pre-existing red, C16-scoped):** the ask/review/
  planner prefix freeze now admits ONLY in-place pure `pipeline-locks`→`card-runner` line
  re-points (each verified one-line, same-index, token-substitution-only vs the anchor);
  a non-token reword and a token-swap-plus-extra-word both proven red, line-count moves
  rejected. C16.md names this suite in scope with AC7 demanding it green.
- **A15 GREEN — verified genuine, not forced:** three-tool rows on trio+mirrors, ONE sha256
  across the six (independently recomputed: distinct digests = 1, exactly claim/release/
  status), plugin token surface == permission-row actions == boards-skill call names (both
  ok messages assert it), and the planted re-added `pipeline_heartbeat` row reddened the arm
  before restore. The 2026-11-24 ledger claim "stays engaged-red through C16, greens in
  C16's dev round" is now SATISFIED — the designed-red roster lives in the plan folder's
  DECISIONS.md (owner-side path, outside this lane's writes): C17's ledger pass should drop
  A15 from it citing this round; flagged, not edited here.
- **N6 still red, untouched, ONE named change:** reason is byte-identical except the
  first-offender rotation `agent-board-coord.md` → `agent-coord.md` (same anchor
  `51ab56ae073c`, same sentence) — C16's N9 zero-hit law moved agent-coord's frozen-prefix
  bytes, so the guard now names it first. Owner's future N6 reconciliation should expect
  agent-coord first; the five class-(b) pairs stay pending the reconciliation ruling — the
  test lane may not re-point the anchor.

### C17 test-lane re-pin round (2026-11-29, this session)

The retirement's test-side closure, on the tip `19b67fe9a` + the uncommitted C17
dev delta. Node suite grew 484 → **491**: +1 mount per-leg child-import arm in the
barrel file, +6 the new **card-runner-firewall.test.ts** (the G1 closure, above).

- **h6 final shape (table rule 3, second real use):** the five C17-owned rows were
  each verified zero-hit live, then deleted (boards pair 7+7 → 0, overview.md 1 → 0,
  AGENTS.md 1 → 0, session-noop-audit.sh 2 → 0); the sixth (question-notify, 2) moved
  to a documented **PERMANENT** class — owner ruling O2 keeps that file byte-untouched
  and its comment pair is the sole live-surface survivor. The temporary class is GONE
  (zero remaining, no empty header claiming future work). Drift mutants proven this
  round, files byte-restored: a third question-notify reference reddens the count pin;
  a fresh reference in a drained file reddens as an offender.
- **Barrel: mount announced both lists** — the SEVENTEEN named set and TDZ_LEGS — after
  a fresh child-import measurement at this tip (mount-first dies on
  `BOARD_COORD_AGENTS before initialization` at the barrel's Object.assign line; the
  per-leg arm (b) re-measures it on every run, so the announce is never a copy of a claim).
- **Roster re-pins (Q-B = RETIRE):** block b1 (accept-four + dispatcher ON the reject
  battery + whole-values four), core t2 (C17 final quadruple, dispatcher rejects),
  card-reconcile r4 (four conjuncts; the re-added-dispatch mutant reddens — measured),
  board-context.sh t6 (final quadruple content pin + retired-name-uncounted leg),
  agent-perms A24 (roster swap: dispatcher out, card-reconcile in — its landing the
  arm's own comment had planned; the second-row/moved-row/sweep/mirror controls EXECUTED
  this round, standalone-proven reddening), A16 (28 → 27, the retiring source's own block),
  agent-narratives PIPE16 → **PIPE15** + N1/N9/N10 counts 25 → 24 (N12 already owns the
  reconciler narrative), N3's dispatcher role leg re-pointed to card-reconcile.md, and the
  **N6 unguarded-open fix** (a stale roster entry now names its reason — measured: the
  pre-fix run surfaced a bare FileNotFoundError traceback; the shipped arm names it).
- **rulesync-surface:** c23 retired exactly the three lease-era needles (LOCK-LOST signal,
  pipelines:[<cardId>] re-claim, keep-and-stale alternative) — the six surviving needles
  re-verified biting (injected-token mutants redden source AND mirror sides); c26 re-pinned
  to the ABSENCE pair + four-member glob (a touched-back dispatch file reddens — measured).
  c19/c24 untouched: their red reasons are the cf-85 custom-field pin and c24's own drift
  class, not the roster (verified).
- **repo-label-filter:** t2/t5 re-pinned to the retired derivation (Pipeline: = human
  organization, the derivation-retirement sentence, Repo: pickup-filter-only; the cap split
  Card-pickup-keeps / Parallel-states-none). t1 was GREEN at the tip (the dev's declaration
  of a t1 red did NOT match the tree — what the re-pin fixed was leg 9's SILENT DISCONNECT:
  its Parallel-section anchor died with the rewrite and the `if par:` guard turned the
  position leg inert while the arm read green). The step-4 position sentence is now the
  anchor; all three re-pinned legs were mutant-proven in-window.
- **ARM-DEFECT repairs (the M-1 precedent — repairs to the checks, not doctrine):**
  cf140-drift **d3** (the existence pre-check on the ruled-deleted dispatch file made the
  arm unwinnable — removed; the deletion claim is what the arm tests, now green against the
  landed deletion); cf140-retire **j5** (`loops/$WORKER` with WORKER already a full path —
  unsatisfiable concatenation; corrected to the variables, green + latent `$AGENTS.md`
  set-u unbound in the ok line fixed alongside); cf140-retire **j2** (the drift control
  injected after the next `## ` — outside the extractor's window, which stops at
  `### No-op marker`; injection now lands at the extractor's own end-of-window boundary —
  all six tokens caught, and a real in-window leak reddens the main leg: measured both).
- **j8 closure (AC2):** leg 1 gains the owner-ruled O2 admit (question-notify only, its
  pair COUNT-pinned — a third reference trips; control proven); leg 2's decision —
  MEASURED enumeration first: thirteen true holders, all checker-tree historical records
  (slugs, this ledger, absence-pin subjects, dated prose, the S3/S7 substitution pairs).
  The allow-list GREW TO TRUTH (file-identity fence unchanged — new carriers still redden;
  the claim did not move). This suite itself now carries the contiguous literal nowhere,
  so it needs no admission.
- **Declaration-vs-tree notes:** r5/r6 stayed green through the dev delta (the brief's
  expectation was stale; the dev's contradiction is confirmed by running the suite);
  drained_green claims (N4+N8, agents-md c13 14/14, gate t20, provider-loops 11/11,
  multi-repo 8/8, dispatcher 31/31, d2, j3/j4/j6/j7) all verified green at this tip;
  the barrel/block/core/compaction node reds behaved exactly as declared.

### C17 text-round close-out (2026-11-30, same lane, tip `371f89915` + text rounds 1–2)

Two shell arms went red on the text rounds' landed doctrine; both re-pinned here
and mutation-proven. Everything else rode the earlier re-pins unchanged.

- **repo-label-filter t5 (cap zero-token flip):** round one retired the two
  `## Card pickup` cap clauses (DECISIONS 2026-11-29 fix (a) — the ruling the
  present-token pins had lacked). The legs flipped from present-token to
  ZERO-TOKEN fences: `at-most-3 attempts` and `3-attempt claim cap still governs`
  are now forbidden in the fallback-walk section (the retirement is the law);
  the registration section's `no attempt cap` statement leg stays. Mutants
  measured at the shipped checker: re-injecting either retired token into the
  section reddens with its named clause; the clean tree reads ok. The arm's
  before/after: pre-fix it reddened on the retirement itself (asserting tokens
  the ruling had deleted); post-fix it reddens on the retirement's REVERSAL —
  the direction the law actually needs.
- **board-context.sh t4 (matrix era-gate, both faces + the reconciler row):** the
  base-row walk byte-freezes against merge-base `51ab56ae0`, whose matrix carried
  the dispatch row the text round deleted. The dispatch label is now era-gated on
  the agent source's existence — the arm's own dispatch-obligation discipline read
  in the deletion direction (missing-leg exempt + walk-leg skip, one
  `DISPATCH_GONE` gate); `admitted` gained `agent-card-reconcile`/`card-reconcile`
  AND the matching OBLIGATION leg (while the reconciler source exists, a matrix
  without its matcher row reddens — the same-commit agents-sync duty the dispatch
  admission always had as its twin). Bite proofs at the extracted checker:
  reconciler row deleted → rc=1 naming the obligation; unknown row (a label-swap
  mutant `agent-sneaky`) → rc=1 "unexpected matcher rows added"; clean matrix
  rc=0. t5/t6 re-verified green standalone alongside.
- **RULED ZERO-ARM RE-PINS (recorded because they could have fired and must not
  be mistaken for drift):** the reconciler's description → registration-vocabulary
  edit touches no frozen leg: N6's frontmatter freeze covers only the 24 in-roster
  surfaces and the reconciler rides N12, not the roster (kept out by the 2026-11-29
  PIPE15 re-pin) — nothing was loosened, the roster simply never carried it.
  Same class: the agents-md surface arms read semantic windows (anchor + token
  co-occurrence), not name pins, so the fleet-sentence and board-paragraph repairs
  landed with no c-arm re-pin. Both verified by running the suites, not assumed.
- **Plugin text-rounds** (core/firewall/block-hook/registry-store comment rulings)
  moved no behaviour the node suites pin: the node baseline holds at 491/491/0
  with ZERO name-diff across the two final runs (the +7 over the 484 baseline
  stays 1 mount TDZ arm + 6 G1 closure arms — no arm added or retired by the
  text rounds).

### C18 test close-out (2026-11-30, same lane, tip `dcd837beb`, tree clean)

Five test-side items from the C18 dev round; no arm deleted or skipped —
items 1–2 and 5 are CONTROL REPAIRS, item 3 a SCOPING repair, item 4 an
era-drift verdict with re-home.

- **cf140-intake k2 + k7 control repairs (self-match class):** both drift
  controls built their strip mutation by REPLACING the needle with text that
  CONTAINED the needle (`s/≤3/≤3-STRIPPED/`, `s/kickoff\.claim/kickoff.claim-STRIPPED/`)
  — the control's own grep matched by construction, so the arms were UNWINNABLE
  (green was unreachable, not just unfired). Replacements now needle-free
  (`AT-MOST-THREE`, `KICKOFF-KEY`). Both directions proven at the shipped
  logic: genuine strip → the MAIN legs redden with their named reasons (k2
  "does not cap the candidates at ≤3", k7 "does not record the kickoff.claim
  key"), shipped sources → suite green.
- **cf140-intake k1 (same class, found by the per-arm loop, fixed as the same
  repair):** its control 1 doubled the defect — self-matching replacement AND
  the window piped to /dev/null, so the control read nothing and passed
  VACUOUSLY (green bought by a dead pipe). SHORTLIST + live pipe: the control
  is now a real non-vacuity check in both directions (strip → main leg reddens
  "lacks path token 'PROPOSE'"; shipped → green). k3–k6 were green pre-round
  and re-verified — the full C18 gate now reads **k1–k7, 7 ok**.
- **kickoff-branch m4 PROSE RUNG (scoping choice):** the diff-shape leg fed the
  WHOLE-FILE numstat into the grant-geometry ladder — C18's committed body
  rewrite (+5/-3 on the board-coord pair) is unsatisfiable there by construction
  (`del=0` demands additions-only on lines that are not grant lines at all). Two
  candidate shapes; the prose rung gated on a PERMISSION-PROJECTION digest won:
  the ordered action/resource/effect lines of the frontmatter must be identical
  base↔work, and the rung still runs the atpos3 pinned-posture proof. The
  diff-range-scoping alternative loses the cf-88 comment-carrying rungs. Proven:
  CHUNK_BASE=d7ff009c6 (C18's body delta) → PASS through the rung; the same
  suite with the rung removed → the old unsatisfiable `83-allow base is +5/-3`
  red (reproduced, then removed); the four grant-mutant forms (fifth row,
  fabricated `git -C` row, off-anchor reorder, two-allow trim) ALL fail the
  projection and fall through to the merge/ladder legs where the shipped
  controls reject them (suite-internal control legs green in every run).
- **cf96-tz t5 — VERDICT: era-drift, repaired (not a regression).** The arm
  byte-pinned five comparison-side lines in the LEASE plugin — a file deleted
  at C15 part B — so it reddened on nothing. The doctrine it encodes (OQ4:
  writer-side only, comparison side untouched) lives fully in
  card-runner/registry-store.ts: the 2 h window constant, the Date.parse
  string→instant leg, the stamp-parsability gate and the elapsed-vs-window
  reclaim. Pins re-homed byte-equal to THAT file; discriminated 4/4 (each
  comparator mutation — window renumber, gate trim, parse swap, reclaim
  rewrite — misses exactly one pin; clean misses zero). The suite's t3 stays
  the DESIGNED red it has been since the C09 era (a different lease-era pin
  set, explicitly out of this round).
- **board-context.sh t4 — n3 fold, the era-gate's THIRD face:** the C17 close-out
  opened two faces (row demanded while the source exists; row absence exempt
  once gone). A RE-ADDED dispatch row after the source's deletion slipped
  through: it rides the base set (invisible to `added`/`missing`) and the walk
  exempts dispatch labels outright. New leg: source gone + ANY dispatch label
  present → red. Proven on both variants — byte-exact base-row restoration and
  a reworded row each trip the named third-face reason; clean matrix rc=0;
  the full suite 8 ok.
- **RESIDUO ROSTER corrected (this tip):** designed-red residue after C18's
  close-out = cf140-handoff m1 (C19), rulesync-surface c19/c24 (cf-85 custom-
  field pin / role-coord git-section drift), handoff H9 (q27 parity), cf96-tz
  t3 (lease-era pin set, designed) and port-lbf t4 (LBF HEAD moved) — the
  former k1–k3 and **cf96-tz t5 entries are GONE from the roster**: k1–k3
  green via this round's control repairs, t5 green via the era-drift re-home
  (recorded here, annotated, never erased). The `dispatcher 31`-ok suite
  (tests/dispatcher/surface.sh, kept under its historical filename while it
  pins the Reconcile doctrine) is UNAFFECTED by the C18 text and re-verified
  31/31 at this tip.

### C18 close-out round two (2026-11-30, same lane, tip `68dc3e6a4` — dev MAJOR-1 text round landed under this round)

- **H7 re-pin (MAJOR-2, the in-window movement):** `d7ff009c6` rewrote
  pipeline-role-coord step-8b's noun (dispatcher → reconciler — correct under
  the boards Stage map + Q-B); H7's first needle still demanded the old noun,
  so the arm reddened INSIDE the C18 window and BOTH ledgers omitted it while
  claiming "every designed red byte-identical". The needle follows the ruling:
  `dispatcher` → `reconciler` with the message naming the retired-noun
  rejection; the '8b'+'Stage map' second leg unchanged. Both directions proven
  at the final tree: old-noun re-injection → RED naming the stale doctrine;
  shipped sentence → green. The dev round (68dc3e6a4) touched pipeline-role-coord
  in ZERO lines (verified `git show --stat`), so this pin rides the final text.
  LEDGER LESSON: batch runs stop at the first red — H7 hid there and m3 hid
  behind m1 the same way; the per-arm loop is the detector, not an optimization.
- **Narrative-debt fold (the dev round's declared stale messages):** c13
  (agents-md.sh ~L817) and D5 (dispatcher/surface.sh ~L304) arms stayed GREEN
  (token needles: 'fallback'+'walk', section-scoped fallback/pipeline-boards-
  hourly/manual) but their FAILURE MESSAGES recited the retired law ("a manual
  named-card launch" as a walk entry). Reworded both to the ruled boundary —
  boards-command entries walk; named-card = Intake path SECOND (no walk);
  no-card manual = FOURTH (PROPOSE) — needle logic untouched (diff shows the
  `sectwin`/`negwin` calls byte-identical). Surfacing proven: a temp-copy
  mutation excising the pairing reddens each arm and prints the NEW message
  (read verbatim, both suites); shipped trees → agents-md 14 ok, dispatcher
  31 ok. Observation recorded, not fixed here: negwin's char-span pairing is
  loose in long files (unrelated fallback/walk lines co-locate — the c13
  mutation needed the token fully excised to redden), an arm-design trait
  shared suite-wide, flagged for whichever lane owns the idiom.
- **ROSTER RECONCILED (measured per-arm at this tip — the two ledgers were
  wrong in OPPOSITE directions: README listed six (short three), STATE listed
  nine entries treating k1–k3 as one and omitting m3/both port-t5 arms/H7):**

  | arm | suite | cause | since |
  |---|---|---|---|
  | H9 | tests/handoff | q27 served-context parity — opencode.jsonc comment vs state, verify-only law makes the stale comment the point | D42 262144 merge churn |
  | m1 | tests/cf140-handoff | HANDOFF-runbook.md absent — C19's creation | suite landing 31ecfdbbc |
  | m3 | tests/cf140-handoff | same runbook (sweep-list leg) — hidden behind m1 in EVERY batch run to date | suite landing 31ecfdbbc |
  | c19 | rulesync-surface | boards skill still counts TWO custom fields (cf-85 slug-field flip unapplied) | pre-C17, documented |
  | c24 | rulesync-surface | role-coord Git section lacks the sole-committer vs bounded code-pr-push phrasing | pre-C17, documented |
  | t3 | cf96-tz | instants-legs grep the DELETED lease plugin (Date.now()/mtimeMs pass-throughs in $LOCKS) — era-drift, the repaired-t5 sibling; re-home owner-queued | C15 part B deletion |
  | t3 | cf96-deploy | runbook surface counts vs tool registry disagree (OQ-13 content-pinned counts) | cf-96 era, STATE-listed |
  | t4 | port-lbf | LBF main HEAD moved off the pinned sha — target-repo commits are owner-only; re-pin rides LBF_HEAD_PIN by owner ruling | cf-93 port suite |
  | t5 | port-lbf | plugin card-runner NOT YET PORTED to LBF — owner-gated port action | cf-93 port suite |
  | t4 | port-homeassistant | HA target HEAD moved off pin — same owner-only class | cf-93 port suite |
  | t5 | port-brother-ptouch | plugin card-runner absent there — owner-gated (suite's require_port posture; C18.md names it excluded by Commands item (8)) | cf-93 port suite |
  | t5.4 | seaweedfs-debug | overview.md branch-diff guard: the cf-96 ticket's C01_TOKENS allow-list was overflowed by cf-140's OWN sanctioned C14/C15-era doctrine rewrites (card-runner replacement, intake vocabulary) — predates 68dc3e6a4 (dev round added two more lines; the offenders predate it: measured). NOT reconciled here: widening the allow-list to whole doctrine passages guts the sibling ticket's foreign-edit guard — ownership call for the seaweedfs lane/coord | cf-140 C14–C15 window |

  GONE from the roster (greened, annotated never erased): H7 (this round),
  k1–k3 (round-one control repairs), cf96-tz t5 (era-drift re-home).
  `dispatcher` suite unaffected: 31 ok re-verified at this tip.

### C18-era correction round (2026-11-30, same lane — MINOR-A + r-nit-1, per review round two)

- **MINOR-A — the t5.4 disposition's basis was FALSE; corrected in place, the
  row above stands as written history.** This section's table attributed the
  C01_TOKENS allow-list to "the cf-96 ticket's" guard and the hand-back claimed
  cf-140 never touched the sibling suite. Refuted by the ticket's own history
  and verified: **`8a983d80c` — cf-140 C04 — CREATED the C01_TOKENS mechanism
  in `tests/seaweedfs-debug/surface.sh` (+23/−9, under the D9 bookkeeping rule
  its own in-suite comment cites).** The suite belongs to the seaweedfs ticket
  (added cae8997b4); the ALLOW-LIST is cf-140's own fence. The table's routing
  ("owner call, sibling-owned") is therefore RETRACTED: by D9 the widening was
  this lane's duty all along, and it is now DONE — C18_TOKENS added per-family
  (84 strict-enumerated tokens naming the C14/C15-era card-runner replacement,
  registration-verb, RUN SUPERSEDED, dead-run/Timeout, intake and fleet-grant
  rewrite families; no wildcards, no directory exemptions, bullet tokens and
  the C01 set untouched). Guard proofs BOTH ways at this round: post-widen the
  real arm reads GREEN (every diff line matches its family token), and two
  foreign sentinel lines run through the arm's verbatim filter chain (the whole
  check is that one `grep -vE`) still EMERGE as offenders — the guard's purpose,
  catching foreign edits, is intact. What survives from the original row: the
  RED itself and its "since" (cf-140 C14–C15 era, predates 68dc3e6a4 — true).
- **ROSTER COUNT: TWELVE → ELEVEN.** seaweedfs-debug t5.4 moves from the
  designed-red table to this repaired-annotation entry. The eleven: H9 (q27
  parity), m1/m3 (C19 runbook), c19/c24 (cf-85 flip / role-coord git wording),
  cf96-tz t3 (era-drift, t5's sibling — re-home still owner-queued),
  cf96-deploy t3 (39-vs-41 counts), port-lbf t4/t5, port-homeassistant t4,
  port-brother-ptouch t5 (the four owner-gated port/HEAD legs).
- **r-nit-1 — H7 got its third face.** The close-out's "retired noun must RED"
  promise was presence-based: the reviewer's COEXIST mutant (dispatcher +
  reconciler both in 8b) stayed green (full swap reddens — the measured case).
  Fixed with a source-gated negative leg (m4 era-gate pattern): while
  `.rulesync/subagents/agent-board-dispatch.md` stays deleted, the dispatcher
  noun co-present in the 8b window → RED; the gate lifts only if an owner
  ruling re-ships the source. All three faces proven at this tip: shipped
  green, full-swap red (presence leg), COEXIST RED (the new leg alone).
- **Ledger lesson, second instance:** a claim inside a ledger is an arm — the
  zero-diff basis for t5.4's routing was one `git log -S` away from refuted and
  nobody ran it until review round two. The record's corrections are now
  recorded with the same citation discipline as its rows.

### C19 test close-out (2026-11-30, same lane, tip `bd5e52560` — runbook landed)

- **m3 — TWO broken controls in one arm, both repaired; both-direction proofs
  run.** (1) THE SELF-MATCH GENEALOGY'S SIXTH VARIANT (the C19 lane's count,
  recorded here as the lineage lands): the strip control replaced the plan
  suite path with `$first_suite-STRIPPED` — replacement CARRYING the needle —
  so the "stripped" window always matched, the control fired on every
  main-green runbook, and the arm was pass-forbidden by construction. Fixed
  with the honest mutation for a named-suite list: LINE DELETION (every line
  carrying the suite path leaves the temp copy — the token is genuinely gone).
  Proven: true strip → the parity loop misses FIVE names (the deleted line
  carried a brace-group expansion) → the MAIN leg reddens, so the pin demands
  the suites for real; shipped runbook → the control stays quiet, m3 green.
  (2) BEHIND IT, A SECOND UNWINNABLE CONTROL exposed the moment (1) stopped
  aborting the arm: the appended-suite drift control wrote its extra line to
  END OF FILE — outside the `## Commands` window the extractor reads (its
  regex stops at the next `^## `) — so the extractor could never "see" it and
  the control failed by mis-PLACEMENT, not self-match: a NEW variant shape in
  the same unwinnable family. Fixed by inserting the drift line INSIDE the
  Commands section at its terminating boundary — exactly where a real battery
  addition lands. Proven: shipped → green, suite 3/3 (m1/m2/m3).
- **H10 — the hidden red behind H9, the per-arm loop's THIRD proof** (after
  h8/h9 behind h7 in the C18 review round and m3 behind m1 in close-out one):
  the handoff lane found H10 red because its PIPE16 enumeration still named
  `agent-board-dispatch` — source deleted at C17 `80ec09fa4` — firing the
  harness-fault guard on EVERY run, invisible in any batch (H9 stops it first).
  Re-pinned exactly per the C17 agent-narratives precedent: PIPE16 → PIPE15
  (retired member dropped; the reconciler does NOT join — same roster
  discipline; its narrative surface stays N12/H-suite-adjacent as before).
  Faces proven: shipped → H10 green; re-adding the retired member to a temp
  suite copy → RED naming the missing source (the guard that WAS the bug,
  now the teeth); a `compact pointer` reword in a temp body → the per-file
  case falls to its FAIL branch (wording pin live, reddens on the file name).
  H1–H9 byte-identical in this file's diff — only the H10 block + usage line
  moved.
- **ROSTER: NINE (measured cold per-arm, not recounted from the brief).** The
  eleven-arm C18 table now discharges three entries: m1 + m3 (runbook landed —
  m1's designed exit was the plan's, m3 required this round's control repairs),
  and no arm gained. Fresh sweep at this tip: H9 (q27 parity), c19, c24,
  cf96-tz t3, cf96-deploy t3, port-lbf t4, port-lbf t5, port-homeassistant t4,
  port-brother-ptouch t5 = **9**. (The close-out brief's "ten" with a
  nine-arm enumeration — the table rules; the measured count stands at nine,
  recorded as verified, not adopted.) H10 was never ON the roster — it was an
  unlisted live red, exactly what the W2-class hides; annotated here as such.
- **C19's green gate for review:** node 491/491/0 ×2 zero-name-diff (this
  round), cf140-handoff 3/3, handoff H1–H10 with H9 sole red, the 9-arm roster
  reproduced cold, `dispatcher` suite unaffected (d1–d12 clean in the sweep).

### Part-B acceptance checklist (this table's teeth)

1. Deletion commit must keep: 179→0 lease arms while card-runner suites rise to ≥ 134-migrated
   count with ALL green; the 6 new arms (S1–S6) survive byte-identical.
2. Re-run the two GAP rows as questions closed (ruling recorded either way).
3. ★-rows: confirm each supersession is the RULING cited, not drift.
4. h1 "setup registers the compaction hook exactly once" + "exactly ONE plugin file repo-wide"
   + h6 allow-list must turn GREEN by the deletion itself — they are part B's own acceptance.
