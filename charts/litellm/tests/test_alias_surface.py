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


def _owed_by(missing) -> str:
    """Name the chunk that owes each missing alias group. The wave-window reds
    (later chunks' rows are written before dev lands them) must read as the
    plan's order — "C09 grammar rows still owed" — and never as alias drift.
    C09 (D-P34) lands the whole 70-row chart surface in ONE chunk, so the
    grouping collapses to the ledger split of the derived suffixes."""
    owed = {str(m) for m in missing}
    added = sorted(owed & set(A.ROUTE_ADDED_CF205_V3))
    kept = sorted(owed - set(A.ROUTE_ADDED_CF205_V3))
    parts = []
    if kept:
        parts.append(f"cf-205 C09 kept rows (regression — after C09 lands nothing removes a row): {kept}")
    if added:
        parts.append(f"cf-205 C09 grammar additions (chunks/C09.md 'Add (26 rows)'): {added}")
    return " — designed-red, still owed by " + "; ".join(parts) if parts else ""


# --- cf-205 C09 (D-P34): the retirement ledger, the single home for "which rows must be gone" ---
# STANDALONE_TIER_SUFFIXES and LEGACY_RETIRED_SUFFIXES are defined beside
# TIER_WORDS below (they derive from the tier words). Together with
# coord-normal the three lists cover exactly A.ROUTE_RETIRED_CF205_V3 (urgent
# and low sit in both the legacy seven and the ten standalone tier names —
# union 7+10-2+1 == 16); test_c09_keep_remove_add_ledger grades that set
# identity, so no list can drift.


def check_retired_absent(cfg) -> list[str]:
    """The dated retirement ledgers (CF205's 16 keys + AD-296's seven renamed
    `review*` keys) leave BOTH the alias surface and the context_window_fallbacks
    map with their wave (chunks/C09.md AC2; AD-296 C01 Q11). A retired key
    surviving anywhere names its wave's pre-dev; a stranger key is NOT this
    checker's business (check_alias_groups grades drift)."""
    errs: list[str] = []
    retired = set(A.ROUTE_RETIRED_CF205_V3) | set(A.ROUTE_RETIRED_AD296_V3)
    aliases = A.route_alias_entries(cfg)
    present = [s for s in retired if s in aliases]
    if present:
        errs.append(f"retired route rows still on the alias surface (designed-red until the "
                    f"rename lands): {present}")
    chain = A.normalize_fallbacks(cfg.get("router_settings") or {})
    # [AD-437 C16, dated: name-class-proof — a chain source spelling a retired
    # grammar suffix under EITHER era class (route:x, impl:route:x) is stale.]
    stale_src = sorted(k for k in chain if route_suffix_of(k) in retired)
    if stale_src:
        errs.append(f"chain sources still naming retired rows: {stale_src} (chunks/C09.md AC2 — "
                    "the retired rows leave the fallback map too)")
    return errs


def _retired_note(extra) -> tuple[list, list]:
    """Split unexpected suffixes into the dated retirement ledgers (designed-red
    naming their wave — dev removes them) and true drift."""
    retired = set(A.ROUTE_RETIRED_CF205_V3) | set(A.ROUTE_RETIRED_AD296_V3)
    retired_keys = [s for s in extra if str(s) in retired]
    drift = [s for s in extra if str(s) not in retired]
    return retired_keys, drift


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
        retired, drift = _retired_note(extra)
        if retired:
            errs.append(f"C09-retired alias suffixes still authorized-off-surface: {retired} "
                        "— designed-red, removed by the D-P34 restructure (chunks/C09.md)")
        if drift:
            errs.append(f"unexpected route alias suffixes: {drift}")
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
    """AC3: every chat lane/alias declares model_info.max_input_tokens equal
    to its lane's rung; the rung source is the live catalog (limit.context)
    overlaid by the owner-ruled serve rungs (A.LANE_RUNG_RULINGS — cf-205 C12,
    D-P39/D-P41 serve faces whose raw trios D-P43 rules to stay put).
    [AD-437 REWORK rung-revert, dated: the engine-rung law governs LANE rows
    only. Route rows render the TOP rung (the alias-front client budget,
    1048576 — DECISIONS-61: "Those should all remain 1m"), regardless of which
    lane host they ride — the pre-revert shape graded route rows against their
    backend engine's trio figure, which is the conversion the owner rejected.]"""
    errs = []
    lane_rungs = [A.rung_of_group(cfg, str(e.get("model_name"))) for e in A.model_list(cfg)
                  if A.is_lane_name(str(e.get("model_name", "")))
                  and A.LANE_HOST_RE.match(str((e.get("litellm_params") or {}).get("api_base", "")))]
    lane_rungs = [r for r in lane_rungs if r]
    top_rung = max(lane_rungs) if lane_rungs else None
    for e in A.model_list(cfg):
        base = str((e.get("litellm_params") or {}).get("api_base", ""))
        name = str(e.get("model_name"))
        if not A.LANE_HOST_RE.match(base):
            continue  # passthrough groups sit outside the chat rungs (C02)
        got = (e.get("model_info") or {}).get("max_input_tokens")
        if A.is_lane_name(name):
            want = rungs.get(A.engine_id(e))
            if want is None:
                errs.append(f"{name}: engine {A.engine_id(e)} not in the catalog trio table — rung source missing")
            elif got != want:
                errs.append(f"{name}: max_input_tokens {got} != catalog rung {want} for lane host {base}")
            continue
        if top_rung is None:
            errs.append(f"{name}: no lane row rendered a rung — the top-rung derivation broke")
        elif got != top_rung:
            errs.append(f"{name}: max_input_tokens {got} != the derived top rung {top_rung} — route rows "
                        "are entry-free AT the terminal rung after the AD-437 revert; an engine-trio "
                        "rung left on a route row is the rejected-conversion shape")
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


def check_class_rungs(cfg, urgent_want, low_want) -> list[str]:
    """AC7, re-anchored by cf-205 C09 (owner ruling D-P34): the standalone
    `route:urgent`/`route:low` class aliases retired with urgency addressing
    per-role through the composed rows, so the same live-rung law (higher-wins
    radiance scale, injected engine-side per D4) is graded on the long-context
    composed pair. 0 is a real rung — compare presence + value, never
    truthiness."""
    errs = []
    aliases = A.route_alias_entries(cfg)
    for suffix, want in (("research-urgent", urgent_want), ("research-low", low_want)):
        e = aliases.get(suffix)
        if e is None:
            errs.append(f"grammar tier row route:{suffix} missing{_owed_by([suffix])}")
            continue
        eb = (e.get("litellm_params") or {}).get("extra_body")
        if not isinstance(eb, dict) or "priority" not in eb:
            errs.append(f"grammar tier row route:{suffix} has no extra_body.priority: {eb!r}")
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


LANE_ROW_COUNT = 7   # [AD-437 C06, dated: 5 -> 7 — the two parked glimmer releases
                     # (lane:glimmer-q4-tp2-1m, lane:glimmer-q8-tp2-1m) join the
                     # radiance-only census (read from the shipped values). Era
                     # history: 9 -> 11 (cf-255 Swift PAIR) -> 13 (AD-401 breakouts)
                     # -> 5 (the AD-437 C05 prune) -> 7 (the C06 glimmer pair).]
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
    """D42a radiance-only truth (RETIREMENT of the D7/C02 passthrough surface,
    commit a1ca26e5e, 2026-12-11: the owner ruling removed the llama-swap
    passthrough rows; consumers hit llama-swap directly): the router serves
    EXACTLY the lane×9 + route-surface census, with ZERO llama-swap-upstream
    rows. The route count DERIVES from the authorized suffix set (the lib's
    grammar tuples drive it — cf-205 C09/D-P34 rewrote them to the 70-row
    grammar, so the census follows the plan of record and no number is
    recalled): 70 grammar rows + 9 lane rows = 79 at the end of C09. The lane
    classifier is era-tolerant on purpose (cf-205 C08 renames the lane rows
    lane-* -> lane:*, D-P34/D-P35: the census COUNT survives the rename, only
    the spelling moves)."""
    errs = []
    ml = A.model_list(cfg)
    # AD-388 C04 (owner ruling 2026-12-19, dated): the ONE embedding row is
    # carved out of D42a's passthrough census BY IDENTITY (is_c04_embedding);
    # AD-403 C02 (Q5, dated) adds the ONE whisper row the same way — every
    # other passthrough/api_base finding stays strict.
    sanctioned = lambda e: (A.is_c04_embedding(e) or A.is_ad403_whisper(e)
                            or A.is_c05_vision_row(e) or A.is_c05_experiment_row(e))
    if any(A.is_passthrough(e) and not sanctioned(e) for e in ml):
        errs.append(f"passthrough rows back: {sorted(str(e.get('model_name')) for e in ml if A.is_passthrough(e) and not sanctioned(e))} "
                    "— D42a RETIRED the gpu-llama-swap passthrough (router is radiance-only)")
    if any(A.PASSTHROUGH_BASE in str((e.get("litellm_params") or {}).get("api_base", ""))
           and not sanctioned(e) for e in ml):
        errs.append("a llama-swap api_base row survived D42a — no router row may address gpu-llama-swap")
    names = [str(e.get("model_name")) for e in ml]
    lanes = sorted(n for n in names if A.is_lane_name(n))
    # [AD-437 C16, dated: F4 renamed the grammar rows to the impl class
    # (DECISIONS :52) — the census route-class covers both eras.]
    routes = sorted(n for n in names if re.match(r"^(?:impl:)?route", n))
    # AD-388 C04 (dated, above) + AD-401 (dated, above) + AD-403 C02 (dated,
    # above): the three sanctioned rows join the census by identity — census
    # 88 -> 89 -> 92 (AD-401: two breakout lane rows + the bare row) -> 93,
    # never a class loosening.
    other = sorted(n for n in names if n not in lanes and n not in routes
                   and n not in (A.C04_EMBED_MODEL_NAME, A.AD403_WHISPER_MODEL_NAME,
                                 A.C05_VISION_MODEL_NAME, A.C05_EXPERIMENT_MODEL_NAME)
                   and not any(A.is_ad401_bare_row(e) for e in ml if str(e.get("model_name")) == n)
                   and n not in A.TIER_MODEL_NAMES)
    want_routes = len(A.ROUTE_SUFFIXES)
    want_rows = LANE_ROW_COUNT + want_routes + 5 + len(A.TIER_MODEL_NAMES)  # +5 = AD-388 embedding + AD-401 bare + AD-403 whisper + the two AD-437 C05 rows (vision + Experiment, dated); +2 = the AD-437 C19 Fast/Smart tier groups
    want_rows_note = ("" if not _retired_note(sorted(set(A.route_alias_entries(cfg))
                                                       - set(A.ROUTE_SUFFIXES)))[0]
                      else " — plus C09-retired rows still present (see the alias-surface arm)")
    if len(ml) != want_rows or len(set(names)) != want_rows:
        errs.append(f"model_list is {len(ml)} rows / {len(set(names))} unique, want the {want_rows}-row radiance-only "
                    f"census ({LANE_ROW_COUNT} lane rows + {want_routes} route:* + 1 C04 embedding row "
                    "+ 1 AD-401 bare row + 1 AD-403 whisper row + the 2 AD-437 C05 rows "
                    "(vision + Experiment), "
                    "D42a census law as amended by AD-388/AD-401/AD-403/AD-437-C05/C19)"
                    + _owed_by(sorted(set(A.ROUTE_SUFFIXES) - set(A.route_alias_entries(cfg))))
                    + want_rows_note)
    if len(lanes) != LANE_ROW_COUNT or len(set(lanes)) != LANE_ROW_COUNT:
        errs.append(f"lane rows are {sorted(set(lanes))} — want the {LANE_ROW_COUNT} lane groups "
                    "(lane-*/lane:* eras both match; cf-255 grew the census nine -> eleven, AD-401 eleven -> thirteen)")
    if len(routes) != want_routes or len(set(routes)) != want_routes:
        errs.append(f"route:* rows are {sorted(set(routes))} — want the {want_routes} authorized aliases")
    if other:
        errs.append(f"census-exceeding rows (passthrough class or drift): {other} — D42a permits only lane rows/route:*")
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
    cfg = _cfg()
    errs = check_alias_groups(cfg)
    assert not errs, f"AC1 alias-surface failure (C02): {errs}"
    # teeth: dropping a REAL grammar alias reddens the same checker. The victim
    # is value-derived (C09-era: route:planning retired — a removed key can no
    # longer serve as the removal-control victim).
    planted = copy.deepcopy(cfg)
    aliases = A.route_alias_entries(planted)
    victim = next((s for s in A.ROUTE_SUFFIXES if s in aliases), None)
    assert victim, "teeth impossible — no authorized alias on the surface; the main arm is already red"
    # [AD-437 C16, dated: the victim row is named per era — the entry the
    # alias resolves to (impl:route:x post-F4, route:x pre-F4). Removing the
    # GROUP strands the alias target and drops the suffix out of the resolved
    # surface, which the checker reports as a missing alias.]
    victim_name = str(aliases[victim].get("model_name"))
    planted["model_list"] = [e for e in planted["model_list"]
                             if str(e.get("model_name", "")) != victim_name]
    assert any(victim in e for e in check_alias_groups(planted)), \
        f"teeth: removing {victim_name} did not redden the alias checker — vacuous"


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
    cfg = _cfg()
    # [cf-205 C12, dated D-P39/D-P41/D-P43: the two reconfigured lanes (flash-TP1
    # 524288 via yarn:2, q435-TP2 at the native 1M) grade against the ruled serve
    # rungs through the lib overlay — their raw catalog trios STAY at the declared
    # family figure (D-P43 closed law), so the catalog-sourced map alone would
    # chase a drift that is actually the ruling. cf-205 C13 (D-P42) moves 40 grammar
    # rows onto flash-TP1: they resolve through the SAME overlay entry, because the
    # rung a row must render is its family's serve figure and the retarget moves no
    # rung — the raw 262144 trios stay the catalog's own truth, graded by the
    # litellm-catalog and pipeline-models suites against the catalog, never here.]
    rungs = A.lane_row_rungs()
    assert rungs, "rung map empty — catalog trio reader broken"
    errs = check_rungs(cfg, rungs)
    # Era-tolerant satisfiability proof (the C08-era sim pattern): over a copy with
    # the rung source applied, the whole checker must go green — the overlay is
    # not an always-red. [AD-437 REWORK rung-revert, dated: the sim fills LANE rows
    # from the engine rung map and every non-lane host row from the derived top
    # rung — the same split law check_rungs grades; the vision row's rung is part
    # of the top-rung class now, so the old dev-gap rider travels with the render.]
    good = copy.deepcopy(cfg)
    for e in A.model_list(good):
        ruled = rungs.get(A.engine_id(e))
        if ruled is not None and A.is_lane_name(str(e.get("model_name", ""))):
            e.setdefault("model_info", {})["max_input_tokens"] = ruled
    top = max((r for r in ((e.get("model_info") or {}).get("max_input_tokens")
                           for e in A.model_list(good) if A.is_lane_name(str(e.get("model_name", ""))))
              if r), default=None)
    assert top, "teeth harness: no lane rung to derive the top from"
    for e in A.model_list(good):
        if not A.is_lane_name(str(e.get("model_name", ""))) and A.LANE_HOST_RE.match(
                str((e.get("litellm_params") or {}).get("api_base", ""))):
            e.setdefault("model_info", {})["max_input_tokens"] = top
    assert not check_rungs(good, rungs), \
        f"the C12 ruling cannot be satisfied by a matching config — the checker is broken: {check_rungs(good, rungs)}"
    # Teeth twice (chunks/C12.md Tests-4): a stale 262144 plant on EACH reconfigured
    # LANE ROW must redden — the moved rung cells keep their bite. Scoped to lane rows
    # by name class so the C13 retargets (route rows joining the same engines) cannot
    # turn this harness count into an era pin. [AD-437 C07 convergence: the overlay
    # pruned to its two surviving ruled engines (flash-tp1 524288 via the D-P43
    # raw-trio lag; swift-flash with no trio row at all) — the victims census is
    # those two lane rows.]
    victims = [str(e.get("model_name")) for e in A.model_list(good)
               if A.engine_id(e) in A.LANE_RUNG_RULINGS and A.LANE_RUNG_RULINGS[A.engine_id(e)] != 262144
               and A.is_lane_name(e.get("model_name", ""))]
    assert len(victims) == 4, \
        f"teeth harness: expected exactly the four ruled-rung lane rows, found {victims}"
    for name in victims:
        stale = copy.deepcopy(good)
        for e in A.model_list(stale):
            if str(e.get("model_name")) == name:
                e.setdefault("model_info", {})["max_input_tokens"] = 262144
        assert any(name in e for e in check_rungs(stale, rungs)), \
            f"teeth: the stale 262144 plant on {name} escaped the rung checker"
    # C13 tooth (chunks/C13.md AC1: rungs untouched by the retargets): a route row on a
    # ruled engine is graded by the same checker, so a rung left at the raw trio figure
    # on a retargeted row reddens — the overlay never exempts route rows.
    moved = [str(e.get("model_name")) for e in A.model_list(good)
             if A.engine_id(e) in A.LANE_RUNG_RULINGS and not A.is_lane_name(e.get("model_name", ""))]
    if moved:  # pre-C13 no grammar row rides a ruled engine, so there is nothing to plant
        victim = moved[0]
        raw = copy.deepcopy(good)
        for e in A.model_list(raw):
            if str(e.get("model_name")) == victim:
                e.setdefault("model_info", {})["max_input_tokens"] = 262144
        assert any(victim in e for e in check_rungs(raw, rungs)), \
            f"teeth: the raw-trio 262144 rung left on retargeted row {victim} escaped the checker"
    # C09-era: the victim is value-derived (route:planning retired); any chat
    # alias on the below-top rung grades the same rung checker. [AD-437 REWORK:
    # route rows no longer render an engine rung, so the victim is the first
    # route alias — a planted off-top rung must redden the top-rung arm.]
    planted = copy.deepcopy(good)
    alias = next((e for s, e in A.route_alias_entries(planted).items()), None)
    assert alias, "teeth impossible — no route alias rendered; the main arm is already red"
    alias.setdefault("model_info", {})["max_input_tokens"] = 131072
    assert check_rungs(planted, rungs), "teeth: a planted wrong rung escaped the checker"
    assert not errs, (f"AC3 rung failure (lane rows catalog-sourced with the C12 serve-run ruling "
                      f"overlay; route rows at the derived top rung per the AD-437 revert): {errs}")


def test_ac5_reasoning_effort_placement():
    cfg = _cfg()
    errs = check_reasoning_placement(cfg)
    assert not errs, f"AC5 failure: {errs}"
    planted = copy.deepcopy(cfg)
    e = planted["model_list"][0]
    e.setdefault("model_info", {})["default_reasoning_effort"] = "high"
    assert any("default_reasoning_effort" in x for x in check_reasoning_placement(planted)), "teeth vacuous"
    planted2 = copy.deepcopy(cfg)
    e2 = [x for x in planted2["model_list"] if route_suffix_of(x.get("model_name"))]
    assert e2, "teeth impossible — no route alias rendered; main arm above is already red"
    e2[0].setdefault("model_info", {})["reasoning_effort"] = "high"
    assert any("outside litellm_params" in x for x in check_reasoning_placement(planted2)), "teeth vacuous"


def check_budgets(aliases) -> list[str]:
    """OQ-9 approved table + coord ruling 2026-12-09 (DECISIONS D21), re-worded
    by cf-205 C01 (owner ruling D-P17) and re-anchored to the grammar by cf-205
    C09 (D-P34): the plan rung's bytes moved from the retired `route:planning`
    to its supersending base row `route:plan` (long-context `xhigh`),
    research/explore stay `medium` — all legal words of the flash lane the rows
    pin (RESEARCH R1 §1). `code` keeps NO injected effort param (D21); the
    other retired names (runner, flash-local) left with the rows — the whole-
    surface vocabulary arm (`test_c01_effort_lane_vocabulary`) still grades
    every effort byte that exists. Suffix keys come from the separator-derived
    alias surface (OQ-8-safe)."""
    errs = []
    for suffix, effort in (("plan", "xhigh"), ("research", "medium"), ("explore", "medium")):
        e = aliases.get(suffix)
        if e is None:
            errs.append(f"route alias {suffix} missing{_owed_by([suffix])}")
            continue
        got = (e.get("litellm_params") or {}).get("reasoning_effort")
        if got != effort:
            errs.append(f"route:{suffix} reasoning_effort {got!r}, want {effort!r} (OQ-9/D-P34 base bytes)")
    for suffix in ("code",):
        e = aliases.get(suffix)
        if e is None:
            errs.append(f"route alias {suffix} missing{_owed_by([suffix])}")
        elif "reasoning_effort" in (e.get("litellm_params") or {}):
            errs.append(f"route:{suffix} injects reasoning_effort — the lane default stands (OQ-9)")
    return errs


def test_ac5_per_role_budgets():
    cfg = _cfg()
    aliases = A.route_alias_entries(cfg)
    assert aliases, "route alias surface absent (C02 not landed)"
    errs = check_budgets(aliases)
    assert not errs, f"AC5/OQ-9/D21 budget-table failure: {errs}"
    # teeth: an injected effort on the OMIT row and a flipped plan effort must
    # each redden the same checker
    assert "code" in aliases and "plan" in aliases, \
        "teeth impossible pre-C09 — the plan/code grammar bases have not landed; the main arm is already red"
    planted = copy.deepcopy(cfg)
    pa = A.route_alias_entries(planted)
    pa["code"]["litellm_params"]["reasoning_effort"] = "medium"
    assert any("code" in e for e in check_budgets(pa)), "teeth: a planted code override escaped (D21)"
    planted2 = copy.deepcopy(cfg)
    pb = A.route_alias_entries(planted2)
    pb["plan"]["litellm_params"]["reasoning_effort"] = "max"
    assert any("plan" in e for e in check_budgets(pb)), "teeth: a flipped plan effort escaped"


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


def test_ac7_class_priority_rungs():
    """Class rungs on the long-context composed pair.
    [AD-437 C07 convergence, dated 2026-12-21 (coord ruling: READ THE RENDER) —
    the C07 catalog prune left the class rungs nowhere in the catalog, so the
    pack's RENDERED ladder is the source: urgent_want = the pack's top stamped
    rung, low_want = its -low tier's stamp, both derived from rows OTHER than
    the graded research pair (the non-circularity clause). The cf-205 C09
    (D-P34) re-anchor stands: the law grades the composed research rows.]"""
    cfg = _cfg()
    sep = A.route_sep(cfg) or ":"
    pack_prios: list[int] = []
    pack_low_prios: list[int] = []
    # [AD-437 C16, dated: the ladder census walks the alias-resolved surface
    # (route_alias_entries), era-tolerant across the F4 rename.]
    for suffix, e in sorted(A.route_alias_entries(cfg).items()):
        if suffix not in set(A.ROUTE_SUFFIXES):
            continue
        if A.ROUTE_LEGS_CF205_C13[A.route_lane_v3(suffix)][0] != "long-context":
            continue
        if suffix.startswith("research"):
            continue  # non-circularity: the graded pair never feeds its own want
        pri = ((e.get("litellm_params") or {}).get("extra_body") or {}).get("priority")
        if not isinstance(pri, int):
            continue
        pack_prios.append(pri)
        if suffix.endswith("-low"):
            pack_low_prios.append(pri)
    assert pack_prios and pack_low_prios, \
        "teeth impossible — the long-context ladder carries no stamped rows"
    urgent_want, low_want = max(pack_prios), pack_low_prios[0]
    errs = check_class_rungs(cfg, urgent_want, low_want)
    assert not errs, f"AC7 class-rung failure (D4 injected ladder): {errs}"
    planted = copy.deepcopy(cfg)
    a = A.route_alias_entries(planted)
    assert "research-urgent" in a, "teeth impossible pre-C09 — the composed research rows have not landed; main arm is already red"
    a["research-urgent"]["litellm_params"]["extra_body"] = {"priority": 9}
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
# cf-205 — the role×difficulty matrix, the five urgency tiers and the role×tier
# composed rows (chunks/C01.md C02.md C03.md C04.md C07.md "## Tests")
#
# Every table below is a SNAPSHOT graded against the RENDERED config (the plan's
# AC7 law: bytes, never prose), and every arm proves itself against an in-memory
# fabrication so a checker that cannot fire is caught on the same run it passes
# (the test_peer_uniqueness F16 law this suite inherits). The arms are written
# before dev lands anything, so each names the chunk that turns it green.
# ---------------------------------------------------------------------------

# The route rows' BACKEND legs (cf-205 C13, owner rulings D-P40 + D-P42) come from the
# lib's ROUTE_LEGS_CF205_C13 — one table for the two SNAPSHOTs, every fabrication and
# the render checker, so a leg re-pin cannot leave a stale engine or host behind here.
# PACK_OF_LEG names the lane whose effort vocabulary and priority ladder a leg's rows
# carry (the pair D-P40/D-P42 leave untouched); TOP_ROUTE_RUNG is the chain's terminal
# rung, derived as the highest leg rung so no arm recalls 1048576.
ROUTE_LEGS = A.ROUTE_LEGS_CF205_C13


def route_suffix_of(name) -> str | None:
    """[AD-437 C16, dated: the grammar name class over both eras — route:x
    groups pre-F4, impl:route:x groups post-F4 (DECISIONS :52).]"""
    m = re.match(r"^(?:impl:)?route[:_-]([a-z0-9-]+)$", str(name))
    return m.group(1) if m else None
PACK_OF_LEG = {leg: parts[0] for leg, parts in ROUTE_LEGS.items()}
TOP_ROUTE_RUNG = max(parts[3] for parts in ROUTE_LEGS.values())

# chunks/C02.md "Authored matrix", grown by cf-205 C09 (owner rulings
# D-P34/D-P35, chunks/C09.md) to the grammar's base/difficulty surface:
# 10 bases × {base, -easy, -hard} = 30 rows. The 18 cf-205 v1 cells are the
# byte-frozen KEPT rows (the reviewer re-pins them against the merge-parent
# blob); the 12 new-role cells follow D-P35 (Q2 settled): base bytes from the
# legacy rows (explore/research long-context `medium`, code long-context
# effort-OMIT, plan a NEW key copying the retired route:planning bytes
# long-context `xhigh`), -easy = q435 + `high`, -hard = long-context + `xhigh`
# — plan-hard INTENTIONALLY byte-identical to plan's base (an addressable
# name, mirroring the dev/dev-hard omit-vs-stamp shape). The effort cells are
# the card's words RE-SPELLED onto each pack's legal vocabulary (D-P11), and
# `coord-hard` carries the owner's TYPO ruling (D-P10): `xhigh` stands where
# the card byte read `flash medium`.
#
# COLUMN 1 is the row's BACKEND LEG (cf-205 C13, owner directives D-P40 + D-P42,
# 2026-12-13 — an owner-directive re-pin of all 30 cells here and all 40 in the tier
# matrix below, NOT drift): the 30 q435-family cells moved `q435` → `swift-tp2` and
# the 40 long-context-family cells `long-context` → `flash-tp1`. The effort, stamp and
# rung cells did not move — each leg keeps its family's rung, which is why the retargets
# are census-, chain- and catalog-invariant. The leg column cross-checks the lib's
# route_lane_v3 law in test_c09_keep_remove_add_ledger, so table and law cannot drift
# apart.
ROLE_MATRIX_SNAPSHOT: dict[str, tuple[str, str | None, int | None]] = {
    "coord-easy":  ("glimmer-q8", "high", 2),
    "coord":       ("glimmer-q8", "high", 2),
    "coord-hard":  ("flash-tp1", "xhigh", 3),
    "dev-easy":    ("glimmer-q8", "high", None),
    "dev":         ("flash-tp1", None, None),
    "dev-hard":    ("flash-tp1", "xhigh", None),
    "test-easy":   ("glimmer-q8", "high", None),
    "test":        ("glimmer-q8", "xhigh", None),
    "test-hard":   ("flash-tp1", "xhigh", None),
    "review-full-easy": ("glimmer-q8", None, None),
    "review-full":      ("flash-tp1", None, None),
    "review-full-hard": ("flash-tp1", "xhigh", None),
    "deploy-easy": ("glimmer-q8", "high", None),
    "deploy":      ("glimmer-q8", "xhigh", None),
    "deploy-hard": ("flash-tp1", "xhigh", None),
    "debug-easy":  ("glimmer-q8", "high", None),
    "debug":       ("glimmer-q8", "xhigh", None),
    "debug-hard":  ("flash-tp1", "xhigh", None),
    # cf-205 C09 (D-P34 Add, D-P35 Q2): the four new-role base/difficulty legs.
    "explore-easy":  ("glimmer-q8", "high", None),
    "explore":       ("flash-tp1", "medium", None),
    "explore-hard":  ("flash-tp1", "xhigh", None),
    "research-easy": ("glimmer-q8", "high", None),
    "research":      ("flash-tp1", "medium", None),
    "research-hard": ("flash-tp1", "xhigh", None),
    "plan-easy":     ("glimmer-q8", "high", None),
    "plan":          ("flash-tp1", "xhigh", None),
    "plan-hard":     ("flash-tp1", "xhigh", None),
    "code-easy":     ("glimmer-q8", "high", None),
    "code":          ("flash-tp1", None, None),
    "code-hard":     ("flash-tp1", "xhigh", None),
    # cf-259 C03 (Q12/D18): the 11th base's base/difficulty cells — the card's
    # "review-easy model" steer rides the q435/Swift-TP2 leg on the base (the
    # review family carries no effort word, so the cells carry none), and
    # -hard follows the uniform lane law to the long-context family.
    "review-chunk":      ("glimmer-q8", None, None),
    "review-chunk-easy": ("glimmer-q8", None, None),
    "review-chunk-hard": ("flash-tp1", "xhigh", None),
}

# TIER_MATRIX_SNAPSHOT / TIER_FROZEN_SNAPSHOT — RETIRED by cf-205 C09 (owner
# ruling D-P34, chunks/C09.md Tests): the eight standalone tier rows and the
# two reused tier names (route:urgent, route:low) leave the surface — D-P34
# removes standalone urgency addressing. The Option-A rung law they pinned
# (tiers interactive/urgent/high at the lane's live top rung, low at a stamped
# 0) SURVIVES inside the composed ROLE_TIER_MATRIX_SNAPSHOT arms and the
# pipeline-models class-lane doctrine table (C11 era). The retirement is graded
# by check_retired_absent with re-plant teeth (F16 non-vacuity law).
# The five doctrine tier words (D-P14 ladder order: Interactive, Urgent, High,
# Normal, Low). The V3 grammar authors four of them per role (NO -normal — the
# base IS Normal); `normal` stays listed because the rung order and the stamp
# rule read this tuple, and a later owner-ruled -normal combo lands as a tier
# word without a test edit.
TIER_WORDS = ("interactive", "urgent", "high", "normal", "low")

# The ten standalone tier names (five D-P14 words over both lanes) and the
# seven chunks/C09.md legacy retirements — see the pointer comment above
# check_retired_absent for the ledger arithmetic (union with coord-normal ==
# the 16-key A.ROUTE_RETIRED_CF205_V3).
STANDALONE_TIER_SUFFIXES = tuple(sorted(set(TIER_WORDS) | {f"{w}-q435" for w in TIER_WORDS}))
LEGACY_RETIRED_SUFFIXES = ("planning", "flash-local", "dense-local", "runner", "urgent", "low",
                           "large-context")
# D-P13's reused pair, kept as a HISTORY key (the frozen-bytes law they carried
# retired with the rows at D-P34 — the live ladder truth is the 27/9 trio census).
TIER_FROZEN_HISTORY = ("urgent", "low")

# Stamp scope is a RULE since cf-205 C09 (chunks/C09.md Tests — rule-based so
# the owner's later difficulty×urgency combo play does not redden it): a suffix
# may carry extra_body.priority iff it names a tier word (every composed tier
# row stamps its rung, the explicit 0s included — the landed route:normal
# idiom) OR starts with coord (the coordinator's High-default lineage: base and
# easy carry the q435 top rung 2, coord-hard the long-context top rung 3).
# check_stamp_scope grades EVERY model_list row patternly, so a row that the
# rule bars and that stamps anyway silently assigns a tier.
def stamp_allowed(suffix: str) -> bool:
    if suffix.startswith("coord"):
        return True
    tail = suffix.rsplit("-", 1)[-1] if "-" in suffix else ""
    return tail in TIER_WORDS


def _fabricated_alias(suffix: str, leg: str, effort=None, priority=None, sep: str = ":") -> dict:
    """One model_list row built exactly per the matrix — the fabrication the
    non-vacuity controls grade, so a checker is proven to fire on shapes the
    tree does not carry yet (pre-C02 there is nothing to plant INTO). The row is
    built on its leg's engine + host (cf-205 C13, D-P40/D-P42), and stamps its
    leg's rung in model_info (AD-437 REWORK: the chain-membership law reads the
    ROW rung, so fabrications must carry it)."""
    _pack, engine, host, rung = A.leg_parts(leg)
    params = {
        "model": f"hosted_vllm/{engine}",
        "api_base": f"http://{host}.default.svc.cluster.local:8000/v1",
        "api_key": "none",
        "timeout": LANE_TIMEOUT,
        "stream_timeout": LANE_TIMEOUT,
    }
    if effort is not None:
        params["reasoning_effort"] = effort
    if priority is not None:
        params["extra_body"] = {"priority": priority}
    return {"model_name": f"route{sep}{suffix}", "litellm_params": params,
            "model_info": {"max_input_tokens": rung}}


def _matrix_cfg() -> dict:
    """A config whose route surface is the two SNAPSHOT tables, cell-perfect —
    the full 70-row grammar (30 base/difficulty + 40 composed tier cells; the
    C09-era fabrication replaces the pre-C09 standalone-tier slice + legacy
    planning row)."""
    rows = [_fabricated_alias(s, leg, effort, pri)
            for s, (leg, effort, pri) in ROLE_MATRIX_SNAPSHOT.items()]
    rows += [_fabricated_alias(s, leg, effort, pri)
             for s, (leg, effort, pri) in ROLE_TIER_MATRIX_SNAPSHOT.items()]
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
                 if A.is_lane_name(e.get("model_name", ""))
                 and A.effort_lane((e.get("litellm_params") or {}).get("api_base"))]
    assert lane_rows, "teeth: no lane deployment sits on a probed lane — the whole-surface claim is unproven"
    victim = str(lane_rows[0].get("model_name"))
    bad3 = copy.deepcopy(cfg)
    for e in A.model_list(bad3):
        if str(e.get("model_name")) == victim:
            e.setdefault("litellm_params", {})["reasoning_effort"] = "max"
            break
    assert any(victim in e for e in check_effort_lane_vocabulary(bad3)[0]), \
        f"teeth: an effort planted on {victim} (a lane deployment row) escaped — the checker is alias-scoped"
    assert not errs, f"C01 lane-vocabulary failure ({graded} bytes graded; unprobed: {notes or 'none'}): {errs}"


# --- C02: the role×difficulty matrix ------------------------------------------


def check_role_matrix(cfg, top_rungs: dict[str, int]) -> list[str]:
    errs: list[str] = []
    aliases = A.route_alias_entries(cfg)
    for suffix, (leg, effort, priority) in ROLE_MATRIX_SNAPSHOT.items():
        entry = aliases.get(suffix)
        if entry is None:
            errs.append(f"route:{suffix} missing{_owed_by([suffix])}")
            continue
        params = entry.get("litellm_params") or {}
        errs += _backend_cell(suffix, entry, leg)
        got_effort = params.get("reasoning_effort")
        if got_effort != effort:
            errs.append(f"route:{suffix} reasoning_effort {got_effort!r}, matrix cell {effort!r}"
                        + (" — the omission IS the matrix cell: the lane default stands (D-P11)"
                           if effort is None else ""))
        errs += _priority_cell(suffix, params, priority, PACK_OF_LEG[leg], top_rungs)
    return errs


def _backend_cell(suffix: str, entry: dict, leg: str) -> list[str]:
    """The C13 backend pair (chunks/C13.md AC1: model + api_base, per row): the row must
    ride its leg's engine wire id on its leg's host. Grading both bytes is what catches
    a retarget that moved one face and left the other on the vacated lane."""
    _pack, engine, host, _rung = A.leg_parts(leg)
    params = entry.get("litellm_params") or {}
    errs = []
    if A.engine_id(entry) != engine:
        errs.append(f"route:{suffix} model {A.engine_id(entry)!r}, {leg} leg pins {engine!r} "
                    f"(D-P40/D-P42 move both faces together — designed-red naming C13)")
    if A.lane_host(params.get("api_base")) != host:
        errs.append(f"route:{suffix} api_base {params.get('api_base')!r}, {leg} leg pins "
                    f"http://{host}… (designed-red naming C13)")
    return errs


def _priority_cell(suffix: str, params: dict, want, pack: str, top_rungs: dict[str, int]) -> list[str]:
    got = (params.get("extra_body") or {}).get("priority") if isinstance(params.get("extra_body"), dict) else None
    if want is None:
        return [] if got is None else [
            f"route:{suffix} stamps extra_body.priority {got!r} — the matrix cell is empty, so the "
            "row is Normal and the engine's unstamped 0 answers it (stamp rule: tier words and the "
            "coord lineage only, chunks/C09.md Tests)"]
    if got != want:
        return [f"route:{suffix} extra_body.priority {got!r}, matrix says {want} "
                f"(the {pack} pack's top rung, live {top_rungs.get(pack)})"]
    if got != top_rungs.get(pack):
        return [f"route:{suffix} matches the SNAPSHOT but not the LIVE catalog rung "
                f"({got} vs {top_rungs.get(pack)}) — the ladder moved, which is an owner act: "
                "re-pin this table through the test session, never silently"]
    return []


def test_c02_role_matrix_snapshot():
    """DESIGNED-RED until C02 lands the 18 role rows (chunks/C02.md AC1): the
    matrix read as bytes — lane, effort word or omission, priority stamp."""
    cfg = _cfg()
    rungs = A.lane_top_rungs(cfg)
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
    rungs = A.lane_top_rungs(cfg)
    aliases = A.route_alias_entries(cfg)
    missing = [s for s in ("coord", "coord-easy", "coord-hard") if s not in aliases]
    assert not missing, f"coord role rows missing{_owed_by(missing)}"
    for suffix, (leg, _effort, priority) in ROLE_MATRIX_SNAPSHOT.items():
        if priority is None or not suffix.startswith("coord"):
            continue
        pack = PACK_OF_LEG[leg]
        got = ((aliases[suffix].get("litellm_params") or {}).get("extra_body") or {}).get("priority")
        assert got == priority == rungs[pack], (
            f"route:{suffix} priority {got!r} != SNAPSHOT {priority} != live {pack} top rung "
            f"{rungs[pack]} (highers-wins engine scale, D-P3: the top rung IS the High tier; "
            "D-P40/D-P42 move the leg, never the stamp)")


# --- C03: the five urgency tiers — RETIRED standalone surface (cf-205 C09) -----
#
# check_tier_matrix / check_frozen_tiers / check_tier_names and the two tier
# SNAPSHOT dicts retired with their rows at owner ruling D-P34 (chunks/C09.md
# Tests): the ten standalone tier aliases (the long-context five incl. the
# reused urgent/low pair, and the five -q435) leave model_list. The Option-A
# rung law they graded survives on the composed 40-cell tier matrix
# (test_c07_role_tier_matrix_snapshot) and in the class-lane doctrine table
# (C11 era); the stamp rule keeps tier words as its discriminator. The slots
# below stay addressable in the cited inventory and now grade the ABSENCE the
# ruling orders, each with a re-plant tooth (the F16 non-vacuity law).


def check_standalone_tiers_absent(cfg) -> list[str]:
    errs: list[str] = []
    aliases = A.route_alias_entries(cfg)
    present = [s for s in STANDALONE_TIER_SUFFIXES if s in aliases]
    if present:
        errs.append(f"standalone tier aliases still on the surface (D-P34 retires them — designed-red "
                    f"until the C09 bytes land): {present}")
    return errs


def test_c03_tier_rung_snapshot():
    """RETIRED by cf-205 C09 (D-P34) — the slot keeps the retired rung-SNAPSHOT
    class alive as a self-proven guard: a fabricated standalone tier row MUST
    redden the absence checker, a grammar-clean surface must pass it, and the
    ten standalone names must sit on the retirement ledger with none
    re-authorized. The live-render absence is graded single-owned by
    test_c09_keep_remove_add_ledger (one red per missing byte); the Option-A
    rung law itself lives on in the composed 40-cell matrix, and the ladder
    bytes in the 27/9 trio census."""
    fabricated = {"model_list": [_fabricated_alias("interactive", "flash-tp1", None, 3)]}
    caught = check_standalone_tiers_absent(fabricated)
    assert any("interactive" in e for e in caught), \
        "teeth: a fabricated standalone tier row escaped the retirement checker"
    clean = {"model_list": [_fabricated_alias("coord", "glimmer-q8", "high", 2)]}
    assert not check_standalone_tiers_absent(clean), \
        "teeth: the checker reddened a grammar-only surface — blanket"
    assert set(STANDALONE_TIER_SUFFIXES) <= set(A.ROUTE_RETIRED_CF205_V3), \
        "a standalone tier name left the retirement ledger"
    assert not set(STANDALONE_TIER_SUFFIXES) & set(A.ROUTE_SUFFIXES), \
        "a standalone tier name is back on the authorized grammar"


def test_c03_frozen_tier_bytes():
    """RETIRED by cf-205 C09 (D-P34) — the slot now guards the retired pair's
    lib-side history law: route:urgent and route:low (tiers 2/5, byte-frozen
    reuse names from D-P13) must sit on the retirement ledger and NEVER return
    to the authorized grammar (a lib edit that re-authorizes one reddens
    here). Their rendered-surface absence and the chain-side ledger are graded
    single-owned by test_c09_keep_remove_add_ledger, whose re-plant teeth prove
    the guard fires; the ladder itself stays byte-frozen (census 27/9)."""
    assert set(TIER_FROZEN_HISTORY) <= set(A.ROUTE_RETIRED_CF205_V3), \
        "the reused tier pair left the retirement ledger — D-P34 retired them, nothing re-authorizes"
    assert not set(TIER_FROZEN_HISTORY) & set(A.ROUTE_SUFFIXES), \
        f"a reused standalone tier is back on the authorized grammar: {TIER_FROZEN_HISTORY}"


def check_stamp_scope(cfg) -> list[str]:
    """The stamp RULE (cf-205 C09, chunks/C09.md Tests): extra_body.priority
    may sit on tier-word rows and the coord lineage only — stamp_allowed is the
    law, so a future owner-ruled combo row follows it without a test edit.
    Rows still on the C09 retirement ledger are exempt HERE (their presence is
    check_retired_absent's single-owned red, so the same missing byte never
    reddens two arms with different words). The engine's unstamped 0 IS the
    Normal class, so a barred row that stamps silently assigns a tier."""
    errs: list[str] = []
    for e in A.model_list(cfg):
        params = e.get("litellm_params") or {}
        eb = params.get("extra_body")
        if not (isinstance(eb, dict) and "priority" in eb):
            continue
        m = re.match(r"^(?:impl:)?route[:-]([a-z0-9-]+)$", str(e.get("model_name")))
        suffix = m.group(1) if m else str(e.get("model_name"))
        if m and suffix in set(A.ROUTE_RETIRED_CF205_V3):
            continue
        if not stamp_allowed(suffix):
            errs.append(f"{e.get('model_name')}: stamps extra_body.priority {eb['priority']!r} — the stamp "
                        "rule allows tier-word suffixes and the coord lineage only (chunks/C09.md Tests)")
    return errs


def test_c03_priority_stamp_scope():
    """Stamp scope (chunks/C03.md AC2 + Notes, law RULED at C09/D-P34):
    extra_body.priority appears on tier-word rows and the coord lineage —
    NOWHERE else. route:plan/code/research/explore bases and every hard/easy
    difficulty row stay unstamped Normal. A retired row that still stamps is
    named by the ledger arm, not here, so this arm holds green across the C09
    window while the missing-row legs go red."""
    cfg = _cfg()
    errs = check_stamp_scope(cfg)
    planted = copy.deepcopy(cfg)
    A.route_alias_entries(planted)["research"]["litellm_params"]["extra_body"] = {"priority": 2}
    assert any("route:research" in e for e in check_stamp_scope(planted)), \
        "teeth: a priority stamp planted on route:research (a Normal base row) escaped"
    planted2 = copy.deepcopy(cfg)
    planted2["model_list"].append({"model_name": "lane-cf205-plant",
                                   "litellm_params": {"model": "hosted_vllm/x",
                                                      "api_base": A.PASSTHROUGH_BASE,
                                                      "extra_body": {"priority": 7}}})
    assert any("lane-cf205-plant" in e for e in check_stamp_scope(planted2)), \
        "teeth: a stamp planted on a non-route row escaped the scope check"
    assert not errs, f"C03 stamp-scope failure: {errs}"


def test_c03_tier_name_completeness():
    """RETIRED by cf-205 C09 (D-P34) — the slot keeps the lib-consistency leg
    the old completeness arm guarded: the ten standalone tier names derive from
    TIER_WORDS (a lib edit that flips a word reddens HERE, not downstream) and
    all ten sit on the retirement ledger, so no standalone tier address can
    silently return to the authorized surface. The per-role tier completeness
    is now the composed 40-cell matrix's law."""
    derived = set(TIER_WORDS) | {f"{w}-q435" for w in TIER_WORDS}
    assert set(STANDALONE_TIER_SUFFIXES) == derived, \
        f"the standalone-tier ledger must be the five words over both lanes, got {STANDALONE_TIER_SUFFIXES}"
    assert derived <= set(A.ROUTE_RETIRED_CF205_V3), \
        f"standalone tier names missing from the C09 retirement ledger: {sorted(derived - set(A.ROUTE_RETIRED_CF205_V3))}"
    assert not (derived & set(A.ROUTE_SUFFIXES)), \
        f"a standalone tier name is back on the authorized grammar: {sorted(derived & set(A.ROUTE_SUFFIXES))}"
    # The live-render absence is graded single-owned by the C09 ledger arm
    # (one red per missing byte, per the C03-era stamp-scope discipline).


def test_c03_no_composed_alias_names():
    """Non-composition regression (chunks/C03.md Tests, RESEARCH R2 §3): the
    grammar's difficulty and urgency axes never concatenate into a model_name —
    LiteLLM aliases do not compose, and a `route:dev-hard-high` row is the
    90-row explosion the plan rejected.

    Amended by the owner rulings of 2026-12-12 (D-P32) and 2026-12-13 (D-P34,
    chunks/C09.md): the authorized surface is the 70-row grammar — role + ONE
    variant — so the suffix leg defers to ROUTE_SUFFIXES membership (all 70
    authorized; two-segment role-tier names included). The C09 law also bars
    every `*-normal` name (the base IS Normal — no -normal variant exists in
    the grammar, and the retired coord-normal must not return), while
    difficulty×urgency concatenation stays the rejected class: the
    `-(easy|hard)-` middle leg and the 3-segment model_list leg are kept, and
    an UNAUTHORIZED name (a stray `route:coord-max`, a planted
    `route:coord-easy-urgent`) still reddens — the teeth below pin both sides
    of that boundary."""
    roles = set(A.ROUTE_ROLES_CF205_V3)
    authorized = set(A.ROUTE_SUFFIXES)

    def unauth_composed(names):
        return [s for s in names
                if re.search(r"-(easy|hard)-", s)
                or (s not in authorized
                    and s.split("-")[-1] in TIER_WORDS and s.split("-")[0] in roles)]

    composed = unauth_composed(A.ROUTE_SUFFIXES)
    assert not composed, f"the authorized suffix set carries an UNAUTHORIZED composed name: {composed}"
    assert not [s for s in A.ROUTE_SUFFIXES if s.endswith("-normal")], \
        "a *-normal suffix is back on the authorized grammar — D-P34: NO -normal variant exists"
    # Teeth on the amended leg: the grammar is a BOUND set, not a blanket
    # exemption — `coord-urgent` (authorized) must pass, the 3-segment plants
    # must not, and the RETIRED `coord-normal` (a real two-segment name until
    # C09) must read as unauthorized on any future lib slip. `coord-max` names
    # no tier word, so the suffix leg cannot see it; the model_list-side tooth
    # below proves the alias-surface arm catches that shape instead.
    leaked = unauth_composed(["coord-urgent", "dev-low", "coord-normal",
                              "coord-easy-urgent", "dev-hard-high"])
    assert leaked == ["coord-normal", "coord-easy-urgent", "dev-hard-high"], (
        f"teeth: the amended suffix leg mis-graded the plant set: {leaked}")
    cfg = _cfg()
    names = [str(e.get("model_name")) for e in A.model_list(cfg)]
    bad = [n for n in names if re.search(r"[:-](easy|hard)[:-](low|normal|high|urgent|interactive)$", n)]
    assert not bad, f"concatenated alias rows in model_list: {bad}"
    planted = copy.deepcopy(cfg)
    planted["model_list"].append(_fabricated_alias("dev-hard-high", "flash-tp1", "xhigh", 3))
    assert any("dev-hard-high" in e for e in check_alias_groups(planted)), \
        "teeth: the concatenated row route:dev-hard-high escaped the alias-surface arm"
    planted2 = copy.deepcopy(cfg)
    planted2["model_list"].append(_fabricated_alias("coord-max", "glimmer-q8", "high", 2))
    assert any("coord-max" in e for e in check_alias_groups(planted2)), \
        "teeth: the unauthorized role×tier-shape row route:coord-max escaped — the D-P32 tuple is the only authorized composed set"


# --- C04: client-side effort variants -----------------------------------------


def _pack_of_alias_key(cfg, key: str):
    """The PACK family a rendered alias row belongs to (its effort word set), read off
    its api_base host; None when the row is absent or rides an unprobed pack."""
    # [AD-437 C16, dated: the pack lookup follows the row wherever the name
    # lives — route:x groups pre-F4, the impl:route:x alias target post-F4.]
    entry = next((e for e in A.model_list(cfg)
                  if str(e.get("model_name")) in (key, f"impl:{key}")), None)
    if entry is None:
        return None
    return A.effort_lane((entry.get("litellm_params") or {}).get("api_base"))


def check_catalog_variants(cfg, catalog: dict) -> list[str]:
    """The two axes compose CLIENT-side (D-P1): every cf-205 route row carries
    its pack's effort words + `off` as variants, each variant body is exactly
    `{reasoning_effort: <word>}`, and NO pre-cf-205 catalog row (trio or the
    raw surface) gains a variants key (ruling Q13/D-P22 — the trio census era
    stays intact). The graded set is the FULL 70-row grammar: cf-205 C09
    (D-P34) left the three folded legacy bases (route:research/explore/code)
    unpinned and delegated that cell to C10, whose chunk rules it with the
    data-mirror law — "data points keep the established shape: modelID == key,
    limit.context mirrors the rendered rung, variants per lane word set"
    (chunks/C10.md Goal), so the folded bases carry their pack's word set like
    every other pick. A graded row whose catalog twin is absent is the designed
    C09→C10 window (the catalog side lands with the C10 dev)."""
    errs: list[str] = []
    sep = A.route_sep(cfg)
    if not sep:
        return ["no route alias surface in the rendered config — the variant law has no lane source"]
    graded = tuple(A.ROUTE_SUFFIXES)
    for suffix in graded:
        key = f"route{sep}{suffix}"
        pack = _pack_of_alias_key(cfg, key)
        if pack is None:
            errs.append(f"{key}: not on the rendered alias surface{_owed_by([suffix])} (no pack to grade)")
            continue
        row = catalog.get(key)
        if row is None:
            errs.append(f"{key}: no catalog row (c1 parity is the set arbiter — the C09 grammar rows get "
                        "their catalog twins with C10; designed-red naming C10, chunks/C10.md)")
            continue
        variants = row.get("variants")
        if not isinstance(variants, list) or not variants:
            errs.append(f"{key}: carries no variants list (the {pack} pack word set "
                        f"{list(A.variant_words(pack))} is how the difficulty/urgency axes compose)")
            continue
        want = set(A.variant_words(pack))
        got_ids = [str(v.get("id")) for v in variants if isinstance(v, dict)]
        if set(got_ids) != want or len(got_ids) != len(set(got_ids)):
            errs.append(f"{key}: variant ids {sorted(got_ids)} != the {pack} word set {sorted(want)}")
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
        if key in {f"route{sep}{s}" for s in graded}:
            continue
        if "variants" in row:
            errs.append(f"{key}: a catalog row outside the graded grammar carries variants — Q13/D-P22 admits "
                        "the key on the cf-205 route rows (H6 grades the same scope on the diff)")
    return errs


def _fabricated_variant_case() -> tuple[dict, dict]:
    """(cfg, catalog) for a compliant slice: the full 70-row grammar rendered
    per the two SNAPSHOT tables, EVERY graded row with its lane's variant set
    (the C10 data-mirror cell included — the three folded bases carry their
    lane's word set like the other 67), plus one q435 trio row — the shape the
    absence half of the law must keep out of the variants set."""
    rows = [_fabricated_alias(s, leg, effort, pri)
            for s, (leg, effort, pri) in ROLE_MATRIX_SNAPSHOT.items()]
    rows += [_fabricated_alias(s, leg, effort, pri)
             for s, (leg, effort, pri) in ROLE_TIER_MATRIX_SNAPSHOT.items()]
    cfg = {"model_list": rows}
    graded = set(A.ROUTE_SUFFIXES)
    catalog = {}
    for entry in rows:
        name = str(entry["model_name"])
        suffix = name.split(":", 1)[1]
        leg = A.route_leg_of_host(A.lane_host(entry["litellm_params"]["api_base"]))
        pack, _engine, _host, rung = A.leg_parts(leg)
        row = {"modelID": name, "name": f"{suffix} route", "limit": {"context": rung}}
        if suffix in graded:
            row["variants"] = [{"id": w, "body": {"reasoning_effort": w}} for w in A.variant_words(pack)]
        catalog[name] = row
    catalog["qwen4-35b-radiance-urgent"] = {"modelID": "qwen4-35b-radiance", "name": "q435 urgent trio",
                                            "limit": {"context": 1048576}, "body": {"priority": 2}}
    return cfg, catalog


def test_c04_catalog_variant_vocabulary():
    """Window: green since the C04 catalog wiring, DESIGNED-RED again until
    C10 lands the 70-pick restructure (chunks/C10.md AC1/AC3): the per-lane
    word sets on every grammar twin — the three folded bases included, the
    cell C09 delegated to this chunk's data-mirror law — the exact
    `{reasoning_effort}` body, and the trio/legacy rows untouched."""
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
    stripped["route:review-full"] = {k: v for k, v in fcatalog["route:review-full"].items() if k != "variants"}
    assert any("route:review-full" in e for e in check_catalog_variants(fcfg, stripped)), \
        "teeth: a new row stripped of its variants escaped"
    # The C10 cell: the folded bases joined the graded set with the data-mirror
    # ruling (chunks/C10.md Goal) — a stripped route:research must redden too.
    folded = dict(fcatalog)
    folded["route:research"] = {k: v for k, v in fcatalog["route:research"].items() if k != "variants"}
    assert any("route:research" in e for e in check_catalog_variants(fcfg, folded)), \
        "teeth: a folded base stripped of its variants escaped — the C10 era grades all 70 twins"
    assert not errs, f"C04 variant-vocabulary failure (chunks/C04.md AC3): {errs}"


def test_c04_variant_presence_scope_is_catalog_wide():
    """The absence half of the same law, graded on the LIVE catalog alone: the
    gpu-ai rows carrying `variants` are never a trio and never an off-grammar
    row — under the C10 catalog era (D-P34) all 70 grammar twins carry variants
    (the variant arm above grades presence), and this leg keeps the key off
    every raw pick, trio included (D-P35 Q3: the 110 raw picks stay
    byte-untouched this run)."""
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
# The alias table's placement law, cf-205 C11 era (owner ruling D-P34, dated
# 2026-12-13): every grammar row sits STRICTLY ABOVE the `(hosted)` row, the
# table opens with the owner-order head `route:coord`, and the rows follow the
# derived ROUTE_SUFFIXES order. HISTORY (this anchor retired WITH the row it
# named): the C04/C07 law was "the cf-205 rows land ABOVE `route:dense-local`"
# — a product of the M1[AC4] 600-char `Qwen Dense`↔hosted window, span 594 at
# the C07 era, 3736 if a row inserted itself between dense and hosted. D-P34
# retires route:dense-local itself, so the pair re-measures 4647 in the C11
# shape (test-session sim, 2026-12-13) and M1's window re-anchored onto the
# picker mapping; placement is graded here, where the rows are.
DOCTRINE_DENSE_ANCHOR = "| `route:dense-local` |"  # retired dated 2026-12-13 (D-P34) — history name only
DOCTRINE_HOSTED_ANCHOR = "| (hosted) |"
DOCTRINE_FIRST_ROW_ANCHOR = "| `route:coord` |"
# The dated-retirement row shape is the shipped route:fn precedent ("| `route:fn`
# (retired 2026-12-07) |"): the closing backtick is followed by the retirement
# note, so retirement rows NEVER match DOCTRINE_ROW — the live-census and the
# per-row legs grade the live table alone.
DOCTRINE_RETIREMENT_ROW = re.compile(
    r"^\|\s*`(route:[a-z0-9-]+)`\s*\(retired\s+(\d{4}-\d{2}-\d{2})[^)]*\)\s*\|(.*)$")
DOCTRINE_RUNG_TEXT = re.compile(r"rung\s+(\d+)")
DOCTRINE_RETIREMENT_DATE = "2026-12-13"  # the D-P34 retirement round (chunks/C11.md Tasks-2)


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
    """The C11 placement law: grammar rows strictly above `(hosted)`, opening
    with the owner-order head route:coord, in the derived ROUTE_SUFFIXES order
    (subset-tolerant on the tail so the rewrite window reads as owed rows, not
    as a broken law)."""
    lines = text.splitlines()
    hosted = next((i for i, l in enumerate(lines) if l.startswith(DOCTRINE_HOSTED_ANCHOR)), None)
    if hosted is None:
        return ["the alias table lost the `(hosted)` anchor row — the C11 placement law has no "
                "ceiling; re-anchor via the test session"]
    parsed = [(i, DOCTRINE_ROW.match(l).group(1).split(":", 1)[1])
              for i, l in enumerate(lines) if DOCTRINE_ROW.match(l)]
    grammar = [(i, s) for i, s in parsed if s in set(A.ROUTE_SUFFIXES)]
    if not grammar:
        return ["the alias table carries no parseable grammar rows — the placement law is unenforceable "
                "(the trio per-row legs are already red naming C11)"]
    errs = []
    below = [s for i, s in grammar if i > hosted]
    if below:
        errs.append(f"{len(below)} grammar alias row(s) filed at/below the `(hosted)` row: {sorted(below)} — "
                    "the C11 law (chunks/C11.md AC1/AC4) puts every grammar row ABOVE the hosted row; "
                    "the `(hosted)` row stays the table's last row")
    first = next((i for i, l in enumerate(lines) if l.startswith(DOCTRINE_FIRST_ROW_ANCHOR)), None)
    if first is None or first > hosted:
        errs.append("the owner-order head row `route:coord` is absent or below the hosted row — the C11 "
                    "rewrite lands the table in the owner's role order (D-P34), opening with coord")
    seen, order = set(), []
    for _i, s in grammar:
        if s not in seen:
            seen.add(s)
            order.append(s)
    want = [s for s in A.ROUTE_SUFFIXES if s in seen]
    if order != want:
        errs.append("the alias table's grammar rows are not in the owner's role order (D-P34: roles "
                    "coord,explore,research,plan,test,code,dev,review-full,deploy,debug × variants "
                    "base,-low,-high,-urgent,-interactive,-hard,-easy) — designed-red naming C11: the "
                    "C04-era table opened `coord-easy` and grouped the composed rows last; the rewrite "
                    "re-cuts the block (chunks/C11.md Tasks-1)")
    return errs


def check_doctrine_live_census(rows: dict) -> list[str]:
    """chunks/C11.md AC1: the LIVE alias table is exactly the 70 grammar rows —
    a retired key (or any stranger) filed in live shape is the retired-string
    ban's red. The 16 retirements belong to the dated RETIREMENT ledger, whose
    row shape this parser cannot see (see DOCTRINE_RETIREMENT_ROW)."""
    extra = sorted(set(rows) - set(A.ROUTE_SUFFIXES))
    if extra:
        return [f"{len(extra)} non-grammar key(s) on the live alias table: {extra} — designed-red naming "
                "C11 (chunks/C11.md AC1: zero retired-key rows in the live table; the 16 retirements move "
                "to the dated retirement ledger)"]
    return []


def check_doctrine_retirements(text: str) -> list[str]:
    """AC1 + chunks/C11.md Tasks-2: every ROUTE_RETIRED_CF205_V3 key carries
    exactly one dated 2026-12-13 (D-P34) retirement row. The runner record
    additionally keeps the D17 effective-at-transition law and records the T1
    successor recommendation `route:coord` (the reconcile-High lineage) — the
    chunk names both, so both are gradeable bytes of the doctrine."""
    recs: dict[str, list[tuple[str, str]]] = {}
    for line in text.splitlines():
        m = DOCTRINE_RETIREMENT_ROW.match(line)
        if m:
            recs.setdefault(m.group(1).split(":", 1)[1], []).append((m.group(2), m.group(3)))
    errs = []
    for key in A.ROUTE_RETIRED_CF205_V3:
        hits = recs.get(key, [])
        if len(hits) != 1:
            errs.append(f"route:{key} has {len(hits)} retirement rows, want exactly 1 dated row — "
                        "designed-red naming C11 (chunks/C11.md AC1: retirements recorded dated)")
            continue
        date, _rest = hits[0]
        if date != DOCTRINE_RETIREMENT_DATE:
            errs.append(f"route:{key} retirement row dated {date}, want {DOCTRINE_RETIREMENT_DATE} "
                        "(the D-P34 round of the 3rd reopen)")
    stranger = sorted(set(recs) - set(A.ROUTE_RETIRED_CF205_V3) - {"fn"})
    if stranger:
        errs.append(f"retirement ledger carries non-D-P34 keys {stranger} — a grammar row is retired; "
                    "only the 16-key ledger and the pre-existing dated fn row may stand")
    runner = recs.get("runner", [])
    if len(runner) == 1:
        _date, rest = runner[0]
        if "transition" not in rest.lower():
            errs.append("route:runner retirement row lost the D17 effective-at-transition law "
                        "(the loop row keeps the served literal until T1)")
        if "`route:coord`" not in rest:
            errs.append("route:runner retirement row lost the recorded T1 successor recommendation "
                        "`route:coord` (chunks/C11.md Tasks-2 — the recommendation this run leaves T1)")
    return errs


def check_doctrine_rungs(text: str, aliases: dict) -> list[str]:
    """AC4 rung law: a rung number stated in a grammar row must equal that row's
    rendered extra_body.priority (the unstamped engine 0 reads as 0), and every
    row that RENDERS a stamp must state its rung — the ladder doctrine and the
    chart bytes are one fact. Pre-existing era rows already read this way, so
    the leg holds green across the rewrite window."""
    errs = []
    rows = doctrine_alias_rows(text)
    for suffix in A.ROUTE_SUFFIXES:
        hits = rows.get(suffix, [])
        entry = aliases.get(suffix)
        if len(hits) != 1 or entry is None:
            continue  # the per-row trio legs own missing/duplicate reporting
        nums = DOCTRINE_RUNG_TEXT.findall(hits[0])
        eb = (entry.get("litellm_params") or {}).get("extra_body")
        rendered = eb.get("priority") if isinstance(eb, dict) else None
        if nums:
            want = 0 if rendered is None else rendered
            for n in nums:
                if int(n) != want:
                    errs.append(f"route:{suffix} doctrine row states rung {n}, the render answers "
                                f"extra_body.priority={rendered!r} (AC4: rung text vs rendered byte)")
        elif rendered is not None:
            errs.append(f"route:{suffix} renders extra_body.priority={rendered} but the doctrine row "
                        f"states no rung — every stamped row names its rung text (AC4): {hits[0][:90]!r}")
    return errs


def test_cf205_alias_trio_parity():
    """The trio rule over the 70-row grammar (cf-205 C04/C05 era, re-scoped by
    C09/D-P34 to iterate A.ROUTE_SUFFIXES; the doctrine legs land with C11):
    for each authorized alias the three surfaces agree — the chart alias row
    pins a lane, its catalog twin exists (c1's arbiter, landed by C10), and the
    pipeline-models alias table names it EXACTLY ONCE resolving to that lane's
    RAW served id. The C11 wave adds the doctrine-table laws to the same arm:
    live census (the 70 grammar rows only — the retired-string ban), owner role
    order, the 16 dated retirement rows (runner's carrying the D17 transition
    law + the `route:coord` recommendation), and the AC4 rung-text-vs-render
    equality. A row pointing at `gpu-ai/route:*` stays T1's flip (c3 law)."""
    cfg = _cfg()
    aliases = A.route_alias_entries(cfg)
    catalog = A.catalog_route_rows()
    text = PM_SRC.read_text(encoding="utf8")
    rows = doctrine_alias_rows(text)
    errs: list[str] = []
    for suffix in A.ROUTE_SUFFIXES:
        entry = aliases.get(suffix)
        if entry is None:
            errs.append(f"route:{suffix} absent from the rendered alias surface{_owed_by([suffix])}")
            continue
        served = A.engine_id(entry)
        if f"route:{suffix}" not in catalog and f"route-{suffix}" not in catalog:
            errs.append(f"route:{suffix} has no catalog row (c1 parity — the catalog twin lands with C10; "
                        "designed-red naming C10, chunks/C10.md)")
        hits = rows.get(suffix, [])
        if len(hits) != 1:
            errs.append(f"route:{suffix} appears {len(hits)}× in the alias table, want exactly 1 "
                        "(the doctrine row lands with C11 — designed-red naming C11, chunks/C11.md)")
            continue
        rest = hits[0]
        # [AD-437 REWORK route-centric redo (owner ruling 44, C12): the per-row
        # raw-id equivalence retired with the resolves-to spelling — only the two
        # M1-pinned cells keep the gpu-ai/<served-id> literal, and every OTHER
        # row must carry NO gpu-ai/ raw-id at all. The served id is still READ
        # off the render, never recalled.]
        if suffix in ("plan", "code"):
            if f"gpu-ai/{served}" not in rest:
                errs.append(f"route:{suffix} lost the backend-read pin (want gpu-ai/{served}) — "
                            "M1's two literal cells survive the redo per the rework ruling")
        elif "gpu-ai/" in rest:
            errs.append(f"route:{suffix} still names a gpu-ai raw id — the route-centric redo keeps "
                        "the literal in the route:plan/route:code cells ONLY (owner ruling 44)")
        if "gpu-ai/route:" in rest:
            errs.append(f"route:{suffix} resolves to a route: id — the flip is T1's (c3 law)")
    errs += check_doctrine_placement(text)
    errs += check_doctrine_live_census(rows)
    errs += check_doctrine_retirements(text)
    errs += check_doctrine_rungs(text, aliases)
    # --- teeth (the F16 non-vacuity law, every one era-robust: each plant must
    # redden its checker in the pre-C11 table AND the C11 rewrite) -----------
    # The flipped-row plant reads the served id OFF THE RENDER and rides a PINNED
    # cell (route:code keeps the gpu-ai literal post-redo; a lane move changes
    # which id, never the law that a route: id under gpu-ai/ is refused).
    code_served = f"`gpu-ai/{A.engine_id(aliases['code'])}`" if "code" in aliases else None
    planted = text
    if code_served:
        lines = text.splitlines(keepends=True)
        for i, ln in enumerate(lines):
            if ln.startswith("| `route:code`") and code_served in ln:
                lines[i] = ln.replace(code_served, "`gpu-ai/route:planning`", 1)
                break
        planted = "".join(lines)
    if planted != text:
        prows = doctrine_alias_rows(planted)
        assert prows.get("code") and "gpu-ai/route:" in prows["code"][0], \
            "teeth harness: the flipped-row plant did not land"
    else:
        assert code_served and code_served in text, \
            "teeth: no pinned cell carrying the rendered served id to flip — the doctrine table drifted from the chart"
    hosted_line = next(l for l in text.splitlines() if l.startswith(DOCTRINE_HOSTED_ANCHOR))
    misfiled = text.replace(hosted_line, hosted_line + "\n"
                            + "| `route:coord-low` | `gpu-ai/qwen4-35b-radiance` → fail loud | misplaced plant |", 1)
    assert any("at/below the `(hosted)` row" in e for e in check_doctrine_placement(misfiled)), \
        "teeth: a grammar row filed below the hosted row escaped the C11 placement law"
    # Order tooth: swap the first ADJACENT pair of grammar rows (retired rows
    # may interleave the early table, so adjacency is sought, not assumed).
    # The pre-C11 table reads already-broken to this leg (its order leg is the
    # designed C11 red), so the assert proves the leg FIRES; at the C11 bytes
    # the same plant is what a one-row mis-sort looks like.
    lines = text.splitlines()
    is_grammar = [bool(DOCTRINE_ROW.match(l)) and
                  DOCTRINE_ROW.match(l).group(1).split(":", 1)[1] in set(A.ROUTE_SUFFIXES)
                  for l in lines]
    pair = next(((lines[i], lines[i + 1]) for i in range(len(lines) - 1)
                 if is_grammar[i] and is_grammar[i + 1]), None)
    assert pair, "teeth impossible — the alias table holds no adjacent grammar rows yet"
    swapped = text.replace(pair[0] + "\n" + pair[1], pair[1] + "\n" + pair[0], 1)
    assert swapped != text and any("owner's role order" in e for e in check_doctrine_placement(swapped)), \
        "teeth: swapping two adjacent grammar rows escaped the owner-order leg"
    retired_back = text.replace(hosted_line, "| `route:planning` | "
                                "`gpu-ai/qwen3.8-flash-next-radiance-long-context` → fail loud "
                                "| re-added plant |\n" + hosted_line, 1)
    assert any("non-grammar key" in e for e in check_doctrine_live_census(doctrine_alias_rows(retired_back))), \
        "teeth: a retired key re-filed in live-table shape escaped the census ban (chunks/C11.md AC1)"
    # The retirement ledger: a fabricated complete ledger passes (the pin is
    # satisfiable), dropping one row or re-dating one reddens the same checker.
    ledger = "| Route | Retired id | Disposition |\n|---|---|---|\n" + "\n".join(
        f"| `route:{k}` (retired {DOCTRINE_RETIREMENT_DATE}, D-P34) | `gpu-ai/qwen4-35b-radiance` | "
        f"fabricated disposition — transition law, recommendation `route:coord` |"
        for k in A.ROUTE_RETIRED_CF205_V3)
    assert not check_doctrine_retirements(ledger), \
        f"the retirement ledger cannot be satisfied — the checker is broken: {check_doctrine_retirements(ledger)}"
    assert any("want exactly 1 dated row" in e for e in check_doctrine_retirements(
        ledger.replace(f"| `route:coord-normal` (retired {DOCTRINE_RETIREMENT_DATE}, D-P34)",
                       f"| `route:coord-normal` (retired {DOCTRINE_RETIREMENT_DATE}"))), \
        "teeth: a retirement row whose dated note was mangled escaped the ledger (the regex must see the date)"
    assert any("want exactly 1 dated row" in e
               for e in check_doctrine_retirements("\n".join(
                   l for l in ledger.splitlines() if not l.startswith("| `route:runner`")))), \
        "teeth: a dropped retirement row escaped the ledger"
    assert any(DOCTRINE_RETIREMENT_DATE in e for e in check_doctrine_retirements(
        ledger.replace(f"(retired {DOCTRINE_RETIREMENT_DATE}, D-P34)", "(retired 2026-12-07, D-P34)", 1))), \
        "teeth: a re-dated retirement row escaped the dated-ledger law"
    rung_planted, rung_subs = re.subn(r"(route:coord-urgent`[^\n]*?rung )2", r"\g<1>9", text, count=1)
    assert rung_subs == 1 and any("coord-urgent" in e for e in check_doctrine_rungs(rung_planted, aliases)), \
        "teeth: a rung number flipped away from the rendered priority escaped the AC4 rung law"
    assert not errs, f"cf-205 trio-rule parity failure: {errs}"


# --- C07/C09: the composed role×tier matrix (owner rulings D-P32, D-P34/D-P35) --
#
# The urgency leg at each role's BASE difficulty. Deliberately its own SNAPSHOT
# dict, not extra cells of ROLE_MATRIX_SNAPSHOT: `check_role_matrix` and
# `test_c02_coord_priority_is_the_live_top_rung` iterate that table's exact keys,
# and the composed keys must never enter them (chunks/C07.md Tests-6).
#
# cf-205 C09 (D-P34) grows the table from C07's 24 rows to the 40 tier cells of
# the grammar (10 roles × {interactive, urgent, high, low} — no -normal): the 23
# surviving C07 cells are byte-frozen, `route:coord-high` returns to the
# uniform grid (q435 `high` at rung 2, mirroring the landed coord-urgent shape
# — the C07 minus-row law is superseded), and the four new roles add 16 legs
# (D-P35 Q2: tier rows COPY the base effort byte exactly — explore/research
# `medium`, plan `xhigh`, code OMITTED so the lane default answers — with the
# long-context rungs 3/3/3/0 in tier order interactive/urgent/high/low).
#
# Each row copies its role's BASE-row lane + effort byte exactly — coord high,
# dev/review/code OMIT, test/deploy/debug xhigh, explore/research medium, plan
# xhigh — with `extra_body.priority` at the Option-A rung for the tier, the
# explicit 0s STAMPED (the landed route:normal idiom). The KNOWN ACCEPTED LIMIT
# (owner-accepted, D-P32, continued by D-P34): a composed DIFFICULTY+tier
# request rides the base row's lane — the client effort-variant override works
# through LiteLLM, a lane-switch does not.
ROLE_TIER_MATRIX_SNAPSHOT: dict[str, tuple[str, str | None, int]] = {
    "coord-interactive":    ("glimmer-q8", "high", 2),
    "coord-urgent":         ("glimmer-q8", "high", 2),
    "coord-high":           ("glimmer-q8", "high", 2),
    "coord-low":            ("glimmer-q8", "high", 0),
    "explore-interactive":  ("flash-tp1", "medium", 3),
    "explore-urgent":       ("flash-tp1", "medium", 3),
    "explore-high":         ("flash-tp1", "medium", 3),
    "explore-low":          ("flash-tp1", "medium", 0),
    "research-interactive": ("flash-tp1", "medium", 3),
    "research-urgent":      ("flash-tp1", "medium", 3),
    "research-high":        ("flash-tp1", "medium", 3),
    "research-low":         ("flash-tp1", "medium", 0),
    "plan-interactive":     ("flash-tp1", "xhigh", 3),
    "plan-urgent":          ("flash-tp1", "xhigh", 3),
    "plan-high":            ("flash-tp1", "xhigh", 3),
    "plan-low":             ("flash-tp1", "xhigh", 0),
    "test-interactive":     ("glimmer-q8", "xhigh", 2),
    "test-urgent":          ("glimmer-q8", "xhigh", 2),
    "test-high":            ("glimmer-q8", "xhigh", 2),
    "test-low":             ("glimmer-q8", "xhigh", 0),
    "code-interactive":     ("flash-tp1", None, 3),
    "code-urgent":          ("flash-tp1", None, 3),
    "code-high":            ("flash-tp1", None, 3),
    "code-low":             ("flash-tp1", None, 0),
    "dev-interactive":      ("flash-tp1", None, 3),
    "dev-urgent":           ("flash-tp1", None, 3),
    "dev-high":             ("flash-tp1", None, 3),
    "dev-low":              ("flash-tp1", None, 0),
    "review-full-interactive": ("flash-tp1", None, 3),
    "review-full-urgent":      ("flash-tp1", None, 3),
    "review-full-high":        ("flash-tp1", None, 3),
    "review-full-low":         ("flash-tp1", None, 0),
    "deploy-interactive":   ("glimmer-q8", "xhigh", 2),
    "deploy-urgent":        ("glimmer-q8", "xhigh", 2),
    "deploy-high":          ("glimmer-q8", "xhigh", 2),
    "deploy-low":           ("glimmer-q8", "xhigh", 0),
    "debug-interactive":    ("glimmer-q8", "xhigh", 2),
    "debug-urgent":         ("glimmer-q8", "xhigh", 2),
    "debug-high":           ("glimmer-q8", "xhigh", 2),
    "debug-low":            ("glimmer-q8", "xhigh", 0),
    # cf-259 C03 (Q12/D18): the review-chunk tier cells ride the q435 leg —
    # the live q435 top rung is 2 (the catalog trio's -urgent rung, read live
    # by lane_top_rungs), low stamps 0, and the effort word follows the review
    # family's None posture (the variant law grades the catalog word sets).
    "review-chunk-interactive": ("glimmer-q8", None, 2),
    "review-chunk-urgent":      ("glimmer-q8", None, 2),
    "review-chunk-high":        ("glimmer-q8", None, 2),
    "review-chunk-low":         ("glimmer-q8", None, 0),
}


def test_c09_keep_remove_add_ledger():
    """The chunks/C09.md ledger as ONE arm (C08 SNAPSHOT pattern): the grammar
    derives 70 = 44 KEPT + 26 ADDED, the 16 RETIRED keys are disjoint from it
    and land in model_list AND the fallback map NOWHERE, and every kept/added
    cell agrees with the lib's lane law (route_lane_v3). Byte-equality of the
    44 kept rows against the merge-parent blob is the reviewer's law (AC1);
    the rendered bytes of all 70 cells are graded by the two matrix arms.
    Designed-red naming C09 until the restructure lands: pre-dev the 26 added
    rows are absent and the 16 retired rows (and 9 of their chain entries) are
    still present.
    cf-259 C03 re-pin (2026-12-14, Q12/D18): the era is 77 = 44 KEPT + 26 + 7
    — the arithmetic DERIVES over both dated ADDED ledgers, no recalled total,
    and the cf-205 ledgers stay byte-frozen (the d6 arm grades that).
    AD-296 C01 re-pin (2026-12-17, Q11): the era stays 77 rows — the rename
    moves review -> review-full through the THIRD dated ledger pair, so the
    arithmetic now derives over three ADDED ledgers (kept 37) and grades the
    seven AD-296 retired keys out of the alias surface AND the fallback map."""
    cfg = _cfg()
    # cf-259 C03 re-pin (Q12/D18): the arithmetic derives over ALL dated
    # ADDED ledgers — the cf-205 wave's 26 keys, the cf-259 wave's seven, and
    # the AD-296 rename's seven — never over a recalled total (the derive-don't-
    # recall law; d6 grades the absence of a hardcoded census count here).
    total = len(A.ROUTE_ROLES_CF205_V3) * len(A.ROUTE_VARIANTS_CF205_V3)
    added_205, added_259, added_296 = (len(A.ROUTE_ADDED_CF205_V3),
                                       len(A.ROUTE_ADDED_CF259_V3),
                                       len(A.ROUTE_ADDED_AD296_V3))
    kept = [s for s in A.ROUTE_SUFFIXES
            if s not in set(A.ROUTE_ADDED_CF205_V3) | set(A.ROUTE_ADDED_CF259_V3)
            | set(A.ROUTE_ADDED_AD296_V3)]
    assert len(A.ROUTE_SUFFIXES) == total and added_205 == 26 and added_259 == 7 \
        and added_296 == 7 \
        and len(kept) == total - added_205 - added_259 - added_296, \
        (f"grammar arithmetic moved: {len(A.ROUTE_SUFFIXES)} authorized "
         f"({len(A.ROUTE_ROLES_CF205_V3)} bases x {len(A.ROUTE_VARIANTS_CF205_V3)} keys), "
         f"added {added_205}+{added_259}+{added_296} across the three dated ledgers, kept {len(kept)} — "
         f"want the derived total and the named ledger sizes")
    assert len(A.ROUTE_RETIRED_CF205_V3) == 16, f"retirement ledger is {len(A.ROUTE_RETIRED_CF205_V3)}, want 16"
    assert len(A.ROUTE_RETIRED_AD296_V3) == 7, f"AD-296 retirement ledger is {len(A.ROUTE_RETIRED_AD296_V3)}, want 7"
    assert not set(A.ROUTE_RETIRED_CF205_V3) & set(A.ROUTE_SUFFIXES), \
        "a retired key is back on the authorized grammar"
    assert not set(A.ROUTE_RETIRED_AD296_V3) & set(A.ROUTE_SUFFIXES), \
        "an AD-296-retired review key is back on the authorized grammar"
    assert set(A.ROUTE_ADDED_CF205_V3) <= set(A.ROUTE_SUFFIXES), "an added key left the grammar"
    assert set(A.ROUTE_ADDED_AD296_V3) <= set(A.ROUTE_SUFFIXES), "a review-full key left the grammar"
    assert (set(LEGACY_RETIRED_SUFFIXES) | set(STANDALONE_TIER_SUFFIXES) | {"coord-normal"}
            == set(A.ROUTE_RETIRED_CF205_V3)), "the three retirement lists are no longer the 16-key ledger"
    # The SNAPSHOT leg columns agree with the lib's backend law (table-vs-law).
    for table in (ROLE_MATRIX_SNAPSHOT, ROLE_TIER_MATRIX_SNAPSHOT):
        for suffix, (leg, _effort, _pri) in table.items():
            assert A.route_lane_v3(suffix) == leg, \
                f"route:{suffix}: SNAPSHOT backend leg {leg!r} disagrees with the grammar law " \
                f"{A.route_lane_v3(suffix)!r}"
    assert set(ROLE_MATRIX_SNAPSHOT) | set(ROLE_TIER_MATRIX_SNAPSHOT) == set(A.ROUTE_SUFFIXES), \
        "the two SNAPSHOT tables no longer cover the grammar exactly"
    # The 16 retired keys absent from model_list AND the fallback map.
    errs = check_retired_absent(cfg)
    # Fabricated controls (F16): a re-planted retired row AND a re-planted
    # retired chain source must both redden the same checker; a stranger row
    # must not be named by it (the ledger is keyed, not blanket). The victim is
    # coord-normal — absent from today's render AND chain, so the plants
    # discriminate in BOTH windows (pre-dev it is nowhere; post-dev it must
    # stay nowhere).
    planted_row = copy.deepcopy(cfg)
    planted_row["model_list"].append(_fabricated_alias("coord-normal", "glimmer-q8", "high", 0))
    assert any("coord-normal" in e for e in check_retired_absent(planted_row)), \
        "teeth: a re-planted route:coord-normal row escaped the retirement ledger"
    planted_src = copy.deepcopy(cfg)
    rs = planted_src.setdefault("router_settings", {})
    chain = A.normalize_fallbacks(rs)
    assert "__shape__" not in chain and chain, "teeth harness: no chain to plant into"
    rs["context_window_fallbacks"] = [{k: v} for k, v in chain.items()] + \
        [{"route:coord-normal": ["lane:swift-tp1-1m"]}]
    assert any("route:coord-normal" in e for e in check_retired_absent(planted_src)), \
        "teeth: a re-planted retired chain source escaped the retirement ledger"
    stranger = copy.deepcopy(cfg)
    stranger["model_list"].append(_fabricated_alias("coord-max", "glimmer-q8", "high", 2))
    assert check_retired_absent(stranger) == check_retired_absent(cfg), \
        "teeth: the ledger named a stranger row — it must be keyed to the 16, not blanket"
    assert not errs, f"C09 keep/remove/add ledger failure (chunks/C09.md AC1/AC2): {errs}"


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
    for suffix, (leg, effort, priority) in ROLE_TIER_MATRIX_SNAPSHOT.items():
        pack = PACK_OF_LEG[leg]
        tier = suffix.rsplit("-", 1)[1]
        want = top_rungs[pack] if TIER_WORDS.index(tier) < 3 else 0
        if priority != want:
            errs.append(f"route:{suffix} SNAPSHOT rung {priority} is not Option A's rung for tier {tier} "
                        f"on the {pack} pack (live top rung {top_rungs[pack]}, else 0) — the ladder moved, "
                        "which is an owner act: re-pin this table through the test session")
        entry = aliases.get(suffix)
        if entry is None:
            errs.append(f"route:{suffix} missing{_owed_by([suffix])}")
            continue
        params = entry.get("litellm_params") or {}
        errs += _backend_cell(suffix, entry, leg)
        got_effort = params.get("reasoning_effort")
        if got_effort != effort:
            errs.append(f"route:{suffix} reasoning_effort {got_effort!r}, base-row byte {effort!r}"
                        + (" — the omission IS the matrix cell: the dev/review-full bases carry no effort "
                           "and the composed copy keeps it (lane default answers, D-P11 idiom)"
                           if effort is None else ""))
        eb = params.get("extra_body")
        got_pri = eb.get("priority") if isinstance(eb, dict) else None
        if got_pri != want:
            errs.append(f"route:{suffix} extra_body.priority {got_pri!r}, want {want} (tier {tier} on the "
                        f"{pack} pack under Option A/D-P12; a 0 rung is STAMPED, the landed route:normal idiom)")
    return errs


def check_role_tier_fallbacks(cfg) -> list[str]:
    """D15 chain duty AFTER the AD-437 REWORK rung-revert (DECISIONS REWORK
    replan: all 77 route rows render 1048576): the top rung is terminal and
    entry-free, so NO route row is a chain source — the map carries only the
    below-top LANE rows (the full-source census is test_fallback_chain's leg;
    here the composed-tier slice is graded for refusals). The pre-revert arm
    (below-top Smart rows step up and OWED entries) rode the rejected 524288
    conversion and is retired with it. The terminal derives from the render,
    never a recalled engine literal."""
    rs = cfg.get("router_settings") or {}
    chain = A.normalize_fallbacks(rs)
    if "__shape__" in chain:
        return [f"context_window_fallbacks shape broken (C07 leg): {chain['__shape__']}"]
    sep = A.route_sep(cfg) or ":"
    errs = []
    route_sources = sorted(k for k in chain if route_suffix_of(k))
    if route_sources:
        errs.append(f"route chain sources {route_sources[:4]}… ({len(route_sources)}) — after the "
                    "rung revert every route row sits on the terminal 1048576 rung and takes NO "
                    "fallback entry (DECISIONS REWORK: 'Those should all remain 1m')")
    return errs


def _role_tier_cfg() -> dict:
    """A config whose composed-tier slice is cell-perfect: the grammar rows built per
    the SNAPSHOT and NO route chain entries (the rung-revert shape — the terminal rung
    is entry-free; lane sources are test_fallback_chain's surface, not this sim's)."""
    rows = [_fabricated_alias(s, leg, effort, pri)
            for s, (leg, effort, pri) in ROLE_TIER_MATRIX_SNAPSHOT.items()]
    return {"model_list": rows, "router_settings": {"context_window_fallbacks": []}}


def test_c07_role_tier_matrix_snapshot():
    """The composed tier matrix read as bytes (owner rulings D-P32, grown by
    D-P34/D-P35 to the 40 grammar cells — chunks/C07.md AC1/AC2 + C09.md):
    lane / effort-or-omission / stamped Option-A priority against the rendered
    config, plus the rung-revert refusal leg: no route row carries a D15 entry
    (all 77 render the terminal 1048576 rung — DECISIONS REWORK). The pre-revert
    Smart-entry census retired with the rejected conversion."""
    cfg = _cfg()
    rungs = A.lane_top_rungs(cfg)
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
        {"route:coord-interactive": ["lane:swift-tp1-1m"]}]
    assert any("route:coord-interactive" in e for e in check_role_tier_fallbacks(nofb)), \
        "teeth: a planted route entry (Smart-base suffix) escaped the refusal leg (rung-revert doctrine)"
    terminal = _role_tier_cfg()
    terminal["router_settings"]["context_window_fallbacks"].append(
        {"route:review-full-high": ["lane:swift-tp1-1m"]})
    assert any("route:review-full-high" in e for e in check_role_tier_fallbacks(terminal)), \
        "teeth: a fallback entry planted on a Fast-leg (top-rung) composed row escaped (rung-VALUE doctrine)"
    assert not errs, f"C07 role×tier SNAPSHOT failure (chunks/C07.md AC1/AC2): {errs}"


# --- C08: the lane pipe renames (owner rulings D-P34/D-P35, chunks/C08.md) -------------
#
# The 9 lane deployment rows rename lane-* -> lane:<name> (pipe form, the Q1 word
# lane:1m SETTLED that same day, three-slot re-spelled by C13); the hop siblings
# SURVIVE, so every renamed row must
# still carry its ruled engine wire id and api_base host, and model_group_alias
# keeps its raw-served-id KEYS with the new names as VALUES. The arm grades the
# lib LANE_RENAME SNAPSHOT against the rendered config — the C08 chunk's "zero
# other byte changes to any lane row" law read as bytes, not prose.


def check_lane_rename(cfg) -> list[str]:
    errs: list[str] = []
    # [AD-437 C07 convergence: the lane surface is filtered by NAME class, not
    # host class — the C06 glimmer packs ride gpu-glimmer-* hosts outside
    # LANE_HOST_RE, and this checker grades the SNAPSHOT's names, whatever host
    # family they sit on.]
    lanes = {str(e.get("model_name")): e for e in A.model_list(cfg)
             if A.is_lane_name(str(e.get("model_name", "")))}
    backends = {new: (engine, host) for (new, engine, host) in A.LANE_RENAME.values()}
    # The SNAPSHOT's backend column must agree with the live catalog trio table:
    # a drift here means the SNAPSHOT went stale, not that the config moved.
    # [AD-437 C07 convergence: the no-trio set is NO_CATALOG_TRIO_ENGINES —
    # the surviving AD-401 breakout + the two C06 glimmer packs (nemochonk
    # retired with the C05 drop); the trio_ids side is the C07-pruned catalog.]
    trio_ids = set(A.lane_context_rungs())
    if {engine for (_new, engine, _host) in A.LANE_RENAME.values()} != trio_ids | set(A.NO_CATALOG_TRIO_ENGINES):
        return ["LANE_RENAME's engine column disagrees with the catalog trio table — "
                "the SNAPSHOT needs a test-session re-pin against the live ids, never a silent config chase"]
    # [cf-205 C13, dated: every LANE_RENAME key is a retired spelling now — the C12
    # wave's two cf-255 IDENTITY rows moved with the three-slot law, so all eleven keys
    # are stale names and any one of them on the lane surface is a half-landed rename.]
    stale = sorted(set(lanes) & {old for old, new in A.LANE_NAMES.items() if old != new})
    if stale:
        errs.append(f"lane rows still carry retired-era names: {stale} — the D-P38..D-P41 "
                    "three-slot rename has not landed (designed-red naming C13)")
    missing = sorted(set(backends) - set(lanes))
    if missing:
        errs.append(f"ruled lane names absent from the surface: {missing}")
    extra = sorted(set(lanes) - set(backends))
    if extra:
        errs.append(f"lane rows outside the ruled snapshot: {extra}")
    for name, e in lanes.items():
        if name not in backends:
            continue
        want_engine, want_host = backends[name]
        if A.engine_id(e) != want_engine:
            errs.append(f"{name}: engine {A.engine_id(e)!r}, ruled backend {want_engine!r} — the rename "
                        "keeps every hop (zero backends retire)")
        if not str((e.get("litellm_params") or {}).get("api_base", "")).startswith(f"http://{want_host}."):
            errs.append(f"{name}: api_base left hop {want_host} ({(e.get('litellm_params') or {}).get('api_base')!r})")
    alias = A.alias_map(cfg)
    # [AD-437 C16, dated: F4 (DECISIONS :52) adds the 77 grammar keys to the
    # alias surface — the trio keys stay byte-unchanged BESIDE them. The check
    # separates the two classes and pins both halves.]
    route_keys = {k for k in alias if route_suffix_of(k)}
    # [AD-437 RQ8 (DECISIONS :59, 2026-12-22): the F4 grammar-alias keys are
    # DROPPED — the surface returns to the trio-only law (raw served ids
    # renamed to the lane groups); a grammar key back on the map is again the
    # §2b double-carry class the uniqueness law bars.]
    if (set(alias) - route_keys) != trio_ids or route_keys:
        errs.append(f"model_group_alias keys moved ({sorted(set(alias))}, want exactly the "
                    f"{len(trio_ids)} raw served ids per RQ8 — grammar names ride model_list groups, "
                    "not the alias map (DECISIONS :59; the trio keys stay byte-unchanged, C08 AC1)")
    want_alias = {engine: new for (new, engine, _host) in A.LANE_RENAME.values()}
    for key, val in sorted(alias.items()):
        target = val.get("model") if isinstance(val, dict) else val
        if key in want_alias and str(target) != want_alias[key]:
            errs.append(f"alias {key} targets {target!r}, ruled {want_alias[key]!r} — the eleven VALUES are the "
                        "new lane names (keys intact)")
    return errs


def _renamed_lane_cfg(cfg: dict) -> dict:
    """The simulated C08 end state over a copy: lane rows carry the SNAPSHOT's new
    names on their ruled backends and the alias VALUES follow — the non-vacuity
    control proving the pin is satisfiable (and the shape the hyphen-fallback
    sweep would replace wholesale, per the ruled two-style law)."""
    good = copy.deepcopy(cfg)
    for e in A.model_list(good):
        n = str(e.get("model_name"))
        if n in A.LANE_NAMES:
            e["model_name"] = A.LANE_NAMES[n]
    amap = good.setdefault("router_settings", {}).setdefault("model_group_alias", {})
    want_alias = {engine: new for (new, engine, _host) in A.LANE_RENAME.values()}
    for key in list(amap):
        if key in want_alias:
            amap[key] = want_alias[key]
    return good


def test_c08_lane_rename_snapshot():
    """The lane rename SNAPSHOT arm (chunks/C08.md AC1 owner rulings D-P34/D-P35;
    re-snapped to eleven pairs by C12 per chunks/C12.md Tests-2; RE-SNAPPED again by
    the cf-205 C13 wave to the three-slot finals per chunks/C13.md Tests-1 — keys are
    the C12-close pipes plus the cf-255 dashes, values the D-P38..D-P41 names): the
    lane surface is EXACTLY the SNAPSHOT's current names, each still on its ruled
    backend (host + wire id byte-unchanged — the hops serve on), and model_group_alias
    keeps the raw-served-id keys with those ELEVEN finals as values. Every earlier
    spelling must be gone from the lane surface, so the arm grades two plants: the
    just-retired pipe form and the pre-C08 dash form.
    Designed-red until the C13 bytes land (chunks/C13.md AC1)."""
    cfg = _cfg()
    errs = check_lane_rename(cfg)
    good = _renamed_lane_cfg(cfg)
    assert not check_lane_rename(good), \
        f"the C13 SNAPSHOT cannot be satisfied by the renamed surface — the checker is broken: {check_lane_rename(good)}"
    # Teeth: a lane row and its alias left on the spelling the C13 rename retires
    # (the C12-close pipe name) must redden — the keys are the banned set.
    # [AD-437 C07: the victim lane retargets to a SURVIVING lane (the q435
    # terminal died with the card's drop); the plant grades the banned spelling,
    # whichever row carries it.]
    retired_pipe = "lane:1m"
    stale = copy.deepcopy(good)
    for e in A.model_list(stale):
        if str(e.get("model_name")) == A.lane_name("swift-qwen4-35b-tp1"):
            e["model_name"] = retired_pipe
            break
    stale["router_settings"]["model_group_alias"]["swift-qwen4-35b-tp1"] = retired_pipe
    caught = check_lane_rename(stale)
    assert any(retired_pipe in e for e in caught), \
        f"teeth: the unrenamed {retired_pipe!r} reference escaped the rename checker: {caught}"
    # Teeth: the pre-C08 dash spelling must redden too (two eras retired, both banned).
    stale_dash = copy.deepcopy(good)
    for e in A.model_list(stale_dash):
        if str(e.get("model_name")) == A.lane_name("swift-qwen4-35b-tp1"):
            e["model_name"] = "lane-q435"
            break
    assert any("lane-q435" in e for e in check_lane_rename(stale_dash)), \
        "teeth: a pre-C08 lane-q435 row name escaped the rename checker"
    # Teeth: a rename that MOVES a hop (engine swapped between two lane rows) must redden.
    swapped = copy.deepcopy(good)
    rows = [e for e in A.model_list(swapped) if str(e.get("model_name")) in
            {A.lane_name("qwen3.8-flash-next-tp1"), A.lane_name("qwen3.8-flash-next-tp2")}]
    assert len(rows) == 2, "teeth harness: the two victim lane rows vanished"
    me = rows[0]["litellm_params"]["model"]
    rows[0]["litellm_params"]["model"] = rows[1]["litellm_params"]["model"]
    rows[1]["litellm_params"]["model"] = me
    assert any("ruled backend" in e for e in check_lane_rename(swapped)), \
        "teeth: a hop swap between lane rows escaped — the rename must be name-bytes-only"
    assert not errs, (f"C13 lane-rename SNAPSHOT failure — designed-red until the C13 bytes land "
                      f"(chunks/C13.md AC1, D-P38..D-P41): {errs}")


# --- C10: the catalog pick block (owner directive 5 of the 3rd reopen, D-P34) ---------
#
# AC1 of chunks/C10.md grades the cf-205 route picks as an ORDERED, NAMED ledger:
# exactly the 70 keys, in the owner's role order × the ruled variant order
# (base, [Low], [High], [Urgent], [Interactive], Hard, Easy — exactly
# ROUTE_VARIANTS_CF205_V3), names byte-matching the capitalised scheme with the
# urgency bracketed and Hard/Easy plain. The D-P29 picker law survives bracketing
# as the word bar below: no lane, model, effort or LiteLLM text in a picker name.
# Both halves derive from the lib's grammar tuples — the arm recalls no key and
# no name string of its own.

PICK_TIER_TAILS = {"": "", "-low": " [Low]", "-high": " [High]", "-urgent": " [Urgent]",
                   "-interactive": " [Interactive]", "-hard": " Hard", "-easy": " Easy"}

# Substrings a picker name may never contain (the D-P29 law, restated for the
# bracketed scheme; the owner's own tier/difficulty words are the only extras
# beyond the role). "normal" is barred because the grammar has no -normal pick
# — the base row IS Normal and carries the bare role name.
PICK_NAME_BANNED = ("route", "alias", "litellm", "llama", "flash", "radiance", "q435",
                    "35b", "27b", "long-context", "context", "thinking", "budget", "rung",
                    "lane", "medium", "xhigh", "normal")


def _pick_name(suffix: str) -> str:
    # cf-259 C03: the role resolves as the LONGEST grammar base — partition("-")
    # splits `review-chunk-easy` at the base's own hyphen and crashed the
    # ledger the moment the 11th base joined the tuple.
    role = max((r for r in A.ROUTE_ROLES_CF205_V3 if suffix.startswith(r)), key=len)
    variant = suffix[len(role):]
    tail = PICK_TIER_TAILS.get(variant if variant else "")
    assert tail is not None, f"suffix {suffix!r} names no grammar variant"
    return role.capitalize() + tail


def check_catalog_pick_block(rows: dict) -> list[str]:
    """Grade the cf-205 route picks as the owner's ordered name ledger. `rows`
    is the catalog's route picks in FILE order (the catalog readers return
    insertion-ordered dicts, so the parsed order IS the file order). Set drift
    and ordering drift report separately — the C09 window and the C10 pre-dev
    state carry known set drift (retired picks still live, twins owed), which
    the message names as the C10 design, while any FOREIGN key stays plain
    drift."""
    errs: list[str] = []
    order: list[str] = []
    found: dict[str, dict] = {}
    for key, row in rows.items():
        m = re.match(r"^route[:-]([a-z0-9-]+)$", str(key))
        if m:
            order.append(m.group(1))
            found[m.group(1)] = row
    want = list(A.ROUTE_SUFFIXES)
    if order != want:
        detail = (" — pure ordering drift (right keys, wrong sequence)"
                  if set(order) == set(want)
                  else f" — set drift: owed {sorted(set(want) - set(order))}, "
                       f"foreign-or-retired still present {sorted(set(order) - set(want))}")
        errs.append(f"the catalog route picks are not the owner's 70-key order (roles "
                    f"{list(A.ROUTE_ROLES_CF205_V3)} × variants base,-low,-high,-urgent,-interactive,"
                    f"-hard,-easy):{detail} — designed-red naming C10 until the block rewrite lands "
                    "(chunks/C10.md AC1)")
    for suffix in want:
        row = found.get(suffix)
        if row is None:
            continue  # the set-drift line above already names a missing twin — one error, one cause
        name = row.get("name")
        want_name = _pick_name(suffix)
        if name != want_name:
            errs.append(f"route:{suffix}: name {name!r}, the owner's scheme says {want_name!r} "
                        "(capitalised role, urgency bracketed, Hard/Easy plain) — designed-red "
                        "naming C10 until the block rewrite lands (chunks/C10.md AC1)")
        hits = [w for w in PICK_NAME_BANNED if w in str(name or "").lower()]
        if hits:
            errs.append(f"route:{suffix}: name {name!r} carries barred lane/model/effort/LiteLLM "
                        f"text {hits} — the D-P29 picker law survives the bracketing")
    return errs


def _fabricated_pick_block(suffixes) -> dict:
    """The C10 end-state ledger as the checker reads it: `suffixes` in file
    order, each twin carrying exactly the scheme name (the row's other fields
    are c1/c2/c4's law, not this arm's). The `route:` separator mirrors the
    live catalog keys (the checker itself is separator-tolerant, OQ-8 law)."""
    return {f"route:{s}": {"modelID": f"route:{s}", "name": _pick_name(s)} for s in suffixes}


def test_c10_catalog_pick_order_and_names():
    """DESIGNED-RED until C10 rewrites the pick block (chunks/C10.md AC1,
    owner ruling D-P34): the 70 route picks stand in the owner's role/variant
    order with byte-exact scheme names. Today's 60-pick catalog fails both
    halves — the legacy/tier keys still sit live and the role tails read
    lowercase (`Coord easy`) — and every error self-labels the C10 window."""
    errs = check_catalog_pick_block(A.catalog_route_rows())
    good = _fabricated_pick_block(A.ROUTE_SUFFIXES)
    assert not check_catalog_pick_block(good), \
        f"the C10 ledger cannot be satisfied as designed — the checker is broken: {check_catalog_pick_block(good)}"
    seq = list(A.ROUTE_SUFFIXES)
    seq[0], seq[1] = seq[1], seq[0]
    assert any("ordering" in e for e in check_catalog_pick_block(_fabricated_pick_block(seq))), \
        "teeth: a coord/coord-low block swap escaped — the owner's variant order is graded data (AC1)"
    lower = _fabricated_pick_block(A.ROUTE_SUFFIXES)
    lower["route:coord-easy"]["name"] = "Coord easy"
    assert any("Coord Easy" in e for e in check_catalog_pick_block(lower)), \
        "teeth: the pre-D-P34 lowercase tail `Coord easy` escaped the name law"
    plain = _fabricated_pick_block(A.ROUTE_SUFFIXES)
    plain["route:coord-urgent"]["name"] = "Coord Urgent"
    assert any("[Urgent]" in e for e in check_catalog_pick_block(plain)), \
        "teeth: an unbracketed tier name escaped — the ruling brackets the urgency word"
    laned = _fabricated_pick_block(A.ROUTE_SUFFIXES)
    laned["route:coord"]["name"] = "Coord (q435 alias)"
    assert any("barred" in e for e in check_catalog_pick_block(laned)), \
        "teeth: a lane/model-word-bearing name escaped the D-P29 word bar"
    relict = _fabricated_pick_block(list(A.ROUTE_SUFFIXES))
    relict["route:planning"] = {"modelID": "route:planning", "name": "Planning"}
    assert any("set drift" in e and "planning" in e for e in check_catalog_pick_block(relict)), \
        "teeth: a re-added retired pick escaped — the 16 retirements are part of this ledger"
    assert not errs, (f"C10 catalog pick-block failure — designed-red until the C10 dev rewrites the "
                      f"block (chunks/C10.md AC1, D-P34): {errs}")



# --- C13: the route-row BACKEND census and the doctrine lane law ------------------
#
# chunks/C13.md AC1 grades the retarget as a CENSUS, not only cell by cell: after
# D-P40 (30 q435-family rows → Swift TP2) and D-P42 (40 long-context-family rows →
# flash TP1 524k) every one of the 70 grammar rows rides one of the two legs and
# NOTHING rides the two legs the retargets vacate — nor the plain-flash engine the
# planner's ∅ finding proved empty. The counts derive from the lib's grammar law
# (A.route_lane_v3 over A.ROUTE_SUFFIXES), never from a recalled 40/30, and the
# vacated set is derived from the render's own lane rows, so a lane added or retired
# later joins the zero-check on its own.
#
# The same chunk's Tasks-3 moves the doctrine's lane-law section to the three-slot
# table and re-words the rope sentence (the fleet's SECOND rope byte, D-P41), which
# the legs at the bottom of this section grade against the render and the SNAPSHOT.

DOCTRINE_LANE_SECTION = re.compile(r"(?ms)^## Lane rows[^\n]*\n.*?(?=^## |\Z)")
# The rope law is one sentence naming how many lanes on the fleet author a rope byte.
# D-P41 (2026-12-13) ruled the SECOND one, so the sentence must count two and carry the
# ruling; a stale "one rope byte" sentence is doctrine drift about the serving tree.
DOCTRINE_ROPE_COUNT = re.compile(r"\b(two|2)\b[^.]*\brope\b|\brope\b[^.]*\b(two|2)\b", re.I)


def check_route_backend_census(cfg) -> list[str]:
    errs: list[str] = []
    aliases = A.route_alias_entries(cfg)
    # [AD-437 C16, dated: F4 renamed the grammar rows to the impl class — the
    # census keys its cells on the GRAMMAR SUFFIX (era-proof), reporting the
    # rendered row name in the errors; the leg law itself is DECISIONS :53's
    # retargeted ROUTE_LEGS_CF205_C13 table (lib).]
    want: dict[str, set[str]] = {leg: set() for leg in ROUTE_LEGS}
    for suffix in A.ROUTE_SUFFIXES:
        want[A.route_lane_v3(suffix)].add(suffix)
    got: dict[str, set[str]] = {leg: set() for leg in ROUTE_LEGS}
    vacated: dict[str, set[str]] = {}
    for suffix, entry in sorted(aliases.items()):
        if suffix not in set(A.ROUTE_SUFFIXES):
            continue  # a retired or foreign key is the C09 ledger arm's red, not a census cell
        engine, host = A.engine_id(entry), A.lane_host((entry.get("litellm_params") or {}).get("api_base"))
        leg = A.route_leg_of_host(host)
        name = str(entry.get("model_name"))
        if leg is None:
            vacated.setdefault(f"{engine}@{host}", set()).add(name)
            continue
        if A.leg_parts(leg)[1] != engine:
            errs.append(f"{name}: rides host {host} (leg {leg}) with engine {engine!r} — the retarget "
                        f"moves BOTH faces together, {leg} pins {A.leg_parts(leg)[1]!r}")
        got[leg].add(suffix)
    for leg in sorted(ROUTE_LEGS):
        if got[leg] != want[leg]:
            errs.append(f"leg {leg}: {len(got[leg])} rows, law says {len(want[leg])} "
                        f"(off the set: left {sorted(want[leg] - got[leg])[:6]}, "
                        f"extra {sorted(got[leg] - want[leg])[:6]}) — D-P40/D-P42 retarget "
                        "set-equal-exact, designed-red naming C13 (chunks/C13.md AC1)")
    for backend, names in sorted(vacated.items()):
        errs.append(f"{len(names)} route row(s) still ride {backend}, a backend no leg names "
                    f"(e.g. {sorted(names)[:4]}) — after C13 zero grammar rows may ride it")
    # Every lane row's engine that no grammar row rides is the vacated pair D-P42 keeps
    # as a lane and as a chain target ("per owner ruling, NOT omission") — the census
    # states it, so a future partial move shows up as a row count here, not as prose.
    return errs


def test_c13_route_backend_census():
    """The 40/30/0/0 census (chunks/C13.md AC1 + Tests-2's cross-grade): the flash-TP1
    leg carries exactly the 40 rows the grammar law names, the Swift-TP2 leg exactly the
    30, and zero rows ride a backend no leg names — the vacated long-context TP2 and
    plain-flash engines among them. Designed-red naming C13 until the retargets land."""
    cfg = _cfg()
    errs = check_route_backend_census(cfg)
    # Satisfiability: the cell-perfect fabrication of both SNAPSHOTs is a legal census.
    assert not check_route_backend_census(_matrix_cfg()), \
        "the C13 census cannot be satisfied by a matrix-exact config — the checker is broken"
    # Falsifier (chunks/C13.md Tests-2 "wrong-backend plant"): one row LEFT on the
    # backend its family vacates must redden the census with that row's name.
    left = copy.deepcopy(cfg)
    stay = next(s for s in A.ROUTE_SUFFIXES if A.route_lane_v3(s) == "glimmer-q8")
    _pack, _engine, host, _rung = A.leg_parts("glimmer-q8")
    for e in A.model_list(left):
        # [AD-437 C16: the victim row carries the era's name class.]
        if str(e.get("model_name")) in (f"route:{stay}", f"impl:route:{stay}"):
            e["litellm_params"]["api_base"] = "http://gpu-radiance-q435.default.svc.cluster.local:8000/v1"
            e["litellm_params"]["model"] = "hosted_vllm/qwen4-35b-radiance"
            break
    caught = check_route_backend_census(left)
    assert any(stay in e for e in caught), \
        f"teeth: route:{stay} left on its pre-C13 backend escaped the census: {caught[:3]}"
    # Falsifier: one row CROSSED to the other leg (right class of backend, wrong family).
    crossed = copy.deepcopy(cfg)
    go = next(s for s in A.ROUTE_SUFFIXES if A.route_lane_v3(s) == "flash-tp1")
    for e in A.model_list(crossed):
        # [AD-437 C16: the victim row carries the era's name class.]
        if route_suffix_of(e.get("model_name")) == go:
            e["litellm_params"]["api_base"] = f"http://{host}.default.svc.cluster.local:8000/v1"
            e["litellm_params"]["model"] = f"hosted_vllm/{_engine}"
            break
    caught2 = check_route_backend_census(crossed)
    assert any(go in e for e in caught2), \
        f"teeth: route:{go} crossed onto the swift-tp2 leg escaped the census: {caught2[:3]}"
    # Falsifier: a one-face move (host moved, engine left behind) is its own class.
    half = copy.deepcopy(cfg)
    _p2, eng2, host2, _r2 = A.leg_parts("flash-tp1")
    for e in A.model_list(half):
        if route_suffix_of(e.get("model_name")) == "coord":
            e["litellm_params"]["api_base"] = f"http://{host2}.default.svc.cluster.local:8000/v1"
            break
    caught3 = check_route_backend_census(half)
    assert any("route:coord" in e and "BOTH faces" in e for e in caught3), \
        f"teeth: a host-only retarget of route:coord escaped — the census grades model AND api_base: {caught3[:3]}"
    assert not errs, (f"C13 route-backend census failure — designed-red until the C13 retargets land "
                      f"(chunks/C13.md AC1, D-P40/D-P42): {errs}")


def check_doctrine_lane_law(text: str, cfg) -> list[str]:
    """chunks/C13.md Tasks-3/AC3: the doctrine's lane-law section carries the eleven
    three-slot names — exactly the SNAPSHOT's values, no pipe-era spelling — with each
    lane's rung as the render answers it, and its chain sentence names the hop and the
    terminal the SNAPSHOT resolves for those rungs."""
    errs: list[str] = []
    sec = DOCTRINE_LANE_SECTION.search(text)
    if sec is None:
        return ["the doctrine lost its `## Lane rows …` section — the lane law has no home "
                "(chunks/C13.md Tasks-3)"]
    body = sec.group(0)
    named = set(re.findall(r"^\|\s*`(lane:[a-z0-9|-]+)`\s*\|", body, re.M))
    finals = set(A.LANE_BY_ENGINE.values())
    if named != finals:
        errs.append(f"the doctrine lane table names {len(named)} lanes, want the SNAPSHOT's eleven "
                    f"three-slot finals (missing {sorted(finals - named)}, foreign {sorted(named - finals)}) "
                    "— designed-red naming C13 (chunks/C13.md AC3)")
    stale = sorted(t for t in re.findall(r"lane:[A-Za-z0-9_|\\-]+", body) if "|" in t)
    if stale:
        errs.append(f"pipe-era lane spelling(s) survive in the lane-law section: {stale} — D-P38 "
                    "retires the pipe (hyphenated hops), the doctrine must read the three-slot law")
    for name in sorted(named & finals):
        rung = A.rung_of_group(cfg, name)
        if rung is None:
            continue  # the rename/chain arms own a missing lane row
        cells = re.findall(rf"^\|\s*`{re.escape(name)}`\s*\|(.*)$", body, re.M)
        if not any(str(rung) in c for c in cells):
            errs.append(f"doctrine lane row `{name}` states no {rung} rung (the render answers "
                        f"{rung} — chunks/C13.md AC3: table==render line for line)")
    # [AD-437 C07 convergence, dated: the 262k hop died with the rung collapse
    # (no surviving source lane — DECISIONS rung-6) — the chain sentence walks
    # 524288 -> terminal. The terminal DERIVES from the render (the chain's
    # single distinct target); the doc must name it. No dead-terminal ban: the
    # doc legitimately names the plan-era terminal AS HISTORY (it records the
    # death), and the lost_terminal tooth + the terminal-presence leg are the
    # grading.]
    chain = A.normalize_fallbacks(cfg.get("router_settings") or {})
    targets = {t for ts in chain.values() for t in ts}
    terminal = next(iter(sorted(targets))) if targets else None
    if terminal and terminal not in body:
        errs.append(f"the lane-law section lost the chain terminal `{terminal}` — "
                    "the rung-VALUE re-derivation rules the terminal STAYS")
    if not any(DOCTRINE_ROPE_COUNT.search(ln) and "D-P41" in ln for ln in body.splitlines()):
        errs.append("the lane-law section carries no dated D-P41 rope sentence counting TWO rope bytes "
                    "on the fleet (chunks/C13.md Tasks-3: the flash-TP1 yarn:2 byte is the fleet's "
                    "second — designed-red naming C13)")
    return errs


def test_c13_doctrine_lane_law():
    """The doctrine side of the same wave (chunks/C13.md AC3): the lane-law section reads
    the eleven three-slot names with their rendered rungs, the D-P43 chain sentence names
    the hop and the terminal the SNAPSHOT resolves, and the rope sentence counts the
    fleet's two rope bytes under its D-P41 date. Designed-red naming C13 until dev lands
    the doctrine (the mirror is M6's byte-equality problem, not a second red)."""
    text = PM_SRC.read_text(encoding="utf8")
    cfg = _cfg()
    errs = check_doctrine_lane_law(text, cfg)
    # Satisfiability + teeth, all on fabricated text so the arms bite in BOTH windows.
    # The fabric's rung cells come from the RENDER keyed by ENGINE — the lane names move
    # with each rename era, the wire ids never do, so the fabricated table is the true
    # end state whether or not the C13 names have landed yet.
    # [AD-437 C07 convergence: the fabric IS the shipped end state — the 7-lane
    # SNAPSHOT, the rung-VALUE chain sentence (524288 -> terminal, the 262k hop
    # retired with the rung collapse), the terminal derived from the render.]
    chain = A.normalize_fallbacks(cfg.get("router_settings") or {})
    targets = {t for ts in chain.values() for t in ts}
    terminal = next(iter(sorted(targets))) if targets else None
    assert terminal, "teeth harness: the render carries no chain terminal"
    lane_rungs = {A.engine_id(e): A.rung_of_group(cfg, str(e.get("model_name")))
                  for e in A.model_list(cfg) if A.is_lane_name(e.get("model_name", ""))}
    assert len(lane_rungs) >= 7, f"teeth harness: too few lane rungs read from the render: {lane_rungs}"

    def row(engine: str, note: str) -> str:
        name = A.LANE_BY_ENGINE[engine]
        return f"| `{name}` | {note} | {lane_rungs.get(engine, 262144)} |"

    rows = "\n".join(row(eng, "the lane its name spells") for eng in A.LANE_BY_ENGINE)
    fabric = ("## Lane rows and the D15 context chain\n\n"
              "Chain: 524288 → " + terminal + " terminal.\n\n" + rows + "\n\n"
              "Two lanes on this fleet author a rope byte (dated 2026-12-13, D-P41).\n\n## Next\n")
    assert not check_doctrine_lane_law(fabric, cfg), \
        f"the lane-law law cannot be satisfied — the checker is broken: {check_doctrine_lane_law(fabric, cfg)}"
    no_rope = fabric.replace("Two lanes on this fleet author a rope byte", "One lane on this fleet authors a rope byte")
    assert any("rope" in e for e in check_doctrine_lane_law(no_rope, cfg)), \
        "teeth: a one-author rope sentence escaped the D-P41 leg"
    # The doctrine is markdown, so the planted pipe name carries its escape (the shape
    # the C12-era table actually shipped) — the leg must catch it either way.
    stale_pipe = fabric.replace(f"| `{terminal}` |", "| `lane:27b\\|tp2` |", 1)
    assert any("pipe-era" in e for e in check_doctrine_lane_law(stale_pipe, cfg)), \
        "teeth: a pipe-era lane spelling escaped the retired-spelling leg"
    victim_engine = "qwen3.8-flash-next-tp2"
    victim_row = row(victim_engine, "the lane its name spells")
    wrong_rung = fabric.replace(victim_row, victim_row.replace(f"| {lane_rungs[victim_engine]} |",
                                                         "| 262144 |"), 1)
    assert wrong_rung != fabric and any("rung" in e for e in check_doctrine_lane_law(wrong_rung, cfg)), \
        "teeth: a doctrine rung cell off the render escaped the table==render leg"
    lost_terminal = fabric.replace(terminal, "lane:gone")
    assert lost_terminal != fabric and any("terminal" in e
                                           for e in check_doctrine_lane_law(lost_terminal, cfg)), \
        "teeth: a lane-law section that lost the D-P43 terminal name escaped the chain leg"
    assert not errs, (f"C13 doctrine lane-law failure — designed-red until the C13 doctrine lands "
                      f"(chunks/C13.md AC3): {errs}")


# --- cf-259 C03: the 11th base `review-chunk` (owner Q12 / DECISIONS D18) ------
#
# The grammar grows one base (70 -> 77 rows); every count here DERIVES from the
# tuples (the suite's derive-don't-recall law), so these arms pin the ERA facts
# the derivation cannot state by itself: the base exists, the cf-205 ledgers
# stay dated history, the census arms carry no recalled literal, and the seven
# client picks ride their review twins' variant word sets. Designed red until
# the C03 dev lands the wave (chunks/C03.md Tests d1/d6/d8).

REVIEW_CHUNK_CELLS = tuple(f"review-chunk{v}" for v in A.ROUTE_VARIANTS_CF205_V3)


def check_review_chunk_grammar(cfg, roles) -> list[str]:
    """The rendered route surface == the derived grammar, set-equal in BOTH
    directions, with the 11th base's seven cells named when the roles carry it.
    Pure over (cfg, roles) so the teeth fabricate both eras."""
    errs: list[str] = []
    sep = A.route_sep(cfg) or ":"
    derived = {f"{role}{variant}" for role in roles for variant in A.ROUTE_VARIANTS_CF205_V3}
    rendered: set[str] = set()
    for e in A.model_list(cfg):
        # [AD-437 C16, dated: both name classes render the grammar (impl rows
        # post-F4); the alias keys name the same suffixes either way.]
        suf = route_suffix_of(e.get("model_name"))
        if suf:
            rendered.add(suf)
    missing = sorted(derived - rendered)
    extra = sorted(rendered - derived)
    if missing:
        errs.append(f"grammar rows absent from the render: {missing} — designed-red naming C03 until "
                    "the seven review-chunk cells land (chunks/C03.md AC2)")
    if extra:
        errs.append(f"rendered route rows outside the authorized grammar: {extra} — a row with no "
                    "tuple behind it is the silent-lane defect the trio-parity arms exist to catch")
    if "review-chunk" in roles:
        for cell in REVIEW_CHUNK_CELLS:
            if cell not in rendered:
                errs.append(f"route:{cell}: the 11th base owes all seven cells (D18: a lone "
                            "variantless row leaves six field options unresolved)")
    return errs


def test_cf259_d1_review_chunk_grammar_census():
    """d1 [AC2/AC6]: the grammar set DERIVES 77 from the tuples AND every name
    renders — a copy with review-chunk in the tuple but not in values (or the
    reverse) fails BOTH directions."""
    cfg = _cfg()
    roles = A.ROUTE_ROLES_CF205_V3
    errs: list[str] = []
    if "review-chunk" not in roles:
        errs.append("route:review-chunk is not in ROUTE_ROLES_CF205_V3 — the C03 dev has not landed "
                    "the 11th base (chunks/C03.md AC2/AC6, designed red)")
    errs += check_review_chunk_grammar(cfg, roles)
    # Satisfiability + both-direction teeth on a fabricated post-dev state:
    # rebuild the render to the derived set, then break it one way per direction.
    sep = A.route_sep(cfg) or ":"
    roles_with = tuple(roles) if "review-chunk" in roles else tuple(roles) + ("review-chunk",)
    fabric = copy.deepcopy(cfg)
    # [AD-437 C16, dated: additive fabric — the F4 render already carries the
    # grammar as impl groups; the fabric only tops up cells an older base
    # lacked, so stripping the grammar class (the pre-F4 rebuild step) would
    # fabricate an empty surface instead of the post-dev state.]
    derived = {f"{role}{v}" for role in roles_with for v in A.ROUTE_VARIANTS_CF205_V3}
    have = {route_suffix_of(e.get("model_name")) for e in fabric["model_list"]
            if route_suffix_of(e.get("model_name"))}
    have |= {route_suffix_of(k) for k in A.alias_map(fabric) if route_suffix_of(k)}
    for cell in sorted(derived - have):
        fabric["model_list"].append({"model_name": f"route{sep}{cell}"})
    assert not check_review_chunk_grammar(fabric, roles_with), \
        "the post-dev shape cannot satisfy the census — the checker is broken"
    dropped = copy.deepcopy(fabric)
    dropped["model_list"] = [e for e in dropped["model_list"]
                             if route_suffix_of(e.get("model_name")) != "review-chunk"]
    assert any("review-chunk" in e for e in check_review_chunk_grammar(dropped, roles_with)), \
        "teeth: the tuple carries review-chunk but the render lacks it — and no error fired"
    foreign = copy.deepcopy(fabric)
    foreign["model_list"] = foreign["model_list"] + [{"model_name": f"route{sep}review-chunk-hard-urgent"}]
    assert any("outside the authorized grammar" in e for e in check_review_chunk_grammar(foreign, roles_with)), \
        "teeth: a stitched row outside the grammar escaped — the anti-silent-lane arm is inert"
    assert not errs, (f"cf-259 d1 grammar-census failure — designed-red until the C03 dev lands the "
                      f"11th base (chunks/C03.md AC2/AC6): {errs}")


def _ledger_tuple_dump(src: str, name: str):
    import ast
    tree = ast.parse(src)
    for node in ast.walk(tree):
        if isinstance(node, ast.Assign) and any(
                isinstance(t, ast.Name) and t.id == name for t in node.targets):
            return ast.dump(node.value)
    return None


def check_cf259_ledger_hygiene(suite_src: str, testlib_src: str, base_testlib_src: str) -> list[str]:
    """d6 [AC6]: census arms carry no recalled route-count literal; the cf-259
    wave's ledger tuple exists as its own dated entry; the cf-205 ledgers are
    byte-identical to the base blob (dated history, never edited)."""
    errs: list[str] = []
    code = [ln for ln in suite_src.splitlines() if not ln.lstrip().startswith("#")]
    literals = [ln.strip() for ln in code
                if re.search(r"ROUTE_SUFFIXES\)?\s*==\s*(?:70|77)\b", ln)]
    if literals:
        errs.append(f"census arms hardcode a recalled route count: {literals} — the derive law wants "
                    "len(ROUTE_SUFFIXES) arithmetic, never 70 or 77 (chunks/C03.md AC6)")
    if not re.search(r"\bROUTE_ADDED_CF259\w*", testlib_src):
        errs.append("no ROUTE_ADDED_CF259* ledger tuple in airouter_testlib.py — the cf-259 wave's "
                    "seven added keys must join the keep/add arithmetic as their OWN dated entry")
    for name in ("ROUTE_ADDED_CF205_V3", "ROUTE_RETIRED_CF205_V3"):
        if _ledger_tuple_dump(testlib_src, name) != _ledger_tuple_dump(base_testlib_src, name):
            errs.append(f"{name} moved from the base blob — the cf-205 ledgers are dated history and "
                        "are never edited (chunks/C03.md AC6)")
    return errs


def test_cf259_d6_ledger_hygiene():
    """d6 [AC6]: ledger hygiene — derivation-only census counts, the separate
    dated cf-259 ledger entry, and the cf-205 ledgers byte-frozen against the
    merge-base blob (read from git, never recalled)."""
    import subprocess
    repo = A.REPO_ROOT
    suite_src = (repo / "charts/litellm/tests/test_alias_surface.py").read_text(encoding="utf8")
    testlib_path = repo / "charts/litellm/tests/airouter_testlib.py"
    testlib_src = testlib_path.read_text(encoding="utf8")
    base_ref = subprocess.run(["git", "merge-base", "main", "HEAD"], cwd=repo,
                              capture_output=True, text=True, check=True).stdout.strip()
    base_src = subprocess.run(["git", "show", f"{base_ref}:charts/litellm/tests/airouter_testlib.py"],
                              cwd=repo, capture_output=True, text=True, check=True).stdout
    errs = check_cf259_ledger_hygiene(suite_src, testlib_src, base_src)
    # Teeth: a seeded literal and an appended cf-205 ledger entry must both
    # redden the checker (fabricated sources, runnable at HEAD).
    seeded = suite_src + "\nassert len(A.ROUTE_" + "SUFFIXES) ==" + " 77  # plant\n"
    assert any("recalled route count" in e for e in check_cf259_ledger_hygiene(seeded, testlib_src, base_src)), \
        "teeth: a planted == 77 literal escaped the derive-law leg"
    appended = testlib_src.replace(
        'ROUTE_ADDED_CF205_V3 = (', 'ROUTE_ADDED_CF205_V3 = (\n    "review-chunk",', 1)
    assert appended != testlib_src and any("byte-identical" in e or "dated history" in e
                                           for e in check_cf259_ledger_hygiene(suite_src, appended, base_src)), \
        "teeth: appending to the cf-205 ledger escaped the dated-history leg"
    assert not errs, (f"cf-259 d6 ledger-hygiene failure — designed-red until the C03 dev lands the "
                      f"cf-259 ledger tuple and re-pins the census literals (chunks/C03.md AC6): {errs}")


def check_review_chunk_catalog(rows: dict) -> list[str]:
    """d8 [AC9]: the seven client picks exist and each carries its OWN LEG's
    variant word set — D18 puts the base + tier cells on the q435 leg (the
    route:review-full-easy pack) and -hard on the long-context leg (the
    route:review-full-hard pack). Comparing the same-suffix route:review-full twin
    across packs would grade the wrong word set: five of the seven cells ride
    q435 while their same-variant twins ride flash-tp1 (measured 2026-12-14)."""
    errs: list[str] = []
    q435_leg = A.LEG_BY_PACK["q435"]

    def find(suffix: str):
        for key in (f"route:{suffix}", f"route-{suffix}"):
            if key in rows:
                return rows[key]
        return None

    for v in A.ROUTE_VARIANTS_CF205_V3:
        suffix = f"review-chunk{v}"
        new = find(suffix)
        if new is None:
            errs.append(f"route:{suffix}: no catalog pick — a new alias costs two committed "
                        "layers (chart row + client pick), chunks/C03.md AC9")
            continue
        leg = A.route_lane_v3(suffix)
        twin = find("review-full-easy" if leg == q435_leg else "review-full-hard")
        if twin is None:
            errs.append(f"route:{suffix}: its leg twin ({'review-full-easy' if leg == q435_leg else 'review-full-hard'}) is absent")
            continue
        if new.get("variants") != twin.get("variants"):
            errs.append(f"route:{suffix}: variants {new.get('variants')!r} != its leg twin's "
                        f"{twin.get('variants')!r} — the variant word set rides the lane law, not the "
                        "new base's preference")
    return errs


def test_cf259_d8_review_chunk_catalog_parity():
    """d8 [AC8/AC9]: catalog parity for the 7 new picks — existence, twin
    variant word sets, and the ordered-pick ledger position (the ledger arm
    derives its order from the tuples, so position follows the role order
    automatically once review-chunk joins it)."""
    cfg = _cfg()
    rows = A.catalog_route_rows()
    errs = [] if "review-chunk" in A.ROUTE_ROLES_CF205_V3 else [
        "route:review-chunk is not in ROUTE_ROLES_CF205_V3 — the C03 dev has not landed the 11th "
        "base (chunks/C03.md AC9, designed red)"]
    errs += check_review_chunk_catalog(rows)
    # Teeth: a pick stripped of its variants and a missing pick must redden.
    fabric = {k: copy.deepcopy(v) for k, v in rows.items()}
    stripped_ok = True
    for v in A.ROUTE_VARIANTS_CF205_V3:
        for spelling in (f"route:review-chunk{v}", f"route-review-chunk{v}"):
            if spelling in fabric and fabric[spelling].get("variants") is not None:
                fabric[spelling]["variants"] = []
                break
        else:
            stripped_ok = False
    if stripped_ok:
        assert check_review_chunk_catalog(fabric), \
            "teeth: a review-chunk pick stripped of its variants escaped the parity checker"
    # Wrong-leg tooth: the -hard cell given the q435 word set must redden —
    # the leg-keyed twin comparison refuses a cross-pack word set.
    wrongleg = {k: copy.deepcopy(v) for k, v in rows.items()}
    hard_key = next((k for k in ("route:review-chunk-hard", "route-review-chunk-hard")
                     if k in wrongleg), None)
    q435_key = next((k for k in ("route:review-chunk-easy", "route-review-chunk-easy")
                     if k in wrongleg), None)
    if hard_key and q435_key and wrongleg[hard_key].get("variants") is not None:
        wrongleg[hard_key]["variants"] = copy.deepcopy(wrongleg[q435_key]["variants"])
        assert check_review_chunk_catalog(wrongleg), \
            "teeth: a cross-pack word set on the -hard cell escaped the leg-keyed parity checker"
    missing = check_review_chunk_catalog({})
    assert any("no catalog pick" in e for e in missing), \
        "teeth: an absent review-chunk pick escaped the parity checker"
    assert not errs, (f"cf-259 d8 catalog-parity failure — designed-red until the C03 dev lands the "
                      f"seven gpu-ai picks (chunks/C03.md AC9): {errs}")
