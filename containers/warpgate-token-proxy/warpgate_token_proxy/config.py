"""Env-only configuration, fail-closed.

Every value the proxy needs arrives as an environment variable or as a file
the variable names; a missing or malformed value aborts startup with the
offending variable named on stderr. Nothing is read from argv, config files
or the network.
"""

from __future__ import annotations

import os
from dataclasses import dataclass

#: The full env roster (chunks/C16.md). Every entry is mandatory.
REQUIRED = (
    "TOKEN_URL",
    "UPSTREAM_URL",
    "LISTEN_PORT",
    "CLIENT_ID_FILE",
    "CLIENT_SECRET_FILE",
    "REFRESH_MARGIN_S",
)


class ConfigError(Exception):
    """A roster value is missing, malformed or unreadable."""


@dataclass(frozen=True)
class Config:
    token_url: str
    upstream_url: str
    listen_port: int
    client_id: str
    client_secret: str
    refresh_margin_s: float


def _read_secret(var: str, path: str) -> str:
    try:
        with open(path, "r", encoding="utf-8") as fh:
            value = fh.read().strip()
    except OSError as exc:
        # The path is not a secret; the file's CONTENT never appears here.
        raise ConfigError(f"{var} names an unreadable file: {path}") from exc
    if not value:
        raise ConfigError(f"{var} names an empty file: {path}")
    return value


def load() -> Config:
    missing = [name for name in REQUIRED if not os.environ.get(name, "").strip()]
    if missing:
        raise ConfigError(
            "missing required environment variable(s): " + ", ".join(missing)
        )
    env = os.environ

    try:
        listen_port = int(env["LISTEN_PORT"])
    except ValueError:
        raise ConfigError("LISTEN_PORT is not an integer") from None
    if not 1 <= listen_port <= 65535:
        raise ConfigError("LISTEN_PORT is out of range (1-65535)")

    try:
        margin = float(env["REFRESH_MARGIN_S"])
    except ValueError:
        raise ConfigError("REFRESH_MARGIN_S is not a number") from None
    if margin < 0:
        raise ConfigError("REFRESH_MARGIN_S must not be negative")

    return Config(
        token_url=env["TOKEN_URL"].strip(),
        upstream_url=env["UPSTREAM_URL"].strip(),
        listen_port=listen_port,
        client_id=_read_secret("CLIENT_ID_FILE", env["CLIENT_ID_FILE"].strip()),
        client_secret=_read_secret(
            "CLIENT_SECRET_FILE", env["CLIENT_SECRET_FILE"].strip()
        ),
        refresh_margin_s=margin,
    )
