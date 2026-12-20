"""The socket-facing surface: routing, auth, rate limits, and responses.

Routing is spelled out by hand rather than generated from a table or a framework,
because a router that can invent an endpoint is the failure mode this service cannot
afford: an undocumented route that reads state is a route nobody reviewed against the
fail-closed rules. A path that is not matched below answers 404; a verb that is not
GET or POST answers 405.

The class is a mixin — `server.ApprovalServer` composes it with
`http.server.BaseHTTPRequestHandler`, which owns `self.path`, `self.headers`,
`self.rfile` and `self.wfile`, and exposes the wiring as `self.server.config`,
`.store`, `.tokens`, `.limiter` and `.audit`.
"""

from __future__ import annotations

import hashlib
import json
import urllib.parse
from typing import Any, Callable, Optional

from . import notify, render, validate
from .audit import now_stamp
from .store import (
    OUTCOME_APPROVED,
    OUTCOME_DECISION_MISMATCH,
    OUTCOME_DENIED,
    OUTCOME_NO_TOKEN,
    OUTCOME_STALE,
    OUTCOME_TOKEN_MISMATCH,
    OUTCOME_UNKNOWN_ID,
    STATUS_PENDING,
    Approval,
)

DEFAULT_WAIT_S = 30
BEARER_PREFIX = "Bearer "

# A decision answers with one of these pairs. The table is closed so the audit reason
# and the HTTP status can never disagree with each other.
_DECISION_STATUS: dict[str, tuple[int, Optional[str]]] = {
    OUTCOME_APPROVED: (200, None),
    OUTCOME_DENIED: (200, None),
    OUTCOME_UNKNOWN_ID: (404, "unknown-request"),
    OUTCOME_TOKEN_MISMATCH: (403, "token-mismatch"),
    OUTCOME_STALE: (410, "no-longer-pending"),
    OUTCOME_NO_TOKEN: (400, "missing-token"),
    OUTCOME_DECISION_MISMATCH: (400, "decision-mismatch"),
}


class ApprovalHandler:
    server_version = "warpgate-approvals"
    sys_version = ""

    # ------------------------------------------------------------------ routing

    def do_GET(self) -> None:  # noqa: N802
        self._guard(self._handle_get)

    def do_POST(self) -> None:  # noqa: N802
        self._guard(self._handle_post)

    def do_HEAD(self) -> None:  # noqa: N802
        self._method_not_allowed()

    def do_PUT(self) -> None:  # noqa: N802
        self._method_not_allowed()

    def do_PATCH(self) -> None:  # noqa: N802
        self._method_not_allowed()

    def do_DELETE(self) -> None:  # noqa: N802
        self._method_not_allowed()

    def do_OPTIONS(self) -> None:  # noqa: N802
        self._method_not_allowed()

    def _guard(self, handler: Callable[[], None]) -> None:
        try:
            handler()
        except (BrokenPipeError, ConnectionResetError):
            # The caller hung up mid-response. There is nothing to report to and
            # nothing to undo: an unanswered request is denied by its own deadline.
            return
        except Exception as exc:
            # The exception's class only, never its message: a failure raised while
            # handling a body can quote the body, and bodies carry tokens.
            self.server.audit.emit("service.error", type=type(exc).__name__)
            self._json(500, {"error": "internal"})

    def _handle_get(self) -> None:
        path = self._path()
        if path == "/health":
            self._json(200, {"status": "ok"})
            return
        for prefix, route in (
            ("/v1/requests/", self._poll),
            ("/v1/confirm/", self._confirm),
        ):
            if path.startswith(prefix):
                route(validate.request_id_or_none(prefix, path))
                return
        self._not_found()

    def _handle_post(self) -> None:
        path = self._path()
        if path == "/v1/requests":
            self._create()
            return
        if path.startswith("/v1/decisions/"):
            self._decide(validate.request_id_or_none("/v1/decisions/", path))
            return
        self._not_found()

    def _path(self) -> str:
        return urllib.parse.urlsplit(self.path).path

    def _query(self) -> dict[str, list[str]]:
        return urllib.parse.parse_qs(urllib.parse.urlsplit(self.path).query)

    # ------------------------------------------------------------------ endpoints

    def _poll(self, request_id: Optional[str]) -> None:
        if request_id is None:
            self._not_found()
            return
        host = self._authenticated_host()
        if host is None:
            self._reject("poll.unauthenticated", source_ip=self._peer())
            self._json(401, {"error": "unauthenticated"})
            return
        approval = self.server.store.resolve(request_id)
        if approval is None:
            self._reject("poll.unknown-request", host=host, id=request_id)
            self._json(404, {"error": "unknown-request"})
            return
        if approval.host != host:
            # A foreign host token learns nothing here: no id echo, no shape, no
            # difference from "this request does not exist".
            self._reject("poll.foreign-host", host=host, id=request_id)
            self._json(403, {"error": "not-your-request"})
            return
        wait_s = self._wait_seconds()
        if wait_s is None:
            self._json(400, {"error": "bad-wait"})
            return
        if approval.status == STATUS_PENDING and wait_s > 0:
            settled = self.server.store.wait_for_change(request_id, wait_s)
            if settled is not None:
                approval = settled
        self._json(200, approval.public_view())

    def _create(self) -> None:
        peer = self._peer()
        if not self.server.limiter.allow(
            "create-ip", peer, self.server.config.rate_limit_requests_per_ip
        ):
            self._reject("create.throttled", source_ip=peer)
            self._json(429, {"error": "throttled"})
            return
        host = self._authenticated_host()
        if host is None:
            self._reject("create.unauthenticated", source_ip=peer)
            self._json(401, {"error": "unauthenticated"})
            return
        payload, reason = self._body_json(validate.MAX_CREATE_BODY_BYTES)
        if reason is not None:
            self._reject(f"create.{reason}", host=host, source_ip=peer)
            self._json(400, {"error": str(reason)})
            return
        fields, reason = validate.create_fields(payload, host)
        if fields is None:
            self._reject(f"create.{reason}", host=host, source_ip=peer)
            self._json(400, {"error": str(reason)})
            return
        user = fields["user"]
        command = fields["command"]
        topic = self.server.config.topics_by_user.get(user)
        if topic is None:
            # Only the two routed users may ask; anything else never reaches a phone.
            self._reject("create.unknown-user", host=host, user=user, source_ip=peer)
            self._json(400, {"error": "unknown-user"})
            return

        approval = self.server.store.create(
            host=host,
            user=user,
            topic=topic,
            command=command,
            sha256=hashlib.sha256(command.encode("utf-8")).hexdigest(),
            source_ip=fields["source_ip"],
        )
        try:
            content = render.build_publish(approval, self.server.config)
            notify.publish(self.server.config, approval.topic, content)
        except notify.PublishError as exc:
            self._fail_creation(approval, f"publish-failed.{exc.kind}")
            return
        except Exception:
            self._fail_creation(approval, "publish-failed.unexpected")
            return

        self.server.audit.emit(
            "request.created",
            id=approval.id,
            host=approval.host,
            user=approval.user,
            hash=approval.sha256,
            source_ip=approval.source_ip,
            topic=approval.topic,
            created_at=approval.created_at,
            expires_at=approval.expires_at,
            notification_bytes=content.rendered_size(),
        )
        self._json(
            201,
            {
                "id": approval.id,
                "status": STATUS_PENDING,
                "sha256": approval.sha256,
                "expires_at": approval.expires_at,
                "expires_in_s": self.server.config.request_ttl_s,
            },
        )

    def _decide(self, request_id: Optional[str]) -> None:
        if request_id is None:
            self._not_found()
            return
        peer = self._peer()
        config = self.server.config
        id_ok = self.server.limiter.allow(
            "decision-id", request_id, config.rate_limit_decisions_per_id
        )
        ip_ok = self.server.limiter.allow(
            "decision-ip", peer, config.rate_limit_decisions_per_ip
        )
        if not (id_ok and ip_ok):
            # Throttling denies rather than queues: the wrapper turns the refusal into
            # its timeout exit, which is the fail-closed answer under a flood.
            self._reject("decision.throttled", id=request_id, decision_source_ip=peer)
            self._json(429, {"error": "throttled"})
            return

        raw, reason = self._raw_body(validate.MAX_DECISION_BODY_BYTES)
        if reason is not None:
            self._reject(f"decision.{reason}", id=request_id, decision_source_ip=peer)
            self._json(400, {"error": str(reason)})
            return
        token, claimed, reason = validate.decision_fields(
            self.headers.get("Content-Type") or "", raw
        )
        if reason is not None:
            self._reject(f"decision.{reason}", id=request_id, decision_source_ip=peer)
            self._json(400, {"error": str(reason)})
            return

        outcome, approval = self.server.store.decide(request_id, token, peer, claimed)
        status, error = _DECISION_STATUS[outcome]
        if error is not None:
            self._reject(f"decision.{error}", id=request_id, decision_source_ip=peer)
            self._json(status, {"error": error})
            return
        if approval is None:
            self._json(500, {"error": "internal"})
            return
        self._json(
            200,
            {
                "id": approval.id,
                "status": approval.status,
                "sha256": approval.sha256,
                "host": approval.host,
                "user": approval.user,
                "decided_at": approval.decided_at,
            },
        )

    def _confirm(self, request_id: Optional[str]) -> None:
        peer = self._peer()
        if request_id is None:
            self._not_found()
            return
        if not self.server.limiter.allow(
            "confirm-ip", peer, self.server.config.rate_limit_decisions_per_ip
        ):
            self._reject("confirm.throttled", id=request_id, decision_source_ip=peer)
            self._json(429, {"error": "throttled"})
            return
        values = self._query().get("token") or []
        token = values[0] if len(values) == 1 else ""
        approval = self.server.store.authorize_view(request_id, token)
        if approval is None:
            # One answer for "no such request" and "wrong token": this is the only
            # endpoint that names a request without a host token, so it must not also
            # enumerate ids.
            self._reject("confirm.denied", id=request_id, decision_source_ip=peer)
            self._json(403, {"error": "not-authorised"})
            return
        self.server.audit.emit(
            "view.opened",
            id=approval.id,
            host=approval.host,
            user=approval.user,
            hash=approval.sha256,
            decision_source_ip=peer,
            viewed_at=now_stamp(),
        )
        body = render.confirm_page(approval).encode("utf-8")
        self._send(200, body, "text/html; charset=utf-8", {"X-Frame-Options": "DENY"})

    # ------------------------------------------------------------ headers and bodies

    def _peer(self) -> str:
        address = getattr(self, "client_address", None) or ("unknown",)
        return str(address[0])

    def _authenticated_host(self) -> Optional[str]:
        header = self.headers.get("Authorization") or ""
        if not header.startswith(BEARER_PREFIX):
            return None
        token = header[len(BEARER_PREFIX) :].strip()
        if not token:
            return None
        return self.server.tokens.owner_of(token)

    def _body_json(self, limit: int) -> tuple[Optional[Any], Optional[str]]:
        raw, reason = self._raw_body(limit)
        if reason is not None:
            return None, reason
        try:
            payload = json.loads(raw.decode("utf-8"))
        except (UnicodeDecodeError, json.JSONDecodeError):
            return None, "malformed-json"
        if not isinstance(payload, dict):
            return None, "malformed-json"
        return payload, None

    def _raw_body(self, limit: int) -> tuple[bytes, Optional[str]]:
        declared = self.headers.get("Content-Length")
        if declared is None:
            return b"", None
        try:
            length = int(declared)
        except ValueError:
            return b"", "bad-content-length"
        if length < 0 or length > limit:
            return b"", "body-too-large"
        try:
            return self.rfile.read(length), None
        except OSError:
            return b"", "body-unreadable"

    def _wait_seconds(self) -> Optional[float]:
        values = self._query().get("wait")
        if not values:
            return float(DEFAULT_WAIT_S)
        if len(values) != 1:
            return None
        try:
            requested = float(values[0])
        except ValueError:
            return None
        if requested != requested:
            return None
        # Bounded by the request's own lifetime: holding a poll past the deadline
        # would keep a worker busy on a record that can only answer `expired`.
        return max(0.0, min(requested, float(self.server.store.ttl_s)))

    # ---------------------------------------------------------------- responses

    def _not_found(self) -> None:
        self._json(404, {"error": "no-such-endpoint"})

    def _method_not_allowed(self) -> None:
        self._json(405, {"error": "method-not-allowed"}, {"Allow": "GET, POST"})

    def _reject(self, reason: str, **fields: Any) -> None:
        self.server.audit.emit("request.rejected", reason=reason, **fields)

    def _fail_creation(self, approval: Approval, reason: str) -> None:
        """Roll back a request the approver was never told about.

        The record goes away rather than sitting in a state a late token could still
        satisfy: no notification went out, so no token exists outside this process,
        and the wrapper needs an unmistakable failure to deny.
        """
        self.server.store.discard(approval)
        self.server.audit.emit(
            "request.rejected",
            reason=reason,
            id=approval.id,
            host=approval.host,
            user=approval.user,
            hash=approval.sha256,
            source_ip=approval.source_ip,
        )
        self._json(
            502, {"error": "notification-failed", "reason": reason.rsplit(".", 1)[-1]}
        )

    def _json(
        self,
        status: int,
        payload: dict[str, Any],
        extra: Optional[dict[str, str]] = None,
    ) -> None:
        body = json.dumps(payload, separators=(",", ":")).encode("utf-8")
        self._send(status, body, "application/json", extra)

    def _send(
        self,
        status: int,
        body: bytes,
        content_type: str,
        extra: Optional[dict[str, str]] = None,
    ) -> None:
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        for name, value in (extra or {}).items():
            self.send_header(name, value)
        self.end_headers()
        self.wfile.write(body)
