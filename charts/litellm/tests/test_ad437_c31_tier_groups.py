# AD-437 C31 tier groups (agent-test, 2026-12-23).
#
# Grades chunks/C31.md AC1/AC2: Listen ×1, Speak ×2 (ming order 1 on
# glimmer-q4-tp2, breeze order 2 on swift-tp1) and Embedding ×1 beside
# the four bare rows — openai/<served-id> prefix form, api_key none,
# order inside litellm_params, model_info carrying a distinct id and
# (no custom_llm_provider, no timeout/stream_timeout, no
# max_input_tokens). Re-pinned by feat-voice-pipecat-ha C10 (2026-12-27):
# the dev trace proved LiteLLM v1.115.1 reads config model_info.mode
# into group info, so the Listen row alone carries
# mode: audio_transcription; Speak/Embedding stay id-only
# (ModelGroupInfo.mode has no TTS/audio_speech literal). The bare
# rows beside them stay model_info-free.

from __future__ import annotations

import pytest

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)


def _rows(cfg):
    return A.model_list(cfg)


def _by_name(cfg, name):
    return [e for e in _rows(cfg) if str(e.get("model_name")) == name]


def _is_listen_group_row(entry: dict) -> bool:
    """The C31 shape for the one row the C10 re-pin excepts: the
    is_c31_tier_group_row identity (model, api_base, order from
    the C31 table, exact param/entry key sets) with model_info
    carrying {id, mode: audio_transcription} instead of id-only.
    The helper grades id-only only, so Listen cannot use it."""
    info = entry.get("model_info") or {}
    want = A.C31_TIER_GROUPS.get((str(entry.get("model_name")), info.get("id")))
    if want is None or set(info) != {"id", "mode"} \
            or info.get("mode") != "audio_transcription":
        return False
    model, api_base, order = want
    params = entry.get("litellm_params") or {}
    return (set(params) == {"model", "api_base", "api_key", "order"}
            and params.get("model") == model
            and params.get("api_base") == api_base
            and params.get("api_key") == "none"
            and params.get("order") == order
            and set(entry) == {"model_name", "litellm_params", "model_info"})


def _is_group_row(entry: dict) -> bool:
    """C31 shape dispatch: Listen via its C10-excepted shape,
    every other group row via the id-only helper."""
    return _is_listen_group_row(entry) \
        if str(entry.get("model_name")) == "Listen" \
        else A.is_c31_tier_group_row(entry)


def test_c31_group_rows_have_the_shipped_shape():
    cfg = A.chart_values()["config"]
    groups = [e for e in _rows(cfg)
              if str(e.get("model_name")) in ("Listen", "Speak", "Embedding")]
    assert len(groups) == 4, f"C31 groups carry {len(groups)} rows, want 4"
    for entry in groups:
        assert _is_group_row(entry), (
            f"{entry.get('model_name')} row drifts from the C31 shape: {entry}")
        params = entry.get("litellm_params") or {}
        assert str(params.get("model", "")).startswith("openai/"), \
            f"{entry.get('model_name')} model {params.get('model')!r} lacks the openai/ prefix"
        assert "mode" not in params and "custom_llm_provider" not in params, \
            f"{entry.get('model_name')} carries a banned params byte: {params}"
        assert "timeout" not in params and "stream_timeout" not in params, \
            f"{entry.get('model_name')} gained timeouts — group rows carry order only"
        info = entry.get("model_info") or {}
        if str(entry.get("model_name")) == "Listen":
            assert set(info) == {"id", "mode"} \
                and info.get("mode") == "audio_transcription", (
                    f"Listen model_info must be id + mode: "
                    f"audio_transcription (C10 re-pin): {info}")
        else:
            assert set(info) == {"id"}, (
                f"{entry.get('model_name')} model_info must stay "
                f"id-only — the mode allowance stops at Listen: {info}")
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
    # AD-519: 27 -> 28 (spellbreak lane row) -> 29 (C07 spellbreak Medium seat).
    # AD-537: 29 -> 32 (the Uncensored pair + the swift-spellbreak child lane row).
    assert len(names) == 32, f"render carries {len(names)} rows, want 32 (AD-519 lane + seat; AD-537 pair + child lane)"
    assert names.count("Listen") == 1 and names.count("Speak") == 2 \
        and names.count("Embedding") == 1
    groups = [e for e in _rows(cfg)
              if str(e.get("model_name")) in ("Listen", "Speak", "Embedding")]
    assert len(groups) == 4 and all(_is_group_row(e) for e in groups), (
        f"rendered C31 groups drifted: {groups}")
    assert not A.uniqueness_violations(cfg), \
        f"rendered uniqueness law fails on the C31 groups: {A.uniqueness_violations(cfg)}"
    assert not A.check_reasoning_effort_levels(cfg), (
        "group rows (Listen's mode included) must not trip the "
        f"level census: {A.check_reasoning_effort_levels(cfg)}")