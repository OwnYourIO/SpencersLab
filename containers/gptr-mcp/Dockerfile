# GPT Researcher MCP sidecar — assafelovic/gptr-mcp's FastMCP server, built
# from upstream master at the pinned commit below. Upstream publishes no
# container image (its own Dockerfile is build-from-source only) and the repo
# is dormant (last push 2025-11-07); its default branch is `master` — a
# `main` pin 404s (RESEARCH contradiction note). Trust server.py + README,
# never the docs' advanced-usage prose (its tool surface differs).
#
#   - fastmcp rides PyPI as a floor; gpt-researcher rides a git pin at
#     upstream v3.8.1 (see the GPTR_RESEARCHER_VERSION pin below) — the
#     PyPI lane stalled at 0.17.0 while GitHub advanced, so a PyPI pin
#     can no longer name the current release.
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

# renovate: datasource=git-refs depName=assafelovic/gpt-researcher
ARG GPTR_RESEARCHER_VERSION=ece1e756c290f3d118d3c20332acfe442a3c8f41

# MCP server's deps — server.py imports dotenv directly, fastapi/
# uvicorn/pydantic ride fastmcp's own deps. Above the clone so the layer keys
# on its own instruction, not the repo pin: a pin bump never re-pushes the
# PyPI bulk (gpt-researcher pulls torch), same layering law as the backend
# image. The git install below needs the git binary installed above.
#
# gpt-researcher pin moved 2026-12-25 (AD-503 C01) from the PyPI pin to
# upstream GitHub v3.8.1 (2026-12-16, SHA above, resolved from the tag).
# Why the PyPI pin stalled: dual numbering — GitHub tags advance as
# v3.x while PyPI versions stay 0.x, and v3.8.1's pyproject.toml still
# reports 0.17.0, so PyPI's latest is stuck at 0.17.0 (the v3.8.0 code)
# and no PyPI pin can name v3.8.1. The 0.16.0 release that pin replaced
# was unimportable on Python <=3.13 (a typing import placed below the
# def that used it, NameError at import). v3.8.0 -> v3.8.1 deltas, from
# RESEARCH.md §5, with no wrapper-surface signature breaks:
# PyMuPDF (AGPL) replaced by pypdfium2, falling back to pypdf;
# max_subtopics constructor param now honoured instead of ignored;
# MAX_ITERATIONS hard-enforced (cap + dedupe) instead of prompt-only;
# query_domains applied as (site:a OR site:b) for Searx/DuckDuckGo;
# URL-guard hardening (100.64.0.0/10 blocked, redirect-target
# validation, response-size cap). Fallback if the git install fails
# smoke: the proven PyPI 0.17.0 pin, which already carries the
# scraping fixes #1877/#1952/#2079.
#
# ddgs is explicit on purpose: v3.8.1's pyproject still declares
# duckduckgo-search>=4.1.1, but that package is a renamed stub whose
# latest release depends only on click/primp/lxml and provides the
# duckduckgo_search module, not ddgs. The DuckDuckGo retriever does
# check_pkg('ddgs') then `from ddgs import DDGS`, so the transitive
# dep does not satisfy it.
RUN pip install --no-cache-dir "fastmcp>=2.8.0" "gpt-researcher @ git+https://github.com/assafelovic/gpt-researcher.git@${GPTR_RESEARCHER_VERSION}" python-dotenv ddgs

WORKDIR /app
RUN git clone https://github.com/assafelovic/gptr-mcp.git . \
    && git checkout "$GPTR_MCP_VERSION"

# Build-time overlay (AD-503 C04) against the pinned GPTR_MCP_VERSION
# commit above: server.patch makes deep_research() construct
# GPTResearcher with report_type="deep" — the only construction that
# reads the DEEP_RESEARCH_* env vars — plus a ScrapeObserver
# research_observer, so scrape failures are logged per URL and
# scraped/fetch_failed counts ride the deep_research response instead
# of vanishing into the no-op observer the library uses when none is
# supplied. quick_search / write_report / the resource handler keep
# their positional-only construction. Re-apply on a pin move: the
# patch is a diff against that commit, so a future pin that reshapes
# deep_research() fails git apply here, loud, rather than shipping an
# unpatched server. patch-deep-research.py is the second half of the
# same overlay, against the installed GPTR_RESEARCHER_VERSION pin:
# DeepResearchSkill spawns nested researchers without forwarding the
# parent's research_observer, so without it every deep run's fetch
# events reach a None observer and the counts stay 0; it adds the one
# forwarding line and fails the build if its anchor does not occur
# exactly once.
COPY server.patch /tmp/server.patch
COPY patch-deep-research.py /tmp/patch-deep-research.py
RUN git apply /tmp/server.patch \
    && python3 /tmp/patch-deep-research.py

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