"""The cached client-credentials token source.

One lock, one cached token: concurrent callers collapse onto a single fetch
(single-flight), and a token past ``expiry - margin`` is refreshed before it
is used. Errors carry no response body and no credential — a failed fetch
surfaces to the caller as an opaque :class:`TokenError`, which the proxy
turns into a 503 and never into a forwarded anonymous request.
"""

from __future__ import annotations

import json
import threading
import time
import urllib.error
import urllib.parse
import urllib.request

# The token endpoint is an in-cluster-ish HTTPS call with a 5-minute-lifespan
# token; a fetch that has not answered in this long is a failure, not a wait.
# Kept well under the harness's 10 s request budget so a dead endpoint
# surfaces as the proxy's 503, never as the caller's own timeout.
FETCH_TIMEOUT_S = 5.0
DEFAULT_EXPIRES_IN_S = 300.0


class TokenError(Exception):
    """A token could not be fetched or parsed. Message names no secret."""


class TokenSource:
    def __init__(
        self,
        token_url: str,
        client_id: str,
        client_secret: str,
        margin_s: float,
    ) -> None:
        self._token_url = token_url
        self._client_id = client_id
        self._client_secret = client_secret
        self._margin_s = margin_s
        self._lock = threading.Lock()
        self._token: str | None = None
        self._expires_at = 0.0  # monotonic clock
        self._fetched_at = 0.0

    def cache_age_s(self) -> float | None:
        """Seconds since the last successful fetch, or None if never fetched."""
        with self._lock:
            if self._fetched_at == 0.0:
                return None
            return time.monotonic() - self._fetched_at

    def token(self) -> str:
        with self._lock:
            now = time.monotonic()
            if self._token is not None and now < self._expires_at - self._margin_s:
                return self._token
            self._fetch()
            assert self._token is not None
            return self._token

    def _fetch(self) -> None:
        body = urllib.parse.urlencode(
            {
                "grant_type": "client_credentials",
                "client_id": self._client_id,
                "client_secret": self._client_secret,
            }
        ).encode()
        request = urllib.request.Request(
            self._token_url,
            data=body,
            headers={
                "Content-Type": "application/x-www-form-urlencoded",
                "Accept": "application/json",
            },
            method="POST",
        )
        try:
            with urllib.request.urlopen(request, timeout=FETCH_TIMEOUT_S) as resp:
                payload = json.loads(resp.read().decode("utf-8"))
        except urllib.error.HTTPError as exc:
            # The status only: an error body could echo request material.
            raise TokenError(f"token endpoint answered HTTP {exc.code}") from None
        except (urllib.error.URLError, OSError, ValueError) as exc:
            raise TokenError(
                f"token endpoint unreachable ({type(exc).__name__})"
            ) from None

        token = payload.get("access_token") if isinstance(payload, dict) else None
        if not token:
            raise TokenError("token response carried no access_token")
        try:
            expires_in = float(payload.get("expires_in", DEFAULT_EXPIRES_IN_S))
        except (TypeError, ValueError):
            expires_in = DEFAULT_EXPIRES_IN_S

        self._token = token
        self._expires_at = time.monotonic() + expires_in
        self._fetched_at = time.monotonic()
