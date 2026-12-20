"""The ntfy publish leg.

Every failure mode here has exactly one job: turn into a denial at the caller. That
is why the error type carries a closed reason code instead of the upstream message —
an ntfy error body or a transport exception string can echo a URL or a header, and a
header here is the publish token. Nothing raised from this module is ever logged
verbatim; the caller logs `reason.publish-failed.<kind>`.
"""

from __future__ import annotations

import socket
import ssl
import urllib.error
import urllib.request

from .config import Config
from .render import PublishContent

# Bounded so a ntfy server that accepts the connection and then stalls cannot hold
# the wrapper's create call open past its own timeout: the publish deadline is what
# turns "ntfy is wedged" into a prompt denial.
NTFY_PUBLISH_TIMEOUT_S = 5.0


class PublishError(Exception):
    def __init__(self, kind: str) -> None:
        super().__init__(f"ntfy publish failed: {kind}")
        self.kind = kind


# Transport failure taxonomy. The kinds are what the audit line records; the upstream
# exception text is never carried, because a transport error here can quote the URL it
# was talking to and this module is the one that holds the publish token.
_REASON_KINDS = (
    (ConnectionRefusedError, "refused"),
    (TimeoutError, "timeout"),
    (ssl.SSLError, "tls"),
    (socket.gaierror, "dns"),
)


class _RefuseRedirect(urllib.request.HTTPRedirectHandler):
    """A publish must land on the configured ntfy origin and nowhere else.

    urllib would otherwise follow a 3xx and re-send the request headers — including
    the `Authorization: Bearer <publish token>` — to whatever host the redirect
    names. Letting that happen would hand the token to any party that can make the
    ntfy origin answer with a redirect.
    """

    def redirect_request(self, req, fp, code, msg, headers, newurl):  # noqa: ANN001, D102
        return None


_OPENER = urllib.request.build_opener(_RefuseRedirect())


def publish(config: Config, topic: str, content: PublishContent) -> None:
    request = urllib.request.Request(
        f"{config.ntfy_base_url}/{topic}",
        data=content.body.encode("utf-8"),
        method="POST",
    )
    request.add_header("Authorization", f"Bearer {config.ntfy_publish_token}")
    for name, value in content.headers.items():
        request.add_header(name, value)

    try:
        with _OPENER.open(request, timeout=NTFY_PUBLISH_TIMEOUT_S) as response:
            status = getattr(response, "status", 200)
            if not 200 <= status < 300:
                raise PublishError(f"status-{status}")
    except urllib.error.HTTPError as exc:
        raise PublishError(f"status-{exc.code}") from None
    except TimeoutError:
        raise PublishError("timeout") from None
    except urllib.error.URLError as exc:
        raise PublishError(_classify(exc.reason)) from None
    except OSError:
        raise PublishError("unreachable") from None


def _classify(reason: object) -> str:
    for exception_type, kind in _REASON_KINDS:
        if isinstance(reason, exception_type):
            return kind
    return "unreachable"
