# RESEARCH.md — AD-388 gpt-researcher landing

## Round: Does upstream gpt-researcher ship an MCP server? (agent-research, 2026-12-19)

### TL;DR

- **Yes — an official first-party MCP server exists**, but **not** in the main
  `assafelovic/gpt-researcher` repo or its backend image. It is a **separate
  first-party repo, `assafelovic/gptr-mcp`** (same author, linked from the
  official docs and from a stub README in the main repo). [1][5][6]
- It is a FastMCP Python app (`fastmcp>=2.8.0`, `gpt-researcher>=0.14.0` from
  PyPI, Python 3.11+) exposing tools `deep_research`, `quick_search`,
  `write_report`, `get_research_sources`, `get_research_context`, resource
  `research://{topic}`, prompt `research_query`. [1][3]
- Transports: **stdio** (default), **SSE** (auto in Docker, `/sse` +
  `/messages/?session_id=…`), **streamable-http** — selected by env
  `MCP_TRANSPORT`; HTTP binds `0.0.0.0:8000`, `GET /health` included. [1][3]
- **No published container image** — the repo ships a build-from-source
  Dockerfile; last push 2025-11-07 (default branch `master`, MIT, 382★, 20
  open issues, no releases). Landing it means building our own image like
  `containers/gpt-researcher` does. [1][2][4]
- Research state is **in-memory** (`research_id` keyed dict); there is no
  list-reports tool — the persistence-shaped surface is the backend's REST
  `/api/reports*` (already deployed), not the MCP server. [3][7]

### Key findings

1. **What it is (ask 1).** A standalone sidecar repo, not a built-in mode.
   The main repo's `mcp-server/` directory contains only a README stub whose
   first line is "This content has been moved to a dedicated repository:
   https://github.com/assafelovic/gptr-mcp". [5] The official docs' "MCP
   Server" section (docs.gptr.dev) documents the same server and instructs
   `git clone https://github.com/assafelovic/gptr-mcp.git`. [6] The backend
   FastAPI app (`backend/server/app.py`) has **zero MCP routes** — its route
   table is `/`, `/report/{id}`, `/api/reports*` (GET/POST/PUT/DELETE),
   `/api/reports/{id}/chat`, `/api/multi_agents`, `/upload/`, `/files/`,
   `POST /api/chat`, and `WEBSOCKET /ws`. [7] Careful naming trap: the pip
   package's `gpt_researcher/mcp/` module is the **client** side — GPT
   Researcher consuming *external* MCP servers as research tools — not a
   server. [8]
2. **Shape and wiring (ask 2).** `server.py` is a single FastMCP app; env
   `MCP_TRANSPORT` (`stdio`|`sse`|`streamable-http`, default `stdio`,
   auto-upgraded to `sse` when `/.dockerenv` exists or `DOCKER_CONTAINER` is
   set) picks the transport; SSE and streamable-http bind `0.0.0.0:8000`.
   [3] Required env: `OPENAI_API_KEY` plus a retriever key (`TAVILY_API_KEY`
   by default; any GPTR-supported retriever works — our `RETRIEVER=searx` +
   `SEARX_URL` pattern should carry over via gpt-researcher's own env
   vocabulary). [1][2] For the OpenCode fleet the natural fit is the
   **streamable-http** transport pointed at a remote MCP entry in
   `.opencode/opencode.jsonc` (`type: remote`, url on a `mcp.*` ingress
   path), matching the hivetools `transport: streamable-http` + `mcpPort`
   shape EXPLORE.md §7 documents; SSE would need the two-step
   session-id handshake documented in the README, which is the worse fit.
   No prebuilt image exists to pin — a `containers/gptr-mcp` build (upstream
   master pin, same pattern as the existing Dockerfiles) plus a hivetools
   MCPServer entry is the landing path. [1][2][4]
3. **Tools exposed (ask 3).** `deep_research(query)` (full GPTR research,
   returns context + sources + `research_id`), `quick_search(query)`,
   `write_report(research_id, custom_prompt?)`, `get_research_sources(
   research_id)`, `get_research_context(research_id)`; resource
   `research://{topic}`; prompt `research_query`. [3] There is **no
   start-async / poll / list-reports** tool — `deep_research` blocks until
   done (~30-40 s per the docs) and returns the finished context inline.
4. **Version currency.** gptr-mcp: created 2025-03-30, **last push
   2025-11-07**, default branch `master`, no releases, no tags, 20 open
   issues. [1] It installs `gpt-researcher>=0.14.0` **from PyPI**, so its
   library version drifts independently of this repo's backend pin
   (`GPTR_VERSION=972de01c…` in `containers/gpt-researcher/Dockerfile`);
   upstream main moved on since (latest release v3.8.1, 2026-12-16; master
   HEAD `5cdad9cb`, 2026-06-23 commit date per the API — the release train
   is active even though the MCP repo is not). [9][10]
5. **REST alternative (ask 4).** The already-deployed backend exposes report
   CRUD (`GET/POST/PUT/DELETE /api/reports`, `/api/reports/{id}`,
   `/report/{research_id}`, chat endpoints) with a JSON `ReportStore`, but
   research *kickoff* runs over `WEBSOCKET /ws` (how the Next.js frontend
   drives it), not a clean REST POST-and-poll — so "agent sessions kick off
   and pull reports" via REST is workable (frontend-proven) but awkward for
   non-browser agents; the WebSocket leg would need a WS client. [7]
   Community wrappers (mcp.so / mcpservers.com listings of
   `assafelovic/gpt-researcher`) all point back to the same first-party
   gptr-mcp repo — no distinct trusted community server surfaced. [11]

### Contradictions and how to weigh them

- **Docs vs code.** The docs' "Advanced Usage" page describes a
  `conduct_research` tool with `depth`/`focus_areas` params and a
  `config.json` server config; `server.py` implements neither (tool is
  `deep_research(query)`, no config.json read). The advanced-usage page
  reads as aspirational/AI-generated; **trust `server.py` + README, not the
  docs prose**. [3][6]
- **"Official" vs maintenance.** First-party (same author, official docs,
  main-repo stub link) — sanctioned — but dormant ~13 months and drifting
  from the backend pin it installs. Weigh as: trustworthy shape, low
  maintenance risk tolerance; pin at build time like the existing
  containers do.
- **Repo default-branch mismatch.** `api.github.com` reports default branch
  `master`; a `main`-branch raw fetch 404s. Pin `master` in any clone. [1][2]

### Implications for the plan (item 5)

- Item 5 cannot be satisfied by the deployed backend image alone: the MCP
  server is a **different artifact**. The plan must choose between:
  (a) land a `containers/gptr-mcp` image (build from gptr-mcp master, set
  `MCP_TRANSPORT=streamable-http`) + hivetools MCPServer entry + ingress +
  `.opencode/opencode.jsonc` remote entry + AGENTS.md row; or
  (b) skip MCP and let agents drive the existing backend's WS/REST surface
  (no new infra, but no agent-friendly tool contract and WS needed).
- If (a): env vocabulary carries over from the backend chart
  (`OPENAI_API_KEY` via secret-endpoints, `RETRIEVER=searx`/`SEARX_URL`,
  model env vars) — but the gpt-researcher library version is PyPI-latest,
  **not** the pinned `972de01c` commit; the plan should decide whether to
  accept that drift or pin `gpt-researcher==` in the new Dockerfile.
- In-memory `research_id` state means an MCP-pull workflow is
  session-scoped; durable report retrieval stays the backend's
  `/api/reports` (ReportStore) — worth stating in the plan so agents don't
  expect "list reports" from the MCP server.

### Adjacent

- Upstream main now ships a frontend `MCPSelector.tsx` (Settings UI) and MCP
  retriever configs (`gpt_researcher/retrievers/mcp/`) — the research *runs*
  can consume MCP servers; orthogonal to exposing one. [9]

### Sources

1. https://api.github.com/repos/assafelovic/gptr-mcp (repo metadata: created/pushed dates, default branch, license, stars, open issues) — fetched 2026-12-19
2. https://raw.githubusercontent.com/assafelovic/gptr-mcp/master/README.md
3. https://raw.githubusercontent.com/assafelovic/gptr-mcp/master/server.py
4. https://raw.githubusercontent.com/assafelovic/gptr-mcp/master/Dockerfile and docker-compose.yml (build-from-source; `MCP_TRANSPORT=sse`, port 8000, `/health`)
5. https://raw.githubusercontent.com/assafelovic/gpt-researcher/master/mcp-server/README.md (stub → gptr-mcp)
6. https://docs.gptr.dev/docs/gpt-researcher/mcp-server/getting-started (+ advanced-usage)
7. https://raw.githubusercontent.com/assafelovic/gpt-researcher/master/backend/server/app.py (route table)
8. https://raw.githubusercontent.com/assafelovic/gpt-researcher/master/gpt_researcher/mcp/README.md (client-side MCP)
9. https://api.github.com/repos/assafelovic/gpt-researcher/releases (v3.8.1 2026-12-16 …) and git tree (mcpHits)
10. https://api.github.com/repos/assafelovic/gpt-researcher/commits/master (HEAD `5cdad9cb`, 2026-06-23)
11. https://mcp.so/server/gpt-researcher/assafelovic , https://mcpservers.com/servers/assafelovic-gpt-researcher (community listings → same repo)

### Open questions (for coord/human)

- Option (a) vs (b) for item 5 is a plan/human decision, not a research one —
  the facts above are settled.
- If (a): accept PyPI-latest gpt-researcher inside gptr-mcp (drift from the
  pinned backend commit), or pin a version in the new Dockerfile?

## C04 embedding route — research round 1 (agent-research, 2026-12-19)

Scope per the owner ruling in DECISIONS.md (2026-12-19, post-approval):
stand up an embedding route on the LiteLLM front (ai-router) served by
llama-swap, so gptr-mcp's retrieval pipeline points at ai-router's
`/v1/embeddings` instead of a baked local model. Repo-grounded + doc-cited;
no implementation.

### TL;DR

- The serving shape ALREADY EXISTS in the chart catalog: `qwen3-embedding`
  family (Qwen3-Embedding-0.6B GGUF, `--embeddings`, ~0.8 GiB total) — no
  new model file, Dockerfile or cmd shape is needed; the question is only
  WHERE it gets enabled.
- It is live TODAY on gpu-ai (`qwen3-embedding-0.6b`, in that box's matrix
  main set) and deliberately DISABLED on the 8GiB gpu box ("embedding …
  rungs never load on this box" — gpu's own enablement comment). LiteLLM
  can reach either front; the zero-new-serving shape points the LiteLLM row
  at gpu-ai's already-serving `ai-llama-swap` host.
- LiteLLM row is the documented "OpenAI Compatible Embeddings" shape
  (`model: openai/<served-id>` + `api_base`), coexists with the chat rows as
  its own model group; no `model_info` marker is required for routing.
- Client repin is one env line: `EMBEDDING: "openai:<litellm-model-name>"`
  on the hivetools entry — gpt-researcher parses `provider:model` and its
  `openai` provider honours `OPENAI_BASE_URL`, which the entry already sets
  to ai-router.

### Key findings

1. **Ask 1 — what serves embeddings today (ask 1).** The chart catalog
   carries an embedding sidecar family: `qwen3-embedding`, rung `0.6b`
   (`Qwen/Qwen3-Embedding-0.6B-GGUF:Q8_0`, flags `--embeddings -c 8192
   -np 2 --cache-ram 0 -ngl 99`, `ttl: 0`), rendered id
   `qwen3-embedding-0.6b`, authored 2026-10-16 as the "always-ready
   embedding sidecar" with a stated footprint of "~0.7 GiB weights + ~0.1
   GiB KV at 8k ctx" [S1 charts/llama-swap/values.yaml L673–696]. It is
   `enabled: false` at family level by the catalog pattern; services/gpu-ai
   flips it ON at family level [S3 L437–438] and its matrix main set makes
   `emb06` a co-resident term (`… & emb06 & homecpu`, [S3 L757]) — so on
   gpu-ai the embedding model runs ALONGSIDE the chat trio today. On the gpu
   box it is default-disabled, and gpu's values state the posture outright:
   "The 8GiB Radeon 780M budget is the filter … flash-next/122B/qwen38/
   qwen36/embedding/visual/1m/BF16 rungs never load on this box" [S2
   L576–578, L617–618]; the chart's own family comment says the same ("The
   8GiB gpu box keeps its tight single-model budget — this rung stays
   default-disabled there" [S1 L677–678]). No nomic/bge/all-minilm GGUF
   exists anywhere in the catalog — the Qwen3-Embedding rung is the only
   embedding-capable model in the fleet. If the gpu box must serve it, the
   cheapest shape is NOT new authoring: it is enabling the existing rung
   (family flip + a matrix decision, see finding 5) — the whisper family is
   the in-repo precedent for a non-chat model riding the same catalog/matrix
   [S1 L559–575, L962].
2. **Ask 2 — config-entry mechanics and today's gpu deployment (ask 2).**
   A model rides the chart's `config.families`/`config.models` catalog
   expansion rendered by `templates/_helpers-llama-swap.tpl` into the
   llama-swap `models:` map; the rung's `cmd` composes from `use:` macros +
   `flags:` (the embedding rung's flags are plain llama.cpp args — no raw
   `cmd` escape hatch needed) [S1 L152–208]. `${PORT}` is the auto-assigned
   port macro (chart sets `startPort: 10001`); omitted `proxy` defaults to
   `http://localhost:${PORT}` [S1 L191–193]. Matrix law that governs
   ask 5: "A model in no set can only run alone" and a set means any
   SUBSET is valid — so an enabled-but-unset model evicts everything on
   every request [S6 llama-swap skill, matrix section]. gpu's llama-swap
   today: one replica (chart default; no replicas override in gpu values),
   34 of the 58-ID catalog rendered live, the rest fail-fast echoes
   [S2 L571–578], plus `peers:` hops (strata → gpu-ai's
   `ai-llama-swap.spencerslab.com`, the radiance lanes) [S2 L745–759]. The
   frozen enablement table + golden renders pin the current state
   (`charts/llama-swap/tests/llama_swap_testlib.py` lists
   `qwen3-embedding-0.6b` in the gpu-ai enabled sets; `tests/golden/gpu.config.yaml`
   byte-pins gpu's render) [S4] — any gpu-side enablement drags those test
   surfaces with it.
3. **Ask 3 — the LiteLLM row (ask 3).** The chart pins image tag `1.114.2`
   [S5 L1277] (the launch brief's "v1.113" matches the repo's v1.113.0
   code comments; the pin has moved one minor). The documented shape for an
   OpenAI-compatible embedding backend is exactly: "add `openai/` prefix to
   `litellm_params: model` … `api_base: <model-api-base>`" [S7 LiteLLM docs
   /docs/proxy/configs, "OpenAI Compatible Embeddings"]. Concrete row in
   this repo's grammar:

   ```yaml
   - model_name: qwen3-embedding-0.6b        # or a lane:/emb: qualified name
     litellm_params:
       model: openai/qwen3-embedding-0.6b    # served id behind the prefix
       api_base: http://gpu-llama-swap.default.svc.cluster.local:8080/v1
       #   — or https://ai-llama-swap.spencerslab.com/v1 for the gpu-ai box
       api_key: none
   ```

   Coexistence with the chat rows is structural: `model_list` is a flat
   list and each `model_name` is its own routing group; the lane/route rows
   carry `hosted_vllm/` + `model_info.max_input_tokens` because they are
   chat rungs on the context-fallback chain — an embedding row needs none
   of that and joins no chain [S5 L446–619]. `model_info` embedding marker:
   NOT required for routing — the docs' own embedding examples carry no
   marker, and the request path (`/v1/embeddings`) plus the `openai/`
   prefix decide the call type; `model_info.mode: embedding` exists only as
   a tag (it feeds `/model_group/info` reporting) [S7][S8]. Repo convention
   worth keeping: a `model_group_alias` entry mapping the raw served id to
   the row (the eleven existing keys do exactly this, [S5 L423–445]) — then
   clients address `qwen3-embedding-0.6b` verbatim. `router_settings`
   caveat: none embedding-specific — the repo's D41 posture (no background
   health scanner) applies uniformly, `enable_health_check_routing`
   cooldown covers embedding failures the same way, and the context-window
   fallback ladder simply never includes the embedding group (no rung), so
   embedding errors surface directly to the caller [S5 L132–146, L242,
   L410–422].
4. **Ask 4 — the gptr-mcp client repin (ask 4).** gpt-researcher reads one
   embedding lever: env `EMBEDDING` = `"<provider>:<model>"` (default
   `openai:text-embedding-3-small`), split by `parse_embedding` and fed to
   `Memory(provider, model)` [S9 config/variables/default.py][S10
   config/config.py]. For `provider: openai`, `OpenAIEmbeddings` honours
   `OPENAI_BASE_URL` when set [S11 memory/embeddings.py] — and the hivetools
   entry already sets `OPENAI_BASE_URL: https://ai-router.spencerslab.com/v1`
   plus the `OPENAI_API_KEY` secret [S12 services/dev L681–709]. So the
   concrete repin is ONE env line on the hivetools `gptr-mcp.env`:
   `EMBEDDING: "openai:<the LiteLLM model_name from finding 3>"`. Today the
   entry sets no `EMBEDDING`, the library default `openai:text-embedding-3-small`
   fires against ai-router, which serves no such row — the degraded state
   the Dockerfile comment already records [S13]. The `custom` provider also
   reads `OPENAI_BASE_URL` (lm-studio lineage) but `openai:` matches the
   entry's existing `FAST_LLM`/`SMART_LLM` vocabulary and is the cleaner
   pick; `OPENAI_EMBEDDING_MODEL` only feeds the deprecated
   `EMBEDDING_PROVIDER=custom` path — do not use it [S10][S11].
5. **Ask 5 — risks (ask 5).**
   - *Parked-lane interplay:* NONE on the serving side. The chat lanes are
     separate Deployments (`gpu-radiance-*`, replicas 0 when parked) — they
     share neither the llama-swap pod nor its VRAM, and the embedding route
     rides a LIVE llama-swap (gpu-ai's today, gpu's if enabled there), never
     a parked leg. Consequence: gptr-mcp retrieval works while the chat
     lanes stay parked (chat itself still 429/502s per the Q5 tolerance).
   - *VRAM coexistence (gpu box):* the rung needs ~0.8 GiB [S1]; the
     largest chat resident on the 8GiB card is qwen3.6-35b-a3b-q8 at ≈5.9
     GiB (2.48 weights + 2.66 KV + ~0.75 compute buffer, gpu's own
     accounting [S2 L626–665]) — ~6.7 GiB combined, under the ~7.4 GiB
     usable, ON PAPER. But the fleet's one-GPU-model-at-a-time posture
     (chart default main set has no `emb06` term [S1 L962]; node-freeze
     incidents 2026-10-11/18 are the recorded reason for the filter [S2
     L576–578]) makes co-residency a POLICY decision, not just arithmetic:
     enabling on gpu requires either adding `emb06` to a set (breaks
     one-model-at-a-time) or leaving it setless (runs alone → every
     embedding request evicts the resident chat model and vice versa —
     thrash under mixed workload). gpu-ai already solved this exact problem
     by putting `emb06` in its main set [S3 L757].
   - *Backend chart:* `charts/gpt-researcher` bakes the local model
     (`EMBEDDING: "huggingface:sentence-transformers/all-MiniLM-L6-v2"` +
     `HF_HOME: /app/.hf-cache` [S14 L86–91]) and works without any route.
     The owner's directive scopes the repin to gptr-mcp; whether the backend
     chart takes the same route (consistency vs. keeping a working offline
     embedder) is an open question, not a research finding.

### Contradictions and how to weigh them

- **Owner wording vs repo posture.** The directive says "llama-swap on the
  gpu cluster"; the repo's own enablement law says the embedding rung never
  loads on the gpu box, and gpu-ai serves it today with zero new serving
  work. Weigh: the gpu-side enablement is a real fleet-policy change
  (matrix + frozen test tables + golden renders), while the gpu-ai route is
  a LiteLLM row alone. If "gpu cluster" means the GPU fleet loosely, the
  gpu-ai route is the cheapest honest reading; if it means the gpu box
  literally, the matrix/VRAM policy question must be answered first. This
  is a coord/owner call — both shapes are fully specified above.
- **LiteLLM version.** Brief says v1.113; the chart pins 1.114.2 [S5]. The
  embedding row shape is unchanged across both (docs current at 2026-12-19).
- **`model_info` marker.** Community write-ups suggest tagging embedding
  deployments; the official config docs' embedding examples carry no marker
  and routing works without one [S7][S8]. Treat the marker as optional
  reporting metadata, not a requirement.

### Implications for the plan

- C04's serving leg needs NO new catalog authoring — decide only the seat
  (gpu-ai route vs gpu-box enablement) and the LiteLLM row + optional
  `model_group_alias` entry follow the documented shape verbatim.
- The gpu-box enablement path drags: family flip in services/gpu values, a
  matrix-set decision, the frozen enablement table
  (`tests/llama_swap_testlib.py`) and the golden render
  (`tests/golden/gpu.config.yaml`) — four test-surface updates the test
  session must own; the gpu-ai path drags none of them.
- The client leg is one env line (`EMBEDDING`) on the hivetools entry; no
  Dockerfile change (leg 1's strip is already on disk — the Dockerfile
  carries no torch/sentence-transformers layer and the entry carries no
  EMBEDDING env today [S13][S12]).
- The embedding row needs no virtual-key work: the existing
  `gpt-researcher-llm-key` ExternalSecret key authenticates `/v1/embeddings`
  the same as chat (no per-endpoint key scoping in this fleet's posture).

### Open questions (for coord/human)

- Seat decision: route the LiteLLM row at gpu-ai's already-serving
  `qwen3-embedding-0.6b` (zero serving change, cross-cluster public hop
  precedent exists), or enable the rung on the gpu box (policy change:
  matrix set + frozen tables; ~0.8 GiB fits on paper beside the largest
  chat resident)?
- LiteLLM row naming: bare served-id `model_name` (+ alias entry) or the
  qualified `lane:`/`emb:` grammar the chat rows use?
- Does `charts/gpt-researcher` (backend) also repoint at the route, or keep
  its baked MiniLM?

### Sources (this section)

- S1 charts/llama-swap/values.yaml (families.qwen3-embedding L673–696;
  catalog pattern L152–208; whisper precedent L559–575; matrix vars L923;
  default main set L962; proxy/PORT defaults L191–193)
- S2 services/gpu/prod/values.yaml (enablement table comment L571–578,
  disabled list L617–618; q8 VRAM accounting L626–665; peers L745–759)
- S3 services/gpu-ai/prod/values.yaml (family enable L437–438; main set
  with emb06 L757; ai-llama-swap host L115–116; keyless note L674)
- S4 charts/llama-swap/tests/llama_swap_testlib.py L458/629/685/714 +
  tests/golden/gpu.config.yaml (frozen enablement/golden surfaces)
- S5 charts/litellm/values.yaml (row shape L446–619; model_group_alias
  L423–445; router_settings L242; D41 L132–146; image tag 1.114.2 L1277)
- S6 skills/llama-swap (matrix DSL: setless model runs alone; set = any
  subset valid; /v1/embeddings in the HTTP surface)
- S7 https://docs.litellm.ai/docs/proxy/configs ("OpenAI Compatible
  Embeddings" — openai/ prefix + api_base; embedding model_list examples;
  fetched 2026-12-19)
- S8 https://www.stepcodex.com/issue/bug-model-group-info-returns-mode
  (model_info.mode as reporting tag; searxng hit)
- S9 https://raw.githubusercontent.com/assafelovic/gpt-researcher/master/gpt_researcher/config/variables/default.py
- S10 https://raw.githubusercontent.com/assafelovic/gpt-researcher/master/gpt_researcher/config/config.py
  (parse_embedding; deprecated EMBEDDING_PROVIDER path)
- S11 https://raw.githubusercontent.com/assafelovic/gpt-researcher/master/gpt_researcher/memory/embeddings.py
  (openai provider honours OPENAI_BASE_URL; custom provider likewise)
- S12 services/dev/prod/values.yaml hivetools.mcp.gptr-mcp L665–709
- S13 containers/gptr-mcp/Dockerfile L12–16 (bake dropped; degraded-state
  note)
- S14 charts/gpt-researcher/values.yaml L86–91 (backend baked MiniLM)