"""Environment-driven configuration, read once at startup.

Every value the runbook fixes lives here and nowhere else. The server refuses to
start on a missing or malformed input rather than falling back to a guess: a
bastion endpoint that silently defaults would let a command reach the wrong
Warpgate instance, and the admin/dev pair differ only by port on one shared
address (gpu ground, D-9), so there is no safe default to fall back to.
"""

from __future__ import annotations

import os
from dataclasses import dataclass

# Strictly longer than the 300 s approval window (runbook Phase 7 step 1) so the
# approval can answer before the SSH call is cut off. Kept in one place so a bump
# moves the code and the C12 operator doc together.
DEFAULT_CALL_TIMEOUT_S = 330.0


class ConfigError(SystemExit):
    """A required input is absent or malformed.

    Subclasses ``SystemExit`` so the entrypoint exits non-zero: an MCP server that
    cannot prove its fixed endpoint must not accept tool calls, so refusing to
    start is the fail-closed shape here.
    """


def _required(name: str) -> str:
    value = os.environ.get(name, "").strip()
    if not value:
        raise ConfigError(f"{name} is required and unset — refusing to start")
    return value


@dataclass(frozen=True)
class Config:
    host: str
    port: int
    user: str
    allowlist: tuple[str, ...]
    ssh_key_path: str
    known_hosts_path: str
    call_timeout_s: float


def load_config() -> Config:
    host = _required("WARPGATE_HOST")
    # WARPGATE_PORT is required with no default on purpose: 2222 is the admin
    # bastion and 2223 the dev bastion on the same address, so a default would
    # route an agent's command to whichever instance the code happened to prefer.
    port_raw = _required("WARPGATE_PORT")
    try:
        port = int(port_raw)
    except ValueError as exc:
        raise ConfigError(
            f"WARPGATE_PORT must be an integer, got {port_raw!r}"
        ) from exc
    if not 1 <= port <= 65535:
        raise ConfigError(f"WARPGATE_PORT out of range: {port}")

    user = _required("WARPGATE_USER")

    # An empty allowlist is valid and means "refuse everything" — never "allow
    # everything". The fail-open class this guards is the forgejo-mcp allow-list
    # note in services/gpu/prod/values.yaml.
    allowlist = tuple(
        entry.strip()
        for entry in os.environ.get("TARGET_ALLOWLIST", "").split(",")
        if entry.strip()
    )

    key_path = _required("SSH_KEY_PATH")
    if not os.path.isfile(key_path):
        raise ConfigError(f"SSH_KEY_PATH {key_path!r} is not a readable file")
    known_hosts = _required("KNOWN_HOSTS_PATH")
    if not os.path.isfile(known_hosts):
        raise ConfigError(f"KNOWN_HOSTS_PATH {known_hosts!r} is not a readable file")

    timeout_raw = os.environ.get("CALL_TIMEOUT_S", "").strip() or str(
        DEFAULT_CALL_TIMEOUT_S
    )
    try:
        call_timeout_s = float(timeout_raw)
    except ValueError as exc:
        raise ConfigError(
            f"CALL_TIMEOUT_S must be a number, got {timeout_raw!r}"
        ) from exc
    if call_timeout_s <= 0:
        raise ConfigError(f"CALL_TIMEOUT_S must be positive, got {call_timeout_s}")

    return Config(
        host=host,
        port=port,
        user=user,
        allowlist=allowlist,
        ssh_key_path=key_path,
        known_hosts_path=known_hosts,
        call_timeout_s=call_timeout_s,
    )
