"""Input validation for the create and decision bodies, as pure functions.

Separated from the HTTP layer so the rules that decide "is this request even
well-formed" can be read — and later unit-tested — without a socket in the way. Every
function returns a closed-set reason code rather than a message: the reason lands in
the audit line and in the client's error body, and neither may carry request text.
"""

from __future__ import annotations

import hashlib
import hmac
import json
import re
import urllib.parse
from typing import Any, Optional

MAX_COMMAND_BYTES = 64 * 1024
MAX_CREATE_BODY_BYTES = MAX_COMMAND_BYTES + 4096
MAX_DECISION_BODY_BYTES = 8 * 1024
MAX_SOURCE_IP_CHARS = 64

FORM_CONTENT_TYPE = "application/x-www-form-urlencoded"

CREATE_FIELDS = frozenset({"host", "user", "command", "sha256", "source_ip"})
DECISION_VALUES = frozenset({"approve", "deny"})

REQUEST_ID_RE = re.compile(r"^[A-Za-z0-9_-]{1,64}$")
HEX_SHA_RE = re.compile(r"^[0-9a-fA-F]{64}$")


def request_id_or_none(prefix: str, path: str) -> Optional[str]:
    """The single id segment after `prefix`, or None if the shape is wrong.

    An extra segment is a different path, not a deeper one: `/v1/requests/x/status`
    must answer 404 like any other unknown route rather than resolve to `x/status`.
    """
    remainder = path[len(prefix) :]
    if REQUEST_ID_RE.match(remainder) is None:
        return None
    return remainder


def create_fields(
    payload: Any, host: str
) -> tuple[Optional[dict[str, str]], Optional[str]]:
    """Check a create body against the contract, bound to the presenting host.

    The first value is the validated field map, the second a reason code, and exactly
    one of the two is set. The caller supplies the host that the bearer token resolved
    to; the body's own `host` field is checked against it and never trusted over it.
    """
    if not isinstance(payload, dict):
        return None, "malformed-json"
    if set(payload) != CREATE_FIELDS:
        return None, "field-set"
    values = {key: payload[key] for key in CREATE_FIELDS}
    if not all(isinstance(value, str) for value in values.values()):
        return None, "field-type"
    if values["host"] != host:
        # The token→host mapping is the authority. A wrapper that names another host
        # is misconfigured, and guessing which half to believe is not an option on
        # the path that decides what runs as root.
        return None, "host-mismatch"
    command = values["command"]
    if not command or len(command.encode("utf-8")) > MAX_COMMAND_BYTES:
        return None, "command-size"
    if HEX_SHA_RE.match(values["sha256"]) is None:
        return None, "hash-format"
    computed = hashlib.sha256(command.encode("utf-8")).hexdigest()
    if not hmac.compare_digest(computed, values["sha256"].lower()):
        return None, "hash-mismatch"
    if not values["source_ip"] or len(values["source_ip"]) > MAX_SOURCE_IP_CHARS:
        return None, "source-ip"
    return values, None


def decision_fields(
    content_type: str, raw: bytes
) -> tuple[str, Optional[str], Optional[str]]:
    """Pull the single-use token (and an optional echo of the decision) from a body.

    The first value is the token, the second the claimed decision or None, the third a
    reason code, and a set third value means the first two are unusable.

    Two encodings are read because two callers exist: ntfy's `http` action posts
    JSON, and the confirm page's script-free buttons post a form. Both carry the same
    token; neither presents a session, a cookie, or a host token.
    """
    text, reason = _decode(raw)
    if text is None:
        return "", None, reason
    if _media_type(content_type) == FORM_CONTENT_TYPE:
        values = urllib.parse.parse_qs(text)
        token = _single(values, "token")
        claimed = _single(values, "decision")
    else:
        try:
            payload = json.loads(text)
        except json.JSONDecodeError:
            return "", None, "malformed-json"
        if not isinstance(payload, dict):
            return "", None, "malformed-json"
        token_value = payload.get("token")
        claimed_value = payload.get("decision")
        token = token_value if isinstance(token_value, str) else ""
        claimed = claimed_value if isinstance(claimed_value, str) else None
    if claimed is not None and claimed not in DECISION_VALUES:
        return "", None, "decision-format"
    if not token:
        return "", None, "missing-token"
    return token, claimed, None


def _decode(raw: bytes) -> tuple[Optional[str], Optional[str]]:
    try:
        return raw.decode("utf-8"), None
    except UnicodeDecodeError:
        return None, "malformed-json"


def _media_type(content_type: str) -> str:
    return content_type.split(";", 1)[0].strip().lower()


def _single(values: dict[str, list[str]], key: str) -> str:
    # A repeated parameter is a crafted request rather than a coincidence: take none.
    found = values.get(key) or []
    return found[0] if len(found) == 1 else ""
