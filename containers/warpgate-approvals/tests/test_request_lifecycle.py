# C03 AC1 — the request lifecycle against a stub ntfy transport: create,
# approve, deny, expiry at the TTL, single-use invalidation, hash mismatch,
# unknown user. Each test names the AC row it grades.
#
# Run per-directory: python3 -m pytest containers/warpgate-approvals/tests -q

from __future__ import annotations

import hashlib
import json
import time

from conftest import create_request, decision_tokens, last_publish_for, poll

TTL_WAIT_S = 5  # the fixture's REQUEST_TTL_S is 3; this clears it with margin


def _rid(parsed: dict) -> str:
    rid = parsed.get("id")
    assert rid, f"the create response carries no id: {parsed!r}"
    return str(rid)


def test_notification_published_for_request(server):
    status, parsed = create_request(server, "vm-a", "agent-dev", "true")
    assert status == 200 or status == 201, f"create failed: {status} {parsed!r}"
    pub = last_publish_for(server, "warpgate-dev-approvals")
    body = pub["body"] + json.dumps(pub["headers"])
    assert "true" in body, "the notification does not carry the command"


def test_admin_path_publishes_higher_priority(server):
    # The dev-path publish needs a dev-user request; both as agent-admin
    # would leave the dev topic unpublished (routing honours the user row).
    create_request(server, "vm-a", "agent-dev", "true")
    dev_pub = last_publish_for(server, "warpgate-dev-approvals")
    create_request(server, "vm-a", "agent-admin", "true")
    admin_pub = last_publish_for(server, "warpgate-admin-approvals")
    dev_p = int(dev_pub["headers"].get("Priority", "3"))
    admin_p = int(admin_pub["headers"].get("Priority", "3"))
    assert admin_p > dev_p, (
        f"the admin publish Priority {admin_p} is not higher than the dev {dev_p}"
    )


def test_approve_flips_status(server):
    status, parsed = create_request(server, "vm-a", "agent-dev", "systemctl restart x")
    rid = _rid(parsed)
    poll_status, poll_body = poll(server, "vm-a", rid)
    assert poll_status == 200 and json.loads(poll_body)["status"] == "pending"
    pub = last_publish_for(server, "warpgate-dev-approvals")
    toks = decision_tokens(pub)
    assert "approve" in toks and "deny" in toks, f"the notification carries no decision tokens: {toks!r}"
    d_status, d_body = server.request("POST", f"/v1/decisions/{rid}", body={"token": toks["approve"]})
    assert d_status == 200, f"the approve decision failed: {d_status} {d_body!r}"
    poll_status, poll_body = poll(server, "vm-a", rid)
    assert json.loads(poll_body)["status"] == "approved", poll_body


def test_deny_flips_status(server):
    _, parsed = create_request(server, "vm-a", "agent-dev", "rm -rf /")
    rid = _rid(parsed)
    pub = last_publish_for(server, "warpgate-dev-approvals")
    toks = decision_tokens(pub)
    d_status, _ = server.request("POST", f"/v1/decisions/{rid}", body={"token": toks["deny"]})
    assert d_status == 200
    _, poll_body = poll(server, "vm-a", rid)
    assert json.loads(poll_body)["status"] == "denied", poll_body


def test_replayed_token_rejected_both_tokens_die_on_first_use(server):
    _, parsed = create_request(server, "vm-a", "agent-dev", "uptime")
    rid = _rid(parsed)
    toks = decision_tokens(last_publish_for(server, "warpgate-dev-approvals"))
    first, _ = server.request("POST", f"/v1/decisions/{rid}", body={"token": toks["approve"]})
    assert first == 200, f"the first decision failed: {first}"
    replay, _ = server.request("POST", f"/v1/decisions/{rid}", body={"token": toks["approve"]})
    assert replay >= 400, f"the replayed approve token was accepted: {replay}"
    sibling, _ = server.request("POST", f"/v1/decisions/{rid}", body={"token": toks["deny"]})
    assert sibling >= 400, f"the sibling token still works after first use: {sibling}"


def test_unanswered_request_expires_at_ttl(server):
    _, parsed = create_request(server, "vm-a", "agent-dev", "uptime")
    rid = _rid(parsed)
    time.sleep(TTL_WAIT_S)
    _, poll_body = poll(server, "vm-a", rid)
    assert json.loads(poll_body)["status"] == "expired", poll_body
    toks = decision_tokens(last_publish_for(server, "warpgate-dev-approvals"))
    late, _ = server.request("POST", f"/v1/decisions/{rid}", body={"token": toks["approve"]})
    assert late >= 400, f"an expired request was approved afterwards: {late}"


def test_hash_mismatch_rejected(server):
    wrong = hashlib.sha256(b"a different command").hexdigest()
    status, _ = create_request(server, "vm-a", "agent-dev", "uptime", sha256=wrong)
    assert status >= 400, f"a hash mismatch was accepted: {status}"


def test_unknown_user_rejected(server):
    status, _ = create_request(server, "vm-a", "root", "uptime")
    assert status >= 400, f"an unknown unix user was accepted: {status}"
    assert not server.stub.published, "an unknown-user request still published to ntfy"
