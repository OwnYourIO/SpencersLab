"""Fixed-window attempt counters for the two unauthenticated-ish surfaces.

Both the decision endpoint and the create endpoint are reachable by anyone who can
open a socket to the pod (the decision endpoint carries its capability in the body,
so there is no session to rate-limit against). The counters are therefore keyed by
what the caller cannot fake cheaply: the peer address of the connection, plus the
request id for the decision surface.

`X-Forwarded-For` is deliberately not consulted. Behind the C08 Ingress every approver
arrives from the Traefik pod address anyway, so the forwarded header would add nothing
the limiter needs and would hand any caller on the pod network the ability to choose
its own throttle bucket.

Throttling denies: a caller over the limit is refused outright rather than queued, so
the worst a flood can achieve is that real approvals land in the wrapper's timeout.
"""

from __future__ import annotations

import threading
import time
from collections import deque
from typing import Deque, Dict

# Bound on the counter table itself: a flood of distinct ids grows it no further.
# Past the ceiling an unseen key is refused instead of the table being cleared —
# wiping the counters is the one thing an attacker driving the flood wants, because
# it un-throttles the bucket they are already hammering.
MAX_TRACKED_KEYS = 50_000


class RateLimiter:
    def __init__(self, window_s: int, ceiling: int = MAX_TRACKED_KEYS) -> None:
        self._window_s = float(window_s)
        self._ceiling = ceiling
        self._hits: Dict[str, Deque[float]] = {}
        self._lock = threading.Lock()

    def allow(self, scope: str, key: str, limit: int) -> bool:
        """Count one attempt against `limit` per window and say whether it passes."""
        now = time.monotonic()
        bucket = f"{scope}\x00{key}"
        with self._lock:
            hits = self._hits.get(bucket)
            if hits is None:
                if len(self._hits) >= self._ceiling:
                    self._prune_locked(now)
                if len(self._hits) >= self._ceiling:
                    return False
                hits = deque()
                self._hits[bucket] = hits
            self._drop_old(hits, now)
            if len(hits) >= limit:
                return False
            hits.append(now)
            return True

    def _drop_old(self, hits: Deque[float], now: float) -> None:
        cutoff = now - self._window_s
        while hits and hits[0] <= cutoff:
            hits.popleft()

    def _prune_locked(self, now: float) -> None:
        stale = [
            bucket
            for bucket, hits in self._hits.items()
            if not hits or hits[-1] <= now - self._window_s
        ]
        for bucket in stale:
            del self._hits[bucket]
