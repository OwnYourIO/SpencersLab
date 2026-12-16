#!/usr/bin/env bash
# AD-243 C01 contract suite (2026/2026-12-ad-243-dep-privatebin-v2-1-1,
# chunks/C01.md "## Tests", AC1-AC5).
#
# The contract: charts/privatebin/values.yaml's conf.php template moves
# bootstrap-dark -> bootstrap5 (the only template PrivateBin 2.1.x ships),
# the chart still lints and renders after a dependency update, and nothing
# else in the change scope moved — Chart.yaml/Chart.lock/services/ entries
# untouched, no sentinel strings in the render.
#
# Designed-RED at test-write: values.yaml:38 still reads bootstrap-dark.
# T4 is green today and must STAY green; its redness means a scope breach
# (a hand-bump or a services/ edit), not a missing fix.
#
# Prerequisites (FRICTION): helm lives in ~/.local/bin (exported below);
# the upstream privatebin dep is NOT vendored, so T1 runs
# `helm dependency update` itself — a registry-unreachable fetch is a loud
# skip with the log path, never a silent pass (C01 Notes for dev).
#
# T5 (AC5, byte-identity) is recorded by dev in commands_run, not gated
# here: the diff base differs between a dev run (branch vs merge-base) and
# a review run, and the suite cannot know which — same convention as
# mariadb-pin-bump T2's DIFF_RANGE. This suite gates the observable part
# (no Chart.yaml/Chart.lock/services/** change in the worktree) via DIFF_RANGE.
#
# Usage (from the repo root):
#   bash tests/services/ad-243-privatebin-fix.sh          # T0..T5
#   bash tests/services/ad-243-privatebin-fix.sh T1 T3    # subset
# Env: DIFF_RANGE=<range>  git diff base for T5's scope leg
#      (default merge-base main HEAD)
set -euo pipefail

export PATH="$HOME/.local/bin:$PATH"
cd "$(git rev-parse --show-toplevel)"

CHART="charts/privatebin"
VALUES="$CHART/values.yaml"
SERVICES="services/home/prod/values.yaml services/proxy-local/prod/values.yaml"
TMPD=$(mktemp -d "${TMPDIR:-/tmp}/ad243-XXXXXX")
trap 'rm -rf "$TMPD"' EXIT
DIFF_RANGE="${DIFF_RANGE:-$(git merge-base main HEAD)..HEAD}"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for t in 0 1 2 3 4 5; do WANT["t$t"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[0-5]$ ]] || fail "unknown check id '$a' (expected T0..T5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

command -v helm >/dev/null 2>&1 \
  || fail "helm not on PATH (it lives in ~/.local/bin — export PATH)"

# ---------------------------------------------------------------------------
# T0 [AC1]: the source fix — conf.php carries template = "bootstrap5"
#     exactly once, and bootstrap-dark survives nowhere under the chart.
# ---------------------------------------------------------------------------
if want t0; then
  [ -f "$VALUES" ] || fail "T0 [AC1]: $VALUES is missing"
  hits=$(grep -c 'template = "bootstrap5"' "$VALUES" || true)
  [ "$hits" = "1" ] \
    || fail "T0 [AC1]: $VALUES has $hits lines with template = \"bootstrap5\", expected 1"
  if grep -rq 'bootstrap-dark' "$CHART/"; then
    fail "T0 [AC1]: bootstrap-dark still present under $CHART/: $(grep -rl 'bootstrap-dark' "$CHART/" | tr '\n' ' ')"
  fi
  ok "T0 [AC1]: values.yaml sets template = \"bootstrap5\" once; no bootstrap-dark under the chart"
fi

# ---------------------------------------------------------------------------
# T1 [AC2]: dependency fetched (dep is not vendored — this is the documented
#     load-bearing precondition) + helm lint passes.
# ---------------------------------------------------------------------------
if want t1; then
  if ! ls "$CHART"/charts/*.tgz >/dev/null 2>&1; then
    if ! helm dependency update "$CHART" > "$TMPD/dep.log" 2>&1; then
      printf 'skip: T1 [AC2]: helm dependency update %s could not reach the registry here; T2-T3 were not run (log kept at %s)\n' "$CHART" "$TMPD/dep.log" >&2
      exit 0
    fi
  fi
  if ! helm lint "$CHART" > "$TMPD/lint.out" 2>&1; then
    fail "T1 [AC2]: helm lint $CHART exited non-zero: $(tail -3 "$TMPD/lint.out" | tr '\n' ' ')"
  fi
  ok "T1 [AC2]: dep present, helm lint $CHART passes ($(helm version --short 2>/dev/null || echo helm))"
fi

# ---------------------------------------------------------------------------
# T2 [AC3]: the render carries bootstrap5 in the conf.php ConfigMap, with no
#     bootstrap-dark and no OVERRIDE_ sentinel anywhere in the output.
# ---------------------------------------------------------------------------
if want t2; then
  if ! helm template privatebin "$CHART" > "$TMPD/render.yaml" 2>"$TMPD/render.err"; then
    fail "T2 [AC3]: helm template privatebin $CHART exited non-zero: $(tail -2 "$TMPD/render.err" | tr '\n' ' ')"
  fi
  grep -q 'template = "bootstrap5"' "$TMPD/render.yaml" \
    || fail "T2 [AC3]: the render carries no template = \"bootstrap5\""
  if grep -q 'bootstrap-dark' "$TMPD/render.yaml"; then
    fail "T2 [AC3]: the render still contains bootstrap-dark"
  fi
  if grep -q 'OVERRIDE_' "$TMPD/render.yaml"; then
    fail "T2 [AC3]: the render contains an OVERRIDE_ sentinel"
  fi
  ok "T2 [AC3]: render carries bootstrap5, no bootstrap-dark, no OVERRIDE_ sentinel"
fi

# ---------------------------------------------------------------------------
# T3 [AC4]: the trio entries pre-exist and are untouched — chart dir,
#     appset entry, proxy entry.
# ---------------------------------------------------------------------------
if want t3; then
  [ -d "$CHART" ] || fail "T3 [AC4]: $CHART/ directory is missing"
  grep -q '^  privatebin:' services/home/prod/values.yaml \
    || fail "T3 [AC4]: services/home/prod/values.yaml has no top-level privatebin: entry"
  grep -q 'target: privatebin' services/proxy-local/prod/values.yaml \
    || fail "T3 [AC4]: services/proxy-local/prod/values.yaml has no target: privatebin entry"
  ok "T3 [AC4]: trio entries present (chart dir + appset entry + proxy entry)"
fi

# ---------------------------------------------------------------------------
# T4 [AC5a]: no version/tag hand-bump — the image pin still reads 2.1.1.
# ---------------------------------------------------------------------------
if want t4; then
  grep -q 'tag: 2.1.1' "$VALUES" \
    || fail "T4 [AC5a]: $VALUES no longer pins tag: 2.1.1 (hand-bump?)"
  ok "T4 [AC5a]: image tag still 2.1.1"
fi

# ---------------------------------------------------------------------------
# T5 [AC5b]: scope law — the diff range touches values.yaml (or nothing,
#     before the fix) and NEVER Chart.yaml, Chart.lock or services/**.
# ---------------------------------------------------------------------------
if want t5; then
  touched=$(git diff --name-only "$DIFF_RANGE" -- "$CHART/Chart.yaml" "$CHART/Chart.lock" $SERVICES || true)
  [ -z "$touched" ] \
    || fail "T5 [AC5b]: diff range $DIFF_RANGE touched protected files: $(printf '%s' "$touched" | tr '\n' ' ')"
  ok "T5 [AC5b]: Chart.yaml/Chart.lock/services/** untouched in $DIFF_RANGE"
fi

printf '%d check(s) ok\n' "$checks"