# C04 AC5 + AC6 — the result contract against a stub ssh binary: exit 77/78/79
# each map to the do-not-retry statement, 0 returns stdout, any other code
# returns streams plus the code, and a child that outlives CALL_TIMEOUT_S is
# killed (the tool returns the timeout statement within the bounded window).
#
# Run per-directory: python3 -m pytest containers/warpgate-ssh-mcp/tests -q

import time

DENY_WORDS = ("denied", "not approved", "do not retry", "must not be retried")
FAIL_WORDS = ("approval path", "failed", "do not retry", "must not be retried")
TIMEOUT_WORDS = ("timed out", "timeout", "do not retry", "must not be retried")


def _text(result: dict) -> str:
    return "".join(c.get("text", "") for c in result.get("content", [])).lower()


def _call(server, command="uptime"):
    return server.client.call_tool("run_command", {"target": "target-a", "command": command})


def test_exit_77_maps_to_the_denial_statement(server):
    server.stub.configure(exit_code=77)
    result = _call(server)
    text = _text(result)
    assert any(w in text for w in DENY_WORDS), f"C04 AC6: exit 77 mapped to {text!r}"


def test_exit_78_maps_to_the_path_failure_statement(server):
    server.stub.configure(exit_code=78)
    text = _text(_call(server))
    assert any(w in text for w in FAIL_WORDS), f"C04 AC6: exit 78 mapped to {text!r}"


def test_exit_79_maps_to_the_timeout_statement(server):
    server.stub.configure(exit_code=79)
    text = _text(_call(server))
    assert any(w in text for w in TIMEOUT_WORDS), f"C04 AC6: exit 79 mapped to {text!r}"


def test_exit_0_returns_stdout(server):
    server.stub.configure(exit_code=0, out="hello-from-target")
    result = _call(server)
    text = "".join(c.get("text", "") for c in result.get("content", []))
    assert "hello-from-target" in text, f"C04 AC6: stdout did not surface: {text!r}"


def test_other_nonzero_returns_streams_and_code(server):
    server.stub.configure(exit_code=3, out="partial-output")
    result = _call(server)
    text = "".join(c.get("text", "") for c in result.get("content", []))
    assert "3" in text, f"C04 AC6: the exit code did not surface: {text!r}"
    assert "partial-output" in text, f"C04 AC6: the stream did not surface: {text!r}"


def test_call_timeout_kills_the_child():
    # No `server` fixture here: it binds the fixed :8080 and the short-timeout
    # server below binds the same port. The fixture's CALL_TIMEOUT_S is 30;
    # this fresh server carries the 2s one so the kill window stays bounded.
    from conftest import SshMcpServer
    short = SshMcpServer(timeout_s="2")
    try:
        short.stub.configure(exit_code=0, sleep="30")
        short.stub.reset()
        started = time.monotonic()
        result = short.client.call_tool("run_command", {"target": "target-a", "command": "sleep 30"},
                                       timeout=30)
        elapsed = time.monotonic() - started
        text = _text(result)
        assert any(w in text for w in TIMEOUT_WORDS), (
            f"C04 AC5: the timed-out call did not return the timeout statement: {text!r}"
        )
        assert elapsed < 15, (
            f"C04 AC5: the call took {elapsed:.1f}s — the 2s CALL_TIMEOUT_S was not enforced"
        )
    finally:
        short.close()
