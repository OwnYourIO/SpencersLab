#!/usr/bin/env bash
# cf-217 C02 contract suite (2026/2026-12-dep-cf-217-dep-mariadb-v13-1-2,
# chunks/C02.md "## Tests", AC1/AC4 + the Task-1 placement idiom).
#
# The contract: renovate.json gains exactly ONE packageRule repointing the
# mariadb docker dep's changelog/source fetch at MariaDB/server + the mariadb.com
# docs release notes — the image's resolved source repo (MariaDB/mariadb-docker)
# publishes zero GitHub releases or tags, which is why PR #128 has no Release
# Notes (RESEARCH.md Round 1, the empty-repo trap).
#
# This suite is static + diff only, the tests/renovate/ house shape (no
# network, no MCP): the AC2/AC3 global-renovate trio (validate_config,
# lint_config, test_package_rules) cannot run from a shell — the exact inline
# configContent payload is prepared in the chunk's Test notes for review to
# re-run through the MCP (inline content only; never repoPath/configPath —
# the MCP runs an isolated filesystem).
#
# Designed-RED at test-write: the rule does not exist yet, so T1's shape legs
# redden; T1's JSON-parse leg and the diff legs are green today.
#
# Prerequisites: none beyond git + python3 (pyyaml not needed — pure JSON).
#
# Usage (from the repo root):
#   bash tests/renovate/mariadb-changelog-rule.sh          # T1..T4
#   bash tests/renovate/mariadb-changelog-rule.sh T2       # subset
# Env: DIFF_RANGE=<range>  git diff base (default merge-base main HEAD;
#      only renovate.json is diffed, so later chunks on the branch do not
#      perturb the range)
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

RENOVATE="renovate.json"
TMPD=$(mktemp -d "${TMPDIR:-/tmp}/c02-XXXXXX")
trap 'rm -rf "$TMPD"' EXIT
DIFF_RANGE="${DIFF_RANGE:-$(git merge-base main HEAD)..HEAD}"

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
# T1 [AC1]: renovate.json parses as JSON.
# ---------------------------------------------------------------------------
if want t1; then
  python3 -m json.tool "$RENOVATE" > /dev/null \
    || fail "T1 [AC1]: python3 -m json.tool $RENOVATE failed (invalid JSON)"
  ok "T1 [AC1]: renovate.json parses"
fi

# ---------------------------------------------------------------------------
# T2 [AC1 shape]: exactly one packageRule matches the mariadb docker dep and
#     carries the two RESEARCH-verified URLs verbatim.
# ---------------------------------------------------------------------------
if want t2; then
  python3 - "$RENOVATE" <<'PY' || fail "T2: mariadb changelog rule missing or malformed"
import json, sys
cfg = json.load(open(sys.argv[1]))
rules = [r for r in cfg.get('packageRules', [])
         if 'docker' in r.get('matchDatasources', [])
         and 'mariadb' in r.get('matchPackageNames', [])]
if len(rules) != 1:
    print(f'expected exactly 1 mariadb docker packageRule, found {len(rules)}',
          file=sys.stderr)
    sys.exit(1)
rule = rules[0]
want = {'sourceUrl': 'https://github.com/MariaDB/server',
        'changelogUrl': 'https://mariadb.com/docs/release-notes/community-server'}
for key, value in want.items():
    if rule.get(key) != value:
        print(f'rule {key} is {rule.get(key)!r}, expected {value!r}',
              file=sys.stderr)
        sys.exit(1)
PY
  ok "T2: exactly one mariadb docker rule with both verified URLs"
fi

# ---------------------------------------------------------------------------
# T3 [AC4]: the diff is exactly one added rule — no removed lines (no
#     reordering, no edits to existing rules) and the added lines carry the
#     two URLs.
# ---------------------------------------------------------------------------
if want t3; then
  git diff "$DIFF_RANGE" -- "$RENOVATE" > "$TMPD/rule.diff"
  # A pure addition has no deleted content lines (--- file headers excepted).
  if grep -E '^-' "$TMPD/rule.diff" | grep -qv '^--- '; then
    fail "T3 [AC4]: diff range $DIFF_RANGE deletes/edits renovate.json lines (AC4 forbids reordering or edits)"
  fi
  added=$(grep -E '^\+' "$TMPD/rule.diff" | grep -v '^+++ ' || true)
  grep -q 'MariaDB/server' <<< "$added" \
    || fail "T3 [AC4]: added lines carry no MariaDB/server sourceUrl"
  grep -q 'release-notes/community-server' <<< "$added" \
    || fail "T3 [AC4]: added lines carry no mariadb.com changelogUrl"
  ok "T3 [AC4]: renovate.json diff is a pure addition carrying the rule"
fi

# ---------------------------------------------------------------------------
# T4 [Task-1 placement idiom]: the mariadb rule sits after at least one
#     existing "Point the changelog fetcher" rule — the file's grouping.
# ---------------------------------------------------------------------------
if want t4; then
  python3 - "$RENOVATE" <<'PY' || fail "T4: mariadb rule is not grouped with the changelog-fetcher rules"
import json, sys
cfg = json.load(open(sys.argv[1]))
rules = cfg.get('packageRules', [])
idx = next((i for i, r in enumerate(rules)
            if 'docker' in r.get('matchDatasources', [])
            and 'mariadb' in r.get('matchPackageNames', [])), None)
if idx is None:
    print('mariadb rule not found', file=sys.stderr)
    sys.exit(1)
earlier = [r for r in rules[:idx]
           if 'Point the changelog fetcher' in r.get('description', '')]
if not earlier:
    print('no "Point the changelog fetcher" rule precedes the mariadb rule',
          file=sys.stderr)
    sys.exit(1)
PY
  ok "T4: mariadb rule grouped after existing changelog-fetcher rules"
fi

printf '%d check(s) ok\n' "$checks"