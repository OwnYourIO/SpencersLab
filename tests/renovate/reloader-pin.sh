#!/usr/bin/env bash
# AD-247 C02 contract suite (2026-12-ad-247-dep-reloader-v2-2-21,
# chunks/C02.md "## Tests"): charts/base/values.yaml's reloader pin moves
# 2.2.18 -> 2.2.21 under the `charts:` key, and nothing else in the pin
# moves. AC trace: T2[AC1-version] T3[AC1-pair] T4[AC4-sweep]; T1 is the
# parse precondition both value legs rest on.
#
# Designed-RED at test-write: T2 and T4 fail at the base sha (the pin is
# 2.2.18 at charts/base/values.yaml:46 — the one repo-wide occurrence per
# plan D1); T1/T3 are green today. Both reds flip in the same commit as
# the dev edit.
#
# T4 excludes this file: the suite names the pin it eliminates in its
# assertions and messages, so a self-inclusive sweep would flag the
# guard's own source forever.
#
# Prerequisites: git + python3 + pyyaml (values.yaml is YAML, not JSON).
#
# Usage (from the repo root):
#   bash tests/renovate/reloader-pin.sh          # T1..T4
#   bash tests/renovate/reloader-pin.sh T2       # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

VALUES="charts/base/values.yaml"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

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

# ---------------------------------------------------------------------------
# T1 [AC1 precondition]: values.yaml parses as YAML.
# ---------------------------------------------------------------------------
if want t1; then
  python3 -c 'import sys, yaml; yaml.safe_load(open(sys.argv[1]))' "$VALUES" \
    || fail "T1 [AC1]: $VALUES does not parse as YAML"
  ok "T1 [AC1]: $VALUES parses as YAML"
fi

# ---------------------------------------------------------------------------
# T2 [AC1]: exactly one version: line under `charts:`'s `reloader:` key,
#     and its value is 2.2.21. The text leg counts raw lines because a YAML
#     mapping silently de-duplicates a doubled `version:` key, so the parsed
#     leg alone could not prove the file carries one line.
# ---------------------------------------------------------------------------
if want t2; then
  python3 - "$VALUES" <<'PY' || fail "T2 [AC1]: the reloader pin is not 2.2.21"
import re, sys, yaml

path = sys.argv[1]
lines = open(path).read().splitlines()

# The charts: entry is the 2-space-indented `reloader:` key; the top-level
# `reloader:` values block at column 0 is a different key and must not match.
start = next((i for i, l in enumerate(lines) if re.match(r'^  reloader:\s*$', l)), None)
if start is None:
    print('no 2-space-indented "reloader:" key found under charts:', file=sys.stderr)
    sys.exit(1)
block = []
for l in lines[start + 1:]:
    if l.strip() and not l.startswith('    '):
        break
    block.append(l)
versions = [m.group(1) for m in
            (re.match(r'^    version:\s*(\S+)\s*$', l) for l in block) if m]
if len(versions) != 1:
    print(f'{len(versions)} version: lines under the reloader key, expected exactly 1',
          file=sys.stderr)
    sys.exit(1)
if versions[0] != '2.2.21':
    print(f'reloader version is {versions[0]}, expected 2.2.21 (AD-247 C02 bump)',
          file=sys.stderr)
    sys.exit(1)
cfg = yaml.safe_load('\n'.join(lines))
pin = (cfg.get('charts') or {}).get('reloader') or {}
if str(pin.get('version')) != '2.2.21':
    print(f'parsed charts.reloader.version is {pin.get("version")!r}, expected 2.2.21',
          file=sys.stderr)
    sys.exit(1)
PY
  ok "T2 [AC1]: charts.reloader carries exactly one version line, equal to 2.2.21"
fi

# ---------------------------------------------------------------------------
# T3 [AC1 pair]: repository:/namespace: directly under the key are unchanged
#     — the bare pair the key-as-chart-name Renovate manager extracts; the
#     C02 edit is the version line only.
# ---------------------------------------------------------------------------
if want t3; then
  python3 - "$VALUES" <<'PY' || fail "T3 [AC1]: the reloader repository/namespace pair moved"
import sys, yaml

cfg = yaml.safe_load(open(sys.argv[1]))
pin = (cfg.get('charts') or {}).get('reloader') or {}
want = {'repository': 'https://stakater.github.io/stakater-charts',
        'namespace': 'default'}
for key, value in want.items():
    if pin.get(key) != value:
        print(f'charts.reloader.{key} is {pin.get(key)!r}, expected {value!r}',
              file=sys.stderr)
        sys.exit(1)
PY
  ok "T3 [AC1]: the repository/namespace pair is byte-unchanged"
fi

# ---------------------------------------------------------------------------
# T4 [AC4]: no stale 2.2.18 pin left behind anywhere in the AC4 scope.
# ---------------------------------------------------------------------------
if want t4; then
  stale=$(git grep -n '2\.2\.18' -- charts services tests renovate.json \
            ':(exclude)tests/renovate/reloader-pin.sh' || true)
  [ -z "$stale" ] || fail "T4 [AC4]: stale 2.2.18 pin(s) remain:
$stale"
  ok "T4 [AC4]: no 2.2.18 pin in charts/ services/ tests/ renovate.json"
fi

printf 'PASS: reloader-pin checks (%d ok)\n' "$checks"