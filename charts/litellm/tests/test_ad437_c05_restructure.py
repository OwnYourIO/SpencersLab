# AD-437 C05 litellm-restructure contract, re-pinned by AD-441 C01
# (agent-test, 2026-12-22).
#
# Grades charts/litellm/values.yaml against the post-card fleet: the 8
# dropped lanes' surface gone, the 2 renames' api_base/model/alias keys
# cascaded to the Q3 targets, the D15 chain terminal re-derived to
# lane:swift-tp1-1m (Q4 CONFIRMED) with the 262144-rung collapse
# documented, and the Vision/Experiment rows (Q10) — now, under
# AD-441, on the tier surface: vision is a literal swift-tp1 row and
# the Experiment row is the order: 1 member of the Experiment group
# (the bare muse-glimmer-30b-i8 row renamed, DECISIONS D23). The
# 77-row route census arm is retired with the rows; the census arm
# below grades the 18-row tier surface instead.
#
# Parse-based pins: yaml.safe_load resolving the anchor tree IS the
# dangling-merge-key pin (a broken anchor raises here, before any
# assertion runs), and the rendered-census law is graded on the parsed
# surface, never on the comment.

from __future__ import annotations

import re
from functools import lru_cache
from pathlib import Path

import yaml

import airouter_testlib as A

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
GLIMMER_Q8_HOST = "http://gpu-radiance-glimmer-q8-tp2.default.svc.cluster.local:8000/v1"
PASSTHROUGH = "http://gpu-llama-swap.default.svc.cluster.local:8080/v1"


@lru_cache(maxsize=1)
def cfg():
    return yaml.safe_load(VALUES.read_text())["config"]


@lru_cache(maxsize=1)
def model_list_rows():
    return cfg()["model_list"]


@lru_cache(maxsize=1)
def model_names():
    return {e.get("model_name") for e in model_list_rows()}


def rows_by_name():
    # List-based: Medium ×3 and Experiment ×2 collapse in a dict, so
    # arms that need a single row use the lane/bare names only.
    return {e.get("model_name"): e for e in model_list_rows()}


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


def test_ac4_census_is_the_18_row_tier_surface():
    """AD-441 AC1: the census is the tier surface — 27 rows (the AD-441
    18 plus the AD-437 C26 3 fleet bare rows, breeze (C30) and the
    Listen/Speak/Embedding groups (C31)), zero route:*,
    every row carrying a model_info block has a resolved rung except the
    two cloud members and the four id-only C31 group rows (a dangling
    merge key fails the parse itself; this arm grades the count and
    the rungs). The bare rows carry no model_info block at all, so
    "windowless" below means a model_info block present with
    max_input_tokens absent — the Q-V2 cloud shape and the C31
    id-only shape, not the bare-row shape."""
    names = [str(e.get("model_name")) for e in model_list_rows()]
    # AD-519: 27 -> 28 (spellbreak lane row) -> 29 (C07 spellbreak Medium seat).
    # AD-537: 29 -> 32 (the Uncensored pair + the swift-spellbreak child lane row).
    assert len(names) == 32, f"model_list has {len(names)} rows, want 32 (AD-519 lane + seat; AD-537 pair + child lane)"
    assert not [n for n in names if n.startswith("route:")], \
        f"route:* rows survive: {[n for n in names if n.startswith('route:')]}"
    windowless = {(str(e.get("model_name")), e["model_info"].get("id"))
                  for e in model_list_rows()
                  if isinstance(e.get("model_info"), dict)
                  and "max_input_tokens" not in e["model_info"]}
    assert windowless == {("Large", "large-qwen3.8-2.4t-a95b"),
                          ("Experiment", "experiment-qwen3.8-27b"),
                          ("Listen", "listen-qwen3-asr-1.7b"),
                          ("Speak", "speak-ming3-tts-0.5b"),
                          ("Speak", "speak-breeze-tts-2"),
                          ("Embedding", "embedding-qwen3-embedding-4b")}, \
        f"windowless rows {windowless} — only the two cloud members and the four C31 group rows may omit the window"
    for e in model_list_rows():
        if not isinstance(e.get("model_info"), dict):
            continue  # bare rows carry no model_info block at all
        if (str(e.get("model_name")), e["model_info"].get("id")) in windowless:
            continue  # cloud members and id-only group rows carry no rung
        assert e["model_info"].get("max_input_tokens"), \
            f"{e.get('model_name')} has no resolved rung"


def test_ac5_whisper_row_is_the_kept_bare_row():
    """AC5 (Q10 verify-and-keep): the whisper-large-v3 bare row is intact —
    same name, same passthrough api_base (whisper survives the C04 prune)."""
    row = rows_by_name().get("whisper-large-v3")
    assert row is not None, "whisper bare row vanished (Q10 says verify-and-keep)"
    assert params(row)["api_base"] == PASSTHROUGH


def test_ac5_ac7_experiment_row_glimmer_q8_window_filled():
    """AC5/AC7 (AD-441 D23): the Experiment order: 1 row — the renamed bare
    glimmer-q8 row — rides the glimmer-q8-tp2 leg with the Q1-filled window
    1048576, its no-timeouts shape kept, and the bare-id name is gone."""
    exp = [e for e in model_list_rows()
           if str(e.get("model_name")) == "Experiment"
           and params(e).get("api_base") == GLIMMER_Q8_HOST]
    assert len(exp) == 1, f"expected exactly one Experiment row on the glimmer-q8 leg, got {len(exp)}"
    row = exp[0]
    assert params(row).get("order") == 1, f"Experiment glimmer row order {params(row).get('order')!r}, want 1"
    assert params(row).get("model") == "hosted_vllm/muse-glimmer-30b-i8"
    assert "timeout" not in params(row) and "stream_timeout" not in params(row), \
        "the renamed bare row gained timeouts — keep its original shape"
    info = row.get("model_info") or {}
    assert info.get("id") == "experiment-glimmer-q8-tp2", f"Experiment id {info.get('id')!r}"
    assert info.get("max_input_tokens") == 1048576, f"Experiment row window {info.get('max_input_tokens')} != 1048576 (Q1-filled)"
    assert info.get("reasoning_effort_levels") == ["none", "low", "medium", "high", "xhigh"], \
        f"Experiment order:1 levels drifted: {info.get('reasoning_effort_levels')!r}"
    assert "muse-glimmer-30b-i8" not in model_names(), \
        "the bare muse-glimmer-30b-i8 row survives — renamed into Experiment"


def test_ac5_vision_row_is_a_literal_swift_tp1_row():
    """AC5 (Q10, AD-441): Vision is the literal swift-tp1 row — a non-lane
    row whose api_base is the swift-tp1 (Small) leg host, with the 1M
    window spelled out (no anchor merge)."""
    vision = [e for e in model_list_rows()
              if str(e.get("model_name")) == "vision"]
    assert len(vision) == 1, f"expected exactly one Vision row, got {len(vision)}"
    row = vision[0]
    assert params(row) == {"model": "hosted_vllm/swift-qwen4-35b-tp1",
                           "api_base": SWIFT_TP1_HOST, "api_key": "none",
                           "timeout": 7200, "stream_timeout": 7200}, \
        f"Vision params drifted (de-anchored literal expected): {params(row)}"
    assert row.get("model_info") == {
        "max_input_tokens": 1048576, "supports_reasoning": True,
        "reasoning_effort_levels": ["none", "low", "high", "xhigh"]}, \
        f"Vision model_info drifted: {row.get('model_info')}"
    # The tier rows ride the same leg but are not Vision: the exclusion
    # names the AD-441 tier surface, not the retired Fast/Smart pair.
    others = [e for e in model_list_rows()
              if params(e).get("api_base") == SWIFT_TP1_HOST
              and str(e.get("model_name")) not in ("vision", "lane:swift-tp1-1m",
                                                  "Small", "Quick", "Medium", "Large", "Experiment",
                                                  # [AD-437 C26/C30/C31, dated: the fleet
                                                  # bare rows and the Listen/Speak/
                                                  # Embedding groups ride the same
                                                  # host by design]
                                                  "qwen3-asr-1.7b", "ming3-tts-0.5b",
                                                  "qwen3-embedding-4b", "breeze-tts-2",
                                                  "Listen", "Speak", "Embedding")]
    assert not others, f"unexpected swift-tp1 rows beyond vision/lane/tier surface: {others}"


def test_ac5_reasoning_effort_levels_census():
    """AD-441 follow-up (D23 lifted for local members): every reasoning
    row in the parsed values declares exactly its ruled levels, the
    bare rows declare none, and no row carries a params default."""
    assert not A.check_reasoning_effort_levels(cfg()), \
        f"level census failed: {A.check_reasoning_effort_levels(cfg())}"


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