# C02 config-behaviour contract, part 3 — the D15 auto-routing chain
# (chunks/C02.md AC4, superseding the D5 no-fallbacks shape): pre-call checks
# ON, the 262144 -> 524288 -> 1048576 rung ladder strictly ascending, the
# top rung terminal, health-check routing ON so a lane that fails a REAL
# request is held out of rotation for cooldown_time instead of stalling the
# chain (S19; REACTIVE-ONLY since D41 — the active 300 s probe scanner is
# removed because its synthetic requests crashed the llama.cpp engines, so a
# resting lane is discovered by its first real request, never by a probe),
# NO passthrough groups at all (D42a, a1ca26e5e: the llama-swap rows are
# retired — the router is radiance-only),
# and the dated doctrine amendment + tuning recorded as comments in the
# chart's values (comments never survive toYaml, so that arm reads the
# SOURCE file, not the render — TEST_SPEC §1 normalized-YAML law).
#
# Firing proof (chain fires, cooled lane skipped, counting cost) is NOT
# offline-checkable — those are the C07 live-checklist items 8a/8b/8c; do not
# fake them here (chunk note). This suite pins the SHAPE.
#
# Live re-probes backing this ticket's contracts (lane replicas = the resting
# shape item 8b will re-read): airouter_testlib.py header (agent-test,
# 2026-12-09).

from __future__ import annotations

import copy

import pytest

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)

LADDER = (262144, 524288, 1048576)  # the D15 rungs


def _cfg():
    A.require_chart("C02")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    return A.rendered_config()


def check_chain(cfg) -> list[str]:
    errs = []
    rs = cfg.get("router_settings") or {}
    # D41 REMOVAL LAW (owner prod observation 2026-12-10/11, commit 47a3ca2f2):
    # the ACTIVE health scanner is GONE. general_settings holds ONLY
    # master_key + store_model_in_db — the pair (background_health_checks,
    # health_check_interval) staying UNSET IS the off posture: the loop task
    # is never created (proxy_server.py:2130 gates it on
    # use_background_health_checks, read from general_settings at :7402,
    # false by default). WHY: each interval the loop fires one synthetic probe
    # at every deployment and on this fleet those probes CRASH the llama.cpp
    # engines behind llama-swap. What survives is REACTIVE-only:
    # router_settings.enable_health_check_routing + cooldown_time — a lane
    # leaves rotation when a REAL request fails (15 s hold), re-admitted by
    # the next real request; no probe ever runs. The re-enable recipe (both
    # keys back in general_settings, interval >= 600) lives in the shipped
    # values comment — an engine fix is a prerequisite, not an option.
    # D36's placement law STANDS as history and stays enforced on paper:
    # router_settings remains the boot-crash class (health_check_interval
    # there RAISES at :7532-7535; ROUTER_INIT_ARGS router_api.py:231-296),
    # so no re-home may reintroduce the pair into the Router block either.
    gs = cfg.get("general_settings") or {}
    if rs.get("enable_pre_call_checks") is not True:
        errs.append(f"enable_pre_call_checks is {rs.get('enable_pre_call_checks')!r}, want true (S14 — without it the chain is unenforced)")
    if "background_health_checks" in gs or "health_check_interval" in gs:
        present = sorted(k for k in ("background_health_checks", "health_check_interval") if k in gs)
        errs.append(f"D41 REGRESSION: the active health-scanner pair reappeared in general_settings "
                    f"({present}, values {[gs[k] for k in present]}) — the 300 s probes CRASHED the "
                    "llama.cpp engines (owner prod report); the keys stay UNSET until an engine fix "
                    "lands AND interval >= 600 (values.yaml recipe)")
    if "background_health_checks" in rs:
        errs.append("background_health_checks in router_settings — not a Router.__init__ arg (router_api.py:231-296): warn-and-ignore (D36 placement, still enforced)")
    if "health_check_interval" in rs:
        errs.append("health_check_interval in router_settings — named-INVALID key, the v1.113.0 boot path RAISES (proxy_server.py:7532-7535, the CrashLoop d53796408 fixed; D36 placement, still enforced)")
    if rs.get("enable_health_check_routing") is not True:
        errs.append("enable_health_check_routing is not true in router_settings — without REACTIVE routing even a failed lane keeps taking traffic (S19, D15, D41)")
    if "enable_health_check_routing" in gs:
        errs.append("enable_health_check_routing in general_settings — it IS a Router arg; it belongs in the Router "
                    "block; a general_settings seat double-seats it (:7409/:7439 also honour it) and the split seat "
                    "is the D36 class in embryo")
    if A.num(rs.get("cooldown_time"), -1) <= 0:
        errs.append(f"router_settings.cooldown_time absent/non-positive ({rs.get('cooldown_time')!r}) — post-D41 this is the "
                    "ONLY cooling mechanism: the reactive 15 s hold-out after a real failure")
    chain = A.normalize_fallbacks(rs)
    if "__shape__" in chain:
        return errs + [f"context_window_fallbacks shape: {chain['__shape__']}"]
    if not chain:
        return errs + ["context_window_fallbacks empty — the D15 ruling (card req 4) landed with the chain ON"]
    groups = set(A.group_names(cfg))
    passthrough = set(A.passthrough_entries(cfg))
    for src, targets in chain.items():
        rung = A.rung_of_group(cfg, src)
        if src not in groups:
            errs.append(f"chain source {src!r} is no model_name group")
        if rung is None:
            errs.append(f"chain source {src!r} declares no rung (pre-call checks cannot grade it, S14)")
        if src in passthrough:
            errs.append(f"passthrough group {src} sits in the chain — vision/audio shapes are not chat rungs (C02)")
        if rung == LADDER[-1]:
            errs.append(f"terminal rung {LADDER[-1]} group {src} must not fall back (overflow errors are the ruled shape)")
        if not targets:
            errs.append(f"chain source {src} has an empty target list")
        for t in targets:
            tr = A.rung_of_group(cfg, t)
            if t not in groups:
                errs.append(f"chain target {t!r} (of {src}) is no model_name group — exhausted chains error, silent miss (S14)")
            elif t in passthrough:
                errs.append(f"chain target {t} is a passthrough group")
            elif rung is not None and tr is not None:
                if tr <= rung:
                    errs.append(f"non-monotonic hop {src}({rung}) -> {t}({tr}) — down-rung or same-rung entries are forbidden (AC4)")
                elif rung in LADDER and LADDER.index(rung) + 1 < len(LADDER) and tr != LADDER[LADDER.index(rung) + 1]:
                    errs.append(f"chain hop {src}({rung}) -> {t}({tr}) skips a rung — the ladder is 262144->524288->1048576")
    # every chat group below the top rung must HAVE a chain entry (D15:
    # every 262k group falls to 524k, every 524k group falls to large-context)
    for name in groups:
        if name in passthrough:
            continue
        rung = A.rung_of_group(cfg, name)
        if rung in (LADDER[0], LADDER[1]) and name not in chain:
            errs.append(f"chat group {name} at rung {rung} has no context_window_fallbacks entry (D15 covers every group)")
    return errs


def check_router_rest(cfg) -> list[str]:
    """C02 router_settings rest: simple-shuffle; the retry budget completes
    the two-hop chain inside the 2 h client window (max_fallbacks >= 2 so the
    262k->524k->1M walk is not truncated; the rest of the budget arithmetic
    is the dev-documented choice, presence pinned here)."""
    rs = cfg.get("router_settings") or {}
    errs = []
    if rs.get("routing_strategy") != "simple-shuffle":
        errs.append(f"routing_strategy is {rs.get('routing_strategy')!r}, want simple-shuffle (C02)")
    if A.num(rs.get("max_fallbacks"), -1) < 2:
        errs.append(f"max_fallbacks {rs.get('max_fallbacks')!r} < 2 — the two-hop rung chain would be truncated")
    if A.num(rs.get("num_retries"), -1) < 1:
        errs.append(f"num_retries {rs.get('num_retries')!r} absent/non-positive (D15 chain budget documented in C02)")
    if A.num(rs.get("retry_after"), -1) <= 0:
        errs.append(f"retry_after {rs.get('retry_after')!r} absent/non-positive (D15 chain budget documented in C02)")
    if any(k in rs for k in ("redis_url", "cache_params")):
        errs.append("Redis wiring present — C02 ships none")
    return errs


def check_tokenizer_stance(cfg) -> list[str]:
    """D15 caveat / C02 task: no pinned custom_tokenizer in-run (the estimate
    path — local ids are not in the cost map, S29/S30); the measurement is a
    C07 live item. LITELLM_SALT_KEY belongs to the DB era (T2) — absent."""
    errs = []
    for path, key, value in A.walk_keys(cfg):
        if key == "custom_tokenizer":
            errs.append(f"custom_tokenizer pinned at {path} — explicitly NOT in-run (D15 tokenizer posture)")
        if key == "LITELLM_SALT_KEY":
            errs.append(f"salt material at {path} — DB-less stage 1 records the omission (C02)")
        if key == "master_key" and "SALT" in str(value):
            errs.append(f"master_key references salt material at {path} (C02 omission law)")
    if "LITELLM_SALT_KEY" in str(cfg.get("general_settings") or {}):
        errs.append("LITELLM_SALT_KEY referenced — salt matters only with DB-stored creds (C02)")
    return errs


def check_doctrine_comments() -> list[str]:
    """AC4 documentation arms, read from charts/litellm/values.yaml SOURCE
    (toYaml strips comments from the render, so this is the only site where
    they exist): the dated loud-502 revocation for the router path, the
    all-unhealthy safety net, and the terminal-rung overflow note."""
    errs = []
    try:
        text = (A.CHART_DIR / "values.yaml").read_text()
    except FileNotFoundError:
        return ["charts/litellm/values.yaml absent (C01/C02 not landed)"]
    comments = "\n".join(ln for ln in text.splitlines() if ln.lstrip().startswith("#"))
    if not (re_search(comments, r"revok") and re_search(comments, r"loud") and re_search(comments, r"2026-12-09")):
        errs.append("no dated revocation comment (loud-502 REVOKED for the router path, 2026-12-09, D15) in values.yaml")
    if not re_search(comments, r"unhealthy"):
        errs.append("no all-unhealthy safety-net comment (S19 bypass: requests then fail through — loud by exhaustion)")
    if not re_search(comments, r"1048576[^#]*terminal|terminal[^#]*1048576"):
        errs.append("no terminal-rung comment (1048576 is the top: overflow errors are the documented shape)")
    return errs


def re_search(text: str, pattern: str) -> bool:
    import re
    return re.search(pattern, text, re.I) is not None


# ---------------------------------------------------------------------------
# arms
# ---------------------------------------------------------------------------


def test_ac4_chain_shape():
    cfg = _cfg()
    errs = check_chain(cfg)
    assert not errs, f"AC4 / D15 chain failure: {errs}"


def test_ac4_falsifier_down_rung():
    """Planted down-rung entry (524k -> 262k) must redden the checker."""
    cfg = _cfg()
    planted = copy.deepcopy(cfg)
    rs = planted.setdefault("router_settings", {})
    existing = A.normalize_fallbacks(rs)
    assert existing and "__shape__" not in existing, "teeth impossible while the chain is absent/broken — the main arm is already red (C02)"
    src = next(s for s in existing if A.rung_of_group(cfg, s) == 524288)
    victim = next((g for g in A.group_names(planted)
                   if A.rung_of_group(planted, g) == 262144 and g not in A.passthrough_entries(planted)), None)
    assert victim, "no 262k chat group exists to plant against"
    # rebuild in list-of-single-key-maps shape; REPLACE the source's entry (a
    # duplicate source is itself a shape error the checker refuses, not the
    # monotonicity finding this tooth proves)
    rs["context_window_fallbacks"] = [{src: [victim]}] + [{k: v} for k, v in existing.items() if k != src]
    errs = check_chain(planted)
    assert any("non-monotonic" in e for e in errs), f"the planted down-rung entry escaped — vacuous chain checker: {errs}"


def test_ac4_falsifier_health_routing_off():
    cfg = _cfg()
    planted = copy.deepcopy(cfg)
    planted.setdefault("router_settings", {})["enable_health_check_routing"] = False
    assert any("enable_health_check_routing" in e for e in check_chain(planted)), "flags-off plant escaped — resting lanes would stall the chain unguarded"


def test_ac4_falsifier_scanner_pair_reappears():
    """D41 regression teeth (retargeted at AM-24 from the AM-20 direction-1
    plant — the D41 removal deleted the source keys that plant popped, so the
    copy-OUT shape was impossible; SYNTHETIC pair plants replace it, which is
    also strictly stronger: it grades the EXACT prod-crash posture).
    (a) the pair re-appearing in general_settings with the scanner ON must
    redden the D41 REGRESSION arm; (b) the pair planted into router_settings
    must still redden both D36 findings (the boot-crash class stays enforced
    even while the pair is absent)."""
    cfg = _cfg()
    planted = copy.deepcopy(cfg)
    gs = planted.setdefault("general_settings", {})
    assert "background_health_checks" not in gs and "health_check_interval" not in gs, \
        "main arm already violated — the D41 absence this plant regresses is ungraded"
    gs["background_health_checks"] = True
    gs["health_check_interval"] = 300
    errs = check_chain(planted)
    assert any("D41 REGRESSION" in e for e in errs), \
        f"the planted scanner-ON regression in general_settings escaped: {errs}"
    planted2 = copy.deepcopy(cfg)
    rs2 = planted2.setdefault("router_settings", {})
    rs2["background_health_checks"] = True
    rs2["health_check_interval"] = 300
    errs2 = check_chain(planted2)
    assert any("health_check_interval in router_settings" in e for e in errs2), \
        f"the planted router_settings interval (boot-crash class) escaped: {errs2}"
    assert any("background_health_checks in router_settings" in e for e in errs2), \
        f"the planted router_settings flag (warn-and-ignore) escaped: {errs2}"


def test_ac4_falsifier_routing_flag_misplaced():
    """D36 teeth, direction 2: enable_health_check_routing is a Router arg —
    its seat is the Router block. Planted into general_settings it is
    double-seated (the proxy's own read :7409/:7439-7440 also honours it
    there, MINOR-R6-2 dated correction — the earlier "Router never sees it"
    claim was wrong); the split seat is the D36 ambiguity class, so both the
    absence from router_settings and the misplacement must bite."""
    cfg = _cfg()
    planted = copy.deepcopy(cfg)
    gs = planted.setdefault("general_settings", {})
    rs = planted.setdefault("router_settings", {})
    gs["enable_health_check_routing"] = rs.pop("enable_health_check_routing")
    errs = check_chain(planted)
    assert any("enable_health_check_routing in general_settings" in e for e in errs), \
        f"the misplaced Router arg planted in general_settings escaped: {errs}"
    assert any("not true in router_settings" in e for e in errs), \
        f"the flag's absence from router_settings went unreported: {errs}"


def test_ac4_falsifier_terminal_chain():
    """Planted 1048576 -> 524288 chain: the terminal rung falls to nothing."""
    cfg = _cfg()
    planted = copy.deepcopy(cfg)
    rs = planted.setdefault("router_settings", {})
    existing = A.normalize_fallbacks(rs)
    assert existing and "__shape__" not in existing, "teeth impossible pre-C02 — main arm above is already red"
    top = next((g for g in A.group_names(planted) if A.rung_of_group(planted, g) == LADDER[-1]), None)
    assert top, "no terminal-rung group exists to plant against (C02)"
    mid = next(g for g in A.group_names(planted) if A.rung_of_group(planted, g) == 524288)
    rs["context_window_fallbacks"] = [{k: v} for k, v in existing.items()] + [{top: [mid]}]
    errs = check_chain(planted)
    assert any("terminal" in e or "non-monotonic" in e for e in errs), f"the terminal-chain plant escaped: {errs}"


def test_ac4_passthrough_absent_from_chain():
    """Post-D42a (a1ca26e5e): the passthrough surface is EMPTY — the law
    inverted from 'chain excludes passthrough' to 'passthrough STAYS absent'
    (the router is radiance-only; consumers hit llama-swap directly). The
    chain-touch guard is kept as the class guard and the teeth prove it: a
    re-introduced passthrough group referenced by the chain still reddens."""
    cfg = _cfg()
    chain = A.normalize_fallbacks(cfg.get("router_settings") or {})
    ptt = set(A.passthrough_entries(cfg))
    assert ptt == set(), (
        f"passthrough groups are back: {sorted(ptt)} — D42a (2026-12-11) retired the "
        "llama-swap passthrough; the router is radiance-only")
    assert "__shape__" not in chain, "chain shape broken (see test_ac4_chain_shape)"
    touched = {n for src, ts in chain.items() for n in (src, *ts)} & ptt
    assert not touched, f"passthrough groups inside the fallback chain: {sorted(touched)} (vision/audio are not chat rungs)"
    # Teeth: re-introduce whisper-large-v3 AND point the chain at it — the
    # grader must name the passthrough class (not just a generic miss).
    planted = copy.deepcopy(cfg)
    planted["model_list"].append({
        "model_name": "whisper-large-v3",
        "litellm_params": {"model": "custom_openai/whisper-large-v3", "api_base": A.PASSTHROUGH_BASE},
    })
    rs = planted.setdefault("router_settings", {})
    existing = A.normalize_fallbacks(rs)
    assert existing and "__shape__" not in existing, "chain absent — main arm already red, teeth ungradeable"
    src = next(iter(existing))
    rs["context_window_fallbacks"] = [{k: (["whisper-large-v3"] if k == src else v)} for k, v in existing.items()]
    errs = check_chain(planted)
    assert any("is a passthrough group" in e for e in errs), \
        f"teeth: the re-introduced passthrough in the chain escaped the class finding: {errs}"


def test_router_settings_rest():
    cfg = _cfg()
    errs = check_router_rest(cfg)
    assert not errs, f"C02 router_settings posture failure: {errs}"


# [2026-12-12 cf-255 C02, dated: the Swift PAIR is TERMINAL at the owner's 1M-on-
# both ruling — both lane rows sit at the 1048576 top rung, so NEITHER takes a
# context_window_fallbacks hop (the rung is terminal; overflow errors are the
# documented shape). This leg pins the absence: it fails if the rows are missing
# (designed-red naming C02's dev — the pair is unroutable) AND if a chain entry is
# ever added for either lane (the terminal law — check_chain's own "terminal rung
# must not fall back" arm is the generic backstop; this is the pair-specific pin).]
SWIFT_TERMINAL_LANES = ("lane-swift", "lane-swift-tp2")


def test_c02_swift_pair_is_terminal_no_fallback_hop():
    """cf-255 C02: both Swift lane rows exist at the 1048576 terminal rung and take
    NO context_window_fallbacks entry (the owner's 1M-on-both ruling makes them
    terminal, unlike the 262144 lane-q435-tp2 sibling which falls to
    lane-long-context). Designed-red until C02 lands the rows."""
    cfg = _cfg()
    groups = set(A.group_names(cfg))
    for name in SWIFT_TERMINAL_LANES:
        assert name in groups, (
            f"cf-255 C02: terminal Swift lane {name!r} is absent from the model_list — "
            "designed-red naming C02's dev (the pair is unroutable)")
        assert A.rung_of_group(cfg, name) == 1048576, (
            f"cf-255 C02: {name} rung is {A.rung_of_group(cfg, name)!r}, want the 1048576 "
            "terminal rung (the owner's 1M-on-both ruling)")
    chain = A.normalize_fallbacks(cfg.get("router_settings") or {})
    touched = {n for src, targets in chain.items() for n in (src, *targets)} & set(SWIFT_TERMINAL_LANES)
    assert not touched, (
        f"cf-255 C02: terminal Swift lane(s) {sorted(touched)} sit in context_window_fallbacks — "
        "the 1048576 rung is terminal, overflow errors are the documented shape, no hop is ruled")


def test_tokenizer_and_salt_stance():
    cfg = _cfg()
    errs = check_tokenizer_stance(cfg)
    assert not errs, f"D15 tokenizer posture / salt omission failure: {errs}"


def test_doctrine_comments_in_values_source():
    errs = check_doctrine_comments()
    assert not errs, f"AC4 documentation failure (comments live in the values SOURCE): {errs}"
