# feat-voice-pipecat-ha C10 (c) — LiteLLM Listen/Speak group-mode
# adjudication (chunks/C10.md AC4; agent-test, 2026-12-27).
#
# BRANCH PINNED: the reads-it branch. The dev trace PROVES
# LiteLLM v1.115.1 reads a per-deployment config model_info.mode
# into group info — router-core group_info.rs:274-294 falls back
# to inserting mode from the stored model_info, and
# ModelGroupInfo(**seed) at router_rust/surface/model_info.py:447
# consumes it (deployment_model_info returns None for
# Listen/Speak/Embedding, so the config value is the only source).
# The arms below therefore allow model_info.mode:
# audio_transcription on the Listen row ONLY, and pin Speak and
# Embedding to exactly {"id"} — ModelGroupInfo.mode has no
# TTS/audio_speech literal in 1.115.1, and the chunk rules no
# mode for Embedding. No mode rides litellm_params on any row.
#
# Re-pinned by the test session after the trace, never by dev:
# the id-only pin this file carried before the trace was the
# pre-ruled expected branch, and the trace refuted it for Listen
# only. Until dev lands the mode in values.yaml these arms are
# expected-red on the still-id-only chart.
#
# Static arms read chart values directly and run without helm;
# the render arm skips only when helm or the app-template
# dependency is unavailable, the repo's litellm-suite idiom.

from __future__ import annotations

import json

import pytest

import airouter_testlib as A

# C31 identity table, read by (model_name, model_info.id) — the
# same keys airouter_testlib.C31_TIER_GROUPS grades, restated here
# so a C10 arm names the Listen/Speak rows it grades instead of
# trusting a helper whose shape C10 itself is adjudicating.
LISTEN_IDS = {"listen-qwen3-asr-1.7b"}
SPEAK_IDS = {"speak-ming3-tts-0.5b", "speak-breeze-tts-2"}
EMBEDDING_IDS = {"embedding-qwen3-embedding-4b"}


def _rows(cfg):
    return A.model_list(cfg)


def _by_name(cfg, name):
    return [e for e in _rows(cfg) if str(e.get("model_name")) == name]


# (count, ids, wanted model_info keys, wanted mode or None) per
# group. Listen alone carries a mode — the proved read makes it
# reach /v1/model/info; Speak and Embedding stay id-only.
WANTED_GROUPS = {
    "Listen": (1, LISTEN_IDS, {"id", "mode"}, "audio_transcription"),
    "Speak": (2, SPEAK_IDS, {"id"}, None),
    "Embedding": (1, EMBEDDING_IDS, {"id"}, None),
}


def _assert_group_rows(cfg, source: str) -> None:
    """Every Listen/Speak/Embedding row: model_info carries a C31
    id, a mode only on Listen (exactly audio_transcription), and
    no mode on litellm_params. `source` names the read for the
    failure."""
    for name, (count, ids, want_keys, want_mode) in WANTED_GROUPS.items():
        rows = _by_name(cfg, name)
        assert len(rows) == count, (
            f"C10 AC4 ({source}): {name} carries {len(rows)} rows, want {count}")
        seen = set()
        for entry in rows:
            info = entry.get("model_info") or {}
            assert set(info) == want_keys, (
                f"C10 AC4 ({source}): {name} model_info is {info!r} — "
                f"want exactly {sorted(want_keys)}; Listen gains "
                "mode: audio_transcription only (the proved read), "
                "Speak/Embedding stay id-only (no TTS literal)")
            assert info.get("id") in ids, (
                f"C10 AC4 ({source}): {name} id {info.get('id')!r} is "
                f"not a C31 id ({sorted(ids)})")
            if want_mode is not None:
                assert info.get("mode") == want_mode, (
                    f"C10 AC4 ({source}): Listen mode is "
                    f"{info.get('mode')!r}, want {want_mode!r} — the "
                    "proxy reads this byte into group info")
            seen.add(info["id"])
            assert "mode" not in (entry.get("litellm_params") or {}), (
                f"C10 AC4 ({source}): {name} litellm_params carries a "
                "mode — group rows carry order only")
            # No TTS literal exists anywhere, and the transcription
            # literal belongs to Listen alone.
            assert "audio_speech" not in json.dumps(entry), (
                f"C10 AC4 ({source}): {name} row carries audio_speech: "
                f"{entry!r} — no TTS mode literal exists in 1.115.1")
            if want_mode is None:
                assert "audio_transcription" not in json.dumps(entry), (
                    f"C10 AC4 ({source}): {name} row carries "
                    f"audio_transcription: {entry!r} — the mode byte "
                    "belongs to the Listen row only")
        assert seen == ids, (
            f"C10 AC4 ({source}): {name} ids are {sorted(seen)}, "
            f"want {sorted(ids)}")


# --- Values (static — run without helm) ----------------------------------


def test_c10_values_group_rows_allow_listen_mode_only():
    """C10 AC4 (reads-it branch): the Listen/Speak/Embedding rows
    in charts/litellm/values.yaml carry a distinct id, a mode on
    the Listen row only — the proved read makes it reach group
    info, while Speak/Embedding stay id-only."""
    _assert_group_rows(A.chart_values()["config"], "values")


def test_c10_values_speak_stays_id_only_no_tts_mode_literal():
    """C10 AC4: Speak stays id-only even though the proxy reads
    model_info.mode — LiteLLM 1.115.1 has no TTS / audio_speech
    ModelGroupInfo mode literal (EXPLORE Scout B), so a mode on
    either Speak row would be a byte the schema cannot honour."""
    for entry in _by_name(A.chart_values()["config"], "Speak"):
        info = entry.get("model_info") or {}
        assert set(info) == {"id"}, (
            f"C10 AC4: Speak model_info is {info!r} — Speak stays "
            "id-only; the Listen mode allowance stops at Listen")
        assert "mode" not in info and "mode" not in (entry.get("litellm_params") or {}), (
            f"C10 AC4: Speak carries a mode byte: {entry!r} — there "
            "is no valid TTS mode literal in 1.115.1")


def test_c10_values_listen_carries_audio_transcription_mode():
    """C10 AC4 (reads-it branch): the dev trace proved the proxy
    reads config model_info.mode into group info, so the Listen
    row carries exactly {id, mode: audio_transcription} — the one
    mode byte the adjudication allows anywhere."""
    rows = _by_name(A.chart_values()["config"], "Listen")
    assert len(rows) == 1, f"C10 AC4: Listen carries {len(rows)} rows, want 1"
    info = rows[0].get("model_info") or {}
    assert set(info) == {"id", "mode"} and info.get("mode") == "audio_transcription" \
        and info.get("id") == "listen-qwen3-asr-1.7b", (
            f"C10 AC4: Listen model_info is {info!r} — want id "
            "listen-qwen3-asr-1.7b with mode audio_transcription "
            "(the proved read), nothing else")


# --- Render (helm — skips until deps are vendored) -----------------------


_ready, _why = A.deps_ready()
_ok, _helm_reason = A.helm_available()


@pytest.mark.skipif(not _ok, reason=_helm_reason)
@pytest.mark.skipif(not _ready, reason=_why)
def test_c10_rendered_group_rows_carry_listen_mode_only():
    """C10 AC4: the rendered config (the ConfigMap the proxy
    actually boots) carries the same shape as values — Listen
    with mode: audio_transcription, Speak/Embedding id-only —
    and the id-only rows still pass the C31 shape check (the
    helper grades id-only only, so Listen is graded by
    _assert_group_rows instead)."""
    cfg = A.rendered_config()
    _assert_group_rows(cfg, "render")
    groups = [e for e in _rows(cfg)
              if str(e.get("model_name")) in ("Listen", "Speak", "Embedding")]
    assert len(groups) == 4, f"C10 AC4: rendered groups are {groups!r}"
    assert all(A.is_c31_tier_group_row(e) for e in groups
               if str(e.get("model_name")) != "Listen"), (
        f"C10 AC4: rendered Speak/Embedding rows drifted from the "
        f"C31 shape: {groups}")