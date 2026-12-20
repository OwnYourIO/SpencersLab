"""The MCP server: streamable-http on :8080 at /mcp, exposing exactly two tools.

ToolHive carries the MCP session; nothing here keeps ssh state between calls —
each ``run_command`` is one fresh ssh process, one approval, no reuse. The server
holds one capability and no more: the Warpgate service user's key, mounted at
runtime. It has no approval, tunnel, file or credential tool, so an agent cannot
answer its own pending approval through this surface.
"""

from __future__ import annotations

import logging

from mcp.server.mcpserver import MCPServer
from mcp.server.mcpserver.exceptions import ToolError

from .config import Config, load_config
from .ssh_exec import prepare_ssh_env, run_remote

# Kept at WARNING so no tool argument (which carries the command bytes) is ever
# logged at a level the server actually emits. The command and the key reach the
# caller only through the declared result path.
logging.getLogger("mcp").setLevel(logging.WARNING)

mcp = MCPServer(
    "warpgate-ssh-mcp",
    instructions=(
        "Run a single command on one allowlisted Warpgate target and list the "
        "targets. A denied, failed or timed-out approval is final: do not retry "
        "or rephrase the command."
    ),
    log_level="WARNING",
)

# Filled by main() before the server accepts a request; the tools read them at call time.
_cfg: Config | None = None
_env: dict[str, str] | None = None


@mcp.tool()
def list_targets() -> str:
    """Return the configured target allowlist and nothing else."""
    assert _cfg is not None
    if not _cfg.allowlist:
        return "No targets are configured; every command is refused."
    return "\n".join(_cfg.allowlist)


@mcp.tool()
async def run_command(target: str, command: str) -> str:
    """Run ``command`` on ``target`` through Warpgate and return the outcome.

    ``target`` must be on the allowlist. The Warpgate host, port and user are fixed
    in configuration and are not arguments, so a caller can choose the target but
    never the endpoint.
    """
    assert _cfg is not None and _env is not None
    # The allowlist gate runs before any process is spawned; an unknown target, or
    # an empty allowlist, refuses without touching ssh.
    if target not in _cfg.allowlist:
        raise ToolError(
            f"target {target!r} is not in the allowlist; the command was not run"
        )
    return await run_remote(_cfg, _env, target, command)


def main() -> None:
    global _cfg, _env
    _cfg = load_config()
    _env = prepare_ssh_env(_cfg)
    # host 0.0.0.0 so the pod serves the cluster network, not just loopback; the
    # endpoint stays cluster-internal (C11 keeps it noIngress).
    mcp.run(
        "streamable-http",
        host="0.0.0.0",
        port=8080,
        streamable_http_path="/mcp",
        stateless_http=True,
    )


if __name__ == "__main__":
    main()
