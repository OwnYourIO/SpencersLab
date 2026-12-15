# RESEARCH — cf-259 feat-drop-down-support

## R1 — OpenRouter Qwen4 Max endpoint + connection shape

**TL;DR**
- "Qwen4 Max" is NOT aspirational — `qwen/qwen4-max` literally exists on OpenRouter (verified against the live public models API, read 2026-12-14).
- It is hosted-only (no open weights), priced $1.425/M input · $4.275/M output, 1M-token context, so a "Large" tier can only be served by an outbound API connection.
- The LiteLLM connection shape is small and fully precedented in this chart: one `openrouter/qwen/qwen4-max` `model_list` row + `api_key: os.environ/OPENROUTER_API_KEY` + one new Bitwarden LOGIN leg in `secret-litellm.yaml` (the pod already consumes every Secret key via `envFrom`).
- There is **no** OpenRouter connection in any config layer today (litellm chart, `.opencode/opencode.jsonc`, machine-global config) — the scout's finding is confirmed; the only precedent is the kickoff-picker `openrouter/...` rows, which ride OpenCode's built-in provider, not the litellm front.
- Prerequisites are: owner mints an OpenRouter API key (Bitwarden item), a chart config row, a secret leg, a custom-values UUID, golden-test update, and confirmed pod egress to `openrouter.ai`.

### Key findings

**F1 — The model exists, with the literal card name.** [S1][S2][S6]
The public listing `https://openrouter.ai/api/v1/models` answers (fetched 2026-12-14, 469 models):

| field | value |
|---|---|
| id | `qwen/qwen4-max` |
| name | `Qwen: Qwen4 Max` |
| context | 1,000,000 tokens (`top_provider.max_completion_tokens` 131,072) |
| pricing | $1.425 /M prompt · $4.275 /M completion · $0.07125 /M cache-read |
| moderation | `is_moderated: false` |
| params | reasoning, reasoning_effort, structured_outputs, response_format, tools (per model page) [S2] |

Corroboration: the model's own API guide page [S2]; a news item dating its OpenRouter listing to 2026-11-17 at exactly these prices [S6]; third-party trackers repeating id, 1M context and API-only status [S7][S8]. The card's "Qwen4 Max" therefore names a REAL served id — no aspirational-name caveat is needed. Adjacent served ids, in case the planner wants alternates: `qwen/qwen3.8-max-0902` ($2/M in · $6/M out, 1M ctx), `qwen/qwen3.7-max` ($1.475/$4.425), and even `qwen/qwen4-35b-a3b` — the same family the local Swift pack is quantized from [S1]. Weights are not open, so a hosted route is the only way to serve it [S7][S8].

**F2 — No OpenRouter connection exists anywhere today (scout confirmed; one brief correction).** Repo greps, this worktree, 2026-12-14:
- `charts/litellm/values.yaml` — zero `openrouter` occurrences; every `model_list` row (lane:* + route:*) is `hosted_vllm/...` at a `http://gpu-radiance*.svc.cluster.local:8000/v1` api_base with `api_key: none`. No external-provider row has ever existed in the chart.
- `.opencode/opencode.jsonc` — **no `openrouter` provider block** (the launch brief's premise that it "declares an openrouter provider" is inaccurate; `openrouter` is not in `disabled_providers` either). `~/.config/opencode/opencode.json` — zero occurrences (matches EXPLORE.md).
- The genuine precedent is in the pipeline skills: `.opencode/skills/pipeline-kickoff/SKILL.md` and `pipeline-models/SKILL.md` carry `openrouter/qwen/qwen3.8-2.4t-a95b` / `openrouter/qwen/qwen3.8-27b` / `openrouter/qwen/qwen3.8-flash` **picker rows** plus the `(hosted)` route row ("explicit choice only — provider openrouter, never a fallback"). Those resolve through OpenCode's *built-in* `openrouter` provider (client-side, key in the client), NOT through the litellm front. Cite as naming/precedent only — it is not, and does not become, the litellm connection.

**F3 — Connection shape in `charts/litellm` (three small edits + one UUID + golden).**
LiteLLM's OpenRouter provider needs no new "provider block" concept — the provider is selected by the model string prefix `openrouter/` on each `model_list` row; the base URL defaults to `https://openrouter.ai/api/v1` (overridable via `OPENROUTER_API_BASE`) and the credential is read from the `OPENROUTER_API_KEY` environment variable, referenced in config as `os.environ/OPENROUTER_API_KEY` — the docs' own model_list example shows exactly this shape [S3]. Chart-local landing points:

1. **`charts/litellm/values.yaml` → `config.model_list`** (rows live from line 435): one new row, e.g.
   ```yaml
   - model_name: <planner-chosen alias — see Implications>
     litellm_params:
       model: openrouter/qwen/qwen4-max
       api_key: os.environ/OPENROUTER_API_KEY   # no api_base: default openrouter.ai [S3]
       timeout: 7200
       stream_timeout: 7200
     model_info:
       max_input_tokens: 1048576              # the advertised 1M, per the rung-value law
       supports_reasoning: true
   ```
   The root `config:` map is rendered verbatim into the ConfigMap `litellm-config` (`templates/configmap-litellm.yaml`), so no template change is needed for the row itself.
2. **`charts/litellm/templates/secret-litellm.yaml`** — a new `data:` leg `OPENROUTER_API_KEY` on the `bitwarden-login` store (`property: password`), `remoteRef.key: {{ index .Values "bitwardenIds" "litellm_openrouter" }}` — the exact master-key/salt-key pattern already in the file (the house `searxng` login-item precedent is cited there).
3. **`charts/litellm/values.yaml` → `bitwardenIds:`** (line 37): add `litellm_openrouter: OVERRIDE_VIA_CUSTOM_VALUES`; **`custom-values/gpu/prod-values.yaml`**: the real UUID next to `litellm` / `litellm_salt_key` / `litellm_pg` / `litellm_sso` (the trio-parity c4 arm checks the 1:1 placeholder↔UUID pairing — a new placeholder with no UUID entry reddens it).
4. **Pod env: nothing to add.** The container already pulls the whole `litellm` Secret via `envFrom: secretRef` (values.yaml ~line 1737), so `OPENROUTER_API_KEY` arrives automatically once leg 2 lands.

No change to `services/gpu/prod/values.yaml` (the litellm app block needs no new seat) and no proxy entry (the row rides the existing ai-router front).

**F4 — Consequences of the chart's existing posture on a hosted row.**
- `LITELLM_LOCAL_MODEL_COST_MAP: "true"` is set deliberately ("no startup egress dependency; local ids price at $0", values.yaml env block). Effect on a hosted row: the proxy prices from the BUNDLED cost map, which predates a 2026-11-17 model — spend tracking for `qwen/qwen4-max` may land at $0 unless the bundled map already carries it. Not a functional blocker (requests still route); flagged as a caveat, verifiable post-boot. [repo values + S6 for model age]
- `litellm_settings.drop_params: true` is set, so unsupported parameters are dropped rather than erroring — friendly to a third-party upstream [repo values].
- `router_settings.context_window_fallbacks`: every existing source on the 524288 rung hops to `lane:35b-tp1-1m`. A new 1M-rung row takes NO chain entry (the 1048576 rung stays entry-free per D-P43), and nothing should hop INTO it (the ladder's targets are all local lanes; a hosted terminal would silently spend money on local overflow) [repo values D-P38..D-P43 notes].
- **Golden parity**: `charts/litellm/tests/test_config_golden.py` grades parsed-YAML equality against `tests/golden/config.yaml` — any model_list/secret change MUST update the golden in the same commit or the suite reddens [repo TEST_SPEC S1].

### Prerequisite list — "the OpenRouter API connection will need to be set up"

Owner legs (nothing in Git can mint these):
1. OpenRouter account + API key (create at `https://openrouter.ai/settings/keys` [S2]); buy credit (pricing per F1 — a metered hosted endpoint, unlike every current lane).
2. Mint a Bitwarden LOGIN item (house grammar: e.g. `litellm-openrouter`) carrying the key as the item PASSWORD — same mint-package discipline as `litellm-api-key`/`litellm-salt` (cf-179 D34 precedent).
3. Provide the item UUID for `custom-values/gpu/prod-values.yaml`.

Repo legs (the plan's chunks):
4. `bitwardenIds.litellm_openrouter` placeholder + `secret-litellm.yaml` leg + `model_list` row + golden update (F3).

Infrastructure leg (verify, likely already true):
5. Pod egress from the gpu cluster to `https://openrouter.ai:443`. No NetworkPolicy guards the litellm pod in this repo (grep: none in `charts/litellm/` or `services/gpu/prod/`), and today the pod is written to need NO egress at all (the LOCAL_MODEL_COST_MAP comment names it). Egress is therefore a NEW traffic pattern for this workload — confirm the cluster CNI permits it at first boot; no repo change is expected.

### Contradictions & how to weigh them

- **Context size**: OpenRouter advertises 1,000,000 tokens [S1][S2]; Artificial Analysis lists ~984k effective [S9]. Weight: use OpenRouter's number for the `max_input_tokens` rung byte (it is the serving contract), treat 984k as headroom advice only. No conflict for chart purposes.
- **Quality signal**: Artificial Analysis rates Qwen4 Max "below average in intelligence… slower than average, very verbose" [S9] vs the card positioning it as the LARGE tier. Weight: benchmark sites disagree with marketing routinely; the card's tiering (Large = biggest Qwen, hosted) is a naming/routing decision, not a quality claim the chart grades. Recorded, not acted on.
- **Brief vs repo**: the launch brief says `.opencode/opencode.jsonc` declares an `openrouter` provider — grep says it does not (F2). The picker-row precedent lives in the pipeline skills instead. Weighted to the repo grep (direct read).

### Implications for the plan

- The "Large" tier is real and cheap to wire: ONE model_list row + ONE secret leg + ONE UUID + golden. No template, service, or proxy entry moves. It fits one small chunk.
- **Naming is the planner's call and an R2 touchpoint.** The D-P38 grammar (`lane:<model>[-i4r]-<tp>-<window>`, `route:<base>-<variant>`) was authored for local lanes; the only hosted naming precedent is the bare `openrouter/<id>` picker form [pipeline-models (hosted) row]. A dropdown-facing alias (e.g. something naming the "Large" endpoint the Difficulty field will map to) must not collide with the lane grammar; whatever is chosen, the chain law says it gets NO `context_window_fallbacks` source entry and must not be a fallback target.
- The model is **metered money on a public egress path** — unlike every existing row. The plan should keep it OUT of any automatic fallback/retry target and note the credit-balance failure mode: OpenRouter answers 402 insufficient-credits, 403 spend-limit [S2] — a "Large" pick can fail for billing reasons with no local analogue.
- Spend visibility is degraded by the local cost map (F4 first bullet) — if per-key spend tracking of the Large tier matters to the owner, that is a follow-up (cost-map refresh or explicit `model_info` pricing), not this chunk.
- Until the owner mints key + item + UUID (prereqs 1–3), the repo legs render but the deployment fails closed (ExternalSecret cannot resolve) — the plan should sequence the owner mint as a gated prerequisite exactly like the cf-179 D34 mint package, not a silent dependency.

### Open questions (R1)

- OQ-R1a: exact Bitwarden item name + UUID for the key — owner mint leg (prereq 2–3).
- OQ-R1b: what `model_name` the Large endpoint should carry (hosted naming vs a route-style alias) — overlaps R2's Difficulty→route mapping design; decide together.
- OQ-R1c: whether the gpu cluster actually permits pod egress to openrouter.ai (expected yes; verify at first boot).
- OQ-R1d: whether $0 spend-tracking under `LITELLM_LOCAL_MODEL_COST_MAP` is acceptable for a paid tier (owner posture question, not a blocker).

### Sources (R1)

- [S1] https://openrouter.ai/api/v1/models — public models API, fetched 2026-12-14 (id, name, context, pricing, moderation, siblings).
- [S2] https://openrouter.ai/qwen/qwen4-max/llms.txt — model-specific OpenRouter API guide (auth header, endpoint, pricing $1.425/$4.275 per provider "Alibaba Cloud Int." + 4 more, key creation URL, 400/401/402/403/404/429/502 error semantics).
- [S3] https://docs.litellm.ai/docs/providers/openrouter — LiteLLM OpenRouter provider (model=`openrouter/<id>`, `OPENROUTER_API_KEY` env, `OPENROUTER_API_BASE` default `https://openrouter.ai/api/v1`, model_list example with `api_key: os.environ/OPENROUTER_API_KEY`).
- [S4] repo: `charts/litellm/values.yaml` (model_list@435, model_group_alias@412, bitwardenIds@37, env block ~1641–1745, D-P38..D-P43 chain notes), `templates/secret-litellm.yaml`, `templates/configmap-litellm.yaml`, `tests/` (golden parity law).
- [S5] repo: `.opencode/skills/pipeline-kickoff/SKILL.md` + `.opencode/skills/pipeline-models/SKILL.md` — openrouter picker rows + `(hosted)` route row; `.opencode/opencode.jsonc` and `~/.config/opencode/opencode.json` greps (zero openrouter provider blocks).
- [S6] https://overfeed.news/news/2026-11-17-qwen4-max — listing date 2026-11-17, prices, 1M context (via searxng).
- [S7] https://www.aitooldiscovery.com/guides/qwen4-max — "No Weights Yet, Use the API" (via searxng).
- [S8] https://airushx.com/qwen4-max-live-prices/ — live on OpenRouter, weights not open, 25% cheaper than Qwen3.8-Max (via searxng).
- [S9] https://artificialanalysis.ai/models/qwen4-max — ~984k ctx, "below average intelligence / very verbose" rating (via searxng).

## R2 — Difficulty/Urgency → LiteLLM mapping design

**TL;DR**
- The front today is a **pure static alias surface**: 70 `route:<base>-<variant>` rows + 9 `lane:` rows + a `model_group_alias` raw-id shim, effort riding `litellm_params.reasoning_effort`, class riding `litellm_params.extra_body.priority`. Nothing in it reads anything dynamic per request except the context-window chain. [repo values.yaml; pipeline-models]
- LiteLLM does offer genuine per-request dynamism (tag routing, generic fallbacks, Auto Router), but **none of it fits the card's ask or the owner's ruled posture**: tags need client metadata the OpenCode catalog cannot prove it sends, fallbacks-to-hosted are ruled out by money + the (hosted)-ceiling law, and Auto Router classifies the PROMPT, not the board field, and is an add-on on a newer release than the pinned 1.113.4. [S10][S11][S12][repo values]
- **Recommendation: adopt NO new LiteLLM dynamism.** The card's "dynamic Difficulty/Urgency mapping in LiteLLM" is honestly served by (a) the existing static grammar, (b) ONE new hosted row for Large (naming below), and (c) moving the DRIVER from the Model(s) checklist to the two dropdowns in the coordinator's spawn-time alias resolution. The front's alias stability is already the dynamism: a difficulty/provider flip is a field value, never a prose or id move.
- The card's per-role Effort vocabulary maps **1:1 onto the ruled grammar's six legal variants + Default**, except **Skip** (no grammar analogue — recommended reading: "do not run this role this run") and **review-chunk** (recommended: a FIELD word resolving to the existing `route:review`, NOT a new alias — the card only says "may need").
- Difficulty's Small/Easy are the SAME lane (q435 pack on Swift-TP2), Medium is the flash pack the base/`-hard` rows already ride, and Large is the only genuinely new endpoint — so the dropdown carries three lane-lock words over a two-lane (+1 hosted) reality; the plan must spell the collapse.

### F-R2.1 — How the front provisions route rows today, and what dynamism v1.113.4 actually offers

**Static shape (repo).** `charts/litellm/values.yaml` renders verbatim into the ConfigMap (`templates/configmap-litellm.yaml`); every `route:*` row is a `model_list` entry: `model: hosted_vllm/<served-id>` + in-cluster `api_base`, an optional `reasoning_effort` default, an optional `extra_body.priority` rung (coord lineage + tier-suffix rows only), and `model_info.max_input_tokens` at the lane's rung. `router_settings` carries `routing_strategy: simple-shuffle`, the `context_window_fallbacks` rung ladder (47 entries, all targets LOCAL lanes), reactive cooldowns, and `model_group_alias` (11 raw served id → `lane:*` entries, so llama-swap-era clients addressing raw ids still land in the chain). The image is pinned `ghcr.io/berriai/litellm:1.113.4` (values.yaml ~L1627). [repo values.yaml L412–460, L624–730; EXPLORE §6]
**Client-side consumption.** `.opencode/opencode.jsonc` catalogs the 70 `route:*` picks under the `gpu-ai` provider (grep: 140 mentions = 70 keys + 70 `modelID` bytes), each with per-lane `variants` entries that stamp `body.reasoning_effort` — this is the effort axis composing CLIENT-side, exactly as pipeline-models L139 rules. **A new alias row therefore costs TWO committed layers** (chart row + golden + testlib census, and the client catalog row), per the AGENTS.md "both catalogs churn" note.

**Dynamic options the docs offer (all read 2026-12-14):**
1. **Tag-based routing** [S10]: deployments carry `litellm_params.tags`, `router_settings.enable_tag_filtering: true`, requests carry `metadata.tags` (or `x-litellm-tags` header); plain tags OR-prefers, `!` negates, `&` requires, default-tagged deployments catch untagged traffic, `tag_regex` routes on User-Agent. This is a REAL per-request model-selection mechanism: one alias name, difficulty chosen by request tag. Why it does not fit here: (i) it wants ONE model group with N tagged deployments, which would REWRITE all 70 single-deployment rows plus a golden churn the trio-parity arms grade; (ii) the OpenCode `aisdk:@ai-sdk/openai-compatible` catalog stamps `body.reasoning_effort` via `variants` — there is NO repo evidence it can stamp `metadata.tags`, and a header route (`x-litellm-tags`) is not reachable from a pipeline launch either; (iii) the newer refinements the docs describe (negation, `&`, `tag_routing_prefix`, `allow_fail_open`, per-group override) are current-docs features on a chart pinned at 1.113.4 — the chart's own doctrine warns that `router_settings` keys are graded against `Router.__init__` at boot (the D36 class), so every one of these is a boot-probe risk; (iv) doctrinally it HIDES the routing decision from the alias surface — `pipeline-models` is "the only place the ids live" and discovery-first reads `/v1/models`, where tags are invisible picks. **Recorded as rejected for this ticket.**
2. **Generic `fallbacks` / `content_policy_fallbacks` / `default_fallbacks`** [S11]: failover between model GROUPS on error classes (the front today ships only the context-window kind). A "local lane busy → hop to Large" dynamism is technically one config line — and is exactly what the owner's law forbids: hosted models are "explicit choice only, never a fallback" (pipeline-models (hosted) ceiling row; R1 F4: the chain targets stay local because a hosted terminal "silently spends money on local overflow"). Also note the front runs with NO active health scanner (D41) and `max_fallbacks: 3` sized to the two-hop ladder. **Rejected by existing rulings, not by capability.**
3. **Auto Router** [S12]: a LiteLLM **add-on** where one model name fronts a tier ladder and a classifier (heuristic/LLM) picks the tier PER PROMPT. This is the closest literal match to "dynamic Difficulty mapping in LiteLLM" — but it classifies the REQUEST CONTENT, not a board field; the card's model is a human declaring difficulty up front; and it is a dashboard/add-on surface whose release vintage postdates the pinned 1.113.4 (its own docs carry a "Feature History" page). **Not applicable; a future owner exploration at best.**
4. **Client-side per-request selection** — the trivial dynamic the front ALREADY has: each call names its model, and a different model can be passed per launch. This is where the board fields land (§F-R2.3).

### F-R2.2 — Card field semantics mapped onto the ruled grammar

**Difficulty (Default / Easy / Hard / Small / Medium / Large) as a whole-run choice.** The card splits the field itself: non-Default overrides Agent Effort; Small/Medium/Large additionally lock "this model ... for the entire run and all subagents." Against the two-lane (+1 hosted) fleet:

| Card word | What it names | Grammar landing |
|---|---|---|
| Default | no override | per-role base `route:<role>` (or the role's Effort cell, below) |
| Easy | per-role difficulty | every role rides `route:<role>-easy` (q435 pack, Swift-TP2 leg) |
| Hard | per-role difficulty | every role rides `route:<role>-hard` (long-context pack, flash-TP1 leg, `xhigh`) |
| Small ("swift") | q435/Swift pack | **byte-identical outcome to Easy** — `-easy` rows already resolve to `swift-qwen4-35b-radiance-tp2` (D-P40). The owner already reached for this word: the live Model(s) checklist grew a `Swift` item outside the spec (EXPLORE §8) |
| Medium ("flash") | flash pack | the pack the BASE rows and `-hard` cells ride (`qwen3.8-flash-next-radiance-tp1`, D-P42) — closest alias landing: the per-role BASE rows (lane-default effort); `-hard` where the role's hard cell differs |
| Large ("Qwen4 Max") | hosted, metered | **no grammar landing today** — needs the new row (§F-R2.4); tiers/efforts are meaningless on it (no local priority queue upstream; effort vocabulary unconfirmed) |

So the six-option dropdown collapses to: {Easy, Small} → `-easy`; {Hard} → `-hard`; {Medium} → base; {Default} → per-role; {Large} → hosted lock for every role including the coordinator itself (the reconciler reads the field at spawn, so it sets the coord session's model too — today's analogue is the Model(s) checklist it resolves per boards L210). **The collapse IS the design decision the planner must record** — the field vocabulary is owner-facing plain language, the alias vocabulary stays the grammar; precedent: "Qwen Dense" was "a vocabulary change, never a model id" (pipeline-models, Kickoff picker mapping).

**Agent Effort per role (Default / Easy / Hard / Low / High / Urgent / Interactive / Skip).** Seven of the eight options map EXACTLY onto the D-P34 grammar's per-role picker spellings (`<Role>`, `<Role> Easy`, `<Role> Hard`, `<Role> Low`, `<Role> High`, `<Role> Urgent`, `<Role> Interactive` — pipeline-models L135, D-P29 naming convention): Default → base, Easy/Hard → difficulty cells, Low/High/Urgent/Interactive → the four tier cells. This is a lucky, load-bearing alignment: the dropdown needs no new alias for any of the seven. The one mapping landmine is the ruled non-composition: a card that sets Difficulty=Hard AND review=Urgent gets `route:review-hard` lane OR `route:review-urgent` tier, never a stitched name (D-P32/D-P34; the card's own two fields reproduce the rejected combo axis — the plan must state the precedence. Card says Difficulty (non-Default) wins the LANE; then the tier word arrives only as the client effort variant, per the owner-accepted limit at pipeline-models L139; or the plan rules Difficulty wins outright — planner's call, flagged OQ-R2b).
**Skip has no grammar analogue.** Two readings: (a) "do not run this role this run" (stage-skip — e.g. Skip test = no `agent-test` session, Skip review-chunk = no per-chunk review); (b) "no explicit model, inherit" — but that is exactly what Default/blank already does (inherit law, pipeline-models L198). (b) is redundant, so (a) is the recommended reading; it makes the field a LIFECYCLE driver, not a routing one, and it collides with the checked-`Lifecycle` stage law (the boards Stage map is today the only stage authority) — the plan must say which governs when Lifecycle checks `Chunk Review` but Effort says `Skip`. Owner ruling owed (OQ-R2c).

**The card's eight roles vs the ten grammar bases.** Card list: explore, research, plan, test, code, review-chunk, review, deploy. Grammar bases: coord, explore, research, plan, test, code, dev, review, deploy, debug. Three gaps: (i) **coord, dev, debug are unaddressable** under the card list — coord is the run's own brain (and the Difficulty=Large lock covers it implicitly), but dev (the actual chunk implementer, `agent-dev-*`) is conspicuously absent while `code` (the standalone-implementer base) is present; the field "code" almost certainly MEANS the pipeline implementer, i.e. it should resolve `route:dev` for chunk work — a field-name-vs-alias-name collapse the plan must pin (OQ-R2d). (ii) **review-chunk exists nowhere in the grammar** (R1: zero grep hits; chunk review rides `route:review` whose Used-by literally says "per-chunk `agent-review`", pipeline-models L79). (iii) The card's "review" collides with the FINAL review's current home: `agent-review`'s whole-plan review launches on `route:plan`, not `route:review` (pipeline-models L200), and `route:plan`'s Used-by names it. Cleanest mapping with ZERO new rows: field **review-chunk → `route:review`** (that alias already IS per-chunk review) and field **review → the final-review launch law stays (`route:plan` lane), with the review dropdown deciding its tier cell as `route:plan-<tier>`** — or the planner keeps final review on `route:plan` flat and lets the review dropdown drive chunk review only. **Recommendation on the card's "may need to add review-chunk to litellm — use the review-easy model": do NOT add a row.** `route:review-easy` already exists (values.yaml L794: Swift-TP2 leg, lane-default `high` effort, 1048576 rung, no chain entry) and is exactly the byte the card describes; it is reachable today as `route:review`+Difficulty=Easy or Effort[review-chunk]=Easy. Adding `review-chunk` as an 11th BASE would demand 6 more variant cells (77-row grid), move the `charts/litellm/tests/` census (`ROUTE_ROLES × ROUTE_VARIANTS` derivation in `airouter_testlib.py`, TEST_SPEC's "70 rows" records), and duplicate `route:review` bytes for a word that is only ever a FIELD label — the same shape as "Qwen Dense". If the owner still rules the row in, it is a +7-row wave (values + golden + testlib roles tuple + census + client catalog picks + pipeline-models table), not a one-row edit.

### F-R2.3 — What "dynamic mapping in LiteLLM" can honestly mean, and the recommendation

The static rows already encode every difficulty×tier cell the owner has ruled; the two axes compose client-side; the only front-side dynamisms left (tags, fallbacks, Auto Router) each fail for independent, grounded reasons above. Therefore:

**RECOMMENDATION (rationale the planner can adopt):** the card's vision is fully served by **static grammar + one Large row + field-driven spawn-time resolution.** "Dynamic" is delivered by the COORDINATOR becoming the mapping engine: at kickoff it reads Difficulty + Agent Effort from `custom_fields` (one `get_card_details` already returns them — EXPLORE §2/§8), resolves per role through the pipeline-models table exactly as it resolves the Model(s) checklist today (boards L210's reconcile-spawn contract is the existing precedent), and launches each subagent on the resolved `route:*`. LiteLLM needs no new concept — a difficulty or provider change is a field edit on the card, and because every pick is an alias, the served ids never move (the cf-179 D14 rationale, now executed by T1: "a model move becomes one chart-config edit behind the stable aliases"). Net changes to the front: **+1 hosted row (F-R2.4), optionally +1 review-chunk base if the owner overrules (not recommended), zero router_settings/chain changes** — the Large row takes no `context_window_fallbacks` source entry (1M rung stays entry-free, D-P43) and is no target anywhere (R1 F4).
Things the plan should say it is NOT doing, with cites: no `enable_tag_filtering` (client metadata unproven + doc-version risk + hides routing from the alias surface [S10]); no hosted fallback (money; (hosted)-ceiling law [S11]); no Auto Router (classifies prompts, add-on vintage [S12]); no new effort vocabulary stamped on the hosted row until its `/v1` vocabulary is confirmed (lane vocabularies are DISJOINT and wrong words are loud 400s — pipeline-models effort table; `drop_params: true` protects litellm-known params, not provider-side 400s).

**OQ-R1b answer — the Large row's `model_name`.** Three shapes:
- **(A) Recommended: a single `route:large` row** — one alias, `openrouter/qwen/qwen4-max` as `litellm_params.model`, `api_key: os.environ/OPENROUTER_API_KEY`, no `api_base` (default [S3]), no `reasoning_effort` default, NO `extra_body.priority` (no local queue upstream), `model_info.max_input_tokens: 1048576`, `supports_reasoning: true`. It carries the (hosted) ceiling row's LAW — explicit choice only, never a fallback target — and becomes the dropdown's "Large" endpoint for every role and for the coord session itself. Cost: it sits OUTSIDE the role×variant grid, so the testlib census (which DERIVES the 70) needs an explicit hosted-ledger carve-out (precedent: the `ROUTE_RETIRED_CF205_V3`/`ROUTE_ADDED_CF205_V3` ledgers in `airouter_testlib.py`), and it needs an owner grammar ruling because D-P34's law is "only the ruled grammar is alias rows." One row, one pick, one meaning.
- (B) Ten `route:<role>-large` rows (80-row grid): uniform with the machine-checked census and leaves room for per-role hosted differences, but TEN byte-identical rows contradict the card's own "one model for the entire run," and effort/tier cells on them would be dead bytes (hosted vocabulary unconfirmed). Not recommended unless the owner rules grid-uniformity above minimality.
- (C) No litellm row at all — the client's built-in `openrouter` provider (today's picker-row form, R1 F2): rejected by the card's own frame (it wants the LiteLLM front + a Bitwarden'd key, R1 F3) and it splits credentials across two surfaces.
Whichever letter is ruled, the client catalog row (`.opencode/opencode.jsonc`, `gpu-ai` models) is part of the same wave, and pipeline-models' (hosted) row gains a pointer to it.

### F-R2.5 — Transition story (Model(s) drop, Provider label retirement)

The card dictates transition; the repo already owns the pattern (boards skill's `Qwen 27b → Qwen Dense` transition alias, EXPLORE implication 3). Proposed three phases, additive-first per the card's own Constraints:
- **P1 (this ticket, additive).** Provision the five dropdown fields (provision-engine schema-3 + `create_custom_field` actions — EXPLORE implication 1; options are FIXED at creation through the deployed surface, so the option lists must be final before apply). Ship the repo leg for Large (F-R2.4) once the owner's mint package lands (R1 prereqs 1–3). Land the COEXISTENCE law in `.rulesync/skills/boards` + `pipeline-models`: resolution precedence **custom fields when populated → else the checked Model(s) checklist (unchanged law) → else inherit**; Provider custom field when populated → else `Provider:` label → else ask-on-unlabeled. Model(s) and the labels stay fully live; in-flight cards are untouched (nothing backfills without the owner's word; existing cards attach fields via `set_card_custom_field` on demand, values are option IDs — R3 probe still owed).
- **P2 (population, owner-paced).** Fields get set on live cards (owner UI, or an additive backfill script in the `board-checklist-backfill.py` precedent). Runs started under Model(s) finish under Model(s) — the post-plan write-back law keeps the checked Model(s) options as those runs' routing record. A dated boards-skill note names P2's end condition: every active-list card carries the new fields.
- **P3 (retirement, its own change wave, owner-confirmed).** Drop `Model(s)` from `CHECKLIST_SPEC` + a NEW `board-rules-vNN` rules artifact (human-executed import per the provision skill); retire the `Provider:` labels (note: the provision engine has NO delete vocabulary and dev-boards has no field-update/delete tool — label removal is raw-REST/owner territory, EXPLORE §2); then the prose wave: boards skill's card-kickoff routing bullet, the Provider-filtering section, pipeline-kickoff's live question, `overview.md`/AGENTS.md ("the Model(s) checklist alone routes models" → fields), both board-coord twins in one commit, the pipeline-models picker-mapping section rewritten as the F-R2.2 field→alias table, and every pinning suite moving together (`tests/wekan-board-provision/surface.sh` t9's four-item pin FLIPS to the field vocabulary, cf178-checklist-law/-vocabulary/-model-routes, `tests/pipeline-models`, litellm census if F-R2.4 adds rows) — `rulesync generate` with sources + generated in one commit.
**Provider field vs Difficulty tension (record):** with Small/Medium local and Large hosted by name, Difficulty already decides the provider on every non-Default value; the Provider dropdown is only load-bearing for Default-difficulty runs choosing hosted picker rows (the (hosted) ceiling). The plan should rule the precedence (Difficulty=Large ⇒ provider OpenRouter whatever the Provider field says; Local+Large is a contradictory state worth naming loud on pickup) rather than leave two fields to race (OQ-R2e).

### Contradictions & how to weigh them (R2)

- **Card's "more dynamic mapping in LiteLLM" vs the ruled static grammar**: the card's Notes tie the fields to AD-205's Difficulty/Urgency routing, and every capability search confirms LiteLLM's dynamisms (tags/fallbacks/Auto Router) are per-request classifiers/failovers — while the owner's own rulings (D-P32/D-P34) REJECT runtime composition in alias names and compose effort client-side. Weighted to the rulings: the fields move the DRIVER, not the ENGINE; recorded so the planner does not read the card as a mandate to adopt tag routing.
- **Card's own two axes re-create the rejected combo**: Difficulty=Hard + Effort=Urgent is literally the difficulty×urgency class ruled dead at D-P32 — the fields are allowed to HOLD the combo (human vocabulary) but resolution must collapse it to one alias name + optional client variant, never a stitched route. Weighed: grammar wins (it is the single authority the card itself cites via "coordinate with cf-205").
- **Doc freshness vs pin**: all three dynamic-feature pages describe CURRENT LiteLLM (they carry 2026-model examples and add-on badges); the chart pins 1.113.4. Weighted: repo pin outranks docs for anything adopted; basic tag filtering likely predates the pin but the repo's own D36 lesson (unknown `router_settings` keys crash boot) makes any adoption boot-probe-gated — moot under the recommendation.

### Implications for the plan (R2)

1. **No new LiteLLM dynamism this ticket.** Front delta = one hosted row (shape per F-R2.4 option A + R1 F3 legs + client catalog row + golden + testlib hosted ledger). Say the rejections (tags/fallbacks/Auto Router) in DECISIONS.md with the cites so they stay closed.
2. **The mapping table is the ticket's core deliverable**: F-R2.2's two tables (Difficulty collapse; Effort option → variant suffix) become the new `pipeline-models` section replacing the Kickoff-picker-mapping section's board half, and the boards skill's card-kickoff routing bullet's authority. Field words are vocabulary; alias names stay the grammar.
3. **review-chunk: no litellm row** — map the field word to `route:review` (chunk review's existing home); final review stays `route:plan`-launched unless the owner re-rules. If the owner overrules, budget the full +7-row wave (census/testlib/catalog/table), not a one-row edit.
4. **Skip** and **Max sessions** are lifecycle drivers, not routing: they belong in `pipeline-role-coord` + the boards Stage map, with the Lifecycle-vs-Skip precedence law stated; Skip-as-inherit is rejected as redundant with Default.
5. **Transition is three phases with an explicit coexistence precedence law** (fields → Model(s) → inherit; Provider field → label → ask); the retirement wave (P3) is prose + fixtures + rules artifact + tests, owner-paced on population — and note the tooling gap: nothing in dev-boards can rename/delete a field or label, so P3's board-side deletions are raw-REST/owner legs.
6. **Owner rulings owed**: the field→alias collapse itself (Small≡Easy, Medium≡base) is doctrine-touching (D-P-worded), so the plan should present it for a batched owner ruling rather than assume it — same channel cf-205 used.

### Open questions (R2)

- OQ-R2a: adopt recommendation (A) `route:large` single hosted alias — needs an owner grammar ruling since it sits outside the 70-row grid.
- OQ-R2b: precedence when Difficulty (non-Default) and a per-role tier word (Low/High/Urgent/Interactive) are both set — lane from Difficulty + tier as client variant only (pipeline-models L139's accepted limit), or Difficulty wins outright?
- OQ-R2c: `Skip` semantics — stage-skip (recommended) vs inherit (redundant); and Lifecycle-vs-Skip precedence.
- OQ-R2d: field "code" → `route:code` (standalone implementers) or `route:dev` (pipeline implementer)? Card omits dev/coord/debug — is the field list final at 8 roles or grown to the grammar bases?
- OQ-R2e: Provider field vs Difficulty=Large precedence (contradictory Local+Large state); and whether the Interactive FIELD name should be renamed (it collides with the Effort variant word "Interactive" — they are unrelated axes: question handling vs priority tier).
- OQ-R2f: `qwen/qwen4-max`'s accepted `reasoning_effort` vocabulary on OpenRouter (its page advertises the param, not the word set) — until confirmed, the Large row carries no effort default and variants stay empty (R1 [S2]).

### Sources (R2)

- [S10] https://docs.litellm.ai/docs/proxy/tag_routing — Tag Based Routing: `litellm_params.tags`, `router_settings.enable_tag_filtering`, request `metadata.tags` / `x-litellm-tags` header, default-tag catch-all, negation `!`, required `&`, `tag_routing_prefix`, `allow_fail_open`, `tag_regex` (fetched 2026-12-14).
- [S11] https://docs.litellm.ai/docs/proxy/reliability — Fallbacks: group-to-group failover, `fallbacks`/`context_window_fallbacks`/`content_policy_fallbacks`/`default_fallbacks`, per-request `disable_fallbacks`, spend-log fallback attribution (fetched 2026-12-14).
- [S12] https://docs.litellm.ai/docs/auto_router/ — Auto Router [Add-on]: per-request classifier picks the tier from the PROMPT; dashboard/add-on setup; Feature-History page marks it as a rolling newer feature set (fetched 2026-12-14).
- [S3] (R1) https://docs.litellm.ai/docs/providers/openrouter — hosted row shape.
- [S13] repo: `charts/litellm/values.yaml` — route-row anatomy (L624–730 sample block), `router_settings` L242–460 (simple-shuffle, num_retries 2 / max_fallbacks 3, enable_pre_call_checks, cooldown 15, 47-entry `context_window_fallbacks`, 11-key `model_group_alias`), image pin `1.113.4` (~L1627), `route:review-easy` L794; `charts/litellm/tests/TEST_SPEC.md` (census/`ROUTE_ROLES × ROUTE_VARIANTS` derivation, ROUTE_ADDED/RETIRED ledgers).
- [S14] repo: `.opencode/opencode.jsonc` — `gpu-ai` provider cataloging the 70 `route:*` picks with per-lane `variants` (`body.reasoning_effort`), T1-executed comments (L255–300 region).
- [S15] repo: `.opencode/skills/pipeline-models/SKILL.md` — grammar law L133–158 (rejected composition D-P32/D-P34, client-side two-axis compose L139, tier ladder, disjoint effort vocabularies, inherit law L131/L198, final-review-on-plan L200, (hosted) ceiling row L100); `.opencode/skills/boards/SKILL.md` + `EXPLORE.md` §§2/3/6/8 (checklist/label consumers, transition-alias precedent, deployed custom-field surface, Swift drift).
- [S16] live probe (dev-boards `get_card_details`, 2026-12-14): card AD-259 description — verbatim field option lists, the Difficulty override + whole-run lock sentence, "may need to add review-chunk ... use the review-easy model", transition instructions.

RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-12-cf-259-feat-drop-down-support/RESEARCH.md]
commands_run: [repo reads/greps (charts/litellm values.yaml model_list+router_settings+image pin, .opencode/opencode.jsonc route catalog greps, pipeline-models SKILL read, TEST_SPEC census) => pass, dev-boards get_card_details (read-only live probe of AD-259) => pass, docs.litellm.ai reads (tag_routing, proxy/reliability, auto_router) => pass]
deviations: none
friction: none
open_questions: OQ-R2a..f as recorded in the R2 section (route:large naming ruling; Difficulty-vs-tier precedence; Skip semantics; field "code" → route:dev or route:code + final field role list; Provider-field vs Large; qwen4-max effort vocabulary)
next_suggested: planner drafts the plan around the three-phase transition + the F-R2.2 mapping tables as the new pipeline-models section, fronting the owner-ruling batch (OQ-R2a..e + the field→alias collapse) as plan questions
