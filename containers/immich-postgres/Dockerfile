# renovate: datasource=docker depName=ghcr.io/immich-app/postgres
FROM ghcr.io/immich-app/postgres:16-vectorchord0.4.3-pgvector0.8.0-pgvectors0.3.0

# CNPG runs the pod as UID/GID 26, but the base image ships postgres as
# UID 999. Peer authentication cannot resolve local user ID 26 until the
# account carries it, so remap only the UID and keep GID 999.
RUN usermod -u 26 postgres
