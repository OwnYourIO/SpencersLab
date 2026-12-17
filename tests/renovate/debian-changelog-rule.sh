#!/usr/bin/env bash
# AD-278 C01 contract check (2026/2026-12-ad-278-dep-debian-13-slim-8aa5a7b,
# chunks/C01.md "## Tests", AC1/AC2/AC3): renovate.json gains exactly ONE
# packageRule — the RESEARCH.md Round-1 ruled link-only changelog rule for the
# debian digest dep: {"description": <AD-278 wording>,
# "matchDatasources": ["docker"], "matchPackageNames": ["debian"],
# "changelogUrl": <dist-amd64 commits page>}. The key SET is pinned to the
# ruled four (the ruling forbids fetchChangeLogs — rule 33 already sets it off
# for the digest class — and sourceUrl, which Renovate resolves from the OCI
# annotation already); description is free prose per the AD-226 convention, so
# only its non-emptiness is pinned. Position: immediately BEFORE AD-221's
# catthehacker rule — and since AD-228's owner-owned apache/tika tail sits
# after catthehacker, catthehacker is second-to-last, not last: the insert
# goes before catthehacker, never after the tika tail.
#
# T3 also greps the six count-pin literals this chunk re-pins 48->49
# (pair-whole law, AD-214/AD-221/AD-226 lineage): a future rule landing
# without a re-pin reds here and in renovate.json's own length check, not
# only inside the five suites.
#
# T4 proves the insert is the ONLY move: every rule before base's
# catthehacker is byte-identical, and catthehacker plus the owner-owned tika
# tail shift (not rewrite) — the external-dns merge-base diff-leg pattern,
# since 40+ embedded literals are impractical and the merge-base range is
# this suite family's established base read.
#
# State: designed-RED at the original test-write (no debian rule, pins read
# 41); green on the rebased branch where C01 has landed (49 rules).
#
# Prerequisites: none beyond git + python3.
#
# Usage (from the repo root):
#   bash tests/renovate/debian-changelog-rule.sh          # T1..T4
#   bash tests/renovate/debian-changelog-rule.sh T2       # subset
# Env: DIFF_RANGE=<range>  git diff base (default: the branch's fork point on
#      origin/main — local main can lag the rebase; only renovate.json is
#      diffed, so later chunks on the branch do not perturb the range)
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

RENOVATE="renovate.json"
EXPECTED_RULES=49
CHANGELOG_URL="https://github.com/debuerreotype/docker-debian-artifacts/commits/dist-amd64"
TMPD=$(mktemp -d "${TMPDIR:-/tmp}/ad278-c01-XXXXXX")
trap 'rm -rf "$TMPD"' EXIT
DIFF_RANGE="${DIFF_RANGE:-$(git merge-base origin/main HEAD 2>/dev/null || git merge-base main HEAD)..HEAD}"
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
# T1 [AC1]: renovate.json parses; exactly one packageRule matches
#    matchDatasources ["docker"] AND matchPackageNames ["debian"]; its key
#    set is exactly the RESEARCH-ruled four and changelogUrl is the ruled
#    dist-amd64 commits page — no speculative extras (fetchChangeLogs would
#    be a no-op dead key over rule 33; sourceUrl is annotation-resolved).
# ---------------------------------------------------------------------------
if want t1; then
  python3 -m json.tool "$RENOVATE" > /dev/null \
    || fail "T1 [AC1]: python3 -m json.tool $RENOVATE failed (invalid JSON)"
  python3 - "$RENOVATE" "$CHANGELOG_URL" <<'PY' || fail "T1 [AC1]: renovate.json must carry exactly one packageRule with matchDatasources [docker] + matchPackageNames [debian], key set exactly {description, matchDatasources, matchPackageNames, changelogUrl} (RESEARCH.md Round-1 ruling — no fetchChangeLogs/sourceUrl), changelogUrl the ruled dist-amd64 commits page"
import json, sys
cfg = json.load(open(sys.argv[1]))
want_url = sys.argv[2]
rules = cfg.get('packageRules', [])
hits = [i for i, r in enumerate(rules)
        if r.get('matchDatasources') == ['docker']
        and r.get('matchPackageNames') == ['debian']]
if len(hits) != 1:
    print(f'expected exactly 1 packageRule with matchDatasources == '
          f'["docker"] and matchPackageNames == ["debian"], found '
          f'{len(hits)} at {hits} (the AD-278 ruled rule is a single insert)',
          file=sys.stderr)
    sys.exit(1)
rule = rules[hits[0]]
if set(rule) != {'description', 'matchDatasources', 'matchPackageNames',
                 'changelogUrl'}:
    extra = sorted(set(rule) - {'description', 'matchDatasources',
                                'matchPackageNames', 'changelogUrl'})
    missing = sorted({'description', 'matchDatasources', 'matchPackageNames',
                      'changelogUrl'} - set(rule))
    print(f'ruled-rule key set differs — extra: {extra}, missing: '
          f'{missing} (the ruling forbids fetchChangeLogs/sourceUrl: '
          f'rule 33 already sets fetch off for digest class and Renovate '
          f'resolves the source URL from the OCI annotation)',
          file=sys.stderr)
    sys.exit(1)
desc = rule.get('description')
if not isinstance(desc, str) or not desc.strip():
    print(f'ruled-rule description is {desc!r}, expected a non-empty '
          f'string (AD-278 wording, repo convention)', file=sys.stderr)
    sys.exit(1)
if rule['changelogUrl'] != want_url:
    print(f'changelogUrl is {rule["changelogUrl"]!r}, expected '
          f'{want_url!r} — the dist-amd64 branch carries the update '
          f'commits; master is stale since 2024-11 (RESEARCH.md ruling)',
          file=sys.stderr)
    sys.exit(1)
PY
  ok "T1 [AC1]: exactly one docker/debian rule, ruled four-key set, dist-amd64 changelogUrl"
fi

# ---------------------------------------------------------------------------
# T2 [AC2, tail-position law]: the rule sits immediately BEFORE the
#    catthehacker rule, and catthehacker sits at len(rules)-2 — the AD-228
#    apache/tika owner-owned tail is the last entry, after it.
# ---------------------------------------------------------------------------
if want t2; then
  python3 - "$RENOVATE" <<'PY' || fail "T2 [tail-position law]: the AD-278 rule must sit immediately BEFORE the catthehacker rule, and catthehacker at index len(rules)-2 with the AD-228 tika tail (owner-owned) last after it"
import json, sys
cfg = json.load(open(sys.argv[1]))
rules = cfg.get('packageRules', [])
deb = [i for i, r in enumerate(rules)
       if r.get('matchDatasources') == ['docker']
       and r.get('matchPackageNames') == ['debian']]
cat = [i for i, r in enumerate(rules) if 'catthehacker' in json.dumps(r)]
if len(deb) != 1:
    print(f'expected exactly 1 docker/debian packageRule to locate, '
          f'found {len(deb)}', file=sys.stderr)
    sys.exit(1)
if len(cat) != 1:
    print(f'expected exactly 1 catthehacker packageRule, found {len(cat)}',
          file=sys.stderr)
    sys.exit(1)
if cat[0] != len(rules) - 2:
    print(f'catthehacker rule sits at index {cat[0]} of {len(rules)}, '
          f'expected {len(rules) - 2} — the AD-228 apache/tika tail is '
          f'owner-owned and stays the last entry, after catthehacker',
          file=sys.stderr)
    sys.exit(1)
if deb[0] != cat[0] - 1:
    print(f'docker/debian rule sits at index {deb[0]}, expected '
          f'{cat[0] - 1} — immediately before the catthehacker rule '
          f'(AD-278 inserts before catthehacker, never after the tika '
          f'tail)', file=sys.stderr)
    sys.exit(1)
PY
  ok "T2 [tail law]: debian rule immediately before catthehacker; tika tail last after it"
fi

# ---------------------------------------------------------------------------
# T3 [AC3]: renovate.json carries exactly 49 packageRules, each of the six
#    count-pin literals reads 49, and each of the six files names the AD-278
#    arrival in its message (AD-226 convention: extend, never rewrite).
# ---------------------------------------------------------------------------
if want t3; then
  python3 - "$RENOVATE" "$EXPECTED_RULES" <<'PY' || fail "T3 [AC3]: renovate.json packageRules total must be $EXPECTED_RULES (48 at base + the AD-278 debian changelog rule)"
import json, sys
cfg = json.load(open(sys.argv[1]))
expected = int(sys.argv[2])
rules = cfg.get('packageRules', [])
if len(rules) != expected:
    print(f'packageRules has {len(rules)} entries, expected {expected} '
          f'(the AD-278 debian rule brings 48 to {expected})',
          file=sys.stderr)
    sys.exit(1)
PY
  for pin in \
    "tests/services/forgejo-renovate.sh:len(rules) == $EXPECTED_RULES" \
    "tests/renovate/chart-yaml-legs.sh:rules.length !== $EXPECTED_RULES" \
    "tests/renovate/forgejo-move-config.sh:len(rules) == $EXPECTED_RULES" \
    "tests/renovate/services-values-pins.sh:len(rules) == $EXPECTED_RULES" \
    "tests/renovate/kubernetes-mcp-version-floor.sh:len(rules) != $EXPECTED_RULES" \
    "tests/renovate/github-runners-hold-rule.sh:EXPECTED_RULES=$EXPECTED_RULES"
  do
    file="${pin%%:*}"; literal="${pin#*:}"
    grep -qF "$literal" "$file" \
      || fail "T3 [AC3]: $file count pin does not read '$literal' — the AD-278 re-pin to $EXPECTED_RULES is missing (pair-whole law)"
    grep -q "AD-278" "$file" \
      || fail "T3 [AC3]: $file re-pin message does not name the AD-278 arrival (AD-226 convention: extend, never rewrite history)"
  done
  ok "T3 [AC3]: packageRules total is $EXPECTED_RULES and all six count pins read $EXPECTED_RULES, each naming AD-278"
fi

# ---------------------------------------------------------------------------
# T4 [AC2 diff-leg]: the insert is the ONLY move — base and head each parse;
#    head carries exactly one more rule than base; every rule before base's
#    catthehacker is byte-identical (indices 0-45 at the current rebased
#    base); and catthehacker plus the tika tail shift unchanged behind the
#    insert, which lands at base's catthehacker slot (index 46) as the
#    docker/debian rule.
# ---------------------------------------------------------------------------
if want t4; then
  git show "$BASE_REV:$RENOVATE" > "$TMPD/base.json" \
    || fail "T4 [AC2]: cannot read renovate.json at $BASE_REV"
  python3 - "$TMPD/base.json" "$RENOVATE" <<'PY' || fail "T4 [AC2]: the AD-278 insert moved or rewrote a pinned rule — everything before base's catthehacker must be byte-identical and catthehacker plus the tika tail must shift unchanged"
import json, sys
base = json.load(open(sys.argv[1]))
head = json.load(open(sys.argv[2]))
br, hr = base.get('packageRules', []), head.get('packageRules', [])
if len(hr) != len(br) + 1:
    print(f'packageRules count moved {len(br)} -> {len(hr)}; the AD-278 '
          f'chunk is a single-rule insert (one addition)', file=sys.stderr)
    sys.exit(1)
cat = [i for i, r in enumerate(br) if 'catthehacker' in json.dumps(r)]
if len(cat) != 1:
    print(f'expected exactly 1 catthehacker packageRule in the base, '
          f'found {len(cat)}', file=sys.stderr)
    sys.exit(1)
c = cat[0]
moved = [i for i in range(c) if br[i] != hr[i]]
if moved:
    print(f'rules at indices {moved} differ from base — everything before '
          f'the insert slot must stay byte-identical (single-hunk insert '
          f'law)', file=sys.stderr)
    sys.exit(1)
if hr[c + 1:] != br[c:]:
    print('the rules behind the insert (catthehacker + the owner-owned '
          'tika tail) were rewritten instead of shifted unchanged',
          file=sys.stderr)
    sys.exit(1)
new = hr[c]
if not (new.get('matchDatasources') == ['docker']
        and new.get('matchPackageNames') == ['debian']):
    print(f'index {c} is not the docker/debian rule: {sorted(new)}',
          file=sys.stderr)
    sys.exit(1)
PY
  ok "T4 [AC2]: single-rule insert — prefix byte-identical, catthehacker+tika tail shifted unchanged, insert slot is the debian rule"
fi

printf '%d check(s) ok\n' "$checks"