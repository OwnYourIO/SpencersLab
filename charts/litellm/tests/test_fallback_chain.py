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
        # [AD-437 C05 reconciliation (chunk retarget directive = law): route
        # rows render their BACKEND's rung (Fast 1048576 / Smart 524288) while
        # all 41 route chain entries persist — the old rung-VALUE laws'
        # terminal-rung-entry-free expectation and their monotonicity/skip
        # grades are SUPERSEDED for route sources; their rung is a render fact
        # of the tier retarget, not a window law of their own. The structural
        # laws (group exists, target exists, not passthrough) stay.]
        if rung == LADDER[-1] and not src.startswith("route:"):
            errs.append(f"terminal rung {LADDER[-1]} group {src} must not fall back (overflow errors are the ruled shape)")
        if not targets:
            errs.append(f"chain source {src} has an empty target list")
        for t in targets:
            tr = A.rung_of_group(cfg, t)
            if t not in groups:
                errs.append(f"chain target {t!r} (of {src}) is no model_name group — exhausted chains error, silent miss (S14)")
            elif t in passthrough:
                errs.append(f"chain target {t} is a passthrough group")
            elif rung is not None and tr is not None and not src.startswith("route:"):
                if tr <= rung:
                    errs.append(f"non-monotonic hop {src}({rung}) -> {t}({tr}) — down-rung or same-rung entries are forbidden (AC4)")
                elif rung in LADDER and LADDER.index(rung) + 1 < len(LADDER) and tr != LADDER[LADDER.index(rung) + 1]:
                    errs.append(f"chain hop {src}({rung}) -> {t}({tr}) skips a rung — the ladder is 262144->524288->1048576")
    # every chat group below the top rung must HAVE a chain entry (D15,
    # re-targeted by cf-205 C08/D-P34: every 262k group falls to the 524k lane,
    # every 524k group falls to the terminal 1M lane — the VALUES the C08 arm
    # grades, this law stays rung-shape only)
    for name in groups:
        if name in passthrough or name.startswith("route:"):
            # [AD-437 C05: route groups are exempt — the 41 retained entries
            # are the chunk's directive set, and the 36 Smart-route rows render
            # the backend 524288 rung WITHOUT an entry by that same directive;
            # the rung-value entry-required law does not grade route rows.]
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
    """Planted down-rung entry must redden the checker.
    [AD-437 C05, dated: retargeted to the rungs the fleet still renders — the
    262144 rung left with the dropped lanes, so the tooth plants the terminal
    lane (1048576) down to a 524288 lane: the down-rung class unchanged.]"""
    cfg = _cfg()
    planted = copy.deepcopy(cfg)
    rs = planted.setdefault("router_settings", {})
    existing = A.normalize_fallbacks(rs)
    assert existing and "__shape__" not in existing, "teeth impossible while the chain is absent/broken — the main arm is already red (C02)"
    src = next(s for s in existing if A.rung_of_group(cfg, s) == 524288 and not s.startswith("route:"))
    victim = next((g for g in A.group_names(planted)
                   if A.rung_of_group(planted, g) == 1048576
                   and not g.startswith("route:") and g not in A.passthrough_entries(planted)), None)
    assert victim, "no terminal lane group exists to plant against"
    # rebuild in list-of-single-key-maps shape; REPLACE the source's entry (a
    # duplicate source is itself a shape error the checker refuses, not the
    # monotonicity finding this tooth proves)
    rs["context_window_fallbacks"] = [{victim: [src]}] + [{k: v} for k, v in existing.items()]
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
    # [AD-437 C05: the plant target must be a non-route terminal LANE — a
    # Fast route row also renders 1048576, and route sources are exempt from
    # the rung-VALUE laws by the chunk directive, so planting on one would
    # prove nothing.]
    top = next((g for g in A.group_names(planted)
                if A.rung_of_group(planted, g) == LADDER[-1] and not g.startswith("route:")), None)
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
    # AD-388 C04 carve-out (owner ruling 2026-12-19, dated): the ONE embedding
    # row rides the passthrough api_base by identity — carved out, never a
    # class loosening; AD-403 C02 (Q5, dated) adds the ONE whisper row the
    # same way; any other passthrough group still reddens.
    ptt = {k for k, v in A.passthrough_entries(cfg).items()
           if not (A.is_c04_embedding(v) or A.is_ad403_whisper(v))}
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
# Resolved ENGINE-KEYED through the LANE_RENAME SNAPSHOT: cf-205 C13 (D-P38/D-P39)
# renames the pair into the three-slot grammar, its wire ids never move.
SWIFT_TERMINAL_ENGINES = ("swift-qwen4-35b-radiance-tp1", "swift-qwen4-35b-radiance-tp2")
SWIFT_TERMINAL_LANES = tuple(A.lane_name(eng) for eng in SWIFT_TERMINAL_ENGINES)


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
            "designed-red naming the cf-205 C13 rename (the pair is unroutable)")
        assert A.rung_of_group(cfg, name) == 1048576, (
            f"cf-255 C02: {name} rung is {A.rung_of_group(cfg, name)!r}, want the 1048576 "
            "terminal rung (the owner's 1M-on-both ruling)")
    chain = A.normalize_fallbacks(cfg.get("router_settings") or {})
    # [AD-437 C05, dated: the re-derived terminal (lane:swift-tp1-1m) is the
    # chain's TARGET by design — the law grades that the terminal Swift lanes
    # take no hop (appear as a SOURCE); being the sole target IS the terminal's
    # ruled role, not a violation.]
    touched = {src for src in chain if src in set(SWIFT_TERMINAL_LANES)}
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


# --- C08: the D15 chain re-target (owner rulings D-P34/D-P35, chunks/C08.md) -----------
#
# The chain leaves the retired route:large-context terminal behind: every 262k
# provider hops to the renamed 524k lane, every 524k provider hops to the
# renamed terminal 1M lane, and the 1M rungs stay entry-free. The hop/terminal
# LITERALS derive from the lib LANE_NAMES SNAPSHOT — never recalled (the C07-era
# derivation law). The route ROWS keep their chain sources this chunk (route
# retires are C09); only the TARGET side and the renamed lane sources move.


def check_chain_retarget(cfg) -> list[str]:
    errs: list[str] = []
    rs = cfg.get("router_settings") or {}
    chain = A.normalize_fallbacks(rs)
    if "__shape__" in chain:
        return [f"context_window_fallbacks shape: {chain['__shape__']}"]
    # [AD-437 C05, dated: the terminal is DERIVED from the render — the chain's
    # single distinct target (the C05 re-derivation put it on lane:swift-tp1-1m;
    # the old-era engine literals resolve through the cf-205 snapshot to
    # RETIRED spellings and never recall again). Route rows are EXEMPT from the
    # rung-VALUE walk by the chunk retarget directive: they render their
    # BACKEND's rung (Fast 1048576 / Smart 524288) and the 41 retained entries
    # are the directive set — the old rung-VALUE law's terminal-entry-free and
    # entry-required expectations are superseded for this structure.]
    targets = {t for ts in chain.values() for t in ts}
    terminal = next(iter(sorted(targets))) if targets else None
    banned = set(A.LANE_NAME_HISTORY) | {"route:large-context"}
    passthrough = set(A.passthrough_entries(cfg))
    for src, tgts in sorted(chain.items()):
        for t in tgts:
            if t in banned:
                errs.append(f"chain target {t!r} of {src} is a retired reference — C08 retargets every hop "
                            "onto the renamed lane rows (no target may name an old lane-* row or route:large-context)")
    for e in A.model_list(cfg):
        name = str(e.get("model_name"))
        if name in passthrough or name.startswith("route:"):
            continue
        rung = A.rung_of_group(cfg, name)
        if rung is None:
            continue
        want = [terminal] if rung == LADDER[1] else None
        got = chain.get(name)
        if want is None:
            if got is not None:
                errs.append(f"terminal-rung group {name} carries chain entry {got!r} — the top rung errors, it does not hop")
        elif got != want:
            errs.append(f"chain {name}({rung}) is {got!r}, want {want} — the C05 re-derived terminal "
                        "(every below-top lane row falls to it; no retired spelling)")
    return errs


def _retargeted_chain_cfg(cfg: dict) -> dict:
    """[AD-437 C05: the simulation rebuilds the RECONCILED shape — below-top
    LANE rows carry the derived terminal target; route rows are exempt (the
    chunk directive's retained set IS the render). The old-era lane-rename
    simulation (snapshot renames + 262k hop literal) retired with the rungs
    it renamed between.]"""
    good = copy.deepcopy(cfg)
    chain = A.normalize_fallbacks(good["router_settings"])
    targets = {t for ts in chain.values() for t in ts}
    terminal = next(iter(sorted(targets)))
    rungs = {str(e.get("model_name")): (e.get("model_info") or {}).get("max_input_tokens")
             for e in A.model_list(good)}
    ptt = set(A.passthrough_entries(good))
    new_chain = []
    for src, rung in sorted(rungs.items()):
        if src in ptt or src.startswith("route:") or rung != LADDER[1]:
            continue
        new_chain.append({src: [terminal]})
    good.setdefault("router_settings", {})["context_window_fallbacks"] = new_chain
    return good


def test_c08_d15_chain_retarget():
    """DESIGNED-RED until C08 lands the chain rewrite (chunks/C08.md AC1, owner
    rulings D-P34/D-P35, targets re-spelled by D-P38..D-P43): the whole target side
    reads the 524k hop / the 1M terminal by rung, no target anywhere names a retired
    spelling (`lane-long-context`, `lane-q435`, the C12 pipes) or
    `route:large-context` (the row itself survives to C09 — only chain
    references to it die here), and the renamed lane sources carry their entries."""
    cfg = _cfg()
    errs = check_chain_retarget(cfg)
    good = _retargeted_chain_cfg(cfg)
    assert not check_chain_retarget(good), \
        f"the retargeted chain cannot satisfy the pin — the checker is broken: {check_chain_retarget(good)}"
    # [AD-437 C05, dated: the teeth literals DERIVE the terminal from the
    # render (the old-era engine names resolve through the cf-205 snapshot to
    # retired spellings). The 262k-source tooth retired with the rung — no
    # 262144 lane survives the C01 drops; its banned-reference class is
    # re-planted on a 524k lane source instead. The q435-TP2/D-P39 tooth
    # retired with the lane itself (no surviving referent).]
    _chain0 = A.normalize_fallbacks(good["router_settings"])
    _terminal = next(iter(sorted({t for ts in _chain0.values() for t in ts})))
    # Falsifier (chunks/C08.md Tests): a stale route:large-context target in a
    # copy must redden the same checker.
    stale = copy.deepcopy(good)
    rs = stale["router_settings"]
    chain = A.normalize_fallbacks(rs)
    src524 = next(s for s, ts in chain.items() if ts == [_terminal])
    rs["context_window_fallbacks"] = [{k: (["route:large-context"] if k == src524 else v)}
                                      for k, v in chain.items()]
    caught = check_chain_retarget(stale)
    assert any("route:large-context" in e for e in caught), \
        f"teeth: the planted stale route:large-context target escaped: {caught}"
    # Teeth: an unrenamed lane-q435 reference planted as a target must redden.
    stale2 = copy.deepcopy(good)
    rs2 = stale2["router_settings"]
    chain2 = A.normalize_fallbacks(rs2)
    src524_2 = next(s for s, ts in chain2.items() if ts == [_terminal])
    rs2["context_window_fallbacks"] = [{k: (["lane-q435"] if k == src524_2 else v)}
                                       for k, v in chain2.items()]
    assert any("lane-q435" in e for e in check_chain_retarget(stale2)), \
        "teeth: the planted unrenamed lane-q435 target escaped the banned-reference leg"
    assert not errs, (f"D15 chain-retarget failure — designed-red until the era's chain bytes land "
                      f"(the C05 reconciled rung law: chunks/C05.md retarget directive): {errs}")


# --- C09: the route-grammar chain census (owner ruling D-P34, chunks/C09.md Tests) -------
#
# The C08 rung-VALUE arm above walks the RENDER and auto-follows the new rows;
# this arm adds the GRAMMAR-side expectation: the set of below-terminal-rung route
# sources DERIVED from the lib's V3 law (A.route_lane_v3 → the leg, the leg's rung —
# 40 rows at C13: six flash-family bases + ten hards + twenty-four tier cells) must
# each carry exactly one chain entry, the 30 rows on the terminal rung must carry
# none, no retired key may source the chain, and the expected ENTRY TOTAL derives
# from that arithmetic + the rendered lane rungs — never a recalled number
# (chunks/C09.md Tests: "count literals derived, not recalled"). Cf-205 C13 moves
# which BACKEND each family rides and no entry: both legs keep their family's rung
# (D-P43), so this census is retarget-invariant and holds green across the wave.


def check_chain_grammar_census(cfg) -> list[str]:
    errs: list[str] = []
    rs = cfg.get("router_settings") or {}
    chain = A.normalize_fallbacks(rs)
    if "__shape__" in chain:
        return [f"context_window_fallbacks shape: {chain['__shape__']}"]
    sep = A.route_sep(cfg) or ":"
    # [AD-437 rung-fix, dated (DECISIONS 2026-12-21 planner consult, rung-6): the
    # rung-VALUE doctrine governs route rows — the tier swap moved the long-context
    # pack to the 1048576 Fast leg and the q435 pack to the 524288 Smart leg, so
    # the BELOW-top (Smart) rows step up to the terminal and owe an entry, and the
    # top-rung (Fast) rows are terminal and entry-free. Both sides DERIVED from the
    # render — never recalled. The lane law is unchanged (below-top lane sources).]
    route_rows = {str(e.get("model_name")): (e.get("model_info") or {}).get("max_input_tokens")
                  for e in A.model_list(cfg) if str(e.get("model_name")).startswith(f"route{sep}")}
    if not route_rows:
        return errs + ["no route rows in the render — the census has no surface"]
    top_rung = max(v for v in route_rows.values() if v is not None)
    smart_routes = {n for n, v in route_rows.items() if v is not None and v < top_rung}
    route_entries = {k for k in chain if k.startswith(f"route{sep}")}
    extra = sorted(route_entries - smart_routes)
    if extra:
        errs.append(f"route chain entries off the Smart-leg render: {extra} — the rung-VALUE law gives "
                    f"entries to the below-top ({top_rung}) rows only; a top-rung (Fast) row carrying an "
                    "entry is the AC4 error class, not drift to fix silently")
    missing = sorted(smart_routes - route_entries)
    if missing:
        errs.append(f"Smart-leg route rows with no chain entry: {missing} — every below-top row steps "
                    "up to the terminal (rung-VALUE doctrine)")
    stale = sorted(k for k in chain if k.split(":", 1)[-1] in set(A.ROUTE_RETIRED_CF205_V3))
    if stale:
        errs.append(f"chain sources naming C09-retired rows: {stale} — the 16 rows leave the map too "
                    "(chunks/C09.md AC2; designed-red naming C09 until the deletions land)")
    # Expected total: the derived Smart-leg count + every LANE row below the top
    # rung (lane rungs read from the render — the lane census is C08's job).
    lane_sources = sorted(str(e.get("model_name")) for e in A.model_list(cfg)
                          if A.is_lane_name(e.get("model_name", ""))
                          and A.rung_of_group(cfg, str(e.get("model_name"))) in LADDER[:2])
    want_total = len(smart_routes) + len(lane_sources)
    if len(chain) != want_total:
        errs.append(f"chain carries {len(chain)} entries, want {want_total} "
                    f"(= {len(smart_routes)} Smart-leg route rows + {len(lane_sources)} lane sources "
                    f"{lane_sources}) — count derived from the rendered Smart-leg set and the lane "
                    "rungs, never recalled")
    return errs


def test_c09_chain_grammar_census():
    """DESIGNED-RED until C09 lands the grammar rows + their 21 chain entries
    (chunks/C09.md AC2): the source set == the grammar's long-context cells ∪
    the below-terminal lane rows, zero q435 entries, zero retired sources, and
    the entry count DERIVED (36 -> 48 across C09). Falsifiers, per the chunk's
    Tests line: a stale `route:large-context` source and a dropped new-row
    entry must both redden the same checker."""
    cfg = _cfg()
    errs = check_chain_grammar_census(cfg)
    # Teeth on the SIMULATED end state (a copy rebuilt to the grammar shape):
    # prove satisfiability, then break it two ways.
    sim = copy.deepcopy(cfg)
    rs = sim.setdefault("router_settings", {})
    sep = A.route_sep(sim) or ":"
    # [AD-437 rung-fix: the simulated end state IS the rung-VALUE correlation —
    # Smart-leg route rows (below-top rung) + below-top lane rows, both derived
    # from the render, never from the retired Fast-entry shape.]
    route_rows = {str(e.get("model_name")): (e.get("model_info") or {}).get("max_input_tokens")
                  for e in A.model_list(sim) if str(e.get("model_name")).startswith(f"route{sep}")}
    top_rung = max(v for v in route_rows.values() if v is not None)
    want_sources = {n for n, v in route_rows.items() if v is not None and v < top_rung}
    want_sources |= {str(e.get("model_name")) for e in A.model_list(sim)
                     if A.is_lane_name(e.get("model_name", ""))
                     and A.rung_of_group(sim, str(e.get("model_name"))) in LADDER[:2]}
    rs["context_window_fallbacks"] = [
        {src: ["route-placeholder-target"]} for src in sorted(want_sources)]
    # the target side is the C08 arm's law; here only the SOURCE census grades,
    # so neutral placeholder targets cannot perturb it — but the C08 banned leg
    # would refuse them, which is the point of the placeholder.
    census = check_chain_grammar_census(sim)
    assert not census, f"the grammar census cannot be satisfied by the end-state shape: {census}"
    stale = copy.deepcopy(sim)
    chain = A.normalize_fallbacks(stale["router_settings"])
    stale["router_settings"]["context_window_fallbacks"] = [{k: v} for k, v in chain.items()] + \
        [{"route:large-context": ["lane:swift-tp1-1m"]}]
    caught = check_chain_grammar_census(stale)
    assert any("route:large-context" in e for e in caught), \
        f"teeth: a stale route:large-context chain source escaped: {caught}"
    dropped = copy.deepcopy(sim)
    ch = A.normalize_fallbacks(dropped["router_settings"])
    victim = f"route{sep}coord"
    assert victim in ch, "teeth harness: the Smart coord base is not in the simulated census"
    dropped["router_settings"]["context_window_fallbacks"] = [
        {k: v} for k, v in ch.items() if k != victim]
    caught2 = check_chain_grammar_census(dropped)
    assert any(victim in e for e in caught2), \
        f"teeth: dropping the Smart coord base's chain entry escaped: {caught2}"
    terminal = copy.deepcopy(sim)
    ch2 = A.normalize_fallbacks(terminal["router_settings"])
    terminal["router_settings"]["context_window_fallbacks"] = [{k: v} for k, v in ch2.items()] + \
        [{"route:plan": ["lane:swift-tp1-1m"]}]
    caught3 = check_chain_grammar_census(terminal)
    assert any("route:plan" in e for e in caught3), \
        f"teeth: a chain entry planted on a Fast (top-rung) grammar row escaped: {caught3}"
    assert not errs, (f"C09 chain-grammar census failure — designed-red until the C09 chain entries "
                      f"land (chunks/C09.md AC2, D-P34): {errs}")


# --- cf-259 C03: the review-chunk chain consequence (D19 / rung-VALUE law) -----
#
# The -hard cell rides the 524288 rung, so the rung-VALUE law stamps exactly one
# chain entry for it (47 -> 48) while the six q435 cells at 1048576 stay
# entry-free. This is the existing rule followed, not a policy change — the arm
# grades the consequence so nobody has to be surprised by it (chunks/C03.md
# Tests d7). Designed red until the C03 dev lands the wave.

def check_cf259_chain_isolation(cfg) -> list[str]:
    errs: list[str] = []
    rs = cfg.get("router_settings") or {}
    chain = A.normalize_fallbacks(rs)
    if "__shape__" in chain:
        return [f"context_window_fallbacks shape: {chain['__shape__']}"]
    sep = A.route_sep(cfg) or ":"
    # [AD-437 rung-fix, dated (DECISIONS 2026-12-21 planner consult, rung-6): the
    # terminal DERIVES from the render (the chain's single distinct target —
    # lane:swift-tp1-1m). The rung-VALUE doctrine governs: the tier swap moved the
    # long-context pack to the 1048576 Fast leg and the q435 pack to the 524288
    # Smart leg, so the BELOW-top (Smart) route rows step up and owe an entry and
    # the top-rung (Fast) rows are entry-free — the review-chunk -hard cell (a
    # -hard variant rides the long-context pack) is now Fast/entry-free, and the
    # q435 base cells are the Smart step-ups. The census below carries that
    # correlation, derived from the render.]
    targets = {t for ts in chain.values() for t in ts}
    terminal_lane = next(iter(sorted(targets))) if targets else None
    if terminal_lane and not any(terminal_lane == str(e.get("model_name")) for e in A.model_list(cfg)):
        errs.append(f"chain target {terminal_lane!r} names no model_name row — the terminal derivation broke")
    # No hosted target anywhere in the map.
    for src, tgts in chain.items():
        for t in tgts:
            if "openrouter" in str(t).lower() or "hosted" in str(t).lower():
                errs.append(f"chain target {t} of {src} names a hosted model — a hosted terminal "
                            "silently spends money on local overflow")
    # The source census stays derived: the Smart-leg (below-top) route rows ∪ the
    # below-top lane rows, nothing else (rung-VALUE: Fast rows are entry-free).
    route_rows = {str(e.get("model_name")): (e.get("model_info") or {}).get("max_input_tokens")
                  for e in A.model_list(cfg) if str(e.get("model_name")).startswith(f"route{sep}")}
    if route_rows:
        top_rung = max(v for v in route_rows.values() if v is not None)
        smart_routes = {n for n, v in route_rows.items() if v is not None and v < top_rung}
        want_sources = set(smart_routes)
        dropped_smart = sorted(smart_routes - set(chain))
        if dropped_smart:
            errs.append(f"Smart-leg route rows with no chain entry: {dropped_smart} — every below-top "
                        "row steps up to the terminal (rung-VALUE doctrine); a dropped cell reddens here")
    else:
        want_sources = set()
    want_sources |= {str(e.get("model_name")) for e in A.model_list(cfg)
                     if A.is_lane_name(e.get("model_name", ""))
                     and (A.rung_of_group(cfg, str(e.get("model_name"))) or 0) < max(
                         (v for v in route_rows.values() if v is not None), default=0)}
    bogus = sorted(set(chain) - want_sources)
    if bogus:
        errs.append(f"chain sources outside the derived census: {bogus} — designed-red naming the era "
                    "that owes the rows, never drift")
    return errs


def test_cf259_d7_review_chunk_chain_isolation():
    """d7 [AC8]: chain isolation for the 11th base — exactly one new 524288-rung
    source, no 1048576-rung source, zero hosted targets, and the -hard cell's
    rung matches its chain presence. Controls: the bogus-source plant (pre-dev
    era) and the dropped/-hard-entry plant (post-dev era) each redden."""
    cfg = _cfg()
    errs: list[str] = []
    if "review-chunk" not in A.ROUTE_ROLES_CF205_V3:
        errs.append("route:review-chunk is not in ROUTE_ROLES_CF205_V3 — the C03 dev has not landed "
                    "the 11th base, so its chain consequence cannot be graded (chunks/C03.md AC8, "
                    "designed red)")
    errs += check_cf259_chain_isolation(cfg)
    sep = A.route_sep(cfg) or ":"
    has_rc = "review-chunk" in A.ROUTE_ROLES_CF205_V3
    sim = copy.deepcopy(cfg)
    chain = A.normalize_fallbacks(sim["router_settings"])
    if not has_rc:
        # Pre-dev teeth: a planted review-chunk-hard entry is BOGUS until the
        # tuple carries the base.
        planted = copy.deepcopy(sim)
        planted["router_settings"]["context_window_fallbacks"] = \
            [{k: v} for k, v in chain.items()] + \
            [{f"route{sep}review-chunk-hard": ["lane:swift-tp1-1m"]}]
        assert any("review-chunk-hard" in e for e in check_cf259_chain_isolation(planted)), \
            "teeth: a bogus review-chunk-hard chain source escaped the derived-census leg"
    else:
        # Post-dev teeth: a Smart review-chunk cell's entry is owed — dropping the
        # base (q435 pack, below-top rung) must redden the rung-match leg. The
        # -hard cell is Fast/entry-free post-tier-swap, so it is NOT the victim.
        dropped = copy.deepcopy(sim)
        dropped["router_settings"]["context_window_fallbacks"] = \
            [{k: v} for k, v in chain.items() if k != f"route{sep}review-chunk"]
        assert any("review-chunk" in e for e in check_cf259_chain_isolation(dropped)), \
            "teeth: dropping the Smart review-chunk base's chain entry escaped the rung-match leg"
    # Always-on teeth: a terminal-rung source and a hosted target must redden.
    terminal_src = next((str(e.get("model_name")) for e in A.model_list(sim)
                         if A.is_lane_name(str(e.get("model_name", "")))
                         and A.rung_of_group(sim, str(e.get("model_name")))
                         == max(A.leg_parts(leg)[3] for leg in A.ROUTE_LEGS_CF205_C13)), None)
    assert terminal_src, "teeth harness: no terminal-rung lane row to plant on"
    term_plant = copy.deepcopy(sim)
    term_plant["router_settings"]["context_window_fallbacks"] = \
        [{k: v} for k, v in chain.items()] + [{terminal_src: ["route-placeholder-target"]}]
    assert any(terminal_src in e for e in check_cf259_chain_isolation(term_plant)), \
        "teeth: a terminal-rung chain source escaped"
    hosted_plant = copy.deepcopy(sim)
    first_src = next(iter(chain))
    hosted_plant["router_settings"]["context_window_fallbacks"] = \
        [{k: (["openrouter/qwen/qwen4-max"] if k == first_src else v)} for k, v in chain.items()]
    assert any("hosted" in e for e in check_cf259_chain_isolation(hosted_plant)), \
        "teeth: a hosted chain target escaped"
    assert not errs, (f"cf-259 d7 chain-isolation failure — designed-red until the C03 dev lands the "
                      f"review-chunk rows + their one chain entry (chunks/C03.md AC8): {errs}")
