# AD-437 ROUND 3/4 C14 contract — grammar naming + Smart retarget (RQ8 form)
# (agent-test, 2026-12-22; re-pinned the same day for the owner's RQ8).
# Round-8 (2026-12-23): the route-row legs retire with AD-441's route
# removal — see the AD-441 retirement header below the SNAPSHOT.
#
# History this file grades: the owner OVERRULED C10's alias no-op (DECISIONS
# :49/:52) and F4 landed alias→impl-group naming (a8d47ad14); ROUND 4 then
# SIMPLIFIED (RQ8, DECISIONS :59, d8ceb7e50): the alias layer is dropped — the
# 77 names are PLAIN route:x groups again. What is naming-INDEPENDENT and still
# law here: RQ3's Smart retarget off the PARKED swift-flash lane onto the live
# lane:flash-tp2-524k (backend anchors move; per-row effort/priority/rung
# bytes do not), the trio's 4 raw-id aliases, the 3-entry fallback map, the
# rung/backend seam comment, and the v1.114.2 collision laws. Grounding:
# EXPLORE ROUND-3 §1/§2a (the name table + per-row bytes) + §2b, DECISIONS :59.
#
# RQ8 LANDED: every leg is GREEN on the plain shape (the impl census, the 81-
# key alias law and the rendered belt were re-cut to RQ8 in the same commit
# that dropped the redirect; the era-tolerant doors — route_alias_entries,
# the per-row SNAPSHOT lookup, uniqueness — graded through both eras unchanged
# and must stay green on any future naming move).
#
# The 77-cell SNAPSHOT is the scout §2a table (read off the shipped render at
# 2026-12-22); the backend expectations are READ from the lane rows in the same
# render, never recalled literals. Reads parse charts/litellm/values.yaml
# directly (yaml.safe_load resolves the anchor tree, so the per-row merges are
# already concrete bytes); one render-gated belt leg rides the suite's helm gate.

from __future__ import annotations

import copy
import re

import pytest

import airouter_testlib as A

IMPL_PREFIX = "impl:route:"
TRIO_ALIAS_KEYS = {
    "qwen3.8-flash-next-tp1": "lane:flash-tp1-524k",
    "qwen3.8-flash-next-tp2": "lane:flash-tp2-524k",
    "swift-qwen4-35b-tp1": "lane:swift-tp1-1m",
    "swift-qwen4-35b-tp2": "lane:swift-tp2-1m",
}
FAST_LANE = "lane:swift-tp1-1m"
SMART_LANE = "lane:glimmer-q4-tp2-1m"  # ROUND 6 follow-up 2: Smart rides the glimmer-q4 lane
RUNG = 1048576  # C09 ruling stands — every impl group keeps *mi-fast-1m

# suffix -> (leg, effort, priority); effort/priority None = the byte is ABSENT
# ("omit"/"—" in the scout §2a table). The leg is the PRE-retarget backend
# family; post-C14 both families resolve per the RQ3 rules (fast -> FAST_LANE
# group params, smart -> SMART_LANE group params).
SNAPSHOT = {
    # 41 FAST rows
    "research": ("fast", "medium", None), "explore": ("fast", "medium", None),
    "code": ("fast", None, None), "coord-hard": ("smart", "xhigh", 3),
    "dev": ("fast", None, None), "dev-hard": ("smart", "xhigh", None),
    "test-hard": ("smart", "xhigh", None), "review-full": ("fast", None, None),
    "review-full-hard": ("smart", "xhigh", None), "deploy-hard": ("smart", "xhigh", None),
    "debug-hard": ("smart", "xhigh", None), "dev-interactive": ("fast", None, 3),
    "dev-urgent": ("fast", None, 3), "dev-high": ("fast", None, 3),
    "dev-low": ("fast", None, 0), "review-full-interactive": ("fast", None, 3),
    "review-full-urgent": ("fast", None, 3), "review-full-high": ("fast", None, 3),
    "review-full-low": ("fast", None, 0), "explore-low": ("fast", "medium", 0),
    "explore-high": ("fast", "medium", 3), "explore-urgent": ("fast", "medium", 3),
    "explore-interactive": ("fast", "medium", 3), "explore-hard": ("smart", "xhigh", None),
    "research-low": ("fast", "medium", 0), "research-high": ("fast", "medium", 3),
    "research-urgent": ("fast", "medium", 3), "research-interactive": ("fast", "medium", 3),
    "research-hard": ("smart", "xhigh", None), "plan": ("fast", "xhigh", None),
    "plan-low": ("fast", "xhigh", 0), "plan-high": ("fast", "xhigh", 3),
    "plan-urgent": ("fast", "xhigh", 3), "plan-interactive": ("fast", "xhigh", 3),
    "plan-hard": ("smart", "xhigh", None), "code-low": ("fast", None, 0),
    "code-high": ("fast", None, 3), "code-urgent": ("fast", None, 3),
    "code-interactive": ("fast", None, 3), "code-hard": ("smart", "xhigh", None),
    "review-chunk-hard": ("smart", "xhigh", None),
    # 36 SMART rows
    "coord": ("smart", "high", 2), "coord-easy": ("fast", "high", 2),
    "coord-interactive": ("smart", "high", 2), "coord-urgent": ("smart", "high", 2),
    "coord-low": ("smart", "high", 0), "coord-high": ("smart", "high", 2),
    "dev-easy": ("fast", "high", None), "test": ("smart", "xhigh", None),
    "test-easy": ("fast", "high", None), "test-interactive": ("smart", "xhigh", 2),
    "test-urgent": ("smart", "xhigh", 2), "test-high": ("smart", "xhigh", 2),
    "test-low": ("smart", "xhigh", 0), "review-full-easy": ("fast", None, None),
    "deploy": ("smart", "xhigh", None), "deploy-easy": ("fast", "high", None),
    "deploy-interactive": ("smart", "xhigh", 2), "deploy-urgent": ("smart", "xhigh", 2),
    "deploy-high": ("smart", "xhigh", 2), "deploy-low": ("smart", "xhigh", 0),
    "debug": ("smart", "xhigh", None), "debug-easy": ("fast", "high", None),
    "debug-interactive": ("smart", "xhigh", 2), "debug-urgent": ("smart", "xhigh", 2),
    "debug-high": ("smart", "xhigh", 2), "debug-low": ("smart", "xhigh", 0),
    "explore-easy": ("fast", "high", None), "research-easy": ("fast", "high", None),
    "plan-easy": ("fast", "high", None), "code-easy": ("fast", "high", None),
    "review-chunk": ("smart", None, None), "review-chunk-low": ("smart", None, 0),
    "review-chunk-high": ("smart", None, 2), "review-chunk-urgent": ("smart", None, 2),
    "review-chunk-interactive": ("smart", None, 2), "review-chunk-easy": ("fast", None, None),
}

assert len(SNAPSHOT) == 77
assert sum(1 for v in SNAPSHOT.values() if v[0] == "fast") == 41
assert sum(1 for v in SNAPSHOT.values() if v[0] == "smart") == 36


def cfg():
    return A.chart_values()["config"]


def rows_by_name():
    return {str(e.get("model_name")): e for e in A.model_list(cfg())}


def params_of_lane_group(name: str) -> dict:
    row = rows_by_name().get(name)
    assert row is not None, f"harness: {name} vanished from the render — re-anchor this file"
    return row.get("litellm_params") or {}


# --- AD-441 retirement (round-8, dated 2026-12-23) -----------------------------
# The five route-row legs below this header graded the 77 route:* rows,
# the F4/RQ8 alias naming, the per-row effort/priority/rung snapshot and
# the rung/backend seam comment. AD-441 retired the route rows entirely
# (the AD-441 18 + C26 3 = 21-row surface, since grown to 26 by
# C29/C30/C31), so those legs are RETIRED,
# not re-pinned: there is no route surface left to grade. The SNAPSHOT
# table above stays as dated history. What survives grades the shipped
# surface: the 4 trio alias keys, the uniqueness law, the 3-entry
# fallback map, and the absence of any route/impl resurrection.

def test_c14_route_rows_are_retired_everywhere():
    """AD-441: no route:* or impl:route:* group survives in the parsed
    values or the rendered config, and no route alias key exists."""
    rows = rows_by_name()
    assert not [n for n in rows if re.match(r"^route[:_-]", n)], (
        f"route:* groups survive: {sorted(n for n in rows if re.match(r'^route[:_-]', n))}")
    assert not [n for n in rows if n.startswith(IMPL_PREFIX)], (
        f"impl: groups survive: {sorted(n for n in rows if n.startswith(IMPL_PREFIX))}")
    alias = (cfg().get("router_settings") or {}).get("model_group_alias") or {}
    assert not [k for k in alias if k.startswith("route:")], (
        f"route alias keys survive: {sorted(k for k in alias if k.startswith('route:'))}")
    # AD-519: 27 -> 28 (spellbreak lane row) -> 29 (C07 spellbreak Medium seat).
    # AD-537: 29 -> 32 (the Uncensored pair + the swift-spellbreak child lane row).
    assert len(A.model_list(cfg())) == 32, (
        f"model_list carries {len(A.model_list(cfg()))} rows, want the 32-row surface "
        f"({len(rows)} unique names — Medium ×4, Experiment ×2 and Speak ×2 "
        "collapse in the dict view)")


def test_c14_alias_map_is_the_four_trio_keys():
    # [RQ8: the 77 grammar alias keys are dropped — the map keeps ONLY the four
    # raw-served-id trio renames (those STAY: raw ids need them to resolve to
    # the lane groups), and the no-double-carry / no-dangling laws still bind.]
    alias = (cfg().get("router_settings") or {}).get("model_group_alias") or {}
    alias_map = {k: (v.get("model") if isinstance(v, dict) else v) for k, v in alias.items()}
    assert set(alias_map) == set(TRIO_ALIAS_KEYS), (
        f"alias keys {sorted(alias_map)}, want exactly the 4 trio renames (RQ8)")
    for key, want in TRIO_ALIAS_KEYS.items():
        assert alias_map.get(key) == want, f"the {key} trio alias drifted ({alias_map.get(key)!r}) — untouched law"
    groups = set(rows_by_name())
    for key, target in alias_map.items():
        assert target in groups, f"alias {key} targets {target!r}, which is no group (dangling)"


def test_c14_uniqueness_by_construction():
    # The repo's own collision law (test_uniqueness / exposed_surface, cf-178 D13):
    # no name carried twice, no identity self-alias. Green today AND after C14 —
    # it is the guard that KEEP-BOTH could never pass.
    rows = rows_by_name()
    alias = (cfg().get("router_settings") or {}).get("model_group_alias") or {}
    double = sorted(set(alias) & set(rows))
    assert not double, f"names carried as BOTH alias keys and groups: {double} — the alias-wins §2b dead-rows class"
    identity = sorted(k for k, v in alias.items()
                      if (v.get("model") if isinstance(v, dict) else v) == k)
    assert not identity, f"identity self-aliases: {identity} — test_uniqueness's planted collision kind"


# --- AC3: the untouched neighbors stay untouched --------------------------------

def test_c14_fallback_map_and_lane_rows_untouched():
    fb = (cfg().get("router_settings") or {}).get("context_window_fallbacks") or {}
    assert len(fb) == 3, f"context_window_fallbacks is {len(fb)} entries, want exactly 3 (C09 era unmoved)"
    assert set(fb.values()) == {"lane:swift-tp1-1m"}, (
        f"fallback targets {sorted(set(fb.values()))}, want the lane:swift-tp1-1m terminal (C09 era unmoved)")
    rows = rows_by_name()
    for lane in (FAST_LANE, SMART_LANE, "lane:swift-flash-tp2-524k"):
        assert lane in rows, f"{lane} vanished — C14 adds anchors to the lane rows, never renames or removes them"


# --- rendered belt (suite gate): what the proxy mounts agrees with the file -----

_ok, _reason = A.deps_ready()


@pytest.mark.skipif(not _ok, reason=_reason)
def test_c14_rendered_census_plain_shape():
    # [AD-441 rendered belt: 27-row surface (C29/C30/C31 + AD-503 C03 Quick re-pin), zero
    # route/impl, alias map == 4 trio keys, fallback map still 3, no
    # priority stamps.]
    render = A.rendered_config()
    alias = (render.get("router_settings") or {}).get("model_group_alias") or {}
    assert len(alias) == 4, f"rendered alias keys {len(alias)}, want the 4 trio renames (RQ8)"
    rows = [e for e in A.model_list(render)]
    names = {str(e.get("model_name")) for e in rows}
    # AD-519: 27 -> 28 (spellbreak lane row) -> 29 (C07 spellbreak Medium seat).
    # AD-537: 29 -> 32 (the Uncensored pair + the swift-spellbreak child lane row).
    assert len(rows) == 32, f"render carries {len(rows)} rows, want the 32-row surface (AD-519 lane + seat; AD-537 pair + child lane)"
    assert not [n for n in names if re.match(r"^route[:_-]", n)], "render carries route:* groups"
    assert not [n for n in names if n.startswith(IMPL_PREFIX)], "impl class survives the render"
    assert len((render.get("router_settings") or {}).get("context_window_fallbacks") or {}) == 3, \
        "rendered fallback map moved — the 3-entry map stands"
    assert not [str(e.get("model_name")) for e in rows
                if isinstance((e.get("litellm_params") or {}).get("extra_body"), dict)
                and "priority" in (e.get("litellm_params") or {}).get("extra_body")], \
        "a priority stamp resurfaced on the tier surface — priority addressing retired with the route rows"
