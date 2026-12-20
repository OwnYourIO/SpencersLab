# EXPLORE.md — AD-388 gpt-researcher landing

Multi-scout shared file; one section per scout per `pipeline-conventions` (cite, never restate).

## Scout: AD-388 card grounding (chart, tags, SeaweedFS PVC, SearXNG, LiteLLM routes, MCP fleet)

Scout run 2026-12-19, read-only, branch `ad-388-feat-gpt-researcher-landing` @ worktree
`/home/coder/SpencersLab/.agents/worktrees/ad-388-feat-gpt-researcher-landing`. All refs are
file:line on that branch unless noted. Nothing here is a pick — candidate enumeration only.

### 1. charts/gpt-researcher — inventory and current values

File inventory (complete): `Chart.yaml`, `Chart.lock`, `values.yaml`,
`templates/ingress-backend.yaml`, `templates/secret-endpoints.yaml`,
`tests/test_render.py` (133 lines; tests pin the release/service-name contract and the
lab-env/secret wiring — `test_ingress_backend_targets_rendered_service`,
`test_backend_ingress_host_is_top_level`, `test_frontend_service_matches_umbrella_ingress_entry`,
`test_backend_container_lab_env`, `test_backend_endpoints_come_from_secret`).

Current values (`charts/gpt-researcher/values.yaml`):
- Backend image `ghcr.io/ownyourio/gpt-researcher`, `tag: main`, `pullPolicy: Always` (L35–40).
- Frontend image `ghcr.io/ownyourio/gpt-researcher-frontend`, `tag: main`, `pullPolicy: Always` (L114–117).
- `OPENAI_BASE_URL` via secretKeyRef to Secret `gpt-researcher-endpoints` (L49–53);
  `OPENAI_API_KEY: dummy` (llama-swap ignores the key; client demands non-empty).
- Model roster, provider:model format: `FAST_LLM: "openai:qwen3.6-27b-q8"`,
  `SMART_LLM: "openai:qwen38-orca"`, `STRATEGIC_LLM: "openai:qwen38-ara"` (L60–62) —
  llama-swap served ids, NOT ai-router ids; all three change with the endpoint move.
- `RETRIEVER: searx` (L65); `SEARX_URL` via the same Secret (L66–70);
  `EMBEDDING: "huggingface:sentence-transformers/all-MiniLM-L6-v2"`, `HF_HOME: /app/.hf-cache`
  (L77–78) — local embeddings stay regardless of the LLM endpoint move.
- Persistence today: `outputs: {type: emptyDir, advancedMounts: gpt-researcher.backend:
  /app/backend/outputs}` (L176–179) — the only volume; no PVC exists yet.
- Services: `gpt-researcher` (port 3000, frontend, primary) + `backend` (port 8000).

`templates/secret-endpoints.yaml` (whole file): plain Secret `gpt-researcher-endpoints`, ns
default, `stringData`: `OPENAI_BASE_URL: "https://llama.{{ .Values.domain }}/v1"` (L19),
`SEARX_URL: "https://searxng.{{ .Values.domain }}"` (L20). Header comment: deliberately NOT an
ExternalSecret (ESO webhook rejects data-less ones; user decision 2026-10-12). `.Values.domain`
is the chart's appset domain = dev's `scifi.farm`, so the ai-router target
(`ai-router.spencerslab.com`, a DIFFERENT domain) cannot be composed from `.Values.domain` —
the plan needs either a literal, a new values key, or a composed host from another override.

`templates/ingress-backend.yaml`: direct browser paths `/ws /upload /files /outputs /report`
on `research.{{ .Values.domain }}` → Service `{{ .Release.Name }}-backend:8000`, wildcard-cert.
`Chart.yaml`: version 2026.12.1, appVersion `latest` ("tracks the rolling :main tag until the
chart pins a :v<run> build"), dep app-template 5.0.1.

### 2. Service trio (dev cluster)

- Chart entry: `services/dev/prod/values.yaml` L95–97 `gpt-researcher: {namespace: default,
  ServerSideApply: "false"}` (appName == chart name → release `dev-gpt-researcher`).
- Appset values entry: same file L158–160 `ingress.subdomains.research: {service:
  dev-gpt-researcher, port: 3000}` — public host `research.scifi.farm`, NOT cluster-scoped
  (user decision 2026-10-13), wildcard-cert; rendered by `services/dev/prod/templates/generic-ingress.yaml`.
- Proxy entry: `services/proxy-remote/prod/values.yaml` L35–38 `scifi-farm: {domain: scifi.farm,
  middlewares: kube-system-geoblock, enabled: true}` — a wildcard domain entry, so no
  per-host proxy row is needed. Trio satisfied today; no new trio seat needed unless a new
  public host appears.

### 3. SeaweedFS-backed PVC — the existing pattern, and the dev-cluster gap

Server side: SeaweedFS runs ONLY on infra — `charts/seaweedfs` (weed 4.50, ns default;
`services/infra/prod/values.yaml` L41) + `charts/seaweedfs-csi-driver` (L46). Zero seaweedfs
references anywhere under `services/dev/` — the dev cluster has neither the server nor the CSI
driver today.

Consumer pattern (exact shape to copy): a static PV+PVC pair, driver `seaweedfs-csi-driver`,
`storageClassName: ""`, `volumeName` pinning, accessMode `ReadWriteMany`, reclaim `Retain`,
`volumeMode: Filesystem`, `volumeAttributes` with `collection` + `replication` + `path`.
Examples: `services/gpu/prod/templates/pvc-dev-seaweedfs.yaml` (PV/PVC `dev-shared`,
collection `dev`, replication "002"), `charts/n8n/templates/pvc-documents-seaweedfs.yaml`
(`markdown-shared`, replication "003"), `charts/immich/templates/pvc-pictures-seaweedfs.yaml`
(`pictures-shared`). Chart-side consumption is `persistence.<name>.existingClaim: <pv-name>` +
globalMounts (`charts/n8n/values.yaml` L85–93, `charts/immich/values.yaml` L25).

Cross-cluster filer wiring: the csi-driver chart's `seaweedfsFiler` is
`OVERRIDE_VIA_CUSTOM_VALUES` (`charts/seaweedfs-csi-driver/values.yaml` L6); every consumer
cluster points it at infra's filers — e.g. `custom-values/gpu/prod-values.yaml` L167,
`custom-values/home/prod-values.yaml` L56, `custom-values/infra/prod-values.yaml` L23:
`seaweedfs-filer.infra.spencerslab.com:8880,…:8884` (proxy-local uses `seaweedfs-filer-0..4`
spelling, `custom-values/proxy-local/prod-values.yaml` L5). gpu runs the csi-driver chart but
NO seaweedfs server (`services/gpu/prod/values.yaml` L129–131 is the csi-driver only) — so the
dev-cluster precedent is: add `seaweedfs-csi-driver` to `services/dev/prod/values.yaml` charts
+ a `custom-values/dev/` entry (`seaweedfsFiler`, `volume-count`) + a PV/PVC template pair.
`volume-count: OVERRIDE_VIA_CUSTOM_VALUES` is the third required custom-values key.

seaweedfs-debug skill facts relevant here (loaded): weed 4.50, ns default on infra; collections
are the isolation mechanism (PV `volumeAttributes.collection`); read-only refusal on full/
decommissioned volumes is a designed behavior; no agent tier grants pod exec; version-pin →
re-verify on bump (renovate carries 4.53.0 pending). The bucket `path` on existing PVs
(`/buckets/<collection>[/subdir]`) must pre-exist or the filer creates it lazily — existing PVs
do not document creation, so plan should not assume.

Coder-workspace mount recipe (item 3's doc leg): `charts/coder/values.yaml` carries no volume/
mount/pvc rows today (grep clean); `containers/coder-workspace` exists (git tag
`containers/coder-workspace/2026.12.16`). The workspace-side mount is owner-leg per the card —
nothing on disk to copy; the recipe must be written fresh.

### 4. SearXNG — already wired, confirmed

Dev runs its own searxng (user decision 2026-10-24, `services/dev/prod/values.yaml` L107–110),
ingress subdomain `searxng: {service: dev-searxng, port: 8080}` (L164–166) → host
`searxng.scifi.farm`. The chart's `SEARX_URL: "https://searxng.{{ .Values.domain }}"`
(secret-endpoints L20) already points exactly there. Item 4 is a confirmation, not a change —
`RETRIEVER: searx` + JSON format already enabled (values.yaml L63–64 comment).

### 5. LiteLLM / ai-router — candidate routes (enumeration only, no pick)

Chart `charts/litellm/values.yaml`; public host `ai-router.spencerslab.com` (gpu domain;
`services/gpu/prod/values.yaml` L409–414 ai-router ingress entry; equal alias
`litellm.spencerslab.com` L418+; `charts/litellm/templates/secret-litellm.yaml` L56
`PROXY_BASE_URL: "https://ai-router.{{ $.Values.domain }}"`). The dev-cluster
`.opencode/opencode.jsonc` gpu-ai provider already addresses `https://ai-router.spencerslab.com/v1`.

NO literal `route:fast` or `route:smart` alias exists (grep for `fast|smart` in
`charts/litellm/values.yaml`: zero hits). The route surface is role-qualified:
`route:<role>[-<priority>]` over ten roles (coord, dev, test, review-full, deploy, debug,
plan, code, explore, research, review-chunk) × priority suffixes (-easy/-low/-high/-urgent/-
-interactive/-hard). Every route's model_list target collapses onto exactly two served ids:

- `hosted_vllm/swift-qwen4-35b-radiance-tp2` — the "smart" candidate lane: all `route:*-easy`
  rows plus the base rows of coord, test, deploy, debug, review-chunk (values.yaml L635+;
  e.g. `route:coord` L711, `route:test` L783, `route:deploy` L847, `route:review-chunk` L1586).
- `hosted_vllm/qwen3.8-flash-next-radiance-tp1` — the "fast" candidate lane: all
  `*-hard/-high/-urgent/-interactive/-low` rows of every role plus the base rows of dev, plan,
  code, explore, research, review-full (e.g. `route:research` L635, `route:explore` L646,
  `route:code` L657, `route:dev` L751).

Lane rows behind these: `lane:swift-tp2-1m` / `lane:swift-tp1-1m` (L597/607) and
`lane:flash-tp1-524k` (L490). LOUD caveat recorded in-file (cf-205 C13/D-P40/D-P42): the swift
q435-family AND the flash long-context-family lanes are PARKED — routes answer 429/502-class
until the owner boots them (D-P41/D-P44 boot legs are owner-owned). The card's
FAST_LLM→"fast" / SMART_LLM→"smart" mapping therefore resolves (at plan time, via
`pipeline-models`) onto one of these two lanes per env-var, and STRATEGIC_LLM shares SMART's
model per the card. The current llama-swap ids (`qwen3.6-27b-q8` etc.) are NOT in the ai-router
catalog at all — all three env values must change with the endpoint.

Credential caveat (AGENTS.md D-P48, ruled): ai-router keys are per-caller service-account
virtual keys, never the master key; the mint is an owed owner leg. The chart's
`OPENAI_API_KEY: dummy` cannot survive the move to a keyed router — the plan needs the owner
mint (or an explicit decision) plus likely a `bitwardenIds`/ExternalSecret seat the chart
deliberately lacks today (values.yaml header comment, L18–22).

### 6. Image provenance and tag pins

In-repo containers: `containers/gpt-researcher/Dockerfile` (backend, FROM
python:3.13-slim-bookworm, upstream pinned `ARG GPTR_VERSION=972de01c…`, non-root uid 65532)
and `containers/gpt-researcher-frontend/Dockerfile` (FROM node:26-bookworm-slim, same pin).
Both comment "Consumed by charts/gpt-researcher as ghcr.io/ownyourio/…".

Tags exist as git ledger tags at HEAD (verified `git tag -l`):
`containers/gpt-researcher/2026.12.1` … `/2026.12.4` (backend — .4 is newest) and
`containers/gpt-researcher-frontend/2026.12.1` … `/2026.12.5` (frontend — .5 is newest).
Registry tag shape is the same calendar stamp: precedent pin `charts/home-assistant/values.yaml`
L36 `tag: 2026.12.2`; renovate.json L311–313 carries the `ghcr.io/ownyourio/*` custom-versioning
row for exactly this calendar line (legacy `v<run>` tags never cross onto it). So the pin is
`ghcr.io/ownyourio/gpt-researcher:2026.12.4` + `ghcr.io/ownyourio/gpt-researcher-frontend:2026.12.5`
(pullPolicy Always becomes moot on immutable pins — drop or keep is the plan's call). Note the
registry home stays ghcr.io/ownyourio for these images even though the forge fleet publishes to
`curatedforest/<image>` on the instance registry (build-containers owner ruling 2026-12-10) —
renovate's own row confirms ownyourio is the live home for this pair.

### 7. MCP fleet — client side (.opencode/opencode.jsonc) and cluster side (hivetools)

Client shape (`.opencode/opencode.jsonc`): `mcp.servers` map; dev-cluster entries are
`{ "<name>": { "type": "remote", "url": "https://mcp.dev.scifi.farm/<name>/mcp",
"disabled": false, "timeout": {"catalog": 60000, "execution": 60000} } }` — live examples:
`dev-playwright` L47–58, `dev-renovate` L60–66, `dev-searxng` L68–76, `dev-boards` L78+.
A credential-free remote entry is `"oauth": false` present with no headers (L94 comment).
Tier-less `dev-*` names need the `dev*` allow rule in `.rulesync/subagents/` (L47–49 comment).
No gpt-researcher mention anywhere in opencode.jsonc; no MCP endpoint for gpt-researcher
exists anywhere in the repo (grep over charts/, containers/, config: zero hits — the only
"mcp" string in the chart is the searxng comment at values.yaml L64).

Cluster side: hivetools renders one MCPServer + Deployment per `hivetools.mcp.<name>` entry;
dev entries live in `services/dev/prod/values.yaml` (shape: `enabled`, `image`,
`transport: streamable-http`, `mcpPort`, `resources`, `env` — worked example `searxng`
L444+, pinned to `isokoliuk/mcp-searxng:2.14.0` with `SEARXNG_URL` env). The public
`mcp.dev.scifi.farm/<name>/mcp` routes come from the hivetools ingress; canonical recipe:
`skills/helm-chart-creation/references/mcp-servers.md` (referenced from
`charts/hivetools/values.yaml` L3). AGENTS.md server-table row goes in the MCP servers table
in `AGENTS.md` (source `.rulesync/rules/` — generated surface, edit the source).

### Gotchas / open items for plan

- ai-router host is cross-domain (spencerslab.com vs the chart's scifi.farm domain) —
  secret-endpoints cannot compose it from `.Values.domain`.
- PARKED lanes: both candidate route lanes answer 429/502 until the owner boots them; a
  plan-time smoke of the chosen route is expected to fail for reasons outside this ticket.
- Virtual-key mint (D-P48) is an owner leg; chart has no secret seat for a real key today.
- Dev cluster has no SeaweedFS CSI driver — item 3 is a 3-file landing (services/dev charts
  entry + custom-values/dev entry + PV/PVC template), not a one-line existingClaim.
- Whether upstream gpt-researcher ships an MCP server (and at what endpoint/transport) is NOT
  answerable from disk — Needs research: yes (route to `agent-research` if the card's item 5
  depends on it; the hivetools entry needs a concrete image/endpoint before it can be declared).