# RESEARCH.md — AD-376..383 batch, per-ask sections

## Section: LiteLLM tier indirection (AD-382 ask)

Researched 2026-12-19 by `agent-research` for the batch run (card AD-382).
Ask: can role endpoints (`route:research`, `route:test`, …) point at GENERIC
internal tiers (`Smart`/`Fast`/`Heavy`) that themselves point at real Radiance
backends, with per-tier custom params (urgency / `reasoning_effort`)?

### TL;DR

- **Verdict: not feasible as asked; feasible-with-config-sharing (recommended).**
  LiteLLM's indirection is NAME-level only (`model_group_alias`,
  `routing_groups`); no feature lets a role row inherit another row's backend
  + params, and no indirection primitive carries per-alias params. The
  working assumption (virtual→virtual inside one proxy is unsupported) is
  CONFIRMED, with two name-level exceptions that still cannot carry params.
- The dedup opportunity is at the AUTHERING layer, not the LiteLLM layer:
  YAML anchors / merge keys in `charts/litellm/values.yaml` (resolved by
  Helm's YAML parse, flattened by `toYaml` — rendered config.yaml stays
  today's exact 88-row plain-string shape).
- Per-tier params (`reasoning_effort`, `extra_body.priority`) must live on
  each rendered role row; request body overrides row values (repo law S32).

### Key findings

**1. No virtual→virtual parameter inheritance exists (working assumption confirmed).**
`litellm_params.model` is documented as "the model string passed to the
litellm.completion() function" — always provider-form (`hosted_vllm/…`,
`openai/…`); every doc example resolves it against a provider, never against
another `model_name` [S1]. There is no router feature, `router_settings` key,
or virtual-key construct that resolves a deployment's `model` field against
another model group's name. The three name-level indirection/sharing
primitives that DO exist:

- `router_settings.model_group_alias` — maps a requested name to another
  model group ("all requests with `gpt-6.1-sol` will be routed to models with
  `gpt-6-luna`"). Spec is `{model, hidden}` only — pure name redirect, no
  params [S2][S1]. Aliases show on `/v1/models` by default; `hidden: true`
  excludes them [S2].
- `router_settings.routing_groups` — groups of `model_name`s with their own
  routing strategy; a group is "callable as a model" (request
  `model: <group_name>` picks among the UNION of member deployments) and its
  name appears in `/v1/models`; group name must not collide with a
  `model_name` or alias [S3]. Strategy-only — a group carries no
  `litellm_params`, so no per-group reasoning_effort/priority. Callable-as-
  virtual-model landed v1.98.0 [S4].
- `credential_list` + `litellm_credential_name` — "Define credentials once
  and reuse them across multiple models … Reducing config duplication", but
  the shared object is credential VALUES (api_key/api_base/…) only, not
  backend identity + params [S1].

Router-wide `default_litellm_params` ("merged into every call") is global,
not per-tier [S5] — it cannot express "Fast tier default, Heavy tier
override". `fallbacks`/`context_window_fallbacks` are name-keyed failure
paths, not param inheritance (and alias resolution on fallback/auth paths has
a history of gaps — issue #12440 [S6] — so don't put aliases in fallback
chains). Virtual keys are auth/budget objects with model access lists, not
model indirection.

**2. Canonical config-level sharing for this repo = Helm/values layer.**
LiteLLM itself offers no templating for config.yaml (only `os.environ/NAME`
interpolation) [S1]. But this repo never hand-writes config.yaml:
`templates/configmap-litellm.yaml` deep-copies `.Values.config` and `toYaml`s
it. So:

- **YAML anchors + merge keys in `values.yaml`** is the minimal-diff option:
  Helm's values parse (sigs.k8s.io/yaml) resolves `&anchor`/`<<:` at load,
  `toYaml` emits concrete rows — anchors never reach the rendered
  config.yaml, and the golden-parity law (parsed-YAML equality, TEST_SPEC S1)
  is unaffected. Repo-internal, no upstream dependency.
- **Template-generated rows** (define a `tiers:` map in values, render
  `model_list` in the configmap template) is the structural option — but it
  changes the test surface (census/alias-surface tests read rendered rows),
  so it costs more than it buys for 88 rows.
- A raw-YAML-anchor option inside a hand-written config.yaml would also work
  (PyYAML resolves anchors), but there is no hand-written config.yaml here.

**3. Per-tier custom params attach per rendered row; request body wins.**
`litellm_params` keys are "all params accepted by litellm.completion()" and
ride into the call [S1]; per-deployment values win over router-wide ones, and
a request-body param overrides the row's value — the repo's own S32 law
("A request that names a level would override the row's value, so these bytes
are defaults, not policy"). `reasoning_effort` and `extra_body.priority` on
role rows are therefore correct today and CANNOT be hoisted onto an alias or
group: every indirection primitive drops params. Conclusion: the params force
per-row duplication at RUNTIME; the only dedup is at AUTHORING time.

**4. Pitfalls if tier names were ever exposed.**
- `/v1/models` exposure: every `model_name` row is discoverable;
  `model_group_alias` entries and routing-group names also appear unless
  hidden (`hidden: true` / `model_info.discoverable: false`) [S2][S3]. The
  fleet addresses `route:*` aliases, so visible `Smart`/`Fast`/`Heavy` would
  become client-visible picks — avoidable via `hidden: true`, but pointless
  since they carry no params anyway.
- Health checks: probes are per-DEPLOYMENT; aliases/groups add no
  deployments, so no new probe load. The repo runs NO background health
  checks (D41 — synthetic probes crash the llama.cpp engines), reactive
  cooldowns only — unaffected by any indirection shape.
- `model_info` duplication: only role rows need it; tier rows in a
  values-level `tiers:` map would hold it once.
- Version sensitivity: repo pins image tag **1.114.0** (Renovate PR #372;
  `Chart.yaml` appVersion 1.113.0 is stale — cosmetic drift worth a one-line
  fix). All three primitives (`routing_groups`, `model_group_alias`,
  `default_litellm_params`) verified present in `litellm/router.py` at BOTH
  v1.113.0 and v1.114.0 (source probe 2026-12-19); callable-group-as-model
  needs ≥ v1.98.0 [S4]. The anchor approach is version-independent — it
  changes nothing LiteLLM sees.

### Verdict + minimal sketch

**Not feasible as asked** (no LiteLLM feature gives a role row a tier
pointer with param inheritance). **Feasible-with-config-sharing —
recommended shape: YAML anchors/merge keys in `charts/litellm/values.yaml`.**
Rendered output is byte-equivalent-in-shape to today's rows; runtime
behavior, tests and the fleet's `route:*` addressing are untouched.

```yaml
config:
  model_list:
    # lane rows stay the definition site; the anchor is the shared tier.
    - model_name: lane:flash-tp1-524k
      litellm_params: &flash524k        # tier backend + shared params
        model: hosted_vllm/qwen3.8-flash-next-radiance-tp1
        api_base: http://gpu-radiance-flash-tp1.default.svc.cluster.local:8000/v1
        api_key: none
        timeout: 7200
        stream_timeout: 7200
      model_info: &mi524k
        max_input_tokens: 524288
        supports_reasoning: true
    # role rows inherit the tier; only the role-specific param differs.
    - model_name: route:research
      litellm_params:
        <<: *flash524k
        reasoning_effort: medium
      model_info: *mi524k
```

The `route_lane_v3` census law and the effort-vocabulary law are preserved
by construction (each role row still renders its own `reasoning_effort`
word); a backend retarget edits one anchor.

### Contradictions / weighing

- None material. The only tension: `routing_groups` are "callable virtual
  models" (S3), which superficially looks like the ask — but strategy-only,
  no params, so it cannot answer it. Weight docs+source-probe over blog
  summaries.

### Implications for the plan

- Plan AD-382's chunk as a values.yaml authoring refactor (anchors/merge
  keys), NOT a LiteLLM config-feature adoption.
- Keep the rendered config.yaml shape unchanged; golden-parity test should
  pass with zero golden updates (verify: parsed-YAML equality).
- Optional rider: sync `Chart.yaml` appVersion 1.113.0 → 1.114.0.
- Do NOT add `model_group_alias`/`routing_groups` rows for tiers — they
  would add `/v1/models` surface and fallback-path alias risk (issue #12440
  class) for zero param benefit.

### Open questions

- None blocking. (If the owner later wants client-visible tier names, that is
  a separate ask answerable with `hidden`-less aliases — still no params.)

### Sources

- [S1] LiteLLM docs — YAML configuration (model_list, litellm_params semantics,
  `credential_list`, `os.environ/` only interpolation):
  https://docs.litellm.ai/docs/proxy/configs (fetched 2026-12-19)
- [S2] LiteLLM docs — Proxy Load Balancing (`model_group_alias` spec
  `{model, hidden}`, /v1/models exposure, `model_info.discoverable: false`):
  https://docs.litellm.ai/docs/proxy/load_balancing (fetched 2026-12-19)
- [S3] LiteLLM docs — Router / Load Balancing ("Routing Groups — Per-Model
  Strategies and Callable Virtual Models"):
  https://docs.litellm.ai/docs/routing (fetched 2026-12-19)
- [S4] routing_groups callable-as-virtual-model in v1.98.0 (release summary:
  https://ai-tldr.dev/releases/litellm-v1-98-0/); source probe of
  `litellm/router.py` at tags v1.113.0 / v1.114.0 / main confirms
  `routing_groups`, `model_group_alias`, `default_litellm_params` present in
  all three (raw.githubusercontent.com, 2026-12-19).
- [S5] LiteLLM docs — Router configuration reference (`default_litellm_params`
  "merged into every call", `fallbacks` name-keyed):
  https://docs.litellm.ai/docs/router/api_reference/configuration (fetched 2026-12-19)
- [S6] GitHub issue #12440 — alias resolution gaps on auth + fallback paths:
  https://githubissues.com/BerriAI/litellm/12440
- Repo grounding: `charts/litellm/values.yaml` (88 model rows; S32 override
  law; D41 no-background-health-checks), `charts/litellm/templates/configmap-litellm.yaml`
  (deepCopy+toYaml render), `charts/litellm/Chart.yaml` (appVersion 1.113.0),
  image tag pin 1.114.0 via Renovate PR #372 (`git log`).

### Adjacent

- Renovate has no litellm packageRule in `renovate.json` (grep: no match);
  the tag rides the default docker datasource.