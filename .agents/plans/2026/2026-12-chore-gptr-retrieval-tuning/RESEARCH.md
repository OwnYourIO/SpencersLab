# RESEARCH — AD-484 gptr-mcp retrieval tuning

## Leg 3 — Can the CURATE_SOURCES curator run on the SMALL tier? (research round, 2026-12-23)

### TL;DR

- **NOT curator-only.** In gpt-researcher 0.17.0 there is no `CURATOR_LLM`, `CURATOR_MODEL`, `CURATOR_LLM_PROVIDER`, or any other curator-specific env var; the curator calls `create_chat_completion(model=self.researcher.cfg.smart_llm_model, llm_provider=self.researcher.cfg.smart_llm_provider)` — i.e. it binds to **`SMART_LLM`** (provider:model split by `Config.parse_llm`).
- The only env levers that move the curator are the global ones: `SMART_LLM` (or the deprecated `SMART_LLM_MODEL` model-only override). Either moves **every** SMART consumer (subtopics, report generation, agent creation, chat, multi-agent utils), not the curator alone.
- Today `SMART_LLM=openai:swift-qwen4-35b-tp2` (`services/dev/prod/values.yaml:709-710`); the router's `Small` alias is `hosted_vllm/swift-qwen4-35b-tp1` (`charts/litellm/values.yaml:388-391`), so pinning the curator to SMALL is achievable only by re-pointing the whole `SMART_LLM` (e.g. `openai:Small`) — an owner ruling on blast radius, not a curator-only knob.
- `CURATE_SOURCES=true` (default `False`) gates a post-retrieval LLM ranking pass in `skills/researcher.py`; on any LLM/parse failure it falls back to returning the uncurated `source_data`.

### 1. What env var(s) does the curator read? Code path traced at 0.17.0

Method note: upstream GitHub tags are `v3.x` (latest `v3.8.1`); there is **no `v0.17.0` git tag**. PyPI `gpt-researcher==0.17.0` was uploaded 2026-11-09 (PyPI JSON). The last commit touching `gpt_researcher/skills/curator.py` before that upload is `e3016adf` (2026-09-26, "carry over the remaining fixes from #2140 and #2121"), and the curator code at `e3016adf` was read directly via raw.githubusercontent.com. The current `master` curator still uses `smart_llm_model`/`smart_llm_provider` identically (only a later 2026-12-06 commit, `6746773a`, adds ranked-result limit enforcement — not in 0.17.0).

`gpt_researcher/skills/curator.py` (`SourceCurator.curate_sources`, at `e3016adf`):

```python
response = await create_chat_completion(
    model=self.researcher.cfg.smart_llm_model,
    messages=[...],
    temperature=0.2,
    max_tokens=8000,
    llm_provider=self.researcher.cfg.smart_llm_provider,
    ...
)
```

No `os.getenv` anywhere in the file; no curator-specific attribute. The binding is set once in `gpt_researcher/config/config.py`:

```python
self.fast_llm_provider, self.fast_llm_model = self.parse_llm(self.fast_llm)
self.smart_llm_provider, self.smart_llm_model = self.parse_llm(self.smart_llm)
self.strategic_llm_provider, self.strategic_llm_model = self.parse_llm(self.strategic_llm)
```

`Config._set_attributes` overlays `os.getenv(<KEY>)` onto `DEFAULT_CONFIG` for every key in `BaseConfig`, whose LLM keys are exactly `FAST_LLM`, `SMART_LLM`, `STRATEGIC_LLM` (plus `CURATE_SOURCES: bool`, default `False` in `variables/default.py`). `parse_llm` splits `provider:model` and asserts the provider is in `_SUPPORTED_PROVIDERS` (`openai` is one; `utils/llm.py` reads `OPENAI_BASE_URL` for the `openai` provider — already set in values.yaml).

The only other lever is the deprecated override in `Config._handle_deprecated_attributes`: `SMART_LLM_MODEL` replaces `smart_llm_model` only (provider still comes from `SMART_LLM`'s parse), and `LLM_PROVIDER` (deprecated) rewrites both fast and smart providers. Both emit `FutureWarning`s and are documented as "will be removed soon. Use FAST_LLM and SMART_LLM instead."

Repo-wide `grep -r CURATOR_LLM|CURATOR_MODEL` finds nothing; the upstream tree at `e3016adf` has no `CURATOR_*` config key.

### 2. What STRATEGIC_LLM / SMART_LLM / FAST_LLM name today, and what SMALL points at

From `services/dev/prod/values.yaml:707-712` (verified on this branch):

| Key | Value | Router/backend |
|---|---|---|
| `FAST_LLM` | `openai:qwen3.8-flash-next-tp1` | flash TP1 lane (`lane:flash-tp1-524k`) |
| `SMART_LLM` | `openai:swift-qwen4-35b-tp2` | swift TP2 lane |
| `STRATEGIC_LLM` | `openai:swift-qwen4-35b-tp2` | same as SMART (per card comment) |

`charts/litellm/values.yaml:388-391` (AD-441 tier surface, 2026-12-22): `model_name: Small` → `hosted_vllm/swift-qwen4-35b-tp1` at `gpu-radiance-swift-tp1`. So **SMALL ≠ FAST_LLM today**: FAST_LLM is the flash-TP1 served id, while `Small` is the swift-TP1 alias. A "SMALL tier" pin for the curator therefore means `openai:Small` (the LiteLLM alias, resolved through the already-configured `OPENAI_BASE_URL=https://ai-router.spencerslab.com/v1`), not the current `FAST_LLM` value.

### 3. Verdict — owner ruling needed, no curator-only pin

**NOT (curator-only).** A `values.yaml` edit that would put the curator on SMALL is:

```yaml
- name: SMART_LLM
  value: "openai:Small"
```

plus `- name: CURATE_SOURCES / value: "true"`. But that re-points **all** SMART consumers — at `e3016adf`, `smart_llm_model`/`smart_llm_provider` are referenced in `skills/curator.py`, `utils/llm.py` (`construct_subtopics`), `actions/query_processing.py`, `actions/report_generation.py`, `actions/agent_creator.py`, `backend/chat/chat.py`, `agent.py`, and `multi_agents/agents/utils/llms.py`. There is no env-level way to pin the curator while leaving subtopic/report generation on `swift-qwen4-35b-tp2`; that would require patching the container (forking `curator.py` / the installed wheel), which is out of scope for an env-only tuning card.

The deprecated `SMART_LLM_MODEL=Small` alternative has the identical blast radius and is worse (warning, removal-bound, provider still parsed from `SMART_LLM`).

### 4. Side facts

- **What `CURATE_SOURCES=true` does (0.17.0):** after retrieval, `gpt_researcher/skills/researcher.py` runs `if self.researcher.cfg.curate_sources: curated = await self.researcher.source_curator.curate_sources(research_data)`; the curator prompts the LLM (via `PromptFamily.curate_sources`) to rank sources by relevance/credibility and return JSON; the result is normalized to `"Title: …\nContent: …\nSource: …"` blocks and replaces `researcher.context`. On exception, `curate_sources` returns the original uncurated `source_data` (silent degrade).
- **Known 0.17.0-era quirks:** issue #1953 / PR #1954 — fenced/markdown LLM output used to crash `json.loads` and silently drop curation; the pre-0.17.0 `e3016adf` curator already uses `parse_json_markdown` + `json_repair`, so that quirk is fixed in 0.17.0. PR #1777 normalized the `curate_sources()` return type before assignment to `researcher.context` (also pre-0.17.0). PR #2121 ("curator leak") landed in the same pre-release sweep. The 2026-12-06 `master`-only fix (`6746773a`, enforce the source limit on ranked results) is **not** in 0.17.0, so a ranked result list can exceed `max_results` in this pin.
- **FAST_LLM / sub-query note (corroborates prior finding):** `construct_subtopics` in `utils/llm.py` uses `config.smart_llm_model`, not FAST or STRATEGIC; FAST_LLM is used for image generation only in this codebase shape.

### Sources

- https://raw.githubusercontent.com/assafelovic/gpt-researcher/e3016adf/gpt_researcher/skills/curator.py (curator binding)
- https://raw.githubusercontent.com/assafelovic/gpt-researcher/e3016adf/gpt_researcher/config/config.py (`_set_llm_attributes`, `parse_llm`, deprecated overrides)
- https://raw.githubusercontent.com/assafelovic/gpt-researcher/e3016adf/gpt_researcher/config/variables/base.py + `variables/default.py` (key roster, `CURATE_SOURCES` default False)
- https://raw.githubusercontent.com/assafelovic/gpt-researcher/e3016adf/gpt_researcher/skills/researcher.py (CURATE_SOURCES gate)
- https://pypi.org/pypi/gpt-researcher/0.17.0/json (upload 2026-11-09)
- https://github.com/assafelovic/gpt-researcher/issues/1953 and /pull/1954 (fenced-JSON quirk), /pull/1777 (return-type normalization), /pull/2121 (curator leak)
- Repo-local: `services/dev/prod/values.yaml:694-722`, `charts/litellm/values.yaml:388-391`, `containers/gptr-mcp/Dockerfile:48` (`gpt-researcher==0.17.0` pin)

## Research round: legs 1 & 4 + leg-3 fact assist (2026-12-23)

TL;DR: (1) The repo roster enables no dictionary engine and no `weight:` at all;
`use_default_settings: true` inherits upstream defaults, and the weight-100
dictionary engines upstream (`dictzone`, `mymemory translated`) are already
disabled here — so the `dictionary.cambridge.org` hit is **not** attributable
to a dedicated dictionary engine on this build (none exists in current
upstream `settings.yml`); it must come from a general web engine surfacing
the page, provable only by the `engine` field in a live JSON response.
(2) The embeddings route is LiteLLM-fronted: `EMBEDDING=openai:qwen3-embedding-0.6b`
→ ai-router (`OPENAI_BASE_URL`) → LiteLLM row → `gpu-llama-swap:8080/v1`
direct llama-swap; the 4B row is a separate radiance host and is **not** what
gptr-mcp uses. AD-401 verified only the repo-side three-way id match, and
explicitly left the live `/v1/embeddings` smoke as a post-deploy leg — so the
card's "do not enable until confirmed" gate is still open.
(3) `MAX_SEARCH_RESULTS_PER_QUERY` is client-side truncation in
gpt-researcher 0.17.0's searx retriever: the request is sent with no
result-count parameter; the loop breaks after `max_results` items.

### Ask 1 — engine attribution (leg 1)

#### a. Roster as it stands on this branch

Source: `charts/searxng/templates/secret-searxng.yaml` (read on this branch).
The file sets `use_default_settings: true` (L24) and `search.formats: [html, json]`
(L32–34). It overrides **only `disabled`**, never `weight` or `categories` —
so every enabled engine's category/weight is whatever upstream's
`settings.yml` (image `searxng/searxng:2026.10.9-f4822b3fc`,
`charts/searxng/values.yaml:20`) declares, plus module-level defaults.

Operator-enabled extras (`disabled: false`, L36–94): `bing`, `yandex`,
`yahoo`, `privacywall`, `wolframalpha`, `tineye`, `openlibrary`, `codeberg`,
`sourcehut`, `huggingface`, `ollama`, `microsoft learn`, `national
vulnerability database`, `discuss.python`, `fdroid`, `apk mirror`, `google
play apps`, `yandex images`, `imgur`, `giphy`, `privacywall images`, `1337x`,
`nyaa`, `annas archive`, `library genesis`, `btdigg`, `tokyotoshokan`,
`openrepos`, `findfiles`.

Operator-disabled (`disabled: true`, L95–144): `google cse`, `google cse
images`, `wiby`, `lingva`, `mymemory translated`, `dictzone`, `askubuntu`,
plus the IP-blocked `brave*`, `qwant*`, `google*`, `reuters`, `pinterest`.

Everything else inherits upstream defaults (docs state 80 enabled by default
of 262 in the current build: https://docs.searxng.org/user/configured_engines.html).
Upstream defaults relevant here (read from upstream `searx/settings.yml` on
master, https://raw.githubusercontent.com/searxng/searxng/master/searx/settings.yml):
`duckduckgo` enabled, `categories: [general, web]`, no weight (default 1);
`wikipedia` / `wikidata` enabled (wikidata `weight: 2`); `currency` enabled.
No `weight:` entry for any general web engine; the only explicit weights in
upstream `settings.yml` are `ddg definitions` (2, disabled), `wikidata` (2),
and the wikimedia 0.5s.

**Weight-100 dict/translate engines — the card's premise needs correction.**
Weight 100 lives in engine *modules*, not `settings.yml`: `dictzone.py`
declares `categories = ['general', 'translate']` and `weight = 100`
(https://raw.githubusercontent.com/searxng/searxng/master/searx/engines/dictzone.py),
and the generated Configured-Engines docs list `dictzone` (weight 100),
`mymemory translated` (100) and `currency` (100) as `online_dictionary` /
currency types. **Both dictionary engines are already `disabled: true` in this
repo's template** (L102–107), and `lingva` (weight 1) too. So no weight-100
dictionary engine is live on this instance today — a plan chunk that "disables
the weight-100 dict engines" would be a no-op. The residual weight-100 risk
is `currency` only, which is not a plausible junk producer for this query.

**The 2022 dictionary move — verified, but dated 2021 and in pre-fork searX.**
The upstream history shows `[enh] move dictionaries, Erowid & IMDb out of
general category` on **2021-12-28** (searX, pre-SearXNG fork), indexed at
https://git.jordan.im/searxng/log.html . The current state confirms the
outcome: dictionary engines sit in the non-tab `dictionaries` / `translate`
categories (`etymonline` `categories: [dictionaries]`, `wiktionary`
`[dictionaries, wikimedia]` in upstream `settings.yml`), and the Search API
docs note `!dictionaries` is a bang-able category group
(https://docs.searxng.org/admin/settings/settings_engines.rst). No citation
supporting a 2022 date or a "precisely because they poison common-word
queries" rationale was found in upstream history; treat the year/rationale as
card lore, the category separation as fact. The important consequence: a
plain `q=...&format=json` request (what gptr-mcp sends — see Ask 3) runs the
default `general` category, so separated dictionary engines do not fire on it.

#### b. Junk-source mapping

| Junk source | Attributed engine | Confidence |
|---|---|---|
| `dictionary.cambridge.org` (word hit on 'current') | **No dedicated Cambridge engine exists** in current upstream `settings.yml` (grep of the full file finds no `cambridge`; `cambridge_dictionary.py` does not exist on master). Must be a general web engine (`duckduckgo`, `bing`, `yandex`, `yahoo`, `privacywall`) returning the Cambridge page as an organic result. | High that it is a general engine; **uncertain which one** |
| `github.com/Feh/nocache` (C filesystem-caching lib) | A general web engine (`duckduckgo`/`bing`/`yandex`/`yahoo`/`privacywall`); not `huggingface`/`codeberg`/`sourcehut` (those index code, not github.com web pages). | High class, uncertain engine |
| `muse.ai` (Meta product page) | General web engine — same candidate set. No `muse`/`meta` engine exists in the roster. | High class, uncertain engine |
| `jezebel.com` (fanfic-trend article) | General web engine — same candidate set; not a news-category engine (`bing news`/`duckduckgo news` are not enabled in the repo template; `yahoo news` is `inactive` upstream). | High class, uncertain engine |

The `engine` field in SearXNG JSON responses is the attribution mechanism:
the Search API returns per-result engine attribution and `format=json` is
enabled in this instance's settings (docs: https://docs.searxng.org/dev/search_api.html;
repo: `secret-searxng.yaml` L32–34). **Settling experiment** (human/dev leg;
no cluster access from research sessions):

```bash
curl -sG 'http://dev-searxng.default.svc.cluster.local:8080/search' \
  --data-urlencode 'q=current stable version of bjw-s app-template' \
  --data-urlencode 'format=json' \
  | python3 -c "import json,sys; d=json.load(sys.stdin); [print(r.get('engine'), r.get('url')) for r in d.get('results',[])]"
```

Run it once from inside the dev cluster (e.g. via `kubectl run --rm` with a
curl image, or port-forward the `dev-searxng` service). The `engine` column
names the producer for each junk URL. To enumerate the *effective* roster
(including inherited defaults) rather than the repo template alone:

```bash
curl -s 'http://dev-searxng.default.svc.cluster.local:8080/config' | python3 -m json.tool
```

(expanding `engines.<name>.enabled` / `.categories` / `.weight`).

#### c. Minimal removal/disable recommendation

Do **not** start by disabling dictionaries — they are already off. The junk
is general-web noise, and a bjw-s app-template query legitimately needs the
general web engines that produced the signal. Recommended minimal set, in
order:

1. **Measure first** with the curl above; disable only the engine(s) that
   actually surface the four junk URLs on the retest query and on 2–3
   control queries (e.g. "latest stable version of <other chart>").
2. If a single engine (most likely `yandex` or `privacywall`, the least
   curated general engines in the enabled set) dominates junk, disable it —
   one flip, signal preserved via `duckduckgo` + `bing` + `yahoo`.
3. Keep `bing`, `duckduckgo`, `yahoo` as the general core; keep the
   `it`-category engines (`huggingface`, `microsoft learn`, `codeberg`,
   `sourcehut`, `national vulnerability database`) untouched — they are
   signal for Helm/chart queries, not junk.
4. The piracy/file engines (`1337x`, `nyaa`, `annas archive`, `library
   genesis`, `btdigg`, `tokyotoshokan`, `openrepos`, `findfiles`) are in
   the `files` category, not `general`, so they do not fire on a default
   gptr-mcp query; leave them out of this chunk unless the curl shows them
   (which would mean categories are being widened somewhere).

### Ask 2 — embeddings route (leg 4)

#### Is the route live, and where does `EMBEDDING=openai:...` point?

Repo-verified chain (all on this branch):

- `services/dev/prod/values.yaml` (gptr-mcp entry, per EXPLORE.md §1):
  `OPENAI_BASE_URL=https://ai-router.spencerslab.com/v1` and
  `EMBEDDING=openai:qwen3-embedding-0.6b`. So the `openai:` prefix is a
  LiteLLM provider tag; the call goes to the **ai-router LiteLLM front**,
  not directly to llama-swap.
- `charts/litellm/values.yaml:681–685`: `model_name: qwen3-embedding-0.6b`,
  `litellm_params.model: openai/qwen3-embedding-0.6b`,
  `api_base: http://gpu-llama-swap.default.svc.cluster.local:8080/v1`,
  `api_key: none` — i.e. LiteLLM proxies to the **gpu box's llama-swap**
  (service `gpu-llama-swap`, port 8080).
- `charts/llama-swap/values.yaml:317–329`: matrix var `emb06:
  qwen3-embedding-0.6b`, set `main: "(wsp) & emb06"` (whisper + embedding
  co-residency). `services/gpu/prod/values.yaml:1384` enables the
  `qwen3-embedding` family on the gpu box; `services/gpu-ai/prod/values.yaml:411`
  enables it on the gpu-ai box too, with the AD-401 C01 tuned CPU seat
  (`-ngl 0 -t 8`) — but the LiteLLM row's `api_base` stays on `gpu-llama-swap`
  (owner rulings Q1/Q2, AD-401 plan).
- The 4B fleet (`charts/litellm/values.yaml:703–707` `qwen3-embedding-4b`,
  and the `Embedding` tier group at L743–747) points at
  `gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1` (radiance, not
  llama-swap). **gptr-mcp's `EMBEDDING` names the 0.6B row, not the 4B row**
  — the 4B row is a separate, newer (AD-437 C26/C31) group and repointing
  gptr-mcp at it would be a model switch, which AD-401 ruled against
  ("DON'T SWITCH", plan goal).
- llama-swap exposes `/v1/embeddings` (llama-swap HTTP surface, per the
  `llama-swap` skill's HTTP surface table), so the LiteLLM `openai/` proxy
  shape is the right one.

**Live status: NOT proven from the repo.** Nothing in this branch proves
the pod is running, the model is loaded, or ai-router returns vectors.
EXPLORE.md §6 already flagged this as a cluster/HTTP probe, and the AD-388
Dockerfile header (per EXPLORE.md §1) records the degraded fallback: "until
the LiteLLM llama-swap route lands, the library falls back to OpenAI
embeddings against ai-router which serves none."

#### What AD-401 already verified

Branch `ad-401-feat-gptr-embedding-lane` exists locally; tip
`3972f7b4c` "AD-401 chore(coord): C05 tail verified-complete — run closed"
(also visible in this branch's log as `0ae5b50fc` plan merge). Its C01 chunk
(`.agents/plans/2026/2026-12-feat-gptr-embedding-lane/chunks/C01.md`) verified
**repo-side only**: the three-way grep match `EMBEDDING` (services/dev) ==
litellm `model_name` == llama-swap served id, the CPU-seat delta renders,
and both boxes stay enabled. The plan's Risks section states verbatim that
"Live `/v1/embeddings` smoke is post-deploy owner/deploy-watcher territory —
agent sessions cannot reach cluster-internal services; verification is
render/test/grep-green here" and names the live check as a deploy follow-up.
**AD-401 did not confirm the route is live.** Its verdict is "landed and
verified repo-side" — the card's precondition ("forbids enabling until
confirmed") is therefore still open on the live leg.

#### Exact probes that confirm "route live"

Run from a cluster-reachable vantage (deploy watcher / human with cluster
access); `readonly-dev-kubernetes` is the pod-inspection tier, and the
dev-cluster `dev-gptr-mcp` MCP must **not** be used as a probe vehicle
(AD-401 hard constraint: no research via `dev-gptr-mcp` while embeddings
are degraded).

1. **Pod/registration leg** — confirm the gpu llama-swap pod is Running
   and the model is listed (via `readonly-dev-kubernetes` or, in-cluster):
   ```bash
   curl -s http://gpu-llama-swap.default.svc.cluster.local:8080/v1/models | python3 -m json.tool
   ```
   Pass criterion: `qwen3-embedding-0.6b` present in `data[].id`.
2. **End-to-end embeddings leg** — the decisive probe, through the same
   front gptr-mcp uses (ai-router, LiteLLM, `openai/` model name):
   ```bash
   curl -s https://ai-router.spencerslab.com/v1/embeddings \
     -H "Authorization: Bearer <ai-router virtual key>" \
     -H 'Content-Type: application/json' \
     -d '{"model":"qwen3-embedding-0.6b","input":"bjw-s app-template"}' \
     | python3 -c "import json,sys; d=json.load(sys.stdin); print(len(d['data'][0]['embedding']), d['data'][0].get('index'))"
   ```
   Pass criterion: HTTP 200 with a non-empty `data[0].embedding` vector
   (expect 1024 dims for Qwen3-Embedding-0.6B — confirm from the response
   itself, do not assume). A 404/`model_not_found` means the LiteLLM row is
   not loaded; a 200 with an empty/missing `data` means the llama-swap hop
   failed. Only after this probe passes may embeddings mode be enabled.
   (The virtual key is an owner/Bitwarden secret — the probe runs
   cluster-side or via the owner's key; research sessions must not mint or
   guess one.)

### Ask 3 — `MAX_SEARCH_RESULTS_PER_QUERY` in gpt-researcher 0.17.0

Source: upstream `gpt_researcher/retrievers/searx/searx.py` at the 0.17.0
release commit `597a99e` (tag `v3.8.0`, "Release 0.17.0: 53 community fixes",
https://github.com/assafelovic/gpt-researcher/tags). The retriever's
`search(self, max_results=10)` sends only `q` and `format=json` to
SearXNG — there is **no server-side result-count parameter** (no `pageno`,
no count) — then iterates the returned `results` list and **breaks the loop
once `len(search_response) >= max_results`**, so the cap is purely
client-side truncation of an already-fetched page. `MAX_SEARCH_RESULTS_PER_QUERY`
(default 5, per the env's documented default) is the value the caller passes
as `max_results`; raising it to 15 therefore does not ask SearXNG for more
pages — it only keeps more of the first page's results. The plan's 15-value
chunk must be sized against what one SearXNG page actually returns (often
fewer than 15 usable results after the retriever drops href-less entries),
not against a server-side fetch count. (The same file caps each result's
`body` at 100 chars for scrape-classification reasons — unrelated to the
count cap, but it is why raising the count does not raise per-result text.)

### Contradictions / corrections to carry into the plan

- Card premise "settings.yml is Bitwarden-carried": false — only
  `secret_key` rides Bitwarden; engines are GitOps-managed in
  `charts/searxng/templates/secret-searxng.yaml` (EXPLORE.md §2, confirmed).
- Card premise "weight: 100 dict/translate engines poison the query": the
  weight-100 dictionary engines are already disabled in this repo; the
  2021 (not 2022) upstream move already separated `dictionaries` from
  `general`. Do not plan a disable-the-dictionaries chunk.
- Card premise "AD-401 verified the embedding lane": AD-401 verified the
  repo-side id chain only; the live `/v1/embeddings` smoke is explicitly
  still a post-deploy leg. Do not treat embeddings mode as confirmed.
- No `cambridge` engine exists in upstream `settings.yml` — the
  `dictionary.cambridge.org` hit needs the live `engine`-field curl to
  attribute; do not guess it in the plan.

### Open questions

- Which general web engine surfaces each of the four junk URLs? (Settling
  curl in Ask 1b — human/dev leg.)
- Does the ai-router `/v1/embeddings` probe return a vector for
  `qwen3-embedding-0.6b` today? (Ask 2 probe 2 — deploy-watcher/owner leg.)
- Is the pinned image `2026.10.9-f4822b3fc`'s `settings.yml` identical to
  master for the engines above? The raw fetch of that tag failed; the
  `/config` dump in Ask 1b settles it authoritatively.
