# ANALYSIS — swift-tp2 KV / num_seqs math (AD-437 C02)

Doc-only artifact for card AD-437's ANALYSIS leg: "swift-tp2 KV/np math — the VRAM
side AND the system-reserved side (host pool, prefix cache, session count vs
window). Owner suspects performance headroom" (CARD.yaml description).

Scope discipline: this informs a FUTURE swift-tp2 re-enable / MTP sizing leg. It
does not inform this card's rescale — swift-tp2 goes to replicas 0 regardless
(C01, reversing the cf-205 D-P44 flip). No repo values change.

## The boot-print law (read this before any figure below)

Repo law: the boot print is the receipt for every sizing row — KV pool, pinned
host, M — and first-boot prints feed owner re-pin legs; the `guaranteedMemoryGi`
scalar (chart-side 110, HELD per P11) is the precedent: the shipped scalar is
the PRINTED receipt, never a per-token figure (RESEARCH.md finding 5;
`tests/notes/radiance-host-tuning.sh`, `charts/radiance/tests/radiance_testlib.py:135`;
standing law RQ1 in `.agents/notes/radiance-second-gpu-tp2.md` §8: "pin to the
startup receipt, not to any per-token constant"). The swift-tp2 prints quoted
here are real (the lane booted under cf-205 D-P44 on radiance 2.10.x and the
receipts were captured in
`.agents/plans/2026/2026-12-chore-radiance-tp2-containers/FINDINGS.md` §4),
but the lane is now parked and the next boot is on a different fleet (post-prune,
single UP lane is swift-tp1). Every derived figure below is an EXPECTATION off
the same arithmetic; the re-enable boot print adjudicates, and nothing here is
asserted as measured fact for the parked shape.

## Shipped lane facts (the anchors)

All from `services/gpu/prod/values.yaml`, `radiance-swift-tp2` subtree, at this
worktree HEAD (post-C01; swift-tp2 is NOT renamed — the subtree survives C01
untouched):

| Fact | Value | Source (content-anchored) |
|---|---|---|
| Pack | djeddyau/Swift-Qwen4-35B-A3B-Radiance-IQ4R, `swift-qwen4-iq4r-v4-bf16ple.rad`, 62,602,891,264 B = 58.30 GiB, lfs `f72cfdae…2100` | lane subtree `radianceFetch` + swift-tp1 pack comment (byte-identical pair, shared marker) |
| Replicas | 0 (parked; AD-437 C01 dated bracket reverses D-P44) | `controllers.radiance.replicas` |
| Image pin | tag `2.10.0` (AD-350 C04 per-lane held pin, outside Renovate) | container `image.tag` comment |
| KV dtype | `i4r` | `RADIANCE_KV_CACHE_DTYPE` |
| Served id | `swift-qwen4-35b-radiance-tp2` | `RADIANCE_SERVED_ID` |
| TP | 2, wire `wht6`, claim 2 of 2 `amd.com/gpu-r9700` in both maps | `RADIANCE_TP`, `RADIANCE_TP_WIRE`, `resources` |
| Window | `1048576` — native 1M, TERMINAL lane (no fallback hop), NO rope scaling (absence is contract) | `RADIANCE_MAX_MODEL_LEN` + lane header comment |
| Session count | `MAX_NUM_SEQS "16"` (mirrors q435-tp2 D55 ruling; above FORM fallback 8, so authored per D-20) | `RADIANCE_MAX_NUM_SEQS` |
| Prefix cache | `32768` MiB (raised from the family figure 16384 by AD-269: the 16 GiB host tier could not hold the W-tier working set — 723 entries / 2892 tokens evicted without a host copy and re-prefilled) | `RADIANCE_PREFIX_CACHE_MIB` + dated AD-269 bracket |
| Prefix TTL | 0 (D26 retention era) | `RADIANCE_PREFIX_CACHE_TTL` |
| Spec depth | 3 (native MTP block-40 drafter; boot-print-adjudicated, depth 0 always safe) | `RADIANCE_NUM_SPECULATIVE_TOKENS` |
| N-gram | `disk` (the ~38 GiB PLE table streams through the bounded O_DIRECT row cache, never pod RSS) | `RADIANCE_NGRAM_PLACEMENT` |
| Memory band | request 40Gi / limit 60Gi, Burstable by design (q435 D57 shape) | `resources` comment |
| Declared VRAM pricing | ~13.1 GiB KV per rank + ~10.5 GiB weights against 29.30 claimable on a 32 GiB card — "declare-solvable but tight against the buffers" | lane subtree window comment (the q435-tp2 analysis class) |
| Contract absences | no `HOST_POOL_MIB`, no `PLACEMENT`, no `KV_RESIDENT`, no `GPU_HEADROOM_MIB`, no `MAX_NUM_BATCHED_TOKENS`, no `CHECKPOINT_INTERVAL` | lane subtree ABSENCES comment |

Measured boot prints (swift-tp2 pod, radiance 2.10.x, captured in FINDINGS.md §4):

```
I kv: the pool backs 31% of the worst case (16 sequences all at 1048576 tokens), 5.0 full-length sessions; a larger --host-pool-mib gives the cache more
    kv_attn        full    11 layers  block    4 tok  page 11.17 KiB  1317110 blocks = 14.03 GiB  (5268440 tokens)
I kv: the cache can grow to 18.45 GiB a card -- 5268440 tokens of context, 5.0 sessions at 1048576, 3.48 KiB a token at kv-cache-dtype i4r ...
I kv tiers: a finished conversation's KV is copied to host memory at once (32.00 GiB, 1205097 entries, 4820388 tokens of context) ...
I placement: n-gram table (38.15 GiB) disk: as asked
```

Observed runtime traffic on that pod: prompts grew 81k → 257k tokens within the
first 12 minutes of serving (FINDINGS.md §4).

## VRAM side

Per-card budget at the parked shape's declared numbers (lane comments + FINDINGS §4):

- Weights: ~10.5 GiB/rank declared (lane subtree comment); 9.96 GiB/rank
  measured (FINDINGS §4 ceiling line, "R9700 2×31.86 GiB (9.96/rank in swift
  weights)"). The two figures are declare-vs-print classes; the print is the
  receipt.
- KV: the `kv_attn` full group is 11 layers, 4-token blocks, 11.17 KiB/page;
  the printed page table is 1317110 blocks = 14.03 GiB = 5268440 tokens (the
  print's own arithmetic: 1317110 × 4 = 5268440). The declared "~13.1 GiB/rank
  at 1M" (lane comment, q435-tp2 geometry pricing) and the printed 14.03 GiB
  page table are the same class of figure — the print supersedes the declare.
- Cache growth headroom: "can grow to 18.45 GiB a card" (print) at the i4r rate
  of 3.48 KiB/token (print headline — the same 3.48 figure RESEARCH.md carries
  as the repo's memory pricing, cited there to these prints).
- Card face: 29.30 claimable (lane comment) vs 31.86 GiB usable (FINDINGS §4).
  Declare-solvable either way, tight against the buffers — the lane's own
  comment says so, and the boot print adjudicates which face binds.

The rate cross-check the boot-print law allows (RESEARCH.md §4 method — layers
× KV heads × head_dim × 2(K+V) × bytes-per-element, TP2-halved per card — the
method RESEARCH derives for glimmer at 6.5 KiB/token pre-sharding): swift-tp2's
printed 3.48 KiB/token at i4r is the RECEIPT for this model at this geometry;
the glimmer figures price a DIFFERENT model's layer layout and are method
precedent only, never a swift rate. The family-class i8→i4r precedent (roster
D52: trunk row 516 B → 260 B per KV head, 40.31 → 20.31 KiB/token pre-sharding,
window roughly doubles) is the same shape of reasoning — and RQ1's standing law
is exactly why the print, not the constant, prices the lane.

## System-reserved side

- Host pool: swift-tp2 authors NO `RADIANCE_HOST_POOL_MIB` — contract absence:
  the parity split puts half the routed experts on each rank and no host expert
  tier exists to size (lane subtree ABSENCES comment). Sibling precedent for
  what a host pool would look like if one were ever authored: flash-tp2 ships
  `24576` as the MODEL TOTAL under 2.0 semantics (R5), split evenly across the
  two ranks (~24 GiB pinned host RAM); the single-card-era W7900 lane flash-tp1
  ships `43000` as the one-envelope number, and the lane comment records the
  TP2 lanes' historical `12288` as per-rank ×2 of the same bytes
  (`radiance-flash-tp1` / `radiance-flash-tp2` subtree comments).
- Prefix cache (the host-side KV reservoir): 32768 MiB tier, printed at boot as
  "32.00 GiB, 1205097 entries, 4820388 tokens of context" (FINDINGS §4). The
  AD-269 raise from 16384 is the receipt-driven precedent: the 16 GiB tier
  evicted the W-tier working set without a host copy; the doubled tier prints
  its own boot figure at the next restart (lane comment, boot-print-adjudicated
  per the plan's Q1 rider).
- The tier does NOT raise live-session capacity: it absorbs FINISHED
  conversations (LRU, TTL 0 = keep until the memory is wanted). FINDINGS §4:
  "swift-tp2 host tier (32.00 GiB, LRU): absorbs finished conversations; it
  does not raise live-session capacity at all." Host RAM does not raise the
  VRAM pools — those are card-bound (FINDINGS §4).
- Tier + streaming mirror are mutually exclusive while a group streams; this
  lane parks, never streams (`KV_RESIDENT` absent by contract — one decision
  per lane; lane comment).
- Pod memory band: the tier lands INSIDE the pod cgroup, so the 40Gi/60Gi
  Burstable pair funds it; the 60 GiB ceiling leaves headroom for tier-copy
  spikes; the disk-placed n-gram table is no addend of either figure
  (resources comment). "PRINT ADJUDICATES: this lane's first hand-scale boot
  owes the VmLck/RSS line" (resources comment).
- Node RAM ceiling (FINDINGS §2/§4 receipts): node 206.3 GiB, kubelet-available
  15.35 GiB, swap 0. The `ram` n-gram alternative is not affordable at this
  face: swift-tp2's table would pin a PRIVATE locked copy per rank, 38.15 × 2 =
  ~76.3 GiB against 15.35 GiB available — 5× over (FINDINGS §3). Disk stays.

## Session count vs window

Pool capacity is the printed 5268440 tokens (FINDINGS §4 `I kv:` line). Derived
arithmetic off that print (arithmetic shown; the re-enable print adjudicates):

| Window | Full-length sessions the pool backs (5268440 / window) | Worst case 16 x window | Coverage |
|---|---|---|---|
| 1048576 (shipped) | 5.0 (print headline) | 16777216 tokens | 31% (print headline) |
| 524288 | ~10.0 | 8388608 tokens | ~63% |
| 262144 (family figure) | ~20.1 | 4194304 tokens | 100% |

- The binding constraint at the shipped 1M window is the VRAM pool, not `np`:
  16 authored sessions x full window is 3.2x the pool. At realistic contexts
  (observed 257k tokens and growing; FINDINGS prices the class at ~250k-500k
  per session) the pool's raw token capacity is ~10-21 sessions, so `np 16`
  binds before the pool does — until accumulated contexts push live sessions
  toward full length, at which point "the pool + 32 GiB LRU host tier begin
  evicting live sessions" (FINDINGS §4).
- FINDINGS §4's inference (marked as the one mapping step in its source): the
  owner's "round 4-5" pain is swift-tp2's ~5-session full-length ceiling
  arriving at realistic, not full, per-session contexts.
- Host tier in session terms: 4820388 parked tokens = 4.6 full-length-session
  equivalents, or ~19 sessions at the ~250k observed context class
  (derived off the print's entry count; print adjudicates).
- The RAM-free levers FINDINGS §4 names for this lane: `RADIANCE_MAX_MODEL_LEN`
  (window) and `RADIANCE_MAX_NUM_SEQS` (np). The i8→i4r lever does not apply —
  the lane is already i4r.

## Verdict on the headroom suspicion

What the sources settle: at the shipped 1M window the lane is pool-bound —
31% worst-case coverage, 5.0 full-length sessions, host tier unable to raise
live capacity (measured prints). There is NO headroom at full-length sessions;
the suspicion reads the other way at that operating point. Headroom DOES exist
at shorter accumulated contexts (np 16 binds before the pool at sub-250k-token
sessions), and the window lever prices clean: 262144 makes the 16-seq worst
case fully covered by the same pool.

What the sources do NOT settle, left OPEN for the re-enable boot print: which
VRAM face binds (29.30 declared vs 31.86 usable), whether the 18.45 GiB growth
headroom and the MTP drafter's windowed rows fit the buffers at depth 3, the
VmLck/RSS pin against the 40Gi request, and whether the post-prune fleet
(single UP lane swift-tp1 on W7900, pair exclusivity now against nobody) changes
the boot geometry. Per the boot-print law, those are prints, not guesses — the
`I kv:` line, the tier line and the VmLck/RSS line of the first hand-scale boot
are the receipt, and they feed any owner re-pin leg (the `guaranteedMemoryGi`
precedent).

## What this analysis informs

- A future swift-tp2 re-enable leg: the window/np levers above, priced, ready
  for the boot print to adjudicate.
- An MTP sizing leg on the swift pair: depth 3 is authored on both siblings
  (swift-tp1 per AD-437 Q6; swift-tp2 by its own env); the drafter's KV rows
  ride the same `I kv:` print.
- NOT this card: swift-tp2 rescales to 0 in C01 regardless of any figure here.

## Sources

1. `services/gpu/prod/values.yaml` — `radiance-swift-tp2` subtree (env,
   resources, comments), `radiance-swift-tp1` subtree (pack facts, MTP Q6),
   `radiance-flash-tp1` / `radiance-flash-tp2` subtrees (host-pool + tier
   precedent comments). Read at this worktree HEAD post-C01, anchored by
   content per DECISIONS.md convention.
2. `.agents/plans/2026/2026-12-chore-radiance-tp2-containers/FINDINGS.md` §2-§4
   — the swift-tp2 / flash-tp1 boot prints, node-RAM receipts, n-gram pricing,
   the "round 4-5" inference and the RAM-free lever list.
3. `.agents/plans/2026/2026-12-chore-gpu-model-fleet-cleanup/RESEARCH.md` —
   §4 per-token derivation method (glimmer figures are method precedent for a
   different model), boot-print law, i4r/i8 memory pricing cited to the prints.
4. `.agents/notes/radiance-second-gpu-tp2.md` §8 — RQ1 standing law (pin to
   the startup receipt, not to any per-token constant).
5. `.agents/notes/radiance-multi-instance-roster.md` — D52 i8→i4r family
   precedent (40.31 → 20.31 KiB/token pre-sharding, window ~2x), D54
   session-count ruling lineage.
6. `charts/radiance/tests/radiance_testlib.py` — q435-tp2 geometry pricing
   (~0.63 GiB/rank at 262144 vs ~13.1 GiB/rank at 1M), memory-band ledger
   (swift-tp2 40Gi/60Gi), `guaranteedMemoryGi` 110 HELD (P11).
7. `CARD.yaml` — the card's ANALYSIS-leg text and rescale mandate.