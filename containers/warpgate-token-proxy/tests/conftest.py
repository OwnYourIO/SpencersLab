# Harness for the C16 token-proxy contract (containers/warpgate-token-proxy).
#
# The proxy is driven BLACK-BOX: the suite launches the container's entry
# point as a subprocess and speaks its pinned contract over urllib/raw
# sockets. No proxy module is imported, so dev owns the package layout
# beyond the launch contract pinned here:
#
#   entry:  python3 -m warpgate_token_proxy   (cwd = the container dir)
#   env:    TOKEN_URL, UPSTREAM_URL, LISTEN_PORT, CLIENT_ID_FILE,
#           CLIENT_SECRET_FILE, REFRESH_MARGIN_S — the C16 roster, and a
#           missing value aborts startup with a named message (AC1)
#   bind:   LISTEN_PORT; requests forward to UPSTREAM_URL with the
#           caller's headers copied and Authorization ALWAYS replaced
#
# Two stubs stand in for the outside world:
#   KeycloakStub — POST /protocol/openid-connect/token; counts fetches,
#     can fail (500) or die (connection refused); every token carries a
#     planted marker string the log-hygiene leg grades.
#   UpstreamStub — records requests (headers, body); can answer in
#     chunked/SSE mode with two chunks separated by a marker and a delay,
#     so the streaming leg can prove incremental delivery.
#
# AC trace: injection AC1, streaming AC1, fail-closed AC1, log hygiene AC2.
#
# Run per-directory: python3 -m pytest containers/warpgate-token-proxy/tests -q

from __future__ import annotations

import json
import os
import secrets as pysecrets
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

import pytest

TESTS_DIR = Path(__file__).resolve().parent
CONTAINER_DIR = TESTS_DIR.parent
PACKAGE = "warpgate_token_proxy"


def _package_ready() -> bool:
    return (CONTAINER_DIR / PACKAGE / "__init__.py").is_file()


@pytest.fixture(scope="session", autouse=True)
def _package_gate():
    if not _package_ready():
        pytest.fail(
            f"{CONTAINER_DIR / PACKAGE} absent — C16 has not landed yet "
            "(designed-red: agent-test authored this contract before dev; run C16 first)",
            pytrace=False,
        )


def _free_port() -> int:
    with socket.socket() as sk:
        sk.bind(("127.0.0.1", 0))
        return sk.getsockname()[1]


class KeycloakStub:
    """Client-credentials token endpoint; `mode` selects the failure."""

    def __init__(self, expires_in: int = 300, delay_s: float = 0.0):
        self.mode = "ok"  # ok | error
        self.delay_s = delay_s
        self.fetches = 0
        self.expires_in = expires_in
        self.marker = f"T0KEN-MARKER-{pysecrets.token_hex(16)}"
        outer = self

        class Handler(BaseHTTPRequestHandler):
            def do_POST(self):
                length = int(self.headers.get("Content-Length") or 0)
                self.rfile.read(length)
                outer.fetches += 1
                if outer.delay_s:
                    time.sleep(outer.delay_s)
                if outer.mode == "error":
                    self.send_response(500)
                    self.send_header("Content-Length", "0")
                    self.end_headers()
                    return
                now = int(time.time())
                body = json.dumps({
                    "access_token": outer.marker,
                    "token_type": "Bearer",
                    "expires_in": outer.expires_in,
                    "exp": now + outer.expires_in,
                }).encode()
                self.send_response(200)
                self.send_header("Content-Type", "application/json")
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)

            def log_message(self, *args):
                pass

        self._server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.port = self._server.server_address[1]
        threading.Thread(target=self._server.serve_forever, daemon=True).start()

    @property
    def url(self) -> str:
        return f"http://127.0.0.1:{self.port}/protocol/openid-connect/token"

    def stop(self):
        self._server.shutdown()


class UpstreamStub:
    """The ToolHive proxy stand-in: records requests, can stream."""

    def __init__(self, *, chunk_delay_s: float = 0.0):
        self.mode = "echo"  # echo | sse
        self.chunk_delay_s = chunk_delay_s
        self.requests: list[dict] = []
        outer = self

        class Handler(BaseHTTPRequestHandler):
            protocol_version = "HTTP/1.1"

            def _record(self):
                length = int(self.headers.get("Content-Length") or 0)
                body = self.rfile.read(length).decode("utf-8", "replace")
                outer.requests.append(
                    {"headers": dict(self.headers), "body": body,
                     "path": self.path}
                )
                return body

            def do_GET(self):
                self._record()
                self._answer()

            def do_POST(self):
                self._record()
                self._answer()

            def _answer(self):
                if outer.mode == "sse":
                    self.send_response(200)
                    self.send_header("Content-Type", "text/event-stream")
                    self.send_header("Transfer-Encoding", "chunked")
                    self.end_headers()
                    for chunk, delay in ((b"chunk-one\n\n", 0.0),
                                         (b"chunk-two\n\n", outer.chunk_delay_s)):
                        if delay:
                            time.sleep(delay)
                        self.wfile.write(b"%x\r\n" % len(chunk) + chunk + b"\r\n")
                        self.wfile.flush()
                    self.wfile.write(b"0\r\n\r\n")
                    self.wfile.flush()
                else:
                    body = json.dumps({"ok": True}).encode()
                    self.send_response(200)
                    self.send_header("Content-Type", "application/json")
                    self.send_header("Content-Length", str(len(body)))
                    self.end_headers()
                    self.wfile.write(body)

            def log_message(self, *args):
                pass

        self._server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.port = self._server.server_address[1]
        threading.Thread(target=self._server.serve_forever, daemon=True).start()

    @property
    def url(self) -> str:
        return f"http://127.0.0.1:{self.port}"

    def stop(self):
        self._server.shutdown()


class TokenProxy:
    """One launched proxy process with its own stubs and credential files."""

    def __init__(
        self,
        *,
        keycloak: KeycloakStub | None = None,
        upstream: UpstreamStub | None = None,
        margin_s: str = "30",
        expires_in: int = 300,
        drop_env: tuple[str, ...] = (),
        ready_required: bool = True,
    ):
        self.keycloak = keycloak or KeycloakStub(expires_in=expires_in)
        self.upstream = upstream or UpstreamStub()
        self._tmp = Path(tempfile.mkdtemp(prefix="token-proxy-", dir="/tmp/opencode"))
        self.client_id_file = self._tmp / "client_id"
        self.client_secret_file = self._tmp / "client_secret"
        self.client_id_file.write_text("openchamber-dev")
        self.client_secret_file.write_text(f"cs-{pysecrets.token_hex(16)}")
        self.port = _free_port()
        env = dict(os.environ)
        env.update({
            "PYTHONPATH": str(CONTAINER_DIR),
            "TOKEN_URL": self.keycloak.url,
            "UPSTREAM_URL": self.upstream.url,
            "LISTEN_PORT": str(self.port),
            "CLIENT_ID_FILE": str(self.client_id_file),
            "CLIENT_SECRET_FILE": str(self.client_secret_file),
            "REFRESH_MARGIN_S": margin_s,
        })
        for k in drop_env:
            env.pop(k, None)
        self._proc = subprocess.Popen(
            [sys.executable, "-m", PACKAGE],
            cwd=str(CONTAINER_DIR), env=env,
            stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        )
        self._stdout_chunks: list[str] = []
        self._stderr_chunks: list[str] = []
        threading.Thread(target=self._drain, daemon=True).start()
        if ready_required and not self._wait_ready(timeout_s=20.0):
            self.close()
            pytest.fail(
                "the token proxy did not become ready — the launch contract "
                "is not met (stdout/stderr below)", pytrace=False,
            )

    def _drain(self):
        def drain(stream, sink):
            for line in stream:
                sink.append(line)

        threading.Thread(target=drain, args=(self._proc.stdout, self._stdout_chunks), daemon=True).start()
        threading.Thread(target=drain, args=(self._proc.stderr, self._stderr_chunks), daemon=True).start()

    @property
    def base_url(self) -> str:
        return f"http://127.0.0.1:{self.port}"

    @property
    def logs(self) -> str:
        return "".join(self._stdout_chunks + self._stderr_chunks)

    def _wait_ready(self, timeout_s: float) -> bool:
        deadline = time.monotonic() + timeout_s
        while time.monotonic() < deadline:
            if self._proc.poll() is not None:
                return False
            try:
                with urllib.request.urlopen(f"{self.base_url}/healthz", timeout=2) as r:
                    if r.status == 200:
                        return True
            except Exception:
                time.sleep(0.25)
        return False

    def request(self, path: str = "/mcp", *, headers: dict | None = None,
                timeout: float = 15.0):
        req = urllib.request.Request(f"{self.base_url}{path}", method="GET")
        for k, v in (headers or {}).items():
            req.add_header(k, v)
        try:
            with urllib.request.urlopen(req, timeout=timeout) as r:
                return r.status, r.read().decode("utf-8", "replace"), dict(r.headers)
        except urllib.error.HTTPError as e:
            return e.code, e.read().decode("utf-8", "replace"), dict(e.headers)

    def close(self):
        if self._proc.poll() is None:
            self._proc.terminate()
            try:
                self._proc.wait(timeout=10)
            except subprocess.TimeoutExpired:
                self._proc.kill()
        self.keycloak.stop()
        self.upstream.stop()
        shutil.rmtree(self._tmp, ignore_errors=True)


@pytest.fixture
def proxy():
    p = TokenProxy()
    yield p
    p.close()