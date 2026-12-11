# FINAL REVIEW — cf-179 whole-plan pass (2026-12-10, fresh agent-review session)

Scope per launch: whole-plan diff `8555ec278..31ffa2357` (49 files, 33 commits),
plan goal + card AD-179's five requirements + every owner ruling D14–D28,
full battery re-run at HEAD with FRICTION env laws.

**Verdict: APPROVED.** No blockers, no majors. The sum of the chunks delivers
the plan's goal coherently; every ruling is honored in shipped bytes. Two
prose nits and three informational records below — none gates anything.

## 1. Goal completeness — card reqs traced to landed bytes

| card req | landed as | evidence (re-run here) |
|---|---|---|
| 1 alias front, parallel host | `charts/ai-router` (app-template 5.0.1, `version: 2026.12.1` stamp), appset element `ai-router` → Application `gpu-ai-router`, `ai-router.spencerslab.com` + `ai-router.gpu.spencerslab.com` → `gpu-ai-router:4000`, proxy-local hub entry (crowdsec + user-allowlist, no SSO) | direct renders: gpu umbrella 42 docs, both ingress objects verified; `charts/base -f gpu --show-only appset-charts` element verified (namespace default, SSA false, serviceName gpu); trio 7 ok |
| 2 route aliases + thinking budgets | 10 `route:*` aliases: planning=high, research/explore=medium, code/runner/flash-local un-injected (lane default, D21), large-context (q435, 1048576), dense-local (q27), urgent `extra_body.priority:3` / low `:0` | own parse of the rendered ConfigMap: budget/host/rung table verified 1:1 |
| 3 logging + metrics + dashboard | `json_logs`/`request_correlation_in_logs`/`callbacks:[prometheus]`/`require_auth_for_metrics_endpoint:false`; 12 enabled families under the D25/D26 per-family emitted-label law; inline-`json:` dashboard `litellm-alias-front` (17 panels) | dashboards 5 ok (incl. c5 cross-surface DEAD-PANEL arm); rendered `prometheus_metrics_config` census = 12; `test_d25_label_truth_allow_list_is_emitted_only` green in 37/37 |
| 4 context-threshold auto-routing (owner-flipped, D15) | `enable_pre_call_checks:true` + `background_health_checks:true` + `enable_health_check_routing:true`; chain 16 entries, own monotonicity audit: 7×(262144→524288) + 9×(524288→1048576), strictly up-rung, `lane-q435`/`route:large-context` terminal, zero passthrough names on either side | own hop-by-hop re-derivation from the render; fallback targets = neutral `lane-*` groups per D23 (`route:large-context` exception verified budget-free too) |
| 5 master key + DB-less sync | ExternalSecret quartet (`bitwardenIds.litellm` sentinel ↔ commented pending leg), `LITELLM_MASTER_KEY` via `secretKeyRef` only, reloader dir-mount + `maxSurge:1`/`maxUnavailable:0`, `store_model_in_db:false` | render: env is `valueFrom.secretKeyRef` only; ES item remoteRef=`test-uuid` from values (no literal); sentinel sweep ok; custom-values ships ONE commented sentinel per D24/D27 |

Card-req-2 "hot-swap" is satisfied through the owner-approved OQ-3 reading (Git →
ConfigMap → stakater reloader, D2) with zero-restart Postgres deferred to T2 —
DECISIONS records it; not re-litigated here.

Scope: every one of the 49 changed files maps to a chunk's declared scope, the
test lane's routed carries, or coord-owned ticket records. Nothing outside plan
scope found in the diff.

## 2. Ruling fidelity (fresh whole-diff checks, not per-chunk)

- **D14**: `services/**` + `custom-values/**` delta = 992 added / **0 removed**
  lines across the whole diff; `services/gpu-ai/` zero-delta; gpu + proxy-local
  changes are pure additions of NEW seats. `charts/llama-swap` implementation
  bytes (values/templates/goldens) zero-delta — the only `charts/llama-swap/**`
  change is `tests/test_catalog_contract.py` (+104/−8), the AM-6 fifth-authority
  render-parity wiring the C04 round-1 review adjudicated as legitimate
  test-lane repair (see INFO-F1). `openaiBaseApiUrl` still the llama-swap URL
  (`services/gpu/prod/values.yaml:960`); llama hub family byte-frozen (trio c5
  fingerprints + contract c2 `untouched-ok`).
- **D15/D16**: chain as above; `.opencode/opencode.jsonc` is **76 added / 0
  removed** across the WHOLE diff — no deletion leg anywhere; 27-row
  `body.priority` census intact (catalog c3).
- **D17**: `.agents/loops/**` diff = 0 lines across the whole diff; the loop row
  keeps the served literal (`.agents/loops/card-reconcile.md:5` verified);
  doctrine c4 digests frozen.
- **D25/D26**: allow-list == emitted truth — own triangle check:
  every `include_labels` entry of every enabled family is a member of its
  `D25_EMITTED` row (test_alias_surface.py:169-182); `model_group` appears on
  exactly the three emitters (deployment_total_requests,
  deployment_failure_responses, TTFT) and the config asks it only on the
  `deployment_metrics` pair; `latency_metrics:[TTFT,queue]` enabled with
  `[requested_model, model_id]`; `client_ip`/`user_agent` absent everywhere.
  Dashboard c5: 11 queried ⊆ 12 enabled.
- **D19**: T1/T2/T3 ids recorded in STATE `follow_on_cards` + cited consistently
  in the runbook footer (see INFO-F2 for the live-board receipt).
- **D24/D27**: pre-mint posture is exactly one commented sentinel at
  `custom-values/gpu/prod-values.yaml:13` with the dated WHY comment; per-app
  twin absent. The PRINTED checklist item 13 now states that truth verbatim
  (AM-14, e4852afdf — verified at HEAD: "the per-app (b) block does NOT exist
  yet — ADD it as part of this leg (D27)").
- **D28 + erratum**: DECISIONS carries the dated correction (plan file does NOT
  cite the runbook; STATE `deferred` + T1 card do); STATE `deferred` names the
  runbook as CONTRACT OF RECORD. Consistent.
- **C05/D17 prose**: AGENTS.md diff is the dated addendum only; rulesync
  `generate --check` clean (mirrors byte-current).

## 3. Cross-surface coherence — one story

Names: colon `route:*` everywhere (config, catalog block 141–208 contiguous,
prose, dashboards); the OQ-8 probe-gated colon verdict + hyphen sweep is one
law told four times consistently — runbook §3 (28 config sites + 20 catalog
sites + prose + colon-literal test re-pins enumerated), TEST_SPEC §3
derived-separator law, doctrine suite c1–c3, checklist item 5. Hosts:
`ai-router.spencerslab.com` (+ gpu clusterBase hop) → `gpu-ai-router:4000` with
the inherited `default-llama-timeouts@kubernetescrd` on the hop doc — verified
in my own render, matching runbook §2's leg table. Key legs: runbook §1.5/§2
and printed item 13 agree with the shipped custom-values bytes. Sequence:
merge → sync → item 13 (key) first → items 1–12 → item 15 census GATES item 14
GO → T1 (§4 table) — the printed RUN ORDER paragraph carries both exceptions.
D25_EMITTED ↔ config ↔ 15d/§8 ↔ values.yaml:60 (post-a4b5f919a) ↔ dashboard
panel addressing all state the same three-emitter, twelve-family truth.

## 4. Full battery re-run at HEAD 31ffa2357

PATH law applied (`export PATH=$HOME/.local/bin:$PATH`); deps built per-chart
(single-arg law, FRICTION 17); CHUNK_BASE=8555ec278 where ruled.

| command | result |
|---|---|
| `helm dependency update charts/ai-router` (+ build llama-swap/proxy-local/base) | pass, Chart.lock unchanged |
| `helm lint charts/ai-router` / `helm template --debug` canonical | 0 failed / pass |
| sentinel sweep | `ok` |
| `pytest charts/ai-router/tests -q` | **37 passed** |
| `tests/services/litellm-dashboards.sh` | **PASS 5 ok** |
| `tests/services/ai-router-trio.sh` | **PASS 7 ok** (`untouched-ok`) |
| `tests/litellm-catalog/surface.sh --keep-going` | **MATRIX c1..c5 ALL PASS (9 ok)** |
| `tests/cf179-router-doctrine/surface.sh` | **PASS 5 ok** |
| `tests/services/ai-router-contract.sh` | **PASS 5 ok** (static, live skips named) |
| `… contract.sh checklist` ×2 | **15 items, byte-stable**, item 13 = D27 truth, 15c twelve, 15d THREE emitters, RUN ORDER with both exceptions |
| `tests/pipeline-models/surface.sh` (+ `M8 M9`) | **9 ok / 2 ok** |
| `tests/cf178-model-routes / loops / reconcile` | **12 / 6 / 15 ok** |
| `CHUNK_BASE=8555ec278 tests/cf178-hop/surface.sh` | **16 ok** (H6 grammar pin green; FRICTION 12 environmental re-check done) |
| `tests/cf140-drift / card-reconcile` | **5 / 6 pass** |
| `CHUNK_BASE=8555ec278 tests/agent-board-coord/agents-md.sh` | **14 ok** |
| `pytest charts/llama-swap/tests -q` | **530 passed, 9 skipped** (baseline exact) |
| `tests/services/llama-cutover.sh` | **PASS 5 ok** |
| `npx rulesync generate --check` | up to date |
| `npx aislop ci --changes` | score clean: 0 errors / 0 warnings / 0 fixable (170 files) |
| UUID/`sk-` literal sweep | none added (pre-existing UUIDs are the design home; `sk-` hits are `disk-era`/`flask-service` substrings, pre-existing) |
| direct renders | gpu umbrella (2 ingresses, 42 docs), appset element, proxy-local hub IR (2 middlewares, no SSO), chart ConfigMap parse + chain/alias/metrics audit — all as §1–§3 above |

## 5. Findings (none blocking)

- **NIT-F1 (runbook §8 ledger staleness)** —
  `.agents/notes/2026-12-10-cf-179-ai-router-transition-contract.md:242-245`
  still says one sentence "stays routed" for item 13; AM-14 (`e4852afdf`,
  after the runbook's last touch `073a94f05`) landed it. The PRINTED checklist
  is correct — only the §8 ledger trails by one commit. Fix at leisure:
  append "LANDED e4852afdf" to that bullet (coord runbook touch, or ride T1).
- **NIT-F2 (C06 residual 3, still open as routed)** —
  `services/monitoring/prod/values.yaml:1794` keeps the one unprefixed cite
  `prometheus.py:1079-1083` (should read `integrations/prometheus.py:…`).
  Cosmetic; carry was already routed by the C06 round-3 review.
- **INFO-F1** — the launch brief's "charts/llama-swap/** zero delta" is true
  for everything the card cares about (serving bytes, goldens) except the
  AM-6 test-authority file, which is the C04-approved fifth serving authority
  (`route:*` rows read LIVE from the ai-router render). Recorded for ledger
  honesty, not a finding.
- **INFO-F2** — `readonly-global-wekan` is unreachable from this review
  session (DNS `ENOTFOUND` — the same restricted-agent-surface class as
  FRICTION entry 2). The T1/T2/T3 cards' board existence stands on the STATE
  `follow_on_cards` record (minted 2026-12-09T19:55, ids + lineage + labels);
  the live-board receipt is a coord/owner-leg verification, not an offline
  assertion.
- **INFO-F3 (naming map)** — the launch brief's alias list
  ("final-review", "exploration") vs shipped (`route:explore`, no
  `route:final-review`): the approved OQ-9 table is a ROLE→budget table;
  the final whole-plan review intentionally rides `route:planning` (routes
  table `Used by` + launch-rules sentence, both already law), and
  `route:explore` is the shipped spelling everywhere. Not a gap — a map.

## 6. Verdict

**APPROVED.** The plan's goal is met as a whole, machine-checked end to end;
the merge-time promise ("changes NOTHING for existing consumers") is proven by
byte-freeze arms across the whole diff, not just per commit. Coord may mark
`plan_status: complete` and proceed to the owner HITL (Final Review stop
point) and the Deployment stage — push ticket branch + PR remain owner-gated
downstream and are NOT executed here.

---

# Deployment-delta re-review (2026-12-10, confined, fresh agent-review session)

Scope per launch: the post-rebase functional delta `c31bcd99b..HEAD` at
reviewed HEAD **3373ca894** (the launch named `1e67e3e05`; the coord's
ticket-records commit `3373ca894` landed on top between launch and review —
it touches only DECISIONS.md/FRICTION.md/STATE.json in this ticket folder,
verified by `--stat`). The approved set rode `8e824dda8` on base
`8555ec278`; the replay onto main `c31bcd99b` + the three owner-ruled delta
commits (D29: tp2 parity `6ea268ccb`, gpu-ai-mcp `68e21fe44`, AM-15 re-pins
`1e67e3e05`) is what this section re-approves.

**Verdict: APPROVED.** No blockers, no majors. Full battery green at HEAD
under the moved env laws (PATH; `CHUNK_BASE=c31bcd99b` for the range suites);
the two KNOWN-EXCLUDED main-side llama-swap reds proven not-this-branch by
own evidence.

## R1. Replay integrity — proven, not trusted

- `git range-diff 8555ec278..8e824dda8 c31bcd99b..b6067aa58`: **34 pairs, 28
  exact, 6 different** — and the differing pair-set is exactly the declared
  conflict-file set (`tests/agent-board-coord/agents-md.sh` admit-chain
  stacks + `tests/pipeline-models/surface.sh` D55-era stacked re-freeze):
  main merged the 2026-12-09 GitHub-Actions-retirement admits and cf-161 D55's
  tp2 trio re-freeze between the two bases, and the replay stacks the cf-179
  additions on top as pure unions. No other file appears in any range-diff
  hunk.
- Replay contribution exactly **50 files +10269/−31** at `b6067aa58` —
  byte-for-byte the STATE `deployment.rebase` figure; whole-delta at HEAD is
  50 files +10416/−31 (delta nets exactly +147 = tp2 32 + mcp 28 + AM-15
  141 + ledger 7/1 arithmetic checks out).

## R2. `6ea268ccb` tp2 parity — matches main's reality, obeys every ruling

- **Host/lane**: `services/gpu/prod/values.yaml:284` carries the `charts:`
  key `radiance-q435-tp2` (`chart: radiance`, no version/repository); the
  appName law renders `gpu-radiance-q435-tp2` — and the file's own
  `peers.radiance-q435-tp2` hop proxy (line 985) is the same
  `http://gpu-radiance-q435-tp2.default.svc.cluster.local:8000`. The chart's
  `api_base` adds the `/v1` LiteLLM requires. Served id
  `qwen4-35b-radiance-tp2` matches the catalog row key (bare-id visibility,
  D7).
- **Rung 262144 is the catalog truth**: `.opencode/opencode.jsonc:1252-1271` —
  the tp2 trio carries `limit.context: 262144` on all three rows, so
  `max_input_tokens: 262144` is the AC3 source read, NOT the TP1's 1048576;
  the in-file WHY comment states the derivation honestly.
- **D15/D23**: own parse of the rendered config: 17 chain entries, all
  strictly monotonic; `lane-q435-tp2 → [lane-long-context]` joins the 262k
  class in the right position, target budget-neutral (zero chain targets carry
  `extra_body`/`reasoning_effort`), terminal set unchanged
  (`lane-q435`, `route:large-context` at 1048576).
- **Budgets/route law**: route aliases still exactly the 10; no
  `reasoning_effort`/budget line touched (the +19 is chain 2 + alias 1 + WHY
  comment 6 + deployment 10); D10 timeouts 7200/7200 identical to the TP1
  sibling; compat alias `qwen4-35b-radiance-tp2: lane-q435-tp2` is the 9th
  row in the identical bare-id→lane-group idiom. Golden re-capture (+13)
  matches the three insertions in the dump idiom; pytest 37/37 at HEAD
  includes the golden-equality and chain-teeth arms.

## R3. `68e21fe44` gpu-ai-mcp entry — file idiom + docs-cited header

- Shape is the file's own remote-server idiom (the wuulf pair beside it):
  `type: remote`, `oauth: false` (the explicit-disarm law the wuulf header
  block documents — armed-OAuth discovery punishment on a no-metadata key
  server), `disabled: false` (owner: failed-state-until-deploy is the ruled
  reminder), catalog/execution timeout pair, and the `headers` key where the
  keyless siblings have none. Key rides `{env:GPU_AI_API_KEY}` — the same leg
  as the provider `apiKey` (line 169), D8-clean, no secret bytes.
- Header choice **verified against the live LiteLLM MCP Configuration
  Reference** (fetched at review): `x-litellm-api-key: Bearer <key>` is the
  documented gateway-auth form, explicitly "prefer … for MCP traffic so the
  `Authorization` header stays free for OAuth tokens and upstream
  credentials"; `/mcp` is the documented streamable-HTTP aggregate endpoint;
  the entry mirrors the docs' own Cursor client example. Honest posture in
  the block comment: zero tools until a chart-side `mcp_servers:` block lands
  (future card) — D29(c) fidelity.
- Nothing else in the file moved: whole-delta is 104 added / **0 removed**,
  two pure-insertion hunks (C04 alias block 76 + this 28); the C04 rows and
  the provider block are byte-unchanged vs origin/main.

## R4. `1e67e3e05` AM-15 era re-pins — teeth live, attributions honest

- **Catalog c3**: census 27/9; SNAPSHOT gains
  `qwen4-35b-radiance-tp2 {base 0, urgent 2, low 0}` — matches the landed
  catalog trio bytes exactly (the "parked-TP2 shape" claim is true);
  deleted-row detection untouched (census equality + per-trio lookup + the
  same in-suite plant tooth, now worded to 27).
- **Trio c2**: fingerprint `d7a62f38…→dd882bc2…` with the full dated provenance
  comment; `radiance-q435-tp2` joins the vanished-enumeration family list AND
  the appset KEEP dict symmetrically; the "exactly ONE key" law is untouched
  in code — ai-router stays the only ticket addition.
- **Contract c2**: census 27→30 row-lines (27 live + 3 commented vllm),
  arithmetic re-checked against the catalog.
- **H6 second era class**: the new grammar patterns cover exactly the landed
  gpu-ai-mcp line shapes with the url frozen as a literal (host move = its own
  era edit); zero-removal law and OFF-GRAMMAR refusal untouched. **Own four-
  probe plant run against the real checker in a throwaway worktree**:
  ground-truth grades `c04-pin-ok (104 added, 0 removed)`; removing the
  llama `baseURL` line → `REMOVED … add-only` rc=1; a `homepageEnabled`
  addition → `OFF-GRAMMAR` rc=1; changing the mcp url by one character →
  `OFF-GRAMMAR` rc=1. The era pin has teeth. (Worktree removed after.)
- **Base move honest**: `CHUNK_BASE=8555ec278 h6` was observed to redden on
  the BLANKET leg against main's own radiance files — exactly the wrong-base
  behavior TEST_SPEC and FRICTION line 12 record; the moved law
  (`c31bcd99b`) is what every leg here ran on.
- **D17 untouched**: doctrine c4 (loops byte-identical + planted runner-move
  refusal) and `.agents/loops/**` zero-delta vs origin/main — the D17-era
  pins verified untouched-green, as AM-15 claims.
- All dated attributions (#213, c31bcd99b, owner ruling 2026-12-10,
  `6ea268ccb`/`68e21fe44`) verified against git facts — honest.

## R5. Battery at HEAD 3373ca894 (PATH law; CHUNK_BASE=c31bcd99b)

| command | result |
|---|---|
| `helm dependency update charts/ai-router` + `build` llama-swap / proxy-local / charts/base (single-arg law) | pass |
| `helm lint charts/ai-router` / `helm template` (canonical + `gpu-ai-router`) | 0 failed / pass / pass |
| `pytest charts/ai-router/tests -q` | **37 passed** |
| `tests/litellm-catalog/surface.sh --keep-going` | **MATRIX c1..c5 ALL PASS (9 ok)** |
| `tests/services/ai-router-trio.sh` | **PASS 7 ok** |
| `tests/services/litellm-dashboards.sh` | **PASS 5 ok** |
| `tests/services/ai-router-contract.sh` | **PASS 5 ok** |
| `… contract.sh checklist` ×2 | **15 items, byte-stable**, item 13 = D27 truth |
| `tests/cf179-router-doctrine/surface.sh` | **PASS 5 ok** (D17 digests frozen) |
| `tests/pipeline-models/surface.sh` (+ `M8 M9`) | **9 ok / 2 ok** |
| `tests/cf178-model-routes` / `cf178-loops` / `cf178-reconcile` | **12 / 6 / 15 ok** |
| `CHUNK_BASE=c31bcd99b tests/cf178-hop/surface.sh` | **PASS 16 ok** (H6 at moved base) |
| `CHUNK_BASE=c31bcd99b tests/agent-board-coord/agents-md.sh` | **PASS 14 ok** |
| `tests/cf140-drift` / `tests/card-reconcile` | **5 / 6 pass** |
| `tests/services/llama-cutover.sh` | **PASS 5 ok** |
| `pytest charts/llama-swap/tests -q` | 528 passed, **2 failed = the ruled KNOWN-EXCLUDED**, 9 skipped |
| `npx rulesync generate --check` | up to date |
| `npx aislop ci --changes` | **0 errors / 0 warnings / 0 fixable** (170 files) |
| own render audit (chain monotonicity, aliases, targets) | §R2, clean |
| own H6 plant matrix (4 probes) | §R4, teeth proven |

The 2 reds: `test_vllm_disable_contract` ×2 read
`.github/workflows/vllm-render-tests.yaml`, which main's own `fe2b7fec7`
(#208 Actions retirement) archived to `.github_old/`; `git diff
origin/main..HEAD --name-only` contains no vllm-workflow path — the branch
never touches those files, and they were green at the pre-rebase era base.
KNOWN-EXCLUDED claim verified, owner maintenance routing stands (D29).

## R6. Protected surfaces, whole delta vs origin/main

- `.agents/loops/**`: **zero-delta** (D17 stands).
- `charts/llama-swap/**`: sole change `tests/test_catalog_contract.py`
  +104/−8 — the C04-round-approved AM-6 fifth serving authority; serving
  bytes (values/templates/goldens/Dockerfile) zero-delta. Same record as
  §2/INFO-F1 of the final review above; main's own new tests (tp2 lane,
  vllm-red class) are base-side, not self-authored here.
- `.opencode/opencode.jsonc`: **104/0 add-only** (§R3).
- Delta file census: 50 files, all mapping to chunk scopes, routed test-lane
  carries, the C05 rulesync/mirror pair, or coord-owned ticket records —
  nothing out of scope.

## R7. Findings (none blocking)

- **NIT-D1 (ledger typo)** — TEST_SPEC AM-15 line "(2) … REDDENENS
  CHARTS-DRIFT" should read `REDDENS`. Prose-only, test-lane owned; ride the
  next test carry.
- **NIT-D2 (STATE wording)** — `deployment.era_repins` still reads "AM-15 in
  flight" while the same ledger commit `3373ca894` records AM-15 as landed at
  `1e67e3e05`. Coord-owned bookkeeping; align at close-out.

## R8. Verdict

**APPROVED.** The 34-commit replay is proven byte-identical to the approved
set (full range-diff, not a spot-check), and the three owner-ruled
Deployment-stage delta commits honor every standing ruling — #213's lane
mirrored at its catalog truth, the MCP client entry docs- and idiom-clean and
add-only, and the AM-15 re-pins carrying re-proven teeth with honest dating.
The full battery is green at HEAD with the two ruled main-side exclusions.
Coord may proceed to the owner-confirmed force-push of the ticket branch;
PR #218 becomes mergeable. Push/merge remain owner-gated and are NOT executed
here.

---

## Reopen re-review (MCP + Postgres groundwork) — 2026-12-10

Confined re-review (round 3 overall), fresh reviewer session, scope EXACTLY the
three-commit delta `62d960cb0..250931b45` (89ae5dd4f MCP surface + 2dcbd77a1
Postgres PREP + 250931b45 AM-16 tests) under the governing ruling D31. All
commands re-run by this reviewer at HEAD `250931b45` (`PATH=$HOME/.local/bin`
law, `CHUNK_BASE=c31bcd99b`, the 2 ruled KNOWN-EXCLUDED main-side
llama-swap reds).

### RR1. D31(a) — MCP Gateway surface (89ae5dd4f)

- **Seed set = the owner ruling, exactly.** Rendered top-level `mcp_servers`
  map: the six underscored names (`dev_playwright`, `dev_renovate`,
  `dev_searxng`, `dev_boards`, `home_wuulf_budget`, `home_wuulf_budget_admin`)
  with urls verbatim against AGENTS.md's own ingress records
  (`mcp.dev.scifi.farm/<name>/mcp`; `mcp.home-lab.spencerslab.com/wuulf-budget{,-admin}/mcp`),
  each `transport: http`, `auth_type: none`. No seventh entry, no foreign key
  (own parse of the canonical render, both release names).
- **with-gate truly closed on empty.** Own probes: `--set mcpServers=null`
  renders ZERO `mcp_servers` occurrences (no key at all — the gate); shipped
  values render the key once. The `mcpServers: {}` `-f` form cannot empty the
  map (helm merges maps recursively — the documented repo gotcha), so the null
  form is the only reachable emptying path and the suite tests exactly that.
  `deepCopy` is the house idiom (4+ sibling templates; helm v3.16.4).
- **Golden matches render.** Re-capture confined to the 6-server block,
  toYaml-sorted; `test_config_golden` + the surface suite green on this tree
  (39/39).
- **D25/D26 surfaces untouched.** `values.yaml` delta = exactly three additive
  hunks (`@@ -14,0 +15,13`, `@@ -16,0 +30,44`, `@@ -669,0 +727,19`); the
  config/budgets/metrics sections carry zero modified lines. Dashboards 5 ok +
  catalog all-PASS re-confirm.
- **Zero new ingress objects; path passthrough holds.** Own gpu-umbrella
  render: Ingress census unchanged (19, all pre-C03 names); `ai-router-ingress`
  (public) and `ai-router-gpu-ingress` (clusterBase) both `path: '/'`,
  `pathType: Prefix`, backend `gpu-ai-router:4000` — `/mcp` rides them; the
  clusterBase leg keeps the ServerTransport annotation. services/** carries
  zero bytes in the delta.

### RR2. D31(b) — Postgres groundwork (2dcbd77a1)

- **Sextet in the pre-mint posture**: 3 chart `OVERRIDE_VIA_CUSTOM_VALUES`
  placeholders (`litellm`, `litellm_salt_key`, `litellm_database_url`) ↔ 3
  commented custom-values sentinels; AM-16 asserts present-COMMENTED and
  ABSENT-uncommented both ways; trio c4 green on the widened sextet.
- **Helm-comment gating is the right layer.** Canonical render: ExternalSecret
  `litellm` data = `[LITELLM_MASTER_KEY]` only; container env = the shipped
  four; no unresolved placeholder can leak because bodies ride `{{- /* */ -}}`
  (YAML-# would have rendered the templated `remoteRef.key` strings — the
  shipped comment states exactly this and it is true). Commented env package
  lines sit in values data (not templated) — correct second layer.
- **`store_model_in_db` STAYS false** — source, golden, and render all false;
  AM-16 pins it; D2 stands.
- **The two load-bearing laws RE-VERIFIED by this reviewer at the pinned tag
  v1.113.0 (own source fetches, not dig-trust):**
  1. NO-HYPHEN: `mcp_server/utils.py:68` defaults `MCP_TOOL_PREFIX_SEPARATOR`
     to `"-"`; `validate_mcp_server_name` at `:549-568` raises on any name
     containing it; `mcp_server_manager.py:614-622` runs it over EVERY config
     key inside `load_servers_from_config` before bodies are read — a hyphen
     seed aborts the whole config load at boot. Names are underscored by law.
     (Docs parity: `docs.litellm.ai/docs/mcp_deployment` — "the proxy rejects
     `mcp_servers` keys like `internal-db` at startup".)
  2. DATABASE_URL-BOOT: `proxy_server.py:1905-1915` — `# check if DATABASE_URL
     in environment - load from there` feeds `setup_prisma_client` straight off
     the env secret with NO `store_model_in_db` gate in the path. The
     permanently-commented DSN leg is load-bearing, not belt-and-braces.
  Also confirmed: `:7626` map loader unconditional (cited dig line);
  `transport: http` / `auth_type: none` are valid literal members
  (`types/mcp.py:63,85-99`) so the seeds validate; salt law docs sentence
  ("never change it once models exist") is quoted VERBATIM in values.yaml
  (docs.litellm.ai/docs/proxy/model_management fetched by this reviewer).

### RR3. AM-16 (250931b45)

- `test_mcp_surface.py` per its spec: 2 tests, pytest 37→**39** green ×own run;
  the three falsifier plants (hyphen rename, dropped seed, planted `api_key`)
  all provably redden the in-memory grader in-test (assert-any); empty-override
  leg via `rendered_config(extra_sets=("mcpServers=null",))`; ES + env equality
  legs and the sextet legs as specced. All helpers pre-existing in
  `airouter_testlib` (no testlib drift).
- Contract item 13 grew to the D31 MINT PACKAGE: (a) top-level twin, (b)
  per-app twin, (c) the two Helm-comment marker deletions — six legs;
  `database_url` lines stay commented until T2 with the source law cited;
  verify-greps updated (`-A3`, `^  litellm`); header comment + offline skip
  note synced (four-places discipline). Numbering 1–15 intact, RUN ORDER
  paragraph unchanged, checklist md5-identical ×2 runs.
- TEST_SPEC: AM-16 entry lands with accurate bars (all re-measured by this
  reviewer) and NIT-D1 `REDDENENS`→`REDDENS` fixed.

### RR4. Full battery at HEAD (all re-run here)

| leg | result |
|---|---|
| `helm lint` / `helm template` (both release names) | 0 failed / pass / pass |
| sentinel sweep | ok (zero leaks) |
| `pytest charts/ai-router/tests -q` | **39 passed** |
| `tests/services/ai-router-trio.sh` | **PASS 7 ok** (sextet accepted at c4) |
| `tests/services/ai-router-contract.sh` (+`checklist` ×2) | **PASS 5 ok**; 15 items byte-stable |
| `tests/services/litellm-dashboards.sh` | **PASS 5 ok** |
| `tests/litellm-catalog/surface.sh --keep-going` | **MATRIX c1..c5 ALL PASS (9 ok)** |
| `tests/cf179-router-doctrine/surface.sh` | **PASS 5 ok** (loops digests frozen) |
| `tests/pipeline-models/surface.sh` / `M8 M9` | **9 ok / 2 ok** |
| cf178 model-routes / loops / reconcile | **12 / 6 / 15 ok** |
| `CHUNK_BASE=c31bcd99b tests/cf178-hop/surface.sh` | **PASS 16 ok** |
| `CHUNK_BASE=c31bcd99b tests/agent-board-coord/agents-md.sh` | **PASS 14 ok** |
| `tests/cf140-drift` / `tests/card-reconcile` | **5 / 6 pass** |
| `tests/services/llama-cutover.sh` | **PASS 5 ok** |
| `pytest charts/llama-swap/tests -q` | 528 passed, **2 failed = ruled KNOWN-EXCLUDED**, 9 skipped |
| `npx rulesync generate --check` | up to date |
| `npx aislop ci --changes` | **score 100, 0 errors / 0 warnings / 0 fixable** (171 files) |

### RR5. Protected surfaces, whole delta

Delta file census: exactly 8 files — `charts/ai-router/` ×5 (values, 2
templates, golden+TEST_SPEC+new test), `custom-values/gpu/prod-values.yaml`,
`tests/services/ai-router-contract.sh`. `.opencode/opencode.jsonc`: **zero
bytes changed since 68e21fe44**; `.agents/loops/**`: zero; `charts/llama-swap/**`:
zero self-authored; `services/**`: zero. The jsonc client entry from D29c now
has the server side D31 promised, with no consumer-surface churn.

### RR6. Findings

None. No blockers, no majors, no minors. (Two adjudicated non-findings on
record: the empty-`-f`-map form is unreachable by helm merge semantics, so the
null-form test is the complete gate test; the mint-package prose "immutable the
moment the first DB key lands" is conservative relative to the docs' literal
"once models exist", with the verbatim docs quote shipped beside it — same
owner action either way.)

### RR7. Verdict

**APPROVED.** The three-commit delta implements D31 exactly: the MCP surface is
the owner-seeded six on a proven boot-law-safe, leak-law-safe, gate-closed
merge; the Postgres groundwork stages the immutable-salt mint package while
rendering nothing and keeping Git config authority; AM-16 lands per spec with
re-proven teeth. The full battery is green at `250931b45` with the two ruled
main-side exclusions, and every protected surface is byte-untouched.
Coord may close the bookkeeping and hand the owner the final pinned-lease
force-push command at the NEW tip `250931b45` (D32: force-push owner-only).
Reviewer's `ls-remote` read at review time: the remote branch still sits at
the PRE-REBASE ledger tip `8e824dda8` — no push of the rebased line has ever
happened — so the pinned-lease shape is
`git push --force-with-lease=cf-179-feat-implement-litellm:8e824dda8 origin cf-179-feat-implement-litellm`
(coord re-verifies `ls-remote` at handoff; if the remote moved, the expected
value rides the new read; agent lanes verify post-push with ls-remote + PR
read-back, never push force).

---

## Owner-review round review (D33) — round 4, confined re-review

2026-12-10 · reviewer (fresh session, no history) · scope: EXACTLY the delta
`1dd217765..981e61b67` (9 commits: 0c9e94a24 rename, 7e653e558 plain-# comments,
b4ae8634b app-template 5.4.0, e754038fe dashboard file, 9d4062df4 AM-17 test
sweep, 93d7abf12 runbook mirror, 90f02af59 rulesync prose, 4f1eda42d item-15a
cite, 981e61b67 bookkeeping). Prior approvals stand for everything through
1dd217765. Verdict scope: the delta against the owner's five verbatim intents.

### OV1. Rename correctness (A) — PASS

- `charts/litellm/Chart.yaml` name: litellm; `app-template.global` carries
  `nameOverride: litellm`, the `fullnameOverride: gpu-ai-router` pin dropped.
  My own renders: bare `helm template litellm charts/litellm` => Service +
  Deployment `litellm` (the owner's "default service name litellm", verified on
  bytes, not trusted); release `gpu-litellm` (the appset concatenation, trio c2
  independently proves the base appset renders the gpu-litellm element) =>
  Service `gpu-litellm`. The umbrella render carries the same seat naming at
  both ingress docs.
- PUBLIC identity intact in my own umbrella render of `services/gpu/prod`:
  `ai-router-ingress` (host `ai-router.spencerslab.com`, from
  `serviceName: ai-router`) and `ai-router-gpu-ingress` (host
  `ai-router.gpu.spencerslab.com`, from the clusterBase key `ai-router`) both
  route to backend `gpu-litellm:4000` — the host pair, block key and
  serviceName field are unchanged; only the backend `service:` follows the
  renamed seat (the llama precedent's shape: `serviceName: llama` +
  `service: gpu-llama-swap`). `services/proxy-local/prod/values.yaml` delta
  ZERO (byte-count 0 on the whole services/proxy-local path).
- ConfigMap object `litellm-config`: template static name, persistence
  `name: litellm-config` + advancedMounts `litellm/main` -> `/app/config`
  dir-mount — render shows the volume referencing exactly `litellm-config`
  (mount pair consistent, no subPath, gotcha-2 law intact).
- Golden byte-identical: `git diff -M` reports the golden a 100%-similarity
  rename; md5 equal at both ends (4b860cfe…); current sha256 opens 33d221c6 as
  claimed. The FULL rendered ConfigMap `data` at HEAD equals the pre-rename
  render's data byte-for-byte (python-extracted, True) — the config surface
  moved zero bytes through rename+comments+5.4.0 (check F's rendered-config
  clause closed here too).
- custom-values: delta is comment prose only; the three commented sentinel lines
  (`#litellm:`, `#litellm_salt_key:`, `#litellm_database_url:`) unchanged; the
  chart-side sentinel pair survives (values.yaml:30-31). Checklist item 13
  still prints the full pre-mint truth: D24 both homes (top-level twin + the
  per-app `litellm:` lane now key-renamed), D27 (only top-level sentinels ship
  pre-mint), D31 one-package + immutable-salt law, and the DATABASE_URL
  dead-DSN boot law — re-read on the actual printout.

### OV2. Comment sweep (B) — PASS

- NOTES.txt + configmap-litellm.yaml + secret-litellm.yaml header/mid-body
  comments now render as `#` text in the manifests (31 comment lines in the
  release render; the configmap carries the mcp_servers WHY inside data scope).
- Sentinel sweep CLEAN in BOTH release shapes (`OVERRIDE_(VIA|NEEDED)` => 0
  hits, both litellm and gpu-litellm renders). The ONE sanctioned Helm-comment
  exception is the parked T2 salt/DSN block — correct call: its
  `{{ index .Values "bitwardenIds" "litellm_salt_key" }}` lines would render
  the unresolved sentinel into `#` text and break the AC2 leak law; the in-file
  comment carries the reason and the uncomment recipe (delete the two marker
  lines).
- ES `spec.data` renders EXACTLY ONE structural entry (LITELLM_MASTER_KEY);
  the salt/DSN block emits pure comments, zero list entries. No `sk-`/`hvs.`
  shapes anywhere in either render.

### OV3. app-template 5.4.0 (C) — PASS

- Chart.lock coherent (dependency 5.4.0 == lock 5.4.0, `helm dependency list`
  STATUS ok, tgz present). Live `helm search repo bjw-s/app-template --versions`
  at review time: head is 5.4.0 — the owner's "newest" intent holds.
- rollingUpdate: upstream `maxSurge: 1` / `maxUnavailable: 0` (unquoted) render
  a Deployment strategy EQUAL by parsed value to the legacy shorthand render at
  1dd217765 (python-compare: True). FRICTION-21 quoted-0 workaround retired
  with its WHY comments rewritten truthfully (hasKey gate, not Go truthiness).
- No hand version bump: `version: 2026.12.1` ledger stamp untouched; only the
  dependency line + lock moved (hard rule honored). The base appset's
  `baseChartVersion`/`appName` renovate pair sits in appset.yaml, which is not
  in the delta file list at all — untouched-intact.
- Render delta 5.0.1 -> 5.4.0 is exactly what b4ae8634b claims: the
  `helm.sh/chart: app-template-5.4.0` label plus renames; pod template
  otherwise identical modulo the renames (diffed).

### OV4. Dashboard file-based (D) — PASS

- `services/monitoring/prod/dashboards/litellm.json` parses; 17 panels; uid
  `litellm-alias-front`, title `LiteLLM — Alias Front`; parsed-identical to the
  old inline `grafana.dashboards.inference.litellm.json` at 1dd217765
  (python `old == new`: True — the move carried zero content change).
- Umbrella ConfigMap template renders `data['litellm.json']` == the file bytes
  EXACTLY (length 25442, `rendered == file`: True). Provider `litellm` added
  (folder Inference — same folder as the `inference` provider, options.path
  `/var/lib/grafana/dashboards/litellm`) + `grafana.dashboardsConfigMaps.litellm:
  grafana-dashboards-litellm` — the grafana chart's mount path contract holds.
- radiance + radiance-fleet entries byte-identical across the delta; the
  whole minus-litellm dashboards map identical (python structural compare:
  True). dashboards suite c3 fingerprint arms independently agree. Download
  script arms clean: dashboards suite 5 ok x-run with the file delivery (c2
  whitelist grading unchanged, c5 dead-panel arm green).

### OV5. Battery at HEAD (E) — PASS (all legs re-run by me)

pytest charts/litellm/tests 39 passed · trio 7 ok · catalog --keep-going
MATRIX c1-c5 all PASS (9 ok) · dashboards 5 ok · contract static 5 ok x2 +
checklist 15 items byte-stable x2 (cmp equal; RUN ORDER + both exceptions
printed; 15a cite :116 verified in-file = the seat's namespace line) ·
llama-cutover 5 ok · doctrine 5 ok · pipeline-models 9 ok (M8/M9 included) ·
cf178 model-routes 12 / loops 6 / reconcile 15 / hop 16 ok (CHUNK_BASE=c31bcd99b) ·
cf140-drift 5 · card-reconcile 6 · agents-md 14 ok · helm lint+template:
charts/litellm (both release shapes), gpu umbrella, monitoring umbrella,
proxy-local umbrella, charts/llama-swap all pass · llama-swap pytest 528
passed / 2 failed (the RULED pre-existing main-side `.github_old`
vllm_disable_contract pair, STATE-pre_existing_main_reds) / 9 skipped ·
rulesync generate --check clean · aislop ci --changes 0 errors / 0 warnings /
0 fixable (171 files).

### OV6. Protected surfaces (F) — PASS

`git diff 1dd217765..981e61b67` on `.agents/loops/**`, `.opencode/opencode.jsonc`,
`services/proxy-local/**`: 0 bytes each. Route aliases/budgets/D25-D26 metrics
blocks: zero hunks (values.yaml full rename-aware diff reviewed line by line —
rename, nameOverride, rollingUpdate, and comment lines ONLY; rendered config
byte-identical, OV1). apiKey/master-key posture: ZERO functional changes —
every `GPU_AI_API_KEY|api_key|master_key` delta line in the range is rename
prose, a comment-form conversion, a test-ledger row, or STATE bookkeeping; the
ES data entry, the env leg, and the commented salt/DSN legs are byte-untouched
(D8 stands, owner decision pending — exactly as ruled).

### OV7. Findings

NIT-R4-1: the plan file's Commands section still names `charts/ai-router`
paths (frozen plan of record; D33 + AM-17 + TEST_SPEC + runbook carry the live
paths). Non-blocking, history-owned; T1-era plan refresh may absorb it.
NIT-R4-2: suite filenames (`ai-router-trio.sh`, `airouter_testlib.py`) now
name the PUBLIC host era rather than the chart — explicitly ruled in D33/AM-17
("the trio's subject is the ai-router HOST"), recorded here so a future reader
sees it is deliberate, not drift.

### OV8. Verdict

**APPROVED.** The delta implements all five owner verbatim intents on verified
bytes: chart+default service litellm with the seat gpu-litellm and the public
ai-router ingress trio (host/key/serviceName/proxy-local) unchanged; plain-#
comments with the single justified Helm-comment exception (leak law proven
clean in both shapes); app-template 5.4.0 live-head with a value-identical
rollingUpdate and no ledger touch; dashboard as repo file + umbrella
ConfigMap + Inference provider with parsed-identical content and untouched
radiance pairs; apiKey/master-key posture deliberately frozen. Full battery
green at `981e61b67`; protected surfaces zero.
Coord may re-issue the owner force-push hand-off with final tip `981e61b67`.
Reviewer ls-remote read at review time: remote branch still `8e824dda8` — the
pinned lease holds: `git push --force-with-lease=cf-179-feat-implement-litellm:8e824dda8 origin cf-179-feat-implement-litellm`
(coord re-verifies ls-remote at handoff; force-push stays owner-executed).

---

## Mint-package review (D34/D35) — round 5, confined re-review

2026-12-10 · reviewer (fresh session, no history) · scope EXACTLY the delta
`981e61b67..eb1912d8b` (8 commits: 0f82858b2 store/property flip, 43331c781
AM-18, 50d3432d3 runbook mirror, 68043c71e MINT LANDED, d36eeb563 runbook
post-mint, 209e51b4b AM-19, eb1912d8b bookkeeping; the range additionally
carries f27436aca — the round-4 close ledger, prose + STATE only, reviewed as
bookkeeping). Prior approvals cover everything through 981e61b67. Owner
intent under test, verbatim: “api_key and salt_key should both be the password
value from 2 separate bitwarden secrets”. Governing rulings: D34 + D35.

### MV1. Store mechanics — PASS (proved at the store-CRD level, not trusted)

- `charts/external-secrets-bitwarden/templates/bitwarden-secret-store.yaml`:
  the `bitwarden-login` store maps `jsonPath: $.data.login.<property>` (:14) —
  `property: password` therefore resolves the login item's built-in password;
  the `bitwarden-fields` store filters `$.data.fields[?@.name==...]` (:38) and
  CANNOT read a login password. The shipped header's store law (:7-12) is true
  against these bytes, and the entry shape matches the searxng precedent
  (`secret-searxng.yaml:145-156`: bitwarden-login + property password) 1:1.
- `secret-litellm.yaml` HEAD read in full: master AND salt entries both
  `storeRef: bitwarden-login` + `property: password` + distinct item-id keys;
  the parked DSN entry flipped to the same class (one future item at T2, D34);
  exactly one Helm-comment pair remains (`{{- /*` :62 / `*/ -}}` :74) enclosing
  ONLY the DSN body — the salt is live outside it, leak-law reasoning intact.
- SEAT render (`helm template gpu-litellm charts/litellm -f
  custom-values/gpu/prod-values.yaml`): ES data = exactly TWO entries, keys
  `50d14f95-d25b-4c39-920a-b51c01622685` (master) and
  `dcfb0bee-d566-4c32-b7c3-b51c01625b73` (salt) — DISTINCT, both `password`;
  zero `OVERRIDE_` hits; the only DATABASE_URL strings in the whole render are
  two YAML `#` comment lines (:730/:744) — no live ES or env DSN leg.
  Container env = the shipped five with both secretKeyRefs;
  `store_model_in_db: false`.
- Default chart render keeps the placeholder posture (master+salt entries with
  sentinel keys, DSN absent) — consistent with CANONICAL_SETS handling: the
  test render sets both test UUIDs so the sentinel-free-render law holds.

### MV2. Delivery legs — PASS (end-to-end render proof through BOTH layers)

- Top-level home: `custom-values/gpu/prod-values.yaml` — `litellm:` +
  `litellm_salt_key:` UNCOMMENTED with the two UUIDs; `#litellm_database_url`
  still commented. Per-app home: `services/gpu/prod/values.yaml:466-469`
  `litellm.bitwardenIds` twin — byte-identical pair, DSN leg absent. 1:1
  confirmed by my own yaml-parse comparison AND by AM-19's twin leg.
- Merge path proven by my own two-layer render: umbrella values → `gpu-appset`
  element values JSON (`appset.yaml:36` toJson of full Values) → `charts/base`
  re-render → `charts-appset` element `appName: litellm` carries
  `values.bitwardenIds` = the two UUIDs (each UUID appears exactly once in the
  charts-appset render; DSN key False). The merge mechanics is
  `charts/base/templates/appset-charts.yaml:36`
  (`values: {{ merge $extraValues (index $.Values $appName) | toJson }}`) —
  the C03-verified per-app lane.
- Secret sweep: `git diff 981e61b67..eb1912d8b` added-lines scanned for
  `sk-…`/`hvs.…`/≥32-contiguous-hex/JWT shapes — ZERO hits. The only values
  added are the two hyphenated item UUIDs (ids, sanctioned). The runbook cites
  no ids at all.

### MV3. Parked legs + frozen surfaces — PASS

Salt env UNPARKED (values.yaml env leg live, rendered in the pod).
DATABASE_URL parked at ALL homes: chart env `# DATABASE_URL:` line, ES body
Helm-commented, custom-values sentinel commented, twin block silent.
`store_model_in_db` false in source + render. Golden: ZERO delta bytes across
the whole range, `bitwardenIds` not in the config golden. `charts/litellm/values.yaml`
delta = exactly two hunks (bitwardenIds header :10, env block :730) — zero
added/removed lines matching alias/route/lane/model_list/budget/fallback;
route/budget/metric config surfaces untouched.

### MV4. Test quality — PASS (teeth re-proved independently)

- AM-18/AM-19 re-scopes are owner-ruling-driven (D34), not loosenings: AC5 and
  taskb now grade STRICTER shapes (two-entry exact-order census, per-leg
  key+property, env-five exact set). CANONICAL_SETS salt addition is honest —
  the AC2 law (sentinel-free render) is unchanged; the render INPUT was
  completed post-mint, with the reason recorded in-file.
- My own plants against the shipped bytes (verbatim grader replication):
  re-commented salt → reddens; placeholder value → reddens; uncommented DSN
  (custom-values line AND chart env leg) → reddens; twin-side UUID drift →
  reddens; real bytes → pass. In-test self-proofs included in pytest 39/39.
- All six re-derived cites verified at HEAD: values.yaml :29-34 (DSN boot law),
  :46-49 (hyphen law), :144-152 (deployment_metrics), :668 (nameOverride);
  gpu seat :116 unmoved.
- Checklist: 15 items, byte-stable ×2 (cmp), RUN ORDER paragraph intact, item
  13 STATUS line dated 2026-12-10 LANDED→verify-not-instruct with the
  redo-path tense fixed; generation law present verbatim (sk- + ≥32 hex via
  `openssl rand -hex 24`; salt `rand -hex 32`; opaque; `[0-9a-f]`).
- Runbook mirrors (50d3432d3 + d36eeb563): D34 truth + generation law + the
  T2 third-item note; dated LANDED adds; procedure kept as redo path.

### MV5. Full battery at HEAD eb1912d8b (all re-run by me; PATH + CHUNK_BASE=c31bcd99b)

pytest charts/litellm/tests **39 passed** · helm lint + template both release
shapes + sentinel sweep clean · trio **7 ok** · contract static **5 ok** +
checklist 15 items byte-stable ×2 · dashboards **5 ok** · catalog
--keep-going **9 ok (MATRIX c1-c5 ALL PASS)** · doctrine **5 ok** ·
pipeline-models **9 ok** (M8/M9 included) · cf178 model-routes **12** /
loops **6** / reconcile **15** · hop **16 ok** · agents-md **14 ok** ·
cf140-drift **5** · card-reconcile **6** · llama-cutover **5 ok** ·
umbrella renders gpu/monitoring/proxy-local + charts/llama-swap pass ·
llama-swap pytest **528 passed / 2 failed = the RULED pre-existing main-side
`.github_old` pair / 9 skipped** · `rulesync generate --check` up to date ·
`aislop ci --changes` **score 100, 0 errors / 0 warnings / 0 fixable**
(171 files).

### MV6. Protected surfaces, whole delta — PASS

Zero diff-lines at: `.agents/loops/**`, `.opencode/opencode.jsonc`,
`charts/litellm/tests/golden/**`, `services/proxy-local/**`,
`charts/llama-swap/**`, `.rulesync/**`, `services/monitoring/**`. Delta file
census (13): chart ×4 (template, values, TEST_SPEC, testlib+2 test files),
custom-values, gpu seat values, contract.sh, runbook, ticket
DECISIONS/STATE/FINAL-REVIEW. Bookkeeping commits (f27436aca, eb1912d8b) carry
ledger prose only.

### MV7. Findings

MINOR-R5-1 (`charts/litellm/tests/test_mcp_surface.py` leg_grades): a plant
pasting the SAME UUID into both keys passes the grader (my own replication —
UUID-shape + twin legs are value-blind to distinctness). The owner intent says
TWO SEPARATE secrets; a twin paste would render master==salt (functionally
weak, boot-legal) with every offline arm green. Shipped bytes are distinct
(reviewer-proved at the seat render), so nothing blocks — the next test carry
should add one pure line: `top_ids["litellm"] != top_ids["litellm_salt_key"]`.
NIT-R5-2 (`test_render.py:147-152`): with both entries now bitwarden-login AND
CANONICAL_SETS giving both the same test-uuid, the `next(store==login)`
selector no longer discriminates the master entry; the ordered
`secret_keys == [MASTER, SALT]` census in test_taskb carries the pin, so no
real gap — select `secretKey == "LITELLM_MASTER_KEY"` explicitly when next to
that file.

### MV8. Verdict

**APPROVED.** The delta implements the owner's verbatim intent and D34/D35
exactly: each LiteLLM secret is its OWN Bitwarden LOGIN item read via
`$.data.login.password` (store-CRD-proved, searxng precedent), the two minted
UUIDs are delivered 1:1 at both D24 homes and reach the release through the
proven two-layer merge, the salt ships WITH the key per the immutability law,
the DSN stays parked everywhere per the boot law, and the test lanes were
re-pinned to the post-mint truth with independently re-proved teeth. Full
battery green at `eb1912d8b` with the two ruled main-side exclusions; every
protected surface byte-untouched.
Coord may close the card (third final) and re-issue the owner force-push
hand-off at final tip `eb1912d8b`. Reviewer ls-remote read at review time:
remote branch still `8e824dda8` — the pinned lease holds:
`git push --force-with-lease=cf-179-feat-implement-litellm:8e824dda8 origin cf-179-feat-implement-litellm`
(coord re-verifies ls-remote at handoff; force-push stays owner-executed, D32).

## Live boot-crash hotfix (D36) — round 6, confined re-review

2026-12-11T00:55Z (workspace clock 2026-12-10T17:55-07:00) · reviewer (fresh session, no
history) · scope EXACTLY the delta `6a5a1b5b6..d11834b4c` (4 commits: `d53796408` the
values+golden key move, `b4948bbff` the runbook D36 mirrors, `bcfe595b4` AM-20 test lane,
`d11834b4c` bookkeeping). Prior approvals cover everything through the squash-merged #218
on `main`. Governing ruling: **D36** (read before acting). Stake under test: the deployed
pod must clear v1.113.0's `load_config` router_settings validator on the next sync.

### H1. v1.113.0 source truth — independently re-pulled, every implementer cite re-derived

Fresh `raw.githubusercontent.com/BerriAI/litellm/v1.113.0` fetches (not the implementer's
citations): `proxy/proxy_server.py` (23,858 lines), `router_api.py` (2,004), `constants.py`,
`types/mcp.py`, `proxy/mcp_server/mcp_server_manager.py`, `proxy/mcp_server/utils.py`,
`integrations/prometheus.py`, `integrations/prometheus_metrics_endpoint.py`, `_logging.py`,
`litellm/__init__.py`. The deployed container's image is `ghcr.io/berriai/litellm:v1.113.0`
(read from the live pod spec) and the live traceback frame is `proxy_server.py, line 7533,
in load_config` — the fetched tag's `raise ValueError(` sits at exactly :7533, so the audited
source == the running bytes.

- **RAISE branch covers EXACTLY two keys**: `elif k in {"health_check_interval",
  "health_check_concurrency"}: raise ValueError("'<k>' is NOT a valid router_settings
  parameter…")` — :7532-7535. No other key can abort boot.
- **Warn-and-drop fallback**: the terminal `else` at :7536-7539 logs `"Key '%s' is not a valid
  argument for Router.__init__(). Ignoring this key."` — the live crash-looping pod printed it
  for `background_health_checks` (Loki `logger: proxy_server.py:7537`, WARNING), which is the
  silent-loss class D36 names.
- **Grading set**: `available_args = [x for x in router_init_args() if x not in
  ROUTER_SETTINGS_MANAGED_OUTSIDE_CONFIG]` (:7521); `router_init_args()` returns
  `ROUTER_INIT_ARGS` (`router_api.py:299-301`), the tuple at **`router_api.py:231-296` = 64
  names**; `ROUTER_SETTINGS_MANAGED_OUTSIDE_CONFIG` (`constants.py:93-105`) removes 9
  (`model_list`, `search_tools`, `assistants_config`, `router_general_settings`,
  `ignore_invalid_deployments`, `fallback_access_check`, `fallback_budget_check`,
  `fallback_rate_limit_check`, `auto_router_capability_limit`) → **55 accepted keys**.
- **Every key still in `config.router_settings` is in that accepted set — 11/11, ZERO
  raise-class, ZERO warn-drop** (my own sim, `available_args` parsed straight out of the two
  fetched files, run against BOTH the golden and `helm template` output):
  `context_window_fallbacks, cooldown_time, enable_health_check_routing,
  enable_pre_call_checks, max_fallbacks, model_group_alias, num_retries, retry_after,
  routing_strategy, stream_timeout, timeout`. So the brief's MAJOR condition (an
  invalid-but-warn-dropped survivor, i.e. a second silent-loss like the health flag) is
  **not** triggered.
- **`enable_health_check_routing` IS a Router arg** — `router_api.py:284` — and stays in
  `router_settings`, where :7524-7531 hands it to `router_params` → the Router sees it. Valid.
- **The moved pair is read from `general_settings`**: `use_background_health_checks =
  general_settings.get("background_health_checks", False)` :7402, `health_check_interval =
  general_settings.get("health_check_interval", DEFAULT_HEALTH_CHECK_INTERVAL)` :7405, inside
  `if general_settings:` (:7211, my own enclosing-block walk) — a block our config enters
  (`master_key` present). `load_config` declares both as `global` (:6747-6775), so the
  writes reach module state; the loop gate `if use_background_health_checks:
  asyncio.create_task(_run_background_health_check())` sits at **:2130** (inside
  `_proxy_lifespan`, after the model index is built); the loop's own sanity gate is `if
  health_check_interval is None or not isinstance(…, int) or <= 0: return` (:4824), its
  receipt line `background_health_check_loop_started interval_seconds=%s …` is :4835-4843,
  and it sleeps on the interval at :5002. `DEFAULT_HEALTH_CHECK_INTERVAL = 300`
  (`constants.py:2099`) — the values comment's cite is exact.
- **No `general_settings` key validator exists at this pin**: the only "NOT a valid"/"is not
  a valid" strings in `proxy_server.py` are :7534 and :7538; `_GENERAL_SETTINGS_VIEW` is
  `TypeAdapter(Mapping[str, object])` (:3316), i.e. permissive. So moving the pair to
  `general_settings` cannot introduce a new raise class.
- **Boot legs that live `load_config` never reached** (the crash was at :7532, before them) —
  audited by me, all clean on our bytes: `Router.from_config` (:7540) with the 11 accepted
  params (`routing_strategy: simple-shuffle` is the declared default, `router.py:108`; every
  `context_window_fallbacks` source and target resolves to a real `model_name`/alias, and
  every `model_group_alias` target exists in `model_list` — own re-derivation), and the MCP
  gateway load (:7626-7636) → `_validate_config_server_names` rejects only
  `MCP_TOOL_PREFIX_SEPARATOR`, default `-` (`mcp_server/utils.py:68, :549-568`): all six
  names are underscored ✓; `transport: http` == `MCPTransport.http` (`types/mcp.py:27-30`) ✓;
  `auth_type: none` == `MCPAuth.none` (`:42`) ✓; the three `ValueError`s in the loader loop
  (`mcp_server_manager.py:2937/2951/2959`) are oauth2/`dcr_bridge`-only and unreachable for
  `auth_type: none` ✓.
- **D36's banked landmines verified true**: `store_model_in_db` is read ONLY from
  `general_settings` (:7313) and the `litellm_settings` copy falls through the generic
  `setattr(litellm, key, value)` (:7141) onto an attribute that exists nowhere in
  `litellm/__init__.py` and has no reader — dead ✓ (our value is `false`, so inert).
  `require_auth_for_metrics_endpoint` IS a `litellm` module attr (`__init__.py:178`, default
  `True`) but is read NOWHERE in `proxy_server.py`/`prometheus.py`/
  `prometheus_metrics_endpoint.py`, and `_mount_metrics_endpoint()` mounts `/metrics`
  unconditionally — `app.mount("/metrics", metrics_app)` + `"…/metrics (no authentication)"`
  at **prometheus.py:5435-5436** ✓ (our shipped `false` matches reality, so no false sense of
  auth).

### H2. Render truth — PASS

`helm dependency build` + `helm lint` (1 chart, 0 failed) + `helm template` in BOTH shapes
(bare `litellm` with test UUIDs; seat `gpu-litellm -f custom-values/gpu/prod-values.yaml`)
+ the `services/gpu|proxy-local|monitoring` umbrella renders: pass. Extracted ConfigMap
`config.yaml` from both renders and from `golden/config.yaml`:
- `general_settings == {background_health_checks: true (bool), health_check_interval: 300
  (INT — passes the loop's `isinstance(…, int)` gate), master_key}`;
- `router_settings` carries **none** of the pair (11 keys, list above);
- **golden == render** semantically (`yaml.safe_load` equality, TEST_SPEC §1 law);
- **everything else byte-intact** vs `6a5a1b5b6`: `model_list` (50 rows, per-alias
  `litellm_params.reasoning_effort` budgets included), `litellm_settings` (8 keys incl. the
  D25/D26 `prometheus_metrics_config` census), `mcp_servers` (6), and `router_settings`
  identical after removing the moved keys — `context_window_fallbacks` still 17 entries
  (7×262k→`lane-long-context` + the 524k ladder → `route:large-context`), 0 down-rungs;
- golden delta = **4 lines, the 2-key move ONLY** (2 added under `general_settings`, 2 removed
  under `router_settings`); sentinel sweep `ok` on both shapes.

### H3. AM-20 test quality — PASS on teeth, one false rationale (MINOR-R6-2)

My own plants against the shipped grader (`check_chain` imported, golden in, plants on
copies — the tree untouched): pair re-moved into `router_settings` → **4 findings**, naming
both the RAISE key and the warn-and-ignore key; routing flag moved into `general_settings` →
**2 findings** (absence + misplacement); flag deleted → reddens; flag `false` → reddens;
interval `0` → reddens; interval **string `"300"` → reddens** (`airouter_testlib.num` refuses
non-numeric, so the grader mirrors the loop's `isinstance(…, int)` gate — no silent-pass
shape). Shipped bytes grade clean. `test_fallback_chain.py` 8→10 functions, zero removals,
pytest 41/41 deterministic ×2.

**MINOR-R6-2** (`charts/litellm/tests/test_fallback_chain.py:52-53` comment block and the
:65-66 error string + the new docstring): the misplacement reason reads *"enable_health_check_routing
in general_settings — it IS a Router.__init__ arg; misplaced here the Router never sees it"*.
At v1.113.0 that is **false**: `:7409` reads `_enable_hc_routing =
general_settings.get("enable_health_check_routing", False)` and `:7439-7440` injects it into
`router_params`, so a `general_settings` seat DOES reach the Router (and `router_settings`
wins on a duplicate because the router-loop overwrites the pre-seeded key afterwards). The
pin itself is right — one seat per key, the Router arg lives in the Router block, and a split
seat is exactly the ambiguity that caused this crash class — but the stated mechanism teaches
the wrong thing. Fix (test lane, wording only): "…it IS a Router arg — it belongs in the
Router block; a `general_settings` seat double-seats it (`:7409`/`:7439` also honour it), and
the split seat is the D36 class in embryo."

### H4. Dashboards era re-pin — proven dated, #219-only, exact

Recomputed the c3 recipe (`grafana.dashboards` minus the `inference.litellm` entry, canonical
JSON, sha256) myself at five points: `0f544c77c^` → **b3425d3c7ed9e977…** (the old constant),
`0f544c77c` → **26b1d7f9b44ff012…** (the new constant), and `da6fa4e53` (#218 squash) /
`6a5a1b5b6` / HEAD → **26b1d7f9…**, unchanged. Providers through the minus-litellm wrapper:
**df365b2f… at all five** — `PRE_PROVIDERS_SHA` legitimately unmoved. Entry-level diff of
#219: exactly ONE entry, ONE field — `inference.radiance.url`
`…/raw/tag/v2.7.0/…` → `…/v2.9.0/…`; `radiance-fleet` identical. Direct proof the re-pin was
forced and confined: the checker with the OLD sha against HEAD's values exits 1 with
`PRE-DRIFT: …`, with the NEW sha exits 0. c3's tamper teeth (dashboards map, providers drift,
template annotation) all still redden inside the suite run; the fail line now carries
`$out`, verified to be the reason string.
**MINOR-R6-3**: three shipped prose sites call the moved URL *"the radiance-fleet dashboard
entry's raw URL"* (`tests/services/litellm-dashboards.sh:40-42` and the c3 header comment,
`charts/litellm/tests/TEST_SPEC.md` AM-20; the two commit messages repeat it). The entry that
moved is **`inference.radiance`** — `radiance-fleet` is the inline-`json:` entry and has no
URL at all. Dated provenance comments are the future reader's only map of a preservation
law; name the right entry.

### H5. Runbook / ledger mirrors — accurate except one owner-facing receipt (MINOR-R6-1)

`b4948bbff`'s §2 crash-class paragraph and the D36 T2 landmine paragraph re-derive TRUE
against the sources (H1). The D36 `git rev-list --count d1c9535ad --not 6a5a1b5b6` = **62**,
so "the 62-commit branch history" is exact.

**MINOR-R6-1** (`§2` add, `.agents/notes/2026-12-10-cf-179-ai-router-transition-contract.md:127-135`,
mirrored in DECISIONS D36's verification clause): *"Post-deploy verification therefore GAINS a
Loki line: the background health-check loop must log its start with `interval_seconds=300`
(`background_health_check_loop_started`) — absence means the old silent-drop class is back."*
That receipt is **unattainable at the shipped log posture**, so its "absence = regression"
clause would send the owner chasing a phantom (or reverting a working hotfix) —
`background_health_check_loop_started` (:4835) and `background_health_check_config` (:7412)
are `verbose_proxy_logger.info` records, the `LiteLLM Proxy` logger gets NO level at import
(`_logging.py:1052-1067`; only `_set_debug`/`LITELLM_LOG` raise it, `:1232-1233`, `:1314-1316`),
so the effective level is WARNING, and the reason the boot model lines DO appear is that
`print_startup_message` bypasses the level entirely (`_logging.py:1097-1118` builds the record
and calls `handler.handle()` directly). Live confirmation: the fixed pod's env is
`LITELLM_LOCAL_MODEL_COST_MAP, LITELLM_MASTER_KEY, LITELLM_SALT_KEY, NO_DOCS, NO_OPENAPI`
(no `LITELLM_LOG`), Loki shows 40 `LiteLLM Proxy` INFO records from the boot (all
`print_startup_message`) and **zero** `background_health_check*` rows, while every pre-fix boot
printed the :7537 WARNING. Suggested replacement (docs lane, coord-owned): make the PRIMARY
receipt the *negative* one — `{app_kubernetes_io_name="litellm"} |~ "is not a valid argument
for Router.__init__"` and `|~ "NOT a valid router_settings"` must return **zero rows** after
the sync (I proved that discriminator live: 5 WARNING rows before, 0 after) — keep
`background_health_check_loop_started interval_seconds=300` as a SECONDARY that requires a
temporary `LITELLM_LOG: INFO` (then the config line at :7412 shows the same truth), and cite
the item-15 `/metrics` census as the third leg.

### H6. Full battery at HEAD `d11834b4c` (all re-run by me; PATH law; CHUNK_BASE=6a5a1b5b6)

pytest charts/litellm/tests **41 passed** ×2 deterministic · helm lint + both release shapes +
both umbrella seats + sentinel sweep **ok** · trio **7 ok** · contract static **5 ok** +
checklist **15 items byte-stable ×2** (`cmp`, RUN ORDER paragraph present; the checklist names
neither moved key — AM-20's "no text move" claim verified) · dashboards **5 ok** · catalog
`--keep-going` **9 ok, MATRIX c1-c5 ALL PASS** · doctrine **5 ok** · pipeline-models **9 ok**
(M1-M9) · cf178 model-routes **12** / loops **6** / reconcile **15** / hop **16 ok** at
`CHUNK_BASE=6a5a1b5b6` (H6 byte-unchanged-vs-base leg reads the new base) · agents-md **14 ok**
at the same base · cf140-drift **5** · card-reconcile **6** · llama-cutover **5 ok** ·
umbrella lint+template `services/gpu/prod`, `services/proxy-local/prod`,
`services/monitoring/prod` **pass** · llama-swap pytest **528 passed / 2 failed (the RULED
pre-existing main-side `.github_old` vllm_disable_contract pair, D29) / 9 skipped** ·
`npx rulesync generate --check` **up to date** · `npx aislop ci --changes` **score 100
Healthy, 0 errors / 0 warnings / 0 fixable, 171 files**. Determinism note (FRICTION law):
without `PATH=$HOME/.local/bin` the helm-guarded modules mass-SKIP (I reproduced 10 skipped →
10 passed) — every count above is the PATH-law run.

### H7. Protected surfaces — PASS

Delta file census is exactly the 8 declared files (`values.yaml`, `golden/config.yaml`,
`test_fallback_chain.py`, `TEST_SPEC.md`, `litellm-dashboards.sh`, the runbook note, ticket
DECISIONS, ticket STATE). Zero delta lines in `.agents/loops/**`, `.opencode/opencode.jsonc`,
`.rulesync/**`, `services/**`, `custom-values/**`, `charts/llama-swap/**`, `charts/radiance/**`,
every other `charts/litellm/tests/*` file, or any other suite. `charts/litellm/values.yaml`
delta = two hunks (`@@ -106 config.general_settings`, `@@ -244 config.router_settings`), both
inside `config:`; no alias/model_list/budget/metric/env/ES line touched. No secret-shaped value
anywhere in the delta.

### H8. Live read-back during review (INFO — the stake, discharged)

`git ls-remote` + `git fetch origin main` while I reviewed: the branch push already happened
(`origin/cf-179-feat-implement-litellm` `d1c9535ad → d11834b4c` at 2026-12-10 17:02:41 -0700,
non-ff) and **the delta is already on `main`** as `6c10b9785` (PR **#226** squash,
"fix(litellm): live boot-crash hotfix — router_settings validator class") + `34d0a2e56`
(`chore(release): bump charts/litellm -> 2026.12.3`); `charts/litellm/values.yaml` and
`golden/config.yaml` on `origin/main` are byte-IDENTICAL to this HEAD. Cluster truth (gpu,
readonly): the pre-fix pod `gpu-litellm-7856c44876-pskwj` sat in CrashLoopBackOff (22 restarts,
exit 3) with `ValueError: 'health_check_interval' is NOT a valid router_settings parameter` at
`proxy_server.py:7533` and its live ConfigMap carrying both keys under `router_settings`; the
post-sync pod `gpu-litellm-5b544c89f4-w4mgx` is **Running / Ready**, `Application startup
complete.`, `/health/liveness` + `/health/readiness` 200s, live ConfigMap carrying the pair
under `general_settings` and `enable_health_check_routing` only under `router_settings`, and
**zero** validator WARNING/ValueError rows in Loki after the sync. Its single later restart
(exit 255, reason Unknown, 00:40:10Z) coincides with a cluster-wide `SandboxChanged` wave that
recreated argocd pods too — host-level, not config. The ledger's "remote branch still old
history / lease `d1c9535ad`" wording (`deployment.next`, D36 NOTE, runbook §"next push") is
therefore spent history — coord closes those legs.

### H9. Findings summary (none blocking)

- **MINOR-R6-1** runbook §2 + D36: the `background_health_check_loop_started` Loki receipt is
  unreachable at the shipped log posture and its "absence = regression" clause misleads —
  replace with the negative validator-row receipt (H5). Docs/ledger lane (coord).
- **MINOR-R6-2** `test_fallback_chain.py`: false mechanism in the routing-flag misplacement
  reason + docstring (a `general_settings` seat DOES reach the Router at this pin) — wording
  carry for the test lane.
- **MINOR-R6-3** dashboards re-pin provenance misnames `inference.radiance` as "radiance-fleet"
  in `.sh` ×2 + TEST_SPEC (and both commit messages).
- **NIT-R6-4** `d53796408`'s message says "ten remaining router_settings keys"; the graded
  count is **11** (D36's "11/11" is the correct figure).
- **NIT-R6-5** `DECISIONS.md` inserted **D36 above D35**; the file's own header law is
  "Append-only. Newest at the bottom."
- Carry-rides (unchanged, still open from round 5): MINOR-R5-1 distinctness line in
  `test_mcp_surface.py`, NIT-R5-2 selector in `test_render.py:147-152`.

### H10. Verdict

**APPROVED.** The hotfix is proven against the running image's own source, not the
implementer's citations: the RAISE branch covers exactly `health_check_interval` +
`health_check_concurrency`, both keys now sit where v1.113.0 actually reads them
(`general_settings`, `:7402`/`:7405`, globals at `:6747-6775`, gate `:2130`, sleep `:5002`),
and all 11 surviving `router_settings` keys are inside `ROUTER_INIT_ARGS` minus
`ROUTER_SETTINGS_MANAGED_OUTSIDE_CONFIG` — **no raise key, no warn-dropped key, and no
unaudited boot leg left un-reached** (Router construction and the MCP gateway load, both of
which the crash pre-empted, grade clean too). Render truth, golden parity, chain/budgets/MCP
byte-integrity, the both-direction placement teeth, the fingerprint provenance, the full
battery and every protected surface hold at `d11834b4c`. The live cluster read-back closes
the stake: the fixed bytes are on `main`, the pod boots clean and serves, and the validator's
own log signature is gone. Findings R6-1…R6-5 are prose/wording carries for the test and docs
lanes; nothing in them touches shipped config bytes. **Read H11 with this verdict**: the
worktree now also carries the uncommitted reopen-#5 (D37) alias-host legs, whose trio/contract
host-census red is that lane's own era-re-pin carry and nothing to do with `d53796408`.

### H11. Dated addendum — concurrent in-flight work in this worktree (NOT this delta)

Same session, minutes after H6/H7. The working tree now carries an UNCOMMITTED concurrent
lane — cf-179 **reopen #5, owner ruling D37** (`litellm.<domain>` as an EQUAL ALIAS of the
same `gpu-litellm` release) — as +15/+15 lines in `services/gpu/prod/values.yaml`
(`ingress.subdomains.litellm`) and `services/proxy-local/prod/values.yaml`
(`proxy.routes.litellm`). Scope discipline: my verdict grades the COMMITTED range
`6a5a1b5b6..d11834b4c` (`git diff` between commits), which those edits cannot touch, and
nothing in the D36 delta writes either file.

Re-running the host-fingerprint suites against this dirty tree now reproduces their RED
cause cleanly and it is 100% the D37 legs, not the hotfix: `ai-router-trio.sh` **c1** fails
`PRE-DRIFT: pre-existing host/service pairs hash 204e5e77b5cb… != pre-chunk 74ed1e37d813…`
and `ai-router-contract.sh` **c1** fails through its trio delegation for the same reason —
a NEW host pair was added inside the byte-frozen pre-existing-host census, which is the
era-re-pin class this ticket has handled four times before (AM-15/AM-20 law: the test lane
re-freezes the fingerprint with dated attribution when a legitimate, ruled move lands). My
recorded greens for both suites (7 ok / 5 ok in H6) were captured BEFORE those edits touched
disk; `llama-cutover` (5 ok), `litellm-dashboards` (5 ok) and `pytest charts/litellm/tests`
(41 passed) all re-run green on this same dirty tree right now, so only the two
host-census arms are affected.

Coord action for the reopen-#5 round (nothing for the D36 verdict): route the trio c1/c5
(+ contract c1 by delegation) host-pair re-freeze to the test session with the D37 ruling as
its dated authority, and note for the owner that a second public hostname is a `boards`/T1
prose surface too (`pipeline-models` class-lane note, runbook §1/§3 cite the one-host
posture). **Deferred** — out of scope for round 6.

## Alias public host (D37) — round 7, confined re-review

2026-12-10T18:50-07:00 (workspace clock) · reviewer (fresh session, no history) · scope
EXACTLY the delta `34d0a2e56..3a66cc1a2` (4 commits: `e80d95cd7` the two umbrella values
entries, `09459b821` bookkeeping incl. the D37 ruling + round-6 live-proof, `569027ac9`
runbook alias note + MINOR-R6-1 receipt swap, `3a66cc1a2` AM-21 test batch). Governing
ruling: **D37**; owner intent verbatim: "add a (generic) ingress to [litellm.spencerslab.com]
for the gpu service" — equal alias, same service. Tree was clean at HEAD when I started
(no concurrent dirty paths observed); all grades are commit-scoped anyway.

### A1. Render equality — PASS (independent base-vs-HEAD renders, not suite-trusted)

Rendered `services/gpu/prod` and `services/proxy-local/prod` at both 34d0a2e56 (temp detach
worktree; vendored charts copied across — Chart.lock byte-identical) and HEAD:

- **gpu umbrella**: diff is ONE pure-insertion hunk — the two new Ingresses. Hop doc
  `litellm-gpu-…-ingress` host `litellm.gpu.<domain>` and public doc `litellm-ingress` host
  `litellm.<domain>`, BOTH → `gpu-litellm:4000`. The hop doc carries the identical inherited
  `default-llama-timeouts@kubernetescrd` ServerTransport annotation the ai-router hop carries
  (read side-by-side from the two rendered docs); neither public doc carries middleware or
  transport annotations — same posture as ai-router. `gpu-litellm` is the live seat Service
  (c2 charts key grades it; round-6 H8 live pod).
- **ai-router objects BYTE-unchanged vs base**: every pre-existing rendered object line is
  outside the diff's hunks; the only changed line in either file is the umbrella-appset
  embedded `values:` JSON, and my own semantic JSON diff proves it pure-additive: added keys
  `{litellm}` only, removed `{}`, ai-router's entry (`clusterBase:4000:gpu-litellm:ai-router`
  umbrella-side / crowdsec+allowlists+target-gpu hub-side) byte-identical both sides.
- **proxy-local hub**: new `litellm-service` ExternalName → `gpu.<domain>:443` (cluster apex,
  external-dns follows — twin of `ai-router-service`), public Ingress with
  `router.middlewares: kube-system-crowdsec@kubernetescrd,user-allowlist-remote@file`, and
  local IngressRoute `litellm-local-ingress` with crowdsec + `user-allowlist@file`,
  priority 100. **NO SSO keys** (zero `ssoRedirectPath`/`loginSubDomain`/`oidc` references in
  the alias's rendered objects — grep-counted zero) and the values-level entry is a
  byte-shape twin of the ai-router hub entry, exactly the D37 middleware posture. No
  redirect anywhere — the alias serves the same service, equal.

### A2. Trio era re-pin — TEACHING, not loosening — PASS

`PRE_HOSTPAIRS_SHA 74ed1e37 → 204e5e77` (16-pair D37 era). Census law: still excludes ONLY
the semantically-graded ai-router primary; the alias pair is INCLUDED by ruling (constant
comment + TEST_SPEC AM-21 + the c1 ok-line all say it — census semantics documented).
Proven, not asserted:

- trio **9 ok** with the five in-suite plants firing: c1 primary-swap → `AIROUTER-SERVICE`,
  c1 alias-service-swap → `LITELLM-SERVICE`, c1 UNPLANNED host-pair append → `PRE-DRIFT`
  (the teaching plant — an unannounced move cannot pass the re-pin), c3 ai-router SSO plant,
  c3 alias SSO plant → `HUB-SSO-ALIAS`.
- My OWN sixth plant (tree untouched): DELETED the alias block → census recomputes 14 pairs,
  hash ≠ 204e5e77 → **PRE-DRIFT fires** — alias removal is detected, so the inclusion is
  load-bearing, not decorative.
- Cross-check: round 6 H11 independently recorded the dirty-tree census hash as
  `204e5e77b5cb…`; the AM-21 constant equals it. Era value confirmed by three routes.

### A3. AM-21 wording carries vs round-5/6 findings — PASS (matches, or strengthens)

Read MV7 and H3/H5/H9 first, then the shipped texts:

- **MINOR-R6-2** (`test_fallback_chain.py:65-67` + `test_ac4_falsifier_routing_flag_misplaced`
  docstring): now "…a general_settings seat double-seats it (:7409/:7439-7440 also honour it)
  … the D36 class in embryo" — the prescribed fix near-verbatim, and the docstring names the
  earlier claim as wrong (dated). Pin unchanged; plants still bite both directions (41/41 ×2).
- **MINOR-R6-3**: all three prose sites corrected (`litellm-dashboards.sh` header ~:40, c3
  header ~:330, `TEST_SPEC.md` AM-20 ledger line) — moved key named `inference.radiance.url`,
  radiance-fleet called the URL-less inline entry, dated-correction tags present. Fingerprints
  unmoved (26b1d7f9/df365b2f) — words only.
- **MINOR-R5-1**: distinctness leg added to `leg_grades` (same item id → red, "master==salt"
  WHY) WITH a twin-paste tooth asserting `SAME item id` fires — exceeds the "one pure line"
  suggestion, per the testlib falsifier law. Real UUIDs remain distinct (seat render shows
  `50d14f95…`/`dcfb0bee…`).
- **NIT-R5-2**: AC5 selector now `secretKey == "LITELLM_MASTER_KEY"` explicitly, WHY comment
  records the post-AM-19 discrimination loss.
- **NIT-R6-4/5**: no file change owed (commit prose immutable; ledger note documents the
  physical order D34/D36/D37/D35 — see INFO-R7-1 below).
- Contract c1 delegation ok-wording names the alias pair; checklist 15 items + RUN ORDER
  byte-stable ×2 (`cmp`) — owner-facing prose untouched as declared.

### A4. Runbook MINOR-R6-1 swap — honest — PASS

`§2` now carries the **negative** receipt (Loki rows matching "is not a valid argument for
Router" / "NOT a valid router_settings" must be ZERO, live-proof 5→0) + the logger-level law
(verbose INFO receipts need `LITELLM_LOG=DEBUG`). No surviving positive-INFO claim:
`background_health_check_loop_started` appears in the note file at the corrected paragraph
only (grep — the line explaining WHY it is unreachable), and nowhere in `contract.sh`;
checklist item 15a already scans `ValueError|prometheus` — the negative form. The shipped
chart sets no `LITELLM_LOG` (values grep) and H5's live env read-back confirms — the WARNING
level claim is grounded. The swap is simpler than H5's suggestion (no temp-DEBUG secondary
kept); the finding's core — kill the misleading "absence = regression" clause — is fully
served. D37 alias note (canonical `ai-router.*`, convenience `litellm.*`, no census number
cited) consistent with the D37 ledger line.

### A5. Full battery at HEAD `3a66cc1a2` — PASS (all legs re-run by me; PATH law; CHUNK_BASE=34d0a2e56)

pytest charts/litellm/tests **41 passed ×2** deterministic · trio **9 ok** · contract static
**5 ok** + checklist **15 items byte-stable ×2** (RUN ORDER present) · dashboards **5 ok** ·
llama-cutover **5 ok** · catalog `--keep-going` **9 ok, MATRIX c1–c5 ALL PASS** · doctrine
**5 ok** · pipeline-models **9 ok** bare + explicit M8/M9 **2 ok** · cf178 model-routes **12**
/ loops **6** / reconcile **15** / hop **16 ok** at `CHUNK_BASE=34d0a2e56` · cf140-drift **5**
· card-reconcile **6** · agents-md **14 ok** at the same base · helm lint charts/litellm +
template + gpu/proxy-local/monitoring umbrella renders **pass** · llama-swap pytest **528
passed / 2 failed (the RULED pre-existing main-side `.github_old` vllm_disable_contract pair,
D29) / 9 skipped** · `npx rulesync generate --check` **up to date** · `npx aislop ci
--changes` **score 100, 0 errors / 0 warnings / 0 fixable, 171 files**.

### A6. Protected surfaces — PASS

Delta census is exactly the 13 files (2 service values + 4 charts/litellm TESTS files + 3
tests/services scripts + runbook + ticket DECISIONS/STATE/FINAL-REVIEW). Verified zero-delta
vs 34d0a2e56 for: `charts/litellm/Chart.yaml`, `values.yaml`, `templates/`,
`tests/golden/` (golden untouched — hosts are umbrella-side only; the four `charts/litellm/tests`
files are the brief-sanctioned AM-21 test lane), `.opencode/**`, `.agents/loops/**`,
`.rulesync/**`, `custom-values/**`, `charts/llama-swap/**`, `charts/radiance/**`,
`services/gpu-ai/**`, `AGENTS.md`. No secret-shaped value in the delta. Tree clean at review
start; no concurrent-lane attribution needed.

### A7. Findings (none blocking)

- **NIT-R7-1** (`.agents/notes/…-transition-contract.md` §3 pre-check row, "public docs
  (`llama-ingress`, `ai-router-ingress`)"): the illustrative enumeration predates D37 and
  omits the new public `litellm-ingress`; the row's LAW (transports sit on clusterBase docs
  only) is unchanged and my A1 render proves it for the alias hop too. Fold the name into the
  T1 docs sweep alongside the already-routed H11 prose carries.
- **INFO-R7-1** (`DECISIONS.md` physical order): D37 was spliced between D36 and D35 rather
  than appended at the file bottom; the entry itself carries the dated order note declaring
  numeric order governing ("physical order is D34/D36/D37/D35"). Consistent with the
  NIT-R6-4 immutable-prose precedent; no action.

### A8. Verdict

**APPROVED.** The delta is the owner's ruling executed exactly: `litellm.spencerslab.com` +
`litellm.gpu.spencerslab.com` render onto the SAME `gpu-litellm:4000` with the ai-router
pair's byte-shape posture (hop ServerTransport inherited, hub crowdsec + both allowlists,
no SSO, no redirect), the ai-router family is byte-untouched end to end, and the D37-era
fingerprint re-pin provably KEEPS its teeth (my alias-removal plant reddens PRE-DRIFT; five
in-suite plants fire). The round-5/6 wording carries match their findings or strengthen them,
the owner-facing receipt is now honest (negative validator-row form), the full battery is
green at `3a66cc1a2` with the two ruled main-side llama-swap exclusions, and every protected
surface holds. Coord may proceed: agent-dev-pr follow-up PR cut (owner merges; ArgoCD then
serves the alias).

## D38+D39 big wave (CNPG + DB flip + native SSO) — round 8, confined re-review

2026-12-10T20:05-07:00 (workspace clock) · reviewer (fresh session, no history) · scope
EXACTLY the delta `a3fa2ea6e..f00ac8428` (7 commits: `8180073b6` RESEARCH-SSO deliverable,
`7b3fff9c0` CNPG rail, `c390367d4` DB flip, `ef2fcf486` native OIDC, `7fa401f40` runbook
mirror, `6b27a4363` D38/D39 bookkeeping, `f00ac8428` AM-22 era re-pin). Test-era base law:
CHUNK_BASE=`34d0a2e56` (= `git merge-base origin/main HEAD`, verified). Tree clean at HEAD
when I started; all grades commit-scoped. Governing rulings D31/D34/D35/D36/D38/D39 read;
RESEARCH-SSO + EXPLORE-POSTGRES + EXPLORE-SSO re-opened as the grounded inputs.

### B1. CNPG rail vs pg-coder precedent — PASS

`services/gpu/prod/templates/pg-litellm.yaml` + `pg-litellm-secret.yaml` read side-by-side
with `pg-coder.yaml` + `pg-coder-secret.yaml` [read]: field era identical (instances 1,
local-path 5Gi, `max_connections "600"` / `shared_buffers 512MB`, `enablePodMonitor`,
`bootstrap.initdb database: litellm / owner: litellm / secret: gpu-pg-litellm-secret`); the
ES is the same two-leg `bitwarden-login` username+password shape on the `litellm_pg` id.
NO backup / import / `managed.roles` stanzas — per D38, and the shipped comments give the
dated reasons (fleet default; no mcp-pg-litellm item in the mint package). The initdb secret
name round-trips: ES `metadata.name` == `target.name` == CR `initdb.secret.name` ==
`gpu-pg-litellm-secret`, and the DSN consumes the SAME item's password (one item, two
consumers; username law = owner literal `litellm` is stated in both files + item 13).
The `gpu-` prefix and FQDN spelling diverge from the two sibling clusters' style but are
the D38 ruling verbatim — recorded, not re-litigated. **Umbrella render vs 34d0a2e56**
(temp detach worktree): 4 added objects (the two CNPG docs + the two round-7-approved alias
Ingresses), ZERO removed, `pg-coder` + `pg-open-webui` Clusters byte-identical, and the only
changed pre-existing object (`gpu-appset`) is a SEMANTIC pure-insertion — my recursive diff
found exactly four added keys (`bitwardenIds.litellm_pg`, `ingress.subdomains.litellm`,
twin `litellm_pg`+`litellm_sso`, `litellm.database`) and zero removals/value-changes.

### B2. DB-flip gate integrity — PASS (independent renders, not suite-trusted)

- **DEFAULT (gate-off)**: `grep DATABASE_URL` hits TWO lines in the whole render, both
  explanatory header COMMENTS (726/731) — no key, no `pg_password` leg, no `litellm_pg`
  remoteRef; `store_model_in_db: false` sits under `general_settings` and is ABSENT from
  `litellm_settings`; sentinel sweep ok.
- **GATE-ON + SEAT-shape** (seat block's CONTENTS flattened via `-f`, the appset lane's real
  delivery): DSN renders exactly
  `postgresql://litellm:{{ .pg_password }}@gpu-pg-litellm-rw.default.svc.cluster.local:5432/litellm`
  — password VERBATIM (URL-safe-mint law in three places), host/user/db visible, fifth
  `pg_password` leg present, `store_model_in_db: true` under general_settings from the
  parent-side ConfigMap override, sentinel sweep ok, all four real UUIDs pairwise-DISTINCT
  (50d14f95/dcfb0bee/3fc28fd8/50194487).
- **One-knob law**: `grep` census — exactly three `{{- if .Values.database.enabled }}`
  consumers (DSN row, pg leg, config flip) + the root value; `store_model_in_db` has exactly
  two writers (the false default, the gated override). The retired `litellm_database_url`
  answers ZERO live keys repo-wide and survives only as dated RETIRED comment at all three
  homes (custom-values, chart header, twin header) + the checklist sentence.
- **Probes**: liveness `initialDelaySeconds 30→120` (120+3×15=165 s budget per NOTES.txt),
  readiness stays eager (10 s) — exactly the NOTES convergence law (liveness kills,
  readiness withholds). D36 landmine honored: value flips at the general_settings seat;
  golden delta is EXACTLY the one relocated line.

### B3. Native SSO vs RESEARCH-SSO §5 — PASS, row-for-row

Re-opened §5: the eight shipped rows match its list exactly — `GENERIC_CLIENT_ID`/
`GENERIC_CLIENT_SECRET` as direct ES legs (item USERNAME → client-id, PASSWORD → client
secret, open-webui grammar) consumed via secretKeyRef, the three realm endpoints composed as
`https://login.<domain>/realms/SpencersLab/protocol/openid-connect/{auth,token,userinfo}`
(v1.113.0 does no discovery — §1.1), `GENERIC_SCOPE="openid email profile"`,
`GENERIC_USER_ID_ATTRIBUTE=sub`, `PROXY_BASE_URL` rendering exactly
`https://ai-router.spencerslab.com`. NOTHING beyond §5.2 shipped: the §5.3 hardening knobs
(`ui_access_mode`, `ALLOWED_EMAIL_DOMAINS`, session duration, `trusted_proxy_ranges`, PKCE)
are absent and explicitly ruled to post-first-login owner decisions (STATE `next` + runbook
remainder); §5.4 held — proxy-local zero-delta (the hub `ssoRedirectPath`-vs-manual-
middlewares gotcha avoided by NOT touching the hub; trio's HUB-SSO arms re-green). `UI_
USERNAME`/`UI_PASSWORD` appear only in the "stay UNSET on purpose" comment. Free-band (≤5)
comment present in the env block; drift law (LiteLLM_SSOConfig shadows env) recorded at the
env block, NOTES.txt, runbook, and checklist item 13 (rows==0 probe). Domains/realm ride
values (`$.Values.domain` + root `keycloak.realm: SpencersLab`, hivetools grammar) per the
domain-in-secrets rule — the Secret template is the parent-side surface, the coder/open-webui
precedent doing the same. **mergePolicy:Merge rationale — independently confirmed against
ESO**: docs + controller source — Replace writes ONLY the templated keys (un-named direct
legs DROP — which is exactly why D38's Replace version had to pass MASTER/SALT through the
template, and why a Replace flip would silently kill SSO/secret delivery); Merge embeds the
fetched legs at lower priority. The test arm pins mergePolicy==Merge so a flip reddens;
gate-off template references no non-existent keys (pg_password row renders only under the
gate), so no sync can fail on a missing context key.

### B4. AM-22 quality — PASS (re-proofed)

CANONICAL_SETS carries all four item ids + domain/clusterName (header recipe note repaired);
taskb re-pinned to the era (gate-off four-leg census, mergePolicy pin, four composed-row
census, gate-on overlay adds the fifth leg + DSN + config flip, nine env rows + `envFrom
litellm` census, static `# DATABASE_URL:` row verified GONE from values, retired-slot +
four-way pairwise-distinctness legs). **My own plants (in-memory, tree untouched)**: twin-
paste pg←sso id, truncated UUID, resurrected live `litellm_database_url` leg, re-commented
salt — all FOUR fired on my independently re-implemented grader, beyond the suite's own
four teeth (green ×2). ac6 reads general_settings and REFUSES the inert litellm_settings
copy (both directions pinned in-code). Item 13 re-cast is a real VERIFY: ES×2 Synced on the
ACTUAL object names (`litellm`, `gpu-pg-litellm-secret`), `gpu-pg-litellm-1` Ready,
post-Prisma stability per the convergence law, `/sso/key/generate` 302 →
`login.<domain>/realms/SpencersLab`, SSOConfig rows==0, ≤5 band; generation law kept as the
rotation redo-path. 15 items + RUN ORDER, checklist output `cmp`-clean ×2 (the only
two-run delta anywhere in the full script stdout is the delegated pytest timing echo line —
the owner-facing checklist text is byte-stable). **Golden ratification consistent**:
`sha256(golden/config.yaml)` = `9efe15d9988d…` — the TEST_SPEC AM-22 "(sha 9efe15d9…)" claim
matches the shipped bytes; delta vs base is the single relocated line only. Era carries all
verified: agents-md c7 admits the two CNPG templates (14 ok), hop H6 carries the dated
AM-22 base-move note (16 ok @34d0a2e56), the four re-derived line-cites (:69-72, :187-195,
:712, :123) read back exactly.

### B5. Full battery at HEAD `f00ac8428` — PASS (all legs re-run by me; PATH law)

pytest charts/litellm **41 passed ×2** deterministic · trio **9 ok** · contract static **5
ok** + checklist **15 items byte-stable ×2** · dashboards **5 ok** · llama-cutover **5
ok** · catalog `--keep-going` **9 ok, MATRIX c1–c5 ALL PASS** · doctrine **5 ok** ·
pipeline-models **9 ok** + explicit M8/M9 **2 ok** · cf178 model-routes **12** / loops **6**
/ reconcile **15** / hop **16 ok** at `CHUNK_BASE=34d0a2e56` · cf140-drift **5** ·
card-reconcile **6** · agents-md **14 ok** at the same base · helm lint charts/litellm +
services/{gpu,proxy-local,monitoring}/prod + both umbrella renders (both gates + seat)
**pass** · llama-swap pytest **528 passed / 2 failed / 9 skipped** — the SAME ruled
main-side `.github_old` vllm_disable_contract pair, reproduced failing at base `34d0a2e56`
with zero delta bytes in the path · `npx rulesync generate --check` **up to date** ·
`npx aislop ci --changes` **score 100, 0 errors / 0 warnings, 171 files** (the Merge-vs-
Replace gate-avoidance note in the ES header is the documented posture, not a suppression).

### B6. Protected surfaces, WHOLE delta — PASS

Wave census (21 files) == exactly the sanctioned set: ticket files (RESEARCH-SSO/DECISIONS/
STATE/runbook) + charts/litellm (3 templates, values.yaml, 4 tests files + TEST_SPEC +
1-line golden) + gpu umbrella (values + 2 new CNPG templates) + custom-values/gpu + 3 test
scripts. Zero-delta vs base verified for: `services/proxy-local/**` (native SSO = no hub
change — the EXPLORE-SSO §2 gotcha avoided and trio c3 HUB-SSO arms re-green),
`.agents/loops/**`, `.opencode/**`, `.rulesync/**`, `services/monitoring/**` (dashboards
files untouched), `charts/llama-swap/**`, `charts/radiance/**`, `services/gpu-ai/**`,
`AGENTS.md`. Secret sweep: no `sk-`/password-shaped value added anywhere in the delta
(UUIDs are item ids — the sanctioned D35/D39 pattern).

### B7. Findings (none blocking)

- **NIT-R8-1** (runbook §1 addendum, "Verification probes" bullet): it names the two ES
  objects as "`litellm_pg` + `litellm_sso`" — those are the bitwardenIds KEYS; the objects
  the owner must actually read are `litellm` + `gpu-pg-litellm-secret`, exactly as
  checklist item 13 (the owner-facing authority) spells them. Fold the two names into the
  T1 prose sweep with NIT-R7-1.
- **INFO-R8-1** (`mergePolicy: Merge` side effect, gate-on): with Merge the fetched
  `pg_password` leg lands as an EXTRA key of Secret `litellm` (Replace rendered only
  template output, so it never surfaced) and reaches the pod via envFrom as an unused
  `pg_password` var. Inert everywhere (libpq reads `PGPASSWORD`, Prisma reads DATABASE_URL;
  the same secret already rides the Secret inside the composed DSN), documented as the
  fifth leg in taskb's overlay census — recorded for completeness, no action.

### B8. Verdict

**APPROVED.** The big wave is D38+D39 executed exactly: the `gpu-pg-litellm` rail mirrors
the pg-coder era with the ruled name/FQDN and provably changes no existing cluster byte;
the single `database.enabled` gate owns the whole flip (composed-DSN verbatim-per-ruling,
general_settings home per the D36 landmine law, chart default stays fully DB-less, the
retired whole-DSN slot is gone with dated provenance at every home); the SSO is RESEARCH-SSO
§5 row-for-row with zero invented surface, the single-origin law pinned, the hub untouched,
and the Merge posture's Replace-deletes rationale independently confirmed against ESO
upstream; AM-22 keeps every tooth (my four fresh plants all fired) and its ratifications
(sha, cites, census) check out; the full battery is green at HEAD with only the two ruled
main-side exclusions; every protected surface holds. **Coord may arm the owner force-push
(lease d11834b4c…) and the agent-dev-pr PR cut (alias+DB+SSO, one PR).** Post-merge the
owner leg is checklist item 13's VERIFY + first SSO login; RESEARCH-SSO §5.3 hardening rides
as owner decisions.

## D40 group-claim role mapping (SSO role authority) — round 9, confined re-review

2026-12-10T22:05-07:00 (workspace clock) · reviewer (fresh session, no history) · scope
EXACTLY the delta `95cefc780..e33b6e7d3` (5 commits: `7001a2dad` RESEARCH-SSO §9 deliverable,
`9e85f9f06` the 3 env rows + NOTES owner leg, `6478b2e32` runbook §1 addendum, `e33b6e7d3`
AM-23, plus the coord's `efc8d4735` ledger/state arming at HEAD). Base law verified:
`git merge-base origin/main HEAD` = `95cefc780` = origin/main (post-#230) = CHUNK_BASE for
the era legs. Remote ticket tip `6fc27d34d`; tree clean at HEAD; governing D40 + RESEARCH-SSO
§9 re-opened as the law. All grades commit-scoped.

### C1. Three env rows vs §9.2 semantics — PASS (graded against the upstream tag, not the suite)

Fetched `litellm/proxy/management_endpoints/ui_sso.py` at v1.113.0 fresh (5351 lines). The
three names are byte-exact in the cited reads: :1554-1556 `os.getenv("GENERIC_ROLE_MAPPINGS_
ROLES"/"_GROUP_CLAIM"/"_DEFAULT_ROLE")`. Semantics arms all source-verified at the tag: the
ROLES string is parsed with `ast.literal_eval` (:1562-63) through `_DECODED_JSON = TypeAdapter
(object)` (:260 — accepts the dict-of-list shape); the group claim is read via
`get_nested_value(access_token_payload, group_claim)` (:1035, ACCESS TOKEN — `process_sso_jwt_
access_token` defined :977, called unconditionally :1835) and accepts a JSON list (:1038-1044,
the exact shape Keycloak's Group-Membership mapper emits); highest-privilege match wins with
the hierarchy `(PROXY_ADMIN, PROXY_ADMIN_VIEW_ONLY, INTERNAL_USER, INTERNAL_USER_VIEW_ONLY)`
(`management_endpoints/types.py`, loop :959-966); no-group-match AND no-groups-at-all both
land on DEFAULT_ROLE (:1049-1050 `elif role_mappings.default_role` + :951-953/:968-974 — this
is what makes the NOTES "users in no mapped group land on internal_user" claim TRUE even for
zero-group users); absent-rows users fall to the hard-coded `INTERNAL_USER_VIEW_ONLY` at
:3001-3002 exactly as §9.0 cites. Shipped render: `ast.literal_eval` round-trips to
`{'proxy_admin': ['litellm-admins'], 'internal_user': ['litellm-user']}` (== D40 dict), GROUP_
CLAIM `'groups'`, DEFAULT_ROLE `'internal_user'`.

### C2. NOTES.txt owner recipe executable as written — PASS

Type Group Membership (= `oidc-group-membership-mapper`) with claim name `groups`, Access
Token target, Full-group-path OFF produces exactly `{"groups": ["litellm-admins", ...]}` with
FLAT names — the claim source C1 grades, and full-path ON would emit `/name` strings that
BYTE-MATCH can never hit (recipe forbids it). Step 1 group names byte-match the shipped dict
(litellm-admins / litellm-user — the ruled singular, D40 verbatim). Step 3 (join litellm-admins,
re-login, Users page reads proxy_admin) holds via the highest-privilege loop + the write path
`_build_sso_user_update_data` gated by `_should_use_role_from_sso_response` (:2138/:2177/:2208
— invalid/None roles silently ignored, §9.2's other cite). D40's claim that these keys escape
the D39 UI-shadow law matches §9.2/S31: the three keys are env-only reads, not SSOConfig-row
fields.

### C3. AM-23 quality — PASS (re-proofed independently)

My own `helm template gpu-litellm charts/litellm` render yields exactly TWELVE sorted env
names, byte-equal to the test's pinned census (CENSUS-MATCHES-TEST True), envFrom unchanged
(`secretRef litellm`). I re-implemented grade_mapping standalone and planted SIX drifts:
claim-name drift→GROUP_CLAIM finding fired, realm-group singular mismatch→BYTE-MATCH fired,
truncated dict→PARSE fired, dropped ROLES row→PARSE fired, deprecated DEFAULT_ROLE→
DEFAULT_ROLE fired, full-path group names→BYTE-MATCH fired; shipped bytes graded CLEAN. The
suite's own two plants are asserts inside test_taskb (green = both fired). Contract untouched
is sound: mapping rows are plain env, no mint legs, item 13's VERIFY posture survives.

### C4. Authority-law prose — PASS, one family

Chart values comment, NOTES.txt, runbook §1 addendum, TEST_SPEC AM-23 + arm comment all state
the same law: a valid claim REWRITES the DB role at every login; manual /user/update promotion
of a mapped user is stomped BY DESIGN; keys escape the D39 shadow. Group-name census across
the delta: eleven `litellm-user` spellings + one `litellm-users` — the lone plural is the
pre-ruling §9.2 docs-example inside RESEARCH-SSO (research history, not owner-facing; every
owner surface uses the ruled singular). No contradiction found at any of the four homes.

### C5. Full battery at HEAD `efc8d4735` — PASS (all legs re-run by me; PATH law)

pytest charts/litellm **41 passed** · trio **9 ok** · contract static **5 ok** + checklist
**15 items cmp-clean ×2** · catalog `--keep-going` **9 ok, MATRIX c1–c5 ALL PASS** · dashboards
**5 ok** · llama-cutover **5 ok** · doctrine **5 ok** · pipeline-models **9 ok** + explicit
M8/M9 **2 ok** · cf178 model-routes **12** / loops **6** / reconcile **15** / hop **16 ok** at
`CHUNK_BASE=95cefc780` · cf140-drift **5** · card-reconcile **6** · agents-md **14 ok** at the
same base · helm lint charts/litellm + services/{gpu,proxy-local,monitoring}/prod lint+template
**pass** · llama-swap pytest **528P/2F/9S** — the SAME ruled `.github_old` vllm_disable_contract
pair, reproduced failing in a detached base worktree at `95cefc780` (2F there too, zero delta
bytes in the path) · `npx rulesync generate --check` **up to date** · `npx aislop ci --changes`
**score 100, 0 errors / 0 warnings / 0 fixable, 171 files**.

### C6. Protected surfaces — PASS

Golden `config.yaml` blob hash IDENTICAL base→delta (`f49196553…`) — env rows, not config,
as declared. My render diff base→HEAD is EXACTLY 6 added / 0 removed lines in BOTH postures
(default + `database.enabled=true`): the three name+value pairs, nothing else; ConfigMap objects
byte-identical; gpu umbrella render byte-identical (chart-versioned delivery — the rows reach
the cluster via the CI chart bump after merge, the designed lane). Delta file census = 8 ==
the sanctioned set (4 ticket/note governance + NOTES.txt + values.yaml + 2 test files); ZERO
delta at `.opencode`, `.rulesync`, `.agents/loops`, `.agents/skills`, `services/**`,
`charts/llama-swap`, `charts/radiance`, `AGENTS.md`, `.github`, `.forgejo`, `scripts`,
`containers`, `custom-values`. Secret sweep: zero secret-shaped additions in the delta.

### C7. Findings (none blocking)

- **NIT-R9-1** (`PR-body.json`, committed in `efc8d4735`): carries the ROUND-8 title/body
  ("…(cf-179 round-8)", "#230-era legs") — the PR now being cut covers the D40 wave on top of
  merged #230, so its title/body must be refreshed before the cut (coord/owner leg — the file
  is coord-owned and the PR cut is human-owned; reviewer wrote nothing).

### C8. Verdict

**APPROVED.** The three env rows are §9.2 executed byte-exactly against the v1.113.0 source I
re-fetched and read myself (names, literal_eval shape, access-token claim source, hierarchy,
default-role paths, the deprecated-fallback motivation); the NOTES recipe is executable and
byte-matches the mapping; AM-23's census is pinned from the real render (my render agrees) and
every drift class — mine included, six plants — fires; the authority law is one story across
chart/NOTES/runbook/TEST_SPEC with the D39-escape claim correct per S31; the whole battery is
green at HEAD with only the two ruled main-side exclusions; golden untouched, render delta is
exactly the three rows, zero other surfaces. **Coord may arm the owner push (remote tip
`6fc27d34d`) and the PR cut for the D40 wave — with NIT-R9-1's PR-body refresh riding the cut.**
Post-merge owner legs stand: NOTES step 1-3 (groups, mapper, self-promotion), then verify the
next login row reads proxy_admin and a second login stays stable.

## D41 scanner pull (reactive-only cooling) — round 10, confined re-review

2026-12-11T07:39-07:00 (workspace clock) · reviewer (fresh session, no history) · scope EXACTLY
the delta `19d680030..8148e9633` (4 commits: `47a3ca2f2` values pair-removal + comment truth-fix
+ golden re-capture, `20b810f1f` runbook D41, `abf2fddfa` AM-24, plus coord's `8148e9633` DECISIONS
ledger at HEAD — +2 lines, record-only). Delta file census = 7 == sanctioned (2 ticket/note +
values.yaml + golden + TEST_SPEC + test_fallback_chain + contract.sh). Base law re-verified:
`git merge-base origin/main HEAD` = `origin/main` = `95cefc780` = CHUNK_BASE; remote ticket tip
`6fc27d34d`; 10 unpushed commits (D40 6 + D41 4) = one stack; tree clean. Governing: D41 (owner
prod report — the 300 s active probes crash llama.cpp/llama-swap engines), D36 law STANDS.

### C1. Render truth — PASS (my own renders, both gate states)

Canonical render (+ `database.enabled=true` twin) at both eras — base-era chart reconstructed at
`/tmp/cf179-r10/old` (only values.yaml differs; Chart.yaml byte-identical, templates byte-identical,
proved `git diff 19d680030..HEAD -- charts/litellm` touches values/tests/golden/TEST_SPEC only).
NEW general_settings == EXACTLY `{master_key: os.environ/LITELLM_MASTER_KEY,
store_model_in_db: false}` gate-off and `…store_model_in_db: true` gate-on — zero scanner keys in
either posture. Full-manifest diff base→HEAD = exactly TWO deleted lines (the pair) in both gate
states, nothing else. router_settings byte-identical base→HEAD: `enable_health_check_routing: true`
+ `cooldown_time: 15` + `enable_pre_call_checks: true` + 7200 timeouts present, no scanner keys
there either. Golden blob: delta = the same two lines only; on-disk sha256 `27d54b0e6d58…` ==
the sha D41/AM-24 record; my independent render parse equals it.

### C2. Absence-as-off posture — PASS at the pinned tag (fresh source fetch, not suite-trust)

Re-fetched `proxy_server.py` at v1.113.0 (23858 lines) and read every cite: `:7402`
`use_background_health_checks = general_settings.get("background_health_checks", False)` (unset ⇒
False), `:7405` interval read (same block), `:2130` the ONLY task-creation site
(`if use_background_health_checks: asyncio.create_task(_run_background_health_check())` — global
flow traced: module init None :3419, loader assign :7402 via :6758 unpack, gate :2130), `:4824`
loop's own positive-int/`isinstance` return, `:7532-7534` router_settings RAISE (D36 law intact),
`:7313` store_model_in_db (D36 landmine intact), `:7409` the enable_health_check_routing
double-seat read the misplacement arm cites. Pair-absent ⇒ no task EVER created: the removal is
the true prod-crash fix, not a config-level mute. `litellm_deployment_state` stays alive WITHOUT
the scanner — prometheus.py `:4307` success→0 / `:3655`+`:4309-4339` failure→1/2 are request-time
emits (this feeds C7's finding scope).

### C3. D41 comment-law across the four named homes — PASS (one unlisted stale home: C7)

values.yaml D41 block (pair-absent law + gates + reactive half + re-enable recipe: BOTH keys back
in general_settings, engine-fix prerequisite, interval >= 600, router_settings named as the D36
boot-crash class); router_settings comment (request-time cooldowns only, lapses self-heal,
resting lane found by first arena-pin, pair not-a-Router-key); D15 header amendment now reads
"cooled out of rotation (reactively since D41)" — no probe claim left standing; NOTES.txt
ABSENCE verified (whole file: k8s probe + SSO live-probe prose only, zero scanner words, file
untouched by the delta); runbook D41 addendum (keys REMOVED, D36 sentence marked historical,
reactive-only, T1 first-request consequence, deploy-verify GAINS zero-engine-restarts — and
correctly does NOT re-assert the unreachable INFO receipt); TEST_SPEC (suite row + AM-24 entry);
contract 8b. The `>= 600` recipe appears byte-consistent at all five text homes.

### C4. AM-24 teeth — PASS (suite 41/41 + ten INDEPENDENT plants of the shipped check_chain)

`pytest charts/litellm` **41 passed** at HEAD. My plants (in-memory, shipped `check_chain`
imported, repo untouched): gs pair→D41 REGRESSION; **interval-only** in gs→FIRES (presence law,
not pair-completeness); flag-False-in-gs→FIRES (presence, value-agnostic — correct: any seat
revives the boot path); rs pair→BOTH D36 findings + no D41; both-homes→3 findings;
recipe-shape pair (>=600)→STILL fires (correct — re-enable needs an engine fix AND a test-era
flip); cooldown-removed / routing-off / routing-into-gs arms all still live. Shipped plant is
self-proving (pre-asserts the main arm's absence before planting — the AM-20 copy-OUT could not
do this post-removal; the synthetic retarget is strictly stronger, commit prose honest about it).
c4 delegates by rc (10 functions in the file, 10 passed under c4, suite-wide 41).

### C5. Item 8b prose — PASS

Reactive-only truth end to end: hidden ONLY after a real request hits and fails; FIRST request
pays the arena-pin, slow first token named as the documented consequence, not a defect;
cooldown_time 15 holds + deployment_state DOWN for the window; receipts = first-call latency
figure + cooldown tick; re-enable recipe points at the values comment (single home). Matches
C2's source mechanics exactly.

### C6. Full battery at HEAD `8148e9633`, CHUNK_BASE=`95cefc780` — PASS (every leg re-run by me; PATH law)

pytest charts/litellm **41P** · trio **9 ok** · contract static **5 ok** + checklist **15 items
byte-stable ×2** (c4 delegated leg green) · catalog `--keep-going` **9 ok MATRIX c1–c5** ·
dashboards **5 ok** · llama-cutover **5 ok** · doctrine **5 ok** · pipeline-models **9 ok** +
explicit M8/M9 **2 ok** · cf178 model-routes **12** / loops **6** / hop **16** / reconcile **15**
at `CHUNK_BASE=95cefc780` · cf140-drift **5** · card-reconcile **6** · agents-md **14 ok** ·
helm lint charts/litellm + services/{gpu,proxy-local,monitoring}/prod lint **pass**, canonical
renders rc=0 5 docs ×4 · llama-swap **528P/2F/9S** — the same ruled `.github_old` pair, its
subject path `.github/workflows/vllm-render-tests.yaml` proven ZERO-delta `95cefc780..HEAD` ·
rulesync `--check` up to date · `npx aislop ci --changes` **0/0/0**, 171 files.

### C7. Protected surfaces — PASS

Whole-stack `95cefc780..HEAD`: ZERO delta at `.opencode`, `.rulesync`, `.agents/loops`,
`.agents/skills`, `AGENTS.md`, `.github`, `.forgejo`, `scripts`, `containers`,
`charts/llama-swap`, `charts/radiance`, `services/**`, `custom-values/**`. Golden single-delta
(C1). D41-delta secret sweep: zero secret-shaped additions. Remote tip `6fc27d34d` untouched —
push posture intact (D32).

### C8. Findings (none blocking)

- **MINOR-R10-1** (`services/monitoring/prod/dashboards/litellm.json`, panel 14
  "Deployment state per lane"): description still asserts the SCANNER era — "a cooled lane
  surfaces as 1/2 at the next health_check_interval probe, and a replicas-0 lane only reports as
  freshly as its last probe". Post-D41 no probe EVER runs; the gauge is request-driven (C2:
  success→0, failure→1/2 at the tag), so the panel stays LIVE and only the prose is false. The
  file is byte-frozen by the dashboards suite's drift arm, so the fix needs a test-lane re-pin —
  route as AM-25 carry (or T1 docs sweep); reviewer wrote nothing outside `chunks/`. Suggested
  text: "a cooled lane surfaces as 1/2 when a real request fails it (reactive-only since D41),
  and a replicas-0 lane reports only as freshly as its last real request."
- **NIT-R9-1 STILL OPEN** (`PR-body.json`): still round-8 title/body; the cut is now the COMBINED
  D40+D41 stack (10 commits over main `95cefc780`) — refresh rides the owner PR cut (coord-owned
  file, human-owned cut).
- **NIT-R10-2** (comment cosmetics): values.yaml D41 block wraps mid-phrase ("…the REACTIVE
  half in router_settings / below, so…"); runbook Sources footer now breaks `plan` onto its own
  line after the D41 list. Both flow correctly as rendered/parsed text; re-home on any next
  touch of those files.

### C9. Verdict

**APPROVED.** The removal is the real fix graded at the source (absence ⇒ the task is never
created — my own tag fetch, every cite byte-verified), the config truth landed in both gate
states with the router half byte-frozen, the golden delta is exactly the two keys at the recorded
sha, AM-24's absence arms + retargeted synthetic plants fire under my own independent drift set
(ten plants), item 8b and the four comment homes tell the single reactive-only story, the whole
battery is green at HEAD with only the two ruled main-side exclusions, and every protected
surface is zero. **Coord may arm the owner push (remote tip `6fc27d34d`, the 10-commit
D40+D41 stack) and the combined PR cut** — with NIT-R9-1's PR-body refresh riding the cut and
MINOR-R10-1 routed to the test lane (AM-25) or the T1 docs sweep. Post-deploy verify per the
runbook: negative validator receipt + **zero llama.cpp engine restarts after sync**, and item 8b
receipts (first-call latency figure, cooldown tick) at the owner's live round.

## D42a Wave 1 (llama-swap passthrough removal) — round 11, confined re-review

2026-12-11T13:56-07:00 (workspace clock) · reviewer (fresh session, no history) · scope the Wave-1
delta `d9a498451..fb80fd58c` as launched. Range census = **5** commits, not the 3 the launch named:
`a1ca26e5e` (values.yaml −31 rows + golden), `6c766ac22` (RESEARCH-POOLING, doc-only), `fb80fd58c`
(AM-25) **plus** two coord ledger commits (`5188f0b17` DECISIONS D42, `be4cc4f48` PR-body envelope).
MID-REVIEW the runbook mirror landed as `07764934d` (docs D42a, era `fb80fd58c`), so HEAD moved one
commit past my assigned tip; I graded it too (W8) — the Wave-1 cut is therefore `d9a498451..07764934d`,
**12 files** == sanctioned (chart values + golden + 4 test-lane files + 2 service suites + runbook +
3 ticket artifacts). Base law re-verified: `git merge-base origin/main HEAD` == `origin/main` ==
`d9a498451` (no rebase needed); tree clean; remote ticket tip `a1ca26e5e` ⇒ **3 local commits** to push
before the cut. Governing: D42a (router radiance-only, health STILL off); D42b (pools + probe pair)
explicitly OUT of scope and confirmed absent.

### W1. Removal completeness — PASS (my own parse of both eras, not suite-trusted)

`config.model_list` **50 → 19** rows, 31 removed, **0 added**, survivor order preserved. The removed
set is exactly the sanctioned census: `whisper-large-v3` (1) + the llama.cpp text ids
`qwen3.8-flash-next-strata-q4`, `qwen3.8-27b-q4`, `-q6`, `-q8`, `-q8-1m`, `qwen3.6-35b-a3b-q8` (6) +
24 `qwen3-vl-*:{caption,tags}` rows (2b/4b/8b/30b-a3b × bf16/q4/q8 × caption/tags) — **no other id
moved**. Every survivor `api_base` is a `gpu-radiance-*` host (9 distinct); **zero** `gpu-llama-swap`
rows survive (the only 2 string hits in values.yaml are the D42a comment's prose). values.yaml diff =
**one hunk** `@@ -513,192 +513,14 @@` ⇒ everything outside the passthrough region is byte-identical by
construction. Golden: one hunk `@@ -286,192 +286,6 @@`, **155 deleted / 0 added** lines = 31 × 5, every
deleted line inside a removed entry, all 31 golden entries carried `api_base: …gpu-llama-swap…:8080`.
Deep-compare of the parsed goldens: surviving `model_list` rows equal, and `general_settings`,
`litellm_settings`, `mcp_servers`, `router_settings` identical; the 9 `lane-*` groups + 10 `route:*`
aliases + 9 `router_settings.model_group_alias` entries are byte-identical base→HEAD. Golden blob sha256
`271f131ff14f…` == the recorded hash (prior era `27d54b0e6d58…`), and my OWN canonical render parses
equal to it (`render == golden: True`), so the dev-captured golden is ratified independently.

### W2. Health posture UNTOUCHED (D42b not smuggled in) — PASS

`general_settings` is byte-identical base→HEAD and equals exactly `{master_key:
os.environ/LITELLM_MASTER_KEY, store_model_in_db: false}` gate-off / `…true` gate-on — zero
`background_health_checks`, zero `health_check_interval`, no health key in any seat. `router_settings`
byte-identical (my parse-equality + single-hunk law): `enable_health_check_routing: true` +
`cooldown_time: 15` + `enable_pre_call_checks: true` + `timeout/stream_timeout 7200` — D41's
reactive-only half intact. And the D41 arms are still armed, so Wave 2's flip remains a real test-era
change: my interval-only plant, pair plant and routing-flag misplacement plant ALL reddened
`check_chain` (see W4). The 63-line D42a values comment states the removal's rationale, the
direct-consumer fact, and "these rows carried no max_input_tokens, so the D15 chat-rung chain never
routed them" — true: every removed row had `model_info: {}` and no chain key names a passthrough id.

### W3. D15 chain + doctrine needles — PASS

`router_settings.context_window_fallbacks` identical base→HEAD (17 entries: 8 rungs → `lane-long-context`,
`lane-long-context` → `route:large-context`, 8 route aliases → `route:large-context`; terminal 1048576
unchanged), `model_group_alias` 9 entries unchanged. Source-comment needles verified present and
unchanged (values.yaml:108/110/117 D15 header + "cooled out of rotation (reactively since D41)" +
terminal-rung note; only line NUMBERS shifted, by exactly the 178 net removed lines). Doctrine surface
green: `tests/cf179-router-doctrine/surface.sh` **5 ok** (c3 alias rows still resolve to raw served ids,
c4 both loop files byte-identical to pre-C05 fingerprints).

### W4. AM-25 quality — PASS on teeth (11 independent plants fired by me) and on the count

`pytest charts/litellm/tests` **42 passed** at HEAD; **41 → 42 is an honest delta** (base era measured
in a throwaway worktree: 41 collected, 40 passed / 1 failed — see W5; `test_radiance_only_d42a` is the
only new function, nothing deleted). The retired slots kept their names and now assert the INVERTED law
(`test_passthrough_group` → `passthrough_entries(cfg) == {}`; `test_ac4_passthrough_absent_from_chain`
→ `ptt == set()`), so the cited inventory stays addressable. My plants, against the SHIPPED graders
(imported in-memory, repo untouched): whisper re-intro reddens `check_radiance_only` **both classes**
("passthrough rows back" AND the 19-row census) — exactly the launch's bar; a `:tags` row, a llama id
re-added with a `hosted_vllm/` prefix (class arm is api_base-keyed, not prefix-keyed — correct), a
llama-swap base spelled `…:8080/v1/` (substring arm catches what exact-equality would miss), a
census-exceeding rename and a duplicate lane row ALL reddened with named reasons; whisper + a chain
reference reddened `check_chain` with "chain target whisper-large-v3 is a passthrough group"; and
`passthrough_entries()` returns the planted id while returning `{}` on the shipped config, proving the
retired slot's arm is live, not vacuous.

### W5. IMAGE pin + the 1.113.2 absorption — PASS (repair, proven not a loosening)

Main's renovate (`d8fa4161c`, PR #232) moved the shipped tag `v1.113.0` → **bare `1.113.2`** and left
the test constant behind: at base `d9a498451` the suite is red on exactly
`test_render.py::test_ac4_image_port_probes_and_strategy` (`ctr["image"] == A.IMAGE`), measured by me in a
throwaway base worktree with the dep tgz restored. AM-25 re-pinned the TEST side to the shipped spelling —
correct direction (values.yaml is renovate-owned) — and I verified the byte identity three ways:
values `repository + ":" + tag` == testlib `IMAGE` == my rendered Deployment `containers[0].image`,
all `ghcr.io/berriai/litellm:1.113.2`, tag a YAML string in bare form. Patch-series claim checked at
source: v1.113.1 = 7 PRs (Bedrock credential-expiry, /v1/messages fallback cost, OTel-under-ddtrace,
keys), v1.113.2 = 2 PRs (Fireworks spend-log labels) — **zero** prometheus/metrics/validator/health-loop/MCP
lines in either, so the D25 per-family label tables and the dashboards whitelist survive; a MINOR bump
still forcing re-derivation is the right law. Bonus the owner should know: 1.113.1 fixes
`/v1/messages` retry/fallback mis-billing that was BROKEN SINCE v1.113.0 — the pin move is a real
correctness gain on this router's exact path, not just hygiene.

### W6. Checklist items 5/9 radiance-only truth — item 9 PASS, item 5 FAIL on its new count (W9)

Checklist leg: **15 items, byte-stable ×2** (`contract.sh checklist` diffed, 265 lines identical), and the
base→HEAD checklist delta touches ONLY items 5 and 9 — nothing else moved, RUN ORDER intact. Item 9
re-scope is TRUE against the shipped config: (a) `lane-q27` is a real model_name row, (b)
`route:planning` is a real alias row carrying the OQ-9 effort injection, (c) the >262144-token step lands
on the 524288 rung via `lane-long-context` per the W3 chain, and the retirement sentence is right that
audio/tags now reach llama-swap at `gpu-llama-swap:8080` — the exact host the removed rows addressed. Item
5's census prose is wrong (MAJOR-R11-1 below). Static legs green: `contract.sh` **5 ok** (its c4 delegates
`test_fallback_chain.py`, 10 passed) — note the delegated pytest timing line is the ONLY run-to-run diff in
that leg's output, not a checklist instability.

### W7. Full battery at HEAD `07764934d`, CHUNK_BASE=`d9a498451` — PASS (every leg re-run by me; PATH law)

pytest charts/litellm **42P** · trio **9 ok** · contract static **5 ok** + checklist **15 items
byte-stable ×2** · catalog `--keep-going` **9 ok MATRIX c1–c5** · dashboards **5 ok** · llama-cutover
**5 ok** · doctrine **5 ok** · pipeline-models **9 ok** + explicit M8/M9 **2 ok** · cf178 model-routes
**12** / loops **6** / hop **16** / reconcile **15** / cf140-drift **5** / card-reconcile **6** /
agents-md **14 ok** (agents-md.sh REFUSES to verdict without CHUNK_BASE — fail-loud, and it re-passes at
the moved HEAD because the runbook path sits in c7's admits union, agents-md.sh:652) · `helm lint`
charts/litellm + services/{gpu,proxy-local,monitoring}/prod **pass** · canonical renders rc=0, 4
non-empty docs (ConfigMap/Deployment/ExternalSecret/Service) × 4 postures (gate-off/on × D-8 gate
on/off), zero `OVERRIDE_*` strings · llama-swap **527P/3F/9S**, and I PROVED all 3 reds pre-existing:
the same 3-failure set reproduces at base `d9a498451` in a throwaway worktree (the two `.github_old`
era reds + `test_strata_tuning_runbook::test_cf141_c04_runbook_shipped_state_leg`, a cf-141 C04 gate on
Dockerfile FROM tags, not this ticket's surface) · rulesync `generate --check` up to date · `npx aislop
ci --changes` **0 errors / 0 warnings / 0 fixable**, 171 files.

### W8. Protected surfaces — PASS (client catalog confirmed untouched; runbook mirror LANDED mid-review)

Whole-range `d9a498451..07764934d` delta = **zero** files at `.opencode` (incl. `opencode.jsonc`),
`.rulesync`, `.agents/loops`, `.agents/skills`, `.agents/agents`, `.agents/commands`, `AGENTS.md`,
`.github`, `.forgejo`, `scripts`, `containers`, `charts/llama-swap`, `charts/radiance`, `charts/base`,
`services/**`, `custom-values/**`, `tests/opencode`, `.openchamber`. The client catalog law holds as the
launch required: `.opencode/opencode.jsonc` zero-delta with the retired ids STILL live there
(`whisper-large-v3` ×3, `qwen3-vl-8b-q8:tags` ×2, `qwen3.8-27b-q8-1m` ×2 …) for llama-swap-direct
consumers — T1 territory, untouched. The D42a comment's consumer claims are real, verified at the shipped
configs: `services/gpu/prod/values.yaml:1084` Open WebUI `openaiBaseApiUrl: http://gpu-llama-swap…:8080/v1`
and `charts/immich-analyze/values.yaml:23` `aiHosts: https://llama.spencerslab.com` (the llama-swap public
host) — neither ever addressed the router, so removing the rows strands nothing. D42a secret sweep: zero
secret-shaped added lines. **The launch's "runbook D42a mirror NOT yet done" was discharged mid-review**:
`07764934d` mirrors the removal (31 entries / 59→28 census / health-off-until-D42b / item-9 re-scope / T1
client-catalog law) and its new owner-facing warning is source-true — `is_cooldown_required` at
v1.113.0 `health.rs:88-96` returns false for `FailureKind::ApiConnection`, so a connection-refused
(scaled-to-zero) lane genuinely never cools reactively while the scanner is off. No coord carry needed on
that item; the commit rides inside the Wave-1 cut.

### W9. Findings

- **MAJOR-R11-1** (`tests/services/ai-router-contract.sh:131` and the matching receipt at `:468`): item 5
  asserts the live list is "**19 exposed rows** (9 lane-* + 10 route:*)". The live `/v1/models` surface is
  **28 ids** — the 19 `model_name` rows PLUS the 9 `model_group_alias` compat ids. Three independent
  sources: (a) the repo's OWN law, `airouter_testlib.exposed_surface()` — "Every name LiteLLM lists on
  /v1/models … model_name groups ∪ model_group_alias keys" — which measures **28** on the shipped render
  (0 hidden aliases); (b) the pinned source: `proxy_server.py:12977` takes `proxy_model_list =
  llm_router.registry().names()`, `router_api.py:960` (surface `registry.py:2152-2154`) routes `kind="groups"` to `_core_get_model_names`,
  which passes `_list_scope(None)` — "What `get_model_list` lists beyond the deployments: THE ALIASES"
  (`router_rust/surface/registry.py:1938-1957`) — and `RouterModelGroupAliasItem.hidden` is documented
  "if 'True', don't return on `.get_model_list`" (`types/router.py:1309`); our 9 aliases are bare-string
  valued, so the hidden check never applies and all 9 are listed; (c) this same wave's runbook
  (`:60`, `:257`, `:411`): "28 /v1/models ids, was 59" (50 + 9) — so the wave now contradicts ITSELF, and
  the owner running item 5 at Deployment will count 28 against a documented 19 on the wave whose whole
  endgame is "ship + verify stability". Suggested one-line replacement for `:131`
  → `# ONCE — 28 ids = the 19 model_name rows (9 lane-* + 10 route:*) PLUS the 9 compat` /
  `# model_group_alias ids (LiteLLM lists non-hidden aliases; hidden unset on all 9)` and the `:468`
  receipt `(28-id radiance-only census = 19 rows + 9 aliases, D42a)`. Test-lane-owned file, prose-only,
  no golden re-capture, no chart touch. Reviewer wrote nothing outside `chunks/`.
- **MINOR-R11-2** (`.agents/plans/…/DECISIONS.md:62`, the D42 ledger line): its arithmetic is off —
  "45-entry passthrough block … = 40 qwen3-vl vision caption/tags + whisper-large-v3 + 4 llama.cpp text
  ids". Shipped truth is **31 = 24 + 1 + 6** (W1), and values.yaml, TEST_SPEC, the runbook and AM-25 all
  say 31. DECISIONS is law for later agents and Wave 2 will cite it — fix the ledger line to 31/24/6.
- **MINOR-R11-3** (carry, from round 10): `services/monitoring/prod/dashboards/litellm.json` panel 14
  still reads "a cooled lane surfaces as 1/2 at the next health_check_interval probe" — scanner-era prose,
  untouched by AM-25 (file is drift-frozen, needs the test-lane re-pin). STILL OPEN, second round.
- **NIT-R11-4** (`charts/litellm/tests/airouter_testlib.py`): retirement left three now-zero-reference
  members — `PASSTHROUGH_NAMED` (:110), `NON_CHAT_NAMES` (:118), `vision_catalog_ids()` (:483). Either
  drop them, or (better) have `test_passthrough_group` iterate `PASSTHROUGH_NAMED` and assert each retired
  id stays absent, which converts dead scaffolding into a named-per-id regression bar.
- **NIT-R11-5** (`test_alias_surface.check_radiance_only`): the census classifies on
  `startswith("route")`, while the rest of the suite deliberately derives the separator via
  `A.route_sep(cfg)` (OQ-8 sweep law). Harmless today — any 20th row trips the count arm and any
  llama-swap row trips the api_base arm — but align on the next touch so the hyphen fallback can never
  half-classify.
- **NIT-R11-6** (`RESEARCH-POOLING.md` cite form): the rust-core paths are written
  `rust/crates/router-core/src/…`; at tag v1.113.0 the real path is
  `litellm/rust/crates/router-core/src/…` (I fetched health.rs there). Substance verified correct; fix the
  prefix if the doc is ever re-fetched against a new tag.
- **NIT-R9-1 STILL OPEN** (`PR-body.json`): still the merged #235 (D40+D41) envelope; the Wave-1 cut needs
  the D42a + AM-25 title/body. Coord/human-owned file — rides the cut, as before.

### W10. Verdict

**CHANGES_REQUESTED** — one line of prose, two places in it. The chart truth is impeccable: the removal is
exactly the 31 sanctioned rows and nothing else, the golden is deletions-only at the recorded sha and
matches my own render, the D15 chain / aliases / health posture are byte-frozen against Wave 2, the AM-25
teeth fire under eleven independent plants of mine (including the two spellings the naive arms would
miss), the IMAGE pin is a proven repair of a real main-side break and byte-identical to the shipped
string, the patch-release claim holds at the upstream notes, the whole battery is green at
`CHUNK_BASE=d9a498451` with only the three proven-pre-existing llama-swap reds, and every protected
surface — client catalog included — is zero. What blocks is MAJOR-R11-1: the owner's own live-validation
instrument now expects 19 where LiteLLM will answer 28, and the wave's runbook says 28 in the same
breath. Route the one-line fix back to the test session (mechanical, `validation_at_fault`-free — it is
the checklist, not an assertion), then this is approvable without a fresh full round: re-run
`contract.sh` + `contract.sh checklist` to prove the receipt line and the 15-item census still
byte-stabilise, and the cut is `d9a498451..HEAD` — **push the 3 local commits first** (remote tip is
`a1ca26e5e`). Carry with the fix, not blocking on it: MINOR-R11-2's ledger arithmetic (cheap, same
touch), MINOR-R11-3 (dashboards re-pin), NIT-R11-4/5/6, and the standing PR-body refresh. Post-deploy
verify stays as the runbook has it: negative validator receipt, zero llama.cpp engine restarts, item 8b
receipts — and per the new mirror, **no casual lane scale-down before D42b** (W8's source fact).
