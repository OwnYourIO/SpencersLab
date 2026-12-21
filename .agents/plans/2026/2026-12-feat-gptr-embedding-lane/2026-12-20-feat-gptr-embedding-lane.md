# PLAN: gptr-mcp embedding lane — CPU-seat delta, verification, and model breakouts
feature: 2026/2026-12-feat-gptr-embedding-lane
card: `CARD.yaml` — BOARD RUNS ONLY. Card AD-401 (dbQY9ad5Sb6HqYKDT); coord writes CARD.yaml at kickoff.

HARD CONSTRAINT (card + owner): **no research via `dev-gptr-mcp` anywhere in this plan's execution** — its embeddings are degraded; that is what this ticket fixes. Zero calls in EXPLORE/RESEARCH rounds; keep it that way.

## Goal

Tune the Qwen3-Embedding-0.6B rung's R3 CPU-seat delta on the gpu-ai instance (`-ngl 0`, `-t 8`, matrix-main conjunct dropped) while the LiteLLM embedding row KEEPS its landed AD-388 C04 shape (api_base stays at gpu-llama-swap, both boxes stay enabled — owner rulings Q1/Q2), verify the consumer chain end to end, and wire the three model breakouts (NemoChonk, swift-spellbreaker requantize, flash-swift) as inert/disabled/parked repo-side surfaces whose enablement rides owner legs.

## Out of scope

- **The requantize build itself** (swift-spellbreaker Stage-A torch merge + Stage-B convert/quantize) and any `.rad`/GGUF artifact production — no docker/torch in agent sessions; the recipe rides the plan text as owner/executable-outside-repo steps (C03).
- Engine/pin bumps: llama-swap 284→285 and radiance 2.10.1→2.11.0 ride renovate PRs; **merge is an owner leg** (repo hard rule: never hand-bump). This plan lands nothing that requires them merged.
- Vector DB work — dropped, owner ruling (Qdrant not needed; gpt-researcher 0.17.0 has no VECTOR_STORE config, /tmp/opencode/gptr-embedding-research/RESEARCH.md).
- Switching the embedding pick — owner ruled DON'T SWITCH (RESEARCH-alternatives.md).
- Booting any parked lane (replicas stays 0; boot + disk are owner legs, cf-255 precedent).
- CONTEXT_FILTER changes — stays AUTO (owner ruling).

## Commands

- test: `export PATH=$HOME/.local/bin:$PATH && (cd charts/litellm && python -m pytest tests/ -q) && (cd charts/llama-swap && python -m pytest tests/ -q)` (pytest per-directory — basenames duplicate across suites)
- lint: `helm lint charts/litellm charts/llama-swap charts/radiance`
- template: `helm template charts/litellm && helm template charts/llama-swap && helm template charts/radiance`
- smoke (grep checks): per-chunk, listed in each chunk's acceptance criteria.

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | R3 CPU-seat delta + consumer verification (no seat flip, no api_base repoint) | M | 1 | [] | — |
| C02 | NemoChonk breakout wiring (disabled catalog + parked Radiance lane; enablement engine-gated) | M | 2 | [C01] | Same matrix/enablement lines and litellm model_list grammar C01 reshapes |
| C03 | swift-spellbreaker requantize breakout (catalog family + matrix var + litellm row; artifact placeholder) | M | 2 | [C01] | Same llama-swap values + litellm surfaces C01 edits |
| C04 | flash-swift breakout at IQ4_M (served id beside qwen3.8-flash-next + litellm rows + parked Radiance lane) | M | 2 | [C01] | Same surfaces; cf-255 C01 lane-block template touches services/gpu roster C01's gpu-box surface touches |

C02/C03/C04 are independent of each other — run in id order.

## Wave order

1. C01
2. C02, C03, C04 (independent; run in id order)

## Risks / assumptions

- **Seat tension RESOLVED by the batched round (Q1/Q2/Q3)**: the LiteLLM embedding row KEEPS its landed shape — api_base stays at `gpu-llama-swap` (gpu box), both boxes stay enabled, the gpu-box AD-388 C04 flip is NOT reverted. The R3 CPU-seat delta still lands on the gpu-ai row (`-ngl 0`, `-t 8`, main conjunct dropped): the CPU seat exists and is tuned, it is simply not the LiteLLM row's serving seat.
- Breakouts land **inert**: family blocks `enabled: false`, matrix vars unwired from any main set until enablement, Radiance lanes `replicas: 0`. Every gated surface is reversible by deletion.
- Precondition ledger (owner legs, blocking enablement only — not landing): llama-swap ≥285 merged (NemoChonk GGUF load), radiance ≥2.11.0 merged (NemoChonk .rad load), disk ruling 285.90/300 GiB (any second .rad pack), requantize artifact built + published (C03 serving).
- Live embedding smoke is post-deploy owner/deploy-watcher territory — agent sessions cannot reach cluster-internal services; verification is render/test/grep-green here, live `/v1/embeddings` check named as a deploy-follow-up leg.
- Test/golden surfaces move with every matrix/enablement change (EXPLORE.md gotchas): `charts/llama-swap/tests/golden/*.yaml`, `charts/litellm/tests/golden/`, the ad388 tests, `test_flashnext_blast_radius.py`'s embedded main expression.

## Open questions

All eight answered in the batched round (2026-12-20); answers folded into C01/C04 and DECISIONS.md. Ledger entries re-stated in `QUESTIONS.md` (coord re-statuses).

- **Q1 (seat resolution — RESOLVED).** Which instance serves the embedder? — **ANSWER: KEEP GPU-BOX** — the LiteLLM embedding row's api_base STAYS at `gpu-llama-swap` (the landed AD-388 C04 shape is correct; no repoint). C01's api_base flip VOID.
- **Q2 (gpu-box enablement — RESOLVED).** Disable the gpu-box emb06 flip? — **ANSWER: KEEP BOTH ENABLED** — both seats serve the family; C01's disable delta VOID.
- **Q3 (thread pin — RESOLVED).** — **ANSWER: `-t 8`** — the R3 CPU-seat row still gets the accepted delta (`-ngl 0`, threads pinned `-t 8`, keep `--embeddings -c 8192 -np 2 --cache-ram 0`, drop the matrix-main conjunct): the CPU seat exists and is tuned; it just is not the LiteLLM row's serving seat.
- **Q4 (NemoChonk track choice — RESOLVED).** — **ANSWER: defer both tracks** — disabled catalog entry only, as planned.
- **Q5 (spellbreaker identity — RESOLVED).** — **ANSWER: as guessed** — served id `swift-spellbreaker-q6k` + `<PLACEHOLDER>` artifact location.
- **Q6 (flash-swift rung — RESOLVED, USER OVERRIDE).** — **ANSWER: IQ4_M, NOT IQ3_S** — wire the catalog/lane surfaces at IQ4_M; the disk-arithmetic enablement gate stays (IQ4_M is larger than IQ3_S — the 285.90/300 GiB precondition binds harder); parked-lane shape kept.
- **Q7 (engine PR state — NOT IN ROUND).** Stays a coord read: one `readonly-forgejo` read settles whether a llama-swap 284→285 renovate PR exists; the bump is an owner-leg precondition either way.
- **Q8 (disk ruling — RESOLVED: PENDING).** — **ANSWER: "It's fine, continue"** — .rad legs stay parked; the pending-ruling stands.
