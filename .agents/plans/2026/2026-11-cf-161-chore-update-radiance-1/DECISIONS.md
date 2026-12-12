# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|coord|human), decision, alternatives rejected, why.

## Conventions
- Citations point at `EXPLORE.md`/`RESEARCH.md` sections and at `file:line` verified in
  THIS worktree (branch `cf-161-chore-update-radiance-1` @ base `ba51d9788`). RESEARCH
  `[S#]`/`[M]`/`[A]`/`[I]` classes resolve in `RESEARCH.md`'s source register.
- Run 0 (`.agents/plans/2026/2026-11-cf-161-chore-update-radiance/`) is the FROZEN
  predecessor: read for its rulings (Q1–Q7, the KV passed-in-data delta, the C03
  two-TP2-versions precedent, the C04 prose class) and never edited. Its `Qn`, `D-nn`
  and `Rn` ids are cited as-is; this folder's rulings are numbered `D1…` below and are
  dated 2026-11-30 (rework run).
- Chart `version:` stays untouched in every chunk (CI `build-charts.yaml` bumps it —
  AGENTS.md Hard rule). No secrets, no proxy entry (the radiance internal-only ruling),
  every lane stays `replicas: 0` except fn, which stays 1.
- Tests are authored by `agent-test` BEFORE dev and are read-only to dev; bash-only dirs
  run `bash tests/<dir>/surface.sh` (pytest there is rc=5 = vacuous, run-0 DECISIONS
  convention).

## Decisions
- 2026-11-30 plan: **inherit run 0 deliberately instead of re-litigating it.** The fifth
  release (`radiance-q27-i4r`, q27 TP2 + authored `i4r`) and its two-TP2-versions
  precedent stand; this run adds a SIXTH release as a sibling of FN, not of q27. Rejected:
  re-opening Q1–Q7 (the engine version, the dtype vocabulary, the packs, the W7900
  deviation, the route flips) — the owner's 2026-11-30 in-session ask names only the
  flash-lane long-context sibling, and run 0's folder is closed history.
- 2026-11-30 plan: **naming** — appset key `radiance-long-context`, Application
  `gpu-radiance-long-context`, served id `qwen3.8-flash-next-radiance-long-context`,
  catalog trio `<served-id>{,-urgent,-low}` with `modelID` == the served id (the R6
  served-id-is-the-entry-key law and the D7 shared-modelID law both hold). Both names are
  the owner's literal words from the 2026-11-30 ask.
- 2026-11-30 plan **D1 = owner gate G1 (context 524288 via YaRN, same pack).** The lane
  rides `models.<id>.rope-scaling: "yarn:2"` + `RADIANCE_MAX_MODEL_LEN: "524288"` against
  the BYTE-IDENTICAL pack `qwen3.8-next-flash-iqr-v4.rad` (no new pack ledger, no new
  fetch, no byte pin — RESEARCH §7.7: YaRN is a load-time metadata rewrite; §3: the
  family is upstream-validated at exactly factor 2 with retrieval ~500K; §2: factor 2 over
  262144 reaches 524288, and the docs' own Flash-Next worked example is THIS pack).
  Rejected: (a) a pre-baked long-context `.rad` — none is published and the calibration
  corpus/Hessians are not (RESEARCH §3), so re-bake is not available to this repo;
  (b) `max-model-len` alone past 262144 — RESEARCH contradicts the tree's framing:
  "a larger `max-model-len` … does not change the model's rotary embedding" [S1], so a
  bare bump serves garbage positions; (c) upstream's more conservative 409600 example —
  the owner's "512k or whatever ROPE 2.0 gives us" IS 524288 (§2, confidence 9/10).
- 2026-11-30 plan **D2: the rope knob enters the serve FORM as a NEW OPTIONAL env
  channel `RADIANCE_ROPE_SCALING`, and only that.** Mechanism: one opts arm beside the
  ten existing ones (`charts/radiance/values.yaml:275-293`) rendering
  `rope-scaling: "$RADIANCE_ROPE_SCALING"` inside the `models.<id>:` entry. Absent-means-
  absent is the load-bearing property: five lanes author no value, so five renders stay
  BYTE-IDENTICAL (the AC that proves the FORM stayed MECHANISM). It sits in the OPTIONAL
  class (`radiance_testlib.py:1216-1227`), NOT the `:?`-required class (`:242-246`,
  `values.yaml:242-246`), because making it required would force all five existing lanes
  to author a value — a behavior change dressed as hygiene. Required-input discipline
  stays exactly where run 0's owner delta put it (model/id/tp/ctx/kv).
  Rejected: (a) a Helm root value (`ropeScaling:`) mirroring the fetch FORM's
  `modelPath:` — run 0 rejected the same shape for kv at the owner's instruction
  (run-0 DECISIONS "pass the kv value in like the model"), and the serve-side input law IS
  the env channel; (b) a per-lane rope arm in the FORM (a lane's profile duplicated into
  the mechanism — the D35/D43 split); (c) rendering the value UNQUOTED as the upstream doc
  writes it: `rope-scaling: yarn:2` is a YAML "mapping values are not allowed here" shape,
  so quoting is mandatory, not cosmetic — and it matches the FORM's existing quoting of
  `model` and `kv-cache-dtype` (`values.yaml:324,328`). C01's test parses the COMPOSED
  file with `yaml.safe_load`, which is where a bare `yarn:2` bites.
- 2026-11-30 plan **D3: the context figure stops being fleet-uniform (the re-pin RESEARCH
  §7.5 demands).** Today `receipt_gate.py:78 EXPECTED_SERVED = 262144` is read fleet-wide
  and the block hard-wires `want=262144` at items 1/6/9 (`:138,168-171,214-220,243-245`);
  `tests/pipeline-models/surface.sh:930 CTX_CATALOG = 262144` asserts one context for every
  radiance catalog row. C01 turns both into PER-LANE/PER-ROW maps whose five existing
  entries are 262144 (byte-value unchanged), and the lane spec gains a `ctx` field, so a
  different-context lane is representable BEFORE one exists. C03 then adds the sixth entry
  at 524288. The "context by derivation, no second decision" law stays intact for the five
  (they derive); the sixth lane's ctx is authored DATA, one line in its env plus one
  constant in the testlib. Existing catalog rows' `limit.context` are NOT touched (D27).
- 2026-11-30 plan **D4 = owner gate G2 (keep seqs 8 and bar 8, accept the shortfall),
  with the mechanic established from the code, not assumed.** What the printed M gates
  TODAY, in three separate places:
  1. **Runtime: nothing.** The pod's probes are `/health` only
     (`charts/radiance/values.yaml:466-497`); the engine WARNS and serves (EXPLORE live
     receipts: fn prints `4.7 full-length sessions` against `--max-num-seqs 8` and is
     SERVING at 76–171 tok/s). A lane whose print is below its bar therefore CANNOT
     crash-loop — there is no admission, lifecycle or exec hook that reads it.
  2. **CI pytest: reads no boot log at all.** `tests/radiance-receipt/` does not exist in
     the tree (verified: `ls`), and every `test_receipt_gate.py` leg feeds SYNTHETIC prints
     into `tmp_path`. The only current-tree fact-pins are `:348-357` (every lane's bar ==
     the FORM fallback 8) and `:360-370` (`len(G.LANES) == 5`, `== COMPOSITION_LANES`).
     Because G2 keeps seqs at 8 and the lane authors NO seqs env, **the bars pin stays
     TRUE with six lanes**; only the cardinality count moves.
  3. **The offline closing gate (`receipt_gate.py --gate`, owner-run) DOES refuse:**
     `_pool_diags:488-492` refuses when the parsed M < that lane's bar. That is the one
     place "bar 8, prints 4.2" lands, and C04 re-forces it as a recorded condition:
     a new per-lane, owner-ruled `ACCEPTED_SHORTFALL = {lane: (floor, ruling)}` map, EMPTY
     for the five lanes (their behavior is byte-identical), carrying the G2 ruling for the
     long-context lane. An M inside `[floor, bar)` becomes a NAMED owner-read warning that
     quotes the raw print line; an M below the floor, a missing line, an unparseable M, or
     any other item fault stays a refusal. The bar itself is NEVER lowered (the
     `test_receipt_gate.py:162-191` law survives: the ruled response to a short print is
     data, not a gate edit; and no derived capacity figure may appear in a verdict).
     Recorded floor: **4** — the [M]-anchored prediction is ≈4.2 (RESEARCH §4.3) and a
     print below 4 is a different story than the ruled one. The floor is one line of DATA
     the owner can move; it is a plan-set value, not an owner re-ask.
- 2026-11-30 plan **D5: the M figure is mis-parsed today and C04 repairs it.** Measured in
  this session: `_M_RE = r"(\d+)\s*full[- ]length\s+sessions"` (`receipt_gate.py:280`) run
  against the LIVE fn print `…, 4.7 full-length sessions` yields **7**, not 4.7; against a
  `4.2` print it yields **2**. The engine prints fractions on 2.4.1, so the machine bar
  reads the decimal digits as an integer. The repair (`\d+(?:\.\d+)?` + float compare) is
  verdict-NEUTRAL for fn (7 < 8 and 4.7 < 8 both refuse) and load-bearing for the new lane
  (its receipt must record 4.2, not 2). Rejected: leaving the regex and documenting the
  truncation — G2 asks for a "recorded honest condition" and a mis-read figure is not one.
- 2026-11-30 plan **D6 = owner gate G3 (memlock), designed against what Kubernetes can
  actually express, and the answer is NOT a chart edit.** **STATUS 2026-11-30 (later same day):
  ROUND-2 RESEARCH HAS LANDED (RESEARCH §R2.1–R2.9); the OWNER RULING IS STILL OUTSTANDING, so
  C06 stays HELD.** The round settled the kernel question (at the node's 7.3 line a
  `CAP_IPC_LOCK` holder IS exempt from `RLIMIT_MEMLOCK`), and then narrowed the mystery to one
  owner-side read: the capability is **inert in this pod shape** — k3s ships the CRI without
  ambient caps and the container is uid 65532, so the permitted set need not survive `execve`;
  `CapEff` bit 14 (their U-9) is the one command that turns the inference into fact. It also
  closed round 1's open question (the engine never calls `setrlimit`), separated the two pins
  (the card-reachable driver pin measures GOOD; what failed is the SWAP-lock), and named three
  owner routes: the node drop-in (rolls every pod on `gpu`), making the caps actually survive by
  running the serve container as uid 0 (which REVERSES the dedicated-UID ruling at
  `values.yaml:375-384` — explicitly the owner's call, not an implementer's), or accept-and-record
  (the engine's own contract says the range is used anyway). **And it corrected this planner's
  own wording**: `pods_get` proves the SPEC requests `IPC_LOCK`, not that the process holds it
  effectively, and a CI witness may assert the SPEC only — never effectiveness.
  **C05 is HELD** (kept, not deleted) and the design below is the DRAFT shape that ruling must
  confirm, re-cut or close. These planner-verified facts stand whichever way it goes: the
  capability ships in the FORM (`charts/radiance/values.yaml:517-521`), it is in the running fn
  pod's rendered spec, and the `RLIMIT_MEMLOCK is 8.00 MiB` print persists beside it. Verified in
  this session:
  - The chart ALREADY ships the capability: `capabilities.drop [ALL] + add [IPC_LOCK]` on
    the serve container (`charts/radiance/values.yaml:507-521`), asserted by
    `charts/radiance/tests/test_render.py:117-124`.
  - The LIVE pod HAS it: `readonly-gpu-kubernetes pods_get gpu-radiance-6fc9dcff49-dgwmg`
    answers `capabilities: {add: ["IPC_LOCK"], drop: ["ALL"]}` (node `gpu`, kernel
    `7.3.0-1-default`, `containerd://2.3.4-k3s1.36`). So the print fires WITH the
    capability present — "add IPC_LOCK" is not the fix, it is a live fact.
  - `mlock(2)`: "This limit is not enforced if the process is privileged
    (CAP_IPC_LOCK)" — so an ENOMEM on a cap-holding process means the rlimit is not the
    whole story on this node (the kernel's `vm.memlock_cap_mode` and the engine's own tier
    gate are the two candidate readings; `.agents/notes/radiance-host-tuning.md:496-499`
    already logged the second as an open engine-behavior question). Which one it is, is a
    NODE read the owner takes (`/proc/sys/vm/memlock_cap_mode`,
    `/proc/<pid>/limits`), not something this plan asserts from here.
  - And there is no pod field to set: "no PodSpec field sets RLIMIT_MEMLOCK, it is not a
    sysctl, and containerd's CRI config has no default_ulimits key (§D6.3) — the node lane
    is the only route", with the repo's own precedent at
    `.agents/notes/strata-host-prep-gpu-ai.md:115-118` (a `k3s.service` drop-in
    `LimitMEMLOCK=infinity`, owner-executed, daemon-reload + k3s restart, which ROLLS EVERY
    POD ON THE NODE).
  **So G3 folds in as three artifacts and zero securityContext changes:** (i) a caps
  witness leg parameterized over EVERY release this chart renders (today the AC2 leg reads
  the fn render only), whose failure message states the blast radius; (ii) a per-lane
  MEMLOCK/PIN receipt witness — owner-read, never a refusal (C04); (iii) the decision
  recorded in `.agents/notes/radiance-host-tuning.md` §2 + the runbook twin, with the node
  drop-in as an owner leg.
  **BLAST RADIUS, plainly:** the caps live in the chart's container FORM
  (`values.yaml:507-521`), not in a lane block, so ANY change there lands on every release
  `charts/radiance` renders — all SIX (fn, q27, flash-tp1, q27-tp2, q27-i4r,
  long-context) and every pod template of them. The init container keeps drop-ALL with no
  add (`:579-586`). This run changes none of it, so the six renders stay byte-identical
  while the witness makes that fact visible.
  Rejected: (a) `defaultPodOptions.securityContext.sysctls` — rlimits are not sysctls;
  (b) a privileged sidecar with `shareProcessNamespace` + CAP_SYS_RESOURCE running
  `prlimit --pid` on the engine — a privilege escalation against the pod's
  non-privileged-from-day-one law (D35/Q7), a boot race against the engine's own mlock
  attempt, and it lands on all six releases; (c) adding IPC_LOCK (already there, live);
  (d) shrinking the pinned demand (`host-pool-mib`) as a workaround — a capacity ruling the
  owner has not asked for.
- 2026-11-30 plan **D7 = owner gate G4 (the prose-guard leg), inherited on the owner's
  word.** Run 0's FRICTION row 22 is explicit that this was "NOT a fold-in" without an
  owner ruling ("a prose-vs-`LANE_POOL_CLAIM` guard leg … follow-up card"); the owner ruled
  it in for THIS run, so it lands as C02. Law the leg enforces: for EVERY lane in
  `ALL_LANE_NAMES`, the lane-HEADER prose in `services/gpu/prod/values.yaml` must agree
  with the per-lane authorities — `LANE_POOL_CLAIM`, `LANE_KV_AUTHORED` and the new per-lane
  context authority — and a stale pool token, a stale kv value or a stale context figure
  reddens BY NAME. The guard reads the authorities, never a second literal. Scope honesty:
  header prose only; the duplicated Q9/co-boot tables keep run 0's interim rule (enumerate
  by CONTENT grep over every block, never by a reviewer's site list — run 0 found 8 sites of
  one class over 3 rounds).
  Rejected: a comment-lint pass or a general prose-diff tool (no authority binding, so
  green-on-absence is available again — the D49 class).
- 2026-11-30 plan **D8: follow-up cards: NONE (owner ruling).** Every carry-over rides the
  plan and the PR body as an owner leg: the `argocd app diff gpu-radiance` drift (OutOfSync
  yet Healthy, one OutOfSync child `Deployment/gpu-radiance`), the stale 84-day
  `amd-gpu-device-plugin-daemonset-4jvlj` still advertising bare `amd.com/gpu: 2`, the
  ABSENT `amd.com/gpu-w7900` key (both TP1 lanes cannot schedule; the Q5/Q6 pool premise is
  unmet), the k3s memlock drop-in + `vm.memlock_cap_mode` read, the owner receipt-block run
  that closes PROVISIONAL, fn's standing `4.7 < 8` D9(a) condition, and the machine-local
  `gpu-moe` disposition (cf-143 D27, U-5).
- 2026-11-30 plan **D9: no CI `--check` leg in this run (U-4).** `radiance --config X
  --check` may or may not need the cards (RESEARCH §2, undocumented) and the CI runner has
  no AMD GPU; a leg built on that unknown would red for a reason the repo cannot fix. U-4
  is a Deployment-stage receipt instead (the plan's receipt table), and CI keeps the
  `helm template` per-lane shape it already has.
- 2026-11-30 plan **D10: the lane geometry is forced, not chosen.** The new lane is TP2 on
  `amd.com/gpu-r9700` claim "2" like fn, because `amd.com/gpu-w7900` DOES NOT EXIST on node
  `gpu` (EXPLORE live receipts: capacity is `amd.com/gpu` + `amd.com/gpu-r9700` only; the
  engine sees two gfx1201s plus an unserved virtio-pci). A TP1/W7900 shape would claim a
  key the node does not advertise — Pending forever. Its co-boot rows therefore join the
  at-most-one-TP2-up law (four TP2 lanes) and the host-RAM row fn 110 + long-context 110 +
  ~25 > 137.5. Memory pair 110Gi/110Gi, Guaranteed, quoted claim pair.
- 2026-11-30 plan **D11: the catalog ladder has no room for a sixth trio (found while
  planning).** STATUS: **APPROVED — owner ruling 2026-11-30 (batched round)**, the planner's
  recommendation adopted VERBATIM: the sixth trio is **4 / 0 / 0** for
  `radiance-long-context`, carried by a dated NAMED amendment (one named lane may ship
  `default == low == 0`) plus the two named `ACCEPTED_LOW_TIES` pairs. The other five trios
  keep their rungs byte-unchanged; negative rungs, two-row lanes and fleet re-ranking stay
  REJECTED. C03's catalog tasks are ungated by this ruling.
  `tests/pipeline-models/surface.sh`
  M9 requires the `urgent` and `default` columns to be cross-lane UNIQUE and strictly
  decreasing in lane order (`:1562-1570`), every lane's trio strictly decreasing WITHIN the
  lane (`:1571-1574`), and negative rungs are BARRED (`:1575-1577`). The live ladder is
  urgent 9/8/7/6/5 and default 5/4/3/2/1, so an appended sixth lane needs urgent ≤ 4 and
  default ≤ 0 ⇒ default 0 ⇒ its `low` would have to be negative. A sixth trio at the bottom
  is arithmetically impossible under the shipped law; the rungs are FULL. The ruled shape
  (owner 2026-11-30): trio **4 / 0 / 0** with a dated, NAMED amendment — one named
  lane may ship `default == low == 0` (a depth-not-breadth specialist with no cheap queue),
  plus two named `ACCEPTED_LOW_TIES` pairs (`qwen3.8-27b-radiance`↔long-context,
  `qwen3.8-27b-radiance-i4r`↔long-context — the tie law is pairwise, `:1550-1561`).
  Rejected: a negative rung (barred, unverified router behaviour); a two-row lane (breaks
  the trio law the catalog suites pin); re-ranking the five existing trios (D27: the twelve
  existing rows never move).
  Amendment wording, so the ruling cannot rot into a law weakening: the strictly-decreasing
  WITHIN-lane assertion stays enforced for every lane except the ONE named lane, the
  exception lives as a named list in the leg (mirroring `ACCEPTED_LOW_TIES`), and the teeth
  stay — a planted SECOND non-strict lane must still redden. The M9 fail text and the roster
  note name the amended shape (this lane has no cheap queue: default 0 == low 0), and C02's
  prose guard binds a lane header that states its rungs to the catalog's `body.priority`
  values, so neither the prose nor the rows can drift from the ruling.
  **[SUPERSEDED ON VALUE 2026-12-01 by D18: the final round set `radiance-long-context` to
  3 / 0 / 0 and `radiance-i4r` to 4 / 0 / 0. The amendment's shape, the rejections and the teeth
  all stand; only the rung order changed.]**

- 2026-11-30 plan **D12 = owner scope change: the run lands TWO new flash releases, not one**
  ("I noticed you've combined i4r and rope 2. I actually wanted an -i4r and a separate
  -long-context (with i4r)"). The fleet goes 5→7: `radiance-i4r` (kv `i4r`, context **262144
  native**, NO rope env) and `radiance-long-context` (kv `i4r`, `yarn:2`, 524288), both on the
  byte-identical `qwen3.8-next-flash-iqr-v4.rad` pack, both TP2 on `amd.com/gpu-r9700` "2"
  (D10's force holds — the node has no `amd.com/gpu-w7900` key), both RESTING, both 110Gi-class.
  This mirrors the RULED q27 i8↔i4r pair law: two versions of one pack are the repo's established
  product shape, and the new pair splits the two axes (cache cost vs context depth) instead of
  bundling them. **C01's absent-means-absent rope law is upgraded from a regression guard to a
  shipped property**: `radiance-i4r` is a live lane that authors no rope channel on the same
  pack its sibling does, so a FORM that defaulted a rotary value reddens on real data.
  Re-chunking: C03 lands `radiance-i4r`, C04 lands `radiance-long-context`, the old receipt-gate
  chunk becomes **C05** and the HELD memlock chunk becomes **C06** (renumbered by `mv`, contents
  preserved — the alternative, `C03a`/`C03b`, was rejected because STATE.json's chunk keys and
  every `depends_on` string read better as ids than as suffixed ones).
  **Which chunk moves which fleet-total authority** (each moves exactly ONCE, and every
  intermediate commit is green):
  - **C03 (5→6):** `radiance_testlib.LANES`/`COMPOSITION_LANES`/`TP2_LANE_NAMES`/
    `LANE_POOL_CLAIM`/`LANE_KV_AUTHORED`/`LANE_CONTEXT`, `receipt_gate.LANES` (+ its block
    string), `test_receipt_gate.py` cardinality pin, `llama_swap_testlib.RESTING_RADIANCE_LANES`
    (blast-radius wave), NOTES fleet list + CLAIM/MEMORY math, the roster note table +
    `radiance-roster.sh` claimant grammar and T5, `radiance-relocation.sh` TABLE + p8,
    `test_d10_no_memory_move.py` pair table, CI per-lane step #1, evidence fixture #1,
    `test_lane_prose_authority.py` covered-lane set. M9 here only ADVANCES the frozen-delta base
    (`wantAdded` empty) and moves its row-count fail text.
  - **C04 (6→7):** the same authorities again, one entry each, plus the CATALOG (six new rows =
    two trios; `CTX_CATALOG` per-row map, `ACCEPTED_LOW_TIES`, the named within-lane exception,
    the M9 delta re-freeze), the two `peers` hops' final floors, evidence fixture #2 + the
    `-i4r` fixture's floor byte, the golden, CI per-lane step #2.
  - **C05/C06 add no fleet count** — the receipt-gate fixtures and the caps parameterization
    read the authorities, so they follow automatically.
  C03-then-C04 (not one chunk) was chosen because the per-lane authorities are row-keyed and the
  only total-valued authorities are counts, each of which C03 moves to six and C04 to seven with
  its own re-freeze leg; a single chunk would have been a ~2× diff with one commit message
  carrying two lanes' worth of ledger citations. The catalog is deliberately in C04 ONLY: an
  unrouted lane is inert (nothing selects a priority no route offers, because no route carries
  its id), whereas a catalog row naming an Application that does not exist yet is the lie the M9
  `missing` assertion already refuses in the other direction — and C04's catalog tasks are gated
  on D14/NEEDS_INFO-3, so keeping them out of C03 keeps C03 fully unblocked.
  Rejected: (a) landing the long-context lane first (it is the one with the open rung question,
  and C03's lane is the one that proves the absent-means-absent law); (b) putting both trios in
  C03 (an unrouted-lane lie + it would block a clean chunk on an unanswered question); (c) giving
  `radiance-i4r` a rope-scaling of `yarn:1` "for symmetry" — a no-op knob written into a lane that
  does not need it, against the absent-means-absent law.
- 2026-11-30 plan **D13: NO shortfall band for `radiance-i4r` — the boot print is the
  authority.** The arithmetic (DERIVED, not measured, ±10 % per U-1): the indexer/KV cost at
  `i4r` is ≈4.12 KiB/token per RESEARCH A1's bf16 baseline scaled by the dtype ratio, ×262144
  tokens ×8 sessions ≈ **8.24 GiB per card** against the EXPLORE-measured **9.52 GiB** envelope,
  so the lane is predicted to MEET the seqs-8 bar — the whole point of the pair (same window,
  cheaper cache, more sessions, versus fn's live 4.7). D4's `ACCEPTED_SHORTFALL` therefore stays
  keyed to `radiance-long-context` ONLY, and C05 carries a leg pinning that key set, so the
  prediction cannot leak into the gate as a pre-authorized pass. If the real print lands below 8,
  that is a NEW dated owner ruling, not a plan-side guess. Rejected: authoring a band for a lane
  predicted to pass (the weakened-test shape G2 forbids); tuning `host-pool-mib` to force the
  prediction true.
  **The bar is stricter than "meets 8".** `charts/radiance/tests/test_i4r_acceptance.py` — the
  pair-law home written by run 0 for the q27 i8↔i4r pair — already rules the capacity arm: the
  i4r lane's printed M must STRICTLY EXCEED its i8 sibling's printed M, alongside a quality arm
  gated on the owner-run tool-calling A/B, and the ruled response to a miss is a ONE-LINE
  `RADIANCE_KV_CACHE_DTYPE` edit to the `i6r` fallback plus a DECISIONS line — never a FORM,
  profile or gate change. C05 extends that file to the flash pair (fn ↔ `radiance-i4r`), which
  is why D13's number matters: beating fn's live 4.7 is the actual test, and the prediction
  (≈8 sessions fundable) clears it with room even at the ±10 % U-1 uncertainty.
- 2026-11-30 plan **D14: the second appended trio needs the owner's word again (NEEDS_INFO-3),
  and the only legal shape is the amendment naming BOTH lanes.** The ruled D11 amendment names
  exactly ONE lane shipping `default == low == 0`. With two appended lanes the arithmetic closes:
  the `urgent` column can take **4** and **3** (both below i4r-era 5, cross-lane unique — legal),
  but both new lanes want `default == 0`, and the alternative `default == 1` is ILLEGAL because
  fn's own default rung is already 1 (the cross-lane uniqueness law). So one of the two lanes
  cannot be rung-legal unless the named-amendment list carries both. RECOMMENDED (and ordered as
  stated): `radiance-long-context` keeps its ruled **4 / 0 / 0** (the ladder ranks CONCURRENCY
  cost — a lane that serves ~4 sessions is less universally useful than one that serves 8+, so it
  sits below the full-window sibling on the urgent and default columns), and `radiance-i4r` takes
  **3 / 0 / 0** — the KV-sibling of the floor lane, same window, same behaviour, so it inherits
  fn's position on every column except the two the amendment forces to 0. That ordering also makes
  the ladder read as a ranking of *what a request can get*: 9…5 are the full-window lanes with
  real queues, 4 is the deep-context specialist, 3 is the same-window cheaper-cache sibling.
  `ACCEPTED_LOW_TIES` gains FOUR pairs (q27↔long-context, i4r↔long-context,
  q27↔`radiance-i4r`, `radiance-i4r`↔long-context — the tie law is pairwise). Rejected:
  `default == 1` for either lane
  (collides with fn's rung); a negative rung (barred); re-ranking the existing five (D27).
  **The owner confirmed the ONE-lane form; extending the same dated amendment to a SECOND named
  lane is their word to give, not mine to assume** — hence NEEDS_INFO-3, with C04's catalog tasks
  gated on it and C03 able to land without it.
  **[RULED 2026-12-01 by D18 — the owner took the OPPOSITE ORDER: `radiance-i4r` 4 / 0 / 0,
  `radiance-long-context` 3 / 0 / 0, because i4r is the concurrency lane with the higher expected
  traffic. The two-named-lane amendment and the rejected alternatives are exactly as recommended;
  the tie-pair count is corrected by D19 (five new pairs, not four).]**

- 2026-11-30 plan **D15: memlock is DECOPLED from both new lanes, and U-15 is decided
  plan-side.** Round 2 landed in `RESEARCH.md` §R2 and supersedes this plan's original D6 basis,
  one link per hop: kernel v7.3 still exempts a `CAP_IPC_LOCK` holder from `RLIMIT_MEMLOCK`
  (`mm/mlock.c` at tag v7.3: `locked <= lock_limit || capable(CAP_IPC_LOCK)`); **but the cap is
  inert in this pod shape** — containerd v2.3.4 clears the ambient set unconditionally and the
  serve process runs `runAsUser 65532`, whose `execve` clears capabilities — so the `mlock2`
  failure is REAL and enforced against the 8 MiB soft limit, and the engine's habit of appending
  the `RLIMIT_MEMLOCK is …` text without consulting `CapEff` is an attribution coincidence, not
  proof. Consequences encoded: (1) the KV host mirror admits with `mlocks = false`, so **memlock
  gates neither lane's boot nor its capacity math** — C03/C04/C05 carry no memlock condition and
  C06 gains an AC that proves the absence; (2) what lapsed is the experts' **swap-residency
  guarantee** (12.59 GiB swappable, driver evict/restore under reclaim) while the engine
  continues by design, and the card-reachable driver pin measures GOOD; (3) the no-per-pod-
  expression claim is **CONFIRMED** (containerd has no `default_ulimits`; kubernetes#56374 open),
  so the owner's three priced routes are all there is — R2 node `LimitMEMLOCK=infinity` (k3s
  restart, rolls EVERY pod on `gpu`), R3 `runAsUser: 0` (GitOps-only, the one case caps survive
  `execve`, reverses the dedicated-UID ruling at `values.yaml:375-384`), R4 accept-and-record.
  **U-15 (the engine warns once, so one refused range hides the others) is decided here: there is
  no CI-observable second witness — `VmLck` is unreadable from a render test — so the second
  witness is the owner's four-command boot-receipt list (`CapEff`, `/proc/<pid>/limits`, `VmLck`,
  `vm.max_map_count`) recorded in C06, and inventing a CI leg that cannot see the value is
  refused as a fake gate.** C06 also owns the two doc corrections round 2 forces
  (`radiance-host-tuning.md` §2's retired "open engine-behavior question" / inert-capability
  wording, and the `values.yaml:375-384` WHY-comment's stale io_uring and "per UID" claims), each
  with the pinned-source citation. Rejected: keeping memlock as a lane-acceptance condition; a
  CI leg over `VmLck`; asserting `IPC_LOCK` ⇒ `mlock` works (false for this pod shape per R2.8).
- 2026-11-30 plan **D16: the scrape-cadence ask lands as a per-cluster umbrella block (C07), and
  the shared chart stays untouched.** The owner's ask — "update the radiance and/or gpu
  monitoring scrape period from 1 min to 15s" — resolves to a **regression fix**: there is no
  repo-side 1m literal, gpu deploys `k8s-monitoring` (roster `services/gpu/prod/values.yaml:232`)
  but carries **no top-level `k8s-monitoring:` valuesObject key**, so it rides the upstream
  k8s-monitoring 4.5.5 `global.scrapeInterval` default of 60s; gpu-ai was moved to 15s by owner
  directive 2026-11-25 (`services/gpu-ai/prod/values.yaml:812-826`) and that block **did not
  travel with the cf-160 relocation**, which is why the fleet's radiance lanes now sit at 60s on
  a cluster whose values file never got the override. There is also **no GPU-exporter scrape
  target** in this deployment, so the umbrella interval is the only real lever. The shape is
  forced twice over: the per-pod annotation `k8s.grafana.com/metrics.scrapeInterval` is in
  `BANNED_ANNOTATION_KEYS` (`charts/radiance/tests/test_scrape_annotations.py:51-57`, teeth
  `:174-187`; same bar in `charts/vllm/tests/test_render.py:302-310`; written at
  `skills/helm-chart-creation/SKILL.md:434`) — cadence rides the GLOBAL default by cf-143 Q5, **a
  ruling, not a tweak** — and the merge law (`services/gpu/prod/values.yaml:360-362`,
  `charts/base/templates/appset-charts.yaml`'s `index $.Values $appName`) means only a top-level
  `<appName>:` key reaches a release, with the inner key the wrapper's dependency alias
  (`charts/k8s-monitoring/values.yaml:6`). So C07 mirrors gpu-ai's block verbatim into
  `services/gpu/prod/values.yaml` with the full WHY-comment chain. Cost expectation quoted, not
  guessed: cf-145 measured gpu-ai at **+7.4 % central ingest (0.7 → 3 GB/7d)**, and cf-145 also
  records the suite stays green for this shape ("193P/1S unchanged, no leg asserts an interval").
  **Rejected: the fleet-wide shared-chart edit** (a default in `charts/k8s-monitoring/values.yaml`)
  — it multiplies the four-fold across every cluster that consumes the shared chart, against
  cf-145's ~85 GB receiver projection, for a cadence change the owner asked for one cluster.
  Rejected too: adding a third radiance annotation key (a ruling reversal) and setting
  `scrapeTimeout` alongside (gpu-ai's block does not; the 10s default stays under the 15s
  interval). **Open owner one-liner (no agent act):** gpu-ai's 15s block now covers a cluster
  whose radiance lanes relocated away — APU strata and the dormant vllm lane remain — and the
  recommendation is to leave it in place unless the owner rules otherwise.
- 2026-11-30 plan **D17: chunk-id map, so the coordinator's ids and the folder's ids do not
  diverge.** The 2026-11-30 scope change renumbered the tail: the receipt-gate chunk is **C05**
  (was C04) and the HELD memlock chunk is **C06** (was C05). The coordinator's later notes use
  the pre-renumbering ids — their "re-shape C05 (memlock)" is this folder's **C06**, and their
  "add scrape as C06" is this folder's **C07** (C06 was taken, and re-using an id that already
  names the HELD chunk in STATE.json would make the hold ambiguous). The scrape chunk carries
  their requested placement: wave 4, no data dependency, `depends_on: [C01]` purely to encode
  the same-branch ordering after the interface chunk.

- 2026-12-01 human **D18 = FINAL OWNER ROUND — all three open gates RULED; the plan is
  APPROVED.** Timestamped dispositions, one per gate, with exactly what moved:
  **U-13 (D6/D15, C06): NODE DROP-IN NOW — not accept-and-record.** C06 comes off HELD and its
  witnesses/doc-correction legs stand as authored. The route is an **owner-executed node leg**,
  never a repo change: a systemd drop-in `LimitMEMLOCK=infinity` on `k3s.service` on node `gpu`,
  `daemon-reload` and a k3s restart. **The blast-radius warning, verbatim and load-bearing: the
  restart ROLLS EVERY POD ON NODE `gpu`, fn serving-included — scheduling that window is
  owner-owned; the plan records only the leg and its receipt expectations.** Receipts: the
  U-9…U-14 reads become **PRE-LEG BASELINE** reads the owner takes *before* the drop-in (CapEff
  bit 14, soft+hard `Max locked memory`, `VmLck`/`smaps_rollup Locked:`/cgroup `unevictable`,
  `vm.max_map_count` vs the map count), so before/after is attributable; **after** the leg the
  `RLIMIT_MEMLOCK is 8.00 MiB` boot warning must NOT reappear and `VmLck` on the serve process
  must be **> 0**. Inside the repo run: **zero chart and zero node edits** — the caps witness
  stays a SPEC witness and must still pass after the drop-in lands (it reads the spec, which the
  drop-in does not touch), and the route-conditional chart edit stays un-authored.
  **D14 (C04 catalog): the SWAP is ruled.** `radiance-i4r` takes urgent **4 / 0 / 0** and
  `radiance-long-context` takes **3 / 0 / 0** — the opposite of the planner's recommendation, and
  the card's rationale is the owner's: **i4r is the concurrency lane with higher expected
  traffic**, so it ranks above the depth specialist. The dated NAMED amendment names BOTH lanes
  (`default == low == 0`, no cheap queue), and `ACCEPTED_LOW_TIES` names the pairs over the
  zero-low set. This **supersedes D11's rung value for `radiance-long-context` (4/0/0 → 3/0/0)**;
  the amendment's SHAPE, the rejected alternatives (negative rungs, two-row lanes, re-ranking the
  existing five) and the teeth (a planted third non-strict trio still reddens) are unchanged. The
  **`default`-class peer floors do NOT move**: both new lanes sit at 0 either way, so C03's inert
  floor 1 → 0 flip in C04 is unaffected by the swap.
  **D16 (C07): the gpu umbrella at 15s is CONFIRMED**, the measured price accepted (gpu-ai's
  identical move cost +7.4 % central ingest, 0.7 → 3 GB/7d; gpu expected comparable-or-more), and
  **gpu-ai's existing 15s block STAYS — this line is the whole decision, with no repo change to
  `services/gpu-ai/prod/values.yaml`.**
- 2026-12-01 plan **D19: the `ACCEPTED_LOW_TIES` closure is FIVE new pairs, not four — recorded
  because a pairwise tie law reddens on exactly such an omission.** The zero-low set after this
  run is four lanes: `radiance-q27`, `radiance-q27-i4r`, `radiance-i4r`,
  `radiance-long-context` (read the two existing ones from the shipped `ACCEPTED_LOW_TIES` itself;
  that set is the authority, this is the derivation). A pairwise law needs every unordered pair,
  so the closure is C(4,2) = 6 pairs; one (the two q27 releases) is already named, so **C04 adds
  five**: q27↔`radiance-i4r`, q27↔`radiance-long-context`, `radiance-q27-i4r`↔`radiance-i4r`,
  `radiance-q27-i4r`↔`radiance-long-context`, `radiance-i4r`↔`radiance-long-context`. The
  owner's swap does not change this set (pairs are unordered), so the earlier four-pair
  enumeration was simply one short of the closure and is corrected here rather than inherited.

- 2026-12-01 plan **D20: self-correction — the M9 authority is a FROZEN DELTA, not a row count,
  and the radiance family has FIFTEEN live rows today.** The approval-pass re-check against
  `tests/pipeline-models/surface.sh` found three defects in this plan's own earlier text: (a) it
  claimed "the M9 row-count fail text moves from sixteen to eighteen" and "row counts sixteen →
  nineteen" — no such count text or count assertion exists anywhere in the suite (grep for
  `sixteen|nineteen|== 16|== 19` over the test surface returns nothing); (b) it cited
  `:1827-1828`, a line range past the end of both `surface.sh` (1778 lines) and
  `radiance_testlib.py` (1786); (c) it implied C03 advances the frozen base, which is exactly what
  C03 must NOT do. The real law, with lines: the live catalog keys are diffed against
  `I4R_C03_BASE_KEYS` (`:1017-1019`) and must equal `wantAdded` (`:1022-1025`, the six C05 trio
  rows) and `wantRemoved` (`:1026`, the vllm trio), with the planted-seventh-row tooth at
  `:1037-1038` refusing any growth; the ladder is spelled out in the M8 fail text (`:1042`) and
  the M9 fail/ok texts (`:1611`, `:1775`) as fn 9/5/1 · q27 8/4/0 · flash-tp1 7/3/2 · q27-tp2
  6/2/1 · i4r 5/1/0, and `ACCEPTED_LOW_TIES` (`:1544-1547`) holds exactly two pairs by full
  catalog id. Consequences now written into the chunks: **C03 touches neither the base nor the
  delta nor the ladder messages** (it lands no row — the checked fact, with a leg that says so)
  and the radiance family stays **fifteen** rows; **C04** re-freezes past the six C05 rows AND its
  own six, so `wantAdded` becomes the empty set, `wantRemoved` stays the vllm trio, and the count
  goes fifteen → **twenty-one** (the file's own `:1541` comment still says "TWELVE"; it predates
  the fifth trio and is not the count). Recorded rather than silently rewritten because a later
  session re-deriving this from the earlier text would repeat it.

- 2026-12-01 coord **D21: the radiance suite reads honestly ONLY solo, and the root cause is
  fixed at its source.** Three independent observations converged (C06 review D1, C07 review
  friction, C05 review root-cause): the sandboxed serve FORM writes `/tmp/radiance.yaml` because
  `compose_serve_argv` strips `TMPDIR` (`charts/radiance/values.yaml:338` uses
  `${TMPDIR:-/tmp}`; shipped since `57249dd8b`, pre-existing), so ANY two concurrent suite runs
  clobber each other (reproduced deliberately: 33F/26F/29F; C05's reviewer proved disjoint-TMPDIR
  separation is impossible from the caller and reviewed inside `unshare -rm`). Test legs that
  plant under FIXED names in the tracked tree (`values.yaml.plant-tmp`, `.merge-plant-tmp`)
  collide the same way. Ruled: (1) the one-line isolation fix `e["TMPDIR"] = str(root)` in
  `radiance_testlib.compose_serve_argv` lands in the C05 fix round (test-lane-owned file, routed
  verbatim by the C05 review); (2) the FINAL whole-plan review runs ALONE in the worktree; (3)
  late surface-editing DEFERRAL law adopted for this wave — C07's `tmp_path` plant migration and
  C06's nit 3 (stale "five today" docstring parentheticals) are DEFERRED past this wave rather
  than done now, because editing a chunk's files after its review closes would invalidate the
  verdict; both ride the next touch of their files, FRICTION-recorded.

- 2026-12-01 coord **D22: the reverse-plant decision rule, adopted from the C05 round-2
  review.** When a fix round lands to close a missing-teeth finding, the re-review brief carries
  this decision rule: *revert the fix's plant to the pre-fix state in a copy — if the leg still
  closes, the fix is vacuous and the finding stands.* The C05 round-2 reviewer applied it and it
  caught a real residual: the 6.5 plant makes the band warning fire, but with the plant reverted
  to 8 the banned-figure loop is vacuously true over the shrunken blob and the leg stayed green —
  the round-2 one-line presence assert (band warning under `band_present`, tooth proven both
  ways) is the closure. Related reviewer lesson recorded for future note-text plant work: the
  roster note's period-free table blob holds whole-token id occurrences, so single-occurrence
  plants mislead — erase ALL whole-token occurrences to test an id arm.

- 2026-12-02 human **D23: model routing ruling for work going forward.** The owner changed the
  served `gpu-ai` catalog's loaded model to the i4r quant and ruled that ALL agent work from now
  on runs on `gpu-ai/qwen3.8-flash-next-radiance-i4r` (both tiers) until superseded by a fresh
  owner word — superseding the D16-era `…-radiance` default for new launches. For the next card's
  kickoff the Model(s) checklist consumption still comes first; this ruling fills the Local-lane
  default.
- 2026-12-02 human **D24: seqs admission raise on `radiance-i4r` (4 → 12).** The owner scaled
  the lane live: admission stalls at 4 running with the KV pool at ~33%. The lane authors
  `RADIANCE_MAX_NUM_SEQS "12"`; by the D-16 per-lane law this one env line is the lane's whole
  seqs authority and moves its receipt-gate M bar to 12 (the six fallback lanes keep 8).
  CONSEQUENCE, stated at the ruling site (the F-1 finding, corrected by the scoped review's
  major 1): the predicted print for i4r at 262144 is **≈8.4** (RESEARCH §4.3 [A]) — a figure
  that happened to clear the old bar 8, while D13's pair point is BEATING fn's live 4.7, "not
  just meeting the digit" — so **the raise itself flips
  this lane from predicted-pass to predicted-refuse at bar 12**; the lane stays PROVISIONAL-open
  until the owner closes that receipt with a dated act (band or explicit pass, G2 precedent
  shape). Lowering the env to unstick the gate is NOT the fix; D13's i6r one-liner answers the
  pair-bar miss, a different miss. The worst-case 12×full-length overcommit is accepted on the
  owner's observed short-prompt utilization; `host-pool-mib` and every other lane stay
  byte-identical, and the ledger framing follows RESEARCH §4.3: M is priced by the per-card KV
  envelope, `host-pool-mib` sizes the experts' tier (it is NOT the M ledger).
  `ACCEPTED_SHORTFALL` remains exactly {radiance-long-context} — no band authored here.
- 2026-12-02 human **D25: aggregate-metrics direction ruled (U-17/U-18) — lab dashboard, both
  panels.** The owner ruled: (a) a NEW lab-owned `radiance-fleet` dashboard beside the vendored
  one (no overlay — avoids the cf-145 rebase tax; the vendored keeps the per-instance deep-dive
  role); (b) BOTH third panels — the per-user quotient `sum(decode tok/s) / clamp_min(Σrunning,1)`
  AND the literal `tok/s × running` product, its title carrying the units warning (tok·req/s²,
  no physical meaning — RESEARCH Round 3 settled the product is a unit trap and the quotient is
  the log-comparable figure); (c) recording rules DEFERRED until ≥2 lanes boot. U-16 closed
  empirically (EXPLORE, dated): live gauges + vllm-style counters under job `radiance`,
  engine-aggregate labels — TP double-count structurally impossible. Shipped in
  `services/monitoring/prod/values.yaml` (`grafana.dashboards.inference.radiance-fleet`, inline
  `json:` mirroring cf-145's wiring); every expr evaluated live pre-commit and re-evaluated by
  the scoped review (APPROVED). Owner-side after sync: watch the download-dashboards init,
  expect the stale-vllm dashboards to RESURRECT (cf-131 retirement is the place to kill them).
- 2026-12-03 human **D26: KV-retention config rulings (U-29/U-30 + session cap) — pending knob
  truth.** (1) `RADIANCE_PREFIX_CACHE_MIB 4096 → 16384` on the radiance lanes (U-29 ruled; the
  +12 GiB host consequence noted for the RAM ledger; premise correction: node `gpu` reports
  143.8 GiB, not 256 GB — 256 is the workstation). (2) `prefix-cache-ttl → 0` (no expiry;
  "stay until memory wanted" literally) — the chart FORM channel may need authoring; ground
  the v2.4.1 knob names FIRST. (3) Allowed concurrent sessions 12 → 20 on the serving i4r lane
  (seqs follow-through; its receipt bar follows to 20 by the D-16 law). PREREQUISITE: the
  knob-truth ground-read from the engine's v2.4.1 source/config gates what actually lands —
  the 2026-12-03 probe found the KV-streaming host path structurally present but HARD-ZERO in
  24h (kv_stream_bytes_total dir=in +0, kv_resident_blocks 0), so raising a knob that never
  fires is forbidden; if the host tier is opt-in or gated differently than R4 read it, the
  ruled intent ("more retained agent KV") lands on the knob that actually engages. Also open:
  the owner's context-limit observation (engine may serve 200k while clients assume 262k) —
  if true it is a correctness finding for every MAX_MODEL_LEN story, not a tuning note.
  **LANDED 2026-12-03 (dated addendum, D26-landing):** three lanes raised to 16384 (fn,
  radiance-i4r, radiance-long-context); the q27 TRIO HELD at 4096 — their 24Gi bands book
  the pinned tier+slots inside the cgroup total and +12 GiB crosses the pair-plus-slack
  ledger (cf-143 D30 OOM class), so the raise there is owner-gated on a band ruling, a
  three-byte flip when ruled; radiance-flash-tp1 authors TTL 0 but STAYS mib-absent (the
  host tier is off while its --kv-resident streams — authoring the byte would be the
  forbidden inert-lever class). TTL 0 authored fleet-wide. i4r seqs 20 (bar follows,
  PROVISIONAL-open unchanged). Context finding closed: engine serves 262144, no clamp
  (boot print + served 204k/216k prompts); the stale 200000 prose corrected. Review
  round 1 MAJOR-1 (q27-boot note witness block drift) + MINOR-1 (five stale seqs-12
  riders) fixed pre-commit.
- 2026-12-03 human **D27: q27 BAND MOVE + tier flip (option B of the D26 hold).** Options as
  presented and lettered here for the record: **A** = leave the trio at 4096 (zero risk, the
  agent-traffic tier need lives on i4r, already raised); **B** = move the band 24Gi→40Gi AND
  flip the tier (ruled); **C** = accept-and-record at 24Gi with an over-cgroup printed budget
  (rejected standing: the D30 OOM class by construction). The owner ruled the band move: the
  three q27 lanes (radiance-q27, -q27-tp2, -q27-i4r) move
  **24Gi → 40Gi** (request=limit pair) and flip **RADIANCE_PREFIX_CACHE_MIB 4096 → 16384**
  — the three-byte flip D26 pre-authorized, now funded: printed budget 28–32 GiB (tier 16 +
  slot store ~11.25 at fallback seqs 8 + base) rides inside 40 with ~8 slack, boot print
  adjudicates (the ⅛-host-RAM slot cap ~17.98 GiB and the D30 print-vs-cgroup law both apply).
  This is the D10/Q9 owner-gated band move — the guard's expected authority now exists, dated
  to today. LEDGER CONSEQUENCE (stated pre-landing): with the 110Gi pair + 40Gi pair summing
  150 against ~140 GiB node allocatable, co-booting a q27 lane WITH a 110-class lane becomes
  SCHEDULE-BLOCKED (24Gi fit marginally before); the resting-at-0 + deliberate-scaled-up
  discipline (TP2 pairs never co-boot) becomes load-bearing for scheduling, not just KV.
  Node is 143.8 GiB; the trio serves distinct models and rests at 0 today.
- 2026-12-03 human **D28: llama-swap route flip — model `qwen3.8-flash-next-radiance` serves
  from the radiance-i4r lane endpoint.** Owner ruling: "I'm actually using i4r and this is
  easier than updating the context everywhere." The llama-swap model entry for
  radiance/qwen3.8-flash-next-radiance repoints from the fn-lane endpoint to the
  gpu-radiance-i4r service (engine serves 262144 verbatim — D26 finding keeps every client's
  advertised context honest; catalog ids/limits unchanged). The fn lane keeps its own model
  row if one exists (ground first); acceptance posture: i4r stays PROVISIONAL-open by design,
  the owner knowingly routes fleet-default traffic through it.
- 2026-12-03 human **D29: replicas defaults — fn lane default 1 → 0, i4r lane default 0 → 1.**
  Git defaults now encode the D28 reality: the fleet-default public id (`qwen3.8-flash-next-radiance`)
  is served by the i4r lane, so the i4r lane boots by default and the fn lane rests by default
  (matches live: fn reads 0 with the endpointless svc; the flip's 502-receipt class cannot
  recur as a ghost-boot expectation). Scheduling note: default shape boots ONE 110-class lane
  (i4r), consistent with the D27 schedule-block law; fn scale-up stays a deliberate owner act.
  Rest of fleet defaults unchanged (five lanes at 0).
- 2026-12-04 human **D30: pod-scoped IPC_LOCK for the memlock issue (reconsiders D18's node
  drop-in) — PENDING GROUNDING.** Owner ask: add CAP_IPC_LOCK to the radiance pods instead of
  the node-wide LimitMEMLOCK=infinity drop-in. Kernel posture to verify (scout): a container
  holding CAP_IPC_LOCK skips the RLIMIT_MEMLOCK permission check for mlock/locked-shmem paths
  (kernel allowed=true path), so the 8.00 MiB RLIMIT becomes moot for these pods WITHOUT the
  k3s restart/rollout blast radius D18 carried. Verify: (a) the engine's actual pin path
  (mlock/mlockall/locked host arena — what the 8 MiB boot warning checks); (b) what the chart
  renders as the lanes' capability set today + the test-authority blast radius of adding a cap
  (the C06 SPEC witnesses pin caps); (c) cgroup law unchanged — pinned bytes still count
  against the pod's cgroup (cf-143 D30 class), already inside the printed budgets.
  **RULED NO-CHANGE 2026-12-05 (grounded, EXPLORE dated §D30, kernel v7.3 + containerd v2.3.4
  + runc v1.4.0 + kubelet v1.36.5 + engine v2.4.1 citations):** the cap bypass is real in the
  KERNEL (mlock.c:654/:777-778/:817 skip the rlimit on `capable(CAP_IPC_LOCK)`; CAP_SYS_RESOURCE
  plays no role) — but it cannot be made EFFECTIVE pod-side. `capable()` reads the EFFECTIVE set
  (commoncap.c:82); the lanes run as uid 65532, CRI writes only Bounding/Effective/Permitted and
  explicitly CLEARS ambient (container_create.go:873-879, k8s#56374), runc `ApplyCaps`+
  `ResetAmbient`, and execve at non-root with no file caps yields pP'=pE'=0
  (commoncap.c:966-983), with no-new-privileges sealing the file-caps route. IPC_LOCK is ALREADY
  in chart FORM (values.yaml:580-585) and already renders to the live pod == C06 PIN maps —
  today's shape is inert BY KERNEL+CRI DESIGN, not a missing knob. So: zero repo change;
  **D18's node LimitMEMLOCK=infinity drop-in stays the sole live remedy** (its unique residual:
  raises the inherited rlimit for every workload on node gpu with no per-pod edits).
  ACCEPTANCE-SHAPE CORRECTION for the receipt: `VmLck > 0` is ALREADY true today (~8 MiB locks
  before the budget bites; the boot warning is a real mlock2(MLOCK_ONFAULT) refusal at a 1.19 MiB
  range, aql.cpp:4530-4542, once per process) — the post-drop-in test is no boot warning +
  **VmLck at GiB scale**, not merely >0. Also: the engine's n-gram RAM copy pins through the SAME
  mlock2 gate (table_copy.cpp:81), so the D18 drop-in is the remedy for D31 as well.
- 2026-12-04 human **D31: radiance ngram table in RAM + performance estimate — PENDING
  RESEARCH.** Owner wants the ngram/draft table resident in RAM and a perf-impact estimate.
  Ground from v2.4.1 source (lookup_*/draft_*/suffix_* metric family is the visible face):
  what the table is, where it lives TODAY (disk/mmap/grown-at-runtime), the knob name if the
  engine offers a RAM mode, sizing vs node RAM (143.8 GiB with the D26/D27 pinned-store
  ledger), and a sourced perf estimate. RESEARCH round 5.
  **GROUNDED 2026-12-05 (RESEARCH Round 5, +419 lines, 0 deletions): the table is a MODEL
  WEIGHT, not drafter machinery** — Qwen4-Exp's Per-Layer Embedding (PLE): one second-embedding
  table hashed from the last 3 tokens, 320,001,536 x 160 B E4M3 = **47.68 GiB**, 16 rows/token,
  gathered by a HOST kernel (embed_lookup_q), one copy per engine (not xTP). The lookup_*/
  suffix_* metric family is the DIFFERENT subsystem (prompt-lookup drafter, --spec-ngram,
  default off, counters hard-zero live = inert-lever class if anyone reaches for it). Today:
  --ngram-placement disk — mmap O_DIRECT + 80 MiB shared row cache + io_uring + step-ahead
  reader; ~half of decode rows first-seen; 512x-bigger cache misses no better (51.0 vs 50.6%)
  — only RESIDENCY moves it. The RAM knob EXISTS first-class (auto|vram|ram|ram=DIR|disk[=DIR])
  and the chart channel RADIANCE_NGRAM_PLACEMENT is already wired — BUT as shipped i4r REFUSES
  THE BOOT: placement-gate budget ~42 GiB < 47.68 (110 - 2x24576 host pools - 16384 tier -
  host_late - 4), and node MemAvailable 49.69 GiB leaves ~2 GiB — mid-life boot fails too.
  D26's tier raise consumed exactly the slack. PERF: decode +2-8% (best ~3%), prefill +1-4%,
  boot +12-40 s (380 us/47-row stall vs 15.75 ms mean step; bounded by Engram's published
  1.9-2.8%). RAM copy pins via the SAME mlock2 gate (table_copy.cpp:81) — D18's drop-in is
  upstream of it. Verdict RECOMMENDED: keep disk; RAM placement is a RE-TRADE of D26 (tier
  16384->4096 frees 12 GiB, gate then passes) for a best-~3% decode gain — owner U-33 A/B
  first if interested. Owner legs filed: U-32 (/diagnostics ngram_placement + locked_bytes:
  device-pinned vs mlock-charged on the R9700s — decides whether the memlock drop-in is on
  this tier's critical path), U-33 (one-lane disk-vs-ram quiet-node A/B; no metric exists,
  band is inferred).

## D32 (2026-12-05): "raise the limit" for RAM ngram/PLE placement — GROUNDED, shape (a′), GATED on U-35

Owner ruling: raise the limit, no tier trade, prefer RAM over disk usage. Grounded (EXPLORE
dated §D32, +218):
1. THE GATE EXACTLY (`lockable_room`, engine_bringup.cpp:316-357): RLIMIT_MEMLOCK (host-gather
   only), node `MemAvailable − still − margin ≥ need`, and every memory-cgroup `room − still −
   margin ≥ need`; margin = `--host-headroom-mib` default 4096. Lane demand = still 42.7 +
   margin 4 + table 47.68 ≈ **94.3 GiB** — the old 49.69 available was never close.
   host_late ≈ 1.0 GiB at gate time (slots charged at fallback-8 floor; the 17.94→19.82 store
   resolves later).
2. ROUND 5 CORRECTION (honest): its cgroup refusal was a **tp double-count** — `--host-pool-mib
   24576` is the MODEL TOTAL (parse divides by tp; boot ranks 12.59/12.54 GiB). The cgroup face
   PASSES at 110 already: **the pod band is not the gate face — node MemAvailable is, and no
   band move touches it.** Host pool is eager+pinned and 54 MiB/rank free at seqs-20 — NO
   host-pool shrink is safe; the pool is untouchable.
3. NODE MOVED MID-READ (epoch-B receipts govern): guest RAM 143.81→**172.65 GiB**; **D18 node
   drop-in LANDED** (`memlock unlimited`, zero mlock2 refusals on `…-cxq26`) — the memlock
   saga is CLOSED and U-32 is moot; lane Recreated same window.
4. THE LANDABLE SHAPE (a′): `RADIANCE_NGRAM_PLACEMENT=ram` on i4r + band **110→120** (runtime
   anon ≈ 111 GiB makes 120 mandatory under the ≥4 GiB PIN law — 110 would OOM-class the pod)
   + host-pool and prefix-tier UNTOUCHED, exactly as ruled. Passes both engine gates ON THE
   ENLARGED GUEST. **HARD GATE U-35: the pve-gpu host still prints 92.13 GiB physical vs the
   172.65 GiB guest — if the guest RAM is not physically backed (balloon/KSM), the engine's
   MemAvailable check lies and boot is a host-OOM risk. Owner infra read is decisive before
   the wave lands.** Scout recommendation stands (keep disk: best-~3% win vs Engram's 1.9-2.8%
   bound) but the gates no longer decide — U-35 and the owner do.
   **GATE CLEARED 2026-12-05: owner confirms "172GB is real" (physically backed) — the (a′)
   wave is authorized to land. EPOCH-B SCHEDULING RE-COMPUTE rides the wave as dated riders
   wherever the 150-vs-~140 law is stated: on the enlarged guest, i4r-at-120 + a q27-at-40
   pair (160) becomes SCHEDULABLE again (≤ enlarged allocatable ~171), while 120+120 (any two
   110+-class lanes) stays blocked — the deliberate-scale-up discipline law itself is
   unchanged.**

5. LANDED as D33-WAVE (2026-12-05): dev DATA/FORM + test-authority re-pin; review R1
   CHANGES_REQUESTED (two comment-only MAJORs, closed with dated riders), R2 APPROVED —
   DATA shape ruled byte-exact to the ruling; seven-lane render diff = exactly three i4r
   value lines (120Gi/ram/16384/20), six siblings byte-identical; battery 392P/0F,
   521P/9S, six guards rc 0, surface 9-ok + M9, aislop 0/0. Owner legs: ArgoCD sync +
   PRE-LEG boot read (ram echo, no mlock2 refusals, +12-40 s, GiB-scale VmLck = D18
   receipt) per the acceptance-console bullet.

## D34 (2026-12-05, ruling; scout pending): KV saturation event ~16:05 — seqs 20->8 on i4r

Owner ruling after the first real-world run on the newest shape (D33 ram + node P2P/ReBAR +
D18 memlock): at ~16:05 local the KV cache hit 100%, sequences/prefix entries were evicted and
decode visibly slowed. DIRECTIVE: dial i4r seqs 20 -> 8 and observe. Scout (EXPLORE §D34) is
grounding: boot receipts (ram echo / VmLck / no-m2 = the D33+D18 receipts finally on a live
run), the exact saturation mechanics (what gets ejected, restart vs degradation, evict->reload
thrash through the 16 GiB host tier), the graceful-lever menu (zero-trade repo-side first), and
the seqs-20 pin census for the wave. Catalog/M9 interaction checked by the scout. The seqs-12
sweep class closed earlier (wrap-proof) does NOT bind here: 8 is an owner capacity ruling, not
a receipt claim.

SCOUT FINDINGS (EXPLORE §D34, +458, 2026-12-05):
1. PREMISE CORRECTION: the running pod (cxq26, boot 22:03Z/15:03 local, 0 restarts) is the
   PRE-D33 shape (placement=disk echo, 110Gi) — D33 (ebd0e450c) was pushed 23:19Z, AFTER the
   boot, and ArgoCD renders only synced revisions: the ram/+12-40 s PRE-LEG had NO subject
   yet. The D18 receipts DO pass live: memlock unlimited, zero mlock2 refusals, process
   pinned 61.51 GiB, node Unevictable 61.53 GiB corroborating.
2. THE 16:05 EVENT = scheduler saturation, NOT a crash, NOT a GPU throttle:
   num_requests_preempted 0->1 at 23:05:00Z (->2 at 23:11:30Z), vllm:num_preemptions_total=3,
   preempt_forced_total=1, KV peak 0.98; ejected = 3 sequences by FULL RECOMPUTE plus
   prefix-cache entries erased with no host copy (W lines 116/57/116 entries; 602,236
   evictions since boot); zero 429s/errors/OOM/restarts; 4 client disconnects (3 at gen=0,
   prompts 64k/219k/243k, cache 0). Cards were never the bottleneck: decode_step_seconds flat
   12-15 ms while steps/s 41-45->10-18, aggregate 200-260->72-86 tok/s, queue mean 48 s, TTFT
   mean 1076 s; self-recovered by 23:25Z. P2P on at boot; TSDB has ZERO GPU telemetry (U-36).
3. seqs-8 IS RIGHT, NOT SUFFICIENT ALONE: pool 1,871,408 tok @4.11 KiB; event = 18-20 slots
   at ~93-104 k tok each = 100%; 8 slots at that mean = ~43% -> event class impossible.
   Worst case 8x262,144 = 2.10 M still ~12% overcommitted unless freed per-seq state returns
   (derived M ~8.4; boot print adjudicates; receipt bar follows env to 8).
4. GRACEFUL STRUCTURAL FIX EXISTS: --prefill-room-gate (engine) is OFF by default and has NO
   chart FORM arm — authoring it is a separate ticket pending owner ruling (admission gates on
   prefill room instead of preempting running work). Eviction path: scheduler.cpp:2680-2712 ->
   mem_iface.h:607-644 (trim->flush->evict_lru) -> preempt_back() scheduler.cpp:1764-1797.
5. LANDED as D34-WAVE (2026-12-05): shape = ENV RETIREMENT, not authored-at-8 — the suite's
   ENV_DEFAULTED/D-20 law (fallback-equal values author NO env; exercised in reverse for the
   first time) proved out via test-lane plant (392P/0F); dev deleted the 2-line pair, condensed
   the forensics bracket to an env-absence note, 8 prose sites co-moved (all seven lanes now
   seqs-8 by omission; fold leaf set {kv-cache-dtype, ngram-placement}, authored 4->3; receipt
   _DEFAULT_M 8 with 7.1<8 refusal still armed). Review R1 CHANGES_REQUESTED (2 MAJORs
   truth-site prose + date split 12-06->12-05 sweep + ENV_DEFAULTED closure clause + gauge-vs-
   total nit), R2 APPROVED: machine-proven shape (git-archive render diff = exactly the 2
   deleted lines; zero added non-comment lines in services/**; spot renders byte-identical).
   Battery 392P/0F, 521P/9S, receipt rc 0/rc 1x7, six guards rc 0, surface+M9, aislop 0/0.
   Carried: NIT-2 one-char bracket fix rides next test-lane touch; next seqs move = env line
   authored fresh by a future owner ruling; boot print (~8.4) adjudicates PROVISIONAL + PIN.

## D35 (2026-12-05): boot-lane flip + seqs 4 + generic route to long-context — owner ruling

Owner ruled after the first real workload days: (1) radiance-i4r replicas 1->0 (RESTS),
radiance-long-context 0->1 — the default-boot lane becomes the YaRN-x2 long-context lane;
the exactly-one-110+-class-boot law (D29) is PRESERVED, only the identity moves. (2) BOTH
lanes capped to 4 sessions ("on a real workload performance degrades after that"): each
AUTHORS RADIANCE_MAX_NUM_SEQS="4" (below fallback => the ENV_DEFAULTED/D-20 law requires
authoring — the D34 retirement re-authorizes upward for i4r as era record); fleet seqs no
longer uniform: [2026-12-05 review-R1 count fix — five compose the fallback 8, these two
author 4; fleet is seven] (3) llama-swap peers.radiance (generic public id
qwen3.8-flash-next-radiance) re-points from the i4r svc to the long-context svc — the D28
mechanism holds (engine ignores model field, echo-only); the dedicated peers.radiance-i4r
stays at the i4r svc and goes endpointless while i4r rests — exactly the D28-era fn class,
symmetric, owner-accepted. Honest consequence carried to the console: with i4r at 0 the D33
ram PRE-LEG STILL has no subject — ram boots only if the owner scales i4r up manually.
LANDED as D35-WAVE (2026-12-05): render delta exactly 8 lines (5 lanes byte-identical);
review R1 CHANGES_REQUESTED (one class: fleet-count prose — fleet is SEVEN, five compose 8 /
two author 4; + receipt_gate D34-era comments + recurring :215 docstring; + D34-carried
bracket finally machine-repaired, scan bonus closed 2 unreported unclosed brackets) -> R2
APPROVED machine-verified (token-stream + opcode walks: comment-only churn; render equality).
Battery 392P/0F + 521P/9S, guards green, M9/python+bash twins moved together. Structural
upgrade: D29 boot leg re-sensed to derive boot-lane identity from spec flags (survives the
next flip); laws banked: bracket-count scan in comment-heavy batteries; rider-append
convention (close the outer bracket before opening a new one) + ~10 one-char closes ride the
next test-lane touch.

## D36 (2026-12-05, ruling; scout grounding): ngram RAM placement on long-context too

Owner ruling: extend RADIANCE_NGRAM_PLACEMENT=ram to radiance-long-context — the lane that
actually BOOTES (D35), making it the fleet's first-ever ram boot. Expected shape from the
D32 arithmetic (near-identical lanes: same pack, pool, tier, seqs-4): env ram + band pair
110->120 + guaranteedMemoryGi mirror, 120 MANDATORY by the >=4 GiB PIN law (ram-era anon
~111). Scout (EXPLORE §D36) grounds: (1) does 524288 ctx change any POD-RAM/gate face
(slot charging ctx-blind? any per-token host state?); (2) fresh node MemAvailable + whether
D35 is synced (live lc pod = first receipts); (3) 120+40 co-boot still schedulable; (4) the
lc ram boot list (first ram echo) + rope/PLE interaction; (5) test-authority handoff
(LONGCTX_MEMORY, D10, resting witness, receipt lane-table, relocation TABLE cell, roster/
NOTES band cells, FLASH_PAIR_LAW fn-lc ngram leaf 5->6 + refusal-class shift, any text
pricing only ONE ram lane).

SCOUT FINDINGS (EXPLORE §D36, +358): (1) AT SEQS-4 THE 120 BAND IS NOT MANDATORY — lc ram
prints-pinned ~93.8 GiB (pool 25.19 + tier 16.00 + store 4.40 [40 slots: keeps 9 @524288,
per-seq 10 — the D35 console 9/36 line was WRONG, corrected] + staging 0.50 + table 47.68);
PIN slack 16.2 GiB AT 110; break-evens 110->~15 seqs, 120->~24 (the seqs-20-era ~111 figure
reproduces from the same formula — cross-check). OWNER CHOICE D36-A (band 120: symmetry with
resting i4r + seqs headroom) vs D36-B (band 110: arithmetic-minimal). 524288 moves NO pod-
RAM gate face (slot charge ctx-blind; KV VRAM-only; --kv-resident absent). (2) DEPLOY-ORDER
TRAP U-39: guest MemAvailable 83.65 NOW (i4r still draining pre-D33 pod — D35 NOT synced;
lc has NEVER booted); gate demand 94.3 -> booting lc-ram while i4r still holds RAM = one
CrashLoop cycle on the public-id lane; owner leg: scale i4r down FIRST, confirm MemAvailable
>~100, then sync/boot. Lane-less peak today 128 -> passes post-drain. (3) TWO RAM LANES CAN
NEVER CO-BOOT: ram=DIR table sharing is RAD_E_INVAL for this host-gather pack (no sharing
mechanism), and 2x94.3 > guest — exactly-one-boot law now also a HARD ram constraint; law
recorded. (4) CO-BOOT LAW CORRECTION (honest): the epoch-B rider "120+40=160 <= ~171"
OMITTED the co-tenant term every other row carries: 120+40+22.60 = 182.60 > allocatable
172.65 -> NOT schedulable; rider corrected in-wave. (5) U-35 RE-FLAG (observation, owner's
call stands unless contradicted): pve-gpu still prints 92.13 total / 55.57 available — a
~94 GiB pinned-unevictable lane is NOT KSM-shrinkable (unique model weights); if the host
print is real rather than a container-scoped exporter view, the boot risks host pressure.
(6) U-40: fn<->lc pair plant-axis moves (ngram joins value_leaves making authored 5->6);
axis choice is the test lane's with candidates in §D36.

OWNER CHOICE RESOLVED: **D36-A — band 120 Gi** (symmetry with the resting i4r lane + seqs
headroom to ~24). Wave shape: lc env ram + pair 110->120 + guaranteedMemoryGi mirror; host
pool/tier untouched; co-boot corrections + boot-order (U-39) ride as dated riders; two-ram-
lane co-boot recorded as HARD engine constraint.
LANDED as D36-WAVE (2026-12-05, APPROVED round 1 — machine-proven: render delta = exactly
the lc lane, six siblings byte-identical; battery 392P/0F + 521P/9S, receipt rc 0/rc 1x7,
six guards rc 0, cf160-pointers rc 1 base-verified PRE-EXISTING, surface+M9, aislop 0/0):
env ram + pair 120 + mirror; co-boot law corrected at EIGHT sites (grep-the-phrase law
banked); console six-point RAM boot rider (keeps 9/10-per-seq/40 slots); pair-law fn-lc
authored 6 with plant axis re-forged to HOST_POOL_MIB=43000 (U-40, §D36 rationale); AC7
pass-on-stale leg repaired to derived EXACTLY-7 census; teeth incl. one-sided-band import
death. Non-blocking carries: console swap-cell class wording + 7 pre-existing unclosed
riders ride next test-lane touch. First ram boot = owner legs U-39 (drain i4r first,
MemAvailable >~100) + six-point PRE-LEG read.

## Owner batched round — dispositions (2026-11-30)

- 2026-11-30 human **Q1 (catalog ladder) — RULED, recommendation adopted VERBATIM**: the
  sixth trio is 4 / 0 / 0 for `radiance-long-context`, carried by a dated NAMED amendment
  (one named lane may ship `default == low == 0`) plus two named `ACCEPTED_LOW_TIES` pairs
  (`qwen3.8-27b-radiance`↔long-context, `qwen3.8-27b-radiance-i4r`↔long-context). The other
  five trios keep their rungs untouched; negative rungs, two-row lanes and fleet re-ranking
  stay rejected. D11 is APPROVED; C03's catalog trio + M9 re-freeze are ungated. The
  amendment must land as a NAMED exception list with its teeth intact (a planted second
  non-strict lane still reddens) — a named exception, not a weakened law.
- 2026-11-30 human **Q2 (memlock) — NOT RULED; a SECOND RESEARCH ROUND is ordered and
  running** on kernel caps-vs-rlimit semantics, whether the v2.4.1 "could not be locked
  against swap" warning is unconditional in source, whether the live pin actually succeeded,
  and the k3s expression path. **C05 is HELD** (kept, not deleted; its witnesses + decision
  record stand as the DRAFT shape) and D6 reads PENDING. C01–C04 are unaffected and do not
  wait on it. This is the ONLY gate left before `plan_status: approved`.

- 2026-11-30 human **SCOPE CHANGE (mid-planning), supersedes the one-lane shape**: "I noticed
  you've combined i4r and rope 2. I actually wanted an -i4r and a separate -long-context (with
  i4r)." The run lands `gpu-radiance-i4r` (kv i4r, NATIVE 262144, no rope env) AND
  `gpu-radiance-long-context` (kv i4r, `yarn:2`, 524288), both resting, both TP2/r9700, both on
  the byte-identical pack. Encoded as D12 (re-chunking + the authority-move map), D13 (no
  shortfall band for the new lane — the boot print and `test_i4r_acceptance.py`'s strict-exceed
  arm adjudicate) and D14 (the second trio's rungs are forced but unowned → NEEDS_INFO-3). Every
  earlier ruling stands verbatim: the 4/0/0 long-context trio, the quoted `yarn:2`, the optional
  channel with the five-line `:?` set, fn untouched, C06 HELD.
- 2026-11-30 plan **NEEDS_INFO-3 OPENED** by that scope change (see D14): the second appended
  trio needs the owner to extend the named amendment to a second lane. Recommended 3 / 0 / 0 for
  `radiance-i4r`. It gates ONLY C04's catalog tasks; C01–C03 and C05 do not wait.

## Deferred
- Owner legs per D8 (the node drop-in, the Argo diff, the device-plugin object, the
  W7900 advertisement, the receipt-block run) — no agent may execute them.
- U-1…U-5 boot-print adjudicators (the plan's receipt table) — the Deployment stage owes
  them; nothing in C01–C05 asserts a figure they have not printed.
- The `tests/pipeline-models/surface.sh` M8[C05] parked arm (run-0 STATE `deferred[]`) and
  the two other pre-existing reds — quoted at final review, never "fixed" here.
- Whether the YaRN-scaled lane and the unscaled fn lane SHARE an engine-side tune/prefix
  store (`rope_identity()` folds rope keys into the fingerprint — RESEARCH §5, confidence
  5/10). The chart ships no `RADIANCE_HOME`/`memory.disk-tier` knob (verified: no hit in
  `charts/radiance` or the gpu values), so this is a boot-print question (U-5), not a plan
  act.

## Landing — PR #157 opened and main-synced (2026-12-05; owner in-session ruling: "No, you create it")

- PR #157 opened 2026-12-06T05:24Z UTC via the Forgejo API with the stored
  dev@spencerslab.com git credential (git credential fill; the token never printed):
  https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/157
- The PR opened mergeable=false: main had meanwhile absorbed this run's D26–D29 waves
  through parallel copies (11883b389/d04374675/7e718aba0, landed 12-03/12-04) —
  machine-proven byte-identical to our own tree at 70e35f99c (residual drift: two CI
  Chart.yaml calendar bumps + main's coder 2.39.5 pin line). Resolved by merge
  de12d3006 (origin/main 12be69721 into the ticket branch): ours at every cf-161
  conflict, main's coder pin kept. No rebase, no force — the pushed history was never
  rewritten and main was never touched.
- 20b38adc3 (chore): rulesync generate restored the `name: agent-dev-pr` line that
  main's a5c16116c dropped from the generated twin — surface.sh M6 was red ON MAIN
  itself (17/18 twins carry the line; the generator adds exactly one back). Quoted so
  the next M6 runner does not re-diagnose it.
- Post-sync battery: radiance 392P/0F; llama-swap 521P/9S; receipt rc 0 / designed
  rc 1; six guards rc 0; surface 9-ok + M6 + M9 rc 0; aislop ci --changes 0 errors /
  0 warnings across all 163 PR files. mergeable: true — merge and the U-39 sync order
  (drain i4r first) stay OWNER-owned.

## D37 (2026-12-06) — KV premise check answered; running-session cap 4→3; model routing moves

- Owner asked whether the long-context lane was left on i8 instead of i4r. Premise
  corrected in-band, no change owed: the lane has authored RADIANCE_KV_CACHE_DTYPE=i4r
  since C04 (services/gpu/prod/values.yaml:3605; the lane header :3593-3604 names it
  one of the lane's FOUR authored serving differences — "the class that makes the
  doubled window affordable at all"). The i8 lanes are fn / q27 / flash-TP1 / 27b-TP2.
  Consequence restated for the sync: after it, the public id is served by the i4r-KV
  YaRN-x2 lane — the D35 boot-lane flip already ruled that, and the roster's published
  i4r acceptance posture rides the lane.
- Owner ruling: RADIANCE_MAX_NUM_SEQS 4 -> 3 on BOTH capped lanes (radiance-i4r,
  radiance-long-context; fleet seqs: five composing 8, two authoring 3). Fallback
  stays 8; 3 < 8 so the env stays authored (ENV_DEFAULTED/D-20); the receipt bars
  follow the env (D-16 per-lane law, bar 3); the boot print adjudicates (~3.x print
  expected against bar 3 — print, not comment, is the authority).
- Owner ruling: all subagent work routes to gpu-ai/qwen3.8-flash-next-radiance-long-context
  (the lane this session itself runs on), superseding D23's i4r routing until re-ruled.
- D37 addendum (coord ruling on owner-pushed continue, 2026-12-06): the M-floor fork was
  presented to the owner as a UI choice (floor follows 3 | floor stays 4); the owner replied
  twice with continue/resume instructions without selecting. Coord decides floor-FOLLOWS-3:
  the floor-4 was the named shortfall acceptance for the bar-8 era, and "floor stays 4" would
  make the owner's own cap-3 ruling refuse the lane's own expected print (M ~3.x) — the cap
  ruling supersedes the shortfall acceptance by construction. One consistent law stands: the
  bar follows the env (D-16), the print adjudicates. Floor-4 is annotated as a dated era
  record, never erased. An owner word overrides this and the flip is one fixture-leg law.

## D38 (2026-12-06) — owner ruling: RAM for 10 offloaded sessions (KV-thrash fix)

- Owner field read (lc lane serving live, D37 caps in effect): the cap of 3 is CORRECT and
  working, but with ~8 sessions queued behind it the lane thrashes on KV-cache use and runs
  prefill HARD — the D34 saturation family (evicted sessions return to full-recompute prefill,
  EXPLORE §D34 mechanism). Ruling: increase system RAM so the lane supports 10 OFFLOADED
  sessions, and configure it as such. The cap of 3 does NOT move.
- Interpretation to resolve by grounding (scout, EXPLORE §D38): what "offloaded session" maps
  to in the 2.4.x radiance engine — session/checkpoint-slot parking in host RAM (the boot
  "keeps N" line and the ~8.9 GiB checkpoint-slot line), the host-pool tier, or a session
  store knob in the 12-key optional authorable set (§D34 census); and whether 10 means TOTAL
  (3 running + 7 parked) or 10 PARKED on top of 3 — the RAM math differs, price both.
- Node-fit ceiling to verify honestly: guest allocatable 172.65 GiB, co-tenants 22.60, PLE
  pin 47.68, current band 120Gi (D36-A), RAM-placement gate demand 94.3 class; observed real
  prompts run 285-502k tokens, so worst-case-per-session arithmetic (RESEARCH ~64 KiB/token
  family figure, i4r-class ratio) may bound below 10 — if it does, the wave ships the honest
  ceiling with ranked options, never a config that boot-refuses (the D32/D33 law: annotate
  physics, never ship inert levers).
- Live state at ruling: i4r drained 0/0, long-context SERVING (fleet + all agents run on it),
  zero restarts, boot banner rotated (printed M / keeps unread — headroom print owed next boot).

## D38 DECIDED (2026-12-06, owner answers to the batched round after EXPLORE §D38)

- **Option O2 RULED**: radiance-long-context RADIANCE_PREFIX_CACHE_MIB 16384 -> 30720 — ONE
  value byte (services/gpu/prod/values.yaml ≈:3746), band 120Gi UNTOUCHED, seqs cap 3
  UNTOUCHED, fn and radiance-i4r tiers STAY 16384 (O2-alt trio-symmetric declined; O1 minimum
  and O3 worst-case declined). Demand math: 77.87 + 30.72 fits the 120Gi cgroup with the live
  printed pin 88.19 / PIN slack 31.8; parkable tokens ~2.04M -> ~3.8M (tier print 16.00 ->
  ~28.00 GiB), covering 10 sessions at full 524k windows (28.8 GiB worst) and 10-parked-plus-3
  at realistic contexts. The ONLY authorable parking knob; the ~64 KiB/token figure is the
  q27 family (flash parks at 8.2275 KiB/token print-exact — corrected in §D38, roster :73).
- **U-42 RULED: accept tail-recompute** beyond the park ceiling; the checkpoint store stays
  engine-auto (30 slots, far above the 10); the --checkpoint-slots FORM arm (O4) is NOT
  commissioned; the banked D34 prefill-room-gate ticket stays unfiled.
- **U-41 (O3-only pre-sync read) NOT NEEDED** by this option row.
- Boot-read note: the owed Step-0 six-point read was COMPLETED during the scout (log tail
  survived): M 3.0 POOL_OK at bar, keeps 9 / 10 per seq / 30 slots, ram copy 47.68 GiB in
  21.4 s, memlock unlimited, Unevictable 88.21 — D37 live shape confirmed owner-free.
- Print-figure note (coord, DEV round): 30720 MiB prints ~30.00 GiB nominal (MiB/1024); the
  ruling's "~28.00" is the conservative prose figure. Riders carry both honestly; the boot
  print adjudicates, and the post-sync `I kv tiers:` line (tier GiB / entries / parkable
  tokens) is this row's receipt.

## D39 (2026-12-07) — W7900 passthrough debug session; image bump; q27 band

- Hardware timeline (coord-run debug, owner-executed legs, all dates 2026-12-07):
  (1) XFX R9700 (host `83:00.0`) enumerated but ASIC-dead after the owner's work window —
  guest probe died `discovery failed: -2`, bare-metal host probe `failed to read discovery
  info from memory, vram size read: 0` — config-space alive, MMIO dead; FIXED by full power
  drain (+ reseat); pool back to `amd.com/gpu-r9700: 2`, long-context lane re-Running.
  (2) W7900 (`86:00.0`) had NEVER been in the VM in >=7 days (host `amdgpu` owned it every
  boot; the C04 `7448/00` pair-ASSUMED row had never received its verification print).
  Attaching it made VM 118 refuse to boot — OVMF GOP option-ROM execution hang; FIXED by
  `qm set 118 --hostpci2 0000:86:00.0,pcie=1,rombar=0`. Then in-guest `PSP create ring
  failed` / `psp reg (0x16080) wait timed out` survived driver-bound handoffs; FIXED only by
  a FULL 12V power drain with vfio-first binding (host never touches the card:
  `/etc/modprobe.d/vfio-w7900.conf`, ids=1002:7448,1002:ab30 + softdep + initramfs rebuild).
  After that boot: `card2` alive in-guest and the node advertises **`amd.com/gpu-w7900: 1`** —
  THE C04 VERIFICATION RECEIPT, U-44 CLOSED.
  (3) Residual owner firmware item (filed U-51): in-guest the W7900 shows `WARN small-bar`
  (256 MiB of 47.98 GiB VRAM visible; engine keeps kernel args pinned host-side, dispatch
  penalty). Routes: OVMF ReBAR (efitype 4m + current ovmf pkg) / host BIOS Above-4G+ReBAR.
- Engine law recorded (drain family): AMD passthrough cards that change driver ownership
  (host amdgpu <-> vfio) need a full 12V-off cycle before the new owner's PSP/ASIC init is
  trustworthy; `discovery -2` and `PSP ring timeout` are both members of one latch class.
- Owner ruling A (option a): radiance image bump **2.4.1 -> 2.6.0** fleet-wide. Trigger: q27
  first-ever boot failed `shape this kernel does not serve` — `dflash.blk.*` weights stored
  2-plane, host kernels (`avx_gemm_nt_q`) have no join layout (`abi/rad_planes.h`). RESEARCH
  round 6: 2.5.0 shipped libgeneric plane kernels + gfx11 coherence fixes + Qwen4 arch;
  2.6.0 (2026-12-05, tag 63965a4e, = Docker `latest`) is the hard floor for the
  qwen4-35b-a3b-iqr-v4 pack. The 2.6.0 q27 boot print adjudicates U-43 (load succeeds = no
  TP1 re-export needed; same failure = file layout is TP2-only, route b returns).
- Owner ruling B: q27 memory band **20Gi** ("Do 20GB", 2026-12-07). Live pod had run request
  10Gi / limit 40Gi (Burstable, manual); repo pair was 40Gi. Chart semantics (atomic pair vs
  request/limit split) decided by the dev lane; no chart redesign in scope.
- D40 scope ruled by owner answers (2026-12-07 batched round): the EIGHTH radiance release
  serves **Qwen4-35B-A3B** (MoE 35B/3B active, native 1M ctx — RESEARCH R6 corrections:
  bandwidth ceilings ~10x the dense-model assumption; W7900 is 864 GB/s, R9700 640) on the
  W7900 pool: quant **iq4r-v4** (DFlash2 in-pack), context **native 1M** (U-47 ruled toward
  the full window — the KV-streaming FORM question lands in the batched D40 plan round),
  **ROUTED IN THE CATALOG** — owner: "I'd like it in the catalog, out of there is where I do
  my testing"; the UNROUTED-first default is REJECTED, the M9 ladder re-rank (arithmetically
  full; slot proposal = weakest parked lane's rungs, D40 plan round) is in scope.
- Subagent routing (2026-12-07, owner instruction): all subagent work uses
  openrouter/qwen/qwen3.8-flash while this window's endpoint churn stands — supersedes D37's
  gpu-ai/lane routing for DISPATCHED subagents (the fleet itself still serves on the
  long-context lane; this is a dispatch-path ruling, not a fleet one).
  **[2026-12-08 owner instruction, dated annotation: RETIRED — 'go back to using the local
  long-context radiance model'. Dispatch routing from 2026-12-08 onward returns to
  gpu-ai/qwen3.8-flash-next-radiance-long-context per D37. The openrouter era above stays
  as the dated record of 2026-12-07/08 dispatches.]**
- D39 SCOPE AMENDMENT (owner, 2026-12-07, batched answer after DEV round 1): ruling B
  covers ALL THREE 27B lanes — q27-tp2 and q27-i4r take the same requests 20Gi / limits
  40Gi split (each rests at 0 replicas today; the trio then shares one Burstable band law;
  q27 landed by DEV round 1, the pair rides a scope-amendment micro-lane AFTER the TEST
  re-pin completes on the as-dispatched q27-alone bytes, then one REVIEW covers the whole
  wave). Rejected-by-implication: keeping the resting pair at Guaranteed 40/40 while the
  serving twin is Burstable 20/40 — the trio's ledger reads better as one law.

## D40 (2026-12-08) — owner batched round: q435 lane RULED; q27 fix = straight to O2

- U-43 CLOSED NEGATIVE at live read (scout pods_log: q27 on 2.6.0 still dies 'shape this
  kernel does not serve'; ROUND 7 proved the w4nla8h table-codebook has no join layout on
  ANY host or device kernel — the file is unservable on TP1 anywhere, no re-export
  published). **q27 fix = O2 directly (owner, no staged O1)**: pack swap to
  `qwen3.8-27b-iq8r-v4.rad` (29,618,270,208 B, lfs 474cb9fc...0edf04d — ROUND 7/8
  verified) — the v4 recipe merges the drafter as OCP-MXFP4, the channel ROUND 8 proved
  PRESENT in libr3d at v2.6.0. Wave D41.
- **D40 = q435 lane LANDS AT SCALE 1 (owner explicit)**: replicas 1 from the first sync —
  the resting-lane law yields to the owner's boot-now ruling; q435 claims the w7900 pool
  and q27 must be at 0 (repo already says 0 — the sync self-heals the owner's manual
  crash-looping scale; that IS the card hand-off).
- Naming/window RULED: key `radiance-q435`, Application `gpu-radiance-q435`, served id
  `qwen4-35b-radiance`, trio modelID==served-id, `RADIANCE_MAX_MODEL_LEN "1048576"`
  (native 1M, no rope; Q6: ~1.9 full windows fit the ~23.2 GiB VRAM slack).
- seqs RULED 8 = FLEET FALLBACK, therefore NOT AUTHORED (ENV_DEFAULTED/D-20 law — the
  lane simply omits the key; owner rationale: real windows well below 1M). Catalog RULED:
  named 2/0/0 append (ladder option O1, D18/Q1 named-exception precedent, no landed row
  moves).
- Host model per ROUND 8: PLE 19.07 GiB streams via the bounded O_DIRECT 64 MiB row cache
  — NO host-RSS term; ngram-placement stays disk. Requests/limits pair + PREFIX_CACHE_MIB
  parking ride the owner's open #5 (menu: tier 16384 fits today at requests 24Gi/limits
  40Gi; 32768+ needs a VM RAM bump — host-side owner leg; boot print adjudicates).
- First-boot receipts owed (ROUND 8 residuals, boot-gated): gfx11 QSA gqa-8/four-token-
  page rows (U-45/U-54 — the ONLY open kernel item; GEMM/MXFP4 rows proven present) and
  the kv-tiers print. Fetch = 43.5 GB one-time init download (marker-skip law).

## D40 boot receipt (2026-12-08, ROUND 9): q435 CANNOT boot on the W7900 at 2.6.0 — U-45/U-54/U-46 CLOSED

- Live receipt (EXPLORE §D40 addendum, verbatim): W7900 Healthy/rank 0, fetch+hash gate PASSED, engine
  dies in ~1s at declare. Stopper 1: RADIANCE_NUM_SPECULATIVE_TOKENS "2" is arithmetically illegal —
  DFlash2 needs block=drafts+1 power of two (legal: 0/1/3/7; trained 8; fleet df2 lanes author 3).
  U-46 ANSWERED: the correct byte is "3"; "2" was never representable (round 8's "EXPECTED to boot"
  revoked). Stopper 2 (decisive): 81 TRUNK op forms (40x2 MoE trellis moe_gemm_iqr/i8a8h + gated-attn
  decode) have NO kernel on gfx1100 or host; engine_bringup refuses startup on device holes. The
  published image bundles gfx1201/gfx12-generic/gfx11-generic/gfx1151 — NO gfx1100 target;
  R3D_EXPERT_IQR not set for gfx1100; QSA bs4 attention row lives in libhalo (^gfx115) only; no host
  i8a8h/trellis rows, no QSA off-switch, no server.kernels arm. P(boot on W7900, any bytes, 2.6.0)
  <= 5%; spec fix alone ~= 0%. U-45/U-54 CLOSED NEGATIVE for gfx1100 (kernel scope, not geometry).
- small-bar WARN (U-51) present again, still non-fatal. Upstream main = 2.6.0 + docs only: NOTHING in
  flight for gfx1100 rows (U-58 watch). Options table R9: O0 park (replicas 1->0 + Q435_REPLICAS pin,
  RECOMMENDED + O6 upstream ask) | O1 spec 3 only (~0%) | O2 receipt boot then park | O3 spec 0 (0%) |
  O4 block-size byte DOES NOT EXIST | O5 R9700 TP2 (boots, but evicts radiance-long-context = the
  fleet serving lane AND this run's dispatch model) | O6 upstream gfx1100 bundling + libhalo->libr3d
  bs4 port, indefinite. Owner decision pending (park vs receipt-boot vs displace).

## D42 (2026-12-08) — owner ruling O2: spec 3 + park

- **Two bytes on the q435 lane, one wave (owner ruling O2, 'receipt boot, then park',
  2026-12-08).** `services/gpu/prod/values.yaml` q435 subtree:
  `RADIANCE_NUM_SPECULATIVE_TOKENS` "2" -> "3" AND `replicas` 1 -> 0. The correct spec
  byte ships regardless of the park. DFlash2's query block is `drafts + 1` and must be a
  power of two — the convolution masks a row's position with `block_size - 1`, so any
  other value convolves one sequence's block into the next (radiance 2.6.0
  `arch/qwen4exp_fp8.cpp:401,417-427`, RESEARCH ROUND 9 [S50]) — so the legal depths are
  `2^k - 1` = {0, 1, 3, 7} and "2" was never representable on a `…-df2` pack. 3 is this
  pack card's own serve example, the fleet-uniform byte (fn / flash-tp1 / i4r /
  long-context all author 3), and it dodges the 256E MoE fan-out and the M=8 tile
  boundary that the trained block 8 (7 drafts) pays; 7 is the only legal alternative and
  the pack card declines it for that reason. U-46 ANSWERED: the byte drives the DFlash2
  head (which replaces the checkpoint's serial MTP head), and the `QWEN4-35B.md` "set 2"
  sentence that sourced the 2 measures that MTP head, whose depth carries no block law.
- **The park, and the U-numbers it closes.** The receipt boot ran and printed the
  refusal: W7900 Healthy at rank 0, the 40.52 GiB fetch and its hash gate passed, the
  engine stopped ~1 s into `declare`. 81 TRUNK op forms — the per-layer routed-expert
  `moe_gemm_q` pair on 3-plane trellis `i8a8h`, plus the `attn_paged_gate_had_quant`
  decode row — resolve to no kernel on gfx1100 and none on the host, and
  `core/engine_bringup.cpp:1896-1931` refuses startup on a device hole rather than serve
  a request that would fail at issue. The published image bundles gfx1201,
  gfx12-generic, gfx11-generic and gfx1151 and NO gfx1100 target, so the `gfx1100`-gated
  libr3d IQR expert rows are out of the shipped `libr3d.so`; every libr3d attention row
  pins `block_size 16` against this model's QSA 4 (the bs4 rows live in libhalo,
  `^gfx115`); libavx and libref carry no trellis or gated-attention row, and the chart's
  serve FORM has no `server.kernels` arm. P(boot on the W7900, any byte set, 2.6.0)
  <= 5 %; the spec fix alone is ~0 %. U-45 / U-54 CLOSED NEGATIVE for gfx1100 (kernel
  scope, not geometry); U-51's small-bar WARN repeats and stays non-fatal; U-58 is the
  upstream watch — an image with the gfx1100 chip target and a libhalo→libr3d bs4
  attention port, indefinite. The lane parks at replicas 0 with its pack STAGED on the
  face (the fetch marker-skip law means a future scale-up downloads nothing) and its
  catalog trio and peers hop still ROUTED, so the id answers the loud 502 until an owner
  scales it up; the w7900 one-card alternation law is untouched. Fleet boot census after
  the park: ONE release boots by default again (radiance-long-context, the one
  110+-class boot) and SEVEN of EIGHT rest at 0. D40's 'first LANDING COMMIT carries
  replicas 1' rider stays as dated history — it happened, the boot print is what closed
  it — and this park is its sequel, not a correction of it.

## D43 (2026-12-08) — owner: q27 regular drops to the v4 i4r rung

- **Owner request 2026-12-08, 'drop the 27b regular model to i4r', executed on the
  `radiance-q27` lane alone.** The pack re-read first (the D40/D42 law: bytes before
  prose): `StillDeadcode/qwen3.8-27b-iqr-v4` publishes a 15-file `.rad` ladder whose
  4-bit band is a THREE-rung sub-ladder, so the word 'i4r' names a band, not a file —
  `qwen3.8-27b-iq4r-s-v4.rad` 16,512,413,696 B (4.142 bpw / KL 0.00643 / top-1
  97.12 %), `qwen3.8-27b-iq4r-v4.rad` 17,626,689,536 B (4.473 / 0.00444 / 97.69 %),
  `qwen3.8-27b-iq4r-l-v4.rad` 18,700,496,896 B (4.793 / 0.00297 / 98.07 %), each with
  its own lfs oid. The wave's decision rule (one unambiguous match proceeds, several
  stop for the owner) therefore fired; asked in-session, the owner chose the band's
  LARGE rung: **`qwen3.8-27b-iq4r-l-v4.rad`, lfs sha256
  `d57d1428218e20a4cd578c3e286f30a2e566e589c832bf5004f49e164cb48ae4`** — not the
  plain rung the card's own `--tp 1` serve example names and this run recommended.
  The same shape sits on the q435 card, and there the fleet took the plain rung;
  here the owner overrode the precedent, so the rung word may never be re-derived
  from a band name again.
- **The four bytes** (`services/gpu/prod/values.yaml`, `radiance-q27:` subtree):
  `modelPath`, env `RADIANCE_MODEL_PATH`, `radianceFetch.url`, `radianceFetch.lfsSha`
  all move to that file (the fetch block carries no size scalar — the FORM's
  verification envelope is sha-only, so three paths and one sha are the whole byte
  set). Weights 27.58 → 17.42 GiB: 29,618,270,208 / 1,073,741,824 = 27.58,
  18,700,496,896 / 1,073,741,824 = 17.42, and the difference
  10,917,773,312 / 1,073,741,824 = 10.17 GiB back on the shared claim. The lane
  parks at replicas 0, so the cost is one 17.42 GiB fetch at the next owner
  scale-up, then the `$LFS_SHA`-keyed marker skips it.
- **Why.** The owner's testing posture: this lane is the next hand-scale boot on the
  W7900, and at the unchanged 262144 window the iq8r rung priced 27.58 + ~16.0
  ≈ 43.58 GiB against the card's ~44.7 usable — the borderline the C04 rider
  recorded. The ruled rung prices 17.42 + ~16.0 = 33.42 and leaves ~11.3 GiB of
  face. The trade is quality for headroom, priced by the card's own private-split
  ladder (4.793 bpw / KL 0.00297 / top-1 98.07 % against iq8r-v4's 8.040 / 0.00046
  / 99.22 %); no throughput or capacity gain is claimed — the zero-W7900-perf-data
  law (RESEARCH §6, 2/10) is untouched and the boot print still adjudicates.
- **Drafter channel unchanged.** Every rung of this card merges the
  `z-lab/Qwen3.8-27B-DFlash2` block-diffusion drafter, and the card states its
  channel verbatim: 'Its linears are OCP-MXFP4; its vocabulary head is 2-bit codes,
  and the engine rescores their top 32 candidates against the model's own head' —
  the encoding ROUND 8 proved has a device row on this card. So the drafter stays
  ON and no `RADIANCE_NUM_SPECULATIVE_TOKENS` byte is authored (the flag does not
  own an in-pack drafter, §R19-Q5). The card's `--kv-cache-dtype fp8` serve byte is
  NOT copied: fp8 is refused for both shipped families (chart KV dtype law).
- **Stays untouched, proven by the render and not by intent:** kv `i8`, ctx
  `262144`, the 20Gi request / 40Gi limit Burstable band, the `amd.com/gpu-w7900`
  1/1 claim pair, cpu 8, `replicas 0`, served id `qwen3.8-27b-radiance`, its
  catalog trio 8/4/0, the llama-swap peers hop plus its evidence file, and the
  chart-default render. `radiance-q27-tp2` and `radiance-q27-i4r` keep their
  retired `iq8r-dflash` pack bytes — the trio move and U-53's same-file TP2 A/B
  remain owner-owned (owner-optional, as D40 left them). The superseded iq8r-v4
  file stays on the shared llama-swap claim serving no lane until the owner's U-3
  df-check deletes it; the face census rider sits at the q435 lane's block.
- **Receipts.** `pytest charts/radiance/tests -q` 418 passed (no param-count
  shift); `pytest charts/llama-swap/tests -q` 521 passed / 9 skipped, which is the
  proof the llama-swap side needed no move (the serve id did not change); the eight
  CI guards rc 0, `surface.sh` 9 ok + M9 ok, `receipt_gate --commands` rc 0 and
  `--gate` rc 1 on its eight designed absences; of the eight CI-shape lane renders
  exactly one moved (q27) and seven are byte-identical to their HEAD renders.

## D44 (2026-12-08) — owner ruling: fleet image 2.7.0 (gfx1100 kernel close)

- **Owner ruling 2026-12-08 (DECISIONS '## ROUND 10 verdict' + RESEARCH ROUND 10):
  bump the radiance fleet image 2.6.0 -> 2.7.0 so the parked q435 lane can boot.**
  2.7.0 closes BOTH gfx1100 kernel gaps that gated the q435 (qwen4-35b-a3b) boot at
  2.6.0 — (a) the trellis MoE row `moe_gemm_iqr`, behind `#ifdef R3D_EXPERT_IQR`
  compiled only when `gfx1100` rode `R3D_GPU_TARGETS` (the gate now removed / the
  target bundled for gfx1100), and (b) the `gqa8/bs4` gated-attention row (libhalo's
  `attn_decode_ghq_h256_gqa8_bs4` page row now served on libr3d for gfx1100).
  Upstream **#989** is the same-file boot; U-58 closes at this bump.
- **STEP 0 digest truth (the D39 ledger law — both digests, verified live off the
  Docker Hub API 2026-12-08).** Token flow auth.docker.io -> `/v2/stilldeadcode/
  radiance/manifests/2.7.0` with the OCI-index + docker-list Accept pair. The two
  identities, recorded in the D39 grammar in `charts/radiance/values.yaml`:
  **amd64 IMAGE MANIFEST `sha256:f5f8d668324d6c36366ebe2a0664a303711ace06fe5e38bdeb68cceb6951a890`**
  (the pin form, `radiance:2.7.0@sha256:f5f8d66...`) and **tag INDEX
  `sha256:bb04d773ddae7dd2ad0f4d66b82f8140be32bc5331b3533747ad7cbcc28c4a14`**.
  The index digest matches the ROUND 10 quote (bb04d773). Both API reads returned
  matching `Docker-Content-Digest` headers (index GET + the amd64 manifest GET by
  its own digest); the two-digest ledger shape (manifest + index) is confirmed.
- **The bytes — single composing site + G6 coupling.** `charts/radiance/values.yaml`
  `tag: "2.6.0" -> "2.7.0"` at the one image line (the lane subtrees carry NO image
  override — one byte moves all eight releases), the digest pair swapped to the 2.7.0
  values, and a dated D44 ledger rider (the 2.6.0 pair faa9d6fd/b613c282 retired as
  CLOSED provenance, named bare-hex so it stays outside the ban-needle match). The
  D2 ledger intro stays byte-unchanged (the D39 grammar). Coupling bytes move with
  it: `Chart.yaml appVersion "2.6.0" -> "2.7.0"` (appVersion tracks the engine tag
  per `test_contract`), `services/monitoring/prod/values.yaml` radiance dashboard
  url `raw/tag/v2.6.0 -> raw/tag/v2.7.0` (v2.7.0 raw URL verified HTTP 200 upstream
  before the bump). Test authorities re-pinned to the values ledger (its mirror):
  `radiance_testlib` IMAGE_TAG/AMD64_IMAGE_MANIFEST/INDEX_DIGEST, and the 2.6.0 pair
  faa9d6fd/b613c282 added to REFUSED_IMAGE_DIGESTS (the ban set grows with the tag;
  every tooth kept). `Chart.yaml version` (calendar) is NOT touched — CI credit.
- **Why (boot + cost).** The fleet bumps so the parked q435 lane can boot; the pack
  is already staged on the face so its re-boot fetches zero. The sync that carries
  the image leaf bounces all eight lanes (strategy Recreate) — including the serving
  `radiance-long-context` lane (one dispatch-502 window) — and self-heals the
  hand-scaled `radiance-q27` back to `replicas: 0`, which frees the single W7900 for
  the q435 lane (the switch law: a hand scale is re-applied over by the sync). The
  q435 re-boot itself is an owner scale act (separate from the bump), the pack already
  staged, so zero fetch. The D43 q27 iq4r-l rung (17.42 GiB) rides the same sync.
- **Receipts.** `helm lint`/`helm template charts/radiance` rc 0; the eight CI-shape
  lane renders all carry `radiance:2.7.0` and, per lane, the image line is the ONLY
  delta vs the D43 head (img-diff 2 lines = 1 removed + 1 added, other-diff 0);
  `services/gpu/prod/values.yaml` is a ZERO-DIFF file (the image is a chart-value
  leaf, not a lane byte); the GPU appset render is byte-identical to D43 and the
  monitoring appset render differs on the single dashboard-url line; `pytest
  charts/radiance/tests -q` 418 passed; `pytest charts/llama-swap/tests -q` 521 passed
  / 9 skipped; the seven radiance/gpu bash guards rc 0 (relocation reports 8 ok);
  `surface.sh` 9 ok + `M9` ok (M8[C05] the pre-existing quoted red, untouched);
  `receipt_gate --commands` rc 0 / `--gate` rc 1 on its eight designed absences;
  `npx aislop ci --changes` 0 errors / 0 warnings; bracket census net-0; the two
  `.jsonc` surfaces untouched.

## D45 (2026-12-08) — owner: spec 0, boot the lane

- **OWNER RULING 2026-12-08: "Land spec 0 — boot it".** ONE byte, on the lane that
  syncs: `services/gpu/prod/values.yaml` q435 subtree `RADIANCE_NUM_SPECULATIVE_TOKENS`
  **"3" -> "0"**, with its rider rewritten to the boot truth (the D40/D42 riders stay
  as the dated 2.6.0-era record, annotated — never edited). The derived authorities
  move with it: `radiance_testlib.Q435_NUM_SPECULATIVE_TOKENS` "3" -> "0" (the
  `q435_profile()` composed vector and every render leg read that constant), the
  lane-header + profile docstring recitations, `receipt_gate.py`'s q435 comment
  recitation, the NOTES.txt q435 row and the roster-note heading rider. Replicas stay
  0 — the repo's resting law is untouched; the boot is the owner's scale act.
- **The ENV_DEFAULTED check first (D34 law).** The chart ships NO fallback byte for
  this channel: `RADIANCE_NUM_SPECULATIVE_TOKENS` is an OPTIONAL arm
  (`charts/radiance/values.yaml` — absent-means-absent, `[ -n "${…:-}" ]`), so the
  fallback is the engine's own default and that default is drafting-on (auto depth
  from the pack), never 0. A fallback-equal retirement is therefore impossible: the
  0 has to be AUTHORED, exactly as the TTL 0 byte is authored beside it (a "0" is a
  VALUE, passes `-n` and renders). The lane keeps nine env entries; the ABSENCES
  paragraph gains nothing.
- **The gate logic (RESEARCH ROUND 12, the row table).** The stock-2.7.0 boot
  (imageID index digest `sha256:bb04d773…`, `--num-speculative-tokens 3`) printed
  `declare: 1726 ops`, resolved EVERY expert band — the MoE class ROUND 10 closed is
  boot-proven closed — and refused exactly ONE device band: `attn_paged
  head_dim=128 gqa=8 window=2048 block_size=16 kv i8 q_len=4`. That band is the
  DFlash2 DRAFTER'S OWN attention (`q_len 4` = draft block = 3 + 1; the declare is
  `dflash_decl_attn_paged`, `RAD_NOWEIGHTS`). libr3d at 2.7.0 registers **no
  (h128, gqa 8, i8) row at ANY q_len** — the row table over all 44 candidate
  `attn_paged` rows reproduces the log's six refusals in the log's order — so no
  depth keeps the drafter and boots: spec 1 → one hole, spec 3 → the observed hole,
  spec 7 → TWO bands (q_len 5 and 8, both holes, strictly worse), spec 15 → three.
  Spec 0 removes the drafter's declare entirely (`ctx->max_spec > 0` gates the tap
  parse, `m.n_taps > 0` gates `declare_dflash2`), so the op instance and the only
  hole cease to exist. The 341 host bands are accepted placement, not holes (a host
  miss is never a hole; `device_holes` skips a device miss a host kernel covers —
  this band's host stand-in is weightless, so it is the one hole).
- **Cost and the falsified rider.** Drafting off costs decode speed only, never
  output (#989 prices the drafter at 2.66 tok/step, 33.5 % accepted at depth 7).
  The D40-era sentence "Zero would NOT fix the refusal this lane hit … switching
  the drafter off removes nothing" is FALSIFIED by this boot print and is annotated
  as such in place: it measured the 2.6.0 trunk-shaped holes and is not portable
  across images.
- **U-58 RE-SCOPED, not closed.** Its gfx1100-kernel-scope leg CLOSED at the 2.7.0
  bump (all expert bands resolve), and it now reads: **the 2.7.1 tag carrying
  `attn_decode_h128_gqa8w_i8` + `attn_prefill_h128_gqa8w_i8`** (the two rows libhalo
  already ships and the #989 fork already ported into libr3d; maintainer closed #989
  with "the fix will be released with the next update"). Today nothing newer than
  v2.7.0 is published (tags, main head, Docker Hub all checked at ROUND 12).
- **Restoration pair (planned bytes, NOT authored in this wave):** the image bump to
  that 2.7.1 tag at the chart's one pin, and this lane's depth **0 -> 7**. Both move
  together; a depth move without the rows re-opens two bands, and the rows without
  the depth leave drafting at the current byte.
- **U-61 OWED at this boot** (new, boot-gated): the FIRST boot past `declare` must
  print `I model loaded` and the `kv tiers:` lines — the 40 GiB cgroup against the
  40.52 GiB pack, the ~18.53 GiB on-card split and the 16 GiB parking tier at 1M
  ctx is arithmetic source cannot settle (ROUND 12 R12.9). The absence of the
  `W declare: … resolved to nothing` line is the declare-pass proof; no load/tier
  print has ever existed for this lane.

## Ticket-doc fold (2026-12-08, wave D45) — coord-copy sections unioned in, append-only

- Placement: the two sections below are the coordinator worktree's DECISIONS content that
  `main` never carried (its copies were permission-denied at write time). Both are dated
  2026-12-08, the same day as the D43/D44/D45 sections above, so the fold law's date test
  does not put them FIRST and they append after — nothing above them is edited or deleted.
  Their home for the record: `D43-era receipts` documents the double scale-act that
  precedes the D43 ruling's commit, and `ROUND 10 verdict` is the research that triggered
  D44 (RESEARCH ROUND 10). The fold also carried RESEARCH.md (ROUND 10/11/12, byte-prefix
  verified + md5-equal to the coord copy), EXPLORE.md (the spec-3 phase-2 receipt block plus
  the 2.7.0 boot receipt block, coord bytes a strict prefix), FRICTION.md and STATE.json
  (branch already the strict superset — coord bytes a prefix / no coord-unique key, so both
  copied nothing).
## D43-era receipts (2026-12-08, owner double scale-act; scout-recovered via Loki, EXPLORE 3711-3865)

- PHASE-2 RECEIPT BANKED (q435, legal spec 3, pod 556cdc7cc-xz62b): DFlash2 guard passes, boot
  reaches sampler, refusal is 'W declare: 192 device band(s) and 343 host band(s) resolved to
  nothing' + ~76k-line per-tensor MoE-plane enumeration (the phase-1 'first 16' truncation is ABSENT
  at this phase) -> 'E startup stopped: shape this kernel does not serve'. R9's predicted 'not
  starting: ...device band(s)' wording did NOT print — the receipt replaces that prediction, cited
  as such. Enumeration is MoE-only (attn/drafter lines 0); treated as weight-band artifact, NOT
  proof the attn form resolves (R10 adjudicating from source). U-45/U-54 boot-PROVEN negative;
  host fallback ALSO absent (343 host bands). The UPSTREAM-gfx1100-q435.md phase-2 slot fills from
  the EXPLORE block at the next docs fold.
- q27 v4 BOOT RECEIPT (owner live): radiance-q27 Running on the W7900 with iq8r-v4 — loaded 29.6 s,
  47.18 GiB — U-43's v4 path boot-PROVEN; the dense family serves gfx1100. LIVE DRIFT: replicas 1
  is hand-applied, git keeps 0 (resting law); next sync self-heals unless the owner rules otherwise
  (transient OutOfSync view).
- Loki radiance ingestion WORKS (456k lines retained for a deleted pod): queries need the
  structured-metadata FIELD FILTER (pod="..."), not the label selector (pod=~ silently returns 0).
  The standing 'log pipeline dead' note is RETIRED.
- D43 wave (owner ruling, this date): q27 regular drops to the v4 i4r rung — byte-truth-first lane
  in flight.
- [2026-12-08, dated annotation] INCIDENT: after the #191 merge/sync the GPU cluster became
  unreachable from the pipeline (llama.spencerslab.com AND graphs.spencerslab.com both TCP-refuse at
  10.0.77.54; HA/searxng/wekan routes fine — scoped to the gpu cluster, not the lab). Two review
  dispatches died mid-run on ECONNREFUSED (their gpu-ai routing). OWNER DISPATCH RULING 2026-12-08:
  'use openrouter's models as local is down' — subagent launches return to
  openrouter/qwen/qwen3.8-flash until the fleet is back (the fleet down also means this session's
  own dispatch model lane is out of service). Review #191 relaunched fresh on openrouter,
  adopt-first, cluster-reads forbidden. [UPDATE same-date: fleet back ~19:19Z; owner confirmed
  local routing again; openrouter interlude closed. NOTE: fleet fan-out syncs on EVERY main push —
  hand-scales are transient across merges; git is truth.]

## ROUND 10 verdict (2026-12-08): the 35b gap CLOSED upstream mid-round — 2.7.0 is the fix (U-58 closed)

- Distance per family, source-proven at v2.6.0 vs v2.7.0: MoE trellis (80/81 forms) = ONE BUILD
  FLAG — the kernels are RDNA3 ISA (wmma_i32_16x16x16_iu8_w32, v_dot2acc_f32_f16, DPP16,
  v_permlanex16; zero gfx12-only instructions), byte-identical 2.6.0->2.7.0 while the
  gfx1100-target gate was DELETED — policy, not hardware. attn ghq gqa8/bs4 = SMALL PORT
  (page-parameter instantiation of the running gfx11 split-KV body), shipped in 2.7.0 as
  attn_decode_ghq_h256_gqa8_bs4_i8. QSA core/drafter/router/PLE: zero distance at 2.6.0.
- PUBLISHED MID-ROUND: tag 2.7.0 at 17:06:07Z, Docker Hub image 18:01:29Z — ~56 min before our own
  spec-3 receipt boot. Upstream issue #989 independently booted THIS EXACT FILE on a 7900 XTX
  (RDNA3 class) at 142.9/95.9 tok/s. The owner's 'not much' bet: RIGHT, with the mechanism
  correction that on 2.6.0 bytes the gap was ABSOLUTE for every repo byte (both phases boot-proven);
  the distance was never engineering, it was the release train.
- Consequences: U-58 CLOSED (re-opens only on a new refusal class at the bump boot).
  UPSTREAM-gfx1100-q435.md SUPERSEDED BEFORE FILING — owner leg becomes a closure/thanks comment on
  #989, not a new issue (its docs ask 4 — per-arch matrix — partially open, worth one line there).
  DIY build retired (a 2.6.0-based build would still die on the absent rows).
- U-59 = the fix wave, D39-A pattern: image 2.6.0 -> 2.7.0 (digest sha256:bb04d773... — re-verify
  at wave time) at the single composing site + digest ledger + testlib pins; then the q435 re-boot
  at spec 3 AFTER q27 is re-parked (one-card W7900 alternation). q27-v4-on-W7900 boot receipt stands
  (Q1: dense family clean on gfx1100; its ghq geometry gqa-6/bs16 has an unconditional row — the
  27b premise never touched any gap).

## D46 (2026-12-08) — owner: hc_write_read off + q435 back to 1

- **TWO OWNER RULINGS, ONE WAVE, both on the q435 lane** (`services/gpu/prod/values.yaml`,
  `radiance-q435:` subtree). (1) Author `RADIANCE_HC_WRITE_READ: "0"` — the fused
  hyper-connection pair is switched off. (2) `replicas` **0 -> 1** ("set the scale for
  q435 to 1"). Everything else in this wave is the authority those two bytes imply.
  `RESEARCH.md` ROUND 13 is the authority for the WHY; every file:line below is read
  there at tag `v2.7.0`.
- **What the spec-0 boot died on is a placement fault at LOAD, not a kernel hole.**
  Four links, each source-read: (i) `qwen4exp` folds the previous connection's write
  into the next read and at 2.7.0 declares that fused op with `mix = "bf16"` for a
  bf16-mixer pack (`arch/common/rad_block_hc.h:422-446`; 2.6.0 gated the declare on
  `!mix_e4m3`, so the op was never declared for this pack — the bump is the regression
  surface); (ii) **libr3d — the library a gfx1100/W7900 loads — registers
  `hc_write_read` only under its e4m3 geometry** (`libr3d/r3d_rows.cpp:1661-1665`
  `cHcReadE4m3` / `C_IN("mix","e4m3")`, the row at :3237-3241 is the file's only
  `hc_write_read`), while libr4d (RDNA4) carries `hc_write_read_bf16`
  (`libr4d/r4d_rows.cpp:4351`); `libavx` gained the host row in 2.7.0
  (`libavx/avx_registry.cpp:131`), so the op resolves **host-only**, and
  `rad_op_declared` only asks whether any row for the NAME survives the device filter
  — it cannot see "no row matches the declared geometry"; (iii) `resolve_sites` clears
  `device_ok_` for every operand and `pin_mapped` marks those units `Tier::Mapped /
  Site::Host` — "these bytes are never copied into a pool"
  (`core/place/planner.cpp:298-330`), and the routing is placement-PROOF
  (`mapped_unit()` `planner.h:313-315`, `pin_mapped` runs before `build_classes`/
  `assign_*` at `planner.cpp:1264-1267`, `preplaced()` at `planner.h:89-91`); (iv)
  `blk.N.ffn_hc_norm.weight` is declared F32 (`rad_block_hc.h:284-285`) and stored BF16,
  so `w.widen` is true and `weight_file_direct()` is false (`rad_core.h:266-272`) —
  and the mapped tier reads the container where the bytes lie, so
  `core/engine_bringup.cpp:4802-4812` refuses with "'…' was placed on the mapped tier …
  (widened at load)" and returns `RAD_E_STATE` ("called in the wrong phase"), exit 1,
  about a second into LOAD. Byte arithmetic corroborates: 40 layers x 2 connections x
  ~8.19 MiB ~= 0.64 GiB, and the print's mapped tier is 19.70 GiB minus the 19.07 GiB
  n-gram table = 0.63 GiB.
- **Why the authored "0" and not another lever.** Unsetting the switch runs the pair
  UNFUSED through `hc_read_bf16` + `hc_write_bf16`, both of which libr3d does register,
  so the operands keep a device site: **zero numerics change**, and ~0.64 GiB of hc
  statics moves mapped -> VRAM (the KV plane gives up the difference; an unfundable
  statics floor is a loud refusal, `core/mem/vram_budget.h:18-45`). `--placement`,
  `--host-pool-mib` and `--ngram-placement` CANNOT move a preplaced unit (rejected on
  source, ROUND 13 Q2); `RADIANCE_HC_QUANT_E4M3=1` would boot too but re-quantises the
  mixing matrices, i.e. a served-numerics change — kept as a perf A/B, not a boot byte.
  **PRECEDENT:** upstream #989's reporter runs this exact official container with
  `RADIANCE_HC_WRITE_READ=0` on a 7900 XTX (RDNA3) at **142.9 tok/s short decode and
  95.9 tok/s at 8K**, 18.53 GiB on card — their tree reaches the same state by having no
  `hc_write_read` row at all, which is why the maintainer's note reads "needs no
  `RADIANCE_HC_WRITE_READ=0` knob once #866's guard is in: the pair runs unfused".
- **The key is PROCESS ENV, not a config flag — and that is a test-contract fact.**
  The arch reads it with `getenv` (`arch/qwen4exp_fp8.cpp:321-324`), `docs/GUIDE.md:335`
  documents it as an env switch, and 2.7.0's option dump contains NO `--hc-*` name, so
  the chart's serve FORM has no arm to render and the composed `radiance.yaml` carries
  no leaf (proven by render: the q435 composed config is byte-identical to its base
  render and names no hc key; only the rendered container env grows). The lane's env
  goes NINE -> TEN entries and its ABSENCES paragraph now says the absence logic does
  NOT apply to this key: absent is the 2.7.0 default, the fused pair, the fault. The
  suite's single-source env law reddens any `RADIANCE_*` name outside the contract, so
  the wave adds the ENGINE-PROCESS-ENV class it needs: `ENV_PASSTHROUGH` (name -> value
  vocabulary, asserted disjoint from `ENV_TO_FLAG`), `LANE_ENV_PASSTHROUGH`,
  `lane_env_passthrough()`, `expected_env(profile, passthrough)`, and the new leg
  `test_c03_engine_process_env_is_env_only`. No assertion was weakened: an unknown
  `RADIANCE_*` name is still the unmapped red.
- **`replicas` 0 -> 1: the byte makes the live truth permanent and the boot is BY SYNC.**
  The running release is ALREADY hand-scaled to 1 and this Application carries no
  automated `syncPolicy`, so git at 0 was an OutOfSync trap that the next manual sync
  would have settled back down. With the byte at 1 the lane boots on the sync that
  lands this PR and **the owner owes no scale act**. This is the SECOND dated boot-now
  use of the resting-law yield (the first is D40's landing commit); D42's park stays as
  the record between them and yields to this ruling again. Fleet census after the wave:
  **TWO releases boot by default** — `radiance-long-context` (the one 110+-class boot)
  and `radiance-q435` (the dated small-class boot-now) — and **SIX of EIGHT rest at 0**.
  The W7900 alternation law is unchanged (`radiance-q27` and `radiance-flash-tp1` stay
  at 0; at most one of the three is UP; the switch law and re-applying git over a
  hand-scale both stand), and schedulability reads as before: 120 + 24 + 22.60 = 166.60
  of 172.65 allocatable, cpu 24.94 of 28 with q27 resting.
- **U-58 stays RE-OPENED, re-scoped (NOT closed).** The 2.7.1 wish-list now carries TWO
  gaps for this card: the libr3d `attn_decode`/`attn_prefill` h128-gqa8-windowed i8 rows
  (D45's re-scope) AND the libr3d `hc_write_read_bf16` row (this round's). Restoring the
  drafter and the fused pair is therefore ONE future image bump at the chart's single
  pin, moving `RADIANCE_NUM_SPECULATIVE_TOKENS` 0 -> 7 and retiring this hc byte in the
  same wave. Nothing published after `v2.7.0` as of this ruling (ROUND 13 re-read of
  commits/tags/issues: zero commits after the tag, no 2.7.1, no nightly channel).
- **U-61 receipts OWED at this boot** (carried from D45, now due): the load line
  ("`I model loaded`" / the mover+load lines), the `kv tiers:` lines, and the ready
  line. The `I host-only ops:` line must be GONE and the mapped tier must read ~19.07
  GiB (n-gram only) with VRAM statics up ~0.64 GiB — that pair of prints is this wave's
  own proof. Once they land, `receipt_gate.py --gate` starts draining its eight designed
  absences lane by lane.

## U-61 REDEEMED (2026-12-09 03:44Z): q435 SERVES — first boot ever; new defect = request loop

- #195 merged+synced; pod gpu-radiance-q435-58c9bff99b-w8hxf Running/Ready restartCount 0:
  'loaded on card(s) 0 in 92.2 s, holding 47.14 GiB'; kv tiers: host park 16.00 GiB = 1,567,504
  tokens; kv_attn full 10 layers page 40.31 KiB 2.36M tokens; serves /v1/chat/completions with
  tools+reasoning; server listening :8000. W7900 held alone; alternation law in effect (q27 parked).
  The D40->D46 arc is CLOSED boot-side: every refusal class adjudicated and fixed (planes ->
  spec-block -> MoE flag -> hc mapped-tier), U-58 remainder is 2.7.1-only (drafter depth).
- NEW DEFECT (owner: 'loops and does not exit'), scout-classified (LIVE-Q435-LOOP-2026-12-09.md):
  llama-swap (image unified-vulkan-266) fires internal probes AT ITSELF (client IP = its own pod):
  msgs=1 prompt=39 tok max_tokens=256000 chat stream; qwen4exp never reaches eos on that degenerate
  prompt (finish=abort at client deadline, gen climbs; 25 calls, ~98k tokens burned, waves up to 8
  = ALL seq slots). REAL traffic unaffected (opencode 200s; healthy sibling shape finish=tool_calls
  gen=207). Two stacked causes under R14: router-side probe config (kill-switch sought) + engine/
  model non-stop on template-less short prompts (community configs: sampling/eos/reasoning-budget).
  Owner-side candidate mitigations pending R14: hop filters.setParams max_tokens clamp vs probe
  disable. Side-gap: up{job='radiance'} zero targets (metrics leg) — rides R14 Q4.

## D47 (2026-12-09) — owner "address it": soft max_tokens clamp on the q435 hop + the R13/R14 fold

- **THE DEFECT, as R14 settled it.** q435's first boot (U-61) was healthy; what the owner saw as
  "loops and does not exit" is an INBOUND wave of degenerate one-message prompts that never stop
  generating and die on their client's deadline (`finish=abort`). R14.1 DISPROVED the router-as-caller
  guess the scout had recorded: the deployed llama-swap (v265 / `d1e743f`) originates no chat
  completion at all — its only self-issued calls are `GET checkEndpoint` and `GET /v1/models` — and
  the waves leave no access-log line and no activity row, so they enter the engine from inside the
  router pod's network namespace WITHOUT passing its request chain. Who exactly, source cannot settle:
  naming the process is an owner leg (R14.6, `ps auxww` in the pod).
- **THE BYTE**: `services/gpu/prod/values.yaml`, `peers.radiance-q435.filters.setParams` gains
  `"max_tokens?": 2048` beside the lane's own `"priority?": 0`. The `?` suffix is **set-if-undefined**
  (llama-swap #1052), so the filter writes the number only into a body that carries none. Observed
  real clients send explicit `max_tokens` (the opencode lines; the healthy sibling shape gen=207),
  so real traffic is byte-untouched; the runaway omits it and the engine answers an omission with its
  own `context/4` default — 256000 at this lane's 1M window — which is the whole reason one wave cost
  15-25k tokens. **Clamp effect: a wave now self-limits near 2,048 tokens (~40 s) instead of 15-25k
  (~108-300 s).** No engine env byte, no replicas byte, no sibling hop moves.
- **BOUNDARY (R14.5), why this was worth a byte at all.** While waves live they threaten real q435
  requests: up to 8 concurrent probes hold ALL `--max-num-seqs 8` slots (the wave's own tail printed
  `gen=0 … ttft=-`), and the hop's `responseHeader: 1800` means a queued real client waits up to 30 min.
  The long-context peer was never affected (112 clean activity rows). Post-clamp the starvation window
  is seconds, not minutes.
- **REJECTED / DEFERRED, with the reason.** `checkEndpoint: "none"` is NOT applicable — a peer is a URL,
  never probed (R14.1). Authoring `max-num-seqs > 8` is declined: 8 is the owner's ruled value and equal
  to the shipped fallback (ENV_DEFAULTED/D-20), and the clamp already bounds a wave to seconds.
  Lowering the hop's `responseHeader` is declined as a primary — it fails clients sooner and stops
  nothing. Stop-list injection and any engine byte (reasoning budget / sampling) are DEFERRED: the
  docs pass on those semantics died with the research lanes (R14.2 UNRESOLVED), and this lane does not
  author config from unverified semantics — the depth-2 lesson of this ticket.
- **OWNER LEGS THAT REMAIN** (R14.6): (1) name the caller — `kubectl -n default exec
  deploy/gpu-llama-swap -- sh -c 'ps auxww'`, then the socket table; root-cause before any further
  configure-around-mystery. (2) Optional upstream courtesy: radiance pricing an omitted `max_tokens` at
  `context/4` makes an omitting client expensive at 1M ctx — one line in the #989-adjacent thread.
- **THE FOLD (this commit's first half).** `main` had fallen behind the coordinator worktree's ticket
  record while the research lanes were dying, so RESEARCH ROUND 13/14, the U-61 receipt, the
  D43-era-receipts fleet-recovery annotation and the LIVE-Q435-LOOP scout file were unioned onto the
  branch append-only (annotate-never-rewrite; every touched file is additions-only, the single touched
  line grows from a byte-prefix of itself). R14.2-R14.7 are **coordinator synthesis of the banked
  evidence, labeled as such** — five research dispatches died silently in that window (FRICTION entry of
  the same date), and the parts docs alone could settle stay marked UNRESOLVED rather than guessed.

## D48 (2026-12-09) — owner: vendor coding sampling built into #198

- **THE RULING.** "Just build the vendor coding set into 198" — the D48 sampling wave lands **on
  the existing branch of open PR #198**, not on a fresh branch off main. The earlier D48 attempt
  that stopped on a brief demanding a new branch carrying #198 was right to stop on its own brief;
  this ruling supersedes that brief, and it is the reason this wave has no branch, no worktree and
  no PR of its own. The commit that precedes it on this branch is the RESEARCH fold of R14.8 and
  ROUND 15, the round that settled the numbers.
- **THE FOUR BYTES.** `radiance-q435` authors `RADIANCE_TEMPERATURE` "1.0", `RADIANCE_TOP_P`
  "0.95", `RADIANCE_TOP_K` "20", `RADIANCE_MIN_P` "0.0". Values are the **published thinking-mode
  numbers of the base model** `Qwen/Qwen4-35B-A3B` [S149] — the pack's own declared base
  (`StillDeadcode/qwen4-35b-a3b-iqr-v4` ships no sampler guidance at all [S148]) — rendered at the
  engine's own key spellings `temp` / `top-p` / `top-k` / `min-p` in the `models.<id>:` scope
  [S145][S151]. Thinking mode IS the coding regime here: the card publishes one set per mode,
  `reasoning_effort` defaults high, and there is no separate coding section to prefer.
- **WHY NOT A LOWER TEMP.** The instinct to cool an RL'd MoE reasoner that was seen looping is the
  wrong lever: near-greedy **feeds** repetition degeneration on this family [I:9/10], and `temp`
  at or below 0.5 sits outside the trained envelope. Independent corroboration for 1.0 on this
  exact base model: [S155].
- **FALLBACK POLICY — DOCUMENTED, NOT AUTHORED.** The card's non-thinking set (temp 0.7, top-p 0.8,
  top-k 20) becomes the fallback **only if loops appear in practice**, and its
  `presence_penalty 1.5` is replaced by `min-p: 0.05` because radiance 2.7.0 has no penalty key at
  this scope [S151]. That substitution is [I] — a community tail-trim, untested on this stack —
  which is exactly why it lives in the lane-block comment and not in the env list. Authoring an
  unresearched belt is the depth-2 lesson this ticket has already paid for once (R14.2).
- **WHAT IT DOES NOT FIX, stated plainly.** A sampler default never bounds token count: there is no
  server-side max-tokens key in 2.7.0 [S151], so the R14 runaway ceiling **stays the D47 router-side
  `max_tokens?` clamp this same PR carries**. The one model-scope knob that bounds the thinking leg
  is `reasoning-effort-budgets` (docs example `high: {min-tokens: 512, max-tokens: 8192}` [S150]);
  it is documented as the optional server belt and NOT authored now. The unidentified caller
  (R14.6 `ps auxww`) and the 2.7.1 drafter/fused-pair rows (U-58) remain owner legs untouched by
  this wave.
- **THE CHANNEL, and why the seven siblings are byte-untouched.** The four arms join the serve
  FORM's OPTIONAL class — absent-means-absent, the same law as `prefix-cache-mib` — so the chart
  ships **no sampler values** and every lane that authors nothing keeps the model card's own
  sampler, which is what seven of the eight rows do. No values in the FORM is not caution, it is
  the D43 no-lane-data law. `radiance --config <file> --check` prints each model's resolved options
  with their source and refuses unknown keys [S151], so a mis-spelled key dies before the server
  starts instead of half-applying.
- **TEST CONTRACT, mechanical only.** `ENV_OPTIONAL` gains the four channels (their flag spelling
  IS the engine key spelling), `YAML_KEY_BY_FLAG` gains the four leaves, `q435_profile()` gains the
  four leaves — it is the composed-config vector, so an authored env that composes a leaf must
  appear there or the set-equality law reads the render as unruled — and the lane's rendered env
  moves TEN -> FOURTEEN. No leg was skipped, narrowed or deleted, and no new leg was authored: the
  C03 single-source and composed-profile legs already derive the whole contract from these tables,
  so a second assertion would only restate the first. NOTES.txt and the roster note carry dated
  riders at the cells that spoke present tense about this lane's env; the roster guard's needles
  bind replicas, memory, ctx and served id, none of which moved.

## D49 (2026-12-09) — owner: fallback sampling set (vendor set looped)

- **THE OBSERVATION, as boot-era evidence.** OWNER RULING 2026-12-09: "try the fallback set —
  generation is looping almost right away". The owner's real-use turns on the booted q435 hit the
  loop almost immediately under the D48 vendor thinking-mode set (1.0 / 0.95 / 20 / 0.0), on THIS
  quantized pack. R15.3 flagged exactly this: nobody published numbers for the pack, and a quantized
  MoE CAN loop earlier than BF16 — "that is exactly what the fallback set is for". The D48 fallback
  policy said author-on-observation ("author it as env if loops show up in practice, not before");
  practice showed up.
- **THE SWAP.** `radiance-q435` now authors the documented fallback set: `RADIANCE_TEMPERATURE`
  "0.7", `RADIANCE_TOP_P` "0.8", `RADIANCE_TOP_K` "20" (unchanged), `RADIANCE_MIN_P` "0.05" — the
  base card's non-thinking numbers [S149] with `presence_penalty` 1.5 replaced by the min-p 0.05
  tail trim (the [I] substitution, still untested beyond this wave until the next real turns). The
  serve-FORM channels, the composed-config keys, the env count (FOURTEEN) and the seven sibling
  lanes all stay byte-identical in shape: only four values and their riders move.
- **LOOP-SHAPE DATA POINT for the record.** The loop appeared under temp 1.0, NOT at near-greedy —
  contrary to the community near-greedy-feeds-repetition folklore [I:9/10] that shaped D48's avoid
  band, and consistent with [S155]'s greedy-code observation being throughput-only. On this quant
  the degeneration is not temperature-band-gated; the sampler set is a shaping lever, not a cure.
- **NEXT-TIER LADDER if the belt also loops.** (a) the `reasoning-effort-budgets` channel — the
  server-side bound on the thinking leg, the only model-scope knob of that shape [S150], documented
  since ROUND 16 and still not authored; (b) the router-side `max_tokens` clamp — already in place
  (D47), so a runaway stays capped regardless; (c) the caller-naming leg (R14.6 `ps auxww`) — the
  degenerate-prompt source stays unidentified and is an owner leg.
- **VENDOR-SET KNOWLEDGE for the 2.7.1 era.** For any future base/BF16 run: the vendor thinking-mode
  set was authored here first (D48) and looped on the iq4r-v4 quant within real-use turns (D49). On
  THIS quant the shipped set is 0.7 / 0.8 / 20 / 0.05. Whether the loop is quant-induced or
  base-inherent is not settled by one data point; the 2.7.1-era owner should re-test the vendor set
  on any un-quantized reload before assuming either set.
- **TEST CONTRACT, mechanical only.** The four `Q435_*` constants move and `q435_profile()` follows
  them by derivation (D33's derive-not-pin law — no profile literal exists); no leg, needle or
  table moved, and no test count changes. NOTES.txt, the testlib header and the values rider carry
  dated riders; the D48 text stands as the landing record, annotate-never-rewrite.

## D50 (2026-12-09, WITHDRAWN by D51) — pack rung-up to iq5r-v4 executed a misread ruling

- Restored compactly on this branch (main's ledger never carried it: the wave's PR #204 closed
  UNMERGED). Full record incl. the iq2r..iq8r rung table (file GiB / est on-card / KV-left / 1M
  sessions at the 41.32 GiB envelope, iq5r = 44.26/25.19/16.13/1.31) lives on the closed branch
  `cf-161-chore-update-radiance-10` @ c956af515. What stays TRUE as knowledge: the ladder
  arithmetic; the PLE source truth (container n-gram table = fp8-E4M3 codes + one bf16 scale
  0.005126953125, 160,003,584 x 128 x 1 B = 19.074 GiB = the boot print; hard-gated RAD_E_INVAL /
  RAD_E_DTYPE against any dtype mixup; PLE is PER-TOKEN live at blk.1 feeding the residual stream
  and router logits — a legitimate loop suspect, precision-class); the #934 thread facts (RDNA3
  support out of WIP in ~days; hc_write_read bf16 row in a separate PR; maintainer blesses
  RADIANCE_HC_WRITE_READ=0 = our D46; a peer hit our exact hc_norm refusal on stock 2.7.0; i8-KV
  pain reported on RDNA3 elsewhere).

## D51 (2026-12-09) — OWNER CORRECTION: the D50 ruling was iq4r, not off-it — no main change owed

- **VERBATIM:** owner: "I don't want iq5r, I sad iq4r!" then "AH, sorry, I'm talking about iq4r
  for the KV not the weights." The D50 launch brief paraphrased 'going TO iq4r' as 'going OFF
  iq4r' — a paraphrase inverted the direction and a full three-lane wave executed it before the
  owner caught it at the PR (FRICTION 2026-12-09, paraphrase-drift law: briefs quote the owner
  verbatim, direction words intact).
- **STATE:** PR #204 closed UNMERGED after machine-proving main carries the iq4r-v4-df2 pack quad,
  zero iq5r strings, sampler 0.7 live — closing left exactly the owner-ruled state, no revert
  owed. Card comment FYDe2gr4DQCgW4wvG.

## D52 (2026-12-09) — owner: q435 KV cache i8 -> i4r (rotated 4-bit; window lever, fidelity trade BY RULING)

- **THE RULING, verbatim:** "I keep saying i4r, do i4r. i4r!" — correcting the coordinator's bf16
  recommendation in the D52-prep table reply, and clarifying the original ruling ("going to iq4r to
  improve the output") as "I'm talking about iq4r for the KV not the weights". The owner was shown
  the docs quality ladder (bf16 > i8 > i6r > i4r, GUIDE.md:210) and ruled i4r ANYWAY: an owner
  tradeoff decision, recorded not re-litigated. Name correction on the record: the engine has no
  'iq4r' KV string — iq4r is weights-pack vocabulary; the legal KV set is
  {bf16, i8, i6r, i4r, fp8} (core/config.cpp:415-428), so the byte is i4r.
- **THE BYTE:** services/gpu/prod/values.yaml q435 RADIANCE_KV_CACHE_DTYPE "i8" -> "i4r", ONE
  value byte; pack quad, sampler 0.7/0.8/20/0.05, hc 0, spec 0, ctx 1048576, replicas 1, band
  24/40, ngram disk, park 16384, ttl 0 all byte-identical; seven sibling renders byte-identical.
  DEV census correction to the fleet KV picture: the i8 authors are fn/q27/flash-tp1/q27-tp2;
  radiance-i4r, q27-i4r and long-context ALREADY author i4r — this byte makes q435 the fourth
  i4r lane, not a lone wolf.
- **BOOT-SAFETY (source-proven, RESEARCH ROUND 18):** libr3d (gfx1100) registers i4r
  decode+prefill+fused-gate rows at the TRUE trunk geometry (h256, gqa 8, window 0, QSA
  block_size 4 — the '2048/16' constants belong to the DFlash2 drafter group, corrected from
  source; r3d_rows.cpp:2481/:2529/:2783); the drafter keeps i8 automatically under a rotated
  trunk (rad_arch.h:2059-2062), so the trunk switch touches nothing else. fp8 KV would have
  REFUSED here (h128-only rows) — vocabulary luck, not chance.
- **THE PRICE, stated once:** rotated 4-bit pages = 20.31 KiB/token vs i8's 40.31 — cached/parked
  window roughly DOUBLES (vs the i8 boot receipt's 1.57M tokens), and docs rank fidelity BELOW i8
  (the same ladder that measures i8-vs-bf16 at mean KL 0.1366 on this model, QWEN4-35B.md:
  'the model amplifies any perturbation'). If real turns degrade past the current loop baseline,
  the documented up-lever is bf16 (80 KiB/token, half the window) — now one wave away, all homes
  pre-grounded.
- **BOOT RECEIPTS OWED (owner sync):** 'I kv tiers:' ~2x cached-token count vs 1.57M (print
  adjudicates); 'n-gram table (19.07 GiB)' line unchanged; first real coding turns — loop behavior
  is the D49-era experiment continuing.
- **LANE SPLIT + LAW BAITED AGAIN:** the D52 brief named test-plane homes and the agent-dev-pr
  floor denied them a SECOND time (D50 law: pre-split at launch). Dev slice f257bcc4d: values
  byte + NOTES + roster + prose-guard header trio; TEST lane re-pins Q435_KV_DTYPE (one constant
  clears all six legs, 413P/6F -> 419P/0F) + receipt_gate/evidence riders; coord books this row.

## D53 (2026-12-09) — owner: stable instance label at the collector (rider: vendored dashboard legends by instance)

- **THE ASK, verbatim (owner 2026-12-09).** "The dashboard fix I'm looking for actually not in the
  dashboard itself, but in the metrics collector. I think THERE we can add a rule to relabel something
  to be better named." The vendored `radiance` engine dashboard (services/monitoring/prod/values.yaml
  :684-701, url-provisioned from the engine repo tag v2.7.0 per the tag-coupling law) legends its
  panels `decode {{instance}}` etc. and filters `instance=~"$instance"`; autodiscovery leaves
  `instance` at the ephemeral pod IP (`10.42.0.216:8000`), so every panel legend churns per run. The
  fix rides the collector with ZERO dashboard edits and ZERO query edits.
- **STEP 0 — the scrape mechanism, grounded live.** Job `radiance` has NO PodMonitor, no
  MetricsInstance, no extraScrapeConfigs anywhere in the tree (grep: the only PodMonitor hits are the
  three CNPG `enablePodMonitor` flags). It is k8s-monitoring 4.5.5 `annotationAutodiscovery`
  (charts/k8s-monitoring/values.yaml :162, umbrella; charts/radiance/values.yaml pod-annotation pair is
  the discovery trigger). In the chart's generated `discovery.relabel "annotation_autodiscovery_pods"`
  (charts/feature-annotation-autodiscovery/templates/_pods.alloy.tpl) the `job` label is filled from
  the `app.kubernetes.io/name` pod label (:86-89 — hence job=radiance) and `instance` is taken from the
  `k8s.grafana.com/instance` annotation, which the lanes deliberately do not carry (exactly-two-keys
  D-8 law) — so it stays absent and the scrape defaults `instance` to the target address.
  `extraDiscoveryRules` (:217) is the sanctioned hook: raw Alloy `rule` blocks appended last inside
  both discovery.relabel components (pods AND services roles).
- **THE SOURCE LABEL, verified live.** Both gpu-cluster pods read (readonly-gpu-kubernetes,
  2026-12-09): `app.kubernetes.io/instance` = `gpu-radiance-long-context` / `gpu-radiance-q435` — the
  bjw-s app-template release name, lane-static across pod turnover. No fallback regex-extract needed.
- **THE RULE, as landed** in charts/k8s-monitoring/values.yaml under `annotationAutodiscovery`:
  `source_labels = ["job", "__meta_kubernetes_pod_label_app_kubernetes_io_instance"]`,
  `regex = "radiance;(.+)"`, `action = "replace"`, `replacement = "$1"`, `target_label = "instance"`.
  The two-label join is what scopes it to job radiance: relabel regexes fullmatch, so every other
  joined value fails `^radiance;(.+)$` and its instance label is untouched. It runs AFTER the chart's
  own job and instance rules (injected last), and the `pod` label (built-in, :70-72) survives, so a
  TP2 lane's two pods stay unique series while `sum by (instance)` now merges them into one lane row.
- **BLAST RADIUS, measured.** `helm template` of the wrapper before vs after: the 79k-line render diff
  is exactly the two injected rule blocks — cadvisor/kubelet/apiServer/kube-state-metrics/
  hostMetrics/prometheusOperatorObjects/integrations all byte-identical. The services-role copy is
  inert: service-role targets carry no pod-label meta, the join reads `radiance;`, `(.+)` fails. No
  umbrella in services/ sets `annotationAutodiscovery` (grep), so no per-cluster override shadows it.
- **PLACEMENT vs D16.** The rule ships in the SHARED charts/k8s-monitoring/values.yaml because
  services/gpu/prod/values.yaml (the gpu umbrella home) is D52's file this wave and the per-cluster
  non-secret lever lives nowhere else. Unlike the D16-rejected shared CADENCE change (which quadrupled
  sample rates cluster-wide), a never-matching relabel rule costs one anchored regex per annotation
  target on clusters with no radiance lane — zero ingest, zero cadence change. If a later wave frees
  the gpu umbrella, the block can move there verbatim; behavior is identical wherever it renders.
- **CONSEQUENCES.** (1) Legends become `decode gpu-radiance-q435` — the stable lane name the owner
  asked for. (2) The dashboard's Instance dropdown (`label_values(radiance:engine_steps_total,
  instance)`) starts offering lane names — the win, not a break. (3) Nothing alerts on the old IP-form
  instance: the repo carries NO alert rules at all (grep `PrometheusRule`/`alert:` over charts/ and
  services/ — zero hits), so no rule keys on job=radiance or an IP instance. (4) At 15s scrape (gpu
  umbrella, D16/D18) a pod turnover shows old-IP and new-lane series side-by-side for ≤1 interval; no
  panel takes the difference of instance-keyed series, rate() handles it — acceptable, recorded.
- **U-62 (owner leg, observation only, NOT chased by this wave).** The lab-owned `radiance-fleet`
  inline dashboard is PRESENT IN GIT (services/monitoring/prod/values.yaml :702+) but ABSENT FROM
  LIVE GRAFANA: the coord's same-hour datasource search returned only `radiance` and `radiance Copy`.
  Likely a monitoring-app sync gap or a grafana-sidecar json-entry issue; owner read-back of the
  monitoring app (sync + sidecar `providers.json` presence) decides.

## D54 (2026-12-09) — owner: q435 authors max-num-seqs 12 ("12 lanes" = concurrent sessions)

- **THE RULING, verbatim:** owner asks "increase the number of lanes to 12 ... I may go down to
  262k and want to play with what things look like" and, when the coordinator read 'lanes' as
  fleet releases and proposed four parked variants, ruled back: "on the 435 w7900 do 12 lanes, on
  the R9700 tp 2 do 16 lanes" — the per-lane reading settled it: 'lanes' = CONCURRENT SESSIONS,
  the engine max-num-seqs channel (the ticket's D34/D37 family name for exactly this knob).
  Arithmetic self-confirms: 12 x 262144 ~ 3.1M tokens = the cached window the D52 i4r move just
  bought on the W7900; 16 x 262144 ~ 4.2M rides the tp2 pair (D55). The parked-variant proposal
  is VOID — the fleet stays 8 releases until D55 makes it 9.
- **THE BYTE:** services/gpu/prod/values.yaml q435 gains env RADIANCE_MAX_NUM_SEQS "12" (placed
  after MAX_MODEL_LEN per the i4r/lc sibling ordering law). ENV_DEFAULTED/D-20 now COMMANDS the
  authoring (12 != fallback 8 — the D40 'seqs UNAUTHORED because 8 is the fallback' bracket stands
  as the era record with a dated supersession pointer). Env count FOURTEEN -> FIFTEEN; the
  ABSENCES paragraph's NO-SEQS line got the same dated treatment. Fleet seqs census moves from
  TWO authoring (i4r 3, lc 3) to THREE (q435 12) — NOTES ladder and roster carry dated riders; the
  roster row has no seqs cell (guard-bound cells verified intact). One-variable otherwise: pack
  iq4r-v4-df2, kv i4r (D52, merged and re-verified at the setup gate), spec 0, hc 0, ctx 1048576,
  replicas 1, sampler 0.7/0.8/20/0.05, band 24/40 — byte-identical; seven sibling renders identical.
- **D34 SAFETY LAW RECITED AT THE AUTHORED VALUE:** 12 sessions is bounded against the i4r cache
  window (print adjudicates); the seqs-20 KV-thrash class that drove D34's cap is two orders of
  demand away at 262k x 12 on a doubled pool.
- **LANES:** dev slice e1b1e1fed (values + NOTES + roster, render-proven max-num-seqs: 12, 8F/411P
  all-eight-in-the-seqs-authority-homes, handoff at /tmp/opencode/cf161-d54-followup-lanes.md);
  TEST re-pin three files (testlib seqs authority + q435_profile leaf + receipt_gate _DEFAULT_M
  8->12 + test_receipt_gate want_bar) to 419P/0F; coord ledger; landing commit+push+PR by the
  -pr lane under the owner-authorized pattern (coord shell outage this turn, disclosed).

## D55 (2026-12-10) — owner: ninth release radiance-q435-tp2 — parked TP2 on the R9700 pair, bf16-PLE pack, spec drafted, seqs 16

- **THE RULINGS, verbatim:** "Can you also implement a qwen435-tp2 that scale=0 using the r9700 set at
  i4 with ngram at 16fb" + "1. Yes, I'm asking you to declare 16-bit" + "2. is great" (drafter ON,
  answer to the tp2 spec question) + "on the R9700 tp 2 do 16 lanes" (16 concurrent sessions). The
  16-bit ngram is PACK-DOMAIN and the ruling lands there honestly: the engine has ZERO serve-time
  PLE dtype control (tree-wide getenv audit, RESEARCH ROUND 19 [S167]); the published bf16-PLE
  container for THIS model is `qwen4-35b-a3b-iq5r-df2.rad`, 67,977,080,832 B (63.31 GiB), lfs
  2185b1f3dd6b937903721071aeaf3db1b6419c215f4cef930407239415e8c10a, repo gusta77/qwen4-35b-a3b-iq5r-radiance
  (docs-table name resolves there; HEAD-verified) — which also carries the iq5R weight rung, the
  quality direction of the owner's ORIGINAL ruling, realized on the card that can afford it.
- **THE LANE:** ninth radiance release, replicas 0 BY RULING (boots only by hand-scale), pool
  amd.com/gpu-r9700 claim pair EQUAL 2/2 — claim-EXCLUSIVE of fn/q27-tp2/q27-i4r/i4r/long-context
  while UP (facts Q4: five existing 2/2 claimants, long-context holds the pair today); band 20Gi
  request / 40Gi limit (q27-tp2 class), cpu 8/8; env FIFTEEN entries (the q435 vector with tp 2,
  tp-wire wht6 (TP2 family law — 5/5 siblings author it), ctx 262144, seqs 16, kv i4r, spec 3, ngram
  disk, 16384/0, sampler 0.7/0.8/20/0.05) and NO hc byte — libr4d registers hc_write_read_bf16
  (r4d_rows.cpp:4351) so the fused path is native on RDNA4; first drafting lane since the D45 era.
- **SPEC: ruled 2, authored 3 — ratification asked.** DFlash2 law block=max_spec+1=power-of-two
  (2.7.0 arch/qwen4exp_fp8.cpp:413-424) — the D42/U-46 receipt this ticket already paid: 2 is ILLEGAL
  on a df2 pack. Legal neighbours {1,3,7}; 3 chosen (block 4). Alternative for the exact 2: sibling
  pack qwen4-35b-a3b-iq5r-mtp.rad (63.64 GiB, lfs 812020e0...0939d, MTP head) — one pack-line swap
  later if the owner wants it. Boot prints adjudicate drafting.
- **CATALOG:** trio qwen4-35b-radiance-tp2 / -urgent / -low = 0 / 2 / 0, ctx 262144 — q435's named
  no-cheap-queue shape MIRRORED (owner ruling Q2 unanswered at build time; the mirror is the stated
  default and reversible in one row-set). M9 law note: the urgent TIE vs q435 is carried by a new
  NAMED_MIRROR_RUNGS pairwise law (mirrors may tie within the named class; every other collision
  still reddens) — TEST lane's mechanism carry for the ruling, teeth re-proven.
- **FLEET AUTHORITIES MOVED (TEST lane, all teeth intact):** testlib ninth-lane contract +
  q435/q435-tp2 FLASH_PAIR_LAW row as DATA (5 value leaves + tp-wire + identity = authored 7, KV-axis
  fifth_plant per the D36 lesson); receipt_gate LANES 9 + spec line + DESIGNED-NINE absences (verified:
  9 refusal lines incl. radiance-q435-tp2); NEW evidence radiance-q435-tp2-peers-expected.yaml FIRST
  (law order) then testlib unions + gpu golden 9th hop; relocation p1/p4/p8; roster EIGHT->NINE arms;
  M8-A2/M9-B re-freezes + census 27 + five new ACCEPTED_LOW_TIES pairs (16 total); suite counts move
  419->445 BY DESIGN (lane-parameterized registry legs +26 tests). Landing shape: radiance 10F/435P +
  llama-swap 2F/528P/9S = the #208-class baseline survivors (9+1 names quoted, plus 1 same-class new
  parameter), NOT zero — the GitHub->Forgejo Actions retirement left 11 reds ON MAIN (test_contract
  workflow-path legs + 2 vllm-dashboard legs); re-pin wave is the owner-side follow-up.
- **FACE + U-3:** 227.60 -> 290.91 of 300 GiB after this pack's one-time fetch (9.09 headroom);
  the stranded iq8r-v4 prune (27.58) lands it at 263.33 — owner leg, recommended BEFORE first tp2
  boot.
- **PROCESS NOTES:** the wave brief's CI-witness leg was stale on arrival (#208 retired
  .github/workflows the day before — lane refused to re-arm it, correct: creating the dir would
  silently undo the owner's Actions retirement; re-aim to a .forgejo leg is an owner/coord follow-
  up); the prose-authority guard escalated a missing header claim block (fixed in-micro, C02 G4
  shape); TEST teeth exposed and CLOSED a real authority gap — radianceFetch.lfsSha was comment-
  grepped but never machine-bound; now bound in the pack leg + relocation p4 (tightening, dated).

## D55a (2026-12-10) — owner: "no i5/i6/i8" scoped to the q435 family — tp2 pack reverts to iq4r-v4-df2

- **THE RULINGS, verbatim:** "Ok, I don't want ANY i5 or i6 or 8." then the mid-flight scope
  amendment, verbatim: "Sorry, just meant for 435, leave i8 in q27 and fn." Reading banked as law
  (FRICTION): quant rulings are LANE-SCOPED unless the owner says fleet-wide; the first literal
  fleet-wide reading had already touched four KV bytes when the amendment arrived — every one was
  reverted byte-exact mid-flight and the machine proof is the diff itself: the landed commit carries
  FOUR value lines total, all tp2 pack-quad fields, and zero KV-class test reds appeared.
- **THE SLICE (4 value lines, all tp2):** pack quad iq5r-df2 -> qwen4-35b-a3b-iq4r-v4-df2.rad
  (q435's exact file: 43,512,446,976 B, lfs 22a77600...2c43, iqr-v4 repo). Consequences: the tp2
  boot SHARES q435's staged marker — ZERO FETCH EVER, face stays 227.60/300 (the 290.91 D55 scenario
  never happens), U-3 demotes to hygiene; THE 16-BIT PLE ROUTE IS VOID for i4 rungs (no published
  iq4 container stores a bf16 table; the iq5r/iq6r-df2 files were the only ones and are barred) —
  the remaining path is upstream pack-authoring (one recipe line, rides the owner's thread asks);
  runtime quality unchanged (gather emits bf16 rows either way, ROUND 19). SPEC menu narrowed by the
  ruling itself: the exact-2 sibling pack is itself iq5r, so tp2 drafting = 3 (authored) / 7 / 0.
- **NOT TOUCHED (amendment law):** fn/q27/flash-tp1/q27-tp2 KV stays i8 (census quoted at the
  commit: 4x i8 + 5x i4r, identical to pre-slice); the q27 pair's iq8r-dflash WEIGHTS pack stays
  (covered by 'leave q27'); every KV authority in the test plane untouched.
- **TEST micro (4 files):** Q435_TP2 pack constants DEDUPED to the Q435_PACK reference (single-source
  law; profile derives --model through the sibling), FLASH_PAIR_LAW row loses the 'model' value leaf
  (authored 7->6 DATA), relocation p4 cells to the shared prefix with the lfsSha machinery re-proved
  by sha-plant teeth (pack leg + p4 redden NAMING tp2), receipt recitation + evidence header dated
  amendments. Landing shape restored: radiance 10F/435P + llama-swap 2F/528P/9S = the #208 survivor
  set exactly; guards all rc 0; DESIGNED-NINE intact; aislop 0e/0w.

## D56 (2026-12-10) — owner: router max_tokens clamp removed from the qwen4 hops

- **THE RULING, verbatim:** "lol max tokens 2048 should be removed." The D47 router-side
  setParams clamp ("max_tokens?": 2048) is deleted from BOTH qwen4 hops (peers.radiance-q435 —
  main-side byte — and peers.radiance-q435-tp2 — open PR #213; case B, rode #213). Fleet census
  after: zero max_tokens value lines anywhere in services/. The 9-hop priority? inventory untouched
  (priority? 0 stays on both qwen4 hops).
- **CONTEXT, kept honest:** D47 authored the clamp as HYGIENE ONLY (R14 proved the probe waves
  bypassed the router request chain entirely — the clamp never guarded them; naming the caller
  remains the owner's ps-auxww leg). A runaway is now bounded by client-side max_tokens and the
  hop's 1800 s responseHeader, stated in the riders without re-argument. The D47 comment blocks
  stay verbatim as dated history (annotate-never-rewrite; evidence headers tense-softened is->was).
- **TEST CO-MOVE (3 files):** both qwen4 evidence fixtures lose the clamp line from
  filters.setParams (single-source law), the gpu golden loses exactly the two lines (deep-compare
  leg); 3 dev-enumerated reds cleared — llama-swap back to EXACT baseline 2F/528P/9S, radiance
  10F/435P set-equal (clamp-blind, machine-verified before/after). Teeth: re-planting the clamp in
  VALUES reddens all three legs NAMING the byte; restored md5-clean. Sweep: no CURRENT max_tokens
  claim survives outside dated D47-era records.
- **PROCESS:** dev slice 508f6b515 pushed on the #213 branch (state-detect fired case B —
  main did not yet carry tp2); the lane's STATE-line-313-invalid alarm did NOT reproduce
  (json.load OK, 33 chunks — transient reader artifact, recorded so the next reader doesn't chase
  it); D47-name collision noted: the pipeline-docs 'D47' is a different 2026-11-23 ruling.

## D57 (2026-12-10) — owner boot: tp2 RAM band 20Gi/40Gi -> 40Gi/60Gi; weights provenance CLOSED

- **THE OWNER WORDS (verbatim, tp2 first real boot):** "took a little more ram than it was limited
  to". Loki tells the whole story: the FIRST tp2 ReplicaSet (86bb8fc485, 15:58Z) printed
  `E startup stopped: out of memory` x3; a second RS (6b6556fc5, 15:59Z — template amended between
  RSes, the owner's own act) loaded HEALTHY in 12.2 s holding 25.36 GiB a card, listening; then the
  owner parked it back to replicas 0. The 40 GiB limit was the binding ceiling; git now formalizes
  the owner's fix instead of leaving it as live drift.
- **THE BYTES (two value lines, tp2 lane only):** requests.memory 20Gi -> 40Gi, limits.memory
  40Gi -> 60Gi. cpu 8/8 and the amd.com/gpu-r9700 2/2 claim untouched; the q27 trio's TRUE 20Gi/40Gi
  rows untouched (different class, same numbers — a real collision, recorded at D55). Rider math
  dev-verified at source: the 320 default checkpoint-slots alone pin ~19.8 GiB at TP2
  (docs/GUIDE.md:212, RESEARCH R19 [S167]); plus replicated PLE ~63 MiB/rank (rad_block_ple.h:182)
  and gather buffers; node co-boot worst case 40 + 24 + 22.60 = 86.60 <= 172.65, and tp2 by ruling
  boots only while long-context is down. Live tp2 Deployment still reads 20Gi/40Gi until the owner's
  next manual sync (no automated syncPolicy). tp2 VmLck/RSS receipt vs the 60Gi ceiling stays the
  owner's read at the next scale-up.
- **WEIGHTS PROVENANCE CLOSED, cryptographic close-out done.** The OpenRouter audit + the live-
  evidence supplement + the owner-run face check agree end to end: (1) Loki staging receipt
  15:19Z fetch -> 15:34Z `radiance staging: complete` — that line prints ONLY after the full-file
  sha256 equals 22a77600...; 12 q435 boots + both tp2 boots since = skip, zero fetches; 30-day sweep
  zero MISMATCH / curl-failed. (2) The OWNER-RUN independent check (curlimages/curl:8.23.0 throwaway
  pod on the llama-swap PVC — the engine image carries NO coreutils, sha256sum/wc absent, which is
  why the earlier exec attempts failed): on-disk sha256 = 22a77600f3848e6697bef8ca68754bc30a5f8e51a
  539c4a38ae07a61c35d2c43, size exactly 43,512,446,976 B; the upstream HF tree API lists the same
  oid + size. Ledger == upstream == disk. (3) Engine geometry corroborates independently (19.07 GiB
  e4m3 PLE = iq4r; the barred iq5r file is 38.14 GiB bf16-PLE). (4) Every face file's mtime matches
  its Loki staging receipt — the post-staging-mutation hole has NOT materialized. THE LOOP therefore
  continues on non-weights axes only: bf16 KV is the last untested rung (i8 and i4r both looped),
  the probe-wave caller-naming (ps auxww inside llama-swap) stays owner-side, and NOTES.txt:289-291
  itself makes first-turn loop behavior a D52 receipt item now due on the i4r-KV/seqs-12 boot.
- **FACE FINDINGS (new; census prose is WRONG in both directions).** (a) PHANTOM: q27's
  qwen3.8-27b-iq4r-l-v4.rad has NO staging receipt in 30 days and is absent from the owner's ls —
  it was never fetched (q27 has not booted since the D43 pack move); the D43 census prose claiming
  "the face now also carries that 17.42 GiB file" was ahead of reality, and q27's next scale-up
  pays a real 17.42 GiB fetch (runbook-correct, fail-closed). (b) FORGOTTEN: the retired pre-2.x
  pack qwen3.8-next-flash-fp8-iq4r-moe.rad (113.60 GiB, 2.x-REFUSED block-FP8 bytes) is still on
  the face — re-fetched during the cf-160 move, never counted by any census since. Actual face =
  323.78 GiB written vs the documented 227.60; served-only actual 182.60; dead weight 141.18
  (fp8-moe + stranded iq8r-v4). PVC llama-swap = 300Gi NOMINAL on local-path, which does not
  enforce — the face already exceeds nominal; the binding constraint is the node disk (1599 GiB
  total, 340 GiB avail). U-3 EXTENDED (owner leg, never an agent write): prune BOTH dead files +
  their .staged markers -> face lands at 182.60 GiB all-served. A dated annotate-never-rewrite
  census correction (values.yaml :4174-4181 + :4703-4704, NOTES :117) is a candidate follow-up
  wave. (c) Markers were invisible to the first `ls -ln` only because dotfiles; `ls -lan` shows them.
- **FETCH HARDENING (recommended, unruled): H1 + H3.** H1 = size-gate on the skip path (one line:
  `wc -c` vs the authored size, stat-only, zero boot cost; catches truncation/substitution under a
  standing marker). H3 = curl stall timeouts (`--connect-timeout 30 --speed-limit 1024 --speed-time
  60`; turns an indefinite Init:0/1 hang into a loud retry). H2 (re-hash every boot) NOT recommended:
  adds 2-14 min to every init, overturns the D35 boot-cost law. The audit's residual gap is exactly
  H1's class: the skip law never re-reads bytes mutated after verified staging.
- **LANES.** Dev slice 8cf451ef6 on FRESH branch cf-161-chore-update-radiance-15 (off f9448e5d1;
  the slice pushed because the branch is new — the landing lane opens the PR, which IS its remit
  under pipeline-push-pr + owner routing; state-detect CASE #1 verified #213 merged, 7 tp2 hits on
  main). TEST micro re-pinned the four band authorities: testlib gains Q435_TP2_MEMORY_REQUEST/LIMIT
  single-source constants (own-pair idiom, like the q435 pair) + Q9_PAIR_TABLE literal co-move;
  receipt_gate shell held literal -> |60| (LIMIT face, _HELD_BAND law) co-moved the SAME round per
  the import cross-check; roster guard bash+python twins; relocation p4 cell. Battery: radiance
  EXACTLY 10F/435P (both dev-added reds closed; #208 survivors unmoved), llama-swap 2F/528P/9S,
  roster rc 0, relocation rc 0 8-ok, receipt rc0 / rc1-DESIGNED-NINE, aislop 0e/0w, bracket census
  net-0. TEETH: planting tp2 requests 20Gi reddens d10 + c05-pair + roster + relocation NAMING the
  lane; md5-restore verified. Landing: coord commits test x4 + ledger (grant floor — the -pr lane
  cannot touch tests/** or .agents/plans/*/*), agent-dev-pr pushes ff + opens the PR + card comment.

## D58 (2026-12-10) — owner: engine pin 2.9.0 + retire the hc patch ("retire a patch of ours, I think go up to 3 with mtp, and update to 2.8.0, may be others")

- **THE RULING, verbatim:** "retire a patch of ours, I think go up to 3 with mtp, and update to 2.8.0, may be others" — implemented after the audit session's consolidated fix list (items SOURCE-PROVEN / MEASURED / LIVE-VERIFIED / UNPROVEN-classed), with two evidence corrections stated to the owner BEFORE dispatch (banked in AUDIT-949, STATE deferred head): (1) the hc-retire is SOURCE-ABSENT at 2.8.0 (r3d_rows.cpp @v2.8.0 registers only hc_write_read_e4m3) and SOURCE-PRESENT at 2.9.0 (:3247 hc_write_read_bf16 = #1038) — target 2.9.0; honest caveat recorded: the tag is hours old with zero community receipts, but wrong bytes fail LOUD (--check refuses unknown keys; kernel gaps refuse at declare) and the revert is one line; (2) spec 3 on q435 is DO-NOT-AUTHOR: the DFlash2 drafter band (h128, gqa8, window-2048, kv-i8-by-engine-law) has NO matching attn_paged row in libr3d @2.8.0 OR @2.9.0 (full census) and libhalo declines the W7900 (LIVE boot log) — authoring it reproduces the D45 declare-refusal crash-boot. The owner's "3 with mtp" is ALREADY TRUE on tp2 (:4919, booted 12.2 s today on libr4d). U-58 RE-SCOPED, still open: q435 ships spec 0 until upstream registers the row; the depth pair-move (legal set {0,1,3,7} per D42) ships with the row.
- **THE BYTES.** charts/radiance/values.yaml:500 tag 2.7.0->2.9.0 + digest ledger D58 entry, D39-A law satisfied — both digests RE-READ LIVE at authoring, matched the audit fetch VERBATIM: amd64 manifest sha256:e89e74c1905f7ec25c75a37af7921d4cc0859ee003ac391edb5cb974c5e6df13, index sha256:cd312e7a25a0b4f2d1e7a56c3a456d9eab5ba96baf088077af081227213c58ca (pushed 2026-12-10T16:35:48Z); the 2.7.0 pair stays as dated history. services q435: RADIANCE_HC_WRITE_READ DELETED (env 15->14, FOURTEEN = 5 REQUIRED + 9 OPTIONAL); the D46 bracket stays dated-superseded quoting "retire a patch of ours"; restoration = one env entry. tp2 subtree machine-untouched + two dated era riders (its spec-3 receipts PRE-DATE the bump; first 2.9.0 boot re-adjudicates; AQL escapes #1009-1011 now exist). G6 one-commit coupling per D44 precedent: Chart.yaml appVersion 2.9.0, monitoring dashboard URL v2.9.0 (raw URL verified HTTP 200), runbook engine-image ledger re-anchored.
- **WHY 2.9.0 CARRIES THE LOOP CASE.** #949 gfx1100-TP1 decode/prefill logit split (0.003-0.222 agreement, 0/12 clean tool calls on stock 2.7.0; 1.000/1.000 + 12/12 MEASURED on 2.8.0 today by the reporter) chain-forwards into 2.9.0; #1038 = this wave's hc retire; #1009-1011 AQL escapes + per-engine stall verdicts (tp2 #1008 deadlock class); i4r NaN guard = the ONLY 2.7->2.8 rad_kv_i4r.h change (quality unvalidated either way; D52 KV i4r STANDS, i8 A/B is the post-bump conditional). EVIDENCE-BLOCKED DO-NOT-AUTHOR (recorded): penalty keys (2.9.0 sampler table still temp/top-p/top-k/min-p only — authoring = crash-boot, [S151] holds); checkpoint-slots 32 (no stall receipt on our lanes, boot printed 144; capping trades #996 prefix reuse; conditional FORM channel); RADIANCE_KV_I4R_ROTATE (header: test switch, not deployment knob); RADIANCE_AQL_HOST_KARGS preemptively (tp2 is small-bar; runbook order if tp2 hangs: AQL_CHAIN=0 then HOST_KARGS=1).
- **LANES.** First dev attempt died mid-run on a llama peer-proxy refusal; per retry law the successor resume-audited (predecessor left only an EMPTY branch at an old base — no work lost), rebased onto main c31bcd99b (which carries merged #217) and executed fresh. Dev slice 72eff2f3e (7 files; renders: every lane image line 2.9.0, q435 env 14, appset delta = the q435 env line + the monitoring URL line ONLY) + rider micro b4424dbbc (zero render delta, cmp-proven on both render paths; pathspec commit protected the concurrent TEST lane). TEST re-pin (3 files): testlib pin trio -> the 2.9.0 digest pair, REFUSED_IMAGE_DIGESTS gains f5f8d668/bb04d773, Q435_HC_WRITE_READ constant retired to a dated block, q435_profile docstring FOURTEEN, LANE_ENV_PASSTHROUGH emptied with the ENV_PASSTHROUGH class kept warm; test_c03 env leg INVERTED (q435 must NOT carry the name; all-lane scan); renovate_ledger ban-set re-anchor. Battery EXACT survivor parity: 10F/435P + 2F/528P/9S; six guards rc 0 (runbook T3 cleared; T4/T5 newly reached green); receipt rc0 / rc1 DESIGNED-NINE = zero 2.9.0 boot receipts exist, which is exactly what the owner's next boot produces. Teeth: tag-plant, digest-plant and ban-needle-plant all redden NAMING the byte; aislop 0e/0w; bracket census paired net-0.
- **OWNER LEGS.** Merge + sync; q435 boot receipts: hc band resolves ON DEVICE (a "mapped tier" line appearing = LOAD refused or hc fell back -> revert byte), resolved-options print accepts the 14-env key set, ONE COMPLETED REAL TURN — ideally the test-A pair (default effort, then reasoning_effort:"off") to split thinking-budget from decode-defect in the same window; tp2 next boot re-adjudicates its era bytes + VmLck vs the 60Gi ceiling. The conditional ladder (i8 KV A/B, reasoning FORM channel, llama-swap performance-toggle probe test) waits on those receipts.

## D59 (2026-12-12) — owner: the 2.9.0 bump WORKED; vendor thinking-mode sampler restored on the qwen4 lanes

- **THE RECEIPT, verbatim:** "Ok so that does seem to work. Now I'd like you to restore the suggested temp, top_k, etc." — the D58 boot receipts are IN: on 2.9.0 the q435 lane behaves. The loop is thereby empirically attributed to the **#949 decode/prefill logit defect** (the weights were already proven clean; sampler and KV were exonerated by surviving every D48/D49/D52 permutation and dying only when the ENGINE got fixed). The conditional ladder (i8 KV A/B, reasoning-form channel, tp2-era re-adjudication) is DEMOTED to contingency — nothing unruled blocks it; it just isn't needed.
- **THE RULING.** Restore the VENDOR THINKING-MODE set (Qwen/Qwen4-35B-A3B card, [S149]) on both qwen4 lanes: RADIANCE_TEMPERATURE 0.7->1.0, RADIANCE_TOP_P 0.8->0.95, RADIANCE_TOP_K 20 (unchanged), RADIANCE_MIN_P 0.05->0.0. This is the D48-authored set returning — it "looped" only UNDER the broken 2.7.0 decode path; the D49 fallback was configure-around-mystery for an engine bug and is now documented as exactly that: the fallback-if-loops-reappear lever, kept in the record. min-p 0.0 = the card's presence_penalty-0.0 equivalence (engine has no penalty keys, [S151]). tp2 mirror law honored: it authors the four bytes (since D55) and was restored identically; ruled divergences (tp 2 + wht6, spec 3, ctx, seqs 16, 40Gi/60Gi band) byte-untouched. With thinking mode back at vendor defaults, long reasoning turns are the INTENDED regime; per-turn off-switch stays request-level reasoning_effort:"off".
- **LANES.** Dev slice 6a096f563 on fresh branch cf-161-chore-update-radiance-17 off main 092b6e65b (state-detect: D58 merged, 2.9.0 on main; renders: both qwen4 lanes resolve temp 1.0 / top-p 0.95 / top-k 20 / min-p 0.0 via the suite-canonical FORM composition; the other SEVEN lanes byte-identical; appset delta = the 4+4 sampler value lines only; roster note recorded honestly — it never printed the fallback numbers, D49 rode it unannotated, the D59 rider says so). NOTES.txt q435+tp2 riders. TEST: six sampler-authority reds re-pinned (testlib Q435_* + Q435_TP2_* constants, dated riders). **BASELINE DRIFT RECORDED (not chased, other tickets' reds landed on main since D58): radiance 13F/432P + llama-swap 5F/525P/9S are the NEW pre-existing survivor parity** — the .github_old-retirement survivor class grew; the D58-era zero-red re-pin proposal gets correspondingly bigger, still owner-optional.
- **OWNER LEGS.** Merge + sync; q435 first turns on the vendor set are the receipt (expected: thinking-heavy but COMPLETING turns; if degeneration EVER reappears the D49 fallback is the one-byte documented lever).
