# packagetrackdev-mcp — PackageTrack archive changelog MCP server (stdio).
# Served by ToolHive MCPServer "packagetrack" in namespace default.
#
# Transport: the MCPServer uses streamable-http; this image bridges stdio →
# Streamable HTTP with supergateway (the MCPServer podTemplateSpec overrides
# the entrypoint to `supergateway --stdio packagetrackdev-mcp --outputTransport
# streamableHttp --port 8080`) — the renovate-mcp/release-notes pattern. The
# ENTRYPOINT below is kept as the direct stdio form: reverting the MCPServer
# to `transport: stdio` still works with this image (supergateway is additive).
#
# Keyless-core (AD-294 Q6): the 3 public tools only (package_changes /
# package_versions / search_packages) — no PACKAGETRACK_API_KEY, no
# project-report tools wired. The server queries the packagetrack.dev SaaS
# backend at runtime.
#
# python:3.13-slim-bookworm pinned by digest (multi-arch index; digest
# verified against Docker Hub 2026-12-18, tag last updated 2026-11-24). 3.13:
# the LTS the dep tree (mcp -> pydantic-core) has cp313 wheels for, and the
# base gpt-researcher already builds on. The base ships NO git — the pip
# git+ pin needs it (the same apt belt as renovate-mcp/release-notes).
# supergateway needs node >=20 and bookworm's apt nodejs is 18, so the bridge
# runtime rides a node stage copied in below instead of an apt install.
FROM node:26-bookworm-slim@sha256:83b11e2ee6dd5f53333df2d3ac948dc22e66696cc9c9ab2070ec87edda58db4b AS bridge

# renovate: datasource=npm depName=supergateway
ARG SUPERGATEWAY_VERSION=4.5.0
RUN npm install -g supergateway@${SUPERGATEWAY_VERSION}

FROM python:3.15-slim-bookworm@sha256:d774b04182cb28e408cc2857045ca7de23fcd4e813e901ea7c7038c0f43c8017

RUN apt-get update \
    && apt-get install -y --no-install-recommends git ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# The node runtime + the global node_modules tree (supergateway and its
# deps). The bin is re-linked, not COPYed: COPY dereferences npm's symlink
# and would strand dist/index.js's relative requires outside the package
# tree.
COPY --from=bridge /usr/local/bin/node /usr/local/bin/node
COPY --from=bridge /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s /usr/local/lib/node_modules/supergateway/dist/index.js /usr/local/bin/supergateway

# The packagetrackdev-mcp pin carries a github-tags annotation, NOT a pypi
# one: upstream has no PyPI publication (registry 404, verified 2026-12-18 —
# its own channel is a versioned wheel on packagetrack.dev), so the git tag
# is the only renovate-trackable version identity (the repo's git-pin
# manager, github-tags leg).
# renovate: datasource=github-tags depName=packagetrack-dev/packagetrackdev-mcp
ARG PACKAGETRACK_MCP_VERSION=v0.3.0
RUN pip install --no-cache-dir \
    "packagetrackdev-mcp @ git+https://github.com/packagetrack-dev/packagetrackdev-mcp.git@${PACKAGETRACK_MCP_VERSION}"

# Non-root uid 65532 — the container-creation convention; wekan-mcp and
# gpt-researcher run the same python-slim bases at this uid. The gpu values'
# securityContext mirrors it.
RUN groupadd --system --gid 65532 mcp \
    && useradd --system --uid 65532 --gid 65532 --shell /bin/false \
       --home /home/mcp --create-home mcp
USER 65532

# .pyc off (wekan-mcp) keeps the image tree write-free in practice; the
# auto-update would download a NEWER release into ~/.packagetrack and run it
# instead of the pin baked here, so it is off — update.py short-circuits
# before any fetch or write when the var is set (verified in v0.3.0 source).
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PACKAGETRACK_NO_AUTO_UPDATE=1
# stdio server by default (ToolHive stdio fallback); the streamable-http
# deployment overrides this with `supergateway` (see header + values.yaml).
ENTRYPOINT ["packagetrackdev-mcp"]