# RESEARCH.md — AD-252 Warpgate Implementation

One research round, four asks, STORM method (see
`.agents/skills/storm/storm-runs/warpgate-two-bastion-k3s-deployment-feasibility-helm-chart/`
for the raw interview notes and the numbered `sources.md`). Everything below was read from
primary sources (product docs, upstream source code at pinned refs, registry tag ledgers, the
ESO docs) on 2026-12-16; where a claim still needs a live-cluster check it says so.

## TL;DR

1. **Warpgate chart ground: resolved, with two runbook corrections.** Live chart is **0.3.0**
   (appVersion 0.32.0), not 0.2.x; every `setup.*` value name in the runbook checks out; the
   DB URL CAN come entirely from a Secret; SSH host keys ARE in the database (the PVC is now a
   belt, not a requirement); pre-trusting target host keys has a supported path — the admin
   API `POST /@warpgate/admin/api/ssh/known-hosts`; `sslmode` in `database_url` is honoured.
   **But `WARPGATE_ADMIN_TOKEN` is unusable with the official chart** (the `--enable-admin-token`
   CLI flag is not exposed) — use per-user API tokens instead.
2. **Two LB IPs + two egress IPs on stock k3s is impossible; kube-vip closes both gaps** with
   its per-service VIPs plus its `kube-vip.io/egress` feature, which makes each Service's VIP
   the source IP of that pod's egress traffic. MetalLB gives the IPs but not the egress split;
   Cilium/Calico egress gateways need a CNI swap (disproportionate); a hand-rolled secondary-IP
   SNAT or hostNetwork egress proxy is possible but bespoke. `service.externalIPs` is DEAD on
   the lab's k3s 1.36 (removed upstream).
3. **Bitwarden: BSM adoption is cheap and fits the runbook as written** — the lab is on Bitwarden
   *cloud* (`vault.bitwarden.com`), BSM can be added to the same organization, and the **Free
   tier (2 users / 3 projects / 3 machine accounts) matches the runbook's 3-project/3-token
   design exactly**. The Password-Manager path remains viable too (ESO's documented webhook
   pattern is what the lab runs, and it even has an `sshKey` store shape) — its isolation unit
   is the vault + bw-cli instance, not a project.
4. **ntfy and ToolHive: runbook premises verified.** ntfy v2.38.4, all four expected
   `server.yml` keys real (`auth-default-access: deny-all` is the documented private-instance
   recipe), message size is now a config knob but should stay at 4K while iOS/APNS is used,
   http actions carry `clear: true`, and iOS issue #1728 is real. ToolHive v0.80.0's
   `MCPOIDCConfig` has exactly two source types (`kubernetesServiceAccount`, `inline`), per-
   server `oidcConfigRef` with a mandatory unique-per-server audience, and the operator docs
   state verbatim that an omitted auth ref leaves the proxy **unauthenticated** — and
   `streamable-http` is a first-class transport.

---

## Ask 1 — Warpgate Helm chart ground

### Version state (fixes the runbook pin table)

- **App `v0.32.0` is real**, released 2026-12-08
  (<https://github.com/warp-tech/warpgate/releases/tag/v0.32.0>) — includes HIGH-severity
  GHSA-crrq-jm9w-rv67 (unauthenticated SSH connections exhaust listener file descriptors) and
  new `lp_preauth_*` login-protection caps. Upgrade guidance "read notes after v0.32.0" stays
  valid; v0.32.0 is the floor, not the ceiling.
- **Chart is at 0.3.0, not 0.2.x.** OCI tag ledger of `oci://ghcr.io/warp-tech/helm-charts/warpgate`
  (queried via `ghcr.io/v2/.../tags/list`): `0.0.2 … 0.2.0, 0.2.1, 0.2.2, 0.3.0`. `chart-v0.3.0`
  git tag 2026-11-30; chart `Chart.yaml` says `version: 0.3.0`, `appVersion: "0.32.0"`
  (<https://raw.githubusercontent.com/warp-tech/warpgate/main/helm/warpgate/Chart.yaml>).
  v0.31.1 release notes: "Helm: new `setup.rdp` and `setup.vnc` values … (chart 0.3.0)".
- **Image tag form is `0.32.0` (no `v`)** — GHCR manifest probe: `0.32.0` → HTTP 200,
  `v0.32.0` → 404. Tags are `latest`, `X.Y`, `X.Y.Z` (Helm guide TL;DR). Digest pinning
  remains the repo convention (runbook's own fallback).
- Chart floor: chart ≥0.2.0 refuses `image.tag` older than 0.30
  (`deployment.yaml` line 3 fails the render).

### Value names — all runbook names verified against live `values.yaml`

Source: <https://raw.githubusercontent.com/warp-tech/warpgate/main/helm/warpgate/values.yaml>
(main @ chart 0.3.0) + <https://warpgate.null.page/getting-started-on-helm/>.

| Runbook item | Verdict |
|---|---|
| `setup.enabled: true` | ✔ real (default true); setup runs as an init container (`warpgate-setup`) on every pod start |
| `setup.envFromSecret.WARPGATE_ADMIN_PASSWORD` in `<secret>/<key>` form | ✔ exactly that, both docs and values comments |
| `setup.databaseUrl` | ✔ exists — but see secret story below |
| `setup.mysql/pgsql/kubernetes = 0` | ✔ real; "0 = protocol disabled"; chart 0.3.0 adds `setup.rdp`/`setup.vnc` (also 0 by default — set them too for completeness) |
| `service.type: LoadBalancer` | ✔ real, with `service.annotations` and per-protocol `service.ports` |
| `podSecurityContext.fsGroup: 1000` | ✔ documented verbatim ("image runs as UID 1000 … otherwise setup cannot write") |
| resources 250m/256Mi → 500m/512Mi | ✔ chart-agnostic `resources: {}` |
| separate `http.admin` listener | ✘ **does not exist** — one HTTP listener (`setup.http`, 8888) serves the app + admin UI + admin API; keep it off the public SSH LB and behind the internal Ingress as planned |

### Database URL from a Secret (runbook "unverified") — RESOLVED, better than feared

Two documented mechanisms, both chart-native:

1. **`setup.databaseUrl` supports `$VAR` expansion from the setup init containers'
   environment**, which is populated from `setup.envFromSecret` (`<secret>/<key>` refs).
   `_helpers.tpl` rewrites `$VAR`/`${VAR}` into Kubernetes `$(VAR)` — native kubelet env
   expansion, no shell. So the **entire URL can live in one Secret key**:
   `setup.envFromSecret: {WARPGATE_DB_URL: "warpgate-secret/databaseUrl"}` +
   `setup.databaseUrl: "$WARPGATE_DB_URL"` (or embed just `$WARPGATE_DB_PASSWORD` and keep the
   host/db/params in values). Sources: `_helpers.tpl` `warpgate.setupEnv` +
   `warpgate.unattendedSetupArgs`
   (<https://raw.githubusercontent.com/warp-tech/warpgate/main/helm/warpgate/templates/_helpers.tpl>).
2. `config_env_var_replace` (space-separated env-var names) makes the `internal-install-files`
   init container substitute `$VAR` references inside the rendered `warpgate.yaml`; same env
   source. Useful if the plan uses `overrides_config` instead of `setup.databaseUrl`.

Caveat for either path: those env vars are read by the **setup/init containers**
(`setup.envFromSecret`), not the top-level `envFromSecret` (main container) — the plan's ESO
secret must be referenced in `setup.envFromSecret`. Percent-encode any special characters in
the password (`warpgate-core/src/db/mod.rs` parses the URL with the `url` crate; sqlx docs
make the same requirement).

### `sslmode` (runbook "unverified") — RESOLVED: supported

Warpgate opens the DB through sea-orm → **sqlx 0.9.1** (`Cargo.lock` at main; connection in
`warpgate-core/src/db/mod.rs`). sqlx's `PgConnectOptions` parses libpq-compatible URL
parameters: **`sslmode` (default `prefer`) plus `sslrootcert`/`sslcert`/`sslkey`** —
<https://docs.rs/sqlx/latest/sqlx/postgres/struct.PgConnectOptions.html>. So
`?sslmode=require` (or `disable` / `verify-*`) in the `database_url` is honoured; `prefer` is
the default if omitted, meaning an opportunistic TLS attempt against CNPG. No documented
Warpgate-side minimum PostgreSQL version was found (runbook item stands): the chart's own
bundled database is `postgres:17-alpine`, and lab CNPG consumers run PG 17.5 — evidence PG 17
is fine, pin it and record it.

### SSH host keys persistence (runbook headline unverified item) — RESOLVED: in the database

- Chart `values.yaml`, `ssh_keys_secret` comment: *"Deprecated: current version will
  auto-import host keys in the database, after which the secret can be removed. **New installs
  generate them in the DB directly.**"*
- Backed by migrations `m00088_ssh_host_keys`, `m00071_ssh_host_key_verification`,
  `m00108_ssh_post_quantum_host_key` and `warpgate-common/src/types/ssh_host_key.rs`
  (kinds: ed25519, rsa, mldsa44_ed25519).
- v0.32.0 notes: host keys managed under `Config > SSH > Host keys`; a new PQ host key is
  generated but **disabled by default** on upgrades so existing client trust keeps working.
- Client keys likewise: "The keys are stored in Warpgate's database and shared across all
  nodes" (<https://warpgate.null.page/targets/ssh/>).
- Implication: with `databaseUrl` pointing at CNPG, **host keys, client keys, users, targets
  and sessions all live in Postgres** — the Helm guide confirms with an external/bundled DB
  the pods "have no persistent state" (config renders to a ConfigMap, TLS cert to a Secret).
  `data.pvc.enabled: false` is defensible; T-12 (pod-delete → same host key) should then pass.
  The runbook's belt-and-suspenders (keep a PVC until T-12 proves otherwise) costs one
  local-path PVC — the documented failure mode of `data.pvc: false` + external DB is
  recordings/checks, which the plan should confirm before dropping the PVC.

### `WARPGATE_ADMIN_TOKEN` (runbook "confirm how it is injected") — NEGATIVE FINDING

- The env var is read **only when `warpgate run` is invoked with `--enable-admin-token`**
  ("API token … that automatically maps to the first admin user"):
  `warpgate/src/main.rs` (clap flag) and `warpgate/src/commands/run.rs` (empty-token refusal,
  PR #2857, "v0.31+ won't start if empty" applies *only when the flag is on*).
- The chart **hardcodes the container command** `warpgate -c /data/warpgate.yaml run`
  (`deployment.yaml`) and has **no value to add arguments** — so as of chart 0.3.0 you cannot
  enable the env-var admin token through supported values. Setting `WARPGATE_ADMIN_TOKEN` via
  the top-level `envFromSecret` would be a no-op (silently).
- Working replacement (all runbook uses are GitOps sync + admin API): create a **user API
  token** for a human admin and send it as the `x-warpgate-token` header
  (<https://warpgate.null.page/auth/>); since v0.31 tokens cannot mint new tokens and can be
  endpoint-restricted via `http.user_api_token_allowed_endpoints`. The v0.32.0 hardening
  ("API token can no longer approve native SSH/Kubernetes logins — browser cookie session
  required") is irrelevant here because the runbook disables Warpgate's own connection
  approvals anyway.

### Pre-trusting target host keys non-interactively — SUPPORTED PATH FOUND

- Admin API endpoints exist in-tree:
  `POST /@warpgate/admin/api/ssh/known-hosts` with body `{host, port, key_type, key_base64}`,
  `GET /ssh/known-hosts`, `DELETE /ssh/known-hosts/:id`, `ConfigEdit` admin permission, backed
  by the `KnownHost` DB entity
  (<https://raw.githubusercontent.com/warp-tech/warpgate/main/warpgate-admin/src/api/known_hosts_list.rs>,
  `known_hosts_detail.rs`). This is the answer to the runbook's "find the supported method" —
  seed each instance's known-hosts table via the admin API (fingerprint-verified values from
  the console per I-13), then exec sessions never hit the interactive prompt.
- **GitOps does NOT cover host keys** ("Other resource types are currently not covered by
  GitOps" — <https://warpgate.null.page/gitops/>), so the runbook's ConfigMap-GitOps story is
  correct in scope: targets/groups/roles/role-assignments/SSH-client-keys only, local
  directory source explicitly supports "a mounted ConfigMap in Kubernetes", and CI sync is
  `POST /@warpgate/admin/api/gitops/sync` (full desired state; `adopt_existing` to absorb
  pre-created objects; v0.32.0 requires the separate `GitopsManage` permission).
- Note also `warpgate config validate/plan/apply` CLI exists for offline checks — useful in CI
  even though the image has no shell (would run outside the cluster).

### Misc verified

- The known issue #3071 is **open** and titled "PostgreSQL passwords exposed in plaintext in
  Warpgate audit logs" (<https://github.com/warp-tech/warpgate/issues/3071>) — the plan's
  disabling of the pgsql listener (`setup.pgsql: 0`) is the right mitigation. #950 "Option to
  disallow SSH port forwarding" is **open** (no restriction yet — justifies the target-side
  sshd pinning). #2857 closed (the empty-token refusal).
- Debug recipe confirmed: no shell in the image, `kubectl debug … --target=warpgate`
  (Helm guide Troubleshooting).

## Ask 2 — LB IPs and distinct egress on single-node k3s + Flannel + ServiceLB

### Why stock cannot do it (confirmed)

- ServiceLB (klipper-lb) has **no address pool**: it creates a per-Service DaemonSet pod that
  uses **hostPort = the Service port**, and advertises **the node's own IP**
  (<https://docs.k3s.io/networking/networking-services>). "It is possible to expose multiple
  Services on the same node, **as long as they use different ports**." On one node that means:
  both Warpgate LB Services resolve to `10.0.77.59` (or `.12`) and **they cannot even share
  port 2222** — the second one stays Pending.
- `service.spec.externalIPs` (the classic "extra node-owned IP" trick) was **deprecated and
  removed in Kubernetes v1.36**
  (<https://kubernetes.io/blog/2026-05-14/kubernetes-v1-36-deprecation-and-removal-of-service-externalips/>)
  — both lab clusters are k3s 1.36, dead end.
- **Flannel provides no egress-identity feature at all** (it is an overlay CNI; pod egress is
  SNATed to the node address — the kube-vip egress docs' own baseline description:
  "we are actually receiving traffic from the node"). One node ⇒ one default egress IP.

### Option A (recommended research outcome): kube-vip, ARP mode, alongside ServiceLB

kube-vip (current **v1.3.2**, 2026-11-20) does both halves of I-3/I-4 on a single node:

- **Per-service IPs**: ARP mode claims VIPs on the LAN; "multiple services can share the same
  IP as long as the exposed port is unique" and conversely two services can each own a
  distinct VIP (e.g. `.60`/`.61`) while both listening on 2222
  (<https://kube-vip.io/docs/usage/kubernetes-services/>). VIPs are plain unassigned LAN
  addresses the operator must reserve — kube-vip answers ARP for them.
- **Coexistence with ServiceLB is gated, not automatic**: kube-vip "will only advertise a
  kubernetes service once the `kube-vip.io/loadbalancerIPs` annotation (or
  `spec.loadBalancerIP`) has been populated" — so only annotated services (the two warpgate
  ones) are touched; traefik/samba/seaweedfs keep riding svclb untouched. Residual risk is
  the *other* direction: svclb still grabs every LoadBalancer Service too, and its
  hostPort-2222 pod for the dev instance would also intercept admin-VIP:2222. Documented
  mitigation: **label each warpgate Service with
  `svccontroller.k3s.cattle.io/lbpool=warpgate` while leaving the node unlabeled** — the
  controller restricts each svclb DaemonSet by node affinity to the named pool
  (`nodePoolAffinity()` in
  <https://raw.githubusercontent.com/k3s-io/k3s/main/pkg/cloudprovider/servicelb.go>), so a
  pool with no nodes ⇒ no hostPort pods ⇒ svclb skips the service. (Whether klipper still
  writes a status ingress in that case = live-verify item, cheap to test.) Cluster-wide
  `--disable=servicelb` is the heavier alternative and would break the lab's svclb-backed
  Traefik — not recommended for this ticket.
- **Distinct egress IPs via kube-vip Egress**: annotate each Service
  `kube-vip.io/egress: "true"` (plus `kube-vip.io/egress-internal: "true"` for the v1.0+
  in-kernel "egress v2" datapath with no iptables dependency), set
  `externalTrafficPolicy: Local` (mandatory — the VIP must sit where the pod runs; on a
  single node always true), and kube-vip rewrites that Service's pods' outbound traffic to
  use **the Service's own VIP as source**
  (<https://kube-vip.io/docs/usage/egress/>). Pod/service CIDRs are excluded automatically
  (`egress_podcidr`/`egress_servicecidr` override), and destination-port scoping exists
  (`kube-vip.io/egress-destination-ports: tcp:22`) so warpgate's other traffic (DNS, CNPG —
  both in-cluster anyway) is untouched. Net effect: **dev egress IP = dev VIP, admin egress
  IP = admin VIP**, one-to-one with the sshd `from=` pins, and the same two IPs satisfy I-3's
  "two LoadBalancer IPs". Multiple kube-vip instances are table-isolated via `instance_name`.
- Costs/risks to weigh in the plan: a new cluster-wide component (DaemonSet, host networking,
  nftables in host kernel — egress v2 writes kernel state directly), operator must pick
  collision-free LAN IPs, and the egress feature is newer than the LB feature (v2 since
  v1.0, "battle tested" per their own wording) — schedule a deliberate soak test early.

### Option B: MetalLB

MetalLB (layer2) also yields two VIPs on one node and is the documented reason to
`--disable=servicelb`, but it has **no egress-source rewriting** — it would solve I-3 and
leave I-4 to hand-building. Strictly worse than Option A for this ticket's needs.

### Option C: CNI-level egress gateways — report only, not recommended here

Cilium Egress Gateway (<https://docs.cilium.io/en/stable/network/egress-gateway/egress-gateway/>)
and Calico egress gateway/IPAM-based egress IPs
(<https://docs.tigera.io/calico-cloud/networking/egress/egress-gateway-on-prem>) both give
policy-selected per-workload egress IPs — but both require replacing Flannel as the CNI on
live clusters. For one ticket this is a disproportionate platform change; note only.

### Option D: hand-rolled without touching the CNI

Either (i) operator adds two static secondary addresses on the node interface and the repo
maintains nftables `ip saddr <pod-ip> snat-to` rules per instance — fragile because pod IPs
change on every restart (an ipset keeper or fixed-IP machinery is needed), or (ii) one
`hostNetwork` egress-proxy pod per instance (e.g. haproxy/socat) whose outbound sockets bind
the assigned secondary IP — works (a host-network pod can bind any address configured on the
host) but adds a TCP hop and an operator-owned IP on the LAN anyway, with more bespoke
glue than Option A. Both viable fallbacks if the owner declines new cluster components; both
still require the two extra IPs to exist and be reserved.

### Option E: relax the egress split (runbook's own fallback)

Single shared node-IP egress; the dev/admin separation then rests on different SSH client
keys, different target accounts and NetworkPolicies, and the sshd `from=` pins are dropped
(the runbook's Unverified-items table: "Without distinct egress IPs, the key-per-instance
split still holds but the address check does not"). Weakest control, zero new plumbing.

**Honest summary for the planner:** I-3 and I-4 are one decision, not two: adopt kube-vip
(Option A) and both are answered by the same two reserved LAN IPs; decline it and the plan
must pick D (bespoke) or E (relaxed), while MetalLB/Cilium/Calico add cost without adding
anything this ticket needs beyond Option A.

## Ask 3 — Bitwarden product question (I-1) sharpened

### What the lab actually runs (ground, verified in-repo)

- `charts/external-secrets-bitwarden` wraps ESO 2.15.0 + a `tangowithfoxtrot/bw-cli:2025.1.2`
  Deployment with **`SERVER_HOST_URL: https://vault.bitwarden.com`** — i.e. **Bitwarden cloud
  Password Manager**, consumed via five namespaced webhook `SecretStore`s keyed by vault-item
  UUID (`charts/external-secrets-bitwarden/templates/*`). Not Vaultwarden, not Secrets Manager.

### What the BSM path actually requires (ESO docs, primary)

<https://external-secrets.io/latest/provider/bitwarden-secrets-manager/>:

- Separate provider (`bitwardensecretsmanager`) + the **bitwarden-sdk-server** sidecar service
  (chart dependency, `bitwarden-sdk-server.enabled=true`, hardcoded name, URL
  `https://bitwarden-sdk-server.external-secrets.svc.cluster.local:9998`) — the runbook's
  claims are exact.
- The SDK server **must be HTTPS**: cert-manager-issued cert is the documented approach →
  cert-manager leg is load-bearing for this path (the lab has cert-manager live).
- Auth = one **machine-account access token** per store in a plain k8s Secret;
  **one store == one organization+project** — so the runbook's 3 projects ⇒ 3 stores + 3
  machine tokens, as planned.
- Gotchas found in docs: `dataFrom.find` **ignores its filters and returns every secret in the
  organization** (issue #6550) — the plan must use `data[].remoteRef.key` (UUID) or name
  lookups only, no `dataFrom` against BSM stores. PushSecret is supported with note-based
  idempotency. EU/self-host needs explicit `apiURL`/`identityURL` (runbook already says so).

### Is BSM adoption reasonable for the homelab? — Yes, on the Free tier

<https://bitwarden.com/products/secrets-manager/> (pricing section, Dec 2026):

- BSM **Free: $0 — up to 2 users, 3 projects, 3 machine accounts, unlimited secret storage**.
  The runbook's exact shape (projects `warpgate-admin`/`warpgate-dev`/`warpgate-shared`, one
  read-only machine account each, one operator) fits inside the free tier *with zero slack*
  (3/3 machine accounts, ≤2 users). Teams ($6/user/mo, 20 machine accounts, unlimited
  projects) is the headroom tier; **self-hosting BSM is Enterprise-only ($12/user/mo)**.
- BSM is explicitly add-on-able to an existing Bitwarden **organization** ("Already a Bitwarden
  customer? Get started by adding Secrets Manager to your organization") — the lab's cloud PM
  subscription/server stays as-is; the two products coexist in one org with separate
  billing lines (the pricing page and ESO docs both emphasize they are different products).
- **Caveat:** the BSM Free-tier limits are Bitwarden-cloud marketing figures and can change;
  pin the decision as owner input I-1, and note that the lab's current org may or may not
  already have Secrets Manager enabled — that is exactly what I-1 asks.

### Adapting Phase 1 to the existing Password-Manager path (the alternative)

ESO documents the PM integration as exactly the lab's webhook pattern
(<https://external-secrets.io/latest/examples/bitwarden/>), and its store menu now includes a
**`bitwarden-ssh` store reading `sshKey.privateKey/publicKey/keyFingerprint`** — which fits the
runbook's "Ed25519 private key for mcp-dev/mcp-admin" secret directly (attachment + login +
custom-field stores cover the rest). Key facts for the isolation requirement:

- `bw serve` has **no authentication**; the isolation boundary is (a) which vault the logged-in
  bw account can read and (b) NetworkPolicy scoping (ESO's example says the netpol "is what
  restricts access to bw serve, so deploy it"). The lab today runs ONE bw-cli with ONE login →
  every consumer can read every item that account sees.
- Therefore "warpgate-dev must not read warpgate-admin" on the PM path = **separate vaults +
  a second bw-cli deployment logged in as an account that only has the dev vault**, with its
  own SecretStores + NetworkPolicy. Doable with existing chart machinery (the chart already
  renders stores into `$.Values.namespace`, so two releases of it in two namespaces is the
  natural shape), at the cost of one more Bitwarden login credential to manage.
- Upgrade gotcha to record: **bw CLI ≥ 2026.6.0 adds a Host-header allowlist** — `bw serve
  --hostname 0.0.0.0` then 403s webhook stores (`Blocking request with disallowed Host`);
  use `--hostname all`. The lab's pinned `bw-cli:2025.1.2` predates this; any bump must set it.

### Recommendation-shaped implication (no decision here)

Both paths are real. BSM-on-cloud-Free = the runbook's Phase 1 essentially as written (SDK
server + certs + machine tokens), free, but adds the BSM product dependency at its tier limits
and a hard SDK-server/single-point failure mode. PM path = zero new Bitwarden products and one
extra bw-cli+vault isolation rig instead. The planner should put this exact trade in the
batched question round as I-1's two concrete options.

## Ask 4 — ntfy + ToolHive auth ground

### ntfy

- **Current stable v2.38.4** (2026-12-08) —
  <https://github.com/binwiederhier/ntfy/releases/tag/v2.38.4>.
- **All four expected `server.yml` keys are real** (config docs,
  <https://docs.ntfy.sh/config/>): `base-url` (external URL), `cache-file` (message cache
  SQLite), `auth-file` (auth/ACL SQLite, "if set, enables auth"), `auth-default-access` —
  values `read-write` (default), `read-only`, `write-only`, **`deny-all`**, and the docs say
  verbatim "If you are setting up a private instance, you'll want to set this to `deny-all`".
  New since older docs reads: `database-url` (PostgreSQL backend — then the three *-file
  options must NOT be set; db-url also enables auth implicitly, still defaulting to
  read-write ⇒ keep `deny-all`). A single-node k8s deployment with a PVC + SQLite
  (`cache-file`+`auth-file`) matches the runbook exactly.
- **Users/tokens**: declarative `auth-users` (`user:<bcrypt-hash>:role`) + `auth-access`
  (`<user>:<topic>:rw|ro|wo`) entries in `server.yml`, or the on-server CLI `ntfy user add` /
  `ntfy access` / `ntfy token add`. The runbook's publish-only service user + per-approver
  read-only users = `auth-access: ["approver1:warpgate-dev-approvals:ro",
  "approvals-svc:warpgate-dev-approvals:rw"]`-style entries with `deny-all` default. Note
  `enable-login` only matters for the web UI.
- **Message size**: now a setting, `message-size-limit`, "max size of a message body";
  ">4K are not recommended, largely untested… If FCM and/or APNS is used, the limit should
  stay 4K". So the runbook's "find the limit, truncate over it, add a view action to the
  confirm page" design is right and the limit should stay 4096.
- **Actions** (<https://docs.ntfy.sh/publish/>): `http` action supports `method`,
  `headers.*`, `body=` and **`clear=true`** (short form `http, <label>, <url>[,
  method=POST][, body=…][, clear=true]`); `view` action real. So dev-path POST-with-JSON-token
  buttons and admin-path view-plus-deny are both expressible.
- **iOS**: `upstream-base-url` (+ optional `upstream-access-token`) forwards a **poll request**
  containing the topic name and message ID to the upstream (e.g. ntfy.sh) which triggers the
  APNS push; **the message body stays on the lab server**. Without it, iOS delivery is delayed
  (docs: hours worst case, 20–30 min typical while the app lives). This is precisely the
  disclosure the runbook says to read before enabling. **Issue #1728 verified**: "iOS app:
  action buttons with `clear:true` do not dismiss the notification on tap"
  (<https://github.com/binwiederhier/ntfy/issues/1728>) — the already-spent-token second tap
  must stay harmless (runbook contract satisfies this).

### ToolHive v0.80.0 (lab-served version; CRD group `toolhive.stacklok.dev/v1beta1`)

Sources: `cmd/thv-operator/api/v1beta1/mcpoidcconfig_types.go` and `mcpserver_types.go` at tag
`v0.80.0`.

- **`MCPOIDCConfig.spec.type` is an enum of exactly two sources**:
  `kubernetesServiceAccount` (fields: `serviceAccount`, `namespace`, `issuer`, `jwksUrl`,
  `introspectionUrl`, `useClusterAuth`) or `inline` (fields: `issuer`, `jwksUrl`,
  `introspectionUrl`, `clientId`, `clientSecretRef`, `caBundleRef`, `jwksAuthTokenPath`,
  `jwksAllowPrivateIP`, `protectedResourceAllowPrivateIP`, `insecureAllowHTTP`), with CEL
  rules forcing the matching block. Configs are **namespace-scoped and referenceable only by
  MCPServers in the same namespace** — plan accordingly against the repo's single-`default`
  convention. `kubernetesServiceAccount` is the ready answer for I-10's in-cluster option
  (Keycloak would be an `inline` config).
- **Per-MCPServer enforcement**: `MCPServer.spec.oidcConfigRef{name (required), audience
  (required — "MUST be unique per server to prevent token replay"), scopes, resourceUrl}`;
  `tokenHeader` is accepted only on VirtualMCPServer and rejected on MCPServer. An
  `externalAuthConfigRef` alternative exists. The operator's own doc comment verifies the
  runbook premise verbatim: *omitting `oidcConfigRef` (with no other auth) means "the proxy
  runs UNAUTHENTICATED … accepts every request that can reach its port"* — so Phase 7.3 is a
  real, enforceable gate, and only the new servers need the reference while the rest of the
  fleet stays open (the fleet-wide "temporarily disabled" posture is not violated — the
  `oidc:` blocks the lab commented out were per-server).
- **Transport**: `MCPServer.spec.transport` enum `stdio` (default) / `streamable-http` /
  `sse`; for stdio servers `proxyMode` (default **`streamable-http`**, also `sse`) wraps them
  behind the proxyrunner. So "use streamable-http" works whether the SSH MCP image is native
  streamable-http or stdio-wrapped; `proxyPort` default 8080, `mcpPort` configurable.
- v1beta1 is the live API group on the lab (EXPLORE), matching these type definitions.

## Contradictions found (and how to weigh them)

1. **Runbook chart pin 0.2.x vs live 0.3.0** — registry ledger + Chart.yaml win (runbook
   Hard rule 1 says so itself). Adopt 0.3.0 + 0.32.0; also set `setup.rdp/vnc: 0` explicitly.
2. **Runbook's `WARPGATE_ADMIN_TOKEN` story vs source code** — code wins: the token is inert
   without the unexposed CLI flag. Re-express Phase 3's admin-token rows as one user API
   token per instance stored in Bitwarden and used with `x-warpgate-token`.
3. Third-party directory said "latest 0.30.4" vs GitHub releases showing 0.32.0 — GitHub
   authoritative; stale aggregator.
4. kube-vip "acts on services without a class" could read as coexistence danger; the
   same page gates advertising on the IP annotation — safe, but the svclb-direction exclusion
   (lbpool label to a phantom pool) needs one live check before the plan depends on it.
5. BSM "cheapest at $6" third-party claims vs bitwarden.com's own Free tier — vendor page
   wins; the Free tier fits this deployment exactly (and that exactness is itself a risk to
   flag).

## Implications for the plan

- **Pin table update**: Warpgate chart `0.3.0`, image `0.32.0` (no `v`, prefer digest), ntfy
  `v2.38.4`, kube-vip `v1.3.2` (if Option A). ToolHive stays 0.80.0 (live), ESO 2.15.0 (live),
  CNPG 1.31.0 (live).
- **Phase 3 values shape is knowable now** — the plan can write the warpgate values files
  concretely: `setup.enabled`, `setup.envFromSecret` (admin password + DB-URL var),
  `setup.databaseUrl: "$WARPGATE_DB_URL"` (or embedded `$VAR`), all listener toggles incl.
  rdp/vnc, `data.pvc` decision explicit w/ rationale, top-level `envFromSecret` for
  `WARPGATE_ENCRYPTION_KEY`, `service.type` + per-instance `service.ports` differing by 1
  (2222/2223) *if* Option A is rejected, `tls_cert_secret` for GitOps-rendered installs,
  `config_env_var_replace` if overrides_config is used. Drop every WARPGATE_ADMIN_TOKEN row;
  replace with a user API token + the GitOps sync/API calls through `x-warpgate-token`.
- **Phase 3 config step gains a concrete script**: seed known-hosts via `POST
  /@warpgate/admin/api/ssh/known-hosts` (admin API, `ConfigEdit`) per instance, fingerprints
  verified out-of-band (I-13).
- **Phase 1 forks into two plan-time options** (BSM-Free vs per-vault PM/bw-cli), both with
  concrete prerequisites listed above; the ESO `bitwarden-sdk-server.enabled=true` install
  additionally requires the lab's ESO wrapper chart to gain that subchart toggle (it wraps
  external-secrets — the subchart value must be exposed in `charts/external-secrets-bitwarden`).
- **Phase 4 (I-3/I-4) is one decision**: kube-vip-vs-relax-vs-proxy — put it in the batched
  question round with the Option A/D/E trade-off above; Option A also *preserves client source
  IP* for SSH ingress (no proxy needed; VIP → pod) which serves the runbook's Phase-4.1
  audit requirement, with `externalTrafficPolicy: Local` already mandated by the egress
  feature.
- **GitOps story holds**: ConfigMap-mounted local-directory source (GitOps docs), full-state
  sync via `POST /@warpgate/admin/api/gitops/sync`; admin roles must grant `GitopsManage`
  (+ `SshKeys*` if managing keys) on v0.32.0.
- **The plan-question batch should merge I-3 and I-4** and phrase I-1 as two named options;
  I-8 (iOS?) decides ntfy `upstream-base-url`; #1728/`clear:true` needs no design change.

## Open questions (for coord / the batched round)

1. Owner's choice on kube-vip adoption (Option A) vs a hand-rolled egress proxy (D) vs
   dropping the address pins (E) — and, for A/D, two reserved LAN IPs per cluster.
2. Owner's I-1 answer: enable BSM Free on the existing cloud org (exact-fit tier limits), or
   stay Password-Manager with a second vault + bw-cli instance?
3. Which cluster hosts the bastions (EXPLORE's infra-vs-dev ambiguity) — changes every IP
   above and the sshd pins.
4. Live-verify: does k3s ServiceLB leave a pool-labelled Service fully inert (no hostPort pod,
   and ideally no/ignorable status) so kube-vip can own it? (one scratch LoadBalancer Service
   + `kubectl get svc/ds -n kube-system`, human/kubectl or a debug pod needed.)
5. Warpgate's minimum supported PostgreSQL version remains undocumented — pin CNPG PG17 and
   record Phase-3 migration success as the evidence (runbook already prescribes this).
6. BSM Free-tier limits (2 users / 3 projects / 3 machine accounts) verified on the vendor
   pricing page as of 2026-12-16; confirm they still match at Phase-1 time before building
   on them.

## Adjacent (found in passing, not core asks)

- The chart bundles its own single-instance PostgreSQL (`postgresql.enabled`, `postgres:17-alpine`)
  and supports `postgresql.passwordSecret` for render-only CD (the runbook's ESO/ArgoCD model
  must set it — the chart's "generate a password per sync" trap is explicitly documented).
- Chart 0.3.0 renders the config into a ConfigMap when an external DB is used — check rendered
  ConfigMaps contain no secrets in the aislop/review pass (the DB URL arrives via `$(VAR)`
  expansion at pod start, not into the ConfigMap, but verify).
- `httpRoute` (Gateway API) and `extraObjects` exist as values; the repo already has a
  Gateway-API precedent on infra for git-ssh, so the chart's native ingress vs the repo's
  `generic-ingress.yaml` pattern is a plan-style choice, both supported.
- The kube-vip docs' egress page has a dedicated "Using the Calico CNI" troubleshooting note
  under egress — for Flannel (lab) nothing suggests an issue, but it confirms the feature is
  CNI-sensitive; soak-test before depending on it (already implied above).

RESULT
status: DONE
chunk: research
files_changed: [.agents/plans/2026/2026-12-ad-252-feat-warpgate-implementation/RESEARCH.md, .agents/skills/storm/storm-runs/warpgate-two-bastion-k3s-deployment-feasibility-helm-chart/perspectives.md, .agents/skills/storm/storm-runs/warpgate-two-bastion-k3s-deployment-feasibility-helm-chart/sources.md, .agents/skills/storm/storm-runs/warpgate-two-bastion-k3s-deployment-feasibility-helm-chart/contradictions.md, .agents/skills/storm/storm-runs/warpgate-two-bastion-k3s-deployment-feasibility-helm-chart/raw/warpgate-chart-ground-truth.notes.md, .agents/skills/storm/storm-runs/warpgate-two-bastion-k3s-deployment-feasibility-helm-chart/raw/k3s-egress-lb-networking.notes.md, .agents/skills/storm/storm-runs/warpgate-two-bastion-k3s-deployment-feasibility-helm-chart/raw/eso-bitwarden-product.notes.md, .agents/skills/storm/storm-runs/warpgate-two-bastion-k3s-deployment-feasibility-helm-chart/raw/ntfy-toolhive-auth.notes.md]
commands_run: [get_card_details(dev-boards) => pass; storm_run.py init/merge => pass; searxng searches (4 asks) => pass; webfetch GH docs/releases/chart sources => pass; GHCR token+tags/list + manifest probes (0.32.0 200, v0.32.0 404) => pass; raw.githubusercontent reads (values.yaml, Chart.yaml, _helpers.tpl, deployment.yaml, run.rs, encryption.rs, known_hosts_*.rs, db/mod.rs) => pass; sparse git clone of warp-tech/warpgate + greps => pass; k3s servicelb.go fetch+grep => pass; GH API releases/issues (warpgate v0.32.0+chart-v0.3.0, kube-vip v1.3.2, ntfy v2.38.4, #3071/#2598/#950/#2857/#1728) => pass; docs.rs sqlx 0.9.1 PgConnectOptions => pass; toolhive v0.80.0 CRD types fetch+grep => pass; docs.ntfy.sh config/publish key greps => pass]
deviations: ran the STORM interviews inline in this session (no subagent fan-out available to a subagent); intermediate trail lives under .agents/skills/storm/storm-runs/warpgate-.../ instead of only chat; no outline.md/report.md written — RESEARCH.md in the ticket folder is the report of record per the role contract.
friction: searxng web_url_read 404'd on some ntfy doc URLs (section anchors differ) — resolved by offset-paging the full pages and grepping; grep.app blocked by Vercel checkpoint — resolved with a sparse blobless clone of the warpgate repo for authoritative code greps.
open_questions: (1) kube-vip adoption vs relax-vs-proxy for I-3/I-4 (merged, one owner decision); (2) I-1 fork BSM-Free vs second-vault bw-cli PM path; (3) infra-vs-dev cluster choice (from EXPLORE, unchanged); (4) live-verify svclb phantom-lbpool inertness; (5) Warpgate min PG version still undocumented (pin 17).
next_suggested: plan stage with the placeholder directive, seeding the batched question round with the five open questions above; chart values for Phase 3 can now be drafted verbatim from the Ask-1 table.
