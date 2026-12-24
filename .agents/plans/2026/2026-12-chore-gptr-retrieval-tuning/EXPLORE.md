# EXPLORE — AD-484 gptr-mcp retrieval tuning

Multi-scout shape per `pipeline-conventions` EXPLORE.md contract: one named section per scout, append-only.

## Scout AD-484 — retrieval-tuning grounding (engine junk, MAX_SEARCH_RESULTS_PER_QUERY, CURATE_SOURCES, embeddings audit)

Grounded read-only on branch `ad-484-chore-gptr-retrieval-tuning` at `a65ae0bee` (2026-12-23). No cluster probes run (launch forbade them).

### 1. gptr-mcp entry — `services/dev/prod/values.yaml` L669–742

- Comment block L669–677 (image rides forge registry, `:main` + Always until first calendar build); entry `gptr-mcp:` L678.
- Shape: `enabled: true`, `image: git.spencerslab.com/curatedforest/gptr-mcp:main`, `transport: streamable-http`, `mcpPort: 8000`; OIDC commented out L683–685.
- Resources L687–693: limits 1 CPU / 2Gi, requests 250m / 1Gi.
- **Env list L694–722** — the complete set today:
  - `MCP_TRANSPORT=streamable-http` (L695–696)
  - `OPENAI_BASE_URL=https://ai-router.spencerslab.com/v1` (L697–702; AD-388 Q6 — public literal is legal here, compose-from-domain law scopes to `charts/gpt-researcher`)
  - Tier roster L703–712: `FAST_LLM=openai:qwen3.8-flash-next-tp1`, `SMART_LLM=openai:swift-qwen4-35b-tp2`, `STRATEGIC_LLM=openai:swift-qwen4-35b-tp2` (AD-382 anchors; PARKED-lane 429/502 caveat cf-205 C13)
  - `EMBEDDING=openai:qwen3-embedding-0.6b` (L717–718; AD-388 C04 owner ruling 2026-12-19 — LiteLLM embedding row, bare served-id, HF bake dropped)
  - `RETRIEVER=searx` (L719–720), `SEARX_URL=http://dev-searxng.default.svc.cluster.local:8080` (L721–722)
  - **Absent**: `MAX_SEARCH_RESULTS_PER_QUERY`, `CURATE_SOURCES`, `CONTEXT_FILTER` — grep across the repo finds none of the three anywhere; all three would be NEW env keys on this entry.
- Secrets L723–728: `gpt-researcher-llm-key` → `OPENAI_API_KEY` (C01 key seat, ExternalSecret single-key list-map form).
- podTemplateSpec L729–742: `imagePullPolicy: Always`, non-root 65532, caps drop ALL. **No `readOnlyRootFilesystem`** on this container (unlike the forgejo entry above it) — file ends at L742.
- Rendering: NOT a `charts/gptr-mcp` — the entry lives under `hivetools:` (L284) `mcp:` map, rendered by `charts/hivetools/templates/generic-mcpserver.yaml` as ToolHive `MCPServer mcp-gptr-mcp`; the service map is lifted to chart root by `services/base`/`charts/base/templates/appset-charts.yaml` (test fixture documents the lift, `tests/services/ad-388-gptr-mcp.sh` L80–98). `charts/base/values.yaml` L37–39: `hivetools: {namespace: default}` on every cluster.
- Container: `containers/gptr-mcp/Dockerfile` (64 lines) — upstream `assafelovic/gptr-mcp` pinned `ARG GPTR_MCP_VERSION=63884773685b1f12c7f0d9e283b3d71a5b9b5fda` (L30, renovate git-refs); **`gpt-researcher==0.17.0` PyPI pin** (L48; 0.16.0 NameError crash-loop history L41–47); HF bake DROPPED per owner ruling 2026-12-19 (header L12–16 — until the LiteLLM llama-swap route lands, the library falls back to OpenAI embeddings against ai-router which serves none: "degraded research runs, owner-accepted"); non-root uid 65532; `MCP_TRANSPORT=streamable-http` + EXPOSE 8000; server.py forces SSE only under Docker (`/.dockerenv` absent in pods, header L22–26). Build is CI-primary (`build-containers`, no local daemon).

### 2. SearXNG engine settings — repo-carried, NOT Bitwarden-carried (card correction)

- `charts/searxng/templates/secret-searxng.yaml` — ExternalSecret renders `settings.yml` from a REPO-inline template; only `secret_key` comes from Bitwarden (`bitwardenIds.searxng`, L145–155; `charts/searxng/values.yaml` L1–2 `OVERRIDE_VIA_CUSTOM_VALUES`). The engine list is GitOps-managed in-repo (header L15–23: merged over built-in defaults, `use_default_settings: true`).
- Engine roster L35–144: operator-selected extras enabled (`disabled: false`) L36–94 — includes junk-prone suspects: `1337x`, `nyaa`, `annas archive`, `library genesis`, `btdigg`, `tokyotoshokan`, `openrepos`, `findfiles` (piracy/file-index engines), plus `yandex images`, `imgur`, `giphy`, `privacywall images` (image engines); operator-disabled defaults L95–109; IP-blocked families (google/brave/qwant/reuters/pinterest) L110–144.
- Background plan cited in the file: `2026-10-10-bug-fix-searxng-upstream-ratelimits.md` (plans root).
- Chart values `charts/searxng/values.yaml`: image `searxng/searxng:2026.10.9-f4822b3fc` (L20), settings secret-mount at `/etc/searxng/settings.yml` subPath (L73–84), service port 8080 (L62–67), JSON format enabled for mcp-searxng consumption (secret L28–34).
- The card's "settings.yml is Bitwarden-carried" is only true for the secret key; engine enable/disable is a repo edit in that template — no live-curl state needed to change it.

### 3. Test surface

- `tests/services/ad-388-gptr-mcp.sh` (246 lines): t1 renders the hivetools slice from a lifted fixture and pins image/transport/mcpPort/the 7 env values/EMBEDDING shape (`openai:<model>` regex)/HF_HOME absence/secrets/ingress path `/gptr-mcp → mcp-mcp-gptr-mcp-proxy`; **t1 L125–127 expects `openai:qwen3.8-flash-next-radiance-tp1` / `openai:swift-qwen4-35b-radiance-tp2` while values.yaml L708–712 carries the non-radiance ids — the base is already drifted here** (branch `ad-483-chore-gptr-mcp-fix` repins t1's aliases to `openai:Small/Medium`, unmerged). t2 pins the client row shape (see below), t3 `rulesync generate --check`, t4 dockerfile-pins baseline (2026-12-19 baseline caveat L218–224: already red on 4 unrelated failures).
- `tests/containers/gptr-mcp.sh`: Dockerfile greps g1–g7 (renovate annotation + sha ARG, master posture, base image, non-root 65532, PyPI deps, **g6 bake-dropped absence shape**, transport/EXPOSE).
- `tests/services/ad-388-c04-embedding.sh`: t1 one `openai/`-prefixed litellm embedding row with served id `qwen3-embedding-0.6b` and api_base at the gpu llama-swap front; t2 EMBEDDING joins `openai:<model_name>`; t3 `charts/gpt-researcher` untouched (backend keeps baked MiniLM).
- Sibling branch `ad-gptr-mcp-execution-timeout` (1 commit `5e3bba7e9`): drops the pinned `timeout` object so execution inherits the 12h default. **This branch's base still carries** `dev-gptr-mcp` at `.opencode/opencode.jsonc` L91–99 with `"timeout": {"catalog": 60000, "execution": 60000}` and URL `https://mcp.dev.scifi.farm/gptr-mcp/mcp`; test t2 (L197) requires both timeout keys present — an AD-484 edit touching that entry must respect which branch is the base.

### 4. Cluster / MCP ids

- Cluster: **dev** (`services/dev/prod/`), category values; hivetools release namespace `default` (charts/base/values.yaml L37–39); searxng appset entry `namespace: default` (services/dev/prod/values.yaml L109–111); gpt-researcher backend ingress `dev-gpt-researcher:3000` at `research.<domain>` (L172–174).
- In-cluster SearXNG target for a curl: `http://dev-searxng.default.svc.cluster.local:8080` (values L722; release-named service `dev-searxng`, ingress subdomain L178–180, LAN-only). JSON API: `/search?q=…&format=json` (format enabled in secret L32–34).
- Read-only k8s MCP for pod inspection: **`readonly-dev-kubernetes`** (session catalog + AGENTS.md table; `admin-*` denied for scouts). gptr-mcp pod: ToolHive-managed under `mcp-gptr-mcp` (proxy svc `mcp-mcp-gptr-mcp-proxy`, port 8000); no pod-exec on any tier — present exact commands to the user if needed.
- Client-side MCP server name: `dev-gptr-mcp` (`.opencode/opencode.jsonc` L91); `dev-gptr-mcp` grant branch `ad-388-feat-research-mcp-grant` adds agent-research/agent-board grants (unmerged).

### 5. Prior gptr tickets / notes

- `.agents/plans/2026/2026-12-ad-388-feat-gpt-researcher-landing/` — the landing ticket (plan + RESEARCH.md + EXPLORE.md + DECISIONS.md; owner rulings Q3 PyPI drift, Q5 PARKED caveat, Q6 base-URL law; C04 embedding ruling 2026-12-19).
- `.agents/plans/2026/2026-12-feat-gptr-embedding-lane/` — **AD-401**, completed (branch `ad-401-feat-gptr-embedding-lane` closed at `3972f7b4c` "C05 tail verified-complete — run closed"): tuned the Qwen3-Embedding-0.6B CPU seat (`-ngl 0 -t 8`, matrix-main conjunct dropped), kept the litellm row's AD-388 C04 shape, verified the consumer chain end to end; CONTEXT_FILTER stays AUTO (owner), Qdrant dropped, no VECTOR_STORE config in 0.17.0. **AD-401's verdict is the grounding for leg 4's precondition: the embedding lane was landed and verified repo-side.**
- `.agents/plans/2026/2026-12-ad-279-dep-gpt-researcher-38bfe68/` — backend-chart dep research (context-filter flip history; backend `charts/gpt-researcher`, separate from the MCP sidecar).
- Active branches on this lane: `ad-483-chore-gptr-mcp-fix` (plan complete — tier-alias repin Small/Medium + embedding-seat test fix), `ad-gptr-mcp-execution-timeout`, `ad-388-feat-research-mcp-grant`; none merged into this base.
- `.agents/plans/2026/2026-12-chore-gptr-retrieval-tuning/QUESTIONS.md` — coord has already logged the curator-tier research question (L10), the engine-attribution live-curl question (L11) and the embeddings-active verification question (L12): research rounds answer all three; the plan need not re-ask.

### 6. llama-swap embedding route (leg-4 precondition surfaces)

- `charts/litellm/values.yaml` L681–691: the embedding row — `model_name: qwen3-embedding-0.6b`, `litellm_params.model: openai/qwen3-embedding-0.6b`, api_base at the gpu llama-swap front (test t1 asserts it contains "llama"); the row "stays on gpu-llama-swap" per the L691 comment.
- `charts/llama-swap/values.yaml` L316–329: matrix var `emb06: qwen3-embedding-0.6b`, set `main: "(wsp) & emb06"` — the whisper+embedding co-residency pair is the only one left (AD-437 C04 keep-list); setless-rung eviction law noted.
- Client provider `gpu-llama` carries the keep-list id (`.opencode/opencode.jsonc` L529–566, keyless `llama.spencerslab.com`); `services/gpu-ai/prod/values.yaml` L427 carries the owner-floor `qwen3-embedding-0.6b` row (dual-registered, AD-437 exception).
- Live-route confirmation is a cluster/HTTP probe (litellm `/v1/embeddings` against ai-router, or the llama-swap pod) — NOT provable from the repo alone; QUESTIONS.md L12 already routes it to a research/verification round.

### Gotchas for the plan/dev legs

1. Card premise correction: engine config is repo-side (`charts/searxng/templates/secret-searxng.yaml`), not Bitwarden — leg 1 is a repo edit, and the "junk engines" question is attribution (research/cluster curl per QUESTIONS L11) + which `disabled: false` rows to flip.
2. Test drift on the base: `ad-388-gptr-mcp.sh` t1's tier-alias expectations don't match values.yaml today; AD-483 (unmerged) repins them to `openai:Small/Medium`. Any AD-484 env edit touching FAST/SMART/STRATEGIC must reconcile with whichever branch is chosen as base.
3. `MAX_SEARCH_RESULTS_PER_QUERY`, `CURATE_SOURCES`, `CONTEXT_FILTER` appear nowhere in the repo — new env keys; AD-401's CONTEXT_FILTER=AUTO ruling (embedding-lane plan L18) constrains leg 3 if the curator question touches filtering.
4. The t1 fixture lift (`services/base` merges `hivetools:` contents to chart root) means env edits in `services/dev/prod/values.yaml` render straight into the MCPServer spec — no chart template edit needed for env changes.
5. helm lives at `~/.local/bin` (export PATH first); pytest per-directory; no docker daemon.