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
