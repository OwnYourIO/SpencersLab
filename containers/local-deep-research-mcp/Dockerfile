# Thin MCP image over the official LearningCircuit/local-deep-research
# release. The upstream image installs the package with PDM --prod, so the
# /install/.venv/bin/ldr-mcp script ships but the mcp SDK and PyJWT it
# imports do not; a hivetools stdio entry on the stock image cannot start.
# Adding the [mcp] extras into that same venv keeps the upstream runtime
# (Python 3.14.11, SQLCipher, bundled sentence-transformers) untouched.
# The venv was made with virtualenv, so it carries no pip of its own; the
# system interpreter still ships ensurepip. ensurepip seeds pip into the
# venv as a module, not a bin/pip script, so the install below goes
# through the venv interpreter itself and lands in the venv.
# The direct ldr-mcp entrypoint has no root phase like the upstream
# ldr_entrypoint.sh (which chowns /data via setpriv to ldruser 1000), so
# the writable state below is baked owned by the runtime UID instead.
# The base CMD ["ldr-web"] becomes an argv entry for run_server(), which
# parses no arguments; its HEALTHCHECK and EXPOSE 5000 are inert under
# Kubernetes/ToolHive stdio, which uses no Docker healthcheck or port.
# renovate: datasource=github-tags depName=LearningCircuit/local-deep-research
ARG LDR_VERSION=2.1.1
FROM localdeepresearch/local-deep-research:${LDR_VERSION}

# Redeclared so the build stage can use the pin; an ARG declared before
# FROM is scoped to FROM substitution only.
ARG LDR_VERSION

RUN /install/.venv/bin/python -m ensurepip --upgrade \
    && /install/.venv/bin/python -m pip install --no-cache-dir \
        "local-deep-research[mcp]==${LDR_VERSION}" \
    && command -v ldr-mcp \
    && test -x /install/.venv/bin/ldr-mcp \
    && /install/.venv/bin/python -c "import importlib.metadata, mcp, jwt; from local_deep_research.mcp import run_server; assert importlib.metadata.version('local-deep-research') == '${LDR_VERSION}'"

# LDR_DATA_DIR=/data and HF_HUB_CACHE=/data/cache/huggingface/hub come from
# the base image, and the cache/logs helpers mkdir under /data at startup.
# A mount shadowing /data must re-own it for UID 65532; the baked dirs
# cover the unmounted case.
RUN groupadd --system --gid 65532 ldr-mcp \
    && useradd --system --uid 65532 --gid 65532 --shell /bin/false \
       --home /home/ldr-mcp --create-home ldr-mcp \
    && mkdir -p /data/logs /data/cache/rag_indices \
       /data/cache/huggingface/hub /data/research_outputs \
       /data/encrypted_databases /home/ldr-mcp/.config/matplotlib \
       /app/.config/local_deep_research \
    && chown -R ldr-mcp:ldr-mcp /data /home/ldr-mcp \
       /app/.config/local_deep_research

ENV HOME=/home/ldr-mcp
USER 65532

# Runs as UID 65532, so this proves the entrypoint resolves and the
# read-only venv imports, and that /data is writable, as that UID.
RUN command -v ldr-mcp \
    && /install/.venv/bin/python -c "import mcp, jwt; from local_deep_research.mcp import run_server" \
    && touch /data/.write-probe && rm /data/.write-probe

ENTRYPOINT ["ldr-mcp"]