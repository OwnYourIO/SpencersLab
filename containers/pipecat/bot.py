"""Pipecat voice bot for the gpu voice stack.

Serves a FastAPI WebSocket transport on port 7860. Transcription goes
directly to the Radiance realtime WebSocket in-cluster, while LLM and
TTS batch calls go through the ai-router LiteLLM front. Home Assistant
tools come from its streamable HTTP MCP endpoint.
"""

import os
import secrets
from collections.abc import Iterator
from pathlib import Path

import httpx
from fastapi import FastAPI, WebSocket
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from loguru import logger
from mcp.client.session_group import StreamableHttpParameters
from pipecat.audio.turn.smart_turn.local_smart_turn_v3 import LocalSmartTurnAnalyzerV3
from pipecat.audio.vad.silero import SileroVADAnalyzer
from pipecat.audio.vad.vad_analyzer import VADParams
from pipecat.pipeline.pipeline import Pipeline
from pipecat.pipeline.worker import PipelineParams, PipelineTask
from pipecat.processors.aggregators.llm_context import LLMContext
from pipecat.processors.aggregators.llm_response_universal import (
    LLMContextAggregatorPair,
    LLMUserAggregatorParams,
)
from pipecat.serializers.protobuf import ProtobufFrameSerializer
from pipecat.services.mcp_service import MCPClient
from pipecat.services.openai.llm import OpenAILLMService
from pipecat.services.openai.stt import OpenAIRealtimeSTTService
from pipecat.services.openai.tts import OpenAITTSService
from pipecat.transports.websocket.fastapi import (
    FastAPIWebsocketParams,
    FastAPIWebsocketTransport,
)
from pipecat.turns.user_start import (
    TranscriptionUserTurnStartStrategy,
    VADUserTurnStartStrategy,
)
from pipecat.turns.user_stop import TurnAnalyzerUserTurnStopStrategy
from pipecat.turns.user_turn_strategies import UserTurnStrategies
from pipecat.workers.runner import WorkerRunner

PORT = 7860

# Radiance realtime is cluster-internal only, so the bot dials its
# Service DNS directly; routing transcription through LiteLLM would
# lose the realtime path entirely.
RADIANCE_REALTIME_URL = (
    "ws://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1/realtime"
)
RADIANCE_STT_MODEL = "qwen3-asr-1.7b"

AI_ROUTER_URL = "https://ai-router.spencerslab.com/v1"
# TTS rides the LiteLLM Speak group through ai-router, not a bare model.
TTS_MODEL = "Speak"

# The dev Traefik ingress terminates TLS on 443, so the HA host
# carries no explicit port; both URLs stay env-overridable.
HA_MCP_URL = os.getenv("HA_MCP_URL", "https://home-assistant.scifi.farm/api/mcp")
HA_TOKEN_ENDPOINT = os.getenv("HA_TOKEN_ENDPOINT", "https://home-assistant.scifi.farm/auth/token")

# The chart env (charts/pipecat/values.yaml) supplies TTS_VOICE, so
# this placeholder only fires when the env is unset; it marks the
# unset-env fallback rather than presenting a pick as settled.
TTS_VOICE = os.getenv("TTS_VOICE", "<PLACEHOLDER: TTS_VOICE>")

SYSTEM_INSTRUCTION = (
    "You are a voice assistant for the home. Keep replies short and "
    "spoken naturally, with no markdown or bullet points. Use the "
    "Home Assistant tools when the request is about the home."
)


class HAOAuthPKCEAuth(httpx.Auth):
    """OAuth PKCE fallback for the HA MCP endpoint.

    Used only when no HA_TOKEN long-lived token is configured. The
    initial authorization-code exchange happens owner-side; the bot
    refreshes the access token with the stored PKCE verifier and
    refresh token.
    """

    requires_response_body = True

    def __init__(self) -> None:
        self._access_token: str | None = None
        self._client_id = os.getenv("HA_OAUTH_CLIENT_ID", "")
        self._refresh_token = os.getenv("HA_OAUTH_REFRESH_TOKEN", "")
        # PKCE verifier minted for the initial owner-side exchange.
        self._code_verifier = os.getenv("HA_OAUTH_CODE_VERIFIER", "")

    def _refresh(self) -> str:
        if not self._client_id or not self._refresh_token:
            raise RuntimeError(
                "HA OAuth PKCE fallback needs HA_OAUTH_CLIENT_ID, "
                "HA_OAUTH_REFRESH_TOKEN and HA_OAUTH_CODE_VERIFIER"
            )
        response = httpx.post(
            HA_TOKEN_ENDPOINT,
            data={
                "grant_type": "refresh_token",
                "refresh_token": self._refresh_token,
                "client_id": self._client_id,
                "code_verifier": self._code_verifier,
            },
            timeout=10.0,
        )
        response.raise_for_status()
        self._access_token = response.json()["access_token"]
        return self._access_token

    def sync_auth_flow(self, request: httpx.Request) -> Iterator[httpx.Request]:
        if not self._access_token:
            self._access_token = self._refresh()
        request.headers["Authorization"] = f"Bearer {self._access_token}"
        yield request


def ha_mcp_server_params() -> StreamableHttpParameters:
    """Streamable HTTP parameters for Home Assistant's MCP endpoint.

    Bearer long-lived token first; OAuth PKCE only when HA_TOKEN is
    absent, so a rejected Bearer shape degrades to the OAuth path
    instead of failing the pipeline.
    """
    token = os.getenv("HA_TOKEN")
    if token:
        return StreamableHttpParameters(
            url=HA_MCP_URL,
            headers={"Authorization": f"Bearer {token}"},
        )
    return StreamableHttpParameters(
        url=HA_MCP_URL,
        auth=HAOAuthPKCEAuth(),
    )


def build_mcp_client() -> MCPClient:
    return MCPClient(server_params=ha_mcp_server_params())


def shared_auth_token() -> str:
    """Single shared bearer token for v1 WebSocket auth.

    PIPECAT_AUTH_TOKEN is the dedicated leg; HA_TOKEN is the fallback
    so the chart's three secrets alone still gate the socket.
    """
    return os.getenv("PIPECAT_AUTH_TOKEN") or os.getenv("HA_TOKEN", "")


def build_services():
    # base_url stays a top-level constructor argument: the 1.19.0
    # Settings dataclasses carry no base_url field, only the
    # per-service runtime settings (model, voice, instruction).
    stt = OpenAIRealtimeSTTService(
        api_key="none",
        base_url=RADIANCE_REALTIME_URL,
        settings=OpenAIRealtimeSTTService.Settings(
            model=RADIANCE_STT_MODEL,
        ),
    )
    llm_model = os.getenv("PIPECAT_LLM_MODEL")
    if not llm_model:
        raise RuntimeError(
            "PIPECAT_LLM_MODEL is unset; the LLM tier is chosen at "
            "deploy time, not hardcoded in the bot"
        )
    llm = OpenAILLMService(
        api_key=os.getenv("LITELLM_API_KEY"),
        base_url=AI_ROUTER_URL,
        settings=OpenAILLMService.Settings(
            model=llm_model,
            system_instruction=SYSTEM_INSTRUCTION,
        ),
    )
    tts = OpenAITTSService(
        api_key=os.getenv("LITELLM_API_KEY"),
        base_url=AI_ROUTER_URL,
        settings=OpenAITTSService.Settings(
            model=TTS_MODEL,
            voice=TTS_VOICE,
        ),
    )
    return stt, llm, tts


def build_aggregators(context: LLMContext):
    return LLMContextAggregatorPair(
        context,
        user_params=LLMUserAggregatorParams(
            user_turn_strategies=UserTurnStrategies(
                start=[
                    VADUserTurnStartStrategy(),
                    TranscriptionUserTurnStartStrategy(),
                ],
                stop=[
                    TurnAnalyzerUserTurnStopStrategy(
                        turn_analyzer=LocalSmartTurnAnalyzerV3(),
                    ),
                ],
            ),
            vad_analyzer=SileroVADAnalyzer(
                params=VADParams(start_secs=0.2, stop_secs=0.2),
            ),
        ),
    )


async def run_bot(websocket: WebSocket) -> None:
    transport = FastAPIWebsocketTransport(
        websocket=websocket,
        params=FastAPIWebsocketParams(
            audio_in_enabled=True,
            audio_out_enabled=True,
            audio_in_sample_rate=16000,
            audio_out_sample_rate=24000,
            add_wav_header=False,
            serializer=ProtobufFrameSerializer(),
            session_timeout=None,
        ),
    )

    tools = await build_mcp_client().tools()
    stt, llm, tts = build_services()
    context = LLMContext(
        messages=[{"role": "system", "content": SYSTEM_INSTRUCTION}],
        tools=tools,
    )
    user_aggregator, assistant_aggregator = build_aggregators(context)

    pipeline = Pipeline(
        [
            transport.input(),
            stt,
            user_aggregator,
            llm,
            tts,
            transport.output(),
            assistant_aggregator,
        ]
    )
    task = PipelineTask(
        pipeline,
        params=PipelineParams(
            audio_in_sample_rate=16000,
            audio_out_sample_rate=24000,
            enable_metrics=True,
            enable_usage_metrics=True,
        ),
    )

    @transport.event_handler("on_client_connected")
    async def on_client_connected(_transport, _client):
        logger.info("Pipecat client connected")

    @transport.event_handler("on_client_disconnected")
    async def on_client_disconnected(_transport, _client):
        logger.info("Pipecat client disconnected")

    runner = WorkerRunner(handle_sigint=False)
    await runner.add_workers(task)
    await runner.run()


app = FastAPI()

# Resolved from this file, not the working directory, so the same
# route serves from /app in the image and from a dev checkout.
INDEX_HTML = Path(__file__).resolve().parent / "static" / "index.html"

# The client page's import map resolves ./vendor against the page URL,
# so the bundles need a real /vendor route or every import 404s.
app.mount(
    "/vendor",
    StaticFiles(
        directory=Path(__file__).resolve().parent / "static" / "vendor",
    ),
    name="vendor",
)


@app.get("/health")
async def health():
    return {"status": "ok"}


@app.get("/")
async def index():
    return FileResponse(INDEX_HTML)


@app.websocket("/ws")
async def websocket_endpoint(websocket: WebSocket) -> None:
    token = shared_auth_token()
    if token:
        # Header first: a present header stays authoritative, so a
        # wrong header fails even when a query token is also given.
        # Browsers cannot set upgrade headers, so ?token= is the
        # fallback only when no header is present.
        presented = websocket.headers.get("authorization", "")
        if presented:
            if not secrets.compare_digest(presented, f"Bearer {token}"):
                await websocket.close(code=4401)
                return
        else:
            query_token = websocket.query_params.get("token", "")
            if not secrets.compare_digest(query_token, token):
                await websocket.close(code=4401)
                return
    await websocket.accept()
    await run_bot(websocket)
