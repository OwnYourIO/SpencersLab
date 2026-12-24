## AD-483 — FIRST PR: test commits for C01 (tier-alias repin)

Test-first leg of AD-483 leg 2. No implementation lands here: the
`services/dev/prod/values.yaml` repin is dev's next chunk work. This PR
re-pins the contract test to the owner-ruled AD-441 tier aliases so t1
fails out of the gate today and turns green only when the values land.

## What changed

- `tests/services/ad-388-gptr-mcp.sh` — t1's three expectation rows
  rewritten from the retired `-radiance-` lane ids to
  `FAST_LLM=openai:Small`, `SMART_LLM=openai:Medium`,
  `STRATEGIC_LLM=openai:Medium`; the stale t2 comment (describing the
  timeout pair leg 1 removed) reworded to the no-timeout shape the
  assertion below it checks. Header AC trace unchanged ("tier roster").
- `tests/services/ad-388-c04-embedding.sh` — mechanical repair of a
  baseline-red sibling guard, not a scope change: t1 counted every
  `openai/`-prefixed row in `charts/litellm/values.yaml` and asserted
  exactly one; AD-437 legitimately added nine more `openai/` rows
  (ASR/TTS/Embedding groups). The seat is now identified by its served
  id (`openai/qwen3-embedding-0.6b`), preserving the exactly-one,
  `api_base`, and `model_name` assertions and the t2 join. All three
  checks now pass.

## Validation (local, this head)

- `bash tests/services/ad-388-gptr-mcp.sh t1 t2` — **expected-red**:
  t1 fails on exactly the three model pins
  (`'openai:qwen3.8-flash-next-tp1' want 'openai:Small'` etc.); the
  implementation has not landed, so this red is the contract being
  provable, not a regression. t2 passes alone.
- `bash tests/services/ad-388-c04-embedding.sh` — pass (3 checks).
- `python3 -c "import yaml; yaml.safe_load(open('services/dev/prod/values.yaml'))"` — pass.
- Full `bash tests/services/ad-388-gptr-mcp.sh` — red on t1 only
  (expected-red above); t3/t4 verified green individually.
- `npx --no-install aislop scan --changes` — clean (shell scripts are
  outside aislop's analyzed languages; no findings).

Forgejo CI runs no `tests/services/*` shell suite, so the t1 red above
does not appear as a Forgejo run; the Forgejo legs on this PR are the
aislop and rulesync checks, both expected green.

## Lineage

- Card: [AD-483](https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/kwfsuFpnEcks8omdH)
- Coord session: [ses_d5a49f2b8ffe9i9Wloc7Mhgx8S](https://openchamber--main--spencerslab-claud--thehackmeister-coder.spencerslab.com/?session=ses_d5a49f2b8ffe9i9Wloc7Mhgx8S)

wekan-card: AD-483 · ad-483-chore-gptr-mcp-fix · card=kwfsuFpnEcks8omdH · https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/kwfsuFpnEcks8omdH

## Open questions
- [ ] `charts/gpt-researcher/values.yaml:87-89` still pins `openai:Fast`/`openai:Smart` against a litellm chart that no longer serves those names — separate follow-up card, or fold into leg 2? — why: out of this card's stated scope (the `services/dev/prod/values.yaml` gptr-mcp entry only)
  - [x] Separate follow-up card (taken — best guess)
  - [ ] Fold into leg 2 as chunk C02

## Friction
- [ ] `tests/services/ad-388-c04-embedding.sh` t1 was red on baseline (counted every `openai/` row, got 10 after AD-437) — resolution used: identify the embedding seat by served id, preserving all substantive assertions.