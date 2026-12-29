#!/usr/bin/env bash
# C01 contract (2026-12-cf-202-feat-blackbox-exporter-external-monitoring) for
# charts/blackbox-exporter — a bjw-s app-template chart running the Prometheus
# blackbox exporter (image ghcr.io/prometheus/blackbox-exporter:v0.30.0) plus
# its Probe CRD (targets.ingress auto-discovery, clusterBase excluded via
# relabelingConfigs), its cluster-internal ingress (NOT published to
# external-dns). The pod DNS pin is NOT a hardcoded chart list: a dnsmasq
# sidecar in the chart (dnsPolicy None, dnsConfig nameservers 127.0.0.1)
# answers one wildcard — every *.spencerslab.com query goes to the
# proxy-remote edge IP, other queries forward to the cluster resolver —
# steering the exporter pod's resolution to the proxy-remote edge with no
# per-host objects and no hardcoded URL list (owner directive 2026-12-12;
# templating stays out of the generic appset, which stays byte-identical to
# origin/main) — t5 asserts the sidecar shape and t5b asserts the umbrella
# renders no DNS-steering objects.
# The service trio is wired into services/proxy-local/prod/values.yaml (leg 2
# charts: entry). No secrets: no bitwardenIds, no ExternalSecret, no
# custom-values entry — the OVERRIDE_VIA_CUSTOM_VALUES 1:1 rule holds by
# ABSENCE on both sides (AC5).
#
# Contract source: chunks/C01.md "## Tests" (t1-t10), written in the
# dev-forgejo-runner.sh shape — the chart is rendered from a COPY under
# /tmp/opencode after `helm dependency update` there (repo convention:
# charts/**/charts is gitignored, Chart.lock is committed), so the worktree
# is never written.
#
# The render uses the DEPLOY-TIME release name `proxy-local-blackbox-exporter`
# (the ApplicationSet names the Application <serviceName>-<appName>), so the
# app-template fullname logic renders the Service as `proxy-local-blackbox-
# exporter` — the chart name is contained in the release name. That is the
# name AC2 asserts and the name the Probe's prober.url must point at; a
# standalone `helm template blackbox-exporter` would render the Service as
# `blackbox-exporter` and prove nothing about the deployed shape.
#
# DESIGNED RED until C01 dev lands charts/blackbox-exporter + the trio entry:
# every leg asserts an acceptance criterion the implementation must satisfy.
#
# Run from the repo root (or anywhere in the worktree):
#   bash tests/services/proxy-local-blackbox-exporter.sh
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

CHART="charts/blackbox-exporter"
SERVICE_DIR="services/proxy-local/prod"
PROXY_VALUES="services/proxy-local/prod/values.yaml"
CUSTOM_VALUES="custom-values/proxy-local/prod-values.yaml"
RELEASE="proxy-local-blackbox-exporter"
IMAGE="ghcr.io/prometheus/blackbox-exporter:v0.30.0"

checks=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

ok() {
  checks=$((checks + 1))
  printf 'ok: %s\n' "$1"
}

skip() {
  printf 'skip: %s\n' "$1" >&2
}

# --- helm discovery (dev-forgejo-runner.sh convention) ----------------------
find_helm() {
  # Each branch prints exactly one path AND returns 0.
  local cand
  if [ -n "${HELM_BIN:-}" ] && [ -x "${HELM_BIN}" ]; then
    printf '%s' "$HELM_BIN"
    return 0
  fi
  if command -v helm >/dev/null 2>&1; then
    command -v helm
    return 0
  fi
  if [ -x /home/coder/.local/bin/helm ]; then
    printf '%s' "/home/coder/.local/bin/helm"
    return 0
  fi
  cand=$(find /tmp/opencode -maxdepth 4 -type f -name helm -perm -u+x 2>/dev/null | head -n 1 || true)
  if [ -n "$cand" ]; then
    printf '%s' "$cand"
    return 0
  fi
  return 1
}

download_helm() {
  local version=3.21.4 arch dir tar expected
  command -v curl >/dev/null 2>&1 || return 1
  command -v tar >/dev/null 2>&1 || return 1
  case "$(uname -m)" in
    x86_64) arch=amd64 ;;
    aarch64 | arm64) arch=arm64 ;;
    *) return 1 ;;
  esac
  dir=/tmp/opencode/blackbox-exporter-helm-download
  mkdir -p "$dir"
  tar="$dir/helm-v${version}-linux-${arch}.tar.gz"
  curl -fsSL --max-time 120 -o "$tar" \
    "https://get.helm.sh/helm-v${version}-linux-${arch}.tar.gz" >/dev/null 2>&1 || return 1
  curl -fsSL --max-time 30 -o "${tar}.sha256sum" "https://get.helm.sh/helm-v${version}-linux-${arch}.tar.gz.sha256sum" >/dev/null 2>&1 || return 1
  (cd "$dir" && sha256sum -c "$(basename "$tar").sha256sum" >/dev/null 2>&1) || return 1
  tar -xzf "$tar" -C "$dir" || return 1
  expected=$(find "$dir" -type f -name helm -perm -u+x | head -n 1 || true)
  [ -n "$expected" ] || return 1
  printf '%s' "$expected"
}

helm_bin=$(find_helm || true)
[ -n "$helm_bin" ] || helm_bin=$(download_helm || true)
# No hard fail here (dev-forgejo-runner.sh shape): with no helm the render legs
# skip and the values-only legs (t9/t10) still run; t1 reports the skip.

WORK=$(mktemp -d /tmp/opencode/blackbox-exporter.XXXXXX)

[ -d "$CHART" ] ||
  fail "t1: $CHART does not exist (the chart has not been created — nothing to dependency-update, lint, or render)"

# --- t1: dependency update (on a copy) + Chart.lock + lint (AC1, AC8) -------
skip_helm=0
chart_copy=""
if [ -z "$helm_bin" ]; then
  skip "t1: no helm binary (checked HELM_BIN, PATH, /home/coder/.local/bin, /tmp/opencode) and none could be downloaded; t1-t8 were not run — export PATH=\$HOME/.local/bin:\$PATH"
  skip_helm=1
else
  chart_copy="$WORK/chart-copy"
  cp -R "$CHART"/. "$chart_copy"/
  dep_log="$chart_copy/dependency-update.log"
  if ! (cd "$chart_copy" && "$helm_bin" dependency update .) >"$dep_log" 2>&1; then
    if grep -qiE 'dial tcp|no such host|connection refused|TLS handshake|network is unreachable|Failed to download|failed to fetch|could not download' "$dep_log"; then
      skip "t1: helm dependency update could not reach the registry for $CHART here; t1-t8 were not run (log kept at $dep_log)"
      skip_helm=1
      chart_copy=""
    else
      tail -n 30 "$dep_log" >&2
      fail "t1: helm dependency update failed for $CHART (log kept at $dep_log)"
    fi
  fi
fi

if [ "$skip_helm" -eq 0 ]; then
  ok "t1: helm dependency update succeeds for $CHART on a copy ($("$helm_bin" version --short 2>/dev/null || echo helm))"

  [ -f "$CHART/Chart.lock" ] ||
    fail "t1: $CHART/Chart.lock is not committed (helm dependency update must commit it — AC8)"
  grep -q 'app-template' "$CHART/Chart.lock" ||
    fail "t1: $CHART/Chart.lock does not record an app-template dependency (AC8)"
  ok "t1: Chart.lock is committed and records an app-template dependency (AC8)"

  lint_log="$WORK/lint.log"
  if (cd "$chart_copy" && "$helm_bin" lint .) >"$lint_log" 2>&1; then
    ok "t1: helm lint passes for $CHART (AC1)"
  else
    tail -n 30 "$lint_log" >&2
    fail "t1: helm lint failed for $CHART (AC1; log kept at $lint_log)"
  fi
fi

# --- render once at the deploy-time release name (t2-t8 assert on it) -------
render="$WORK/render.yaml"
if [ "$skip_helm" -eq 0 ]; then
  if ! "$helm_bin" template "$RELEASE" "$chart_copy" >"$render" 2>"$WORK/render.err"; then
    tail -n 30 "$WORK/render.err" >&2
    fail "t2: helm template of $CHART (release $RELEASE) failed (AC2; log kept at $WORK/render.err)"
  fi
  [ -s "$render" ] || fail "t2: helm template of $CHART rendered nothing (AC2)"
fi

# --- t2: workload image (AC2) ------------------------------------------------
if [ "$skip_helm" -eq 0 ]; then
  if python3 - "$render" "$IMAGE" <<'PY'
import sys, yaml

render, want_image = sys.argv[1:3]
docs = [d for d in yaml.safe_load_all(open(render)) if d]
workloads = [d for d in docs if d.get('kind') in ('Deployment', 'StatefulSet')]
if not workloads:
    print('no Deployment or StatefulSet in the render (AC2 wants the exporter workload)', file=sys.stderr)
    sys.exit(1)
hit = False
for w in workloads:
    pod = ((w.get('spec') or {}).get('template') or {}).get('spec') or {}
    images = [c.get('image') for c in (pod.get('containers') or [])]
    if want_image in images:
        hit = True
        break
if not hit:
    got = []
    for w in workloads:
        pod = ((w.get('spec') or {}).get('template') or {}).get('spec') or {}
        got += [c.get('image') for c in (pod.get('containers') or [])]
    print(f'no workload container carries {want_image}; images present: {got}', file=sys.stderr)
    sys.exit(1)
PY
  then
    ok "t2: render emits a workload whose container image is $IMAGE (AC2)"
  else
    fail "t2: the rendered workload image is not $IMAGE (AC2; diagnostics above)"
  fi
fi

# --- t3: no OVERRIDE_* sentinel in the rendered output (AC3) ----------------
if [ "$skip_helm" -eq 0 ]; then
  if grep -q 'OVERRIDE_' "$render"; then
    fail "t3: the rendered output carries an OVERRIDE_* sentinel (AC3: no secrets ⇒ no sentinel; grep hit: $(grep -m1 -n 'OVERRIDE_' "$render"))"
  fi
  ok "t3: no OVERRIDE_* sentinel in the rendered output (AC3)"
fi

# --- t4: Service name + port (AC2) ------------------------------------------
if [ "$skip_helm" -eq 0 ]; then
  if python3 - "$render" <<'PY'
import sys, yaml

render = sys.argv[1]
docs = [d for d in yaml.safe_load_all(open(render)) if d]
svcs = [d for d in docs if d.get('kind') == 'Service']
target = [s for s in svcs if ((s.get('metadata') or {}).get('name')) == 'proxy-local-blackbox-exporter']
if not target:
    names = [((s.get('metadata') or {}).get('name')) for s in svcs]
    print(f'no Service named proxy-local-blackbox-exporter; Services rendered: {names}', file=sys.stderr)
    sys.exit(1)
ports = ((target[0].get('spec') or {}).get('ports')) or []
nums = [p.get('port') for p in ports]
if 9115 not in nums:
    print(f'Service proxy-local-blackbox-exporter ports are {nums}, expected one on 9115', file=sys.stderr)
    sys.exit(1)
PY
  then
    ok "t4: rendered Service is named proxy-local-blackbox-exporter with port 9115 (AC2)"
  else
    fail "t4: the Service name/port assertion failed (AC2; diagnostics above)"
  fi
fi

# --- t5: the pin is derived, not hardcoded (owner directive 2026-12-12) -----
# t5a: the chart carries NO hostname list — no concrete *.spencerslab.com
# strings in values.yaml or templates, no hostAliases, and no startup
# ordering (owner Q3 dropped dependsOn; the 1m probe retry covers the
# transient first-probe miss). The steering is the dnsmasq sidecar's single
# wildcard, asserted in the rendered pod spec below.
if [ "$skip_helm" -eq 0 ]; then
  # Concrete-hostname shape ([a-z0-9-]+.spencerslab.com) — matches a real
  # host entry, not the wildcard scope text (*.spencerslab.com) in comments.
  if grep -rqE '[a-z0-9-]+\.spencerslab\.com' "$CHART/values.yaml" "$CHART/templates"; then
    fail "t5: $CHART hardcodes a *.spencerslab.com hostname (owner directive 2026-12-12: no hardcoded URLs — the pin is the dnsmasq wildcard)"
  fi
  if grep -q 'dependsOn' "$CHART/values.yaml"; then
    fail "t5: $CHART/values.yaml carries dependsOn — startup ordering was dropped by owner Q3; steady-state correctness rests on the 1m probe retry"
  fi
  if python3 - "$render" <<'PY'
import sys, yaml

render = sys.argv[1]
docs = [d for d in yaml.safe_load_all(open(render)) if d]
workloads = [d for d in docs if d.get('kind') in ('Deployment', 'StatefulSet')]
if not workloads:
    print('no workload in the render', file=sys.stderr)
    sys.exit(1)
for w in workloads:
    pod = ((w.get('spec') or {}).get('template') or {}).get('spec') or {}
    if pod.get('dnsPolicy') != 'None':
        print(f"workload {(w.get('metadata') or {}).get('name')} dnsPolicy is {pod.get('dnsPolicy')!r}, expected None (the sidecar must own resolution)", file=sys.stderr)
        sys.exit(1)
    dc = pod.get('dnsConfig') or {}
    if dc.get('nameservers') != ['127.0.0.1']:
        print(f"dnsConfig.nameservers is {dc.get('nameservers')!r}, expected ['127.0.0.1']", file=sys.stderr)
        sys.exit(1)
    if 'default.svc.cluster.local' not in (dc.get('searches') or []):
        print(f"dnsConfig.searches is {dc.get('searches')!r}, expected the cluster search path", file=sys.stderr)
        sys.exit(1)
    opts = {o.get('name'): o.get('value') for o in (dc.get('options') or [])}
    if str(opts.get('ndots')) != '5':
        print(f"dnsConfig options ndots is {opts.get('ndots')!r}, expected 5", file=sys.stderr)
        sys.exit(1)
    if pod.get('hostAliases'):
        print('workload carries hostAliases — the chart must not carry a host list (the pin rides the dnsmasq wildcard)', file=sys.stderr)
        sys.exit(1)
    dnsmasq = next((c for c in (pod.get('containers') or []) if c.get('name') == 'dnsmasq'), None)
    if dnsmasq is None:
        print('no dnsmasq container in the rendered pod', file=sys.stderr)
        sys.exit(1)
    if dnsmasq.get('image') != '4km3/dnsmasq:2.90-r3':
        print(f"dnsmasq image is {dnsmasq.get('image')!r}, expected 4km3/dnsmasq:2.90-r3 (pinned, image gate)", file=sys.stderr)
        sys.exit(1)
    if '--conf-file=/etc/dnsmasq.conf' not in (dnsmasq.get('args') or []):
        print(f"dnsmasq args are {dnsmasq.get('args')!r}, expected --conf-file=/etc/dnsmasq.conf (the image entrypoint adds only --keep-in-foreground)", file=sys.stderr)
        sys.exit(1)
    for probe_name in ('livenessProbe', 'readinessProbe'):
        probe = dnsmasq.get(probe_name) or {}
        if (probe.get('tcpSocket') or {}).get('port') != 53:
            print(f'dnsmasq {probe_name} is not a tcpSocket probe on port 53', file=sys.stderr)
            sys.exit(1)
cms = [d for d in docs if d.get('kind') == 'ConfigMap']
target = next((cm for cm in cms if 'dnsmasq.conf' in ((cm.get('data') or {}))), None)
if target is None:
    names = [((cm.get('metadata') or {}).get('name')) for cm in cms]
    print(f'no ConfigMap with a dnsmasq.conf key; ConfigMaps rendered: {names}', file=sys.stderr)
    sys.exit(1)
conf = (target.get('data') or {})['dnsmasq.conf']
lines = [ln.strip() for ln in conf.splitlines() if ln.strip() and not ln.strip().startswith('#')]
if 'no-resolv' not in lines:
    print('dnsmasq.conf carries no no-resolv line (the sidecar must not read its own resolv.conf)', file=sys.stderr)
    sys.exit(1)
if 'server=10.43.0.10' not in lines:
    print('dnsmasq.conf carries no server=10.43.0.10 upstream (live kube-dns ClusterIP, read read-only at C01 dev time)', file=sys.stderr)
    sys.exit(1)
address = [ln for ln in lines if ln.startswith('address=')]
if address != ['address=/spencerslab.com/5.78.101.168']:
    print(f"dnsmasq.conf address lines are {address!r}, expected exactly one wildcard address=/spencerslab.com/5.78.101.168", file=sys.stderr)
    sys.exit(1)
PY
  then
    ok "t5: rendered pod has dnsPolicy None + dnsConfig 127.0.0.1, a pinned dnsmasq sidecar with the single-wildcard ConfigMap, no hostAliases, no dependsOn, and no hardcoded host list"
  else
    fail "t5: the dnsmasq sidecar assertion failed (diagnostics above)"
  fi
fi

# t5b: the umbrella renders NO DNS-steering objects. The per-host
# dns-overrides template is deleted (its dotted Service
# metadata.name values are illegal — the API server validates them as a
# DNS-1123 label); the wildcard sidecar in the chart replaces it. The
# generic appset machinery stays untouched (byte-identical to origin/main
# — owner directive 2026-12-12). Assert: appset primacy, the template is
# gone, then render the service chart and assert zero Services and zero
# EndpointSlices named after a *.spencerslab.com hostname and zero
# *-manual-ipv4 EndpointSlices.
if [ "$skip_helm" -eq 0 ]; then
  # Appset primacy: the generic appset carries ZERO blackbox lines — byte-identical
  # to origin/main.
  if git rev-parse --verify --quiet origin/main >/dev/null; then
    if ! git diff --quiet origin/main -- "$SERVICE_DIR/templates/appset.yaml"; then
      fail "t5b: $SERVICE_DIR/templates/appset.yaml differs from origin/main — the generic appset must stay byte-identical (owner directive 2026-12-12)"
    fi
  else
    skip "t5b: origin/main not available locally — the appset byte-identity leg was not run (file-based token checks below still run)"
  fi
  if grep -qiE 'blackbox|hostAliases|subdomains' "$SERVICE_DIR/templates/appset.yaml"; then
    fail "t5b: $SERVICE_DIR/templates/appset.yaml carries blackbox-related lines — the steering belongs in the chart's dnsmasq sidecar, not the generic appset"
  fi
  if compgen -G "$SERVICE_DIR/templates/*dns-overrides.yaml" >/dev/null; then
    fail "t5b: a dns-overrides template still exists in $SERVICE_DIR/templates — the dotted-name template must be deleted (the dnsmasq wildcard replaces it)"
  fi
  svc_copy="$WORK/proxy-local-copy"
  cp -R "$SERVICE_DIR"/. "$svc_copy"/
  svc_dep_log="$svc_copy/dependency-update.log"
  if (cd "$svc_copy" && "$helm_bin" dependency update .) >"$svc_dep_log" 2>&1; then
    if ! "$helm_bin" template proxy-local "$svc_copy" --set domain=spencerslab.com --set clusterName=proxy-local >"$WORK/svc-render.yaml" 2>"$WORK/svc-render.err"; then
      tail -n 30 "$WORK/svc-render.err" >&2
      fail "t5b: helm template of $SERVICE_DIR failed (log kept at $WORK/svc-render.err)"
    fi
    if python3 - "$WORK/svc-render.yaml" <<'PY'
import sys, yaml

render_path = sys.argv[1]
domain = 'spencerslab.com'
docs = [d for d in yaml.safe_load_all(open(render_path)) if d]
dotted = [((d.get('metadata') or {}).get('name'))
          for d in docs
          if d.get('kind') in ('Service', 'EndpointSlice')
          and str((d.get('metadata') or {}).get('name', '')).endswith(f'.{domain}')]
if dotted:
    print(f'umbrella renders dotted-named Service/EndpointSlice objects (illegal metadata.name): {sorted(dotted)}', file=sys.stderr)
    sys.exit(1)
manual = [((d.get('metadata') or {}).get('name'))
          for d in docs
          if d.get('kind') == 'EndpointSlice'
          and str((d.get('metadata') or {}).get('name', '')).endswith('-manual-ipv4')]
if manual:
    print(f'umbrella renders *-manual-ipv4 EndpointSlices: {sorted(manual)}', file=sys.stderr)
    sys.exit(1)
PY
    then
      ok "t5b: umbrella renders zero dotted-named Services/EndpointSlices and zero *-manual-ipv4 EndpointSlices, the steering template is deleted, and appset.yaml stays byte-identical to origin/main"
    else
      fail "t5b: the no-dotted-objects assertion failed (diagnostics above)"
    fi
  else
    if grep -qiE 'dial tcp|no such host|connection refused|TLS handshake|network is unreachable|Failed to download|failed to fetch|could not download' "$svc_dep_log"; then
      skip "t5b: helm dependency update of $SERVICE_DIR could not reach the registry here; the derivation leg was not run (log kept at $svc_dep_log)"
    else
      tail -n 30 "$svc_dep_log" >&2
      fail "t5b: helm dependency update failed for $SERVICE_DIR (log kept at $svc_dep_log)"
    fi
  fi
fi
# --- t6: ConfigMap blackbox.yml http_2xx module (AC2) -----------------------
if [ "$skip_helm" -eq 0 ]; then
  if python3 - "$render" <<'PY'
import sys, yaml

render = sys.argv[1]
docs = [d for d in yaml.safe_load_all(open(render)) if d]
cms = [d for d in docs if d.get('kind') == 'ConfigMap']
target = next((cm for cm in cms if 'blackbox.yml' in ((cm.get('data') or {}))), None)
if target is None:
    names = [((cm.get('metadata') or {}).get('name')) for cm in cms]
    print(f'no ConfigMap with a blackbox.yml key; ConfigMaps rendered: {names}', file=sys.stderr)
    sys.exit(1)
cfg = yaml.safe_load((target.get('data') or {})['blackbox.yml'])
mod = ((cfg or {}).get('modules') or {}).get('http_2xx')
if mod is None:
    mods = list(((cfg or {}).get('modules') or {}).keys())
    print(f'blackbox.yml has no http_2xx module; modules present: {mods}', file=sys.stderr)
    sys.exit(1)
if mod.get('prober') != 'http':
    print(f'http_2xx prober is {mod.get("prober")!r}, expected http', file=sys.stderr)
    sys.exit(1)
pip = (mod.get('http') or {}).get('preferred_ip_protocol')
if str(pip) != 'ip4':
    print(f'http_2xx preferred_ip_protocol is {pip!r}, expected ip4 (the upstream ip6 default would mis-probe an IPv4-only edge)', file=sys.stderr)
    sys.exit(1)
PY
  then
    ok "t6: rendered ConfigMap carries blackbox.yml with http_2xx (prober: http, preferred_ip_protocol: ip4) (AC2)"
  else
    fail "t6: the blackbox.yml module assertion failed (AC2; diagnostics above)"
  fi
fi

# --- t7: Probe CRD shape (AC2) ----------------------------------------------
if [ "$skip_helm" -eq 0 ]; then
  if python3 - "$render" <<'PY'
import sys, yaml

render = sys.argv[1]
docs = [d for d in yaml.safe_load_all(open(render)) if d]
probes = [d for d in docs if d.get('kind') == 'Probe']
if not probes:
    print('no kind: Probe in the render (AC2 wants the Probe CRD scrape object)', file=sys.stderr)
    sys.exit(1)
probe = probes[0]
if (probe.get('apiVersion') or '') != 'monitoring.coreos.com/v1':
    print(f'Probe apiVersion is {probe.get("apiVersion")!r}, expected monitoring.coreos.com/v1', file=sys.stderr)
    sys.exit(1)
spec = (probe.get('spec') or {})
prober = spec.get('prober') or {}
if prober.get('url') != 'proxy-local-blackbox-exporter:9115':
    print(f'Probe prober.url is {prober.get("url")!r}, expected proxy-local-blackbox-exporter:9115', file=sys.stderr)
    sys.exit(1)
if spec.get('module') != 'http_2xx':
    print(f'Probe module is {spec.get("module")!r}, expected http_2xx', file=sys.stderr)
    sys.exit(1)
ingress = ((spec.get('targets') or {}).get('ingress'))
if ingress is None:
    print('Probe has no spec.targets.ingress (OQ-3 auto-discovery; a staticConfig.static[] list is the rejected shape)', file=sys.stderr)
    sys.exit(1)
sel = ((ingress.get('selector') or {}).get('matchLabels')) or {}
if sel.get('external-dns') != 'enabled':
    print(f'Probe targets.ingress selector matchLabels external-dns is {sel.get("external-dns")!r}, expected enabled', file=sys.stderr)
    sys.exit(1)
rc = ingress.get('relabelingConfigs') or []
if not rc:
    print('Probe targets.ingress relabelingConfigs is empty (AC2 wants the clusterBase exclusion — the clusterBase Ingresses carry the same external-dns label, so a selector alone cannot drop them)', file=sys.stderr)
    sys.exit(1)
PY
  then
    ok "t7: rendered Probe has prober.url proxy-local-blackbox-exporter:9115, module http_2xx, targets.ingress selector external-dns:enabled + non-empty relabelingConfigs (AC2)"
  else
    fail "t7: the Probe assertion failed (AC2; diagnostics above)"
  fi
fi

# --- t8: cluster-internal ingress NOT published to external-dns (AC7) -------
if [ "$skip_helm" -eq 0 ]; then
  if python3 - "$render" <<'PY'
import sys, yaml

render = sys.argv[1]
docs = [d for d in yaml.safe_load_all(open(render)) if d]
ings = [d for d in docs if d.get('kind') == 'Ingress']
if not ings:
    print('no kind: Ingress in the render (AC7/OQ-4 wants the cluster-internal ingress)', file=sys.stderr)
    sys.exit(1)
for ing in ings:
    name = ((ing.get('metadata') or {}).get('name'))
    labels = ((ing.get('metadata') or {}).get('labels')) or {}
    annotations = ((ing.get('metadata') or {}).get('annotations')) or {}
    if 'external-dns' in labels:
        print(f'Ingress {name} carries an external-dns label ({labels.get("external-dns")!r}) — AC7: the exporter ingress must NOT be published to external-dns', file=sys.stderr)
        sys.exit(1)
    if 'external-dns.alpha.kubernetes.io/target' in annotations:
        print(f'Ingress {name} carries the external-dns.alpha.kubernetes.io/target annotation — AC7: /probe must stay non-public', file=sys.stderr)
        sys.exit(1)
PY
  then
    ok "t8: rendered Ingress carries NO external-dns label and NO external-dns.alpha.kubernetes.io/target annotation (AC7)"
  else
    fail "t8: the ingress publication assertion failed (AC7; diagnostics above)"
  fi
fi

# --- t9: proxy-local trio leg 2 — charts: entry (AC4) -----------------------
# services/proxy-local/prod/values.yaml carries YAML anchors that a plain
# safe_load rejects (duplicate anchor 'port'); the dev-forgejo-runner.sh t2
# anchor-strip pre-pass makes it parseable. The charts: block is anchor-free,
# so the strip cannot disturb the entry this leg asserts.
if python3 - "$PROXY_VALUES" <<'PY'
import re, sys, yaml

src = sys.argv[1]
lines = []
for line in open(src):
    line = re.sub(r':[ \t]+&[A-Za-z0-9_-]+', ':', line)
    line = re.sub(r':[ \t]+\*[A-Za-z0-9_-]+', ': ANCHOR_REF', line)
    lines.append(line)
try:
    d = yaml.safe_load(''.join(lines)) or {}
except yaml.YAMLError as ex:
    print(f'{src} does not parse as YAML even after anchor-strip: {ex}', file=sys.stderr)
    sys.exit(2)
if not isinstance(d, dict):
    print(f'{src} top level is not a mapping ({type(d).__name__})', file=sys.stderr)
    sys.exit(2)
charts = d.get('charts') or {}
entry = charts.get('blackbox-exporter')
if entry is None:
    print(f'no charts.blackbox-exporter entry in {src} (AC4 leg 2 not landed; charts keys: {list(charts)})', file=sys.stderr)
    sys.exit(1)
if not isinstance(entry, dict):
    print(f'charts.blackbox-exporter is not a mapping ({entry!r})', file=sys.stderr)
    sys.exit(1)
PY
then
  ok "t9: $PROXY_VALUES has a charts.blackbox-exporter entry (AC4)"
else
  rc=$?
  if [ "$rc" -eq 2 ]; then
    fail "t9: $PROXY_VALUES does not parse as YAML (AC4 precondition)"
  fi
  fail "t9: the charts.blackbox-exporter entry is missing or malformed (AC4; diagnostics above)"
fi

# --- t10: sentinel-1:1 absence — no secrets ⇒ no custom-values leg (AC5) ----
if grep -rn 'OVERRIDE_VIA_CUSTOM_VALUES' "$CHART"/ 2>/dev/null; then
  fail "t10: the chart carries an OVERRIDE_VIA_CUSTOM_VALUES sentinel (AC5: no secrets ⇒ no custom-values leg; the 1:1 rule holds by absence)"
fi
if python3 - "$CUSTOM_VALUES" <<'PY'
import sys, yaml

src = sys.argv[1]
try:
    cv = yaml.safe_load(open(src)) or {}
except yaml.YAMLError as ex:
    print(f'{src} does not parse as YAML: {ex}', file=sys.stderr)
    sys.exit(2)
if 'blackbox-exporter' in cv:
    print(f'{src} has a blackbox-exporter key (AC5: the chart has no secrets, so there is no custom-values twin to add)', file=sys.stderr)
    sys.exit(1)
PY
then
  ok "t10: no OVERRIDE_VIA_CUSTOM_VALUES in $CHART and no blackbox-exporter key in $CUSTOM_VALUES (AC5)"
else
  rc=$?
  if [ "$rc" -eq 2 ]; then
    fail "t10: $CUSTOM_VALUES does not parse as YAML (AC5 precondition)"
  fi
  fail "t10: the custom-values 1:1 absence check failed (AC5; diagnostics above)"
fi

# A successful run is the only moment the /tmp workspace can go — a failed
# run keeps it so every "log kept at" pointer still resolves.
rm -rf "$WORK"

printf 'PASS: proxy-local-blackbox-exporter checks (%d ok)\n' "$checks"