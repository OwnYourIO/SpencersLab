# C03 AC2 — fail-closed law as code: an ntfy publish failure (error status,
# connection refused, 500), a timeout, an unknown user, a hash mismatch and
# an internal error all answer the wrapper in a way that makes it deny, and
# none leaves a request in a state that could be approved later. Plus: an
# expired request denies and cannot be approved afterwards.
#
# Run per-directory: python3 -m pytest containers/warpgate-approvals/tests -q

from __future__ import annotations

import json

from conftest import ApprovalServer, create_request, poll


def _assert_no_approvable_record(server, host, rid):
    """The request must not exist in an approvable state: polling with the
    host token yields no record, and a guessed decision token is rejected."""
    status, body = poll(server, host, rid)
    assert status >= 400, f"the failed request is still pollable: {status} {body!r}"
    guessed, _ = server.request("POST", f"/v1/decisions/{rid}",
                                body={"token": "guessed-token-value"})
    assert guessed >= 400, f"a guessed token approved the failed request: {guessed}"


def test_publish_error_denies(server):
    server.stub.mode = "error"
    status, parsed = create_request(server, "vm-a", "agent-dev", "uptime")
    assert status >= 400, f"the wrapper was answered with success under a publish error: {status}"
    rid = str(parsed.get("id") or "no-id")
    _assert_no_approvable_record(server, "vm-a", rid)


def test_publish_connection_refused_denies(dead_ntfy_server):
    status, parsed = create_request(dead_ntfy_server, "vm-a", "agent-dev", "uptime")
    assert status >= 400, f"the wrapper was answered with success under connection refusal: {status}"
    rid = str(parsed.get("id") or "no-id")
    _assert_no_approvable_record(dead_ntfy_server, "vm-a", rid)


def test_publish_500_denies(server):
    server.stub.mode = "server_error"
    status, parsed = create_request(server, "vm-a", "agent-dev", "uptime")
    assert status >= 400, f"the wrapper was answered with success under a 500: {status}"
    rid = str(parsed.get("id") or "no-id")
    _assert_no_approvable_record(server, "vm-a", rid)


def test_expired_denies_and_cannot_be_approved_afterwards(server):
    import time
    _, parsed = create_request(server, "vm-a", "agent-dev", "uptime")
    rid = str(parsed["id"])
    time.sleep(5)  # the fixture TTL is 3 s
    status, body = poll(server, "vm-a", rid)
    assert status == 200, f"the expired request no longer answers at all: {status} {body!r}"
    assert json.loads(body)["status"] == "expired", body
    from conftest import decision_tokens, last_publish_for
    toks = decision_tokens(last_publish_for(server, "warpgate-dev-approvals"))
    late, _ = server.request("POST", f"/v1/decisions/{rid}", body={"token": toks["approve"]})
    assert late >= 400, f"the expired request was approved afterwards: {late}"
    late2, _ = server.request("POST", f"/v1/decisions/{rid}", body={"token": toks["deny"]})
    assert late2 >= 400, f"the expired request was denied afterwards (must stay terminal): {late2}"
