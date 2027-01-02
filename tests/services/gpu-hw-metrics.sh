#!/usr/bin/env bash
# feat-gpu-hw-exporters C01 — gpu-only hwmon+DRM override contract
# (chunks/C01.md "Tests", plan AC1-AC5, DECISIONS D8/D10/D11).
#
# The contract: services/gpu/prod/values.yaml carries the double key
# k8s-monitoring.k8s-monitoring.* with hostMetrics.linuxHosts.metricsTuning
# (includeMetrics = the wrapper's list RESTATED IN FULL plus node_hwmon_.*
# and node_drm_.*, excludeMetrics restating node_scrape_.*) and
# telemetryServices.node-exporter.extraArgs (the vendored default restated
# plus --collector.drm). Helm REPLACES lists, so a bare override silently
# drops the upstream fs-types-exclude and the broad stems — the restated
# lists make gpu's allowlist a PIN (D8), and T2 is the drift guard that
# keeps that pin loud: it reads the wrapper's includeMetrics and the
# telemetry-services extraArgs default LIVE (file + vendored tgz) and
# demands the gpu override equal wrapper-list ∪ {node_hwmon_.*, node_drm_.*}
# and default-args ∪ {--collector.drm}.
#
# Designed-RED at test-write: the override does not exist yet. Regression
# guards (wrapper byte-clean, proxy exporter-free, OVERRIDE count, no-rapl)
# hold green across the whole ticket and redden on scope creep.
#
# Prerequisites (FRICTION): helm lives in ~/.local/bin (exported below);
# charts/k8s-monitoring needs its gitignored dep .tgz — built on demand,
# which is a no-op when already present (no network on the happy path).
#
# Run from the repo root:
#   bash tests/services/gpu-hw-metrics.sh          # T1..T4
#   bash tests/services/gpu-hw-metrics.sh T2 T3    # subset
# Env: GPU_HW_BASE=<ref>  diff base for scope bars (default merge-base main HEAD)
set -euo pipefail

export PATH="$HOME/.local/bin:$PATH"
cd "$(git rev-parse --show-toplevel)"

GPU_VALS="services/gpu/prod/values.yaml"
WRAPPER="charts/k8s-monitoring/values.yaml"
TMPD=$(mktemp -d "${TMPDIR:-/tmp}/gwh-XXXXXX")
trap 'rm -rf "$TMPD"' EXIT

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
skip() { printf 'skip: %s\n' "$1" >&2; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for t in 1 2 3 4; do WANT["t$t"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-4]$ ]] || fail "unknown check id '$a' (expected T1..T4)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

command -v helm >/dev/null 2>&1 \
  || fail "helm not on PATH (it lives in ~/.local/bin — FRICTION: without it helm-guarded tests mass-skip)"

# The transport/projection arms need the vendored k8s-monitoring dep .tgz
# (gitignored); built on demand, a no-op when present (no network needed).
if { want t1 || want t2; } && ! ls charts/k8s-monitoring/charts/k8s-monitoring-*.tgz >/dev/null 2>&1; then
  helm dependency build charts/k8s-monitoring >/dev/null 2>&1 \
    || fail "helm dependency build charts/k8s-monitoring failed and the dep .tgz is absent (plan Commands prerequisite)"
fi
# The T1 transport arm renders charts/base's child-appset template; its
# argo-cd/cert-manager deps are likewise gitignored and built on demand.
if want t1 && ! ls charts/base/charts/argo-cd-*.tgz >/dev/null 2>&1; then
  helm dependency build charts/base >/dev/null 2>&1 \
    || fail "helm dependency build charts/base failed and the argo-cd dep .tgz is absent (T1 transport-arm prerequisite)"
fi

# ---------------------------------------------------------------------------
# T1: transport — the base render carries the override into the
#     gpu-charts-appset k8s-monitoring slice (plan Commands transport leg,
#     C01 AC2; the base render is the durable transport witness in BOTH
#     AD-530 groups — gpu joined the canonical trio at C07/H13, the eight
#     AD-542 copies still carry their inline blob, and the C01 parity legs
#     proved the blob never added to the slice — and the pre-existing
#     scrapeInterval sibling must survive the additions).
# ---------------------------------------------------------------------------
if want t1; then
  [ -f "$GPU_VALS" ] || fail "T1: $GPU_VALS missing"
  if ! helm template gpu charts/base -f "$GPU_VALS" \
        --set domain=spencerslab.com --set clusterName=gpu --set serviceName=gpu \
        --show-only templates/appset-charts.yaml \
        > "$TMPD/transport.yaml" 2>"$TMPD/transport.err"; then
    fail "T1: helm template charts/base -f $GPU_VALS --show-only templates/appset-charts.yaml exited non-zero: $(tail -2 "$TMPD/transport.err" | tr '\n' ' ')"
  fi
  rc=0
  python3 - "$GPU_VALS" "$TMPD/transport.yaml" <<'PY' || rc=$?
import json, sys, yaml
yaml.SafeLoader.add_constructor("tag:yaml.org,2002:value", lambda l, n: "=")

def resolve(values_obj, label):
    """Return error list for the appset values object. One code path for the
    fixtures and the real render (a resolver proven only on one input is
    allowed to be latently dead — the three-state law)."""
    errs = []
    outer = values_obj.get("k8s-monitoring")
    if not isinstance(outer, dict) or "k8s-monitoring" not in outer:
        return [f"{label}: the k8s-monitoring.k8s-monitoring double key is absent "
                "(the outer key is the app subtree, the inner the wrapper dep alias — a misspelling here "
                "silently drops the whole override at the ApplicationSet fold)"]
    inner = outer["k8s-monitoring"]
    tuning = ((inner.get("hostMetrics") or {}).get("linuxHosts") or {}).get("metricsTuning") or {}
    inc = tuning.get("includeMetrics") or []
    if "node_hwmon_.*" not in inc:
        errs.append(f"{label}: includeMetrics lacks node_hwmon_.* (got {inc})")
    if "node_drm_.*" not in inc:
        errs.append(f"{label}: includeMetrics lacks node_drm_.* (got {inc})")
    extra = ((inner.get("telemetryServices") or {}).get("node-exporter") or {}).get("extraArgs") or []
    if "--collector.drm" not in extra:
        errs.append(f"{label}: telemetryServices.node-exporter.extraArgs lacks --collector.drm (got {extra})")
    if (inner.get("global") or {}).get("scrapeInterval") != "15s":
        errs.append(f"{label}: global.scrapeInterval is no longer 15s — the pre-existing sibling key must survive the additions")
    return errs

# Three-state self-probe on the machinery itself (teeth): conforming green,
# missing-stem red, misspelled double key red.
good = {"k8s-monitoring": {"k8s-monitoring": {
    "global": {"scrapeInterval": "15s"},
    "hostMetrics": {"linuxHosts": {"metricsTuning": {"includeMetrics": ["node_cpu_seconds_total", "node_hwmon_.*", "node_drm_.*"]}}},
    "telemetryServices": {"node-exporter": {"extraArgs": ["--collector.drm"]}}}}}
if resolve(good, "fixture-good"):
    sys.exit("T1 machinery broken: the CONFORMING fixture failed its own resolver (always-red)")
if not resolve({"k8s-monitoring": {"k8s-monitoring": dict(good["k8s-monitoring"]["k8s-monitoring"],
                 hostMetrics={"linuxHosts": {"metricsTuning": {"includeMetrics": ["node_cpu_seconds_total", "node_hwmon_.*"]}}})}},
               "fixture-nodrm"):
    sys.exit("T1 machinery broken: a fixture missing node_drm_.* passed the resolver (teeth dead)")
if not resolve({"k8sMonitoring": {"k8s-monitoring": good["k8s-monitoring"]["k8s-monitoring"]}}, "fixture-misspell"):
    sys.exit("T1 machinery broken: a misspelled outer key passed the double-key resolver — a typo would silently ship NO override")

docs = [d for d in yaml.safe_load_all(open(sys.argv[2])) if d]
appset = next((d for d in docs if d.get("kind") == "ApplicationSet"), None)
if appset is None:
    sys.exit("T1: no ApplicationSet in the base render — the transport evidence is gone")
els = appset["spec"]["generators"][0]["matrix"]["generators"][1]["list"]["elements"]
by = {(e or {}).get("appName"): (e or {}).get("values") for e in els if isinstance(e, dict)}
vals = by.get("k8s-monitoring")
if not isinstance(vals, dict) or not vals:
    sys.exit("T1: the gpu-charts-appset has no k8s-monitoring element with a values slice — "
             "the transport leg is gone (AD-530 C01: the slice rides the base render of the "
             "service values, the inline umbrella blob is retired)")
# appset-charts unwraps the app subtree (merge $extraValues (index $.Values
# $appName)), so the wrapper alias sits at the slice top; the wrap restores
# the double-key coordinate the contract names (app subtree x chart alias).
errs = resolve({"k8s-monitoring": vals}, "rendered gpu-charts-appset k8s-monitoring slice")
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T1: the transport contract is violated (C01 AC2 / plan Commands transport leg — diagnostics above)"
  ok "T1: the base render's gpu-charts-appset k8s-monitoring slice carries the k8s-monitoring.k8s-monitoring double key with node_hwmon_.*/node_drm_.* and --collector.drm, scrapeInterval intact (valueFiles transport post AD-530 C01; resolver proven live: conforming-green, dropped-stem-red, misspelled-key-red)"
fi

# ---------------------------------------------------------------------------
# T2: projection — the render the cluster actually gets (cf-143 D26):
#  (a) node-exporter DS args carry --collector.drm AND the upstream
#      fs-types-exclude (list-replacement regression shield),
#  (b) the alloy-metrics node_exporter keep regex carries the two new stems
#      AND every wrapper includeMetrics entry read LIVE (the D8 pin drift
#      guard), values level: gpu include == wrapper ∪ {two stems},
#      extraArgs == vendored default ∪ {--collector.drm} (AC5 purely additive).
# ---------------------------------------------------------------------------
if want t2; then
  helm lint charts/k8s-monitoring >/dev/null 2>&1 \
    || fail "T2: helm lint charts/k8s-monitoring failed (C01 AC2 — the wrapper must lint before the projection means anything)"
  python3 - "$GPU_VALS" "$TMPD/inner.yaml" <<'PY'
import sys, yaml
doc = yaml.safe_load(open(sys.argv[1]))
try:
    # The app-subtree level (what the appset folds into the Application
    # valuesObject): the wrapper chart's own values root keys are
    # domain/bitwardenIds/k8s-monitoring, so the alias key must stay IN the
    # extracted file. At the inner depth the override is inert for everything
    # but global (Helm merges global at any depth).
    inner = doc["k8s-monitoring"]
except (KeyError, TypeError):
    sys.exit("T2: services/gpu/prod/values.yaml carries no k8s-monitoring app subtree — nothing to project")
yaml.safe_dump(inner, open(sys.argv[2], "w"))
PY
  if ! helm template gpu-k8s-monitoring charts/k8s-monitoring -f "$TMPD/inner.yaml" \
        > "$TMPD/projection.yaml" 2>"$TMPD/projection.err"; then
    fail "T2: projection render (charts/k8s-monitoring with the extracted inner subtree) exited non-zero: $(tail -2 "$TMPD/projection.err" | tr '\n' ' ')"
  fi
  rc=0
  python3 - "$TMPD/projection.yaml" "$WRAPPER" "$GPU_VALS" <<'PY' || rc=$?
import glob, re, subprocess, sys, yaml
yaml.SafeLoader.add_constructor("tag:yaml.org,2002:value", lambda l, n: "=")

TS_MEMBER = "k8s-monitoring/charts/telemetry-services/values.yaml"

def check_ds_args(args, label):
    errs = []
    if not any(str(a).startswith("--collector.drm") for a in args):
        errs.append(f"{label}: node-exporter DS args lack --collector.drm — the drm collector never turns on")
    if not any(str(a).startswith("--collector.filesystem.fs-types-exclude=") for a in args):
        errs.append(f"{label}: node-exporter DS args lost --collector.filesystem.fs-types-exclude= — the classic Helm list-REPLACEMENT casualty (fact 3): a bare extraArgs override drops the upstream default")
    return errs

def alloy_block(cfg, header):
    i = cfg.find(header)
    if i < 0:
        return None
    depth = 0
    for j in range(i, len(cfg)):
        if cfg[j] == "{": depth += 1
        elif cfg[j] == "}":
            depth -= 1
            if depth == 0: return cfg[i:j+1]
    return None

def check_keep(cfg, wrapper_include, label):
    errs = []
    block = alloy_block(cfg, 'prometheus.relabel "node_exporter" {')
    if block is None:
        return [f"{label}: no prometheus.relabel \"node_exporter\" block in the rendered alloy-metrics config"]
    keeps = re.findall(r'regex\s*=\s*"([^"]*)"\s*\n\s*action\s*=\s*"keep"', block)
    if not keeps:
        return [f"{label}: the node_exporter relabel block carries no keep rule — the allowlist gate vanished"]
    tokens = set(keeps[0].split("|"))
    for stem in ("node_hwmon_.*", "node_drm_.*"):
        if stem not in tokens:
            errs.append(f"{label}: keep regex lacks {stem} (the override is present but the family never reaches the TSDB)")
    for entry in wrapper_include:
        if entry not in tokens:
            errs.append(f"{label}: keep regex DROPPED wrapper entry {entry!r} — the restated gpu list drifted behind charts/k8s-monitoring/values.yaml (the D8 pin is silent; this line is its voice)")
    return errs

def check_values(gpu_inc, gpu_exc, gpu_extra, wrapper_inc, wrapper_exc, ts_args, allow_list_flag):
    errs = []
    if allow_list_flag is not True:
        errs.append(f"values: metricsTuning.useIntegrationAllowList is {allow_list_flag!r}, want true (without it include/exclude never apply)")
    want_inc = set(wrapper_inc) | {"node_hwmon_.*", "node_drm_.*"}
    if set(gpu_inc) != want_inc:
        missing = sorted(want_inc - set(gpu_inc)); extra = sorted(set(gpu_inc) - want_inc)
        errs.append(f"values: gpu includeMetrics != wrapper list + exactly the two new stems (missing {missing}, unexpected-extra {extra}) — AC5 says purely additive")
    if not set(wrapper_exc) <= set(gpu_exc):
        errs.append(f"values: gpu excludeMetrics {gpu_exc} no longer contains the wrapper excludes {wrapper_exc} (node_scrape_.* exclusion is a cardinality guard)")
    want_extra = set(ts_args) | {"--collector.drm"}
    if set(gpu_extra) != want_extra:
        missing = sorted(want_extra - set(gpu_extra)); extra = sorted(set(gpu_extra) - want_extra)
        errs.append(f"values: gpu extraArgs != vendored default + exactly --collector.drm (missing {missing}, unexpected-extra {extra}) — the restatement drifted")
    return errs

wrapper = yaml.safe_load(open(sys.argv[2]))
# The wrapper file nests everything under its dependency-alias root key.
tuning = wrapper["k8s-monitoring"]["hostMetrics"]["linuxHosts"]["metricsTuning"]
wrapper_inc = list(tuning["includeMetrics"])
wrapper_exc = list(tuning.get("excludeMetrics") or [])

# The EXTRA_ARGS default lives in the vendored telemetry-services subchart
# (the wrapper sets none): read it from the dep .tgz so a vendored-chart bump
# moves the pin the same wave the default moves.
tgz = sorted(glob.glob("charts/k8s-monitoring/charts/k8s-monitoring-*.tgz"))[-1]
ts_raw = subprocess.run(["tar", "-xOf", tgz, TS_MEMBER], capture_output=True, text=True, check=True).stdout
ts_args = (yaml.safe_load(ts_raw)["node-exporter"] or {})["extraArgs"]

# --- three-state self-probe (fixtures ride the SAME three checkers) --------
join_tok = "|".join(wrapper_inc + ["node_hwmon_.*", "node_drm_.*"])
fixture_cfg = ('prometheus.relabel "node_exporter" {\n'
               '    rule {\n      source_labels = ["__name__"]\n'
               '      regex = "' + join_tok + '"\n      action = "keep"\n    }\n'
               '    rule {\n      source_labels = ["__name__"]\n      regex = "node_scrape_.*"\n      action = "drop"\n    }\n}\n')
fixture_args = list(ts_args) + ["--collector.drm"]
if check_ds_args(fixture_args, "f-good") or check_keep(fixture_cfg, wrapper_inc, "f-good") \
   or check_values(wrapper_inc + ["node_hwmon_.*", "node_drm_.*"], wrapper_exc, fixture_args,
                   wrapper_inc, wrapper_exc, ts_args, True):
    sys.exit("T2 machinery broken: the CONFORMING fixture failed a checker (always-red leg)")
if not check_ds_args(list(ts_args), "f-nodrm"):
    sys.exit("T2 machinery broken: args missing --collector.drm passed the DS checker (teeth dead)")
if not check_keep(fixture_cfg.replace("|node_hwmon_.*", ""), wrapper_inc, "f-nohwmon"):
    sys.exit("T2 machinery broken: a keep regex missing node_hwmon_.* passed the keep checker (teeth dead)")
stale = list(wrapper_inc) + ["node_hwmon_.*", "node_drm_.*"]
if not check_values(stale[:-1] + ["node_drm_.*"], wrapper_exc, ts_args + ["--collector.drm"],
                    wrapper_inc + ["node_new_future_stem"], wrapper_exc, ts_args, True):
    sys.exit("T2 machinery broken: a wrapper list the gpu override never restated passed the drift guard (the pin went silent)")

# --- real checks ------------------------------------------------------------
gpu = yaml.safe_load(open(sys.argv[3]))
gt = ((gpu["k8s-monitoring"]["k8s-monitoring"].get("hostMetrics") or {})
      .get("linuxHosts") or {}).get("metricsTuning") or {}
gextra = ((gpu["k8s-monitoring"]["k8s-monitoring"].get("telemetryServices") or {})
          .get("node-exporter") or {}).get("extraArgs") or []
docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
ds = next((d for d in docs if d.get("kind") == "DaemonSet" and "node-exporter" in (d.get("metadata") or {}).get("name", "")), None)
cm = next((d for d in docs if d.get("kind") == "ConfigMap" and "alloy-metrics" in (d.get("metadata") or {}).get("name", "")), None)
if ds is None:
    sys.exit("T2: no node-exporter DaemonSet in the projection render — the acceptance object is gone")
if cm is None or "config.alloy" not in cm.get("data", {}):
    sys.exit("T2: no alloy-metrics ConfigMap with config.alloy in the projection render")
errs = (check_ds_args(ds["spec"]["template"]["spec"]["containers"][0].get("args") or [], "projection DS")
        + check_keep(cm["data"]["config.alloy"], wrapper_inc, "projection keep regex")
        + check_values(gt.get("includeMetrics") or [], gt.get("excludeMetrics") or [], gextra,
                       wrapper_inc, wrapper_exc, ts_args, gt.get("useIntegrationAllowList")))
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T2: the projection contract is violated (C01 AC3/AC5, D8 drift guard — diagnostics above)"
  ok "T2: projection render green — DS args carry --collector.drm AND fs-types-exclude (list-replacement shield), the node_exporter keep regex carries both new stems plus every live wrapper includeMetrics entry, and the gpu override equals wrapper∪{stems} / vendored-args∪{--collector.drm} (fixtures green/red on the same checkers)"
fi

# ---------------------------------------------------------------------------
# T3: gpu-only scope (C01 AC4, D16 polarity) — the shared wrapper never
#     absorbed the change; charts/ stays untouched vs the branch base; the
#     metrics-only trio exception keeps the proxy files exporter-free.
# ---------------------------------------------------------------------------
if want t3; then
  [ -f "$WRAPPER" ] || fail "T3: $WRAPPER missing"
  hw_hits=$(grep -c 'node_hwmon\|node_drm' "$WRAPPER" || true)
  [ "${hw_hits:-0}" -eq 0 ] \
    || fail "T3: charts/k8s-monitoring/values.yaml carries $hw_hits node_hwmon/node_drm hit(s) — the per-cluster ask widened the SHARED wrapper (D16 polarity: every cluster's cardinality changes; REJECTED at planning)"
  BASE="${GPU_HW_BASE:-$(git merge-base main HEAD 2>/dev/null || true)}"
  [ -n "$BASE" ] || fail "T3: cannot resolve the diff base (git merge-base main HEAD) — set GPU_HW_BASE=<ref>"
  charts_changed=$(git diff --name-only "$BASE" -- charts/ | sed '/^$/d')
  [ -z "$charts_changed" ] \
    || fail "T3: charts/ files changed since $BASE — the gpu-only override must leave the whole charts/ tree byte-unchanged (incl. Chart.yaml/Chart.lock): $(printf '%s\n' "$charts_changed" | tr '\n' ' ')"
  proxy_hits=$(grep -rn "exporter" services/proxy-local/prod/values.yaml services/proxy-remote/prod/values.yaml || true)
  [ -z "$proxy_hits" ] \
    || fail "T3: a proxy values file gained an exporter entry — metrics-only exporters skip the proxy leg (EXPLORE §3, mailcow/mikrotik precedent): $proxy_hits"
  oc=$(grep -c "OVERRIDE_VIA_CUSTOM_VALUES" "$GPU_VALS" || true)
  [ "${oc:-0}" -eq 10 ] \
    || fail "T3: OVERRIDE_VIA_CUSTOM_VALUES count in services/gpu/prod/values.yaml is $oc, baseline 10 — this ticket adds no secrets (measured baseline, plan Commands)"
  ok "T3: gpu-only scope holds — wrapper free of the new stems, charts/ byte-clean vs $BASE, proxy files exporter-free, secrets count at the 10-line baseline (regression guards, must stay green)"
fi

# ---------------------------------------------------------------------------
# T4: honest-shape bar (D10 + the chip-name join law) — no in-VM RAPL
#     expectation anywhere in the override, and the comment block names the
#     node_hwmon_chip_names join so a dashboard author never keys on the
#     PCI-path chip label.
# ---------------------------------------------------------------------------
if want t4; then
  rc=0
  python3 - "$GPU_VALS" <<'PY' || rc=$?
import re, sys

text = open(sys.argv[1]).read()
lines = text.splitlines()

def region(lines):
    """The double-key block plus the comment block directly above it (the
    C01 additions' home; the block is the file's last top-level key)."""
    try:
        start = max(i for i, ln in enumerate(lines) if re.match(r"^k8s-monitoring:\s*$", ln))
    except ValueError:
        return None
    c = start - 1
    while c >= 0 and lines[c].lstrip().startswith("#"):
        c -= 1
    return "\n".join(lines[c + 1:])

def check(region_text, label):
    errs = []
    if region_text is None:
        return [f"{label}: no top-level k8s-monitoring: block in services/gpu/prod/values.yaml"]
    if "node_rapl" in region_text:
        errs.append(f"{label}: node_rapl appears in the gpu override — in-VM RAPL is dead-on-arrival (D10): no allowlist entry, no collector flag, node_scrape_collector_success{{collector=\"rapl\"}} 0 stays expected-by-design")
    if "--collector.rapl" in region_text:
        errs.append(f"{label}: --collector.rapl in the gpu override — the collector is default-ON and exports nothing in this VM (D10, C01 Notes-for-dev)")
    if "node_hwmon_chip_names" not in region_text:
        errs.append(f"{label}: the comment block never names node_hwmon_chip_names — the chip label is a PCI path, joins MUST go through the chip_names series (C01 task; a dashboard author keyed on chip breaks silently)")
    return errs

# Teeth: conforming green, rapl-planted red, join-missing red.
good = ("# hwmon+drm per cf ticket; join via node_hwmon_chip_names (chip is a PCI path).\n"
        "k8s-monitoring:\n  k8s-monitoring:\n    global:\n      scrapeInterval: 15s\n")
if check(good, "f-good"):
    sys.exit("T4 machinery broken: the conforming fixture failed its own checker")
if not check(good.replace("scrapeInterval: 15s", 'includeMetrics: ["node_rapl_.*"]'), "f-rapl"):
    sys.exit("T4 machinery broken: a planted node_rapl entry passed the D10 bar (teeth dead)")
if not check(good.replace("node_hwmon_chip_names", "the chip names thing"), "f-nojoin"):
    sys.exit("T4 machinery broken: a comment without the chip_names join passed (teeth dead)")

errs = check(region(lines), "real values region")
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T4: the honest-shape bar is violated (D10 / chip-join comment — diagnostics above)"
  ok "T4: no RAPL expectation anywhere in the gpu override (flag or allowlist), and the comment block names the node_hwmon_chip_names join (fixture-proven both ways)"
fi

printf 'PASS: gpu hwmon+DRM override contract checks (%d ok)\n' "$checks"
