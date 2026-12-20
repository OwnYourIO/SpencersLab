<!--
Provenance: the owner's message of 2026-12-18, received in-session on board card
AD-252 (https://wekan.spencerslab.com/b/TNQJ2BrXenZovngTS/ai-dev/fkyABCrAhLdZbM2RT)
and written here VERBATIM by the plan session at the start of the REPLAN. This file
is the addendum's text of record: the plan's Open questions and every chunk C13+
cite it rather than restating it. The base brief of record stays the card
description (the Dec 12 2026 deployment runbook) — see CARD.yaml and
.agents/notes/warpgate-runbook.md. The addendum REPLACES parts of the base design;
the superseded rows are named in DECISIONS.md's 2026-12-18 section.
-->

# Warpgate runbook addendum: Keycloak identity and short-lived SSH certificates

Dec 18, 2026 · @TheHackmeister

## 1. Framing

This handoff is for an autonomous coding and operations agent. It is self-contained apart from one dependency named below; execute it top to bottom.

- Date basis: facts and versions were read from primary documentation on 18 Dec 2026.
- Execution status: nothing in this document has been run. Every manifest, command and expected output is untested against a live system.
- Dependency: this extends the base runbook, Warpgate deployment runbook (agent handoff). That deployment must be complete with its acceptance tests T-1 to T-18 passing. If you do not have its text, stop and ask for it.
- Flags: where an input you need is absent, write [ARTIFACT MISSING] and stop. Where this document marks something [NEEDS VERIFICATION], check it against the live source before you rely on it. Do not fill either gap by guessing.
- Before you edit anything: restate the goal, the constraints, the non-goals and your first step to the operator, and wait for confirmation.

## 2. Mission and definition of done

Make Keycloak the identity that authenticates the agent at the two ToolHive MCP endpoints, and replace each Warpgate instance's long-lived SSH client key toward the targets with 5-minute certificates signed by an OpenBao SSH certificate authority. The per-command approval gate on the targets must behave exactly as it does today.

Done when every statement is true:

1. A request to ssh-dev or ssh-admin without a Keycloak token for that endpoint's audience returns HTTP 401.
2. A token from client openchamber-dev is rejected by ssh-admin, and the reverse.
3. OpenChamber's environment and opencode.json contain no bearer token; a loopback proxy supplies and refreshes tokens.
4. OpenBao is unsealed after a pod restart with no manual step, and exposes SSH mounts ssh-dev and ssh-admin with different CA keys.
5. The dev-warpgate service account can sign on ssh-dev/sign/agent-dev and nowhere else; admin-warpgate can sign on ssh-admin/sign/agent-admin and nowhere else.
6. Every target's sshd log shows agent logins as ED25519-CERT with key ID warpgate:<user>:<session ID>.
7. No target has a file in /etc/ssh/authorized_keys/ for agent-dev or agent-admin.
8. With OpenBao sealed, a command on either path fails and does not run.
9. Base tests T-1 to T-18 pass, and the validation in section 9 passes.

## 3. Fixed decisions and hard rules

These are settled. Do not redesign them; if one proves impossible, stop and report.

Decision / Why / Rejected:

- OpenBao is the SSH CA — Unmodified Warpgate can obtain certificates only from a Vault-compatible SSH engine; OpenBao is the MPL-licensed one — Rejected: HashiCorp Vault (licence); step-ca and OPKSSH (Warpgate cannot call them); static keys (no central revocation)
- Two mounts, ssh-dev and ssh-admin, with separate CA keys — A dev certificate can never be valid for agent-admin, independent of role configuration — Rejected: One mount with two roles
- Warpgate logs in to OpenBao with Kubernetes service-account auth — No stored credential in Warpgate — Rejected: AppRole (static secret); a Keycloak-token proxy sidecar (untested with Warpgate, adds a dependency without adding security)
- Keycloak authenticates only the MCP endpoint hop — It is the one hop where a Keycloak token is actually verified — Rejected: PAM or SSSD on targets (Warpgate, not the agent, is the SSH client)
- The MCP-pod-to-Warpgate hop keeps a static key — Warpgate does not accept SSH user certificates inbound — Rejected: Per-command Warpgate tickets (moves the long-lived secret to an API token)
- OpenBao: single node, Raft storage, static-key auto-unseal — Matches the one-instance-per-service convention; restarts unattended — Rejected: Three-node Raft; manual unseal
- Certificates carry one principal, no extensions, and source-address if Warpgate accepts it — Exec-only; a copied certificate is useless elsewhere — Rejected: force-command in the certificate (sshd ForceCommand already governs)
- Token injection by a loopback proxy beside OpenChamber — OpenCode has no documented non-interactive OAuth; a static token expires — Rejected: Long-lived bearer token in the environment

Hard rules. The base runbook's rules also apply.

1. Do not remove a Warpgate public key from a target until that target has passed the Phase 5 gate and the burn-in.
2. Never give dev-warpgate a backend, role or policy that reaches ssh-admin.
3. Never set Warpgate host-key verification to auto-accept.
4. Never add permit-pty or a forwarding extension to a role.
5. Revoke the OpenBao root token when configuration is finished.
6. Change one target at a time, with a root session open, and run sshd -t before each reload.
7. Follow the house conventions in section 8 for every file you write. Mirror existing files in the GitOps repository; do not introduce a new layout.

## 4. Architecture and trust boundaries

The dev path is shown. The admin path is identical with admin names, its own client, audience, mount, CA and egress IP.

OpenCode (inside OpenChamber) -> token proxy on 127.0.0.1:8611 (obtains a Keycloak client-credentials token for client openchamber-dev, sets Authorization on every request) -> ToolHive proxy for MCPServer ssh-dev (verifies issuer, signature, expiry, audience ssh-dev [Keycloak verified here]; Cedar policy requires role mcp-dev) -> MCP server pod ssh-dev (ssh -T mcp-dev:<target>@dev-warpgate -- <command> [static key, unchanged]) -> dev-warpgate (authenticates the key, records the session, logs the exec string; generates a one-time Ed25519 key; logs in to OpenBao with its Kubernetes service-account token; asks ssh-dev/sign/agent-dev for a 5-minute certificate) -> target sshd, user agent-dev, from the dev egress IP (trusts the ssh-dev CA only in this Match block; ForceCommand /usr/local/sbin/approve-exec [ENFORCEMENT POINT]) -> approval service -> ntfy -> human.

Where enforcement happens: Whether a command runs: only the approve-exec wrapper on the target, after a human approves that exact command. Which account a path can become: the target's sshd, by Match User ... Address ..., CA trust and principals file. Which endpoint a token can call: ToolHive, by audience and role.

Where it does not happen: Keycloak does not authenticate anything past the ToolHive proxy. The certificate's key ID names the Warpgate service user, not a Keycloak identity. OpenBao cannot tell which Warpgate user a sign request is for. It limits which account a Warpgate instance can obtain a certificate for, nothing more. OpenCode's permission rules and the token proxy are conveniences inside the agent's reach. Treat the agent host as hostile.

## 5. Operator inputs

Ask for every HUMAN value in one message and halt until you have them. Resolve verify values by reading the live system, and derive values from the others. Never ask for a secret value; ask for the Bitwarden item UUID.

KEYCLOAK_URL https://sso.example.internal HUMAN · KEYCLOAK_REALM homelab HUMAN · Keycloak change method (Admin API, kcadm, Terraform, or operator applies your written steps) HUMAN · bitwardenIds.openbao-unseal-key UUID of a Bitwarden item holding a new 32-byte key HUMAN · bitwardenIds.openchamber-dev-client, bitwardenIds.openchamber-admin-client UUIDs of login items: username is the client ID, password is the client secret HUMAN, after Phase 1 creates the clients · Where OpenChamber runs, and whether a helper process may run beside it (in-cluster pod or workstation) HUMAN · How target host configuration is applied (manual over a root session, or the operator's configuration tool) HUMAN · Target inventory and root access method (base runbook inputs I-5 and I-13) HUMAN, if not already held · Off-cluster location for OpenBao snapshots (SeaweedFS bucket) HUMAN · Recipient for OpenBao recovery keys and root token (the operator, out of band) HUMAN · Permission to call the Warpgate admin API for secret backends (Yes or no) HUMAN · TOKEN_LIFESPAN 5 minutes default · BURN_IN 7 days default · OpenBao namespace openbao default · Token proxy ports 8611 (dev), 8612 (admin) default · Key rotation interval for mcp-dev and mcp-admin 30 days default · GitOps repository layout and app registration pattern OwnYourIO/SpencersLab verify: read existing applications and mirror them · SecretStore names and kind bitwarden-login, bitwarden-fields verify: kubectl get secretstore,clustersecretstore -A · Warpgate service-account names Chart-generated verify: kubectl get sa -n warpgate-dev and -n warpgate-admin · Installed versions of Warpgate, Keycloak, ToolHive, ESO, OpenCode — see section 6 verify · Storage class for the Raft volume Cluster default verify · Time synchronization on targets chrony verify · Realm issuer URL KEYCLOAK_URL/realms/KEYCLOAK_REALM derive · Token endpoint Issuer URL plus /protocol/openid-connect/token derive · Dev and admin egress IPs Base runbook input I-4 derive · CA public keys ssh-dev.pub, ssh-admin.pub Read from OpenBao in Phase 3 derive

## 6. Phase 0: prerequisites and version pins

Tick every item before Phase 1. Record the exact version and image digest you pin for each component.

[ ] Base runbook complete; T-1 to T-18 pass today, not from an earlier run.
[ ] Warpgate is v0.30.0 or later on both instances. Read it from the pod image tag. Certificate authentication does not exist before v0.30.
[ ] Keycloak version recorded. Federated client authentication with Kubernetes service-account tokens needs 26.6 or later; below that, use client secrets.
[ ] ToolHive serves toolhive.stacklok.dev/v1beta1: kubectl get crd mcpoidcconfigs.toolhive.stacklok.dev succeeds.
[ ] OpenBao chart openbao/openbao 0.30.9 with OpenBao v2.7.4 or later. Warning: earlier 2.7.x builds carry advisory GHSA-xjrm-7q3h-qvj3, a denial of service. Confirm the current pin with helm search repo openbao/openbao --versions; render through ArgoCD, never helm install.
[ ] ESO serves external-secrets.io/v1 and both stores report Ready. Warning: the base runbook's Phase 1 assumed the Bitwarden Secrets Manager provider. Use the stores that already exist in this cluster and the remoteRef pattern in section 8. If the existing stores cannot serve a custom field, stop and report.
[ ] cert-manager has an internal CA issuer you can use for OpenBao's listener certificate.
[ ] NetworkPolicy is enforced in this cluster. Prove it with a deny rule and a failing connection; do not assume.
[ ] Every target's clock offset is under 10 seconds. Warning: certificates live five minutes; a drifting target rejects every login.
[ ] ArgoCD is healthy and you know how an application is registered in the repository.
[ ] Any cluster-level setting you change is applied on every k3s server node, not one.

Component pins: Warpgate v0.30.0 minimum; keep the base runbook's pin (pod image) · OpenBao v2.7.4, chart 0.30.9 (bao version) · Keycloak installed version; 26.6 minimum for federated client auth (admin console, server info) · ToolHive operator keep the base runbook's pin (operator Deployment image) · ESO installed version (Deployment image) · OpenCode installed version (opencode --version) · Token proxy image by digest (your build or the chosen upstream)

Gate: every box ticked, pins and digests written to the repository alongside the application definitions.

## 7. Phased work with gates

Phases 1 and 2 change only the MCP endpoint. Phases 3 to 6 change only the Warpgate-to-target hop. Static keys and certificates run side by side until Phase 6, so every phase before it can be rolled back without console access.

Phase 1: Keycloak objects — 1. Realm roles mcp-dev and mcp-admin. 2. Client scopes aud-ssh-dev and aud-ssh-admin. Each has an audience mapper adding ssh-dev or ssh-admin to the access token, and a realm-role mapper writing roles to a flat, multivalued, top-level access-token claim named roles. 3. Clients openchamber-dev and openchamber-admin: confidential, service accounts on, standard flow and direct access grants off, full scope allowed off. Assign only the matching scope as a default scope. 4. Assign mcp-dev to the service account of openchamber-dev, and mcp-admin to that of openchamber-admin. 5. Set each client's access-token lifespan to TOKEN_LIFESPAN. 6. Give the operator the two client IDs and secrets to store as Bitwarden login items, and collect the two UUIDs. Gate: validation V-1 passes for both clients. Rollback: delete the two clients, two scopes and two roles.

Phase 2: Keycloak at the MCP endpoints — 1. Apply the MCPOIDCConfig objects and the oidcConfigRef change from section 8. 2. Apply a Cedar authorization config per server: default deny; permit listing tools and calling run_command and list_targets only when the roles claim contains that path's role. 3. NetworkPolicy: allow the ToolHive proxy pods to reach Keycloak on 443. 4. Deploy the token proxy beside OpenChamber. Requirements: two listeners on loopback only, one per path, each forwarding to one ToolHive proxy URL; each obtains a client-credentials token for its own client, caches it, refreshes before expiry, and replaces any Authorization header the caller sent; verifies TLS to Keycloak and ToolHive; passes streaming responses; reads the client secret from a memory-backed file that the account running OpenCode's shell tool cannot read (if that separation is impossible where OpenChamber runs, stop and report); non-root uid 1000, all capabilities dropped, read-only root filesystem, image pinned by digest; never logs tokens. Evaluate an existing proxy with OAuth2 client-credentials injection first; write one only if none meets every requirement. 5. Replace the two MCP entries in opencode.json with the version in section 8. Remove MCP_DEV_TOKEN and MCP_ADMIN_TOKEN and whatever issued them. Gate: V-2, V-3 and V-13 pass. Rollback: restore the previous MCPOIDCConfig and opencode.json.

Phase 3: OpenBao — 1. Register an ArgoCD application for chart openbao/openbao in namespace openbao, mirroring an existing application. One replica, Raft storage, listener TLS from cert-manager. 2. Apply the ExternalSecret for the unseal key (section 8) and mount the resulting Secret as a file. Configure the static seal to read it. 3. Apply the NetworkPolicy from section 8. 4. Initialize once. Deliver the recovery keys and root token to the operator out of band. This is the one secret that originates in the cluster; it must not be written to Git, a Secret, or your report. 5. Run openbao-ssh-setup.sh from section 8 with the root token, then revoke the root token. 6. Enable a file audit device on stdout and confirm the log pipeline receives it. 7. Schedule Raft snapshots to the off-cluster location and test one restore into a scratch instance. Gate: V-4, V-5 and V-6 pass. Rollback: delete the application and its volume; nothing depends on OpenBao yet.

Phase 4: Warpgate secret backend and pilot target — 1. Make each Warpgate trust the CA that signed OpenBao's listener certificate. Do not disable TLS verification. 2. Add a secret backend on each instance. The documentation places this in the admin UI under Config > Secret backends and says Terraform and GitOps do not manage it; check the admin API schema for an endpoint. If there is none, or the operator declined API access, write out these values and ask the operator to enter them. (Setting table: Address https://<openbao service>.openbao.svc:8200 both; Authentication Kubernetes, role dev-warpgate / admin-warpgate; Allowed path prefixes ssh-dev/sign/agent-dev / ssh-admin/sign/agent-admin.) 3. Never leave allowed path prefixes empty. Empty allows any path. 4. Choose one pilot target per instance. Put it in the migration state (Phase 5, steps 1 to 5). 5. Switch the pilot target in Warpgate to certificate authentication with that backend, mount and role. 6. Open one session. Read the OpenBao audit entry for the sign request and record the fields Warpgate sent. 7. Test source-address: add default_critical_options with that instance's egress IP as a /32 to the role and open a new session. If it connects, keep the option on both roles. If Warpgate rejects the certificate, remove the option; the sshd Match ... Address block already enforces the restriction. Gate: V-7 and V-8 pass on both pilot targets. Rollback: switch the target back to its stored key; the key file is still on the target.

Phase 5: target rollout — Per target, one at a time: 1. Confirm the clock offset is under 10 seconds. 2. Install the CA public keys for the paths allowed to reach this target under /etc/ssh/ca/, root-owned, mode 0644. 3. Install the principals files from section 8. 4. Set LogLevel VERBOSE. 5. Migration state: install the sshd drop-in from section 8 with the AuthorizedKeysFile /etc/ssh/authorized_keys/%u line still present in the two address-matched blocks. sshd -t, reload. 6. Switch the target in Warpgate to certificate authentication. Gate: V-7, V-8 and V-9 pass on the target, and the base runbook's Phase 6 gate still passes. Rollback: as Phase 4.

Phase 6: finalize — 1. Wait BURN_IN. Watch for failed signs in the OpenBao audit log, certificate rejections in target sshd logs, and clock offsets. 2. Per target: change the two address-matched blocks to AuthorizedKeysFile none, delete the two key files, sshd -t, reload, rerun V-9. 3. Remove the old client keys from both Warpgate instances only after every target is final. 4. Restrict Warpgate users mcp-dev and mcp-admin to the source range of their MCP pods. 5. Set up rotation of the two MCP keys at the agreed interval: new pair, update the Warpgate credential, update the Bitwarden item, restart the MCP pod. Reuse the existing Secret name so the MCPServer does not change. Gate: V-10 to V-12 pass, then V-14. Rollback after step 2 needs the root session: restore the key file and the AuthorizedKeysFile line.

## 8. Deliverable files

Write these into the GitOps repository in the layout its existing applications use. Files 1 to 6 are complete. The OpenBao chart values and the Cedar policy are not given in full because their field names are unconfirmed; they are specified by requirement and marked.

House conventions: Secrets reach the cluster only from Bitwarden through External Secrets Operator. Nothing secret goes in Git, Helm values files or ConfigMaps. Reference Bitwarden items by UUID held in Helm values under bitwardenIds, never inline. Keep conversionStrategy, decodingStrategy and metadataPolicy on every remoteRef, with the comment. Store bitwarden-login serves username and password; store bitwarden-fields serves custom fields. One ExternalSecret may use both through per-entry sourceRef.storeRef. target.template with engineVersion: v2, keys referenced as {{ .secretKey }}, not the escaped-backtick form. refreshInterval: 1h. In templates use $.Values, not .Values. Guard resources that cannot exist on a first pass with the initialInstall flag. ArgoCD renders charts; never run helm install. Where the cluster mutates an applied object, or ESO owns a Secret, add ignoreDifferences with jqPathExpressions; do not edit the manifest to match. Containers run non-root as uid 1000, all capabilities dropped, read-only root filesystem, emptyDir at /tmp. Secret volumes and sensitive scratch space are memory-backed. Pin images by digest. Reuse existing object names so downstream objects do not change.

File 1: OpenBao unseal key ExternalSecret — {{- if and (not $.Values.initialInstall) (index $.Values "bitwardenIds" "openbao-unseal-key") }} apiVersion: external-secrets.io/v1 kind: ExternalSecret metadata: name: openbao-unseal namespace: openbao spec: refreshInterval: 1h target: name: openbao-unseal template: engineVersion: v2 data: unseal.key: "{{ .unsealKey }}" data: - secretKey: unsealKey sourceRef: storeRef: name: bitwarden-fields kind: SecretStore (use the kind the repository's other ExternalSecrets use) remoteRef: key: '{{ index $.Values "bitwardenIds" "openbao-unseal-key" }}' property: unseal_key (with the conversionStrategy: Default / decodingStrategy: None / metadataPolicy: None boilerplate) {{- end }}

File 2: token proxy client credentials ExternalSecret — use only if the token proxy runs in the cluster; repeat for openchamber-admin. Same shape against bitwarden-login with properties username (clientId) and password (clientSecret), target template data client_id/client_secret.

File 3: openbao-ssh-setup.sh — run once from a trusted shell; prints no secrets and writes the two CA public keys to the working directory. (Full script in the owner's message — bao secrets enable ssh per mount, generate_signing_key ed25519, roles with key_type ca / allowed_users / ttl 5m / max_ttl 5m / not_before_duration 30s, policies on <mount>/sign/<user>, auth/kubernetes roles bound to the per-path Warpgate SA and namespace with token_ttl 15m, audit file stdout.)

File 4: OpenBao NetworkPolicy — podSelector {}, Ingress+Egress; ingress from warpgate-dev + warpgate-admin namespaces on 8200; egress DNS 53 and one ipBlock per k3s server node on 6443 ([NEEDS VERIFICATION] address and port after DNAT).

File 5: target sshd drop-in, final state — /etc/ssh/sshd_config.d/90-agents.conf; /etc/ssh/principals/agent-dev contains agent-dev, agent-admin contains agent-admin. Match blocks: TrustedUserCAKeys /etc/ssh/ca/ssh-dev.pub (and ssh-admin.pub), AuthorizedPrincipalsFile /etc/ssh/principals/%u, AuthorizedKeysFile none (migration state: /etc/ssh/authorized_keys/%u), AuthenticationMethods publickey, ForceCommand /usr/local/sbin/approve-exec, PermitTTY no, DisableForwarding yes, PermitOpen none, PermitListen none, PermitTunnel no, PermitUserRC no, MaxSessions 1; final catch-all Match User agent-dev,agent-admin with AuthorizedKeysFile none, PasswordAuthentication no, KbdInteractiveAuthentication no, ForceCommand /bin/false.

File 6: ToolHive and client configuration — MCPOIDCConfig name keycloak, namespace mcp-dev (repeat mcp-admin), type inline, inline.issuer https://<KEYCLOAK_URL host>/realms/<KEYCLOAK_REALM>; in each existing MCPServer set spec.oidcConfigRef to name: keycloak with audience ssh-dev or ssh-admin; change nothing else. opencode.json MCP block: {"mcp": {"ssh-dev": {"type": "remote", "url": "http://127.0.0.1:8611/mcp", "oauth": false, "enabled": true}, "ssh-admin": {"type": "remote", "url": "http://127.0.0.1:8612/mcp", "oauth": false, "enabled": true}}} — keep the permission block from the base runbook.

Specified by requirement: OpenBao chart values [NEEDS VERIFICATION] (one replica; Raft; listener TLS from cert-manager Secret; openbao-unseal mounted read-only; static seal stanza; token-review binding; pod security per conventions — take every field name from helm show values and the seal docs). Cedar policy [NEEDS VERIFICATION] (default deny; permit tool listing and run_command/list_targets when principal.claim_roles contains the path's role — take kind/action/resource names from the ToolHive authorization guide).

Apply order: 1. Keycloak objects (Phase 1), then Bitwarden items, then bitwardenIds values. 2. File 6 and the Cedar policy, then the token proxy with file 2, then opencode.json. 3. OpenBao application with file 1 and file 4; initialize; file 3. 4. Warpgate secret backends; pilot targets with file 5 in migration state. 5. Remaining targets; burn-in; file 5 in final state.

## 9. Validation and acceptance tests

Run in order, component first, end to end last. Record command, output and time for each. V-1 token claims (iss realm URL, aud includes the path's audience and not the other, roles includes the path's role, ttl 300) · V-2 401s for missing/wrong-audience tokens · V-3 through the proxy, approved command works across three token lifespans, no bearer token in env/opencode.json · V-4 OpenBao pod restart unseals with no manual step · V-5 two different ED25519 CA fingerprints · V-6 SA-scoped sign rights (dev signs ssh-dev/sign/agent-dev only; cross-path denied; valid_principals=root errors) · V-7 sshd -T shape on target (CA + principals + forcecommand; wrong address falls to /bin/false) · V-8 ED25519-CERT log line with key ID warpgate:mcp-dev:<session ID> matching Warpgate session list and OpenBao audit · V-9 no global TrustedUserCAKeys · V-10 no authorized_keys files after Phase 6 · V-11 disabling the auth role kills the dev path within seconds, admin unaffected · V-12 sealed OpenBao fails both paths, restart unseals · V-13 disabling the Keycloak client fails at the MCP endpoint after one lifespan · V-14 rerun base T-1..T-18, all pass.

## 10. Troubleshooting table

(in the owner's message; key rows: valid_principals mismatch, 403 sign path, Kubernetes auth denial, sealed 503, Warpgate backend/path errors, source-address rejection, host-key trust prompt hang, clock skew, principal mismatch, wrong egress, ForceCommand fallthrough, 77/78/79 from approve-exec, ToolHive 401 with token, Cedar roles claim, Keycloak unauthorized_client/invalid_client, ESO store/login errors, {{ .secretKey }} Helm consumption, ArgoCD drift boilerplate, OpenCode OAuth prompt, k3s single-node setting.)

## 11. Non-goals and guardrails

Non-goals: do not put Keycloak in the Warpgate-to-OpenBao path; do not replace the static key on the MCP-pod-to-Warpgate hop; do not issue host certificates or change host-key handling; do not provision target accounts from Keycloak (PAM, SSSD); do not change the approval service, ntfy, the wrapper, or the sudo rules; do not use OpenBao for anything except these two SSH mounts (application secrets stay in Bitwarden); do not make OpenBao highly available.

Guardrails: do not weaken or bypass approve-exec; do not let any agent-reachable identity approve, sign for the other path, or read the unseal key; do not write a secret to Git/values/ConfigMaps/logs/report (recovery keys and root token leave the cluster to the operator out of band — the one exception in direction); do not auto-accept host keys; do not add extensions or force-command to roles; do not remove static keys before burn-in ends; do not remove the ESO boilerplate lines or switch to .Values; do not run helm install or edit live objects by hand; do not guess ([ARTIFACT MISSING] / [NEEDS VERIFICATION], stop when a hard rule would break). Independent enforcement layers outermost first: Keycloak client → ToolHive audience+Cedar → NetworkPolicy → Warpgate → OpenBao → target sshd → approve-exec → Unix account.

## 12. Unverified items

(per-phase table in the owner's message: Bitwarden product/provider behind the existing stores; Keycloak setting names for the installed version; MCPOIDCConfig private-CA field placement + Cedar names; existing-proxy viability; OpenCode "oauth": false support; OpenBao static-seal stanza fields + key encoding; chart value names for volumes/TLS/token-review; {{ .secretKey }} rendering; sign path create vs update; API server address in the netpol; Warpgate admin-API secret backends; private-CA trust for Warpgate→OpenBao; sign-request fields + unrequested-critical-option rejection; Terraform/GitOps cert-auth support; per-user source restriction name; expected outputs/error strings; Warpgate advisory list.)

## 13. Reference links

(Warpgate certificates/identity/issues, OpenBao SSH engine + chart, ToolHive auth + MCPOIDCConfig, Keycloak admin guide, ESO templating, OpenCode MCP, OpenSSH man pages, practitioner write-up — as listed in the owner's message.)
