# Harness for the C03 approval-service contract (containers/warpgate-approvals).
#
# The service is driven BLACK-BOX: the suite launches the container's entry
# point as a subprocess and speaks its pinned HTTP contract (the four
# endpoints + /health, the env roster, the ntfy publish shape) over urllib.
# No service module is imported, so dev owns the package layout beyond the
# launch contract pinned here:
#
#   entry:   python3 -m warpgate_approvals   (cwd = the container dir;
#            falls back to python3 -m warpgate_approvals.server)
#   env:     NTFY_BASE_URL, NTFY_PUBLISH_TOKEN, TOPIC_DEV, TOPIC_ADMIN,
#            REQUEST_TTL_S, HOST_TOKEN_DIR (one file per host, named
#            <host>.token) — the C03 roster, nothing else
#   bind:    plain HTTP on :8080 (the chunk pins EXPOSE 8080 and "the
#            service binds plain HTTP on the pod network")
#
# The ntfy leg is a stub HTTP server that records publishes (topic = the
# request path) and can be set to fail (error status / 500) or to be
# connection-refused (a port nothing listens on) — AC2's three failure modes.
#
# AC trace: lifecycle AC1, fail-closed AC2, host binding AC1 cross-host,
# rendering/secrets AC3+AC4, surface/limits AC5+AC6.
#
# Run per-directory: python3 -m pytest containers/warpgate-approvals/tests -q

from __future__ import annotations

import hashlib
import json
import os
import re
import secrets as pysecrets
import shutil
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

import pytest

TESTS_DIR = Path(__file__).resolve().parent
CONTAINER_DIR = TESTS_DIR.parent
PACKAGE = "warpgate_approvals"
BASE_URL = "http://127.0.0.1:8080"

HOSTS = ("vm-a", "vm-b", "vm-c")


def _package_ready() -> bool:
    return (CONTAINER_DIR / PACKAGE / "__init__.py").is_file()


@pytest.fixture(scope="session", autouse=True)
def _package_gate():
    if not _package_ready():
        pytest.fail(
            f"{CONTAINER_DIR / PACKAGE} absent — C03 has not landed yet "
            "(designed-red: agent-test authored this contract before dev; run C03 first)",
            pytrace=False,
        )


class NtfyStub:
    """Records publishes; `mode` selects the failure behaviour."""

    def __init__(self):
        self.mode = "ok"  # ok | error | server_error
        self.published: list[dict] = []
        outer = self

        class Handler(BaseHTTPRequestHandler):
            def do_POST(self):
                length = int(self.headers.get("Content-Length") or 0)
                body = self.rfile.read(length).decode("utf-8", "replace")
                outer.published.append(
                    {
                        "topic": self.path.lstrip("/"),
                        "headers": dict(self.headers),
                        "body": body,
                    }
                )
                if outer.mode == "error":
                    self.send_response(403)
                elif outer.mode == "server_error":
                    self.send_response(500)
                else:
                    self.send_response(200)
                self.send_header("Content-Length", "0")
                self.end_headers()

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


class ApprovalServer:
    """One launched service process with its own stub ntfy + token dir."""

    def __init__(
        self,
        *,
        ntfy_url: str | None = None,
        ttl_s: str = "3",
        stub: NtfyStub | None = None,
    ):
        self.stub = stub or NtfyStub()
        if ntfy_url is None:
            ntfy_url = self.stub.url
        import tempfile

        self._tmp = tempfile.mkdtemp(prefix="approvals-hosts-", dir="/tmp/opencode")
        self.token_dir = Path(self._tmp) / "hosts"
        self.token_dir.mkdir()
        self.tokens = {h: f"tok-{h}-{pysecrets.token_urlsafe(24)}" for h in HOSTS}
        for h, tok in self.tokens.items():
            (self.token_dir / f"{h}.token").write_text(tok)
        env = dict(os.environ)
        env.update(
            {
                "PYTHONPATH": str(CONTAINER_DIR),
                "NTFY_BASE_URL": ntfy_url,
                "NTFY_PUBLISH_TOKEN": "stub-publish-token",
                "TOPIC_DEV": "warpgate-dev-approvals",
                "TOPIC_ADMIN": "warpgate-admin-approvals",
                "REQUEST_TTL_S": ttl_s,
                "HOST_TOKEN_DIR": str(self.token_dir),
            }
        )
        self._proc = None
        for mod in (PACKAGE, f"{PACKAGE}.server"):
            cmd = [sys.executable, "-m", mod]
            proc = subprocess.Popen(
                cmd,
                cwd=str(CONTAINER_DIR),
                env=env,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                text=True,
            )
            self._proc = proc
            self._mod = mod
            if self._wait_health(proc):
                break
            proc.terminate()
            proc.wait(timeout=10)
            self._proc = None
        if self._proc is None:
            pytest.fail(
                "the approval service did not become healthy under either entry "
                f"({PACKAGE} / {PACKAGE}.server) — the launch contract is not met",
                pytrace=False,
            )
        self._stderr_chunks: list[str] = []
        threading.Thread(target=self._drain, daemon=True).start()

    def _drain(self):
        stderr = self._proc.stderr
        if stderr is None:
            return
        while True:
            try:
                line = stderr.readline()
            except ValueError:
                break  # the pipe closed at teardown — the drain is done
            if not line:
                break
            self._stderr_chunks.append(line)

    @property
    def logs(self) -> str:
        return "".join(self._stderr_chunks)

    @staticmethod
    def _wait_health(proc: subprocess.Popen, timeout_s: float = 20.0) -> bool:
        deadline = time.monotonic() + timeout_s
        while time.monotonic() < deadline:
            if proc.poll() is not None:
                return False
            try:
                with urllib.request.urlopen(f"{BASE_URL}/health", timeout=2) as r:
                    if r.status == 200:
                        return True
            except Exception:
                time.sleep(0.25)
        return False

    def request(
        self,
        method: str,
        path: str,
        *,
        token: str | None = None,
        body: dict | None = None,
        timeout: float = 15.0,
    ):
        url = f"{BASE_URL}{path}"
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(url, data=data, method=method)
        if token is not None:
            req.add_header("Authorization", f"Bearer {token}")
        if data is not None:
            req.add_header("Content-Type", "application/json")
        try:
            with urllib.request.urlopen(req, timeout=timeout) as r:
                return r.status, r.read().decode("utf-8", "replace")
        except urllib.error.HTTPError as e:
            return e.code, e.read().decode("utf-8", "replace")

    def close(self):
        if self._proc is not None:
            self._proc.terminate()
            try:
                self._proc.wait(timeout=10)
            except subprocess.TimeoutExpired:
                self._proc.kill()
        self.stub.stop()
        shutil.rmtree(self._tmp, ignore_errors=True)


def create_request(
    server: ApprovalServer,
    host: str,
    user: str,
    command: str,
    sha256: str | None = None,
) -> tuple[int, dict]:
    body = {
        "host": host,
        "user": user,
        "command": command,
        "sha256": sha256
        if sha256 is not None
        else hashlib.sha256(command.encode()).hexdigest(),
        "source_ip": "10.0.22.205",
    }
    status, text = server.request(
        "POST", "/v1/requests", token=server.tokens[host], body=body
    )
    try:
        parsed = json.loads(text) if text else {}
    except ValueError:
        parsed = {}
    return status, parsed


def poll(server: ApprovalServer, host: str, rid: str, wait: str = "1"):
    return server.request(
        "GET", f"/v1/requests/{rid}?wait={wait}", token=server.tokens[host]
    )


def decision_tokens(publish: dict) -> dict[str, str]:
    """Parse the approve/deny tokens out of a recorded ntfy publish's Actions
    header (ntfy action syntax: `; `-separated actions, each `label, url,
    field=value, …`; the token rides the JSON body)."""
    actions = publish["headers"].get("Actions", "")
    out: dict[str, str] = {}
    for action in actions.split(";"):
        label_m = re.search(r"(Approve|Deny)", action)
        token_m = re.search(
            r"[\"']?(?:token|approval_token)[\"']?\s*[:=]\s*[\"']?([A-Za-z0-9_-]{32,})",
            action,
        )
        if not token_m:
            token_m = re.search(r"([A-Za-z0-9_-]{40,})", action.split("body=", 1)[-1])
        if label_m and token_m:
            out[label_m.group(1).lower()] = token_m.group(1)
    return out


def last_publish_for(server: ApprovalServer, topic: str) -> dict:
    matches = [p for p in server.stub.published if p["topic"] == topic]
    assert matches, (
        f"no publish recorded for topic {topic!r} (got {[p['topic'] for p in server.stub.published]})"
    )
    return matches[-1]


@pytest.fixture
def server():
    s = ApprovalServer()
    yield s
    s.close()


@pytest.fixture
def dead_ntfy_server():
    """A server whose ntfy base URL is a port nothing listens on."""
    import socket

    with socket.socket() as sk:
        sk.bind(("127.0.0.1", 0))
        dead_port = sk.getsockname()[1]
    s = ApprovalServer(ntfy_url=f"http://127.0.0.1:{dead_port}")
    yield s
    s.close()
