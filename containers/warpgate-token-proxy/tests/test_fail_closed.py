# C16 AC1 — fail-closed rules and the startup contract: a failed token
# fetch is a 503 from the proxy and NEVER a forwarded anonymous request;
# a missing env value aborts startup with a named message.
#
# Run per-directory: python3 -m pytest containers/warpgate-token-proxy/tests -q

from __future__ import annotations

import time

from conftest import KeycloakStub, TokenProxy, UpstreamStub


def test_token_endpoint_failure_is_503_without_upstream_call():
    kc = KeycloakStub()
    up = UpstreamStub()
    p = TokenProxy(keycloak=kc, upstream=up)
    try:
        kc.mode = "error"
        status, _, _ = p.request()
        assert status == 503, (
            f"C16 AC1: a failed token fetch answered {status}, want 503"
        )
        assert len(up.requests) == 0, (
            "C16 AC1: an anonymous request was forwarded while the token "
            "fetch was failing"
        )
    finally:
        p.close()


def test_unreachable_keycloak_is_503():
    kc = KeycloakStub()
    up = UpstreamStub()
    p = TokenProxy(keycloak=kc, upstream=up)
    try:
        kc.stop()  # the token endpoint dies entirely
        status, _, _ = p.request(timeout=10)
        assert status == 503, (
            f"C16 AC1: an unreachable Keycloak answered {status}, want 503"
        )
        assert len(up.requests) == 0, (
            "C16 AC1: an anonymous request was forwarded with no token"
        )
    finally:
        p.close()


def test_missing_env_aborts_startup_with_a_named_message():
    # Each roster value is mandatory: dropping one must abort startup and
    # name the variable (the config module is env-only and fail-closed).
    for var in ("TOKEN_URL", "UPSTREAM_URL", "CLIENT_ID_FILE",
                "CLIENT_SECRET_FILE", "LISTEN_PORT", "REFRESH_MARGIN_S"):
        p = TokenProxy(drop_env=(var,), ready_required=False)
        rc = p._proc.wait(timeout=15)
        assert rc != 0, (
            f"C16 AC1: the proxy started without {var} — config is not fail-closed"
        )
        time.sleep(0.2)  # let the drain threads finish before grading logs
        logs = p.logs
        assert var in logs, (
            f"C16 AC1: startup abort for missing {var} does not name it"
        )
        p.close()


def test_healthz_does_not_touch_keycloak():
    kc = KeycloakStub()
    p = TokenProxy(keycloak=kc)
    try:
        for _ in range(3):
            status, _, _ = p.request("/healthz")
            assert status == 200, f"C16: /healthz answered {status}"
        assert kc.fetches == 0, (
            "C16: /healthz fetched a token — the probe must not touch Keycloak"
        )
    finally:
        p.close()