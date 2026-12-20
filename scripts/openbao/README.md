# OpenBao SSH CA setup (AD-252 addendum Phase 3, leg O-11)

`openbao-ssh-setup.sh` turns a freshly initialised OpenBao into exactly the
two-mount SSH CA the addendum describes — nothing more. This is the operator
companion to runbook leg **O-11**; the exact sequence, the V-4/V-5/V-6/V-11/
V-12 procedures and the snapshot-restore test live here.

**Run me in /tmp.** The script writes the two CA *public* keys
(`ssh-dev.pub`, `ssh-admin.pub`) into the working directory — never into
`scripts/` or Git (C19's target install consumes exactly these two files).

## Prerequisites

- `gpu-openbao` synced and the pod unsealed (static-seal auto-unseal — the
  C14 chart), with `openbao-unseal` (ESO) and `openbao-ca` (cert-manager)
  present.
- A machine with **kubectl + bash + python3** and nothing else. The script
  drives the OpenBao HTTP API from the host over `kubectl port-forward
  svc/openbao` — no `bao` binary, no shell inside the pod, no tools in the
  image (the image is alpine/busybox-based; nothing here execs into it).
- The root token from `bao operator init`, delivered **out of band** to the
  named recipient. It is read with `read -rs` — never argv, never a file,
  never printed.

## Phase 3 sequence (leg O-11)

1. **Initialise once** (the operator's act, not the script's): against the
   listener, `bao operator init`. Hand the recovery keys and the root token
   to the named recipient **out of band** — this is the one secret that
   originates in the cluster; it must not be written to Git, a Secret, or a
   report (addendum Phase 3 step 4).
2. **Run the setup** (idempotent — every write is preceded by a probe, so a
   re-run reports `already present` instead of duplicating a mount or
   silently overwriting a role; it refuses a sealed instance by name):

   ```bash
   cd /tmp
   scripts/openbao/openbao-ssh-setup.sh --i-am-the-operator
   # paste the root token when prompted (input hidden)
   ```

   It creates mounts `ssh-dev`/`ssh-admin` (ed25519 CAs, generated once and
   never regenerated — a new key would invalidate issued certificates),
   roles `agent-dev`/`agent-admin` (`key_type=ca`, `allow_user_key_ids=true`
   because Warpgate always sets the key ID, `allowed_users` one principal
   each, `ttl=5m`, `max_ttl=5m` because Warpgate asks for 5 minutes,
   `not_before_duration=30s` as clock-skew headroom for the Phase 0 <10 s
   clock rule — no extension field is ever written: hard rule 4), policies
   `dev-warpgate`/`admin-warpgate` (`create,update` on the own-path sign
   endpoint and nothing else — `update` because the Warpgate docs ask for
   it and the create-vs-update row is unverified) and `openbao-snapshot`
   (`sudo,read` on `sys/storage/raft/snapshot`, the path C14's CronJob
   actually hits), the Kubernetes auth method with `kubernetes_host =
   https://10.0.22.205:6443` (the address C14's NetworkPolicy admits), three
   auth roles bound one ServiceAccount + namespace each with `token_ttl=15m`
   (`gpu-warpgate-dev`/`warpgate-dev`, `gpu-warpgate-admin`/`warpgate-admin`,
   `openbao-snapshot`/`openbao` — the chart-derived names, verified against
   the `charts/warpgate` render 2026-12-18, A-Q8), and the file audit device
   on `/dev/stdout`.
3. **Validate** (below): V-4, V-5, V-6, V-11, V-12 and one snapshot restore.
4. **Revoke the root token last** (hard rule 5):

   ```bash
   scripts/openbao/openbao-ssh-setup.sh --i-am-the-operator --revoke-root
   ```

   `token revoke -self` is the last mutating call; the script prints the
   `lookup-self` refusal as the proof. (V-12's seal call and the CA reads
   need the root token, so revocation is the last step of the leg — the
   addendum's step order "setup, then revoke" is honoured with the
   validations in between.)

The reviewer credential needs no setup: `token_reviewer_jwt` and
`kubernetes_ca_cert` are both **omitted**, and OpenBao loads the server
pod's own ServiceAccount token and CA from the in-cluster mount
(OpenBao 2.7.x kubernetes auth docs, read 2026-12-18) — exactly the grant
C14's `rbac-token-review.yaml` renders (`tokenreviews create` +
`serviceaccounts get` on SA `openbao`). Verified, not guessed; no projected
token and no rotation note are needed.

The audit stream carries no raw credential: the login `jwt` field is
HMAC-SHA256 hashed before the log line (OpenBao audit docs + a live sample
log, read 2026-12-18 — `"jwt": "hmac-sha256:…"`), so the stdout device is
safe for the log pipeline.

## Validations this leg owns

All of these run against the unsealed instance **before** `--revoke-root`
(the seal call and the token-scoped reads need the root token). Each needs
a listener session; the cheapest shape is a second terminal:

```bash
kubectl --context gpu -n openbao port-forward svc/openbao 18200:8200
export OB=https://127.0.0.1:18200/v1
# CA pin for curl: kubectl --context gpu -n openbao get secret openbao-ca \
#   -o jsonpath='{.data.ca\.crt}' | base64 -d > /tmp/openbao-ca.crt
```

- **V-4 — restart unseals with no manual step.**
  `kubectl --context gpu -n openbao delete pod openbao-0`, wait for Ready,
  then `curl --cacert /tmp/openbao-ca.crt $OB/sys/seal-status` must answer
  `"sealed": false` with no unseal call made by anyone.
- **V-5 — two different ED25519 CA fingerprints.**
  `ssh-keygen -lf ssh-dev.pub` and `ssh-keygen -lf ssh-admin.pub` (written
  by the setup run) must print two different fingerprints.
- **V-6 — SA-scoped sign rights.** With tokens minted for the two Warpgate
  SAs (`kubectl --context gpu -n warpgate-dev create token gpu-warpgate-dev`,
  likewise `warpgate-admin`/`gpu-warpgate-admin`):
  - dev token signs `ssh-dev/sign/agent-dev` → 200 with a certificate whose
    principals are `agent-dev` only (`ssh-keygen -L` on it);
  - dev token on `ssh-admin/sign/agent-admin` → 403 (hard rule 2);
  - admin token on `ssh-dev/sign/agent-dev` → 403;
  - principal `root`: the role pins `allowed_users=agent-dev`, so a root
    principal can never be issued — `curl $OB/ssh-dev/roles/agent-dev`
    shows `allowed_users: ["agent-dev"]` and no `valid_principals` field;
    a sign request cannot widen it.
- **V-11 — disabling the dev auth role kills the dev path, admin unaffected.**
  `curl -X DELETE --cacert … -H "X-Vault-Token: $ROOT" $OB/auth/kubernetes/role/dev-warpgate`,
  then a dev-SA login (`$OB/auth/kubernetes/login`) fails at once while the
  admin-SA login still succeeds; re-run the setup script to restore the role.
- **V-12 — sealed fails both paths; restart unseals.**
  `curl -X POST --cacert … -H "X-Vault-Token: $ROOT" $OB/sys/seal` (sealed
  until the pod restarts), then both SA logins and both sign paths fail and
  no command runs; `kubectl --context gpu -n openbao delete pod openbao-0`
  → unsealed with no manual step (static seal), logins work again.

## Snapshot-restore test (Phase 3 step 7)

Save a fresh snapshot through the API (root token, before revocation):

```bash
curl -sf --cacert /tmp/openbao-ca.crt -H "X-Vault-Token: $ROOT_TOKEN" \
  $OB/sys/storage/raft/snapshot -o openbao.snap
```

Then restore it into a scratch instance carrying the **same** static-seal
key (the `openbao-unseal` Secret) and verify the object set came back:

```yaml
# scratch pod: same image digest as charts/openbao's pin, the unseal key
# mounted, static seal + raft on an emptyDir, listener off (8200 only)
apiVersion: v1
kind: Pod
metadata: {name: openbao-restore-scratch, namespace: openbao}
spec:
  restartPolicy: Never
  containers:
    - name: openbao
      image: quay.io/openbao/openbao:2.7.4@sha256:6e7c059d654591ae0bc342e9d86d7f8e8c63ecc3353d1b7ea9087da302969908
      command: ["/bin/sh", "-ec", "printf 'storage \"raft\" { path = \"/openbao/data\" }\nseal \"static\" { current_key_id = \"openbao-static-v1\" current_key = \"file:///openbao/secrets/unseal.key\" }\nlistener \"tcp\" { address = \"[::]:8200\" }\n' > /tmp/config.hcl && exec bao server -config=/tmp/config.hcl"]
      volumeMounts:
        - {name: unseal, mountPath: /openbao/secrets, readOnly: true}
        - {name: data, mountPath: /openbao/data}
        - {name: tmp, mountPath: /tmp}
  volumes:
    - name: unseal
      secret: {secretName: openbao-unseal}
    - name: data
      emptyDir: {}
    - name: tmp
      emptyDir: {}
```

```bash
kubectl --context gpu apply -f scratch-pod.yaml   # operator leg; never this repo's ArgoCD
kubectl --context gpu -n openbao wait --for=condition=Ready pod/openbao-restore-scratch
kubectl --context gpu -n openbao cp openbao.snap openbao-restore-scratch:/tmp/openbao.snap
kubectl --context gpu -n openbao exec openbao-restore-scratch -- \
  env BAO_ADDR=https://127.0.0.1:8200 BAO_SKIP_VERIFY=true BAO_TOKEN=<root> \
  bao operator raft snapshot restore /tmp/openbao.snap
kubectl --context gpu -n openbao exec openbao-restore-scratch -- \
  env BAO_ADDR=https://127.0.0.1:8200 BAO_SKIP_VERIFY=true BAO_TOKEN=<root> \
  bao read -field=default ssh-dev/roles/agent-dev   # the restored object set
kubectl --context gpu -n openbao delete pod openbao-restore-scratch
```

A restore proves the snapshot is usable; it never touches the live instance.

## The `--source-address` experiment (A-Q11 / D-G record)

The flag ships **off**: both paths egress one address (D-7), so a
`source-address` critical option cannot discriminate them and the sshd
`Match … Address` block already enforces the restriction. Phase 4 step 7 is
the experiment that decides whether Warpgate accepts an unrequested critical
option at all: run the setup with `--source-address 10.0.22.205/32`, open a
session — if it connects, keep the option on both roles; if Warpgate
rejects the certificate, drop the flag and record the rejection here. The
flag can only ever add a critical option, never an extension (hard rule 4).

**Outcome (fill at O-11):** _experiment not yet run_.

## Rollback

Delete the two mounts (`sys/mounts/ssh-dev`, `sys/mounts/ssh-admin`), the
three policies and the three auth roles — OpenBao then serves nothing, and
nothing depends on it until Phase 4 (addendum Phase 3 rollback). The CA
public keys already written to `/tmp` remain valid only while the mounts
exist; a rollback means re-running the setup and re-installing the new
publics on every target that had consumed them.