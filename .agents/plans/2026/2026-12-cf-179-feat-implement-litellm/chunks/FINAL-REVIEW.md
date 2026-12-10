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
