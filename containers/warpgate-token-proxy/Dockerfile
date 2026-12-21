# warpgate-token-proxy — Keycloak client-credentials token proxy for the
# AD-252 MCP endpoints (addendum Phase 2 step 4, decision D-A/D-B: one pod
# per path, so a compromised dev proxy holds no admin credential).
#
# Build context is this directory; the lab's build lane is
# .forgejo/workflows/build-containers.yaml, which publishes the calendar tag
# plus :latest and :main for every enumerated destination.
#
# Base pinned by digest (the chunk's AC3), read from the Docker Hub tag API
# on 2026-12-18 — the multi-arch index digest, so the pin resolves per
# platform. Renovate does not track this (the fleet-registry carve-out in
# DECISIONS/Deferred applies): a base bump is a hand edit with a fresh read.
FROM python:3.12-slim-bookworm@sha256:632b142d1919e68b62ff253ce73cec78dc0ea7ae7809f096f50e36311ac3d0b2

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /app

# Package sources first, then the install: with no third-party dependencies
# there is no dependency layer worth caching ahead of the code.
COPY pyproject.toml README.md ./
COPY warpgate_token_proxy ./warpgate_token_proxy

# Install and account in one layer. The proxy writes nothing at run time —
# the token cache is memory and /tmp is the only writable mount — so the
# chart can put a read-only root filesystem over this image. uid/gid 1000 is
# the addendum's pinned identity (chunks/C16.md), minted explicitly because
# the Debian base owns system names we must not reuse.
RUN pip install . \
    && groupadd --system --gid 1000 tokenproxy \
    && useradd --system --uid 1000 --gid 1000 --shell /bin/false \
        --home /home/tokenproxy --create-home tokenproxy

USER 1000

# Informational only: each seat listens on its own port (8611 dev / 8612
# admin) via LISTEN_PORT; EXPOSE documents the dev seat's number.
EXPOSE 8611

ENTRYPOINT ["warpgate-token-proxy"]