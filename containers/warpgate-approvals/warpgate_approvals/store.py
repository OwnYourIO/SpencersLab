"""In-memory approval state: pending requests, their single-use tokens, and the
rules that end them.

Nothing here is persisted, and that is the contract (runbook Phase 5: "State may be
in memory: losing a pending request must deny it"). A database would outlive the
process and turn a lost approval into a reusable one.

Two clocks are in play on purpose. Elapsed maths runs on `time.monotonic()` so an
NTP step or a manual date change cannot move a deadline backwards and make an expired
request approvable again; the wall clock appears only in stamps that humans and other
logs read. Expiry is also one-way: once a record leaves `pending` it never returns,
whatever the clock does.
"""

from __future__ import annotations

import hmac
import secrets
import threading
import time
from collections import OrderedDict
from dataclasses import dataclass, field
from datetime import datetime, timedelta, timezone
from typing import Optional

from .audit import AuditLog, now_stamp

STATUS_PENDING = "pending"
STATUS_APPROVED = "approved"
STATUS_DENIED = "denied"
STATUS_EXPIRED = "expired"
TERMINAL_STATUSES = frozenset({STATUS_APPROVED, STATUS_DENIED, STATUS_EXPIRED})

# Decision tokens: 32 bytes of CSPRNG entropy rendered as urlsafe base64 (43
# characters), well past the contract's 128-bit floor and short enough to ride an
# ntfy action body and a form field without editing.
TOKEN_BYTES = 32

# A terminal record stays readable for this long after it ends, so a wrapper that is
# mid-poll still learns *why* its request ended instead of getting a bare 404.
TERMINAL_RETENTION_S = 900.0

# Heap ceiling for the record table. Over the limit the oldest terminal records go
# first, then the oldest expired ones; a live pending record is only ever dropped by
# a flood that leaves nothing else to evict, which denies it — the fail-closed answer.
MAX_RECORDS = 1000

DECISION_APPROVE = "approve"
DECISION_DENY = "deny"

# Closed set of decision outcomes; the HTTP layer maps each to one status code and
# one audit reason, so no free-text from this path can reach a log line.
OUTCOME_APPROVED = "approved"
OUTCOME_DENIED = "denied"
OUTCOME_UNKNOWN_ID = "unknown-id"
OUTCOME_TOKEN_MISMATCH = "token-mismatch"
OUTCOME_STALE = "stale"
OUTCOME_NO_TOKEN = "no-token"
OUTCOME_DECISION_MISMATCH = "decision-mismatch"


def new_id() -> str:
    """Unguessable request id. Not a capability — it names a record that still needs
    a token to act on — but it does appear in URLs, so it must not be enumerable."""
    return secrets.token_urlsafe(16)


@dataclass
class Approval:
    id: str
    host: str
    user: str
    topic: str
    command: str
    sha256: str
    source_ip: str
    created_at: str
    expires_at: str
    status: str = STATUS_PENDING
    decided_at: Optional[str] = None
    decision_source_ip: Optional[str] = None
    # repr=False: a traceback that prints this record must not print the tokens.
    approve_token: str = field(default="", repr=False)
    deny_token: str = field(default="", repr=False)
    created_mono: float = field(default_factory=time.monotonic, repr=False)
    deadline_mono: float = field(default=0.0, repr=False)
    terminal_mono: float = field(default=0.0, repr=False)

    @property
    def remaining_s(self) -> float:
        return max(0.0, self.deadline_mono - time.monotonic())

    def public_view(self) -> dict[str, object]:
        """The poll payload: status plus the hash the wrapper compares against."""
        return {
            "id": self.id,
            "status": self.status,
            "sha256": self.sha256,
            "host": self.host,
            "user": self.user,
            "expires_at": self.expires_at,
            "remaining_s": round(self.remaining_s, 3),
        }


class ApprovalStore:
    def __init__(self, audit: AuditLog, ttl_s: int) -> None:
        self._audit = audit
        self._ttl_s = ttl_s
        self._records: "OrderedDict[str, Approval]" = OrderedDict()
        self._condition = threading.Condition()
        self._sweeper: Optional[threading.Thread] = None
        self._stop = threading.Event()

    @property
    def ttl_s(self) -> int:
        return self._ttl_s

    def start_sweeper(self, interval_s: float = 30.0) -> None:
        self._sweeper = threading.Thread(
            target=self._sweep_forever,
            args=(interval_s,),
            name="approvals-sweep",
            daemon=True,
        )
        self._sweeper.start()

    def stop_sweeper(self) -> None:
        self._stop.set()

    def create(
        self,
        *,
        host: str,
        user: str,
        topic: str,
        command: str,
        sha256: str,
        source_ip: str,
    ) -> Approval:
        now_mono = time.monotonic()
        approval = Approval(
            id=new_id(),
            host=host,
            user=user,
            topic=topic,
            command=command,
            sha256=sha256,
            source_ip=source_ip,
            created_at=now_stamp(),
            expires_at=_wall_in(self._ttl_s),
            approve_token=secrets.token_urlsafe(TOKEN_BYTES),
            deny_token=secrets.token_urlsafe(TOKEN_BYTES),
            created_mono=now_mono,
            deadline_mono=now_mono + self._ttl_s,
        )
        with self._condition:
            self._records[approval.id] = approval
            self._evict_locked()
        return approval

    def discard(self, approval: Approval) -> None:
        """Roll a request back so that nothing about it remains approvable later."""
        with self._condition:
            stored = self._records.get(approval.id)
            if stored is approval:
                del self._records[approval.id]
        approval.approve_token = ""
        approval.deny_token = ""

    def resolve(self, request_id: str) -> Optional[Approval]:
        with self._condition:
            return self._resolve_locked(request_id)

    def wait_for_change(self, request_id: str, timeout_s: float) -> Optional[Approval]:
        """Block until the record leaves `pending` or `timeout_s` elapses."""
        deadline = time.monotonic() + max(0.0, timeout_s)
        with self._condition:
            approval = self._resolve_locked(request_id)
            if approval is None:
                return None
            while approval.status == STATUS_PENDING:
                remaining = deadline - time.monotonic()
                if remaining <= 0:
                    break
                self._condition.wait(remaining)
                approval = self._resolve_locked(request_id)
                if approval is None:
                    return None
            return approval

    def decide(
        self, request_id: str, token: str, peer_ip: str, claimed_decision: Optional[str]
    ) -> tuple[str, Optional[Approval]]:
        """Try to end `request_id` with `token`, recording `peer_ip` as the decider.

        The first value is an outcome code from the `OUTCOME_` set; `approved` and
        `denied` are the only two that took the decision. The second value is the
        record, or None when no record carries that id. A rejected attempt consumes
        nothing: only a taken decision spends the token pair.
        """
        if not token:
            return OUTCOME_NO_TOKEN, None
        with self._condition:
            approval = self._resolve_locked(request_id)
            if approval is None:
                return OUTCOME_UNKNOWN_ID, None
            if approval.status != STATUS_PENDING:
                return OUTCOME_STALE, approval

            # Both compares always run: a short-circuit on the first would make the
            # response time say which token was closer to correct.
            approve_hit = hmac.compare_digest(token, approval.approve_token)
            deny_hit = hmac.compare_digest(token, approval.deny_token)
            if not (approve_hit or deny_hit):
                return OUTCOME_TOKEN_MISMATCH, approval

            chosen = DECISION_APPROVE if approve_hit else DECISION_DENY
            if claimed_decision is not None and claimed_decision != chosen:
                # The caller's own UI disagrees with the token it presented. Refuse
                # rather than guess, and consume nothing: the operator can retry.
                return OUTCOME_DECISION_MISMATCH, approval

            approval.status = (
                STATUS_APPROVED if chosen == DECISION_APPROVE else STATUS_DENIED
            )
            approval.decided_at = now_stamp()
            approval.decision_source_ip = peer_ip
            approval.terminal_mono = time.monotonic()
            # Both tokens die on first use, so a second tap of the sibling button is
            # inert and iOS's non-dismissing notification (ntfy #1728) stays harmless.
            approval.approve_token = ""
            approval.deny_token = ""
            self._audit.emit(
                "decision",
                id=approval.id,
                host=approval.host,
                user=approval.user,
                hash=approval.sha256,
                decision=approval.status,
                decision_source_ip=peer_ip,
                created_at=approval.created_at,
                decided_at=approval.decided_at,
                age_s=round(time.monotonic() - approval.created_mono, 3),
            )
            self._condition.notify_all()
            return approval.status, approval

    def authorize_view(self, request_id: str, token: str) -> Optional[Approval]:
        """Say whether `token` still opens the confirm page for this request.

        Viewing consumes nothing: the admin path's whole point is that the approver
        reads the command before deciding, and a page load must not spend a token.
        """
        if not token:
            return None
        with self._condition:
            approval = self._resolve_locked(request_id)
            if approval is None:
                return None
            approve_hit = hmac.compare_digest(token, approval.approve_token)
            deny_hit = hmac.compare_digest(token, approval.deny_token)
            return approval if (approve_hit or deny_hit) else None

    def sweep(self) -> None:
        with self._condition:
            self._evict_locked()

    def _resolve_locked(self, request_id: str) -> Optional[Approval]:
        approval = self._records.get(request_id)
        if approval is None:
            return None
        if (
            approval.status == STATUS_PENDING
            and time.monotonic() >= approval.deadline_mono
        ):
            self._expire_locked(approval)
        return approval

    def _expire_locked(self, approval: Approval) -> None:
        approval.status = STATUS_EXPIRED
        approval.decided_at = now_stamp()
        approval.terminal_mono = time.monotonic()
        approval.approve_token = ""
        approval.deny_token = ""
        self._audit.emit(
            "request.expired",
            id=approval.id,
            host=approval.host,
            user=approval.user,
            hash=approval.sha256,
            decision=STATUS_EXPIRED,
            created_at=approval.created_at,
            expired_at=approval.decided_at,
        )
        self._condition.notify_all()

    def _evict_locked(self) -> None:
        now_mono = time.monotonic()
        stale = [
            rid
            for rid, approval in self._records.items()
            if approval.status in TERMINAL_STATUSES
            and now_mono - approval.terminal_mono >= TERMINAL_RETENTION_S
        ]
        for rid in stale:
            del self._records[rid]
        overflow = len(self._records) - MAX_RECORDS
        if overflow <= 0:
            return
        closable = [
            rid
            for rid, approval in self._records.items()
            if approval.status in {STATUS_APPROVED, STATUS_DENIED, STATUS_EXPIRED}
        ]
        for rid in closable[:overflow]:
            del self._records[rid]
        for rid in list(self._records)[: max(0, overflow - len(closable))]:
            del self._records[rid]

    def _sweep_forever(self, interval_s: float) -> None:
        while not self._stop.wait(interval_s):
            self.sweep()


def _wall_in(seconds: int) -> str:
    return (datetime.now(timezone.utc) + timedelta(seconds=seconds)).isoformat()
