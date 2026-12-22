# AD-437 ROUND 3/4 C14 contract — grammar naming + Smart retarget (RQ8 form)
# (agent-test, 2026-12-22; re-pinned the same day for the owner's RQ8).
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
SMART_LANE = "lane:glimmer-q8-tp2-1m"  # ROUND 6 follow-up: Smart rides the glimmer-q8 lane
RUNG = 1048576  # C09 ruling stands — every impl group keeps *mi-fast-1m

# suffix -> (leg, effort, priority); effort/priority None = the byte is ABSENT
# ("omit"/"—" in the scout §2a table). The leg is the PRE-retarget backend
# family; post-C14 both families resolve per the RQ3 rules (fast -> FAST_LANE
# group params, smart -> SMART_LANE group params).
SNAPSHOT = {
    # 41 FAST rows
    "research": ("fast", "medium", None), "explore": ("fast", "medium", None),
    "code": ("fast", None, None), "coord-hard": ("fast", "xhigh", 3),
    "dev": ("fast", None, None), "dev-hard": ("fast", "xhigh", None),
    "test-hard": ("fast", "xhigh", None), "review-full": ("fast", None, None),
    "review-full-hard": ("fast", "xhigh", None), "deploy-hard": ("fast", "xhigh", None),
    "debug-hard": ("fast", "xhigh", None), "dev-interactive": ("fast", None, 3),
    "dev-urgent": ("fast", None, 3), "dev-high": ("fast", None, 3),
    "dev-low": ("fast", None, 0), "review-full-interactive": ("fast", None, 3),
    "review-full-urgent": ("fast", None, 3), "review-full-high": ("fast", None, 3),
    "review-full-low": ("fast", None, 0), "explore-low": ("fast", "medium", 0),
    "explore-high": ("fast", "medium", 3), "explore-urgent": ("fast", "medium", 3),
    "explore-interactive": ("fast", "medium", 3), "explore-hard": ("fast", "xhigh", None),
    "research-low": ("fast", "medium", 0), "research-high": ("fast", "medium", 3),
    "research-urgent": ("fast", "medium", 3), "research-interactive": ("fast", "medium", 3),
    "research-hard": ("fast", "xhigh", None), "plan": ("fast", "xhigh", None),
    "plan-low": ("fast", "xhigh", 0), "plan-high": ("fast", "xhigh", 3),
    "plan-urgent": ("fast", "xhigh", 3), "plan-interactive": ("fast", "xhigh", 3),
    "plan-hard": ("fast", "xhigh", None), "code-low": ("fast", None, 0),
    "code-high": ("fast", None, 3), "code-urgent": ("fast", None, 3),
    "code-interactive": ("fast", None, 3), "code-hard": ("fast", "xhigh", None),
    "review-chunk-hard": ("fast", "xhigh", None),
    # 36 SMART rows
    "coord": ("smart", "high", 2), "coord-easy": ("smart", "high", 2),
    "coord-interactive": ("smart", "high", 2), "coord-urgent": ("smart", "high", 2),
    "coord-low": ("smart", "high", 0), "coord-high": ("smart", "high", 2),
    "dev-easy": ("smart", "high", None), "test": ("smart", "xhigh", None),
    "test-easy": ("smart", "high", None), "test-interactive": ("smart", "xhigh", 2),
    "test-urgent": ("smart", "xhigh", 2), "test-high": ("smart", "xhigh", 2),
    "test-low": ("smart", "xhigh", 0), "review-full-easy": ("smart", None, None),
    "deploy": ("smart", "xhigh", None), "deploy-easy": ("smart", "high", None),
    "deploy-interactive": ("smart", "xhigh", 2), "deploy-urgent": ("smart", "xhigh", 2),
    "deploy-high": ("smart", "xhigh", 2), "deploy-low": ("smart", "xhigh", 0),
    "debug": ("smart", "xhigh", None), "debug-easy": ("smart", "high", None),
    "debug-interactive": ("smart", "xhigh", 2), "debug-urgent": ("smart", "xhigh", 2),
    "debug-high": ("smart", "xhigh", 2), "debug-low": ("smart", "xhigh", 0),
    "explore-easy": ("smart", "high", None), "research-easy": ("smart", "high", None),
    "plan-easy": ("smart", "high", None), "code-easy": ("smart", "high", None),
    "review-chunk": ("smart", None, None), "review-chunk-low": ("smart", None, 0),
    "review-chunk-high": ("smart", None, 2), "review-chunk-urgent": ("smart", None, 2),
    "review-chunk-interactive": ("smart", None, 2), "review-chunk-easy": ("smart", None, None),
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


# --- AC1: the rename + the 81-key alias map -----------------------------------

def test_c14_route_names_live_as_plain_groups():
    # [RQ8 (DECISIONS :59, ROUND 4) SUPERSEDES the F4 naming: the 77 grammar
    # names are PLAIN route:x model_list groups again — per-row bytes and the
    # retarget stand, the impl redirect class is gone.]
    rows = rows_by_name()
    impl = sorted(n for n in rows if n.startswith(IMPL_PREFIX))
    assert not impl, f"{len(impl)} impl: groups survive — RQ8 dropped the redirect class"
    route = sorted(n for n in rows if re.match(r"^route[:_-]", n))
    assert len(route) == 77, f"route groups {len(route)}, want the 77-row plain grammar"
    assert {re.split(r"^route[:_-]", n)[1] for n in route} == set(SNAPSHOT), \
        "the plain-group census != the §2a 77-suffix table"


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


# --- AC2: per-row bytes survive the rename + the RQ3 retarget -------------------

def test_c14_effort_priority_rung_preserved_per_row():
    rows = rows_by_name()
    stale = []
    for suffix, (_leg, effort, prio) in SNAPSHOT.items():
        e = rows.get(f"{IMPL_PREFIX}{suffix}") or rows.get(f"route:{suffix}")
        assert e is not None, f"neither {IMPL_PREFIX}{suffix} nor route:{suffix} exists — the 77 must not shrink"
        lp = e.get("litellm_params") or {}
        got_effort = lp.get("reasoning_effort")
        got_prio = (lp.get("extra_body") or {}).get("priority")
        if got_effort != effort:
            stale.append(f"{suffix}: effort {got_effort!r} != {effort!r}")
        if got_prio != prio:
            stale.append(f"{suffix}: priority {got_prio!r} != {prio!r}")
        got_rung = (e.get("model_info") or {}).get("max_input_tokens")
        if got_rung != RUNG:
            stale.append(f"{suffix}: rung {got_rung!r} != {RUNG} (*mi-fast-1m preserved)")
    assert not stale, f"per-row bytes moved (RQ2 'the retarget changes backend anchors only'): {stale[:8]}"


def test_c14_backend_split_reads_the_lane_rows():
    fast = params_of_lane_group(FAST_LANE)
    smart = params_of_lane_group(SMART_LANE)  # RQ3: retargeted Smart = THIS lane's params
    assert fast.get("model") and fast.get("api_base"), "harness: FAST_LANE params unreadable"
    assert smart.get("model") and smart.get("api_base"), "harness: SMART_LANE params unreadable"
    off = []
    for suffix, (leg, _e, _p) in SNAPSHOT.items():
        want = fast if leg == "fast" else smart
        rows = rows_by_name()
        e = rows.get(f"{IMPL_PREFIX}{suffix}") or rows.get(f"route:{suffix}")
        lp = (e or {}).get("litellm_params") or {}
        if lp.get("model") != want.get("model") or lp.get("api_base") != want.get("api_base"):
            off.append(f"{suffix} ({leg}): model={lp.get('model')!r} api_base={lp.get('api_base')!r}, "
                       f"want {want.get('model')!r} @ {want.get('api_base')!r}")
    assert not off, (
        f"backend bytes off the RQ3 split ({len(off)} rows, first 4): {off[:4]} — the 41 Fast ride "
        f"{FAST_LANE} as authored; the 36 Smart merge &leg-smart-live = the SHIPPED {SMART_LANE} row params "
        "(the parked swift-flash leg is superseded for route rows, DECISIONS :53)"
    )


# --- AC3: the untouched neighbors stay untouched --------------------------------

def test_c14_fallback_map_and_lane_rows_untouched():
    fb = (cfg().get("router_settings") or {}).get("context_window_fallbacks") or {}
    assert len(fb) == 3, f"context_window_fallbacks is {len(fb)} entries, want exactly 3 (C09 era unmoved)"
    assert set(fb.values()) == {"lane:swift-tp1-1m"}, (
        f"fallback targets {sorted(set(fb.values()))}, want the lane:swift-tp1-1m terminal (C09 era unmoved)")
    rows = rows_by_name()
    for lane in (FAST_LANE, SMART_LANE, "lane:swift-flash-tp2-524k"):
        assert lane in rows, f"{lane} vanished — C14 adds anchors to the lane rows, never renames or removes them"


# --- Shape (final): the seam sentence is authored alongside the surface ---------

def test_c14_rung_backend_seam_comment_present():
    text = (A.CHART_DIR / "values.yaml").read_text()
    m = re.search(r"(?is)seam[^\n]*\n(?:[^\n]*\n){0,12}", text)
    assert m and "524288" in m.group(0) + text[max(0, m.start() - 400):m.start()] \
        and "1048576" in m.group(0) + text[max(0, m.start() - 400):m.start()], (
        "no dated rung/backend SEAM sentence beside the alias block — the fold consequence (77 groups at "
        "1048576, 36 backends on the 524288-serving flash-tp2 lane; overlong Smart requests die at the "
        "backend, no hop) must be STATED, not left to the reader (C14 Shape final bullet)")


# --- rendered belt (suite gate): what the proxy mounts agrees with the file -----

_ok, _reason = A.deps_ready()


@pytest.mark.skipif(not _ok, reason=_reason)
def test_c14_rendered_census_plain_shape():
    # [RQ8 rendered belt: 77 plain route groups, zero impl, alias map == 4 trio
    # keys, every group renders the 1048576 rung, fallback map still 3.]
    render = A.rendered_config()
    alias = (render.get("router_settings") or {}).get("model_group_alias") or {}
    assert len(alias) == 4, f"rendered alias keys {len(alias)}, want the 4 trio renames (RQ8)"
    rows = [e for e in A.model_list(render)]
    names = {str(e.get("model_name")) for e in rows}
    assert not [n for n in names if n.startswith(IMPL_PREFIX)], "impl class survives the render"
    route = [e for e in rows if re.match(r"^route[:_-]", str(e.get("model_name", "")))]
    assert len(route) == 77, f"render carries {len(route)} route groups, want 77"
    off = [str(e.get("model_name")) for e in route
           if (e.get("model_info") or {}).get("max_input_tokens") != RUNG]
    assert not off, f"rendered rungs below {RUNG}: {off[:8]}"
    assert len((render.get("router_settings") or {}).get("context_window_fallbacks") or {}) == 3, \
        "rendered fallback map moved — RQ8 is naming-only, the 3-entry map stands"
