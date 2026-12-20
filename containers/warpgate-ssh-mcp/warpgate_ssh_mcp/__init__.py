"""AD-252 SSH-exec MCP server.

Two tools — ``run_command(target, command)`` and ``list_targets()`` — that each
spawn exactly one OpenSSH client against one fixed Warpgate endpoint. The host,
port and user are configuration, never tool arguments, so the agent can pick a
target from the allowlist but can never redirect the connection.
"""
