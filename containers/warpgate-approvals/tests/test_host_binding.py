# C03 AC1 cross-host rows — the per-host bearer token binds the request:
# host A's token cannot create for host B, cannot poll B's request, and the
# token→host mapping is authoritative over the body's `host` field.
#
# Run per-directory: python3 -m pytest containers/warpgate-approvals/tests -q

from __future__ import annotations

import hashlib
import json

from conftest import create_request, poll

_SHA_UPTIME = hashlib.sha256(b"uptime").hexdigest()


def test_host_a_cannot_create_for_host_b(server):
    # The body claims host B while presenting A's token: the mapping wins —
    # the request is bound to A (pollable with A, invisible to B) or refused.
    body = {"host": "vm-b", "user": "agent-dev", "command": "uptime",
            "sha256": _SHA_UPTIME, "source_ip": "10.0.22.205"}
    status, text = server.request("POST", "/v1/requests", token=server.tokens["vm-a"], body=body)
    if status >= 400:
        return  # the service refused the mismatch outright — also compliant
    rid = str(json.loads(text)["id"])
    a_status, a_body = poll(server, "vm-a", rid)
    assert a_status == 200, f"the request bound to neither host: A sees {a_status} {a_body!r}"
    b_status, b_body = poll(server, "vm-b", rid)
    assert b_status >= 400, f"host B can see the request created with A's token: {b_status}"


def test_host_a_cannot_poll_b(server):
    status, parsed = create_request(server, "vm-b", "agent-dev", "uptime")
    assert status < 400, f"the legitimate create failed: {status} {parsed!r}"
    rid = str(parsed["id"])
    a_status, a_body = poll(server, "vm-a", rid)
    assert a_status in (403, 404), (
        f"a foreign host token polled another host's record and got {a_status}: {a_body!r}"
    )


def test_token_to_host_mapping_is_authoritative(server):
    # Presenting A's token must land the request on A regardless of anything
    # else in the body: create legitimately as A, verify the owner by polling
    # with each token.
    body = {"host": "vm-a", "user": "agent-dev", "command": "uptime",
            "sha256": _SHA_UPTIME, "source_ip": "10.0.22.205"}
    status, text = server.request("POST", "/v1/requests", token=server.tokens["vm-a"], body=body)
    assert status < 400, f"the legitimate A create failed: {status} {text!r}"
    rid = str(json.loads(text)["id"])
    assert poll(server, "vm-a", rid)[0] == 200
    assert poll(server, "vm-b", rid)[0] >= 400
    assert poll(server, "vm-c", rid)[0] >= 400
