---
name: pipeline-models
description: Model routing contract — the Routes section (alias→id tables, discovery-first procedure, launch and confirmation rules; the only place a model id literal lives), the class-lane priority floors, research multi-provider policy, the post-relocation topology and the retired routes with dates. MUST-loaded by agent-coord; never auto-selected.
targets: ["*"]
disable-model-invocation: true
metadata:
  opencode/autoinvoke: "false"
---

# Models for subagents — Routes, not ids

Model routing is split by audience, and this file is where the two halves meet (the split cf-178 settled after a silent lane move made a hardcoded id unlaunchable fleet-wide — the owner ruling recorded at D35):

- **Callers never hardcode an id.** A launcher names a ROUTE (`route:*` below) or names nothing and inherits. Only the owner, editing a client config, writes an id literal.
- **This file is the only place the radiance/priority route ids appear in pipeline prose** (AC1 — "route ids" are the candidate ids the alias table resolves: the radiance-family serving ids and the class-lane ids they select). Two deliberate exceptions carry other ids: the three `openrouter/qwen/…` kickoff **picker rows** in `pipeline-kickoff` (M2-pinned, explicit-choice only) and the `3-plan`/`6-review` openrouter frontmatter rows. Everything else speaks aliases; a radiance model move is then one edit here plus the config files, and prose can never drift again.
- **How a route is addressed:** every client — OpenCode, the forge templates, the API — addresses the **bare id** against the provider (`gpu-ai/<bare id>`; a variant as `<id>[variant]`). The compound `<peer>/<model>` spelling is llama-swap's internal peer addressing and is **not** a client format; no pipeline caller anywhere uses it (the fact that made the D35 rename safe to the fleet).
- **A model id is a property of a peer, not of the fleet.** Two peers may serve the same underlying pack under different ids; one peer's rename is invisible to another peer's ids. Never infer a sibling's id from a rename you observed elsewhere.

## Alias table — route → candidate ids

| Route | Resolves to (candidate ids in preference order) | Used by |
|---|---|---|
| `route:planning` | `gpu-ai/qwen3.8-flash-next-radiance-long-context` → fail loud | planning roles (`agent-plan`, `agent-research`, the final whole-plan review) |
| `route:code` | `gpu-ai/qwen3.8-flash-next-radiance-long-context` → fail loud | code roles (`agent-test`, `agent-dev-local`/`agent-dev-pr`, per-chunk `agent-review`) |
| `route:runner` | `gpu-ai/qwen3.8-flash-next-radiance-long-context` | the reconciler loop's `agent-loop-model:` (C07 moves it; naming owned here) — owner AD-179 batched round, 2026-12-09 (D17): the loop runner row moves to this alias EFFECTIVE AT TRANSITION; the live row keeps the served literal until then |
| `route:dense-local` | `gpu-ai/qwen3.8-27b-radiance` → fail loud (`route:dense-local` covers the q27 trio — `qwen3.8-27b-radiance-urgent` / base / `qwen3.8-27b-radiance-low` — unless another quant is requested; opt-in, its boot consequence in the inventory below) | explicit `Qwen Dense` + `Local` only |
| `route:flash-local` | `gpu-ai/qwen3.8-flash-next-radiance-long-context` → fail loud | the Flash + Local combination; no plain-flash route exists |
| `route:urgent` | `gpu-ai/qwen3.8-flash-next-radiance-long-context` (served with the urgent-rung priority the class table records) → fail loud | class lane urgent (board `Priority` 1–3) |
| `route:low` | `gpu-ai/qwen3.8-flash-next-radiance-long-context` (served with the low-rung priority the class table records) → fail loud | class lane low (board `Priority` 8–9) |
| (hosted) | `openrouter/qwen/qwen3.8-2.4t-a95b` · `openrouter/qwen/qwen3.8-27b` · `openrouter/qwen/qwen3.8-flash` | explicit choice only — provider `openrouter`, never a fallback |

**Dated provision note (2026-12-09, cf-179 C04/D16/D19-T1):** the catalog now provisions `route:*` alias rows on the ai-router front (`charts/litellm` config; chart renamed 2026-12-10, cf-179 D33). They are provisioned, not live for clients: every row above keeps its raw served id as its resolution target because all consumers still ride llama-swap, and the alias ids become the targets when the owner's transition card T1 moves the gpu-ai endpoint to ai-router. Launching an alias before that fails discovery — an unconfirmed candidate is skipped with a note and the launch inherits, never a force.

Preference order resolves **through discovery, never from memory**: walk the candidates and stop at the first one discovery confirms at the provider; an unconfirmed candidate is skipped with a note. `fail loud` means: report the failure, never launch a remembered or guessed id and never substitute a "similar" one (cf-181: two clients of one cataloged pair launched a different model each from memory, and an assumed `-long-context` suffix on an unconfirmed id).

Retired alias rows stay with dates:

| Route | Retired id | Disposition |
|---|---|---|
| `route:fn` (retired 2026-12-07) | `gpu-ai/qwen3.8-flash-next-radiance` | never resolves on its own authority — a remembered hit resolves through the ALIAS TABLE above to the served id, never through this row |

- The `gpu-moe` provider rows → retired 2026-11-28 (`llama-moe.spencerslab.com` went dark fleet-side with the batched-Q7 collapse; cf-160).
- The `qwen3.8-27b-vllm` lane → retired 2026-11 (cf-143 C01 disable, owner Q3 ruling); its rows return only when the owner re-enables the lane.

The fleet default has NO dedicated route alias: blank Model(s) means **inherit** — pass no `model` (launch rules below). No other role inherits `route:planning` implicitly; everything not inheriting names the route its function needs.

## Discovery-first procedure — how a route resolves

1. **Ask the catalog** (`route:*` → id). The authority ORDER is fixed: the live provider `/v1/models` probe outranks everything, then the declared catalog (`opencode models`, `.opencode/opencode.jsonc`), then prose — never memory. For an unattended role the catalog read its grant allows is the session record: `GET /api/session/$OPENCODE_SESSION_ID` (via `opencode api get`) → `data.model.{providerID,id,variant}` — the config layer resolved at spawn, valid for THIS pipeline model. An unattended run cannot probe the provider any other way — the `opencode models` enumeration and a curl of the provider `/v1/models` sit on the owner/interactive legs and are outside the unattended shell grant — so for a run the session record is the catalog, and only steps that ran are proof.
2. **Check the ceiling** (context). A peers proxy can advertise an id its engine refuses — advertising is not serving, which is exactly the cf-178 incident: `peers.radiance` advertised the **suffix-less public id** while its proxy pointed at the `-long-context` Service, and that engine **refused the advertised name by NAME** (`serving: qwen3.8-flash-next-radiance-long-context`) — a name mismatch, not a window mismatch (the long-context engine is built above 262144). Only a step that actually ran is proof: the llama-swap peer config (`limit`, per-model), the engine's own `n_ctx` line in its startup log, or one completed request that actually used the room. An unattended run cannot probe the provider for anything else — a window is proven only by a step that ran.
3. **Bind**: route → bare id → launch. If resolution cannot be confirmed, inherit (pass no `model`) and say so in the RESULT — never invent an id, never force a dead route to stay alive.

`limit.context` is **declared vs resolved**: the table figures are DECLARED catalog values; the effective window resolves once at kickoff from the catalog row of the RESOLVED id into `kickoff.resolved_models.context`, with the drift note — a read that reports a figure other than the row's declared value is reporting something else (a default, an injected override, a trained base), and the two disagreeing is a CONFIG BUG you report (a drift note in RESULT), not headroom you plan on. Named case (owner-reported, cf-178): the long-context trio **declares `limit.context: 524288`** (`.opencode/opencode.jsonc` catalog rows) while 262144 is only the pack's **TRAINED base** — the figure a stale or defaulted read returns, extended to the declared value by the lane's YaRN ×2. Direction, never to be inverted: the trained base is the smaller figure; the declared catalog value is the served window. Do NOT hardcode either number into a caller; read the pair at the session record.

Two `/api/model` traps, one line: `GET /api/model` needs BOTH `?providerID=` and `?variant=` (missing variant → an empty `[]` that reads as "not cataloged"), and it reports the model's `limit` **after** injecting the global `limit.context` — never the catalog's declared value. (Both legs sit behind owner/interactive grants.)

## Launch rules

- **Blank Model(s) → pass NO `model`.** The child inherits the session's model — the resolver is the provider config, not this file — and the RESULT line says "inherited" (plus what the session record shows for the record leg).
- **Explicit Model(s) check → resolve the alias** through discovery (procedure above). **If resolution cannot be confirmed, fall back to inherit and say so** — inheritance is the safe shape; a guessed id is not.
- Set the route explicitly on every subagent launch (pass `model` as the bare `<providerID>/<id>` unless the user asks differently); Kickoff choices (the `pipeline-kickoff` skill) override the defaults for the run; `agent-review`'s FINAL whole-plan review runs on `route:planning`, not the code route — it is the last judgment call of the run.
- Provider posture: `gpu-ai` is the **default** provider; `openrouter` is the explicit-choice provider (a model checked without `Local`) and the fallback when the local route is unavailable or the user asks for a hosted model; a run that falls back says so in RESULT instead of silently switching. Endpoint home (2026-11-28 cf-160 C02/C03): the provider NAME is the routing identity, not a cluster — the radiance fleet serves on the **gpu** cluster since the 2026-11-28 relocation, and `llama.spencerslab.com` is the SOLE public inference host (batched Q7 collapse: no `llama-moe` endpoint survives fleet-side). Strata keeps the gpu-ai box, APU-only; its ids reach clients through the gpu router's single cross-cluster `peers.strata` hop. Ai-router topology (owner AD-179 batched round, 2026-12-09, cf-179 D14): the LiteLLM front `gpu-litellm` (chart `charts/litellm`, public `ai-router.spencerslab.com`; names renamed 2026-12-10, cf-179 D33 — the public front name `ai-router` is unchanged by that ruling) is DEPLOYED and validated and serves no client traffic until the owner's transition — every route above resolves on the llama-swap path this run. When the transition moves the endpoint, a model move becomes one chart-config edit behind the stable aliases, and the cf-178 F1 class (a silent lane move behind a hardcoded id) shrinks structurally. Discovery-first is unchanged for both paths: the aliases ride the same `/v1/models` probe once live.

## Post-launch confirmation (F4)

After each launch, the coordinator reads ONE field: `opencode api get /api/session/<child>` → `data.model.id` equals the served id it launched, or records `inherited`. A model mismatch is recorded and REPORTED — never silently re-launched on a "known-good" literal (the F2 class of mistake: hiding a routing break behind a remembered id). And the law that keeps the run honest at boundaries: **no deliverable at a step boundary is FAILED, not pending** — a step that produced nothing is a failure to report, never a result to wait on.

## Kickoff picker mapping

The kickoff's model question is one multi-select over `Qwen Large` / `Qwen Dense` / `Qwen Flash` / `Local (gpu-ai)`. `Qwen Dense` is this lab's label for the 27B dense family — a vocabulary change, never a model id: no served catalog carries a "Dense" id, so every route below keeps its alias. Size order for routing (largest → smallest):

1. `qwen/qwen3.8-2.4t-a95b` (Qwen Large)
2. `qwen/qwen3.8-27b` (Qwen Dense)
3. `qwen/qwen3.8-flash` (Qwen Flash)

- One model checked → both tiers. Several checked → largest checked = planning tier, smallest checked = code tier, anything between is unused.
- `Qwen Dense` checked without `Local` → the hosted dense route (picker row 2 above).
- Combination rule (`Qwen Flash` alone stays the hosted flash row): `Qwen Flash` + `Local` checked together → assume Qwen Flash Next: `route:flash-local`. There is no plain-flash local route. Documented alternates, explicit request only: `gpu-ai/qwen3.8-flash-next-strata-q4` (the Strata lane) and `qwen3.8-flash-next-q3`; other flash-next quants only on explicit request.
- `Local (gpu-ai)` checked → provider `gpu-ai` by picker row: Dense → `route:dense-local` unless another quant is explicitly requested; Large → the cataloged local planning candidate (alias rule); Flash → the combination rule above.
- Only `Local` checked, no model → every role takes the fleet default — **pass no `model`** and let the provider config's peer priority decide; an explicit `Qwen Dense` check is what selects the dense lane.
- NO item checked at all (a blank Model(s) answer) → **inherit for both tiers — pass no `model`** (D35c: the provider config's priority floor picks the serving lane; a hardcoded default id is what broke the fleet in the first place). The class table below still applies as the class lane for the spawned roles when the card's `Priority` lands there.

## Class-lane model table (board runs — `Priority` → llama-swap peer priority)

The single authority for the board `Priority` → serving-class mapping; `boards` and `pipeline-kickoff` cite this table, never duplicate it.

| Card `Priority` | Class | Model row (this lab) | Radiance `body.priority` |
|---|---|---|---|
| `1`–`3` | urgent | qwen3.8-27b-radiance-urgent | 8 |
| unset / `null`, `4`–`7` | default | qwen3.8-27b-radiance (no value needed — the floor answers the unset class) | 4 |
| `8`–`9` | low | qwen3.8-27b-radiance-low | 0 |
| `10`+ | background | qwen3.8-27b-q4 (llama.cpp — off vLLM, keeps KV headroom) | n/a |

The Model-row column carries the ladder RUNG ids — the canonical id each queue rung is cataloged under — and never picks a run's model family: model selection is the alias table above (a board run's tiers resolve there or inherit), and the ladder decides only where the request queues on the gpu router (`1`–`3` urgent, unset / `4`–`7` default, `8`–`9` low, `10`+ the llama.cpp background leg). The set-if-undefined floor sits on `peers.radiance-q27.filters.setParams "priority?" = 4`, so a client that sends no `priority` lands on the default rung — the same rung the unset class selects; this is the live fleet ladder recorded as description (M8-C15 verified the serving side directly — verify, never re-derive), the re-pin of 2026-12-07, not a policy change.

Polarity is per-engine, and the value column belongs to the engine it names: radiance is higher-wins since cf-143, so the resolved row's `body.priority` rides the 8/4/0 ladder urgent/default/low, 1:1. The 1/5/9 numbers are the polarity of the RETIRED vLLM lane (lower-wins) — never port those numbers to radiance: urgent would sit near-idle and low would take the preemption-proof top lane. The fn ladder 9/5/1 is likewise a **retired route's** ladder (its peer was retired 2026-12-07 by the owner ruling; rank 5 is EMPTY fleet-wide — no live peer's floor sits at 5 any more, the fleet-default route answers on `peers.radiance-long-context` at floor 0, and the rungs between belong to the other lanes' own filter floors: q27-i4r 1, q27-tp2 2, flash-tp1 3, q27 4). The board field is a free NUMBER, so intermediate values snap to the class interval (midpoint boundaries: 1–3→urgent, 4–7→default, 8–9→low, 10+→background). The fleet-default peer filter floor (`peers.radiance-long-context` setParams `"priority?" = 0`) is set-if-undefined: non-priority clients land in the default class, never outrank it, and a client-sent `priority` still wins.

The field is agent-WRITABLE within the boundary the `boards` priority bullet carries (D20): an agent may set `Priority` on the card its run claims and on cards its run creates, never as a bulk sweep — bulk values come from the owner-run `--apply` backfill (D19). Provenance never moves the mapping: this table decides the CLASS whatever wrote the value, and a stamp of the default `5` on an unset card selects the row unset already selected — a no-op for routing.

**Dated router-path note (owner AD-179 batched round, 2026-12-09, cf-179 D4/D15/D16):** on the ai-router path the class is an alias property, not a client field: each route alias carries its lane's rung in the front's config (`litellm_params.extra_body: {priority: N}`, same higher-wins rungs), a client-sent `body.priority` is consumed by the proxy and not forwarded, and the client-side `body.priority` trios retire with transition card T1 — clients move to the alias rows first, and D16 keeps every trio byte-unchanged until then. The table and paragraphs above are the live law for every client today: all consumers still ride the llama-swap path.

## Favorited models in this lab

This table is the **owner's catalog** — the fleet's peers, their serving state, and their quirks. It is the only place in the pipeline skills where radiance/priority route ids appear (the `pipeline-kickoff` picker's openrouter rows are the one sanctioned carrier elsewhere); callers resolve from it through discovery, and nothing in it is a default: blanks inherit. Local first: the self-hosted `gpu-ai` rows are the default provider's serving inventory; the `openrouter` rows are the explicit-choice models and the fallback when the local route is unavailable. Dated 2026-12-09 (cf-179 D14), name re-dated 2026-12-10 (cf-179 D33): the alias front `gpu-litellm` is provisioned beside this router and serves no client traffic until transition card T1 — every row below describes the llama-swap path that is still live law for clients:

| Provider | Model | Usual role |
|---|---|---|
| `gpu-ai` | `qwen3.8-2.4t-a95b-q6` | local planning (kickoff `Local` option; q6 assumed, not catalog-verified — pre-existing) |
| `gpu-ai` | `qwen3.8-flash-next-strata-q4` | local fast — the documented alternate lane (explicit request only, per the combination bullet above) — 180B-class MoE served by the dedicated Strata pod through the outer llama-swap `peers` seam (UD-Q4_K_XL arena on the R9700; the first request pays a minutes-long arena pin, so cold start is expected; the `-strix` sibling is a manual/secondary fallback only, never an agent route) (2026-11-28 cf-160 C02/C03/C04: the pod keeps the gpu-ai box — APU-only now; the R9700s left the guest with the VM and the lane's claim pair retired with C04, the R9700-arena rungs stay DEFINED per the batched Q10 ruling, so the arena figures above read as claim-era history — and public reach rides the gpu router's single cross-cluster `peers.strata` hop) |
| `gpu-ai` | `qwen3.8-flash-next-radiance-long-context` | **the fleet default** (`route:planning`/`route:code`/`route:runner`/`route:flash-local` all land here; blank Model(s) inherits it through the provider config rather than naming it) — the long-context lane of the dedicated radiance pod, served through the `peers.radiance-long-context` peer at priority floor 0; its `-urgent`/`-low` catalog siblings are the same pack at other priority classes, not further models (gpu cluster since the 2026-11-28 relocation: the R9700s moved with the GPU VM, the lane serves behind gpu's llama-swap router on the sole public `llama.spencerslab.com` host; the rows declare `limit.context: 524288` — YaRN ×2 over the pack's 262144 trained base — and the session's effective window is the number to plan on, read from the session record, never assumed) — dated 2026-12-09 (cf-179 D14), renamed 2026-12-10 (cf-179 D33): the provisioned alias front `gpu-litellm` takes no client traffic until transition card T1, and the llama-swap path described here stays live law for this row's clients until then |
| `gpu-ai` | `qwen3.8-flash-next-radiance` | **Retired public id** (owner ruling 2026-12-07, D35) — it named the suffix-less lane the fleet has since renamed; a remembered hit here resolves through the ALIAS TABLE above to `qwen3.8-flash-next-radiance-long-context` (`route:fn` is retired and resolves nothing), nothing launches on it |
| `gpu-ai` | `peers.radiance` (peer — retired 2026-12-07, owner ruling D35) | **Retired hop** — it was the pre-move hop carrying the public id above; its models are now served by the long-context peer and the hop is gone from the fleet map entirely |
| `gpu-ai` | `qwen3.8-27b-radiance` | measured opt-in candidate — the 27B dense lane (`qwen3.8-27b-mxfp4`) served by the pod-swap release `gpu-radiance-q27` through the `peers.radiance-q27` seam (`route:dense-local`; gpu since 2026-11-28 cf-160 C02 — was `gpu-ai-radiance-q27` on the pre-move host, and D54's "ON THIS BOX" measurement law now reads the gpu node): git renders that pod idle at `replicas 0` (one card, one engine at a time — scale the default lane down FIRST, then q27 up; routing there while it rests fails with a 502 peer proxy error — the Service has no endpoints and llama-swap neither health-checks nor hides peers — loud, never silent; the code is sourced at D57). NEVER a default route and no runner tier points here: q27 joins the runner pool only after measurement ON THIS BOX (D54(4)). Its trio rides 8/4/0 urgent/default/low (`-urgent` 8, base 4, `-low` 0; the set-if-undefined `peers.radiance-q27` floor 4 lands non-priority clients on the base slot) under the higher-wins polarity — the live ladder below the fleet default (D56(5), D39) |
| `gpu-ai` | `qwen3.8-flash-next-radiance-tp1` | resting opt-in lane, never a default route — the flash pack as a second single-card release `gpu-radiance-flash-tp1` (gpu home since 2026-11-28 cf-160 C02 — was `gpu-ai-radiance-flash-tp1`) (the cf-143 TP1-era recipe) through the `peers.radiance-flash-tp1` seam: git renders it at `replicas 0` (owner scale act to boot; routing there while it rests answers the same loud 502 as its siblings — no endpoints, no health-check, no hiding). No runner tier points here: the trio rides 7/3/2 urgent/default/low (`-urgent` 7, base 3, `-low` 2; `peers.radiance-flash-tp1` floor 3 = its OWN default slot) under the same higher-wins polarity, strictly below the live lanes (D19 ladder, TEST_SPEC §3); coexistence with any TP2 lane is claim math, not policy — see the lane subtree |
| `gpu-ai` | `qwen3.8-27b-radiance-tp2` | resting opt-in lane, never a default route — the q27 pack as a TWO-card TP2 engine `gpu-radiance-q27-tp2` (gpu since 2026-11-28 cf-160 C02 — was `gpu-ai-radiance-q27-tp2`) (`--tp 2 --tp-wire wht6`) through the `peers.radiance-q27-tp2` seam: git renders it at `replicas 0` because its 2-card claim parks the whole pool while up (it can never co-boot with flash-TP1: 2+1 > 2 cards); routing there while it rests fails with a 502 peer proxy error (no endpoints; llama-swap neither health-checks nor hides peers — loud, never silent). Its trio rides 6/2/1 urgent/default/low (`peers.radiance-q27-tp2` floor 2 = its OWN default slot) under the same higher-wins polarity; the low rung 1 ties the retired fn low by accepted ruling — separate peers, separate queues (D19) |
| `gpu-ai` | `qwen3.8-27b-q4` | the llama.cpp dense rung (UD-Q4_K_XL + MTP; verified served in the chart catalog and the provider catalog) — the Class-lane model table's 10+/background leg |
| `gpu-ai` | `qwen3.8-27b-q6` | local verified alternate quant (UD-Q6_K_XL + MTP — only on explicit request) |
| `gpu-ai` | `qwen3.8-27b-q8` | local code fallback (self-hosted, 262k ctx) |
| `gpu-ai` | `qwen3.8-27b-q8-1m` | local code fallback, long context (1M ctx) |
| `gpu-ai` | `qwen3.6-35b-a3b-q8` | local MoE fallback (262k ctx) |
| `gpu-moe` | `qwen3.6-35b-a3b-q8` | local MoE fallback (gpu-moe cluster) — 2026-11-28 cf-160 C03 record: machine-local PROVIDER, not a cluster; its `llama-moe.spencerslab.com` endpoint went dark with the batched-Q7 fleet-side retirement (no `llama-moe` ingress survives in GitOps), and the row stands until the owner's drop-or-repoint disposition (U-5; cf-143 D27 — no agent touches `~/.config/opencode/opencode.json`) |
| `openrouter` | `qwen/qwen3.8-2.4t-a95b` | large/reasoning default (variant `xhigh`) |
| `openrouter` | `qwen/qwen3.8-27b` | code/fast default (variant `xhigh`) |
| `openrouter` | `openai/gpt-6-astra` | alternate large |
| `openrouter` | `qwen/qwen3.8-max-0902` | alternate large |
| `openrouter` | `qwen/qwen3.6-35b-a3b` | general MoE |
| `openrouter` | `qwen/qwen3.8-flash` | cheap/fast triage |
| `openrouter` | `deepseek/deepseek-v4.1-flash-1017` | cheap/fast triage |

**Dated amendment — loud-502, scoped to the ai-router path (owner AD-179 batched round, 2026-12-09, cf-179 D15):** the loud-502 law above is REVOKED for the ai-router path: behind the LiteLLM front, health-check routing cools and hides resting lanes and the `context_window_fallbacks` chain walks 262144→524288→1048576, so an overflowing prompt or a resting lane is re-routed instead of failing loud (the owner-accepted cost: hidden capacity jumps, longer tails). The revocation is scoped to that path — the llama-swap path, still every client's path this run, keeps the loud behavior quoted above VERBATIM until its retirement: a scale-to-zero lane there still fails loud, never silent.

Retired lanes stay named, never re-listed: the three `qwen3.8-27b-vllm` rows left both tables above with the cf-143 C01 disable of that lane (`charts/vllm` — the magiccodingman vllm-radiance FORK, a different engine from cf-143's radiance). The lane is dormant by the owner's Q3 ruling and its provider rows are commented, one edit from a re-enable, so they return to the tables only when the owner re-enables it.
