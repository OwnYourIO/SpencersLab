"""Process wiring: the environment, the listener, and the entry.

The entry point is `python3 -m warpgate_approvals` (the image's console script runs
the same `main`). The routes live in `http_api`, the state in `store`, the rendering
in `render`; this module only builds those parts and refuses to start if the
configuration does not support a correct answer.

The default access log of `BaseHTTPRequestHandler` is disabled here rather than
filtered. The confirm endpoint carries its single-use token in the query string, so
the request line is secret material, and a filtered log would still be one refactor
away from writing a token to stderr.
"""

from __future__ import annotations

import os
from dataclasses import dataclass
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

from .audit import AuditLog
from .config import LISTEN_PORT, LOOPBACK_BASE_URL, Config, ConfigError
from .http_api import ApprovalHandler
from .limits import RateLimiter
from .store import ApprovalStore

SWEEP_INTERVAL_S = 30.0


@dataclass
class Services:
    """What the handler needs, attached to the server object rather than to globals."""

    config: Config
    store: ApprovalStore
    limiter: RateLimiter
    audit: AuditLog


class ServedApprovalHandler(ApprovalHandler, BaseHTTPRequestHandler):
    """The route mixin plus the stdlib server, which owns `self.path`/`rfile`/`wfile`."""

    def log_message(self, fmt: str, *args: object) -> None:  # noqa: A003
        """Access logging is off — see the module docstring."""


class ApprovalServer(ThreadingHTTPServer):
    daemon_threads = True
    allow_reuse_address = True
    services: Services

    def __init__(self, services: Services) -> None:
        super().__init__(("0.0.0.0", LISTEN_PORT), ServedApprovalHandler)
        self.services = services

    # The handler reaches its collaborators through `self.server.<name>`; these
    # forwarders keep the route code free of a `services` hop while keeping the set
    # of things a request handler can touch a single, reviewable list.
    @property
    def config(self) -> Config:
        return self.services.config

    @property
    def store(self) -> ApprovalStore:
        return self.services.store

    @property
    def limiter(self) -> RateLimiter:
        return self.services.limiter

    @property
    def audit(self) -> AuditLog:
        return self.services.audit


def main() -> int:
    audit = AuditLog()
    try:
        config = Config.from_env(os.environ)
    except ConfigError as exc:
        # Refuse to boot half-configured. A service that starts without its ntfy
        # origin answers every request with a denial, which looks exactly like a
        # healthy one from the wrapper's side.
        audit.emit("service.config-error", reason=str(exc))
        return 2

    store = ApprovalStore(audit, config.request_ttl_s)
    services = Services(
        config=config,
        store=store,
        limiter=RateLimiter(config.rate_limit_window_s),
        audit=audit,
    )

    audit.emit(
        "service.start",
        port=LISTEN_PORT,
        ttl_s=config.request_ttl_s,
        topics=[config.topic_dev, config.topic_admin],
        approvals_base_url=config.approvals_base_url,
        window_s=config.rate_limit_window_s,
    )
    if config.approvals_base_url == LOOPBACK_BASE_URL:
        audit.emit(
            "service.warning",
            reason="approvals-base-url-unset",
            detail="action URLs point at loopback, so a phone cannot approve from them",
        )

    server = ApprovalServer(services)
    store.start_sweeper(SWEEP_INTERVAL_S)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        audit.emit("service.stop", reason="keyboard-interrupt")
    finally:
        store.stop_sweeper()
        server.server_close()
    return 0


if __name__ == "__main__":  # the harness's documented fallback entry
    raise SystemExit(main())
