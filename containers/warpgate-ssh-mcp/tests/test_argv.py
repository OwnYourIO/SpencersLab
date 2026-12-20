# C04 AC3 + AC4 — the argv is byte-for-byte the runbook's list (including
# ControlMaster=no / ControlPath=none, multiplexing forbidden by hard rule
# 5), the command rides as ONE argv element even with quotes, a pipe, $()
# and a newline, and an unknown target produces a tool error with zero
# spawns. The shell=True leg is a source scan over the package.
#
# Run per-directory: python3 -m pytest containers/warpgate-ssh-mcp/tests -q

from pathlib import Path

from conftest import CONTAINER_DIR, PACKAGE

# The runbook's argv (chunks/C04.md task list), with the two configuration
# legs (port, known-hosts path) filled from the fixture's fixed env. The
# program token is NOT part of the record: the stub `ssh` records "$@" (the
# arguments after the program), and the stub being the binary that ran is
# itself the proof the program is ssh.
EXPECTED_ARGV = [
    "-T", "-p", "2223",
    "-o", "BatchMode=yes",
    "-o", "ControlMaster=no",
    "-o", "ControlPath=none",
    "-o", "ForwardAgent=no",
    "-o", "StrictHostKeyChecking=yes",
    "mcp-dev:target-a@gpu-bastion.test",
    "--",
]
# The UserKnownHostsFile option sits between StrictHostKeyChecking and the
# target (the runbook's order); it is spliced in at comparison time.
KHOW = "-o UserKnownHostsFile={}"


def _result_text(result: dict) -> str:
    return "".join(c.get("text", "") for c in result.get("content", []))


def test_argv_is_byte_for_byte_the_runbook_list(server):
    server.stub.configure(exit_code=0, out="ok")
    server.stub.reset()
    result = server.client.call_tool("run_command", {"target": "target-a", "command": "uptime"})
    assert not result.get("isError"), f"the call errored: {result!r}"
    argv = server.stub.argv()
    assert argv, "the stub ssh never ran"
    # Index 12 of the post-program record is StrictHostKeyChecking=yes.
    want = EXPECTED_ARGV[:13] + [KHOW.format(server.known_hosts_path)] + EXPECTED_ARGV[13:]
    want.append("uptime")  # the command rides behind `--`
    assert argv == want, (
        "C04 AC4: the argv is not the runbook's list:\n"
        f"  got:  {argv}\n  want: {want}"
    )


def test_dangerous_command_rides_as_one_argv_element(server):
    evil = "echo 'a' | grep b && $(reboot)\nsecond line"
    server.stub.configure(exit_code=0, out="ok")
    server.stub.reset()
    result = server.client.call_tool("run_command", {"target": "target-a", "command": evil})
    assert not result.get("isError"), f"the call errored: {result!r}"
    argv = server.stub.argv()
    assert argv[-1] == evil, (
        f"C04 AC4: the command did not arrive as one argv element: {argv[-1]!r}"
    )
    assert "--" in argv and argv.index("--") == len(argv) - 2, (
        f"C04 AC4: the command does not sit behind `--`: {argv!r}"
    )


def test_unknown_target_spawns_nothing(server):
    server.stub.reset()
    result = server.client.call_tool("run_command", {"target": "not-allowed", "command": "uptime"})
    text = _result_text(result).lower()
    refused = result.get("isError") or any(w in text for w in ("error", "not allowed", "allowlist", "unknown"))
    assert refused, f"C04 AC3: an unknown target was not refused: {result!r}"
    assert not server.stub.argv_file.exists(), (
        "C04 AC3: an unknown target still spawned ssh — the allowlist check is not before the spawn"
    )


def test_no_shell_true_anywhere_in_the_package():
    pkg = CONTAINER_DIR / PACKAGE
    sources = [p for p in pkg.rglob("*.py") if "test" not in p.parts]
    assert sources, f"the package {PACKAGE} carries no python sources"
    for p in sources:
        assert "shell=True" not in p.read_text(), (
            f"C04 AC4: {p.name} passes shell=True — every ssh invocation is one argv list"
        )


def test_no_multiplexing_spellings_in_the_package():
    pkg = CONTAINER_DIR / PACKAGE
    for p in [q for q in pkg.rglob("*.py") if "test" not in q.parts]:
        text = p.read_text()
        assert "ControlMaster=auto" not in text and "ControlMaster=yes" not in text, (
            f"C04 hard rule 5: {p.name} enables multiplexing"
        )
