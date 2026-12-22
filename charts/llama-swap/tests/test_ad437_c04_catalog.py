# AD-437 C04 llama-swap prune contract (agent-test, 2026-12-21).
#
# Grades BOTH clusters pruned to the 4-id keep-list (whisper-large-v3,
# swift-spellbreaker-q6k, swift-flash-iq4m, qwen3-embedding-0.6b), ALL live
# peers hops dropped, and the Q11 HOPPER-ONLY strata law: the two peers hops
# die, the strata controller/data/service/persistence and the chart's strata
# inner config all STAY. DESIGNED-RED until C04 dev lands.
#
# Parse-based family pins replace the raw grep intentionally: the surviving
# strata ids (qwen3.8-flash-next-strata*, ornith-1.5-122b-strata-q4) are
# SUBSTRINGS of pruned family tokens, so a whole-file grep phantoms red on
# the strata surface Q11 keeps — the families/matrix dicts are the scoped
# read the AC describes.

from __future__ import annotations

from functools import lru_cache
from pathlib import Path

import pytest
import yaml

REPO_ROOT = Path(__file__).resolve().parents[3]
CHART_VALUES = REPO_ROOT / "charts" / "llama-swap" / "values.yaml"
GPU_VALUES = REPO_ROOT / "services" / "gpu" / "prod" / "values.yaml"
GPUAI_VALUES = REPO_ROOT / "services" / "gpu-ai" / "prod" / "values.yaml"
EVIDENCE = REPO_ROOT / "charts" / "llama-swap" / "tests" / "evidence"

KEEP_FAMILIES = {"whisper", "swift-spellbreaker", "swift-flash", "qwen3-embedding"}
# The strata ids Q11 keeps alive — the exclusion class a raw grep misses.
STRATA_IDS = ["qwen3.8-flash-next-strata", "ornith-1.5-122b-strata-q4"]


@lru_cache(maxsize=1)
def chart_doc():
    return yaml.safe_load(CHART_VALUES.read_text())


@lru_cache(maxsize=1)
def gpu_doc():
    return yaml.safe_load(GPU_VALUES.read_text())


@lru_cache(maxsize=1)
def gpuai_doc():
    return yaml.safe_load(GPUAI_VALUES.read_text())


def test_ac1_chart_families_pruned_to_keep_list():
    """AC1: the chart catalog's families dict holds ONLY the keep-list
    families — every pruned family (qwen3.8-27b, qwen3.6-*, ornith-*,
    home-3b-v3, qwen3-vl-*, qwen38, qwen3.8-flash-next*, nemochonk-nano,
    qwen36) is gone from the MAIN catalog."""
    fams = set(chart_doc()["config"]["families"])
    assert fams == KEEP_FAMILIES, f"chart families drifted: {sorted(fams)}"


def test_ac1_service_families_pruned():
    """AC1: gpu enables whisper + qwen3-embedding only; gpu-ai's families
    are a subset of the keep-list families (the strata controller keeps its
    own ids OUTSIDE the families dict, so the parse is strata-safe)."""
    gpu_fams = set(gpu_doc()["llama-swap"]["config"]["families"])
    assert gpu_fams <= KEEP_FAMILIES, f"gpu families drifted: {sorted(gpu_fams)}"
    assert {"whisper", "qwen3-embedding"} <= gpu_fams, \
        "gpu must keep whisper + qwen3-embedding enabled"
    gpuai_fams = set(gpuai_doc()["llama-swap"]["config"]["families"])
    assert gpuai_fams <= KEEP_FAMILIES, f"gpu-ai families drifted: {sorted(gpuai_fams)}"
    assert {"whisper", "qwen3-embedding"} <= gpuai_fams, \
        "gpu-ai must keep whisper + qwen3-embedding enabled"


def test_ac1_chart_matrix_vars_to_wsp_emb06():
    """AC1 (C04 task): the chart matrix vars collapse to wsp + emb06 — the
    55-var era's per-family escape hatches (q38rana, vl*, o122*, …) die
    with their families."""
    vars_ = set(chart_doc()["config"]["matrix"]["vars"])
    assert vars_ == {"wsp", "emb06"}, f"chart matrix vars drifted: {sorted(vars_)}"


def test_ac2_keep_list_present_both_clusters():
    """AC2: the 4 keep-list ids are present in BOTH clusters' catalogs.

    The ids ride two shapes — the chart names them at family+rung level
    (whisper/large-v3, swift-spellbreaker/q6k with its explicit id,
    swift-flash/iq4m, qwen3-embedding/0.6b) while the service files keep
    the keep-list as disabled echoes + the qwen3-embedding enablement — so
    the pin is the family/rung structure plus the echo ids, never a
    whole-file literal grep (swift-flash-iq4m is composed, not a literal)."""
    fams = chart_doc()["config"]["families"]
    assert "large-v3" in (fams.get("whisper", {}).get("quants") or {}), "whisper large-v3 rung gone"
    ssb = (fams.get("swift-spellbreaker", {}).get("quants") or {}).get("q6k", {})
    assert ssb.get("id") == "swift-spellbreaker-q6k", "swift-spellbreaker q6k rung/id gone"
    assert "iq4m" in (fams.get("swift-flash", {}).get("quants") or {}), "swift-flash iq4m rung gone"
    assert "0.6b" in (fams.get("qwen3-embedding", {}).get("quants") or {}), "qwen3-embedding 0.6b rung gone"
    for doc_fn in (gpu_doc, gpuai_doc):
        cfg = doc_fn()["llama-swap"]["config"]
        fam_on = {f for f, v in (cfg.get("families") or {}).items()
                  if (v or {}).get("enabled") is True or (v or {}).get("quants")}
        assert {"whisper", "qwen3-embedding"} <= fam_on, "whisper/qwen3-embedding enablement gone"
    gpu_text = GPU_VALUES.read_text()
    for echo in ("swift-spellbreaker-q6k", "swift-flash-iq4m"):
        assert echo in gpu_text, f"gpu keep-list disabled echo {echo} missing"
    gpuai_text = GPUAI_VALUES.read_text()
    assert "qwen3-embedding-0.6b" in gpuai_text, "gpu-ai tuned CPU seat (qwen3-embedding-0.6b) gone"


@pytest.mark.parametrize("doc_fn", [gpu_doc, gpuai_doc], ids=["gpu", "gpu-ai"])
def test_ac3_peers_live_empty(doc_fn):
    """AC3: no LIVE peers hops remain on either cluster — the strata hop
    and the radiance-family hops all drop (card: all peers route through
    litellm now)."""
    peers = doc_fn()["llama-swap"]["config"].get("peers") or {}
    assert peers == {}, f"live peers hops remain: {sorted(peers)}"


def test_ac3_commented_swift_flash_hop_survives():
    """AC3: the COMMENTED swift-flash-tp2 hop block stays commented — it
    mirrors the kept-at-0 release (owner-choice precedent pair, AD-401 C05)."""
    text = GPU_VALUES.read_text()
    commented = [l for l in text.splitlines()
                 if l.lstrip().startswith("#") and "swift-flash-tp2" in l]
    assert commented, "the commented swift-flash-tp2 hop block vanished"


def test_ac3_strata_controller_survives_q11():
    """AC3 (Q11 HOPPER ONLY): the strata controller, data block, service
    and persistence entries survive on gpu-ai, and the chart's strata inner
    config stays — only the HOPS died."""
    ls = gpuai_doc()["llama-swap"]
    assert "strata" in ls["app-template"]["controllers"], "strata controller vanished"
    assert "strata" in ls, "strata data block vanished"
    assert ls["app-template"]["service"].get("strata", {}).get("enabled") is True, \
        "strata service entry vanished"
    persist = ls["app-template"]["persistence"]
    assert any(k.startswith("strata-") for k in persist), "strata persistence vanished"
    assert "strata" in chart_doc(), "chart strata inner config vanished"
    chart_text = CHART_VALUES.read_text()
    for sid in STRATA_IDS:
        assert sid in chart_text or sid in GPUAI_VALUES.read_text(), \
            f"strata id {sid} vanished — Q11 keeps the strata surface"


def test_ac6_evidence_sweep():
    """AC6: no peers-expected evidence file remains (every one pinned a
    dropped hop, strata-peers included); the strata CONTROLLER's evidence
    (strata-profiles-*) and its test files stay."""
    peers_evidence = list(EVIDENCE.glob("*-peers-expected.yaml"))
    assert not peers_evidence, f"peers evidence pins a dropped hop: {peers_evidence}"
    profiles = list(EVIDENCE.glob("strata-profiles-*"))
    assert profiles, "strata-profiles-* evidence vanished (Q11 keeps it)"
    tests_dir = REPO_ROOT / "charts" / "llama-swap" / "tests"
    assert (tests_dir / "strata_testlib.py").is_file(), "strata_testlib.py vanished (Q11)"