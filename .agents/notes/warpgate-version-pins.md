# Warpgate Phase 0 version pins (AD-252 C01)

The Phase 0 pin table for the two-bastion Warpgate deployment on the **gpu**
cluster, required by the card's runbook before Phase 1 work starts. Each row
carries the version this ticket pins, what serves it, the method that answers
the same question next time, and the read date. C12 mirrors this table into
`.agents/notes/warpgate-runbook.md`.

A **live** row is a read of what gpu runs today through the read-only cluster
MCP, not a value copied from a chart or the runbook.

| Component | Pinned version | Chart or image reference | How verified | Read |
|---|---|---|---|---|
| Kubernetes (gpu) | `v1.36.5+k3s1` (node `gpu`, 10.0.22.205, containerd 2.3.4-k3s1.36) | k3s on openSUSE Tumbleweed | live `v1 Node` read | 2026-12-16 |
| External Secrets Operator — **before** | chart `external-secrets-0.19.1`, images `oci.external-secrets.io/external-secrets/external-secrets:v0.19.1` | seat `external-secrets-bitwarden: version 1.0.10` from the retired `ownyourio.github.io` registry | live `apps/v1 Deployment` read (controller, webhook, cert-controller, all 1/1) | 2026-12-16 |
| External Secrets Operator — **after** (this chunk) | wrapper `2026.12.2` → chart `2.15.0`, images `ghcr.io/external-secrets/external-secrets:v2.15.0` | `https://git.spencerslab.com/api/packages/curatedforest/helm` | forge helm ledger read (newest published `external-secrets-bitwarden` is 2026.12.2) plus the `helm template` render of the seat | 2026-12-16 |
| External Secrets Operator — fleet reference | infra runs the same wrapper `2026.12.2` / chart 2.15.0 | `services/infra/prod/values.yaml` | repo read, cross-checked against the same registry ledger | 2026-12-16 |
| CloudNativePG operator | `1.31.0` (chart `0.30.0`) — meets the runbook pin | `gpu-cloudnative-pg` in `default`, six healthy Clusters | live `apps/v1 Deployment` read (image tag and chart label) | 2026-12-16 |
| cert-manager | `v1.19.3` | `cert-manager` / `-cainjector` / `-webhook` in `default`, `cert-manager.io/v1` served | live `apps/v1 Deployment` and `api_resources_list` reads | 2026-12-16 |
| ToolHive operator | `v0.80.0` (CRD `toolhive.stacklok.dev/v1beta1`) — above the runbook's 0.77.0 floor | `toolhive-operator` in `default`, 16 MCPServers | live `apps/v1 Deployment` and `api_resources_list` reads | 2026-12-16 |
| Warpgate | chart `0.3.0`, application `0.32.0` | `oci://ghcr.io/warp-tech/helm-charts/warpgate`, image `ghcr.io/warp-tech/warpgate` | `helm show chart oci://… --version 0.3.0` and the OCI tag ledger (0.3.0 is the newest chart); `warp-tech/warpgate` release `v0.32.0` (2026-12-08) | 2026-12-16 |
| app-template (AD-252 C24) | `5.4.0` on the merged `charts/warpgate` (A-Q21 — the merged chart inherits C23's pin through the vendored tarball; the fleet's other charts stay at `5.0.1` until the AD-345 sweep) | `charts/warpgate/charts/app-template-5.4.0.tgz` + the `Chart.yaml` dependency | repo read (C24, 2026-12-19) | 2026-12-19 |

The addendum's Phase 0 floor for Warpgate is `v0.30.0` — SSH user certificates
do not exist before it — and the pinned `0.32.0` is above it, so the
certificate path this whole addendum lives on is served by the existing pin.
| OpenBao (AD-252 addendum) | chart `0.30.9`, app `v2.7.4`, image `quay.io/openbao/openbao:2.7.4` @ `sha256:6e7c059d654591ae0bc342e9d86d7f8e8c63ecc3353d1b7ea9087da302969908` (manifest list) | `https://openbao.github.io/openbao-helm` — the newest published pair; clears GHSA-xjrm-7q3h-qvj3 (denial of service in earlier 2.7.x builds), the advisory the addendum's Phase 0 row warns about | `helm search repo openbao/openbao --versions` + the quay.io tag API (`manifest_digest` of tag `2.7.4`), both read live 2026-12-18; the wrapper pins the digest (charts/openbao/values.yaml) | 2026-12-18 |
| Keycloak (AD-252 addendum) | `26.8.3` — above the `26.6` floor federated client authentication with Kubernetes service-account tokens needs | `charts/keycloakx/values.yaml` (`tag: 26.8.3`), infra-hosted | repo read 2026-12-18 (the floor is the addendum's Phase 0 row; nothing below 26.6 may serve the C17 clients) | 2026-12-18 |
| OpenCode (AD-252 addendum) | `2.5.1` (npm `@opencode/cli`) | `charts/coder/coder-templates/kubernetes/main.tf` — the pinned `opencode_version` default the Coder template installs | repo read 2026-12-18 (the addendum's `opencode --version` row; the runtime's actual version is leg O-12's read) | 2026-12-18 |
| Token proxy image (AD-252 addendum) | `:main` + `pullPolicy: Always` with the named follow-up (D-C) — no calendar tag exists until the first build fan runs on main after merge; record the first `containers/warpgate-token-proxy/<20yy.M.N>` stamp and its digest here, then move the pin off `:main` + `Always` | repository `git.spencerslab.com/curatedforest/warpgate-token-proxy` (seat blocks in `services/gpu/prod/values.yaml`, PIN-ME comment carried) | repo read of the landed seats (C16, 2026-12-18) | 2026-12-18 |
| OpenBao snapshot destination (AD-252 addendum) | SeaweedFS STATIC PV/PVC pair via `seaweedfs-csi-driver` (A-Q6's chosen destination — off-cluster from gpu; the repo carries no `seaweedfs-storage` StorageClass, so the pair follows `services/gpu/prod/templates/pvc-knowledge-seaweedfs.yaml`'s real shape); leg O-13 owns the seat flip (`snapshots.enabled`) and the restore test | `charts/openbao/templates/cronjob-snapshot.yaml` | repo read (C14, 2026-12-18) | 2026-12-18 |
| ntfy | `v2.38.4` | `binwiederhier/ntfy` — C07 installs it, nothing runs it on gpu yet | GitHub releases API, latest release | 2026-12-16 |
| Coder | `2.40.2` | `ghcr.io/coder/coder:v2.40.2` (chart 2.40.2) — gpu, and the host of the agent runtime | live `apps/v1 Deployment` read | 2026-12-16 |
| OpenChamber | owner-side, not a GitOps pin | the OpenChamber runtime of answer 9 is a Coder workspace process on gpu, so its version moves with the owner's install, not with this repo | not verified here; leg O-8 owns it | — |
| Barman Cloud plugin | **not installed** | `cloudnative-pg/plugin-barman-cloud` — deliberately absent | live gpu deployment read (no plugin object), owner answer 10 | 2026-12-16 |

## Rows gpu already satisfies

Two runbook Phase 0 rows need no install because gpu serves them today at or
above the pin: **CloudNativePG** (operator 1.31.0, chart 0.30.0 — the runbook's
expected version exactly, so the two Warpgate databases ride the existing
operator through `charts/cloudnative-pg` conventions) and **ToolHive** (operator
v0.80.0 with the `v1beta1` CRD, above the runbook's 0.77.0 floor, so C11 adds
two `MCPServer` entries and installs nothing). cert-manager v1.19.3 is the third
already-present piece, and it is what the Phase 1 internal CA and the C06
per-namespace certificates depend on. Deviation D-1 covers why none of these get
the runbook's own namespaces: ESO, CloudNativePG and ToolHive already run in
`default` here.

## Out of scope by owner decision

Backups are out (owner answer 10, deviation D-8): no Barman Cloud plugin, no
CloudNativePG `ObjectStore`, no `ScheduledBackup`, and no bucket credentials in
the leg O-1 roster. Recovery for a lost database is a re-install plus a GitOps
re-sync, and the targets' `authorized_keys` must be re-rolled with the exported
client key. `barmanObjectStore` is therefore absent from every chart in this
ticket by decision, not by omission, and runbook test T-16 is not applicable.

## Upgrade gate base (C01 AC8)

Recorded before the bump lands, as the numbers leg O-2 compares against in the
upgrade window: three ESO deployments (controller, webhook, cert-controller) at
`v0.19.1` each 1/1, `bitwarden-cli` (`tangowithfoxtrot/bw-cli:2025.1.2`) 1/1,
four `SecretStore`s (`bitwarden-fields`, `bitwarden-login`, `bitwarden-notes`,
`bitwarden-uri`) all Ready, and **34 `ExternalSecret`s in `default`, all
Ready=True** (live reads re-taken 2026-12-19; the 2026-12-16 read of 33
predates one sync). After the bump the same reads must show 34
plus this ticket's new stores' consumers Ready, and the four existing stores and
`bitwarden-cli` still Ready. A failed refresh on the gpu workload pods (coder,
litellm, n8n, flowise, langflow, open-webui) stops the chunk; no values tweak
papers it over. The bump also moves the controller image host from
`oci.external-secrets.io` to `ghcr.io`, so the window should watch for pull
errors as well as sync errors.

## Upstream issues this deployment plans around

- **Warpgate #3071** — PostgreSQL role passwords reach the audit log when the
  pgsql proxy listener is used on 0.32.0. C09 disables the pgsql listener, which
  closes it; nothing in this repo enables that listener.
- **Warpgate #950** — no way to restrict port-forwarding, so a target's
  `permitopen` cannot be narrowed from the Warpgate side. C05 pins the targets
  (`ForceCommand`, `permitopen`, `no-pty`, `command=` restrictions) for that
  reason.

## Pin handling notes

- The old "seat pin and objects land apart" note retired as MOOT with the
  2026-12-19 Password-Manager-only ruling: C21 ships no wrapper-chart content,
  the published `2026.12.2` chart matches the reverted tree byte for byte, and
  the ticket's stores are namespace-local objects rendered by the ticket's own
  charts. The O-2 window is a plain controller move (`v0.19.1` → `v2.15.0`).
- The Warpgate chart 0.3.0 declares `appVersion: 0.31.0`, so the chart's own
  default image tag is not 0.32.0. C09 sets the image tag explicitly — the tag
  form is `0.32.0`, no `v` prefix — and prefers a digest once its render names
  one.
- Renovate does not see OCI helm dependencies or fleet-registry calendar tags
  today (DECISIONS.md, Deferred), so the Warpgate chart pin and the two new
  container pins move by hand until the owner re-targets `renovate.json`.
- gpu is the first of the retired-registry ESO seats to move. `grow`, `home`,
  `media` and `monitoring` still pin `1.0.10` from `ownyourio.github.io`;
  `dev`, `gpu-ai`, `proxy-local` and `proxy-backup` carry no version at all and
  ride the in-tree chart on main, so they pick this chunk's templates up with
  their next base sync. Sweeping the four remaining retired pins is its own
  ticket (DECISIONS.md, Deferred), which is why C01 moved only this seat — and
  why the 2026-12-19 ruling keeps that single-seat move (A-Q15).
