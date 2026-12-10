# cf-179 ai-router transition contract — the T1 runbook (C07, 2026-12-10)

The repo-side contract gating the owner's transition of the gpu-ai consumers from
llama-swap to the LiteLLM front `ai-router` (DECISIONS D14–D19). Nothing cuts
over inside cf-179: merging the branch changes nothing for consumers, and the
move happens only on transition card T1 (`pCWPF8AXwMu22mhS8`, WeKan AI-Dev
Inbox, child of cf-179 `Tmoqg6Cj62cbhNrs8`). This file is the human-side half —
the ordered move sequence, the alias-flip mechanics, the trio-deletion lane,
the loop-literal move, the rollback posture, and the probe set the whole phase
gates on. The machine-checked half stays
`tests/services/ai-router-contract.sh` (its 15-item checklist prints the exact
commands; the suite is the test lane's artifact and this doc never restates its
verdicts — it sequences them).

| surface | what it grades | how to run |
|---|---|---|
| contract static arms c1–c4 | merge-time posture: the new seats render as C03 shipped AND every existing consumer surface provably untouched (D14's promise, machine-checked) | `bash tests/services/ai-router-contract.sh` → `PASS ... (5 ok)`, offline |
| the same script, `checklist` mode | the 15-item live-validation checklist, one verbatim command/call per item (owner leg 2) | `bash tests/services/ai-router-contract.sh checklist` |
| the same script, `live` mode | scripted subset: item 5's 401 probe + exactly-once model list (the colon verdict's mechanical core) | `LITELLM_LIVE=1 AI_ROUTER_URL=… LITELLM_MASTER_KEY=*** bash … live` — offline it skips with a named note |
| this file | the T1 sequence, the sweep mechanics, the rollback posture, the routed residuals | read at T1 kickoff |

## 1. Merge-time posture (pre-transition truths, each with its machine check)

1. New parallel host live at merge+sync: public `ai-router.spencerslab.com` +
   clusterBase `ai-router.gpu.spencerslab.com` → Service `gpu-ai-router:4000`
   (gpu seats `services/gpu/prod/values.yaml:112-114` charts key + `:343-347`
   subdomain block; proxy-local API-only hub entry `services/proxy-local/prod/
   values.yaml:331`, crowdsec + user-allowlist, no SSO per D14). Check: c1.
2. No consumer moved: Open WebUI `openaiBaseApiUrl` still
   `http://gpu-llama-swap.default.svc.cluster.local:8080/v1`
   (`services/gpu/prod/values.yaml:960`); the gpu `llama` ingress block, the
   proxy-local `llama` hub block and `services/gpu-ai/prod/values.yaml` are
   byte-identical to the recorded pre-chunk fingerprints; `llama.spencerslab.com`
   untouched (D14/D18). Check: c2.
3. Catalog `.opencode/opencode.jsonc`: the ten `route:*` rows sit in one
   contiguous dated block (lines 141–207) — PROVISIONED, NOT LAUNCHABLE: they
   resolve only once the endpoint reaches ai-router. `baseURL` is still
   `https://llama.spencerslab.com/v1`; `apiKey` already rides
   `{env:GPU_AI_API_KEY}` (D8: env interpolation only, never a value in Git).
   The eight `body.priority` trios (24 live rows; +3 commented vllm rows share
   the grep shape — census 27) stay byte-unchanged (D16). Check: c2 census +
   c3 (`tests/litellm-catalog/surface.sh` c1 → `c1-ok 10 rows`).
4. Config `charts/ai-router/values.yaml`: ten `route:*` aliases + eight lane
   groups + passthrough, the D15 chain 262144→524288→1048576, twelve enabled
   Prometheus families under the D25/D26 per-family emitted-label law, image
   `ghcr.io/berriai/litellm:v1.113.0` pinned (D9). Check: c4 (delegates
   `test_fallback_chain.py`) + `charts/ai-router/tests` (37 passed).
5. Key posture: BOTH D24 delivery legs commented
   (`#litellm: OQ-2 UUID pending`, `custom-values/gpu/prod-values.yaml:13`) —
   the keyless proxy boots LOUD on the new host only, which is what makes the
   merge itself safe. Check: trio-suite c4 (pending posture accepted;
   both-homes + divergence teeth).
6. Loop runner row keeps the served literal
   `gpu-ai/qwen3.8-flash-next-radiance-long-context`
   (`.agents/loops/card-reconcile.md:5`): D17 rules its move to the
   `route:runner` alias EFFECTIVE AT TRANSITION only. Check:
   `tests/cf179-router-doctrine/surface.sh` (loop digests frozen).
7. Prose: the `pipeline-models` routes table still resolves raw served ids and
   carries the dated provision note; the loud-502 doctrine amendment is scoped
   to the router path — llama-swap law stays verbatim until its retirement.
   Check: doctrine suite (5 ok).

## 2. Deploy → probes → go/no-go (the T1 gate line)

1. Owner merges; ArgoCD syncs `gpu-ai-router`. The pod crash-loops keyless —
   designed, new host only, zero llama-side impact.
2. Owner leg 1 = checklist item 13, BOTH legs (D24): mint the Bitwarden item
   `litellm` (custom field `api_key`, `sk-…`), land the UUID at the top-level
   `bitwardenIds.litellm` twin AND the per-app `ai-router:` block — only the
   per-app block reaches the release (appset element values, searxng
   precedent). Verify with the greps the item names; let ArgoCD resync.
3. Run the 15-item checklist. Order = list order with ONE exception: item 15
   (the `/metrics` label census, the D25 boot-hazard receipt) must pass BEFORE
   the item 14 GO. Items 1–4 re-probe the four `[live-unprobed]` EXPLORE facts
   (FRICTION line 3; baselines recorded offline 2026-12-09,
   `charts/ai-router/tests/airouter_testlib.py` header): (1) zero
   `llama_swap*`/`litellm_*` Prometheus series pre-sync → families appear for
   the `gpu-ai-router` pods post-sync (D-8 scrape green); (2) lane replicas
   long-context 1/1 + q435 1/1, six at 0/0 — the resting shape the D15 chain
   hides, not an outage; (3) Loki
   `{app_kubernetes_io_name="ai-router"} | json` with the pod in structured
   metadata (the `json_logs` + `trace_id` join key); (4) `radiance-fleet` plus
   the new `litellm-alias-front` dashboard sync state on the live Grafana
   (owner leg 4).
4. Item 5 yields the OQ-8 COLON VERDICT (§3). It fixes the alias SPELLING of
   every later step, which is why it precedes T1 being scheduled.
5. Items 6–12 prove the WIRE, not the config text: observed-route headers for
   one planning completion (6), `extra_body.priority` arrival at the engine
   (7, the S42 channel watch), the D15 chain-fire / cooled-lane / token-count
   receipts (8a–c), passthrough wav + `:tags` (9, the S52 `verbose_json`
   rewrite risk), the 2 h deep-prefill hop verdict (10), reasoning-effort
   arrival (11), the per-lane effort-vocabulary receipt (12 — the D23 clamp
   deferral: a `reasoning_effort_levels` pin rides a follow-on card ONLY on
   this receipt).
6. Item 14 is the owner's go/no-go line: all green ⇒ schedule T1; any red ⇒
   fix-forward on this lane, T1 blocked. Every probe is consequence-free —
   `llama.spencerslab.com` traffic stays on llama-swap throughout (D14).

Offline-checkable legs inside the checklist, exercised on this tree at C07
(commands proven runnable; only their live subject awaits the deploy):

| leg | command | shipped shape observed 2026-12-10 |
|---|---|---|
| item 10 render pre-check | `helm template gpu services/gpu/prod --set domain=spencerslab.com --set clusterName=gpu \| grep -B14 serverstransport \| grep -E 'name:\|serverstransport'` | `default-llama-timeouts@kubernetescrd` on EVERY clusterBase doc incl. `ai-router-gpu-ingress`; public docs (`llama-ingress`, `ai-router-ingress`) absent from the window — they carry no transport annotation, so the hop doc is where the 2 h verdict applies |
| item 12 WHY line | `grep -n 'reasoning_effort_levels' charts/ai-router/values.yaml` | line 39 — deliberate non-declaration, the D23 receipt pointer |
| item 5 comparison set | `bash tests/litellm-catalog/surface.sh c1` | `c1-ok 10 rows` — the exact set the live `/v1/models` list must equal |
| item 13 pending posture | `grep -n 'litellm' custom-values/gpu/prod-values.yaml` | both legs commented with the `OQ-2 UUID pending` note |

## 3. Alias-flip mechanics (OQ-8, verdict = checklist item 5)

- Colon ids present on the live `/v1/models` ⇒ every T1 step uses `route:*`
  verbatim.
- Colon absent or refused ⇒ ONE mechanical hyphen sweep (`route:` → `route-`),
  contiguous by construction (C02 review judgement 5; C04 prepend deviation —
  the block placement exists precisely so the sweep is a single pass):
  1. `charts/ai-router/values.yaml` `config:` block — ten `model_name:` entries
     + the `context_window_fallbacks` keys/targets (29 sites);
  2. the golden re-capture (in-file recipe in `test_config_golden.py`) — the
     golden follows the config, it is never hand-edited;
  3. the `.opencode/opencode.jsonc` cf-179 alias block — 20 sites (10 keys +
     10 `modelID`s), one contiguous block at lines 141–207;
  4. the C05 prose needles (`pipeline-models` table keys + provision note, in
     the `.rulesync/` source, then `npx rulesync generate`).
- Zero test edits either way: `route_sep()` derives the separator from the
  rendered surface, a mixed spelling reads red, and catalog parity
  set-compares the DERIVED names (`charts/ai-router/tests/TEST_SPEC.md` §3).
  Re-run the full battery after a sweep to prove it.

## 4. T1 move sequence, per consumer

Order law: section 2's GO first. Every step is independently revertible until
step 8 (§7). Actor `agent` = the T1 card's pipeline lane; `owner` = human-only.

| # | surface · site | move | actor | precondition |
|---|---|---|---|---|
| 1 | T1 card lane | branch off fresh `main`; scope = D19-T1 + this runbook | agent | item 14 GO recorded in the ticket |
| 2 | project `.opencode/opencode.jsonc`, gpu-ai `settings.baseURL` | `https://llama.spencerslab.com/v1` → `https://ai-router.spencerslab.com/v1` (one line; the `{env:GPU_AI_API_KEY}` row shipped in C04) | agent | item 5 settled the spelling; the workspace exports `GPU_AI_API_KEY` (key delivery stays outside git, D8) |
| 3 | machine-local `~/.config/opencode/opencode.json` gpu-ai row + coder-workspace envs; `gpu-moe` disposition U-5 | same endpoint + key leg, machine-local; the AGENTS.md fleet-table record rides the same change | **owner only** (U-5 class — no agent edits machine-local config) | step 2 verified for at least one workspace |
| 4 | `pipeline-models` routes table + pins + loud-502 prose (`.rulesync/` sources → rulesync regen) | resolution targets flip from raw served ids to the `route:*` alias ids; the test lane re-pins (M8/M9 chain head, `cf178-model-routes`); loud-502 prose retires path-wide scoped + dated (D15); C05's MINOR-1/NIT-1 stale phrases land here | agent (pins: test-lane carry) | steps 2–3 green per consuming workspace: discovery lists the aliases and one completion rides the item-6 header shape |
| 5 | Open WebUI `services/gpu/prod/values.yaml:960` | `openaiBaseApiUrl` → `http://gpu-ai-router.default.svc.cluster.local:4000/v1`; auth via the D18 in-cluster `secretKeyRef` to Secret `litellm` key `LITELLM_MASTER_KEY` (ExternalSecret `litellm` renders it in namespace `default`, `charts/ai-router/templates/secret-litellm.yaml` — no second Bitwarden item) | agent (ArgoCD syncs) | item 13 landed (the Secret exists); the contract-c2 `openaiBaseApiUrl` arm re-pins with this commit (test lane) |
| 6 | Pictaria in-app LLM config | re-point endpoint + master key (not repo state) | owner | step 5 green (same key, same host shape) |
| 7 | `.agents/loops/card-reconcile.md:5` `model:` | served literal → `gpu-ai/route:runner`; the dated owner ruling of 2026-12-09 (D17) is the sole authority; loop files stay byte-frozen until this step; scheduler toggle + fingerprint stay owner-owned | agent edits, owner approves the row | `route:runner` resolves at discovery on the new endpoint (steps 2–4) |
| 8 | catalog trios | delete the eight `body.priority` trios (§5) — LAST leg | agent (census re-pins: test lane) | every client rides aliases and has soaked |

## 5. Trio-deletion lane (D16 second half — T1 scope)

- Behind ai-router a client-sent `body.priority` is consumed, not forwarded
  (RESEARCH S9), so from step 2 the trios are inert-but-harmless; deletion is
  hygiene + grammar and goes LAST, after the soak — that ordering is what keeps
  every earlier step revertible.
- Shape: 24 live rows (8 trios × urgent/base/low). The 3 commented vllm rows
  share the grep shape and are NOT among the eight — post-T1 census is 3.
- Machine checks that move with the deletion commit (all test-lane legs, run
  as it lands): contract c2 census (27 → 3), the `litellm-catalog` census arm,
  the trio-suite pre-chunk fingerprints that pin catalog bytes, and the H6 era
  pin (§6). None may be softened offline to pre-approve the deletion.

## 6. H6 era pin (AM-11) — the catalog freeze during T1

`tests/cf178-hop/surface.sh` H6 keeps `.opencode/opencode.jsonc` protected by a
cf-179 C04-era GRAMMAR pin: the `$BASE` diff must remove nothing and every
added line must match the route-row grammar. T1's catalog work — trio
deletions, or a hyphen sweep editing pre-C04 bytes — reddens that pin BY
DESIGN; its own error text: "a catalog edit of another class needs its own era
ruling". The AM-11 note rules the disposition: **T1 replaces the grammar pin**
— the test lane retires or re-eras it (era-pin idiom, cf-159 C28 precedent) as
the T1 catalog commit lands. Never by widening the protected set, never by
per-ticket base re-scoping.

## 7. Rollback posture

- Pre-T1 (today): merging changes nothing for consumers (§1, machine-checked),
  so the whole lane rolls back by reverting the merge or dropping the
  `gpu-ai-router` Application; no client notices, and the keyless-boot failure
  stays contained to the new host.
- In-T1: each step is a value flip revertible in place — 2 (one line + session
  restart), 3 (owner file edit), 4 (prose + pins via git), 5 (one value +
  ArgoCD sync), 6 (in-app), 7 (restore the served-literal row). The `route:*`
  catalog rows stay valid in BOTH endpoint states: against llama-swap they fail
  discovery and the pipeline skips-with-note and inherits (the
  provisioned-not-launchable law in the block comment), so an endpoint revert
  mid-T1 degrades, never bricks.
- Config authority is Git (D2): a model/budget/chain move is one
  `charts/ai-router` `config:` commit; swaps ride the stakater reloader under
  `maxSurge: 1` / `maxUnavailable: "0"` (restart-based, not hot — DB-less
  stage 1); rollback = `git revert` of that commit + golden re-capture.
- Boot-hazard rule (D25/D26): if checklist item 15 reads red (a PrometheusLogger
  `ValueError`, or the prometheus callback silently dropped), the config
  reverts and NOTHING moves — that is why 15 gates 14.
- The trio deletion (§5) is T1's point of no return: after it, llama-swap-era
  class-lane addressing recovers only from git history. Deliberate, last,
  after the soak.
- Key material never lives in git at any step: rotation is a Bitwarden-side
  owner act; `GPU_AI_API_KEY` (clients) and the Open WebUI `secretKeyRef`
  follow the same Bitwarden item / rendered Secret, so one rotation covers all
  consumers.
- Hard rules hold through T1 unchanged: ArgoCD applies everything (never
  `kubectl apply`), never rename the llama-swap models PVC, never hand-bump
  chart versions, `main` advances by owner PR only.

## 8. Residuals routed out of C07 (recorded so the carries land in one place)

- `charts/ai-router/values.yaml:60` "rides only" phrase (C06 residual) — the
  config lane's carry; not a C07-declared file.
- Contract checklist text, routed to the test lane (the suite is its
  immutable artifact): item 15c "the ten metrics" — the shipped enabled census
  is twelve since D26; item 15d model_group wording (per D25 the
  deployment-total family carries it; among the queried histograms only TTFT
  emits it, queue does not); item 8a's `model_group=<route>` filter — the
  fallback families emit `requested_model`/`fallback_model` (D25), so the
  chain-fire check filters on `requested_model`; item 15a `kubectl -n
  gpu-ai-router` — the release sits in namespace `default`
  (`services/gpu/prod/values.yaml:113`); plus the one un-prefixed header cite
  (C06 NIT).
- `pipeline-models` routes-table stale phrases (C05 MINOR-1/NIT-1) — T1 prose
  pass, §4 step 4.
- Scope bookkeeping for the test lane: this note is a C07-declared artifact on
  a new path (`.agents/notes/` — the dev-writable surface; the ticket folder
  and `tests/**` are DENY for the dev role), so `agents-md.sh` c7 needs its
  one-line per-ticket admit exactly like the cf-179 plan-folder /
  custom-values / services-monitoring admits before it (FRICTION line 13
  class).

Follow-on cards (minted 2026-12-09, STATE `follow_on_cards`): T1 transition
`pCWPF8AXwMu22mhS8` — this file is its runbook; T2 LiteLLM stage 2
`DssTEgqFCXNnDbTuX` (Postgres, virtual keys, spend, `/ui` host split — the
D14 UI deferral); T3 llama-swap lane retirement `xavCA6TypZhpZZ4rK` (after T1
soaks).

Sources: `chunks/C07.md`; DECISIONS D14/D16/D17/D18/D19/D24/D25/D26; plan
"Follow-on cards" + "Owner legs"; `tests/services/ai-router-contract.sh`
(static arms, 15-item checklist, T1 footer); `charts/ai-router/tests/TEST_SPEC.md`
§3 + AM-3…AM-11; EXPLORE §6; RESEARCH S9/S42/S52, Q5/Q7; FRICTION lines 3, 9,
13.
