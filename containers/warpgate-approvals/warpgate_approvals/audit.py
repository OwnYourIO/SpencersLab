"""Structured audit lines: one JSON object per line, on stderr.

T-15 of the runbook reconciles this log against Warpgate's exec log and the ToolHive
audit log for the same command, so every line that describes a request carries
`id`, `host`, `user` and the full `hash`. Stdout stays empty: the container's stdout
is reserved for anything the runtime wants to echo, and the log shipper reads stderr.

The hygiene rule this module exists to enforce is that a token never reaches a log
line, an error message or a traceback. Two consequences shape the API below: callers
pass closed-set reason codes rather than free text describing a failure, and nothing
in this module accepts a whole request object it might decide to serialise.
"""

from __future__ import annotations

import json
import sys
from datetime import datetime, timezone
from typing import Any, TextIO


def now_stamp() -> str:
    """Wall-clock stamp for log lines and API payloads.

    Elapsed maths never uses this: expiry is evaluated on the monotonic clock so a
    wall-clock jump (an NTP correction mid-approval) cannot make an expired request
    approvable again.
    """
    return datetime.now(timezone.utc).isoformat()


class AuditLog:
    def __init__(self, stream: TextIO | None = None) -> None:
        self._stream = stream if stream is not None else sys.stderr

    def emit(self, event: str, **fields: Any) -> None:
        record: dict[str, Any] = {"ts": now_stamp(), "event": event}
        record.update(fields)
        try:
            line = json.dumps(record, separators=(",", ":"), default=str)
        except (TypeError, ValueError):
            # A non-serialisable field is a bug in a call site, not a reason to lose
            # the line: fall back to the two facts that always exist.
            line = json.dumps(
                {"ts": record["ts"], "event": event, "detail": "unserialisable"}
            )
        self._stream.write(line + "\n")
        self._stream.flush()
