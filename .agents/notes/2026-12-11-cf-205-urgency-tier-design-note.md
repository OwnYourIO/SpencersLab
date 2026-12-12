# Urgency tiers vs the parallel-session limit — cf-205 design note (deliverable 5)

Dated 2026-12-11 (owner cf-205 batched round; rulings D-P12/D-P14/D-P15; levers closed by D-P23 on 2026-12-12). Grounding is cited, never re-derived: `RESEARCH.md` R2 §1 (queue layers), §2 (priority value spaces), §8 (design options), §9 (risk notes) and §11 (probes) in the ticket folder `.agents/plans/2026/2026-12-cf-205-feat-urgency-and-model-updates/`, plus the Class-lane model table in `.rulesync/skills/pipeline-models/SKILL.md` — that table stays the single authority for the board-`Priority` mapping; this note explains what the tiers do at the engine and what they can never do.

## 1. There is ONE real queue

On the live path (client → llama-swap → radiance pod) llama-swap is a pass-through for peers — it queues nothing, caps nothing, reorders nothing (R2 §1). The one real queue is the radiance engine's admission queue, ordered `(priority desc, arrival asc)` in both `waiting_` and `running_` (R2 §1). LiteLLM's own priority queue is a lower-wins beta that consumes the client's `priority` and never forwards it — dormant for this fleet and not a tier layer (R2 §4); the tier mechanism is the alias row's `extra_body.priority` stamp, which lands as the engine integer. So a tier is nothing but a chosen engine-queue integer plus lane and effort identity.

## 2. What bumping buys — and what it NEVER buys

BUYS (R2 §1, §9.1): **(a) wait-order** — a higher-priority waiter takes the next freed card ahead of lower-priority waiters; **(b) preemption-victim order** — under KV pressure the victim is picked from the back of `running_` = lowest priority, latest arrival, so a bumped request is less likely to be the one kicked.

NEVER buys — this is the answer to "does urgency raise my parallel-session limit?": **not capacity, only re-ordering of the waiters**.

- The `max-num-seqs` card pool is absolute: a fresh request is admitted only when a card index is free, and a full pool answers `RAD_E_FULL` to ANY priority. The pool sizes (8 long-context / 12 q435) are the owner's parallel-session limit; this ticket leaves them untouched by design and no priority value beats them.
- The HTTP admission gate is priority-blind: overflow past `8×max-num-seqs` in-flight answers **429 "the admission queue is full; retry after Ns"** with no class awareness (R2 §1). Under full pool + full admission queue even Interactive gets the 429.

## 3. Five coexisting scales — the polarity landmine

Every authored artifact must restate the polarity per value (R2 §9.4; the retired vLLM 1/5/9 inversion is this repo's own footgun precedent):

| Scale | Polarity | Status in this fleet |
|---|---|---|
| radiance engine `body.priority` | **higher-wins** | the only ordering that acts, since cf-143 |
| board card `Priority` NUMBER | **lower = more urgent** — INVERTED vs the engine | intake only; the class-lane table maps intervals onto tiers |
| LiteLLM proxy beta queue `priority` | lower-wins — INVERTED | unused, dormant, never forwarded — keep it unused |
| LiteLLM deployment `order` | lower tried first | selects WHICH deployment, not request order; unused |
| llama-swap FIFO per-model routing priority | higher-wins | unused — radiance peers bypass its scheduler entirely |

The inverted pair (board field vs engine) coexists by design: the board field is a human statement of urgency, the class-lane table translates it, the alias row stamps the engine integer.

## 4. Starvation is by design

Aging exists only WITHIN a priority class (`--sched-max-wait-ms`, default 120 s, and only under the throughput policy's sort — R2 §1). There is no cross-class aging: **a bottom-tier (Low) request starves indefinitely while higher classes keep arriving.** That is ruled behavior, not a bug to fix at the client — the `10`+ background leg and tier 5 are genuinely background-able by design (class-local starvation, R2 §1).

## 5. Preemption — who gets kicked, when, at what cost

Only under KV pressure, after bounded prefix-cache eviction rounds: the scheduler preempts from the back of `running_` (lowest priority, latest arrival); a forced victim appears only when a preempted prefill goes overdue past `--preempt-wait-ms` (5 s), and never a runner still building its prompt (R2 §1). Preemption is BY RECOMPUTE: the victim re-enters `waiting_` keeping its original arrival number — front of its own class — and pays a full re-prefill. On the long-context lane that is the most expensive victim class on the fleet.

Thrash caveat (R2 §9.3): many top-rung agents on one lane under KV pressure produce a kick-recompute loop against exactly the deep sessions the fleet exists for. Mitigations that are policy-side and available today: keep interactive generations short (cheap to be victimized AND cheap to preempt others), and cap how many cards may ride the top rung by POLICY (coord + reconcile only, per the card's own scope).

## 6. Option A's honest limit

Option A (ruled, D-P12) maps tiers 1/2/3 onto each live lane's TOP rung and tiers 4/5 onto its 0 rung (class-lane table: live-lane cells `3 / 2` on the three top rows, `0 / 0` on the two lower ones). Consequence, stated plainly: **tiers 1 (Interactive), 2 (Urgent) and 3 (High) share one engine rung per lane** — they are name-level distinctions today; and tiers 4/5 tie at 0 on the named no-cheap-queue lanes. Ordering is real across {1,2,3} → {4,5} and meaningless within each group, per lane.

## 7. Option B — the only path to strict 5-way ordering

Strict per-tier ordering on one lane requires **Option B**: the owner re-rules each live lane's ladder to five distinct rungs (R2 §8). Engine physics accepts it (any int); the cost is governance — every rung byte is an owner ruling, the ladder ledger and its per-lane evidence files, the trio census era, goldens and catalog re-pins all move together. **DECLINED for this run** (owner Q3, D-P12; D-P14 keeps Option B as the documented owner-decision alternative only). It stays the named path if the "bump UP the queue" demand is ever read as strict per-tier ordering rather than the three-band collapse.

## 8. The Interactive tier

Interactive = the lane's top rung + short-output discipline + prefix-cache hits (repeated short prompts re-prefill cheaply; there is no SJF/short-job shaping in the engine — R2 §6). Zero-config today: a direct client posts its own `priority` on the served id; post-T1 it rides `route:interactive` / tier aliases. A **dedicated always-on interactive lane is RULED NO** (Q6/D-P15): the isolation-at-parked-capacity alternative is recorded here as the rejected option only — it buys never-queueing-behind-agent-agents at the cost of one more card claimant on pools that already share one card (R2 §6).

## 9. Levers — PENDING-owner at plan time, RULED leave-untouched (D-P20 → D-P23)

The two engine-side levers that change queue BEHAVIOR (not priority): `--sched-policy throughput` (aged + cheapest-prefill-first sort within a class) and `--prefill-room-gate on` (the GUIDE-prescription pair for many-long-sessions, R2 §9.3). Neither is authored on the live lanes; engine defaults (latency, gate off) bind. Status: **PENDING when the plan was approved (D-P20); RULED on 2026-12-12 — LEAVE UNTOUCHED this run (D-P23).** These flags are owner territory: a future ruling arrives as a per-lane env addendum to this section plus the chart byte, never a rework of anything cf-205 shipped, and no agent authors them.

## 10. Retry re-stamp (P5 pending)

A retry or context-window fallback re-selects and re-sends, so the alias `extra_body.priority` re-stamps on every attempt (INFERRED — probe P5, R2 §11, owed). Until the receipt lands, do not assume a fallback leg keeps a client-sent priority: with aliases it is re-stamped by the deployment row; the probe is what turns the inference into a fact.

## 11. Owner legs — live probes (never agent-run)

The urgency story closes with the owner-gated probes (R2 §11): **P1** the money probe — two un-prioritised deep requests occupy cards, then a short `priority: 3` one must reach first-token ahead of the un-fielded waiter; **P2** the any-int wire receipt; **P3** the 429 overflow shape at the lane's `8×max-num-seqs` admission depth (documents the floor of urgency from §2). P4–P6 (extra_body collision, retry re-stamp, OpenChamber tier flip) ride the same owner windows. The designed-red ledger in `STATE.json` tracks them; none is a chunk.

**Read of the whole design in one line:** urgency rides one integer on one real queue; bumping re-orders the wait and the victims, never the capacity — the `max-num-seqs` parallel-session limit and the priority-blind 429 gate stand above every tier, the three top tiers share the lane top rung by ruling until the owner re-rules a ladder (Option B), and the bottom tier starves by design.
