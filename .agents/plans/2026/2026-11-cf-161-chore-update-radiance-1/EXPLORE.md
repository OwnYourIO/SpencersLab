# EXPLORE — cf-161 rework run (`cf-161-chore-update-radiance-1`)

Scout grounding for the owner's 2026-11-30 in-session ask: keep `gpu-radiance` (fn) on kv
**i8** and ADD a sixth release `gpu-radiance-long-context` serving
`qwen3.8-flash-next-radiance-long-context` on kv **i4r**, context "512k (or whatever
ROPE 2.0 gives us)". Facts only, each with its evidence; no design here.

Baseline: branch `cf-161-chore-update-radiance-1` @ `ba51d9788` (run 0 merged via
`72786da8e`; run 0 = commits `c6367be2d`…`6952a9449`). Five radiance releases ship today.

## 1. The fn lane's current block (`services/gpu/prod/values.yaml`)

- Appset roster entry `charts.radiance` :155-157 — `namespace: default`,
  `ServerSideApply: "false"`, NO `chart:` key (self-named first release; the Application
  name derives `serviceName+appName` = `gpu-radiance`, :148-151 — a drift breaks the
  peers hop silently).
- Peers hop `llama-swap.peers.radiance` :612-621 —
  `proxy: http://gpu-radiance.default.svc.cluster.local:8000` (no `/v1`),
  `models: [qwen3.8-flash-next-radiance]`, timeouts 1800/30,
  `filters.setParams."priority?": 5` (fn's own default class, higher-wins).
- Lane subtree `radiance:` :1385 (header prose :1359-1384 — DATA-vs-FORM split law).
  - `modelPath: /models/radiance/qwen3.8-next-flash-iqr-v4.rad` :1414; pack ledger
    :1387-1413 (HF `StillDeadcode/qwen3.8-next-flash-iqr-v4`, 121,678,372,864 B /
    113.32 GiB, lfs `25aff8c9…`, ungated).
  - `radianceFetch` :1428-1431 (`lfsSha` / resolve `url` / `marker:
    /models/radiance/.staged-$LFS_SHA`).
  - `guaranteedMemoryGi: 110` :1524 (owner-ledger prose :1432-1523 incl. the cf-160 Q9
    139.7/137.5/112.5 re-derivation and the cf-161 C04 two-pool annotation);
    `cpuCores: 8` :1535.
  - `controllers.radiance.replicas: 1` :1541 — fn is the ONLY lane UP in git.
  - Authored env :1614-1668 (twelve entries): `RADIANCE_MODEL_PATH` :1615-1616,
    `RADIANCE_KV_CACHE_DTYPE "i8"` :1617-1618 (required input, no shipped default),
    `RADIANCE_SERVED_ID qwen3.8-flash-next-radiance` :1619-1620, `RADIANCE_TP "2"`
    :1621-1622, `RADIANCE_TP_WIRE wht6` :1623-1624, `RADIANCE_MAX_MODEL_LEN "262144"`
    :1648-1649 (PROVISIONAL D5/D9 note :1625-1647 — 200000 was the one measured value),
    `RADIANCE_HOST_POOL_MIB "24576"` :1650-1654 (MODEL TOTAL under 2.0 semantics, R5),
    `RADIANCE_GPU_HEADROOM_MIB "96"` :1655-1656, `RADIANCE_PREFIX_CACHE_MIB "4096"`
    :1657-1658, `RADIANCE_PLACEMENT expert_tiered` :1659-1660,
    `RADIANCE_NGRAM_PLACEMENT disk` :1661-1662, `RADIANCE_NUM_SPECULATIVE_TOKENS "3"`
    :1663-1664, `RADIANCE_MAX_NUM_BATCHED_TOKENS "2048"` :1665-1666,
    `RADIANCE_CHECKPOINT_INTERVAL "4096"` :1667-1668. NO `RADIANCE_MAX_NUM_SEQS` line
    anywhere in the fleet (every lane rides the FORM fallback 8 — receipt_gate.py:34-38).
  - `resources` :1713-1720 — cpu "8", **memory 110Gi/110Gi**, **amd.com/gpu-r9700
    "2"/"2"** (quoted pair, Guaranteed QoS). "Host pool" = the expert-tier host-RAM
    knob in env (24576), not a resource.
- Fleet-count prose today: `charts/radiance/templates/NOTES.txt` :54-58 (five-lane
  fleet list incl. "kv i8"/"kv i4r" tags), :78-94 (CLAIM MATH — "Three releases are
  TP2 … at most one TP2 UP", :96-103 MEMORY MATH); `.agents/notes/
  radiance-multi-instance-roster.md` (six-claimant claim table: five radiance releases
  + parked strata, strata verified ABSENT from the gpu pool); lane-header comments
  (pair table :1670-1683; the C04 pool annotations at :1512-1523, :1839-1847).

## 2. The template to copy — run 0's fifth-lane commit `c1a84944f`

`git show c1a84944f --stat` — 12 files, +369/−52. Full surface set, classified:

**PER-LANE surfaces (each gains one new instance for the flash sibling):**
1. Appset roster entry — values.yaml :197-209 (`radiance-q27-i4r:` +
   `namespace/ServerSideApply/chart: radiance` — the `chart:` key is what lets one chart
   dir render a sixth release; branch is `charts/base/templates/appset-charts.yaml`
   hasKey-"chart" path, cited at values :161-165).
2. Peers hop — values.yaml :707-744 (comment block + 10-line `peers.radiance-q27-i4r`
   entry, floor 1).
3. Lane subtree — values.yaml :2395-2535 (~140 lines: anti-duplication header, pack
   ledger + PACK-SKIP paragraph, `radianceFetch`, `replicas: 0` RESTING, 7-entry env,
   resources).
4. Catalog trio — `.opencode/opencode.jsonc` (+47): ladder comment + three rows
   `qwen3.8-27b-radiance-i4r{,-urgent,-low}` :906+ (shared modelID, `body.priority`
   = class, `limit.context: 262144`).
5. Evidence fixture — `charts/llama-swap/tests/evidence/
   radiance-q27-i4r-peers-expected.yaml` (D13 per-peer-key SINGLE source; test-session
   authored, dev conforms values to it, never reverse). NOTE: it landed in commit
   `57249dd8b` (C02), not in `c1a84944f`.
6. Golden render — `charts/llama-swap/tests/golden/gpu.config.yaml` +10 (the new hop
   in the rendered router config; peers appear :803+).
7. CI per-lane step — `.github/workflows/radiance-render-tests.yaml` +10, at :101-104:
   `python3 -c … d.get('<lane>')` extract + `helm template gpu-<lane> charts/radiance
   -f …` — the file's existing per-lane pattern verbatim (reviewer-approved
   out-of-scope deviation, commit message).
8. Roster note row — `.agents/notes/radiance-multi-instance-roster.md` +33 (lane row +
   acceptance bar publication). Boot-runbook touch `radiance-q27-boot.md` +5 was a
   one-off mislabel fix, not a per-lane template.

**FLEET-COUNT surfaces (EDITED, not added, when cardinality 5→6):**
1. `charts/radiance/tests/radiance_testlib.py` +20 — the lane spec dict `LANES` :910-953
   (+ per-lane constant block like `Q27_I4R_*` :860-892), `NEW_LANE_NAMES` :954,
   `LANE_KV_AUTHORED` :960-969 (assert :968), `TP1_LANE_NAMES`/`TP2_LANE_NAMES`/
   `LANE_POOL_CLAIM` :983-989 (assert :989).
2. `charts/llama-swap/tests/llama_swap_testlib.py:960` `RESTING_RADIANCE_LANES` (not in
   this commit's stat but the single authority — see §3).
3. `charts/radiance/templates/NOTES.txt` +45 — five-lane fleet list + at-most-one-TP2-up
   claim math.
4. `charts/radiance/tests/test_resting_lanes.py` +13 — legs auto-parameterize over
   `NEW_LANE_NAMES` (:60, :142, :159, :195); a new lane spec flows in, the +13 was
   spec-shape specifics.
5. `charts/llama-swap/tests/test_flashnext_blast_radius.py` +20 — the peers wave set is
   `{"radiance","radiance-q27","strata"} | RESTING_RADIANCE_LANES` :348, per-lane leg
   :354; cardinality authority comment :344-346 ("a hardcoded hop list here drifted the
   moment C03 homed the sixth key").
6. `tests/pipeline-models/surface.sh` +14 — M9 five-trio freeze (:166-169; freeze-base
   law :997-1013 — "a seventh row refuses" :1033; `ACCEPTED_LOW_TIES` :1544-1547; M8
   fail text names the five-trio ladder :1042).
7. `tests/services/radiance-relocation.sh` +19 — `TABLE` lane facts + `POOL_BY_LANE`
   :176-178, p1..p8 legs (WANT loop :47), render leg p8 "renders exactly the five"
   (header :21-22).
8. `tests/notes/radiance-roster.sh` — SIX-claimant grammar (:5-7 re-freeze line names
   the sixth claimant; :230,:284 legs) — a sixth radiance release makes SEVEN claimants
   and re-pins both the note and this grammar.

## 3. Authorities the test bed treats as single-home

| Authority | Home | Consumed by | Sixth-release effect |
|---|---|---|---|
| `RESTING_RADIANCE_LANES` | `charts/llama-swap/tests/llama_swap_testlib.py:960` (`("radiance-flash-tp1","radiance-q27-tp2","radiance-q27-i4r")`) | `test_catalog_contract.py:234`, `test_config_parity.py:405`, `test_flashnext_blast_radius.py:248/348/354`, `test_strata_wiring.py:229` | joins ONLY if the new lane rests at 0; a live (replicas 1) lane does NOT join (fn isn't in it) and instead needs the wave literal + fn-adjacent legs revisited |
| `LANES`/`NEW_LANE_NAMES`/`ALL_LANE_NAMES` | `charts/radiance/tests/radiance_testlib.py:910/:954/:967` | every `charts/radiance` suite leg (`test_resting_lanes.py` etc.) | add the lane spec + constants block |
| `LANE_KV_AUTHORED` | same file :960 (assert :968) | C02 model-parity/`:?`-guard legs | must gain the lane → "i4r" (or its ruled value) |
| `LANE_POOL_CLAIM` + `TP1_LANE_NAMES`/`TP2_LANE_NAMES` | same file :983-988 (assert :989) | `test_c03_generic_shell.py:82/530/689`, `test_resource_name_identity.py:156/179/207`, `test_resting_lanes.py:213-216`, `radiance-relocation.sh:174` (bash twin law) | new lane picks exactly one pool row |
| catalog ladder prios | per-lane `*_CATALOG_PRIOS` constants (`radiance_testlib.py:846`, `:884`) + `tests/pipeline-models/surface.sh` M8/M9 (CTX_CATALOG :930, freeze :997-1013, `ACCEPTED_LOW_TIES` :1544) | catalog rows in `.opencode/opencode.jsonc` | sixth trio extends the ladder downward (current urgent floors 9/8/7/6/5, defaults 5/4/3/2/1; low ties are NAMED pairs — fn1↔27b-tp2-1, q27-0↔i4r-0) — a sixth rung is a D-22-style ladder ruling |
| fleet cardinality | `receipt_gate.py:67-74` `LANES` tuple ("a lane-count change lands in both" :62-63), blast-radius wave :348, relocation p1..p8 :47, roster six-claimant grammar :5-7/:230/:284, NOTES :54-58/:78-94 | — | all five carriers count 5 today; 6 edits each |

## 4. Catalog/peers wiring for a NEW served id

- Peers: ONE hop per release under `llama-swap.peers` (values.yaml :557-744 — today 6
  legs: 5 radiance hops + the cross-cluster strata hop :558-571). Hop shape: cluster-DNS
  proxy with NO `/v1`, `models:` = the lane's one served id explicitly, timeouts
  1800/30 cloned, `setParams."priority?"` floor = the lane's own default class (ranks
  never stolen, D54 law :644-649). Ids stay OUT of the outer matrix/models (peers are
  solver-invisible).
- Evidence: each lane has its own `charts/llama-swap/tests/evidence/<lane>-peers-
  expected.yaml` (5 radiance files exist: `radiance`, `radiance-q27`,
  `radiance-flash-tp1`, `radiance-q27-tp2`, `radiance-q27-i4r`). D13 law: authored by
  the TEST session; dev conforms values to the file; siblings byte-untouched;
  `models_states` is append-only history, seeded one-id list (i4r file, header +
  footer `models_must_include/models_allowed/models_states`).
- Catalog trio: three rows per lane in `.opencode/opencode.jsonc` gpu-ai provider —
  fn :727-745 (9/5/1), q27 :783-801 (8/4/0), flash-tp1 :838-856 (7/3/2), q27-tp2
  :859-877 (6/2/1), q27-i4r :906+ (5/1/0). All rows `limit.context: 262144` (D27/D47:
  the trained window the client budgets against; re-pinning is an owner act,
  surface.sh:940).
- The router chart `charts/llama-swap/values.yaml` carries NO per-lane radiance entries
  (single comment :1368) — hops come entirely from the service values; the golden
  `charts/llama-swap/tests/golden/gpu.config.yaml` (:803+ peers) is the render witness.
- New id = new trio + new hop + new evidence file + golden grows; M9's frozen delta
  ("added == the six C05 rows exactly, a seventh row refuses") must be re-frozen to
  admit the sixth trio (surface.sh :1011-1013 precedent — the U-6 re-freeze).

## 5. Long-context knobs in the tree

- **No RoPE/YaRN knob exists anywhere in the serve path.** `grep -w rope|yarn` over
  `charts/radiance/**` → zero hits. The only rope machinery is in the CONVERSION
  scripts `charts/llama-swap/scripts/conversion/base.py:1472-1472` (yarn →
  GGUF RopeScalingType) and `qwen.py:640/831/899-900` (rope_parameters/sections read at
  .rad conversion time) — a packaging-time converter, not a serve-side setting.
- The serve FORM (`charts/radiance/values.yaml`): required-env guards :242-246
  (MODEL_PATH/SERVED_ID/TP/MAX_MODEL_LEN/KV_CACHE_DTYPE); opts arms :275-293
  (tp-wire, host-pool-mib, kv-resident, prefix-cache-mib, placement, ngram-placement,
  num-speculative-tokens, max-num-batched-tokens, checkpoint-interval) +
  memory.gpu-headroom-mib :298-301; rendered config :320-329 — `max-model-len` :326,
  `max-num-seqs: ${RADIANCE_MAX_NUM_SEQS:-8}` :327 (fallback digit lives in the printf
  FORMAT deliberately), `kv-cache-dtype` :328. A context raise TODAY = a per-lane
  `RADIANCE_MAX_MODEL_LEN` value change; any engine-side rope-scaling key would need a
  NEW opts arm in the FORM (chart change + every lane's absence-law re-checked).
- What a context raise touches:
  - `receipt_gate.py`: `EXPECTED_SERVED = 262144` :78; receipt block hard-codes
    `want=262144` :168-171 ("262144 on ALL FIVE lanes post-C02 — the context move stays
    uniform" :138); item 6 prefix-tier warning expected at 262144 :214-220; item 9
    near-262144 session :108/:243. A lane at a DIFFERENT context collides with this
    fleet-uniform gate.
  - Receipt-gate digit law: seqs regexes `_SEQS_{EXPANSION,LITERAL,YAML_EXPANSION,
    YAML_LITERAL}_RE` :297-300 read ONLY `--max-num-seqs`/`max-num-seqs` shapes (argv +
    YAML eras); two distinct digits readable in the FORM bytes = REFUSAL — the guardrail
    prose at `charts/radiance/values.yaml:271-274` forbids spelling the seqs key beside
    a bare digit in FORM comments. No other config line is digit-read.
  - `radiance_testlib.py` profiles: fn `"--max-model-len": "262144"` :183, q27 :399,
    `Q27_CTX` :474, TP-lane derivations :1302-1372 ("context by derivation, no second
    decision" — the same law the i4r lane carried at values :2462-2470).
  - `tests/pipeline-models/surface.sh`: every radiance catalog row pinned to
    `limit.context 262144` (`CTX_CATALOG` :930, assert :940; M3 :541) — a 512k-class row
    collides with the D27-protected uniformity and is an owner-level re-pin.
  - `tests/notes/radiance-runbook.sh:315` plants `{"RADIANCE_MAX_MODEL_LEN": "999999"}`
    → wants 999999 in the composed config (the env→config witness leg).
  - Per-lane PROVISIONAL context comments (values :1625-1647 fn, :2195-2220 flash-tp1,
    :2352-2369 q27-tp2) and `charts/radiance/tests/evidence/pre-move-render-*.yaml`
    (frozen history, never edited).

## 6. Pool/claim math today

- Post-C04 claims (values.yaml): **r9700 (2-card pool, claim "2")** = fn :1716/:1720,
  `radiance-q27-tp2` :2390/:2394, `radiance-q27-i4r` :2531/:2535. **w7900 (1-card pool,
  claim "1")** = `radiance-q27` :2062/:2066, `radiance-flash-tp1` :2264/:2268.
- Law locations: at-most-one-TP2-up — NOTES.txt :78-83, q27-tp2 replicas prose
  :2298-2313, i4r hop comment :733-734, testlib :974-982; at-most-one-TP1-up — NOTES.txt
  :84-90, flash-tp1 replicas prose :2135-2141, q27 header :1839-1847; per-lane pool map —
  testlib `LANE_POOL_CLAIM` :985 + relocation `POOL_BY_LANE` :176-178 (bash-twin law
  :172-175); roster T5 claim-math-parity leg (radiance-roster.sh :41-49).
- Host-RAM figures a SECOND 110Gi-class flash lane collides with: Q9 premise ~139.7 GiB
  total / ~137.5 allocatable-class / ~25 GiB resident / ~112.5 usable for one big GPU pod
  (values :1494-1511); the pair row **fn 110 + flash-TP1 110 + ~25 > 137.5 →
  RAM-blocked** (:1512-1523, :2141); 24Gi-lane rows (:2309-2312: 24+24+~25 ≤ 137.5
  feasible; 110+24+~25 > 137.5). Memory pairs: fn 110/110, flash-tp1 110/110,
  q27/q27-tp2/i4r 24/24. Geometry choice decides the new lane's collision: TP2 →
  claim-blocked with every r9700 lane (at-most-one-TP2-up); TP1 → claim-blocked with
  the other two TP1 lanes AND RAM-blocked with fn (110+110).
- LIVE node fact (probed this session, §7): node `gpu` capacity == allocatable memory
  `150805900Ki` (~143.8 GiB), `amd.com/gpu-r9700: "2"`, **NO `amd.com/gpu-w7900` key**,
  bare `amd.com/gpu: "2"` (the tree's gotcha-8 prose expected bare-at-COUNT-0 — today it
  reads 2). The Q5/Q6 lane-UP gate ("the node's advertisement at deploy verifies the
  pool", values :2170-2172, STATE C04 round-3 note) is NOT satisfied on the node yet.

## 7. MCP/cluster reach (correction to run 0's §9)

- This run's Code-Mode catalog DOES carry a gpu-cluster server: `readonly-gpu-kubernetes`
  (run 0 had none — run 0's FRICTION row "readonly-gpu-ai-kubernetes absent, gpu live
  state git-only" was resolved machine-locally during run 0). Probes that passed:
  `resources_list` Node (node `gpu`, Ready, k3s v1.36.5), `resources_get` Node (capacity
  above), `resources_list` Application → **all five radiance Applications + gpu-llama-swap
  exist in `default`** (gpu-radiance, -flash-tp1, -q27, -q27-i4r, -q27-tp2): run 0's fleet
  is deployed.
- No `gpu-ai` cluster server exists in the catalog (gpu/dev/grow/home/infra/media/
  monitoring/proxy-local only). `pipeline_claim`/`pipeline_status`/`pipeline_release`
  ARE mounted (Code-Mode, flat names — this scout ran none).
- Gotchas (carried): `helm` at `~/.local/bin` (export PATH); pytest runs per-directory;
  inline interpreter one-liners can hit harness matcher denials (run-0 FRICTION C04 row).

## 8. Run 0 folder — context to read (`.agents/plans/2026/2026-11-cf-161-chore-update-radiance/`)

Read order: `STATE.json` (deferred[], ledger) → plan
`2026-11-30-chore-update-radiance.md` → `DECISIONS.md` (Q1 2.4.1 :77; **Q2 i8+i4r +
in-repo acceptance, i6r fallback :79-80**; Q3 packs :81; **Q4 two-TP2-coexist :83**;
Q5 W7900 deviation :85; Q6 compute-and-go :90; Q7 route flips :94; mid-run requirement
change :99+; C04 landing :148-166) → `RESEARCH.md` (§4 dtype vocabulary, §5 pack
refusals) → `EXPLORE.md` → `FRICTION.md` → `chunks/C01..C04.md`;
`storm-runs/radiance-engine-1170-to-241-version-conversion-flag/` holds the research
evidence. `CARD.yaml` = the AD-161 card snapshot.

- `chunks/C03.md` — Review notes :98+: THE two-TP2-versions precedent (anti-duplication
  identity-fold diff `test_tp2_variants.py`, fold-witness non-vacuity fix :127, D-22
  trio 5/1/0, CI-step deviation approval, filing map :147).
- `chunks/C04.md` — the per-lane pool law + the prose-annotation class (:377, :548,
  :556, :571).
- OPEN rows this run can inherit deliberately: (1) **prose-guard test leg** — FRICTION
  open row "lane-HEADER prose is read by no test leg" (8 sites, 3 review rounds); run 0
  plan :266 rules it a follow-up card, "NOT a fold-in", because the guard's law is
  itself a tested-law decision — inheriting it needs an owner ruling. (2) FRICTION open
  row "gpu-ai cluster live state is git-only" — still true for gpu-ai (no server), stale
  for gpu (§7). Pre-existing reds to quote, not fix: `charts/amd-gpu/tests/
  test_provenance.py` calendar-shape 1F, `cf160-pointers.sh` p3, parked M8[C05].

## Unknowns that need research / web evidence (do NOT guess)

1. **RoPE/YaRN vocabulary on radiance 2.4.1**: whether the engine accepts a
   rope-scaling / yarn / factor config key at serve time, its exact name and scope (the
   FORM has none), and what "ROPE factor 2.0" yields from the trained 262144 window
   (524288? 512000? engine-rounded) — upstream radiance GUIDE/docs needed.
2. Whether scaling past the trained ceiling is legal for the qwen3.8-flash (iqr-v4)
   family — the tree only documents 262144 as trained ceiling (F1:
   max_position_embeddings 262144, rope_type default, no rope_scaling, values :1625-1628).
3. KV/pool arithmetic at a doubled context: bytes/token for i4r at 2×262144 against the
   fn pool figures (host-pool-mib 24576, prefix-cache 4096, GPU headroom) — engine cost
   model + receipt "M" bar re-derivation (receipt_gate reads M per lane).
4. Whether the M bar (≥8 sessions, D9(a)) survives a 512k-class lane at all — same
   engine-model dependency.
5. The W7900 advertisement timing (node fact is live-checkable, §7, but the pool-name
   token `gpu-w7900` vs the 7448/00 row is owner-ASSUMED per Q5 — deploy-leg verification).
6. The owner's exact target context figure — "512k or whatever ROPE 2.0 gives" resolves
   only after #1 lands.

RESULT
status: DONE
chunk: exploration
files_changed: [.agents/plans/2026/2026-11-cf-161-chore-update-radiance-1/EXPLORE.md]
commands_run: [git show c1a84944f --stat => pass, git log (i4r evidence file) => pass (landed 57249dd8b), grep passes over values.yaml/charts/tests/.github/opencode.jsonc => pass, readonly-gpu-kubernetes resources_list Node => pass, resources_get Node gpu => pass, resources_list Application => pass (5 radiance apps live), helm => not needed this session]
deviations: none (read-only throughout; only the ticket-folder EXPLORE.md written; pipeline_* registry untouched)
friction: search tool rejected two-arg namespace queries ("at most one input object") — resolution: single-string searches; run 0's FRICTION "no gpu MCP" row is now stale for the gpu cluster (readonly-gpu-kubernetes present and probed) — recorded in EXPLORE §7, run 0's file left untouched
open_questions: Needs research: yes — (1) radiance 2.4.1 serve-side RoPE/YaRN knob name + what factor 2.0 yields from 262144; (2) scaled-context legality for the flash pack; (3) i4r KV cost at ~2× context vs the pool/receipt-M bar; (4) owner's exact target figure depends on (1). Also coord-side decisions (not research): whether this run deliberately inherits the prose-guard leg (owner-gated, run-0 plan :266 "NOT a fold-in") and the sixth-rung ladder/trio ruling.
next_suggested: Route the RoPE/YaRN + KV-arithmetic questions to agent-research (storm + global-searxng) before planning; the planner can build the sixth-lane chunk shape directly from the c1a84944f surface set in EXPLORE §2.

## Live deploy receipts (2026-11-30)

Read-only probe via `readonly-gpu-kubernetes` (Code Mode), window ~21:50–21:55Z. Facts
quoted as answered; no interpretations, no mutations (readonly tier; no pod exec exists).

### 1. Node `gpu` pools + the amd-gpu plugin

- `resources_get` Node/gpu — full amd set, capacity == allocatable:
  `amd.com/gpu: "2"`, `amd.com/gpu-r9700: "2"` — **NO `amd.com/gpu-w7900` key** (corrects
  nothing; confirms §6/§7 earlier today). Memory:
  `capacity.memory == allocatable.memory == "150805900Ki"` (≈143.8 GiB — ABOVE the Q9
  premise's ~137.5 allocatable-class; the working-rule floor "allocatable < ~135 GiB"
  (values.yaml:1508-1511) is NOT tripped). cpu "16", pods "110".
- Device-plugin pods (default ns, both on node `gpu`):
  - OLD single-naming plugin STILL running: `amd-gpu-device-plugin-daemonset-4jvlj` |
    Ready 1/1 | Running | `restarts=57 (30h ago)` | age 84d. This is why the bare
    `amd.com/gpu` key reads **2**, not the gotcha-8 prose's expected present-at-COUNT-0
    (values.yaml:1706-1709).
  - NEW product-naming plugin: `gpu-amd-gpu-device-plugin-daemonset-zhb4f` | 1/1 |
    Running | `restarts=1 (5h49m ago)` | age 6h31m — restarted AFTER the ids-row
    ConfigMap landed (post run-0 merge), so it has read the current table.
  - ConfigMap `gpu-amd-gpu-amdgpu-ids` (key `amdgpu.ids`) carries BOTH rows verbatim:
    `"7551,\tC0,\tr9700"` and `"7448,\t00,\tw7900"`.
  - Fact: with the 7448 row shipped and the plugin restarted, the node STILL advertises
    no `amd.com/gpu-w7900` — the engine boot print shows why the pool can't exist on
    this VM's passed-through set: `I device: AQL backend, 2 device(s) [0:gfx1201
    1:gfx1201]` (two R9700s) plus `card 0000:00:01.0 not serving 0x1af4:0x1050 ...
    driver virtio-pci` (virtio display GPU). No 7448 card is visible to the node.

### 2. Applications (default ns) — `resources_get` per Application

```
gpu-radiance           sync=OutOfSync health=Healthy opPhase=Succeeded
gpu-radiance-q27       sync=Synced    health=Healthy opPhase=Succeeded
gpu-radiance-flash-tp1 sync=Synced    health=Healthy opPhase=Succeeded
gpu-radiance-q27-tp2   sync=Synced    health=Healthy opPhase=Succeeded
gpu-radiance-q27-i4r   sync=Synced    health=Healthy opPhase=Succeeded
gpu-llama-swap         sync=Synced    health=Healthy opPhase=Succeeded
```
- fn app detail: `operationState.message: "successfully synced (all tasks run)"`,
  `syncResult.revisions: ["72786da8e4f4d143c265503998e5e08d613829cc", …]` (= run 0's
  merge commit — the merge DID apply on-cluster), `health.lastTransitionTime:
  2026-11-30T16:22:07Z`. Current drift: `status.resources` names exactly one
  OutOfSync child: `Deployment/gpu-radiance` (ConfigMap + Service Synced). The live
  Deployment image equals the chart pin (`docker.io/stilldeadcode/radiance:2.4.1`,
  values.yaml:426-428; init `curlimages/curl:8.23.0`; generation==observedGeneration==9)
  — the OutOfSync FIELD itself is not readable from the k8s API. Owner diff line:
  `argocd app diff gpu-radiance` (App lives in namespace `default`).
- Router pods: `gpu-llama-swap-f8df6cd6-ft2jb` | 1/1 | Running | restarts=0;
  `gpu-llama-swap-f8df6cd6-4lbm6` | 0/1 | **Completed** | restarts=0 (a same-replica
  terminated pod object beside the running one).

### 3. fn pod `gpu-radiance-6fc9dcff49-dgwmg` — RUNNING + SERVING on 2.4.1 (not refused)

- Phase `Running`, Ready 1/1, restarts 0; initContainer `radiance-fetch` terminated
  exit 0 at `2026-11-30T16:20:50Z`; serve container `radiance` started
  `2026-11-30T16:21:02Z`; image `docker.io/stilldeadcode/radiance:2.4.1`; PVC
  `llama-swap` + ConfigMap `gpu-radiance` + shm(emptyDir Memory 2Gi).
- FORM echo (log line 1): `radiance serve: rendered /tmp/radiance.yaml for model
  /models/radiance/qwen3.8-next-flash-iqr-v4.rad — exec radiance --config
  /tmp/radiance.yaml` — the 2.4.1 engine ACCEPTED `--config` and booted; no refusal
  lines anywhere in the 882-line log (grepped config/refus/error/Unknown/scope).
- `I STARTUP REPORT -- radiance 2.4.1` echoes EVERY lane input with its rendered-config
  scope — key lines quoted:
  `--model /models/radiance/qwen3.8-next-flash-iqr-v4.rad [models.qwen3.8-flash-next-radiance.model]`,
  `--tp 2`, `--tp-wire wht6`, `--p2p through pinned host memory [auto]`,
  `--max-num-batched-tokens 2048`, `--max-num-seqs 8 [models…max-num-seqs]`,
  `--max-model-len 262144 [models…max-model-len]`, `--gpu-headroom-mib 96
  [memory.gpu-headroom-mib]`, `--kv-cache-dtype i8`, `--host-pool-mib 24576`,
  `--ngram-placement disk`, `--prefix-cache-mib 4096`, `--placement expert_tiered`,
  `--checkpoint-interval 4096`, `--num-speculative-tokens 3`, `--host ::`, `--port 8000`,
  `--served-model-name qwen3.8-flash-next-radiance`, `150 options at their default
  (-v lists every option; /diagnostics carries them all)`.
- Model acceptance + printed context: `I model qwen3.8-flash-next-radiance: loading on
  card(s) 0,1` and `I model: qwen4exp  arch=qwen4exp  quant=bf16  48 layers  262144 ctx`.
- Server up: `I server: listening on http://:::8000 (16 threads, up to 128)`.
- Serving evidence (request lines, ongoing): `I req chatcmpl-… model=qwen3.8-flash-next-radiance …
  finish=tool_calls prompt=… 117.1 tok/s …` — served id confirmed in traffic.
- POOL-BACKS RECEIPT (the D9(a) line): `I kv: the pool backs 59% of the worst case
  (8 sequences all at 262144 tokens), 4.7 full-length sessions; a larger
  --host-pool-mib gives the cache more` — N% = 59, printed M = **4.7** against the
  configured `--max-num-seqs 8`. Per the bar quoted in the tree (values.yaml:1639-1643
  D9(a): "M >= 8 is the pass bar … M < 8 is the refutation"), this print is the M < 8
  class. Routing that fact (refutation vs receipt re-read) is coord/owner, not scout.
- Related measured figures from the same print (raw material for the long-context/i4r
  arithmetic): `I kv: the cache can grow to 9.52 GiB a card -- 1233380 tokens of
  context, 4.7 sessions at 262144, 7.36 KiB a token at kv-cache-dtype i8`; VRAM per
  card `claimable 30.02 GiB`, `experts 17.30 GiB 64%`, `kv cache 9.52 GiB 36%`;
  `I load: … 68.67 GiB placed`, `47.68 GiB of the container stays page-cached` (ngram).
- Boot warnings quoted (not fatal — server came up): `W device: no peer-to-peer access
  between cards 0->1, 1->0 … collectives exchange through pinned host memory`;
  `W tp wire: LOSSY (--tp-wire wht6) at 128 KiB a message and above …`; `kernel plugin
  'libhalo'/'libr3d' … declines this machine` (no gfx1201 code); `W[0] device: the
  pinned range 0x… (12.59 GiB) could not be locked against swap (mlock2: Cannot
  allocate memory), RLIMIT_MEMLOCK is 8.00 MiB; pinned ranges past the limit stay
  swappable … Docker: --ulimit memlock=-1` — a live limit the pod spec does not set;
  during serving: recurring `W kv tiers: 2224 entries … host tier (--prefix-cache-mib,
  4.00 GiB, 284812 tokens) is full …` (the 4 GiB Wilde tier saturating under real
  traffic, the D9/RQ1 caveat class).

### 4. The other four lanes — 0 replicas confirmed on-cluster

`resources_get` Deployment (default ns): `gpu-radiance spec.replicas=1 status={replicas:1,
ready:1, available:1}`; `gpu-radiance-q27`, `gpu-radiance-flash-tp1`, `gpu-radiance-q27-tp2`,
`gpu-radiance-q27-i4r` all `spec.replicas=0` with empty status; the pod list carries NO
pod for any of them (only pod matching /radiance/ is the fn one).

### 5. Served id + context as advertised by the logs

`--served-model-name qwen3.8-flash-next-radiance` (startup echo) and
`model=qwen3.8-flash-next-radiance` (request lines); context printed 262144 — the repo's
PROVISIONAL ctx figure at values.yaml:1648 is now BOOT-WITNESSED at 262144 (D9's
"adjudicator" print exists; whether it PASSES its M bar is the §3 fact above). No HTTP was
attempted (out of scope); `/diagnostics` per receipt ITEM1 stays an owner-run command:
`kubectl -n default exec gpu-radiance-6fc9dcff49-dgwmg -- curl -s localhost:8000/diagnostics`
(pod exec is not available at any agent tier — owner runs it).

### Verdicts (one line each)

- w7900 advertised? **NO** — ids-row shipped + plugin restarted, node still exposes only
  `amd.com/gpu-r9700: 2` (+ bare `amd.com/gpu: 2` from the 84-day-old old-name plugin);
  no 7448 card is visible to this VM at all. The Q5/Q6 pool premise stays unmet → TP1
  lanes cannot schedule (a TP1 claim pends on a key that does not exist).
- apps synced/healthy? **5 of 6 Synced+Healthy; `gpu-radiance` OutOfSync (drift =
  `Deployment/gpu-radiance`) yet Healthy**, last sync op Succeeded AT run 0's merge
  revision 72786da8e — run 0's merge IS on the cluster.
- fn serving or refused? **SERVING** — 2.4.1 accepted `--config`, full STARTUP REPORT,
  listening :8000, live traffic at 76–171 tok/s; but the pool-backs print says **4.7 < 8**
  (the D9(a) bar), plus an RLIMIT_MEMLOCK pin failure warning and prefix-tier-full
  warnings to price.

## Model-dir sharing scout (2026-12-02, post-final-review owner ask)

Owner question grounded, facts only: can the radiance lanes' models dirs be shared via a
hostPath / local-path style mount instead of each lane carrying its own copy? Baseline:
this worktree `cf-161-chore-update-radiance-1` @ `6fd798141`. Citations: file:line for
repo reads, `LIVE:` for readonly-gpu-kubernetes reads taken this session (no writes, no
exec — no tier grants exec).

**HEADLINE FACT (premise correction):** the "each lane carries its own copy" premise is
FALSE at the volume layer TODAY. All seven radiance releases already mount ONE shared PVC
(`llama-swap`, ns `default`) at `/models`, and the four flash lanes already point at the
SAME file path with the SAME lfsSha — one physical pack, one marker, four readers. The
sharing the ask contemplates is the shipped shape; the per-release bytes are only the
fetch/serve ConfigMap and the lane env. Evidence in §1 and §4.

### 1. How a radiance models dir is built and mounted TODAY (charts/radiance)

- The chart is a pure app-template shell (dependency `charts/app-template-5.0.1.tgz`;
  `templates/` holds only `NOTES.txt`) — ALL volume machinery lives in values.
- **The models volume is ONE existing-claim persistence entry:**
  `persistence.models.existingClaim: llama-swap` — `charts/radiance/values.yaml:657-658` —
  a LITERAL claim name (no release prefix), mounted per actor: serve container
  `/models` `readOnly: true`, `radiance-fetch` init `/models` writable (:659-665). The
  header calls it "the shared models claim" (:19) and the entry comment: "the EXISTING
  500Gi llama-swap claim, mounted per ACTOR … RWO same-node multi-attach is the lab's
  single-node pattern (vllm/strata/llama-swap all already ride this claim)" (:648-656;
  the 500Gi figure is the gpu-ai era — on gpu it is the 300Gi claim, §2/§4).
- The chart creates NO PVC: app-template "renders no PVC for existingClaim entries"
  (law stated at `charts/vllm/values.yaml:563-564`); the claim is created by the
  llama-swap chart — `charts/llama-swap/templates/pvc-llama-swap-default.yaml:1-13`
  (name `llama-swap`, ns default, ReadWriteOnce, size
  `{{ .Values.modelsPvcSize | default "300Gi" }}`; `charts/llama-swap/values.yaml:8-10`
  — gpu rides 300Gi, gpu-ai overrode 500Gi).
- Other volumes: `radiance-fetch-script` ConfigMap (the whole-ConfigMap carrier,
  values.yaml:671-681) and `shm` emptyDir medium Memory 2Gi (:688-693). No other volume
  exists on the pod.
- **No hostPath/local-path/modelsHostDir anywhere in this chart, and the absence is
  test-pinned:** `charts/radiance/tests/test_render.py:64-78` ("hostPath volumes rendered
  … the named pool makes kfd/dri hostPaths obsolete (and illegal)") and :252; the Q7
  comment `charts/radiance/values.yaml:694-697`. Repo-wide grep: `modelsHostDir` → zero
  hits; `RADIANCE_HOME` → zero chart hits (§5); `/.vllm` → zero hits.
- **Fetch/seed init:** `initContainers.radiance-fetch` = `curlimages/curl:8.23.0`
  (BusyBox-applet premise pin, values.yaml:568-597), runs the chart-owned fetch FORM
  `fetch.sh` (:153-196): scalars PACK/LFS_SHA/URL/MARKER substituted from lane values
  (:159-162), loud guard on empty scalars (:163-166), marker-skip when marker+pack
  present (:168-171), `curl --continue-at -` resume with rc 33 tolerated (:173-182),
  `sha256sum` equality gate against `lfsSha` (:190-194), `touch "$MARKER"` ONLY on a
  match (:195). Resource budget 1000m/2Gi (hash is single-core busybox, :603-624).
- **Serve FORM model-path:** required env guard `RADIANCE_MODEL_PATH` (:242), rendered as
  the `models.<served-id>.model:` byte (:341-342); the lane authors the env in its
  services block (D43 law).
- **Sizes:** flash pack `qwen3.8-next-flash-iqr-v4.rad` = 121,678,372,864 B (113.32 GiB),
  lfs `25aff8c9…`, ungated — ledger at `services/gpu/prod/values.yaml:1505-1514`; q27
  pack `qwen3.8-27b-iq8r-dflash.rad` = 30,876,340,224 B (28.76 GiB), lfs `9388f4c0…` —
  ledger :1992-2002. Together 142.08 GiB against the 300Gi claim = the cf-160 Q11
  stay-300Gi ACCEPTED-HEADROOM ruling (`services/gpu/prod/values.yaml:409-413`,
  restated :2010-2015).
- **The pack/marker sharing is already the documented design:** four releases author the
  identical triple `modelPath: /models/radiance/qwen3.8-next-flash-iqr-v4.rad` + lfsSha
  `25aff8c9…` + `marker: /models/radiance/.staged-$LFS_SHA` (fn :1532/:1547-1549,
  flash-tp1 :2242/:2246-2248, i4r :2713/:2719-2721, long-context :2924/:2930-2932 — the
  $LFS_SHA interpolation makes the marker one filename per byte-identical pack,
  :1542-1545); THREE releases share the q27 pack identically (:1979/:2023-2025,
  :2418/:2421-2423, :2556/:2560-2562). PACK-SKIP paragraphs: "this twin shares ONE pack
  and ONE marker with its TP2 sibling and the fn lane on the one shared PVC" (:2232-2236);
  "one pack serves both flash releases from the shared models PVC" (:2706-2710); "one
  pack now serves all FOUR flash releases … from the shared models PVC" (:2915-2921).
- The per-release-differentiated volumes are exactly: the ConfigMap name
  (`gpu-radiance-<lane>`), and nothing else (LIVE, §4).

### 2. charts/llama-swap and charts/vllm — the fleet's other model consumers

- `charts/llama-swap`: `persistence.models.existingClaim: *chartName` (anchor = `llama-swap`)
  with `globalMounts: /models` — `charts/llama-swap/values.yaml:1440-1448`; same claim,
  chart-owned ("strata legitimately shares /models (Q3 ruling — the EXISTING llama-swap
  claim mounted whole, this chart creates no second PVC; tests pin that). RWO multi-pod
  same-node mount on local-path is the single-node-cluster pattern" :1441-1444). HF
  downloads cache onto it (`LLAMA_CACHE: /models` :1010-1011); the whisper init WRITES
  `/models/whisper` (:565-569); strata's engine/packs live under `/models/strata/…`
  (:1803-1854). Its only hostPath pair is the strata DEVICE volumes `/dev/kfd` +
  `/dev/dri`, `enabled: false` gated (:1473-1496).
- `charts/vllm` (dormant since cf-143 C01): models = the same literal claim
  `existingClaim: llama-swap` (:553-561, serve + init advancedMounts); a SECOND
  hand-written claim `vllm-cache` (RWO, 10Gi, no storageClassName → cluster default)
  carries the compile caches `VLLM_CACHE_ROOT=/cache/vllm` etc. (:314-324;
  `templates/pvc-vllm-cache.yaml:1-17`); hostPath exists ONLY as privileged device nodes
  `/dev/kfd` CharDevice + `/dev/dri` Directory (:583-595); the staging init runs
  `runAsUser: 0` — "the claim-ownership fact: the /models trees … are root-owned, and
  this container is the one that writes them" (:517-525).
- **Repo-wide hostPath inventory (none for model bytes):** `charts/vllm` devices;
  `charts/llama-swap` strata devices; `charts/tvheadend/values.yaml:93-94` (`/dev`);
  `charts/amd-gpu/values.yaml:180-181` (`/var/lib/kubelet/device-plugins`);
  `charts/seaweedfs/values.yaml:193-207` etc. (commented-out `hostPathPrefix` options
  only, unselected); `charts/hivetools/values.yaml:102` notes the Toolhive MCPServer
  CRD's volumes are HostPath-only (CRD limitation, no model data). `services/gpu-ai/`
  hostPath prose (:221-240) is the strata/vllm device lane, gpu-ai-side.
- **Local-path is the repo's default dynamic class but is never DEFINED in-repo** —
  dozens of `storageClass: local-path` PVC templates (e.g.
  `charts/rallly/templates/pg-rallly.yaml:12`,
  `charts/home-assistant/templates/pvc-home-assistant-default.yaml:15`) rely on the
  cluster default (LIVE §4: `local-path` is the DEFAULT StorageClass, provisioner
  `rancher.io/local-path`). `charts/tvheadend/TVHEADEND_IMPLEMENTATION_PLAN.md:208/417`
  mentions a ReadWriteMany local-path plan — historical doc, never shipped that shape.
- **RWX sharing that DOES exist is SeaweedFS, not local-path:** static PV+PVC pairs with
  `storageClassName: ""` + `Retain`, doctrine codified in
  `skills/helm-chart-creation/references/storage-and-secrets.md:90-206`; on gpu:
  `services/gpu/prod/templates/pvc-dev-seaweedfs.yaml`, `pvc-knowledge-seaweedfs.yaml`,
  `pvc-media-seaweedfs.yaml` (all RWX). No model claim rides RWX anywhere.
- `charts/base/templates/` contains NO PVC/PV/StorageClass template (8 files: appset,
  traefik, cert-manager, secrets) — storage enters only via per-chart/service templates.

### 3. Repo storage doctrine (references + storageClass census)

- The shared-storage doctrine is the conditional-PVC + `shared-storage` override pattern
  ending in SeaweedFS RWX static PVs (`storage-and-secrets.md:90-206`, worked example
  :190-206). Model weights sit OUTSIDE it: the models claim is a plain RWO local-path
  PVC, deliberately shared by literal-name `existingClaim` mounts (§1/§2).
- Repo-defined StorageClasses exist only in `services/infra/prod/templates/pvc-storage-classes.yaml:1-43`
  — four `seaweedfs-csi-driver` classes (infra cluster); nothing under charts/ defines one.
- `local-path` caveat recorded in-repo: ReclaimPolicy Delete (`pvc-home-assistant-default.yaml:4`,
  `erp-next/templates/pvc-erp-next.yaml:12`) and no expansion (`ilias/templates/mariadb-ilias.yaml:26`,
  `minuspod/templates/pvc-minuspod-default.yaml:3` — "local-path does not enforce
  capacity") — matching the live gpu class (LIVE §4: AllowVolumeExpansion false, Delete).

### 4. LIVE gpu-cluster reads (2026-12-02, readonly-gpu-kubernetes, no exec)

- **StorageClasses (2):** `local-path` — `(default)`, provisioner `rancher.io/local-path`,
  ReclaimPolicy **Delete**, `WaitForFirstConsumer`, AllowVolumeExpansion **false** (age
  478d); `seaweedfs-storage` — `seaweedfs-csi-driver`, Delete, Immediate, expansion true.
- **PersistentVolumes:** FOUR static RWX seaweedfs PVs (StorageClass `""`, Retain, Bound):
  `dev-shared` 1000Gi, `knowledge-shared` 3000Gi, `markdown-shared` 3000Gi, `media-shared`
  32Gi. Everything else is dynamic `local-path` RWO (`pvc-<uuid>`, Delete). **Zero
  hostPath-source PVs exist on the cluster.**
- **The models claim:** PVC `llama-swap` (ns `default`, RWO, **300Gi**, Bound, class
  `local-path`, age 139d) → PV `pvc-4acf4998-ddd4-49d1-b103-c5f3721cd284`. The PV source
  is **`local:` (not csi, not hostPath)**: `local.path:
  /var/lib/rancher/k3s/storage/pvc-4acf4998-ddd4-49d1-b103-c5f3721cd284_default_llama-swap`,
  nodeAffinity `kubernetes.io/hostname In [gpu]`, reclaim Delete — i.e. the cluster's
  own provisioner already materialises the shared dir as ONE node-local directory; a
  hostPath-style sharing fact, readable straight off the PV.
- **The seven radiance releases** (ns `default`, apps `gpu-radiance{,-q27,-flash-tp1,-q27-tp2,-q27-i4r,-i4r,-long-context}`):
  Deployment pod volumes IDENTICAL across the sampled five (fn, flash-tp1, i4r,
  long-context, q27): `models` → `persistentVolumeClaim.claimName: llama-swap` (same
  claim everywhere — proving the literal name is not release-prefixed),
  `radiance-fetch-script` → per-release ConfigMap `gpu-radiance-<lane>`, `shm` → emptyDir
  Memory 2Gi. Pod securityContext `runAsUser/runAsGroup 65532`, `fsGroup 65532`
  `OnRootMismatch`, `supplementalGroups [486]`, seccomp Unconfined; init `radiance-fetch`
  = `curlimages/curl:8.23.0`. fn 1/1 UP; the six siblings replicas 0.
- **Router `gpu-llama-swap` pod:** volumes `config`/`tools` ConfigMaps + `models` →
  claim `llama-swap`; NO hostPath rendered (strata stays OFF on gpu) — the root-uid
  consumer of the same claim.
- **Node `gpu`:** capacity == allocatable memory `150805900Ki` (~143.8 GiB);
  ephemeral-storage capacity `1047525312Ki` (~999 GiB), allocatable 1019032622715 B
  (~949 GiB — the kubelet's own accounting of the FS under its root dir); `amd.com/gpu 2`
  + `amd.com/gpu-r9700 2`, no `gpu-w7900`; DiskPressure False. The node's mount table is
  NOT readable through the API (owed read below).

### 5. Constraints a shared dir would hit (facts only)

- **Checksum authority:** the lane block's `lfsSha` (fn ledger
  `services/gpu/prod/values.yaml:1505-1514`) is the verification envelope the chart FORM
  enforces in-cluster (`charts/radiance/values.yaml:190-195`); the `.staged-<sha>` marker
  IS the landed-pack provenance (:183-189 comment) and the C06 runbook step 4 re-checks
  on-target: init log line + `ls -ln` of the HOST dir
  `/var/lib/rancher/k3s/storage/*llama-swap*/radiance/` expecting owner/group `65532:65532`,
  full `sha256sum` only if the marker is doubted
  (`.agents/notes/radiance-on-target-acceptance.md:548-575`). Dual-edit legs red any
  half-move of modelPath/env/lfsSha together (e.g. `services/gpu/prod/values.yaml:1530-1531`,
  :2716-2717) — a pack retarget already moves all four flash lanes' ledgers at once.
- **Ownership/uid:** pods run `65532:65532` + fsGroup OnRootMismatch
  (`charts/radiance/values.yaml:392-434`); "the claim's dir itself is provisioned
  world-writable (local-path default)" (:427-433). Existing writers differ per tenant:
  radiance inits write 65532-owned trees; the vllm staging init writes root-owned (:517-525
  `runAsUser: 0`); llama-swap/strata run root ("no consumer of the shared claim runs it
  [65532] … llama-swap/vllm/strata are root" :397-400). The runbook's FIRST TRAP
  paragraph binds readability of the landed tree by 65532 through fsGroup
  (`radiance-on-target-acceptance.md:577-579`). Host-side directory ownership is NOT
  API-readable (owed read).
- **No writer serialisation exists:** `fetch.sh` is marker-check → resume-fetch → hash →
  touch (:153-196) with no lock file, no flock, no per-lane staging path. Today that is
  moot for the flash pack because fn keeps it staged (marker-skip on every sibling boot,
  :2232-2236); but two lanes staging a NEVER-yet-staged pack simultaneously would
  double-write the same `$PACK` path. (Fact, no risk judgment.)
- **Co-boot rows (roster note steady-state table, `.agents/notes/radiance-multi-instance-roster.md:116-170`):**
  with fn UP every other lane Pends (claim math :119); the ONLY claim-schedulable YES
  pair post-cf-161-C04 is **q27 TP1 + a q27 TP2 variant** — 1 W7900 + 2 R9700, RAM
  24 + 24 + ~25 ≈ 73 ≤ 137.5 (:162-164) — i.e. a cross-pack co-boot NEVER currently
  schedules: flash-TP1 + q27 (the old YES row) became CLAIM-blocked on the one-card
  W7900 (:167-168), and every flash-TP1+TP2 / fn+TP1 row is RAM-closed at 110+24(+110)+~25
  > 137.5 (:165-166). All flash-pack TP2 pairings close twice over (claims then RAM,
  :126-128). So today the only co-boots are SAME-pack lanes (two q27-pack readers); no
  pair of co-booting lanes ever writes DIFFERENT packs concurrently (fn alone is the
  only UP flash-pack reader).
- **Engine-side cache/tune paths:** NO `RADIANCE_HOME` or `memory.disk-tier` knob ships
  anywhere ("verified: no hit in charts/radiance or the gpu values" —
  `2026-11-cf-161-chore-update-radiance-1/DECISIONS.md:513-516`); the engine-side tune
  store `$RADIANCE_HOME/tune/<machine>.tune` is per-machine, keyed by op identity, and
  whether the YaRN lane shares it with unscaled fn is the open U-5 boot-print question
  (`RESEARCH.md:283-288`, plan U-5 :141-143) — no path authored in the tree. The disk
  ngram tier (`RADIANCE_NGRAM_PLACEMENT disk`, e.g. `services/gpu/prod/values.yaml:1779`)
  is O_DIRECT and writes to the CONTAINER root FS — "the engine writes scratch + the disk
  ngram tier … the root FS is its scratch" (`charts/radiance/values.yaml:551-553`); the
  tier "never enters page cache" (`services/gpu/prod/values.yaml:1568-1571`). NOT on
  `/models`. `RADIANCE_HOST_POOL_MIB` (:1768) is pinned HOST RAM — no mount path of any
  kind (the FORM arm `host-pool-mib:` just forwards the number,
  `charts/radiance/values.yaml:283-284`).

### Owed reads (need exec/host or a booted lane — no agent tier grants exec)

1. Host dir facts behind the shared claim (ownership/mode/du of
   `/var/lib/rancher/k3s/storage/pvc-4acf4998-ddd4-49d1-b103-c5f3721cd284_default_llama-swap/radiance/`
   incl. the `.staged-*` marker set — expect exactly two markers):
   `ls -ln /var/lib/rancher/k3s/storage/*llama-swap*/radiance/ && du -sh /var/lib/rancher/k3s/storage/*llama-swap*`
   (owner-run on node `gpu`, the runbook step-4 shape).
2. Which filesystem/capacity actually backs that path (the API shows only kubelet
   ephemeral-storage ~949 GiB allocatable): `df -h /var/lib/rancher/k3s/storage` on node `gpu`.
3. U-5 tune/prefix-store evidence (whether an engine tune store lives under the root-FS
   `$RADIANCE_HOME` and whether lanes share it): readable from pod logs the moment the
   i4r/long-context lanes are UP — `pods_log` once booted; today they rest at 0 and have
   no log.
4. Byte-level proof the four flash lanes read ONE file (not four): covered by §1/§4
   (same path, same claim, one PV `local.path`) — a `stat` of
   `…/radiance/qwen3.8-next-flash-iqr-v4.rad` (one inode, size 121678372864) is the
   owner-run confirmation shape.

## U-16 live-metrics scout (2026-12-02, agent-explore, readonly surfaces, no exec)

U-16 (RESEARCH §R3.8: does the v2.4.1 lane's `/metrics` actually answer at scrape
time, with the counter and the two gauges?) is **CLOSED from read-only surfaces** —
the TSDB receipt below needs no owner exec; the exec command at the end is the
optional raw-bytes echo only.

### 1. LIVE serving pod (fn lane) — the only radiance pod on-cluster

- `pods_list_in_namespace` (default ns, `app.kubernetes.io/name=radiance`) returns
  exactly ONE pod: `gpu-radiance-i4r-6f555cbdfc-p9zlp` — node `gpu`, 1/1 Running,
  0 restarts, ~11 h age, podIP **10.42.0.14**. Release/instance
  `gpu-radiance-i4r` = the fn lane (live log lines advertise served id
  `qwen3.8-flash-next-radiance-i4r`).
- `pods_get`: container `radiance` (image `docker.io/stilldeadcode/radiance:2.4.1`)
  declares EXACTLY ONE port: `name: http, containerPort: 8000/TCP`. No separate
  metrics port exists anywhere.
- Live pod annotations: `k8s.grafana.com/scrape: "true"` +
  `k8s.grafana.com/metrics.portNumber: "8000"` — exactly the chart's two-key pair
  (values.yaml `defaultPodOptions.annotations`), no job/path/interval keys.
- **Port conclusion: `/metrics` rides the API port 8000** — same server that prints
  `listening on http://:::8000` and serves `/health` + `/diagnostics`.

### 2. Pod-log surface: metrics-uninformative (skip path)

`pods_log` tail 400 = pure per-request lines (`I req chatcmpl-… 93.6 tok/s …`) and
KV-tier warnings; ZERO lines about `/metrics` or metric export. The `tok/s` hits are
request lines, not metrics facts. Nothing more readable there.

### 3. Service/Endpoints + the scrape config (all in `default` ns — the gpu cluster
has NO `monitoring` namespace; `namespaces_list` shows only default, kube-*,
system-upgrade, toolhive-system)

- `svc/gpu-radiance-i4r` (ClusterIP 10.43.50.69): ONE port `http` 8000 → targetPort
  8000; Endpoints READY: `10.42.0.14:8000` → the live pod. The Service exposes the
  metrics path (same port), but the scrape does NOT ride it (pod-annotation path).
- `svc/gpu-radiance` (10.43.117.146, created 2026-11-29) still exists but its
  Endpoints have NO subsets — nothing selects `instance=gpu-radiance` today; any
  curl against that service name would fail. Only the `-i4r` name is live.
- k8s-monitoring runs in `default`: `gpu-k8s-monitoring-alloy-metrics-0` (SAME node
  `gpu`, mounts ConfigMap `gpu-k8s-monitoring-alloy-metrics` — verified via
  `pods_get` volumes), plus alloy-singleton/logs/operator/kube-state-metrics/
  node-exporter.
- `ConfigMap gpu-k8s-monitoring-alloy-metrics` (`data.config.alloy`, ~38.5 KB) is
  the agent config; it contains NO literal `radiance` — the scrape is the dynamic
  `declare "annotation_autodiscovery"` block. Facts read from the generated text:
  - keep `k8s.grafana.com/scrape="true"` + Running/ready/non-init (lines 10–26);
  - `job` = `k8s.grafana.com/job` annotation, else pod label
    `app.kubernetes.io/name` (lines 39–47) → **job `radiance`** (chart-wide name,
    NOT the release name);
  - path: no annotation → default **`/metrics`** (the path rule only fires when the
    `metrics_path` annotation is set);
  - `metrics.portNumber` + pod IP → `__address__ = 10.42.0.14:8000` (IPv4 rule,
    lines 127–132);
  - NO scrapeInterval annotation → generated **interval fallback 15 s** and
    timeout fallback 10 s (lines 145–161). CAUTION: the chart comment claims "60 s
    is the k8s-monitoring v4 feature default" — the DEPLOYED generated config
    carries a 15 s fallback. The config bytes are ground truth for what runs; the
    comment is stale-as-deployed.
  - downstream `prometheus.relabel` drops only `go_*|process_*`; radiance:*/vllm:*
    pass; remote_write → `prometheus.remote_write.prometheus` (the Grafana
    Prometheus datasource, uid `prometheus`).

### 4. LIVE TSDB receipts (readonly-global-grafana, GET-only, ts ≈ 2026-12-02T12:17Z)

- `up{job="radiance"} = 1` at `instance="10.42.0.14:8000"`,
  `pod="gpu-radiance-i4r-6f555cbdfc-p9zlp"`, `cluster="gpu"` — **target LIVE**.
- 68 `radiance:*` series names in the TSDB, including the U-16 trio + partner:
  `radiance:decode_tokens_per_second` (last **107.16**),
  `radiance:prefill_tokens_per_second` (last **2185.39**),
  `radiance:decode_tokens_total` (918688 → 927316 across 60 s — incrementing),
  `radiance:prefill_tokens_total`.
- Series labels: `{engine="0", model_name="qwen3.8-flash-next-radiance-i4r",
  instance="10.42.0.14:8000", job="radiance", namespace, pod, cluster,
  k8s_cluster_name, container}` — exactly ONE series per metric per engine: the
  TP2 lane reports `engine="0"` only → **no TP2 double-count, empirically**.
- **vLLM-style counters are PRESENT too** (engine ships the vLLM-compat set
  beside `radiance:*`): `vllm:num_requests_running` (last 1),
  `vllm:num_requests_waiting`, `vllm:generation_tokens_total`,
  `vllm:prompt_tokens_total`, `vllm:kv_cache_usage_perc`, latency histograms, …
- Quirk for future readers: a same-name INSTANT query returned empty once while
  `query_range` over the same window returned fresh samples (a query-frontend
  artifact, not a data gap) — trust the range receipts.

### 5. Chart-side answer (repo facts)

`charts/radiance/values.yaml`: the app-template Service block declares ONE port
(`service.radiance.ports.http.port: 8000`); **no Service port named `metrics`** —
`/metrics` rides the API port, and discovery rides the TWO pod annotations
(cf-145 D-8 ruling), never a ServiceMonitor or Service port name.

### 6. The ONE owner-side verify command (raw /metrics bytes, engine-side)

```
kubectl -n default exec deploy/gpu-radiance-i4r -- sh -c 'wget -qO- http://127.0.0.1:8000/metrics' | grep -E '^(radiance:(decode|prefill)_tokens_per_second|radiance:(decode|prefill)_tokens_total|vllm:)'
```

Prints the two `radiance:*` gauges + both token counters with their
`{model_name,engine="0"}` labels, plus every `vllm:*` line (empty vllm section =
absent). `wget` because the engine image's `/bin/sh` is busybox ash (values.yaml
comment); `curl` is NOT guaranteed inside the serve container (the pinned
curlimages/curl is the `radiance-fetch` INIT container only). `deploy/…` avoids
pod-name churn.

## D26 knob-truth ground-read (2026-12-03, agent-explore, v2.4.1 tag source + live pod, no edits)

Source authority: `https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.4.1/<path>` (the
engine is on CODEBERG, not GitHub — `StillDeadcode/radiance`; Chart.yaml:1 names it). All
`file:line` below are tag-v2.4.1 lines from files fetched with curl at that ref. Live
authority: `pods_log` (readonly-gpu-kubernetes, ns `default`) on
`gpu-radiance-i4r-6d6577546f-rrnjj` — the ONLY radiance pod on-cluster (90 pods listed;
long-context and every other lane rest, no gcbpp-era pod exists). Repo authority:
`charts/radiance/values.yaml`, `services/gpu/prod/values.yaml`, `.opencode/opencode.jsonc`.

### HEADLINE: the host tier IS engaged and FULL — the 2026-12-03 "hard-zero" read was a metric misidentification

The live log repeats (many times per hour, steady state):

```
W kv tiers: 3980 entries (15920 tokens of context) got no host copy: the host tier
(--prefix-cache-mib, 4.00 GiB, 509848 tokens) is full of context used more recently or
nearer the start of its conversation. They stay in VRAM only ... a larger
--prefix-cache-mib holds more. Counted in /sessions moved.held_back
```

and the boot print echoes: `I kv tiers: a finished conversation's KV is copied to host
memory at once (4.00 GiB, 127462 entries, 509848 tokens of context) and its VRAM is given
up when the expert loan or a request wants it`. `kv_resident_blocks`/`kv_stream_bytes_total`
belong to a DIFFERENT subsystem — the `--kv-resident` KV-STREAMING tier — and their help
literally says `0 when no group streams` (metrics.cpp:322-324, sched/sched metrics struct
comment `kv_resident_blocks … Zero when nothing streams`, core/sched/metrics.h:119-122).
No lane except fn-TP1/W7900 authors `RADIANCE_KV_RESIDENT` (services/gpu/prod/values.yaml
"RADIANCE_KV_RESIDENT 32768 SHIPS HERE and nowhere else" ~line 2283, env at 2349), so on
the i4r lane those series are STRUCTURALLY ZERO BY DESIGN — they are not evidence about
the prefix-cache host tier. The device-tier churn the probe saw (evictions +2.01M,
expired +243K) is the same subsystem's VRAM side doing exactly its job.

### ANSWER TABLE (D26 ruling → knob → channel → engages?)

| Ruling | Correct knob (v2.4.1 truth) | Chart channel | Engages as-is? | Evidence |
|---|---|---|---|---|
| prefix-cache-mib 4096→16384 | `--prefix-cache-mib` / YAML `models.<id>.prefix-cache-mib` (config.cpp:146-150, 902) | `RADIANCE_PREFIX_CACHE_MIB` OPTIONAL arm (values.yaml:287-288) | **YES — live, and FULL today** | boot `4.00 GiB, 127462 entries, 509848 tokens`; repeated `tier is full … a larger --prefix-cache-mib holds more` |
| prefix-cache-ttl → 0 | `--prefix-cache-ttl` / `models.<id>.prefix-cache-ttl` (config.cpp:151-153, 903; default 3600 at core/rad_core.h:1151) | **NONE — authoring required** (OPTIONAL-class arm) | knob engages engine-side once rendered; the boot echo shows NO `--prefix-cache-ttl` line today because it is unauthored (default 3600 silently) | rad_core.h:1148-1151; prefix.cpp:1262-1263 `ttl_ns == 0` short-circuit |
| allowed sessions 12→20 | `--max-num-seqs` / `models.<id>.max-num-seqs` (config.cpp:92, 795; boot print: "live concurrency cap (ceiling --max-num-seqs 12)") | `RADIANCE_MAX_NUM_SEQS` FALLBACK class (`${RADIANCE_MAX_NUM_SEQS:-8}`, values.yaml:345) — lane already authors `12` (services values ~2862) | YES — live at 12; raise is an env-value edit | boot `--max-num-seqs 12 [models.qwen3.8-flash-next-radiance-i4r.max-num-seqs]` |

### Q1 — `--prefix-cache-mib` semantics (the host tier)

- **Data structure:** the `IdleTiers` block arena — a `HostArena` of FIXED-SIZE PINNED slots,
  one slot per cache entry (core/mem/hostarena.h:1-13 "fixed-size slots of pinned host
  memory … Backs two stores: the KV tiers' block arena … and the linear-state snapshot
  store"; core/mem/kvtier.h header §1-2). One entry = one KV BLOCK across the paged groups:
  live boot says "One entry is 32.91 KiB" at i4r TP2 ("2 paged group(s), 16.45 KiB an
  entry") and 4-token blocks → 4.00 GiB tier = 127,462 entries = 509,848 tokens.
  **It IS the host-RAM tier of the prefix cache.** RAM accounting:
  `host_pinned_bytes() = tp*(host_pool+emb+tower) + prefix_cache_mib` MiB — the tier is a
  SINGLE GLOBAL, NOT per rank (engine.h:113-118). 4096→16384 costs exactly **+12 GiB host
  RAM**, no ×tp multiplier.
- **What enters:** the COMPLETION COPY — "Copy on idle, free on demand. An entry is copied
  to host memory as soon as the request that published it finishes, and its VRAM copy is
  kept" (kvtier.h:7-13); boot line "a finished conversation's KV is copied to host memory
  AT ONCE". Not preemption, not pressure-gated: the copy is eager; pressure only decides
  when the VRAM twin is freed ("free on demand", kvtier.h:9-12, 26-27).
- **Engagement gates:** (a) `prefix_cache` on — default TRUE (rad_core.h:1113; `--no-prefix-cache`
  is the only off switch, config.cpp:231,1028); (b) `prefix_cache_mib > 0` —
  "The tier is off until it has a size" (rad_core.h:1145-1148, "the host tier's size. 0 is
  off"); (c) DISABLED while a KV group streams: "Off while a KV group streams
  (--kv-resident)" (config.cpp:149-150). There is NO `--kv-streaming`/`--host-tier` flag —
  `--prefix-cache-mib` IS the enable. Our i4r lane passes (a)(b)(c): no `--kv-resident` →
  tier live, which the boot line proves.
- **Why the probe's metrics stay 0:** `kv_resident_blocks` + `kv_stream_bytes_total`
  measure the `--kv-resident` SPARSE-GROUP STREAMING ring/mirror (core/rad_core.h:994-1000;
  metrics.cpp:322-334 help "Blocks of every streamed KV group the device ring holds; 0
  when no group streams"). That feature is off on this lane by design — and if it were
  turned on it would TURN THE PREFIX HOST TIER OFF (mutual exclusion). The host-tier truth
  lives in `/sessions` (`on_host` per session, `blocks_sum_overlapping.host`,
  `moved.held_back`; core/server/dashboard.cpp:319-360) and in the `W kv tiers` log line —
  NO Prometheus series exists for the tier's occupancy (metrics.cpp has no host-tier gauge;
  the nearest signals are `radiance:prefix_cache_evictions_total`, `_expired_total`, and
  restore-side `prefix_restore_cuts`, sched/metrics.h:150-153).

### Q2 — `--prefix-cache-ttl`

- Name: flag `--prefix-cache-ttl` (config.cpp:151-153, parse range 0..INT32_MAX at 903);
  YAML key `prefix-cache-ttl` under `models.<id>` (scope law: the boot echo scopes
  `--prefix-cache-mib` to `models.<id>.prefix-cache-mib`; same Config struct ⇒ same scope).
  No `RADIANCE_PREFIX_CACHE_TTL` env exists today; the engine reads NO `RADIANCE_*` envs at
  all — envs are chart-side, composed into the YAML (values.yaml serve FORM).
- Default **3600 confirmed** in source (core/rad_core.h:1151); echo shows `0 (never)` form
  (config.cpp:1897-1898). **Semantics of 0:** "Seconds an unused conversation is kept in
  any tier (VRAM, host memory, its snapshots). 0 keeps everything until the memory is
  needed" (rad_core.h:1149-1151; help config.cpp:152-153 "0 keeps it until the memory is
  wanted") — `PrefixCache::expire()` returns 0 immediately when `ttl_ns == 0`
  (prefix.cpp:1262-1263).
- **What expires:** BOTH tiers plus the snapshot store, in one sweep (prefix.cpp:1262-1314):
  VRAM entries off the LRU head (1269-1282, and "The host copy goes with it: an expired
  entry is not demoted", 1278), host-only entries via `tiers_->expired` (1285-1296), and
  linear-state snapshots (1299-1313). Counters: `radiance:prefix_cache_expired_total` =
  attention-block entries taken out by the TTL, counted over BOTH the VRAM rows and the
  host-only rows (prefix.cpp:1289-1314 `stats_.expired += n` covers both loops);
  `radiance:prefix_cache_ckpt_expired_total` = linear snapshots (separate). So the
  24h +243K = block entries idle >3600 s removed from VRAM and host together; snapshots
  would have been the `_ckpt_expired_` series.
- With ttl→0: both `_expired_` counters flatten to zero growth; removal is then ONLY LRU
  pressure (host tier full → drop-oldest; VRAM → `prefix_cache_evictions_total` keeps
  rising). Snapshot retention falls to the checkpoint-policy/store-LRU path
  (`prefix_cache_ckpt_evictions_by_reason_total reason="retention"/"store_full"`,
  metrics.cpp:577-583) — with auto `--checkpoint-slots 108` (live) the 11.89 GiB snapshot
  store is the new pressure point.

### Q3 — "allowed sessions = 20"

Every session-ish knob in config.cpp with its default (v2.4.1):

| Knob | Help / default | What it caps |
|---|---|---|
| `--max-num-seqs` (config.cpp:92, 795) | "the largest number of sequences one step may carry"; struct default **256** (core/rad_core.h:955) | **THE admission/concurrency ceiling** — boot print calls it exactly that: "live concurrency cap (ceiling --max-num-seqs 12)"; chart calls it "the session count" (values.yaml:262) |
| `--max-queued-requests` (config.cpp:432-433) | "requests admitted and unfinished at once, past which the answer is 429"; default 8 × `--max-num-seqs` (live echo `96 [auto]`, server.cpp:60) | `radiance:http_admission_rejected_total` (help: "Requests refused with 429 because the admission queue was full", metrics.cpp:663-665; bump `metrics_.observe_rejected()` server.cpp:413-415; `Retry-After: --retry-after` default 1 s, config.cpp:450, server.cpp:466) |
| `--max-n` (config.cpp:429-430) | max `n` choices per request; default max(8, seqs) — live echo `12 [auto]` | choices-per-request, not sessions |
| `--checkpoint-slots` (config.cpp:226-230) | auto = "what --checkpoint-policy keeps for a --max-model-len session, plus one, for each of --max-num-seqs" → live `108` ("9 a sequence for --max-num-seqs 12"), capped ~1/8 host RAM (engine_bringup.cpp:4959, prefix.h:179-199) | linear-snapshot slots — SCALES WITH seqs automatically |
| `/sessions` rows | `handle_sessions` (server.cpp:231, dashboard.cpp:319) | a MEMORY-limited view of stored conversations; NO count knob exists |

**What the multi-agent operator means: `--max-num-seqs`** (the seqs follow-through D26
names). At 20 the auto-derivatives follow: `--max-queued-requests` 96→160, `--max-n` 12→20,
auto checkpoint slots ~108→~180 (112.73 MiB a slot ⇒ ~20.3 GiB pinned vs today's 11.89 GiB —
≈ **+8.4 GiB host RAM**, print adjudicates the ⅛-RAM cap), HTTP worker ceiling
`queue_depth + spares` 160→224 (server.cpp:281; live boot "32 threads, up to 160").

Dropped-sessions feeds: `client_disconnect_total` = "Streams cancelled because the client
went away" (metrics.cpp:666-667, incremented by `cancel_all(count_disconnect=true)`
server.cpp:688-694) — pure client behavior, NO knob; live `ttft=` up to 94.25 s in the same
log makes slow-first-token the prime suspect for agent-side read timeouts.
`stream_overflow_total` = "the HTTP reader could not drain the sink" — the per-request token
ring is FIXED 8192 tokens ("80 s of slack at 100 tok/s", core/server/sink.h:60-63, no knob;
overflow marks the request failed, sink.h:75-80, server.cpp:898). `http_queue_depth`
(metrics.cpp:660-661) is the gauge to watch before 429s.

### Q4 — context-window truth: the live verdict is **262144 — there is no 200k clamp**

(a) Live boot print (pod `gpu-radiance-i4r-6d6577546f-rrnjj`, "STARTUP REPORT — radiance
2.4.1"): `I model: qwen4exp arch=qwen4exp quant=bf16 48 layers 262144 ctx`;
`--max-model-len 262144 [models.qwen3.8-flash-next-radiance-i4r.max-model-len]`;
`I kv: the pool backs 67% of the worst case (12 sequences all at 262144 tokens), 8.0
full-length sessions`. Requests with `prompt=204371` and `prompt=216484` are served today
(cache hits to 180224). No clamp/clamping line exists in the boot print.
(b) Pack truth: `n_ctx_train = 262144` is read from the container metadata at boot
(engine_bringup.cpp:926, printed at :968/:1001); repo comments concur ("262144 is the pack's
trained ceiling" — services/gpu/prod/values.yaml i4r block ~2823; bug-radiance-27b-context-
window D1).
(c) **The engine does NOT clamp** `--max-model-len` to the model config: the served context
is `cfg_.max_ctx ? cfg_.max_ctx : meta_.n_ctx_train` (engine_bringup.cpp:1096);
over-trained-context only WARNs and serves — `apply_rope_scaling()` logs the YaRN reach
("rope: YaRN factor F over N trained positions -- the rotary reaches M; --max-model-len X")
when a YaRN is in effect, else `RAD_WARN "--max-model-len N is past the M positions the
model was trained on … positions beyond them are extrapolated"` (engine_bringup.cpp:1035-1049).
The long-context lane (524288 + `rope-scaling: "yarn:2"`) therefore serves **524288** — YaRN
reach = orig 262144 × 2 = 524288 = want, so its print shows the YaRN INFO line, no clamp,
no extrapolation warning; it has NEVER booted (only one radiance pod exists — the resting
lanes have no gcbpp-era logs), so that row is config-truth from source, print pending.
(d) gpu-ai catalog rows today (.opencode/opencode.jsonc, grep `limit.context`): every
radiance trio **262144** (lines 731-984) EXCEPT the long-context trio **524288** (991-1005).
The serving i4r row (262144) MATCHES the live engine. The owner's "200k" is the superseded
pre-C02 figure: the catalog family commentary still names `RADIANCE_MAX_MODEL_LEN 200000`
(line 821-828, stale sentence) while the dated D47 note (893-896) records "200000 is the
superseded pre-C02 number — every radiance lane now composes 262144"; every shipped lane
today authors 262144 (services values: five × 262144 + the long-context 524288).

### Q5 — charts/radiance channels today vs the D26 knobs

Authority classes in the serve FORM (charts/radiance/values.yaml:243-345):
- REQUIRED `:?` five: `RADIANCE_MODEL_PATH`, `RADIANCE_SERVED_ID`, `RADIANCE_TP`,
  `RADIANCE_MAX_MODEL_LEN`, `RADIANCE_KV_CACHE_DTYPE` (lines 243-247).
- OPTIONAL (absent-means-absent): `RADIANCE_TP_WIRE`, `RADIANCE_HOST_POOL_MIB`,
  `RADIANCE_KV_RESIDENT`, `RADIANCE_PREFIX_CACHE_MIB` (287-288), `RADIANCE_PLACEMENT`,
  `RADIANCE_NGRAM_PLACEMENT`, `RADIANCE_NUM_SPECULATIVE_TOKENS`,
  `RADIANCE_MAX_NUM_BATCHED_TOKENS`, `RADIANCE_CHECKPOINT_INTERVAL`,
  `RADIANCE_ROPE_SCALING` (the quoted, single-dash arm ~300-306),
  `RADIANCE_GPU_HEADROOM_MIB` (its own `memory:` scope arm ~310-315).
- FALLBACK: `RADIANCE_MAX_NUM_SEQS` only, `${RADIANCE_MAX_NUM_SEQS:-8}` riding the printf
  FORMAT (line 345).

Coverage of the D26 knobs: `prefix-cache-mib` **HAS** the OPTIONAL arm; `max-num-seqs`
**HAS** the FALLBACK channel; `prefix-cache-ttl` has **NO channel — must be authored**.
Pattern to copy: the numeric OPTIONAL arms (e.g. the prefix-cache-mib arm verbatim,
`[ -n "${RADIANCE_PREFIX_CACHE_MIB:-}" ] && opts="$opts\n              prefix-cache-ttl: $RADIANCE_PREFIX_CACHE_TTL"`
shape); the ROPE arm is the special case (single-dash `${VAR-}` guard + quoted value)
because its VALUE carries a colon — TTL is a plain integer so the numeric `:-`-guarded arm
is the model, and a `0` value passes `[ -n … ]` (string "0" is non-empty). Suite teeth a
new arm must satisfy: `charts/radiance/tests/radiance_testlib.py` `ENV_OPTIONAL` map
(~1377-1392, add `ENV_PREFIX + "PREFIX_CACHE_TTL": "--prefix-cache-ttl"`), the YAML-key map
(~1830-1848, add `"--prefix-cache-ttl": "prefix-cache-ttl"`), the per-lane presence/absence
expected vectors (fn-absence list ~158/225, lane expected args ~214/406), and
`charts/radiance/tests/test_rope_channel.py` lane renders; re-check `receipt_gate.py`'s
D49 digit-scan so a `prefix-cache-ttl: 0` byte cannot read as a second seqs digit.

### Live RAM/context facts for the ledger

Boot host line: `RAM 143.81 GiB, 79.64 GiB available | swap none`. D26 all-in host
consequence: +12 GiB (tier 4096→16384, global not ×tp) + ~8.4 GiB (auto checkpoint slots
108→~180 at seqs 20) ≈ **+20 GiB pinned** — fits the 79.6 GiB available with the engine's
own 4 GiB `--host-headroom-mib` default intact.

### What the zero host-tier read means for U-29 (the verdict)

**Right knob — the probe measured the wrong subsystem.** `kv_resident_blocks` 0 /
`kv_stream_bytes_total` +0 certify only that the `--kv-resident` streaming tier is off
(by design on every lane but fn-TP1; it is MUTUALLY EXCLUSIVE with the prefix host tier —
config.cpp:149-150 "Off while a KV group streams"). The prefix-cache host tier is engaged,
FULL, and asking for a larger `--prefix-cache-mib` in the live log. So: raise the knob, no
extra flag is needed, and `prefix-cache-ttl: 0` removes the 243K/24h TTL churn while the
LRU path (already active — "is full of context used more recently") absorbs retention. The
sessions raise 12→20 lands on `RADIANCE_MAX_NUM_SEQS` with the auto follow-throughs above;
its receipt bar follows to 20 (D-16) while the pool print M stays **8.0** (worst-case
funding does not move with the admission ceiling — same law the 12→refusal row states).

Two dated corrections this read forces (for coord, not auto-applied):
1. `charts/radiance/values.yaml:262-266` claims "the engine's own default is 32 sessions on
   2.4.1 (256 on 1.x)" — **tag v2.4.1 source says `max_seqs = 256`** (core/rad_core.h:955,
   server.h:148). The fallback-8 LAW stands (the default is even bigger than feared), but
   the sentence's digits are inverted vs source; a dated annotate-never-rewrite fix should
   land with the D26 change.
2. The `.opencode/opencode.jsonc` radiance family commentary naming `--max-model-len
   200000` as what "the pod serves" (lines 821-828) is stale-prose — the D47 note beside it
   already dates 200000 as superseded; the live pod prints 262144.

## Dropped-OpenChamber-sessions root-cause scout (2026-12-03, agent-explore, read-only)

Owner ask: why do OpenChamber sessions keep "dropping", and is the gpu radiance stack
to blame? Evidence classes: **[M]** measured by a probe this session (command in §D),
**[I]** inference from [M] + binary source read. Nothing here was edited or restarted.

### A. Verdict, ranked

1. **PRIMARY (owner-side, OpenCode/OpenChamber orchestration) — MEASURED, not engine.**
   A **second OpenCode server** is co-resident with the one OpenChamber uses, over the
   **same** `~/.local/share/opencode` SQLite DB:
   - main: `opencode serve --hostname 127.0.0.1 --port 4096` — PID **800**, up
     2026-12-02 12:45:58, `run=3310959e`; OpenChamber (PID 821, :3000) holds its client
     env with `OPENCODE_HOST=http://127.0.0.1:4096` + `OPENCODE_SKIP_START=true` **[M]**;
   - stray: `/home/coder/.nvm/.../@opencode/cli/bin/opencode.exe serve --service` — PID
     **200562**, up 2026-12-02 **22:55:43**, `run=0e98c795`, listening `127.0.0.1:49374`,
     `PPid: 1` (orphaned), cwd `/home/coder`, and its environment carries
     **`OPENCODE_SESSION_ID=ses_dd5ce36fcffejoHeSwHdsczBv1`** (the *Agent Card Reconcile
     Loop* session) with **no `OPENCODE_HOST`** **[M]** — i.e. it was auto-spawned by an
     `opencode api …` CLI call made from a session that had no pinned host, exactly the
     shape `.agents/loops/card-reconcile.md:40` and `scripts/agent-board-coord-gate.sh:208`
     use (`opencode api get /api/...`, no host pin).
   Every silent drop starts **after** that boot: 12 sessions show a mid-turn frozen last
   assistant message and **all 12 froze at or after 2026-12-02 22:57:00** (77 s after the
   stray boot); scanning the last 400 sessions finds **zero** such freezes before it **[M]**.
   The stray server also visibly mis-served two nudges: `POST
   /api/session/ses_dc6f647c9ffe…/prompt` and `…/ses_dc6f647c3ffe…/prompt` both answered
   **HTTP 400 on the stray server** at 00:14:54 (the two cf-164/cf-165
   `agent-board-coord-local` sessions) **[M]**, and it booted *location services* for other
   runs' worktrees (`…/cf-166-feat-renovate-release-notes` at 00:44:21) — the same seconds
   in which those runs' subagents froze **[M]**.
2. **SECONDARY (real radiance-stack cause, Dec-2 only) — llama-swap → radiance dial
   refused during rollout.** Explicit provider errors
   `provider.internal 502 "peer proxy error: dial tcp 10.43.117.146:8000: connect:
   connection refused"` ×16 (first 12-02 01:01:31) and the same for `10.43.50.69:8000` ×6
   (first 12-02 15:41:52) **[M]**. Both IPs are in the **Service** CIDR `10.43.0.0/16`
   (live pod IPs are `10.42.0.x`), so llama-swap dials the radiance **Service** and the
   dial is refused while no endpoint is Ready — the rollout-drain gap around the known
   Dec-2 12:31–13:00Z pod death and the 15:42:50Z `lkw9q→…→rrnjj` chain. These drops are
   *loud* (error row on the message) and the pipeline relaunches through them.
3. **CONTEXT WIDTH — FALSIFIED for these drops.** A regex sweep of every
   `session_message.data` error/error-part blob in the last 48 h for
   `context length|exceeds|too many tokens|262144|131072|status 400` returns **0 hits**;
   the 48 h error taxonomy is only `provider.rate-limit` 23, `aborted/Step interrupted` 18,
   `provider.internal 502` 22, `provider.transport ECONNRESET` 2 **[M]**. Radiance served
   100 % 2xx through both drop windows (§C). Oversized requests are not what dropped these
   sessions (the engine-knob facts the sibling scout pinned still stand as their own thing).

### B. The two drop signatures (mechanical, from `opencode.db`)

DB facts: parts are embedded in `session_message.data` (`content[]`, `time.{created,
firstToken,streamed,completed}`); `session_part` and `event` are **empty**; message role
lives in the `type` COLUMN, not in `data` (a `data.role` read silently yields `None` and
will mis-classify every row — recorded so no later agent repeats it) **[M]**.

| class | signature | who | when |
|---|---|---|---|
| **A** loud | last message `error = provider.internal 502 … connection refused` on a dead radiance Service IP | mostly children, `nmsg=3` | 12-02 01:01, 01:04, 15:41–15:42, 22:57, 23:30–23:36 |
| **B** silent | last assistant message has **no** `time.completed`/`finish`, no `error`; its last tool part is frozen `state.status:"running"` (`executed:false`); `session_v2.time_suspended` set (mostly == `time_created`), `time_busy` == created, `time_idle`/`idle_outcome` NULL, `resume_attempts` 0 (1–4 for the three pre-existing ones), and the parent's `job` row stays `status="running"` | **all 12 are `kind:"subagent"` children** across 6 worktrees (cf-140, cf-159, cf-160, cf-161, cf-165, cf-166, cf-167, cf-168) and 3 model routes (`gpu-ai/…-i4r`, `…-i4r-urgent`, `openrouter/qwen/qwen3.8-flash`) | 12-02 22:57:00, 22:58:22, 22:58:37, 23:01:59, 23:06:11; 12-03 00:29:13, 00:44:21, 00:46:02, **00:51:50 (the referenced `ses_dc69ebbf7ffe`, `agent-plan`, stuck on a `grep` shell part)**, 01:23:09–01:23:35 (6 in 26 s, two of them earlier scouts of this very ask), 01:50:28 |

Discriminator that separates dead from merely-idle **[M]**:
`SELECT * FROM job WHERE status='running'` → **12 of 12 rows are running**, every one
`kind:"subagent"`; three of them carry `time_updated = 2026-12-02 22:55:43` — the stray
server's boot second — and their children froze 60–100 s later. `time_suspended IS NOT
NULL` holds for **all** frozen sessions and for only 2 of 77 finished ones in the same
window (both alive-at-read: this scout and a live `agent-test`).

Mechanism **[I, from the v2.3.2 binary's embedded source]**: OpenCode 2.3.x runs sessions
on a durable workflow engine (`effect/workflow`, strings `SuspendOnFailure`,
`suspendedRetrySchedule` = 200 ms×1.5 capped 30 s, `session_v2.time_suspended`,
`resume_attempts` from migration `20260811161259_execution_claim_attempts`, plus the
`job` table with its `recovery` JSON). A run whose owning fiber is lost is marked
**Suspended** and is only resumed by the process that claims it; `resume_attempts = 0`
on every frozen session means **no process ever claimed them** — with two servers over one
DB, the run's in-memory owner and the process serving the UI are different, so nothing
resumes them and the card stalls forever. `job.recovery` names `parentSessionID` +
`childSessionID` + `agent` for each stuck row, so a watchdog can reap them mechanically.

### C. Radiance exoneration for class B (metrics windows)

Datasource UID `prometheus`; the metric carries a `class` label (`2xx`), **no `code`/
`status` label** (a `sum by (code)` query returns one anonymous series — recorded so the
next scout does not re-derive it) **[M]**.

| window | `increase(radiance:http_responses_total)` by class | `client_disconnect_total` | `http_admission_rejected_total` | `max(http_queue_depth)` |
|---|---|---|---|---|
| 20 m ending 12-02 23:10 | 2xx **120.5**, nothing else | 4.05 (pod `rrnjj`) | — | — |
| 40 m ending 12-03 01:00 (covers the 00:29/00:44/00:46/00:51 drops) | 2xx **336.1**, nothing else | 1.01 | **0** | **5** |
| 40 m ending 12-03 01:40 (covers the 01:23 six-drop burst) | 2xx **385.5**, nothing else | 1.01 | **0** | **5** |

Live gpu stack at read time: one engine pod `gpu-radiance-i4r-6d6577546f-rrnjj`
(10.42.0.232, age 9 h, **0 restarts**) and `gpu-llama-swap-649bfc94b4-9qg2m` (10.42.0.163,
age 32 h, 1 restart 12 h ago); the metric's historical `instance` set holds 14 pod IPs =
the churn. llama-swap's own access log at read time shows only
`POST /v1/chat/completions … 200 … "opencode/latest/2.3.2/cli"` in 6–55 s **[M]**.
No 4xx/5xx, no admission rejection, no queue pressure ⇒ **the Dec-3 silent drops are not
inference-stack events** **[I, strong]**.

### D. Probe recipes that worked (reuse these)

- `python3 - <<'EOF' … sqlite3.connect("file:…/opencode.db?mode=ro", uri=True) … EOF`
  (no `sqlite3` CLI; 1.9 GB DB; **use a separate cursor per nested query** — reusing one
  cursor silently truncates the outer loop to one row, which produced a false
  "1 session in 48 h" read this session).
- frozen set: last message `type='assistant'` AND `json_extract(data,'$.time.completed')`
  IS NULL AND `$.error` IS NULL; stuck jobs: `SELECT * FROM job WHERE status='running'`.
- server/process map: `grep -a 'message="cli starting"' ~/.local/share/opencode/log/opencode.log`
  (the `run=` id + `args=` name every server/CLI; `ps -eo pid,lstart,args`; `ss -tlnp`);
  parentage of a stray server: `tr '\0' '\n' < /proc/<pid>/environ | grep OPENCODE`.
- engine windows: `query_prometheus` on datasource `prometheus` with
  `sum by (class) (increase(radiance:http_responses_total[40m]))`,
  `sum by (pod) (increase(radiance:client_disconnect_total[40m]))`,
  `sum by (reason) (increase(radiance:http_admission_rejected_total[5m]))`,
  `max by (instance) (radiance:http_queue_depth)` (dashboard `radiance`, folder
  `Inference`). `offset` after `sum by …` is a PromQL parse error — pin the window with
  `endTime` instead.

### E. Owner-side actions, ranked (agent-inexecutable: process/infra + machine-local config)

1. **Retire the stray server**: kill PID **200562** (`opencode.exe serve --service`,
   127.0.0.1:49374) — it holds zero TCP connections right now (idle zombie) **[M]** — then
   restart the main `opencode serve :4096` + OpenChamber so the durable engine re-owns its
   runs and the 12 stuck `job` rows clear. Nothing self-heals them (`resume_attempts=0`).
2. **Pin the host wherever a session shells out to the OpenCode CLI**: every
   `opencode api …` call must run with `OPENCODE_HOST=http://127.0.0.1:4096` in its env (or
   go through `curl` against :4096). Launch points in this repo: `.agents/loops/card-
   reconcile.md:40` (the reconciler's `api get/post/patch` duties) and
   `scripts/agent-board-coord-gate.sh:208` (`opencode api get`, hourly) — this is the
   recurring trigger, so it will re-create the co-residency after any cleanup unless the
   pin ships. Machine-local `~/.config/opencode/opencode.json` is also owner-owned here.
3. **Re-queue the 12 frozen children** (they carry their `job.recovery`
   `parentSessionID`/`childSessionID`/`agent`): relaunch the stage per the pipeline's normal
   relaunch, and have the reconciler treat `job.status='running'` + stale child
   `session_message.time_updated` as a dead-run row → **Timeout** + alert (today's
   equivalent check cannot see this class, because the sessions look "busy", not dead).
4. **Class A (loud 502s)**: give the radiance rollout a drain — keep a Ready endpoint (max
  Surge-before-Ready ordering / a readiness gate on the engine's `/health`) or make
   llama-swap retry the dial, so the ~22 refused dials during Dec-2 churn stop killing
   children at `nmsg=3`.
5. `time_suspended IS NOT NULL` + a `job` row in `running` is a cheap, exact liveness probe
   for the reconciler; `pipeline_status`/session-record liveness alone misses it.

### F. Needs research (handed up, not answered here)

- Upstream OpenCode: is co-resident `serve --service` + `serve --port` over one data dir a
  known defect with a fix/flag (the 2.3.2 durable-workflow suspend/resume contract,
  `suspendedRetrySchedule`, and why `resume_attempts` stayed 0)? Needs a source, not a guess.
- Whether OpenChamber is the component that spawns the `--service` server when
  `OPENCODE_HOST` is absent, or the CLI itself (env evidence names the *session*, not the
  UI: `OPENCODE_SESSION_ID=ses_dd5ce36fcffe…`).

## D28 llama-swap route-flip ground-read (2026-12-03, agent-explore, repo + v2.4.1 tag source + live router, read-only)

Owner ruling D28: model `qwen3.8-flash-next-radiance` serves from the radiance-i4r lane endpoint
("I'm actually using i4r and this is easier than updating the context everywhere"). Four scout
questions, facts with citations. Engine source authority: `https://codeberg.org/StillDeadcode/`
`radiance/raw/tag/v2.4.1/<path>` (the D26 recipe); live authority: public router
`https://llama.spencerslab.com/v1` (keyless, gpu-ai provider baseURL `.opencode/opencode.jsonc:91`).

### 1. REPO TRUTH — where the model rows live, and the repoint table

- The llama-swap model config carries NO radiance row in `charts/llama-swap/values.yaml` (single
  radiance mention, a comment, :1368). Every radiance route is a `peers:` hop under
  `llama_swap.config` in `services/gpu/prod/values.yaml` — the shape the plant at
  `tests/services/radiance-relocation.sh:143` confirms (`llama-swap: config: peers:`).
- **THE row to repoint** — `peers.radiance` (fn): `services/gpu/prod/values.yaml:643`
  `radiance:`; :644 `proxy: http://gpu-radiance.default.svc.cluster.local:8000`; :645-646
  `models: [qwen3.8-flash-next-radiance]`; :647-649 timeouts 1800/30; :650-652
  `filters.setParams "priority?": 5`. **No `name:` field exists on any peer row** — the pinned
  schema `charts/llama-swap/tests/schema/config-schema.v266.json` allows peer keys exactly
  `{proxy, apiKey, tailcatKey, models, filters, timeouts}` (required proxy+models), and the
  golden render confirms (peers block `tests/golden/gpu.config.yaml:803-811`).
- **The existing i4r row** — `peers.radiance-i4r`: `services/gpu/prod/values.yaml:806` key; :807
  `proxy: http://gpu-radiance-i4r.default.svc.cluster.local:8000`; :808-809
  `models: [qwen3.8-flash-next-radiance-i4r]`; timeouts 1800/30; `priority?` floor **0**.
  Golden twin :823-829; evidence `tests/evidence/radiance-i4r-peers-expected.yaml`.
- **i4r SERVICE as rendered**: `gpu-radiance-i4r` (appset name law serviceName+appName,
  roster entry :221-224 `chart: radiance`), ONE port `http 8000` (`charts/radiance/values.yaml`
  service block; U-16 §3 LIVE: ClusterIP 10.43.50.69, port 8000→8000, Endpoints READY).
  Engine served id `qwen3.8-flash-next-radiance-i4r` (`RADIANCE_SERVED_ID` env,
  `services/gpu/prod/values.yaml:3033-3034`).
- **fn-svc consumers — exhaustive**: the string `gpu-radiance.default.svc.cluster.local:8000`
  occurs exactly ONCE in live config (`services/gpu/prod/values.yaml:644`). Everything else is
  test/doc surface (golden :809, evidence :40, `test_radiance_peer.py:50/:70`,
  `tests/notes/radiance-runbook.sh:408`, roster note :70, acceptance runbook :15/:310, this
  file). ⇒ **Repointing that one row orphans the fn svc from the router ENTIRELY** — no other
  model row keeps it. The Service object itself still renders (release `gpu-radiance`) but has
  no ready endpoints today anyway (U-16 §3; LIVE receipt §4 below: the id 502s).
- Git-vs-live posture (why D28 reads as easy): git authors fn `replicas: 1` (:1662) and every
  sibling 0; LIVE is inverted — the i4r pod is UP, fn has no pod (`gpu-radiance` Endpoints empty).
  The fleet-default id is served by NOBODY via the router right now (§4).

**ANSWER TABLE** — every row whose endpoint targets the fn-lane svc:

| row (peer key) | file:line | current endpoint | replacement value |
|---|---|---|---|
| `peers.radiance` | services/gpu/prod/values.yaml:644 | `http://gpu-radiance.default.svc.cluster.local:8000` | `http://gpu-radiance-i4r.default.svc.cluster.local:8000` |

That is the only live-config byte. `models:`, timeouts 1800/30, `priority? 5`, keyless ride
unchanged (D28: ids/catalog untouched). Wave twins of that byte: golden `gpu.config.yaml:809`
and evidence `radiance-peers-expected.yaml:40` (§4 list). After the flip the router holds TWO
peers (`radiance`, `radiance-i4r`) with the SAME proxy and different ids/floors — unprecedented
in this repo (open questions in §5).

### 2. NAME-MAPPING LAW — no divergence precedent; no model-rewrite mechanism

- **7/7 radiance peers carry peer-id == lane served-id**: fn :1741 `qwen3.8-flash-next-radiance`,
  q27 :2162, flash-tp1 :2428, q27-tp2 :2616, q27-i4r :2798, i4r :3034, long-context :3335 — the
  hop comment law "the one engine `--served-model-name` id (D7)" holds at every row. The
  long-context and q27-i4r rows do NOT differ from their engines either. **D28's flip is the
  fleet's FIRST public-id ≠ engine-served-id row.**
- Mechanisms that exist: schema `filters.setParams` — "Protected params like 'model' cannot be
  overridden" (config-schema.v266.json, setParams description) ⇒ **no model-rewrite at the peer
  layer**. The only rewrite llama-swap itself does is FQ→bare at forward
  (`peer/model` → bare id; `ReplaceRequestModel` measured in upstream `internal/router/peer.go`
  — cf-77 RESEARCH.md:59, cf-105 RESEARCH.md:949/:1480/:1528). Name alignment in this repo rides
  `RADIANCE_SERVED_ID` → `--served-model-name`, which D28 does NOT move. The `model_name`+
  `aliases` rows in `charts/llama-swap/values.yaml` (:1971/:2100) are STRATA run-config fields
  for the inner engine (direct/debug aliases), not peer machinery.

### 3. ENGINE TRUTH — the chat handler IGNORES the request's model field (VALIDATE exists, off the chat path)

All v2.4.1 tag-v2.4.1 lines (`core/server/server.cpp` = fetched `rad_server.cpp`, `core/server/oai.cpp` = `rad_oai.cpp`):

- Route: `router_.post("/v1/chat/completions", … handle_chat)` — server.cpp:107 (also `/chat/`
  `completions` :165). `handle_chat` server.cpp:1583 → `parse_chat_request` oai.cpp:2145 →
  **`read_model` oai.cpp:552-555**: reads `model` ONLY as the response echo identity ("The
  request's `model` when it names one; the served model's name otherwise"); any name, matching or
  not, is accepted and echoed. **No validation, no model_not_found on chat ⇒ IGNORE.**
- The validator that DOES exist: `names_loaded_model` oai.cpp:533-538 (declared oai.h:755) —
  mismatch ⇒ `err_bad("model", "must name the loaded model, <id>")` — but its callers are the
  media/audio routes only (clef.cpp, laya.cpp; images/videos/audio_gen/front/admin/mica/speech/
  nemotron35 = 0 hits). `handle_models` server.cpp:2417-2424 404s `not_found_error "no such
  model"` for `/v1/models/<id>` path-ids. `/v1/models` advertises `c.id = opt_.model_id`
  (server.cpp:2426) = the served name; `--served-model-name` is "the model id /v1/models lists
  and responses carry" (config.cpp:375, parsed :1276-1279).
- ⇒ A repointed `qwen3.8-flash-next-radiance` request forwarded verbatim to the i4r engine
  (served `qwen3.8-flash-next-radiance-i4r`) **completes and echoes back the requested id**
  (read_model keeps it) — catalog clients see the id they asked for; context truth 262144
  unchanged (D26).

### 4. TEST AUTHORITIES — what reddens (suite at 521P/9S per STATE.json D26/D27 rounds)

CI home: `.github/workflows/llama-swap-tools-tests.yaml` runs `charts/llama-swap/tests` and is
path-triggered by `services/gpu/prod/values.yaml` + `charts/llama-swap/**` — the wave runs there.
(`radiance-render-tests.yaml` runs `charts/radiance` only — untouched by a peers byte.)

| home | what it pins | effect of the flip |
|---|---|---|
| `tests/evidence/radiance-peers-expected.yaml` :40 | fn proxy URL (D13 SINGLE SOURCE; `models_states` append-only, models lists unchanged) | **must be re-authored by the TEST session** — consumers read it live and re-align |
| `tests/golden/gpu.config.yaml` :809 | rendered fn hop proxy byte | **surgical peers-block edit, landing round's paired obligation** (TEST_SPEC §1, "never a dev edit" per T3 docstring) |
| `tests/test_radiance_peer.py` | T1 :70 hard-coded proxy literal + docstring :50 + evidence deep-equal :63; T3 :162 8-key golden keyset (keyset unchanged → survives); T4 :231 substring `"gpu-radiance" in text` | **T1 RED** until the literal/docstring follow the evidence re-author; T4 stays green but becomes **vacuous** (every host being `gpu-radiance-i4r…` still contains `gpu-radiance`) — re-pin note for the test session |
| `tests/test_config_parity.py` | render↔golden semantic equality | red only between the values byte and the golden edit — same wave closes it |
| `tests/test_flashnext_blast_radius.py` | `_cf77_peers_carved` fn arm deep-equals live evidence; peers KEYSET sanctioned sets (:215-217) | keyset unchanged, evidence arm self-aligns → **green after the evidence re-author** |
| `tests/test_catalog_contract.py` | reads `peers.radiance.models` (:211) as serving authority; catalog trios | ids/catalog untouched by D28 → green |
| `tests/test_coexistence_wiring.py`, strata/vllm suites, `tests/pipeline-models/surface.sh` | zero proxy/URL pins for the fn hop (grepped) | green |
| `tests/services/radiance-relocation.sh` | TABLE reads LANE subtrees (replicas/mem/env), p7 pins only the strata proxies | green (fn hop URL is not a needle) |
| `tests/notes/radiance-runbook.sh` :408 | needle `gpu-radiance.default.svc.cluster.local:8000` in the acceptance runbook | reddens ONLY if the runbook doc loses the string; doc re-pin (`radiance-on-target-acceptance.md:15/:310`) rides the same wave (roster guard is already a pre-existing rc-1 red — quote, don't fix) |

Prose surfaces the wave should date (no test teeth): the fn hop comment block
(`services/gpu/prod/values.yaml:603-642` — "fn is the hourly runner's lane", the fn-id routing
law), `.agents/notes/radiance-multi-instance-roster.md:70` (fn row hop URL + "THE live steady
state" caption is already stale), the acceptance runbook lines above.

### LIVE receipts (2026-12-03, public router, keyless)

- `POST /v1/chat/completions` `model=qwen3.8-flash-next-radiance-i4r` max_tokens=8 → **200**,
  `"model":"qwen3.8-flash-next-radiance-i4r"`, `system_fingerprint "radiance-2.4.1"`, ttft 112 ms,
  61.9 tok/s — the i4r lane answers today.
- `model=qwen3.8-flash-next-radiance` (the fleet-default id) → **502** `"peer proxy error: dial
  tcp 10.43.117.146:8000: connect: connection refused"` — llama-swap dials the endpointless fn
  svc; exactly the dead default route D28 heals by the flip.
- `GET /v1/models` → 101 ids; peers advertise qualified: `radiance/qwen3.8-flash-next-radiance`,
  `radiance-i4r/qwen3.8-flash-next-radiance-i4r`, … (bare ids route too, cf-77 O1 law).

### 5. Open items for plan/test (facts only, no rulings)

1. Two peers with the SAME proxy is unprecedented here; upstream acceptance is safe-by-config
   (peers is a keyed map, per-entry lists) but upstream `internal/router/peer.go` was not read
   this session — a render-test witness in the wave proves it locally.
2. The flipped row keeps `"priority?": 5` while the same lane via `radiance-i4r` floors 0;
   catalog-trio clients send explicit `body.priority` and are unaffected — a set-if-undefined
   asymmetry only for bare clients. Plan should state the value it wants (D28 said only "endpoint").
3. Post-flip the fn lane is router-orphaned (git replicas 1 still renders the Deployment + svc;
   nothing routes to it). The at-most-one-TP2-up law already forbids fn+i4r co-boot, so the flip
   makes the i4r lane the DEFAULT — the replicas ledger (git 1/0 vs live 0/1) is an owner-side
   reconciliation the wave should name, not silently move.

RESULT
status: DONE
chunk: exploration
files_changed: [.agents/plans/2026/2026-11-cf-161-chore-update-radiance-1/EXPLORE.md]
commands_run: [grep/sed repo passes over services+charts+tests => pass, python3 schema read => pass, curl codeberg v2.4.1 raw (oai/server/config/front/media files) => pass, grep engine sources => pass, POST llama.spencerslab.com i4r completion => pass (200), POST fn id => 502-as-expected (receipt), GET /v1/models => pass (101 ids)]
deviations: none (read-only; only the ticket EXPLORE.md appended; no pipeline_* verbs; engine sources read at the D26 Codeberg tag recipe)
friction: none
open_questions: Needs research: no — everything closed from repo + tag-v2.4.1 source + live receipts. Plan-side decisions (not research): (a) the post-flip priority? asymmetry (5 vs 0 on one lane), (b) whether the replicas ledger (git fn=1/live 0) moves in this wave or stays owner-side, (c) test-session re-pin of the T4 substring vacuity.
next_suggested: hand this table to agent-plan for the D28 wave (values byte + evidence re-author + golden edit + doc/date riders + relocation note), then the standard test→dev→review loop.

## Live incident probe — refused dial to 10.43.117.146:8000 (2026-12-04, scout, read-only)

Context: an internal client failed `peer proxy error: dial tcp 10.43.117.146:8000: connection
refused` — the llama-swap 502 shape the LIVE receipts section above already identified as the
dead fn default route (D28 heals). Probes run at two timestamps: **2026-12-02T23:04Z** and
**2026-12-04T17:25Z** (`readonly-gpu-kubernetes` + `readonly-global-grafana`, datasource uid
`prometheus`).

### The refused IP is svc/gpu-radiance — class: SERVICE-WITH-NO-ENDPOINTS

- `svc/gpu-radiance` = **10.43.117.146**, port `8000/TCP`, selector
  `app.kubernetes.io/controller=radiance,app.kubernetes.io/instance=gpu-radiance,app.kubernetes.io/name=radiance`
  (the `instance=gpu-radiance` pin means NO other lane's pod can ever back it). Matched against the
  full 107-Service listing of ns `default` — unique holder of that IP.
- `endpoints/gpu-radiance` = **`<none>`** at BOTH probe times → zero ready backing addresses;
  kube-proxy REJECTs dials to a ClusterIP with no endpoints → client-visible `connection refused`.
  NOT a stale dead-pod-IP endpoint, NOT a pod-down-on-a-live-endpoint: the deployment
  `gpu-radiance` sits at **0/0 replicas** (its pods only existed in a 10-min window, below).
- All other radiance Endpoints: `gpu-radiance-flash-tp1`, `-long-context`, `-q27`, `-q27-i4r`,
  `-q27-tp2` all `<none>` (their deployments are all 0/0); only `gpu-radiance-i4r` has an endpoint.
  `gpu-llama-swap` Endpoints: `10.42.0.163:8080` (Dec 02) → `10.42.0.150:8080` (Dec 04, pod
  replaced in between) — proxy itself healthy.

### Radiance pods RIGHT NOW and the Dec-02 replacement chain

Only ONE radiance pod exists at either probe (label `app.kubernetes.io/name=radiance`):

| probe | pod | podIP | ready | note |
|---|---|---|---|---|
| 12-02 23:04Z | `gpu-radiance-i4r-6d6577546f-rrnjj` | 10.42.0.232 | 1/1, restarts 0 | created `2026-12-02T15:42:50Z`; env `RADIANCE_TP=2`, `RADIANCE_KV_CACHE_DTYPE=i4r`, served id `qwen3.8-flash-next-radiance-i4r`, radiance:2.4.1 |
| 12-04 17:25Z | `gpu-radiance-i4r-76465c6555-5fsz4` | 10.42.0.141 | 1/1, restarts 0 | age ~21h → rolled again ~Dec 03 20:2xZ (template hash churn = this ticket's rolling update) |

Node `gpu` **Ready** at both probes (k3s v1.36.5, single node, internal IP 10.0.22.205).

`up{job="radiance"}` 12h-range across the Dec-02 incident window (step 5m) — the i4r lane was
replaced THREE times that afternoon, and the fn deployment was fleet-swapped mid-window:

- `gpu-radiance-i4r-6f555cbdfc-p9zlp` @ 10.42.0.14 (the pod seen at 12:17Z): scraped up=1 until
  **12:40:36Z**, then gone — deleted when `gpu-radiance-i4r` scaled 1→0 @ 12:45Z.
- `gpu-radiance-86d6c658dc-svnxz` @ 10.42.0.209: ONE scrape, up=1 at **12:45:36Z** — the fn
  deployment `gpu-radiance` was momentarily scaled 0→1 (kube_deployment_spec_replicas 0→1 @ 12:45)
  and back **1→0 @ 12:55**. Only window in which 10.43.117.146:8000 would have been dialable.
- `gpu-radiance-i4r-6d6577546f-gcbpp` @ 10.42.0.223 (new template hash `6d6577546f`, i4r 0→1 @
  12:55): up 12:55→15:25Z.
- `gpu-radiance-i4r-6d6577546f-rm8rc` @ 10.42.0.229: up 15:35→15:40Z (2 points) — rolled again.
- `gpu-radiance-i4r-6d6577546f-rrnjj` @ 10.42.0.232: up 15:45→end of range.

### llama-swap right now (Dec 02 read; pod since replaced)

`gpu-llama-swap-649bfc94b4-9qg2m` Running 1/1; **restartCount 1**: previous container terminated
`2026-12-02T12:43:58Z` exit 255 (reason `Unknown`, but its tail ends in clean `received signal
terminated… shutdown complete` — a deliberate stop in the same 12:40–12:55Z change window, not a
crash-loop). Logs tails 60 lines, current + previous: zero upstream-refused lines — health 200s +
`POST /v1/chat/completions` 200s from `opencode/latest/2.3.2/cli` only. The refused-dial errors
surface to clients as the router 502 (peer `qwen3.8-flash-next-radiance` → endpointless fn svc),
not in the access tail.

### Grafana verdict (both probes concur)

- `up{job="radiance"}`: exactly ONE series (the i4r pod) — Dec 02: `10.42.0.232:8000`=1;
  Dec 04: `10.42.0.141:8000`=1. No fn-lane target exists while its deployment is 0/0.
- `vllm:num_requests_running` HAS a live series (`model_name="qwen3.8-flash-next-radiance-i4r"`,
  =3 at Dec 02 23:04Z, =11 at Dec 04 17:25Z): **the serving lane is UP and BUSY — not dead**;
  `count(up{job="radiance"})` never hit 0 across the Dec-02 12h window (the 12:45–12:55Z fn pod
  and back-to-back rolls covered the seams).
- No `type=Warning` events left in ns `default` at Dec 02 23:04Z (1h event TTL — the 12:4xZ churn
  had already aged out; the kube-state-metrics + up series above are the durable replacement trail).

### Chain for the refused IP (verdict)

`client → llama-swap peer "qwen3.8-flash-next-radiance" (fleet-default id) → svc/gpu-radiance
10.43.117.146:8000 → Endpoints <none> (deployment replicas 0, selector-pinned to instance
gpu-radiance) → kube-proxy REJECT → "connection refused"`. Serving lane i4r is healthy and was
never behind that IP (its svc is 10.43.50.69). State-change evidence vs the 12:17Z read: the
12:40–12:55Z fn-up/i4r-down swap, then i4r template rolls `6f555cbdfc-p9zlp → 6d6577546f-gcbpp →
rm8rc → rrnjj` (Dec 02) → `76465c6555-5fsz4` (Dec 03) — consistent with cf-161 rolling-update
churn. D28's default-route flip remains the cure; until it lands, any client routing the bare
`qwen3.8-flash-next-radiance` id keeps hitting the endpointless fn svc.

## D30 pod-scoped CAP_IPC_LOCK ground-read (2026-12-05, agent-explore, kernel v7.3 + engine v2.4.1 + runtime sources + live pod, read-only)

Question (DECISIONS D30): can pod-scoped CAP_IPC_LOCK REPLACE the D18 node drop-in
(`LimitMEMLOCK=infinity` on k3s.service, owner-executed, full-node roll)? Sources fetched
TODAY: kernel `https://raw.githubusercontent.com/torvalds/linux/v7.3/<path>` (mm/mlock.c,
include/linux/mman.h, mm/shmem.c, security/commoncap.c, io_uring/io_uring.c,
Documentation/admin-guide/sysctl/vm.rst, include/linux/mm.h) [K]; containerd `v2.3.4` raw
(internal/cri/opts/spec_opts.go, internal/cri/server/container_create.go,
pkg/oci/spec_opts.go) + runc `v1.4.0` tree + kubelet `v1.36.5`
(pkg/kubelet/kuberuntime/security_context.go) [RT]; engine
`https://codeberg.org/StillDeadcode/radiance/archive/v2.4.1.tar.gz` (tarball sha256
`89439a4bc3b6f336…`, fetched-tree grep; line content matches RESEARCH R2's [E1] quote
byte-for-byte) [E]; repo render (`helm template radiance charts/radiance --set
domain=… --set clusterName=gpu`, helm from `~/.local/bin`) [D]; live pod
`gpu-radiance-i4r-76465c6555-976qc` on node `gpu`, started 2026-12-05T17:56:42Z
(readonly-gpu-kubernetes `pods_get` + `pods_log`) [M].

### Q1 KERNEL — the cap bypass is REAL, `capable()` reads the EFFECTIVE set, and the uid-65532 shape can never hold it

The launcher's `can_mlock`/`mlock_future_check` do NOT exist at v7.3 (nor at v6.12 — grep
zero hits); the rlimit decision lives at four sites, all fetched at tag v7.3 [K]:

| Path | Site | Exact condition (refuses only if …) |
|---|---|---|
| EPERM gate (mlock/mlock2/mlockall) | `mm/mlock.c:40-47 can_do_mlock()` | `RLIMIT_MEMLOCK == 0 && !capable(CAP_IPC_LOCK)` — with the 8 MiB soft limit non-zero this gate always passes here |
| `mlock()`/`mlock2()` | `mm/mlock.c:654` (`do_mlock`) | `!((locked <= lock_limit) \|\| capable(CAP_IPC_LOCK))` — **a cap holder SKIPS the rlimit outright** |
| `mlockall()` | `mm/mlock.c:777-778` | `!(!(flags & MCL_CURRENT) \|\| (mm->total_vm <= lock_limit) \|\| capable(CAP_IPC_LOCK))` — same skip |
| locked-shmem (`SHM_LOCK`) | `mm/mlock.c:804-830 user_shm_lock()` (called from `mm/shmem.c:2907`) | `(memlock == LONG_MAX \|\| memlock > lock_limit) && !capable(CAP_IPC_LOCK)` — **the `allowed=0` branch needs BOTH over-limit AND no cap** |

So D30's kernel premise holds **as a rule** on the node's 7.3 line — and `vm.memlock_cap_mode`
(D6's candidate reading) is MOOT: zero hits across v7.3 `mm/mlock.c`, `include/linux/mm.h`,
`security/commoncap.c`, `io_uring/io_uring.c` and `Documentation/…/sysctl/vm.rst`, and zero
at v6.12 `mm/mlock.c` — the sysctl never reached mainline (it belonged to the io_uring RFC
that was resolved instead by `b59cabf9b4ac`; v7.3 `io_uring.c:2073,2739` still prints "ring
memory is not charged to RLIMIT_MEMLOCK, hence no user"). The owner's U-read list shrinks
accordingly: `CapEff` + `/proc/<pid>/limits` are the only node reads that matter.

Decisive half: `capable()` tests the EFFECTIVE set — `commoncap.c:82`:
`cap_raised(cred->cap_effective, cap) ? 0 : -EPERM`. And the CRI → runc → execve chain makes
CapEff=0 for the exec'd uid-65532 process, every link pinned today [RT]:

1. **kubelet**: `allowPrivilegeEscalation: false` → `synthesized.NoNewPrivs =
   securitycontext.AddNoNewPrivileges(effectiveSc)` (v1.36.5
   `pkg/kubelet/kuberuntime/security_context.go:90`).
2. **containerd v2.3.4**: `WithCapabilities` (`internal/cri/opts/spec_opts.go:198-234`) maps
   drop-ALL → `oci.WithCapabilities(nil)` and add → `oci.WithAddedCapabilities`; both write
   **Bounding/Effective/Permitted ONLY** (`pkg/oci/spec_opts.go:1067-1080` and
   `WithAddedCapabilities` — Inheritable is merely filtered, Ambient NEVER written). Then
   `container_create.go:873-879`: *"Clear all ambient capabilities. The implication of
   non-root + caps is not clearly defined in Kubernetes. See
   kubernetes/kubernetes#56374 … Keep docker's behavior for now"* → `WithoutAmbientCaps`
   (`spec_opts.go:241-249`, `Ambient = nil`). No-new-privs rides `:883-885`. Also
   `spec_opts.go:193 s.Process.Rlimits = nil` (cri#515) — the container inherits k3s.service's
   8 MiB (R2 [C1]/[C3] unchanged).
3. **runc v1.4.0**: init wraps the uid drop with keep-caps — `SetKeepCaps` →
   `setupUser` (setresuid 65532) → `ClearKeepCaps` → `ApplyCaps`
   (`libcontainer/init_linux.go:340-364`); `ApplyCaps` (`libcontainer/capabilities/capabilities.go:109-149`)
   sets EFFECTIVE/PERMITTED/INHERITABLE/BOUNDING from the spec then **`ResetAmbient()`** and
   re-raises only the spec's ambient list — which CRI emptied, so ambient stays empty. NNP is
   raised by `prctl(PR_SET_NO_NEW_PRIVS)` (`standard_init_linux.go:152-156`).
4. **kernel execve** (`security/commoncap.c cap_bprm_creds_from_file`, v7.3): `get_file_caps`
   begins `cap_clear(bprm->cred->cap_permitted)` (:~956 region, unconditional at every exec);
   then `pP' = (pI & fI) | (fP & bset) | pA'` and `pE' = fE ? pP' : pA'` (:966-983, verbatim
   kernel comments). The radiance binary carries no file caps and `pA'` is empty → **pP'=pE'=0**
   regardless of keep-caps (that flag only guards `setresuid`, is cleared at :992, and plays no
   role in the execve formula). NNP additionally downgrades any gain (:946-955), sealing the
   file-caps workaround too.

Net: the serve process runs `CapBnd ⊇ {IPC_LOCK}` (visible in `pods_get`/the spec — which is
what the C06 SPEC witness legitimately reads), `CapEff = CapPrm = ∅`. **The cap is not
"missing from the pod" — it is present at every level the CRI can express and structurally
cannot reach the effective set at uid 65532.** The only shapes where it would: `runAsUser: 0`
(D15 route R3 — reverses the `values.yaml:410-441` dedicated-UID ruling, owner-only) or an
ambient-caps channel that kubelet/containerd do not have (k8s#56374, open since 2017).

### Q2 ENGINE v2.4.1 — what the warning checks, what gets pinned, and what would silence it

Full-tree mlock census at the tag: **two** lock sites, both `mlock2(MLOCK_ONFAULT)`;
**`mlockall` is NEVER used and `setrlimit`/`prlimit` have zero call sites** (tree grep, closes
the `[E9]` fact independently) [E]:

- `core/device/aql.cpp:4530-4542 lock_against_swap()` — THE warning site ("`RLIMIT_MEMLOCK is
  8.00 MiB`"): fires ONLY when `::mlock2(p, len, MLOCK_ONFAULT) != 0` (:4531); the
  ", RLIMIT_MEMLOCK is …" clause appends whenever `rlim_cur` is finite (:4536) **without
  consulting CapEff**; `static atomic said` = once per process (:4532-4533).
- Called from `pin_pieces()` :4676 (`"the pinned range"`, private anon — host pools at
  `--host-pool-mib` split per rank, and the `HostArena` stores: `core/mem/hostarena.h:1-13`
  *"fixed-size slots of pinned host memory … Backs two stores: the KV tiers' block arena …
  and the linear-state snapshot store"*, i.e. the prefix-cache tier AND the checkpoint store)
  and `pin_pieces_file()` :4728 (`"the shared file range"`, tmpfs).
- `core/format/table_copy.cpp:81` — `mlock2` of the locked **n-gram RAM copy** (the D31 tier;
  its refusal is exactly why `--ngram-placement auto` avoids RAM — see the live note line in
  [M]). **The D30/D18 remedy and D31 share one gate: whichever route makes lock_against_swap
  succeed is also what unlocks the ngram RAM tier.**
- After the swap-lock, `lock_pieces()` takes the DRIVER pin (`hsa_amd_memory_lock_to_pool`,
  1 GiB pieces) — NOT charged to RLIMIT_MEMLOCK: engine's own law,
  `core/engine_hostmem.h:35-37` *"for an mlock()ed copy (`mlocks`), RLIMIT_MEMLOCK unless the
  process has CAP_IPC_LOCK. Pinned memory a card reads is a driver userptr mapping, which
  RLIMIT_MEMLOCK does not count."* Admission sites that deliberately skip the check:
  `kvstream_host_gate(…, mlocks=false)` (`core/kvstream/bringup.cpp:148`) and
  `engine_bringup.cpp:542-543` ("no memlock check, since card-read pins are not charged").
- The engine KNOWS the cap rule at its other face: `lockable_room()`
  (`core/engine_bringup.cpp:316-337`) reads `/proc/self/status` VmLck+CapEff and blames the
  limit only when `mlocks && !((caps >> 14) & 1)` (bit 14 = CAP_IPC_LOCK).

**Would IPC_LOCK alone silence it (VmLck > 0)?** For `mlock`/`mlock2`/`mlockall`/`SHM_LOCK`
the ONLY privilege consulted is CAP_IPC_LOCK — `CAP_SYS_RESOURCE` appears nowhere in the four
Q1 sites and plays no role (it would only let the process RAISE its own rlimit, which the
engine never tries). So **an EFFECTIVE IPC_LOCK suffices — but the pod shape cannot make it
effective (Q1), so pod-scoped IPC_LOCK alone does NOT silence the warning and does not need
CAP_SYS_RESOURCE either.** A raised rlimit (the D18 drop-in) silences it for every uid shape.
Receipt nuance for D18's acceptance pair: `VmLck > 0` is ALREADY true today — ranges lock
successfully until the ~8 MiB per-mm budget is exhausted; today's boot refused at
`the pinned range 0x7efdc9e00000 (1.19 MiB)` [M], i.e. after ~6.8 MiB had already locked. The
meaningful pair is **no boot warning + VmLck at GiB scale**, not VmLck>0.

### Q3 REPO — what renders today, and every pin that watches it

Chart DEFAULTS render == live pod == the C06 PIN maps, all three agreeing today:
pod `{fsGroup: 65532, fsGroupChangePolicy: OnRootMismatch, runAsGroup: 65532, runAsUser:
65532, seccompProfile: Unconfined, supplementalGroups: [486]}`; serve container
`{allowPrivilegeEscalation: false, capabilities: {drop: [ALL], add: [IPC_LOCK]}}`
(`charts/radiance/values.yaml:563-585`, the container FORM); fetch-init drop-ALL, no add
(`:643-650`). Live `pods_get gpu-radiance-i4r-76465c6555-976qc` (node `gpu`, today): byte-
identical, `radiance:2.4.1`, and the boot log STILL carries
`W[0] device: the pinned range … (mlock2: Cannot allocate memory), RLIMIT_MEMLOCK is 8.00 MiB`,
`system … cgroup memory 110.00 GiB | memlock 8.00 MiB` and
`I note memlock-limited …` [M]. **There is no caps channel to author and nothing to add: the
lane blocks in `services/gpu/prod/values.yaml` carry NO securityContext at all** (the grep hits
`:932-942`/`:1027-1033` are open-webui and an mcp podTemplate, not radiance) — caps are chart
FORM (one edit = every release, the D6 blast radius), and per Q1 no per-pod field exists that
could make the cap effective anyway.

**TEST-AUTHORITY BLAST RADIUS (dev/test handoff list).** Everything that reddens if the caps/
securityContext SET is touched — the handoff list if any future ruling changes it (for D30-as-
asked, "keep IPC_LOCK where it is", this list is already green and stays green):

1. `charts/radiance/tests/test_render.py:113-124` `test_ac2_container_capabilities_and_escalation` — drop==[ALL], IPC_LOCK∈add, allowPrivilegeEscalation is False (chart-defaults render).
2. `charts/radiance/tests/test_render.py:86-110` `test_ac2_pod_security_context` — seccomp Unconfined, `supplementalGroups == R.SUPPLEMENTAL_GROUPS` (testlib `:290` = [486]), runAsUser/runAsGroup int≠0, fsGroup int.
3. C06 block `test_render.py:570-760`: `MEMLOCK_TOKENS` `:585`; `PIN_POD_SC`/`PIN_SERVE_SC`/`PIN_INIT_SC` `:594-604`; `test_c06_caps_spec_witness_reaches_every_release` (parameterized over `R.ALL_LANE_NAMES` = all SEVEN lanes — per-lane renders); `test_c06_planted_cap_removal_reddens_naming_the_lane`; `test_c06_security_context_zero_diff_guard` (render EQUALS the PIN maps — **any caps/secCtx value edit in the FORM reddens pod, serve and init separately**); `test_c06_note_states_the_settled_chain_and_the_seven_lanes` (prose authority: notes must keep claim (i) no PodSpec field sets RLIMIT_MEMLOCK, (ii) cap ships + live-verified, (iii) **the raise is a NODE drop-in, owner-executed, full-node roll**, and the `mlocks = false` admission); `test_c06_no_effectiveness_claim_anywhere_touched` (reddens any surface implying "IPC_LOCK ⇒ mlock works" or a swap-lock "no drop-in needed" window); `test_c06_decoupling_no_memlock_condition_in_the_lane_surfaces` (lane values + catalog rows must not carry `mlocks`/`IPC_LOCK`/`RLIMIT_MEMLOCK`).
4. `charts/radiance/tests/test_c03_generic_shell.py:638` + `:698` — the invariance legs compare `securityContext` (serve container field + init container field) byte-equal against the fixtures.
5. `charts/radiance/tests/evidence/pre-move-render-radiance.yaml:107-111,169-186` and `pre-move-render-radiance-q27.yaml:91-95,152-154` — immutable pre-move fixtures pinning `IPC_LOCK`/runAsUser/seccomp bytes (capture law: NEVER edited; a new era re-captures via `capture_c03_fixtures.py`, whose `:9` lists securityContext among the byte-equal properties).
6. Notes prose read by leg 3: `.agents/notes/radiance-host-tuning.md` §2, `radiance-on-target-acceptance.md`, `radiance-multi-instance-roster.md`, plus `charts/radiance/templates/NOTES.txt` ("no drop-in needed" needle).

NOT pod-cap authorities (do not touch for this): `tests/pipeline-models/surface.sh` `capabilities` hits = the MODEL CATALOG's input/output/tools keys; `charts/llama-swap/values.yaml:1130` + `charts/llama-swap/tests/test_cf143_naming_flip.py:386` = another chart's own caps note (its realized-caps wording, unchanged by radiance FORM edits).

### Q4 VERDICT — NO. Pod-scoped IPC_LOCK is not an ALTERNATIVE to the D18 drop-in; it is TODAY'S SHAPE, and it is inert by kernel+CRI design

Chain: kernel exempts only an **effective** CAP_IPC_LOCK holder (v7.3 mlock.c:40-47/654/777-778/817
+ commoncap.c:82) [K] → the CRI gives bounding/effective/permitted, clears ambient, and the
execve formula at uid 65532 without file caps yields pP'=pE'=0 (containerd
container_create.go:873-879 + oci spec_opts + runc init_linux/capabilities + commoncap.c
:966-983) [RT] → the engine's `mlock2` therefore hits the 8 MiB budget and prints — still, on
today's pod [M][E] → the warning is silenced only when the lock SUCCEEDS, which needs either
the uid-0 shape (owner-reversed D15 R3, not chosen) or a raised inherited rlimit (D18).
`CAP_SYS_RESOURCE` is never consulted on the mlock paths; adding caps beyond IPC_LOCK changes
nothing. **D18's node drop-in stands as the only live remedy for the swap-lock**, with its
documented blast radius; the residual it uniquely covers vs any hypothetical per-pod route:
it raises the inherited rlimit for EVERY workload on node `gpu` (all pods inherit k3s.service;
none of them can express the cap effectively as non-root either), and it needs zero per-workload
edits. The cgroup law is identical under both routes — locked bytes count against the pod's
`memory.max`/`memory.unevictable` (engine `cgroup_least_room` [E]; today's print
"cgroup memory 110.00 GiB" [M]) — cf-143 D30 class, already inside the printed budgets.
**Acceptance shape stays D18's, refined:** after the drop-in, the boot warning must not
reappear AND VmLck must be at GiB scale (VmLck>0 alone is already true — ~8 MiB locks before
the budget bites; Q2). Forward link: whatever route lands is also the gate on D31's ngram RAM
tier (same `mlock2`, `table_copy.cpp:81`).

Scout notes: (a) U-14 (distro-build caveat, openSUSE `-1-default`) is now the only remaining
kernel-side unknown and the A/B probe in R2.4 settles it without the changelog;
(b) the live i4r pod chain today (`5fsz4` → Completed at 47h, `976qc` Running since
17:56Z, one `Unknown` sibling) is ordinary Recreate churn but worth the receipt owner's eye
if a D18-after read wants a stable pod to read.

## D32 "raise the limit" ground-read — the RAM (PLE) placement gate, host-pool semantics, live freshness (2026-12-05, agent-explore, v2.4.1 tag source + live pod + live TSDB, read-only)

Owner ruling under ground-read: D32 "raise the limit" — RAM ngram/PLE placement on radiance-i4r
WITHOUT trading the 16 GiB prefix-cache tier. Base: RESEARCH Round 5 (47.68 GiB table, the
placement gate it priced at `110 − 2×24576 − 16384 − host_late − 4 ≈ 42 < 47.68`, node
MemAvailable 49.69 GiB, three unprinted facts). All v2.4.1 paths below are the tag tarball
(`codeberg.org/StillDeadcode/radiance/archive/v2.4.1.tar.gz`, tree re-fetched this run at
`/tmp/opencode/rad/radiance`; line numbers re-verified against the extracted tree).

**HEADLINE (two corrections + one world-change):**
1. **Round 5's cgroup refusal was a tp-double-count.** `--host-pool-mib 24576` IS the model
   total: the parse divides by tp (`c->host_pool_mib /= std::max(c->tp,1)` [config.cpp:1804-1806],
   help "pin equal shares of it (N / --tp each)" [config.cpp:120-121]), and the gate's
   `tp × host_pool_total_mib()` [engine_bringup.cpp:622] re-multiplies the **per-rank** total back
   to the whole. The pool term is **24576 MiB, not 49152**. Corrected `still` ≈ **42.7 GiB**, and
   the **cgroup face PASSES at the current 110 Gi band** (room ≈ 106-108 − 42.7 − 4 ≈ 60 ≥ 47.68).
   **The binding face was always the node-side `MemAvailable` check, which the pod band does not
   move at all.** "Raise the limit" aimed at the cgroup face therefore buys nothing for the gate.
2. **The lane authors no knob that matters here, and no host-pool shrink is safe**: today's boot
   prints the host pool with **54 MiB free after expert overflow** — every GiB taken from it lands
   straight on the KV side (M bar 20, already PROVISIONAL-open at the predicted 8.4 print).
3. **The node changed mid-read (evening 2026-12-05):** the gpu VM's guest RAM moved
   **143.81 → 172.65 GiB** (node capacity/allocatable now 181035592Ki), the **D18 memlock drop-in
   LANDED** (boot prints `memlock unlimited`, zero mlock2/RLIMIT refusal lines in the new boot),
   and the lane Recreated to pod `gpu-radiance-i4r-76465c6555-cxq26`. On this enlarged guest the
   node-side check **passes at empty-lane boot** (guest-scale) — but the PVE host behind it still
   prints **92.13 GiB physical** (U-35, below), so "passes" is guest-scale arithmetic only.

### Q1 — THE NODE-SIDE GATE, EXACTLY (v2.4.1 source)

Gate site: `Engine::resolve_table_placement` [engine_bringup.cpp:530-783]. The n-gram RAM test:

```
const int64_t still = (int64_t)cfg_.tp * cfg_.host_pool_total_mib() * MiB +   // engine_bringup.cpp:622
                      cfg_.prefix_cache_mib * MiB + host_late;                // :623
int64_t need = align_up(ngram_bytes, 2 MiB);                                  // :624 (= 47.68 GiB)
const bool room = !card && lockable_room(need, still, host_margin_bytes(),
                                         !ngram_device, &ram_why);            // :727-728
if (ng == Ram) { if (!room) { RAD_ERR(...cannot be held...); return RAD_E_NOMEM; } }  // :729-734
```

`lockable_room` [engine_bringup.cpp:316-357, engine_hostmem.{h,cpp}] runs THREE checks, all must
pass, all in bytes (prints are GiB):
- **(a) RLIMIT_MEMLOCK — only when `mlocks` (i.e. `!ngram_device`, host gather) AND no effective
  CAP_IPC_LOCK (CapEff bit 14)**: refuses if `rlim_cur < VmLck + need` [:329-335]. As of this
  evening it is **`memlock unlimited`** on this node (D18 landed) — check (a) is inert either way
  now; U-32's device-vs-host reading no longer decides boot.
- **(b) NODE: `MemAvailable − still − margin < need → REFUSE`** [:336-345]. Plain `/proc/meminfo`
  `MemAvailable` — node-scale as the **guest** sees it; no fixed floor; it already nets reclaimable
  page cache (which is why "reclaimable slack" behind MemAvailable is not recoverable — the number
  is already inclusive of it).
- **(c) EVERY memory cgroup level leaf→root: `room − still − margin ≥ need`**, where
  `room = memory.max − (memory.current − file)` (v2; v1: `limit_in_bytes − (usage − cache)`)
  [:346-355; engine_hostmem.cpp:10-41; header comment :10-13 "a container's --memory, which the OOM
  killer enforces whatever MemAvailable says"]. For this pod that is the 110 GiB pair.
- `margin = host_margin_bytes() = max(--host-headroom-mib, broker margin)` [:305-307]; the lane
  authors nothing → **engine default 4096 MiB** [rad_core.h:1008; there is NO chart FORM arm for
  `--host-headroom-mib` — lanes cannot author it through the chart].

**Would 49.69 (or 49.11) GiB have passed?** No, and not by a small margin — the brief's framing
"margin < 2.01 GiB" inverts the shape: the comparison is `avail ≥ still + margin + need`, and the
lane's OWN future allocations are inside `still`, not inside `avail`. Printed inputs (boot receipt
below): pool term 25.19 GiB (2 × 12895 MiB, incl. the 606.25 MiB/rank embedding the default
`--embedding-placement ram` pins [rad_core.h:1046 `host_pool_total_mib()`]) + tier 16.00 + host_late.
**`host_late` = `ck_store + host_arenas`** [engine_bringup.cpp:2337]; at the table-placement point
`--checkpoint-slots auto` is charged at **`kCheckpointSlotsFloor` = 8** snapshots (8 × 112.73 MiB ≈
**0.88 GiB** [engine_bringup.cpp:2226-2233; mem/prefix.h:186; slot bytes printed]), not the 163/180
the later `configure_kv` resolves — **the slot store is sized AFTER the tables "from the memory the
tables leave"** (:2226-2228 comment; today's boot: 180 × 112.73 MiB = 19.82 GiB on the enlarged
node, previously 163 × 112.73 = 17.94 GiB at the 1/8-of-RAM cap on the old one). host_arenas is the
per-rank host-domain arena sum, order ~0.1 GiB. → **host_late at the gate ≈ 1.0 GiB; total node-side
demand `still + margin + need` ≈ 42.7 + 4 + 47.68 ≈ 94.3 GiB.**

### Q2 — HOST-POOL SEMANTICS (settled)

- **Author:** the LANE env `RADIANCE_HOST_POOL_MIB: "24576"` [services/gpu/prod/values.yaml:
  3164-3165] through the chart FORM's OPTIONAL absent-means-absent arm [charts/radiance/values.yaml
  :291-292]. The engine default is 0 [rad_core.h:1007]; the FORM renders it into the model entry.
- **Per-rank vs global:** flag = MODEL TOTAL, split evenly (help "N / --tp each" [config.cpp:120-121];
  divide at parse [config.cpp:1804-1806]; report row multiplies back [config.cpp:1886];
  `host_pinned_bytes` sums `tp ×` [engine.h:116-117]). Boot confirms: rank budgets 12.59/12.54 GiB
  (= per-rank pool 12285/12237 MiB after the per-rank-overflow re-split + 607 emb).
- **EAGER.** One `RAD_MEM_HOST_MAPPED` (kernel-addressable pinned, hipHostMalloc-class, THP-backed —
  node advertises `hugepages-2Mi: 0` so madvise-THP, not reserved hugetlb) allocation per rank at
  `Pools::configure` [mem/pools.cpp:175, 220-226]. Resident from boot; charged to the pod cgroup
  anon (D30 law) and to node anon; `still` prices it before it exists.
- **What consumes it on this lane (no `--kv-resident`):** (1) **routed-expert overflow** — the
  `expert_tiered` tier: boot "note experts-from-host: **11.97 GiB of weights a rank** live in the
  pinned host pool"; (2) the **token embedding** 606.25 MiB/rank (default `--embedding-placement
  ram`, printed in both the placement line and the pool report "the host pool holds the 606.25 MiB
  the placement flags put there"); (3) mover staging / O_DIRECT landing zone / zero-copy sites
  [mem/pools.cpp:220-226]. NOT in it: the prefix host tier (separate 16 GiB allocation — the
  `kv tiers:` print, counted tp-free in `host_pinned_bytes`), the checkpoint slot store (separate,
  19.82 GiB today), KV streaming (`--kv-resident` — absent).
- **Cost of 24576→16384 (or any shrink): none is free at seqs-20.** The pool runs with **54 MiB
  free** after overflow (both ranks — printed twice), and `--weights-disk-tier` is NOT authored and
  has no FORM arm, so experts the host pool cannot hold must fit VRAM: every GiB cut moves ~1 GiB
  of experts onto the card, taken from the 9.50 GiB/card KV pool (the same pool the seqs-20 admission
  history — stalls at ~33% — already prices), worsening the M print the receipt gate holds at bar
  20 (PROVISIONAL-open at the predicted ~8.4). The prefill ring already starves ("gets no ring …
  a larger --host-pool-mib makes room"). **There is no shrink that is safe at seqs-20; the lane-safe
  host-pool value is 24576 (leave it).**

### Q3 — LIVE FRESHNESS (readonly; TWO stamps — the world moved between them)

**Epoch A (early read, guest at 143.81 GiB):** node `gpu` MemTotal 143.81 / MemAvailable **49.11**
GiB (Round 5's 49.69 drifted −0.58); pod `976qc` WS 62.44 GiB (≈ pinned 59.64 anon + ~2.8); all
other pods ≈ 27.6 GiB WS (llama-swap 10.97, coder 3.49, …); node MemTotal == capacity == allocatable
150796908Ki — **no kube/system-reserved** (k3s default; eviction thresholds the only cushion). The
3 h MemAvailable series across the 17:56Z Recreate: steady 45.6-46.4 → old-lane death ~17:40 →
**peak 66.0** (lane-less window), 57.7-63.4 through pod start, decay to ~49 as the engine pinned.
That run never showed more than ~66 GiB even lane-less — the freed ~60 GiB of anon came back as only
~+20 GiB of MemAvailable (epoch-B lens: the guest's free-RAM print is not physical — below).

**Epoch B (evening read — the receipts for the ruling):** pod **`gpu-radiance-i4r-76465c6555-cxq26`
Running 1/1, ~7 min old** at read (sole pod; the old chain cleaned); node capacity/allocatable
**181035592Ki = 172.65 GiB**; guest MemTotal **172.65** / MemAvailable **87.16** GiB; i4r WS 63.42
GiB; all other pods together 15.16 GiB WS (slack today: co-tenancy is light — coder off-node).
Boot receipts from `cxq26`: `cgroup memory 110.00 GiB | memlock unlimited` (D18 LANDED; zero
mlock2/RLIMIT refusal lines in this boot — its acceptance "no boot warning" half is satisfied; the
VmLck-at-GiB half needs no exec to read — the engine-side "pinned by this process **61.51 GiB**"
line covers the owner-leg intent); `ttm.pages_limit 86.32 GiB`; checkpoint slots auto **180 ×
112.73 MiB = 19.82 GiB** (no 1/8 clamp — the clamp moved to ~21.6 with the RAM raise); placement
lines unchanged (`disk: as asked`, embedding `ram (default)` 606.25 MiB/rank, towers vram); host
pool budgets/ranks and the 54 MiB-free line byte-identical to the old pod; libavx prints the
4096-byte-span fallback (no DIOALIGN on this filesystem) — the known btrfs fact, first boot-printed
receipt.
**PVE host (`pve-gpu` node-exporter): MemTotal 92.13 GiB (unchanged all day) / MemAvailable 55.64.**
The guest now prints 172.65 GiB over a 92.13 GiB physical host: the guest's MemAvailable is
**print-scale, not physical** — the D30 print-vs-cgroup law one tier up, at NODE scale. What backs
the inflation (balloon config, host RAM plans, KSM) is U-35, owner infra — the agents have no PVE
surface.

### Q4 — THE HONEST MENU (demand: node-side `avail ≥ 94.3`; cgroup `room ≥ 94.3`; runtime PIN `limit − printed-pinned ≥ 4 GiB` [receipt_gate.py:169])

| Option | Cgroup face (engine gate) | Node face (engine gate) | Runtime band ledger | Verdict |
|---|---|---|---|---|
| (a) band 110→120 ALONE | PASSES at 110 already (~106−42.7−4≈60 ≥ 47.68) — **band is not the gate face** | **band-independent.** FAILS on the old 143.81 guest (peak avail ~66 < 94.3); PASSES on the 172.65 guest at empty-lane boot (~150 ≥ 94.3, gate-scale avail) | ram-funded anon ≈ pool 25.19 + tier 16.00 + ck ~19.8 + table 47.68 + arenas/RSS ~2.5 ≈ **111 GiB** → **110 Gi band FAILS** (slack < 4 PIN law, D30 OOM class); **120 Gi passes** (slack ~9, print adjudicates) | **NECESSARY, NOT SUFFICIENT** — 120 Gi is required for RUNTIME, not for the gate; it "passes" only because the node RAM raise landed independently |
| (b) band + host-pool shrink | as (a) | Shrink saves `still` 1:1 (8 GiB → demand 86.3) — still > 66 on the old guest; on the new guest it isn't needed | Pool has **54 MiB free**; ANY shrink pays in KV/M (Q2). **No shrink is safe at seqs-20** | **REJECTED** — no shrink qualifies; 24576 stays |
| (c) tier trade (out of scope by ruling) — shown for the arithmetic | passes | on old guest: 4 GiB tier → demand ~82.3 > 66 → **the old node could NEVER boot ram without the trade AND co-tenant drain — Round 5's "passes on a quiet node" was unachievable in practice** (guest avail never printed > ~66) | — | not needed on the new guest; not sufficient on the old one |
| **(a′) ram + band 120 + host-pool 24576 + tier 16384 (the shape the ruling implies)** | **PASSES** | **PASSES at guest scale on the 172.65 guest** when the old lane is gone (Recreate does guarantee that ordering — observed); FAILS mid-life over a running lane (94.3 + 60 live) | **PASSES at 120** (~9 slack); FAILS if left at 110 | **THE ONLY SHAPE THAT PASSES BOTH ENGINE GATES — conditional on U-35** |

**The physical caveat (decisive for the owner):** both engine gates read GUEST prints. Physical
backing is 92.13 GiB (pve-gpu). An 111 GiB-anon lane + ~15 GiB co-tenants + kernel cannot be
physically resident in 92.13 GiB; boot would trade it for ballooning/swap/KSM thrash — the engine
cannot see this (its MemAvailable is the guest's). **Certifying (a′) requires the owner's PVE
read (U-35): is gpu-VM's 172.65 GiB backed by host RAM changes in flight, is virtio-balloon on,
what is the host's plan?** The RAM raise that just landed suggests the owner is already funding
exactly that — if so (a′) is the ruling's shape.

### ANSWER TABLE (the five settled facts)

| Ask | Settled answer |
|---|---|
| What the node-side check compares | `MemAvailable − still − margin ≥ need` [engine_bringup.cpp:336-345] — plus EVERY memory cgroup `room − still − margin ≥ need` [:346-355], plus RLIMIT_MEMLOCK **only if host-gather** [:329-335]; margin = `--host-headroom-mib` default 4096 MiB [rad_core.h:1008]; no fixed floor; bytes |
| Would ~49.7 GiB available pass 47.68? | **No — never with the lane configured**: the lane's own future pins (`still` ≈ 42.7) join the comparison; demand ≈ **94.3 GiB** |
| host_late at the gate | ≈ **1.0 GiB** = 8-slot floor × 112.73 MiB (auto charged at kCheckpointSlotsFloor=8 [prefix.h:186]) + host arenas ~0.1; the 17.94→19.82 GiB store resolves AFTER the gate and is itself sized by what the table leaves |
| host-pool per-rank vs global | **MODEL TOTAL** (24576 = 2×12288) — parse divides by tp [config.cpp:1804-1806]; gate's `tp ×` re-sums the per-rank totals; Round 5's 48 GiB was a double-count (flagged by them as an adjudicable reading — the print settles it: rank budgets 12.59/12.54 GiB) |
| Eager or lazy | **Eager, pinned, per rank** [mem/pools.cpp:226 `RAD_MEM_HOST_MAPPED`]; gate-counted before existing (in `still`), resident after |

### RECOMMENDATION (scout's reading; ruling is the owner's)

`ram` is now **reachable at guest scale without touching the tier** — but ONLY as **(a′): flip
`RADIANCE_NGRAM_PLACEMENT disk → ram` on the i4r lane AND move the i4r band 110Gi → 120Gi, host
pool and tier UNTOUCHED, boot via Recreate (lane-exclusive by construction), and ONLY after U-35
confirms the 172.65 GiB guest is physically backed (or the owner accepts balloon-backed risk with
the lane as the node's sole large tenant).** Boot cost +12-40 s, expected win decode +2-8% (Round
5) — still a poor trade against Engram's 1.9-2.8% ceiling, and on a balloon-thinned backing the win
inverts to thrash; the scout's own vote stays keep-`disk` (Round 5's verdict, unchanged), but the
gate no longer decides that for us — arithmetic (a′) passes where Round 5 read a refusal.

**Channels that move (env/FORM) — nothing else:** `RADIANCE_NGRAM_PLACEMENT` lane env
[services/gpu/prod/values.yaml:3200-3201] — the FORM arm already exists
[charts/radiance/values.yaml:309-310], absent-means-absent class. Band: the i4r lane's
`requests.memory`/`limits.memory` pair [services/gpu/prod/values.yaml:3222-3229] — pair must stay
EQUAL (Guaranteed QoS law); NO env/FORM channel (k8s resources ride the lane block).
`RADIANCE_HOST_POOL_MIB`: do NOT move (24576 stays).

**Test-authority homes to re-freeze (handoff list — the suite is the law):**
- `charts/radiance/tests/radiance_testlib.py:2103-2130` — `FLASH_PAIR_LAW`: the
  `("radiance", I4R_APP_NAME)` pair allows value leaves `{kv-cache-dtype, max-num-seqs}` ONLY; a
  per-lane `ngram-placement` value delta is a FIFTH-LEAF red (fold tooth `fifth_plant`); moving it
  is a DATA re-rule of the pair law (owner-ruled), not an if-branch.
- `radiance_testlib.py:936` `I4R_MEMORY = "110Gi"` (D12 mirror row); `:501-504` `BANDS` rows;
  `:842`/`:971` (sibling rows — q27 trio 40Gi at `Q27_MEMORY` stays).
- `test_d10_no_memory_move.py` (whole file is the band-move authority: held 24Gi/110Gi pairs,
  no-helpful-re-pin teeth — a 120Gi move re-frees its i4r rows and their prose).
- `test_render.py:136` (memory 110Gi, C12 AC1 amendment wording).
- `test_resting_lanes.py:277` (110Gi prose line) and `:330-383` (host-pool drift teeth — stay green
  ONLY because host-pool does NOT move).
- `receipt_gate.py:169` — PIN_OK law `limit − printed-pinned ≥ 4 GiB`: at 120Gi the new boot print
  must show pinned ≈ 110 class (print adjudicates).
- `test_serve_args.py:375-391` (C02 AC7 host-pool total-preserving 24576 witness — unchanged) and
  `radiance_testlib.py:206-210` (FULL_PROFILE `--host-pool-mib: "24576"`).
- ngram channel maps: `radiance_testlib.py:228, 1452, 1461, 1921-1927` (ENV↔flag↔leaf rows already
  carry `RADIANCE_NGRAM_PLACEMENT` → `ngram-placement` — render witnesses must follow the value);
  `test_rope_channel.py:52, 58, 89, 96` (channel fixtures); `test_q27_lane.py:159-161` +
  `Q27_ABSENT_FLAGS` (the trio bars BOTH flags — the move must not leak to q27 lanes).

**Open questions raised by this read:**
- **U-35 (owner, infra — DECISIVE for the ruling):** gpu-VM backing on PVE host `pve-gpu` — guest
  printed 143.81→172.65 GiB today while the host still prints 92.13 GiB total / 55.64 available.
  Physical RAM plan, virtio-balloon state, KSM policy. Until answered, (a′) passes at print scale,
  unproven at physical scale.
- U-32 (memlock device-vs-host): now **non-decisive** — `memlock unlimited` makes both readings
  pass check (a); the difference is only driver-pin vs mlock-anon inside the same cgroup charge.
- U-33 (disk-vs-ram A/B): unchanged, and remains the only way to price the win; today's enlarged
  guest is the first node where an A/B boot is arithmetically possible.

Scout notes: (a) the epoch-A numbers in this section (49.11/143.81/62.44/66.0-peak) are superseded
AS NODE FACTS by epoch B but stand as the day's drift evidence and as what Round 5's verdict ran
against — a reader should cite epoch B for any decision taken now; (b) D18's landing was discovered
at the boot line `memlock unlimited`, acceptance-refined: the warning is gone AND the engine reports
61.51 GiB pinned without a single mlock2 refusal — the GiB-scale receipt owner may still want from
`/proc` is confirmable any time, the gate no longer depends on it; (c) the tree at
`/tmp/opencode/rad/radiance` is the v2.4.1 tarball — /tmp is ephemeral; the citations above are
line-stable against the tag.

## D34 KV-saturation ground-read — the 23:05Z event, the boot receipts, and the seqs 20→8 wave (2026-12-05, agent-explore, live pod + live TSDB + v2.4.1 tag source + repo, read-only)

Brief: DECISIONS **D34** (owner ruling, scout-pending) — at ~16:05 local the KV cache hit
100%, "shit got ejected", decode slowed; owner RULED i4r seqs 20 → 8 regardless. Read first:
this file §D30 + §D32, RESEARCH Round 5, DECISIONS D26 / D32 / D33-landing. Surfaces used:
`readonly-gpu-kubernetes` (`pods_list_in_namespace`/`pods_get`/`pods_log`/containers, default
ns), `readonly-global-grafana` (datasource uid `prometheus`, `query_prometheus` range+instant,
`list_prometheus_metric_names`), `pods_log` tail 6000 (full container log: **1725 lines, boot →
now**), the v2.4.1 tag tree at `/tmp/opencode/rad/radiance` (still present this run; §D32's
line numbers verified unchanged), and repo reads on branch `cf-161-chore-update-radiance-1`.

**CLOCK LAW FOR THIS SECTION (the brief asked for the exact offset).** The engine's stdout
carries **NO timestamps at all** — 0 of 1725 container-log lines carry one (radiance prints
`I`/`W`/`I[n]` prefixes only), and `pods_log` here exposes no `timestamps`/`sinceTime`
parameter. llama-swap's log is the same shape (`[INFO] Request ... 1.27s`, no stamps). So every
timestamp below comes from a **TSDB sample stamp, a k8s object timestamp, or
`node_boot_time_seconds`** — all UTC — and the ordering of engine log lines is used only to
bracket, never to time. Local = **America/Denver MST = UTC−07:00**, verified in-session
(`date -u` = 23:32:28 while `date` = 16:32:28 MST). The owner's "~16:05 local" =
**~23:05 UTC**, and the metrics put the event there to the minute (§Q2).

### HEADLINE (the four facts the ruling needs)

1. **THE RUNNING POD IS NOT THE D33 SHAPE — the D33 PRE-LEG receipt cannot be read because the
   wave has never deployed.** Sole radiance pod `gpu-radiance-i4r-76465c6555-cxq26` (node `gpu`,
   podIP 10.42.0.111, image `stilldeadcode/radiance:2.4.1`) carries
   `RADIANCE_NGRAM_PLACEMENT=disk` and `requests/limits memory: 110Gi` (from `pods_get`), and its
   boot echoes `I placement: n-gram table (47.68 GiB) disk: as asked` (log line 35) + `I
   --ngram-placement disk [models.…i4r.ngram-placement]` (:166-167). `git log` puts the D33 wave
   at `ebd0e450c` **on this branch only**; `git show origin/main:charts/radiance/tests/receipt_gate.py`
   still carries the pre-D33 PIN_OK wording ("110Gi-class + q27 trio 40Gi", no 120Gi), i.e.
   main — the ArgoCD source — has never rendered the ram/120Gi shape. What the owner IS running
   is the **D26/D27 shape**: seqs 20, host-pool 24576, tier 16384, TTL 0, kv i4r, 262144,
   110Gi band, **disk** n-gram. The `D18 memlock` half of the PRE-LEG does read and **passes**
   (§Q1); the ram/+12-40 s half has no subject.
2. **THE EVENT WAS SCHEDULER SATURATION, NOT A CRASH, NOT A GPU THROTTLE.** Pod
   `restartCount: 0`, `Ready=True` continuous since 22:04:29Z (no condition transition),
   `node_vmstat_oom_kill` = 0, `container_oom_events_total{pod=gpu-radiance*}` = 0, no
   OOMKilled/CrashLoopBackOff/eviction, `radiance:http_admission_rejected_total` = **0** (no 429
   ever), `vllm:request_success_total{finish_reason="error"}` = **0**. "What got ejected" is
   exactly two things: **3 preemptions** (`vllm:num_preemptions_total` = 3; the
   `radiance:num_requests_preempted` gauge steps 0→**1 at 23:05:00Z (16:05:00 local)** and
   →2 at 23:11:30Z), of which **1 was forced** (`radiance:preempt_forced_total` = 1), plus
   **prefix-cache KV erased with no host copy** — the three `W prefix cache: …` lines verbatim
   in §Q2 — against `radiance:prefix_cache_evictions_total` = **602,236** entries since boot.
   Client-visible damage: `radiance:client_disconnect_total` = **4** and
   `vllm:request_success_total{abort}` = **4** — three of them requests that never got a token
   (`finish=abort … gen=0 … ttft=-`, prompt 64064 / 219450 / 243158, cache 0).
3. **THE SLOWDOWN IS RECOMPUTE + STEP-SQUEEZE, NOT THE CARDS.**
   `radiance:decode_step_seconds_recent` stayed **12-15 ms** across the whole window (one 25.0 ms
   outlier at 23:14Z) — the per-step GPU cost never moved — while `rate(radiance:engine_steps_total)`
   fell **41-45 steps/s → 10-18 steps/s** (min 10.24 at 23:22Z), inter-token latency
   **0.02 → 0.04 s** (per-stream halving), aggregate `radiance:decode_tokens_per_second`
   **200-260 → 72-86 with a 1.28 tok/s floor at 23:10Z**, prefill pinned at 1.0-1.4 k tok/s
   (vs 2.2-2.6 k when light), queue time mean **48 s (22:54Z)** and **43/42 s (23:09-23:10Z)**,
   TTFT mean peaking **1076 s at 23:08Z**. Prefix hit rate stayed **0.94-0.98** throughout, so
   the demote→restore path kept working; the cost is the preempted prompts being **re-prefilled
   whole** (§Q4). And: **the TSDB has NO GPU telemetry whatsoever** (4262 metric names; zero
   amdsmi/DCGM/`node_accelerator`/temperature/clock/power series — `node_memory_GPUActive_bytes`
   is host RAM, `radiance_fleet_vram_bytes` is the only card-side series), so the
   ReBAR/P2P-throttle question is **unanswerable from metrics**; the flat 12-15 ms step time is
   the strongest available counter-evidence against a throttle, and the only GPU-side receipts
   are boot prints: **P2P is ON** (`I device: the 2 cards reach each other's memory directly
   (peer to peer)`, line 12) and the two `note link-capped` notes stand (:307-312, host bridge
   16.0 GT/s x16 under cards that do 32.0 GT/s x16).
4. **SEQS-8 IS THE RIGHT LEVER AND IT CANNOT BE PAIRED REPO-SIDE TODAY.** The engine's own
   graceful-saturation knobs — `--prefill-room-gate` (**off by default**, and the scheduler
   comment names it as exactly the thing that prevents a pool reaching 100% mid-prompt),
   `--preempt-wait-ms` (5000), `--max-queued-requests` (auto 8×seqs),
   `--long-prefill-token-threshold`, `--mixed-step-target-ms` — have **NO chart FORM arm**
   (§Q4/Q6). The chart's whole authorable set is 6 required + 12 optional env keys
   (`charts/radiance/values.yaml:242-363`).

### Q1 — BOOT RECEIPT (the D33 PRE-LEG + the D18 receipts, as they actually stand)

| Ask | Receipt (evidence) |
|---|---|
| Pod identity / age | `gpu-radiance-i4r-76465c6555-cxq26`, ns `default`, node `gpu`, IP 10.42.0.111, image `docker.io/stilldeadcode/radiance:2.4.1`; `status.startTime` **2026-12-05T22:03:00Z (15:03:00 local)**; **the only radiance pod on the cluster** (90 pods listed, 1 match) |
| Boot duration | init `radiance-fetch` 22:03:39Z → serve container 22:03:40Z → `Ready=True` **22:04:29Z** ⇒ engine boot **≈ 49 s**, whole-pod **89 s**. That is the DISK-era class; the D33 "+12-40 s" band is not applicable (no ram boot has happened) |
| ngram placement echo | **`disk`, not ram** — `I placement: n-gram table (47.68 GiB) disk: as asked` (:35); `--ngram-placement disk [models.qwen3.8-flash-next-radiance-i4r.ngram-placement]` (:166-167); `RADIANCE_NGRAM_PLACEMENT=disk` in the pod env |
| Zero mlock2 refusals? | **YES — zero.** The whole 1725-line log contains exactly one `memlock` hit: `I system kernel 7.3.0-1-default \| unknown \| no container seen \| cgroup memory 110.00 GiB \| memlock unlimited` (:280). No `mlock2: Cannot allocate memory`, no `RLIMIT_MEMLOCK is 8.00 MiB`, no `I note memlock-limited` — the §D30 warning trio is gone. **D18 LANDED and its acceptance half (a) is satisfied** |
| VmLck at GiB scale? | **YES.** Engine print `pinned by this process 61.51 GiB` (:281) and the independent node-scale read `node_memory_Unevictable_bytes{cluster="gpu"}`: 0.01 GiB pre-reboot → 26.65 at 22:04Z → **61.52 GiB at 22:06Z**, flat 61.53 for the whole window. No `/proc` read needed (no pod-exec tier exists, and none was used). **D18 acceptance half (b) is satisfied** |
| Band / cgroup | `cgroup memory 110.00 GiB` (:280); pod `requests.memory == limits.memory == 110Gi` (Guaranteed); pod working set 63.4 → 64.2 GiB across the window (**~46 GiB slack**, no cgroup pressure at any point) |
| Did the pod restart/die in the window? | **NO — degradation only.** `restartCount: 0`, `lastState: {}`; conditions all `True` with `lastTransitionTime` 22:03-22:04Z (no flip); OOM kills 0; `Ready` never false. The "crash out" was the engine **preempting 3 sequences and erasing prefix-cache entries**, plus 4 client disconnects — the process never died |
| Node context (why this pod exists) | `node_boot_time_seconds{cluster="gpu"}` = 1796508137 = **22:02:17Z (15:02:17 local)** — the node REBOOTED ~40 s before this pod was created (the D18-drop-in/P2P/ReBAR node act is the obvious author; **unprovable from agent surfaces**). `gpu-llama-swap-64d6769598-9c5nt` shows the same reboot: `lastState.terminated` exitCode **255 reason Unknown** finishedAt **21:59:09Z**, restarted 22:02:51Z, restartCount 8 |
| Timezone the logs use | **None** — engine and llama-swap logs are timestamp-free (see CLOCK LAW). k8s API + TSDB are UTC; local is UTC−07:00 |

### Q2 — SATURATION WINDOW FORENSICS (every timestamp dual-stamped)

Engine log lines are cited by **line index in the 1725-line container log** (tail 6000 returned
all of them; line 316 is `I server: listening on http://:::8000 (28 threads, up to 224)`).

| UTC | Local (−07:00) | Evidence | Reading |
|---|---|---|---|
| 22:02:17 | 15:02:17 | `node_boot_time_seconds` | node `gpu` boots (the node-level act) |
| 22:03:00 / 22:03:40 / 22:04:29 | 15:03:00 / :40 / 15:04:29 | pod object | pod scheduled / serve starts / **Ready** |
| 22:40-22:44 | 15:40-15:44 | steps 41-45/s, TTFT 2-4 s, KV 0.10-0.13 | healthy steady state |
| 22:45-22:58 | 15:45-15:58 | KV 0.25→**0.70**; `vllm:num_requests_running` 17-19; queue_time mean **10.5→48.0 s**; TTFT mean **23→149 s**; prefix hit dipped **0.59-0.74** (22:50-22:52); prefill pinned 1.3-2.4 k tok/s | **first pressure episode** — queue formed, no preemption (gauge 0) |
| 23:01 | 16:01 | `num_requests_running` = **20** | the seqs cap reached exactly; KV 0.87 |
| **23:05:00** | **16:05:00** | `radiance:num_requests_preempted` 0→**1**; `vllm:kv_cache_usage_perc` **0.98** (peak sample); waiting 1→3 | **THE OWNER'S EVENT, to the minute.** KV full ⇒ first preemption |
| 23:05-23:08 | 16:05-16:08 | decode **72.9 / 79.5 / 86.2 tok/s** (from 150-260); inter-token 0.02→**0.04 s**; running 18→**14**; waiting →**5**; TTFT mean 124→**143 s** | decode collapse; slots being taken |
| 23:08:30 | 16:08:30 | preempted gauge →0 | first victim re-admitted |
| 23:08-23:10 | 16:08-16:10 | TTFT mean bucket **1076 s** (23:08); queue_time mean **43.5 / 42.0 s**; decode floor **1.28 tok/s** (23:10) | worst of the event; a waiter ~18 min for first token |
| **23:11:30** | **16:11:30** | preempted gauge →**2.00**; `rate(preempt_forced_total)` 0.02 (the **one** forced preemption, §Q4 path) ; `client_disconnect` rate 0.02 | second, forced, round |
| 23:12:30-23:13 | 16:12:30-16:13 | gauge →1 →**0**; queue 3→0; queue_time 22/19.8 s (23:13-14) | done; total preemptions stay **3** |
| 23:19-23:24 | 16:19-16:24 | `rate(prefix_cache_evictions_total)` peaks **700-932/s**; steps/s floor **10.24-14.07**; TTFT mean 122→**410 s** | second churn wave (eviction-heavy, no further preemption) |
| 23:25 | 16:25 | TTFT mean **2.6 s**; running 6 | **recovered** — by load shedding (sessions ending/clients leaving), not by an engine action |
| 23:30-23:31 | 16:30-16:31 | `http_queue_depth` →0; running →0; KV →0.00-0.16 | lane idle; 23:32+ TTFT 0.7-2.8 s, decode back to 124-336 tok/s |

**Duration:** the owner-visible degradation ran **~22:51-22:58Z (15:51-15:58)** and
**~23:04-23:14Z (16:04-16:14)** with an eviction-heavy tail to 23:24Z (16:24); the hard
"GPU slowed down" stretch is **23:05-23:13Z (16:05-16:13)**, ~8 minutes.

**Verbatim engine lines — everything the log says about ejection (there are only three):**

```
1307: W prefix cache: 116 entries erased with no copy off the card -- the host tier had no room
      for them in time (--prefix-cache-mib); radiance:prefix_cache_evictions_total counts every one
1354: W prefix cache: 57 entries erased with no copy off the card -- ... (same text)
1361: W prefix cache: 116 entries erased with no copy off the card -- ... (same text)
```

They sit in the 23:05-23:13Z stretch (between request lines 1295 and 1361) and the warning is
**throttled to one per 60 s** (`mem_iface.h:632-634`), so 3 lines = ≥3 distinct erasure events
and 289 *named* entries — the true loss is whatever `prefix_cache_evictions_total` (602,236
since boot) says, never the three line counts. There is **no** line containing `preempt`,
`evict`, `queue`, `timeout`, `429`, `retry`, `slow` or `error` anywhere else in the log; the
only 19 lines matching the error-class regex are ordinary request lines whose `reason=<n>` token
happens to contain a digit run. Client-visible failures (verbatim):

```
1295: I req chatcmpl-9fe27ef8… done … finish=abort prompt=64064  (cache 0) gen=0 reason=0 ttft=- 3.60s
1357: I req chatcmpl-0109a36c… done … finish=abort prompt=219450 (cache 0) gen=0 reason=0 ttft=- 6.09s
1359: I req chatcmpl-857035a8… done … finish=abort prompt=243158 (cache 0) gen=0 reason=0 ttft=- 3.44s
```

(three of the four `abort`s; `vllm:request_success_total` = tool_calls 743, stop 58, length 2,
**abort 4, error 0**; a fourth abort, line 530, was a normal mid-generation cancel with
`gen=2140`). **What got ejected, stated exactly:** not "requests failed to clients" as a policy —
new work **queued** (`vllm:num_requests_waiting` 1→5) while the engine (a) reclaimed prefix-cache
blocks and (b) reclaimed whole running sequences by recompute. The clients that "failed" gave up
waiting for first token and disconnected; the engine refused nothing.

**Watchdog / OOM / throttling:** none, and one gap — `container_cpu_cfs_throttled_seconds_total`
is **not exported** in this stack (empty series), so CPU-throttling is *unobservable*, though the
cgroup had 46 GiB of slack and the step time never moved, which argues against it.

### Q3 — METRICS (names verified by label/metric discovery, datasource uid `prometheus`)

* **KV:** `vllm:kv_cache_usage_perc{job="radiance"}` (fraction, `max` 0.98 at the 30 s grid; the
  engine's own ceiling is `radiance:kv_cache_max_tokens` = **1,871,408** constant,
  `radiance:kv_cache_max_bytes` likewise). `vllm:gpu_cache_usage_perc` is the twin.
* **Throughput:** `radiance:decode_tokens_per_second`, `radiance:prefill_tokens_per_second`,
  `radiance:decode_step_seconds_recent` (12-15 ms flat), `rate(radiance:engine_steps_total)`.
* **Queue/admission:** `radiance:http_queue_depth` (18-24 while busy — the HTTP listener's
  in-flight count, NOT the scheduler queue: `vllm:num_requests_waiting` is the scheduler's, and
  it peaked at 5), `radiance:num_requests_preempted` (gauge), `radiance:preempt_forced_total`,
  `vllm:num_preemptions_total`, `radiance:http_admission_rejected_total` (429s),
  `radiance:client_disconnect_total`, `vllm:request_queue_time_seconds_*`,
  `vllm:time_to_first_token_seconds_*`, `vllm:inter_token_latency_seconds_*`,
  `vllm:request_success_total{finish_reason}`.
* **Prefix tier / checkpoint store:** `radiance:prefix_cache_evictions_total` (602,236),
  `…_released_total` (0), `…_ckpt_evictions_by_reason_total{reason="retention|store_full"}` —
  **`store_full` = 0 all day** (the 180-slot store never filled; only retention retired),
  `radiance:prefix_cache_ckpt_refused_total` = 0, `radiance:prefix_cache_hits/queries`,
  `radiance:stream_overflow_total` = 0, `radiance:kv_stream_misses_total` = 0 (KV-streaming is
  off, as `--kv-resident` is unauthored).
* **RAM (two-epoch aware):** `node_memory_MemAvailable_bytes{cluster="gpu"}` = **128.05 GiB** at
  22:00Z (lane-less, just after the reboot) → **88.23** at 22:06Z → slow drift to **84.2** at
  23:38Z, **no cliff in the event** — this is guest-scale print on the enlarged **172.65 GiB**
  guest (§D32 epoch B), so it is print, not physics (U-35 closed by the owner).
  `node_memory_Unevictable_bytes` = 61.53 GiB flat (the pin ledger). Pod
  `container_memory_working_set_bytes` 63.4→64.2 GiB flat.
* **GPU:** **none exists.** No clock, temperature, power, utilization, PCIe-replay or BAR series
  anywhere in the TSDB. Any ReBAR/P2P performance claim needs either the engine's own
  `/diagnostics` (owner-side, EXPLORE U-16 §6 recipe) or a real exporter — this is a standing
  observability hole, recorded here as fact.

### Q4 — ENGINE SOURCE (v2.4.1, `/tmp/opencode/rad/radiance`, line-stable against the tag)

**What happens when the pool cannot satisfy a grow (the eviction path, file:line):**
`core/sched/scheduler.cpp:2680-2712` — per running request, per step:

1. `kv_->ensure_from(r.id, r.n_computed + want, r.n_computed)` fails (:2681).
2. **Evict the prefix cache first**: `if (++evict_rounds <= kEvictRounds && pc_ &&
   cfg_.prefix_cache && pc_->evict(kEvictBlocks) > 0) continue;` (:2685-2686) with
   **`kEvictRounds = 256`, `kEvictBlocks = 256`** (`scheduler.cpp:34-35`) ⇒ **up to 65,536
   entries** (≈13% of the 509,848-entry host tier) may be reclaimed for ONE grow.
3. `pc_->evict(n)` = `core/sched/mem_iface.h:607-644`: **trim entries whose host copy has already
   landed** → `flush_fn()` (land the pending copies **synchronously on the step thread**, which
   `core/mem/kvtier.h:293-299` times as `flushes`/`flush_ns` "step-thread host time under the
   scheduler's lock") → trim again → **`evict_lru()` erases what has no copy** and the 60 s-throttled
   warning fires (`mem_iface.h:632-638`). Tier policy is **LRU, "the end of a conversation before
   its start"** (boot line 104; `config.cpp:146-150`) — so the newest turns of the oldest-useful
   conversations die first.
4. Still short → **`preempt_back()`** (:2707, defined :1764-1797): the victim is
   **`running_.back()`** — the last of a set sorted "priority first, then arrival"
   (:38) — and preemption is **by full recompute**: `publish_prefix(s)` (its KV goes to the cache,
   which is why the cache then has to give the blocks back), `kv_->preempt(id)`,
   `r.n_computed = 0`, `state = Preempted`, back into `waiting_` with its original arrival.
   `++m_.preemptions` (:1793). **No partial eviction** of a running sequence exists.
5. **Forced variant** (:2339-2416): a preempted waiter older than `--preempt-wait-ms`
   (`preempt_wait_overdue`, :2308-2314) makes the scheduler reclaim blocks, then `release_idle_states`,
   then preempt "the lowest-priority running request the waiter is ahead of" — **never a runner
   still building its prompt** (:2388-2396) — `++m_.preempt_forced` (:2407). Today: 1.
6. Only if nothing could ever serve the length (or the request runs alone) does a client see a
   failure: `close_request(..., "kv_exhausted", RAD_E_FULL)` (:2694-2699). **0 occurrences today**
   (`request_success_total{error}=0`).

**Do new requests queue, 429, or hang?** They **queue** (`waiting_`; `vllm:num_requests_waiting`
peaked at 5 with a 48 s mean queue time). **429 is admission-only**: `--max-queued-requests`
"requests admitted and unfinished at once, past which the answer is 429" (`config.cpp:432`),
auto = **8 × seqs** (`config.cpp:1727`; live print `--max-queued-requests 160 [auto]`, log :191),
answered with `Retry-After` (`server.cpp:466`, `server.h:7` "Backpressure is admission control,
not buffering"). **0 rejections** at 20 seqs, and the demand peaked at ~24 in flight — so even at
seqs 8 (auto **64**) the 429 line stays far above observed load. Nothing "hangs" by design;
the observed 1076 s TTFT mean is queue, and 4 clients abandoned it.

**The knob that would have prevented the 100% itself:** `--prefill-room-gate`
(`config.cpp:85-87`): *"on: a fresh prefill starts only when its whole prompt plus one decode
position fits beside every runner; **off (the default)** admits a prompt when its first chunk
fits"*, implemented by `fresh_prefill_can_fit()` (:2275-2305, gated at :2026) whose own comment
says: *"without this gate a long prompt can reach 100% and then be preempted at the first decode
step, wasting the entire prefill"* (:2022-2025). That sentence is a verbatim description of the
16:05 event. **Today it is off** (default, `rad_core.h:950`; it never appears in the boot config
dump, which prints non-defaults/model-sourced values only).

**Other relevant engine facts:** `--max-n` auto = max(8, seqs) → 20 today, **8 at seqs-8**
(log :189-190); checkpoint slots auto = **9/sequence** (`--checkpoint-slots auto: 180 … 9 a
sequence for --max-num-seqs 20`, log :102, floor `kCheckpointSlotsFloor = 8`,
`core/mem/prefix.h:186`) ⇒ **72 slots at seqs 8**; `--prefix-cache-host-mib` was **renamed** to
`--prefix-cache-mib` and `--prefix-cache-dir`/`--prefix-cache-disk-mib were **removed**
(`config.cpp:942-950`) — the 16 GiB host tier is the only demotion target, so there is no
"spill to disk" escape valve; `--preempt-wait-ms` **0 means *immediately* overdue** (more eager,
`scheduler.cpp:2312`), default 5000 (`rad_core.h:954`).

### Q5 — SEQS 20 → 8 GROUNDING (authoring site, auto-derivatives, receipt arithmetic)

**The exact env + site (one line):** `services/gpu/prod/values.yaml` — **`3197: - name:
RADIANCE_MAX_NUM_SEQS` / `3198:   value: "20"`**, inside the `gpu-radiance-i4r` lane block, under
the D-16 ruling comment that runs `3066→3196` (the `12 -> 20` bracket is `3163-3196`). Chart
channel: `charts/radiance/values.yaml:363` — `printf "    max-num-seqs: ${RADIANCE_MAX_NUM_SEQS:-8}\n"`
(the **only** FORM byte; fallback 8, and the file's own law at `:285-287` — *"prose here must not
spell the seqs key beside a bare digit — a second readable match is a refusal at the gate"* —
applies to the CHART file, while the services-file precedent already carries `RADIANCE_MAX_NUM_SEQS 12`
in prose and stays green).

**What 8 changes (boot-print adjudicated, but predicted from the engine's own auto laws):**

| Term | seqs 20 (live print) | seqs 8 (derived) |
|---|---|---|
| `--max-num-seqs` / concurrency cap | 20 (:157, "live concurrency cap" :277) | **8** |
| `--max-queued-requests` (the 429 line) | 160 (=8×20) | **64** |
| `--max-n` | 20 (=max(8,seqs)) | **8** |
| `--checkpoint-slots` auto (9/seq) | 180 × 112.73 MiB = **19.82 GiB** pinned host | 72 × 112.73 MiB = **8.12 GiB** ⇒ **~11.7 GiB less pinned host RAM** |
| Per-sequence state slots (log :112-116: `kv_gdn_state 40`, `kv_qsa_tail 40`, `kv_gdn_conv 20`, 2.16 GiB of the 9.50 GiB) | 2/seq + 1/seq conv | 16/16/8 ⇒ ~0.9 GiB, freeing **~1.3 GiB/card** into the paged KV |
| `radiance:kv_cache_max_tokens` / M | 1,871,408 / **7.1 full-length sessions** (36% backing of 20×262144) | **~2.2 M / M ≈ 8.4** (the "~8.4 at the 262144 window" figure the lane comment itself cites, RESEARCH 4.3 [A] — "the figure that CLEARED the old bar 8"); print adjudicates |
| Slot pressure at the observed mix | 18-20 slots × ~95-104 k tokens ≈ 1.87 M = **100%** | 8 × same ≈ **~0.8 M ≈ 43%** of the pool |

**Receipt-bar arithmetic (D-16 per-lane law, no digit lives in the gate):** `receipt_gate.py`
ITEM 3 POOL_OK is "M >= that lane's configured `--max-num-seqs` (the FORM fallback, the lane's
`RADIANCE_MAX_NUM_SEQS` env override)" — the bar is **read**, never written. So seqs 8 ⇒ bar 8,
and the lane's PROVISIONAL-open status **closes if** the print lands at the derived ~8.4
(8.4 ≥ 8), and **stays open** if the state-slot pools turn out not to scale (7.1 < 8 by 0.9;
only seqs ≤ 7 passes on the current pool: 7 × 262,144 = 1,835,008 ≤ 1,871,408). Both readings
must be stated in the wave; `ACCEPTED_SHORTFALL` has exactly one key (`radiance-long-context`,
floor 4) and a second key needs a dated owner ruling.

**CENSUS — every home that pins or narrates seqs-20 (the wave handoff list; `M9`/catalog first,
as asked):**

* **Catalog + M9: DO NOT READ SEQS — no change needed.** `tests/pipeline-models/surface.sh` M9
  (:1408-1790) bars the seven-trio ladder (rungs, `limit.context`, class columns,
  peers↔evidence parity); `seqs` appears nowhere in it (grep: zero hits);
  `charts/llama-swap/**` has **zero non-comment** `seqs` references;
  `charts/llama-swap/tests/evidence/radiance-i4r-peers-expected.yaml` mentions
  `RADIANCE_MAX_NUM_SEQS` **only in its comment block** (the "TWO-authored-differences"/"authors
  NO …" history), so an i4r seqs move is comment-only there at most. The `M9` **peer floors** are
  catalog rungs (`priority? 0`), never a seqs read.
* `radiance_testlib.py:984` — **`I4R_MAX_NUM_SEQS = "20"`** — THE authority constant (with its
  :975-983 header). Everything else below derives or narrates it.
* `radiance_testlib.py:1668-1679` — the i4r expected profile (`"--max-num-seqs": I4R_MAX_NUM_SEQS`).
* `radiance_testlib.py:2150-2176` — **`FLASH_PAIR_LAW[("radiance", I4R_APP_NAME)]`**:
  `value_leaves {kv-cache-dtype, max-num-seqs, ngram-placement}`, `authored: 4`, `fifth_plant` =
  MAX_MODEL_LEN. **A seqs value equal to the fallback 8 makes the leaf vanish** (the fold diff
  compares rendered values, not env presence), so the leaf must be dropped from the row and
  `authored` moves **4 → 3** — a DATA re-rule of the pair law, owner-ruled (§D32's fifth-leaf
  note is the same channel).
* `test_i4r_acceptance.py:175-183` — `_fold_leg(... "max-num-seqs": (MAX_NUM_SEQS_DEFAULT,
  I4R_MAX_NUM_SEQS) ...)` + `assert law["value_leaves"] == {kv-cache-dtype, max-num-seqs,
  ngram-placement}`; both must follow the row. `:203-241` — the profile equality and the
  "equal seqs here is the ruling lost, not a fix" arm (passes at (8,8) **only after** the
  constant moves; the prose must be rewritten, since the split it names is gone). `:160-172` +
  `:203-217` docstrings carry the 8→12→20 history and need a dated rider. `:303` plants `4`
  (unaffected).
* `test_receipt_gate.py:88` — **`_DEFAULT_M = {"radiance-i4r": "20"}`** (fixture print; 20 ≥ 8
  keeps it green but its meaning "print AT the bar" drifts — the test session decides whether to
  re-forge it to the lane bar). `:455-475` the per-lane-bar leg (derives from the constant;
  docstring names 20 → prose). `:659-680` C05 AC2 (same, prose). `:266-280` — docstring still
  claims "the i4r lane's configured --max-num-seqs is **8** (the chart fallback; **it authors no
  seqs env**)": already stale-era prose that a move makes *accidentally true* — worth fixing
  while the file is open.
* `charts/radiance/templates/NOTES.txt:95-97` and **:229-245** — the seqs ladder prose
  ("one lane now authors a seqs env — radiance-i4r at 12 … ONE env moves 12 -> 20"): a dated
  rider is the established pattern.
* `.agents/notes/radiance-multi-instance-roster.md:75` (the i4r row's authored-leaf/derivative
  bracket) and **:86-92** (the acceptance-part sentence "8 while the lane rode the fallback …
  authored 20") — both need dated riders; **:71** carries the band/schedule law the D33 rider
  re-computed (unchanged by seqs, but the 120Gi rationale is now stale, below).
* `.agents/notes/radiance-on-target-acceptance.md` — **:320** (the shipped-sizing cell
  `maxNumSeqs: 8`), **:639/:660/:687** (`max-num-seqs: 8` boot-column witnesses and "fn's stays
  the fallback 8"), **:833/:842-853** (the per-slot capacity prose incl. "`maxNumSeqs` 8 → 4"),
  **:940** ("`--max-queued-requests` default 8×max-num-seqs = 64" — becomes TRUE again at seqs 8).
  `.agents/notes/radiance-q27-boot.md:255/:350` and `radiance-second-gpu-tp2.md:267` are other
  lanes' prints (unaffected). `.agents/notes/radiance-host-tuning.md:952` names seqs only in a
  rejected-options row.
* **Unaffected, verified (do not touch):** `test_rope_channel.py:52-122` (five
  `PRE_CHUNK_LEAVES` blocks = `SHIPPED_LANES`, **i4r not among them**),
  `test_c03_generic_shell.py:224-291/:408-412/:767-783` (plants `seqs=9`, ENV_DEFAULTED class law),
  `test_resting_lanes.py:359-361/:462` (fallback lanes), `test_serve_args.py:310-336` (the
  `:-8` fallback byte), `test_tp2_variants.py:213`, `test_w7900_reprice.py:52`,
  `receipt_gate.py:ITEMS/ACCEPTED_SHORTFALL/SMOKE_SESSIONS` (fn-only smoke at 8), and
  `test_lane_prose_authority.py` (its claim reader has **no seqs regex** — pool/ctx/rungs/kv
  only; keep any new lane prose free of standalone `i8|i6r|i4r|bf16` tokens, six-digit ctx
  figures and `x/y/z` rung triples so the reader stays silent).
* **Interaction the wave must not silently create:** the D33 **120Gi** band was ruled MANDATORY
  on the seqs-20 slot auto ("runtime anon ≈ 111 GiB"; the store was priced at **19.82 GiB**).
  At seqs 8 the auto store is **8.12 GiB**, so ram-era runtime anon lands near **99 GiB** and
  the ≥4 GiB PIN slack (`receipt_gate.py:169`) is comfortably met even at 110Gi. Scout states
  the arithmetic only: **the band stays 120Gi unless the owner re-rules** (and the boot print
  adjudicates the PIN row either way).

### Q6 — THE HONEST ANSWER

**Repo-side, zero-trade levers that exist TODAY (the complete list):**

1. **`RADIANCE_MAX_NUM_SEQS: "20" → "8"`** (the owner's ruling) — the only saturation lever with a
   FORM channel. It cuts the worst-case reservation from **20 × 262144 = 5.24 M tokens against a
   1.87 M-token pool (36% backing)** to **2.10 M against ~2.2 M (≈95% — the overcommit effectively
   disappears)**, and at the *observed* mix (~100 k live tokens/slot) drops pool occupancy at the
   cap from ~100% to ~43%. Preemption becomes unreachable except by stacking 8 truly full-length
   sessions.
2. **Nothing else.** The chart FORM authorizes exactly: `model`, `served-id`, `tp`,
   `max-model-len`, `kv-cache-dtype`, `max-num-seqs` (required) + `rope-scaling`, `tp-wire`,
   `host-pool-mib`, `kv-resident`, `prefix-cache-mib`, `prefix-cache-ttl`, `placement`,
   `ngram-placement`, `num-speculative-tokens`, `max-num-batched-tokens`, `checkpoint-interval`,
   `gpu-headroom-mib` (`charts/radiance/values.yaml:242-363`). Every other graceful-saturation
   knob needs a **new FORM arm** (a chart edit = every release renders it; blast radius includes
   `test_serve_args`, `test_render`, the per-lane leaf maps in `test_c03_generic_shell`, the pair
   `added_leaves`, and the C06-style zero-diff guards).
3. Two levers that are *almost* in the authorized set but are trades or owner acts, so they do
   **not** belong on the zero-trade list: `max-num-batched-tokens` 2048 (already authored; it
   sizes the prefill chunk and therefore how long one mixed step runs — moving it is a
   throughput/latency trade) and `prefix-cache-mib` 16384 (the tier that "had no room" — growing
   it costs cgroup RAM the 110Gi band does not have while the RAM ngram is on; and per §D32 the
   tier may not shrink).

**Levers that would help but need a NEW channel (chart FORM edit + test re-pin), listed in the
order the engine's own source ranks them:**

* `--prefill-room-gate on` — *the* structural fix (the scheduler comment names this exact event);
  cost: a long prompt waits in the queue instead of being admitted-then-killed, so TTFT for fresh
  long prompts rises while everyone else's TTFT falls. This is the "ejection is less violent" knob.
* `--long-prefill-token-threshold N` — caps a long prefill's chunk when other requests exist
  (default off), which is what squeezed the decode rows here (steps/s 41→11).
* `--preempt-wait-ms` (5000 default) — raise it to make forced preemption more patient;
  **never set 0** (that means immediately-overdue = more eager, `scheduler.cpp:2312`).
* `--max-queued-requests` / `--retry-after` — only matter if the team wants loud 429 backpressure
  instead of long queues; at auto 64 (seqs 8) the line is far above observed demand.
* `--mixed-step-target-ms` — a soft step-duration target (default off) trading throughput for
  inter-token latency.
* Non-repo, owner-side, one line each: **GPU telemetry** (no exporter exists — §Q3), and the
  client's own patience (OpenCode's timeout is what turned queue depth into 4 aborted requests).

**Does seqs-8 alone plausibly prevent a 16:05-class event? YES for this traffic, with one
arithmetic caveat, using only boot-print figures (no guesses):** the pool is 9.50 GiB/card at
**4.11 KiB/token** = **1,871,408 tokens** (log :126), and the event sample says
`vllm:num_requests_running` = **18-20** with `kv_cache_usage_perc` ≈ **1.00**, i.e. the live mean
was **≈ 93-104 k tokens per slot** (self-check: 18 × 100 k × 4.11 KiB ≈ 7.3 GiB = exactly the
paged `kv_attn` 5.89 + `qsa_bkey` 1.45 GiB, log :111/:117). Eight slots at that mean need ~0.80 M
tokens ≈ **43%** of the pool → the pool cannot reach 100%, so no `ensure_from` failure, no
`pc_->evict`, no `preempt_back`, no re-prefill storm. The caveat is the **worst case**: 8 ×
262,144 = **2,097,152 tokens**, so unless the freed per-sequence state really returns to the pool
(the derived ~2.2 M / M≈8.4 reading, print-adjudicated), eight *genuinely* full-length sessions
still overcommit by ~12% — and seqs-8 also does nothing for the *shape* that made the ejection
violent (`--prefill-room-gate` off: a prompt admitted on its first chunk can still walk the pool
to 100%). seqs-8 makes the event **unlikely**; the gate makes it **structurally impossible**, and
that knob is not authorable without a chart edit.

### ANSWER TABLE

| Ask | Grounded answer |
|---|---|
| Boot receipts (Q1) | Pod `gpu-radiance-i4r-76465c6555-cxq26`, 22:03:00Z boot, **0 restarts**, engine boot ≈49 s; `disk: as asked` + `cgroup memory 110.00 GiB \| memlock unlimited` + **zero mlock2 refusals** + **61.51 GiB pinned / `node_memory_Unevictable_bytes` 61.53 GiB** ⇒ **D18 receipts PASS, D33 ram receipts DO NOT EXIST** (never deployed; wave is branch-only, `origin/main` still pre-D33) |
| Logs' timezone | Engine + llama-swap logs carry **no timestamps**; k8s/TSDB are **UTC**; local is **MST = UTC−07:00**; owner's 16:05 = **23:05:00Z**, exactly where `num_requests_preempted` first steps to 1 |
| What got ejected (Q2) | **3 sequences** (preempted by full recompute; 1 forced) and **≥289 named prefix-cache entries erased with no host copy** (the 3 `W prefix cache:` lines; 602,236 total cache evictions since boot; warning throttled 1/60 s). Requests were **not** refused: queue formed (waiting ≤5), 0×429, 0 engine errors, **4 client disconnects** (3 died at `gen=0`, prompts 64 k/219 k/243 k, cache 0) |
| Restart or degradation? | **Degradation only.** No restart, no OOM, no eviction, no unready window, no watchdog |
| Decode-collapse numbers | Aggregate decode **200-260 → 72-86 tok/s, floor 1.28 at 23:10Z**; per-request inter-token **0.02 → 0.04 s**; steps **41-45 → 10-18/s**; **`decode_step_seconds_recent` FLAT at 12-15 ms** (one 25.0 ms outlier 23:14Z); queue time mean up to 48 s; TTFT mean up to 1076 s; recovery to 2.6 s at 23:25Z, clean by 23:31Z. **Duration 16:05-16:13 local** (plus a 15:51-15:58 precursor and an eviction-heavy tail to 16:24) |
| GPU / ReBAR / P2P evidence | **P2P ON** at boot (:12); both cards' host bridge `note link-capped` 16.0 GT/s x16 (:307-312); **no GPU metrics exist in the TSDB at all**, and the flat 12-15 ms step time shows **no throttle signature** — the cards were never the bottleneck |
| Host RAM / VmLck | MemAvailable (guest) 128 → 88 → 84 GiB, **no event cliff**; unevictable 61.53 GiB flat; pod WS 63.4→64.2 GiB inside a 110 Gi band |
| Engine eviction path (Q4) | `core/sched/scheduler.cpp:2680-2712` grow loop → `pc_->evict(256)` up to 256 rounds (`scheduler.cpp:34-35`) → `core/sched/mem_iface.h:607-644` trim→flush→**`evict_lru` erase** (warn throttled, :632-638) → **`preempt_back()` `scheduler.cpp:1764-1797`** (victim `running_.back()`, order law `:38`, full recompute) → forced variant `:2339-2416` (`preempt_wait_ms`, `:2308-2314`) → last resort `kv_exhausted`/`RAD_E_FULL` `:2694-2699` (0 today). Queue-not-429: `config.cpp:432/1727`, `server.h:7` |
| seqs 20→8 (Q5) | One line: `services/gpu/prod/values.yaml:3197-3198`. Derivatives: queue 160→**64**, `--max-n` 20→**8**, checkpoint slots 180→**72** (−11.7 GiB pinned host), per-seq state 2.16→~0.9 GiB, pool M 7.1 → **~8.4 (print adjudicates)** against a bar that follows the env to **8** ⇒ the PROVISIONAL-open likely **closes**; the pair-law leaf `max-num-seqs` **disappears** at value 8 (`FLASH_PAIR_LAW` `authored` 4→3) |
| Catalog / M9 | **Do not read seqs at all** (surface.sh M9 = rungs/ctx/class/peers; llama-swap tree has zero non-comment seqs refs) — no change needed |

### RECOMMENDATION (scout's reading; the ruling is the owner's)

Land the seqs 20→8 wave exactly as ruled — the arithmetic says it removes this event for the
observed traffic (100% → ~43% pool occupancy at the cap) and it probably closes the lane's
long-standing PROVISIONAL-open receipt bar on the same edit. Then, as the wave's honest tail:
(1) read the **new** boot print (M, slots 72, pinned GiB) rather than assuming the derivation;
(2) re-capture the D33 PRE-LEG **after** the merge+sync, because today it was never deployed and
any "ram boots fine" claim made from this window would be false; (3) open a separate, small ticket
for the **one real fix** — a `--prefill-room-gate` (and optionally `--long-prefill-token-threshold`)
FORM arm — since that is what makes saturation graceful instead of merely unlikely; (4) flag the
missing GPU exporter as a standing owner leg (U-36).

### HANDOFF LIST (exact homes the wave must touch, in edit order)

1. `services/gpu/prod/values.yaml:3198` — `"20"` → `"8"` + a dated bracket after `:3163-3196`
   (the D34 ruling, the observed event with UTC+local stamps, the derivative digits 160→64 /
   max-n 8 / slots 180→72, and the note that the 120Gi band's PIN slack grows ~11.7 GiB).
2. `charts/radiance/tests/radiance_testlib.py:984` (`I4R_MAX_NUM_SEQS = "8"` + :975-987 header)
   and `:2150-2176` (`FLASH_PAIR_LAW` row: drop `max-num-seqs` from `value_leaves`, `authored` 4→3).
3. `charts/radiance/tests/test_i4r_acceptance.py:175-183` (fold leg + `value_leaves` assert),
   `:203-241` (profile/prose arms — the "equal seqs is the ruling lost" sentence must be
   re-written), `:160-172` docstring rider.
4. `charts/radiance/tests/test_receipt_gate.py:88` (`_DEFAULT_M` — test-session call),
   `:455-475` + `:659-680` docstring riders, `:266-280` stale-era fix.
5. `charts/radiance/templates/NOTES.txt:95-97` + `:229-245` — dated rider (leaf set now
   {kv-cache-dtype, ngram-placement}; seqs authored 8 == fallback).
6. `.agents/notes/radiance-multi-instance-roster.md:75` + `:86-92` (+ `:71` if the band/PIN
   sentence is re-touched); `.agents/notes/radiance-on-target-acceptance.md:320`,
   `:639/:660/:687`, `:833/:842-853`, `:940`.
7. **Do not touch:** `charts/llama-swap/**` evidence (comment-only at most), M9/surface.sh,
   `test_rope_channel.py`, `test_serve_args.py` (the `:-8` byte), `test_c03_generic_shell.py`
   plants, `test_resting_lanes.py`, the C06 caps/secCtx maps (§D30 list stays green).
8. Validation: the radiance battery + the six guards + `helm template charts/radiance`
   (`PATH=$HOME/.local/bin:$PATH`), and `receipt_gate`'s own per-lane-bar leg re-run — the gate
   reads the digit from the chart bytes and the lane env, so a prose digit next to the key in the
   **chart** file is a refusal (`charts/radiance/values.yaml:285-287`).

### Scout notes / open questions

* **U-36 (owner, observability):** there is **no GPU exporter** anywhere in the TSDB — the
  ReBAR/P2P/clock/power question cannot be answered from metrics ever, in any window. Either ship
  an amdsmi/DCGM-class exporter or accept `/diagnostics` spot reads (U-16 §6).
* **U-37 (owner, deploy):** the D33 wave (`ebd0e450c`) is **branch-only**; ArgoCD feeds from main.
  Nothing the owner observed today is the ram shape — the "newest shape" running now is
  D26/D27 + the node's own P2P/ReBAR/memlock acts. Confirm the intended landing order before the
  seqs wave rides the same sync.
* **U-38 (owner, node authorship):** the node reboot at **22:02:17Z** and `llama-swap`'s exit-255
  at 21:59:09Z are consistent with the memlock/P2P/ReBAR node act but not attributable from agent
  surfaces (no node/pod exec, no PVE surface). The ReBAR claim is unverified either way.
* `/tmp/opencode/rad/radiance` (the v2.4.1 tarball) was still present this run; /tmp is wiped, so
  re-fetch `codeberg.org/StillDeadcode/radiance/archive/v2.4.1.tar.gz` before the next source read.
* Not researched here (needs `agent-research` if wanted): whether upstream radiance has since
  changed the default of `--prefill-room-gate`, and what other deployments price for it.

## D36 ngram-RAM on long-context ground-read — the band verdict, the node face, and the first ram boot (2026-12-06, agent-explore, v2.4.1 tag source + live pod + live TSDB + repo, read-only)

Brief: DECISIONS **D36** (owner ruling, scout-grounding) — extend `RADIANCE_NGRAM_PLACEMENT=ram`
to `radiance-long-context`, the lane that actually BOOTES since D35, making it the fleet's
first-ever ram boot. Read first: this file §D32 (the placement gate, host-pool semantics, epoch
B) and §D34 (boot receipts, seqs), DECISIONS D32/D35/D36. Surfaces used: `readonly-gpu-kubernetes`
(`pods_list_in_namespace`/`pods_get`/`pods_log` tail 6000 = the whole container log, 4011 lines),
`readonly-global-grafana` (datasource uid `prometheus`, instant + range `query_prometheus`), the
v2.4.1 tag tree at `/tmp/opencode/rad/radiance` (present this run; §D32's line numbers verified
unchanged — the gate is still `resolve_table_placement` [engine_bringup.cpp:530-783], `lockable_room`
still [:316-357]), and repo reads on branch `cf-161-chore-update-radiance-1` (tip f9b6e1a8b, D35).
**Every live figure below is stamped 2026-12-06T01:22-01:26Z** (session clock; `date -u` at read
start = 2026-12-06T01:22:30Z).

**HEADLINE (four corrections to the brief's premises, all grounded):**
1. **120 is NOT mandatory for the long-context lane.** The PIN law (`limit − printed-pinned ≥ 4`,
   receipt_gate.py ITEMS[4] :174 + the awk :293) prices the lane's OWN seqs, and this lane authors
   seqs **4**: the checkpoint store is 40 slots = **4.40 GiB**, not i4r's boot-time 180 = 19.82 GiB.
   Ram-era
   printed-pinned ≈ **93.8 GiB** → **16.2 GiB slack at the 110 band**, four times the law. The
   "120 MANDATORY / anon ~111 GiB" arithmetic is the **seqs-20-era record** — the same correction
   D34 already banked for i4r ("at 72 slots … comfortably met even at 110", roster row).
2. **The doubled window changes almost nothing at the POD-RAM faces.** The gate's `host_late`
   charges the slot store at `kCheckpointSlotsFloor` = 8 slots regardless of seqs AND regardless of
   ctx (engine_bringup.cpp:2226-2233, mem/prefix.h:186) → **node demand stays 94.3 GiB, ctx-blind**.
   ctx enters only post-gate, and only LOGARITHMICALLY: `geometric-backoff`'s hold grows 8 → 9 when
   the window doubles, so per-seq 9 → 10 and the store 36 → **40 slots (+0.44 GiB)**, not 2×. The
   K/V store is VRAM-only on this pack (`--kv-resident` absent → `kvstream_configure` returns with
   no host mirror [core/kvstream/bringup.cpp:31-38]); there is no per-token host state at all.
   **The D35 boot list's "checkpoint slots auto 9/seq = 36" is arithmetically wrong for THIS lane:
   the print will read 10/seq = 40** (proof below).
3. **The node face is the whole risk, and it is an ORDERING problem, not a band problem.** Live
   guest MemAvailable **83.65 GiB** with i4r still running; the gate needs **94.3**. The lane-less
   peak today printed **128.05 GiB** (22:00:12Z, the reboot window), so the boot passes with ~34 GiB
   of margin *after i4r is gone* and refuses *while it drains* (grace 180 s, engine drains 60-120 s).
4. **`ram=DIR` table sharing is REFUSED for this pack** — v2.4.1 returns `RAD_E_INVAL` for it when
   the n-gram gather is host-side, which it is here ("embed_lookup_q has host kernels only")
   [engine_bringup.cpp:632-637]. A ram lane pins a **private locked copy**; two ram lanes cost
   2 × 47.68 GiB, they can never share one table.

### Q1 — THE BAND: does lc at ram need 110 → 120? **No. 110 funds with ~16 GiB of PIN slack.**

Recomputed for THIS lane from the live i4r boot print (same pack, same pool 24576, same tier
16384, same TP2 — the only differences are ctx 524288 and seqs 4):

| Term | i4r live print (disk, seqs 20) | lc at ram, seqs 4 | Source / proof |
|---|---|---|---|
| host pool + embedding (gate pool term) | 25.19 GiB | **25.19 GiB** | §D32 Q1/Q2; `host_pool` budgets 12.59/12.54 GiB a rank (boot) |
| prefix host tier | 16.00 GiB | **16.00 GiB** | `RADIANCE_PREFIX_CACHE_MIB` 16384, tp-free |
| checkpoint slot store | **19.82** GiB (180 × 112.73 MiB) | **4.40** GiB (40 × 112.73 MiB) | boot: "auto: 180 … 9 a sequence … keeps 8 for a 262144-token session at a 4096-token interval"; lc = keeps **9** for 524288 → per-seq **10** × 4 |
| step staging + misc pinned | ~0.50 GiB | **~0.50 GiB** | boot: "483.35 MiB pinned staging ring … a rank" |
| n-gram table | 0 (mapped/file) | **+47.68 GiB** pinned | boot: "mapped 47.68 GiB" under disk; ram = "copied into locked memory" |
| **printed-pinned** | **61.51 GiB** (printed) | **≈ 93.8 GiB** | `pinned by this process 61.51 GiB`; cross-check: at seqs 20 the same sum gives 61.51 + 47.68 = **109.2** = §D32/§D33's "~111 GiB" ✓ |
| + non-pinned anon (arenas/stacks) | WS 64.37 vs 61.51 pinned → **≈ +2.9** | **≈ 96.7 GiB WS** | `container_memory_working_set_bytes` 64.37 (i4r, now) |
| **PIN slack at 110** | — | **16.2 GiB ≥ 4 → PASS** | receipt_gate.py ITEMS[4] :174 + the awk :293 `limit − printed ≥ 4` |
| **PIN slack at 120** | — | 26.2 GiB → PASS | same law |

**Slot-count proof (the ctx question, answered by replay, not by reading).** The store count is
`checkpoint_slots_auto` = `max_seqs × (policy.held(ctx, interval) + 1)` [core/mem/prefix.cpp:173-195],
`held()` being a ladder walk over `GeometricBackoff::select` [prefix.cpp:108-125,142-157], and
`ctx = max_ctx` ← `--max-model-len` [config.cpp:796, engine_bringup.cpp:4947], `interval = 4096`
(boot: "checkpoint interval 4096"), policy default `geometric-backoff` [rad_core.h:1136]. I
re-implemented both functions verbatim and reproduced the live print BEFORE trusting the new
figure: `held(262144, 4096) = 8` → per-seq 9 → **180 at seqs 20 (matches the print byte-for-byte)**,
`held(262144,4096)` at seqs 4 → 36, and **`held(524288, 4096) = 9` → per-seq 10 → 40 slots at
seqs 4 = 4.40 GiB**. The `share` cap (`MemTotal/8` = 21.58 GiB = 196 slots [engine_bringup.cpp:4998-5001])
and `room` do not bind at 40, so bound = Want and the print will read 40. Slot BYTES are ctx-blind:
one slot is every rank's linear-state shard (112.73 MiB, "56.37 MiB a rank" in the prefix line),
sized from the KV group plans, not from the window.

**Gate faces for lc at ram, all three re-computed (identical to §D32's shapes):**
* node face `MemAvailable − still − margin ≥ need`: `still` = 25.19 + 16.00 + host_late **1.0**
  (8-slot floor 0.88 + arenas ~0.1 — ctx-blind, seqs-blind) = **42.7**; + margin 4 + need 47.68 →
  **demand 94.3 GiB, unchanged by the doubled window**;
* cgroup face `room − still − margin ≥ need` at the 110 pair: room ≈ 106-108 at gate time (§D32) →
  PASSES, as it always did — the band was never this gate's face;
* runtime PIN face: PASS at 110 (16.2) and at 120 (26.2).
* One SECOND host check exists that §D32 did not price — the store's own sizing/open
  (`size_checkpoint_store` → `room_with(margin)` → `lockable_bytes`, and the re-check before
  `ck_store_.open` [engine_bringup.cpp:4957-5002, 5190-5200]). Arithmetic: after pool+table are
  pinned, the 110 pair leaves ≈ 110 − 73 − 16 − 4 ≈ **17 GiB** of room → the 4.40 GiB store fits
  comfortably (at seqs 20 it would NOT have — 19.82 > 17 — the same shape that made 120 the right
  call for i4r's seqs-20 era). Arithmetic, print-adjudicated.

**Sensitivity (why the owner may still want 120):** printed-pinned(seq s) ≈ 89.37 + 1.1009·s.
At **110** the 4-GiB PIN law holds to **seqs ≈ 15**; at **120** to **seqs ≈ 24** (the `share` cap
binds first anyway). So 110 is right at seqs 4 and becomes wrong again if the owner raises seqs
past ~12; 120 buys that headroom and keeps the two 110+-class siblings byte-symmetric, at the cost
of 10 GiB of node headroom and a much bigger test-authority sweep. **Verdict: 120 is a CHOICE
(headroom + symmetry), not an arithmetic requirement; the arithmetic requires ≥ 4 GiB of slack and
delivers 16.2 at 110.**

### Q2 — NODE FACE NOW (2026-12-06T01:22-01:26Z stamps; the epoch-B guest facts still stand)

| Fact | Value | Source (all read this run) |
|---|---|---|
| guest MemTotal | **172.65 GiB** (epoch-B figure UNCHANGED) | `node_memory_MemTotal_bytes{instance="gpu",job="integrations/node_exporter",cluster="gpu"}` |
| guest MemAvailable | **83.65 GiB** (83.52 two minutes later; min 45.30 / max 128.05 over 26 h) | `node_memory_MemAvailable_bytes` instant + 26 h range |
| lane-less peak | **128.05 GiB at 2026-12-05T22:00:12Z** (no radiance pod up) | same range series, max point |
| node Unevictable | **61.53 GiB** = i4r's pin, corroborating the print 61.51 | `node_memory_Unevictable_bytes{instance="gpu"}` |
| swap | **0** (SwapTotal 0 both faces) → no swap-pressure eviction signal | `node_memory_SwapTotal_bytes` |
| node allocatable | **172.65 GiB = capacity** (181035592Ki), NO kube/system-reserved | `kube_node_status_allocatable{resource="memory"}` |
| requests in force on node gpu | **132.60 GiB** = i4r 110.00 + **46 co-tenants 22.60** → 40.05 free | `sum(kube_pod_container_resource_requests{resource="memory",node="gpu"})` and `… by (pod)` |
| pod working sets | i4r **64.37 GiB**; llama-swap 2.58; every other pod ≤ ~3 | `container_memory_working_set_bytes{namespace="default"}` filtered to the `gpu-radiance.*` and `gpu-llama-swap.*` pods |
| PVE host `pve-gpu` | **MemTotal 92.13 / MemAvailable 55.57 GiB** (55.48-55.72 all day) — the physical face has NOT moved | `node_memory_*{instance="pve-gpu",job="integrations/unix"}` |

**Which lanes are booted NOW:** only ONE radiance pod exists — `gpu-radiance-i4r-76465c6555-cxq26`
(Running 1/1, 0 restarts, startTime **2026-12-05T22:03:00Z**, containers `startedAt` 22:03:39/40Z,
`terminationGracePeriodSeconds: 180`) plus `gpu-llama-swap`. **D35 is NOT synced**: the pod's env
census is `RADIANCE_MAX_MODEL_LEN 262144`, `RADIANCE_MAX_NUM_SEQS 20`, `RADIANCE_NGRAM_PLACEMENT
disk`, resources `110Gi/110Gi` — the PRE-D33/D34/D35 shape (the tip f9b6e1a8b was committed
2026-12-06T01:11Z, ~11 min before this read; U-37 still stands: ArgoCD renders only synced
revisions).

**Does a long-context pod exist / did it ever boot? NO and NEVER.** `pods_list_in_namespace` has
zero `gpu-radiance-long-context*` pods now, and `count(kube_pod_info{pod=~"gpu-radiance-long-context.*"})`
is EMPTY at offsets **1 d / 3 d / 7 d** while `count(kube_pod_info)` over the same offsets returns
658 / 709 / 662 (the TSDB covers ≥ 7 days of pod inventory). Consequences: there is **no disk-era lc
boot log, no `47.68 GiB` table line from this lane, no VmLck/RSS, no working-set history** — the
lane's whole price is PREDICTED from i4r's live print (the table above). Its first boot is the
D36 boot.

**The lc pod's expected own-faces (prediction, print-adjudicated):** pinned ≈ 93.8, cgroup WS ≈ 96.7
(13.3 GiB below a 110 limit, 23.3 below 120), guest `Unevictable` climbing from 61.53 to ≈ 94 (the
node-side corroboration for the owner's VmLck read), guest MemAvailable settling near ~55-58 with
i4r gone.

### Q3 — CO-BOOT / SCHEDULE TABLE (requests math; the scheduler reads requests, not WS)

Measured co-tenant load = **22.60 GiB of requests** across 46 non-radiance pods (the "+~25" term
every pre-epoch-B roster row carries). Today: 110 (i4r) + 22.60 = **132.60 / 172.65**, 40.05 free.

| Pair (lane bands + co-tenants) | Sum vs 172.65 | Verdict |
|---|---|---|
| lc **120** alone + co-tenants | 142.60 | **YES**, 30.05 GiB spare |
| lc **110** alone + co-tenants | 132.60 | **YES**, 40.05 spare (today's exact shape) |
| lc 120 + q27 40 + co-tenants | **182.60** | **NO** — over by 9.95; fits ONLY with the co-tenants drained (160 ≤ 172.65) |
| lc 110 + q27 40 + co-tenants | 172.60 | marginal YES by 0.05 GiB — treat as NO in practice |
| lc 120 + any 110-class lane | 230-250 | NO on RAM, and closed on CLAIMS first (2 + 2 > 2) |
| two ram lanes at all | — | NO — and now for a harder reason than the sums: `ram=DIR` sharing is refused for this pack, so two ram lanes are 2 × 47.68 pinned, they cannot share one table |

**Honest correction to ride the wave (epoch-B rider arithmetic):** the D32/D33 rider text in three
homes ("i4r-at-120 + a q27-at-40 pair (**160**) is SCHEDULABLE again on the RAM face", roster note
:71/:154-160/:212-216, testlib:490-491, test_resting_lanes:248-250) **drops the +~25 co-tenant term
every other row carries**. Against the live node the honest sentence is: *120 + 40 = 160 fits only a
drained node; with today's 22.60 GiB of standing requests it is 182.60 and Pends.* The law itself
(exactly one 110+-class boot, deliberate scale-up discipline) is unchanged — and at 110 for lc it is
unchanged too. The rider's `~171` is also slightly low: allocatable measures **172.65 GiB exactly**
(181035592Ki, no reserved).

### Q4 — RAM-ERA FIRSTS: what the lc console must show (the six-point list, re-authored)

Exact expected lines for the lc ram boot (v2.4.1 formats, quoted from source + the live i4r print):

1. **the ram echo** — `I placement: n-gram table (47.68 GiB) ram: as asked`
   (today's disk boot reads `… disk: as asked`; format [engine_bringup.cpp:764-767], `ng_why` =
   "as asked" for an asked placement [≈:737]). The argv echo follows inside the STARTUP REPORT:
   `--ngram-placement  ram  [models.qwen3.8-flash-next-radiance-long-context.ngram-placement]`
   with its sub-line `the table is 47.68 GiB: as asked`.
2. **a load line that the disk class NEVER prints** — `I placement: n-gram table copied into locked
   memory, 47.68 GiB in NN.N s` [engine_bringup.cpp:452-456]. This is the **+12-40 s** receipt; the
   `copy` word in refusal text is "a locked copy" (host gather) [:625].
3. **zero mlock2/RLIMIT refusals + `memlock unlimited`** in the `system` line — the D18 receipts,
   readable on any lane (live today: `cgroup memory 110.00 GiB | memlock unlimited`; **this line is
   also the band receipt — it prints the limit, so it will read `cgroup memory 120.00 GiB` if the
   owner takes the band move**).
4. **GiB-scale pin** — `I   memory  … | ttm.pages_limit 86.32 GiB | pinned by this process ~93.8
   GiB` (vs 61.51 today). The node-side corroboration is `Unevictable ≈ 94`; the `/proc/$pid/VmLck`
   read stays an owner leg (no agent exec).
5. **the YaRN/window lines** — `I rope: YaRN factor 2 over 262144 trained positions -- the rotary
   reaches 524288; …` [engine_bringup.cpp:1038 — the same string the receipt gate holds as its
   ROPE_MARKER] and `--max-model-len 524288` in the argv echo; the U-2/U-3 asks feed off these.
6. **the seqs/derivatives line, CORRECTED** — `I checkpoint slots: auto: 40 linear-state
   snapshot(s) of 112.73 MiB in pinned host memory (4.40 GiB), none of it on the card; 10 a sequence
   for --max-num-seqs 4: geometric-backoff keeps 9 for a 524288-token session at a 4096-token
   interval, and one more for a running turn`. The D35 rider's "9/seq = 36" is the i4r (262144)
   figure; **at 524288 the ladder holds 9, not 8** (proved by replay against the live 262144 print).
   The M row is unaffected by this wave (the ram table is host-side; the device KV pool and the
   predicted ~4.2 vs bar 4 are unchanged).

**The refusal shape to recognise (the one this boot can hit):** `E --ngram-placement ram: the
n-gram table (47.68 GiB) cannot be held in memory as a locked copy: <why>` → `RAD_E_NOMEM` → the
container exits and kubelet restarts it (§D32 gate (b)/(c); [engine_bringup.cpp:729-734]). With the
node at 83.65 available and the gate needing 94.3, that is the expected FIRST-ATTEMPT outcome if lc
reaches the gate while i4r still drains (grace 180 s, engine drain 60-120 s, container up ~40 s
after pod start, placement decided early in the boot). It self-heals on the retry — but the fleet's
default public id routes HERE since D35, so the retry cycle is a visible routing gap. Owner leg:
scale i4r to 0, wait for guest `MemAvailable ≳ 100 GiB`, then let lc boot (or accept the loop).

**YaRN × PLE × placement — the v2.4.1 answer (the D8-era store-sharing question):** the n-gram table
is a fixed 47.68 GiB plane of the container (`table_share_id` hashes the container path/size/mtime +
the plane offset/length) — **the rope factor does not resize, re-key, or re-place it**. `rope_identity()`
[core/format/rope_override.h:179-203] exists precisely to fingerprint a *persisted* prefix store ("a
persisted prefix store is fingerprinted with it"), but in v2.4.1 it has **no caller** (`grep -rn
"rope_identity("` finds only the definition) and **no persisted store exists** — the prefix cache and
checkpoint store are per-process memory, nothing on disk. So: no rope/ram interaction, and the D8-era
"do the YaRN and non-YaRN lanes share a tune/prefix store" question is MOOT at v2.4.1 — the lanes are
separate processes sharing only the pack file's page cache (which the ram placement REPLACES with a
private locked copy — the reason two ram lanes cannot share).

### ANSWER TABLE (the settled facts)

| Ask | Settled answer |
|---|---|
| Does 524288 change the gate face? | **No.** `still` = 25.19 pool + 16.00 tier + host_late **1.0** (charged at the 8-slot FLOOR, ctx- and seqs-blind) → node demand stays **94.3 GiB**; cgroup face passes at 110 as always |
| Does the doubled window double any host store? | **No.** Only the slot COUNT, logarithmically: `held` 8 → 9, per-seq 9 → **10**, store at seqs 4 = **40 slots = 4.40 GiB** (vs 36/3.96 at 262144). Slot BYTES are ctx-blind (linear-state shards). KV is VRAM-only; `--kv-resident` absent ⇒ zero host KV mirror |
| Band verdict | **110 FUNDS** (printed-pinned ≈ 93.8 → slack **16.2 ≥ 4**). **120 is optional headroom/symmetry**, mandatory only if seqs goes back above ~12 (break-even 15 at 110, 24 at 120) |
| Node face NOW | guest 172.65 total / **83.65 available** with i4r up (Unevictable 61.53, swap 0) → **94.3 demand FAILS while i4r drains**; lane-less peak today **128.05** → passes after the drain. pve-gpu still **92.13 / 55.57** |
| Is D35 synced? Is an lc pod live? | **Neither.** Only `gpu-radiance-i4r-…-cxq26` runs, on the PRE-D33 bytes (disk/110Gi/seqs 20); lc has **never booted** (no pod series at offsets 1/3/7 d) ⇒ no lc receipt exists to read, every lc figure is predicted |
| Co-boot at 120 | 120 alone + 22.60 co-tenants = 142.60/172.65 **YES**; 120+40+22.60 = **182.60 NO** — the epoch-B "160 ≤ ~171 SCHEDULABLE" rider omitted the co-tenant term (real allocatable is 172.65, not ~171) |
| First ram boot EVER on this fleet | Yes — this boot is it (i4r's ram shape has never deployed: D33/D34/D35 are all branch-only). Six-point console list re-authored above, incl. the **new** locked-memory load line, `pinned ~93.8`, `10 a sequence … keeps 9 … 524288`, and the `cgroup memory <band> GiB` band receipt |
| rope × PLE × ram | No interaction: the table is a fixed container plane; `rope_identity()` is **dead code in v2.4.1** and no persisted prefix store exists; ram placement removes the shared page-cache copy (private locked copy) |
| Table sharing option? | **Not available for this pack**: `ram=DIR` returns `RAD_E_INVAL` when the gather is host-side ("embed_lookup_q has host kernels only") [engine_bringup.cpp:632-637] |

### THE EXACT BYTE SET FOR THE WAVE (scout's reading; the ruling is the owner's)

**Option A — the owner's implied shape (mirror i4r): band 120 + ram.** `services/gpu/prod/values.yaml`
lc block: `guaranteedMemoryGi: 110` → **120** (line 3475, the mirror scalar) · `requests.memory:
"110Gi"` → **"120Gi"** (3673) · `limits.memory: "110Gi"` → **"120Gi"** (3677, the pair must stay
EQUAL — Guaranteed law) · `RADIANCE_NGRAM_PLACEMENT: disk` → **ram** (3648-3649; the chart FORM arm
exists at `charts/radiance/values.yaml:309-310`, absent-means-absent, NO chart change). Host pool
24576 and tier 16384 UNTOUCHED (D32: pool has 54 MiB free, no shrink is safe).
**Option B — arithmetic-minimal: env ram, band STAYS 110.** One DATA line (3649) plus prose riders;
16.2 GiB of PIN slack and 40 GiB of node headroom preserved; both lanes' bands stay the D12
"110Gi-class" mirror and the roster's whole 110-class ledger survives untouched.
Either way the env move is the one that carries the pair-law consequences; the band move is what
multiplies the test-authority sweep.

### RISKS (honest, ranked)

1. **Node-face ordering → first-attempt refusal / CrashLoop on the lane that owns the public id.**
   83.65 available < 94.3 demand while i4r drains (180 s grace). Mitigation is an owner leg (i4r
   first, `MemAvailable ≳ 100` verified, then lc). Band choice does NOT change this face.
2. **Physical backing (U-35, unresolved by today's prints).** The owner ruled "172GB is real", but
   `pve-gpu` still prints **MemTotal 92.13 / MemAvailable 55.57** and has not moved all day, while
   the ram-era lc lane alone pins ~94 GiB anon inside the guest. Either the host print lags the plan
   or the ram-era workload is host-over-committed and pays in balloon/KSM/swap-in thrash (guest swap
   is 0, so the guest itself cannot spill). No agent surface can read PVE — this is the owner's read.
3. **Kubelet eviction: LOW from the guest's own accounting.** No kube/system-reserved (allocatable ==
   capacity, 172.65), so eviction thresholds are the only cushion; post-boot guest MemAvailable lands
   ≈ 55-58 GiB — far above the k3s `memory.available<100Mi` class — and swap is off, so no
   swap-pressure signal. The pod's own containment is the cgroup pair alone (C12/D29 law): at 110 the
   WS ≈ 96.7 leaves 13.3 GiB, at 120 → 23.3. (Risk 2 is the physical mirror of this comfort.)
4. **Print-adjudication debt.** Every GiB figure above is arithmetic from i4r's print, never an lc
   print; the receipt gate's PIN row and the M row (predicted ~4.2 vs bar 4) adjudicate at boot.
5. **The pair-law tooth moves.** The fn↔lc fold's smuggled-axis plant currently IS `ngram=ram`
   (test_i4r_acceptance.py:333-334, FLASH_PAIR_LAW `fifth_plant`); authoring ram makes it declared,
   so the plant MUST move axes in the same wave or the leg reddens for the wrong reason.

### HANDOFF LIST — every home that names the lc band or the lc ngram byte (grep, nothing edited)

**Machine authorities (they redden or mis-price):**
* `charts/radiance/tests/radiance_testlib.py:1042` `LONGCTX_MEMORY = "110Gi"` — the single source;
  it feeds the lane registry memory cell (:1161), `test_d10.HELD_MEMORY` (:88 → the parametrized
  pair leg), and `receipt_gate._HELD_BAND` (:442 → the import cross-check).
* `radiance_testlib.py:~1049` (the LONGCTX constant block) — needs a new `LONGCTX_NGRAM_PLACEMENT =
  "ram"`, mirroring `I4R_NGRAM_PLACEMENT = "ram"` at :974; :1753-1765 `longctx_profile()` gains
  `"--ngram-placement": LONGCTX_NGRAM_PLACEMENT` (authored values 4 → 5, the refusal class shifts
  sixth → seventh — the i4r docstring at :1734-1742 is the wording precedent); :2003
  `all_ruled_profiles()` picks the change up automatically (cheap-fake ban).
* `radiance_testlib.py:2220-2270` `FLASH_PAIR_LAW[("radiance", LONGCTX_APP_NAME)]` — value_leaves
  `{kv-cache-dtype, max-model-len, max-num-seqs}` **+= ngram-placement**; `authored 5 → 6`;
  `fifth_plant: (ENV_PREFIX+"NGRAM_PLACEMENT","ram")` MUST move to an axis the pair never declares
  (ctx is declared on this pair, so the i4r row's plant is unusable; render-visible candidates:
  `RADIANCE_HOST_POOL_MIB`, `RADIANCE_PREFIX_CACHE_MIB`, `RADIANCE_CHECKPOINT_INTERVAL`,
  `RADIANCE_MAX_NUM_BATCHED_TOKENS`, `RADIANCE_NUM_SPECULATIVE_TOKENS`, `RADIANCE_GPU_HEADROOM_MIB`,
  `RADIANCE_TP_WIRE`, `RADIANCE_PLACEMENT`) + the dated rider in the row's comment block.
* `charts/radiance/tests/test_i4r_acceptance.py:298-306` — the fn↔lc `_fold_leg` gains
  `"ngram-placement": (R.FULL_PROFILE["--ngram-placement"], R.LONGCTX_NGRAM_PLACEMENT)` and the
  `law["value_leaves"] == {…}` assertion; :321-340 `test_c04_long_context_pair_plants_redden_both_ways`
  — the "smuggled ngram" plant becomes ruled data and must re-forge onto the new axis (the leg's own
  D35 comment documents doing exactly this once already). (The generic walkers `test_tp2_variants.py:175-190`
  and the `profile_config_check` fold follow the DATA, needing no edit.)
* `charts/radiance/tests/receipt_gate.py:245` — the command-block lc row
  `"radiance-long-context|110|…|524288"`: the `110` literal is import-pinned against `_HELD_BAND`
  (:439-451), so a one-sided band edit dies at import (the D33 precedent is the i4r row at :244);
  :174 ITEMS[4] prose carries the band census ("… + radiance-i4r 120Gi") → gains lc; :83 the LANES
  comment (lc "carries the default-boot replicas") → gains the ram byte.
* `tests/services/radiance-relocation.sh:201` TABLE lc row `mem: ("110Gi","110Gi")` → 120 pair + the
  :175-179 rider style + the :274 p4 wording. Its sed tooth (:263 `0,/memory: "110Gi"/`) hits fn's
  first match and is UNAFFECTED.
* `tests/notes/radiance-roster.sh:162-171` Q9 dict lc entry → ("120Gi","120Gi") + rider comment
  (the :103-104 `Q9_PAIRS` array never carried lc; its sed tooth at :434 is fn-scoped, unaffected).
* `charts/radiance/tests/test_d10_no_memory_move.py:36-45` — the module docstring needs a **D36
  rider naming the SECOND owner-gated band move on the same path** (the D33 text is the template);
  the `HELD_MEMORY` dict (:83-88) and the parametrized pair leg follow `LONGCTX_MEMORY` automatically;
  `test_d10_fn_guaranteed_memory_scalar_is_the_held_110` (:121-131) is **fn-only and stays**.
* `charts/radiance/tests/test_resting_lanes.py:240-278` — the D29 boot-shape leg DERIVES identity
  from spec flags and asserts `int(boot_mem) >= 110`: **green at 110 AND at 120**, only its
  :248-250 D33 prose rider needs a dated line; :297-299 the per-lane pair leg's error prose names
  the band classes ("radiance-i4r rides its OWN ruled 120Gi") → gains lc at 120. The host-pool drift
  teeth (:330-383) stay green because the pool does not move.
* `charts/radiance/tests/test_receipt_gate.py:70` `HELD_GIB` fixture (lc "110") — used only to
  synthesize logs (:154, :172); **NOT cross-checked against the testlib constants** — proof: its
  i4r entry still reads 110 after D33 moved the real band to 120 and the suite is green. Label it
  era or move it, but do not mistake it for an authority.

**Prose/truth authorities (no leg binds them; they are the record):**
* `services/gpu/prod/values.yaml` lc block: :3464-3475 the `guaranteedMemoryGi` comment + scalar;
  :3486-3491 "with THREE 110Gi-class TP2 releases … 110 + 110 + ~25" (goes stale the moment lc
  leaves the 110 class); :3623 (the tier comment's "110Gi-class flash lanes"); :3648-3649 the env
  value + its "disk n-gram tier (the O_DIRECT table never enters page cache)" comment block; :3658
  ("D12's 110Gi-class rule"); :3669 the co-boot sum sentence; the D35 rider's "the D33 ram PRE-LEG
  has no subject on this lane — disk-era boot class" (:3515-block) — that sentence becomes the era
  record the moment ram lands. (Fleet-wide sites that also carry the sums: :883, :1675, :2069, :2275,
  :2447 — verdicts unchanged, only the digits naming lc.)
* `.agents/notes/radiance-multi-instance-roster.md`: :76 the lc row (band cell + "THREE 110Gi-class"
  + the `110 + 110 + ~25` sentences + the D35 rider) and the MEMORY-MATH/schedule tables :138-140
  (rows fn+lc, i4r+lc), :144-161 and :205-216 (the epoch-B riders, incl. the **160-is-schedulable
  correction from Q3**) — plus the i4r row :75 whose "120 MANDATORY … ~111 GiB" clause gets the same
  seqs-4 correction the lc row now proves.
* `.agents/notes/radiance-on-target-acceptance.md`: :295-307 the **six-point lc boot expectation
  list** (points 1 and 6 re-author for ram; the slots figure → 10/seq = 40; add the
  locked-memory load line and the `pinned ~93.8` + `cgroup memory <band>` receipts; point 6's "disk-era
  class" becomes "ram +12-40 s class"), :276-294 (the D33 PRE-LEG riders: "no subject" becomes true
  for lc), :328 (the swap cell's band census: "the 110Gi pair … i4r … 120Gi"), :345 (the SHIPPED
  SIZING SCALARS cell, fn-scoped, add the per-lane ram note).
* `services/gpu/prod/values.yaml:3490` + the roster's fleet sentences — the "only ONE ram lane"
  question the brief asked: **no site states a fleet RAM total that assumes one ram lane**; what
  exists is (a) the epoch-B pair-sum riders naming i4r's 120 alone (three homes, listed above) and
  (b) the "any two 110+-class lanes stay blocked" law, which survives and gets stronger (two ram
  lanes cannot share the table — Q4). No site needs a fleet-total re-price because the exactly-one
  boot law means only one ram lane is ever resident anyway — unless the owner scales a second 110+-
  class lane up, in which case the Q3 table is the arithmetic.

**Do NOT touch:** `charts/llama-swap/**` (the D35 route already moved), M9/`tests/pipeline-models/
surface.sh`, `test_rope_channel.py` (its `PRE_CHUNK_LEAVES` covers the five SHIPPED_LANES only —
:42-44 — i4r and lc are not in that authority, so its two `ngram-placement: "disk"` rows at :58/:96
are fn's and flash-TP1's and stay), `test_q27_lane.py:159` (the q27 flag bars), the §D30 caps/secCtx
maps, `test_render.py:136`/`test_serve_args.py:85-111` (both fn-block-scoped).
**Validation for the wave:** the radiance battery + `helm lint`/`helm template charts/radiance`
(`PATH=$HOME/.local/bin:$PATH`), `receipt_gate`'s import cross-check (it is the band-drift tripwire),
`tests/services/radiance-relocation.sh` + `tests/notes/radiance-roster.sh` (both re-derive from the
values file), and a render diff that must show exactly the intended lines and nothing else.

### Scout notes / open questions

* **U-35 stays OPEN as an observation even after the owner's ruling:** `pve-gpu` printed 92.13 GiB
  total / 55.57 available at 01:25Z, unchanged across 26 h of range, i.e. it does NOT yet corroborate
  a 172.65 GiB guest. The ram-era lc lane is the first workload whose anon (~94 GiB) alone exceeds
  the host's printed total. Needs the owner's PVE read (balloon/KSM/host RAM plan) — agents have no
  PVE surface. needs-research: no (owner infra read, not web research).
* **U-39 (owner, deploy ordering):** confirm the sync sequence for D35+D36 together — i4r 1→0 and lc
  0→1 land in one sync, and the node face fails if the lc boot reaches the placement gate before i4r's
  180 s drain releases its 61.5 GiB. Recommend the owner scale i4r down, read
  `node_memory_MemAvailable_bytes{instance="gpu"} ≳ 100 GiB`, then bring lc up.
* **U-40 (test lane):** the fn↔lc `fifth_plant` axis choice (the candidate list above) — the pair
  declares ctx, so the i4r row's precedent is unusable; this is a test-lane ruling on which axis
  best represents "an axis this pair does not own".
* Superseded-as-live by this read but cited for lineage: §D32's epoch-B 87.16 GiB available (now
  83.65) and 63.42 GiB i4r WS (now 64.37); the epoch-B "~171 allocatable" (measured 172.65 exactly).
* `/tmp/opencode/rad/radiance` (the v2.4.1 tree) was present this run and its §D32/§D34 line numbers
  verified unchanged; /tmp is ephemeral — re-fetch `codeberg.org/StillDeadcode/radiance/archive/v2.4.1.tar.gz`
  before the next source read.
* Not researched here (would need `agent-research`): whether any upstream radiance release after
  v2.4.1 adds a shared/pinnable host-table path that would make two ram lanes cheaper — today's tag
  refuses it for host-gather models.

## D38 RAM for 10 offloaded sessions ground-read — the parking mechanism, the price, the honest ceiling (2026-12-06, agent-explore, live pod + live TSDB + repo tree, read-only)

Brief: DECISIONS **D38** (owner ruling 2026-12-06) — cap 3 stands; ~8 sessions queued behind the
serving long-context lane thrash the KV cache and force hard prefill (the §D34 family); raise
system RAM to support **10 offloaded sessions** and configure it. Read first: §D30/§D32/§D34/§D36
(cited, not restated), RESEARCH R1 §4, Round 4 (session retention), Round 5. Surfaces used:
**`readonly-gpu-kubernetes` WAS in this session's catalog** (unlike the coordinator's) — probed
`pods_list`/`pods_get`/`pods_log` (tail 8000, all 1378 lines returned); `readonly-global-grafana`
(uid `prometheus`, instant queries); repo tree at branch tip (D37 wave landed, PR #167 merged per
STATE pr_leg — the live pod proves the sync ran). Engine citations stay against the v2.4.1 tag per
§D32's line-stability note; the tree at /tmp was not re-fetched this run (nothing needed beyond
prior reads).

**HEADLINE (live boot receipts — the banner the dispatch called rotated is READABLE, 2026-12-06):**
the sole radiance pod `gpu-radiance-long-context-546d56bc49-lxwhs` (node `gpu`, Running 1/1,
**0 restarts**, started **2026-12-06T20:37:36Z**, ~88 min at read) carries EXACTLY the tree bytes
(17-entry env census below; `pods_get` resources 120Gi/120Gi), and its log tail still contains the
full boot banner. Verbatim prints that decide D38 arithmetic:
- `I kv: the pool backs 100% of the worst case (3 sequences all at 524288 tokens), 3.0 full-length
  sessions` — **the printed M is 3.0, exactly at the D37 bar 3** (the ~3.x/~4.2 predictions were
  right-shaped; POOL_OK passes at-bar, print-authoritative). **VRAM side has NO overcommit at
  seqs-3 — the thrash the owner sees is the HOST side, below.**
- `I checkpoint slots: auto: 30 linear-state snapshot(s) of 112.73 MiB in pinned host memory
  (3.30 GiB), none of it on the card; 10 a sequence for --max-num-seqs 3: geometric-backoff keeps 9
  for a 524288-token session at a 4096-token interval, and one more for a running turn` — the
  "keeps N / N per seq / total-slots" print the D36 Q4 list predicted, landed byte-true at seqs 3.
- `I kv tiers: a finished conversation's KV is copied to host memory at once (16.00 GiB, 509848
  entries, 2039392 tokens of context) … One entry is 32.91 KiB` — **THE OFFLOAD POOL: 2,039,392
  parkable tokens.** Observed traffic ~11 live sessions × ~210k–275k tokens (my log read; dispatch
  says 285k–502k prompts, cache hits to 282,624) demands ~2.7–3 M tier tokens: **the tier is the
  saturating store — parked conversations get LRU-retired at the tail and return to full-recompute
  prefill. That IS the D38 "thrashing on the kv cache … running prefill HARD".**
- `I placement: n-gram table copied into pinned memory the cards read, 47.68 GiB in 21.4 s` (the
  ram-boot receipt, inside the +12–40 s band); `system … cgroup memory 120.00 GiB | memlock
  unlimited`; `memory … ttm.pages_limit 86.32 GiB | **pinned by this process 88.19 GiB**`.
- Live node (this session, TSDB instant): guest MemTotal **172.65** / MemAvailable **61.08** /
  Unevictable **88.21 GiB** (corroborates 88.19), swap 0, allocatable 172.65, node requests in
  force **142.60 GiB** (120 lane + 22.60 co-tenants — the §D36 census holds exactly); lc pod WS
  **91.0 GiB**. No `W prefix cache:`/`host tier … is full` line yet in this 88-min log (451
  warn-regex hits are all boot/report/request lines — the tier is full-capacity-bound, the warning
  class is the eviction one, §D34 Q2).
- **Correction to carry: the printed pin is 88.19, not the ~92.7–93.8 class.** The §D36 sum charged
  the gate's configured pool term (25.19); the live boot re-split the pool to 10,157/10,107 MiB
  per rank (experts overflow is smaller at seqs-3/524288 — "weights by tier … host pool 10.48 GiB"
  a rank) and the tier/store are as predicted. PIN slack at the 120 pair is therefore **31.8 GiB**,
  not 27 — every option below is anchored on the live 88.19 (print law governs).

### Q1 — MECHANISM: what a "parked/offloaded session" IS on 2.4.x, and every authorable key

A parked session = a conversation NOT holding a running seq slot (finished turn or preempted/queued
return), whose reusable state lives in TWO host-RAM stores (both `HostArena` pinned slots,
`core/mem/hostarena.h:1-13`, §D30 Q2):
1. **Attention KV → the prefix-cache host tier** (`--prefix-cache-mib`): copy-on-finish, restore
   over PCIe (~10–15 ms vs minutes of re-prefill — RESEARCH R4.4). Boot line: the `I kv tiers: …
   2039392 tokens of context` print; the `W kv tiers … is full` / `W prefix cache: … erased with no
   copy` warnings (§D34 Q2) are its saturation faces. TTL (`--prefix-cache-ttl`, authored 0 = keep
   until memory wanted, §D26 Q2) gates its LIFETIME, not its size.
2. **Linear (GDN) state → the checkpoint slot store** (`--checkpoint-slots` auto): the `keeps 9 …
   10 a sequence … 30 slots` print above. Hybrid caveat (R4.1): warm return needs BOTH the tier
   blocks AND a reachable snapshot; "There is no tier below the store; a retired snapshot is gone".
   The engine HAS the row: `kv tiers: a session's linear state is saved to host memory — 30
   snapshot slot(s) … and a full store retires the least recently used` (live print).
The `/sessions` table is a LABEL view with no capacity knob and no pinning (§D26 Q3; R4.1e).

**The FULL authorable set (serve FORM, `charts/radiance/values.yaml`) — 6 required + 12 optional,
line-by-line, with the offload verdict for each candidate:**

| # | env key | FORM line | class | offload role | FORM arm TODAY? |
|---|---|---|---|---|---|
| 1 | `RADIANCE_MODEL_PATH` | :242 | required `:?` | none | — |
| 2 | `RADIANCE_SERVED_ID` | :243 | required `:?` | none | — |
| 3 | `RADIANCE_TP` | :244 | required `:?` | none | — |
| 4 | `RADIANCE_MAX_MODEL_LEN` | :245 | required `:?` | sets the window the ladder keeps against (ctx↑ → keeps 9) | — |
| 5 | `RADIANCE_KV_CACHE_DTYPE` | :246 | required `:?` | sets the per-token PARK rate (i4r, §4.2) | — |
| 6 | `RADIANCE_MAX_NUM_SEQS` | :363 (`:-8` fallback) | required (always rendered) | sizes the AUTO store (seqs × (keeps+1)) — cap 3 is FROZEN by ruling | :363 |
| 7 | `RADIANCE_TP_WIRE` | :289–290 | optional | none | yes |
| 8 | `RADIANCE_HOST_POOL_MIB` | :291–292 | optional | **NOT the session store** — weights/experts pool ("the wrong ledger", RESEARCH §4.3; §D32 Q2: 54 MiB free, no move safe) | yes |
| 9 | `RADIANCE_KV_RESIDENT` | :293–294 | optional | WRONG MACHINE + mutually exclusive — enabling streaming TURNS THE HOST TIER OFF (config.cpp:149–150, §D26 Q1c); active-seq mirror, not parking | yes (unauthored on lc) |
| 10 | `RADIANCE_PREFIX_CACHE_MIB` | :295–296 | optional | **THE OFFLOAD POOL** (tier size, pinned host, global not ×tp) | **yes** |
| 11 | `RADIANCE_PREFIX_CACHE_TTL` | :305–306 | optional | retention lifetime — already 0 (keep until wanted) | yes (authored 0) |
| 12 | `RADIANCE_PLACEMENT` | :307–308 | optional | expert tiering, not sessions | yes |
| 13 | `RADIANCE_NGRAM_PLACEMENT` | :309–310 | optional | PLE table (ram = the 47.68 pin) — competes for the band, parks nothing | yes |
| 14 | `RADIANCE_NUM_SPECULATIVE_TOKENS` | :311–312 | optional | none | yes |
| 15 | `RADIANCE_MAX_NUM_BATCHED_TOKENS` | :313–314 | optional | prefill chunk size (§D34 Q6 trade) | yes |
| 16 | `RADIANCE_CHECKPOINT_INTERVAL` | :315–316 | optional | ladder DENSITY (interval ↑ → fewer slots/session) — not a size knob | yes (authored 4096) |
| 17 | `RADIANCE_ROPE_SCALING` | :328–329 | optional | window reach | yes |
| 18 | `RADIANCE_GPU_HEADROOM_MIB` | :335–337 (`memory:` scope) | optional | VRAM reserve | yes |

**ENGINE-ONLY (the D34 lesson re-flagged — no FORM arm exists; authoring any of these is a
`--prefill-room-gate`-class chart edit):** `--checkpoint-slots` (config.cpp:226–230 — the ACTUAL
store-size knob; auto = seqs × (keeps+1) is why 10 parked sessions outgrow the 30-slot store while
the cap stays 3), `--prefill-room-gate`, `--preempt-wait-ms`, `--max-queued-requests` (auto 24 =
8×3, live print), `--long-prefill-token-threshold`, `--mixed-step-target-ms`,
`--host-headroom-mib` (the 4 GiB gate margin, §D32 Q1). **No key in the 18-key set is named for a
"session store" — the parking capacity IS #10 (attention) + the engine-only slots knob (linear).**

### Q2 — ARITHMETIC: price of ONE parked session, then both readings

Per-token park rate, derivation steps (all sourced):
```
dtype ratio (RESEARCH §4.2, rad_kv_i4r.h): 260/516 = 0.5039
i4r attention/card: (7.36 − 0.83) × 0.5039 + 0.83 = 3.29 + 0.83 = 4.12 KiB/token   [A1]
tier slot holds BOTH ranks' shards (R4.1): 2 × 4.12                    = 8.24 KiB/token
live tier print identity: 32.91 KiB per 4-token entry → 32.91/4        = 8.2275 KiB/token  ✓ 0.2 % apart
tokens per tier MiB: 2,039,392 / 16,384 MiB                            = 124.47 tokens/MiB
```
Linear-state ladder: keeps **9** × 112.73 MiB/slot = 1,014.6 MiB = **0.991 GiB per session**
(window-driven, cap-blind — a 300 k-token park keeps the same 9; slot bytes ctx-blind, §D36).

| Cost of ONE parked session | attention (tokens × 8.2275 KiB) | + ladder | total |
|---|---|---|---|
| **worst case** — full window 524,288 tok | 524,288 × 8.2275 KiB = 4,313,572 KiB = **4.114 GiB** | 0.991 | **5.11 GiB** |
| **realistic** — ~300,000 tok (dispatch mean) | 300,000 × 8.2275 KiB = 2,468,250 KiB = **2.354 GiB** | 0.991 | **3.35 GiB** |

**Reading A — 10 TOTAL (3 running + 7 parked):** tier demand 7 × 4.114 = **28.80 GiB** worst /
7 × 2.354 = **16.48 GiB** realistic (note: realistic EXCEEDS today's 16.00 — the measured squeeze);
store 7 × 9 + 3 = **66 slots** = 66 × 112.73 MiB = 7,440 MiB = **7.27 GiB** (auto: 30).
**Reading B — 10 PARKED + 3 running = 13 (the ruling's literal words):** tier demand
10 × 4.114 = **41.14 GiB** worst (10 × 524,288 = 5,242,880 tok) / 10 × 2.354 = **23.54 GiB**
realistic (3,000,000 tok); store 10 × 9 + 3 = **93 slots** = 10,484 MiB = **10.24 GiB**.
Tier MiB solves as tokens ÷ 124.47: 3.67 M → 29,485 MiB (⇒ 30720); 3.00 M → 24,102 (⇒ 24576);
5.24 M → 42,121 (⇒ 43008). The 93-slot store fits under the ⅛-MemTotal share cap (196 slots at
172.65 GiB, §D36) — the cap never binds; the ABSENT FORM ARM does.
The launch-brief "~64 KiB/token family figure" is **NOT a RESEARCH figure** — the only ~64 KiB/token
in the folder is the **q27 27B-dense** effective cost (roster :73, "~64 KiB effective cost"). The
flash-family sourced figures are the 4.12/8.2275 KiB above; using 64 would overprice a full-window
park 8× (32 GiB). Nothing bounds "10" below at the realistic mix; the worst case binds at the tier
ceiling, not at physics (Q4).

### Q3 — LANE BUDGET: today's composition, what "increase system RAM" means, gate scaling

Live lc lane env (pod `pods_get` == tree `services/gpu/prod/values.yaml` :3639–3795, byte-equal):
MODEL_PATH :3639 · KV `i4r` :3653 · SERVED_ID :3655 · TP 2 :3662 · TP_WIRE wht6 :3664 · LEN 524288
:3675 · ROPE yarn:2 :3686 · **SEQS 3** :3722 · **HOST_POOL 24576** :3728 · GPU_HEADROOM 96 :3730 ·
**PREFIX_CACHE_MIB 16384** :3745 · **TTL 0** :3750 · PLACEMENT expert_tiered :3757 · **NGRAM ram**
:3788 · SPEC 3 :3790 · BATCHED 2048 :3792 · **CHECKPOINT_INTERVAL 4096** :3794; `RADIANCE_KV_RESIDENT`
ABSENT (fleet-wide it rides ONLY radiance-flash-tp1 :2555). Band: `guaranteedMemoryGi: 120` :3554,
pair `120Gi/120Gi` :3835–3842.

Today's printed pin **88.19 live** (prediction lineage 93.8→92.7→88.19 above) composes: host pool
+ embeddings ≈ **21.0** (re-split, gate CHARGED 25.19) + prefix tier **16.00** + store **3.30** +
staging **0.50** + PLE table **47.68**. **The OFFLOAD pool per Q1 = the 16.00 GiB tier + the 3.30
GiB store = 19.30 of it; the other 68.89 GiB is engine machinery that parks nothing.**
"Increase system RAM" concretely = **(tier ↑ via #10 (the only authorable parking knob), band ↑
only when the PIN/cgroup faces demand it, store ↑ = NOT authorable today (engine-only
`--checkpoint-slots`)**; host-pool ↑ is the wrong ledger, a "session-store key" does not exist.
Gate scaling (§D32 Q1 formula, round-5 corrected): node face `avail − (25.19 + T + 1.0) − 4 ≥
47.68` ⇒ **demand = 77.87 + T** (GiB) — scales **1:1 with tier T**, blind to band, blind to store
(the gate charges the 8-slot floor; the store's OWN open re-check runs later against remaining
room, §D36); cgroup face `room ≈ limit − ~2 ≥ 77.87 + T` — scales 1:1 with T, moved 1:1 by band L;
PIN `L − (68.89 + T + store) ≥ 4` anchored on the live 88.19; requests `L + 22.60 ≤ 172.65`.
Host-pool/store moves: pool is 1:1 on demand too (in `still`) but buys zero park room; the store
adds to demand only post-gate.

### Q4 — NODE FIT: the ceilings, in binding order

1. **Requests (scheduler):** L ≤ 172.65 − 22.60 = **150.05 → 150 Gi max band** (U-35-backed
   allocatable; co-tenants 22.60; the exactly-one-110+-boot + two-ram co-boot laws (D36) are
   UNTOUCHED by a tier/band move — no second ram lane appears).
2. **cgroup gate face at boot** (the tightest): T ≤ L − 2 − 77.87 ⇒ **L=120 → T ≤ ~40 GiB**;
   L=130 → 50.1.
3. **node gate face:** T ≤ avail_boot − 77.87. Conservative avail print = the lane-less **128.05**
   (§D36) ⇒ **T ≤ ~50** (zero margin at 50); today's add-back post-drain ≈ 61.08 + 88.2 ≈ 149
   (ESTIMATE) ⇒ ~71 at that face — print adjudicates, plan on 128.05. U-39 ordering (drain the old
   pod first) applies to EVERY option; Recreate gives the ordering, the READ is owner.
4. **PIN face:** L=120 → T ≤ ~43.8 (store unchanged); L=130 → 53.8.
**Is 10-offload fundable?** Realistic mix (300 k mean), reading B: tier 24,102 MiB — **YES today**,
even 30720 (3.82 M tokens) with every face green and NO band move. Worst case full window, reading
B: tier 42,121 MiB — **at the edge**: fundable ONLY with the band → **130** (152.60/172.65 ✓) and a
boot margin of ~8 GiB against the 128.05 print (CrashLoop risk if co-tenants grow; U-35 physical
face — pve-gpu printed 92.13 total — is the owner's standing read). **Honest ceiling: T ≈ 42 GiB
with band 130 (10 × 524,288 + 3 running, zero store growth); T ≈ 36–38 GiB keeps every margin
comfortable at L=120; the LINEAR half (93 slots for 10 full ladders) is NOT fundable by any
authorable byte today — it needs the `--checkpoint-slots` FORM arm or acceptance of tail-recompute
returns.**

### Q5 — ROUTER SIDE: where the "8 behind" physically live, plainly

**Inside the engine, nowhere in the router.** The `peers.radiance` hop
(`services/gpu/prod/values.yaml:683–692`) is a pure pass-through proxy (proxy → lc svc, timeouts
1800/30, `setParams priority? 5` floor): llama-swap supervises and caches ONLY models it starts —
peers entries hold no queue, no conversation cache, no session files (chart `values.yaml:191–193`
peer schema — no cache/queue keys; `globalTTL: 0` + ttl-0s are ruled IRRELEVANT to peers, RESEARCH
R4.1b twice-over; the matrix concurrency at chart :872 governs supervised llama.cpp models only).
The waiters sit in the engine's scheduler `waiting_` + the admission line (`--max-queued-requests`
auto 24 ≫ 8, §D34 Q4) — and their REUSABLE STATE is exactly the two stores of Q1: today's 2.04 M
tokens + 30 slots, while 8+11 sessions want ~2.7 M+ tokens. The "8 GiB conversation cache parks ~2
256k conversations / disk session files" note is the **strata engine** (`strata-parallel-tuning-run-
book.md:369`, `strata-host-prep-gpu-ai.md:222/:352–357` — and there the HIP engine REFUSES
`--slot-save-path`); radiance v2.4.1 has no disk session files at all ("Nothing goes to disk",
R4.1). **Verdict: the lc-lane RAM move helps the waiters directly (raises warm-return capacity); a
router-side move is NOT required in addition — none exists to make.** The residual router-adjacent
truth: OpenCode-side client timeouts are what convert queue into aborts (§D34 Q4) — unchanged lever
set.

### Q6 — RANKED OPTIONS (tier is the lever; band only where a face forces it)

| # | Move (exact bytes) | Q2 fit | boot gates | risk | inert-lever check |
|---|---|---|---|---|---|
| **O2 ★ RECOMMENDED** | **lc tier 30720**: `services/gpu/prod/values.yaml:3746` `"16384"`→`"30720"` + dated D38 bracket (+ comment repricing :3732–3744 "~2M tokens" → ~3.82M); band STAYS 120 | 3,823,125 tok = 7.3 full-window parks (covers reading-A WORST 3.67 M) or 12.7 @300k (covers reading-B realistic with 37 % margin) | demand 107.9 vs 128.05 (margin 20.2); cgroup room ~118 ✓; pin 102.2, slack 17.8 ✓; requests 142.60 unchanged; boot +~1–3 s arena pin (ESTIMATE) | LOW; two-ram law untouched; HOST_POOL plant axis stays outside the set | tier IS the parking lot (live print shows it saturating) — not inert |
| O1 minimum | same byte to **24576** | 3,058,761 tok = exactly 10 @300k (2 % margin — thin vs the 285–502k spread) | demand 101.9, slack 23.8 — all green, band 120 | LOWEST but tightest fit | same |
| O2-alt trio-symmetric | O2's value on **fn :1855 + i4r :3378 + lc :3745** together | as O2 | fn (disk, 110): pin ~79 slack ~31 ✓; i4r ~102.9/120 ✓ (both rest at 0) | LOW; costs 2 resting lanes' prose | **zero pair-law churn** (all three equal → no new leaf); rope_channel fn fixture re-pin instead |
| O3 worst-case | lc tier **43008** + band **120→130** (`:3837`/`:3841` pair + `:3554` mirror, request==limit) | 5,352,243 tok = 10 × 524,288 + 2.1 % | demand 119.9 vs 128.05 → margin **8.2** (thin; CrashLoop if co-tenants grew — U-39 read decisive); cgroup 128 ✓; pin 114.2, slack 15.8; requests 152.60/172.65 ✓ | MED — U-35 physical face (host printed 92.13 total) worsens per GiB; d10/receipt/relocation/roster band cascade | same lever, deeper |
| O4 = O2 + store arm | NEW OPTIONAL arm `RADIANCE_CHECKPOINT_SLOTS` beside chart :315–316 + lc env ~96–100 | completes the linear half (93-slot demand) | gate charges the 8-slot floor regardless (§D36); store-open room fits at 130 and at 120/T≤30; pin +7.3 → 109.5, slack 10.5 at L=120/T=30720 | chart-FORM edit = every release renders it (prefill-room-gate class): serve_args/c03-shell/prose-guard blast radius; recommend a SEPARATE chunk or ticket | arm genuinely new — flag, do not ship blind |
| O5 do-nothing | no bytes; file the banked `--prefill-room-gate` graceful-saturation ticket (D34, STATE deferred) | 0 — 10 parks impossible at 2.04 M tokens | none | the observed thrash continues (tier-bound); gate fixes VIOLENCE not CAPACITY | complementary, not a substitute |

**Recommended: O2** (lc 30720, band untouched). Store caveat rides O2 honestly: parked returns beyond
~3 sessions keep fewer than the full 9-slot ladder → tail recompute up to `interval × rungs` tokens
— the OWNER decision is O4 or accept. If the owner wants fn/i4r symmetric: O2-alt.

### AUTHORITY-MOVE LIST — DEV lane (every prose site whose words move with O2/O3)

- `services/gpu/prod/values.yaml`: **:3745–3746** (the value byte + D38 bracket); :3732–3744 (D26
  rider — "+12 GiB… holds ~2M tokens" reprices to 30 GiB/~3.8M, and the "rides fn's envelope" claim
  becomes per-lane); **:3461–3475 lane header** ("EXACTLY FOUR authored serving differences" → FIVE
  since lc now authors a tier value fn does not, plus the fold sentence); :3489–3498 D37 rider chain
  (era chain gains the tier move as a capacity act); :3796–3834 band brackets + `:3837/:3841` +
  `:3554` mirror **only for O3** (O2 touches no band byte); the ~2M sentences at :1840 (fn) and
  :3369 (i4r) stay TRUE under O2-lc-only, gain "the depth lane now authors 30720" riders at
  :3732-3744 only; grep `"16384"|"2M tokens"` services-side catches the rest (q27 trio :2319/:2769/
  :2945 UNTOUCHED — the trio's 40Gi bands CANNOT take the raise: 16 tier + 16 pool inside 40 is
  already the funded ledger, D27).
- `charts/radiance/templates/NOTES.txt` :107–117 + :300–309 — "All seven lanes now author 16384"
  becomes false for lc → dated rider (two-tier fleet: six lanes 16384, the depth lane 30720).
- `.agents/notes/radiance-multi-instance-roster.md` :76 (lc row: the D26 rider's tier clause +
  authored-diff count) and the D36/D37 cells quoting "prefix tier 16384 UNTOUCHED per ruling" (:75/
  :76) — annotate as era, never erase; the q27 row :71 stays.
- `.agents/notes/radiance-on-target-acceptance.md` :295–307 (lc boot-expectation list: the `I kv
  tiers:` expectation → "(30.00 GiB, ~955,800 entries, ~3,823,000 tokens)" — print adjudicates;
  the pin expectation → 88.19 + 14 ≈ ~102 class) + the :730/:743/:790 witnesses (read first: if a
  captured-era block, leave + rider; :743 fleet prose sentence co-moves).
- `.agents/notes/radiance-host-tuning.md` — grep `16384`/tier-census lines, dated riders only.

### AUTHORITY-MOVE LIST — TEST lane (constants, rows, teeth, receipts)

- `radiance_testlib.py`: NEW `LONGCTX_PREFIX_CACHE_MIB = "30720"` (dated) in the longctx constant
  block (~:1040–1060); `longctx_profile()` :1830–1860 gains `"--prefix-cache-mib":
  LONGCTX_PREFIX_CACHE_MIB` — authored diffs 4→5, refusal class **seventh→eighth** (wording
  precedent :1734–1742); **FLASH_PAIR_LAW fn↔lc row** (~:2245–2270): `value_leaves` +=
  `prefix-cache-mib`, `authored 6→7` (count law len(moved 5)+len(added 1)+1), dated D38 rider;
  `fifth_plant (HOST_POOL_MIB, 43000)` **stays valid** (pool moves nowhere — U-40 axis NOT re-forged;
  do NOT plant the now-DECLARED tier axis); fn↔i4r + q27 rows ZERO edits (O2 lc-only). O2-alt
  instead: FULL_PROFILE :232 → 30720, pair rows ZERO churn, `test_rope_channel.py` :64 fn fixture
  re-pin (its :80/:112/:126 q27 rows stay 16384).
- `test_i4r_acceptance.py` :298–306 `_fold_leg` gains the tier arm + the `value_leaves` assertion;
  plant legs :321–340 unchanged. `test_receipt_gate.py` / `receipt_gate.py`: no tier digit exists in
  ITEMS/_HELD_BAND (band-only) — only the ITEM6 :330–335 "the fleet tier is 16384" WORDING → dated
  rider (owner-run file, maintained truth site, D35 precedent). O3 additionally: `LONGCTX_MEMORY`
  :1042 → 130Gi cascade = the full D36 list (d10 rows, receipt lc `|120|`→`|130|`, relocation :201,
  roster :162–171, resting :248–250/:297–299 prose) — that cascade is why O2's no-band shape is the
  cheap landing.
- Guards: `tests/notes/radiance-runbook.sh` :656–665 needle `prefix-cache[^.]{0,220}16384` — stays
  green while the runbook note's 4096→16384 history sentence survives within the window; if dev
  rewrites that sentence, needle co-moves (twin law). relocation/roster guards: cells are BANDs,
  zero tier rows (grep-verified) — untouched under O2. `test_resting_lanes` :330–383 host-pool
  teeth: green (pool fixed). `test_d10`: untouched (no band move under O2).
- Teeth (4): (a) revert lc tier → fold leg + pair row + profile red; (b) FOREIGN plant (fn 30720) →
  rope_channel fn fixture + undeclared-leaf red; (c) testlib constant moved without the value byte
  → profile mismatch red; (d) under O3, one-sided band edit → import death naming the row (D33
  precedent). Battery: radiance 392P/0F EXACT (no count move), llama-swap 521P/9S zero-delta,
  receipt rc 0 / rc 1×7, six guards rc 0, surface 9-ok, aislop 0/0; bracket-count scan per the
  D35 law.

### ANSWER TABLE (the settled facts)

| Ask | Settled answer |
|---|---|
| Q1 mechanism | Parked session = host-tier attention blocks (`--prefix-cache-mib`, live print 2,039,392 tokens) + checkpoint-store linear slots (30 × 112.73 MiB, "keeps 9 … 10 a sequence" print READ live); booter of both = the tier-FULL/eviction prints; no "session store" key exists — the authorable offload knob is `RADIANCE_PREFIX_CACHE_MIB` (`charts/radiance/values.yaml:295–296`), and the linear-size knob `--checkpoint-slots` is ENGINE-ONLY (D34 class) |
| Q1 census | 6 required (`:242–246` + `:363`) + 12 optional (`:289–337`) — full table above; host-pool ≠ offload, kv-resident would DISABLE the tier |
| Q2 price | 4.114 GiB (worst, 524,288) / 2.354 GiB (~300k) attention + 0.991 GiB ladder per park; A-total 16.5–28.8 GiB tier + 66 slots; B-parked 23.5–41.1 GiB + 93 slots; "~64 KiB/token" is NOT flash-family (it is the q27 roster :73 figure) — flash parks at 8.2275 KiB/token (print-exact) |
| Q3 budget | Live pin **88.19** (not 93.8 — pool re-split correction banked) inside 120: tier 16 + store 3.3 = 19.3 of it are the OFFLOAD half; "increase system RAM" = tier ↑ (1:1 on demand `77.87+T`, cgroup room, PIN) + band only past T≈40 + store only via NEW arm; host-pool move buys zero |
| Q4 ceiling | Requests 150.05 max band; cgroup T ≤ ~40 at 120 / ~50 at 130; node face T ≤ ~50 on the 128.05 print; **10 @ realistic: YES today; 10 × full-window: only at 43008 + band 130, margin 8.2; the 93-slot linear store: NOT fundable by any shipped byte** |
| Q5 router | Waiters live in the ENGINE (scheduler queue, max-queued 24); llama-swap peers are pure proxies — no queue/cache/session-file surface exists; the RAM move helps the waiters; NO router-side move required; strata's 8 GiB cache note is a different engine |
| Q6 | **O2: lc `RADIANCE_PREFIX_CACHE_MIB` 16384→30720, band untouched** (O1 24576 minimum, O2-alt trio, O3 43008+130 worst-case, O4 store-arm follow-on, O5 prefill-room-gate ticket complementary) |

### Scout notes / open questions

- **The printed M (3.0) and keeps/slots banner the dispatch called unreadable ARE in the current
  `pods_log` tail** (1378 lines) — the six-point RAM read is now half owner-verified live: ram echo
  ✓, 21.4 s load line ✓, `cgroup memory 120.00 GiB` ✓, memlock unlimited ✓, pin 88.19 ✓ (M ✓ 3.0 —
  at-bar POOL_OK). The owner still owes nothing there except the `/proc` VmLck glance.
- **U-41 (owner, decisive only for O3):** at tier ≥ 42 GiB the boot margin against the last
  lane-less print is ~8 GiB — run the U-39 read (`MemAvailable` after drain) before such a sync;
  and the U-35 physical face (pve-gpu 92.13 total print) argues against deeper pins without a PVE
  check. needs-research: no.
- **U-42 (owner ruling folded into the wave):** accept tail-recompute returns for parked sessions
  beyond ~3 (store auto 30, no knob) or commission the `--checkpoint-slots` FORM arm (O4 — a chart
  edit with its own blast radius; shape it like the banked prefill-room-gate ticket, possibly in
  that same ticket).
- Whether upstream ≥2.4.2 added a session/park knob was NOT researched (out of scout scope —
  prior §D34/§D36 notes keep the question open for `agent-research` if the owner wants the O4 arm
  validated against a newer tag first).
- Live-state stamps: pod start 2026-12-06T20:37:36Z, TSDB instant ~21:5xZ this session; i4r
  confirmed absent from `pods_list` (drained 0/0, D38 premise true).

## §D40 (2026-12-08) — qwen4-35b-a3b lane grounding

Brief: DECISIONS **D40 scope** (owner batched round 2026-12-07, DECISIONS.md:952-959) — the
EIGHTH radiance release serves **Qwen4-35B-A3B** on the W7900 pool, quant **iq4r-v4**, context
**native 1M (MAX_MODEL_LEN 1048576 ruled)**, **ROUTED IN THE CATALOG** (the UNROUTED-first
default REJECTED; the M9 ladder re-rank is in scope). READ-ONLY scout: repo reads + read-only git
+ read-only MCP probes (`readonly-gpu-kubernetes`, `readonly-global-grafana` uid `prometheus`) +
the two HF web fetches named in §Q2. **Every `file:line` below was re-derived against the CURRENT
tree bytes** (tip `1192ceb82`, D39 wave `013ef7116` landed) — the R6.5 sketch cites are PRE-D39
and moved; the drift map is §Q1.7. The ONLY file this scout wrote is this section.

### §Q1 — RELEASE TRIO INSERT SITES (the eighth release's three legs)

**Leg 1 — the appset release list.** `services/gpu/prod/values.yaml`, the `charts:` map opened at
**:52**; the seven radiance entries sit contiguously at **:155 (radiance — keyless, chart==appName),
:178-181 (radiance-q27), :189-192 (radiance-flash-tp1), :193-196 (radiance-q27-tp2), :206-209
(radiance-q27-i4r), :221-224 (radiance-i4r), :237-240 (radiance-long-context)**. There is **no
ordered list and no shared key array** — the map IS the roster, each entry exactly three keys
(`namespace: default`, `ServerSideApply: "false"`, `chart: radiance`; the fn entry omits the third
by law, relocation.sh:84-86). **Insertion anchor: after :240** (before the blank :241 and the
`# External charts (with version and repository)` block that opens :242 — the radiance septet must
stay contiguous). Pattern to copy: the seventh entry's dated header comment **:226-236** ("the
SEVENTH release of the same chart dir … appName half the base generator concatenates with the
serviceName into gpu-radiance-long-context … a drift here silently sends that hop to a Service
that never renders") — the eighth header must restate it for `radiance-q435` and the
`peers.radiance-q435` hop (§Q1 leg-2).

**Leg 2 — the lane subtree (the DATA home).** All seven lane subtrees live at the foot of the SAME
file: `radiance:` :1543, `radiance-q27:` :2103, `radiance-flash-tp1:` :2461, `radiance-q27-tp2:`
:2684, `radiance-q27-i4r:` :2878, `radiance-i4r:` :3085, `radiance-long-context:` :3590, whose last
byte is the `limits:` map closing at **:3974**; **:3976-4003** is the k8s-monitoring owner-ask
comment and **:4004** the `k8s-monitoring:` subtree. **Insertion anchor: after :3974 / before the
:3975 blank + :3976 comment** — i.e. the eighth subtree goes LAST among the radiance blocks,
keeping the fleet contiguous and above the monitoring trailer.

**The exact block grammar a new lane must follow** (parsed from the current bytes, all seven lanes;
the tree truth, python-parsed this session):

```
radiance-<short>:
  app-template:
    modelPath: /models/radiance/<file>.rad      # the fetch PACK and the served path, ONE fact
    radianceFetch:
      lfsSha: <64-hex>                          # charts/radiance/values.yaml:160,190-194
      url:  https://huggingface.co/StillDeadcode/<repo>/resolve/main/<file>.rad   # :161
      marker: /models/radiance/.staged-$LFS_SHA # :162,195 — $LFS_SHA interpolates at boot
    [guaranteedMemoryGi: <int>]                 # 3 of 7 lanes author it: fn :1685, i4r :3130,
    [cpuCores: 8]                               #      long-context :3633 (the q27 family omits)
    controllers:
      radiance:
        replicas: <0|1>
        containers:
          radiance:
            env:                                # REQUIRED five + this lane's authored leaves
              - {name: RADIANCE_MODEL_PATH,          value: /models/radiance/<file>.rad}
              - {name: RADIANCE_KV_CACHE_DTYPE,      value: "i8"|"i4r"}
              - {name: RADIANCE_SERVED_ID,           value: <served-id>}
              - {name: RADIANCE_TP,                  value: "1"|"2"}   # EQUALS the pod claim
              - {name: RADIANCE_MAX_MODEL_LEN,       value: "<ctx>"}
              [RADIANCE_TP_WIRE | RADIANCE_HOST_POOL_MIB | RADIANCE_KV_RESIDENT |
               RADIANCE_PREFIX_CACHE_MIB | RADIANCE_PREFIX_CACHE_TTL | RADIANCE_PLACEMENT |
               RADIANCE_NGRAM_PLACEMENT | RADIANCE_NUM_SPECULATIVE_TOKENS |
               RADIANCE_MAX_NUM_BATCHED_TOKENS | RADIANCE_CHECKPOINT_INTERVAL |
               RADIANCE_ROPE_SCALING | RADIANCE_GPU_HEADROOM_MIB | RADIANCE_MAX_NUM_SEQS]
            resources:
              requests: {cpu: "8", memory: "<XGi>", amd.com/gpu-<pool>: "<1|2>"}
              limits:   {cpu: "8", memory: "<XGi>", amd.com/gpu-<pool>: "<1|2>"}
```

The env-class law is the chart FORM, `charts/radiance/values.yaml`: the FIVE required `:?` guards at
**:242-246** (model path, served id, tp, ctx, kv dtype — the kv input was moved INTO the required
class by the owner 2026-11-30, "pass the kv value in like the model", :240-241), the TWELVE optional
arms at **:289-337** (absent-means-absent; the rope arm is the single-dash special case :328), the
FALLBACK class of exactly one byte — `printf "    max-num-seqs: ${RADIANCE_MAX_NUM_SEQS:-8}"` at
**:363**. Chart top-level keys (all mechanism): `radianceFetch` empty defaults :135-143,
`configMaps.radiance-fetch` :146-368, `monitoring` :378, `global` :381, `defaultPodOptions` :387,
`controllers` :468, `service` :670, `persistence` :683.

**`chart: radiance` override + Application naming — where it happens.**
`charts/base/templates/appset-charts.yaml`: `charts:` iterated at **:16**, the opt-out gate :19,
`appName: {{ $appName }}` :20, the version/repository/chart `hasKey` branches **:21-29** (the
`chart:` key is the ONE that lets eight releases share one chart dir — :27-28), the per-app values
merge `values: {{ merge $extraValues (index $.Values $appName) | toJson }}` at **:36** (THIS is how
the leg-2 subtree reaches the Application), and the **Application name template at :42**:
`name: "{{ .serviceName }}-{{ .appName }}"` → `gpu` (services/gpu/prod/templates/appset.yaml:17) +
`radiance-q435` = **`gpu-radiance-q435`**, which MUST equal the peers hop host or the route silently
breaks (the appset name law, recited at services values :214-217, :230-233). The git-path/chart
branch is :64-70; :67 resolves `chart` else `appName`.

**Leg 3 — the proxy entry: the documented SKIP.** Radiance lanes carry NO ingress host (the trio
rule's third leg is skipped by the internal-only ruling): services values **:289-293** ("deliberately
NO ingress host of their own for the radiance lanes or the strata hop — the trio leg stays skipped"),
`charts/radiance/values.yaml:670-681` (`service.radiance` — "NO ingress anywhere on this lane … a
host here would publish it"). No secrets ⇒ no `custom-values/` leg (relocation p6 :324-349 enforces
the OVERRIDE-placeholder 1:1 only). **The route to a new lane is the llama-swap `peers:` hop**,
services values `config.peers` opened **:588**, hops at :683/:725/:758/:768/:806/:846/**:886-895**
— the eighth hop appends after **:895** (before the :897 router-claimless comment block), shape =
the lc hop verbatim (proxy/models/timeouts 1800/30/filters.setParams `"priority?"`).

**§Q1.7 — R6.5 sketch cite drift (all PRE-D39; use these instead).**

| Sketch cite (RESEARCH:2596-2638) | Current bytes |
|---|---|
| `charts:` map ":150-241", beside lc ":237-240" | charts: opens :52; lc entry **:237-240** ✓ still correct |
| "lane subtree (foot of file, after radiance-long-context)" | lc subtree **:3590-3974**; eighth inserts **:3975** (file has since grown: 4007 lines) |
| q27 block ":2092-2399" | **radiance-q27: :2103-2447** |
| "chart FORM :242-246, :363" | ✓ unchanged (`:?` guards :242-246; seqs fallback :363) |
| "radianceFetch substitutions values.yaml:153-196" | ✓ :153-196; and services-side q27 fetch **:2161-2164** |
| "charts.radiance override law values:159-181" | charts.radiance entry **:155-156**, q27 override **:178-181** |
| "appset `index $.Values $appName` values:1529" | it lives in **charts/base/templates/appset-charts.yaml:36** (the cite in R6.5 pointed at a services comment) |
| "ingress skip values:285-291" | **:289-293** |
| "chart pin + digests values.yaml:483-484/:480-503" | pin **:482-484** (`tag: "2.6.0"` at :484), ledger **:486-511** |
| "peers.radiance :643-652 / peers.radiance-i4r :806-815" | peers.radiance **:683-693**, radiance-i4r **:846-856**, lc **:886-895** |
| "catalog: services/gpu/prod/values.yaml llama-swap block" | WRONG HOME — the catalog is **`.opencode/opencode.jsonc`** (see §Q4) |

### §Q2 — FETCH MECHANICS + THE q435 PACK TRUTH (re-verified today)

**The pattern (current q27 lane).** The chart ships ONE generic fetch FORM in the ConfigMap carrier
`configMaps.radiance-fetch.data."fetch.sh"` — `charts/radiance/values.yaml:153-196`: four
substitutions `PACK={{ .Values.modelPath }}` **:159**, `LFS_SHA=` **:160**, `URL=` **:161**,
`MARKER=` **:162**; a LOUD all-four guard **:163-166** ("the release block must author modelPath
plus radianceFetch lfsSha/url/marker" — an empty scalar trips at container start, never a quiet
sibling fetch); marker-skip short circuit **:168-171** (`[ -f "$MARKER" ] && [ -f "$PACK" ]` →
`exit 0`); curl-resume fetch with the rc-33 tolerance **:173-182**; the BusyBox-grammar hash gate
**:183-194** (`sha256sum "$PACK" | cut -d' ' -f1`, plain string equality, MISMATCH exits 1); and
`touch "$MARKER"` **:195** — **the marker is written only after the checksum passes**, and it is the
C06 landed-file provenance receipt. The init that runs it: `initContainers.radiance-fetch`
**:604-666** — `docker.io/curlimages/curl` repository **:616**, renovate pin **:617**, `tag: "8.23.0"`
**:618**, manifest digest **:620**, BusyBox-applet premise **:621-627**; `command: [sh,
/scripts/fetch.sh]` **:635-637**; `resources` **:639-660** with **1000m/2Gi EQUAL both sides**
(requests :655-657, limits :658-660; the pod-class law :640-654 — the hash is CPU-quota-bound,
one core is the whole gain). Lane-side the block is only the four DATA scalars: services values
q27 **:2112 (modelPath)** + **:2161-2164** (`lfsSha: 9388f4c0d1a0…badfcc`, url
`…/StillDeadcode/qwen3.8-27b-iq8r-dflash/resolve/main/qwen3.8-27b-iq8r-dflash.rad`, marker
`/models/radiance/.staged-$LFS_SHA`); the other six repeat the triple at :1586-1589, :2498-2501,
:2707-2710, :2897-2900, :3106-3109, :3613-3616. `marker: /models/radiance/.staged-$LFS_SHA` is
byte-identical in all seven (a lane fact by D35; the `$LFS_SHA` interpolates at boot so the
`.staged-<sha>` name stays ONE fact written once).

**lfsSha pinning law (what D40 must obey).** The 64-hex LFS oid is authored ONCE per pack family in
the lane's `radianceFetch.lfsSha` and is the hash authority; the relocation guard binds it as a
8-hex PREFIX per lane (`tests/services/radiance-relocation.sh:198-228` `"lfs": "25aff8c9"/"9388f4c0"`),
the evidence comment/`pack:` cells bind the file name; the fetch FORM refuses on mismatch
(charts values :190-194). A pack retarget therefore moves `modelPath` + env `RADIANCE_MODEL_PATH` +
`radianceFetch.url` + `radianceFetch.lfsSha` + the TABLE cells together (the dual-edit legs).

**q435 pack truth — re-verified 2026-12-08 via
`https://huggingface.co/api/models/StillDeadcode/qwen4-35b-a3b-iqr-v4/tree/main?recursive=true&blobs=true`
(ungated, anonymous).** The ladder holds 15 `.rad` files, every one `*-v4-df2.rad`; the iq4r rung is:

| fact | value (live API read) |
|---|---|
| **exact file name** | `qwen4-35b-a3b-iq4r-v4-df2.rad` — **CONFIRMED** (the expected `…-iq4r-v4-df2.rad` is right down to the `-df2`) |
| **LFS sha256 (oid)** | `22a77600f3848e6697bef8ca68754bc30a5f8e51a539c4a38ae07a61c35d2c43` |
| **size** | 43,512,446,976 B = **40.52 GiB** (est. resident VRAM **~21.5 GiB** — the pack card's own column, file minus the 19.07 GiB streamed PLE table; RESEARCH:2465) |
| URL | `https://huggingface.co/StillDeadcode/qwen4-35b-a3b-iqr-v4/resolve/main/qwen4-35b-a3b-iq4r-v4-df2.rad` |
| marker | `/models/radiance/.staged-$LFS_SHA` (fleet-identical) |

* Rung variants that exist beside it (do NOT confuse them with the plain rung): `iq4r-s-v4-df2.rad`
  (42,569,121,792 B, lfs `42cb90a4ed635a80…`) and `iq4r-l-v4-df2.rad` (44,850,429,952 B, lfs
  `eeb308f498bdc3e0…`). The ruled **iq4r** rung = the plain `iq4r-v4-df2` row above; `-s`/`-l` are
  different quality/size points of the same quant and would be a different lane.
* **The sketch (RESEARCH:2603-2624) authored the iq8r rung** — `qwen4-35b-a3b-iq8r-v4-df2.rad`, lfs
  `8992ff09e47b9513…`, 58,520,846,336 B — verified present but SUPERSEDED by the D40 iq4r ruling.
  The `modelPath`/`url`/`lfsSha` triple must be re-cut to the iq4r row; the sketch's served id
  `qwen4-35b-radiance` (§Q7) and `tp: 1` stay as authored.
* The pack card's serve example (fetched today, README.md) is `tp: 1`, `max-model-len: 1048576`,
  `kv-cache-dtype: i8`, `ngram-placement: disk`, `checkpoint-slots: 32`, `num-speculative-tokens: 3`,
  models entry key `qwen4-35b-a3b`; the card says **"Needs radiance 2.6.0 or newer"** — the chart pin
  IS 2.6.0 (`charts/radiance/values.yaml:484`, D39-A), so the image precondition is already true.
* **PVC face:** the shared `llama-swap` claim measures **300Gi** (live PVC read: capacity 300Gi,
  request 300Gi). Occupied per the lane blocks: flash pack 113.32 GiB + q27 pack 28.76 GiB = 142.08
  (services values **:2150-2153**; RESEARCH:2642-2643). + 40.52 (iq4r-v4) = **182.60 / 300 GiB** —
  ~117 GiB headroom, fits. First boot downloads + hashes ONCE (the marker-skip law, fetch FORM
  :168-171); the 1000m-single-core hash class scales from the 113.6-GiB ~5.8-13.6 min bound
  (RESEARCH:2472-2473) → **~2.1-4.9 min at 40.52 GiB**. `persistence.models` mounts the same claim
  read-only for serve, writable for the init (`charts/radiance/values.yaml:683-733`).
* **PACK-SKIP discipline:** q435's pack is NEW (no lane shares it), so — unlike the lc block's
  pack-skip paragraph **:3599-3605**) — the new subtree must state a REAL fetch, not a marker-skip.

### §Q3 — COUNT-GUARD CENSUS 7→8 (every byte that names a count, a lane set, or a per-lane row)

Registry-derived (grows automatically once `LANES`/`ALL_LANE_NAMES` gains the lane — no edit):
`NEW_LANE_NAMES` :1337, `ALL_LANE_NAMES` :1385, the `LANE_CONTEXT`/`LANE_POOL_CLAIM`/
`LANE_KV_AUTHORED` import asserts :1386-1391/:1409-1411/:1440-1442, the cross-pin loop :1434-1438,
`lane_context()` :1444-1457, `LANE_IDENTITY_LITERALS` :2191, the alias loop :2641-2644, and every
`@pytest.mark.parametrize` leg (test_c03_generic_shell 13 legs, test_serve_args :252/:280/:351,
test_scrape_annotations :386, test_rope_channel :172, test_lane_prose_authority :167/:303/:317-325,
test_render :636/:713/:755, test_resting_lanes :56/:64-65). **Everything below is LITERAL and reddens
until re-pinned.**

Python authorities — `charts/radiance/tests/radiance_testlib.py`
- :557-585 **`Q9_PAIR_TABLE`** — 5 rows today (fn 110/110, the q27 trio 20/40 ×3, flash-TP1 110/110);
  a lane absent from it is completed from its own MEMORY constant by the consumers → q435 needs a row.
- :471/:472 `Q27_REQUEST`/`Q27_MEMORY`; :1337 `NEW_LANE_NAMES`; :1355-1374 **`D29_DEFAULT_REPLICAS`**
  (7 keys; +q435: 0); :1376-1384 **`LANE_KV_AUTHORED`** (7); :1385 `ALL_LANE_NAMES`;
  :1402 **`TP1_LANE_NAMES`** (q27, flash-TP1 — q435 JOINS → every TP1 leg grows); :1403-1404
  **`TP2_LANE_NAMES`** (5 — stays 5); :1405-1408 **`LANE_POOL_CLAIM`**; :1420-1430 **`LANE_CONTEXT`**
  (7 rows, lc's 524288 the only divergence → q435's figure is the SECOND divergence);
  :1963-1972 **`COMPOSITION_LANES`** (7 → 8, each profile resolver + docs resolver);
  :2180-2185 **`all_ruled_profiles()`** (7-tuple → 8); :2401-2460 **`FLASH_PAIR_LAW`** (4 pair rows —
  q435 derives from NO landed lane, so a NEW pair row is a design decision, see §Q6.3);
  :1241-1336 the `LANES` spec dict (release/ctx/served_id/memory/claim/floor/prios/roster/peer_url/
  evidence/pack/resting) — the eighth entry; a new `Q435_*` constant block in the :1145-1216 lc shape.
- Prose-count pins that read "seven": :1077-1085 (the seqs-8-everywhere census), :1932-1941 (the
  refusal-class ordinal "seventh → eighth"), :988/:1240 headers.

Receipt gate — `charts/radiance/tests/receipt_gate.py`
- :78-86 **`LANES`** tuple (7 names, ladder order) → 8, with the eighth's dated comment.
- :97-107 **`LANE_CONTEXT`** (7 rows) → +`"radiance-q435": <ctx>`.
- :157-176 **`ACCEPTED_SHORTFALL`** — key set EXACTLY {long-context}; if q435 needs a shortfall band
  (1M-window print) it joins here with a dated owner basis (§Q6).
- :178-196 `ITEMS` — **item 4 (:185) and item 9 (:190) strings name the band classes and
  "near-262144"**; item 9's wording is per-lane-derived but the DESC string is a literal.
- :202 "it enumerates ALL SEVEN lanes"; :224-226 "All seven lanes… / The per-lane ctx authority
  carries SEVEN entries"; :256-263 **the `for spec in` block — 7 `name|held|id|ctx` rows → 8**;
  :438-449 the import-time `_specs` ↔ `LANE_CONTEXT` equality (regex grammar
  `"([a-z0-9-]+)\|([0-9]+)\|([^|"]+)\|([0-9]+)"` :441 — a lane name must match `[a-z0-9-]+`);
  :476-487 **`_HELD_BAND`** (from Q9_PAIR_TABLE + :477/:478 the I4R/LONGCTX completions — q435 rides
  the table if it has a row, else needs a :477-shape line); :647 `for lane in LANES`; :757-764 the
  per-lane fit adjudication docstring "all seven lanes"; :743/:830 smoke + block-surface strings.

Python legs with literal counts — `charts/radiance/tests/`
- `test_receipt_gate.py`:534-546 **`test_receipt_gate_lanes_are_exactly_the_seven_ruled_lanes`** —
  :540 `set(G.LANES) == set(R.COMPOSITION_LANES)`, **:544 `len(G.LANES) == len(set(G.LANES)) == 7`**,
  :546 the two-name membership assert; :549-556 `test_command_block_enumerates_all_seven_lanes_…`;
  :908-930 **`test_c05_block_surface_seven_lanes_both_ctx_and_both_items`** — **:925
  `len(spec_lines) == 7`**, :928-931 the ctx census `count(262144) == 6 and count(LONGCTX_CTX) == 1`
  (both digits move the moment q435 carries a different ctx); :83/:122/:219/:237/:506-509/:375-377
  (the "seven of eight admitted" smoke leg — 7 is the fallback-8 arithmetic, RECHECK not blind-pin);
  :473-475 the four-lane `services` fixture (a fallback-bearer set — q435 authors seqs → check).
- `test_catalog_family.py`:37-43 **`BASE_IDS`** (5), :45-52 **`LANDED_TRIO_RUNGS`** (5 trios
  byte-pinned under D27), :56-61 **`NEW_TRIOS`** (2), :81-96 the row-count state machine **`want = 21
  if routed else 15`** → **24**, :156-175 the tie-set equality (docstring ":161 … = SEVEN" pairs → 11).
- `test_d10_no_memory_move.py`:110-129 **`HELD_MEMORY = dict(Q9_PAIR_TABLE)`** + :124/:129 the
  I4R/LONGCTX completions (q435 rides the table, else a :124-shape line) and the derived parametrize
  :132-138 (ids fold `radiance-q435-20Gi-40Gi`-class — no literal to change).
- `test_resting_lanes.py`:266-270 **`set(R.D29_DEFAULT_REPLICAS) == {"radiance", Q27} | set(LANE_NAMES)`**
  + the "seven-lane roster" docstring :243; :729-743 **the CI-step legs** (`d.get('<lane>') or {}` +
  `helm template gpu-radiance-<lane>` per lane — parameterized, so the WORKFLOW file is the byte).
- `test_w7900_reprice.py`:57-59 `set(TP1_LANE_NAMES) <= set(RG.LANES)` (auto), :63-65/:79-86/:125-135/
  :160-170/:175-185 the per-TP1-lane M-bar/kv/premise loops (**q435 joining TP1_LANE_NAMES makes all
  of these read it — the W7900/48 GB host premise MUST be authored in the new block or these redden**).
- `test_lane_prose_authority.py`:55 (covered-set message), :176-180 **`covered == set(LANE_POOL_CLAIM)
  == set(LANE_KV_AUTHORED)`**, :303/:317-321 bleed walks, :325-328 **the rope authoring set `authors
  == [LONGCTX_APP_NAME]`** — TRUE only while q435 authors NO rope (verified: the fleet's only
  RADIANCE_ROPE_* byte is services values **:3774** on lc; the FORM arm is charts values :328-329),
  :153 `_opposite_pool_lane`. Plus the **lane-header prose contract**: the new block's header must
  name its pool token, its kv dtype word and its ctx figure (§D35's G4 law; a header with ZERO
  parseable claims reddens at :50-55 — silence cannot green a lane).
- `test_rope_channel.py`:164-172 the "seven lanes now — six no-rope plus the depth lane" census
  sentence (+ :172 loop). `test_i4r_acceptance.py`:301-340 the fn↔lc fold legs, **:421 `len(law) == 4`**
  (FLASH_PAIR_LAW pair count → 5 IF a q435 pair row lands). `test_tp2_variants.py`:179-192 the
  authored-count prose. `test_catalog_contract.py`:234-245 the RESTING_RADIANCE_LANES evidence→peers
  authority walk (parameterized — needs the lane's EVIDENCE FILE). `test_peers_stability.py`:60-76
  (D35 route-home equality; unchanged unless the boot identity moves). `test_resource_name_identity.py`
  :188-212 the TP2-pool loop + :236 `len(pools) == 3` (unchanged), :199 loop. `test_render.py`:640/691-698
  (the "five today, SEVEN from C03/C04" prose → EIGHT-era sentence), :713/:755 loops.
- Evidence fixtures `charts/radiance/tests/evidence/` = the two pre-move renders only (fn, q27) —
  **no new fixture is required by lane count**; the new-lane fixture class is the llama-swap side.

llama-swap suite — `charts/llama-swap/tests/`
- `llama_swap_testlib.py`:960-961 **`RESTING_RADIANCE_LANES`** (5 names) → 6 (+ `radiance-q435`);
  :964-998 `radiance_lane_peers_evidence(lane)` (path = `evidence/<lane>-peers-expected.yaml` —
  **the eighth evidence YAML is a test-session property, D13 single source, and MUST land BEFORE the
  values hop**); :999-1010 `expected_radiance_lane_peer`.
- `test_config_parity.py`:331-333 **the peers wave set equality** `{"radiance", "radiance-q27",
  "radiance-flash-tp1", "radiance-q27-tp2", "radiance-q27-i4r", "radiance-i4r",
  "radiance-long-context", "strata"}` → EIGHT radiance hops + strata = **9 keys**; :334 the fail text
  "seven radiance hops + one strata hop"; :425-432 the D35 route-home exception (lc-anchored).
- `test_radiance_peer.py`:38 `RELOCATED_LANES` (4), :175/:186-188 **"the EIGHT-key subtree (seven
  radiance hops … + strata)"** → nine-key + **the paired golden re-capture**
  `golden/gpu.config.yaml` :802-873 (peers keys `radiance…radiance-q27-tp2, strata` — add the eighth
  hop block; the golden is the capture-gated twin, landing round only); :214-216 the lane loop.
- `test_flashnext_blast_radius.py`:216-218 and :348/:354 — the sanctioned peers-wave CARVE tuples
  (literal sets; the :348 form is `{"radiance","radiance-q27","strata"} | RESTING_RADIANCE_LANES`
  = derived, the :216-218 tuple list is LITERAL → +1 state). `test_strata_wiring.py`:181-187 — the
  same literal wave-carve ladder (gpu-ai file; **check whether the eighth hop belongs in a gpu-ai
  carve state at all — it does not: gpu-ai hosts only strata, services/gpu-ai/prod/values.yaml:680-692**).
- `test_new_roster.py`:186 — "main alternation += all seven": that counts the **35B GGUF LADDER
  rungs**, not radiance lanes — **NOT a D40 byte** (researcher-list item, reclassified).

Bash guards
- `tests/notes/radiance-roster.sh`: grammar/count literals :10-11, :38-45, :66-82 (`I4R_CLAIMANT`),
  :125-127 **`Q9_PAIRS`** (bash twin, 5 rows → 6), :178-181 **`pool_by_lane`** (bash twin of
  LANE_POOL_CLAIM — q435 → W7900), :196-215 **the python `Q9` dict** (7 rows → 8), :251-253 **the
  full-check key tuple** (7 → 8), :317-324 the `fp_row` grammar arm, :371-377 **T1's claimant loop**
  (`radiance radiance-q27 … radiance-long-context strata` → +`radiance-q435`; the ok-line text
  "names all seven claimants" :382), :391 the T2 ok text ("all seven claimant lanes value-bound"),
  :504-530 **T5** — `TP1` :523 and `TP2` :524-525 tuples (TP1 += q435), the WANT map :526-528, the
  diagnostics text :546, the ok-line :594.
- `tests/services/radiance-relocation.sh`: :57-73 **p1's `want` charts-roster dict** (7 entries → 8;
  the fail text ":87 one chart dir, seven releases"), :75/:88-91 the shape checks, :103/:109 the
  four-name loops (gpu-ai-strip era, likely unchanged), :154-238 **p4's `TABLE`** (7 rows → 8: tp,
  claim, replicas, mem pair, pack, lfs prefix, [ctx]) + :235-237 `POOL_BY_LANE`, :264-280 the ctx
  legs, :285-304 the p4 ok-line, :371-382 p6/p7 (no lane bytes), :399-421 **p8's `want` appName
  list** (7 sorted names → 8; + the per-key `chart: radiance` loop :420-421), :452-475 the teeth.
- `tests/pipeline-models/surface.sh` — **M9's whole ladder surface** (the researcher's list, refined):
  :185 `CAT=".opencode/opencode.jsonc"`; **:1482-1494 the `LANES` array** (7 trios, urgent
  9/8/7/6/5/4/3, def 5/4/3/2/1/0/0, low 1/0/2/1/0/0/0, floors); **:1506-1509 `CTX_FIGURE`/`CTX_BY_ROW`**
  (lc the only divergence → q435's figure joins); :1560-1563 **the family census `famRows !== 21` → 24**;
  :1589-1604 the class-column law text; **:1606-1619 `ACCEPTED_LOW_TIES`** (7 named pairs → 11, §Q4);
  :1620-1644 `lowTieErrors` pairwise walk (derived); **:1646-1647 `NAMED_NO_CHEAP_QUEUE`** (2 lanes →
  3 IF q435 lands default==low==0); :1648-1700 the column/within-lane legs; :1699/:1708/:1720-1735 the
  TEETH (a planted third non-strict trio — the plant target may need re-aiming once three trios are
  named); **:1745-1787 the frozen delta** (`C04_REWORK_BASE_KEYS` :1045-1053, `wantAdded = []` :1057 —
  **an eighth trio RE-FREEZES the base, D20 precedent**; today wantAdded is EMPTY, :1748 "plus NO
  added rows"); :1793-1826 the peers↔evidence unit loop (**add the eighth tuple**, :1809-1811
  `EXPECTED_FLOORS` += q435's own default rung); :1851-1857 the D35 route-host exception;
  :1909-1913 the shadow/matrix bars (+= the new wire id); :1917-1928 the serving-authority ids
  (+= the new id); :1934-1939 the pipeline-models sentences; :1742/:1941 the two ok/fail LITERALS
  ("seven-lane radiance fleet contract", "seven-trio radiance fleet — five strict + two named…").
  **M8's** `CTX_BY_ROW` :937-944 (five rows) — check whether q435's rows belong there too (M8 governs
  the pre-D19 five; M9 carries the rest).
- `.agents/notes/` (the prose authorities, annotate-never-rewrite): `radiance-multi-instance-roster.md`
  **:1 title, :35 "seven claimants", :41-43, the 8-column table :68-76 (ADD ROW :77 for q435),
  :119-142 the steady-state co-boot table (+q435 rows), :155-171 the memory math (172.65/22.60 sums),
  :191-196, :296-314 the ladder/tie paragraph ("seven named pairs over seven engines" → eleven/eight),
  **:317 "Six of the seven radiance releases rest at 0" → "Seven of the eight"**;
  `radiance-on-target-acceptance.md` :443-451 (the SEVEN-claimant count paragraph), :276-295, :765,
  :810, :901, :1042, :1269-1315 (the q27 ledger rows), :447-450; `radiance-q27-boot.md` (q27-scoped,
  no fleet count — verified zero lane-count literals naming the fleet); `radiance-host-tuning.md`
  (grep for tier/lane censuses before touching); `radiance-second-gpu-tp2.md` (tp2 doc, no fleet
  count). `charts/radiance/templates/NOTES.txt`: **:25-42 the era-marker grammar (add the EIGHTH
  marker), :57-87 the per-release list (add the eighth line), :91 "the five TP2 lanes", :117-127
  "All seven lanes now author 16384 / five plus one plus one is the seven-lane count", :144-160 the
  fold/ladder prose, :191-205 CLAIM MATH ("Five releases are TP2 … the two TP1 lanes" → SIX TP2 /
  THREE TP1), :222-250 the co-boot rows, :300-320 the seqs ladder, :359/:382 the
  "ALL SEVEN compose the fallback" sentences** (all move to eight-era with dated riders).
- CI: `.github/workflows/radiance-render-tests.yaml` — 7 per-lane extraction+render steps at
  :63/:76/:86/:91/:101/:111/**:124-127** (file ends :127) → **append the eighth step pair** after
  :127, the `d.get('radiance-q435') or {}` hardening idiom (gotcha 14) verbatim; the trigger PATHS
  (:17-27) need NO change (test_contract.py:116-121 pins them byte-exact, and test_contract.py:146
  only asserts `>= 2` template steps, so no count byte there).

**Missed by the researcher's list** (found this sweep): `radiance_testlib.all_ruled_profiles()`
:2180-2185; `LANE_IDENTITY_LITERALS` :2187-2191 (the new pack/served literals join the BAN — the
FORM must never name them, D35 teeth); `receipt_gate.py` :224-226 and :757-764 prose; the
`_specs` regex grammar :441 (lane names must be `[a-z0-9-]+` — `radiance-q435` fits);
`test_receipt_gate.py`:473-475 fixture; `test_flashnext_blast_radius.py`:216-218 carve tuples;
`radiance-roster.sh` :371-382 T1 claimant loop (a name-set, not just grammar); NOTES :91/:127
count sentences; the `test_new_roster.py`:186 reclassification above; `services/gpu/prod/values.yaml`
prose counts :225, :857, :2742, :2927, :3389-3403, :3723, :3787 (annotate-class).

### §Q4 — CATALOG HOME, ROWS TODAY, AND WHAT "ARITHMETICALLY FULL" MEANS

**The real home is `.opencode/opencode.jsonc`** — providers.gpu-ai.models (opened :87/:103); the
radiance family occupies **:727-1021** as seven trios (each = base row + `-urgent` + `-low`,
`modelID` == the served id, `limit.context`, `body.priority`). The llama-swap `config.models:` in
services/gpu/prod/values.yaml:462+ is the **GGUF/local catalog** (families **:423-460**) and carries NO
radiance row — radiance ids reach the router ONLY through `config.peers:` hops (:588-895). M9/M8
read the jsonc via `$CAT` (surface.sh:185). `gpu-ai` in the provider name is a ROUTING identity,
not a cluster (AGENTS.md; pipeline-models SKILL :20).

Rows today (21), with the priority ladder and the peer floors:

| rank | lane | urgent | default | low | peer floor | row lines |
|---|---|---|---|---|---|---|
| 1 | radiance (fn) | 9 | 5 | 1 | 5 (:692) | :727-748 |
| 2 | radiance-q27 | 8 | 4 | 0 | 4 (:734) | :783-802 |
| 3 | radiance-flash-tp1 | 7 | 3 | 2 | 3 (:767) | :853-872 |
| 4 | radiance-q27-tp2 | 6 | 2 | 1 | 2 (:777) | :874-893 |
| 5 | radiance-q27-i4r | 5 | 1 | 0 | 1 (:815) | :921-940 |
| 6 | radiance-i4r | 4 | 0 | 0 | 0 (:855) | :981-1000 |
| 7 | radiance-long-context | 3 | 0 | 0 | 0 (:895) | :1002-1021 |
| **8** | **radiance-q435** | **2 (or 3 via re-rank)** | **0** | **0** | **0** | **insert after :1021** |

Floors verified live at the bytes quoted; `radiance.peers` proxies the LC svc since D35 (:684) —
that exception (surface.sh:1851-1857) is the only peer-id≠served-id divergence and q435 must NOT
be swept into it.

**"Arithmetically full", concretely.** The M9-A2 law set (surface.sh:1648-1700): (i) urgent column
cross-lane UNIQUE and strictly decreasing in lane rank; (ii) DEFAULT column cross-lane unique and
strictly decreasing **among UNNAMED lanes only**, with each NAMED no-cheap-queue lane pinned at 0;
(iii) every trio strictly decreasing within the lane; (iv) **no negative rung, ever**
(:1696-1698 — the catalog has only ever shipped 0..9); (v) LOW ties legal only pairwise-named in
`ACCEPTED_LOW_TIES` (:1606-1644, D19); (vi) the census (21 → 24) and the frozen-delta equality
(:1745-1787). With (ii)+(iii)+(iv): the five unnamed lanes have consumed defaults 5,4,3,2,1 — a
SIXTH strict trio needs a default rung **and** a strictly lower low, i.e. two unused non-negative
values below its urgent. Below rank 7's urgent 3 the values 2/1/0 are the only remaining rungs, and
1 is spent by lane 5's default… precisely: an eighth lane ranked last may take urgent 2 and default
1 ONLY if rung 1 is vacated → **default rung 1 is occupied by q27-i4r, so the only way to make a
STRICT eighth trio is to move a landed row.** The law is therefore "full" for strict trios and
**open** for the named shape: q435 = urgent 2 / default 0 / low 0 is legal **only if the dated NAMED
amendment is widened to name it** (the "already spent on long-context" phrasing in R6.5 means the
exception must be NAMED, not that the list is capped at two). There is no memory/pool budget in
this arithmetic — M9 is purely the rung/ladder law; the seqs-blind note (EXPLORE §D34 Q5) holds.

**Concrete options to make room (owner picks):**

| Opt | Shape | Rung arithmetic | Ties to name | What it costs |
|---|---|---|---|---|
| **O1 APPEND-NAMED** (rec) | q435 **2/0/0**, floor 0; join `NAMED_NO_CHEAP_QUEUE` (3 lanes) | urgent 9>8>7>6>5>4>3>2 ✓ unique ✓; def 0 == low 0 ✓ (named); no negatives | zero-low set grows to 5 lanes {q27, q27-i4r, radiance-i4r, lc, q435} → **C(5,2)=10 pairs + the low-1 pair fn↔q27-tp2 = 11** | rows 21→24, census + famRows 24, M9 LANES +1, base RE-FREEZE (+3 keys, `wantAdded` stays EMPTY), roster/NOTES text, evidence file, hop floor 0, and the :1699 tooth target re-checked (a planted THIRD non-strict trio must still redden → the plant stays on a still-strict lane: q27-tp2 works) |
| **O2 RE-RANK-PARKED** (the owner's "weakest parked lane's rungs") | q435 takes **3/0/0** (long-context's rung), long-context demoted **2/0/0** | urgent ladder 9/8/7/6/5/4/**3**/**2** still unique + decreasing ✓ | same 11 pairs (the zero-low set is the same 5 lanes) | O1's cost **+ moves a LANDED row** (long-context def/low unchanged, urgent 3→2): `test_catalog_family.LANDED_TRIO_RUNGS`/`NEW_TRIOS` and every "ranks never stolen" sentence re-argue; D19/D11 precedent is grow-DOWNWARD, so this needs its own dated DECISIONS line |
| **O3 FREE-1-APPEND** | demote q27-i4r 5/1/0 → **5/0/0** (joins the named set), q435 = **2/1/0** | def rung 1 vacated → q435 gets a strict trio 2>1>0 ✓ | q27-i4r joins the zero-low set → **11 pairs again**, plus a NEW low-1… no: q27-i4r low stays 0 and q435 low 0 → the same 5-lane set = 10 pairs + fn↔q27-tp2 = 11 | O1's cost **+ re-rank of a LANDED strict row** (q27-i4r default 1→0 breaks its strict trio → it must join the NAMED list: the exception set becomes 3 again) AND the q27-i4r peer floor 1→0 (floors move with rows, :1809-1811) — the most churn, fewest new shapes |
| **O4 UNROUTED-FIRST** | no rows/hops, inert floor | n/a | none | **REJECTED by the owner** (DECISIONS:957-959) — recorded, not offered |

Every option also needs: catalog TRIO × 3 rows with `limit.context` = the lane's ctx (§Q6 — 1M makes
it the family's SECOND CTX divergence, so `CTX_BY_ROW` :1507-1509 and `LANE_CONTEXT` both grow), the
serving-authority ids (:1917-1928) and the shadow bars (:1909-1913) extended to the new wire id, the
pipeline-models tables (`.rulesync/skills/pipeline-models/SKILL.md` :45-48 class table + :62-66 lane
rows — the lane's row + its never-a-default/502 sentences, then `rulesync generate` for the
`.opencode/skills` twin), the peers hop + evidence YAML, and the `ACCEPTED_LOW_TIES` pairwise set.

### §Q5 — NODE MEMORY FACE (post-D39 reality, all numbers read THIS session)

Live bytes (node `gpu`, kubectl + TSDB instant 2026-12-08):
- allocatable **181035784Ki = 172.6492 GiB** (node object read directly; the repo's `181035592Ki`
  in roster :156/:169 and acceptance :1305 is a 192 KiB-older print — same 172.65 law, annotate
  where touched, never re-baseline silently). capacity == allocatable (k3s single node).
- **`amd.com/gpu-w7900: 1` ADVERTISED and schedulable** (capacity AND allocatable = 1; live scheduled
  w7900 requests currently 0-1); `amd.com/gpu-r9700: 2`; bare `amd.com/gpu: 0`. **U-44 closed at the
  API level** — the D40 lane's pool premise is TRUE today, and the q27 TP1 lane is on the card NOW
  (its boot banner names `card 0000:03:00.0 rank 0 gfx1100 "AMD Radeon Pro W7900" 47.98 GiB VRAM
  (BAR 256.00 MiB)`, `power cap 220 W`, `WARN small-bar` — the U-51 firmware item live).
- **Live scheduled requests = 162.60 GiB of 172.65 → headroom 10.05 GiB.** Composition read THIS
  session: `gpu-radiance-long-context-dbd69d9c8-nldcf` **120Gi req / 120Gi lim, Running 1/1**
  (amd.com/gpu-r9700 2); `gpu-radiance-q27-69bd6cc76f-pz5gp` **20Gi req / 40Gi lim, Scheduled,
  0/1 CrashLoopBackOff** (amd.com/gpu-w7900 1 — see §D40-LIVE: it is crash-looping on the plane
  class, but its reservation IS charged); fn / i4r / q27-tp2 / q27-i4r / flash-tp1 all **0/0**;
  co-tenants **22.60 GiB** across ~88 non-radiance pods (`22.5957` measured — the D36 census holds
  exactly: 120 + 20 + 22.60 = 162.60). CPU requests **24.94 of 28 allocatable** (radiance 16,
  non-radiance 8.94). Two stale Failed pod objects (an old lc 120Gi, a pre-D39 q27 40Gi) sit in etcd
  and are excluded by phase — the reason an unfiltered sum reads 302.60. **Dispatch-premise
  correction:** "trio 0/0" is right, but q27 is NOT resting — it is live-scaled at the D39-B
  20Gi/40Gi bytes, so the committed face is 162.60, not 142.60.
- Node memory face: MemTotal 172.65, **MemAvailable 57.23**, **Unevictable 88.20**, lc container
  working set **91.52 GiB**. (pve-gpu host prints 68.8 available — the U-35 physical face stays
  owner-side, unchanged since D36.)

**The q435 host-RAM demand model (what the pod actually charges the node for).**
| term | host bytes | why |
|---|---|---|
| weights (iq4r-v4, ~21.5 GiB est. resident) | **0 on host** — on-CARD VRAM | resident-by-claim at TP1; the est.-VRAM column is the author's own (RESEARCH:2465) — NOT host RAM |
| PLE n-gram table 19.07 GiB | **~80 MiB + per-thread rings/bounce** (disk placement) | `ngram-placement: disk` = the shipped default posture; O_DIRECT row cache `2^19 × 160 B = 80 MiB`, a compile-time constant with NO knob (RESEARCH:2074-2079, :2178), `io_uring` per rank-thread rings :2085-2088 (which is why seccomp stays Unconfined, charts values :465-466). The 47.68 GiB pinned COPY is the FLASH pack's ram class — never this lane's, unless `ram` is ruled |
| prefix-cache tier `RADIANCE_PREFIX_CACHE_MIB` = T MiB | **T GiB, host-pinned 1:1** | the ONLY authorable parking knob (§D38 Q1); it lands inside the pod cgroup, so the cgroup gate is `T + store + base` vs the LIMIT |
| checkpoint store (engine-auto) | seqs × (keeps+1) slots × ~112.73 MiB | lc's live print: "30 slots of 112.73 MiB = 3.30 GiB, 10 a sequence, keeps 9" (§D38 headline); at a 1M window keeps grows (~10-11) → ~2-4 GiB at cap 2-3, print-gated |
| engine anon class | **~1-5 GiB** (the fleet's "base ~1-5" term, q27 ledger **:2293**) | allocator/graph/staging (the fn print books "step staging 0.50") |
| host-side KV streaming (kv-resident) | **only if authored** (~6.8 KiB/retained-token/rank ≈ 7.2 GiB per 1M i8 window, RESEARCH:2545) | the flash-TP1 precedent authors 32768; **and enabling it DISABLES the prefix tier** (§D38 Q1c, config.cpp:149-150) — mutually exclusive, decide one |
| host pool (`RADIANCE_HOST_POOL_MIB`) | 0 — NOT authored | at TP1-iq4r the experts are inside the resident weights (RESEARCH:2630) |

**REQUESTS-CAP table** (limits fixed 40Gi; allocatable 172.65; today's committed 142.60):

| requests | node sum (lc 120 + co 22.60 + R) | schedulable? | honesty |
|---|---|---|---|
| **8 GiB** | 150.60 | **YES** (22.05 free) | UNDER-RESERVED: the pod's own class is tier 8 + store ~3 + anon 1-5 ≈ **12-16 GiB** — a 8Gi reservation books the node below the pod's expectation, the §D36 class of optimism |
| **10 GiB** | 152.60 | **YES** (20.05 free) | still below the 12-16 class; acceptable only if the tier drops to ~4 GiB |
| **16 GiB** | 158.60 | **YES** (14.05 free) | **the honest floor at tier 8192**: covers tier 8 + store ~3 + anon 1-5 with slack |
| (ref) 20 GiB | 162.60 | YES (10.05) | the D39-B trio shape — trio-symmetric if the owner wants one band law |
| (ref) 40 GiB | 182.60 | **NO** — Pends | the D36/D39 co-boot class, unchanged |

**The face the numbers move on (read this before the table).** q435 claims `amd.com/gpu-w7900 "1"`
and the pool is 1 — **q27's live 20Gi reservation and q435 can NEVER co-schedule** (claim math
closes the row first, the 2-pool law at NOTES :199-205). So the honest co-boot face is
**lc 120 + q435 R + co-tenants 22.60 = 142.60 + R** (q27 DOWN), i.e. all of 8 / 10 / 16 / 20
schedule; with q27 left up NOTHING schedules (the pod just Pends on the card, not on RAM). The
limits face is separate from scheduling: `lc 120 + q435 lim 40 + co 22.60 = 182.60` is a cgroup
SUM, adjudicated by the print-vs-cgroup law (D30), not by the scheduler — at a pinned class of
~11-13 GiB, **limits 40Gi passes the `limit − printed-pinned ≥ 4` law with ~27 slack**; a 20Gi limit
would be thin (20 − 12 ≈ 8) and the trio's own ledger already printed why 16+16 inside 40 is the
funded floor (§D38 note).

**Recommendation (owner call):** `requests {cpu:"8", memory:"16Gi", amd.com/gpu-w7900:"1"}` /
`limits {cpu:"8", memory:"40Gi", amd.com/gpu-w7900:"1"}` — Burstable BY AUTHORED BYTES (the shape
D39-B already set fleet-wide, so the ledger reads one law: the trio at 20/40, this lane at 16/40
because its pinned class is smaller), the extended-resource pair stays EQUAL (kubelet rejects
requests≠limits for extended resources — the D39-B rider), it schedules next to the booted lc lane
with 14.05 GiB of node margin **once q27 is scaled down for the card**, and the boot print
adjudicates (D28(6)/D30). If the owner prefers band symmetry over reservation honesty, 20/40 also
schedules (162.60 ≤ 172.65); 40/40 does not (182.60 — the D36 class).

### §Q6 — THE 1M CONTEXT SHAPE (MAX_MODEL_LEN 1048576, ruled)

**KV math (R6.3:2524-2533, restated for the lane).** i8 KV at TP1 = 11 kv_attn-binding layers × 2
heads × 516 B ≈ 11,352 B + ~0.7 KiB indexer ≈ **~12 KiB/token** → **one full 1,048,576-token window
≈ 12.3 GiB (band 12-14)**. Card face: claimable **~44.7** − iq4r resident **~21.5** = **~23.2 GiB
VRAM slack** → **~1.8-1.9 full 1M windows at i8** (at i4r KV, ~6.3 GiB/window → ~3.7). So **the VRAM
slack funds ONE full window with headroom, and TWO only at the optimistic end of the ± band** — the
print's `kv: the pool backs N% of the worst case (X sequences all at 1048576 tokens), M full-length
sessions` line adjudicates (the whole fleet's standing law).

**Anything else to author for the 1M face?** **NO.** (a) **Rope: none** — Qwen4 is trained native
1,048,576 (RESEARCH:2447 [S1]), so the YaRN question is moot (R6.5:2632-2633 states it; the fleet's
only rope byte is lc's `yarn:2` at services values **:3774**, the FORM's optional arm at charts
:328-329, and the guard `test_lane_prose_authority.py:325-328` PINS that the rope token appears on
lc alone → the q435 block MUST NOT mention `RADIANCE_ROPE_SCALING` in its header prose or the leg
reddens). (b) **No `kv-host-tokens`** — no FORM arm exists (grep: zero hits anywhere; the optional
set is the 12 arms at charts values :289-337); streaming would be authored via `RADIANCE_KV_RESIDENT`
(:293-294) which DISABLES the host tier — a decision, not a default. (c) **`checkpoint-slots: 32`**
appears in the pack's serve example but has **NO FORM arm** (U-48) → the store stays engine-auto
(the §D34/D38 class; a chart arm would be its own ticket). (d) `ngram-placement` MUST be authored
`disk` (the 19.07 GiB streamed-table premise of the whole sizing) — an ABSENT byte is the engine
default, and the fleet authors `disk` explicitly on fn/flash-tp1/lc (the D33 review fix law: those
disk lines are PAIR-LAW WITNESSES, and the q27 trio's silence is a family fact, not a template).
(e) `num-speculative-tokens`: upstream's dated TP1 ruling says **2** (RESEARCH [S3] QWEN4-35B.md)
while the ladder card's own example says 3 (2×R9700, "avoids 256E fan-out") — U-46 open; author 2
per [S3] and let the drafter line name the class.

**The seqs cap for this lane (recommendation).** Fleet today: **five lanes compose the fallback 8
by omitting the env line; two author `3`** (services values **:3417** i4r, **:3810** lc) — so the
law is: an authorable sub-fallback value MUST be an env line (ENV_DEFAULTED/D-20; a fallback-equal
8 authors NOTHING). Grounding the ratio: `--max-queued-requests` is **auto = 8 × seqs**
(config.cpp:1727, live print `160 [auto]` at seqs 20 — EXPLORE §D34:1939, §D38:2634), and the D38
finding is decisive that **waiters live in the ENGINE scheduler queue** (auto 24 at seqs 3, EXPLORE
§D38 Q5/:2727) — llama-swap peers are pure proxies, so a low cap costs QUEUE depth, not refusals.
But an uncapped lane does not just queue: at 1M windows the KV pool is the admission ceiling and the
D34 saturation class (pool 100% → preemption by FULL recompute + prefix flush) re-arms, which is
exactly what D37/D38 ruled DOWN twice. **Recommendation: author `RADIANCE_MAX_NUM_SEQS: "2"`** —
the VRAM-slack ratio says 1.8-1.9 full windows, so cap 2 makes the worst case honest (the print
lands M ≈ 1.8-2.0 against bar 2, the receipt gate's item-3 machine bar resolves THROUGH the env,
D-16), while cap 3 would author a worst case (3 × 12.3 = 37 GiB) the card cannot hold and force a
named shortfall (the `ACCEPTED_SHORTFALL` key set grows — receipt_gate.py:157-176 — and the tie
"band never touches the other lanes" wording co-moves). Auto-derivatives to state in the block:
queue `8 × 2 = 16`, `--max-n` stays at its floor 8, the checkpoint store expects ~2 × (keeps+1) slots
(~4-4.5 GiB pinned at a 1M window, keeps ≈ 10-11 — the print names it). **Recommend 2, not 8, not
3** — and if the owner rules a KV-streaming profile instead (§Q6b), the cap question re-prices with
it and the tier byte must go.

### §Q7 — LANE NAME AND SERVED ID (confirmations)

- **Appset key `radiance-q435`** (owner's word in the brief; the D-naming precedent is DECISIONS:28-30
  — "appset key `radiance-long-context`, Application `gpu-radiance-long-context`, served id …,
  catalog trio `<served-id>{,-urgent,-low}` with `modelID` == the served id (the R6
  served-id-is-the-entry-key law + the D7 shared-modelID law both hold)"). The key is also the
  appName half the generator concatenates with serviceName `gpu` → **Application `gpu-radiance-q435`**
  (charts/base/templates/appset-charts.yaml:42), and the peers hop's proxy host MUST equal it
  (services values :214-217/:230-233; relocation p8 :399-421 pins the appName list and the
  `chart: radiance` override per key).
- **`radiance-q435` vs `radiance-q4-35b`** — either parses (`[a-z0-9-]+` at receipt_gate.py:441;
  k8s name limits fine), but the SHORT form matches the established rhythm (`radiance-q27`,
  `radiance-i4r`, `radiance-flash-tp1`) and keeps every 100-char guard line readable;
  `radiance-q4-35b`'s extra dash is legal but unprecedented. Recommend **`radiance-q435`**
  (and note: the roster tables bind rows on the FIRST cell, so the key is a needle — roster.sh:317-324).
- **Served id `qwen4-35b-radiance`** (the sketch's) — fits the fleet grammar `<model>-radiance[-variant]`
  (qwen3.8-flash-next-radiance, qwen3.8-27b-radiance, qwen3.8-27b-radiance-tp2, …); the pack's own
  entry key is `qwen4-35b-a3b`, which we DON'T copy (the -radiance suffix is the router-visible
  law). The id is authored ONLY as the `RADIANCE_SERVED_ID` env (charts values :243/:359 — the id
  IS the config `models:` entry key on 2.x, the served-id law at :348-350) and as `modelID`/row
  keys in the jsonc; it must appear in no FORM byte (`LANE_IDENTITY_LITERALS` ban, testlib :2187-2191)
  and no chart NOTES line (the D35 law: NOTES may name lanes, never served-id literals).
- **Catalog trio `modelID == served id` law**: M9 pins it per row (surface.sh:1576-1578 "modelID is
  X, want the lane's shared wire id — honest-id law"), the trio suffixes are exactly
  `<served-id>`, `<served-id>-urgent`, `<served-id>-low`, and M9-D bars the wire id from any LOCAL
  llama-swap model id/matrix (`qwen4-…` is clear: no local family carries it — verified against
  charts/llama-swap/values.yaml families; the qwen4exp ARCH NAME at :727 is a different surface,
  an arch not an id).

### §D40-LIVE — PRE-FLIGHT STATE AT SCOUT TIME (2026-12-08, read-only cluster + git)

**The D38+D39 wave LANDED and SYNCED.** origin/main head `310a8e56f` carries
`d11e75f8d feat(gpu): cf-161 D38+D39 - lc park-tier 30720 + radiance 2.6.0 bump + 27B trio band
20/40 (#182)` and the CI credit `e6755b980 chore(release): bump charts/radiance -> 2026.12.22`;
our branch commit 013ef7116 is not an ancestor by the squash-content law (verified
`git merge-base --is-ancestor` → false, the #182 content-landing precedent). Live corroboration:
the long-context pod `gpu-radiance-long-context-dbd69d9c8-nldcf` runs **1/1, 0 restarts** on
`docker.io/stilldeadcode/radiance:2.6.0`, and the q27 pod's container imageID tail
`…152a39c4e` is BYTE-EQUAL to the chart ledger's 2.6.0 tag-INDEX digest tail
(`charts/radiance/values.yaml:499`) — the ledger verifies against the node.

**⚠ THE q27 LANE IS CRASH-LOOPING ON 2.6.0 AND U-43'S ADJUDICATION CAME BACK NEGATIVE.**
`gpu-radiance-q27-69bd6cc76f-pz5gp` (node gpu, requests `cpu 8 / memory 20Gi / amd.com/gpu-w7900 1`,
limits 40Gi, image 2.6.0) sits **0/1 CrashLoopBackOff, 11 restarts**, and its current container log
(155 lines, read whole) ends:

```
I model: qwen35  arch=qwen35  quant=w8a8_fwht128  64 layers  262144 ctx
I speculation: depth 7, this drafter's own operating point (--num-speculative-tokens N overrides it)
E declare: 'dflash.fc.weight' takes 2 planes of 'dflash.fc.weight' as one weight, and the host
  kernels reading it (avx_gemm_nt_q) have no layout that joins them (abi/rad_planes.h)
E declare: 'dflash.blk.<N>.{attn_q,attn_k,attn_v,attn_output,ffn_gate_up,ffn_down}.weight' … (the
  same E-declare repeats across the drafter's blocks)
I   card 0000:03:00.0 rank 0 (device 0) gfx1100 "AMD Radeon Pro W7900" 47.98 GiB VRAM (BAR 256.00 MiB)
I   power cap 220 W (default 241 W, max 241 W) | runtime pm active | iommu group none
I   WARN small-bar: the host and the other cards see 256.00 MiB of its 47.98 GiB of VRAM
E startup stopped: shape this kernel does not serve (the reason is said above the startup report)
E model qwen3.8-27b-radiance: not loaded: startup failed with shape this kernel does not serve (see the log)
E no model started
```

Consequences D40 must not skip:
1. **DECISIONS D39-A's U-43 branch resolved to "same failure → route b returns"** for the q27 pack:
   the 2.6.0 bump did NOT clear the `dflash.*` joined-plane / host-`avx_gemm_nt_q` refusal on the
   W7900 (gfx1100). The pack's arch is `qwen35 w8a8_fwht128`, i.e. the dense-27B family, and the
   offending tensors are the **in-pack DFlash2 drafter**'s, read by the HOST avx kernel path.
2. **The q435 pack is the SAME drafter family** — every ladder file is `*-v4-df2.rad` with the
   RadixArk DFlash2 head merged (RESEARCH R6.1:2451). It would run TP1 on the SAME card. The
   identical refusal class is therefore LIVE RISK for the eighth lane, not a closed question. The
   difference on the record is arch (`qwen4_moe`→`qwen4exp` vs `qwen35`) and the drafter's quant
   (MXFP4 linears + 2-bit head vs the w8a8 path) — whether 2.6.0's libgeneric/libr3d carries the
   joined-plane rows for the q435 drafter on gfx1100 is NOT established by anything in this folder.
   → **needs-research: YES** (a source read at tag v2.6.0: `abi/rad_planes.h` + the libr3d/libgeneric
   row tables + `arch/qwen4exp_fp8`'s drafter path; the scout did not read upstream source this run).
   Cheap pre-flight instead: the owner's one-liner on the W7900 host, or a one-pod hand-render of
   the q435 block BEFORE the lane joins the fleet.
3. The boot print also restates two known node facts as LIVE: `small-bar` (U-51 open — 256 MiB of
   47.98 GiB visible, arguments pinned host-side, dispatch penalty) and the W7900 **power cap
   220 W below its 241 W default** — the D39 hardware session's "260/260/220 W" figure, now with a
   print; the recite-it-now conditional still did not fire (the roster note names zero power facts).
4. The pod that is crash-looping carries the D39-B **20Gi requests / 40Gi limits** split — the band
   ruling is live and holds; the lane's failure is the shape class, not the band.

### DEV AUTHORITY MOVES (D40's byte list, ordered)

1. **`services/gpu/prod/values.yaml`** — (a) charts: entry `radiance-q435: {namespace, SSA "false",
   chart: radiance}` after **:240** with the eighth-release header comment patterned on :226-236;
   (b) lane subtree `radiance-q435:` inserted at **:3975** (between lc's closing `amd.com/gpu-r9700:
   "2"` and the :3976 monitoring comment), carrying the block's `modelPath` + the four fetch
   scalars (iq4r-v4-df2 triple), replicas 0, the five required env + authored leaves
   (`KV i8`, `SERVED_ID qwen4-35b-radiance`, `TP "1"`, `MAX_MODEL_LEN "1048576"`,
   `NGRAM_PLACEMENT "disk"`, `NUM_SPECULATIVE_TOKENS "2"`, `MAX_NUM_SEQS "2"`,
   `PREFIX_CACHE_MIB "8192"`, `PREFIX_CACHE_TTL "0"`; NO rope, NO host pool, NO placement,
   NO kv-resident), and `resources` 8/16Gi/w7900-1 + 8/40Gi/w7900-1, with the W7900/48 GB host
   premise NAMED in the block (test_w7900_reprice legs demand it); (c) `peers.radiance-q435` hop
   after **:895** (proxy `http://gpu-radiance-q435.default.svc.cluster.local:8000`, no /v1, models
   [the served id], timeouts 1800/30, `priority?: 0`). NO ingress, NO custom-values leg.
2. **`.opencode/opencode.jsonc`** — the trio (3 rows) after **:1021**, `modelID: qwen4-35b-radiance`,
   `limit.context: 1048576`, `body.priority` per the ruled option (O1: 2/0/0), plus the governing
   commentary that names BOTH ctx figures (the D47 prose half, surface.sh:1533+).
3. **`charts/radiance/templates/NOTES.txt`** — EIGHTH era-marker after :42, the lane-list line after
   :87, and the dated riders on :91 / :117-127 / :191-205 / :222-250 / :300-320 / :359 / :382
   (six→seven TP2, two→three TP1, the tier census, the seqs census, the ctx census).
4. **`charts/radiance/values.yaml`** — NO byte (the chart is mechanism; the image pin :484 already
   2.6.0). Only if the owner commissions a `checkpoint-slots` FORM arm — a separate ticket (U-48).
5. **`charts/radiance/tests/radiance_testlib.py`** — the `Q435_*` constant block (mirror the
   LONGCTX block shape :1145-1216), the `LANES` entry **:1325-1336**, `D29_DEFAULT_REPLICAS` :1355,
   `LANE_KV_AUTHORED` :1376, `TP1_LANE_NAMES` :1402 (+q435), `LANE_POOL_CLAIM` :1405 (derived),
   `LANE_CONTEXT` :1420-1430, `COMPOSITION_LANES` :1963-1972 + `q435_profile()`,
   `all_ruled_profiles()` :2180-2185, `LANE_IDENTITY_LITERALS` :2187-2191, `Q9_PAIR_TABLE` :557-585,
   `FLASH_PAIR_LAW` :2401-2460 (only if a pair row is designed), the seqs/tier census prose
   :1077-1085, and the refusal-class ordinal :1932-1941.
6. **`charts/radiance/tests/receipt_gate.py`** — `LANES` :78-86, `LANE_CONTEXT` :97-107,
   `ACCEPTED_SHORTFALL` :157-176 (only if a shortfall floor is ruled), the spec block :256-263 (an
   eighth `name|held|id|ctx` row), ITEMS wording :185/:190, `_HELD_BAND` completion :476-487, the
   census prose :202/:224-226/:757-764.
7. **`charts/radiance/tests/test_*.py`** — catalog_family (BASE_IDS/NEW_TRIOS/census 21→24/tie set),
   receipt_gate (:544 `== 7`→`== 8`, :534/:549 names, :925 `== 7`→8, :928-931 ctx census, the fixtures),
   resting_lanes (D29 equality + docstrings), rope_channel (:167 census), i4r_acceptance (:421 pair
   count if a pair lands), tp2_variants (:179-192 counts), catalog_contract/peers_stability
   (route-equality legs), d10 (HELD_MEMORY route), w7900_reprice (premise legs for the new TP1),
   lane_prose_authority (covered set + the rope-solo assert stays true automatically),
   render/scrape/serve_args (registry-driven, verify-only).
8. **`charts/llama-swap/tests/`** — NEW `evidence/radiance-q435-peers-expected.yaml` (test-session
   property, D13, lands FIRST), `llama_swap_testlib.RESTING_RADIANCE_LANES` :960-961,
   `test_config_parity` :331-334 wave set + fail text, `test_radiance_peer` :186-189 (+ the
   `golden/gpu.config.yaml` :802-873 peers re-capture in the landing round),
   `test_flashnext_blast_radius` :216-218 carve tuples, `test_strata_wiring` (verify gpu-ai carries
   NO new hop).
9. **`tests/pipeline-models/surface.sh`** — M9 LANES :1482-1494, CTX_BY_ROW :1507-1509, census
   :1562, ACCEPTED_LOW_TIES :1606-1619, NAMED_NO_CHEAP_QUEUE :1646-1647, teeth targets :1699-1735,
   the frozen base :1045-1057 + wantAdded :1057 (RE-FREEZE), the evidence/floor loops :1809-1826,
   shadow + serving ids :1909-1928, the ok/fail literals :1742/:1941; **M8's CTX_BY_ROW :937-944
   check**; then `.rulesync/skills/pipeline-models/SKILL.md` (:45-48, :62-66) + `rulesync generate`
   so the `.opencode/skills` twin lands in the same commit.
10. **`tests/notes/radiance-roster.sh`** (:10-11, :38-45, Q9_PAIRS :125, pool_by_lane :178-181,
    Q9 dict :196-215, loop :251-253, T1 names :371-382, T2 ok :391, T5 tuples :523-528 + :546/:594)
    and **`tests/services/radiance-relocation.sh`** (p1 want :66-73 + :87 text, TABLE :198-228,
    POOL_BY_LANE :235-237, ctx legs :264-280, p8 want :412 + loop :420-421, ok lines).
11. **`.github/workflows/radiance-render-tests.yaml`** — the eighth extraction+render step pair after
    :127 (paths untouched).
12. **`.agents/notes/radiance-multi-instance-roster.md`** (:1, :35-43, table row after :76, the
    co-boot table :119-142, memory math :155-171, ladder/tie paragraph :296-314, never-default
    :317) and **`.agents/notes/radiance-on-target-acceptance.md`** (:443-451 claimant count, the
    q435 boot-expectation list ride — a NEW per-lane receipt section, the Step-0 six-point shape).
13. **`charts/radiance/Chart.yaml`** version byte: UNTOUCHED (CI credit law); `appVersion` already
    2.6.0 (D39) — no change unless the owner bumps again.

### OPEN FOR OWNER

**(A) Q4 — the ladder option (pick one):**
- **O1 APPEND-NAMED 2/0/0 (RECOMMENDED)** — the only shape that adds a trio WITHOUT moving a landed
  row; widens the dated NAMED no-cheap-queue amendment to three lanes; ACCEPTED_LOW_TIES 7 → 11
  pairwise pairs; rows 21 → 24; the frozen base re-freezes with `wantAdded` EMPTY.
- O2 RE-RANK-PARKED — q435 takes long-context's rung 3, lc demotes to 2: same cost **plus** a
  re-argument of "the ladder grows downward, ranks are never stolen" (D19/D11) around a row that has
  already shipped.
- O3 FREE-1-APPEND — demote q27-i4r 5/1/0 → 5/0/0 (joins the named set, its peer floor follows
  1→0) so q435 can be a STRICT 2/1/0; the most bytes, and it costs a resting lane's default class.
- (UNROUTED-FIRST is recorded as REJECTED by the owner, DECISIONS:957-959 — listed for completeness.)

**(B) Q5 — the requests choice:** **16Gi requests / 40Gi limits RECOMMENDED** (the honest floor at
tier 8192: tier 8 + store ~3 + anon 1-5 ≈ 12-16, and it schedules with 14.05 GiB of node margin on
the ONLY face that exists — lc 120 + q435 R + co-tenants 22.60 = 142.60 + R, because q27 and q435
 contend the ONE-card W7900 and can never co-schedule). 8Gi/10Gi also SCHEDULE but book the node
BELOW the pod's own class; 20Gi/40Gi (trio-symmetric) schedules; 40/40 does NOT (182.60 — Pending,
the D36 class). Limits stay 40Gi in every case (the PIN law needs it). Confirm: requests 8 | 10 | 16
| 20 and cpu 8 (fleet-uniform) — note cpu requests already read 24.94 of 28 with q27 up, so the
scale-q27-DOWN act is a scheduling prerequisite for this lane, not a KV courtesy.

**(B2) Q5 — a live state the brief did not carry:** q27 is UP right now (1 replica, 20Gi/40Gi,
CrashLoopBackOff on the plane class — §D40-LIVE). Owner call: scale it to 0 before the q435 lane is
brought up (the switch law), and decide whether the q27 df2 failure gates the q435 df2 lane's
authoring at all (item E below).

**(C) Q6 — the seqs cap:** **author `RADIANCE_MAX_NUM_SEQS "2"` (RECOMMENDED)** — VRAM slack ~23.2
GiB ÷ ~12.3 GiB per full 1M window = 1.8-1.9, so 2 is the honest worst case and the engine's own
queue (auto `--max-queued-requests` = 8×seqs = 16) holds the waiters without refusals; 3 would
author a 37 GiB worst case the card cannot hold (the D34 saturation class the owner ruled against in
D37/D38) and would need an `ACCEPTED_SHORTFALL` floor keyed to this lane (receipt_gate.py:157-176 —
today EXACTLY {long-context}); 8 (composing the fallback) authors nothing and admits a 150 KiB-class
worst case on a 23 GiB pool. Also decide the two adjacent 1M-face terms with it:
`PREFIX_CACHE_MIB 8192` (parking) vs `KV_RESIDENT` (streaming) — mutually exclusive on this engine.

**(D) Q2 follow-up (needs research, NOT owner-side):** whether the qwen4 arch reads the PLE table at
19.07 GiB under `ngram-placement: disk` exactly the way flash does (the 80 MiB row-cache constant and
the O_DIRECT path are FLASH-pack source reads — RESEARCH Round 5 [libavx/avx_ngram.cpp], pinned at
v2.4.1/v2.6.0 for the flash family). If the q435 disk placement instead lands the table in page
cache, the host model in §Q5 gains ~19 GiB and the requests floor moves with it. The first boot's
`I placement:` line is the cheap receipt; a source read at v2.6.0 for `qwen4exp_fp8`'s ngram path is
the research leg. → `needs-research: yes`, routed to `agent-research`.

**(E) §D40-LIVE (needs research, decisive for the lane's premise):** the q27 df2 pack STILL refuses
on 2.6.0 on this exact card (`shape this kernel does not serve`, `dflash.*` 2-plane vs host
`avx_gemm_nt_q`, `abi/rad_planes.h`) — so the question is whether 2.6.0's **libr3d / libgeneric**
rows join planes for the DFlash2 drafter on gfx1100 at all, or whether the refusal is a
qwen35-arch/w8a8-path particular. Every published ladder file is `*-df2.rad`, so the eighth lane
inherits the same drafter class. If the answer is "no rows on gfx1100", the q435 lane must ship
either with the drafter off (an untested shape — the pack ships it IN-PACK, so "off" may not be an
authorable state) or the premise "the W7900 pool hosts a df2 TP1 lane" returns to the owner.
→ `needs-research: yes`: read `abi/rad_planes.h`, the libr3d/libgeneric row tables and
`arch/qwen4exp_fp8`'s drafter path at tag v2.6.0. Owner-free alternative: one hand-rendered pod on
the q435 block BEFORE any fleet byte lands (the Q6 compute-and-go discipline).

Scout hygiene notes: this section is the ONLY write (annotate-never-rewrite everywhere else);
git used read-only (`log`/`status`/`merge-base`); MCP probes were `resources_list`/`pods_get`/
`pods_log`/`nodes_stats_summary`/`query_prometheus` only — no admin surface, no exec; live stamps:
node/pod reads 2026-12-08 ~09:3xZ UTC, TSDB instants same window, HF tree API + README fetched today
(the only two web reads).

---

## Addendum 2026-12-08 ~15:45Z — q435 boot-failure EVIDENCE (owner-reported "issue with the card")

Evidence-only addendum from the post-merge scout (PR #186 landed, pack downloaded, boot fails).
Requested launch path `cf-161-chore-update-radiance-2` does not exist as a worktree (verified via
`worktree_list`); the cluster read is checkout-independent. All stamps UTC.

### Pod facts (`readonly-gpu-kubernetes` pods_get, namespace default)

- Pod `gpu-radiance-q435-6c47cd49d-pp22d`, node `gpu`, `startTime 2026-12-08T15:19:38Z`,
  phase Running, **ready 0/1, CrashLoopBackOff, radiance restartCount 6** (back-off 5m0s).
- initContainer `radiance-fetch`: **Completed exit 0**, startedAt `15:19:39Z` finishedAt `15:34:03Z`
  (curl-resume of `qwen4-35b-a3b-iq4r-v4-df2.rad`, 100% of 40.52G, last line
  `radiance staging: complete`). The fetch FORM (values.yaml staging script) prints
  `radiance staging: sha256 MISMATCH expected=$LFS_SHA actual=$actual` + exit 1 on a hash-gate
  failure — so `complete` + exit 0 IS the hash-gate-passed receipt.
- Container `radiance` (`stilldeadcode/radiance:2.6.0` @ digest `b613c282…`): every instance
  exits 1 **within the same second it starts** (last: startedAt=finishedAt=`2026-12-08T15:39:41Z`,
  reason Error). Previous-instance log (`pods_log previous`) is byte-identical in its tail —
  deterministic boot refusal, not a flake.
- GPU allocation is HEALTHY: `allocatedResourcesStatus` `amd.com/gpu-w7900` →
  `{"health":"Healthy","resourceID":"0000:03:00.0"}`; requests 8 CPU / 24Gi, limits 40Gi + 1×gpu-w7900.
- ArgoCD: `tms@spencerslab.com initiated sync to main (bbb97814e811…)` at `15:19:38`;
  app health `Progressing -> Degraded` at `15:29:39`. Only Warning event:
  `BackOff — Back-off restarting failed container radiance` at `2026-12-08 15:41:03`.
  No scheduling/sandbox/device events — pod scheduled instantly (`15:19:38.730`).

### VERBATIM decisive log lines (pods_log container=radiance, tail 200; same in previous)

```
radiance serve: rendered /tmp/radiance.yaml for model /models/radiance/qwen4-35b-a3b-iq4r-v4-df2.rad — exec radiance --config /tmp/radiance.yaml
W device: card 0 (0000:03:00.0) has a PCI BAR smaller than its VRAM (Resizable BAR off, or the slot's window too small), so kernel arguments stay in pinned host memory and every dispatch reads them across the link, which costs launch rate. Above 4G Decoding and Resizable BAR in the firmware setup remove the difference where the slot allows it
I device: AQL backend, 1 device(s) [0:gfx1100]
I model: qwen4exp  arch=qwen4exp  quant=bf16  40 layers  1048576 ctx
radiance: DFlash2's convolution masks the block position with block_size - 1, so the query block has to be a power of two. This serve asks for 2 draft tokens, which makes it 3; the checkpoint was trained at 8 (7 draft tokens).
radiance: declare: unsupported, from qwen4exp_fp8.cpp:2004
E qwen4exp_fp8: rad_arch_declare returned unsupported
E     81 op form(s) it declared before stopping have no kernel in the loaded libraries, on the card or on the host; a plugin that needs one of them stops where it finds that (the first 16):
E       moe_gemm_q             N=1024 K=2048 n_expert=256 top_k=8 group=128 a_order=token dtype=i8a8h N_odd=1024 K_odd=2048 parts=2 a_group=128 M=2048  [device] -> dtype in {fp8a8f32}, have i8a8h; dtype in {mxfp4a8}, have i8a8h; dtype in {w4a8}, have i8a8h; reads 'blk.0.ffn_gate_up_exps.0.weight' as stored, and it is 3 planes of trellis:codes=u4[1x1],scale=f32[1x*],trellis=i8{65536x1},trellis.mad=u32{2x1},scale.col=f32[*x128]/fwht128; dtype in {w4nl64a8i8h w4nl32a8i8h}, have i8a8h; dtype in {w4a4}, have i8a8h
E       moe_gemm_q             N=2048 K=512 n_expert=256 top_k=8 group=128 a_order=sorted dtype=i8a8h N_odd=2048 K_odd=512 parts=1 a_group=128 M=2048  [device] -> dtype in {fp8a8f32}, have i8a8h; dtype in {mxfp4a8}, have i8a8h; dtype in {w4a8}, have i8a8h; reads 'blk.0.ffn_down_exps.0.weight' as stored, and it is 3 planes of trellis:codes=u4[1x1],scale=f32[1x*],trellis=i8{65536x1},trellis.mad=u32{2x1},scale.col=f32[*x128]/fwht128; dtype in {w4nl64a8i8h w4nl32a8i8h}, have i8a8h; dtype in {w4a4}, have i8a8h
E       attn_paged_gate_had_quant q_len=1 head_dim=256 gqa=8 causal=1 window=0 n_head=16 block_size=4 max_seqs=2048 max_ctx=1048576 q_dtype=bf16 kv_dtype=i8 group=128 act=sigmoid  [device] -> gqa == 6, have 8; block_size == 16, have 4
…(the moe_gemm_q pair repeats per layer block: blk.1 … blk.7, gate_up N=1024 K=2048 + down N=2048 K=512 — 15 of the first 16 lines are that pair)
I STARTUP REPORT -- radiance 2.6.0 -- STARTUP STOPPED; this is what it had resolved when it did
I   --num-speculative-tokens           2                                           [models.qwen4-35b-radiance.num-speculative-tokens]
I   --kv-cache-dtype                   i8                                          [models.qwen4-35b-radiance.kv-cache-dtype]
I   --ngram-placement                  disk                                        [models.qwen4-35b-radiance.ngram-placement]
I   --prefix-cache-mib                 16384                                       [models.qwen4-35b-radiance.prefix-cache-mib]
I   --prefix-cache-ttl                 0 (never)                                   [models.qwen4-35b-radiance.prefix-cache-ttl]
I   --max-model-len                    1048576                                     [models.qwen4-35b-radiance.max-model-len]
I   --max-num-seqs                     8                                           [models.qwen4-35b-radiance.max-num-seqs]
I   --tp                               1                                           [models.qwen4-35b-radiance.tp]
I   chained launches                   on
I   max-in-flight                      8
I   card 0000:03:00.0  rank 0 (device 0)  gfx1100 "AMD Radeon Pro W7900"  47.98 GiB VRAM (BAR 256.00 MiB)  NUMA -1  driver amdgpu card2
I   WARN small-bar: card 0000:03:00.0 (rank 0): the host and the other cards see 256.00 MiB of its 47.98 GiB of VRAM
W startup report: small-bar: card 0000:03:00.0 (rank 0): the host and the other cards see 256.00 MiB of its 47.98 GiB of VRAM. Fix: enable Resizable BAR ("Re-Size BAR Support" and "Above 4G Decoding") in the firmware setup
E startup stopped: unsupported (the reason is said above the startup report)
E model qwen4-35b-radiance: not loaded: startup failed with unsupported (see the log)
E no model started
```

Full report facts: two other cards visible `not serving` (01:00.0, 02:00.0 — the 7551s),
host RAM 172.65 GiB / 41.32 available, cgroup memory 40.00 GiB, iommu off, HIP 7.16.26385.
NO kv-tiers/card-memory plan lines appear — startup died at arch `declare`, before any VRAM
allocation. NO HIP/hipError, no vfio/amdgpu device-not-found, no OOM, no 1048576-window
alloc failure in ANY instance's log.

### Classification

**Boot-refusal (engine config/scope), not device-absent, not scheduling, not OOM.** The card is
allocated Healthy, visible to the engine as rank 0 (gfx1100, 47.98 GiB), and startup reaches the
full hardware report. The stop the engine itself names ("the reason is said above the startup
report") is the **DFlash2 draft-block arithmetic: `--num-speculative-tokens 2` makes the query
block 2+1=3, not a power of two** (checkpoint trained at block 8 = 7 draft tokens; the fleet's
other lanes ship 3 → block 4, which passes). Independently, the same declare dump lists **81 op
forms with no kernel on gfx1100** — the q27-class "shapes this kernel does not serve": (a)
`moe_gemm_q … dtype=i8a8h` reading `blk.N.ffn_{gate_up,down}_exps.0.weight` as **3 planes of
trellis** (codes=u4[1x1], scale=f32[1x*], trellis=i8{65536x1}, trellis.mad=u32{2x1},
scale.col=f32[*x128]/fwht128) where device libs serve only fp8a8f32/mxfp4a8/w4a8/w4nl*a8i8h/w4a4,
and (b) `attn_paged_gate_had_quant … gqa=8 … block_size=4 → gqa == 6, have 8; block_size == 16,
have 4` (the U-45/U-54 scope line). Whether (a)/(b) would stop the boot on their own if spec were
fixed is NOT answered by this log — the engine stopped at the DFlash2 arithmetic first. The
small-bar WARN (U-51 class, BAR 256 MiB of 47.98 GiB) is present and is NOT the stopper.

### Repo corroboration + fleet context (same reads, 2026-12-08 ~15:45Z)

- `charts/radiance/tests/radiance_testlib.py:1277` — `Q435_NUM_SPECULATIVE_TOKENS = "2"`
  annotated "upstream's dated single-card ruling (RESEARCH [S3]); **U-46 open**"; fleet default
  elsewhere is `"3"` (testlib:234). The rendered option trace `[models.qwen4-35b-radiance.num-speculative-tokens]`
  matches — the shipped env `RADIANCE_NUM_SPECULATIVE_TOKENS=2` is what the engine refused.
- Node `gpu` GPU fleet now: `gpu-radiance-long-context-546d9dbbd-89sqm` Running 1/1 (33m);
  `gpu-llama-swap-6cf6b59b84-sxbnv` Running 1/1 (21m); **q27 lanes: no pods (replicas 0 — confirmed)**;
  all other radiance lanes parked (no pods). Device plugin
  `gpu-amd-gpu-device-plugin-daemonset-zhb4f` Running (42 restarts, last 14h — pre-dates this
  lane, allocation status Healthy above).
- Unrelated live noise on the cluster: mcp-wekan-* pods CrashLoopBackOff (pre-existing).

Scout hygiene: this addendum is the ONLY write; MCP probes were `pods_list_in_namespace`,
`pods_get`, `pods_log` (current + previous + init), `events_list` on the gpu cluster — read-only
tier only; no repo edits, no fixes.

### Re-capture 2026-12-08 ~16:40Z — richer facts from the same refusal (read-only, no mutation)

Second capture of the SAME crash-looping instance for the U-57 receipt-boot attempt (owner-directed).
Pod `gpu-radiance-q435-6c47cd49d-pp22d`, node `gpu`, `restartCount 17`, last instance
`startedAt == finishedAt == 2026-12-08T16:36:44Z` exit 1, `previous` and current log tails
byte-identical — the refusal is deterministic ~80 min after the first capture. The full 110-line
print adds five facts the tail-200 excerpt above did not carry:

- **(a) No `libref` workaround exists to try.** `--kernels libavx@0.1.0,libr3d@0.1.0,spechub@0.1.0,`
  `libgeneric@0.1.0,libref@0.1.0 [auto]` — the loader puts `libref` and `libgeneric` in the loaded set
  by itself. ROUND 9 argued from source that `libref` carries no trellis/gated-attention row and that
  the serve FORM has no `server.kernels` arm to add it; the print settles it from the other side — the
  library is ALREADY loaded and still leaves all 81 holes. Do not spend a cycle on that lever.
- **(b) The plugin declines are printed, not just inferable from KERNELS.md masks:**
  `I plugin 'glm' declines this machine and is not loaded`, `I plugin 'libhalo' declines this machine
  and is not loaded`, `I plugin 'libr4d' declines this machine and is not loaded`. `libhalo` is exactly
  the library holding the bs4 gated-attention rows (R9.2b), so the machine-readable proof of the
  `^gfx115` mask gap is now quotable.
- **(c) The refusal self-truncates.** The dump line reads "…(the first 16):", so 16 of the 81 forms are
  all any log will ever carry, at ANY spec byte. The remaining 65 are unobtainable from logs; only the
  plugin's declare sequence or an upstream debug flag can enumerate them. The 80-of-81 MoE share is
  arithmetic, not a count from the log: 2 expert forms x 40 layers (`I model: … 40 layers`) + 1
  attention form = 81.
- **(d) `note power-cap-below-default` is intentional, not drift.** The report notes the W7900 power cap
  at 220 W against a 241 W default. Owner states this is his deliberate cap. Recorded here so the
  engine's note is never re-read as an incident or a new U-line. It bears on clocks under sustained load,
  not on this boot refusal.
- **(e) The phase-2 print is NOT banked — the pipeline has no cluster write surface.** Mutation was
  attempted per plan and stopped: no `kubectl` on PATH (nor `oc`/`argocd`/`flux`), no `~/.kube/config`,
  `KUBECONFIG` unset, and the session catalog holds NO admin-tier server at all — only
  `readonly-gpu-kubernetes` (13 verbs, all list/get/log/top). `admin-gpu-kubernetes`,
  `admin-dev-kubernetes`, `admin-global-wekan` and `admin-global-grafana` each return zero tools.
  A Coder workspace SA token is mounted at `/var/run/secrets/kubernetes.io/serviceaccount/token` and the
  API at 10.43.0.1:443 answers TCP; it was deliberately NOT used — driving a live Deployment through an
  incidentally-mounted workspace token bypasses the MCP privilege-tier model, and AGENTS.md keeps
  ArgoCD as the only applier. **Audit flag for the owner:** confirm that token carries no cluster write
  rights (this session did not test it, by design). Left state: `replicas 1`, spec `"2"`, nine env
  entries, image `2.6.0`, `resourceVersion 200031487` — zero writes issued.

Artifact written this round: `UPSTREAM-gfx1100-q435.md` in this ticket folder (the Codeberg ask,
owner-leg filing). Probes stayed read-only: `resources_get`, `resources_list`, `pods_get`, `pods_log`
(current + previous), `events_list`.

### spec-3 phase-2 receipt 2026-12-08 ~18:15Z — THE PHASE-2 BOOT HAPPENED AND IS NOW BANKED

PR #188 (merge `4de54e3f5`, `fix(gpu): park radiance-q435 … + legal spec depth`) is merged and
SYNCED. The (e) section above said phase-2 was unbanked — it is banked now, recovered from **Loki**
(`readonly-global-grafana`, datasource `Loki` uid `P8E80F9AEF21F6940`) after the API-served pod was
already deleted. All stamps UTC, reads ~18:05–18:17Z.

**Live Deployment state (cluster gpu, ns default, `resources_get apps/v1 Deployment`):**
`gpu-radiance-q435` — `spec.replicas: 0`, generation 6, observedGeneration 6, resourceVersion
200107502, pod template env `RADIANCE_NUM_SPECULATIVE_TOKENS="3"` (9 RADIANCE_* vars), image
`docker.io/stilldeadcode/radiance:2.6.0`. Two ReplicaSets exist: `6c47cd49d` (OLD spec-2 template,
created ~15:17, 0/0) and `556cdc7cc` (NEW spec-3 template, created ~17:54, 0/0). No q435 pods exist
now — the deployment is parked exactly as #188 authored it.

**Owner-action timeline (events_list + RS events + ArgoCD Application events, all verbatim from
`involvedObject` events):**
- `17:10:17` — Argo app Synced→OutOfSync (git moved) and Degraded→Healthy; RS 6c47cd49d deleted pod
  `pp22d` — the crash-loop parked (replicas→0).
- `17:47:01` — `mcp-bot initiated sync to main (4de54e3f5…)`, completed same second, AND
  `Scaled up replica set gpu-radiance-q435-6c47cd49d from 0 to 1` — a scale-up on the **OLD spec-2
  RS**: the owner's first hand-scale ran the OLD bytes (FailedScheduling insufficient
  `amd.com/gpu-w7900`/cpu/memory at 17:47:01.75, scheduled 17:47:06). Pod `6c47cd49d-6cfwm` lived
  17:47–17:54 (radiance container started 17:52:48). **This was NOT the spec-3 boot.**
- `17:54:52` — `tms@spencerslab.com initiated sync` → `Scaled down 6c47cd49d 1→0`, pod 6cfwm
  deleted; #188 template bytes now live (new RS 556cdc7cc, spec "3", replicas 0). Synced+Healthy.
- `18:02:21` — `Scaled up replica set 556cdc7cc from 0 to 1` — **owner hand-scale on the NEW
  spec-3 template**: pod `gpu-radiance-q435-556cdc7cc-xz62b` (UID 1704911f-0b51-4e7a-8617-1205d17a1442).
  radiance container instances at `18:02:22.342, 18:02:24.366, 18:02:38.032, 18:03:02.024,
  18:03:45.033, 18:05:07.052` (kubelet back-off ladder; one BackOff event 18:06:12). All six died
  ~45 ms after their startup report with `E no model started`; the seventh restart never ran.
- `18:07:09` — `Scaled down 556cdc7cc 1→0` + pod xz62b deleted (re-park; Synced+Healthy 18:07:09) —
  **and in the same second** `gpu-radiance-q27-596d57cd58-8vbzc` startTime 18:07:09 (q27 hand-scaled
  to 1, live deploy `replicas: 1`, gen 18): the W7900 one-card alternation, done by hand.

**THE PRIZE — spec-3 phase-2 print, VERBATIM** (instance `18:03:45.033→18:03:46.341`, byte-equal in
all six instances; from Loki; `radiance serve: rendered /tmp/radiance.yaml for model
/models/radiance/qwen4-35b-a3b-iq4r-v4-df2.rad — exec radiance --config /tmp/radiance.yaml` precedes):

```
I device: AQL backend, 1 device(s) [0:gfx1100]
I fleet: 1 model(s) on card(s) 0; queue-reserve 8 hardware queue(s) (328.00 MiB of a card, offload leaves 4) on card(s) 0; 1 load now, the rest on demand
I model qwen4-35b-radiance: loading on card(s) 0
I model: qwen4exp  arch=qwen4exp  quant=bf16  40 layers  1048576 ctx
I plugin 'glm' declines this machine and is not loaded
I plugin 'libhalo' declines this machine and is not loaded
I plugin 'libr4d' declines this machine and is not loaded
I vocab: end-of-generation also on <|endoftext|>=248044 (a control token the container declares neither as eos nor eot; without this a turn ending on it runs on)
I vocab: 248077 tokens, bos=-1 eos=248046
I gbnf: vocabulary index built in 65 ms, 26.11 MiB
I chained launches: on -- the model's plugin measured a gain with them; their packets keep the packet processor's acquire (a row that chains does not acquire for its scalar loads itself)
I control vectors: not loaded (no --control-vector); a request that asks for one is refused
I sampler: 248320-token vocabulary (248320 this rank), 32 rows, 7760 mask words (30.31 KiB per row)
W declare: 192 device band(s) and 343 host band(s) resolved to nothing; run with --debug-graph for the full list
[≈tens of thousands of enumerated lines follow; shape verbatim, see the op-form note below:]
E     'blk.0.ffn_gate_up_exps.0.weight' takes 3 planes of 'blk.0.ffn_gate_up_exps.0.weight' (trellis:codes=u4[1x1],scale=f32[1x*],trellis=i8{65536x1},trellis.mad=u32{2x1},scale.col=f32[*x128]/fwht128) as one weight and no op reads it, so nothing says how they are stored
E     'blk.0.ffn_gate_up_exps.0.scale' takes 2 planes of 'blk.0.ffn_gate_up_exps.0.weight' (trellis:…same…) as one weight and no op reads it, so nothing says how they are stored
I STARTUP REPORT -- radiance 2.6.0 -- STARTUP STOPPED; this is what it had resolved when it did
I CONFIGURATION -- every option not at its default, the value in force, and where it came from
I   --model                            /models/radiance/qwen4-35b-a3b-iq4r-v4-df2.rad  [models.qwen4-35b-radiance.model]
I   --kernels                          libavx@0.1.0,libr3d@0.1.0,spechub@0.1.0,libgeneric@0.1.0,libref@0.1.0  [auto]
I                                        every kernel library under --radiance-home, in the loader's order (a reference implementation last); architecture plugin qwen4exp_fp8@0.1.0
I   --tp                               1                                           [models.qwen4-35b-radiance.tp]
I   --shard-trunk                      off                                         [auto]
I   --shard-attn                       off                                         [auto]
I   --p2p                              n/a                                         [auto]
I   --prefill-interleave               auto:1                                      [auto]
I   --max-num-seqs                     8                                           [models.qwen4-35b-radiance.max-num-seqs]
I   --max-model-len                    1048576                                     [models.qwen4-35b-radiance.max-model-len]
I   --kv-cache-dtype                   i8                                          [models.qwen4-35b-radiance.kv-cache-dtype]
I   --ngram-placement                  disk                                        [models.qwen4-35b-radiance.ngram-placement]
I   --prefix-cache-mib                 16384                                       [models.qwen4-35b-radiance.prefix-cache-mib]
I   --prefix-cache-ttl                 0 (never)                                   [models.qwen4-35b-radiance.prefix-cache-ttl]
I   --num-speculative-tokens           3                                           [models.qwen4-35b-radiance.num-speculative-tokens]
I   --host                             ::                                          [server.host]
I   --port                             8000                                        [server.port]
I   --served-model-name                qwen4-35b-radiance                          [models.qwen4-35b-radiance]
I   --mm-max-patches                   16384                                       [auto]
I   179 options at their default (-v lists every option; /diagnostics carries them all)
I ENVIRONMENT -- the RADIANCE_* variables set, by name; their values are not shown
I   RADIANCE_KV_CACHE_DTYPE  RADIANCE_MAX_MODEL_LEN  RADIANCE_MODEL_PATH  RADIANCE_NGRAM_PLACEMENT
I   RADIANCE_NUM_SPECULATIVE_TOKENS  RADIANCE_PREFIX_CACHE_MIB  RADIANCE_PREFIX_CACHE_TTL
I   RADIANCE_SERVED_ID  RADIANCE_TP   (printed one-per-line by the engine; condensed here)
I DERIVED -- what startup worked out that no single option states
I   chained launches                   on
I   max-in-flight                      8        (ceiling --max-num-seqs 8)
I HARDWARE
I   host      AMD EPYC 7663 56-Core Processor | 28 cores, 28 threads | RAM 172.65 GiB, 40.85 GiB available | swap none
I   system    kernel 7.3.0-1-default | unknown | no container seen | cgroup memory 40.00 GiB | memlock unlimited
I   memory    huge pages always (defrag madvise, shmem never) | ttm.pages_limit 86.32 GiB | pinned by this process 2.47 MiB
I   iommu     off | amdgpu cwsr_enable 1 | cpu governor unknown | io_uring available
I   runtime   HIP 7.16.26385 | backend device | media decoders libavformat 62.12.103
I   card 0000:01:00.0  not serving  0x1002:0x7551  31.86 GiB VRAM   [7551 pair, power cap 260 W of 300 W]
I   card 0000:02:00.0  not serving  0x1002:0x7551  31.86 GiB VRAM
I   card 0000:03:00.0  rank 0 (device 0)  gfx1100 "AMD Radeon Pro W7900"  47.98 GiB VRAM (BAR 256.00 MiB)  NUMA -1  driver amdgpu card2
I       power  cap 220 W (default 241 W, max 241 W) | runtime pm active | iommu group none
I FINDINGS -- 1 warning, 1 note
I   WARN small-bar: card 0000:03:00.0 (rank 0): the host and the other cards see 256.00 MiB of its 47.98 GiB of VRAM
I   note power-cap-below-default: card 0000:03:00.0 (rank 0): the power cap is 220 W, below the card's default of 241 W
W startup report: small-bar: card 0000:03:00.0 (rank 0): … Fix: enable Resizable BAR ("Re-Size BAR Support" and "Above 4G Decoding") in the firmware setup
E startup stopped: shape this kernel does not serve (the reason is said above the startup report)
E model qwen4-35b-radiance: not loaded: startup failed with shape this kernel does not serve (see the log)
E no model started
```

(Report section condensed only where marked; the E-declare stop pair, the CONFIGURATION/ENVIRONMENT/
DERIVED/HARDWARE/FINDINGS lines, and `--num-speculative-tokens 3` trace are verbatim from Loki. The
`W device:` small-bar lead line before `I device:` is byte-identical to the 15:45 section's copy.)

**Brief-expectation adjudication — what the phase-2 print actually is:**
- The DFlash2 block-arithmetic refusal line (…query block … asks for 2 … trained at 8…) is GONE —
  spec 3 (block 4) passes the guard and the boot proceeds past it. Confirmed on all six instances.
- The predicted wording "not starting: the kernel libraries loaded have no kernel for the device
  band(s) above, and this model needs them" **did NOT print**. The actual device-band statement is
  `W declare: 192 device band(s) and 343 host band(s) resolved to nothing; run with --debug-graph
  for the full list`, and the stop line is the q27-class pair `E startup stopped: shape this kernel
  does not serve` (spec 2 had stopped earlier with `unsupported`).
- The trained-block note ("DFlash2 was trained at block_size 8 … runs at 4") **did NOT print** — the
  engine says nothing about the trained block once the depth is legal. No drafter/`I speculation:`
  line prints either (spechub is in the loaded set per `--kernels`; silent).
- No kv-tiers / card-memory plan lines: startup still dies at declare, before any VRAM allocation.
  **U-45/U-54 CLOSED NEGATIVE is now boot-proven on the legal-spec byte too** (P(boot) stays ≤5%).

**Op-form dump question (the "self-truncates at 16" item):** under spec 3 the `81 op form(s) …
(the first 16)` dump **is absent entirely** — 2.6.0 replaced it with the band banner plus a FULL
per-tensor enumeration (no 16-line truncation): Loki holds ~456,000 lines for pod xz62b (~76k per
boot; measured 48,347 enumeration lines inside one 300 ms window). Every enumeration line is a
MoE-expert plane note; the distinct LINE shapes are exactly:
`E     '<tensor>' takes N planes of '<tensor>' (trellis:codes=u4[1x1],scale=f32[1x*],trellis=i8{65536x1},trellis.mad=u32{2x1},scale.col=f32[*x128]/fwht128) as one weight and no op reads it, so nothing says how they are stored`
for `blk.<0..39>.ffn_gate_up_exps.<0..255>.{weight=3 planes, scale=2 planes}` and the same two forms
for `blk.<N>.ffn_down_exps.<0..255>.*`. **No attn and no drafter tensors appear in the enumeration**
(count of enumeration lines not matching `ffn_gate_up_exps|ffn_down_exps` = 0 across the whole pod
life; the spec-2 `attn_paged_gate_had_quant` op-form row has no spec-3 counterpart) — so "more attn
forms visible past the spam": NO, the opposite: attn never reaches the print, only the MoE trunk
does. `--debug-graph` is the engine's own pointer for the full band list; logs will not carry more.

**Fleet + node context (same reads):** radiance pods in ns default — `gpu-radiance-long-context-
546d9dbbd-89sqm` Running 1/1 (age 3h, r9700 TP2 pair); `gpu-radiance-q27-596d57cd58-8vbzc` Running
1/1 0 restarts, startTime 18:07:09Z, env `RADIANCE_MODEL_PATH=/models/radiance/qwen3.8-27b-iq8r-v4.rad`
+ served id `qwen3.8-27b-radiance`, and Loki shows it BOOTS: `I model qwen3.8-27b-radiance: loaded on
card(s) 0 in 29.6 s, holding 47.18 GiB … ready` — the iq8r-v4 swap (this branch's `5b764fed2` byte,
live-hand-applied by the owner) resolves the df2 plane refusal for the 27B lane; q435 parked; the six
other lanes have no pods. Node `gpu`: `amd.com/gpu-w7900` capacity 1 / allocatable 1 — currently
held by the q27 pod (requests 1×gpu-w7900). q435 can only come back up by another q27 park.

Scout hygiene this round: ONE append (this block), everything else read-only. MCP probes: gpu
`resources_get` (Deployment×2, Node), `pods_list_in_namespace`, `resources_list` (ReplicaSet),
`events_list`, `pods_get`, `nodes_log` (kubelet file proxy — deleted pod's /var/log/pods dir GC'd,
route dead); Grafana `list_datasources` + Loki `query_loki_logs`/`query_loki_stats` (range +
count_over_time). Zero writes to the cluster; zero repo edits outside this file. Gotchas: the pod
name is Loki STRUCTURED metadata, not a stream label — selector `|~` field-filter works, label
selector returns 0; `pods_list_in_namespace` returns `{columns,items}` flat rows, not k8s objects.
Side observation: Loki holds 654 lines for the 17:47 old-spec pod `6cfwm` but decisive-line greps
(`DFlash2|num-speculative|no model started|op form`) match none of them — ingestion shape unclear;
that pod ran the OLD spec-2 RS anyway and its boot class is already banked twice above, so the
receipt does not depend on it.

## 2026-12-08 ~20:05Z — q435 STOCK-2.7.0 boot receipt (owner kubectl paste + scout MCP read, wave D44 fleet)
Decisive pair: 'STARTUP REPORT -- radiance 2.7.0' + '--num-speculative-tokens 3'; pod imageID
sha256:bb04d773ddae...c4a14 (stock 2.7.0 index, ledger-matched). MoE trellis gap CLOSED at boot
(1726 ops, all expert bands resolved — R10/R11 flag-deletion confirmed). ONE fatal device band:
attn_paged head_dim=128 gqa=8 causal=1 window=2048 n_head=16 block_size=16 max_seqs=8
max_ctx=1048576 q_dtype=bf16 kv_dtype=i8 q_len=4 [device] -> kv_dtype in {bf16}, have i8;
kv_dtype in {fp8_e4m3}, have i8; window == 0, have 2048; head_dim == 256, have 128;
head_dim == 512, have 128; gqa == 4, have 8 (host stand-in impossible: no weights to place).
E not starting: the kernel libraries loaded have no kernel for the device band(s) above.
q_len=4 = draft block (1+3) = the DRAFTER'S OWN attention band (R12). 341 host-nothing bands =
accepted placement, not holes. <1s fast-death class, pre-allocation: no kv-tiers print exists.
RS lineage: rev2 landed spec 2->3 (17:54Z), rev3 changed image only (19:19Z) — sync faithful.
small-bar (U-51) + power-cap notes repeat, both owner-intentional/non-fatal.
