# PLAN: Voice stack — Pipecat + wyoming-openai + HA wiring (Radiance handoff adaptation)
feature: 2026/2026-12-feat-voice-pipecat-ha
card: none — chat intake, no card claimed (board-coord session; the board's only Not Started card AD-185 is the Pipeline Control card, confirmed by get_card). No CARD.yaml.

## Goal

Adapt the Radiance voice-stack handoff to this repo: a Pipecat voice bot on **gpu** (container + chart + ApplicationSet wiring), wyoming-openai and Home Assistant on **dev** (chart/wiring + DB credential fill + owner-side HA UI runbook), with the LiteLLM voice groups renamed Speech→Speak and Voice→Listen per the user override.

## Out of scope (user overrides + scope derivation)

- Radiance fleet work (models, lanes, boot legs) — working, up to LiteLLM.
- LiteLLM `model_list` work beyond the two group renames.
- NetworkPolicies (user: "we can skip those").
- wy-satellite / hardware gates (no upstream project by that name; satellites "(maybe?)" — **follow-up card**, decision note in DECISIONS.md).
- HA runtime configuration (Wyoming add, LiteLLM conversation agent, Fallback Assist pipeline, MCP Server integration) — owner-side UI only in this repo; the runbook (C04) documents the steps.

## Fixed decisions (handoff D1-D14 minus overrides)

Handoff D1-D14 stand EXCEPT the recorded user overrides: D8/D10/D11/D12 kept; D14's NetworkPolicy part dropped (user); the single voice-namespace assumption dropped — Pipecat lives in **gpu** (model proximity), HA/wyoming/live in **dev**. Endpoint scope narrowed to the Speak/Listen groups (Speech/Voice renamed). Do not redesign anything else.

## Chunk order

| id | title | size | wave | depends_on | why the dependency |
|----|-------|------|------|------------|--------------------|
| C01 | LiteLLM group renames + HA DB credential fill | M | 1 | [] | none — two small independent edits |
| C02 | wyoming-openai chart + dev wiring | M | 2 | [C01] | names the Listen/Speak groups in its env; needs the rename landed first |
| C03 | Pipecat container + chart + gpu wiring | L | 2 | [C01] | bot.py batch calls name the Speak group; ingress subdomain shape follows the rename |
| C04 | HA voice runbook + Pipecat→HA wiring docs/tests | M | 3 | [C01, C03] | runbook documents the filled credential (C01) and the running Pipecat's HA reach (C03) |

C02 and C03 are independent of each other — run in id order.

## Commands

- lint: `helm lint charts/litellm charts/wyoming-openai charts/pipecat` (PATH: `export PATH=$HOME/.local/bin:$PATH`)
- render: `helm template charts/wyoming-openai charts/wyoming-openai --set domain=test.example.com --set bitwardenIds.wyoming-openai=test-uuid` (and the pipecat equivalent) — no `OVERRIDE_*` sentinel may appear in output
- test (litellm suite): `pytest charts/litellm/tests` (per-directory; basenames duplicate across suites) + `pytest tests/pipeline-models`
- trio grep: `grep -n "wyoming-openai" services/dev/prod/values.yaml` and `grep -n "pipecat" services/gpu/prod/values.yaml` — chart entry + ingress.subdomains entry both present
- custom-values parity: every new `OVERRIDE_VIA_CUSTOM_VALUES` in a chart has a real UUID in `custom-values/<cat>/prod-values.yaml`
- container: `docker build` is CI-deferred (no daemon in agent sessions) — the designed passing shape is `docker build => no-daemon, CI-deferred` with build-critical base-image facts captured from layer listings; the forge `build-containers.yaml` on the merged branch is authoritative
- docs parity: `rulesync generate --check` after any `.rulesync/skills/pipeline-models` edit (twin regenerated via rulesync, never hand-edited)

## Dev skills

`/helm-chart-creation`, `/container-creation`, `/helm-bjw-s-chart` (repo precedence law in helm-chart-creation: the ANTI-HYBRID app-template-bundle shape, never the standalone common-loader shape).

## Risks / assumptions

- gpu→dev cross-cluster reach has NO repo precedent (EXPLORE §1); C04 owns the reachability decision record.
- HA long-lived-token Bearer on `/api/mcp` is upstream-UNVERIFIED — C04 smoke-tests it.
- wyoming_openai→LiteLLM group addressing is inferred from OpenAI-compat paths only — C02 smoke-tests.
- Planning-tier HITL judgement (recorded): this plan touches 3 charts/services, so the `Planning` Human-in-the-Loop stop is NOT in the blank defaults for a card-less run — recorded here, coord's call at approval.

## Open questions

All eight answered in the owner's batched round (2026-12-23) — confirmed, nothing re-asked. Recorded per entry: question, answer taken, impact.

- **Q1 (rename scope).** Rename `model_info.id` values (`voice-*`/`speech-*`) too, or only `model_name`? — ANSWER: BOTH — rename `model_name` AND `model_info.id` (`voice-*`/`speech-*` → `listen-*`/`speak-*`). Impact: the full testblast radius in EXPLORE §1 stays in C01.
- **Q2 (Pipecat→HA reachability).** gpu-side Pipecat reaches dev HA how? — ANSWER: LAN host + MCP/REST — `https://home-assistant.scifi.farm` (port 8123) + MCP `/api/mcp`, smoke-tested. Impact: C03 bot.py HA client config + C04 smoke; record the no-gpu→dev-precedent fact with the outcome.
- **Q3 (HA MCP auth).** Bearer long-lived token vs OAuth PKCE? — ANSWER: Bearer long-lived token first (`HA_TOKEN`), OAuth PKCE fallback if rejected. Impact: bot.py MCPClient shape must support BOTH.
- **Q4 (wyoming→LiteLLM groups).** Point wyoming_openai at the renamed groups? — ANSWER: yes — Listen/Speak groups via ai-router; bare-row fallback (`qwen3-asr-1.7b` / `ming3-tts-0.5b`) if groups fail. Impact: C02 env wiring + smoke-test.
- **Q5 (Pipecat auth).** Per-satellite bearer tokens vs one shared token for v1? — ANSWER: single shared token, one Bitwarden item. Impact: one ExternalSecret key; per-satellite tokens deferred.
- **Q6 (TTS voice).** Which Ming voice? — ANSWER: owner picks one for now, circles back once it is up and audible — NOT settled. Use the first built-in Ming voice as the default, marked `<PLACEHOLDER: TTS_VOICE>` pending owner confirmation; never present as settled. Impact: bot.py default stays a placeholder.
- **Q7 (voiceHost).** Public host vs clusterBase-only? — ANSWER: public `voice.spencerslab.com` (ingress.subdomains `serviceName: voice`). Impact: C03 ingress entry + client URL.
- **Q8 (Bitwarden items for pipecat).** Reuse existing items or mint fresh? — ANSWER: MINT FRESH ITEMS (deviation from the best guess — recorded in DECISIONS.md). New items for the Radiance key, LiteLLM key and HA voice token; do NOT reuse existing gpu litellm/Radiance items. Impact: C03 defines three new `bitwardenIds` keys + `custom-values/gpu` legs with placeholder UUIDs until the owner mints them.

## Rework (2026-12-23, owner's four follow-up items — grounded in EXPLORE.md's rework scout section)

C01-C04 are done; the rework adds three mergeable chunks, each one dev session, independent of each other (run in id order):

| id | title | size | wave | depends_on | why |
|----|-------|------|------|------------|-----|
| C05 | app-template 5.0.1 → 5.4.0 bump (pipecat + wyoming-openai only) | S | 2 | [] | owner item 1; AD-252 A-Q21 precedent, NOT repo-wide (rest rides AD-345) |
| C06 | drop the Radiance token secret from pipecat (Radiance is keyless) | S | 2 | [] | owner item 2; cf-143 D8 — bot.py passes literal `api_key="none"` |
| C07 | wyoming-openai STT/TTS URLs into the ExternalSecret (bitwarden-fields `url` property) | S | 2 | [] | owner item 3; immich issuer precedent |

Owner item 4 (bot.py provenance — Pipecat ships no official container image; the in-repo Dockerfile is the standard pattern) needs NO chunk: recorded in DECISIONS.md only.

Open questions added by the replan: None — all four items are grounded (EXPLORE rework section).

## Follow-up (2026-12-28 — C11, owner-reported failure)

| id | title | size | wave | depends_on | why |
|----|-------|------|------|------------|-----|
| C11 | HA MCP URL env-configurable — drop the dead :8123 port | S | 2 | [] | owner-reported gpu-pipecat ConnectError: bot.py hardcodes `:8123` but the dev Traefik ingress terminates TLS on 443 — nothing listens on 8123; supersedes the Q2 port fact (host stays, port goes; env-readable) |
| C12 | HA_MCP_URL out of plain chart env — into the pipecat-ha ExternalSecret | S | 2 | [C11] | owner ruling 2026-12-28: HA_MCP_URL must come from a secret (C11's plain-env placement was wrong); bitwarden-uri URI field (base URL) composes both HA endpoints via the ESO template, wyoming C07 precedent |

Open questions added by this follow-up: None — the failure is grounded by the owner's gpu-pipecat log read.
