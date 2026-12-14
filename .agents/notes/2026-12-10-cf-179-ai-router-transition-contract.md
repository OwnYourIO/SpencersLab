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

**Dated status 2026-12-14 (cf-205 C15, owner rulings D-P46/D-P47/D-P48): §4 step 2
EXECUTED repo-side.** The project `.opencode/opencode.jsonc` carries
`gpu-ai.settings.baseURL = https://ai-router.spencerslab.com/v1` with the
`{env:GPU_AI_API_KEY}` row kept, and a SECOND provider `gpu-llama` — the
llama-swap front at `https://llama.spencerslab.com/v1`, keyless — took the 83
llama-swap-only picks the alias front does not answer (D-P47 "Keep via second
provider": the §5 trio-deletion lane is CLOSED by ruling, no trio and no raw pick
leaves the file; the catalog census stays 186, gpu-ai 103 + gpu-llama 83). The
key's class is ruled too (D-P48): a per-caller service-account virtual key, not
the LiteLLM deployment credential, which no workload may hold. Still owner-owned after this commit: §2's probe set P1–P6 and the
`/v1/models` receipt, §4 step 3 (the machine-local row, U-5 record-only), step 5's
Open WebUI retarget, step 6, and step 7's loop-row move to the D17 successor.

| surface | what it grades | how to run |
|---|---|---|
| contract static arms c1–c4 | merge-time posture: the new seats render as C03 shipped AND every existing consumer surface provably untouched (D14's promise, machine-checked) | `bash tests/services/ai-router-contract.sh` → `PASS ... (5 ok)`, offline |
| the same script, `checklist` mode | the 15-item live-validation checklist, one verbatim command/call per item (owner leg 2) | `bash tests/services/ai-router-contract.sh checklist` |
| the same script, `live` mode | scripted subset: item 5's 401 probe + exactly-once model list (the colon verdict's mechanical core) | `LITELLM_LIVE=1 AI_ROUTER_URL=… LITELLM_MASTER_KEY=*** bash … live` — offline it skips with a named note |
| this file | the T1 sequence, the sweep mechanics, the rollback posture, the routed residuals | read at T1 kickoff |

## 1. Merge-time posture (pre-transition truths, each with its machine check)

*(Dated note 2026-12-10, D33: chart renamed `charts/ai-router` → `charts/litellm`;
seat/Application+Service `gpu-litellm`, default Service `litellm` (precedent
`gpu-llama-swap`); the PUBLIC ingress key `ai-router`, host
`ai-router.spencerslab.com` and the `route:*` ids are UNCHANGED — renamed
surfaces are cited below D33-era.)*

1. New parallel host live at merge+sync: public `ai-router.spencerslab.com` +
   clusterBase `ai-router.gpu.spencerslab.com` → Service `gpu-litellm:4000`
   (gpu seats `services/gpu/prod/values.yaml:115-117` charts key + `:362-368`
   subdomain block; proxy-local API-only hub entry `services/proxy-local/prod/
   values.yaml:331`, crowdsec + user-allowlist, no SSO per D14). Check: c1.
   Dated 2026-12-10 D37 (`e80d95cd7`, supersedes D14's one-public-host
   posture for this pair): `litellm.spencerslab.com` is an EQUAL alias host
   on the same `gpu-litellm:4000` release (gpu `subdomains.litellm` +
   proxy-local hub entry `:346`, identical middleware shape, no redirect;
   `/ui` reachable on both hosts). Consumer-facing prose: `ai-router.*`
   stays the CANONICAL name in docs/URLs — `litellm.*` is the convenience
   alias.
2. No consumer moved: Open WebUI `openaiBaseApiUrl` still
   `http://gpu-llama-swap.default.svc.cluster.local:8080/v1`
   (`services/gpu/prod/values.yaml:1036`); the gpu `llama` ingress block, the
   proxy-local `llama` hub block and `services/gpu-ai/prod/values.yaml` are
   byte-identical to the recorded pre-chunk fingerprints; `llama.spencerslab.com`
   untouched (D14/D18). Check: c2.
3. Catalog `.opencode/opencode.jsonc`: the ten `route:*` rows sit in one
   contiguous dated block (lines 182–249) — PROVISIONED, NOT LAUNCHABLE: they
   resolve only once the endpoint reaches ai-router. `baseURL` is still
   `https://llama.spencerslab.com/v1`; `apiKey` already rides
   `{env:GPU_AI_API_KEY}` (D8: env interpolation only, never a value in Git).
   Dated 2026-12-14 (cf-205 C15): this paragraph is the pre-T1 record — the
   grammar block replaced those ten rows, `baseURL` is the ai-router front now,
   and the llama-swap ids this front does not answer sit under `gpu-llama`
   (D-P47).
   The nine `body.priority` trios (27 live rows; +3 commented vllm rows share
   the grep shape — census 30; the ninth rode the owner-ruled rebase, AM-15)
   stay byte-unchanged (D16). Check: c2 census +
   c3 (`tests/litellm-catalog/surface.sh` c1 → `c1-ok 10 rows`).
4. Config `charts/litellm/values.yaml`: ten `route:*` aliases + nine lane
   groups (D42a dated: the 31-entry llama-swap passthrough is REMOVED —
   router is radiance-ONLY; exposed surface = 19 `model_name` + 9
   `model_group_alias` compat = **28 `/v1/models` ids, was 59**), the D15
   chain 262144→524288→1048576, twelve enabled
   Prometheus families under the D25/D26 per-family emitted-label law, image
   `ghcr.io/berriai/litellm` renovate-pinned (`1.113.2`; D9 floor
   >= 1.113.0). Check: c4 (delegates
   `test_fallback_chain.py`) + `charts/litellm/tests` (42 passed, AM-25 era).
5. Key posture: the shipped pre-mint state is ONE commented top-level
   sentinel (`#litellm: OQ-2 UUID pending`,
   `custom-values/gpu/prod-values.yaml:13`); the per-app `litellm:` twin
   block does not exist in the file yet — the owner ADDS it at UUID-mint time
   (D24 names both legs, D27 states this shipped shape). The keyless proxy
   boots LOUD on the new host only, which is what makes the merge itself
   safe. Check: trio-suite c4 (pending posture accepted;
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

DATED ADDENDUM 2026-12-10 (D38+D39, `c390367d4`/`ef2fcf486`) — DB + native
SSO now ride the merge posture:

- **SSO shape:** LiteLLM-native generic OIDC against Keycloak
  (keycloakx, infra cluster, realm `SpencersLab`), configured ONLY as
  Git-rendered env + composed Secret rows — no hub/ingress changes;
  crowdsec + user-allowlist stay exactly as D37 shipped them. Endpoint
  rows (`GENERIC_AUTHORIZATION/TOKEN/USERINFO_ENDPOINT`) compose from the
  `login.spencerslab.com` discovery URLs (v1.113.0 does no discovery
  itself, RESEARCH-SSO §1.1).
- **Single-origin law:** `PROXY_BASE_URL` pins
  `https://ai-router.spencerslab.com` — the CANONICAL host owns the UI
  session cookie; the `litellm.*` alias (D37) stays API-side. Keycloak
  registers the redirect EXACTLY
  `https://ai-router.spencerslab.com/sso/callback`. The `litellm-sso`
  LOGIN item carries client-id (username) + client-secret (password),
  open-webui grammar.
- **Mint posture:** the package is now FOUR live LOGIN items (api-key,
  salt, pg, sso) at both D24 homes. Enterprise SSO <=5-user free band
  accepted (owner ruling; a license leg lands only if the band is passed).
- **Verification probes (deploy leg):** ExternalSecrets `litellm_pg` +
  `litellm_sso` Synced; `gpu-pg-litellm` cluster Ready;
  `GET /sso/key/generate` answers 302; `LiteLLM_SSOConfig` rows == 0
  (non-zero means UI-saved shadow rows — D39 drift law, follow-on note).

DATED 2026-12-10 (D40, `9e85f9f06`) — GROUP-CLAIM ROLE AUTHORITY: role
truth for SSO identities is Keycloak GROUPS via the `groups` claim, read
off the ACCESS TOKEN (never userinfo), full group path OFF; mapping
`{"proxy_admin": ["litellm-admins"], "internal_user": ["litellm-user"]}`,
default role `internal_user` (no more deprecated viewer landing). AUTHORITY
LAW: a valid claim REWRITES the DB role at every SSO login — MANUAL
promotions on a mapped user are overwritten every login BY DESIGN; manage
admin-ness in Keycloak (realm groups `litellm-admins`/`litellm-user`,
names byte-match the mapping). These keys ESCAPE the D39 UI-shadow law
(RESEARCH-SSO §9.2, S31 — not SSOConfig-row fields). Owner mapper recipe:
`charts/litellm/templates/NOTES.txt`, D40 section.

## 2. Deploy → probes → go/no-go (the T1 gate line)

1. Owner merges; ArgoCD syncs `gpu-litellm`. The pod crash-loops keyless —
   designed, new host only, zero llama-side impact.
2. Owner leg 1 = checklist item 13, BOTH legs (D24; D27: only the top-level
   sentinel ships pre-mint; D34 re-scope — owner reopen #3, AM-18): mint TWO
   separate Bitwarden LOGIN items together as one package (e.g.
   `litellm-api-key` + `litellm-salt`) — every secret is its OWN item and
   the ExternalSecret reads that item's built-in PASSWORD field
   (`property: password` on the `bitwarden-login` store, the searxng
   precedent; NO custom fields anywhere). GENERATION LAW (D34): `api_key` =
   `'sk-'` + >=32 hex (`openssl rand -hex 24` suffices), salt =
   `openssl rand -hex 32`; LiteLLM enforces no format on either (both are
   opaque strings) — keep them whitespace-free `[0-9a-f]`. UNCOMMENT the two
   ids at the top-level `bitwardenIds` leg at `:13` and ADD the per-app
   `litellm:` block — it does not exist until this leg, and only it reaches
   the release (appset element values). Verify with the greps the item
   names; let ArgoCD resync.
   Dated 2026-12-10 (later): mint package LANDED in-git `68043c71e` —
   owner leg 1 done pre-merge (both UUID homes in-git, salt ES+env live,
   DSN parked); this step's text stays the REDO path, and the deploy-time
   duty is now VERIFY: ES Synced, Secret has `LITELLM_MASTER_KEY` +
   `LITELLM_SALT_KEY`, pod env carries both.
3. Run the 15-item checklist. Order = list order with TWO run-order
   exceptions (the same law the printed RUN ORDER paragraph carries): item 13
   lands first, immediately after the sync — items 5–12 and 15a need the key,
   and a not-yet-keyed router answers them with misleading 401s (posture
   artifacts, not contract failures) — and item 15 (the `/metrics` label
   census, the D25 boot-hazard receipt) must pass BEFORE the item 14 GO.
   Items 1–4 re-probe the four `[live-unprobed]` EXPLORE facts
   (FRICTION line 9; baselines recorded offline 2026-12-09,
   `charts/litellm/tests/airouter_testlib.py` header): (1) zero
   `llama_swap*`/`litellm_*` Prometheus series pre-sync → families appear for
   the `gpu-litellm` pods post-sync (D-8 scrape green); (2) lane replicas
   long-context 1/1 + q435 1/1, six at 0/0 — the resting shape the D15 chain
   hides, not an outage; (3) Loki
   `{app_kubernetes_io_name="litellm"} | json` with the pod in structured
   metadata (the `json_logs` + `trace_id` join key); (4) `radiance-fleet` plus
   the new `litellm-alias-front` dashboard sync state on the live Grafana
   (owner leg 4).
4. Item 5 yields the OQ-8 COLON VERDICT (§3). It fixes the alias SPELLING of
   every later step, which is why it precedes T1 being scheduled.
5. Items 6–12 prove the WIRE, not the config text: observed-route headers for
   one planning completion (6), `extra_body.priority` arrival at the engine
   (7, the S42 channel watch), the D15 chain-fire / cooled-lane / token-count
   receipts (8a–c), passthrough wav + `:tags` (9, the S52 `verbose_json`
   rewrite risk — D42a: router passthrough RETIRED, this item survives only
   as llama-swap-DIRECT verification, checklist re-scope with the test lane),
   the 2 h deep-prefill hop verdict (10), reasoning-effort
   arrival (11), the per-lane effort-vocabulary receipt (12 — the D23 clamp
   deferral: a `reasoning_effort_levels` pin rides a follow-on card ONLY on
   this receipt).
6. Item 14 is the owner's go/no-go line: all green ⇒ schedule T1; any red ⇒
   fix-forward on this lane, T1 blocked. Every probe is consequence-free —
   `llama.spencerslab.com` traffic stays on llama-swap throughout (D14).

Dated 2026-12-10 (reopen #4, D36, `d53796408`) — live crash class recorded:
the v1.113.0 boot-validator RAISES on `health_check_interval`/
`health_check_concurrency` in `router_settings` (`proxy_server.py:7532-35`)
and WARNS-AND-DROPS every other unknown key (:7536-38 — which is how
`background_health_checks` was silently dropped there and the S19 probe loop
never ran). Fixed: both keys now live in `general_settings`, read at
:7402/:7405, loop gate :2130. Post-deploy verification therefore GAINS a
Loki check — ROUND-6 CORRECTION (MINOR-R6-1, D37 era): the positive
`background_health_check_loop_started` line is a `verbose_proxy_logger.info`
receipt and UNREACHABLE at the shipped WARNING logger level; use the
NEGATIVE receipt instead — Loki rows matching "is not a valid argument for
Router" or "NOT a valid router_settings" must be ZERO (proved live: 5
pre-fix, 0 post-fix). Logger-level law: verbose INFO receipts need
`LITELLM_LOG=DEBUG` — never cite a bare INFO line as a deploy receipt.

Dated 2026-12-11 (D41, `47a3ca2f2`) — the scanner was PULLED: the D36-fix
loop’s ACTIVE 300 s synthetic probes crash the llama.cpp engines the
llama-swap lanes front (owner prod observation), so both health keys are
REMOVED — `general_settings` is now `master_key` + `store_model_in_db`
only, the unset pair being the v1.113.0 OFF posture (loop gate `:2130`
never fires). The D36 crash-class law STANDS; the statement above that the
keys "now live in general_settings" is historical. Routing is
REACTIVE-ONLY: `enable_health_check_routing` + `cooldown_time: 15` stay —
a lane failing a REAL request is held out and re-admits after cooldown,
nothing probes in between. T1 consequence: resting-lane discovery is now
FIRST-REQUEST — the cold path pays the arena-pin latency (re-check the
item-8c cost figure with this in mind; item-2’s resting 0/0 lanes stay
normal). Deploy verify posture GAINS: **zero llama.cpp engine restarts
after sync**, alongside the negative validator receipt above. Re-enable
recipe (both keys back into `general_settings`, interval >= 600) rides the
values comment for the day an engine fix lands; test-lane era flip: AM-24.

Dated 2026-12-11 (RESEARCH-POOLING trap, PRE-D42b): connection-REFUSED
lanes NEVER cool reactively — `is_cooldown_required` exempts
`APIConnectionError` (rust-core `health.rs:86-96`), so with the scanner off
a scaled-to-zero lane STAYS IN ROTATION (each client eats the fail-retry).
Until D42b lands its probe loop + pools, **do not scale lanes down casually
between waves**. Refinement per the RESEARCH-POOLING erratum: the arena-pin
cold cost above is paid only on K8s-scale-up lanes, not pool-served ones.

Offline-checkable legs inside the checklist, exercised on this tree at C07
(commands proven runnable; only their live subject awaits the deploy):

| leg | command | shipped shape observed 2026-12-10 |
|---|---|---|
| item 10 render pre-check | `helm template gpu services/gpu/prod --set domain=spencerslab.com --set clusterName=gpu \| grep -B14 serverstransport \| grep -E 'name:\|serverstransport'` | `default-llama-timeouts@kubernetescrd` on EVERY clusterBase doc incl. `ai-router-gpu-ingress`; public docs (`llama-ingress`, `ai-router-ingress`) absent from the window — they carry no transport annotation, so the hop doc is where the 2 h verdict applies |
| item 12 WHY line | `grep -n 'reasoning_effort_levels' charts/litellm/values.yaml` | line 96 — deliberate non-declaration, the D23 receipt pointer |
| item 5 comparison set | `bash tests/litellm-catalog/surface.sh c1` | `c1-ok 10 rows` — the exact set the live `/v1/models` list must equal |
| item 13 pending posture | `grep -n 'litellm' custom-values/gpu/prod-values.yaml` | one commented sentinel line at `:13`; the per-app `litellm:` twin is absent (owner ADDS it at mint, D27) |

## 3. Alias-flip mechanics (OQ-8, verdict = checklist item 5)

- Colon ids present on the live `/v1/models` ⇒ every T1 step uses `route:*`
  verbatim.
- Colon absent or refused ⇒ ONE mechanical hyphen sweep (`route:` → `route-`),
  contiguous by construction (C02 review judgement 5; C04 prepend deviation —
  the block placement exists precisely so the sweep is a single pass):
  1. `charts/litellm/values.yaml` `config:` block — ten `model_name:`
     entries + the `context_window_fallbacks` keys/targets (28 sites: 10 + 9
     keys + 9 targets — `route:large-context` is terminal and carries no key);
  2. the golden re-capture (in-file recipe in `test_config_golden.py`) — the
     golden follows the config, it is never hand-edited;
  3. the `.opencode/opencode.jsonc` cf-179 alias block — 20 sites (10 keys +
     10 `modelID`s), one contiguous block at lines 182–249;
  4. the C05 prose needles (`pipeline-models` table keys + provision note, in
     the `.rulesync/` source, then `npx rulesync generate`);
  5. test-lane re-pins of the colon-LITERAL agent-context suites — the
     derived-separator law covers the chart suites and the catalog parity
     arm, but these read the spelling verbatim and go red mid-sweep:
     `tests/pipeline-models/surface.sh:368-388,495,717-741,1142-1144,2027-2029`,
     `tests/cf179-router-doctrine/surface.sh:101,116-149`,
     `tests/cf178-model-routes/surface.sh:209,252`, and the H6 route-row
     grammar `tests/cf178-hop/surface.sh:535-536`. They ride T1's pins carry
     (§4 step 4) and the §6 era-pin replacement — mid-sweep reds there are
     expected, not a broken sweep.
- Zero chart-side test edits either way — the TEST_SPEC §3 law, scoped to the
  chart suites and the catalog parity arm: `route_sep()` derives the separator
  from the rendered surface, a mixed spelling reads red, and parity
  set-compares the DERIVED names. Re-run the full battery after the sweep with
  step 5's re-pins landed to prove it.
- D42a dated census note: the live `/v1/models` surface is **28** ids
  (19 `model_name` + 9 compat aliases; 59 pre-retirement) — the item-5
  exactly-once compare runs against the `c1-ok 10 rows` alias set plus the
  9 compat entries.

## 4. T1 move sequence, per consumer

Order law: section 2's GO first. Every step is independently revertible until
step 8 (§7). Actor `agent` = the T1 card's pipeline lane; `owner` = human-only.

| # | surface · site | move | actor | precondition |
|---|---|---|---|---|
| 1 | T1 card lane | branch off fresh `main`; scope = D19-T1 + this runbook | agent | item 14 GO recorded in the ticket |
| 2 | project `.opencode/opencode.jsonc`, gpu-ai `settings.baseURL` | `https://llama.spencerslab.com/v1` → `https://ai-router.spencerslab.com/v1` (one line; the `{env:GPU_AI_API_KEY}` row shipped in C04) — **EXECUTED 2026-12-14 by cf-205 C15 (D-P46), with the keyless `gpu-llama` provider added for the ids the front does not answer (D-P47)** | agent | item 5 settled the spelling; the workspace exports `GPU_AI_API_KEY` (key delivery stays outside git, D8) |
| 3 | machine-local `~/.config/opencode/opencode.json` gpu-ai row + coder-workspace envs; `gpu-moe` disposition U-5 | same endpoint + key leg, machine-local; the AGENTS.md fleet-table record rides the same change | **owner only** (U-5 class — no agent edits machine-local config) | step 2 verified for at least one workspace |
| 4 | `pipeline-models` routes table + pins + loud-502 prose (`.rulesync/` sources → rulesync regen) | resolution targets flip from raw served ids to the `route:*` alias ids; the test lane re-pins (M8/M9 chain head, `cf178-model-routes`; a hyphen verdict adds the §3 step-5 colon-literal sites); loud-502 prose retires path-wide scoped + dated (D15); C05's MINOR-1/NIT-1 stale phrases land here | agent (pins: test-lane carry) | steps 2–3 green per consuming workspace: discovery lists the aliases and one completion rides the item-6 header shape |
| 5 | Open WebUI `services/gpu/prod/values.yaml:1036` | `openaiBaseApiUrl` → `http://gpu-litellm.default.svc.cluster.local:4000/v1`; auth via the D18 in-cluster `secretKeyRef` to Secret `litellm` key `LITELLM_MASTER_KEY` (ExternalSecret `litellm` renders it in namespace `default`, `charts/litellm/templates/secret-litellm.yaml` — no second Bitwarden item) | agent (ArgoCD syncs) | item 13 landed (the Secret exists); the contract-c2 `openaiBaseApiUrl` arm re-pins with this commit (test lane) |
| 6 | Pictaria in-app LLM config | re-point endpoint + master key (not repo state) | owner | step 5 green (same key, same host shape) |
| 7 | `.agents/loops/card-reconcile.md:5` `model:` | served literal → `gpu-ai/route:runner`; the dated owner ruling of 2026-12-09 (D17) is the sole authority; loop files stay byte-frozen until this step; scheduler toggle + fingerprint stay owner-owned | agent edits, owner approves the row | `route:runner` resolves at discovery on the new endpoint (steps 2–4) |
| 8 | catalog trios | delete the eight `body.priority` trios (§5) — LAST leg — **CLOSED BY RULING 2026-12-14 (D-P47): the owner chose keep-via-second-provider, so nothing deletes — the raw picks moved to `gpu-llama` and all 11 trios (33 rows) stay under `gpu-ai`** | agent (census re-pins: test lane) | every client rides aliases and has soaked |

## 5. Trio-deletion lane (D16 second half — T1 scope)

- Behind ai-router a client-sent `body.priority` is consumed, not forwarded
  (RESEARCH S9), so from step 2 the trios are inert-but-harmless; deletion is
  hygiene + grammar and goes LAST, after the soak — that ordering is what keeps
  every earlier step revertible.
- Shape: 27 live rows (9 trios × urgent/base/low, AM-15 era). The 3 commented vllm rows
  share the grep shape and are NOT among the eight — post-T1 census is 3.
- Machine checks that move with the deletion commit (all test-lane legs, run
  as it lands): contract c2 census (30 → 3), the `litellm-catalog` census arm,
  the trio-suite pre-chunk fingerprints that pin catalog bytes, and the H6 era
  pin (§6). None may be softened offline to pre-approve the deletion.

## 6. H6 era pin (AM-11) — the catalog freeze during T1

`tests/cf178-hop/surface.sh` H6 keeps `.opencode/opencode.jsonc` protected by a
cf-179 C04-era GRAMMAR pin: the `$BASE` diff must remove nothing and every
added line must match the route-row grammar. T1's catalog work — trio
deletions, or a hyphen sweep editing pre-C04 bytes — reddens that pin BY
DESIGN; its own error text: "a catalog edit of another class needs its own era
ruling". AM-11 recorded the pin's mechanics only; the disposition is ruled by
coord D27 (DECISIONS, 2026-12-10): **when T1 lands the trio deletions /
endpoint move, the H6 catalog leg is replaced by a T1-era pin (or the base is
re-frozen to the T1 branch reality) by T1's own planning round** — the grammar
pin failing loud until then is the designed gate. Never by widening the
protected set, never by per-ticket base re-scoping.

## 7. Rollback posture

- Pre-T1 (today): merging changes nothing for consumers (§1, machine-checked),
  so the whole lane rolls back by reverting the merge or dropping the
  `gpu-litellm` Application; no client notices, and the keyless-boot failure
  stays contained to the new host.
- In-T1: each step is a value flip revertible in place — 2 (one line + session
  restart), 3 (owner file edit), 4 (prose + pins via git), 5 (one value +
  ArgoCD sync), 6 (in-app), 7 (restore the served-literal row). The `route:*`
  catalog rows stay valid in BOTH endpoint states: against llama-swap they fail
  discovery and the pipeline skips-with-note and inherits (the
  provisioned-not-launchable law in the block comment), so an endpoint revert
  mid-T1 degrades, never bricks.
- Config authority is Git (D2): a model/budget/chain move is one
  `charts/litellm` `config:` commit; swaps ride the stakater reloader under
  `maxSurge: 1` / `maxUnavailable: "0"` (restart-based, not hot; Git stays
  the config authority after D38 — the DB ride carries keys/spend, not the
  model config; D2 intact); rollback = `git revert` of that commit + golden re-capture.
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

- `charts/litellm/values.yaml:117` (post-rebase line; :60 at landing) —
  LANDED `a4b5f919a`: model_group rides
  the deployment families and TTFT only (never proxy/token/fallback or
  deployment_state) — the correction §8's item-15d truth now matches.
- Contract checklist text, the test lane's artifact — the truths it carries
  (the runbook half of the review's routed findings): `model_group` emits on
  exactly THREE families per the `D25_EMITTED` table
  (`charts/litellm/tests/test_alias_surface.py:172-173,180`) —
  `litellm_deployment_total_requests`, `litellm_deployment_failure_responses`
  and TTFT — NEVER on queue, lane_state or the proxy/token/fallback families;
  the deployment pair ride the `deployment_metrics` group
  (`charts/litellm/values.yaml:137-145`), the same truth `a4b5f919a` carries
  at `values.yaml:117`. Item 8a filters the chain-fire on `requested_model`
  (the alias arrives AS `requested_model`; the fallback families never carry
  `model_group`); item 15a reads namespace `default`
  (`services/gpu/prod/values.yaml:116`; the printed checklist still carries
  the pre-rename `:113` — AM-17 residue, test lane); item 15c's enabled census is twelve
  (post-D26). AM-12 landed with `cf03cb26e`; AM-13/AM-14 landed the
  THREE-family 15d set, the two-exception RUN ORDER paragraph and item 13's
  ONE-sentinel pre-mint truth. D31-era (AM-16, `250931b45`) item 13 is now
  the SIXTET mint package, D34-re-scoped (owner reopen #3, AM-18,
  `0f82858b2`) to TWO separate Bitwarden LOGIN items minted together (e.g.
  `litellm-api-key` + `litellm-salt`) — each secret its OWN item, each
  delivering its built-in PASSWORD field (`property: password` on the
  `bitwarden-login` store, the searxng precedent; NO custom fields, where
  the pre-D34 shape was one shared item carrying FIELDS `api_key` AND
  `salt_key`). GENERATION LAW (D34): `api_key` = `'sk-'` + >=32 hex
  (`openssl rand -hex 24` suffices), salt = `openssl rand -hex 32` — both
  opaque to LiteLLM (no enforced format), whitespace-free `[0-9a-f]`
  recommended. The salt is pinned at mint (LITELLM_SALT_KEY becomes
  immutable the first DB key lands — D31 law stands) — uncommented AS ONE
  PACKAGE (top-level sentinel + per-app twin, both ids in each home; salt
  ES entry + salt env entry), while the `litellm_database_url` lines STAY
  COMMENTED until T2 provisions a live Postgres — T2 adds the DSN as a
  THIRD LOGIN item of the same shape: a bare `DATABASE_URL` env opens a
  Prisma connection at boot regardless of `store_model_in_db` (v1.113.0
  `proxy_server.py:1905-1915`).
  Dated 2026-12-10 (later): mint package LANDED in-git `68043c71e` —
  owner leg 1 done pre-merge; the deploy-time duty is now VERIFY (ES
  Synced, secret has `LITELLM_MASTER_KEY` + `LITELLM_SALT_KEY`, pod env
  both). The two-item procedure above stands as the redo path.
- `pipeline-models` routes-table stale phrases (C05 MINOR-1/NIT-1) — T1 prose
  pass, §4 step 4.
- Scope bookkeeping: this note is a C07-declared artifact on a new path
  (`.agents/notes/` — the dev-writable surface; the ticket folder and
  `tests/**` are DENY for the dev role). The `agents-md.sh` c7 per-ticket
  admit landed with `cf03cb26e` (era comment + case line + verdict unions;
  14 ok), closing the FRICTION-line-13 loop for C07.
- D33 rename sweep: LANDED `9d4062df4` (AM-17) — the test-side rename across
  every surface; the pre-chunk fingerprints SURVIVED (`dd882bc2` trio
  charts-base, `df365b2f` dashboards wrapper — no re-freeze needed), and the
  suite filenames `ai-router-*` are KEPT on purpose: they name the public
  host, not the chart.
- D36 hotfix (reopen #4, `d53796408`): live boot-crash class fixed — the
  validator pair moved to `general_settings` (crash class + the new Loki
  loop-start verification line are in §2); the branch was then RESET onto
  `origin/main` `6a5a1b5b6` post-squash-merge (the 62-commit pre-reset
  history lives on `origin/cf-179-feat-implement-litellm` pre-reset; the
  next branch push is a force-with-lease, owner-only per D32, lease
  `d1c9535ad`). Test lane: AM-20 re-homes the chain grader + era re-pins.
- D38/D39 (2026-12-10, `7b3fff9c0`/`c390367d4`/`ef2fcf486`): T2 core PULLED
  FORWARD into cf-179 — CNPG `gpu-pg-litellm`, one `litellm-pg` item
  (bootstrap + composed DSN, `litellm_database_url` slot RETIRED),
  `database.enabled` gate rendering `store_model_in_db: true` in
  `general_settings`, salt pre-pinned, no backups — plus native generic
  OIDC SSO (Keycloak realm `SpencersLab`, single-origin on
  `ai-router.*`); the mint package is FOUR LOGIN items. T2's card now
  carries only virtual keys / spend / admin roles / hardening decisions
  (§1 addendum + follow-on lines above). Test lane: AM-22 era re-pin
  covers the DB+SSO delta (in flight with the test slot).
- D42a (2026-12-11, `a1ca26e5e`, era `fb80fd58c`/AM-25): the 31-entry
  llama-swap passthrough REMOVED — router radiance-only (whisper, 6
  llama.cpp text ids, 24 qwen3-vl presets); `/v1/models` census 59 → 28;
  Open WebUI + immich-analyze VERIFIED gpu-llama-swap-DIRECT consumers
  (unaffected — their configs never rode the router); health posture stays
  OFF until D42b (pools + probe pair); checklist item 9's passthrough probe
  re-scopes with the test lane; image now 1.113.2 (renovate-owned).

Follow-on cards (minted 2026-12-09, STATE `follow_on_cards`): T1 transition
`pCWPF8AXwMu22mhS8` — this file is its runbook (D37: consumers may address
either host; the canonical `ai-router.*` URLs in this file stand unchanged;
D42a law: the client catalogs — `.opencode` + machine-local — keep the
retired passthrough ids as llama-swap-DIRECT rows, unchanged behavior for
direct consumers, but any plan to address llama.cpp/whisper/vision ids
THROUGH the router is DEAD — the router serves radiance only);
T2 LiteLLM stage 2
`DssTEgqFCXNnDbTuX` — SHRUNK by D31 (`2dcbd77a1`), then **PULLED FORWARD —
LANDED in the cf-179 run** (2026-12-10, D38/D39, `7b3fff9c0`/`c390367d4`):
CNPG rail `gpu-pg-litellm` beside the release (repo's only PG rail; no
cross-cluster 5432); ONE `litellm-pg` LOGIN item feeds CNPG bootstrap AND
the DSN, composed in the ExternalSecret template (compose-from-parts; the
parked `litellm_database_url` id RETIRED — DATABASE_URL-at-boot law now
SATISFIED, DB live); `database.enabled` gate (chart default false, seat
TRUE) renders `store_model_in_db: true` in `general_settings` — the D36
landmine honored at the right seat; salt was pre-pinned (D31/D34/D35) so
Prisma's first-write immutability is pre-satisfied; no backups (fleet
default). BOOT ORDER: CR + flip land TOGETHER; expect 1–3 crashloop cycles
while initdb (~1–2 min) and the first-boot Prisma migrations converge
(probe `initialDelaySeconds: 120`), then stable. D39 DRIFT LAW: an
Admin-UI-saved SSO config writes a `LiteLLM_SSOConfig` DB row that
SHADOWS the Git-rendered env — mirror any such change back to Git or
delete the row. WHAT REMAINS for T2 proper: virtual keys per consumer,
spend tracking, admin role mapping refinement (the D40 group-claim base
LANDED — see §1 addendum), `/ui` host-split call, and the
RESEARCH-SSO §5.3 hardening knobs as OWNER decisions: `ui_access_mode`,
`ALLOWED_EMAIL_DOMAINS`, UI session duration / multiple-sessions,
`trusted_proxy_ranges`, the PKCE set (`GENERIC_CLIENT_USE_PKCE`,
`GENERIC_CLIENT_STATE`, `PKCE_STRICT_CACHE_MISS`). Standing facts: the D36
landmine law is permanent (flag lives ONLY in `general_settings`; the
former inert `litellm_settings` copy is gone), and
`require_auth_for_metrics_endpoint` stays a DEAD KNOB at this pin
(`/metrics` mounts unauthenticated, `prometheus.py:5435-36`).
T3 llama-swap lane retirement
`xavCA6TypZhpZZ4rK` (after T1 soaks). MCP gateway surface (D31a, `89ae5dd4f`
+ client entry `68e21fe44`): `charts/litellm/values.yaml` carries the
static `mcp_servers:` map — six credential-free underscore-named seeds
(`dev_playwright`, `dev_renovate`, `dev_searxng`, `dev_boards`,
`home_wuulf_budget`, `home_wuulf_budget_admin`; LiteLLM rejects `-` in names
at boot) — per-consumer virtual keys still ride T2 proper (D38's DB made
them possible, not yet delivered), so until then every router key sees the
list; client entry `gpu-ai-mcp` in `.opencode/opencode.jsonc`.

Sources: `chunks/C07.md` + its round-1 Review notes; DECISIONS
D14/D16/D17/D18/D19/D24/D25/D26/D27/D31/D33/D34/D36/D37/D38/D39/D40/D41/
D42; plan
"Follow-on
cards" +
"Owner legs"; `tests/services/ai-router-contract.sh` (static arms, 15-item
checklist, T1 footer); `charts/litellm/tests/TEST_SPEC.md` §3 + AM-3…AM-25
and `test_alias_surface.py` `D25_EMITTED`; EXPLORE §6; RESEARCH S9/S42/S52,
Q5/Q7; RESEARCH-SSO §1.1/§5/§7; RESEARCH-POOLING Q1/errata; FRICTION lines
9, 13.
