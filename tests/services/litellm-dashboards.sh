#!/usr/bin/env bash
# cf-179 C06 — LiteLLM inference dashboard (chunks/C06.md Tests, the
# vllm-dashboards.sh house shape): the `litellm` entry lands in the
# `inference` provider family of services/monitoring/prod/values.yaml as
# INLINE json: (D12 — no official gnetId exists; Grafana.com 24965 is
# third-party, and the inline shape carries no renovate annotation by law).
# D25/D26 truth (AM-9/AM-10 — SUPERSEDES the RESEARCH Q4 model_group grouping
# this header once claimed): panels address the labels each family EMITS at
# the pinned tag (alias views on requested_model, backend views on
# model_id/api_base, the chain view requested_model→fallback_model,
# model_group only on deployment_total_requests), TTFT/queue/latency read as
# histograms, and every queried family must also be ENABLED in the router
# config (c5). Names ride the pinned-image whitelist — a made-up or
# never-exported metric renders an empty panel forever, and the whitelist +
# cross-surface arms are the offline proof of what upstream's CI-tested
# dashboard analogue would be for us.
#
# c3's existing-entries arm is a PRESERVATION arm (green now, must stay
# green). c1/c2/c4-entry arms are designed-red until C06 lands.
#
# Run from the repo root:
#   bash tests/services/litellm-dashboards.sh           # c1..c5
#   bash tests/services/litellm-dashboards.sh c1 c2     # subset
set -euo pipefail
export PATH=$HOME/.local/bin:$PATH

cd "$(git rev-parse --show-toplevel)"

VALS="services/monitoring/prod/values.yaml"
# D26 cross-surface law (c5): the router's own config is the second surface —
# every family the dashboard queries must be enabled there.
AI_VALS="charts/ai-router/values.yaml"
# grafana.dashboards (whole map, canonical-JSON) captured by the agent-test
# session 2026-12-09 pre-C06: every pre-existing entry must survive byte-true
# once the litellm key is added (the minus-litellm recomputation happens in
# c3), and the provider list must not move at all.
PRE_DASHBOARDS_SHA=b3425d3c7ed9e9779a646406e11db85210571ca9d5d284ee3e53f8db1ff772cd
PRE_PROVIDERS_SHA=df365b2f20e702d93ebf229a711b57bb87b24d62ada347eb01e2de37201ac55a

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
skip() { printf 'skip: %s\n' "$1" >&2; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["c$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^c[1-5]$ ]] || fail "unknown check id '$a' (expected C1..C5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

WORK=$(mktemp -d /tmp/opencode/litellm-dashboards.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

# Metric whitelist — LiteLLM v1.113.0 families per RESEARCH Q4 [S10][S46]
# (counters arrive with the _total suffix; the check strips it; the five
# histogram families below arrive as _bucket/_sum/_count). Keep this list =
# the prometheus contract of the PINNED image; a bump re-derives it via the
# test session. D26 round-2 review NIT-2: litellm_in_flight_requests is
# DROPPED — the tag's source defines the metric but no code path ever creates
# it, so a whitelist slot for it is a dead-panel invitation.
cat >"$WORK/whitelist.txt" <<'TXT'
litellm_proxy_total_requests_metric
litellm_proxy_failed_requests_metric
litellm_deployment_total_requests
litellm_deployment_failure_responses
litellm_input_tokens_metric
litellm_output_tokens_metric
litellm_total_tokens_metric
litellm_spend_metric
litellm_deployment_successful_fallbacks
litellm_deployment_failed_fallbacks
litellm_deployment_state
litellm_llm_api_time_to_first_token_metric
litellm_request_queue_time_seconds
litellm_request_total_latency_metric
litellm_llm_api_latency_metric
litellm_overhead_latency_metric
TXT

# --- c1: entry shape (AC1) ----------------------------------------------------------
cat >"$WORK/check_entry.py" <<'PY'
import json, sys, yaml
path = sys.argv[1]
d = yaml.safe_load(open(path))
entry = ((d.get("grafana") or {}).get("dashboards") or {}).get("inference", {}).get("litellm")
errs = []
if entry is None:
    errs.append("ENTRY-ABSENT: grafana.dashboards.inference.litellm missing (C06 not landed)")
else:
    if "json" not in entry:
        errs.append("no inline json: block (the radiance-fleet escape hatch — D12)")
    else:
        try:
            dash = json.loads(entry["json"])
        except Exception as ex:
            dash = None
            errs.append(f"embedded json does not parse: {ex}")
        if dash:
            if not dash.get("title"):
                errs.append("dashboard json has no title")
            if not dash.get("uid"):
                errs.append("dashboard json has no uid")
            panels = dash.get("panels") or []
            if len(panels) < 7:
                errs.append(f"only {len(panels)} panels, want >=7 (C06 panel set)")
            def ds_ok(p):
                ds = p.get("datasource")
                return ds in (None, "prometheus") or (isinstance(ds, dict) and ds.get("uid") in (None, "prometheus"))
            bad = [p.get("title") for p in panels if not ds_ok(p)]
            if bad:
                errs.append(f"panels off the prometheus datasource: {bad}")
    if "gnetId" in entry:
        errs.append("gnetId present — there is NO official LiteLLM dashboard (24965 is third-party; D12)")
    if "url" in entry:
        errs.append("url: present — C06 ships inline json, not a raw-URL pin")
print(";".join(errs) if errs else "entry-ok")
sys.exit(1 if errs else 0)
PY
if want c1; then
  out=$(python3 "$WORK/check_entry.py" "$VALS" 2>&1) || fail "c1 (AC1) (C06 pending until green): $out"
  # Teeth: strip the json block from a copy -> ENTRY-shape arm must redden.
  python3 - "$VALS" "$WORK/vals-nojson.yaml" <<'PY' || fail "c1 teeth harness: could not strip the json block"
import sys, yaml
src, dst = sys.argv[1:3]
d = yaml.safe_load(open(src))
e = ((d.get("grafana") or {}).get("dashboards") or {}).get("inference", {}).get("litellm")
assert e and "json" in e, "no litellm json entry to strip (main arm already red — C06)"
del e["json"]
yaml.safe_dump(d, open(dst, "w"))
PY
  python3 "$WORK/check_entry.py" "$WORK/vals-nojson.yaml" >/dev/null 2>&1 \
    && fail "c1 teeth: the json-stripped copy still passed — the inline-shape arm is vacuous"
  ok "c1[AC1]: the litellm entry parses inline (title + uid + >=7 prometheus-datasource panels, no gnetId/url); the json-stripped plant reddens"
fi

# --- c2: metric whitelist over every PromQL string (AC2) ----------------------------
cat >"$WORK/check_metrics.py" <<'PY'
import json, re, sys, yaml
path, wlpath = sys.argv[1:3]
whitelist = {ln.strip() for ln in open(wlpath) if ln.strip()}
# D25 (C06 review MAJOR-2, pinned-tag truth) widened by D26 (round-2 review
# NIT-2 verified all five against the tag): the whitelisted histogram families
# are TTFT, queue time and the three latency metrics — _histogram_factory all,
# exporting _bucket/_sum/_count and NEVER the bare name. The whitelist accepts
# exactly those three spellings for these five families and refuses their
# bare names (a bare histogram selector is the permanently-empty panel AC2
# forbids); a histogram suffix on any counter family stays a refusal (the
# made-up-metric teeth stay real). Re-derive only when the pinned image moves.
HISTOGRAM_FAMILIES = {"litellm_llm_api_time_to_first_token_metric",
                      "litellm_request_queue_time_seconds",
                      "litellm_request_total_latency_metric",
                      "litellm_llm_api_latency_metric",
                      "litellm_overhead_latency_metric"}
d = yaml.safe_load(open(path))
entry = ((d.get("grafana") or {}).get("dashboards") or {}).get("inference", {}).get("litellm")
if not entry or "json" not in entry:
    print("ENTRY-ABSENT: no litellm inline json to read metrics from (C06 not landed)"); sys.exit(1)
dash = json.loads(entry["json"])
exprs = []
def walk(o):
    if isinstance(o, dict):
        for k, v in o.items():
            if k == "expr" and isinstance(v, str):
                exprs.append(v)
            walk(v)
    elif isinstance(o, list):
        for v in o:
            walk(v)
walk(dash)
assert exprs, "the dashboard has no expr strings — nothing would ever plot"
unknown = set()
used = set()
for e in exprs:
    for m in re.findall(r"\blitellm_[a-z0-9_]+", e):
        base = m.removesuffix("_total")
        stripped = m
        for sfx in ("_bucket", "_sum", "_count"):
            if m.endswith(sfx):
                stripped = m[: -len(sfx)]
                break
        if base not in whitelist and stripped in HISTOGRAM_FAMILIES:
            base = stripped  # histogram suffix on a HISTOGRAM family only
        used.add(base)
        if base not in whitelist:
            unknown.add(m)
        elif base in HISTOGRAM_FAMILIES and m not in (f"{base}_bucket", f"{base}_sum", f"{base}_count"):
            # D25 MAJOR-2 as law: a histogram exports _bucket/_sum/_count — the
            # bare name AND any other spelling (a _total counter form) is the
            # permanently-empty panel AC2 exists to refuse. The D25 fix round
            # ships zero bare HIST refs, so this bites only on regressions;
            # the synthetic plants prove both directions every run.
            unknown.add(m)
# NIT-1 (C06 review, AM-8): a metric selector that is NOT litellm_* sails
# through the name regex above — this leg closes that lane. Selector shape:
# an identifier immediately followed by `{` (label matchers) or `[` (range)
# — the shape every Grafana panel target produces. A bare instant-vector arg
# with neither is the documented residual (no function in this dashboard
# takes one; a plant in the teeth proves the arm bites).
foreign = set()
for e in exprs:
    for tok in re.findall(r"([A-Za-z_][A-Za-z0-9_]*)\s*[\{\[]", e):
        if not tok.startswith("litellm_") and "_" in tok:
            foreign.add(tok)
errs = []
if foreign:
    errs.append(f"FOREIGN-METRICS: non-litellm metric selectors on a LiteLLM-only dashboard: {sorted(foreign)} (NIT-1)")
if unknown:
    errs.append(f"UNKNOWN-METRICS: {sorted(unknown)} are not in the v1.113.0 whitelist (RESEARCH Q4 + D25 histogram forms) — a made-up metric renders an empty panel forever")
need_families = {"litellm_proxy_total_requests_metric", "litellm_proxy_failed_requests_metric",
                 "litellm_input_tokens_metric", "litellm_output_tokens_metric",
                 "litellm_deployment_successful_fallbacks", "litellm_deployment_state"}
lost = need_families - used
if lost:
    errs.append(f"PANEL-COVERAGE: requirement-3/D15 families absent from every panel: {sorted(lost)}")
print(";".join(errs) if errs else f"metrics-ok ({len(used)} families over {len(exprs)} exprs)")
sys.exit(1 if errs else 0)
PY
if want c2; then
  out=$(python3 "$WORK/check_metrics.py" "$VALS" "$WORK/whitelist.txt" 2>&1) || fail "c2 (AC2) (C06 pending until green): $out"
  # Teeth: plant a made-up metric into a values copy -> whitelist bites.
  python3 - "$VALS" "$WORK/vals-bogus.yaml" <<'PY' || fail "c2 teeth harness: could not plant the bogus metric"
import sys, yaml
src, dst = sys.argv[1:3]
d = yaml.safe_load(open(src))
e = ((d.get("grafana") or {}).get("dashboards") or {}).get("inference", {}).get("litellm")
assert e and "json" in e, "no litellm json entry to plant into (main arm already red — C06)"
e["json"] = e["json"].replace("litellm_proxy_total_requests_metric", "litellm_made_up_metric", 1)
yaml.safe_dump(d, open(dst, "w"))
PY
  diag=$(python3 "$WORK/check_metrics.py" "$WORK/vals-bogus.yaml" "$WORK/whitelist.txt" 2>&1) \
    && fail "c2 teeth: the planted litellm_made_up_metric escaped the whitelist — vacuous"
  printf '%s' "$diag" | grep -q UNKNOWN-METRICS \
    || fail "c2 teeth: the plant reddened for the wrong reason: $diag"
  # AM-9 (C06 fix round, candidate /tmp/opencode/dashboards-reanchor-candidate.sh
  # adjudicated + improved): the AM-8 plants anchored SHIPPED-TEXT NEEDLES — the
  # hist plant's TTFT bare-name anchor self-expired the moment the D25 fix round
  # (correctly) removed bare HIST refs, and the candidate's queue _sum anchor is
  # the same failure class (a legitimate move from _sum to _bucket re-expires
  # it). Durable shape: the HIST plants APPEND a synthetic panel with their own
  # exprs — zero dependence on which spellings the shipped panels use. The two
  # substitution plants that remain anchor only REQUIRED families (the coverage
  # arm machine-guarantees their presence in every green run). Both directions
  # of the D25 MAJOR-2 law are proved every run: histogram forms ACCEPT, a bare
  # HIST name REFUSES with UNKNOWN (a bare histogram selector is the
  # permanently-empty panel AC2 forbids).
  python3 - "$VALS" "$WORK/vals-hist-accept.yaml" "$WORK/vals-hist-bare.yaml" "$WORK/vals-foreign.yaml" <<'PY' || fail "c2 teeth harness: could not build the AM-9 synthetic plants"
import json, sys, yaml
src, accept, bare, foreign = sys.argv[1:5]
def plant(dst, exprs):
    d = yaml.safe_load(open(src))
    e = ((d.get("grafana") or {}).get("dashboards") or {}).get("inference", {}).get("litellm")
    assert e and "json" in e, "no litellm json entry to plant into"
    dash = json.loads(e["json"])
    dash.setdefault("panels", []).append({
        "title": "AM-9 teeth plant (synthetic harness panel, never a real plot)",
        "type": "timeseries",
        "datasource": {"type": "prometheus", "uid": "prometheus"},
        "targets": [{"refId": "A", "datasource": {"type": "prometheus", "uid": "prometheus"},
                     "expr": x} for x in exprs],
    })
    e["json"] = json.dumps(dash)
    yaml.safe_dump(d, open(dst, "w"))
plant(accept, [
    'histogram_quantile(0.95, sum(rate(litellm_llm_api_time_to_first_token_metric_bucket[$__rate_interval])) by (le))',
    'sum(rate(litellm_llm_api_time_to_first_token_metric_sum[$__rate_interval])) / sum(rate(litellm_llm_api_time_to_first_token_metric_count[$__rate_interval]))',
    'sum(rate(litellm_request_queue_time_seconds_bucket{requested_model=~".*"}[$__rate_interval])) by (le)',
    'avg_over_time(litellm_deployment_state[5m])',
])
plant(bare, ['avg(litellm_request_queue_time_seconds{requested_model=~".*"})'])
plant(foreign, ['sum(rate(node_load5{job=~".*"}[5m]))'])
PY
  python3 "$WORK/check_metrics.py" "$WORK/vals-hist-accept.yaml" "$WORK/whitelist.txt" >/dev/null 2>&1 \
    || fail "c2 teeth: the synthetic histogram-forms plant reddened — the D25 widening is not wired"
  diag=$(python3 "$WORK/check_metrics.py" "$WORK/vals-hist-bare.yaml" "$WORK/whitelist.txt" 2>&1) \
    && fail "c2 teeth: a bare-name histogram selector passed — MAJOR-2's permanently-empty panel is back in the accepted set"
  printf '%s' "$diag" | grep -q UNKNOWN-METRICS \
    || fail "c2 teeth: the bare-HIST plant reddened for the wrong reason: $diag"
  diag=$(python3 "$WORK/check_metrics.py" "$WORK/vals-foreign.yaml" "$WORK/whitelist.txt" 2>&1) \
    && fail "c2 teeth: the planted node_load5 selector escaped — the NIT-1 foreign-metric lane is open"
  printf '%s' "$diag" | grep -q FOREIGN-METRICS \
    || fail "c2 teeth: the foreign plant reddened for the wrong reason: $diag"
  # Counter-suffix refusal stays substitution-based but anchors a REQUIRED
  # family (coverage arm guarantees it): a _bucket on a counter must refuse.
  python3 - "$VALS" "$WORK/vals-countsfx.yaml" <<'PY' || fail "c2 teeth harness: could not build the counter-suffix plant"
import sys, yaml
src, dst = sys.argv[1:3]
d = yaml.safe_load(open(src))
e = ((d.get("grafana") or {}).get("dashboards") or {}).get("inference", {}).get("litellm")
assert "litellm_proxy_total_requests_metric" in e["json"], "required-family anchor missing (coverage arm is also red)"
e["json"] = e["json"].replace("litellm_proxy_total_requests_metric", "litellm_proxy_total_requests_metric_bucket", 1)
yaml.safe_dump(d, open(dst, "w"))
PY
  diag=$(python3 "$WORK/check_metrics.py" "$WORK/vals-countsfx.yaml" "$WORK/whitelist.txt" 2>&1) \
    && fail "c2 teeth: a _bucket on a counter family passed — the widening swallowed the made-up refusal"
  printf '%s' "$diag" | grep -q UNKNOWN-METRICS \
    || fail "c2 teeth: the counter-suffix plant reddened for the wrong reason: $diag"
  ok "c2[AC2]: every PromQL metric name on the pinned-image whitelist (D25 histogram forms for TTFT/queue; bare HIST names and counter-suffix forms refuse) and the D15/req-3 families are all covered; AM-9 synthetic plants prove accept/bare-refuse/foreign-refuse/counter-suffix-refuse every run — no shipped-text needles"
fi

# --- c3: preservation + no-renovate + provider list frozen (AC3/AC4) -----------------
# AM-7 (C06 hand-back): the annotation leg anchored `^    litellm:` at FOUR
# spaces while house dashboard entries sit at SIX (radiance/radiance-fleet/
# litellm) — the arm could never fire on a correctly-indented entry (F16's
# vacuous class). Re-anchored by DERIVED indentation, scanning the whole entry
# (contiguous comment block above the key + body to the next sibling), and
# moved into a file so the teeth run the SAME checker. The key lookup asserts
# uniqueness LOUD — a future second `litellm:` line fails the harness instead
# of silently picking one.
cat >"$WORK/check_preserve.py" <<'PY'
import hashlib, json, sys, yaml
path, dash_sha, prov_sha = sys.argv[1:4]
d = yaml.safe_load(open(path))
g = d.get("grafana") or {}
dashboards = g.get("dashboards") or {}
rest = {p: {k: v for k, v in (entries or {}).items() if not (p == "inference" and k == "litellm")}
        for p, entries in dashboards.items()}
errs = []
if hashlib.sha256(json.dumps(rest, sort_keys=True).encode()).hexdigest() != dash_sha:
    errs.append("PRE-DRIFT: dashboard entries outside the new litellm key are not byte-identical to the pre-C06 fingerprint")
if hashlib.sha256(json.dumps(g.get("dashboardProviders"), sort_keys=True).encode()).hexdigest() != prov_sha:
    errs.append("PRE-DRIFT: grafana.dashboardProviders moved — C06 adds NO provider; the inference family already mounts at /var/lib/grafana/dashboards/inference")
lines = open(path).read().splitlines()
idx = [i for i, ln in enumerate(lines) if ln.strip() == "litellm:"]
assert len(idx) == 1, f"AM-7 leg cannot locate the entry uniquely: {len(idx)} bare litellm: key lines — re-anchor via the test session"
ki = idx[0]
key_indent = len(lines[ki]) - len(lines[ki].lstrip(" "))
block = []
j = ki - 1
while j >= 0:
    s = lines[j].strip()
    if s.startswith("#"):
        block.append(s)
    elif s:
        break
    j -= 1
k = ki
while k < len(lines):
    ln = lines[k]
    if k > ki and ln.strip() and (len(ln) - len(ln.lstrip(" "))) <= key_indent:
        break
    block.append(ln)
    k += 1
hits = [b.strip() for b in block if "# renovate" in b]
if hits:
    errs.append("a # renovate annotation sits on the inline json: entry — annotations belong to gnetId/raw-URL rows only (AC4): "
                f"{hits}")
print(";".join(errs) if errs else "preserved-ok")
sys.exit(1 if errs else 0)
PY
if want c3; then
  out=$(python3 "$WORK/check_preserve.py" "$VALS" "$PRE_DASHBOARDS_SHA" "$PRE_PROVIDERS_SHA" 2>&1) \
    || fail "c3 (AC3/AC4): a preserved monitoring surface moved or an annotation landed on the inline entry (reason above)"
  # AM-7 teeth (F16, both directions + reason checks): plant a # renovate
  # annotation ABOVE the key and INSIDE the body — each must redden with the
  # annotation reason (comments are invisible to the YAML parse, so the
  # fingerprint legs stay green and cannot mask/cause the fire); plus a
  # tampered preserved entry proving the fingerprint leg is live. Comments
  # change no parsed byte, so these plants grade exactly one leg each.
  python3 - "$VALS" "$WORK/vals-annot-above.yaml" "$WORK/vals-annot-inside.yaml" <<'PY' || fail "c3 teeth harness: could not build the annotation plants"
import sys
src, above, inside = sys.argv[1:4]
lines = open(src).read().splitlines(keepends=True)
idx = [i for i, ln in enumerate(lines) if ln.strip() == "litellm:"]
assert len(idx) == 1, f"litellm key not unique: {idx}"
i = idx[0]
indent = lines[i][:len(lines[i]) - len(lines[i].lstrip(" "))]
open(above, "w").write("".join(lines[:i]) + indent + '# renovate: depName="LiteLLM"\n' + "".join(lines[i:]))
open(inside, "w").write("".join(lines[:i + 1]) + indent + '  # renovate: depName="LiteLLM"\n' + "".join(lines[i + 1:]))
PY
  for plant in annot-above annot-inside; do
    diag=$(python3 "$WORK/check_preserve.py" "$WORK/vals-$plant.yaml" "$PRE_DASHBOARDS_SHA" "$PRE_PROVIDERS_SHA" 2>&1) \
      && fail "c3 teeth: the planted $plant # renovate line passed — the annotation leg still cannot fire"
    printf '%s' "$diag" | grep -qi renovate \
      || fail "c3 teeth: the $plant plant reddened for the wrong reason: $diag"
  done
  python3 - "$VALS" "$WORK/vals-tampered.yaml" <<'PY' || fail "c3 teeth harness: could not tamper a preserved entry"
import sys, yaml
src, dst = sys.argv[1:3]
d = yaml.safe_load(open(src))
d["grafana"]["dashboards"]["inference"]["am7-tampered"] = {"gnetId": 12345, "revision": 1}
yaml.safe_dump(d, open(dst, "w"))
PY
  diag=$(python3 "$WORK/check_preserve.py" "$WORK/vals-tampered.yaml" "$PRE_DASHBOARDS_SHA" "$PRE_PROVIDERS_SHA" 2>&1) \
    && fail "c3 teeth: a tampered preserved entry still passed — the fingerprint leg is vacuous"
  printf '%s' "$diag" | grep -q PRE-DRIFT \
    || fail "c3 teeth: the tamper reddened for the wrong reason: $diag"
  ok "c3[AC3/AC4]: every pre-existing dashboard entry and the provider list equal their pre-C06 fingerprints, and the inline entry carries no renovate annotation; planted # renovate lines above the key and in the body redden with the annotation reason, and a tampered preserved entry reddens with PRE-DRIFT (AM-7 — the four-space anchor could never fire)"
fi

# --- c4: umbrella lint/template smoke (helm-guarded) ----------------------------------
if want c4; then
  if ! command -v helm >/dev/null 2>&1; then
    skip "c4 needs helm (export PATH=\$HOME/.local/bin:\$PATH) — lint/template leg not run, LOUD"
  elif grep -q '^dependencies:' services/monitoring/prod/Chart.yaml \
       && ! ls services/monitoring/prod/charts/*.tgz >/dev/null 2>&1; then
    # AM-7: the pre-fix probe was UNCONDITIONAL — on this zero-dependency
    # umbrella (no dependencies: block, no charts/ dir) it always printed a
    # skip note claiming the legs were skipped while lint+template actually
    # ran and passed. The tgz gate now fires only when the umbrella really
    # declares subcharts and their tarballs are absent.
    skip "c4: the umbrella declares subcharts but charts/*.tgz is empty (run: helm dependency build services/monitoring/prod) — lint/template legs skipped with them, values-level arms above still ran, LOUD"
  else
    helm lint services/monitoring/prod --set domain=spencerslab.com --set clusterName=monitoring >/dev/null \
      || fail "c4: helm lint services/monitoring/prod failed with the C06 entry in place"
    helm template monitoring services/monitoring/prod --set domain=spencerslab.com --set clusterName=monitoring >/dev/null \
      || fail "c4: the monitoring umbrella render failed with the C06 entry in place"
    ok "c4: helm lint + template of services/monitoring/prod pass with the litellm entry in place (zero-dependency umbrella: the tgz gate stands ready for a declared subchart)"
  fi
fi

# --- c5: cross-surface law — every queried family is config-enabled (D26) -----------
# The dead-panel class killer: c2 proves the NAME is on the tag's whitelist, but
# a whitelisted family the router config does not ENABLE exports no series at
# all — the panel is empty forever and every arm above stays green. The enabled
# set is the union of the prometheus_metrics_config groups' metrics lists in
# charts/ai-router/values.yaml; queried families are DERIVED from the shipped
# exprs (histogram suffixes and the counter _total stripped to the family) —
# no second list to drift.
cat >"$WORK/check_xsurface.py" <<'PY'
import json, re, sys, yaml
vals_path, cfg_path = sys.argv[1:3]
d = yaml.safe_load(open(vals_path))
entry = ((d.get("grafana") or {}).get("dashboards") or {}).get("inference", {}).get("litellm")
if not entry or "json" not in entry:
    print("ENTRY-ABSENT: no litellm inline json to read queries from (C06 not landed)")
    sys.exit(1)
cfg = yaml.safe_load(open(cfg_path))
pmc = (((cfg or {}).get("config") or {}).get("litellm_settings") or {}).get("prometheus_metrics_config")
if not isinstance(pmc, list) or not pmc:
    print(f"CONFIG-ABSENT: {cfg_path} carries no prometheus_metrics_config (C02 not landed?) — cross-surface law has no enabled set")
    sys.exit(1)
enabled = {str(m) for grp in pmc for m in (grp.get("metrics") or [])}
assert enabled, "prometheus_metrics_config groups carry no metrics — nothing would ever be exported"
dash = json.loads(entry["json"])
exprs = []
def walk(o):
    if isinstance(o, dict):
        for k, v in o.items():
            if k == "expr" and isinstance(v, str):
                exprs.append(v)
            walk(v)
    elif isinstance(o, list):
        for v in o:
            walk(v)
walk(dash)
assert exprs, "the dashboard has no expr strings — nothing would ever plot"
def family(name):
    for sfx in ("_bucket", "_sum", "_count"):
        if name.endswith(sfx):
            name = name[: -len(sfx)]
            break
    return name[: -len("_total")] if name.endswith("_total") else name
queried = {family(m) for e in exprs for m in re.findall(r"\blitellm_[a-z0-9_]+", e)}
dead = queried - enabled
if dead:
    print(f"DEAD-PANEL (D26): the dashboard queries {sorted(dead)} but the router config enables only "
          f"{sorted(enabled)} — a family outside prometheus_metrics_config exports no series, so the panel "
          "is empty forever (enable it in charts/ai-router/values.yaml or drop the query)")
    sys.exit(1)
print(f"xsurface-ok ({len(queried)} queried families inside the {len(enabled)}-family enabled set)")
sys.exit(0)
PY
if want c5; then
  out=$(python3 "$WORK/check_xsurface.py" "$VALS" "$AI_VALS" 2>&1) \
    || fail "c5 (D26 cross-surface): $out"
  # Teeth (AM-9 synthetic shape — no shipped-text needles): query a REAL tag
  # family that is c2-whitelisted but config-DISABLED (litellm_spend_metric).
  # Whitelisted-but-unenabled is what makes this a cross-surface-only bite: c2
  # would sail it through green, and only the enabled-set law reddens it.
  python3 - "$VALS" "$WORK/vals-deadpanel.yaml" <<'PY' || fail "c5 teeth harness: could not build the dead-panel plant"
import json, sys, yaml
src, dst = sys.argv[1:3]
d = yaml.safe_load(open(src))
e = ((d.get("grafana") or {}).get("dashboards") or {}).get("inference", {}).get("litellm")
assert e and "json" in e, "no litellm json entry to plant into"
dash = json.loads(e["json"])
dash.setdefault("panels", []).append({
    "title": "D26 teeth plant (synthetic harness panel, never a real plot)",
    "type": "timeseries",
    "datasource": {"type": "prometheus", "uid": "prometheus"},
    "targets": [{"refId": "A", "datasource": {"type": "prometheus", "uid": "prometheus"},
                 "expr": 'sum by (requested_model)(rate(litellm_spend_metric_total{requested_model=~".*"}[$__rate_interval]))'}],
})
e["json"] = json.dumps(dash)
yaml.safe_dump(d, open(dst, "w"))
PY
  diag=$(python3 "$WORK/check_xsurface.py" "$WORK/vals-deadpanel.yaml" "$AI_VALS" 2>&1) \
    && fail "c5 teeth: the planted litellm_spend_metric query stayed green — the cross-surface arm is vacuous"
  printf '%s' "$diag" | grep -q DEAD-PANEL \
    || fail "c5 teeth: the dead-panel plant reddened for the wrong reason: $diag"
  ok "c5[D26]: every dashboard-queried family is enabled in the router's prometheus_metrics_config (families derived from the queried spellings, hist/_total stripped); the planted c2-legal-but-disabled litellm_spend_metric query reddens DEAD-PANEL"
fi

printf 'PASS: cf-179 litellm dashboard checks (%d ok)\n' "$checks"
