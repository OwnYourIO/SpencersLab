# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|cord|human), decision, alternatives rejected, why.

## Conventions
- Board run AD-483: every commit carries the trailer `Card: AD-483 ad-483-chore-gptr-mcp-fix` (Trailer law, pipeline-conventions); branch already names the card (`ad-483-chore-gptr-mcp-fix`), base `5e3bba7e9`.

## Decisions
- 2026-12-23 cord (kickoff): NO research round — leg 1 was researched and live-verified (deep_research ran 223 s post-leg-1), leg 2 is grounded by EXPLORE.md. Alternatives rejected: commissioning an `agent-research` round (nothing left to research — the owner ruling names the exact pin values).
- 2026-12-23 plan: leg 1 (`.opencode/opencode.jsonc` timeout removal, t2 flip) is reconciled as the branch base `5e3bba7e9`, NOT re-planned. Alternative rejected: re-planning leg 1 — already committed and live-verified.
- 2026-12-23 plan: models INHERITED — routing dropdowns all unset and Model(s) checklist blank; no model passed to any role. Alternatives rejected: explicit tier picks — the card carries none.
- 2026-12-23 plan: the three gptr-mcp pins land as `openai:Small` / `openai:Medium` / `openai:Medium` (owner ruling: FAST=Small, SMART=Medium, STRATEGIC=Medium). Grounded in EXPLORE.md §4 and verified against `charts/litellm/values.yaml:388/405/418/431` (Small = one row; Medium = three-row failover group; no Fast/Smart rows since AD-441). House spelling `openai:<model_name>` proven by the landed EMBEDDING repin.
- 2026-12-23 plan: fold the stale t2 comment (`tests/services/ad-388-gptr-mcp.sh:177-178`, still describing the old timeout-pair shape) into C01 — same file as the test rewrite, two lines, currently contradicts the assertion directly below it. Alternative rejected: leave it — leaving a comment that asserts the opposite of the code below it is comment-slop CI bait for zero benefit.
- 2026-12-23 plan: `charts/gpt-researcher/values.yaml:87-89` (`openai:Fast`/`Smart` pins + its `tests/test_render.py` expectations) is OUT of leg-2 scope as handed; recorded as Open question Q1, best guess = separate follow-up card. Alternative rejected (silently): expanding the card — the card title and description scope to the `services/dev/prod/values.yaml` gptr-mcp entry only.

- 2026-12-23 cord: accepted the test session's c04-embedding.sh repair (deviation) — baseline-red sibling guard, mechanical test fault (AD-437 drift), assertions preserved, isolated in its own commit f86b41757 so it can be reverted if the owner rules it out of scope. Not a plan change; plan_status stays approved.

## Deferred
- `charts/gpt-researcher/values.yaml` Fast/Smart repin — pending owner answer on Q1 (separate card vs fold-in).