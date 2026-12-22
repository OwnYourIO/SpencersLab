# Radiance multi-instance roster — the claimants on the `amd.com/gpu-r9700` + `amd.com/gpu-w7900` pools (gpu)

> **Posture (read first).** This is the ticket `2026-11-feat-radiance-multi-instance`'s
> **single prose authority** for the radiance inference roster: who holds claims on the
> GPU pools, what each lane serves, what may run together, and how the
> board routes to all of it.
> [2026-11-30 cf-161 C04 — dated: the note now speaks TWO pools. The TP1 lanes
> (radiance-q27, radiance-flash-tp1) claim the single-card W7900 pool
> `amd.com/gpu-w7900` — the 7448/00 patched-table row per the owner Q5 ruling:
> pair ASSUMED without a pre-landed lspci paste, the node's advertisement at
> deploy verifies it, lane-UP waits for that print (compute-and-go, Q6: the
> first boot print IS the receipt). The TP2 tier holds the two-card
> `amd.com/gpu-r9700` pool alone: the repoint frees BOTH R9700s for it, so
> at-most-one-TP2-UP now books the whole pool-of-two, and at most ONE TP1 lane
> is UP at a time (claim 1 of 1 each, same card).] [2026-12-10 cf-161 D55 owner
> rulings, dated: the TP2 tier gained its sixth member and its third model family —
> `radiance-q435-tp2` puts the Qwen 4 35B A3B family on the R9700 pair at 2 of 2, so
> the R9700 pool is six-way exclusive now (exactly one of its six claimants UP) while
> the W7900 tier and its three claimants are unmoved. The lane rests at replicas 0 by
> ruling and boots only on a hand-scale, so no default boot of this fleet exercises
> the pair law.] [2026-11-28 cf-160 C02] **The fleet relocated to the GPU
> cluster**: the R9700s moved with the VM, so the pool, the four main releases, their
> peers hops and this table's Application names (`gpu-radiance*`) all live on `gpu` now —
> `services/gpu/prod/values.yaml` is the tree this note is tied to. The shipped table was
> re-derived from that file on 2026-11-28, and `tests/notes/radiance-roster.sh` T2
> re-derives every claim count, replicas value, served id and memory pair from it at
> every run — a note that drifts from the tree is red by construction, so this document
> is machine-tied to the values file, not to anyone's memory. Sibling docs: the fn
> acceptance runbook (`.agents/notes/radiance-on-target-acceptance.md`), the q27 boot
> console (`.agents/notes/radiance-q27-boot.md`), the second-card plan
> (`.agents/notes/radiance-second-gpu-tp2.md`).
>
> Pool-name law (DECISIONS §Conventions): the live claim names are
> `amd.com/gpu-r9700` (product field `r9700`, renamed 2026-11-22 per D21) and,
> since the cf-161 C04 W7900 wave (owner Q5 ruling 2026-11-30),
> `amd.com/gpu-w7900` (product field `w7900`, 7448/00). The retired
> `-1`-suffixed pool name is never spelled contiguously in this note — the live name is
> a prefix of the retired one, so any contiguous literal would trip the C01 zero-stale
> sweep on this file itself.

## The roster — seven claimants, one pool of two

[2026-12-10 cf-161 D55 owner rulings, dated: this heading counts SEVEN claimants on
ONE pool; the table below now carries NINE rows and TWO pools. The ninth,
`radiance-q435-tp2`, joins the two-card `amd.com/gpu-r9700` pool as its SIXTH
2/2 claimant and the pool's first qwen4 pack, so the pool-of-two law reads the
same with more names in it — exactly one 2/2 claimant UP, the other five blocked
on the claim. The `amd.com/gpu-w7900` tier stays THREE claimants at 1/1 each, and
the fleet boots TWO releases by default (`radiance-long-context`, `radiance-q435`)
with SEVEN resting at 0.] [2026-12-13 cf-205 D-P44 owner ruling, dated: that
boot pair is now era record — the fleet boots TWO releases by default
(`radiance-flash-tp1`, `radiance-swift-tp2`) with NINE resting at 0; the four
row cells below move with the bytes in the switch's own commit.]

[2026-11-30 cf-161 C04, dated: the pool grammar is now TWO pools — the
six claimants below hold `amd.com/gpu-r9700` (2 cards, the TP2 tier) or
`amd.com/gpu-w7900` (1 card, the repointed TP1 tier). The cells name which;
the steady-state rows carry the W7900-wave corrections.]
[2026-12-01 cf-161 C04, dated: "six claimants" above is the W7900-wave count —
the grammar now binds SEVEN: radiance-long-context lands as the seventh
claimant and the TP2 tier's fifth lane, its row carries the cells and the
steady-state table carries its bookings.]
[2026-12-08 cf-161 D40 owner ruling, dated: the heading's count is now the era
record — the grammar binds EIGHT claimants and THREE lanes on the one-card
W7900 pool. `radiance-q435` (Qwen 4 35B A3B, TP1, `amd.com/gpu-w7900`) lands as
the eighth, and it is the first row whose Replicas cell reads 1 in its LANDING
COMMIT BY OWNER RULING (D29 and D35 raised two existing rows from 0 to 1 by
ruling in later commits, not after a scale act). Because it claims the same single
card as `radiance-q27`, the two rows ALTERNATE — this lane UP is that lane at
REST, and the sync carrying this row re-applies 0 to a hand-scaled q27. The
heading text above stays as it shipped; this bracket is the count's home.]
[2026-12-08 cf-161 D45 owner ruling, dated: `radiance-q435` boots at spec 0 —
DRAFTING OFF pending the engine row. The stock-2.7.0 boot resolved every expert
band and refused ONE device band, the DFlash2 drafter's own `attn_paged`
(head_dim 128, gqa 8, window 2048, i8), for which libr3d at 2.7.0 registers no
row at any q_len (RESEARCH ROUND 12); depth 0 is the only byte whose drafter is
never declared. Drafting returns with the 2.7.1 image carrying the h128/gqa8
windowed rows, by the pair: image bump plus depth 0 -> 7, and U-58 is re-scoped
to that tag. This table has no draft/spec cell, so this bracket is where that
truth lives.]
[2026-12-08 cf-161 D46 owner ruling, dated: the boot census of the row above is
back to TWO of EIGHT — `radiance-long-context` (the one 110+-class boot) and
`radiance-q435` (the dated small-class boot-now) — and SIX rows rest at 0. The
lane also authors one env byte no other row carries: `RADIANCE_HC_WRITE_READ`
"0", which runs the fused hyper-connection pair unfused because the RDNA3 kernel
library has no bf16 row for it and the mapped tier cannot widen the gain that op
pins (RESEARCH ROUND 13). This table has no env cell, so this bracket is that
truth's home; the row's Replicas cell and its last column carry the boot.]
[2026-12-09 cf-161 D48 owner ruling, dated: the "one env byte" above is that
ruling's count and reads FIVE today — the hc switch plus the vendor sampling set
this lane authors (`RADIANCE_TEMPERATURE` 1.0, `RADIANCE_TOP_P` 0.95,
`RADIANCE_TOP_K` 20, `RADIANCE_MIN_P` 0.0), which compose the engine's own
`temp` / `top-p` / `top-k` / `min-p` keys at the model entry [S145][S151][S149].
Still no env cell in this table: the sampler truth lives in that row's last
column, and no sibling lane authors a sampler byte, so no other row's numbers
move.]
[2026-12-12 cf-255 owner batched-round answers, dated: the heading's count is
now the era record twice over — the grammar binds ELEVEN claimants and FOUR
lanes on the one-card W7900 pool. The STOCK Swift Qwen4-35B-A3B IQ4R PAIR
lands as the tenth + eleventh rows: `radiance-swift` (TP1, `amd.com/gpu-w7900`,
the fleet's first STOCK-Swift lane) joins the W7900 alternation as its FOURTH
claimant, and `radiance-swift-tp2` (TP2, `amd.com/gpu-r9700`) joins the
two-card pool as its SEVENTH 2/2 claimant — both PARK at replicas 0 (disk
deferred: boot + PVC expansion are post-review owner legs, DECISIONS cf-255
"disk"), so the fleet still boots TWO releases by default (`radiance-long-
context`, `radiance-q435`) and NINE rest at 0. [2026-12-13 cf-205 D-P44 owner
ruling, dated: that clause is era record — the fleet's TWO default boots are
`radiance-flash-tp1` and `radiance-swift-tp2` now, this very lane among them
("Swift TP2 (feeds the 30 agents)"), while `radiance-long-context` and
`radiance-q435` are evicted to rest by pool exclusivity and NINE still rest
at 0; the pair's cf-255 disk/PVC owner legs ride the swift-tp2 boot.] The
pair stages the SAME
djeddyau 2.9.0-built IQ4R pack byte-for-byte (shared marker — one REAL fetch
at the first boot of whichever lane comes up, the q435 pair precedent), the
owner's 1M window on BOTH, KV i4r, catalog trios 1 / 0 / 0 (the FIFTH named
no-cheap-queue lane, urgent rung 1 shared by the PAIR by the mirror precedent).
The TP2 sibling is TERMINAL at 1M — no context-window-fallbacks hop — and
claim-exclusive of every other 2/2 claimant. This table has no spec/env cell,
so those truths live in each row's last column.]

[AD-437 C01 (owner card 2026-12-21), dated — THE FLEET PRUNE. Eight releases
are DROPPED (roster entry + lane subtree + claims): `radiance`,
`radiance-q27`, `radiance-q27-tp2`, `radiance-q27-i4r`, `radiance-i4r`,
`radiance-q435`, `radiance-q435-tp2`, `radiance-nemochonk-tp2`. Two are
RENAMED under the modelname-tp law with the Q3 served-id cascade:
`radiance-long-context` -> `radiance-flash-tp2` (served id
`qwen3.8-flash-next-radiance-tp2`, window 524288 + yarn:2, replicas 0) and
`radiance-swift` -> `radiance-swift-tp1` (served id
`swift-qwen4-35b-radiance-tp1`, native window 1048576, replicas 1 — the
fleet's single UP TP1, W7900 single-card alternation, MTP depth 3 authored,
boot-print adjudicated). The rescale rests `radiance-flash-tp1` (1 -> 0)
and `radiance-swift-tp2` (1 -> 0); `radiance-swift-flash-tp2` stays parked
at 0 (pack PLACEHOLDER, AD-401 C05). The SURVIVING roster is FIVE lanes:
`radiance-flash-tp1`, `radiance-flash-tp2`, `radiance-swift-tp1`,
`radiance-swift-tp2`, `radiance-swift-flash-tp2`. Every row, bracket and
steady-state cell above that names a dropped or pre-rename key is the era
record of this prune's before-state; open-webui now rides the litellm
front (gpu-litellm:4000), and the peers hops retire with the C04 prune.]

[AD-437 C21 (owner batched answer 2026-12-22, DECISIONS :62, dated — THE
RELEASE RENAME. Round 5 drops the radiance word from the RELEASE identities
too: the five C01-renamed lanes are now `flash-tp1`, `flash-tp2`, `swift-tp1`,
`swift-tp2`, `swift-flash-tp2` (roster keys + subtrees), their Service hosts
`gpu-<key>` — `gpu-radiance-*` is gone — and the served ids lost the word with
C20 (`qwen3.8-flash-next-tp1`/`-tp2`, `swift-qwen4-35b-tp1`/`-tp2`,
`swift-flash-tp2`); the C01 cells above keep their spellings as the dated
record. The appset name law alone would render a renamed release's Service as
`gpu-<key>-radiance` (the chart name suffixes a release that no longer contains
it — the clean-keyed glimmer pair shows it live); each renamed lane subtree
therefore pins `app-template.global.fullnameOverride` to the exact host. The
glimmer pair's keys were already radiance-free; the engine word stays (chart
`radiance`, `/models/radiance/`, `RADIANCE_*` env names, `job=radiance`).]

[AD-437 RQ9 (owner ruling 2026-12-22, DECISIONS :69, dated): REVERSES the
C21 rider above — ArgoCD app names KEEP radiance. The five roster keys and
their subtrees return to radiance-flash-tp1, radiance-flash-tp2,
radiance-swift-tp1, radiance-swift-tp2 and radiance-swift-flash-tp2, the
Service hosts to gpu-radiance-*, and the five fullnameOverride pins are
deleted (the release contains the chart word, so the bare host renders
unpinned). The C21b swift-flash fill STANDS under the restored key. The
glimmer pair's C21b pins also go: unpinned, the fullname law renders
gpu-glimmer-*-tp2-radiance and the litellm glimmer rows re-spell to those
hosts. The C21 rider above stands as dated history of the reverted shape.]

[radiance, radiance-q27, radiance-flash-tp1, radiance-q27-tp2] — four releases off
the one `charts/radiance` chart, per the roster `chart:` override — relocated as-is
with the fleet (cf-160 batched Q8: parked lanes move parked, fn moves live);
`radiance-q27-fp8v4`, the fifth radiance release, stays on the unmerged branch
(U-6 owns its move) [2026-11-30 cf-161 C02, annotate: the 2.x engine carries no
fp8_v4 dtype at all and the Q ruling's KV pair is i8+i4r — this branch-held lane's
premise retired with the re-anchor; its slot re-freezes with the lane's own chunk,
which lands the replacement fifth-lane byte here] [2026-11-30 cf-161 C03, the byte
landed: the slot is filled by `radiance-q27-i4r`, the smaller-KV TP2 lane — U-6's
fifth-lane geometry rebased onto gpu and converted to the 2.4.1 KV pair, the dead
branch's dtype id retired with it and naming no live surface]; `strata` exits this pool — it stays APU-side on gpu-ai, its
R9700 claim retiring with cf-160 C04. Values below are the shipped renders from
`services/gpu/prod/values.yaml`; the served id rides the `RADIANCE_SERVED_ID` env
entry (the D43 shape — the compose wrapper, not an args list, carries it to the
engine). [2026-11-30 cf-161 C02, annotate: on the 2.4.1 engine that carrier renders
the engine's YAML config instead of composing flags — the id reaches the config as
its `models:` entry key, and `RADIANCE_KV_CACHE_DTYPE` joined the required env every
lane authors (no chart default).] The memory pairs are the batched Q9 re-pin table (cf-160, 2026-11-28): the
numbers against the 150 GB gpu-VM premise — 139.7 GiB total, ~137.5 allocatable-class,
~25 GiB resident-system budget, ~112.5 usable for one big GPU pod — receipt-gated by
the U-1 `free -m`/allocatable print before any sync.

| Claimant (roster key) | Claim | Replicas | Served id (`RADIANCE_SERVED_ID`) | Memory req / limit | Application · Service | peers hop | UP at what cost |
|---|---|---|---|---|---|---|---|
| `radiance` | 2 | 0 | qwen3.8-flash-next-radiance | 110Gi / 110Gi (Q9 RE-DERIVED, not inherited: 110 + ~25 ≈ 135 ≤ 137.5) | `gpu-radiance` | http://gpu-radiance.default.svc.cluster.local:8000 ([2026-12-03 cf-161 D28, dated: the ROUTE FLIPPED — the llama-swap peers.radiance hop now proxies `gpu-radiance-i4r` by owner ruling; this fn svc keeps its lane DNS but the router no longer references it, and it was endpointless at the flip (the fleet id 502ed). Cell stands as the lane's own address fact.]) | THE live steady state — UP the pair holds BOTH cards, so every other radiance lane Pends while it is UP: CLAIM-blocked (2 of 2), never RAM-blocked, on the new node — pool: `amd.com/gpu-r9700`. [2026-12-03 cf-161 D29, dated: the git default moved 1 -> 0 — the D28 route sits on i4r, so fn RESTS by default (matching the endpointless live read); scale-up stays the deliberate owner act under the switch law. Pre-D29 this row's replicas cell read 1.] |
| `radiance-q27` | 1 | 0 | qwen3.8-27b-radiance | 20Gi / 40Gi ([2026-12-03 cf-161 D27: the band move ruled — option B of the D26 hold, 24Gi -> 40Gi — and the tier flip follows, 4096 -> 16384. FUNDED: printed budget 28-32 GiB (tier 16 + slot store ~11.25 at the fallback seqs 8 + base ~1-5) inside 40 with ~8 GiB slack, boot print adjudicates under the D30 print-vs-cgroup law. SCHEDULE: 110 + 40 = 150 > ~140 allocatable — a q27 lane beside any 110-class lane is now SCHEDULE-BLOCKED (24Gi fit marginally); deliberate scale-up discipline is load-bearing for scheduling, not just KV. One clear statement lives at the radiance-q27 lane's D27 bracket in services values.] [2026-12-05 cf-161 D32/D33, dated — epoch-B recompute of that statement: the gpu guest was enlarged to 172.65 GiB (capacity/allocatable 181035592Ki; allocatable-class ~171, not ~140; U-35 owner-confirmed physically backed). The law stands, the sums move: i4r-at-120 + a q27-at-40 pair (160) is SCHEDULABLE again on the RAM face; any two 110+-class lanes stay blocked; the deliberate scale-up discipline is UNCHANGED. The 150 > ~140 wording above is the ~140-era record.] [2026-12-05 cf-161 D36, dated — CO-BOOT LAW CORRECTION of that epoch-B rider: the (160) verdict priced only the two lanes and dropped the co-tenant term every other row carries. The node books 22.60 GiB of standing requests across 46 non-radiance pods, so the live row is 120 + 40 + 22.60 = 182.60 against 172.65 allocatable — NOT schedulable; the pair fits only a node with its co-tenants drained (160 ≤ 172.65). EXPLORE §D36 holds the census.] [2026-12-07 cf-161 D39-B, dated: owner ruling B ("Do 20GB") plus its same-day SCOPE AMENDMENT (DECISIONS D39) split this row — request 20Gi beside the held 40Gi limit, Burstable BY RULING, the trio's one band law now. Reservation-face consequence: the D36 co-boot row re-derives 120 + 40 -> 120 + 20, and 120 + 20 + 22.60 = 162.60 ≤ 172.65 — an 110+-class lane + q27 co-schedule again UNDRAINED on the REQUEST face; the limit face and the print-vs-cgroup law are untouched. The funded ledger and the live statement ride the radiance-q27 lane's D39-B bracket in services values; the D27-D36 cells above price the 40/40 era and stand as its record.] Pre-D27 record — pack + KV headroom — the pack byte moved with cf-161 C02: the served 27B pack is now the IQ8R-DFlash replacement, 28.76 GiB on disk vs the 18.05 GiB MXFP4 container it replaced, which 2.x refuses at startup; the 24Gi RAM band is the D10/Q9 hold and the boot print adjudicates it against the bigger pack) [2026-12-08 cf-161 D43 owner ruling, dated — THE LIVE PACK for this row: the lane stages `qwen3.8-27b-iq4r-l-v4.rad`, 18,700,496,896 B = 17.42 GiB, lfs `d57d1428…8ae4` — the v4 ladder's i4r rung at its large (-l) depth. D40's iq8r-v4 cell (27.58 GiB) and the C02 dflash cell above it are era record; the two TP2 siblings still fetch the dflash file by the same non-move ruling. The drop returns 10.17 GiB of weights and leaves about 11 GiB more card face under the unchanged 262144 window, the drafter rides merged inside the rung, and kv i8 / the 20Gi-40Gi band / the served id / replicas 0 all stand — the boot print still adjudicates.] | `gpu-radiance-q27` | http://gpu-radiance-q27.default.svc.cluster.local:8000 | pod-swap lane: fn DOWN first (claim-math, not the old pool-of-one), then UP; 502-loud while parked; the flash-TP1 + q27 pair below is the co-boot row Q9 unlocked — [2026-11-30 cf-161 C04: pool `amd.com/gpu-w7900`, the single-card W7900 repoint (Q5 ruling, deploy advert verifies, lane-UP gated); fn DOWN first still holds but now on RAM (110 + 24 + ~25 > 137.5) [2026-12-03 cf-161 D27: pairs at 40Gi now — 110 + 40 + ~25, same block stronger], not claims — the pools are separate since the repoint; the co-boot pair below is CLAIM-blocked] |
| `radiance-flash-tp1` | 1 | 1 | qwen3.8-flash-next-radiance-tp1 | 110Gi / 110Gi (same ~66 GiB-class working set as fn) | `gpu-radiance-flash-tp1` | http://gpu-radiance-flash-tp1.default.svc.cluster.local:8000 | fn DOWN first (2+1 over a pool of 2); alone on the pool it fits; WITH q27 it is the new YES row: 110 + 24 = 134 ≤ 137.5 (was "RAM-wise NO at held values" on the gpu-ai node); 502-loud while parked — [2026-11-30 cf-161 C04: pool `amd.com/gpu-w7900` (single card, the Q5 repoint). The WITH-q27 YES row is history: both TP1 lanes now claim the ONE-card pool, so 1+1 > 1 and at most one TP1 is UP; fn + this lane spans pools — claim-schedulable, RAM-blocked at 110 + 110 + ~25 > 137.5] [2026-12-13 cf-205 C12 owner ruling D-P41, dated — SERVE-FACE RECONFIG: this lane now authors the doubled window — `RADIANCE_MAX_MODEL_LEN` 524288 with `RADIANCE_ROPE_SCALING` yarn:2 beside it (the fleet's SECOND rope byte; the flash-next pack trains at 262144 and YaRN x2 doubles what it serves, the depth lane's own extension at TP1). TP1+rope is a NEW fleet combination: boot-print-adjudicated, the boot an OWNER leg; the lane stays PARKED at 0 and the litellm lane row rides the same 524288 rung (chain source moves to the 1M group by the rung VALUE law; the raw catalog trio keeps the family rung per D-P43).] [2026-12-13 cf-205 D-P44 owner ruling, dated — BOOT-STATE SWITCH: Replicas 0 -> 1, this lane is now the fleet's exactly-ONE-110+-class boot (the identity moves here from `radiance-long-context`, the law itself preserved) and it evicts `radiance-q435` from the single W7900 card in the same commit — at most one 1/1 claimant UP. TP1 + 524288 via yarn:2 is a FIRST boot of an adjudicated shape: boot-print-adjudicated, receipt an owner leg, loud 502 until UP; the parked sentences above are era record.] |
| `radiance-q27-tp2` | 2 | 0 | qwen3.8-27b-radiance-tp2 | 20Gi / 40Gi ([2026-12-03 cf-161 D27: 24Gi -> 40Gi under the band ruling; tier 16384. Ledger + schedule statement at the radiance-q27 row — same ruling, pointed to.] [2026-12-07 cf-161 D39-B AMENDMENT, dated: the scope amendment extends ruling B to this lane — 20Gi request / 40Gi limit, Burstable BY RULING, trio-symmetric; the quoted claim pair stays EQUAL 2/2 and the lane rests at 0 replicas, so the split moves no live pod; the one statement rides the radiance-q27 lane's D39-B bracket in services values. The D27 cell above is its era record.] Pre-D27: unchanged conclusion, new node home) | `gpu-radiance-q27-tp2` | http://gpu-radiance-q27-tp2.default.svc.cluster.local:8000 | takes BOTH cards alone (2 of 2) — everything else must be DOWN while it is UP. [2026-11-23 C02, RESEARCH V5/S10 — the second-card cost, corrected]: the host-RAM pin is UNCHANGED (7.89 GiB pinned in BOTH the TP1 and TP2 rows) but the card-VRAM pool grows ~3x (12.48 → 40.08 GiB, ~199k → ~663,600 tokens at the ~64 KiB effective cost) — the second card buys KV headroom and speed at a wiring overhead (1.67x), not a host-RAM story. [2026-11-30 cf-161 C04: pool `amd.com/gpu-r9700` unchanged — the TP1 repoint frees BOTH R9700s for the TP2 tier; a q27-TP2 beside the TP1 q27 lane is a spans-pools row, see the steady-state table] |
| `radiance-q27-i4r` | 2 | 0 | qwen3.8-27b-radiance-i4r | 20Gi / 40Gi ([2026-12-03 cf-161 D27: the band ruling lands this pair at 40Gi, tier 16384 — statement at the radiance-q27 row.] [2026-12-07 cf-161 D39-B AMENDMENT, dated: the scope amendment extends ruling B to this lane too — 20Gi request / 40Gi limit, Burstable BY RULING, trio-symmetric; the claim pair stays EQUAL 2/2, 0 replicas, no live pod moves; the reservation face of the co-boot rows re-derives as on the q27 row, and the LIMIT face keeps the watch-the-print reason the D27 rider names. The statement rides the radiance-q27 lane's D39-B bracket in services values.] Pre-D27 record: the Q9 band HELD by D10 — the smaller KV is a reason to watch the boot print, not a reason to pre-shrink the pair) | `gpu-radiance-q27-i4r` | http://gpu-radiance-q27-i4r.default.svc.cluster.local:8000 | the fifth release (cf-161 C03, owner Q4 ruling 2026-11-30): the same q27 TP2 geometry and pack as the row above, with the smaller-KV class — the lane's whole authored difference is its passed-in `RADIANCE_KV_CACHE_DTYPE` (i4r here, i8 on the twin). Takes BOTH cards alone like its twin, so the two TP2 variants are ALTERNATIVES: at most one TP2 lane UP (2 + 2 > 2), and 502-loud while it rests. Replaces the branch-held fp8v4 row this slot held pre-conversion (cf-161 C02 retirement record above; that dtype id names no live surface). [2026-11-30 cf-161 C04: pool `amd.com/gpu-r9700` unchanged — the freed-two arithmetic above governs this tier] |
| `radiance-i4r` | 2 | 0 | qwen3.8-flash-next-radiance-i4r | 120Gi / 120Gi ([2026-12-05 cf-161 D32/D33, dated: the band move ruled — owner "raise the limit", 110Gi -> 120Gi, U-35 confirmed the enlarged 172.65 GiB guest physically backed. 120 MANDATORY, not optional: with the n-gram PLE table RAM-resident (RADIANCE_NGRAM_PLACEMENT ram this wave) runtime anon lands ~111 GiB and the >= 4 GiB PIN slack fails at 110; the new boot print must show pinned ~= 110 class. Host pool 24576 + prefix tier 16384 UNTOUCHED per ruling; boot +12-40 s, decode +2-8% best ~3%; Recreate on sync, boot print adjudicates.] Pre-D33 record — fn's band MIRRORED by D12 — same pack, pool and posture, so the printed-budget price was fn's price; the boot print adjudicates this lane's own figure, and the smaller KV is again a reason to watch the print, not to pre-shrink) | `gpu-radiance-i4r` | http://gpu-radiance-i4r.default.svc.cluster.local:8000 | the sixth release (cf-161 C03 rework round, D12): fn's flash KV sibling on the byte-identical pack — fn's native 262144 window with NO rotary override authored; the lane's two authored leaves are its passed-in `RADIANCE_KV_CACHE_DTYPE` (i4r here, i8 on fn) and its own served id, counted inside this pair exactly as the q27 pair above counts its own — pair-scoped, never fleet-scoped. [2026-12-02 owner ruling, dated: a THIRD authored leaf joins this row — `RADIANCE_MAX_NUM_SEQS` 12, the lane's admission raise on the owner's live observation (scaled up, admission stalled at 4 running with the KV pool at ~33%); the pool math is unchanged and the worst-case full-length overcommit is accepted by owner observation, and by the D-16 per-lane law this env moves only THIS lane's receipt-gate bar, to 12 — every lane that authors nothing still rides the fallback 8.] [2026-12-03 cf-161 D26, dated: that same env moves 12 -> 20 (owner "allowed sessions 20" on the serving lane; the live boot print names the knob the ceiling); by the same D-16 law the lane's receipt bar follows to 20 and the auto-derivatives grow with it — queue 96 -> 160, max-n 20, checkpoint slots toward ~180 against the ~1/8-host-RAM cap, the boot print adjudicating the true slot count and its ~+8.4 GiB pinned figure. The predicted ~8.4 print STILL refuses the bar: the PROVISIONAL-open disclosure stands, digits updated, closed only by the owner's dated act. The lane's fleet prefix bytes pair-move with fn's too — tier 4096 -> 16384 (lands inside the 110Gi band's printed budget, the stores charge the pod cgroup; +12 GiB host per booted lane, global not per-tp) and the new TTL channel authored 0 — so the row's authored-leaf count stays three.] Takes BOTH cards alone like fn, so fn + this lane never co-boots: claims 2 + 2 > 2 first and RAM 110 + 110 + ~25 > 137.5 besides; at most one TP2 lane UP, 502-loud while it rests. Its acceptance bar is the STRICT one (D13): the printed M must EXCEED fn's printed figure — beating the live number, not just meeting the fallback 8, is the pair's point; the ruled miss-response stays the one-line `RADIANCE_KV_CACHE_DTYPE` edit to i6r plus a DECISIONS line. Pool `amd.com/gpu-r9700` FORCED (plan D10: the node advertises no W7900 key). Shipped UNROUTED: no catalog row carries the id yet, so the peers floor 1 is inert — C04 lands the trio and flips floor and rows together (D18). [2026-12-01 cf-161 C04, dated: ROUTED — the trio landed with this wave carrying the ruled rungs 4 / 0 / 0 (D18's swap) and the hop's floor byte flipped 1 to 0 in the same commit; the UNROUTED sentence above is history.] [2026-12-03 cf-161 D29, dated: the git default moved 0 -> 1 — this lane carries the fleet-default public id since the D28 flip, so it BOOTS by default; PROVISIONAL-open by owner design, the U-line receipt stays the watch. Pre-D29 this row's replicas cell read 0.] [2026-12-05 cf-161 D32/D33, dated: the pair is 120Gi/120Gi since the RAM-placement ruling — the co-boot RAM sum above reads 120 + 110 + ~25 now, verdict NO unchanged. D33-wave PRE-LEG (owner read at this lane's post-sync boot): the boot must echo the placement line with ram, show NO mlock2/RLIMIT refusals, cost +12-40 s over the disk-era class, and read VmLck at GiB scale — that GiB-scale VmLck IS the D18 node drop-in's receipt (the drop-in landed; its acceptance was no-warning plus pinned-GiB — EXPLORE §D32).] [2026-12-05 cf-161 D34 owner ruling, dated (same-day remedy: the env is RETIRED, not authored-at-8): the seqs env moves 20 -> 8 and the line is then dropped — 8 EQUALS the FORM fallback and under the ENV_DEFAULTED law a fallback-equal byte authors nothing (the D-20 re-override trap), so the lane now carries no seqs line and all seven lanes boot seqs 8 by omission. Owner CAPACITY ruling after the live saturation event (23:05:00Z / 16:05 local: KV pool 100% at 18-20 slots; 3 sequences preempted by full recompute plus prefix-cache entries erased with no host copy; cards flat 12-15 ms — scheduler, not GPU; aggregate decode 200-260 -> 72-86 tok/s; queue mean 48 s, TTFT mean 1076 s; 4 client disconnects incl. a 243k-token prompt at gen=0; self-recovered 23:25Z). 8 slots at the event mean ≈ 43% of the pool — the event class becomes impossible; worst case 8 × 262144 still ~12% overcommitted unless freed per-seq state returns, the boot print adjudicating (derived M ~8.4). The receipt bar resolves 8 from the fallback and the ~8.4 print likely CLOSES the PROVISIONAL-open. Auto-derivatives: queue 160 -> 64, max-n 8, checkpoint slots 180 -> 72 (~11.7 GiB less pinned host). The seqs value leaf vanishes from the pair fold — the fallback composes the one seqs byte on both members — value leaves now {kv-cache-dtype, ngram-placement}. The 120Gi band STAYS 120Gi unless the owner re-rules: at 72 slots ram-era runtime anon lands near ~99 GiB and the >= 4 GiB PIN slack is comfortably met even at 110 — the 120-MANDATORY arithmetic above is the seqs-20-era record; the boot print adjudicates the PIN row either way.] [2026-12-05 cf-161 D35 owner ruling, dated: replicas 1 -> 0 — after the D34 real-workload days this lane RESTS and the default-boot identity moves to radiance-long-context (exactly-ONE-110+-class-boot law PRESERVED, fn stays 0); this row's replicas cell read 1 pre-D35. The lane's shape rests intact — 120Gi pair, ngram ram, and seqs RE-AUTHORED at 4: the owner caps it below the fallback ("on a real workload performance degrades after that"), the ENV_DEFAULTED law requires the line at sub-fallback values, the receipt bar follows to 4, and 4 slots makes the 23:05Z saturation class structurally impossible per-lane. Booting this ram shape now needs a manual owner scale-up; while it rests its dedicated hop peers.radiance-i4r answers the loud 502, endpointless — the D28-era fn class, symmetric, owner-accepted.] [2026-12-06 cf-161 D37 owner ruling, dated: the seqs env steps 4 -> 3 with its sibling lane's — this row's digit is 3, the receipt bar follows to 3 (D-16), and the fleet reads FIVE lanes composing the fallback 8 with TWO authoring 3; the era chain is 12 -> 20 -> 8 (the fallback-era retirement) -> 4 (D35) -> 3 (D37). At 3 the 262144 window keeps 8 a session — 9 a sequence, so the checkpoint store expects 27 slots (~2.97 GiB) where the seqs-4 shape sat at 36; an expectation, the boot print adjudicates. The lane still RESTS at replicas 0: this shape boots only on an owner scale-up.] |
| `radiance-long-context` | 2 | 0 | qwen3.8-flash-next-radiance-long-context | 120Gi / 120Gi ([2026-12-05 cf-161 D36 owner ruling, dated: the pair moves 110Gi -> 120Gi with this lane's own RAM-placement ruling — `RADIANCE_NGRAM_PLACEMENT` ram, and because this is the lane that BOOTS, the fleet's FIRST ram boot. The move is the owner's CHOICE (D36-A), not arithmetic: the ram-era printed pin ~= 93.8 GiB (host pool 25.19 + prefix tier 16.00 + the auto checkpoint store 4.40 — 40 slots, 10 a sequence, geometric-backoff keeps 9 at the 524288 window — + step staging 0.50 + the 47.68 table) leaves the >= 4 GiB PIN slack 16.2 GiB deep at 110; 120 buys symmetry with the resting i4r lane and seqs headroom to ~24. Boot +12-40 s; decode +2-8%, best ~3%; host pool 24576 + prefix tier 16384 UNTOUCHED per ruling; the boot print adjudicates. TWO RAM LANES CAN NEVER CO-BOOT — ram pins a PRIVATE locked copy (this pack refuses ram=DIR table sharing), so the exactly-ONE-110+-class-boot law is a hard RAM constraint now. Re-priced: fn + this lane reads 110 + 120 + ~25, radiance-i4r + this lane 120 + 120 + ~25 — verdict NO either way, claims close both first; the 110-class sentences below are era record.] fn's band MIRRORED again by D12 — same pack and posture; the smaller KV and the doubled window change what the context COSTS, not the band it is admitted against; the boot print adjudicates, and the G2 ruling priced this lane's shortfall up front — floor 4, ruling 2026-11-30) | `gpu-radiance-long-context` | http://gpu-radiance-long-context.default.svc.cluster.local:8000 | the seventh release (cf-161 C04, D12/D18): the flash family's DEPTH LANE — fn's geometry and the byte-identical pack with FOUR authored differences: the passed-in kv input (i4r), its own served id, the 524288 window, and the YaRN x2 rotary override that makes it legal. Takes BOTH cards alone like its family, and with THREE 110Gi-class TP2 flash releases no two of them co-boot (the pack's fourth, TP1-claimed radiance-flash-tp1 at 110Gi too, is RAM-closed against each): fn + this lane and radiance-i4r + this lane are each claims 2 + 2 > 2 first, RAM 110 + 110 + ~25 > 137.5 besides; at most one TP2 lane UP, 502-loud while it rests. Its acceptance is NOT the KV pair's strict bar — it is the NAMED accepted-M-shortfall (G2, D4): the print is predicted near 4.2 against the bar 8, the receipt gate records an M inside [4, 8) as an owner-read warning quoting the raw print and refuses below the floor 4; the bar never moves and no derived figure routes (D13's band key set names this lane ONLY). Catalog trio 3 / 0 / 0 (D18's swap; one of the TWO named no-cheap-queue lanes, default 0 == low 0), peers floor 0 landed with the rows; the ladder's tie law closes over the zero-low set pairwise, five new named pairs (D19). Pool `amd.com/gpu-r9700` FORCED (plan D10: the node advertises no W7900 key). [2026-12-05 cf-161 D35 owner ruling, dated: replicas 0 -> 1 — THIS lane is the fleet's DEFAULT BOOT now; the public id qwen3.8-flash-next-radiance routes here via the peers.radiance re-point (D28 echo-only mechanism recited at the hop), so this row's "rests at 0" and "502-loud while it rests" sentences are the pre-D35 era record — the 502 idle class now belongs to radiance-i4r's hop. The lane authors its FIRST seqs line, 4 (below the fallback, ENV_DEFAULTED-required; owner cap after the real-workload days), so the receipt bar follows to 4 — a print near the predicted ~4.2 now CLEARS its own bar and the G2 floor-4 shortfall window quoted above is the pre-D35 bar-8-era record; the boot print adjudicates. The boot-lane identity also makes this pair's fifth authored difference (the seqs 4) live at every default boot.] [2026-12-06 cf-161 D37 owner ruling, dated: this lane's cap steps 4 -> 3 with its sibling's — the line stays authored (3 is below the fallback 8, ENV_DEFAULTED/D-20), its receipt bar follows to 3, and the fleet reads FIVE lanes composing the fallback 8 with TWO authoring 3. Boot-shape expectations at 3, all print-adjudicated: queue 8 x 3 = 24, --max-n at its floor 8, and the checkpoint store ~30 slots at the printed 10-a-sequence rate (the keeps-9 figure is window-driven, not cap-driven) = ~3.30 GiB, so the printed-pin class lands ~= 92.7 GiB where D36 priced ~= 93.8 at 40 slots / 4.40 GiB; the >= 4 GiB PIN slack only widens and the 120Gi pair needs no re-rule. D37 states the print expectation as a ~3.x class against the new bar; the §D36 pool-side ~4.2 is cap-blind — the print, not the prose, decides. This lane BOOTS by default, so the next sync's print IS this row's receipt.] [2026-12-06 cf-161 D38 owner ruling O2, dated: the lane's `RADIANCE_PREFIX_CACHE_MIB` moves 16384 -> 30720 — the park-tier raise for 10 OFFLOADED sessions (the cap 3 stands; DECISIONS D38; the live boot printed 16.00 GiB / 2,039,392 parkable tokens and the tier-FULL LRU retirements were the §D34-class thrash the ruling funds; ~3,823,000 tokens and a ~28-30 GiB tier print expected, ~102 class pin, all print-adjudicated). The D36 cell's "prefix tier 16384 UNTOUCHED per ruling" recitation is that ruling-day's posture — annotated here, never erased; fn and radiance-i4r KEEP 16384 by the same ruling (do not harmonize), so the pair's authored count moves 6 -> 7 with the prefix-cache-mib leaf (radiance_testlib.FLASH_PAIR_LAW, the TEST lane's re-pin) and the band/seqs/pool/store digits above are unmoved by this wave.] [2026-12-13 cf-205 D-P44 owner ruling, dated — BOOT-STATE SWITCH: Replicas 1 -> 0 — EVICTED by R9700 pair exclusivity so `radiance-swift-tp2` can boot in the same commit; the D35 default-boot era closes and the lane rests. Its shape and its ROUTER rows stand UNTOUCHED over a DOWN pod — the fleet-default ids and the chain's 524k-fallback target `lane:flash-tp2-524k` answer the loud resting-lane shape until the pools alternate back; the "BOOTS by default" sentences above are era record.] |

| `radiance-q435` | 1 | 0 | qwen4-35b-radiance | 24Gi / 40Gi ([2026-12-08 cf-161 D40 owner ruling A, dated: requests 24Gi / limits 40Gi — Burstable BY RULING, the shape D39-B set for the 27B trio, with the extended-resource claim pair EQUAL at 1/1. Funded on this lane's own class: the 16 GiB parking tier plus the engine-auto slot store plus the engine's anon working set, order 20-24 GiB; the 19.07 GiB n-gram table is NOT an addend because the lane's disk placement streams it through a bounded 64 MiB O_DIRECT row cache and keeps it out of host RSS (RESEARCH ROUND 8). Node face with the default-boot lane up and the co-tenants in place: 120 + 24 + 22.60 = 166.60 ≤ 172.65 allocatable, so it schedules undrained; a 40Gi request would sum 182.60 and Pend (the D36 class), and a smaller request books the node below what this pod's own class costs. The 40Gi ceiling keeps the printed-pin-vs-ceiling slack law green with room; the boot print adjudicates, as always.)] | `gpu-radiance-q435` | http://gpu-radiance-q435.default.svc.cluster.local:8000 | the eighth release (cf-161 D40, owner batched round 2026-12-08): Qwen 4 35B A3B MoE at TP1 on `amd.com/gpu-w7900` — the fleet's first lane on a pack no other row fetches, and its first native-1M window (`RADIANCE_MAX_MODEL_LEN` 1048576 authored with NO rotary override, because the model is trained that long; the family's second ctx divergence after the depth lane's 524288). Claims 1 of 1 on the SAME card as the two TP1 rows above, so at most one W7900 lane is UP and this row's steady state is the alternation: this lane UP means `radiance-q27` at REST — the tree already renders 0 there, so the sync carrying this row IS the hand-off and re-applies 0 over a hand-scaled q27 (the switch law, unchanged). Replicas 0 is the cf-161 D42 park (owner ruling 2026-12-08, "receipt boot, then park"): the lane booted once and the engine refused startup — 81 trunk op forms resolve to no kernel on gfx1100 and none on the host, the published image bundles no gfx1100 target, and no byte in git changes that at 2.6.0 (RESEARCH ROUND 9: U-45/U-54 CLOSED NEGATIVE for gfx1100, U-46 ANSWERED with the spec byte now 3, U-51's small-bar WARN repeats and stays non-fatal, U-58 is the upstream watch). The pack stays on the face, the catalog row and the hop stay routed, and the row is 502-loud while it rests, like every parked row. Scale-up waits on a gfx1100 image or an RDNA4 slot. [2026-12-08 cf-161 D40, dated — this row as it landed: Replicas 1, the owner's boot-now ruling, the FIRST row in this table whose landing commit shipped it booted by rule (the long-context cell moved 0 -> 1 by the D35 ruling and the i4r cell by D29, both in git and neither by a later scale act); the resting-lane law yielded to it, dated at the lane block, and that yield is the record, not the live state. The receipts it set out to print — the placement line naming the 19.07 GiB table read from disk, the pool-backs line pricing full-length sessions (~12.3 GiB each against ~23.2 GiB of card slack, so under two full windows), the drafter line resolving U-46, and the U-45/U-54 attention-shape read — died at declare, before any VRAM allocation: no figure in this cell is print-adjudicated, and the only print this row owns is the refusal.] [2026-12-08 cf-161 D46 owner
ruling, dated: Replicas 1 again ("set the scale for q435 to 1"), and this time
the byte is what makes the running release permanent — the live deployment is
already hand-scaled to 1 and this Application has no automated syncPolicy, so
the cell reading 0 was an OutOfSync trap the next sync would have settled
downward. The lane therefore boots BY SYNC when this row's wave merges and no
owner scale act is owed. What lifted is not the gap the park answered: the 2.7.0
image clears the kernel scope and then stops at LOAD on the fused
hyper-connection op, and the lane now authors `RADIANCE_HC_WRITE_READ` "0" to run
that pair unfused — same numerics, about 0.64 GiB of hyper-connection weights
onto the card off the KV plane (RESEARCH ROUND 13). The alternation is unchanged:
this row UP means `radiance-q27` and `radiance-flash-tp1` rest, and the sync
carrying it re-applies 0 over a hand-scaled q27.] [2026-12-13 cf-205 D-P44 owner
ruling, dated — BOOT-STATE SWITCH: the alternation INVERTED for this row —
Replicas 1 -> 0, EVICTED from the single W7900 card by the `radiance-flash-tp1`
boot in the same commit (at most one 1/1 claimant UP), so this row now rests
and the sync carrying the switch re-applies 0 over a hand-scaled flash-tp1.
The catalog trio and the hop are UNTOUCHED — the q435 raw trio and the
fleet-default ids answer the loud 502-while-resting class until the pools
alternate back; that law stands.] Catalog trio 2 / 0 / 0 (D40 ladder option O1, the THIRD lane named by the no-cheap-queue amendment), peers floor 0, seqs unauthored so the bar resolves from the shipped fallback. The pack is a REAL fetch — 40.52 GiB, one download and one hash, then marker-skip, so a future scale-up re-reads the file and downloads nothing. [2026-12-09 cf-161 D48 owner ruling, dated: the row now carries the VENDOR SAMPLING SET — temp 1.0 / top-p 0.95 / top-k 20 / min-p 0.0, the published thinking-mode numbers of `Qwen/Qwen4-35B-A3B`, the base model this pack declares [S149]; thinking mode is the mode agentic coding runs in, and near-greedy is the wrong lever on an RL'd MoE reasoner. Radiance 2.7.0 has no penalty or seed key at this scope and no server-side max-tokens key [S151], so these four bytes bound nothing about output length — the runaway ceiling stays the router-side clamp of D47 — and the fallback set for an observed loop is documented in the lane block rather than authored here.] [2026-12-09 cf-161 D52 owner ruling, dated: this row's trunk KV class moves i8 -> i4r — the engine's rotated 4-bit cache at HALF the 8-bit class's bytes per token (trunk row 516 B -> 260 B per KV head: 40.31 -> 20.31 KiB/token), so the cached window roughly doubles against the i8-class boot's 1.57M-token print, print-adjudicated. The rotated rows are source-proven on gfx1100 at this trunk geometry (h256, gqa 8, window 0, block-size-4 QSA pages) and the DFlash2 drafter band keeps its int8 cache under a rotated trunk by engine law, so only the trunk moves. The docs ladder bf16 > i8 > i6r > i4r was put to the owner and the bytes were ruled anyway: an owner-priced tradeoff of bytes for window (window up ~2x), not an upgrade claim. Pack quad, sampler bytes, hc/spec, band and hop byte-untouched; the kv-tiers line and the first turns' loop behavior are the receipts this boot owes.] [2026-12-09 cf-161 D54 owner ruling, dated: this row now AUTHORS its session count — RADIANCE_MAX_NUM_SEQS "12", the owner's "on the 435 w7900 do 12 lanes" (the word "lanes" is concurrent sessions, the engine's max-num-seqs channel this ticket's D34/D37 chain reads per lane). 12 is ABOVE the shipped fallback 8, so the ENV_DEFAULTED/D-20 law REQUIRES the byte — the "seqs unauthored so the bar resolves from the shipped fallback" sentence above is the D40-era record, superseded by this digit move — and the receipt bar follows the env to 12 (D-16). Window-bounded arithmetic, print-adjudicated: the doubled i4r cache (the D52 receipt, ~3.1M cached tokens expected where the i8 boot printed 1.57M) funds 12 sessions at a mean 262144 window; a longer tail parks on the host tier and the auto queue, the pool-backs line settling M against bar 12; the D34 seqs-20 thrash class is the cautionary bound, not this lane's shape. Fleet seqs split after this wave: FIVE lanes composing the fallback 8, THREE authoring (i4r 3, long-context 3, this lane 12). This table has no seqs cell, so this bracket is that truth's home; every other cell of this row is byte-untouched.] [2026-12-10 cf-161 D58 owner ruling, dated: this row's env count returns to FOURTEEN — the `RADIANCE_HC_WRITE_READ` engine process env (the "one env byte no other row carries" of the D46/D48 riders above) is RETIRED at the fleet's 2.9.0 pin: the libr3d `hc_write_read_bf16` row #1038 merged is source-PRESENT at v2.9.0 (`r3d_rows.cpp:3247`) and source-absent at v2.8.0, so the fused pair has a device row on this card. The boot print gates the retirement (hc band resolving on device, no mapped-tier line; revert = one env entry). The drafting truth is UNCHANGED: neither tag registers the (h128, gqa 8, i8) windowed drafter row, so this row stays spec 0, U-58 keeps that watch, and the restoration from here is one byte when the row appears.] [2026-12-12 cf-161 D59 owner ruling, dated: THE SAMPLER CELLS RETURN TO THE D48 SET — the four env bytes move back to the vendor thinking-mode numbers (temp 1.0 / top-p 0.95 / top-k 20 / min-p 0.0 [S149]) on the owner's post-2.9.0-boot word: "Ok so that does seem to work. Now I'd like you to restore the suggested temp, top_k, etc." The loop that moved them at D49 was the #949 decode defect the D58 pin fixed, not a quant property, so the D49 fallback era reads as a configure-around of an engine bug. That era rode this roster unannotated — the D48 rider's numbers were live again only through this ruling; the fallback set stays documented in the lane block as the fallback-if-loops-reappear lever. The TP2 sibling's four sampler bytes moved with this lane under the mirror law, so the header's D48-era "no sibling lane authors a sampler byte" sentence is era record twice over. Env count FOURTEEN, spec 0, KV, band, pool and served id untouched.] |
| `radiance-q435-tp2` | 2 | 0 | qwen4-35b-radiance-tp2 | 40Gi / 60Gi ([2026-12-10 cf-161 D57 owner ruling, dated: the band rises from the D55 20Gi/40Gi q27-TP2-class pair after the booted pod exceeded the 40 GiB ceiling — "The TP2 lane actually took a little more ram than it was limited to, so you'll need to increase that". Request 40 GiB reserves the working set (the 320-slot checkpoint-slots auto class pins ~19.8 GiB at two ranks, docs/GUIDE.md:212 / RESEARCH ROUND 19 [S167], plus the replicated PLE projections ~63 MiB/rank, the bounded row cache, the host gather buffers and the engine's own anon); limit 60 GiB leaves headroom for the tier copy spikes. Burstable by the same D39-B/D27 shape — request != limit BY DESIGN, mirroring the 27B trio — claim pair EQUAL at 2/2 because kubelet rejects requests != limits for an extended resource; cpu 8/8 unchanged. The disk-placed n-gram table is no addend of either figure (D55a reverted the pack to the e4m3 iq4r-v4-df2 file, so it streams through the bounded row cache and never enters host RSS). Reservation face: the only co-boot a 2/2 claimant has is a W7900 lane — this lane UP means the other five R9700 claimants (the 120 GiB long-context included) go DOWN by pool law — so the widest row is 40 + 24 (q435) + 22.60 standing = 86.60 of 172.65, and the limits face 60 + 40 + 22.60 stays inside the guest; this lane's boots are gated by the card claim, never by this row. Boot print adjudicates: the first hand-scale boot owes the VmLck/RSS line, and a print under 40 makes the request a re-tune-down candidate.] [2026-12-10 cf-161 D55, dated — THE PACK IS THE POINT: `qwen4-35b-a3b-iq5r-df2.rad`, 67,977,080,832 B = 63.31 GiB, lfs `2185b1f3…c10a`, ungated, HF `gostar77/qwen4-35b-a3b-iq5r-radiance` (the docs table spells the repo `…-iq5r-df2`; that name 307-redirects to the URL the lane authors). It is the fleet's first release on a 16-bit n-gram table, and that is pack-domain: the engine reads the table as the container stores it and no serve-time key or env name touches the dtype, so the owner's "ngram at 16fb" ruling is reachable only as an IQ5R/IQ6R-class pack. The table doubles 19.07 → ~38.14 GiB on disk, and the row cache keeps rows at the stored width, so its footprint and the per-miss I/O double; the gather output was already bf16 on the e4m3 rung, so the purchase is fidelity, not speed. No sibling marker covers this file, so the first hand-scale boot fetches 63.31 GiB once and every later boot is a marker-skip. DISK CLAIM FACE, honestly: 227.60 GiB written before this pack against the 300 GiB llama-swap claim, 290.91 after — 9.09 GiB of headroom, which makes the next pack move impossible without a delete. The U-3 leg (delete the stranded 27.58 GiB iq8r-v4: no lane has served it since the q27 lane moved to the iq4r-l rung at D43, and the D50 iq5r-v4 file meant to replace it was never fetched — PR #204 closed unmerged) frees exactly 27.58 and lands the face at 263.33, which is also the served-only figure from this wave on.]) | `gpu-radiance-q435-tp2` | http://gpu-radiance-q435-tp2.default.svc.cluster.local:8000 | the ninth release (cf-161 D55, owner rulings 2026-12-09/10: "implement a qwen435-tp2 that scale=0 using the r9700 set at i4 with ngram at 16fb"): Qwen 4 35B A3B MoE at TP2 on `amd.com/gpu-r9700`, KV i4r, ctx 262144 (the family figure, UNDER the model's trained 1048576, so no rotary byte — the rope channel exists to reach past trained, and there is nothing here to reach). Takes BOTH cards, so it is claim-EXCLUSIVE of every other 2/2 claimant — `radiance`, `radiance-q27-tp2`, `radiance-q27-i4r`, `radiance-i4r`, `radiance-long-context` — and exactly ONE of the six is UP: a boot here means the lane holding the pair goes DOWN first (the switch law), and today that holder is the default-boot depth lane. Replicas 0 BY RULING: the lane boots only on a hand-scale, every sync re-applies the 0, and its hop answers the loud 502 while it rests, like every parked row. Four authored differences from its TP1 sibling, each a family law: `RADIANCE_TP` 2 with the `RADIANCE_TP_WIRE` wht6 byte every TP2 lane on this fleet authors and no TP1 lane does (the parity expert split is collective traffic), `RADIANCE_MAX_MODEL_LEN` 262144 (the native 1M is priced tight at two ranks: ~13.1 GiB KV + ~10.5 weights per rank against 29.30 claimable on a 32 GiB card), `RADIANCE_MAX_NUM_SEQS` 16 ("on the R9700 tp 2 do 16 lanes" — lanes = CONCURRENT SESSIONS; above the fallback 8, so ENV_DEFAULTED/D-20 commands the byte and the D-16 bar follows it), and the pack above. `RADIANCE_NGRAM_PLACEMENT` stays disk and at two ranks that is load-bearing rather than inherited: the PLE layer is replicated but every rank gathers through ONE shared row cache over the same file, so disk is one ~38.14 GiB file for the pod, while plain ram would pin a copy per rank and ram=DIR one shared pinned copy — either a ~38 GiB term inside a 40 GiB ceiling. NO `RADIANCE_HC_WRITE_READ`: the fused pair is the engine default (the arch unfuses only when the variable reads "0") and the RDNA4 library registers both fused rows, bf16 and e4m3 — the TP1 lane's "0" is that card's libr3d workaround (D46/R13), never a family rule, and on this card a "0" would be a downgrade. [2026-12-10 cf-161 D58, dated: the fleet pin is 2.9.0 — that quoted TP1 "0" was RETIRED at this pin (the libr3d `hc_write_read_bf16` row #1038 merged is present only at v2.9.0), and this row's own boot receipts (spec 3 on libr4d) pre-date the bump; tp2's first boot on 2.9.0 re-adjudicates (the AQL escapes #1009-1011 now exist; the runbook ledger is anchored at 2.9.0).] Catalog trio 0 / 2 / 0, peers floor 0, the FOURTH lane named by the no-cheap-queue amendment; the urgent rung 2 is a MIRROR of the TP1 trio's, a ruled tie rather than the next rung on the 9/8/7/6/5/4/3/2 ladder, safe because each pod queues on its own engine and re-ranking the pair is the owner's lever alone. SPEC 3 — DRAFTING ON, the first drafting lane this fleet has added since the D45/D46 era, and the lane's open question: the owner's digit was 2 and 2 is not a depth this pack can serve, because DFlash2's query block is drafts + 1 and must be a power of two (at 2 the block is 3 and 2.7.0 refuses at declare — the TP1 lane's D42 boot paid that exact refusal to close U-46), so the legal set is 0/1/3/7 and 3 is the rung the four drafting lanes already serve. The exact 2 needs the sibling `qwen4-35b-a3b-iq5r-mtp.rad` pack (63.64 GiB, serial MTP head, no block law); the drafter's trained block is 7. Both are one-edit moves and the owner picks. What makes drafting possible HERE and not on the W7900: the RDNA4 library registers the drafter's own windowed attention (h128, gqa 8, int8 cache, q_len ≤ 8) — the row family libr3d lacks. Fleet seqs split after this wave: FIVE lanes composing the fallback 8, FOUR authoring (i4r 3, long-context 3, q435 12, this lane 16); drafting covers five lanes (the four flash-family at 3, this lane at 3) with q435 at 0. Receipts this lane owes at its first hand-scale boot: the placement line naming the bf16 table read from disk, the drafter band resolving at q_len 4 rather than refusing, and the pool-backs line settling M against bar 16. [2026-12-13 cf-205 C12 owner ruling D-P39, dated — SERVE-FACE RECONFIG, BOTH FACES: this lane now authors the model's NATIVE `RADIANCE_MAX_MODEL_LEN` 1048576 — no rope byte, the native needs no extension — and the litellm lane row rides the same rung, making the row chain-TERMINAL (its 262144-era fallback source entry is dropped; the top rung errors, it does not hop). The 262144 cells above are the D55-era record; the raw catalog trio keeps the family rung (D-P43 closed law). Declare-solvable but tight against the buffers at this geometry — the cf-255 swift-tp2 precedent class; the lane stays PARKED at 0 and the boot is an owner leg, print adjudicates.] |
| `radiance-swift` | 1 | 0 | swift-qwen4-35b-radiance | 24Gi / 40Gi ([2026-12-12 cf-255 owner batched-round answers, dated: the band mirrors `radiance-q435`'s D40-A split — 24Gi requests (the 16 GiB parking tier + the engine-auto slot store + the engine's anon working set, order 20-24 GiB) / 40Gi limits (the >= 4 GiB PIN-law slack ceiling); Burstable BY RULING, claim pair EQUAL at 1/1 because kubelet rejects requests != limits for an extended resource. The BF16 PLE table is NOT an addend — the disk placement streams it through the bounded row cache and keeps it out of host RSS. The boot print adjudicates the band.)] | `gpu-radiance-swift` | http://gpu-radiance-swift.default.svc.cluster.local:8000 | the tenth release (cf-255 C01, owner batched-round answers 2026-12-12: "We actually need 2 instances of the deployment tp2 for the R9700s and tp1 for the w7900"): the STOCK Swift Qwen4-35B-A3B (ukisai finetune) IQ4R TP1 lane on `amd.com/gpu-w7900` — the fleet's first STOCK-Swift lane, the djeddyau 2.9.0-built pack (swift-qwen4-iq4r-v4-bf16ple.rad, 58.30 GiB BF16-PLE, native MTP block-40 head, lfs f72cfdae…2100, confirmed by the repo's own SHA256SUMS), KV i4r, the owner's 1M window on BOTH pair members ("Qwen4 35b is 1m kv, so switft would be too" — native window, no rope), seqs 12 (mirror q435 D54 — above the fallback, so the byte is authored and the D-16 bar resolves 12 through it), spec 0 (drafting off — the native-MTP drafter's depth is boot-print-adjudicated, depth 0 always safe), catalog trio 1 / 0 / 0 (the FIFTH named no-cheap-queue lane — urgent rung 1 the strict next rung, the prior ladder exhausted, shared by the PAIR by the mirror precedent), peers floor 0 (its own default-class rung). Claims 1 of 1 on the SAME card as `radiance-q27`, `radiance-flash-tp1` and `radiance-q435` — the FOUR W7900 claimants ALTERNATE, at most one UP at 1 of 1, the switch law (live lane DOWN first, then the other UP) governs any swap and every sync re-applies git over a hand-scale. PARKED at replicas 0 (disk deferred — boot + PVC expansion are post-review owner legs): while it rests its hop answers the loud 502 peer-proxy error, and the park moves no routing byte — the catalog row stays registered and the hop stays its single-source pin, so an explicit ask for the id reaches the lane the moment an owner scales it up. Dated risk riders (boot-print-adjudicated deferred legs, NOT acceptance criteria): the 58.30 GiB pack exceeds the 48 GB W7900 VRAM — radiance streams the BF16 PLE table from disk and the ~21.5 GiB GPU-resident weights fit the card, TP1 feasibility boot-print-adjudicated by the owner at boot; the pair's disk face lands at 285.90 of 300 GiB (14.10 GiB headroom on the D55a-revert 227.60 base + the shared pack), the boot gated on the owner's disk resolution. |
| `radiance-swift-tp2` | 2 | 1 | swift-qwen4-35b-radiance-tp2 | 40Gi / 60Gi ([2026-12-12 cf-255 owner batched-round answers, dated: the band mirrors `radiance-q435-tp2`'s D57 raised split — 40Gi requests (the checkpoint-slots auto class + the replicated PLE projections + the bounded row cache + the host gather buffers + the engine's anon) / 60Gi limits (headroom for the tier copy spikes); Burstable BY DESIGN, claim pair EQUAL at 2/2 because kubelet rejects requests != limits for an extended resource. The disk-placed n-gram table is no addend — it streams through the row cache and never enters host RSS. Boot print adjudicates: the first hand-scale boot owes the VmLck/RSS line.)] | `gpu-radiance-swift-tp2` | http://gpu-radiance-swift-tp2.default.svc.cluster.local:8000 | the eleventh release (cf-255 C01, owner batched-round answers 2026-12-12: "2 instances of the deployment tp2 for the R9700s"): the SAME stock Swift Qwen4-35B-A3B at TP2 on `amd.com/gpu-r9700`, staging the SAME djeddyau pack byte-for-byte (shared marker — this lane's first boot fetches NOTHING, the q435 pair precedent), KV i4r, the owner's 1M window — DIVERGING from the `radiance-q435-tp2` sibling's 262144 family figure, and at 1M this lane is TERMINAL (no context-window-fallbacks hop — the litellm chunk's law, cf-255 C02), seqs 16 (mirror q435-tp2 D55 — above the fallback, the D-16 bar resolves 16 through it), spec 3 (drafting on — mirror q435-tp2; the native-MTP drafter's depth is boot-print-adjudicated), the TP2 wire wht6 (sibling grammar), catalog trio 1 / 0 / 0 MIRRORING the TP1's trio by ruling (one model family sharing a rung), peers floor 0 (mirrors the TP1's by ruling; re-ranking the pair is the owner's lever alone). PAIR EXCLUSIVITY: claims 2 of the 2-unit pool, so it is claim-EXCLUSIVE of every other 2/2 claimant — `radiance`, `radiance-q27-tp2`, `radiance-q27-i4r`, `radiance-i4r`, `radiance-long-context`, `radiance-q435-tp2` — exactly ONE 2/2 lane is UP at a time, whichever pod arrives first, and it can co-boot only with a W7900 claimant (`radiance-q27`, `radiance-flash-tp1`, `radiance-q435`, `radiance-swift`), at most one of those UP on its own single card. PARKED at replicas 0 (disk deferred): while it rests its hop answers the loud 502 peer-proxy error, and the park moves no routing byte — the catalog row stays registered and the hop stays its single-source pin, so an explicit ask for the id reaches the lane the moment an owner scales it up. Dated risk riders (boot-print-adjudicated deferred legs, NOT acceptance criteria): at 1M this lane is tight — ~13.1 GiB KV/rank + ~10.5 GiB weights vs 29.30 claimable on a 32 GiB card (the q435-tp2 analysis), declare-solvable but tight against the buffers; the native-MTP spec depth boot-print-adjudicated; the BF16-table host-RAM band may need a raise (the D57 boot-exceeded-and-raised precedent). [2026-12-13 cf-205 D-P44 owner ruling, dated — BOOT-STATE SWITCH: Replicas 0 -> 1 — "Swift TP2 (feeds the 30 agents)", ruled explicitly over stock q435-tp2: this lane is the fleet's ruled small-class boot now (the identity moves here from `radiance-q435`, the cf-255 rider precedent carried — the ruling moves the byte, the park above is landing-era record). `radiance-long-context` is evicted from the pair in the same commit or the pod Pends forever; the cf-255 disk/PVC owner legs ride this boot, the 1M tight-KV first boot is boot-print-adjudicated with an owner receipt, loud 502 until UP.] [2026-12-14 cf-269 AD-269, dated — PARK-TIER RAISE: the lane's `RADIANCE_PREFIX_CACHE_MIB` moves 16384 -> 32768 (32 GiB) — the eviction storm: the 16 GiB host tier could not hold the W-tier working set (723 entries / 2892 tokens evicted without a host copy and re-prefilled), so the tier doubles to keep it host-resident. swift-tp2 ALONE moves; every sibling keeps its figure (do-not-harmonize, the D38 precedent), so the pair's authored count moves 5 -> 6 with the prefix-cache-mib leaf (radiance_testlib.FLASH_PAIR_LAW, the TEST lane's re-pin). The band digits above (40Gi/60Gi) are UNMOVED by this wave — the +16 GiB of host tier against the 60Gi ceiling is boot-print-adjudicated (the plan's Q1 rider), and the doubled tier prints its own boot figure at the next restart.] |

[2026-12-10 cf-161 D55a owner ruling, dated — one pack retracts, the KV census is
untouched. The ask was "Ok, I don't want ANY i5 or i6 or 8" and the owner scoped it
the same day: "Sorry, just meant for 435, leave i8 in q27 and fn." So the only
change in this table's world is `radiance-q435-tp2`'s pack cell: it retracts the
bf16-PLE `qwen4-35b-a3b-iq5r-df2` file above and stages `radiance-q435`'s own
`qwen4-35b-a3b-iq4r-v4-df2` (43,512,446,976 B = 40.52 GiB, lfs
`22a77600…2c43`, repo `StillDeadcode/qwen4-35b-a3b-iqr-v4`). Read the consequences
with the D55 cell above them: the "first release on a 16-bit n-gram table" claim is
RETRACTED — the 16-bit table was pack-domain (RESEARCH ROUND 19 [S167]: no
serve-time key, no env name touching the stored dtype) and the IQ5R/IQ6R rungs were
this model's only published bf16-PLE containers, so the remaining route is one
recipe line plus a rebuild upstream, an owner leg. Runtime is identical either way
(the host gather emits bf16 rows regardless of stored width), the pack is the one
`radiance-q435` already stages so the tp2 first boot fetches NOTHING, and the shared
claim therefore stays at **227.60 of 300 GiB** instead of the 290.91 D55 priced —
which makes the U-3 prune of the stranded 27.58 GiB file hygiene, not a pre-boot
gate. **KV is unchanged fleet-wide**: the four i8 authors (`radiance`,
`radiance-q27`, `radiance-flash-tp1`, `radiance-q27-tp2`) keep their digit, the five
i4r authors keep theirs, so both KV pairs still differ by the passed-in digit and
the i4r acceptance bar keeps the i8 sibling it was defined against. Note for the
row above: the `-mtp` sibling pack D55 named as the one-edit route to spec depth 2
is itself an iq5r file, so that alternative is barred too and the real choice is 3,
7 or 0.]

Peer URLs are the Application-name Service routes without a `/v1` suffix (request
paths append verbatim); the public chain stays `https://llama.spencerslab.com/v1`
through the outer llama-swap only. Dated 2026-12-14 (cf-205 C15, D-P46/D-P47):
that host is now the `gpu-llama` provider's chain — a llama-swap pick addresses
`gpu-llama/<id>` — while the `gpu-ai` provider's chain moved to the ai-router
front; the host keeps a live referent either way. The fn lane's keyless posture (cf-143 D8) is every
radiance lane's posture — no key, no ExternalSecret, no ingress on any lane.

The i4r acceptance bar (cf-161 C03 AC6, owner rulings 2026-11-30): no published
accuracy story exists for the smaller-KV class on these families, so the i4r lane
routes NO traffic until two parts are on record at its first boot — a quality part,
the owner-run tool-calling A/B against the i8 TP2 sibling at the same context showing
no regression (the recorded verdict is the receipt; the repo encodes the gate, never an
invented numeric floor), and a capacity part, the lane's printed M (its own receipt-gate
bar — 8 while the lane rode the fallback; the owner's 2026-12-02 seqs ruling resolves
it to this lane's authored 12 by the D-16 per-lane law, and the 2026-12-03 D26 raise
moves the env and the bar again — authored 20; the 2026-12-05 D34 ruling
ends the authored era — the seqs env is RETIRED (same-day remedy: it had
reached 8, equal to the FORM fallback, and a fallback-equal byte authors
nothing under the ENV_DEFAULTED law), so i4r authors nothing and the bar
resolves 8 from the fallback; the owner capacity ruling after the live
23:05Z saturation event (EXPLORE §D34), the boot print
adjudicating; the 2026-12-05 D35 owner ruling RE-AUTHORS the env at 4 —
below the fallback, so the ENV_DEFAULTED law requires the line again — and
the bar follows to 4; owner: "on a real workload performance degrades
after that"; the 2026-12-06 cf-161 D37 owner ruling steps the same env
down once more — authored 3, and this lane's bar follows to 3) strictly
exceeding the i8 sibling's
printed M — the smaller KV has to actually
fund more sessions, and the prints adjudicate, never a derived figure. If either part
misses, the ruled fallback is a ONE-LINE edit of the lane's passed-in
`RADIANCE_KV_CACHE_DTYPE` value from i4r to the fallback i6r (same 2.4.0 origin), plus
a DECISIONS line: never a FORM change, never a profile change, never a gate change —
the mechanism is exercised by the i6r-swap arm of `charts/radiance/tests/test_tp2_variants.py`.

strata exits the pool table with the cards: it stays the APU-side lane of gpu-ai
(its R9700 claim pair retires with cf-160 C04; until then it books the GPU-AI node's
pool, not this one), and the gpu router reaches its five ids through the one
cross-cluster peers hop to `https://ai-llama-swap.spencerslab.com` (cf-160 batched
Q3 — the repo's deliberate no-precedent hop).

## Steady-state claim table (the single authority for combination questions)

Labels below name the roster rows above. The overlay's per-lane comments in
`services/gpu/prod/values.yaml` keep the short claim-count mirrors C04 landed (D44
completed its two strata combination rows there — gpu-ai era); this table is the full
prose authority, and those comments cross-cite it. Plan of record: cf-160 C02's Q9
table (chunks/C02.md) plus this ticket's steady-state re-pin rows. The node math moved
with the cards: the gpu-ai node owned 125.08 GiB allocatable; the gpu VM is 150 GB
decimal — 139.7 GiB total, ~137.5 allocatable-class after the ~2 GiB k3s/kernel
reservations, ~25 GiB budgeted for gpu's resident system stack (coder workspaces, CNPG,
the forgejo-runner fleet, open-webui, argocd, hivetools, k8s-monitoring), leaving
~112.5 usable for one big GPU pod. Every pair above is priced against those terms and
receipt-gated by the U-1 print.

| UP set | claims on 2 | RAM on 137.5 | verdict |
|---|---|---|---|
| fn TP2 alone | 2 | 110 + ~25 ≈ 135, ~2.5 GiB scheduler margin | YES — the approved live steady state [2026-12-03 D29: the steady-state PHRASE re-targets — the git-default steady state is now the i4r lane (D28 route, D29 default 1); fn-UP stays a deliberate owner act with the same 135 arithmetic] |
| fn + any other lane | >2 | never reached | NO — CLAIM-math: fn holds both cards, so every other lane Pends while fn is UP (the old gpu-ai node's RAM cells below are history) |
| flash TP1 + q27 | 2 | 110 + 24 = 134 ≤ 137.5 | YES — schedulable AND RAM-feasible: the co-boot row the 150 GB premise unlocked (the gpu-ai node said RAM-wise NO at the held values; only the boot print re-prices it further) |
| q27 TP2 alone | 2 | 24 ≤ 137.5 | YES — takes both cards |
| i4r TP2 alone | 2 | 24 ≤ 137.5 | YES — same arithmetic as its i8 twin: the smaller KV changes what the context COSTS, not the pair it prices against |
| flash TP1 + 27b TP2 (or fn + any TP2) | >2 | never reached | NO — 1 + 2 already exceeds the pool |
| q27 + 27b TP2 | >2 | never reached | NO — claim-math again |
| q27-TP2 + i4r (the two KV variants) | >2 | never reached | NO — same-model alternatives, not a pair: both TP2 shapes claim BOTH cards, so at most ONE TP2 lane is ever UP (cf-161 C03) |
| fn + radiance-i4r (the flash KV pair) | >2 | never reached | NO — same-model alternatives on BOTH channels: both TP2 shapes claim BOTH cards (2 + 2 > 2, claim-blocked first) and 110 + 110 + ~25 > 137.5 closes the row on RAM besides; this pair ships for the strict-exceed boot print (D13), never for a co-boot (cf-161 C03) |
| fn + radiance-long-context | >2 | never reached | NO — the depth lane is a TP2 shape too: claims 2 + 2 over the two-card pool first, and 110 + 110 + ~25 > 137.5 closes the row on RAM besides; it ships for the G2 accepted-shortfall depth receipt (floor 4, ruling 2026-11-30), never for a co-boot (cf-161 C04) |
| radiance-i4r + radiance-long-context | >2 | never reached | NO — the same both-channel close (2 + 2 > 2, then 110 + 110 + ~25 > 137.5): the flash family's THREE 110Gi-class TP2 releases are pairwise co-boot-free — two contexts, three products, one pair of cards (the family's fourth, TP1-claimed radiance-flash-tp1 at 110Gi on this pack, pairs with none of them either — RAM closes those rows) (cf-161 C04) |

[2026-12-03 D29 sweep, dated — the table above is the shared-pool era's
shape; two of its cells price the RETIRED 24Gi band and re-derive under
D27: the q27-class pairs are 40Gi now, so flash TP1 + q27's "110 + 24 = 134
≤ 137.5 YES" (24Gi-era record, kept above and needle-pinned by the roster
guard as history) re-prices to 110 + 40 = 150 > ~140 allocatable —
NO, SCHEDULE-BLOCKED (the C04 claim-block above already retired the row
first); "q27 TP2 alone" / "i4r TP2 alone" re-price 24 -> 40 ≤ 137.5,
verdict YES unchanged; and every 110 + 24 + ~25 cross-tier row re-prices
110 + 40 + ~25 ≈ 175, NO either way. No verdict flips; only the sums move.
The default-shape steady state is the i4r lane (D28 route, D29 defaults),
whose alone-row arithmetic equals fn's (110 + ~25).]
[2026-12-05 cf-161 D32/D33, dated — epoch-B recompute of the brackets above:
the gpu guest was enlarged to 172.65 GiB (capacity/allocatable 181035592Ki;
allocatable-class ~171, not ~140; U-35 owner-confirmed physically backed) and
radiance-i4r pairs 120Gi now. The pair-sum SCHEDULE law re-computes —
i4r-at-120 + a q27-at-40 pair (160) is SCHEDULABLE again on the RAM face —
while any two 110+-class lanes stay blocked and the deliberate scale-up
discipline is UNCHANGED; the rows that also spend the ~25 resident budget keep
their NO (sums naming i4r grow to 120 + 110 + ~25). The 150 > ~140 lines
stand as ~140-era records.]
[2026-12-05 cf-161 D36, dated — two riders on the brackets above (annotate
never rewrite). (1) CO-BOOT LAW CORRECTION: the epoch-B "(160) is SCHEDULABLE
again" verdict priced only the two lanes and dropped the co-tenant term every
other row in this note carries. The node books 22.60 GiB of standing requests
across 46 non-radiance pods, so the live row is 120 + 40 + 22.60 = 182.60
against 172.65 allocatable (181035592Ki exactly — the rider's ~171 was low):
NOT schedulable, and the pair clears only with the co-tenants drained (160 ≤
172.65). EXPLORE §D36 holds the pod-by-pod census. (2) radiance-long-context
pairs 120Gi now and authors the RAM n-gram tier, so the flash family reads ONE
110Gi-class and TWO 120Gi-class TP2 releases: this table's fn + long-context
row re-prices 110 + 120 + ~25 and its i4r + long-context row 120 + 120 + ~25,
both still NO — claims (2 + 2 over the two-card pool) close them before the
RAM face is spent. That last pair is closed a second time by the engine
itself: two ram lanes pin PRIVATE locked copies (this pack refuses ram=DIR
table sharing), so they want 2 × 94.3 GiB of node demand — the
exactly-ONE-110+-class-boot law is a hard RAM constraint now, not only a
claim and a schedule one.]
[2026-12-08 cf-161 D40 owner ruling, dated — the steady-state rows this table has
never carried, because the lane is new (the table above stays the shared-pool
era's shape; these are the rows `radiance-q435` adds, all priced on the 24 GiB
request and the 40 GiB ceiling of its row):
`radiance-q435` alone on its pool — claims 1 of 1 W7900, RAM 24 + 22.60 ≈ 46.60
— YES, and this is the git default (replicas 1 by ruling).
`radiance-q435` + `radiance-long-context` — spans pools (1 W7900 + 2 R9700), RAM
120 + 24 + 22.60 = 166.60 ≤ 172.65 — YES undrained, the default-boot pairing.
`radiance-q435` + `radiance` (fn) — spans pools, RAM 110 + 24 + 22.60 = 156.60 —
YES on both faces, an owner scale act on both sides, print-gated like every cell.
`radiance-q435` + `radiance-q27` and `radiance-q435` + `radiance-flash-tp1` —
NO, closed on claims before RAM is read: 1 + 1 over a one-card pool, so these two
rows ALTERNATE and the live one scales DOWN before the other comes UP.
`radiance-q435` + any TP2 lane is claims-clean and RAM-priced above; `radiance-
q435` never counts against the exactly-ONE-110+-class-boot law, which is a
flash-family band rule and this lane sits two bands below it. The node's standing
co-tenant term (22.60 GiB) is in every sum here, per the D36 correction.]
[2026-12-08 cf-161 D42 owner ruling, dated: the two `radiance-q435` lines above
that call themselves the git default are the boot-now day's record — the lane
parks at replicas 0, so the default shape is `radiance-long-context` alone and
neither pairing happens by default. Both sums stand as the price of those rows
whenever an owner scales this lane up, and the claim law is untouched: the three
W7900 claimants still alternate on one card, and this lane still never counts
against the exactly-ONE-110+-class-boot law.]

The acceptance law for the flash KV pair radiance-i4r against fn (qwen3.8-flash-next-radiance) is an owner-run A/B through the routed traffic at the same 262144 window: non-regression AND the lane's printed M strictly EXCEEDING fn's printed M — beating the live number, not just meeting the fallback 8 — with the one-line `RADIANCE_KV_CACHE_DTYPE` edit to i6r plus a DECISIONS line as the only miss-response and never a shortfall band for this lane (D13).

[2026-12-01 cf-161 C03 rework round, dated: the TP2 tier is now FOUR lanes —
fn, q27-TP2, q27-i4r, radiance-i4r — every one of them claim 2 of the two-card
`amd.com/gpu-r9700` pool: the tier still books at most ONE UP, now four lanes
deep, and the new row above is the flash pair's booking (NO on claims first,
NO on RAM besides). The same-pack pair count stays pair-scoped: the q27 pair
counts its versions inside the q27 pair, the flash pair counts its two inside
the flash pair, and no sentence counts versions fleet-wide. C04's
radiance-long-context will be the SEVENTH claimant and the fifth TP2 lane —
the booking does not change when it lands, so it is named here now.]

[2026-12-01 cf-161 C04, dated: the SEVENTH claimant landed — radiance-long-
context joins the TP2 tier, which is now FIVE lanes (fn, q27-TP2, q27-i4r,
radiance-i4r, radiance-long-context), every one of them claim 2 of the
two-card `amd.com/gpu-r9700` pool: the tier still books at most ONE UP, now
five lanes deep. The flash family now holds THREE 110Gi-class TP2 releases
and NO two of them co-boot — claims close every pair first (2 + 2 > 2), RAM
closes the flash pairs besides (110 + 110 + ~25 > 137.5); the family's
fourth 110Gi-class release, TP1-claimed radiance-flash-tp1 on this same
pack, pairs with none of them either — RAM closes those rows with no claim
overlap; the two new rows
above carry the bookings. The pair-count law still never generalizes
fleet-wide: the q27 pair counts its versions inside the q27 pair, the flash
KV pair counts its two inside that pair, and the fn↔radiance-long-context
depth pair counts FOUR authored differences inside itself (the fourth being
the rotary override) — each pair states its own count, nowhere fleet-scoped.
[2026-12-06 cf-161 D38 owner ruling O2, dated: the depth pair's count is
era — the seqs leaf (D35/D37) and the ngram-ram leaf (D36) joined before
this wave, and the pair's tier byte now deltas too (lc 30720 vs fn 16384,
the park-tier raise, DECISIONS D38); the live authored count is DATA in
radiance_testlib.FLASH_PAIR_LAW (the TEST lane's re-pin), never here.]
The C03 block above stays as the four-lane-era record.]

[2026-11-30 cf-161 C04 — rows the W7900 repoint re-ruled (the table above
stays as the shared-pool era's history): a TP1 lane beside a TP2 lane now
SPANS POOLS, so claims stop contending across tiers and the host premise
becomes the sole cross-tier arbiter. q27 TP1 + q27-TP2 (or + i4r): claims
1 of the W7900 + 2 of the R9700 pair — schedulable — RAM 24 + 24 + ~25 ≈ 73
≤ 137.5 — the YES row this wave opens, receipt-gated at first boot like every
cell here. flash-TP1 + any TP2: spans pools on claims, RAM 110 + 24 + ~25 ≈
159 > 137.5 — NO (RAM). fn + either TP1: spans pools, 110 + 110 (or 24) + ~25
over the premise — NO (RAM). flash-TP1 + q27, the old YES row: now 1 + 1 over
the ONE-card W7900 pool — NO (claims): at most one TP1 UP. The at-most-one-TP2
rule stands unchanged; the freed-two-R9700 arithmetic is what makes the TP2
tier's claim 2 of 2 a whole-pool booking.]
[2026-12-03 cf-161 D27, dated — one rider for every 24Gi-era sum in this
note's tables and cells: the q27 trio pairs moved to 40Gi, so the live sums
re-derive 24 + 24 + ~25 -> 40 + 40 + ~25 ≈ 105 (stays RAM-feasible, stays
claim-blocked 2 + 2 > 2) and 110 + 24 + ~25 ≈ 159 -> 110 + 40 + ~25 ≈ 175
(NO either way — and the pair-sum itself, 150 against ~140 allocatable, is
now SCHEDULE-blocked before the resident budget is even spent). Every
cell above stands as its era's record; the funded ledger and the schedule
statement live once at the radiance-q27 lane's D27 bracket.]
[2026-12-05 cf-161 D32/D33, dated — epoch-B recompute: allocatable-class ~171
on the enlarged guest (172.65 GiB, U-35 owner-confirmed backed). The 150-vs-
~140 pair-sum block re-computes — i4r-at-120 + a q27-at-40 pair (160) is
SCHEDULABLE again on the RAM face, while any two 110+-class lanes stay blocked
and the 110 + 40 + ~25 ≈ 175 feasibility rows stay NO (over ~171) — and the
deliberate scale-up discipline is UNCHANGED.]
[2026-12-05 cf-161 D36, dated — CO-BOOT LAW CORRECTION of the rider above
(annotate never rewrite): "(160) is SCHEDULABLE again" priced the two lanes
alone. With the 22.60 GiB of standing co-tenant requests this node books (46
non-radiance pods) the row is 120 + 40 + 22.60 = 182.60 over 172.65
allocatable — the pair Pends as the fleet stands and clears only on a drained
node. The 110 + 40 + ~25 ≈ 175 NO verdicts stand, and for this pair the
reason is arithmetic, not margin.]

The RAM column of reality [2026-11-28 cf-160 Q9 re-pin]: the gpu-ai node's 125.08 GiB
era closed when the cards moved — the §D6.2-era sums (180.3 > 125.08 beside claimed
strata; 115.28 ≤ 125.08 with strata down, 9.80 GiB free) survive ONLY as annotated
history above and in the lane comments. On the new node every claim-schedulable
combination listed YES above also fits RAM-wise at the held pairs; "schedulable" on
claims alone still never means "co-boots" unprinted — the boot print adjudicates held
numbers (cf-143 D28(6)/D30(2)); OQ-F/OQ-G values move by a fresh owner ruling, and the
U-1 allocatable receipt stands or returns this whole table (working rule: materially
below premise, < ~135 GiB, the pair table comes back via NEEDS_INFO before any sync).
The claim decides WHO may be scheduled beside a lane; it never pins which card a pod's
process enumerates (the `/dev/dri` hostPath half sits outside plugin accounting —
container-leg law, C04/D17).

## MoE bring-up and restore (owner scale acts only)

[2026-11-28 cf-160 annotation — the paragraph below is the gpu-ai-era record, kept
readable as history by annotate-never-rewrite: strata no longer shares a node with fn.
The MoE lane lives APU-side on gpu-ai; the scale acts below move its own cluster's
replicas, never this pool.] MoE bring-up was one owner scale act in order: scale fn → 0, wait for the fn pod to be gone, then raise strata → 1 — the reverse restored fn, both
directions ruled by the 2026-11-22 parked posture (OQ-K). Any other order booted a
Pending pair: fn's claim pair (2) plus strata's claim (1) is 3 over a pool of 2, and
even claim-free the host RAM of fn's held 110 beside strata's mirrored 110 exceeded the
node. These are OWNER scale moves (the Q10 law: the strata dance is never GitOps-ized);
with git at `replicas: 0` for strata, a hand scale sticks until that Application's next
manual sync — scale and sync timing stay the owner's call, sequenced per the runbook's
restore step.

## Board and runner routing as shipped (the routing wave, 2026-11-22; the fleet home moved 2026-11-28)

- The hourly pipeline runner literal is `gpu-ai/qwen3.8-flash-next-radiance`. Its full
  ruling chain, so nobody re-picks a model: cf-106 OQ-14 raised the runner-model
  question, the 2026-11-09 owner ruling set `gpu-ai/qwen3.8-flash-next-strata-q4`
  ("moves only by a fresh user ruling"), and the 2026-11-22 owner ruling D16 moved it
  to radiance. Consequence accepted at ruling time: the fn lane is now the scheduled
  runner's single point of failure — fn down also stalls the hourly loop. [2026-11-28
  cf-160: the literal STAYS — the provider name and every served id were preserved by
  the relocation, so it resolves unchanged; only the cluster behind the hostname moved.
  The fn hop must therefore keep the id byte-verbatim or the loop silently routes to a
  dead hop — the C02 note law.]
- The `Qwen Dense + Local` card routes to `gpu-ai/qwen3.8-27b-radiance` (D20,
  superseding the kept-27b-q4 row) — an explicit card choice, with the accepted
  consequence recorded at ruling time: that lane rests at `replicas: 0`, so the
  explicit route answers the 502 peer-proxy error until someone scales it up.
- The `10+` background leg stays `gpu-ai/qwen3.8-27b-q4` — that is the llama.cpp
  outer-swap lane inside llama-swap, not a radiance release; this ticket's surface leg
  (surface.sh) REQUIRES it and it is not part of the D20 row.
  [2026-12-14 cf-205 C15, dated: the pick path is `gpu-llama/qwen3.8-27b-q4` now —
  the llama-swap ids left the `gpu-ai` provider at T1 (D-P47 pick-prefix law) — and
  what the outer swap can hold under the D-P44 boot pair is an owner boot choice, so
  an unresident rung is a posture fact, never a catalog defect.]
- Catalog classes per D19's full-trio registration, on the higher-wins ladder: fn
  9/5/1, q27 8/4/0, flash-TP1 7/3/2, q27-TP2 6/2/1, i4r 5/1/0 (the D-22 rung, re-adopted
  for the rebased lane by cf-161 C03 — the ladder grows downward, ranks never stolen) —
  each pod schedules its own queue,
  so the ranks are per-lane class identity, never a cross-pod order. The peers floors
  (5/4/3/2/1) moved WITH the hops onto the gpu router, ranks not stolen (cf-160 C02);
  the two accepted NAMED low ties (D19's fn-low 1 == q27-TP2-low 1, and i4r-low 0 ==
  q27-low 0) are law precisely because five engines mean five separate
  queues. [2026-12-01 cf-161 C04, dated: two more trios join below the fifth, the
  owner's SWAP ruling of 2026-12-01 (D18): radiance-i4r 4/0/0 and radiance-long-context
  3/0/0 — the concurrency lane above the depth specialist. BOTH new lanes carry
  default 0 == low 0 under the dated NAMED amendment naming both: they are the two
  NAMED no-cheap-queue lanes, and the five strict trios stay strict — a third
  un-named default==low trio still reddens the ladder legs. The low-tie set now
  closes over the zero-low set pairwise (D19's C(4,2) = 6): FIVE new named pairs
  (q27↔radiance-i4r, q27↔radiance-long-context, q27-i4r↔radiance-i4r,
  q27-i4r↔radiance-long-context, radiance-i4r↔radiance-long-context) join the
  shipped q27↔q27-i4r tie — six zero-low pairs — and with the rung-1 fn-low ==
  q27-TP2-low pair that is seven named pairs over seven engines and seven
  separate queues. Both hops carry their OWN default-class floor 0 — the long-context byte
  lands 0, the i4r hop's inert 1 flips here, rows and floor moving together.
  [2026-12-08 cf-161 D40 owner ruling, dated: an EIGHTH trio joins below the
  seventh — `qwen4-35b-radiance` 2 / 0 / 0 with its peers hop at floor 0, the
  owner's ladder option O1. It is the THIRD lane the dated NAMED no-cheap-queue
  amendment carries (default 0 == low 0 is legal only because the amendment
  names it; the five original trios stay strict and a fourth un-named collapse
  still reddens the ladder legs), and the reason it must be named is rung
  arithmetic, not taste: the urgent column reads 9/8/7/6/5/4/3/2 and the unnamed
  lanes have taken defaults 5/4/3/2/1, so a strict eighth trio would need a
  landed row to move and the ruling declined that. The zero-low set is five
  lanes, so the pairwise tie closure grows to C(5,2) = 10 named pairs plus the
  rung-1 fn-low ↔ q27-TP2-low pair — ELEVEN named pairs over eight engines and
  eight separate queues; the guard-side re-pin is the same wave's test-lane
  authority move (DECISIONS D40).]]
- **The never-default law.** Six of the seven radiance releases rest at
  `replicas: 0`, and a parked lane's peers hop answers a loud 502 peer-proxy error
  (llama-swap neither health-checks nor hides peers — cf-143 D57). A resting lane is
  never a default and nothing ever fails over into one: 502 means the lane is parked
  and you asked it explicitly — the refusal is the design, not an outage.
  [2026-12-08 cf-161 D40 owner ruling, dated: the machine census is SIX of EIGHT at
  0 — `radiance-long-context` has carried the git default 1 since D35 — and
  `radiance-q435` is the first release whose LANDING COMMIT carries 1 BY RULING.
  The law's substance is untouched by the exception: no lane is a failover
  target, nothing routes to a parked id on its own, and the two W7900 claimants
  still alternate on one card — so the row that rests because this one is UP is the
  alternation working, not an outage.]
  [2026-12-08 cf-161 D42 owner ruling, dated: the machine census is SEVEN of EIGHT
  at 0 — `radiance-q435` parks at replicas 0 — and `radiance-long-context` is again
  the one release that boots by default. The rider above stays as the record of the
  single landing commit that shipped a booted lane by rule; the park is its sequel,
  not a correction of it, and the law is what makes the park safe to land: a parked
  lane is never a failover target, its hop answers 502 loud, and nothing routes to
  the id on its own.]
  [2026-12-08 cf-161 D46 owner ruling, dated: the machine census is SIX of EIGHT
  at 0 again and the boot pair is `radiance-long-context` + `radiance-q435` — one
  110+-class boot and one small-class one, the shape the schedule law funds
  (120 + 24 + 22.60 = 166.60 of 172.65 allocatable). The other two W7900 rows
  still rest, so the alternation alone decides who holds that card, and a booted
  row stays a dated ruling in the default-replicas table rather than a
  hand-flipped replica.]

## Where lane facts live (the convention reconciliation, ask 4)

`custom-values/` stays the repo's SECRETS-ONLY carrier — `OVERRIDE_VIA_CUSTOM_VALUES`
keeps exactly that meaning and no radiance lane has a bitwardenIds leg (the keyless
cf-143 D8 posture has no secret to carry — the trio law's documented skip, relocated
with the fleet; gpu's custom-values gained NO llama-swap entry). The "generic shell +
exact settings per instance" pattern is carried instead by the per-release service
blocks in `services/gpu/prod/values.yaml` (gpu home since cf-160 C02): the appset
`index $.Values $appName` channel makes each block the per-instance DATA home — pack,
served env specifics, memory, claim, replicas. The chart is MECHANISM plus FORM: image
pin and digest ledger, probe law, Recreate + grace, securityContext, the shared models
claim, the Service shape, and both script FORMs on the one mounted ConfigMap carrier
(D35 established the fetch FORM, D43 added the serve-compose FORM). The cf-143/cf-144
"one chart-value home" (cf-143 D15) single-source law is therefore DELIBERATELY
superseded for `charts/radiance` — recorded with cross-cites in that ticket's
`DECISIONS.md` §Conventions (carrier law) and here; the claims cross the
appset→Application chain as POSITIVE ADD/UPDATE only (cf-143 D26).

Consequence of the D43 shape, for anyone reading a running pod: `kubectl describe pod`
and the Argo diff show the wrapper invocation plus the env list — never the final
argv — so the render is not the receipt. The engine's startup print echoes the
COMPOSED argv (the wrapper booted on the lane env); that echo is the boot receipt of
what the engine actually received, and the suite law makes an extra or missing env
entry as red as a drifted value. [2026-11-30 cf-161 C02, annotate: the transport
moved — the wrapper now renders the engine's radiance.yaml from the same env and
the startup line names the rendered file and the pack it was rendered for; that
line plus the config itself are the boot receipt. The suite law is unchanged in
duty: it asserts the rendered config against each lane's ruled profile, extra or
missing keys as red as drifted values.]

## Per-lane first-boot budget law

Every held number above is adjudicated by ITS boot print, not by this table
(cf-143 D28(6)/D30(2)): the first boot of any parked lane captures the printed budget
lines, pins the held value against them, and UP moves only by a fresh owner ruling —
the same discipline cf-144's post-boot DOWN re-pin leg carries for fn (cf-144 P11).
[2026-11-28 cf-160 batched Q9 — annotate-never-rewrite: for THIS ticket only the pairs
re-pinned against the 150 GB premise ahead of any print, receipt-gated by the U-1
allocatable print instead (the rule's carrier moved, the discipline did not); every
number stays the boot print's to correct afterwards.] The step-by-step capture lives
in the runbook's per-lane acceptance step
(`.agents/notes/radiance-on-target-acceptance.md`, Step 12).

[2026-11-23 C06] The `32 GB dGPU` patched-table ledger tag in
`charts/amd-gpu/values.yaml` was deliberately NOT restored with this wave — cf-143's
review judged it non-required and D32(iii) authorized the drop; the sizing facts live
in `.agents/notes/radiance-host-tuning.md` (`mem_info_vram_total` 34208743424 B).
