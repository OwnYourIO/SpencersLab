# C04 AC2 — the tool surface is exactly run_command and list_targets, and
# the allowlist fails CLOSED: an empty allowlist refuses everything rather
# than allowing everything (the fail-open class this repo has already been
# bitten by — the forgejo-mcp allow-list note in services/gpu/prod/values.yaml).
#
# Run per-directory: python3 -m pytest containers/warpgate-ssh-mcp/tests -q

from conftest import SshMcpServer


def test_tools_list_is_exactly_two(server):
    names = server.client.tools_list()
    assert names == ["list_targets", "run_command"], (
        f"C04 AC2: tools/list exposes {names!r}, want exactly run_command + list_targets"
    )


def test_tools_list_is_stable_across_calls(server):
    first = server.client.tools_list()
    second = server.client.tools_list()
    assert first == second, "C04 AC2: the tool registry is not stable between tools/list calls"


def test_list_targets_returns_the_allowlist(server):
    result = server.client.call_tool("list_targets", {})
    text = "".join(c.get("text", "") for c in result.get("content", []))
    for target in ("target-a", "target-b"):
        assert target in text, f"C04 AC2: list_targets does not return {target!r}: {text!r}"


def test_empty_allowlist_refuses_everything(empty_allowlist_server):
    s = empty_allowlist_server
    s.stub.reset()
    result = s.client.call_tool("run_command", {"target": "target-a", "command": "uptime"})
    text = "".join(c.get("text", "") for c in result.get("content", [])).lower()
    refused = result.get("isError") or any(w in text for w in ("error", "not allowed", "refus", "denied"))
    assert refused, f"C04 AC2: an empty allowlist allowed a run: {result!r}"
    assert not s.stub.argv_file.exists(), (
        "C04 AC2: an empty allowlist still spawned ssh — the allowlist is fail-open"
    )
