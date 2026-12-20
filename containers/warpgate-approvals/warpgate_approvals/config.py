"""The environment roster — the only place this service reads the environment.

The key set is a deployed contract: the approvals role of charts/warpgate (C08) renders its
container env from it and a test compares the two, so an addition here must land in
the chart and in `README.md` in the same change. Everything the roster does not name
is a constant in this package, deliberately: a knob that exists only in the image is
a knob nobody reviews.

Startup is fail-closed the same way every other path is: a missing or malformed
required value kills the process rather than booting a service that silently denies
every command it is asked about.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from pathlib import Path

# Pinned by the container contract (`EXPOSE 8080`, C08's Service target port) and by
# the black-box harness; it is not configurable because the chart and the wrapper
# would have to agree about a value that never changes.
LISTEN_PORT = 8080

# Used when APPROVALS_BASE_URL is unset. Loopback is chosen on purpose: an unset
# public origin means the deployment never told this service where approvers reach
# it, and the safe answer is a URL a phone cannot use — the tap fails, the request
# expires, the command is denied. Deriving it from the request's Host header instead
# would let a compromised target point the Approve button at its own listener and
# collect the single-use token when the approver taps it.
LOOPBACK_BASE_URL = "http://127.0.0.1:8080"

# ntfy topic names: letters, numbers, dashes and underscores, up to 64 characters.
TOPIC_NAME_RE = re.compile(r"^[A-Za-z0-9_-]{1,64}$")

DEFAULT_REQUEST_TTL_S = 300
DEFAULT_RATE_LIMIT_WINDOW_S = 60

# Sized as a flood brake, not a per-approver quota. The gpu listeners and the C08
# Ingress both hide the client address (klipper-lb MASQUERADE, and an Ingress arrives
# from the Traefik pod), so every wrapper and every approver share one IP bucket. A
# human tapping Approve ten times a minute is plausible; a token guesser is not, and
# the per-id window — the only bucket with a precise referent — stays the tight one.
DEFAULT_RATE_LIMIT_DECISIONS_PER_IP = 30
DEFAULT_RATE_LIMIT_DECISIONS_PER_ID = 10
DEFAULT_RATE_LIMIT_REQUESTS_PER_IP = 120

MAX_TTL_S = 24 * 60 * 60
MAX_WINDOW_S = 24 * 60 * 60
MAX_ATTEMPTS = 100_000


class ConfigError(Exception):
    """A required value is absent or unusable. The message names the variable and
    the reason, never a value — several of these variables hold credentials."""


@dataclass(frozen=True)
class Config:
    ntfy_base_url: str
    topic_dev: str
    topic_admin: str
    request_ttl_s: int
    host_token_dir: Path
    approvals_base_url: str
    rate_limit_window_s: int
    rate_limit_decisions_per_ip: int
    rate_limit_decisions_per_id: int
    rate_limit_requests_per_ip: int
    # repr=False keeps the publish token out of any traceback or debug repr that
    # names this object; the audit logger never reads this field either.
    ntfy_publish_token: str = field(repr=False)

    @property
    def topics_by_user(self) -> dict[str, str]:
        """The Unix-user routing table: the only two users that may ask."""
        return {"agent-dev": self.topic_dev, "agent-admin": self.topic_admin}

    @classmethod
    def from_env(cls, environ: dict[str, str]) -> "Config":
        base_url = _required_origin(environ, "NTFY_BASE_URL")
        publish_token = _required_text(environ, "NTFY_PUBLISH_TOKEN")
        topic_dev = _required_topic(environ, "TOPIC_DEV")
        topic_admin = _required_topic(environ, "TOPIC_ADMIN")
        token_dir = Path(_required_text(environ, "HOST_TOKEN_DIR"))
        if not token_dir.is_dir():
            raise ConfigError("HOST_TOKEN_DIR is not a directory")

        ttl = _positive_int(environ, "REQUEST_TTL_S", DEFAULT_REQUEST_TTL_S, MAX_TTL_S)
        window = _positive_int(
            environ, "RATE_LIMIT_WINDOW_S", DEFAULT_RATE_LIMIT_WINDOW_S, MAX_WINDOW_S
        )
        per_ip = _positive_int(
            environ,
            "RATE_LIMIT_DECISIONS_PER_IP",
            DEFAULT_RATE_LIMIT_DECISIONS_PER_IP,
            MAX_ATTEMPTS,
        )
        per_id = _positive_int(
            environ,
            "RATE_LIMIT_DECISIONS_PER_ID",
            DEFAULT_RATE_LIMIT_DECISIONS_PER_ID,
            MAX_ATTEMPTS,
        )
        create_per_ip = _positive_int(
            environ,
            "RATE_LIMIT_REQUESTS_PER_IP",
            DEFAULT_RATE_LIMIT_REQUESTS_PER_IP,
            MAX_ATTEMPTS,
        )

        return cls(
            ntfy_base_url=base_url,
            ntfy_publish_token=publish_token,
            topic_dev=topic_dev,
            topic_admin=topic_admin,
            request_ttl_s=ttl,
            host_token_dir=token_dir,
            approvals_base_url=_optional_origin(
                environ, "APPROVALS_BASE_URL", LOOPBACK_BASE_URL
            ),
            rate_limit_window_s=window,
            rate_limit_decisions_per_ip=per_ip,
            rate_limit_decisions_per_id=per_id,
            rate_limit_requests_per_ip=create_per_ip,
        )


def _required_text(environ: dict[str, str], name: str) -> str:
    value = (environ.get(name) or "").strip()
    if not value:
        raise ConfigError(f"{name} is unset or empty")
    return value


def _required_topic(environ: dict[str, str], name: str) -> str:
    value = _required_text(environ, name)
    if not TOPIC_NAME_RE.match(value):
        raise ConfigError(f"{name} is not an ntfy topic name (letters, numbers, - _)")
    return value


def _required_origin(environ: dict[str, str], name: str) -> str:
    return _strip_trailing_slash(_scheme_checked(_required_text(environ, name), name))


def _optional_origin(environ: dict[str, str], name: str, default: str) -> str:
    value = (environ.get(name) or "").strip()
    if not value:
        return default
    return _strip_trailing_slash(_scheme_checked(value, name))


def _scheme_checked(value: str, name: str) -> str:
    if not value.startswith(("http://", "https://")):
        raise ConfigError(f"{name} must start with http:// or https://")
    return value


def _strip_trailing_slash(value: str) -> str:
    return value.rstrip("/")


def _positive_int(
    environ: dict[str, str], name: str, default: int, ceiling: int
) -> int:
    raw = (environ.get(name) or "").strip()
    if not raw:
        return default
    try:
        value = int(raw)
    except ValueError as exc:
        raise ConfigError(f"{name} is not an integer") from exc
    if not 1 <= value <= ceiling:
        raise ConfigError(f"{name} must be between 1 and {ceiling}")
    return value
