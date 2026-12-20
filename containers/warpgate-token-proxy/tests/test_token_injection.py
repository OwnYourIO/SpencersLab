# C16 AC1 — token acquisition, caching, refresh, single-flight, and the
# unconditional Authorization replacement (chunks/C16.md AC1).
#
# Run per-directory: python3 -m pytest containers/warpgate-token-proxy/tests -q

from __future__ import annotations

import threading
import time

from conftest import KeycloakStub, TokenProxy


def test_token_fetched_once_and_cached(proxy):
    for _ in range(5):
        status, _, _ = proxy.request()
        assert status == 200
    assert proxy.keycloak.fetches == 1, (
        f"C16 AC1: the token was fetched {proxy.keycloak.fetches} times across "
        "5 requests — it must be cached"
    )


def test_refresh_at_expiry_minus_margin():
    # A 2 s expiry with a 1 s margin: the first request fetches; a request
    # after the margin has elapsed must trigger a second fetch.
    p = TokenProxy(expires_in=2, margin_s="1")
    try:
        p.request()
        assert p.keycloak.fetches == 1
        time.sleep(1.5)
        p.request()
        assert p.keycloak.fetches == 2, (
            "C16 AC1: no refresh at expiry - REFRESH_MARGIN_S — the cached "
            "token was reused past its refresh point"
        )
    finally:
        p.close()


def test_single_flight_under_concurrency():
    # A slow token endpoint plus N concurrent cold requests must collapse
    # to ONE fetch (no thundering herd against Keycloak).
    kc = KeycloakStub(delay_s=0.4)
    p = TokenProxy(keycloak=kc)
    try:
        results = []

        def hit():
            results.append(p.request()[0])

        threads = [threading.Thread(target=hit) for _ in range(8)]
        for t in threads:
            t.start()
        for t in threads:
            t.join(timeout=20)
        assert all(s == 200 for s in results), f"C16 AC1: cold-request statuses {results}"
        assert kc.fetches == 1, (
            f"C16 AC1: {kc.fetches} concurrent token fetches — single-flight is not armed"
        )
    finally:
        p.close()


def test_caller_authorization_is_replaced(proxy):
    status, _, _ = proxy.request(headers={"Authorization": "Bearer attacker-token"})
    assert status == 200
    assert len(proxy.upstream.requests) == 1
    fwd = proxy.upstream.requests[0]["headers"]
    got = fwd.get("Authorization") or fwd.get("authorization") or ""
    assert "attacker-token" not in got, (
        "C16 AC1: the caller's Authorization header was forwarded — the "
        "proxy must ALWAYS replace it"
    )
    assert got.startswith("Bearer "), (
        f"C16 AC1: upstream Authorization {got!r} is not a Bearer token"
    )


def test_other_headers_and_session_id_round_trip(proxy):
    status, _, _ = proxy.request(headers={
        "Mcp-Session-Id": "sess-42",
        "Content-Type": "application/json",
        "X-Custom": "keep-me",
    })
    assert status == 200
    fwd = proxy.upstream.requests[0]["headers"]
    lowered = {k.lower(): v for k, v in fwd.items()}
    assert lowered.get("mcp-session-id") == "sess-42", (
        "C16 AC1: Mcp-Session-Id did not round-trip"
    )
    assert lowered.get("x-custom") == "keep-me", (
        "C16 AC1: a non-Authorization header was dropped"
    )