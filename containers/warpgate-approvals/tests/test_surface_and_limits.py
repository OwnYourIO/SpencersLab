# C03 AC5 + AC6 — the route table is exactly the four endpoints plus
# /health (anything else 404s, no listing endpoint exists), and the decision
# endpoint is rate-limited per source IP and per id with throttling that
# DENIES rather than waits open.
#
# Run per-directory: python3 -m pytest containers/warpgate-approvals/tests -q

from __future__ import annotations

import json

from conftest import create_request, decision_tokens, last_publish_for

CANDIDATE_404_PATHS = [
    "/",
    "/v1/pending",
    "/v1/requests",          # GET is not a route (POST creates, id-scoped GET polls)
    "/v1/decisions",         # the id-scoped path only
    "/admin",
    "/debug",
    "/metrics",
    "/v1/requests/x/status",
    "/v1/confirm",           # the id-scoped path only
]

# Method per candidate: the id-less /v1/decisions is probed with POST (the
# method that carries decisions), everything else with GET.
_METHOD = {"/v1/decisions": "POST"}


def _method(path: str) -> str:
    return _METHOD.get(path, "GET")


def test_health_answers(server):
    status, _ = server.request("GET", "/health")
    assert status == 200, f"/health answered {status}"


def test_unknown_paths_404(server):
    for path in CANDIDATE_404_PATHS:
        method = _method(path)
        status, _ = server.request(method, path)
        assert status == 404, f"{method} {path} answered {status}, want 404 (AC5)"


def test_no_endpoint_lists_pending(server):
    # The walk above covers the listing shapes; additionally, no 2xx on any
    # candidate may carry a record list.
    for path in CANDIDATE_404_PATHS:
        method = _method(path)
        status, body = server.request(method, path)
        if status < 400:
            assert "pending" not in body.lower(), f"{method} {path} leaked a pending listing"


def test_rate_limit_denies_per_ip_and_per_id(server):
    _, parsed = create_request(server, "vm-a", "agent-dev", "uptime")
    rid = str(parsed["id"])
    statuses = []
    for _ in range(30):
        status, _body = server.request("POST", f"/v1/decisions/{rid}",
                                       body={"token": "wrong-token-value-wrong-token-value"})
        statuses.append(status)
    throttled = [s for s in statuses if s in (429, 403)]
    assert throttled, (
        f"30 wrong-token decisions from one IP/id were never throttled: {sorted(set(statuses))}"
    )
    # Throttling denies rather than waits open: no wrong-token attempt may
    # ever carry a success.
    assert not [s for s in statuses if s < 400], f"a wrong-token decision succeeded: {statuses}"
    # The legitimate token still works after the throttle window (the limit
    # is per-attempt, not a lockout of the real decision) — or the service
    # answers it within the window; either way it must not be silently
    # dropped into an approvable state after the fact.
    toks = decision_tokens(last_publish_for(server, "warpgate-dev-approvals"))
    final, _ = server.request("POST", f"/v1/decisions/{rid}", body={"token": toks["approve"]})
    assert final in (200, 429), f"the real decision after throttling answered {final}"
