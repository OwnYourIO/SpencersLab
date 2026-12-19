# release-notes-mcp — answers changelog/release-notes questions over MCP
# (stdio server). Served by ToolHive MCPServer "release-notes" in namespace
# default.
#
# Transport: the MCPServer uses streamable-http; this image bridges stdio →
# Streamable HTTP with supergateway (the MCPServer podTemplateSpec overrides
# the entrypoint to `supergateway --stdio release-notes-mcp --outputTransport
# streamableHttp --port 8080`) — the renovate-mcp pattern. The ENTRYPOINT
# below is kept as the direct stdio form: reverting the MCPServer to
# `transport: stdio` still works with this image (supergateway is additive).
#
# node:26-bookworm-slim pinned by digest (multi-arch index; digest re-verified
# against Docker Hub 2026-12-18). The base ships NO git (verified from the
# node image's own Dockerfile) and npm's github: spec form shells out to git,
# so git is installed here — the same apt belt as renovate-mcp.
FROM node:26-bookworm-slim@sha256:91800df00693b328158b9ed5ed77eb28d63afdba500fed37789eed57dc17e214

RUN apt-get update \
    && apt-get install -y --no-install-recommends git ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# The release-notes-mcp pin carries NO renovate annotation on purpose
# (D14, 2026-12-18): upstream has no npm publication and no tags/releases, so
# the commit SHA is the only immovable identity and bumps are manual SHA
# edits — the documented git-pinned-source pattern. If the npm github: form
# ever fails in CI, the approved fallback is `git clone` at this SHA +
# `npm ci` (upstream's own Dockerfile shape) — still this same SHA pin.
# supergateway HAS an npm datasource, so it keeps its renovate annotation.
# renovate: datasource=npm depName=supergateway
RUN npm install -g github:arhancanli/release-notes-mcp#f4c9af24f1a3b8b6429a6ecd609ef9d78d86c452 supergateway@4.5.0

# The official node image already ships a "node" user at uid/gid 1000 —
# exactly the runAsUser the MCPServer podTemplateSpec securityContext sets.
# Do NOT groupadd/useradd 1000 here: the GID/UID are taken (exit code 4).
USER 1000:1000

ENV NODE_ENV=production
# stdio server by default (ToolHive stdio fallback); the streamable-http
# deployment overrides this with `supergateway` (see header + values.yaml).
ENTRYPOINT ["release-notes-mcp"]
