# HA voice runbook — owner-side UI steps

This runbook is the owner-side record of the decided HA voice shape for
feat-voice-pipecat-ha. Every step below is owner-side, UI only: Home
Assistant runtime configuration is done in the HA web UI, and no
repo-side HA configuration exists — no `configuration.yaml`, and no
Wyoming, conversation-agent, Assist pipeline, or MCP Server config is
managed in this repo. This file documents; it never configures.

Access the HA instance at the LAN host
`https://home-assistant.scifi.farm` (the dev instance,
`dev-home-assistant:8123` in-cluster). The dev Traefik ingress
terminates TLS on 443, so the public host carries no port. The HA
database credential for that instance is already filled repo-side
(see "Credentials"), so no database step is part of this runbook.

## Decided shape

| Fact | Decided value |
|---|---|
| HA host / port | `home-assistant.scifi.farm` (no port — dev Traefik terminates TLS on 443) |
| MCP transport | Streamable HTTP at `/api/mcp` (primary) |
| MCP auth | Bearer long-lived token (`HA_TOKEN`) first; OAuth 2.0 PKCE fallback if rejected |
| STT group | `Listen` (LiteLLM group, via ai-router) |
| TTS group | `Speak` (LiteLLM group, via ai-router) |
| Wyoming endpoint | `wyoming-openai:10300` (ClusterIP, TCP) on dev |
| Pipecat host | `voice.spencerslab.com` (gpu, port 7860) |

The `Listen` / `Speak` names are the post-rename LiteLLM group names
(C01). The ai-router front is `https://ai-router.spencerslab.com/v1`.

## Credentials — where each one is pasted

| Credential | Where the owner creates / pastes it | Repo-side state |
|---|---|---|
| HA database credential | No UI paste. Already filled in `custom-values/dev/prod-values.yaml` on all three `home-assistant` bitwardenIds keys (`home-assistant-pg`, `mcp-pg-grow-assistant`, `mcp-pg-grow-assistant-sensors`) with the owner-handed UUID `f850f03a-eeb6-4984-98e6-b529016195b8` (one id serves all three — landed in C01). Do not re-enter or change it. | Filled (C01). |
| wyoming-openai ai-router key | Bitwarden only: mint a fresh LOGIN item named `wyoming-openai` (password field) and replace the `<PLACEHOLDER: OWNER-MINT>` leg in `custom-values/dev/prod-values.yaml`. The same item must carry a `url` custom field holding the ai-router base URL (`https://ai-router.spencerslab.com/v1`) — the ExternalSecret emits it as `STT_OPENAI_URL` / `TTS_OPENAI_URL`, and stays NotReady without it. Never reuse another consumer's item. Not pasted in the HA UI. | Placeholder, owner-mint owed. |
| LiteLLM conversation-agent key | Pasted by the owner into the `litellm` integration when adding it in the HA UI (step 2 below) — a per-consumer ai-router/LiteLLM virtual key. | No repo-side leg for the HA UI copy. |
| HA voice token (`HA_TOKEN`) | Created by the owner in the HA UI under Profile → Long-lived access tokens, then stored as the password of a fresh Bitwarden LOGIN item (`pipecat-ha-voice-token`) replacing the `<PLACEHOLDER: OWNER-MINT>` leg in `custom-values/gpu/prod-values.yaml`. The chart's ExternalSecret then renders it as both `HA_TOKEN` (the MCP Bearer leg) and `PIPECAT_AUTH_TOKEN` (the single shared WebSocket token for v1). | Placeholder, owner-mint owed. |
| Pipecat Radiance / LiteLLM keys | Bitwarden only: fresh LOGIN items `pipecat-radiance-key` and `pipecat-litellm-key`, replacing the `<PLACEHOLDER: OWNER-MINT>` legs in `custom-values/gpu/prod-values.yaml`. Not pasted in the HA UI. | Placeholder, owner-mint owed. |
| TTS voice | No paste yet. The bot ships the first built-in Ming voice as the `<PLACEHOLDER: TTS_VOICE>` default; the owner picks one once the bot is audible and sets `TTS_VOICE`. Never present the placeholder as settled. | Placeholder, owner pick owed. |

## Step 1 — Wyoming Protocol integration add (owner-side)

1. In the HA UI: Settings → Devices & services → Add integration →
   Wyoming Protocol.
2. Enter host `wyoming-openai` and port `10300`. This is the
   `wyoming-openai:10300` Service on dev (ClusterIP, TCP 10300,
   `WYOMING_URI: tcp://0.0.0.0:10300`, language `en`), pointed at the
   `Listen` / `Speak` groups through ai-router. The Service is
   ClusterIP-only by design — Wyoming clients reach it in-cluster, so
   there is no ingress entry for it.
3. Auto-discovery is noted: HA may surface the Wyoming server through
   discovery, but the manual host + port above is the authoritative
   entry if discovery does not surface it.

This step is for Wyoming clients. HA itself does not need
`wyoming-openai` for its own pipeline — step 2 covers HA's own
STT/TTS through the proxy.

## Step 2 — LiteLLM conversation agent (owner-side)

1. In the HA UI: Settings → Devices & services → Add integration →
   `litellm`. This is the dedicated `litellm` HA integration, available
   since HA 2026.8: a proxy-based conversation agent, STT, and TTS
   integration against an OpenAI-compatible front.
2. Point it at the ai-router front, `https://ai-router.spencerslab.com/v1`,
   and paste the per-consumer ai-router/LiteLLM virtual key (see
   "Credentials"). Use the `Listen` group for STT and the `Speak`
   group for TTS.
3. Set the `litellm` integration as the conversation agent for the
   Assist pipeline in step 3.

`wyoming-openai` is only needed for Wyoming clients (future
satellites, step 1). HA's own conversation agent, STT, and TTS ride
this proxy-based integration instead.

## Step 3 — Fallback Assist pipeline (owner-side)

1. In the HA UI: Settings → the voice-assistant settings → Add a
   pipeline. (The pipeline is an Assist pipeline; the setting is
   owner-side UI only.)
2. Name it `Fallback`. Set the conversation agent to the `litellm`
   integration from step 2, STT to the `Listen` group, and TTS to the
   `Speak` group.
3. Enable `prefer_local_intents`: local intents are tried first, and
   only unmatched utterances fall through to the conversation agent.
   That ordering is the point of a fallback pipeline — do not disable
   it, or every utterance goes straight to the LLM.
4. If the Assist pipeline picker will not offer the `Listen` / `Speak`
   groups, use the bare rows as the fallback instead: `qwen3-asr-1.7b`
   (STT) / `ming3-tts-0.5b` (TTS). This is a deploy-side pick only,
   never a values default.

## Step 4 — MCP Server integration (owner-side)

1. In the HA UI: Settings → Devices & services → Add integration →
   MCP Server.
2. Use the primary Streamable HTTP endpoint
   `https://home-assistant.scifi.farm/api/mcp`. The legacy SSE
   path, `/mcp_server/sse`, is secondary only — use it only if the
   Streamable HTTP `/api/mcp` endpoint is unavailable.
3. Auth is Bearer first: the long-lived access token created under
   Profile → Long-lived access tokens (see "Credentials"), carried as
   `HA_TOKEN` and sent as a Bearer header. If the Bearer shape is
   rejected, the fallback is OAuth 2.0 PKCE with client metadata
   docs. The Pipecat bot carries both shapes (Bearer first, OAuth
   PKCE fallback); the OAuth fallback needs the owner-side initial
   exchange and `HA_OAUTH_CLIENT_ID` / `HA_OAUTH_REFRESH_TOKEN` /
   `HA_OAUTH_CODE_VERIFIER` — those env vars have no chart leg yet,
   so the OAuth path is owed until they are provisioned.

## Pipecat → HA wiring

The Pipecat bot runs on **gpu** (`gpu-pipecat`, namespace `default`,
public host `voice.spencerslab.com:7860`) and reaches HA on **dev**
over the LAN host `https://home-assistant.scifi.farm` — the MCP
client dials `https://home-assistant.scifi.farm/api/mcp` with
Streamable HTTP parameters, Bearer first (`HA_TOKEN`), OAuth PKCE
fallback. Its other legs stay in-cluster or public: realtime STT
goes direct to the Radiance Service DNS on gpu, and LLM/TTS batch
calls go through the public ai-router front.

There is **no gpu→dev precedent** in this repo: before this feature,
no file under `services/gpu/` referenced `scifi.farm` at all. The
bot's HA client is the first gpu→dev consumer, which is why the
reachability and auth smokes below are recorded as owed rather than
assumed. A failed probe is a `NEEDS_INFO` with the observed failure —
not a redesign, and not an invented alternative host.

## Smoke records — OWED, not run

Neither smoke below has been run. Both are deploy-side: they need a
running gpu pod (reachability) and a minted `HA_TOKEN` plus an
ArgoCD-synced pipecat deployment (auth). Record them here as owed —
never claim passing.

- **Reachability smoke (Q2) — OWED.** From a gpu-cluster pod, verify
  `https://home-assistant.scifi.farm` is reachable and that
  `/api/mcp` answers. Outcome: not run in this session (no gpu pod
  access; owner-mint + ArgoCD sync gate the run). If unreachable,
  flag `NEEDS_INFO` with the observed failure and do not invent an
  alternative.
- **MCP auth smoke (Q3) — OWED.** Against `/api/mcp` (Streamable
  HTTP), attempt the Bearer long-lived token (`HA_TOKEN`) first; if
  rejected, walk the OAuth 2.0 PKCE + client metadata docs fallback
  and record which shape the smoke settled on. Outcome: not run in
  this session (no minted token; upstream marks Bearer on `/api/mcp`
  unverified). The bot's fallback order already matches this
  sequence, so a rejected Bearer degrades to OAuth instead of
  failing the pipeline.

A related deploy-side smoke is also owed from C02: from a
dev-cluster pod, curl the ai-router `/v1/audio/transcriptions` and
`/v1/audio/speech` with the `Listen` / `Speak` group names. On
failure the fallback is the bare rows (`qwen3-asr-1.7b` /
`ming3-tts-0.5b`) — a deploy-side flip only, never a values default.

## Re-init — trusted-proxy ConfigMap (C09, owner-side, one-shot)

The chart ships the `http:` block (`server_port`, `use_x_forwarded_for`,
`trusted_proxies: 10.42.0.0/16`) as a read-only ConfigMap shadow over
`/config/configuration.yaml`. HA imports that block exactly once, on
first boot, as a pending trial. The dev instance's existing PVC has
already burned that one-shot window, so shipping the ConfigMap alone
would silently do nothing — the dev instance must be re-initialised
once, below. The dev HA instance is disposable for this leg.

1. Delete the PVC and the HA pod:

   ```sh
   kubectl -n default delete pvc dev-home-assistant
   kubectl -n default delete pod -l app.kubernetes.io/name=dev-home-assistant
   ```

   The PVC name is the release name (`dev-home-assistant`): the PVC
   template renders `{{ .Release.Name }}`.
2. Re-sync `dev-home-assistant` in ArgoCD. Never `kubectl apply` from
   this repo — ArgoCD recreates the PVC and the pod from the chart,
   including the ConfigMap shadow mount.
3. On first boot, HA imports the `http:` block as a **pending trial**.
4. Promote it within **5 minutes** of first boot — in the HA UI
   (Confirm), or over the WebSocket API with `http/config/promote`.
5. If the 5-minute window is missed, the trial reverts to
   `not_promoted` and the block never imports again. Repeat the leg
   from step 1.