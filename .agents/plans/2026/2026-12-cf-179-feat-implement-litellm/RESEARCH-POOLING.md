# RESEARCH-POOLING — cf-179 Wave-2: LiteLLM v1.113.0 multi-lane POOL semantics for `route:*` aliases

written: 2026-12-11 · agent-research (Wave-2, D42b) · launch brief: owner goals (b)+(c) of D42 —
each `route:*` alias backed by SEVERAL radiance vLLM lanes, owner scales lanes freely, router
sends traffic to ONLINE lanes, preferring by design. This file is additive: the frozen
`RESEARCH.md` / `RESEARCH-SSO.md` are history and stay byte-untouched (D25 posture).

## Method + source truth (read this first)

Recipe followed: v1.113.0 source fetched from `raw.githubusercontent.com/BerriAI/litellm/v1.113.0/…`
(full paths below, grepped locally at the tag) + docs.litellm.ai corroborated 2026-12-11.
**Architecture fact that changes all earlier line-cite habits:** at v1.113.0 `litellm/router.py`
is a 509-line FACADE holding no routing logic — "Router holds no routing logic. It builds its
configuration (`litellm/router_config.py`), builds its `RouterCore` from it (the Rust core,
`litellm/router_core.py`) and delegates every member to it" (`litellm/router.py:1-7` @v1.113.0).
The routing/retry/cooldown/fallback decisions live in `litellm/rust/crates/router-core/src/*.rs`
(the Rust workspace sits INSIDE the package dir), with the Python host supplying facts
(token counting, health states, transport). Docs corroborate the same shapes
([docs router/learn/selection], [docs proxy/health_check_routing]). Citations below are
`file:line @v1.113.0`; Python legacy modules are cited too where they still serve the host
(their rules match the Rust ports — verified in two places).

## TL;DR (5 lines)

1. `routing_strategy: simple-shuffle` = weighted-random pick among the survivors of the filter
   chain; with no weights it is uniform "round-robin-ish" across ALL online same-`order` lanes.
   `litellm_params.order` is a strict failover ladder ("prefer A else B else C"): only the
   LOWEST order among survivors gets traffic; it advances when the low-order lanes are
   FILTERED (health/cooldown), or — per request — via the order-fallback walk after the group's
   retry loop fails. Order is all-or-nothing per group.
2. The pivotal wave-2 fact: at this tag a **connection failure (replicas-0 / refused TCP) NEVER
   triggers a request-time cooldown** (both the Rust core and the Python rule ignore
   `APIConnectionError`), and a lone 5xx cools only via the ratio/counter rules. So the ONLY
   mechanism that hides a scale-to-zero lane in a pool is the **background health check →
   `enable_health_check_routing` filter** (goal (c) of D42 is therefore load-bearing, not
   cosmetic). Re-admission = next successful probe, or state staleness.
3. Mixed context windows inside one group WORK with `enable_pre_call_checks: true`: per-deployment
   `model_info.max_input_tokens` decides, stand-in token counts drop only past 2× the window,
   and an "uncertain" lane is dropped whenever any lane certainly fits — so a mixed 524k+262k
   pool auto-steers big prompts to the wide lane with no chain hop. The D15 chain survives
   unchanged as the cross-group last-resort ladder (context chains beat order levels and
   generic fallbacks).
4. Recommended layout (§Q5): 8 role aliases over the 4-lane flash-next family POOL with NO
   order (equal lanes, uniform spread), `route:dense-local` over q27×3, `route:large-context`
   over q435×2; health pair re-enabled at interval 60 s + explicit staleness 120 s; per-role
   params (`reasoning_effort`, `extra_body.priority`) duplicate onto every pool member —
   that duplication is forced (model_group_alias carries no params) and is the price of pools.
5. Everything the pool does that the offline golden cannot see is a live-probe item (§7) — the
   existing C07 posture extends, nothing here contradicts D25/D26 or the D36 placement laws.

---

## Q1 — GROUP MECHANICS

### The filter chain (what "online" even means)

A pick runs the chain: resolve name → team/PTU filters → route-capability → **health-check
filter** → **cooldown filter** → blocked → callback filters → **pre-call checks** (context
window/region/params) → tag filter → routing-plugin narrowing → text-only → **order filter** →
excluded/retry-skipped ids → **strategy picks one**
(`rust/crates/router-core/src/select.rs:1-5,302-821` @v1.113.0; mirrored by
[docs router/learn/selection "The filter chain"]). Every retry re-runs the whole chain inside
the attempt (`call.rs:1137-1239` — retries reselect, they do not stick to the failed lane).

Shortcuts that matter to pools: a deployment pinned by its own `model_info.id` skips the
cooldown/health filters (`select.rs:466-523`) and a deployment named by id is "served even
while it cools down" (docs, Shortcuts). A group whose every member is filtered fails with
"No deployments available", which the fallback walk treats like a rate limit — it falls back
to the group's chains (docs selection "When nothing is left"; `select.rs:97-102`).

### simple-shuffle — exact semantics

`simple_shuffle` (`select.rs:145-199`, natively implemented; Python twin
`litellm/router_strategy/simple_shuffle.py`):

- Precedence: per-request `_router_weights` (client-passed, validated by
  `rust/crates/router-core/src/weights.rs`) → per-deployment `litellm_params.weight` → `rpm` →
  `tpm`, each normalized by the max and sampled like `random.choices`; if every set sums to
  zero → **uniform `random.choice` over the survivors** (`select.rs:196-198`).
- `rpm`/`tpm` here are STATIC shuffle weights — simple-shuffle reads no usage counters. There
  is **no usage-based pre-check** on this path: with no `allowed_fails*`, no `optional_pre_call_checks`
  and no `provider_budget_config`, nothing consults live load before the pick
  (`select.rs:537-757`; the only built-in per-deployment admission knobs are
  `max_parallel_requests`/`dynamic_queue`, both off by default, `router_api.py:245-250`).
- Strategy table at the tag: `simple-shuffle` (default), `least-busy`, `usage-based-routing`,
  `usage-based-routing-v2`, `latency-based-routing`, `cost-based-routing`,
  `provider-budget-routing`, `lar1`, `priority` (routing-group only), `None`
  (`rust/crates/router-types/src/routing.rs:18-45`). Only simple-shuffle is native; every other
  strategy delegates to the Python host's selector objects (`select.rs:4`,
  `strategy.rs:31-38`), and `usage-based-routing-v2` is the one that actually balances LIVE
  rpm/tpm (per-deployment, Redis-shared when configured) — that is the true "spread to
  whoever is least busy", at the cost of a shared-state dependency.
- Per-group strategy overrides exist via `routing_groups` (`strategy.rs:62-93`), and requests
  may override strategy for simple/least-busy/usage-based-v2/latency/cost
  (`strategy.rs:41-57`).

### `order` — exact key + semantics

- Key: `litellm_params.order` (falls back to `model_info.order`; ints, whole floats and numeric
  strings all read; a param `null` defers to `model_info`):
  `rust/crates/router-core/src/registry.rs:254-274` ("`get_deployment_order`"), tests at
  `registry.rs:1452-1466`.
- Runtime meaning (the order FILTER): the pool of eligible deployments is narrowed to the
  MINIMUM order present among survivors — `let order = inputs.target_order.or(request_order)
  .or_else(|| healthy.iter().filter_map(|d| d.order()).min()); healthy.retain(|d| d.order() ==
  Some(order))` (`select.rs:770-776`). Consequences:
  - **Mixing ordered and unordered deployments is poison**: unordered lanes (`order() == None`)
    are dropped by that same `retain` while any ordered candidate exists — the docs say it
    plainly: "give every deployment of a group an order, or give none of them one"
    ([docs selection, "Priority with `order`"]).
  - `order=1` takes ALL traffic (uniform/weighted shuffle *within* order 1) while any order-1
    lane survives the filters. Order-2 lanes see traffic only after every order-1 lane was
    FILTERED (probe-unhealthy / cooled / pre-call-dropped) — `min()` then lands on 2 — or via
    the **order-fallback walk** below.
- The order WALK (per-request ladder advance on failure): when a level's retry loop is
  exhausted and no context/content chain matched, `fallback_targets` builds targets from the
  group's DISTINCT configured orders above the current one (`Next::Order(group, order)` for
  each order > current), then APPENDS the generic `fallbacks:` chain behind them
  (`rust/crates/router-core/src/call.rs:981-1014`). So even when the dead order-1 lane is NOT
  filtered (connection-refused, no cooldown), the request still walks to order 2 after burning
  the order-1 retry budget — and a context-window error skips the order tiers entirely for a
  matching `context_window_fallbacks` chain (`call.rs:971-980,1017-1019`, matching the frozen
  S14 precedence table).
- "Prefer lane A, else lane B, else C" == A `order: 1`, B `order: 2`, C `order: 3`.
  "Round-robin across all online" == every lane the SAME order (or no order key at all):
  uniform re-pick per attempt among the online survivors. Soft preference without the idle-
  capacity cost == `litellm_params.weight` (2:1:1 sampling), which keeps capacity shared.
  NOTE: shuffle is sampling with replacement, not strict RR; strict per-request alternation
  does not exist among the strategies at this tag.

### Cooldown — what cools, for how long, re-admission

Exact law (`rust/crates/router-core/src/health.rs` @v1.113.0):

- `is_cooldown_required` (`health.rs:86-96`): **connection errors (`APIConnectionError`) and
  exceptions with NO status NEVER cool**; a 4xx cools only for 429/401/402/404/408; every other
  status (5xx etc.) passes the gate. The Python rule matches verbatim —
  `litellm/router_utils/cooldown_handlers.py:355-398` (`ignored_strings: Final =
  ["APIConnectionError"]` — "don't cooldown on litellm api connection errors").
- Passing the gate only SELECTS the rule (`skips_cooldown_logic` `health.rs:271-296`,
  `cooldown_rule` `health.rs:300-367`):
  - no `allowed_fails`/`allowed_fails_policy` anywhere → **Ratio rule** (`health.rs:250-268`):
    cool iff (429 with siblings) OR (non-retryable status, e.g. 401/404) OR (>50 % of this
    deployment's minute failed with ≥5 requests) OR (lone deployment with 100 % failures and
    ≥ **1000** requests/minute — `SINGLE_DEPLOYMENT_TRAFFIC_FAILURE_THRESHOLD` `health.rs:28-29`,
    practically unreachable). ⇒ **a transient 500/503 on a busy lane does NOT cool it by
    itself**; sustained failure minutes do.
  - with `allowed_fails(_policy)` (router or per-deployment `model_info.allowed_fails_policy`)
    → counter rule: cool when the per-minute counter passes the threshold; the counter TTL is
    the cooldown window (`fails_window`, `settings.rs:94-102`).
- Duration: the deployment's own `cooldown_time` (`model_info` first, then `litellm_params`;
  `registry.rs:227-239`, `health.rs:369-377`), else router `cooldown_time` (ours: 15), else the
  5 s default (`config.rs:17-18,169-170`).
- Re-admission: **lazy, at read time** — a cooldown entry counts only while
  `timestamp + cooldown_time − now > 0` (`health.rs:412-427` `active_cooldowns`); nothing pings
  the lane, the first request after expiry simply sees it eligible again. With the probe loop
  ON, a still-dead lane is re-hidden by the next probe (unhealthy state), so expiry and probe
  coexist; with it OFF, dead-from-refusal lanes never enter this path at all (above).
- Safety nets: if the health filter would leave NOTHING in a group it keeps everyone
  ("all unhealthy → bypass", `health_routing.rs:32-39,78-82` + docs "Things to keep in mind");
  the cooldown-bypass net additionally requires `allowed_fails_policy` (`select.rs:499-508`).
  This is why SINGLE-deployment groups (today's aliases) cannot be health-hidden at all: the
  net re-admits the only lane. **Pools are what make health routing actually bite.**

### replicas=0 (scale-to-zero) concrete timeline

`kubectl scale --replicas=0` → Service has no endpoints → connect refused in ms →
`FailureKind::ApiConnection` (`error.rs:346-347`) → no cooldown, no skip-id (skip only for
non-retryable statuses, `call.rs:1206-1211`): the lane STAYS in the shuffle. Each request
pays up to `1+num_retries` refused connects until the probe loop (Q2) marks the entry
unhealthy — then the health filter removes it from every pick until a probe succeeds.
This is the single most important behavioral fact for the owner's "router sends traffic to
ONLINE lanes" goal: **online == probe-healthy, and the reactive cooldown is a minor side
actor for this failure mode at this tag.** (It also corrects the loose D41 comment wording
"lane cooled on REAL failure" — real-but-connection-refused failures are precisely the ones
that do NOT cool; 5xx sustained failures and 401/402/404/408/429 do.)

---

## Q2 — BACKGROUND HEALTH CHECKS AT POOL SCALE

### Where the knobs live (the D36 placement law stands)

- `background_health_checks` + `health_check_interval` are read ONLY from `general_settings`
  (`proxy_server.py:7402,7405`; loop task created at `proxy_server.py:2129-2130`; loop itself
  returns unless `health_check_interval` is a positive `int`, `proxy_server.py:4824-4825`).
  They are NOT in `ROUTER_INIT_ARGS` (`litellm/router_api.py:231-296`) — a `router_settings`
  copy RAISES at boot (the D36 crash class; re-confirmed against the list).
- `enable_health_check_routing`, `health_check_staleness_threshold`,
  `health_check_ignore_transient_errors`, `background_health_check_model_groups` ARE valid
  `Router.__init__` args (`router_api.py:284-287`) — the shipped `router_settings` placement is
  correct; the proxy ALSO mirrors them from `general_settings` (`proxy_server.py:7409-7411`).

### What the probe actually sends (vLLM-safety)

Per deployment ENTRY, per cycle, with bounded concurrency:
`litellm.ahealth_check(params, mode=…, prompt=DEFAULT_HEALTH_CHECK_PROMPT, input=[…])`
(`litellm/proxy/health_check.py`, `_run_model_health_check`; timeout = per-deployment
`model_info.health_check_timeout` else `HEALTH_CHECK_TIMEOUT_SECONDS=60`, `constants.py:1888`).
For chat mode (our case — `resolve_health_check_mode` falls back to cost-map mode or "chat",
`proxy_health_check.py:97-121`) that is a REAL `POST {api_base}/v1/chat/completions` with:

- `messages=[{"role":"user","content": random("Hey how's it going?"|"What's 1 + 1?")}]`
  (`proxy_health_check.py:211-219` + helpers `…/health_check_helpers.py:338-340`),
- `max_tokens` from the ladder: `model_info.health_check_max_tokens` → per-reasoning knobs →
  env → **default 16** (`proxy_health_check.py` `_resolve_health_check_max_tokens` priority
  list; reasoning models not in the cost map read as non-reasoning → 16),
- optional `model_info.health_check_reasoning_effort` to pin the thinking budget of probes
  (`proxy_health_check.py:185,~:997-1000` region — "Per-model reasoning effort for health
  checks only"),
- deployment params verbatim — **including any `extra_body.priority` / `reasoning_effort` the
  lane carries** — plus internal tags, `no-cache`, and `without_global_fallbacks()`
  (`health_check_helpers.py:186-226`; `main.py:9943-10044`).

So each probe is a ~10-token prefill + ≤16 decode tokens: vLLM allocates a couple of KV
blocks for well under a second — it does NOT touch `/v1/models`, does not allocate a
max-model-len slot, and (vLLM, unlike the D41 llama.cpp engines) tolerates it cold. On a
saturated lane the probe queues behind real work; if it exceeds 60 s it surfaces as a Timeout
(408) — `health_check_ignore_transient_errors: true` keeps 429/408 probe failures OUT of both
the health state and the cooldown bookkeeping (`proxy_server.py:4720-4725,4752-4756`; docs Step 4).

### Cost, replicas-0 probe cost, re-admission math

- Cost per cycle = **one probe per model_list entry** — pools multiply entries (same physical
  lane is probed once per group that includes it). With the §Q5 layout (46 entries) at 60 s
  that is ≈ 0.8 req/s across 9 backends (≤ 4 probes/min per backend) — negligible;
  `health_check_concurrency` (general_settings, default None = all at once,
  `proxy_server.py:7406,4902-4908`) bounds in-flight; recommend a small cap (8).
- A refused-connection lane answers instantly (connection refused is ms) — a *hung* node burns
  a 60 s timeout slot. The probe timeout is the only timer; there is no separate probe timer
  beyond it.
- After each cycle the proxy writes `DeploymentHealthState{is_healthy,timestamp}` per entry
  (`proxy_server.py:4691-4759` → `llm_router.health().health_checks.set_deployment_health_states`),
  gated on `enable_health_check_routing` (or healthy-only listing). States merge (never
  replace) and live in the native `DeploymentHealthStore` — Redis-shared if a redis cache is
  configured, pod-local otherwise (we run one worker, one pod: fine)
  (`litellm/router_utils/health_state_cache.py:28-63`).
- The Rust filter excludes an entry while `!is_healthy && now − timestamp <
  health_check_staleness_threshold` (`health_routing.rs:20-30,60-83`). Default staleness =
  **600 s = 2 × the 300 s DEFAULT interval, FIXED — it does NOT follow a changed interval**
  (`settings.rs:44-45` `DEFAULT_HEALTH_CHECK_INTERVAL(300) × STALENESS_MULTIPLIER(2)`; docs
  config table says explicitly "set it explicitly (e.g. 2 × health_check_interval)"). Cache
  entries are pruned at staleness × 1.5 (`health_state_cache.py:50-54`).
- **Re-admission latency = min(next successful probe, staleness expiry)**:
  traffic returns within one `health_check_interval` (+ cycle duration) of vLLM readiness;
  a lane that keeps failing probes stays hidden for the whole outage; a lane whose probes stop
  being WRITTEN entirely (loop off) re-appears after the staleness threshold.
- `litellm_deployment_state` + the D26 label tables keep reporting this state unchanged; the
  probe loop also feeds `/health` and (with a DB, which we now have post-D38)
  `save_background_health_checks_to_db` once per window behind a pod lock
  (`proxy_server.py:4609-4664`).

### Recommended cadence for the owner's manual-scaling UX

```yaml
general_settings:
  background_health_checks: true        # D36: MUST live here, never router_settings
  health_check_interval: 60             # lane scale-up → serving traffic within ~60-75 s
  health_check_concurrency: 8           # bounds probe pile-ups on 46 entries
  health_check_ignore_transient_errors: true   # hot lane answering a probe late (429/408) stays in
  health_check_staleness_threshold: 120 # REQUIRED to set explicitly when interval != 300
```

`router_settings` keeps `enable_health_check_routing: true` + `cooldown_time: 15` as shipped.
Rationale: scale-up-to-traffic ≤ one interval; scale-down-to-hidden ≤ one interval; staleness
2×interval so one lost cycle never re-admits a dead lane, and two good probes re-admit a
revived one. If the owner wants sub-minute revival feel, 30 s intervals cost ~1.5 probe-req/s
fleet-wide at 46 entries — still trivial. (Optional blast-radius trim:
`background_health_check_model_groups` scopes BOTH probing and the filter to the listed groups
(`proxy_server.py:4863-4877`, docs Step 5) — useful later if any llama.cpp-era entry ever
returns; with the Wave-1 passthrough gone it is unnecessary. Per-entry opt-out exists too:
`model_info.disable_background_health_check: true`, `proxy_server.py:4874-4876`.)

---

## Q3 — MIXED CONTEXT WINDOWS IN ONE GROUP

### Per-deployment enforcement (pre-call)

- Window source per deployment: the merged model info — process cost-map row → discovered →
  the deployment's OWN `model_info` LAST as the user layer (`model_info.rs:338-362`,
  `_router_model_info` host wrapper `router_rust/steps/precall.py:262-276`). Declared
  `model_info.max_input_tokens` therefore wins over any catalog value; a group name is not a
  deployment and carries no window — **per-deployment always wins** (there is no "alias
  model_info" to fight; see also `group_info.rs` below for the DISPLAY layer). Caveat: the
  merge starts from a catalog/stub row; the router registers every deployment name into the
  cost map as a zeroed stub at init (`model_info.rs:272-273` comment) so local `hosted_vllm/*`
  ids resolve, but this exact interaction for OUR ids is the one live-probe item §7-1 (the
  offline golden cannot see it).
- Counting: once per REQUEST per DISTINCT tokenizer, not per deployment —
  deployments map to `(encoding, framing)` keys and identical keys share one count, executed
  off the event loop (`steps_precall.py:563-578,623-626,488-520`). Local ids have no
  `openai_model` ⇒ **stand-in o200k tokenizer ⇒ counts are `estimated`**
  (`steps_precall.py:60-96,434-452`).
- Drop rule (`precall/context_window.rs:1-57` + `precall/mod.rs:80-146`): a deployment with
  `tokens > max_input_tokens` is dropped CERTAINLY only when the count was exact, or an
  estimated count exceeds **2× the window** (`STAND_IN_OVERCOUNT_MARGIN = 2`). Estimated
  counts in the 1×–2× band mark the lane UNCERTAIN; `settle` (`precall/mod.rs:148-175`) then
  drops the uncertain lanes whenever at least one certainly-fitting lane remains. So a mixed
  pool {524k, 262k×3}: a 300k prompt keeps ONLY the 524k lane (the 262k lanes are uncertain
  and get settled out); a 600k prompt drops the 262k lanes certainly (600k > 2×262k=524k) and
  the 524k lane stays uncertain-alone → kept → the provider decides. A group where every lane
  CERTAINLY overflows raises a pre-call `ContextWindowExceeded` error with no upstream hit —
  and a pick error routes through the SAME fallback logic as an attempt error
  (`call.rs:948-951`), i.e. straight into the context chain.
- Borderline band (uncertain-but-kept, provider returns its own context 400 →
  `ContextWindowExceededError` class) is handled in-group first: the retry loop marks the lane
  refused, refuses to re-pick it, and re-picks the wider sibling in the same group
  (`call.rs:1158-1167` `refuse`, `select.rs:778-782` refused-id filter) — no chain hop, one
  extra failed call. (To pin counts exactly instead: `model_info.openai_model` or a
  `custom_tokenizer` per deployment; not needed for the recommendation — the settle rule
  already makes mixed pools safe, and the cost stays one count per request.)

### `context_window_fallbacks` interaction (the D15 chain) — verdict

- The chain is keyed by model GROUP names and looked up with the lookup-group list [pre-routing
  routed group, served_as, level group, requested name] — a pool group name works exactly like
  a single-lane group name (`call.rs:221-262,425-441`; `fallback.rs:200-276`: keyed entry
  beats the `"*"` generic; provider-prefixed/stripped spellings match).
- Precedence at the tag (confirms frozen S14/S15): `ContextWindowExceededError` + a MATCHING
  context chain ⇒ the chain runs BEFORE the order ladder and before generic fallbacks
  (`call.rs:971-1019`); an UNMATCHED context error falls through to the order tiers, then the
  generic list; a group whose lanes are ALL within-window skips the chain (nothing raises).
  `max_fallbacks` caps depth (`call.rs:653-658`).
- Therefore **the D15/D23 chain SURVIVES and stays correct — but its role shifts from "primary
  relief valve" to "cross-rung last resort"** once pools span rungs: within a mixed pool, big
  prompts are steered by the pre-call/settle machinery with zero hops, borderline prompts heal
  by in-group retry-refusal, and only prompts beyond the pool's WIDEST lane ever pay a chain
  hop (alias → `route:large-context`). No rework needed; if a Wave-2 layout retires a lane-*
  compat group, drop its now-dangling chain entry (the lookup tolerates missing keys, but dead
  entries invite drift). One nuance for a `route:large-context` pool that mixes the 1M lane
  with the 262k tp2 sibling: a 600k overflow arriving at that alias is pre-call-dropped to the
  q435 lane automatically — the terminal rung stays clean.
- Group-level info surfaces (`/v1/model_group/info`, `/v1/models` metadata): `max_input_tokens`
  is DISPLAY-WIDENED to the MAX across members (`group_info.rs:357`, widen `group_info.rs:180-190`) — i.e.
  a mixed pool advertises the widest window, while routing honors each lane's own. Consumers
  doing client-side rung math off `/v1/models` will see the max — acceptable, but worth one
  line in the runbook.

---

## Q4 — CONSEQUENCES THE OWNER SHOULD OWN

| # | Consequence | Verdict at v1.113.0 |
|---|---|---|
| 1 | Answering model varies per request | Accepted (D42). Mitigated by keeping each pool ONE family: flash pools = qwen3.8-flash-next-radiance family (long-context is the family's wide-window variant, q435-tp2/q27-* are per-family geometry variants). Cross-family pools (e.g. q435-tp2 into dense-local) are the only real quality-variance knob — kept OUT of the recommendation. |
| 2 | Tokenizer pre-count cost | One count per request per DISTINCT tokenizer, async-offloaded (`steps_precall.py:563-578,488-520`) — pools do NOT multiply it; stand-in o200k keeps the CPU cost ~linear in prompt size. |
| 3 | `extra_body.priority` | Stays PER-DEPLOYMENT (`raw_params` extra forwarded per attempt). In a pool, EVERY member repeats the line — `route:urgent`'s 4 members each carry `extra_body: {priority: 3}`. Side effect: health probes inherit deployment params, so probes to the urgent pool carry priority=3 too (harmless, arguably right). |
| 4 | Budgets | `max_budget`/`budget_duration` are `litellm_params` fields (`rt_litellm_params.rs:51-52`) → per pool entry; duplication cost is YAML-only (template it), enforcement stays via the budget-limiter callback filter (docs selection "Callback filters"). Local ids price at $0 (D9) so these are dormant until T2 pricing anyway. |
| 5 | Prometheus | D25/D26 truth is unchanged — pools just widen the cardinality ONE dimension: `requested_model` = alias (as today), `model_id` + `api_base` distinguish the served lane (deployment families carry them; `requested_model` on the proxy families). Cardinality bound = #entries (~46), not #requests. RECOMMENDATION: set explicit `model_info.id` per entry (e.g. `code-long`, `code-flash`) — the registry reads it verbatim (`registry.rs` deployment id; tests `registry.rs:956-960` shape) — turning `model_id` labels and the `litellm_deployment_state` view into readable lane names and stabilizing them across config edits (hash ids churn when params churn). |
| 6 | Config duplication | ~46 model_list entries (9 compat lane groups + 37 pool entries). Each physical lane gets probed once per entry, and lane moves ("swap flash to q435 in code pool") = edits in several entries. Mitigation is chart-side: render `model_list` from a lane-map × pool spec template in `charts/litellm` (the repo idiom already renders config.yaml from root `config:` values). |
| 7 | Uniqueness law (D13) | Still satisfiable: uniqueness governs EXPOSED NAMES (each group named once); repeated `model_name` across entries is THE documented pool shape (docs load_balancing; `lane-*` groups and `route:*` groups remain distinct names). |
| 8 | Deterministic escape hatch | A client that must pin a lane keeps working via the bare-id `lane-*` groups (or `deployment_id` pinning, which even skips cooldown filters — `select.rs:466-523`). |
| 9 | Wave-1 wording erratum | The values.yaml D41 comment says "a lane cooled on REAL failure, self-lapses" and "a replicas-0 resting lane is found by the first request that pays its arena pin". Half-true: refusal failures never cool (Q1), and arena-pin latency is only paid on K8s-scale-up lanes, not pool-served ones. Suggest the Wave-2 chunk reword the comment when it lands the pools + probe pair (doc-only). |

---

## Q5 — RECOMMENDED POOL LAYOUT + YAML + ALTERNATIVES

Lanes read from `charts/litellm/values.yaml` (this branch): flash-next family =
`lane-flash-next` (gpu-radiance), `lane-flash-next-tp1` (gpu-radiance-flash-tp1),
`lane-long-context` (gpu-radiance-long-context, 524288 window), `lane-flash-next-i4r`
(gpu-radiance-i4r); q27 family = `lane-q27` (gpu-radiance-q27), `lane-q27-tp2`, `lane-q27-i4r`;
q435 family = `lane-q435` (1 048 576), `lane-q435-tp2` (262 144 rung per D29b).

### Recommended layout (option A — pools, uniform lanes, one family each)

| alias | pool members (`litellm_params` model @ api_base) | order | windows mixed? |
|---|---|---|---|
| `route:planning` | long-context, flash-next, flash-next-tp1, flash-next-i4r | none (all equal) | YES 524k+262k — safe per Q3 |
| `route:research` | same flash pool | none | YES |
| `route:explore` | same flash pool | none | YES |
| `route:code` | same flash pool | none | YES |
| `route:runner` | same flash pool | none | YES |
| `route:flash-local` | same flash pool | none | YES |
| `route:urgent` | same flash pool, each member `extra_body: {priority: 3}` | none | YES |
| `route:low` | same flash pool, each member `extra_body: {priority: 0}` | none | YES |
| `route:dense-local` | q27, q27-tp2, q27-i4r | none | no (all 262k) |
| `route:large-context` | q435, q435-tp2 | none | YES 1M+262k — wide-prompt requests pre-call-pin q435 (Q3) |
| `lane-*` compat groups | unchanged single deployments | n/a | n/a |

Design notes: uniform (orderless) lanes = every ONLINE lane takes traffic (simple-shuffle
uniform), owner scales any lane's replicas and the share follows capacity only via replicas —
that is goal (b)+(c) exactly. Where the owner later wants a strict hierarchy ("long-context
first, siblings only overflow"), set `order: 1/2` per member — same YAML shape, one key
(§Q1); accepted trade-off: order-2 lanes idle while order-1 is up. The role params
(`reasoning_effort: high|medium` per the D21/OQ-9 table) repeat per member. The D15 chain
entries for `route:*` aliases stay (last-resort ladder); the `lane-*` chain entries stay while
the compat groups exist. Keep the pair at general_settings + `enable_health_check_routing` in
router_settings exactly as §Q2 recommends.

### Exact YAML shape for ONE alias at v1.113.0 (`route:code`, D15 chain + budgets unchanged)

```yaml
# model_list (charts/litellm values `config.model_list`): the route:code POOL — one group,
# four members; no order = every online member serves; pre-call pins the wide lane for big
# prompts (§Q3). Health pair + enable_health_check_routing gate which members count as online.
- model_name: route:code
  litellm_params:
    model: hosted_vllm/qwen3.8-flash-next-radiance-long-context
    api_base: http://gpu-radiance-long-context.default.svc.cluster.local:8000/v1
    api_key: none
    timeout: 7200
    stream_timeout: 7200
  model_info:
    id: code-long            # readable model_id label (Q4-5)
    max_input_tokens: 524288
    supports_reasoning: true
- model_name: route:code
  litellm_params:
    model: hosted_vllm/qwen3.8-flash-next-radiance
    api_base: http://gpu-radiance.default.svc.cluster.local:8000/v1
    api_key: none
    timeout: 7200
    stream_timeout: 7200
  model_info:
    id: code-flash
    max_input_tokens: 262144
    supports_reasoning: true
- model_name: route:code
  litellm_params:
    model: hosted_vllm/qwen3.8-flash-next-radiance-tp1
    api_base: http://gpu-radiance-flash-tp1.default.svc.cluster.local:8000/v1
    api_key: none
    timeout: 7200
    stream_timeout: 7200
  model_info:
    id: code-flash-tp1
    max_input_tokens: 262144
    supports_reasoning: true
- model_name: route:code
  litellm_params:
    model: hosted_vllm/qwen3.8-flash-next-radiance-i4r
    api_base: http://gpu-radiance-i4r.default.svc.cluster.local:8000/v1
    api_key: none
    timeout: 7200
    stream_timeout: 7200
  model_info:
    id: code-flash-i4r
    max_input_tokens: 262144
    supports_reasoning: true
```

(`route:code` is budget-neutral today per the approved table — no `reasoning_effort` line;
`route:planning` would add `reasoning_effort: high` to EACH member, `route:urgent`
`extra_body: {priority: 3}` to each. `context_window_fallbacks` keeps
`- route:code: [route:large-context]` unchanged.)

### Alternative B — keep deterministic aliases, rely on chain/fallback only (the owner's named fallback)

Shape: today's config + health pair + optionally a generic `fallbacks:` per alias
(`{route:code: [lane-flash-next] …}`). Costs/benefits vs A:

- (+) Zero duplication (9 route entries unchanged), zero D13/param-duplication questions,
  dashboards keep today's 1:1 alias→lane story.
- (−) Cannot hide a dead lane: a SINGLE-deployment group is exactly the case the all-unhealthy
  safety net re-admits (Q1) — every request keeps paying the refused connect before any hop,
  and with `APIConnectionError` never cooling there is no self-healing path short of a manual
  config edit; cross-group hops then pay alias-level retry budgets again.
- (−) No capacity pooling: scaling a lane's replicas buys nothing for other aliases; the
  owner's "scale lanes freely" goal degenerates to "swap which single lane each alias points
  at" — back to catalog churn (the cf-178 disease the aliases exist to kill).
- Verdict: B is only defensible if the fleet goes back to single-replica-always-on lanes AND
  connection-error cooldowns get fixed upstream. As a scale-to-zero pool platform, B fails
  the D42 goals; keep it documented as the rejected baseline.

### Alternative C (considered, rejected) — one mega-pool + `model_group_alias` role names

`model_group_alias` entries are params-less pointers (frozen RESEARCH Q1, D3) — role budgets
(`reasoning_effort`, `priority`) CANNOT attach to them, so req-1 forces separate parameterized
groups per role. C would collapse every role to identical budgets; rejected on the card's own
requirement, not on mechanics.

---

## Contradictions / errata to carry (do not silently smooth)

- **D41 comment wording** ("cooled on REAL failure"; "resting lane found by the first
  request") reads as if refusal failures cool lanes; the source says they never do at this
  tag (`health.rs:86-96`, `cooldown_handlers.py:372-374`). The claim is also half-right for
  5xx (ratio rule needs a sustained failure minute). Wave-2 chunk should reword when it lands
  the pair. — *weighed: source (both layers) beats comment prose.*
- **Frozen RESEARCH Q1/S19 order-precedence table** is CONFIRMED unchanged at the tag
  (context chain > order tiers > generic fallbacks, `call.rs:971-1019`), and S19's "all
  unhealthy → bypass" + "transient 429/408 ignore" + staleness facts all re-verified with the
  one addition: staleness default is pinned to 2×300 REGARDLESS of interval (docs config
  table; `settings.rs:44-45`) — a trap for interval=60 if not set explicitly.
- **Docs placement table** puts `enable_health_check_routing` in general_settings while Router
  also accepts it via `router_settings` (`router_api.py:284`); the shipped router_settings
  placement is validator-legal and live-proven (D36/37). Either home reaches the router; keep
  one home and say so in the config comment.

## Implications for the Wave-2 plan (C-chunks)

1. Re-enable the pair in `general_settings` with the §Q2 five keys (the D41 removal is
   superseded by D42c; AM-26 flips the placement arms; keep the D36 "interval/concurrency are
   NOT router_settings" law comment).
2. Model_list becomes pool entries (chart template loop over lanes×pools recommended); every
   entry gets a stable readable `model_info.id`; D13 suite unchanged (names stay unique).
3. Chain: keep every `route:* → route:large-context` entry; keep lane-* entries while their
   groups exist; NO other chain changes needed (Q3).
4. Dashboard: no panel logic changes (D25/D26 valid); optional upgrade — a per-lane table panel
   now that `requested_model × model_id` is many-to-many, fed by the readable ids.
5. §7 live probes gate the flip (same posture as C07 item 15).

## §7 Live-probe checklist (additions to the C07 contract, pre-owner-transition)

1. Window resolution: oversized prompt to a `lane-*` single group → expect pre-call
   ContextWindowExceeded + chain hop WITHOUT an upstream vLLM hit (proves declared windows on
   `hosted_vllm` ids resolve through the stub+user layer, `model_info.rs:334-362`).
2. Probe visibility: one cycle observed in Loki/Grafana (`background_health_check_loop_started
   interval_seconds=60`) + a probe row visible on a lane (vLLM access log) carrying
   `max_tokens=16`-shaped completion.
3. Scale-to-zero UX: scale flash-next-tp1 to 0 → pool traffic keeps serving with zero refused
   requests after ≤1 interval (and ≤2 intervals at the OLD single-lane aliases, for the delta
   evidence); scale back → traffic within ~1 interval.
4. Cooldown reality check: with probes ON, confirm no `litellm_deployment_state` flapping from
   transient 429/408 (proves the ignore-transients knob).
5. Label census (item 15 extended): `model_id` readable ids present, `requested_model` still
   the alias, `fallback_model` appears only on chain hops.

## Reliability notes (self-review)

Confidence high (9/10) on all mechanics cited from source at the tag (file:line above; the two
most load-bearing — connection-errors-never-cool, staleness-fixed-default — are each verified
at TWO independent layers + docs). Medium (7/10) on: (a) pre-call windows resolving for local
ids end-to-end (stub-registration comment vs `router_model_info` raising on unmapped rows — the
live probe §7-1 decides); (b) the 2×-margin behaviour under REAL vLLM tokenizers (offline
estimate semantics are exact, provider-side verdicts are vLLM-behaviour); (c) probe traffic
never counting as spend/metrics (not read in this pass — verify with §7-2 census). Weakest
claim: that a *loaded* vLLM lane's 60 s probe timeout can hide it under sustained saturation
(plausible by code, not load-tested; mitigated by ignore-transients + concurrency cap).
Perspectives over-weighted: none — pool questions were answered core-first. Blind spot kept
open deliberately: multi-REplica LiteLLM (num_workers>1 / pod>1) would need Redis-shared
cooldown/health state to agree across workers (`health_state_cache.py` store, Redis stores
`redis/stores/{router_cooldowns,deployment_health}`) — out of scope while D9's single worker
stands, worth one line in the Wave-2 plan's risks.

## Sources (all fetched 2026-12-11, tag v1.113.0 unless noted)

| # | Source | Used for |
|---|---|---|
| P1 | `litellm/router.py` @tag (raw.githubusercontent) | facade/Rust-core delegation |
| P2 | `litellm/rust/crates/router-core/src/select.rs` | filter chain, simple_shuffle, order narrow, safety nets |
| P3 | `litellm/rust/crates/router-core/src/call.rs` | retry loop, order walk, chain precedence, last-resort |
| P4 | `litellm/rust/crates/router-core/src/health.rs` | cooldown law, ratio constants, lazy re-admission |
| P5 | `litellm/rust/crates/router-core/src/health_routing.rs` | health filter, staleness read, KeepAll |
| P6 | `litellm/rust/crates/router-core/src/{registry,settings,weights,strategy,fallback,error,config,group_info,model_info}.rs` + `precall/{mod,context_window}.rs` | order/weight/cooldown_time reads, defaults, chains, FailureKind, router_settings surface, group display widen, model-info merge |
| P7 | `litellm/rust/crates/router-types/src/{routing,router_settings,litellm_params}.rs` | strategy spellings, settings keys, params fields |
| P8 | `litellm/proxy/proxy_server.py` :2129-2130,:4574-4811,:7395-7414 | health loop, keys, state write, transient-ignore |
| P9 | `litellm/proxy/health_check.py` + `litellm/litellm_core_utils/health_check_helpers.py` + `litellm/main.py` (ahealth_check) | probe payload/mode/timeout/max_tokens ladder |
| P10 | `litellm/router_api.py:231-296` | ROUTER_INIT_ARGS (D36 law re-confirmed) |
| P11 | `litellm/router_utils/cooldown_handlers.py`, `router_utils/health_state_cache.py`, `router_strategy/simple_shuffle.py`, `constants.py` | Python-layer cross-checks, constants |
| P12 | docs.litellm.ai/docs/proxy/health_check_routing + /docs/router/learn/selection (live pages 2026-12-11) | cadence table (staleness-fixed trap), order/chain docs, safety nets |
| P13 | This ticket: RESEARCH.md (S5/S6/S14/S15/S19 — confirmed), DECISIONS D13-D17, D21, D23, D25-D26, D29, D36-D42, CARD.yaml, charts/litellm/values.yaml | context, chain, lane map, placement laws |
