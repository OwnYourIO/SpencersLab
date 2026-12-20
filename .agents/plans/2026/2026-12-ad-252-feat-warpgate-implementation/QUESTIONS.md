# Questions

Append-only. Never delete entries — re-status them: open → resolved. Written only by the coord; everyone reads this at run start (the FRICTION.md discipline).

Questions = every question the coord considered while triaging it before asking the user — each with its possible answers and the one it picked — recorded regardless of which rung settled it.

- 2026-12-16 · planner→user · **Q1 (I-2 half)** Which cluster hosts the two bastions — the card checks Services `infra` but carries `Bucket: Dev Env`? — options: `infra (10.0.77.59)` | `dev (10.0.77.12)` | `gpu` — planner guess: infra (it owns ESO, CNPG, Keycloak and the SeaweedFS S3) — **taken: gpu** — owner: "You know what, lets put it in gpu actually". The Services checklist stays as the owner set it. Consequence: every wiring path moves to `services/gpu/prod/` + `custom-values/gpu/`, the hosts become `*.gpu.spencerslab.com`, and because EXPLORE never scouted gpu the plan ran that scout live (see the plan's gpu ground section) — which is what surfaced D-9, D-10 and D-11 · **resolved**
- 2026-12-16 · planner→user · **Q2 (I-3 + I-4, one decision)** Egress/LB mechanism for two SSH listeners and the egress identity on single-node k3s + Klipper ServiceLB + Flannel? — options: `A kube-vip ARP + per-service egress (2 reserved LAN IPs)` | `D hand-rolled secondary-IP SNAT / hostNetwork egress proxy` | `E share one egress IP and drop the per-instance address pins` — planner guess: A — **taken: E (shared egress IP)** — owner chose the runbook's own sanctioned relaxation; no VIP/egress component is installed, so `charts/kube-vip/` is dropped, D-5 becomes void, and the listeners differ by **port** (2222 admin / 2223 dev) because ServiceLB binds a hostPort per Service on one node. Both bastions egress from `10.0.22.205` (D-7, D-9) · **resolved**
- 2026-12-16 · planner→user · **Q3 (I-1)** Bitwarden product for the secrets plane? — options: `BSM Free on the existing cloud org (2 users / 3 projects / 3 machine accounts)` | `stay Password Manager with a second vault + bw-cli per isolation domain` — planner guess: BSM Free — **taken: BSM Free — "no second vault needed"**, the Password-Manager path is rejected — consequence the live scout added: gpu runs ESO `v0.19.1`, which predates the BSM provider, so C01 now carries the ESO upgrade as a prerequisite with its own gate (D-10, leg O-2) · **resolved**
- 2026-12-16 · planner→user · **Q4** Accept the recorded runbook deviations? — options: `accept all` | `accept except the MCP namespace row` | `reject` — **taken: accept all six** — D-1..D-4 and D-6 stand; D-5 (kube-vip's host-network privileges) became moot with answer 2 and is recorded as void. Answers 2, 10 and 9 then added D-7, D-8, D-9, D-10, D-11 in their place · **resolved**
- 2026-12-16 · planner→user · **Q5 (I-5)** Target inventory: how many, which hosts, which path reaches each? — options: `supply the list now` | `two sample targets as placeholders, filled later by config edit` — **taken: two sample placeholders** — the owner fills the real inventory by editing `services/gpu/prod/values.yaml`; the dev instance still carries no `agent-admin` target either way · **resolved**
- 2026-12-16 · planner→user · **Q6 (I-6)** The exact `agent-admin` sudo allowlist per target class? — options: `supply it` | `two-entry sample with the root-shell-equivalence stop rule armed` — **taken: two-entry sample** — the installer's `visudo -cf` plus the editor/pager/interpreter/pkg-manager/`find`/`tar`/`env`/`systemctl edit` refusal stays armed for whatever the owner finally writes · **resolved**
- 2026-12-16 · planner→user · **Q7 (I-7)** Hostnames and TLS issuer for the four HTTP surfaces? — options: `cluster-scoped LAN hosts on the lab letsencrypt-prod ClusterIssuer, no proxy-remote leg` | `public hosts through proxy-remote + hub` — **taken: LAN hosts** — `warpgate-admin.gpu.spencerslab.com`, `warpgate-dev.gpu.spencerslab.com`, `ntfy.gpu.spencerslab.com`, `approvals.gpu.spencerslab.com`, each from a per-namespace Certificate (C06) · **resolved**
- 2026-12-16 · planner→user · **Q8 (I-8)** Where do approver phones connect from, and is any approver on iOS? — options: `LAN/VPN only` | `public internet`; `iOS present` | `no iOS` — **taken: LAN/VPN, one iOS approver, ntfy `upstream-base-url` off, ntfy #1728 accepted** — so the accepted cost is iOS delivery latency (tens of minutes typical) rather than the topic-name + message-id disclosure the upstream makes · **resolved**
- 2026-12-16 · planner→user · **Q9 (I-9 + I-10)** Where does the OpenCode MCP config live, and which issuer guards the endpoints? — options: `workstation snippet + Keycloak client mcp` | `in-cluster runtime + Kubernetes service-account tokens` — planner guess: workstation + Keycloak — **taken: in-cluster runtime, `kubernetesServiceAccount` OIDC source with unique per-server audiences** — the live read confirms the premise (Coder `2.40.2` runs on gpu and the workspace pods are in `default`), but they run under the `default` ServiceAccount, so C11 creates `openchamber-mcp` as the gateable identity (D-11) and both servers go `noIngress: true`; Keycloak stays only for Warpgate's human-admin SSO · **resolved**
- 2026-12-16 · planner→user · **Q10 (I-11)** PostgreSQL backups? — options: `SeaweedFS S3 via the Barman Cloud plugin` | `run without backups` — planner guess: SeaweedFS S3 — **taken: none** — the plugin seat, `ObjectStore` and `ScheduledBackup` templates are removed from C09, the bucket-credential secret leaves the O-1 roster, and T-16 is recorded not-applicable (D-8) · **resolved**
- 2026-12-16 · planner→user · **Q11 (I-12)** Human Warpgate administrators and their authentication? — options: `password + OTP` | `SSO/OIDC` | `none yet` — planner guess: password + OTP — **taken: OIDC SSO, one human admin per instance, built-in admin unused** — C09 configures `sso_providers` (`type: custom`, issuer = the infra Keycloak realm `SpencersLab`, `match_by: subject`, client secret via `config_env_var_replace`), C10 links the account, O-4 registers the two clients with the exact `/@warpgate/api/sso/return` redirect · **resolved**
- 2026-12-16 · planner→user · **Q12 (I-3 live check + PSS)** Who runs the checks no read-only MCP can answer (svclb behaviour, kube-router enforcement, the warpgate pod under PSS `restricted`), and may the plan assume documented behaviour meanwhile? — options: `owner runs them at deploy, plan assumes documented behaviour` | `run them before dev starts` — **taken: owner leg (O-3), assumption allowed** — with `pss:` a per-namespace value so a rejection is answered by `baseline` and logged as a deviation; the svclb pool-label inertness check fell away with answer 2 · **resolved**
- 2026-12-16 · planner→user · **Q13 (Phase 2 unverified row)** Warpgate's minimum supported PostgreSQL is undocumented — which pin? — options: `17.5-19-bookworm` | `16.x` | `operator default` — **taken: `ghcr.io/cloudnative-pg/postgresql:17.5-19-bookworm`** with the Phase 3 migration success recorded as the evidence · **resolved**
- 2026-12-16 · placeholder · I-2 "how manifests are delivered" — options: `Flux | Argo CD | plain helm/kubectl` — taken: **not asked** — ArgoCD ApplicationSets from this repo is the only delivery route AGENTS.md permits (`never kubectl apply`), and the repo path is `charts/` + `services/gpu/prod/` + `custom-values/gpu/` · **resolved**
- 2026-12-16 · placeholder · "Where does OpenChamber run" (I-9, the factual half) — options: `workstation` | `in-cluster` — taken: **not asked as a blocker** at plan time; answer 9 settled it as in-cluster and the live read corroborated Coder on gpu — **resolved**

## Addendum round (2026-12-18 REPLAN, chunks C13–C20)

Appended by the plan session at the coordinator's direction (the accumulation law: the
plan records, the coordinator carries one batched round; the no-questions rule held until
the plan was finalised, so every line below was recorded and the run continued on the
guess). Full wording and the per-chunk gates live in the plan's "Addendum round" section
and `HANDOFF-addendum.md` §5.

- 2026-12-18 · planner→user · **A-Q1 (addendum §5 + Phase 2 step 4, custody clause)** Where does the token proxy run, given that the addendum requires a file the shell account cannot read and says to stop and report if that is impossible? — options: `loopback sidecar in the workspace pod` | `one proxy pod per path in default` | `proxy process on a workstation` — planner guess: **one proxy pod per path in `default`** — the live read settles the impossibility: the workspace pod runs the shell as uid 1000 with `fsGroup: 1000` and the kubelet projects Secret volumes root-owned in that group, so no mode exists that a uid-1000 sidecar can read and a uid-1000 shell cannot. The pod shape keeps the client secret out of the agent's pod (strictly stronger) and gives up the literal `127.0.0.1:8611` (D-A) · **open (best guess taken)**
- 2026-12-18 · planner→user · **A-Q2 (KEYCLOAK_URL / KEYCLOAK_REALM)** Which issuer and realm mint the MCP tokens? — options: `https://login.spencerslab.com` + realm `SpencersLab` | another realm (e.g. a machine-identity realm) — planner guess: **`login.spencerslab.com` / `SpencersLab`** (the issuer C09 already configures for Warpgate SSO and the hivetools Keycloak config builds from `domain`; the addendum's `sso.example.internal`/`homelab` are sample values) — impact: one string in three places; a wrong realm means no audiences and no roles and V-1/V-2 fail immediately · **open**
- 2026-12-18 · planner→user · **A-Q3 (Keycloak change method)** How are the realm objects applied? — options: `our kcadm script, operator-run` | `Admin REST from a workstation` | `Terraform` | `operator applies written steps` — planner guess: **the C13 script, operator-run via `kubectl exec` on the Keycloak pod** (the O-5 ntfy precedent; no Keycloak-as-code exists in this repo, so D-H refuses to invent one) · **open**
- 2026-12-18 · planner→user · **A-Q4 (addendum Phase 0 ESO row + File 1)** Which store serves the OpenBao unseal key, and will BSM Free hold a fourth project? — options: `new BSM project openbao → bitwarden-openbao ClusterSecretStore` | `reuse warpgate-shared + consumerNamespaces: openbao` | `a second bitwarden-cli + namespaced PM store in openbao` — planner guess: **new project `openbao`** — the addendum's literal `bitwarden-fields`/`SecretStore` is namespaced to `default` and cannot serve `openbao`, and the third option installs a second Bitwarden client for one key (D-D); the free-tier cap is the owner's fact, and the fallback is a one-line seat change · **open**
- 2026-12-18 · planner→user · **A-Q5 (addendum §5, admin-API permission)** May the seed Job create the secret backends through the Warpgate admin API? — options: `yes (seed Job)` | `no (operator types the UI table)` — planner guess: **yes** — the endpoint exists and needs `ConfigEdit`, which the O-4 scoped token already carries (read of `secret_backends.rs`, 2026-12-18); a "no" disables one flag and turns a step manual · **open**
- 2026-12-18 · planner→user · **A-Q6 (snapshot destination)** Where do OpenBao Raft snapshots go — a SeaweedFS S3 bucket or the SeaweedFS filer over CSI? — planner guess: **a `seaweedfs-storage` PVC** (infra hosts SeaweedFS, so it is off-cluster from gpu; no new uploader image or bucket credential leg) — impact: an S3-bucket answer adds an uploader image plus a credential leg to C14 · **open**
- 2026-12-18 · planner→user · **A-Q7 (the addendum's Phase 0 dependency)** Merge order and leg sequence against the open base PR: land C13–C20 in the same PR and run the base legs once against the final design, or merge/deploy the base, run T-1..T-18, then merge the addendum? — planner guess: **same PR** (Phase 6 deletes the `authorized_keys` the base installs, so a base-first deploy means install, verify, then redo) — impact: the owner's leg order and the evidence sequence only; the repo deliverables and the gate wording are identical · **open**
- 2026-12-18 · planner→user · **A-Q8 (SA names, addendum DoD 5)** Rename the Warpgate ServiceAccounts to `dev-warpgate` / `admin-warpgate`, or bind OpenBao's roles to the chart-derived `gpu-warpgate-*`? — planner guess: **the addendum's names** (one value per seat; the isolation is identical) — impact: two names in C15's script and the V-6 row if the owner prefers the derived form · **open**
- 2026-12-18 · planner→user · **A-Q9 (proxy process shape)** One proxy with two listeners (the addendum's literal) or one proxy per path? — planner guess: **one per path** (a compromised dev proxy then holds no admin credential, D-B) · **open**
- 2026-12-18 · planner→user · **A-Q10 (single-node Raft)** The official chart's raft templates expect an ensemble; the addendum rules one replica and rules HA out. — planner guess: **single-node Raft with `bootstrap_expect = 1`**, every field name read from `helm show values` (C14); if unsupported, stop with `NEEDS_INFO` because both alternatives break a fixed decision · **open**
- 2026-12-18 · experiment-rung · **A-Q11 (`source-address` critical option)** Ship it on or off? — taken: **off by default**, a flag in C15, decided by the addendum's own Phase 4 experiment; the live fact that both paths share one egress address (D-7) means the option cannot discriminate paths here, so the sshd `Match … Address` block keeps doing that job · **resolved at plan time (deploy experiment remains)**
- 2026-12-18 · planner→user · **A-Q12 (§10/§12/§13 tables)** The handoff summarises the troubleshooting table, the unverified-items table and the reference links instead of including them. — taken: **ship the named rows only and mark the gap `[ARTIFACT MISSING]`** in C20; ask for the three tables · **open**
- 2026-12-18 · planner→user · **A-Q13 (how target config is applied)** Manual over a root session with `scripts/warpgate-target/`, or the operator's configuration tool? — planner guess: **manual** (this repo ships no configuration-management tool); the files stay the deliverable either way · **open**
- 2026-12-18 · placeholder · **A-Q14 (addendum defaults)** `TOKEN_LIFESPAN` 5 min · `BURN_IN` 7 days · ports 8611/8612 · MCP key rotation 30 days · namespace `openbao` · recovery-key recipient: the operator out of band — taken: **accepted as stated, not asked**; the only departure is the proxy image pin (`:main` + named follow-up instead of a digest, D-C), recorded so it is visible · **resolved**
- 2026-12-18 · placeholder · **New legs the addendum plants** — `bitwardenIds.openbao-unseal-key`, `bitwardenIds.client` (the two proxy seats), the `openbao` BSM project id, and the OpenBao listener CA PEM. The first three are `<PLACEHOLDER: …>` custom-values legs at their future sites (C14, C16); the CA PEM is an empty-by-default seat leg the seed Job blocks on by name (C18). None is guessed, and C20 restates the runbook's placeholder count · **open (owner mints at O-1/O-10/O-11)**
- 2026-12-18 · dev C17 → review/owner · **Cedar `multiValuedClaims`** — C13's realm-role mapper writes `roles` as a flat MULTI-VALUED access-token claim and the served ToolHive 0.80.0 CRD exposes `authzConfig.multiValuedClaims`; the chunk specifies only the two nested-inline policies, so C17 set nothing (hard rule 2 — flagged, not silently added). If ToolHive needs the claim declared for set-`contains` semantics, that is a follow-up decision · **open (final review / owner)**
- 2026-12-18 · dev C17 → coord note · **aislop baseline moved to six** — the 6th error is `charts/warpgate-token-proxy/templates/secret-warpgate-token-proxy.yaml:47` (C16's landed file, same key-name heuristic class as the recorded five). Same owner decision; the PR-block wording stays valid ("the recorded false-positive class") · **open**
- 2026-12-18 · dev C18 → OWNER (before any O-13 window) · **Warpgate CA-trust rung** — Warpgate 0.32.0 has NO private-CA trust surface for its Vault/OpenBao client (source-verified: `configure_http_tls_connector` hardcodes `root_cert: None`; vaultrs ignores `VAULT_CACERT`/`VAULT_CAPATH`/`VAULT_SKIP_VERIFY`; `tls_skip_verify` is the only switch and is forbidden). The chunk's one named Plan B: serve the OpenBao API on a public-CA certificate for a LAN host name — added exposure (the 8200 address surface grows to wherever the name resolves; NetworkPolicies still gate), requires explicit owner approval; the alternative is waiting for an upstream trust surface. The merged change stays inert either way (the CA ConfigMap + guard + seed block ship; no mount is wired — 0.32.0 has no surface that reads one; the mount rides the deploy-window seat edit when the mechanism or Plan B lands, runbook O-13) · **open**


## Replan round (2026-12-19, Password-Manager-only → chunk C21)

Appended by the plan session at the coordinator's direction, same accumulation law as the
addendum round: the plan records, the coordinator carries one batched round, and the
no-questions rule held until this replan was finalised. The full wording and the per-chunk
gates live in the plan's "2026-12-19 replan round" section and in `chunks/C21.md`;
DECISIONS.md carries the ruling and the measured facts.

- 2026-12-19 · **human (owner, in-session)** · **A-Q4 re-settled** — after the run reached
  its PR end state the owner ruled **Password Manager only**, which answers the question
  the planner had opened on 2026-12-18 (which store serves the OpenBao unseal key, and
  will BSM Free hold a fourth project) by removing its premise: no BSM at all, so no
  fourth project, no machine account and no hand-placed `bitwarden-token-*` Secret. The
  unseal key arrives through the addendum's own Password-Manager shape, corrected to a
  **namespace-local** store rendered by `charts/openbao` — and narrowed once more under
  A-Q17: that store is `bitwarden-login` and the read is the item's `password`, not the
  addendum's `bitwarden-fields` custom field · **resolved 2026-12-19 (owner decision;
  supersedes D-D and the answer-3 product choice; shipped shape narrowed again by the
  round-closed entry below)**
- 2026-12-19 · plan→user · **A-Q15** — with BSM gone, does gpu's ESO seat still move?
  options: `no bump — gpu stays at published chart 1.0.10 on the retired registry, the
  nine-cluster chart leaves the change set, leg O-2 disappears` | `keep the bump the
  branch already made (0.19.1 → 2.15.0) for registry hygiene and fleet parity, and own
  the window over 34 Ready ExternalSecrets on the cluster hosting Coder and the inference
  stack` — plan guess: **no bump**, settled by the experiment rung rather than by taste
  (live reads 2026-12-19: gpu's 0.19.1 reconciles `engineVersion: v2`, `mergePolicy`,
  `deletionPolicy: Delete` and per-item `sourceRef.storeRef` today; and with the stores
  rendered by the ticket's own charts, nothing needs a freshly published wrapper to reach
  the cluster) — impact: O-2 retires, `charts/external-secrets-bitwarden` reverts
  byte-identical to `origin/main`, and the retired-registry pin stays the Deferred
  hygiene ticket · **resolved 2026-12-19: OVERRIDDEN — the owner KEPT the bump. Leg O-2 stays live (base
  re-read 34 Ready ExternalSecrets), D-10 survives with its reason replaced, C01 AC6/AC8
  stay live, `t1`'s registry arm and the §2 pin rows stay; the impact above is the
  superseded guess's impact**
- 2026-12-19 · plan→user · **A-Q16** — is the weakened store fence acceptable as shipped?
  options: `accept it (one vault account behind every webhook store; separation rests on
  per-seat leg discipline, namespace-local stores, NetworkPolicies and the targets'
  sshd)` | `buy the fence back with a second vault and a second bitwarden-cli per
  isolation domain — the shape owner answer 3 rejected on 2026-12-16` — plan guess:
  **accept, and name it out loud** in DECISIONS (D-L), the plan's Risks, the runbook
  §12.3 layer list and C21's AC7 arms, never as a silent downgrade — impact: the runbook's
  Phase 1 store-fence gate and the T-11/V-2-class evidence rows get PM-era arms (a
  namespace with no store reads nothing; a render naming the peer's leg prefix is red)
  · **resolved 2026-12-19: ACCEPTED AS SHIPPED — D-L's belt-not-wall wording and C21
  AC4/AC7 are the shipped shape; no second vault, no second `bitwarden-cli`**
- 2026-12-19 · plan→user · **A-Q17** — the mint shape of the Password-Manager roster:
  options: `one item per concern (the repo convention): the instance item carries the
  admin password plus the encryption_key and api_token custom fields, so seven seat legs
  collapse to four per bastion` | `one item per value, keeping today's seven leg keys and
  minting twice as many items` — plan guess: **one item per concern** (the `<service>`,
  `<service>-db`, `<service>-sso` pattern the other 55 charts follow; it also closes the
  C06 open question (b) for free, because the solver token is already a Password-Manager
  login item) — impact: the seat leg key names and their custom-values legs, the runbook
  §5 roster and the §4 placeholder count. The produced Secret names and keys do not move
  · **resolved 2026-12-19: OVERRIDDEN — one item per value. Derived as D-O, D-N retired; no
  leg key renames; no `bitwarden-fields` read ships; O-1 is 18 new items + 1 reused + 2 at
  O-10; placeholder legs 29 → 24 there, tree 67 → 62 expected**
- 2026-12-19 · correction, not a question · the replan brief carried two premises that a
  live read falsified, recorded so nobody re-derives them: the lab's Password-Manager
  stores are **namespaced `SecretStore`s in `default`** (no `ClusterSecretStore` exists on
  any cluster), so C14's store must be namespace-local and **C16 needs no template fix at
  all** — its `bitwarden-login`/`kind: SecretStore` leg in `default` is already correct
  and changing it would break it · **resolved (measured 2026-12-19; DECISIONS)**

### Batched round closed (2026-12-19, same session) — A-Q15..A-Q17 answered

- 2026-12-19 · **human (owner)** · **A-Q15** — options were `no bump` | `keep the bump`.
  **Taken: KEEP THE BUMP** — gpu's seat moves to the forge-published `2.15.0` wrapper for
  fleet parity and off the retired registry. Consequence: **leg O-2 stays live** (base
  re-read 34 Ready ExternalSecrets), D-10 survives with its reason replaced (so the row
  above that retired D-10/O-2 is corrected by DECISIONS "batched round closed 2026-12-19"),
  C01 AC6/AC8 stay live, runbook §2 keeps its before/after pin rows minus the
  sdk-server row, `t1`'s registry arm and `t2`'s pin-table arm stay, C01's two-step
  landing note retires as moot (C21 ships no wrapper-chart content), and the store shape is
  untouched because it never depended on the seat pin · **resolved (owner override of the
  plan's guess)**
- 2026-12-19 · **human (owner)** · **A-Q16** — options were `accept the weakened fence` |
  `buy it back with a second vault + second bitwarden-cli`. **Taken: ACCEPT AS SHIPPED.**
  D-L's belt-not-wall wording, the runbook §12.3 re-statement and C21 AC4/AC7's arms are
  the shipped shape; no second vault is bought, so answer 3's rejection of that shape
  still holds. Recorded as an acceptance, not a closure: one vault account's reach now
  covers five more namespaces · **resolved (plan's guess confirmed)**
- 2026-12-19 · **human (owner)** · **A-Q17** — options were `one item per concern` |
  `one item per value`. **Taken: ONE ITEM PER VALUE.** Derived as DECISIONS **D-O**, and
  **D-N is retired**. Consequences: all 21 leg keys stand (nothing renames, so the
  sentinel↔leg 1:1 arms keep their shape), O-1 is **18 new items + 1 reused + 2 at O-10**,
  every value is its item's `password` on `bitwarden-login` (the LiteLLM/searxng gpu
  precedent), **no `bitwarden-fields` read exists anywhere** so the ticket ships one store
  kind (five `bitwarden-login` objects: four from `charts/warpgate-ns`, one from
  `charts/openbao`), C14's unseal read becomes `property: password`, and the placeholder
  legs move 29 → 24 in `custom-values/gpu` (tree 67 → **62 expected**) · **resolved (owner
  override of the plan's guess)**
- 2026-12-19 · correction to the entry above · **A-Q4's shipped shape changed with D-O**: the
  unseal key now arrives through a namespace-local **`bitwarden-login`** store read as
  `property: password`, not the `bitwarden-fields`/`unseal_key` custom-field read that
  entry recorded. The store-scope correction (the lab's PM stores are namespaced in
  `default`, no `ClusterSecretStore` exists) is unaffected and still governs · **resolved**

### Final-review round (2026-12-19, review-full over C01–C21) — no ask opened

- 2026-12-19 · correction, not a question · the whole-plan review returned
  **CHANGES_REQUESTED** on two findings and the coordinator directed one fix chunk. No
  question is opened by either: the BLOCKER (`chunks/C06.md`) has one shape that works — a
  per-app `warpgate-ns:` leg carrying the **already-minted** solver item — and the MAJOR
  (`chunks/C08.md`, `chunks/C09.md`) moves three lines to the path the served CRD actually
  has. Both preserve every produced Secret name and key (C21 AC5's frozen set) and neither
  grows O-1's 18-item roster. Recorded so nobody re-derives the pairing site or the CRD path
  from a chart comment: the two claims that were wrong are `charts/warpgate-ns/values.yaml`'s
  "the UUID leg lives once, at the top level" and the sweep's acceptance of a top-level leg for
  a per-app chart's key · **resolved (fix chunk C22, no owner input needed)**
- 2026-12-19 · plan→coord, noted not asked · the sentinel sweep is shared by t2/t10/t12/t13/t25
  and counts a top-level leg as a pairing site, so **the custom-values leg alone reddens five
  green legs** (measured: `SENTINEL-1-N: key 'cert-manager-solver-token' has 2 valid legs`).
  C22 therefore ships the per-consumer re-anchor in the same round; the coordinator should not
  route the sweep change as a separate "test repair" after the code commit · **noted**
- 2026-12-19 · still owner-riding, unchanged by this round · the Warpgate 0.32.0 private-CA
  trust rung (Plan B needs approval), the aislop six-error allowlist-vs-O-1-mint choice, the
  ToolHive `multiValuedClaims` follow-up, and the O-2 window approval. C22 answers none of
  them; it does make O-1's roster deliverable end to end, since the reused solver item was the
  one roster row the tree could not reach (C21 AC8's note) · **open (owner)**

### Restructure round (2026-12-19, owner chart directive → chunks C23–C27)

Five asks, every one with a best guess already taken so the waves run without parking. None is a
preference question the repo could answer: each is a fork whose cost lands differently depending
on the answer.

- 2026-12-19 · plan→user · **A-Q18** — what does the `ssh` alias serve? options: `the Warpgate web
  front door over HTTPS (admin UI + browser web-SSH) — the only thing the hub can carry, because
  the public path is one autossh -R 443 tunnel and every proxy-local fan-out Service is port 443`
  | `also the raw SSH protocol on 2222/2223 — NOT an alias: it needs a second remote forward, a
  TCP entrypoint (or ProxyProtocol passthrough) at the edge, its own DNS record, and it loses the
  L7 auth chain entirely` | plan guess: **the front door only**, C27 as written. Impact if
  otherwise: a new chunk (call it C28) across `services/proxy-remote` + `services/proxy-local`
  with a public-TCP exposure review, and the SSH host-key/known-host material in play again ·
  **resolved 2026-12-19 (owner): the web front door, HTTPS only.** Raw SSH stays out of scope and
  there is no C28; C27 ships as written and the one-443-tunnel boundary is recorded as shipped
  shape, not an open question
- 2026-12-19 · plan→user · **A-Q19** — which path does `ssh` front, and behind which chain?
  options: `the admin seat behind the hub's crowdsec + user-allowlist row (the llama/ai-router
  gpu shape) — Warpgate's own login is the Keycloak round trip its config starts from, so a hub
  SSO hop would fight it` | `the admin seat behind hub SSO (ssoRedirectPath like the llama row)`
  | `both paths (a second public host, e.g. ssh-dev)`. Plan guess: **admin + user-allowlist**.
  Impact if otherwise: one values entry and one runbook row for the chain; a second host also
  means a second Keycloak client redirect-URI leg (C13's objects are owner-side), which C27
  already flags as a new operator leg · **resolved 2026-12-19 (owner): crowdsec + user-allowlist, no hub SSO hop, admin seat only.**
  The plan's reading held; the hub chain adds no Keycloak redirect-URI leg, so the only URI
  question left is the instance's own OIDC view of its host (C27 AC5, owner-side)
- 2026-12-19 · plan→user · **A-Q20** — do the two bastion admin front doors also move to the
  generic config? options: `keep them chart-owned as shipped — they hold the
  router.entrypoints: websecure pin (the cluster runs no web→websecure redirect, read in the C08
  review) and their listener terminates TLS from the namespace-local certificate the process
  mounts` | `move them too, for one idiom everywhere, and accept that the admin host also
  answers on the cleartext entrypoint and inherits default-llama-timeouts`. Plan guess: **keep
  the pin**, and add only the `ssh` alias route (C27). Impact if otherwise: C26 grows two more
  alias Services and two more service entries, the `<ns>-tls` certificates stay anyway (the pod
  reads them), and the runbook's TLS rows change twice · **resolved 2026-12-19 (owner): OVERRIDDEN — MOVE the two bastion front doors.** All three
  remaining HTTP surfaces go to the generic config, so the merged chart ships zero Ingress objects
  and four `default` aliases serve four hosts; the accepted costs (no `router.entrypoints:
  websecure` pin and no `ingressClassName` on any moved host, with no redirect and no https-only
  Middleware existing on gpu to restore it; every moved host inherits
  `default-llama-timeouts@kubernetescrd`) are shipped shape, recorded in DECISIONS D-T as amended
  and stated in C26's head and the runbook. C26 grew M → L; ids and waves unchanged
- 2026-12-19 · plan→user · **A-Q21** — when do the reworked charts take app-template `5.4.0`?
  options: `now, in C23/C24 for the charts this round touches (the directive says "current
  version"; litellm and blackbox-exporter already pin 5.4.0)` | `hold at 5.0.1 and let AD-345
  (2026-12-ad-345-dep-app-template-v5-4-0) sweep the fleet, including these, in one lane`. Plan
  guess: **now**, limited to the touched charts. Impact if otherwise: C23 task A and the merged
  chart's vendored tarball change, and nothing else in the round depends on the version ·
  **resolved 2026-12-19 (owner): bump the touched charts to 5.4.0 now.** C23 task A and C24's
  vendored tarball carry `app-template 5.4.0`; the other 59 charts stay with AD-345, and nothing
  else in the round depends on the version
- 2026-12-19 · plan→user · **A-Q22** — does `charts/warpgate-token-proxy` join the single
  warpgate chart? options: `yes — it is named for warpgate, ships this repo's own container, and
  C25 is moving its path's credential and belts into the same place (D-S)`. | `no — it is the
  MCP access path, lives in default, reads Keycloak client pairs and shares no object with the
  bastions, so it stays a separate chart like openbao`. Plan guess: **yes**. Impact if otherwise:
  C24 keeps that chart in place (one directory survives), the C25 destination becomes that chart
  instead of the merged one, and the seat set is unchanged · **resolved 2026-12-19 (owner): the token-proxy joins the single warpgate chart.** C25's
  destination is the merged chart as planned; `charts/openbao` and `charts/ntfy` stay separate
- 2026-12-19 · correction, not a question · three things the restructure settled by reading
  rather than asking, recorded so nobody re-derives them: `serviceaccount-openchamber-mcp.yaml`
  is already deleted (C17 `22cbc436e`), so directive 3's file list is exactly eight; retired
  chart directories strand no CI cell (`scripts/forgejo-tag-state.sh:159-166` walks the working
  tree), so there is no owner ledger leg; and `ssh` collides with no existing host in any
  `subdomains:` roster (120 + 49 + 75 + 58 keys scanned), so the name the owner chose is free ·
  **noted**

### Restructure round closed (2026-12-19, same session) — A-Q18..A-Q22 answered by the owner

Four of the five confirmed the plan's taken guess; **A-Q20 overrode it**. The override is the one
that changes scope, so it is the entry with the longest consequence, and the rest are recorded so
the ledger shows the whole round in one place.

- 2026-12-19 · **human (owner)** · **A-Q18** — options were `web front door over HTTPS` |
  `also the raw SSH protocol`. **Taken: the web front door, HTTPS only.** Consequence: C27 ships
  as written (hub entry + gpu public hop fronting the admin UI, browser web-SSH included), the
  SSH listener stays unpublished on the node address at 2222/2223, and no C28 is minted ·
  **resolved (plan's guess confirmed)**
- 2026-12-19 · **human (owner)** · **A-Q19** — options were `admin seat + user-allowlist` |
  `admin seat + hub SSO` | `both seats`. **Taken: admin seat behind crowdsec + user-allowlist.**
  Consequence: no SSO callback Ingress in the render (C27 AC1 grades its absence), and **no new
  Keycloak redirect-URI leg from the hub chain** — Warpgate's own login flow stays the only auth
  in front of the UI, and the instance's OIDC view of its host remains the owner-side question
  C27 AC5 already names · **resolved (plan's guess confirmed)**
- 2026-12-19 · **human (owner)** · **A-Q20** — options were `keep the bastions' chart-owned
  ingress with its websecure pin` (the plan's guess) | `move them to the generic config for one
  idiom`. **Taken: MOVE.** Consequences, all folded in: **C26 grows to all three remaining HTTP
  front doors** (`approvals`, `warpgate-admin`, `warpgate-dev`) and size M → L; the merged chart
  renders **zero** `kind: Ingress` objects; four `default`-namespace `ExternalName` aliases
  (`gpu-ntfy`, `gpu-warpgate-approvals`, `gpu-warpgate-admin`, `gpu-warpgate-dev`) carry the
  routes, and the two bastion aliases carry
  `traefik.ingress.kubernetes.io/service.serversscheme: https` because Traefik reads service
  annotations off the Service it routes to — the pod's own Service keeps its copy, but the alias
  is the leg that matters; **the certificate roster does NOT shrink further** (2 Certificates and
  2 solver legs stand, because the bastion *process* mounts `warpgate.tls_cert_secret`), only its
  reason narrows — no Ingress reads those Secrets any more, the edge uses `cluster-wildcard-cert`;
  and the accepted costs are recorded as shipped: the four moved hosts lose the
  `router.entrypoints: websecure` pin and `ingressClassName` on a cluster with no web→websecure
  redirect and no https-only `Middleware` anywhere on gpu (measured: zero `kind: Middleware`
  hits), and every moved host inherits `default-llama-timeouts@kubernetescrd`. DECISIONS D-T is
  amended; C27 now consumes C26's alias instead of minting one · **resolved (owner override of
  the plan's guess)**
- 2026-12-19 · **human (owner)** · **A-Q21** — options were `bump the touched charts to 5.4.0 now`
  | `hold for AD-345`. **Taken: bump now.** Consequence: C23 task A and C24's vendored tarball
  carry `app-template 5.4.0`; the other 59 charts stay with the fleet-sweep ticket; nothing else
  in the round depends on the version · **resolved (plan's guess confirmed)**
- 2026-12-19 · **human (owner)** · **A-Q22** — options were `the token-proxy joins` | `it stays
  separate`. **Taken: joins.** Consequence: `charts/warpgate-token-proxy` is retired with the
  other two (C24), C25's destination is the merged chart's token-proxy role, and
  `charts/openbao` / `charts/ntfy` stay their own charts · **resolved (plan's guess confirmed)**
- 2026-12-19 · correction to the entry above · **the C27 note about a possible new operator leg**
  ("if Keycloak's redirect URIs do not yet include the public host") **survives the A-Q19 answer**
  unchanged: that leg comes from the *instance's* OIDC client (C13, owner-side), not from the hub
  chain A-Q19 declined · **resolved**
