# EXPLORE — voice pipecat HA

Two read-only scouts commissioned by the launching coord; both ran under the
main-checkout carve-out (landing checkout is the main checkout on `main`), so
their findings were handed back in-message and persisted here by the plan
session. Do not re-investigate what these sections ground.

## Scout 1 — repo grounding

### LiteLLM voice groups (charts/litellm/values.yaml:713-750, AD-437 C31)

- `Voice` group = `openai/qwen3-asr-1.7b` @ `gpu-radiance-swift-tp1:8000/v1`, `order: 1`, `model_info.id: voice-qwen3-asr-1.7b`.
- `Speech` group = `order: 1` `openai/ming3-tts-0.5b` @ `gpu-radiance-glimmer-q4-tp2:8000/v1` + `order: 2` `openai/breeze-tts-2` @ `gpu-radiance-swift-tp1:8000/v1`; ids `speech-ming3-tts-0.5b` / `speech-breeze-tts-2`.
- `Embedding` group = `openai/qwen3-embedding-4b` @ swift-tp1 (NOT renamed by this plan).
- Groups carry NO `model_group_alias` entries; no `context_window_fallbacks` impact.
- NO external consumers of the group names anywhere — consumers are: `charts/litellm/tests/*` (incl. `golden/config.yaml:310,318,326` — re-capture is a test-session act), `tests/pipeline-models/test_voice_stack_docs.py`, and the pipeline-models skill source `.rulesync/skills/pipeline-models/SKILL.md:360-373` + its generated twin (regenerate via `rulesync generate`).
- Rename touch list: `charts/litellm/values.yaml:719,727,735`; `tests/airouter_testlib.py:188,191,194,831,833`; ~8 test files (`test_ad437_c31_tier_groups`, `test_uniqueness`, `test_alias_surface`, `test_ad441_tier_surface`, `test_ad437_c26_bare_rows`, `test_ad437_c09_rung_revert`, `test_ad437_c05_restructure`, `test_ad401_rows`).

### Radiance target fleet

- Release `radiance-swift-tp1`, Service `gpu-radiance-swift-tp1:8000`, namespace `default`.
- swift pinned; flex entries `qwen3-asr-1.7b`, `breeze-tts-2`, `qwen3-embedding-4b` on swift-tp1; `ming3-tts-0.5b` relocated to `radiance-glimmer-q4-tp2` (gfx1201).
- Realtime rule (pipeline-models voice-stack section): direct `ws://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1/realtime?intent=transcription`, model `qwen3-asr-1.7b`, Pipecat `OpenAIRealtimeSTTService`; batch via LiteLLM.
- Radiance lanes have NO ingress host — cluster-internal only.

### Home Assistant on dev

- `charts/home-assistant` (app-template 5.0.1, `homeAssistant.enabled` gate, default false; dev flips true at `services/dev/prod/values.yaml:247-249`).
- Unconditional: 4 ExternalSecrets, CNPG `pg-home-assistant` + sensors, PVC `dev-home-assistant`.
- 3 `bitwardenIds` keys, all `OVERRIDE_VIA_CUSTOM_VALUES` at `custom-values/dev/prod-values.yaml:126-140`; UUID `f850f03a-eeb6-4984-98e6-b529016195b8` appears NOWHERE in the repo (scout grep: no matches). File comment (lines ~126-138): one id serves all three keys (the chart's ExternalSecrets force the username literals and read only the item password), and the id "has not been handed off" — the user hand-off of 2026-12-23 is the first record of it.
- HA config is owner-side UI only: no configuration.yaml / Wyoming / conversation-agent management in-repo (`services/dev/prod/values.yaml:243-245`).
- HA Service `dev-home-assistant:8123`; ingress `home-assistant.scifi.farm` (LAN-only).

### Placement / trio conventions

- Everything renders into namespace `default`. Trio = `charts/<name>` + `services/<cat>/prod/values.yaml` `charts:` entry + `ingress.subdomains` (+ `custom-values` only when secrets).
- Exemplars: gpu CPU = `searxng` (secret + PVC) / `langflow` (port 7860, public ingress); dev no-ingress = `mosquitto`; dev ingress = `snapcast`. Release/Service = `<serviceName>-<appName>`.

### Cross-cluster reachability

- dev→gpu precedent YES: gptr-mcp `OPENAI_BASE_URL https://ai-router.spencerslab.com/v1`.
- gpu→dev precedent NONE: no `scifi.farm` hits under `services/gpu`.
- ai-router/litellm/llama are public hosts on gpu; the Radiance realtime WS has no public host. Consequence: a dev-side Pipecat would reach the voice stack only via public ai-router batch HTTP; direct WS to Radiance from dev is unreachable today (C32 OQ6 pass-through probe unrun).

### Absence / ingress

- No pipecat / wyoming / voice chart, container or service exists anywhere (confirmed).
- One `ingress.subdomains` entry set in `services/gpu/prod/values.yaml`; `generic-ingress.yaml` renders `<key>.<domain>` (+ public `<serviceName>.<domain>` if set); every gpu Ingress doc carries traefik ServerTransport `default-llama-timeouts@kubernetescrd` (responseHeaderTimeout 0, idleConnTimeout 3600s — the comment at `values.yaml:492` wrongly says 2h). langflow is the 7860 precedent.

## Scout 2 — upstream grounding

### Pipecat 1.19.0 (latest stable; Python 3.11-3.14)

Skeleton corrections for the handoff's `bot.py`:
- `OpenAILLMContext` REFUTED → `LLMContext` at `pipecat.processors.aggregators.llm_context.LLMContext`.
- `PipelineTask`/`PipelineParams` canonical home is `pipecat.pipeline.worker` (`task.py` re-exports, slated removal in 2.0.0).
- OpenAI service constructors use `Settings(model=..., base_url=...)` (model/base_url kwargs deprecated).
- VAD extra is `local-smart-turn` (not `smart-turn`; pulls torch>=2.5, transformers, coremltools). Silero + Smart Turn weights are BUNDLED as ONNX (`src/pipecat/audio/vad/data/silero_vad.onnx`, `.../smart_turn/data/smart-turn-v3.2-cpu.onnx`) — no download step; `onnxruntime` is a core dep; Smart Turn `cpu_count` kwarg default 1.
- `SileroVADAnalyzer` / `VADParams` at `pipecat.audio.vad.vad_analyzer.VADParams`; `LocalSmartTurnAnalyzerV3`; `FastAPIWebsocketTransport`/`Params`; `ProtobufFrameSerializer`; `OpenAILLMService`; `OpenAIRealtimeSTTService` (appends `?intent=transcription`; 24kHz PCM16; default `gpt-realtime-whisper`); `OpenAITTSService`; `MCPClient` at `pipecat.services.mcp_service.MCPClient` (streamable HTTP via `StreamableHttpParameters`; extra `mcp`).
- `allow_interruptions` is LEGACY in 1.x — interruption behaviour is now UserTurnStrategies on the user aggregator.

### wyoming_openai v0.11.0 (2026-12-09), image `ghcr.io/roryeckel/wyoming_openai:0.11.0`

- Env: `WYOMING_URI` (default `tcp://0.0.0.0:10300`), `WYOMING_LANGUAGES`, `STT_OPENAI_KEY`/`STT_OPENAI_URL`/`STT_OPENAI_MODELS`/`STT_OPENAI_STREAMING_MODELS`, TTS counterparts.
- STT → `<base>/audio/transcriptions`, TTS → `/audio/speech`. LiteLLM pointing is INFERENCE only (standard OpenAI-compat paths; no upstream LiteLLM statement) — smoke-test required.
- TTS sentence chunking is wyoming_openai's (yasbd), not Pipecat's.

### HA 2026.12.3

- MCP Server integration: Streamable HTTP at `/api/mcp` (primary) + `/api/mcp/<id>` sets; legacy SSE at `/mcp_server/sse`. Auth is OAuth 2.0 PKCE + client metadata docs; long-lived-token Bearer on `/api/mcp` UNVERIFIED (no explicit bearer path found upstream).
- Wyoming integration: UI host+port, auto-discovery.
- Dedicated `litellm` HA integration exists since 2026.8 (conversation agent/STT/TTS via the proxy) — wyoming_openai is only needed for Wyoming clients. `prefer_local_intents` verified by second source only.

### wy-satellite

- NO upstream project of that name. Shorthand for rhasspy/wyoming-satellite — archived/unmaintained, replaced by OHF-Voice/Linux Voice Assistant (ESPHome protocol). A Pi client should speak Wyoming, not Pipecat protobuf WS (Pipecat's FastAPI transport is for browser/app clients). Satellites are "(maybe?)" — deferred to a follow-up card; decision note only in this plan.
## Rework scout (2026-12-23, ses_d5a842fc9ffeSGsWC6zcbAcInV) — owner's four follow-up items

Grounding for rework chunks C05-C07, persisted by the replan session.

1. **app-template 5.4.0.** Most recent app-template is 5.4.0 (published 2026-12-09); changelog additive-only, no breaking schema changes. AD-252 A-Q21 precedent: touched charts bump now, the rest of the repo rides AD-345. Scope for this ticket: ONLY `charts/pipecat` and `charts/wyoming-openai` (both pin `version: 5.0.1` at Chart.yaml:7 + Chart.lock:4) — NOT repo-wide. Regenerate Chart.lock via `helm dependency update`; tests must stay green.
2. **Radiance is keyless on gpu** (cf-143 D8): charts/radiance has no secret surface; LiteLLM uses `api_key: none` for Radiance rows. The pipecat Radiance token is therefore dead weight: delete `charts/pipecat/templates/secret-pipecat-radiance.yaml` (emits `RADIANCE_API_KEY` at :17/:19), drop `bitwardenIds.pipecat-radiance-key` from `charts/pipecat/values.yaml:4` + its `custom-values/gpu/prod-values.yaml:335` leg, drop the `RADIANCE_API_KEY` env wiring from the chart, and in `containers/pipecat/bot.py:158` pass `api_key="none"` (literal — Pipecat 1.19.0 requires the arg, sends `Bearer none`, Radiance ignores it; matches LiteLLM's convention). The `LITELLM_API_KEY` leg STAYS (ai-router virtual key). wyoming-openai is NOT in the same boat — it goes through LiteLLM, so it keeps its token (owner: "If it can go through litellm, I'd rather").
3. **wyoming-openai URLs from the secret.** `STT_OPENAI_URL`/`TTS_OPENAI_URL` currently sit as plain env at `charts/wyoming-openai/values.yaml:41,43`. Owner wants them out of plain values and into the ExternalSecret, read from the token item's Bitwarden custom field `url` via the namespaced `bitwarden-fields` SecretStore — immich issuer precedent at `charts/immich/templates/secret-immich-sso.yaml:52-59` (`storeRef: bitwarden-fields`, `property:` = the custom-field name). Both emitted keys read `property: url` from the same item; the chart env switches to `secretKeyRef`. The token item must carry a `url` custom field (owner-side leg — record it).
4. **bot.py provenance (no code change).** bot.py is the handoff §8.9 skeleton corrected against Pipecat 1.19.0 upstream source. Pipecat ships NO official container image (Docker Hub `pipecat-ai`: 0 repos; `dailyco/pipecat-base` is a deps-only base image, unpinned to 1.19.0). The in-repo `python:3.12-slim` + pip `pipecat-ai==1.19.0` Dockerfile is the standard pattern — recorded in DECISIONS.md, no chunk.
