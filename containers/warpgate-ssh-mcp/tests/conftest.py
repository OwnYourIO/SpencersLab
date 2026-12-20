# Harness for the C04 SSH-MCP contract (containers/warpgate-ssh-mcp).
#
# The server is driven BLACK-BOX over the MCP streamable-http protocol it
# must serve (the chunk pins the transport, port 8080 and the two-tool
# surface; C11/C12 pin the endpoint path `/mcp`). No server module is
# imported, so dev owns the package layout beyond the launch contract
# pinned here:
#
#   entry:   python3 -m warpgate_ssh_mcp   (cwd = the container dir;
#            falls back to python3 -m warpgate_ssh_mcp.server)
#   env:     WARPGATE_HOST, WARPGATE_PORT (required, no default),
#            WARPGATE_USER, TARGET_ALLOWLIST (comma list), SSH_KEY_PATH,
#            KNOWN_HOSTS_PATH, CALL_TIMEOUT_S — the C04 roster
#   bind:    streamable-http on :8080, endpoint /mcp
#
# The ssh leg is a stub binary named `ssh` placed first on the server's
# PATH: it records the argv it was handed to a file, honours a config file
# the test writes per call (exit code, sleep, stdout), and so doubles as
# the spawn spy (AC3) and the argv witness (AC4).
#
# AC trace: tool surface AC2, argv AC3/AC4, results AC5/AC6, secrets AC7,
# image AC8.
#
# Run per-directory: python3 -m pytest containers/warpgate-ssh-mcp/tests -q

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading
import time
import urllib.error
import urllib.request
from pathlib import Path

import pytest

TESTS_DIR = Path(__file__).resolve().parent
CONTAINER_DIR = TESTS_DIR.parent
PACKAGE = "warpgate_ssh_mcp"
BASE = "http://127.0.0.1:8080/mcp"

KEY_MARKER = "AD252-TEST-KEY-MARKER-not-a-real-key"


def _package_ready() -> bool:
    return (CONTAINER_DIR / PACKAGE / "__init__.py").is_file()


@pytest.fixture(scope="session", autouse=True)
def _package_gate():
    if not _package_ready():
        pytest.fail(
            f"{CONTAINER_DIR / PACKAGE} absent — C04 has not landed yet "
            "(designed-red: agent-test authored this contract before dev; run C04 first)",
            pytrace=False,
        )


class StubSsh:
    """The stub `ssh` binary + its record/config files."""

    # .format() template: \\n / \\0 stay literal backslash sequences for bash
    # printf, ${{...}} escapes the shell parameter expansion. The argv
    # recorder is NUL-delimited so a command containing a newline survives as
    # one element (a newline-delimited record would split it).
    _SCRIPT = """#!/usr/bin/env bash
[ -f "{config}" ] && . "{config}"
printf '%s\\0' "$@" > "{argv}"
[ -n "$STUB_OUT" ] && printf '%s\\n' "$STUB_OUT"
[ -n "$STUB_SLEEP" ] && sleep "$STUB_SLEEP"
exit "${{STUB_EXIT_CODE:-0}}"
"""

    def __init__(self, tmp: Path):
        self.bin_dir = tmp / "bin"
        self.bin_dir.mkdir(parents=True)
        self.argv_file = tmp / "argv.txt"
        self.config_file = tmp / "stub.config"
        self.config_file.write_text("")
        script = self.bin_dir / "ssh"
        script.write_text(
            self._SCRIPT.format(config=self.config_file, argv=self.argv_file)
        )
        script.chmod(0o755)

    def configure(self, *, exit_code: int = 0, sleep: str = "", out: str = ""):
        self.config_file.write_text(
            f'STUB_EXIT_CODE="{exit_code}"\nSTUB_SLEEP="{sleep}"\nSTUB_OUT="{out}"\n'
        )

    def reset(self):
        """Clear the spawn witness: a missing argv file after a call means
        the stub never ran (the AC3 spawn-spy assertion)."""
        self.argv_file.unlink(missing_ok=True)

    def argv(self) -> list[str]:
        if not self.argv_file.exists():
            return []
        raw = self.argv_file.read_bytes()
        parts = raw.split(b"\0")
        if parts and parts[-1] == b"":
            parts.pop()  # the trailing NUL is the record separator, not an arg
        return [p.decode("utf-8", "replace") for p in parts]


class McpClient:
    """Minimal streamable-http MCP client (initialize -> tools/list/call)."""

    def __init__(self):
        self.session_id: str | None = None

    def _post(self, payload: dict, timeout: float = 30.0) -> dict | None:
        data = json.dumps(payload).encode()
        req = urllib.request.Request(BASE, data=data, method="POST")
        req.add_header("Content-Type", "application/json")
        req.add_header("Accept", "application/json, text/event-stream")
        if self.session_id:
            req.add_header("Mcp-Session-Id", self.session_id)
        try:
            with urllib.request.urlopen(req, timeout=timeout) as r:
                sid = r.headers.get("Mcp-Session-Id")
                if sid:
                    self.session_id = sid
                body = r.read().decode("utf-8", "replace")
                ctype = r.headers.get("Content-Type", "")
                if "text/event-stream" in ctype:
                    for line in body.splitlines():
                        if line.startswith("data:"):
                            return json.loads(line[5:].strip())
                    return None
                return json.loads(body) if body.strip() else None
        except urllib.error.HTTPError as e:
            body = e.read().decode("utf-8", "replace")
            return {"__error__": e.code, "body": body}

    def initialize(self):
        resp = self._post(
            {
                "jsonrpc": "2.0",
                "id": 1,
                "method": "initialize",
                "params": {
                    "protocolVersion": "2025-03-26",
                    "capabilities": {},
                    "clientInfo": {"name": "ad252-tests", "version": "0"},
                },
            }
        )
        assert resp and "__error__" not in resp, f"initialize failed: {resp!r}"
        self._post({"jsonrpc": "2.0", "method": "notifications/initialized"})

    def tools_list(self) -> list[str]:
        resp = self._post({"jsonrpc": "2.0", "id": 2, "method": "tools/list"})
        assert resp and "__error__" not in resp, f"tools/list failed: {resp!r}"
        tools = (resp.get("result") or {}).get("tools") or []
        return sorted(t.get("name") for t in tools)

    def call_tool(self, name: str, args: dict, timeout: float = 30.0) -> dict:
        resp = self._post(
            {
                "jsonrpc": "2.0",
                "id": 3,
                "method": "tools/call",
                "params": {"name": name, "arguments": args},
            },
            timeout=timeout,
        )
        assert resp and "__error__" not in resp, f"tools/call {name} failed: {resp!r}"
        return resp.get("result") or {}


class SshMcpServer:
    """One launched server process with its stub ssh on PATH."""

    def __init__(
        self,
        *,
        allowlist: str = "target-a,target-b",
        timeout_s: str = "30",
        extra_env: dict | None = None,
    ):
        self._tmp = Path(tempfile.mkdtemp(prefix="ssh-mcp-", dir="/tmp/opencode"))
        self.stub = StubSsh(self._tmp)
        key = self._tmp / "id_ed25519"
        key.write_text(f"# {KEY_MARKER}\nnot-a-real-private-key\n")
        known = self._tmp / "known_hosts"
        known.write_text("gpu-bastion.test ssh-ed25519 AAAA-test-fixture\n")
        env = dict(os.environ)
        env.update(
            {
                "PYTHONPATH": str(CONTAINER_DIR),
                "PATH": f"{self.stub.bin_dir}:{env.get('PATH', '')}",
                "WARPGATE_HOST": "gpu-bastion.test",
                "WARPGATE_PORT": "2223",
                "WARPGATE_USER": "mcp-dev",
                "TARGET_ALLOWLIST": allowlist,
                "SSH_KEY_PATH": str(key),
                "KNOWN_HOSTS_PATH": str(known),
                "CALL_TIMEOUT_S": timeout_s,
            }
        )
        self.known_hosts_path = str(known)
        if extra_env:
            env.update(extra_env)
        self._proc = None
        self._stderr_chunks: list[str] = []
        self._stderr_done = threading.Event()
        for mod in (PACKAGE, f"{PACKAGE}.server"):
            proc = subprocess.Popen(
                [sys.executable, "-m", mod],
                cwd=str(CONTAINER_DIR),
                env=env,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                text=True,
            )
            self._proc = proc
            # The stderr reader thread owns the pipe for the process's whole
            # life: a blocking read() here would wait for an EOF that never
            # comes while the server runs (the AC7 log legs read `logs`
            # against a live process).
            threading.Thread(target=self._drain_stderr, args=(proc,),
                             daemon=True).start()
            ok, err = self._wait_ready(proc)
            if ok:
                break
            proc.terminate()
            try:
                proc.wait(timeout=10)
            except subprocess.TimeoutExpired:
                proc.kill()
            self._proc = None
            if "ModuleNotFoundError" in err or "No module named" in err:
                pytest.skip(
                    f"the server's dependencies are not installed in this session "
                    f"({mod}: {err.strip().splitlines()[-1] if err.strip() else '?'}) — "
                    "run: python3 -m pip install -e containers/warpgate-ssh-mcp",
                    allow_module_level=False,
                )
        if self._proc is None:
            pytest.fail(
                "the SSH MCP server did not become ready under either entry "
                f"({PACKAGE} / {PACKAGE}.server) — the launch contract is not met",
                pytrace=False,
            )
        self.client = McpClient()
        self.client.initialize()

    def _drain_stderr(self, proc: subprocess.Popen):
        stream = proc.stderr
        if stream is None:
            self._stderr_done.set()
            return
        try:
            while True:
                line = stream.readline()
                if not line:
                    break
                self._stderr_chunks.append(line)
        except ValueError:
            pass  # the pipe closed at teardown — the drain is done
        finally:
            self._stderr_done.set()

    def _wait_ready(self, proc: subprocess.Popen, timeout_s: float = 25.0) -> tuple[bool, str]:
        deadline = time.monotonic() + timeout_s
        while time.monotonic() < deadline:
            if proc.poll() is not None:
                self._stderr_done.wait(timeout=5)
                return False, "".join(self._stderr_chunks)
            try:
                client = McpClient()
                client.initialize()
                client.tools_list()
                return True, "".join(self._stderr_chunks)
            except Exception:
                time.sleep(0.3)
        return False, "readiness timeout"

    @property
    def logs(self) -> str:
        return "".join(self._stderr_chunks)

    def close(self):
        if self._proc is not None:
            self._proc.terminate()
            try:
                self._proc.wait(timeout=10)
            except subprocess.TimeoutExpired:
                self._proc.kill()
        shutil.rmtree(self._tmp, ignore_errors=True)


@pytest.fixture
def server():
    s = SshMcpServer()
    yield s
    s.close()


@pytest.fixture
def empty_allowlist_server():
    s = SshMcpServer(allowlist="")
    yield s
    s.close()
