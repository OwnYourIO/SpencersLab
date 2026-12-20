"""Process wiring: the environment, the host-token mount, the listener, and the entry.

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

import hmac
import os
import re
import threading
import time
from dataclasses import dataclass
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Optional

from .audit import AuditLog
from .config import LISTEN_PORT, LOOPBACK_BASE_URL, Config, ConfigError
from .http_api import ApprovalHandler
from .limits import RateLimiter
from .store import ApprovalStore

HOST_TOKEN_SUFFIX = ".token"
HOST_NAME_RE = re.compile(r"^[A-Za-z0-9]([A-Za-z0-9._-]{0,252}[A-Za-z0-9])?$")
SWEEP_INTERVAL_S = 30.0


@dataclass
class Services:
    """What the handler needs, attached to the server object rather than to globals."""

    config: Config
    store: ApprovalStore
    tokens: "HostTokens"
    limiter: RateLimiter
    audit: AuditLog


class HostTokens:
    """`HOST_TOKEN_DIR`: one `<host>.token` file per target host, content is the token.

    Files rather than one environment variable per host, because the inventory grows
    with the target list (C08 mounts a projected volume and the reloader restarts the
    pod when it changes). The reload is rate-limited so an unauthenticated flood does
    not turn the auth path into a disk read per packet.
    """

    REFRESH_S = 5.0

    def __init__(self, directory: Path, audit: AuditLog) -> None:
        self._directory = directory
        self._audit = audit
        self._lock = threading.Lock()
        self._loaded_mono = 0.0
        self._hosts: dict[str, str] = {}
        self._reload(force=True)

    @property
    def count(self) -> int:
        with self._lock:
            return len(self._hosts)

    def owner_of(self, token: str) -> Optional[str]:
        """Which host a presented bearer token belongs to, or None.

        Every entry is compared rather than stopping at the first hit: an early exit
        would make the runtime depend on how many hosts precede the match, and a token
        that appears in two files is a misconfiguration that must resolve to neither
        owner.
        """
        with self._lock:
            self._reload()
            candidates = dict(self._hosts)
        matches = [
            host
            for host, candidate in candidates.items()
            if token_matches(token, candidate)
        ]
        if len(matches) == 1:
            return matches[0]
        if len(matches) > 1:
            self._audit.emit("hosts.ambiguous-token", hosts=len(matches))
        return None

    def _reload(self, force: bool = False) -> None:
        """Refresh the table. Callers hold `self._lock`."""
        now = time.monotonic()
        if not force and now - self._loaded_mono < self.REFRESH_S:
            return
        found: dict[str, str] = {}
        skipped = 0
        try:
            entries = sorted(self._directory.iterdir())
        except OSError:
            entries = []
            skipped = 1
        for entry in entries:
            if not entry.name.endswith(HOST_TOKEN_SUFFIX):
                continue
            host = entry.name[: -len(HOST_TOKEN_SUFFIX)]
            if HOST_NAME_RE.match(host) is None:
                skipped += 1
                continue
            try:
                token = entry.read_text(encoding="utf-8").strip()
            except OSError:
                skipped += 1
                continue
            if token:
                found[host] = token
        self._hosts = found
        self._loaded_mono = now
        if skipped:
            self._audit.emit(
                "hosts.skipped",
                reason="unreadable-or-bad-name",
                count=skipped,
                directory=str(self._directory),
            )


def token_matches(presented: str, expected: str) -> bool:
    """Constant-time compare over bytes.

    Bytes rather than `str`: `hmac.compare_digest` refuses a non-ASCII `str`, and a
    token file written by hand could contain one — a misconfiguration must read as
    "no match", not raise on the authentication path.
    """
    return hmac.compare_digest(presented.encode("utf-8"), expected.encode("utf-8"))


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
    def tokens(self) -> HostTokens:
        return self.services.tokens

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
        # origin or its host tokens answers every request with a denial, which looks
        # exactly like a healthy one from the wrapper's side.
        audit.emit("service.config-error", reason=str(exc))
        return 2

    store = ApprovalStore(audit, config.request_ttl_s)
    tokens = HostTokens(config.host_token_dir, audit)
    services = Services(
        config=config,
        store=store,
        tokens=tokens,
        limiter=RateLimiter(config.rate_limit_window_s),
        audit=audit,
    )

    audit.emit(
        "service.start",
        port=LISTEN_PORT,
        ttl_s=config.request_ttl_s,
        topics=[config.topic_dev, config.topic_admin],
        hosts=tokens.count,
        approvals_base_url=config.approvals_base_url,
        window_s=config.rate_limit_window_s,
    )
    if tokens.count == 0:
        audit.emit(
            "service.warning",
            reason="no-host-tokens",
            directory=str(config.host_token_dir),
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
