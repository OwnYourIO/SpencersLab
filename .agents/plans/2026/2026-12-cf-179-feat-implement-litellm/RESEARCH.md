# RESEARCH — cf-179-feat-implement-litellm (AD-179 "Implement LiteLLM")

Research agent answer to `EXPLORE.md` §13 (the seven questions), method = `storm`
(landscape survey → per-question primary-source interviews → contradiction map),
all claims grounded in LiteLLM docs/source read on **2026-12-09**.

**Version frame — read this first.** LiteLLM churns weekly: the newest stable at
read time is **v1.113.0 (2026-12-08)** [S40]; v1.112.x shipped Dec 1–7. Several
behaviours this card depends on are *recent* and version-gated (config ownership
v1.103.0, `x-litellm-priority` v1.109.0, `/metrics` auth v1.85.0, `/v1/messages`
timeout enforcement v1.94.0). Pin one image tag; every claim below carries the
version the docs attach to it. Docs prose sometimes shows a newer illustrative
model vocabulary than the code — trust the tables and the code refs.

---

## TLDR for the planner

1. **Aliases: use `model_name` groups as the alias surface, not `model_group_alias`,
   wherever an alias needs its own default params.** `model_name` is the
   client-facing name [S3]; `router_settings.model_group_alias` is a pure
   name→group pointer that **cannot carry params** but *is* listed on
   `/v1/models` [S1][S2]. Per-agent aliases (route:planning, route:code, …) that
   inject a thinking budget / max_tokens therefore must each be their own
   `model_name` group pointing at the same `api_base`. Colon-suffixed ids are
   legal as opaque names (no documented restriction) — **UNCONFIRMED, probe**.
2. **Hot swap has exactly two real paths.** (a) **Git/ConfigMap is authoritative
   and needs a process reload**: LiteLLM has *no* production config-file watch —
   `--reload` is a dev uvicorn flag that *restarts* the worker [S37], the
   `POST /config/reload` endpoint does not exist (404, open issue) [S36], and the
   docs state plainly that a config-file deployment cannot reload dynamically
   [S38]. The repo's existing `reloader.stakater.com/auto: "true"` + directory
   mount pattern (EXPLORE §5) is the correct GitOps shape: sync → pod restart.
   (b) **Postgres + `store_model_in_db: true`** gives true no-restart CRUD
   (`/model/new`, `PATCH /model/{id}/update`, `/config/update`) that survives pod
   restart and converges every pod in ≤30 s (poll; faster with Redis pub/sub
   push) [S17][S23][S34][S35][S39]. Note the trap: since v1.103.0 YAML owns the
   settings keys it declares (API writes 400), and a DB model with a YAML-equal
   `model_name` **adds a second deployment alongside** it instead of replacing it
   [S3][S34][S35].
3. **The priority ladder does NOT survive — plan around it.** LiteLLM's `priority`
   is **lower-is-better** (0 > 2000) [S7], the exact inversion of radiance's
   higher-wins 9/5/1-era ladder, and the proxy **consumes** it: it is withheld
   from the upstream body (regression test literally named
   `test_zero_priority_is_scheduled_and_not_forwarded`) [S9]. So today's 8 client
   trios that differ only by `body.priority` become inert the moment LiteLLM sits
   in front. The queue is also only an *admission* gate (it lets a request through
   whenever any deployment is healthy) and is BETA [S7]. Class must move from
   *request field* to *alias/deployment*, with radiance's value injected via
   `litellm_params.extra_body` (only `model` is stripped from extra_body) [S43].
4. **Observability is good and DB-free**: `litellm_settings.callbacks:
   [prometheus]` exposes `/metrics` with `model_group` + `requested_model` +
   `model_id` + `api_base` labels, separate `litellm_input/output/total_tokens`,
   explicit **fallback** counters, TTFT and queue-time histograms [S10]. Per-request
   resolution is visible via `x-litellm-call-id` / `x-litellm-model-id` /
   `x-litellm-model-api-base` response headers and `StandardLoggingPayload`
   (`model`, `model_group`, `model_id`, `api_base`, `prompt_tokens`,
   `metadata.original_model_group`) [S11][S13]. **Gotchas:** `/metrics` requires a
   Bearer key since v1.85.0 (`require_auth_for_metrics_endpoint: false` to open)
   [S10]; multi-worker pods need `PROMETHEUS_MULTIPROC_DIR` or a metrics port
   (metrics were broken v1.110.0–1.112.x, fixed in 1.113.0) [S40]. Two
   LiteLLM-maintained dashboards ship **in the repo as JSON** — there is **no
   official gnetId**; Grafana.com 24965 is third-party [S10][S46]. Use the repo's
   existing inline-`json:` escape hatch (EXPLORE §7).
5. **Context-threshold routing exists natively, and it is a pre-call *filter*, not
   a guess.** `router_settings.enable_pre_call_checks: true` + declared
   `model_info.max_input_tokens` per deployment makes the router drop candidates
   whose window is too small before sending [S14][S15];
   `context_window_fallbacks` is the reactive sibling (fires on
   `ContextWindowExceededError`, takes precedence over `order` and generic
   fallbacks) [S14]. Cost: the proxy must count the prompt, and as of PR #49764
   (merged 2026-11-25) it counts **with each deployment's tokenizer** [S16] — for
   local ids that are not in the cost map you either accept a tiktoken estimate or
   pin `model_info.custom_tokenizer` (a HF download). **Owner decision, see the
   Q5 decision table.** Recommendation: aliases per rung now, pre-call checks on
   as a *guard*, reactive `context_window_fallbacks` off while resting lanes are
   loud-502 by doctrine.
6. **Deployment shape: house-style bjw-s app-template chart, config-only, no
   Postgres, is viable and is the right stage 1.** Postgres is *not* needed for
   aliases/routing/metrics/logging-to-stdout; it **is** required for virtual keys,
   budgets and spend tracking (`No connected db.`, budgets fail open) [S24][S25],
   and it is what buys the no-restart swap path [S34]. The official chart
   (`ghcr.io/berriai/litellm/chart/litellm`) assumes Postgres + Redis up front,
   defaults to a gateway/backend/ui microservice split, and brings a migration
   Job with ArgoCD sync hooks [S20][S21]. **Two new secrets obligations**:
   `LITELLM_MASTER_KEY` (the proxy refuses to start without a master key, and
   unsafe values are refused) [S17][S23] and optionally `LITELLM_SALT_KEY` — the
   router is keyless today, so this is the biggest consumer-facing change on the
   card (EXPLORE §6 custom-values third leg becomes mandatory).
7. **OpenAI-surface parity is close but not free.** `/v1/models` lists groups and
   aliases [S1] (satisfies the `includeAliasesInList` law). Chat streaming is fine
   with explicit long timeouts: **default `request_timeout` is 6000 s ≈ 100 min,
   below the fleet's 2 h (7200 s) client budget** — set `router_settings.timeout` /
   `litellm_settings.request_timeout` ≥7200 and mind `stream_timeout` (per-chunk
   since v1.94.0) [S17][S18][S40]; `keepalive_seconds` emits SSE pings for the
   long-silent-prefill case [S18]. `hosted_vllm/` is the right provider prefix and
   the vLLM page lists `/audio/transcriptions` [S26]; self-hosted whisper via
   `custom_openai/` is community-verified [S28] — **probe it on
   `whisper-server`, llama.cpp's surface is not byte-identical to OpenAI's.**
   `/v1/messages` is served [S7][S18][S34]; the `:tags`/`:caption` *response*-shaping
   presets have **no native equivalent** (aliases can carry param defaults and
   `additional_drop_params`; response-text rewriting needs a custom guardrail/
   plugin) — see Q7.

**Three contradictions worth the planner's attention** (details in the
Contradictions section): (a) "hot reload exists" vs "you cannot reload the config
file" — resolved by *who owns the config* (Git → restart; DB → no restart);
(b) docs point dashboards at `cookbook/…` while the JSON now lives under
`litellm/integrations/prometheus_helpers/grafana_dashboards/` [S10][S46];
(c) `model_info.default_reasoning_effort` is documented-ish but **broken** (open
bug #53819) — the working shape is `litellm_params.reasoning_effort` [S32][S33].

---

## Sources (all read 2026-12-09; newest stable v1.113.0 [S40])

| # | Source | Section used / claim |
|---|---|---|
| S1 | docs.litellm.ai/docs/proxy/load_balancing | `router_settings.model_group_alias` (string form + `{model, hidden}`), "aliases are shown on `/v1/models`, `/v1/model/info`, `/v1/model_group/info` by default", `model_info.discoverable: false`, routing-strategy table, `order` = deployment priority, legacy team `model_aliases` |
| S2 | docs.litellm.ai/docs/router/learn/names | name-resolution order (specific_deployment → deployment id → alias → routing group → group → litellm model → `default_fallbacks`), wildcards (`openai/*`), "for an alias … headers and logs show what the caller asked for" |
| S3 | docs.litellm.ai/docs/proxy/configs | `model_name` = user-facing name; `litellm_params` = all `litellm.completion()` params; `os.environ/` refs; `credential_list`; `model_info.supported_environments`; `model_info.custom_tokenizer`; `context_window_fallbacks` example; config-vs-DB ownership since v1.103.0; DB model "becomes an additional deployment that gets load balanced with it" |
| S4 | docs.litellm.ai/docs/proxy/tag_routing | `litellm_params.tags`, `router_settings.enable_tag_filtering`, `x-litellm-tags` header, default-tag pool, `!` negation / `&` required / `allow_fail_open`, `tag_routing_prefix` (`"route:"`), `tag_regex` (User-Agent), per-group `model_info.enable_tag_filtering`, `no_deployments_with_tag_routing` |
| S5 | docs.litellm.ai/docs/router/learn/strategies | `routing_groups` (named, callable, own strategy), priority group = member priorities become deployments' `order` |
| S6 | docs.litellm.ai/docs/router/learn/selection | filter chain; `order` filter semantics ("give every deployment of a group an order, or none"); per-deployment overrides `rpm/tpm/weight/order/cooldown_time/num_retries/max_parallel_requests/timeout/stream_timeout` |
| S7 | docs.litellm.ai/docs/scheduler ([BETA] Request Prioritization) | **lower number = higher priority**; queue gates on "healthy deployments exist OR at top of queue"; body `priority` + `x-litellm-priority` header (since v1.109.0, header wins); only `/v1/chat/completions`, `/v1/completions`, `/queue/...` read it; `/v1/responses`, `/v1/messages`, `/v1/embeddings` ignore it; Redis for cross-instance queue |
| S8 | github.com/BerriAI/litellm/issues/7144 | historical: `priority` leaked to OpenAI/Bedrock → 400 "Unrecognized request argument supplied: priority" |
| S9 | commit d698106 / PR #47498 `fix(router)!: schedule default_priority requests once…` | `default_priority`; non-integer `priority` → 400 (or dropped under `drop_params`); tests `test_zero_priority_is_scheduled_and_not_forwarded`, `"priority" not in upstream_body_for(...)`; response header `x-litellm-request-prioritization-used` |
| S10 | docs.litellm.ai/docs/proxy/prometheus | `litellm_settings.callbacks: [prometheus]`; metric names + label sets (`litellm_proxy_total_requests_metric`, `…_failed_requests_metric`, `litellm_deployment_total_requests`, `…_failure_responses`, `litellm_{input,output,total}_tokens_metric`, `litellm_spend_metric`, `litellm_deployment_{successful,failed}_fallbacks`, `litellm_deployment_state`, `litellm_llm_api_time_to_first_token_metric`, `litellm_request_queue_time_seconds`, `litellm_in_flight_requests`); labels `model_group`, `requested_model`, `litellm_model_name`, `model_id`, `api_base`, `api_provider`, key/team/user; `prometheus_metrics_config` label allow-lists; `prometheus_emit_stream_label`; `/metrics` auth default since v1.85.0 + `require_auth_for_metrics_endpoint: false`; "LiteLLM maintains two Grafana dashboards … in the `cookbook/litellm_proxy_server/grafana_dashboard` folder" |
| S11 | docs.litellm.ai/docs/proxy/logging_spec | `StandardLoggingPayload`: `model`, `model_id`, `model_group`, `api_base`, `prompt/completion/total_tokens`, `response_cost`, `completionStartTime`, `request_tags`, `model_parameters`, `status_fields`, `error_information`; only on terminal callbacks |
| S12 | docs.litellm.ai/docs/proxy/debugging | `litellm_settings.json_logs: true`, `request_correlation_in_logs` (trace_id/session_id, W3C fallback), `LITELLM_LOG`, no-color when not a TTY (v1.109.0) |
| S13 | docs.litellm.ai/docs/proxy/logging | `x-litellm-call-id` / `x-litellm-model-id` / `x-litellm-model-api-base` / `x-litellm-response-cost` response headers; custom `CustomLogger` callback class (dotted-path instance in `callbacks`) |
| S14 | docs.litellm.ai/docs/proxy/reliability | three fallback classes; context-error precedence table (matching `context_window_fallbacks` beats later `order` and generic fallbacks; exhausted chain = error); `enable_pre_call_checks` required for enforcement; `model_info.max_input_tokens` override; "retry the group before falling back"; `base_model` |
| S15 | docs.litellm.ai/docs/routing | pre-call checks filter deployments with window < prompt; `order`-based failover walk; context errors use matching `context_window_fallbacks` before later orders |
| S16 | github.com/BerriAI/litellm/pull/49764 (merged 2026-11-25) | "count pre-call context-window tokens with each deployment's tokenizer" |
| S17 | docs.litellm.ai/docs/proxy/config_settings | `request_timeout` default **6000 s**; `pass_through_request_timeout` default 600; `stream_timeout`; `drop_params`; `additional_drop_params`; `allowed_openai_params`; `default_litellm_params`; `reasoning_effort_rounding`; `json_logs`; `master_key` ("proxy will not start when it is not set, is empty, or has a known unsafe value"); `store_model_in_db` default false; `supported_db_objects`; `proxy_config_reload_interval_seconds` (30, read at startup); `disable_spend_logs`; `RUNTIME_UPDATABLE_ROUTER_SETTINGS` gating |
| S18 | docs.litellm.ai/docs/proxy/timeout | `timeout` / `stream_timeout` per deployment; `keepalive_seconds` SSE `: ping`; `timeout_by_service_tier`; per-request `timeout` / `x-litellm-timeout`; v1.94.0: `stream_timeout` now caps inter-chunk gaps |
| S19 | docs.litellm.ai/docs/proxy/health_check_routing | `background_health_checks` + `enable_health_check_routing` (both default false), `health_check_interval` 300, `cooldown_time` 5, `allowed_fails_policy` thresholds, transient 429/408 ignore, **safety net: if all unhealthy the filter is bypassed** |
| S20 | docs.litellm.ai/docs/proxy/deploy/helm | official chart `repoURL: ghcr.io/berriai/litellm/chart`, `chart: litellm`, `targetRevision: "1.0.0"`; prereqs K8s ≥1.25, Postgres + Redis, Secrets (`litellm-master-key-secret`, `litellm-writer-secret`, `litellm-redis`, `litellm-env`); `monolith.enabled` (false = gateway/backend/ui); `migrationJob.hooks.{helm,argocd}`; ArgoCD Application example |
| S21 | docs.litellm.ai/docs/proxy/microservices_helm | modes (monolith 1 image; microservices gateway :4000 / backend :4001 / ui :3000); PostgreSQL "Required for the proxy's auth and tracking features"; Redis "Required once you run more than one instance"; images `ghcr.io/berriai/*` mirrored at `docker.litellm.ai/berriai`; `litellm-database` bundles Prisma; pin a version tag |
| S22 | github.com/BerriAI/litellm `deploy/charts/litellm-helm/README.md` | "This is **community maintained**"; `db.useExisting`, `db.deployStandalone` (Bitnami subchart), `image.repository docker.litellm.ai/berriai/litellm` |
| S23 | docs.litellm.ai/docs/proxy/prod | pin version (no `:latest`); `--num_workers`; `LITELLM_JOB_ROLE` serving/worker (jobs register **per worker**); readiness `/health/readiness` `initialDelaySeconds: 120`; config-reload polling 30 s and "there is no cross-pod push" (Redis push added, S39); master key must start `sk-` and lives in a secret manager; DB outage: master key + config models keep working |
| S24 | docs.litellm.ai/docs/proxy/docker_quick_start ("Running without a database") + budget warnings | DB-less run = config file + master key only; virtual keys fail `No connected db.`; `max_budget` fails open with a one-time startup warning |
| S25 | docs.litellm.ai/docs/proxy/db_info | DB purpose (keys/teams/users/budgets, per-request usage `LiteLLM_SpendLogs`, `LiteLLM_ProxyModelTable`, daily rollups); `disable_spend_logs` keeps Prometheus/S3/Langfuse cost metrics |
| S26 | docs.litellm.ai/docs/providers/vllm | provider route `hosted_vllm/` (`vllm/` deprecated); Supported Endpoints `/chat/completions`, `/embeddings`, `/completions`, `/rerank`, `/audio/transcriptions` |
| S27 | docs.litellm.ai/docs/audio_transcription | `/v1/audio/transcriptions` support matrix (openai, azure, vertex_ai, gemini, deepgram, groq, fireworks_ai, ovhcloud, mistral, gnani); whisper params; `model_info.mode: audio_transcription` |
| S28 | github.com/BerriAI/litellm/issues/29367 (comment, 2026-07-19) | `custom_openai/<model>` + `api_base: http://host/v1` forwards multipart `/v1/audio/transcriptions` to a self-hosted OpenAI-compatible ASR (community-verified config) |
| S29 | docs.litellm.ai/docs/proxy/custom_model_cost_map | proxy fetches `model_prices_and_context_window.json` from raw.githubusercontent at startup; `LITELLM_LOCAL_MODEL_COST_MAP=True` for offline; `LITELLM_MODEL_COST_MAP_URL`; per-deployment pricing overrides (`input_cost_per_token` etc.); `POST /reload/model_cost_map`, `POST /schedule/model_cost_map_reload?hours=N` |
| S30 | issues #10096 + #27830 | hosted-vLLM/OpenAI-like models report `max_input_tokens: null` and `supports_*: false` unless `model_info` is declared; auto-deriving `max_model_len` was a request, not a shipped default |
| S31 | docs.litellm.ai/docs/reasoning_content | `reasoning_effort` levels (`none…max`), `model_info.reasoning_effort_levels` + `reasoning_effort_rounding` (`up`/`down`), `DEFAULT_REASONING_EFFORT_*_THINKING_BUDGET` envs, effort→`budget_tokens` map for legacy Claude |
| S32 | github.com/BerriAI/litellm/issues/8370 (maintainer) | "by setting reasoning effort in litellm_params it acts as the default already unless an explicit override is passed by client" |
| S33 | github.com/BerriAI/litellm/issues/53819 (open, 2026-11-23) | `model_info.default_reasoning_effort` is never injected into chat bodies — the warning overpromises |
| S34 | docs.litellm.ai/docs/proxy/model_management | `STORE_MODEL_IN_DB`; UI/API models persist across restart; config models not editable from UI ("change them in the config and reload"); API endpoints require DB (`/model/new` fails without it); DB creds encrypted with `LITELLM_SALT_KEY` (never rotate after models exist); `oidc/` api_key since v1.109.0; `model_info.supported_endpoints` + `enforce_supported_endpoints` |
| S35 | docs.litellm.ai/docs/proxy/configuration/api | task→endpoint→"when changes apply" table; `/config/update` needs DB config storage; YAML-owned keys 400; "check that each replica has refreshed its model list" |
| S36 | github.com/BerriAI/litellm/issues/30772 (open, 2026-06→2026-12) | `POST /config/reload` returns **404** — no file-reload endpoint on the proxy image |
| S37 | github.com/BerriAI/litellm/pull/27274 (merged 2026-05-06) | `--reload` now watches the `--config` YAML dir/basename; it works by **restarting the uvicorn worker**; reviewer: "dev-only (guarded behind --reload)" |
| S38 | github.com/BerriAI/litellm/issues/964 (comment 2026-03-04) | "If you rely on the config …, you **cannot** reload it dynamically" — the need was solved by DB-stored models, not file watching |
| S39 | github.com/BerriAI/litellm/pull/35436 (merged 2026-08-01) | `feat(proxy): push config sync to pods via redis pub/sub` (fast DB-config convergence when Redis is set) |
| S40 | docs.litellm.ai/release_notes/v1.113.0 + github release v1.113.0 (2026-12-08) | latest stable; "Prometheus: histograms and metrics are back with `PROMETHEUS_MULTIPROC_DIR` or a separate metrics port, broken since v1.110.0"; "Worker recycling: requests on pooled keep-alive connections are no longer dropped … broken since v1.107.0"; breaking: `/v1/messages`→OpenAI 400s on `container`/`top_k`/`inference_geo`; pass-through routes need `allowed_passthrough_routes`; guardrail path must name a class; `--validate_config` |
| S41 | docs.litellm.ai/release_notes/v1.112.0 (2026-12-01) | opt-in priority queues hold async non-streaming chat after upstream 429/529; `previous_response_id` now 400 on chat/messages; control-plane flag |
| S42 | github PRs #31960 (open) + #49839 (open, 2026-11) | deployment-level `extra_body` is shallow-copied/aliased and can be clobbered by a request that sends its own `extra_body` |
| S43 | commit 930c7e26 (`litellm/utils.py`) | `EXTRA_BODY_ROUTING_KEYS: Final = frozenset({"model"})` — only `model` is stripped from `extra_body` for OpenAI-compatible providers |
| S44 | commit 04e9ed4c (`litellm/utils.py`) | `LITELLM_ONLY_PARAMS` withholds litellm-internal keys from the passed-params→`extra_body` sweep (provider `litellm_proxy` exempt) |
| S45 | docs.litellm.ai/docs/proxy/request_headers | LiteLLM does **not** forward client headers upstream by default; `x-litellm-timeout`, `x-litellm-priority` semantics |
| S46 | grafana.com/grafana/dashboards/24965-litellm + `litellm/integrations/prometheus_helpers/grafana_dashboards/…/readme.md` | Grafana.com **24965 is a third-party** LiteLLM dashboard (rev 2, 2026-03-12); the LiteLLM-maintained JSON now lives at `litellm/integrations/prometheus_helpers/grafana_dashboards/{dashboard_all_metrics,dashboard_v2}/grafana_dashboard.json`; a CI test fails if a dashboard references a metric the proxy does not emit |
| S47 | `litellm/types/router.py` (main) + docs/router/api_reference/configuration | `RouterConfig` fields (`model_group_alias`, `routing_groups`, `routing_strategy`, `retry_after`); `enable_pre_call_checks`, `default_priority`, `polling_interval`, `deployment_affinity_ttl_seconds`, `max_fallbacks` 5, `cooldown_time` 5 |
| S48 | docs.litellm.ai/docs/proxy/configuration/{overview,ui} | UI/API/Terraform all write through the same management API; UI sign-in needs `proxy_admin` and a connected Postgres |
| S49 | aws-samples.github.io/bedrock-litellm `25-config/40-apply-config-changes` | third-party ops guide: after updating the LiteLLM ConfigMap "the pods won't automatically reload the configuration. You need to patch the deployment to force a pod restart" — independent confirmation that no file-watch reload exists in a K8s ConfigMap shape |
| S50 | github.com/BerriAI/litellm/pull/43330 (merged 2026-11-11) | "feat(helm): single chart with monolith mode and shared image, remove litellm-helm" — the chart consolidation behind Q6 |
| S51 | docs.litellm.ai/docs/proxy/auto_routing ([Beta] Auto Routing) | tier/routing-group auto routing; "Enforcement therefore depends on `router_settings.enable_pre_call_checks: true` and on a window being declared or resolvable for the tier deployments" |
| S52 | `litellm/llms/openai/transcriptions/whisper_transformation.py` (main) | OpenAI whisper path rewrites `response_format` → `verbose_json` to obtain `duration` for cost, and the supported param set is `language, prompt, response_format, temperature, timestamp_granularities` |

---

## Q1 — Alias surface: aliases, `model_group_alias`, tags, per-alias params

### The primitives, in the order that matters for this card

| Primitive | Where | Carries params? | On `/v1/models`? | Use here for |
|---|---|---|---|---|
| `model_name` (model group) | `model_list[].model_name` [S3] | **Yes** — it *is* the deployment; `litellm_params` accepts every `completion()` param [S3] | yes | the per-agent / per-class **aliases** |
| `model_group_alias` | `router_settings.model_group_alias` [S1][S2] | **No** — `{alias: group}` or `{model, hidden}` | yes by default (`hidden: true` to hide) | pure renames, typos, "move this name later", `route:urgent` shorthands |
| `routing_groups` | `router_settings.routing_groups[].group_name` [S5] | strategy per group, not request params | group name is callable as a model name | pool-wide strategy overrides |
| tags | `litellm_params.tags` + `enable_tag_filtering` (+ `tag_routing_prefix`) [S4] | selects *among* deployments of one group | n/a | per-request hints (see below) |
| wildcard | `model_name: "provider/*"` [S2][S3] | inherits the deployment | matched names resolve | catch-all; **avoid** here (see shadowing) |

Resolution is ordered and deterministic: `specific_deployment` → deployment id →
**alias** → routing group → configured group → `litellm_params.model` → wildcard →
`default_deployment` / `default_fallbacks` [S2]. Two properties the fleet needs:

* An alias request **still reports the requested name** in headers/logs —
  "for an alias or a routing group, that model group is the requested name, so
  headers and logs show what the caller asked for while the deployments come from
  the target" [S2]. This is exactly the requirement-3 "which alias resolved to
  which deployment" record, and it also means `model_group` metrics label = the
  alias, `model_id`/`api_base` = the backend [S10][S11].
* This replaces llama-swap's bare-id→`peers:` resolution 1:1 in shape; the
  `pipeline-models` addressing law ("every client addresses the bare id")
  survives unchanged **iff** the alias names survive (EXPLORE §4).

### Recommended alias config shape (per-agent, thinking budget injected)

Because `model_group_alias` cannot carry params, an alias that needs its own
defaults must be its **own group** over the same `api_base`:

```yaml
# config.yaml  (Git-owned; ArgoCD applies it)
model_list:
  # --- raw lane deployments: one per radiance lane Service (spine port 8000) ---
  - model_name: lane-flash-next-lc
    litellm_params:
      model: hosted_vllm/qwen3.8-flash-next-radiance-long-context
      api_base: http://gpu-radiance-long-context.default.svc.cluster.local:8000/v1
      api_key: "none"
      timeout: 7200
      stream_timeout: 7200
      rpm: 600                       # enables weighted picks (S1)
    model_info:
      max_input_tokens: 524288       # REQUIRED for Q5 checks; local ids report null (S30)
      supports_reasoning: true       # declare capabilities; null/false by default for local ids (S30)

  # --- per-agent aliases over the SAME backend, differing only by defaults ---
  - model_name: "route:planning"
    litellm_params:
      model: hosted_vllm/qwen3.8-flash-next-radiance-long-context
      api_base: http://gpu-radiance-long-context.default.svc.cluster.local:8000/v1
      api_key: "none"
      reasoning_effort: medium       # alias default; client override wins (S32)
      max_tokens: 32000
      timeout: 7200
      stream_timeout: 7200
    model_info:
      max_input_tokens: 524288

  - model_name: "route:code"
    litellm_params:
      model: hosted_vllm/qwen3.8-flash-next-radiance-long-context
      api_base: http://gpu-radiance-long-context.default.svc.cluster.local:8000/v1
      api_key: "none"
      reasoning_effort: low
      timeout: 7200
      stream_timeout: 7200
    model_info:
      max_input_tokens: 524288

  # --- pure renames (no param change needed) stay cheap ---
router_settings:
  routing_strategy: simple-shuffle
  model_group_alias:
    "route:runner": "route:code"     # listed on /v1/models unless hidden: true (S1)
    "route:flash-local": "lane-flash-next-lc"
  enable_pre_call_checks: true       # see Q5
```

*Param-injection caveats to design around:*

* `reasoning_effort` / thinking budget **can** be forced per alias via
  `litellm_params` — a maintainer states a `litellm_params` value "acts as the
  default already unless an explicit override is passed by client" [S32]. To
  **force** it regardless of the caller, add
  `litellm_params.additional_drop_params: ["reasoning_effort"]` so the caller's
  value is dropped before the deployment default applies [S17] — *proposed
  combination, UNCONFIRMED, must be probed in dev (it depends on drop-vs-default
  ordering)*.
* Do **not** rely on `model_info.default_reasoning_effort` — open bug: never
  injected into chat bodies [S33].
* `model_info.reasoning_effort_levels` + `reasoning_effort_rounding` let an alias
  clamp a caller's effort onto levels the lane actually accepts (radiance's ladder
  is a small vocabulary), and rounding is per-deployment [S31]. This is the cleanest
  "the alias owns the thinking budget" mechanism.
* Unknown-model risk: for ids absent from the cost map, capability flags are
  null/false and `thinking`/`reasoning_effort` can be refused with
  `UnsupportedParamsError` unless `model_info.base_model` / supported-params are
  declared or `litellm_settings.drop_params: true` is set [S17][S30] (issue #27717
  pattern). Declare `model_info` explicitly for every lane; do not rely on
  inference.

### `/v1/models` exposure — the `includeAliasesInList` parity

Groups and non-hidden `model_group_alias` entries are both listed on
`/v1/models` (and `/v1/model/info`, `/v1/model_group/info`) by default [S1], so
Open WebUI's picker and Pictaria keep working — the llama-swap
`includeAliasesInList: true` law has a direct LiteLLM equivalent. Two notes:

* **cf-178 duplicate-id law (EXPLORE §9) transfers.** LiteLLM resolves the *first
  matching* kind in a fixed order [S2]; two groups with the same name is a config
  error and a wildcard group (`openai/*`) is checked *after* configured groups, so
  a wildcard can silently swallow a name that a later edit removes. Keep one
  canonical spelling per id and assert uniqueness of every exposed `model_name` +
  alias in a test — mirror `test_peer_uniqueness.py`'s shape.
* Local ids report `max_input_tokens: null` to `/v1/model/info` unless declared
  [S30]; OpenCode's `limit.context` is declared-vs-resolved per
  `pipeline-models`, so declare `model_info.max_input_tokens` on every lane and
  let a test assert it equals the `.opencode/opencode.jsonc` rung (262144 /
  524288 / 1048576).

### Colon-suffixed names (`x:tags`, `x:caption`)

`model_name` is an opaque dict key and no character restriction is documented;
`:` is special only inside `tag_routing_prefix` for **request tags**, not model
names [S4]. **UNCONFIRMED** end-to-end (LiteLLM's provider-prefix parsing splits on
`/`, not `:`) — probe `GET /v1/models` + one completion with a colon alias before
committing to `qwen3-vl…:caption` shapes.

### Tag routing vs aliases — where each fits

Tags are per-*request* selection inside one group (`metadata.tags`, or the
`x-litellm-tags` header), with default-tag pools, `!` denylists, `&` required-AND,
`allow_fail_open`, and optional `tag_routing_prefix: "route:"` [S4]. Two cautions
for this fleet: (a) once `tag_routing_prefix` is set, **every unprefixed tag stops
routing** [S4] — a global footgun if anything later relies on plain tags; (b) tag
routing needs callers to send tags, and OpenCode sends a model id, not tags. So:
**aliases for the stable per-agent contract (card requirement 1); tags only for
operator-side experiments** (e.g. pin one session's traffic to a candidate lane
without touching configs). Note `tag_regex` matches only `User-Agent` and is
explicitly *not* a security boundary [S4] — so it cannot implement "the research
agent gets the thinking lane" from client metadata.

---

## Q2 — Hot swap: reload paths, durability, auth, what GitOps can automate

### The candidate paths, with what actually happens

| Path | Mechanism | Applies | Survives pod restart | Needs | Verdict |
|---|---|---|---|---|---|
| **Git → ConfigMap → reloader restart** (today's shape, EXPLORE §5) | ArgoCD updates the ConfigMap; `reloader.stakater.com/auto` restarts the pod; proxy reads YAML at boot [S3][S23] | on restart | **yes** (Git is the source) | reloader annotation + **directory** mount, not `subPath` (EXPLORE gotcha 2) | **THE GitOps-authored path.** Cost: in-flight streams die on each swap |
| ConfigMap directory mount, **no restart** | — | never | yes | — | **does not exist.** LiteLLM has no YAML watch in production [S36][S38]; the AWS guide patches the deployment precisely because "the pods won't automatically reload the configuration" [S49] |
| `--reload` CLI flag | uvicorn watches the config dir/basename (added 2026-05) and **restarts the worker** [S37] | immediately (as a restart) | yes | dev flag; reviewer-labelled dev-only [S37] | not a production swap path; same restart cost, less control |
| **Admin/Management API + Postgres** (`store_model_in_db: true`) | `POST /model/new`, `PATCH /model/{id}/update`, `POST /model/delete`, `/config/update`, `/key/*`, `/team/*` [S34][S35] | new requests, **no restart**; each pod converges via a 30 s poll [S23] or Redis pub/sub push (v1.108+, [S39]) | **yes** — rows live in Postgres | Postgres (+ `LITELLM_SALT_KEY` to encrypt creds), master key; optional Redis for fast convergence | **THE zero-downtime swap path**, at the price of a DB + a second source of truth |
| Hybrid (YAML models + DB extras) | both | mixed | mixed | both | **explicitly discouraged** by the docs ("choose one source of truth") and the merge rule is a trap: a DB model with a YAML-equal `model_name` is *added alongside* it (load-balanced with it), never replacing it [S3][S34][S35] |

Ownership law that changes an operator's mental model (since **v1.103.0**) [S3][S35]:
any key the YAML declares in `general_settings` / `router_settings` /
`litellm_settings` / `environment_variables` is **file-owned** — a UI or
`/config/update` write to it returns **400** with a `resolution` naming the file.
Keys the YAML omits are DB-owned. Before v1.103.0 it was reversed (DB won), so a
pin-old image behaves the other way [S3].

### Auth / admin-token shape

* `general_settings.master_key: os.environ/LITELLM_MASTER_KEY` — **the proxy
  refuses to start when it is unset, empty, or a known unsafe value**; it must
  start with `sk-` [S17][S23]. Admin API calls and Admin-UI login are master-key
  (`proxy_admin`) authenticated [S34][S48].
* Per-consumer **virtual keys** (`/key/generate`) are the intended client
  credential (per-key budgets/models/limits, spend) — **DB required**; without a DB
  a keyed request fails `No connected db.` [S24][S25].
* Secrets in YAML use `os.environ/VAR` [S3] → in this repo those envs come from an
  ExternalSecret/Bitwarden, matching the `charts/qdrant` simple-with-key idiom
  (EXPLORE §6). `credential_list` lets one named credential be reused across
  deployments [S3]. DB-stored provider credentials are encrypted with
  `LITELLM_SALT_KEY` and **cannot be decrypted after a salt change** [S34].
* Consequence for this fleet: llama-swap runs `apiKeys: []` today (EXPLORE §1).
  LiteLLM with a master key means **every** consumer needs a bearer token —
  project `.opencode/opencode.jsonc` (ours), machine-global `~/.config/opencode`
  (**owner leg U-5 shape, no agent edit**), in-cluster Open WebUI
  (`services/gpu/prod/values.yaml` open-webui block), the cross-cluster
  `peers.strata` hop, Pictaria/Open WebUI model lists. Plan a key per consumer
  (or one shared token + the allowlist) and keep the public host's crowdsec +
  user-allowlist middlewares as the real gate for `/v1`.

### What an in-cluster GitOps flow can automate — recommendation

**Stage 1 (recommended default): config.yaml is the only truth; swap = commit +
ArgoCD sync + reloader restart.** Stable, auditable, matches every hard rule in
AGENTS.md, no DB. Cost per swap: one pod restart. Mitigate with
`strategy.maxSurge=1/maxUnavailable=0` (the old pod keeps serving until the new
one passes `/health/readiness`), accept that streams on the old pod die, and keep
restarts off the critical path by making the *alias* surface stable — that is
literally the owner's intent on the card ("agent rules written ONCE against stable
aliases; the layer under them stays experimentable").

**Stage 2 (only if hand-tuning must be restart-free): add Postgres +
`store_model_in_db: true`.** Then the owner (or a script) retargets an alias via
`PATCH /model/{id}/update` with no restart [S34][S35], and the change survives
pod restarts because it is a DB row. Costs: a CNPG cluster (the `charts/n8n`
medium-tier pattern is the in-repo reference), a migration Job (the official chart
has `migrationJob.hooks.argocd` for exactly this [S20]), spend-log growth to
prune, and — the sharp edge — **the API can no longer change any setting the YAML
declares, and a DB model that duplicates a YAML name silently load-balances
against it** [S3][S34][S35]. If stage 2 lands, declare routing keys in the DB
(omit them from YAML) or accept YAML-owns-it 400s.

Either way, a swap-path test should assert the *observed* route (`x-litellm-model-id`
response header [S13]) rather than the config text.

---

## Q3 — Priority / queueing: does the 9/5/1-style ladder survive? (No — redesign)

**Direct answer: `body.priority` does not survive the proxy, and LiteLLM's own
priority semantics are inverted relative to radiance.**

1. **LiteLLM priority is lower-is-better**: "Priority - The lower the number, the
   higher the priority: e.g. `priority=0` > `priority=2000`" [S7]. The fleet's
   ladder is **higher-wins** (9 urgent → 2 background; ranks never stolen,
   `.opencode` named no-cheap-queue amendment, EXPLORE §4).
2. **`priority` is consumed, never forwarded.** The scheduler path resolves the
   priority and strips it: the regression tests assert
   `test_zero_priority_is_scheduled_and_not_forwarded` and `"priority" not in
   upstream_body_for(wire, marker)` [S9]. Historically it *was* forwarded and broke
   calls ("Unrecognized request argument supplied: priority") [S8]. So radiance —
   which *does* read a body `priority` (that is how today's ladder works) — will
   receive **no priority at all** through a LiteLLM front.
3. The queue is **admission control, not engine scheduling**: `poll()` returns
   True "if there's healthy deployments … OR if request is at top of queue" [S7].
   Once any deployment is healthy, LiteLLM forwards immediately and the request
   joins the *backend's* FIFO in whatever order it arrived. Nothing in LiteLLM can
   reorder work already queued inside radiance. Feature is labelled **BETA**, and
   only `/v1/chat/completions` / `/v1/completions` / `/queue/chat/completions`
   honour it (`/v1/responses`, `/v1/messages`, `/v1/embeddings` ignore it) [S7].
4. `litellm_params.order` is **failover** priority ("order=1 takes all traffic
   while any of it passes the filters; order=2 sees traffic only when every
   order=1 failed") [S5][S6][S15] — not a queue position. And mixing ordered and
   unordered deployments in one group silently strands the unordered ones ("give
   every deployment of a group an order, or give none of them one") [S6].
5. Two more knobs that are *not* class lanes: `router_settings.default_priority`
   (the priority every request without one takes [S9]) and the v1.112.0 "opt-in
   priority queues hold async non-streaming chat requests when a deployment
   returns **429 or 529**" [S41]. Redis is required for a cross-replica queue [S7].

### What the 3-class ladder must become

Today the ladder is two halves (EXPLORE §4): client `body.priority` trio rows +
server-side per-peer `setParams priority` floors. Under LiteLLM the honest mapping
is **class → alias/deployment, with the engine's value injected downstream**:

```yaml
model_list:
  - model_name: "route:code-urgent"
    litellm_params:
      model: hosted_vllm/qwen3.8-flash-next-radiance
      api_base: http://gpu-radiance.default.svc.cluster.local:8000/v1
      api_key: "none"
      extra_body: { priority: 9 }      # radiance's higher-wins scale, proxy-side (S43)
      timeout: 7200
      stream_timeout: 7200
    model_info: { max_input_tokens: 262144 }
  - model_name: "route:code"
    litellm_params:
      model: hosted_vllm/qwen3.8-flash-next-radiance
      api_base: http://gpu-radiance.default.svc.cluster.local:8000/v1
      api_key: "none"
      extra_body: { priority: 5 }
      timeout: 7200
      stream_timeout: 7200
    model_info: { max_input_tokens: 262144 }
  - model_name: "route:code-low"
    litellm_params:
      model: hosted_vllm/qwen3.8-flash-next-radiance
      api_base: http://gpu-radiance.default.svc.cluster.local:8000/v1
      api_key: "none"
      extra_body: { priority: 1 }
      timeout: 7200
      stream_timeout: 7200
    model_info: { max_input_tokens: 262144 }
```

| Option for the class ladder | Config shape | Keeps higher-wins ladder? | Cost / risk |
|---|---|---|---|
| **A. Class = alias over the same lane + injected `extra_body.priority`** (above) | 3 groups per lane, `extra_body: {priority: N}` | **Yes at the engine** (radiance still sees 9/5/1), no inside LiteLLM | Config bloat (tri×lanes); the client's own `priority` is now *ignored by the proxy* so "client-sent priority wins" (`.opencode` law) is **lost** — class becomes the alias's property; `extra_body` aliasing bugs are open [S42]; must verify litellm doesn't also treat the injected `priority` as its own scheduler value (it should not — injection happens post-scheduler, but **probe**) |
| B. Class = LiteLLM scheduler priority (translate 9→0, 1→2000) | client sends `x-litellm-priority` or body `priority`, `default_priority` per router | **No** — only orders admission when no deployment is healthy; nothing reaches radiance's queue [S7][S9] | BETA; inverts meaning; 400 on non-integer; ignored on `/v1/messages`+`/v1/responses`; needs Redis for multi-pod |
| C. Class = separate lanes/replicas + `order` | `order` per deployment [S6] | No — `order` is failover, not queueing | Wastes capacity; strands unordered siblings if mixed [S6] |
| D. Drop classes entirely (single alias per role) | smallest config | No | Loses cf-143's isolation guarantee that an urgent agent never queues behind cheap work |

**Recommendation:** **A**, and simultaneously retire the `body.priority` trio rows
in the client catalogs (the three rows per model collapse into three alias names —
which is exactly the cf-178 "one edit here plus the config files" model-move
story). Add a validation that asserts the injected `priority` actually arrives at
the lane (capture the upstream body, or check radiance's own queue metrics),
because S42's open bugs mean `extra_body` is not a rock-solid channel yet.

**What breaks / must be re-documented:** `pipeline-models` §"Class-lane table"
(card `Priority` 1–3 → urgent 8, unset → 4, etc.) and the "server-side floors sit
on the peers `filters.setParams priority?`" sentence both describe llama-swap
mechanics that stop existing. `.opencode/opencode.jsonc` trio rows whose only
difference is `body.priority` become dead weight (and worse: actively inverted —
a client sending 9 would be *lowest* priority in LiteLLM's own queue if any queue
engages). Also `tests/pipeline-models/surface.sh` (M1/M7) pins the routes table
shape and will need updating alongside.

---

## Q4 — Metrics, logging, Grafana (requirement 3)

### `/metrics` (Prometheus) — enable + names that carry what this card needs

```yaml
litellm_settings:
  callbacks: ["prometheus"]
  require_auth_for_metrics_endpoint: false      # else /metrics needs a Bearer key (v1.85.0+) [S10]
  # prometheus_emit_stream_label: true          # opt-in; changes cardinality (S10)
  prometheus_metrics_config:                    # label allow-list to keep cardinality sane [S10]
    - group: "proxy_metrics"
      metrics: ["litellm_proxy_total_requests_metric", "litellm_proxy_failed_requests_metric"]
      include_labels: ["requested_model", "model_group", "model_id", "status_code"]
```

Per the metrics reference [S10] (labels are the load-bearing part for this card):

| Need | Metric | Labels to use |
|---|---|---|
| Requests per **alias**, incl. status | `litellm_proxy_total_requests_metric_total` | `requested_model`, `model_group`, `status_code`, (`stream` opt-in) |
| Failures + why | `litellm_proxy_failed_requests_metric_total` | `exception_status`, `exception_class`, `route`, `model_group` |
| Alias → **deployment** traffic split | `litellm_deployment_total_requests` / `…_failure_responses` | `model_group` × `model_id` × `api_base` (this is the per-lane view, `api_base` = the lane Service host) |
| **Token counts** | `litellm_input_tokens_metric_total`, `litellm_output_tokens_metric_total`, `litellm_total_tokens_metric_total` | `model_group`, `requested_model`, `model_id` |
| **Fallback events** | `litellm_deployment_successful_fallbacks_total`, `litellm_deployment_failed_fallbacks_total` | `model_group`, `api_base`, … |
| Deployment health (which lane is up — the resting-lane question) | `litellm_deployment_state` | `model_id`, `api_base` |
| Latency SLO / TTFT / queue wait | `litellm_request_total_latency_metric`, `litellm_llm_api_latency_metric`, `litellm_llm_api_time_to_first_token_metric`, `litellm_request_queue_time_seconds`, `litellm_overhead_latency_metric`, `litellm_in_flight_requests` | as above |
| Cost | `litellm_spend_metric_total` | local lanes price at $0 unless you add pricing keys [S29] — treat spend as meaningless here; tokens are the number |

Notes: `litellm_requests_metric` is deprecated [S10]. Counters arrive with the
`_total` suffix [S46]. Because the aliases are model *groups*, `model_group` gives
per-alias aggregation for free — but per the resolution semantics an alias request
reports the **requested** name as its group [S2], so `model_group` = alias and
`model_id`/`api_base` = resolved backend [S10][S11]. That is exactly requirement 3's
"which alias resolved to which deployment", in Prometheus, with no database.

**Ops gotchas for this repo:** (a) `/metrics` is auth-gated by default → either set
`require_auth_for_metrics_endpoint: false` or add the Bearer to the scrape (the
repo's D-8 pattern is pod annotations: `monitoring.annotations: true` +
`k8s.grafana.com/scrape` + `metrics.portNumber`, `charts/radiance/values.yaml`
:394-418 — annotations there cannot carry an Authorization header, so the
no-auth option is the one that fits, gated by NetworkPolicy/cluster-internal
scrape); (b) with `--num_workers > 1`, metrics need
`PROMETHEUS_MULTIPROC_DIR` or a separate metrics port, and were **broken
v1.110.0–1.112.x, fixed in v1.113.0** [S40] → pin ≥1.113.0 or run 1 worker; (c)
there is **no** `monitoring:` block precedent gap to fear — copy radiance's pair
(EXPLORE §5: the router is not scraped today, zero `llama_swap*` series).

### Official Grafana dashboards

* **No official grafana.com (gnetId) dashboard.** LiteLLM maintains **two JSON
  dashboards in the repo**: an "All Prometheus Metrics" dashboard (one panel per
  metric family, grouped by theme) and a compact **v2** (request rate, failures,
  latency, remaining-request/token gauges per model group) [S10].
* Path conflict to resolve when pinning a raw URL: the docs say
  `cookbook/litellm_proxy_server/grafana_dashboard/` [S10]; current `main` has
  `litellm/integrations/prometheus_helpers/grafana_dashboards/{dashboard_all_metrics,dashboard_v2}/grafana_dashboard.json`
  (and a CI test fails if a dashboard references a metric the proxy cannot emit)
  [S46]. Pin the **tag-scoped** raw URL of the version you deploy, per the repo's
  existing raw-URL+`# renovate:` pattern (`vllm-*`, `radiance` dashboards,
  EXPLORE §7).
* Grafana.com **24965** "LiteLLM Prometheus Metrics" exists but is third-party
  (published by an individual, rev 2 2026-03-12) [S46] — usable as a starting
  point, not authoritative.
* House-style fallback: `radiance-fleet` is inline `json:` in
  `services/monitoring/prod/values.yaml` ("no upstream project publishes this
  dashboard") — a small LiteLLM panel set (requests/tokens/errors by
  `model_group`, `model_id` split, fallback events, `litellm_deployment_state`)
  fits that existing escape hatch and needs no renovate annotation (EXPLORE §7).

### Request-level logging (Loki)

* `litellm_settings.json_logs: true` puts the proxy's logs on **stdout as JSON**
  (Loki ingests via pod logs, exactly like today's `logToStdout: "proxy,http"`)
  [S12]. `request_correlation_in_logs: true` stamps every line with
  `trace_id`/`session_id` (also honouring W3C `traceparent`/`baggage`) — that is
  the Loki join key [S12]. No ANSI colors when stdout is not a TTY [S12].
* The rich per-request record is **`StandardLoggingPayload`**, delivered to
  **callbacks** on terminal events: `model` (requested), `model_group`,
  `model_id`, `api_base`, `prompt_tokens`/`completion_tokens`/`total_tokens`,
  `response_cost`, `completionStartTime` (TTFT), `request_tags`,
  `model_parameters` (where the applied reasoning budget/params show up),
  `status_fields`, `error_information` [S11]. Reasoning-budget-as-applied is
  therefore observable, satisfying "thinking/reasoning budget applied" from card
  requirement 3.
* **Honest limitation:** the docs describe `json_logs` as logging the request as
  JSON and the full payload as the callback object [S11][S12]; the per-request
  token/deployment record in a queryable store otherwise means **Postgres
  `LiteLLM_SpendLogs`** [S25] or a logging integration. So for a DB-less stage 1,
  the plan must pick one of: (i) metrics-only routing/token/fallback visibility
  (covers the stated AC: per-alias visibility + token counts + fallback events,
  all present as metrics [S10]); or (ii) a small **custom `CustomLogger`**
  callback that emits one JSON line per request to stdout with
  `{model_group, model_id, api_base, tokens, reasoning params, fallback}` → Loki
  [S13][S11]. (ii) is a `.py` mounted into the image/config dir (`callbacks:
  custom_callbacks.proxy_handler_instance`) — a real, documented extension point,
  but note v1.113.0's breaking rule that a dotted path naming an *instance*
  breaks startup for **guardrail** paths (callbacks still name the instance) [S13][S40].
* Cross-check for humans: `x-litellm-call-id`, `x-litellm-model-id`,
  `x-litellm-model-api-base` on every response [S13]; `x-litellm-priority` echoes
  the queue priority it was served at [S7].
* **Cardinality warning (the real risk here):** the failure/traffic metrics carry
  ~13–15 labels including `client_ip` + `user_agent` [S10]. With 8 lanes × ~8 alias
  groups × per-IP labels this series count can blow up the TSDB (the radiance lanes
  already hold ~660 series). Plan on `prometheus_metrics_config` label allow-lists
  from day one [S10], and count series in the acceptance test.

---

## Q5 — Context-threshold routing — **RESEARCH ONLY, owner decides**

### Does LiteLLM do it natively? Yes, as a pre-call candidate filter + a reactive fallback

1. **Proactive filter:** `router_settings.enable_pre_call_checks: true` +
   `model_info.max_input_tokens` per deployment → "filter out deployments with
   context window limit < messages for a call"; a request over the limit raises
   `ContextWindowExceededError` with `Model=…, Max Input Tokens=…, Got=…`
   [S14][S15]. **`enable_pre_call_checks` is mandatory** — "Without it, requests
   are sent to the provider regardless of input token count" [S14].
2. **Reactive fallback:** `litellm_settings`/`router_settings.context_window_fallbacks:
   [{"route:code": ["route:code-longcontext"]}]` fires on a
   `ContextWindowExceededError` (from the provider or the check) and **takes
   precedence over later `order` levels and generic `fallbacks`**; if the matching
   chain is exhausted the request **errors** rather than continuing the original
   chain ("include every desired backup in the matching context chain") [S14].
3. **Who counts the tokens:** pre-call checks need a count, and as of **PR #49764
   (merged 2026-11-25)** LiteLLM counts pre-call context-window tokens **with each
   deployment's tokenizer** [S16]. Per model you can pin
   `model_info.custom_tokenizer: {identifier, revision, auth_token}` (a HuggingFace
   tokenizer) [S3]; without it, models absent from the cost map fall back to
   LiteLLM's estimate (tiktoken family). Local radiance ids are **not** in the cost
   map, and hosted-vLLM entries report nulls unless declared [S29][S30].
   → **Exact default for `hosted_vllm/qwen3.8-…` is UNCONFIRMED; measure it.**
4. There is also a newer **auto-routing** surface ("Routing resolves first. The
   router picks a tier… enforcement … depends on
   `router_settings.enable_pre_call_checks: true` and on a window being declared
   or resolvable for the tier deployments") [S51]. It is
   beta-era and not needed for a 3-rung ladder — mention only.

### Cost / latency of counting on big prefills

Not documented as a benchmark — reasoning + cited mechanics, **flag unconfirmed
and measure**: tokenizing a 200k-token prompt server-side per candidate is
materially more expensive than today (llama-swap forwards and lets the engine
reject). Mitigations that are documented: pre-call checks only run when you turn
them on [S14]; `optional_pre_call_checks`/`enable_pre_call_checks` are separate
from routing strategies [S47]; the HF tokenizer path is per-deployment and cached
after load but costs an image-local download (and a HF token, cf. the repo's
`secret-hf-token.yaml` precedent). A cheap middle ground: declare the windows
(rungs 262144/524288/1048576) and let the **estimate** do the filtering, accepting
tokenizer-vs-engine drift on a Qwen vocab (estimates from tiktoken can under- or
over-count by ~5-15% for CJK/agent-JSON — not measured here).

### Failure modes that matter in *this* fleet (the loud-502 law)

* Resting lanes run **replicas 0** (only `gpu-radiance-long-context` and
  `gpu-radiance-q435` boot today — EXPLORE §8). Their Service has **no endpoints**.
  llama-swap neither health-checks nor hides peers → a request that reaches a
  resting lane answers a **loud 502**, and `pipeline-models:109-111` plus pipeline
  prose *depend* on that.
* LiteLLM's defaults change that shape, in a specific order: connection error →
  sibling **retries** (`num_retries` default 2) → possibly **cooldown**
  (`cooldown_time` default 5 s; 429 cools immediately) → then `order` walk → then
  `fallbacks` / `context_window_fallbacks` → error only when everything is
  exhausted (`max_fallbacks` default 5) [S6][S14][S15][S17][S19]. So with
  fallbacks configured, **a resting lane becomes invisible and slow**, not loud:
  the caller gets a 200 from another lane after several timeouts' worth of waiting.
* Background health checks are **off by default**; with
  `background_health_checks` + `enable_health_check_routing` a dead lane is
  removed proactively, and — critically — **if every deployment is unhealthy the
  filter is bypassed** and traffic keeps flowing so requests fail anyway ("the
  router keeps trying") [S19]. `litellm_deployment_state` shows the state [S10].
* Implication: the loud-502 law survives **only** if health-check routing stays
  off and the class/rung groups carry **no** cross-rung `fallbacks`/
  `context_window_fallbacks` (or explicit `fallbacks: []` per the request-level
  semantics). That is a deliberate, quotable config choice, not an accident.

### Decision table (Q5) — recommendation is framed as an owner decision

| # | Option | Config shape (sketch) | Routes by context size? | Token-count cost | Resting-lane behaviour | Ops/GitOps fit | Verdict |
|---|---|---|---|---|---|---|---|
| 1 | **Client-side rung selection (today's model): one alias per rung**, client/catalog declares `limit.context` | 3 groups with `model_info.max_input_tokens` = 262144/524288/1048576; no fallbacks | **Yes, by the caller** (`route:*` vs `-long-context` vs `q435`), already the cf-178 route table | **zero** (proxy never counts) | unchanged **loud 502** if no fallbacks; loud-502 law preserved | perfect: aliases are stable, edits are Git | **Recommended default.** Matches card req 1's alias intent and pipeline prose |
| 2 | **Native pre-call filter inside one group** (mixed-rung deployments behind ONE alias) | `enable_pre_call_checks: true` + both rungs as deployments of the same `model_name`; no fallbacks | Yes, transparently: the 262144 candidate is filtered out for a big prompt | per-request count of the whole prompt (tokenizer/estimate) [S16] | big prompts skip resting small lanes; small prompts can still hit a resting lane → 502 after retries | one alias is elegant, but a *silent* capacity jump between rungs (different quality/model) is invisible to the caller | **Optional guard**; use to *prevent* oversize→small-lane errors. Accept the count cost; verify the tokenizer actually loads offline [S3][S29] |
| 3 | **Reactive `context_window_fallbacks` (small→large)** | `context_window_fallbacks: [{"route:code": ["route:code-1m"]}]` | Yes, after a failure | only on the error path | **hides** resting lanes; chain-exhausted ⇒ error; latency = retries + hop [S14] | Git-friendly | **Not now** — it violates the loud-502 doctrine and doubles tail latency on failure; revisit if the fleet stops scale-to-zero |
| 4 | LiteLLM scheduler/queue or tag-based tiering for size | tags/`x-litellm-tags` per request | No — sizes aren't a routing key | zero | n/a | needs clients to send tags (OpenCode can't) | reject |
| 5 | Turn everything on (2 + 3 + health checks) | — | Yes | per-request count + health probes + fallback hops | **fully hides** lane state; all-unhealthy safety net still errors [S19] | most moving parts, most drift | reject for stage 1; this is the shape that would break pipeline prose |

**Recommendation to put in front of the owner:** ship **Option 1** (aliases per
rung — it is the alias work anyway, at zero marginal cost) plus
`enable_pre_call_checks: true` **only as a guard** if a live probe shows the
counting cost is negligible for a 200k prompt on this hardware; keep
`context_window_fallbacks` **empty** so a resting lane stays a loud 502 and
`pipeline-models` keeps meaning what it says. Revisit only when (a) the counting
cost is measured, and (b) the fleet stops resting lanes at replicas 0.

---

## Q6 — Deployment shape: official chart vs house-style chart; is Postgres required?

### What the official surface actually is (it moved in 2026)

* **Two charts, one new.** The componentized **`litellm`** chart at
  `ghcr.io/berriai/litellm/chart` (`targetRevision "1.0.0"`) is the current
  official one; PR #43330 (merged 2026-11-11) "single chart with monolith mode and
  shared image, **remove litellm-helm**" [S20][S50]. The older
  `deploy/charts/litellm-helm` (OCI `oci://ghcr.io/berriai/litellm-helm`,
  Bitnami-Postgres subchart) self-describes as **"community maintained"** [S22].
* Default mode is **microservices**: `gateway` :4000 (LLM traffic), `backend`
  :4001 (management API + UI backend), `ui` :3000; `monolith.enabled: true` runs
  one proxy and ignores `backend.*`/`ui.*` [S20][S21].
* Its documented prerequisites are **Postgres + Redis provisioned before
  install**, four Secrets (`litellm-master-key-secret/master-key`,
  `litellm-writer-secret`, `litellm-redis`, `litellm-env` incl. `LITELLM_SALT_KEY`),
  a schema **migration Job** with explicit ArgoCD hook handling
  (`migrationJob.hooks.{helm:false,argocd:true}`), K8s ≥1.25, Helm ≥3.8 [S20].
  Postgres is "Required for the proxy's auth and tracking features", Redis
  "Required once you run more than one instance" [S21]. Images:
  `ghcr.io/berriai/litellm` (mirrored at `docker.litellm.ai/berriai`),
  `litellm-database` bundles Prisma; pin a tag, not `:latest`/`lts` [S21][S23].

### Does anything on this card require Postgres?

| Card requirement | Needs Postgres? | Evidence |
|---|---|---|
| 1. Per-agent aliases | **No** — `model_name` groups + `model_group_alias` are YAML | [S1][S3] |
| 2. Runtime swap | **No for restart-based; yes for no-restart CRUD** (`/model/new` etc. "require `store_model_in_db`") | [S34][S35] |
| 3. Logging + Grafana graphs | **No** — Prometheus callback covers per-alias requests, tokens, fallbacks, deployment state; JSON stdout for Loki | [S10][S11][S12] |
| 3b. Queryable per-request spend/usage table | **Yes** (`LiteLLM_SpendLogs`; `disable_spend_logs` opts out) | [S25] |
| Virtual keys per consumer / budgets | **Yes** — `No connected db.`; budgets fail open without a DB | [S24][S25] |
| Admin UI (`/ui`) | **Yes** (DB accounts, `proxy_admin` login) | [S34][S48] (community guides state the same) |
| Anthropic `/v1/messages`, audio, embeddings, streaming | No | [S7][S18][S26][S27] |

So: **requirement (3) does not force the DB leg.** Only a *no-restart* swap path
(2), spend tables, virtual keys or the UI do.

### Decision table (Q6)

| # | Shape | Brings | Postgres/Redis | GitOps fit | Ops cost | Verdict |
|---|---|---|---|---|---|---|
| A | **`charts/litellm` on bjw-s app-template (house style), config-only**: ConfigMap (dir mount) + stakater reloader + `LITELLM_MASTER_KEY` ExternalSecret, 1 replica, `hostNetwork`-free, D-8 scrape pair, no PVC | aliases, routing, `/metrics`, JSON logs, long timeouts | **none** | best: chart + appset + proxy trio + `custom-values/gpu` for the master key (the trio's 4th leg), everything diffable in ArgoCD; matches `helm-chart-creation` skill step-2 tree | no UI, no keys, swap = pod restart | **Recommended stage 1** |
| B | Official chart, **`monolith.enabled: true`**, existing/own Postgres | Admin UI, virtual keys, spend logs, **no-restart model CRUD**, migration Job | Postgres **required**; Redis if >1 replica | good but foreign to this repo's chart style; ArgoCD hook tuning for the migration Job; renovate must track chart `targetRevision` | DB lifecycle (CNPG leg like `charts/n8n`), salt-key immutability, spend-log retention | **Stage 2** if restart-free tuning is wanted |
| C | Official chart, microservices (gateway+backend+ui) | same as B + independent scaling | Postgres + Redis | overkill for one homelab front; 3 workloads + 2 hosts, `/ui` vs `/v1` ingress split (EXPLORE §6 TODO) | highest | reject |
| D | Official **`litellm-helm`** (community, superseded) | legacy monolith + Bitnami Postgres | Postgres (subchart) by default | conflicts with the repo's "no vendored subcharts, app-template only" habit; upstream says community-maintained and it was removed as a separate chart | | reject |
| E | House chart + **Redis only** (no Postgres) | shared router state, cross-pod rate counters, faster config-sync | Redis only | small (an in-cluster redis is cheap here) | Redis without a DB buys config-sync only if the config is DB-owned | hold; revisit with B |

### Sizing / startup notes for a DB-less single replica

* LiteLLM is a pure proxy here — **no PVC, no GPU claim** (same posture as the
  current router, and the `llama-swap` models PVC must not be touched, EXPLORE
  gotcha 1).
* Python/uvicorn: docs recommend `--num_workers 1` for predictable behaviour and
  warn that background jobs register **per worker** [S23]; with one worker and no
  DB the job set is nearly empty. Keep `LITELLM_JOB_ROLE` unset.
* Probes: `/health/readiness` (docs show `initialDelaySeconds: 120` for the
  DB/migration case; DB-less start is much faster) and `/health/liveness`;
  `/health` runs backend checks — **with health checks off it is cheap**, but it
  can ping lanes and pull resting lanes' behaviour into the proxy's own status
  [S19][S23]. Pin this in the chart's probe config deliberately.
* Startup egress: the proxy fetches the model cost map from
  `raw.githubusercontent.com` at startup and on a schedule; for a node with no/limited
  egress set `LITELLM_LOCAL_MODEL_COST_MAP=True` (bundled map) or
  `LITELLM_MODEL_COST_MAP_URL`; local ids are unmapped either way, so requests
  price at $0 unless per-deployment pricing keys are declared [S29].
* Timeouts (the 2 h question, also Q7): `litellm_settings.request_timeout` default
  **6000 s** < the fleet's 7200 s client budget → set `router_settings.timeout`/
  `stream_timeout` (or per-deployment `timeout`) ≥ 7200 and keep the inherited
  `default-llama-timeouts` ServiceTransport (`responseHeaderTimeout: 0`) [S17][S18].
* Rollout: `maxSurge: 1 / maxUnavailable: 0` so a config swap never blanks the
  front; in-flight streams on the old pod still die.
* Chart version: brand-new chart ⇒ `version: Y.M.1` at the current stamp, never a
  hand-bump after (AGENTS.md hard rule; EXPLORE gotcha 8).

---

## Q7 — OpenAI-surface parity with what llama-swap serves today

| Surface | LiteLLM status | Notes / action |
|---|---|---|
| `/v1/models` | ✅ lists model groups **and** non-hidden `model_group_alias` entries, plus `/v1/model/info`, `/v1/model_group/info` [S1] | Satisfies the `includeAliasesInList` law (EXPLORE gotcha 3) and `pipeline-models` discovery-first (a live `/v1/models` probe stays authoritative). Add a test asserting every route name + lane id appears exactly once (cf-178 uniqueness law) |
| `/v1/chat/completions` streaming | ✅ incl. SSE; `stream_options`, `reasoning_content` handling | Set `stream_timeout`/`timeout` explicitly; since v1.94.0 `stream_timeout` caps **inter-chunk** gaps, so a too-low value kills long thinking streams [S18]. `LITELLM_MAX_STREAMING_DURATION_SECONDS` exists (default None) as a hard cap [S17] |
| Deep prefill with no first token (the reason `headerTimeout: 7200000` exists) | ⚠️ two knobs: LiteLLM's own **default `request_timeout` = 6000 s** (below 7200 s!) and optional `litellm_params.keepalive_seconds` which sends SSE `: ping` comments during silence [S17][S18] | Raise the timeouts **and** consider `keepalive_seconds`; with a ping sent the response is already 200, so later errors arrive as SSE frames, not HTTP statuses [S18]. The umbrella ServiceTransport (`responseHeaderTimeout: 0`) is inherited by every service in the `gpu` umbrella, so Traefik is already permissive [EXPLORE §6] |
| Headers | ⚠️ client headers are **not** forwarded upstream by default [S45] | If anything (Pictaria, Open WebUI) relies on a header reaching the engine, enable selective forwarding per model group [S45] |
| `/v1/embeddings` | ✅ (`hosted_vllm` lists `/embeddings`) [S26] | declare `model_info.mode: embedding`; `enforce_supported_endpoints` can stop chat calls to it [S34] |
| `/v1/audio/transcriptions` (whisper children today) | ⚠️ **not a documented first-class provider path for llama.cpp's server.** The vLLM provider page claims `/audio/transcriptions` [S26]; the audio page's provider list is API-vendor based [S27]; community evidence says `custom_openai/<model>` + `api_base: …/v1` forwards the multipart request to a self-hosted OpenAI-compatible ASR [S28] | **UNCONFIRMED for `whisper-server`.** Probe with one real wav before promising a whisper alias; worst case keep whisper outside the front (a separate route), since Pictaria/Open WebUI hit it directly. Note LiteLLM rewrites `response_format` to `verbose_json` in the OpenAI whisper path to get `duration` for cost [S52] — a self-hosted server may reject that |
| `:tags` / `:caption` filterPresets (Pictaria) | ❌ **no native response-shaping equivalent** | What LiteLLM *can* do per alias: different default params (`max_tokens`, `reasoning_effort: none`, `response_format`), `additional_drop_params` to strip a caller param, `enforce_supported_endpoints`, and custom guardrail/plugin classes for real output rewriting [S4][S17][S34][S40]. Rewriting the *text* (llama-swap `filterPresets`-style trimming/regex) is **not documented** — mark as the parity gap; options are (i) keep the presets client-side in Pictaria, (ii) a custom guardrail/plugin [S40], (iii) keep llama-swap for the vision children only |
| Reasoning/thinking param pass-through + budget stripping | ✅ `reasoning_effort` (`none…max`), `model_info.reasoning_effort_levels`, `reasoning_effort_rounding` (`up`/`down`), `DEFAULT_REASONING_EFFORT_*_THINKING_BUDGET` envs, `additional_drop_params`, `allowed_openai_params` [S17][S31] | This is a *better* version of `filterPresets` for the budget axis: an alias can clamp/round/downgrade a caller's effort to what the lane offers. Unknown-param refusals are the trap for local ids → declare `model_info` capabilities [S30] |
| Anthropic-compatible `/v1/messages` (OpenCode speaks both) | ✅ served; it is a first-class route (priority header ignored there; timeouts enforced since v1.94.0; `previous_response_id` now 400; v1.113.0 400s `container`/`top_k`/`inference_geo` when routing to OpenAI models) [S7][S18][S34][S40][S41] | Only needed if the `gpu-ai` provider (or OpenCode's anthropic lane) is pointed at it. `reasoning_effort` rounding applies on `/v1/messages` too [S31]. Test `count_tokens` separately |
| Priority / queue | ❌ inverted + consumed (see Q3) | [S7][S9] |
| Auth surface | ⚠️ master key required to boot; virtual keys need Postgres [S17][S24] | The router is keyless today; every consumer needs the token |

**Endpoint-count parity:** llama-swap's front today is a plain OpenAI-compatible
proxy. LiteLLM's own surface is much wider (`/v1/responses`, `/v1/messages`,
`/v1/audio/*`, `/v1/embeddings`, `/v1/rerank`, management APIs, `/queue/...`)
[S4][S7][S26][S40] — that is a larger exposed attack surface on a host that is
public (`llama.spencerslab.com`) with crowdsec + user-allowlist middlewares and a
documented `/ui/`-vs-`/v1` SSO TODO (EXPLORE §6). Since a DB-less stage 1 has no
working Admin UI, the clean posture is: public host serves **only** the inference
routes, management routes stay cluster-internal, and `NO_DOCS=true` +
`NO_OPENAPI=true` disable the Swagger/ReDoc surfaces [S3, "Restrict all API
documentation for production/air-gapped deployments"]. Non-admin pass-through lockdown (`allowed_passthrough_routes`)
matters on ≥1.113.0 [S40].

---

## Perspectives and contradictions (storm method)

**Perspectives that shaped the questions** (each is a lens with a stake, not a
persona): the **GitOps platform owner** (config authority must be Git; anything
that puts truth in a database is a drift source); the **inference-scheduler
engineer** (the only queue that matters is the engine's, so a proxy-side queue is
cosmetic); the **observability/SRE reader** (metrics are the only zero-dependency
truth; watch cardinality); the **consumer-integration engineer** (OpenCode, Open
WebUI, Pictaria and the peer hop must not notice the swap); the **cost/latency
skeptic** (token counting per request, DB migrations, and startup egress are the
hidden bills).

**Direct clashes found in the sources:**

1. *"Hot-swap exists" vs "you cannot reload the config".* The Management-API doc
   says model changes apply "with no proxy restart" [S35]; issue #964's maintainer-
   adjacent comment says flatly that a config-file deployment "cannot reload it
   dynamically" [S38]; `POST /config/reload` 404s [S36]; `--reload` restarts the
   worker and is dev-labelled [S37]. **Resolution:** both are true about different
   storage. Git-owned ⇒ restart (fine, plan for it). DB-owned ⇒ no restart (pay for
   Postgres). The planner must pick one and say so in the plan, because the docs
   themselves warn that mixing them creates two truths and the merge rule makes a
   DB model *add* rather than replace [S3][S34].
2. *Dashboard location and identity.* Docs [S10] vs code [S46] disagree on the
   path; and the only grafana.com hit is third-party [S46]. **Resolution:** pin the
   tag-scoped raw URL from the code path you deploy, or go inline-`json:` like
   `radiance-fleet` (EXPLORE §7). Do not put a gnetId for LiteLLM in
   `services/monitoring`.
3. *Priority: "supported" vs "useless here".* The scheduler page advertises proxy
   `priority` support [S7] while the code tests prove it is not forwarded and the
   scale is inverted [S9] [S8]. **Resolution:** Q3's Option A.
4. *Reasoning defaults: documented-ish vs broken.* `model_info.default_reasoning_effort`
   is advertised by a warning but never injected [S33]; the working route is
   `litellm_params` + `reasoning_effort_levels` [S31][S32]. **Resolution:** never
   use `default_reasoning_effort`; put the value in `litellm_params` and assert it
   on the wire in a test.
5. *`extra_body` as an injection channel* is used in practice [S43] but two
   open bugs show the deployment's `extra_body` being aliased/clobbered [S42].
   **Resolution:** acceptable for stage 1 with an explicit test that the injected
   value reaches the lane; do not build the class ladder on it without that test.

**Blind spot none of the sources address:** nobody documents the interaction of
*many model groups all pointing at the same `api_base`* (the alias fan-out this
card needs) — no guidance on per-`api_base` concurrency limits
(`max_parallel_requests` is per deployment, so N aliases over one lane = N
independent caps [S6]) nor on health/`rpm`/`tpm` accounting double-counting the
same backend. Plan to bound it with per-deployment `max_parallel_requests`/`rpm`
sized as lane_budget / n_aliases, and to verify with a load probe.

---

## Implications for the plan (what the planner should decide differently)

1. **Chunk 1 = the alias/route table, not the chart.** The card's value is the
   alias layer (cf-178's structural fix). Design the alias names to *match the
   existing `route:*` names in `pipeline-models`* so the addressing law survives
   untouched, and keep class lanes as aliases (Q3 Option A) — the catalog's 8
   `body.priority` trios retire in the same change, with `tests/pipeline-models/surface.sh`
   (M1/M7) updated in lockstep.
2. **Pick config-only + reloader as stage 1 and write the Postgres step as an
   explicit, separate, owner-approvable chunk** (Q6 table A vs B). Say plainly in
   the plan that the "hot swap" AC is then satisfied by *sync-and-restart*, that
   in-flight streams die, and that zero-downtime swapping requires the DB chunk.
3. **Secrets leg is mandatory**: `LITELLM_MASTER_KEY` (+ `LITELLM_SALT_KEY` only if
   the DB lands) ⇒ `OVERRIDE_VIA_CUSTOM_VALUES` + `custom-values/gpu/prod-values.yaml`
   UUID + ExternalSecret (EXPLORE §6 trio becomes a quartet). This is the one
   place the swap forces edits in owner-held surfaces (machine-global opencode
   config, Open WebUI env) — sequence those as owner legs.
4. **Chart details decided by evidence, not habit**: D-8 scrape pair +
   `require_auth_for_metrics_endpoint: false`; ≥ **v1.113.0** pin (Prometheus fix);
   `--num_workers 1`; `PROMETHEUS_MULTIPROC_DIR` only if workers >1; directory
   mount for the ConfigMap; timeouts ≥7200 with `stream_timeout` explicit;
   `LITELLM_LOCAL_MODEL_COST_MAP=True` if egress is flaky; probes that do not
   trigger per-lane health pings; `maxSurge: 1`; `version: Y.M.1`.
5. **Do not enable health-check routing or cross-rung fallbacks without a doctrine
   decision** — they silently revoke the loud-502 law that pipeline prose quotes
   (`pipeline-models:109-111`). Put that in `DECISIONS.md`.
6. **Metrics-cardinality guard from day 1**: `prometheus_metrics_config` label
   allow-lists + a series-count check in the validation list; drop `client_ip`/
   `user_agent` from the allow-list.
7. **Validation ("Commands") for this repo** (no unit-test suite): `helm lint` /
   `helm template` on `charts/litellm` + grep-trio checks + golden ConfigMap-data
   extract-and-render recipe (EXPLORE §9) adapted to the LiteLLM config; a render
   assertion that every alias/`model_name` is unique and that declared
   `max_input_tokens` equals the `.opencode` `limit.context`; a live probe set for
   `/v1/models` visibility, alias→deployment resolution
   (`x-litellm-model-id`), injected-`priority` arrival, audio, and the
   pre-call-check counting cost. `docker build` is not applicable (no image build —
   upstream image, pinned tag).
8. **Cutover is per-consumer, three legs** (EXPLORE §3): project `.opencode`
   baseURL, in-cluster Open WebUI `openaiBaseApiUrl`, and the gpu-ai ingress
   `ai-llama-swap`/`llama` hosts that the `peers.strata` hop depends on. Keep the
   old llama-swap front running (parallel) until the probes are green; what
   "retires" on this card is the public route, not the router pod, unless the owner
   says otherwise.

---

## Open questions (for coord / the owner)

1. **Owner decision (card req 4 / Q5):** adopt Option 1 (aliases per rung, proxy
   blind to size), or Option 1+2 (also `enable_pre_call_checks` as a size guard)?
   Needs the measured cost of counting a ~200k prompt with the estimate vs a pinned
   `custom_tokenizer`.
2. **Owner decision (Q3):** confirm that class becomes an alias property (client
   `body.priority` ignored) and that the 8 `body.priority` trios are deleted from
   `.opencode` catalogs in this change — or keep llama-swap alive for the class
   ladder, which defeats the card.
3. **Owner decision (Q6):** accept sync-and-restart as the swap path (no DB), or
   fund Postgres + `store_model_in_db` for zero-restart tuning?
4. **Is a master key acceptable on the public host**, given today's keyless
   `/v1`? Which consumers get which key, and who edits the machine-global
   `~/.config/opencode` (`gpu-ai`) entry — owner leg.
5. **Whisper/Pictaria parity:** does `/v1/audio/transcriptions` through LiteLLM
   work against `whisper-server` (and does the `verbose_json` rewrite break it)?
   Live probe; if it fails, does Pictaria point at the lane directly?
6. **Does radiance accept an injected `priority` in the body when it arrives via a
   proxy hop** (the field is already in use, but the value range 0–255 vs the
   fleet's 0–9 ladder should be confirmed against the engine's own schema)?
7. **Unconfirmed items to close in dev:** colon-suffixed alias names end-to-end;
   `additional_drop_params` + `litellm_params` default interaction (force-thinking
   case); the default tokenizer used for pre-call checks on `hosted_vllm` local
   ids; whether a `model_info.max_input_tokens`-only config (no cost map entry) is
   honoured by the filter; series count at the planned alias fan-out.

---

RESULT
status: DONE
chunk: research
files_changed: [/home/coder/SpencersLab/.agents/worktrees/cf-179-feat-implement-litellm/.agents/plans/2026/2026-12-cf-179-feat-implement-litellm/RESEARCH.md]
commands_run: [storm_run.py init => pass (scaffold created in the skill dir, then removed — no repo edit kept, per role rule "no repo edits besides RESEARCH.md"), global-searxng not needed (websearch/webfetch used instead) => n/a, docs.litellm.ai + GitHub source reads x ~12 => pass]
deviations: Used the built-in websearch/webfetch instead of the global-searxng MCP (same role capability: live web retrieval, and every claim is cited to a fetched source). Kept the STORM method (perspectives → grounded interviews → contradiction map → reliability notes folded into Sources + Contradictions) but did not leave the intermediate storm-runs/ files in the tree, because the ticket rule allows only RESEARCH.md as a write.
friction: docs.litellm.ai serves illustrative model names ("gpt-6-luna", "gpt-6.1-sol") that do not exist upstream, so several pages needed a second read against the GitHub source/PRs to separate behaviour from decoration; also two real doc-vs-code drifts found (Grafana dashboard path; default_reasoning_effort) and both are recorded above rather than smoothed over.
open_questions: See the Open questions section — the three load-bearing ones are (a) Q5 owner decision on pre-call context checks (needs a token-counting cost probe), (b) confirmation that class lanes become alias properties and the body.priority trios are deleted, (c) whether a mandatory master key on the public /v1 host is acceptable, which is also an owner leg for the machine-global opencode config.
next_suggested: Run agent-plan against CARD.yaml + EXPLORE.md + this RESEARCH.md, with the Q5 and Q6 decision tables as the explicit plan-time owner questions (batched into the single plan-question round), and stage the work as: alias/config + house-style DB-less chart + trio/custom-values wiring, with the Postgres zero-restart swap path as a separate follow-on chunk.
