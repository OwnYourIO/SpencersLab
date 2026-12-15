#!/usr/bin/env bash
# C02 contract (2026-12-cf-202-feat-blackbox-exporter-external-monitoring) for
# services/monitoring/prod/templates/blackbox-alerts.yaml — the two blackbox
# alert rules (target-down + TLS cert expiring within 14 days) as a
# PrometheusRule in the MONITORING cluster, where the remote-written probe
# metrics and Alertmanager live. The monitoring Prometheus selects all rules
# (ruleSelector: {} + ruleSelectorNilUsesHelmValues: false,
# services/monitoring/prod/values.yaml), so no label gate is needed.
#
# Contract source: chunks/C02.md "## Tests" (t1-t4). The chunk's AC list also
# carries AC4 (the template renders with no unresolved OVERRIDE_* sentinel)
# and AC5 (the rule rides the monitoring service, NOT the blackbox-exporter
# chart / proxy-local); AC4 is folded into t1 (the render leg — the sentinel
# check is scoped to the PrometheusRule document, because the umbrella render
# legitimately carries OVERRIDE_VIA_APPSET placeholders from OTHER templates
# that ArgoCD substitutes at deploy time) and AC5 is a precondition (the
# template file sits at the monitoring path; no alert template lives in the
# blackbox-exporter chart).
#
# Render: `helm template monitoring services/monitoring/prod` (confirmed to
# work — the umbrella has no chart dependencies and renders rc=0). The
# PrometheusRule document is extracted from that render; the other documents
# (ApplicationSet, ConfigMaps, …) are not asserted here.
#
# DESIGNED RED until C02 dev lands the blackbox-alerts.yaml template: every
# leg asserts an acceptance criterion the implementation must satisfy.
#
# Run from the repo root (or anywhere in the worktree):
#   bash tests/services/monitoring-blackbox-alerts.sh
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

UMB="services/monitoring/prod"
TEMPLATE="$UMB/templates/blackbox-alerts.yaml"
BLACKBOX_CHART="charts/blackbox-exporter"
RELEASE="monitoring"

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

helm_bin=$(find_helm || true)
[ -n "$helm_bin" ] ||
  fail "helm not found (checked HELM_BIN, PATH, /home/coder/.local/bin, /tmp/opencode) — export PATH=\$HOME/.local/bin:\$PATH"

WORK=$(mktemp -d /tmp/opencode/monitoring-blackbox-alerts.XXXXXX)

# --- precondition (AC5): the rule rides the monitoring service --------------
[ -f "$TEMPLATE" ] ||
  fail "t1: $TEMPLATE does not exist (the C02 alert template has not been created — nothing to render)"

# AC5 negative arm: the alerts must NOT live in the blackbox-exporter chart /
# proxy-local. Vacuous while that chart is absent (C01 not landed); once it
# exists, an alert template there is the wrong-placement failure this guards.
if [ -d "$BLACKBOX_CHART/templates" ]; then
  stray=$(find "$BLACKBOX_CHART/templates" -maxdepth 1 -type f -iname '*alert*' 2>/dev/null || true)
  [ -z "$stray" ] ||
    fail "t1: alert template(s) under $BLACKBOX_CHART/templates ($stray) — AC5 wants the rules in the monitoring service, not the blackbox-exporter chart"
fi

# --- render the monitoring umbrella -----------------------------------------
render="$WORK/render.yaml"
if ! "$helm_bin" template "$RELEASE" "$UMB" >"$render" 2>"$WORK/render.err"; then
  tail -n 30 "$WORK/render.err" >&2
  fail "t1: helm template of $UMB (release $RELEASE) failed (AC4: the template must render without error; log kept at $WORK/render.err)"
fi
[ -s "$render" ] || fail "t1: helm template of $UMB rendered nothing"

# --- t1: a kind: PrometheusRule renders, sentinel-free (AC1, AC4) -----------
if python3 - "$render" <<'PY'
import sys, yaml

render = sys.argv[1]
docs = [d for d in yaml.safe_load_all(open(render)) if d]
rules = [d for d in docs if d.get('kind') == 'PrometheusRule']
if not rules:
    print('no kind: PrometheusRule in the monitoring render (AC1 — the blackbox-alerts template is not rendering)', file=sys.stderr)
    sys.exit(1)
if (rules[0].get('apiVersion') or '') != 'monitoring.coreos.com/v1':
    print(f'PrometheusRule apiVersion is {rules[0].get("apiVersion")!r}, expected monitoring.coreos.com/v1', file=sys.stderr)
    sys.exit(1)
# AC4 scoped to the rule document: the umbrella render legitimately carries
# OVERRIDE_VIA_APPSET placeholders from OTHER templates (ArgoCD substitutes
# them at deploy time), so the sentinel check reads the rule alone.
for r in rules:
    raw = yaml.safe_dump(r)
    if 'OVERRIDE_' in raw:
        print('the PrometheusRule document carries an OVERRIDE_* sentinel (AC4: no unresolved sentinel)', file=sys.stderr)
        sys.exit(1)
PY
then
  ok "t1: the monitoring render emits a monitoring.coreos.com/v1 PrometheusRule with no OVERRIDE_* sentinel in it (AC1, AC4)"
else
  fail "t1: the PrometheusRule is missing, mis-versioned, or carries a sentinel (AC1/AC4; diagnostics above)"
fi

# --- t2: target-down alert keyed on probe_success == 0 (AC2) ----------------
if python3 - "$render" <<'PY'
import re, sys, yaml

render = sys.argv[1]
docs = [d for d in yaml.safe_load_all(open(render)) if d]
rules = [d for d in docs if d.get('kind') == 'PrometheusRule']
if not rules:
    print('no PrometheusRule to inspect (see t1)', file=sys.stderr)
    sys.exit(1)
alerts = []
for r in rules:
    for g in ((r.get('spec') or {}).get('groups') or []):
        for a in (g.get('rules') or []):
            if a.get('alert'):
                alerts.append(a)
if not any(re.search(r'probe_success\s*==\s*0', str(a.get('expr') or '')) for a in alerts):
    exprs = [str(a.get('expr')) for a in alerts]
    print(f'no alert expr matches probe_success == 0 (AC2 target-down); exprs present: {exprs}', file=sys.stderr)
    sys.exit(1)
PY
then
  ok "t2: the rule contains an alert whose expr matches probe_success == 0 (AC2 target-down)"
else
  fail "t2: the target-down alert is missing (AC2; diagnostics above)"
fi

# --- t3: cert-expiry alert keyed on probe_ssl_earliest_cert_expiry < 14*86400 (AC2) -
if python3 - "$render" <<'PY'
import re, sys, yaml

render = sys.argv[1]
docs = [d for d in yaml.safe_load_all(open(render)) if d]
rules = [d for d in docs if d.get('kind') == 'PrometheusRule']
if not rules:
    print('no PrometheusRule to inspect (see t1)', file=sys.stderr)
    sys.exit(1)
alerts = []
for r in rules:
    for g in ((r.get('spec') or {}).get('groups') or []):
        for a in (g.get('rules') or []):
            if a.get('alert'):
                alerts.append(a)
# N = 14 (OQ-5 owner-confirmed) — the literal 14*86400 threshold, whitespace-
# tolerant. probe_ssl_earliest_cert_expiry is the confirmed metric (NOT
# probe_ssl_current_expiry — RESEARCH correction).
hit = any(
    'probe_ssl_earliest_cert_expiry' in str(a.get('expr') or '')
    and re.search(r'<\s*14\s*\*\s*86400', str(a.get('expr') or ''))
    for a in alerts
)
if not hit:
    exprs = [str(a.get('expr')) for a in alerts]
    print(f'no alert expr matches probe_ssl_earliest_cert_expiry with a < 14*86400 threshold (AC2 cert-expiry, N=14); exprs present: {exprs}', file=sys.stderr)
    sys.exit(1)
PY
then
  ok "t3: the rule contains an alert whose expr matches probe_ssl_earliest_cert_expiry with a < 14*86400 threshold (AC2 cert-expiry, N=14)"
else
  fail "t3: the cert-expiry alert is missing or mis-thresholded (AC2; diagnostics above)"
fi

# --- t4: every alert carries for:, a severity label, summary+description (AC3) -
if python3 - "$render" <<'PY'
import sys, yaml

render = sys.argv[1]
docs = [d for d in yaml.safe_load_all(open(render)) if d]
rules = [d for d in docs if d.get('kind') == 'PrometheusRule']
if not rules:
    print('no PrometheusRule to inspect (see t1)', file=sys.stderr)
    sys.exit(1)
alerts = []
for r in rules:
    for g in ((r.get('spec') or {}).get('groups') or []):
        for a in (g.get('rules') or []):
            if a.get('alert'):
                alerts.append(a)
if len(alerts) < 2:
    print(f'expected the two blackbox alerts (target-down + cert-expiry), found {len(alerts)}', file=sys.stderr)
    sys.exit(1)
errs = []
for a in alerts:
    name = a.get('alert')
    if not a.get('for'):
        errs.append(f'{name}: no for: hold-down')
    if not ((a.get('labels') or {}).get('severity')):
        errs.append(f'{name}: no severity label')
    ann = a.get('annotations') or {}
    if not ann.get('summary'):
        errs.append(f'{name}: no summary annotation')
    if not ann.get('description'):
        errs.append(f'{name}: no description annotation')
if errs:
    print('; '.join(errs), file=sys.stderr)
    sys.exit(1)
PY
then
  ok "t4: both alerts carry for:, a severity label, and summary + description annotations (AC3)"
else
  fail "t4: an alert is missing for:/severity/annotations (AC3; diagnostics above)"
fi

# A successful run is the only moment the /tmp workspace can go — a failed
# run keeps it so every "log kept at" pointer still resolves.
rm -rf "$WORK"

printf 'PASS: monitoring-blackbox-alerts checks (%d ok)\n' "$checks"