# Owner ruling 2026-12-20: the per-host approval tokens are DROPPED. create
# and poll carry NO caller authentication, and the create body's `host` is a
# self-declared label nothing verifies (http_api's module docstring records the
# regression: anything reachable may open an approval under another host's
# name). These arms pin the NEW contract — the falsifier is RE-INTRODUCING host
# binding: if the service starts requiring a per-host token on create or poll,
# filtering a poll by the caller's host, or checking `host` against an identity,
# the matching arm reddens. A deleted arm would grade nothing; this one keeps
# the teeth on the absence.
#
# The fail-closed core is untouched and graded elsewhere: create field-set +
# command-hash recompute (test_rendering_and_secrets / test_request_lifecycle),
# TTL, rate limits, single-use decision tokens, unknown-user refusal.
#
# Run per-directory: python3 -m pytest containers/warpgate-approvals/tests -q

from __future__ import annotations

import hashlib
import json

_SHA_UPTIME = hashlib.sha256(b"uptime").hexdigest()


def _create_body(host: str) -> dict:
    return {"host": host, "user": "agent-dev", "command": "uptime",
            "sha256": _SHA_UPTIME, "source_ip": "10.0.22.205"}


def test_create_carries_no_caller_auth(server):
    # No Authorization header at all: the create must still land. The old
    # contract bound the request to the token's host; the new one binds to
    # nothing — the host in the body is a label.
    status, text = server.request("POST", "/v1/requests", body=_create_body("vm-b"))
    assert status == 201, (
        f"a tokenless create was refused ({status}): {text!r} — create must "
        "carry no caller authentication (owner ruling 2026-12-20)"
    )
    parsed = json.loads(text)
    assert parsed.get("status") == "pending", (
        f"the tokenless create did not land a pending request: {parsed!r}"
    )


def test_poll_carries_no_caller_auth(server):
    # A poll with no Authorization header resolves the request by id alone.
    status, text = server.request("POST", "/v1/requests", body=_create_body("vm-b"))
    assert status == 201, f"the legitimate create failed: {status} {text!r}"
    rid = str(json.loads(text)["id"])
    poll_status, poll_body = server.request("GET", f"/v1/requests/{rid}?wait=1")
    assert poll_status == 200, (
        f"a tokenless poll was refused ({poll_status}): {poll_body!r} — poll "
        "must carry no caller authentication (owner ruling 2026-12-20)"
    )


def test_host_is_a_self_declared_label(server):
    # `host` is verified against nothing: a create under a host with no token
    # file at all lands, and the record is readable by ANY caller with no
    # per-host visibility. The old contract made the token→host mapping
    # authoritative; the new one has no mapping to be authoritative.
    status, text = server.request(
        "POST", "/v1/requests", body=_create_body("vm-unminted"))
    assert status == 201, (
        f"a create under an un-minted host label was refused ({status}): "
        f"{text!r} — `host` must be a self-declared label, not an identity"
    )
    rid = str(json.loads(text)["id"])
    poll_status, poll_body = server.request("GET", f"/v1/requests/{rid}?wait=1")
    assert poll_status == 200, (
        f"the record created under the label is not pollable ({poll_status}): "
        f"{poll_body!r}"
    )
    view = json.loads(poll_body)
    assert view.get("host") == "vm-unminted", (
        f"the poll echo lost the self-declared label: {view!r}"
    )
    # No per-host visibility: the SAME record is readable again with no
    # identity presented — there is no caller whose host could filter it.
    again_status, _ = server.request("GET", f"/v1/requests/{rid}?wait=1")
    assert again_status == 200, (
        f"the second tokenless poll was refused ({again_status}) — a host "
        "filter is being applied where there should be none"
    )