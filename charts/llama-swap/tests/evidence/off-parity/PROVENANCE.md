# OFF-parity baseline — provenance

- File: `render-default.yaml` — byte-exact stdout of
  `helm template gpu-ai-llama-swap charts/llama-swap --set domain=test.example.com`
- Current capture: 2026-12-21 on branch `ad-437-chore-gpu-model-fleet-cleanup`,
  AD-437 C07 convergence round (the dead-data strip's sanctioned move — the
  unreferenced macros left with the pruned families; see the era-chain section
  at the foot).
- Tooling: helm v3.16.4+g7877b45 (same generation as the run-1 goldens — see
  `evidence/flashnext-pre-chunk-baseline/PROVENANCE.md`)
- sha256: `8dc8c5eb64a5208a223b5fecae5e09396970c38d25a673b7f5521f4a07b92de0`
- Determinism: double-capture diffed clean (no embedded timestamps)
- Content sanity at capture: 5 rendered kinds, the models map IS the 4-id
  keep-list (every entry a fail-fast echo), zero objects or strings matching
  "strata"
- Sanctioned delta vs the previous era, verified BEFORE this re-capture by
  `test_c01_off_render_changed_only_by_sanctioned_catalog_growth` (re-pinned
  to admit the macros strip) and re-checked line-by-line at capture: the
  `macros` map lost exactly the seven unreferenced entries
  (moe, moe-vl-q4, moe-vl-q8, flash-and-q8, ctx-256k, big-ub, ctx-1m — 17
  lines); `server-cmd` + `threads` stay (the helper template composes
  `${server-cmd}` on every rung; the keep-list rungs use `[threads]` only).
  No other object, key, entry, or string moved — the diff is 17 deletions and
  nothing else.

## Era chain

| era | captured | sha256 | reason |
| --- | --- | --- | --- |
| 1 | 2026-10-28 @ `44f5f80d2` (run-2 plan approved, dev waves not started) | `451c149ad70c7e48893e7c208d6f76eef95dc9ffbbe6f4f3d93dc7821af6d8aa` | original capture |
| 2 | 2026-10-30 cf-86 C03 (flash-next heretic family) | `0aa2241c2c5ea803fa978c6e462d16e29cde6d1459de92778787e7ed5a998f4a` | sanctioned catalog + matrix growth, structural arm green |
| 3 | 2026-10-30 cf-86 C04 (27B heretic rung, chart main + q38her) | `dba1c075d2582b7512b073461d95c85b2d0f66ab0867d43a048f0037737e045f` | sanctioned catalog + main-alternation growth, structural arm green |
| 4 | 2026-12-21 AD-437 C04 (the keep-list prune) | `924081b6b6ef615c98e26f187334ea7e25571ea50c0476b398beaca2b18130b9` | sanctioned catalog PRUNE + the shipped image-tag move (unified-vulkan-266 → 285), structural arm green after its retarget |
| 5 | 2026-12-21 AD-437 C07 (the dead-data strip) | `8dc8c5eb64a5208a223b5fecae5e09396970c38d25a673b7f5521f4a07b92de0` | sanctioned macros strip (the seven unreferenced macros left with the pruned families; 17 deletions, nothing else), structural arm green after its re-pin |

Re-baseline rule (cf-86 churn policy, TEST_SPEC §9.8 + §9.9): cf-86 grows the
catalog on purpose (C06 adds no llama.cpp catalog id, so era 3 is expected to be
the last catalog-driven move of this ticket), and CR1.4/P5 renders every catalog
id in every render, so the OFF render MUST move at those landings. The test
session re-captures here in the landing chunk's test round — and ONLY while
`test_c01_off_render_changed_only_by_sanctioned_catalog_growth` is green. A red
there means the change is not confined catalog growth: it is a dev change to the
default-OFF render, and re-capturing would bake the leak into the baseline.

Purpose: r2-C01's byte-parity gate (plan "Commands" OFF-parity line; Q-C ruling —
default-OFF is seven DATA flags, so the bare render must not move by a byte
beyond the sanctioned catalog growth above).
`test_strata_off_parity.py` compares against this file.

Ownership: test-session property (single test-asset authority, run-2 DECISIONS
Conventions). Dev NEVER regenerates this file; a re-baseline (e.g. a deliberate
post-consolidation default-render change) is routed through the test session
and re-provenanced here in the same commit.

## Era chain — cf-143 C10 re-baseline (test session, 2026-11-13)

Deliberate default-render change, routed per the ownership law above: AC2.1
(D26) moves the GPU-claim CARRIER — `charts/llama-swap/values.yaml` goes
claim-LESS, so the default-OFF render legitimately loses exactly the
transferred bare claim. Delta proven by diff before re-capture (fixture
1794 -> 1792 lines):

```
1758a1759,1760   (lines present ONLY in the OLD fixture)
>             limits:
>               amd.com/gpu: 1
```

Two lines, both inside the llama-swap Deployment main-container resources
block; `requests: cpu 1000m / memory 4Gi` byte-identical; zero other lines
moved. Sanctioned-set law UNCHANGED: the structural arm still permits only
id-prefixed fail-fast echo growth in models; any further default-render move
(especially anything re-introducing a tree-global claim) reds the byte arm —
re-capture is NOT the fix for it. The per-cluster carriers now live in the
service overlays (services/gpu bare ADD; services/gpu-ai gpu-8060s ADD) —
OUTSIDE this chart-default render by construction, so this fixture returns to
full immobility for the rest of the ticket.

## Era chain — cf-160 C01 (2026-11-28): NO re-baseline, claim-multiset law

cf-160 moves gpu's bare `amd.com/gpu: 1` overlay ADD 1->0 (block deletion,
the router going claim-less) and flips gpu's amd-gpu entry to the internal
git-path source. Neither is visible in this fixture: the capture renders
`charts/llama-swap` chart defaults only — no service overlay — so the
transferred claim line lives OUTSIDE the chart-default render, the same
construction that made the C10 re-baseline the last move. Claim-neutral at
this layer stays neutral: the byte arm must keep passing against the era-3
bytes through the whole cf-160 wave; a red here after C01 names a chart-side
claim leak, not a service-overlay move, and re-capture would be the wrong
fix (structural arm first, per the churn policy above).

## Era chain — AD-437 C04 (2026-12-21): re-baseline, the sanctioned PRUNE

Routed through the test session per the ownership law above (dev ruling: the
off-parity fixture STAYS as the default-render byte-parity baseline; its subject
moved with the AD-437 C04 prune). Delta proven by diff before re-capture:

1. The models map IS the 4-id keep-list (qwen3-embedding-0.6b, swift-flash-iq4m,
   swift-spellbreaker-q6k, whisper-large-v3), every entry a fail-fast echo —
   the 59 dropped-family rungs left the OFF render with the prune; matrix
   vars/sets re-folded to {wsp, emb06}.
2. The Deployment image tag moved `unified-vulkan-266` -> `unified-vulkan-285`
   — a shipped chart-values fact (the same drift the cf-141 supervisor-pin leg
   reports), not a template change.

The structural arm's growth law retired with the era it pinned and now pins the
prune law (OFF render models == CATALOG_IDS, every entry echo-shaped); the byte
arm re-captured clean (determinism double-capture diffed). The cf-86 churn
policy's "last catalog-driven move" expectation is superseded: AD-437 C04 is a
catalog SHRINK, sanctioned by the card.
