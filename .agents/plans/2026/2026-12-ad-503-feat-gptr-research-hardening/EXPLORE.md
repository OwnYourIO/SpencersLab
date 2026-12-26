# EXPLORE.md — AD-503 gptr research hardening

## SearxNG deployment + engines

Scout: `agent-explore` (read-only). Branch verified in this checkout:
`git branch --show-current` => `ad-503-feat-gptr-research-hardening`
(linked worktree, not `main`). Date of grounding: 2026-12-25.
No `admin-*` server was used; no file outside this ticket folder was written.

### 1. Where SearXNG is deployed

- **Internal chart, not external**: `charts/searxng/` — exactly five files:
  `Chart.yaml`, `Chart.lock`, `values.yaml`, `templates/secret-searxng.yaml`,
  `templates/pvc-searxng-default.yaml`. No `charts/searxng/tests/` directory.
  `Chart.yaml:1-8`: name `searxng`, chart `version: 2026.12.3`,
  `appVersion: 2026.10.9`, sole dependency `app-template 5.0.1`
  (bjw-s-labs). `Chart.lock:1-6` pins the same app-template digest.
- **Image pin** (`charts/searxng/values.yaml:16-20`): `searxng/searxng`,
  immutable date-commit tag `2026.10.9-f4822b3fc` (comment: verified
  2026-10-10 against Docker Hub). The chart has a `redis` sidecar container
  (`values.yaml:46-55`, `redis:8.12.2`, `REDIS_URL: redis://localhost:6379/0`
  at `:25`), service port 8080 (`:62-67`), 1Gi RWO PVC named `searxng`
  (`templates/pvc-searxng-default.yaml:1-11`, mounted as `existingClaim` at
  `values.yaml:69-72` -> `/etc/searxng`).
- **Two instances only, one shared chart**: `grep searxng
  services/*/prod/values.yaml` hits only `services/dev/prod/values.yaml`
  and `services/gpu/prod/values.yaml` for the chart entry. Each carries
  only `charts.searxng: {namespace: default, ServerSideApply: "false"}`
  (dev `:109-111`; gpu `:81-83`). Ingress: dev `ingress.subdomains.searxng
  = {service: dev-searxng, port: 8080}` (dev `:187-189`, LAN-only, no
  `clusterBase`/`serviceName`); gpu `searxng: {serviceName: searxng,
  service: gpu-searxng, port: 8080}` (gpu `:597-600`).
- **How the chart becomes Applications**: `charts/base/templates/
  appset-charts.yaml:16-42` — the `charts:` list is a matrix generator;
  each element becomes Application `{{ .serviceName }}-{{ .appName }}`
  (`:42`), i.e. `dev-searxng` / `gpu-searxng`, `targetRevision: main`
  (`:55`), `domain`/`clusterName`/`serviceName`/`appName` as helm
  parameters (`:71-82`). Only the top-level `<appName>:` key of the
  service values / custom-values is merged into `valuesObject` (`:36`,
  `:120-123`) — for searxng that is just the `bitwardenIds` slice below.

### 2. settings.yaml / engine handling — one in-repo home, no `keep_only`

- **Sole settings source**: `charts/searxng/templates/secret-searxng.yaml`
  — an `ExternalSecret` (`:1-5`, `refreshInterval: 1h` `:6`, target Secret
  named `searxng` `:7-9`) whose `target.template.data` carries
  `SEARXNG_SECRET_KEY` (`:13`) and a literal `settings.yml` block
  (`:14-148`). Header (`:15-27`): "GitOps-managed SearXNG settings, merged
  over built-in defaults" — `use_default_settings: true` (`:28`),
  `server.secret_key` + `image_proxy: true` (`:29-31`), `search.formats:
  [html, json]` (`:32-38`, json is what the MCP servers consume; without it
  `/search?format=json` is 403).
- **Engines are per-entry `disabled:` flips, never `keep_only`**: the
  `engines:` list (`:39-148`) has **51 entries: 21 `disabled: false`,
  30 `disabled: true`**. Enabled extras (`:41-82`): bing, yandex, yahoo,
  privacywall, wolframalpha, tineye, openlibrary, codeberg, sourcehut,
  huggingface, ollama, microsoft learn, national vulnerability database,
  discuss.python, fdroid, apk mirror, google play apps, yandex images,
  imgur, giphy, privacywall images. Disabled: the 8 piracy/file-index
  engines (`:83-98`, AD-484 category flip), 7 operator-disabled defaults
  (`:99-113`: google cse, google cse images, wiby, lingva,
  mymemory translated, dictzone, askubuntu), and 15 IP-blocked engines
  (`:114-148`: brave family, qwant family, google family, reuters,
  pinterest). `grep keep_only` over the whole repo: **zero matches** —
  no allowlist/`keep_only` mechanism exists anywhere. No `weight:` /
  `categories:` overrides exist in the template either; unlisted engines
  take upstream defaults via `use_default_settings: true`.
- **Only `secret_key` rides Bitwarden**: `data:` (`:149-160`) pulls
  property `password` from store `bitwarden-login`, key =
  `{{ index .Values "bitwardenIds" "searxng" }}` (`:156`). The UUIDs live
  in `custom-values/<cluster>/prod-values.yaml` as the top-level
  `searxng.bitwardenIds.searxng` slice only (dev
  `f90806ff-8ee5-435d-b2e2-b4ed0176d701` at `custom-values/dev/
  prod-values.yaml:157-164`; gpu `b68399c2-ab7c-41fd-9ab0-b3c101672961`
  at `custom-values/gpu/prod-values.yaml:275-277`). The chart sentinel is
  `charts/searxng/values.yaml:1-2` (`OVERRIDE_VIA_CUSTOM_VALUES`).
  Engine enable/disable is therefore a **repo edit**, not a Bitwarden
  change (the AD-484 correction, recorded in that ticket's EXPLORE §2).
- **How the override reaches the pod**: the rendered Secret is mounted by
  `app-template` persistence `settings` (`charts/searxng/values.yaml:
  73-84`): `type: secret`, `name: searxng`, `globalMounts` at
  `/etc/searxng/settings.yml` with `subPath: settings.yml` — shadowing
  the PVC `config` mount at `/etc/searxng`. Rationale in comments
  (`:74-79`): the image entrypoint never writes to an existing
  `settings.yml`, so shadowing is safe; `subPath` refreshes only on pod
  restart, covered by the `reloader.stakater.com/auto: "true"`
  annotation (`:12-13`). The main container also gets `envFrom:
  secretRef: searxng` (`:27-29`). **Consequence**: one template feeds
  both clusters — there is no per-cluster engine divergence possible
  without adding templating; and a settings change is only effective
  after ArgoCD resync + pod restart, not at the 1h ESO refresh alone.

### 3. How gptr-mcp reaches SearXNG

- **Dev only, via hivetools**: `services/dev/prod/values.yaml:687-739`
  `hivetools.mcp.gptr-mcp` — image
  `git.spencerslab.com/curatedforest/gptr-mcp:main` (`:689`), transport
  `streamable-http`, `mcpPort: 8000` (`:690-691`). Env: `RETRIEVER=searx`
  (`:729-730`) and `SEARX_URL=http://dev-searxng.default.svc.cluster.local:8080`
  (`:731-732`) — an in-cluster ClusterIP literal, not the public/LAN host.
  Rendered by `charts/hivetools` as `MCPServer mcp-gptr-mcp`. No
  `gptr-mcp` entry exists in `services/gpu/prod/values.yaml`.
- **Client side**: `.opencode/opencode.jsonc:91-95` `dev-gptr-mcp` ->
  `https://mcp.dev.scifi.farm/gptr-mcp/mcp` (no oauth/headers).
- **Do not confuse with the other two SEARX consumers**:
  (a) `mcp-searxng` (`isokoliuk/mcp-searxng:2.15.0`) — dev
  `services/dev/prod/values.yaml:473-507` (`SEARXNG_URL` at `:499-502`,
  top-level `env:`) and gpu `services/gpu/prod/values.yaml:1725-1759`
  (`SEARXNG_URL=http://gpu-searxng...` at `:1753-1754`, inside
  `podTemplateSpec` container env — placement differs, runtime same);
  client `dev-searxng` -> `https://mcp.dev.scifi.farm/searxng/mcp`
  (`.opencode/opencode.jsonc:68-76`). (b) the `gpt-researcher` backend
  chart uses `SEARX_URL: "https://searxng.{{ .Values.domain }}"`
  (`charts/gpt-researcher/templates/secret-endpoints.yaml:28`) — a plain
  Secret, public/LAN host, not the gptr-mcp path.

### 4. Existing tests touching searxng

- **`tests/services/ad-484-searxng-engines.sh`** — the engine-roster
  contract: copies `charts/searxng` to `/tmp/opencode`, `helm dependency
  update` + lint + `helm template --set bitwardenIds.searxng=test-uuid`,
  parses the rendered ExternalSecret `settings.yml`. t1 (`:129-174`):
  roster names unique, all 8 piracy/file-index engines `disabled: true`.
  t2 (`:176-219`): 17 keep-enabled engines stay `disabled: false`; dict
  engines + IP-blocked family stay `disabled: true`; no `OVERRIDE_*`.
  Header (`:7-18`) notes dev extends the junk list in the same commit as
  each template flip (parity pin).
- **`tests/services/dev-mcp-fleet.sh`** — C01 t1-t5 (dev chart entry,
  lint/render, custom-values slice, LAN ingress) and t7 (`:823-836`,
  mcp-searxng image / `SEARXNG_URL` / native-HTTP env). **Stale pin
  observed**: t7 expects `isokoliuk/mcp-searxng:2.14.0` (`:827`) and
  `tests/renovate/services-values-pins.sh:392,398` likewise, while both
  values files now carry `2.15.0` (dev `:475`, gpu `:1727`) — a
  likely baseline red for the test session to adjudicate; not run here.
- **`tests/services/ad-388-gptr-mcp.sh`** t1 (`:122-130`) pins
  `RETRIEVER=searx` + the exact `SEARX_URL` literal on the rendered
  `mcp-gptr-mcp`; t2 pins the `dev-gptr-mcp` client row.
  **`tests/services/ad-484-gptr-retrieval.sh`** t1 (`:144`) pins
  `SEARX_URL` unchanged alongside the retrieval env.
- Incidental only: `tests/services/dev-forgejo-runner.sh` t9 (searxng in
  the approved dev ingress subdomain set), `tests/agent-perms/surface.sh`
  + `tests/services/forgejo-mcp.sh` (`global-searxng*` permission rows),
  `charts/gpt-researcher/tests/test_render.py` (SEARX_URL compose).

### 5. Live read-only cluster grounding (2026-12-25)

Servers used: `readonly-dev-kubernetes`, `readonly-gpu-kubernetes`,
`dev-searxng` (MCP `/config` probe). **No `admin-*` calls; no pod exec
(no tier grants it).**

| | dev | gpu |
|---|---|---|
| Pod | `dev-searxng-688bf945f8-5rqx6`, Running 2/2, started 2026-12-14T14:49:40Z, 9 restarts/container | `gpu-searxng-78c6f65bf5-9pgdg`, Running 2/2, age 13h |
| Deployment | `dev-searxng`, 1/1 ready, image `searxng/searxng:2026.10.9-f4822b3fc`, redis `8.12.2` | `gpu-searxng`, 1/1 ready, same images |
| Service | `dev-searxng`, ClusterIP `10.43.3.74`, 8080 -> 8080 | `gpu-searxng`, ClusterIP `10.43.243.91`, 8080 -> 8080 |
| Volumes/mounts (both) | `config` PVC `searxng` -> `/etc/searxng`; `settings` Secret `searxng` -> `/etc/searxng/settings.yml` `subPath: settings.yml` (matches repo) | same |
| `SEARXNG_BASE_URL` (live, dev) | `https://` — the `{{ .Values.domain }}` at `charts/searxng/values.yaml:22` renders empty inside the app-template subchart (known gotcha) | not read |
| ExternalSecret `searxng` | `Ready=True` / `SecretSynced`, last transition 2026-12-19T02:20:33Z, `refreshInterval: 1h`, remoteRef key `f90806ff...` | `Ready=True`, last transition 2026-12-19T08:41:50Z, remoteRef key `b68399c2...` |

**Live engine state diverges from the repo on dev only — the key finding:**
parsing the live ExternalSecret template (engine roster only, no secret
values read) and a fresh `dev-searxng.searxng_instance_info`
(`includeEngines/includeDisabled, refresh: true`, `/config` via the
`http://dev-searxng.default.svc.cluster.local:8080` instance):

- **Repo** (both clusters' source): 51 entries, 21 enabled / 30 disabled,
  8 piracy engines disabled.
- **gpu live**: identical to repo — 21 enabled / 30 disabled, all 8
  piracy engines disabled.
- **dev live**: 29 enabled / 22 disabled — the 8 piracy/file-index
  engines (`1337x`, `nyaa`, `annas archive`, `library genesis`,
  `btdigg`, `tokyotoshokan`, `openrepos`, `findfiles`) are still
  `disabled: false` in both the live ExternalSecret and the live
  `/config` enabled list (which also confirms unlisted upstream
  defaults — e.g. `duckduckgo`, `github` — are enabled, as
  `use_default_settings: true` implies). Dev's pod predates the AD-484
  flip (started 2026-12-14; flip landed 2026-12-23), so this is a sync
  lag, not a config divergence: the template on `main` already carries
  the flips, but dev has not resynced/restarted since.
- **Could not read / not read**: the `searxng` Secret's data itself
  (deliberately not fetched — it carries `secret_key`); no `/search`
  probe was run (only `/config` via instance_info); ArgoCD Application
  sync state was not probed (the lag is inferred from ES/pod
  timestamps, not an Application read); the machine-global
  `global-searxng` client definition lives outside this repo
  (`~/.config/opencode/opencode.json`, not read). All live reads were
  `readonly*`/`dev-*` only.

### Gotchas for planning

- Engine curation is a single shared template edit
  (`charts/searxng/templates/secret-searxng.yaml`) affecting both
  clusters; hardening that only flips `disabled:` does not take effect
  on dev until ArgoCD resync + pod restart (subPath mount).
- Render-green is not live-green: `ad-484-searxng-engines.sh` passes on
  the repo while dev still serves the pre-AD-484 roster — any AD-503
  engine work needs a live `/config` (or ExternalSecret) verification
  leg, not just the render test.

## LiteLLM Small group + thinking-off

Grounded on branch `ad-503-feat-gptr-research-hardening` (verified
`git branch --show-current`; not `main`). Read-only: no files outside
this ticket folder were written. No AD-503 facts exist in-repo yet
(grep for `AD-503` hits only this worktree's `.git` pointer) — the
`Quick` group and any thinking-off row are new work, not a rename of
something shipped.

### 1. Where model groups are defined — `charts/litellm/values.yaml`

Single home: `config: &litellmConfig` (`:142`), `model_list:` at
`:380`. There is no per-group templating; every row is a literal
`- model_name:` entry. Current census: **26 rows / 22 unique names**.

- `Small` — `:388-398`, **exactly one row, no `order`, no
  `model_info.id`**: `hosted_vllm/swift-qwen4-35b-tp1` on
  `http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1`,
  `api_key: none`, `timeout`/`stream_timeout: 7200`;
  `model_info: {max_input_tokens: 1048576, supports_reasoning: true,
  reasoning_effort_levels: ["none", "low", "high", "xhigh"]}`.
  It is the renamed former `Fast` row (`:381-387`, AD-441 header).
- `Medium` — `:399-443`, **three-member `order` group**: order 1
  `muse-glimmer-30b-i4r` / `gpu-radiance-glimmer-q4-tp2`
  (`id: medium-glimmer-q4-tp2`, 1048576, 5 levels incl. `medium` +
  `high`), order 2 `swift-flash-tp2` / `gpu-radiance-swift-flash-tp2`
  (`id: medium-swift-flash-tp2`, 524288), order 3
  `qwen3.8-flash-next-tp2` / `gpu-radiance-flash-tp2`
  (`id: medium-flash-tp2`, 524288). `order` sits inside
  `litellm_params`; the header comment `:399-404` states the failover
  law: "the lowest `order` present wins". Members are deliberately
  unanchored/literal so a future backend change can be a dynamic API/MCP
  add of the same name.
- `Large` — `:453-460`, one `openrouter/qwen/qwen3.8-2.4t-a95b`
  placeholder (`api_key: os.environ/OPENROUTER_API_KEY`, inert without
  the secret, no `max_input_tokens`, levels flagged UNPROVEN at
  `:450-452`).
- `Experiment` — `:820-839`, `order: 1` `muse-glimmer-30b-i8` on
  glimmer-q8-tp2 + `order: 2` `openrouter/qwen/qwen3.8-27b`
  placeholder.
- The closest precedent for a **new named group** is the C31 voice
  groups: `Listen` ×1, `Speak` ×2 (`order: 1` ming / `order: 2`
  breeze), `Embedding` ×1 — `:713-750`, `openai/<served-id>` prefix,
  `api_key: none`, `model_info` carrying only a distinct `id`.
- Also present: 7 `lane:<model>[-i4r]-<tp>-<window>` rows (`:511-667`),
  `vision` (`:797-807`, same swift-tp1 bytes as Small), the bare rows
  `qwen3-embedding-0.6b` / `qwen3-asr-1.7b` / `ming3-tts-0.5b` /
  `qwen3-embedding-4b` / `breeze-tts-2` / `whisper-large-v3` /
  `swift-spellbreaker-q6k` (`:681-783`, no `model_info`).
- Router shape: `router_settings` at `:252-253`
  (`routing_strategy: simple-shuffle`, `num_retries: 2`,
  `max_fallbacks: 3`, `enable_pre_call_checks: true`). The
  `context_window_fallbacks` map (`:322-325`) has **only 3 entries,
  all `lane:*` → `lane:swift-tp1-1m`** — tier groups (`Small`,
  `Medium`, …) are **not** chain members; the chain is lane-only.
  `model_group_alias` (`:370-373`) has only the 4 raw-served-id →
  `lane:` keys.

**No `Quick`-like group exists.** `grep -i quick` over
`charts/litellm/` returns zero hits. The historical `Fast`/`Smart`
pair was retired by AD-441 (`values.yaml:381-387`;
`charts/litellm/README.md:8-14` lists only Small/Medium/Large/
Experiment; `.opencode/opencode.jsonc:258-296` carries exactly those
four tier picks). A `Quick` group would be a brand-new `model_list`
name, needing its own census pins (see §4).

### 2. Wiring into the chart — and the `services/` seat

- Rendering: `charts/litellm/templates/configmap-litellm.yaml:20-28`
  — `{{- $cfg := deepCopy .Values.config -}}`, injects
  `mcp_servers` from `.Values.mcpServers`, flips
  `general_settings.store_model_in_db` to `true` only when
  `.Values.database.enabled`, then `{{ $cfg | toYaml }}` into
  ConfigMap `litellm-config` / `config.yaml`. `toYaml` drops comments
  (header `:1-5`). A config-byte change rolls the pod via the
  `checksum/config` annotation hashing
  `configChecksumSource` (`values.yaml:868-871`, `:913`).
- **`services/gpu-ai/prod/values.yaml` has no `litellm` entry at
  all** (grep: zero hits; the file is llama-swap/strata only). The
  brief's `services/gpu-ai` premise is wrong for this repo.
- The sole seat is **`services/gpu/prod/values.yaml`**: the
  `charts:` roster entry `litellm:` at `:133-135` (namespace only,
  versionless git-path source → Application `gpu-litellm`), and the
  per-app twin `litellm:` at `:1348-1364` carrying **only**
  `database.enabled: true` + the four `bitwardenIds` UUIDs. The
  comment at `:1340-1347` states appset-charts merges only this
  top-level key into the release.
- **No `services/**/prod/values.yaml` (or anywhere under
  `services/`) carries a `config:`/`model_list` override for
  litellm** (grep for `model_list` under `services/` = zero hits;
  the only `config:` hits are other charts). The chart defaults in
  `charts/litellm/values.yaml` are therefore the authoritative,
  deployed `model_list`. Any new group lands in the chart, not in
  a service override. (`services/proxy-local/prod/values.yaml:360-381`
  only adds the `litellm.<domain>` ingress alias of the same
  `gpu-litellm` Service — host, not config.)

### 3. Thinking-off: the mechanism actually used in this repo

**There is no no-thinking row in the current LiteLLM config.**
`grep` for `reasoning_effort` (as a params key), `extra_body`,
`enable_thinking`, `chat_template_kwargs` over `charts/litellm/`
returns **zero params-level hits** — the only hits are
`model_info.reasoning_effort_levels` declarations and the
no-`reasoning_effort`-byte law comments. The golden
(`tests/golden/config.yaml`) confirms: its only thinking-adjacent
keys are the 15 `reasoning_effort_levels` lists.

What the repo actually does instead:

1. **Declare the clamp, never a default.** Every one of the 15
   reasoning rows declares `model_info.reasoning_effort_levels`
   with `"none"` first, plus `supports_reasoning: true`
   (`values.yaml:132-140`): "every local member declares
   `model_info.reasoning_effort_levels` … the proxy rounds an
   undeclared request level to the nearest declared one, so the
   declaration is the clamp". And explicitly:
   "`litellm_params.reasoning_effort` is deliberately NOT added to
   any tier member — that key is a per-deployment default only, and
   a pick-level default would mislead on failover."
2. **Thinking-off is client request-level.** A caller sends
   `reasoning_effort: "none"` (the `off`/`minimal` spellings read
   the same engine-side) in the request body; the radiance engine
   maps it to `enable_thinking=false`
   (`.agents/plans/2026/2026-12-cf-205-feat-urgency-and-model-updates/RESEARCH.md:15,32-38`;
   `.rulesync/skills/agents-models/SKILL.md:202` — "`off` is
   engine-side thinking-off handling, a client variant word, never
   an alias default"). `chat_template_kwargs` is documented there
   only as the engine-read fallback spelling, never authored in a
   LiteLLM row.
3. **`extra_body` is not a thinking channel in this tree.** Its
   only ever use was `extra_body.priority` on the retired 77
   `route:*` rows (`values.yaml:127-131`); AD-441 forbids it now —
   `tests/test_alias_surface.py:260-270` (`check_no_priority_stamps`)
   reddens on any `extra_body.priority`, and no row carries any
   `extra_body` at all.
4. `enable_thinking` / `chat_template_kwargs` appear only in
   **history outside the LiteLLM chart**: the retired llama-swap
   `:tags`/`:caption` alias precedent
   (`.agents/plans/2026-09-14-feat-llama-swap-vl-workload-aliases.md:66-77`)
   and the llama.cpp `--reasoning on` macro comment in
   `services/gpu-ai/prod/values.yaml:372-381`. Neither is live in
   `charts/litellm/` or `charts/llama-swap/values.yaml` today.

**Which model ids need per-model handling** (i.e. a new row's level
set cannot be copied from Small — the families are disjoint,
`agents-models/SKILL.md:202`):

| Engine / served id | Rows today | `reasoning_effort_levels` |
|---|---|---|
| `swift-qwen4-35b-tp1` / `-tp2` | Small, `lane:swift-tp1-1m`, `lane:swift-tp2-1m`, `vision` | `["none","low","high","xhigh"]` — **no `medium`** |
| `qwen3.8-flash-next-tp1` / `-tp2` | `lane:flash-tp1-524k`, `lane:flash-tp2-524k`, Medium `order: 3` | `["none","low","medium","xhigh"]` — **no `high`** |
| `swift-flash-tp2` | `lane:swift-flash-tp2-524k`, Medium `order: 2` | `["none","low","medium","xhigh"]` |
| `muse-glimmer-30b-i4r` / `-i8` | `lane:glimmer-q4/q8-tp2-1m`, Medium `order: 1`, Experiment `order: 1` | `["none","low","medium","high","xhigh"]` (full) |
| `openrouter/qwen/qwen3.8-2.4t-a95b`, `openrouter/qwen/qwen3.8-27b` | Large, Experiment `order: 2` | `["none","low","medium","xhigh"]` — flagged **UNPROVEN** (template inference, `values.yaml:450-452`, `:817-819`) |

Bare/non-reasoning rows (`qwen3-embedding-*`, `qwen3-asr-1.7b`,
`ming3-tts-0.5b`, `breeze-tts-2`, `whisper-large-v3`,
`swift-spellbreaker-q6k`) carry no `model_info` and no levels —
thinking-off does not apply to them. A multi-member `Quick` group
would additionally need a distinct `model_info.id` per member (the
Medium/Experiment/Speak pattern), because the level census is keyed
by `(model_name, model_info.id)` and single-id rows (Small, lanes,
vision) key on `(name, None)`.

**Collision warning for the plan:** forcing thinking off per-row
via `litellm_params.reasoning_effort: "none"` or
`extra_body.chat_template_kwargs.enable_thinking: false` would
break the enforced no-effort-byte law (see §4). If the card wants a
row-level default, that needs an explicit ruling + test re-pin, not
a silent row edit; the shipped precedent is request-level
`reasoning_effort: "none"` against a declared `"none"` level.

### 4. Tests pinning the groups

Tests live in **`charts/litellm/tests/`** (there is no
`tests/litellm/` directory). The pins a new `Quick` group must
move, in order of bite:

- `test_ad441_tier_surface.py:141-176` — census is **exactly 26
  rows**: Small ×1, Medium ×3, Large ×1, Experiment ×2, 7 lanes,
  7 bare rows, Listen/Speak/Embedding; plus the rendered belt at
  `:344-380` (same 26, order sequences, `check_reasoning_effort_levels`
  on the render). `:265-292` pins the 15-row level census + no
  params default (with planted teeth).
- `test_alias_surface.py:339-349` (`check_radiance_only`) —
  `want_counts` per name + `len == 26` and `22` unique names;
  `:550-574` `check_no_effort_bytes` (no `reasoning_effort` in any
  `litellm_params`); `:577-599` levels declared on exactly the 15
  reasoning rows; `:260-270` no `extra_body.priority`;
  `:141-151` `check_reasoning_placement` (no
  `default_reasoning_effort` anywhere).
- `airouter_testlib.py:886-902` — `REASONING_EFFORT_LEVELS`, the
  15-entry `(name, id) → levels` table `check_reasoning_effort_levels`
  (`:905-938`) grades against, also forbidding any params default.
  A new reasoning member needs an entry here; `TIER_MODEL_NAMES`
  (`:156`) is the 4-tier tuple.
- `test_ad437_c31_tier_groups.py` — the Listen/Speak/Embedding
  shape precedent (`:28-58`, rendered 26 at `:77-91`).
  `test_ad437_c05_restructure.py:148-159`,
  `test_ad437_c14_alias_f4.py:137-198`,
  `test_ad437_c26_bare_rows.py:82-95` also pin the 26-row census /
  4-alias / 3-fallback counts.
- `test_fallback_chain.py` — chain monotonicity / terminal
  `lane:swift-tp1-1m` / lane-only sources; a `Quick` member that is
  a 524288-rung row would need a chain decision, a 1M row none.
- External: `tests/cf178-model-routes/surface.sh:219-225` asserts
  Small is exactly 1 row on `hosted_vllm/swift-qwen4-35b-tp1`;
  `tests/litellm-catalog/surface.sh:199-252` set-compares rendered
  `model_list` names against the `.opencode/opencode.jsonc` catalog
  (a client-addressable `Quick` pick would need a catalog row there
  too — cf. `opencode.jsonc:258-296`).

### 5. Golden / render fixtures a new `Quick` group needs

- **`charts/litellm/tests/golden/config.yaml`** — the captured
  rendered ConfigMap DATA (26 rows; `Small` at `:106`, only
  `reasoning_effort_levels` thinking keys). `test_config_golden.py:88-99`
  asserts parsed-YAML equality of a fresh render against it, so any
  `model_list` change reddens it until re-captured. Re-capture is a
  **test-session-only act** via the `CAPTURE` recipe
  (`test_config_golden.py:29-43`); `golden/README.md:1-8` states
  "Re-capture happens only through the test session — a silent
  rehash defeats the pin." The Swift-pair pin at
  `test_config_golden.py:132-156` reads the golden directly and
  survives a `Quick` addition unchanged.
- No other golden/render fixture exists for litellm: the chart has
  no `tests/fixtures/` and no other `golden/` directory; the
  `airouter_testlib.rendered_config()` render is the single render
  surface every suite reads. `charts/litellm/README.md` (tier
  surface, `:6-45`) and `.opencode/opencode.jsonc` tier-pick block
  (`:258-296`) are the two doc/catalog surfaces naming the groups
  by hand and would need a `Quick` entry if it becomes
  client-addressable.

### Open questions

- Needs research: no. But needs a ruling before dev: (1) which
  backend(s) `Quick` rides (that fixes its level set per §3 and
  whether it needs distinct `model_info.id`s), and (2) whether
  thinking-off for `Quick` is request-level
  `reasoning_effort: "none"` (shipped precedent, no test change) or
  a row-level default (collides with the no-effort-byte law and
  needs a test re-pin — see §3 collision warning).

## gptr-mcp current wiring

Scout: `agent-explore` (read-only). Branch verified in this checkout:
`git branch --show-current` => `ad-503-feat-gptr-research-hardening`
(linked worktree, not `main`). Date of grounding: 2026-12-25.
No `admin-*` server was used; no file outside this ticket folder was
written. Repo reads only — no live cluster probe in this section
(the prior SearxNG section already grounded the live dev state).

### 1. The one instance: `services/dev/prod/values.yaml` `hivetools.mcp.gptr-mcp`

Exactly one entry exists in the whole tree: `grep gptr-mcp services/
custom-values/` hits only `services/dev/prod/values.yaml:687`
(plus the header comment at `:678`). No `gpu`/`home`/other cluster
carries it; `grep -i dev-research|research-ddg` over the repo is
zero hits — a second instance is new work, not a rename of something
shipped.

Entry shape (`services/dev/prod/values.yaml:687-759`):

- `enabled: true` (`:688`), `image:
  git.spencerslab.com/curatedforest/gptr-mcp:main` (`:689`),
  `transport: streamable-http`, `mcpPort: 8000` (`:690-691`).
  `:main` + `Always` pull is deliberate and temporary: the comment
  at `:682-686` records the forge-registry ruling (2026-12-19,
  option b — ghcr had no tag to pull) and "until this container's
  first calendar build lands". `imagePullPolicy: Always` lives in
  `podTemplateSpec` (`:750-751`). No `proxyPort` is set (the chart
  defaults the ingress proxy port to 8080 — see §4), no `args`,
  no `toolsFilter`, no `labels`, no `serviceAccount`.
- `oidc:` is commented out (`:692-694`, audience would be
  `gptr-mcp`): the server is unauthenticated at the MCP layer,
  like the rest of the dev fleet.
- `resources` (`:696-702`): limits `1` CPU / `2Gi`, requests
  `250m` / `1Gi` ("Research workload: tune at smoke", `:695`).
- `podTemplateSpec` (`:746-759`) carries only the `mcp` container's
  `imagePullPolicy` and a 65532 non-root, drop-ALL securityContext.
  There is no container-level `env`/`envFrom` override — all
  runtime config rides the top-level `env:` list (see below).

**Full env block** (`:703-739`) — ten entries, all literal
`name:`/`value:` strings, no `valueFrom`:

| Env | Value | Lines |
|---|---|---|
| `MCP_TRANSPORT` | `streamable-http` | `:704-705` |
| `OPENAI_BASE_URL` | `https://ai-router.spencerslab.com/v1` | `:706-711` |
| `FAST_LLM` | `openai:Small` | `:715-716` |
| `SMART_LLM` | `openai:Medium` | `:717-718` |
| `STRATEGIC_LLM` | `openai:Medium` | `:719-720` |
| `EMBEDDING` | `openai:Embedding` | `:727-728` |
| `RETRIEVER` | `searx` | `:729-730` |
| `SEARX_URL` | `http://dev-searxng.default.svc.cluster.local:8080` | `:731-732` |
| `MAX_SEARCH_RESULTS_PER_QUERY` | `15` | `:736-737` |
| `CURATE_SOURCES` | `true` | `:738-739` |

`secrets:` (`:740-745`) is a single list-map entry: Secret
`gpt-researcher-llm-key`, key `OPENAI_API_KEY`,
`targetEnvName: OPENAI_API_KEY`. The seat is the backend chart's
ExternalSecret (`charts/gpt-researcher/templates/
secret-gpt-researcher-llm-key.yaml:13,19,24-32`) — shared with
`charts/gpt-researcher`, single-key, so the list-map form is legal
(the `:741-742` comment says so). No Bitwarden UUID is owned by
gptr-mcp itself; the only `hivetools.bitwardenIds` entry is
`mcp-sso` (`services/dev/prod/values.yaml:293-295`).

**What is absent, and is pinned absent:** `grep` for
`CONTEXT_FILTER`, `duckduckgo`/`DDG`, `SEARCH_DEPTH`, `DEPTH`
over `services/dev/prod/values.yaml`, `containers/gptr-mcp/`,
`charts/hivetools/` and `charts/gpt-researcher/values.yaml`
returns zero hits. `CONTEXT_FILTER` stays `AUTO` by AD-401 ruling
and `tests/services/ad-484-gptr-retrieval.sh` t2 (`:173-178`)
forbids `CONTEXT_FILTER`/`SMART_LLM_MODEL`/`HF_HOME`/`CURATOR_*`
on the rendered server; `tests/services/ad-484-embeddings-audit.sh`
t2 (`:145-147`) also forbids `VECTOR_STORE`. No depth knob of any
name is set on either the MCP entry or the backend chart
(`charts/gpt-researcher/values.yaml:53-106` — its env is the
same tier/`RETRIEVER`/`SEARX_URL`/`EMBEDDING`/`HF_HOME` set, in
`name: value` map form, with `FAST/SMART/STRATEGIC` on the older
`openai:Fast`/`openai:Smart` spellings at `:87-89`). The MCP
entry's tier spellings (`Small`/`Medium`, `:715-720`) are the
AD-483 repin; do not copy the backend's spellings into it.

### 2. Adding a second instance (`research-ddg` / `dev-research-ddg`)

The chart renders `mcp.*` as a **map**, not a list: a second
sibling key under `hivetools.mcp:` in `services/dev/prod/values.yaml`
is the whole server-side act. Evidence:

- `charts/hivetools/templates/generic-mcpserver.yaml:1` —
  `{{- range $name, $config := .Values.mcp }}` with the
  `enabled != "false"` gate at `:2`; the object name is derived:
  `mcp-{{ $name }}` (`:7`). `image`/`transport` are `required`
  (`:14-15`); `env`, `secrets` and `podTemplateSpec` pass through
  verbatim via `toYaml` (`:41-44`, `:49-52`, `:53-56`). There is
  no schema, no count cap and no uniqueness check in the chart.
- `charts/hivetools/templates/generic-mcp-ingress.yaml:42-55` —
  the same range emits one path per enabled, non-`noIngress`
  entry: `path: /{{ $name }}` -> backend
  `mcp-mcp-{{ $name }}-proxy`, port `proxyPort | default 8080`
  (`:55`). So a `research-ddg` key renders `MCPServer
  mcp-research-ddg` and ingress `/research-ddg` ->
  `mcp-mcp-research-ddg-proxy:8080`, while its `mcpPort` (backend
  port, 8000 for gptr-mcp) stays a separate field.
- Helm deep-merge makes the addition additive: the service's
  `hivetools:` map becomes the release's `valuesObject`
  (`charts/base/templates/appset-charts.yaml:36`, via the
  `charts.hivetools` roster at `charts/base/values.yaml:37-39`),
  so a new sibling key does not replace the chart-default
  `kubernetes-readonly`/`kubernetes-admin` entries
  (`charts/hivetools/values.yaml:94-204`). `tests/services/
  dev-mcp-fleet.sh` t11 (`:928-930`) states the exact-set law this
  preserves — and §5 notes it is already stale.

Duplicates: **two entries under the same key are impossible** —
YAML map keys collapse (last wins) and the range would emit one
server. Distinct keys are fine. Reusing the same `image: …:main`,
the same `env` names and the same `secrets` entry across two
servers is also fine: the duplicate bans in the tests are
*within one server* (secret-name uniqueness in
`spec.secrets`, `dev-mcp-fleet.sh` t7 `:780-791`; env-name
duplicates, `ad-484-gptr-retrieval.sh` t2 `:179-181`), not across
servers. Each instance gets its own pod and its own in-memory
`research_id` session state (entry comment `:681-682`), so the
two do not share state. No new secret, Bitwarden item or chart
change is needed if the second instance reuses the
`gpt-researcher-llm-key` seat.

**Not grounded in this repo:** what `RETRIEVER` value a
DuckDuckGo instance takes, or any DDG-specific env. Zero hits for
`duckduckgo`/`DDG` anywhere in the wiring above — that value must
come from upstream `gpt-researcher` docs/source (research leg),
not from this tree. The client side of a second instance is a
new `mcp.servers` key in `.opencode/opencode.jsonc` pointing at
`https://mcp.dev.scifi.farm/research-ddg/mcp` (path derived from
the server key, §4), plus permission grants keyed to that exact
client name (§6).

### 3. `containers/gptr-mcp/Dockerfile` — the only file in the dir

- **Base image**: `python:3.13-slim-bookworm` (`:27`). Only
  `apt-get install git` on top (`:32-33`).
- **Upstream pin**: `ARG GPTR_MCP_VERSION=63884773685b1f12c7f0d9e283b3d71a5b9b5fda`
  (`:30`), immediately preceded by the renovate annotation
  `# renovate: datasource=git-refs depName=assafelovic/gptr-mcp`
  (`:29`) — no `branch=` attribute, so the default-branch leg
  (`renovate.json:148-155`, `currentValueTemplate: "main"`)
  owns it. Install is `git clone https://github.com/assafelovic/
  gptr-mcp.git . && git checkout "$GPTR_MCP_VERSION"` (`:51-52`).
  Header (`:1-6`): upstream is dormant (last push 2025-11-07),
  default branch is `master` — a `main` pin 404s.
- **`gpt-researcher` pin**: `pip install --no-cache-dir
  "fastmcp>=2.8.0" "gpt-researcher==0.17.0" python-dotenv`
  (`:48`). Exact `==0.17.0` — the header (`:41-47`) records that
  0.16.0 shipped a `NameError` crash-loop (import below a def)
  and 0.17.0 is the newest working release. `gpt-researcher` is
  a **PyPI pin only** — it carries no `ARG` and no renovate
  comment; only the `gptr-mcp` repo itself is ARG-pinned.
  `fastmcp` is a floor (`>=2.8.0`), not a pin. The pip layer
  sits above the clone deliberately (`:35-39`) so a pin bump
  never re-pushes the PyPI bulk (torch). The header (`:8-11`)
  records the owner-accepted PyPI drift (AD-388 Q3): no second
  version lane is managed for the library.
- Runtime: non-root uid/gid 65532 user `gptr-mcp` (`:54-58`),
  `ENV MCP_TRANSPORT=streamable-http` (`:62`), `EXPOSE 8000`
  (`:63`), `ENTRYPOINT ["python", "server.py"]` (`:64`). The
  header (`:22-26`) notes `server.py`'s `run_server()` forces
  SSE whenever `/.dockerenv` exists — absent on K8s pods, so
  the pod honours `streamable-http` and only a local
  `docker run` downgrades. No embedding bake: the
  sentence-transformers layer was dropped 2026-12-19 (`:12-16`).

### 4. Client: `.opencode/opencode.jsonc` `dev-gptr-mcp`

Inside `mcp.servers` (`:27-28`), at `:91-95`:

```jsonc
"dev-gptr-mcp": {
  "type": "remote",
  "url": "https://mcp.dev.scifi.farm/gptr-mcp/mcp",
  "disabled": false
}
```

That is the whole entry. **No `timeout` object** (unlike the
neighbouring dev-fleet entries, e.g. `dev-playwright` at
`:50-58`) — execution inherits OpenCode's 12 h default so
`deep_research` can outlive the 60 s fleet pair; `tests/services/
ad-388-gptr-mcp.sh` t2 (`:200-201`) pins the absence. **No
`oauth`, no `headers`, no `env`** — the comment at `:86-90`
states the credential-free fleet shape: the key rides server-side
in `hivetools.secrets[]` (§1). The client key (`dev-gptr-mcp`)
and the URL path (`/gptr-mcp/mcp`) are independent fields: the
key is the lookup name for tool prefixing and permission rows,
the path is the ingress route derived from the hivetools key.
The machine-global config (`~/.config/opencode/opencode.json`)
was not read — this entry is project-scoped only.

### 5. How `charts/hivetools` renders `mcp.*`

`generic-mcpserver.yaml` (74 lines) is the whole mapping, one
`MCPServer` per map entry (`toolhive.stacklok.dev/v1beta1`,
`:4-5`), namespace `$.Values.namespace | default "default"`
(`:8`):

- `image`/`transport` required (`:14-15`); `proxyPort`/`mcpPort`
  emitted only when set (`:16-21`); `serviceAccount` (`:22-24`).
- `oidc` -> `spec.oidcConfigRef` with audience defaulting to
  `$name` (`:25-36`) — gptr-mcp leaves it off.
- `args` (`:37-40`), `env` (`:41-44`), `resources` (`:45-48`),
  `secrets` (`:49-52`), `podTemplateSpec` (`:53-56`),
  `volumes` (`:57-60`), `audit` (`:61-64`), `authz` ->
  `authzConfig` (`:65-68`) — all verbatim `toYaml` passthrough,
  no transformation, no defaults. `toolsFilter` ->
  `toolConfigRef: mcp-{{ $name }}-tools` (`:69-72`) — the only
  name-derived side resource; gptr-mcp has no `toolsFilter`, so
  no `MCPToolConfig` is rendered for it (same for the
  `configFile` ConfigMap path, `generic-mcpconfigmap.yaml`).

Env handling has two distinct layers, and gptr-mcp uses only
the first: the top-level `env:` list (name/value pairs) injected
by the operator into the `mcp` container, versus
`podTemplateSpec.spec.containers[].env`/`envFrom` overrides
(the `boards` entry uses `envFrom` at `services/dev/prod/
values.yaml:541-544` for its multi-key Secret; the `searxng`
comment at `:494-497` states the top-level form is the canonical
one). A second instance reuses exactly this shape.

Ingress: `generic-mcp-ingress.yaml` renders a single Ingress
`mcp-multi-server-ingress` (`:27`) on host
`mcp.<subDomain|clusterName>.<domain>` (`:5-8`, TLS
`cluster-wildcard-cert`), one Prefix path per enabled entry
without `noIngress: true` (`:42-43`), backend port
`proxyPort | default 8080` (`:55`) — i.e. the ToolHive proxy
port, never `mcpPort`. Chart identity: `charts/hivetools/
Chart.yaml:1-16` (`hivetools` 2026.12.9, toolhive-operator
0.82.0). The chart's own `values.yaml` ships only the two
`kubernetes-*` defaults under `mcp:` (`:94-204`); everything
else comes from the service `hivetools:` slice.

### 6. Tests pinning the names/keys a rename would break

| Test | Pins |
|---|---|
| `tests/services/ad-388-gptr-mcp.sh` t1 (`:110-112`) | exactly **one** `MCPServer` named `mcp-gptr-mcp`; image `:116`, transport/`mcpPort` `:118-121`, env tuple (incl. `RETRIEVER=searx`, `SEARX_URL` literal) `:122-129`, `EMBEDDING` shape + no `HF_HOME` `:137-140`, `OPENAI_API_KEY` secret `:141-147`, ingress path `/gptr-mcp` -> `mcp-mcp-gptr-mcp-proxy` `:154-161` |
| same, t2 (`:173-202`) | client key `"dev-gptr-mcp"` + URL `https://mcp.dev.scifi.farm/gptr-mcp/mcp`, remote/disabled shape, **no** `timeout` object |
| same, t3/t4 (`:207-245`) | `rulesync generate --check` clean; `tests/renovate/dockerfile-pins.sh` gains no new failure |
| `tests/services/ad-484-gptr-retrieval.sh` t1/t2 (`:123-127`, `:138-144`, `:173-181`) | exactly one `mcp-gptr-mcp`; `MAX_SEARCH_RESULTS_PER_QUERY=15`, `CURATE_SOURCES=true`, `SMART_LLM`/`EMBEDDING`/`RETRIEVER`/`SEARX_URL` unchanged; negative pins: no `CONTEXT_FILTER`/`SMART_LLM_MODEL`/`HF_HOME`/`CURATOR_*`, no duplicate env names |
| `tests/services/ad-388-c04-embedding.sh` t2 (`:85-99`) | `entries.get("gptr-mcp")` in the dev `hivetools.mcp` map; `EMBEDDING == openai:<litellm model_name>`, no `HF_HOME`. t3 (`:105-121`) separately pins the **backend** chart untouched |
| `tests/services/ad-484-embeddings-audit.sh` t2 (`:135-147`) | same `gptr-mcp` map key; `EMBEDDING` joins the `Embedding` group; no `CONTEXT_FILTER`/`VECTOR_STORE`/`HF_HOME` |
| `tests/containers/gptr-mcp.sh` g1-g7 (`:35-38`, `:50`, `:55`, `:61-66`, `:72-85`, `:89-92`) | renovate annotation + 40-hex `ARG GPTR_MCP_VERSION`; `python:3.13-slim-bookworm`; uid 65532; `fastmcp>=2.8.0` + `gpt-researcher` present (version itself **not** pinned — any `gpt-researcher[><=]` passes); bake-drop absence; `MCP_TRANSPORT` + `EXPOSE 8000` |
| `tests/renovate/dockerfile-pins.sh` (`:81`, `:107-108`, `:295-298`) | `GPTR_MCP_DIGEST = 63884773…` as leg-B `currentDigest` for `assafelovic/gptr-mcp` |
| `tests/agent-perms/surface.sh` A27 (`:3958-3959`) | `agent-board` MCP census is exactly `["dev-boards*", "dev-gptr-mcp*", "readonly*"]` (source + generated twin) |
| `tests/agent-board-coord/agents-md.sh:113-114` | the `AGENTS.md` `dev-<service>` row literally lists `gptr-mcp` (source: `.rulesync/rules/overview.md:717`) |

**Stale pin found (pre-existing, not caused by this run):**
`tests/services/dev-mcp-fleet.sh` t11 (`:925-935`) expects the
rendered MCPServer set to be exactly 7 — `mcp-kubernetes-readonly`,
`mcp-kubernetes-admin`, `mcp-playwright`, `mcp-renovate`,
`mcp-searxng`, `mcp-boards`, `mcp-forgejo` — and **does not
include `mcp-gptr-mcp`**, although `ad-388-gptr-mcp.sh` t1
asserts that server renders from the same slice. The two
contracts cannot both be green on a full render; the test
session must reconcile t11 (add `mcp-gptr-mcp`, and any second
instance, to the exact set). t7 (`:776-778`) likewise checks
only the four original fleet servers, plus the per-server
secret-uniqueness law at `:780-791`. None of these suites was
run here — the pins are read, not executed.

Permission grants naming the client (rulesync sources, with
generated `.opencode/agents/` twins): `.rulesync/subagents/
agent-board.md:72-78` (`dev-gptr-mcp*`, the **only** specific
grant — agent-board has no `dev*` wildcard) and
`.rulesync/subagents/agent-research.md:298-303` (`dev-gptr-mcp*`
beside a `dev*` wildcard at `:295-297`, so for research the
specific row is redundant). Prose naming it: `.rulesync/skills/
boards-intake/SKILL.md:72`, `.rulesync/skills/agents-sync/
references/permissions.md:28`, `.rulesync/rules/overview.md:260`
and `:717` (generated into `AGENTS.md:266` and `:723`).

### Gotchas: renaming `dev-gptr-mcp` -> `dev-research`

Two different renames hide behind that one phrase; they touch
different surfaces:

**Client key only** (`.opencode/opencode.jsonc:91` key +
permission rows + prose): touches the client entry, the
`agent-board` specific row (`.rulesync/subagents/agent-board.md:76`)
— without it agent-board loses the server silently behind its
deny-all baseline, since it holds no `dev*` wildcard — and the
`agent-research` specific row (`:301`, cosmetic: `dev*` at
`:295` still matches `dev-research*`). It must also move
`tests/agent-perms/surface.sh` A27 (`:3958`), `tests/services/
ad-388-gptr-mcp.sh` t2 (`:173-202`), the boards-intake and
permissions prose above, and `rulesync generate --check` (t3).
The **URL path does not have to change**: `…/gptr-mcp/mcp`
stays valid while the hivetools key stays `gptr-mcp` — key and
path are independent (§4). What changes is the tool prefix
(`dev-gptr-mcp_*` -> `dev-research_*`) and every permission
action spelling.

**Server key** (`hivetools.mcp.gptr-mcp` -> `research`):
everything above, plus `services/dev/prod/values.yaml:687`
(the MCPServer becomes `mcp-research`, ingress `/research` ->
`mcp-mcp-research-proxy`, client URL must become
`…/research/mcp`), the `oidc` audience default in the commented
block, and every `mcp-gptr-mcp` / `entries.get("gptr-mcp")` /
`/gptr-mcp` pin in §6's table. The Dockerfile's comment at
`:19-20` is the only Dockerfile mention.

**Does not change in either rename:** `containers/gptr-mcp/`
(the upstream repo is `assafelovic/gptr-mcp`, the image is
`curatedforest/gptr-mcp:main`, the uid-65532 user is
`gptr-mcp`), `charts/hivetools/` templates (parameterised by
`$name`), `charts/gpt-researcher/` and its `gpt-researcher-llm-key`
secret seat, the `RETRIEVER`/`SEARX_URL`/tier env names and
values, `renovate.json` (its `depName` is the upstream repo,
not the client name), `custom-values/` (no gptr-mcp entry), and
the upstream `server.py` tool names (`deep_research`,
`quick_search`, …). A client-key rename in particular is a
pure naming act: no image, secret or chart behaviour changes.

### Open questions

- Needs research: yes, one item — the `RETRIEVER` value (and
  any extra env) for a DuckDuckGo second instance. Zero
  evidence in this repo (§2); route to `agent-research` /
  upstream `gpt-researcher` source before dev.
- Needs a ruling before dev: whether `dev-gptr-mcp` ->
  `dev-research` means the client key only (URL and server
  key unchanged) or the server key too (URL, MCPServer name
  and ingress move with it) — the blast radius differs by
  §6's whole table; and whether a second `research-ddg`
  instance should reuse the same LLM/embedding env verbatim
  or diverge (env-only, but the tests pin the first instance's
  env exactly, so a shared fixture must not be reused).