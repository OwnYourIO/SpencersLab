#!/usr/bin/env bash
# cf-217 C01 contract suite (2026/2026-12-dep-cf-217-dep-mariadb-v13-1-2,
# chunks/C01.md "## Tests", AC1-AC4).
#
# The contract: the ilias MariaDB CR's myCnf pins `old_mode = UTF8_IS_UTF8MB3`
# so the `utf8` -> utf8mb3 alias resolution survives the mariadb 13.1 default
# change (MDEV-30041 drops UTF8_IS_UTF8MB3 from old_mode's default, which
# would silently flip `character-set-server = utf8` to utf8mb4 against ILIAS's
# documented 3-byte requirement). C01 is gate-only: it touches no image line
# (the bump is C03's) and no file outside charts/ilias/templates/mariadb-ilias.yaml.
#
# Designed-RED at test-write: the old_mode line does not exist yet. T1-T2
# redden until dev lands C01; the T0 lint leg is green today (regression guard).
#
# Timing: T3/T4 diff legs evaluate C01's OWN commits. The default range is
# merge-base(main,HEAD)..HEAD; once later chunks land on the branch, re-run
# with DIFF_RANGE set to C01's commit range (e.g. <base>..<c01-sha>) or T3
# reddens on C03's legitimate image-line change.
#
# Sentinel scoping: the plan's AC says "rendered output contains no OVERRIDE_*",
# but the full render legitimately carries OVERRIDE_VIA_CUSTOM_VALUES
# placeholders in the chart's ExternalSecrets (the real Bitwarden UUID rides
# custom-values at the services layer), so the no-sentinel leg is scoped to
# the rendered MariaDB CR document. Recorded as a deviation in the RESULT.
#
# Prerequisites (FRICTION): helm lives in ~/.local/bin (exported below);
# chart deps are vendored (charts/ilias/charts/*.tgz) — a missing tgz
# triggers helm dependency update instead.
#
# Usage (from the repo root):
#   bash tests/services/mariadb-ilias-oldmode.sh          # T0..T4
#   bash tests/services/mariadb-ilias-oldmode.sh T1 T3    # subset
# Env: DIFF_RANGE=<range>  git diff base for T3/T4 (default merge-base main HEAD)
set -euo pipefail

export PATH="$HOME/.local/bin:$PATH"
cd "$(git rev-parse --show-toplevel)"

CR="charts/ilias/templates/mariadb-ilias.yaml"
TMPD=$(mktemp -d "${TMPDIR:-/tmp}/c01-XXXXXX")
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

# Pull the rendered MariaDB CR (mariadb-ilias) document out of the render so
# the myCnf and sentinel legs assert against the CR, not unrelated templates.
render_md_doc() {
  python3 - "$TMPD/render.yaml" <<'PY'
import sys, yaml
docs = [d for d in yaml.safe_load_all(open(sys.argv[1])) if d]
md = next((d for d in docs
           if d.get('kind') == 'MariaDB'
           and d.get('metadata', {}).get('name') == 'mariadb-ilias'), None)
if md is None:
    print('FAIL: render contains no MariaDB CR named mariadb-ilias', file=sys.stderr)
    sys.exit(1)
print(yaml.safe_dump(md))
PY
}

# ---------------------------------------------------------------------------
# T0 [AC1 precondition]: deps vendored + helm lint charts/ilias passes.
# ---------------------------------------------------------------------------
if want t0; then
  if ! ls charts/ilias/charts/app-template-*.tgz >/dev/null 2>&1; then
    helm dependency update charts/ilias \
      || fail "T0: helm dependency update charts/ilias failed"
  fi
  if ! helm lint charts/ilias > "$TMPD/lint.out" 2>&1; then
    fail "T0 [AC1]: helm lint charts/ilias exited non-zero: $(tail -3 "$TMPD/lint.out" | tr '\n' ' ')"
  fi
  ok "T0 [AC1]: helm lint charts/ilias passes"

  if ! helm template ilias charts/ilias > "$TMPD/render.yaml" 2>"$TMPD/render.err"; then
    fail "T-precondition: helm template ilias charts/ilias exited non-zero: $(tail -2 "$TMPD/render.err" | tr '\n' ' ')"
  fi
fi

# ---------------------------------------------------------------------------
# T1 [AC2]: the rendered MariaDB CR's myCnf carries the old_mode gate
#     alongside the two existing charset lines — all three spellings exact.
# ---------------------------------------------------------------------------
if want t1; then
  if ! helm template ilias charts/ilias > "$TMPD/render.yaml" 2>"$TMPD/render.err"; then
    fail "T-precondition: helm template ilias charts/ilias exited non-zero: $(tail -2 "$TMPD/render.err" | tr '\n' ' ')"
  fi
  if ! render_md_doc > "$TMPD/md.yaml"; then
    fail "T1 [AC2]: $(tail -1 "$TMPD/md.yaml" 2>/dev/null || echo 'MariaDB CR extraction failed')"
  fi
  python3 - "$TMPD/md.yaml" <<'PY' || fail "T1 [AC2]: myCnf gate incomplete"
import sys, yaml
md = yaml.safe_load(open(sys.argv[1]))
cnf = md['spec'].get('myCnf', '')
for line in ('old_mode = UTF8_IS_UTF8MB3',
             'character-set-server = utf8',
             'collation-server = utf8_general_ci'):
    if line not in cnf:
        print(f'myCnf is missing {line!r}', file=sys.stderr)
        sys.exit(1)
PY
  ok "T1 [AC2]: rendered myCnf holds old_mode = UTF8_IS_UTF8MB3 + both charset lines"
fi

# ---------------------------------------------------------------------------
# T2 [sentinel, scoped]: the rendered MariaDB CR document carries no
#     OVERRIDE_ placeholder (ExternalSecret sentinels elsewhere are baseline).
# ---------------------------------------------------------------------------
if want t2; then
  [ -s "$TMPD/md.yaml" ] || {
    helm template ilias charts/ilias > "$TMPD/render.yaml" 2>/dev/null \
      || fail "T-precondition: helm template ilias charts/ilias exited non-zero"
    render_md_doc > "$TMPD/md.yaml" || fail "T2: MariaDB CR extraction failed"
  }
  grep -q 'OVERRIDE_' "$TMPD/md.yaml" \
    && fail "T2: rendered MariaDB CR contains an OVERRIDE_ sentinel"
  ok "T2: rendered MariaDB CR carries no OVERRIDE_ sentinel (scoped)"
fi

# ---------------------------------------------------------------------------
# T3 [AC3]: C01's diff touches no image: mariadb: line — the bump is C03's.
# ---------------------------------------------------------------------------
if want t3; then
  if git diff "$DIFF_RANGE" -- "$CR" | grep -qE '^[+-].*image: mariadb:'; then
    fail "T3 [AC3]: diff range $DIFF_RANGE touches an image: mariadb: line (the bump is C03's)"
  fi
  ok "T3 [AC3]: diff range $DIFF_RANGE touches no image line"
fi

# ---------------------------------------------------------------------------
# T4 [AC4]: the diff range (plan-folder artifacts + tests/ excluded — coord
# chunk commits and this suite ride the same commit window) touches only the
# C01 file: no erp-next, no renovate.json.
# ---------------------------------------------------------------------------
if want t4; then
  files=$(git diff --name-only "$DIFF_RANGE" \
    | grep -vE '^(\.agents/plans/|tests/)' || true)
  if [ -n "$files" ] && [ "$files" != "$CR" ]; then
    fail "T4 [AC4]: diff range $DIFF_RANGE touches files outside C01 scope: $(echo "$files" | tr '\n' ' ')"
  fi
  ok "T4 [AC4]: diff range touches only $CR"
fi

printf '%d check(s) ok\n' "$checks"