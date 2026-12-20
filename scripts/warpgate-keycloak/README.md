# Keycloak MCP clients — AD-252 addendum Phase 1 (C13)

The Keycloak objects the two ToolHive MCP endpoints authenticate against:
two realm roles (`mcp-dev`, `mcp-admin`), two client scopes
(`aud-ssh-dev`, `aud-ssh-admin`) each with an audience mapper and a
realm-role mapper, two confidential service-account clients
(`openchamber-dev`, `openchamber-admin`) with a 5-minute access-token
lifespan, the default-scope assignments, and the service-account role grants.

Keycloak is not managed by this repo (no Keycloak-as-code, no operator:
`charts/keycloakx` ships the product), so the objects ship as this
operator-run script (DECISIONS D-H, question A-Q3 self-selection). The
script is idempotent by construction — every object is get-then-create-or-
update, so a second run creates nothing and changes nothing.

## How to run it

Prerequisites: `kubectl` against the infra cluster with access to the
Keycloak pod, `python3` on the operator host (stdlib only — the script
uses it for all parsing; the Keycloak runtime image lacks awk/grep and
its output is never piped through them inside the pod).

```bash
scripts/warpgate-keycloak/create-mcp-clients.sh \
  --realm SpencersLab --i-am-the-operator
```

- `--realm` is required. The reconcile writes to a live realm and refuses
  to run without `--i-am-the-operator`; the read-only `--verify` leg needs
  neither the gate nor the cluster — the documented V-1 commands below run
  as printed.
- The admin username is prompted; the admin password is read hidden
  (`read -rs`) and piped into each kcadm invocation through the pod's
  stdin — it never appears in this host's process list, in a repo file, or
  in any output.
- Defaults match the 2026-12-18 live reads: infra context, `default`
  namespace, pod auto-detected as `infra-keycloakx*`, container
  `keycloakx`, kcadm server `http://localhost:8080` (the pod's
  `KC_HTTP_PORT`), admin realm `master`. Override with `--kube-context`,
  `--namespace`, `--pod`, `--container`, `--kc-url`, `--admin-realm` if
  the layout differs.
- The issuer default is `https://login.spencerslab.com` (question A-Q2
  self-selection); a different answer is `--issuer <url>`, one flag, not
  a rewrite. Note for the operator: that host resolves to **10.0.77.59**,
  a private address — this is C17's problem (ToolHive JWKS fetches need
  `jwksAllowPrivateIP` there), not this script's, but do not be surprised
  by it downstream.

## Verification — V-1 for both clients

After the script runs, verify each client. The client secret is read from
stdin (hidden); retrieve it first with the command the script prints at
the end of its run (or `kcadm get clients/<client-uuid>/client-secret -r
SpencersLab` inside the pod, same kcadm shape).

```bash
echo '<client-secret>' | scripts/warpgate-keycloak/create-mcp-clients.sh \
  --verify openchamber-dev --realm SpencersLab
echo '<client-secret>' | scripts/warpgate-keycloak/create-mcp-clients.sh \
  --verify openchamber-admin --realm SpencersLab
```

`--verify` performs the client-credentials call to
`<issuer>/realms/<realm>/protocol/openid-connect/token` and prints ONLY
the decoded claim facts V-1 asks for — `iss`, the full `aud` set, the
`roles` set, and the lifetime (`exp - iat`). It prints no token and no
secret, and exits non-zero when `aud` lacks the path's audience, carries
the peer's, `roles` lacks the path's role, or the lifetime is not
`TOKEN_LIFESPAN` (default 300 s). Record command, output and timestamp
as V-1 evidence for both clients (Phase 1 gate).

## Bitwarden handoff (leg O-10)

Store each client as a Bitwarden **login** item:

| Item name | `username` | `password` |
|---|---|---|
| `openchamber-dev` | the client id `openchamber-dev` | the client secret from the retrieval command above |
| `openchamber-admin` | the client id `openchamber-admin` | the client secret from the retrieval command above |

Collect the two item UUIDs — C16's File 2 ExternalSecrets reference them
(`bitwardenIds.openchamber-dev-client`, `bitwardenIds.openchamber-admin-client`).

## Rollback

Delete in this order — clients first, then scopes, then roles (a scope
cannot be deleted while a client references it, and a role while a
service-account user holds it):

1. `kcadm delete clients/<openchamber-dev-uuid> -r SpencersLab` and the
   same for `openchamber-admin` (this removes the service-account users
   with them).
2. `kcadm delete client-scopes/<scope-uuid> -r SpencersLab` for
   `aud-ssh-dev` and `aud-ssh-admin`.
3. `kcadm delete roles/mcp-dev -r SpencersLab` and `roles/mcp-admin`.

Nothing else in the realm is touched by this script: it creates exactly
the object set above and nothing in the Warpgate human-admin SSO client
set that leg O-4 owns.

Version note: the `clients/<id>/service-account-user` read this script
relies on is removed in Keycloak 27.0 (the client representation gains
`serviceAccountUserId`) — the pin is 26.8.3, so a future keycloakx bump
moves that lookup.