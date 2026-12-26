# RESEARCH.md — AD-503 gptr research hardening

## gpt-researcher upstream — env vars, retrievers, pin, scraping

Research round: `agent-research`, 2026-12-25, branch
`ad-503-feat-gptr-research-hardening` (worktree, not `main`). Sources were
read live from GitHub API / raw files at the named tags, PyPI JSON, and
upstream PR/issue bodies — not from memory. Code facts below are stated
for the deployed pin `gpt-researcher==0.17.0` (= GitHub `v3.8.0`) unless
a `v3.8.1` difference is called out.

### TL;DR

- Latest GitHub release is **v3.8.1 (2026-12-16)**, but PyPI's latest is
  still **0.17.0** — v3.8.1's `pyproject.toml` still says `0.17.0`, so a
  PyPI `==` pin cannot express v3.8.1. 0.17.0 already contains every
  scraping fix in §4.
- `DEEP_RESEARCH_CONCURRENCY` (default 4) is the only correct spelling;
  the card's `DEEPRESEARCH_CONCURENCY` exists nowhere and is silently
  ignored. All six env vars in §2 are real `Config` keys, read from env
  over a JSON config file; none is a `gptr-mcp` tool parameter.
- `RETRIEVER=duckduckgo` is valid, keyless, and needs only the `ddgs`
  Python package. `RETRIEVER=searx` needs only `SEARX_URL`.
- 0.16.0 was unimportable on Python ≤3.13 (`query_processing.py`
  `Any`/`List` used before the `typing` import); first fixed GitHub
  release was v3.6.1, next PyPI upload was 0.16.1.

### 1. Releases, dual numbering, and the 0.16.0 break

GitHub tags (`v3.x`) and PyPI versions (`0.x`) are two numbering
schemes for the same tree, and they drift: a tag's `pyproject.toml`
version is not reliably the PyPI version uploaded that day
(e.g. the `v3.7.0` tag file still says `0.16.0`, while PyPI uploaded
`0.16.1` on the same day, 2026-09-26; the `v3.8.1` tag file still says
`0.17.0`).

| GitHub tag | Date | PyPI | Notes |
|---|---|---|---|
| v3.6.0 | 2026-07-18 | 0.16.0 | **Broken** — see below. Searx malformed-result guards present (#1907), but no 100-char cap, no `requires_scraping`. |
| v3.6.1 | 2026-08-24 | — (no distinct PyPI upload; tag file says 0.14.7) | First fixed GitHub release: `query_processing.py` import order, snippet cap, `requires_scraping=True`, via triage #2074 + #2079. |
| v3.7.0 | 2026-09-26 | 0.16.1 (same day) | Jev context filter; `CONTEXT_FILTER=embeddings` becomes the opt-in old path. |
| v3.8.0 | 2026-11-09 | **0.17.0** | Deployed pin. Release body: "Install: `pip install -U gpt-researcher` (0.17.0)", 53 community fixes, `SMART_LLM` default moved to `openai:gpt-6-sol`, `LLM_TIMEOUT` idle timeout, `generate_report` now raises when every LLM attempt fails. |
| v3.8.1 | 2026-12-16 | **none — PyPI latest is still 0.17.0** | "Performance and bug fixes": 177 commits ahead of v3.8.0. Only obtainable by git install at the tag. |

**Why 0.16.0 was broken.** `gpt_researcher/actions/query_processing.py`
defined `_normalize_sub_queries(parsed: Any, ...) -> List[str]` at
line 6, but `from typing import Any, List, Dict` sat at line 37, with
no `from __future__ import annotations`. Annotations are evaluated
eagerly on Python ≤3.13, so every `import gpt_researcher` raised
`NameError: name 'Any' is not defined` (issue #1981, PRs #1919/#1943;
introduced by commit `bcc1eac0`, 2026-06-27; invisible on Python 3.14,
where PEP 649 defers annotation evaluation). The fix is import
reordering (plus `from __future__ import annotations` in commit
`b6cf553`). Neither #1919 nor #1943 merged individually; both were
closed unmerged on 2026-08-23 when triage PR #2074 ("restore main,
add CI, and land 97 queued PRs") landed them — first shipped in
**v3.6.1**. The first PyPI release after the broken 0.16.0 was
**0.16.1** (2026-09-26). The deployed 0.17.0 is past all of this.

Sources: GitHub releases API (`releases/latest`, `releases?per_page=20`);
`raw.githubusercontent.com/.../v3.6.0|v3.6.1|v3.7.0|v3.8.0|v3.8.1/pyproject.toml`;
`issues/1981`, `pulls/1919`, `pulls/1943`, `pulls/2074`,
`commits/b6cf553`; `pypi.org/pypi/gpt-researcher/json` (latest
`0.17.0`, upload dates for 0.16.0/0.16.1/0.17.0).

### 2. Env vars actually supported by the deployed library (0.17.0)

All of these are keys in `gpt_researcher/config/variables/base.py`
(`BaseConfig`) with defaults in `variables/default.py`, read by
`Config._set_attributes()`: for each key, `os.getenv(key)` (converted
by type — `int`/`bool`/`str`) wins over a JSON config file
(`config_path` / `CONFIG_PATH`, merged over `DEFAULT_CONFIG`), which
wins over the default. An env name that is **not** a `BaseConfig` key
is silently ignored by this loop (except special-cased reads such as
`RETRIEVER`, `REPORT_SOURCE`, and direct `os.environ` reads noted
below) — there is no warning for a typo.

| Env var | Type / default (0.17.0) | Values / effect | Where consumed |
|---|---|---|---|
| `CONTEXT_FILTER` | str, `auto` | `auto` \| `jev` \| `keyword` \| `embeddings` \| `none` (case-insensitive in `context/select.py:resolve_context_filter`). `auto` = Jev if `TYPESAFE_API_KEY` is set, else keyword (BM25). `embeddings` needs a working `EMBEDDING` provider and **falls back to keyword with a warning** on failure; `none` passes every page unfiltered. | `cfg.context_filter` → `select_context()`. Env only in the current wrapper (no tool param). |
| `MAX_SEARCH_RESULTS_PER_QUERY` | int, 5 | Per-query search-result cap, passed as `max_results=` to every retriever's `search()`. Deployed value is 15 (EXPLORE § gptr-mcp). | `cfg.max_search_results_per_query` in `ResearchConductor`. |
| `MAX_ITERATIONS` | int, 3 | Number of sub-queries the planner is asked for (`generate_sub_queries`, `cfg.max_iterations or 3`). In 0.17.0 it is only a prompt instruction; **v3.8.1 (#2391) also hard-caps** the returned list to it and drops duplicates. | `cfg.max_iterations`. |
| `MAX_SUBTOPICS` | int, 3 (config default) | Subtopics for detailed reports via `construct_subtopics(config=cfg)`. Note the constructor quirk in 0.17.0: `GPTResearcher(..., max_subtopics=5)` stored but **nothing read it** — the prompt read `cfg.max_subtopics`, so the env/config value won. v3.8.1 (#2307) changed the constructor default to `None` and actually applies it to the instance config. | `cfg.max_subtopics` (env works in both); constructor param only fixed in v3.8.1. |
| `DEEP_RESEARCH_BREADTH` | int, 3 | Parallel paths per deep-research level. | `DeepResearchSkill` only. |
| `DEEP_RESEARCH_DEPTH` | int, 2 | Sequential deep-research levels. | `DeepResearchSkill` only. |
| `DEEP_RESEARCH_CONCURRENCY` | int, 4 | Semaphore limit for concurrent deep-research branches. **This is the exact spelling** — `DEEP_RESEARCH_CONCURRENCY` in `base.py`, `default.py`, docs, and `DeepResearchSkill`. The card's `DEEPRESEARCH_CONCURENCY` (no underscores, misspelled) appears in no upstream source and, per the silent-ignore behaviour above, would do nothing. | `DeepResearchSkill` only. |

**Critical wrapper fact:** the three `DEEP_RESEARCH_*` vars are only
read when `GPTResearcher(report_type="deep")` is constructed.
`assafelovic/gptr-mcp` (pinned commit `63884773…`, dormant since
2025-11-07) calls `GPTResearcher(query)` — positional only — from
`deep_research()`, `quick_search()`, and the resource handler, so
`report_type` defaults to `research_report` and **the `DEEP_*` env
vars are inert through the deployed MCP server**. Setting them is
harmless but does nothing until the wrapper passes
`report_type="deep"`. Likewise there are **no** tool parameters for
depth, breadth, concurrency, iterations, subtopics, retriever, or
context filter: the only MCP tool parameters are
`deep_research(query)`, `quick_search(query)`,
`write_report(research_id, custom_prompt=None)`,
`get_research_sources/context(research_id)`.

Sources: `raw/.../v3.8.0/gpt_researcher/config/{config.py,variables/base.py,variables/default.py}`;
`skills/deep_research.py` (`DeepResearchSkill.__init__`);
`context/select.py`; `gpt_researcher/agent.py` (`__init__` signature);
`raw.githubusercontent.com/assafelovic/gptr-mcp/master/server.py`;
docs `gptr/config.md` and `gptr/deep_research.md` at v3.8.0.

### 3. `RETRIEVER` values: `duckduckgo` and `searx`

Valid values are the directory names under `gpt_researcher/retrievers/`
(`get_all_retriever_names()`), validated by `Config.parse_retrievers()`;
an invalid value falls back to `tavily` with a printed warning.
Comma-separated combinations are allowed (e.g. `tavily,openalex`).
Both spellings are exactly lowercase: **`duckduckgo`** and **`searx`**
— both in `VALID_RETRIEVERS` and in the config docs.

- **DuckDuckGo**: keyless, no DDG-specific env var. The retriever does
  `check_pkg('ddgs')` then `from ddgs import DDGS` and calls
  `DDGS().text(query, region='wt-wt', max_results=…)`. The Python
  package is the renamed **`ddgs`** (the old `duckduckgo-search` /
  `duckduckgo_search` package is now a renamed stub; `gpt-researcher`
  0.17.0's `pyproject.toml` still declares
  `duckduckgo-search>=4.1.1`). Smoke-check `import ddgs` in the built
  image; if the transitive dep does not provide the `ddgs` module, add
  `ddgs` explicitly to the Dockerfile pip line. On any search error the
  retriever prints and returns `[]` (silent empty, no exception).
  `query_domains` is ignored in 0.17.0 (`# TODO`); v3.8.1 (#2315)
  applies it as `(site:a OR site:b) query`.
- **Searx**: needs exactly one env var, **`SEARX_URL`** (read directly
  via `os.environ["SEARX_URL"]`; missing → exception). It `requests.get`s
  `{SEARX_URL}/search?q=…&format=json` (timeout 20 s in v3.6.1+;
  none in v3.6.0) and needs `format: json` enabled on the SearXNG
  instance. No API key. `query_domains` likewise ignored in 0.17.0,
  applied as `site:` OR in v3.8.1 (#2316).
- **Difference**: Searx is a self-hosted HTTP JSON API aggregating
  several upstream engines (the lab's own `dev-searxng`); DuckDuckGo
  is a client-side HTML-scraping metasearch client that queries
  DuckDuckGo directly from the pod, region `wt-wt`, no server to run.
  Both return the same `{href, body, title?}` shape and both declare
  `requires_scraping = True` (see §4), so downstream scraping behaves
  identically; only the search backend and failure mode differ
  (Searx raises on HTTP/parse errors; DDG swallows and returns `[]`).

Sources: `retrievers/utils.py` (`VALID_RETRIEVERS`,
`get_all_retriever_names`), `retrievers/duckduckgo/duckduckgo.py`,
`retrievers/searx/searx.py` at v3.8.0 and v3.8.1; `config/config.py`
(`parse_retrievers`); `pypi.org/pypi/{ddgs,duckduckgo-search}/json`.

### 4. Scraping: snippet-as-content, caps, declarations, hardening

The defect (issue **#1846**, present in 0.15.1): 
`ResearchConductor._search_relevant_source_urls()` treated any result
with `raw_content or body` longer than 100 chars as already-fetched
full text, so Searx/DDG snippets (150–400 chars) were never scraped —
context ≈290 words for 40 "sources". The issue proposed keying only on
`raw_content`. Upstream did **not** take that one-liner; it fixed it
in two layers, and both are in 0.17.0:

| Change | First shipped | In 0.17.0? | Mechanism |
|---|---|---|---|
| **#1877** Searx parsing hardening (non-dict envelope → `[]`, non-list `results` → `[]`, skip non-dicts / URL-less rows, `snippet` alias) | **v3.6.0 / 0.16.0**, via consolidated PR **#1907** (20 guard fixes, merged 2026-07-14; #1877 itself was closed unmerged) | Yes | Guards in `SearxSearch.search()`. |
| **#1952** 100-char snippet cap for Searx + DuckDuckGo (`_MAX_PREFETCHED_LEN = 100`) | **v3.6.1** (2026-08-24), via triage **#2074** (#1952 closed unmerged 2026-08-23) | Yes | Cap `body` at the retriever source; the truncated snippet is only used for classification / early sub-query planning, never as page content. Absent in 0.16.0. |
| **#2079** `requires_scraping` declaration (`True` for SearxSearch, Duckduckgo, TavilySearch; `False` for PubMedCentral, CustomRetriever) | **v3.6.1** (merged 2026-08-23) | Yes | `_search_relevant_source_urls()` now: declared `True` → always scrape, however long the snippet; declared `False` → prefetched only if `raw_content` present; **undeclared → legacy `raw_content` > 100 only** (the `body` fallback from #1846 is gone). The 100-char caps stay as belt-and-braces. |

So the answer to "does 0.17.0 include them?" is **yes, all of them** —
it is two releases past the v3.6.1 fixes. 0.16.0 had only the #1877
guards and still shipped the snippet-as-content defect.

**How scrape failures surface (0.17.0):** `Scraper.extract_data_from_url()`
returns `{raw_content: None, failure_reason: …}` (plus `logger.error/warning`)
on exception, content <100 chars, block/challenge page, word-list,
unextracted PDF, or unsafe URL. `Scraper.run()` drops every
`raw_content: None` row and emits `fetch_succeeded` / `fetch_failed`
(url, scraper, content_length, reason_code) **only through the
optional `research_observer`** — `BrowserManager.browse_urls()` passes
`event_handler=getattr(researcher, "research_observer", None)`, and
`observability.emit_research_event()` is a no-op when the observer is
`None`. `gptr-mcp` never passes a `research_observer`, so fetch
failures reach **only the pod's stdout logs** (`logging.basicConfig`
INFO in `server.py`; per-URL log lines, plus `Scraped data size: N`
in `ResearchConductor`) — there is **no aggregate failure count** in
any MCP response (`deep_research` returns only `source_count`,
`context`, `sources`). A run can therefore look healthy while most
scrapes failed.

Sources: `issues/1846`, `pulls/1877`, `pulls/1907`, `pulls/1952`,
`pulls/2074`, `pulls/2079`; `retrievers/{searx,duckduckgo}` at
v3.6.0/v3.6.1/v3.8.0; `skills/researcher.py`
(`_search_relevant_source_urls`, `_scrape_data_by_urls`);
`scraper/scraper.py` (`run`, `extract_data_from_url`, `_reject`);
`skills/browser.py`; `observability.py`.

### 5. Breaking changes 0.17.0 → v3.8.1 relevant to a FastMCP wrapper

The wrapper's used surface is unchanged: `GPTResearcher(query)`,
`conduct_research()`, `quick_search()`, `write_report()`,
`get_research_sources/context()`, `get_source_urls()`, `get_costs()`
— no signature breaks, and the `DEFAULT_CONFIG` values checked here
are identical between v3.8.0 and v3.8.1. Real deltas:

- **PyMuPDF (AGPL) replaced by `pypdfium2`, falling back to `pypdf`**
  (#2353): `PyMuPDFScraper` → `PDFScraper`, `pymupdf` removed from
  `pyproject.toml`, `pypdfium2>=4.30.0` added. Anything importing
  `PyMuPDFScraper` directly breaks; the default `bs` scraper path is
  unaffected.
- **`max_subtopics` constructor param now works** (#2307): default
  `5` → `None`, applied to instance config instead of being ignored.
  Only matters if the wrapper starts passing it.
- **`MAX_ITERATIONS` now hard-enforced** (#2391) in
  `generate_sub_queries` (cap + dedupe of generated sub-queries) —
  behaviour change, no API change.
- **Searx/DuckDuckGo `query_domains` applied** (#2315/#2316) as
  `(site:a OR site:b) query`, and `max_results <= 0` returns `[]`
  without a request — both were ignored in 0.17.0.
- **Security/hardening**: `100.64.0.0/10` blocked in the URL guard
  (#2349), redirect-target validation (#2298), BeautifulSoup response
  size cap (#2376), `EMBEDDING_TIMEOUT` bounds embedding compression
  (#2388) — new env, not present in 0.17.0.
- **The distribution break is the big one**: v3.8.1 is not on PyPI.
  `pip install "gpt-researcher==0.17.0"` installs v3.8.0 code, never
  v3.8.1; `==0.17.1` does not exist. Getting v3.8.1 requires a git
  install (`pip install "gpt-researcher @ git+https://github.com/assafelovic/gpt-researcher.git@v3.8.1"`)
  or a clone-and-checkout like the existing `gptr-mcp` pin.

Sources: GitHub release v3.8.1 body (full PR list); `pyproject.toml`
at v3.8.0 vs v3.8.1; `agent.py` at v3.8.0 vs v3.8.1;
`retrievers/{searx,duckduckgo}` at v3.8.1; `compare/v3.8.0...v3.8.1`
(ahead_by 177).

### Contradictions and how to weigh them

- **Docs vs code defaults**: the `deep_research.md` doc example says
  breadth default 4; code default is 3. `config.md` lists token
  limits 3000/6000/4000; code defaults are 6000/12000/8000. Code
  (`default.py`) wins; docs are stale.
- **Release-note install lines vs PyPI**: v3.7.0's release body says
  "Install (0.16.0)" but PyPI uploaded 0.16.1 the same day. Do not
  map GitHub tags to PyPI versions from release prose — verify with
  PyPI upload dates / `pyproject.toml` at the tag.
- **"0.17.0 is the newest working release"** (Dockerfile header) vs
  "latest is v3.8.1": both true in their own numbering — 0.17.0 is
  the newest *PyPI* release; v3.8.1 is the newest *GitHub* release.
  The plan must pick a lane, not a version number alone.
- **`CONTEXT_FILTER=embeddings` vs current ruling**: EXPLORE records
  an AD-401 ruling keeping `CONTEXT_FILTER` unset (AUTO, i.e.
  keyword without a TypeSafe key) and tests forbidding the env on
  the rendered server. `embeddings` is supported upstream, but
  choosing it overturns that ruling and needs a working `EMBEDDING`
  provider; it is not the default.

### Implications for the plan

- **Recommended pin**: primary recommendation is a **git pin at
  `v3.8.1`** (tag, then resolve/record its commit SHA — the same
  pattern as the existing `GPTR_MCP_VERSION` ARG), because it is the
  current release and carries the `query_domains`/`MAX_ITERATIONS`
  behaviour the hardening wants. Fallback, if the git install fails
  smoke: keep the proven PyPI **`gpt-researcher==0.17.0`** — it
  already contains every scraping fix in §4, so a pin bump is not
  needed for correctness of the scrape path. Never write
  `==0.17.1` (does not exist) or `==0.16.0` (unimportable).
- **Env block** (searx instance; DDG instance differs only in the
  retriever row): `RETRIEVER=searx` + `SEARX_URL` (existing),
  `MAX_SEARCH_RESULTS_PER_QUERY=15` (existing), plus, if the plan
  overturns AD-401, `CONTEXT_FILTER=embeddings` explicitly (valid
  value; falls back to keyword with a warning if the embedding
  provider fails). For a DDG instance: `RETRIEVER=duckduckgo`, no
  `SEARX_URL`, no key; verify `import ddgs` in the image and add
  `ddgs` to the pip line if missing. Do **not** add
  `DEEP_RESEARCH_*` unless the wrapper is changed to pass
  `report_type="deep"` — and if added, use the exact spelling
  `DEEP_RESEARCH_CONCURRENCY` (default 4); the card's
  `DEEPRESEARCH_CONCURENCY` is a no-op.
- **Scrape-visibility mechanism**: the library already emits
  `fetch_succeeded`/`fetch_failed` (+ `search_failed`,
  `candidate_discovered`) via `research_observer`, but `gptr-mcp`
  never supplies one, so failures are pod-log-only with no counts.
  The plan should patch/fork `gptr-mcp` to pass a
  `research_observer` that (a) logs per-URL failures and (b) aggregates
  scraped/failed counts into the `deep_research` response (alongside
  the existing `source_count`). Until that lands, acceptance checks
  must grep pod logs for `fetch_failed`/scrape-error lines rather
  than trust a successful MCP response.

### Open questions

- Does the built `gptr-mcp` image actually provide the `ddgs` module
  from the `duckduckgo-search>=4.1.1` transitive dep, or is an
  explicit `ddgs` pip entry needed? Verify by `python -c "import ddgs"`
  in the built image (not resolvable from metadata alone).
- Should the plan fork/patch `gptr-mcp` (dormant upstream since
  2025-11-07) to pass `research_observer` and `report_type="deep"`,
  or keep the wrapper untouched and accept env-only tuning plus
  log-only scrape visibility? This decides whether `DEEP_*` env vars
  and scrape counts are achievable at all.
- If the plan adopts the git pin, does the Dockerfile's pip layer
  (currently above the clone, deliberately, to avoid re-pushing the
  PyPI bulk) need restructuring for a git install of
  `gpt-researcher`? Dev to confirm against the build-containers CI.
## SearxNG junk-engine pruning (research round, 2026-12-25)

Grounding: branch `ad-503-feat-gptr-research-hardening` (linked worktree, not
`main`). Read-only only: `dev-searxng` MCP (`searxng_instance_info`,
`searxng_web_search`) plus upstream sources at the pinned commit
`f4822b3fc` (image `searxng/searxng:2026.10.9-f4822b3fc`,
`charts/searxng/values.yaml:20`). No `admin-*` call, no repo file edited.

### TL;DR

- The dictionary junk on single tokens is **not** produced by `dictzone`,
  `mymemory translated` or `lingva` — those three are already
  `disabled: true` in the repo template, and their `online_dictionary`
  processor only fires on `en-de <word>` syntax anyway. Live default
  searches for DO/USE/SHOULD/CONFIGURE/PLACE return dictionary hits from
  **bing** and **yandex** (Merriam-Webster, Cambridge, grammar sites).
- Piracy/file junk is a `files`-category matter, not a `general` one: the
  8 engines AD-484 disabled were upstream-disabled already and the repo
  had re-enabled them. The real residual gap is the **4 piracy engines
  upstream-enabled by default** that no repo entry touches:
  `piratebay`, `kickass`, `bt4g`, `solidtorrents`.
- `keep_only` is the wrong tool here. Keep `use_default_settings: true`
  (scalar) + per-engine `disabled:` flips — the existing repo shape.
  `keep_only` would drop every unlisted upstream default (duckduckgo,
  github, arxiv, mdn, …) from the registry, not just disable them.
- Research-quality engines are mostly `it`/`science`-category, so they do
  not fire on gptr-mcp's default `general` query either way. One cheap
  enable is `hackernews` (`disabled: false`, Algolia API, no key, live
  explicit probe 5/5). `braveapi` is the only key-gated preferred engine.
- Live dev `/config` (2026-12-25) still serves the **pre-AD-484** roster
  (95 enabled, all 8 AD-484 piracy engines enabled). Render-green is not
  live-green; any before/after measurement must re-take the baseline
  after ArgoCD resync + pod restart.

### 1. Junk classes mapped to engines at `f4822b3fc`

Method: upstream `searx/settings.yml` at the pinned commit (352 engine
entries; 83 enabled by upstream default — no `disabled`/`inactive`),
plus the engine modules' `categories`/`weight`/`engine_type` where
`settings.yml` leaves them unset, plus live probes below. The loader's
default is `categories: ["general"]`, `weight: 1.0`
(`searx/engines/__init__.py` at the pinned commit); a module category
replaces it, it does not add to it.

#### 1a. Dictionary / definition noise

| Engine | Upstream default | Categories / weight | Repo state | Live behaviour |
|---|---|---|---|---|
| `dictzone` | enabled | `['general','translate']`, weight **100**, `online_dictionary` | `disabled: true` (`secret-searxng.yaml:110-111`) | Explicit probe DO/CONFIGURE/PLACE: 0 results, 0 answers |
| `mymemory translated` | enabled | `['general','translate']`, weight **100**, `online_dictionary` | `disabled: true` (`:108-109`) | Explicit probe: 0 results |
| `lingva` | enabled | `['general','translate']`, weight 1, `online_dictionary` | `disabled: true` (`:106-107`) | Explicit probe: 0 results |
| `currency` | enabled | `['currency','general']`, weight **100**, `online_currency` | **no repo entry** (upstream default on) | Explicit probe `helm chart`: 0 results; processor gated (see below) |
| `wordnik` | enabled | `['dictionaries','define']`, weight 1 | no repo entry | Explicit `DO`: 2 answers (definitions); `helm chart`: 0 |
| `etymonline` | enabled | `['dictionaries']` only | no repo entry | Explicit probes: 0 results |
| `wiktionary` | enabled | `['dictionaries','wikimedia']` | no repo entry | Explicit `helm chart`: 5 results (`Wealdhelm`, `easy like`, …) — dictionary junk, but only when forced |
| `ddg definitions` | `disabled: true` upstream | weight 2 | no repo entry | Off by default; no flip needed |
| `duden`, `jisho` | `disabled: true` upstream | `['dictionaries']` | no repo entry | Off by default |
| `libretranslate` | `inactive: true` upstream | `['general','translate']` | no repo entry | Inactive, not in registry as enabled |
| `urbandictionary` | **does not exist** | — | — | Commented out in pinned `settings.yml` ("tmp suspended - too slow, too many errors"); there is no engine to disable |
| `wikipedia` | enabled | `['general']`, `display_type: ["infobox"]` | no repo entry | Default search: exactly 1 result for DO/USE/PLACE (`en.wikipedia.org/wiki/Do` etc.), 0 for `helm chart` — infobox-shaped, not a list flood |
| `wikidata` | enabled | `['general']`, weight 2, infobox | no repo entry | Default search: `unresponsive_engines: [["wikidata","access denied"]]` on every 2026-12-25 probe |

The weight-100 premise needs correcting, twice over. First, the three
weight-100/`general` dict engines are already disabled in this repo
(AD-484 research, confirmed here). Second, weight is not unconditional:
`OnlineDictionaryProcessor.get_params` returns `None` unless the query
matches `.*?([a-z]+)-([a-z]+) (.+)$` (`en-de <word>`), and
`OnlineCurrencyProcessor` returns `None` unless the query matches
`(\d+) <from> (in|to) <to>` (`searx/search/processors/online_dictionary.py`
and `online_currency.py` at the pinned commit). A bare `DO` never reaches
a dict/currency upstream at all, whatever its weight. Weight only ranks
results *after* a request happens.

What actually produced the single-token dictionary hits in the live
default (no `engines` parameter) probes, 2026-12-25, via
`dev-searxng.searxng_web_search` (`response_format: json`,
`result_detail: full`):

- `DO`: 10 results — wikipedia 1, bing 5, yandex 4. First hits:
  `en.wikipedia.org/wiki/Do` (wikipedia), `merriam-webster.com/dictionary/do`
  (bing), `dictionary.cambridge.org/dictionary/english/do` (bing),
  grammar/biblehub pages (yandex). `unresponsive_engines`:
  duckduckgo (access denied), openlibrary (HTTP error), privacywall
  (too many requests), wikidata (access denied), wolframalpha (timeout),
  yahoo (HTTP error).
- `USE`, `SHOULD`, `CONFIGURE`, `PLACE`: same shape — 10 results, bing 5 +
  yandex 5 (USE/PLACE: wikipedia 1 + bing 5 + yandex 4). Every hit was a
  dictionary/grammar/product page (`merriam-webster.com`, Cambridge,
  `dictionary.com`, `thefreedictionary.com`, `place.com`). No dictzone /
  mymemory / lingva / wordnik hit appears in any default search.
- Control: `current stable version of bjw-s app-template` — 10 results,
  bing 5 + yandex 5 only: `current.com` (bing), Cambridge `current`
  translation (bing), Baidu Baike `current` (bing), alongside the signal
  (`bjw-s-labs.github.io/helm-charts`, artifacthub 3.7.1, GitHub
  releases — all yandex). The junk is general-web organic ranking, not a
  dedicated engine.

So for single-token queries the producer set is: **bing + yandex
(general web) + wikipedia (infobox)**, with the other general engines
currently unresponsive from this IP. Disabling a dict engine cannot fix
this; the only engine-level lever is dropping bing/yandex themselves,
which would also drop the signal — not recommended (see §3).

#### 1b. Piracy / file-index junk

All are `categories: ['files']` in their engine modules, so none fires
on a default `general` search (default categories is `["general"]`,
`Preferences` in `searx/preferences.py`; category expansion filters
`disabled_engines`, `searx/webadapter.py:get_engineref_from_category_list`).
They surface only on a `files`-category / `!files` search or an explicit
`engines=` request. Upstream default vs repo state:

| Engine | Upstream `f4822b3fc` | Repo state | Live `/config` (dev, 2026-12-25) |
|---|---|---|---|
| `1337x`, `nyaa`, `annas archive`, `library genesis`, `btdigg`, `tokyotoshokan`, `openrepos`, `findfiles` | `disabled: true` | `disabled: true` (AD-484 flip; were `disabled: false` before) | **enabled** (dev pod predates the flip, started 2026-12-14 per EXPLORE.md §5; sync lag, not a config divergence) |
| `piratebay` | **enabled** | **no entry** | enabled |
| `kickass` | **enabled** | **no entry** | enabled |
| `bt4g` | **enabled** | **no entry** | enabled |
| `solidtorrents` | **enabled** | **no entry** | enabled |
| `findfiles images` / `findfiles music` / `findfiles videos` | `disabled: true` | no entry (base `findfiles` only) | disabled |
| `wikicommons.files` | enabled | no entry | enabled — legitimate Wikimedia file search, not piracy; keep |
| `z-library` | `disabled: true` + `inactive: true` | no entry | disabled |

Live explicit probes (`helm chart`, one engine at a time): `1337x` →
access denied; `kickass` → SSL error; `piratebay` → 0 results;
`bt4g` → 0 results. None produced a file-index hit on this query, but
reachability is not the point — they are enabled in the effective
roster and one `!files` or preferences change exposes them. The
residual disable list is therefore the 4 upstream-enabled piracy
engines above, added as `disabled: true` in the same template shape.

### 2. `keep_only` vs per-engine `disabled` — decision: keep `disabled`

`searx/settings_loader.py:update_settings` at the pinned commit, read
directly:

1. `use_default_settings.engines.remove` filters the upstream default
   engine list by name **before** the user's `engines:` list is merged.
2. `use_default_settings.engines.keep_only` filters the same way
   (`engines = [e for e in defaults if e['name'] in keep_only]`).
3. Then each user `engines:` entry merges by name into the surviving
   default definition (`update_dict`); an entry whose name is **not**
   among the survivors is appended as a bare definition — i.e. a
   `{name, disabled: false}` entry for an engine dropped by
   `keep_only`/`remove` re-enters as a definition with no `engine`,
   `shortcut`, or categories.

Consequences for this repo's shape (`use_default_settings: true` scalar
at `secret-searxng.yaml:28`, 51 per-engine `disabled:` flips, zero
`keep_only` in the repo):

- **Per-engine `disabled: true`** (current shape, AD-484 precedent):
  the engine stays in the registry, shows in `/config` as disabled, is
  off by default, and can be re-enabled per-user in preferences
  (`disabled` = "disable by default, not deleting it";
  `settings_engines.html`). A flip is one line, reversible, and the
  `ad-484-searxng-engines.sh` parity pin already grades exactly this
  shape. It is also what the existing 30 disabled entries do.
- **`keep_only`** would be an allowlist of the *entire* registry.
  Every unlisted upstream default disappears from the engine registry
  entirely — `duckduckgo`, `github`, `arxiv`, `mdn`, `stackoverflow`,
  `wikipedia`, `wikidata`, `semantic scholar`, `europepmc`, `pypi`,
  `docker hub`, all of them, not just the junk ones — and an explicit
  `engines=duckduckgo` then resolves to an *unknown* engine
  (`validate_engineref_list`, `webadapter.py`). It also silently drops
  every engine upstream adds in a future image bump, and any
  `disabled: false` entry for a non-kept engine re-enters malformed
  (point 3 above). To use it safely the plan would have to enumerate
  ~80 upstream defaults by name and re-verify on every image bump.
- `remove:` is the same filter with a subtraction list; it deletes the
  engine from `/config` entirely (stronger than `disabled`, no
  preferences re-enable). It is a legitimate hard-removal tool, but it
  is not needed here: the repo's purpose is default-off curation, and
  `remove` would break the parity test's "missing from roster" arm and
  the preferences escape hatch for no measured benefit.
- `inactive: true` is the third knob (API-key engines only, by default):
  "remove the engine from the settings (disabled & removed)" —
  `settings_engines.html`. Use it only for key-gated engines that stay
  unkeyed (`braveapi`); never for a scrape engine you may re-enable.

**Decision: no `keep_only`, no `remove`.** Extend the existing
`engines:` list with `disabled: true` flips for the 4 residual piracy
engines (§1b) and `disabled: false` for any enable (§3). This keeps
`use_default_settings: true` as the scalar it is today.

### 3. Preferred research engines at `f4822b3fc`

Built-in status, key requirement, category, and live probe
(`helm chart`, explicit `engines=<name>`, 2026-12-25). Note the
category column: most of these are `it`/`science`, not `general`, so
they do not fire on gptr-mcp's default query regardless of enable state
(gptr's retriever sends only `q` + `format=json`, AD-484 research).

| Engine | Built-in? | API key? | Category | Upstream default | Live probe |
|---|---|---|---|---|---|
| `wikipedia` | yes | no (`use_official_api: true`) | `general` | enabled | 1 result (DO/USE/PLACE), 0 (helm chart — infobox only) |
| `github` | yes (`api.github.com/search/repositories`) | no | `it`, `repos` | enabled | 5/5 (`helm/helm`, `helm/charts`, `bitnami/charts`) |
| `github code` | yes | no, but `inactive: true` upstream; needs `ghc_auth` config | `code` | inactive | not probed (inactive) |
| `stackoverflow` | yes, via `stackexchange` v2.3 API | no | `it`, `q&a` | enabled | 5/5 (helm Q&A) |
| `hackernews` | yes (`hn.algolia.com/api/v1`) | no | `it` | **`disabled: true`** | **5/5** — explicit probe works despite disabled (see caveat) |
| `mdn` | yes (`json_engine`, `developer.mozilla.org/api/v1/search`) | no | `it` | enabled | 5/5 but JS-only (off-topic for helm) |
| `arxiv` | yes (`export.arxiv.org/api/query`) | no | `science`, `scientific publications` | enabled | 5/5 (mixed relevance) |
| `semantic scholar`, `europepmc`, `pubmed` | yes | no | `science` | enabled | not probed individually; present in live enabled list |
| `duckduckgo` | yes (HTML scrape, `html.duckduckgo.com`) | no | `general`, `web` | enabled | **CAPTCHA / access denied / suspended** on every probe today |
| `brave` (scrape) | yes (`search.brave.com`) | no | `general`, `web` | enabled | repo `disabled: true`; explicit probe: too many requests |
| `braveapi` | yes (`api.search.brave.com`, `X-Subscription-Token`) | **yes, required** | `general`, `web` | `inactive: true` | not probed; enable = key + `inactive: false` + `api_key`, an owner/Bitwarden leg, not a flip |

Reliability notes, all sourced: duckduckgo's module documents its own
bot-blocker handling (`searx/engines/duckduckgo.py` at the pinned
commit — `vqd` requirement, CAPTCHA exception, IP blocking, Q3/Q4 2025
changes) and the live read confirms it is blocked from this IP today;
the template header's claim of "botdetection bypasses for duckduckgo"
(`secret-searxng.yaml:16-17`) is stale against today's probes.
Brave scrape was verified 429ing on 2026-10-11 (template comment) and
still returns "too many requests" live. The API engines
(github/stackoverflow/hackernews/mdn/arxiv/wikipedia) are official-API
and keyless, and every one that was probed returned results — the
`it`/`science` set is the reliable part of the roster; the `general`
web set is the fragile part (only bing + yandex returned on default
searches today).

**Implication:** the only preferred-engine change worth a flip is
`hackernews` → `disabled: false` — one line, keyless, `it`-category so it
cannot pollute `general`, and proven reachable. Enabling it helps
`!it`/category searches and explicit-engine probes, not gptr's
default-`general` retrieval. `braveapi` needs a key first; do not plan
it as a config-only flip. `github code` needs a `ghc_auth` decision,
not just `disabled: false`.

### 4. Live read-only check — what was actually read

`dev-searxng.searxng_instance_info({includeEngines: true,
includeDisabled: true, refresh: true})`, 2026-12-25, one reachable
instance: `http://dev-searxng.default.svc.cluster.local:8080`
(`/config`). Effective roster: **95 enabled / 139 disabled** (the
disabled list includes every repo `disabled: true` entry plus upstream
defaults such as `hackernews`, `ddg definitions`, `duden`, `jisho`,
`braveapi`, `github code`). Enabled list confirms:

- All 8 AD-484 piracy engines still enabled (dev pod predates the
  flip, started 2026-12-14 per EXPLORE.md §5; the repo template on
  this branch already disables them).
- The 4 residual piracy engines (`piratebay`, `kickass`, `bt4g`,
  `solidtorrents`) enabled.
- `dictzone`, `mymemory translated`, `lingva` disabled (repo flips
  landed live); `wordnik`, `etymonline`, `wiktionary`, `currency`,
  `genius`, `1x` enabled.
- `github`, `stackoverflow`, `mdn`, `arxiv`, `wikipedia`, `wikidata`,
  `semantic scholar`, `europepmc`, `pubmed`, `pypi` enabled;
  `hackernews`, `braveapi`, `github code` disabled/inactive.
- Categories (31) include `general`, `files`, `dictionaries`,
  `translate`, `it`, `science`, `scientific publications`, `q&a`,
  `define`, `currency` — the full upstream category set, not a
  pruned one.

Not read in this round: gpu's `/config` (no `gpu-searxng` MCP client;
EXPLORE.md §5 read gpu via `readonly-gpu-kubernetes` only), the
`searxng` Secret data, and any `admin-*` surface. The repo template
(51 entries: 21 `disabled: false`, 30 `disabled: true`) is a different
number from the effective `/config` roster (95 enabled) because
unlisted upstream defaults stay on — do not confuse the two in tests
or in the plan.

### Contradictions and corrections to carry into the plan

- AD-484 research / card premise "weight-100 dict engines poison
  single-token queries": wrong on both counts now proven — the three
  weight-100 `general` dict engines are already disabled, and the
  `online_dictionary`/`online_currency` processors return `None` for
  any query that is not `en-de …` / `10 usd to eur` syntax. No
  dict-disable chunk is needed or can help.
- AD-484 minimal set "disable only the engine(s) that surface the
  junk": the live attribution now exists — bing + yandex (+ wikipedia
  infobox). Disabling them would kill the only working general
  engines; the junk is organic ranking, not an engine defect.
- EXPLORE.md §5 "dev live: 29 enabled / 22 disabled": that was a
  parse of the live ExternalSecret *template* (51 entries), not the
  effective roster. The effective `/config` read is 95 enabled.
  Plan/test language must say which one it means.
- Template header "Image 2026.10.9 has botdetection bypasses for
  duckduckgo": contradicted live on 2026-12-25 (CAPTCHA/access denied
  on every probe, then `Suspended`). Duckduckgo is enabled but not
  currently usable from this IP.
- `disabled: true` ≠ unreachable: `hackernews` (upstream disabled)
  returned 5/5 via an explicit `engines=hackernews` probe. Explicit
  `engines=` bypasses the disabled filter
  (`webadapter.py:parse_generic`, lines 181–188: the explicit list is
  built without a disabled check; only category expansion filters
  disabled engines). Probes must therefore distinguish "engine
  reachable" from "engine on by default".

### Implications for the plan

1. **Recommended disable list (template flips, `disabled: true`):**
   `piratebay`, `kickass`, `bt4g`, `solidtorrents` — the 4
   upstream-enabled piracy engines. Keep the existing 8 AD-484 flips
   and the `dictzone`/`mymemory translated`/`lingva` disables.
   Nothing else needs a disable for `general` hygiene: `wordnik`,
   `etymonline`, `wiktionary` are `dictionaries`/`define`-only;
   `currency` is processor-gated; `genius` is `music`/`lyrics`;
   `1x` is `stock images`. Disabling any of those is a
   category-utility decision, not a junk fix — leave them out unless
   the owner wants the `!dictionaries` surface gone.
2. **Enable candidate:** `hackernews` → `disabled: false` (one flip,
   keyless, `it`-category). Extend `ad-484-searxng-engines.sh` t2's
   keep-enabled list in the same commit (its parity pin demands it);
   extend t1's junk list with the 4 piracy flips above.
3. **`keep_only` decision:** do not use it (see §2). The plan should
   not convert the template to `use_default_settings: {engines:
   {keep_only: …}}`; the blast radius (dropping duckduckgo, github,
   arxiv, mdn, …) is a different feature with a different test.
4. **Measurement method (before/after, fixed set):**
   - Baseline and after-state on the *same* instance (`dev`), taken
     only after ArgoCD resync + pod restart so the `subPath` mount
     picks up the new settings (EXPLORE.md §5 gotcha).
   - Roster readback: `searxng_instance_info(includeEngines,
     includeDisabled, refresh: true)` — record enabled count and the
     diff of names, not just the template.
   - Query set: single tokens `DO`, `USE`, `SHOULD`, `CONFIGURE`,
     `PLACE`; controls `current stable version of bjw-s app-template`,
     `helm chart`, plus an `it` probe `helm chart` with
     `engines=github,stackoverflow,hackernews,mdn,arxiv,wikipedia`.
   - Per-engine probe: `/search?q=<q>&engines=<name>&format=json`
     (upstream docs example, searxng PR #6878) and read
     `unresponsive_engines` (`[[name, reason], …]`) plus
     results/answers by engine. Prefer raw curl for the readback: the
     `dev-searxng` MCP wrapper converts some failures into an error
     string instead of a JSON `unresponsive_engines` list, though it
     still names the reason. Remember the explicit-`engines` bypass:
     a per-engine probe tests reachability, and a default-category
     probe (no `engines` parameter) tests on-by-default behaviour —
     record both, labelled.
   - Pass criteria: (a) the 4 piracy engines move to the disabled
     list in `/config`; (b) single-token default searches return no
     more dict-engine hits than before (expected: zero, as today) and
     no *new* unresponsive engines appear; (c) `hackernews` returns
     results on the `it` probe and `unresponsive_engines` stays empty
     for it. Suspension reasons (`Suspended: …`) mean a single probe
     is not steady state — re-probe once after `ban_time_on_fail`
     before declaring an engine dead.
5. **Out of scope / separate legs:** `braveapi` (needs a Brave Search
   API key — owner/Bitwarden leg, then `inactive: false` + `api_key`),
   `github code` (`ghc_auth` decision), and any change to gptr's
   category selection (it would move `it`/`science` engines into the
   default query — a retrieval-policy decision, not a pruning one).

### Open questions

- Does the plan want `!dictionaries`/`!define` utility engines
  (`wordnik`, `etymonline`, `wiktionary`) disabled anyway for a
  hard `general`-only surface, knowing they cannot affect a default
  search? (Research says: no measured benefit; owner call.)
- Should `hackernews` be enabled, or is the `it`-category enablement
  deferred until a category-selection change makes it reachable from
  gptr? (Research says: flip is safe and cheap; benefit is limited to
  non-default queries today.)
- Is a `braveapi` key being minted? If not, `brave` stays disabled
  and the general core stays bing + yandex + (when unblocked) DDG.

### Sources

- Upstream pinned commit `f4822b3fc`: `searx/settings.yml`,
  `searx/settings_loader.py`, `searx/engines/__init__.py`,
  `searx/preferences.py`, `searx/webadapter.py`, `searx/query.py`,
  `searx/search/processors/online_dictionary.py`,
  `searx/search/processors/online_currency.py`, engine modules
  `dictzone.py`, `translated.py`, `lingva.py`, `wordnik.py`,
  `currency_convert.py`, `wikipedia.py`, `github.py`, `github_code.py`,
  `stackexchange.py`, `hackernews.py`, `arxiv.py`, `brave.py`,
  `braveapi.py`, `duckduckgo.py`, `1337x.py`, `piratebay.py`,
  `kickass.py`, `bt4g.py`, `solidtorrents.py`, `www1x.py`,
  `nyaa.py`, `annas_archive.py`, `btdigg.py`, `tokyotoshokan.py`,
  `findfiles.py`, `genius.py` — all via
  `https://raw.githubusercontent.com/searxng/searxng/f4822b3fc/…`
- https://docs.searxng.org/admin/settings/settings.html
  (`use_default_settings`, `engines:` / `remove:` / `keep_only:`)
- https://docs.searxng.org/admin/settings/settings_engines.html
  (`disabled` vs `inactive` vs `api_key`, weight default 1)
- https://docs.searxng.org/dev/search_api.html
  (`format=json`, parameters)
- https://docs.searxng.org/user/configured_engines.html
- https://github.com/searxng/searxng/pull/6878
  (`engines=<name>` probe + `unresponsive_engines` readback example)
- Repo: `charts/searxng/templates/secret-searxng.yaml` (51-entry
  roster), `charts/searxng/values.yaml:20` (pinned image),
  `tests/services/ad-484-searxng-engines.sh` (parity pin),
  `.agents/plans/2026/2026-12-chore-gptr-retrieval-tuning/RESEARCH.md`
  (AD-484 leg 1), EXPLORE.md §1–§5 of this ticket folder.
- Live reads (2026-12-25, read-only `dev-searxng` MCP only):
  `searxng_instance_info` `/config` roster; `searxng_web_search`
  default-category and per-engine probes recorded in §§1 and 3.

## LiteLLM Quick group — thinking-off mechanism (research round, 2026-12-25)

Research round: `agent-research`, 2026-12-25, branch
`ad-503-feat-gptr-research-hardening` (worktree, not `main`). Pinned
deployment under test: `ghcr.io/berriai/litellm:1.115.1`
(`charts/litellm/values.yaml:937`), i.e. upstream tag `v1.115.1`
(commit `e52bd401869cea105660e70d5232ea2a9219e33a`, 2026-12-24).
Source facts below are stated for that tag unless a current-docs
(`last_updated: 2026-12-24`) or issue date is called out. Repo facts
are from EXPLORE.md of this ticket folder and the files it cites;
no live cluster probe was run in this round.

### TL;DR

- A per-row `litellm_params.reasoning_effort: "none"` **is** a real
  default in current LiteLLM: it applies to every request routed to
  that deployment when the client sends no effort, and an explicit
  client effort overrides it. It is a default, not a force.
- `model_info.reasoning_effort_levels: ["none"]` alone does **not**
  force `none`: an omitted request is left unchanged, and an
  explicit `high`/`low` is passed through unchanged (worse, with
  this chart's `drop_params: true` it can be dropped, leaving the
  backend default — thinking on).
- `model_info.default_reasoning_effort` and
  `model_info.supports_reasoning: false` do not turn thinking off.
  The first is never injected into a chat request body (open bug
  #53819); the second only empties the advertised effort list.
- `extra_body` / `chat_template_kwargs.enable_thinking: false` on a
  row works on `/v1/chat/completions` but is dropped on
  `/v1/responses`, and a client can still override it.
- **Recommendation: give every `Quick` deployment
  `litellm_params.reasoning_effort: "none"`, keep the backend's
  full `reasoning_effort_levels`, and accept that this is
  default-off, not hard-off.** See §5 for the test-law changes and
  the verification probes that receipt requires.

### 1. Per-row `litellm_params.reasoning_effort: "none"` — yes, as a default

Upstream's own answer to the original feature request is that
setting `reasoning_effort` in `litellm_params` "acts as the
default already unless an explicit override is passed by client"
(#8370, maintainer comment, 2025-02-08). A second reporter
initially reported the same shape broken for `azure/gpt-5.1` and
then corrected themselves: "previous comment configuration it's
working" (#8370, 2025-12-03). The current docs ship exactly this
shape for effort-pinned aliases — e.g. `claude-opus-5-high` and
`gpt-5.6-sol-xhigh` carry `litellm_params.reasoning_effort: high`
/ `xhigh` over the unpinned base row
(docs.litellm.ai/docs/auto_router/recommended_configurations).

The `none` value specifically, on a `hosted_vllm` backend, is
independently evidenced: a deployment-level
`litellm_params.reasoning_effort: "none"` "works through the
Responses translation (`reasoning_tokens → 0`), but pins the
deployment off for all callers; per-turn thinking-on from omp
then depends on client-vs-deployment param precedence"
(can1357/oh-my-pi #11184, LiteLLM v1.98.0, Qwen3.8 hybrid
upstream). The same issue's capture matrix shows the
request-level equivalent, `reasoning: {"effort": "none"}` on
`/v1/responses`, dropping `reasoning_tokens` from 22 to 0 while
an omitted field leaves thinking on. And the "working
alternative already used" in #53819 is
`reasoning_effort: "medium"` in `litellm_params` — "it is
forwarded … and takes request-explicit override; it reproduces
the intended default semantics exactly".

Three limits follow from the same sources, and they bound what
`Quick` can promise:

1. **Default, not force.** An explicit client `reasoning_effort`
   wins over the row default (#8370; #53819). There is no
   `force_reasoning_effort` in the pinned build: the PR adding
   one (#26096, Apr 2026) was closed stale on 2026-07-28, and
   `force_reasoning_effort` appears in none of
   `litellm/types/router.py`, `litellm/main.py` or
   `litellm/litellm_core_utils/get_litellm_params.py` at
   `v1.115.1`. A client that sends `high` to `Quick` will think.
2. **Per deployment, not per group name.** The default lives on
   one `model_list` row's `litellm_params`. A multi-member
   `Quick` group needs the byte on **every** member; a member
   without it (or a fallback deployment without it) falls back
   to the backend default. This is the repo's stated reason for
   the current ban — `charts/litellm/values.yaml:136-137`: "that
   key is a per-deployment default only, and a pick-level
   default would mislead on failover" — and it is still true;
   it is an argument for stamping every member, not for
   believing the group name alone does anything.
3. **Placement matters.** The byte must sit in
   `litellm_params`. The look-alike
   `model_info.default_reasoning_effort` is a different key and
   does not work at all (see §4).

### 2. Alternatives that keep the current no-params-default law

#### (a) `reasoning_effort_levels: ["none"]` only — does not force `none`

The rounding feature (v1.108.0+) only rewrites a request that
**names** a level: "the proxy sends a declared level in place of
any level the deployment does not accept" and, in the docs'
own table, `default` means "no reasoning effort". At
`v1.115.1` the code is explicit:
`resolve_deployment_reasoning_effort` returns the request
unchanged when `requested_level is None`, and
`nearest_declared_reasoning_effort` filters `none` out of the
strength ladder — "none is the off switch rather than a
strength, so it is never rounded onto the ladder and no level
is rounded to it". With a declared set of only `["none"]` the
ranked ladder is empty, so the function returns the requested
level unchanged, and `deployment_rounds_reasoning_effort`
returns `False` (no ranked level present). Concretely, on a
`["none"]`-only row:

- **Omitted request** → no effort sent → the backend's own
  default applies. For the `Small` backend that is thinking on
  (radiance template default `high` for Qwen4-35B; cf-205
  RESEARCH §1, vendor card). `Quick` would think by default —
  the opposite of the intent.
- **Explicit `high` / `low`** → sent unchanged to the backend
  and thinks. The declaration is only an advertised list.
- **Explicit level + this chart's `drop_params: true`**
  (`charts/litellm/values.yaml:177`) → the docs state "a level
  the deployment does not declare is dropped instead", and the
  pinned `resolve_deployment_reasoning_effort` does exactly
  that (`sent_level = None if drop_params and rounded_level
  not in declared`). Dropping the effort also leaves the
  backend default, i.e. thinking on.

So (a) is a display-only restriction, and with `drop_params`
on it is actively harmful. It must not be used as the
thinking-off mechanism, and a `["none"]`-only declaration would
mislead clients via `GET /model_group/info` while not
constraining the wire at all.

#### (b) `extra_body` / `chat_template_kwargs.enable_thinking: false` per row — works, chat only

Both spellings reach the backend on `/v1/chat/completions`:
`litellm_params.chat_template_kwargs` (a non-OpenAI param) is
folded into `extra_body` by
`add_provider_specific_params_to_optional_params`, because
`hosted_vllm` is in `openai_compatible_providers`
(`litellm/constants.py` at `v1.115.1`), and the OpenAI SDK then
sends `extra_body` as top-level JSON fields. The nested form
`litellm_params.extra_body.chat_template_kwargs:
{enable_thinking: false}` is the shape used on real
`hosted_vllm` aliases in #42215, and #48362 records a
chat-completions capture with `chat_template_kwargs:
{enable_thinking: false}` arriving at the backend and, on a
real vLLM Qwen3.8-27B, producing **0 reasoning tokens via
chat completions and 174 via the Responses API**.

The caveats are disqualifying as the primary mechanism:

- **`/v1/responses` drops it.** On the native hosted-vLLM
  Responses path, params outside
  `ResponsesAPIOptionalRequestParams` are filtered out
  (`litellm/responses/utils.py::get_requested_response_api_optional_param`,
  `v1.115.1`); #48362 (open, priority p2) was reproduced by a
  collaborator on main on 2026-12-17 — chat body carried all
  four provider params, Responses body carried none — and the
  suggested `extra_body` workaround "has to be written twice,
  and a request that sends its own `extra_body` replaces the
  whole deployment value". A client `extra_body` therefore
  silently un-pins the row.
- **Request-level override.** vLLM documents that
  request-level `chat_template_kwargs` always take priority
  over server defaults, and the fleet's radiance engine does
  the same: "a request that says anything about thinking drops
  the deployment's enable_thinking" (cf-205 RESEARCH §2,
  engine source `oai.cpp`). So (b) is also a default, not a
  force — with the added Responses hole.
- **Test-law note.** Unlike the brief's shorthand, the tests
  do not ban `extra_body` as such: `check_no_priority_stamps`
  (`charts/litellm/tests/test_alias_surface.py:261-270`) only
  reddens `extra_body.priority`, and no row currently carries
  any `extra_body` at all. A `chat_template_kwargs` `extra_body`
  would pass that check today — but it would still be a new
  per-deployment default byte, needing the same kind of
  explicit ruling and a golden re-capture as §1's byte, while
  buying less than §1.

#### (c) Request-level only — shipped, but caller-dependent

The current posture: every caller sends
`reasoning_effort: "none"` per request (EXPLORE.md §3; the
`off`/`minimal` spellings read the same engine-side). This
keeps every test green and works — but `Quick` as a group
name then guarantees nothing: any client that omits the field
(including clients with no effort concept at all) gets the
backend default and thinks. If `Quick` is defined as "a
client that wants no thinking must ask for it", (c) is
sufficient and free. If `Quick` is defined as "thinking off
by default for anything that picks this group", (c) fails by
construction.

### 3. What LiteLLM does with `reasoning_effort: "none"` on `hosted_vllm`

LiteLLM does not translate it. `HostedVLLMChatConfig` extends
`OpenAIGPTConfig`, adds `reasoning_effort` and `thinking` to
its supported params, and delegates to
`OpenAIGPTConfig._map_openai_params`, which copies supported
params through verbatim (`litellm/llms/hosted_vllm/chat/
transformation.py` and `litellm/llms/openai/chat/
gpt_transformation.py` at `v1.115.1`). So `none` arrives at
the backend as a top-level `reasoning_effort: "none"` — the
same shape a `litellm_params` default (§1) or a request-level
send (§2c) produces.

What turns that into "no thinking" is the backend, and both
backends this fleet can use honour it:

- **Radiance (the actual `Small` backend,
  `gpu-radiance-swift-tp1`)**: cf-205 RESEARCH §1, from
  radiance v2.9.0 engine source, records `none` / `minimal` /
  `off` all read engine-side as `enable_thinking=false`, and
  the template's own default as `high` for Qwen4-35B (so an
  omitted request thinks). This round did not re-fetch the
  radiance source; that prior fetch is the evidence of
  record, and the verification probes in §5 exist precisely
  to re-prove it live before `Quick` ships.
- **Stock vLLM (corroboration only)**: current vLLM docs,
  "Automatic `enable_thinking` Activation", state
  `reasoning_effort = "none"` injects `enable_thinking =
  false` into the chat-template kwargs (and `low`/`medium`/
  `high` inject `true`), with an explicit
  `chat_template_kwargs.enable_thinking` taking priority.
  Older/stable vLLM docs only promise the
  `chat_template_kwargs` spelling for Qwen3 — do not cite
  stock-vLLM behaviour as proof for the radiance backend.

One more boundary: on `/v1/messages` and `/v1/responses`,
LiteLLM translates the effort into the upstream's native
shape (`reasoning: {"effort": "none"}` / `output_config`),
and the oh-my-pi matrix (§1) shows that translation reaching
the disable knob and zeroing `reasoning_tokens` on a
thinking-default-on Qwen upstream. The chat path is the one
pinned above; the Responses path is the one §1's
deployment-default evidence covers.

### 4. No-thinking alias / `supports_reasoning: false` — display only

There is no LiteLLM feature that turns a group into a
no-thinking alias via metadata alone. The closest knob,
`model_info.supports_reasoning: false`, only empties the
advertised list: the current field reference states "`false`
empties the supported list", and on the request path
"Hosted vLLM, OpenRouter and DeepSeek will still send it".
At `v1.115.1`, `resolve_supported_reasoning_efforts` returns
`()` when `supports_reasoning` is `False` — a
`/model_group/info` answer, not a request gate — while
`resolve_deployment_reasoning_effort` still reads only
`reasoning_effort_levels`. So a `supports_reasoning: false`
row still forwards an explicit `reasoning_effort` to the
backend, and a `false` + `levels: ["none"]` combination
advertises an empty list rather than `["none"]`. The one
suggestion of this shape in the wild, #11084 ("Have you tried
… `supports_reasoning: False`?"), was auto-staled with no
maintainer confirmation. Do not use it.

The same verdict applies to
`model_info.default_reasoning_effort`, despite the current
field reference describing it as "the effort the model uses
when a request names none" (since v1.114.0): #53819 (open,
priority p2) shows it is parsed but never injected into a
chat request body — under `litellm_params` the router warns
"Move them under model_info", and under `model_info` the key
feeds only guards (`effort_resolves_to_none`,
`nearest_declared_reasoning_effort`) and error text; a
collaborator reproduced the absence on main on 2026-12-18
(backend received no `reasoning_effort` at all, while an
explicit request-level value arrived). At `v1.115.1` the
pinned source agrees: `default_reasoning_effort` appears only
in the `ModelInfoBase` type definition, the
`litellm/utils.py` model-info copy, and guard/message text in
`gpt_reasoning_transformation.py` — no request-injection
site. The docs row and the bug disagree; the bug and the
pinned source win. The repo's existing pin against it
(`check_reasoning_placement`, citing #53819 / S33) stays.

### Contradictions and how to weigh them

- **Docs say `default_reasoning_effort` is a default; #53819
  and the pinned source say it is never sent.** Weigh the
  source and the collaborator's main repro over the docs row;
  the row even hedges ("The first 1.114.0 RC will have that
  default"). Do not use the key.
- **Repo comment says "the proxy rounds an undeclared request
  level to the nearest declared one" (`values.yaml:133-135`).
  True only when a level is requested.** Omission is
  unchanged (`requested_level is None` → return unchanged),
  and `none` is never a rounding target. The comment is not
  wrong; it just does not cover the omitted-request case
  `Quick` cares about.
- **vLLM docs (latest) vs older/stable vLLM docs on
  `reasoning_effort: "none"`.** The latest preview adds the
  automatic `enable_thinking` injection; the stable docs
  only promise `chat_template_kwargs`. Either way the fleet
  backend is radiance, not stock vLLM — radiance's own
  source (cf-205) is the governing evidence, vLLM is
  corroboration.
- **`litellm_params.reasoning_effort` "is a per-deployment
  default only" (repo) vs "acts as the default already"
  (upstream).** Both are the same fact read from opposite
  sides: it works, and it is per deployment, so a group
  needs every member stamped and failover members included.

### 5. Recommendation and what it costs

**Use `litellm_params.reasoning_effort: "none"` on every
`Quick` deployment, with the backend's full
`reasoning_effort_levels` kept.** Concretely, for a single
swift-TP1 row that is the `Small` row plus one byte:

```yaml
  - model_name: Quick
    litellm_params:
      model: hosted_vllm/swift-qwen4-35b-tp1
      api_base: http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1
      api_key: none
      timeout: 7200
      stream_timeout: 7200
      reasoning_effort: "none"
    model_info:
      max_input_tokens: 1048576
      supports_reasoning: true
      reasoning_effort_levels: ["none", "low", "high", "xhigh"]
```

Why this shape and not the alternatives: it is the only
mechanism verified to apply on **every** request to the row
(as a default), on both `/v1/chat/completions` and
`/v1/responses`, without a Responses hole (§2b) or a
display-only illusion (§2a, §4). Keeping the full level set
keeps rounding truthful (a requested `medium` still rounds
up to `high` as on `Small`, never drops to the backend
default) and keeps `/model_group/info` honest. The price is
the known one: an explicit client effort overrides the
default, so `Quick` is **default-off, not hard-off**. If the
card requires hard-off — no caller may think on `Quick` —
no mechanism in LiteLLM 1.115.1 delivers it (no
`force_reasoning_effort`; `extra_body` is overridable and
Responses-dropped; levels-only is illusory). That requirement
must go back as an owner ruling, with the enforcement moved
to the client (request-level `none`) or to the backend's own
default, not silently absorbed into a row edit.

**Test-law changes required** (all in `charts/litellm/tests/`):

- `test_alias_surface.py::check_no_effort_bytes`
  (lines 550-561) and `airouter_testlib.py::
  check_reasoning_effort_levels` (lines 918-920) currently
  redden **any** `litellm_params.reasoning_effort`. Both need
  a `Quick`-only carve-out: allow the key only on `Quick`
  rows (every member, if multi-member), only with value
  exactly `"none"`. `check_reasoning_placement` needs no
  change — the byte stays inside `litellm_params`, and
  `model_info.default_reasoning_effort` stays forbidden.
- `airouter_testlib.py::REASONING_EFFORT_LEVELS` gains a
  `Quick` entry with the full swift set above
  (`("Quick", None)` for a single row; distinct
  `model_info.id` per member for a multi-member group, as
  `Medium` does).
- Census pins move 26 rows / 22 unique names → 27 / 23 for a
  single-row `Quick`: `test_ad441_tier_surface.py`,
  `test_alias_surface.py::check_radiance_only`,
  `test_ad437_c31_tier_groups.py`, `c05`, `c14`, `c26`, and
  `test_fallback_chain.py` if a `Quick` member joins a chain
  rung. `TIER_MODEL_NAMES` / the `.opencode/opencode.jsonc`
  tier picks move only if `Quick` becomes a client-addressable
  tier pick (EXPLORE.md §4).
- `charts/litellm/tests/golden/config.yaml` re-capture via
  the test session's `CAPTURE` recipe only
  (`test_config_golden.py:29-43`).
- No change to the `extra_body.priority` check: this shape
  uses no `extra_body` at all.

Choosing request-level only (§2c) instead costs none of the
above except the census/levels/golden rows for the new
group itself — but it also buys no default.

**How to verify thinking is actually off** (live, after the
row lands; render-green is not proof):

1. **Omitted-effort pair** on `Quick` vs the `Small` control,
   same prompt, `/v1/chat/completions`: `Quick` must show
   `usage.completion_tokens_details.reasoning_tokens == 0`
   (or absent with no `reasoning_content`), non-empty
   `content`, `finish_reason: stop`; `Small` (backend default)
   must show `reasoning_tokens > 0` / `reasoning_content`
   present, proving the probe can detect thinking at all.
   #53819's repro used the same token-count contrast
   (~600-900 reasoning tokens at default vs ~200-400 for an
   explicit level); #48362 used 0 vs 174.
2. **Explicit-override control** on `Quick` with
   `reasoning_effort: "high"`: reasoning tokens must return
   (> 0). This proves the default is a default — and is the
   receipt that `Quick` is not hard-off.
3. **`/v1/responses` pair**: omitted field must also give
   `reasoning_tokens == 0` with no `reasoning` output item
   (the oh-my-pi matrix shape). This is the leg that kills
   the `extra_body` alternative, so it must be run, not
   assumed.
4. **Wire truth**: capture the upstream request (llama-swap
   `/logs` / the radiance request log, or LiteLLM debug)
   and confirm `reasoning_effort: "none"` reaches the backend
   on the omitted case, and that no `chat_template_kwargs`
   spelling is relied on. `GET /model_group/info` should
   list `Quick`'s `supported_reasoning_efforts` as the full
   declared set — a `["none"]`-only or empty list is a
   regression, not a feature.
5. **Multi-member groups**: repeat 1-3 per `order` member,
   since the default is per deployment (§1, limit 2).

### Open questions

- Does the card want `Quick` default-off (explicit effort may
  still think — this recommendation) or hard-off (no caller
  may think — needs an owner ruling and a non-LiteLLM-row
  enforcement point, §5)?
- Which backend(s) does `Quick` ride — that fixes its level
  set and whether it needs distinct `model_info.id`s
  (EXPLORE.md §3 table). The example above assumes the
  `Small` backend; a flash/glimmer member carries a
  different vocabulary.
- Is `Quick` a client-addressable tier pick (catalog row in
  `.opencode/opencode.jsonc`, `TIER_MODEL_NAMES`) or an
  internal group only?

### Sources

- LiteLLM docs (fetched 2026-12-25, `last_updated: 2026-12-24`):
  https://docs.litellm.ai/docs/providers/vllm (hosted_vllm
  reasoning effort, SDK + proxy),
  https://docs.litellm.ai/docs/reasoning_content
  (rounding section: strength order, `none`/unknown
  unchanged, `default` = no reasoning effort, drop_params
  interaction),
  https://docs.litellm.ai/docs/proxy/model_cost_map_fields
  (`supports_reasoning`, `reasoning_effort_levels`,
  `default_reasoning_effort`, `reasoning_effort_rounding`),
  https://docs.litellm.ai/docs/auto_router/recommended_configurations
  (`litellm_params.reasoning_effort` on effort-pinned aliases)
- LiteLLM source at tag `v1.115.1`
  (`e52bd401869cea105660e70d5232ea2a9219e33a`):
  `litellm/litellm_core_utils/reasoning_effort_strength.py`
  (`nearest_declared_reasoning_effort`, `none` never rounded),
  `litellm/litellm_core_utils/reasoning_effort_capability.py`
  (`resolve_deployment_reasoning_effort` omitted → unchanged;
  `deployment_rounds_reasoning_effort`;
  `resolve_supported_reasoning_efforts` `False` → `()`),
  `litellm/llms/hosted_vllm/chat/transformation.py`
  (supported params + delegation),
  `litellm/llms/openai/chat/gpt_transformation.py`
  (`_map_openai_params` verbatim copy-through),
  `litellm/utils.py` (`add_provider_specific_params_to_optional_params`),
  `litellm/constants.py` (`hosted_vllm` in
  `openai_compatible_providers`),
  `litellm/responses/utils.py`
  (`get_requested_response_api_optional_param` filter),
  `litellm/types/utils.py` + `litellm/llms/openai/chat/gpt_reasoning_transformation.py`
  (`default_reasoning_effort` parsing/guards only)
- GitHub issues / PRs:
  https://github.com/BerriAI/litellm/issues/8370
  (`litellm_params.reasoning_effort` as default, client
  override; Dec 2025 correction),
  https://github.com/BerriAI/litellm/issues/53819
  (`model_info.default_reasoning_effort` never injected,
  collaborator repro 2026-12-18),
  https://github.com/BerriAI/litellm/issues/48362
  (`chat_template_kwargs` forwarded on chat, dropped on
  Responses; 0 vs 174 reasoning tokens),
  https://github.com/BerriAI/litellm/issues/42215
  (`extra_body.chat_template_kwargs.enable_thinking: false`
  on `hosted_vllm` aliases),
  https://github.com/BerriAI/litellm/issues/11084
  (`supports_reasoning: False` suggestion, auto-staled),
  https://github.com/BerriAI/litellm/pull/26096
  (`force_reasoning_effort`, closed stale 2026-07-28),
  https://github.com/can1357/oh-my-pi/issues/11184
  (deployment-level `reasoning_effort: "none"` →
  `reasoning_tokens → 0` through Responses; omission =
  thinking on)
- vLLM docs: https://docs.vllm.ai/en/latest/features/reasoning_outputs
  (automatic `enable_thinking` activation:
  `reasoning_effort: "none"` → `false`; request-level
  `chat_template_kwargs` priority; Qwen3 thinking on by
  default)
- Repo: `charts/litellm/values.yaml:132-140` (effort-clamp
  law), `:177` (`drop_params: true`), `:388-398` (`Small`
  row), `:937` (image pin `1.115.1`);
  `charts/litellm/tests/test_alias_surface.py:141-151, 261-270,
  550-604`; `charts/litellm/tests/airouter_testlib.py:886-938`;
  EXPLORE.md §1-§5 of this ticket folder;
  `.agents/plans/2026/2026-12-cf-205-feat-urgency-and-model-updates/RESEARCH.md`
  §1-§2 (radiance `none`/`minimal`/`off` →
  `enable_thinking=false`, template defaults, request
  overrides deployment defaults) — cited, not re-fetched
  this round.

## LearningCircuit/local-deep-research integration (research round, 2026-12-25)

Research round: `agent-research`, 2026-12-25, branch
`ad-503-feat-gptr-research-hardening` (worktree, not `main`). Upstream
pinned for every fact below: GitHub release `v2.1.1` (2026-12-24T18:20:43Z)
and Docker Hub tag `2.1.1` (last updated 2026-12-24T17:49:32Z), read from
`main` at the same date. Repo facts are from this checkout (`services/dev/`,
`charts/hivetools/`, `.opencode/opencode.jsonc`, `charts/litellm/`); no
live cluster probe and no LDR run was made in this round — the live
verification leg is a chunk deliverable, named under Implications for the plan below.

### TL;DR

- LDR is a real, mature, MIT-licensed FastAPI research app (port 5000,
  per-user SQLCipher DBs, FAISS + embeddings, 25 search engines,
  `langgraph-agent` strategy) with an official multi-arch Docker image
  `localdeepresearch/local-deep-research:2.1.1` (~1.0 GiB, amd64+arm64)
  and **no official Helm chart** — Docker Compose / `docker run` / pip /
  Unraid only.
- Its MCP server exists and is good — 8 tools, `quick_research` /
  `detailed_research` / `generate_report` / `analyze_documents` /
  `search` + 3 discovery tools — but it is **STDIO-only by upstream
  tripwire** (`mcp.run(transport="stdio")`, no network listener, no
  auth) and the **official Docker image does not include the MCP extras**
  (`pip install "local-deep-research[mcp]"` is a separate install). An
  hivetools entry pointing at the stock image therefore cannot work.
- The viable shape in this repo is a **thin custom `containers/` image**
  (official `2.1.1` base + `[mcp]` extras, `ENTRYPOINT ["ldr-mcp"]`)
  wired as a **ToolHive `transport: stdio` hivetools entry on dev** —
  the same proxy pattern that already serves `forgejo` / `wekan` — with
  `LDR_*` env locking it to the public ai-router front
  (`openai_endpoint`) and the in-cluster `dev-searxng`. The web UI is a
  separate, deferrable chart.
- Embeddings and the vector store need no new infrastructure: FAISS is
  in-process, and the `sentence_transformers` provider is bundled; the
  ai-router `Embedding` group (`qwen3-embedding-4b`) is a plausible
  remote alternative through `embeddings.openai.base_url`, but that path
  is **unproven** in this round and must be a verification leg, not an
  assumption.
- **Do not ship a chart-first or stock-image hivetools entry.** The
  chunk scope is: custom MCP image → hivetools stdio entry + client
  config → live `detailed_research` call through
  `mcp.dev.scifi.farm`. Web UI, document collections, OIDC, and
  premium search keys stay follow-ups.

### 1. Architecture and runtime requirements

LDR is a Python 3.12–3.14 (`pyproject.toml`: `requires-python =
">=3.12,<3.15"`) FastAPI app (`docs/architecture.md`): browser on
`localhost:5000` → REST API + WebSocket → strategy selector → question
generator → search executor → report synthesizer, backed by a
SQLCipher (AES-256, per-user, key derived from the user's password)
database, a FAISS vector store, and file storage. The research engine
ships 5 strategies and 25 search-engine implementations; the
recommended default is `langgraph-agent`, where the LLM picks engines
per sub-question (arXiv, PubMed, Semantic Scholar, SearXNG, Wikipedia,
GitHub, …). The knowledge loop is Research → Download → Library →
Index & Embed → Search Your Docs, with collections indexed by FAISS
(`docs/architecture.md`, Knowledge Loop).

The official image is built by a multi-stage `Dockerfile` from
`python:3.14.11-slim@sha256:4f5e968…` (digest-pinned, interpreter
version asserted at build), installs the package with PDM
(`pdm install --prod --no-editable` — note: **no MCP group**), builds
the Vite frontend, and runs as non-root `ldruser` (UID 1000) after a
brief root entrypoint phase that fixes `/data` ownership and drops via
`setpriv`. It declares `EXPOSE 5000`, `VOLUME /data` and
`/app/.config/local_deep_research`, `LDR_DATA_DIR=/data` by default,
and a `HEALTHCHECK` probing `GET http://localhost:5000/api/v1/health`
(interval 30s, timeout 10s, start-period 60s, retries 3). The bundled
`docker-compose.yml` ships `cap_drop: ALL`, `no-new-privileges`, and
digest-pinned Ollama/SearXNG companions — but **no resource limits**,
deliberately: "Resource needs vary by deployment … Deployers should
use docker-compose.override.yml". The FAQ's numbers (8 GiB RAM minimum,
16 GiB recommended; 100 MB for LDR, 5–15 GiB per Ollama model) describe
the *Ollama-bundled stack*, not the LDR process alone; no upstream
source states an LDR-only CPU/memory budget, so the chunk must tune
resources at smoke, exactly as `gptr-mcp` does ("Research workload:
tune at smoke", `services/dev/prod/values.yaml:695`).

Release state at research time (GitHub API, 2026-12-25): `v2.1.1`
2026-12-24, `v2.1.0` 2026-12-20, `v2.0.8` 2026-12-17 — a release every
few days. Docker Hub `2.1.1`, `2.1` and `latest` were pushed together
on 2026-12-24 (`sha256:baed001d…` manifest); per-arch images are
`amd64` 1,005,433,806 bytes and `arm64` 939,610,229 bytes. The repo
has 9,892 stars, 1,069 forks, 2,552 open issues, MIT licence
(GitHub API `license.key = mit`; PyPI `local-deep-research 2.1.1`,
MIT, uploaded 2026-12-24T19:04:31Z). The `2.0.0` release (7 November
2026) rebuilt the web layer on FastAPI with breaking changes for
reverse proxies and API clients, and the README upgrade guide warns
that pre-2.0 databases cannot roll back to `v1.10.7` after upgrade —
churn is real, and pinning is load-bearing. Images are Cosign-signed
(keyless OIDC), with SLSA provenance and SPDX SBOMs (`README.md`,
Security; Docker Hub `.sig`/`.att` tags for `2.1.1`).

### 2. Deployment shape on the dev cluster

There is **no upstream Helm chart** (search of upstream docs and
`docs/deployment/` — reverse-proxy, Unraid, upgrading only — found
none). The supported shapes are Docker Compose (bundles LDR + Ollama
+ SearXNG), individual `docker run`, `pip install
local-deep-research`, and Unraid. On this repo's dev cluster the
bundled companions are redundant: dev already runs `charts/searxng`
(`services/dev/prod/values.yaml:109-111`, `dev-searxng`, port 8080)
and the `gpu` cluster runs LiteLLM/ai-router and llama-swap, which
`gptr-mcp` on dev already reaches over the public front. Do **not**
bundle Ollama or a second SearXNG.

**LLM backend — yes, the local front fits, via `openai_endpoint`.**
LDR's `llm.openai_endpoint` provider is an OpenAI-compatible endpoint
(`LDR_LLM_PROVIDER=openai_endpoint`,
`LDR_LLM_OPENAI_ENDPOINT_URL`, `LDR_LLM_OPENAI_ENDPOINT_API_KEY`,
`LDR_LLM_MODEL`; `docs/env_configuration.md`, `docs/CONFIGURATION.md`
rows `llm.openai_endpoint.*`). The generic pattern in the docs is
exactly the OpenRouter case, and the same three variables take any
OpenAI-compatible URL. So the dev entry sets
`LDR_LLM_OPENAI_ENDPOINT_URL=https://ai-router.spencerslab.com/v1`
(the same literal `gptr-mcp` uses) and `LDR_LLM_MODEL=<tier alias>`
— `Medium` / `Small` / `Large` are the live tier names in
`charts/litellm/values.yaml` and `gptr-mcp`'s `FAST_LLM` /
`SMART_LLM` env. Two cautions, both verification legs not assumptions:
(1) LDR's env key is sent only to the env-pinned URL origin
(`llm.openai_endpoint.api_key` row) — pin the URL in env, and the key
must be a server-side virtual key (the `gpt-researcher-llm-key`
ExternalSecret pattern, `services/dev/prod/values.yaml:745-751`), never
a client-side key; whether a fresh per-caller virtual key must be
minted is an owner leg (D-P48 class). (2) `langgraph-agent` needs a
model that supports tool calling (`docs/mcp-server.md`,
Strategies); if the chosen tier does not, fall back to
`LDR_SEARCH_SEARCH_STRATEGY=source-based` (recommended for context
windows below 16,000 tokens and non-tool-calling models) — and prove
which one the tier actually supports in the live leg. The other
backends are not needed here: `ollama` (native API, default
`http://localhost:11434`), `lmstudio` and `llamacpp` all assume a
local process; LDR also speaks Anthropic-compatible
(`/v1/messages`) and OpenAI/Anthropic/Gemini/OpenRouter directly, none
of which this run needs.

**Search backend — dev SearXNG, env-locked.** The SearXNG engine's
instance URL is `LDR_SEARCH_ENGINE_WEB_SEARXNG_DEFAULT_PARAMS_INSTANCE_URL`.
Since v1.10.3 a private/loopback URL is refused unless the operator
approves it — env-locking the URL itself is one of the three approved
routes, and it locks the setting read-only in the UI
(`docs/mcp-server.md` / `docs/search-engines.md` / README quick
start). Set it to `http://dev-searxng.default.svc.cluster.local:8080`
— the identical in-cluster literal `gptr-mcp` uses for `SEARX_URL`
(`services/dev/prod/values.yaml:731-732`). All other engines are
keyless (arXiv, PubMed, Semantic Scholar, Wikipedia, GitHub,
OpenAlex, …); premium keys (`LDR_TAVILY_API_KEY`, Brave, SerpAPI,
Guardian, NASA ADS) are optional and stay a follow-up.

**Embeddings / vector store — nothing to deploy.** The vector store
is FAISS (`faiss-cpu~=1.13.0` in `pyproject.toml`), in-process; no
external vector DB. Embedding providers are `sentence_transformers`
(bundled, CPU, downloads HF model artifacts into
`HF_HUB_CACHE=/data/cache/huggingface/hub` per the Dockerfile),
`ollama`, and `openai` (`docs/CONFIGURATION.md` `embeddings.*` rows;
issue #3883 records the provider set as
`{"sentence_transformers", "ollama", "openai"}`). The `openai`
provider takes `LDR_EMBEDDINGS_OPENAI_BASE_URL` +
`LDR_EMBEDDINGS_OPENAI_MODEL` (default `text-embedding-3-small`;
docs examples use a local LM Studio / vLLM URL and a placeholder key
for keyless servers) and leaves the chat LLM provider untouched. This
repo already exposes `Embedding` (order 1, `qwen3-embedding-4b` on
`gpu-radiance-swift-tp1`) and bare `qwen3-embedding-0.6b`
(`charts/litellm/values.yaml:743-750, 681-686`), so
`LDR_EMBEDDINGS_OPENAI_BASE_URL=https://ai-router.spencerslab.com/v1`
+ `LDR_EMBEDDINGS_OPENAI_MODEL=Embedding` is a plausible shape — but
whether LiteLLM serves `/v1/embeddings` through the public front with
the right auth is **not evidenced in this round** (no probe was run).
Ship the chunk on the bundled `sentence_transformers` default and
prove the ai-router embedding path in verification before relying on
it; `analyze_documents` / collections are the only tools that need
embeddings at all.

**Ports, persistence, health.** Web UI only: container port 5000,
`GET /api/v1/health` (Dockerfile `HEALTHCHECK`; app binds
`LDR_WEB_HOST=0.0.0.0`, `LDR_WEB_PORT=5000` in Docker). Persistence
for the *web* shape is one PVC at `/data` (encrypted per-user DBs,
research outputs, cache, logs, HF cache). The MCP path is different:
`@no_db_settings` prevents database-settings access from MCP calls
(`docs/mcp-server.md`, Security Model) and settings come from the
`LDR_*` environment, so a pure research MCP deployment needs no user
account, no SQLCipher database and no PVC — only a writable scratch
directory if `sentence_transformers` must download its model. That
distinction is what makes the MCP chunk separable from the web chart.

### 3. MCP surface

LDR ships an MCP server, `ldr-mcp` (`pyproject.toml`:
`ldr-mcp = "local_deep_research.mcp:run_server"`, FastMCP). It exposes
**8 tools** (`docs/mcp-server.md`):

| Tool | Duration | LLM cost |
|---|---|---|
| `quick_research` | 1–5 min | Yes |
| `detailed_research` | 5–15 min | Yes |
| `generate_report` | 10–30 min | Yes |
| `analyze_documents` | 30 s–2 min | Yes |
| `search` | 5–30 s | None |
| `list_search_engines` | instant | None |
| `list_strategies` | instant | None |
| `get_configuration` | instant | None |

`quick_research` / `detailed_research` take `query` (max 10,000
chars), optional `search_engine`, `strategy` (default
`langgraph-agent`), `iterations` (1–10 / 1–20) and
`questions_per_iteration` (1–10), and return `status`, `summary`,
`findings`, `sources` (with `primary_source_class`), `iterations`,
`formatted_findings`. `generate_report` takes `searches_per_section`
(1–10, default 2) and uses the server's `search.search_strategy`
setting. `search` is snippets-only, raw results, no LLM — the
monitoring/subscription shape. `get_configuration` deliberately
excludes API keys.

Transport is **STDIO only, hard-enforced**: `mcp.run(transport="stdio")`
in `src/local_deep_research/mcp/server.py`, pinned by
`tests/security/test_mcp_stdio_only_tripwire.py` (fails if any other
transport or any network-listener machinery appears), with no
authentication or rate limiting by design. The docs state plainly:
"STDIO transport … must run on the host machine, not inside a Docker
container … The Docker image does not include MCP extras, and adding
them would not help — the STDIO transport cannot bridge the container
boundary to reach Claude Desktop." And installation is
`pip install "local-deep-research[mcp]"` — `mcp[cli]~=1.2` + PyJWT
(`pyproject.toml` `[project.optional-dependencies] mcp`); the
production Dockerfile's `pdm install --prod` does not include it
(CI installs it separately: `pdm install --dev --no-editable -G mcp`
in `.github/workflows/mcp-tests.yml`).

That upstream statement is written against Claude Desktop as the
parent process. It does **not** settle this repo's case: ToolHive's
stdio transport already wraps MCP processes behind an HTTP proxy for
other servers (`forgejo`, `wekan`, `services/infra/prod/values.yaml:350`
— "stdio: the ToolHive proxy carries the MCP session … the proxy
serves 8080"), and the generic template renders `transport` verbatim
(`charts/hivetools/templates/generic-mcpserver.yaml:15`). What
upstream's statement *does* settle is the image: no `[mcp]` extras
means no `ldr-mcp` binary to run, whatever the transport. A wrapper
is therefore needed only in the narrow sense of **building the image
with the extras** — not a protocol bridge. Writing a second
FastMCP wrapper over the authenticated HTTP API (`POST
/api/v1/quick_summary`, CSRF + session cookie + per-user DB, per
`docs/api-quickstart.md`) would re-implement what `ldr-mcp` already
does; that is the fallback if ToolHive stdio cannot host a
single-process, 1–30-minute research tool, not the first move.

### 4. Wiring into SpencersLab patterns

Decision, in order of fit:

1. **Custom `containers/` image + hivetools stdio entry on dev —
   recommended.** `containers/local-deep-research-mcp/Dockerfile`
   pinned to upstream `2.1.1` (ARG pin + renovate `github-tags`
   comment, the `brother-ptouch-automation` idiom in
   `cicd-container-creation`), building the `[mcp]` extra and
   `ENTRYPOINT ["ldr-mcp"]` (prefer `FROM
   localdeepresearch/local-deep-research:2.1.1` + installing the
   extras into the image's `/install/.venv` if that proves clean;
   otherwise mirror the upstream multi-stage build with the MCP
   group added — prove which in C01, do not assert it). Published by
   the forge `build-containers.yaml` lane as
   `<instance-host>/curatedforest/local-deep-research-mcp`
   (`:main` + `Always` until the first calendar build, then pin
   `:yy.mm.N` — the brand-new-container pattern in
   `skills/cicd-helm-chart-creation/references/mcp-servers.md`).
   The hivetools entry goes in `services/dev/prod/values.yaml` under
   `hivetools.mcp`, next to `gptr-mcp`: `transport: stdio` (no
   `mcpPort` — the proxy serves 8080), `env:` with the `LDR_*` locks
   from §2, `secrets:` reusing the `gpt-researcher-llm-key` seat
   (`targetEnvName: LDR_LLM_OPENAI_ENDPOINT_API_KEY`, subject to the
   virtual-key owner leg above), `resources` starting at the
   `gptr-mcp` shape (limits 1 CPU / 2 Gi, requests 250 m / 1 Gi,
   tuned at smoke), and a `podTemplateSpec` `mcp` container with the
   repo's drop-ALL security context — **but** the run-as user must be
   proven: the stock image drops to `ldruser` (UID 1000) via its
   entrypoint, while this repo's hivetools pattern uses 65532; a
   direct `ldr-mcp` entrypoint has no root phase, so 65532 is
   plausible but unverified. No ApplicationSet, no
   `ingress.subdomains`, no custom-values entry in this run (unless a
   new secret is minted — hivetools owns the
   `mcp.dev.scifi.farm/<name>` route; `noIngress`/`oidc` stay at the
   fleet's current posture — OIDC disabled 2026-09, same as
   `gptr-mcp`).
2. **Standalone `charts/local-deep-research` (official image) — a
   follow-up, not this run.** A bjw-s app-template chart is the right
   shape for the human web UI (port 5000, `/api/v1/health` probes,
   PVC at `/data`, `LDR_WEB_HOST/LDR_WEB_PORT/LDR_DATA_DIR` env,
   proxy entry, `charts:` ApplicationSet entry) and it needs no
   custom image. But it delivers no MCP, and shipping it first would
   block the research-agent value behind a web-UI chunk. Keep it as
   its own later chunk, reusing the same `2.1.1` pin.
3. **Stock-image hivetools entry — rejected.** `transport:
   streamable-http` or `stdio` against
   `localdeepresearch/local-deep-research:2.1.1` runs `ldr-web`, not
   `ldr-mcp`; there is no MCP binary or SDK in the image.
4. **Host-local `pip install` stdio on the client machine —
   rejected for this repo.** Upstream's documented shape assumes a
   Claude Desktop parent on the same host. This repo's clients are
   OpenCode sessions in Coder workspaces talking to remote
   `mcp.<cluster>` hosts; a local `ldr-mcp` process would need the
   full Python 3.12+ stack on every workspace. The hivetools stdio
   proxy exists precisely to avoid that.

Client config: one remote entry in `.opencode/opencode.jsonc`,
mirroring `dev-gptr-mcp` exactly (`type: remote`, URL
`https://mcp.dev.scifi.farm/local-deep-research/mcp`,
`disabled: false`, no `oauth`/`headers` keys — the key rides
server-side). Note the tension to verify at smoke: `gptr-mcp`'s
comment claims the dev-searxng no-`oauth` shape, while the
wuulf-budget entries carry an explicit `oauth: false` because
OpenCode v2 arms OAuth by default on remote servers. Copy
`gptr-mcp`, then check `/mcps` / `mcp list` for a sticky
`needs_auth` badge and add `oauth: false` if one appears. Name it
`dev-local-deep-research` (dev-cluster prefix, like
`dev-gptr-mcp` / `dev-searxng`), not a generic `local-deep-research`.

### 5. Risks, unknowns, and what stays a follow-up

**Maturity / churn.** Very active and very young (created
2025-02-09; `v2.1.1` one day before this round; 2,552 open issues).
The `2.0` FastAPI rebuild broke reverse-proxy and API clients and
made pre-2.0 DB upgrades irreversible; pin `2.1.1` and treat every
bump as a reviewed Renovate PR, never `latest`. The FAQ is stale in
places (Python "3.10 or newer" vs `pyproject` `>=3.12,<3.15` and
the Docker base 3.14.11) — trust `pyproject.toml` / `Dockerfile`,
not the FAQ.

**Local-model viability.** The headline claim (~95% SimpleQA,
Qwen3.6-27B on a single RTX 3090, `langgraph-agent` + Serper cloud
search) is upstream's own benchmark, on small samples with
LLM-grader noise and contamination risk — do not carry it into this
repo's claims. What matters here is narrower and testable: does the
ai-router tier the chunk picks support tool calling and a context
window large enough for `langgraph-agent` (upstream recommends
`source-based` below 16,000 tokens)? And is egress acceptable? LDR
judges locality by provider/endpoint address, not by where the model
actually runs (`README.md`, Security): an ai-router endpoint that
relays to hosted models would not be detected as remote, and a
local SearXNG still forwards queries to internet upstreams. The
chunk's egress scope must be set deliberately (Adaptive/Public
only), not assumed air-gapped. On CPU-only nodes, AVX is required
(x86-64 Sandy Bridge / Bulldozer or newer; `faiss-cpu` wheels
`SIGILL` without AVX2 in older pins) — the dev cluster presumably
qualifies, but it is unverified.

**Concurrency / shape unknowns.** STDIO is single-connection by
design (one session at a time, per `mcp-servers.md`); research tools
take 1–30 minutes, so one long call blocks other sessions through
the ToolHive proxy. The MCP server has no auth and no rate limit;
the fleet currently runs unauthenticated at the MCP layer with
OIDC disabled, so this entry inherits that posture — it is not a
reason to block the chunk, but OIDC re-enablement is a fleet-wide
owner decision, not this chunk's. Whether the ToolHive operator
gives the stdio pod a writable `/data` (and whether `volumes` /
`podTemplateSpec` volumes suffice for an `emptyDir` scratch dir)
is unverified — prove it in C01/C02, defaulting to stateless.

**Follow-ups, explicitly out of this run:** the web-UI chart; document
collections / `analyze_documents` with a real corpus and the
ai-router embedding path; premium search keys (Tavily/Brave/SerpAPI);
per-caller virtual-key minting for the ai-router key; OIDC; GPU
scheduling for the MCP pod (upstream GPU support is Ollama-only
and irrelevant here); and any `deep_research`-style stateful report
retrieval (gptr-mcp's `research_id` model does not apply — LDR's
MCP tools return results synchronously).

### Implications for the plan

- **Recommended integration shape:** `containers/local-deep-research-mcp`
  (upstream `2.1.1` + `[mcp]`, `ENTRYPOINT ["ldr-mcp"]`) → hivetools
  `transport: stdio` entry in `services/dev/prod/values.yaml`,
  env-locked to `openai_endpoint` at
  `https://ai-router.spencerslab.com/v1` and
  `http://dev-searxng.default.svc.cluster.local:8080`, key via
  `secrets[]` → one remote client entry in
  `.opencode/opencode.jsonc`. No chart, no ApplicationSet, no
  custom-values entry in this run (unless a new secret is minted).
- **Chunk scope:** C01 custom MCP image (build + CI lane);
  C02 hivetools entry + client config + `helm lint`/`helm template`
  hivetools render + tests; C03 live verification. The web UI is a
  separate follow-up chunk.
- **Verification leg (live):** after ArgoCD sync, call through
  `https://mcp.dev.scifi.farm/local-deep-research/mcp` — `tools/list`
  shows exactly the 8 tools; `list_search_engines` includes
  `searxng`; `get_configuration` shows provider `openai_endpoint`
  and the pinned model with no keys exposed; `search(engine="searxng")`
  returns raw results in 5–30 s; then a real `detailed_research`
  call (the LDR analogue of a `deep_research` call — LDR has no
  tool named `deep_research`) returns `status: success` with
  summary, findings and cited sources in 5–15 min, and a
  `quick_research` call confirms the 1–5 min path. Record the
  strategy actually used, the tier model, timing, and whether
  `langgraph-agent` or `source-based` was needed. If the live leg
  fails on tool calling, that is a model-choice finding for the
  plan, not a reason to widen the chunk.
- **Stay a follow-up:** web-UI chart, collections/embeddings,
  premium keys, virtual-key minting, OIDC, and any FastMCP wrapper
  (only if the ToolHive stdio path proves unworkable).

### Open questions

1. Does the chosen ai-router tier (`Medium`/`Small`) support tool
   calling and a ≥16k context window for `langgraph-agent`, or must
   the entry pin `source-based`? (Live leg, C03.)
2. Does LiteLLM serve `/v1/embeddings` for the `Embedding` group
   through the public ai-router front with a virtual key? (If not,
   stay on bundled `sentence_transformers`; collections stay a
   follow-up either way.)
3. Can the custom image run as UID 65532 with a direct `ldr-mcp`
   entrypoint, or must the hivetools entry keep the image's
   `ldruser` (1000) posture? (C01/C02.)
4. Does the ToolHive stdio proxy tolerate a 1–30-minute single
   session and concurrent clients, or does one long research call
   block the server for others? (C03, and a capacity note if so.)
5. Is a fresh per-caller ai-router virtual key to be minted for LDR,
   or is reusing the `gpt-researcher-llm-key` ExternalSecret seat
   acceptable? (Owner leg; blocks C02's `secrets:` block only.)

### Sources

- Upstream README (main, read 2026-12-25): https://github.com/LearningCircuit/local-deep-research — architecture claim, Quick Start, MCP tool table, security/egress, licence, benchmarks, upgrade warning.
- Upstream docs/mcp-server.md: https://github.com/LearningCircuit/local-deep-research/blob/main/docs/mcp-server.md — STDIO-only, 8 tools, env vars, Docker deployment statement.
- Upstream docs/installation.md: https://github.com/LearningCircuit/local-deep-research/blob/main/docs/installation.md — Docker Compose / docker run / pip shapes, SearXNG private-URL approval.
- Upstream docker-compose.yml: https://github.com/LearningCircuit/local-deep-research/blob/main/docker-compose.yml — port 5000, `LDR_DATA_DIR=/data`, cap_drop, digest-pinned companions, no resource limits.
- Upstream Dockerfile: https://github.com/LearningCircuit/local-deep-research/blob/main/Dockerfile — python:3.14.11-slim digest pin, `pdm install --prod`, `ldruser` UID 1000, `EXPOSE 5000`, `/api/v1/health` HEALTHCHECK, `VOLUME /data`.
- Upstream pyproject.toml: https://github.com/LearningCircuit/local-deep-research/blob/main/pyproject.toml — `requires-python >=3.12,<3.15`, `[mcp]` extra (`mcp[cli]~=1.2`, PyJWT), `ldr-mcp` entry point, `faiss-cpu`, `sentence-transformers`.
- Upstream docs/architecture.md: https://github.com/LearningCircuit/local-deep-research/blob/main/docs/architecture.md — FastAPI/SQLCipher/FAISS architecture, knowledge loop, strategy/engine counts.
- Upstream docs/env_configuration.md: https://github.com/LearningCircuit/local-deep-research/blob/main/docs/env_configuration.md — `LDR_*` env-lock semantics, `openai_endpoint` generic pattern, key-origin rule.
- Upstream docs/CONFIGURATION.md (generated): https://github.com/LearningCircuit/local-deep-research/blob/main/docs/CONFIGURATION.md — `llm.openai_endpoint.*`, `embeddings.*` (provider set, `embeddings.openai.base_url/model`, `web.host/port` defaults).
- Upstream docs/search-engines.md: https://github.com/LearningCircuit/local-deep-research/blob/main/docs/search-engines.md — engine catalogue, SearXNG private-URL approval, premium keys, `langgraph-agent` tool-calling requirement.
- Upstream docs/api-quickstart.md: https://github.com/LearningCircuit/local-deep-research/blob/main/docs/api-quickstart.md — authenticated HTTP API (CSRF/session), `/api/v1/quick_summary` shape.
- Upstream docs/faq.md: https://github.com/LearningCircuit/local-deep-research/blob/main/docs/faq.md — system requirements (stale Python floor; Ollama-stack numbers).
- Upstream src/local_deep_research/mcp/server.py and tests/security/test_mcp_stdio_only_tripwire.py: https://github.com/LearningCircuit/local-deep-research/tree/main/src/local_deep_research/mcp — `mcp.run(transport="stdio")`, tripwire test, 8-tool list.
- Upstream .github/workflows/mcp-tests.yml: https://github.com/LearningCircuit/local-deep-research/blob/main/.github/workflows/mcp-tests.yml — CI installs MCP separately (`pdm install --dev --no-editable -G mcp`).
- GitHub API releases / repo metadata (queried 2026-12-25): https://api.github.com/repos/LearningCircuit/local-deep-research/releases — `v2.1.1` 2026-12-24, MIT, 9,892 stars / 1,069 forks / 2,552 open issues, created 2025-02-09.
- Docker Hub API (queried 2026-12-25): https://hub.docker.com/v2/repositories/localdeepresearch/local-deep-research/tags/2.1.1 — amd64 1,005,433,806 B / arm64 939,610,229 B, pushed 2026-12-24.
- PyPI: https://pypi.org/project/local-deep-research/ — version 2.1.1, MIT, `requires-python <3.15,>=3.12`, uploaded 2026-12-24.
- This repo: `skills/cicd-helm-chart-creation/references/mcp-servers.md` — hivetools entry fields, stdio transport, brand-new-container `:main` pattern, validation.
- This repo: `services/dev/prod/values.yaml` — `hivetools.mcp.gptr-mcp` (ai-router literal, `dev-searxng` literal, resources, `secrets[]` seat) and `charts/hivetools/templates/generic-mcpserver.yaml` (transport rendered verbatim).
- This repo: `.opencode/opencode.jsonc` — `dev-gptr-mcp` remote entry shape; `charts/litellm/values.yaml` — tier aliases `Small/Medium/Large` and the `Embedding` group (`qwen3-embedding-4b`).
