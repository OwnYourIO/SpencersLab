# C16 AC2 — no log line, stdout or stderr can contain a token: the stub
# plants a marker token and the test asserts it never appears in captured
# output across a full request cycle.
#
# Run per-directory: python3 -m pytest containers/warpgate-token-proxy/tests -q

from __future__ import annotations


def test_planted_token_never_reaches_the_logs(proxy):
    marker = proxy.keycloak.marker
    status, _, _ = proxy.request(headers={"Authorization": "Bearer attacker-token"})
    assert status == 200
    # Give any asynchronous logger a moment to flush before grading.
    import time
    time.sleep(0.3)
    logs = proxy.logs
    assert marker not in logs, (
        "C16 AC2: the Keycloak token appears in the proxy's logs"
    )
    assert "attacker-token" not in logs, (
        "C16 AC2: a header value appears in the proxy's logs"
    )


def test_log_fields_are_the_fixed_set(proxy):
    # The logging contract names the fixed field set (method, path, status,
    # upstream, latency, cache age) — a header or body value in a log line
    # would carry the token; the marker leg above is the enforcement, this
    # leg pins that SOME log line exists at all (silent logging would make
    # the marker test vacuously pass).
    proxy.request()
    import time
    time.sleep(0.3)
    assert proxy.logs.strip(), (
        "C16 AC2: the proxy logged nothing across a request — the log "
        "contract (method, path, status, upstream, latency) is unverifiable"
    )