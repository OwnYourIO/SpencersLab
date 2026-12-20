# GPT Researcher MCP sidecar — assafelovic/gptr-mcp's FastMCP server, built
# from upstream master at the pinned commit below. Upstream publishes no
# container image (its own Dockerfile is build-from-source only) and the repo
# is dormant (last push 2025-11-07); its default branch is `master` — a
# `main` pin 404s (RESEARCH contradiction note). Trust server.py + README,
# never the docs' advanced-usage prose (its tool surface differs).
#
#   - fastmcp + gpt-researcher ride PyPI, NOT the backend image's pinned
#     commit: the owner accepted that drift (AD-388 Q3) — the MCP repo
#     installs the library as a dependency and no second version lane is
#     managed in this repo.
#   - embeddings: the baked sentence-transformers model layer was DROPPED
#     2026-12-19 by owner ruling; embeddings ride a LiteLLM llama-swap route
#     on gpu later (AD-388 C04). Until that route lands the library falls
#     back to OpenAI embeddings against ai-router, which serves none —
#     degraded research runs, owner-accepted.
#   - a non-root runtime user.
#
# Consumed by services/dev/prod/values.yaml hivetools.mcp.gptr-mcp as
# git.spencerslab.com/curatedforest/gptr-mcp.
#
# server.py's run_server() forces the SSE transport whenever /.dockerenv
# exists — Docker's own container marker, absent on containerd/K8s pods — so
# MCP_TRANSPORT=streamable-http below is honoured in the cluster pod and only
# downgrades to SSE under a local `docker run`; the hivetools entry's
# streamable-http transport matches the pod behaviour.
FROM python:3.13-slim-bookworm

# renovate: datasource=git-refs depName=assafelovic/gptr-mcp
ARG GPTR_MCP_VERSION=63884773685b1f12c7f0d9e283b3d71a5b9b5fda

RUN apt-get update && apt-get install -y --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/*

# MCP server's deps from PyPI — server.py imports dotenv directly, fastapi/
# uvicorn/pydantic ride fastmcp's own deps. Above the clone so the layer keys
# on its own instruction, not the repo pin: a pin bump never re-pushes the
# PyPI bulk (gpt-researcher pulls torch), same layering law as the backend
# image.
#
# gpt-researcher pinned 2026-12-20 (AD-388): 0.16.0 shipped
# actions/query_processing.py with `from typing import Any, List, Dict`
# BELOW the module-level `_normalize_sub_queries(parsed: Any, ...)` def, so
# importing the package raised NameError and the sidecar crash-looped. Fixed
# upstream 2026-08-23 (bea0ad07c3), released 0.16.1; the pin holds 0.17.0,
# the newest working release — the Q3-accepted PyPI-latest drift lane must
# not be able to resolve a broken publish silently again.
RUN pip install --no-cache-dir "fastmcp>=2.8.0" "gpt-researcher==0.17.0" python-dotenv

WORKDIR /app
RUN git clone https://github.com/assafelovic/gptr-mcp.git . \
    && git checkout "$GPTR_MCP_VERSION"

RUN groupadd --system --gid 65532 gptr-mcp \
    && useradd --system --uid 65532 --gid 65532 --shell /bin/false \
       --home /home/gptr-mcp --create-home gptr-mcp \
    && chown -R gptr-mcp:gptr-mcp /app /home/gptr-mcp
USER gptr-mcp

# streamable-http binds 0.0.0.0:8000 and serves GET /health (server.py's
# custom route); the hivetools mcpPort targets it.
ENV MCP_TRANSPORT=streamable-http
EXPOSE 8000
ENTRYPOINT ["python", "server.py"]