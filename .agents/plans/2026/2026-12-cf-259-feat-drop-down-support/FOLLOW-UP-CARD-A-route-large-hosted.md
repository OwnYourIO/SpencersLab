# FOLLOW-UP CARD A — the hosted `Large` tier (deferred from cf-259 by owner ruling Q14, 2026-12-14)

> **This is not a chunk of this plan.** It is the drafted body of the follow-up card the coordinator creates in **Inbox** (Backlog swimlane) at the Test-Writing boundary, with `parent_id` = AD-259 `_id` `Me5zrCGQdWZ29nWCk` and a `fixes` edge drawn child→parent, carrying AD-259's labels minus `Research` (the `boards` follow-up protocol). It replaces what was chunk C06 when the owner deferred the whole hosted leg.

## Title

`route:large` — the hosted Large tier (OpenRouter qwen/qwen4-max): chart row, secret leg, key mint, egress

## Card body (verbatim source for the card description)

Deferred out of AD-259 by the owner's batched-round ruling Q14 (2026-12-14): the `Difficulty: Large` endpoint is NOT wired in cf-259. `Large` stays a board drop-down OPTION with no served referent, and a Large card resolves to inherit and says so in its RESULT (cf-259 C03).

Owner legs already ruled here, so the next run does not re-ask:

- **Q8, ruled**: ONE hosted alias `route:large` outside the role × variant grid — not ten `route:<role>-large` rows, not the client's built-in `openrouter` provider.
- **Q15, clarified**: "Qwen4 Max" is the model's NAME. It is not an effort-vocabulary question. Carry no `reasoning_effort` default and no client `variants` on the row until the hosted word set is proven — `drop_params: true` protects litellm-known params, not provider-side 400s.

Repo legs (the next run's chunks):

1. `charts/litellm/values.yaml` → one `config.model_list` row: `model_name: route:large`, `model: openrouter/qwen/qwen4-max`, `api_key: os.environ/OPENROUTER_API_KEY`, no `api_base` (the provider default), `timeout`/`stream_timeout` 7200, `model_info.max_input_tokens: 1048576`, `supports_reasoning: true`, and NO `extra_body.priority` (no local queue upstream).
2. `charts/litellm/values.yaml` → `bitwardenIds.litellm_openrouter: OVERRIDE_VIA_CUSTOM_VALUES`; `custom-values/gpu/prod-values.yaml` → the real UUID (the placeholder↔UUID parity arm reddens without it — never commit the placeholder alone).
3. `charts/litellm/templates/secret-litellm.yaml` → one `data:` leg `OPENROUTER_API_KEY` on the `bitwarden-login` store (`property: password`), the existing master-key/salt-key pattern; the pod needs no env change (it already consumes the whole `litellm` Secret via `envFrom`).
4. `charts/litellm/tests/golden/config.yaml` in the same commit (the golden-parity arm), plus a dated hosted-ledger carve-out in `charts/litellm/tests/airouter_testlib.py` so the derived grammar census stays the role × variant product and the hosted row is graded on its own ledger (the `ROUTE_ADDED_*`/`ROUTE_RETIRED_*` pattern).
5. `.opencode/opencode.jsonc` → the `gpu-ai` pick (a new alias costs two committed layers: chart row + client pick), no `variants`.
6. `.rulesync/skills/pipeline-models/SKILL.md` → the `(hosted)` ceiling row gains its pointer and cf-259 C03's `Large` line drops its "no served endpoint" marker; regenerate the mirror.

Owner legs (nothing in Git can mint these):

7. OpenRouter account + API key at `https://openrouter.ai/settings/keys`, with credit — metered, ~$1.425/M prompt · $4.275/M completion, the only metered row the front would carry.
8. A Bitwarden LOGIN item holding the key as the item PASSWORD, house grammar `litellm-openrouter` (cf-179 D34 mint-package discipline).
9. The item UUID for `custom-values/gpu/prod-values.yaml`.
10. Post-deploy: confirm gpu-cluster pod egress to `https://openrouter.ai:443` — a NEW traffic pattern for this workload, which is written today to need no egress at all. No repo change expected; verify, never assume.

Architecture constraints the next run must honour:

- **No fallback edge in either direction.** The 1M rung stays entry-free in `context_window_fallbacks` (D-P43) and the hosted row is never a fallback target: a hosted terminal silently spends money on local overflow, and the `(hosted)` ceiling law is "explicit choice only, never a fallback".
- **Failure modes with no local analogue:** OpenRouter answers `402` insufficient credits and `403` spend-limit. A `Large` pick can fail for billing reasons — worth a comment line on the values row so the next reader is not hunting a lane fault.
- **Spend visibility is degraded** by `LITELLM_LOCAL_MODEL_COST_MAP: "true"`: the bundled cost map predates a 2026-11-17 model, so spend may track at $0. Accepted as a follow-up (cost-map refresh or explicit `model_info` pricing), not a blocker.
- Never hand-bump `charts/litellm/Chart.yaml` (CI owns the ledger); never `kubectl apply` — the fan publishes after merge and ArgoCD applies.

## Provenance

Deferred from [AD-259 Drop Down Support](https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/Me5zrCGQdWZ29nWCk) by owner ruling Q14 in the 2026-12-14 batched plan round. Ruling detail: `.agents/plans/2026/2026-12-cf-259-feat-drop-down-support/2026-12-14-feat-drop-down-support.md` (Answered questions, Q14/Q8/Q15) and the grounding in `RESEARCH.md` R1 (the model's existence, id, pricing, context and connection shape) and R2 §F-R2.4 (the three naming shapes).
