# warpgate-approvals

The approval service the AD-252 Warpgate gate is built around: a target's SSH wrapper
asks it to approve one command, a human answers on a phone through ntfy, and the
wrapper is told `approved`, `denied` or `expired`. It is the only component of the
pipeline that is written here rather than deployed — see the card's runbook, Phase 5.

Everything the service knows lives in memory. A restarted pod loses its pending
requests, and losing one denies it. There is no database, no cache and no persistent
volume by design: durable approval state is a reusable approval state.

```
target wrapper ──POST /v1/requests──▶ this service ──publish──▶ ntfy ──▶ phone
target wrapper ──GET  /v1/requests/{id}?wait=30──▲                     │
                                     ▲            │                     │
                       phone / browser └── POST /v1/decisions/{id} ─────┘
```

## Endpoints

Exactly these four, plus the probe. Any other path answers 404; any verb other than
`GET` or `POST` answers 405. No endpoint lists pending requests and no endpoint
approves without a token.

| Endpoint | Auth | Answers |
|---|---|---|
| `POST /v1/requests` | `Authorization: Bearer <host token>` | `201` with `id`, `status: pending`, `sha256`, `expires_at`, `expires_in_s`. Body must carry exactly `host`, `user`, `command`, `sha256`, `source_ip`; the SHA-256 is recomputed over `command` and a mismatch is rejected; the request is bound to the host the presented token belongs to, and a body that names another host is rejected. `user` must be `agent-dev` or `agent-admin`. |
| `GET /v1/requests/{id}?wait=30` | same host token | `200` with `status` (`pending`, `approved`, `denied`, `expired`) and `sha256`. `wait` is clamped to the request's own remaining lifetime; a foreign host token gets `403` and never the record. |
| `POST /v1/decisions/{id}` | none — the body carries the token | `200` with the resulting `status`. Body is `{"token": "…"}` (JSON, or the form encoding the confirm page posts) with an optional `decision` that must agree with the token presented. |
| `GET /v1/confirm/{id}?token=…` | the request's approve token as a query parameter | `200` `text/html`: the full command, escaped, with Approve and Deny buttons that post to `/v1/decisions/{id}`. No script runs on this page. |
| `GET /health` | none | `200 {"status":"ok"}` for the chart probe. |

Statuses are the wrapper's contract: the service never decides what an approval *does*,
only whether one exists. Exit codes `77` (denied), `78` (approval path failed) and `79`
(no answer in time) belong to `scripts/warpgate-target/approve-exec` (chunk C05), which
maps them from these statuses: `denied` → 77, `expired` → 79, any `4xx`/`5xx` or an
unreachable service → 78.

## Environment

The roster below is the whole surface. **Nothing else is read from the environment**,
and the chart (the approvals role of charts/warpgate, chunk C08) must agree with this table key
for key — a test compares the two.

| Variable | Required | Meaning |
|---|---|---|
| `NTFY_BASE_URL` | yes | ntfy server origin, e.g. `https://ntfy.gpu.spencerslab.com`. Publishes go to `{NTFY_BASE_URL}/{topic}`. |
| `NTFY_PUBLISH_TOKEN` | yes | Bearer token of the publish-only ntfy user. Never logged, never echoed. |
| `TOPIC_DEV` | yes | Topic for `agent-dev` requests (`warpgate-dev-approvals`). |
| `TOPIC_ADMIN` | yes | Topic for `agent-admin` requests (`warpgate-admin-approvals`), published at `Priority: 5`. |
| `REQUEST_TTL_S` | no (300) | Seconds a request stays approvable. The runbook's 300 s is the default. |
| `HOST_TOKEN_DIR` | yes | Directory of per-host bearer tokens, one file per target named `<host>.token`; the file's content is the token. Reloaded at most every 5 s, so a rotated token lands without a restart. |
| `APPROVALS_BASE_URL` | no (`http://127.0.0.1:8080`) | The public origin the approver's phone reaches this service on, used to build the notification's action URLs — e.g. `https://approvals.gpu.spencerslab.com`. **Set this in production.** Left unset, the action URLs point at loopback: a tap cannot reach the service, so the request expires and the command is denied. It is deliberately *not* derived from the request's `Host` header — a compromised target that could choose that header could point the Approve button at its own listener and collect the single-use token when the approver taps it. |
| `RATE_LIMIT_WINDOW_S` | no (60) | Window the three counters below are measured over. |
| `RATE_LIMIT_DECISIONS_PER_IP` | no (30) | Decision attempts per source address per window. |
| `RATE_LIMIT_DECISIONS_PER_ID` | no (10) | Decision attempts per request id per window. |
| `RATE_LIMIT_REQUESTS_PER_IP` | no (120) | Request creations per source address per window. |

The three windows are a flood brake, not a per-approver quota. Neither the SSH
listeners nor the C08 Ingress preserve the client address (chunk C02 records why), so
every wrapper and every approver shares one IP bucket; the per-id window is the only
bucket with a precise referent, and the 256-bit token is the real control against
guessing.

The listen port is not configurable: `EXPOSE 8080` and the Service target port are the
same pinned fact in two files.

## The fail-closed law

Every path that cannot complete a check answers the wrapper in a way that makes it
deny, and leaves nothing behind that could be approved later.

| Condition | Result |
|---|---|
| ntfy publish fails, returns non-2xx, times out, or is refused | `502`, the record is deleted — no token was ever sent, and none exists to spend |
| Unknown Unix user | `400 unknown-user`, nothing published |
| `sha256` does not match the command | `400 hash-mismatch`, nothing published |
| Body `host` does not match the presenting token | `400 host-mismatch`, nothing published |
| Request expires unanswered | status becomes `expired`, both tokens are cleared, later decisions get `410` |
| Missing or wrong host token | `401` |
| Over a rate limit | `429` — throttling denies, it never queues open |
| Unhandled internal error | `500` with the exception's class name only, logged |

There is no bypass, no default-allow, no auto-approve list, no cached approval, no
"operator offline" mode, and no endpoint that an operator can use to approve a command
the approver's phone did not approve.

## Tokens

* 32 bytes from `secrets.token_urlsafe` (43 urlsafe characters) per decision — well past
  the contract's 128-bit floor.
* Compared with `hmac.compare_digest`, and both comparisons always run so the response
  time does not reveal which token was closer.
* Single use as a pair: the first valid decision clears **both** the approve and the
  deny token, so a second tap of either button, or of the other button, is inert. On
  iOS a notification whose `http` action carried `clear=true` is not dismissed (ntfy
  issue #1728), and the harmless re-tap is what makes that bug safe.
* Expiry is evaluated on the monotonic clock, so an NTP step or a manual date change
  cannot return a request to `pending`.

## Routing, rendering and truncation

`agent-dev` publishes to `TOPIC_DEV` at `Priority: 3` with two `http` actions (Approve,
Deny), each a POST of its own token with `clear=true`. `agent-admin` publishes to
`TOPIC_ADMIN` at `Priority: 5` with one `view` action that opens the confirm page and an
`http` Deny — an admin command is never approvable from a lock screen. Any other Unix
user is rejected before anything is published.

The notification carries host, user, the first 16 hex characters of the hash and the
command. Command text is passed through one escaping pass: ASCII control characters
become `\xHH`, every other non-printable or non-ASCII code point `\uHHHH` (the JSON
convention), `&`, `<` and `>` become HTML entities and the backslash escapes itself — so
a command cannot forge a line in the notification, disguise a byte, or inject markup into
the confirm page. The same escaped string is used in both places, which is what keeps
the two renderings of one command identical.

ntfy's `message-size-limit` stays at 4096 bytes while APNS/FCM delivery is in play, so
the budget is measured against the whole rendered publish — headers including the
`Actions` header, plus the body — and never against the raw command length. A command
that does not fit is truncated to the remaining space and gains a `view` action to the
confirm page, which always shows the full command.

## Logging

One JSON line per created request, per decision and per expiry, on stderr, with `ts`,
`id`, `host`, `user`, `hash` (the full SHA-256, for reconciliation against Warpgate's
exec log and the ToolHive audit log), `decision`, the decision's source IP and the
created/decided stamps. Rejections and throttles are logged with a closed-set reason
code.

**No secret is ever logged.** Not the decision tokens, not the ntfy publish token, not
the host bearer tokens. Three measures make that structural rather than aspirational:
the stdlib access log is disabled outright (the confirm endpoint's request line contains
a token), tokens are stored in fields excluded from `repr()` so a traceback cannot print
them, and no log line ever contains an exception message or upstream error text — only
the class name or a reason code.

Source addresses come from the peer of the connection. `X-Forwarded-For` is not
consulted: behind the C08 Ingress every approver already arrives from the Traefik pod
address, so the forwarded header would add nothing the limiter needs and would let any
caller on the pod network pick its own throttle bucket.

## TLS and placement

The service serves plain HTTP on the pod network and terminates nothing; TLS is the
Ingress's job (chunk C08, certificate from C06). It runs as one replica, non-root uid
65532, with a read-only root filesystem — it opens no file for writing.

## Tests

The suite drives the service black-box over its pinned launch contract (`python3 -m
warpgate_approvals`, plain HTTP on :8080, the env roster above, an ntfy stub that can
fail three ways), so it grades the deployed shape rather than the module layout:

```sh
python3 -m pytest containers/warpgate-approvals/tests -q
bash tests/ad-252-feat-warpgate-implementation/surface.sh t5
hadolint containers/warpgate-approvals/Dockerfile
```

`docker build` is CI's job in this workspace (no daemon in agent sessions); the
`.forgejo/workflows/build-containers.yaml` fan on the pushed branch is the authoritative
build.
