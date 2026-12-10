# C02 config-behaviour contract, part 1 — alias surface (chunks/C02.md
# AC1/AC3/AC5/AC6/AC7). Route aliases, lane deployments, passthrough group,
# per-role thinking budgets, class rungs, the metrics posture.
#
# Name-derivation law (OQ-8): the `route:` colon spelling is probe-gated and
# the hyphen fallback must not need test edits, so every alias name set here
# derives from the RENDERED config surface (airouter_testlib.route_sep), and
# cross-fleet facts (rungs, class priorities, vision rows, lane wire ids) are
# READ from the live catalog — never recalled from prose (AC7's own rule).
#
# Live re-probes backing this suite are recorded in airouter_testlib.py's
# header (Prometheus zero-series baseline, lane replicas, Loki selector,
# Grafana sync state; re-probed by agent-test 2026-12-09, re-run at C07).

from __future__ import annotations

import copy
import re

import pytest

import airouter_testlib as A

_ok, _reason = A.helm_available()
pytestmark = pytest.mark.skipif(not _ok, reason=_reason)

LANE_TIMEOUT = 7200  # D10 — the fleet's 2 h client budget, never below it


def _cfg():
    A.require_chart("C02")
    ready, why = A.deps_ready()
    if not ready:
        pytest.skip(why)
    return A.rendered_config()


# ---------------------------------------------------------------------------
# pure checkers — each also runs against an in-memory fabrication so a
# softened-to-never-fire checker cannot pass (test_peer_uniqueness F16 law)
# ---------------------------------------------------------------------------


def check_alias_groups(cfg) -> list[str]:
    errs = []
    aliases = A.route_alias_entries(cfg)
    if not aliases:
        return ["no route alias groups in model_list (OQ-8 spelling aside, the alias surface is C02's core)"]
    missing = [s for s in A.ROUTE_SUFFIXES if s not in aliases]
    if missing:
        errs.append(f"route alias suffixes missing: {missing}")
    extra = [s for s in aliases if s not in A.ROUTE_SUFFIXES]
    if extra:
        errs.append(f"unexpected route alias suffixes: {extra}")
    return errs


def check_lane_groups(cfg, lane_hosts, rungs) -> list[str]:
    """Lane deployments: one per gpu-radiance* release (hosts derived from the
    gpu charts: keys, the appName law), engine ids = the catalog wire ids,
    per-deployment timeouts >= 7200 (D10)."""
    errs = []
    lanes = A.lane_entries(cfg)
    if len(lanes) < 8:
        errs.append(f"only {len(lanes)} lane deployments (>=8 expected, one per gpu-radiance* release)")
    hosts = {(e.get("litellm_params") or {}).get("api_base") for e in lanes.values()}
    missing_hosts = lane_hosts - hosts
    if missing_hosts:
        errs.append(f"lane hosts absent: {sorted(missing_hosts)} (read them from services/gpu/prod/values.yaml — drift re-routes silently)")
    ids = {A.engine_id(e) for e in lanes.values()}
    missing_ids = set(rungs) - ids
    if missing_ids:
        errs.append(f"catalog wire ids with no lane deployment: {sorted(missing_ids)}")
    for name, e in lanes.items():
        p = e.get("litellm_params") or {}
        if A.num(p.get("timeout")) < LANE_TIMEOUT or A.num(p.get("stream_timeout")) < LANE_TIMEOUT:
            errs.append(f"lane {name} timeouts {p.get('timeout')}/{p.get('stream_timeout')} below {LANE_TIMEOUT} (D10)")
        if str(p.get("model", "")).startswith("openai/"):
            errs.append(f"lane {name} uses deprecated openai/ prefix, want hosted_vllm/ (S26)")
    return errs


def check_rungs(cfg, rungs) -> list[str]:
    """AC3: every chat lane/alias declares model_info.max_input_tokens equal
    to its lane's rung; the rung source is the live catalog (limit.context)."""
    errs = []
    for e in A.model_list(cfg):
        base = str((e.get("litellm_params") or {}).get("api_base", ""))
        name = str(e.get("model_name"))
        if not A.LANE_HOST_RE.match(base):
            continue  # passthrough groups sit outside the chat rungs (C02)
        want = rungs.get(A.engine_id(e))
        got = (e.get("model_info") or {}).get("max_input_tokens")
        if want is None:
            errs.append(f"{name}: engine {A.engine_id(e)} not in the catalog trio table — rung source missing")
        elif got != want:
            errs.append(f"{name}: max_input_tokens {got} != catalog rung {want} for lane host {base}")
    return errs


def check_reasoning_placement(cfg) -> list[str]:
    """AC5: reasoning_effort lives in litellm_params only;
    model_info.default_reasoning_effort is the open-bug shape (RESEARCH
    contradiction 4 / S33) and must appear NOWHERE."""
    errs = []
    for path, key, _ in A.walk_keys(cfg):
        if key == "default_reasoning_effort":
            errs.append(f"forbidden default_reasoning_effort at {path} (open bug #53819, S33)")
        if key == "reasoning_effort" and ".litellm_params" not in path:
            errs.append(f"reasoning_effort outside litellm_params at {path} (never injected there, S32/S33)")
    return errs


def check_metrics(cfg) -> list[str]:
    """AC6 + D11: prometheus callback, open /metrics for the D-8 scrape,
    allow-list keeps the six routing labels and drops the cardinality pair.
    Counter names arrive with _total appended (S46) — the config lists base
    names, the whitelist test is panel-side (C06)."""
    ls = cfg.get("litellm_settings") or {}
    errs = []
    if "prometheus" not in (ls.get("callbacks") or []):
        errs.append(f"callbacks lack prometheus: {ls.get('callbacks')}")
    if ls.get("require_auth_for_metrics_endpoint") is not False:
        errs.append("require_auth_for_metrics_endpoint is not false (D-8 annotation scrape carries no Bearer, D11)")
    if ls.get("json_logs") is not True:
        errs.append(f"json_logs is {ls.get('json_logs')!r}, want true (D11 Loki path)")
    if ls.get("request_correlation_in_logs") is not True:
        errs.append(f"request_correlation_in_logs is {ls.get('request_correlation_in_logs')!r}, want true (S12 trace_id join)")
    if ls.get("store_model_in_db") is not False:
        errs.append(f"store_model_in_db is {ls.get('store_model_in_db')!r}, want false (D2 DB-less stage 1)")
    if ls.get("drop_params") is not True:
        errs.append(f"drop_params is {ls.get('drop_params')!r}, want true (S30 unknown-param trap on local ids)")
    pmc = ls.get("prometheus_metrics_config")
    if not isinstance(pmc, list) or not pmc:
        errs.append(f"prometheus_metrics_config missing/empty (cardinality guard, D11): {pmc!r}")
        return errs
    kept, banned = [], []
    for grp in pmc:
        labels = grp.get("include_labels") or []
        if "client_ip" in labels or "user_agent" in labels:
            banned.append(str(grp.get("metrics")))
        kept += labels
    if banned:
        errs.append(f"allow-list groups carrying client_ip/user_agent: {banned} (D11 cardinality guard)")
    need = {"model_group", "requested_model", "model_id", "api_base", "status_code", "exception_class"}
    lost = need - set(kept)
    if lost:
        errs.append(f"allow-list drops routing labels {sorted(lost)} — requirement 3 (alias->deployment) dies without them")
    return errs


def check_class_rungs(cfg, urgent_want, low_want) -> list[str]:
    """AC7: class aliases carry extra_body.priority at the lane's own catalog
    trio rungs (higher-wins radiance scale, injected engine-side per D4).
    0 is a real rung — compare presence + value, never truthiness."""
    errs = []
    aliases = A.route_alias_entries(cfg)
    for suffix, want in (("urgent", urgent_want), ("low", low_want)):
        e = aliases.get(suffix)
        if e is None:
            errs.append(f"class alias route:{suffix} missing (suffix set is separator-derived)")
            continue
        eb = (e.get("litellm_params") or {}).get("extra_body")
        if not isinstance(eb, dict) or "priority" not in eb:
            errs.append(f"class alias route:{suffix} has no extra_body.priority: {eb!r}")
        elif eb["priority"] != want:
            errs.append(f"route:{suffix} extra_body.priority {eb['priority']} != catalog trio rung {want} (D4/AC7)")
    return errs


def check_timeouts_global(cfg) -> list[str]:
    """D10 end-to-end: the router and client-facing timeout also sit at >=
    7200 (the 6000 default is below the fleet budget, S17); any passthrough
    entry that sets an explicit timeout may never drop below it."""
    errs = []
    ls_cfg = cfg.get("litellm_settings") or {}
    rs = cfg.get("router_settings") or {}
    if A.num(rs.get("timeout")) < LANE_TIMEOUT:
        errs.append(f"router_settings.timeout {rs.get('timeout')} < {LANE_TIMEOUT}")
    if A.num(rs.get("stream_timeout")) < LANE_TIMEOUT:
        errs.append(f"router_settings.stream_timeout {rs.get('stream_timeout')} < {LANE_TIMEOUT}")
    if A.num(ls_cfg.get("request_timeout")) < LANE_TIMEOUT:
        errs.append(f"litellm_settings.request_timeout {ls_cfg.get('request_timeout')} < {LANE_TIMEOUT}")
    for name, e in A.passthrough_entries(cfg).items():
        p = e.get("litellm_params") or {}
        for k in ("timeout", "stream_timeout"):
            if k in p and A.num(p[k]) < LANE_TIMEOUT:
                errs.append(f"passthrough {name} {k}={p[k]} below {LANE_TIMEOUT} (explicit per-deployment caps win, S18)")
    return errs


def check_passthrough(cfg, vision_ids) -> list[str]:
    """D7/C02: passthrough names exactly today's bare ids over the llama-swap
    upstream with the custom_openai/ prefix; the vision colon rows are derived
    from the catalog, the seven named rows from the chunk text."""
    errs = []
    ptt = A.passthrough_entries(cfg)
    want = set(A.PASSTHROUGH_NAMED) | set(vision_ids)
    missing = sorted(want - set(ptt))
    if missing:
        errs.append(f"passthrough rows missing: {missing[:12]}{'…' if len(missing) > 12 else ''}")
    for name, e in ptt.items():
        if not str((e.get("litellm_params") or {}).get("model", "")).startswith("custom_openai/"):
            errs.append(f"passthrough {name} lacks the custom_openai/ prefix (C02)")
    return errs


def check_compat_aliases(cfg, wire_ids) -> list[str]:
    """D7 parity: the eight raw lane wire ids stay client-reachable (lane
    group or model_group_alias), aliases are pure param-less renames, nothing
    hidden, and no wildcard swallows names (C02 forbids `openai/*` shapes)."""
    errs = []
    exposed = set(A.exposed_surface(cfg))
    missing = sorted(set(wire_ids) - exposed)
    if missing:
        errs.append(f"catalog wire ids unreachable through the surface: {missing}")
    groups = set(A.group_names(cfg))
    for key, val in A.alias_map(cfg).items():
        target = val.get("model") if isinstance(val, dict) else val
        if isinstance(val, dict) and val.get("hidden"):
            errs.append(f"alias {key} is hidden — compat rows are listed, not hidden (C02)")
        if target not in groups:
            errs.append(f"alias {key} targets {target!r}, which is no group (dangling after a rename = silent no-route)")
    for name in exposed:
        if "*" in name:
            errs.append(f"wildcard name {name!r} on the surface — checked after groups, silently swallows renames (RESEARCH Q1)")
    return errs


# ---------------------------------------------------------------------------
# arms
# ---------------------------------------------------------------------------


def test_ac1_alias_groups_present():
    cfg = _cfg()
    errs = check_alias_groups(cfg)
    assert not errs, f"AC1 alias-surface failure (C02): {errs}"
    # teeth: dropping the planning alias reddens the same checker
    planted = copy.deepcopy(cfg)
    planted["model_list"] = [e for e in planted["model_list"]
                             if not re.match(r"^route[:-]planning$", str(e.get("model_name", "")))]
    assert any("planning" in e for e in check_alias_groups(planted)) or check_alias_groups(planted), (
        "teeth: removing route:planning did not redden the alias checker — vacuous"
    )


def _gpu_lane_hosts() -> set[str]:
    """The lane host set is DERIVED from the gpu charts: keys (appName law:
    serviceName gpu + key radiance-x renders Service gpu-radiance-x; a drift
    here silently re-routes, EXPLORE §2)."""
    import yaml
    charts = (yaml.safe_load((A.REPO_ROOT / "services/gpu/prod/values.yaml").read_text()) or {}).get("charts") or {}
    return {f"http://gpu-{k}.default.svc.cluster.local:8000/v1" for k in charts if k.startswith("radiance")}


def test_ac1_lane_deployments_and_hosts():
    lane_hosts = _gpu_lane_hosts()
    assert "http://gpu-radiance-long-context.default.svc.cluster.local:8000/v1" in lane_hosts, "lane-host derivation broke (charts: keys moved shape)"
    cfg = _cfg()
    errs = check_lane_groups(cfg, lane_hosts, A.lane_context_rungs())
    assert not errs, f"AC1 lane-surface failure (C02; hosts/ids read from the repo, EXPLORE §2 drift law): {errs}"
    planted = copy.deepcopy(cfg)
    lanes = [e for e in planted["model_list"] if A.LANE_HOST_RE.match(str((e.get("litellm_params") or {}).get("api_base", "")))]
    assert lanes, "teeth impossible pre-C02 — main arm above is already red"
    lanes[0]["litellm_params"]["timeout"] = 600
    assert check_lane_groups(planted, lane_hosts, A.lane_context_rungs()), "teeth: a planted 600s timeout escaped the D10 checker"


def test_ac3_context_rungs_match_catalog():
    cfg = _cfg()
    rungs = A.lane_context_rungs()
    assert rungs, "catalog trio table empty — reader broken"
    errs = check_rungs(cfg, rungs)
    assert not errs, f"AC3 rung failure (262144/524288/1048576 by lane, catalog-sourced): {errs}"
    planted = copy.deepcopy(cfg)
    alias = A.route_alias_entries(planted).get("planning")
    assert alias, "teeth impossible pre-C02 — main arm above is already red"
    alias.setdefault("model_info", {})["max_input_tokens"] = 131072
    assert check_rungs(planted, rungs), "teeth: a planted wrong rung escaped the checker"


def test_ac5_reasoning_effort_placement():
    cfg = _cfg()
    errs = check_reasoning_placement(cfg)
    assert not errs, f"AC5 failure: {errs}"
    planted = copy.deepcopy(cfg)
    e = planted["model_list"][0]
    e.setdefault("model_info", {})["default_reasoning_effort"] = "high"
    assert any("default_reasoning_effort" in x for x in check_reasoning_placement(planted)), "teeth vacuous"
    planted2 = copy.deepcopy(cfg)
    e2 = [x for x in planted2["model_list"] if str(x.get("model_name")).endswith(("planning", "planning:"))]
    assert e2, "teeth impossible pre-C02 — main arm above is already red"
    e2[0].setdefault("model_info", {})["reasoning_effort"] = "high"
    assert any("outside litellm_params" in x for x in check_reasoning_placement(planted2)), "teeth vacuous"


def check_budgets(aliases) -> list[str]:
    """OQ-9 approved table + coord ruling 2026-12-09 (DECISIONS D21):
    planning = high, research/explore = medium; code / runner / flash-local
    carry NO injected effort param — D21 rules flash-local the lane default
    (the kickoff combination route, outside the OQ-9 role-route table).
    Suffix keys come from the separator-derived alias surface (OQ-8-safe)."""
    errs = []
    for suffix, effort in (("planning", "high"), ("research", "medium"), ("explore", "medium")):
        e = aliases.get(suffix)
        if e is None:
            errs.append(f"route alias {suffix} missing")
            continue
        got = (e.get("litellm_params") or {}).get("reasoning_effort")
        if got != effort:
            errs.append(f"route:{suffix} reasoning_effort {got!r}, want {effort!r} (OQ-9)")
    for suffix in ("code", "runner", "flash-local"):
        e = aliases.get(suffix)
        if e is None:
            errs.append(f"route alias {suffix} missing")
        elif "reasoning_effort" in (e.get("litellm_params") or {}):
            errs.append(f"route:{suffix} injects reasoning_effort — the lane default stands "
                        "(OQ-9 for code/runner; D21 coord ruling 2026-12-09 for flash-local)")
    return errs


def test_ac5_per_role_budgets():
    cfg = _cfg()
    aliases = A.route_alias_entries(cfg)
    assert aliases, "route alias surface absent (C02 not landed)"
    errs = check_budgets(aliases)
    assert not errs, f"AC5/OQ-9/D21 budget-table failure: {errs}"
    # teeth: an injected flash-local override and a flipped planning effort
    # must each redden the same checker
    assert "planning" in aliases and "flash-local" in aliases, "teeth impossible pre-C02 — main arm above is already red"
    planted = copy.deepcopy(cfg)
    pa = A.route_alias_entries(planted)
    pa["flash-local"]["litellm_params"]["reasoning_effort"] = "medium"
    assert any("flash-local" in e for e in check_budgets(pa)), "teeth: a planted flash-local override escaped (D21)"
    planted2 = copy.deepcopy(cfg)
    pb = A.route_alias_entries(planted2)
    pb["planning"]["litellm_params"]["reasoning_effort"] = "max"
    assert any("planning" in e for e in check_budgets(pb)), "teeth: a flipped planning effort escaped"


def test_ac6_metrics_block():
    cfg = _cfg()
    errs = check_metrics(cfg)
    assert not errs, f"AC6 metrics failure (D11): {errs}"
    planted = copy.deepcopy(cfg)
    planted.setdefault("litellm_settings", {}).setdefault("prometheus_metrics_config", [{"metrics": [], "include_labels": []}])[0]["include_labels"].extend(["client_ip", "user_agent"])
    assert any("client_ip" in x for x in check_metrics(planted)), "teeth: planted cardinality labels escaped"
    planted2 = copy.deepcopy(cfg)
    planted2["litellm_settings"]["require_auth_for_metrics_endpoint"] = True
    assert any("require_auth" in x for x in check_metrics(planted2)), "teeth: auth-gated metrics escaped"


def test_ac7_class_priority_rungs():
    """Class aliases inject the long-context trio's OWN urgent/low rungs, read
    live from the catalog (3/0 today — D16 keeps the trios as the snapshot
    source, so the test follows the catalog, never a remembered number)."""
    cfg = _cfg()
    trios = A.catalog_trio_table()
    lc = trios.get("qwen3.8-flash-next-radiance-long-context")
    assert lc, "long-context trio vanished from the catalog — D16 preservation broken (see tests/litellm-catalog)"
    urgent_want = lc["qwen3.8-flash-next-radiance-long-context-urgent"]
    low_want = lc["qwen3.8-flash-next-radiance-long-context-low"]
    errs = check_class_rungs(cfg, urgent_want, low_want)
    assert not errs, f"AC7 class-rung failure (D4 injected ladder): {errs}"
    planted = copy.deepcopy(cfg)
    a = A.route_alias_entries(planted)
    assert "urgent" in a, "teeth impossible pre-C02 — main arm above is already red"
    a["urgent"]["litellm_params"]["extra_body"] = {"priority": 9}
    assert check_class_rungs(planted, urgent_want, low_want), "teeth: a planted 9 (LiteLLM-inverted trap) escaped"


def test_ac1_global_timeouts():
    cfg = _cfg()
    errs = check_timeouts_global(cfg)
    assert not errs, f"AC1/D10 timeout failure: {errs}"
    planted = copy.deepcopy(cfg)
    planted.setdefault("router_settings", {})["timeout"] = 6000
    assert check_timeouts_global(planted), "teeth: the 6000 default (below the 2h budget, S17) escaped"


def test_passthrough_group():
    cfg = _cfg()
    errs = check_passthrough(cfg, A.vision_catalog_ids())
    assert not errs, f"D7 passthrough failure: {errs}"
    planted = copy.deepcopy(cfg)
    planted["model_list"] = [e for e in planted["model_list"] if e.get("model_name") != "whisper-large-v3"]
    assert any("whisper-large-v3" in x for x in check_passthrough(planted, A.vision_catalog_ids())), "teeth vacuous"


def test_compat_aliases_and_wildcards():
    cfg = _cfg()
    errs = check_compat_aliases(cfg, sorted(A.lane_context_rungs()))
    assert not errs, f"D7 compat/alias law failure: {errs}"
    planted = copy.deepcopy(cfg)
    planted.setdefault("router_settings", {}).setdefault("model_group_alias", {})["cf179-shadow-alias"] = "no-such-group"
    assert any("cf179-shadow-alias" in x for x in check_compat_aliases(planted, sorted(A.lane_context_rungs()))), "teeth: a dangling alias escaped"
