# AD-437 C26 LiteLLM bare rows (agent-test, 2026-12-23).
#
# Grades chunks/C26.md AC2: bare rows on the AD-441 surface —
# qwen3-asr-1.7b, ming3-tts-0.5b, qwen3-embedding-4b — prefix-form
# `openai/<id>`, api_key none, and NO model_info (dispatch is
# endpoint-driven; `mode: audio_speech` is not a valid ModelGroupInfo
# mode in 1.114.2). [AD-437 C29/C30/C31, dated 2026-12-23: ming
# repointed to glimmer-q4-tp2 (C29), breeze-tts-2 joined on swift-tp1
# (C30) and the Listen/Speak/Embedding groups sit beside the bare
# rows (C31) — census 26 total, the 18 AD-441 rows byte-identical
# otherwise.] The existing qwen3-embedding-0.6b row stays on
# gpu-llama-swap.

from __future__ import annotations

import pytest
import yaml

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)

FLEET_HOST = "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1"
PASSTHROUGH = "http://gpu-llama-swap.default.svc.cluster.local:8080/v1"


def _rows(cfg):
    return [e for e in A.model_list(cfg)]


def _by_name(cfg, name):
    return [e for e in _rows(cfg) if str(e.get("model_name")) == name]


def test_c26_four_bare_rows_have_the_shipped_shape():
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    cfg = A.rendered_config()
    for name in ("qwen3-asr-1.7b", "ming3-tts-0.5b", "qwen3-embedding-4b", "breeze-tts-2"):
        hits = _by_name(cfg, name)
        assert len(hits) == 1, f"{name} ×{len(hits)}, want exactly one bare row"
        entry = hits[0]
        assert A.is_c26_fleet_bare_row(entry), (
            f"{name} does not match the C26 bare-row identity: {entry}")
        params = entry.get("litellm_params") or {}
        assert params.get("model") == f"openai/{name}", (
            f"{name} model {params.get('model')!r}, want openai/{name}")
        # Ming rides glimmer-q4-tp2 since C29; the other three ride swift.
        assert params.get("api_base") == A.C26_FLEET_BARE_ROWS[name], (
            f"{name} api_base {params.get('api_base')!r}, want {A.C26_FLEET_BARE_ROWS[name]}")
        assert params.get("api_key") == "none", f"{name} api_key {params.get('api_key')!r}"
        assert "model_info" not in entry, (
            f"{name} carries model_info — bare rows are endpoint-driven, no model_info")
        assert "mode" not in params and "custom_llm_provider" not in params, (
            f"{name} carries a mode/custom_llm_provider byte — C26 bans both")


def test_c26_bare_rows_in_values_yaml_too():
    """The values file (not just the render) carries the four bare rows
    in shape — a template-level drop would leave this green."""
    cfg = A.chart_values()["config"]
    for name in ("qwen3-asr-1.7b", "ming3-tts-0.5b", "qwen3-embedding-4b", "breeze-tts-2"):
        hits = _by_name(cfg, name)
        assert len(hits) == 1 and A.is_c26_fleet_bare_row(hits[0]), (
            f"values.yaml {name} row drifted: {hits}")


def test_c26_embedding_0_6b_stays_on_gpu_llama_swap():
    """AC2: the 0.6B row is left pointing at gpu-llama-swap (unshipped
    Radiance lane; repoint only if the owner later wants the drop-in)."""
    cfg = A.chart_values()["config"]
    hits = _by_name(cfg, "qwen3-embedding-0.6b")
    assert len(hits) == 1, f"qwen3-embedding-0.6b ×{len(hits)}, want ×1"
    assert A.is_c04_embedding(hits[0]), (
        f"0.6B row moved off its gpu-llama-swap identity: {hits[0]}")
    assert hits[0]["litellm_params"]["api_base"] == PASSTHROUGH


def test_c26_census_is_26_and_no_alias_or_fallback_moves():
    """AC2 (re-pinned C29/C30/C31 + AD-503 C03): 27 rows total — AD-441 18 + four
    bare rows + Listen/Speak/Embedding groups — zero route:* rows,
    model_group_alias stays the 4 trio keys and
    context_window_fallbacks stays 3 entries."""
    cfg = A.chart_values()["config"]
    names = [str(e.get("model_name")) for e in A.model_list(cfg)]
    # AD-519: 27 -> 28 (spellbreak lane row) -> 29 (C07 spellbreak Medium seat).
    # AD-537: 29 -> 32 (the Uncensored pair + the swift-spellbreak child lane row).
    assert len(names) == 32, f"model_list has {len(names)} rows, want 32 (AD-519 lane + seat; AD-537 pair + child lane)"
    assert names.count("Listen") == 1 and names.count("Speak") == 2 \
        and names.count("Embedding") == 1, \
        f"C31 group counts drifted: Listen×{names.count('Listen')} Speak×{names.count('Speak')} Embedding×{names.count('Embedding')}"
    assert not [n for n in names if n.startswith("route:")], "route:* rows survive"
    rs = cfg.get("router_settings") or {}
    assert len(rs.get("model_group_alias") or {}) == 4, (
        f"model_group_alias has {len(rs.get('model_group_alias') or {})} keys, want 4 (C26 adds none)")
    assert len(rs.get("context_window_fallbacks") or {}) == 3, (
        f"context_window_fallbacks has {len(rs.get('context_window_fallbacks') or {})} entries, want 3")