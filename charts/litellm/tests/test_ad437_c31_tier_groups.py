# AD-437 C31 tier groups (agent-test, 2026-12-23).
#
# Grades chunks/C31.md AC1/AC2: Listen ×1, Speak ×2 (ming order 1 on
# glimmer-q4-tp2, breeze order 2 on swift-tp1) and Embedding ×1 beside
# the four bare rows — openai/<served-id> prefix form, api_key none,
# order inside litellm_params, model_info carrying only a distinct id
# (no mode, no custom_llm_provider, no timeout/stream_timeout, no
# max_input_tokens). The bare rows beside them stay model_info-free.

from __future__ import annotations

import pytest

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)


def _rows(cfg):
    return A.model_list(cfg)


def _by_name(cfg, name):
    return [e for e in _rows(cfg) if str(e.get("model_name")) == name]


def test_c31_group_rows_have_the_shipped_shape():
    cfg = A.chart_values()["config"]
    groups = [e for e in _rows(cfg)
              if str(e.get("model_name")) in ("Listen", "Speak", "Embedding")]
    assert len(groups) == 4, f"C31 groups carry {len(groups)} rows, want 4"
    for entry in groups:
        assert A.is_c31_tier_group_row(entry), (
            f"{entry.get('model_name')} row drifts from the C31 shape: {entry}")
        params = entry.get("litellm_params") or {}
        assert str(params.get("model", "")).startswith("openai/"), \
            f"{entry.get('model_name')} model {params.get('model')!r} lacks the openai/ prefix"
        assert "mode" not in params and "custom_llm_provider" not in params, \
            f"{entry.get('model_name')} carries a banned params byte: {params}"
        assert "timeout" not in params and "stream_timeout" not in params, \
            f"{entry.get('model_name')} gained timeouts — group rows carry order only"
        info = entry.get("model_info") or {}
        assert set(info) == {"id"}, \
            f"{entry.get('model_name')} model_info must be id-only: {info}"
    ids = [(e.get("model_info") or {}).get("id") for e in groups]
    assert len(set(ids)) == 4 and all(ids), f"group ids not distinct/non-empty: {ids}"
    # Speak failover order: ming first, breeze second.
    speak = _by_name(cfg, "Speak")
    assert [(e.get("litellm_params") or {}).get("order") for e in speak] == [1, 2]
    assert speak[0]["litellm_params"]["model"] == "openai/ming3-tts-0.5b"
    assert speak[0]["litellm_params"]["api_base"] == \
        "http://gpu-radiance-glimmer-q4-tp2.default.svc.cluster.local:8000/v1"
    assert speak[1]["litellm_params"]["model"] == "openai/breeze-tts-2"
    assert speak[1]["litellm_params"]["api_base"] == \
        "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1"
    assert _by_name(cfg, "Listen")[0]["litellm_params"]["model"] == "openai/qwen3-asr-1.7b"
    assert _by_name(cfg, "Embedding")[0]["litellm_params"]["model"] == "openai/qwen3-embedding-4b"


def test_c31_bare_rows_beside_the_groups_are_unchanged():
    cfg = A.chart_values()["config"]
    for name, host in A.C26_FLEET_BARE_ROWS.items():
        hits = _by_name(cfg, name)
        assert len(hits) == 1 and A.is_c26_fleet_bare_row(hits[0]), (
            f"bare row {name} drifted beside the groups: {hits}")
        assert hits[0]["litellm_params"]["api_base"] == host
        assert "model_info" not in hits[0], f"bare row {name} gained model_info"
    # The 0.6B row still points at gpu-llama-swap, untouched by C31.
    hits = _by_name(cfg, "qwen3-embedding-0.6b")
    assert len(hits) == 1 and A.is_c04_embedding(hits[0])


_ready, _why = A.deps_ready()


@pytest.mark.skipif(not _ready, reason=_why)
def test_c31_group_rows_render():
    cfg = A.rendered_config()
    names = [str(e.get("model_name")) for e in _rows(cfg)]
    assert len(names) == 27, f"render carries {len(names)} rows, want 27 (AD-503 C03 Quick joins)"
    assert names.count("Listen") == 1 and names.count("Speak") == 2 \
        and names.count("Embedding") == 1
    groups = [e for e in _rows(cfg)
              if str(e.get("model_name")) in ("Listen", "Speak", "Embedding")]
    assert len(groups) == 4 and all(A.is_c31_tier_group_row(e) for e in groups), (
        f"rendered C31 groups drifted: {groups}")
    assert not A.uniqueness_violations(cfg), \
        f"rendered uniqueness law fails on the C31 groups: {A.uniqueness_violations(cfg)}"
    assert not A.check_reasoning_effort_levels(cfg), \
        f"id-only group rows must not trip the level census: {A.check_reasoning_effort_levels(cfg)}"