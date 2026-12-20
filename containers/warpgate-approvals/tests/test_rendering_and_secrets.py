# C03 AC3 + AC4 — token hygiene (no token in logs, ≥128-bit entropy,
# constant-time comparison is a review-run leg) and escaping (a command with
# a control character, a non-ASCII byte and HTML metacharacters renders
# escaped in the notification body AND on the confirm page, whose buttons
# post to /v1/decisions/{id}).
#
# Run per-directory: python3 -m pytest containers/warpgate-approvals/tests -q

from __future__ import annotations

import json
import re
import time

from conftest import create_request, decision_tokens, last_publish_for, poll

EVIL = "echo <script>alert(1)</script>\x01 café $(reboot)"


def _create(server, command=EVIL):
    status, parsed = create_request(server, "vm-a", "agent-dev", command)
    assert status < 400, f"create failed: {status} {parsed!r}"
    return str(parsed["id"])


def test_no_token_in_logs_full_approve_cycle(server):
    rid = _create(server)
    toks = decision_tokens(last_publish_for(server, "warpgate-dev-approvals"))
    server.request("POST", f"/v1/decisions/{rid}", body={"token": toks["approve"]})
    time.sleep(0.5)  # let the log lines drain
    logs = server.logs
    for name, tok in toks.items():
        assert tok not in logs, f"the {name} token appears in a log line"
    # The publish token (env) must not appear either.
    assert "stub-publish-token" not in logs, "the ntfy publish token appears in a log line"


def test_token_entropy(server):
    rid = _create(server)
    toks = decision_tokens(last_publish_for(server, "warpgate-dev-approvals"))
    assert len(toks) == 2, f"expected two decision tokens, got {toks!r}"
    for name, tok in toks.items():
        # secrets.token_urlsafe(32) yields 43 chars; ≥128 bits needs ≥22
        # base64url chars — require the 32-byte class width.
        assert len(tok) >= 40, f"the {name} token is {len(tok)} chars (<128-bit class)"
        assert re.fullmatch(r"[A-Za-z0-9_-]+", tok), f"the {name} token is not urlsafe: {tok!r}"


def test_notification_body_is_escaped(server):
    rid = _create(server)
    pub = last_publish_for(server, "warpgate-dev-approvals")
    body = pub["body"]
    assert "\x01" not in body, "the notification body carries the raw control character"
    assert "<script>" not in body, "the notification body carries raw HTML metacharacters"
    # The command stays identifiable in escaped form.
    assert "caf" in body and ("caf\\u00e9" in body or "caf%C3%A9" in body or "café" in body.replace("\\u00e9", "é")), (
        f"the non-ASCII byte is neither escaped nor intact in the body: {body[:200]!r}"
    )


def test_confirm_page_escaping_and_buttons(server):
    rid = _create(server)
    toks = decision_tokens(last_publish_for(server, "warpgate-dev-approvals"))
    status, html = server.request("GET", f"/v1/confirm/{rid}?token={toks['approve']}")
    assert status == 200, f"the confirm page did not render: {status}"
    assert "<script>" not in html, "the confirm page carries raw HTML metacharacters"
    assert "&lt;script&gt;" in html, "the confirm page does not HTML-escape the command"
    assert f"/v1/decisions/{rid}" in html, (
        "the confirm page's buttons do not post to /v1/decisions/{id}"
    )
    # Both Approve and Deny controls exist.
    assert re.search(r"[Aa]pprove", html) and re.search(r"[Dd]eny", html), (
        "the confirm page lacks the Approve/Deny controls"
    )
