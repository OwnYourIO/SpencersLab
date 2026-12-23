## AD-437 — gpu model fleet cleanup: TEST-WRITER session (FIRST PR of the run)

Test surfaces for the whole plan (C01/C03–C07; C02 is a doc artifact). The implementation does not exist yet — every new-contract arm is **designed-red** and turns green only when the matching dev chunk lands. Preservation arms (frozen-surface canary, commented hop, strata Q11 surface, whisper Voice row, glimmer grep) stay green.

### New test surfaces
| file | chunk | grades |
|---|---|---|
| `charts/radiance/tests/test_ad437_c01_fleet.py` | C01 | 8 drops, 2 renames + Q3 cascade served ids, replica map 1/0/0/0, MTP=3, open-webui repoint, frozen-surface canary |
| `charts/radiance/tests/test_ad437_c06_glimmer.py` | C06 | parked glimmer lanes, r9700-only claim, filled 1048576 window, lfsSha placeholder hole |
| `charts/llama-swap/tests/test_ad437_c04_catalog.py` | C04 | keep-list prune, peers live-empty, Q11 strata survival, evidence sweep |
| `charts/litellm/tests/test_ad437_c05_restructure.py` | C05 | dropped-lane absence, chain terminal, cascade alias keys, census, Vision/Voice/Experiment |
| `tests/services/ad-437-vllm-removal.sh` | C03 | vllm shell death + catalog parse |
| `tests/services/ad-437-consumers.sh` | C07 | opencode catalogs, immich, minuspod, rulesync sync |

### Frozen-surface law (DECISIONS Q3 rider)
Owner-gated pinned surfaces are **REPORT-expected-red, never edited**: `.agents/loops/*`, `tests/card-reconcile/surface.sh`, `tests/provider-loops/surface.sh`, `tests/pipeline-models/surface.sh` RUNNER pins. The non-owner-gated swift-trio pins in `tests/pipeline-models/surface.sh` are left for C07 dev (frozen-adjacent file — a partial test-session edit would desync the ladder/ctx/mirror legs).

### Pre-existing baseline (NOT caused by this ticket — dev/review triage)
- `charts/radiance/tests`: 19 failed at main 2f82d01c4 (WORKFLOW path `.github/` vs `.github_old/`, engine tag 2.9.0 pin, resting-lane/scrape arms).
- `charts/llama-swap/tests`: 7 failed (2 in `test_vllm_disable_contract.py` `.github/` path drift — die with the file C03 removes; 5 strata/catalog pre-existing).
- `tests/services/ai-router-trio.sh`: c1 PRE-DRIFT host/service-pairs hash != recorded fingerprint.
- `charts/litellm/tests`: 80 passed — green baseline.

---
wekan-card: AD-437 · ad-437-chore-gpu-model-fleet-cleanup · card=SXbHm2f2yAPENMC2G · https://boards.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/SXbHm2f2yAPENMC2G

Lineage: [card](https://boards.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/SXbHm2f2yAPENMC2G) · [coord session](https://openchamber--main--spencerslab-claud--thehackmeister-coder.spencerslab.com/?session=ses_d664213fcffezeKvPPAnuk3Llr)

## Open questions
- [ ] The Q3 cascade moves the old served ids through test surfaces the plan's frozen map does NOT list — `tests/noop-marker/surface.sh`, `tests/cf140-drift/surface.sh`, `tests/legacy-agent-routes/surface.sh`, `tests/cf178-hop/surface.sh`, `tests/cf178-model-routes/surface.sh`, `tests/cf179-router-doctrine/surface.sh`, `tests/agent-board-coord/agents-md.sh`. Who repairs them (a chunk, or a follow-up card)? — why: they are non-frozen but unassigned, and the cascade leaves them stale.
  - [ ] A dev chunk owns the repair
  - [x] Raise to coord as an open question (test session's choice — no chunk names these surfaces)
  - [ ] Follow-up card
- [ ] The 19+7+1 pre-existing baseline reds above: in scope for this run's dev chunks, or triaged separately? — why: they are not caused by AD-437 but will ride the same pytest legs.
  - [ ] In scope (dev fixes as it lands each chunk)
  - [x] Triage separately (test session's choice — pre-existing at main, out of the card's scope)
  - [ ] Note in FRICTION only

## Friction
- [ ] pytest basenames duplicate across chart suites → runs are per-directory (already a repo convention; no new friction). — resolution used: per-directory pytest
- [ ] `helm` dependency tgz absent in a fresh worktree → `helm dependency update` run for litellm/llama-swap/radiance before render-based checks. — resolution used: dependency update (gitignored, not committed)