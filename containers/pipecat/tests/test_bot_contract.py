# feat-voice-pipecat-ha C03 — bot.py contract against the Pipecat
# 1.19.0 API (chunks/C03.md AC4/AC6; agent-test, 2026-12-23).
#
# Static only: bot.py does not exist yet and pipecat is not installed
# in this session, so the arms parse the source (AST + text) instead
# of importing it. Every arm is DESIGNED-RED on the pre-C03 tree and
# green only when dev lands containers/pipecat/bot.py on the
# corrected 1.19.0 surface from EXPLORE §2: the refuted
# OpenAILLMContext / allow_interruptions / direct model=/base_url=
# constructor kwargs must not appear, and the wiring the chunk
# fixes — direct-to-Radiance realtime STT, Speak-group TTS, LLM via
# ai-router, MCPClient to Home Assistant with BOTH auth shapes —
# must be present.

from __future__ import annotations

import ast
from pathlib import Path

import pytest

CONTAINER_DIR = Path(__file__).resolve().parent.parent  # containers/pipecat
BOT = CONTAINER_DIR / "bot.py"


def _source() -> str:
    assert BOT.is_file(), (
        "containers/pipecat/bot.py missing — C03 has not landed the bot")
    return BOT.read_text()


def _tree(source: str):
    try:
        return ast.parse(source)
    except SyntaxError as exc:  # the syntax gate itself
        pytest.fail(f"C03 AC4: bot.py does not parse: {exc}")


def _imported(tree) -> dict[str, str]:
    """alias -> full dotted name for every `from X import Y`."""
    out = {}
    for node in ast.walk(tree):
        if isinstance(node, ast.ImportFrom) and node.module:
            for alias in node.names:
                out[alias.asname or alias.name] = f"{node.module}.{alias.name}"
    return out


def _calls(tree) -> list[ast.Call]:
    return [n for n in ast.walk(tree) if isinstance(n, ast.Call)]


def _call_name(call) -> str:
    func = call.func
    if isinstance(func, ast.Name):
        return func.id
    if isinstance(func, ast.Attribute):
        return func.attr
    return ""


# --- 1.19.0 import surface (EXPLORE §2) ----------------------------------


def test_bot_parses_and_imports_the_corrected_1_19_symbols():
    source, tree = _source(), _tree(_source())
    imports = _imported(tree)
    assert imports.get("LLMContext") == \
        "pipecat.processors.aggregators.llm_context.LLMContext", (
            f"C03 AC4: LLMContext import is {imports.get('LLMContext')!r} — "
            "the 1.19.0 home is pipecat.processors.aggregators.llm_context")
    assert imports.get("PipelineTask") == "pipecat.pipeline.worker.PipelineTask", (
        f"C03 AC4: PipelineTask import is {imports.get('PipelineTask')!r} — "
        "canonical home is pipecat.pipeline.worker")
    assert imports.get("PipelineParams") == "pipecat.pipeline.worker.PipelineParams", (
        f"C03 AC4: PipelineParams import is {imports.get('PipelineParams')!r}")
    for name in ("FastAPIWebsocketTransport", "ProtobufFrameSerializer",
                 "SileroVADAnalyzer", "LocalSmartTurnAnalyzerV3",
                 "OpenAIRealtimeSTTService", "OpenAITTSService",
                 "OpenAILLMService", "MCPClient", "UserTurnStrategies"):
        assert name in imports or any(
            name in _call_name(c) or name in source for c in _calls(tree)), (
            f"C03 AC4: {name} absent from bot.py")
    assert "pipecat.services.mcp_service.MCPClient" in imports.values() or \
        "MCPClient" in imports, "C03 AC6: MCPClient import missing"


def test_bot_uses_settings_for_openai_services_not_direct_kwargs():
    source, tree = _source(), _tree(_source())
    """C03 task 1, re-pinned to the upstream 1.19.0 shape: each
    OpenAI service takes base_url as a top-level constructor
    argument and its own nested .Settings dataclass for the
    per-service runtime settings — model, plus system_instruction
    for the LLM and voice for TTS. Direct model= on a service
    constructor, base_url inside Settings, and any bare
    Settings(...) call (the local dataclass is gone) are all
    forbidden."""
    # The three service classes and the settings keys each one's
    # .Settings must carry.
    want_settings = {
        "OpenAIRealtimeSTTService": {"model"},
        "OpenAILLMService": {"model", "system_instruction"},
        "OpenAITTSService": {"model", "voice"},
    }
    # A bare Settings(...) call — func is the bare name, not an
    # attribute on a service class.
    bare = [c for c in _calls(tree)
            if isinstance(c.func, ast.Name) and c.func.id == "Settings"]
    assert not bare, (
        "C03 AC4: bare Settings(...) calls found — the local Settings "
        "dataclass is gone in 1.19.0; use each service's own "
        "X.Settings(...) nested dataclass")
    service_calls = [c for c in _calls(tree)
                     if isinstance(c.func, ast.Name)
                     and c.func.id in want_settings]
    assert {c.func.id for c in service_calls} == set(want_settings), (
        f"C03: OpenAI service constructors found "
        f"{sorted({c.func.id for c in service_calls})}, want {sorted(want_settings)}")
    for call in service_calls:
        name = call.func.id
        direct = {kw.arg for kw in call.keywords}
        assert "model" not in direct, (
            f"C03 AC4: {name} takes a direct model= kwarg — model "
            "belongs inside its nested .Settings(...)")
        assert "base_url" in direct, (
            f"C03 AC4: {name} has no top-level base_url — base_url is "
            "a service-constructor argument, not a Settings field")
        settings_kw = next((kw for kw in call.keywords if kw.arg == "settings"), None)
        assert settings_kw is not None, (
            f"C03 AC4: {name} has no settings= argument — the per-service "
            "runtime settings must ride its nested .Settings(...)")
        settings_call = settings_kw.value
        assert isinstance(settings_call, ast.Call) \
            and isinstance(settings_call.func, ast.Attribute) \
            and settings_call.func.attr == "Settings" \
            and isinstance(settings_call.func.value, ast.Name) \
            and settings_call.func.value.id == name, (
            f"C03 AC4: {name}'s settings= is not {name}.Settings(...) — "
            "each service uses its own nested Settings dataclass")
        keys = {kw.arg for kw in settings_call.keywords}
        assert want_settings[name] <= keys, (
            f"C03 AC4: {name}.Settings carries {sorted(keys)}, want at "
            f"least {sorted(want_settings[name])}")
        assert "base_url" not in keys, (
            f"C03 AC4: {name}.Settings carries base_url — the 1.19.0 "
            "Settings dataclasses have no base_url field; it stays a "
            "top-level constructor argument")


def test_no_refuted_1_19_symbols_appear():
    source = _source()
    """C03 AC4: the handoff's refuted symbols must not appear anywhere
    — not even as a fallback path."""
    for banned in ("OpenAILLMContext", "allow_interruptions"):
        assert banned not in source, (
            f"C03 AC4: refuted symbol {banned!r} appears in bot.py — "
            "1.19.0 uses LLMContext and UserTurnStrategies instead")


# --- Wiring the chunk fixes ----------------------------------------------


def test_stt_goes_direct_to_radiance_bypassing_litellm():
    source = _source()
    """C03 task 2: OpenAIRealtimeSTTService direct to the Radiance
    realtime WS (never through LiteLLM — C32 finding), qwen3-asr."""
    assert "ws://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1/realtime" in source, (
        "C03: direct Radiance realtime base_url missing from bot.py")
    assert "qwen3-asr-1.7b" in source, "C03: realtime STT model qwen3-asr-1.7b missing"
    realtime_lines = [ln for ln in source.splitlines() if "v1/realtime" in ln]
    assert realtime_lines and all("ai-router" not in ln for ln in realtime_lines), (
        "C03: realtime STT must not route through the ai-router/LiteLLM front")


def test_vad_uses_silero_plus_local_smart_turn_v3():
    source = _source()
    assert "SileroVADAnalyzer" in source, "C03: SileroVADAnalyzer missing"
    assert "LocalSmartTurnAnalyzerV3" in source, \
        "C03: LocalSmartTurnAnalyzerV3 missing (bundled ONNX, no download)"


def test_tts_uses_speak_group_with_unsettled_voice_placeholder():
    source = _source()
    """C03 Q6: TTS via ai-router on the Speak group, voice left as
    the <PLACEHOLDER: TTS_VOICE> default — first built-in Ming voice
    pending the owner's audible check, never presented as settled."""
    assert "OpenAITTSService" in source, "C03: OpenAITTSService missing"
    assert "https://ai-router.spencerslab.com/v1" in source, \
        "C03: TTS ai-router base_url missing"
    assert "Speak" in source, "C03: TTS must name the Speak group"
    assert "TTS_VOICE" in source and "PLACEHOLDER" in source, (
        "C03 Q6: TTS voice must stay marked <PLACEHOLDER: TTS_VOICE> "
        "until the owner confirms one audibly — do not hard-settle it")
    assert "UserTurnStrategies" in source, (
        "C03: interruption behaviour must ride UserTurnStrategies on "
        "the user aggregator (allow_interruptions is legacy in 1.x)")


def test_llm_via_ai_router_with_env_driven_model():
    source = _source()
    """C03 task 2: OpenAILLMService via ai-router, tier chosen at
    deploy via env — no hardcoded LLM model id in bot.py."""
    assert "OpenAILLMService" in source, "C03: OpenAILLMService missing"
    assert "os.getenv" in source or "os.environ" in source or "getenv" in source, (
        "C03: LLM tier must be env-driven (os.getenv/os.environ), "
        "not a hardcoded model id")


def test_mcp_client_targets_ha_streamable_http_with_both_auth_shapes():
    source = _source()
    """C03 Q2/Q3, re-pinned by C11: MCPClient (streamable HTTP) to
    https://home-assistant.scifi.farm/api/mcp (no port — the dev
    Traefik ingress terminates TLS on 443), supporting BOTH Bearer
    long-lived token (HA_TOKEN, first) and OAuth PKCE (fallback)."""
    assert "MCPClient" in source, "C03 AC6: MCPClient missing"
    assert "StreamableHttpParameters" in source or "streamable" in source.lower(), (
        "C03 AC6: MCPClient must use streamable HTTP parameters")
    assert "home-assistant.scifi.farm:8123" not in source, (
        "C11: dead :8123 port survives in bot.py — the dev Traefik "
        "ingress terminates TLS on 443, so the HA host carries no port")
    assert 'HA_MCP_URL = os.getenv("HA_MCP_URL", "https://home-assistant.scifi.farm/api/mcp")' in source, (
        "C11: HA_MCP_URL must be an os.getenv read with the no-port default")
    assert "/api/mcp" in source, "C03 Q2: HA MCP path /api/mcp missing"
    assert "HA_TOKEN" in source and "Bearer" in source, (
        "C03 Q3: Bearer long-lived-token (HA_TOKEN) auth shape missing")
    assert "PKCE" in source or "pkce" in source or "OAuth" in source, (
        "C03 Q3: OAuth PKCE fallback shape missing from the MCP client")


def test_transport_is_fastapi_websocket_with_protobuf_serializer():
    source = _source()
    assert "FastAPIWebsocketTransport" in source, \
        "C03: FastAPIWebsocketTransport missing"
    assert "ProtobufFrameSerializer" in source, \
        "C03: ProtobufFrameSerializer missing"