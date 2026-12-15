#!/usr/bin/env bash
# cf-221 C02 contract check (2026/2026-12-cf-221-dep-ubuntu-act-24-04,
# chunks/C02.md "## Tests", AC 1): renovate.json gains exactly ONE
# packageRule — the AD-221 link-only changelogUrl rule for
# ghcr.io/catthehacker/ubuntu — appended at the END of packageRules (the
# .agents/** kill-switch ordering law: release-notes-field rules sit after
# the kill-switch, and earlier rules keep the slots the byte-identity and
# count pins rely on). The rule's whole shape is pinned to the RESEARCH.md
# / chunk snippet so a future edit that drops the link-only shape (a
# fetchChangeLogs or sourceUrl field, a rewritten URL, a reordered array)
# reds out here.
#
# The full-suite legs (the three count pins 34 -> 37 and the census-shape
# re-pin) are the EXISTING tests/renovate scripts, re-run by review; this
# file adds only the rule-shape leg the chunk's Tests section asks for.
#
# Designed-RED at test-write: the rule does not exist yet (T2/T3 fail; T1
# passes — renovate.json is valid JSON at the base sha).
#
# Prerequisites: none beyond git + python3.
#
# Usage (from the repo root):
#   bash tests/renovate/catthehacker-changelog-url-rule.sh        # T1..T3
#   bash tests/renovate/catthehacker-changelog-url-rule.sh T2     # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

RENOVATE="renovate.json"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for t in 1 2 3; do WANT["t$t"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-3]$ ]] || fail "unknown check id '$a' (expected T1..T3)"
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
# T2 [AC1 shape]: exactly one catthehacker packageRule, and it IS the last
#    packageRules entry — end-append keeps the earlier rules' slots (the
#    kill-switch ordering law) and the byte-identity pins quiet.
# ---------------------------------------------------------------------------
if want t2; then
  python3 - "$RENOVATE" <<'PY' || fail "T2 [AC1]: the AD-221 changelogUrl rule is missing, duplicated, or not the last entry"
import json, sys
cfg = json.load(open(sys.argv[1]))
rules = cfg.get('packageRules', [])
hits = [i for i, r in enumerate(rules)
        if 'catthehacker' in json.dumps(r)]
if len(hits) != 1:
    print(f'expected exactly 1 catthehacker packageRule, found {len(hits)} at {hits}',
          file=sys.stderr)
    sys.exit(1)
if hits[0] != len(rules) - 1:
    print(f'catthehacker rule sits at index {hits[0]} of {len(rules)}, '
          f'expected the last entry (index {len(rules) - 1}) — the '
          f'.agents/** kill-switch ordering law appends at the END',
          file=sys.stderr)
    sys.exit(1)
PY
  ok "T2 [AC1]: exactly one catthehacker rule, appended at the end of packageRules"
fi

# ---------------------------------------------------------------------------
# T3 [AC1 shape]: the rule equals the verified snippet — matchers, the
#    commit-history changelogUrl, and no fetchChangeLogs/sourceUrl fields
#    (link-only by design; the digest-class rule owns the fetch side).
# ---------------------------------------------------------------------------
if want t3; then
  python3 - "$RENOVATE" <<'PY' || fail "T3 [AC1]: the catthehacker rule deviates from the RESEARCH.md snippet"
import json, sys
cfg = json.load(open(sys.argv[1]))
rules = cfg.get('packageRules', [])
hits = [r for r in rules if 'catthehacker' in json.dumps(r)]
if len(hits) != 1:
    print(f'expected exactly 1 catthehacker packageRule, found {len(hits)}',
          file=sys.stderr)
    sys.exit(1)
expected = {
    'description': (
        'AD-221: catthehacker/ubuntu act images carry a malformed OCI source '
        'label (github.com/catthehacker/catthehacker/docker_images, 404 — '
        'upstream workflow bug: IMAGE_LABEL_REPO=${{ github.repository }} '
        'doubles the owner) and Renovate\'s curated source-urls list has no '
        'entry; the upstream repo publishes zero releases/tags and no '
        'CHANGELOG, and digest-only updates change no version, so embedded '
        'notes are unreachable. Link the upstream commit history (the de '
        'facto changelog, weekly scheduled rebuilds) link-only — zero lookup '
        'impact.'),
    'matchDatasources': ['docker'],
    'matchPackageNames': ['ghcr.io/catthehacker/ubuntu'],
    'changelogUrl': 'https://github.com/catthehacker/docker_images/commits/master',
}
rule = hits[0]
if rule != expected:
    extra = set(rule) - set(expected)
    missing = set(expected) - set(rule)
    if extra or missing:
        print(f'rule key set differs — extra: {sorted(extra)}, '
              f'missing: {sorted(missing)} (link-only shape forbids '
              f'fetchChangeLogs/sourceUrl)', file=sys.stderr)
    else:
        for key in expected:
            if rule[key] != expected[key]:
                print(f'rule {key} is {rule[key]!r}, '
                      f'expected {expected[key]!r}', file=sys.stderr)
    sys.exit(1)
PY
  ok "T3 [AC1]: the rule matches the verified snippet exactly (link-only)"
fi

printf '%d check(s) ok\n' "$checks"