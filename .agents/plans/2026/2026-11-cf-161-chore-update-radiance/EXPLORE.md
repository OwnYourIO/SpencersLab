# EXPLORE — cf-161 chore: Update Radiance (board card AD-161)

Scout grounding for the planner. Read-only; written incrementally — sections
filled from local repo reads first, best-effort live probes marked as such.

## 0. Sections (all filled)
- [x] 1. charts/radiance/ — image pin, GPU/device selection, lanes, launch args, KV flags
- [x] 2. charts/llama-swap/ — peers seams, catalog entries, priority ladder, matrix/groups, defaults, tests
- [x] 3. services/gpu/prod (+ gpu-ai) — appset entries + peers hops; serving cluster
- [x] 4. In-repo build vs external image (+ 4b: fp8_v4 lane on unmerged branch)
- [x] 5. Default-model surface (item 4 of the ask) — every default-model config site
- [x] 6. W7900 vs R9700 pin sites — exact node-label/resource/device lines
- [x] 7. Prior radiance tickets — one-line pointers
- [x] 8. Validation harness — scripts/goldens a plan's Commands can reuse
- [x] 9. Live cluster probes (best-effort) / NOT-grounded facts → planner/research questions

## 1. charts/radiance/

**What it is:** the StillDeadcode/radiance ENGINE chart (C++/HIP), ONE generic
shell (MECHANISM) — every lane's LANE DATA lives in the release roster blocks
in `services/gpu/prod/values.yaml` (post-cf-160; moved from `services/gpu-ai/…`).
NOT the magiccodingman vllm-radiance fork (charts/vllm) and NOT Strata
(`charts/radiance/values.yaml:1-7`, `templates/NOTES.txt:58-60`).

**Image/version pin (the "current radiance version" surface):**
- `charts/radiance/values.yaml:342-346` — `repository: docker.io/stilldeadcode/radiance`,
  `# renovate: datasource=docker depName=docker.io/stilldeadcode/radiance`,
  `tag: "1.17.0"`, pullPolicy IfNotPresent. Renovate-managed bump is the designed path.
- Digest ledger in comment (`values.yaml:347-360`): amd64 image manifest
  `sha256:6fb0e99b…`, tag index `sha256:c2acbaa3…` (D2 posture: digests-in-comment, no digest field).
- `charts/radiance/Chart.yaml:8` — `appVersion: "1.17.0"` (second place the version string lives).
- Init-container image (pack staging): `docker.io/curlimages/curl` tag `8.23.0` + own renovate comment + digest ledger — `values.yaml:446-456`.
- Owner's "2.3" belief = the Docker Hub `2.3.0` tag (2026-11-26) the stale Renovate branch pins; **live newest is `2.4.1` (2026-11-29)** (§9 probes). Version-target choice + 2.x flag-vocabulary survival = RESEARCH (§9.1/§9.2).

**KV-cache surface (the "current vs new smaller KV" knobs) — the serve compose FORM:**
- `charts/radiance/values.yaml:235-251` (`configMaps.radiance-fetch.data["serve.sh"]`):
  fixed spine `--model --served-model-name --port 8000 --host :: --max-num-seqs ${RADIANCE_MAX_NUM_SEQS:-8} --kv-cache-dtype ${RADIANCE_KV_CACHE_DTYPE:-fp8} --tp --max-model-len`.
  - **`--kv-cache-dtype` is the KV format flag; env channel `RADIANCE_KV_CACHE_DTYPE`, shipped fallback `fp8`** (`values.yaml:237`, fallback law `:224-230`).
  - The NEW smaller format seen in repo tests = `fp8_v4` (see §7 fp8v4-lane + §9): `charts/radiance/tests/test_resting_lanes.py:313` (`want["--kv-cache-dtype"] = "fp8_v4"`), `test_receipt_gate.py:52,84,155-177`.
- Optional env-fed arms (`values.yaml:239-248`): `RADIANCE_TP_WIRE→--tp-wire`, `RADIANCE_HOST_POOL_MIB→--host-pool-mib`, `RADIANCE_GPU_HEADROOM_MIB→--gpu-headroom-mib`, `RADIANCE_KV_RESIDENT→--kv-resident`, `RADIANCE_PREFIX_CACHE_MIB→--prefix-cache-mib`, `RADIANCE_PLACEMENT→--placement`, `RADIANCE_NGRAM_PLACEMENT→--ngram-placement`, `RADIANCE_NUM_SPECULATIVE_TOKENS→--num-speculative-tokens`, `RADIANCE_MAX_NUM_BATCHED_TOKENS→--max-num-batched-tokens`, `RADIANCE_CHECKPOINT_INTERVAL→--checkpoint-interval`. Absent-means-absent except max-num-seqs(8)/kv-cache-dtype(fp8).
- Profile law: every flag exactly once, extra flag as fatal as missing (`values.yaml:98-103`); suite executes the FORM against each block's env (`:1490-1496` of services file).

**Per-lane releases (roster blocks in `services/gpu/prod/values.yaml`):**
- `radiance:` block at `:1331` — flash-next **TP2**, UP replicas 1 (`:1466`), served id `qwen3.8-flash-next-radiance` (`:1532`), TP `2` + `--tp-wire wht6` (`:1533-1536`), ctx 262144 PROVISIONAL (`:1560-1561`), pack `qwen3.8-next-flash-fp8-iq4r-moe.rad` (`:1351`), env `:1528-1577` (placement expert_tiered, ngram disk, spec tokens 3, batched 2048, checkpoint 4096, prefix-cache 4096, host-pool 12288/rank), resources `:1615-1622` cpu 8 / mem 110Gi / `amd.com/gpu-r9700: "2"`. No `RADIANCE_KV_CACHE_DTYPE` env → rides the fp8 fallback.
- `radiance-q27:` block at `:1721` — 27B dense TP1 swap lane, rests 0; claim pair `amd.com/gpu-r9700: "1"` at `:1904/:1908` (also `:2057/:2061` belongs to flash-tp1 — see below).
- `radiance-flash-tp1:` at `:1925` — flash-next TP1 twin, rests 0; served id `qwen3.8-flash-next-radiance-tp1` (`:1995`); claim `amd.com/gpu-r9700: "1"` at `:2057/:2061`.
- `radiance-q27-tp2:` at `:2062` — 27B dense TP2, rests 0; served id `qwen3.8-27b-radiance-tp2` (`:2124`); claim `amd.com/gpu-r9700: "2"` at `:2167/:2171`.
- `radiance-q27-fp8v4` — **NOT on main**: grammar/tests only, values ride the unmerged fp8v4 branch (U-6): `tests/services/radiance-relocation.sh:12`, `tests/pipeline-models/surface.sh:1696-1703,1750-1755` ("the fp8v4 id appears on NO main serving authority… U-6 owns it"), `tests/notes/radiance-roster.sh:29-30,146-150`. Its ruled profile: `--kv-cache-dtype fp8_v4`, seqs 8 (`charts/radiance/tests/test_resting_lanes.py:303-328`). NOTES.txt:32-36 already lists it as the fifth lane.
- Lane table + claim math + memory math: `charts/radiance/templates/NOTES.txt:32-56` (TP2 claims both cards; at most one TP2 lane up; fn 110Gi pair; gpu-node 150 GB premise receipt-gated per cf-160 Q9, `services/gpu/prod/values.yaml:1431-1449`).

**GPU/device selection mechanics (chart-side):**
- No nodeSelector and no ROCR/HIP env in the chart; device claim arrives ONLY via the extended resource `amd.com/gpu-r9700` in each roster block's requests/limits pair (positive ADD, deep-merge law). Plugin `Allocate()` injects /dev/kfd + render nodes (`values.yaml:78-96`, `:561-564` absence is test-pinned).
- Pool name provenance: `charts/amd-gpu/values.yaml:32,36,48,60,207` — patched `amdgpu.ids` ConfigMap maps PCI 7551/C0 product string "r9700" → `amd.com/gpu-r9700` (pool count 2); `amd.com/gpu-8060s` = Strix APU rows; bare `amd.com/gpu` survives at count 0 on the named-pool node.
- securityContext: runAs 65532, supplementalGroups [486], seccomp Unconfined, cap drop ALL + IPC_LOCK (`values.yaml:291-327,420-434`).
- Recreate + 180 s grace; /health probes only; shm emptyDir 2Gi; models claim `existingClaim: llama-swap` (`values.yaml:329-564`).

## 2. charts/llama-swap/

**Chart (`charts/llama-swap/values.yaml`, 2554 lines):** `domain:` :1, `modelsPvcSize: 300Gi` :10,
`config:` :13-963 = the llama-swap config FORM: healthCheckTimeout 3600 (:20), `apiKeys: []` (:43),
`globalTTL: 0` (:46), macros (:52 — `flash-and-q8` carries the llama.cpp-side `--cache-type-k/v q8_0`,
`ctx-256k`, yarn 1M macro :97), `filterPresets:` :121, `families:` :209 (the llama.cpp rung catalog the
router swaps LOCALLY — vl-workload models, ornith rungs, etc.), `matrix:` :874.
`app-template:` :964 (router pod + strata controller side-car family :1390+), `strata:` :1519 (strata inner
engine data incl. its own `matrix:` :1752, preload-empty hooks :1643-1648).
Strata is reached via `peers.strata`, NEVER default-routed (charts/llama-swap/values.yaml:1099, :1516).
Note: radiance lanes are PEERS-only — they never appear in `config.models`/matrix (peers are invisible to
the solver; services file :577-581, :621-623).

**Peers seams live in the SERVICES overlay, not the chart.** `services/gpu/prod/values.yaml:544-690`
(gpu router, post-cf-160):
- `peers.strata` :545-558 — cross-cluster hop to `https://ai-llama-swap.spencerslab.com` (5 strata ids; the repo's ONE cross-cluster hop, cf-160 Q3).
- `peers.radiance` :599-608 — proxy `http://gpu-radiance.default.svc.cluster.local:8000`, model `qwen3.8-flash-next-radiance`, timeouts 1800/30, `filters.setParams "priority?": 5`.
- `peers.radiance-q27` :638-647 — `gpu-radiance-q27`, id `qwen3.8-27b-radiance`, floor 4.
- `peers.radiance-flash-tp1` :671-680 — `gpu-radiance-flash-tp1`, id `qwen3.8-flash-next-radiance-tp1`, floor 3.
- `peers.radiance-q27-tp2` :681-690 — `gpu-radiance-q27-tp2`, id `qwen3.8-27b-radiance-tp2`, floor 2.
- Fifth hop `peers.radiance-q27-fp8v4` (floor 1) is branch-pending (U-6); expected shape pinned at `charts/llama-swap/tests/evidence/radiance-q27-fp8v4-peers-expected.yaml` (seqs-5 move annotated at its :28).
- Peer laws: no `/v1` suffix, keyless, ids listed explicitly, idle lane = loud 502 (NOT health-checked). Evidence-per-peer-key law D13: `charts/llama-swap/tests/evidence/radiance-*-peers-expected.yaml` (4 files + fp8v4 one).
- GPU router pod is CLAIM-LESS (`services/gpu/prod/values.yaml:692-704`); open-webui routes `http://gpu-llama-swap.default.svc.cluster.local:8080/v1` (:722).
- gpu-ai router keeps ONLY the in-cluster strata hop (`services/gpu-ai/prod/values.yaml:680-693`); the four radiance hops left gpu-ai with cf-160 (`:694-700`).

**Priority ladder (catalog-side, .opencode/opencode.jsonc — §5):** fn 9/5/1 · q27 8/4/0 ·
flash-TP1 7/3/2 · q27-TP2 6/2/1 (+ fp8v4 5/1/0 pending) — higher-wins polarity; per-lane peer floor =
each lane's own default rung. TEST_SPEC: `tests/pipeline-models/TEST_SPEC.md:140-188`.

**Chart tests:** `charts/llama-swap/tests/` — catalog-contract-ish legs live in `tests/pipeline-models/`
(M8/M9 five-trio contract `surface.sh:1395-1763`); chart-side: `test_radiance_peer.py`,
`test_new_roster.py`, `test_cf143_naming_flip.py`, `test_config_parity.py`, `test_config_schema.py`
(vendored `tests/schema/config-schema.v266.json` + `PROVENANCE.json`), `test_peers_stability.py`
(radiance chart tests), golden renders `tests/golden/gpu.config.yaml` + `gpu-ai.config.yaml`
(captured config per cluster), `TEST_SPEC.md`.

## 3. services/gpu/prod + services/gpu-ai

- **gpu is THE radiance serving cluster since cf-160** (AGENTS.md + `charts/radiance/templates/NOTES.txt:5-17` era marker).
- ApplicationSet chart entries `services/gpu/prod/values.yaml`: `radiance:` :155-157 (git-path, derives Application `gpu-radiance`), `radiance-q27:` :178-182 (`chart: radiance` override → release `gpu-radiance-q27`), `radiance-flash-tp1:` :189-192, `radiance-q27-tp2:` :193-196 (both `chart: radiance`). A fifth roster entry (`radiance-q27-fp8v4:` with `chart: radiance`) would be the U-6 landing shape.
- `amd-gpu:` entry on gpu at `services/gpu/prod/values.yaml:124-131` (product-naming flip cf-160 C01); gpu-ai keeps its own `amd-gpu:` at `services/gpu-ai/prod/values.yaml:62-66`.
- Lane roster subtrees at the foot of the gpu file: `radiance:` :1331, `radiance-q27:` :1721, `radiance-flash-tp1:` :1925, `radiance-q27-tp2:` :2062 (claims/memory/env per §1).
- `services/gpu-ai/` retains: strata APU-side block (`:244-375`), router + hosts (`ai-llama-swap` :115, `llama` public host now serving `llama.spencerslab.com` per cf-160 C03; `:129-135`), and the gpu-ai claim-1 strata pair `:219` (retiring).
- No `services/gpu/prod` proxy/ingress entry for radiance by design (internal-only; skip-notes at `services/gpu-ai/prod/values.yaml:89-114`, mirrored gpu-side).

## 4. In-repo build vs external image

- **External image, not built in-repo.** `containers/radiance/` does NOT exist (glob empty).
  Image = `docker.io/stilldeadcode/radiance`, pinned `tag: "1.17.0"` at `charts/radiance/values.yaml:343-345`,
  Renovate-managed (`datasource=docker` comment `:344`).
- **A live Renovate bump branch to 2.3.0 already exists**: `origin/renovate/docker.io-stilldeadcode-radiance-2.x`,
  commit `f6390b599` "Update docker.io/stilldeadcode/radiance Docker tag to v2" — one-line diff
  `tag: "1.17.0" → "2.3.0"`. This corroborates the owner's "2.3" belief. Branch is STALE: merge-base
  `060f1771b` (2026-11-26 main), i.e. pre-cf-160; it does NOT update `Chart.yaml:8 appVersion: "1.17.0"`
  nor the digest-ledger comment (`values.yaml:347-360`, still 1.17.0 digests) — per D2 law a digest
  retarget is a DECISIONS line, so the 2.x conversion is more than merging that branch.

## 4b. The fp8_v4 ("new smaller KV") lane — IMPLEMENTED ON AN UNMERGED BRANCH

- Branch `feat-radiance-multi-instance` (worktree `~/.local/share/opencode/worktree/e32e19/feat-radiance-multi-instance`, tip `88e7f31dd` "docs(plan): D-46..D-48 - integration stalled at C03, main has C01+C02 only") carries the full fp8v4-lane ticket work (`2026-11-feat-radiance-fp8v4-yarn`):
  - fifth block `radiance-q27-fp8v4:` at `services/gpu-ai/prod/values.yaml:1932` (PRE-cf-160 path!) with `RADIANCE_KV_CACHE_DTYPE fp8_v4` env at `:1999`, NO seqs env (8 = fallback);
  - seqs-5 wave: `RADIANCE_MAX_NUM_SEQS` env on the four existing blocks at `:1261, :1565, :1748, :1873` of the same file;
  - owner rulings: dtype `fp8_v4` final (R1/D-15), lane stays seqs 8 with accepted M<8 deficit (D-20), catalog trio 5/1/0 + second named low tie (D-22).
- Main has ONLY that ticket's C01 (tests) + C02 (the two FORM env channels now on main's spine, `charts/radiance/values.yaml:236-237`). The lane block, seqs-5 lines, peers hop, roster row and catalog trio are branch-pending = **U-6** per `tests/pipeline-models/surface.sh:1696-1703,1750-1755` and `tests/notes/radiance-roster.sh:29-30`.
- Implication for card item 3: the "TP2 with new smaller KV" release already exists in reviewed form (q27-TP2 geometry + `fp8_v4`); "TP2 with current KV" already exists ON MAIN as `radiance-q27-tp2` (fp8 fallback, `services/gpu/prod/values.yaml:2062`). The planner's real decision is rebasing/fusing the fp8v4 branch onto the post-cf-160 gpu layout (U-6), plus a possible 2.x engine re-verification (1.x-line claims in RESEARCH may shift under 2.3.0 — flag for research).

## 5. Default-model surface (card item 4: "update ALL current default model routes to the radiance flash")

**Headline: the repo-side pipeline defaults ALREADY ride `gpu-ai/qwen3.8-flash-next-radiance`** (owner
ruling 2026-11-22, chain cf-106 OQ-14 → strata-q4 2026-11-09 → radiance D4/D16). Every in-repo site:

| Surface | file:line | current value |
|---|---|---|
| Planning-tier default | `.rulesync/skills/pipeline-models/SKILL.md:16` | `gpu-ai/qwen3.8-flash-next-radiance` |
| Code-tier default | `SKILL.md:17` | `gpu-ai/qwen3.8-flash-next-radiance` |
| Flash+Local combo rule | `SKILL.md:34` | `gpu-ai/qwen3.8-flash-next-radiance` |
| Dense+Local | `SKILL.md:35` | `gpu-ai/qwen3.8-27b-radiance` (the q27 lane — parked, loud 502) |
| Local-only / blank Model(s) | `SKILL.md:36-37` | `gpu-ai/qwen3.8-flash-next-radiance` |
| Priority class table | `SKILL.md:45-47` | `-urgent` 9 / base 5 / `-low` 1 (+10+ row) |
| Kickoff defaults | `.rulesync/skills/pipeline-kickoff/SKILL.md:26-27` | same radiance-flash default |
| Board-coord routing | `.rulesync/skills/boards/SKILL.md:339-359` | radiance-flash default |
| Scheduled runner (walker loop) | `.agents/loops/card-reconcile.md:5,29` | `model: gpu-ai/qwen3.8-flash-next-radiance` |
| Frozen loop row | `.agents/loops/pipeline-worker.md:5,11` | `model: gpu-ai/qwen3.8-flash-next-radiance` |
| AGENTS.md rules text (generated) | `.rulesync/rules/overview.md:336` | runner-model prose = same literal |
| Catalog trios (fn) | `.opencode/opencode.jsonc:727-747` | 5 / 9 / 1, ctx 262144 |
| Catalog trios (q27 / flash-TP1 / q27-TP2) | `.opencode/opencode.jsonc:783-803 / 838-858 / 859-879` | 8/4/0 · 7/3/2 · 6/2/1 |
| Chart-side default routing | `services/gpu/prod/values.yaml:599-608` | `peers.radiance` floor 5 = fn default class; nothing else routes by default (`:829-830` "Nothing routes here by default") |

**NOT yet on radiance flash / open for item 4:**
- Legacy SDLC agents on hosted models: `.rulesync/subagents/0-pipeline.md:11, 1-…:11, 2-…:13, 4-…:12, 5-…:12, 7a-…:12, 7b-…:12` = `openrouter/qwen/qwen3.8-27b`; `3-plan.md:12`, `6-review.md:13` = `openrouter/qwen/qwen3.8-2.4t-a95b`. (The `agent-*` family has NO model lines — routing is the models skill + launch.)
- Machine-local, OUTSIDE the repo (owner surface, record-not-edit per AGENTS.md): `~/.config/opencode/opencode.json` — no top-level `model` default found; per-agent entries use `anthropic/*` (interactive agents); provider catalogs carry per-model `limit.context`. `~/.config/kilo/kilo.jsonc` = older unmanaged fleet copy with `anthropic/*` agent models.
- Historical q6-era mapping survives only as history in `.rulesync/skills/agents-sync/references/permissions.md:94` (do not treat as live).
- Retired lanes: vllm trio commented at `.opencode/opencode.jsonc:979-999`; strata ids stay cross-cluster-routed but are never DEFAULT routes (pipeline-models SKILL.md:62-65: TP1/TP2/q27 lanes "never a default route").
- CI/test guards that PIN these defaults (planner must co-move if the literal changes): `tests/pipeline-models/surface.sh` (M8/M9 ladder + runner-model legs) and `tests/provider-loops/`, `tests/kickoff-branch/`, `tests/card-reconcile/` (per-directory pytest, per AGENTS.md).

## 6. W7900 vs R9700 — what a repoint touches

- **Repo-wide, the GPU identity is pinned ONLY via the named extended resource `amd.com/gpu-r9700`. No nodeSelector, no PCI/device-path, no ROCR/HIP env anywhere in the radiance chain.** W7900 appears NOWHERE in any live config (grep `W7900|w7900|7900` → only prior RESEARCH docs: cf-131 vLLM Octave KV research used 4× RX 7900 XTX as upstream measurement hardware; cf-105 RESEARCH cites W7900-class Radeon notes). No node is labeled/pinned for a W7900 in git.
- Pool-name creation: `charts/amd-gpu/values.yaml:227-243` — patched `amdgpu.ids` ConfigMap; ONLY rows: all 1586 APU rows + `7551,\tC0,\tr9700` (`:243`). Sanitizer → `amd.com/gpu-r9700` (`:207`). MINIMALITY LAW (`:211-216`): any (device,revision) pair ABSENT from the table falls back to bare `amd.com/gpu` → Pending-forever; **"a TP2 card of any new pair REQUIRES table re-verification (carry or ADD the row) BEFORE trusting scheduling"**. A W7900 (RDNA3 gfx1100, PCI device 744c-class — NOT grounded in repo, needs research) must get its own `device_id,revision,product` row; the product token becomes the pool name (`gpu-<token>`).
- Claim lines a TP1-repoint edits (per lane): `services/gpu/prod/values.yaml:1904,1908` (radiance-q27, claim "1") and `:2057,2061` (radiance-flash-tp1, claim "1"); TP2 pairs stay on r9700 (`:1618/1622` fn, `:2167/2171` q27-tp2).
- Co-moving surfaces: `charts/radiance/values.yaml:55-96` plugin prose, `NOTES.txt:38-56` claim math, `.agents/notes/radiance-multi-instance-roster.md` (single prose authority), roster/naming tests `tests/notes/radiance-roster.sh`, `tests/services/amd-gpu-naming.sh`, `charts/amd-gpu/tests/` (table legs).
- GPU count/VRAM premises per lane (memory pairs, host-pool) are sized for 2× R9700 (32 GB ea.) — W7900 class differs; re-pricing is a planner/research decision. **OPEN: whether a W7900 is physically installed/passed through to any gpu-cluster node — live check attempted below, else owner question.**

## 7. Prior radiance tickets (one-line pointers)

- `2026-11-cf-143-feat-radiance-replaces-strata/` — decided the ENGINE chart + naming law (engine≠fork≠Strata), D1/D2/D7/D8/D15/D24/D26/D28-30/D54/D56; key legs: image pin + digest ledger, pack fetch law, priority polarity 9/5/1, evidence-per-peer D13. Touched: charts/radiance, services, .opencode catalog, NOTES/runbook (`scripts/`→`.agents/notes/radiance-on-target-acceptance.md`).
- `2026-11-cf-144-feat-radiance-tp2-expansion/` — decided TP2 shape (`--tp 2 --tp-wire wht6`, pool count 2, claim-2), 110Gi held pending print (P11); touched fn lane + NOTES claim math.
- `2026-11-cf-145-feat-radiance-grafana-metrics/` — D-8 scrape-annotation pair on port 8000 (pod annotations, k8s-monitoring autodiscovery); touched `charts/radiance/values.yaml:253-285`.
- `2026-11-feat-radiance-multi-instance/` — decided FORM-vs-DATA split (D35 fetch FORM, D43 serve FORM), 4-lane shell + roster blocks, pool rename to `gpu-r9700` (D21); base branch of the fp8v4 ticket (still carries its unmerged lane work, §4b).
- `2026-11-feat-radiance-fp8v4-yarn/` (plan `2026-11-23-feat-radiance-fp8v4-lane.md`) — decided fifth lane `radiance-q27-fp8v4` (`fp8_v4` dtype, seqs 8, deficit D-20) + seqs-5 wave on the four; C01+C02 on main, C03+ UNMERGED (U-6). **This is the direct blueprint for card item 3.**
- `2026-11-bug-radiance-flash-tp2-perf/` — investigation-only (EXPLORE.md, 2026-11-23, fn TP2 perf ground truth); no plan.
- `2026-11-bug-radiance-27b-tp2-perf/` — investigation-only (EXPLORE.md + RESEARCH.md); no plan.
- `2026-11-bug-radiance-27b-context-window/` — decided: all four lanes `--max-model-len` → 262144 by owner ruling (D9 unobserved PROVISIONAL for fn; receipt gate pending).
- `2026-11-cf-160-feat-move-gpus-to-gpu-cluster/` — decided the fleet relocation to gpu: roster blocks + peers hops + `charts:` entries moved 2026-11-28; gpu flipped to product naming (C01); 150 GB premise Q9; `llama.spencerslab.com` sole public host (Q7); cross-cluster strata hop (Q3); fp8v4 lane explicitly NOT relocated (U-6).

## 8. Validation harness a plan's "Commands" should reuse

- **Chart render/contract (pytest, per-directory runs per AGENTS.md):**
  - `charts/radiance/tests/` — `test_render.py`, `test_contract.py`, `test_serve_args.py` (FORM compose equals ruled profile), `test_resting_lanes.py` (per-lane profiles incl. fp8v4 at :303-328), `test_receipt_gate.py` + `receipt_gate.py` (per-lane M bars, seqs fallback reads), `test_d10_no_memory_move.py`, `test_q27_lane.py`, `test_peers_stability.py`, `test_renovate_ledger.py` (image-pin/ledger legs), `test_resource_name_identity.py`, `test_scrape_annotations.py`, `test_runbook_note.py`, `test_c03_generic_shell.py` (dtype/env authority :382-397), `radiance_testlib.py`, `evidence/pre-move-render-*.yaml`, `capture_c03_fixtures.py`.
  - `charts/llama-swap/tests/` — `test_radiance_peer.py`, `test_new_roster.py`, `test_cf143_naming_flip.py`, `test_config_parity.py`, `test_config_schema.py` (vendored `schema/config-schema.v266.json`), `llama_swap_testlib.py`, goldens `golden/gpu.config.yaml` + `golden/gpu-ai.config.yaml`, `TEST_SPEC.md`; peers evidence `evidence/radiance*-peers-expected.yaml` (5).
- **Service/surface bash suites (`tests/…`):** `tests/services/radiance-relocation.sh` (gpu-home sweeps), `tests/services/amd-gpu-naming.sh` (pool-naming legs), `tests/services/llama-cutover.sh`, `tests/notes/radiance-roster.sh` (roster-table↔values parity, six-claimant grammar), `tests/pipeline-models/surface.sh` + `TEST_SPEC.md` (catalog contract M8/M9, ladder, runner-model legs; fp8v4 delta bars), plus `tests/provider-loops/`, `tests/card-reconcile/` for loop model rows.
- **Helm basics:** `export PATH=$HOME/.local/bin:$PATH` FIRST; `helm lint charts/radiance && helm template charts/radiance` (and `-f <extracted lane block>` renders per the services-file shape); qualified `--set app-template.…` for nested gates (helm-chart-creation skill gotchas).
- Renovate leg: image bump is a Renovate PR (`renovate: datasource=docker` comment); `tests/services/renovate`-side and `tests/renovate/` exist for config; dev-cluster `global-renovate` MCP available for dry-run.

## 9. Live probes run / NOT grounded → planner & research questions

**Live probes (all returned fast; no hangs):**
- `readonly-gpu-kubernetes` node `gpu` (k3s v1.36.5, Ready, 16 CPU, memory allocatable `150805900Ki` ≈ 143.8 GiB — consistent with the cf-160 Q9 ~137.5 class after reservations): **allocatable/capacity advertise `amd.com/gpu: "2"` AND `amd.com/gpu-r9700: "2"`; NO W7900-shaped pool advertised; no GPU-related node labels** (labels are plain k3s ones).
- `readonly-gpu-ai-kubernetes` — **server NOT present in this session's MCP catalog**: the gpu-ai cluster was NOT live-checked (its strata/R9700 advertisement state is git-only).
- Docker Hub `stilldeadcode/radiance/tags` (2026-11-30): newest = `2.4.1` (2026-11-29, digest index `sha256:35eeee19…`, amd64 `sha256:3101125395…`); `2.4.0` (2026-11-29, amd64 `sha256:5b6bd3ba…`); `2.3.0` (2026-11-26, index `sha256:7d18847e…`, amd64 `sha256:1e0fe6a2…`); `2.2.0/2.1.0/2.0.0`; held `1.17.0` digests match the repo ledger verbatim (ledger re-verified). 45 tags total.

**Not grounded / open questions (needs research = Y where marked):**
1. **RESEARCH:** engine 2.x semantics vs the shipped 1.17.0 profile law — do all FORM flags (`--kv-cache-dtype fp8/fp8_v4`, `--tp-wire wht6`, `--placement expert_tiered`, `--ngram-placement disk`, `--checkpoint-interval`, `--host-pool-mib`, `--gpu-headroom-mib`, `--prefix-cache-mib`, MTP `--num-speculative-tokens`) survive to 2.4.1 unchanged? Flag renames/removals would break the "every flag exactly once" boot law. (Repo RESEARCH files are 1.17.0-era.)
2. **RESEARCH/OWNER:** target tag — owner "2.3" == `2.3.0` (matches the stale Renovate branch), but newest is `2.4.1` (pushed yesterday). Which to pin; digest-ledger retarget is a DECISIONS line either way. Whether the fp8_v4 dtype ruling (D-15 matrix, measured on 1.17.0) still holds on 2.x.
3. **OWNER:** W7900 physical topology — no W7900 exists in git or on the live gpu node's advertisements. Is the card installed/passed through, to which node, and what PCI (device,revision) does it expose (for the `charts/amd-gpu` amdgpu.ids row + new pool name)? The card's claim "2.3 supports it" is unresearched here (gfx1100 support in radiance 2.3 = RESEARCH).
4. **OWNER/planner:** item 3 "TWO tp2 versions" — does it mean land the U-6 fp8v4 lane (current fp8 TP2 = existing `radiance-q27-tp2`; new KV = `fp8_v4` lane) or author fresh pair? The reviewed branch `feat-radiance-multi-instance` is the ready-made implementation but predates cf-160 (gpu-ai paths); landing = re-target to `services/gpu/prod/values.yaml` + peers hop + catalog trio + roster row + goldens (its own Landing-step spec + U-6 re-freeze).
5. **RESEARCH:** whether "radiance flash" default routing (item 4) needs any in-repo change at all (repo defaults already ALL ride `gpu-ai/qwen3.8-flash-next-radiance`), or targets the machine-local `~/.config/opencode/opencode.json` / `kilo.jsonc` surfaces (owner-edit, record-in-AGENTS.md law) and/or the legacy `0-pipeline`/`1-7b` openrouter rows.
6. gpu-ai cluster live state (node advertisements, whether the fn lane there really rests) — server absent from scout catalog; verify via owner or a session that carries `readonly-gpu-ai`/`readonly-ai-gpu` MCP.
7. gpu node shows BOTH `amd.com/gpu: 2` and `gpu-r9700: 2` live — cf-143-era prose says bare name disappears under product naming on gpu-ai but "stays BY DESIGN" gpu-side; the exact dual-advertisement semantics on gpu's plugin version deserve a one-line confirmation before any claim-name edits (test legs in `tests/services/amd-gpu-naming.sh` encode the current expectation).
