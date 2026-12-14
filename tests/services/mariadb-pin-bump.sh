#!/usr/bin/env bash
# cf-217 C03 contract suite (2026/2026-12-dep-cf-217-dep-mariadb-v13-1-2,
# chunks/C03.md "## Tests", AC1-AC4).
#
# The contract: both MariaDB CR pins move 13.0.2 -> 13.1.2 TOGETHER (same dep —
# they never move apart), the erp-next header comment's stale "MariaDB 10.6
# LTS" claim is corrected to the current fact (Q4 ruling: bump and comment
# describe the same fact, so they land in one edit), and the renovate
# annotation lines above each pin stay byte-identical.
#
# Designed-RED at test-write: both pins still read 13.0.2.
#
# Prerequisites (FRICTION): helm lives in ~/.local/bin (exported below);
# chart deps are vendored — a missing tgz triggers helm dependency update.
#
# Usage (from the repo root):
#   bash tests/services/mariadb-pin-bump.sh          # T0..T4
#   bash tests/services/mariadb-pin-bump.sh T1 T3    # subset
# Env: DIFF_RANGE=<range>  git diff base for T2's annotation leg
#      (default merge-base main HEAD)
set -euo pipefail

export PATH="$HOME/.local/bin:$PATH"
cd "$(git rev-parse --show-toplevel)"

ILIAS_CR="charts/ilias/templates/mariadb-ilias.yaml"
ERP_CR="charts/erp-next/templates/mariadb-erp-next.yaml"
ANNOTATION="# renovate: datasource=docker depName=mariadb"
TMPD=$(mktemp -d "${TMPDIR:-/tmp}/c03-XXXXXX")
trap 'rm -rf "$TMPD"' EXIT
DIFF_RANGE="${DIFF_RANGE:-$(git merge-base main HEAD)..HEAD}"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for t in 0 1 2 3 4; do WANT["t$t"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[0-4]$ ]] || fail "unknown check id '$a' (expected T0..T4)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

command -v helm >/dev/null 2>&1 \
  || fail "helm not on PATH (it lives in ~/.local/bin — export PATH)"

# Dump the rendered MariaDB CR document (named mariadb-<release>) to $out.
render_mariadb_doc() {
  local release="$1" out="$2"
  python3 - "$TMPD/$release.yaml" > "$out" <<PY
import sys, yaml
docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
md = next((d for d in docs
           if d.get('kind') == 'MariaDB'
           and d.get('metadata', {}).get('name') == 'mariadb-$release'), None)
if md is None:
    print('FAIL: render contains no MariaDB CR named mariadb-$release', file=sys.stderr)
    sys.exit(1)
print(yaml.safe_dump(md))
PY
}

# ---------------------------------------------------------------------------
# T0 [AC3 precondition]: deps vendored + helm lint both charts.
# ---------------------------------------------------------------------------
if want t0; then
  for chart in ilias erp-next; do
    if ! ls "charts/$chart/charts/"*.tgz >/dev/null 2>&1; then
      helm dependency update "charts/$chart" \
        || fail "T0: helm dependency update charts/$chart failed"
    fi
    if ! helm lint "charts/$chart" > "$TMPD/lint-$chart.out" 2>&1; then
      fail "T0 [AC3]: helm lint charts/$chart exited non-zero: $(tail -3 "$TMPD/lint-$chart.out" | tr '\n' ' ')"
    fi
  done
  ok "T0 [AC3]: helm lint charts/ilias charts/erp-next pass"
fi

# ---------------------------------------------------------------------------
# T1 [AC1]: both source pins read mariadb:13.1.2 and no 13.0.2 survives
#     anywhere under charts/.
# ---------------------------------------------------------------------------
if want t1; then
  for f in "$ILIAS_CR" "$ERP_CR"; do
    grep -q "image: mariadb:13.1.2" "$f" \
      || fail "T1 [AC1]: $f has no image: mariadb:13.1.2 pin"
    count=$(grep -c "image: mariadb:" "$f" || true)
    [ "$count" = "1" ] \
      || fail "T1 [AC1]: $f has $count image: mariadb: lines, expected 1"
  done
  if grep -rq "13\.0\.2" charts/; then
    fail "T1 [AC1]: 13.0.2 still present under charts/: $(grep -rl '13\.0\.2' charts/ | tr '\n' ' ')"
  fi
  ok "T1 [AC1]: both pins moved to 13.1.2 together; zero 13.0.2 under charts/"
fi

# ---------------------------------------------------------------------------
# T2 [AC2]: each pin keeps its renovate annotation directly above it, and the
#     diff range never touches an annotation line.
# ---------------------------------------------------------------------------
if want t2; then
  for f in "$ILIAS_CR" "$ERP_CR"; do
    python3 - "$f" <<'PY' || fail "T2 [AC2]: annotation line missing/moved in the template"
import sys
lines = open(sys.argv[1]).read().splitlines()
pins = [i for i, l in enumerate(lines) if 'image: mariadb:' in l]
if len(pins) != 1:
    print(f'{sys.argv[1]}: expected exactly one image pin', file=sys.stderr)
    sys.exit(1)
above = lines[pins[0] - 1].strip()
if above != '# renovate: datasource=docker depName=mariadb':
    print(f'line above the pin is {above!r}, not the renovate annotation',
          file=sys.stderr)
    sys.exit(1)
PY
  done
  if git diff "$DIFF_RANGE" -- "$ILIAS_CR" "$ERP_CR" \
       | grep -qE '^[+-].*# renovate: datasource=docker depName=mariadb'; then
    fail "T2 [AC2]: diff range $DIFF_RANGE modified a renovate annotation line"
  fi
  ok "T2 [AC2]: annotations byte-identical above both pins; diff never touches them"
fi

# ---------------------------------------------------------------------------
# T3 [AC3]: both charts render; each rendered MariaDB CR carries the new pin;
#     the ilias render still carries C01's old_mode gate.
# ---------------------------------------------------------------------------
if want t3; then
  for chart in ilias erp-next; do
    if ! helm template "$chart" "charts/$chart" \
         > "$TMPD/$chart.yaml" 2>"$TMPD/$chart.err"; then
      fail "T3 [AC3]: helm template $chart charts/$chart exited non-zero: $(tail -2 "$TMPD/$chart.err" | tr '\n' ' ')"
    fi
    grep -q "image: mariadb:13.1.2" "$TMPD/$chart.yaml" \
      || fail "T3 [AC3]: $chart render has no image: mariadb:13.1.2"
  done
  render_mariadb_doc ilias "$TMPD/md-ilias.yaml" \
    || fail "T3: ilias MariaDB CR extraction failed"
  render_mariadb_doc erp-next "$TMPD/md-erp-next.yaml" \
    || fail "T3: erp-next MariaDB CR extraction failed"
  python3 - "$TMPD/md-ilias.yaml" "$TMPD/md-erp-next.yaml" <<'PY' || fail "T3 [AC3]: rendered CR assertions failed"
import sys, yaml
ilias, erp = (yaml.safe_load(open(p)) for p in sys.argv[1:])
if ilias['spec']['image'] != 'mariadb:13.1.2':
    print(f'ilias CR image is {ilias["spec"]["image"]!r}', file=sys.stderr)
    sys.exit(1)
if erp['spec']['image'] != 'mariadb:13.1.2':
    print(f'erp-next CR image is {erp["spec"]["image"]!r}', file=sys.stderr)
    sys.exit(1)
if 'old_mode = UTF8_IS_UTF8MB3' not in ilias['spec'].get('myCnf', ''):
    print('C01 old_mode gate missing from the ilias render', file=sys.stderr)
    sys.exit(1)
PY
  ok "T3 [AC3]: both renders carry 13.1.2; ilias render keeps C01's gate"
fi

# ---------------------------------------------------------------------------
# T4 [AC4]: no "10.6 LTS" claim left in the erp-next template, and neither
#     rendered MariaDB CR carries an OVERRIDE_ sentinel (scoped: the full
#     render legitimately carries ExternalSecret placeholders — same scoping
#     decision as C01's suite, recorded as a deviation there).
# ---------------------------------------------------------------------------
if want t4; then
  grep -q "10\.6 LTS" "$ERP_CR" \
    && fail "T4 [AC4]: erp-next template still claims 10.6 LTS"
  for out in "$TMPD/md-ilias.yaml" "$TMPD/md-erp-next.yaml"; do
    [ -s "$out" ] || {
      release=$(basename "$out" .yaml | sed 's/^md-//')
      render_mariadb_doc "$release" "$out" \
        || fail "T4: MariaDB CR extraction failed"
    }
    grep -q 'OVERRIDE_' "$out" \
      && fail "T4 [AC4]: rendered MariaDB CR contains an OVERRIDE_ sentinel"
  done
  ok "T4 [AC4]: no 10.6 LTS claim; MariaDB CRs sentinel-free (scoped)"
fi

printf '%d check(s) ok\n' "$checks"