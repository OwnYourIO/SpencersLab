# AD-537 C03 — the runtime-adapter exposure contract (chunks/C03.md AC1/AC5).
#
# The three AD-537 rows (owner decision 2, dated 2026-12-30): the Small
# Uncensored group + lane:swift-spellbreak-tp2-1m ride the engine child-card
# wire id swift-qwen4-35b-tp2:spellbreak (RESEARCH A3: the engine addresses a
# loaded PEFT adapter as "<base>:<adapter>", one resident pod answers base +
# child), and the Medium Uncensored group duplicates the Medium order-4 seat's
# backend bytes (D43: a seat never re-spells its lane's served id — the pair
# moves together). The colon after hosted_vllm/ has zero in-repo precedent:
# these rows are authored on parked lanes, every arm here grades the offline
# render, and the router pass-through probe stays an owed cluster leg (C05) —
# no ramp runs before it, and a clean-alias fallback is an owner follow-up PR.
#
# Falsifiers deep-copy the parsed config and re-run the pure checkers (the
# suite's F16 law: a softened-to-never-fire checker cannot pass).

from __future__ import annotations

import copy

import pytest

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)

COLON_WIRE = "hosted_vllm/swift-qwen4-35b-tp2:spellbreak"
GLIMMER_SPELLBREAK_WIRE = "hosted_vllm/muse-glimmer-30b-spellbreak"
SWIFT_TP2_HOST = "http://gpu-radiance-swift-tp2.default.svc.cluster.local:8000/v1"
GLIMMER_SPELLBREAK_HOST = "http://gpu-radiance-glimmer-spellbreak-tp2.default.svc.cluster.local:8000/v1"
SWIFT_LEVELS = ["none", "low", "high", "xhigh"]
GLIMMER_LEVELS = ["none", "low", "medium", "high", "xhigh"]


def _cfg():
    A.require_chart("C03")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    return A.rendered_config()


def _rows_by_wire(cfg, wire):
    return [e for e in A.model_list(cfg)
            if str((e.get("litellm_params") or {}).get("model", "")) == wire]


def _by_name(cfg, name):
    return [e for e in A.model_list(cfg) if str(e.get("model_name")) == name]


def check_ad537_rows(cfg) -> list[str]:
    errs = []
    colon = _rows_by_wire(cfg, COLON_WIRE)
    # AC1: exactly the two AD-537 rows carry the colon wire byte — nothing else
    # on the surface may address the child-card id (a third carrier would mean
    # the D-P1 shape drifted into a bare row or alias).
    colon_names = sorted(str(e.get("model_name")) for e in colon)
    if colon_names != ["Small Uncensored", "lane:swift-spellbreak-tp2-1m"]:
        errs.append(f"rows on {COLON_WIRE}: {colon_names}, want exactly "
                    "['Small Uncensored', 'lane:swift-spellbreak-tp2-1m']")
    # The glimmer-spellbreak wire gains exactly one model: site (Medium
    # Uncensored) over its pre-AD-537 pair (lane row + Medium order-4 seat).
    glimmer = _rows_by_wire(cfg, GLIMMER_SPELLBREAK_WIRE)
    glimmer_names = sorted(str(e.get("model_name")) for e in glimmer)
    if glimmer_names != ["Medium", "Medium Uncensored", "lane:glimmer-spellbreak-tp2-1m"]:
        errs.append(f"rows on {GLIMMER_SPELLBREAK_WIRE}: {glimmer_names}, want the pair + the "
                    "AD-537 Medium Uncensored carrier")
    # D43 move-together: the Medium Uncensored backend bytes equal the Medium
    # order-4 seat's (it is the seat's twin, not a re-spell); it carries no
    # order — a single-member group cannot imply failover.
    seat = next((e for e in _by_name(cfg, "Medium")
                 if (e.get("litellm_params") or {}).get("order") == 4), None)
    mu = _by_name(cfg, "Medium Uncensored")
    assert seat is not None and len(mu) == 1, "teeth harness: Medium seat/AD-537 row missing"
    sp, mp = seat.get("litellm_params") or {}, mu[0].get("litellm_params") or {}
    if {k: mp.get(k) for k in ("model", "api_base", "api_key", "timeout", "stream_timeout")} \
            != {k: sp.get(k) for k in ("model", "api_base", "api_key", "timeout", "stream_timeout")}:
        errs.append(f"Medium Uncensored backend bytes drifted from the Medium order-4 seat: {mp}")
    if "order" in mp:
        errs.append("Medium Uncensored carries an order byte — single-member groups take none")
    for name, want_id, host, levels in (
            ("Small Uncensored", "small-uncensored-swift-spellbreak-tp2", SWIFT_TP2_HOST, SWIFT_LEVELS),
            ("Medium Uncensored", "medium-uncensored-glimmer-spellbreak-tp2", GLIMMER_SPELLBREAK_HOST, GLIMMER_LEVELS)):
        rows = _by_name(cfg, name)
        if len(rows) != 1:
            errs.append(f"{name} ×{len(rows)}, want ×1 (single-member group — the sanctioned-"
                        "duplicate set must not widen)")
            continue
        p = rows[0].get("litellm_params") or {}
        info = rows[0].get("model_info") or {}
        if p.get("api_base") != host or p.get("api_key") != "none" \
                or A.num(p.get("timeout")) < 7200 or A.num(p.get("stream_timeout")) < 7200:
            errs.append(f"{name} params drifted from its lane's host/timeout bytes: {p}")
        if info.get("id") != want_id or info.get("max_input_tokens") != 1048576 \
                or info.get("supports_reasoning") is not True \
                or info.get("reasoning_effort_levels") != levels:
            errs.append(f"{name} model_info drifted (id/window/levels): {info}")
    return errs


def test_ad537_row_bytes_and_d43_pair():
    cfg = _cfg()
    errs = check_ad537_rows(cfg)
    assert not errs, f"AD-537 row contract failure: {errs}"
    # Teeth: a third colon carrier (planting the child id on a bare-name row),
    # and a D43 drift (Medium Uncensored re-spelling its seat's api_base) each
    # redden the same checker.
    planted = copy.deepcopy(cfg)
    planted["model_list"].append({"model_name": "swift-spellbreak-bare-plant",
                                  "litellm_params": {"model": COLON_WIRE, "api_base": SWIFT_TP2_HOST}})
    assert any("Small Uncensored" in e for e in check_ad537_rows(planted)), \
        "teeth: a third colon-wire carrier escaped the D-P1 carrier census"
    planted2 = copy.deepcopy(cfg)
    for e in planted2["model_list"]:
        if str(e.get("model_name")) == "Medium Uncensored":
            e["litellm_params"]["api_base"] = "http://gpu-radiance-glimmer-q4-tp2.default.svc.cluster.local:8000/v1"
    assert any("Medium Uncensored backend bytes drifted" in e for e in check_ad537_rows(planted2)), \
        "teeth: a D43 re-spell on Medium Uncensored escaped"
    planted3 = copy.deepcopy(cfg)
    for e in planted3["model_list"]:
        if str(e.get("model_name")) == "Medium Uncensored":
            e["litellm_params"]["order"] = 1
    assert any("order byte" in e for e in check_ad537_rows(planted3)), \
        "teeth: an order byte on the single-member group escaped"


def check_ad537_no_membership(cfg) -> list[str]:
    """AC5: the new rows join no surface that stayed put — no alias key (the
    map stays the 4 trio keys), no fallback-chain membership (1M-rung rows are
    entry-free), no route:* resurrection."""
    errs = []
    rs = cfg.get("router_settings") or {}
    alias = rs.get("model_group_alias") or {}
    want_alias = {"qwen3.8-flash-next-tp1": "lane:flash-tp1-524k",
                  "qwen3.8-flash-next-tp2": "lane:flash-tp2-524k",
                  "swift-qwen4-35b-tp1": "lane:swift-tp1-1m",
                  "swift-qwen4-35b-tp2": "lane:swift-tp2-1m"}
    if alias != want_alias:
        errs.append(f"model_group_alias moved: {alias}, want the 4 trio keys exactly "
                    "(D-P1: swift-spellbreak gets no alias key)")
    chain = A.normalize_fallbacks(rs)
    for src in chain:
        if "Uncensored" in src or src == "lane:swift-spellbreak-tp2-1m":
            errs.append(f"chain source {src!r} is an AD-537 row — the 1M rung is entry-free "
                        "(the rung-VALUE law beside router_settings)")
    for ts in chain.values():
        for t in ts:
            if "Uncensored" in t or t == "lane:swift-spellbreak-tp2-1m":
                errs.append(f"chain target {t!r} is an AD-537 row — nothing may hop to it")
    return errs


def test_ad537_no_alias_no_chain_membership():
    cfg = _cfg()
    errs = check_ad537_no_membership(cfg)
    assert not errs, f"AD-537 membership failure (AC5): {errs}"
    planted = copy.deepcopy(cfg)
    planted["router_settings"]["model_group_alias"]["swift-qwen4-35b-tp2:spellbreak"] = "Small Uncensored"
    assert any("4 trio keys" in e for e in check_ad537_no_membership(planted)), \
        "teeth: a colon alias key escaped (the AD-437-era design refusal is unpinned)"
    planted2 = copy.deepcopy(cfg)
    planted2["router_settings"]["context_window_fallbacks"] = \
        [{k: v} for k, v in A.normalize_fallbacks(planted2["router_settings"]).items()] + \
        [{"lane:swift-spellbreak-tp2-1m": ["lane:flash-tp2-524k"]}]
    assert any("chain source" in e for e in check_ad537_no_membership(planted2)), \
        "teeth: a chain entry on the 1M child lane escaped"


def test_ad537_medium_group_carried_not_duplicated():
    """The AD-519 C07 order-4 glimmer seat (origin/main #692) rides along
    byte-identical — C03 carries it, never re-adds it: Medium stays exactly
    4 members in orders 1-4 and the sanctioned-duplicate set stays
    {Medium, Experiment, Speak} (test_uniqueness law; the Uncensored groups
    are singletons and must NOT widen it)."""
    cfg = _cfg()
    medium = _by_name(cfg, "Medium")
    assert [(e.get("litellm_params") or {}).get("order") for e in medium] == [1, 2, 3, 4], \
        "Medium order set moved — C03 carries the seat, it does not re-author it"
    assert sorted(A.duplicate_exposed(cfg)) == ["Experiment", "Medium", "Speak"], \
        f"sanctioned-duplicate set widened: {sorted(A.duplicate_exposed(cfg))}"
    assert not A.uniqueness_violations(cfg), \
        f"uniqueness law broke around the AD-537 rows: {A.uniqueness_violations(cfg)}"
