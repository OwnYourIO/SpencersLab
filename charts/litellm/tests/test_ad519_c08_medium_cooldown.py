# AD-519 C08 Medium cooldown shape (agent-dev, 2026-12-30).
#
# The walk cost was a cooldown-threshold artefact: with allowed_fails
# unset a connection-refused hosted_vllm lane is never cooled on first
# failure, so every Medium request re-paid the dead orders. This suite
# pins the scoped fix against parsed values.yaml (not golden-string
# matching): all four Medium members cool on first counted failure for
# 60 s, orders 1-3 try once, and the live tail keeps the global retry
# budget. It reads the source, so a stale golden cannot mask a shape
# change; the golden parity arm lives in test_config_golden.py.
# The live-probe leg (does 1.115.1 cool a refused lane?) is coord/deploy
# owned — this suite proves the shape only, never the latency.

from __future__ import annotations

import json

import airouter_testlib as A

MEDIUM_IDS = [
    "medium-glimmer-q4-tp2",
    "medium-swift-flash-tp2",
    "medium-flash-tp2",
    "medium-glimmer-spellbreak-tp2",
]

# AC4 out-of-scope keys: affinity, background health checks, and the
# knobs that do not exist in the pinned surface.
FORBIDDEN_KEYS = (
    "session_affinity",
    "optional_pre_call_checks",
    "model_group_affinity_config",
    "deployment_affinity",
    "deployment_affinity_ttl_seconds",
    "background_health_checks",
    "health_check_interval",
    "use_background_health_checks",
    "allowed_fails_policy",
    "health_check_retries",
    "routing_strategy_args",
    "fallbacks",
)


def cfg():
    return A.chart_values()["config"]


def members():
    return [e for e in A.model_list(cfg()) if str(e.get("model_name")) == "Medium"]


def test_all_four_medium_members_cool_on_first_failure():
    """AC1: every Medium member carries model_info.allowed_fails == 0
    and model_info.cooldown_time == 60, in list order 1-4; no
    non-Medium row gains either key."""
    found = members()
    assert len(found) == 4, f"Medium has {len(found)} rows, want 4"
    for entry in found:
        info = entry.get("model_info") or {}
        assert info.get("id") in MEDIUM_IDS, f"unexpected Medium member: {info!r}"
        assert info.get("allowed_fails") == 0, (
            f"Medium {info.get('id')!r} allowed_fails is {info.get('allowed_fails')!r}, "
            "want 0 (first counted failure cools)"
        )
        assert info.get("cooldown_time") == 60, (
            f"Medium {info.get('id')!r} cooldown_time is {info.get('cooldown_time')!r}, "
            "want 60 (per-deployment hold-out)"
        )
    assert [(e.get("model_info") or {}).get("id") for e in found] == MEDIUM_IDS, \
        "Medium members are not in order 1/2/3/4 by model_info.id"
    for entry in A.model_list(cfg()):
        if str(entry.get("model_name")) == "Medium":
            continue
        info = entry.get("model_info") or {}
        assert "allowed_fails" not in info and "cooldown_time" not in info, (
            f"non-Medium row {entry.get('model_name')!r} gained a cooldown key: {info!r}"
        )


def test_cooldown_keys_never_under_litellm_params():
    """AC1 placement: allowed_fails/cooldown_time live in model_info,
    never litellm_params (there they would leak into the upstream
    request), on any row."""
    for entry in A.model_list(cfg()):
        params = entry.get("litellm_params") or {}
        assert "allowed_fails" not in params and "cooldown_time" not in params, (
            f"{entry.get('model_name')!r} carries a cooldown key under litellm_params: {params!r}"
        )


def test_orders_1_to_3_try_once_order_4_inherits_global():
    """AC2: litellm_params.num_retries == 0 on orders 1-3 only; order 4
    has no num_retries key and inherits the global 2. The global
    router_settings.num_retries stays 2, retry_after stays 2."""
    found = members()
    assert [(e.get("litellm_params") or {}).get("order") for e in found] == [1, 2, 3, 4], \
        "Medium orders are not 1/2/3/4 in list order"
    for entry in found[:3]:
        assert (entry.get("litellm_params") or {}).get("num_retries") == 0, (
            f"Medium order:{(entry.get('litellm_params') or {}).get('order')} "
            "num_retries is not 0 (one attempt per dead level)"
        )
    assert "num_retries" not in (found[3].get("litellm_params") or {}), \
        "order 4 (live tail) must not carry num_retries — it inherits the global 2"
    rs = cfg().get("router_settings") or {}
    assert rs.get("num_retries") == 2, f"global num_retries is {rs.get('num_retries')!r}, want 2"
    assert rs.get("retry_after") == 2, f"global retry_after is {rs.get('retry_after')!r}, want 2"


def test_router_settings_untouched():
    """AC3: the global shape stays put — cooldown_time 15 (every other
    group's default), simple-shuffle, max_fallbacks 3, no fallbacks key
    anywhere, exactly 3 context_window_fallbacks entries, 4
    model_group_alias keys, health-check routing and pre-call checks on,
    timeout/stream_timeout 7200."""
    rs = cfg().get("router_settings") or {}
    assert rs.get("cooldown_time") == 15, \
        f"global cooldown_time is {rs.get('cooldown_time')!r}, want 15 (Medium override is per-deployment)"
    assert rs.get("routing_strategy") == "simple-shuffle", \
        f"routing_strategy is {rs.get('routing_strategy')!r}, want simple-shuffle"
    assert rs.get("max_fallbacks") == 3, f"max_fallbacks is {rs.get('max_fallbacks')!r}, want 3"
    assert rs.get("timeout") == 7200 and rs.get("stream_timeout") == 7200, \
        f"router timeout/stream_timeout drifted: {rs.get('timeout')!r}/{rs.get('stream_timeout')!r}"
    assert rs.get("enable_health_check_routing") is True, \
        "enable_health_check_routing must stay true (reactive-only, D41)"
    assert rs.get("enable_pre_call_checks") is True, "enable_pre_call_checks must stay true"
    assert len(rs.get("context_window_fallbacks") or {}) == 3, \
        f"context_window_fallbacks has {len(rs.get('context_window_fallbacks') or {})} entries, want 3"
    assert len(rs.get("model_group_alias") or {}) == 4, \
        f"model_group_alias has {len(rs.get('model_group_alias') or {})} keys, want 4"
    assert "fallbacks" not in rs, "fallbacks appeared in router_settings — Medium has no cross-group escape"
    assert "fallbacks" not in cfg(), "fallbacks appeared at config top level"


def test_no_new_affinity_or_health_check_keys():
    """AC4: no session/deployment affinity, background health checks,
    allowed_fails_policy, health_check_retries, or routing_strategy_args
    anywhere in the parsed config (general_settings or router_settings)."""
    for section in ("general_settings", "router_settings"):
        block = cfg().get(section) or {}
        for key in FORBIDDEN_KEYS:
            assert key not in block, f"{section}.{key} appeared — out of C08 scope"
    # session_affinity as a pre-call check value would hide in a list,
    # not a key — scan the serialized config for the bare token.
    assert "session_affinity" not in json.dumps(cfg()), \
        "session_affinity present in the config — explicitly out of C08"
    for entry in A.model_list(cfg()):
        info = entry.get("model_info") or {}
        assert "allowed_fails_policy" not in info, \
            f"{entry.get('model_name')!r} carries allowed_fails_policy — out of scope"
