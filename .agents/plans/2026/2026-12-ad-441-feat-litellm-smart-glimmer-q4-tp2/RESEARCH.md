# RESEARCH — AD-441 (LiteLLM Smart → glimmer-q4-tp2, multi-pod Smart group)

## Upstream LiteLLM model-group semantics — is a multi-deployment Smart/Fast group viable?

Scope of this round (one distinct ask, coordinator-commissioned): **upstream
LiteLLM `model_list` / Router semantics only**. Radiance scaling and in-repo
precedent are NOT re-researched here; they are grounded in `EXPLORE.md`
(one radiance release cannot run `replicas > 1` on the 2-of-2 R9700 TP2 pool;
the repo has no duplicate-`model_name` precedent and `test_uniqueness`
forbids duplicates). This section answers what upstream LiteLLM itself
permits, so the plan can decide whether a duplicate-`model_name` group is a
real option at all.

Upstream sources were read live on 2026-12-22 via `global-searxng`
(`searxng_web_search` / `web_url_read`) and direct fetches of
`BerriAI/litellm` raw files — both `main` and, where a claim is
load-bearing, the pinned tag `v1.114.2` (the image this repo ships:
`charts/litellm/values.yaml:1436`, `tag: 1.114.2`). Repo files cited below
are used only to state the shape being evaluated, never as upstream evidence.
The `dev-gptr-mcp` `deep_research` run timed out before returning; all
findings below come from the docs/source reads themselves.

### TL;DR

1. **Yes — duplicate `model_name` is the canonical LiteLLM group mechanism**, not an
   error: every `model_list` entry sharing a `model_name` is one deployment
   in one group; the Router picks inside the group. No upstream rejection or
   overwrite of a duplicate name was found [1][2][3].
2. **`simple-shuffle` (the default, even when unset) spreads traffic across a
   group's deployments**, weighted by per-request weights → `weight` → `rpm`
   → `tpm` → uniform random; `least-busy` and `usage-based-routing` pick by
   in-flight count / lowest current TPM instead [4][5][6].
3. **Per-row `reasoning_effort` and `extra_body.priority` are per-deployment,
   not group-level**: they ride the picked deployment's `litellm_params` and
   are shallowly overridden by request kwargs; collapsing 36 `route:*` rows
   into one group would make the effort/priority a property of whichever
   member was picked, not of the role addressed [7][8][9].
4. **`hosted_vllm` + ClusterIP `api_base` + ConfigMap `config.yaml` impose no
   upstream constraint**; the one identity trap is that a member distinguished
   *only* by `model_info` collides on derived deployment id unless it gets an
   explicit distinct `model_info.id` [10][11][12].
5. **Verdict: semantically viable, operationally not a load-balancing win on
   this hardware** — with only one TP2 lane runnable at a time, a second
   member is a failover target (`order`), not a spread target; keeping the
   36 per-row profiles costs 2× the rows (or loses the profiles) plus a
   `test_uniqueness` rewrite. See §5.

### Perspectives consulted

- **Router-core maintainer** — the current `docs/router/learn/*` pages
  (concepts, deployments-and-model-groups, selection, strategies, names),
  read against `main` source (`router_strategy/simple_shuffle.py`,
  `router_api.py:deployment_id`, `router_rust/invoke/{shaping,endpoints}.py`).
- **Proxy-config operator** — `docs/proxy/{configs,config_settings,
  load_balancing}.md` and `docs/routing.md` (the older, still-linked
  strategy pages), read against the `v1.114.2` tag for the default and the
  param-merge path.
- **Provider surface** — `docs/providers/vllm.md` and
  `docs/reasoning_content.md` for `hosted_vllm` / `reasoning_effort` /
  `model_info.supports_reasoning` handling.
- **Repo shape (context only)** — `EXPLORE.md` and
  `charts/litellm/values.yaml` (current anchor sites, route-row shape,
  `routing_strategy: simple-shuffle` at `:248`, image pin at `:1436`).

### 1. Multiple `model_list` entries sharing one `model_name` form a deployment group

**Yes — this is the defined unit of load balancing.** "A model group is every
deployment that shares a `model_name`. Callers ask for a group, never for a
deployment, and the router picks a deployment inside it. Load balancing,
retries and cooldowns all happen inside one group, and fallbacks move a
request from one group to another" [1]. The proxy load-balancing page states
the same in one line: "LiteLLM automatically distributes requests across
multiple deployments of the same model using its built-in router" and shows
three entries with `model_name: gpt-6-luna` and different `api_base`/`rpm`
as the quick-start [2]. The YAML-config page repeats it: "If multiple with
`model_name=gpt-6.1-sol` [there is] Load Balancing" [3].

Rules per entry (a deployment = one `model_list` entry [1]):

| Aspect | Rule |
|---|---|
| `model_name` | The group key; identical across members. Nothing else needs to match. |
| `litellm_params.model` | The provider call's model string; members may differ (e.g. different served ids). |
| `litellm_params.api_base` | The backend URL; members may differ. No upstream rule requires distinctness — distinctness is what makes them distinct backends. |
| `litellm_params.weight` / `rpm` / `tpm` | Per-deployment pick weights / limits; read by `simple-shuffle` and the usage-aware strategies and pre-call checks [1][4]. `rpm`/`tpm` may also sit at deployment top level or in `model_info` [2]. |
| `litellm_params.order` | In-group priority, lowest first; see §2. Give every member an order or none — mixing drops the unordered members [5]. |
| `model_info.id` | The deployment's identity; cooldowns, counters, usage and health are keyed by it. Omitted → derived (see below) [1]. |

**Duplicate `model_name` is never rejected or overwritten.** The router
"builds deployments from config in order… An entry that fails to build is
skipped, and the rest still build" [1] — the failure unit is the individual
entry (bad secret/provider/validation), not the shared name. The proxy
config-ownership page confirms the same from the DB side: "a database model
never replaces a same-named YAML entry but becomes an additional deployment
that gets load balanced with it" [3]. What *can* collide is deployment
**identity**, not the name: when `model_info.id` is omitted, the id is a
SHA-256 over the model group and every `litellm_params` key/value in order
[1][11] (verified at `v1.114.2`, `litellm/router_api.py:deployment_id`).
"Two entries with the same id both stay in the group and share that state,
and a lookup by id returns the later one" [1] — so identical `litellm_params`
under one name is a legal group of two, but the pair shares cooldown/usage
state and id-based addressing sees only the later entry. Distinct
`api_base`/`model` (the normal multi-backend case) hash to distinct ids
automatically.

### 2. Routing across one group: `simple-shuffle`, `least-busy`, `usage-based`, and the default

**With `routing_strategy: simple-shuffle`, traffic does spread across the
group's deployments.** `simple-shuffle` "picks a weighted random one" [4];
the weight source order is: per-request/per-key/team `_router_weights` →
`weight` → `rpm` → `tpm` → uniform random, and "the first source with a
positive value on any candidate is used for all candidates, and a candidate
that does not set it gets weight 0" [4]. The implementation at the pinned
tag confirms the same chain (`_metric_weight` over `("weight", "rpm",
"tpm")`, then `random.choices(healthy_deployments, weights=normalized)`)
[6]. With no `weight`/`rpm`/`tpm` on any member, the pick is uniform —
including over a member that is down, until cooldown/health filters remove
it (see below). `simple-shuffle` "needs no state. The other strategies keep
their own counters" [4].

| Strategy | Pick | State / notes |
|---|---|---|
| `simple-shuffle` (default) | Weighted random among filtered deployments | Stateless; recommended for production [4][5]. |
| `least-busy` | "the deployment with the fewest requests in flight" [4] | In-flight counters, fed by logging callbacks [4]; suited to high concurrency [5]. |
| `usage-based-routing` / `usage-based-routing-v2` | "the deployment with the lowest tpm this minute that stays under its tpm and rpm" [4] | Per-minute usage counters; "In production, we use Redis to track usage (TPM/RPM) across multiple deployments" [5]; docs warn it is "bad for perf" / not recommended for production due to Redis-operation latency [5]. |
| `latency-based-routing` | Lowest recent latency (time to first token for streams), within a buffer [4] | Latency samples [4]. |
| `cost-based-routing` | Cheapest deployment still under its limits, via the model cost map [4] | A `hosted_vllm` served id not in the cost map defaults to a `$1` deployment cost in the old docs' description [5] — i.e. cost ranking between two unmapped local deployments is meaningless. |

**Default when no strategy is set: `simple-shuffle`.** The proxy
load-balancing page: '"simple-shuffle" routing strategy is used by
default' [2]; the strategies table marks `simple-shuffle` "(default)" [4];
and the pinned `v1.114.2` `Router.__init__` signature itself defaults
`routing_strategy: RoutingStrategyName = "simple-shuffle"` [6].

Two filters run *before* any strategy, and they matter for a
q4+q8 group: the **order filter** keeps only the lowest `order` present
among filtered candidates, and `order: 2` members "see traffic only when the
fallback walk targets the group at that order, after every `order: 1`
deployment failed for the request" [5] — so `order` is failover, not
spreading. The **pre-call checks** (repo sets `enable_pre_call_checks:
true`, `charts/litellm/values.yaml:260`) drop a deployment whose
`max_input_tokens` the prompt exceeds, and drop deployments that cannot
take a requested parameter [5] — so a group member with a smaller declared
window is skipped for big prompts even under `simple-shuffle`.

### 3. Per-row params in a one-name group: `reasoning_effort`, `extra_body.priority`, `model_info`

There is **no group-level `litellm_params` block** in `model_list`: every
entry is independent, and `router_settings` is global to the whole proxy
[1][3]. What a request actually sends is built from the **picked
deployment's** `litellm_params` only: "`litellm_params` holds mostly the
arguments for the provider call, which the router passes on unchanged when
the deployment is picked. The router reads a few of them itself"
(`weight`/`rpm`/`tpm`, `order`, `tags`, timeouts, `max_parallel_requests`)
[1]. The config page likewise: "`litellm_params`: all params accepted by
`litellm.completion()`", including model-specific defaults such as
`temperature` and `max_tokens` [3].

The merge is per attempt and shallow, verified in source at both `main`
and `v1.114.2`: the attempt builds `params` from the picked deployment's
`litellm_params` (`_deployment_params`), sanitizes it only when the
*request* carries a `reasoning_effort` (dropping the deployment's
`thinking` / nested `effort` carriers, including inside `extra_body`), then
forms the call as `{**params, **named}` — request kwargs win on duplicate
top-level keys [7][8]. Consequences for this repo's shape:

- **`reasoning_effort` is per-deployment.** If the 36 `route:*` rows became
  36 members of one `Smart`/`Fast` group, each member's
  `reasoning_effort` (high/xhigh/medium…) would survive — but only for
  requests that happened to pick that member. A caller addressing `Smart`
  (instead of `route:coord-hard`) would get a random member's effort, and
  any `reasoning_effort` the caller sends overrides the member's outright.
  The role→effort mapping the route names exist to provide would be lost.
  (`reasoning_effort` in `litellm_params` is a legitimate completion param:
  the reasoning docs show `thinking` set in `litellm_params` in
  `config.yaml` [9], and the vLLM page shows `reasoning_effort` as a
  request-level param for `hosted_vllm` [10].)
- **`extra_body.priority` is per-deployment, and fragile in a specific
  way.** It survives only when the picked member declares it *and* the
  request does not send its own `extra_body` — because the merge is
  shallow, a request-level `extra_body` replaces the member's whole
  `extra_body`, priority included. The request-`reasoning_effort`
  sanitization pops only `reasoning_effort`/`thinking`/`effort` carriers
  inside `extra_body`; `priority` itself is not touched by that path [7].
  In a group, priority would therefore be a property of the picked member,
  not of the role addressed — exactly the D-P34/D-P6 role-urgency scheme
  (`charts/litellm/values.yaml:127-131`) that distinct `route:*` names
  currently preserve.
- **`model_info` is per-deployment at request time, merged at group
  listing time.** `model_info` is metadata; the router reads from it only
  access/cooldown/`blocked` fields, and "everything else is kept as written
  and handed back to callers that read the registry" [1]. Request-time
  enforcement uses the *picked* deployment's own resolved info: the
  pre-call context-window stage drops a deployment when the prompt exceeds
  *its* `max_input_tokens` (from `get_router_model_info`, i.e. the
  deployment's explicit `model_info` outranking the cost map) [12]. By
  contrast, the group-level `/v1/model/info` view is a merge across the
  group's deployments, seeded from the first deployment, with token limits
  reported as "the widest explicitly set in any deployment's
  `model_info`" [12]. So in a group, a small-window member is correctly
  filtered out for big prompts, while the group listing overstates the
  smallest member's window. `supports_reasoning: true` in `model_info` is
  the sanctioned way to declare reasoning support for a custom model the
  cost map does not know [9] — and the repo deliberately does *not*
  declare `reasoning_effort_levels`/`rounding` yet (D23,
  `charts/litellm/values.yaml:132-135`), so a group would inherit the same
  deferral per member.

Net: folding 36 distinct profiles into one group preserves the bytes only
as *member* properties; the addressing that makes them meaningful
(`route:coord-hard` ⇒ `xhigh` + priority 3) is what disappears.

### 4. Constraints for this repo's shape

- **`hosted_vllm` deployments**: the provider is just
  `model: hosted_vllm/<served-id>` + `api_base: <url>` in `litellm_params`
  [10] — the exact shape every lane row already uses. Nothing upstream
  restricts a group to one provider or one `model` value; the load-balancing
  examples routinely mix providers under one `model_name` [2][5]. Two
  glimmer members (`hosted_vllm/muse-glimmer-30b-i4r` @ q4 Service,
  `hosted_vllm/muse-glimmer-30b-i8` @ q8 Service) are a textbook group.
- **`api_base` as ClusterIP services**: no upstream constraint found —
  `api_base` is an opaque URL string passed to the provider call; the
  router never resolves or validates it against DNS/kind. Distinct
  `gpu-radiance-glimmer-{q4,q8}-tp2…:8000/v1` bases hash to distinct
  deployment ids [11], and a second pod behind the *same* Service would
  simply be the same deployment (Kubernetes' own balancing), which is why
  EXPLORE's `replicas > 1` dead-end is a capacity fact, not a LiteLLM one.
- **`config.yaml` via ConfigMap, not the UI**: the proxy reads
  `config.yaml` (`litellm --config /app/config/config.yaml` in this chart
  [3]); since v1.103.0, keys declared in the file are file-owned and UI
  writes to them are refused with a 400, while `model_list` is the
  exception — UI/API-added models are stored in `LiteLLM_ProxyModelTable`
  and "served alongside your YAML models" as *additional deployments of
  the same name* [3]. The repo pins `1.114.2` (> v1.103.0) and flips
  `store_model_in_db: true` on the gpu seat
  (`charts/litellm/templates/configmap-litellm.yaml:23`), so a UI-added
  `Smart` deployment would silently join the group — a drift vector for
  any future group, and a reason the group, if adopted, must stay
  Git-owned. With `store_model_in_db` off, "the database is never read for
  config, so your `config.yaml` is fully authoritative" [3].
- **Member distinguished by `model_info` only**: possible in the list,
  but identity is the trap. The derived id hashes only `model_name` +
  `litellm_params` [11]; two entries with identical `litellm_params` and
  differing only in `model_info` (say, different `max_input_tokens`)
  derive the *same* id, share cooldown/usage state, and an id lookup
  returns the later one [1]. Give every member an explicit, distinct
  `model_info.id` (as the load-balancing docs' own multi-region example
  does [2]) and they are cleanly distinguishable. Note also that
  per-request `_router_weights` are keyed by `model_info.id` [4], so
  weight-pinning to a specific member is impossible without distinct ids.

### 5. Verdict for this card

**A multi-deployment `Smart`/`Fast` group is viable in LiteLLM semantics.**
Duplicate `model_name` entries with distinct `hosted_vllm` `api_base`/
`model`, explicit `model_info.id`s, and `simple-shuffle` (already the
repo's `router_settings`) would spread requests across q4 and q8, with
in-group retries and cooldowns, and `order` available as a failover rung
if the spread is unwanted [1][2][4][5]. Nothing upstream needs changing;
the work is config shape + tests.

**But on this hardware it buys failover, not load balancing.** EXPLORE
grounds that only one TP2 glimmer lane can run at a time (2-of-2 R9700
pool; the second pod sits `Pending`). Under `simple-shuffle` with no
`weight`/`rpm`/`tpm`, the router would pick the down member ~50% of the
time and recover only via retry/cooldown — worse than today's single
anchor. The honest multi-member shape on current capacity is `order: 1`
live lane + `order: 2` standby lane (failover on failure, §2), or
`weight`/`rpm` skewed to the live lane. True spreading requires a second
GPU capacity (distinct release/host) — the EXPLORE precondition, not a
LiteLLM one.

**Cost vs the single-anchor site.** Today: one `&leg-smart-live` anchor
definition (currently on the `lane:glimmer-q8-tp2-1m` row,
`charts/litellm/values.yaml:613-614` — note: the launch brief said "on the
Smart row"; git shows the anchor on the q8 lane row and the `Smart` row
duplicating its bytes literally, `:416-423`) plus 36 `route:*` rows that
merge it and each carry their own `reasoning_effort` /
`extra_body.priority` / `model_info` as siblings. A group conversion
costs:

- **2 anchors instead of 1** (`&leg-smart-q4`, `&leg-smart-q8`), and the
  `Smart`/`Fast` tier rows become 2-entry groups.
- **The 36 route rows double (36 → 72 entries)** if every role profile is
  to keep both backends — or the profiles collapse into member properties
  and the `route:*` addressing loses its effort/priority meaning (§3).
  Either way the per-row stamps stop being a one-line merge.
- **Every member needs an explicit distinct `model_info.id`** (§4), and
  the group needs a `weight`/`rpm`/`tpm` policy, or a deliberate
  `order` failover policy — a new decision the single-anchor shape never
  had to make.
- **Test-law churn**: `test_uniqueness` / `airouter_testlib.py` currently
  require every `model_name` ∪ `model_group_alias` to resolve exactly
  once (EXPLORE §2) — a group breaks that law by design, so the test,
  the golden `config.yaml`, and the fallback-chain tests all need a
  group-aware rewrite, not a one-line exception. (This is repo cost, not
  upstream; flagged here only because it dominates the diff.)

Recommendation for the plan: keep the single-anchor `Smart` (and `Fast`)
definition; if q4 must serve as a standby, express it as an `order: 2`
member of a two-entry `Smart` group (or a fallback), not as a
`simple-shuffle` peer, until a second GPU capacity exists. A
load-balancing group is a future-capacity card, not this one.

### Contradictions and how to weigh them

- **Weight precedence.** The deployments page says "`weight`, `rpm`,
  `tpm` | `simple-shuffle` weights, in that order of preference" [1],
  while the strategies page and `simple_shuffle.py` put per-request
  `_router_weights` first, then `weight`, `rpm`, `tpm`, else uniform [4][6].
  Weigh the strategies page + source (they agree); the deployments-page
  row is the same list minus the per-request tier.
- **`max_input_tokens` source.** The selection page says pre-call limits
  "come from the model cost map" [5]; the router-core source instead
  resolves each deployment's own `get_router_model_info` value, with an
  explicit `model_info` value outranking the cost map [12]. Weigh the
  source: the local glimmer ids are not in the cost map anyway, so the
  explicit `model_info` value is what the repo's checks use either way.
- **Pre-v1.103 vs now.** Older docs/recollection had the database win over
  `config.yaml`; since v1.103.0 the file owns declared keys and `model_list`
  DB rows are additive deployments [3]. The repo pins `1.114.2`, so the
  newer rule applies — but any live behavior observed on an older image
  would not.
- **`usage-based-routing` naming.** The routing page lists it as an async
  v2 with `usage-based-routing` kept for old configs [5]; the strategies
  table lists both `usage-based-routing-v2` and `usage-based-routing`
  [4]. The plan should pin the exact literal against the `1.114.2`
  `Router` signature rather than copying a docs example.
- **Anchor location (repo, not upstream).** The launch brief described
  `&leg-smart-live` as sitting "on the Smart row"; the branch shows it on
  the `lane:glimmer-q8-tp2-1m` row with the `Smart` row duplicating the
  bytes literally (`charts/litellm/values.yaml:613-614` vs `:416-423`).
  The §5 cost count uses the git truth (one anchor + one literal
  duplicate), which is slightly worse than the brief's single-site
  picture.

### Implications for the plan

1. Do not treat duplicate `model_name` as an upstream blocker — it is the
   sanctioned group mechanism. The blockers are capacity (EXPLORE) and
   the repo's uniqueness law, both of which the plan must explicitly
   retire or route around.
2. If a group is adopted, decide `order` (failover) vs `weight`/`rpm`
   (spread) up front; `simple-shuffle` with equal, unweighted members
   and one down member is a coin-flip failure mode, not load balancing.
3. Give every group member an explicit distinct `model_info.id`; without
   it, members with identical `litellm_params` share identity state.
4. Preserve the 36 per-row `reasoning_effort` / `extra_body.priority`
   stamps by keeping `route:*` as separate single-deployment groups, or
   accept that effort/priority become picked-member properties. There is
   no group-level params block to save them.
5. Keep `Smart`/`Fast` Git-owned: on the gpu seat `store_model_in_db` is
   on, and a UI-added same-named model would silently join the group.

### Open questions

- Does the live proxy (which EXPLORE found already pointing `Smart` at
  q4 while git says q8) run `1.114.2`? The version-sensitive claims above
  (config ownership, `usage-based-routing-v2` literal) assume it.
- Should a future two-capacity group use `least-busy` (in-flight) instead
  of `simple-shuffle`? Untested here — needs a live probe with two
  runnable lanes, which current capacity cannot provide.
- Is `model_info.reasoning_effort_levels` declaration (deferred by D23)
  needed before any `Smart` group ships, so the per-member effort clamp
  is defined rather than inherited from the lane default?

### Sources

[1] LiteLLM docs — "Deployments and model groups"
    https://docs.litellm.ai/docs/router/learn/deployments_and_model_groups
[2] LiteLLM docs — "Proxy - Load Balancing"
    https://docs.litellm.ai/docs/proxy/load_balancing
[3] LiteLLM docs — "YAML configuration" (incl. config.yaml vs database
    settings, since v1.103.0)
    https://docs.litellm.ai/docs/proxy/configs
[4] LiteLLM docs — "Strategies, routing groups and sub-routers"
    https://docs.litellm.ai/docs/router/learn/strategies
[5] LiteLLM docs — "Router - Load Balancing" (routing strategies) and
    "How a deployment is picked" (filter chain / order)
    https://docs.litellm.ai/docs/routing
    https://docs.litellm.ai/docs/router/learn/selection
[6] BerriAI/litellm source, tag `v1.114.2` — `litellm/router.py`
    (`routing_strategy` default `simple-shuffle`);
    `litellm/router_strategy/simple_shuffle.py` (weight → rpm → tpm →
    uniform via `random.choices`).
[7] BerriAI/litellm source, `main` and `v1.114.2` —
    `litellm/router_rust/invoke/shaping.py`
    (`update_kwargs_with_deployment`,
    `deployment_params_with_request_reasoning_override`) and
    `litellm/router_rust/invoke/endpoints.py` (`_deployment_params`,
    attempt `final = {**params, **named}`).
[8] LiteLLM docs — "Router concepts" (deployment / model group /
    strategy overview)
    https://docs.litellm.ai/docs/router/learn/concepts
[9] LiteLLM docs — "'Thinking' / 'Reasoning Content'"
    https://docs.litellm.ai/docs/reasoning_content
[10] LiteLLM docs — "vLLM" (`hosted_vllm/`, proxy config, reasoning effort)
    https://docs.litellm.ai/docs/providers/vllm
[11] BerriAI/litellm source, `main` and `v1.114.2` —
    `litellm/router_api.py:deployment_id` (SHA-256 over model group +
    `litellm_params` only).
[12] BerriAI/litellm source, `main` — `litellm/types/router.py`
    (`DeploymentModelListingInfo`: widest explicit `model_info` window;
    `ModelGroupInfo`), `litellm/rust/crates/router-core/src/precall/
    context_window.rs` + `precall/mod.rs` (per-deployment
    `max_input_tokens` from `get_router_model_info`),
    `litellm/rust/crates/router-core/src/group_info.rs` (group info merged
    across deployments, seeded from the first).

Repo-shape references (not upstream evidence): `EXPLORE.md` in this
folder; `charts/litellm/values.yaml` (`:248` routing strategy, `:260`
pre-call checks, `:401-423` Fast/Smart rows, `:613-622` q8 lane +
`&leg-smart-live`, `:1436` image pin `1.114.2`).

# RESEARCH — AD-441 naming-scheme redo: `reasoning_effort` vocabularies (coord / reconcile / agent-board)

Scope of this round (one distinct ask, coordinator-commissioned, owner
direction 2026-12-22): confirm whether Glimmer 1.5 supports
`reasoning_effort: xhigh` on the radiance engine, the same check for the
other live radiance models, the cloud picks for a future Heavy /
Experiment mapping, and the coord / reconcile / agent-board
default-easy-hard mapping table under an xhigh assumption. Branch
verified in this checkout: `ad-441-feat-litellm-smart-glimmer-q4-tp2`
(`git branch --show-current`, not `main`). Sources read live
2026-12-22: the radiance `v2.12.0` tarball (Codeberg API + archive,
fetched into `/tmp/opencode/`), upstream chat templates and model cards
via Hugging Face raw files, the live gpu-cluster pod logs via
`readonly-gpu-kubernetes` (read-only), and this repo's own
`charts/litellm/values.yaml`, `services/gpu/prod/values.yaml`,
`.agents/loops/card-reconcile.md`, `.opencode/opencode.jsonc` and the
`pipeline-models` skill. The `dev-gptr-mcp` `deep_research` run was not
needed: the engine question is decidable from engine source plus a live
boot print.

### TL;DR

1. **Glimmer 1.5 DOES support `xhigh` — proven live, not just on paper.**
   The running `gpu-radiance-glimmer-q4-tp2` pod (radiance 2.12.0) boot
   printed `chat: the template takes reasoning_effort low, medium, high,
   xhigh` and `a request naming no reasoning_effort renders as 'xhigh'`.
   The upstream Meta template defaults to `xhigh` and maps it to a
   reasoning strength of 512; live request logs show `reason` token
   counts, i.e. thinking is emitted. The xhigh assumption for the Smart
   leg is **grounded** (§1).
2. **The engine has no fixed vocabulary.** Radiance probes the model's
   chat template at boot (renders `low`/`medium`/`high`/`xhigh`/`max`)
   and refuses any word the template refuses with a loud 400
   `unsupported_value` naming the legal set. Legal words are therefore a
   property of the pack's template, not of the engine (§1, §2).
3. **Every shipped radiance lane accepts `xhigh`** — swift (live boot
   receipt: `{low, high, xhigh}`, default `high`), flash and swift-flash
   (template-grounded: `{xhigh, medium, low}`, default `xhigh`), glimmer
   q4 (live) and glimmer q8 (same template family, live receipt not yet
   read — q8 is not running). The vocabularies differ on `medium` vs
   `high`; `xhigh` is the only word legal on all four families (§2).
4. **q27 and strata are retired** — no q27/strata release exists in
   `services/gpu/prod/values.yaml` any more; the only radiance releases
   are the seven flash/swift/glimmer ones. The old two-vocabulary
   doctrine (flash `{low, medium, xhigh}` / q435 `{low, high, xhigh}`)
   survives only in the sense that swift still rides the q435-family
   vocabulary (§2).
5. **Cloud candidates for Heavy / Experiment are already catalogued**
   (OpenRouter Qwen 2.4T / 27B / flash, GPT-6 Astra, Qwen3.8-Max,
   DeepSeek V4.1 flash — §3), all effort-unproven except the two Qwen
   rows the pipeline-models table already marks `variant xhigh`.
6. **The coord / reconcile / agent-board table (§4) is grounded for
   coord and agent-board under current git truth** — every cell's word
   is legal on its backend — **except reconcile**, whose loop literal
   names a retired served id (`…-radiance-long-context`) and whose
   rename is an owner leg on a byte-frozen file. A rename touches the
   loop file only through a fresh owner ruling, never an agent edit.

### 1. Does the radiance engine accept `reasoning_effort: xhigh` for Glimmer 1.5?

**Yes — and the distinction the owner asked for is decidable: the
engine accepts the word AND the model emits thinking at that level.**

How the engine decides (source, radiance `v2.12.0`):

- `core/server/server.cpp:355` `Server::probe_reasoning_efforts()`:
  renders the model's chat template with each of
  `low, medium, high, xhigh, max` and keeps the ones that render; a
  nonsense word that also renders means the template takes any word
  (publishes no set). The probed set becomes `lim_.reasoning_efforts`.
  `core/engine_server.cpp:1513-1528` logs it at startup:
  `chat: the template takes reasoning_effort <set>; …` plus
  `chat: a request naming no reasoning_effort renders as '<word>', the
  template's own default`.
- `core/server/oai.cpp:1330-1334`: "Reasoning effort is the template's
  vocabulary, so there is no allow-list … Every other word is passed as
  template context; a template that refuses it says so through
  `ChatPrompt::error`."
- `core/server/oai.cpp:1205-1230` `template_refusal()`: with a known
  probed set and an effort outside it, the request is answered 400 with
  `code: "unsupported_value"`, message `'<word>' is not a level this
  model's chat template takes. It takes <set>`, and `supported` listing
  `none, minimal` plus the set. `none`/`minimal` are the engine's
  thinking-off switch, not template levels (`oai.cpp:1172`); `off` is
  a client alias of `none`. A deployment `--reasoning-effort-map`
  rewrites a word before the template sees it (the Danielkgr pack card
  uses `reasoning-effort-map: {max: xhigh}`); no repo lane authors one.

Glimmer 1.5's template (upstream, `meta-models/Muse-Glimmer-1.5-30B`
`chat_template.jinja`, fetched live):

```jinja
{%- set reasoning_effort = reasoning_effort | default('xhigh', true) -%}
{%- set reasoning_effort_map = {'low': 8, 'medium': 32, 'high': 256, 'xhigh': 512} -%}
{%- if not (reasoning_effort is string and reasoning_effort in reasoning_effort_map) -%}
    {{- raise_exception('Unsupported reasoning_effort: ' ~ reasoning_effort ~ '. Expected one of: low, medium, high, xhigh.') -}}
{%- endif -%}
```

So the template itself takes exactly `{low, medium, high, xhigh}`,
defaults to `xhigh`, and turns `xhigh` into a system-prompt reasoning
strength of 512 (`Reasoning strength: 512`). The Meta model card states
the same in prose: "Set it with the `reasoning_effort` request
parameter … to low, medium, high, or xhigh. The default is xhigh."
(also the vLLM blog, 2026-12-21: "lets you set its reasoning effort
from `low` to `xhigh`"; "At `xhigh` reasoning effort, Meta reports
74.1 on DeepSWE v1.1 …").

Live proof on this fleet (`readonly-gpu-kubernetes`, pod
`gpu-radiance-glimmer-q4-tp2-c69795bdb-wlcrm`, `tail: 12000`, read
2026-12-22):

```
I chat: the template takes reasoning_effort low, medium, high, xhigh; 'none' and 'minimal' turn thinking off
I chat: a request naming no reasoning_effort renders as 'xhigh', the template's own default (--reasoning-effort sets another)
I STARTUP REPORT -- radiance 2.12.0
```

The same log's request lines show `reason=<n>` equal to the generated
token count on most turns (e.g. `gen=487 reason=487`), i.e. the
reasoning block is emitted, not just accepted. **Conclusion: implement
xhigh for glimmer — the plan's `route:coord-hard` / `route:plan-hard`
xhigh bytes on `*leg-smart-live` (`charts/litellm/values.yaml:744`,
`:1159`) are legal on the q4 lane today.** One caveat, stated plainly:
the Danielkgr IQ4R/IQ8R packs say their template "was adapted for the
Radiance Jinja implementation and for disabling thinking on plain chat
requests" — the live boot print above is the receipt that the adapted
template still takes `xhigh`, so the adaptation does not void the
finding. The q8 lane shares the same upstream template and the same
converter family, but no q8 boot print was read (q8 is not running:
live replicas 0, git 1 — see EXPLORE §3), so q8's set is
template-grounded, not live-proven.

### 2. The other live radiance models

The services roster (`services/gpu/prod/values.yaml:200-305`) has
exactly **seven** radiance releases — no q27, no strata, no q435
release any more (AD-437 drop 8 / C04 prune; `pipeline-models` records
both retirements). Per-lane vocabularies, defaults and refused words:

| Lane (release / served id) | Legal words | Default (no effort sent) | Refused → loud 400 `unsupported_value` | Evidence |
|---|---|---|---|---|
| `lane:glimmer-q4-tp2-1m` (`radiance-glimmer-q4-tp2` / `muse-glimmer-30b-i4r`) | `low` · `medium` · `high` · `xhigh` | `xhigh` | `max`, `off`-as-level (off = thinking-off alias) | **Live boot print** (above) + Meta template |
| `lane:glimmer-q8-tp2-1m` (`radiance-glimmer-q8-tp2` / `muse-glimmer-30b-i8`) | `low` · `medium` · `high` · `xhigh` (same template) | `xhigh` | `max` | Template only — no live boot print read |
| `lane:swift-tp1-1m` / `lane:swift-tp2-1m` (`radiance-swift-tp1/-tp2` / `swift-qwen4-35b-tp1/-tp2`) | `low` · `high` · `xhigh` | `high` | `medium`, `max` | **Live boot print** on `gpu-radiance-swift-tp1-7ffc5d77dc-tf525` (radiance 2.12.0): `the template takes reasoning_effort low, high, xhigh … renders as 'high'`; Qwen4-35B-A3B card: supported levels `xhigh, high, low, off`, default `high` |
| `lane:flash-tp1-524k` / `lane:flash-tp2-524k` (`radiance-flash-tp1/-tp2` / `qwen3.8-flash-next-tp1/-tp2`) | `xhigh` · `medium` · `low` | `xhigh` | `high`, `max` | Template: `Qwen/Qwen3.8-Flash-Next` `chat_template.jinja:47-49` (`default('xhigh')`, raise unless in `('xhigh', 'medium', 'low')`); repo doctrine `values.yaml:698-701` and `pipeline-models` lane table. Both lanes rest at replicas 0 in git — no live boot print read |
| `lane:swift-flash-tp2-524k` (`radiance-swift-flash-tp2` / `swift-flash-tp2`) | `xhigh` · `medium` · `low` | `xhigh` | `high`, `max` | Template: `ukisai/Swift1.5-Qwen3.8-Flash-Next` `chat_template.jinja:47-49` — byte-identical flash-family ladder. Parked at replicas 0, pack facts PLACEHOLDER (AD-401 C04/C05) — no boot print possible yet |

Notes:

- **`xhigh` is the only word legal on all four families.** `medium` is
  illegal on swift (Qwen4 family), `high` is illegal on flash and
  swift-flash. That is exactly why the repo's two disjoint
  vocabularies (flash `{low, medium, xhigh}` / q435 `{low, high,
  xhigh}`, `values.yaml:698-699`) exist, and why a rename that puts
  `xhigh` on every hard/default cell is safe while a `medium` or
  `high` written against the wrong family 400s loudly.
- **The repo authors no `--reasoning-effort` default and no
  `reasoning-effort-map` on any lane** (grep of `charts/radiance/` and
  `services/` returns nothing but a NOTE comment), so every lane's
  default is its template's own — the values above are the defaults
  the `route:*` rows' effort-omitted cells inherit.
- **Strata**: the `qwen3.8-flash-next-strata-q4` id is defined only in
  the llama-swap strata inner config (`charts/llama-swap`), its
  `peers.strata` hop died with AD-437 C04's all-peers-out law, and the
  id left the provider maps with the C04 catalog prune — it is not a
  radiance lane and carries no vocabulary claim here. **q27**:
  `qwen3.8-27b-radiance{,-tp2}` and `gpu-radiance-q27{,-tp2}` left the
  fleet entirely (AD-437 owner card 2026-12-21, drop 8). The retired
  `route:dense-local` row's note about the q27 lane resting at
  replicas 0 is dated history.

### 3. Cloud candidates for a future Heavy / Experiment mapping

No implementation here — the owner direction says Heavy and
Experiment map to cloud models "down the road". The repo already
carries the hosted roster in `pipeline-models`' Favorited models
table (the only place pipeline prose names hosted ids) plus the
`(hosted)` ceiling row in the alias table:

| OpenRouter pick | Role in repo record | Effort words proven? |
|---|---|---|
| `openrouter/qwen/qwen3.8-2.4t-a95b` | large/reasoning default; kickoff `Qwen Large` picker row | `variant xhigh` (pipeline-models table). Upstream Qwen3.8-2.4T-A95B card: supported levels `xhigh, medium, low`, default `xhigh` — template-family, not a live probe |
| `openrouter/qwen/qwen3.8-27b` | code/fast default; kickoff `Qwen Dense` picker row | `variant xhigh` (pipeline-models table). Upstream Qwen3.8-27B card: same `xhigh, medium, low` ladder, default `xhigh` |
| `openrouter/qwen/qwen3.8-flash` | cheap/fast triage; kickoff `Qwen Flash` picker row | Not recorded in the repo table — flash family implies `{xhigh, medium, low}`; unproven for the hosted pick |
| `openrouter/openai/gpt-6-astra` | alternate large | No effort word recorded anywhere in the repo |
| `openrouter/qwen/qwen3.8-max-0902` | alternate large | No effort word recorded; Qwen3.8 family ladder is the only inference available |
| `openrouter/qwen/qwen3.6-35b-a3b` | general MoE | No effort word recorded |
| `openrouter/deepseek/deepseek-v4.1-flash-1017` | cheap/fast triage | No effort word recorded |

What a "down the road" mapping would need (recorded, not built):

1. A live OpenRouter read per pick (the `openrouter` provider is not
   present in the machine-global config read this session — grep
   returned 0 hits — so the catalog rows above are repo-prose only;
   discovery-first still applies). Effort words must be probed per
   pick, not assumed from the family: OpenRouter serves
   `reasoning.effort` through its own normalization, and the repo's
   own cf-259 follow-up card already records that a hosted pick's
   word set was unproven until confirmed.
2. A `model_list` row per pick on the ai-router front (the chart has
   no OpenRouter rows today; the kickoff `(hosted)` row is
   explicit-choice only, never a fallback), plus a `model_info` window
   and a decision on whether the pick carries a `reasoning_effort`
   default at all (the cf-259 precedent: carry none until the word set
   is proven).
3. A client-catalog row in `.opencode/opencode.jsonc` (or the
   machine-global config, owner-owned) with `variants` stamping
   `body.reasoning_effort` — the same shape the `route:*` picks use.
4. The rename itself: Fast/Quick → Small, Smart → Medium,
   Strategic → Heavy, plus a new Experiment group. Nothing in this
   research blocks the rename; the effort-word evidence above is
   what makes `xhigh` safe as the Heavy/Experiment default on every
   local family and on the two Qwen hosted picks.

### 4. Coord / reconcile / agent-board default-easy-hard mapping table

Current git truth on this branch (`charts/litellm/values.yaml`,
`&leg-fast` = swift-tp1, `&leg-smart-live` = glimmer-q8-tp2; the
36/41 split is C23: `-hard` → Smart leg, `-easy` → Fast leg). The
owner's xhigh assumption is applied as the hard/default thinking
level; each cell below states the effort byte the row actually
carries and whether `xhigh` is proven on its backend.

| Role (agent) | Default | Easy | Hard | xhigh proven on backend? |
|---|---|---|---|---|
| **coord** (`route:coord` lineage, coord family) | `route:coord` — Smart leg (glimmer), `high`, priority 2 (`:731-736`) | `route:coord-easy` — Fast leg (swift-tp1), `high`, priority 2 (`:720-723`) | `route:coord-hard` — Smart leg (glimmer), `xhigh`, priority 3 (`:738-747`) | `high` ✓ (glimmer live print) and `xhigh` ✓ (glimmer live print). The coord *tier* rows (`-low/-high/-urgent/-interactive`) all ride the Smart leg at `high` (`:854-1041`) — legal on glimmer |
| **agent-board** (`route:plan`, planning lane) | `route:plan` — Fast leg (swift-tp1), `xhigh` (`:1121-1126`) | `route:plan-easy` — Fast leg (swift-tp1), `high` (`:1161-1164`) | `route:plan-hard` — Smart leg (glimmer), `xhigh` (`:1156-1159`) | `xhigh` ✓ on both backends (swift live print; glimmer live print). Note: `pipeline-models` prose still describes `route:plan` as a long-context/flash-TP1 row — the current render says `*leg-fast`; the prose is stale, the byte is what grades |
| **reconcile** (`agent-card-reconcile`, runner lane — not a route row) | Loop frontmatter literal `gpu-ai/qwen3.8-flash-next-radiance-long-context` (`.agents/loops/card-reconcile.md:5`) — **retired served id**: the lane renamed `radiance-long-context` → `radiance-flash-tp2` (AD-437 C07 cascade), served id now `qwen3.8-flash-next-tp2` | n/a (no easy/hard cells; the reconciler spawns on the runner's own lane, pipeline-models "Spawned runs" law) | n/a | The xhigh assumption is **unproven for this row**: the literal names a dead id, so no backend is currently addressed at all. If the owner re-points the literal, the flash family takes `xhigh` (template-grounded, §2) — but the flash lanes rest at replicas 0 in git, so the cell stays `UNPROVEN` until a boot print lands |
| **(context) Smart / Fast tier rows** | `Smart` — glimmer-q8 literal, no effort byte (lane default `xhigh` answers); `Fast` — swift-tp1 literal, no effort byte (lane default `high`) | — | — | Both defaults are template-proven (glimmer default `xhigh`, swift default `high`) |

Reconcile rename law, recorded not acted on: the loop file is
byte-frozen for every agent run (a body edit rotates the approved
`loopFingerprint`; the file's own header and `pipeline-models` both
state the `model:` row moves only by a fresh owner ruling). A rename
of the tiers therefore does **not** touch `card-reconcile.md` in this
run — the owner edits the literal when they re-point it, and the
spawn brief's value (not either file) is what the boards spawn
contract checks. The recorded T1-successor recommendation for the
retired `route:runner` is `route:coord` (pipeline-models, retired
rows table).

### Contradictions and how to weigh them

- **Glimmer vocabulary, three sources, one answer.** The Meta
  template, the Meta model card and the live boot print all agree on
  `{low, medium, high, xhigh}` / default `xhigh`. The Danielkgr pack
  card's `reasoning-effort-map: {max: xhigh}` looks like a map
  against a missing `max` level — it is not a contradiction: it is
  the pack author's way of letting clients send `max` (which the
  template refuses) and landing on `xhigh`. The repo authors no such
  map, so `max` stays refused here.
- **`route:plan` backend.** `pipeline-models` prose (long-context /
  flash-TP1 leg, `xhigh`) vs. the current render (`*leg-fast` =
  swift-tp1, `xhigh`). Weigh the render: the effort byte is the same
  either way and is legal on both families, so the drift is prose,
  not behaviour — flagged for the prose-parity chunk, not a blocker.
- **Flash `high` refusal.** `values.yaml:1124` still carries a
  dated cf-205 comment claiming `high` 400s on the flash lane at
  radiance v2.9.0. The template read above confirms the ladder has
  no `high` at all, at any version. Consistent, not contradictory.
- **OpenRouter presence.** The repo prose names seven OpenRouter
  picks; the machine-global config read this session contained no
  `openrouter` provider at all. Weigh the repo table as the
  *recorded* roster and the global read as the *live* one — the
  picks are catalogued, not currently launchable from this
  machine's config. No claim about live OpenRouter effort words is
  made in §3 beyond the two `variant xhigh` rows the repo itself
  records.

### Implications for the plan

1. **Implement xhigh for glimmer.** The owner's ask is answered
   affirmatively with a live receipt; no probe leg is needed before
   the rename ships. The plan may treat `xhigh` as the default
   thinking level for the Smart/Medium leg.
2. **Write `xhigh` freely; write `medium`/`high` only against the
   right family.** `medium` 400s on swift, `high` 400s on flash and
   swift-flash. Any new row or client variant must name the backend
   family first — the existing two-vocabulary discipline is the
   reason no shipped row does this wrong.
3. **The rename (Fast/Quick → Small, Smart → Medium, Strategic →
   Heavy, + Experiment) is effort-safe on the local fleet** because
   `xhigh` is the intersection of all four local vocabularies. The
   cloud Heavy/Experiment cells need their own probes before any
   effort byte is written (§3).
4. **Reconcile is the one cell that does not move with the rename.**
   Its loop literal is an owner-gated, byte-frozen served id that
   already names a retired lane. Record it, flag it, do not edit it;
   the owner re-points it, and only then does the flash-family
   `xhigh` finding apply to it.
5. **q8's xhigh is template-grounded, not live-proven.** If the plan
   wants a boot-print receipt for `lane:glimmer-q8-tp2-1m`, that is
   an owner boot leg (q8 currently rests at live replicas 0). It
   does not block the rename: q4's receipt plus the shared template
   make the risk negligible, and the failure mode (a 400 naming the
   legal set) is loud, not silent.

### Open questions

- Should the plan add a `reasoning-effort-map: {max: xhigh}` to the
  glimmer lanes (the Danielkgr card's shape) so clients sending
  `max` land on `xhigh` instead of a 400? Not grounded either way —
  the repo authors no maps anywhere, and the owner has not ruled.
- Is the `route:plan` prose drift in `pipeline-models` (flash-TP1 vs
  `*leg-fast`) in scope for this card's prose-parity chunk, or a
  separate follow-up?
- When Heavy/Experiment land on cloud picks, which pick is Heavy
  (2.4T?) and which is Experiment (the bare `muse-glimmer-30b-i8`
  Experiment row already exists in `charts/litellm/values.yaml:1331`
  — does the new Experiment group replace it or keep it)?

### Sources

Engine (radiance `v2.12.0`, Codeberg, read live 2026-12-22):

- `core/server/server.cpp:355-394` — `probe_reasoning_efforts()`
  (renders low/medium/high/xhigh/max, keeps what renders).
- `core/server/oai.cpp:1205-1230` — `template_refusal()` (400
  `unsupported_value` naming the legal set).
- `core/server/oai.cpp:1330-1362` — effort is the template's
  vocabulary; `none`/`minimal`/`off` are thinking-off handling.
- `core/engine_server.cpp:1513-1528` — the boot print
  (`chat: the template takes reasoning_effort …` / default line).
- `core/config.cpp:1446-1453` — `--reasoning-effort` /
  `--reasoning-effort-map` help text (Qwen3.8 ladder example).

Live boot prints (`readonly-gpu-kubernetes`, read 2026-12-22):

- `gpu-radiance-glimmer-q4-tp2-c69795bdb-wlcrm` (radiance 2.12.0):
  `low, medium, high, xhigh`, default `xhigh`; request lines show
  `reason=<n>` emitted.
- `gpu-radiance-swift-tp1-7ffc5d77dc-tf525` (radiance 2.12.0):
  `low, high, xhigh`, default `high`.

Upstream templates and cards (Hugging Face raw, read live):

- `meta-models/Muse-Glimmer-1.5-30B` `chat_template.jinja`
  (default `xhigh`; map `low:8, medium:32, high:256, xhigh:512`;
  raises otherwise) and its `README.md` (effort ladder, default
  `xhigh`).
- `Danielkgr/Muse-Glimmer-1.5-30B-IQ4R-Radiance` `README.md`
  (template adapted for Radiance Jinja; example config carries
  `reasoning-effort-map: {max: xhigh}`).
- `Qwen/Qwen3.8-Flash-Next` `chat_template.jinja:47-49` and
  `README.md` (ladder `xhigh, medium, low`, default `xhigh`).
- `ukisai/Swift1.5-Qwen3.8-Flash-Next` `chat_template.jinja:47-49`
  (same flash ladder).
- `Qwen/Qwen4-35B-A3B` `README.md` (levels `xhigh, high, low, off`,
  default `high`); `ukisai/Swift-Qwen4-35B-A3B` `README.md`
  (benchmarked at `xhigh`).
- `Qwen/Qwen3.8-27B` and `Qwen/Qwen3.8-2.4T-A95B` `README.md`
  (hosted Qwen ladder `xhigh, medium, low`, default `xhigh`).
- vLLM blog, "Muse Glimmer 1.5 on vLLM" (2026-12-21):
  https://vllm.ai/blog/2026-12-21-muse-glimmer-1-5 — `low` to
  `xhigh`, headline numbers at `xhigh`.

Repo (git truth on this branch): `charts/litellm/values.yaml`
(`:401-423` Fast/Smart, `:589-622` glimmer lane rows, `:698-701`
vocabulary doctrine, `:720-747` coord rows, `:1121-1164` plan rows,
`:1331-1338` Experiment row); `services/gpu/prod/values.yaml`
(`:200-305` seven-release roster, replicas at `:2572` `:2919`
`:3305` `:3523` `:3770` `:3915` `:4062`); `.agents/loops/card-reconcile.md:5`
(runner literal); `.opencode/opencode.jsonc:1324-1333` (Fast/Smart
picks); `.rulesync/skills/pipeline-models/SKILL.md` (alias table,
lane-vocabulary table, retired rows, Favorited models table);
`charts/radiance/tests/test_ad437_c06_glimmer.py` and
`charts/radiance/tests/radiance_testlib.py` (glimmer pack identity);
AD-437 folder `DECISIONS.md` (q27 drop 8, C04 peers-out, RQ6/RQ9
rename records).