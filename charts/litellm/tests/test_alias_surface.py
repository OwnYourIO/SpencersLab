# C02 config-behaviour contract, part 1 — alias surface (chunks/C02.md
# AC1/AC3/AC5/AC6/AC7). Route aliases, lane deployments, passthrough group,
# per-role thinking budgets, class rungs, the metrics posture.
#
# cf-205 (2026-12-11, agent-test) extends this file with the urgency + model
# matrix contracts of chunks/C01..C04: the per-lane effort-vocabulary guard,
# the role×difficulty and tier SNAPSHOT tables, the priority stamp scope, the
# client-side variant law and the chart↔catalog↔doctrine trio check. The C07
# wave-7 addendum (2026-12-12, owner ruling D-P32) adds the role×tier
# composed-matrix SNAPSHOT of chunks/C07.md. The C09 wave-9 addendum
# (2026-12-13, owner ruling D-P34) rewrites the whole cf-205 era to the 70-row
# grammar: the standalone-tier arms retire with their rows, the SNAPSHOTs grow
# to 30 base/difficulty + 40 tier cells, the stamp scope becomes a RULE, and a
# keep/remove/add ledger arm grades the 44/16/26 restructure. The C10 wave-10
# addendum (2026-12-13, owner directive 5 of the 3rd reopen, D-P34) lands the
# CATALOG side: the folded-bases variants cell C09 delegated is pinned (all 70
# twins carry the lane word set) and the pick block is graded as the owner's
# ordered name ledger. Its arms are `test_c0N_*`/`test_c1N_*`/`test_cf205_*`
# and each names the chunk that turns it green.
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


# --- AD-441 C01: the alias map is the 4 trio keys only -----------------------
# The 77 route:* alias surface is retired with the rows (Q-V1); what
# remains client-addressable through model_group_alias is the 4 raw
# served-id trio renames, each targeting a lane row. The tier surface
# itself (Small/Medium/Large/Experiment) is graded by
# test_ad441_tier_surface.py.


def check_tier_alias_map(cfg) -> list[str]:
    errs = []
    alias = A.alias_map(cfg)
    want = {"qwen3.8-flash-next-tp1": "lane:flash-tp1-524k",
            "qwen3.8-flash-next-tp2": "lane:flash-tp2-524k",
            "swift-qwen4-35b-tp1": "lane:swift-tp1-1m",
            "swift-qwen4-35b-tp2": "lane:swift-tp2-1m"}
    if alias != want:
        errs.append(f"model_group_alias is {alias}, want exactly the 4 trio keys {want}")
    groups = set(A.group_names(cfg))
    for key, target in alias.items():
        if target not in groups:
            errs.append(f"alias {key} targets {target!r}, which is no group (dangling)")
    if any(str(k).startswith("route:") for k in alias):
        errs.append("route:* alias keys survive — the 77 route rows are retired (AD-441)")
    return errs


def check_lane_groups(cfg, lane_hosts, rungs) -> list[str]:
    """Lane deployments: one per gpu-radiance* release (hosts derived from the
    gpu charts: keys, the appName law), engine ids = the catalog wire ids,
    per-deployment timeouts >= 7200 (D10)."""
    errs = []
    lanes = A.lane_entries(cfg)
    if len(lanes) < 7:
        errs.append(f"only {len(lanes)} lane deployments (>=7 expected, one per gpu-radiance* release)")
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
    """AC3, re-pinned by AD-441 C01: every radiance-host row (lane rows
    and the local tier members on lane hosts) declares
    model_info.max_input_tokens equal to its engine's rung — the live
    catalog (limit.context) overlaid by the owner-ruled serve rungs
    (A.LANE_RUNG_RULINGS). Cloud members (openrouter api_bases) carry
    no window and sit outside the rung law (Q-V2).
    [Round-8, dated: the read keys on the hosted_vllm wire id, not the
    host spelling — the rung law is per engine, and the host-spelling
    law is graded separately (test_ac1_lane_deployments_and_hosts).
    Bare rows carry no model_info and sit outside the rung law.]"""
    errs = []
    for e in A.model_list(cfg):
        if not str((e.get("litellm_params") or {}).get("model", "")).startswith("hosted_vllm/"):
            continue  # cloud and bare rows sit outside the chat rungs
        if not isinstance(e.get("model_info"), dict):
            continue  # bare rows carry no window to grade
        want = rungs.get(A.engine_id(e))
        if want is None:
            errs.append(f"{e.get('model_name')}: engine {A.engine_id(e)} not in the "
                        "catalog trio table — rung source missing")
            continue
        got = (e.get("model_info") or {}).get("max_input_tokens")
        if got != want:
            errs.append(f"{e.get('model_name')}: max_input_tokens {got} != rung {want} "
                        f"for engine {A.engine_id(e)}")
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
# pin is v1.113.4 since the cf-205 wave-8 main-sync re-pin (v1.113.2 at AM-25) —
# patch series, tables unchanged per upstream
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


def check_no_priority_stamps(cfg) -> list[str]:
    """AD-441 C01: the tier surface carries no extra_body.priority —
    the per-role urgency stamps rode the 77 route:* rows and die with
    them. Any priority byte on a surviving row is a resurrection."""
    errs = []
    for e in A.model_list(cfg):
        eb = (e.get("litellm_params") or {}).get("extra_body")
        if isinstance(eb, dict) and "priority" in eb:
            errs.append(f"{e.get('model_name')} carries extra_body.priority {eb['priority']!r} — "
                        "priority addressing retired with the route rows")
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


LANE_ROW_COUNT = 9   # [AD-437 C06, dated: 5 -> 7 — the two parked glimmer releases
                     # (lane:glimmer-q4-tp2-1m, lane:glimmer-q8-tp2-1m) join the
                     # radiance-only census (read from the shipped values). Era
                     # history: 9 -> 11 (cf-255 Swift PAIR) -> 13 (AD-401 breakouts)
                     # -> 5 (the AD-437 C05 prune) -> 7 (the C06 glimmer pair)
                     # -> 8 (AD-519: the parked spellbreak lane row, unbuilt-pack
                     # PLACEHOLDER wiring) -> 9 (AD-537, dated 2026-12-30: the
                     # parked swift-spellbreak child lane row, colon wire id
                     # authored pending the router pass-through probe leg).]
                     # one lane deployment per gpu-radiance* release (EXPLORE §1 roster; names lane-*
                     # until C08, lane:* pipes after, + the cf-255 dash pair — 11 since main
                     # 8a8a846b7, rename-invariant through C13's three-slot era)
# [2026-12-12 cf-255, dated: 9 -> 11 — the Swift PAIR (lane-swift + lane-swift-tp2)
# joins the radiance-only census with C02; the census counts derive from this
# constant + the authorized route-suffix set, so the two new lane rows ride it.]
# [AD-401, dated 2026-12-21: 11 -> 13 — the two breakout lanes (lane:nemo-tp2-262k,
# lane:flash-swift-tp2-262k) join with C02/C04; their engines are outside the
# catalog trio table by design (no provider rows), the SNAPSHOT carries them as
# AD401_LANE_ENGINES.]


def check_radiance_only(cfg) -> list[str]:
    """D42a radiance-only truth, re-pinned by AD-441 C01 and AD-437
    C26/C29/C30/C31, by AD-503 C03 (dated 2026-12-25), and by AD-537
    (dated 2026-12-30): the router serves exactly the 32-row surface —
    the AD-441 18 (7 lane rows, Small ×1, Medium ×3, Large ×1,
    Experiment ×2, vision, 3 sanctioned bare rows) plus the AD-519
    spellbreak lane row (the 8th lane) and AD-519 C07's Medium
    order-4 seat for that lane, the four fleet bare rows, the
    Listen/Speak/Embedding groups, the single Quick row, the AD-537
    swift-spellbreak child lane row (the 9th lane) and the AD-537
    Uncensored pair — with ZERO route:* rows and no
    llama-swap-upstream rows beyond the sanctioned embedding/whisper
    identities. The census counts unique names as 27 (32 rows minus
    the three extra Medium members, the one extra Experiment member
    and the one extra Speak member) and rows as 32."""
    errs = []
    ml = A.model_list(cfg)
    sanctioned = lambda e: (A.is_c04_embedding(e) or A.is_ad403_whisper(e)
                            or A.is_c05_vision_row(e) or A.is_c05_experiment_row(e)
                            or A.is_c26_fleet_bare_row(e)
                            or A.is_c31_tier_group_row(e))
    if any(A.is_passthrough(e) and not sanctioned(e) for e in ml):
        errs.append(f"passthrough rows back: {sorted(str(e.get('model_name')) for e in ml if A.is_passthrough(e) and not sanctioned(e))} "
                    "— D42a RETIRED the gpu-llama-swap passthrough (router is radiance-only)")
    if any(A.PASSTHROUGH_BASE in str((e.get("litellm_params") or {}).get("api_base", ""))
           and not sanctioned(e) for e in ml):
        errs.append("a llama-swap api_base row survived D42a — no router row may address gpu-llama-swap")
    names = [str(e.get("model_name")) for e in ml]
    lanes = sorted(n for n in names if A.is_lane_name(n))
    routes = sorted(n for n in names if n.startswith("route:"))
    if routes:
        errs.append(f"route:* rows survive: {routes} — the 77 route rows are retired (AD-441)")
    want_counts = {"Small": 1, "Quick": 1, "Medium": 4, "Large": 1, "Experiment": 2, "vision": 1,
                   "qwen3-embedding-0.6b": 1, "whisper-large-v3": 1, "swift-spellbreaker-q6k": 1,
                   "qwen3-asr-1.7b": 1, "ming3-tts-0.5b": 1, "qwen3-embedding-4b": 1,
                   "breeze-tts-2": 1, "Listen": 1, "Speak": 2, "Embedding": 1,
                   # AD-537 (dated 2026-12-30): the Uncensored pair — each a
                   # single-member owner-facing group; multi-membering either
                   # one would re-rule the sanctioned-duplicate set (plan Q2).
                   "Small Uncensored": 1, "Medium Uncensored": 1}
    for name, want in want_counts.items():
        if names.count(name) != want:
            errs.append(f"{name} ×{names.count(name)}, want ×{want} (AD-441+C26/C31+AD-503 C03 27-row census)")
    if len(ml) != 32 or len(set(names)) != 27:
        errs.append(f"model_list is {len(ml)} rows / {len(set(names))} unique, want the "
                    "32-row / 27-unique radiance-only census (9 lanes + 5 tiers incl. Quick + "
                    "the AD-537 Uncensored pair + vision + 7 bare rows + "
                    "Listen/Speak/Embedding groups)")
    if len(lanes) != LANE_ROW_COUNT or len(set(lanes)) != LANE_ROW_COUNT:
        errs.append(f"lane rows are {sorted(set(lanes))} — want the {LANE_ROW_COUNT} lane groups")
    return errs


def test_radiance_only_d42a():
    """RETIREMENT of test_passthrough_group at AM-25 (D42a, a1ca26e5e): the
    passthrough census inverted — ZERO llama-swap rows now, and the radiance
    census is exact. The old arm's name and law live on as history in the
    TEST_SPEC ledger. cf-205 grew the authorized route surface from 10 to 60
    (chunks/C02.md + C03.md + C07.md) and the D-P34 restructure (C09) rewrote
    it to the 70-row grammar, so the census counts derive from the lib's
    suffix set; until the newest chunk lands the row is designed-red and the
    message names the chunk that owes the rows."""
    cfg = _cfg()
    errs = check_radiance_only(cfg)
    assert not errs, f"D42a radiance-only failure: {errs}"
    # Teeth: plant a whisper-large-v3 passthrough row back — the exact retired
    # shape, and deliberately NOT the AD-403 sanctioned identity (the carve-out
    # keys on the full `openai/whisper-large-v3` wire id, so this
    # `custom_openai/` variant under the same name still reddens census AND
    # class).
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
    """AD-441 re-pin: the alias surface is the 4 trio keys only. Teeth:
    dropping one alias key reddens the same checker."""
    cfg = _cfg()
    errs = check_tier_alias_map(cfg)
    assert not errs, f"AC1 alias-surface failure (AD-441 trio-only): {errs}"
    planted = copy.deepcopy(cfg)
    planted["router_settings"]["model_group_alias"].pop("swift-qwen4-35b-tp1")
    assert any("swift-qwen4-35b-tp1" in e for e in check_tier_alias_map(planted)), \
        "teeth: dropping a trio alias did not redden the alias checker — vacuous"


def _gpu_lane_hosts() -> set[str]:
    """The lane host set is DERIVED from the gpu charts: keys (appName law:
    serviceName gpu + key radiance-x renders Service gpu-radiance-x; a drift
    here silently re-routes, EXPLORE §2)."""
    import yaml
    charts = (yaml.safe_load((A.REPO_ROOT / "services/gpu/prod/values.yaml").read_text()) or {}).get("charts") or {}
    return {f"http://gpu-{k}.default.svc.cluster.local:8000/v1" for k in charts if k.startswith("radiance")}


def test_ac1_lane_deployments_and_hosts():
    lane_hosts = _gpu_lane_hosts()
    assert "http://gpu-radiance-flash-tp2.default.svc.cluster.local:8000/v1" in lane_hosts, "lane-host derivation broke (charts: keys moved shape)"
    cfg = _cfg()
    errs = check_lane_groups(cfg, lane_hosts, A.lane_context_rungs())
    assert not errs, f"AC1 lane-surface failure (C02; hosts/ids read from the repo, EXPLORE §2 drift law): {errs}"
    planted = copy.deepcopy(cfg)
    lanes = [e for e in planted["model_list"] if A.is_lane_name(str(e.get("model_name", "")))
             and A.LANE_HOST_RE.match(str((e.get("litellm_params") or {}).get("api_base", "")))]
    assert lanes, "teeth impossible pre-C02 — main arm above is already red"
    lanes[0]["litellm_params"]["timeout"] = 600
    assert check_lane_groups(planted, lane_hosts, A.lane_context_rungs()), "teeth: a planted 600s timeout escaped the D10 checker"


# [2026-12-12 cf-255 C02, dated: the STOCK Swift Qwen4-35B-A3B IQ4R PAIR's two
# lane rows + aliases, pinned EXPLICITLY (the derived checkers above cover the
# host/rung/reachability shape generically; this leg pins the pair's own bytes —
# wire ids, direct api_base, the 1048576 terminal rung, the alias mappings). The
# owner's 1M-on-both ruling puts BOTH rows at the 1048576 terminal rung, so NEITHER
# takes a context_window_fallbacks hop (the test_fallback_chain terminal arm owns
# that half). cf-205 C13 re-pin (D-P38/D-P39): the pair's names enter the three-slot
# grammar as `lane:swift-tp1-1m`/`lane:swift-tp2-1m` — keys and engines unchanged,
# only the row names move, which is why this pin stays spelled out: cf-255's rows sat
# outside every earlier rename table and the pair's bytes are its owner's ruling.]
SWIFT_PAIR_ROWS = {
    # [AD-437 C05, dated: the cascade targets — the TP1 leg's wire id + host
    # moved with the served-id cascade (read from the shipped render).]
    "lane:swift-tp1-1m": {
        "model": "hosted_vllm/swift-qwen4-35b-tp1",
        "api_base": "http://gpu-radiance-swift-tp1.default.svc.cluster.local:8000/v1",
    },
    "lane:swift-tp2-1m": {
        "model": "hosted_vllm/swift-qwen4-35b-tp2",
        "api_base": "http://gpu-radiance-swift-tp2.default.svc.cluster.local:8000/v1",
    },
}
SWIFT_PAIR_ALIASES = {
    "swift-qwen4-35b-tp1": "lane:swift-tp1-1m",
    "swift-qwen4-35b-tp2": "lane:swift-tp2-1m",
}
SWIFT_TERMINAL_RUNG = 1048576


def test_c02_swift_pair_lane_rows_and_aliases():
    """cf-255 C02: both Swift lane rows render with the exact litellm_params +
    model_info (hosted_vllm wire id, DIRECT api_base :8000/v1 — never the
    llama-swap router, EXPLORE §9), the 7200 D10 timeout pair, the 1048576 terminal
    rung and supports_reasoning; and both public-id aliases resolve to their lane
    (the D37 grammar beside the q435 pair). Re-snapped into the three-slot grammar by
    cf-205 C13: designed-red naming C13 until the lane renames land."""
    cfg = _cfg()
    lanes = A.lane_entries(cfg)
    aliases = A.alias_map(cfg)
    for name, want in SWIFT_PAIR_ROWS.items():
        entry = lanes.get(name)
        assert entry is not None, (
            f"cf-255 C02: lane row {name!r} absent from the rendered model_list — "
            "the Swift pair is unroutable; designed-red naming the cf-205 C13 rename")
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
    """AC3 (AD-441 re-pin): every radiance-host row renders its engine's
    rung. Teeth: a stale 262144 plant on a lane row and on a Medium
    member each redden the same checker."""
    cfg = _cfg()
    rungs = A.lane_row_rungs()
    assert rungs, "rung map empty — catalog trio reader broken"
    errs = check_rungs(cfg, rungs)
    for name in ("lane:flash-tp1-524k",):
        planted = copy.deepcopy(cfg)
        for e in A.model_list(planted):
            if str(e.get("model_name")) == name:
                e.setdefault("model_info", {})["max_input_tokens"] = 262144
        assert any(name in e for e in check_rungs(planted, rungs)), \
            f"teeth: the stale 262144 plant on {name} escaped the rung checker"
    planted = copy.deepcopy(cfg)
    planted_flag = False
    for e in A.model_list(planted):
        if str(e.get("model_name")) == "Medium" and (e.get("model_info") or {}).get("id") == "medium-flash-tp2":
            e["model_info"]["max_input_tokens"] = 131072
            planted_flag = True
    assert planted_flag, "teeth harness: no Medium member — C01's tier surface has not landed"
    assert any("medium-flash-tp2" in e or "Medium" in e for e in check_rungs(planted, rungs)), \
        "teeth: a planted wrong rung on a Medium member escaped the checker"
    assert not errs, f"AC3 rung failure (lane rows + tier members, catalog-sourced): {errs}"


def test_ac5_reasoning_effort_placement():
    cfg = _cfg()
    errs = check_reasoning_placement(cfg)
    assert not errs, f"AC5 failure: {errs}"
    planted = copy.deepcopy(cfg)
    e = planted["model_list"][0]
    e.setdefault("model_info", {})["default_reasoning_effort"] = "high"
    assert any("default_reasoning_effort" in x for x in check_reasoning_placement(planted)), "teeth vacuous"
    planted2 = copy.deepcopy(cfg)
    planted2["model_list"][0].setdefault("model_info", {})["reasoning_effort"] = "high"
    assert any("outside litellm_params" in x for x in check_reasoning_placement(planted2)), "teeth vacuous"


def check_no_effort_bytes(cfg) -> list[str]:
    """AD-441 C01, re-pinned by the follow-up and by AD-503 C03 (dated
    2026-12-25): no surviving row carries a litellm_params.
    reasoning_effort byte except the single Quick row, which must carry
    exactly "none" (the ruled default-off byte on a single-member group
    — no failover member can miss it). That key is a per-deployment
    default and would mislead on failover elsewhere; the follow-up
    declares model_info.reasoning_effort_levels instead (checked
    separately below)."""
    errs = []
    for e in A.model_list(cfg):
        effort = (e.get("litellm_params") or {}).get("reasoning_effort")
        if effort is not None and not (str(e.get("model_name")) == "Quick" and effort == "none"):
            errs.append(f"{e.get('model_name')} carries a reasoning_effort byte — "
                        "the tier surface ships none (lane defaults answer; "
                        "AD-503 C03 carve-out: Quick only, value exactly \"none\")")
    return errs


def test_ac5_no_reasoning_effort_bytes():
    cfg = _cfg()
    errs = check_no_effort_bytes(cfg)
    assert not errs, f"AC5 failure (AD-441 no-effort law, AD-503 C03 Quick carve-out): {errs}"
    planted = copy.deepcopy(cfg)
    for e in A.model_list(planted):
        if str(e.get("model_name")) == "Medium":
            e["litellm_params"]["reasoning_effort"] = "xhigh"
            break
    assert any("Medium" in e for e in check_no_effort_bytes(planted)), \
        "teeth: a planted reasoning_effort on a Medium member escaped"
    # AD-503 C03 carve-out teeth, proven on synthetic configs so they
    # bite whether or not the Quick row has landed yet: Quick="none"
    # passes, Quick="high" reddens, any other row reddens.
    quick_none = {"model_list": [
        {"model_name": "Quick", "litellm_params": {"reasoning_effort": "none"}},
        {"model_name": "Small", "litellm_params": {}}]}
    assert not check_no_effort_bytes(quick_none), \
        "teeth: a Quick row with reasoning_effort=\"none\" must pass the carve-out"
    quick_high = {"model_list": [
        {"model_name": "Quick", "litellm_params": {"reasoning_effort": "high"}}]}
    assert any("Quick" in e for e in check_no_effort_bytes(quick_high)), \
        "teeth: a Quick row with reasoning_effort=\"high\" escaped the carve-out"
    other_none = {"model_list": [
        {"model_name": "Small", "litellm_params": {"reasoning_effort": "none"}}]}
    assert any("Small" in e for e in check_no_effort_bytes(other_none)), \
        "teeth: a non-Quick row with reasoning_effort=\"none\" escaped the carve-out"


def test_ac5_reasoning_effort_levels_declared():
    """AD-441 follow-up (D23 lifted for local members): the rendered
    config declares reasoning_effort_levels on exactly the 19
    reasoning rows (15 + AD-503 C03 Quick + the AD-537 runtime-adapter
    trio) and no params default
    anywhere except Quick="none". Teeth: a planted
    wrong level and a planted level on a bare row redden the shared
    checker."""
    cfg = _cfg()
    assert not A.check_reasoning_effort_levels(cfg), \
        f"AC5 level failure: {A.check_reasoning_effort_levels(cfg)}"
    planted = copy.deepcopy(cfg)
    for e in A.model_list(planted):
        if str(e.get("model_name")) == "vision":
            e["model_info"]["reasoning_effort_levels"] = ["none", "low", "medium", "xhigh"]
            break
    assert any("vision" in err for err in A.check_reasoning_effort_levels(planted)), \
        "teeth: a planted wrong level on vision escaped the checker"
    planted2 = copy.deepcopy(cfg)
    for e in A.model_list(planted2):
        if str(e.get("model_name")) == "swift-spellbreaker-q6k":
            e["model_info"] = {"reasoning_effort_levels": ["none"]}
            break
    assert any("spellbreaker" in err for err in A.check_reasoning_effort_levels(planted2)), \
        "teeth: a planted level on a bare row escaped the checker"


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
    family (source digs at the v1.113.0 tag; pin v1.113.4 since the cf-205
    wave-8 main-sync re-pin, tables unchanged per upstream release notes), and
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


def test_ac7_no_priority_stamps():
    """AD-441 re-pin: the extra_body.priority ladder rode the 77
    route:* rows and dies with them — no surviving row carries one."""
    cfg = _cfg()
    errs = check_no_priority_stamps(cfg)
    assert not errs, f"AC7 failure (priority stamps retired): {errs}"
    planted = copy.deepcopy(cfg)
    for e in A.model_list(planted):
        if str(e.get("model_name")) == "Small":
            e["litellm_params"]["extra_body"] = {"priority": 9}
            break
    assert any("Small" in e for e in check_no_priority_stamps(planted)), \
        "teeth: a planted priority stamp on Small escaped"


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
    truth. Slot kept so the cited test inventory stays addressable.
    AD-388 C04 carve-out (owner ruling 2026-12-19, dated): the ONE embedding
    row rides the passthrough api_base by identity — carved out, never a
    class loosening; AD-403 C02 (Q5, dated) adds the ONE whisper row the same
    way; any other passthrough row still reddens."""
    cfg = _cfg()
    ptt = {k: v for k, v in A.passthrough_entries(cfg).items()
           if not (A.is_c04_embedding(v) or A.is_ad403_whisper(v))}
    assert ptt == {}, (
        f"passthrough rows exist — D42a retired them (see test_radiance_only_d42a): {sorted(ptt)}")


def test_compat_aliases_and_wildcards():
    cfg = _cfg()
    errs = check_compat_aliases(cfg, sorted(A.lane_context_rungs()))
    assert not errs, f"D7 compat/alias law failure: {errs}"
    planted = copy.deepcopy(cfg)
    planted.setdefault("router_settings", {}).setdefault("model_group_alias", {})["cf179-shadow-alias"] = "no-such-group"
    assert any("cf179-shadow-alias" in x for x in check_compat_aliases(planted, sorted(A.lane_context_rungs()))), "teeth: a dangling alias escaped"


# ---------------------------------------------------------------------------
# AD-441 C01 disposition (dated 2026-12-22): the cf-205 role×difficulty /
# urgency-tier / role×tier matrix arms below the compat arm in the
# pre-AD-441 file graded the 77 route:* rows — all 11 bases × 7 variants
# removed by owner ruling Q-V1. Those arms are RETIRED, not re-pinned:
# there is no route surface left to grade. The dormant pre-C23 tables
# (route_lane_v3 mappings, SNAPSHOT leg labels) are audit-only per
# owner Q8 and were not rewritten. What survives above grades the
# surviving surface: lane deployments and hosts, the rung law on lane
# rows + tier members, reasoning_effort placement, the metrics/D25
# posture, global timeouts, passthrough absence and the alias compat
# law. The tier surface itself is graded by
# test_ad441_tier_surface.py; the chain by test_fallback_chain.py.
# ---------------------------------------------------------------------------
