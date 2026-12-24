# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|coord|human), decision, alternatives rejected, why.

## Conventions
- This is a chat-intake, card-less, board-coord-launched run: uncommitted in place on the landing checkout (`main`, observed fact), no worktree, no commits by this session — worktree mint deferred to the owner (shell denied to coord).

## Decisions
- 2026-12-23 plan: chunk order C01 (renames + HA credential fill) → C02/C03 (independent, id order) → C04 (runbook + wiring docs). Rejected: bundling renames with pipecat wiring (reviewability — the rename has its own testblast radius); rejected: satellite chunk (no upstream project exists under that name; wyoming-satellite is archived — follow-up card, not this plan).
- 2026-12-23 plan: best guesses recorded for all 8 open questions; planning continued on the guesses per the no-questions rule (questions ride the batched round in RESULT).
- 2026-12-23 plan: Planning HITL judgement — the plan touches 3 charts/services (pipecat, wyoming-openai, litellm rename surface + dev wiring), so the `Planning` stop is NOT in the blank defaults; recorded for the coord, not asserted.
- 2026-12-23 plan: pipecat placement on gpu per user override; HA + wyoming-openai on dev per user override. Rejected: single-namespace voice stack (handoff D14 assumption dropped by the override).
- 2026-12-23 coord (batched round): all 8 open questions answered and confirmed — Q1 BOTH (names + model_info.id), Q2 LAN `https://home-assistant.scifi.farm:8123` + MCP `/api/mcp` (no-precedent fact recorded), Q3 Bearer first / OAuth PKCE fallback (bot.py supports both), Q4 Listen/Speak groups via ai-router (bare-row fallback), Q5 single shared token one Bitwarden item, Q6 NOT settled — first built-in Ming voice as `<PLACEHOLDER: TTS_VOICE>` default pending owner's audible check, Q7 public `voice.spencerslab.com`, Q8 MINT FRESH ITEMS.
- 2026-12-23 coord (batched round): Q8 DEVIATION from the plan's best guess — the plan guessed reuse-then-mint; the owner ruled MINT FRESH for all three pipecat items (Radiance key, LiteLLM key, HA voice token). Rejected alternative: reusing existing gpu litellm/Radiance items. Consequence: C03 defines three new `bitwardenIds` keys; `custom-values/gpu` legs carry `<PLACEHOLDER: OWNER-MINT>` until the owner mints.
- 2026-12-23 coord (batched round): plan_status → approved on the owner's batched-round confirmation; Q6 stays an open placeholder inside the approved plan by the owner's own words (circles back once audible) — approved plan, open value.

- 2026-12-23 plan (replan): C01-C04 stay done; rework adds C05 (app-template 5.4.0 on pipecat + wyoming-openai ONLY — repo-wide rides AD-345, AD-252 A-Q21 precedent), C06 (drop the pipecat Radiance token — Radiance is keyless per cf-143 D8; bot.py passes literal api_key="none"; LITELLM_API_KEY leg stays; wyoming-openai keeps its token — it goes through LiteLLM per owner) and C07 (wyoming STT/TTS URLs move from plain values into the ExternalSecret, bitwarden-fields property `url`, immich precedent). Rejected: repo-wide app-template sweep (out of scope); dropping wyoming's token (owner: "If it can go through litellm, I'd rather").
- 2026-12-23 plan (replan): bot.py provenance decision (owner item 4, NO chunk): bot.py is the handoff §8.9 skeleton corrected against Pipecat 1.19.0 upstream source. Pipecat ships NO official container image (Docker Hub pipecat-ai: 0 repos; dailyco/pipecat-base is a deps-only base image, unpinned to 1.19.0) — the in-repo python:3.12-slim + pip pipecat-ai==1.19.0 Dockerfile is the standard pattern. Rejected alternatives: none existed (no upstream image to consume).
- 2026-12-23 plan (replan): plan_status back to "pending" for the replan (rework chunks unapproved); kickoff facts untouched (worktree null / branch main / commits none / session origin UNRESOLVED stand as minted — the worktree/branch/PR facts in the launch are the CURRENT run state, recorded here as context, not written into kickoff).
## Deferred
- wy-satellite / Pi-client legs — follow-up card. Decision note: a Pi client must speak Wyoming (wyoming_openai endpoint), NOT Pipecat's protobuf WS (FastAPIWebsocketTransport is for browser/app clients); wyoming-satellite upstream is archived, the successor is OHF-Voice/Linux Voice Assistant (ESPHome protocol).
- NetworkPolicies — skipped per user override ("we can skip those").
- HA runtime config (Wyoming add, LiteLLM conversation agent, Fallback Assist pipeline, MCP Server integration) — owner-side UI; C04 writes the runbook.
