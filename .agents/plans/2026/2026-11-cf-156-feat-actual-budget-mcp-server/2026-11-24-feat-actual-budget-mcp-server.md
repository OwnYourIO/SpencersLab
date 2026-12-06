# PLAN: Third Actual Budget instance (wuulf) + s-stefanov/actual-mcp MCP server
feature: 2026/2026-11-cf-156-feat-actual-budget-mcp-server

## Goal
Add a third Actual Budget instance (`wuulf-budget`) on home as a pure copy of the live
`bri-budget` pattern — which comes up **without the broken `01-enable-openid` initContainer**
(R2 criterion: the step exists only in the umbrella's own instance-1 `actualbudget:` block;
the shared chart defines no initContainers, so the `chart:`-field copy avoids it by
construction; SSO enablement rides the server's auto-bootstrap path, live-verified) — and
expose an `sstefanov/actual-mcp` ToolHive MCP server on home giving the agent
import-reconciliation / split / assign access to the wuulf budget (read-only tier first =
the absence of `--enable-write`, scoped by a wuulf budget-scoped API key passed through
`ACTUAL_SESSION_TOKEN`). Plan rides the binding owner answers (DECISIONS 2026-11-24, incl.
the replan rulings 2026-11-24): server = s-stefanov/actual-mcp (agigante80 **dropped** —
password-only, no `sessionToken` slot), reconcile = IMPORT-reconciliation only, exports =
statement-vs-Actual with upstream tools, scope = WUULF ONLY, auth = 26.12+ budget-scoped
API keys (session-token path rejected). **C03 (the 2026-11-26 owner rework, binding):**
wuulf is no longer exposed on proxy-remote; the two credential items are minted and
renamed to the owner's spelling (`actualbudget-mcp-key` / `actualbudget-mcp-bearer`)
with real UUIDs; the two ExternalSecret templates + the data PVC move from the home
umbrella into `charts/actualbudget/templates/`, gated per instance (the chart is
consumed by the `bri-budget` and `wuulf-budget` Applications — an unconditional move
would render identically-named objects into both releases: the documented sync-fight
hazard). The inert-until-the-key-lands premise is **over**: with C03 the credential
plumbing goes live. **C04 (the 2026-11-26/27 post-merge owner rulings, binding):** after
C01–C03 landed on `origin/main` (`cad58eb6e`, `f3c6976c3`), the live deploy failed in
the infra class — the MCP pod was `Pending`/`CreateContainerConfigError` and both MCP
ExternalSecrets were `SecretSyncedError` with `remoteRef.key` literally
`OVERRIDE_VIA_CUSTOM_VALUES`, because the two credential UUIDs had been placed at the
**top level** of `custom-values/home/prod-values.yaml`, which the per-app
`wuulf-budget` Application never reads (the generator element carries only the merged
per-app block + `shared-storage` + `subDomain` — the corrected mechanism check, the
authoritative read). C04 folds the four rulings: (1) the two UUIDs move into the
`wuulf-budget: bitwardenIds:` per-app block and the dead top-level copies are deleted
(no base-chart change, no convention deviation, no service-values UUID placement — F1
retracted, F2 withdrawn); (2) the hivetools entry key is renamed `actual-budget` →
`wuulf-budget` (the owner's choice): `MCPServer mcp-wuulf-budget`, proxy Service
`mcp-mcp-wuulf-budget-proxy`, public path `/wuulf-budget` on `mcp.home-lab.spencerslab.com`
— the client-visible URL change (`https://mcp.home-lab.spencerslab.com/wuulf-budget/…`)
is a consequence the owner accepted; (3) **wuulf only** gets a **per-release** SSO
ExternalSecret `{{ .Release.Name }}-sso-secret` (gate `sso.perReleaseSecret`, chart
default false, the wuulf per-app block true) whose data carries
`ACTUAL_OPENID_SERVER_HOSTNAME` **generated per release** from
`nameOverride` + `domain` — the wuulf copy says `https://wuulf-budget.<domain>` instead
of inheriting `https://login.<domain>` from `9e347b84c` (the OIDC fix — the
`Invalid redirect URL` comes from Actual's own `isValidRedirectUrl` gate on the stored
`login.` hostname, not from Keycloak, whose redirect URIs + web origins DID land and
are correct). The credential **source stays shared**: the per-release template
re-pulls the **existing** `actualbudget-sso-secret` Bitwarden item (the UUID is
already delivered per-app in the `wuulf-budget:` custom block), so no new Bitwarden
item is minted; the **shared service-chart SSO template is NOT deleted** — the
`home` base Application keeps producing the single `actualbudget-sso-secret` object
that `home-actualbudget` (umbrella) and `home-bri-budget` consume, and those two
instances stay byte-unchanged (deleting it would make ArgoCD prune the shared
Secret and hard-fail both pods with the exact `CreateContainerConfigError` mode
observed live — the consumer-deciding analysis is recorded in the Verified section);
(4) the validation is re-pinned: the 1:1 check pairs the chart sentinel with the
**consuming per-app** custom block key, dead top-level custom keys are flagged, and
the live-path render AC proves the UUIDs land on the path the per-app Application
actually reads — a render which injects values manually (the C03 recipe) is **not**
evidence of ArgoCD delivery; the post-sync live check is. The 2026-11-27 env-based
hostname variant (the misread of the owner ruling) is RETIRED — the hostname lives
in the per-release secret's data map, not in container env (DECISIONS 2026-11-27
correction).

## Out of scope
- Statement-balance "lock" (`reconciled`) — binding #2; no chunk chases it.
- MCP surface on the `budget`/`bri-budget` instances — binding #5 (wuulf only; the other
  two get entries later; deferred asks ride the final summary comment, no follow-up cards).
  C03 (2026-11-26) makes a future `bri-budget` MCP entry **collision-safe** — the moved
  chart templates are release-prefixed and per-instance gated — but C03 itself renders
  nothing for `bri-budget`.
- The `wuulf-budget` **proxy-remote** enable — removed by the 2026-11-26 owner
  instruction ("so I don't want anything on proxy-remote yet"): wuulf stays reachable
  locally (the proxy-local entry stands), the remote exposure is a later owner act.
  C01's AC3 trio is revised accordingly (recorded as a changed requirement — Open
  questions, C03 section).
- Custom in-repo container — the custom-container branch is closed by binding #3.
- agigante80/actual-mcp-server — **DROPPED, not postponed** (the owner's replan ruling
  2026-11-24, R1): it is password-only with no `sessionToken` slot, so it could never
  carry the owner's chosen budget-scoped API key credential; the s-stefanov/actual-mcp
  surface replaces it wholesale (no shared-chart change in either direction).
- The 26.12.x image pin move itself — a Renovate PR leg the owner merges (never hand-bump);
  **NOT pre-empted by C04 — F4 is decided by the post-merge MCP-container first-log evidence
  (the named follow-up), not by this chunk** (the Keycloak redirect-URI + web-origin
  mutation for `wuulf-budget.spencerslab.com` — **SATISFIED 2026-11-27, live Keycloak
  evidence** — is correct and complete on the Keycloak side; the remaining wuulf-side piece
  is the repo-side hostname fix, C04's F3).
- **The SSO hostname fix on the `budget`/`bri-budget` instances** (the shared `login.`
  hostname — OIDC login is still broken there) — **wuulf only** by the 2026-11-27 owner
  ruling, consistent with the earlier wuulf-only ruling on the `enable-openid` defect; the
  pre-existing instances stay unfixed and are named in the final summary.
- **A base-chart change or `customValuesUrl` annotation wiring** — the corrected mechanism
  check (EXPLORE 2026-11-27) retracts F1 (service-values UUIDs — it would work via the
  same `valuesObject` but is convention-violating) and withdraws F2 (the mechanism already
  delivers the per-app custom block; nothing is missing): the per-app custom block is the
  **only** sanctioned placement, in `custom-values/`.
- **Keeping the dead top-level UUID copies** — they are deleted, not kept: dead config is
  what misled the C03 round, and the re-pinned 1:1 check flags their re-appearance.
- **A new Bitwarden item for the SSO fix** — not needed: the per-release SSO
  ExternalSecret re-pulls the **shared** existing `actualbudget-sso-secret` item (one
  item feeds every instance — the owner's ruling: "share the sso secret, but have the
  release name be apart of the secret"); the per-app delivery of its UUID is the
  proven per-app-merge mechanism. If a per-instance Keycloak client is ever wanted,
  THAT is a new owner prerequisite for a future ticket — stated, not minted by this
  run.
- **Deleting the shared service-chart SSO template** (`services/home/prod/templates/
  secret-actualbudget-sso.yaml`) — C04 ADDs the per-release chart template WITHOUT
  deleting the shared one: the `home` base Application must keep producing
  `actualbudget-sso-secret` or ArgoCD prunes it and the umbrella's (values L908-910)
  and bri's (chart values L33-36) `envFrom` references dangle — the exact
  `CreateContainerConfigError` hard-fail mode observed live on the MCP secret.
- **Migrating the two running instances onto per-release secrets** — a NAMED
  FOLLOW-UP the owner can choose later (once wuulf works): it deletes the shared
  template and re-points the consumers; the umbrella is not a chart consumer, so that
  migration is an architectural change belonging to a future ticket, not C04.
- Deployment stage (unchecked) — no deploy fixer, no PR push leg. The work is on the
  ticket branch (the C04 dev makes no commits; the coordinator commits C04 after review
  approval); `main` is never advanced by this run, and landing onto `main` is the
  owner's PR act alone (DECISIONS 2026-11-25 posture change).

## Verified at planning time (2026-11-24)
- **26.12.0 is NOT published** — confirmed by the Post Research round (2026-11-24): GitHub
  releases top out at `v26.11.0` (published 2026-11-02); npm `@actual-app/api` `latest` =
  26.11.0, `nightly` = 26.12.0-nightly.20261124. Earliest credible signals the API-key
  feature is near: the npm `nightly` date stamp + the five `upcoming-release-notes/`
  API-key fragments on master. **Re-check early December 2026.** Consequence: API-key
  wiring is **gated on 26.12.x publication**. No fallback is invented (the owner rejected
  the session-token path) — until the gate clears, the credential plumbing lands inert
  and the ExternalSecret stays unready (a visible failure, not a silent one).
- **s-stefanov image pin policy (replan ruling R1):** the image name
  `sstefanov/actual-mcp` (Docker Hub) is README-verified at planning time (2026-11-24);
  the **tag comes from a live registry query at implementation time** (C02 Notes item 1)
  — never from memory or lexicographic order. Research: the Docker Hub image **lags the
  repo** (image 2026-10-20 vs repo push 2026-11-23). Cautionary precedent from this
  run's own round-1 mistake: `0.4.2` (published 2025-12-31, bundles SDK 25.12.0) sorts
  lexicographically *above* `0.35.2` (newest since 2026-11-22, bundles SDK 26.11.0) yet
  is the OLDER build. The image line stays Renovate-trackable under the existing
  plain-image custom manager (same `image:` string shape in the service values, docker
  datasource); the chosen name+tag + query time are recorded in DECISIONS.md.
- **R2 grounded by construction (2026-11-24):** `charts/actualbudget/values.yaml` defines
  **no** initContainers — the broken `01-enable-openid` step (`npm run enable-openid
  --prefix /app || true`; the pinned 26.10.0 image has no `enable-openid` script, so it
  fails `Missing script: enable-openid`) exists ONLY in the umbrella's own instance-1
  `actualbudget:` block (`services/home/prod/values.yaml:912-919`). The wuulf
  `chart:`-field copy inherits only the chart's values → no initContainers; the SSO
  `envFrom` wiring is hardcoded in the chart values (lines 22-24) and enablement rides
  the server's auto-bootstrap path (live-verified: "OpenID configuration found.
  Preparing server to use it" → "OpenID configured!"). **No per-instance route was
  needed** — the round-1 "blocking owner question" fallback therefore never fires, and
  `charts/actualbudget/values.yaml` is untouched by this plan.

### Verified at C03 replan time (2026-11-26)

- **The C01/C02 surface is branch-only — nothing of it is live** (readonly-home-kubernetes,
  2026-11-26): targeted gets for `actual-budget-mcp-data` PVC, `wuulf-budget-data` PVC,
  ExternalSecrets `actual-budget-mcp` / `actual-budget-mcp-key`, MCPServer
  `mcp-actual-budget` — all five answer **not found** (the branch is unmerged; ArgoCD
  tracks `main`). Consequence for C03's template move: there is **no live object the
  move prunes** — the values-and-appset.md "moving templates" ownership-flip hazard
  (prune-before-adopt credential gaps, orphaned target Secrets) does not fire; every
  C01/C02/C03 object is a pure creation at first post-merge sync.
- **`home-actualbudget` cannot render `charts/actualbudget` templates by construction**:
  `services/home/prod/Chart.yaml` carries seven `app-template` dependencies (one aliased
  `actualbudget`) and **no** `actualbudget` chart dependency (verified 2026-11-26) — the
  instance-1 block is an app-template subchart, not a chart consumer.
- **The appset values merge** (`charts/base/templates/appset-charts.yaml:101-123`): each
  app's chart values = the per-app top-level block (`index $.Values $appName`) merged with
  the service-wide custom-values file's top-level keys (documented precedence: per-app
  custom > service-wide custom > service-level globals > base values). The chart's own
  `bitwardenIds` map (lowest tier) is overridden by `custom-values/home/prod-values.yaml`'s
  top-level `bitwardenIds` — the same injection that resolves `actualbudget-sso-secret`
  today; the per-app belt-and-braces blocks (`wuulf-budget: bitwardenIds: …`) land as a
  nested key, never as the chart's top-level map, so they do not feed chart templates.
- **Gate + naming precedents (read 2026-11-26):** the `shared-storage` conditional-template
  pattern (chart declares the default map; the template uses nil-safe `index` access —
  `storage-and-secrets.md` §2, live example
  `services/gpu/prod/templates/pvc-knowledge-default.yaml`); the `enabled` nil-safe gate
  vocabulary (`charts/hivetools/templates/generic-mcpserver.yaml:2`, referenced by the
  appset opt-out comment at `appset-charts.yaml:17-18`); release-prefixed object names in
  a `chart:`-multi-instance chart (`charts/zigbee2mqtt` — deployed three times via
  `chart:` as `zigbee2mqtt` / `zigbee2mqtt-coord` / `zigbee2mqtt-remote`;
  `templates/secret-zigbee2mqtt.yaml` names `{{ .Release.Name }}` +
  `{{ .Release.Name }}-secret`, `templates/pvc-zigbee2mqtt-default.yaml` names
  `{{ .Release.Name }}`); `deletionPolicy: Delete` on every MCP-credential ExternalSecret in
  the repo (`secret-argocd-mcp.yaml`, `secret-grafana-mcp-token.yaml`,
  `secret-grafana-mcp-admin-token.yaml`, `secret-postgres-mcp.yaml`).
- **Chart consumers (grep 2026-11-26):** `chart: actualbudget` occurs exactly twice in
  `services/` — `bri-budget` (home values:103) and `wuulf-budget` (home values:107). No
  other category consumes the chart.

### Verified at C04 replan time (2026-11-27, post-rebase — the C01–C03 code is upstream
history, `cad58eb6e` / `f3c6976c3`, planned against `origin/main` tip `d2f22e08a`)

- **The corrected per-app value flow (the authoritative read — EXPLORE "Mechanism
  correction check (2026-11-27)", live element evidence):** `home` base Application
  (base-chart source; `valueFiles`: service values file → custom-values URL, custom wins)
  → base chart renders `home-charts-appset` (per-app block = service block ← custom block,
  merged at the generator, `appset-charts.yaml:36` — `merge $extraValues
  (index $.Values $appName)`) → the templatePatch turns the element `values` into
  `helm.valuesObject` (lines 115–122) → final chart values = chart defaults ←
  `valueFiles: [values.yaml]` (a no-op: there is no `values.yaml` at the repo root; it is
  the chart's own file re-applied, resolved against the source path `charts/actualbudget`)
  ← `valuesObject`. The **top-level** `bitwardenIds` map is NOT part of the per-app
  pipeline (the live `home-charts-appset` element for `wuulf-budget` carries only the app
  block + `shared-storage` + `subDomain` — no top-level map); the per-app custom block IS
  delivered (the same element carries `bitwardenIds.actualbudget-sso-secret:
  3f3ebb88-…`, which exists only in the per-app custom block — the distinguishing
  evidence; the SSO ES rendered by the umbrella cannot distinguish the path because the
  UUID value is identical at both levels). `domain` / `clusterName` additionally reach the
  per-app chart via `helm.parameters` (`appset-charts.yaml:73-76`).
- **The live failure state (2026-11-27, the rework trigger):** MCP pod `mcp-actual-budget-0`
  `Pending` / `CreateContainerConfigError: secret "home-wuulf-budget-mcp-bearer" not found`
  (zero restarts — the container never started; the operator's `CrashLoopBackOff`
  condition message mislabels it — trust the pod), both MCP ExternalSecrets `Ready: False`
  / `SecretSyncedError` with `remoteRef.key` literally `"OVERRIDE_VIA_CUSTOM_VALUES"`, the
  derived Secrets absent (the kubelet wait message is authoritative; the MCP SA is
  `forbidden` on `get secrets`), PVC `home-wuulf-budget-mcp-data` `Bound` 5Gi; the wuulf
  app pod `Running 1/1` (its envFrom target `actualbudget-sso-secret` exists — the shared
  ES is `Ready: True / SecretSynced` with the real UUID).
- **The hivetools name derivation, grounded in the actual templates (not a pattern):**
  `charts/hivetools/templates/generic-mcpserver.yaml` — `metadata.name: mcp-{{ $name }}`
  and `oidcConfigRef.audience: {{ $config.oidc.audience | default $name }}`;
  `generic-mcp-ingress.yaml` — ONE shared `Ingress mcp-multi-server-ingress` on host
  `mcp.{{ subDomain|clusterName }}.{{ domain }}` (home: `mcp.home-lab.spencerslab.com`,
  `cluster-wildcard-cert`), one `path: /{{ $name }}` (Prefix) per enabled server routing to
  `mcp-mcp-{{ $name }}-proxy` port 8080 (the operator prefixes service names with
  `mcp-`); the operator also derives the StatefulSet/pod `mcp-<name>` / `mcp-<name>-0`
  with label `toolhive-name=mcp-<name>` and the `-headless` Service (mcp-servers.md + the
  live object naming). For the key `wuulf-budget`: `MCPServer mcp-wuulf-budget`, path
  `/wuulf-budget`, proxy Service `mcp-mcp-wuulf-budget-proxy`, headless
  `mcp-mcp-wuulf-budget-headless`, pod `mcp-wuulf-budget-0`, audience `wuulf-budget`
  (inert — ToolHive OIDC is disabled chart-wide).
- **`charts/actualbudget/values.yaml` (origin/main):** `mcp: {enabled: false}` chart
  default + the `bitwardenIds` map with exactly the two MCP sentinels (no SSO key today);
  `envFrom: - secretRef: name: "actualbudget-sso-secret"` hardcoded under
  `app-template.controllers.actual.containers.main` (a list — a per-app value REPLACES it
  on deep-merge; overridable); the chart defines no SSO template (the four templates are
  the two MCP ExternalSecrets + the MCP data PVC + the ungated `pvc-data-default.yaml`);
  no `sso` / `perReleaseSecret` key anywhere (no name collision for the C04 gate); the
  `nameOverride` lives under `app-template.global` (the in-chart precedent expression for
  per-release naming: `index .Values "app-template" "global" "nameOverride" | default
  .Chart.Name` in `pvc-data-default.yaml`).
- **The shared SSO template (`services/home/prod/templates/secret-actualbudget-sso.yaml`,
  rendered by the service chart via the `home` base Application) — where the hostname
  value is set today:** the rendered constant `ACTUAL_OPENID_SERVER_HOSTNAME:
  "https://login.{{ .Values.domain }}"` (regressed by `9e347b84c`, 2026-08-05, re-saved
  on every start by the forced bootstrap per the pinned 26.10.0 source), `ACTUAL_OPENID_ENFORCE:
  "true"`, `ACTUAL_USER_CREATION_MODE: "login"`, and the three pulls (`bitwarden-login`
  username → `client_id`, `bitwarden-login` password → `client_secret`, `bitwarden-uri` →
  `discovery_url`) with `remoteRef.key` = `index .Values "bitwardenIds"
  "actualbudget-sso-secret"` — resolved through the service chart's TOP-LEVEL values (the
  top-level custom mirror); the per-app custom block carries the same UUID (live element
  evidence) — what a chart-level template consumes.
- **The OIDC failure trace (EXPLORE Q3, grounded in the pinned v26.10.0 source + live
  Keycloak):** the `Invalid redirect URL` 400 is produced by Actual's own
  `isValidRedirectUrl` gate (`app-account.js` → `accounts/openid.ts`: true only when the
  UI `returnUrl` host equals the stored `server_hostname` host) — the UI at
  `https://wuulf-budget.spencerslab.com` presents that host, the stored value is
  `https://login.spencerslab.com` → mismatch → 400, Keycloak never contacted; the
  Keycloak-side redirect (`https://login.spencerslab.com/account/login`) is unregistered
  and routes to Keycloak itself, not the app. Live Keycloak (read-only SQL): client
  `actualbudget` (realm `SpencersLab`) carries redirect URIs + web origins for
  `budget.` / `bri-budget.` / **`wuulf-budget.`** — the `wuulf-budget` entry is NEW
  (the 2026-11-23 baseline had only the first two): **owner Prerequisite 1 landed and is
  correct and complete on the Keycloak side.** The same gate failure applies to the
  pre-existing `budget.`/`bri-budget.` instances (shared secret, same `login.` hostname) —
  out of scope by the wuulf-only ruling.
- **`custom-values/home/prod-values.yaml` layout (origin/main):** the DEAD top-level MCP
  UUID copies (`actualbudget-mcp-key: 29e97ab5-…`, `actualbudget-mcp-bearer: 075f18ca-…`,
  ~lines 30-31); the `bri-budget:` / `wuulf-budget:` / `actualbudget:` per-app blocks
  carry only `actualbudget-sso-secret: 3f3ebb88-…`; the top-level `actualbudget-sso-secret`
  mirror + the 8 pre-existing top-level mirrors are ALIVE (the umbrella templates consume
  top-level).
- **The SSO amendment's consumer-deciding lines (2026-11-27 — the owner ruling's live-
  workload analysis, quoted from `origin/main`):**
  - The shared template's object name — `services/home/prod/templates/secret-actualbudget-
    sso.yaml` L4 `name: "actualbudget-sso-secret"` (metadata) + L8-9 `name:
    "actualbudget-sso-secret"` (target) + `creationPolicy: Owner`, L16
    `ACTUAL_OPENID_SERVER_HOSTNAME: "https://login.{{ .Values.domain }}"` — rendered ONCE
    by the service chart via the `home` base Application (the single shared object the
    live read found `Ready: True / SecretSynced` with the real UUID). **C04 does not
    delete or modify it.**
  - The umbrella consumer — `services/home/prod/values.yaml` L892 top-level `actualbudget:`
    block (NOT a chart consumer — `services/home/prod/Chart.yaml` carries no `actualbudget`
    dependency, verified 2026-11-26): L908-910 `envFrom: - secretRef: name:
    "actualbudget-sso-secret"` + L928 the broken `01-enable-openid:` initContainer. The
    chart's new per-release template renders NOTHING into the `home` Application manifest;
    the shared object it references is still produced by the service chart → **no prune,
    the env wiring intact, OIDC env unchanged** (still the `login.` value — the wuulf-only
    ruling).
  - The bri consumer — `bri-budget:` block L961-964 (carries ONLY
    `app-template.global.nameOverride: bri-budget`): no envFrom override → the chart
    default L33-36 `envFrom: - secretRef: name: "actualbudget-sso-secret"` stands. With
    the `sso.perReleaseSecret` chart default `false`, the per-release template renders
    EMPTY for bri → **zero new objects, the bri render byte-identical (md5 parity), the
    envFrom target still produced by the `home` Application → no prune, OIDC env
    unchanged.**
  - **The deletion consequence (why the shared template is NOT deleted):** deleting it
    from the service chart would drop `actualbudget-sso-secret` from the `home`
    Application manifest → ArgoCD prunes the shared Secret on the next sync → the
    umbrella's L908-910 and the chart-default L33-36 `envFrom` references dangle → the
    kubelet blocks both pods with `CreateContainerConfigError: secret
    "actualbudget-sso-secret" not found` — the **exact hard-fail mode observed live on
    the MCP secret** (zero restarts, 2026-11-27 probe). The adopted shape is therefore:
    ADD the per-release chart template (gated, release-prefixed), keep the shared
    service-chart template untouched.
  - **A single template cannot serve both (checked, rejected):** the per-release name
    (`{{ .Release.Name }}-sso-secret`) exists only in the per-app chart flow — the
    appset element carries the per-app `helm.releaseName` (`home-wuulf-budget` /
    `home-bri-budget`, `appset-charts.yaml`); the service chart is rendered once by the
    `home` base Application with NO per-release context and a single fixed object name
    (L4/L8 above). Two templates coexist: the shared one (service chart, `home`
    Application, untouched) + the per-release one (`charts/actualbudget`, gated,
    release-prefixed) — both pull the SAME Bitwarden item (`actualbudget-sso-secret`,
    `3f3ebb88-…`): the shared template through the service chart's TOP-LEVEL values
    (the top-level custom mirror), the per-release template through the per-app
    `valuesObject` (the per-app custom block — the proven mechanism, the live element
    evidence).
  - **The wuulf delivery path (the envFrom list-replacement trap, now the delivery
    path):** the wuulf per-app block overrides `app-template.controllers.actual.
    containers.main.envFrom` with `- secretRef: name: home-wuulf-budget-sso-secret` — a
    list, so the per-app value REPLACES the chart's single-entry list. The replacement
    is complete: the app's entire SSO env (client_id / client_secret / discovery_url /
    hostname / enforce / creation mode) comes from that one secret, so the one-entry
    replacement loses nothing; the app pod restarts consuming its OWN release-prefixed
    secret (generated hostname) while the shared object still exists for the other two
    consumers.

## Prerequisites (owner ops / owner-owned legs — never a chunk task)
1. **Keycloak mutation — SATISFIED (2026-11-27, live Keycloak evidence, read-only SQL):**
   `https://wuulf-budget.spencerslab.com/*` is in the `actualbudget` client's Valid
   Redirect URIs **and** Web Origins (realm `SpencersLab`; the 2026-11-23 baseline had
   only `budget.` / `bri-budget.`) — correct and complete on the Keycloak side. The
   remaining wuulf-side piece is the **repo-side hostname fix** (C04's F3: the
   per-release GENERATED `ACTUAL_OPENID_SERVER_HOSTNAME` in the per-release SSO
   ExternalSecret's data map), not a further Keycloak mutation. **No new Bitwarden
   item is needed by C04** — the per-release SSO ExternalSecret re-pulls the SHARED
   existing `actualbudget-sso-secret` item (one item feeds every instance — the owner's
   ruling; its UUID is already delivered per-app in the `wuulf-budget:` custom block);
   a future per-instance Keycloak client would be a new owner prerequisite for a future
   ticket (stated, not minted).
2. **Bitwarden items — SATISFIED (2026-11-26 owner mint; the 2026-11-24 OQ1 split
   stands, the names are the owner's, not the run's guesses):** (a) `actualbudget-mcp-key`
   — LOGIN item; `password` = the wuulf budget-scoped API key → ExternalSecret →
   `ACTUAL_SESSION_TOKEN`; (b) `actualbudget-mcp-bearer` — LOGIN item; `password` = a
   random MCP-side Bearer token → ExternalSecret → `BEARER_TOKEN`. The owner supplied
   both names and UUIDs (DECISIONS 2026-11-26; the item-name → role mapping is
   name-derived — Open questions OQ3); C03 lands them in
   `custom-values/home/prod-values.yaml` (instruction 4). **The inert-until-the-key-lands
   premise is over** — see Risks.
3. **Version leg (26.12.x)** — 26.12.0 is not published yet (Post Research, 2026-11-24;
   earliest signals: the npm `nightly` date stamp + the five `upcoming-release-notes/`
   API-key fragments on master — **re-check early December 2026**). When 26.12.x
   publishes, Renovate proposes the `ghcr.io/actualbudget/actual-server` pin move in the
   two pinned files — `charts/actualbudget/values.yaml` + the `actualbudget:` umbrella
   block in `services/home/prod/values.yaml`; the owner merges (never hand-bump).
   Carried consequence (DECISIONS #4a): the pin move re-renders **all three** instances
   (shared pin) while the MCP surface stays wuulf-only.
4. **API-key minting — SATISFIED (2026-11-26, per the owner's rework instruction: the
   key is minted into `actualbudget-mcp-key`'s `password` field, UUID
   `29e97ab5-db7f-4214-affd-b50e0032788d`).** Scope per OQ2 (answered as the plan
   guessed) stands: the **full documented-workflow scope** — one grant to the wuulf
   budget file = reads + every in-file write; the key has **NO read/write axis**
   (Post Research Q2), so no scope change is needed when the write tier is flipped
   later.

## Commands
`export PATH=$HOME/.local/bin:$PATH` first — without it, helm-guarded checks silently
mass-skip. This repo has no unit-test suite: "tests" are these render/grep validations.
Render checks run on a /tmp copy of the chart with `helm dependency update` (no vendored
tgz in git) so the in-place tree stays clean (EXPLORE precedent).

Repo-wide set (dev runs while implementing; review re-runs as the first step of every review):
- `helm lint charts/actualbudget`
- /tmp copy of `charts/actualbudget` + `helm dependency update` →
  `helm template home-wuulf-budget <copy> --set app-template.global.nameOverride=wuulf-budget --set bitwardenIds.actualbudget-sso-secret=test-uuid`
  → Service+Deployment `home-wuulf-budget`, PVC `wuulf-budget-data`, no `OVERRIDE_*` in output
- R2 validation line: `grep -c "enable-openid" charts/actualbudget/values.yaml` → 0 (the
  chart defines no initContainers; the broken `01-enable-openid` step exists only in the
  umbrella's instance-1 `actualbudget:` block) + the wuulf render above shows **no
  `initContainers`** on the rendered Deployment while its `envFrom: secretRef` is
  present (SSO wiring intact; enablement rides the auto-bootstrap path). **C04
  updates this leg:** after the C04 envFrom override, the wuulf render's `envFrom`
  points at `home-wuulf-budget-sso-secret` (the per-release object) — the SSO wiring
  is intact via the release-named secret, and the BRI render (below, leg ii) still
  points at the chart-default `actualbudget-sso-secret` (unchanged)
- Grep trio (C01, **revised by the 2026-11-26 owner instruction — changed requirement,
  recorded in Open questions**): `grep -n "wuulf-budget" services/home/prod/values.yaml services/proxy-local/prod/values.yaml custom-values/home/prod-values.yaml`
  — the `charts:` entry, the `ingress.subdomains` entry, the proxy-local entry (with
  `client_id=actualbudget` and a `wuulf-budget` redirect URI), and the custom-values
  UUID mirrors all present; **plus the changed leg**: `grep -c "wuulf-budget" services/proxy-remote/prod/values.yaml`
  → 0 (the C01 proxy-remote `enabled: true` entry is removed by C03; wuulf is not
  exposed remotely)
- /tmp copy of `charts/hivetools` + `helm dependency update` → extract the home `hivetools:`
  block to a temp file (python3/PyYAML) →
  `helm template hivetools <copy> -f <block> --set domain=test.example.com --set clusterName=testcluster --set subDomain=home-lab`
  (the mcp-servers.md Validation recipe; the entry key is now `hivetools.mcp.wuulf-budget`
  after the C04 rename) → `MCPServer mcp-wuulf-budget` (pinned image, streamable-http,
  mcpPort 3000, args `--sse` + `--enable-bearer`, **no `--enable-write`**), `secrets:`
  entries `name: home-wuulf-budget-mcp-key` (key `ACTUAL_SESSION_TOKEN`) and
  `name: home-wuulf-budget-mcp-bearer` (key `BEARER_TOKEN`) — the **release-prefixed**
  names (key-independent — C03 ruling) — the data volume
  `claimName: home-wuulf-budget-mcp-data`, ingress `host: mcp.home-lab.test.example.com`
  with `path: /wuulf-budget` (Prefix) → `mcp-mcp-wuulf-budget-proxy:8080`; the
  `hivetools.mcp` map carries the `wuulf-budget` key and does **NOT** carry
  `actual-budget` (a rename, not an add); no `OVERRIDE_*` sentinel in the server's
  rendered resources. (After C03 the two ExternalSecrets no longer render in this render
  — they live in `charts/actualbudget/templates/`; their UUID resolution is proven by
  the wuulf chart render below, per the C02 final review's finding-R1
  substitute-proof pattern. The operator-derived object set — StatefulSet/pod
  `mcp-wuulf-budget` / `mcp-wuulf-budget-0`, label `toolhive-name=mcp-wuulf-budget`, the
  `-headless` Service — is confirmed by the post-sync live check, not this render.)
- **C04 render proofs** (chart /tmp copy + `helm dependency update`):
  (i) **the live-path proof — the AC that would have caught the C03 bug; wuulf, all
  gates open, the real per-app injection path** — extract the **merged per-app
  `wuulf-budget` block**: the service values' `wuulf-budget:` block deep-merged with the
  `wuulf-budget:` block of `custom-values/home/prod-values.yaml` (python3/PyYAML;
  custom wins — exactly what `appset-charts.yaml:36` produces into the element `values`
  and the templatePatch delivers as `helm.valuesObject`, per the corrected mechanism
  check) →
  `helm template home-wuulf-budget <copy> -f <merged-block file> --set domain=test.example.com`
  (the block already carries `mcp.enabled: true` + `sso.perReleaseSecret: true` + the
  three UUIDs — **no manual UUID injection of any kind**; the C03 recipe — top-level
  `bitwardenIds` map injected via `-f` — is **retired as an AC**: it simulated an
  injection that does not happen for per-app Applications) → assert: ExternalSecret
  `home-wuulf-budget-mcp-key` with `remoteRef.key` =
  `29e97ab5-db7f-4214-affd-b50e0032788d` (the **real UUID resolved through the per-app
  `valuesObject` path — the path the live Application spec carries — not a sentinel**) +
  target data key `ACTUAL_SESSION_TOKEN` + `deletionPolicy: Delete`; ExternalSecret
  `home-wuulf-budget-mcp-bearer` with `remoteRef.key` =
  `075f18ca-a137-415a-9296-b50e0033589c` + `BEARER_TOKEN` + `deletionPolicy: Delete`;
  ExternalSecret `home-wuulf-budget-sso-secret` with all three pulls (`client_id` /
  `client_secret` / `discovery_url`) at `remoteRef.key` =
  `3f3ebb88-bded-44bf-afc9-b49d00225182` — **the SAME UUID the shared template pulls
  (the shared Bitwarden item is still the source; one item, two object names)** —
  `ACTUAL_OPENID_SERVER_HOSTNAME` = `https://wuulf-budget.test.example.com` (**the
  per-release GENERATED value resolves from `nameOverride` + `domain` — not
  `https://login.…`**), `ACTUAL_OPENID_ENFORCE: "true"`,
  `ACTUAL_USER_CREATION_MODE: "login"`, `deletionPolicy: Delete`; the rendered
  Deployment's `envFrom` → `secretRef.name` = `home-wuulf-budget-sso-secret` (the
  per-app override — the list-replacement trap: the replacement list IS the complete
  SSO env source for the wuulf app); the C01 legs intact (Service+Deployment
  `home-wuulf-budget`, 0 `initContainers`); PVC `home-wuulf-budget-mcp-data` (RWO
  5Gi); **0 `OVERRIDE_*`** in the render
  (ii) **bri, all gates closed (the chart defaults — no `mcp` / `sso` keys set)** —
  `helm template home-bri-budget <copy> --set app-template.global.nameOverride=bri-budget`
  → Service/Deployment/PVC/ServiceAccount `home-bri-budget` with the standing legs intact
  (0 `initContainers`, `envFrom` → `actualbudget-sso-secret` — the **chart default,
  unchanged**, 0 `OVERRIDE_*`) and **zero** objects named `*mcp-key` / `*mcp-bearer` /
  `*mcp-data` / `home-bri-budget-sso-secret` (grep the render: 0 hits) — **`bri-budget`
  renders NONE of the MCP or per-release SSO objects**; the gate-closed confirmation is
  the full-render absence AND `--show-only templates/secret-actualbudget-sso-release.yaml`
  answering "could not find template" (the empty-render gate proof, the helm v3.16
  gotcha in the skill); the **bri chart render is byte-identical to the pre-C04
  `origin/main` render** (md5 parity — no pre-existing resource name changed anywhere);
  the **shared `actualbudget-sso-secret` object is NOT in this render at all** (it is
  produced by the service chart's `home` base Application, not by the per-app chart) —
  bri's envFrom target name is still produced there after C04 (the shared template is
  not deleted — the consumer-deciding analysis above)
  (iii) **home-actualbudget (the umbrella) — the live-pair no-prune proof** — home
  umbrella /tmp copy + deps, `helm template home <copy> --set
  bitwardenIds.actualbudget-sso-secret=test-uuid …` pre/post C04 → the shared
  `actualbudget-sso-secret` ExternalSecret is **PRESENT in the home Application manifest
  in both renders** (the service-chart template is NOT deleted by C04 — the object the
  umbrella's L908-910 `envFrom` and the bri chart-default L33-36 `envFrom` reference
  keeps being produced: **no ArgoCD prune, no dangling reference, no
  `CreateContainerConfigError` window**); **zero** `home-*-sso-secret` / `*mcp-*`
  objects in that render (grep 0 — `home-actualbudget` is an app-template block in the
  service chart, not a chart consumer: `services/home/prod/Chart.yaml` carries no
  `actualbudget` dependency, verified 2026-11-26 — the chart's new per-release template
  renders NOTHING into the home manifest); `git diff --
  services/home/prod/templates/secret-actualbudget-sso.yaml` **empty** (the shared
  template byte-unchanged — the shared credential source object is untouched); the
  `home-actualbudget` Deployment doc sha256 **identical** pre/post C04 (the broken
  `01-enable-openid` initContainer STILL present, L928 — instance 1 untouched)
  (iv) **collision-safety proof (the gates enabled on two instances)** —
  `helm template home-bri-budget <copy> --set mcp.enabled=true --set sso.perReleaseSecret=true --set app-template.global.nameOverride=bri-budget --set bitwardenIds.actualbudget-mcp-key=test-uuid-1 --set bitwardenIds.actualbudget-mcp-bearer=test-uuid-2 --set bitwardenIds.actualbudget-sso-secret=test-uuid-3`
  → the MCP + per-release SSO objects render as `home-bri-budget-mcp-key` /
  `home-bri-budget-mcp-bearer` / `home-bri-budget-mcp-data` / `home-bri-budget-sso-secret`
  — **no object name shared** with the wuulf release's `home-wuulf-budget-mcp-*` /
  `home-wuulf-budget-sso-secret` (release-prefixed names: a second instance enabling a
  gate cannot sync-fight the first)
  (v) **generated-not-literal proof (the owner's AC: the hostname is generated, not a
  hardcoded literal)** — same chart /tmp copy, gate open, `helm template
  home-wuulf-budget <copy> -f <merged-block file> --set domain=test.example.com --set
  app-template.global.nameOverride=other-thing` → the rendered
  `home-wuulf-budget-sso-secret` (the release name is the RELEASE argument, independent
  of nameOverride) carries `ACTUAL_OPENID_SERVER_HOSTNAME` =
  `https://other-thing.test.example.com` — **the hostname follows the `nameOverride`
  value, proving it is computed (`nameOverride` + `domain`) and not a hardcoded
  `wuulf-budget.` or `login.` literal**; a chart-template file grep shows the hostname
  expression references the `nameOverride` path + `.Values.domain` and contains **no
  `login.` literal and no instance-name literal** (suite s5 leg)
- 1:1 sentinel↔custom-values (C04 shape — **re-pinned at the C04 replan**): every
  `OVERRIDE_VIA_CUSTOM_VALUES` in `charts/actualbudget/values.yaml` (now **three**
  sentinels: `actualbudget-mcp-key` / `actualbudget-mcp-bearer` / `actualbudget-sso-secret`
  — count-based; a fourth unmirrored sentinel fails) has a real-UUID (not a sentinel)
  counterpart **in the consuming per-app custom block**: the two MCP keys in
  `custom-values/home/prod-values.yaml`'s `wuulf-budget: bitwardenIds:` (the only
  gate-open consumer) and the SSO key in the `wuulf-budget:` block (the `bri-budget:`
  block's copy is asserted too — regression). **The two moved MCP keys are ABSENT from
  the top-level `bitwardenIds`** — dead config flagged (a re-appeared top-level copy
  fails; dead config is what misled the C03 round). The 8 pre-existing top-level sentinels
  keep their top-level UUID mirrors (the umbrella templates consume top-level — unchanged).
  **Expected GREEN after C04** — the owner's two UUIDs sit on the per-app path the live
  Application spec carries (the deliberate red state of the 2026-11-24 ruling ended with
  C03; C04 moves the mirrors onto the path that actually renders)
- `bash tests/services/actual-budget-wuulf-mcp.sh` — the hermetic structure suite (the Test
  Writing stage writes it in one session before any dev; dev runs it while implementing,
  review re-runs it). **C04: the suite is re-pinned by a FRESH Test Writing session before
  C04 dev** (s5 → the `hivetools.mcp.wuulf-budget` key (present) + `actual-budget` key
  (absent) + the new chart SSO template shape + the wuulf `envFrom` override + the chart
  default `sso.perReleaseSecret: false`; s6 → the 1:1 re-pin to chart-sentinel ↔
  consuming-per-app-block with the dead top-level key flag). **The current 48/0 green
  suite is NOT proof of a working deploy — it passed on the broken deploy** (the C04
  lesson, ruling 4): a render which injects values manually (the C03 recipe) is not
  evidence of ArgoCD delivery. After C04's re-pin, a green suite asserts the per-app
  delivery path (the merged per-app block render resolves the real UUIDs), and **a live
  post-sync check is the final evidence** (the ExternalSecrets flip to
  `Ready: True / SecretSynced`, the MCP pod starts, the SSO login flow completes end-to-end
  on the already-registered Keycloak side); the read-only boundary is still the
  **absence of `--enable-write`**, and F4 is settled by the MCP container's **first logs**
  (a named follow-up — see Post-merge verification follow-ups), not pre-empted
- Container-build leg: **not applicable** — there is no `docker build` in this plan (the
  upstream GHCR image is used; the custom-container branch is closed), so the
  `docker build => no-daemon, CI-deferred` gate shape never fires.

## Skills (named per stage — a fresh session loads these)
- C01: `helm-chart-creation` (the service trio + custom-values plumbing;
  `references/values-and-appset.md` — the `chart:` multi-instance pattern), `helm-bjw-s-chart`
  (app-template 5.0.1), `gitops-workflows` (ArgoCD applies everything; never `kubectl apply`)
- C02: `helm-chart-creation` (`references/mcp-servers.md` — the primary recipe;
  `references/storage-and-secrets.md` — ESO/Bitwarden shapes), `helm-bjw-s-chart`,
  `gitops-workflows`
- C03: `helm-chart-creation` (`references/values-and-appset.md` — the "Moving templates
  between a chart and a service umbrella" section + the `chart:` multi-instance pattern +
  the appset values-merge; `references/mcp-servers.md` — the ExternalSecret shape + the
  `deletionPolicy: Delete` technique; `references/storage-and-secrets.md` — the
  `shared-storage` conditional-template pattern), `helm-bjw-s-chart`, `gitops-workflows`
  (ArgoCD applies everything; the ownership-flip notes)
- C04: `helm-chart-creation` (`references/values-and-appset.md` — the appset values-merge
  + the per-app custom-block delivery mechanism (the corrected mechanism check, EXPLORE
  2026-11-27); `references/mcp-servers.md` — the `MCPServer` name derivation from the
  `mcp` map key + the ingress path/Service derivation; `references/storage-and-secrets.md`
  — the ExternalSecret `deletionPolicy: Delete` convention + the verbatim ArgoCD boilerplate),
  `helm-bjw-s-chart` (the `mcp.enabled` / `sso.perReleaseSecret` gate vocabulary —
  nil-safe `index` gates), `gitops-workflows` (ArgoCD applies everything; the post-sync
  live check is the evidence — never `kubectl apply`)
- Test Writing stage: `helm-chart-creation` (Validation section) + the
  `tests/services/home-dead-image-refs.sh` hermetic-script style
- Post Research round: verifies the 26.12.x publication + the budget-scoped API-key surface
  (the plan's gate; no session-token fallback exists)
- Chunk reviews + Final Review: the `## Commands` set above + each chunk's acceptance
  criteria. C01–C03 reviews read the working diff (the then uncommitted posture); C04's
  review reads the ticket-branch commit diff (the coordinator commits C04 after review
  approval — the branch-committed posture, DECISIONS 2026-11-25)

## Chunks
| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | wuulf-budget — the third Actual Budget instance (pure `bri-budget` copy; R2: comes up without the broken initContainer) | S | 1 | [] | — |
| C02 | s-stefanov/actual-mcp MCP server on home (wuulf-only, read-only tier = absence of `--enable-write`, API-key credential) | M | 2 | [C01] | data: `ACTUAL_SERVER_URL` resolves against C01's in-cluster Service `home-wuulf-budget`; sequential waves also keep the working-diff review clean under the uncommitted posture |
| C03 | Owner rework (2026-11-26): proxy-remote removal, item rename to the owner's names + real UUIDs, the two ExternalSecret templates + the data PVC moved into `charts/actualbudget/templates/` behind a per-instance gate (wuulf renders, `bri-budget` + `home-actualbudget` render NONE), release-prefixed collision-safe names | M | 3 | [C01, C02] | data + interface: the templates being moved are C02's output; the gate key lands in C01's `wuulf-budget:` block; C03's custom-values task is the 2026-11-24 ruling's close-out leg 1 that unblocks C02's `dev_done_blocked` state |
| C04 | Post-merge owner rulings (2026-11-26/27): the two credential UUIDs moved to the `wuulf-budget:` per-app custom block (dead top-level copies deleted — the corrected mechanism check), the hivetools entry key renamed `actual-budget` → `wuulf-budget`, a wuulf-only PER-RELEASE SSO ExternalSecret (`{{ .Release.Name }}-sso-secret`, gate `sso.perReleaseSecret`, re-pulls the SHARED `actualbudget-sso-secret` item, GENERATED `ACTUAL_OPENID_SERVER_HOSTNAME` in the secret data — the shared service-chart template is NOT deleted, the live pair byte-unchanged), and the validation re-pin (1:1 to the consuming per-app block + dead-config flag + the live-path render AC) | M | 4 | [C01, C02, C03] | data: C04's custom-values move + the hivetools rename + the SSO wiring all sit on the per-app values pipeline and the `charts/actualbudget` template set that C01–C03 landed; the C03 render-AC retirement is meaningless until the per-app placement exists; the suite re-pin is authored before C04 dev |

## Wave order
1. C01
2. C02
3. C03
4. C04 (post-merge; C01–C03 are landed upstream history — plan against `origin/main`)

## Open questions (resolved at the plan-approval pause 2026-11-24; rework fold 2026-11-24; C03 replan 2026-11-26; C04 replan 2026-11-27)
- **OQ1 (Bitwarden item name + shape) — resolved as the plan guessed:** two items,
  `actual-budget-mcp` (LOGIN `password` = a random MCP-side Bearer token, mintable
  today) + `actual-budget-mcp-key` (LOGIN `password` = the wuulf budget-scoped API key,
  mintable only after 26.12.x publishes), one ExternalSecret per item, server entry
  `hivetools.mcp.actual-budget` (the `wekan-mcp` naming precedent). Recorded in plan
  Prerequisites 2.
- **OQ2 (API-key permission scope at minting) — resolved as the plan guessed, with the
  premise changed by the server swap:** the s-stefanov key has **NO read/write axis**
  (a granted budget file = full read+write *within that budget only*, Post Research Q2;
  the only opt-in permission, `bank-sync-global`, is not needed — wuulf has no shared
  bank connections) → mint with the **full documented-workflow scope**. The first
  tier's boundary is the absence of `--enable-write`; the credential caps blast radius
  if the flag flips (the defense-in-depth pairing recorded in C02 AC5; the
  write-tier flip is a values change with no re-mint). The round-1 `MCP_READ_ONLY`
  flag wording was an agigante80 artifact, stripped by R1.
- **No new blocking open questions from the rework.** R2 is resolved by construction
  (the shared chart defines no initContainers — verified 2026-11-24), so the round-1
  "no per-instance route" fallback (a blocking owner question with candidate shapes +
  blast radius) never fires. The remaining C02 unknowns (tag, default port, read-only
  flag, image entrypoint/user, Bearer wiring) are dev-time verification items, each
  with its check to run (C02 Notes) — not blockers.

**Open questions — C03 replan (2026-11-26).** The owner's four instructions are binding
requirements, not re-litigated. The open items:

- **C01's AC3 is a CHANGED requirement (recorded).** Instruction 1 removes the
  `wuulf-budget` proxy-remote leg from C01's grep trio (C01 is already `done`, so this
  is a post-hoc revision of a delivered chunk's criterion, recorded here rather than
  re-opening the chunk). The suite's s2 proxy-remote leg must be re-pinned to an
  **absence** assertion by the Test Writing session, and the plan's `## Commands` trio
  is updated accordingly (see above).
- **OQ3 (item-name → role mapping) — resolved by best guess, impact named.** The owner
  supplied `actualbudget-mcp-key: 29e97ab5-…` and `actualbudget-mcp-bearer: 075f18ca-…`
  without restating which role each item holds. The plan wires them by **name
  semantics**: `actualbudget-mcp-key` = the budget-scoped API key (→
  `ACTUAL_SESSION_TOKEN` — the "key" naming is this plan's own: binding #4 /
  Prerequisite 4 / C02 all call it "the key"; the old `actual-budget-mcp-key` item is
  its direct successor, dash-normalized) and `actualbudget-mcp-bearer` = the MCP-side
  Bearer token (→ `BEARER_TOKEN`; the old `actual-budget-mcp` item, now explicitly
  named). If the owner minted the items with the roles swapped, the fix is a two-line
  `secrets:`/`remoteRef` swap in the values + templates — **no re-mint, no item change** —
  and the failure mode is visible, not silent (the pod 401s at the MCP-side or the
  Actual-side auth on startup; `--test-resources` surfaces it immediately).
- **OQ4 (the shared-credential limitation of the two-instance gate — design note, not
  blocking; SUPERSEDED by C04, 2026-11-27).** Pre-C04 wording: the chart read one
  top-level `bitwardenIds` map fed by the service-wide custom-values injection, so if
  a second instance ever enabled the gate, both instances resolved the **same** UUID
  pair. Post-C04 (the corrected mechanism check): the chart reads the **per-app**
  `bitwardenIds` (delivered by the per-app custom block via the appset `valuesObject`).
  A second instance enabling the `mcp` gate **without its own UUIDs** renders the chart
  sentinel (a visible `SecretSyncedError`) instead of silently resolving wuulf's
  credentials — the hazard dissolves; the release-prefixed names keep the objects
  distinct. The future `bri-budget` MCP ticket (the deferred "MCP entries for
  default/bri" ask) needs its own dedicated item(s) plus its own per-app UUID block
  (the `wuulf-budget:` block shape is the template). C04 is the prerequisite, not the
  solution, for that follow-up: it makes it fail-loud.

**Open questions — C04 replan (2026-11-27).** The owner's four instructions are binding
requirements, not re-litigated. The open items:

- **OQ5 (the rename's client-visible URL change) — owner-accepted, recorded.** The
  hivetools entry key rename `actual-budget` → `wuulf-budget` changes the public path
  `/actual-budget` → `/wuulf-budget` on `mcp.home-lab.spencerslab.com` (plus the
  `MCPServer` / proxy-Service / headless-Service / pod names and the OIDC audience —
  all derived from the key, grounded in the `generic-mcpserver` / `generic-mcp-ingress`
  templates). Existing MCP client configs pointing at
  `https://mcp.home-lab.spencerslab.com/actual-budget/…` must be re-pointed to
  `https://mcp.home-lab.spencerslab.com/wuulf-budget/…` — the owner accepted the
  consequence (binding instruction 2). Multi-instance story: the later `bri` MCP ticket
  adds its **own** entry key + its own UUID block — no name collision (distinct keys;
  release-prefixed object names; the `bri` per-app block gains nothing in C04). The
  `actual-budget-mcp-data` pod-local volume name is key-independent (C03 ruling) and
  unchanged.
- **No other blocking open questions from the C04 replan.** The SSO design (the gate
  key `sso.perReleaseSecret`, the per-release hostname expression from
  `app-template.global.nameOverride` + `domain` — no new value invented, the shared
  service-chart template NOT deleted (live pair byte-unchanged), the
  no-new-Bitwarden-item finding, the `home-actualbudget` / `bri-budget` untouched
  posture) is recorded in DECISIONS.md (2026-11-27) and is not re-litigated. The
  F4 unknown (the `@actual-app/api` exactly-26.10.0 pin vs the 26.12+ budget-scoped
  key) is decided by evidence at the post-merge named follow-up, not pre-empted. The
  dev-time verification items (the per-app delivery render, the SSO gate's
  empty-render state, the post-sync live object set) are each paired with their check
  to run (C04 Notes) — not blockers.

## Risks / assumptions
- **SDK/server version drift** (RESEARCH C1, updated by R1): the upstream MCP image
  bundles its own `@actual-app/api` — a server upgrade (leg 3) can outpace the image's
  SDK, and the ticket's research does not enumerate which SDK version a given image tag
  bundles → dev records the bundled SDK version from the chosen tag's lockfile/
  package.json (a C02 dev-time item). Renovate tracks both pins (the image line and
  the server line); the post-sync canary = `--test-resources` (connection errors
  reported immediately at startup, README) + a `tools/list` through
  `https://mcp.home-lab.spencerslab.com/wuulf-budget/mcp` (the C04-renamed path;
  clients pointing at the old `/actual-budget/…` path must be re-pointed — OQ5) — the
  same standing hazard as every hivetools image (the kubernetes-mcp TOML incident
  precedent).
- **securityContext is a dev-time check, not a conclusion (updated by R1):** the
  round-1 agigante80 finding (root-by-design image + `fsGroup: 65532` workaround) is
  **NOT inherited** by `sstefanov/actual-mcp`. Check to run: the image's
  entrypoint/user (the repo `Dockerfile` + the registry manifest's `config.User` for
  the chosen tag); the podTemplateSpec securityContext is derived from the real user
  and the chosen shape is recorded in DECISIONS.md — never invented.
- **PVC size 5Gi** for the SDK budget cache — assumption (no size guidance anywhere in
  s-stefanov's docs — exhaustive grep; parity with the budget instances' 5Gi data
  PVCs): wuulf-only, one budget, cache = the downloaded `db.sqlite` + metadata.
  Undersized → budget sync fails at runtime (visible); oversized → costs nothing
  (local-path).
- **One shared connection, serialized budget operations** (README "Connection
  lifecycle"): the server keeps one Actual connection for its lifetime; fine for
  wuulf-only single-agent use (binding #5); `SIGINT`/`SIGTERM` drain in-flight work.
- **Sync-fight hazard the C03 gate exists for (the instruction-3 hazard).**
  `charts/actualbudget` is consumed by **more than one deployment** — `bri-budget` +
  `wuulf-budget` via `chart:` entries (verified: the only two `chart: actualbudget`
  consumers in `services/`, 2026-11-26); `home-actualbudget` comes from the umbrella
  `actualbudget:` alias block, which does **not** consume the chart (verified by
  `Chart.yaml` — no `actualbudget` dependency). Templates moved in **unconditionally**
  would render a second copy of the same-named `ExternalSecret` (and PVC) objects into
  the **bri** release: two Applications owning identically-named objects is this repo's
  documented sync-fight hazard, and a `bri`-scoped ExternalSecret pointing at wuulf's
  MCP credentials is simply wrong. C03's per-instance opt-in gate (chart default
  `mcp.enabled: false`; the wuulf block sets `true`; the templates `if` on
  `index .Values "mcp" "enabled"` — the `shared-storage` conditional-template pattern
  with the hivetools/appset `enabled` vocabulary, precedents in the Verified section)
  is the answer, proven by the three-way render AC (wuulf renders the MCP resources;
  **bri-budget renders NONE**; **home-actualbudget renders NONE**) + the collision
  proof (the gate on bri renders `home-bri-budget-mcp-*` — distinct names).
- **Template-move ownership-flip hazard — assessed benign for this move (verified
  2026-11-26).** `values-and-appset.md` documents the cross-Application prune/adopt
  ordering hazard for moves of this kind (a `deletionPolicy: Delete` credential gap,
  orphaned target Secrets). It does not fire here: **none of the C01/C02 objects
  exist live** (all five targeted gets = not found — the branch is unmerged, the
  delivery is branch-only), so the move prunes nothing; the old-name target Secrets
  never materialized in the first place (the sentinel inert shape — the C02 review's
  "visible NotReady → the target Secret is not created" finding), and every object
  (new release-prefixed names) is a pure creation at first post-merge sync. One
  residual, self-healing window: at first sync the mcp pod can start (the Secrets
  resolve the real UUIDs) before `home-wuulf-budget-mcp-data` exists → the pod is
  Pending until the `wuulf-budget` Application syncs the PVC; the next ArgoCD loop
  recovers it. No action needed.
- **The inert premise is over (2026-11-26 owner rework) — a changed requirement,
  recorded.** The two items are minted with real UUIDs (Prerequisites 2 and 4
  satisfied), so the 1:1 sentinel check goes **GREEN** with C03, the suite's designed
  29/2 shape is **no longer the expected outcome** (the re-pinned suite passes in
  full, 0 failures), and a live MCP pod **may now actually start and connect** the
  moment C03 lands (the ExternalSecrets resolve the real UUIDs → the target Secrets
  exist → the pod starts, connecting to wuulf through the budget-scoped key in the
  `ACTUAL_SESSION_TOKEN` slot). The credential-is-the-gate mechanism stands (Post
  Research Q2: a budget-file grant is full read+write *within that budget only*; the
  key has no read/write axis); the first tier's boundary is unchanged — the
  **absence of `--enable-write`** (if the flag flips, the credential caps the blast
  radius — C02 AC5 pairing). The remaining owner legs are Prerequisite 3 (the 26.12.x
  pin move + the attached `@actual-app/api` **exactly-26.10.0** re-check — `v1.15.1`
  bundles the SDK as a pin, the image does not self-heal) and Prerequisite 1 (the
  Keycloak redirect URIs + web origins for the wuulf host).
- **No follow-up cards** (stage unchecked): the deferred asks (MCP entries for
  default/bri; the write-tier flip) ride the final summary comment; the **named future
  follow-up — migrating the two running instances onto per-release secrets once wuulf
  works (owner's choice; the architectural change, because the umbrella is not a chart
  consumer) — is a future ticket, not a card, and is NOT done by C04** (follow-up item
  7).
- **The validation-insufficiency lesson (C04, 2026-11-27 — the rework trigger).** The
  48/0 green suite passed on a **broken** deploy: its validation recipe
  (`helm template -f <extracted top-level custom-values map>`) simulated an injection
  the per-app Application **never receives** (the generator element carries only the
  merged per-app block + `shared-storage` + `subDomain` — the corrected mechanism
  check). **A render which injects values manually is NOT evidence of ArgoCD
  delivery — the post-sync live check is.** C04 retires the top-level-injection recipe
  as an AC, re-points the 1:1 sentinel check at the consuming per-app block (with the
  dead top-level key flag), and adds AC1 — the live-path render (the merged per-app
  block, no manual UUID injection of any kind) — the check that would have caught the
  C03 bug before it shipped.
- **The pre-existing instances' OIDC login stays broken (wuulf-only ruling).** The
  `budget` / `bri-budget` instances consume the shared `actualbudget-sso-secret` object
  whose hostname is the regressed `login.` constant (`9e347b84c`, 2026-08-05, re-saved
  on every start by the forced bootstrap) → their `isValidRedirectUrl` gate still 400s.
  C04's per-release SSO ExternalSecret is **wuulf only** (the `sso.perReleaseSecret`
  chart default stays closed for `bri-budget`; the umbrella is not a chart consumer at
  all); the **shared service-chart template is NOT deleted or modified** and the two
  pre-existing instances are untouched by construction (the C04 render ACs assert the
  bri chart render byte-identical, the home-umbrella render keeps the shared object +
  the empty shared-template `git diff`). Named in the final summary, not fixed here.
- **No new Bitwarden item — stated, not minted.** The per-release SSO ExternalSecret
  re-pulls the same three fields from the **shared, existing** `actualbudget-sso-secret`
  item (one item feeds every instance — the owner's ruling; its UUID is already
  delivered per-app in the `wuulf-budget:` custom block for the chart template and
  top-level for the shared service-chart template). If a per-instance Keycloak client
  is ever wanted (a distinct SSO credential per instance), that is a **new owner
  prerequisite for a future ticket** — a genuinely per-instance value requiring a new
  Bitwarden item is never invented by an agent.
- **The shared-secret mutation mechanism (recorded, not triggered by C04).** If a
  credential `ExternalSecret`'s `template.data` **drops a key**, the derived Secret's
  key is removed or left stale **depending on the ESO controller's policy/version**
  (an unverified version-specific behavior — do not assume). C04 **does not touch the
  shared template at all** (render leg iii: `git diff` empty, object still produced),
  so this mechanism **never materializes in C04** — the mitigation is the design itself
  (add the per-release template, keep the shared one; the two live instances'
  `envFrom` targets keep being produced). Dev-time verification item (exact check):
  `kubectl get externalsecret actualbudget-sso-secret -n default -o yaml` (the deployed
  ESO's version + the `deletionPolicy`/template-update semantics of that version, via
  the ESO release notes) — run BEFORE any future change that WOULD drop a key from the
  shared template (the named migration follow-up), and a read-only before/after data-key
  diff of the derived `Secret` after the C04 sync (expect: the shared Secret's data
  keys IDENTICAL — C04 changes nothing about it).
- **The wuulf app pod's transient envFrom flip (first post-merge sync — expected,
  self-healing).** At first sync the wuulf app's `envFrom` flips from the shared name
  (`actualbudget-sso-secret`) to the release-named `home-wuulf-budget-sso-secret`; if
  the chart's Application syncs the Deployment before the new ES has produced its
  derived Secret, the pod briefly shows `CreateContainerConfigError: secret
  "home-wuulf-budget-sso-secret" not found` until the ES syncs (ES creates the target
  Secret on first sync; `refreshInterval: 1h` governs updates only). The next ArgoCD/ESO
  loop recovers it — the same self-healing window class as the C03 ownership-flip note.
  The shared object still exists throughout (other consumers undisturbed), so the worst
  case is a transient wuulf-app restart, not a cross-instance outage.
- **The rename's old-object prune (first post-merge sync).** The ToolHive operator
  prunes the old-named objects (`mcp-actual-budget*` MCPServer/StatefulSet/Service/pod)
  and creates the `mcp-wuulf-budget*` set. Low-risk: the old pod **never ran** (zero
  restarts — `CreateContainerConfigError`), so the prune loses nothing; the
  release-prefixed credential ES/PVC are key-independent and untouched. Confirmed by
  the post-sync live check (the operator-derived object set), not by a render.

## Post-merge verification follow-ups (the named follow-up — owner/human-driven after
the C04 PR lands on `main`; NOT a chunk task; `readonly-*` inspection only)

1. **Sync + ExternalSecret flip:** ArgoCD syncs the `wuulf-budget` / `home-charts-appset`
   / `hivetools` Applications → the three per-app ExternalSecrets
   (`home-wuulf-budget-mcp-key` / `-mcp-bearer` / `-sso-secret`) flip to
   `Ready: True / SecretSynced` (currently `SecretSyncedError` with the literal
   sentinel `remoteRef.key` — the flip itself is the delivery proof that the C03
   render could not give).
2. **The MCP pod starts:** `mcp-wuulf-budget-0` starts (the prune of the old-named
   `mcp-actual-budget-0` + the operator-derived object set — StatefulSet/pod, label
   `toolhive-name=mcp-wuulf-budget`, the `-headless` Service — is confirmed live, not
   by render).
3. **F4 settled by EVIDENCE, not pre-empted:** read the MCP container's **first logs** —
   if the pod 401s/404s at key-route auth, the `@actual-app/api` exactly-26.10.0 pin
   vs the 26.12+ budget-scoped key is a real failure → merge the 26.12.x pin move via
   Renovate + the attached SDK re-check (Prerequisite 3, owner-owned); if it
   authenticates, F4 is not needed. Do **not** pre-emptively merge the pin move on
   speculation — the log line is the evidence.
4. **The live pair is undisturbed (the shared secret is intact):** the shared
   `actualbudget-sso-secret` Secret is **still `Ready: True / SecretSynced`** with
   **data keys IDENTICAL** pre/post sync (C04 changes nothing about it — the
   read-only before/after data-key diff; the two live instances' pods show NO
   `CreateContainerConfigError` and keep their OIDC env — the `login.` hostname
   persists for them by the wuulf-only ruling), and the wuulf app pod's `env` shows
   `ACTUAL_OPENID_SERVER_HOSTNAME = https://wuulf-budget.spencerslab.com` (the
   generated value landed — the release-named Secret's data, not the shared object's).
5. **The SSO login flow completes end-to-end (wuulf):** `https://wuulf-budget.
   spencerslab.com` → SSO login → the `isValidRedirectUrl` gate passes on the app host
   (the per-release GENERATED `ACTUAL_OPENID_SERVER_HOSTNAME` in wuulf's own
   `home-wuulf-budget-sso-secret`) → the registered Keycloak redirect
   (`https://wuulf-budget.spencerslab.com/account/login`) is accepted → the callback
   routes to `home-wuulf-budget` (Keycloak side already landed — nothing to change
   there).
6. **Named in the final summary (not fixed here):** the `budget` / `bri-budget`
   instances' OIDC login stays broken (the shared `login.` hostname — wuulf-only
   ruling); the deferred asks (MCP entries for default/bri; the write-tier flip) ride
   the final summary comment, no follow-up cards.
7. **Named future follow-up (owner's choice, NOT this ticket): migrating the two
   running instances onto per-release secrets** — once wuulf works: delete the shared
   `services/home/prod/templates/secret-actualbudget-sso.yaml` (the `home` Application
   stops producing it — the consumers' `envFrom` names must be re-pointed in the SAME
   change or the pods hard-fail, the documented prune consequence), re-point
   `bri-budget` via the chart-default `envFrom` (or its per-app block), and give
   `home-actualbudget` (the umbrella — NOT a chart consumer) its own per-release
   mechanism. An architectural change — a future ticket, owner-rulled.
