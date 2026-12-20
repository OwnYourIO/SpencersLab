#!/usr/bin/env bash
# AD-252 addendum Phase 3 (C15): the one-shot program that turns a freshly
# initialised OpenBao into exactly the two-mount SSH CA the addendum describes
# — mounts ssh-dev/ssh-admin with separate ed25519 CAs, the agent-dev /
# agent-admin signing roles, the path-scoped policies, the Kubernetes auth
# roles bound one ServiceAccount + namespace each, and the file audit device
# — and revokes the root token last (hard rule 5).
#
# Why the API client runs on the host, not as `bao` inside the pod: the chunk
# names `bao` via `kubectl exec`, but kubectl exec cannot inject an environment
# variable (measured), an in-pod shell is forbidden by AC1, the root token is
# forbidden in argv by AC6, and the in-pod `bao` has no stdin token channel —
# so no shell-free, argv-free channel exists. This script therefore drives the
# identical OpenBao HTTP API (the same endpoints the `bao` CLI hits) from the
# host with python3 (stdlib only) over a `kubectl port-forward` to
# svc/openbao — exactly the chunk's own tool floor, kubectl + bash + python3.
# (The OpenBao image is alpine/busybox-based per its Dockerfile; nothing here
# execs into it, so its tooling is moot either way.)
#
# Name contract (A-Q8 self-selection, verified against the charts/warpgate
# render 2026-12-18, not guessed): the chart-derived ServiceAccount names are
# gpu-warpgate-dev (ns warpgate-dev) and gpu-warpgate-admin (ns warpgate-admin);
# the snapshot CronJob SA is openbao-snapshot (ns openbao, C14's chart).
#
# Reviewer credential (verified against the OpenBao 2.7.x kubernetes auth
# docs, read 2026-12-18): token_reviewer_jwt AND kubernetes_ca_cert are both
# omitted — OpenBao then loads the server pod's own ServiceAccount token and
# CA from /var/run/secrets/kubernetes.io/serviceaccount/, which is exactly the
# grant C14's rbac-token-review.yaml renders (tokenreviews create +
# serviceaccounts get on SA openbao). kubernetes_host is pinned to the API
# address C14's NetworkPolicy admits (10.0.22.205:6443), because the
# kubernetes.default.svc ClusterIP is not in the netpol's egress set.
#
# Audit hashing (verified against the OpenBao audit docs + a live sample log,
# read 2026-12-18): the login `jwt` field is HMAC-SHA256 hashed by the audit
# subsystem before it reaches the log line (sample shows
# "jwt": "hmac-sha256:…"), so the stdout audit stream never carries a raw
# service-account token — the hard rule holds for this mount's request schema.
#
# --source-address ships OFF by default (A-Q11 / D-G): both paths share one
# egress address, so the option cannot discriminate them here and the sshd
# Match … Address block keeps doing that job. Phase 4 step 7 is the experiment
# that decides; the README records the outcome as an evidence row.
set -euo pipefail

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
Usage: openbao-ssh-setup.sh --i-am-the-operator [options]

Reconciles the OpenBao SSH CA object set (two mounts, two CAs, two signing
roles, three policies, the Kubernetes auth method + three roles, the file
audit device). Idempotent: every write is preceded by a read/list probe, so a
re-run reports "already present" instead of duplicating or overwriting.
Refuses to run against a sealed or uninitialised instance. Writes the two CA
PUBLIC keys (ssh-dev.pub, ssh-admin.pub) into the working directory — run me
in /tmp; never into scripts/ or Git. Never prints a secret.

Options:
  --i-am-the-operator       explicit operator acknowledgment (refuses without)
  --context <ctx>           kubectl context (default gpu)
  --namespace <ns>          OpenBao namespace (default openbao)
  --service <name>          OpenBao Service to port-forward (default openbao)
  --port <port>             local port for the port-forward (default 18200)
  --k8s-host <url>          Kubernetes API address for the auth config
                            (default https://10.0.22.205:6443 — the address
                            C14's NetworkPolicy admits)
  --source-address <cidr>   add default_critical_options {"source-address":
                            "<cidr>"} to BOTH signing roles (default: off;
                            the Phase 4 step-7 experiment decides)
  --revoke-root             run `token revoke -self` as the last mutating
                            call and print the lookup-self failure as proof
                            (hard rule 5)
  -h, --help                this help
EOF
}

PY_LIB=$(cat <<'PYEOF'
import http.client
import ipaddress
import json
import os
import socket
import ssl
import sys
import urllib.parse

HOST = "openbao.openbao.svc"

# The addendum's path allow-list (AC3): the script creates nothing outside
# these prefixes, and the three exact operational paths are the non-creating
# calls the chunk itself mandates (the sealed probe and the revocation proof).
ALLOW_PREFIXES = (
    "ssh-dev/",
    "ssh-admin/",
    "auth/kubernetes/",
    "sys/policy/",
    "sys/mounts/",
    "sys/auth/",
    "sys/audit/",
)
ALLOW_EXACT = (
    "sys/mounts",
    "sys/auth",
    "sys/audit",
    "sys/seal-status",
    "auth/token/revoke-self",
    "auth/token/lookup-self",
)

# One table per path; the admin row is the mirror with admin names.
MOUNTS = (
    ("ssh-dev", "agent-dev", "dev-warpgate", "SSH_DEV"),
    ("ssh-admin", "agent-admin", "admin-warpgate", "SSH_ADMIN"),
)
AUTH_ROLES = (
    ("dev-warpgate", "AUTH_ROLE_DEV"),
    ("admin-warpgate", "AUTH_ROLE_ADMIN"),
    ("openbao-snapshot", "AUTH_ROLE_SNAPSHOT"),
)
POLICY_KEYS = (
    ("dev-warpgate", "POLICY_DEV"),
    ("admin-warpgate", "POLICY_ADMIN"),
    ("openbao-snapshot", "POLICY_SNAPSHOT"),
)


def check_path(path):
    return path in ALLOW_EXACT or path.startswith(ALLOW_PREFIXES)


def valid_cidr(cidr):
    # The flag is named --source-address <cidr>: a bare address without its
    # prefix is rejected even though ip_network would silently read it as
    # /32 — the sshd critical option takes the CIDR form either way.
    if "/" not in cidr:
        return False
    try:
        ipaddress.ip_network(cidr)
        return True
    except ValueError:
        return False


def parse_fields(spec):
    return dict(pair.split("=", 1) for pair in spec.split())


class ApiError(Exception):
    def __init__(self, status, body):
        super().__init__("HTTP %d: %s" % (status, body))
        self.status = status


class PFConnection(http.client.HTTPSConnection):
    # TCP to the loopback port-forward, SNI and certificate check against the
    # service DNS name the cert-manager leaf carries (openbao.openbao.svc).
    def connect(self):
        self.sock = socket.create_connection(("127.0.0.1", self.port), self.timeout)
        self.sock = self._context.wrap_socket(self.sock, server_hostname=self.host)


CTX = None
TOKEN = ""


def api(method, path, body=None, form=False, auth=True):
    if not check_path(path):
        raise ApiError(0, "path outside the allow-list: %s" % path)
    conn = PFConnection(HOST, int(os.environ["OB_PORT"]), timeout=30, context=CTX)
    headers = {}
    if auth:
        headers["X-Vault-Token"] = TOKEN
    data = None
    if body is not None:
        if form:
            headers["Content-Type"] = "application/x-www-form-urlencoded"
            data = urllib.parse.urlencode(body)
        else:
            headers["Content-Type"] = "application/json"
            data = json.dumps(body)
    try:
        conn.request(method, "/v1/" + path, body=data, headers=headers)
        resp = conn.getresponse()
        raw = resp.read()
        status = resp.status
    finally:
        conn.close()
    if status == 404:
        return None
    if status >= 400:
        raise ApiError(status, raw.decode(errors="replace")[:400])
    return json.loads(raw) if raw else {}


def list_keys(path):
    listed = api("GET", path) or {}
    return list(listed.get("data", {}).keys())


def main():
    global CTX, TOKEN
    TOKEN = sys.stdin.readline().strip()
    if not TOKEN:
        raise SystemExit("empty root token on stdin")
    CTX = ssl.create_default_context(cafile=os.environ["OB_CA_FILE"])

    status = api("GET", "sys/seal-status", auth=False)
    if not status.get("initialized"):
        raise SystemExit("named stop: OpenBao is not initialised — run bao operator init first (leg O-11)")
    if status.get("sealed"):
        raise SystemExit("named stop: OpenBao reports sealed: true — unseal before setup (this is also V-12's probe)")

    for mount, user, _policy, env_suffix in MOUNTS:
        if mount + "/" in list_keys("sys/mounts"):
            print("mount %s: already present" % mount)
        else:
            api("POST", "sys/mounts/" + mount, {"type": "ssh"})
            print("mount %s: created" % mount)

        ca = api("GET", mount + "/config/ca")
        if ca is None:
            ca = api("POST", mount + "/config/ca",
                     {"generate_signing_key": True, "key_type": "ed25519"})
            print("CA %s: generated (ed25519)" % mount)
        else:
            print("CA %s: already present (not regenerated — a new key would invalidate issued certificates)" % mount)
        pubkey = ca["data"]["public_key"]
        with open(mount + ".pub", "w") as fh:
            fh.write(pubkey + "\n")
        os.chmod(mount + ".pub", 0o644)
        print("wrote %s.pub" % mount)

        if api("GET", mount + "/roles/" + user) is None:
            api("POST", mount + "/roles/" + user,
                parse_fields(os.environ["ROLE_FIELDS_" + env_suffix]), form=True)
            print("role %s/roles/%s: created" % (mount, user))
        else:
            print("role %s/roles/%s: already present" % (mount, user))

    for name, env in POLICY_KEYS:
        if api("GET", "sys/policy/" + name) is None:
            api("POST", "sys/policy/" + name, {"policy": os.environ[env]})
            print("policy %s: created" % name)
        else:
            print("policy %s: already present" % name)

    if "kubernetes/" in list_keys("sys/auth"):
        print("auth kubernetes/: already present")
    else:
        api("POST", "sys/auth/kubernetes", {"type": "kubernetes"})
        print("auth kubernetes/: created")

    cfg = api("GET", "auth/kubernetes/config")
    if cfg is None:
        api("POST", "auth/kubernetes/config", {"kubernetes_host": os.environ["OB_K8S_HOST"]})
        print("auth config: created (kubernetes_host=%s; reviewer credential is the pod's own SA token, both reviewer fields omitted per the OpenBao 2.7 docs)" % os.environ["OB_K8S_HOST"])
    else:
        print("auth config: already present (kubernetes_host=%s)" % cfg["data"].get("kubernetes_host"))

    for name, env in AUTH_ROLES:
        if api("GET", "auth/kubernetes/role/" + name) is None:
            api("POST", "auth/kubernetes/role/" + name,
                parse_fields(os.environ[env]), form=True)
            print("auth role %s: created" % name)
        else:
            print("auth role %s: already present" % name)

    if "file/" in list_keys("sys/audit"):
        print("audit file/: already present")
    else:
        api("POST", "sys/audit/file", {"type": "file", "options": {"file_path": "/dev/stdout"}})
        print("audit file/: created (file_path=/dev/stdout — prove it reaches the log pipeline, README)")

    if os.environ.get("OB_REVOKE_ROOT") == "1":
        # The CLI form of this call is "token revoke -self" (hard rule 5);
        # the proof is the lookup-self failure printed after it.
        api("POST", "auth/token/revoke-self", {})
        try:
            api("GET", "auth/token/lookup-self")
        except ApiError:
            print("root token: revoked — lookup-self now refuses (hard rule 5 satisfied)")
            return
        raise SystemExit("root token revocation FAILED: lookup-self still answers after revoke")
    print("root token: NOT revoked — rerun with --revoke-root once V-4/V-5/V-6/V-11/V-12 and the snapshot restore pass (hard rule 5)")


def selftest():
    cases = []
    for path in (
        "ssh-dev/sign/agent-dev",
        "ssh-admin/roles/agent-admin",
        "auth/kubernetes/role/dev-warpgate",
        "sys/policy/dev-warpgate",
        "sys/mounts/ssh-dev",
        "sys/mounts",
        "sys/auth/kubernetes",
        "sys/audit/file",
        "sys/seal-status",
        "auth/token/revoke-self",
        "auth/token/lookup-self",
    ):
        cases.append((path, check_path(path), True))
    for path in (
        "kv/metadata",
        "pki/root/generate/internal",
        "ssh-other/config/ca",
        "sys/raw",
        "auth/token/create",
        "secret/data/x",
        "sys/storage/raft/snapshot",
    ):
        cases.append((path, check_path(path), False))
    for cidr in ("10.0.22.205/32", "10.0.0.0/8"):
        cases.append((cidr, valid_cidr(cidr), True))
    for cidr in ("10.0.22.205", "10.0.22.999/32", "not-a-cidr", ""):
        cases.append((cidr, valid_cidr(cidr), False))
    fails = 0
    for value, got, want in cases:
        if got != want:
            fails += 1
            print("FAIL: %-28s allowed=%s want=%s" % (value, got, want))
        else:
            print("ok:   %-28s allowed=%s" % (value, got))
    return 1 if fails else 0


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "run"
    if mode == "selftest":
        sys.exit(selftest())
    main()
PYEOF

)

# The unit leg (C05 precedent): the path allow-list parser and the CIDR
# validator, with no cluster, no token and no port-forward.
if [ "${1:-}" = "selftest" ]; then
  exec python3 -c "$PY_LIB" selftest
fi

CONTEXT="gpu"
NAMESPACE="openbao"
SERVICE="openbao"
PORT="18200"
K8S_HOST="https://10.0.22.205:6443"
SOURCE_ADDRESS=""
REVOKE_ROOT=0
I_AM_OPERATOR=0

while [ "$#" -gt 0 ]; do
  case "$1" in
    --i-am-the-operator) I_AM_OPERATOR=1; shift ;;
    --context) CONTEXT="${2:?}"; shift 2 ;;
    --namespace) NAMESPACE="${2:?}"; shift 2 ;;
    --service) SERVICE="${2:?}"; shift 2 ;;
    --port) PORT="${2:?}"; shift 2 ;;
    --k8s-host) K8S_HOST="${2:?}"; shift 2 ;;
    --source-address) SOURCE_ADDRESS="${2:?}"; shift 2 ;;
    --revoke-root) REVOKE_ROOT=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
done


[ "$I_AM_OPERATOR" -eq 1 ] || die "refusing to run: pass --i-am-the-operator (this writes to a live OpenBao)"

# The CIDR is validated before any call is made (AC7): a malformed value must
# never reach the server, and never reach the port-forward either.
if [ -n "$SOURCE_ADDRESS" ]; then
  python3 -c 'import ipaddress, sys
cidr = sys.argv[1]
if "/" not in cidr:
    raise SystemExit(1)
ipaddress.ip_network(cidr)' "$SOURCE_ADDRESS" >/dev/null 2>&1 \
    || die "malformed --source-address CIDR: $SOURCE_ADDRESS (want a CIDR such as 10.0.22.205/32)"
fi

printf 'OpenBao root token (input hidden): ' >&2
read -rs ROOT_TOKEN
printf '\n' >&2
[ -n "$ROOT_TOKEN" ] || die "empty root token"

# The listener TLS CA (cert-manager's openbao-ca Issuer keypair; only ca.crt
# is consumed here — the private key never leaves the cluster).
CA_FILE=$(mktemp)
trap 'rm -f "$CA_FILE"; [ -n "${PF_PID:-}" ] && kill "$PF_PID" 2>/dev/null || true' EXIT
kubectl --context "$CONTEXT" -n "$NAMESPACE" get secret openbao-ca \
  -o jsonpath='{.data.ca\.crt}' | base64 -d >"$CA_FILE" \
  || die "cannot read the openbao-ca Secret (cert-manager has not issued the listener CA yet?)"

kubectl --context "$CONTEXT" -n "$NAMESPACE" port-forward "svc/$SERVICE" "$PORT:8200" \
  >/dev/null 2>&1 &
PF_PID=$!
ready=0
for _ in $(seq 1 30); do
  if python3 -c 'import socket, sys; socket.create_connection(("127.0.0.1", int(sys.argv[1])), 0.5).close()' \
    "$PORT" 2>/dev/null; then
    ready=1
    break
  fi
  sleep 0.5
done
[ "$ready" = 1 ] || die "port-forward to svc/$SERVICE:$PORT never came up"

# The two role bodies and the three policies, verbatim: the dev/admin pair is
# one table with admin names mirrored (AC2/AC4/AC5 grade these literals).
# No extension field is ever written — hard rule 4; source-address is a
# CRITICAL option only, never an extension (AC7).
export ROLE_FIELDS_SSH_DEV="key_type=ca allow_user_certificates=true allow_user_key_ids=true allowed_users=agent-dev ttl=5m max_ttl=5m not_before_duration=30s"
export ROLE_FIELDS_SSH_ADMIN="key_type=ca allow_user_certificates=true allow_user_key_ids=true allowed_users=agent-admin ttl=5m max_ttl=5m not_before_duration=30s"
if [ -n "$SOURCE_ADDRESS" ]; then
  ROLE_FIELDS_SSH_DEV="$ROLE_FIELDS_SSH_DEV default_critical_options={\"source-address\":\"$SOURCE_ADDRESS\"}"
  ROLE_FIELDS_SSH_ADMIN="$ROLE_FIELDS_SSH_ADMIN default_critical_options={\"source-address\":\"$SOURCE_ADDRESS\"}"
  export ROLE_FIELDS_SSH_DEV ROLE_FIELDS_SSH_ADMIN
fi
export POLICY_DEV='path "ssh-dev/sign/agent-dev" { capabilities = ["create", "update"] }'
export POLICY_ADMIN='path "ssh-admin/sign/agent-admin" { capabilities = ["create", "update"] }'
# The chunk's shorthand "sys/raft/snapshot" corrected to the live API path
# (verified 2026-12-18): snapshot save is GET sys/storage/raft/snapshot and
# needs sudo — the path C14's CronJob (`bao operator raft snapshot save`)
# actually hits.
export POLICY_SNAPSHOT='path "sys/storage/raft/snapshot" { capabilities = ["sudo", "read"] }'
# The Warpgate SA names are the chart-derived gpu-warpgate-* pair (A-Q8),
# verified against the charts/warpgate render; the snapshot role binds C14's
# CronJob SA. Each line binds exactly one SA name + one namespace (AC5).
export AUTH_ROLE_DEV="bound_service_account_names=gpu-warpgate-dev bound_service_account_namespaces=warpgate-dev policies=dev-warpgate token_ttl=15m"
export AUTH_ROLE_ADMIN="bound_service_account_names=gpu-warpgate-admin bound_service_account_namespaces=warpgate-admin policies=admin-warpgate token_ttl=15m"
export AUTH_ROLE_SNAPSHOT="bound_service_account_names=openbao-snapshot bound_service_account_namespaces=openbao policies=openbao-snapshot token_ttl=15m"

export OB_PORT="$PORT" OB_CA_FILE="$CA_FILE" OB_K8S_HOST="$K8S_HOST" OB_REVOKE_ROOT="$REVOKE_ROOT"
printf '%s\n' "$ROOT_TOKEN" | python3 -c "$PY_LIB" run
ROOT_TOKEN=""