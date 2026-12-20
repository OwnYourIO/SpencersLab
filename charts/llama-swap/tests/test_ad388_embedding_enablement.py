# AD-388 C04 contract (owner ruling 2026-12-19, DECISIONS post-approval
# rulings): the Qwen3-Embedding rung is ENABLED ON THE GPU BOX — the policy
# change the ruling accepted (matrix set + frozen enablement table + golden
# render), superseding the repo's keep-it-disabled posture. These are the
# enablement assertions dev's landing must satisfy; the frozen tables
# (GPU_ECHO_IDS/GPU_ENABLED_IDS) and the gpu golden are the test-side surfaces
# that move WITH the landing (RESEARCH "Implications": four test-surface
# updates the test session owns).
#
# Chat posture is a PRESERVATION contract: green at test-write time (the rung
# is not enabled yet, so nothing has moved) and must stay green after the
# landing — enablement is additive, every frozen enabled chat id keeps its
# real-server cmd and every non-rung echo stays an echo.
#
# Skipped when the helm binary or the chart's dependency is missing (same
# gate as the rest of this suite).

from __future__ import annotations

import pytest

import llama_swap_testlib as L

_ok, _reason = L.helm_ready()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)

EMBED_ID = "qwen3-embedding-0.6b"


def test_gpu_embedding_rung_enabled():
    # The rung renders as a real model entry with the embedding flags — not
    # absent and not a fail-fast echo (today's disabled shape).
    cfg = L.rendered_config("gpu")
    models = cfg.get("models") or {}
    assert EMBED_ID in models, (
        f"{EMBED_ID} is absent from the gpu render — the C04 enablement "
        "(family flip + matrix term) has not landed")
    cmd = L.effective_cmd(cfg, EMBED_ID)
    assert not L.is_echo_cmd(cmd), f"{EMBED_ID} still renders a fail-fast echo"
    assert "--embeddings" in cmd, "the rung's --embeddings flag is missing"
    assert "-hf" in cmd, "the rung has no -hf source (not a real server entry)"


def test_gpu_embedding_rung_in_matrix_set():
    # The enablement grammar's matrix law: a setless model runs alone and
    # evicts the resident chat model on every request (thrash under mixed
    # workload) — the gpu-ai precedent put emb06 in its main set. The rung
    # must ride at least one set.
    cfg = L.rendered_config("gpu")
    sets = L.matrix_all_sets(cfg)
    assert any(EMBED_ID in members for members in sets.values()), (
        f"{EMBED_ID} is in no matrix set — setless enablement thrashes the "
        "resident chat model; add it to a set (gpu-ai precedent: main set)")


def test_gpu_chat_posture_undisturbed():
    # Preservation: every frozen ENABLED id still renders a real (non-echo)
    # cmd, and every frozen ECHO id other than the rung stays an echo (or
    # stays absent) — the enablement moves only the rung.
    cfg = L.rendered_config("gpu")
    models = cfg.get("models") or {}
    for mid in L.GPU_ENABLED_IDS:
        assert mid in models, f"frozen enabled chat id {mid} vanished from the gpu render"
        cmd = L.effective_cmd(cfg, mid)
        assert not L.is_echo_cmd(cmd), f"frozen enabled chat id {mid} regressed to a fail-fast echo"
    for mid in L.GPU_ECHO_IDS:
        if mid == EMBED_ID:
            continue
        if mid not in models:
            continue
        cmd = L.effective_cmd(cfg, mid)
        assert L.is_echo_cmd(cmd), f"non-rung echo id {mid} became a real server (enablement must be additive)"