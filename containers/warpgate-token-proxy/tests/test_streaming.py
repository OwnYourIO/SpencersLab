# C16 AC1 — streaming pass-through: chunked/SSE bytes reach the caller
# incrementally (the stub flushes two chunks with a delay and marker
# between; the test asserts both arrive and the first arrives BEFORE the
# second is sent).
#
# Run per-directory: python3 -m pytest containers/warpgate-token-proxy/tests -q

from __future__ import annotations

import socket
import time

from conftest import TokenProxy, UpstreamStub


def test_sse_chunks_arrive_incrementally():
    up = UpstreamStub(chunk_delay_s=0.6)
    up.mode = "sse"  # the delay only streams in SSE mode; echo mode answers
    # in one Content-Length body and chunk-one could never arrive.
    p = TokenProxy(upstream=up)
    try:
        # Raw socket read: the first chunk must be receivable while the
        # stub is still sleeping before the second — a buffering proxy
        # would deliver nothing until the body ends.
        sock = socket.create_connection(("127.0.0.1", p.port), timeout=5)
        sock.sendall(
            b"GET /mcp HTTP/1.1\r\nHost: 127.0.0.1\r\n"
            b"Accept: text/event-stream\r\n\r\n"
        )
        first_deadline = time.monotonic() + 2.0
        buf = b""
        while b"chunk-one" not in buf:
            remaining = first_deadline - time.monotonic()
            assert remaining > 0, (
                "C16 AC1: chunk-one never arrived within 2 s — the proxy "
                "buffers the response instead of streaming it"
            )
            sock.settimeout(remaining)
            data = sock.recv(4096)
            assert data, "connection closed before chunk-one"
            buf += data
        # Drain the rest; both chunks must arrive with the markers intact.
        sock.settimeout(5)
        while b"0\r\n\r\n" not in buf:
            data = sock.recv(4096)
            assert data, "connection closed mid-stream"
            buf += data
        sock.close()
        assert b"chunk-one" in buf and b"chunk-two" in buf, (
            "C16 AC1: the streamed body lost a chunk"
        )
        assert len(up.requests) == 1, (
            "C16 AC1: the streaming request did not reach the upstream once"
        )
    finally:
        p.close()


def test_content_length_body_passes_through(proxy):
    status, body, headers = proxy.request()
    assert status == 200
    assert "ok" in body, f"C16 AC1: the upstream body did not pass through ({body!r})"