Voice stack for Home Assistant: Pipecat voice bot on **gpu**, wyoming-openai and Home Assistant wiring on **dev**, with the LiteLLM voice groups renamed Speech/Voice → Speak/Listen. Non-board run (no WeKan card); plan_status `complete`, review-full **APPROVED** on head `37e0ce60e`.

CI fix — `37e0ce60e` declares `httpx[http2]==0.29.0`, `loguru==0.7.3` and `mcp[cli]==2.4.1` in `containers/pipecat/requirements.txt`, resolving the quality-gate (aislop) RED on `b61623f6f` (run #3423: undeclared imports in `containers/pipecat/bot.py`).

## Per-chunk summary

- **C01 — `38d9313a4` LiteLLM Speech/Voice → Speak/Listen, HA DB credential fill.** Renamed both `model_name` and `model_info.id` (`voice-*`/`speech-*` → `listen-*`/`speak-*`) in `charts/litellm/values.yaml`, re-pinned the litellm test blast radius and the `pipeline-models` skill (source + generated twin), and filled all three Home Assistant Postgres keys in `custom-values/dev/prod-values.yaml` with the owner-handed Bitwarden id `f850f03a-eeb6-4984-98e6-b529016195b8` (one id serves all three, per the file comment).
- **C02 — `7742e4101` wyoming-openai chart + dev wiring.** New app-template chart `charts/wyoming-openai` (ExternalSecret, `STT_MODELS`/`TTS_MODELS` env) plus the `services/dev/prod/values.yaml` chart and proxy entries, pointed at the Listen/Speak groups via ai-router. ClusterIP-only, stateless (no PVC).
- **C03 — `0f068face` Pipecat container, chart and gpu wiring.** New `containers/pipecat` (`bot.py`, Pipecat 1.19.0 `Settings` shape; Radiance realtime STT direct, ai-router TTS/LLM, HA MCP client supporting both Bearer and OAuth PKCE), new `charts/pipecat` with three fresh `bitwardenIds` keys, and the `services/gpu/prod/values.yaml` chart + public `voice.spencerslab.com` ingress entries. Image `:main` + `pullPolicy: Always` (brand-new container; pin to a calendar tag after the first build).
- **C04 — `b61623f6f` Home Assistant voice runbook.** `.agents/notes/ha-voice-runbook.md` documents the owner-side HA UI steps (Wyoming add, LiteLLM conversation agent, Fallback Assist pipeline, MCP Server integration) and the decided endpoint/auth shape. No repo-side HA runtime config is claimed.

## Validation results (review-full, 2026-12-23)

- `helm lint` — 3 charts (litellm, wyoming-openai, pipecat): pass; `helm template` renders clean (only the 5 pre-existing appset/custom-values sentinel lines, unchanged from base).
- `pytest charts/litellm/tests` — 115 passed; `pytest tests/pipeline-models` — 25 passed.
- `pytest charts/wyoming-openai/tests` — 11 passed; `pytest charts/pipecat/tests` — 10 passed; `pytest containers/pipecat/tests` — 15 passed, 1 skipped (`docker build => no-daemon, CI-deferred` — the designed passing shape; the Forgejo `build-containers.yaml` run on this PR is the build proof); `pytest tests/voice-pipecat-ha` — 8 passed.
- `rulesync generate --check` — clean. Trio greps confirm chart + proxy entries for wyoming-openai (dev) and pipecat (gpu).

## Open items — OWED deploy smokes and OWNER-MINT legs

These are not claimed passing and block a live deploy; they are owner/deploy-side legs, not code gaps:

- [ ] **Q2 deploy smoke (C04):** Pipecat → HA reachability from a gpu-cluster pod — `https://home-assistant.scifi.farm:8123` + MCP `/api/mcp`. No gpu→dev precedent exists in-repo; record the outcome, do not invent an alternative host.
- [ ] **Q3 deploy smoke (C04):** HA MCP auth against `/api/mcp` (Streamable HTTP) — Bearer long-lived token (`HA_TOKEN`) first, OAuth 2.0 PKCE fallback if rejected. `bot.py` carries both shapes; the smoke settles which one the live HA accepts.
- [ ] **Q4 deploy smoke / AC5 (C02):** wyoming-openai → LiteLLM Listen/Speak groups — curl ai-router `/v1/audio/transcriptions` and `/v1/audio/speech` with the group names from a dev-cluster pod. Fallback on failure: bare rows (`qwen3-asr-1.7b` / `ming3-tts-0.5b`).
- [ ] **OWNER-MINT — pipecat Radiance key:** `custom-values/gpu/prod-values.yaml` `pipecat-radiance-key` is `<PLACEHOLDER: OWNER-MINT>`; mint a fresh Bitwarden LOGIN item (Q8: never reuse existing gpu litellm/Radiance items) and hand the UUID.
- [ ] **OWNER-MINT — pipecat LiteLLM/ai-router key:** `pipecat-litellm-key` is `<PLACEHOLDER: OWNER-MINT>`; mint fresh and hand the UUID.
- [ ] **OWNER-MINT — pipecat HA voice token:** `pipecat-ha-voice-token` is `<PLACEHOLDER: OWNER-MINT>`; mint fresh and hand the UUID. The three pipecat ExternalSecrets stay NotReady until then, by design.
- [ ] **OWNER-MINT — wyoming-openai key:** `custom-values/dev/prod-values.yaml` `wyoming-openai` is `<PLACEHOLDER: OWNER-MINT>`; mint the fresh Bitwarden item and hand the UUID.

Deferred / out of scope (recorded in DECISIONS.md): wy-satellite / Pi-client hardware legs (follow-up; no upstream project by that name), NetworkPolicies (owner override: skip), Radiance fleet / LiteLLM `model_list` work beyond the two group renames.

## Open questions

- [x] Q1 rename scope (model_info.id too, or model_name only?) — why: full blast radius of the rename
  - [x] both — rename model_name AND model_info.id (taken, owner batched round)
  - [ ] names-only
- [ ] Q2 Pipecat→HA reachability (gpu→dev shape) — why: no gpu→dev precedent in-repo; the shape must be smoke-proved, not assumed
  - [x] LAN host + MCP/REST — `https://home-assistant.scifi.farm:8123` + `/api/mcp` (taken; deploy smoke OWED above)
  - [ ] HA-side pull (rejected)
- [ ] Q3 HA MCP auth — why: Bearer on `/api/mcp` is upstream-unverified; the smoke settles it
  - [x] Bearer long-lived token first (taken; OAuth PKCE fallback in bot.py; deploy smoke OWED above)
  - [ ] OAuth PKCE only
- [ ] Q4 wyoming_openai→LiteLLM groups — why: group addressing is inferred from OpenAI-compat paths only
  - [x] Listen/Speak groups via ai-router (taken; bare-row fallback named; AC5 smoke OWED above)
  - [ ] bare rows only
- [x] Q5 Pipecat auth — why: token shape for v1
  - [x] single shared token, one Bitwarden item (taken)
  - [ ] per-satellite tokens
- [ ] Q6 TTS voice — why: unsettled by design; owner circles back once audible
  - [x] first built-in Ming voice as `<PLACEHOLDER: TTS_VOICE>` default (taken as placeholder, NOT settled)
  - [ ] other voice — owner to pick once audible
- [x] Q7 voiceHost — why: public vs cluster-only exposure
  - [x] public `voice.spencerslab.com` (taken)
  - [ ] clusterBase-only
- [x] Q8 pipecat Bitwarden items — why: reuse vs fresh mint
  - [x] mint all three fresh (taken — deviation from the plan's best guess; OWNER-MINT legs OWED above)
  - [ ] reuse existing gpu items + mint HA token only

## Friction

- [x] Coord shell denied + leg-2 not run: no Session origin line, so `coord_session`/worktree could not be recorded from live reads — resolution used: recorded honestly as null/UNRESOLVED in STATE.json; run proceeded uncommitted in place, then committed onto this ticket branch. — fixed
- [x] Bitwarden UUID `f850f03a-eeb6-4984-98e6-b529016195b8` appeared nowhere in the repo (the custom-values/dev comment said it "has not been handed off") — resolution used: C01 filled all three home-assistant keys after verifying the file comment's one-id-serves-all-three rule. — fixed