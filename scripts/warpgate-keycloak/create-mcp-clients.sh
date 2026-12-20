#!/usr/bin/env bash
# AD-252 addendum Phase 1 (C13): the Keycloak objects the two MCP endpoints
# authenticate against — two realm roles, two client scopes with their
# audience + realm-role mappers, two confidential service-account clients with
# a 5-minute access-token lifespan, the default-scope assignments and the
# service-account role grants.
#
# Why a script and not GitOps: this repo manages no Keycloak realm (no
# operator, no Realm CR — charts/keycloakx ships the product), so the objects
# ship as a reviewable, operator-run idempotent artifact (DECISIONS D-H,
# A-Q3 self-selection). Every object is get-then-create-or-update, so a second
# run creates nothing and changes nothing; rollback is "delete the two
# clients, two scopes and two roles" (README.md).
#
# Secret hygiene: the Keycloak admin password and (in --verify) the client
# secret reach this script only through `read -rs` / stdin, and are handed to
# kcadm through the pod's own stdin — never this host's argv, never a repo
# file, never echoed. kcadm output is never piped through awk/grep inside the
# pod (the runtime image lacks them); all parsing happens here with python3
# (stdlib only).
#
# Version note: the clients/<id>/service-account-user endpoint used below is
# REMOVED in Keycloak 27.0 (the client representation gains serviceAccountUserId);
# the pin is 26.8.3, so the endpoint is correct here — a version bump moves
# the lookup to the client representation.
set -euo pipefail

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
Usage: create-mcp-clients.sh --realm <name> --i-am-the-operator [options]
       create-mcp-clients.sh --verify <openchamber-dev|openchamber-admin> [options]

Reconciles the Phase 1 Keycloak object set in the target realm, then prints
the two client ids and the secret-retrieval commands for the Bitwarden
handoff. Never prints a secret.

Required:
  --realm <name>            target realm (SpencersLab for this deployment)
  --i-am-the-operator       explicit operator acknowledgment (refuses without)

Options:
  --verify <client-id>      verify leg instead: fetch a client-credentials
                            token for <client-id> (secret read from stdin),
                            print only iss / aud / roles / lifetime and exit
                            non-zero when V-1 fails
  --issuer <url>            Keycloak public URL (default https://login.spencerslab.com)
  --token-lifespan <secs>   per-client access-token lifespan (default 300)
  --kube-context <ctx>      kubectl context of the Keycloak pod (default infra)
  --namespace <ns>          namespace of the Keycloak pod (default default)
  --pod <name>              Keycloak pod (default: auto-detect infra-keycloakx*)
  --container <name>        container within the pod (default keycloakx)
  --kc-url <url>            kcadm --server inside the pod (default http://localhost:8080)
  --admin-realm <name>      realm the admin credentials belong to (default master)
  --admin-user <name>       Keycloak admin username (prompted when unset)
  -h, --help                this help
EOF
}

REALM=""
I_AM_OPERATOR=0
VERIFY_CLIENT=""
ISSUER="https://login.spencerslab.com"
TOKEN_LIFESPAN=300
KUBE_CONTEXT="infra"
KEYCLOAK_NAMESPACE="default"
KEYCLOAK_POD=""
KEYCLOAK_CONTAINER="keycloakx"
KC_SERVER="http://localhost:8080"
KC_ADMIN_REALM="master"
KC_ADMIN_USER=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --realm) REALM="${2:?}"; shift 2 ;;
    --i-am-the-operator) I_AM_OPERATOR=1; shift ;;
    --verify) VERIFY_CLIENT="${2:?}"; shift 2 ;;
    --issuer) ISSUER="${2:?}"; shift 2 ;;
    --token-lifespan) TOKEN_LIFESPAN="${2:?}"; shift 2 ;;
    --kube-context) KUBE_CONTEXT="${2:?}"; shift 2 ;;
    --namespace) KEYCLOAK_NAMESPACE="${2:?}"; shift 2 ;;
    --pod) KEYCLOAK_POD="${2:?}"; shift 2 ;;
    --container) KEYCLOAK_CONTAINER="${2:?}"; shift 2 ;;
    --kc-url) KC_SERVER="${2:?}"; shift 2 ;;
    --admin-realm) KC_ADMIN_REALM="${2:?}"; shift 2 ;;
    --admin-user) KC_ADMIN_USER="${2:?}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
done

[ -n "$REALM" ] || { usage >&2; die "--realm is required"; }
case "$TOKEN_LIFESPAN" in (*[!0-9]*|'') die "--token-lifespan must be whole seconds";; esac

# The two paths are one table: client, scope, audience, role. Anything else
# in the realm is out of this script's object set (AC4).
PATH_CLIENT_DEV="openchamber-dev"
PATH_CLIENT_ADMIN="openchamber-admin"
PATH_SCOPE_DEV="aud-ssh-dev"
PATH_SCOPE_ADMIN="aud-ssh-admin"
PATH_AUD_DEV="ssh-dev"
PATH_AUD_ADMIN="ssh-admin"
PATH_ROLE_DEV="mcp-dev"
PATH_ROLE_ADMIN="mcp-admin"

# ---------------------------------------------------------------------------
# --verify: the V-1 leg. Read-only and gate-free (the operator gate guards
# the reconcile below, not this). Pure host-side HTTPS; no pod, no kcadm. The
# client secret arrives on stdin only, and the output is exactly the four
# claim facts V-1 asks for — never the token, never the secret.
# ---------------------------------------------------------------------------
if [ -n "$VERIFY_CLIENT" ]; then
  case "$VERIFY_CLIENT" in
    "$PATH_CLIENT_DEV")    V_AUD="$PATH_AUD_DEV";    V_ROLE="$PATH_ROLE_DEV";    V_PEER_AUD="$PATH_AUD_ADMIN";    V_PEER_ROLE="$PATH_ROLE_ADMIN" ;;
    "$PATH_CLIENT_ADMIN")  V_AUD="$PATH_AUD_ADMIN";  V_ROLE="$PATH_ROLE_ADMIN";  V_PEER_AUD="$PATH_AUD_DEV";    V_PEER_ROLE="$PATH_ROLE_DEV" ;;
    *) die "--verify takes $PATH_CLIENT_DEV or $PATH_CLIENT_ADMIN, got: $VERIFY_CLIENT" ;;
  esac
  printf 'client secret for %s (input hidden): ' "$VERIFY_CLIENT" >&2
  read -rs CLIENT_SECRET
  printf '\n' >&2
  [ -n "$CLIENT_SECRET" ] || die "empty client secret on stdin"

  VERIFY_PY='
import base64, json, sys, urllib.error, urllib.parse, urllib.request
token_url, client_id, expected_iss, aud, role, peer_aud, peer_role, lifespan = sys.argv[1:9]
secret = sys.stdin.read().strip()
data = urllib.parse.urlencode({
    "grant_type": "client_credentials",
    "client_id": client_id,
    "client_secret": secret,
}).encode()
try:
    with urllib.request.urlopen(token_url, data=data, timeout=30) as resp:
        body = json.load(resp)
except urllib.error.HTTPError as exc:
    body = json.loads(exc.read() or b"{}")
    print("token endpoint refused the grant: %s" % body.get("error", "HTTP %s" % exc.code))
    sys.exit(1)
except Exception as exc:
    print("token endpoint unreachable: %s" % exc)
    sys.exit(1)
token = body.get("access_token")
if not token:
    print("no access_token in the token-endpoint response")
    sys.exit(1)
payload = token.split(".")[1]
payload += "=" * (-len(payload) % 4)
claims = json.loads(base64.urlsafe_b64decode(payload))

def as_list(value):
    if value is None:
        return []
    return value if isinstance(value, list) else [value]

auds = as_list(claims.get("aud"))
roles = as_list(claims.get("roles"))
lifetime = claims.get("exp", 0) - claims.get("iat", 0)
fails = []
if claims.get("iss") != expected_iss:
    fails.append("iss %r != %r" % (claims.get("iss"), expected_iss))
if aud not in auds:
    fails.append("aud lacks %r" % aud)
if peer_aud in auds:
    fails.append("aud carries the peer audience %r" % peer_aud)
if role not in roles:
    fails.append("roles lacks %r" % role)
if lifetime != int(lifespan):
    fails.append("lifetime %s != %s (exp - iat)" % (lifetime, lifespan))
print("iss=%s" % claims.get("iss"))
print("aud=%s" % json.dumps(auds))
print("roles=%s" % json.dumps(roles))
print("lifetime=%s" % lifetime)
if fails:
    print("V-1 FAIL: " + "; ".join(fails))
    sys.exit(1)
'
  VERIFY_RC=0
  printf '%s\n' "$CLIENT_SECRET" | python3 -c "$VERIFY_PY" \
    "${ISSUER}/realms/${REALM}/protocol/openid-connect/token" \
    "$VERIFY_CLIENT" "${ISSUER}/realms/${REALM}" \
    "$V_AUD" "$V_ROLE" "$V_PEER_AUD" "$V_PEER_ROLE" "$TOKEN_LIFESPAN" || VERIFY_RC=$?
  # Verify ends here: it never falls through into the realm reconcile.
  exit "$VERIFY_RC"
fi

# ---------------------------------------------------------------------------
# Reconcile mode. Credentials: username by prompt, password hidden; both are
# piped into each kcadm invocation through the pod's stdin, so the password
# never appears in this host's process list. The operator gate belongs here,
# not at the top: --verify is read-only and must run without it.
# ---------------------------------------------------------------------------
[ "$I_AM_OPERATOR" -eq 1 ] || die "refusing to run: pass --i-am-the-operator (this writes to a live Keycloak realm)"
[ -n "$KC_ADMIN_USER" ] || { printf 'Keycloak admin user: ' >&2; read -r KC_ADMIN_USER; }
[ -n "$KC_ADMIN_USER" ] || die "admin user is required"
printf 'Keycloak admin password (input hidden): ' >&2
read -rs KC_ADMIN_PASSWORD
printf '\n' >&2
[ -n "$KC_ADMIN_PASSWORD" ] || die "empty admin password"

if [ -z "$KEYCLOAK_POD" ]; then
  KEYCLOAK_POD=$(kubectl --context "$KUBE_CONTEXT" -n "$KEYCLOAK_NAMESPACE" get pods -o name 2>/dev/null \
    | sed -n 's|^pod/||p' | grep '^infra-keycloakx' | head -n 1 || true)
fi
[ -n "$KEYCLOAK_POD" ] || die "no Keycloak pod found in ${KUBE_CONTEXT}/${KEYCLOAK_NAMESPACE} — pass --pod"

# kcadm runs inside the pod; the password line arrives on the exec stdin and
# is consumed by `read -rs` before kcadm starts, so it never rides argv on
# this host. --no-config authenticates every call, leaving no token file in
# the container.
kcadm() {
  printf '%s\n' "$KC_ADMIN_PASSWORD" |
    kubectl --context "$KUBE_CONTEXT" -n "$KEYCLOAK_NAMESPACE" exec -i "$KEYCLOAK_POD" -c "$KEYCLOAK_CONTAINER" -- \
      sh -c "read -rs KC_PW; exec /opt/keycloak/bin/kcadm.sh \"\$@\" --no-config --server '$KC_SERVER' --realm '$KC_ADMIN_REALM' --user '$KC_ADMIN_USER' --password \"\$KC_PW\"" _ "$@"
}

# python3 (stdlib only) picks ids and membership out of kcadm's JSON; the
# data arrives on stdin, the selector as argv.
find_id_by_name() {
  python3 -c '
import json, sys
want = sys.argv[1]
for item in json.load(sys.stdin):
    if item.get("name") == want:
        print(item.get("id", ""))
        break
' "$1" <<<"$2"
}

find_id_by_client_id() {
  python3 -c '
import json, sys
want = sys.argv[1]
for item in json.load(sys.stdin):
    if item.get("clientId") == want:
        print(item.get("id", ""))
        break
' "$1" <<<"$2"
}

json_has_role() {
  python3 -c '
import json, sys
names = {role.get("name") for role in json.load(sys.stdin)}
sys.exit(0 if sys.argv[1] in names else 1)
' "$1" <<<"$2"
}

# --- realm roles -------------------------------------------------------------
# mcp-dev / mcp-admin exist independently of everything that consumes them;
# a role is a name, so exists-means-done is the whole convergence.
if kcadm get "roles/$PATH_ROLE_DEV" -r "$REALM" >/dev/null 2>&1; then
  printf 'role %s: exists\n' "$PATH_ROLE_DEV"
else
  kcadm create roles -r "$REALM" -s "name=$PATH_ROLE_DEV" \
    -s "description=MCP endpoint role for the AD-252 addendum (C13)" >/dev/null
  printf 'role %s: created\n' "$PATH_ROLE_DEV"
fi

if kcadm get "roles/$PATH_ROLE_ADMIN" -r "$REALM" >/dev/null 2>&1; then
  printf 'role %s: exists\n' "$PATH_ROLE_ADMIN"
else
  kcadm create roles -r "$REALM" -s "name=$PATH_ROLE_ADMIN" \
    -s "description=MCP endpoint role for the AD-252 addendum (C13)" >/dev/null
  printf 'role %s: created\n' "$PATH_ROLE_ADMIN"
fi

# --- client scopes and their mappers -----------------------------------------
scopes_json=$(kcadm get client-scopes -r "$REALM")

scope_dev_uuid=$(find_id_by_name "$PATH_SCOPE_DEV" "$scopes_json")
if [ -z "$scope_dev_uuid" ]; then
  scope_dev_uuid=$(kcadm create client-scopes -r "$REALM" -i \
    -s "name=$PATH_SCOPE_DEV" -s protocol=openid-connect \
    -s "description=Audience + roles scope for the $PATH_AUD_DEV MCP endpoint (C13)")
  printf 'client scope %s: created (%s)\n' "$PATH_SCOPE_DEV" "$scope_dev_uuid"
else
  printf 'client scope %s: exists (%s)\n' "$PATH_SCOPE_DEV" "$scope_dev_uuid"
fi
scope_admin_uuid=$(find_id_by_name "$PATH_SCOPE_ADMIN" "$scopes_json")
if [ -z "$scope_admin_uuid" ]; then
  scope_admin_uuid=$(kcadm create client-scopes -r "$REALM" -i \
    -s "name=$PATH_SCOPE_ADMIN" -s protocol=openid-connect \
    -s "description=Audience + roles scope for the $PATH_AUD_ADMIN MCP endpoint (C13)")
  printf 'client scope %s: created (%s)\n' "$PATH_SCOPE_ADMIN" "$scope_admin_uuid"
else
  printf 'client scope %s: exists (%s)\n' "$PATH_SCOPE_ADMIN" "$scope_admin_uuid"
fi

mappers_dev_json=$(kcadm get "clients/$scope_dev_uuid/protocol-mappers" -r "$REALM")
aud_mapper_dev_uuid=$(find_id_by_name "${PATH_SCOPE_DEV}-audience" "$mappers_dev_json")
if [ -z "$aud_mapper_dev_uuid" ]; then
  kcadm create "clients/$scope_dev_uuid/protocol-mappers" -r "$REALM" \
    -s "name=${PATH_SCOPE_DEV}-audience" -s protocol=openid-connect \
    -s protocolMapper=oidc-audience-mapper \
    -s "config.\"included.client.audience\"=$PATH_AUD_DEV" \
    -s 'config."access.token.claim"=true' >/dev/null
  printf 'mapper %s-audience: created\n' "$PATH_SCOPE_DEV"
else
  kcadm update "clients/$scope_dev_uuid/protocol-mappers/$aud_mapper_dev_uuid" -r "$REALM" \
    -s "config.\"included.client.audience\"=$PATH_AUD_DEV" \
    -s 'config."access.token.claim"=true' >/dev/null
  printf 'mapper %s-audience: updated\n' "$PATH_SCOPE_DEV"
fi
roles_mapper_dev_uuid=$(find_id_by_name "${PATH_SCOPE_DEV}-roles" "$mappers_dev_json")
if [ -z "$roles_mapper_dev_uuid" ]; then
  kcadm create "clients/$scope_dev_uuid/protocol-mappers" -r "$REALM" \
    -s "name=${PATH_SCOPE_DEV}-roles" -s protocol=openid-connect \
    -s protocolMapper=oidc-usermodel-realm-role-mapper \
    -s 'config."claim.name"=roles' \
    -s 'config."jsonType.label"=String' \
    -s 'config."multivalued"=true' \
    -s 'config."access.token.claim"=true' \
    -s 'config."id.token.claim"=false' \
    -s 'config."userinfo.token.claim"=false' >/dev/null
  printf 'mapper %s-roles: created\n' "$PATH_SCOPE_DEV"
else
  kcadm update "clients/$scope_dev_uuid/protocol-mappers/$roles_mapper_dev_uuid" -r "$REALM" \
    -s 'config."claim.name"=roles' \
    -s 'config."jsonType.label"=String' \
    -s 'config."multivalued"=true' \
    -s 'config."access.token.claim"=true' \
    -s 'config."id.token.claim"=false' \
    -s 'config."userinfo.token.claim"=false' >/dev/null
  printf 'mapper %s-roles: updated\n' "$PATH_SCOPE_DEV"
fi

mappers_admin_json=$(kcadm get "clients/$scope_admin_uuid/protocol-mappers" -r "$REALM")
aud_mapper_admin_uuid=$(find_id_by_name "${PATH_SCOPE_ADMIN}-audience" "$mappers_admin_json")
if [ -z "$aud_mapper_admin_uuid" ]; then
  kcadm create "clients/$scope_admin_uuid/protocol-mappers" -r "$REALM" \
    -s "name=${PATH_SCOPE_ADMIN}-audience" -s protocol=openid-connect \
    -s protocolMapper=oidc-audience-mapper \
    -s "config.\"included.client.audience\"=$PATH_AUD_ADMIN" \
    -s 'config."access.token.claim"=true' >/dev/null
  printf 'mapper %s-audience: created\n' "$PATH_SCOPE_ADMIN"
else
  kcadm update "clients/$scope_admin_uuid/protocol-mappers/$aud_mapper_admin_uuid" -r "$REALM" \
    -s "config.\"included.client.audience\"=$PATH_AUD_ADMIN" \
    -s 'config."access.token.claim"=true' >/dev/null
  printf 'mapper %s-audience: updated\n' "$PATH_SCOPE_ADMIN"
fi
roles_mapper_admin_uuid=$(find_id_by_name "${PATH_SCOPE_ADMIN}-roles" "$mappers_admin_json")
if [ -z "$roles_mapper_admin_uuid" ]; then
  kcadm create "clients/$scope_admin_uuid/protocol-mappers" -r "$REALM" \
    -s "name=${PATH_SCOPE_ADMIN}-roles" -s protocol=openid-connect \
    -s protocolMapper=oidc-usermodel-realm-role-mapper \
    -s 'config."claim.name"=roles' \
    -s 'config."jsonType.label"=String' \
    -s 'config."multivalued"=true' \
    -s 'config."access.token.claim"=true' \
    -s 'config."id.token.claim"=false' \
    -s 'config."userinfo.token.claim"=false' >/dev/null
  printf 'mapper %s-roles: created\n' "$PATH_SCOPE_ADMIN"
else
  kcadm update "clients/$scope_admin_uuid/protocol-mappers/$roles_mapper_admin_uuid" -r "$REALM" \
    -s 'config."claim.name"=roles' \
    -s 'config."jsonType.label"=String' \
    -s 'config."multivalued"=true' \
    -s 'config."access.token.claim"=true' \
    -s 'config."id.token.claim"=false' \
    -s 'config."userinfo.token.claim"=false' >/dev/null
  printf 'mapper %s-roles: updated\n' "$PATH_SCOPE_ADMIN"
fi

# --- the two confidential service-account clients ------------------------------
# The update path re-asserts lifespan, default-scope membership and the
# fullScopeAllowed: false posture, so a re-run converges instead of 409-ing.
clients_json=$(kcadm get clients -r "$REALM" --fields id,clientId)
client_dev_uuid=$(find_id_by_client_id "$PATH_CLIENT_DEV" "$clients_json")
if [ -z "$client_dev_uuid" ]; then
  client_dev_uuid=$(kcadm create clients -r "$REALM" -i \
    -s "clientId=$PATH_CLIENT_DEV" -s enabled=true -s protocol=openid-connect \
    -s publicClient=false -s serviceAccountsEnabled=true \
    -s standardFlowEnabled=false -s directAccessGrantsEnabled=false \
    -s fullScopeAllowed=false \
    -s "defaultClientScopes=[\"$scope_dev_uuid\"]" \
    -s "attributes={\"access.token.lifespan\":\"$TOKEN_LIFESPAN\"}")
  printf 'client %s: created (%s)\n' "$PATH_CLIENT_DEV" "$client_dev_uuid"
else
  kcadm update "clients/$client_dev_uuid" -r "$REALM" \
    -s publicClient=false -s serviceAccountsEnabled=true \
    -s standardFlowEnabled=false -s directAccessGrantsEnabled=false \
    -s fullScopeAllowed=false \
    -s "defaultClientScopes=[\"$scope_dev_uuid\"]" \
    -s "attributes={\"access.token.lifespan\":\"$TOKEN_LIFESPAN\"}" >/dev/null
  printf 'client %s: updated (%s)\n' "$PATH_CLIENT_DEV" "$client_dev_uuid"
fi
client_admin_uuid=$(find_id_by_client_id "$PATH_CLIENT_ADMIN" "$clients_json")
if [ -z "$client_admin_uuid" ]; then
  client_admin_uuid=$(kcadm create clients -r "$REALM" -i \
    -s "clientId=$PATH_CLIENT_ADMIN" -s enabled=true -s protocol=openid-connect \
    -s publicClient=false -s serviceAccountsEnabled=true \
    -s standardFlowEnabled=false -s directAccessGrantsEnabled=false \
    -s fullScopeAllowed=false \
    -s "defaultClientScopes=[\"$scope_admin_uuid\"]" \
    -s "attributes={\"access.token.lifespan\":\"$TOKEN_LIFESPAN\"}")
  printf 'client %s: created (%s)\n' "$PATH_CLIENT_ADMIN" "$client_admin_uuid"
else
  kcadm update "clients/$client_admin_uuid" -r "$REALM" \
    -s publicClient=false -s serviceAccountsEnabled=true \
    -s standardFlowEnabled=false -s directAccessGrantsEnabled=false \
    -s fullScopeAllowed=false \
    -s "defaultClientScopes=[\"$scope_admin_uuid\"]" \
    -s "attributes={\"access.token.lifespan\":\"$TOKEN_LIFESPAN\"}" >/dev/null
  printf 'client %s: updated (%s)\n' "$PATH_CLIENT_ADMIN" "$client_admin_uuid"
fi

# --- service-account role grants ----------------------------------------------
# The service-account user is service-account-<clientId>; the grant is a
# realm-role mapping, checked before it is added so a re-run is a no-op.
# The service-account-user read is the guard that the client really carries
# a service account; its output is not needed past that.
kcadm get "clients/$client_dev_uuid/service-account-user" -r "$REALM" >/dev/null
sa_dev_roles_json=$(kcadm get-roles -r "$REALM" --uusername "service-account-$PATH_CLIENT_DEV")
if json_has_role "$PATH_ROLE_DEV" "$sa_dev_roles_json"; then
  printf 'grant service-account-%s -> %s: exists\n' "$PATH_CLIENT_DEV" "$PATH_ROLE_DEV"
else
  kcadm add-roles -r "$REALM" --uusername "service-account-$PATH_CLIENT_DEV" \
    --rolename "$PATH_ROLE_DEV" >/dev/null
  printf 'grant service-account-%s -> %s: added\n' "$PATH_CLIENT_DEV" "$PATH_ROLE_DEV"
fi

kcadm get "clients/$client_admin_uuid/service-account-user" -r "$REALM" >/dev/null
sa_admin_roles_json=$(kcadm get-roles -r "$REALM" --uusername "service-account-$PATH_CLIENT_ADMIN")
if json_has_role "$PATH_ROLE_ADMIN" "$sa_admin_roles_json"; then
  printf 'grant service-account-%s -> %s: exists\n' "$PATH_CLIENT_ADMIN" "$PATH_ROLE_ADMIN"
else
  kcadm add-roles -r "$REALM" --uusername "service-account-$PATH_CLIENT_ADMIN" \
    --rolename "$PATH_ROLE_ADMIN" >/dev/null
  printf 'grant service-account-%s -> %s: added\n' "$PATH_CLIENT_ADMIN" "$PATH_ROLE_ADMIN"
fi

# The client secrets are NOT printed (AC2). The operator retrieves each one
# with the retrieval command below and stores it straight into the Bitwarden
# login item (README.md, leg O-10); the item username is the client id.
printf '\nDone. Bitwarden handoff (login items %s / %s):\n' "$PATH_CLIENT_DEV" "$PATH_CLIENT_ADMIN"
printf '  %s: client id %s — secret read: clients/%s/client-secret (kcadm, realm %s)\n' \
  "$PATH_CLIENT_DEV" "$PATH_CLIENT_DEV" "$client_dev_uuid" "$REALM"
printf '  %s: client id %s — secret read: clients/%s/client-secret (kcadm, realm %s)\n' \
  "$PATH_CLIENT_ADMIN" "$PATH_CLIENT_ADMIN" "$client_admin_uuid" "$REALM"
printf 'Collect the two item UUIDs for the C16 sentinels (runbook leg O-10).\n'
printf 'Verify with: %s --verify %s --realm %s (secret on stdin)\n' "$0" "$PATH_CLIENT_DEV" "$REALM"
printf '             %s --verify %s --realm %s\n' "$0" "$PATH_CLIENT_ADMIN" "$REALM"