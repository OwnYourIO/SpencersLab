# TEST_SPEC — charts/ai-router (cf-179, agent-test session)

Feature: `.agents/plans/2026/2026-12-cf-179-feat-implement-litellm/`
Scope: the pytest contracts for chunks **C01** and **C02**, written before any
dev edit. Like the llama-swap TEST_SPEC (§ lineage), these tests are the
immutable contract for `agent-dev`/`agent-review`: a test judged faulty
routes back to the test session, it is never edited by the coder.

## 1. Environment laws (AGENTS.md + FRICTION — non-negotiable for a run)

```sh
export PATH=$HOME/.local/bin:$PATH          # helm lives at ~/.local/bin; without it suites mass-skip
helm dependency update charts/ai-router     # fresh worktrees: app-template 5.0.1 tgz before lint/render
python3 -m pytest charts/ai-router/tests -v # per-DIRECTORY only (basenames duplicate across chart suites); python3, never bare python
```

The render recipe is the plan-Commands canonical trio
(`airouter_testlib.CANONICAL_SETS`). Parity is parsed-YAML equality, never
bytes (toYaml drops comments — TEST_SPEC §1 law inherited from llama-swap).

## 2. Files

| file | chunk | arms |
|---|---|---|
| `airouter_testlib.py` | C01+C02 | render helpers, route-separator derivation (OQ-8), catalog reader (D16 source), pure checkers, live re-probe record |
| `test_render.py` | C01 | AC1 lint+render, AC2 sentinel absence, AC3 dir-mount + reloader, AC4 image/port/probes/strategy + `gpu-ai-router` service naming, AC5 master-key secretKeyRef + ExternalSecret shape + no-UUID sweep, AC6 D-8 gate pair, AC7 security context, env-posture + starter master-key floor |
| `test_alias_surface.py` | C02 | AC1 (≥8 lanes / host set derived from the gpu charts keys / wire ids = catalog / 7200 timeouts / global timeouts), AC3 (rungs vs catalog `limit.context`), AC5 (no `default_reasoning_effort`, effort only in `litellm_params`; OQ-9 budgets planning=high research/explore=medium; code/runner/flash-local carry NO override — D21), AC6 (metrics allow-list + posture), AC7 (class `extra_body.priority` at the catalog trio rungs — read live), passthrough group (catalog-derived vision rows + the seven chunk-named ids), compat aliases + wildcard ban. Every arm has an in-memory planted falsifier |
| `test_uniqueness.py` | C02 AC2 | exposed-name uniqueness (model_name ∪ model_group_alias), `cf179-fabricated-shadow` dual-kind control, group-twin control, and a plant that round-trips through a real `helm` render |
| `test_fallback_chain.py` | C02 AC4 | pre-call checks / both health flags / tuning keys, chain monotonicity + rung-adjacency + terminal 1048576 + full chat-group coverage + passthrough absence, falsifier trio (down-rung / flags-off / terminal-chain), router rest, tokenizer & salt stances, and the D15 doctrine/safety-net/terminal comments read from the values SOURCE (toYaml strips comments — the render cannot carry that arm) |
| `test_config_golden.py` | C02 AC8 | golden presence (capture recipe in-file, red until C02 completion), normalized-YAML equality with path-level diffing, comparator self-proof |

## 3. Name-spelling law (OQ-8)

`route:*` colon names are probe-gated; the hyphen fallback must not need test
edits. Hence: **no test hardcodes the separator**. `route_sep()` derives it
from the rendered surface (mixed separators = "half a sweep landed" red); the
catalog⊆config parity (`tests/litellm-catalog/surface.sh`) sets-compares the
DERIVED alias names. A colon→hyphen flip therefore reddens exactly two
surfaces — the config and the catalog rows — never this suite's code.

## 4. Red/green posture at test-write (2026-12-09, before any dev chunk)

`charts/ai-router` does not exist yet, so EVERY arm here is designed-red with
an implementation-missing message naming C01 or C02 — the designed shape for
this ticket (cf. llama-swap TEST_SPEC §3). Nothing may be weakened to go
green. Expected completion bars: after C01 → `test_render.py` fully green,
C02 suites red (no alias surface); after C02 → this directory fully green
(the golden arms green at C02 capture time); `charts/llama-swap/tests` stays
green across the whole ticket (byte-frozen surface, D14 — C02 AC9).

## 5. Deviations / re-expressions (flag disagreements to coord NOW)

1. **C02 AC4's "comments present"** is checked against `charts/ai-router/values.yaml`
   text, not the render: Helm `toYaml` emits no comments, so the render can
   never carry that arm (same class as the llama-swap TEST_SPEC §5 notes).
2. **`route:flash-local`'s budget — PINNED as lane default (coord ruling
   2026-12-09, DECISIONS D21):** the approved OQ-9 table covers the role
   routes; flash-local is the kickoff combination route and carries NO
   injected effort param, pinned by `check_budgets` beside code/runner.
   (Interim state before the ruling: the arm was omitted pending confirmation;
   the sim re-verified the pinned shape CLEAN in both OQ-8 spellings.)
3. **Per-deployment 7200 pin scoped to lane deployments** + global router/
   request timeouts + "never set below 7200 anywhere" — the C02 task texts
   carry the per-deployment pair for lanes; passthrough entries stay free to
   ride the global.

## 6. Trace: AC → test

C01-1→lint/render · C01-2→sentinel · C01-3→mount+reloader · C01-4→image/
probes/strategy/service-name · C01-5→AC5 pair+UUID sweep · C01-6→gate pair ·
C01-7→security · C01-8→the suite itself · C02-1→lanes/timeouts/aliases/
passthrough/compat · C02-2→uniqueness (shadow control) · C02-3→rungs ·
C02-4→chain + doctrine comments + falsifier trio · C02-5→reasoning placement
· C02-6→metrics · C02-7→class rungs (catalog-sourced) · C02-8→golden ·
C02-9→(external) the llama-swap suite re-run by review.
