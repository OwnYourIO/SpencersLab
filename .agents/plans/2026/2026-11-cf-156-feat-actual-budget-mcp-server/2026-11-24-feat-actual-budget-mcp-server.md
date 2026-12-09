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
correction). **C05/C06 (the 2026-12-06 resume owner scope ruling, binding):** the
delivery becomes TWO privilege tiers. C05 adds `hivetools.mcp.wuulf-budget-admin` to
the home service values — a clone of the `wuulf-budget` readonly entry with exactly
these deltas: args gain `--enable-write`; env gains `ACTUAL_SYNC_TTL_MS: "0"`
(read-after-write across the tier pair; the 60 s default stands on readonly); `/data`
becomes an `emptyDir` instead of the `home-wuulf-budget-mcp-data` PVC claim (the chart
names its MCP PVC per release, so a second PVC would need a chart + sentinel change
for what is a disposable client cache — durable state is the server-side CRDT log;
DECISIONS 2026-12-06); the SAME two `secrets:` triples are kept on both entries —
that IS the shared-bearer design (one bearer across the tiers, homeassistant
precedent; the tier boundary is `--enable-write`, not the token; no new Bitwarden
item). C06 registers BOTH tiers as OpenChamber clients in the **PROJECT** config
`.opencode/opencode.jsonc` (owner ruling 2026-12-07, verbatim in DECISIONS 2026-12-07:
"this needs to go in the project opencode config, not machine" — the machine-local
`~/.config/opencode/opencode.json` is NOT touched; budget MCP access exists only for
sessions in this project, by the owner's choice; C06 is fully repo-side, committed and
reviewed like any other change) with entries `readonly-home-wuulf-budget` /
`admin-home-wuulf-budget` (`type remote`, `oauth: false` REQUIRED — the server 404s the
OIDC discovery — bearer via `{file:~/.config/opencode/secrets/mcp-wuulf-budget-bearer}`,
a missing interpolation source silently becoming an empty string = a permanent 401,
hence a checked file over `{env:}`; the `{file:}` indirection survives the move — the
absolute `~`-path resolves identically from project config — while the secret FILE
stays OUTSIDE the repo, dropped by the owner: Prerequisite 7; zero raw token bytes in
git is an AC). Plus the repo records legs: the `.opencode/opencode.jsonc` scope
description in `.rulesync/rules/overview.md` (it currently says "dev-cluster MCP
servers") + the fleet-table row + `rulesync generate`; executed by an
`agent-dev-local` session entirely inside the worktree and the bearer token NEVER
transits chat. Ship-now ruling (OQ-B): C05/C06
land ungated by the credential fix. Pin freeze (binding): the Actual server stays
`26.10.0@sha256:24645e97` and the MCP image stays `v1.15.1` until the OQ-F research
verdict lands. F4 is RESOLVED, inverted — the live server is 26.10.0 and the image
pins `@actual-app/api` EXACTLY 26.10.0 (they match today); the real blocker is the
EMPTY credential (Prerequisite 5), not the version pair. **C07 (the 2026-12-07 wave-6
owner ruling, binding):** the per-client bearer chain is RETIRED — *"That's not how
this is supposed to work. Credentials go in the MCP server"*. Both clients connect
credential-free like every other ToolHive server; the only credential left is
server-side (Bitwarden → ExternalSecret → `ACTUAL_SESSION_TOKEN` env), matching the
platform pattern. Both hivetools entries drop `--enable-bearer` (readonly
`["--sse"]`, admin `["--sse","--enable-write"]`) and carry exactly ONE secret (the
identical key triple); the whole bearer plumbing is DELETED (template + chart
sentinel + per-app UUID — the C04 dead-config lesson), the project-config entries
reduce to the sibling shape (no `oauth`, no `headers`), and the records are
de-bearer'd. The tier boundary remains `--enable-write`; the data boundary remains
the budget-scoped key (P5); future sign-in is platform Keycloak OIDC (the `# oidc:`
markers are the re-enable grep). Security posture change (owner-owned, recorded in
Risks): the admin endpoint becomes unauthenticated at the MCP layer — same as every
other server on the platform. P7 is RETIRED.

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
- **A second chart-managed PVC for the admin tier (C05)** — the admin `/data` is an
  `emptyDir`: the chart names its MCP PVC per release, so a second PVC means a
  `charts/actualbudget` template + a fourth sentinel + a custom-values mirror — a
  chart/sentinel change for a disposable client cache (the CRDT log server-side is the
  durable state; DECISIONS 2026-12-06). `charts/` and `custom-values/` stay untouched
  by C05 (chart `bitwardenIds` stays exactly the three sentinels; s6 must not grow).
- **Any pin move (C05/C06)** — the 2026-12-06 pin freeze: Actual server
  `26.10.0@sha256:24645e97` + MCP image `v1.15.1` stand until the OQ-F research verdict
  (26.12.0 published 2026-12-01 is the key-minting enabler but no agent bumps
  speculatively; Prerequisite 3's Renovate route is unchanged).
- **Retiring the live duplicate `mcp-actual-budget` from git (C05)** — there is
  nothing left to remove (C04's rename already dropped the key); the duplicate is a
  never-pruned LIVE object and its retirement is the owner's prune-enabled ArgoCD
  sync (Prerequisite 6). C05 does not touch it from git beyond what already prunes.
- **The admin tier on proxy-remote** — same 2026-11-26 ruling as readonly: local-only;
  `services/proxy-*/` untouched.
- **OQ-C (does the ToolHive proxy forward a client `Authorization` header?)** — settled
  by one authenticated call after the credentials land (the named follow-up), not by
  a chunk; if the header is stripped the answer is OIDC, not a different token.
- **The `references/mcp-servers.md:80` ingress-port doc bug** (says `<mcpPort>`, the
  proxy Service port is 8080) — recorded, a separate skill fix, out of this ticket.
- **Enabling Keycloak OIDC on the budget servers (C07)** — the ruling names platform
  OIDC as the FUTURE sign-in route; C07 only de-bearer's and comments the re-enable
  path (the `# oidc:` markers). No OIDC config, no chart `oidc:` block, no Keycloak
  mutation happens in this wave.
- **Touching the Bitwarden vault (C07)** — the bearer item (075f18ca) becomes
  unreferenced; archiving it is the owner's act alone. Agents never touch the vault.
- **Per-client auth of any kind on the budget MCP (C07)** — no `{file:}`/`{env:}`
  credential, no `headers`, no `oauth` key: credential-free like the platform fleet
  (owner ruling; the earlier C06 client-auth design is superseded, history kept).
  **(SUPERSEDED in wording by C08, 2026-12-09: the ruling's substance stands — no
  client credential, no headers — but the correct credential-free client form is
  `oauth: false` PRESENT + `headers` ABSENT, NOT the absence of the `oauth` key:
  OpenCode v2.4.5 arms OAuth by default on remote servers unless `oauth` is `false`
  (DECISIONS 2026-12-09, EXPLORE §C08, `chunks/C08.md`).)**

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
4. **API-key minting — re-opened 2026-12-06 as P5 below (the item mint stands; the key
   paste does not).** Satisfied 2026-11-26 per the owner's rework instruction: the
   LOGIN item `actualbudget-mcp-key` (UUID `29e97ab5-db7f-4214-affd-b50e0032788d`)
   exists and the ExternalSecret path resolves. Scope per OQ2 (answered as the plan
   guessed) stands: the **full documented-workflow scope** — one grant to the wuulf
   budget file = reads + every in-file write; the key has **NO read/write axis**
   (Post Research Q2), so no scope change is needed when the write tier is flipped
   later. **2026-12-06 scout evidence:** the item's `password` field is EMPTY — the
   live container logs `ACTUAL_SERVER_URL is set but neither ACTUAL_PASSWORD nor
   ACTUAL_SESSION_TOKEN is` and zero tool calls have ever reached Actual on either
   tier. The credential leg is open again as Prerequisite 5.
5. **P5 (owner) — mint the Actual credential and paste it into Bitwarden item
   `29e97ab5` (`actualbudget-mcp-key`) `password` field.** The scout proved the field
   is EMPTY: nothing authenticates today on either tier. Verify after the paste with a
   `X-ACTUAL-TOKEN` request against `/account/validate`. Blocks any authenticated use
   (and the C06 `tools/list` smoke), does NOT block C05/C06 landing (the 2026-12-06
   ship-now ruling: values-only, harms nothing, and the post-credential smoke needs
   the admin tier already deployed). Note: minting a true budget-scoped **API key**
   needs a 26.12.x server (the pin freeze + OQ-F gate Prerequisite 3's move); the
   mint route is the owner's decision.
6. **P6 (owner) — prune-enabled sync of `Application/home-hivetools` to retire the
   live duplicate `mcp-actual-budget`** (the pre-rename server still runs: Ready, same
   two Secrets, SAME `claimName: home-wuulf-budget-mcp-data` as the running pod — two
   writers on one RWO sync cache is the UNSAFE torn-state class; it is harmless only
   because neither pod has ever connected). It survives because the Application has
   no automated syncPolicy and was never synced with prune (the old MCPServer + an
   Ingress path sit OutOfSync). Order: P6 before P5 — the moment real credentials
   exist, any restart of the duplicate pod makes it a live second writer. The sync
   also deploys the C05 admin server and restores the ingress path set. Never an
   agent act (ArgoCD mutations are owner-owned here).
7. **P7 — RETIRED by the 2026-12-07 wave-6 ruling (history kept).** ~~(owner) Drop the
   bearer token file the project config references (placement per the 2026-12-07
   ruling: the committed `.opencode/opencode.jsonc` entries point at
   `{file:~/.config/opencode/secrets/mcp-wuulf-budget-bearer}`).** The owner
   creates/updates that file themselves (dir 700, file mode 600, OUTSIDE the repo —
   a committed token would violate the secrets hard rule), pasting the value from
   Bitwarden item `actualbudget-mcp-bearer` (075f18ca); the value NEVER transits
   chat and no agent asks for, creates with content, or reads it back. Hazard to
   expect: a missing source silently interpolates an EMPTY string = a permanent 401
   with no config error. Gates only the authenticated smoke (follow-up 9), not C06
   landing or the registration ACs.~~ **Wave-6 ruling supersedes it entirely: clients
   carry NO credential, so no token file is needed by anything. C07 deletes the whole
   bearer chain and the project-config entries lose the `{file:}` reference. OWNER
   NOTICE (STATE `resume_2026_12_07_wave6`): the BEARER Bitwarden item (`075f18ca`)
   becomes UNREFERENCED — archiving it is the owner's act; agents never touch the
   vault.**
8. **VERIFIED-LIVE (2026-12-09, EXPLORE §C08 §B; owner synced `home-hivetools`
   18:21:35Z + `home-wuulf-budget` 18:21:41Z + `home` umbrella to `571a83a8` = the
   PR #175 merge):** C05/C06/C07 are LIVE — `mcp-wuulf-budget` runs args `["--sse"]`
   with 1 secret, `mcp-wuulf-budget-admin` exists with `["--sse","--enable-write"]`
   (21 s Ready, no bearer-era 5-minute stall — confirmed bearer artifact); both
   public endpoints answer **HTTP 400 on GET** and **200 + `mcp-session-id` on an
   anonymous `initialize`**, ZERO 401s / no `www-authenticate` — the credential-free
   posture proven end to end (the DCR-404/Sign-in-badge symptom was the merge→sync
   401 window meeting the client's ARMED OAuth; the client-shape half is C08).**
   **P6 STILL OUTSTANDING:** the 18:21 syncs were **not prune-enabled** — the stale
   `mcp-actual-budget` STILL exists (old bearer-era spec) and STILL dual-mounts
   `home-wuulf-budget-mcp-data` alongside the live pod (two-writers-on-one-cache
   class, harmless only while neither authenticates data ops), and the deleted
   bearer ExternalSecret STILL refreshes hourly; both Applications sit OutOfSync on
   exactly those one object each. Both clear only via **PRUNE-enabled syncs of
   `home-hivetools` + `home-wuulf-budget`**. **P6 remains BEFORE P5** (the ordering
   law from Prerequisites 5/6 stands). Home-cluster ArgoCD Applications live in
   namespace `default`, not `argocd` (EXPLORE §D).

**Pin freeze (2026-12-06, binding for C05/C06, restated):** the Actual server stays
`26.10.0@sha256:24645e97` and the MCP image stays `sstefanov/actual-mcp:v1.15.1` (the
image pins `@actual-app/api` EXACTLY 26.10.0 — a match with today's server, no
self-heal either way). 26.12.0 published 2026-12-01 is the key-minting enabler, but
any server move waits for the agent-research OQ-F verdict (26.10-exact SDK against a
26.12 server beyond the key route; any newer s-stefanov release carrying a 26.12 SDK).
No agent bumps either pin speculatively. The move's SCOPE choice (fleet-wide pin bump
vs a wuulf-only pin) is **OQ-F-6 — open owner leg** (STATE `approval_2026_12_07.still_open`);
it blocks nothing in C05/C06 and is decided when the OQ-F research verdict lands.
**OQ-F VERDICT LANDED 2026-12-06 — DISCHARGED (STATE `research_2026_12_06_oqf`,
DECISIONS 2026-12-06 "OQ-F lands", RESEARCH §5): the 26.10-exact-SDK vs 26.12-server
pairing is upstream-SUPPORTED and no image will ever carry a 26.12 SDK (v1.15.1 is
newest — waiting is moot and the freeze's as-written release condition is
unattainable), so the release condition is now the STAGED PROOF — throwaway 26.12
server + IMPORTED COPY of the wuulf budget, pinned v1.15.1 image through the RESEARCH
§5 battery T1–T9 (pre-merge proof = T1–T6) — before merging the pin, owner sequence
P6 → staged proof (T1–T6) → pin merge (scope = open owner ruling OQ-F-6) → P5 →
canary (§5's T8/T9; §5's T7 is exactly this P6-first ordering rule); no agent bumps
any pin.**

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
  **(C07-conformed: wave-6 retires `--enable-bearer` — the live render expectations are
  now args exactly `["--sse"]` readonly / `["--sse","--enable-write"]` admin, `secrets:`
  one key-triple per entry; run the C07 validation block below.)**
- **C05 render proof** (same /tmp hivetools copy + block extraction, the post-C05
  values): `MCPServer mcp-wuulf-budget-admin` renders with the three args incl.
  `--enable-write`, env incl. `ACTUAL_SYNC_TTL_MS: "0"` and byte-equal
  `ACTUAL_SERVER_URL` / `ACTUAL_DATA_DIR`, `secrets:` identical to the readonly
  entry's two triples **(C07-conformed: the wave-6 render shows TWO admin args,
  `--enable-bearer` gone, and ONE identical key-triple per entry — C07 validation
  block)**, pod volumes incl. the `emptyDir` named `mcp-data` at
  `/data` and NO `persistentVolumeClaim` in the admin doc; the shared Ingress carries
  `path: /wuulf-budget-admin` (Prefix) → `mcp-mcp-wuulf-budget-admin-proxy` port
  **8080** (NOT 3000 — the proxy Service port is 8080 for every server; the
  scout-verified live fact, `references/mcp-servers.md:80` is wrong and is a separate
  skill fix); **`MCPServer mcp-wuulf-budget` renders BYTE-IDENTICAL to the pre-C05
  render** (baseline built with `git archive HEAD` into a scratch dir — the readonly
  entry's only C05 change is the comment-only `# oidc:` marker, and YAML values
  comments do not render); envFrom/unrelated entries unchanged; 0 `OVERRIDE_*` in
  both budget documents; `helm lint charts/hivetools` + the home umbrella lint pass.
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
  `075f18ca-a137-415a-9296-b50e0033589c` + `BEARER_TOKEN` + `deletionPolicy: Delete`
  **(SUPERSEDED by C07 — the bearer ES/template/sentinel/UUID are deleted; the
  post-C07 live-path render asserts exactly TWO ExternalSecrets, `-mcp-key` +
  `-sso-secret`, per the C07 validation block)**;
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
  `helm template home-bri-budget <copy> --set mcp.enabled=true --set sso.perReleaseSecret=true --set app-template.global.nameOverride=bri-budget --set bitwardenIds.actualbudget-mcp-key=test-uuid-1 --set bitwardenIds.actualbudget-sso-secret=test-uuid-3`
  → the MCP + per-release SSO objects render as `home-bri-budget-mcp-key` /
  `home-bri-budget-mcp-data` / `home-bri-budget-sso-secret`
  — **no object name shared** with the wuulf release's `home-wuulf-budget-mcp-*` /
  `home-wuulf-budget-sso-secret` (release-prefixed names: a second instance enabling a
  gate cannot sync-fight the first).
  **(C07-conformed: the `--set bitwardenIds.actualbudget-mcp-bearer=test-uuid-2` flag
  and the `home-bri-budget-mcp-bearer` expected-object were dropped when C07 deleted
  the bearer sentinel — the collision proof over the two surviving keys renders 0
  shared names, re-verified by the C07 dev.)**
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
  — count-based; a fourth unmirrored sentinel fails) **(C07-conformed: TWO sentinels —
  `actualbudget-mcp-key` / `actualbudget-sso-secret`; the bearer sentinel is deleted
  with its template, a third sentinel fails)** has a real-UUID (not a sentinel)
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
  (a named follow-up — see Post-merge verification follow-ups), not pre-empted.
  **C05 re-pin (a FRESH Test Writing session before C05 dev):** s5 factors the
  per-entry checks over BOTH keys (`wuulf-budget` + `wuulf-budget-admin`) and the
  `--enable-write` assertion flips to **per-entry polarity** — absent on readonly /
  present on admin (the pre-C05 global-absence leg fails any admin entry by
  construction); a same-tag leg asserts the two entries' images byte-equal (image
  checked by FORMAT only, never a tag literal — the 0.4.2 lesson); the admin entry
  asserts `emptyDir` + no PVC claim; the mcpmap key-set leg pins both keys present
  and `actual-budget` absent; s7 extends to the admin key; **s6 must NOT grow** (no
  new chart sentinel — the chart `bitwardenIds` stays exactly the three); the bri /
  umbrella byte-parity legs stay untouched. Expected shape: 65 baseline + the new
  legs, hermetic throughout; a C06-scoped project-config section (the same test
  session authors both wave-5 deltas) is designed-RED at C05 review — its entries
  land with C06 dev, C02-precedent verdict-scope wording, never a weakened check —
  so the full 0-fail state arrives only after C06 lands. Post-C05 the read-only
  boundary is **per-entry**: the
  readonly entry's absence of `--enable-write` is still the first tier; the admin
  entry's presence of the flag is the deliberate second tier (owner ruling
  2026-12-06). F4 is **RESOLVED 2026-12-06, inverted** — live server 26.10.0, image
  SDK pin exactly 26.10.0: they match; the blocker was the empty credential
  (Prerequisite 5), not the version pair (DECISIONS 2026-12-06; follow-ups item 3).
- Container-build leg: **not applicable** — there is no `docker build` in this plan (the
  upstream GHCR image is used; the custom-container branch is closed), so the
  `docker build => no-daemon, CI-deferred` gate shape never fires.
- **C06 validation (repo-side — the project config is a REVIEWED ARTIFACT; owner
  ruling 2026-12-07):** `.opencode/opencode.jsonc` parses via a comment-stripping
  read (JSONC — bare `json.load` raises); `mcp.servers` keys = pre-C06 + exactly
  `readonly-home-wuulf-budget` + `admin-home-wuulf-budget`, each `type: "remote"`,
  urls `https://mcp.home-lab.spencerslab.com/wuulf-budget{,-admin}/mcp`, **`oauth:
  false` REQUIRED**, `headers.Authorization` exactly the TEMPLATE
  `Bearer {file:~/.config/opencode/secrets/mcp-wuulf-budget-bearer}` (never an
  expanded value), `disabled: false`, timeout block matching the existing entries;
  **zero raw token bytes anywhere in git** (`git grep` leg over the tracked tree +
  the staged diff — the `{file:}` template is the only bearer text); the dev-cluster
  entries + provider/permissions/skills keys byte-untouched; the two new names are
  absent from the machine-global config (unchanged by ruling — grep of the project
  file alone suffices for the repo, the global file is not this chunk's). The suite's
  C06-scoped section pins the same shape hermetically (designed-red until C06
  lands). **Records leg:** `.rulesync/rules/overview.md` gains the widened
  `.opencode/opencode.jsonc` scope description + the fleet-table row, `rulesync
  generate` regenerates AGENTS.md (never hand-edited), `rulesync generate --check`
  clean, repo diff limited to `.opencode/opencode.jsonc` +
  `.rulesync/rules/overview.md` + `AGENTS.md`, `npx aislop ci --changes` green.
  The authenticated `tools/list` smoke through the public URL waits for P5 + the
  owner's bearer-file drop (Prerequisite 7) + the C05/C06 syncs — registration AC is
  parse + shape + catalog presence, and that first call doubles as the OQ-C
  header-forwarding probe.
- **C07 validation (the bearer-chain retirement, wave 6):** greps —
  `grep -rn -- '--enable-bearer' services/ charts/ custom-values/`,
  `grep -rn 'mcp-bearer\|BEARER_TOKEN\|075f18ca-a137-415a-9296-b50e0033589c' services/ charts/ custom-values/`
  and `grep -rni bearer .opencode/opencode.jsonc .rulesync/rules/overview.md AGENTS.md`
  all return NOTHING; `grep -rn aislop-ignore charts/ services/` still returns
  EXACTLY ONE hit (the sso-release template — the directive count stays 1: the
  deleted bearer template never carried one, which corrects the launch brief's 1→0
  note — evidence stands recorded in chunks/C07.md). Config parse —
  `.opencode/opencode.jsonc` via the string-aware strip: both budget entries carry
  exactly the sibling key-set `{type,url,disabled,timeout}`, no `oauth`, no
  `headers`, the six dev-cluster entries parse-equal to the pre-C07 baseline.
  Renders — hivetools: readonly args exactly `["--sse"]`, admin exactly
  `["--sse","--enable-write"]`, one secrets entry each (identical key triples),
  ingress 8 paths incl. `/wuulf-budget-admin → mcp-mcp-wuulf-budget-admin-proxy:8080`
  unchanged, `helm lint` clean on hivetools/actualbudget/umbrella; wuulf live-path
  chart render: exactly the TWO ExternalSecrets (`home-wuulf-budget-mcp-key`,
  `home-wuulf-budget-sso-secret`) + PVC, the bearer ES gone, 0 `OVERRIDE_*`; bri
  all-gates-closed md5 `109d542ef8757a867e180f5721a8484f` parity holds (the deleted
  template rendered nothing for bri); umbrella object-set unchanged. Records —
  `npx rulesync@37.0.0 generate --check` exit 0 (CI-pinned version; @latest lies per
  the 2026-12-07 review note); suite 0-fail (C07 is last — no designed-reds remain
  after it); `npx aislop@0.20.0 ci --changes` exit 0. The smoke from here needs NO
  client token (endpoint unauthenticated by ruling — OQ-C retired): `tools/list` at
  `https://mcp.home-lab.spencerslab.com/wuulf-budget{,-admin}/mcp` after the owner
  syncs; data ops still wait for P5.
- **C08 validation (the `oauth:false` restoration, wave 7 — WORDING AMENDMENT to the
  C07 shape above: the C07 sentence "both budget entries carry exactly the sibling
  key-set {type,url,disabled,timeout}, no `oauth`" is superseded — omitting the key
  ARMS OAuth on OpenCode v2.4.5; the credential-free form is `oauth: false` + no
  headers; mechanism + live proof in EXPLORE §C08 and DECISIONS 2026-12-09):**
  `.opencode/opencode.jsonc` via the string-aware strip — BOTH budget entries carry
  key-set exactly `{disabled,timeout,type,url,oauth}` with `oauth === false` REQUIRED
  and `headers` ABSENT (two separate suite assertions, tests ~:1186–1198); the raw
  quoted-key scan now expects `"oauth":` count == 2 and `"headers":` count == 0
  (tests ~:1321–1328); the six dev-cluster entries parse-equal to the pre-C08
  baseline (owner REJECTED fleet-wide `oauth:false`); comment block states the
  OAuth-default-armed fact + sticky needs_auth + `/mcps` reconnect relief, with zero
  "bearer" occurrences in the file; records leg — fleet row/intro wording fixed where
  it implied "no oauth key", `npx rulesync@37.0.0 generate --check` exit 0, AGENTS.md
  character-identical to source hunks; suite 0-fail (last chunk — nothing stays
  designed-red); `npx aislop@0.20.0 ci --changes` exit 0, `aislop-ignore` count still
  exactly 1; `charts/`, `custom-values/`, `services/` diffs EMPTY (no cluster
  surface).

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
- C05: `helm-chart-creation` (`references/mcp-servers.md` — the ToolHive entry shape,
  BUT its line 80 ingress-port claim is wrong: the proxy Service port is 8080 for
  every server, verified live 2026-12-06; the MCPServer/path/proxy-Service name
  derivation from the map key), `gitops-workflows` (the prune-sync consequence is
  owner-owned, P6), `helm-bjw-s-chart` (the hivetools pass-through `podTemplateSpec`
  PodSpec — the emptyDir rides it unchanged)
- C06: `opencode` (the V2 remote-MCP client surface: `type remote`, `oauth: false`,
  `headers`, `{file:}`/`{env:}` interpolation, project-vs-global replacement — the
  latter why the machine-local alternative was even discussable; the entries now
  live IN the project config per the 2026-12-07 ruling),
  `rulesync` (the `.rulesync/rules/` → `AGENTS.md` generate + `--check` flow —
  generated surfaces are never hand-edited; C06 edits BOTH the fleet-table row and
  the `.opencode/opencode.jsonc` scope description in the rules source)
- C07: `helm-chart-creation` (`references/mcp-servers.md` + `references/storage-and-secrets.md`
  — deleting an ExternalSecret template/sentinel/UUID trio cleanly: the same-change
  reference removal + `deletionPolicy: Delete` prune semantics; the hivetools args
  shape), `gitops-workflows` (cross-Application sync ordering — the transient
  prune window is owner-sync-visible, not render-visible), `opencode` (the sibling
  remote-entry shape the budget clients reduce to), `rulesync` (pinned 37.0.0
  generate + `--check`, the @latest trap)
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
| C05 | Admin privilege tier (2026-12-06 owner resume ruling): `hivetools.mcp.wuulf-budget-admin` — clone of the readonly entry + `--enable-write` + `ACTUAL_SYNC_TTL_MS: "0"` + `emptyDir /data` (no second PVC — no chart/sentinel change) + the identical shared-bearer `secrets:` triples + the `# oidc:` markers; suite re-pin (per-entry polarity, same-tag leg, admin polarity legs; s6 does NOT grow); one coordinator commit | M | 5 | [C01, C02, C03, C04] | data + interface: the admin entry clones the C02/C04 readonly entry byte-for-byte except the four deltas (its secrets triples and the 65-check suite baseline are that entry's reviewed shape); the suite re-pin must pin both keys against the C04-renamed map; the suite is authored before dev (card's Test Writing stage) |
| C06 | OpenChamber client registration for BOTH tiers in the **PROJECT** config `.opencode/opencode.jsonc` (owner ruling 2026-12-07 — machine-local fleet NOT touched): `readonly-home-wuulf-budget` / `admin-home-wuulf-budget`, `type remote`, `oauth: false`, `{file:}` bearer template (zero token bytes in git; the secret file stays outside the repo, dropped by the owner — Prerequisite 7) + the `.rulesync/rules/overview.md` description-widening + fleet-table row + `rulesync generate` (AGENTS.md same commit). Fully repo-side; executed by `agent-dev-local` inside the worktree | M | 5 | [C01, C02, C03, C04] | interface: the registered names/URLs must match C04's rename (`/wuulf-budget`) and C05's new key (`/wuulf-budget-admin`) and the fleet row documents both; the entries' validation is config-parse + shape + catalog presence, so C06 does not wait for C05's deploy — only the authenticated `tools/list` smoke does (P5 + Prerequisite 7 gated). C05 and C06 are otherwise mutually independent (disjoint files, different executors) and may run in parallel; the one test session authors both wave-5 suite deltas, so the C06-scoped section is designed-red during C05 review (C02 precedent) |
| C07 | Credential-free clients (2026-12-07 wave-6 owner ruling): both hivetools entries lose `--enable-bearer` (readonly `["--sse"]`, admin `["--sse","--enable-write"]`) + drop to exactly ONE secret (the key triple); the bearer plumbing DELETED (chart template + sentinel + per-app UUID — C04 dead-config lesson, same-sync prune safe); project-config entries reduce to the sibling shape (no `oauth`/`headers`, comment rewritten); the four `bearer'd` places in overview.md + fleet row de-bearer'd via pinned rulesync; suite bearer legs inverted (args polarity, exactly-1-secret, s6 sentinel 3→2, s8 sibling-shape, bearer sweep zero); one coordinator commit | M | 6 | [C01, C02, C03, C04, C05, C06] | data + interface: C07 deletes precisely what C02/C03 wired (bearer ES trio) and rewrites precisely what C05/C06 committed (args/secrets lists, the two project-config entries, the records row) — every touched byte is an artifact of the done chunks, and the suite inverts legs the earlier waves pinned green |
| C08 | `oauth:false` restoration — the C07 WORDING AMENDMENT (owner-approved 2026-12-09; STATE `approval_2026_12_09_wave7`, mechanism in DECISIONS 2026-12-09 + EXPLORE §C08): add `"oauth": false` to both budget client entries (key-set `{type,url,oauth,disabled,timeout}`, headers STAY absent — the credential-free substance of C07 untouched; OpenCode v2.4.5 arms OAuth by default on remote servers, omitting the key was the defect behind the sticky needs_auth/DCR-404 badge); comment block records the fact + stickiness + `/mcps` relief; two over-tight s8 legs re-pinned (~:1186–1198 to `oauth===false` REQUIRED **and** `headers` ABSENT as separate assertions; ~:1321–1328 raw scan to oauth-count==2 + headers-count==0); fleet row + intro wording where it implies "no oauth key"; fleet-wide `oauth:false` on the six working siblings REJECTED by owner. One coordinator commit | S | 7 | [C01, C02, C03, C04, C05, C06, C07] | interface: C08 amends precisely C07's project-config shape and the two s8 legs C07 inverted — the over-tight key-set equality encoded C07's word-level mistake and would green-light its regression; nothing else in the six done chunks moves |

## Wave order
1. C01
2. C02
3. C03
4. C04 (post-merge; C01–C03 are landed upstream history — plan against `origin/main`)
5. C05 ∥ C06 (the 2026-12-06 resume + the 2026-12-07 placement ruling — the
   two-tier extension, fully repo-side; C01–C04 are landed upstream history, plan
   against `origin/main`; the two chunks are independent — disjoint files, different
   executors — and one FRESH Test Writing session authors both wave-5 suite deltas
   before C05 dev, so the C06-scoped section reads designed-red during C05 review
   (C02 precedent) and green only after C06 lands; the authenticated smoke and the
   admin route's live existence wait for the owner legs P5/P6/P7 + the syncs)
6. C07 (the 2026-12-07 wave-6 ruling — bearer-chain retirement, one M chunk on the
   six done chunks' artifacts; after C07 the endpoint is credential-free so the P7
   gate is GONE from the smoke path — the owner sequence collapses to P6 → syncs →
   unauthenticated `tools/list`, with P5 still gating data ops; the 26.12 pin path
   (staged proof T1–T6 → merge → P5 → canary) is unchanged by C07)
7. C08 (the 2026-12-09 owner-approved WORDING AMENDMENT to C07 — S, last chunk again:
   `oauth: false` restored on the two budget client entries (credential-free substance
   untouched — headers stay absent), two s8 legs re-pinned (designed-red pre-dev, the
   suite ends 0-fail after), records wording amended where it implies "no oauth key";
   no cluster surface — the endpoints were VERIFIED LIVE open before this wave, see
   Prerequisites 8; fleet-wide sibling hardening REJECTED by the owner)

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

**Open questions — C05/C06 replan (2026-12-06).** The owner's resume ruling and the
scout verdicts (STATE.json `explore_2026_12_06`, DECISIONS 2026-12-06) are binding and
not re-litigated. The genuinely open items:

- **OQ-C (does the ToolHive proxy forward a client `Authorization` header?) — open by
  design.** Unproven as of the scout round; one authenticated call through the public
  URL after the credentials land (P5) settles it. If the header is stripped, no
  bearer'd client connects and the answer is re-enabling OIDC, not a different token
  (the `# oidc:` markers C05 adds exist exactly for that route).
- **OQ-F (the pin question) — open; a coordinator research commission, not a chunk.**
  Whether the exactly-26.10.0 SDK tolerates a 26.12 server beyond the key route, and
  whether a newer s-stefanov release carries a 26.12 SDK. The pin freeze (server
  26.10.0, image v1.15.1) stands until the `agent-research` verdict; Prerequisite 3's
  Renovate route then proceeds on the owner's merge.
- **OQ-E (encrypted-budget cold start on the admin tier) — recorded, not blocking.**
  The admin `/data` is an `emptyDir`, so the budget re-downloads on every pod start;
  if the wuulf budget is ever encrypted, the admin tier can never skip the password
  re-entry (the scout's finding; no encryption state observed live — the readonly
  PVC-cached tier is unaffected while the cache lives). Owner's call if it ever bites.
- **No blocking open questions from this replan for C05/C06 execution:** the shape
  deltas (args, TTL, emptyDir, shared triples), the client names/URLs, and the
  registration placement (PROJECT config `.opencode/opencode.jsonc` per the
  2026-12-07 owner ruling — the earlier machine-local route is superseded) are all
  settled by the recorded rulings.

**Open questions — C07 replan (2026-12-07 wave-6 ruling).** The ruling is binding;
the records fold with it:

- **P7 RETIRED** — the bearer token file is needed by nothing (clients carry no
  credential); the Prerequisites entry carries the retirement record with history,
  and the BEARER Bitwarden item (075f18ca) becomes unreferenced — archiving it is
  the owner's act (agents never touch the vault).
- **OQ-C MOOT/RETIRED** — whether the ToolHive proxy forwards a client
  `Authorization` header is a dead question: no client sends one anymore. The
  authenticated-smoke follow-up (item 9) simplifies to an unauthenticated
  `tools/list` after the owner syncs (data ops still wait for P5); future sign-in
  = platform OIDC, not the bearer path.
- **OQ-F-6 unchanged** — the 26.12 pin-scope choice remains the open owner leg on
  the pin path (Pin-freeze paragraph); C07 touches no pin.
- **No blocking open questions for C07 execution:** every delta (args, secrets,
  deleted trio, jsonc sibling shape, records wording) is fixed by the ruling; the one
  evidence correction (the repo's single aislop directive lives on the SSO-release
  template, so the count stays 1 after C07 — not 0 as the resume summary's
  shorthand said) is grounded in `chunks/C07.md` and verified by the grep leg.

**Open questions — C08 amendment (2026-12-09).** Owner-approved (STATE
`approval_2026_12_09_wave7`); nothing new opens:

- **OQ-C is now DOUBLY MOOT** — its residual branch asked whether the ToolHive proxy
  STRIPS a client `Authorization` header; with no client header sent at all (C07) and
  OAuth disarmed by `oauth: false` (C08), the branch can never be reached. Retired,
  history kept.
- **The DCR-404 finding is CLOSED by C08** — the Sign-in badge + "Dynamic Client
  Registration rejected (HTTP 404)" was the merge→sync 401 window meeting the client's
  ARMED OAuth (omitted key = armed per OpenCode v2.4.5); server-side half resolved by
  the 2026-12-09 syncs (verified open), client-side recurrence guard is C08. The
  sticky badge itself clears today via `/mcps` reconnect (relief already given to the
  owner).
- **Fleet-wide `oauth:false` on the six working dev-cluster siblings: REJECTED by the
  owner** (recorded in `chunks/C08.md` + DECISIONS 2026-12-09 — the dev-boards control
  proves OAuth is 401-triggered, not eager; do not re-litigate).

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
- **Two tiers, two caches, bounded drift (C05).** The admin pod's `emptyDir` and the
  readonly pod's PVC cache are separate client views of one server-side CRDT log —
  the ordinary multi-client model (scout verdict: SAFE). The readonly tier trails the
  admin tier's writes by up to one sync TTL (the 60 s default); the admin tier sets
  `ACTUAL_SYNC_TTL_MS: "0"` so its own reads are read-after-write. Stale-for-≤60 s
  reads on the readonly tier immediately after an admin write are the designed shape,
  not a bug. Cost owned by the emptyDir choice: the admin tier re-downloads the
  budget on every pod start (OQ-E).
- **Shared bearer = one gate for both tiers (C05/C06, owner ruling).** Both entries
  carry the identical two `secrets:` triples: one bearer guards both transports, and
  the Actual key has no read/write axis (Post Research Q2) — so the ONLY boundary
  between a read-capable and a write-capable MCP client is the `--enable-write` flag
  on the entry plus which client name a session is granted. Board/agent hygiene
  mirrors the repo's existing `admin-*` MCP discipline: the `admin-home-wuulf-budget`
  client is for sessions that need budget writes; the readonly client is the default.
  Recorded because it is the deliberate design, not an oversight.
- **The live duplicate until P6 (C05 prerequisite hazard).** `mcp-actual-budget`
  (pre-rename) still runs against the SAME data PVC as the readonly tier; today that
  is benign only because neither pod ever authenticated (empty key). Once P5 lands,
  any restart of the duplicate makes it a live second writer on the RWO sync cache
  (the torn-state class). Hence the prerequisite order: **P6 (prune-sync retire)
  before P5 (credential paste)**. C05's own sync does not fix this by itself — the
  Application has no automated prune policy; the prune is the owner's sync act.
- **Post-C07 posture: unauthenticated MCP endpoints (owner decision, recorded — not
  a finding to re-litigate).** The bearer gate is gone: anyone reaching
  `mcp.home-lab.spencerslab.com/wuulf-budget{,-admin}/mcp` can open a session and
  list tools — the EXACT posture every other ToolHive server on the platform has
  (postgres/wekan/grafana/HA included), and wuulf has no proxy-remote entry. The
  defense that remains is the data boundary: every op needs the server-side Actual
  budget-scoped key (P5), which caps blast radius inside the wuulf budget file and
  has no read/write axis (Post Research Q2). The tier boundary (which client name a
  session gets) stays `--enable-write`. If signed access is ever wanted the route is
  platform Keycloak OIDC — the `# oidc:` markers on both entries are the re-enable
  grep the ruling names.
- **C07's cross-Application prune window (transient, self-healing).** C07 deletes
  the bearer ExternalSecret (chart app) and stops referencing its Secret (hivetools
  app) in ONE commit, but the two Applications sync independently: a pod restart
  landing between the ES prune (`deletionPolicy: Delete` removes the derived Secret)
  and the MCPServer update can briefly hit `CreateContainerConfigError: secret
  "home-wuulf-budget-mcp-bearer" not found` until both settle — same self-healing
  window class as the C04 envFrom flip. No data risk: Secrets are credentials only,
  the caches (PVC/emptyDir) are untouched.
- **Client-state stickiness (C08, proven 2026-12-09): the badge is not evidence.**
  A persisted `needs_auth` state survives the cause being fixed — after the syncs
  removed every 401 source, `opencode mcp list` STILL reported both budget entries as
  needing authentication (the endpoints answered 400/200-anonymous in the same
  minute). A `/mcps` reconnect clears a stale state; `oauth: false` is what stops the
  state ever being SET (it disarms the OAuth path a transient 401 walks into). The
  2026-12-07 cross-Application prune window named above is exactly such a transient —
  it MATERIALIZED on 2026-12-09 (merge→sync 401 window) and, meeting the
  OAuth-armed-by-omission client, produced the owner-visible DCR-404 badge that
  became C08. Expect the window again at any future multi-Application change; read
  the ENDPOINT, not the badge.
- **The over-tight-AC lesson (C08, pointer — DECISIONS 2026-12-09 carries it in
  full):** an assertion pinning a shape EXACTLY ("key-set equals ..., presence
  FAILS") encodes the author's belief more firmly than the config it guards — C07's
  s8 inversion pinned the word-level mistake and GREEN-LIGHTED the regression it
  caused. Where a prior record states a requirement, a later inversion must cite and
  refute it explicitly (the Commands C08 block does), and polarity legs are written
  as SEPARATE assertions (oauth===false REQUIRED; headers ABSENT) so either half
  reddening is diagnosable.

### Validation status (C05, 2026-12-07 — reviewed APPROVED, round 1)

| C05 leg | Command | Result |
|---|---|---|
| suite | `bash tests/services/actual-budget-wuulf-mcp.sh` | 91 pass / 17 fail; `grep '^fail: '` all `[C06]`; non-C06 grep EMPTY (run twice incl. post-churn) |
| lints | `helm lint charts/hivetools`, `services/home/prod`, `charts/actualbudget` | 0 failed each |
| render proof | /tmp copies, extracted `hivetools:` block (python3/PyYAML; hivetools 0.56.0 + actualbudget 9.22.1 vendored) | 43->44 docs; admin args exactly [--sse,--enable-bearer,--enable-write]; TTL string "0"; emptyDir mcp-data @/data, 0 PVC hits; secrets byte-equal; image/resources/65532/transport/mcpPort equality; ingress +only /wuulf-budget-admin -> mcp-mcp-wuulf-budget-admin-proxy:8080; readonly MCPServer cmp byte-identical (184 lines) |
| scope | `git diff HEAD --stat` / `git diff HEAD -- charts/ custom-values/ services/proxy-*` | only values.yaml +58, suite +519/-78, records; protected paths EMPTY; no pin drift |
| aislop | `npx aislop@0.20.0 ci --changes` | exit 0, 0 errors / 0 warnings |

Artifacts: `/tmp/opencode/c05-{suite,review-render,render-baseline,render-current,render-mutation}.txt`.
EXPLORE.md scout append verified +77/-0 append-only vs HEAD (headers §1-§6 = STATE
explore verdicts; no marker leakage). Note: folder rename + branch rewrite happened
mid-review (FRICTION 2026-12-07) — all legs re-verified on the current tree.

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
   **→ RESOLVED 2026-12-06, INVERTED — see DECISIONS 2026-12-06 ("F4 settles
   inverted"): the scout's live reads showed the server is 26.10.0 (not 26.12.x) and
   the image pins `@actual-app/api` EXACTLY 26.10.0 — they MATCH today; the real
   blocker is the EMPTY `ACTUAL_SESSION_TOKEN` (Bitwarden item 29e97ab5 password
   blank — Prerequisite 5), not the version pair. History kept; the pin question
   moved to OQ-F under the pin freeze.**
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
8. **Two-tier sync + retire (owner, after C05 merges):** the P6 prune-enabled sync of
   `home-hivetools` both retires the live duplicate `mcp-actual-budget` (and restores
   the ingress path set) and deploys `mcp-wuulf-budget-admin`; then read the admin
   pod's first logs (same startup-warning class the scout read on readonly — the
   empty-key line disappears only after P5). Hermetic-green ≠ deployed: this sync +
   the live object set is the C05 delivery proof, exactly as the C04 lesson says.
9. **The authenticated smoke + OQ-C probe (after P5 + the owner's bearer paste):** one
   authenticated `tools/list` through `https://mcp.home-lab.spencerslab.com/wuulf-budget/mcp`
   (then `/wuulf-budget-admin/mcp`) from the registered clients proves the end-to-end
   chain and answers OQ-C (proxy `Authorization` forwarding). A 401 with the token
   pasted = the header is stripped → OIDC re-enable route (the `# oidc:` markers), an
   owner decision. A read-tool call on readonly, then a trivial write + its read-back
   on admin (expect read-after-write via the TTL-0 tier; the readonly copy may trail
   by up to one TTL).
   **→ C07 (2026-12-07 ruling): the bearer half of this item is MOOT — clients carry
   no credential, the P7 paste never happens, and OQ-C is retired (no client header
   exists to forward). The smoke is an UNAUTHENTICATED `tools/list` on both paths
   after the owner syncs; the read/write pair still waits for P5 (the data boundary
   is the server-side key). Post-C07, a 401 anywhere on these paths means regression,
   not design.**
