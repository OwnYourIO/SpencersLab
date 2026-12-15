#!/usr/bin/env bash
# C01 contract (2026-12-cf-202-feat-blackbox-exporter-external-monitoring) for
# charts/blackbox-exporter — a bjw-s app-template chart running the Prometheus
# blackbox exporter (image ghcr.io/prometheus/blackbox-exporter:v0.30.0) plus
# its Probe CRD (targets.ingress auto-discovery, clusterBase excluded via
# relabelingConfigs), its cluster-internal ingress (NOT published to
# external-dns). The pod DNS pin is NOT a hardcoded chart list: a dedicated
# blackbox-owned template (services/proxy-local/prod/templates/blackbox-
# dns-overrides.yaml) renders per-host DNS-steering objects (headless Service
# + EndpointSlice pairs) from proxy.subdomains — the generic ingress process's
# endpoint source — steering the exporter pod's resolution to the proxy-remote
# edge (owner directive 2026-12-12: no hardcoded URLs anywhere; templating
# stays out of the generic appset, which stays byte-identical to origin/main)
# — t5 asserts both halves.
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
EDGE_IP="5.78.101.168"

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
# t5a: the chart carries NO hostname list — no *.spencerslab.com strings in
# values.yaml or templates, and the standalone render carries no hostAliases
# (the pin rides the DNS-steering objects, asserted by t5b).
if [ "$skip_helm" -eq 0 ]; then
  # Concrete-hostname shape ([a-z0-9-]+.spencerslab.com) — matches a real
  # host entry, not the wildcard scope text (*.spencerslab.com) in comments.
  if grep -rqE '[a-z0-9-]+\.spencerslab\.com' "$CHART/values.yaml" "$CHART/templates"; then
    fail "t5: $CHART hardcodes a *.spencerslab.com hostname (owner directive 2026-12-12: no hardcoded URLs — the pin is derived from proxy.subdomains by $SERVICE_DIR/templates/appset.yaml)"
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
    if pod.get('hostAliases'):
        print(f'workload {(w.get("metadata") or {}).get("name")} carries hostAliases in the standalone render — the chart must not carry a host list (the pin rides the DNS-steering objects; t5b asserts them)', file=sys.stderr)
        sys.exit(1)
PY
  then
    ok "t5: the chart carries no hardcoded host list — no *.spencerslab.com in values/templates and no hostAliases in the standalone render"
  else
    fail "t5: the chart still carries a hardcoded host list (diagnostics above)"
  fi
fi

# t5b: the blackbox probe-target DNS steering lives in its own dedicated
# blackbox-owned template (templates/blackbox-dns-overrides.yaml — the
# blackbox-alerts.yaml convention): per derived host it renders a headless
# Service + EndpointSlice pair steering the exporter pod's resolution to the
# edge IP. The generic appset machinery stays untouched (byte-identical to
# origin/main — owner directive 2026-12-12: "appset should be byte identical
# to before"). Assert: appset primacy, the file layout, then render the
# service chart and assert the rendered Service host set is set-equal to an
# independent derivation from proxy.subdomains (the generic ingress process's
# endpoint source) — every non-clusterBase subdomain whose rendered hostname
# stays inside the .spencerslab.com zone (scifi-farm's domain: scifi.farm is
# out of scope per the owner scope ruling 2026-12-12) — and each EndpointSlice
# carries the edge IP as its single ready address.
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
    fail "t5b: $SERVICE_DIR/templates/appset.yaml carries blackbox-related lines — the templating belongs in blackbox-dns-overrides.yaml, not the generic appset"
  fi
  if [ ! -f "$SERVICE_DIR/templates/blackbox-dns-overrides.yaml" ]; then
    fail "t5b: $SERVICE_DIR/templates/blackbox-dns-overrides.yaml is missing — the DNS-steering derivation must live in its own dedicated template"
  fi
  svc_copy="$WORK/proxy-local-copy"
  cp -R "$SERVICE_DIR"/. "$svc_copy"/
  svc_dep_log="$svc_copy/dependency-update.log"
  if (cd "$svc_copy" && "$helm_bin" dependency update .) >"$svc_dep_log" 2>&1; then
    if ! "$helm_bin" template proxy-local "$svc_copy" --set domain=spencerslab.com --set clusterName=proxy-local >"$WORK/svc-render.yaml" 2>"$WORK/svc-render.err"; then
      tail -n 30 "$WORK/svc-render.err" >&2
      fail "t5b: helm template of $SERVICE_DIR failed (log kept at $WORK/svc-render.err)"
    fi
    if python3 - "$WORK/svc-render.yaml" "$PROXY_VALUES" "$EDGE_IP" <<'PY'
import re, sys, yaml

render_path, values_path, edge_ip = sys.argv[1:4]

# Expected derivation, computed independently of the template: every
# non-clusterBase proxy.subdomains entry whose rendered hostname
# (<name>.<domain>, or the entry's own domain: override) ends in
# .spencerslab.com. The values file carries YAML anchors a plain safe_load
# rejects; the t9 anchor-strip pre-pass makes it parseable.
lines = []
for line in open(values_path):
    line = re.sub(r':[ \t]+&[A-Za-z0-9_-]+', ':', line)
    line = re.sub(r':[ \t]+\*[A-Za-z0-9_-]+', ': ANCHOR_REF', line)
    lines.append(line)
vals = yaml.safe_load(''.join(lines)) or {}
domain = 'spencerslab.com'
subdomains = ((vals.get('proxy') or {}).get('subdomains')) or {}
expected = set()
for name, cfg in subdomains.items():
    if not isinstance(cfg, dict) or cfg.get('clusterBase'):
        continue
    host = cfg.get('domain') or f'{name}.{domain}'
    if host.endswith(f'.{domain}'):
        expected.add(host)
if not expected:
    print('expected derivation is empty — proxy.subdomains did not parse as expected', file=sys.stderr)
    sys.exit(1)

docs = [d for d in yaml.safe_load_all(open(render_path)) if d]

# The DNS-steering Services: named after a probed hostname (full FQDN),
# headless, selectorless. Subchart Services (qbittorrent etc.) never end in
# the domain, so the name suffix isolates exactly this template's output.
svcs = [d for d in docs
        if d.get('kind') == 'Service'
        and (d.get('metadata') or {}).get('name', '').endswith(f'.{domain}')]
if not svcs:
    print('no DNS-steering Services in the render — blackbox-dns-overrides.yaml rendered nothing', file=sys.stderr)
    sys.exit(1)
for s in svcs:
    spec = s.get('spec') or {}
    if spec.get('clusterIP') != 'None':
        print(f'Service {s["metadata"]["name"]} is not headless (clusterIP={spec.get("clusterIP")!r})', file=sys.stderr)
        sys.exit(1)
    if spec.get('selector') is not None:
        print(f'Service {s["metadata"]["name"]} carries a selector — selectorless is required (the template must own the endpoints)', file=sys.stderr)
        sys.exit(1)
got = {s['metadata']['name'] for s in svcs}
if got != expected:
    missing = sorted(expected - got)
    extra = sorted(got - expected)
    print(f'derived Service host set != expected derivation; missing: {missing}; extra: {extra}', file=sys.stderr)
    sys.exit(1)
for h in sorted(got):
    if re.match(r'^(cluster|traefik)\.', h) or 'scifi' in h:
        print(f'derived set carries an out-of-scope host {h}', file=sys.stderr)
        sys.exit(1)

# EndpointSlices: one per Service, association label matching, the edge IP as
# the single ready address (the API CoreDNS serves headless records from on
# this stack).
slices = [d for d in docs if d.get('kind') == 'EndpointSlice']
if {s['metadata']['name'] for s in slices} != {h + '-manual-ipv4' for h in got}:
    print('EndpointSlice names do not pair 1:1 with the steering Services (-manual-ipv4 suffix)', file=sys.stderr)
    sys.exit(1)
for sl in slices:
    meta = sl.get('metadata') or {}
    svc_label = (meta.get('labels') or {}).get('kubernetes.io/service-name')
    if svc_label not in got:
        print(f'EndpointSlice {meta.get("name")} association label kubernetes.io/service-name={svc_label!r} does not match a steering Service', file=sys.stderr)
        sys.exit(1)
    if sl.get('addressType') != 'IPv4':
        print(f'EndpointSlice {meta.get("name")} addressType is {sl.get("addressType")!r}, expected IPv4', file=sys.stderr)
        sys.exit(1)
    eps = sl.get('endpoints') or []
    if len(eps) != 1 or len(eps[0].get('addresses') or []) != 1:
        print(f'EndpointSlice {meta.get("name")} does not carry exactly one endpoint with one address', file=sys.stderr)
        sys.exit(1)
    if eps[0]['addresses'][0] != edge_ip:
        print(f'EndpointSlice {meta.get("name")} address is {eps[0]["addresses"][0]!r}, expected {edge_ip}', file=sys.stderr)
        sys.exit(1)
    if not (eps[0].get('conditions') or {}).get('ready'):
        print(f'EndpointSlice {meta.get("name")} endpoint is not ready — CoreDNS will not publish it', file=sys.stderr)
        sys.exit(1)
PY
    then
      ok "t5b: blackbox-dns-overrides.yaml renders the per-host Service+EndpointSlice pairs (set-equal to the independent derivation, edge IP as the single ready address) and appset.yaml stays byte-identical to origin/main"
    else
      fail "t5b: the DNS-steering derivation assertion failed (diagnostics above)"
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