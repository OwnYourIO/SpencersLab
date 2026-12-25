# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- 2026-12-23 · rung: planner · What type is this card (Type checklist blank)? — options: chore (title prefix `chore(ci)`) | feat | dep — taken: chore — slug/type naming only; auto-accepted from card content · open
- 2026-12-23 · rung: planner · Which slug do the surfaces name (spawn metadata said `…-build-speed`, brief carried none)? — options: `…-build-speed` | `…-tuning` (content-derived) — taken: `ad-486-chore-container-build-tuning` on every surface — recorded in DECISIONS.md D2 · open
- 2026-12-23 · rung: planner · What `builder.gc` keep-storage value reconciles with the new 30 GiB PVC? — options: 10GB (unchanged) | 20GB (~⅔, ~10 GiB headroom) | 25GB — taken: 20GB (Q3) — single values line, reversible, dockerd-restart-gated · open
- 2026-12-23 · rung: planner · gpu g7 `DOCUUM_VALUES` pins tag 0.27.4 vs chart 0.27.5 — re-arm or let removal kill the set? — options: re-arm to 0.27.5 | whole-block-removal sanction, set dies — taken: removal sanction (Q4) — a re-armed add-side set would be dead code · open
- 2026-12-23 · rung: planner · Plain `docker build` cannot do `--cache-to` — buildx on the docker driver, or `--cache-from`-only plain build? — options: buildx/docker driver | plain + cache-from only | buildx/docker-container driver — taken: buildx/docker driver (Q5) — push + mint stay byte-unchanged · open
- 2026-12-23 · rung: planner · One `:cache` ref on the instance registry, or one per fleet destination? — options: single `probe_base` ref | per-destination refs — taken: single `probe_base` ref (Q6) — LAN pull, no new credential · open
- 2026-12-23 · rung: planner · Should `--cache-to` run on a first fan with no `:main` and no `:cache`? — options: always | probe-gated — taken: always; only `--cache-from` legs probe-gated (Q7) — first fan creates the cache the second fan hits · open
- 2026-12-23 · rung: planner · Does the live `local-path` class allow in-place expansion of existing `docker-data` claims? — options: expand in place | recreate claims — taken: edit VCT, verify at deployment, recreate as fallback (Q8) — deployment leg, not code · open
- 2026-12-23 · rung: planner · Must `runner.timeout` move with the workflow cap? — options: both 60m | workflow only — taken: both 60m (Q9) — `act_runner` ends jobs at its own cap regardless of the workflow's ask · open