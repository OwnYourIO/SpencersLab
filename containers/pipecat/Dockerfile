FROM python:3.12-slim-bookworm

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /app

# One apt layer, cleaned in the same RUN. build-essential covers any
# dependency without a 3.12 wheel; ffmpeg is the audio conversion path
# for the bundled ONNX VAD/turn models.
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
        ffmpeg \
    && rm -rf /var/lib/apt/lists/*

# CPU-only torch wheel (the PyPI default ships CUDA libs), its own layer
# above the requirements install so a requirements or bot.py edit never
# re-runs it.
RUN pip install --no-cache-dir torch --index-url https://download.pytorch.org/whl/cpu

# Dependencies before code: a bot.py-only change must not re-run the
# requirements install below; torch is pre-installed above.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY bot.py .
COPY static/ ./static/

# The local-smart-turn and mcp extras bundle their ONNX weights, so
# nothing is fetched at runtime; the process only needs a writable
# home for its caches.
RUN groupadd --system --gid 65532 pipecat \
    && useradd --system --uid 65532 --gid 65532 --shell /bin/false \
        --home /home/pipecat --create-home pipecat \
    && chown -R pipecat:pipecat /app /home/pipecat

USER pipecat

EXPOSE 7860
ENTRYPOINT ["uvicorn", "bot:app", "--host", "0.0.0.0", "--port", "7860"]