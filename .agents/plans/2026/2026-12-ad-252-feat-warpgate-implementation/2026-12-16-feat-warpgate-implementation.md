# PLAN: Two isolated Warpgate SSH bastions with per-command human approval

*One plan of record, two parts: the base runbook C01–C12 (complete, approved) and the
2026-12-18 owner addendum C13–C20 — Keycloak identity at the MCP endpoints and OpenBao
5-minute SSH certificates toward the targets. `HANDOFF-addendum.md` is the addendum's
text of record.*

feature: 2026/2026-12-ad-252-feat-warpgate-implementation
card: `CARD.yaml` — BOARD RUN, coordinator-written at kickoff from one
`get_card_details` call (present; the reconciler refreshes it on human changes). Authoritative brief is the **card description**: the Dec 12
2026 Warpgate deployment runbook (phases 0–7, gates, T-1..T-18, inputs I-1..I-13).
Grounding: `EXPLORE.md` (repo + infra/dev clusters), `RESEARCH.md` (source-verified
feasibility), and the **gpu ground** section below (live-read 2026-12-16 after the
owner's cluster answer — EXPLORE never scouted gpu).

Owner round 2026-12-16 answered Q1..Q13; the answers are law for this plan and are
written into the chunks. `QUESTIONS.md` carries each answer and its rung.

**REPLAN 2026-12-18 (C13–C20).** The base plan C01–C12 is complete and approved; the
owner handed a second brief in-session, written verbatim into
**`HANDOFF-addendum.md`** — *Warpgate runbook addendum: Keycloak identity and
short-lived SSH certificates* (Dec 18 2026). The addendum is now part of this plan of
record: its work continues the chunk table at C13 in waves 7–11, its fixed decisions and
hard rules are recorded in `DECISIONS.md` under 2026-12-18, and its operator inputs ride
the same placeholder directive as the base runbook's I-1..I-13. Where the addendum
replaces a base decision, the replaced row is named in "Superseded by the addendum"
below and in `DECISIONS.md` — nothing here re-opens an answered base question.

**REPLAN 2026-12-19 (C21, one pending chunk).** **OWNER DECISION 2026-12-19**, taken
in-session after the run reached its PR end state: **stick with Password Manager only** —
the Bitwarden **Secrets Manager** shape is dropped, and because leg O-1 never ran nothing
was minted, so the unwind is repo-side only. The delta is one executable chunk,
**C21** (wave 12), and it moves exactly one subsystem: *how secrets reach the cluster*.
The approval service, the bastions, the seed Job, the token proxy, the target artifacts
and the whole Keycloak/OpenBao side are byte-stable. C01/C06/C08/C09/C10/C11/C14/C16/C20
keep their `done` records and each carries a dated **Re-scope 2026-12-19** section naming
the ACs the ruling supersedes; the two rows in the chunk table marked
**[re-scoped 2026-12-19]** are C01 and C14 (C16 re-scope resolves to *no delta*).

Two of that replan's own premises were measured false on 2026-12-19 and are corrected
here, in the plan's words rather than in a chunk's: the lab's five Password-Manager
webhook stores are **namespaced `SecretStore`s in `default`** (live read on seven
clusters: zero `ClusterSecretStore` objects anywhere; `git grep kind: ClusterSecretStore
origin/main` → no hits), so they cannot serve another namespace, and gpu's
`external-secrets:v0.19.1` controller **already reconciles every field the ticket's
templates use** (34 ExternalSecrets Ready, 23 of them `engineVersion: v2` templates, 7
with `deletionPolicy: Delete`, 13 with per-item `sourceRef.storeRef`). The first
correction voids the "C16 template fix" ask and forces C14's store to be namespace-local;
the second removes the bump's *only stated reason* — but the owner then ruled, in the same
session's batched round, to **KEEP THE BUMP** for fleet parity and to get gpu off the
retired chart registry, so leg **O-2 stays live** as the run's sharpest edge with its base
count re-read at **34 Ready ExternalSecrets**. Evidence and consequences: `DECISIONS.md`
under 2026-12-19, including the round's two overrides of the plan's guesses (A-Q15 keep the
bump, A-Q17 one item per value) and the one it accepted as shipped (A-Q16, the weakened
store fence).

**RESTRUCTURE 2026-12-19 (C23–C27, five pending chunks).** The same day, at the PR end state
(22 chunks done, review-full APPROVED, PR #388 open at `470a6d44e`), the owner issued a
chart-restructuring directive with four parts: ntfy again on the `helm-chart-creation` idiom at
the current app-template version with its ingress through the service's generic config; the
separate warpgate charts under a single `warpgate` chart; the AD-252 templates in
`services/gpu/prod` moved into the chart; and an alias named `ssh` that proxy-local serves. The
delta is **C23–C27** (waves 14–18), the earlier decisions all stand (Password-Manager-only
delivery, the five namespace-local stores, `property: password`, C22's per-consumer leg pairing,
the `2026.12.2` seat pin, `charts/external-secrets-bitwarden` byte-identical to `origin/main`),
and every done chunk keeps its record byte-intact with a dated pointer. Ground facts, the
consolidation boundary and the mechanism are in the section
**"Restructure 2026-12-19 (owner chart directive)"** below and in `DECISIONS.md` (D-S..D-W); the
five genuine forks rode one batched round (A-Q18..A-Q22) with their best guesses already taken, so
the waves ran without parking. **That round closed the same day: four answers confirmed the plan and
A-Q20 overruled one** — the two bastion front doors move to the generic config as well, so the merged
chart ships no Ingress object at all, four `default` aliases carry four hosts, the certificate roster
holds at two (the bastion *process* still mounts the key pair) and the costs the plan named when
asking — no `websecure` pin on a cluster with no redirect and no https-only `Middleware` to restore
it, and the inherited `default-llama-timeouts` servers transport — are accepted as shipped. C26 grows
M → L with that answer; ids, waves and dependencies do not move, and there is no C28 (A-Q18 kept raw
SSH out, A-Q19 kept the hub chain at crowdsec + user-allowlist, A-Q21 confirmed the `5.4.0` bump,
A-Q22 confirmed the token-proxy joining). Consequences and the amended D-T: `DECISIONS.md`,
"restructure round closed 2026-12-19"; the answers themselves: `QUESTIONS.md`.

**FINAL REVIEW 2026-12-19 (C22, one pending chunk).** The whole-plan review over C01–C21
came back **CHANGES_REQUESTED**: two defects that sit *between* chunks, both recorded where
they live (`chunks/C06.md` BLOCKER, `chunks/C08.md` + `chunks/C09.md` MAJOR) and neither a
re-scope. Remediation rides **C22** (wave 13, depends_on C21) and fixes exactly two things.
(1) `charts/warpgate-ns`'s only custom-values sentinel has no leg on the route the
ApplicationSet actually hands the chart (`charts/base/templates/appset-charts.yaml:36`
merges `{shared-storage}` with `index $.Values $appName`), so its four solver
ExternalSecrets would ship `OVERRIDE_VIA_CUSTOM_VALUES` into live objects and the ticket's
four namespaces would get no TLS — proven this session by rendering the real element (4
sentinel hits today, 0 with the leg). (2) three templates declare `deletionPolicy` at
`spec.deletionPolicy`, a path the served CRD prunes (`spec` properties are `data, dataFrom,
refreshInterval, refreshPolicy, secretStoreRef, syncWindows, target`; the field lives at
`spec.target.deletionPolicy`, default `Retain`), so the retired-credential law silently does
not hold. Both are name- and key-preserving: C21 AC5's frozen Secret set stands and O-1's
18-item roster does not grow (the reused solver item already exists). One consequence the
review did not spell out and this plan does: the code half alone reddens five green legs
(t2/t10/t12/t13/t25 share a sentinel sweep that counts the pre-existing TOP-level leg as a
pairing site, measured by simulation), so C22 carries the sweep's re-anchor to pair per
consumer in the same round, and the new whole-tree element arm (`t32`) closes the class for
every seat. The PR body the same review called stale is NOT chunked — it is the coord/deploy
leg. Facts and rejected alternatives: `DECISIONS.md` under 2026-12-19 (D-P, D-Q).

## Goal

Deploy two fully isolated Warpgate bastions (`warpgate-admin`, `warpgate-dev`) on the
**gpu** cluster from GitOps, each in its own namespace with its own CloudNativePG
database, its own Bitwarden-sourced secrets, its own SSH listener port and its own client
key, so an in-cluster OpenCode/OpenChamber agent can run a command on an external VM only
as an SSH exec request that a human approves on their phone through ntfy. The repo side is
four new charts, one ESO upgrade, two new containers, the target-hardening artifacts and
the ToolHive wiring; the enforcement point itself (target `sshd` + `approve-exec`) ships as
reviewed, placeholder-filled files the operator installs.

**Addendum goal (2026-12-18, C13–C20).** Make Keycloak the identity that authenticates
the agent at the two ToolHive MCP endpoints, and replace each bastion's long-lived SSH
client key toward the targets with 5-minute certificates signed by an OpenBao SSH
certificate authority — while the per-command approval gate on the targets behaves
exactly as it does today. The repo side is the Keycloak object script, the OpenBao
application and its SSH-CA setup program, the token-proxy image and chart, the
Keycloak+Cedar endpoint swap, the bastion's secret-backend and certificate-target wiring,
the two-state target drop-in set, and the runbook's addendum part.

## Superseded by the addendum (the base rows that no longer hold)

| Base row | What the addendum puts in its place |
|---|---|
| Answer 9 / D-11 / C11: `MCPOIDCConfig` `warpgate-sa` of type `kubernetesServiceAccount`, audiences `mcp-ssh-dev`/`mcp-ssh-admin`, and the dedicated `openchamber-mcp` ServiceAccount | Keycloak issuer with audiences `ssh-dev`/`ssh-admin` plus a Cedar role gate (C17); `warpgate-sa` and `openchamber-mcp` are **deleted** in the same commit — no live mintable identity without a job |
| O-7's audience-bound token mints and O-8's `MCP_DEV_TOKEN`/`MCP_ADMIN_TOKEN` delivery | A token proxy holding each path's own Keycloak client credentials; the runtime keeps no bearer token at all (C16, C17) |
| The Warpgate→target hop authenticating with the stored `mcp-dev`/`mcp-admin` client key (C05's `authorized_keys` install, C09's `auth.kind: publickey`, C10's key export) | A 5-minute OpenBao-signed certificate per session (C14, C15, C18, C19). The static key stays installed and usable **through** the migration and is removed only in Phase 6 — the addendum's hard rule 1 |
| C05's `sshd-99-warpgate.conf` (key + address pins) | `90-agents.conf` in two reviewed states — CA + principals + address match, with the key line present only during migration (C19) |
| C09's Phase 0 assumption that no third-party service is added to gpu | OpenBao joins gpu as a GitOps application, used for these two SSH mounts and nothing else (C14; addendum non-goals) |

Unchanged by the addendum, and checked by a leg so the claim is not rhetorical:
`approve-exec`, the approval service, ntfy, the sudoers rules, the host-key pinning and
the MCP-pod-to-Warpgate static key (Warpgate accepts no SSH user certificates inbound).

## Superseded by the 2026-12-19 owner ruling (Password Manager only)

The owner's in-session decision of 2026-12-19 — after this plan reached its PR end state —
drops the Bitwarden **Secrets Manager** shape. Nothing had been minted (leg O-1 never
ran), so there is no BSM project, machine account, token or secret to unwind anywhere;
the change is repo-side only and rode one chunk, **C21** (wave 12, landed the same day — the
pending chunk this plan now carries is **C22**, wave 13, from the final review below). The rows it
retires:

| Row | What replaces it |
|---|---|
| Owner answer 3 (2026-12-16) and the whole C01 BSM design: `bitwarden-sdk-server`, its cert chain, three project-scoped `ClusterSecretStore`s, the hand-placed `bitwarden-token-<project>` Secrets | Password Manager only, on the webhook stores the lab already runs against its one `bitwarden-cli` deployment (five on the chart today, four on gpu's seat before the window). `charts/external-secrets-bitwarden` returns **byte-identical to `origin/main`** — a nine-cluster chart this ticket does not touch, **while gpu's seat pin still moves** to the forge wrapper under A-Q15 |
| The ticket's cross-namespace secret reads, which BSM served through cluster-scoped project stores | **Five namespace-local `bitwarden-login` `SecretStore`s** rendered by the ticket's own charts (four from `charts/warpgate-ns`, one from `charts/openbao`), dialling the shared bw-cli by FQDN. No `bitwarden-fields` store ships: under A-Q17's one-value-per-item rule nothing reads a custom field |
| **D-10**'s *reason* (BSM has no provider without the bump). **The bump itself STAYS** — owner ruling on A-Q15, same session: gpu moves to the forge-published wrapper `2026.12.2` / controller `v2.15.0` for fleet parity and to leave the retired `ownyourio.github.io` registry. Leg **O-2 stays live** | The capability half of D-10 is retired, its move is not: measured live 2026-12-19 on gpu's `v0.19.1`, 34 ExternalSecrets Ready, 23 already running `target.template.engineVersion: v2` (with `mergePolicy`), 7 `target.deletionPolicy: Delete`, 13 per-item `data[].sourceRef.storeRef`, and the operator ClusterRole writes Secrets cluster-wide — so the bump carries no *new* template-shape risk either way, and C21's shipped shape is proven on both ESO versions the window can leave gpu on. C01's two-step landing note retires as **moot**, not deferred: C21 ships no wrapper-chart content at all |
| **D-D**: the unseal key arrives through a fourth BSM project (`bitwarden-openbao`) because the PM store cannot serve namespace `openbao` | The store *scope* fact stands (the PM stores are namespaced in `default` — no `ClusterSecretStore` exists on any cluster), the BSM half does not: **`charts/openbao` renders its own `bitwarden-fields` `SecretStore` into `openbao`**, dialling the shared bw-cli by FQDN, and the addendum's File 1 read (`property: unseal_key`) is kept verbatim |
| The per-project store fence ("the dev store's namespace list does not contain `warpgate-admin` and vice versa", C01 AC2 / T-10-class evidence) | **Weakened, named as weakened, and ACCEPTED AS SHIPPED by the owner (A-Q16).** One vault account sits behind every webhook store, so any namespace holding a store can read any item by UUID. The surviving controls are per-seat leg discipline, *namespace-local* stores (a namespace with no store reads nothing), the NetworkPolicies, the namespaces and the targets' own sshd — belts, not a wall. C21 AC4/AC7 grade them; DECISIONS D-L owns the wording; no second vault is bought |
| The plan's **D-N** roster grouping (one item per concern, seven seat legs collapsing to four) | **Superseded on the owner's A-Q17 ruling: one item per value.** All 21 leg keys stand, every value is its own login item read as `password`, O-1 is 18 new items + one reused + two at O-10, and the placeholder legs move 29 → 24 in `custom-values/gpu` (tree 67 → 62 expected) |
| C06 open question (b) (the solver token feeding two id spaces; mint a BSM copy or grow a second key) | **Closed with no new mint**: the four namespaces read the already-minted Password-Manager item `0f8504eb-…` through their own `bitwarden-login` store, the same item `charts/base` reads in `default` |

What this ruling does **not** move, and a leg grades each: every Secret name and Secret
key set the ticket publishes, the `creationPolicy: Owner` / `deletionPolicy: Delete`
laws, the sentinel↔custom-values 1:1 pairing (sentinels stay; only their pairing legs and
their prose re-pair), the 2026-12-17 one-keypair-two-readers ruling (its *mechanism*
becomes UUID equality, graded by the re-pinned `t18`), the token proxy's
`bitwarden-login` leg, and everything outside secret delivery — the approval service,
ntfy, `approve-exec`, the sudo rules, the bastions, the seed Job, the target artifacts,
the Keycloak objects and the OpenBao SSH CA model.

## Restructure 2026-12-19 (owner chart directive) — ground, boundary, and the rows it moves

The owner's four directives, verbatim, are quoted at the head of each chunk they land in
(`chunks/C23.md`, `chunks/C24.md`, `chunks/C25.md`, `chunks/C27.md`; C26 is the consequence of
directives 1 and 2 applied to the approval service). This section carries only what a reader
needs to judge the chunks: what was measured, where each workload belongs, and which plan rows
the restructure moves.

**Measured on 2026-12-19, in this plan session, read-only:**

- `charts/ntfy` already conforms to the ANTI-HYBRID idiom (one `app-template` dep, everything
  workload-shaped nested under `app-template:`, no loader, hand-written PVC + `existingClaim`,
  the four parent-side templates each naming the chart-root context they need). What does not
  conform is `templates/ingress-ntfy.yaml` — a chart-level Ingress where the skill's trio law
  puts ingress config on the service — and the dependency pin `5.0.1`.
- app-template census: 61 charts at `5.0.1`, **2 at `5.4.0`** (`charts/litellm`,
  `charts/blackbox-exporter`); the fleet sweep lives in a separate ticket
  (`2026-12-ad-345-dep-app-template-v5-4-0`). So "the current version" is `5.4.0` and the timing
  is A-Q21's.
- The generic config renders **every** Ingress into `namespace: default`
  (`services/gpu/prod/templates/generic-ingress.yaml:13,46`), takes `service:`/`port:` per
  entry, uses `cluster-wildcard-cert` for `clusterBase: true` and `wildcard-cert` for the
  optional `serviceName:` public host, stamps `default-llama-timeouts@kubernetescrd` on all of
  them (`:15-16`, its own TODO says llama-only), and carries no `router.entrypoints` pin.
- A `default` Ingress cannot back a Service in another namespace, so a namespaced workload needs
  a `default` ExternalName alias — already the lab's fan-out shape
  (`services/proxy-local/prod/templates/proxy/proxy-service.yaml:3-14`) and already honoured by
  the cluster's proxy (`allowExternalNameServices: true` at `charts/traefik/values.yaml:60,63`
  and `charts/base/templates/traefik-config.yaml:92,95`).
- A single chart can render one of several workloads per release: `controllers.<name>.enabled`
  exists in the vendored library schema (read off `app-template-5.0.1.tgz`'s
  `values.schema.json`; `persistence`/`configMaps`/`secrets` have it, `services`/`networkPolicies`
  do not, so per-seat object sets are graded, not assumed), and dependency `condition:` is
  already owner-used in this repo at `charts/home-assistant/Chart.yaml:13`.
- The eight files directive 3 covers are exactly `configmap-warpgate-host-key-pub-{admin,dev}`,
  `netpol-mcp-ssh-{admin,dev}{,-proxy}` and `secret-warpgate-mcp-{admin,dev}`
  (`git diff --name-status origin/main..HEAD -- services/gpu/prod/templates`), all
  `default`-namespace objects of the MCP access path. `serviceaccount-openchamber-mcp.yaml` is
  **verified deleted** (C17, `22cbc436e`).
- Retired chart directories strand nothing: the CI changed-set walks working-tree directories
  (`scripts/forgejo-tag-state.sh:159-166`), so a deleted chart is never a matrix cell and its
  old ledger tags stay harmless. No owner ledger leg.
- `ssh` is free as a host: no `ssh`/`warpgate`/`shell`/`terminal` key in any `subdomains:` roster
  in proxy-local (120 keys), proxy-remote (49), gpu (75) or gpu-ai (58). The gpu objects named
  `ssh-dev`/`ssh-admin` are the ToolHive MCPServers, a different kind.

**Base currency (read at plan time, action for the coordinator).** `origin/main` is **4 commits
ahead** of `470a6d44e` (main carries `chore(review): bump charts/rallly -> 2026.12.4`, the
AD-376..383 owner batch and a `charts/litellm` release bump). Two effects: the aislop `--changes`
read now shows two `charts/rallly` errors and the pre-existing wekan-mcp/card-runner/
provision-board warnings that are main-side content, not this run's — so **the gate baseline is
re-read after the catch-up rebase**, and the ticket's own recorded six findings stay the
comparator; and every count in this section (the app-template census, the seat-element arithmetic,
the placeholder census) was measured at `470a6d44e` and is re-measured at the first restructure
chunk's dev round. The rebase and the forced update of the pushed ticket branch are the
coordinator's `agent-deploy` leg under `pipeline-push-pr` (base currency, AD-296 C13), never a
plan-session act, and no ticket file collides with what main moved.

**The consolidation boundary** (the owner's rule is "depends on the service"; the full reasoning
and the rejected shapes are DECISIONS D-S): `charts/warpgate-ns` (scaffolding for the bastions'
namespaces), `charts/warpgate-approvals` (this ticket's approval service) and
`charts/warpgate-token-proxy` (this ticket's MCP-path token proxy) fold into **one**
`charts/warpgate`; `charts/openbao` (a general-purpose SSH CA with its own namespace, CA chain,
snapshots and future non-warpgate consumers) and `charts/ntfy` (a third-party notification
server, named separately in directive 1) stay their own charts. The seat set does not shrink:
six Applications, one chart, each seat enabling exactly one role.

**Plan rows this restructure moves** (the done chunks' own records are untouched):

| Row | What replaces it |
|---|---|
| "the ticket's charts are `warpgate`, `warpgate-ns`, `warpgate-approvals`, `warpgate-token-proxy`, `ntfy`, `openbao`" (the blast-radius arithmetic in C01–C22's notes: 30→31→33→35 appset elements) | Four seats point at `charts/warpgate`; the appset element count does **not** change (seats stay, charts merge), so every blast-radius figure in the earlier records stays true as history and C24's AC re-derives it |
| "each ticket namespace carries a `<ns>-tls` Certificate issued by `charts/warpgate-ns` and reads its solver Secret" (C06 AC3, C07/C08/C09's contract rows, the runbook's TLS rows) | Per the A-Q20 answer **all four** HTTP front doors move to the generic config in `default` behind four `ExternalName` aliases, so no Ingress reads a namespace-local Secret any more. Certificates and solver Secrets still stand at **two** namespaces because the bastion *process* mounts the pair through `warpgate.tls_cert_secret` (the guard still fails the render on a wrong word); `ntfy-tls` and `warpgate-approvals-tls` retire, nothing reading them. The **five** namespace-local `bitwarden-login` stores stay (the launch constraint). Shipped numbers: 0 chart Ingresses, 4 aliases, 2 certificates, 2 solver legs, 5 stores |
| "the AD-252 MCP access path's credential, known-host material and belts are umbrella templates reading the top-level `bitwardenIds`" | They become merged-chart templates of the token-proxy role, and their two legs move to their seat blocks — C22 D-P's rule applied to the new consumer, with the same UUIDs and the same one-item-two-readers law |
| "all four ticket hosts are LAN/cluster-scoped, none publishes, and the front doors pin the `websecure` entrypoint" (owner answer 7, the C08/C09 ingress headers, the runbook) | Still LAN hosts, but every one is served the generic way now and **none carries the `websecure` pin** (accepted cost, A-Q20: no redirect on this cluster and no https-only `Middleware` exists to restore it); **C27 adds one public host** `ssh.<domain>` fronting the admin front door, external-dns publishing a CNAME to `proxy-remote.<domain>`. The SSH *protocol* stays unpublished — A-Q18's answer is that the TCP lane is not wanted and no C28 exists |
| "`charts/external-secrets-bitwarden` byte-identical to `origin/main`", the `2026.12.2` seat pin, `property: password` reads, `target.deletionPolicy` | Untouched by every one of C23–C27, and each chunk carries an AC asserting it |

## Out of scope

- Logging into any target, editing any `sshd_config`, creating any Bitwarden item or
  Keycloak client, enrolling any phone, minting any ServiceAccount token, running
  `kubectl` against a cluster: all operator legs (§Operator legs). The repo ships what
  they apply.
- **Distinct per-instance egress IPs.** Owner answer 2 takes the runbook's own sanctioned
  relaxation: one shared egress address, so the target-side `Address`/`from=` pin names
  the cluster, not the instance. No kube-vip, no MetalLB, no egress gateway is installed
  (D-5 is void, D-7 records the consequence).
- **PostgreSQL backups.** Owner answer 10: run without them. No Barman Cloud plugin, no
  `ObjectStore`, no `ScheduledBackup` (D-8; T-16 is not applicable).
- Per-instance namespaces for the ToolHive servers and for the platform operators (ESO,
  CNPG and ToolHive already run in `default` on every cluster here) — D-1/D-4, accepted by
  answer 4.
- `agent-*` pipeline mechanics, board writes and the deploy read-back (coordinator step 10).
- Warpgate forking or patching; Warpgate's own per-connection approval (stays off); the
  `WARPGATE_ADMIN_TOKEN` mechanism (inert on the official chart — RESEARCH Ask 1).
- Any change to `~/.config/opencode/opencode.json` on a workstation: the runtime is
  in-cluster now (answer 9), so the config is delivered as an in-cluster Secret plus the
  snippet in C12, not by editing a developer machine.
- **Addendum non-goals (2026-12-18), restated as scope fences:** no Keycloak anywhere in
  the Warpgate→OpenBao path; no replacement of the static key on the
  MCP-pod-to-Warpgate hop; no host certificates and no change to host-key handling; no
  target account provisioning from Keycloak (no PAM, no SSSD); no change to the approval
  service, ntfy, `approve-exec` or the sudo rules; OpenBao used for these two SSH mounts
  and nothing else (application secrets stay in Bitwarden); no OpenBao HA. The addendum's
  fixed decisions and hard rules are recorded verbatim-in-meaning in `DECISIONS.md` under
  2026-12-18 and gated in the chunks.

## gpu ground (live, readonly MCP, 2026-12-16 — this replaces the infra/dev assumption)

| Fact | Value | Consequence |
|---|---|---|
| Nodes | one: `gpu`, InternalIP **10.0.22.205**, k3s `v1.36.5+k3s1`, openSUSE Tumbleweed | single egress address; no failover; a drain takes both bastions down |
| CNI | Flannel **vxlan** (`flannel.alpha.coreos.com/backend-type=vxlan`), podCIDR `10.42.0.0/24` | same as infra: policy enforcement is k3s' embedded kube-router agent — unproven, O-3 |
| LoadBalancer | **Klipper ServiceLB only**: one `LoadBalancer` Service in the cluster (`traefik`, ext IP `10.0.22.205`); no kube-vip/MetalLB objects, no `IPPool` | the two SSH listeners share `10.0.22.205` and **must use different ports** (svclb binds hostPort) → admin `2222`, dev `2223` |
| Kubernetes | v1.36 | `service.externalIPs` removed upstream — not an option (RESEARCH) |
| Storage | `local-path` (default), `seaweedfs-storage` (CSI) | CNPG uses `local-path` like every gpu cluster today |
| ESO | **controller + webhook image `external-secrets:v0.19.1`**, chart label `external-secrets-0.19.1`, pinned in `services/gpu/prod/values.yaml` as `external-secrets-bitwarden: version 1.0.10` from the **retired** `ownyourio.github.io` registry; 4 SecretStores, **33 ExternalSecrets** live (34 re-counted 2026-12-19, all Ready) | **[AMENDED 2026-12-19: the BSM half is superseded; the bump is KEPT by the owner's A-Q15 ruling.]** This row drove C01's prerequisite ("0.19.1 predates the BSM provider"); with Password Manager only the provider is not wanted, and the 2026-12-19 re-read shows 0.19.1 already reconciling every field the ticket's templates use (23 Ready `engineVersion: v2` templates, 7 `deletionPolicy: Delete`, 13 per-item `sourceRef.storeRef`) — so the bump is a parity/hygiene move now, not a capability one, and the seat pin **does** move (`2026.12.2`, forge registry) with leg O-2 owning the window over those 34. The infra reference row (`2.15.0`) is the parity target. |
| CloudNativePG | operator `1.31.0` (chart 0.30.0); 6 healthy Clusters in `default` | meets the runbook pin; new clusters ride the existing operator |
| ToolHive | operator `v0.80.0`, CRD `toolhive.stacklok.dev/v1beta1`, 16 `MCPServer`s in `default` (a `toolhive-system` namespace exists but is unused) | C11 adds two entries; D-4 stands |
| cert-manager | `v1.19.3`; `letsencrypt-prod` ClusterIssuer + `cert-manager-solver-token` ExternalSecret live | C06's per-namespace certificates work unchanged |
| Keycloak | **not on gpu** — the lab IdP runs on infra (`login.spencerslab.com`, realm `SpencersLab`) | Warpgate human-admin SSO (answer 11) points at that issuer; ToolHive does **not** use it (answer 9) |
| Agent runtime | **Coder `2.40.2` runs on gpu**; live workspace pod `coder-9539094a-…` (`com.coder.workspace.name=SpencersLab-Claud`, `com.coder.user.username=thehackmeister`) in namespace `default`, **ServiceAccount `default`** | this is OpenChamber's home (answer 9). `kubernetesServiceAccount` auth is viable in-cluster; the `default` SA is too broad to be the identity → C11 creates a dedicated SA |

Not scouted by EXPLORE (it read infra/dev): the ESO version skew, the absence of any
VIP/egress-split mechanism, and Coder living on gpu. All three are now live-read and are
the reason C01 grew a prerequisite, C02 lost a chart and C11 changed its auth source.

## Addendum ground (read live 2026-12-18, this session)

Everything below was read from a live source in this repo or on this machine, not
carried over from the addendum's prose. Each row kills one of the addendum's
[NEEDS VERIFICATION] / §12 entries; dev still re-checks the ones a chunk depends on.

| Fact | Value | Consequence |
|---|---|---|
| Warpgate certificates | v0.30+ feature (#2734, secret backends #2185); Warpgate always sets the key ID, so `allow_user_key_ids=true` is required; it asks for a 5-minute cert so `max_ttl ≥ 5m`; the issued key ID is `warpgate:<user>:<session>` | The pinned 0.32.0 clears the floor; C15's role fields and V-8's log line come from the docs, not from taste |
| Warpgate admin API | `GET/POST /@warpgate/admin/api/secret-backends` exist (`warpgate-admin/src/api/secret_backends.rs`), need `ConfigEdit`, answer 409 on a duplicate name | The addendum's "check the admin API schema for an endpoint" resolves to **yes** — the backend is seeded by C10's Job, not typed into the UI |
| Warpgate GitOps | `gitops-schema.json` defines `SshTargetCertificateAuth`; the upstream fixture ships a `kind: certificate` target with `backend`/`mount`/`role`, whose patterns accept `ssh-dev` and `agent-dev` | "Switch the target to certificate authentication" is a values flip in the ConfigMap C10 syncs (§12 row closed) |
| Warpgate chart 0.3.0 | sets `serviceAccountName` from `serviceAccount.create/name`, ships `volumes`/`volume_mounts` and `extraObjects`, and sets no `automountServiceAccountToken` | The SA identity OpenBao binds to is a chart value (C18), and the listener CA can be mounted without touching the upstream chart |
| ToolHive CRDs 0.80.0 | `MCPOIDCConfig.spec.inline` requires only `issuer`, and carries `jwksAllowPrivateIP`, `caBundleRef.configMapRef.{name,key}`; `MCPServer.spec.authzConfig` takes inline Cedar `policies` (+ `roleClaimName`, `groupEntityType`, `multiValuedClaims`); hivetools already maps `authz` → `authzConfig` | The Keycloak swap and the Cedar gate are **gpu-seat values** — zero change to the nine-cluster hivetools chart |
| ToolHive Cedar reference | `Action::"call_tool"` for `tools/call`; tools are `Tool::"<name>"`; any claim arrives as `claim_<name>`; **deny-by-default**; `tools/list` is response-filtered, not an action | The policy text in C17 is verifiable, and the addendum's "permit listing tools" is satisfied by the two permits rather than an invented action |
| `login.spencerslab.com` | resolves to **10.0.77.59** (private) | `jwksAllowPrivateIP: true` is mandatory or every authenticated request 401s — the addendum's own troubleshooting row, answered before deploy |
| Keycloak | `quay.io/keycloak/keycloak:26.8.3` (`charts/keycloakx/values.yaml:24`) | Above the addendum's 26.6 floor; client-credentials with a confidential service-account client and client secrets is the shape C13 writes |
| OpenBao chart | `helm repo add openbao` + `helm search repo openbao/openbao --versions` → **0.30.9 / app v2.7.4**, the addendum's exact pin, newest | C14 pins the pair and can read every value name from `helm show values` (the registry answers from this session) |
| OpenBao static seal | `seal "static" { current_key_id = … current_key = "file:///…" }`, 32-byte key, file or env source, `previous_key*` for rotation, keys loaded at startup (no SIGHUP reload) | File 1's Secret mounts as a file; a key rotation is a config change plus a pod restart, never a hot edit |
| The Coder workspace pod | one `dev` container, `runAsUser: 1000`, `fsGroup: 1000` (`charts/coder/coder-templates/kubernetes/main.tf:519-560`, plus the `kubernetes-hardened` twin) | A sidecar proxy cannot hold a secret the uid-1000 shell cannot read: kubelet projects Secret volumes root-owned with group `fsGroup`. This is why the proxy is its own pod — open question A-Q1 |
| `sshd` in agent sessions | absent (`/usr/sbin/sshd` not found, measured 2026-12-18) | V-7 stays an operator leg via a `check-sshd` mode; the repo-side leg is the text shape, the C05 precedent |
| Build lane | `.forgejo/workflows/build-containers.yaml` detects a new `containers/<name>` from its own tag ledger and the push fleet is enumerated `PUSH_CONTAINER_<NAME>_*` data | The token-proxy image needs no workflow or secret work (C16) |
| SeaweedFS | deployed on **infra** (`services/infra/prod/values.yaml:41`); gpu already mounts `seaweedfs-storage` PVCs | C14's snapshot destination is off-cluster from gpu, as the addendum requires |

## Deploy gate (the addendum's Phase 0, stated as a gate)

The addendum's first Phase 0 box — "Base runbook complete; T-1 to T-18 pass today, not
from an earlier run" — is **false on 2026-12-18**: the base PR is open and unmerged, the
owner legs O-1..O-8 have not run, and no target is installed. That is a gate on
*execution*, not on planning: C13–C20 are repo-side deliverables that render, lint and
test on this branch, and every addendum **deploy** step (Keycloak changes, OpenBao init,
backend enablement, the pilot flip, the per-target rollout, the Phase 6 finalisation) is
carried by legs O-10..O-13 behind the base run's T-1..T-18 evidence. No chunk deploys
anything; the plan says so where a reader might assume otherwise, and C20 writes it into
the runbook.

## Commands

Run with `export PATH=$HOME/.local/bin:$PATH` first (helm lives there; without it the
helm-guarded test legs mass-skip). pytest runs per directory — basenames repeat across
suites.

- chart deps + lint + render (repeat per new/changed chart):
  - `helm dependency update charts/warpgate`
  - `helm lint charts/warpgate`
  - `helm template warpgate-dev charts/warpgate -f /tmp/warpgate-dev-values.yaml` (and the
    `-admin` twin)
  - `helm lint charts/ntfy && helm template ntfy charts/ntfy --set domain=spencerslab.com --set clusterName=gpu --set namespace=ntfy`
  - `helm lint charts/warpgate-approvals && helm template warpgate-approvals charts/warpgate-approvals --set domain=spencerslab.com --set clusterName=gpu --set namespace=warpgate-approvals --set bitwardenIds.ntfy-publish-token=test-uuid`
  - `helm lint charts/warpgate-ns && helm template warpgate-ns charts/warpgate-ns --set domain=spencerslab.com --set clusterName=gpu --set bitwardenIds.cert-manager-solver-token=test-uuid`
  - blast-radius check (must render NOTHING with chart defaults — the shape every other
    cluster runs):
    `helm template esb charts/external-secrets-bitwarden --set domain=spencerslab.com --set clusterName=home --set namespace=default | grep -Ec 'ClusterSecretStore|bitwarden-sdk-server'` ⇒ `0`
  - sentinel hygiene: no `OVERRIDE_` string may appear in any render above; every
    `OVERRIDE_VIA_CUSTOM_VALUES` this ticket adds (in its `charts/` dirs and in
    `services/gpu/prod/values.yaml`) has exactly one matching UUID under
    `custom-values/gpu/prod-values.yaml`.
- unit tests:
  - `python3 -m pytest containers/warpgate-approvals/tests -q`
  - `python3 -m pytest containers/warpgate-ssh-mcp/tests -q`
  - `python3 -m pytest charts/warpgate/tests -q` (and per other chart, one suite dir each)
- container static checks: `hadolint containers/warpgate-approvals/Dockerfile containers/warpgate-ssh-mcp/Dockerfile`
- shell artifacts: `bash -n scripts/warpgate-target/approve-exec scripts/warpgate-target/*.sh && bash scripts/warpgate-target/approve-exec selftest`
  (shellcheck is not installed in agent sessions — CI/operator leg, C05)
- repo-wide validators: `bash tests/ad-252-feat-warpgate-implementation/surface.sh`
- generated surfaces (only when `.rulesync/` is touched, C12): `npx rulesync generate && npx rulesync generate --check`
- quality gate: `npx aislop ci --changes`
- live-state reads that gate the waves (readonly MCP, never a write): gpu ESO controller
  image and CRD version before/after the C01 bump; gpu `ExternalSecret` Ready count (33 at
  base) after the bump; `svclb-*` pods and the two listener ports after C09 syncs.
  **The bump halves of this row retired 2026-12-19** (C21: gpu stays `v0.19.1`); the
  halves that remain live for the ticket are the ExternalSecret Ready count (34 on
  2026-12-19, and it must move by exactly the ticket's new legs), the `bitwarden-*`
  `SecretStore` set in `default`, and the per-namespace stores C21 lands reporting
  `Status=Valid` after the syncs.
- `docker build` for either new container: **no-daemon, CI-deferred** — the
  `.forgejo/workflows/build-containers.yaml` fan on the pushed branch is the authoritative
  build (AGENTS.md, cf-77); capture base-image facts from the pinned images' registry layer
  listings instead.
- **Addendum commands (C13–C20).** Same PATH export; pytest per directory.
  - Keycloak script: `bash -n scripts/warpgate-keycloak/create-mcp-clients.sh` (no
    Keycloak call from an agent session — the leg ships files).
  - OpenBao chart: `helm dependency update charts/openbao && helm lint charts/openbao`
    then `helm template openbao charts/openbao --set domain=spencerslab.com --set
    clusterName=gpu --set namespace=openbao --set
    bitwardenIds.openbao-unseal-key=test-uuid`; value names read from
    `helm show values openbao/openbao --version 0.30.9` (the registry answers from this
    session).
  - OpenBao setup script: `bash -n scripts/openbao/openbao-ssh-setup.sh` plus this
    chunk's own legs (no `bao` call from an agent session).
  - Token proxy: `python3 -m pytest containers/warpgate-token-proxy/tests -q` and
    `hadolint containers/warpgate-token-proxy/Dockerfile`; chart render
    `helm lint charts/warpgate-token-proxy && helm template warpgate-token-proxy-dev
    charts/warpgate-token-proxy --set domain=spencerslab.com --set clusterName=gpu
    --set namespace=default --set bitwardenIds.client=test-uuid` (and the `-admin` twin).
  - Endpoint swap: render the gpu `hivetools:` seat to a temp file and
    `helm template hivetools charts/hivetools -f <temp>` — the extraction shape
    `skills/helm-chart-creation/references/mcp-servers.md` documents — asserting the
    MCPOIDCConfig, both `oidcConfigRef`s and both `authzConfig` policy sets.
  - Bastion wiring: the two existing seat renders (`helm template warpgate-dev
    charts/warpgate -f /tmp/warpgate-dev-values.yaml` and the admin twin), each twice —
    with `secretBackend.enabled=false` (the shipped state) and `=true` with
    `targetAuth.kind: certificate` on one target — plus the guard falsifiers.
  - Target artifacts: `bash -n scripts/warpgate-target/*.sh &&
    bash scripts/warpgate-target/approve-exec selftest` (must stay 25/25 with
    `approve-exec` unmodified) and the two-file diff pin.
  - Whole surface: `bash tests/ad-252-feat-warpgate-implementation/surface.sh`,
    `npx rulesync generate && npx rulesync generate --check`,
    `npx aislop ci --changes --base origin/main`.
  - Live reads that gate the addendum's waves (readonly MCP, never a write): the gpu
    `openbao`/`warpgate-*` namespace state, the Warpgate pod image tag ≥ 0.30, the
    MCPServer `spec.oidcConfigRef`/`authzConfig` read-back after sync, and the
    ExternalSecret Ready count moving by exactly the ticket's new legs.
- **Password-Manager-only delta commands (C21, 2026-12-19).** Same PATH export, pytest per
  directory; no new tool and no cluster write.
  - the shared chart is untouched **while the seat pin still moves** (this replaces the old
    "renders nothing new" grep as C21 deletes the templates that grep graded):
    `git diff --quiet origin/main -- charts/external-secrets-bitwarden` ⇒ exit 0, and
    `grep -A4 'external-secrets-bitwarden:' services/gpu/prod/values.yaml` still shows
    `version: 2026.12.2` on the forge registry
  - the BSM vocabulary is gone from the live tree:
    `grep -rn 'bitwardenSecretsManager\|bitwarden-sdk-server\|bitwarden-warpgate-\|bitwarden-openbao\|bitwarden-token-\|kind: ClusterSecretStore' charts services custom-values tests`
    ⇒ no hits (dated records under `.agents/plans/**` and `.agents/notes/**` history rows
    excepted — those are the append-only trail)
  - renders, each graded for no `OVERRIDE_` string, **zero** `kind: ClusterSecretStore`,
    and a `property` on every `remoteRef`:
    `helm lint charts/warpgate-ns && helm template warpgate-ns charts/warpgate-ns --set
    domain=spencerslab.com --set clusterName=gpu --set
    bitwardenIds.cert-manager-solver-token=test-uuid`; the two `warpgate` seat renders
    (`-f /tmp/warpgate-{dev,admin}-values.yaml`); `warpgate-approvals`;
    `helm lint charts/openbao && helm template openbao charts/openbao --set
    domain=spencerslab.com --set clusterName=gpu --set namespace=openbao --set
    bitwardenIds.openbao-unseal-key=test-uuid`; the two token-proxy seats (unchanged
    command, unchanged expectation)
  - contract invariance (C21 AC5 — the leg that proves plumbing moved and not contract):
    render every seat at the pre-C21 commit and at HEAD and diff the produced Secret names
    and key sets ⇒ empty diff
  - whole surface + gates as ever: `bash tests/ad-252-feat-warpgate-implementation/surface.sh`
    (now t1..t31), `npx rulesync generate --check` only if `.rulesync/` moves (it should
    not), `npx aislop ci --changes --base origin/main` against the recorded baseline
  - live reads that gate C21 (readonly, never a write), measured once on 2026-12-19 and
    re-measured at the window: gpu's three ESO deployments at `external-secrets:v0.19.1`
    **before O-2** and at `v2.15.0` after it (the bump is kept — A-Q15), the `default`
    `bitwarden-*` stores `Ready=True Status=Valid`, `ClusterSecretStore` lists empty,
    `ExternalSecret` Ready count **34** at the base and moving by exactly the ticket's new
    legs, and after each sync the five new namespace-local stores `Status=Valid` with their
    ExternalSecrets Ready.

- **Restructure delta commands (C23–C27, 2026-12-19).** Same PATH export, pytest per directory,
  no cluster write anywhere.
  - the merged chart at every seat shape: `helm dependency update charts/warpgate && helm lint
    charts/warpgate` and one `helm template` per role, each graded for **exactly** its own object
    set (scaffold: 0 Deployments; approvals/proxy: one Deployment each; bastion: the upstream
    chart's objects only when `warpgateInstance.enabled` is on) and for zero `OVERRIDE_VIA_CUSTOM_VALUES`
  - identity across the moves (C24 AC3, C25 AC3, C26 AC4): render every seat at the pre-restructure
    commit and after, normalise to `{kind, name, namespace}` + the data-carrying fields, diff ⇒
    empty except the two changes the directives ask for (ntfy/approvals Ingresses, the certificate
    roster). The run has done this twice already (C21 AC5, C22 AC6) with `git archive` + copied
    `charts/*.tgz` + a `Chart.lock` equality check
  - the front-door pair, graded on the real renders: `helm template gpu services/gpu/prod -f
    custom-values/gpu/prod-values.yaml` shows the `ntfy`/`approvals`/`warpgate-admin`/`warpgate-dev`
    (and after C27, `ssh`) Ingresses in `default` with `cluster-wildcard-cert`/`wildcard-cert`,
    backends equal to alias names the charts emit, and **zero** Ingresses from the ticket's own
    charts; `helm template proxy-local services/proxy-local/prod -f
    custom-values/proxy-local/prod-values.yaml` shows the `ssh-service` ExternalName →
    `gpu.<domain>` with its crowdsec + user-allowlist chain and no SSO callback object (A-Q19)
  - the counts C26 ships, asserted together and stated once in the scaffold comment: 0 chart
    Ingresses, 4 `default` aliases (the two bastion aliases carrying
    `traefik.ingress.kubernetes.io/service.serversscheme: https`), 2 Certificates + 2 solver legs,
    5 `bitwarden-login` stores
  - the sweeps that move with the charts: `bash tests/ad-252-feat-warpgate-implementation/surface.sh`
    in full (t1..t32 today; C25/C27 re-anchor arms and C27 adds one), the per-consumer sentinel
    sweep re-run after C25's leg migration, `grep -rn 'charts/warpgate-ns\|charts/warpgate-approvals\|charts/warpgate-token-proxy' charts services custom-values tests scripts containers`
    ⇒ dated history only, and `npx aislop ci --changes --base origin/main` against the recorded
    baseline (report the real count; the moved legs keep credential-shaped key names)

- **Final-review delta commands (C22, 2026-12-19).** Same PATH export, pytest per directory,
  no new tool and no cluster write.
  - the blocker's route, graded the way deploy builds it: extract the `warpgate-ns` element as
    `charts/base/templates/appset-charts.yaml:36` does (the services seat block ∪ the
    custom-values app block ∪ `shared-storage`) and
    `helm template warpgate-ns charts/warpgate-ns -f <element> --set domain=… --set
    clusterName=gpu --set appName=warpgate-ns --set serviceName=gpu --set namespace=…`
    ⇒ **zero** `OVERRIDE_VIA_CUSTOM_VALUES` (measured 4 before the fix); the same command pair
    for the other seven ticket seat elements is `t32`
  - the pruned path is gone: `grep -rn '^  deletionPolicy:' charts services` ⇒ no hits, and in
    each seat render `spec.target.deletionPolicy == "Delete"` with no `spec.deletionPolicy` key
    on `warpgate-secret`, `warpgate-db-app`, `warpgate-approvals-tokens`
  - the pairing law with the new leg in place: `bash
    tests/ad-252-feat-warpgate-implementation/surface.sh t2 t10 t12 t13 t25 t32` ⇒ all green
    (t2/t10/t12/t13/t25 share the sweep whose direction 1 C22 re-anchors per consumer — they
    are the proof the re-anchor works, measured red if the leg lands without it)
  - contract invariance one round later (C22 AC6, the same shape as C21 AC5): render every seat
    at HEAD~ and at HEAD and diff `{namespace/name → sorted keys + creationPolicy +
    target.deletionPolicy + engineVersion + mergePolicy}` ⇒ empty
  - the whole surface — measured 36 checks at HEAD (t1..t31), so the round must end with a
    higher published number equal to the run's actual `ok` count (t1..t32) — and
    `npx aislop ci --changes --base origin/main` against the recorded six-error baseline (line
    numbers may shift; no new class).

## Chunks

| id  | title | size | wave | depends_on | why the dependency |
|-----|-------|------|------|------------|--------------------|
| C01 | ESO upgrade on gpu + the Bitwarden Secrets Manager route + pin table — **[re-scoped 2026-12-19 → C21: the BSM block never lands; the bump and leg O-2 STAY (A-Q15), C01 AC6/AC8 live with their reason replaced; the pin table survives minus the sdk-server row]** | L | 1 | [] | Runbook Phase 1; 0.19.1 cannot serve BSM, and every later chunk's secrets resolve through these stores |
| C02 | gpu exposure ground: listener ports, the shared egress address, no new component | S | 1 | [] | Owner answer 2 (shared egress) + svclb's one-address-per-node rule fix the ports and the single address every target pins |
| C03 | `containers/warpgate-approvals/`: the approval service | L | 1 | [] | Phase 5; image name consumed by C08, contract consumed by C05 |
| C04 | `containers/warpgate-ssh-mcp/`: the SSH exec MCP server | L | 1 | [] | Phase 7; image + tool contract consumed by C11 |
| C05 | Target hardening artifacts (`scripts/warpgate-target/`) | M | 1 | [] | Phase 6; carries the shared-address pin from C02 and the two sample targets |
| C06 | `charts/warpgate-ns/`: namespaces, PSS labels, per-namespace certs | M | 2 | [C01] | The solver-token ExternalSecret reads the C01 cluster store; C07/C08/C09 mount the cert secret it issues |
| C07 | `charts/ntfy/`: the approval channel | M | 3 | [C06] | Ingress TLS secret and namespace come from C06 |
| C08 | `charts/warpgate-approvals/`: deploy the approval service | M | 3 | [C01, C03, C06] | Store for its tokens (C01), image pin (C03), namespace + cert (C06) |
| C09 | `charts/warpgate/`: the two bastion instances, databases, SSO config | L | 3 | [C01, C02, C06] | Secrets (C01), listener ports and egress address (C02), namespace + cert (C06) |
| C10 | Warpgate post-install configuration seeding + key export | M | 4 | [C09] | Calls the admin API of the running instances from C09; publishes the keys C05 and C11 consume; links the SSO admin |
| C11 | ToolHive `ssh-dev` / `ssh-admin` servers, in-cluster agent identity and isolation | M | 5 | [C04, C09, C10] | Image (C04), Service names and netpol targets (C09), pinned host key (C10), and the answer-9 `kubernetesServiceAccount` config |
| C12 | Operator runbook, OpenChamber wiring handoff, repo docs sync | S | 6 | [C07, C08, C10, C11] | Documents the shipped surface; writing it before the chunks land invents names |
| C13 | Keycloak objects for the two MCP endpoints (addendum Phase 1) | M | 7 | [] | Addendum §7 Phase 1: the realm roles, scopes, mappers and clients exist independently of everything that consumes them, and their rollback is "delete them" |
| C14 | OpenBao as an ArgoCD application (addendum Phase 3 steps 1–3, 7) — **[re-scoped 2026-12-19 → C21: the unseal ES rides a namespace-local `bitwarden-login` `SecretStore` with `property: password` (D-D and the per-concern grouping both superseded); the fourth BSM project and its identifier legs drop]** | L | 7 | [] | Addendum §7 Phase 3: the CA server, its namespace, its unseal route, its TLS chain, its policy and its snapshots. Independent of C13 — different subsystem, no shared object |
| C15 | The OpenBao SSH CA model — setup script, auth roles, audit (Phase 3 steps 4–6) | M | 8 | [C14] | The script's names are C14's render (service `openbao`, namespace, the CronJob SA); its reviewer credential is C14's RBAC |
| C16 | The token proxy — image, chart, credentials and belts (Phase 2 step 4) — **[re-scoped 2026-12-19: NO delta — its `bitwarden-login`/`kind: SecretStore` leg in `default` is already the Password-Manager shape; the replan ask rested on the corrected store-scope premise]** | L | 8 | [C13] | Its ExternalSecrets point at the login items C13's clients mint; the code itself needs nothing upstream, which is why it is not behind the OpenBao chain |
| C17 | Keycloak at the endpoints — OIDC swap, Cedar gate, caller retarget (Phase 2 steps 1–3, 5) | M | 9 | [C13, C16] | The issuer and role names come from C13; the netpol from-legs must name the caller pods C16 creates, or the retargeted path is severed in the same commit that swaps the auth |
| C18 | Warpgate ← OpenBao — SA identity, secret backend, certificate targets (Phase 4) | L | 9 | [C14, C15] | The backend body is OpenBao's address (C14) plus the mount/role/policy names C15 creates; the per-seat SA names are the contract C15's auth roles bind |
| C19 | Target artifacts for certificate logins (Phase 5, Phase 6) | M | 10 | [C18] | The drop-in's two states exist to match C18's per-target `auth` switch; installing certificates on a bastion that cannot request one is an unusable tree |
| C20 | The addendum's operator page, validation set and docs sync | S | 11 | [C17, C18, C19] | C12's counterpart: the legs, the V-1..V-14 table and the deviation rows describe landed files, so they are written last |
| C21 | Password-Manager-only secret delivery (the 2026-12-19 owner ruling) | L | 12 | [C01, C06, C08, C09, C10, C11, C14] | Not an interface dependency: these are the chunks whose LANDED files C21 edits. One chunk because the swap is atomic — half-swapped, the renders name stores that do not exist, the sentinel↔leg 1:1 law breaks, and every store-name test leg reddens at once |
| C22 | The two final-review defects: the `warpgate-ns` app-block leg and the pruned `deletionPolicy` path (review-full CHANGES_REQUESTED) | M | 13 | [C21] | Not an interface dependency: C22 edits files C21 rewrote (`custom-values/gpu`, the three ExternalSecret templates, the shared sentinel sweep, the approvals suite). One chunk because the code half cannot land without the sweep re-anchor — pairing the sentinel per consumer is what keeps t2/t10/t12/t13/t25 green — and one review round should grade one remediation |
| C23 | ntfy on the repo idiom: app-template current version + ingress through the service's generic config (owner directive 1) | M | 14 | [] | Own chart, own seat, own namespace — nothing else must move first. It runs FIRST of the restructure because it settles the `default`-alias pattern and drops ntfy's per-namespace TLS dependency, which C24's roster merge and C26's certificate shrink both read |
| C24 | One warpgate chart: `warpgate-ns`, `warpgate-approvals`, `warpgate-token-proxy` fold into `charts/warpgate` (owner directive 2) | L | 15 | [C23] | File dependency, not an interface one: C23 changed what the scaffold roster must carry for ntfy. Atomic by nature — half-merged, two charts own the same Namespace, store and Certificate and the Applications sync-fight — and its AC is object-for-object identity with HEAD |
| C25 | The eight `services/gpu/prod` AD-252 templates move into the merged chart (owner directive 3) | M | 16 | [C24] | The destination is the merged chart: moving them into `charts/warpgate-token-proxy` first would edit a directory C24 deletes. Carries the C22 D-P leg migration (two legs move from top level to their seat blocks) because the templates' values root changes with their location |
| C26 | **Every** Warpgate HTTP front door through the service's generic config (approvals + both bastions, per the A-Q20 owner override), and the certificate roster re-graded | L | 17 | [C23, C24] | It applies C23's proven route to the three remaining HTTP surfaces, and it can only retire certificates once the merged chart owns both the roster and the templates. Grew M → L on the owner's A-Q20 answer; its ACs grade the accepted costs (no entrypoints pin on a cluster with no redirect and no https-only Middleware to restore it, the inherited `default-llama-timeouts` transport) and the fact that certificates and solver legs stay at two because the bastion process mounts the pair |
| C27 | The `ssh` alias: proxy-local serves the Warpgate front door at `ssh.<domain>` (owner directive 4) | M | 18 | [C26] | Consumption, not ordering: C27's public hop fronts the `gpu-warpgate-admin` alias **C26 creates**, so the dependency is load-bearing and C27 adds no chart object of its own. It is also the only chunk that edits another cluster's values and the one act with an outside-visible effect (external-dns publishes a public CNAME) |

## Wave order (addendum)

7. **C13, C14** — independent, run in id order: the identity objects on the infra
   Keycloak and the OpenBao application on gpu. Neither can be deployed by this branch
   (both are owner legs at the deploy window) and neither blocks the other's files.
8. **C15, C16** — C15 follows C14 (its whole body is names C14 renders); C16 follows
   C13 (its credential legs). The two do not share a file, so on a
   `Parallel Sessions` ceiling above 1 they run together.
9. **C17, C18** — the two endpoint/hop rewirings. C17 touches `services/gpu/prod`
   (hivetools seat, four netpols, the runbook's O-7/O-8 rows) and C18 touches
   `charts/warpgate` plus the two warpgate seats, so they are file-disjoint but share
   `services/gpu/prod/values.yaml`: one session at a time holds the tracked files, so
   they run in id order regardless of the ceiling.
10. **C19** — the target-side files, after the bastion can actually request a
    certificate.
11. **C20** — the runbook's addendum part, the legs, the validation table, the deviation
    rows, the `scripts/` rule widening and the `rulesync` regeneration.

 12. **C21** (2026-12-19) — the Password-Manager-only secret-delivery swap, alone in its
     wave and after everything on purpose: it edits the landed tree (the BSM deletion,
     the namespace-local stores, every consumer ExternalSecret's store and `property`
     legs, the re-paired roster, the re-anchored test arms, the operator page), so no
     chunk after it can hold a stable claim about how a secret arrives.

14. **C23** (restructure) — ntfy's idiom round: the `5.4.0` pin, the `default`-namespace alias
     Service, the service-level `ingress.subdomains.ntfy` entry, the chart Ingress deleted.
15. **C24** — the single warpgate chart, alone in its wave and atomic by nature: two charts
     owning one Namespace/store/Certificate is a sync fight, so no piece of it can land early.
16. **C25** — the eight service templates into the merged chart, with the two MCP-key legs moving
     to their seat blocks.
17. **C26** — all three remaining front doors (`approvals`, `warpgate-admin`, `warpgate-dev`) move to
     the generic config behind `default` aliases, and the certificate roster re-grades to two on the
     process-mount reason while the five stores stay.
18. **C27** — the `ssh` alias, last: values-only, because it fronts the admin alias C26 ships.

 All five share `services/gpu/prod/values.yaml`, so the writer-overlap law runs them in id order
 whatever the `Parallel Sessions` ceiling says. After C27 the coordinator re-runs review-full
 over **C01–C27** before the plan is `complete` again.

13. **C22** (2026-12-19) — the final review's two fixes, alone in its wave: the missing
     `warpgate-ns` app-block leg (with the sentinel sweep re-anchored to pair per consumer and
     the new `t32` element sweep) and the three `deletionPolicy` lines moved under `target:`
     (with the approvals legs re-pinned and the warpgate arms added). It depends on C21 only
     because C21 landed the files it edits; nothing else follows it.

The base run's waves 1–6 are `done`; the addendum's waves are numbered after them so one
topological order covers the whole plan. After C20 the coordinator runs the whole-plan
review (review-full) again over C01–C20, on `route:plan` per the owner's directive; after
**C21** that review re-runs over **C01–C21** on the same cell, and C21's AC5 (the produced
Secret names and key sets are identical to the pre-C21 tree) is the leg proving the swap
moved plumbing and not contract. **That review ran on 2026-12-19 and returned
CHANGES_REQUESTED** (two between-chunk defects, plus a stale PR body), which is C22; after
C22 the plan is re-reviewed before it is called `complete`, and C22's AC6 re-asserts the
same invariance one round later.

## Wave order (base run)

1. C01, C02, C03, C04, C05 — independent: the ESO/BSM platform leg, the network contract,
   two containers, one shell artifact set. Run in id order. **C01's ESO upgrade is the
   run's highest-risk act and is gated on its own (its AC 8).**
2. C06 — the namespace/cert scaffold the three workload charts share.
3. C07, C08, C09 — independent of each other (no shared object); C09 is the spine.
4. C10 — configuration seeding against the running instances.
5. C11 — the MCP servers, which pin the host key C10 exports and target the Services C09 creates.
6. C12 — docs, the OpenCode snippet, the `.rulesync` rules update.

## Runbook hard rules, restated as plan-wide law

1. **Verify before you write.** Every field name, endpoint and flag in a chunk file was
   checked against a live source on 2026-12-16 (RESEARCH citations, the gpu ground above,
   or the Warpgate SSO docs). Anything a chunk marks `<PLACEHOLDER>` or "verify" is checked
   again by dev against the rendered CRD from the dependency tarball, `helm show values`,
   the product's OpenAPI schema, or the docs at the pinned version — and the answer goes in
   the chunk's Review notes. Where the live source contradicts this plan, the live source
   wins and the difference goes in the deviation log.
2. **Never invent a field, endpoint or flag.** Stop and report instead.
3. **Fail closed.** Any error in the approval path denies the command. No bypass, no
   default-allow, no auto-approved command, no cached approval, anywhere in C03/C04/C05.
4. **No agent-reachable approval capability.** No agent-reachable pod, token or host holds
   a Warpgate admin token, an ntfy subscribe token or an approval token. The C11 MCP pods
   hold exactly one thing: the Warpgate service-user SSH private key. The agent identity
   (the dedicated ServiceAccount C11 creates) may call `run_command` and nothing else — it
   gets no Warpgate, ntfy or approval credential.
5. **No SSH multiplexing anywhere on the agent path** (`ControlMaster=no`,
   `ControlPath=none` in the C04 argv, asserted by a test).
6. **No secret value in Git**, a values file, a ConfigMap, a log line or a report. This
   binds the SSO client secret too: it rides `config_env_var_replace` from a Secret
   (C09), never the rendered `warpgate.yaml` ConfigMap.
7. **Deviation log** lives in `.agents/notes/warpgate-runbook.md` (C12 seeds it, every chunk
   that departs adds a line). Deviations at plan time: D-1..D-4, D-6..D-12 in
   `DECISIONS.md` (D-5 is void).

## Addendum hard rules, restated as plan-wide law for C13–C20

The base runbook's rules above keep binding. The addendum's own hard rules, as the
chunk gates read them:

1. **No key leaves a target early.** The Warpgate client public key stays installed and
   usable until that target has passed the Phase 5 gate and the burn-in (C19's
   `--state migration` never deletes; only `--state final` does, after `sshd -t`).
2. **No cross-path reach, ever.** `dev-warpgate` gets no backend, role or policy that
   touches `ssh-admin` — enforced three times over: C15's policy text (a test asserts
   the absence), C15's auth role binding, and C18's render-time guard on the dev seat.
3. **Host-key verification is never auto-accept.** C10's `seed.knownHosts` (I-13) stays
   mandatory; certificates replace the *client* credential only.
4. **No `permit-pty`, no forwarding extension, no `force-command`** in any OpenBao role
   (C15's forbidden-extension sweep is a leg, not a hope).
5. **The OpenBao root token is revoked when configuration is done** (C15's
   `--revoke-root` is the last mutating call and prints the proof).
6. **One target at a time, root session open, `sshd -t` before every reload** (C19's
   installer refuses without the console flag, and refuses on a failed `sshd -t`).
7. **House conventions in every file**: mirror the existing layout, ESO-from-Bitwarden
   only, the `bitwardenIds` + sentinel + custom-values triple, the `remoteRef` boilerplate
   trio with its comment, `engineVersion: v2` with `{{ .secretKey }}`, `$.Values`,
   `initialInstall` guards, `ignoreDifferences` where the cluster or ESO owns a field,
   non-root uid 1000 with all capabilities dropped and a read-only root filesystem,
   ArgoCD renders (never `helm install`, never a hand-edited live object), and reuse
   existing object names so downstream objects do not change.

Plus the addendum's guardrails, which the chunks name as gates where a gate is
possible: never weaken or bypass `approve-exec`; no agent-reachable identity may
approve, sign for the peer path, or read the unseal key; no secret in Git, values,
ConfigMaps, logs or a report (the OpenBao recovery keys and root token leave the cluster
to the operator out of band — the one exception in direction); no static key removal
before burn-in; no OpenBao HA, no host certificates, no PAM/SSSD, no general secret
store; and when a hard rule would break, stop and report rather than guess.

## Operator legs (user-owned, never executed by a chunk)

| Leg | Phase | What the owner does | Repo-side counterpart |
|---|---|---|---|
| O-1 | 1 | **Re-anchored 2026-12-19 (C21, one value per item — A-Q17):** mint **18 Password-Manager login items** — seven per bastion (`<instance>`, `-db`, `-encryption-key`, `-api-token`, `-sso-client-id`, `-sso-client-secret`, `-mcp-key`), three for the approval service (`ntfy-publish-token`, `approvals-host-vm-a`, `approvals-host-vm-b`) and one for OpenBao (`openbao-unseal-key`, the 32-byte key as the item's **password**) — and hand over the item UUIDs; the `-mcp-key` items carry the OpenSSH PEM with its real newlines. **No BSM org, no projects, no machine accounts, no hand-placed bootstrap Secret**; the solver-token item (`0f8504eb-…`) is already minted and is reused as-is | C21's roster table; the runbook §5 O-1 roster; the seat sentinels (21 legs, none renamed) |
| O-2 | 1 | **KEPT 2026-12-19 by the owner's A-Q15 ruling** (fleet parity, and off the retired registry — not BSM capability): approve the timing of gpu's move `external-secrets:v0.19.1` → forge-published wrapper `2026.12.2` / controller `v2.15.0`, and watch the gpu workload pods (coder, litellm, n8n, flowise, langflow, open-webui) for a failed refresh. Base re-read 2026-12-19: **34 Ready ExternalSecrets** and 4 PM stores in `default`; expect the controller image host to move `oci.external-secrets.io` → `ghcr.io` | C01 AC6/AC8 stay live with their reason replaced; the seat's `version:`/`repository:` lines are the whole move, and `charts/external-secrets-bitwarden` reverts to `origin/main`, so no wrapper-chart content waits on a publish |
| O-3 | 0/4/5 | Run the live checks no read-only MCP can do: NetworkPolicy enforcement (kube-router/flannel), whether svclb preserves the client source IP on the SSH listeners, the warpgate pod under PSS `restricted`, that the agent runtime has no route to any target on TCP 22, and whether Android/iOS fire ntfy `http` actions without opening the app (if not, both paths use the `view` confirm page) | each named in its chunk's Notes for dev + C12 runbook |
| O-4 | 3 | On the infra Keycloak (realm `SpencersLab`) register **two OIDC clients** (one per bastion) with redirect URI `https://<instance-host>/@warpgate/api/sso/return`; create one human admin each and answer with those accounts; hand over client ids/secrets for Bitwarden | C09 renders `sso_providers` with the secret from a Secret; C10 links the human admin to the SSO credential |
| O-5 | 5 | Enroll phones; create the ntfy publish user/token and one read-only user per approver on the ntfy server | C07 README carries the exact commands |
| O-6 | 6 | Apply the C05 artifacts to each target over root/console, one target at a time, keeping a console open, `sshd -t` before every reload (I-13 window) | C05 artifacts + runbook |
| O-7 | 7 | Install the exported Warpgate client public keys on the targets; mint the audience-bound ServiceAccount tokens for the two MCP audiences and put them where OpenChamber reads them | C11 entries + SA; C10 pubkey ConfigMaps |
| O-8 | 7 | Put the C12 OpenCode snippet into the OpenChamber runtime (in-cluster) with `MCP_DEV_TOKEN`/`MCP_ADMIN_TOKEN`, and remove every SSH key and `~/.ssh/config` host entry for Warpgate or the targets from it | C12 snippet + the Secret/ConfigMap shape it names |
| O-9 | — | Run T-1..T-18 (T-16 is not applicable — no backups) and record evidence; triage the Timeout/Review board columns | C12 evidence table; C20's V-1..V-14 table (V-14 is this rerun) |
| O-10 | A-1 | Run the Keycloak object script on the infra Keycloak (realm `SpencersLab`), by the method the owner picks; verify both clients with V-1; store the two client ids/secrets as Bitwarden **login** items and hand over the two UUIDs | C13 (`scripts/warpgate-keycloak/`) |
| O-11 | A-3 | After `gpu-openbao` syncs: `bao operator init`, hand the recovery keys and root token to the named recipient **out of band** (never Git, a Secret or a report), run `openbao-ssh-setup.sh` against it, then `--revoke-root`; prove V-4/V-5/V-6 and one snapshot restore into a scratch instance | C14 (application) + C15 (script, README) |
| O-12 | A-2 | Install the new OpenCode snippet in the runtime, remove `MCP_DEV_TOKEN`/`MCP_ADMIN_TOKEN` and every mint that produced them, and confirm V-3 across three token lifespans; report `opencode --version` | C17 (snippet, the retired `openchamber-mcp` SA), C16 (the proxy pods) |
| O-13 | A-4..A-6 | Enable the secret backend per instance (or type the same table into the UI if the admin-API answer is no), choose one pilot target per instance, roll the remaining targets one at a time with a root session open, watch the burn-in, finalise each target, then remove the old client keys from both instances and set the 30-day MCP key rotation | C18 (backend + target switch), C19 (two-state drop-in, `check-sshd`), C20 (runbook rows) |

O-7's audience-bound ServiceAccount token mints and O-8's token-env delivery are
**superseded** by O-10..O-12; both legs keep their key-export and seat-fill halves
(host-key and client-key material, `seed.knownHosts`), which the addendum leaves intact.


## Risks / assumptions

- **The ESO upgrade is the run's sharpest edge.** **[RE-ANCHORED 2026-12-19, not
  retired.]** The Password-Manager-only ruling removed the bump's stated *reason* (no BSM
  provider), and the live reads show gpu's `v0.19.1` already serves everything the
  ticket's templates use — so nothing in the ticket needs the bump. The owner ruled
  anyway (A-Q15): gpu's seat moves to the forge-published wrapper `2026.12.2` /
  controller `v2.15.0` for fleet parity and to leave the retired `ownyourio.github.io`
  registry. **O-2 therefore stays live and the edge stays**, over the re-read base of 34
  Ready `ExternalSecret`s and the four PM stores in `default`, watching coder, litellm,
  n8n, flowise, langflow and open-webui for a failed refresh. What the ruling does change
  is the shape of the window: C21 ships no wrapper-chart content, so the move is a plain
  controller bump with no publish-then-repin hop and no BSM object in the diff.
- **The store fence is now a belt (2026-12-19, D-L — stated where a reader meets the
  claim, not in a footnote).** Under BSM each path read through its own project's
  read-only machine token, so a stolen or mis-rendered leg on the dev path could not
  name an admin item. Under Password Manager there is **one** vault account behind every
  webhook store, so any namespace that holds a store can read **any** item in the vault
  by UUID, and no PM-era shape changes that. The controls that actually hold per-path
  separation are: each seat renders only its own legs (C21 AC7 grades the two seats'
  leg sets for disjointness and for no peer prefix), the store objects are
  namespace-local rather than cluster-scoped (C21 AC4 — a namespace with no store can
  read nothing), the NetworkPolicies, the namespaces and PSS labels, and the targets'
  own sshd with its CA + principals + address pins. Every one of those is a belt:
  kube-router enforcement on Flannel is still unproven on gpu (O-3), and the vault
  account is one credential for the whole cluster's secrets (it already was for the 34
  ExternalSecrets in `default` — C21 extends that trust to five more namespaces, and
  that extension is the honest cost of the owner's decision).
- **Two bastions, one address.** Answer 2 means the target-side `Address`/`from=` pin names
  `10.0.22.205` for both paths: it still refuses every other source on the LAN, but it no
  longer tells the dev path from the admin path. Separation then rests on distinct keys,
  distinct Unix accounts, distinct databases and the NetworkPolicies — the runbook's own
  stated fallback. D-7 records it; T-10 keeps meaning but narrows.
- **svclb hands out no pool**: exactly one address, and a second Service cannot claim the
  same port. Hence ports 2222/2223 and no `LoadBalancerIP`. If svclb turns out not to
  preserve the client source IP (O-3), Warpgate's audit and login protection see the node
  address; PROXY protocol is not an option on a listener untrusted clients can reach
  (runbook Phase 4.1), so the answer there is a recorded limitation, not a config change.
- **In-cluster agent, shared namespace.** OpenChamber runs as a Coder workspace pod in
  `default` under the `default` ServiceAccount. A `kubernetesServiceAccount` OIDC config
  naming that SA would admit every other pod in `default`, so C11 ships a dedicated SA
  (`openchamber-mcp`) and gates on it; the audience-bound token mint is O-7. Confirm with
  the owner that Coder's workspace pod may run with the new SA, or that the token is
  supplied another way. The same in-cluster answer also weakens Phase 4.4: the runtime
  shares the bastions' egress address and sits in a `default` namespace with no
  default-deny, so "the agent
  host has no route to target port 22" is carried by credential absence plus the targets'
  key pinning, not by routing — **D-12** says it out loud rather than letting a reader
  assume the NetworkPolicies cover it.
- **No backups** (answer 10): Warpgate's users, targets, keys and session records live only
  in a single-instance CNPG PVC on one node. Recovery is a re-install plus a re-sync from
  Git, and the target `authorized_keys` must be re-rolled with the new client key. D-8
  records it; T-16 is not applicable.
- **Two new precedents land at once**: chart-created `Namespace` objects (0 hits repo-wide)
  and per-namespace ACME certificates (base issues both wildcards in `default` today).
  C06 owns both behind one values switch (`createNamespaces`) so a rejection is a values
  change.
- **ArgoCD `prune: true` + a chart-owned Namespace object**: deleting the object later would
  try to delete the namespace. C06 is the only place namespaces are rendered.
- **Blast radius of shared charts**: `charts/external-secrets-bitwarden` and
  `charts/hivetools` render on 9+ clusters. Both change by list-driven, default-inert
  additions only, and "renders nothing with defaults" is a tested AC.
- **Image pins for the two new containers do not exist until the CI fan runs after merge**;
  C08/C11 pin `:main` + `pullPolicy: Always` with a named follow-up to the first `:yy.mm.N`.
- **Chart 0.3.0 renders its config into a ConfigMap** when an external DB is used: the DB URL
  arrives by `$(VAR)` expansion, the SSO client secret by `config_env_var_replace`, and a
  test asserts the ConfigMap carries neither.
- **Renovate cannot see OCI helm deps or fleet-registry calendar tags** today: the warpgate
  chart pin and the two container pins are hand-bumped until the owner re-targets
  `renovate.json`.
- **`Interactive: Real Time` with 1 session**: no parallel dev; wave 1's five chunks run in
  id order. The question round is spent — a run must not stall on an unanswered operator
  leg, it reports and continues on the next chunk whose deliverable does not need it.

## Risks specific to the addendum (C13–C20)

- **Nothing in the addendum can be proven green from this branch.** Its Phase 0 depends
  on the base deployment plus T-1..T-18 passing *today*, and that gate sits behind
  unrun owner legs (O-1..O-3 especially). The addendum's validation set is therefore
  evidence-shaped in the runbook, exactly like the base T-table, and no chunk may claim
  a live result. This is the honest shape the launch directive names as "a gate, not a
  blocker for planning".
- **`jwksAllowPrivateIP` is the single most likely silent failure** of the whole
  endpoint swap: the issuer resolves to a private address (read 2026-12-18), the CRD
  field defaults to `false`, and the symptom is a perfect token answered 401 — the
  addendum's own troubleshooting row. C17 ships the value and C20 documents the row.
- **Warpgate's private-CA trust mechanism is unverified** (addendum §12). Phase 4's
  entire hop depends on it. C18 verifies against 0.32.0, and if no trust mechanism
  exists it stops with `NEEDS_INFO` and one named alternative (a public-CA listener
  certificate for a LAN host name), never `tls_skip_verify`.
- **Single-node Raft is not the chart's expected shape.** C14 reads the values; if the
  official chart cannot run Raft at one replica, the two honest alternatives both break an
  addendum fixed decision (three replicas is the ruled-out HA shape; non-Raft storage is
  outside the brief) and are the owner's to choose, not a developer's.
- **A new stateful singleton joins gpu.** OpenBao holds two SSH CA keys. Losing the Raft
  volume without a snapshot means new CAs and a re-install of `ssh-*.pub` on every
  target — the same class of loss D-8 accepts for Warpgate's database, now with a
  snapshot CronJob because the addendum requires one (A-Q6 for its destination).
- **Five-minute certificates put the target fleet's clocks in the trust path.** The
  addendum's Phase 0 demands < 10 s offset; nothing in this repo can read a target's
  chrony state, so C19's installer refuses on the measurement rather than deploying a
  model in which every login happens to work.
- **The new NetworkPolicies inherit the enforcement question, not a new one.**
  kube-router on Flannel is still unproven on gpu (O-3 check 1), so the 8200 leg and the
  8611/8612 legs are belts; the isolation claims rest on namespace, audience, role,
  credential absence and the target's own sshd — the base plan's law, extended.
- **The seed Job grows.** C18 adds a mutating call to C10's Job, which is the only
  component that can create a secret backend; the gate (`secretBackend.enabled`, false
  in the chart and in both seats today) keeps the base run's evidence unaffected, and a
  red seed Job now means "no backend", which the Job names rather than retries forever.
- **One file, four chunks.** `services/gpu/prod/values.yaml` is touched by C16, C17, C18
  and (for the pin note) C14/C20. The one-writer-at-a-time law holds and the addendum's
  chunks run in id order inside each wave.
- **The agent path now depends on a second cluster's identity provider.** The Keycloak
  realm on infra gates the MCP endpoints (it already gates Warpgate's human admin UI);
  a realm edit can lock the agent out. C13's idempotent, reversible object set and
  V-13's disable-the-client test are the mitigation and the proof.

## Open questions

All thirteen plan-time questions were answered by the owner on 2026-12-16; the answers and
the rung that settled each are in `QUESTIONS.md` and are folded into the chunk files. What
remains below is **not** a question for the user: each line is an input the plan is built to
carry as a `<PLACEHOLDER>` or a live check, with the assumption the chunks run on.

- **Q1 (answered).** Cluster = **gpu** (owner: "lets put it in gpu actually"), overriding
  both the `infra` checklist tick and the earlier infra/dev scout — applied across C01..C12.
  The card's Services checklist stays as the owner set it.
- **Q2 (answered).** **Shared egress IP, address pins dropped** — kube-vip adoption is OFF;
  C02 keeps only what gpu's real stack forces: two listener ports (2222 admin / 2223 dev) on
  `10.0.22.205`, `externalTrafficPolicy: Local`, and the single address every target pins.
- **Q3 (answered).** **BSM Free on the existing cloud org**; the second-vault
  Password-Manager path is rejected. Consequence found by the live read: gpu's ESO must be
  upgraded first (C01, O-2). **[SUPERSEDED 2026-12-19 by the owner's in-session ruling:
  Password Manager only, on the lab's existing vault and webhook stores — and the ESO
  upgrade is not reinstated by the reversal either way, because gpu's live `v0.19.1`
  serves everything the shipped templates use. See "Superseded by the 2026-12-19 owner
  ruling" and C21; the second-vault shape stays rejected, which is why the fence loss in
  DECISIONS D-L is accepted rather than bought back.]**
- **Q4 (answered).** All six deviations accepted; D-5 (kube-vip privileges) is void because
  kube-vip is not adopted; D-7..D-11 were added by the other answers.
- **Q5 (answered).** Two sample targets, filled later by a config edit.
- **Q6 (answered).** Two-entry sudo sample with the root-shell-equivalence stop rule armed.
- **Q7 (answered).** LAN hosts on the lab `letsencrypt-prod` ClusterIssuer, no proxy-remote
  leg: `warpgate-admin.gpu.spencerslab.com`, `warpgate-dev.gpu.spencerslab.com`,
  `ntfy.gpu.spencerslab.com`, `approvals.gpu.spencerslab.com`.
- **Q8 (answered).** LAN/VPN approvers, one iOS device, ntfy `upstream-base-url` stays off,
  ntfy #1728 accepted as a known behaviour.
- **Q9 (answered).** OpenChamber is **in-cluster**; ToolHive endpoints are guarded by an
  `MCPOIDCConfig` of type `kubernetesServiceAccount` with a unique audience per server
  (`mcp-ssh-dev`, `mcp-ssh-admin`) and `useClusterAuth`. C11 creates the SA because the
  workspace's current `default` SA is too broad to gate on.
- **Q10 (answered).** **No backups** — Barman plugin, `ObjectStore` and `ScheduledBackup`
  legs dropped (D-8).
- **Q11 (answered).** Human admins authenticate by **OIDC SSO** — Warpgate
  `sso_providers` with `provider.type: custom` against the infra Keycloak realm
  `SpencersLab`, `match_by: subject`, one admin per instance, the built-in admin unused, and
  the client secret delivered by Secret + `config_env_var_replace` (C09, O-4).
- **Q12 (answered).** The unverifiable checks are an owner leg (O-3); the plan assumes
  documented behaviour meanwhile, with `pss:` per namespace as the escape hatch.
- **Q13 (answered).** CNPG image **`ghcr.io/cloudnative-pg/postgresql:17.5-19-bookworm`**,
  with the Phase 3 migration success as the recorded evidence.
- **Q1..Q13 (answered).** Nothing in the base round reopens. The addendum's own
  questions follow.

### Addendum round (2026-12-18) — one batched round, best guesses already taken

Per the launch's no-questions rule these were **not** asked during planning; each line
is the question, the guess the chunks build on, and what changes if the owner says
otherwise. The batched round is the coordinator's to carry, and it is the addendum's own
"ask for every HUMAN value in one message" instruction, honoured in one pass.

- **A-Q1 (must answer) — where the token proxy runs, given the addendum's own custody
  clause.** The addendum asks for a loopback proxy whose client secret the account
  running OpenCode's shell tool cannot read, and says "if that separation is impossible
  where OpenChamber runs, stop and report". It is impossible in-pod: the Coder workspace
  pod runs the shell as uid 1000 with `fsGroup: 1000`
  (`charts/coder/coder-templates/kubernetes/main.tf:519-560`), and the kubelet projects
  Secret volumes root-owned with that group, so any mode a uid-1000 sidecar can read is
  a mode the uid-1000 shell can read. **Best guess: one proxy Deployment per path in
  `default`** (ports 8611/8612, ClusterIP only, ingress restricted to the workspace
  pods), with OpenCode pointed at the cluster DNS URL. This keeps the secret out of the
  agent's pod entirely — strictly stronger than the sidecar — and gives up the literal
  `127.0.0.1`. **Impact:** C16's shape, C17's snippet URLs, C19/C20's deviation row
  D-A. Alternatives: the sidecar with the custody clause knowingly unmet; or a
  workstation-launched proxy, which contradicts owner answer 9 (in-cluster runtime).
- **A-Q2 (must answer) — `KEYCLOAK_URL` and `KEYCLOAK_REALM`.** **Best guess:
  `https://login.spencerslab.com`, realm `SpencersLab`** — the issuer C09 already
  configures for Warpgate's human-admin SSO and the realm
  `charts/hivetools/templates/mcpoidcconfig-keycloak.yaml` builds from `domain`.
  **Impact:** one string in the MCPOIDCConfig, the issuer in C13's script and the token
  URL in C16's seat. A different realm means the audiences and roles exist nowhere and
  V-1/V-2 fail at once. Note: the addendum's sample values (`https://sso.example.internal`,
  realm `homelab`) are placeholders, not this lab's names.
- **A-Q3 — how the Keycloak objects are applied.** **Best guess: the operator runs
  C13's script, which drives `kcadm.sh` inside the infra Keycloak pod through
  `kubectl exec`** (the O-5 ntfy precedent: an operator command inside a pod).
  Alternatives: the Admin REST API from a workstation, Terraform (this repo has no
  Keycloak provider and no pattern for one), or the operator applying written steps.
  **Impact:** C13's file shape only; the object set is identical either way.
- **A-Q4 (must answer) — which store serves the OpenBao unseal key, and whether BSM
  Free will hold a fourth project.** **[RESOLVED 2026-12-19 by the owner's
  Password-Manager-only decision — the question's premise left with BSM.]** The
  addendum's File 1 names `bitwarden-fields`/`kind: SecretStore`, and that
  Password-Manager store is rendered into `.Values.namespace`, which is `default` on
  every cluster (measured live 2026-12-19: five `SecretStore` objects in `default` on
  gpu/infra/dev/proxy-local, four on gpu's older published seat, and **no
  `ClusterSecretStore` anywhere in the fleet**), so it cannot serve a Secret in
  namespace `openbao` — which is exactly why D-D was written. The 2026-12-19 answer
  solves the same problem without BSM: `charts/openbao` renders its own
  `bitwarden-login` `SecretStore` into `openbao`, dialling the shared bw-cli by FQDN.
  A-Q17's one-value-per-item ruling then moved the read itself: the key is the item's
  **password**, not the `unseal_key` custom field the addendum drafted, so no
  `bitwarden-fields` store exists in this ticket at all. No fourth project, no machine
  account, no hand-placed token Secret. See `chunks/C21.md` and DECISIONS 2026-12-19
  (D-D superseded, D-K derived, D-O from the round).
- **A-Q5 (must answer) — permission to call the Warpgate admin API for secret
  backends.** **Best guess: yes**, and C18 seeds the backend from C10's Job. The
  endpoint exists and needs only `ConfigEdit`, which the O-4 scoped token already
  carries (`warpgate-admin/src/api/secret_backends.rs`, read 2026-12-18). **Impact:** on
  a "no", the same table ships as a UI instruction and the seed step is disabled by its
  own flag — no design change, one less automated step, and a new manual-drift risk.
- **A-Q6 — where OpenBao snapshots go.** The addendum names a "SeaweedFS bucket"
  off-cluster; gpu's SeaweedFS CSI already mounts infra's filer. **Best guess: a
  `seaweedfs-storage` PVC mounted into the snapshot CronJob** (no new S3 client in the
  image, no new credential surface). **Impact:** if the owner wants a real S3 bucket
  object, the CronJob grows an uploader image and a bucket-credential leg, and C14's
  AC list gains the S3 arms.
- **A-Q7 (must answer) — deploy order against the open base PR.** The addendum's Phase 0
  requires the base deployment complete with T-1..T-18 passing today; that is false (PR
  open, O-legs unrun). **Best guess: land C13–C20 on this branch and ride the same PR**,
  then run the base legs once against the final design — because Phase 6 deletes the
  `authorized_keys` files the base runbook installs, so deploying the base first means
  installing, verifying and immediately redoing the target work. **Impact:** the owner's
  leg sequence only; the repo deliverables and the gate wording are the same either
  way. Alternative: merge and deploy the base, run T-1..T-18, then merge the addendum and
  rerun T-1..T-18 as V-14.
- **A-Q8 — the Warpgate ServiceAccount names.** **Best guess: set
  `serviceAccount.name` per seat to `dev-warpgate` / `admin-warpgate`** (the addendum's
  DoD-5 names), so the OpenBao auth roles read exactly as the brief states.
  **Impact:** if the owner prefers the chart's derived names (`gpu-warpgate-dev` /
  `gpu-warpgate-admin`), the delta is one value per seat and two names in C15's script —
  the isolation is identical either way.
- **A-Q9 — one proxy process with two listeners, or one per path.** **Best guess: one
  per path.** The addendum's literal is one process; splitting it means the dev proxy
  holds no admin credential, which is one of its own enforcement layers. **Impact:**
  two Deployments/Services/ExternalSecrets/netpols instead of one each, and the port
  pair 8611/8612 preserved either way.
- **A-Q10 — single-node Raft in the official chart.** The chart's raft templates assume
  a 3-node ensemble in places; the addendum rules one replica with Raft storage and rules
  HA out as a non-goal. **Best guess: single-node Raft with `bootstrap_expect = 1` in
  the config C14 renders**, with every field name read from
  `helm show values openbao/openbao --version 0.30.9`. **Impact:** if the chart cannot do
  it, C14 stops with `NEEDS_INFO` — the alternatives (three replicas; non-Raft storage)
  are both outside the addendum's fixed decisions and are the owner's to choose.
- **A-Q11 — `source-address` on the certificates.** **Best guess: off by default**, a
  flag in C15's script, decided by the addendum's own Phase 4 experiment. Note the
  finding that makes it likely redundant: with owner answer 2 both paths egress from
  `10.0.22.205`, so a `source-address` value cannot tell the dev path from the admin
  path — the sshd `Match … Address` block is doing that job already, and D-7 records the
  reason. **Impact:** one option in two role bodies; V-8's evidence row either way.
- **A-Q12 — the three tables the handoff summarises.** §10's troubleshooting table,
  §12's unverified-items table and §13's reference links arrived as key-row lists, not as
  tables. **Best guess: ship the named rows only, and mark the gap
  `[ARTIFACT MISSING]`** in C20's page. **Impact:** completeness of the operator page;
  nothing functional. If the owner has the full tables, they land as a docs-only delta.
- **A-Q13 — how target host configuration is applied.** **Best guess: manual over a
  root session with `scripts/warpgate-target/`** (the base runbook's I-13 way), since
  this repo ships no configuration-management tool. **Impact:** if the owner uses Ansible
  or similar, C19's files stay the deliverable and the README's order becomes that tool's
  recipe.
- **A-Q14 — settled by the addendum's own defaults, recorded so no one re-asks.**
  `TOKEN_LIFESPAN` 5 min, `BURN_IN` 7 days, ports 8611/8612, MCP key rotation 30 days,
  namespace `openbao`, recovery-key recipient: the operator, out of band. The one
  deliberate departure from the addendum's text is the proxy image pin: `:main` +
  `pullPolicy: Always` with the named follow-up to the first `:yy.mm.N`, the repo's
  documented shape for a brand-new container (C08/C11 precedent), instead of a digest —
  recorded as D-C so Renovate can follow it later.
- **Operator inputs that need no question:** the target inventory and root access method
  are the base round's answers 5 and 13 (two sample targets, owner-filled; console-
  verified host keys); the installed versions are the addendum-ground table above. The
  new inputs the addendum plants are carried the same way the base run carries I-1..I-13:
  `<PLACEHOLDER: …>` legs in `custom-values/gpu/prod-values.yaml` for the unseal-key and
  the two proxy client-login UUIDs and the `openbao` project id (C14, C16), and an
  empty-by-default values leg for the OpenBao listener CA PEM, which the seed blocks on
  by name (C18). None of them is guessed. **The `openbao` project id left with the
  2026-12-19 ruling**; the rest ride on, with the warpgate seat's legs re-paired by C21.
  One mint constraint is recorded rather than asked, because C21 does not create it and
  no chart can answer it: the `-mcp-key` item must carry the Ed25519 **PEM with its real
  newlines** — C10 reads the mounted bytes straight into `ssh-keygen -y` and C11 hands
  the same file to OpenSSH, so a single-line or `\n`-escaped value fails at the first
  seed run. If the vault cannot store that shape, the fix is a decode step in the chart,
  and that is an owner observation at O-1 time, not a guess.

### 2026-12-19 replan round (C21) — the accumulated asks, each with its taken guess

The no-questions rule held through this replan: nothing was asked live, every line below
is recorded with the guess the chunk executes on, and the coordinator carries them as one
batched round on the lane's channel.

- **A-Q15 — with BSM gone, does gpu's ESO seat still move?** Options: `no bump — gpu
  stays published chart 1.0.10 on the retired `ownyourio.github.io` registry, the shared
  chart is untouched and leg O-2 disappears` | `keep the bump the branch already made
  (0.19.1 → 2.15.0) for registry hygiene and fleet parity, and own the window over 34
  Ready ExternalSecrets on the cluster hosting Coder and the inference stack`.
  **Guess taken: no bump** — **OVERRIDDEN 2026-12-19 by the owner: KEEP THE BUMP.** gpu's
  seat moves to the forge-published `2.15.0` wrapper anyway; **leg O-2 stays live** (base
  re-read: 34 Ready ExternalSecrets, watch coder/litellm/n8n/flowise/langflow/open-webui),
  the runbook §2 before/after pin rows survive minus the sdk-server row, and C01 AC6/AC8
  stay live with their reason replaced (parity + the retired registry, not the BSM
  provider). `charts/external-secrets-bitwarden` still reverts byte-identical to
  `origin/main` — the chart is untouched while the seat pin moves — so `t1`'s "seat moved
  off ownyourio.github.io" arm stays green and C21's namespace-local stores are unaffected,
  since they never depended on the seat moving. **Resolved (owner answer).** The reasoning
  below is kept as the record of what the experiment rung showed:
  live reads of 2026-12-19 show 0.19.1 reconciling every field C21 ships
  (`engineVersion: v2`, `mergePolicy`, `target.deletionPolicy: Delete`,
  `data[].sourceRef.storeRef`, `SecretStore` webhook), and the ticket's own charts
  carry the new store objects, so nothing needs a freshly published wrapper to reach
  the cluster. **Impact had the guess stood (it did not):** O-2 retires;
  `charts/external-secrets-bitwarden` (nine
  clusters) leaves the change set entirely; the retired-registry pin stays the Deferred
  hygiene ticket for gpu and its four retired-registry siblings together. If the owner
  wants the bump anyway it is a one-line seat change and a fresh O-2 window, not a
  redesign — but say so before C21's dev round, because the pin table, `t1`/`t2` and
  the runbook §2/§5 rows all state the no-bump truth.
- **A-Q16 — is the weakened store fence acceptable as shipped?** Options: `accept it:
  one vault account behind every webhook store, per-path separation resting on seat leg
  discipline, namespace-local stores, NetworkPolicies and the targets' sshd` | `pay for
  a real fence: a second vault plus a second `bitwarden-cli` deployment per isolation
  domain, which is exactly the shape owner answer 3 rejected on 2026-12-16`.
  **Taken: accept**, and name it out loud wherever the claim is read (DECISIONS D-L, the
  plan's Risks, the runbook §12.3 layer list, C21 AC7's arms) rather than letting a
  reader assume a wall. **Impact:** the runbook's Phase 1 store-fence gate and the
  T-11/V-2-class evidence rows get PM-era arms — a namespace with no store reads
  nothing, and a render that names the peer's leg prefix is a red test. **RESOLVED
  2026-12-19 — owner: ACCEPT AS SHIPPED.** The weakened fence stands, D-L's belt-not-wall
  wording and C21 AC7's PM-era arms are the shipped shape, and no second vault or second
  `bitwarden-cli` is bought.
- **A-Q17 — the mint shape of the PM roster.** Options: `one item per concern (the repo
  convention): `<instance>` carries the admin password plus the `encryption_key` and
  `api_token` custom fields, so seven seat legs collapse to four per instance` |
  `one item per value, keeping today's seven leg keys and minting fourteen-plus items`.
  **Guess taken: one item per concern** — **OVERRIDDEN 2026-12-19 by the owner: ONE ITEM
  PER VALUE.** Every leg keeps its own vault item, so **no leg key is renamed** (all 21
  stand: 7 per bastion, 2 umbrella `warpgate-mcp-{dev,admin}-key`, 3 approval, 1 OpenBao,
  1 reused solver) and the sentinel↔custom-values 1:1 arms keep their exact shape — t2/t10/
  t12/t13/t25 do not move. Final O-1 count: **18 new items** (14 per-bastion + 3 approval +
  1 OpenBao), one reused (the solver token), two minted at O-10 (the client pairs). Every
  value is read as its item's `password` on the `bitwarden-login` store — the gpu
  LiteLLM/searxng precedent — so **`bitwarden-fields` is used nowhere in this ticket** and
  exactly one store kind ships. Placeholder legs: `custom-values/gpu` loses the five BSM
  identifier legs (29 → 24) and the tree moves **67 → 62 expected**, published as the
  grep's number. Recorded as DECISIONS D-O; D-N is superseded. The produced Secret names
  and keys still do **not** move — C21 AC5 keeps that promise — so nothing downstream
  re-pins. The per-concern reasoning that led to the guess (the repo's `<service>`,
  `<service>-db`, `<service>-sso` pattern) is kept here as history.

