# warpgate-approvals — the per-command approval service for the AD-252 Warpgate
# gate (runbook Phase 5). Standard library only: the HTTP stack, the escaping and
# the token entropy all come from CPython, so the review surface is this directory.
#
# Build context is this directory; the lab's build lane is
# .forgejo/workflows/build-containers.yaml, which publishes the calendar tag plus
# :latest and :main for every enumerated destination.
#
# The base is the chunk's pinned minor. Poking a newer one is a Renovate/read of the
# ledger, not an edit to this file's shape.
FROM python:3.12-slim-bookworm

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /app

# Package sources first, then the install: the two COPYs are the content that
# changes most often in this image, and with no third-party dependencies there is
# no dependency layer worth caching ahead of them.
COPY pyproject.toml README.md ./
COPY warpgate_approvals ./warpgate_approvals

# Install and account in one layer. The service writes nothing at run time — pending
# approvals exist only in memory, which is the contract that makes a lost pod deny
# its own requests — so C08 can mount a read-only root filesystem over this image.
# uid/gid 65532 with the explicit groupadd/useradd spelling: the Debian bases already
# own some system names, so the identity is pinned rather than looked up.
RUN pip install . \
    && groupadd --system --gid 65532 approvals \
    && useradd --system --uid 65532 --gid 65532 --shell /bin/false \
        --home /home/approvals --create-home approvals

USER 65532

EXPOSE 8080

ENTRYPOINT ["warpgate-approvals"]
