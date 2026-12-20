"""The forwarding handler: one listener, one upstream, streaming passthrough.

Request headers are copied with ``Authorization`` ALWAYS replaced and the
hop-by-hop set dropped; the response body is relayed incrementally (chunk
framing preserved for the SSE leg, per-chunk flush) so a streamable-http
session sees events as they are produced. The fixed-field log line — method,
path, status, upstream, latency, cache age — is the only thing this handler
writes; header values, bodies and tokens never reach it.
"""

from __future__ import annotations

import http.client
import logging
import time
from http.server import BaseHTTPRequestHandler
from urllib.parse import urlparse

from .tokens import TokenError

log = logging.getLogger("warpgate-token-proxy")

# RFC 7230 §6.1: per-hop headers must not be forwarded by a proxy.
HOP_BY_HOP = frozenset(
    {
        "connection",
        "keep-alive",
        "proxy-authenticate",
        "proxy-authorization",
        "te",
        "trailer",
        "transfer-encoding",
        "upgrade",
    }
)

# Per-socket-operation timeout on the upstream connection. Generous because
# the SSE leg is long-lived between events; a stream silent for this long is
# treated as dead and the request fails closed.
UPSTREAM_TIMEOUT_S = 90.0

_RELAY_CHUNK = 65536


class ProxyHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server_version = "warpgate-token-proxy"
    sys_version = ""

    # The stdlib access log would print the request line verbatim; the
    # fixed-field line below replaces it.
    def log_message(self, fmt, *args):
        pass

    def log_request(self, code="-", size="-"):
        pass

    def do_GET(self):
        self._forward("GET")

    def do_POST(self):
        self._forward("POST")

    def do_PUT(self):
        self._forward("PUT")

    def do_DELETE(self):
        self._forward("DELETE")

    def _forward(self, method: str) -> None:
        started = time.monotonic()
        path = self.path.split("?", 1)[0]
        if path == "/healthz":
            # The probe answers without touching Keycloak or the upstream.
            self._send_plain(200, b"ok\n")
            self._log(method, path, 200, started, None)
            return
        try:
            token = self.server.token_source.token()
        except TokenError as exc:
            self._send_plain(503, b"token unavailable\n")
            self._log(method, path, 503, started, None)
            log.warning(
                "method=%s path=%s token_fetch_failed=%s",
                method,
                path,
                type(exc).__name__,
            )
            return
        try:
            status = self._relay(method, token)
        except OSError as exc:
            self._send_plain(502, b"upstream unreachable\n")
            self._log(
                method, path, 502, started, self.server.token_source.cache_age_s()
            )
            log.warning(
                "method=%s path=%s upstream_failed=%s", method, path, type(exc).__name__
            )
            return
        self._log(method, path, status, started, self.server.token_source.cache_age_s())

    def _relay(self, method: str, token: str) -> int:
        upstream = urlparse(self.server.upstream_url)
        conn = http.client.HTTPConnection(
            upstream.hostname, upstream.port, timeout=UPSTREAM_TIMEOUT_S
        )
        headers = {}
        for name, value in self.headers.items():
            lowered = name.lower()
            # Authorization is ALWAYS replaced below; Host belongs to the
            # upstream connection, not the caller's.
            if lowered in HOP_BY_HOP or lowered in ("host", "authorization"):
                continue
            headers[name] = value
        headers["Authorization"] = f"Bearer {token}"

        body = None
        length = self.headers.get("Content-Length")
        if length:
            body = self.rfile.read(int(length))

        try:
            conn.request(method, self.path, body=body, headers=headers)
            resp = conn.getresponse()
            self.send_response(resp.status)
            chunked = "chunked" in (resp.getheader("Transfer-Encoding") or "").lower()
            content_length = resp.getheader("Content-Length")
            for name, value in resp.getheaders():
                lowered = name.lower()
                if lowered in HOP_BY_HOP:
                    continue
                if lowered == "content-length" and chunked:
                    continue
                self.send_header(name, value)
            if chunked:
                self.send_header("Transfer-Encoding", "chunked")
                self.end_headers()
                self._stream_chunked(resp)
            elif content_length is not None:
                self.end_headers()
                self._stream_length(resp, int(content_length))
            else:
                # No framing to mirror: close after the body so the caller
                # knows where the response ends.
                self.send_header("Connection", "close")
                self.close_connection = True
                self.end_headers()
                self._stream_until_eof(resp)
            return resp.status
        finally:
            conn.close()

    def _stream_chunked(self, resp) -> None:
        # The upstream's chunk framing is decoded here and re-encoded per
        # chunk with a flush, so each upstream chunk reaches the caller while
        # later chunks are still in flight. The response headers promised
        # chunked framing, so EVERY exit path writes our own `0\r\n\r\n`
        # terminator — without it the client hangs waiting for the body to
        # end (AC1: both chunks arrive before the body ends).
        raw = resp.fp
        while True:
            line = raw.readline()
            if not line:
                self._end_chunked()
                return
            try:
                size = int(line.split(b";", 1)[0].strip(), 16)
            except ValueError:
                # Framing we cannot trust: truncate, but terminate — a
                # closed body beats a hung client.
                self._end_chunked()
                return
            if size == 0:
                while True:  # trailers, up to the terminating blank line
                    trailer = raw.readline()
                    if not trailer or trailer in (b"\r\n", b"\n"):
                        break
                self._end_chunked()
                return
            remaining = size
            while remaining > 0:
                data = raw.read(remaining)
                if not data:
                    self._end_chunked()
                    return
                self.wfile.write(b"%x\r\n" % len(data) + data + b"\r\n")
                self.wfile.flush()
                remaining -= len(data)
            raw.readline()  # the CRLF that terminates the chunk data

    def _end_chunked(self) -> None:
        self.wfile.write(b"0\r\n\r\n")
        self.wfile.flush()

    def _stream_length(self, resp, length: int) -> None:
        raw = resp.fp
        remaining = length
        while remaining > 0:
            data = raw.read1(min(_RELAY_CHUNK, remaining))
            if not data:
                return
            self.wfile.write(data)
            self.wfile.flush()
            remaining -= len(data)

    def _stream_until_eof(self, resp) -> None:
        raw = resp.fp
        while True:
            data = raw.read1(_RELAY_CHUNK)
            if not data:
                return
            self.wfile.write(data)
            self.wfile.flush()

    def _send_plain(self, status: int, body: bytes) -> None:
        self.send_response(status)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
        self.wfile.flush()

    def _log(
        self,
        method: str,
        path: str,
        status: int,
        started: float,
        cache_age: float | None,
    ) -> None:
        # The fixed field set (chunks/C16.md AC2): nothing here can carry a
        # header value, a body or a token — the path is logged without its
        # query, and the upstream is the configured netloc.
        upstream = urlparse(self.server.upstream_url).netloc
        age = "-" if cache_age is None else f"{cache_age:.1f}"
        log.info(
            "method=%s path=%s status=%s upstream=%s latency_ms=%.1f cache_age_s=%s",
            method,
            path,
            status,
            upstream,
            (time.monotonic() - started) * 1000.0,
            age,
        )
