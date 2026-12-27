# feat-voice-pipecat-ha C01 — the rename contract (agent-test, 2026-12-23).
#
# Pins the user override carried by chunks/C01.md: the two LiteLLM voice
# groups rename Speech->Speak and Voice->Listen, in BOTH model_name and
# model_info.id (owner Q1: BOTH), members/hosts/orders unchanged, and the
# Embedding group untouched. The testlib + the eight pre-existing suites
# were re-pinned to the new names in the same session, so those arms go
# red on the pre-rename values.yaml and green only when dev lands the
# rename; this file grades the rename directly (parsed values + golden)
# so a partial rename — names only, or ids only — cannot pass.
#
# The C01 AC5 HA-credential fill lives in
# tests/voice-pipecat-ha/test_c01_ha_credential_fill.py — the
# owner-handed UUID is a custom-values property and must not be
# hardcoded under charts/litellm (test_render's no-UUID law).
#
# No implementation bytes are authored here — values.yaml, the skill
# prose and custom-values/dev stay dev's surfaces.

from __future__ import annotations

import re
from pathlib import Path

import pytest
import yaml

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)

REPO_ROOT = Path(__file__).resolve().parents[3]
VALUES = REPO_ROOT / "charts" / "litellm" / "values.yaml"
GOLDEN = REPO_ROOT / "charts" / "litellm" / "tests" / "golden" / "config.yaml"

# (model_name, model_info.id) -> (litellm_params.model, api_base, order)
# — the pre-rename member shape, re-keyed only by the rename.
RENAMED_GROUPS = {
    ("Listen", "listen-qwen3-asr-1.7b"): (
        "openai/qwen3-asr-1.7b",
        "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1", 1),
    ("Speak", "speak-ming3-tts-0.5b"): (
        "openai/ming3-tts-0.5b",
        "http://gpu-radiance-glimmer-q4-tp2.default.svc.cluster.local:8000/v1", 1),
    ("Speak", "speak-breeze-tts-2"): (
        "openai/breeze-tts-2",
        "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1", 2),
    ("Embedding", "embedding-qwen3-embedding-4b"): (
        "openai/qwen3-embedding-4b",
        "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1", 1),
}
OLD_NAMES = {"Voice", "Speech"}
OLD_IDS = {"voice-qwen3-asr-1.7b", "speech-ming3-tts-0.5b", "speech-breeze-tts-2"}


def _group_rows(cfg):
    return [e for e in A.model_list(cfg)
            if str(e.get("model_name")) in {"Listen", "Speak", "Embedding"}]


def test_c01_values_carry_listen_and_speak_with_renamed_ids():
    """C01 AC1: Listen x1 and Speak x2 (ming order 1, breeze order 2) with
    the listen-*/speak-* model_info.ids; Embedding unchanged; the four
    rows keep the exact pre-rename member shape. Re-pinned by C10
    (2026-12-27): Listen alone carries model_info.mode:
    audio_transcription — the proved proxy read — the other three
    rows stay id-only."""
    cfg = A.chart_values()["config"]
    rows = _group_rows(cfg)
    assert len(rows) == 4, f"C01: Listen/Speak/Embedding rows are {len(rows)}, want 4"
    seen = {}
    for entry in rows:
        key = (str(entry.get("model_name")), (entry.get("model_info") or {}).get("id"))
        assert key in RENAMED_GROUPS, (
            f"C01: unexpected group row {key} — want one of {sorted(RENAMED_GROUPS)}")
        model, api_base, order = RENAMED_GROUPS[key]
        params = entry.get("litellm_params") or {}
        assert params.get("model") == model, f"C01: {key} model {params.get('model')!r} != {model!r}"
        assert params.get("api_base") == api_base, f"C01: {key} api_base drifted: {api_base!r}"
        assert params.get("order") == order, f"C01: {key} order {params.get('order')!r} != {order}"
        info = entry.get("model_info") or {}
        if key[0] == "Listen":
            # C10 re-pin: the proved read lets this row alone carry
            # the mode byte; a wrong or extra byte still reddens.
            assert set(info) == {"id", "mode"} \
                and info.get("mode") == "audio_transcription", (
                    f"C01/C10: Listen model_info must be id + "
                    f"mode: audio_transcription: {info}")
        else:
            assert set(info) == {"id"}, (
                f"C01: {key} model_info must stay id-only — the "
                "mode allowance stops at Listen")
        seen[key] = entry
    assert set(seen) == set(RENAMED_GROUPS), (
        f"C01: group keys present {sorted(seen)} != renamed set {sorted(RENAMED_GROUPS)}")
    names = [str(e.get("model_name")) for e in A.model_list(cfg)]
    assert names.count("Listen") == 1 and names.count("Speak") == 2, (
        f"C01: Listen x{names.count('Listen')} / Speak x{names.count('Speak')}, want 1/2")


def test_c01_no_old_group_name_or_id_survives_in_parsed_values():
    """C01 AC1 (Q1: BOTH): neither the old names nor the old ids survive
    anywhere in the parsed model_list — a names-only or ids-only rename
    reddens here, not just in the name census."""
    cfg = A.chart_values()["config"]
    for entry in A.model_list(cfg):
        assert str(entry.get("model_name")) not in OLD_NAMES, (
            f"C01: pre-rename group name survived: {entry.get('model_name')!r}")
        rid = (entry.get("model_info") or {}).get("id")
        assert rid not in OLD_IDS, f"C01: pre-rename model_info.id survived: {rid!r}"


def test_c01_values_yaml_live_bytes_carry_no_old_group_rows():
    """C01 AC1 as the chunk's grep states it: no live (non-comment)
    `model_name: Voice`/`Speech` row and no `id: voice-`/`speech-`
    line in values.yaml. Dated history comments are not live rows."""
    live = "\n".join(ln for ln in VALUES.read_text().splitlines()
                     if not ln.lstrip().startswith("#"))
    assert not re.search(r"(?m)^\s*model_name:\s*(Voice|Speech)\s*$", live), \
        "C01: a pre-rename model_name row survives in live values.yaml bytes"
    assert not re.search(r"(?m)^\s*id:\s*(voice-|speech-)", live), \
        "C01: a pre-rename model_info.id survives in live values.yaml bytes"
    assert re.search(r"(?m)^\s*-?\s*model_name:\s*Listen\s*$", live), "C01: Listen row missing"
    assert len(re.findall(r"(?m)^\s*-?\s*model_name:\s*Speak\s*$", live)) == 2, \
        "C01: Speak rows missing (want 2)"


def test_c01_golden_carries_the_renamed_groups():
    """C01 AC2: the golden — re-captured by the test session, never
    hand-edited by dev — carries the renamed rows, so the golden
    equality arm goes red on the pre-rename render and green only
    once dev renames values.yaml to match it."""
    assert GOLDEN.is_file(), "C01: golden/config.yaml absent"
    golden = yaml.safe_load(GOLDEN.read_text())
    rows = [e for e in (golden.get("model_list") or [])
            if str(e.get("model_name")) in {"Listen", "Speak", "Embedding"}]
    assert len(rows) == 4, f"C01: golden Listen/Speak/Embedding rows are {len(rows)}, want 4"
    seen = {(str(e.get("model_name")), (e.get("model_info") or {}).get("id")) for e in rows}
    assert seen == set(RENAMED_GROUPS), (
        f"C01: golden group keys {sorted(seen)} != renamed set {sorted(RENAMED_GROUPS)}")
    for entry in golden.get("model_list") or []:
        assert str(entry.get("model_name")) not in OLD_NAMES, \
            f"C01: golden still carries pre-rename name {entry.get('model_name')!r}"
        assert (entry.get("model_info") or {}).get("id") not in OLD_IDS, \
            "C01: golden still carries a pre-rename model_info.id"
