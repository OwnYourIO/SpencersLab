# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- 2026-12-23 · planner · Q1 rename scope (model_info.id too, or model_name only?) — options: both | names-only — taken: both — resolved (owner batched round)
- 2026-12-23 · planner · Q2 Pipecat→HA reachability (gpu→dev shape) — options: public/LAN home-assistant.scifi.farm + MCP | HA-side pull (rejected) — taken: LAN host + MCP/REST, smoke-tested — resolved (owner batched round; deploy smoke OWED)
- 2026-12-23 · planner · Q3 HA MCP auth — options: Bearer long-lived token | OAuth PKCE — taken: Bearer first, OAuth fallback — resolved (owner batched round; deploy smoke OWED)
- 2026-12-23 · planner · Q4 wyoming_openai→LiteLLM groups — options: groups (Listen/Speak) | bare rows — taken: groups, smoke-test, bare-row fallback — resolved (owner batched round; AC5 smoke OWED)
- 2026-12-23 · planner · Q5 Pipecat auth — options: per-satellite tokens | single shared token — taken: single shared token for v1 — resolved (owner batched round)
- 2026-12-23 · planner · Q6 TTS voice — options: Ming built-in | other — taken: pick one for now (first built-in Ming voice), owner circles back once audible — resolved as placeholder (owner batched round; `<PLACEHOLDER: TTS_VOICE>` unsettled by design)
- 2026-12-23 · planner · Q7 voiceHost — options: voice.spencerslab.com public | clusterBase-only — taken: public voice.spencerslab.com — resolved (owner batched round)
- 2026-12-23 · planner · Q8 pipecat Bitwarden items — options: mint all three | reuse existing gpu items + mint HA token only — taken: mint all three fresh (deviation from best guess) — resolved (owner batched round; owner-mint OWED)