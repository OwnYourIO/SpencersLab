# C04 AC7 — nothing in the code writes key material or the command's bytes
# to a log at any level below the declared result path: a private-key marker
# string never appears in captured logs across a denied, a timed-out and a
# successful call.
#
# Run per-directory: python3 -m pytest containers/warpgate-ssh-mcp/tests -q

from conftest import KEY_MARKER

CMD_MARKER = "ad252-cmd-bytes-marker-9f3a"


def _call(server, command):
    return server.client.call_tool("run_command", {"target": "target-a", "command": command})


def test_no_key_material_or_command_bytes_in_logs(server):
    server.stub.configure(exit_code=0, out="ok")
    _call(server, f"echo {CMD_MARKER}")
    logs = server.logs
    assert KEY_MARKER not in logs, "C04 AC7: the private-key marker appears in the logs"
    assert CMD_MARKER not in logs, (
        "C04 AC7: the command's bytes appear in the logs below the result path"
    )


def test_denied_call_keeps_logs_clean(server):
    server.stub.configure(exit_code=77)
    _call(server, f"echo {CMD_MARKER}")
    logs = server.logs
    assert KEY_MARKER not in logs, "C04 AC7: the key marker appears after a denied call"
    assert CMD_MARKER not in logs, "C04 AC7: the command bytes appear after a denied call"


def test_timed_out_call_keeps_logs_clean():
    from conftest import SshMcpServer
    short = SshMcpServer(timeout_s="2")
    try:
        short.stub.configure(exit_code=0, sleep="30")
        _call(short, f"echo {CMD_MARKER}")
        logs = short.logs
        assert KEY_MARKER not in logs, "C04 AC7: the key marker appears after a timed-out call"
        assert CMD_MARKER not in logs, "C04 AC7: the command bytes appear after a timed-out call"
    finally:
        short.close()
