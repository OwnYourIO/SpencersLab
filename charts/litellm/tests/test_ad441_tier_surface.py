# AD-441 C01 tier-surface contract (agent-test, 2026-12-22).
#
# The 91-row surface (77 route:* + 14 non-route) becomes the 18-row tier
# surface: Small ×1, Medium ×3, Large ×1, Experiment ×2, 7 lane: rows,
# vision, and the 3 bare rows. Every surviving row is literal — zero
# anchors in the model_list (Q-V3) — and the two cloud members omit
# max_input_tokens (Q-V2) and carry no reasoning_effort byte in
# litellm_params. The AD-441 follow-up lifts the D23 deferral for local
# members: every reasoning row declares model_info.
# reasoning_effort_levels (the two cloud members carry a flagged
# UNPROVEN inference), while no row carries a params default.
#
# Reads parse charts/litellm/values.yaml directly (yaml.safe_load resolves
# any anchor tree, so a dangling merge key fails the parse itself); the
# render-gated arm rides the suite's helm gate and skips without deps.
# The base-param tables below are the pre-AD-441 resolved bytes read off
# base ee821601e — dev must keep Small/lane params byte-for-byte.

from __future__ import annotations

import re

import pytest
import yaml

import airouter_testlib as A

VALUES = A.CHART_DIR / "values.yaml"

# name -> (litellm_params, model_info) as resolved at base ee821601e
# plus the AD-441 follow-up reasoning_effort_levels. Small is the
# renamed Fast row; vision is the de-anchored literal copy of the same
# swift-tp1 bytes.
BASE_PARAMS = {
    "Small": (
        {"model": "hosted_vllm/swift-qwen4-35b-tp1",
         "api_base": "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1",
         "api_key": "none", "timeout": 7200, "stream_timeout": 7200},
        {"max_input_tokens": 1048576, "supports_reasoning": True, "reasoning_effort_levels": ["none", "low", "high", "xhigh"]},
    ),
    "lane:flash-tp1-524k": (
        {"model": "hosted_vllm/qwen3.8-flash-next-tp1",
         "api_base": "http://gpu-radiance-flash-tp1.default.svc.cluster.local:8000/v1",
         "api_key": "none", "timeout": 7200, "stream_timeout": 7200},
        {"max_input_tokens": 524288, "supports_reasoning": True, "reasoning_effort_levels": ["none", "low", "medium", "xhigh"]},
    ),
    "lane:flash-tp2-524k": (
        {"model": "hosted_vllm/qwen3.8-flash-next-tp2",
         "api_base": "http://gpu-radiance-flash-tp2.default.svc.cluster.local:8000/v1",
         "api_key": "none", "timeout": 7200, "stream_timeout": 7200},
        {"max_input_tokens": 524288, "supports_reasoning": True, "reasoning_effort_levels": ["none", "low", "medium", "xhigh"]},
    ),
    "lane:swift-tp1-1m": (
        {"model": "hosted_vllm/swift-qwen4-35b-tp1",
         "api_base": "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1",
         "api_key": "none", "timeout": 7200, "stream_timeout": 7200},
        {"max_input_tokens": 1048576, "supports_reasoning": True, "reasoning_effort_levels": ["none", "low", "high", "xhigh"]},
    ),
    "lane:swift-tp2-1m": (
        {"model": "hosted_vllm/swift-qwen4-35b-tp2",
         "api_base": "http://gpu-radiance-swift-tp2.default.svc.cluster.local:8000/v1",
         "api_key": "none", "timeout": 7200, "stream_timeout": 7200},
        {"max_input_tokens": 1048576, "supports_reasoning": True, "reasoning_effort_levels": ["none", "low", "high", "xhigh"]},
    ),
    "lane:swift-flash-tp2-524k": (
        {"model": "hosted_vllm/swift-flash-tp2",
         "api_base": "http://gpu-radiance-swift-flash-tp2.default.svc.cluster.local:8000/v1",
         "api_key": "none", "timeout": 7200, "stream_timeout": 7200},
        {"max_input_tokens": 524288, "supports_reasoning": True, "reasoning_effort_levels": ["none", "low", "medium", "xhigh"]},
    ),
    "lane:glimmer-q4-tp2-1m": (
        {"model": "hosted_vllm/muse-glimmer-30b-i4r",
         "api_base": "http://gpu-radiance-glimmer-q4-tp2.default.svc.cluster.local:8000/v1",
         "api_key": "none", "timeout": 7200, "stream_timeout": 7200},
        {"max_input_tokens": 1048576, "supports_reasoning": True, "reasoning_effort_levels": ["none", "low", "medium", "high", "xhigh"]},
    ),
    "lane:glimmer-q8-tp2-1m": (
        {"model": "hosted_vllm/muse-glimmer-30b-i8",
         "api_base": "http://gpu-radiance-glimmer-q8-tp2.default.svc.cluster.local:8000/v1",
         "api_key": "none", "timeout": 7200, "stream_timeout": 7200},
        {"max_input_tokens": 1048576, "supports_reasoning": True, "reasoning_effort_levels": ["none", "low", "medium", "high", "xhigh"]},
    ),
    "vision": (
        {"model": "hosted_vllm/swift-qwen4-35b-tp1",
         "api_base": "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1",
         "api_key": "none", "timeout": 7200, "stream_timeout": 7200},
        {"max_input_tokens": 1048576, "supports_reasoning": True, "reasoning_effort_levels": ["none", "low", "high", "xhigh"]},
    ),
}

# (order, model, api_base, model_info.id, max_input_tokens,
# reasoning_effort_levels) — chunk C01 task bytes, in group order, plus
# the AD-441 follow-up level sets.
MEDIUM_MEMBERS = [
    (1, "hosted_vllm/muse-glimmer-30b-i4r",
     "http://gpu-radiance-glimmer-q4-tp2.default.svc.cluster.local:8000/v1",
     "medium-glimmer-q4-tp2", 1048576,
     ["none", "low", "medium", "high", "xhigh"]),
    (2, "hosted_vllm/swift-flash-tp2",
     "http://gpu-radiance-swift-flash-tp2.default.svc.cluster.local:8000/v1",
     "medium-swift-flash-tp2", 524288,
     ["none", "low", "medium", "xhigh"]),
    (3, "hosted_vllm/qwen3.8-flash-next-tp2",
     "http://gpu-radiance-flash-tp2.default.svc.cluster.local:8000/v1",
     "medium-flash-tp2", 524288,
     ["none", "low", "medium", "xhigh"]),
    # AD-519 C07, dated 2026-12-30 (owner direction): the parked spellbreak
    # lane seats as the failover tail, same model/api_base bytes as its own
    # lane row (the D43 served-path law) and the glimmer five-word level set.
    (4, "hosted_vllm/muse-glimmer-30b-spellbreak",
     "http://gpu-radiance-glimmer-spellbreak-tp2.default.svc.cluster.local:8000/v1",
     "medium-glimmer-spellbreak-tp2", 1048576,
     ["none", "low", "medium", "high", "xhigh"]),
]

LANE_NAMES = {
    "lane:flash-tp1-524k", "lane:flash-tp2-524k", "lane:swift-tp1-1m",
    "lane:swift-tp2-1m", "lane:swift-flash-tp2-524k",
    "lane:glimmer-q4-tp2-1m", "lane:glimmer-q8-tp2-1m",
    # AD-519: the parked spellbreak lane row joins the lane census (8th).
    "lane:glimmer-spellbreak-tp2-1m",
    # AD-537 (dated 2026-12-30): the runtime-adapter child lane joins (9th) —
    # the exposed swift-spellbreak name; colon wire id pending the probe leg.
    "lane:swift-spellbreak-tp2-1m",
}


def cfg():
    return A.chart_values()["config"]


def rows():
    return A.model_list(cfg())


def by_name(name):
    return [e for e in rows() if str(e.get("model_name")) == name]


def _model_list_text():
    """The model_list block of values.yaml only (from its `model_list:` key
    to the next top-level key), comment lines dropped — the anchor law
    grades authored YAML, not dated history in comments. The root
    &litellm* anchors outside this block feed the checksum source and are
    out of this chunk's scope (only the five model_list anchors die)."""
    lines = VALUES.read_text().splitlines()
    start = next(i for i, ln in enumerate(lines) if ln.strip() == "model_list:")
    end = next((i for i in range(start + 1, len(lines))
                if re.match(r"^[A-Za-z][\w-]*:", lines[i])), len(lines))
    return "\n".join(ln for ln in lines[start:end] if not ln.lstrip().startswith("#"))


def test_census_is_18_rows_zero_routes():
    """AC1: exactly 27 rows — the AD-441 18-row tier surface (Small ×1,
    Medium ×3, Large ×1, Experiment ×2, 7 lane: rows, vision, 3 bare
    rows) plus the AD-437 C26 3 fleet bare rows, breeze (C30) and the
    Listen/Speak/Embedding groups (C31) plus the single AD-503
    C03 Quick row — and zero route:* rows; the 4 alias keys and 3
    fallback entries stand. [AD-437 C26/C29/C30/C31, dated 2026-12-23:
    census re-pinned 18 -> 21 -> 26; AD-503 C03, dated 2026-12-25:
    26 -> 27.]"""
    names = [str(e.get("model_name")) for e in rows()]
    # AD-519: 27 -> 28 (the spellbreak lane row) -> 29 (C07: the spellbreak
    # Medium seat). AD-537: 29 -> 32 (the Uncensored pair + the
    # swift-spellbreak child lane row).
    assert len(names) == 32, f"model_list has {len(names)} rows, want 32: {names}"
    assert not [n for n in names if n.startswith("route:")], \
        f"route:* rows survive: {[n for n in names if n.startswith('route:')]}"
    counts = {n: names.count(n) for n in set(names)}
    assert counts["Small"] == 1, f"Small ×{counts['Small']}, want ×1"
    assert counts["Medium"] == 4, f"Medium ×{counts['Medium']}, want ×4 (AD-519 C07)"
    assert counts["Large"] == 1, f"Large ×{counts['Large']}, want ×1"
    assert counts["Experiment"] == 2, f"Experiment ×{counts['Experiment']}, want ×2"
    assert {n for n in names if n.startswith("lane:")} == LANE_NAMES, \
        f"lane rows {sorted(n for n in names if n.startswith('lane:'))}, want the 9 lanes"
    for bare in ("qwen3-embedding-0.6b", "whisper-large-v3", "swift-spellbreaker-q6k",
                 "qwen3-asr-1.7b", "ming3-tts-0.5b", "qwen3-embedding-4b", "breeze-tts-2"):
        assert counts.get(bare) == 1, f"bare row {bare} ×{counts.get(bare)}, want ×1"
    assert counts.get("vision") == 1, "vision row missing or duplicated"
    assert counts.get("Quick") == 1, f"Quick ×{counts.get('Quick')}, want ×1 (AD-503 C03)"
    assert counts.get("Small Uncensored") == 1 and counts.get("Medium Uncensored") == 1, \
        f"AD-537 Uncensored pair drifted: Small Uncensored ×{counts.get('Small Uncensored')} " \
        f"Medium Uncensored ×{counts.get('Medium Uncensored')}, want ×1 each"
    assert counts.get("Listen") == 1 and counts.get("Speak") == 2 \
        and counts.get("Embedding") == 1, \
        f"C31 group counts drifted: Listen×{counts.get('Listen')} Speak×{counts.get('Speak')} Embedding×{counts.get('Embedding')}"
    rs = cfg().get("router_settings") or {}
    assert len(rs.get("model_group_alias") or {}) == 4, \
        f"model_group_alias has {len(rs.get('model_group_alias') or {})} keys, want 4"
    assert len(rs.get("context_window_fallbacks") or {}) == 3, \
        f"context_window_fallbacks has {len(rs.get('context_window_fallbacks') or {})} entries, want 3"
    assert rs.get("routing_strategy") == "simple-shuffle", \
        f"routing_strategy is {rs.get('routing_strategy')!r}, want simple-shuffle (unchanged)"
    assert not any("weight" in (e.get("litellm_params") or {})
                   or "rpm" in (e.get("litellm_params") or {})
                   or "tpm" in (e.get("litellm_params") or {}) for e in rows()), \
        "a weight/rpm/tpm policy appeared — order failover only (plan out of scope)"


def test_quick_is_a_single_swift_row_thinking_off_by_default():
    """AD-503 C03 AC1: exactly one Quick row, cloning the Small backend
    bytes plus exactly one new byte — litellm_params.
    reasoning_effort: "none". Single row, so no order and no
    model_info.id (keys on (Quick, None)); the full swift level set
    stays declared (a ["none"]-only clamp would be display-only).
    No extra_body, no model_info.default_reasoning_effort, no
    supports_reasoning: false — the three proven non-mechanisms."""
    quick = by_name("Quick")
    assert len(quick) == 1, f"Quick ×{len(quick)}, want ×1"
    entry = quick[0]
    p = entry.get("litellm_params") or {}
    assert p.get("model") == "hosted_vllm/swift-qwen4-35b-tp1", f"Quick model {p.get('model')!r}"
    assert p.get("api_base") == "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1", \
        f"Quick api_base {p.get('api_base')!r}"
    assert p.get("api_key") == "none" and p.get("timeout") == 7200 and p.get("stream_timeout") == 7200, \
        f"Quick params drifted from the Small bytes: {p}"
    assert p.get("reasoning_effort") == "none", \
        f"Quick reasoning_effort is {p.get('reasoning_effort')!r}, want exactly \"none\" (default-off)"
    assert "order" not in p, "Quick is a single row — an order byte would imply a group"
    assert "extra_body" not in p, "Quick must not use extra_body/chat_template_kwargs (dropped on /v1/responses)"
    info = entry.get("model_info") or {}
    assert "id" not in info, "Quick is a single row — no model_info.id (keys on (Quick, None))"
    assert info.get("max_input_tokens") == 1048576 and info.get("supports_reasoning") is True, \
        f"Quick model_info drifted: {info}"
    assert info.get("reasoning_effort_levels") == ["none", "low", "high", "xhigh"], \
        f"Quick levels {info.get('reasoning_effort_levels')!r}, want the full swift set"
    assert "default_reasoning_effort" not in info, \
        "Quick must not use model_info.default_reasoning_effort (never injected, LiteLLM #53819)"


def test_medium_is_a_four_member_order_group():
    """AC1: Medium members in order 1/2/3/4 with the exact bytes, distinct
    model_info.ids and windows; order sits inside litellm_params; no
    reasoning_effort byte on any member. [AD-519 C07, dated 2026-12-30:
    order 4 is the parked spellbreak seat — the tail, so a parked lane never
    displaces a live member.]"""
    members = by_name("Medium")
    assert len(members) == 4, f"Medium has {len(members)} rows, want 4"
    assert [ (e.get("litellm_params") or {}).get("order") for e in members] == [1, 2, 3, 4], \
        "Medium members are not in order 1/2/3/4 in list order"
    for entry, (order, model, api_base, mid, window, levels) in zip(members, MEDIUM_MEMBERS):
        p = entry.get("litellm_params") or {}
        assert p.get("order") == order and p.get("model") == model \
            and p.get("api_base") == api_base and p.get("api_key") == "none" \
            and p.get("timeout") == 7200 and p.get("stream_timeout") == 7200, \
            f"Medium order:{order} params drifted: {p}"
        assert "reasoning_effort" not in p, \
            f"Medium order:{order} carries a reasoning_effort default — levels answer, not params"
        info = entry.get("model_info") or {}
        assert info.get("id") == mid and info.get("max_input_tokens") == window \
            and info.get("supports_reasoning") is True \
            and info.get("reasoning_effort_levels") == levels, \
            f"Medium order:{order} model_info drifted: {info}"
    # The group is unanchored: no anchor/merge/alias syntax may appear in
    # the authored Medium rows (the dynamic-change requirement, owner Q2).
    assert "&" not in _model_list_text() and "<<" not in _model_list_text(), \
        "anchor or merge syntax survives in the model_list authoring"


def test_large_and_experiment_placeholders():
    """AC1: Large is the single openrouter placeholder with no window and
    no effort byte; Experiment order:1 is the renamed bare glimmer-q8 row
    (no timeouts added, window kept), order:2 the openrouter placeholder
    with no window and no effort byte."""
    large = by_name("Large")
    assert len(large) == 1, f"Large has {len(large)} rows, want 1"
    p = large[0].get("litellm_params") or {}
    assert p.get("model") == "openrouter/qwen/qwen3.8-2.4t-a95b", f"Large model {p.get('model')!r}"
    assert p.get("api_key") == "os.environ/OPENROUTER_API_KEY", f"Large api_key {p.get('api_key')!r}"
    assert "reasoning_effort" not in p, "Large carries a reasoning_effort default — levels answer, not params"
    info = large[0].get("model_info") or {}
    assert info.get("id") == "large-qwen3.8-2.4t-a95b", f"Large id {info.get('id')!r}"
    assert info.get("supports_reasoning") is True, "Large supports_reasoning missing"
    # UNPROVEN template-family inference, flagged beside the row (same
    # honesty as the window flag below) — the level set ships, its
    # provenance does not claim a probe.
    assert info.get("reasoning_effort_levels") == ["none", "low", "medium", "xhigh"], \
        f"Large reasoning_effort_levels drifted: {info.get('reasoning_effort_levels')!r}"
    assert "max_input_tokens" not in info, \
        "Large ships max_input_tokens — Q-V2 omits the cloud window until a probe"

    exp = by_name("Experiment")
    assert len(exp) == 2, f"Experiment has {len(exp)} rows, want 2"
    first, second = exp
    fp = first.get("litellm_params") or {}
    assert fp.get("order") == 1 and fp.get("model") == "hosted_vllm/muse-glimmer-30b-i8" \
        and fp.get("api_base") == "http://gpu-radiance-glimmer-q8-tp2.default.svc.cluster.local:8000/v1" \
        and fp.get("api_key") == "none", f"Experiment order:1 drifted: {fp}"
    assert "timeout" not in fp and "stream_timeout" not in fp, \
        "Experiment order:1 gained timeouts — keep the original bare-row shape"
    assert "reasoning_effort" not in fp, "Experiment order:1 carries a reasoning_effort byte"
    finfo = first.get("model_info") or {}
    assert finfo.get("id") == "experiment-glimmer-q8-tp2" \
        and finfo.get("max_input_tokens") == 1048576 \
        and finfo.get("supports_reasoning") is True \
        and finfo.get("reasoning_effort_levels") == ["none", "low", "medium", "high", "xhigh"], \
        f"Experiment order:1 model_info drifted: {finfo}"
    sp = second.get("litellm_params") or {}
    assert sp.get("order") == 2 and sp.get("model") == "openrouter/qwen/qwen3.8-27b" \
        and sp.get("api_key") == "os.environ/OPENROUTER_API_KEY", f"Experiment order:2 drifted: {sp}"
    assert "reasoning_effort" not in sp, "Experiment order:2 carries a reasoning_effort default"
    sinfo = second.get("model_info") or {}
    assert sinfo.get("id") == "experiment-qwen3.8-27b" and sinfo.get("supports_reasoning") is True \
        and sinfo.get("reasoning_effort_levels") == ["none", "low", "medium", "xhigh"], \
        f"Experiment order:2 model_info drifted: {sinfo}"
    assert "max_input_tokens" not in sinfo, \
        "Experiment order:2 ships max_input_tokens — Q-V2 omits the cloud window until a probe"
    assert not by_name("muse-glimmer-30b-i8"), \
        "the bare muse-glimmer-30b-i8 row survives — renamed into Experiment"
    # Placeholder semantics must be stated beside the rows (chunk tasks).
    comments = "\n".join(ln for ln in VALUES.read_text().splitlines()
                        if ln.lstrip().startswith("#"))
    assert "OPENROUTER_API_KEY" in comments and "inert" in comments.lower(), \
        "no dated placeholder-semantics comment beside the cloud rows"
    assert comments.count("UNPROVEN") >= 2, \
        "both cloud members' reasoning_effort_levels must be flagged UNPROVEN beside their rows"


def test_reasoning_effort_levels_census():
    """AD-441 follow-up: all 16 reasoning rows (15 + AD-503 C03 Quick) declare exactly their
    ruled levels (none first), bare rows declare none, and no row
    carries a litellm_params.reasoning_effort default. Teeth: a
    planted wrong level, a planted level on a bare row, and a planted
    params default each redden the shared checker."""
    import copy

    assert not A.check_reasoning_effort_levels(cfg()), \
        f"level census failed: {A.check_reasoning_effort_levels(cfg())}"
    planted = copy.deepcopy(cfg())
    for entry in A.model_list(planted):
        if str(entry.get("model_name")) == "Small":
            entry["model_info"]["reasoning_effort_levels"] = ["none", "low", "medium", "xhigh"]
            break
    assert any("Small" in e for e in A.check_reasoning_effort_levels(planted)), \
        "teeth: a planted wrong level on Small escaped the checker"
    planted2 = copy.deepcopy(cfg())
    for entry in A.model_list(planted2):
        if str(entry.get("model_name")) == "whisper-large-v3":
            entry["model_info"] = {"reasoning_effort_levels": ["none", "low"]}
            break
    assert any("whisper" in e for e in A.check_reasoning_effort_levels(planted2)), \
        "teeth: a planted level on a bare row escaped the checker"
    planted3 = copy.deepcopy(cfg())
    planted3["model_list"][0]["litellm_params"]["reasoning_effort"] = "xhigh"
    assert A.check_reasoning_effort_levels(planted3), \
        "teeth: a planted params default escaped the checker"


def test_no_anchors_anywhere():
    """AC2: zero anchor definitions and zero merge keys in the model_list
    authoring (all five AD-437 anchors die with the route rows), and no
    Fast/Smart/leg-*/mi-* strings in live (non-comment) model_list bytes."""
    text = _model_list_text()
    assert not re.search(r"&[A-Za-z_][A-Za-z0-9_-]*", text), \
        f"an anchor definition survives in the model_list authoring: {re.findall(r'&[A-Za-z_][A-Za-z0-9_-]*', text)}"
    assert not re.search(r"(?m)^\s*<<:", text), "a <<: merge key survives in the model_list"
    assert not re.search(r":\s*\*[A-Za-z_]", text), \
        "an alias back-ref (*name) survives in the model_list"
    for banned in ("Fast", "Smart", "leg-fast", "leg-smart", "mi-fast-1m", "mi-smart"):
        assert not re.search(rf"\b{re.escape(banned)}\b", text), \
            f"{banned!r} survives in live model_list bytes (dated comments may keep it)"


def test_small_and_lane_rows_unchanged_params():
    """AC2: Small and all 7 lane rows (and vision, de-anchored) resolve to
    their base params byte-for-byte — the rename/de-anchor moves no bytes."""
    for name, (want_params, want_info) in BASE_PARAMS.items():
        got = by_name(name)
        assert len(got) == 1, f"{name} ×{len(got)}, want exactly one row"
        assert got[0].get("litellm_params") == want_params, \
            f"{name} litellm_params drifted: {got[0].get('litellm_params')} != {want_params}"
        assert got[0].get("model_info") == want_info, \
            f"{name} model_info drifted: {got[0].get('model_info')} != {want_info}"


def test_alias_and_fallback_maps_byte_identical_to_base():
    """AC3: the 4 model_group_alias keys and 3 context_window_fallbacks
    entries are the base maps, byte for byte."""
    rs = cfg().get("router_settings") or {}
    assert rs.get("model_group_alias") == {
        "qwen3.8-flash-next-tp1": "lane:flash-tp1-524k",
        "qwen3.8-flash-next-tp2": "lane:flash-tp2-524k",
        "swift-qwen4-35b-tp1": "lane:swift-tp1-1m",
        "swift-qwen4-35b-tp2": "lane:swift-tp2-1m",
    }, f"model_group_alias drifted: {rs.get('model_group_alias')}"
    assert rs.get("context_window_fallbacks") == {
        "lane:swift-flash-tp2-524k": "lane:swift-tp1-1m",
        "lane:flash-tp2-524k": "lane:swift-tp1-1m",
        "lane:flash-tp1-524k": "lane:swift-tp1-1m",
    }, f"context_window_fallbacks drifted: {rs.get('context_window_fallbacks')}"


# --- rendered belt (suite gate): the proxy mounts what the file says -------

_ok, _reason = A.deps_ready()


@pytest.mark.skipif(not _ok, reason=_reason)
def test_rendered_tier_surface():
    """AC4: canonical render carries the 27-row tier surface (the AD-441
    18 plus the C26 fleet bare rows, breeze (C30) and the C31 groups),
    zero route:* rows, distinct Medium/Experiment model_info.ids, and
    leaks no anchor syntax."""
    render = A.rendered_config()
    names = [str(e.get("model_name")) for e in A.model_list(render)]
    # AD-519: 27 -> 28 (spellbreak lane row) -> 29 (C07 spellbreak Medium seat).
    # AD-537: 29 -> 32 (the Uncensored pair + the swift-spellbreak child lane row).
    assert len(names) == 32, f"render carries {len(names)} rows, want 32"
    for bare in ("qwen3-asr-1.7b", "ming3-tts-0.5b", "qwen3-embedding-4b", "breeze-tts-2"):
        assert names.count(bare) == 1, f"render {bare} ×{names.count(bare)}, want ×1"
    assert not [n for n in names if n.startswith("route:")], "render carries route:* rows"
    for name, want in (("Small", 1), ("Quick", 1), ("Medium", 4), ("Large", 1), ("Experiment", 2),
                       ("Listen", 1), ("Speak", 2), ("Embedding", 1),
                       # AD-537 (dated): the Uncensored pair on the render too.
                       ("Small Uncensored", 1), ("Medium Uncensored", 1)):
        assert names.count(name) == want, f"render {name} ×{names.count(name)}, want ×{want}"
    speak = [e for e in A.model_list(render) if str(e.get("model_name")) == "Speak"]
    assert [(e.get("litellm_params") or {}).get("order") for e in speak] == [1, 2]
    assert {(e.get("model_info") or {}).get("id") for e in speak} == {
        "speak-ming3-tts-0.5b", "speak-breeze-tts-2"}
    assert all(A.is_c31_tier_group_row(e) for e in speak), \
        f"rendered Speak rows drift from the C31 shape: {speak}"
    medium = [e for e in A.model_list(render) if str(e.get("model_name")) == "Medium"]
    assert [(e.get("litellm_params") or {}).get("order") for e in medium] == [1, 2, 3, 4]
    assert {(e.get("model_info") or {}).get("id") for e in medium} == {
        "medium-glimmer-q4-tp2", "medium-swift-flash-tp2", "medium-flash-tp2",
        "medium-glimmer-spellbreak-tp2"}
    experiment = [e for e in A.model_list(render) if str(e.get("model_name")) == "Experiment"]
    assert [(e.get("litellm_params") or {}).get("order") for e in experiment] == [1, 2]
    assert {(e.get("model_info") or {}).get("id") for e in experiment} == {
        "experiment-glimmer-q8-tp2", "experiment-qwen3.8-27b"}
    assert not A.check_reasoning_effort_levels(render), \
        f"rendered level census failed: {A.check_reasoning_effort_levels(render)}"
    raw = A.render_raw()
    assert not re.search(r"(?m)^\s*<<:", raw), "render leaks a <<: merge key"
    assert not re.search(r"(?m)^\s*[^#\n]*&[A-Za-z_][A-Za-z0-9_-]*", raw), \
        "render leaks anchor syntax"
    assert not re.search(r"(?m)^\s*[^#\n]*:\s*\*[A-Za-z_]", raw), \
        "render leaks an alias back-ref"