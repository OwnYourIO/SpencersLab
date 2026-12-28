# feat-voice-pipecat-ha C04 — HA voice runbook parity
# (chunks/C04.md AC1/AC3; agent-test, 2026-12-23).
#
# The runbook (.agents/notes/ha-voice-runbook.md) is the owner-side
# record of the decided shape; this suite pins its facts so drift
# reddens instead of silently diverging from bot.py. Every arm is
# DESIGNED-RED until dev writes the runbook (and, for the bot arm,
# until C03's bot.py exists). No live cluster is probed here: the
# reachability/auth smoke outcomes are deploy-side records in the
# chunk's RESULT/review notes, never a test assertion.

from __future__ import annotations

import re
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
RUNBOOK = REPO_ROOT / ".agents" / "notes" / "ha-voice-runbook.md"
BOT = REPO_ROOT / "containers" / "pipecat" / "bot.py"


def _runbook_text() -> str:
    assert RUNBOOK.is_file(), (
        ".agents/notes/ha-voice-runbook.md missing — C04 has not "
        "written the owner-side HA voice runbook")
    return RUNBOOK.read_text()


def test_runbook_names_the_decided_endpoint_and_mcp_path():
    """C04 AC3 / Q2, re-pinned by C11: the LAN host
    home-assistant.scifi.farm with no port (the dev Traefik
    ingress terminates TLS on 443) and the Streamable HTTP MCP
    path /api/mcp."""
    text = _runbook_text()
    assert "home-assistant.scifi.farm" in text, (
        "C04: runbook never names the decided HA host home-assistant.scifi.farm")
    assert "home-assistant.scifi.farm:8123" not in text, (
        "C11: runbook still steers to the dead :8123 public port")
    assert "https://home-assistant.scifi.farm/api/mcp" in text, (
        "C11: runbook never names the no-port MCP endpoint")
    assert "443" in text, (
        "C11: runbook must note the dev Traefik ingress terminates TLS on 443")
    assert "/api/mcp" in text, "C04: runbook never names the MCP path /api/mcp"
    assert "Streamable" in text or "streamable" in text.lower(), (
        "C04: runbook must name the Streamable HTTP MCP transport")


def test_runbook_names_bearer_first_with_oauth_pkce_fallback():
    """C04 AC3 / Q3: Bearer long-lived token (HA_TOKEN) first,
    OAuth 2.0 PKCE fallback if rejected — the same two shapes
    bot.py's MCPClient carries."""
    text = _runbook_text()
    low = text.lower()
    assert "bearer" in low and "ha_token" in low, (
        "C04 Q3: runbook must name the Bearer long-lived-token (HA_TOKEN) shape first")
    assert "oauth" in low and ("pkce" in low or "PKCE" in text), (
        "C04 Q3: runbook must name the OAuth 2.0 PKCE fallback shape")
    assert "long-lived" in low or "long lived" in low, (
        "C04 Q3: the Bearer shape must be the long-lived token, not a session cookie")


def test_runbook_names_the_listen_speak_groups():
    """C04 AC3: the renamed LiteLLM groups (C01) — Listen/Speak —
    not the pre-rename Voice/Speech names."""
    text = _runbook_text()
    assert "Listen" in text and "Speak" in text, (
        "C04: runbook never names the Listen/Speak groups")
    stale = [ln for ln in text.splitlines()
             if re.search(r"(?<!\w)(Voice|Speech)(?!\w)", ln)
             and "pre-rename" not in ln.lower()]
    assert not stale, (
        f"C04: pre-rename Voice/Speech names survive in the runbook: {stale} "
        "(only an explicit pre-rename note may mention them)")


def test_runbook_covers_the_four_owner_side_steps():
    """C04 AC1: the four owner-side UI steps — Wyoming Protocol
    integration add, LiteLLM conversation agent, Fallback Assist
    pipeline, MCP Server integration — plus where each credential
    is pasted, with no repo-side HA configuration claimed."""
    text = _runbook_text()
    low = text.lower()
    for needle, why in (
        ("wyoming", "the Wyoming Protocol integration add"),
        ("litellm", "the LiteLLM conversation agent"),
        ("fallback", "the Fallback Assist pipeline"),
        ("mcp", "the MCP Server integration"),
        ("assist", "the Assist pipeline wiring"),
    ):
        assert needle in low, f"C04 AC1: runbook never covers {why}"
    assert "owner" in low, "C04 AC1: runbook must mark the steps owner-side"
    assert "credential" in low or "paste" in low, (
        "C04 AC1: runbook must state where the owner pastes each credential")
    assert "owner-side" in low or "owner side" in low or "ui only" in low, (
        "C04 AC1: runbook must mark every step owner-side (HA config is "
        "owner-side UI only — no repo-side HA configuration exists)")


def test_runbook_names_the_legacy_sse_path_as_secondary():
    """C04 task 3(4): the legacy SSE path is noted as secondary
    beside the primary Streamable HTTP /api/mcp."""
    text = _runbook_text()
    assert "sse" in text.lower(), (
        "C04: runbook must note the legacy SSE path beside /api/mcp")


def test_bot_py_ha_config_matches_the_runbook_decided_shape():
    """C04 AC3 / C03 seam, re-pinned by C11: bot.py's HA client
    config consumes the same decided shape the runbook pins — same
    host, no port, and /api/mcp path, Bearer-first with OAuth PKCE
    fallback."""
    assert BOT.is_file(), (
        "containers/pipecat/bot.py missing — C03 has not landed, so "
        "the C04 parity arm cannot grade the HA client config")
    text = BOT.read_text()
    assert "home-assistant.scifi.farm:8123" not in text, (
        "C11: bot.py still carries the dead :8123 port the runbook dropped")
    assert 'os.getenv("HA_MCP_URL", "https://home-assistant.scifi.farm/api/mcp")' in text, (
        "C11: bot.py HA_MCP_URL is not the no-port os.getenv read")
    assert 'os.getenv("HA_TOKEN_ENDPOINT", "https://home-assistant.scifi.farm/auth/token")' in text, (
        "C11: bot.py HA_TOKEN_ENDPOINT is not the no-port os.getenv read")
    assert "/api/mcp" in text, "C04/C03: bot.py HA MCP path differs from the runbook"
    assert "HA_TOKEN" in text and "Bearer" in text, (
        "C04/C03: bot.py must carry the Bearer (HA_TOKEN) auth shape the runbook pins")
    assert "PKCE" in text or "pkce" in text or "OAuth" in text, (
        "C04/C03: bot.py must carry the OAuth PKCE fallback the runbook pins")