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
