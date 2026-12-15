# PLAN: Increase --prefix-cache-mib to 32 GiB for radiance swift tp2 (host-tier eviction storm)
feature: 2026/2026-12-chore-radiance-swift-prefix-cache-32g
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze. Board-run read order position 2: after `STATE.json`, before the chunk file. Schema + writer law: the wekan-mcp skill's CARD.yaml section — cite it, never restate it here.

## Goal
Double the radiance engine's host parking tier on the `radiance-swift-tp2` lane from 16384 MiB (16.00 GiB) to 32768 MiB (32 GiB) so the W-tier working set stays host-resident and stops the VRAM↔prefill eviction storm (AD-269: 723 entries / 2892 tokens got no host copy). One values-side byte move plus the required test-lane re-pin of the Swift pair law; the card's ask is the tier byte only.

## Out of scope
- The chart FORM (`charts/radiance/values.yaml:295-296` — the OPTIONAL `prefix-cache-mib` channel already renders the env value; no chart change) and any chart version bump (CI mints tags).
- Any other lane's `RADIANCE_PREFIX_CACHE_MIB` — the family-figure lanes keep 16384 (or long-context's 30720) by the do-not-harmonize law (D38 precedent, `.agents/notes/radiance-multi-instance-roster.md:151`).
- The lane's memory band (40Gi/60Gi, `services/gpu/prod/values.yaml:5772-5778`) — untouched; the band-vs-tier sizing question rides to the owner as a boot-print-adjudicated rider (Open questions Q1).
- Boot/scale acts, deploy legs, and the token-figure print — fleet law is PRINT ADJUDICATES; the doubled tier prints its own boot figure at the next restart (an owner/deploy leg, not this plan's).
- `custom-values/` — no prefix-cache match in `custom-values/gpu/`; nothing to wire.
- The token equivalence 2410192→(doubled figure): card-only provenance, appears nowhere in-tree (EXPLORE §4).

## Commands
- test: `export PATH=$HOME/.local/bin:$PATH && pytest charts/radiance/tests/ -q` (per-directory; basenames duplicate across chart suites) — the pair-law legs (`test_tp2_variants.py`, `test_i4r_acceptance.py`) and the render-vs-profile leg (`SWIFT_TP2_PROFILE` registered at `radiance_testlib.py:3000`) are the teeth.
- lint: `export PATH=$HOME/.local/bin:$PATH && helm lint charts/radiance`
- template: `export PATH=$HOME/.local/bin:$PATH && helm template charts/radiance` (chart untouched; run as regression proof, not a gate on new bytes)
- grep: `grep -n -A1 'RADIANCE_PREFIX_CACHE_MIB' services/gpu/prod/values.yaml` — the ten-lane inventory must show exactly one moved row (`radiance-swift-tp2` → "32768"), nine unchanged (EXPLORE §1 pins the line numbers).
- quality: `npx aislop` on the touched files (repo hard rule; CI runs `aislop ci --changes`).

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | swift-tp2 tier 16384→32768 + pair-law re-pin | S | 1 | [] | — (single cohesive chunk: the values move and the testlib re-pin are ONE commit or the pair law is red in between) |

## Wave order
1. C01 — the only chunk.

## Risks / assumptions
- The tier lands inside the pod cgroup (values comment :5728-5729); +16 GiB against the 60Gi limit is a boot-print-adjudicated sizing question (Q1) — the plan proceeds at 32 GiB because the card IS the ask, and the rider is recorded for owner adjudication, never resolved in-tree.
- The FLASH_PAIR_LAW swift row re-pin (`authored` 5→6, `prefix-cache-mib` joining `value_leaves`) is REQUIRED, not optional: without it the pair-fold walk fails on both `test_tp2_variants.py:222,232` and `test_i4r_acceptance.py:138-147,420`. Exact D38 precedent shape (`test_tp2_variants.py:192-197` docstring records fn↔long-context 6→7 the same way).
- `SWIFT_TP2_PREFIX_CACHE_MIB` is currently defined-but-UNUSED (`swift_tp2_profile()` inherits `SWIFT_PREFIX_CACHE_MIB` from `swift_profile()`); the profile spread must ADD the override key or the constant bump is inert and the render-vs-profile leg fails.
- Comments must be dated, append-only annotations — never rewrite the "family figure 16384" history sentences (roster note D38 row is the precedent text shape).
- No docker daemon needed (values + test-lane change only; no container build).

## Open questions
One line per entry: every question planning raised and continued past rather than
parked on, with the guess the plan was built on. The plan-approval round presents
this list whole, in one batch; the answers come back the same way. `None` when the
plan carries no open input.

- **Q1 (EXPLORE §5).** The prefix-cache tier lives inside the pod cgroup against the 40Gi request / 60Gi limit band (services values :5772-5778; the :5761-5764 comment priced that headroom at the 16Gi tier); +16 GiB of host tier against that ceiling is a sizing question the card does not address — recommended/best-guess taken: the owner's card IS the ruling (32 GiB requested explicitly), plan proceeds at 32 GiB and records the band question as a dated risk rider for owner/boot-print adjudication — impact: if the boot print shows the 60Gi ceiling cannot hold the doubled tier, a follow-up card owns a memory-band edit (or a smaller tier); no in-tree byte pre-resolves it.

