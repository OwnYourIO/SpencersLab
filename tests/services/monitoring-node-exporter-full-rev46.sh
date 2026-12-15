#!/usr/bin/env bash
# AD-227 C01 contract suite (2026/2026-12-ad-227-dep-node-exporter-full-v46,
# chunks/C01.md "## Tests", AC1/AC2/AC4): both node-exporter-full dashboard
# pins (gnetId 1860) in services/monitoring/prod/values.yaml move
# revision 45 -> 46 TOGETHER, and the Renovate-consumed annotation line above
# each gnetId stays byte-identical — only the revision scalar moves.
#
# Designed-RED at test-write: both pins still read revision: 45 (planner-
# confirmed red shape). Deterministic by design: no helm, no network — the
# gate is the service values file itself (plan "Commands"; no chart is
# touched, so the chart-lint law has no target).
#
# AC4's "git diff touches only the two revision: lines" leg is review's
# git-diff read, not scripted here — C01 "## Tests" pins t1..t3 only.
#
# Usage (from the repo root):
#   bash tests/services/monitoring-node-exporter-full-rev46.sh       # t1..t3
#   bash tests/services/monitoring-node-exporter-full-rev46.sh t1 t3 # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

VALS="services/monitoring/prod/values.yaml"
ANNOTATION='# renovate: depName="Node Exporter Full"'

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^t[1-3]$ ]] || fail "unknown test id '$a' (expected t1..t3)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

[ -f "$VALS" ] || fail "precondition: $VALS missing"
# A missing PyYAML must read as a broken environment, never as a red pin.
python3 -c 'import yaml' 2>/dev/null \
  || fail "precondition: python3 + PyYAML required (the pin gate parses YAML)"

# --- t1 [AC1]: both blocks parse at gnetId 1860 / revision 46 / datasource unchanged
if want t1; then
  rc=0
  python3 - "$VALS" <<'PY' || rc=$?
import sys, yaml
try:
    d = yaml.safe_load(open(sys.argv[1]))
except yaml.YAMLError as ex:
    print(f"{sys.argv[1]} does not parse as YAML: {ex}", file=sys.stderr)
    sys.exit(2)
if not isinstance(d, dict):
    print(f"{sys.argv[1]} top level is not a mapping ({type(d).__name__})",
          file=sys.stderr)
    sys.exit(2)
dash = (d.get("grafana") or {}).get("dashboards") or {}
errs = []
for folder in ("system", "default"):
    e = (dash.get(folder) or {}).get("node-exporter-full")
    if not isinstance(e, dict):
        errs.append(f"grafana.dashboards.{folder}.node-exporter-full is "
                    "missing or not a mapping (C01 not landed)")
        continue
    if e.get("gnetId") != 1860:
        errs.append(f"{folder}: gnetId is {e.get('gnetId')!r}, want 1860")
    if e.get("revision") != 46:
        errs.append(f"{folder}: revision is {e.get('revision')!r}, want 46 "
                    "(the C01 bump has not landed)")
    if e.get("datasource") != "Prometheus":
        errs.append(f"{folder}: datasource is {e.get('datasource')!r}, "
                    "want 'Prometheus' unchanged")
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  if [ "$rc" -eq 2 ]; then
    fail "t1 [AC1]: $VALS does not parse as YAML (the file must stay valid YAML)"
  elif [ "$rc" -ne 0 ]; then
    fail "t1 [AC1]: both node-exporter-full blocks must read gnetId 1860 / revision 46 / datasource Prometheus (diagnostics above)"
  fi
  ok "t1 [AC1]: both node-exporter-full blocks parse at gnetId 1860, revision 46, datasource Prometheus"
fi

# --- t2 [AC2]: exactly two gnetId: 1860 pins repo-wide, both in the values file
if want t2; then
  # pipefail would kill the script on grep's no-match exit, hence the || true.
  hits=$(grep -rn "gnetId: 1860" --include="*.yaml" \
           services/ charts/ containers/ custom-values/ || true)
  count=$(printf '%s\n' "$hits" | grep -c 'gnetId: 1860' || true)
  if [ "$count" != "2" ]; then
    fail "t2 [AC2]: expected exactly 2 gnetId: 1860 pins, found $count: $(printf '%s\n' "$hits" | tr '\n' ' ')"
  fi
  if printf '%s\n' "$hits" | grep -qv "^services/monitoring/prod/values\.yaml:"; then
    fail "t2 [AC2]: a gnetId: 1860 pin lives outside $VALS: $(printf '%s\n' "$hits" | grep -v "^services/monitoring/prod/values\.yaml:" | tr '\n' ' ')"
  fi
  ok "t2 [AC2]: exactly 2 gnetId: 1860 pins repo-wide, both in $VALS"
fi

# --- t3 [AC4]: the renovate annotation still sits byte-identical above both pins
if want t3; then
  python3 - "$VALS" "$ANNOTATION" <<'PY' || fail "t3 [AC4]: the renovate annotation above each gnetId: 1860 pin is not byte-intact (diagnostics above)"
import sys
vals, annotation = sys.argv[1], sys.argv[2]
lines = open(vals).read().splitlines()
hits = [i for i, l in enumerate(lines) if l.strip() == 'gnetId: 1860']
errs = []
if len(hits) != 2:
    errs.append(f"expected 2 gnetId: 1860 lines in {vals}, found {len(hits)}")
for i in hits:
    # Indentation is YAML structure (t1's parse guards it); the guard here is
    # the annotation's content, which dev must not touch.
    above = lines[i - 1].strip() if i > 0 else ''
    if above != annotation.strip():
        errs.append(f"line {i + 1}: the line above gnetId: 1860 is {above!r}, "
                    f"want {annotation.strip()!r}")
if errs:
    print("; ".join(errs), file=sys.stderr)
    sys.exit(1)
PY
  ok "t3 [AC4]: the renovate annotation content precedes both gnetId: 1860 lines, untouched"
fi

printf 'PASS: node-exporter-full rev-46 pin gate (%d ok)\n' "$checks"