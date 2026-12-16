#!/usr/bin/env bash
# AD-240 C01 contract check (2026/2026-12-ad-240-dep-docker-v29-10-2,
# chunks/C01.md "## Tests"): renovate.json gains exactly ONE packageRule for
# the bare `docker` docker-datasource dep (forgejo-runner dind sidecar,
# docker.io/library/docker). RESEARCH.md Round 1.5 verdict: the served image
# carries NO OCI source label (config Labels:null) and Renovate's curated
# source-urls map has no docker entry, so nothing resolves; moby GitHub
# Releases are the only viable source and the tag family (docker-v29.10.2 vs
# dep 29.10.2-dind) matches none of the four 45.28.5 matcher paths — link-only
# ceiling, so the ruled shape is sourceUrl + link-only changelogUrl and NEVER
# extractVersion/versioning (AD-207 vanished-PR lesson; AC1: no extra keys).
# Position: the tail trio docker → hold → catthehacker. The tail-position
# law pins only catthehacker LAST, and github-runners-hold-rule.sh T2 pins
# the hold rule at cat-1, so the docker rule takes the cat-2 slot (index
# 42 at the 45-rule base; the plan's "index 40" wording predates the
# simulation that exposed the two adjacency laws colliding on one slot —
# coord records that note, the tests own the ordering).
#
# T3 also greps the six count-pin surfaces this wave re-pins pair-whole
# (AD-214/AD-221/AD-226 lesson): a future rule landing without a re-pin reds
# here and in renovate.json's own length check, not only inside the suites.
#
# Designed-RED at test-write: the rule does not exist yet, so T1/T2 fail and
# T3 reads 41, not 42.
#
# Prerequisites: none beyond git + python3 + grep.
#
# Usage (from the repo root):
#   bash tests/renovate/docker-changelog-rule.sh        # T1..T3
#   bash tests/renovate/docker-changelog-rule.sh T2     # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

RENOVATE="renovate.json"
EXPECTED_RULES=46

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
# T1 [AC1]: renovate.json parses; exactly one packageRule matches the bare
#    docker dep (matchDatasources ["docker"] + matchPackageNames ["docker"])
#    and carries the ruled keys with the ruled values — the key set is pinned
#    exactly, so a versioning/extractVersion/allowedVersions field reds here.
#    The description must state the label-ABSENCE fact (RESEARCH.md Round
#    1.1: no OCI source label on the served image — not a wrong-repo label).
# ---------------------------------------------------------------------------
if want t1; then
  python3 -m json.tool "$RENOVATE" > /dev/null \
    || fail "T1 [AC1]: python3 -m json.tool $RENOVATE failed (invalid JSON)"
  python3 - "$RENOVATE" <<'PY' || fail "T1 [AC1]: the AD-240 docker changelog-source rule is missing or deviates from the RESEARCH.md Round 1.5 ruled shape"
import json, re, sys
cfg = json.load(open(sys.argv[1]))
rules = cfg.get('packageRules', [])
hits = [i for i, r in enumerate(rules)
        if r.get('matchDatasources') == ['docker']
        and r.get('matchPackageNames') == ['docker']]
if len(hits) != 1:
    print(f'expected exactly 1 packageRule with matchDatasources == '
          f'["docker"] and matchPackageNames == ["docker"] (the bare docker '
          f'dep), found {len(hits)} at {hits}', file=sys.stderr)
    sys.exit(1)
rule = rules[hits[0]]
if set(rule) != {'description', 'matchDatasources', 'matchPackageNames',
                 'sourceUrl', 'changelogUrl'}:
    print(f'rule key set is {sorted(rule)}, expected exactly '
          f'[changelogUrl, description, matchDatasources, matchPackageNames, '
          f'sourceUrl] — AC1 forbids versioning/extractVersion/'
          f'allowedVersions or any other extra key (AD-207 vanished-PR '
          f'lesson)', file=sys.stderr)
    sys.exit(1)
want = {'sourceUrl': 'https://github.com/docker/docker',
        'changelogUrl': 'https://github.com/docker/docker/releases'}
for key, value in want.items():
    if rule[key] != value:
        print(f'rule {key} is {rule[key]!r}, expected {value!r}',
              file=sys.stderr)
        sys.exit(1)
desc = rule.get('description', '')
if not desc.strip():
    print('description is empty', file=sys.stderr)
    sys.exit(1)
if re.search(r'AD-\d+|cf-\d+|\bC0\d\b', desc):
    print(f'description cites ticket/chunk ids: {desc!r}', file=sys.stderr)
    sys.exit(1)
if ('label' not in desc.lower()
        or not re.search(r'\b(no|absent|missing|zero|none|null)\b', desc, re.I)):
    print(f'description must state the label-ABSENCE fact (the served image '
          f'carries no OCI source label — RESEARCH.md Round 1.1), got '
          f'{desc!r}', file=sys.stderr)
    sys.exit(1)
PY
  ok "T1 [AC1]: exactly one bare-docker rule, ruled five-key shape + label-absence description"
fi

# ---------------------------------------------------------------------------
# T2 [AC2, tail-position law]: the tail trio reads docker → github-runners
#    hold → catthehacker — catthehacker stays the LAST entry and the docker
#    rule sits immediately BEFORE the hold rule, which github-runners-
#    hold-rule.sh T2 pins at cat-1. Appending after catthehacker, or taking
#    the hold rule's cat-1 slot, would redden a neighbouring contract.
# ---------------------------------------------------------------------------
if want t2; then
  python3 - "$RENOVATE" <<'PY' || fail "T2 [tail-position law]: the tail must read docker → github-runners hold → catthehacker — docker immediately before the hold rule, the hold rule at cat-1, catthehacker last"
import json, sys
cfg = json.load(open(sys.argv[1]))
rules = cfg.get('packageRules', [])
docker = [i for i, r in enumerate(rules)
          if r.get('matchDatasources') == ['docker']
          and r.get('matchPackageNames') == ['docker']]
hold = [i for i, r in enumerate(rules)
        if r.get('matchDatasources') == ['github-runners']]
cat = [i for i, r in enumerate(rules) if 'catthehacker' in json.dumps(r)]
if len(docker) != 1:
    print(f'expected exactly 1 docker changelog-source rule to locate, '
          f'found {len(docker)}', file=sys.stderr)
    sys.exit(1)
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
          f'{cat[0] - 1} — github-runners-hold-rule.sh T2 pins it '
          f'immediately before catthehacker, so the docker rule cannot '
          f'take that slot', file=sys.stderr)
    sys.exit(1)
if docker[0] != hold[0] - 1:
    print(f'docker rule sits at index {docker[0]}, expected {hold[0] - 1} '
          f'— immediately before the github-runners hold rule (the only '
          f'free tail slot: cat-1 is the hold rule\'s)', file=sys.stderr)
    sys.exit(1)
PY
  ok "T2 [tail law]: tail reads docker → hold → catthehacker; catthehacker last"
fi

# ---------------------------------------------------------------------------
# T3 [AC3]: renovate.json carries exactly 42 packageRules, and each of the
#    six count-pin surfaces reads 42 — the pair-whole law re-pins them in
#    the same commit as the rule, and this sweep keeps a stale 41 anywhere
#    (five count legs + github-runners-hold-rule.sh's EXPECTED_RULES) from
#    passing silently.
# ---------------------------------------------------------------------------
if want t3; then
  python3 - "$RENOVATE" "$EXPECTED_RULES" <<'PY' || fail "T3 [AC3]: renovate.json packageRules total must be $EXPECTED_RULES (45 at base + the AD-240 docker changelog-source rule)"
import json, sys
cfg = json.load(open(sys.argv[1]))
expected = int(sys.argv[2])
rules = cfg.get('packageRules', [])
if len(rules) != expected:
    print(f'packageRules has {len(rules)} entries, expected {expected} '
          f'(the AD-240 docker rule brings 45 to {expected})',
          file=sys.stderr)
    sys.exit(1)
PY
  # Per-suite pin literals (verified at base a17d59505): three python
  # `len(rules) ==`, one JS `rules.length !==`, one python `len(rules) !=`,
  # plus github-runners-hold-rule.sh's EXPECTED_RULES constant.
  for pin in \
    "tests/services/forgejo-renovate.sh:len(rules) == $EXPECTED_RULES" \
    "tests/renovate/forgejo-move-config.sh:len(rules) == $EXPECTED_RULES" \
    "tests/renovate/services-values-pins.sh:len(rules) == $EXPECTED_RULES" \
    "tests/renovate/chart-yaml-legs.sh:rules.length !== $EXPECTED_RULES" \
    "tests/renovate/kubernetes-mcp-version-floor.sh:len(rules) != $EXPECTED_RULES" \
    "tests/renovate/github-runners-hold-rule.sh:EXPECTED_RULES=$EXPECTED_RULES"
  do
    file="${pin%%:*}"; literal="${pin#*:}"
    grep -qF "$literal" "$file" \
      || fail "T3 [AC3]: $file count pin does not read '$literal' — the AD-240 re-pin to $EXPECTED_RULES is missing (pair-whole law)"
  done
  ok "T3 [AC3]: packageRules total is $EXPECTED_RULES and all six count surfaces read $EXPECTED_RULES"
fi

printf '%d check(s) ok\n' "$checks"