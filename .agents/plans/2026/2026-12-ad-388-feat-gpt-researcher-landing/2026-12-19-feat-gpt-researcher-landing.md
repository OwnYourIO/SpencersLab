# PLAN: gpt-researcher landing — LiteLLM tiers, tag pins, SeaweedFS outputs, SearXNG check, MCP

feature: 2026/2026-12-ad-388-feat-gpt-researcher-landing
card: `CARD.yaml` — BOARD RUNS ONLY. The card this run holds; coordinator-written at
kickoff, reconciler-refreshed on detected human changes; a snapshot, never a freeze.

## Goal

Land the gpt-researcher dev deployment on its intended production wiring: LLM calls
through the LiteLLM front `ai-router` with the owner-ruled FAST/SMART/STRATEGIC tier
mapping, both images pinned to their newest immutable calendar tags, research outputs
persisted on a SeaweedFS-backed PVC (volume name **Research**), and GPT Researcher's
first-party MCP server (`assafelovic/gptr-mcp`) added to the fleet as a
containers/gptr-mcp image + hivetools MCPServer entry + OpenCode client row.

Out of scope:

- Booting the parked radiance lanes (owner leg — D-P44 switch set) and minting the
  ai-router virtual key + its Bitwarden item (owner leg — D-P48). The plan lands the
  seats; the owner fills them.
- The Coder-workspace side mount of the Research volume (owner leg per the card; this
  plan only documents the recipe).
- A SeaweedFS server on the dev cluster — consumers point at infra's filers
  (the gpu precedent), the dev cluster gets only the CSI driver + PV/PVC.
- Any new public host / trio seat (the trio is satisfied; no ingress changes).
- The `Research`-labeled research-only loop, board moves, and PR mechanics — coord's.

## Commands

- test: `pytest charts/gpt-researcher/tests -q` (chart render contract; per-directory pytest — basenames duplicate across suites)
- lint: `helm lint charts/gpt-researcher` and `helm lint charts/seaweedfs-csi-driver`
- render: `helm template gpt-researcher charts/gpt-researcher --set domain=test.example.com --set bitwardenIds.gpt-researcher-llm-key=test-uuid` — no `OVERRIDE_` sentinel in the new resources' output
- render (mcp): `helm template dev charts/hivetools -f <(python3 -c "import yaml,sys;print(yaml.safe_dump({'hivetools': __import__('yaml').safe_load(open('services/dev/prod/values.yaml'))['hivetools'], 'domain':'test.example.com','clusterName':'dev','subDomain':'dev','bitwardenIds':{'mcp-sso':'test-uuid'}}))")` — `MCPServer mcp-gptr-mcp` renders with image/transport/mcpPort/env
- grep: `grep -rn "OVERRIDE_VIA" charts/gpt-researcher/ custom-values/dev/prod-values.yaml` — sentinels only where a custom-values counterpart exists; `grep -n "gpt-researcher" services/dev/prod/values.yaml` — trio unchanged
- smoke (verify-time, owner-gated): one real research run through `https://research.scifi.farm` once lanes are booted + key seated; pod Ready zero restarts via `readonly-dev-kubernetes`

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | Chart rewire: ai-router endpoint + key seat + tier roster + tag pins + Research PVC consumption | M | 1 | [] | none — the chart is the base surface the other chunks wire into |
| C02 | SeaweedFS 3-file landing on dev (csi-driver chart entry + custom-values/dev + PV/PVC template) | L | 2 | [C01] | the chart-side `existingClaim` consumption lands in C01's values.yaml edit; C02 supplies the cluster-side driver + volume the claim binds to — same file, sequenced |
| C03 | gptr-mcp MCP server: containers/gptr-mcp image + dev hivetools entry + OpenCode client row + AGENTS.md row | L | 2 | [C01] | the sidecar consumes C01's key seat + endpoint wiring for its env; otherwise independent of C02 |

## Wave order

1. C01
2. C02, C03 (independent of each other; run in id order)

## Risks / assumptions

- **Parked lanes.** Both candidate route lanes (`swift-qwen4-35b-radiance-tp2` smart,
  `qwen3.8-flash-next-radiance-tp1` fast) answer 429/502 until the owner boots them
  (D-P44). Owner-ruled (Q5): tolerate the parked window — validations + pod-Ready are
  the gate; the e2e research run is an owner-gated verify step. Tier-mapping
  provenance: AD-382 (AD-376 batch C07) tier anchors in `charts/litellm/values.yaml`
  (`&leg-flash-tp1` @ `lane:flash-tp1-524k` = Fast, `&leg-swift-tp2` @
  `lane:swift-tp2-1m` = Smart).
- **Virtual-key seat.** The chart has no credential seat today (`OPENAI_API_KEY:
  dummy`); the ai-router requires a per-caller virtual key (D-P48, owner mint). The
  ExternalSecret + sentinel land in C01 with a `<PLACEHOLDER>` UUID; until the owner
  mints, the ExternalSecret stays unready and the backend pod is not Ready — a visible
  failure by design (Q4, owner-confirmed).
- **Endpoint composition (Q6, owner-ruled).** `OPENAI_BASE_URL` composes from the
  chart's existing `.Values.domain` machinery — `https://ai-router.{{ .Values.domain
  }}/v1`. On dev the composed shape is `https://ai-router.scifi.farm/v1`, while the
  real ai-router front lives at `ai-router.spencerslab.com` (gpu) — the cross-domain
  tension is recorded here, never papered over with a chart literal; the owner-gated
  e2e smoke adjudicates whether the composed host routes on dev, and a dead composed
  host is fixed owner-side (domain/annotation), never by a hardcoded chart value.
- **gptr-mcp drift.** Upstream repo dormant since 2025-11-07; the image pins the repo
  commit at build time, the gpt-researcher library inside rides PyPI (Q3). The
  sidecar's in-memory `research_id` state is session-scoped — durable report retrieval
  stays the backend's `/api/reports`.
- **Embeddings in the sidecar.** gpt-researcher calls embeddings unconditionally; the
  sidecar image must bake sentence-transformers like the backend image, or every
  research run fails at the context pipeline.
- **No docker daemon** in agent sessions: container chunks are CI-primary
  (build-containers on the pushed branch); dev captures build-critical facts and
  reports `docker build => no-daemon, CI-deferred`.

## Open questions

All seven went to the batched round and came back ANSWERED by the owner (live,
2026-12-19). Ledger: question → ANSWER → where folded. Nothing remains open;
`plan_status` is approved.

- **Q1 (Type/slug) — RESOLVED.** KEEP `feat` + slug `ad-388-feat-gpt-researcher-landing`;
  surfaces stand, no re-mint. Folded: plan already carries both; no change.
- **Q2 (item-5 shape) — RESOLVED.** gptr-mcp sidecar (option a): containers/gptr-mcp
  image + dev hivetools MCPServer entry + `dev-gptr-mcp` client row + AGENTS.md source
  row. Folded: C03 stands as shaped.
- **Q3 (sidecar version pin) — RESOLVED.** Build-time commit pin (renovate `git-refs`,
  `master` branch); library PyPI drift accepted and documented. Folded: C03 tasks +
  Notes.
- **Q4 (virtual-key seat) — RESOLVED.** New ExternalSecret `gpt-researcher-llm-key` +
  sentinel + placeholder UUID in custom-values/dev; the ai-router virtual-key mint +
  Bitwarden item are the owner leg (D-P48); unready-until-minted is the designed
  visible failure. Folded: C01 tasks/ACs.
- **Q5 (parked-lane tolerance + route resolution) — RESOLVED.** Tolerate the parked
  window. Owner-sourced grounding: the AD-376 batch run's C07 (AD-382, review-approved,
  branch `ad-376-feat-mcp-board-coord-batch`) landed tier-shaped authoring in
  `charts/litellm/values.yaml` — anchors `&leg-flash-tp1` at `lane:flash-tp1-524k` and
  `&leg-swift-tp2` at `lane:swift-tp2-1m`, grouping the 88 model_list rows under
  Smart/Fast/Heavy tiers (Smart = swift-TP2 leg, Fast = flash-TP1 leg; Heavy has no
  serving leg today). This corroborates the pick: FAST_LLM →
  `qwen3.8-flash-next-radiance-tp1` (Fast), SMART_LLM + STRATEGIC_LLM →
  `swift-qwen4-35b-radiance-tp2` (Smart), raw served ids colon-free. helm/template/
  pod-Ready gate now; the e2e research smoke waits for the owner's lane boot
  (429/502 tolerated until then). Folded: plan Risks + C01 provenance cite.
- **Q6 (endpoint composition) — RESOLVED, OVERRIDDEN.** Compose from domain:
  `OPENAI_BASE_URL` composes from the chart's existing `.Values.domain` machinery —
  NOT a hardcoded literal values key. Folded: C01 — composed dev shape
  `https://ai-router.scifi.farm/v1` recorded; the cross-domain tension (the real
  ai-router front lives at `ai-router.spencerslab.com`, gpu) is kept honest in the
  plan's Risks and C01's notes; the owner-gated e2e smoke adjudicates whether the
  composed host routes on dev.
- **Q7 (volume-name case) — RESOLVED.** Lowercase `research` for all k8s object names
  (PV/PVC/volume); the card's `Research` intent preserved. Folded: C02 (already
  lowercase throughout).