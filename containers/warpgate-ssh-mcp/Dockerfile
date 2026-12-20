# warpgate-ssh-mcp — the two-tool SSH-exec MCP server for the AD-252 Warpgate
# gate (runbook Phase 7). run_command(target, command) and list_targets() only;
# each command is one OpenSSH client process against one fixed Warpgate endpoint.
#
# Build context is this directory; the lab's build lane is
# .forgejo/workflows/build-containers.yaml, which mints the calendar tag plus
# :latest and :main for every enumerated destination.
#
# The base is the chunk's pinned minor. A newer patch rides a base rebuild and a
# Renovate/ledger read, not an edit to this file's shape.
FROM python:3.12-slim-bookworm

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

# The server shells out to the OpenSSH client, one process per command, to honour
# the runbook's argv (BatchMode, ControlMaster=no, StrictHostKeyChecking, the
# pinned known_hosts). python:*-slim ships without it, so OpenSSH is installed
# from the pinned Debian package — the runtime `ssh` binary is this package's, not
# a build-time fetcher, so the RUN-referenced-binary antipattern in the
# container-creation skill does not apply here.
# hadolint ignore=DL3008  # patch bumps ride the pinned base tag, not an apt pin
RUN apt-get update \
    && apt-get install -y --no-install-recommends openssh-client \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Requirement file then package: the installed mcp SDK re-ships only when the
# requirement range moves, and the source is the content that changes most often.
COPY pyproject.toml README.md ./
COPY warpgate_ssh_mcp ./warpgate_ssh_mcp

# Install, then pin the runtime identity. uid/gid 65532 with the explicit
# groupadd/useradd spelling: the Debian base already owns some system names, so
# the id is pinned rather than looked up (container-creation). The key is never
# baked in — it is mounted from a Secret at SSH_KEY_PATH at run time, so C11 can
# run this image read-only-rootfs with only a tmpfs (emptyDir) at /tmp for the
# per-process SSH home.
RUN pip install . \
    && groupadd --system --gid 65532 wgssh \
    && useradd --system --uid 65532 --gid 65532 --shell /bin/false \
        --home /home/wgssh --create-home wgssh

USER 65532

EXPOSE 8080

ENTRYPOINT ["python3", "-m", "warpgate_ssh_mcp"]
