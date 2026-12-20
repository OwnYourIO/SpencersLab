# ntfy

The notification leg of the Warpgate approval path (AD-252 C07): one replica of
`binwiederhier/ntfy` on a PVC, reachable from approver phones and from the approval
service at `https://ntfy.gpu.spencerslab.com`. It renders exactly six objects —
Deployment, the workload Service, a `default`-namespace ExternalName alias,
ConfigMap, PersistentVolumeClaim, NetworkPolicy — **no Ingress and no Secret of
any kind**: nothing in this chart can hold a token.

Deployed by the gpu ApplicationSet seat (`services/gpu/prod/values.yaml`, release
`gpu-ntfy`, namespace `ntfy`). The namespace comes from the seat; the route does
not live here — the seat's `ingress.subdomains.ntfy` entry renders the Ingress
into `default` (generic-ingress idiom), it terminates TLS with
`cluster-wildcard-cert`, and this chart's alias Service is the backend that
crosses from `default` into the `ntfy` namespace.

## Where the boundary actually is

`server.yml` sets `auth-file` and `auth-default-access: deny-all`, so an anonymous
publish or subscribe is refused **by the application**. That is the boundary. The
NetworkPolicy is a belt: k3s runs Flannel with the embedded kube-router policy agent
and nothing here has ever proved it enforces (see the header of
`templates/netpol-ntfy.yaml`), and its approver `ipBlock` cannot match phone traffic
anyway, because a phone arrives through Traefik and the pod sees the proxy's address,
not the caller's. Leg O-3 settles the enforcement question; if it comes back
"enforced", that header names the two ways to make the phone path work.

The ConfigMap key set is closed on purpose: `base-url`, `cache-file`, `auth-file`,
`auth-default-access`, plus `upstream-base-url` and `upstream-access-token` only under
the iOS gate below. Two settings a reader may look for and will not find:

* **`message-size-limit`** is absent because it is already 4 KiB in the pinned build
  (`DefaultMessageSizeLimit = 4096`, `server/config.go` at v2.38.4) and the docs say
  that limit must stay at 4 KiB while APNS is in use. The approval service truncates
  to it and falls back to its confirm page (C03).
* **`behind-proxy`** is absent because the key set is closed and because turning it on
  makes `X-Forwarded-For`, a header only this cluster's Traefik can be trusted to set,
  the identity ntfy uses for rate limiting and bans. The cost of leaving it off is that
  ntfy counts every caller as the one visitor it can see — the proxy — so the approval
  service and the phones share one request bucket. It is an open question for the
  coordinator, because settling it means a fifth key and a decision about who may set
  that header.

## Topics and the operator leg (O-5)

Two topics, and they are a contract with C03's approval service, which publishes by
`Unix user` to the pair named in the seat (`services/gpu/prod/values.yaml`, the
`ntfy.topics` keys — `TOPIC_DEV` and `TOPIC_ADMIN` in `containers/warpgate-approvals`
must match those two strings exactly):

| Topic | Publisher | Approvers |
|---|---|---|
| `warpgate-dev-approvals` | the approval service, `Priority: 3` | the approvers on the dev path |
| `warpgate-admin-approvals` | the approval service, `Priority: 5` | the approvers on the admin path |

ntfy has no topic configuration: a topic exists as soon as it has an access control
entry. Users, ACL entries and tokens are created on the server with ntfy's own CLI,
which edits the SQLite `auth-file` in place — **never** put them in values, the
ConfigMap or Git (plan hard rule 6, and runbook hard rule 7).

The approval service reaches ntfy through the in-cluster Service,
`gpu-ntfy.ntfy.svc.cluster.local:8080`, which is the traffic the netpol's first
from-leg admits. `base-url` in `server.yml` is the external address ntfy puts in
generated links and the address a phone dials; it is not what C08 should dial, and
sending that call through Traefik would add a hop and make the publisher arrive from
the proxy plane instead of from its own namespace.

The workload is named for its Application, `gpu-ntfy`, the same
`<serviceName>-<appName>` shape every live gpu Service has — the alias Service
and the seat's `ingress.subdomains.ntfy` `service:` string say the same word for
that reason.

```bash
# One shell in the pod. `ntfy` is the image entrypoint, so no path is needed.
kubectl -n ntfy exec --stdin --tty deployment/gpu-ntfy -- sh

# 1. The approval service: one user, publish-only, plus one token for it.
#    `write-only` is exactly publish-without-read, which is all C03 does.
#    The password is never used to authenticate (the token is), so let the
#    shell mint it: an env value stays out of the pod's shell history, which a
#    command-line argument would not.
NTFY_PASSWORD="$(head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n')" ntfy user add --ignore-exists approvals-svc
ntfy access approvals-svc warpgate-dev-approvals write-only
ntfy access approvals-svc warpgate-admin-approvals write-only
ntfy token add --label "warpgate-approvals publish" approvals-svc

# 2. One read-only user per approver, then one token per phone. The token is
#    what the phone holds; it never comes back here and is never in Git.
NTFY_PASSWORD="$(head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n')" ntfy user add --ignore-exists approver1
ntfy access approver1 warpgate-dev-approvals read-only
# Add this line only for an approver who is allowed to approve admin-path work:
ntfy access approver1 warpgate-admin-approvals read-only
ntfy token add --label "approver1 phone" approver1

# 3. Read it back, then hand the two `tk_...` values to leg O-1 for Bitwarden.
#    C08 mounts the publish one as NTFY_PUBLISH_TOKEN for the approval service.
ntfy user list
ntfy access
```

The `tk_...` output of `ntfy token add` is the credential. `ntfy token remove
USERNAME <token>` revokes one, `ntfy user del USERNAME` removes a person. Because
these users arrive through the CLI and not through the config, ntfy does not treat
them as *provisioned* users, so a change to `server.yml` cannot delete them. The
running server refreshes its access cache on a timer (67 s in the pinned build,
`DefaultAccessCacheReloadInterval` in `user/manager.go`), so a new grant needs no
restart.

Phones subscribe to the topic URL with that token; with one iOS approver and no
Android fleet there is no FCM leg to configure.

## The iOS upstream: off, and that is a decision

`ntfy.iosUpstream.enabled` is **false** (owner answer 8, 2026-12-16) and the cost is
accepted, not overlooked: with no upstream, an iOS notification arrives when the app
next polls — the upstream docs give 20-30 minutes typically and hours in the worst
case. Turning the gate on buys instant APNS delivery by sending the configured upstream
a poll request for every published message, carrying the message id and the SHA-256 of
the topic URL
— and since both topic names here are public, that digest is a disclosure of *which*
topic was written to and *when*. Owner answer 8 priced the latency as the cheaper of
the two. Do not "fix" this by flipping the bit; if the latency becomes unacceptable,
it is a new owner decision, recorded beside this paragraph.

The gate also cannot carry a token safely: `upstream-access-token` renders into the
ConfigMap, so an upstream that requires one needs the value to arrive by Secret first.

## Making this host public later

Not a template change. It costs a `proxy.subdomains.ntfy` entry in
`services/proxy-remote/prod/values.yaml` and a certificate on the public `*.domain`
name instead of the cluster-scoped one (owner answer 7 chose LAN-only; C06's values
comment carries the same note, and proxy-remote runs no ESO and no hivetools, so
nothing else moves).

## Validation

```bash
export PATH=$HOME/.local/bin:$PATH        # helm lives there; the suite mass-skips without it
helm dependency update charts/ntfy
helm lint charts/ntfy
helm template ntfy charts/ntfy --set domain=spencerslab.com --set clusterName=gpu --set namespace=ntfy
python3 -m pytest charts/ntfy/tests -q    # per-directory: basenames repeat across chart suites
```

`--set ntfy.iosUpstream.enabled=true` is the only way to make `upstream-base-url`
appear, and the seat carries no `custom-values/` UUID leg because this chart has no
`OVERRIDE_VIA_CUSTOM_VALUES` sentinel at all — no Bitwarden item, no secret.
