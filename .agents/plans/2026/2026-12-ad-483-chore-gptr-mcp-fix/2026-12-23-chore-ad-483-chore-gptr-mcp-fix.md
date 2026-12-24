# PLAN: gptr-mcp — land AD-483 leg 2: tier-alias repin + test alignment

feature: 2026/2026-12-ad-483-chore-gptr-mcp-fix
card: `CARD.yaml` — BOARD RUNS ONLY (a non-board folder has no such file; nothing to read). The card this run holds; coordinator-written at kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze.

## Goal
Repoint the `services/dev/prod/values.yaml` gptr-mcp entry's three model
pins from the retired AD-382 lane ids to the AD-441 ai-router tier aliases
(`openai:Small` / `openai:Medium` / `openai:Medium`, owner ruling) and
align `tests/services/ad-388-gptr-mcp.sh` t1's expectation tuple to the
same ruling, in one chunk so the pair lands together.

Leg 1 (client timeout removal in `.opencode/opencode.jsonc`, t2 absence
flip, live-verified with deep_research at 223 s) is ALREADY COMMITTED as
the branch base `5e3bba7e9` — reconciled, not re-planned.

## Out of scope
- `charts/gpt-researcher/values.yaml` `openai:Fast`/`Smart` pins (stale
  vs the litellm chart since AD-441) — open question Q1; separate card
  unless the owner folds it in. Its `tests/test_render.py` expectations
  ride with it.
- `charts/litellm/**` — the Small/Medium rows already exist (verified:
  `values.yaml:388/405/418/431`); nothing to change there.
- `.opencode/opencode.jsonc` — leg 1 landed it; t2's logic is done.
- Renaming `FAST_LLM`/`SMART_LLM`/`STRATEGIC_LLM` env vars themselves —
  the container reads those names; only the values repin.

## Commands
- test: `bash tests/services/ad-388-gptr-mcp.sh t1 t2` (primary gate;
  helm auto-discovered at `$HOME/.local/bin/helm`, no PATH export needed —
  verified 2026-12-23; t1 skip-with-warning is acceptable if the OCI
  registry is unreachable)
- test: `bash tests/services/ad-388-c04-embedding.sh` (sibling guard —
  must stay green; leg 2 touches no EMBEDDING surface)
- lint: `python3 -c "import yaml; yaml.safe_load(open('services/dev/prod/values.yaml'))"`
  (no yamllint lane exists in this repo — PyYAML parses inside the scripts
  are the YAML sanity, per EXPLORE §6)
- smoke: `bash tests/services/ad-388-gptr-mcp.sh` (full run: t3 rulesync
  check is unaffected — no rulesync source changes; t4 baseline filter
  unchanged)

## Chunks
| id  | title                                              | size | wave | depends_on | why the dependency |
|-----|----------------------------------------------------|------|------|------------|--------------------|
| C01 | Repin the three tier aliases in values.yaml + t1   | S    | 1    | []         | — (the values repin and the test tuple are parity-pinned: t1 fails against EITHER side alone, verified 2026-12-23) |

## Wave order
1. C01 (only chunk)

Baseline evidence (measured 2026-12-23, this worktree): t1 FAILS today on
exactly the three model pins — the script still expects the pre-C20
`-radiance-` served ids while values.yaml carries the post-C20 raw lane
ids. Leg 2's repin AND the tuple rewrite must land in the same commit to
make t1 green; neither alone suffices.

## Risks / assumptions
- **Spelling is grounded, not guessed**: `openai:Small` / `openai:Medium`
  verified against `charts/litellm/values.yaml` (`model_name: Small` at
  :388, three `Medium` rows at :405/:418/:431; no Fast/Smart rows exist
  since AD-441) and the house `openai:<model_name>` form proven by the
  landed EMBEDDING repin (`openai:qwen3-embedding-0.6b`). Medium is a
  3-row failover group — a client addressing `Medium` gets the
  lowest-`order` present member (glimmer first); that is the tier's
  designed behavior, not a risk to this chunk.
- **ArgoCD end state is post-merge**: the acceptance's "ArgoCD sync lands
  it" happens after the PR merges and the dev fan applies — the chunk's
  local gate is the test script + parses; the deploy leg watches the
  cluster.
- Easy-difficulty card: two small edits, one chunk, one commit. No
  cluster mutation, no chart change, no secret, no rulesync surface.
- Commit trailer law: `Card: AD-483 ad-483-chore-gptr-mcp-fix` via
  `git interpret-trailers`.

## Open questions
- **Q1 (scope, from EXPLORE open question 1).** `charts/gpt-researcher/values.yaml:87-89`
  still pins `openai:Fast`/`openai:Smart`/`openai:Smart` against a litellm
  chart that no longer serves those names (graded by
  `charts/gpt-researcher/tests/test_render.py`). Separate follow-up card,
  or fold into this leg? — recommended/best-guess taken: SEPARATE CARD
  (the card title and description scope to the fleet values entry; the
  backend chart's render test is its own subsystem) — impact: if the owner
  says fold-in, a second chunk C02 repins those three values plus the
  test_render expectations and rewords its comment block (~+1 chunk, no
  wave change).
- **Q2 (cosmetic, from EXPLORE open question 2).** The t2 comment at
  `tests/services/ad-388-gptr-mcp.sh:177-178` still describes the old
  timeout-pair shape. Tidy in the same touch, or leave? —
  recommended/best-guess taken: TIDY (folded into C01; two comment lines
  in the file C01 already touches, currently contradicting the assertion
  below them) — impact: none either way; C01 is planned WITH the tidy.