# PLAN: AD-503 — gptr-mcp / dev-research hardening (10 consolidated items)
feature: 2026/2026-12-ad-503-feat-gptr-research-hardening
card: `CARD.yaml` — board run. The card this run holds; request text, checklists (all UNCHECKED → blank defaults: standard 9-stage default loop, HITL `Deployment` always), labels (none), custom fields (all unset; `Sessions`/`PRs` empty). Grounding: `EXPLORE.md` (3 sections) and `RESEARCH.md` (4 sections) — read before planning, not redone. Owner routing 2026-12-25: `gpu-ai/Medium` for every role.

**Approved** — batched round, owner, 2026-12-25. All draft guesses confirmed except the SearXNG dictionary-engine call (owner: disable `wordnik`/`etymonline`/`wiktionary` as well — see Q7/Q8 below and C02). `STATE.json` `plan_status: "approved"`. Planning-stop basis: LARGE (4+ containers/charts/services — 2 containers, 2 charts, 3 hivetools services), recorded in `DECISIONS.md`.

## Goal
Harden the dev research stack end to end: move `gpt-researcher` off the stalled 0.17.0 PyPI pin to the current upstream release, make the gptr-mcp server actually scrape and report failures, tune its retrieval env against the deployed library, prune SearXNG junk engines with measured before/after evidence, add a thinking-off `Quick` LiteLLM group, rename `dev-gptr-mcp` → `dev-research`, add a DuckDuckGo second instance, and ship LearningCircuit/local-deep-research as a new MCP tool on dev.

## Out of scope
- SearXNG `keep_only` / `remove` conversion, `braveapi` (needs an owner-minted Brave key), `github code` (`ghc_auth` decision), gptr category selection — research says no measured benefit or a separate owner leg. (Dictionary-utility pruning is IN scope: owner answer 2026-12-25 — disable `wordnik`/`etymonline`/`wiktionary` in C02.)
- LDR web-UI chart, document collections / `analyze_documents` corpus work, premium search keys, OIDC, per-caller virtual-key minting — follow-ups; LDR MCP only in this run.
- `charts/gpt-researcher` backend chart (its env stays as-is; gptr-mcp is the MCP path), `containers/gptr-mcp` image/container rename (upstream repo and image name stay), LiteLLM `route:*` surface, `services/gpu-ai` (no litellm entry exists there — the group lands in `charts/litellm`).
- Any `admin-*` cluster mutation from agent sessions; live verification runs read-only (`readonly-*`, `dev-*`) plus the deploy watcher's read-back.

## Commands
Every chunk names its own commands; the plan-wide gates are:

- test (shell, per suite): `bash tests/services/ad-484-searxng-engines.sh` · `bash tests/services/ad-388-gptr-mcp.sh` · `bash tests/services/ad-484-gptr-retrieval.sh` · `bash tests/services/ad-484-embeddings-audit.sh` · `bash tests/services/ad-388-c04-embedding.sh` · `bash tests/containers/gptr-mcp.sh` · `bash tests/renovate/dockerfile-pins.sh` · `bash tests/services/dev-mcp-fleet.sh` · `bash tests/agent-perms/surface.sh` (A27) · `bash tests/litellm-catalog/surface.sh` — run per-directory, never a repo-wide glob.
- test (pytest): `python3 -m pytest charts/litellm/tests -v` (per-directory only; `python3`, never bare `python`); golden re-capture only via the test session's `CAPTURE` recipe (`charts/litellm/tests/test_config_golden.py:29-43`) — never hand-edited.
- lint/render: `export PATH=$HOME/.local/bin:$PATH; helm lint charts/searxng && helm template charts/searxng --set bitwardenIds.searxng=test-uuid` · `helm lint charts/litellm && helm template charts/litellm` · `helm lint charts/hivetools && helm template charts/hivetools -f <extracted dev hivetools slice>` (extract the `hivetools:` map to a temp file first; hivetools renders only `.Values.mcp`). Rendered output must contain no `OVERRIDE_*` sentinel.
- trio grep: `grep -n 'gptr-mcp\|research' services/dev/prod/values.yaml .opencode/opencode.jsonc` (after C06/C07: exactly the renamed keys, no stale `gptr-mcp` server/client references outside `containers/`/`renovate.json`); `grep -rn 'Quick' charts/litellm/values.yaml charts/litellm/tests/` for C03 census; `grep -n 'keep_only' charts/searxng/templates/secret-searxng.yaml` must stay zero (C02 decision).
- rulesync: `rulesync generate --check` (C06 permission/prose moves; C10 only if a grant row is added).
- container build: `docker build => no-daemon, CI-deferred` — the Forgejo `build-containers.yaml` run on the pushed branch is the build gate for C01/C04/C09; locally capture build-critical facts from pinned base-image layer listings / `python -c "import ddgs"` evidence via the CI log or registry read, reported honestly in `commands_run`.
- live (deploy/read-only legs, C08/C11): `dev-searxng` `searxng_instance_info(includeEngines, includeDisabled, refresh: true)` + per-engine `/search?q=<q>&engines=<name>&format=json` probes recording `unresponsive_engines`; `deep_research` / `quick_research` calls via `dev-research*` clients; pod-log grep for `fetch_failed` / scrape-error lines (no `admin-*`, no pod exec). Live legs run after ArgoCD resync + pod restart — render-green is not live-green.

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | gpt-researcher pin: PyPI 0.17.0 → git v3.8.1 (+ `ddgs` check) | M | 1 | [] | Foundation: every later gptr chunk (env, wrapper, DDG) builds on the new pin's behaviour |
| C02 | SearXNG junk-engine pruning (4 piracy + 3 dictionary disables + hackernews enable) | M | 1 | [] | Independent chart template; only the shared template couples it to C05/C08 measurement |
| C03 | LiteLLM `Quick` group (single swift row, thinking-off default) | M | 1 | [] | Independent chart; no gptr surface |
| C09 | LDR custom MCP image `containers/local-deep-research-mcp` (2.1.1 + `[mcp]`) | L | 1 | [] | Independent new container; C10 consumes its image |
| C04 | gptr-mcp wrapper patch: `research_observer` scrape counts + `report_type="deep"` | L | 2 | [C01] | Patch targets the C01 pin's `GPTResearcher` surface; DEEP_* env only matters once the wrapper passes `report_type="deep"` |
| C05 | gptr env tuning: `CONTEXT_FILTER=embeddings`, search/depth vars (corrected spellings) | M | 2 | [C01, C04] | Var names/values verified against the C01 library; DEEP_* are inert until C04 lands |
| C10 | LDR hivetools stdio entry + client config | M | 2 | [C09] | Needs the C09 image to exist; owner virtual-key leg blocks only its `secrets:` block |
| C06 | Rename `dev-gptr-mcp` → `dev-research` (server key + client key) | M | 3 | [C05] | Renames the settled env block once, so C05's pins move exactly once; before C07 so DDG lands as `research-ddg` |
| C07 | Second instance `dev-research-ddg` (`RETRIEVER=duckduckgo`) | M | 3 | [C01, C05, C06] | Copies the C05 env shape and C06 naming; needs the C01 `ddgs` proof |
| C08 | Verification: full-page scraping, scrape counts, SearXNG before/after | M | 4 | [C02, C04, C05, C07] | Live evidence requires the deployed pin, wrapper, env, pruned SearXNG and both instances |
| C11 | LDR live verification (`detailed_research` through the proxy) | S | 4 | [C10] | Needs the deployed C10 entry; records strategy/tier actually used |
| C13 | gptr `/tmp` fix (`research` + `research-ddg`: tmp emptyDir + `TMPDIR`) | S | 5 | [] | Post-merge follow-up: same read-only-rootfs `/tmp` problem C10 fixed for LDR; entry-only, image needs nothing |
| C14 | Stale `dev-gptr-mcp` reference + `GET /` 404 probe | S | 5 | [] | Post-merge follow-up: grep-proof that no live stale ref remains; ground the probe owner from the live pod spec before fixing |
| C15 | LDR client timeout removal (60.009 s cap) | S | 5 | [] | Post-merge follow-up: omission is proven insufficient (C11); raise `execution` on the three research clients in `.opencode/opencode.jsonc` |
| C12 | New instance `dev-research-swift` (`SMART_LLM` = Small) | S | 6 | [C13, C14] | Post-merge follow-up: copies the post-C13/C14 `research` entry, so it inherits the fixed tmp/probe shape; only `SMART_LLM` differs |

## Wave order
1. C01, C02, C03, C09 (independent; run in id order)
2. C04, C05, C10
3. C06, C07
4. C08, C11
5. C13, C14, C15 (post-merge follow-ups, owner direction 2026-12-26; independent of each other)
6. C12 (depends on C13/C14 — copies the fixed `research` entry)

## Risks / assumptions
- `v3.8.1` is not on PyPI (its `pyproject.toml` still says 0.17.0): C01 must use a git install with an ARG pin, restructuring the Dockerfile's pip layer — if the git install fails smoke, fall back to proven `==0.17.0` (it already carries #1877/#1952/#2079).
- The card's `DEEPRESEARCH_CONCURENCY` is a misspelling that is silently ignored upstream; the only correct spelling is `DEEP_RESEARCH_CONCURRENCY`, and all three `DEEP_RESEARCH_*` vars are inert through the dormant `gptr-mcp` wrapper unless C04 patches it.
- `CONTEXT_FILTER=embeddings` overturns the AD-401 ruling and breaks negative pins in `ad-484-gptr-retrieval.sh` / `ad-484-embeddings-audit.sh`; C05 re-pins them deliberately, with the embedding-fallback-to-keyword warning recorded.
- SearXNG template edits affect both dev and gpu from one shared template; dev's live roster lags the repo (pod predates AD-484) — C02's live readback and C08's measurement must wait for ArgoCD resync + pod restart.
- `Quick` is default-off, not hard-off: LiteLLM 1.115.1 has no force mechanism; an explicit client `reasoning_effort` overrides the row default. C03's receipt proves this rather than hiding it.
- LDR stdio is single-connection through the ToolHive proxy and research calls take 1–30 min; C11 records concurrency behaviour instead of assuming it. LDR's `secrets:` key may need an owner-minted virtual key — that blocks only C10's secret block, never C09/C11's shape.

## Open questions — resolved (batched round, owner, 2026-12-25)

All 16 draft entries were answered in one batched round (owner, 2026-12-25; recorded in `QUESTIONS.md`, all `resolved`). Every answer confirmed the draft guess except the SearXNG dictionary-utility call (Q7/Q8 below, folded into the owner's Q5). The plan is approved on these answers; no question remains open.

- **Q1 (pin lane) — owner: git `v3.8.1`, fallback PyPI `==0.17.0` on smoke failure.** C01 Dockerfile shape; `==0.17.1` does not exist.
- **Q2 (CONTEXT_FILTER) — owner: set `embeddings`, overturning AD-401.** C05 re-pins the forbidding tests; `embeddings` falls back to keyword with a warning if the provider fails.
- **Q3 (wrapper patch) — owner: patch via build-time overlay** (`research_observer` + `report_type="deep"`, no upstream fork hosting). Enables C04/C05 DEEP_* and scrape counts.
- **Q4 (Quick backends) — owner: single row on the `Small` backend** (`hosted_vllm/swift-qwen4-35b-tp1`, full `["none","low","high","xhigh"]` levels).
- **Q5 (Quick hard-off?) — owner: default-off** via `litellm_params.reasoning_effort: "none"`, receipt recorded. Hard-off has no mechanism in LiteLLM 1.115.1.
- **Q6 (Quick client pick?) — owner: internal-only** (no catalog row, no `TIER_MODEL_NAMES` move; census 26→27 rows / 22→23 names).
- **Q7/Q8 (SearXNG) — owner: enable `hackernews` AND disable the dictionary-utility engines `wordnik`/`etymonline`/`wiktionary`; no `keep_only` allowlist; no `braveapi` key.** This DEVIATES from the draft guess (which left the dictionary engines enabled — research: category-gated, cannot affect default search). The owner takes the hard general-only surface anyway. C02 flips only; `brave`/`braveapi` stay disabled, general core stays bing + yandex (+ DDG when unblocked).
- **Q9 (rename scope) — owner: server + client**, after C05, before C07 (`research` / `dev-research`, URL `…/research/mcp`); image/container/renovate pins unchanged.
- **Q10 (DDG env) — owner: copy the searx env verbatim except the retriever** (`RETRIEVER=duckduckgo`, no `SEARX_URL`); `ddgs` presence proven in C01 first.
- **Q11–Q15 (LDR) — owner: MCP-only, reuse the `gpt-researcher-llm-key` seat** (with a `<PLACEHOLDER: owner-minted LDR virtual key>` marker if the owner mints one — blocks only C10's `secrets:` block), **`Medium` tier with `source-based` fallback**, **prove UID 65532** (fall back to `ldruser` 1000), **bundled `sentence_transformers`** (ai-router `/v1/embeddings` is a C11 probe), **no web-UI chart**.
- **Q16 (SearXNG baseline) — owner: C02 records the pre-flip live roster, C08 re-probes after deploy** (ArgoCD resync + pod restart required; render tests never prove live state).
