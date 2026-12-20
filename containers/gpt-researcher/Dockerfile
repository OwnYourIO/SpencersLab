# GPT Researcher backend (FastAPI research agent), built from upstream
# assafelovic/gpt-researcher at the pinned commit below. Upstream's Docker Hub
# images ship rarely (the `latest` there is from 2025-03) and lack what the
# lab deployment needs, so this repo builds its own from upstream master:
#   - sentence-transformers + a BAKED-IN embedding model — gpt-researcher's
#     context pipeline calls embeddings unconditionally; the lab llama-swap
#     endpoint serves no embedding model, so local embeddings keep research
#     runs self-contained (switch EMBEDDING to an OpenAI-compatible endpoint
#     if llama-swap ever gains one).
#   - a non-root runtime user.
#
# Consumed by charts/gpt-researcher as ghcr.io/ownyourio/gpt-researcher.
# Upstream's requirements pin numpy, which ships cp313 wheels at most: on 3.14+
# pip builds numpy from source and the slim base carries no compiler (run 454).
# renovate.json holds this FROM with an allowedVersions pattern until upstream
# ships cp314+ wheels.
#
# Layering is ordered by update frequency × size: the source pin below is the
# only frequent change, so every heavy layer keys on what it ACTUALLY depends
# on, not on the pin — torch on its own instruction, the requirements install
# on requirements.txt's content (fetched by URL, not through the clone), the
# model bake on that stack. A source-only bump then re-pushes just the clone,
# the package install and the chown (#498's PR-lane build timed out on upload
# re-shipping the dependency bulk).
FROM python:3.13-slim-bookworm

# renovate: datasource=git-refs depName=assafelovic/gpt-researcher
ARG GPTR_VERSION=972de01cdb27dd5008f165d54cf813189b2a2d2e

RUN apt-get update && apt-get install -y --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# CPU-only torch wheel (the PyPI default ships CUDA libs), its own layer ABOVE
# the clone so a source bump never re-pushes it.
RUN pip install --no-cache-dir torch --index-url https://download.pytorch.org/whl/cpu

# The app requirements at the pinned commit, fetched by URL so the install
# keys on the file's CONTENT: a bump whose commit leaves requirements.txt
# untouched keeps the layer cached.
ADD https://raw.githubusercontent.com/assafelovic/gpt-researcher/${GPTR_VERSION}/requirements.txt /tmp/gptr-requirements.txt
RUN pip install --no-cache-dir -r /tmp/gptr-requirements.txt sentence-transformers

# Bake the embedding model into the image so research runs need no egress.
ENV HF_HOME=/app/.hf-cache
RUN python -c "from sentence_transformers import SentenceTransformer; SentenceTransformer('sentence-transformers/all-MiniLM-L6-v2')"

# The pinned source, cloned through a staging dir: `git clone … .` refuses a
# non-empty /app (the bake above wrote /app/.hf-cache), and the layers above
# must stay above this one to cache across bumps. cp -a keeps the tree
# byte-identical to cloning into /app directly.
RUN git clone https://github.com/assafelovic/gpt-researcher.git /tmp/src \
    && git -C /tmp/src checkout "$GPTR_VERSION" \
    && cp -a /tmp/src/. /app/ \
    && rm -rf /tmp/src

# The gpt_researcher package itself. Upstream runs uvicorn from the repo root
# so the package resolves via CWD; this image runs from backend/ (see
# ENTRYPOINT below), so the package must be installed explicitly. --no-deps:
# dependencies are already pinned by the requirements layer above — don't let
# the resolver touch them.
RUN pip install --no-cache-dir --no-deps .

RUN groupadd --system --gid 65532 gpt-researcher \
    && useradd --system --uid 65532 --gid 65532 --shell /bin/false \
       --home /home/gpt-researcher --create-home gpt-researcher \
    && mkdir -p /app/backend/outputs /app/backend/logs \
    && chown -R gpt-researcher:gpt-researcher /app /home/gpt-researcher
USER gpt-researcher

# The server code imports its sibling report package by ABSOLUTE path
# (`from backend.report_type import …` in backend/server/websocket_manager.py,
# upstream's own Procfile runs `uvicorn backend.server.app:app` from the repo
# root), so the repo root must be on sys.path — uvicorn only puts the CWD
# (/app/backend, where `server.app` and outputs/ resolve) there.
ENV PYTHONPATH=/app
# The server resolves outputs/ and logs/ relative to the CWD — upstream runs
# it from backend/ (see backend/run_server.py).
WORKDIR /app/backend
EXPOSE 8000
ENTRYPOINT ["uvicorn", "server.app:app", "--host", "0.0.0.0", "--port", "8000"]