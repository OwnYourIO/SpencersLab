# RESEARCH.md — cf-251-feat-pr-support (card AD-251)

Research round written 2026-12-11 by `agent-research` (storm method +
`global-searxng`/`dev-searxng` + live reads). Scope as handed in the launch:
**Item 4 grounding only** — the deployment-critical facts for running
`forgejo-mcp` behind ToolHive on this lab's clusters. Five perspectives were
worked through, each answered only from retrieved/live sources: the Forgejo
platform admin (does the forge itself speak MCP, and what do tokens cost), the
MCP-protocol engineer (stdio vs HTTP, envelope revisions, client negotiation),
the ToolHive operator engineer (v1beta1 CRD shapes, filters, proxy, RBAC), the
secrets/GitOps engineer (ESO + Bitwarden + ArgoCD, namespace isolation), and the
cluster network operator (CNI, NetworkPolicy reality). Every claim below is
tagged **[V]** = verified by a source read in this session (URL / live read /
measured command), **[P]** = plausible inference from those sources, or
**[OG]** = owner-guide supersedes (the card's VERBATIM two-instance guide is
authoritative per CARD.yaml; research can only flag tension, not overrule).

Sources are numbered `[n]`; the list is at the bottom.

---

## TL;DR (for planning)

1. **Forgejo has no native MCP endpoint** — not in 15.x, not in 17.0.2, not in
   the v17.0 dev branch, and not on our two live instances (`/mcp` → 404). The
   card's ToolHive + stdio `forgejo-mcp` architecture is **not** obsolete [2][3][4][5].
2. **forgejo-mcp v3.7.1 is the right pin and its digest is now known**:
   `sha256:a994aa5100a5dba31b90840c963e67f7c6896d1349a077ddbbeb0e515588bba4`,
   linux/amd64-only, runs as uid 65532, anonymous pull works [10][11].
3. **Tool names carry no `read`/`write` prefix** — v3.7.1 ships **174** tools
   named by verb (`list_`/`get_`/`search_`/`check_`/`download_` = 80 read verbs;
   94 write verbs). The CI guard must be verb-based, and the card's 73-tool
   list reconstructs exactly as 80 − 4 named exclusions − 3 `download_*` [12].
4. **The #6684 filter bug DOES bite us today**: our fleet runs ToolHive operator
   **v0.56.0** (live-read), the fix landed in **v0.63.0** (2026-11-30) — so the
   OpenCode `"protocol": "legacy"` workaround (a real, documented OpenCode key)
   is required unless the operator charts are bumped [19][21][23].
5. **Two card assumptions do not survive our repo**: our ESO/Bitwarden is the
   **webhook + `bw serve`** path (no `bitwarden-sdk-server`, no BSM provider, no
   cert-manager work) [20][24]; and everything MCP lives in **one namespace**
   (`default`) on k3s, where the card's "two namespaces + NetworkPolicy"
   isolation story needs either new namespaces (operator is in cluster scope, so
   possible) or a different boundary [21][22][24].

---

## Q1 — Native Forgejo MCP: NO (verified four independent ways)

| Probe | Result | Tag |
|---|---|---|
| `GET https://git.spencerslab.com/mcp` (our prod, 17.0.2) | `404` `Not found.` | [V][2] |
| `GET https://git.spencerslab.com/api/v1/mcp` | `404` | [V][2] |
| `GET https://git.scifi.farm/mcp` (our dev, 15.0.10) | `404` | [V][2] |
| `GET https://forgejo.org/docs/v17.0/admin/mcp/` | `404` (no such docs page) | [V][3] |
| v17.0 admin **config cheat-sheet** (292 KB HTML) — string `mcp` | **0 occurrences** | [V][3] |
| `custom/conf/app.example.ini` @ branch `v17.0/forgejo` (2,964 lines) — `mcp` | **0 occurrences** (dev branch too) | [V][4] |
| Release notes `15.0.0.md`, `16.0.0.md`, `17.0.0.md` — `mcp`/`model context protocol` | **0 real occurrences** (only base64-comment noise) | [V][5] |
| v17.0 / v16.0 announcement posts | no MCP feature named | [V][6][7] |

**Consequence [V]:** there is no "Forgejo-native MCP partially obsoletes the
card" scenario. The only config toggle that exists is inside *forgejo-mcp*
itself, not the forge. Forgejo's real agent-facing surface is the REST API +
access-token scopes [8][9], plus (16.0+) **Authorized Integrations** — JWT-based
secret-less API auth, which forgejo-mcp consumes in its own
`--auth-mode resource-server` mode (needs Forgejo ≥ 16.0) [1][7].

Comparison that matters for the card [V]:

| | Forgejo (no native MCP) | forgejo-mcp v3.7.1 |
|---|---|---|
| transport | n/a | stdio / sse / streamable-http |
| auth | PAT scopes, Authorized Integrations | `FORGEJO_ACCESS_TOKEN` passthrough, per-request `Authorization`, or OIDC resource-server mode |
| tool surface | n/a | 174 tools + `forgejo://` resources |

Adjacent (unverified here, do not plan on it): upstream Gitea is a different
codebase line and our instances report `+gitea-1.22.0`, so nothing Gitea added
after 1.22 — including any Gitea-side MCP work — can be assumed present in
Forgejo. Mark **[P]** and irrelevant to this ticket: the decision is third-party
`forgejo-mcp`, and the card's architecture stands.

---

## Q2 — forgejo-mcp v3.7.1: image, env, transports, scopes, tools

**Home / image [V][1][10][11].** Canonical repo and registry are the *same*
path: `git.b4mad.industries/agentic-forges/forgejo-mcp` (Codeberg
`goern/forgejo-mcp` and GitHub `goern/forgejo-mcp` are read-only mirrors whose
registry **no longer publishes images** — never pull from them).

* Tag `v3.7.1`, released **2026-12-07T18:10:11Z**, newest release; commit
  `0ca1fb6507233cf28ef4df6501fb9b09a82f625d`, `Created-by: semantic-release`.
* **Image digest (resolved this session, so it is not a placeholder):**
  `git.b4mad.industries/agentic-forges/forgejo-mcp@sha256:a994aa5100a5dba31b90840c963e67f7c6896d1349a077ddbbeb0e515588bba4`
  (tag `v3.7.1` → this digest; mediaType `application/vnd.oci.image.manifest.v1+json`).
* Config blob: `architecture: amd64`, `os: linux` → **single-arch amd64**, and
  the manifest is a plain image manifest (not an index) [V][10]. The card's
  amd64 `nodeSelector` advice is therefore load-bearing on any arm64 node [P].
* Image runtime defaults (config blob) [V][10]: `Entrypoint: /app/forgejo-mcp`,
  `User: 65532`, `HOME=/tmp`, **no `ExposedPorts`**. So: the repo's
  `runAsUser: 65532` podTemplateSpec convention already matches the image, and a
  `readOnlyRootFilesystem: true` needs a writable `/tmp` emptyDir (the airman and
  renovate entries in this repo already use that pattern) [V][24].
* Supply chain: cosign-signed, signed CycloneDX SBOM attestation, SLSA v1.0
  provenance from Tekton Chains; publish pushes by digest and only then promotes
  `vX.Y.Z`/`latest` — "any tag you can pull is guaranteed to be signed" [V][1].
  Verification keys are published in `codeberg.org/operate-first/op1st-emea-b4mad`
  (image key: `cosign-signing-key-images.pub`) [V][1].
* **Registry access** [V][10]: `GET /v2/` returns a proper OCI `401 UNAUTHORIZED`
  challenge (`realm=https://git.b4mad.industries/v2/token,
  service=container_registry`); an anonymous token (`UserID -1`) then reads the
  tag list, manifests and blobs → **public pulls need no credentials**. Note the
  *web* UI of that host sits behind Anubis (JS proof-of-work) — a browser-like
  UA gets a challenge page, a container/API client UA does not. Do not "fix" a
  pull failure by adding a pull secret; check the UA/proxy path instead [P].
* **Version gap worth knowing [V][11]:** the registry has no `v3.6.0` or
  `v3.7.0` image tags (404) although the git tags exist; the newest *published
  image* is `v3.7.1`. Renovate/human bumps must not target those two.

**Env vars / flags [V][1]** (flag ⇄ env; flags win):
`--url`/`FORGEJO_URL`, `--token`/`FORGEJO_ACCESS_TOKEN`, `--debug`/`FORGEJO_DEBUG`,
`--user-agent`/`FORGEJO_USER_AGENT`, `--forgejo-version`/`FORGEJO_MCP_FORGEJO_VERSION`,
`--transport` (no env), `--http-port`/`--sse-port` (no env, default 8080),
`--host`/`FORGEJO_MCP_HOST`, `--allowed-hosts`/`FORGEJO_MCP_ALLOWED_HOSTS`,
`--allowed-origins`/`FORGEJO_MCP_ALLOWED_ORIGINS`,
`--allow-operator-token-fallback`/`FORGEJO_MCP_ALLOW_OPERATOR_TOKEN_FALLBACK`,
`--heartbeat`/`FORGEJO_MCP_HEARTBEAT` (default 30s),
`--auth-mode`/`FORGEJO_MCP_AUTH_MODE` (`passthrough` | `resource-server`),
`--authorization-server`, `--resource`, `--resource-audience`,
`--scopes-supported`, `--forgejo-audience-claim`, `--forgejo-jwt-*`,
`--tls-cert|--tls-key|--tls-ca` (`FORGEJO_TLS_*`),
`FORGEJO_MCP_ALLOW_FILE_PATH_UPLOAD` + `FORGEJO_MCP_UPLOAD_ROOT` (env-only).
So the two variables a deployment must set are `FORGEJO_URL` and
`FORGEJO_ACCESS_TOKEN`; the `--url`/`--token` args are equivalent and the repo
`args:`+`secrets[]` pattern covers both shapes [V][1][24].

**stdio vs HTTP — the card's "avoid HTTP hard parts" is correct [V][1]:**

* `sse`/`http` bind **loopback only by default**; binding a routable address
  **refuses to start** without `--allowed-hosts`; requests whose `Host` is not
  declared get `403`; a browser `Origin` is refused unless listed in
  `--allowed-origins` (empty default).
* On `sse`/`http` **every request must carry `Authorization`**; a request
  without one is `401` — the server's own token is used only with the explicit,
  loudly-logged `--allow-operator-token-fallback`. This is exactly why the
  stdio-behind-ToolHive-proxy shape (proxy terminates auth, the MCP process
  authenticates to *Forgejo*) is the low-friction one: on stdio "the configured
  token still stands in for an absent header exactly as before".
* Token validity is checked by **Forgejo on the first call**, and the server
  scrubs Forgejo's token-repeating error text; rejected token ⇒ JSON-RPC
  `-32004` (+ `401` + `WWW-Authenticate` on `http`).
* **Measured startup behaviour [V][13]:** running the real v3.7.1 binary against
  `https://git.scifi.farm` with a bogus token logs `Registering MCP tools` →
  `All MCP tools registered successfully` → `Testing connection` →
  `ERROR … Forgejo rejected the access token` and **exits**. Two consequences:
  (a) a bad/expired Bitwarden token **crash-loops the pod** (a visible failure,
  which the repo already prefers); (b) the tool set is registered *before* the
  version/connection probe, i.e. **tools are not hidden per-instance version**.

**Version-gated tools [V][1][12]:** six Actions tools are Forgejo **v16+** —
`list_action_run_jobs`, `get_action_job_logs`, `get_action_run_artifacts`,
`get_action_artifact`, `cancel_workflow_run`, `delete_workflow_run`. Forgejo 16.0
is exactly the release that added the job-log, artifact, cancel-run and
delete-run endpoints [V][7], which corroborates the card. Since the tool set is
version-independent [V][13], **those six will be advertised against the dev
forge (15.0.10) and fail at call time** — the `dev-forgejo` tier should exclude
them in `toolsFilter` rather than rely on the server [P]. Our prod forge is
17.0.2, where they work [V][2].

**Token scopes — the real boundary [V][8][9].** Forgejo scopes are
`category` × `level`; the valid names are `all`, `public-only`, and
`read:`/`write:` over `activitypub, admin, misc, notification, organization,
package, issue, repository, user` [V][9]. **The required level comes from the
HTTP method** (`GET` ⇒ read, `POST/PUT/PATCH/DELETE` ⇒ write) inside
category-scoped route groups [V][8]:

| Route group (v17.0 `routers/api/v1/api.go`) | Scope category |
|---|---|
| `/repos/{owner}/{repo}/**` — incl. **`/actions/**`** (line 926), contents, branches, commits, releases, hooks, wiki | `repository` |
| `/repos/{owner}/{repo}/notifications`, `/notifications` | `notification` |
| issue/PR/comment/label/reaction endpoints | `issue` |
| `/user/**` (+ `/user/times`, `/user/stopwatches`) | `user` |
| `/orgs/**`, `/users/{username}/orgs` | `organization` (+ `user`) |
| `/user/packages/**` | `package` |
| `/admin/**` | `admin` |
| health/version groups | none / `misc` |

* **Card claim confirmed [V][8]:** Actions runs/jobs/logs/artifacts sit in the
  `/repos/{owner}/{repo}` group ⇒ **`read:repository` covers all Actions reads**;
  Actions writes additionally need `reqRepoWriter(unit.TypeActions)` (i.e.
  `write:repository` + the Actions unit).
* A **read-only** token that exercises the whole read surface therefore needs:
  `read:user`, `read:repository`, `read:issue`, `read:notification`,
  `read:organization`, `read:package` — and nothing else [V][8][9].
  **[P]** `read:misc` may also be wanted for instance-metadata endpoints; verify
  empirically rather than assume.
* **`read:*` never lets a write through [V][8]** — 403 at the forge. The two
  Actions-write tool descriptions say exactly that ("a read-only token returns
  403") [V][12].
* **[OG]** which token/item the owner mints (scoped PAT vs reuse of the existing
  dev git-credential PAT) stays the owner's call (EXPLORE §6.2).

**Tool inventory — the important correction [V][12].** Measured from the real
`v3.7.1` binary (`./forgejo-mcp --cli list --output=json`, local run, no forge
contact needed): **174 tools**, each with `name`, `description`, `domain`
(15 domains: actions, attachment, branch-protection, issue, org, packages, pull,
release, repo, search, tracking, user, version, webhook, wiki).

**There are no `read_*`/`write_*` prefixes.** Verb distribution:

```
read verbs : list_ 40, get_ 31, search_ 4, check_ 2, download_ 3   = 80
write verbs: delete_ 24, create_ 23, edit_ 12, add_ 6, update_ 5, remove_ 5,
             mark_ 3, cancel_ 2, check-free others 1 each:
             dispatch, issue(state_change), link, unlink, dismiss, merge,
             submit, change, fork, set, reset, start, stop, test            = 94
```

* The card's **"~73-tool allowlist" reconstructs exactly** [V arithmetic][12]:
  80 read-verb tools − 4 the card names to drop (`list_repo_hooks`,
  `get_repo_hook`, `list_repo_action_secrets`, `list_org_action_secrets`) − 3
  `download_*_attachment` = **73**. So the owner's list is almost certainly
  "read verbs minus those seven" — **[OG]** the verbatim guide still governs the
  final content; treat this as the arithmetic that identifies it.
* `mark_*_notifications_read` and `test_repo_hook` (also on the card's exclusion
  list) are **already outside** the read-verb set, so excluding them is free [V][12].
* One exclusion the card does *not* name but should consider: **`get_action_variable`
  returns the variable `data` (a secret value)**, while `list_action_variables`
  deliberately hides values [V][12]. Recommend dropping it from a read tier [P].
* **CI guard shape (directly answers the ask) [V]:** the checkable invariant is
  not "no write-prefixed names" but **"every entry starts with one of the five
  read verbs"** — an allow-list of verbs **fails closed** when upstream adds a
  tool with a new verb; a deny-list of write verbs (`add|cancel|change|create|
  delete|dismiss|dispatch|edit|fork|issue|link|mark|merge|remove|reset|set|start|
  stop|submit|test|unlink|update`) fails open. Guard = (a) list non-empty, (b)
  every name matches `^(list|get|search|check|download)_`, (c) count pinned to a
  constant, (d) each name exists in `--cli list` of the pinned version. (a)+(b)
  are pure-grep and CI-only; (d) needs the binary or the registry image.
* **[P] Upgrade posture:** because ToolHive's filter is a **name allow-list**, a
  forgejo-mcp version bump adds tools that stay hidden until named — that IS the
  card's "fails closed on upgrade". Confirmed mechanism [V][16].

---

## Q3 — ToolHive on Kubernetes, v1beta1

Live state of this fleet (read through `readonly-{infra,dev,gpu}-kubernetes`) [V][21]:

* `toolhive-operator` Deployment image **`ghcr.io/stacklok/toolhive/operator:v0.56.0`**
  on **infra, dev and gpu**; `charts/hivetools/Chart.yaml` pins the
  `toolhive-operator` and `toolhive-operator-crds` charts at **0.56.0** [V][24].
* CRDs `mcpservers.toolhive.stacklok.dev` and `mcptoolconfigs.toolhive.stacklok.dev`
  exist, both **served v1alpha1 + v1beta1, storage = v1beta1**, Namespaced.
* `MCPServer.spec` fields on the live storage version: `image, transport,
  proxyMode, proxyPort, mcpPort, args, env, secrets, resources, serviceAccount,
  podTemplateSpec, volumes, audit, authzConfig, authzConfigRef, toolConfigRef,
  oidcConfigRef, telemetryConfigRef, externalAuthConfigRef, webhookConfigRef,
  groupRef, authServerRef, rateLimiting, replicas, backendReplicas,
  sessionAffinity, sessionStorage, maxRequestBodySize, endpointPrefix,
  permissionProfile, resourceOverrides, trustProxyHeaders`.
* `MCPToolConfig.spec` fields: **`toolsFilter`, `toolsOverride`** only.
* Live servers on infra: `mcp-kubernetes-readonly`, `mcp-kubernetes-admin`,
  `mcp-postgres-keycloak`, all `Ready`, URLs
  `http://mcp-mcp-<name>-proxy.default.svc.cluster.local:8080/mcp` (the `mcp-mcp-`
  double prefix and port 8080 are real) [V][21][24].

**Card's version gotchas — all confirmed against upstream docs [V][14][16][18]:**

| Card says | Upstream |
|---|---|
| `spec.port` → `spec.proxyPort` | ✔ migration table [18] |
| `spec.targetPort` → `spec.mcpPort` | ✔ [18] |
| inline `spec.tools` removed → `toolConfigRef` | ✔ [16][18] |
| `permissionProfile` no-op in k8s | ✔ "deprecated and retained for API compatibility. **It is not supported by the Kubernetes operator and has no effect**" [14] |
| `toolConfigRef` same-namespace only | ✔ "Cross-namespace references are not supported for security and isolation reasons" (also true for `oidcConfigRef`, `authzConfigRef`, `telemetryConfigRef`) [14] |
| `spec.secrets` same-namespace only | ✔ "The secret must exist in the same namespace as your MCP server and the key must match" [17] |
| telemetry inline → `telemetryConfigRef` | ✔ `telemetryConfigRef` exists in the v1beta1 schema [14]; the removal row for it is not in the six-row table (the table's other removals: `oidcConfig.inline.clientSecret`→`clientSecretRef`, `thvCABundlePath`→`caBundleRef`) [18] |

Additional shapes the plan needs [V][14][17]:

* `transport` enum **`stdio | streamable-http | sse`, default `stdio`**;
  `proxyPort` default **8080**; `mcpPort` = the port the *server* listens on;
  `proxyMode` (`streamable-http` default, `sse`) applies **only for stdio**
  servers — i.e. exactly the card's "forgejo-mcp over stdio, proxy speaks
  streamable HTTP to clients" [14].
* The operator **auto-creates RBAC per server**: ServiceAccount named as the
  MCPServer + a namespaced Role (StatefulSets/Services/Pods/Pod logs/ConfigMaps)
  and **`pod attach` (create/get) granted only when the transport is stdio** —
  stdio is the operator attaching to the server pod [17].
* Operator install scope decides where MCPServers may be created: **cluster mode
  (default) = any namespace**, namespace mode = allow-listed only. Our chart sets
  `operator.rbac.scope: 'cluster'`, so a second namespace is permitted [V][17][24].
* `sessionAffinity` default `ClientIP`; `sessionStorage` unset by default;
  `maxRequestBodySize` default 8 MiB; `resources` applies to the **proxy**
  container only (MCP container resources go in `podTemplateSpec`) [V][14].
* `trustProxyHeaders` default **false** — with the shared Traefik ingress the
  proxy may mis-construct endpoint URLs unless this is set; adjacent risk [P].
* **Restart / env refresh [V][17]:** `mcpserver.toolhive.stacklok.dev/restarted-at`
  = a new RFC 3339 timestamp ⇒ operator restarts the server;
  `mcpserver.toolhive.stacklok.dev/restart-strategy` = `rolling` (default, edits
  the Deployment pod template, zero-downtime) or `immediate` (deletes pods,
  brief downtime). Because forgejo-mcp reads `FORGEJO_ACCESS_TOKEN` **at process
  start** [V][1][13], a rotated token requires this annotation (ArgoCD-managed
  caveat: a pod-template annotation ArgoCD does not have will be reverted by
  selfHeal — the repo already documents that for `kubectl reloader`-style
  patches [V][24]) **[OG]** the card's annotation mechanics are correct.

**Issue #6684 — status: FIXED upstream, NOT in our version [V][19]:**

* Title: *"proxyrunner tool-filter middleware strips SEP-2322 Modern envelope
  from tools/list, breaking vMCP health checks"*; opened 2026-09-18,
  **closed 2026-11-30**. Mechanism: `pkg/mcp/tool_filter.go`
  (`NewListToolsMappingMiddleware`) buffers/rewrites `tools/list` and drops
  `resultType`, `_meta`, `ttlMs`, `cacheScope` (and `nextCursor`) when
  `toolConfigRef` is set. Reproduced on v0.51.1 and v0.51.4.
* Fix = commit **`9fd68eeb8`**, "first commit after v0.62.0", **first released in
  v0.63.0** [V][19]. Upstream latest today **v0.79.1** (2026-12-11) [V][19].
* **Our exposure:** operator **v0.56.0** < v0.63.0 ⇒ **a filtered forgejo
  server hits the bug on every cluster today** [V][21].
* **And it lands**: forgejo-mcp v3.7.1 speaks the 2026-07-28 revision — the
  binary carries `Last-Event-ID is not supported in protocol version
  2026-07-28: streams are not resumable…` [V][13], and MCP 2026-07-28 is a real
  published revision [25]. A Modern-capable server + a stripping proxy is
  exactly the failing combination.
* Two ways out **[OG for which one the owner mandates]**: (a) **bump the hivetools
  operator + CRD charts to ≥ 0.63.0** (touches every cluster — the chart ships
  from `main` by path with no per-cluster canary [V][24]); (b) leave the operator
  and set `"protocol": "legacy"` on the filtered server in the client config.
* **`protocol: legacy` is a real OpenCode key [V][23]:** OpenCode's MCP server
  config takes `protocol` = `auto` (default: probes `server/discover` for
  2026-07-28, falls back on unsupported/HTTP 5xx) | `legacy` (initialize,
  revisions up to 2025-11-25) | `2026-07-28`. Setting `legacy` skips the probe,
  so the stripped envelope never gets demanded. **[P]** the repo's pinned
  OpenCode build is v2.1.4 (AGENTS.md) — confirm the installed build accepts the
  key before writing it into `.opencode/opencode.jsonc`.
* Filtering semantics for the guard **[V][14][16]:** `toolsFilter` is a
  string-array allow-list; **"If `toolsFilter` is omitted or empty, all tools are
  allowed"** (the card's FAILS-OPEN warning, confirmed); the filter is discovery
  shaping — ToolHive's own docs route *security* to authn/authz (Cedar
  `authzConfig`/`authzConfigRef`, `oidcConfigRef`), and this repo's precedent
  says the same for the kubernetes tier ("hiding … never enforcement") [V][24].
  The repo plan that introduced the argocd tier records that "filtering also
  blocks `tools/call`" only from ToolHive **v0.42.1**, so on 0.56.0 it does block
  calls too — still hygiene, not a boundary [V][24].

**Our chart already speaks this schema [V][24]** — no chart change is needed for
the allowlist: `charts/hivetools/templates/generic-mcpserver.yaml` renders
`proxyPort`, `mcpPort`, `secrets`, `podTemplateSpec`, `volumes`, `audit`,
`authzConfig` (from the values key `authz`) and, when `mcp.<name>.toolsFilter`
is set, `toolConfigRef: {name: mcp-<name>-tools}`;
`templates/generic-mcptoolconfig.yaml` renders the matching
`MCPToolConfig mcp-<name>-tools` with `spec.toolsFilter`. A live in-repo
exemplar of a filtered + Cedar-allowlisted + audited server is the `argocd`
entry in `services/media/prod/values.yaml` (four-layer design: server-side env
allow-list → Cedar inline policies → `toolsFilter` → upstream RBAC) [V][24].

---

## Q4 — ESO + Bitwarden: which path is ours

**Upstream, Path A (what the card describes) [V][20]:** the ESO *Bitwarden
Secrets Manager* provider is served by `bitwarden-sdk-server`, shipped as an ESO
Helm subchart (`--set bitwarden-sdk-server.enabled=true`, full name hardcoded so
the URL is deterministic), and **"The Bitwarden SDK Server NEEDS to run as an
HTTPS service"** → a certificate, "the best approach … is to use cert-manager".
So Path A = enable the SDK server subchart + issue a cert + a BSM access token
(`SM_ACCESS_TOKEN`) — a *different* secret system (Projects/IDs), not vault items.

**This repo today [V][24]:** `charts/external-secrets-bitwarden/Chart.yaml`
depends on `external-secrets` **2.15.0** (matches the card's number) but its
templates create **five namespaced `SecretStore`s (`bitwarden-login`,
`bitwarden-uri`, `bitwarden-fields`, `bitwarden-notes`, `bitwarden-item`) whose
provider is `webhook`** with `url:
http://bitwarden-cli:8087/object/item/{{ .remoteRef.key }}` and per-shape
`jsonPath` — served by the in-cluster **`tangowithfoxtrot/bw-cli:2025.1.2`**
Deployment (`bw serve`, port 8087, Service `bitwarden-cli`), i.e. the
**Vaultwarden/CLI-server webhook path (Path B)**, fetching **vault items by UUID**
(LOGIN password / custom fields / URI). There is no `bitwarden-sdk-server`, no
BSM token, no HTTPS requirement, and the only NetworkPolicy in the chart
(`external-secret-2-bw-cli`) pins ingress to the external-secrets pods.

**Fit verdict [V]:** **Path B is already deployed and is the right answer here.**
A forgejo PAT is a new Bitwarden *item*; the ExternalSecret is a copy of
`services/gpu/prod/templates/secret-grafana-mcp-token.yaml`
(`bitwarden-login`, `property: password`, `deletionPolicy: Delete`, sentinel
`bitwardenIds.<name>: OVERRIDE_VIA_CUSTOM_VALUES` + real UUID in
`custom-values/infra/prod-values.yaml`) [V][24]. Zero ESO provider work, zero
cert-manager work. **[OG]** if the owner's guide is written against BSM Path A,
the adaptation is "keep Path B" — flag it in the plan rather than following the
guide's Path A steps.

**The namespacing claim [V][14][17][21][24]:** the card's guarantee ("two
namespaces + namespaced SecretStores ⇒ the read-only workload can never mount
the admin token") is real but **only if two namespaces actually exist**:
`spec.secrets`, `toolConfigRef`, `authzConfigRef` and `oidcConfigRef` all resolve
same-namespace, and this repo renders **everything MCP into `namespace: default`**
(one `namespace:` scalar per hivetools release; ExternalSecret templates in the
service umbrellas are hardcoded to `default`). ESO stores here are namespaced
`SecretStore`s (no ClusterSecretStore anywhere) [V][24], so a second namespace
would need: a new namespace object, a second hivetools instance (the repo already
does exactly this pattern with `external-secrets-bitwarden-kube-system`) **[P]**
plus new secret templates in that namespace. Also note ESO's own target-Secret
ownership: isolation is namespace + RBAC, not the store type.

**Vaultwarden-specific note [P]:** "webhook / `bw serve`" and "Vaultwarden" are
not the same thing — what we run is the Bitwarden **CLI** server speaking to
whatever vault it is logged into; the webhook store shape is provider-agnostic,
so nothing about the forgejo-mcp change depends on the vault backend. Verify with
the owner which vault (`vaultwarden` self-host vs Bitwarden cloud) the `bw-cli`
session is bound to only if the item creation stalls.

---

## Q5 — Our adaptation facts (live/readable evidence)

* **ToolHive is present, CRD-based, not bare deployments [V][21][24]:** every
  cluster gets `charts/hivetools` (operator + CRDs + servers) through
  `charts/base/values.yaml`'s `charts:` list; live `MCPServer` objects
  (`toolhive.stacklok.dev/v1beta1`, operator-managed StatefulSet + `-proxy`
  Service) were read on infra, dev and gpu. gpu runs 12+ servers (grafana,
  homeassistant, wekan, renovate, searxng, playwright, postgres-*), dev runs
  boards/playwright/renovate/searxng, infra runs kubernetes×2 + postgres-keycloak.
  **No new chart, no ApplicationSet entry, no proxy `ingress.subdomains` entry** —
  the hivetools "Do not" list is explicit [V][24].
* **CNI / NetworkPolicy [V][21][22]:** kube-system on infra/dev/gpu shows the
  **k3s signature** (`helm-install-traefik*` job pods, `svclb-*` ServiceLB pods,
  `local-path-provisioner`, pod IPs in `10.42.0.0/16`) and **no Cilium/Calico
  agents**. k3s ships **Flannel** as its CNI **plus an embedded kube-router-based
  NetworkPolicy controller, enabled by default** and disabled only with
  `--disable-network-policy` [V][22]. Read that as: *policies are probably
  enforced, and this must be proven, not assumed.* Cheap proofs the owner can
  run (no agent has pod-exec) **[P]**: on each node
  `ps -o args= -C k3s | grep -o -- '--disable-network-policy'` (empty ⇒
  controller on), or a functional probe — apply a deny-all-egress policy to a
  scratch pod and confirm the break. Also: `gpu`'s `default` namespace already
  holds ArgoCD's NetworkPolicies and `external-secret-2-bw-cli`, so policy
  objects are not new [V][21].
* **The "admin endpoint stays unexposed" problem is sharper than the card says
  [V][14]:** with the shared `mcp-multi-server-ingress`, **every enabled `mcp:`
  entry automatically gets an ingress route**
  `https://mcp.<cluster>.<domain>/<name>`; and ToolHive's own CRD doc warns that
  with no `oidcConfigRef`/`authServerRef` "the proxy runs **UNAUTHENTICATED**. It
  accepts every request that can reach its port". OIDC is **disabled fleet-wide
  since 2026-09** (every `oidc:` block commented out) [V][24]. So an
  `admin-forgejo` entry added with no other change is **reachable, unauthenticated,
  through the wildcard ingress** — the card's "NetworkPolicy at minimum" is not
  sufficient on its own here. Options, in repo-idiom order **[P]**: (1) do not
  create an ingress route for the admin entry (chart work: the ingress template
  currently routes every enabled server — needs an opt-out flag); (2) re-enable
  `oidc:` for it (the shared Keycloak `MCPOIDCConfig` is still deployed) [V][24];
  (3) keep it unfiltered-but-write-token-gated so the forge is the boundary;
  (4) NetworkPolicy on top of any of these.
* **OpenChamber's "pod" for a client selector [V][21]:** not a workload of its
  own — it runs inside the **Coder workspace pods on gpu**, `namespace: default`,
  labels `app.kubernetes.io/name=coder-workspace`,
  `app.kubernetes.io/part-of=coder`, `com.coder.user.username=thehackmeister`,
  `com.coder.workspace.name=SpencersLab-Claud` (pod names `coder-<ws-id>-<rs>-*`;
  the Coder server pods carry `app.kubernetes.io/name=coder`, coder-2.40.1). A
  NetworkPolicy `from.podSelector` must use those labels — and the workspace pod
  names/ids churn on every start **[P]**, so select on `com.coder.user.username`
  or `app.kubernetes.io/name=coder-workspace`, never on the pod name.
* **Cluster/version facts already measured (EXPLORE §4) that this round re-used
  [V][2][21]:** prod forge 17.0.2 on infra (`git` + alias `forgejo`), dev forge
  15.0.10 on dev (`CuratedForest/Dev`), ESO 2.15.0 + cert-manager present, all MCP
  machinery in `default`. **[V] Fresh:** upstream latest Forgejo patch is
  **17.0.3** (and 15.0.13) — our 17.0.2 is one patch behind; out of scope here,
  worth a renovate note [5][21].

---

## Contradictions, and how to weigh them

1. **Card: "~73 tools, read vs write name prefixes" vs measured: 174 tools, verb
   names, no prefixes [V][12].** Weigh the measurement; the 73 count survives as
   `read verbs − 7`, so the *list* is right and only the *rule description* is
   wrong. Fix the guard to a verb allow-list. **[OG]** final list content stays
   the owner's.
2. **Card: ESO Bitwarden Secrets Manager (Path A) vs repo reality: ESO webhook +
   `bw serve` (Path B) [V][20][24].** Adopt Path B; Path A would add a component
   and a cert for no capability gain. Escalate only if the owner's guide requires
   BSM item semantics.
3. **Card: two namespaces guarantee isolation vs this lab's flat `default` +
   one-namespace-per-hivetools-release [V][21][24].** The guarantee is real but
   unimplemented; the token scopes are the boundary today either way [V][8].
   Decide explicitly: new namespaces, or accept single-namespace + scope-only.
4. **Card: NetworkPolicy protects admin vs ToolHive: unconfigured auth ⇒ proxy is
   open, and the shared ingress auto-routes every server [V][14][24].** The
   ingress/OIDC layer is the actual exposure; a NetworkPolicy on k3s+flannel is
   plausible-but-unproven [22]. Do not ship admin-forgejo relying on netpol alone.
5. **Card: `protocol: "legacy"` "until the fix ships" vs fix already shipped in
   v0.63.0 (2026-11-30) [V][19].** Both true: shipped upstream, absent from our
   v0.56.0 [V][21]. Choose bump-or-legacy deliberately; the legacy workaround also
   forfeits 2026-07-28 features (`forgejo://` resource templates still work in
   legacy? **[P]** unknown — verify after choosing).

---

## Implications for the plan

1. Keep Item 4's architecture (ToolHive + stdio forgejo-mcp). No chart work for
   the CRD shape: add `hivetools.mcp.forgejo-readonly` (infra),
   `hivetools.mcp.forgejo` (dev) and, if the admin tier is approved, an
   `admin-forgejo` entry **with an explicit exposure decision** (new chart
   ingress opt-out or re-enabled `oidc:`).
2. Pin `image:
   git.b4mad.industries/agentic-forges/forgejo-mcp:v3.7.1@sha256:a994aa5100a5dba31b90840c963e67f7c6896d1349a077ddbbeb0e515588bba4`
   + amd64 `nodeSelector`/affinity, `transport: stdio`, `mcpPort`/`proxyPort`
   left at defaults (8080), `args: ["--transport","stdio","--url","https://git.spencerslab.com"]`,
   secret `FORGEJO_ACCESS_TOKEN` via `secrets[]` (one entry per Secret name) from a
   `bitwarden-login` ExternalSecret; `podTemplateSpec` container **named `mcp`**,
   uid 65532 already matches, add `/tmp` emptyDir if `readOnlyRootFilesystem`.
3. Token work splits: read tier = `read:user, read:repository, read:issue,
   read:notification, read:organization, read:package` (+ verify `read:misc`);
   exclude the 6 v16+ Actions tools on the **dev** (15.x) tier; mint items in
   Bitwarden and record UUIDs in `custom-values/{infra,dev}/prod-values.yaml`.
4. CI guard: write it as `^(list|get|search|check|download)_` allow-list + non-empty +
   pinned count, plus the existing repo sweeps
   (`tests/services/hivetools-kubernetes-mcp-toml.sh` sweeps every `mcp:` entry;
   `tests/services/dev-mcp-fleet*.sh` shape tests) must stay green.
5. Decide the #6684 route up front: **operator bump to ≥0.63.0** (fleet-wide
   rollout, chart ships from `main` by path — highest blast radius; the 2026-10
   kubernetes-mcp incident is the cautionary precedent) **or** ship filtered
   servers with `"protocol": "legacy"` in `.opencode/opencode.jsonc` for those
   two entries only. A middle path **[P]**: ship `forgejo-readonly` **without**
   `toolsFilter` first (forge scopes alone enforce read-only, no envelope
   stripping since no filter is attached), then add the filter when the operator
   is on ≥0.63.0.
6. Env-var rotation is not hot: plan the `restarted-at` annotation step, and
   remember ArgoCD selfHeal reverts pod-template annotations that git does not
   carry (put the annotation in git if it must persist).
7. Item 2's server names: `readonly-forgejo`/`admin-forgejo`/`dev-forgejo` are
   *client* names (`.opencode/opencode.jsonc`) and the 13 wildcard roles auto-cover
   them; **cluster object names** in hivetools must stay
   `forgejo-readonly`/`forgejo-admin`/`forgejo` (rendered `mcp-<name>`) — the two
   namespaces of naming are not the same list (EXPLORE §2.1).

---

## Open questions (owner / coord)

1. Verbatim guide: does it define BSM Path A on purpose, and does its 73-name
   list equal "read verbs minus those seven" (this round's reconstruction)?
2. #6684 route: operator bump to ≥0.63.0 now (fleet-wide, no canary), or
   `protocol: legacy`, or filter-less-first?
3. Admin tier exposure: chart-level ingress opt-out for one server, or re-enable
   shared Keycloak `oidc:` for that entry only? Both are chart/config work beyond
   the card's "NetworkPolicy at minimum".
4. Is a second namespace acceptable at all in this lab (everything is in
   `default`)? If not, is scope-only isolation (read token has no write scopes)
   the accepted posture?
5. Does the owner want `dev-forgejo` (dev forge hosts `CuratedForest/Dev`, not
   this repo) with the six v16+ Actions tools excluded — or no dev tier at all
   (EXPLORE §6.5)?
6. Confirm the installed OpenCode build (v2.1.4 per AGENTS.md) accepts the
   `protocol` MCP key before the workaround is committed.

## Adjacent (out of scope, recorded)

* Forgejo upstream is at **17.0.3 / 15.0.13**; our pins 17.0.2 (prod), 15.0.10
  (dev) lag by one patch each [V][21].
* Forgejo 16.0 changed `REVERSE_PROXY_TRUSTED_PROXIES` defaults in containers and
  hardened mirror SSRF [V][7] — relevant to any future forge config edit, not here.
* ToolHive has `rateLimiting`, `audit`, `webhookConfigRef`, `sessionStorage`,
  `groupRef`, `VirtualMCPServer` fields available on 0.56.0 that the repo does not
  yet use — candidate hardening for a later card [P][14][21].
* `trustProxyHeaders: false` by default behind our Traefik prefix-strip middleware
  may matter for servers that advertise their own endpoint URL [V][14].

## Appendix A — measured read-verb tool list (v3.7.1, 80 → 76 → 73)

Extracted from the pinned binary [12]; ready to paste as
`hivetools.mcp.forgejo-readonly.toolsFilter` (the chart renders it into
`MCPToolConfig mcp-forgejo-readonly-tools.spec.toolsFilter` [24]).

The **76** below are the five read verbs minus the four names the card excludes.
**73 = these 76 minus the three `download_*_attachment` lines** (the
reconstruction that matches the card's count). **[OG]** the owner's verbatim list
governs; also consider dropping `get_action_variable` (returns variable values).

```yaml
toolsFilter:
  - check_notifications
  - check_org_membership
  - download_comment_attachment
  - download_issue_attachment
  - download_release_attachment
  - get_action_artifact
  - get_action_job_logs
  - get_action_variable
  - get_branch_protection
  - get_comment_attachment
  - get_commit_statuses
  - get_file_content
  - get_forgejo_mcp_server_version
  - get_issue_attachment
  - get_issue_by_index
  - get_issue_comment
  - get_latest_release
  - get_milestone
  - get_my_user_info
  - get_notification_thread
  - get_org
  - get_org_label
  - get_package
  - get_pull_request_by_index
  - get_pull_request_diff
  - get_pull_review
  - get_release_attachment
  - get_release_by_id
  - get_release_by_tag
  - get_repo
  - get_repo_label
  - get_repo_tree
  - get_wiki_page
  - get_wiki_revisions
  - get_workflow_run
  - list_action_run_artifacts
  - list_action_run_jobs
  - list_action_variables
  - list_branch_protections
  - list_branches
  - list_comment_attachments
  - list_issue_attachments
  - list_issue_comments
  - list_issue_dependencies
  - list_issue_dependents
  - list_issue_tracked_times
  - list_my_orgs
  - list_my_repos
  - list_my_stopwatches
  - list_my_tracked_times
  - list_org_labels
  - list_org_members
  - list_org_teams
  - list_package_files
  - list_packages
  - list_pull_request_files
  - list_pull_review_comments
  - list_pull_reviews
  - list_release_attachments
  - list_releases
  - list_repo_commits
  - list_repo_contents
  - list_repo_issues
  - list_repo_labels
  - list_repo_milestones
  - list_repo_notifications
  - list_repo_pull_requests
  - list_repo_topics
  - list_repo_tracked_times
  - list_user_orgs
  - list_wiki_pages
  - list_workflow_runs
  - search_issues
  - search_org_teams
  - search_repos
  - search_users
```

Names already outside the read-verb set (no action needed): `mark_notification_read`,
`mark_all_notifications_read`, `mark_repo_notifications_read`, `test_repo_hook`,
plus all `create_/edit_/update_/delete_/add_/remove_/merge_/submit_/dismiss_/
dispatch_/change_/fork_/set_/reset_/start_/stop_/link_/unlink_/issue_state_change_`
tools (94 write-verb tools total). The four already dropped above are
`list_repo_hooks`, `get_repo_hook`, `list_repo_action_secrets`,
`list_org_action_secrets`.

**Dev tier (Forgejo 15.0.10) delta [12][13]:** remove `list_action_run_jobs`,
`get_action_job_logs`, `list_action_run_artifacts`, `get_action_artifact` (and
never add `cancel_workflow_run`/`delete_workflow_run`) — v16+ endpoints, advertised
but non-functional on 15.x.

## Sources

1. forgejo-mcp README (canonical project home `git.b4mad.industries/agentic-forges/forgejo-mcp`; read via the mirror copy `https://raw.githubusercontent.com/goern/forgejo-mcp/main/README.md`, which carries the move notice).
2. Live anonymous probes, 2026-12-11: `GET https://git.spencerslab.com/api/v1/version` → `17.0.2+gitea-1.22.0`; `…/mcp` → 404 `Not found.`; `…/api/v1/mcp` → 404; `…/swagger.v1.json` → 200 (869 KB, no per-operation security scopes published); `GET https://git.scifi.farm/api/v1/version` → `15.0.10+gitea-1.22.0`; `…/mcp` → 404.
3. `https://forgejo.org/docs/v17.0/admin/config-cheat-sheet/` (292,190 B; zero `mcp` matches); `https://forgejo.org/docs/v17.0/admin/mcp/` → 404; `https://forgejo.org/sitemap.xml` (no MCP page).
4. `https://codeberg.org/forgejo/forgejo/raw/branch/v17.0/forgejo/custom/conf/app.example.ini` (2,964 lines; zero `mcp` matches).
5. `…/raw/branch/forgejo/release-notes-published/{15.0.0,16.0.0,17.0.0}.md` (zero MCP mentions).
6. `https://forgejo.org/2026-10-release-v17-0/` (15 Oct 2026; feature list, LTS table).
7. `https://forgejo.org/2026-07-release-v16-0/` (Actions workflow-log/artifact/cancel/delete endpoints; Authorized Integrations; trusted-proxy container change).
8. Forgejo `routers/api/v1/api.go` @ branch `v17.0/forgejo` (scope categories, `requiredScopeLevel` = read on GET / write on POST-PUT-PATCH-DELETE, `/actions` group inside the Repository-category repo group, `reqRepoWriter(unit.TypeActions)` on Actions writes).
9. Forgejo `models/auth/access_token_scope.go` @ branch `v17.0/forgejo` (scope name list).
10. OCI registry reads on `git.b4mad.industries` (anonymous `/v2/token` → tag list → manifest → config blob): `v3.7.1` digest `sha256:a994aa51…5588bba4`, manifest v1 (not index), `architecture amd64`, `os linux`, `User 65532`, `HOME=/tmp`, no ExposedPorts; cosign `.sig`/`.att` sibling tags present.
11. Forgejo API `GET /api/v1/repos/agentic-forges/forgejo-mcp/{tags,releases,releases/tags/v3.7.1,contents/…}` (v3.7.1 = newest, 2026-12-07, commit `0ca1fb65…`, semantic-release).
12. Measured locally: `forgejo-mcp_3.7.1_linux_amd64` release archive, `./forgejo-mcp --cli list --output=json` → **174 tools** (`name`/`description`/`domain`); verb split and allowlist arithmetic computed from that JSON.
13. Measured locally: `./forgejo-mcp --transport stdio --url https://git.scifi.farm --token <bogus>` → logs tool registration **then** `Forgejo rejected the access token` and exits; `strings` on the binary shows `protocol version 2026-07-28` handling and the `-auth-mode resource-server requires Forgejo %d.0 or newer` version gate.
14. ToolHive docs — CRD reference `MCPServer` (`https://docs.stacklok.com/toolhive/reference/crds/mcpserver`): `transport` enum/default, `proxyMode`, `proxyPort` 8080, `mcpPort`, same-namespace rules, `permissionProfile` no-op, unauthenticated-proxy warning, `resources` proxy-only, `sessionAffinity`, `maxRequestBodySize`, `trustProxyHeaders`.
15. ToolHive docs — CRD reference `MCPToolConfig` (`…/reference/crds/mcptoolconfig`): `toolsFilter string[]` allow-list, "If empty, all tools are exposed", `toolsOverride` (name/description/annotations).
16. ToolHive docs — `…/guides-k8s/customize-tools`: same-namespace only; "The inline `spec.tools` field has been removed. Use `toolConfigRef` instead"; "If `toolsFilter` is omitted or empty, all tools are allowed"; rename pattern.
17. ToolHive docs — `…/guides-k8s/run-mcp-k8s`: `restarted-at` + `restart-strategy` (rolling/immediate), secret must be same-namespace, ESO listed as a supported secrets method, operator auto-RBAC incl. `pod attach` only for stdio, cluster vs namespace operator mode.
18. ToolHive docs — `…/guides-k8s/migrate-to-v1beta1`: removed-field table (`spec.port`→`proxyPort`, `spec.targetPort`→`mcpPort`, inline `spec.tools`→`toolConfigRef`, `clientSecret`→`clientSecretRef`, `thvCABundlePath`→`caBundleRef`).
19. `github.com/stacklok/toolhive` issue **#6684** + its timeline (opened 2026-09-18, closed 2026-11-30; fix `9fd68eeb8`, "first released in v0.63.0"; repro on v0.51.1/v0.51.4; PR #6813; related #6708/#6709/#7226) and `releases/latest` → **v0.79.1** (2026-12-11); repo `pushed_at` 2026-12-12.
20. External Secrets Operator docs — *Bitwarden Secrets Manager* provider (`https://external-secrets.io/latest/provider/bitwarden-secrets-manager/`): `bitwarden-sdk-server` Helm subchart with a hardcoded full name; "The Bitwarden SDK Server NEEDS to run as an HTTPS service" → cert-manager certificate.
21. Live cluster reads via `readonly-infra-kubernetes` / `readonly-dev-kubernetes` / `readonly-gpu-kubernetes` (2026-12-11): operator `ghcr.io/stacklok/toolhive/operator:v0.56.0` on all three; CRDs `mcpservers`/`mcptoolconfigs` served v1alpha1+v1beta1 with **v1beta1 storage** and the spec field lists quoted above; live MCPServers + `…-proxy.default.svc.cluster.local:8080/mcp`; kube-system pod inventory (k3s `svclb-*`, `helm-install-traefik*`, `local-path-provisioner`, `10.42.0.x`); NetworkPolicy inventory in `default`; Coder/OpenChamber workspace pod labels.
22. k3s networking: SUSE/Rancher "Network Policies in K3s" (k3s uses the kube-router network-policy controller), corroborated by independent guides ("k3s uses Flannel as its default CNI … also includes an embedded NetworkPolicy controller based on kube-router") and the Rancher Slack archive note on `--disable-network-policy`.
23. OpenCode docs — MCP servers (`https://opencode.ai/docs/mcp-servers/`): `protocol` = `auto` | `legacy` | `2026-07-28`; probe/fallback behaviour; `legacy` = initialize, revisions up to 2025-11-25; also `codemode`, `pool`, `oauth: false` semantics.
24. This repo (read in-worktree): `skills/helm-chart-creation/references/mcp-servers.md`; `charts/hivetools/{Chart.yaml,values.yaml,templates/generic-mcpserver.yaml,templates/generic-mcptoolconfig.yaml}`; `services/media/prod/values.yaml` (`argocd` entry: `audit`, Cedar `authz`, `toolsFilter`); `services/gpu/prod/templates/secret-grafana-mcp-token.yaml`; `charts/external-secrets-bitwarden/{Chart.yaml,templates/bitwarden-secret-store.yaml,templates/bitwarden-cli-deployment.yaml}`; `.agents/plans/2026-09-20-feat-add-argocd-mcp-media.md` (toolsFilter semantics; `tools/call` blocking from v0.42.1); `EXPLORE.md`, `CARD.yaml`, `FRICTION.md`.
25. Model Context Protocol spec revision **2026-07-28** exists upstream (`https://modelcontextprotocol.io/docs/2026-07-28/develop/build-server`, seen in search results) — the revision #6684's "SEP-2322 Modern envelope" refers to.

---

RESULT
status: DONE
chunk: research
files_changed: [.agents/plans/2026/2026-12-feat-cf-251-feat-pr-support/RESEARCH.md]
commands_run: [storm skill init => pass (intermediate storm-runs/ dir removed from the repo tree; all sources recorded inline in RESEARCH.md); webfetch searxng x2 + dev-searxng x4 => pass; curl probes: forgejo /mcp + /api/v1/mcp + swagger + release notes + app.example.ini + config-cheat-sheet => pass; b4mad OCI token/manifest/config reads => pass; forgejo-mcp v3.7.1 archive download + `--cli list` (174 tools) + stdio startup probe => pass; GitHub API: toolhive issue #6684 + timeline + releases/latest => pass; ESO + ToolHive + OpenCode + k3s doc reads => pass; readonly-{infra,dev,gpu}-kubernetes reads (CRDs, operator image, MCPServers, kube-system CNI, NetworkPolicies, Coder pods) => pass; helm lint/template => not applicable to a research-only run]
deviations: "Ran one extra verification the brief did not ask for (downloaded and executed the pinned forgejo-mcp binary, plus live OCI registry + cluster reads) to replace the card's placeholder digest and unverified tool-count/scope claims with measurements; storm intermediates kept out of the git tree and the source trail written into RESEARCH.md instead. No files outside the ticket folder were created (the storm script's init dir under .agents/skills/storm/ was deleted; repo tree verified clean apart from the ticket folder)."
friction: "global-searxng answered 'Server busy'/429 under parallel and repeated calls — resolved by switching to dev-searxng and serialising the rest | webfetch on git.b4mad.industries hit Anubis (JS PoW) — resolved by using a non-browser UA with curl against /api/v1 and /v2 (both exempt) | Forgejo raw paths need the branch form 'v17.0/forgejo' (a slash-bearing branch), a plain tag path 404s | no docker daemon, so the image facts came from the OCI manifest/config blobs and the release binary instead of a container run | k3s NetworkPolicy enforcement cannot be proven read-only (no pod-exec); documented as owner-runnable proof"
open_questions: [Q1 verbatim-guide 73-name list vs the reconstructed 80−7 rule, Q2 #6684 route (operator ≥0.63.0 bump vs protocol:legacy vs filter-less first), Q3 admin-forgejo exposure mechanism (chart ingress opt-out vs re-enabled oidc) given the auto-ingress + unauthenticated-proxy defaults, Q4 whether any second namespace is acceptable in a flat-`default` lab, Q5 dev-forgejo tier with the six v16+ Actions tools excluded or no dev tier, Q6 confirm the installed OpenCode accepts the `protocol` key]
next_suggested: "Planning proceeds on the measured facts: keep ToolHive+stdio, add hivetools `mcp:` entries with the verb allow-listed `toolsFilter` (or filter-less until an operator bump), Path-B Bitwarden ExternalSecrets, read-token scope set, and an explicit owner decision on the admin-tier exposure and the #6684 route."
