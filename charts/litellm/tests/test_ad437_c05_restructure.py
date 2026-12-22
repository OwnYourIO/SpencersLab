# AD-437 C05 litellm-restructure contract (agent-test, 2026-12-21).
#
# Grades charts/litellm/values.yaml against the post-card fleet: the 8
# dropped lanes' surface gone, the 2 renames' api_base/model/alias keys
# cascaded to the Q3 targets, the D15 chain terminal re-derived to
# lane:swift-tp1-1m (Q4 CONFIRMED) with the 262144-rung collapse documented,
# the tiers retargeted through tier-neutral anchors, and the Vision/Voice/
# Experiment rows (Q10). DESIGNED-RED until C05 dev lands.
#
# Parse-based pins: yaml.safe_load resolving the anchor tree IS the dangling-
# merge-key pin (a broken anchor raises here, before any assertion runs), and
# the rendered-census law (EXPLORE gotcha 5) is graded on the parsed surface,
# never on the comment.

from __future__ import annotations

import re
from functools import lru_cache
from pathlib import Path

import pytest
import yaml

REPO_ROOT = Path(__file__).resolve().parents[3]
VALUES = REPO_ROOT / "charts" / "litellm" / "values.yaml"
GOLDEN = REPO_ROOT / "charts" / "litellm" / "tests" / "golden" / "config.yaml"

DROPPED_LANES = [
    "lane:flash-tp2-262k", "lane:27b-tp1-262k", "lane:27b-tp2-262k",
    "lane:27b-i4r-tp2-262k", "lane:flash-i4r-tp2-262k", "lane:35b-tp1-1m",
    "lane:35b-tp2-1m", "lane:nemo-tp2-524k",
]
# Q3 cascade: old served id -> new (the bare swift id is a prefix of kept
# -tpN ids, so absence needs the boundary lookahead, not a substring).
OLD_ALIAS_KEYS = ["qwen3.8-flash-next-radiance-long-context", "swift-qwen4-35b-radiance",
                  "qwen3.8-flash-next-radiance-tp1", "qwen3.8-flash-next-radiance-tp2",
                  "swift-qwen4-35b-radiance-tp1", "swift-qwen4-35b-radiance-tp2", "swift-flash-radiance-tp2"]
NEW_ALIAS = {
    "qwen3.8-flash-next-tp2": "lane:flash-tp2-524k",
    "swift-qwen4-35b-tp1": "lane:swift-tp1-1m",
}
TERMINAL = "lane:swift-tp1-1m"
SWIFT_TP1_HOST = "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1"
FLASH_TP2_HOST = "http://gpu-radiance-flash-tp2.default.svc.cluster.local:8000/v1"
PASSTHROUGH = "http://gpu-llama-swap.default.svc.cluster.local:8080/v1"
ROUTE_COUNT = 77  # the rendered surface, not the "70 picks" comment


@lru_cache(maxsize=1)
def cfg():
    return yaml.safe_load(VALUES.read_text())["config"]


@lru_cache(maxsize=1)
def model_names():
    return {e.get("model_name") for e in cfg()["model_list"]}


@lru_cache(maxsize=1)
def rows_by_name():
    return {e.get("model_name"): e for e in cfg()["model_list"]}


def params(row):
    return row.get("litellm_params") or {}


def test_ac2_dropped_lane_surface_absent():
    """AC2: the 8 dropped releases' lane rows are gone — from model_list,
    from every alias value and from every fallback key/target."""
    rs = cfg()["router_settings"]
    fb = rs.get("context_window_fallbacks") or {}
    for lane in DROPPED_LANES:
        assert lane not in model_names(), f"{lane} row survives"
        for key, target in fb.items():
            assert key != lane and target != lane, f"{lane} survives in the fallback chain"
        for alias, target in (rs.get("model_group_alias") or {}).items():
            assert target != lane, f"alias {alias} still targets {lane}"


def test_ac3_chain_terminal_and_targets_exist():
    """AC3 (Q4 CONFIRMED): the terminal is lane:swift-tp1-1m; every surviving
    fallback target exists in model_list; the dead terminal lane:35b-tp1-1m
    appears nowhere (its ~50 route entries retargeted, none survived by name).
    """
    fb = cfg()["router_settings"]["context_window_fallbacks"]
    names = model_names()
    dangling = [(k, v) for k, v in fb.items() if v not in names]
    assert not dangling, f"fallback targets missing from model_list: {dangling}"
    assert TERMINAL in set(fb.values()), f"terminal {TERMINAL} is not a fallback target"
    assert "lane:35b-tp1-1m" not in fb and "lane:35b-tp1-1m" not in set(fb.values()), \
        "dead terminal lane:35b-tp1-1m survives in the chain"


def test_ac3_262144_rung_collapse_is_the_recorded_truth():
    """AC3 (Q4 rider): the D15 ladder's 262144 rung has NO surviving source
    lane — the collapse is real (no 262144-rung fallback source row exists),
    not papered over with a replacement."""
    fb = cfg()["router_settings"]["context_window_fallbacks"]
    names = model_names()
    rung262_sources = [k for k in fb
                       if k in names
                       and (rows_by_name()[k].get("model_info") or {}).get("max_input_tokens") == 262144]
    assert not rung262_sources, \
        f"262144 rung still has source lanes {rung262_sources} — the documented collapse is not real"


def test_ac5_alias_keys_are_the_cascade_targets():
    """AC5: the two renamed lanes' alias keys ARE the Q3 cascade targets and
    resolve to their (retargeted) lane rows; the OLD keys appear nowhere in
    the alias map."""
    alias = cfg()["router_settings"]["model_group_alias"]
    for old in OLD_ALIAS_KEYS:
        assert old not in alias, f"old alias key {old} survives"
    names = model_names()
    for new, lane in NEW_ALIAS.items():
        assert new in alias, f"cascade-target alias key {new} missing"
        assert alias[new] in names, f"alias {new} targets missing lane {alias[new]}"
        assert alias[new] == lane, f"alias {new} -> {alias[new]}, want {lane}"


def test_ac2_renamed_lane_rows_point_at_the_new_hosts():
    """AC2: the renamed lanes' api_base is the NEW Service host and their
    model string the cascaded served id (hosted_vllm/<cascade target>)."""
    swift = rows_by_name()[TERMINAL]
    assert params(swift)["api_base"] == SWIFT_TP1_HOST, \
        f"swift-tp1-1m api_base {params(swift).get('api_base')} != {SWIFT_TP1_HOST}"
    assert params(swift)["model"] == "hosted_vllm/swift-qwen4-35b-tp1"
    flash = rows_by_name()["lane:flash-tp2-524k"]
    assert params(flash)["api_base"] == FLASH_TP2_HOST, \
        f"flash-tp2-524k api_base {params(flash).get('api_base')} != {FLASH_TP2_HOST}"
    assert params(flash)["model"] == "hosted_vllm/qwen3.8-flash-next-tp2"


def test_ac4_census_and_anchor_resolution():
    """AC4: the route-row census is the RENDERED truth — 77 route rows, each
    with a resolved model_info rung (a dangling merge key fails the parse
    itself; this arm grades the count and the per-row rung)."""
    names = model_names()
    # [AD-437 C16, dated: F4 renamed the grammar rows to the impl class
    # (DECISIONS :52) — the census counts the route NAME wherever it lives.]
    routes = [n for n in names if re.match(r"^(?:impl:)?route", str(n))]
    assert len(routes) == ROUTE_COUNT, f"route rows {len(routes)} != {ROUTE_COUNT}"
    missing = [n for n in routes
               if not (rows_by_name()[n].get("model_info") or {}).get("max_input_tokens")]
    assert not missing, f"route rows without a resolved rung: {missing}"


def test_ac5_voice_row_is_the_kept_whisper():
    """AC5 (Q10 verify-and-keep): the whisper-large-v3 Voice row is intact —
    same name, same passthrough api_base (whisper survives the C04 prune)."""
    row = rows_by_name().get("whisper-large-v3")
    assert row is not None, "whisper Voice row vanished (Q10 says verify-and-keep)"
    assert params(row)["api_base"] == PASSTHROUGH


def test_ac5_ac7_experiment_row_glimmer_q8_window_filled():
    """AC5/AC7: the Experiment row rides the glimmer-q8-tp2 leg with the
    Q1-filled window 1048576 — never a placeholder scalar."""
    exp = [n for n, r in rows_by_name().items()
           if "radiance-glimmer-q8-tp2" in str(params(r).get("api_base", ""))]
    assert exp, "no Experiment row points at the glimmer-q8-tp2 leg"
    rung = (rows_by_name()[exp[0]].get("model_info") or {}).get("max_input_tokens")
    assert rung == 1048576, f"Experiment row window {rung} != 1048576 (Q1-filled)"


def test_ac5_vision_row_rides_the_fast_leg():
    """AC5 (Q10): Vision is the genuinely NEW row on the Fast backend — a
    non-lane/non-route row whose api_base is the swift-tp1 (Fast) leg host.
    The row id is dev-adjudicated (C07 names it), so the pin is the backend
    leg + the row class, never a guessed id."""
    # [AD-437 C16, dated: the non-Vision exclusion names both route classes
    # (pre-F4 route:x groups, F4 impl:route:x) beside the lane rows.]
    vision = [n for n, r in rows_by_name().items()
              if not str(n).startswith(("route", "impl:route", "lane:"))
              and n not in ("Fast", "Smart")  # AD-437 C19: the Fast tier group rides the same leg
              and params(r).get("api_base") == SWIFT_TP1_HOST]
    assert len(vision) == 1, f"expected exactly one Vision row on the Fast leg, got {vision}"


def test_ac2_old_served_ids_absent_from_litellm_surfaces():
    """AC2: neither OLD served id appears in the chart values nor in the
    regenerated golden (the golden is a litellm surface, not an owner-gated
    frozen pin — it must not carry the stale ids after C05)."""
    for path in (VALUES, GOLDEN):
        # HIST comment lines are dated history and stay byte-frozen — the
        # sweep grades live (non-comment) bytes only.
        text = "\n".join(ln for ln in path.read_text().splitlines()
                         if not ln.lstrip().startswith("#"))
        for old in ("swift-qwen4-35b-radiance", "qwen3.8-flash-next-radiance-long-context",
                    "qwen3.8-flash-next-radiance-tp1", "qwen3.8-flash-next-radiance-tp2",
                    "swift-qwen4-35b-radiance-tp1", "swift-qwen4-35b-radiance-tp2",
                    "swift-flash-radiance-tp2"):
            assert not re.search(rf"{re.escape(old)}(?![-\w])", text), \
                f"{path.name}: old served id {old} survives"