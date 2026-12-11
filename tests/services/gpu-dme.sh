#!/usr/bin/env bash
# feat-gpu-hw-exporters C04 — AMD device-metrics-exporter vendored manifests
# (chunks/C04.md "Tests", AC2-AC5, DECISIONS D14/D15).
#
# The contract: services/gpu/prod/templates/amd-metrics-exporter.yaml renders
# (through the gpu umbrella) exactly one each of DaemonSet / Service /
# ServiceMonitor named amd-metrics-exporter in namespace default: a
# privileged DS on docker.io/rocm/device-metrics-exporter:v1.5.4 (renovate
# docker annotation adjacent, kfd+amdgpu initContainer gate, /dev + /sys +
# pod-resources hostPaths), a ClusterIP Service with named port metrics:5000,
# and a LABEL-LESS ServiceMonitor riding the gpu cluster's labelSelectors {}
# operator-object path (job default/amd-metrics-exporter). The cf-145 R7
# monitoring-cluster labels (release: prom, prometheus:
# system-monitoring-prometheus) are banned, metricRelabelings are absent by
# contract (the unfiltered default set is the point), and nothing may claim
# bare amd.com/gpu (the C05 blast-radius law — radiance claims gpu-r9700 /
# gpu-w7900).
#
# Render/plumbing acceptance ONLY (D15): no arm here expects a gpu_* series.
# Baseline shield: the gpu umbrella carries ZERO ServiceMonitors today; this
# chunk makes it one, so T1 counts kinds AND names, never counts alone.
#
# Prerequisites (FRICTION): helm lives in ~/.local/bin (exported below); a
# fresh worktree needs `helm dependency build services/gpu/prod` (the chart
# ships no deps today — the build is a no-op kept for the trap class).
#
# Run from the repo root:
#   bash tests/services/gpu-dme.sh          # T1..T4
#   bash tests/services/gpu-dme.sh T2 T3    # subset
# Env: DME_CHUNK_COMMIT=<sha>  review-time same-turn scope guard (C04 AC5)
#      DME_BASE=<ref>          diff base for scope bars (default merge-base main HEAD)
set -euo pipefail

export PATH="$HOME/.local/bin:$PATH"
cd "$(git rev-parse --show-toplevel)"

TPL="services/gpu/prod/templates/amd-metrics-exporter.yaml"
GPU_VALS="services/gpu/prod/values.yaml"
TMPD=$(mktemp -d "${TMPDIR:-/tmp}/dme-XXXXXX")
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
  || fail "helm not on PATH (it lives in ~/.local/bin — FRICTION)"
helm dependency build services/gpu/prod >/dev/null 2>&1 || true

if ! helm lint services/gpu/prod > "$TMPD/lint.out" 2>&1 \
   || ! grep -q "0 chart(s) failed" "$TMPD/lint.out"; then
  fail "T-precondition: helm lint services/gpu/prod is not 0-failed (the llama-OVERRIDE_VIA_APPSET naming WARNING is the measured baseline): $(tail -3 "$TMPD/lint.out" | tr '\n' ' ')"
fi
if ! helm template gpu services/gpu/prod \
      --set domain=spencerslab.com --set clusterName=gpu --set serviceName=gpu \
      > "$TMPD/render.yaml" 2>"$TMPD/render.err"; then
  fail "T-precondition: the gpu umbrella render exited non-zero (C04 AC2): $(tail -2 "$TMPD/render.err" | tr '\n' ' ')"
fi

# ---------------------------------------------------------------------------
# T1: three objects render — exactly one each of DS/Service/ServiceMonitor
#     named amd-metrics-exporter, nothing else under that name (C04 AC2).
# ---------------------------------------------------------------------------
if want t1; then
  rc=0
  python3 - "$TMPD/render.yaml" <<'PY' || rc=$?
import sys, yaml
yaml.SafeLoader.add_constructor("tag:yaml.org,2002:value", lambda l, n: "=")

def check_objects(docs, label):
    errs = []
    named = [d for d in docs if (d.get("metadata") or {}).get("name") == "amd-metrics-exporter"]
    kinds = sorted(d.get("kind", "?") for d in named)
    if kinds != ["DaemonSet", "Service", "ServiceMonitor"]:
        errs.append(f"{label}: objects named amd-metrics-exporter are {kinds}, want exactly [DaemonSet, Service, ServiceMonitor] "
                    "(the gpu umbrella carried ZERO ServiceMonitors pre-C04 — counting kinds+names, never counts alone)")
    for d in named:
        ns = (d.get("metadata") or {}).get("namespace")
        if ns not in (None, "default"):
            errs.append(f"{label}: {d['kind']} renders in namespace {ns!r}, want default (the appset destination)")
    sm = next((d for d in named if d.get("kind") == "ServiceMonitor"), None)
    if sm is not None and not str(sm.get("apiVersion", "")).startswith("monitoring.coreos.com/"):
        errs.append(f"{label}: ServiceMonitor apiVersion {sm.get('apiVersion')!r} — the prometheus-operator CRD group is what the k8s-monitoring operator objects consume")
    return errs

# Teeth: conforming trio green; renamed monitor red; extra object red.
def synth(monitor_name="amd-metrics-exporter", extra=None):
    mk = lambda k, n: {"apiVersion": "monitoring.coreos.com/v1" if k == "ServiceMonitor" else "x",
                       "kind": k, "metadata": {"name": n, "namespace": "default"}}
    out = [mk("DaemonSet", "amd-metrics-exporter"), mk("Service", "amd-metrics-exporter"), mk("ServiceMonitor", monitor_name)]
    if extra:
        out.append(mk("ConfigMap", "amd-metrics-exporter"))
    return out
if check_objects(synth(), "f-conform"):
    sys.exit("T1 machinery broken: the CONFORMING fixture failed the checker (always-red)")
if not check_objects(synth(monitor_name="amd-metrics"), "f-renamed"):
    sys.exit("T1 machinery broken: a renamed ServiceMonitor passed the three-object bar (teeth dead)")
if not check_objects(synth(extra=True), "f-extra"):
    sys.exit("T1 machinery broken: a fourth amd-metrics-exporter object passed (teeth dead)")

docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
errs = check_objects(docs, "gpu umbrella render")
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T1: the three-object render contract is violated (C04 AC2 — diagnostics above)"
  ok "T1: exactly one DaemonSet, one Service and one ServiceMonitor named amd-metrics-exporter render in default on the gpu umbrella, and no other object carries the name (checker proven: conforming-green, renamed-red, extra-object-red)"
fi

# ---------------------------------------------------------------------------
# T2: scrape plumbing — selector/port/name coherence, label-less monitor,
#     R7 label ban (C04 AC3; EXPLORE §2 named-port + labelSelectors {} law).
# ---------------------------------------------------------------------------
if want t2; then
  rc=0
  python3 - "$TMPD/render.yaml" "$TPL" <<'PY' || rc=$?
import sys, yaml
yaml.SafeLoader.add_constructor("tag:yaml.org,2002:value", lambda l, n: "=")

R7_BANNED = ("release: prom", "prometheus: system-monitoring-prometheus")

def check_plumbing(ds, svc, sm, label):
    errs = []
    pod_labels = ((ds.get("spec") or {}).get("template") or {}).get("metadata", {}).get("labels") or {}
    sel = (svc.get("spec") or {}).get("selector") or {}
    if not sel or not set(sel.items()) <= set(pod_labels.items()):
        errs.append(f"{label}: Service selector {sel} is not a non-empty subset of the DS pod labels {pod_labels} — the Service would select no pods")
    ports = (svc.get("spec") or {}).get("ports") or []
    if len(ports) != 1:
        errs.append(f"{label}: Service has {len(ports)} ports, want the one named metrics port")
    else:
        p = ports[0]
        if p.get("name") != "metrics":
            errs.append(f"{label}: Service port name {p.get('name')!r}, want metrics (ServiceMonitor endpoints reference the NAMED port)")
        if p.get("port") != 5000:
            errs.append(f"{label}: Service port {p.get('port')!r}, want 5000")
    if (svc.get("spec") or {}).get("type", "ClusterIP") != "ClusterIP":
        errs.append(f"{label}: Service type {svc['spec'].get('type')!r} — an in-cluster scrape target needs no NodePort/LoadBalancer")
    cports = [c.get("ports") or [] for c in ds["spec"]["template"]["spec"]["containers"]]
    flat = [pp.get("containerPort") for lst in cports for pp in lst]
    if 5000 not in flat:
        errs.append(f"{label}: no containerPort 5000 on the DS (5000 must sit on both sides)")
    eps = (sm.get("spec") or {}).get("endpoints") or []
    if len(eps) != 1:
        errs.append(f"{label}: ServiceMonitor has {len(eps)} endpoints, want exactly one")
    else:
        if eps[0].get("port") != "metrics":
            errs.append(f"{label}: ServiceMonitor endpoints[0].port {eps[0].get('port')!r}, want the named port metrics")
        if eps[0].get("path") not in (None, "/metrics"):
            errs.append(f"{label}: ServiceMonitor endpoint path {eps[0].get('path')!r} — the exporter serves /metrics (omit or set it)")
    if (sm.get("metadata") or {}).get("labels"):
        errs.append(f"{label}: ServiceMonitor carries metadata labels {sm['metadata']['labels']} — gpu consumes labelSelectors {{}}, labels are noise here and the cf-145 R7 class to never copy")
    ml = (sm.get("spec") or {}).get("selector", {}).get("matchLabels") or {}
    svc_labels = (svc.get("metadata") or {}).get("labels") or {}
    if not ml or not set(ml.items()) <= set(svc_labels.items()):
        errs.append(f"{label}: ServiceMonitor selector.matchLabels {ml} does not select the Service labels {svc_labels}")
    return errs

# Teeth (three-state): conforming trio green; release:prom on the monitor red;
# port-skew red. Same code path the real render rides.
DS = {"kind": "DaemonSet", "metadata": {"name": "amd-metrics-exporter"},
      "spec": {"template": {"metadata": {"labels": {"app.kubernetes.io/name": "amd-metrics-exporter"}},
               "spec": {"containers": [{"name": "dme", "ports": [{"containerPort": 5000}]}]}}}}
SVC = {"kind": "Service", "metadata": {"name": "amd-metrics-exporter", "labels": {"app.kubernetes.io/name": "amd-metrics-exporter"}},
       "spec": {"selector": {"app.kubernetes.io/name": "amd-metrics-exporter"}, "type": "ClusterIP",
                "ports": [{"name": "metrics", "port": 5000, "targetPort": 5000}]}}
SM = {"apiVersion": "monitoring.coreos.com/v1", "kind": "ServiceMonitor", "metadata": {"name": "amd-metrics-exporter"},
      "spec": {"selector": {"matchLabels": {"app.kubernetes.io/name": "amd-metrics-exporter"}}, "endpoints": [{"port": "metrics"}]}}
import copy
if check_plumbing(DS, SVC, SM, "f-conform"):
    sys.exit("T2 machinery broken: the CONFORMING fixture failed the plumbing checker (always-red)")
labeled = copy.deepcopy(SM); labeled["metadata"]["labels"] = {"release": "prom"}
if not check_plumbing(DS, SVC, labeled, "f-r7"):
    sys.exit("T2 machinery broken: a monitor labelled release: prom passed — the cf-145 R7 do-not-copy ban is inert")
skew = copy.deepcopy(SVC); skew["spec"]["ports"][0]["port"] = 9100
if not check_plumbing(DS, skew, SM, "f-port"):
    sys.exit("T2 machinery broken: a Service/monitor port skew passed (teeth dead)")

docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
by_kind = {d.get("kind"): d for d in docs if (d.get("metadata") or {}).get("name") == "amd-metrics-exporter"}
if set(by_kind) != {"DaemonSet", "Service", "ServiceMonitor"}:
    sys.exit(f"T2: cannot adjudicate plumbing — rendered kinds are {sorted(by_kind)} (T1 owns that diagnosis)")
errs = check_plumbing(by_kind["DaemonSet"], by_kind["Service"], by_kind["ServiceMonitor"], "render")
import os
tpl_path = sys.argv[2]
tpl_text = open(tpl_path).read() if os.path.exists(tpl_path) else ""
if tpl_text == "":
    errs.append(f"template: {tpl_path} does not exist yet — the C04 manifests are not implemented")
render_text = open(sys.argv[1]).read()
for banned in R7_BANNED:
    if banned in render_text:
        errs.append(f"render: the R7-banned label string {banned!r} appears in the gpu umbrella render")
    if banned in tpl_text:
        errs.append(f"template: the R7-banned label string {banned!r} appears in {tpl_path}")
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T2: scrape-plumbing contract violated (C04 AC3 — diagnostics above)"
  ok "T2: Service selector ⊆ DS labels, named metrics port and 5000 coherent on both sides, ClusterIP kept, monitor label-less with a matchLabels that selects the Service, and neither R7-banned label appears in template or render (fixtures green/red on the same path)"
fi

# ---------------------------------------------------------------------------
# T3: pin, privileged shape, mounts, initContainer gate (C04 AC4).
# ---------------------------------------------------------------------------
if want t3; then
  [ -f "$TPL" ] || fail "T3: $TPL missing — the vendored C04 manifests are not implemented (designed-RED until dev lands the file)"
  rc=0
  python3 - "$TPL" "$TMPD/render.yaml" <<'PY' || rc=$?
import re, sys, yaml
yaml.SafeLoader.add_constructor("tag:yaml.org,2002:value", lambda l, n: "=")
IMG = "docker.io/rocm/device-metrics-exporter:v1.5.4"
ANNO = "# renovate: datasource=docker depName=docker.io/rocm/device-metrics-exporter"

def check_pin(template_text, ds, label):
    errs = []
    img = ds["spec"]["template"]["spec"]["containers"][0].get("image")
    if img != IMG:
        errs.append(f"{label}: rendered image {img!r} != {IMG!r} (v1.5.4 is the pinned vendored version — owner re-pin 2026-12-08, the v1.5.6 tag was never published; a bump rides the renovate annotation, never a hand-edit)")
    tlines = template_text.splitlines()
    img_idx = [i for i, ln in enumerate(tlines) if re.search(r"^\s*image:\s*" + re.escape(IMG) + r"\s*$", ln)]
    if not img_idx:
        errs.append(f"{label}: the template carries no bare 'image: {IMG}' line to annotate")
    else:
        i = img_idx[0]
        window = "\n".join(tlines[max(0, i - 2):i])
        if ANNO not in window:
            errs.append(f"{label}: no renovate docker annotation ({ANNO!r}) within the two lines above the image line — renovate would strand the pin")
    sc = ds["spec"]["template"]["spec"]["containers"][0].get("securityContext") or {}
    if sc.get("privileged") is not True:
        errs.append(f"{label}: the exporter container is not privileged:true (upstream v1.5.4 requirement for /dev access)")
    spec = ds["spec"]["template"]["spec"]
    hostpaths = {v.get("hostPath", {}).get("path") for v in spec.get("volumes") or []}
    mounts = {m.get("mountPath") for c in spec.get("containers", []) + spec.get("initContainers", [])
              for m in c.get("volumeMounts") or []}
    for need in ("/dev", "/sys", "/var/lib/kubelet/pod-resources"):
        if need not in hostpaths and need not in mounts:
            errs.append(f"{label}: mandated mount {need} is absent (hostPath or mountPath) — no mount invented beyond upstream, but these three are upstream's")
    gates = " ".join(" ".join((c.get("command") or []) + (c.get("args") or [])) for c in spec.get("initContainers") or [])
    for gate in ("/sys/class/kfd", "/sys/module/amdgpu/drivers"):
        if gate not in gates:
            errs.append(f"{label}: no initContainer gate references {gate} — the upstream DS waits for both before starting")
    return errs

# Teeth: conforming fixture green; bumped tag red; missing gate red.
good_tpl = f"# why...\n{ANNO}\n        image: {IMG}\n"
good_ds = {"spec": {"template": {"spec": {
    "containers": [{"image": IMG, "securityContext": {"privileged": True},
                    "volumeMounts": [{"mountPath": "/dev", "name": "dev"}, {"mountPath": "/sys", "name": "sys"},
                                     {"mountPath": "/var/lib/kubelet/pod-resources", "name": "pr"}]}],
    "initContainers": [{"command": ["/bin/sh", "-c", "while [ ! -d /sys/class/kfd ] || [ ! -d /sys/module/amdgpu/drivers ]; do sleep 2; done"]}],
    "volumes": [{"name": "dev", "hostPath": {"path": "/dev"}}, {"name": "sys", "hostPath": {"path": "/sys"}},
                {"name": "pr", "hostPath": {"path": "/var/lib/kubelet/pod-resources"}}]}}}}
import copy
if check_pin(good_tpl, good_ds, "f-conform"):
    sys.exit("T3 machinery broken: the CONFORMING fixture failed the pin checker (always-red)")
# Derived from IMG, never a hardcoded old-tag literal: a future re-pin of the
# constant moves the teeth with it (a stale replace-target would no-op to a
# vacuous always-green bump-probe).
bumped_img = IMG.rsplit(":", 1)[0] + ":v9.9.9"
bumped = copy.deepcopy(good_ds); bumped["spec"]["template"]["spec"]["containers"][0]["image"] = bumped_img
if not check_pin(good_tpl.replace(IMG, bumped_img), bumped, "f-bump"):
    sys.exit("T3 machinery broken: a v9.9.9 tag passed the pin check — the tag guard is inert (teeth dead)")
nogate = copy.deepcopy(good_ds); nogate["spec"]["template"]["spec"]["initContainers"] = []
if not check_pin(good_tpl, nogate, "f-nogate"):
    sys.exit("T3 machinery broken: dropping the kfd/amdgpu initContainer gate passed (teeth dead)")

docs = [d for d in yaml.safe_load_all(open(sys.argv[2])) if d]
ds = next((d for d in docs if d.get("kind") == "DaemonSet" and (d.get("metadata") or {}).get("name") == "amd-metrics-exporter"), None)
if ds is None:
    sys.exit("T3: the amd-metrics-exporter DaemonSet is not in the render — nothing to adjudicate (see T1)")
errs = check_pin(open(sys.argv[1]).read(), ds, "real")
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  [ "$rc" -eq 0 ] || fail "T3: pin/privileged/mount/gate contract violated (C04 AC4 — diagnostics above)"
  ok "T3: image pinned exactly docker.io/rocm/device-metrics-exporter:v1.5.4 with the renovate docker annotation adjacent, privileged true, the three mandated hostPath mounts present, and the initContainer gates on /sys/class/kfd AND /sys/module/amdgpu/drivers (bump-tag and drop-gate fixtures redden the same path)"
fi

# ---------------------------------------------------------------------------
# T4: scope + coexistence (C04 AC5) — the plugin stays un-vendored and
#     byte-untouched, secrets baseline holds, the unfiltered metric path is
#     not quietly filtered, and NOTHING claims bare amd.com/gpu.
# ---------------------------------------------------------------------------
if want t4; then
  [ -f "$TPL" ] || fail "T4: $TPL missing (C04 not implemented — designed-RED)"
  dp=$(grep -rn "rocm/k8s-device-plugin" services/ | wc -l | tr -d ' ' || true)
  [ "$dp" -eq 0 ] \
    || fail "T4: services/ gained $dp rocm/k8s-device-plugin hit(s) — the device plugin stays un-vendored (D16; C05's repo-clean claim is re-verified live)"
  oc=$(grep -c "OVERRIDE_VIA_CUSTOM_VALUES" "$GPU_VALS" || true)
  [ "${oc:-0}" -eq 10 ] \
    || fail "T4: OVERRIDE_VIA_CUSTOM_VALUES count in $GPU_VALS is $oc, baseline 10 — no secrets ride the DME leg (metrics-only trio exception)"
  proxy=$(grep -rn "exporter" services/proxy-local/prod/values.yaml services/proxy-remote/prod/values.yaml || true)
  [ -z "$proxy" ] || fail "T4: a proxy values file carries an exporter entry — metrics-only exporters skip the proxy leg: $proxy"
  filt=$(grep -n "metricRelabelings\|tweak" "$TPL" || true)
  [ -z "$filt" ] \
    || fail "T4: the template carries a metric-filtering block — the operator-object path is UNFILTERED by contract (EXPLORE §2, C04 Tasks): $filt"
  bare=$(grep -nE '^[[:space:]]*amd\.com/gpu:[[:space:]]*["'\'']?[0-9]+' "$TPL" | grep -vE ':[0-9]+:[[:space:]]*#' || true)
  [ -z "$bare" ] \
    || fail "T4: the DME template claims bare amd.com/gpu — nothing claims the retired name (C05 blast-radius law; the orphan DS removal must break no pod): $bare"
  BASE="${DME_BASE:-$(git merge-base main HEAD 2>/dev/null || true)}"
  [ -n "$BASE" ] || fail "T4: cannot resolve the diff base — set DME_BASE=<ref>"
  charts_changed=$(git diff --name-only "$BASE" -- charts/ | sed '/^$/d')
  [ -z "$charts_changed" ] \
    || fail "T4: charts/ changed since $BASE — charts/amd-gpu byte-untouched is the coexistence contract (D14): $(printf '%s\n' "$charts_changed" | tr '\n' ' ')"
  if [ -n "${DME_CHUNK_COMMIT:-}" ]; then
    stat=$(git show --name-only --format= "$DME_CHUNK_COMMIT" 2>/dev/null | sed '/^$/d' || true)
    [ -n "$stat" ] || fail "T4: DME_CHUNK_COMMIT=$DME_CHUNK_COMMIT is not a commit"
    while IFS= read -r f; do
      case "$f" in
        "$TPL"|tests/services/gpu-dme.sh) ;;
        *) fail "T4: commit $DME_CHUNK_COMMIT touched $f — the C04 turn is the template plus its test file ONLY (services/gpu/prod/values.yaml is C01's file, byte-unchanged here)" ;;
      esac
    done <<< "$stat"
    printf '%s\n' "$stat" | grep -qxF "$TPL" || fail "T4: commit $DME_CHUNK_COMMIT does not even contain $TPL"
    ok "T4: scope+coexistence green, incl. the same-turn guard: commit $DME_CHUNK_COMMIT carries only $TPL (+ this suite)"
  else
    skip "T4: same-turn COMMIT guard not run — review sets DME_CHUNK_COMMIT=<sha> and re-runs T4 (C04 AC5 git-diff leg)"
    ok "T4: scope+coexistence green — plugin un-vendored (live grep), secrets at the 10 baseline, proxy files exporter-free, no metricRelabelings/tweak in the template, no bare amd.com/gpu claim, charts/ byte-clean vs $BASE"
  fi
fi

printf 'PASS: amd-metrics-exporter manifest contract checks (%d ok)\n' "$checks"
