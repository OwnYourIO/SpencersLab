# EXPLORE — AD-441 (LiteLLM Smart -> glimmer-q4-tp2, multi-pod Smart group)

## Radiance scaling and multi-deployment precedent

Branch verified in this checkout: `git branch --show-current` =>
`ad-441-feat-litellm-smart-glimmer-q4-tp2` (not `main`). Feature folder was
absent on arrival; created for this file. One scout section only.

### 1. Can one radiance release (e.g. glimmer-q4-tp2) run `replicas > 1` behind its one Service?

**Mechanically renderable, operationally dead on this hardware — the GPU claim
is the blocker, not the chart or the Service.**

- `charts/radiance` is a pure app-template values chart: only
  `templates/NOTES.txt` exists under `templates/`; `Chart.yaml:16-24` pins
  `app-template 5.0.1`. The chart's `values.yaml` authors **no `replicas`
  key at all** (grep: zero hits in `charts/radiance/values.yaml`). The
  sanctioned lever is per-release
  `app-template.controllers.radiance.replicas` in
  `services/gpu/prod/values.yaml`, proven by
  `charts/radiance/tests/test_resting_lanes.py:200-232` (exactly one
  `replicas` path allowed per lane block; rendered `spec.replicas` checked
  against it). Every shipped lane is `0` or `1`; the glimmer tests pin
  `q8 == 1`, `q4 == 0` (`charts/radiance/tests/test_ad437_c06_glimmer.py:80-84`,
  `test_ad437_c15_glimmer_r3.py:167-169`). No lane, test, or note ships
  `> 1`. (`replicas > 1` exists elsewhere in the repo — e.g.
  `services/gpu/prod/values.yaml:1364` forgejo-runner `replicas: 6` on a
  CPU-only runner — so app-template itself accepts it; radiance never uses it.)
- The controller is `strategy: Recreate` (`charts/radiance/values.yaml:489-494`,
  comment: a pinned host pool must never ride a RollingUpdate overlap) and
  there is exactly **one** Service per release:
  `service.radiance` -> `controller: *chartName`, one `http` port 8000
  (`values.yaml:766-777`). Live read confirms the shape: all three probed
  Services are `ClusterIP`, port `8000`/`targetPort 8000`,
  `sessionAffinity: None`, selector keyed on
  `app.kubernetes.io/instance: <release>` (so a second pod of the same
  release *would* be fronted by the same Service — if it could schedule).
- **GPU claim math kills a second pod of the same release.**
  Both glimmer lanes are TP2, `RADIANCE_TP: "2"`, with equal
  requests/limits `amd.com/gpu-r9700: "2"`, cpu `8`, memory
  `40Gi`/`60Gi` (`services/gpu/prod/values.yaml:3985-3992` q4,
  `:4126-4133` q8; live q4 pod read matches: claim `2`, cpu `8`,
  `40Gi`/`60Gi`). The pool holds exactly **two** R9700 devices
  (`charts/radiance/values.yaml:60-62`; claim law:
  `charts/radiance/templates/NOTES.txt:555-562`, `:594-602` — "2 + 2 is
  more than the pool has and the second pod sits Pending, never
  co-resident", pair-exclusive, including the same-model KV pairs).
  `replicas: 2` on one release therefore requests 4 units of a 2-unit
  pool: pod 1 schedules, pod 2 sits `Pending` forever. The same holds
  across distinct TP2 releases (q4 and q8 included) and for host RAM
  (2 x 40Gi requests plus co-tenants; NOTES memory math).
- Secondary, non-fatal effects if a second pod ever scheduled: the
  shared `llama-swap` PVC (`existingClaim: llama-swap`, RWO, mounted
  read-only by serve / read-write by the fetch init,
  `charts/radiance/values.yaml:779-796`) is the lab's same-node
  multi-attach pattern and the fetch init is marker-gated
  (`marker + pack present — skipping`), so a second pod would not
  refetch; `/dev/shm` is a per-pod `emptyDir` 2Gi, so it would not be
  shared either. Neither rescues the GPU claim.

**Distinct releases / distinct hosts are the only multi-pod route, and
the current fleet has no second host or free pool:**

- Each release is a separate roster entry with `chart: radiance`
  (`services/gpu/prod/values.yaml:301-308` glimmer pair; `:242-245`
  swift-tp1) and gets its own Deployment + Service named
  `gpu-radiance-<key>` (fullname law, no `fullnameOverride` pin).
  Distinct served ids per lane (`RADIANCE_SERVED_ID` is the engine
  config's `models:` key, `charts/radiance/values.yaml:369-371`,
  `:696-699`).
- But TP2 releases are still pair-exclusive of each other (one 2/2
  lane UP at a time), and the TP1 lanes claim `1` of the single-card
  `amd.com/gpu-w7900` pool (`services/gpu/prod/values.yaml:3426-3433`
  swift-tp1: `amd.com/gpu-w7900: "1"`, replicas 1; NOTES `:563-573`).
  Live pods confirm a single node: both running radiance pods are on
  node `gpu`. A true second deployment of the same model would need a
  second GPU host/pool (or a TP1 re-shape on the W7900, which is
  itself single-occupant) — no such host/pool exists in repo or live
  evidence read here.

### 2. Multi-deployment model group precedent (LiteLLM / llama-swap / radiance)

**No precedent for a duplicate `model_name` group or a load-balanced
multi-deployment name. The repo's uniqueness law forbids it, and the
only fan-out shape used is distinct names pointing at distinct lanes
via YAML anchors.**

- LiteLLM: exactly one `routing_strategy: simple-shuffle`
  (`charts/litellm/values.yaml:248`), pinned by
  `charts/litellm/tests/test_fallback_chain.py:150-151`. No other
  strategy anywhere in `charts/litellm`, `charts/llama-swap`,
  `charts/radiance`, or `services/` (grep). `context_window_fallbacks`
  (`values.yaml:317-320`) is a single-hop rung map, not
  multi-deployment load balancing.
- Duplicates: `model_name` census of `charts/litellm/values.yaml` =
  91 entries, 91 unique, zero duplicates (counted by script this run).
  The law is test-enforced: `charts/litellm/tests/test_uniqueness.py`
  + `airouter_testlib.py:739-740` (`duplicate_exposed`) require every
  name in `model_name` ∪ `model_group_alias` to resolve **exactly
  once**; a planted group twin and a planted alias shadow are both
  caught, and the test asserts the shipped config has no dupes.
  Adding a second entry under `Smart` (or any name) would trip this.
- What *does* exist is anchor fan-out under distinct names: the tier
  rows `Fast` / `Smart` (`charts/litellm/values.yaml:401-423`) and
  the 77 `route:*` rows merging `*leg-fast` / `*leg-smart-live`
  (`:370-394`, `:613-622` — `&leg-smart-live` is defined on the
  `lane:glimmer-q8-tp2-1m` row in git). Lane rows stay distinct and
  literal: `lane:glimmer-q4-tp2-1m` (i4r, q4 host, `:600-609`) and
  `lane:glimmer-q8-tp2-1m` (i8, q8 host, `:613-622`), plus the bare-id
  Experiment row `muse-glimmer-30b-i8` (`:1331-1338`, q8 host only).
  One deployment per name, one name per deployment — never two
  deployments behind one name.
- llama-swap: no `routing_strategy`, no `model_list` duplicates
  (the `model_name` hits in `charts/llama-swap/values.yaml` are five
  distinct Strata profiles). The `peers:` hop is gone:
  `peers: {}` in `services/gpu/prod/values.yaml:1399-1404`
  (AD-437 C04: "Drop ALL peers … route through litellm"); the
  commented swift-flash hop below it stays commented. So there is no
  llama-swap-side multi-deployment precedent either.
- Radiance itself: multiple releases of one chart with distinct
  served ids/hosts (see §1) — a precedent for *distinct deployments
  behind distinct names*, not for one name serving two deployments.

Open research need (not grounded here): whether upstream LiteLLM
semantically supports multiple `model_list` deployments under one
`model_name` (its router/group semantics). Repo evidence says the
shape is unused and test-forbidden, not that upstream lacks it.

### 3. Live read-only probes (`readonly-gpu-kubernetes`, namespace `default`)

All three deployments, Services, Endpoints, pods, and the
`litellm-config` ConfigMap were reachable. **Live state diverges from
this branch's git for both glimmer lanes, and the live `Smart` leg
already points at q4 — the opposite of git.**

| Deployment | Live `spec.replicas` / status | Git (this branch) |
|---|---|---|
| `gpu-radiance-glimmer-q4-tp2` | **1**, ready/available/updated 1, generation 6, `Recreate` | `replicas: 0` (`services/gpu/prod/values.yaml:3915`) |
| `gpu-radiance-glimmer-q8-tp2` | **0**, generation 4 | `replicas: 1` (`:4062`) |
| `gpu-radiance-swift-tp1` | **1**, ready/available/updated 1, generation 11 | `replicas: 1` (`:3305`) — agrees |

The live objects' `kubectl.kubernetes.io/last-applied-configuration`
annotations still carry the git values (q4: `replicas: 0`, q8:
`replicas: 1`) while live `spec.replicas` is flipped — consistent
with a hand-scale that ArgoCD has not yet re-applied over (the
resting-lane law in NOTES: "every sync re-applies git over a
hand-scale"). Cause of the hand-scale is not stated in any evidence
read here; do not assume one.

Pods (`labelSelector: app.kubernetes.io/name=radiance`, `default`):
exactly two — `gpu-radiance-glimmer-q4-tp2-c69795bdb-wlcrm`
(Running, 1/1, 26m, `10.42.0.38`, node `gpu`) and
`gpu-radiance-swift-tp1-7ffc5d77dc-tf525` (Running, 1/1, 3h18m,
`10.42.0.13`, node `gpu`). No q8 pod. The q4 pod read confirms
`radiance:2.12.0`, claim `amd.com/gpu-r9700: "2"`, cpu `8`,
memory `40Gi` req / `60Gi` lim, `RADIANCE_TP: "2"`,
`RADIANCE_KV_CACHE_DTYPE: i8` (the in-tree q4 block documents the
2026-12-22 live-boot refusal that moved q4 KV i4r -> i8,
`services/gpu/prod/values.yaml:3932-3938`; served id stays
`muse-glimmer-30b-i4r`), volumes `llama-swap` PVC + `emptyDir` shm.

Endpoints: q4 = 1 address (`10.42.0.38:8000`), swift-tp1 = 1
(`10.42.0.13:8000`), **q8 = 0 subsets** — the q8 Service exists
(`10.43.127.79`) but fronts nothing.

`litellm-config` ConfigMap (`default`, data `config.yaml`,
33,585 bytes, `routing_strategy: simple-shuffle` present):

- `model_name: Smart` (exactly 1) -> `api_base:
  http://gpu-radiance-glimmer-q4-tp2.default.svc.cluster.local:8000/v1`,
  `model: hosted_vllm/muse-glimmer-30b-i4r`, `max_input_tokens:
  1048576`. **Git says the opposite**: Smart -> q8 host / i8
  (`charts/litellm/values.yaml:416-423`; last litellm commit on this
  branch, `97a329619`, is titled "Smart wired to glimmer-q8").
  Counts in the live config: q4 host x2 (Smart + the q4 lane row),
  q8 host x38, `muse-glimmer-30b-i4r` x2, `muse-glimmer-30b-i8` x39 —
  i.e. the 36 `route:*` Smart rows still resolve through the q8 leg
  while the bare `Smart` tier row alone points at the running q4 pod.
  How the live ConfigMap acquired the q4 Smart leg is **not** in this
  branch's git history (searched: no commit moves Smart to q4); treat
  the provenance as an open question for the plan, not a fact.

### Bottom line for the plan

1. `replicas > 1` on one radiance release will not give a second
   serving pod on this node (2-of-2 R9700 claim, pool of 2); a
   multi-pod Smart group needs distinct releases on distinct GPU
   capacity (second host/pool, or a TP1/W7900 shape) — none exists
   yet in repo or live state.
2. A duplicate-`model_name` LiteLLM group has no in-repo precedent
   and breaks `test_uniqueness`; the shipped fan-out idiom is
   distinct names + anchor merges. Upstream LiteLLM multi-deployment
   semantics for one name is a research question, not grounded here.
3. Live already runs q4 (replicas 1, endpoint present) with
   `Smart` -> q4, while q8 is replicas 0 / no endpoints and all
   `route:*` Smart rows still target q8 — the investigation's
   starting asymmetry, with git and live in opposite states.

## charts/litellm model_list structure, Smart/Fast legs, and test surface

Branch re-verified for this section: `git branch --show-current` =>
`ad-441-feat-litellm-smart-glimmer-q4-tp2` (not `main`). Prior-scout
context re-verified, not trusted: every figure below was re-derived from
`charts/litellm/values.yaml` (1622 lines) on this branch, by grep and by
`yaml.safe_load` anchor-resolved reads.

### 1. Census — prior figures CONFIRMED, with one correction

`config.model_list` (`values.yaml:369`) holds **91 rows, 91 unique**
(`- model_name:` count = 91; 77 `route:*` + 14 non-route). Merge census
by the `<<:` line under each row:

| Merge | Count | Composition |
|---|---|---|
| `<<: *leg-fast` | **42** | 41 `route:*` + `vision` (`:1312`) |
| `<<: *leg-smart-live` | **36** | 36 `route:*`, zero non-route |
| `model_info: *mi-fast-1m` | **80** | 77 `route:*` + `Smart` (`:423`) + `lane:swift-tp1-1m` (`:536`) + `vision` (`:1313`) |

The 41/36 route split is the C23 easy/hard flip (`:727-730`): every
`-hard` row merges `*leg-smart-live`, every `-easy` row merges
`*leg-fast`; base and urgency rows did not move. Fast route rows (41):
`route:research, route:explore, route:code, route:coord-easy,
route:dev-easy, route:dev, route:test-easy, route:review-full-easy,
route:review-full, route:deploy-easy, route:debug-easy,
route:dev-interactive, route:dev-urgent, route:dev-high, route:dev-low,
route:review-full-interactive, route:review-full-urgent,
route:review-full-high, route:review-full-low, route:explore-low,
route:explore-high, route:explore-urgent, route:explore-interactive,
route:explore-easy, route:research-low, route:research-high,
route:research-urgent, route:research-interactive, route:research-easy,
route:plan, route:plan-low, route:plan-high, route:plan-urgent,
route:plan-interactive, route:plan-easy, route:code-low,
route:code-high, route:code-urgent, route:code-interactive,
route:code-easy, route:review-chunk-easy`. Smart route rows (36):
`route:coord, route:coord-hard, route:dev-hard, route:test,
route:test-hard, route:review-full-hard, route:deploy, route:deploy-hard,
route:debug, route:debug-hard, route:coord-interactive,
route:coord-urgent, route:coord-low, route:test-interactive,
route:test-urgent, route:test-high, route:test-low,
route:deploy-interactive, route:deploy-urgent, route:deploy-high,
route:deploy-low, route:debug-interactive, route:debug-urgent,
route:debug-high, route:debug-low, route:coord-high,
route:explore-hard, route:research-hard, route:plan-hard,
route:code-hard, route:review-chunk, route:review-chunk-low,
route:review-chunk-high, route:review-chunk-urgent,
route:review-chunk-interactive, route:review-chunk-hard`.

Anchor definitions — exactly five, all actual YAML (not comments):
`litellm_params: &leg-fast` (`:402`), `model_info: &mi-fast-1m` (`:408`),
`litellm_params: &leg-smart` (`:580`), `model_info: &mi-smart-524k`
(`:586`), `litellm_params: &leg-smart-live` (`:614`). Correction to the
ask: **no `&mi-smart-*` is consumed anywhere** — `&mi-smart-524k` is
defined only and has **zero** `*mi-smart-524k` refs (its lane row keeps
its own literal `model_info` block, `:586-588`); likewise `&leg-smart`
has **zero** `<<: *leg-smart` merges. Both are orphan definition sites
on the parked `lane:swift-flash-tp2-524k` row.

### 2. Fast / Smart tier rows and the lane rows

`Fast` (`:401-410`) is the ONLY anchor-definition site for the Fast leg:
`litellm_params: &leg-fast` = `hosted_vllm/swift-qwen4-35b-tp1` @
`http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1`,
`api_key: none`, `timeout: 7200`, `stream_timeout: 7200`; `model_info:
&mi-fast-1m` = `max_input_tokens: 1048576`, `supports_reasoning: true`.

`Smart` (`:416-423`) does **not** merge `*leg-smart-live` — it duplicates
the q8 bytes literally (`hosted_vllm/muse-glimmer-30b-i8` @
`gpu-radiance-glimmer-q8-tp2...:8000/v1`, `api_key: none`, both timeouts)
and only shares `model_info: *mi-fast-1m`. Consequence for any backend
move: editing the `&leg-smart-live` definition site moves the 36 route
rows only; the `Smart` row needs its own edit. The `&leg-smart-live`
definition site is the `lane:glimmer-q8-tp2-1m` row itself (`:613-622`,
identical bytes, literal `model_info` 1048576).

Lane rows (all literal params, `api_key: none`, both timeouts, except
where noted): `lane:flash-tp1-524k` (`:474`, qwen3.8-flash-next-tp1,
524288), `lane:flash-tp2-524k` (`:508`, qwen3.8-flash-next-tp2, 524288),
`lane:swift-tp1-1m` (`:529`, swift-qwen4-35b-tp1, `model_info:
*mi-fast-1m` back-ref), `lane:swift-tp2-1m` (`:546`, swift-qwen4-35b-tp2,
1048576), `lane:swift-flash-tp2-524k` (`:579`, `&leg-smart` /
`&mi-smart-524k`, 524288), `lane:glimmer-q4-tp2-1m` (`:600-609`,
`hosted_vllm/muse-glimmer-30b-i4r` @ `gpu-radiance-glimmer-q4-tp2`,
literal `model_info` 1048576 — **no anchor of any kind**),
`lane:glimmer-q8-tp2-1m` (`:613-622`, above). `vision` (`:1310-1313`)
merges `*leg-fast` + `*mi-fast-1m`. The bare `muse-glimmer-30b-i8` row
(`:1331-1338`) is a third q8 consumer: literal params with only
`model`/`api_base`/`api_key` — **no `timeout`/`stream_timeout`** —
literal `model_info` 1048576, no anchor, no alias key, no chain role.
Other bare rows: `qwen3-embedding-0.6b` (`:1257`, no `model_info`),
`whisper-large-v3` (`:1270`, no `model_info`), `swift-spellbreaker-q6k`
(`:1290`, no `model_info`).

`router_settings` (`:247`): `routing_strategy: simple-shuffle` (`:248`);
`context_window_fallbacks` is exactly 3 lane hops (`:318-320`):
`lane:swift-flash-tp2-524k`, `lane:flash-tp2-524k`,
`lane:flash-tp1-524k` -> `lane:swift-tp1-1m`. `model_group_alias`
(`:334-368`) is exactly **4 keys** (the comments call them "trio" keys,
the count is 4): `qwen3.8-flash-next-tp1 -> lane:flash-tp1-524k`,
`qwen3.8-flash-next-tp2 -> lane:flash-tp2-524k`,
`swift-qwen4-35b-tp1 -> lane:swift-tp1-1m`,
`swift-qwen4-35b-tp2 -> lane:swift-tp2-1m`.

Stale comments claiming Smart rides q8 / flash-tp2 (dated history, not
current truth — all superseded by the ROUND-6 follow-up at `:610-614`
and `:411-415`): `:487` ("this row now carries the &leg-smart-live
anchor" on flash-tp2), `:494` ("&leg-smart-live stays on the Smart tier
row"), `:503-507` (C19 definition-moved note), `:664-673` (route-surface
block still naming `lane:flash-tp2-524k` as the Smart leg). Current-truth
comments are `:377-379`, `:395-399`, `:411-415`, `:610-614`.

### 3. How config renders and the checksum annotation

`templates/configmap-litellm.yaml` (28 lines): static `litellm-config`
ConfigMap, `namespace: default`, `data.config.yaml` built as
`deepCopy .Values.config`, with two parent-side injections —
`database.enabled` sets `general_settings.store_model_in_db: true`
(`:22-24`), and `mcpServers` is set as the top-level `mcp_servers` key
(`:25-27`) — then `{{ $cfg | toYaml | nindent 4 }}` (`:28`). Anchors
never reach the render: Helm resolves them at values load, `toYaml`
emits concrete rows (pinned by `test_tier_authoring.py` T2, `:50-63`).
The root `config: &litellmConfig` anchor (`values.yaml:137`) feeds the
checksum source `app-template.configChecksumSource`
(`:1367-1370`: `config: *litellmConfig`, `mcpServers:
*litellmMcpServers`, `database: *litellmDatabase`), and the pod
annotation `checksum/config: '{{ list .Values.configChecksumSource.config
.Values.configChecksumSource.mcpServers .Values.configChecksumSource.database
| toYaml | sha256sum }}'` (`:1412`) sits in
`app-template.defaultPodOptions.annotations` with `reloader.stakater.com/auto:
"true"` (`:1396`) and the D-8 scrape pair. The controller is
`strategy: RollingUpdate`, `maxSurge: 1`, `maxUnavailable: 0`
(`:1414-1427`), so a config byte change rolls the pod. Caveat, in-file
at `:1357-1366` and `:1401-1412`: a runtime seat override
(`services/gpu/prod/values.yaml:1338-1339` sets `database.enabled: true`)
lands on the ROOT map only and is invisible to the subchart checksum —
that flip rolls only via the Secret `DATABASE_URL` leg + reloader.

### 4. Test surface and baseline

`charts/litellm/tests/`: `airouter_testlib.py` (949 lines, shared
helpers — canonical render is `helm template litellm charts/litellm` with
`CANONICAL_SETS` at testlib `:60-69`, four `bitwardenIds.*=test-uuid`
sets; `helm_available()` / `deps_ready()` gate every render-gated test,
`deps_ready` requiring `charts/litellm/charts/app-template-*.tgz`),
`test_alias_surface.py` (2803 lines), `test_fallback_chain.py`,
`test_render.py`, `test_config_golden.py`, `test_uniqueness.py`,
`test_tier_authoring.py`, `test_ad388/401/403` row suites, and the four
`test_ad437_*` files (`c05_restructure`, `c09_rung_revert`,
`c11_owner_floor`, `c14_alias_f4`). Run per-directory with the helm
PATH recipe: `export PATH=$HOME/.local/bin:$PATH` then
`python3 -m pytest charts/litellm/tests/ -q` (helm v3.16.4 at
`~/.local/bin/helm`, pytest 9.1.1). Without the dep tgz every
render-gated test skips with "app-template dependency missing".

Baseline on this branch (run this session): **5 failed / 40 passed /
65 skipped, 110 collected** — prior figure CONFIRMED. The 5 failures:
`test_ad401_rows.py::test_golden_carries_ad401_rows` (reads the gpu
roster, wants exactly 1 lane staging `nemochonk-nano-iq8r.rad`, found 0
— unrelated to Smart/Fast), `test_mcp_surface.py` x2 and
`test_render.py::test_ac2_no_override_sentinels_in_render` (all
`helm template` rc=1: dep tgz absent), and
`test_ad437_c14_alias_f4.py::test_c14_backend_split_reads_the_lane_rows`
— the one Smart/Fast failure: its `SNAPSHOT` leg table is pre-C23, so
22 rows mismatch (all 11 `-hard` SNAP=fast/actual=smart and all 11
`-easy` SNAP=smart/actual=fast; effort/priority/rung all match). The 65
skips are all the dep-tgz gate (incl. all 33 `test_alias_surface` and 14
`test_fallback_chain` arms).

Golden: `tests/golden/config.yaml` (33,584 bytes) + `README.md`.
Parsed-YAML comparison against the anchor-resolved current values:
91 rows, `Fast`/`Smart` rows already q8/swift, alias map and fallback
map match, but **exactly 22 rows differ — the same 11 `-easy` + 11
`-hard` rows, stale pre-C23** (prior figure CONFIRMED). The golden
equality arm itself (`test_config_golden.py:88-99`) is currently skipped
by the dep gate, so this staleness is only visible by parsing, not by a
red test today.

What pins Smart/Fast legs: `test_ad437_c14_alias_f4.py` — `SMART_LANE =
"lane:glimmer-q8-tp2-1m"` (`:43`), the 77-cell `SNAPSHOT` (effort,
priority, leg; `:50-96`), `test_c14_backend_split_reads_the_lane_rows`
(`:177-195`, reads lane-row params directly), `test_c14_effort_priority_rung_preserved_per_row`
(`:158-174`, all 77 at 1048576), alias-map-is-4-trio-keys (`:128-140`),
fallback-map-3 (`:200-207`). `test_ad437_c09_rung_revert.py` pins all
77 route rows at 1048576, exactly the 3 lane rows at 524288, and
`&mi-smart-524k` = 524288 with zero refs (`:98-111`).
`test_ad437_c05_restructure.py` pins the Experiment row on q8
(`:157-164`) and Vision on the Fast leg (`:168-178`).
`test_ad437_c11_owner_floor.py` pins the `gpu-ai` catalog at 95
(77 route + 12 trio + 4 floor + 2 tier picks Fast/Smart, `:78`).
`test_tier_authoring.py` pins anchor presence + no anchor leak into the
render. Every live `Smart=q8` assertion outside the chart:
`charts/litellm/README.md:13,19`; `.rulesync/skills/pipeline-models/SKILL.md:29,34,142`
(and its generated twin `.opencode/skills/pipeline-models/SKILL.md:33,38,146`);
`airouter_testlib.py:198,264-265,901-905` (`LANE_RENAME`,
`ROUTE_LEGS_CF205_C13`, rung overlay); the dormant `test_alias_surface.py`
tables (43 `glimmer-q8` hits — its `route_lane_v3` maps `-easy` ->
`glimmer-q8` / `-hard` -> `flash-tp1`, i.e. pre-C23, but all 33 tests
skip without the dep tgz). `.opencode/opencode.jsonc:1319-1333` Fast/Smart
picks are backend-neutral (modelID + `limit.context: 1048576` only), so
a backend move does not touch them. Stale `Smart=flash-tp2` prose
remains dated history in `pipeline-models/SKILL.md:25,205` and the C14
header (`:8-9`).