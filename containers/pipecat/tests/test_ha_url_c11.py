# feat-voice-pipecat-ha C11 — HA MCP URL env-configurable, no :8123
# (chunks/C11.md AC1/AC2/AC4/AC5).
#
# Static only: pipecat is not installed in this session, so the arms
# parse bot.py (AST + text) instead of importing it. The dead-port
# fix is a deploy-time fact — the dev Traefik ingress terminates TLS
# on 443 — so the pins assert the no-port defaults and the env read,
# never a live probe.

from __future__ import annotations

import ast
from pathlib import Path

import pytest

CONTAINER_DIR = Path(__file__).resolve().parent.parent  # containers/pipecat
BOT = CONTAINER_DIR / "bot.py"

EXPECTED = {
    "HA_MCP_URL": "https://home-assistant.scifi.farm/api/mcp",
    "HA_TOKEN_ENDPOINT": "https://home-assistant.scifi.farm/auth/token",
}


def _source() -> str:
    assert BOT.is_file(), (
        "containers/pipecat/bot.py missing — C11 has not landed the bot")
    return BOT.read_text()


def _tree(source: str) -> ast.AST:
    try:
        return ast.parse(source)
    except SyntaxError as exc:
        pytest.fail(f"C11: bot.py does not parse: {exc}")


def _env_reads(tree: ast.AST) -> dict[str, str]:
    """Module-level NAME = os.getenv("NAME", default) assignments."""
    reads: dict[str, str] = {}
    for node in tree.body:
        if not isinstance(node, ast.Assign) or len(node.targets) != 1:
            continue
        target = node.targets[0]
        if not isinstance(target, ast.Name):
            continue
        value = node.value
        if not (
            isinstance(value, ast.Call)
            and isinstance(value.func, ast.Attribute)
            and value.func.attr == "getenv"
            and isinstance(value.func.value, ast.Name)
            and value.func.value.id == "os"
            and len(value.args) == 2
            and all(isinstance(arg, ast.Constant) for arg in value.args)
        ):
            continue
        reads[target.id] = value.args[1].value
        assert value.args[0].value == target.id, (
            f"C11: {target.id} reads os.getenv({value.args[0].value!r}, ...) — "
            "the env name must match the constant name")
    return reads


def test_no_dead_8123_port_survives_in_bot_py():
    """C11 AC1: no :8123 literal anywhere in bot.py — the public HA
    host is reached through the Traefik ingress on 443."""
    assert ":8123" not in _source(), (
        "C11 AC1: :8123 survives in bot.py — nothing listens on 8123 "
        "at the public host")


def test_both_ha_urls_are_env_reads_with_no_port_defaults():
    """C11 AC2/AC4: HA_MCP_URL and HA_TOKEN_ENDPOINT are
    os.getenv reads (env override honored) whose defaults are the
    no-port URLs."""
    reads = _env_reads(_tree(_source()))
    for name, default in EXPECTED.items():
        assert reads.get(name) == default, (
            f"C11 AC2: {name} is {reads.get(name)!r}, want os.getenv "
            f"read with default {default!r}")
        assert ":8123" not in default, f"C11: {name} default carries :8123"


def test_consumers_use_the_module_constants_unchanged():
    """C11 AC5: ha_mcp_server_params still dials HA_MCP_URL and
    HAOAuthPKCEAuth._refresh still posts to HA_TOKEN_ENDPOINT — only
    the definition changed, not the consumers."""
    source = _source()
    assert "url=HA_MCP_URL" in source, (
        "C11 AC5: ha_mcp_server_params no longer dials HA_MCP_URL")
    assert "HA_TOKEN_ENDPOINT" in source and "httpx.post" in source, (
        "C11 AC5: HAOAuthPKCEAuth._refresh no longer posts to "
        "HA_TOKEN_ENDPOINT")


def test_bearer_first_pkce_fallback_shapes_still_present():
    """C11 AC5: the auth-unchanged pin — Bearer long-lived token
    (HA_TOKEN) first, OAuth PKCE fallback, on the same HA client."""
    source = _source()
    assert "HA_TOKEN" in source and "Bearer" in source, (
        "C11 AC5: Bearer long-lived-token (HA_TOKEN) shape missing")
    assert "PKCE" in source or "pkce" in source or "OAuth" in source, (
        "C11 AC5: OAuth PKCE fallback shape missing")
    assert "StreamableHttpParameters" in source, (
        "C11 AC5: streamable HTTP MCP parameters missing")
