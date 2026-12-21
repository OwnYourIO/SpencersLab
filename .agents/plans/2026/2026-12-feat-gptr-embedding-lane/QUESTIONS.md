# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- YYYY-MM-DD · <rung: research|placeholder|reversible|planner|user> · <the question> — options: <a | b | c> — taken: <the answer picked + one-line why> · <open|resolved>

- 2026-12-20 · user (batched round) · Q1 seat resolution — which instance serves the embedder? — options: gpu-ai CPU seat | keep gpu-box | dual-seat — taken: KEEP GPU-BOX; LiteLLM api_base stays at gpu-llama-swap (landed AD-388 C04 shape correct); C01 repoint void · resolved
- 2026-12-20 · user (batched round) · Q2 gpu-box enablement — disable the AD-388 C04 flip once the seat moves? — options: disable | keep enabled — taken: KEEP BOTH ENABLED; both seats serve the family; C01 disable delta void · resolved
- 2026-12-20 · user (batched round) · Q3 thread pin — pin the CPU-seat rung's threads explicitly? — options: -t 8 | keep -t 10 macro — taken: -t 8; R3 delta still lands (-ngl 0, keep --embeddings -c 8192 -np 2 --cache-ram 0, drop matrix-main conjunct) · resolved
- 2026-12-20 · user (batched round) · Q4 NemoChonk track choice — native vs IQ8R .rad; GGUF secondary at all? — options: native | IQ8R | defer — taken: DEFER both; disabled catalog entry only · resolved
- 2026-12-20 · user (batched round) · Q5 spellbreaker identity — served id + artifact location? — options: as guessed | other — taken: AS GUESSED (swift-spellbreaker-q6k + PLACEHOLDER artifact) · resolved
- 2026-12-20 · user (batched round) · Q6 flash-swift rung — IQ3_S vs IQ3_XXS? — options: IQ3_S | IQ3_XXS | other — taken: IQ4_M (USER OVERRIDE of the best guess); disk-arithmetic enablement gate stays, binds harder; parked shape kept · resolved
- 2026-12-20 · user (batched round) · Q8 disk ruling — when does the owner rule on the 285.90/300 GiB claim? — options: rule now | pending — taken: PENDING ("It's fine, continue"); .rad legs stay parked · resolved
- 2026-12-20 · rung 4 (experiment) · Q7: does a llama-swap 284→285 renovate PR already exist on the forge? — options: yes | no — taken: YES, PR #488 "WIP: Update ghcr.io/mostlygeek/llama-swap Docker tag to v285" (head renovate/ghcr.io-mostlygeek-llama-swap-285.x, open) — coord settled it with one readonly-forgejo list read; NemoChonk GGUF precondition names PR #488's merge (owner leg, WIP) · resolved
- 2026-12-20 · rung 7 (user, batched round) · Q1 seat resolution: gpu-ai Strix APU CPU seat (R3 ACCEPTED) vs gpu-box (landed AD-388 C04 api_base) — options: gpu-ai CPU seat | gpu-box — taken: gpu-ai CPU seat (R3 owner-accepted verdict); C01 flips the api_base · resolved (SUPERSEDED by the round: user kept gpu-box — the round-answer entry above stands)
- 2026-12-20 · rung 7 · Q2 disable the gpu-box emb06 flip once the CPU seat serves? — options: yes | no — taken: yes (one serving seat; duplicate would thrash the family) · resolved (SUPERSEDED by the round: user kept both enabled)
- 2026-12-20 · rung 7 · Q3 thread pin: -t 8 (requests.cpu) vs the -t 10 macro — options: -t 8 | -t 10 — taken: -t 8 (cgroup allowance is the R3 ruling) · resolved (confirmed by the round)
- 2026-12-20 · rung 7 · Q4 NemoChonk track: native vs IQ8R, and does the GGUF secondary track land now? — options: defer both (disabled catalog only) | IQ8R now | native now — taken: defer both — enablement gated on PR #488 merge + radiance bump + disk ruling, all owner legs · resolved (confirmed by the round)
- 2026-12-20 · rung 7 · Q5 swift-spellbreaker served id + artifact location — options: swift-spellbreaker-q6k + PLACEHOLDER artifact | other — taken: swift-spellbreaker-q6k with PLACEHOLDER (build rides outside the repo) · resolved (confirmed by the round)
- 2026-12-20 · rung 7 · Q6 flash-swift rung: IQ3_S (~78 GiB) vs IQ3_XXS — options: IQ3_S | IQ3_XXS — taken: IQ3_S (R4's fit), enablement gated on disk arithmetic · resolved (SUPERSEDED by the round: user override IQ4_M)
- 2026-12-20 · rung 7 · Q8 disk ruling timing for any .rad leg — options: pending (all .rad legs parked) | ruled now — taken: pending; every .rad leg stays parked per the card · resolved (confirmed by the round)
- 2026-12-21 · rung 6 (planner consult, coord-ruled) · C01 AC4 contradiction: chart-default-main emb06 drop reddens test_ad388_embedding_enablement (gpu rung would be setless) — options: amend the ad388 test | scope the drop to gpu-ai only — taken: scope to gpu-ai only (Q1/Q2 keep the gpu box as an enabled seat; R3 delta is gpu-ai-only) — DECISIONS.md Addendum; no test amendment needed · resolved
