# EXPLORE — cf-179-feat-implement-litellm (card AD-179 "Implement LiteLLM")

Scout: `agent-explore`, Exploration stage. Tree: worktree
`.agents/worktrees/cf-179-feat-implement-litellm`, branch
`cf-179-feat-implement-litellm`, HEAD `8555ec278`, rebased so cf-178
(`8992d3953`, "feat(agent-context): never hand-create card checklists;
reconcile/coord tuning (AD-178) (#192)") **is** in this tree.

Evidence markers: **[read]** = re-derived by this scout on this tree (file:line
or command cited). **[prior]** = carried from the blocked prior scout, not
re-derived here (plausible, cheap to re-check, do not treat as proof for a
load-bearing AC). **[live-unprobed]** = a live-cluster/live-Prometheus read
this scout did not re-run (scout budget + coordinator instruction); re-probe
in test/dev if an AC depends on it.

Task posture: **research + grounding only, no implementation.** Section 13
lists the questions this scout deliberately did NOT answer — they are
`agent-research` work.

---

## 1. What the front is today — `charts/llama-swap`

**[read]** `charts/llama-swap/values.yaml` = **2554 lines**, root keys in
order: `domain: OVERRIDE_VIA_APPSET` (:1), `bitwardenIds: {}` (:6),
`modelsPvcSize: 300Gi` (:10), `config:` (:13, the outer llama-swap declared
config), `app-template:` (:964, the workload), `strata:` (:1519, the **inner**
llama-swap config for the Strata pod + its `engineProfile` chart-side layers).
Root-key split is the sanctioned ANTI-HYBRID shape (root aux values + nested
`app-template:`), per `skills/helm-chart-creation` ANTI-HYBRID.

**[read]** `templates/`: `NOTES.txt`, `_helpers-llama-swap.tpl`,
`configmap-llama-swap.yaml`, `configmap-strata.yaml`,
`configmap-strata-profile.yaml`, `configmap-tools.yaml`,
`pvc-llama-swap-default.yaml`, `secret-hf-token.yaml`. So the render surface
is: 1 Deployment + 1 Service (app-template) + **4** ConfigMaps (`config`,
`strata`, `strata-profile`, `tools`) + 1 PVC + 1 gated HF-token Secret. The
prior scout counted 3 ConfigMaps — **delta: `configmap-tools.yaml` is a
fourth.**

**[read]** `config:` head facts that any LiteLLM config must reproduce:
`healthCheckTimeout: 3600` (cold `-hf` downloads; :15-21 comment),
`performance.enable/every: 5s`, `logLevel: info`,
**`logToStdout: "proxy,http"`** (:~30 — v259 split HTTP access lines out of
`proxy`; both names are needed or request lines stop reaching Loki via pod
logs), `startPort: 10001`, `sendLoadingState: true`,
**`includeAliasesInList: true`** (aliases incl. `:tags`/`:caption` must show up
in `/v1/models` for Pictaria + Open WebUI), `apiKeys: []` (no auth today),
`globalTTL: 0` (never auto-unload), `unloadTimeout: 30`, `macros:` (:~50,
`server-cmd` = bare `llama-server` — the unified image v262+ moved it to
`/usr/local/bin`), `filterPresets:` (:121), `matrix:` (:874).

**[read]** Crash-loop guard lives at
`charts/llama-swap/templates/_helpers-llama-swap.tpl:101`: fail-fast echo cmds
carry an explicit `proxy: "none"` because the deployed llama-swap
(byte-identical v262–v266) refuses to load a config whose `proxy` has `${PORT}`
that the expanded `cmd` lacks, and it *injects* a default
`http://localhost:${PORT}` proxy for any model missing the key — the
2026-10-25 gpu crash-loop. A LiteLLM config generator inherits the analogous
law: an injected/derived field that the entry doesn't satisfy can fail the
whole load, not one model.

**[read]** Image identity (from the test that pins it, §11):
`ghcr.io/mostlygeek/llama-swap` tag **`unified-vulkan-266`**
(`charts/llama-swap/tests/test_peer_uniqueness.py` header). The outer router
makes **no GPU claim** — **[prior]**, consistent with it being a proxy; the
engine claims live in `charts/radiance` lane subtrees.

## 2. What STAYS regardless of the swap

**[read]** `services/gpu/prod/values.yaml` `charts:` block holds the router
plus **8 radiance lane releases**: `llama-swap` (:100-102,
`ServerSideApply: "false"`), then `radiance` (:158), `radiance-q27` (:181),
`radiance-flash-tp1` (:192), `radiance-q27-tp2` (:196), `radiance-q27-i4r`
(:209), `radiance-i4r` (**[read]** :224), `radiance-long-context` (:240),
`radiance-q435` (**[read]** :256) — the seven lane entries all carry
`chart: radiance`, i.e. one engine chart, many releases, named by the base
generator as `serviceName`+`appName` = `gpu-radiance-<lane>`. Each entry's
comment states the law verbatim: the appName **is** the host that the matching
`peers.<lane>` hop routes to, so "a drift here silently sends that hop"
elsewhere (:234-236, :250-252). Lanes are keyless / no secrets / no
custom-values leg (cf-143 D8 posture).

**[read]** `charts/radiance/values.yaml`: spine port **8000** for every lane
(:248 "FORM-fixed spine, identical for every release", :374 rendered
`server: port: 8000`, probes at :585-604), and it **does** carry the D-8
scrape pair (`monitoring.annotations: true` :394-395;
`k8s.grafana.com/scrape` / `metrics.portNumber` templated at :416-418).
Lanes mount the same models PVC family — the PVC name `llama-swap` must never
be renamed **[prior]**; the `modelsPvcSize` root value (values.yaml:10, gpu
300Gi / gpu-ai 500Gi per its comment) is the size knob.

**[read]** The in-pod children (`llama-server` / `whisper-server` / Strata
engines) are llama-swap-supervised; they stay as the *backends* a LiteLLM
proxy would front only if the lanes keep a supervisor. The `strata:` subtree
(:1519+, inner llama-swap rendering to `/app/config/config.yaml` via
`configmap-strata.yaml`, `engineProfile*` keys stripped there) is a **second,
independent supervisor** on the gpu-ai side — it is not the public front and
is not what AD-179 replaces.

## 3. Consumers of the front — three, with exact sites

1. **[read]** Public OpenCode provider: `.opencode/opencode.jsonc:120`
   `"baseURL": "https://llama.spencerslab.com/v1"`, with
   `headerTimeout: 7200000` / `chunkTimeout: 7200000` (:129-130) — the 2h
   client-side budget that exists because deep prefills send no headers.
2. **[read]** In-cluster Open WebUI: `services/gpu/prod/values.yaml:931`
   `openaiBaseApiUrl: "http://gpu-llama-swap.default.svc.cluster.local:8080/v1"`
   (inside the `open-webui:` service block; `enableOpenaiApi: true` :930,
   `ollama.enabled: false` :928).
3. **[read, with delta]** Cross-cluster hop. **Delta vs prior scout:** the
   proxy-local **hub** route for `ai-llama-swap` is **commented out**
   (`services/proxy-local/prod/values.yaml:239-244`, "Disabled 2026-10-09: hub
   route superseded by llama.<domain> → gpu-ai"). The live shape is gpu-ai's
   **own** ingress subdomain entry `ai-llama-swap` → `service:
   gpu-ai-llama-swap`, `port: 8080`
   (`services/gpu-ai/prod/values.yaml:115-118`), which its own comment (that
   file :129-131) says **STAYS as the target of gpu's cross-cluster
   `peers.strata` hop**. gpu-ai's public `llama` rendering was retired
   (cf-160 C03/Q6-Q7): its `llama:` entry is now `clusterBase: true` only
   (:135-138, `service: gpu-ai-llama-swap`, port 8080) — no `serviceName`, so
   only `llama.gpu-ai.<domain>` renders. The public host is gpu's.

**Consequence for AD-179:** a LiteLLM front must answer all three shapes or
each gets its own cutover leg, and the hop names (`llama.gpu`,
`ai-llama-swap`) are load-bearing for `peers.strata`.

## 4. Alias surface today, and where LiteLLM's alias layer plugs in

**[read]** `.opencode/opencode.jsonc` provider `gpu-ai` model map
(:132-1230): **8 priority trios**, each trio = three rows sharing one
`modelID` where **only `body.priority` differs** (the shape the file itself
documents at :742-755, :777-811, :833-858):

| wire id (`modelID`) | urgent / default / low | declared `limit.context` |
|---|---|---|
| `qwen3.8-flash-next-radiance` (**retired lane**) | 9 / 5 / 1 (:756-776) | 262144 |
| `qwen3.8-27b-radiance` | 8 / 4 / 0 (:812-832) | 262144 |
| `qwen3.8-flash-next-radiance-tp1` | 7 / 3 / 2 (:882-902) | 262144 |
| `qwen3.8-27b-radiance-tp2` | 6 / 2 / 1 (:903-923) | 262144 |
| `qwen3.8-27b-radiance-i4r` | 5 / 1 / 0 (:950-970) | 262144 |
| `qwen3.8-flash-next-radiance-i4r` | 4 / 0 / 0 (:1010-1030) | 262144 |
| `qwen3.8-flash-next-radiance-long-context` | 3 / 0 / 0 (:1031-1051) | **524288** |
| `qwen4-35b-radiance` | 2 / 0 / 0 (:1089-1109) | **1048576** |

Urgent ladder 9/8/7/6/5/4/3/2, higher-wins, ranks never stolen; the two
`default==low` trios plus q435 are covered by the dated **named** no-cheap-queue
amendment (:971-1009, :1052-1088). **Delta vs prior scout** (which named only
"9/5/1"): under cf-178 the 9/5/1 fn ladder is a **retired route's** ladder and
"rank 5 is EMPTY fleet-wide" (`.rulesync/skills/pipeline-models/SKILL.md:94`).
Also non-trio rows carry colon-suffixed aliases as real `modelID`s —
`qwen3-vl-*:caption` / `:tags` (:212-428) — and `whisper-large-v3` (:1199).
The three `qwen3.8-27b-vllm` rows sit **commented** at the foot (:1203-1229,
strict-JSON dangling-comma note).

**[read]** The routing contract is `.rulesync/skills/pipeline-models/SKILL.md`
(126 lines, cf-178 rewrite). What AD-179 must map onto:

- **Alias table** (:19-31): `route:planning`, `route:code`, `route:runner`,
  `route:flash-local`, `route:urgent`, `route:low` all resolve to
  **`gpu-ai/qwen3.8-flash-next-radiance-long-context` → fail loud**;
  `route:dense-local` → `gpu-ai/qwen3.8-27b-radiance` (the q27 trio); hosted
  `openrouter/...` rows are explicit-choice only. Retired rows stay dated:
  `route:fn` retired 2026-12-07, `peers.radiance` **hop** retired 2026-12-07
  (owner ruling D35), `gpu-moe` 2026-11-28, vllm lane 2026-11 (:34-41, :107-108).
- **Addressing law** (:16): "every client — OpenCode, the forge templates, the
  API — addresses the **bare id** against the provider (`gpu-ai/<bare id>`; a
  variant as `<id>[variant]`). The compound `<peer>/<model>` spelling is
  llama-swap's internal peer addressing and is **not** a client format; no
  pipeline caller anywhere uses it." **This sentence is the seam LiteLLM
  replaces**: llama-swap's bare-id→peer resolution (and its `peers:` namespace)
  becomes LiteLLM's alias/`model_group_alias` resolution, and the caller side
  should not have to change if the alias names survive.
- **Discovery-first** (:45-53): authority order = live provider `/v1/models`
  probe > declared catalog (`opencode models`, `.opencode/opencode.jsonc`) >
  prose; never memory. For an unattended role the catalog read is the session
  record `GET /api/session/$OPENCODE_SESSION_ID` →
  `data.model.{providerID,id,variant}`. `limit.context` is **declared vs
  resolved**; the two disagreeing is a CONFIG BUG to report.
  → A LiteLLM front **must keep `/v1/models` honest** (alias-visible), or the
  discovery-first procedure breaks fleet-wide, exactly the `includeAliasesInList`
  law in §1.
- **Class-lane table** (:81-96, single authority): card `Priority` 1–3 →
  urgent (`qwen3.8-27b-radiance-urgent`, `body.priority` 8), unset/4–7 →
  default (base row, 4 — "the floor answers the unset class"), 8–9 → low (0),
  10+ → background (`qwen3.8-27b-q4`, llama.cpp, n/a). Server-side floors sit on
  the peers: `peers.radiance-q27` `filters.setParams "priority?" = 4`; fleet
  default `peers.radiance-long-context` floor **0**. Client-sent `priority`
  wins; set-if-undefined never rides a row.
  → **Mapping target for AD-179(1):** the six `route:*` names + the four class
  lanes are the natural per-agent LiteLLM aliases; today the alias layer is
  *two halves* (client rows differing by `body.priority` + server-side peer
  floors). Consolidating them into LiteLLM aliases is the design decision, not
  a mechanical port.
- Callers never hardcode ids; the model move is "one edit here plus the config
  files" (:12-15). AD-179's alias rule is the same law at a lower layer.

## 5. Hot swap and logging today (requirements 2 + 3 baseline)

**[read]** Hot swap works today via **three** facts, all in
`charts/llama-swap/values.yaml`:
1. `reloader.stakater.com/auto: "true"` on the pod template (:971 outer,
   :1111 strata inner).
2. `LLAMA_SWAP_CONFIG: /app/config/config.yaml` (:1018) +
   `LLAMA_SWAP_WATCH_CONFIG: "true"` (:1019), with the comment that watch only
   pays off with the **directory** mount, and the mount note at :1408-1412:
   *"with the directory mount kubelet syncs ConfigMap changes (~1 min) and
   run.sh's default -watch-config reloads llama-swap in place"* — **subPath
   mounts never receive ConfigMap updates**. AdvancedMounts, not globalMounts
   (:1412).
3. A comment at :1013-1415 records that a manual pod restart was needed before
   the directory mount landed.
→ Requirement (2) baseline exists; a LiteLLM front needs an equivalent
  (ConfigMap directory mount + reload, or its admin API — see §13 Q2).

**[read]** **No `monitoring:` block anywhere in `charts/llama-swap`** (grep for
`monitoring` in values.yaml + templates returned zero hits) — the router is
**not** scraped, while `charts/radiance` is (§2, values.yaml:394-418). So the
D-8 annotation pair is the ready-made pattern for a LiteLLM chart; the port in
the pattern is whatever the app serves `/metrics` on (radiance 8000,
`charts/audio-ad-detection` 8080 per the skill).
**[live-unprobed]** prior scout's Prometheus read: **zero `llama_swap*`
series** in the live TSDB while the radiance lanes hold ~660. The git-side
absence of a `monitoring:` block is consistent with it; re-probe before
promising a metrics AC.

**[read]** Log access today is **stdout-only**: `logToStdout: "proxy,http"`
reaches Loki through pod logs (values.yaml:~30 comment). Those HTTP lines carry
no model/token/reasoning fields — the request-level fields AD-179(3) asks for
don't exist at this layer **[prior]** on the Loki-schema half; the Loki
selector that works is `{app_kubernetes_io_name="llama-swap"}` with the pod as
*structured metadata, not an index label* **[live-unprobed]**.

## 6. Deployment shape — the trio, with the exact seats

**[read]** New service entry lands in `services/gpu/prod/values.yaml` under
`charts:` → the Application name is `serviceName`+`appName`, i.e.
`gpu-litellm` from key `litellm`, rendered by
`charts/base/templates/appset-charts.yaml` (verified head: matrix over
`clusters: {}` × list generated from `.Values.charts`, per-entry `version:` /
`repository:` / `chart:` passthrough, `namespace | default "default"`, and the
`enabled != "false"` opt-out gate). Copy `ServerSideApply: "false"` from the
`llama-swap` entry (:101-102, "llama-swap-family shape, gotcha 6") and the
`namespace: default`.
**[read]** Proxy values entry: `services/gpu/prod/values.yaml` `ingress:`
(:293) → `subdomains:` (:295) → the `llama:` block (:314-318: `clusterBase:
true`, `serviceName: llama`, `service: gpu-llama-swap`, `port: 8080`) with the
long comment (:296-313) recording the host-collision law — **one cluster per
public host** — and the cf-160 C03 ruling that lanes/strata get **no host of
their own** (a host would publish the surface the peers hops keep private;
idle lanes fail the hop loud, 502-class).
**[read]** Timeout plumbing: `services/gpu/prod/templates/generic-ingress.yaml:16`
sets `traefik.ingress.kubernetes.io/service.serverstransport:
default-llama-timeouts@kubernetescrd` and
`services/gpu/prod/templates/servicestransport-llama.yaml` defines it
(`name: llama-timeouts`, `responseHeaderTimeout: 0` :9). gpu-ai has the same
pair (`generic-ingress.yaml:17`, `servicestransport-llama.yaml`). **So every
service in that umbrella already rides the 2h/0 transport** — a LiteLLM entry
in the `gpu` umbrella inherits it through the same shared template (the 2h
figure is `[prior]`; the annotation + `responseHeaderTimeout: 0` are read).
**[read]** proxy-local hub entry `llama` (:290-314): `target: gpu`,
`ssoRedirectPath` → Keycloak with
`redirect_uri=https://llama.$.Values.domain/ui/`, `loginSubDomain: "login"`,
`middlewares: "kube-system-crowdsec@kubernetescrd,user-allowlist-remote@file"`,
plus `ingressRoute.middlewares` = crowdsec + `user-allowlist@file`, and the
**verbatim TODO at :306-307**: *"It'd be nice to split this into 2 ingress
kinds like we do for sso. That'd enable us to allow login redirects on the /ui/
while skipping it for the /v1 + other endpoints."* → **A LiteLLM admin UI
forces this decision** (the `/ui/` SSO redirect vs un-authenticated `/v1`
traffic on one host). A commented alternative middleware line
(`default-redirect-llama@kubernetescrd`) already sits at :309/:313.
**[read]** `custom-values/gpu/prod-values.yaml` contains **no** llama-swap key
(grep for `llama` → empty) — the router is secret-free today. Per
`skills/helm-chart-creation` step 6 and the AGENTS.md trio law, **a LiteLLM
front that holds API keys/master keys owes a third leg**: `OVERRIDE_VIA_CUSTOM_VALUES`
sentinel + real Bitwarden UUID in `custom-values/gpu/prod-values.yaml` + an
ExternalSecret template (idiom: `charts/qdrant` simple-with-key;
`charts/n8n` if Postgres lands — CNPG leg, `templates/pg-n8n.yaml` +
`secret-db-n8n.yaml`).

## 7. Grafana as-code (requirement 3's landing site)

**[read]** `services/monitoring/prod/values.yaml`: a dashboard provider named
`inference`, `folder: Inference`, `type: file`,
`options.path: /var/lib/grafana/dashboards/inference` (:267-274). Dashboard
entries include the `gnetId:` + `# renovate: depName="…"` pattern (the gnetId
rows :303-478) **and** tag-pinned raw URLs for the inference family:
`vllm-performance-statistics` / `vllm-query-statistics` pinned to
`https://raw.githubusercontent.com/vllm-project/vllm/v0.33.0/examples/observability/dashboards/grafana/*.json`
(:667-675) and `radiance` pinned to
`https://codeberg.org/StillDeadcode/radiance/raw/tag/v2.7.0/deploy/grafana/radiance.json`
(:685-700). `radiance-fleet` is **inline `json:`** (:702+), with the note "no
upstream project publishes this dashboard… the chart mounts `json:` entries
file-by-file at the provider path" — i.e. **the repo already has an inline-JSON
escape hatch for a service with no upstream dashboard**, which is the shape a
LiteLLM dashboard would take. Per AGENTS.md, a raw-url/gnetId pin needs its
renovate annotation intact; an inline `json:` block needs none.
Datasource uids: `prometheus` and Loki `P8E80F9AEF21F6940` **[prior]**.
No LiteLLM dashboard exists in this file (grep for `llama`/`litellm` → only
the family prose) **[read]**. **Delta vs prior scout:** the
`radiance-fleet` entry **is** in git now (inline); whether it is synced on the
live instance is the owner's manual-sync leg **[live-unprobed]**.

## 8. Live gpu-cluster shape

**[live-unprobed — prior scout only; re-probe with
`tools["readonly-gpu-kubernetes"]` before any AC leans on it]:** Deployment +
Service `gpu-llama-swap` 1/1, port 8080, image `…unified-vulkan-266`, no GPU
claim; PVC `llama-swap` 300Gi `local-path`; Ingresses `llama-ingress`
(`llama.spencerslab.com`) + `llama-gpu-ingress`; Applications `gpu-llama-swap`
+ 8 `gpu-radiance*`, live 1/1 only `gpu-radiance-long-context` (524288) and
`gpu-radiance-q435`, six others 0/0 (git resting state — corroborated by
`pipeline-models` :109-111 and the `.opencode` comments: only
long-context (since D35) and q435 (since D40) boot at replicas 1).
**[read]** `readonly-ai-gpu-kubernetes` is absent from this session's tool
catalog — the gpu-ai cluster stays **git-only** for this run (catalog listing
in the session shows `readonly-{dev,gpu,grow,home,infra,media,monitoring,proxy-local}-kubernetes`).

## 9. Validation surface to reuse (planner: these are the "Commands")

**[read]** `charts/llama-swap/tests/` — `TEST_SPEC.md`, `llama_swap_testlib.py`,
`strata_testlib.py`, `hf_check.py`, `evidence/`,
`schema/{config-schema.v266.json,PROVENANCE.json}`,
`golden/{gpu.config.yaml,gpu-ai.config.yaml}`, and ~30 suites
(`test_config_parity.py`, `test_config_schema.py`, `test_render.py`,
`test_new_roster.py`, `test_catalog_contract.py`, `test_boot_safety.py`,
`test_radiance_peer.py`, **`test_peer_uniqueness.py`**, `test_cf143_naming_flip.py`,
`test_coexistence_wiring.py`, `test_flashnext_*`, `test_heretic_rungs_*`,
`test_strata_*`, `test_c01/c04_*`).
**[read]** Extract-and-render recipe (TEST_SPEC §1, verbatim): extract the
service block to a temp file —
`python3 -c "import yaml; d=yaml.safe_load(open('services/gpu/prod/values.yaml'))['llama-swap']; yaml.safe_dump(d, open('/tmp/gpu-vals.yaml','w'))"`
— then `helm template llama-swap charts/llama-swap -f /tmp/gpu-vals.yaml
--set domain=spencerslab.com --set clusterName=gpu --show-only
templates/configmap-llama-swap.yaml`, and take the `.data["config.yaml"]`
string as the golden. Goldens are **ConfigMap DATA**, captured with helm
v3.16.4 / app-template 5.0.1; sizes at capture: gpu 24278 B / 40 models,
gpu-ai 33152 B / 55 models (drifted since). Parity is **normalized-token
equality** (shlex multisets, rightmost-wins flag pairing), *never byte
equality*, because `toYaml` emits no comments.
**[read]** `test_peer_uniqueness.py` head — **cf-178's newest law, and the one
AD-179 inherits most directly**: cross-peer model-id uniqueness.
`peers.radiance` and `peers.radiance-long-context` both advertising
`qwen3.8-flash-next-radiance-long-context` left that id with **NO unqualified
route**; the rule lives in the pinned router build (`internal/router/peer.go`
177-185, `if len(routes) != 1 { continue }`) and `ValidatePeerNamespace` does
**not** reject the pair, so *the config validates, ArgoCD sync SUCCEEDS, and
the breakage appears only when a client asks for the bare id*. Sources checked:
gpu-render, gpu-golden, gpu-ai-render, gpu-ai-golden; a fabricated
`cf178-fabricated-shadow-peer` control. Suite run: `python3 -m pytest
charts/llama-swap/tests -v`. → **For LiteLLM: duplicate-alias shadowing is the
known failure class of this fleet. Any alias scheme must keep every exposed
id uniquely reachable through `/v1/models`.**
**[read]** Service-level suites in `tests/services/`: `llama-cutover.sh`,
`radiance-relocation.sh`, `vllm-dashboards.sh`, `amd-gpu-naming.sh`,
plus the forgejo lanes. Model/alias pinning suites (blast radius when ids
move): `tests/pipeline-models/surface.sh` — `CAT=".opencode/opencode.jsonc"`
(:186), `SERVED = "qwen3.8-flash-next-radiance-long-context"` (:383), M1
asserts the routes table puts the served lane on **both** `route:planning` and
`route:code` (:388), M7 asserts the kickoff `Priority` bullet
(:797-854) — plus `tests/provider-loops/`, `tests/legacy-agent-routes/`,
`tests/agent-board-coord/`, `tests/cf178-model-routes/surface.sh` (new,
cf-178).
**[read]** Env laws: `helm` lives at `~/.local/bin` →
`PATH=$HOME/.local/bin:$PATH` first (AGENTS.md; else pytest mass-skips its
helm-guarded tests — `test_peer_uniqueness.py` is exactly such a suite:
`pytestmark = skipif(not L.helm_ready())`). `python3 -m pytest`, never bare
`python`. Per-directory pytest (basenames duplicate). Fresh worktrees need
`helm dependency update charts/<name>` before render.

## 10. Prose/config surfaces that name model ids (AD-179(1) edit set)

**[read]** Role/pin literals live in: `.rulesync/subagents/*` (agent
frontmatter model rows), `.agents/loops/*.md` (the reconciler runner row —
`.agents/loops/card-reconcile.md`; note `pipeline-worker.md` is retired,
`enabled: false`, owner-owned only), `AGENTS.md` (**generated** — edit
`.rulesync/rules/` and `rulesync generate`), and the skills
`.rulesync/skills/{pipeline-models,pipeline-kickoff,boards}`. cf-178's
stat-list confirms the pinning weight sits in tests: 136 files, ~7 of them
`tests/cf178-*` surface suites.
**[read]** Out of bounds: `~/.config/opencode/opencode.json` (machine-global,
owner-only; the `gpu-moe` disposition is owner leg U-5 per AGENTS.md and
`pipeline-models:117`) — **record as an owner leg, no agent edits it.**

## 11. Card checklist implications (Services: gpu, proxy-local)

**[read]** `Services: gpu` → the ApplicationSet seat is
`services/gpu/prod/values.yaml` `charts:` (a `litellm:` key → Application
`gpu-litellm`, `namespace: default`, `ServerSideApply: "false"`) + the chart
`charts/litellm/`. `Services: proxy-local` → the **hub** leg
`services/proxy-local/prod/values.yaml` `llama` entry is the only ingress
decision point there, and it is where the `/ui/` vs `/v1` split question
(§6) lives — the AD-179 proxy-local scope is that entry (retarget or add), not
a new hub host, unless a second public host is wanted, which the
host-collision law (§6) then governs.
**[read]** Trio law recap (AGENTS.md + skill): chart entry + ApplicationSet
values entry + proxy values entry, plus `custom-values/gpu/prod-values.yaml`
**only when secrets exist**. Today's router needs no custom-values leg (§6);
LiteLLM with master keys does.

## 12. Gotchas to carry into planning

1. **[read]** Never rename the `llama-swap` PVC / its models mount — the radiance
   lanes share it (PVC name **[prior]**; `existingClaim` idiom + `modelsPvcSize`
   root value **[read]**; `LLAMA_CACHE: /models` at values.yaml:1011).
2. **[read]** Directory mount, not `subPath`, for any hot-reloaded ConfigMap
   (values.yaml:1408-1412).
3. **[read]** `includeAliasesInList` semantics: aliases must be enumerable in
   `/v1/models` or model-enumerating clients (Open WebUI, Pictaria) go blind —
   and cf-178's discovery-first procedure (§4) breaks.
4. **[read]** Bare-id uniqueness is enforced by the *engine*, not the validator
   (§9) — sync green ≠ routing correct.
5. **[read]** A trailing comment on a bare `version:`/`repository:` pair breaks
   the key-as-chart-name appset manager; don't put inline `# renovate:`
   annotations on chart pins in services values (AGENTS.md References).
6. **[read]** app-template subcharts can't see top-level values (`domain`,
   `clusterName` render empty inside `app-template:`) — domain-dependent env
   belongs in parent-side templates (skill ANTI-HYBRID/gotchas).
7. **[read]** Idle-lane shape: a resting lane's Service has **no endpoints** and
   llama-swap "neither health-checks nor hides peers" → loud 502. LiteLLM's
   own health-check/fallback semantics change that shape — decide explicitly
   whether the loud-502 law (documented in `pipeline-models:109-111` and
   `.opencode` comments) survives, because pipeline prose *relies* on it.
8. **[read]** Chart version: never hand-bump; `Set version: Y.M.1` only for a
   brand-new chart, `build-charts.yaml` owns the rest (AGENTS.md Hard rules).

## 13. NEEDS RESEARCH — do not answer here (route to `agent-research`)

1. **LiteLLM alias / `model_group_alias` + tag routing** — what aliasing
   primitives exist (model aliases, tags, headers/model-group routing), whether
   colon-suffixed ids (`x:tags`) and `qwen3.8-flash-next-radiance-long-context`
   style ids are legal alias names, and whether per-alias `limit.context` /
   capabilities can be advertised in `/v1/models`.
2. **Runtime reload path** — admin API vs ConfigMap watch vs SIGHUP: exact
   endpoint/auth, whether reload is in-place (connection-drop profile), and
   whether it survives pod restarts in GitOps (config authority = Git, always).
3. **Does `body.priority` survive?** radiance is higher-wins (9/5/1-era ladder,
   8 trios); do LiteLLM request-priority/queueing or `router_settings`
   equivalents preserve per-class queueing, or must the class lanes become
   alias groups over the same backend with the priority sent downstream?
4. **`/metrics` names + official Grafana dashboard** — exact LiteLLM metric
   names/labels, whether an official dashboard/gnetId exists, and how
   alias→resolved-model, token counts, reasoning budget and fallback events
   surface per request (logs vs metrics vs Postgres).
5. **Context-size-threshold routing** — who counts tokens (client budget vs
   proxy tokenizer), the cost of counting on big prefills, and the routing
   rules for 262144 / 524288 / 1048576 backends — including what a **resting
   lane** looks like (the 502 shapes) and whether LiteLLM retries/hides them
   (interacts with gotcha 7).
6. **Chart shape + Postgres** — official LiteLLM Helm chart vs an app-template
   chart here (skill step 2 decision tree), and whether a Postgres (CNPG,
   `charts/n8n` medium-tier reference) is required for the logging/virtual-key
   features — i.e. does requirement (3) force the DB leg.
7. **OpenAI-surface parity** — `/v1/models` (alias-visible), `:tags`/`:caption`
   aliases, `/v1/audio/transcriptions` (whisper child), embeddings, and the 2h
   streaming timeout behavior through LiteLLM.

## 14. Owner legs (agent-owned: none of these)

- `~/.config/opencode/opencode.json` `gpu-moe` row disposition (drop or
  repoint) — U-5.
- Live Grafana sync of `radiance-fleet` / any new dashboard panel set.
- Any scheduler/loop toggle or fingerprint approval (AGENTS.md).
- Merging / PR creation (AGENTS.md Hard rules — work ends at local commit).
