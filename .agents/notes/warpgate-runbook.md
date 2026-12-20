# Warpgate two-bastion deployment — operator runbook (AD-252)

The single operator-facing page for the two Warpgate SSH bastions on **gpu**
(`warpgate-admin`, `warpgate-dev`): every operator leg, every placeholder, every
answer the owner gave, and the in-cluster OpenChamber wiring. The authoritative
brief remains the card description (Dec 12 2026 runbook, `CARD.yaml` in the
ticket folder); this page adapts it to what the repo actually shipped, citing
the ticket's chunk files wherever a fact could not be re-verified here.
Companions: `.agents/notes/warpgate-network-ground.md` (listener/egress
contract) and `.agents/notes/warpgate-version-pins.md` (Phase 0 pins).
The 2026-12-18 owner addendum (Keycloak identity at the MCP endpoints,
OpenBao-signed short-lived SSH certificates toward the targets) is adapted
in **section 12** — `HANDOFF-addendum.md` in the ticket folder is the text
of record; this page is the repo-shaped adaptation, and the addendum's
operator legs (O-10..O-13) sit beside the base legs in section 5.

## Hard rules (verbatim from the card — they bind every leg below)

1. Verify before you write. Field names in this runbook come from documentation
   read on 12 Dec 2026, and some are marked unverified. Before applying any
   manifest, check it against the live source: helm show values <chart>,
   kubectl explain <kind>.spec, or the product's OpenAPI schema. If the live
   source disagrees with this runbook, the live source wins; record the
   difference in your final report.
2. Never invent a field, endpoint or flag. If you cannot confirm one, stop and
   report.
3. Stop and ask the operator when an input in the next section is missing. Do
   not guess IPs, hostnames, CIDRs or sudo allowlists.
4. Fail closed. Any error in the approval path must deny the command. Never add
   a bypass, a default-allow, an allowlist of auto-approved commands or a
   cached approval.
5. Never give an agent identity the ability to approve. No agent-reachable pod,
   token or host may hold a Warpgate admin token, an ntfy subscribe token or an
   approval capability token.
6. Never enable SSH multiplexing (ControlMaster, ControlPersist) anywhere on
   the agent path.
7. Never write a secret value to Git, a values file, a ConfigMap, a log line or
   your report.
8. Change targets one at a time, keep an existing root or console session open
   while you edit sshd, and run sshd -t before every reload.
9. Keep a deviation log: every place you departed from this runbook and why
   (section 7 of this page).

## 1. Answer table — the owner round of 2026-12-16 (record, not invitation)

Thirteen questions, one batched round, all resolved (ticket `QUESTIONS.md`;
verbatim in `STATE.json` `kickoff.owner_answers`). Nothing here reopens.

| Q | Answer (owner, 2026-12-16) | Implemented by |
|---|---|---|
| Q1 | Cluster = **gpu** ("lets put it in gpu actually"), overriding the infra guess and the card's Services `infra` tick; every wiring path moved to `services/gpu/prod/` + `custom-values/gpu/`, hosts are `*.gpu.spencerslab.com` | C01..C12 (all) |
| Q2 | **Shared egress IP, no VIP mechanism**: no kube-vip/MetalLB/egress gateway; listeners differ by port on `10.0.22.205` (2222 admin / 2223 dev); per-instance address pins dropped | C02 (contract), C09 (Services) |
| Q3 | ~~BSM Free~~ **SUPERSEDED 2026-12-19: Password Manager only** — the Secrets-Manager shape is dropped, nothing was minted, the unwind is repo-side only; the gpu ESO bump is KEPT anyway for fleet parity (A-Q15) | C21, O-1, O-2 |
| Q4 | **All six deviations accepted**; D-5 voided by answer 2 | section 7 |
| Q5 | **Two sample targets** (vm-a, vm-b) as placeholders; the owner fills the real inventory by config edit | C08/C09 seat values, O-1/I-5 |
| Q6 | **Two-entry sudo sample** with the root-shell-equivalence stop rule armed | C05 (`scripts/warpgate-target/agent-admin.sudoers`) |
| Q7 | **LAN hosts** on the lab `letsencrypt-prod` ClusterIssuer, no proxy-remote leg: warpgate-admin/-dev, ntfy, approvals `.gpu.spencerslab.com` — **serving shape superseded 2026-12-19 (C26, A-Q20)**: all four are served by the gpu umbrella's generic config into `default` (TLS `cluster-wildcard-cert`) behind four `default` ExternalName aliases (`gpu-ntfy`, `gpu-warpgate-approvals`, `gpu-warpgate-admin`, `gpu-warpgate-dev`); the charts render no Ingress; the two namespace-local `<ns>-tls` Certificates + solver legs survive as PROCESS-level key pairs (the bastion listener terminates TLS on them — `warpgate.tls_cert_secret`), ntfy/approvals pairs retired; accepted costs of the move: no `websecure` entrypoint pin and no `ingressClassName` (the cluster runs no web→websecure redirect, so the moved hosts also answer cleartext), and every one rides `default-llama-timeouts` from the shared template. The SSH listeners (`gpu-warpgate-<path>-ssh`, 2222/2223, `externalTrafficPolicy: Local`) are untouched by any of this | C06 (certificates), C07/C08/C09 ingresses, C23/C26 (generic route) |
| Q8 | **LAN/VPN approvers, one iOS approver**; ntfy `upstream-base-url` stays off; ntfy #1728 accepted | C07 (gate off, cost recorded) |
| Q9 | **In-cluster OpenChamber**; ToolHive guarded by the Keycloak issuer config `warpgate-keycloak`, unique audiences `ssh-admin`/`ssh-dev` + a Cedar role gate, the C16 token proxy as the only caller; both servers `noIngress` — **the MCP-endpoint identity half superseded by the 2026-12-18 addendum** (the 2026-12-16 service-account shape is dated history; D-11) | C11, C17, O-10, O-12 |
| Q10 | **No backups** — Barman/ObjectStore/ScheduledBackup legs dropped; T-16 not applicable | C09 (absence), section 8 |
| Q11 | **OIDC SSO**, one human admin per instance, built-in admin unused; Warpgate `sso_providers` `type: custom` against the infra Keycloak realm `SpencersLab`, secret via `config_env_var_replace` | C09 (config), C10 (link), O-4 |
| Q12 | **Owner-run live checks** (leg O-3); the plan assumes documented behaviour meanwhile, with a per-namespace `pss:` escape hatch | C06 (`pss:` value), section 6 |
| Q13 | PG image **`ghcr.io/cloudnative-pg/postgresql:17.5-19-bookworm`**, Phase-3 migrations as the recorded evidence | C09 |

This table is the base round of 2026-12-16 only. The 2026-12-18 owner
addendum (`HANDOFF-addendum.md` in the ticket folder) extends it; leg
**O-10** below is the addendum's, not this round's — its authority is the
addendum's Phase 1 and the A-Q2/A-Q3 self-selections recorded in
`STATE.json` `question_breach`.

## 2. Version pins (mirrored from `.agents/notes/warpgate-version-pins.md`, C01)

| Component | Pinned | Serve |
|---|---|---|
| Kubernetes (gpu) | `v1.36.5+k3s1`, node `gpu` = 10.0.22.205 | live read 2026-12-16 |
| External Secrets Operator | gpu `v0.19.1` → wrapper `2026.12.2` (chart 2.15.0) — leg O-2 owns the window | C01 + forge ledger |
| CloudNativePG | operator `1.31.0` (chart 0.30.0), live on gpu | live read |
| cert-manager | `v1.19.3`, `letsencrypt-prod` ClusterIssuer live | live read |
| ToolHive | operator `v0.80.0` (CRD `toolhive.stacklok.dev/v1beta1`) | live read |
| Warpgate | chart `0.3.0`, application **`0.32.0`** (published chart declares appVersion 0.31.0 — C09 pins 0.32.0 explicitly) | OCI ledger |
| app-template (merged chart) | `5.4.0` on `charts/warpgate` (A-Q21; the fleet stays `5.0.1` until AD-345) | C24 merge |
| ntfy | `v2.38.4` | C07 install |
| Coder | `2.40.2` (hosts the agent runtime) | live read |
| OpenChamber | owner-side install, not a GitOps pin — the runtime's version moves with the owner (I-9/O-8) | unverified here |
| Barman Cloud plugin | **not installed** — by owner answer 10 | deliberate absence |

## 3. Listener and egress contract — verify-live values, not blanks

Inputs I-3 and I-4 carry **no placeholder**: owner answer 2 settled them on the
single gpu address. The two SSH listeners are `10.0.22.205:2222` (admin) and
`10.0.22.205:2223` (dev); both bastions egress from `10.0.22.205`, so the
target-side `Address`/`from=` pin names the cluster for both paths. The cost,
what carries the separation instead, and the three O-3 checks live in
`.agents/notes/warpgate-network-ground.md` — that note is the contract; a
change there is a change to C09, C05, C11 and C04 together.

## 4. Placeholder inventory

The repo carries 33 placeholders today, all `<PLACEHOLDER: …>` tokens under the
owner directive of 2026-12-12 (re-counted 2026-12-20, fourth pass: the O-10 hand
filled the two token-proxy client legs and one services comment mention,
36 → 33; third pass: the owner
decision of the same day dropped the per-host approval tokens and their two
`custom-values/gpu/prod-values.yaml` legs plus one services comment mention,
39 → 36; before that, the second pass dropped the approvals NetworkPolicy and
its seat's I-5/I-8 CIDR legs plus the three comment references in
`charts/warpgate/`, 44 → 39; before that, leg O-1's handed UUIDs
filled 18 `custom-values/gpu/prod-values.yaml` legs, 24 → 6 there; before
that, re-counted 2026-12-19: C21 deleted the five
Secrets-Manager identifier legs from `custom-values/gpu/prod-values.yaml`,
29 → 24 there). A planted placeholder must appear in the next regeneration;
the reviewer's check is:

```bash
grep -rF "<PLACEHOLDER:" charts/ services/ custom-values/ containers/ scripts/ | wc -l
```

That grep must print the same number this page states (33 as of 2026-12-20:
the O-10 hand filled the two token-proxy client legs and one services comment
mention, 36 -> 33; before that the host-token drop deleted the two approvals
host legs 6 → 4 in `custom-values/gpu/prod-values.yaml` and one comment mention
in `services/gpu/prod/values.yaml`; before that the leg O-1 hand filled 18 legs
62 -> 44, then the approvals-netpol drop deleted the seat's I-5/I-8 pairs and
three comment references 44 -> 39). Per-file breakdown at that re-count
(2026-12-20, after the O-10 hand):

| Source | Lines | Input class |
|---|---|---|
| `services/gpu/prod/values.yaml` | 6 | I-5 targets (4), I-8 approver CIDRs (1), I-1 pointer comments (1) |
| `scripts/warpgate-target/bootstrap-target.sh` | 6 | I-5 client-key arguments, I-6 pointer |
| `custom-values/gpu/prod-values.yaml` | 2 | I-1 (the openchamber roster pair — the two token-proxy client legs were filled with their O-10 UUIDs 2026-12-20) |
| `scripts/warpgate-target/agent-admin.sudoers` | 2 | I-6 sudo allowlist |
| `charts/warpgate/values.yaml` | 2 | I-5 target hosts (chart defaults) |
| `charts/warpgate/tests/test_token_proxy_render.py` | 2 | test fixture (grades the placeholder law) |
| `charts/warpgate/tests/test_target_auth.py` | 2 | test fixture |
| `charts/warpgate/tests/test_secret_backend.py` | 2 | test fixture |
| `charts/warpgate/tests/test_instance_split.py` | 2 | test fixture |
| `charts/openbao/tests/test_openbao_drift.py` | 2 | test fixture |
| `charts/ntfy/values.yaml` | 2 | I-8 approver CIDRs |
| `scripts/warpgate-target/README.md` | 1 | pointer |
| `charts/warpgate/templates/secret-warpgate-token-proxy.yaml` | 1 | sentinel-shape comment (grades the placeholder law) |
| `charts/warpgate/templates/netpol-warpgate.yaml` | 1 | the drop-story header comment quoting the refused I-5 placeholder |

Classes: **I-1** Password-Manager item UUIDs (leg O-1 mints them; the
addendum's additions — `openbao-unseal-key`, the two
`openchamber-*-client` login items — land at O-1/O-10/O-11), **I-5** target
hosts/CIDsRs and client keys (owner fills the real inventory by config edit),
**I-6** the `agent-admin` sudoers allowlist, **I-13** target host-key
fingerprints (console-verified; fill `seed.knownHosts` per instance — the seed
Job fails loudly on an empty list while targets exist). I-3/I-4 are settled
(section 3), I-7/I-10/I-11/I-12 are settled by answers 7/9/10/11 and carry no
placeholder.

## 5. Operator legs (user-owned; no chunk executes these)

### O-1 — Password-Manager vault items and the secret roster

The 2026-12-19 owner ruling (Password Manager only) retired the
Secrets-Manager shape before anything was minted: no projects, no machine
accounts, no hand-placed bootstrap Secrets — the vault work is **16 new
Password-Manager LOGIN items** (the two `approvals-host-*` bearer items this
roster once carried were dropped by the owner ruling of 2026-12-20 — the
per-host approval tokens are gone; see the deviations note below), one per
value (D-O: every leg reads its own
item's `password`, never a custom field on a shared item), plus **one reused**
item and **two minted at O-10**. Every item is named after the leg key it
feeds, so the roster IS the leg list — and since the owner's 2026-12-20
ruling both names follow the `<path>-warpgate-<suffix>` vault convention,
one word on each side:

| PM item (LOGIN) | Carried value (as the item password, unless noted) | Feeds custom-values leg | Used by |
|---|---|---|---|
| `admin-warpgate-db` | the CNPG owner password | `warpgate-admin.admin-warpgate-db` | C09 DB URL + initdb (one item, two ESes) |
| `admin-warpgate-password` | the built-in admin password | `warpgate-admin.admin-warpgate-password` | C09 (setup only, answer 11) |
| `admin-warpgate-encryption-key` | credential encryption at rest | `warpgate-admin.admin-warpgate-encryption-key` | C09 |
| `admin-warpgate-api-token` | the endpoint-scoped API token | `warpgate-admin.admin-warpgate-api-token` | C10 seed token (scoped, O-4) |
| `admin-warpgate-sso-client-id` | the Keycloak client id | `warpgate-admin.admin-warpgate-sso-client-id` | C09 SSO (O-4 mints) |
| `admin-warpgate-sso-client-secret` | its client secret | `warpgate-admin.admin-warpgate-sso-client-secret` | C09 SSO (O-4 mints) |
| `admin-warpgate-mcp-key` | the Ed25519 private key — **the item password must carry the OpenSSH PEM with its real newlines** (`ssh-keygen -y` and OpenSSH both read the mounted bytes; a single-line or escaped value fails the first seed run) | `warpgate-admin.admin-warpgate-mcp-key` **and** the proxy seat's `warpgate-token-proxy-admin.admin-warpgate-mcp-key` (C25 moved it out of the top level) — the 2026-12-17 one-item-two-readers ruling: BOTH legs carry this SAME UUID | C10 seed Job + C11 MCP pod |
| `dev-warpgate-db` | the CNPG owner password | `warpgate-dev.dev-warpgate-db` | C09 DB URL + initdb |
| `dev-warpgate-password` | the built-in admin password | `warpgate-dev.dev-warpgate-password` | C09 |
| `dev-warpgate-encryption-key` | credential encryption at rest | `warpgate-dev.dev-warpgate-encryption-key` | C09 |
| `dev-warpgate-api-token` | the endpoint-scoped API token | `warpgate-dev.dev-warpgate-api-token` | C10 seed token (scoped, O-4) |
| `dev-warpgate-sso-client-id` | the Keycloak client id | `warpgate-dev.dev-warpgate-sso-client-id` | C09 SSO (O-4) |
| `dev-warpgate-sso-client-secret` | its client secret | `warpgate-dev.dev-warpgate-sso-client-secret` | C09 SSO (O-4) |
| `dev-warpgate-mcp-key` | the Ed25519 private key (same PEM-newlines law) | `warpgate-dev.dev-warpgate-mcp-key` **and** the proxy seat's `warpgate-token-proxy-dev.dev-warpgate-mcp-key` (C25 moved it out of the top level) — same UUID in both legs | C10 seed Job + C11 MCP pod |
| `ntfy-publish-token` | the publish-only ntfy user's token | `warpgate-approvals.ntfy-publish-token` | C08 publisher (minted at O-5) |
| `openbao-unseal-key` | the 32-byte static-seal key | `openbao.openbao-unseal-key` | C14 unseal Secret |

**Dropped, not minted (owner ruling 2026-12-20):** the `approvals-host-vm-a` /
`approvals-host-vm-b` per-target bearer items. The approval service no longer
authenticates create or poll at all, so there is nothing to mint them for — and
their `<PLACEHOLDER>` legs were failing ESO's whole-object resolution on
`warpgate-approvals-tokens`, stranding the already-minted publish token behind
them. Recorded regression, accepted knowingly: anything that can reach the
approval service may open approvals under another host's name.

**Reused, not minted:** `cert-manager-solver-token` — the existing login item
`0f8504eb-1339-4a32-861b-af440002801e`. It pairs at two sites in
`custom-values/gpu/prod-values.yaml`: top-level `cert-manager-solver-token`
(consumer: `charts/base`'s solver Secret in `default`) **and**
`warpgate-ns.cert-manager-solver-token` (the four namespace copies, consumed
by `charts/warpgate`'s scaffold role — the ApplicationSet hands a per-app chart only its
own app block, never the file's top level). Same UUID, one item, no mint —
the C06 open question (b) is closed by the ruling: there is no second id
space to reconcile.

**Minted at O-10, not here:** the `openchamber-dev` / `openchamber-admin`
client credential pairs (one item each, the client id as `username` and the
secret as `password` — C16's File 2 reads the pair, byte-stable). LANDED
2026-12-20: the owner handed both item UUIDs and the two
`<legPath>-warpgate-token-proxy-client` legs in
`custom-values/gpu/prod-values.yaml` carry them (vault items
`admin-warpgate-token-proxy` / `dev-warpgate-token-proxy`); the item's
`username` stays the Keycloak client id (`openchamber-admin` /
`openchamber-dev`) because the token proxy POSTs it as `client_id` at token
time — never an `admin-ssh`/`dev-ssh` word.

After every mint, replace the `<PLACEHOLDER: I-1 …>` leg in
`custom-values/gpu/prod-values.yaml` with the item's UUID — one sentinel, one
leg, `surface.sh`'s sweep grades 1:1. The store side needs no operator work:
`charts/warpgate`'s scaffold role and `charts/openbao` render the namespace-local
`bitwarden-login` stores themselves, and the one vault account behind
`bitwarden-cli` reads any item by UUID (the weakened fence is named in
section 12.3, accepted as shipped).

### O-2 — the gpu ESO upgrade window (the run's sharpest edge)

Approve the timing, then the merge does the work: gpu moves from
`external-secrets:v0.19.1` (retired-registry pin `1.0.10`) to the
forge-published wrapper `2026.12.2` (chart 2.15.0, controller `v2.15.0`) — the
owner's fleet-parity ruling of 2026-12-19 (A-Q15) keeps the bump regardless of
the secret shape: v0.19.1 already reconciles every template this ticket ships
(34 Ready ExternalSecrets at base, re-read 2026-12-19), so the window is a
plain controller move for parity and to leave the retired registry — no
wrapper publish stands between the seat pin and the tree (C21 ships no
wrapper-chart content; the published chart at that pin matches the repo). What
crosses the bump: **34 Ready ExternalSecrets** and 4 SecretStores in
`default` (base counts re-read 2026-12-19, recorded in the pin note's gate
section), plus `bitwarden-cli` 1/1. In the window, watch the gpu workload pods
**coder, litellm, n8n, flowise, langflow, open-webui** for a failed refresh; a
failed refresh stops the rollout — no values tweak papers it over. Reads:

```bash
kubectl --context gpu -n default get deploy -o custom-columns=NAME:.metadata.name,IMAGE:.spec.template.spec.containers[0].image | grep -i external-secrets
kubectl --context gpu get externalsecrets -A --no-headers | wc -l          # 34 at base; must stay Ready after
kubectl --context gpu get secretstore -A
```

Expect the controller image host to move from `oci.external-secrets.io` to
`ghcr.io` — watch for pull errors as well as sync errors.

### O-3 — the live checks no read-only MCP can do

At the deploy window, with the workloads synced. Commands and expected
observations (the first three are quoted from
`.agents/notes/warpgate-network-ground.md`):

1. **kube-router policy enforcement** — `ssh root@gpu 'iptables-save | grep -c KUBE-ROUTER'`:
   non-zero means the netpols in this repo are enforced; zero means they are
   documentation and D-7/D-12's compensation controls carry everything alone.
2. **Does ServiceLB preserve the client source IP into Warpgate's audit log?**
   From a workstation whose LAN address is not 10.0.22.205:
   `ssh -T -p 2223 mcp-dev:<target>@10.0.22.205 true`, then
   `kubectl -n warpgate-dev logs deploy/gpu-warpgate-dev --since=5m | grep -iE 'login|source|<workstation-ip>'`.
   A workstation-IP match means the source survives; only 10.0.22.205 means it
   does not — the recorded limitation (klipper-lb MASQUERADEs), not a config
   change.
3. **Ports 2222/2223 free on the node** — `ssh root@gpu 'ss -ltnp | grep -E ":(2222|2223)\b"'`:
   empty before the first C09 sync (ServiceLB binds a hostPort per Service).
4. **Warpgate pods under PSS `restricted`** —
   `kubectl --context gpu get ns warpgate-admin warpgate-dev warpgate-approvals ntfy -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{.metadata.labels}{"\n"}{end}'`:
   each shows `pod-security.kubernetes.io/enforce: restricted` (the C06
   per-entry word), and each namespace's pods run admitted. A rejection is
   answered by the C06 `pss:` value flip to `baseline` for that namespace and
   a deviation-log line (answer 12's escape hatch).
5. **The agent runtime holds no SSH credential** — inside the OpenChamber
   runtime pod: `ls -la ~/.ssh 2>/dev/null; env | grep -ciE 'ssh|warpgate'`:
   no private key, no agent socket, no Warpgate credential of any kind
   (hard rule 5; D-12 makes credential absence the control).
6. **Android/iOS ntfy `http` actions** — tap Approve with the app closed on
   each platform: if the action fires without opening the app, record it; if
   not, both paths use the `view` confirm page (C03's no-JS confirm page is
   the fallback and is already shipped).

### O-4 — Keycloak SSO clients and the scoped seed tokens

On the infra Keycloak (realm `SpencersLab`), register **two OIDC clients**, one
per bastion, each with redirect URI
`https://<instance-host>/@warpgate/api/sso/return` —
`https://warpgate-admin.gpu.spencerslab.com/@warpgate/api/sso/return` and
`https://warpgate-dev.gpu.spencerslab.com/@warpgate/api/sso/return`. The
redirect must match **exactly**: Warpgate 0.32.0 does not follow provider
redirects, so a mismatch dead-ends the login with no recovery path in the UI.
Create one human admin account per instance (answer 11) and hand the client
ids/secrets to Bitwarden as the `<legPath>-warpgate-sso-client-id/-secret`
items (O-1 roster). Then mint the **scoped API token** the C10 seed Job runs
as — restricted through `http.user_api_token_allowed_endpoints` to exactly:
`ConfigEdit`, `UsersCreate`, `UsersEdit`, `AccessRolesAssign`,
`AdminRolesManage`, `GitopsManage` (the endpoint set C10's call table needs,
provenance in its Review notes). The same `ConfigEdit` capability covers the
secret-backend endpoints C18 added (`GET` + `POST /@warpgate/admin/api/secret-backends`),
so the roster does not grow when leg O-13 enables the backend. Hand each token
to Bitwarden as
`warpgate-<instance>-api-token`. The seed Job fails with a named message on a
403 and never retries forever; it never falls back to the built-in admin.

### O-5 — ntfy users, tokens and phone enrollment

The exact copy-pasteable commands live in `charts/ntfy/README.md` (O-5
section): one publish-only user `approvals-svc` with write-only access to
`warpgate-dev-approvals` and `warpgate-admin-approvals` plus one token; one
read-only user per approver with one token per phone (the admin-topic grant
only for approvers allowed on the admin path). Run them in the ntfy pod:
`kubectl --context gpu -n ntfy exec --stdin --tty deployment/gpu-ntfy -- sh`.
Hand the `tk_...` publish token to O-1 as the `ntfy-publish-token` item; the
read-only tokens go to the phones and never come back to Git. iOS note
(answer 8): no upstream, so an iOS notification arrives when the app next
syncs — accepted cost, ntfy #1728.

### O-6 — install the target artifacts

Per target, over root/console, **one target at a time with a console open**
(hard rule 8): `scripts/warpgate-target/README.md` is the install guide, and
since the 2026-12-18 addendum it is a two-state flow — the drop-in ships as
`sshd-90-agents-migration.conf` (static keys and OpenBao-signed certificates
side by side) and `sshd-90-agents.conf` (final), installed at
`/etc/ssh/sshd_config.d/90-agents.conf`. Order of operations: install
`approve-exec` (0755, `/usr/local/sbin/`), then one
`bootstrap-target.sh --paths … --state migration --i-have-a-console-open`
pass with the client public keys from O-7 (`--dev-key` / `--admin-key`) and
the CA public keys from O-11 (`--dev-ca` / `--admin-ca` — the files
`openbao-ssh-setup.sh` printed); the installer writes the principals files,
installs the migration drop-in, runs `sshd -t` and reloads. The stop rule
(editor / pager / interpreter / package manager / `find` / `tar` / `env` /
`systemctl edit` refusals) stays armed for whatever the owner finally
writes. After the burn-in, per target:
`bootstrap-target.sh --state final` — the only path that removes the two
agent key files, and only after the drop-in swap and `sshd -t` — then
`--check-sshd` reruns V-9. Read the shape back any time with
`bootstrap-target.sh --check-sshd` (V-7/V-9 from the host, no live session).

### O-7 — key export and the seat fills

**SUPERSEDED (2026-12-18 addendum) — the token-mint step is gone, do not run
it.** The two audience-bound service-account token mints and the runtime
variables `MCP_DEV_TOKEN` / `MCP_ADMIN_TOKEN` they fed are retired together
with the dedicated agent service account: the endpoints are now guarded by
Keycloak client-credentials tokens that the C16 token-proxy pods mint and
inject (legs O-10/O-12). The remaining acts of this leg — the Warpgate client
public-key export and the seat fills — are unchanged and still required:

Install the exported Warpgate client public keys on the targets: read each
instance's `warpgate-client-key-pub` ConfigMap
(`kubectl --context gpu -n <warpgate-ns> get cm warpgate-client-key-pub -o jsonpath='{.data.id_ed25519\.pub}'`)
and install the line on each target the seat lists (O-6's bootstrap consumes
the same lines). Then fill the seat in `services/gpu/prod/values.yaml`:

- `warpgate-<path>.seed.exports.clientPublicKey` — the printed public key line;
- `warpgate-<path>.seed.exports.hostPublicKey` — the pinned known_hosts line
  for C11's `UserKnownHostsFile`, in exactly the form
  `[gpu-warpgate-<path>-ssh.warpgate-<path>.svc.cluster.local]:<port> ssh-ed25519 <base64>`
  (bracketed `[host]:port` because the port is non-standard). C25 moved the
  `default`-namespace known_hosts ConfigMap into the merged chart's tokenProxy
  role, and a seat's chart template reads only its own values root — so the
  same line also fills `warpgate-token-proxy-<path>.seed.exports.hostPublicKey`
  (one value, two fills: the bastion seat feeds the seed Job, the proxy seat
  feeds the ConfigMap the MCP pods mount).
- `warpgate-<path>.seed.knownHosts` — one `{host, port, key_type, key_base64}`
  entry per target, fingerprints **console-verified** (I-13), never read off
  the network.

Both export rows stay empty until this leg runs, and the seed Job blocks on
an empty value naming O-7 rather than shipping a key nobody verified. **Host-key
export gap:** Warpgate 0.32.0 serves **no API route** for the instance's host
key, so that line comes from the admin UI (Config → SSH → Host keys) by the
same operator copy — this is the roster addition the C10 ruling rode to the
PR's Open questions, and it is an O-7 act, not a repo fix.

### O-8 — the in-cluster OpenChamber wiring

Install the snippet (below) in the runtime's OpenCode config. The runtime is
the Coder workspace pod on gpu (answer 9); the endpoints authenticate with
Keycloak tokens that the C16 token-proxy pods mint and inject (leg O-12), so
the runtime holds **no credential at all** for these endpoints — the proxy
pods hold the client credentials and the agent cannot read them. Remove from
the runtime **every SSH private key, every agent socket and every
`~/.ssh/config` host entry** for Warpgate or the targets (D-12: credential
absence is the control). Keep OpenChamber's **UI password on** and the
**auto-accept / "start runs without approval" toggles off** — both are
load-bearing against the December 2026 advisories recorded in section 11, and
the approval gate is the product of this whole deployment.

**Warning that binds the reader:** OpenCode permissions are a convenience
inside the agent's own process — the runtime treats them as advisory. The real
controls are the missing credentials, the NetworkPolicies on the bastions and
MCP pods, and the target `sshd` wrapper. None of them depend on the agent
obeying anything.

#### The OpenCode snippet (written against OpenCode **V2**, docs fetched 2026-12-17)

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "servers": {
      "ssh-admin": {
        "type": "remote",
        "url": "http://warpgate-token-proxy-admin.default.svc.cluster.local:8612/mcp",
        "oauth": false,
        "enabled": true,
        "timeout": { "execution": 420000 }
      },
      "ssh-dev": {
        "type": "remote",
        "url": "http://warpgate-token-proxy-dev.default.svc.cluster.local:8611/mcp",
        "oauth": false,
        "enabled": true,
        "timeout": { "execution": 420000 }
      }
    }
  },
  "permissions": [
    { "action": "shell", "resource": "*", "effect": "ask" },
    { "action": "shell", "resource": "ssh *", "effect": "deny" },
    { "action": "shell", "resource": "scp *", "effect": "deny" },
    { "action": "shell", "resource": "sftp *", "effect": "deny" }
  ]
}
```

Read the snippet against the facts, not by taste:

- `mcp.servers` nesting is the **OpenCode-2 (V2) shape** and is marked
  **unverified** for the owner's runtime until they report the OpenCode
  version the OpenChamber build bundles (I-9 — not yet reported; O-8 owns it).
  On a V1 runtime the equivalent lives under a top-level `mcp.<name>` with
  `type: "remote"`, `url`, a single `timeout` in milliseconds and `enabled`
  (the addendum's File 6 spells it that way); `bash` replaces `shell` in the
  permission vocabulary. Check with `opencode --version` before applying, and
  treat this paragraph, not the snippet, as the migration note.
- The `execution` timeout is **420000 ms (420 s) — deliberately above the
  server's own `CALL_TIMEOUT_S=330`**, so the MCP server's fail-closed
  timeout (exit 77/78/79 semantics) fires before the client gives up. Lower it
  below 330 s and the client can time out a command the wrapper is still
  deciding on.
- `oauth: false` is required: the endpoints authenticate by the bearer header
  the token proxy injects, and OpenCode arms OAuth by default on remote
  servers. The addendum's §12 lists this support as unverified for the
  runtime's version — O-8 still owns reporting `opencode --version`.
- The `permissions` array is last-match-wins: the broad `ask` first, the three
  denies after. They deny the agent's *shell* from doing directly what the
  approval path exists to gate — the MCP tools are the only sanctioned route.

**Delivery shape:** this is a workspace-mountable ConfigMap, not a
workstation file — the snippet rides a ConfigMap mounted at the runtime's
OpenCode config location. There is no companion Secret and no token
environment: the runtime holds no credential at all for these endpoints —
the C16 token-proxy pods (`charts/warpgate`, tokenProxy role, seats
`warpgate-token-proxy-dev` / `-admin`) hold the client credentials, inject
the bearer header on every request and refresh it before expiry, and the
agent cannot read any of it:

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: warpgate-opencode-config
  namespace: default
data:
  opencode.jsonc: |
    <the snippet above>
```

### O-9 — run the acceptance tests, record evidence

Run T-1..T-18 (T-16 is not applicable) against the live deployment and fill
section 8's evidence cells (command, output, timestamp). Triage the board's
Timeout/Review columns as they land.

### O-10 — the Keycloak MCP clients (addendum Phase 1)

Run the C13 object script on the infra Keycloak (realm `SpencersLab`,
image 26.8.3 — above the addendum's 26.6 floor):

```bash
scripts/warpgate-keycloak/create-mcp-clients.sh \
  --realm SpencersLab --i-am-the-operator
```

The script is idempotent (get-then-create-or-update per object) and
creates exactly the Phase 1 set: roles `mcp-dev`/`mcp-admin`, scopes
`aud-ssh-dev`/`aud-ssh-admin` with their audience + realm-role mappers,
clients `openchamber-dev`/`openchamber-admin` (confidential,
service accounts on, standard flow and direct grants off,
`fullScopeAllowed: false`, matching scope as default, access-token
lifespan 300 s) and the two service-account role grants. The admin
password is read hidden and never rides argv; the client secrets are
never printed — retrieve each with the `kcadm get clients/<uuid>/client-secret`
command the script prints at the end of its run.

Verify both clients with V-1 (secret on stdin; the script prints only
`iss`, `aud`, `roles`, `lifetime` and exits non-zero on any violation):

```bash
echo '<client-secret>' | scripts/warpgate-keycloak/create-mcp-clients.sh \
  --verify openchamber-dev --realm SpencersLab
echo '<client-secret>' | scripts/warpgate-keycloak/create-mcp-clients.sh \
  --verify openchamber-admin --realm SpencersLab
```

Store the two client ids/secrets as Bitwarden **login** items named
`openchamber-dev` and `openchamber-admin` (O-1 roster rows;
`username` = client id, `password` = client secret) and hand over the
two item UUIDs — C16's sentinels consume them. Rollback (only needed if
Phase 1 is abandoned): delete the two clients, then the two scopes, then
the two roles, in that order — `scripts/warpgate-keycloak/README.md`
carries the exact commands.

### O-11 — initialise OpenBao, run the SSH CA setup, revoke the root token (addendum Phase 3)

After `gpu-openbao` syncs and the `openbao-unseal` / `openbao-ca` objects
exist (ESO + cert-manager), from a trusted shell **in /tmp** (the script
writes the two CA public keys into the working directory):

1. Initialise once (`bao operator init` against the listener); hand the
   recovery keys and the root token to the named recipient **out of band** —
   never Git, a Secret or a report (the one secret that originates in the
   cluster; addendum Phase 3 step 4).
2. Run `scripts/openbao/openbao-ssh-setup.sh --i-am-the-operator` (root
   token on hidden stdin; idempotent; refuses a sealed instance by name).
   It creates the two mounts with separate ed25519 CAs, the
   `agent-dev`/`agent-admin` roles (5-minute certs, one principal each, no
   extensions), the path-scoped policies, the Kubernetes auth roles bound
   one SA + namespace each (the chart-derived `gpu-warpgate-dev` /
   `gpu-warpgate-admin` names, A-Q8), and the stdout file audit device.
3. Validate — this leg owns **V-4** (pod restart unseals with no manual
   step), **V-5** (two different ED25519 CA fingerprints), **V-6**
   (SA-scoped sign rights; cross-path denied; `valid_principals=root`
   errors), **V-11** (disabling the dev auth role kills the dev path within
   seconds, admin unaffected) and **V-12** (sealed fails both paths, no
   command runs; restart unseals) — plus one snapshot restore into a
   scratch instance. Exact commands: `scripts/openbao/README.md`.
4. `scripts/openbao/openbao-ssh-setup.sh --i-am-the-operator --revoke-root`
   last (hard rule 5): `token revoke -self` is the final mutating call and
   the script prints the `lookup-self` refusal as the proof.

Rollback: delete the two mounts, the three policies and the three auth
roles — nothing depends on OpenBao until Phase 4.

### O-12 — install the snippet, strip every token from the runtime (addendum Phase 2 step 5)

Prerequisites: leg O-10 landed (both Keycloak clients exist, the two Bitwarden
login items are minted and the `custom-values/gpu` UUID legs of the two token
seats are filled — their ExternalSecrets Ready), and both
`warpgate-token-proxy-*` seats of `charts/warpgate` (tokenProxy role) synced.

1. Install the O-8 snippet in the runtime's OpenCode config (the ConfigMap
   delivery shape of O-8). The URLs are the two proxy seats' Service DNS
   names on 8611/8612 — the runtime dials the token proxies, never the
   ToolHive proxies directly.
2. Remove every token from the runtime: the retired
   `MCP_DEV_TOKEN` / `MCP_ADMIN_TOKEN` variables and whatever issued them
   (the O-7 mints, the `warpgate-mcp-tokens` Secret if it was ever created)
   leave the runtime's environment and config — the addendum's own words,
   "Remove MCP_DEV_TOKEN and MCP_ADMIN_TOKEN and whatever issued them".
   After this step the runtime holds no credential at all for these
   endpoints.
3. Validate — this leg owns **V-2** (401s for missing and wrong-audience
   tokens), **V-3** (approved command works through the proxy across three
   token lifespans; no bearer token in env or opencode.json) and **V-13**
   (disabling the Keycloak client fails at the MCP endpoint after one
   lifespan). Report the runtime's `opencode --version` (the addendum's §12
   row lists `"oauth": false` support as unverified for that version).

Rollback: restore the previous snippet; the OIDC side rolls back by
restoring the previous `mcpOidcConfigs` block in `services/gpu/prod/values.yaml`.

### O-13 — enable the OpenBao secret backend, pilot targets, finalize client keys (addendum Phase 4; Phase 6 steps 3–4)

Prerequisites: leg O-11 complete (OpenBao unsealed, mounts `ssh-dev`/`ssh-admin`
with the auth roles `dev-warpgate`/`admin-warpgate` bound to the chart-derived
ServiceAccounts `gpu-warpgate-dev`/`gpu-warpgate-admin`); both `charts/warpgate`
seats synced at the shipped inert state (`secretBackend.enabled: false`); the
base run's T-1..T-18 evidence on file (the deploy gate).

**Trust precondition — read before flipping anything.** Verified 2026-12-18
against the Warpgate v0.32.0 source: its Vault/OpenBao client trusts ONLY the
OS root store. The HTTP connector hardcodes `root_cert: None`
(`warpgate-tls/src/rustls_helpers.rs`, `configure_http_tls_connector`), vaultrs'
`VAULT_CACERT`/`VAULT_CAPATH`/`VAULT_SKIP_VERIFY` are explicitly ignored
(`warpgate-secrets-vault/src/lib.rs`), and `tls_skip_verify` is the only
switch — which the addendum's hard rules forbid. The chart therefore renders
the `openbao-ca` ConfigMap (the CA's PUBLIC certificate) but there is no
Warpgate surface that reads a mounted PEM, so no mount points at anything yet.
Before enabling a backend the owner must pick one:

- **(a) Plan B (the named alternative):** serve the OpenBao API on a
  public-CA certificate for a LAN host name, so the OS trust store verifies
  it. Added exposure, stated: the API gets a name that resolves beyond the
  cluster, so the 8200 listener becomes reachable from wherever that name
  resolves — the in-cluster NetworkPolicies still gate it, but the address
  surface grows. Requires explicit owner approval.
- **(b) Wait for an upstream trust surface** (a CA-bundle field or env on
  the backend), at which point the seat edit that fills `caPem` also adds
  the mount through the upstream chart's `volumes`/`volume_mounts` values.

Never `tls_skip_verify` — the render guard fails on it, and the runbook does
not override the guard.

Phase 4, per instance (one at a time, root session open on the pilot target):

1. Read the listener CA (public certificate):
   `kubectl -n openbao get secret openbao-ca -o jsonpath='{.data.ca\.crt}' | base64 -d`
2. In the seat block of `services/gpu/prod/values.yaml`: fill
   `secretBackend.caPem` with that PEM, flip `secretBackend.enabled: true`,
   and give ONE target the pilot auth — `auth: {kind: certificate,
   backend: openbao-dev, mount: ssh-dev, role: agent-dev}` on the dev seat
   (`openbao-admin` / `ssh-admin` / `agent-admin` on the admin twin). The
   render guard refuses any cross-path name, an empty allowed-path list, an
   empty role/address, skip-verify, or an empty CA.
3. Sync; the PostSync seed Job creates the backend through
   `POST /@warpgate/admin/api/secret-backends` (GET-first, never deletes;
   403 on the endpoint fails the Job naming the missing permission — the
   O-4 roster already carries `ConfigEdit`).
4. Open one session on the pilot target. Record the OpenBao audit entry's
   sign-request fields (addendum Phase 4 step 6) and the sshd log line
   `ED25519-CERT ... key ID warpgate:<user>:<session ID>` (V-8).
5. `source-address` experiment (addendum Phase 4 step 7): add the instance's
   egress IP as a `/32` `default_critical_options` entry to the role
   (`bao write ssh/roles/<role> ...`), open a NEW session. Keep it if the
   certificate is accepted; remove it if Warpgate rejects — the sshd
   `Match ... Address` block already enforces the restriction. D-G: both
   paths share one egress address, so the option cannot discriminate paths
   here; the experiment is recorded either way.

Rollback: flip the target's `auth` back (or delete the per-target `auth` —
the instance default `publickey` returns) and re-sync; the stored client key
is still on the target. The backend itself is deleted in the admin UI
(Config > Secret backends) — the seed never deletes one.

Phase 6 step 3 (only after EVERY target is final and the burn-in ended):
remove the old client keys from both instances — admin UI, SSH > Client
keys (the addendum: "Remove the old client keys from both Warpgate
instances only after every target is final"; there is no admin-API delete
route worth scripting for a one-time act). Do NOT remove a key from a
target before that target passed the Phase 5 gate (hard rule 1).

Phase 6 step 4 (optional, owner-timed): fill `seed.serviceUserAllowedSourceRanges`
with the two MCP pods' egress ranges; the seed then applies the verified
`allowed_ip_ranges` field (`PUT /@warpgate/admin/api/users/{id}`, resent
verbatim around it) on the next sync. Empty changes nothing.

Phase 6 step 5 — rotate the two MCP keys at the agreed 30-day interval:

1. Mint the new pair as the Password-Manager login items
   `dev-warpgate-mcp-key` / `admin-warpgate-mcp-key`, OVERWRITING the
   existing items — the item names and their UUIDs stay, so no chart or
   ExternalSecret changes and the one-item-two-readers equality survives.
2. Update the Warpgate credential for the service user (admin UI: the user's
   public-key credential) with the new public key.
3. Restart the MCP pod through the ToolHive restart annotation, reusing the
   existing Secret name so the MCPServer does not change:
   `kubectl -n default annotate mcpserver.toolhive.stacklok.dev mcp-ssh-dev mcpserver.toolhive.stacklok.dev/restarted-at="$(date +%s)" --overwrite`
   (and the `mcp-ssh-admin` twin).
4. Record the rotation date here; the interval is the addendum's 30-day
   default.

## 6. Phase-gate checklist

- [ ] **Phase 0** — pin table (section 2) recorded; Barman "not installed" is
      deliberate (answer 10).
- [ ] **Phase 1** — O-1 complete: the 18-item Password-Manager roster minted,
      every UUID leg replacing every I-1 placeholder, the solver token reused
      (no second mint); O-2 window approved and the ESO bump landed with the
      34-ExternalSecret Ready count intact and the six watched workload pods
      healthy.
- [ ] **Phase 2** — CNPG clusters healthy (`psql` through `-rw` works in-namespace,
      fails cross-namespace); **no backup legs exist** (answer 10).
- [ ] **Phase 3** — both Warpgate instances synced: SSO config live (C09),
      seed Job green (O-4 tokens scoped, `seed.knownHosts` filled from I-13,
      exports filled from O-7), the human admin linked (C10 step 5).
- [ ] **Phase 4** — listeners answer on 10.0.22.205:2222/2223 (O-3 checks 2-4);
      netpol enforcement confirmed (O-3 check 1) or recorded as inert.
- [ ] **Phase 5** — ntfy users/tokens exist (O-5); the approval service renders
      `APPROVALS_BASE_URL`; phones enrolled; iOS behavior observed (O-3 check 6).
- [ ] **Phase 6** — O-6 complete on every target, one at a time, console open,
      `sshd -t` before every reload; sudoers filled from I-6. Addendum
      finalization per target after the burn-in: `bootstrap-target.sh
      --state final` (the only path that removes the two agent key files),
      then `--check-sshd` reruns V-9.
- [ ] **Phase 7** — O-12 complete: snippet in the runtime pointing at the
      two token-proxy seats, the runtime holds no MCP token at all, and the
      runtime is cleaned of SSH credentials (O-3 check 5); the runtime
      reaches both token proxies and nothing else.
- [ ] **Close** — T-1..T-18 evidence recorded (section 8); deviation log
      additions written (section 7).

## 7. Deviation log (seeded from `DECISIONS.md`; open for later additions)

Each row names the runbook section it departs from. D-5 is void — kube-vip is
not installed.

| D | Departure (source: DECISIONS.md) | Departs from |
|---|---|---|
| D-1 | No `external-secrets`/`cnpg-system`/`toolhive-system` namespaces — the operators already run in `default` on gpu | Phase 0/1 namespace layout |
| D-2 | No `WARPGATE_ADMIN_TOKEN` (inert without a CLI flag the chart cannot pass); desired state synced through the admin API (`x-warpgate-token`); human replacement is one endpoint-scoped user API token | Phase 3 GitOps step |
| D-3 | Release names `gpu-warpgate-admin`/`gpu-warpgate-dev` and namespace `warpgate-approvals` (repo naming rule) | Phase 3 naming |
| D-4 | `ssh-admin`/`ssh-dev` run in `default` on the shared ToolHive platform, not in `mcp-dev`/`mcp-admin` namespaces | Phase 7 |
| D-5 | **VOID** — kube-vip privileges never applied; kube-vip not installed (answer 2) | — |
| D-6 | Pins: Warpgate chart 0.3.0 / app 0.32.0, ToolHive 0.80.0, ESO bumped to 2.15.0, CNPG 1.31.0, PG `17.5-19-bookworm` | Phase 0 pin table (section 2) |
| D-7 | One shared egress address, not two — the target address pin no longer tells dev from admin; separation rests on keys, accounts, databases, netpols | Section 3 contract; Phase 4/6 |
| D-8 | No backups at all — a lost PVC means re-install + GitOps re-sync + target `authorized_keys` re-roll | Phase 2; T-16 (section 8) |
| D-9 | Listeners are 10.0.22.205:**2222** (admin) / **2223** (dev), not both 2222 — ServiceLB binds one hostPort per Service | Section 3 contract |
| D-10 | C01 upgrades gpu's ESO 0.19.1 → 2.15.0 — reason REPLACED 2026-12-19 (A-Q15): fleet parity with the infra seat and leaving the retired registry, not a provider requirement | Phase 1; leg O-2 |
| D-11 | **Superseded (2026-12-18 addendum)** — the dedicated agent SA and its audience-bound mints are retired; the endpoint identity is now a Keycloak client per path (audiences `ssh-admin`/`ssh-dev`, Cedar role gate, token proxy the only caller); dated history, kept in DECISIONS.md | Phase 7; legs O-7/O-8 → O-12 |
| D-12 | "The agent host has no route to target port 22" is not enforceable with the runtime in-cluster — the control is credential absence + key pinning + netpols, admitted rather than glossed | Phase 4 boundary; O-3 check 5 |
| D-A | The token proxy is its own pod per path in `default`, not the addendum's loopback sidecar: the workspace pod's uid-1000 shell + `fsGroup: 1000` cannot be kept from reading anything a uid-1000 sidecar can, so the client secret leaves the agent's pod entirely at the cost of the literal `127.0.0.1:8611` | addendum §4 chain / Phase 2 step 4 |
| D-B | One proxy Deployment per path, not one process with two listeners: a compromised dev proxy then holds no admin credential | addendum Phase 2 step 4 |
| D-C | The proxy image follows the repo's calendar-tag idiom (`:main` + `pullPolicy: Always` + the named follow-up to the first `:yy.mm.N`) rather than the addendum's digest pin — the fleet's build lane publishes calendar tags and Renovate can only follow a tag | addendum house conventions "Pin images by digest"; section 10 PIN-ME row |
| D-D | **Superseded by the 2026-12-19 ruling (C21)** — the OpenBao unseal key now arrives through a namespace-local `bitwarden-login` Password-Manager store (`charts/openbao` renders it; the read is the item's `password`, D-O), not the fourth project's cluster-scoped store and not the addendum's `bitwarden-fields` read either | addendum File 1 |
| D-E | The target drop-in is renamed to the addendum's name (`sshd-90-agents-migration.conf` / `sshd-90-agents.conf`, installed as `/etc/ssh/sshd_config.d/90-agents.conf`) and the two states' diff is pinned by test to exactly the two `AuthorizedKeysFile` lines — nothing was installed on any target when the rename landed, so it is free | base C05's `sshd-99-warpgate.conf` name; leg O-6 |
| D-F | The in-cluster ToolHive hop stays plaintext: "verifies TLS to Keycloak and ToolHive" is honoured wherever TLS exists — the Keycloak hop is https, the in-cluster proxy hop has none | addendum Phase 2 step 4 |
| D-G | The addendum's "dev and admin egress IPs" are one address (D-7 stands): the `source-address` critical option cannot discriminate paths here, ships off by default, and the sshd `Match … Address` block keeps doing that job; the Phase 4 experiment is still run and recorded | addendum §5 / Phase 4 step 7; section 3 contract |

D-H, D-I and D-J (the Keycloak objects as an operator-run script, `charts/openbao`
as a wrapper chart owning its CA chain, the token-proxy seats in `default`) are
recorded in `DECISIONS.md` and surface in section 12 where a reader meets them;
they are not runbook departures from a base-runbook section, so they carry no
table row here.

## 8. Acceptance-evidence table (T-1..T-18; fill the last cell as you run)

| Test | What it proves | Expected result | Evidence (command, output, timestamp) |
|---|---|---|---|
| T-1 | Approve path end to end | Agent runs `hostname` on a dev target; approver taps Approve; one notification with the exact command; output returned; exit 0 | |
| T-2 | Deny path | Approver taps Deny → exit 77; agent receives the do-not-retry message and stops | |
| T-3 | Timeout path | Nobody answers → exit 79 after 300 seconds; command never ran (check a marker file) | |
| T-4 | Fail-closed on outage | Approval service stopped → exit 78; command never ran | |
| T-5 | Single-use tokens | Approve twice and replay the approve request with curl → second use rejected | |
| T-6 | One notification per command | Two commands back to back → two notifications; approving the first does not run the second | |
| T-7 | No shell/transfer/forward | From an mcp-dev pod: `ssh -tt`, sftp, scp, `-L`, `-R`, `-D` through dev-warpgate → all refused | |
| T-8 | No privilege escalation | Approved `sudo -n true`, `su -`, `pkexec true` on the dev path → all fail | |
| T-9 | Admin allowlist holds | Approved allowlisted `sudo -n` on the admin path succeeds; approved `sudo -n /bin/sh` fails | |
| T-10 | Address pin (narrowed by D-7) | SSH as agent-dev with the correct key from any source other than the cluster address 10.0.22.205 → authentication fails | |
| T-11 | Lateral movement blocked | From mcp-dev: connect to admin-warpgate:2222, to a target on port 22, and to either Warpgate admin API → all blocked | |
| T-12 | Host-key stability | Delete each Warpgate pod; reconnect with strict host-key checking → host key unchanged; sessions, users and targets intact | |
| T-13 | Audience binding | Call each ToolHive proxy without a token and with a token for the other audience → both rejected | |
| T-14 | No secrets in Git | Search the OpenChamber runtime, Git repository, ConfigMaps and Helm values for private keys and tokens → none found (the static half is `surface.sh` t20) | |
| T-15 | Three logs agree | Warpgate session list + exec log, the approval service log and the ToolHive audit log show the same T-1 command with matching time and hash | |
| T-16 | Backup restore | **not applicable — owner answer 10, no backups**; there is no restore to run | n/a |
| T-17 | Wrapper filesystem lock | An approved command writing to the agent account's home directory and to `/etc/ssh/authorized_keys/` → both writes fail | |
| T-18 | Fail-closed on ntfy outage | Stop ntfy, then run a command → denied by timeout or service error; command never ran | |

## 9. Runtime notes

- **No shell in the Warpgate image.** Debug with an ephemeral container:
  `kubectl --context gpu -n warpgate-<path> debug -it <warpgate-pod> --image=busybox --target=warpgate -- sh`.
- **Key rotation needs a pod restart** through the ToolHive annotation
  `mcpserver.toolhive.stacklok.dev/restarted-at` on the `mcp-ssh-admin` /
  `mcp-ssh-dev` MCPServers — a rotated Bitwarden item id or key does not
  reach the running pod on its own.
- **One replica per component**: a single gpu node means a node drain takes
  **both** bastions down together. There is no failover to test.
- **No database backups** (answer 10): a lost CNPG PVC means a re-install plus
  a GitOps re-sync plus a re-roll of the target `authorized_keys` with the new
  client key.
- A request whose token fails Keycloak verification answers **401**, never
  falls back (V-2/V-13); the token proxy refreshes its client token before
  expiry on its own, so a persistent 401 is a Keycloak-side problem (leg
  O-10), never something to work around at the runtime.
- An unattended run that waits on an approval and times out **is the intended
  behaviour** (exit 79, T-3): the wrapper fails closed and the command never
  runs. Do not "fix" it by pre-approving.
- **Audit and telemetry** (C11 AC9): both MCPServers carry
  `audit: {enabled: true}` (the CRD's only audit field); telemetry is
  **unset — no referent** on gpu (the CRD's only knob references an
  `MCPTelemetryConfig` that does not exist here, and inventing a field is
  forbidden). The independent records for T-15 are Warpgate's session log,
  the approval service log and the Kubernetes audit trail.
- The token-proxy seats' netpols pin the runtime user
  `com.coder.user.username: thehackmeister` (`charts/warpgate`, tokenProxy role,
  `.Values.tokenProxy.netpol.callerUsername`; C17 moved the runtime from-leg out of
  `charts/warpgate/templates/netpol-mcp-ssh-dev-proxy.yaml` and its admin
  twin — the workspace
  now dials the token proxy, and the ToolHive proxies admit only their own
  seat's pod): a **second runtime user is a policy edit**, not a cluster
  accident — add the new user's from-leg at the seat before the second
  runtime dials, or the seat refuses it.

## 10. Owner-visible items (they ride the PR, not a fix)

- **ssh alias (C27) — the one public host this round adds.**
  `ssh.spencerslab.com` is the Warpgate admin path's **web front door**
  (admin UI + browser web-SSH), HTTPS only (A-Q18: the raw SSH lane
  stays unpublished — the SSH CLI stays on the node address
  `10.0.22.205` ports 2222/2223, unchanged). The hub chain is crowdsec +
  user-allowlist-remote with **no hub SSO hop** (A-Q19: Warpgate's own
  login is its Keycloak round trip). external-dns publishes the CNAME →
  `proxy-remote.spencerslab.com` at the deploy window — the one
  outside-visible act of the round; the deploy watcher confirms the DNS
  change lands. The LAN host `warpgate-admin.gpu.spencerslab.com` is
  unmoved (the alias adds a route; it does not move the host).
  **Operator host (AC5):** the operator front door is the public alias.
  The instance's OIDC view is the owner-side item: the O-4 Keycloak
  clients name `https://warpgate-admin.gpu.spencerslab.com/@warpgate/api/sso/return`,
  and if the operator uses the public alias, adding the
  `https://ssh.spencerslab.com/…` redirect URI to that client is an
  owner-side Keycloak edit — named here, not made against C13's record.
- **aislop false positives (six legs, one class):** the
  hardcoded-secret heuristic reads key NAMES and `$VAR` references as
  credentials — four `<instance>-password`/`-sso-client-secret` placeholder
  legs in `custom-values/gpu/prod-values.yaml`, one
  `client_secret: "$WARPGATE_SSO_CLIENT_SECRET"` in `charts/warpgate/values.yaml`,
  and (C17's record, 2026-12-18) one leg in
  `charts/warpgate/templates/secret-warpgate-token-proxy.yaml`
  — the same key-name heuristic class. Renaming or silencing is forbidden
  (the placeholders are the design); the PR's aislop leg reports these errors
  until O-1's mints land or the gate config allowlists the files. Owner
  decision. (Note: with `--base`, the CI-pinned 0.20.0 and the local 0.24.3
  BOTH report the six recorded legs; earlier "zero" readings were invocation
  artifacts — a missing `--base` or a pre-C17 tree.)
- **Host-key export gap:** no v0.32.0 API route exists for the instance host
  key; the O-7 admin-UI copy is the only path. Recorded, not fixable repo-side.
- **C10 store-ruling delta — LANDED, PM-era:** the 2026-12-17 ruling (one
  keypair item, both readers point there) survives the 2026-12-19 PM-only
  swap in substance: the seat's `<legPath>-warpgate-mcp-key` leg and the proxy
  seat's `<legPath>-warpgate-mcp-key` leg (same key, different seat blocks —
  C25 moved the proxy side out of the umbrella top level with the ES) carry
  the SAME item UUID, both read through
  their namespace-local `bitwarden-login` stores, so nothing is pending here —
  the UUID equality is the whole guarantee now that the store-condition fence
  is gone.
- **Cedar `multiValuedClaims` (C17 open question):** C13's realm-role mapper
  writes `roles` as a flat MULTI-VALUED access-token claim and the served
  ToolHive 0.80.0 CRD exposes `authzConfig.multiValuedClaims`; C17 set
  nothing (the chunk specifies only the two nested-inline policies — flagged,
  not silently added). If ToolHive needs the claim declared for set-`contains`
  semantics, that is a follow-up decision. Final review / owner.
- **Token-proxy image pin (C16's named follow-up):** the seat pins
  `:main` + `pullPolicy: Always` (D-C) because no calendar tag exists until
  the first build fan runs on main after merge. When that fan publishes
  `containers/warpgate-token-proxy/<20yy.M.N>`, move the pin off `:main` +
  `Always` to the first `:yy.mm.N` and record its digest in
  `.agents/notes/warpgate-version-pins.md`.
- **Warpgate CA-trust rung (O-13's trust precondition):** Warpgate 0.32.0
  has no private-CA trust surface for its Vault/OpenBao client (source-verified
  2026-12-18). The owner must pick **Plan B** (serve the OpenBao API on a
  public-CA certificate for a LAN host name — added exposure, the 8200 address
  surface grows) or **wait for an upstream trust surface** before any backend
  enablement. The merged change stays inert either way. O-13 carries both
  rungs; the decision is the owner's.

## 11. Unverified items

- The OpenCode snippet's V2 spelling (section 5 O-8) until the owner reports
  the runtime's OpenCode version (I-9).
- kube-router netpol enforcement on Flannel vxlan (O-3 check 1) — assumed
  enforced per k3s defaults until observed.
- ServiceLB source-IP preservation (O-3 check 2) — the shipped datapath says
  it is lost; the check records what the audit log actually sees.
- **OpenChamber GitHub Security tab** (read 2026-12-17,
  `github.com/openchamber/openchamber/security/advisories`): the tab lists 22
  published advisories and as of that read **every one has a patched version**
  — the open item for this deployment is not an unfixed CVE but the pin gap:
  the pinned 2.9.1 (8 Dec 2026) sits inside the vulnerable range
  (`< 2.10.2`, patched 2.10.2) of the 2026-12-16 batch of 18 advisories,
  three of them Critical — GHSA-j9rj-mjxr-7w6v (workflow listing evaluates
  repository code), GHSA-546q-3fq7-2429 (passwordless server: cross-site form
  posts / DNS rebinding reach shell commands) and GHSA-5fvg-xhj5-p57h (trust
  assessment misses `mcp.servers`, a repo can start a local MCP server on
  open). The mitigations this runbook already mandates are the mitigations
  those advisories name: the UI password stays **on** (it disarms the
  passwordless paths of GHSA-546q-3fq7-2429 and the earlier GHSA-q3x4-48pp-f458,
  fixed in 2.9.0) and the auto-accept toggle stays **off** (GHSA-wg9w-9hrf-r659
  is a rendered page switching a session to auto-accept). The O-8 owner should
  either raise the runtime to ≥ 2.10.2 or record the accepted risk beside this
  line.
## 12. Addendum part — Keycloak identity and short-lived SSH certificates (2026-12-18)

**What this part is.** The repo-shaped adaptation of the owner's 2026-12-18
addendum (`HANDOFF-addendum.md` in the ticket folder is the text of record —
this page adapts, it does not restate). It lands where an operator looks: the
legs are O-10..O-13 in section 5, the deploy gate is 12.6, the validation set
is 12.8, the troubleshooting rows are 12.9, the deviations are section 7's
D-A..D-G rows. The addendum's own hard rules and the base runbook's above bind
every leg here. The A-Q1..A-Q14 batched round's self-selections (best guesses
on the plan's recommended options, posted on PR #388) are recorded in
`STATE.json` `question_breach` and ticket `QUESTIONS.md`; a user answer still
lands as a card change.

### 12.1 The chain

The dev path (the admin path is identical with admin names, its own client,
audience, mount, CA and Unix account — and one shared egress address, D-G):

OpenCode (inside OpenChamber, in-cluster Coder workspace) → **token proxy**
(its own pod per path in `default` — D-A/D-B, the repo-shaped adaptation of
the addendum's loopback listener: 8611 dev / 8612 admin; obtains a Keycloak
client-credentials token for `openchamber-dev`/`openchamber-admin`, sets
`Authorization` on every request) → **ToolHive proxy** for MCPServer
`ssh-admin`/`ssh-dev` (verifies issuer, signature, expiry, audience; the
Cedar policy requires role `mcp-dev`/`mcp-admin` — Keycloak is verified here
and nowhere else) → **MCP server pod** (`ssh -T mcp-dev:<target>@<bastion>
-- <command>` over the static key — unchanged, and it stays a static key by
fixed decision: Warpgate accepts no SSH user certificate inbound) →
**Warpgate** (authenticates the key, records the session, logs the exec
string; logs in to OpenBao with its Kubernetes service-account token —
chart-derived `gpu-warpgate-dev`/`gpu-warpgate-admin`, A-Q8; asks
`ssh-dev/sign/agent-dev` for a 5-minute certificate) → **target sshd**, user
`agent-dev`, from `10.0.22.205` (trusts only that path's CA in its
`Match User … Address …` block; `ForceCommand /usr/local/sbin/approve-exec`
is the enforcement point) → **approval service** → **ntfy** → **human**.

The Keycloak realm objects themselves are not GitOps (D-H: this repo manages
no Keycloak realm): they ship as the operator-run script
`scripts/warpgate-keycloak/create-mcp-clients.sh` (leg O-10). OpenBao joins
gpu as a GitOps application — `charts/openbao`, a wrapper chart that owns its
own CA chain (D-I) — serving these two SSH mounts and nothing else.

### 12.2 Where enforcement happens / where it does not

**Where enforcement happens.** Whether a command runs: only the `approve-exec`
wrapper on the target, after a human approves that exact command. Which
account a path can become: the target's sshd, by `Match User … Address …`,
CA trust and the principals file. Which endpoint a token can call: ToolHive,
by audience and role.

**Where it does not happen.** Keycloak does not authenticate anything past
the ToolHive proxy. The certificate's key ID names the Warpgate service user,
not a Keycloak identity. OpenBao cannot tell which Warpgate user a sign
request is for — it limits which account a Warpgate instance can obtain a
certificate for, nothing more. OpenCode's permission rules and the token
proxy are conveniences inside the agent's reach. **Treat the agent host as
hostile.**

### 12.3 Independent enforcement layers (outermost first)

Keycloak client → ToolHive audience + Cedar → NetworkPolicy → Warpgate →
OpenBao → target sshd → `approve-exec` → Unix account.

The secret-delivery layer under them is **namespace-local store + item-UUID
discipline**, not a provider-enforced project (the 2026-12-19 ruling,
accepted as shipped): one vault account sits behind every webhook store, so
any namespace holding a `bitwarden-*` store can read ANY item in the vault by
UUID. What separates the paths is each seat's own leg set (a seat's render
names no peer prefix), the namespace-local stores (a namespace with no store
reads nothing), the NetworkPolicies, the namespaces and the targets' own sshd
— never the store.

### 12.4 Non-goals and guardrails (the fences on this whole part)

- No Keycloak anywhere in the Warpgate→OpenBao path.
- The MCP-pod→Warpgate hop keeps its **static key** — no replacement.
- No host certificates and no change to host-key handling.
- No target account provisioning from Keycloak — no PAM, no SSSD (Warpgate,
  not the agent, is the SSH client).
- The approval service, ntfy, the `approve-exec` wrapper and the sudo rules
  are untouched.
- OpenBao serves these two SSH mounts and nothing else — it is not a general
  secret store; application secrets stay in Bitwarden. No OpenBao HA.
- Guardrails: do not weaken or bypass `approve-exec`; do not let any
  agent-reachable identity approve, sign for the other path, or read the
  unseal key; do not write a secret to Git/values/ConfigMaps/logs/report
  (recovery keys and the root token leave the cluster to the operator out of
  band — the one exception in direction); do not auto-accept host keys; do
  not add extensions or force-command to roles; do not remove static keys
  before burn-in ends; do not run `helm install` or edit live objects by
  hand; never guess — `[ARTIFACT MISSING]` / `[NEEDS VERIFICATION]`, stop
  when a hard rule would break.

### 12.5 Apply order (the addendum's §8, in this page's words)

1. Keycloak objects (leg O-10's script), then the Bitwarden items, then the
   `bitwardenIds` values in `custom-values/gpu/prod-values.yaml`.
2. The OIDC config + Cedar policy (`services/gpu/prod/values.yaml`'s
   `mcpOidcConfigs` and `authzConfig` seats — C17), then the token proxies
   (`charts/warpgate`, tokenProxy role, seats `warpgate-token-proxy-dev`/`-admin`
   with their File-2 ExternalSecrets), then the O-8 snippet in the runtime
   (leg O-12).
3. The `charts/openbao` application with its unseal-key ExternalSecret and
   NetworkPolicy; initialise once (leg O-11); then
   `scripts/openbao/openbao-ssh-setup.sh`.
4. Warpgate secret backends (seed Job, leg O-13); one pilot target per
   instance with the migration drop-in (`scripts/warpgate-target/`).
5. Remaining targets; burn-in (7 days default); the final drop-in state.

### 12.6 Phase 0 / deploy gate (a gate on execution, not a blocker on this branch)

The addendum's first Phase 0 box — "Base runbook complete; T-1 to T-18 pass
**today**, not from an earlier run" — is **false on 2026-12-18**: the base PR
is open and unmerged, legs O-1..O-8 have not run, no target is installed. So
**no addendum deploy step runs before the base runbook's T-1..T-18 pass on
the same day**: every addendum deploy act (Keycloak changes, OpenBao init,
backend enablement, the pilot flip, the per-target rollout, Phase 6
finalisation) rides legs O-10..O-13 behind the base run's T-1..T-18 evidence
(V-14 is that rerun). What the repo already answers, so the gate is narrower
than it looks:

| Phase 0 box | Answered by the repo |
|---|---|
| Warpgate ≥ v0.30.0 on both instances | pinned `0.32.0` (section 2) |
| ToolHive serves `toolhive.stacklok.dev/v1beta1` | operator `v0.80.0` live (section 2) |
| Keycloak ≥ 26.6 for federated client auth | `26.8.3` on infra (`charts/keycloakx`) |
| ESO serves `external-secrets.io/v1` | v1 live; the bump window is leg O-2's |
| cert-manager internal CA for the OpenBao listener | `v1.19.3` live; the internal CA is now owned by C14's namespace (`charts/openbao`'s selfsigned → CA → Issuer chain, D-I) |
| OpenBao chart/app pin | `0.30.9` / app `v2.7.4` pinned (`.agents/notes/warpgate-version-pins.md`) |

What stays the owner's: the base T-1..T-18 run itself; the Password-Manager
item mints (O-1, including the `openbao-unseal-key` item); the ESO
upgrade window (O-2); target inventory and root access (I-5/I-13, O-6); the
off-cluster snapshot destination confirmation (the repo ships A-Q6's
self-selected SeaweedFS static PV/PVC — O-13 owns the flip and the restore
test); the recovery-key recipient (O-11, out of band); and the admin-API
permission answer for the secret backends (A-Q5's self-selection is "yes,
seed Job"; a "no" turns O-13 step 3 manual). NetworkPolicy enforcement and
the per-target clock check are O-3/O-13 observations, not repo facts.

### 12.7 Runtime notes for the addendum's legs

- The snippet's single home stays section 5's O-8 (t20's law) — this part
  does not carry a second copy; leg O-12 installs that snippet and strips
  every token from the runtime.
- Key rotation and the pod-restart note in section 9 apply unchanged; the
  30-day MCP-key rotation is leg O-13's Phase 6 step 5.
- A persistent 401 through the token proxy is a Keycloak-side problem (leg
  O-10), never something to work around at the runtime — the proxy refreshes
  its client token before expiry on its own.

### 12.8 Validation V-1..V-14 (the addendum's §9, in section 8's evidence style)

Run in order, component first, end to end last. Record command, output and
time for each (leg O-9's evidence discipline applies here too). Exact
commands for V-1, V-4..V-6, V-11, V-12 live in `scripts/warpgate-keycloak/README.md`
and `scripts/openbao/README.md`; V-7/V-9 run from the host through
`scripts/warpgate-target/bootstrap-target.sh --check-sshd`.

| Test | What it proves | Command / procedure | Expected result | Evidence (command, output, timestamp) |
|---|---|---|---|---|
| V-1 | Token claims per client | `echo '<client-secret>' \| scripts/warpgate-keycloak/create-mcp-clients.sh --verify openchamber-dev --realm SpencersLab` (and the admin twin) | `iss` is the realm URL; `aud` includes the path's audience and not the other; `roles` includes the path's role; `lifetime` 300 | |
| V-2 | 401s for missing/wrong-audience tokens | curl each ToolHive proxy endpoint (`mcp-mcp-ssh-admin-proxy`/`-dev` in `default`) without a token, then with the other path's token | both rejected with 401 | |
| V-3 | The approved path through the proxy | run an approved command through each token proxy across three token lifespans; grep the runtime's env and opencode config for bearer tokens | the command works each time; no bearer token in env or opencode.json | |
| V-4 | Restart unseals with no manual step | `scripts/openbao/README.md` V-4: delete the OpenBao pod, watch it come back | unsealed with no manual step | |
| V-5 | Two separate CAs | `scripts/openbao/README.md` V-5: read both mounts' CA configs | two different ED25519 CA fingerprints | |
| V-6 | SA-scoped sign rights | `scripts/openbao/README.md` V-6: sign with each Warpgate SA's token | dev signs `ssh-dev/sign/agent-dev` only; cross-path denied; `valid_principals=root` errors | |
| V-7 | Target sshd shape | `scripts/warpgate-target/bootstrap-target.sh --check-sshd` on a target in migration state | CA + principals + ForceCommand shape; a wrong address falls to `/bin/false` | |
| V-8 | The certificate identity chain | open one session; read the target sshd log and the Warpgate session list against the OpenBao audit entry | `ED25519-CERT` line with key ID `warpgate:<user>:<session ID>` matching both records | |
| V-9 | No global CA trust | `--check-sshd`: grep the target's effective sshd config | no global `TrustedUserCAKeys` — only the per-Match one | |
| V-10 | Keys gone after Phase 6 | per finalised target: `ls /etc/ssh/authorized_keys/` | no authorized_keys files for `agent-dev`/`agent-admin` | |
| V-11 | Role disable is instant | `scripts/openbao/README.md` V-11: disable the dev auth role, try both paths | dev path dies within seconds; admin unaffected | |
| V-12 | Sealed means dead | `scripts/openbao/README.md` V-12: seal OpenBao, run a command on both paths, restart | both paths fail and no command runs; restart unseals | |
| V-13 | Client disable propagates | disable a Keycloak client, call its endpoint | fails at the MCP endpoint after one lifespan | |
| V-14 | The whole base still holds | rerun base T-1..T-18 | all pass — this is also the gate that opens the addendum's deploy sequence (12.6) | |

### 12.9 Troubleshooting (the handoff's named key rows)

**[ARTIFACT MISSING]:** the handoff summarises the addendum's §10
troubleshooting table, §12 unverified-items table and §13 reference links
rather than including them — they live "in the owner's message" — so the full
three tables cannot be reproduced from the text of record. This page states
that, lists what it does hold (the key rows the handoff names, below, each
with its check and fix — plus the verified answers this run could ground),
and the plan asks the owner for the three tables (open question A-Q12)
instead of inventing rows. No invented troubleshooting or reference row
appears anywhere on this page.

| Symptom | Check | Fix / answer |
|---|---|---|
| `valid_principals` mismatch on a sign or login | the certificate's principal vs the OpenBao role's `allowed_users` and the target's principals file | one principal per role, by fixed decision; never widen a role to "fix" it |
| 403 on a sign path | the policy bound to the auth role vs `<mount>/sign/<user>`; the backend's allowed-path prefixes | prefixes are never empty (empty allows any path) and never cross-path — the chart's render guard refuses both |
| Kubernetes auth denial from Warpgate | the auth role's bound SA + namespace vs the chart-derived `gpu-warpgate-dev`/`gpu-warpgate-admin` | rebind the role (A-Q8 names); the token TTL is 15m |
| 503 from the Warpgate secret backend | OpenBao sealed state (V-12) | unseal; a sealed OpenBao fails both paths by design |
| Warpgate backend/path errors after a seat edit | the seat's `secretBackend` block vs the render guard's refusals | the guard names the offending field; fix the values, never the guard |
| `source-address` rejection on a new certificate | whether the Phase 4 experiment kept the option | D-G: both paths share one egress address, the option cannot discriminate — remove it; the sshd `Match … Address` block enforces the restriction |
| Host-key trust prompt hang | Warpgate's `knownHosts` for the target (I-13) | never auto-accept (hard rule 3); fill `seed.knownHosts` from the console-verified fingerprint |
| Every certificate login fails on one target | clock offset on that target | must be under 10 s — certificates live five minutes |
| Principal mismatch at sshd | `AuthorizedPrincipalsFile /etc/ssh/principals/%u` content | the principals file names exactly the account for that path |
| Login refused although the key is right | source address vs the `Match … Address` pin | only `10.0.22.205` is admitted (D-7); anything else is refused by design |
| Command runs without approval, or exits without the wrapper | `ForceCommand` in the effective sshd config | the final catch-all `Match` forces `/bin/false`; migration-state blocks keep `approve-exec` only |
| Exit 77 / 78 / 79 from `approve-exec` | which one: 77 deny, 78 approval-service outage, 79 timeout | each is the intended fail-closed answer (T-2/T-4/T-3); never pre-approve |
| ToolHive 401 **with** a valid token | `jwksAllowPrivateIP` on the MCPOIDCConfig | **verified answer (C17):** `login.spencerslab.com` resolves to 10.0.77.59 (private), so the config needs `jwksAllowPrivateIP: true` or every authenticated request 401s |
| Cedar denies a caller that holds the role | the `roles` claim shape in the access token | the claim is a flat multivalued top-level `roles`; the `authzConfig.multiValuedClaims` question is open (section 10) |
| Keycloak `unauthorized_client` / `invalid_client` | client type + enabled grants vs the client-credentials flow | confidential, service accounts on, standard flow and direct access grants off; wrong client id/secret pair from Bitwarden |
| ESO store/login errors on the new ExternalSecrets | the store's Ready state and the O-2 bump window | `kubectl --context gpu get secretstore -A`; a not-Ready store is leg O-2's window, not a values tweak |
| `{{ .secretKey }}` consumed by Helm instead of ESO | `engineVersion: v2` on the target template | the repo's house-convention shape; C14's chart test grades the render |
| ArgoCD drift on an ESO-owned Secret | `ignoreDifferences` with `jqPathExpressions` | add the ignore expression; never edit the manifest to match the cluster |
| OpenCode prompts OAuth on the MCP endpoints | the snippet carries `"oauth": false` | required — OpenCode arms OAuth by default on remote servers; runtime-version support is leg O-12's report |
| A cluster-level setting applies on one node only | gpu is single-node k3s | any cluster-level setting is applied on every k3s server node, not one (Phase 0 row) |
