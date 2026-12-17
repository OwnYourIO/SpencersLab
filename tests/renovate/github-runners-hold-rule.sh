#!/usr/bin/env bash
# AD-226 C01 contract check (2026/2026-12-dep-ad-226-dep-ubuntu-v26,
# chunks/C01.md "## Tests", AC1/AC2/AC3): renovate.json gains exactly ONE
# packageRule — the ruled github-runners hold (OQ-1 YES; cilium /
# openstack-k8s-operators-ci precedent): the .forgejo `runs-on:` labels are
# Forgejo runner-routing labels (pool: charts/forgejo-runner/values.yaml),
# not GitHub-hosted runner selectors, so PR #80's "ubuntu to v26" bump is a
# misfire and the github-runners datasource must stay disabled. Shape:
# {"description": <AD-226 wording>, "matchDatasources": ["github-runners"],
# "enabled": false}. The description is free prose (plan Q1: the pins key on
# the matcher/enabled shape), so the key SET is pinned instead — a
# matchManagers/versioning/sourceUrl/changelogUrl field on this rule deviates
# from the ruled shape. Position: index 44 (AD-280 inserted the busybox
# changelogUrl rule at index 43 immediately before the hold, busybox==hold-1),
# immediately BEFORE AD-221's catthehacker rule — appending after it would
# redden catthehacker-changelog-url-rule.sh T2 (tail-position law). AD-228's
# apache/tika rule (owner-owned) now sits after catthehacker, so T2's
# cat-thehacker-last half is a sanctioned pre-existing red on main; T3 is the
# load-bearing pin here. AD-278's debian changelogUrl rule now sits between
# the hold and catthehacker (index 46, after AD-279's gpt-researcher rule),
# reddening T2's adjacency half by the ruled insert's design — the plan
# scopes this suite's run to the T3 leg.
#
# T3 also greps the five count-pin literals this wave re-pins (pair-whole
# law, AD-214/AD-221 lesson): a future rule landing without a re-pin reds
# here and in renovate.json's own length check, not only inside the five
# suites.
#
# Designed-RED at test-write: the hold rule does not exist yet (T1/T2 fail —
# zero github-runners rules) and the pins read 38/39, not 40 (T3 fails).
#
# Prerequisites: none beyond git + python3 + grep.
#
# Usage (from the repo root):
#   bash tests/renovate/github-runners-hold-rule.sh        # T1..T3
#   bash tests/renovate/github-runners-hold-rule.sh T2     # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

RENOVATE="renovate.json"
EXPECTED_RULES=49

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
# T1 [AC1]: renovate.json parses; exactly one packageRule carries
#    matchDatasources ["github-runners"] with enabled false and the ruled
#    three-key shape; no other rule mentions the datasource anywhere.
# ---------------------------------------------------------------------------
if want t1; then
  python3 -m json.tool "$RENOVATE" > /dev/null \
    || fail "T1 [AC1]: python3 -m json.tool $RENOVATE failed (invalid JSON)"
  python3 - "$RENOVATE" <<'PY' || fail "T1 [AC1]: renovate.json must carry exactly one packageRule shaped {description, matchDatasources: [github-runners], enabled: false} — the AD-226 hold (no matchManagers/versioning/sourceUrl/changelogUrl), and no other rule may mention github-runners"
import json, sys
cfg = json.load(open(sys.argv[1]))
rules = cfg.get('packageRules', [])
hits = [i for i, r in enumerate(rules)
        if r.get('matchDatasources') == ['github-runners']]
if len(hits) != 1:
    print(f'expected exactly 1 packageRule with matchDatasources == '
          f'["github-runners"], found {len(hits)} at {hits} (the AD-226 '
          f'ruled shape is a single github-runners hold)',
          file=sys.stderr)
    sys.exit(1)
rule = rules[hits[0]]
if set(rule) != {'description', 'matchDatasources', 'enabled'}:
    print(f'hold rule key set is {sorted(rule)}, expected exactly '
          f'[description, enabled, matchDatasources] — the ruled shape '
          f'forbids matchManagers/versioning/sourceUrl/changelogUrl on '
          f'this rule', file=sys.stderr)
    sys.exit(1)
if not isinstance(rule.get('description'), str) or not rule['description'].strip():
    print(f'hold rule description is {rule.get("description")!r}, expected '
          f'a non-empty string (AD-226 wording)', file=sys.stderr)
    sys.exit(1)
if rule['enabled'] is not False:
    print(f'hold rule enabled is {rule["enabled"]!r}, expected false — '
          f'the github-runners datasource must stay disabled',
          file=sys.stderr)
    sys.exit(1)
others = [i for i, r in enumerate(rules)
          if i != hits[0] and 'github-runners' in json.dumps(r)]
if others:
    print(f'other packageRules mention github-runners at {others} — the '
          f'hold must be the only rule touching that datasource',
          file=sys.stderr)
    sys.exit(1)
PY
  ok "T1 [AC1]: exactly one github-runners hold rule, enabled false, no other mention"
fi

# ---------------------------------------------------------------------------
# T2 [AC2, tail-position law]: the hold sits immediately BEFORE the
#    catthehacker rule and catthehacker stays the LAST entry — appending
#    after it would redden catthehacker-changelog-url-rule.sh T2.
# ---------------------------------------------------------------------------
if want t2; then
  python3 - "$RENOVATE" <<'PY' || fail "T2 [tail-position law]: the github-runners hold must sit at index len(rules)-2, immediately BEFORE the catthehacker rule, and catthehacker must remain the last entry"
import json, sys
cfg = json.load(open(sys.argv[1]))
rules = cfg.get('packageRules', [])
hold = [i for i, r in enumerate(rules)
        if r.get('matchDatasources') == ['github-runners']]
cat = [i for i, r in enumerate(rules) if 'catthehacker' in json.dumps(r)]
if len(hold) != 1:
    print(f'expected exactly 1 github-runners hold rule to locate, '
          f'found {len(hold)}', file=sys.stderr)
    sys.exit(1)
if len(cat) != 1:
    print(f'expected exactly 1 catthehacker packageRule, found {len(cat)}',
          file=sys.stderr)
    sys.exit(1)
if cat[0] != len(rules) - 1:
    print(f'catthehacker rule sits at index {cat[0]} of {len(rules)}, '
          f'expected the last entry (index {len(rules) - 1}) — the '
          f'AD-221 tail-position law keeps it last', file=sys.stderr)
    sys.exit(1)
if hold[0] != cat[0] - 1:
    print(f'github-runners hold sits at index {hold[0]}, expected '
          f'{cat[0] - 1} — immediately before the catthehacker rule '
          f'(AD-226 inserts at the tail slot, never appends after it)',
          file=sys.stderr)
    sys.exit(1)
PY
  ok "T2 [tail law]: github-runners hold immediately before catthehacker; catthehacker last"
fi

# ---------------------------------------------------------------------------
# T3 [AC3]: renovate.json carries exactly 49 packageRules, and each of the
#    five count-pin literals reads 49 — the pair-whole law re-pins them in
#    the same wave as the rule, and this grep keeps a future rule that
#    lands without a re-pin from passing here silently. (AD-226 wrote this
#    pin at 41; AD-250 C02's golang changelogUrl rule moves it to 42, AD-234 C02's
#    ilias rule to 43, AD-248's erpnext + AD-228's tika to 45, and the AD-240
#    docker changelog-source rule to 46, the AD-280 busybox changelogUrl rule
#    to 47, and the AD-279 gpt-researcher rule to 48; AD-278's debian
#    changelogUrl rule moves it to 49.)
# ---------------------------------------------------------------------------
if want t3; then
  python3 - "$RENOVATE" "$EXPECTED_RULES" <<'PY' || fail "T3 [AC3]: renovate.json packageRules total must be $EXPECTED_RULES (AD-250 C02's golang changelogUrl rule brought 41 to 42; the AD-234 srsolutions/ilias sourceUrl rule brought 42 to 43; the AD-248 erpnext rules and the AD-228 apache/tika rule bring 43 to 45, and the AD-240 docker changelog-source rule brings 45 to 46, and the AD-280 busybox changelogUrl rule brings 46 to 47, the AD-279 gpt-researcher rule brings 47 to 48, and the AD-278 debian changelogUrl rule brings 48 to $EXPECTED_RULES)"
import json, sys
cfg = json.load(open(sys.argv[1]))
expected = int(sys.argv[2])
rules = cfg.get('packageRules', [])
if len(rules) != expected:
    print(f'packageRules has {len(rules)} entries, expected {expected} '
          f'(the AD-250 golang rule brought 41 to 42; the AD-234 srsolutions/ilias sourceUrl rule brought 42 to 43; the AD-248 erpnext rules and the AD-228 apache/tika rule bring 43 to 45, and the AD-240 docker changelog-source rule brings 45 to 46, and the AD-280 busybox changelogUrl rule brings 46 to 47, the AD-279 gpt-researcher rule brings 47 to 48, and the AD-278 debian changelogUrl rule brings 48 to {expected})',
          file=sys.stderr)
    sys.exit(1)
PY
  # Per-suite pin literals (one count pin per file — verified 2026-12-14):
  # three python `len(rules) ==`, one JS `rules.length !==`, one python
  # `len(rules) !=`. The literal must read EXPECTED_RULES, so a stale 38/39
  # pin reds here with the suite named.
  for pin in \
    "tests/services/forgejo-renovate.sh:len(rules) == $EXPECTED_RULES" \
    "tests/renovate/forgejo-move-config.sh:len(rules) == $EXPECTED_RULES" \
    "tests/renovate/services-values-pins.sh:len(rules) == $EXPECTED_RULES" \
    "tests/renovate/chart-yaml-legs.sh:rules.length !== $EXPECTED_RULES" \
    "tests/renovate/kubernetes-mcp-version-floor.sh:len(rules) != $EXPECTED_RULES"
  do
    file="${pin%%:*}"; literal="${pin#*:}"
    grep -qF "$literal" "$file" \
      || fail "T3 [AC3]: $file count pin does not read '$literal' — the AD-278 re-pin to $EXPECTED_RULES is missing (AD-226 precedent: pair-whole law)"
  done
  ok "T3 [AC3]: packageRules total is $EXPECTED_RULES and all five count pins read $EXPECTED_RULES"
fi

printf '%d check(s) ok\n' "$checks"