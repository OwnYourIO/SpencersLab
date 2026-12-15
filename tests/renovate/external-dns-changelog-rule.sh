#!/usr/bin/env bash
# cf-223 C01 contract suite (2026/2026-12-cf-223-dep-external-dns-v1-24-0,
# chunks/C01.md "## Tests", AC1/AC2/AC4).
#
# The contract: the existing external-dns packageRule (index 13, helm +
# matchPackageNames ["external-dns"]) gains ONE key — the link-only
# changelogUrl https://github.com/kubernetes-sigs/external-dns/releases —
# plus one why-sentence in its description. The exact-match release matcher
# fails on the `external-dns-helm-chart-<version>` tag infix (compare-links-
# only ceiling, RESEARCH.md Round 1), so this surfaces the releases page in
# PR bodies; changelogUrl is PR-body link rendering only (pr/body/index.ts),
# zero lookup impact — no rule added or removed, no sourceUrl/versioning/
# extractVersion touch.
#
# This suite is static + diff only, the tests/renovate/ house shape (no
# network, no MCP): AC3's global-renovate trio (validate_config, lint_config,
# test_package_rules) cannot run from a shell — the exact inline configContent
# payloads are prepared in the chunk's Test notes for review to re-run through
# the MCP (inline content only; never repoPath/configPath — the MCP runs an
# isolated filesystem; transfer law per cf-214 C04).
#
# Designed-RED at test-write: the changelogUrl key does not exist yet, so T2
# (rule shape), T3 (exactly one differing rule) and T4 (changelogUrl census
# 5→6) redden; T1's JSON-parse leg is green today.
#
# Prerequisites: none beyond git + python3 (pure JSON).
#
# Usage (from the repo root):
#   bash tests/renovate/external-dns-changelog-rule.sh          # T1..T4
#   bash tests/renovate/external-dns-changelog-rule.sh T2       # subset
# Env: DIFF_RANGE=<range>  git diff base (default merge-base main HEAD;
#      only renovate.json is diffed, so later chunks on the branch do not
#      perturb the range)
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

RENOVATE="renovate.json"
TMPD=$(mktemp -d "${TMPDIR:-/tmp}/c01-XXXXXX")
trap 'rm -rf "$TMPD"' EXIT
DIFF_RANGE="${DIFF_RANGE:-$(git merge-base main HEAD)..HEAD}"
BASE_REV="${DIFF_RANGE%%..*}"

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
# T1 [AC2 smoke]: renovate.json parses as JSON.
# ---------------------------------------------------------------------------
if want t1; then
  python3 -m json.tool "$RENOVATE" > /dev/null \
    || fail "T1 [AC2]: python3 -m json.tool $RENOVATE failed (invalid JSON)"
  ok "T1 [AC2]: renovate.json parses"
fi

# ---------------------------------------------------------------------------
# T2 [AC1]: exactly one helm/external-dns packageRule — at index 13, position
#     preserved — carrying the RESEARCH-verified sourceUrl (byte-identical)
#     and changelogUrl (verbatim), with a non-empty description that carries
#     the why-sentence and cites no chunk ids.
# ---------------------------------------------------------------------------
if want t2; then
  python3 - "$RENOVATE" <<'PY' || fail "T2: external-dns changelogUrl rule missing or malformed"
import json, re, sys
cfg = json.load(open(sys.argv[1]))
rules = cfg.get('packageRules', [])
idx = [i for i, r in enumerate(rules)
       if 'helm' in r.get('matchDatasources', [])
       and 'external-dns' in r.get('matchPackageNames', [])]
if len(idx) != 1:
    print(f'expected exactly 1 helm/external-dns packageRule, found {len(idx)}',
          file=sys.stderr)
    sys.exit(1)
i = idx[0]
if i != 13:
    print(f'external-dns rule moved to index {i}, expected index 13 (no '
          f'reordering — the edit is field-add only)', file=sys.stderr)
    sys.exit(1)
rule = rules[i]
want = {'sourceUrl': 'https://github.com/kubernetes-sigs/external-dns',
        'changelogUrl': 'https://github.com/kubernetes-sigs/external-dns/releases'}
for key, value in want.items():
    if rule.get(key) != value:
        print(f'rule {key} is {rule.get(key)!r}, expected {value!r}',
              file=sys.stderr)
        sys.exit(1)
desc = rule.get('description', '')
if not desc.strip():
    print('description is empty', file=sys.stderr)
    sys.exit(1)
if re.search(r'cf-\d+|\bC0\d\b', desc):
    print(f'description cites chunk/ticket ids: {desc!r}', file=sys.stderr)
    sys.exit(1)
if not re.search(r'link-only|matcher|compare-link', desc, re.I):
    print(f'description carries no why-sentence (matcher ceiling → link-only): '
          f'{desc!r}', file=sys.stderr)
    sys.exit(1)
PY
  ok "T2 [AC1]: external-dns rule at index 13 with both verified URLs + why-sentence"
fi

# ---------------------------------------------------------------------------
# T3 [AC2 diff-leg]: merge-base..HEAD edits exactly ONE rule — the external-
# dns rule — no rule added or removed; its sourceUrl stays byte-identical and
# its description keeps the base sentence (extension, not rewrite).
# ---------------------------------------------------------------------------
if want t3; then
  git show "$BASE_REV:$RENOVATE" > "$TMPD/base.json" \
    || fail "T3 [AC2]: cannot read renovate.json at $BASE_REV"
  python3 - "$TMPD/base.json" "$RENOVATE" <<'PY' || fail "T3: diff is not edit-only within the external-dns rule"
import json, sys
base = json.load(open(sys.argv[1]))
head = json.load(open(sys.argv[2]))
br, hr = base.get('packageRules', []), head.get('packageRules', [])
if len(br) != len(hr):
    print(f'packageRules count moved {len(br)} -> {len(hr)} (no rule may be '
          f'added or removed)', file=sys.stderr)
    sys.exit(1)
diff = [i for i, (b, h) in enumerate(zip(br, hr)) if b != h]
if len(diff) != 1:
    print(f'expected exactly 1 changed rule, found {len(diff)} at {diff} '
          f'(the edit must touch only the external-dns rule)', file=sys.stderr)
    sys.exit(1)
i = diff[0]
b, h = br[i], hr[i]
if not ('external-dns' in h.get('matchPackageNames', [])
        and 'helm' in h.get('matchDatasources', [])):
    print(f'the changed rule at index {i} is not the external-dns rule',
          file=sys.stderr)
    sys.exit(1)
if b.get('sourceUrl') != h.get('sourceUrl'):
    print('sourceUrl changed (must stay byte-identical)', file=sys.stderr)
    sys.exit(1)
if b.get('description') and b['description'] not in h.get('description', ''):
    print('description was rewritten instead of extended', file=sys.stderr)
    sys.exit(1)
PY
  git diff "$DIFF_RANGE" -- "$RENOVATE" > "$TMPD/rule.diff"
  added=$(grep -E '^\+' "$TMPD/rule.diff" | grep -v '^+++ ' || true)
  grep -q 'kubernetes-sigs/external-dns/releases' <<< "$added" \
    || fail "T3 [AC2]: diff range $DIFF_RANGE adds no changelogUrl line"
  ok "T3 [AC2]: exactly one rule changed — the external-dns rule, edit-only"
fi

# ---------------------------------------------------------------------------
# T4 [AC2 census + AC4]: non-regression census post-edit — packageRules 38,
#     sourceUrl-carrying 23, changelogUrl-carrying 8 (the single addition over
#     the base is the external-dns rule), fetchChangeLogs-off 1; no new
#     versioning / extractVersion key anywhere; no top-level fetchChangeLogs.
# ---------------------------------------------------------------------------
if want t4; then
  git show "$BASE_REV:$RENOVATE" > "$TMPD/base.json" \
    || fail "T4 [AC2]: cannot read renovate.json at $BASE_REV"
  python3 - "$TMPD/base.json" "$RENOVATE" <<'PY' || fail "T4: census regressed"
import json, sys
base = json.load(open(sys.argv[1]))
head = json.load(open(sys.argv[2]))
br, hr = base.get('packageRules', []), head.get('packageRules', [])
counts = {
    'packageRules': (len(hr), 38),
    'sourceUrl-carrying': (sum('sourceUrl' in r for r in hr), 23),
    'changelogUrl-carrying': (sum('changelogUrl' in r for r in hr), 8),
    'fetchChangeLogs-off': (sum(r.get('fetchChangeLogs') == 'off' for r in hr), 1),
}
bad = False
for name, (got, want) in counts.items():
    if got != want:
        print(f'{name} is {got}, expected {want}', file=sys.stderr)
        bad = True
if bad:
    sys.exit(1)
ext_idx = [i for i, r in enumerate(hr)
           if 'helm' in r.get('matchDatasources', [])
           and 'external-dns' in r.get('matchPackageNames', [])]
if not ext_idx or 'changelogUrl' not in hr[ext_idx[0]]:
    print('the external-dns rule carries no changelogUrl', file=sys.stderr)
    sys.exit(1)
base_cl = {i for i, r in enumerate(br) if 'changelogUrl' in r}
head_cl = {i for i, r in enumerate(hr) if 'changelogUrl' in r}
if head_cl - base_cl != set(ext_idx):
    print(f'changelogUrl additions are {sorted(head_cl - base_cl)}, expected '
          f'only the external-dns rule {ext_idx}', file=sys.stderr)
    sys.exit(1)
for key in ('versioning', 'extractVersion'):
    b = sum(key in r for r in br)
    h = sum(key in r for r in hr)
    if b != h:
        print(f'{key}-carrying rules moved {b} -> {h} (AC4: none appears new)',
              file=sys.stderr)
        sys.exit(1)
if 'fetchChangeLogs' in head:
    print('top-level fetchChangeLogs added (AC4: default pr already on)',
          file=sys.stderr)
    sys.exit(1)
PY
  ok "T4 [AC2/AC4]: census 38/23/8/1 holds, no new versioning/extractVersion/top-level keys"
fi

printf '%d check(s) ok\n' "$checks"