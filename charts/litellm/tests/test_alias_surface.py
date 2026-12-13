# C02 config-behaviour contract, part 1 — alias surface (chunks/C02.md
# AC1/AC3/AC5/AC6/AC7). Route aliases, lane deployments, passthrough group,
# per-role thinking budgets, class rungs, the metrics posture.
#
# cf-205 (2026-12-11, agent-test) extends this file with the urgency + model
# matrix contracts of chunks/C01..C04: the per-lane effort-vocabulary guard,
# the role×difficulty and tier SNAPSHOT tables, the priority stamp scope, the
# client-side variant law and the chart↔catalog↔doctrine trio check. The C07
# wave-7 addendum (2026-12-12, owner ruling D-P32) adds the role×tier
# composed-matrix SNAPSHOT of chunks/C07.md. Its arms are
# `test_c0N_*`/`test_cf205_*` and each names the chunk that turns it green.
#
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


def _owed_by(missing) -> str:
    """Name the chunk that owes each missing alias group. The wave-window reds
    (later chunks' rows are written before dev lands them) must read as the
    plan's order — "C03 tier rows still owed" — and never as alias drift."""
    groups = (("pre-cf-205 legacy surface (regression — nothing in this plan removes a row)",
               A.ROUTE_SUFFIXES_PRE_CF205),
              ("cf-205 C02 role×difficulty rows", A.ROUTE_SUFFIXES_CF205_ROLES),
              ("cf-205 C03 urgency-tier rows", A.ROUTE_SUFFIXES_CF205_TIERS),
              ("cf-205 C07 role×tier rows", A.ROUTE_SUFFIXES_CF205_ROLE_TIERS))
    owed = {str(m) for m in missing}
    parts = [f"{label}: {sorted(owed & set(group))}"
             for label, group in groups if owed & set(group)]
    return " — designed-red, still owed by " + "; ".join(parts) if parts else ""


def check_alias_groups(cfg) -> list[str]:
    errs = []
    aliases = A.route_alias_entries(cfg)
    if not aliases:
        return ["no route alias groups in model_list (OQ-8 spelling aside, the alias surface is C02's core)"]
    missing = [s for s in A.ROUTE_SUFFIXES if s not in aliases]
    if missing:
        errs.append(f"route alias suffixes missing: {missing}{_owed_by(missing)}")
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
    allow-list carries the req-3 label floor, drops the cardinality pair.
    Counter names arrive with _total appended (S46) — the config lists base
    names, the whitelist test is panel-side (C06).
    D25 (C06 review, supersedes the RESEARCH Q4 label column): the union floor
    is requested_model/model_id (alias->deployment views) + fallback_model
    (the D15 chain view, the one label whose addition D25 commands). The old
    six-label union was the Q4 erratum's footprint — model_group/api_base/
    status_code/exception_class are family-specific (see D25_EMITTED below),
    guaranteed per family by check_label_truth, never by a union promise."""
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
    if ls.get("store_model_in_db") is not None:
        errs.append("store_model_in_db present in litellm_settings — the D36 landmine's inert copy "
                    "(read ONLY from general_settings at proxy_server.py:7313); D38 moved the home")
    gs_cfg = cfg.get("general_settings") or {}
    if gs_cfg.get("store_model_in_db") is not False:
        errs.append(f"general_settings.store_model_in_db is {gs_cfg.get('store_model_in_db')!r}, want false "
                    "at the gate-off DEFAULT render (D2 posture; D36 home; the D38 database.enabled "
                    "gate flips it to true parent-side in templates/configmap-litellm.yaml)")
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
    need = {"requested_model", "model_id", "fallback_model"}
    lost = need - set(kept)
    if lost:
        errs.append(f"allow-list drops req-3 labels {sorted(lost)} — alias->deployment views ride "
                    "requested_model/model_id and the D15 chain view needs fallback_model (D25: "
                    "'add fallback_model to the deployment include_labels so the chain view exists')")
    return errs


# D25 pinned-label truth (C06 review notes, source digs at the v1.113.0 tag;
# pin is v1.113.2 since AM-25 — patch series, tables unchanged per upstream
# release notes): the per-family label
# sets from types/integrations/prometheus.py class PrometheusMetricLabels
# (rows cited per family there) as re-read by the review, corroborated by the
# review's offender list against the shipped allow-list. The boot law:
# _validate_single_metric_labels + _parse_prometheus_config RAISE ValueError
# for any include-label a metric does not emit (integrations/prometheus.py
# :1369-72, :1456-65, reached from PrometheusLogger.__init__ :1334-1336) —
# per METRIC, not per group union. A family absent here cannot be graded:
# extend this table only with review-note line cites, never from memory.
D25_EMITTED: dict[str, set[str]] = {
    "litellm_proxy_total_requests_metric": {"requested_model", "status_code", "model_id", "route", "api_provider"},
    "litellm_proxy_failed_requests_metric": {"requested_model", "exception_status", "model_id", "exception_class"},
    "litellm_deployment_total_requests": {"model_group", "requested_model", "model_id", "api_base"},
    "litellm_deployment_failure_responses": {"model_group", "requested_model", "model_id", "api_base", "exception_class"},
    "litellm_deployment_successful_fallbacks": {"requested_model", "fallback_model", "exception_class", "model_id"},
    "litellm_deployment_failed_fallbacks": {"requested_model", "fallback_model", "exception_class", "model_id"},
    "litellm_deployment_state": {"litellm_model_name", "model_id", "api_base", "api_provider"},
    "litellm_input_tokens_metric": {"model", "requested_model", "model_id"},
    "litellm_output_tokens_metric": {"model", "requested_model", "model_id"},
    "litellm_total_tokens_metric": {"model", "requested_model", "model_id"},
    "litellm_llm_api_time_to_first_token_metric": {"model_group", "model_id", "requested_model"},
    "litellm_request_queue_time_seconds": {"requested_model", "model", "model_id"},
}


def check_label_truth(cfg) -> list[str]:
    """D25 boot law: every include_labels entry of a group must sit in the
    EMITTED set of EVERY metric that group ships. Turning the boot hazard
    (ValueError at PrometheusLogger init) into a test-caught defect — the F16
    shape the C06 review deferred asked for. Divergent families want split
    groups; the message says so per family."""
    pmc = (cfg.get("litellm_settings") or {}).get("prometheus_metrics_config")
    errs = []
    if not isinstance(pmc, list):
        return ["prometheus_metrics_config missing (D25 law cannot grade)"]
    for grp in pmc:
        labels = set(grp.get("include_labels") or [])
        for m in grp.get("metrics") or []:
            emitted = D25_EMITTED.get(str(m))
            if emitted is None:
                errs.append(f"D25_EMITTED has no row for {m} — extend with review-note cites")
                continue
            bad = labels - emitted
            if bad:
                errs.append(f"BOOT-HAZARD (D25): group {grp.get('group')!r} includes {sorted(bad)} "
                            f"for {m}, which does not emit them at v1.113.0 — ValueError at "
                            f"PrometheusLogger init; intersect per family (split the group if its "
                            f"members diverge, e.g. fallbacks vs state)")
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


LANE_ROW_COUNT = 11  # one lane-* deployment per gpu-radiance* release (EXPLORE §1 roster)
# [2026-12-12 cf-255, dated: 9 -> 11 — the Swift PAIR (lane-swift + lane-swift-tp2)
# joins the radiance-only census with C02; the census counts derive from this
# constant + the authorized route-suffix set, so the two new lane rows ride it.]


def check_radiance_only(cfg) -> list[str]:
    """D42a radiance-only truth (RETIREMENT of the D7/C02 passthrough surface,
    commit a1ca26e5e, 2026-12-11: the owner ruling removed the llama-swap
    passthrough rows; consumers hit llama-swap directly): the router serves
    EXACTLY the lane×9 + route-surface census, with ZERO llama-swap-upstream
    rows. The route count DERIVES from the authorized suffix set (the cf-205
    waves grow that set in airouter_testlib, so the census follows the plan of
    record and no number is recalled): 10 pre-cf-205 + 18 role rows (C02) +
    8 tier rows (C03) + 24 role×tier rows (C07) = 60 routes / 69 rows at the end
    of the ticket."""
    errs = []
    ml = A.model_list(cfg)
    if any(A.is_passthrough(e) for e in ml):
        errs.append(f"passthrough rows back: {sorted(str(e.get('model_name')) for e in ml if A.is_passthrough(e))} "
                    "— D42a RETIRED the gpu-llama-swap passthrough (router is radiance-only)")
    if any(A.PASSTHROUGH_BASE in str((e.get("litellm_params") or {}).get("api_base", "")) for e in ml):
        errs.append("a llama-swap api_base row survived D42a — no router row may address gpu-llama-swap")
    names = [str(e.get("model_name")) for e in ml]
    lanes = sorted(n for n in names if n.startswith("lane-"))
    routes = sorted(n for n in names if n.startswith("route"))
    other = sorted(n for n in names if n not in lanes and n not in routes)
    want_routes = len(A.ROUTE_SUFFIXES)
    want_rows = LANE_ROW_COUNT + want_routes
    if len(ml) != want_rows or len(set(names)) != want_rows:
        errs.append(f"model_list is {len(ml)} rows / {len(set(names))} unique, want the {want_rows}-row radiance-only "
                    f"census ({LANE_ROW_COUNT} lane-* + {want_routes} route:*, D42a census law)"
                    + _owed_by(sorted(set(A.ROUTE_SUFFIXES) - set(A.route_alias_entries(cfg)))))
    if len(lanes) != LANE_ROW_COUNT or len(set(lanes)) != LANE_ROW_COUNT:
        errs.append(f"lane-* rows are {sorted(set(lanes))} — want the nine lane groups")
    if len(routes) != want_routes or len(set(routes)) != want_routes:
        errs.append(f"route:* rows are {sorted(set(routes))} — want the {want_routes} authorized aliases")
    if other:
        errs.append(f"census-exceeding rows (passthrough class or drift): {other} — D42a permits only lane-*/route:*")
    return errs


def test_radiance_only_d42a():
    """RETIREMENT of test_passthrough_group at AM-25 (D42a, a1ca26e5e): the
    passthrough census inverted — ZERO llama-swap rows now, and the radiance
    census is exact. The old arm's name and law live on as history in the
    TEST_SPEC ledger. cf-205 grew the authorized route surface from 10 to 60
    (chunks/C02.md + C03.md + C07.md), so the census counts derive from the
    lib's suffix groups; until the newest chunk lands the row is designed-red
    and the message names the chunk that owes the rows."""
    cfg = _cfg()
    errs = check_radiance_only(cfg)
    assert not errs, f"D42a radiance-only failure: {errs}"
    # Teeth: plant a whisper-large-v3 passthrough row back — the exact retired
    # shape — and the grader must catch census AND class.
    planted = copy.deepcopy(cfg)
    planted["model_list"].append({
        "model_name": "whisper-large-v3",
        "litellm_params": {"model": "custom_openai/whisper-large-v3",
                           "api_base": A.PASSTHROUGH_BASE},
    })
    terr = check_radiance_only(planted)
    assert any("passthrough rows back" in e for e in terr), f"teeth: the re-planted whisper row escaped: {terr}"
    assert any("radiance-only census" in e for e in terr), f"teeth: the census count drift escaped: {terr}"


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


# [2026-12-12 cf-255 C02, dated: the STOCK Swift Qwen4-35B-A3B IQ4R PAIR's two
# lane rows + aliases, pinned EXPLICITLY (the derived checkers above cover the
# host/rung/reachability shape generically; this leg pins the pair's own bytes —
# wire ids, direct api_base, the 1048576 terminal rung, the alias mappings). The
# owner's 1M-on-both ruling puts BOTH rows at the 1048576 terminal rung, so NEITHER
# takes a context_window_fallbacks hop (the test_fallback_chain terminal arm owns
# that half). Designed-red until C02's dev lands the rows; the derived census
# (LANE_ROW_COUNT 11) and the host/rung checkers go green with them.]
SWIFT_PAIR_ROWS = {
    "lane-swift": {
        "model": "hosted_vllm/swift-qwen4-35b-radiance",
        "api_base": "http://gpu-radiance-swift.default.svc.cluster.local:8000/v1",
    },
    "lane-swift-tp2": {
        "model": "hosted_vllm/swift-qwen4-35b-radiance-tp2",
        "api_base": "http://gpu-radiance-swift-tp2.default.svc.cluster.local:8000/v1",
    },
}
SWIFT_PAIR_ALIASES = {
    "swift-qwen4-35b-radiance": "lane-swift",
    "swift-qwen4-35b-radiance-tp2": "lane-swift-tp2",
}
SWIFT_TERMINAL_RUNG = 1048576


def test_c02_swift_pair_lane_rows_and_aliases():
    """cf-255 C02: both Swift lane rows render with the exact litellm_params +
    model_info (hosted_vllm wire id, DIRECT api_base :8000/v1 — never the
    llama-swap router, EXPLORE §9), the 7200 D10 timeout pair, the 1048576 terminal
    rung and supports_reasoning; and both public-id aliases resolve to their lane
    (the D37 grammar beside the q435 pair). Designed-red until C02 lands."""
    cfg = _cfg()
    lanes = A.lane_entries(cfg)
    aliases = A.alias_map(cfg)
    for name, want in SWIFT_PAIR_ROWS.items():
        entry = lanes.get(name)
        assert entry is not None, (
            f"cf-255 C02: lane row {name!r} absent from the rendered model_list — "
            "the Swift pair is unroutable; designed-red naming C02's dev")
        p = entry.get("litellm_params") or {}
        assert p.get("model") == want["model"], (
            f"cf-255 C02: {name} model is {p.get('model')!r}, want {want['model']!r} "
            "(the hosted_vllm/ provider tag + the lane's RADIANCE_SERVED_ID wire id)")
        assert p.get("api_base") == want["api_base"], (
            f"cf-255 C02: {name} api_base is {p.get('api_base')!r}, want {want['api_base']!r} — "
            "LiteLLM routes DIRECTLY at the lane Service, never through the llama-swap router")
        assert A.num(p.get("timeout")) >= 7200 and A.num(p.get("stream_timeout")) >= 7200, (
            f"cf-255 C02: {name} timeouts {p.get('timeout')}/{p.get('stream_timeout')} below 7200 (D10)")
        mi = entry.get("model_info") or {}
        assert mi.get("max_input_tokens") == SWIFT_TERMINAL_RUNG, (
            f"cf-255 C02: {name} max_input_tokens is {mi.get('max_input_tokens')!r}, want the "
            f"{SWIFT_TERMINAL_RUNG} terminal rung (the owner's 1M-on-both ruling)")
        assert mi.get("supports_reasoning") is True, (
            f"cf-255 C02: {name} supports_reasoning is {mi.get('supports_reasoning')!r}, want true")
    for public, lane in SWIFT_PAIR_ALIASES.items():
        assert aliases.get(public) == lane, (
            f"cf-255 C02: model_group_alias[{public!r}] is {aliases.get(public)!r}, want {lane!r} "
            "(the D37 alias grammar beside the q435 pair)")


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
    """OQ-9 approved table + coord ruling 2026-12-09 (DECISIONS D21), re-worded
    by cf-205 C01 (owner ruling D-P17): planning = `xhigh`, research/explore =
    `medium` — all three are legal words of the flash lane the three rows pin
    (RESEARCH R1 §1). The pre-cf-205 `high` was the lane's loud-400 word and is
    the byte this chunk exists to fix; code / runner / flash-local
    carry NO injected effort param — D21 rules flash-local the lane default
    (the kickoff combination route, outside the OQ-9 role-route table).
    Suffix keys come from the separator-derived alias surface (OQ-8-safe)."""
    errs = []
    for suffix, effort in (("planning", "xhigh"), ("research", "medium"), ("explore", "medium")):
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


def test_d25_label_truth_allow_list_is_emitted_only():
    """DESIGNED-RED until the C02 config repair (D25 action) lands (green since):
    the shipped allow-list names labels the 1.113 series does not emit per
    family (source digs at the v1.113.0 tag; pin v1.113.2 since AM-25, tables
    unchanged per upstream release notes), and
    LiteLLM validates that at PrometheusLogger init (ValueError, or the
    prometheus callback dropped — both kill D11's guard and the C06 dashboard).
    Teeth both ways first: a D25-compliant per-family split passes the SAME
    checker (the pin is satisfiable, not a permanent fail — the split below is
    the concrete repair shape), and one planted foreign label reddens it."""
    cfg = _cfg()
    compliant = copy.deepcopy(cfg)
    compliant["litellm_settings"]["prometheus_metrics_config"] = [
        {"group": "proxy_metrics", "metrics": ["litellm_proxy_total_requests_metric"],
         "include_labels": ["requested_model", "model_id", "status_code"]},
        {"group": "proxy_failures", "metrics": ["litellm_proxy_failed_requests_metric"],
         "include_labels": ["requested_model", "model_id", "exception_class"]},
        {"group": "deployment_metrics",
         "metrics": ["litellm_deployment_total_requests", "litellm_deployment_failure_responses"],
         "include_labels": ["model_group", "requested_model", "model_id", "api_base"]},
        {"group": "chain_view",
         "metrics": ["litellm_deployment_successful_fallbacks", "litellm_deployment_failed_fallbacks"],
         "include_labels": ["requested_model", "model_id", "exception_class", "fallback_model"]},
        {"group": "lane_state", "metrics": ["litellm_deployment_state"],
         "include_labels": ["model_id", "api_base"]},
        {"group": "token_metrics",
         "metrics": ["litellm_input_tokens_metric", "litellm_output_tokens_metric",
                     "litellm_total_tokens_metric"],
         "include_labels": ["requested_model", "model_id"]},
    ]
    assert not check_label_truth(compliant), (
        f"the D25 pin cannot pass a compliant config — permanent fail: {check_label_truth(compliant)}")
    planted = copy.deepcopy(compliant)
    planted["litellm_settings"]["prometheus_metrics_config"][0]["include_labels"].append("client_ip")
    assert any("BOOT-HAZARD" in e and "client_ip" in e for e in check_label_truth(planted)), \
        "teeth: a planted foreign label escaped the D25 law"
    errs = check_label_truth(cfg)
    assert not errs, (
        "DESIGNED RED (D25, C06 review deferred item): the shipped prometheus_metrics_config "
        "names labels the pinned tag does not emit per family — boot raises ValueError at "
        "PrometheusLogger init (prometheus.py:1369-72, :1456-65) or drops the callback. C02 "
        "config repair: intersect each group's include_labels with D25_EMITTED per family "
        "(split groups where members diverge — the compliant overlay above is the repair "
        "shape), add fallback_model for the chain view, then re-capture the golden. Errors:\n"
        + "\n".join(errs))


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
    """D7 passthrough surface — RETIRED at D42a (2026-12-11, a1ca26e5e); the
    radiance-only census arm (test_radiance_only_d42a) grades the inverted
    truth. Slot kept so the cited test inventory stays addressable."""
    cfg = _cfg()
    assert A.passthrough_entries(cfg) == {}, (
        "passthrough rows exist — D42a retired them (see test_radiance_only_d42a)")


def test_compat_aliases_and_wildcards():
    cfg = _cfg()
    errs = check_compat_aliases(cfg, sorted(A.lane_context_rungs()))
    assert not errs, f"D7 compat/alias law failure: {errs}"
    planted = copy.deepcopy(cfg)
    planted.setdefault("router_settings", {}).setdefault("model_group_alias", {})["cf179-shadow-alias"] = "no-such-group"
    assert any("cf179-shadow-alias" in x for x in check_compat_aliases(planted, sorted(A.lane_context_rungs()))), "teeth: a dangling alias escaped"


# ---------------------------------------------------------------------------
# cf-205 — the role×difficulty matrix, the five urgency tiers and the role×tier
# composed rows (chunks/C01.md C02.md C03.md C04.md C07.md "## Tests")
#
# Every table below is a SNAPSHOT graded against the RENDERED config (the plan's
# AC7 law: bytes, never prose), and every arm proves itself against an in-memory
# fabrication so a checker that cannot fire is caught on the same run it passes
# (the test_peer_uniqueness F16 law this suite inherits). The arms are written
# before dev lands anything, so each names the chunk that turns it green.
# ---------------------------------------------------------------------------

LANE_HOSTS = {"long-context": "gpu-radiance-long-context", "q435": "gpu-radiance-q435"}
LANE_ENGINE_IDS = {"long-context": "qwen3.8-flash-next-radiance-long-context",
                   "q435": "qwen4-35b-radiance"}

# chunks/C02.md "Authored matrix": suffix -> (lane, reasoning_effort|None,
# extra_body.priority|None). The effort cells are the card's words RE-SPELLED
# onto each lane's legal vocabulary (D-P11), and `coord-hard` carries the
# owner's TYPO ruling (D-P10): `xhigh` stands where the card byte read
# `flash medium`. The C01 vocabulary arm alone would ACCEPT `medium` on flash —
# this cell is the byte that pins the ruling, which is why it is SNAPSHOT data
# and not a vocabulary check.
ROLE_MATRIX_SNAPSHOT: dict[str, tuple[str, str | None, int | None]] = {
    "coord-easy":  ("q435", "high", 2),
    "coord":       ("q435", "high", 2),
    "coord-hard":  ("long-context", "xhigh", 3),
    "dev-easy":    ("q435", "high", None),
    "dev":         ("long-context", None, None),
    "dev-hard":    ("long-context", "xhigh", None),
    "test-easy":   ("q435", "high", None),
    "test":        ("q435", "xhigh", None),
    "test-hard":   ("long-context", "xhigh", None),
    "review-easy": ("q435", None, None),
    "review":      ("long-context", None, None),
    "review-hard": ("long-context", "xhigh", None),
    "deploy-easy": ("q435", "high", None),
    "deploy":      ("q435", "xhigh", None),
    "deploy-hard": ("long-context", "xhigh", None),
    "debug-easy":  ("q435", "high", None),
    "debug":       ("q435", "xhigh", None),
    "debug-hard":  ("long-context", "xhigh", None),
}

# chunks/C03.md tier table (the eight NEW aliases): suffix -> (lane, priority,
# tier). Option A's rung collapse (D-P12) puts tiers 1/2/3 on the lane's top
# rung and tiers 4/5 on its unstamped 0; the tier index rides the message only.
TIER_MATRIX_SNAPSHOT: dict[str, tuple[str, int, int]] = {
    "interactive":      ("long-context", 3, 1),
    "high":             ("long-context", 3, 3),
    "normal":           ("long-context", 0, 4),
    "interactive-q435": ("q435", 2, 1),
    "urgent-q435":      ("q435", 2, 2),
    "high-q435":        ("q435", 2, 3),
    "normal-q435":      ("q435", 0, 4),
    "low-q435":         ("q435", 0, 5),
}
# Tiers 2 and 5 reuse the landed names BYTE-UNTOUCHED (D-P13): (lane, priority)
# with no effort key, exactly as charts/litellm/values.yaml ships them today.
TIER_FROZEN_SNAPSHOT: dict[str, tuple[str, int]] = {
    "urgent": ("long-context", 3),
    "low":    ("long-context", 0),
}
TIER_WORDS = ("interactive", "urgent", "high", "normal", "low")

# Rows allowed to carry extra_body.priority once the ticket is done (C03 Notes:
# "never stamp priority outside coord/runner/tier rows"): the three coord role
# rows (D-P6), the reconcile route (D-P6), all ten tier aliases, and — since the
# D-P32 ruling, the one leg that ruling INTENTIONALLY moves — the 24 composed
# role×tier rows. Every composed row stamps its rung, the explicit 0s included
# (the landed route:normal idiom), and check_stamp_scope grades EVERY model_list
# row patternly, so an unlisted row that stamps silently assigns a tier.
STAMPED_SUFFIXES = ({"coord", "coord-easy", "coord-hard", "runner"}
                    | set(A.ROUTE_SUFFIXES_CF205_TIERS)
                    | set(A.ROUTE_SUFFIXES_CF205_ROLE_TIERS)
                    | set(TIER_FROZEN_SNAPSHOT))


def _fabricated_alias(suffix: str, lane: str, effort=None, priority=None, sep: str = ":") -> dict:
    """One model_list row built exactly per the matrix — the fabrication the
    non-vacuity controls grade, so a checker is proven to fire on shapes the
    tree does not carry yet (pre-C02 there is nothing to plant INTO)."""
    params = {
        "model": f"hosted_vllm/{LANE_ENGINE_IDS[lane]}",
        "api_base": f"http://{LANE_HOSTS[lane]}.default.svc.cluster.local:8000/v1",
        "api_key": "none",
        "timeout": LANE_TIMEOUT,
        "stream_timeout": LANE_TIMEOUT,
    }
    if effort is not None:
        params["reasoning_effort"] = effort
    if priority is not None:
        params["extra_body"] = {"priority": priority}
    return {"model_name": f"route{sep}{suffix}", "litellm_params": params}


def _matrix_cfg() -> dict:
    """A config whose route surface is the two SNAPSHOT tables, cell-perfect."""
    rows = [_fabricated_alias(s, lane, effort, pri)
            for s, (lane, effort, pri) in ROLE_MATRIX_SNAPSHOT.items()]
    rows += [_fabricated_alias(s, lane, None, pri) for s, (lane, pri, _) in TIER_MATRIX_SNAPSHOT.items()]
    rows += [_fabricated_alias(s, lane, None, pri) for s, (lane, pri) in TIER_FROZEN_SNAPSHOT.items()]
    rows.append(_fabricated_alias("planning", "long-context", "xhigh"))
    return {"model_list": rows}


# --- C01: per-lane effort vocabulary ------------------------------------------


def check_effort_lane_vocabulary(cfg) -> tuple[list[str], list[str], int]:
    """Every `reasoning_effort` byte in the WHOLE model_list (lane deployments
    included) must name a word of the lane its api_base pins. An absent key is
    always legal: it leaves the lane's own default in place (D-P11's no-override
    idiom). Lanes outside the two probed ones are reported, never graded —
    RESEARCH R1 §1 sourced these two sets twice, the rest are unprobed."""
    errs: list[str] = []
    notes: list[str] = []
    graded = 0
    for e in A.model_list(cfg):
        params = e.get("litellm_params") or {}
        if "reasoning_effort" not in params:
            continue
        name = str(e.get("model_name"))
        word = params["reasoning_effort"]
        lane = A.effort_lane(params.get("api_base"))
        if lane is None:
            notes.append(f"{name}: api_base {params.get('api_base')!r} is not a probed lane — "
                         f"word {word!r} unchecked")
            continue
        graded += 1
        legal = A.EFFORT_VOCABULARY[lane]
        if word not in legal:
            errs.append(f"{name}: reasoning_effort {word!r} is not a word of the {lane} lane "
                        f"{list(legal)} — radiance answers 400 unsupported_value naming that set "
                        f"(RESEARCH R1 §1); omitting the key leaves the lane default "
                        f"{A.EFFORT_LANE_DEFAULT[lane]!r} in place")
    return errs, notes, graded


def test_c01_effort_lane_vocabulary():
    """DESIGNED-RED until C01 re-words route:planning: the byte is live in Git
    (chunks/C01.md), so this arm is the permanent guard the plan ordered to land
    BEFORE the matrix rows (ruled Q8/D-P17)."""
    cfg = _cfg()
    errs, notes, graded = check_effort_lane_vocabulary(cfg)
    assert graded > 0, ("no reasoning_effort byte sat on a probed lane — the arm would pass "
                        "vacuously; the lane reader broke")
    compliant = copy.deepcopy(cfg)
    for e in A.model_list(compliant):
        params = e.get("litellm_params") or {}
        lane = A.effort_lane(params.get("api_base"))
        if lane and params.get("reasoning_effort") not in A.EFFORT_VOCABULARY[lane]:
            params["reasoning_effort"] = A.EFFORT_LANE_DEFAULT[lane]
    soft, _, _ = check_effort_lane_vocabulary(compliant)
    assert not soft, f"the pin cannot be satisfied by any config — permanent fail: {soft}"
    aliases = A.route_alias_entries(cfg)
    lc = next((s for s, e in aliases.items()
               if A.effort_lane((e.get("litellm_params") or {}).get("api_base")) == "long-context"), None)
    q435 = next((s for s, e in aliases.items()
                 if A.effort_lane((e.get("litellm_params") or {}).get("api_base")) == "q435"), None)
    assert lc and q435, f"teeth impossible pre-cf-205 — no long-context/q435 alias to plant on ({notes})"
    bad = copy.deepcopy(cfg)
    a = A.route_alias_entries(bad)
    a[lc]["litellm_params"]["reasoning_effort"] = "high"      # a 35b word on the flash lane
    assert any(lc in e for e in check_effort_lane_vocabulary(bad)[0]), \
        f"teeth: `high` planted on {lc} escaped — the flash lane rejects it (R1 §1)"
    bad2 = copy.deepcopy(cfg)
    b = A.route_alias_entries(bad2)
    b[q435]["litellm_params"]["reasoning_effort"] = "medium"  # a flash word on the q435 lane
    assert any(q435 in e for e in check_effort_lane_vocabulary(bad2)[0]), \
        f"teeth: `medium` planted on {q435} escaped — the q435 lane rejects it (R1 §1)"
    lane_rows = [e for e in A.model_list(cfg)
                 if str(e.get("model_name", "")).startswith("lane-")
                 and A.effort_lane((e.get("litellm_params") or {}).get("api_base"))]
    assert lane_rows, "teeth: no lane-* deployment sits on a probed lane — the whole-surface claim is unproven"
    victim = str(lane_rows[0].get("model_name"))
    bad3 = copy.deepcopy(cfg)
    for e in A.model_list(bad3):
        if str(e.get("model_name")) == victim:
            e.setdefault("litellm_params", {})["reasoning_effort"] = "max"
            break
    assert any(victim in e for e in check_effort_lane_vocabulary(bad3)[0]), \
        f"teeth: an effort planted on {victim} (a lane-* deployment row) escaped — the checker is alias-scoped"
    assert not errs, f"C01 lane-vocabulary failure ({graded} bytes graded; unprobed: {notes or 'none'}): {errs}"


# --- C02: the role×difficulty matrix ------------------------------------------


def check_role_matrix(cfg, top_rungs: dict[str, int]) -> list[str]:
    errs: list[str] = []
    aliases = A.route_alias_entries(cfg)
    for suffix, (lane, effort, priority) in ROLE_MATRIX_SNAPSHOT.items():
        entry = aliases.get(suffix)
        if entry is None:
            errs.append(f"route:{suffix} missing{_owed_by([suffix])}")
            continue
        params = entry.get("litellm_params") or {}
        got_lane = A.effort_lane(params.get("api_base"))
        if got_lane != lane:
            errs.append(f"route:{suffix} pins lane {got_lane!r}, matrix says {lane!r} "
                        f"(api_base {params.get('api_base')})")
        got_effort = params.get("reasoning_effort")
        if got_effort != effort:
            errs.append(f"route:{suffix} reasoning_effort {got_effort!r}, matrix cell {effort!r}"
                        + (" — the omission IS the matrix cell: the lane default stands (D-P11)"
                           if effort is None else ""))
        errs += _priority_cell(suffix, params, priority, lane, top_rungs)
    return errs


def _priority_cell(suffix: str, params: dict, want, lane: str, top_rungs: dict[str, int]) -> list[str]:
    got = (params.get("extra_body") or {}).get("priority") if isinstance(params.get("extra_body"), dict) else None
    if want is None:
        return [] if got is None else [
            f"route:{suffix} stamps extra_body.priority {got!r} — the matrix cell is empty, so the "
            "row is Normal and the engine's unstamped 0 answers it (C03 Notes: stamp only coord/runner/tier rows)"]
    if got != want:
        return [f"route:{suffix} extra_body.priority {got!r}, matrix says {want} "
                f"(the {lane} lane's top rung, live {top_rungs.get(lane)})"]
    if got != top_rungs.get(lane):
        return [f"route:{suffix} matches the SNAPSHOT but not the LIVE catalog rung "
                f"({got} vs {top_rungs.get(lane)}) — the lane ladder moved, which is an owner act: "
                "re-pin this table through the test session, never silently"]
    return []


def test_c02_role_matrix_snapshot():
    """DESIGNED-RED until C02 lands the 18 role rows (chunks/C02.md AC1): the
    matrix read as bytes — lane, effort word or omission, priority stamp."""
    cfg = _cfg()
    rungs = A.lane_top_rungs()
    errs = check_role_matrix(cfg, rungs)
    good = _matrix_cfg()
    assert not check_role_matrix(good, rungs), \
        f"the SNAPSHOT cannot be satisfied by a matching config — the checker is broken: {check_role_matrix(good, rungs)}"
    flipped = _matrix_cfg()
    A.route_alias_entries(flipped)["coord-hard"]["litellm_params"]["reasoning_effort"] = "medium"
    caught = check_role_matrix(flipped, rungs)
    assert any("coord-hard" in e and "medium" in e for e in caught), \
        f"teeth: the card's ruled-out `flash medium` on route:coord-hard escaped (D-P10): {caught}"
    stamped = _matrix_cfg()
    A.route_alias_entries(stamped)["dev"]["litellm_params"]["extra_body"] = {"priority": 4}
    assert any("route:dev " in e for e in check_role_matrix(stamped, rungs)), \
        "teeth: a priority stamp planted on a Normal role row escaped"
    unscoped = _matrix_cfg()
    A.route_alias_entries(unscoped)["test"]["litellm_params"].pop("reasoning_effort")
    assert any("route:test " in e for e in check_role_matrix(unscoped, rungs)), \
        "teeth: a dropped effort byte on route:test escaped — the omission guard is the same cell check"
    assert not errs, f"C02 role-matrix SNAPSHOT failure (chunks/C02.md AC1): {errs}"


def test_c02_coord_priority_is_the_live_top_rung():
    """The card's "coord … default to High" (D-P6) is the lane's top rung, read
    live off the catalog trio table — never the remembered 2/3. The SNAPSHOT
    cells and the live rungs must agree; a ladder re-ruling moves the catalog
    first and reddens here instead of letting the table age into folklore."""
    cfg = _cfg()
    rungs = A.lane_top_rungs()
    aliases = A.route_alias_entries(cfg)
    missing = [s for s in ("coord", "coord-easy", "coord-hard") if s not in aliases]
    assert not missing, f"coord role rows missing{_owed_by(missing)}"
    for suffix, (lane, _effort, priority) in ROLE_MATRIX_SNAPSHOT.items():
        if priority is None or not suffix.startswith("coord"):
            continue
        got = ((aliases[suffix].get("litellm_params") or {}).get("extra_body") or {}).get("priority")
        assert got == priority == rungs[lane], (
            f"route:{suffix} priority {got!r} != SNAPSHOT {priority} != live {lane} top rung {rungs[lane]} "
            "(highers-wins engine scale, D-P3: the top rung IS the High tier)")


# --- C03: the five urgency tiers ----------------------------------------------


def check_tier_matrix(cfg, top_rungs: dict[str, int]) -> list[str]:
    errs: list[str] = []
    aliases = A.route_alias_entries(cfg)
    for suffix, (lane, priority, tier) in TIER_MATRIX_SNAPSHOT.items():
        entry = aliases.get(suffix)
        if entry is None:
            errs.append(f"tier alias route:{suffix} missing{_owed_by([suffix])}")
            continue
        params = entry.get("litellm_params") or {}
        got_lane = A.effort_lane(params.get("api_base"))
        if got_lane != lane:
            errs.append(f"tier alias route:{suffix} pins lane {got_lane!r}, table says {lane!r}")
        if "reasoning_effort" in params:
            errs.append(f"tier alias route:{suffix} authors reasoning_effort "
                        f"{params['reasoning_effort']!r} — tier rows carry NO effort byte (C03 AC5): "
                        "the lane default answers and a client variant overrides per request (S32)")
        got = (params.get("extra_body") or {}).get("priority") if isinstance(params.get("extra_body"), dict) else None
        want = top_rungs[lane] if tier <= 3 else 0
        if priority != want:
            errs.append(f"route:{suffix} SNAPSHOT rung {priority} is not Option A's rung for tier {tier} "
                        f"on the {lane} lane (live top rung {top_rungs[lane]}, else 0) — the ladder moved, "
                        "which is an owner act: re-pin this table through the test session")
        if got != want:
            errs.append(f"route:{suffix} extra_body.priority {got!r}, want {want} "
                        f"(tier {tier} on the {lane} lane under Option A/D-P12)")
    return errs


def test_c03_tier_rung_snapshot():
    """DESIGNED-RED until C03 lands the eight tier rows (chunks/C03.md AC1):
    alias → (lane, rung) as a SNAPSHOT, plus the no-effort byte law."""
    cfg = _cfg()
    rungs = A.lane_top_rungs()
    errs = check_tier_matrix(cfg, rungs)
    good = _matrix_cfg()
    assert not check_tier_matrix(good, rungs), f"the tier SNAPSHOT is unsatisfiable: {check_tier_matrix(good, rungs)}"
    bogus = _matrix_cfg()
    A.route_alias_entries(bogus)["interactive"]["litellm_params"]["extra_body"] = {"priority": 4}
    assert any("route:interactive " in e for e in check_tier_matrix(bogus, rungs)), \
        "teeth: rung 4 on route:interactive escaped — no live lane owns a 4 rung (Option A)"
    effored = _matrix_cfg()
    A.route_alias_entries(effored)["normal-q435"]["litellm_params"]["reasoning_effort"] = "low"
    assert any("reasoning_effort" in e and "normal-q435" in e for e in check_tier_matrix(effored, rungs)), \
        "teeth: an effort byte planted on a tier row escaped (C03 AC5)"
    assert not errs, f"C03 tier-rung SNAPSHOT failure (chunks/C03.md AC1/AC5): {errs}"


def check_frozen_tiers(cfg, top_rungs: dict[str, int]) -> list[str]:
    """Tiers 2 and 5 ride the landed names: (lane, rung, no effort byte), the
    rung cross-read live so a ladder move reddens here instead of quietly
    retargeting the tier onto a rung the lane no longer owns."""
    errs: list[str] = []
    aliases = A.route_alias_entries(cfg)
    for suffix, (lane, priority) in TIER_FROZEN_SNAPSHOT.items():
        entry = aliases.get(suffix)
        if entry is None:
            errs.append(f"route:{suffix} vanished — D-P13 keeps it as tier {TIER_WORDS.index(suffix) + 1}")
            continue
        params = entry.get("litellm_params") or {}
        if A.effort_lane(params.get("api_base")) != lane:
            errs.append(f"route:{suffix} left the {lane} lane (api_base {params.get('api_base')})")
        if params.get("reasoning_effort") is not None:
            errs.append(f"route:{suffix} gained an effort byte {params.get('reasoning_effort')!r} — "
                        "the frozen pair carries none")
        got = (params.get("extra_body") or {}).get("priority") if isinstance(params.get("extra_body"), dict) else None
        want = top_rungs[lane] if suffix == "urgent" else 0
        if priority != want or got != want:
            errs.append(f"route:{suffix} extra_body.priority {got!r}, frozen {priority} "
                        f"(live {lane} top rung {top_rungs[lane]} for tier 2, 0 for tier 5)")
    return errs


def test_c03_frozen_tier_bytes():
    """Tiers 2 and 5 reuse the landed names (D-P13): route:urgent / route:low
    stay the (lane, rung, no-effort) pair they ship today — the ledger proof
    this ticket moved no ladder byte."""
    cfg = _cfg()
    rungs = A.lane_top_rungs()
    errs = check_frozen_tiers(cfg, rungs)
    planted = copy.deepcopy(cfg)
    A.route_alias_entries(planted)["urgent"]["litellm_params"]["extra_body"] = {"priority": 5}
    assert any("route:urgent " in e for e in check_frozen_tiers(planted, rungs)), \
        "teeth: a rung move planted on the frozen route:urgent escaped"
    planted2 = copy.deepcopy(cfg)
    A.route_alias_entries(planted2)["low"]["litellm_params"]["reasoning_effort"] = "low"
    assert any("route:low " in e for e in check_frozen_tiers(planted2, rungs)), \
        "teeth: an effort byte planted on the frozen route:low escaped"
    assert not errs, f"C03 byte-freeze failure on route:urgent/route:low (chunks/C03.md AC1): {errs}"


def check_stamp_scope(cfg) -> list[str]:
    """extra_body.priority appears on the coord rows, the reconcile route and
    the ten tier aliases — nowhere else. The engine's unstamped 0 IS the Normal
    class, so an unlisted row that stamps silently assigns a tier (C03 Notes)."""
    errs: list[str] = []
    for e in A.model_list(cfg):
        params = e.get("litellm_params") or {}
        eb = params.get("extra_body")
        if not (isinstance(eb, dict) and "priority" in eb):
            continue
        m = re.match(r"^route[:-]([a-z0-9-]+)$", str(e.get("model_name")))
        suffix = m.group(1) if m else str(e.get("model_name"))
        if suffix not in STAMPED_SUFFIXES:
            errs.append(f"{e.get('model_name')}: stamps extra_body.priority {eb['priority']!r} — "
                        f"only {sorted(STAMPED_SUFFIXES)} may carry a stamp")
    return errs


def test_c03_priority_stamp_scope():
    """Stamp scope (chunks/C03.md AC2 + Notes): extra_body.priority appears on
    the coord rows, the reconcile route and the tier aliases — NOWHERE else.
    route:planning/code/research/explore/flash-local stay unstamped Normal.
    Designed-red only while a row that OWES a stamp is missing — that leg is
    test_c03_tier_rung_snapshot's, so this one holds green across C01/C02."""
    cfg = _cfg()
    errs = check_stamp_scope(cfg)
    planted = copy.deepcopy(cfg)
    A.route_alias_entries(planted)["research"]["litellm_params"]["extra_body"] = {"priority": 2}
    assert any("route:research" in e for e in check_stamp_scope(planted)), \
        "teeth: a priority stamp planted on route:research (a Normal row) escaped"
    planted2 = copy.deepcopy(cfg)
    planted2["model_list"].append({"model_name": "lane-cf205-plant",
                                   "litellm_params": {"model": "hosted_vllm/x",
                                                      "api_base": A.PASSTHROUGH_BASE,
                                                      "extra_body": {"priority": 7}}})
    assert any("lane-cf205-plant" in e for e in check_stamp_scope(planted2)), \
        "teeth: a stamp planted on a non-route row escaped the scope check"
    assert not errs, f"C03 stamp-scope failure: {errs}"


def check_tier_names(aliases: dict[str, dict]) -> list[str]:
    """Every tier word over both lanes present on the alias surface (chunks/
    C03.md Tests: derived from the word list, not recalled from the table)."""
    derived = set(TIER_WORDS) | {f"{w}-q435" for w in TIER_WORDS}
    return [f"tier alias route:{s} missing from the rendered alias surface{_owed_by([s])}"
            for s in sorted(derived - set(aliases))]


def test_c03_tier_name_completeness():
    """All five tier words exist for BOTH lanes, and the lib's authorized C03
    group is exactly the five words over both lanes minus the two landed names
    (so a lib edit that drops a tier word reddens here, not only downstream)."""
    derived = set(TIER_WORDS) | {f"{w}-q435" for w in TIER_WORDS}
    assert set(A.ROUTE_SUFFIXES_CF205_TIERS) == derived - set(TIER_FROZEN_SNAPSHOT), (
        f"the C03 suffix group must be the five words over both lanes minus the two landed names, "
        f"got {sorted(A.ROUTE_SUFFIXES_CF205_TIERS)}")
    cfg = _cfg()
    aliases = A.route_alias_entries(cfg)
    errs = check_tier_names(aliases)
    stripped = {k: v for k, v in aliases.items() if k != "high-q435"}
    assert any("high-q435" in e for e in check_tier_names(stripped)), \
        "teeth: dropping the q435 High tier escaped the completeness check"
    assert not errs, f"C03 tier completeness failure: {errs}"


def test_c03_no_composed_alias_names():
    """Non-composition regression (chunks/C03.md Tests, RESEARCH R2 §3): the
    grammar's two axes never concatenate into a model_name — LiteLLM aliases do
    not compose, and a `route:dev-hard-high` row is the 90-row explosion the
    plan rejected. The difficulty leg also never lands on a tier row.

    Amended by the owner ruling of 2026-12-12 (D-P32, chunks/C07.md): the ruled
    `route:<role>-<tier>` surface composes role+URGENCY at the role's BASE
    difficulty and is authorized as a set, so the suffix leg defers to
    ROUTE_SUFFIXES_CF205_ROLE_TIERS — authorized membership wins. Difficulty×tier
    concatenation stays the rejected class: the `-(easy|hard)-` middle leg and
    the 3-segment model_list leg are kept, and an UNAUTHORIZED composed name
    (a stray `route:coord-max`, a planted `route:coord-easy-urgent`) still
    reddens — the teeth below pin both sides of that boundary."""
    roles = {"coord", "dev", "test", "review", "deploy", "debug"}
    authorized = set(A.ROUTE_SUFFIXES_CF205_ROLE_TIERS)

    def unauth_composed(names):
        return [s for s in names
                if re.search(r"-(easy|hard)-", s)
                or (s not in authorized
                    and s.split("-")[-1] in TIER_WORDS and s.split("-")[0] in roles)]

    composed = unauth_composed(A.ROUTE_SUFFIXES)
    assert not composed, f"the authorized suffix set carries an UNAUTHORIZED composed role×tier name: {composed}"
    # Teeth on the amended leg: the D-P32 tuple is a BOUND set, not a blanket
    # exemption — `coord-urgent` (authorized) must pass, the 3-segment plants
    # must not. `coord-max` names no tier word, so the suffix leg cannot see
    # it; the model_list-side tooth below proves the alias-surface arm catches
    # that shape instead.
    leaked = unauth_composed(["coord-urgent", "dev-low", "coord-easy-urgent", "dev-hard-high"])
    assert leaked == ["coord-easy-urgent", "dev-hard-high"], (
        f"teeth: the amended suffix leg mis-graded the plant set: {leaked}")
    cfg = _cfg()
    names = [str(e.get("model_name")) for e in A.model_list(cfg)]
    bad = [n for n in names if re.search(r"[:-](easy|hard)[:-](low|normal|high|urgent|interactive)$", n)]
    assert not bad, f"concatenated alias rows in model_list: {bad}"
    planted = copy.deepcopy(cfg)
    planted["model_list"].append(_fabricated_alias("dev-hard-high", "long-context", "xhigh", 3))
    assert any("dev-hard-high" in e for e in check_alias_groups(planted)), \
        "teeth: the concatenated row route:dev-hard-high escaped the alias-surface arm"
    planted2 = copy.deepcopy(cfg)
    planted2["model_list"].append(_fabricated_alias("coord-max", "q435", "high", 2))
    assert any("coord-max" in e for e in check_alias_groups(planted2)), \
        "teeth: the unauthorized role×tier-shape row route:coord-max escaped — the D-P32 tuple is the only authorized composed set"


# --- C04: client-side effort variants -----------------------------------------


def _lane_of_alias_key(cfg, key: str):
    entry = next((e for e in A.model_list(cfg) if str(e.get("model_name")) == key), None)
    if entry is None:
        return None
    return A.effort_lane((entry.get("litellm_params") or {}).get("api_base"))


def check_catalog_variants(cfg, catalog: dict) -> list[str]:
    """The two axes compose CLIENT-side (D-P1): every cf-205 route row carries
    its lane's effort words + `off` as variants, each variant body is exactly
    `{reasoning_effort: <word>}`, and NO pre-cf-205 catalog row (route or trio)
    gains a variants key (ruling Q13/D-P22 — the trio census era stays intact)."""
    errs: list[str] = []
    sep = A.route_sep(cfg)
    if not sep:
        return ["no route alias surface in the rendered config — the variant law has no lane source"]
    added = (A.ROUTE_SUFFIXES_CF205_ROLES + A.ROUTE_SUFFIXES_CF205_TIERS
             + A.ROUTE_SUFFIXES_CF205_ROLE_TIERS)
    for suffix in added:
        key = f"route{sep}{suffix}"
        lane = _lane_of_alias_key(cfg, key)
        if lane is None:
            errs.append(f"{key}: not on the rendered alias surface{_owed_by([suffix])} (no lane to grade)")
            continue
        row = catalog.get(key)
        if row is None:
            errs.append(f"{key}: no catalog row (c1 parity is the set arbiter)")
            continue
        variants = row.get("variants")
        if not isinstance(variants, list) or not variants:
            errs.append(f"{key}: carries no variants list (the lane {lane} word set "
                        f"{list(A.variant_words(lane))} is how the difficulty/urgency axes compose)")
            continue
        want = set(A.variant_words(lane))
        got_ids = [str(v.get("id")) for v in variants if isinstance(v, dict)]
        if set(got_ids) != want or len(got_ids) != len(set(got_ids)):
            errs.append(f"{key}: variant ids {sorted(got_ids)} != the {lane} word set {sorted(want)}")
        for v in variants:
            if not isinstance(v, dict) or set(v) != {"id", "body"}:
                errs.append(f"{key}: variant {v!r} is not exactly {{id, body}}")
                continue
            body = v.get("body") or {}
            if set(body) != {"reasoning_effort"}:
                errs.append(f"{key} variant {v.get('id')!r}: body keys {sorted(body)} != ['reasoning_effort'] "
                            "(RESEARCH R1 Hop E wire shape — the top-level word is what radiance reads)")
            elif body["reasoning_effort"] != v["id"] or v["id"] not in want:
                errs.append(f"{key} variant {v.get('id')!r}: body.reasoning_effort {body.get('reasoning_effort')!r} "
                            f"is not the lane-legal word it names")
    for key, row in catalog.items():
        if key in {f"route{sep}{s}" for s in added}:
            continue
        if "variants" in row:
            errs.append(f"{key}: a pre-cf-205 catalog row carries variants — ruling Q13/D-P22 admits the "
                        "key on the 50 cf-205 route rows only (H6 grades the same scope on the diff)")
    return errs


def _fabricated_variant_case() -> tuple[dict, dict]:
    """(cfg, catalog) for a compliant slice: EVERY cf-205 alias rendered per the
    three SNAPSHOT tables, each with its lane's variant set, plus the legacy
    `route:planning` row and one q435 trio row — the two shapes the absence half
    of the law must keep out of the variants set."""
    rows = [_fabricated_alias(s, lane, effort, pri)
            for s, (lane, effort, pri) in ROLE_MATRIX_SNAPSHOT.items()]
    rows += [_fabricated_alias(s, lane, None, pri) for s, (lane, pri, _) in TIER_MATRIX_SNAPSHOT.items()]
    rows += [_fabricated_alias(s, lane, None, pri) for s, (lane, pri) in TIER_FROZEN_SNAPSHOT.items()]
    rows += [_fabricated_alias(s, lane, effort, pri)
             for s, (lane, effort, pri) in ROLE_TIER_MATRIX_SNAPSHOT.items()]
    rows.append(_fabricated_alias("planning", "long-context", "xhigh"))
    cfg = {"model_list": rows}
    catalog = {}
    for entry in rows:
        suffix = str(entry["model_name"]).split(":", 1)[1]
        lane = A.effort_lane(entry["litellm_params"]["api_base"])
        row = {"modelID": str(entry["model_name"]), "name": f"{suffix} route",
               "limit": {"context": 524288 if lane == "long-context" else 1048576}}
        if suffix in (set(A.ROUTE_SUFFIXES_CF205_ROLES) | set(A.ROUTE_SUFFIXES_CF205_TIERS)
                      | set(A.ROUTE_SUFFIXES_CF205_ROLE_TIERS)):
            row["variants"] = [{"id": w, "body": {"reasoning_effort": w}} for w in A.variant_words(lane)]
        catalog[str(entry["model_name"])] = row
    catalog["qwen4-35b-radiance-urgent"] = {"modelID": "qwen4-35b-radiance", "name": "q435 urgent trio",
                                            "limit": {"context": 1048576}, "body": {"priority": 2}}
    return cfg, catalog


def test_c04_catalog_variant_vocabulary():
    """DESIGNED-RED until C04 wires the variants (chunks/C04.md Tests): the
    per-lane word sets on the new rows only, the exact `{reasoning_effort}`
    body, and the trio/legacy rows untouched."""
    cfg = _cfg()
    errs = check_catalog_variants(cfg, A.catalog_gpu_models())
    fcfg, fcatalog = _fabricated_variant_case()
    assert not check_catalog_variants(fcfg, fcatalog), \
        f"the variant law cannot be satisfied as designed — the checker is broken: {check_catalog_variants(fcfg, fcatalog)}"
    foreign = dict(fcatalog)
    foreign["route:coord"] = dict(fcatalog["route:coord"],
                                  variants=[{"id": "medium", "body": {"reasoning_effort": "medium"}}])
    assert any("route:coord" in e for e in check_catalog_variants(fcfg, foreign)), \
        "teeth: a `medium` variant planted on a q435 row escaped — the vocabulary is disjoint (R1 §1)"
    trio = dict(fcatalog)
    trio["qwen4-35b-radiance-urgent"] = dict(fcatalog["qwen4-35b-radiance-urgent"],
                                             variants=[{"id": "low", "body": {"reasoning_effort": "low"}}])
    assert any("qwen4-35b-radiance-urgent" in e for e in check_catalog_variants(fcfg, trio)), \
        "teeth: variants planted on a trio row escaped (Q13/D-P22 admits new rows only)"
    stripped = dict(fcatalog)
    stripped["route:review"] = {k: v for k, v in fcatalog["route:review"].items() if k != "variants"}
    assert any("route:review" in e for e in check_catalog_variants(fcfg, stripped)), \
        "teeth: a new row stripped of its variants escaped"
    assert not errs, f"C04 variant-vocabulary failure (chunks/C04.md AC3): {errs}"


def test_c04_variant_presence_scope_is_catalog_wide():
    """The absence half of the same law, graded on the LIVE catalog alone: the
    gpu-ai rows carrying `variants` are exactly the cf-205 route rows — 26 since
    C04, 50 once C07's twins land — never a trio, never a legacy route row."""
    catalog = A.catalog_gpu_models()
    stray = sorted(k for k, row in catalog.items()
                   if "variants" in row and not str(row.get("modelID", "")).startswith("route:"))
    assert not stray, (f"non-route catalog rows carrying variants: {stray} — Q13/D-P22 admits the key on "
                       "the new route rows only")
    trios = A.catalog_trio_table()
    trio_keys = {k for rows in trios.values() for k in rows}
    touched = sorted(k for k in trio_keys if "variants" in catalog.get(k, {}))
    assert not touched, f"trio rows gained variants: {touched} — the 27/9 census era stays byte-untouched"


# --- C04/C05: the trio rule (chart alias == catalog row == doctrine row) ------

PM_SRC = A.REPO_ROOT / ".rulesync" / "skills" / "pipeline-models" / "SKILL.md"
DOCTRINE_ROW = re.compile(r"^\|\s*`(route:[a-z0-9-]+)`\s*\|(.*)$")
# The alias table's combination/class rows, in the shipped order. M1[AC4] of
# tests/pipeline-models/surface.sh requires 'Qwen Dense' and the hosted
# openrouter row inside one 600-char window, and the current span is 594 — a
# cf-205 row inserted BETWEEN them reddens the bare doctrine suite (measured
# 3736). Hence this placement law, enforced where the rows are graded.
DOCTRINE_DENSE_ANCHOR = "| `route:dense-local` |"
DOCTRINE_HOSTED_ANCHOR = "| (hosted) |"


def doctrine_alias_rows(text: str) -> dict[str, list[str]]:
    """alias -> the Resolves-to text of every table row naming it (a duplicate
    row is a doctrine drift the caller reports; the mirror is M6's problem)."""
    out: dict[str, list[str]] = {}
    for line in text.splitlines():
        m = DOCTRINE_ROW.match(line)
        if m:
            out.setdefault(m.group(1).split(":", 1)[1], []).append(m.group(2))
    return out


def check_doctrine_placement(text: str) -> list[str]:
    errs = []
    lines = text.splitlines()
    dense = next((i for i, l in enumerate(lines) if l.startswith(DOCTRINE_DENSE_ANCHOR)), None)
    hosted = next((i for i, l in enumerate(lines) if l.startswith(DOCTRINE_HOSTED_ANCHOR)), None)
    if dense is None or hosted is None or dense > hosted:
        return [f"the alias table's anchor rows moved (dense-local at {dense}, hosted at {hosted}) — "
                "M1[AC4]'s dense↔hosted co-location window has no home; re-anchor via the test session"]
    between = [str(i) for i, l in enumerate(lines)
               if DOCTRINE_ROW.match(l) and dense < i < hosted
               and DOCTRINE_ROW.match(l).group(1).split(":", 1)[1]
               in (set(A.ROUTE_SUFFIXES_CF205_ROLES) | set(A.ROUTE_SUFFIXES_CF205_TIERS)
                   | set(A.ROUTE_SUFFIXES_CF205_ROLE_TIERS))]
    if between:
        errs.append(f"{len(between)} cf-205 role/tier alias row(s) sit between `route:dense-local` and the "
                    "hosted row — that insertion reddens tests/pipeline-models/surface.sh M1[AC4] (the "
                    "600-char window is already at 594); land the new rows ABOVE route:dense-local or "
                    "AFTER the hosted row")
    return errs


def test_cf205_alias_trio_parity():
    """DESIGNED-RED until C04 (chunks/C04.md AC1/AC4, C05 task 5), red again for
    C07's 24 rows until chunks/C07.md lands: for each of the 50 cf-205 aliases
    the three surfaces agree — the chart alias row pins a lane, its catalog
    twin exists (c1's set arbiter), and the pipeline-models
    alias table names it EXACTLY ONCE resolving to that lane's RAW served id.
    A row pointing at `gpu-ai/route:*` is T1's flip, not this run's (c3 law)."""
    cfg = _cfg()
    aliases = A.route_alias_entries(cfg)
    catalog = A.catalog_route_rows()
    text = PM_SRC.read_text(encoding="utf8")
    rows = doctrine_alias_rows(text)
    errs: list[str] = []
    for suffix in (A.ROUTE_SUFFIXES_CF205_ROLES + A.ROUTE_SUFFIXES_CF205_TIERS
                   + A.ROUTE_SUFFIXES_CF205_ROLE_TIERS):
        entry = aliases.get(suffix)
        if entry is None:
            errs.append(f"route:{suffix} absent from the rendered alias surface{_owed_by([suffix])}")
            continue
        served = A.engine_id(entry)
        if f"route:{suffix}" not in catalog and f"route-{suffix}" not in catalog:
            errs.append(f"route:{suffix} has no catalog row (c1 parity)")
        hits = rows.get(suffix, [])
        if len(hits) != 1:
            errs.append(f"route:{suffix} appears {len(hits)}× in the alias table, want exactly 1 (C04 AC1)")
            continue
        rest = hits[0]
        if f"gpu-ai/{served}" not in rest:
            errs.append(f"route:{suffix} doctrine row does not name the lane it pins on the router "
                        f"(want gpu-ai/{served}): {rest[:90]!r}")
        if "gpu-ai/route:" in rest:
            errs.append(f"route:{suffix} resolves to a route: id — the flip is T1's (c3 law)")
    planted = text.replace("| `route:coord` | `gpu-ai/qwen4-35b-radiance`",
                           "| `route:coord` | `gpu-ai/route:planning`", 1)
    if planted != text:
        prows = doctrine_alias_rows(planted)
        assert prows.get("coord") and "gpu-ai/route:" in prows["coord"][0], \
            "teeth harness: the flipped-row plant did not land"
    dense_line = next(l for l in text.splitlines() if l.startswith(DOCTRINE_DENSE_ANCHOR))
    misfiled = text.replace(dense_line, dense_line + "\n"
                            + "| `route:coord` | `gpu-ai/qwen4-35b-radiance` → fail loud | misplaced plant |", 1)
    assert any("route:dense-local" in e for e in check_doctrine_placement(misfiled)), \
        "teeth: a cf-205 row filed between route:dense-local and the hosted row escaped the placement law"
    errs += check_doctrine_placement(text)
    assert not errs, f"cf-205 trio-rule parity failure: {errs}"


# --- C07: the role×tier composed matrix (owner ruling D-P32, chunks/C07.md) ----
#
# The urgency leg at each role's BASE difficulty. Deliberately its own SNAPSHOT
# dict, not extra cells of ROLE_MATRIX_SNAPSHOT: `check_role_matrix` and
# `test_c02_coord_priority_is_the_live_top_rung` iterate that table's exact keys,
# and the 24 C07 keys must never enter them (chunks/C07.md Tests-6).
#
# Each row copies its role's BASE-row lane + effort byte exactly — coord high,
# dev/review OMIT (the base rows carry no effort byte and the lane default
# stands), test/deploy/debug xhigh — with `extra_body.priority` at the Option-A
# rung for the tier, the explicit 0s STAMPED (the landed route:normal idiom).
# The KNOWN ACCEPTED LIMIT (owner-accepted, D-P32): a composed DIFFICULTY+tier
# request rides the base row's lane — the client effort-variant override works
# through LiteLLM, a lane-switch does not.
ROLE_TIER_MATRIX_SNAPSHOT: dict[str, tuple[str, str | None, int]] = {
    "coord-interactive":  ("q435", "high", 2),
    "coord-urgent":       ("q435", "high", 2),
    "coord-normal":       ("q435", "high", 0),
    "coord-low":          ("q435", "high", 0),
    "dev-interactive":    ("long-context", None, 3),
    "dev-urgent":         ("long-context", None, 3),
    "dev-high":           ("long-context", None, 3),
    "dev-low":            ("long-context", None, 0),
    "test-interactive":   ("q435", "xhigh", 2),
    "test-urgent":        ("q435", "xhigh", 2),
    "test-high":          ("q435", "xhigh", 2),
    "test-low":           ("q435", "xhigh", 0),
    "review-interactive": ("long-context", None, 3),
    "review-urgent":      ("long-context", None, 3),
    "review-high":        ("long-context", None, 3),
    "review-low":         ("long-context", None, 0),
    "deploy-interactive": ("q435", "xhigh", 2),
    "deploy-urgent":      ("q435", "xhigh", 2),
    "deploy-high":        ("q435", "xhigh", 2),
    "deploy-low":         ("q435", "xhigh", 0),
    "debug-interactive":  ("q435", "xhigh", 2),
    "debug-urgent":       ("q435", "xhigh", 2),
    "debug-high":         ("q435", "xhigh", 2),
    "debug-low":          ("q435", "xhigh", 0),
}


def check_role_tier_matrix(cfg, top_rungs: dict[str, int]) -> list[str]:
    """The 24 composed rows as bytes: lane == the role's BASE lane, effort ==
    the base-row byte (or the same omission), priority == Option A's rung for
    the tier. The rung is DERIVED live per the C03 tier-arm pattern — tiers
    1/2/3 ride the lane's live top rung, 4/5 the stamped 0 — so a ladder move
    reddens here on the SNAPSHOT-vs-live disagreement instead of letting the
    table age into folklore. (_priority_cell is the wrong shape here: it grades
    every wanted cell against the live TOP rung; half of these cells want 0.)"""
    errs: list[str] = []
    aliases = A.route_alias_entries(cfg)
    for suffix, (lane, effort, priority) in ROLE_TIER_MATRIX_SNAPSHOT.items():
        tier = suffix.rsplit("-", 1)[1]
        want = top_rungs[lane] if TIER_WORDS.index(tier) < 3 else 0
        if priority != want:
            errs.append(f"route:{suffix} SNAPSHOT rung {priority} is not Option A's rung for tier {tier} "
                        f"on the {lane} lane (live top rung {top_rungs[lane]}, else 0) — the ladder moved, "
                        "which is an owner act: re-pin this table through the test session")
        entry = aliases.get(suffix)
        if entry is None:
            errs.append(f"route:{suffix} missing{_owed_by([suffix])}")
            continue
        params = entry.get("litellm_params") or {}
        got_lane = A.effort_lane(params.get("api_base"))
        if got_lane != lane:
            errs.append(f"route:{suffix} pins lane {got_lane!r}, the C07 matrix says {lane!r} — the row "
                        f"rides its role's BASE lane (api_base {params.get('api_base')})")
        got_effort = params.get("reasoning_effort")
        if got_effort != effort:
            errs.append(f"route:{suffix} reasoning_effort {got_effort!r}, base-row byte {effort!r}"
                        + (" — the omission IS the matrix cell: the dev/review bases carry no effort "
                           "and the composed copy keeps it (lane default answers, D-P11 idiom)"
                           if effort is None else ""))
        eb = params.get("extra_body")
        got_pri = eb.get("priority") if isinstance(eb, dict) else None
        if got_pri != want:
            errs.append(f"route:{suffix} extra_body.priority {got_pri!r}, want {want} (tier {tier} on the "
                        f"{lane} lane under Option A/D-P12; a 0 rung is STAMPED, the landed route:normal idiom)")
    return errs


def check_role_tier_fallbacks(cfg) -> list[str]:
    """D15 chain duty (chunks/C07.md AC2): each composed row rendered on the
    524288 rung — the eight dev/review rows — carries exactly one
    `context_window_fallbacks` entry hopping to route:large-context; a q435 row
    is terminal on the 1048576 rung and takes none (a terminal-rung entry is
    itself the AC4 error class test_fallback_chain grades)."""
    rs = cfg.get("router_settings") or {}
    chain = A.normalize_fallbacks(rs)
    if "__shape__" in chain:
        return [f"context_window_fallbacks shape broken (C07 leg): {chain['__shape__']}"]
    sep = A.route_sep(cfg) or ":"
    target = f"route{sep}large-context"
    errs = []
    for suffix, (lane, _effort, _priority) in ROLE_TIER_MATRIX_SNAPSHOT.items():
        src = f"route{sep}{suffix}"
        want = [target] if lane == "long-context" else None
        got = chain.get(src)
        if want is not None and got != want:
            errs.append(f"{src}: D15 entry {got!r}, want {want} — the row renders on the 524288 rung "
                        "(chunks/C07.md AC2: dev×4 + review×4 entries)")
        elif want is None and got is not None:
            errs.append(f"{src}: carries fallback {got!r} — the q435 rung is terminal, AC2 admits no entry")
    return errs


def _role_tier_cfg() -> dict:
    """A config whose C07 slice is cell-perfect: the 24 rows built per the
    SNAPSHOT plus exactly the eight D15 entries the long-context rows owe."""
    rows = [_fabricated_alias(s, lane, effort, pri)
            for s, (lane, effort, pri) in ROLE_TIER_MATRIX_SNAPSHOT.items()]
    chain = [{f"route:{s}": ["route:large-context"]}
             for s, (lane, _e, _p) in ROLE_TIER_MATRIX_SNAPSHOT.items() if lane == "long-context"]
    return {"model_list": rows, "router_settings": {"context_window_fallbacks": chain}}


def test_c07_role_tier_matrix_snapshot():
    """DESIGNED-RED until C07 lands the 24 composed rows (chunks/C07.md AC1/AC2,
    owner ruling D-P32): lane / effort-or-omission / stamped Option-A priority
    read as bytes against the rendered config, plus the 8 D15 entries and the
    16 terminal-rung refusals graded on the rendered router_settings."""
    cfg = _cfg()
    rungs = A.lane_top_rungs()
    errs = check_role_tier_matrix(cfg, rungs) + check_role_tier_fallbacks(cfg)
    good = _role_tier_cfg()
    assert not check_role_tier_matrix(good, rungs), \
        f"the C07 SNAPSHOT cannot be satisfied by a matching config — the checker is broken: {check_role_tier_matrix(good, rungs)}"
    assert not check_role_tier_fallbacks(good), \
        f"the D15 slice cannot be satisfied as designed — the checker is broken: {check_role_tier_fallbacks(good)}"
    flipped = _role_tier_cfg()
    A.route_alias_entries(flipped)["test-high"]["litellm_params"]["extra_body"] = {"priority": 4}
    assert any("route:test-high" in e and "priority 4" in e for e in check_role_tier_matrix(flipped, rungs)), \
        "teeth: a rung-4 plant on route:test-high escaped — no live lane owns a 4 rung (Option A)"
    effored = _role_tier_cfg()
    A.route_alias_entries(effored)["dev-high"]["litellm_params"]["reasoning_effort"] = "xhigh"
    assert any("route:dev-high" in e for e in check_role_tier_matrix(effored, rungs)), \
        "teeth: an effort byte planted on a dev row escaped — the base-row byte is the OMIT (D-P32)"
    dropped = _role_tier_cfg()
    A.route_alias_entries(dropped)["coord-urgent"]["litellm_params"].pop("reasoning_effort")
    assert any("route:coord-urgent" in e for e in check_role_tier_matrix(dropped, rungs)), \
        "teeth: a dropped effort byte on a coord row escaped — composed rows copy the base byte exactly"
    nofb = _role_tier_cfg()
    nofb["router_settings"]["context_window_fallbacks"] = [
        e for e in nofb["router_settings"]["context_window_fallbacks"] if "route:review-high" not in e]
    assert any("route:review-high" in e for e in check_role_tier_fallbacks(nofb)), \
        "teeth: a missing D15 entry for a 524288-rung composed row escaped (chunks/C07.md AC2)"
    terminal = _role_tier_cfg()
    terminal["router_settings"]["context_window_fallbacks"].append(
        {"route:test-high": ["route:large-context"]})
    assert any("route:test-high" in e for e in check_role_tier_fallbacks(terminal)), \
        "teeth: a fallback entry planted on a terminal q435 composed row escaped (AC2: q435 rows take none)"
    assert not errs, f"C07 role×tier SNAPSHOT failure (chunks/C07.md AC1/AC2): {errs}"

