#!/usr/bin/env bash
# cf-179 C06 — LiteLLM inference dashboard (chunks/C06.md Tests, the
# vllm-dashboards.sh house shape). AM-17 owner-review delivery change: the
# dashboard no longer rides an INLINE json: values entry — it ships as the
# repo file services/monitoring/prod/dashboards/litellm.json, loaded by the
# umbrella ConfigMap services/monitoring/prod/templates/
# configmap-grafana-dashboards-litellm.yaml (name grafana-dashboards-litellm)
# and mounted through grafana.dashboardsConfigMaps (provider litellm, folder
# Inference). This suite validates exactly that chain: FILE bytes (c1/c2),
# the rendered ConfigMap equals the file + the provider/mount wiring (c1),
# the preserved monitoring surfaces (c3), the umbrella render (c4) and the
# cross-surface enabled-set law (c5). The D12 no-gnetId law and the no-
# renovate-annotation law survive on the new surfaces: a file delivery is
# git-owned like the inline entry was, and the umbrella ConfigMap only
# accepts the repo file, so an annotation on either is out of contract.
#
# c6 grades the second file delivery the same way: the radiance-fleet
# dashboard (uid radiance-fleet, 18 panels, 8 literal model_name
# legendFormats) moved out of the inline json: entry because the
# ApplicationSet goTemplate deep-replace rejects template actions in
# embedded Values — it ships as dashboards/radiance-fleet.json through
# the umbrella ConfigMap grafana-dashboards-radiance-fleet (provider
# radiance-fleet, folder Inference), and c3's preservation fingerprints
# now exclude both file-delivered entries.
#
# c3's existing-entries arm is a PRESERVATION arm (green now, must stay
# green). D25/D26 label + histogram truths (see TEST_SPEC AM-8..AM-17) are
# the panel law; the whitelist below is the offline proof of the metric
# NAMES, the C07 item-15 census the live proof of the labels.
#
# Run from the repo root:
#   bash tests/services/litellm-dashboards.sh           # c1..c6
#   bash tests/services/litellm-dashboards.sh c1 c2     # subset
set -euo pipefail
export PATH=$HOME/.local/bin:$PATH

cd "$(git rev-parse --show-toplevel)"

VALS="services/monitoring/prod/values.yaml"
DASH_FILE="services/monitoring/prod/dashboards/litellm.json"
CM_TEMPLATE="services/monitoring/prod/templates/configmap-grafana-dashboards-litellm.yaml"
RF_DASH_FILE="services/monitoring/prod/dashboards/radiance-fleet.json"
RF_CM_TEMPLATE="services/monitoring/prod/templates/configmap-grafana-dashboards-radiance-fleet.yaml"
# D26 cross-surface law (c5): the router's own config is the second surface —
# every family the dashboard queries must be enabled there.
AI_VALS="charts/litellm/values.yaml"
# grafana.dashboards (whole map MINUS the moved litellm inline entry,
# canonical-JSON) captured by the agent-test session 2026-12-09 pre-C06: the
# pre-existing entries survive byte-true (the litellm entry's departure to
# the file delivery changes the minus-litellm map NOT at all). RE-FROZEN at
# AM-20 (2026-12-10, test session): main #219 (0f544c77c, owner fleet-pin
# ruling cf-161 D58) moved inference.radiance.url (raw URL v2.7.0 -> v2.9.0;
# MINOR-R6-3 dated correction — the radiance-fleet entry is the inline-json
# twin and has no URL, the moved key was named wrong at write time)
# v2.7.0 -> v2.9.0 — a legitimate preserved-surface move by another ticket
# (single-entry delta verified against e754038fe); the old era pinned
# b3425d3c7ed9e9779a646406e11db85210571ca9d5d284ee3e53f8db1ff772cd. Providers
# (AM-17/e754038fe): the providers law grades dashboardProviders MINUS the
# one ruled litellm provider entry through the SAME wrapper shape as the
# original pre-C06 constant below — verified byte-equal at the AM-17 re-home
# AND again at AM-20 (#219 moved NO provider); df365b2f stands. RE-FROZEN
# for the radiance-fleet file-out: the dashboards fingerprint now grades
# the map MINUS both file-delivered entries (litellm and radiance-fleet);
# excluding both, the providers fingerprint is unchanged, so df365b2f
# stands. The dashboards freeze d4a222bf covers the inference.radiance
# URL at v2.12.0 (AD-437, which had already drifted the 26b1d7f9 freeze
# taken at v2.9.0) with the radiance-fleet inline entry removed.
PRE_DASHBOARDS_SHA=d4a222bff54d6ee5057acc3fc1576372e13dc42662d23904a2f26bfd14d8e111
PRE_PROVIDERS_SHA=df365b2f20e702d93ebf229a711b57bb87b24d62ada347eb01e2de37201ac55a

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
skip() { printf 'skip: %s\n' "$1" >&2; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6; do WANT["c$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^c[1-6]$ ]] || fail "unknown check id '$a' (expected C1..C6)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

WORK=$(mktemp -d /tmp/opencode/litellm-dashboards.XXXXXX)
trap 'rm -rf "$WORK"' EXIT

[ -f "$DASH_FILE" ] || fail "precondition: $DASH_FILE missing (AM-17 delivery not landed)"
[ -f "$CM_TEMPLATE" ] || fail "precondition: $CM_TEMPLATE missing (AM-17 delivery not landed)"
[ -f "$RF_DASH_FILE" ] || fail "precondition: $RF_DASH_FILE missing (radiance-fleet file-out not landed)"
[ -f "$RF_CM_TEMPLATE" ] || fail "precondition: $RF_CM_TEMPLATE missing (radiance-fleet file-out not landed)"

# Metric whitelist — LiteLLM v1.113.0 families per RESEARCH Q4 [S10][S46]
# (counters arrive with the _total suffix; the check strips it; the five
# histogram families below arrive as _bucket/_sum/_count). Keep this list =
# the prometheus contract of the PINNED image; a bump re-derives it via the
# test session. AM-25 dated note: the pin moved v1.113.0 -> v1.113.2 (main
# renovate fleet, D42a rebase); the 1.113.1/1.113.2 release notes touch no
# prometheus/metrics surface (verified against upstream release notes
# 2026-12-11), so the family list survives the patch series — a MINOR bump
# still requires re-derivation here. cf-205 wave-8 dated re-pin (2026-12-13):
# main renovate d79d18a0f moved the shipped tag to 1.113.4; the 1.113.3/1.113.4
# notes (spend-ledger delivery, FIPS images, Bedrock web_search, MCP
# tools/list speed) touch no prometheus family or label surface either —
# verified against upstream release notes the same day — so the list stands.
# D26 round-2 review NIT-2: litellm_in_flight_requests is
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

# --- c1: delivery chain (AC1, AM-17 shape) -----------------------------------------
cat >"$WORK/check_entry.py" <<'PY'
import json, sys, yaml
file_path, vals_path = sys.argv[1:3]
errs = []
try:
    dash = json.loads(open(file_path).read())
except Exception as ex:
    print(f"FILE-UNPARSEABLE: {file_path}: {ex}")
    sys.exit(1)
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
if "gnetId" in dash or "url" in dash:
    errs.append("a gnetId/url key sits in the file — there is NO official LiteLLM dashboard (24965 is third-party; D12)")
d = yaml.safe_load(open(vals_path))
g = d.get("grafana") or {}
dcm = g.get("dashboardsConfigMaps") or {}
if dcm.get("litellm") != "grafana-dashboards-litellm":
    errs.append(f"grafana.dashboardsConfigMaps.litellm is {dcm.get('litellm')!r}, want grafana-dashboards-litellm (the mount wiring)")
prov_raw = (g.get("dashboardProviders") or {}).get("dashboardproviders.yaml") or ""
prov_doc = yaml.safe_load(prov_raw) if isinstance(prov_raw, str) else prov_raw
names = {p.get("name"): p for p in (prov_doc or {}).get("providers", [])}
pv = names.get("litellm")
if not pv:
    errs.append("no litellm provider in dashboardProviders — the ConfigMap would mount nothing")
elif pv.get("folder") != "Inference" or pv.get("options", {}).get("path") != "/var/lib/grafana/dashboards/litellm":
    errs.append(f"litellm provider miswired: folder {pv.get('folder')!r} path {pv.get('options', {}).get('path')!r} (want Inference + .../dashboards/litellm)")
print(";".join(errs) if errs else "entry-ok")
sys.exit(1 if errs else 0)
PY
if want c1; then
  out=$(python3 "$WORK/check_entry.py" "$DASH_FILE" "$VALS" 2>&1) || fail "c1 (AC1, AM-17 delivery chain): $out"
  # Teeth: strip the panels from a copy of the FILE -> the shape arm must redden.
  python3 - "$DASH_FILE" "$WORK/dash-nopanels.json" <<'PY' || fail "c1 teeth harness: could not strip the panels copy"
import json, sys
src, dst = sys.argv[1:3]
d = json.loads(open(src).read())
assert (d.get("panels") or []), "no panels to strip (main arm already red)"
d["panels"] = []
open(dst, "w").write(json.dumps(d))
PY
  python3 "$WORK/check_entry.py" "$WORK/dash-nopanels.json" "$VALS" >/dev/null 2>&1 \
    && fail "c1 teeth: the panels-stripped copy still passed — the shape arm is vacuous"
  # Render leg: the umbrella ConfigMap must carry byte-equal JSON semantics.
  cat >"$WORK/check_cm.py" <<'PY'
import json, sys, yaml
umb, dash_path = sys.argv[1:3]
want = json.loads(open(dash_path).read())
cms = [d for d in yaml.safe_load_all(open(umb)) if d and d.get("kind") == "ConfigMap"
       and d.get("metadata", {}).get("name") == "grafana-dashboards-litellm"]
if len(cms) != 1:
    raise SystemExit(f"CM-COUNT: {len(cms)} grafana-dashboards-litellm ConfigMaps render, want 1")
got = cms[0]["data"].get("litellm.json")
if got is None:
    raise SystemExit("CM-EMPTY: the ConfigMap carries no litellm.json key (.Files.Glob broke?)")
if json.loads(got) != want:
    raise SystemExit("CM-DRIFT: the rendered ConfigMap content differs from the repo file bytes")
print("cm-ok")
PY
  if command -v helm >/dev/null 2>&1; then
    helm template monitoring services/monitoring/prod --set domain=spencerslab.com --set clusterName=monitoring >"$WORK/umb.yaml" 2>"$WORK/umb.err" \
      || fail "c1: the umbrella render failed with the AM-17 delivery in place: $(head -1 "$WORK/umb.err")"
    out=$(python3 "$WORK/check_cm.py" "$WORK/umb.yaml" "$DASH_FILE" 2>&1) \
      || fail "c1 (AC1): the rendered ConfigMap does not carry the file bytes: $out"
    ok "c1[AC1/AM-17]: dashboards/litellm.json parses with title + uid + >=7 prometheus-datasource panels (no gnetId/url), the provider + dashboardsConfigMaps wiring mounts it into Inference, the rendered ConfigMap equals the file bytes; the panels-stripped plant reddens"
  else
    skip "c1 render leg: helm absent (export PATH=\$HOME/.local/bin:\$PATH) — the ConfigMap-vs-file compare not run, LOUD; the file+values arms above ran"
    ok "c1[AC1/AM-17]: dashboards/litellm.json parses with title + uid + >=7 prometheus-datasource panels (no gnetId/url) and the provider + dashboardsConfigMaps wiring mounts it into Inference (render leg skipped, see note)"
  fi
fi

# --- c2: metric whitelist over every PromQL string (AC2) ----------------------------
cat >"$WORK/check_metrics.py" <<'PY'
import json, re, sys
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
dash = json.loads(open(path).read())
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
    errs.append(f"UNKNOWN-METRICS: {sorted(unknown)} are not in the 1.113-series whitelist (RESEARCH Q4 + D25 histogram forms; pin v1.113.4, digs at v1.113.0) — a made-up metric renders an empty panel forever")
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
  out=$(python3 "$WORK/check_metrics.py" "$DASH_FILE" "$WORK/whitelist.txt" 2>&1) || fail "c2 (AC2): $out"
  # Teeth: plant a made-up metric into a copy of the FILE -> whitelist bites.
  python3 - "$DASH_FILE" "$WORK/dash-bogus.json" <<'PY' || fail "c2 teeth harness: could not plant the bogus metric"
import json, sys
src, dst = sys.argv[1:3]
t = open(src).read()
assert "litellm_proxy_total_requests_metric" in t, "anchor missing (main arm already red — C06)"
open(dst, "w").write(t.replace("litellm_proxy_total_requests_metric", "litellm_made_up_metric", 1))
PY
  diag=$(python3 "$WORK/check_metrics.py" "$WORK/dash-bogus.json" "$WORK/whitelist.txt" 2>&1) \
    && fail "c2 teeth: the planted litellm_made_up_metric escaped the whitelist — vacuous"
  printf '%s' "$diag" | grep -q UNKNOWN-METRICS \
    || fail "c2 teeth: the plant reddened for the wrong reason: $diag"
  # AM-9 synthetic plants (durability law: the plants OWN their shapes, no
  # shipped-text needles): synthetic panel APPENDs graded by the same checker.
  python3 - "$DASH_FILE" "$WORK/dash-hist.yaml" "$WORK/dash-bare.yaml" "$WORK/dash-foreign.yaml" <<'PY' || fail "c2 teeth harness: could not build the AM-9 synthetic plants"
import json, sys
src, accept, bare, foreign = sys.argv[1:5]
def plant(dst, exprs):
    dash = json.loads(open(src).read())
    dash.setdefault("panels", []).append({
        "title": "AM-9 teeth plant (synthetic harness panel, never a real plot)",
        "type": "timeseries",
        "datasource": {"type": "prometheus", "uid": "prometheus"},
        "targets": [{"refId": "A", "datasource": {"type": "prometheus", "uid": "prometheus"},
                     "expr": x} for x in exprs],
    })
    open(dst, "w").write(json.dumps(dash))
plant(accept, [
    'histogram_quantile(0.95, sum(rate(litellm_llm_api_time_to_first_token_metric_bucket[$__rate_interval])) by (le))',
    'sum(rate(litellm_llm_api_time_to_first_token_metric_sum[$__rate_interval])) / sum(rate(litellm_llm_api_time_to_first_token_metric_count[$__rate_interval]))',
    'sum(rate(litellm_request_queue_time_seconds_bucket{requested_model=~".*"}[$__rate_interval])) by (le)',
    'avg_over_time(litellm_deployment_state[5m])',
])
plant(bare, ['avg(litellm_request_queue_time_seconds{requested_model=~".*"})'])
plant(foreign, ['sum(rate(node_load5{job=~".*"}[5m]))'])
PY
  python3 "$WORK/check_metrics.py" "$WORK/dash-hist.yaml" "$WORK/whitelist.txt" >/dev/null 2>&1 \
    || fail "c2 teeth: the synthetic histogram-forms plant reddened — the D25 widening is not wired"
  diag=$(python3 "$WORK/check_metrics.py" "$WORK/dash-bare.yaml" "$WORK/whitelist.txt" 2>&1) \
    && fail "c2 teeth: a bare-name histogram selector passed — MAJOR-2's permanently-empty panel is back in the accepted set"
  printf '%s' "$diag" | grep -q UNKNOWN-METRICS \
    || fail "c2 teeth: the bare-HIST plant reddened for the wrong reason: $diag"
  diag=$(python3 "$WORK/check_metrics.py" "$WORK/dash-foreign.yaml" "$WORK/whitelist.txt" 2>&1) \
    && fail "c2 teeth: the planted node_load5 selector escaped — the NIT-1 foreign-metric lane is open"
  printf '%s' "$diag" | grep -q FOREIGN-METRICS \
    || fail "c2 teeth: the foreign plant reddened for the wrong reason: $diag"
  # Counter-suffix refusal (required-family anchored): a _bucket on a counter
  # must refuse — the widening stays surgical.
  python3 - "$DASH_FILE" "$WORK/dash-countsfx.json" <<'PY' || fail "c2 teeth harness: could not build the counter-suffix plant"
import json, sys
src, dst = sys.argv[1:3]
t = open(src).read()
assert "litellm_proxy_total_requests_metric" in t, "required-family anchor missing"
open(dst, "w").write(t.replace("litellm_proxy_total_requests_metric", "litellm_proxy_total_requests_metric_bucket", 1))
PY
  diag=$(python3 "$WORK/check_metrics.py" "$WORK/dash-countsfx.json" "$WORK/whitelist.txt" 2>&1) \
    && fail "c2 teeth: a _bucket on a counter family passed — the widening swallowed the made-up refusal"
  printf '%s' "$diag" | grep -q UNKNOWN-METRICS \
    || fail "c2 teeth: the counter-suffix plant reddened for the wrong reason: $diag"
  ok "c2[AC2]: every PromQL metric name on the pinned-image whitelist (D25 histogram forms; bare HIST names and counter-suffix forms refuse) and the D15/req-3 families are all covered; AM-9 synthetic plants prove accept/bare-refuse/foreign-refuse/counter-suffix-refuse every run — the FILE delivery changed nothing in the grading"
fi

# --- c3: preservation + no-renovate + provider list frozen (AC3/AC4) -----------------
# AM-17 re-home: the values inline entry moved to the file delivery, so the
# minus-litellm dashboards map was UNCHANGED at that era (b3425d3c held then).
# The radiance-fleet file-out extends the same law to a second delivery: the
# fingerprints below now exclude BOTH file-delivered entries (litellm and
# radiance-fleet), re-frozen as recorded above; the minus-both map is what
# remains after both inline entries depart, so a preserved-surface move
# still reddens, while either file delivery landing or leaving does not.
# AM-20 re-froze it to 26b1d7f9 when main #219 (D58 fleet pin, dated above)
# legitimately moved inference.radiance.url v2.7.0 -> v2.9.0 (MINOR-R6-3: the
# radiance-fleet inline-json entry has no URL — named wrong at write time). The providers
# leg grades the minus-both WRAPPER through the original pre-C06 shape:
# byte-equal at the re-home AND at AM-20 (#219 moved no provider), so df365b2f
# stands as the
# constant and the e754038fe provider entry is the only delta — the exact-one
# litellm-provider leg below pins that it exists, and the radiance-fleet
# provider is pinned the same way. The no-renovate law now
# grades each delivery's FILE and ConfigMap TEMPLATE (the json admits no
# comments; a '# renovate' line in either is the AC4 class).
cat >"$WORK/check_preserve.py" <<'PY'
import hashlib, json, sys, yaml
vals_path, dash_path, tpl_path, rf_dash_path, rf_tpl_path, dash_sha, prov_minus_sha = sys.argv[1:8]
d = yaml.safe_load(open(vals_path))
g = d.get("grafana") or {}
dashboards = g.get("dashboards") or {}
rest = {p: {k: v for k, v in (entries or {}).items() if not (p == "inference" and k in ("litellm", "radiance-fleet"))}
        for p, entries in dashboards.items()}
errs = []
if hashlib.sha256(json.dumps(rest, sort_keys=True).encode()).hexdigest() != dash_sha:
    errs.append("PRE-DRIFT: dashboard entries outside the file-delivered litellm and radiance-fleet deliveries are not byte-identical to the re-frozen fingerprint")
prov_raw = (g.get("dashboardProviders") or {}).get("dashboardproviders.yaml") or ""
prov_doc = yaml.safe_load(prov_raw) if isinstance(prov_raw, str) else (prov_raw or {})
prov_minus = {"dashboardproviders.yaml": dict(prov_doc, providers=[
    p for p in prov_doc.get("providers", []) if p.get("name") not in ("litellm", "radiance-fleet")])}
if hashlib.sha256(json.dumps(prov_minus, sort_keys=True).encode()).hexdigest() != prov_minus_sha:
    errs.append("PRE-DRIFT: grafana.dashboardProviders moved beyond the litellm and radiance-fleet provider entries — the minus-both wrapper must equal the re-frozen fingerprint (one provider added by e754038fe, one by the radiance-fleet file-out, nothing else)")
for provider, delivery in (("litellm", "AM-17"), ("radiance-fleet", "file-out")):
    if sum(1 for p in prov_doc.get("providers", []) if p.get("name") == provider) != 1:
        errs.append(f"the {provider} provider is absent or duplicated — exactly one mounts the {delivery} ConfigMap")
for path in (dash_path, tpl_path, rf_dash_path, rf_tpl_path):
    if "# renovate" in open(path).read():
        errs.append(f"a # renovate annotation sits in {path} — the file/template delivery is git-owned, annotations belong to gnetId/raw-URL rows only (AC4)")
print(";".join(errs) if errs else "preserved-ok")
sys.exit(1 if errs else 0)
PY
if want c3; then
  out=$(python3 "$WORK/check_preserve.py" "$VALS" "$DASH_FILE" "$CM_TEMPLATE" "$RF_DASH_FILE" "$RF_CM_TEMPLATE" "$PRE_DASHBOARDS_SHA" "$PRE_PROVIDERS_SHA" 2>&1) \
    || fail "c3 (AC3/AC4): a preserved monitoring surface moved or an annotation landed on the delivery: $out"
  # Teeth, AM-7 idiom (same checker, plants on copies): tamper the preserved
  # dashboards map; tamper the providers list (beyond the ruled litellm entry);
  # plant a # renovate line into the template copy.
  python3 - "$VALS" "$WORK/vals-tampered.yaml" <<'PY' || fail "c3 teeth harness: could not tamper a preserved entry"
import sys, yaml
src, dst = sys.argv[1:3]
d = yaml.safe_load(open(src))
d["grafana"]["dashboards"]["inference"]["am7-tampered"] = {"gnetId": 12345, "revision": 1}
yaml.safe_dump(d, open(dst, "w"))
PY
  diag=$(python3 "$WORK/check_preserve.py" "$WORK/vals-tampered.yaml" "$DASH_FILE" "$CM_TEMPLATE" "$RF_DASH_FILE" "$RF_CM_TEMPLATE" "$PRE_DASHBOARDS_SHA" "$PRE_PROVIDERS_SHA" 2>&1) \
    && fail "c3 teeth: a tampered preserved entry still passed — the dashboards fingerprint leg is vacuous"
  printf '%s' "$diag" | grep -q PRE-DRIFT \
    || fail "c3 teeth: the dashboards tamper reddened for the wrong reason: $diag"
  python3 - "$VALS" "$WORK/vals-provdrift.yaml" <<'PY' || fail "c3 teeth harness: could not tamper the providers list"
import sys, yaml
src, dst = sys.argv[1:3]
d = yaml.safe_load(open(src))
dp = d["grafana"]["dashboardProviders"]["dashboardproviders.yaml"]
doc = yaml.safe_load(dp) if isinstance(dp, str) else dp
doc["providers"] = [p for p in doc["providers"] if p.get("name") != "litellm"]
doc["providers"][0]["editable"] = False
d["grafana"]["dashboardProviders"]["dashboardproviders.yaml"] = yaml.safe_dump(doc)
yaml.safe_dump(d, open(dst, "w"))
PY
  diag=$(python3 "$WORK/check_preserve.py" "$WORK/vals-provdrift.yaml" "$DASH_FILE" "$CM_TEMPLATE" "$RF_DASH_FILE" "$RF_CM_TEMPLATE" "$PRE_DASHBOARDS_SHA" "$PRE_PROVIDERS_SHA" 2>&1) \
    && fail "c3 teeth: a providers tamper (beyond the ruled litellm entry) still passed — the providers fingerprint leg is vacuous"
  printf '%s' "$diag" | grep -q PRE-DRIFT \
    || fail "c3 teeth: the providers tamper reddened for the wrong reason: $diag"
  python3 - "$CM_TEMPLATE" "$WORK/tpl-annot.yaml" <<'PY' || fail "c3 teeth harness: could not build the annotation plant"
import sys
src, dst = sys.argv[1:3]
t = open(src).read()
open(dst, "w").write("# renovate: depName=\"LiteLLM\"\n" + t)
PY
  diag=$(python3 "$WORK/check_preserve.py" "$VALS" "$DASH_FILE" "$WORK/tpl-annot.yaml" "$RF_DASH_FILE" "$RF_CM_TEMPLATE" "$PRE_DASHBOARDS_SHA" "$PRE_PROVIDERS_SHA" 2>&1) \
    && fail "c3 teeth: a planted # renovate line in the template copy passed — the annotation leg is vacuous"
  printf '%s' "$diag" | grep -qi renovate \
    || fail "c3 teeth: the annotation plant reddened for the wrong reason: $diag"
  python3 - "$RF_CM_TEMPLATE" "$WORK/rf-tpl-annot.yaml" <<'PYRF' || fail "c3 teeth harness: could not build the radiance-fleet annotation plant"
import sys
src, dst = sys.argv[1:3]
t = open(src).read()
open(dst, "w").write("# renovate: depName=\"Radiance Fleet\"\n" + t)
PYRF
  diag=$(python3 "$WORK/check_preserve.py" "$VALS" "$DASH_FILE" "$CM_TEMPLATE" "$RF_DASH_FILE" "$WORK/rf-tpl-annot.yaml" "$PRE_DASHBOARDS_SHA" "$PRE_PROVIDERS_SHA" 2>&1) \
    && fail "c3 teeth: a planted # renovate line in the radiance-fleet template copy passed — the annotation leg is vacuous"
  printf '%s' "$diag" | grep -qi renovate \
    || fail "c3 teeth: the radiance-fleet annotation plant reddened for the wrong reason: $diag"
  ok "c3[AC3/AC4]: the minus-both (litellm + radiance-fleet) dashboard map and providers list equal their re-frozen fingerprints (the two ruled provider entries apart), both deliveries carry no renovate annotation; tampered dashboards map, tampered providers and the planted template annotations each redden with their own reason"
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
      || fail "c4: helm lint services/monitoring/prod failed with the AM-17 delivery in place"
    helm template monitoring services/monitoring/prod --set domain=spencerslab.com --set clusterName=monitoring >/dev/null \
      || fail "c4: the monitoring umbrella render failed with the AM-17 delivery in place"
    ok "c4: helm lint + template of services/monitoring/prod pass with the AM-17 file delivery in place (zero-dependency umbrella: the tgz gate stands ready for a declared subchart)"
  fi
fi

# --- c5: cross-surface law — every queried family is config-enabled (D26) -----------
# The dead-panel class killer: c2 proves the NAME is on the tag whitelist, but
# a whitelisted family the router config does not ENABLE exports no series at
# all — the panel is empty forever and every arm above stays green. The
# enabled set is the union of the prometheus_metrics_config groups' metrics
# lists in charts/litellm/values.yaml; queried families are DERIVED from the
# dashboard file's exprs (histogram suffixes and the counter _total stripped
# to the family) — no second list to drift.
cat >"$WORK/check_xsurface.py" <<'PY'
import json, re, sys, yaml
dash_path, cfg_path = sys.argv[1:3]
dash = json.loads(open(dash_path).read())
cfg = yaml.safe_load(open(cfg_path))
pmc = (((cfg or {}).get("config") or {}).get("litellm_settings") or {}).get("prometheus_metrics_config")
if not isinstance(pmc, list) or not pmc:
    print(f"CONFIG-ABSENT: {cfg_path} carries no prometheus_metrics_config (C02 not landed?) — cross-surface law has no enabled set")
    sys.exit(1)
enabled = {str(m) for grp in pmc for m in (grp.get("metrics") or [])}
assert enabled, "prometheus_metrics_config groups carry no metrics — nothing would ever be exported"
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
          "is empty forever (enable it in charts/litellm/values.yaml or drop the query)")
    sys.exit(1)
print(f"xsurface-ok ({len(queried)} queried families inside the {len(enabled)}-family enabled set)")
sys.exit(0)
PY
if want c5; then
  out=$(python3 "$WORK/check_xsurface.py" "$DASH_FILE" "$AI_VALS" 2>&1) \
    || fail "c5 (D26 cross-surface): $out"
  # Teeth (AM-9 synthetic shape — no shipped-text needles): query a REAL tag
  # family that is c2-whitelisted but config-DISABLED (litellm_spend_metric).
  # Whitelisted-but-unenabled is what makes this a cross-surface-only bite: c2
  # would sail it through green, and only the enabled-set law reddens it.
  python3 - "$DASH_FILE" "$WORK/dash-deadpanel.json" <<'PY' || fail "c5 teeth harness: could not build the dead-panel plant"
import json, sys
src, dst = sys.argv[1:3]
dash = json.loads(open(src).read())
dash.setdefault("panels", []).append({
    "title": "D26 teeth plant (synthetic harness panel, never a real plot)",
    "type": "timeseries",
    "datasource": {"type": "prometheus", "uid": "prometheus"},
    "targets": [{"refId": "A", "datasource": {"type": "prometheus", "uid": "prometheus"},
                 "expr": 'sum by (requested_model)(rate(litellm_spend_metric_total{requested_model=~".*"}[$__rate_interval]))'}],
})
open(dst, "w").write(json.dumps(dash))
PY
  diag=$(python3 "$WORK/check_xsurface.py" "$WORK/dash-deadpanel.json" "$AI_VALS" 2>&1) \
    && fail "c5 teeth: the planted litellm_spend_metric query stayed green — the cross-surface arm is vacuous"
  printf '%s' "$diag" | grep -q DEAD-PANEL \
    || fail "c5 teeth: the dead-panel plant reddened for the wrong reason: $diag"
  ok "c5[D26]: every dashboard-queried family is enabled in the router's prometheus_metrics_config (families derived from the queried spellings, hist/_total stripped); the planted c2-legal-but-disabled litellm_spend_metric query reddens DEAD-PANEL"
fi

# --- c6: radiance-fleet delivery chain (c1 shape, file-out) -----------------------
# The radiance-fleet twin of c1: FILE bytes (uid, 18 panels, ${datasource}
# templating, 8 model_name legendFormats), the provider + dashboardsConfigMaps
# wiring, no inline entry and no '{{' left in values.yaml, and the rendered
# ConfigMap carrying the file bytes exactly. The {{model_name}} legendFormats
# are the reason this delivery exists as a file: embedded in Values they are
# template actions for the ApplicationSet generator, not legend text.
cat >"$WORK/check_radiance_entry.py" <<'PY6ENTRY'
import json, sys, yaml
file_path, vals_path = sys.argv[1:3]
errs = []
try:
    dash = json.loads(open(file_path).read())
except Exception as ex:
    print(f"FILE-UNPARSEABLE: {file_path}: {ex}")
    sys.exit(1)
if dash.get("uid") != "radiance-fleet":
    errs.append(f"dashboard uid is {dash.get('uid')!r}, want radiance-fleet")
if not dash.get("title"):
    errs.append("dashboard json has no title")
panels = dash.get("panels") or []
if len(panels) != 18:
    errs.append(f"only {len(panels)} panels, want exactly 18 (the filed-out set)")
def ds_ok(ds):
    return isinstance(ds, dict) and ds.get("type") == "prometheus" and ds.get("uid") == "${datasource}"
bad = [p.get("title") for p in panels
       if p.get("type") != "row" and (not ds_ok(p.get("datasource"))
       or any(not ds_ok(t.get("datasource")) for t in p.get("targets") or []))]
if bad:
    errs.append(f"panels off the ${{datasource}} prometheus datasource: {bad}")
templ = (dash.get("templating") or {}).get("list") or []
if not any(v.get("name") == "datasource" and v.get("type") == "datasource" for v in templ):
    errs.append("no datasource templating variable — the ${datasource} panels have no source")
legends = sum(1 for p in panels for t in p.get("targets") or []
             if "{{model_name}}" in str(t.get("legendFormat", "")))
if legends != 8:
    errs.append(f"only {legends} {{model_name}} legendFormats, want exactly 8 (the per-lane split)")
raw = open(vals_path).read()
if "{{" in raw:
    errs.append("values.yaml still carries '{{' — the goTemplate deep-replace fault is not filed out")
d = yaml.safe_load(raw)
g = d.get("grafana") or {}
if "radiance-fleet" in ((g.get("dashboards") or {}).get("inference") or {}):
    errs.append("the inline dashboards.inference.radiance-fleet entry is back — the file is the only home")
if not ((g.get("dashboards") or {}).get("inference") or {}).get("radiance"):
    errs.append("inference.radiance (the url/datasource entry) is gone — only radiance-fleet files out")
dcm = g.get("dashboardsConfigMaps") or {}
if dcm.get("radiance-fleet") != "grafana-dashboards-radiance-fleet":
    errs.append(f"grafana.dashboardsConfigMaps.radiance-fleet is {dcm.get('radiance-fleet')!r}, want grafana-dashboards-radiance-fleet (the mount wiring)")
prov_raw = (g.get("dashboardProviders") or {}).get("dashboardproviders.yaml") or ""
prov_doc = yaml.safe_load(prov_raw) if isinstance(prov_raw, str) else prov_raw
names = {p.get("name"): p for p in (prov_doc or {}).get("providers", [])}
pv = names.get("radiance-fleet")
if not pv:
    errs.append("no radiance-fleet provider in dashboardProviders — the ConfigMap would mount nothing")
elif pv.get("folder") != "Inference" or pv.get("options", {}).get("path") != "/var/lib/grafana/dashboards/radiance-fleet":
    errs.append(f"radiance-fleet provider miswired: folder {pv.get('folder')!r} path {pv.get('options', {}).get('path')!r} (want Inference + .../dashboards/radiance-fleet)")
print(";".join(errs) if errs else "radiance-entry-ok")
sys.exit(1 if errs else 0)
PY6ENTRY
if want c6; then
  out=$(python3 "$WORK/check_radiance_entry.py" "$RF_DASH_FILE" "$VALS" 2>&1) || fail "c6: $out"
  # Teeth: strip the panels from a copy of the FILE -> the shape arm must redden.
  python3 - "$RF_DASH_FILE" "$WORK/rf-dash-nopanels.json" <<'PY6TEETH' || fail "c6 teeth harness: could not strip the panels copy"
import json, sys
src, dst = sys.argv[1:3]
d = json.loads(open(src).read())
assert (d.get("panels") or []), "no panels to strip (main arm already red)"
d["panels"] = []
open(dst, "w").write(json.dumps(d))
PY6TEETH
  python3 "$WORK/check_radiance_entry.py" "$WORK/rf-dash-nopanels.json" "$VALS" >/dev/null 2>&1 \
    && fail "c6 teeth: the panels-stripped copy still passed — the shape arm is vacuous"
  # Teeth: a '{{' back in a copy of values.yaml -> the no-template-actions arm must redden.
  python3 - "$VALS" "$WORK/vals-braces.yaml" <<'PY6BRACES' || fail "c6 teeth harness: could not plant the brace copy"
import sys
src, dst = sys.argv[1:3]
open(dst, "w").write(open(src).read() + "\n# {{model_name}}\n")
PY6BRACES
  diag=$(python3 "$WORK/check_radiance_entry.py" "$RF_DASH_FILE" "$WORK/vals-braces.yaml" 2>&1) \
    && fail "c6 teeth: a '{{' in values.yaml still passed — the no-template-actions arm is vacuous"
  printf '%s' "$diag" | grep -q "goTemplate" \
    || fail "c6 teeth: the brace plant reddened for the wrong reason: $diag"
  # Render leg: the umbrella ConfigMap must carry the file bytes exactly.
  cat >"$WORK/check_rf_cm.py" <<'PY6CM'
import json, sys, yaml
umb, dash_path = sys.argv[1:3]
cms = [d for d in yaml.safe_load_all(open(umb)) if d and d.get("kind") == "ConfigMap"
       and d.get("metadata", {}).get("name") == "grafana-dashboards-radiance-fleet"]
if len(cms) != 1:
    raise SystemExit(f"CM-COUNT: {len(cms)} grafana-dashboards-radiance-fleet ConfigMaps render, want 1")
got = cms[0]["data"].get("radiance-fleet.json")
if got is None:
    raise SystemExit("CM-EMPTY: the ConfigMap carries no radiance-fleet.json key (.Files.Glob broke?)")
if got != open(dash_path).read():
    raise SystemExit("CM-DRIFT: the rendered ConfigMap content differs from the repo file bytes")
if json.loads(got) != json.loads(open(dash_path).read()):
    raise SystemExit("CM-DRIFT: the rendered ConfigMap JSON differs from the repo file")
print("cm-ok")
PY6CM
  if command -v helm >/dev/null 2>&1; then
    helm template monitoring services/monitoring/prod --set domain=spencerslab.com --set clusterName=monitoring >"$WORK/umb-rf.yaml" 2>"$WORK/umb-rf.err" \
      || fail "c6: the umbrella render failed with the radiance-fleet file-out in place: $(head -1 "$WORK/umb-rf.err")"
    out=$(python3 "$WORK/check_rf_cm.py" "$WORK/umb-rf.yaml" "$RF_DASH_FILE" 2>&1) \
      || fail "c6: the rendered ConfigMap does not carry the file bytes: $out"
    ok "c6: dashboards/radiance-fleet.json parses as uid radiance-fleet with 18 datasource-templated panels and 8 {{model_name}} legendFormats, values.yaml carries no '{{' and no inline entry, the provider + dashboardsConfigMaps wiring mounts it into Inference, the rendered ConfigMap equals the file bytes; the panels-stripped and brace-planted copies each redden"
  else
    skip "c6 render leg: helm absent (export PATH=\$HOME/.local/bin:\$PATH) — the ConfigMap-vs-file compare not run, LOUD; the file+values arms above ran"
    ok "c6: dashboards/radiance-fleet.json parses as uid radiance-fleet with 18 datasource-templated panels and 8 {{model_name}} legendFormats, values.yaml carries no '{{' and no inline entry, the provider + dashboardsConfigMaps wiring mounts it into Inference (render leg skipped, see note)"
  fi
fi

printf 'PASS: cf-179 litellm + radiance-fleet dashboard checks (%d ok)\n' "$checks"
