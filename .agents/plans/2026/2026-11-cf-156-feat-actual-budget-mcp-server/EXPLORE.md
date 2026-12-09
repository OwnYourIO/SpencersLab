# EXPLORE — cf-156 feat-actual-budget-mcp-server

Role: `agent-explore` (read-only scout). Ticket AD-156: (1) third Actual Budget
instance for "wuulf", (2) research + host an MCP server giving the agent
exports of Actual Budget data (payments-grouped vs item-level) and
reconcile/split/assign capabilities.
Run posture: uncommitted, in place on `main` in `/home/coder/SpencersLab`
(tree was clean at start; no commits made by this scout).

Everything below is grounded from the repo tree, live cluster state
(readonly k8s MCP), or live Keycloak DB (readonly Postgres MCP). Un-grounded
items are in §8.

---

## 1. The two existing Actual Budget instances (grounded)

### Instance 1 — "budget" (the original; NOT the standalone chart)

- Deployed as an **app-template subchart of the `home` umbrella**, not via the
  `charts:` key. `services/home/prod/Chart.yaml:70-73` —
  `- name: app-template / version: 5.0.1 / alias: actualbudget`.
- Values: `services/home/prod/values.yaml:877-939`, top-level `actualbudget:`
  block — `global.nameOverride: actualbudget`, controller `actual`, container
  `main`:
  - image `ghcr.io/actualbudget/actual-server:26.10.0@sha256:24645e97…860c`
  - env: `TZ: America/Denver`, `ACTUAL_PORT: 5006`, `ACTUAL_DATA_DIR: /data`,
    `ACTUAL_MULTIUSER: "true"`; `envFrom: secretRef actualbudget-sso-secret`
  - **initContainer `01-enable-openid`** (`npm run enable-openid --prefix /app || true`)
    — present here only, NOT in the standalone chart and NOT on bri-budget (live).
  - securityContext: readOnlyRootFilesystem, drop ALL caps,
    pod `runAsNonRoot: 1000`, `fsGroupChangePolicy: Always`.
- SSO ExternalSecret (umbrella template):
  `services/home/prod/templates/secret-actualbudget-sso.yaml` —
  ExternalSecret→Secret `actualbudget-sso-secret` (ns `default`), one
  Bitwarden item, three pulls:
  - `bitwarden-login` `username` → `ACTUAL_OPENID_CLIENT_ID`
  - `bitwarden-login` `password` → `ACTUAL_OPENID_CLIENT_SECRET`
  - `bitwarden-uri` (item URI) → `ACTUAL_OPENID_DISCOVERY_URL`
  - plus rendered constants `ACTUAL_OPENID_SERVER_HOSTNAME: "https://login.{{ .Values.domain }}"`,
    `ACTUAL_OPENID_ENFORCE: "true"`, `ACTUAL_USER_CREATION_MODE: "login"`.
- PVC (umbrella template): `services/home/prod/templates/actualbudget-pvc-default.yaml`
  — `actualbudget-data`, RWO, 5Gi.
- Ingress: `services/home/prod/values.yaml:182-187` — TWO subdomains both
  pointing at `service: home-actualbudget`, `port: 5006`: `budget:` and
  `actualbudget:` (hosts `budget.<domain>`, `actualbudget.<domain>`;
  host built by `services/home/prod/templates/generic-ingress.yaml:14`,
  TLS `wildcard-cert`).
- Proxy-local: `services/proxy-local/prod/values.yaml:210-213` —
  `budget: {target: budget, ssoRedirectPath: "/realms/$.Values.authRealm/protocol/openid-connect/auth?loginStyle=redirect&client_id=actualbudget&response_type=code&redirect_uri=https://budget.$.Values.domain/account/login", loginSubDomain: "login"}`.
  (No `actualbudget:` proxy-local entry exists — only `budget` and `bri-budget`.)
- Proxy-remote: `services/proxy-remote/prod/values.yaml:88-89` — `budget: {enabled: true}`.

### Instance 2 — "bri-budget" (Brianna's; the pattern to copy)

Added by commits `217dae71d` (chart + appset entry + ingress + values block),
`cce60c729` (custom-values + SSO secret template + proxy-local),
`0bcc88d37` (proxy-remote).

- **Standalone chart** `charts/actualbudget/`:
  - `Chart.yaml`: `version: 1.0.4`, `appVersion: 26.7.0` (stale vs image tag
    26.10.0 — cosmetic; do NOT hand-bump versions, `release.yaml` owns that).
  - dep: app-template 5.0.1 (`Chart.lock` digest
    `sha256:0ea7893a…b9b`); **no vendored `charts/*.tgz` in git** — local
    `helm template` needs `helm dependency update` first (I did this on a
    /tmp copy, repo untouched).
  - `values.yaml` (60 lines): same image/env/security as instance 1 minus the
    initContainer; `persistence.data.existingClaim: '{{ index .Values "global" "nameOverride" | default .Chart.Name }}-data'`
    (`values.yaml:49`) — this is what makes one chart serve N instances.
  - `templates/pvc-data-default.yaml`: PVC `<nameOverride>-data`, RWO, 5Gi.
  - No secret templates, no bitwardenIds in the chart — SSO rides the shared
    umbrella ExternalSecret via hardcoded `envFrom` name.
- Deploy wiring, all in `services/home/prod/values.yaml`:
  - `charts: bri-budget: {namespace: default, ServerSideApply: "true", chart: actualbudget}`
    (lines 97-100) → ArgoCD Application `home-bri-budget` via the `chart:`
    field branch of `charts/base/templates/appset-charts.yaml:64-70`
    (git path source → `charts/actualbudget` on `main`).
  - Per-instance values block, lines 946-949 — **the entire per-instance
    config is one key**:
    ```yaml
    bri-budget:
      app-template:
        global:
          nameOverride: bri-budget
    ```
  - Ingress, lines 188-190: `bri-budget: {service: home-bri-budget, port: 5006}`.
- custom-values: `custom-values/home/prod-values.yaml:31-33`
  `bri-budget: bitwardenIds: actualbudget-sso-secret: 3f3ebb88-bded-44bf-afc9-b49d00225182`
  (duplicated top-level at :29 and under `actualbudget:` at :35-37 — the
  per-app blocks are belt-and-braces; the only *consumer* of the UUID is the
  umbrella template reading top-level `bitwardenIds.actualbudget-sso-secret`).
- Proxy-local: `services/proxy-local/prod/values.yaml:206-209` —
  `bri-budget: {target: bri-budget, ssoRedirectPath: …client_id=actualbudget…redirect_uri=https://bri-budget.$.Values.domain/account/login…, loginSubDomain: "login"}`.
- Proxy-remote: `services/proxy-remote/prod/values.yaml:90-91` — `bri-budget: {enabled: true}`.

### Render-verified shape of a third instance (I rendered the chart)

`helm template home-wuulf-budget charts/actualbudget --set app-template.global.nameOverride=wuulf-budget`
(passes; app-template 5.0.1) produces: ServiceAccount/PVC/Service/Deployment —
Service+Deployment named **`home-wuulf-budget`** (release name wins because the
release contains the nameOverride), PVC **`wuulf-budget-data`**, labels
`app.kubernetes.io/name: wuulf-budget`, `instance: home-wuulf-budget`.
This exactly matches the live bri-budget resources, so the proxy entry must be
`service: home-wuulf-budget`, `port: 5006`.

### Live cluster state (readonly-home-kubernetes)

- ns `default`: Deployments `home-actualbudget` and `home-bri-budget`, both
  1 replica, same image
  `ghcr.io/actualbudget/actual-server:26.10.0@sha256:24645e97…860c`, same env,
  `envFrom: actualbudget-sso-secret`. `home-actualbudget` has the
  `01-enable-openid` initContainer; `home-bri-budget` does not.
- Services: `home-actualbudget`, `home-bri-budget` (port 5006).
  PVCs: `actualbudget-data`, `bri-budget-data`.
- Ingresses: `budget-ingress`, `actualbudget-ingress`, `bri-budget-ingress`,
  `mcp-multi-server-ingress` (host `mcp.home-lab.spencerslab.com`,
  `cluster-wildcard-cert`, paths `/<name>` → `mcp-mcp-<name>-proxy:8080`).
- **No `home-bri-budget` on the gpu cluster** → home-category Applications
  materialize only on the home cluster, despite the `clusters: {}` matrix
  generator in `services/home/prod/templates/appset.yaml:11-23`. A third
  instance lands on **home** by copying the pattern.

### Keycloak (live, via readonly-infra-postgres-keycloak)

Realm `SpencersLab` (id `26f36bde-fc64-40ac-9840-3fc8c5d1cfb2`) has client
`actualbudget` (id `1cdd3b08-8b53-426d-acda-cfe101f1775e`) with
`redirect_uris` + `web_origins` = exactly
`https://budget.spencerslab.com/*` and `https://bri-budget.spencerslab.com/*`.
**A third host needs a live Keycloak mutation** (add
`https://wuulf-budget.spencerslab.com/*` to Valid Redirect URIs + Web Origins)
— out of repo, and I only have readonly DB access. No repo file manages this
client (grep of `services/infra/`, `charts/` found nothing).

---

## 2. Exact change list for a third instance (mirror of bri-budget)

| File | Change |
|---|---|
| `services/home/prod/values.yaml` | `charts: wuulf-budget: {namespace: default, ServerSideApply: "true", chart: actualbudget}`; `ingress.subdomains.wuulf-budget: {service: home-wuulf-budget, port: 5006}`; top-level `wuulf-budget: {app-template: {global: {nameOverride: wuulf-budget}}}` |
| `custom-values/home/prod-values.yaml` | `wuulf-budget: {bitwardenIds: {actualbudget-sso-secret: <same UUID 3f3ebb88-…>}}` (mirror of `bri-budget`) |
| `services/proxy-local/prod/values.yaml` | `wuulf-budget: {target: wuulf-budget, ssoRedirectPath: "…client_id=actualbudget…redirect_uri=https://wuulf-budget.$.Values.domain/account/login", loginSubDomain: "login"}` (copy lines 206-209) |
| `services/proxy-remote/prod/values.yaml` | `wuulf-budget: {enabled: true}` (next to `bri-budget:`, :90-91) |
| (out-of-repo) | Keycloak `actualbudget` client: add third redirect URI + web origin |
| NOT needed | chart changes (nameOverride mechanism already exists), new Bitwarden item, new umbrella templates |

Precedent for the `chart:` multi-instance pattern is also documented in
`services/gpu-ai/prod/values.yaml:80-96` (cf-143 radiance-q27 comment:
"precedents chart: zigbee2mqtt / actualbudget").

## 3. MCP platform grounding (part 2 of the ticket)

- ToolHive = `charts/hivetools`, deployed cluster-wide via base's `charts:`
  list (`charts/base/values.yaml:35-39`); **no per-service ApplicationSet or
  proxy entry needed for MCP** — `charts/hivetools/templates/generic-mcp-ingress.yaml`
  renders one shared Ingress per cluster at
  `mcp.<subDomain|clusterName>.<domain>` (home: live host
  `mcp.home-lab.spencerslab.com`), path `/<name>` per server, TLS
  `cluster-wildcard-cert`, path-normalizing middleware.
- Adding a server = one `mcp.<name>:` entry under `hivetools:` in
  `services/<cat>/prod/values.yaml` (fields: `image`, `transport: streamable-http`,
  `mcpPort: 8080`, `env`, `secrets[]`, `resources`, `podTemplateSpec` with the
  `mcp`-named container + uid 65532 securityContext). Optional
  `secrets[].name/key/targetEnvName` pairs with an ExternalSecret template in
  `services/<cat>/prod/templates/` + sentinel in service
  `bitwardenIds:` + real UUID in `custom-values/<cat>/prod-values.yaml`.
  Full recipe: `skills/helm-chart-creation/references/mcp-servers.md`.
- **Home's current hivetools block** (`services/home/prod/values.yaml:1128-1149`)
  has ONLY `postgresMcp.databases` (immich, postiz, home-rallly, paperless) —
  **no custom `mcp:` entries on home today**. The MCP servers live on home
  (verified): `mcp-kubernetes-readonly`, `mcp-kubernetes-admin`,
  `mcp-postgres-{home-rallly,immich,paperless,postiz}`.
- **The precedent for "MCP server that wraps an external app's HTTP API" is
  `wekan-mcp`**: in-repo Python container `containers/wekan-mcp/`
  (fastmcp + httpx, streamable-http :8080, non-root 65532, credential in env
  from ExternalSecret `wekan-mcp`, `WEKAN_MCP_READ_ONLY` readonly/admin tier
  split) + `hivetools.mcp.wekan-{readonly,admin}` entries in
  `services/gpu/prod/values.yaml:738-804` +
  `services/gpu/prod/templates/secret-wekan-mcp.yaml` (bitwarden-login
  `password` → `WEKAN_TOKEN`) + UUID in `custom-values/gpu/prod-values.yaml`
  (`hivetools.bitwardenIds` for chart templates; top-level `bitwardenIds` for
  service-umbrella templates — the wekan one is top-level, line 37).
  Image `ghcr.io/ownyourio/wekan-mcp:v162`, built by
  `.forgejo/workflows/containers-build.yaml` (builds every changed
  `containers/<name>` dir on push, `yy.mm.N` calendar tags, ROLE=prod-gated;
  PR builds push `pr-<branch>-<sha>` to local registry only).
- There is **no Actual-Budget MCP server anywhere in the repo yet** (grep of
  all `services/*/prod/values.yaml` mcp entries; `containers/` inventory has
  wekan-mcp, renovate-mcp, gpt-researcher, music-assistant, etc. — no actual).
- Per-server OIDC is currently **disabled everywhere** (commented
  `oidc:` blocks; shared `mcp` Keycloak client exists but unused) — a new
  entry ships without OIDC, same as wekan.
- In-cluster reachability: an MCP server running on **home** could call the
  budget instances at `http://home-bri-budget.default.svc:5006` /
  `http://home-actualbudget.default.svc:5006` with no public ingress. The
  gpu-hosted wekan-mcp instead calls the public URL
  (`https://wekan.spencerslab.com`) — precedent for either option.

## 4. Actual Budget API/export surface in-repo (thin — research needed)

- Repo evidence only: data dir `/data` on a 5Gi PVC per instance
  (`ACTUAL_DATA_DIR`), multiuser mode on, SSO-enforced auth
  (`ACTUAL_OPENID_ENFORCE: true`, user creation `login`). No repo code
  consumes Actual's REST/HTTP API, and no export tooling exists here.
  Whatever the MCP server needs (export endpoints, token auth, schedules,
  "payments grouped" vs "item-level" export shapes) is **upstream
  Actual-Budget knowledge → research stage (agent-research), not grounded here**.
- `custom-values/home/prod-values.yaml:111-114` — `trustedIPs`
  ("For actualbudget") feeds `charts/base/templates/traefik-config.yaml`
  forward-auth `trustedIPs`; a new instance behind the same proxy needs no
  change here (proxy pod subnets already covered).

## 5. Drift / pitfalls relevant to the plan

- **Renovate**: image pin `ghcr.io/actualbudget/actual-server:26.10.0@sha256:…`
  is managed (precedent PR "Update ghcr.io/actualbudget/actual-server Docker
  tag to 26.x"); it appears in TWO files (chart values + umbrella values) —
  a new container image (`containers/actual-budget-mcp`?) would be
  `ghcr.io/ownyourio/*` and get the calendar-tag versioning rule
  (`renovate.json` `matchPackageNames: ghcr.io/ownyourio/*`).
- **Never hand-bump** `Chart.yaml` versions (release.yaml owns bumps on main);
  `appVersion: 26.7.0` in the chart is already stale vs the 26.10.0 image —
  leave it.
- Local validation: `helm lint charts/actualbudget` + `helm template` require
  `helm dependency update` first (no vendored tgz in git; `helm` at
  `~/.local/bin`). Rendered output must contain no `OVERRIDE_*` sentinels once
  custom-values are applied (they resolve at deploy time, so template-level
  checks use `--set` substitutions, per repo convention).
- **No unit test suite** exists for this surface; validation convention is
  helm lint/template + grep for the service trio (chart entry + appset values
  entry + proxy values entry) + 1:1 sentinel↔custom-values matching, plus
  optional `tests/services/*.sh` hermetic scripts (see
  `tests/services/home-dead-image-refs.sh` for the style: literal
  `want_count` greps + python3/PyYAML structure asserts).
- `appset-charts.yaml` runs `goTemplateOptions: ["missingkey=error"]` —
  optional fields need `hasKey` guards (existing entries don't need new
  guards; the `chart:`/`version`/`repository` keys are already guarded).
- Home umbrella `hivetools:` block comment says MCP host is
  `mcp.home-lab.<domain>` — if the plan adds a home `hivetools.mcp.<name>`
  entry, no ingress/proxy/DNS work is needed (generic templates + wildcard
  cert cover it; cert pre-exists since 4 postgresMcp servers already render
  the same Ingress).

## 6. What I could NOT ground (→ research/plan questions)

1. **Who/what "wuulf" is** — zero occurrences in the repo; instance name
   `wuulf-budget`, host `wuulf-budget.spencerslab.com`, and target cluster
   `home` are extrapolations from the `bri-budget` precedent, to confirm.
2. **Keycloak redirect URI for the new host** — live mutation on
   infra/Keycloak (readonly access here); owner action or an admin-tier step.
3. **Which Actual Budget MCP server to run** (upstream/community vs in-repo
   `containers/` build à la wekan-mcp), which instance(s) it targets
   (wuulf only? all three?), and the auth model (Actual API token per
   instance?) — web research needed → `agent-research`.
4. **Host cluster for the MCP server**: home (co-located, in-cluster URLs,
   no new public exposure) vs gpu (where wekan-mcp/renovate-mcp live and the
   MCP surface `mcp.gpu…` agents already use) — a plan decision.
5. Whether the "payments-grouped vs item-level, then reconcile/split/assign"
   workflow maps to Actual's native export endpoints vs custom logic inside
   the MCP container — research.

---

## RESULT

```
RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-11-cf-156-feat-actual-budget-mcp-server/EXPLORE.md]
commands_run: [grep actualbudget/bri/wuulf across repo => pass; git log -S bri-budget (found 217dae71d, cce60c729, 0bcc88d37) => pass; helm dependency update + helm template (charts/actualbudget copy in /tmp, release home-wuulf-budget, --set nameOverride) => pass; readonly-home-kubernetes resources_get/list (deployments, services, pvcs, ingresses, MCPServers) => pass; readonly-gpu-kubernetes resources_get home-bri-budget => expected not-found (confirms home-only); readonly-infra-postgres-keycloak execute_sql (client/redirect_uris/web_origins; 1st attempt failed on schema guess, fixed via information_schema) => pass]
deviations: none (one /tmp render copy for helm; repo tree left unmodified)
friction: keycloak postgres uses KC-26-style schema (no client.attributes column; redirect URIs in separate redirect_uris/web_origins tables keyed by client.id UUID) — resolved via information_schema probe; MCP k8s resources_list returns kubectl-formatted rows (Name, not metadata.name) while resources_get returns full objects
open_questions: "Who/what is wuulf (confirm instance name wuulf-budget, host wuulf-budget.spencerslab.com, cluster home)?"; "Keycloak: add https://wuulf-budget.spencerslab.com/* to client 'actualbudget' redirect URIs + web origins — who does this live mutation?"; "Needs research: yes — which Actual Budget MCP server to run (upstream vs in-repo containers/ build à la wekan-mcp), which instance(s) it targets, token/auth model, and how 'payments-grouped vs item-level exports' + reconcile/split/assign map to Actual's API"; "Which cluster hosts the new mcp.* server (home co-located vs gpu like wekan-mcp)?"
next_suggested: agent-research on Actual Budget MCP options + API/export surface (open question 3/5), then agent-plan drafting 2 chunks: C1 wuulf-budget instance (pure bri-budget copy, §2 table) and C2 MCP server (hivetools entry + container), with the Keycloak redirect-URI change flagged as an owner ops step
```

---

## Rework investigation (2026-11-27)

Round-2 read-only rework pass: two runtime failures reported after the work landed on
`origin/main` (`cad58eb6e` feat 2026-11-25 authored / 2026-11-27 18:22Z committed,
`f3c6976c3` refactor 2026-11-26 authored / 18:24Z committed). Grounded from the
worktree (verified identical to `origin/main` for all ticket files; the only diffs
are the release-pipeline `Chart.yaml` version `2026.11.1` and the unrelated
cf-133 `audio-ad-detection` charts entry), live `readonly-home-kubernetes` /
`readonly-infra-postgres-keycloak` probes, and the pinned `v26.10.0` upstream
source (fetched to `/tmp/opencode/`).

### Q1 — MCP server not coming online: failure class is infra (secret provisioning), root cause located

**Live state (home cluster, namespace `default`, all via readonly MCP):**

- `MCPServer mcp-actual-budget` (toolhive.stacklok.dev/v1beta1): `Ready: False`,
  status condition `Ready=False reason=NotReady message="MCP server pod failed:
  CrashLoopBackOff"` (ts 2026-11-26T17:33:14Z). **Caveat:** the operator's
  condition message mislabels the pod — the actual pod state below is
  `Pending`/`CreateContainerConfigError` with **zero** restarts; trust the pod,
  not the operator condition.
- Pod `mcp-actual-budget-0`: `phase: Pending`, container `mcp` (image
  `sstefanov/actual-mcp:v1.15.1`, args `--sse --enable-bearer`, env
  `BEARER_TOKEN`/`ACTUAL_SESSION_TOKEN`/`ACTUAL_DATA_DIR`/`ACTUAL_SERVER_URL`)
  in `waiting: { reason: "CreateContainerConfigError",
  message: "secret \"home-wuulf-budget-mcp-bearer\" not found" }`,
  `restartCount: 0`. **The container never started** — no image-pull, no PVC,
  no fsGroup failure surface; `pods_log` (current and `previous: true`) confirms:
  `container "mcp" … is waiting to start: CreateContainerConfigError` /
  `previous terminated container "mcp" … not found`. There are **no actual-mcp
  logs to quote — none exist**.
- PVC `home-wuulf-budget-mcp-data`: `Bound`, 5Gi, `local-path`, RWO — healthy.
- Both ExternalSecrets exist with the chart-rendered spec
  (`target.name: home-wuulf-budget-mcp-{bearer,key}`, `deletionPolicy: Delete`,
  `storeRef: bitwarden-login`, `property: password`,
  `template.data.{BEARER_TOKEN,ACTUAL_SESSION_TOKEN}`) — but both are
  `Ready: False, reason: SecretSyncedError,
  message: "could not get secret data from provider"`, and
  **`spec.data[0].remoteRef.key` is literally `"OVERRIDE_VIA_CUSTOM_VALUES"`** —
  the placeholder was passed to the Bitwarden provider verbatim (ts
  2026-11-26T17:33:29Z). The derived Secrets therefore do not exist (the
  kubelet wait message is authoritative; the MCP SA is `forbidden` on `get
  secrets` — noted, not a finding).

**Root-cause chain (repo + live ArgoCD state):**

1. The refactor moved the credential templates into `charts/actualbudget/templates/`
   gated on `mcp.enabled`, reading the **chart's** `bitwardenIds`
   (`actualbudget-mcp-key` / `actualbudget-mcp-bearer` sentinels in
   `charts/actualbudget/values.yaml`). Its commit message: *"Both item UUIDs are
   now real, so they land at custom-values top level where the chart actually
   reads them."*
2. **That claim is false for per-app chart instances.** `home-wuulf-budget` is a
   standalone ArgoCD Application (per-app `home-charts-appset` generated by
   `charts/base/templates/appset-charts.yaml`, lines 89–123). Its helm
   `valueFiles` = **only `values.yaml`** (the whole
   `services/home/prod/values.yaml`) — **no custom-values URL** (verified on the
   live Application spec). The custom-values raw URL exists only on the `home`
   base Application's sources (service chart + base chart). Per-app values flow
   = chart defaults ← `valueFiles` (service values file, whole) ←
   `valuesObject` (the `wuulf-budget:` block, extracted via
   `index $.Values $appName`, appset-charts.yaml line 36/117–122). The
   `custom-values/home/prod-values.yaml` top-level `bitwardenIds` (which does
   carry `actualbudget-mcp-key: 29e97ab5-db7f-4214-affd-b50e0032788d` and
   `actualbudget-mcp-bearer: 075f18ca-a137-415a-9296-b50e0033589c`, lines
   ~30–31) **cannot reach the per-app chart by any file path** — custom-values
   reaches per-app charts only via the optional ArgoCD annotations
   `services.home[.wuulf-budget].customValues[Url]`, none of which are set (live
   `home-appset` annotations = tracking-id only).
3. The earlier feat commit's top-level service-values sentinels
   (`actual-budget-mcp` / `actual-budget-mcp-key`) were the *right channel*
   (top-level service `bitwardenIds` does reach the per-app chart via
   `valueFiles`) but used **key names that do not match the chart's**
   (`actual-budget-mcp-key` ≠ `actualbudget-mcp-key`), so the chart sentinels
   survived regardless; the refactor then removed them.
4. The plan's validation (step i, plan lines 190–195) simulated the missing
   wiring by manually injecting the custom-values map via `helm template -f` —
   green in simulation, broken in the real deploy. The 1:1
   sentinel↔custom-values check is form-only: the chart's sentinels live in
   `charts/actualbudget/values.yaml`, outside `services/**`, so the repo check
   never sees them. Net: **formally green, functionally broken** — the sentinel
   survives to the provider as-is.

**Verdict (deciding line):** `secret "home-wuulf-budget-mcp-bearer" not found`
(`CreateContainerConfigError`, restartCount 0) + `remoteRef.key:
"OVERRIDE_VIA_CUSTOM_VALUES"` + `SecretSyncedError "could not get secret data
from provider"` → **infra failure class: the Bitwarden UUIDs were placed in a
file that the per-app chart never reads**. The auth/version question (26.10.0
`@actual-app/api` pin in `v1.15.1` vs a 26.12+ key in
`ACTUAL_SESSION_TOKEN`) is **untestable** in the current state: the MCP
container has never run, so no log evidence exists for either class.

#### Mechanism correction check (2026-11-27)

**Verdict: the challenge is correct — I had the mechanism partially wrong.** Per-app
custom-values **DO reach** the per-app Application: the per-app `wuulf-budget:`
custom-values block is deep-merged into the base chart's values first (the base
chart's own `valueFiles` = service values file, then the custom-values raw URL —
later wins, `home` Application base source), and the base chart's
`appset-charts.yaml` generator then picks the *merged* block up via
`index $.Values $appName` (line 36) into the element `values` (lines 32–36:
`$extraValues := dict "shared-storage" …; set $extraValues "subDomain" …;
values: {{ merge $extraValues (index $.Values $appName) | toJson }}`), which the
templatePatch turns into `helm.valuesObject` (lines 114–122: `$baseValues =
.values; $mergedValues := merge(annotations…, $baseValues);
valuesObject: {{ $mergedValues | toYaml | nindent 14 }}`). My statement
"custom-values only reaches the `home` base Application, never the per-app feed"
is **retracted for the per-app block**; it remains true only for the **top-level**
`bitwardenIds` map (the generator element takes only the app block +
`shared-storage` + `subDomain` — verified live below: no top-level map in the
element). A second original error, also retracted: "valueFiles = the whole
service values file" — the per-app Application's `valueFiles: ["values.yaml"]`
resolves against the source path `charts/actualbudget` (there is **no**
`values.yaml` at the repo root — `ls` confirmed), i.e. the chart's **own**
values file re-applied (a no-op). The service values file feeds the base chart
and the service chart on the `home` Application, not the per-app chart.

**Evidence (live, this round):**

1. `home-charts-appset` (home cluster, `default`), generator list element for
   `wuulf-budget`, `values` field (quoted):
   `{ "app-template": { "global": { "nameOverride": "wuulf-budget" } },
   "bitwardenIds": { "actualbudget-sso-secret":
   "3f3ebb88-bded-44bf-afc9-b49d00225182" }, "mcp": { "enabled": true },
   "shared-storage": null, "subDomain": "home-lab" }`. The
   `bitwardenIds.actualbudget-sso-secret` key exists **only** in the per-app
   custom-values block (the service `wuulf-budget:` block has no `bitwardenIds`
   key) — so the per-app custom block demonstrably reached the element. (The
   `bri-budget` element carries the same key from its custom block, no `mcp` —
   gate closed by chart default.)
2. `home-wuulf-budget` Application spec (quoted): source 1 = `ref: services`
   (directory source); source 2 = `path: "charts/actualbudget"` (path chart from
   this repo, rev `main`), `helm.parameters` incl. `appName=wuulf-budget`,
   `helm.valueFiles: ["values.yaml"]`, and
   `helm.valuesObject: { "app-template": { "global": { "nameOverride":
   "wuulf-budget" } }, "bitwardenIds": { "actualbudget-sso-secret":
   "3f3ebb88-bded-44bf-afc9-b49d00225182" }, "mcp": { "enabled": true },
   "subDomain": "home-lab" }` — the merged block, verbatim (my original
   extraction read `valueFiles`+params and missed the `valuesObject` field; that
   is the concrete oversight).
3. `actualbudget-sso-secret` ExternalSecret (the SSO object): `Ready: True,
   reason: SecretSynced, message: "secret synced"` (ts 2026-11-26T04:15:53Z);
   all three `remoteRef.key`s = `3f3ebb88-bded-44bf-afc9-b49d00225182` — a real
   UUID, not the sentinel. It is rendered by the **service chart** template
   (`services/home/prod/templates/secret-actualbudget-sso.yaml`, line 26:
   `key: '{{ index .Values "bitwardenIds" "actualbudget-sso-secret" }}'`) via
   the `home` base Application's service source (which carries the custom URL) —
   the wuulf app pod is Running 1/1, so the envFrom target Secret exists
   (direct Secret read is `forbidden` for the MCP SA; the running pod is the
   evidence). **Two corrections to the challenge's premises:** (a)
   `charts/actualbudget/values.yaml` defines **only the two mcp sentinels**
   (origin/main lines 10–11) — no `actualbudget-sso-secret` key, and the chart
   has **no** SSO template (origin/main template list: `pvc-actualbudget-mcp-data`,
   `pvc-data-default`, `secret-actualbudget-mcp-bearer`,
   `secret-actualbudget-mcp-key`); the sso sentinel lives in the service values
   file (line 8) and the SSO template in the service chart. (b) The wuulf pod's
   health therefore does **not** by itself prove per-app delivery — the sso UUID
   value is identical in the top-level and per-app custom blocks, so a rendered
   SSO ES cannot distinguish the path; the **appset element (1) is the
   distinguishing evidence**.
4. Root cause restated (placement, not feed): the mcp UUIDs sit at **top level**
   in the custom file; the top-level `bitwardenIds` map is **not** part of the
   per-app values pipeline (the element takes only the app block + extras —
   verified: no top-level map in the live element); the delivered per-app block
   carries no mcp keys; the chart sentinels survive → live mcp ES
   `remoteRef.key: "OVERRIDE_VIA_CUSTOM_VALUES"` / `SecretSyncedError` / pod
   `Pending` `CreateContainerConfigError` (unchanged from the Q1 section).

**Corrected mechanism (one line):** `home` base Application (base-chart source,
`valueFiles`: service file → custom URL, custom wins) → base chart renders
`home-charts-appset` (per-app block = service block ← custom block, merged
**here**) → appset generates `home-wuulf-budget` (path chart
`charts/actualbudget`; `valueFiles values.yaml` = chart's own values, no-op;
`valuesObject` = merged block) → final chart values = chart defaults ← no-op ←
`valuesObject`.

**Design question, answered crisply:** the two UUIDs
(`actualbudget-mcp-key: 29e97ab5-db7f-4214-affd-b50e0032788d`,
`actualbudget-mcp-bearer: 075f18ca-a137-415a-9296-b50e0033589c`) must live in
**the per-app `wuulf-budget: bitwardenIds:` block of
`custom-values/home/prod-values.yaml`** — the same block that already carries
`actualbudget-sso-secret`. That block is delivered to the per-app chart's values
root via the base-chart generator merge (evidence 1+2). **Top level does not
work** (evidence 4 + the live mcp ES). **Both is not a real option**: the
top-level copy would be dead config (reached neither by the per-app chart nor
by any chart that renders those ES objects) — so place per-app-block-only and
**delete the dead top-level copy** (custom-values lines ~30–31); that copy is
the bait that led the refactor commit to the wrong place. No base-chart change,
no annotation, no convention deviation: UUIDs stay in `custom-values/`, the
services file is untouched. This **retracts F1** (UUIDs into the service
`wuulf-budget:` block — it would have worked via the same `valuesObject`, but
the correction makes it unnecessary and convention-violating) and **withdraws F2**
(the `customValuesUrl` wiring fix — the mechanism already delivers the per-app
custom block; nothing is missing).

**Chart-level sentinel defaults and the 1:1 check under the correct placement:**
the chart defaults (`charts/actualbudget/values.yaml` lines 10–11) stay — they
are the fail-loud guard for any release that opens the gate without supplying
UUIDs (bri/umbrella keep the gate closed, templates unrendered; a future
release opening the gate without UUIDs renders the literal sentinel → visible
`SecretSyncedError`). The ticket's 1:1 check (plan lines 223–227: service-file
sentinels ↔ top-level custom keys) is the **wrong shape** for chart sentinels:
the chart file is outside `services/**` so the grep never sees its sentinels,
and under the correct placement the meaningful pairing is **chart sentinel ↔
consuming per-app custom block key**; the top-level custom mcp keys become
unpaired dead config and the old check goes green **vacuously while the deploy
stays broken** — exactly the failure mode just hit. Re-work the check to pair
chart `bitwardenIds` sentinels against the consuming per-app custom block, and
flag top-level custom keys with no sentinel pair as dead.

### Q2 — which names must carry the release for multi-instance coexistence

Grounded in `charts/hivetools` templates (worktree == `origin/main`), the
`hivetools.mcp.<name>` key `actual-budget` derives, per enabled entry:

| Object | Name for key `actual-budget` | Evidence |
|---|---|---|
| `MCPServer` | `mcp-actual-budget` | template `mcp-{{ $name }}` + live object |
| proxy Service | `mcp-mcp-actual-budget-proxy` (port 8080) | live MCPServer URL `http://mcp-mcp-actual-budget-proxy.default.svc.cluster.local:8080/mcp` |
| headless Service | `mcp-mcp-actual-budget-headless` | mcp-servers.md reference (operator-derived) |
| ingress | one `path: /actual-budget` on the shared `mcp-multi-server-ingress`, host `mcp.home-lab.spencerslab.com` (subDomain `home-lab`, domain `spencerslab.com` — live ArgoCD params) | `generic-mcp-ingress.yaml` |
| path normalization | middleware `normalize-mcp-path` regex `^/[^/]+(/.*)$` → `$1` | `mcp-middleware.yaml` |
| StatefulSet / pod | `mcp-actual-budget` / `mcp-actual-budget-0`, labels `toolhive-name=mcp-actual-budget` | live pod |
| container | must be named `mcp` | mcp-servers.md; live container |
| oidc audience (when OIDC enabled) | `actual-budget` | mcp-servers.md; **inert on home** — ToolHive OIDC disabled chart-wide (hivetools values comment) |

Chart-side artifacts already carry the release and **do not collide across
instances**: `{{ .Release.Name }}-mcp-key/-mcp-bearer/-mcp-data` →
`home-wuulf-budget-mcp-*` (live) vs `home-bri-budget-mcp-*` if bri ever enables
the gate. The single instance-agnostic name is the **`mcp:` map key** itself.

- **Concrete collision scenario:** the second instance (e.g. `bri`) cannot reuse
  the key `actual-budget` (YAML map key — one entry per key); it needs its own
  key (e.g. `bri-budget`), which renames `mcp-bri-budget`,
  `mcp-mcp-bri-budget-proxy`/`-headless`, and the ingress path `/bri-budget` —
  no collision with any existing name. The real hazards are (a) **OQ4,
  functionally wrong not a sync-fight**: both instances' gates resolve the
  **same** Bitwarden UUID pair, so both MCP servers would carry the same
  `ACTUAL_SESSION_TOKEN`/`BEARER_TOKEN` (one Actual user across two budgets);
  and (b) **client impact of any key rename**: the public URL is
  `https://mcp.home-lab.spencerslab.com/<key>/…` — renaming `actual-budget`
  → `wuulf-budget` changes existing MCP client configs; adding `bri-budget`
  leaves `actual-budget` clients untouched.
- **Collision-free scheme within repo conventions:** embed the instance in the
  key, per the `wekan-readonly`/`wekan-admin` and
  `mcp-kubernetes-readonly`/`-admin` precedent → `wuulf-budget` + `bri-budget`.
  Renaming the existing key is the owner's call (client configs depend on it).

### Q3 — "Invalid redirect URL": end-to-end trace, live Keycloak state, literal set diff

**The exact error is produced by the Actual server's own gate, not by Keycloak**
(v26.10.0 source, `packages/sync-server`, fetched to `/tmp/opencode/`):

- `app-account.js` `app.post('/login')` (mounted at `/account` by `app.ts`
  → `POST /account/login`), `openid` case:
  `if (!isValidRedirectUrl(req.body.returnUrl)) → res.status(400).send({status:'error', reason:'Invalid redirect URL'})`.
- `accounts/openid.ts` `isValidRedirectUrl(url)`: true only when
  `new URL(url).hostname === new URL(storedServerHostname).hostname` (or
  `localhost`).
- The UI (`desktop-client …/Login.tsx` line 128) sends
  `returnUrl: isElectron() ? … : window.location.origin` — a browser at
  `https://wuulf-budget.spencerslab.com` sends
  `https://wuulf-budget.spencerslab.com`.
- The stored `server_hostname` is **re-saved on every start**: `app.ts`
  `run()` → `bootstrap({openId}, true)` (forced) → `account-db.js`
  `if (openIdEnabled && forced) bootstrapOpenId(…)` → writes the env-derived
  config (incl. `server_hostname`) to the `auth` table `extra_data`. With the
  shipped template the env is
  `ACTUAL_OPENID_SERVER_HOSTNAME: "https://login.{{ .Values.domain }}"`
  (`services/home/prod/templates/secret-actualbudget-sso.yaml`), i.e.
  `https://login.spencerslab.com` for **all three instances** (shared
  `actualbudget-sso-secret`, `envFrom` hardcoded in the chart values + umbrella
  block; wuulf/bri chart instances carry no initContainers — the broken
  `01-enable-openid` initContainer exists only on the umbrella block and fails
  `Missing script: enable-openid`; SSO rides the auto-bootstrap:
  "OpenID configuration found. Preparing server to use it" → "OpenID
  configured!").
- **Regression commit:** `9e347b84c` (2026-08-05, *"ACTUAL_OPENID_SERVER_HOSTNAME
  needs to point to login not budget"*) changed the value from
  `https://{{ .Release.Name }}.{{ .Values.domain }}` (the app host — the
  pre-change template, `852b0afb8` had just fixed the `Release.Name` level) to
  the **login** host. The proxy-local wiring never followed: the `wuulf-budget`
  entry (`services/proxy-local/prod/values.yaml` 210–213, `authRealm` →
  `SpencersLab`) presents to the same `actualbudget` client
  `redirect_uri=https://wuulf-budget.spencerslab.com/account/login` — the app
  host. Internal contradiction in the repo: proxy says app host, template says
  login host.
- The redirect URI the server presents to Keycloak is
  `new URL('/account/login', configParameter.server_hostname)` (openid.ts line
  91) = `https://login.spencerslab.com/account/login`. Even if registered, that
  URL is served by the `login` subdomain → `infra-keycloakx-http` (Keycloak
  itself) — it can never route to a budget server.

**Live Keycloak (read-only SQL, KC-26-style schema — `information_schema` probe
first per FRICTION; `realm`/`client`/`redirect_uris`/`web_origins` tables,
lowercase, no `client.attributes`):**

- realm `SpencersLab` (id `26f36bde-fc64-40ac-9840-3fc8c5d1cfb2`), client
  `actualbudget` (uuid `1cdd3b08-8b53-426d-acda-cfe101f1775e`), enabled,
  `client-secret` auth.
- **Valid Redirect URIs (live):** `https://budget.spencerslab.com/*`,
  `https://bri-budget.spencerslab.com/*`, `https://wuulf-budget.spencerslab.com/*`.
- **Web Origins (live):** the same three.
- **The `wuulf-budget` entry is NEW** — the 2026-11-23 baseline had only
  `budget.`/`bri-budget.`; **owner prerequisite #1 landed.** (A `SELECT *` join
  leaked the client secret into probe output; it is deliberately not recorded
  here.)

**Literal set diff (wuulf instance):**

| Layer | Presented | Registered / required | Result |
|---|---|---|---|
| server gate — the exact 400 (fires first; Keycloak never contacted) | UI `returnUrl` host `wuulf-budget.spencerslab.com` (`window.location.origin`) | stored `server_hostname` host `login.spencerslab.com` (exact match or `localhost`) | **mismatch → 400 `Invalid redirect URL`** |
| Keycloak redirect_uri (latent) | `https://login.spencerslab.com/account/login` | `{budget, bri-budget, wuulf-budget}.spencerslab.com/*` | no match — and the `login` host routes to Keycloak, not the app |
| Web Origins | (not consulted by this gate) | same three hosts | n/a |

The sets do **not** match. **The real cause is the repo-side
`ACTUAL_OPENID_SERVER_HOSTNAME` value set to `login.` by `9e347b84c` (2026-08-05)** —
it fails the server's own `isValidRedirectUrl` gate for every app host and
points the Keycloak redirect at Keycloak's own unregistered, unroutable-for-the-app
host. **Contradiction of the ticket's assumption recorded:** prerequisite #1
(Keycloak registration for `wuulf-budget.spencerslab.com`) is done and is
sufficient on the Keycloak side, but it cannot fix the error — the failure
precedes any Keycloak contact, and the presented redirect URI is on the `login`
host regardless of what is registered. Note the same gate failure applies to
the pre-existing `budget.`/`bri-budget.` instances (shared secret, same
`login.` hostname) — OIDC login is broken on all three, not just wuulf; fixing
the two pre-existing instances remains under the earlier out-of-scope ruling.

**Q3 fix shape:** `ACTUAL_OPENID_SERVER_HOSTNAME` must equal the instance's app
host (`https://wuulf-budget.spencerslab.com` for wuulf: gate passes →
Keycloak accepts the now-registered `https://wuulf-budget.spencerslab.com/account/login`
→ callback routes to `home-wuulf-budget`). Because the SSO secret is shared
(one `actualbudget-sso-secret` per cluster, one hostname), per-instance hosts
require per-instance SSO secrets (mirror of the mcp-credential pattern just
shipped) + a per-instance `envFrom` override in the chart values (the
`envFrom.secretRef.name` is a plain values path — overridable).

### Recommended fix set (confidence-ordered)

1. **F1 — unblock the MCP server (confidence: high; ships today).** Add to the
   `wuulf-budget:` block in `services/home/prod/values.yaml`:
   `bitwardenIds: {actualbudget-mcp-key: 29e97ab5-db7f-4214-affd-b50e0032788d,
   actualbudget-mcp-bearer: 075f18ca-a137-415a-9296-b50e0033589c}` — the
   `valuesObject` path is the only file channel that reaches the per-app chart
   (Q1 §3); the UUIDs are already committed in `custom-values/home/prod-values.yaml`
   top level, so no new exposure; record the convention deviation (UUID in a
   `services/` file) in the commit message. Effect on sync: ExternalSecrets
   resolve → Secrets created → pod starts. **Owner decision point:** accept F1
   now and F2 later, or go straight to F2.
2. **F2 — fix the value-flow wiring (confidence: medium; structural, bigger blast
   radius).** Give per-app chart instances the custom-values feed: a
   `services.home.wuulf-budget.customValuesUrl` annotation (the mechanism
   already documented at appset-charts.yaml lines 90–95) set via
   `charts/base/templates/appset-charts.yaml` (gated on `serviceName: home` so
   other clusters are untouched; base chart bump required). Then move the UUIDs
   back to custom-values-only (convention-clean) and drop the F1 service-values
   UUIDs. (The alternative — setting the ArgoCD cluster annotation manually —
   is out-of-GitOps and rejected as a durable fix.)
3. **F3 — unblock OIDC login (confidence: high; independent of F1/F2).**
   Per-instance SSO secret for wuulf with
   `ACTUAL_OPENID_SERVER_HOSTNAME: "https://wuulf-budget.{{ .Values.domain }}"`
   + wuulf `envFrom` switch (Q3 fix shape). Fixes the exact 400 end-to-end on
   the already-registered Keycloak side; leaves the pre-existing instances'
   SSO as-is under the earlier ruling.
4. **F4 — 26.12.x server pin (owner prerequisite #3; confidence: medium —
   required-leg per the final review, untestable until F1 lands).** The
   `v1.15.1` MCP image pins `@actual-app/api` at exactly `26.10.0` (no
   self-heal) while all three instances run `actual-server:26.10.0`; a 26.12+
   budget-scoped key in `ACTUAL_SESSION_TOKEN` would have no API-key route on a
   26.10.0 server. After F1 the pod starts and its **first logs decide the auth
   class**: if actual-mcp fails on the key route (404/401), merge the 26.12.x
   pin move; if it authenticates, F4 is not needed. Do not pre-emptively merge
   the pin move on speculation — the log line is the evidence.

### What I could NOT ground this round

- The stored `server_hostname` value in the live sqlite `auth` rows (no pod-exec
  access; inferred from the forced re-save on every start + the shipped env —
  the inference is exact given `bootstrap({openId}, true)` at start).
- Which ArgoCD revision the branch sync at 2026-11-26 17:33Z used (the live
  `home-wuulf-budget` Application is `Synced`; its valueFiles show repo `main`
  only — no custom-values URL, which is the load-bearing fact either way).
- `pods_log` for the MCP container: none exist (never started) — recorded as a
  fact, not a gap.

---

## RESULT

```
RESULT
status: DONE
chunk: plan
files_changed: [.agents/plans/2026/2026-11-cf-156-feat-actual-budget-mcp-server/EXPLORE.md]
commands_run: [git worktree-vs-origin/main divergence check for all ticket files (identical; two explained non-content diffs) => pass; git show origin/main: charts/actualbudget/{values.yaml,Chart.yaml} + hivetools/home/proxy-local values sections => pass; git log/show 9e347b84c 852b0afb8 cce60c729 + cad58eb6e/f3c6976c3 (commit/authored dates, diffs) => pass; read charts/base/templates/appset-charts.yaml (per-app value flow) => pass; webfetch/curl pinned v26.10.0 upstream source (openid.ts, app.ts, app-account.js, app-openid.ts, load-config.js, account-db.js, Login.tsx, enable-openid.js) to /tmp/opencode => pass; readonly-home-kubernetes: MCPServer+conditions, pods_get/pods_log (mcp-actual-budget-0, current+previous), ExternalSecret x2 (spec+status), Secret x2 (forbidden — SA grant, expected), PVC, pod list (app pods Running 1/1) => pass; readonly-home-kubernetes ArgoCD (home-wuulf-budget + home Application specs, home-appset annotations) => pass; readonly-infra-kubernetes namespace/app sweep (located ArgoCD per-cluster) => pass; readonly-infra-postgres-keycloak execute_sql: information_schema probe (client/realm/redirect_uris/web_origins columns) + client/redirect-URI/web-origin SELECTs for client actualbudget in realm SpencersLab => pass]
deviations: none (read-only throughout; /tmp scratch for upstream source; no git writes, no cluster mutations, readonly MCP tiers only)
friction: (1) MCP k8s SA is forbidden on `get secrets` — derived-Secret absence established via the kubelet wait message instead; (2) ArgoCD is per-cluster in each cluster's `default` namespace (not infra) — a cross-cluster sweep was needed to find the `home` Application; (3) the MCPServer Ready condition message ("CrashLoopBackOff") contradicts the real pod state (Pending/CreateContainerConfigError, 0 restarts) — do not trust operator condition messages over pod state; (4) KC-26 schema (lowercase tables, no client.attributes, redirect_uris/web_origins keyed by client UUID) — information_schema probe first, per the standing FRICTION rule
open_questions: "Owner decision: F1 (UUIDs into the wuulf-budget: service-values block — convention deviation, ships today) vs straight to F2 (base-chart per-app customValuesUrl wiring, convention-clean, base-chart bump)?"; "F4 testability: after F1 sync, the MCP pod's first logs decide whether the 26.12.x pin move (prerequisite 3) is required — do not pre-empt it on speculation"; "F3 design confirmation: per-instance SSO secret (mirroring the mcp-credential pattern) for wuulf — pre-existing instances' SSO stays unfixed under the earlier ruling"; "Should the mcp key be renamed actual-budget -> wuulf-budget for multi-instance consistency (breaks existing MCP client URL paths)?"
next_suggested: owner ruling on F1 vs F2; on F1, sync + verify ExternalSecret Ready + pod startup, then read the MCP container's first logs to resolve the F4 auth class; in parallel F3 (per-instance SSO secret) unblocks the OIDC login end-to-end on the now-registered Keycloak side
```

---

## C05/C06 exploration (2026-12-06)

Scope: the SECOND tier (a `--enable-write` `wuulf-budget-admin` hivetools entry sharing the same bearer) + registering BOTH tiers in the machine-local `~/.config/opencode/opencode.json`. Read-only throughout: `readonly-home-kubernetes` reads, public webfetches, repo reads, one `/tmp` helm render copy. No git write, no cluster mutation, no auth bypass. "live" = field read from the object itself via the named MCP call (2026-12-06, `default` ns on **home**).

### 1. LIVE STATE — settles F4: it does **not** authenticate, and the premise was wrong twice

Platform side is healthy:

| Object | State | Evidence |
|---|---|---|
| `MCPServer/mcp-wuulf-budget` | `phase: Ready`, `readyReplicas: 1`, `Ready=True "MCP server is running"`, `status.url: http://mcp-mcp-wuulf-budget-proxy.default.svc.cluster.local:8080/mcp`, created `2026-12-05T18:43:46Z` (the F1 sync) | `resources_get` toolhive.stacklok.dev/v1beta1 (live) |
| Pod `mcp-wuulf-budget-0` | `Running 1/1`, **0 restarts**, `running.startedAt 2026-12-05T18:43:57Z`, image `docker.io/sstefanov/actual-mcp:v1.15.1`, node `home-lab` | `pods_list_in_namespace`, `pods_get` |
| Proxy pod `mcp-wuulf-budget-759c75fd9d-gdskb` | `Running 1/1`, 0 restarts, single container `toolhive`, started 18:43:51Z | `pods_get` |
| `Service/mcp-mcp-wuulf-budget-proxy` | ClusterIP, **`port: 8080 → targetPort: 8080`** (proxy port; `mcpPort: 3000` is the container's own port), `sessionAffinity: ClientIP` | `resources_get` v1 |
| `ExternalSecret/home-wuulf-budget-mcp-key` | `Ready=True / SecretSynced` 18:43:53Z; `bitwarden-login` key `29e97ab5-db7f-4214-affd-b50e0032788d` `property: password` → `ACTUAL_SESSION_TOKEN`; `deletionPolicy: Delete`, gen 2 | `resources_get` external-secrets.io/v1 |
| `…-mcp-bearer` | `Ready=True / SecretSynced` 18:43:52Z; `075f18ca-a137-415a-9296-b50e0033589c` → `BEARER_TOKEN` | same |
| `…-sso-secret` | `Ready=True / SecretSynced` 18:43:55Z; F3 landed — `ACTUAL_OPENID_SERVER_HOSTNAME: https://wuulf-budget.spencerslab.com`, `ACTUAL_OPENID_ENFORCE: "true"`, 3 pulls of shared item `3f3ebb88-…` | same |
| `PVC/home-wuulf-budget-mcp-data` | `Bound`, 5Gi, `local-path`, RWO, node `home-lab`, `Unused=False (PodUsingPVC)` | `resources_get` v1 |
| `Deployment/home-wuulf-budget` | 1/1 available+ready, rev 2, image **`ghcr.io/actualbudget/actual-server:26.10.0@sha256:24645e97…`**, pod `home-wuulf-budget-58b6f6c9c-nq227` `Running 1/1` 0 restarts, `envFrom: home-wuulf-budget-sso-secret`, `readOnlyRootFilesystem: true`, `Recreate` | `resources_get` apps/v1 + pod list |

Actual-facing side is **not** working. `pods_log mcp-wuulf-budget-0` (whole history — 4 lines at `tail: 200`):

```
Warning: ACTUAL_SERVER_URL is set but neither ACTUAL_PASSWORD nor ACTUAL_SESSION_TOKEN is.
If your server requires authentication, initialization will fail.
Bearer authentication enabled for SSE endpoints
Actual Budget MCP Server (HTTP) listening on port 3000
```

1. **The credential never reached the process.** That warning is `src/index.ts:214-217` at the pinned tag — a runtime `process.env` read ([raw index.ts](https://raw.githubusercontent.com/s-stefanov/actual-mcp/v1.15.1/src/index.ts)). The StatefulSet **does** inject `ACTUAL_SESSION_TOKEN ← secretKeyRef{name: home-wuulf-budget-mcp-key, key: ACTUAL_SESSION_TOKEN}` with **no `optional: true`** (live `resources_get` apps/v1 StatefulSet). A missing key ⇒ `CreateContainerConfigError`, not `Running`; so the only consistent reading is a **zero-length value** — the Bitwarden LOGIN item `29e97ab5-…` `password` field is empty. `mcp-actual-budget-0` started one second earlier from the same Secret and prints the byte-identical warning (two independent observations). I could not read the Secret: `secrets … is forbidden: User "system:serviceaccount:default:kubernetes-mcp-readonly" cannot get resource "secrets"`.
2. **No Actual-facing init has ever run.** `connection.ts:184,199,224` logs `Initializing Actual Budget API...` / `Loading budget: <id>` / `…initialized successfully` on the first tool call — none present. So **no tool call has ever reached Actual**; DECISIONS:87's precondition ("`--enable-write` is flipped when the read-only tier has proved itself") is **not** evidenced.
3. **Version premise inverted + the gate has opened.** Live + `charts/actualbudget/values.yaml:34` + umbrella `services/home/prod/values.yaml:902` are all **26.10.0**, and the image pins `@actual-app/api` **exactly 26.10.0** ([package.json:41](https://raw.githubusercontent.com/s-stefanov/actual-mcp/v1.15.1/package.json)) — an exact match, so today's F4 mismatch hazard does not exist. But **`v26.12.0` was published 2026-12-01T17:24:32Z** (GitHub releases API, `actualbudget/actual`; notes `actualbudget.org/blog/release-26.12.0`): DECISIONS:61/68/93's "not published" is now stale, keys are mintable, and Prerequisite 3 (Renovate pin move) is actionable. Caveat DECISIONS:168 already named: `v1.15.1` is still newest (tags list descends `v1.15.1 → v1.2.1`) and pins the SDK at 26.10.0 — after a 26.12.x move the MCP pod is two calendar majors behind with no self-heal.

**d) The old server was never retired — two MCP servers run for one budget.** `MCPServer/mcp-actual-budget` still exists (created `2026-11-26T17:33:13Z`, `phase: Ready`, Ready flipped `2026-12-05T18:48:28Z`) with an identical spec **including `claimName: home-wuulf-budget-mcp-data` and the same two Secrets**; `mcp-actual-budget-0` and its proxy are `Running 1/1`. Live `Ingress/mcp-multi-server-ingress` still routes `/actual-budget → mcp-mcp-actual-budget-proxy:8080` (8 paths; git renders 7). Cause: `Application/home-hivetools` has **no `automated` syncPolicy** (only `syncOptions: [CreateNamespace=true, ServerSideApply=true, RespectIgnoreDifferences=true]`), last operation `2026-12-05T18:43:25Z→18:43:48Z "successfully synced (all tasks run)"` **without prune**, and `status.resources` lists `MCPServer/mcp-actual-budget: OutOfSync` + `Ingress/mcp-multi-server-ingress: OutOfSync` while `mcp-wuulf-budget: Synced`. C05/C06 needs a **prune-enabled** sync to retire the stale pair. (Operator also writes its own defaults into `spec` — `proxyMode`, `proxyPort: 8080`, `sessionAffinity`, `trustProxyHeaders` — yet those CRs read `Synced`, so that write-back is not a diff source.)

**e) `--enable-bearer` breaks the proxy's own readiness handshake.** Proxy log (83 lines): `failed to forward request … dial tcp <podIP>:3000: connection refused` burst → `Still waiting for MCP server to be ready … last_observed: "HTTP 401"` (attempts 20/35/50) → `18:48:59Z WARN "initialize not successful, but continuing" … "after 5m1.9s (155 attempts, last observed: HTTP 401)"` → `workload started successfully`. The stack trace between is controller-runtime's `log.SetLogger(...) was never called` diagnostic, not a panic (restarts 0). Expect the same 5-minute stall on the admin tier. **Unproven:** whether the proxy forwards a *client's* `Authorization` header (OQ-C).

### 2. PUBLIC ROUTE — live and gated

`https://mcp.home-lab.spencerslab.com/wuulf-budget/mcp` → **HTTP 401** (`StatusCode: non 2xx status code (401 GET …)`); no auth attempted, none bypassed. A missing route would be a Traefik 404, so the path exists and a bearer gate answers. Chain: `charts/hivetools/templates/generic-mcp-ingress.yaml:35-51` (host `mcp.<subDomain|clusterName>.<domain>`, home `subDomain: home-lab`) → `Middleware/normalize-mcp-path` (`mcp-middleware.yaml:7-9`, `^/[^/]+(/.*)$ → $1`, `/wuulf-budget/mcp → /mcp`) → proxy `:8080` → container `:3000` where `app.all(['/','/mcp'], bearerAuth, …)` (`index.ts:266-268`) returns `401 {"error":"Authorization header required"}`.

### 3. FLAG + PERSISTENCE SEMANTICS

CLI surface at `v1.15.1` is `--sse`, `--enable-write`, `--enable-bearer`, `--port`, `--test-resources`, `--test-custom` (`src/index.ts:41-51`) — **one** write flag, default false; read-only is its absence (suite `:475`).

`--enable-write` unlocks (`src/tools/index.ts:59-116`): `readTools` 17 vs **`writeTools` 32**, chosen per connection at session creation; `create/update/delete-category(-group)`, `create/update/delete-payee`, `merge-payees`, `create/update/delete-rule`, `create/update/delete-transaction`, `import-transactions`, `run-bank-sync`, `create/update/delete-custom-report`, `add/update/remove-dashboard-widget`, `organize-dashboard`, `create/rename/delete-dashboard-page`, `set-budget-amount`, `set-budget-carryover`, `hold-budget-for-next-month`, `reset-budget-hold` — i.e. split/assign + import + the budget-envelope tools the first tier cannot reach. Also a refusal path: a non-listed tool → `Unknown tool <name>` (`:134-137`).

`--enable-bearer` guards writes identically — transport-level, not tool-level: `bearerAuth` on `GET /sse` (`:264`), `app.all(['/','/mcp'])` (`:268`), `POST /messages` (`:350`). Constant-time compare (`utils/bearer-auth.ts:14-28`); empty `BEARER_TOKEN` ⇒ 500 (`index.ts:81-87`). Two caveats: the bearer is the **only** public-internet boundary to the write tier (Actual-side credential has **no read/write axis**, RESEARCH.md:366-372), and the flag is fixed at pod start — any client with the admin bearer gets all 49 tools.

`ACTUAL_DATA_DIR` is the **client-side cache**, not state: `connection.ts:185-189` (`|| ~/.actual`, `mkdirSync`), `:193-205` `getBudgets()` → `downloadBudget()`, `syncIfStale()` (`:131-148`) on `ACTUAL_SYNC_TTL_MS` default 60 000 (`:8,119-124`). Durable state is the server's CRDT log. README: "`ACTUAL_DATA_DIR` is optional if you're using `ACTUAL_SERVER_URL`".

- **(a) emptyDir `/data` on the second pod, PVC kept on the first — VERDICT: YES.** CRD `mcpservers.toolhive.stacklok.dev` declares `spec.podTemplateSpec` as `type: object` + `x-kubernetes-preserve-unknown-fields: true` (live read) = pass-through core PodSpec; an `emptyDir` volume + matching mount rendered cleanly in §5a. Writability is fine (`fsGroup: 65532` at `services/home/prod/values.yaml:1223-1224`, no `readOnlyRootFilesystem`; repo precedent `references/mcp-servers.md:577`). Costs: re-download on every pod start; and if the budget file is **encrypted**, `downloadBudget` needs `ACTUAL_BUDGET_ENCRYPTION_PASSWORD` (`connection.ts:200-205`) — a warm PVC can skip that, an emptyDir never does. Bonus: the chart names its MCP PVC per release (`pvc-actualbudget-mcp-data.yaml:1-14`), so a second PVC would mean a chart + sentinel change; emptyDir avoids both.
- **(b) two pods, same budget, SEPARATE caches — VERDICT: SAFE, staleness caveat.** That is Actual's ordinary multi-client model; within a pod one shared connection queue serializes (`connection.ts:44,57-84`; README "Connection lifecycle"), ToolHive runs one replica per MCPServer. Caveat: each pod syncs on its own 60 s TTL, so the read tier can trail the write tier by ~60 s; for read-after-write set `ACTUAL_SYNC_TTL_MS: "0"` (README: "0 to sync before every call") on one or both — values-only.
- **(c) one PVC shared by both pods — VERDICT: UNSAFE.** That directory holds lmdb/sqlite handles + the budget file written by `downloadBudget`/`api.sync()` with no cross-process coordination; two writers on one path is torn-state, and the CRDT sync position must belong to one client. RWO also pins both pods to one node. **This is live now**: `mcp-actual-budget-0` and `mcp-wuulf-budget-0` both mount `home-wuulf-budget-mcp-data` (§1d); nothing corrupted yet only because neither has ever connected (§1.2) — so retiring the duplicate is a **prerequisite** for the credential fix, not cosmetics.

### 4. SUITE SHAPE — `tests/services/actual-budget-wuulf-mcp.sh`, 863 lines, re-run: **65 passed / 0 failed**

Header lesson `:1-45`; file vars + preconditions `:47-58`; `mktemp` workdir, `LOG`, `pass()`/`fail()` one line per check, helpers `want_count`/`want_min`/`want_dir_regex` (`:65-108`; a missing dir is a fail, never a silent 0); shell legs s2/s6/s4 `:111-155`; one `python3 <<'PY'` block for s1–s7 (`:158-849`) with `ok()`/`bad()`, `SENTINEL`, `UUID_RE`, `is_uuid()`, `load()`, recursive `find_keys()`; `py_rc=${PIPESTATUS[0]}` turns a python crash into a fail (`:851-854`); tally + `exit 1` (`:856-863`). s1 three home entries; s2 proxy pair + proxy-remote absence (two legs); s3 per-app SSO UUID + top-level sentinel; s4 `01-enable-openid` absent-in-chart/present-in-umbrella + `initContainers` per instance; s5 gates (`mcp.enabled`, `sso.perReleaseSecret` wuulf-only) + the rename both halves + per-entry image/transport/args/env/podTemplateSpec/secrets + `envFrom` parities + `moved_shape()`/`sso_release_shape()`/`shared_sso_present()`; s6 sentinel↔mirror 1:1 + hygiene sweeps; s7 `ACTUAL_BUDGET_SYNC_ID` absent.

Adds for a second entry: **s5** — factor the per-entry checks over both keys: `enabled: true`, image **format-only** (`:446-456`, never a tag literal — the 0.4.2 lesson) plus a new "both entries carry the same tag" leg, `transport: streamable-http`, `mcpPort: 3000`, args include `--sse`/`--enable-bearer`/**`--enable-write`** (polarity flip: `:475` today *fails* on `--enable-write`, so it must become per-entry), same `ACTUAL_SERVER_URL`, security floor (`:526-530`), `secrets` exactly 2 with identical `name`/`key`/`targetEnvName` triples (`:534-556`) — that is what "shares the bearer" means here — data-dir leg generalized (`claimName: home-wuulf-budget-mcp-data` stays for the read tier `:505-517`, `emptyDir` asserted for the admin), and a `mcpmap` key-set leg (both new keys present, `actual-budget` absent, `:427-434`). **s6 — nothing to add and it must not grow**: the admin tier reuses the existing two Secrets, so no chart sentinel and no custom-values mirror; `:712-718` asserts the chart's `bitwardenIds` keys are **exactly** the three today, so a fourth fails the suite unless re-pinned. Keep `:141-146` (no UUID literals in the home values) and `:131` (no sentinel *values* in custom-values) green. **s7** extends to the admin entry. Must **not** change: bri parity (`:318-366`, `:576-580`, `:405-416`), `secret-actualbudget-sso.yaml` present-and-byte-unchanged (`:700-725` — deleting it prunes the Secret both live instances `envFrom`), the 8 top-level sentinels (`:778-784`), the bri SSO mirror (`:739-743`), top-level SSO mirror (`:757-761`), MCP keys absent from the top level (`:746-755`), stale-name regex at 0 (`:126`). Gotchas: `export PATH=$HOME/.local/bin:$PATH` for the **helm** render legs (plan `:369`; the suite itself needs no helm, header `:31-34`); parse YAML only through `TolerantLoader(yaml.SafeLoader)` (`:176-200`) because proxy-local defines anchor `port` twice (`:36-38`) — plain `safe_load` raises; and the suite is hermetic — green ≠ deployed (`:21-27`, the C04 lesson), so keep the post-sync live check.

### 5. CLIENT REGISTRATION GROUND

**(a)** Rendered on a `/tmp` copy of `charts/hivetools` (`helm dependency update`; `helm template hivetools ./hivetools -f <hivetools block + wuulf-budget-admin> --set domain=spencerslab.com --set clusterName=home --set subDomain=home-lab`): key `wuulf-budget-admin` → `MCPServer mcp-wuulf-budget-admin` in `default` with image/`transport`/`mcpPort`/`args [--sse,--enable-bearer,--enable-write]`/env/resources/secrets/podTemplateSpec passthrough (`generic-mcpserver.yaml:1-8,37-60`), and ingress `- path: /wuulf-budget-admin → mcp-mcp-wuulf-budget-admin-proxy, port: number: 8080` (`generic-mcp-ingress.yaml:38-52`). **Correction to the brief:** the proxy Service port is **8080, not 3000** (`:42-44` comment + `port: {{ $config.proxyPort | default 8080 }}` at `:51`; live Service confirms 8080/8080). `skills/helm-chart-creation/references/mcp-servers.md:80` says `<mcpPort>` and is **wrong** — separate skill fix (that line is how a client gets pointed at a closed port). No ApplicationSet/proxy-values/custom-values entry needed (`:262-273`).

**(b) VERDICT: YES to both.** This install is OpenCode **V2** (global file header: "native OpenCode V2 format (migrated 2026-10-12 from the V1 shape)"; `mcp.servers` holds **39** entries, all `type: remote` + `url` + `disabled`, **none** with `headers`/`oauth`; repo `.opencode/opencode.jsonc` matches the shape). Docs: `remote` takes `url`, **`headers`**, `oauth`, `disabled`, `codemode`, `timeout`, `protocol`, `pool`, and their bearer example is exactly this case — `{"type":"remote","url":"…","oauth":false,"headers":{"Authorization":"Bearer {env:MCP_API_KEY}"}}`, with "use `oauth: false` only when the server exclusively uses an API key or another header credential". `oauth: false` is **required** (this server 404s `/.well-known/oauth-authorization-server`, `index.ts:241-246`). `{env:VAR}` and `{file:path}` apply to **strings anywhere in the config** (Config docs, "Variables"), so they work inside `headers`; `{file:}` accepts absolute/`~`/config-relative paths; **a missing var or file silently becomes an empty string** — a permanently-401 server with no config error, so prefer `{file:}` (or verify the export reaches the OpenCode server process, since OpenChamber may not inherit the shell env). Also from those docs: a higher-precedence **project** config replaces the *entire* same-named server object (never reuse these names in `.opencode/opencode.jsonc`), and `protocol: auto` probes `server/discover` (2026-07-28) falling back only on non-support/5xx — actual-mcp ships `@modelcontextprotocol/sdk 1.30.0` (`package.json:43`); set `"protocol": "legacy"` if the probe misbehaves. The `{file:}` target must exist first and live outside the repo (machine-local file; "never commit real secrets").

**(c)** Yes — one row, in the **rules source** (`.rulesync/rules/overview.md`, then `rulesync generate`; AGENTS.md is generated and hand-editing AGENTS.md is a hard-rule violation). The table (`:502-514`) is class-based and has **no** row for an app-wrapping, bearer-gated per-service ToolHive server (`readonly-home-postgres-immich` appears only as a naming example, `:482`); `:86` requires regular-fleet changes be recorded in that table in the same change and `:516` "Keep these lists current" makes it mandatory.

### 6. Not groundable here

Secret value length for `ACTUAL_SESSION_TOKEN` (readonly SA denied); whether the ToolHive proxy forwards a client `Authorization` header; `@actual-app/api` 26.10.0-vs-26.12.x server interop beyond the API-key route (`downloadBudget`'s migration check, RESEARCH.md:470); the remaining diff items keeping `home-hivetools` OutOfSync (no diff API at this tier).

*(Appended verbatim-by-handoff 2026-12-07: the scout was denied its own write by the card-runner firewall; its condensed RESULT is in STATE.json `explore_2026_12_06`. Note: the §5 placement facts were subsequently SUPERSEDED by the owner's 2026-12-07 ruling — entries land in the PROJECT config `.opencode/opencode.jsonc`, not the machine file; the §5 config-SHAPE facts stand.)*

## C08 exploration (2026-12-09)

Scope: the owner's defect — OpenChamber shows `admin-home-wuulf-budget` with a **Sign in** badge + "Dynamic Client Registration rejected (HTTP 404): 404 page not found", after C07 stripped `oauth:false` and PR #175 merged. Adjudicate cause A (client-side: is `oauth:false` required?) vs cause B (server-side: has C07 reached the live cluster?). Read-only throughout: repo reads, `opencode --version` + `opencode mcp list` (status read), unauthenticated public HTTP probes (GET/POST initialize/server-discover — no credentials, no bypass attempts), `readonly-home-kubernetes` reads. Times UTC. Installed client: **OpenCode v2.4.5** (`opencode --version`; machine config header confirms native V2).

### A. CLIENT SIDE — OAuth is 401-TRIGGERED, not eager; `oauth:false` is still required as the anti-stick guard

**A1 Docs (https://opencode.ai/docs/mcp-servers, fetched 2026-12-09), verbatim:**
- "Remote servers use OAuth by default."
- "OAuth is enabled for remote servers unless `oauth` is `false`. OpenCode discovers the authorization server, signs in with PKCE, and refreshes tokens. Credentials are stored outside project configuration."
- "Use `oauth: false` only when the server exclusively uses an API key or another header credential" (its example pairs `oauth:false` with a bearer header — header use is the *motivating* case, not a precondition).
- The remote-field table marks `headers` **No (optional)** and `oauth` **No (optional)** — independent fields. There is **no other documented "no auth at all" key**; the v2.4.5 binary's `Mcp.RemoteConfig` schema is exactly `{type,url,headers?,oauth?: OAuthConfig|false,disabled?,codemode?,timeout?,protocol?,pool?}` — `false` alone disables the whole OAuth machinery, and with no `headers` the connect is anonymous (no credential class is attached or required).

**A2 Trigger mechanism — 401-challenge, proven by the dev-cluster control + the budget endpoints themselves:**
- `opencode mcp list` (this machine, 2026-12-09 ~18:51Z): `✓ dev-boards connected` and **both** `readonly-home-wuulf-budget` and `admin-home-wuulf-budget` `⚠ needs authentication`. The dev-cluster siblings carry the SAME key-set as C07 left (no `oauth` key) — if OpenCode attempted OAuth eagerly at connect, they would also show needs_auth. They don't.
- `https://mcp.dev.scifi.farm/boards/mcp` GET → **HTTP 400**, `server: uvicorn`, `mcp-session-id` header, **NO `www-authenticate`**; POST `server/discover` → 400; POST `initialize` → **200 + mcp-session-id**. Same-shape responses as the budget endpoints (below) yet different client state — the difference is history, not shape.
- `https://mcp.home-lab.spencerslab.com/wuulf-budget{,-admin}/mcp` GET → **HTTP 400** `{"jsonrpc":"2.0","error":{"code":-32000,"message":"Bad Request: No valid session ID provided"}}` (no www-authenticate — the bearer gate is GONE, see §B); POST `initialize` (protocol 2025-03-26, no auth) → **HTTP 200 + `mcp-session-id`, serverInfo "Actual Budget" 1.0.0** — an anonymous handshake succeeds **right now**, yet `opencode mcp list` still shows needs_auth ⇒ the status is a PERSISTED state (`Mcp.Status` union in the binary: `{status:"needs_auth",error:string}`), set during the pre-sync bearer window, not re-derived; OpenCode does not auto-retry a needs_auth server (it waits for sign-in/reconnect).
- Binary strings (v2.4.5): the transport captures `wwwAuthenticate: response.headers["www-authenticate"]` on non-2xx responses; `loggedFetch` logs `mcp http authentication rejected` on `status===401||403`; DCR runs inside the OAuth/authorize path (`mcp oauth client registration selected` → `registration: static|cimd|dcr`) and the exact error prefix `Dynamic Client Registration rejected (HTTP ` lives there. So the owner's error means: a connect received **401** → OAuth discovery (`/.well-known/...` 404s: `https://mcp.home-lab.spencerslab.com/wuulf-budget-admin/.well-known/oauth-authorization-server` → **404 `{"error":"not_found"}`**) → fallback DCR POST → a Go router answered **404 `404 page not found`** (that plain-Go body reproduced live today at `GET /actual-budget/mcp` → **404 `404 page not found`**).
- **Verdict A:** omitting `oauth` does NOT make OpenCode attempt OAuth on a challenge-free server, but it leaves OAuth ARMED. During the merge→sync window the budget endpoints still answered 401 (`--enable-bearer` live until 17:43/18:21Z today) and the armed OAuth dead-ended in DCR 404 → needs_auth badge, sticky since. With `oauth:false` the same 401 window would have produced a plain connect failure and NO badge and no Sign-in dead-end. The 2026-12-06 scout's "`oauth:false` is REQUIRED" stands as the correct client-side hardening; C07's deletion of it is a real defect even though the trigger was server-side.

### B. SERVER SIDE — C07 HAS reached the live cluster (owner synced today ~17:43/18:21Z); only the PRUNE leftovers remain

| Object | Live state (evidence) |
|---|---|
| `MCPServer/mcp-wuulf-budget` | `spec.args: ["--sse"]` — **no `--enable-bearer`**; `spec.secrets` = exactly 1 (`home-wuulf-budget-mcp-key`/ACTUAL_SESSION_TOKEN); generation 2, Ready `2026-12-09T18:21:52Z`; pod `mcp-wuulf-budget-0` Running 35m **0 restarts** | 
| `MCPServer/mcp-wuulf-budget-admin` | **exists** — created `2026-12-09T17:43:41Z`, args `["--sse","--enable-write"]`, 1 secret, `ACTUAL_SYNC_TTL_MS:"0"`, emptyDir; Ready at 17:44:02Z (**21 s — no bearer-era 5-minute handshake stall**, §1e of 2026-12-06 confirmed as a bearer artifact); pod 72m 0 restarts |
| `MCPServer/mcp-actual-budget` | **STILL EXISTS** (P6 prune pending): old spec — args `["--sse","--enable-bearer"]`, 2 secrets incl. bearer, `claimName: home-wuulf-budget-mcp-data`; pod `mcp-actual-budget-0` 13d Running; its proxy has 3193 cumulative restarts. **Dual-mount of the shared PVC with `mcp-wuulf-budget-0` persists until the prune.** NOT publicly reachable: `Ingress/mcp-multi-server-ingress` has exactly the 8 git-rendered paths (`/actual-budget` gone; probe → 404) |
| `ExternalSecret/home-wuulf-budget-mcp-bearer` | **STILL PRESENT** (pre-C07 state): Ready/SecretSynced, item 075f18ca…, still refreshing hourly (`refreshTime 2026-12-09T18:43:51Z`) — awaiting prune |
| `Application/home-hivetools` (ns `default` — ArgoCD lives in default here, not argocd) | synced to `571a83a88` = **the PR #175 merge commit**; operationState Succeeded `18:21:07→18:21:35Z`, 45 resources; `syncPolicy` still has **no `automated`** (manual, as 2026-12-06 read); status **OutOfSync on exactly one object: `MCPServer/mcp-actual-budget`** |
| `Application/home-wuulf-budget` (chart app) | synced `571a83a88`, Succeeded `18:21:30→18:21:41Z`; **OutOfSync on exactly one object: `ExternalSecret/home-wuulf-budget-mcp-bearer`** |
| `Application/home` (umbrella) | synced `571a83a88` (+ chart base `1.0.202`), Succeeded `18:21:05→18:22:26Z`, 247 resources; OutOfSync set is unrelated (home-mongodb scripts/services, argocd-redis-secret-init RBAC) — no cf-156 object |

**Decisive test per the launch rule:** public endpoints answer **400/200, no `www-authenticate`, zero 401s** ⇒ the bearer is gone ⇒ **cause B was real but is RESOLVED by the owner's syncs of today** (first sync ~17:43 created the admin server, 18:21 applied C07 args + synced the chart app). The remaining B residue is housekeeping: two prune-enabled syncs (see §C).

### C. WHAT THE FIX MUST BE

**Both causes, in order:**

1. **Owner syncs (B residue — no repo change, can happen any time):** manual **prune-enabled** sync of `Application/home-hivetools` (retires `mcp-actual-budget` MCPServer + its workloads, ends the shared-PVC dual-mount) and of `Application/home-wuulf-budget` (prunes `home-wuulf-budget-mcp-bearer` ES; its `deletionPolicy: Delete` retires the derived Secret with it). Neither app has `automated` syncPolicy, so these are explicit UI/CLI acts. Interim relief for the badge without any repo change: `/mcps` → reconnect (or restart the OpenCode service) would clear needs_auth today, since anonymous initialize already succeeds — but the OAuth arming stays, so the badge returns on any future 401.
2. **C08 repo change (A — the durable fix):** restore **`"oauth": false`** on BOTH budget entries in `.opencode/opencode.jsonc` (key-set becomes `{type,url,oauth,disabled,timeout}`; still NO `headers` — credential-free posture unchanged, the value is a boolean with no secret). Dev-cluster siblings keep their omit-oauth shape (they are never-401 endpoints; widening the change to them is not required — C07 review pinned them byte-equal and the s8 dev-cluster-regression leg compares them against the committed baseline). NOTE: this deviates from C07's wording "reduce to the sibling key-set (no oauth/headers)" — the wave-6 ruling's SUBSTANCE (credential-free clients, server-side creds only, OIDC re-enable path) is untouched by an `oauth:false` restore; it is a plan-level amendment the coordinator/owner must sign in the C08 chunk.
   **Suite re-pin: YES, mandatory.** `tests/services/actual-budget-wuulf-mcp.sh` would go red on BOTH budget entries with `oauth:false` restored — the exact legs:
   - header `:57`: "sibling key-set {type,url,disabled,timeout} (oauth/headers present FAILS)";
   - `:1186–1198` (per entry): `SIBLING_KEYS = ['disabled','timeout','type','url']`; `if sorted(e2) == SIBLING_KEYS: ok(...) else: bad(f's8 [C07]: {key} key-set is {sorted(e2)}, want exactly {SIBLING_KEYS} — oauth/headers must be GONE')` — an entry carrying `oauth` FAILS this today;
   - `:1321–1328`: `stray_keys = [pat for pat in (r'"oauth"\s*:', r'"headers"\s*:') ...]; bad('s8 [C07]: oauth/headers keys still present ...')` — a whole-file regex leg: ANY `"oauth":` key in the jsonc fails.
   C08 test pass: key-set leg → `{disabled,oauth,timeout,type,url}` with `oauth` asserted EXACTLY `false` (still failing on `headers` or `oauth:true`/object); stray-keys leg → only `"headers"\s*:` banned; `:57` header re-worded. C07.md's AC3 + mutation item ("re-add `oauth`/`headers` to a client entry → 2 fails") become history per the DECISIONS wording law; the C08 chunk file is the new authority. `.rulesync/rules/overview.md` + AGENTS.md fleet row need NO wording change (they say "no client credential — server-side auth only" — `oauth:false` contradicts nothing; the "bearer" word stays absent, so the C07 hygiene legs survive intact).
3. **After C08 merges:** config reload reconnects both entries (config watch is live per the docs) → anonymous connect → badge gone and per A1/A2 it can never re-arm while `oauth:false` stands. Post-sync live canary stays the delivery proof (follow-up 9 class): `tools/list` over an initialized session on each tier (still gated by P5 for DATA, not for connect).

### D. Not groundable here (handed up)

- Whether OpenChamber's Sign-in button drives the same `authorize` flow (binary strongly indicates yes; UI not exercised from a scout).
- Whether an OpenCode service restart alone (no config edit) clears the persisted needs_auth today — likely per A2, unverified; owner-leg 1's interim relief anyway.
- The exact DCR endpoint URL OpenCode POSTed to (needs client debug logs; immaterial: any DCR target on this host answers 404 — the server publishes no OAuth metadata at all).

*(Written by the C08 scout. If this section reached the file directly, the firewall allowed it this time; otherwise it was handed verbatim inline via RESULT, same class as 2026-12-06.)*
