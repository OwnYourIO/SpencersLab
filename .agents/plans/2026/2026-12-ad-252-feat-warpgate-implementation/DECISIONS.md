# Decisions

Append-only. Newest at the bottom. Format: date, who (plan|coord|human), decision,
alternatives rejected, why.

## Conventions

- Charts are app-template bundles (nested under `app-template:`, no parent-side
  `templates/common.yaml` loader, no top-level workload keys, hand-written
  `existingClaim` PVCs). The upstream `helm-bjw-s-chart` Quick-Start shape is the documented
  mislead this repo overrides — see `skills/helm-chart-creation` ANTI-HYBRID.
- Wrapper charts exist for upstream products (`charts/erp-next` HTTP dep, `charts/hivetools`
  and `charts/forgejo` OCI deps). A component that owns its workload does not also carry
  app-template.
- `charts:` entries may set `namespace:` (default `default`) and the ApplicationSet passes it
  to Helm as the `namespace` value with `CreateNamespace=true`
  (`charts/base/templates/appset-charts.yaml`) — the mechanism every per-instance namespace in
  this plan rests on.
- `appName` is injected as a Helm parameter, so one chart rendered under two `charts:` keys
  with `chart: <name>` can derive its instance identity from `.Values.appName`.
- Secret UUIDs are `OVERRIDE_VIA_CUSTOM_VALUES` sentinels in `charts/`/`services/`, real UUIDs
  only in `custom-values/infra/prod-values.yaml`. Non-secret identifiers (org id, project id,
  IPs) are plain values — a sentinel for them would be noise.
- Validation runs with `export PATH=$HOME/.local/bin:$PATH` (helm lives there); pytest runs per
  directory; `aislop` runs via `npx`. No docker daemon: container builds are CI-deferred.
  `shellcheck` is **not** installed in agent sessions (measured 2026-12-16) — `bash -n` plus a
  self-test mode locally, shellcheck on the CI/operator leg.
- Shared charts (`charts/external-secrets-bitwarden`, `charts/hivetools`) render on 9+
  clusters: additions are list-driven and default-inert, and "renders nothing with defaults"
  is an acceptance criterion with a test, not a hope.

## Decisions

- 2026-12-16 plan: **cluster = infra** (10.0.77.59), from the card's Services `infra` check,
  over the `Bucket: Dev Env` label. **[SUPERSEDED the same day by the owner round: gpu.]** Alternatives rejected: dev (it hosts the Coder workspaces
  that are the *consumer*, not the bastion; and infra owns ESO, CNPG, Keycloak and the
  SeaweedFS S3 the runbook needs). Q1 puts it to the owner because every IP and host name
  moves with the answer.
- 2026-12-16 plan: **adopt kube-vip (ARP mode, per-service VIP + `kube-vip.io/egress`) as the
  single mechanism answering I-3 and I-4 together** **[NOT ADOPTED — owner answer 2 takes the
  runbook's shared-egress fallback; see D-7 and the owner-round block]**, installed as a repo chart into
  `kube-system` on this cluster only. Alternatives rejected: MetalLB (gives the IPs but no
  egress rewrite), Cilium/Calico egress gateway (needs a CNI swap on a live cluster),
  hand-rolled secondary-IP SNAT or a hostNetwork egress proxy (bespoke glue, still needs two
  reserved IPs), `service.externalIPs` (removed in Kubernetes 1.36, which both clusters run),
  and cluster-wide `--disable=servicelb` (this cluster's Traefik rides ServiceLB).
- 2026-12-16 plan: **Bitwarden Secrets Manager Free on the existing cloud org** as the secrets
  product, delivered as a default-inert addition to the lab's ESO wrapper. Alternatives
  rejected: staying Password-Manager-only (needs a second vault plus a second `bw-cli`
  instance per isolation domain, and PM machine accounts are a paid-plan feature, so the
  "free" advantage is unproven), self-hosted BSM (Enterprise-only), and a parallel second ESO
  install (two operators in one cluster).
- 2026-12-16 plan: **isolation lives in three places at once — namespace, database, and
  pod-selector NetworkPolicy** — and no isolation claim rests on a NetworkPolicy alone,
  because kube-router enforcement on flannel is unproven here (the repo says so in
  `services/infra/prod/templates/netpol-mcp-global-forgejo.yaml`). The netpols are belts.
- 2026-12-16 plan: **exactly one chart (`charts/warpgate-ns/`) renders `kind: Namespace`
  objects.** Alternatives rejected: per-component namespace objects (four owners of one
  object class under `prune: true`) and hand-created namespaces (not GitOps; kept as the
  `createNamespaces: false` fallback).
- 2026-12-16 plan: **each namespace issues its own certificate** from the lab's
  `letsencrypt-prod` ClusterIssuer, with the Cloudflare solver token replicated in by
  ExternalSecret. Alternatives rejected: copying `default`'s `cluster-wildcard-cert` across
  namespaces with an ESO Kubernetes-provider store (a second store type and a cluster-scoped
  read for one secret) and exposing the admin UIs on the SSH VIP without TLS.
- 2026-12-16 plan: **the GitOps desired state reaches Warpgate through
  `POST /@warpgate/admin/api/gitops/sync` from a PostSync Job**, not through a ConfigMap
  mounted into the Warpgate container, because the official chart exposes no volume knob —
  re-verified by C09 before writing (see D-2).
- 2026-12-16 plan: **the approval service, the SSH MCP server and the seed script are Python**;
  the seed Job rides the `warpgate-ssh-mcp` image for its OpenSSH tooling. Alternatives
  rejected: Go (no toolchain in agent sessions, so nothing could be compiled or tested here),
  a third container for the seed job, and reusing the approvals image for the seed (two
  unrelated concerns coupled for no gain).
- 2026-12-16 plan: **target-side artifacts live in `scripts/warpgate-target/`** and the
  `.rulesync/rules/overview.md` `scripts/` bullet is widened in C12. Alternatives rejected: a
  new top-level `targets/` directory for five files, and `containers/` (these are not images).
- 2026-12-16 plan: **unit tests accompany the new code** (chart suites under `charts/<name>/tests/`,
  container suites under `containers/<name>/tests/`, repo validators under
  `tests/ad-252-feat-warpgate-implementation/`). This extends the repo's "validation means
  `helm lint`/`template` + greps" rule rather than replacing it: the runbook's Phase 5 gate
  explicitly demands unit coverage for the approval contract, and this repo already ships
  in-container pytest suites (`containers/forgejo-host-runner/tests/`).
- 2026-12-16 plan: **the OpenCode MCP/permission config is delivered as a documented snippet**,
  not written into `.opencode/opencode.jsonc`. Reasons: the runtime the runbook targets is the
  owner's OpenChamber (its config is the machine-local file, which AGENTS.md makes owner-owned),
  and a project-config change would put an approval-gated production path and its bearer tokens
  into every pipeline session in this repo. Q9 puts the alternative to the owner.
- 2026-12-16 plan: **12 chunks, 6 waves**, ordered along the runbook's phase spine (secrets →
  network → components → configuration → exposure → docs) rather than by file type, so each
  chunk's gate is the runbook's gate for that phase. Only wave 1 is genuinely parallel; C11
  waits on C10 because the host key it pins is the one C10 exports, and a chain that long is
  the honest shape of a deployment whose phases gate each other. After the owner round C02
  changed shape (a contract and a record, not a chart) and C01 gained the gpu ESO upgrade, but
  the chunk count and the wave shape held.

### Deviations from the runbook (log opens here; C12 mirrors it into `.agents/notes/`)

- **D-1** Phase 0 step 2: the namespaces `external-secrets`, `cnpg-system` and
  `toolhive-system` are not created — ESO (gpu: 0.19.1, bumped by C01), CloudNativePG
  (1.31.0) and ToolHive (0.80.0) already run in `default` on this cluster. A parallel install
  would give the cluster two competing operators. *(accepted, owner answer 4)*
- **D-2** Phase 3 step 5 / GitOps: no `WARPGATE_ADMIN_TOKEN` (inert without the CLI flag the
  chart cannot pass — RESEARCH Ask 1) and the desired state synced through the admin API
  instead of a mounted directory. Human-facing replacement: one endpoint-scoped user API
  token presented as `x-warpgate-token`. *(accepted, owner answer 4)*
- **D-3** Naming: releases are `gpu-warpgate-admin` / `gpu-warpgate-dev` (this repo's
  `<service>-<appName>` rule) and the approval namespace is `warpgate-approvals`, not
  `approvals`; `warpgate-admin`/`warpgate-dev`/`ntfy` keep the runbook's namespace names.
  *(accepted, owner answer 4)*
- **D-4** Phase 7: `ssh-dev`/`ssh-admin` run in `default` on the shared ToolHive platform, not
  in `mcp-admin`/`mcp-dev` namespaces; their isolation is pod-selector NetworkPolicy, the
  in-cluster-only endpoint and one key each. Widening hivetools for per-entry namespaces is a
  nine-cluster platform change. *(accepted, owner answer 4)*
- **D-5** **VOID.** kube-vip's host-network privileges were recorded here as a deviation; the
  owner's answer 2 does not install kube-vip, so nothing to void. *(voided 2026-12-16)*
- **D-6** Pins: Warpgate chart `0.3.0` with app `0.32.0` (the runbook's `0.2.x` is stale; the
  registry ledger and `Chart.yaml` win under hard rule 1), ToolHive `0.80.0` (live, above the
  0.77.0 floor), ESO bumped on gpu to the fleet's `2.15.0` wrapper, CNPG `1.31.0` (live, as
  pinned), CNPG database image `17.5-19-bookworm` (owner answer 13).
- **D-7** Phase 4 / Phase 6: **one shared egress address, not two** (owner answer 2). Targets
  pin `10.0.22.205` — the gpu node address — for both paths, so the address check refuses every
  other source but no longer tells the dev path from the admin path. The runbook's own
  Unverified-items row for Phase 4 names exactly this fallback. Compensation: per-instance
  client keys, per-instance Unix accounts, separate databases, NetworkPolicies.
- **D-8** Phase 2 step 4 / T-16: **no backups at all** (owner answer 10). No Barman Cloud
  plugin, no `ObjectStore`, no `ScheduledBackup`. Warpgate's users, targets, keys and session
  records exist only on one `local-path` PVC on one node; recovery is a re-install plus a
  GitOps re-sync and a re-roll of the target `authorized_keys`.
- **D-9** Phase 3: the two SSH listeners are `10.0.22.205:2222` (admin) and `10.0.22.205:2223`
  (dev), not both on 2222. Klipper ServiceLB binds a hostPort per Service and offers no address
  pool, so two Services cannot claim the same port on one node.
- **D-10** Scope addition forced by answers 1 + 3: **C01 upgrades gpu's ESO** from the stale
  `external-secrets:v0.19.1` (pinned `external-secrets-bitwarden 1.0.10`, still pulled from the
  retired `ownyourio.github.io` chart registry) to the fleet-current forge-published wrapper,
  because BSM has no provider to speak and no SDK-server to mount without it. 33
  ExternalSecrets and 4 SecretStores on gpu cross that bump; it is gated by C01 AC8 and owned
  by leg O-2.
- **D-11** Phase 7: the agent identity is a **dedicated `openchamber-mcp` ServiceAccount**
  rather than the identity the OpenChamber runtime uses today (the live gpu read shows the
  Coder workspace pod running under `default` in namespace `default`). Gating on `default`
  would admit every other pod there, so the SA is created by C11 and the runtime is pointed at
  it by leg O-8.
- **D-12** Phase 4 step 4: "the agent host has no route to any target on TCP 22" cannot be
  enforced the way the runbook assumes, because answer 9 put the agent **inside** the cluster:
  the OpenChamber runtime shares the bastions' egress address (`10.0.22.205`) and lives in
  `default`, which carries no default-deny and cannot get an allow-list egress policy without
  breaking the workspace's legitimate traffic (the forge, container registries, the inference
  endpoints). The control therefore is credential absence — no SSH key, no agent socket, no
  Warpgate credential in the runtime (O-8), and the targets accept only the exported Warpgate
  client keys, so a key generated inside the workspace is refused outright — plus the NetworkPolicies
  on the bastions and the MCP pods. O-3 records the observation; this line is where the weaker
  control is admitted rather than glossed.

## Decisions — owner round 2026-12-16 (these supersede the plan-time guesses above where they differ)

- 2026-12-16 human: **cluster = gpu**, overriding both the card's Services `infra` tick and the
  plan's infra best guess. Supersedes the 2026-12-16 plan entry that chose infra. Every wiring
  path in C01..C12 moves to `services/gpu/prod/values.yaml` + `custom-values/gpu/prod-values.yaml`;
  the four HTTP surfaces become `*.gpu.spencerslab.com`. The card's checklists stay as the owner
  set them.
- 2026-12-16 human: **no egress-split or VIP mechanism** (answer 2). Supersedes the plan-time
  kube-vip decision and retires the `charts/kube-vip/` deliverable; C02 becomes the exposure and
  egress contract (`10.0.22.205`, ports 2222/2223, `externalTrafficPolicy: Local`) and the record
  of the live reads that force it. MetalLB, Cilium/Calico and `service.externalIPs` stay
  rejected as before, now for a different reason: the owner declined the split, not because the
  tools were weak.
- 2026-12-16 human: **BSM Free on the existing org, second vault rejected** (answer 3). The plan
  keeps its BSM design and inherits D-10's ESO upgrade as the price.
- 2026-12-16 human: **all deviations accepted** (answer 4), with D-5 becoming moot.
- 2026-12-16 human: **OpenChamber runs in-cluster** and ToolHive is guarded by an
  `MCPOIDCConfig` of type `kubernetesServiceAccount` with a unique audience per server
  (answer 9). Supersedes the plan-time Keycloak-for-MCP guess and the "snippet for the
  workstation" delivery shape: the two servers get `noIngress: true`, C11 creates the gateable
  SA, and C12's snippet is mounted into the in-cluster runtime. Keycloak stays the issuer for
  *Warpgate human-admin SSO* only — the two OIDC uses are deliberately separate.
- 2026-12-16 human: **no backups** (answer 10 → D-8), **OIDC SSO for one human admin per
  instance** (answer 11 → C09 configures `sso_providers` with `provider.type: custom` against
  the infra Keycloak realm `SpencersLab`, `match_by: subject`, the built-in admin unused, and
  the client secret reaching Warpgate through `config_env_var_replace` from a Secret so no
  secret lands in a ConfigMap), **PG 17.5-19-bookworm** (answer 13), **owner-run live checks
  with the `pss:` values escape hatch** (answer 12), **two sample targets and a two-entry sudo
  sample** (answers 5, 6), **LAN hosts with no proxy-remote leg** (answer 7), **LAN/VPN
  approvers with one iOS device and the ntfy upstream off** (answer 8).
- 2026-12-16 plan: the plan is **approved on these answers** (the card's HITL set is
  `Deployment` only, so there is no separate approval pause) — `STATE.json` carries
  `plan_status: approved` with the answers recorded beside it.

## Conventions the gpu scout added (live reads, 2026-12-16)

- gpu is **single node**: k3s `v1.36.5+k3s1`, node address `10.0.22.205`, Flannel vxlan,
  podCIDR `10.42.0.0/24`, `local-path` (default) and `seaweedfs-storage` storage classes, and
  Klipper **ServiceLB is the only LoadBalancer implementation** (one `LoadBalancer` Service in
  the whole cluster: `traefik`, at the node address). No kube-vip, no MetalLB, and Kubernetes
  1.36 removed `service.externalIPs` — so a Service gets the node address and a hostPort, which
  is why the two bastions differ by port (D-9) and share one egress address (D-7).
- gpu's platform: CloudNativePG operator `1.31.0` (chart `0.30.0`) with six healthy Clusters in
  `default`; cert-manager `v1.19.3`; ToolHive operator `v0.80.0` with 16 `MCPServer`s and
  per-server `-sa`/`-proxy-runner` ServiceAccounts; Coder `2.40.2`, whose workspace pods (labels
  `app.kubernetes.io/name=coder-workspace`, `com.coder.resource=true`) run in `default` under the
  `default` ServiceAccount — that is the in-cluster OpenChamber runtime of answer 9.
- gpu's ESO is the outlier: controller and webhook images `external-secrets:v0.19.1`, pinned via
  `external-secrets-bitwarden: version 1.0.10` from the **retired** `ownyourio.github.io` chart
  registry, while infra runs `2.15.0` from the forge registry. 33 `ExternalSecret`s and 4
  `SecretStore`s live behind it. Its CRDs already serve `external-secrets.io/v1` and carry a
  `bitwardensecretsmanager` field; the controller is the constraint (D-10).
- Warpgate SSO (answer 11) is **config-file territory**: `external_host`,
  `sso_providers[].provider.type: custom` with `issuer_url`, `client_id`, `client_secret`,
  `match_by: subject` (v0.31.1+), and the fixed redirect path `/@warpgate/api/sso/return`.
  Because it is config, the client secret rides `config_env_var_replace` from a Secret — never a
  value in the rendered ConfigMap.
- EXPLORE never scouted gpu (it read infra and dev). Anything in this plan naming a gpu version
  or address was read live on 2026-12-16 and is re-checked by dev before it ships.

## Deferred

- Renovate coverage of the two new image pins and the OCI chart pin: the calendar rule still
  tracks legacy ghcr names and OCI helm deps are untracked, so bumps are hand moves until the
  owner re-targets `renovate.json` (follow-up of the 2026-12-10 forge-only ruling).
- Fleet-wide re-enable of ToolHive OIDC: this ticket opts in exactly two servers; the rest of
  the fleet stays on the 2026-09 "temporarily disabled" posture.
- gpu's remaining ESO hygiene: the seat is pinned to the retired GitHub chart registry and
  several other gpu entries carry legacy pins. C01 fixes the one entry BSM forces; sweeping the
  rest is its own ticket.
- The namespace-scaffold pattern (chart-created `Namespace` objects) and per-namespace ACME
  certificates — both firsts here — are candidates for the `helm-chart-creation` references once
  they survive a deploy.
- Backups, if the owner reverses answer 10: the Barman Cloud plugin path would be the repo's
  first live plugin use and needs its own chunk, not a values flip.
- A per-instance egress split (kube-vip, or a dedicated NAT node), if the owner later wants the
  runbook's address-level dev/admin discrimination back.
- Automating ntfy user/token creation (it would put a token in a ConfigMap, which the secret rule
  forbids; the CLI leg stays with the operator).
- A second approver channel (e.g. email) — out of the runbook's scope; ntfy is the fixed decision.

## Coord additions

- 2026-12-17 coord: **C06 open question (b) rides to O-1 / the PR's Open questions block** — the
  `bitwardenIds.cert-manager-solver-token` leg now feeds two id spaces (the Password-Manager
  `bitwarden-login` store in `default` and C01's BSM `bitwarden-warpgate-shared` store across the
  four namespaces). C06 shipped the chunk's single-key shape; if O-1's BSM copy is not minted with
  id `0f8504eb-…`, the chart grows a second key + sentinel + custom-values leg (dev's
  recommendation: second key — mint-as-same-id couples two id spaces that were never meant to
  match). Not a replan trigger: the resolution is an O-1 owner act with a one-line chart delta
  behind it, recorded here so the PR's Open questions block carries it.
- 2026-12-17 coord: **service-user keypair store ruling (C10 open question 1)** — the
  `mcp-key` item is minted ONCE in the `warpgate-shared` project (`mcp-key-dev` / `mcp-key-admin`,
  per instance name) and BOTH readers point there: C10's seed-side ExternalSecret and C11's
  MCP-side ExternalSecret. The dev's per-instance-store reading is valid for the seed pod (its
  namespace) but C11's server runs in `default`, which C01's namespace conditions exclude from
  the instance stores — two per-instance copies would mean two different keypairs and a silently
  broken agent path. `warpgate-shared`'s consumerNamespaces already cover `default` and both
  warpgate namespaces, so one item serves both readers with no C01 change. Reversible: moving a
  BSM item between projects is an O-1 act; the chart delta is one store name per seat. Riders
  folded: C12's O-4 row gains the scoped-token endpoint list (ConfigEdit, UsersCreate, UsersEdit,
  AccessRolesAssign, AdminRolesManage, GitopsManage + `http.user_api_token_allowed_endpoints`);
  the host-key export gap (no v0.32.0 API route) rides the PR's Open questions as an O-7
  roster addition.
- 2026-12-17 human (owner, in-session): **easy-model directive** — C11 runs as launched
  (base cells), and once it is done every remaining role EXCEPT the final review routes to its
  `-easy` cell (`route:dev-easy`, `route:review-chunk-easy`, `route:test-easy`,
  `route:deploy-easy`); the final whole-plan review stays on `route:plan`. Supersedes the
  2026-12-16 Normal-models directive for the post-C11 launches only. Discovery-first stands: a
  parked `-easy` leg answers loud and the launch inherits with the fallback recorded, never a
  guessed id.

## Decisions — owner addendum 2026-12-18 (REPLAN; chunks C13–C20)

The owner's second brief is on file verbatim in **`HANDOFF-addendum.md`**. This section
records what that brief settles (so no chunk re-debates it), what the plan derived from
it, and what the live reads of 2026-12-18 closed out of its unverified list.

### Fixed by the addendum (rules, not proposals — §3 of the brief)

- **OpenBao is the SSH CA.** Only a Vault-compatible SSH engine can be called by
  unmodified Warpgate, and OpenBao is the MPL-licensed one. Rejected: HashiCorp Vault
  (licence), step-ca and OPKSSH (Warpgate cannot call them), static keys (no central
  revocation).
- **Two mounts, `ssh-dev` and `ssh-admin`, with separate CA keys**, so a dev certificate
  is invalid for `agent-admin` independently of any role configuration. Rejected: one
  mount with two roles.
- **Warpgate authenticates to OpenBao with its Kubernetes service account** — no stored
  credential in Warpgate. Rejected: AppRole (a static secret), a Keycloak-token proxy
  sidecar (untested with Warpgate, an added dependency for no added security).
- **Keycloak authenticates exactly one hop: agent → ToolHive MCP endpoint.** Rejected:
  PAM/SSSD on the targets (Warpgate, not the agent, is the SSH client).
- **The MCP-pod → Warpgate hop keeps its static key** — Warpgate accepts no SSH user
  certificate inbound. Rejected: per-command Warpgate tickets (moves the long-lived
  secret to an API token).
- **OpenBao is single node, Raft storage, static-key auto-unseal.** Rejected: three-node
  Raft; manual unseal.
- **Certificates carry one principal, no extensions, and `source-address` only if
  Warpgate accepts it.** Rejected: `force-command` in the certificate (the target's
  sshd `ForceCommand` already governs).
- **Token injection happens in a proxy beside OpenChamber.** Rejected: a long-lived
  bearer token in the environment.
- **Hard rules carried into the chunk gates**: no key removed from a target before the
  Phase 5 gate and the burn-in; no `dev-warpgate` backend/role/policy reaching
  `ssh-admin`; never auto-accept a host key; never add `permit-pty` or a forwarding
  extension to a role; revoke the OpenBao root token when configuration is done; one
  target at a time with a root session open and `sshd -t` before each reload; house
  conventions in every file, mirroring existing repo layout.
- **Non-goals** (fences on the whole addendum): no Keycloak in the Warpgate→OpenBao path;
  no replacement of the MCP-pod→Warpgate static key; no host certificates and no
  host-key-handling change; no target account provisioning from Keycloak; no change to
  the approval service, ntfy, `approve-exec` or the sudo rules; OpenBao serves these two
  SSH mounts and nothing else; no OpenBao HA.

### Owner answer 9 of 2026-12-16 is SUPERSEDED on the MCP-endpoint identity

- 2026-12-18 human (addendum): the ToolHive endpoints are guarded by **Keycloak**
  (client-credentials tokens, one client per path, audience `ssh-dev`/`ssh-admin`) with a
  **Cedar role gate**, not by `MCPOIDCConfig` type `kubernetesServiceAccount` with
  audiences `mcp-ssh-*`. `warpgate-sa` and the `openchamber-mcp` ServiceAccount are
  retired in C17's commit; leg O-7's token mints and O-8's token-env delivery are
  superseded by O-10..O-12. D-11 (the dedicated SA) becomes dated history, recorded not
  deleted. Warpgate's own human-admin SSO (answer 11) is untouched — the same Keycloak,
  a different purpose.

### Derived by the plan (each with its rejected alternative; all gated in a chunk)

- 2026-12-18 plan **D-A — the token proxy is its own pod per path, not a loopback
  sidecar.** The addendum's own custody clause ("a memory-backed file the account running
  OpenCode's shell tool cannot read … if that separation is impossible, stop and report")
  cannot be met inside the Coder workspace pod: the shell runs as uid 1000 with
  `fsGroup: 1000` (`charts/coder/coder-templates/kubernetes/main.tf:519-560`) and the
  kubelet projects Secret volumes root-owned in that group, so every mode a uid-1000
  sidecar can read is readable by the shell too. A separate pod per path keeps the secret
  out of the agent's pod entirely — strictly stronger — at the cost of the literal
  `127.0.0.1:8611`. Rejected: the sidecar with the clause knowingly unmet; a root-uid
  sidecar (the addendum requires non-root uid 1000); a workstation proxy (contradicts
  answer 9). Asked as A-Q1, built on the guess.
- 2026-12-18 plan **D-B — one proxy Deployment per path, not one process with two
  listeners.** The addendum's literal is a single proxy; splitting it means the dev proxy
  holds no admin credential, which is one of the addendum's own enforcement layers.
  Ports 8611/8612 survive the split. Rejected: the two-listener process (one compromise
  yields both paths' credentials). Asked as A-Q9.
- 2026-12-18 plan **D-C — the proxy image follows the repo's calendar-tag idiom**
  (`:main` + `pullPolicy: Always` with the named follow-up to the first `:yy.mm.N`, the
  C08/C11 precedent) rather than the addendum's "pinned by digest", because the fleet's
  build lane publishes calendar tags and Renovate can only follow a tag. Rejected: a
  digest pin that the lane's own ledger contradicts.
- 2026-12-18 plan **D-D — the unseal key arrives through a BSM `ClusterSecretStore`, not
  the addendum's namespaced `bitwarden-fields`/`SecretStore`.** That store exists only in
  `default` (`charts/external-secrets-bitwarden/templates/bitwarden-secret-store.yaml`
  renders into `.Values.namespace`) and cannot serve namespace `openbao`. Chosen: a
  fourth BSM project `openbao` → `bitwarden-openbao`, readable only from `openbao`, the
  mechanism C06 already uses across four namespaces. Rejected: a second `bitwarden-cli`
  deployment and per-namespace PM store in `openbao`; reusing `warpgate-shared` (kept as
  the fallback if the BSM Free tier caps at three projects — A-Q4).
- 2026-12-18 plan **D-E — the target drop-in is renamed to the addendum's name** and
  ships as two reviewed files (`…-migration.conf`, `…-agents.conf`) whose diff is pinned
  by a test to exactly the two `AuthorizedKeysFile` lines. Rejected: in-place `sed`
  surgery on a live sshd config; one templated file with commented alternatives; keeping
  `sshd-99-warpgate.conf` when the brief names `90-agents.conf` — nothing is installed
  yet (O-6 unrun), so the rename is free and the operator's path matches the brief.
- 2026-12-18 plan **D-F — the ToolHive leg stays plaintext in-cluster.** The addendum's
  "verifies TLS to Keycloak and ToolHive" is honoured wherever TLS exists: the Keycloak
  hop is https with system trust, the in-cluster proxy hop has no TLS (the shape every
  MCP server here runs, C11/C12). Rejected: inventing a TLS surface on the ToolHive
  proxies inside a ticket that does not own the platform.
- 2026-12-18 plan **D-G — the addendum's "dev and admin egress IPs" are one address.**
  D-7 stands: both paths egress `10.0.22.205`, so the `source-address` critical option
  cannot discriminate the paths — the sshd `Match … Address` block does that job, as the
  addendum itself concedes. Consequence: the option ships off by default (A-Q11) and the
  Phase 4 experiment is still run and recorded, because Warpgate's behaviour with an
  unrequested critical option is its own unknown.
- 2026-12-18 plan **D-H — the Keycloak objects ship as an operator-run script, not as
  GitOps objects.** This repo manages no Keycloak realm (no operator, no Realm CR;
  `charts/keycloakx` ships the product), so inventing a Keycloak-as-code surface would be
  a new platform inside a security ticket. The objects are committed as a script C13
  reviews and the operator applies by the method they choose (A-Q3).
- 2026-12-18 plan **D-I — `charts/openbao` is a wrapper chart and owns its CA chain.**
  The upstream chart owns the workload (the `charts/warpgate`/`charts/forgejo`
  precedent), and gpu has no internal CA issuer, so the namespace renders its own
  selfsigned → CA `Certificate` → CA `Issuer` → leaf chain instead of adding a
  cluster-scoped object to a shared chart. `fullnameOverride` pins the Service name to
  `openbao`, per the `bitwarden-sdk-server` precedent for a stable dial target (C14).
- 2026-12-18 plan **D-J — the token-proxy seats live in `default`.** Mirrors D-4 (the
  agent-path platform components already live there), and it is what lets the addendum's
  File 2 use the namespaced `bitwarden-login` store verbatim. Rejected: a new namespace
  (it would push the client credentials onto a BSM cluster store for no isolation gain
  over the netpol that already restricts the caller set).

### Closed out of the addendum's §12 / [NEEDS VERIFICATION] list by live reads on 2026-12-18

- Warpgate **does** expose secret backends through the admin API
  (`GET`/`POST /@warpgate/admin/api/secret_backends`, needs `ConfigEdit`, 409 on a
  duplicate) — so Phase 4 step 2 is a seed-Job call, not UI typing (C18).
- Warpgate's **GitOps schema supports certificate target auth** —
  `auth: {kind: certificate, backend, mount, role}` (upstream `gitops-schema.json`
  `SshTargetCertificateAuth` and the `every-field.yaml` fixture) — so the pilot flip is a
  values change (C18).
- The MCPOIDCConfig **private-CA field placement** is
  `spec.inline.caBundleRef.configMapRef.{name,key}`; only `issuer` is required, and
  `jwksAllowPrivateIP` exists and defaults to false — which matters because
  `login.spencerslab.com` resolves to **10.0.77.59** (C17).
- The **Cedar names** are `Action::"call_tool"`, `Tool::"<name>"`, `claim_<claim>`
  (`claim_roles`), deny-by-default, with `tools/list` handled by response filtering
  rather than as an action — so "permit listing tools" needs no third policy (C17).
- **`hivetools` already maps `authz` → `spec.authzConfig`**, so the Cedar gate is
  gpu-seat values with zero change to the nine-cluster chart (C17).
- **OpenBao chart 0.30.9 / app v2.7.4** is the newest published pair, read from the
  upstream index in this session — the addendum's pin, and above the GHSA-xjrm-7q3h-qvj3
  floor (C14).
- The **static seal stanza** is `seal "static" { current_key_id, current_key =
  "file://…" }` (32-byte key, `previous_key*` for rotation, keys read at startup — a
  rotation is a config change plus a restart) (C14).
- Warpgate certificate facts: v0.30+ (#2734, #2185); `allow_user_key_ids` is required
  because Warpgate always sets the key ID; `max_ttl` must be ≥ 5m; the issued key ID is
  `warpgate:<user>:<session>` (C15, C18).
- The upstream **Warpgate chart always sets `serviceAccountName`** and ships
  `volumes`/`volume_mounts`/`extraObjects`, so the SA identity and the CA mount are
  values, not a fork (C18).
- **No `sshd` binary in agent sessions** (measured), so V-7 stays an operator leg through
  a `check-sshd` mode and the repo-side leg is the text shape (C19).
- **`build-containers.yaml` needs no change for a new image** — per-directory detection
  plus the enumerated `PUSH_CONTAINER_<NAME>_*` fleet (C16).
- Still open, each named in its chunk: the Bitwarden product/provider behind the
  existing stores (A-Q4), Keycloak 26.8 attribute spellings (C13), existing-proxy
  viability (C16's `EVALUATION.md`), OpenCode `oauth: false` on the runtime's version
  (O-12), the chart's single-node Raft field names (A-Q10 — CLOSED 2026-12-18 by C14's
  `helm show values` 0.30.9 read: `server.ha.enabled/replicas/raft.*` verified, no
  stop-and-report needed), `{{ .secretKey }}` rendering
  (graded by a chart test), the sign-path `create` vs `update` capability (both granted,
  C15), the API-server address and port for OpenBao's egress (node address chosen, C14),
  Warpgate's private-CA trust mechanism (C18's stop-and-report rung), the sign-request
  fields Warpgate sends (the Phase 4 step 6 observation), the per-user source-restriction
  field name (C18), and the expected error strings of §10 (evidence rows).

### Model directive for the addendum (owner, 2026-12-18, in-session)

- Planning and the final whole-plan review run on the **regular cells** (`route:plan`);
  every other role runs its **`-easy`** cell (`route:dev-easy`, `route:test-easy`,
  `route:review-chunk-easy`, `route:deploy-easy`, and the research cell's `-easy` twin if
  one is published). This amends, and for C13–C20 replaces, the 2026-12-17 note. The
  discovery-first law is unchanged: a parked `-easy` leg answers loud and the launch
  inherits with the fallback recorded, never a guessed id.

## Coord additions (addendum waves)

- 2026-12-19 coord: **C24 version contradiction ruled — option (c)**. A-Q21 + Files-in-scope say the merged chart re-vendors app-template 5.4.0; AC3's identity harness (captured at 5.0.1, compares all labels incl. `helm.sh/chart`) reddens the approvals + both proxy role seats on the version label alone (measured: the ONLY diff is `app-template-5.0.1` → `app-template-5.4.0`). Ruling: SHIP 5.4.0 per the owner ruling, and route the one-line harness normalization (strip/normalize `helm.sh/chart` in `c24_identity.project()`) to the test session in the same round — the label is metadata, not workload identity, and AC3's own ntfy exception already sanctions this diff class. Rejected: (b) keep 5.0.1 (violates the explicit owner ruling); (a) ship 5.4.0 and accept the reds un-normalized (leaves the gate red). The dev's full implementation design is version-independent apart from the vendored tgz + Chart.yaml pin.

- 2026-12-18 coord: **C14 netpol/CronJob tension ruled — option (a)**. The snapshot CronJob
  (namespace `openbao`, C15's auth-role binding) dials `openbao.openbao.svc:8200`, and AC5's
  egress set {53/UDP, 53/TCP, 6443} denies its first run. The chart gains ONE egress leg:
  TCP 8200 restricted to same-namespace pods (the dev picks the pod label that matches the
  upstream StatefulSet's pods, verified against the render). AC5 and its test arm are amended
  to the four-leg set. Rejected: (b) ship as-is and let O-11 discover it — a knowingly broken
  first run; (c) move the CronJob out — breaks C15's binding. Reversible: one leg + one test
  arm.
- 2026-12-18 coord (recording C19's dev record, which it could not write): **the D-E rename
  landed** — `sshd-99-warpgate.conf` is renamed to the addendum's `90-agents` name and split
  into `sshd-90-agents-migration.conf` (AuthorizedKeysFile `/etc/ssh/authorized_keys/%u` in
  the two address-matched blocks) and `sshd-90-agents.conf` (final state, `none`), installed
  at `/etc/ssh/sshd_config.d/90-agents.conf`; the two states' diff is pinned by test to
  exactly the two AuthorizedKeysFile lines. Nothing was installed on any target (O-6 unrun),
  so the rename is free. `approve-exec` line 5's comment still names the old file — the t28
  sha256 pin forbids touching it; the README and runbook carry the new names.

## Decisions — owner ruling 2026-12-19 (Password Manager only; REPLAN delta, chunk C21)

The owner's decision landed in-session after the run reached its PR end state (branch
`ad-252-feat-warpgate-implementation`, PR #388, final review APPROVED over C01–C20). It
moves one subsystem — how secrets reach the cluster — and it is executed by the new
pending chunk `chunks/C21.md` in wave 12.

### The ruling (human, 2026-12-19)

- 2026-12-19 human (owner, in-session): **stick with Password Manager only — the
  Bitwarden Secrets Manager shape is dropped.** Supersedes owner answer 3 of 2026-12-16
  ("BSM Free on the existing org, the second-vault Password-Manager path rejected") on
  its product choice, and it does **not** reinstate the rejected second-vault shape:
  the ticket now rides the lab's *one existing* Password-Manager vault, its *one
  existing* `bitwarden-cli` webhook deployment and its hand-edited `bitwarden-cli`
  bootstrap Secret. Nothing had been minted (leg O-1 never ran), so no BSM project,
  machine account, machine token or secret exists to unwind — the change is repo-side
  only, and that is why a late ruling is cheap here.

### Measured on 2026-12-19, against live sources (these correct the replan brief)

- **The lab's Password-Manager stores are namespaced `SecretStore`s in `default`, not
  cluster-scoped.** `charts/external-secrets-bitwarden/templates/bitwarden-secret-store.yaml`
  renders `kind: SecretStore` with `namespace: {{ $.Values.namespace }}` for the five
  webhook stores; live reads on gpu, infra, home, media, monitoring, grow, dev and
  proxy-local show `SecretStore/bitwarden-*@default` (proxy-local also `@kube-system`),
  all `Ready=True Status=Valid`, and **no `ClusterSecretStore` object on any cluster**;
  `git grep kind: ClusterSecretStore origin/main` returns nothing. The 2026-12-19 scout
  report's "CLUSTER-SCOPED (serve any namespace)" and the two replan legs built on it —
  C14 "rides bitwarden-fields `kind: ClusterSecretStore` as the lab's stores are" and
  C16 "its `sourceRef` kind must be changed to `ClusterSecretStore`" — are therefore
  **void**. C14's store must instead be *namespace-local* (see D-K) and C16 is
  **byte-stable**: its `bitwarden-login` / `kind: SecretStore` leg in `default` is
  already the correct Password-Manager shape, and "fixing" it would break the only
  working form it has.
- **gpu's ESO `v0.19.1` already serves everything the ticket's templates use**, so the
  bump is not needed once BSM goes: 34 `ExternalSecret`s in `default`, all `Ready=True`;
  23 carry `target.template.engineVersion: v2` (plus `mergePolicy`) and sync; 7 carry
  `target.deletionPolicy: Delete`; 13 use per-item `data[].sourceRef.storeRef`
  (`default/argocd-sso` reads one login item's `username` and `password` that way,
  `Ready=True reason=SecretSynced`, lastTransition 2026-12-19). The served CRDs carry
  every one of those paths, and the operator ClusterRole holds cluster-wide
  `secrets get,list,watch,create,update,delete,patch`, so ESO writes into the ticket's
  namespaces. (Side record, now moot: gpu's *served* SecretStore/ClusterSecretStore CRDs
  do carry a `bitwardensecretsmanager` field, so the base plan's "0.19.1 predates the
  provider" line was a controller-capability claim, not a schema fact. Nothing in the
  ticket tests it any more.)
- **gpu's seat renders FOUR stores, not five** — no `bitwarden-item` (published chart
  `1.0.10`), so no leg may depend on the whole-item store on gpu.

### Derived by the plan (each with its rejected alternative; all gated in C21)

- 2026-12-19 plan **D-K — the ticket renders its own namespace-local Password-Manager
  stores; the nine-cluster chart goes back to `origin/main` and gpu's ESO bump is
  dropped.** `charts/warpgate-ns` renders `bitwarden-login` + `bitwarden-fields`
  `SecretStore`s into each namespace it owns; `charts/openbao` renders
  `bitwarden-fields` into `openbao`; `default` needs nothing new. **[Narrowed the same day
  by D-O: the ticket ships FIVE `bitwarden-login` stores only — four from
  `charts/warpgate-ns`, one from `charts/openbao` — and no `bitwarden-fields` object
  anywhere, because one value per item means every read is a login password.]** Every
  store dials the
  shared bw-cli by FQDN (`http://bitwarden-cli.<esoNamespace>.svc.cluster.local:8087`),
  which is safe because ESO's webhook provider dials **from the controller pod in
  `default`** — so `external-secret-2-bw-cli`'s ingress rule and the bw-cli deployment
  do not move. Rejected: (a) PM `ClusterSecretStore` twins inside
  `charts/external-secrets-bitwarden` — new templates there cannot reach gpu until the
  seat moves to a forge-published wrapper, and the only published wrapper carries ESO
  2.15.0, so that option *re-imposes* the bump, the O-2 window and the nine-cluster
  blast radius to deliver plumbing the ticket already owns; (b) extra `charts:` seats of
  the wrapper chart per namespace (the proxy-local `kube-system` precedent) — it drags a
  second operator and a second bw-cli, plus a hand-edited bootstrap Secret per
  namespace, which is the bootstrap the owner just asked to stop placing; (c) a
  cluster-scoped store with no `conditions` at all — the widest read surface for no
  gain. Consequence worth naming: with no seat move there is no CI-publish→seat-bump
  two-step anywhere in this ticket.
- 2026-12-19 plan **D-L — the dev↔admin store fence is gone, and the plan says so.**
  BSM gave each path a read-only machine token scoped to one project: a dev-path
  credential could not name an admin item even if it leaked. Password Manager has one
  account behind `bitwarden-cli`, so any namespace holding a store can read any item in
  the vault by UUID and no PM-era shape changes that. What remains, and what the tests
  now grade (C21 AC4/AC6/AC7): per-seat leg discipline (a seat's render names no peer
  prefix, and the two seats' leg sets are disjoint), **namespace-local** store objects
  (a namespace with no store reads nothing) instead of a cluster-scoped one, the
  NetworkPolicies, the namespaces and PSS labels, and the targets' own sshd with its CA,
  principals and address pins. Rejected: pretending the `conditions` belt is equivalent;
  buying the fence back with a second vault and a second `bitwarden-cli` per isolation
  domain, which is the shape owner answer 3 rejected and which A-Q16 puts to the owner
  again with the weakened-fence fact on the table. The runbook §12.3 enforcement-layer
  list and the Phase 1 store-fence gate are re-worded to this by C21 task F.
- 2026-12-19 plan **D-M — every ExternalSecret read becomes a property-selected
  Password-Manager read, with the produced Secret names and keys frozen.** BSM addressed
  a secret by id and returned the value whole, so the landed templates carry no
  `property` leg and several assert "no `property` here" as a law. That law inverts:
  each read names `bitwarden-login` (`password`/`username`) or `bitwarden-fields`
  (`encryption_key`, `api_token`, `unseal_key`), and one ExternalSecret that mixes both
  uses per-item `sourceRef.storeRef` — the shape measured Ready on gpu's 0.19.1. **[Narrowed
  the same day by D-O: every read this ticket owns is `bitwarden-login` /
  `property: password`; no custom field is read, so no ExternalSecret here mixes stores and
  `secret-openbao-unseal.yaml` moves to a spec-level `secretStoreRef` instead of a per-item
  `sourceRef`.]** What must NOT move is the contract the rest of the ticket reads: Secret names, Secret keys,
  `creationPolicy: Owner`, `deletionPolicy: Delete`, the sentinel↔custom-values 1:1
  pairing (the sentinels stay; only their leg names and their prose re-pair). C21 AC5
  grades the frozen key sets, and the mcp-key pair keeps the 2026-12-17 one-item-
  two-readers ruling in substance — with the mechanism changed from *store conditions*
  to *both legs carry the same item UUID*, graded by the re-pinned `t18`.
- 2026-12-19 plan **D-N — the roster collapses to the repo's item convention.** **[NOT
  TAKEN — the owner ruled one item per value on A-Q15's same round the same day; see D-O in
  the round-closed section below. Kept as the record of the reasoning and of the item-count
  economy it bought, which the owner traded away for one-value-one-item clarity.]** Seven
  leg keys per bastion become four (`<instance>`, `-db`, `-sso`, `-mcp-key`), the
  instance item carrying the admin password plus two custom fields. That is the
  `<service>` / `<service>-db` / `<service>-sso` pattern every other chart in this repo
  follows, it shrinks O-1 from fourteen per-bastion mints to eight, and it makes the
  C06 open question (b) vanish: the solver token is already a Password-Manager login
  item (`0f8504eb-…`, what `charts/base` reads in `default`), so the four namespaces
  read that one item through their own store and no second mint or second key is needed.
  Rejected: one item per value, which keeps today's leg keys and mints nearly twice as
  many items to model the BSM shape in a product that does not have it. Asked as
  A-Q17, built on the guess.

### Superseded rows, named once so no citer re-derives them

- 2026-12-16 plan **D-10** (C01 upgrades gpu's ESO because BSM has no provider without
  it) and leg **O-2** (the upgrade window) — RETIRED by the ruling plus the 2026-12-19
  live reads. gpu's seat returns to `origin/main`'s block; the retired-registry pin
  rejoins the Deferred "gpu's remaining ESO hygiene" ticket, now for gpu and its four
  retired-registry siblings together and with no ticket forcing a partial move.
- 2026-12-18 plan **D-D** (the unseal key arrives through a fourth BSM project) —
  SUPERSEDED by D-K; the addendum's own File 1 shape returns, corrected to a
  namespace-local store rather than the brief's cluster-scoped one.
- 2026-12-17 coord **service-user keypair store ruling** — the *decision* (one keypair,
  two readers) stands; its *enforcement mechanism* (the shared store's
  `consumerNamespaces` naming `default` and both bastions) is gone. D-M carries the
  PM-era form.
- 2026-12-17 coord **C06 open question (b)** (solver token feeding two id spaces, second
  key recommended) — CLOSED with no mint by D-N; the runbook's O-1 "open decision" row
  retires.

## Decisions — batched round closed 2026-12-19 (A-Q15..A-Q17 answered by the owner, in-session)

Three answers arrived on the round the replan opened. Two of them **override the plan's
taken guess**, one confirms it. C21 is the only executable unit and its text already reads
as these answers; this section is the authority for the deltas they cause elsewhere.

- 2026-12-19 human (owner): **A-Q15 — KEEP THE BUMP.** gpu's ESO seat moves to the
  forge-published wrapper (`2026.12.2`, controller `v2.15.0`) anyway, for fleet parity and
  to leave the retired `ownyourio.github.io` registry. **Leg O-2 stays live** as the run's
  sharpest edge, over a base re-read 2026-12-19 of **34 Ready ExternalSecrets** and four PM
  stores in `default`, watching coder/litellm/n8n/flowise/langflow/open-webui for a failed
  refresh. Consequences, all folded in: **D-10 survives with its reason replaced** (parity
  and the retired registry, not "BSM has no provider"), so the row in the section above
  that retired D-10 and O-2 is **corrected by this line** — the D-10 *reason* is superseded,
  the D-10 *move* is not; C01's **AC6 and AC8 stay live** (only AC1–AC5 die with the BSM
  block); the runbook §2 pin rows keep their before/after pair and lose only the
  `bitwarden-sdk-server` row; `surface.sh` **t1 keeps** its "seat moved off
  ownyourio.github.io" arm and **t2 keeps** the pin table's before/after rows; and C01's
  "two-step landing" note retires as **moot rather than deferred**, because C21 ships no
  wrapper-chart content — the published chart at that pin matches the reverted tree, so the
  window is a plain controller move. The store shape does not move with this answer: the
  ticket's namespace-local stores were never a function of the seat pin, and cluster-store
  twins inside the nine-cluster chart would still need a *new* publish, which is the reason
  D-K chose the ticket's own charts in the first place.
- 2026-12-19 human (owner): **A-Q16 — ACCEPT AS SHIPPED** (the plan's guess stands). The
  weakened store fence is the accepted shape: one `bitwarden-cli` vault account behind every
  webhook store, per-path separation resting on per-seat leg discipline, namespace-local
  store objects, the NetworkPolicies, the namespaces and the targets' own sshd. No second
  vault and no second `bitwarden-cli` are bought, so answer 3's rejection of the
  second-vault shape holds after all. **D-L is the shipped wording** — belt, not wall — and
  its gates are C21 AC4/AC7 plus the runbook §12.3 re-statement. This is recorded as an
  acceptance, not a risk closure: the extension of one vault account's reach from `default`
  to five more namespaces is the honest cost of the PM-only ruling and it stays visible.
- 2026-12-19 human (owner): **A-Q17 — ONE ITEM PER VALUE** (the plan's per-concern guess is
  **overridden**). Derived as **D-O**, and it retires **D-N**:
  - **D-O (2026-12-19 plan, from the owner's answer).** Every leg keeps its own
    Password-Manager login item and every value is read as that item's `password` through
    the `bitwarden-login` store — the gpu precedent already on the books in
    `custom-values/gpu/prod-values.yaml` (the LiteLLM api-key and salt items: "each … its
    OWN Bitwarden LOGIN item and the ExternalSecret reads that item's built-in password
    (`property: password` on the `bitwarden-login` store, the searxng precedent) — never a
    custom field on one shared item"). Rejected: the per-concern grouping with custom
    fields, which the plan had guessed for item-count economy and which the owner overruled
    for one-value-one-item clarity.
  - **No leg key is renamed.** All 21 stand: seven per bastion (`<instance>`, `-db`,
    `-encryption-key`, `-api-token`, `-sso-client-id`, `-sso-client-secret`, `-mcp-key`),
    the two umbrella `warpgate-mcp-{dev,admin}-key` legs, three approval legs
    (`ntfy-publish-token`, `host-vm-a`, `host-vm-b`), `openbao-unseal-key` and the reused
    `cert-manager-solver-token`. That means the sentinel↔custom-values 1:1 arms (t2/t10/
    t12/t13/t25) keep their exact shape — the pairing law was never the thing moving.
  - **O-1's final count: 18 new vault items** (14 per-bastion, 3 approval, 1 OpenBao),
    **one reused** (the solver token `0f8504eb-…`, already minted and read by `charts/base`
    in `default`), **two at O-10** (the `openchamber-{dev,admin}` client pairs). The
    two-reader keypair law is untouched: the seat's `-mcp-key` leg and the umbrella's
    `warpgate-mcp-<path>-key` leg carry the same UUID.
  - **`bitwarden-fields` is not used anywhere in this ticket**, so exactly **one store kind
    ships: five `bitwarden-login` `SecretStore`s** — four from `charts/warpgate-ns` (its
    four namespaces) and one from `charts/openbao`. C14's unseal read moves from the
    addendum's `property: unseal_key` to `property: password` on the item the leg names,
    which is the one place D-O reaches past prose into a template's read.
  - **Placeholder legs:** `custom-values/gpu/prod-values.yaml` loses the five BSM identifier
    legs (`organizationID` + four `projectID`), 29 → **24**, so the tree moves 67 → **62
    expected**; C21 publishes the grep's number in the runbook §4 row, never the arithmetic
    one.

## Decisions — final-review fix round 2026-12-19 (review-full CHANGES_REQUESTED → chunk C22)

The whole-plan review over C01–C21 found two defects that live *between* chunks: a sentinel
whose pairing site was documented wrong, and a CRD field declared at a path the API server
prunes. Both are mechanical, both preserve every produced Secret name and key, and neither
opens a question — the findings arrived fully specified. Recorded here because each one
corrects a claim an earlier section of this file (or a landed comment) still makes.

- Measured in this plan session on 2026-12-19, all read-only or on temp copies:
  `charts/base/templates/appset-charts.yaml:36` hands each seat element
  `merge $extraValues (index $.Values $appName)` and `$extraValues` (32-35) is only
  `shared-storage` (+ `subDomain` where set) — a **top-level** custom-values map never
  reaches a per-app chart. The five `OVERRIDE_VIA_APPSET` roots DO arrive, by a different
  route: `helm.parameters` from cluster annotations (`:73-83`), which is why an element
  render still legitimately shows that class and only the custom-values class is a defect.
  `custom-values/gpu/prod-values.yaml` has per-app blocks for six ticket seats and none for
  `warpgate-ns`. Element census (chart sentinel count / element leg count): `warpgate-ns`
  **1/0** — the only broken seat; `warpgate-approvals` 3/3, `warpgate-admin` 7/7,
  `warpgate-dev` 7/7, `openbao` 1/1, both proxy seats 1/1, `ntfy` 0/0; `hivetools` 3/? is a
  pre-existing seat and out of scope. **Rendered proof of the blocker**: the element built
  the way line 36 builds it ⇒ `helm template charts/warpgate-ns` emits **4**
  `OVERRIDE_VIA_CUSTOM_VALUES` (one per namespace, `secret-solver-token.yaml:47`); the same
  element with a `bitwardenIds` leg ⇒ **0**. **Proven consequence of the naive fix**: adding
  the leg while leaving the sweep as written returns
  `SENTINEL-1-N: key 'cert-manager-solver-token' has 2 valid legs` (exit 1) — the sweep runs
  in t2/t10/t12/t13/t25, so the code half alone breaks five green legs. The top-level leg is
  load-bearing (`charts/base/templates/secret-cert-manager-solver-token.yaml:1,18,25,32` and
  `services/gpu/prod/templates/secret-warpgate-mcp-dev.yaml:39` both read the umbrella root)
  and pre-dates this ticket. On the second finding, `spec.deletionPolicy` survives in exactly
  three files (`secret-warpgate.yaml:65`, `secret-db-warpgate.yaml:60`,
  `secret-warpgate-approvals.yaml:60`); the nested form is this ticket's own majority
  (`secret-openbao-unseal.yaml:36`, `secret-warpgate-seed-key.yaml:61`, both
  `secret-warpgate-mcp-*.yaml`) and the reviewer's live CRD reads on gpu and infra show
  `spec` has no such property (`deletionPolicy` lives at `spec.target`, default `Retain`).
  `charts/warpgate/tests/*` has zero `deletionPolicy` arms, which is why nothing reddened.
- 2026-12-19 plan **D-P — pair every sentinel with the values root its consumer actually
  reads.** A chart-level template is fed the app's element, so its leg lives in that app's own
  custom-values block; an umbrella-level template (`services/gpu/prod/templates/*`,
  `charts/base/templates/*`) is fed the merged umbrella root, so its leg stays top level. The
  law is not new — `skills/helm-chart-creation/references/values-and-appset.md` already states
  it correctly ("… Service-specific secret templates belong in
  `services/<category>/prod/templates/` (umbrella level) and read the umbrella's TOP-LEVEL
  `.Values.bitwardenIds` … This differs from chart-level templates, which read the chart's own
  `bitwardenIds` map (fed via the app's values slice)"), and FRICTION 2026-12-17 (dev C08) is
  the same trap met once. What was wrong is C06's chart comment, which named the top level as
  the pairing site, and the sweep, which accepted a top-level leg for a per-app chart's key.
  Rejected: a `services.gpu.warpgate-ns.customValues{,Url}` cluster annotation — it works, but
  it parks a secret's location in cluster state no reviewer reads and no sibling seat does it
  that way; rejected: pruning the pre-existing top-level leg to keep one leg per key (that is
  `default`'s solver Secret, and it is an `origin/main` row, not this ticket's to cut);
  rejected: pointing the chart at an umbrella root (a per-app chart is never handed one). The
  same UUID therefore appears at three sites (top level, the ungraded `base:` block at
  `custom-values/gpu/prod-values.yaml:225`, and the new `warpgate-ns` block) — one vault item,
  three reads, **no new mint and no O-1 roster change**.
- 2026-12-19 plan **D-Q — `deletionPolicy` belongs at `spec.target`, and the guarantee moves
  with the line.** Three declarations move up one level and take their explanatory comment
  with them, so the file that states the retired-credential law is the file that delivers it.
  Rejected: dropping the declarations (the law is real — a pruned seat must not leave a live
  credential behind); rejected: keeping the spec-level line with a comment (a silently pruned
  field is the worst kind of comment-truth); rejected: a CRD-version caveat (both the 0.19.1
  controller gpu runs today and the 2.15.0 one O-2 lands have the field at `spec.target`, so
  the fix is correct on either side of the window). Names, keys, `creationPolicy`,
  `engineVersion`, `mergePolicy`, store refs and `property` legs do not move, so **C21 AC5's
  frozen Secret set stands** and C22 AC6 re-derives it the same way the review did.
- 2026-12-19 plan **D-R — the validation is part of the fix, not a follow-up.** Because the
  code half alone reddens five shared-sweep legs, C22 carries the sweep's per-consumer
  re-anchor, the two approvals-leg re-pins, the missing warpgate arms, an element-shape leg in
  the `warpgate-ns` suite that needs no helm, and a new whole-tree `t32` (element render for
  all eight ticket seats + the pruned-path belt). Test-first ordering as ever: those arms land
  red, dev's commit turns them green. Rejected: a code-only remediation with the sweep
  repaired in a later round (it would hand the coordinator a red suite and invite someone to
  "fix" it by deleting the leg). The class-closer, not the instance-fix, is the deliverable —
  the same reasoning that made C21 add `t31`.
- 2026-12-19 plan **what this round does NOT take on**: the stale PR body (the review's MINOR —
  the coord/deploy leg re-issues it at the step-10 watcher, now with C22's row);
  `charts/openbao/Chart.yaml`'s missing trailing newline and the untracked `seatvals.yaml`
  scratch file (review nits — one byte the owner may fold anywhere, and worktree hygiene no
  commit carries); `charts/hivetools`'s pre-existing chart sentinels (t32 reports, does not
  fix); the three owner-riding decisions (CA-trust rung, aislop allowlist-vs-mint, ToolHive
  `multiValuedClaims`). None of them is C22's row, and none is quietly dropped.

## Decisions — chart-restructure directive 2026-12-19 (owner, in-session; chunks C23–C27)

Four directives, taken at the run's PR end state (22 chunks done, review-full APPROVED, PR #388
at `470a6d44e`): rework `charts/ntfy` on the `helm-chart-creation` idiom at the current
app-template version with its ingress through a generic config on the service; put the separate
warpgate charts under a single `warpgate` chart ("different deployments or part of the pod,
probably depends on the service"); move the `services/gpu/prod` templates into the chart; and
add an alias named `ssh` that proxy-local serves. All earlier rulings stand — Password-Manager
delivery, the five namespace-local stores, `property: password`, C22's per-consumer pairing, the
`2026.12.2` seat pin, the reverted nine-cluster chart.

- Measured this session (all read-only; each is cited in the chunk that acts on it): ntfy already
  conforms to ANTI-HYBRID, so the directive's real ntfy delta is the `5.0.1` pin and the
  chart-level Ingress; app-template is `5.4.0` upstream with 61 charts still at `5.0.1` and the
  fleet sweep owned by another ticket (AD-345); `generic-ingress.yaml` renders every Ingress in
  `default` and therefore cannot back a namespaced Service without an ExternalName alias, which
  the lab already uses at proxy-local and which the cluster's Traefik is configured to follow
  (`allowExternalNameServices: true`, two places); a single chart CAN render one workload per
  release because `controllers.<name>.enabled` is in the vendored library schema and dependency
  `condition:` is owner-precedented at `charts/home-assistant/Chart.yaml:13`; directive 3's scope
  is exactly eight files and `serviceaccount-openchamber-mcp.yaml` is already gone (C17);
  deleting chart directories strands no CI work because the changed-set walker enumerates
  working-tree directories (`scripts/forgejo-tag-state.sh:159-166`); and `ssh` collides with no
  host in any of the four `subdomains:` rosters scanned.
- 2026-12-19 plan **D-S — one chart, six seats, roles gated by library `enabled` + dependency
  `condition`.** `charts/warpgate-ns`, `charts/warpgate-approvals` and
  `charts/warpgate-token-proxy` fold into `charts/warpgate`; `charts/openbao` and `charts/ntfy`
  stay. **Why each way:** the three joiners exist only to serve the ticket's own gate — the
  scaffold owns nothing outside the four ticket namespaces, and the other two ship this repo's
  own containers — while OpenBao is a general-purpose SSH CA with its own upstream product, its
  own namespace, its own CA chain and future consumers the runbook already names, and ntfy is a
  third-party notification server the owner named as its own item. **The Application seat set
  does not shrink**: the seats are what give each workload its namespace, its LoadBalancer
  port-split and its own per-app leg (C22 D-P), so collapsing them would re-open the secret
  pairing and the deploy gate for no gain. Rejected: (a) **local subcharts per role** under
  `charts/warpgate/charts/` — `file://` deps are 0/74 here and it makes this the only chart with
  vendored local tarballs; (b) **per-seat null-outs** of the other roles' controllers — every new
  role would then have to be subtracted in every seat; (c) **moving the workload config into the
  seat blocks** — that fattens the service and thins the chart, the exact opposite of directive 3;
  (d) **merging only `warpgate-ns`** — it sidesteps the `app-template:` collision but leaves
  three warpgate charts. Cost accepted and named: the merged chart carries two dependencies (the
  upstream `warpgate` OCI dep + `app-template`), a pairing no chart in this repo has, and each
  seat sets `app-template.global.nameOverride` itself because that word is chart-wide while the
  netpols select on the label it drives. A-Q22 lets the owner veto the token-proxy joining.
- 2026-12-19 plan **D-T — HTTP front doors go through the service's generic config; certificates
  stay only where a process reads the key pair.** ntfy (directive 1) and the approvals service
  (the same defect class) drop their chart-level Ingresses; the chart renders a `default`
  ExternalName alias instead and the service's `ingress.subdomains` entry names it, so the host
  strings do not move and TLS comes from `default`'s `cluster-wildcard-cert`. The two bastions
  keep their namespace-local `<ns>-tls` Certificates, their solver ExternalSecrets and their
  `websecure` entrypoint pin, because `warpgate.tls_cert_secret` is mounted into the pod and the
  listener terminates TLS itself — a front-door change cannot reach that. **[AMENDED the same day
  by the owner's A-Q20 answer, in the round-closed section below: the certificates and solver legs
  DO stay for exactly this reason, but the `websecure` pin does not — the bastion front doors move
  to the generic config too, and `serversscheme: https` rides the alias Service.]** Consequences stated
  rather than buried: the shared template stamps every Ingress with
  `default-llama-timeouts@kubernetescrd` and offers no `router.entrypoints` pin, so the moved
  hosts also answer on the cleartext entrypoint (no redirect exists on this cluster, read in the
  C08 review), which is bounded for ntfy (its own `deny-all` auth is the boundary) and
  tolerable-but-noted for the approval page. Rejected: extending `generic-ingress.yaml` with a
  per-entry `entrypoints`/`className` word — one shared template rendered by every host on the
  cluster is the wrong place for one ticket's pin, and an additive knob there is a fleet-wide
  change riding a warpgate PR. A-Q20 asks before the bastion pin is offered up too. **[ANSWERED:
  the owner took the move; the fleet-wide-template edit is therefore not needed after all, and the
  cost the pin was protecting against is accepted as shipped for all four hosts.]**
- 2026-12-19 plan **D-U — the MCP access path's objects belong to the token-proxy seat.** The
  eight `services/gpu/prod` files are the credential (`warpgate-mcp-<path>-key`), the known-host
  material and the two belts of one MCP path, and the per-path unit in the merged chart is the
  token-proxy seat (same namespace `default`, same `mcp-ssh-<path>` peer names, and it already
  carries that path's proxy netpol). Their two legs therefore move from top-level
  `bitwardenIds` into their seat blocks — C22 D-P applied to a consumer whose values root
  changed, not a rename: same UUIDs, same one-item-two-readers law, same `<PLACEHOLDER: I-1 …>`
  strings, same item count. Rejected: leaving them at umbrella level (the directive moves them);
  `charts/hivetools` (the platform chart is deployed everywhere and owns no warpgate credential);
  the bastion seats (different namespace, and their Applications must not own `default` objects).
- 2026-12-19 plan **D-V — the `ssh` alias is an L7 HTTPS alias for the admin front door.**
  Shaped exactly like the existing gpu hub rows: `proxy.subdomains.ssh: {target: gpu, …}` at
  proxy-local (ExternalName → the gpu cluster apex host, hub Ingress with the crowdsec +
  user-allowlist chain, LAN bypass route, external-dns CNAME → `proxy-remote.<domain>`) plus
  gpu's `ingress.subdomains.ssh: {clusterBase: true, serviceName: ssh, …}` answering the public
  host against the chart's alias Service with `serversscheme: https`. **The boundary:** the
  public path is one HTTPS tunnel (the autossh `-R 443` forward, hub fan-out Services are
  `port: 443`), so the alias can carry the web UI and the browser web-SSH and cannot carry the
  SSH protocol; `2222`/`2223` on the node address stay as C02 fixed them. Chosen auth chain is
  the user-allowlist row rather than the hub SSO redirect, because Warpgate's own login is the
  Keycloak round trip its config starts from and an edge auth layer in front of it breaks the
  flow (the bastion ingress header says so). Rejected: publishing the SSH listener through the
  hub (a second autossh forward + a TCP entrypoint + its own DNS is a new lane, not an alias —
  A-Q18 offers it as follow-on work); an alias Service per namespace in `default` for every host
  (only the front doors that move need one).
- 2026-12-19 plan **D-W — the reworked charts move to app-template `5.4.0`; the rest wait for
  AD-345.** The directive says "the current version", and `5.4.0` is what the repo's own newest
  pins and the open fleet-sweep ticket name. Only the charts this round touches move now
  (`charts/ntfy`, then the merged `charts/warpgate` which inherits the question through C23's
  vendored tarball), leaving 59 charts to AD-345's sweep rather than widening this PR into a
  fleet bump. Mixed pin levels are already the repo's state (litellm/blackbox-exporter at
  `5.4.0`). A-Q21 carries the timing choice; if the answer is "wait", C23's task A becomes a
  no-op and nothing else in the round depends on the version.
- 2026-12-19 plan **what this round does NOT touch**: the Password-Manager delivery shape, the
  store set (five, namespace-local, `property: password`), the seat pin or the reverted shared
  chart, O-1's 18 items (no new mint, no leg renamed), O-2's window, the `scripts/warpgate-*`
  and `scripts/openbao` operator artifacts, the Keycloak/OpenBao side, the target hardening, the
  containers, and the three owner-riding decisions (CA-trust rung, aislop allowlist-vs-mint,
  ToolHive `multiValuedClaims`). Each chunk asserts the invariants it sits on rather than
  trusting this list.

## Decisions — restructure round closed 2026-12-19 (A-Q18..A-Q22 answered by the owner)

Four answers confirmed the plan's taken guesses; **A-Q20 overrode one**, and that override is the
only scope change in the round. Chunk ids, waves and dependencies do not move; C26 grows M → L.

- 2026-12-19 human (owner): **A-Q18 — the web front door, HTTPS only.** Raw SSH stays unpublished
  and no C28 is minted. C27's boundary is now shipped shape rather than an open question: the
  public path is one `autossh -R 443` forward and every proxy-local fan-out Service is `port: 443`,
  so the alias carries the admin UI (and with it the browser web-SSH) and the SSH listener stays on
  the node address at 2222/2223 exactly as C02 fixed it.
- 2026-12-19 human (owner): **A-Q19 — crowdsec + user-allowlist, admin seat only, no hub SSO hop.**
  The plan's reading held for the reason the plan gave (Warpgate's own login is the Keycloak round
  trip its config starts from, and an edge auth layer in front of it breaks that flow). Recorded
  consequence: the hub chain adds **no** Keycloak redirect-URI leg; the instance's OIDC view of its
  own host remains the owner-side item C27 AC5 names.
- 2026-12-19 human (owner): **A-Q20 — MOVE the two bastion front doors. D-T is amended by this
  answer** (the plan had guessed "keep the pin"). What ships:
  - **Three more front doors take the generic route** (`approvals`, `warpgate-admin`,
    `warpgate-dev`), on top of ntfy in C23. The merged chart and `charts/ntfy` then render **zero**
    `kind: Ingress` objects, and four `ExternalName` aliases in `default` carry the routes:
    `gpu-ntfy`, `gpu-warpgate-approvals`, `gpu-warpgate-admin`, `gpu-warpgate-dev` — each named
    after the release it fronts, so the generic entry's `service:` word and the pod's Service word
    are the same string in two namespaces (measured renders: `gpu-ntfy`,
    `gpu-warpgate-approvals`, `gpu-warpgate-admin`).
  - **The annotation rides the alias, not the pod.** Traefik reads service annotations off the
    Service it routes to, so `serversscheme: https` must be on the two bastion aliases; the copy on
    the pod's ClusterIP Service stays (harmless, and it keeps a hypothetical namespace-local router
    correct) but it is no longer the leg that puts TLS on the backend hop.
  - **The certificate roster does not shrink further, and its reason narrows.** 2 Certificates and
    2 solver legs stay, because `warpgate.tls_cert_secret` is mounted into the pod and its config
    points at the pair — the process, not an Ingress, is what needs them now. `ntfy-tls` and
    `warpgate-approvals-tls` still retire, because after C23/A-Q20 nothing reads them at all. The
    edge terminates TLS for every moved host with `default`'s `cluster-wildcard-cert`. The five
    namespace-local `bitwarden-login` stores are untouched (the launch constraint), so the shipped
    numbers are deliberately different: 4 aliases, 4 hosts, 2 certificates, 2 solver legs, 5
    stores, 0 chart Ingresses.
  - **Accepted costs, recorded as shipped rather than argued again.** All four moved hosts lose the
    `traefik.ingress.kubernetes.io/router.entrypoints: websecure` pin and `ingressClassName`, and
    the cluster runs no web→websecure redirect (the C08 review's live read), so they also answer on
    the cleartext entrypoint. Restoring it through the generic template's `middlewares:` word was
    looked for and is not available: there is **no** https-only/`RedirectScheme` `Middleware` on gpu
    (zero `kind: Middleware` hits across `charts/base/templates/` and `services/gpu/prod/templates/`)
    and no existing gpu `ingress.subdomains` row uses `middlewares:` at all, so minting one is a new
    cluster-wide Traefik object — rejected as out of this ticket's scope, and the cost is left
    visible in C26's head and the runbook. The honest framing for the operator page: that pin was
    this ticket's own extra strictness, not the cluster's norm — `llama`, `ai-router`, `coder`,
    `litellm` and the rest never had it. Second accepted cost: every generic Ingress is stamped
    `traefik.ingress.kubernetes.io/service.serverstransport: default-llama-timeouts@kubernetescrd`
    (`generic-ingress.yaml:15-16`, whose own TODO says llama-only), so all four hosts ride the long
    timeouts — the forgiving direction for an admin UI and a web-SSH websocket, but stated so nobody
    chases it at the deploy window.
  - **C27 gets smaller as a result**: it no longer mints the admin alias, it consumes C26's, so its
    file list is two values files plus the tests and the operator page, and its dependency on C26 is
    a real consumption dependency rather than ordering hygiene.
- 2026-12-19 human (owner): **A-Q21 — bump the touched charts to app-template 5.4.0 now.** C23's
  task A is live and C24 inherits the pin through the merged chart's vendored tarball; the other 59
  charts stay with the fleet-sweep ticket (AD-345), so this PR does not become a fleet bump.
- 2026-12-19 human (owner): **A-Q22 — the token-proxy joins the single warpgate chart.** D-S's
  boundary stands exactly as decided: `warpgate-ns`, `warpgate-approvals` and `warpgate-token-proxy`
  retire into `charts/warpgate`; `openbao` (a general-purpose SSH CA with its own upstream, namespace
  and consumers) and `ntfy` (a third-party server, named separately in the directive) stay.
- 2026-12-19 plan **what the round did NOT change**: no chunk id, wave or `depends_on` moved (C26's
  dependency on C23+C24 and C27's on C26 were already recorded and are now load-bearing rather than
  precautionary); no secret-delivery invariant moved; no leg renamed; no new mint; O-1's 18 items,
  O-2's window and the three standing owner decisions (CA-trust rung, aislop allowlist-vs-mint,
  ToolHive `multiValuedClaims`) are untouched; and the catch-up rebase before the final review stays
  the deploy leg.
