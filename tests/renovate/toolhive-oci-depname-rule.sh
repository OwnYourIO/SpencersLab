#!/usr/bin/env bash
# AD-230 C01 contract check (2026/2026-12-ad-230-dep-toolhive-operator-v0-79-1,
# chunks/C01.md "## Tests"): the toolhive sourceUrl packageRule must key its
# matcher on matchDepNames, not matchPackageNames. Renovate files the OCI helm
# chart deps (oci://ghcr.io/stacklok/toolhive/...) under the docker datasource
# with depName = chart name and packageName = the full ghcr path, so a
# matchPackageNames rule can never fire for them (proven with
# global-renovate test_package_rules faithful matchers, 2026-12-14).
#
# The rule is located by its sourceUrl (the stacklok URL is unique to it), so
# the shape pins do not depend on array order or the rule's slot.
#
# Designed-RED at test-write: the pre-fix rule carries matchPackageNames and
# no matchDepNames (T3 reddens; T1/T2 pass). Green after C01's in-place edit.
# The packageRules count pin (39) stays with tests/services/forgejo-renovate.sh
# t8 — C01 edits one rule in place, the count does not move, and this file
# deliberately does not duplicate that pin.
#
# Prerequisites: none beyond git + python3.
#
# Usage (from the repo root):
#   bash tests/renovate/toolhive-oci-depname-rule.sh        # T1..T6
#   bash tests/renovate/toolhive-oci-depname-rule.sh T3     # subset
#   RENOVATE_CONFIG=<file> bash tests/renovate/toolhive-oci-depname-rule.sh
#     # the tests/renovate/* override convention (forgejo-renovate.sh t8):
#     # run the shape pins against a simulated final config
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

RENOVATE="${RENOVATE_CONFIG:-renovate.json}"
SOURCE_URL="https://github.com/stacklok/toolhive"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for t in 1 2 3 4 5 6; do WANT["t$t"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-6]$ ]] || fail "unknown check id '$a' (expected T1..T6)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Shared locator: load the config and export the single toolhive rule as
# RULE_JSON, or fail. Every leg re-runs it — the checks stay independently
# runnable. The rule rides an env var, not a pipe: the check bodies are
# heredoc scripts, and a heredoc would clobber the piped stdin.
locate_rule() {
  RULE_JSON=$(python3 - "$RENOVATE" "$SOURCE_URL" <<'PY'
import json, sys

cfg = json.load(open(sys.argv[1]))
source_url = sys.argv[2]
rules = cfg.get('packageRules') or []
hits = [r for r in rules
        if isinstance(r, dict) and r.get('sourceUrl') == source_url]
if len(hits) != 1:
    print(f'expected exactly 1 packageRule with sourceUrl {source_url!r}, '
          f'found {len(hits)}', file=sys.stderr)
    sys.exit(1)
print(json.dumps(hits[0]))
PY
  ) || return 1
  export RULE_JSON
}

# ---------------------------------------------------------------------------
# T1 [AC2]: renovate.json parses as JSON.
# ---------------------------------------------------------------------------
if want t1; then
  python3 -m json.tool "$RENOVATE" > /dev/null \
    || fail "T1 [AC2]: python3 -m json.tool $RENOVATE failed (invalid JSON)"
  ok "T1 [AC2]: $RENOVATE parses"
fi

# ---------------------------------------------------------------------------
# T2 [AC1 locator]: exactly ONE rule carries the stacklok sourceUrl — the
#    locator the other legs read, and the proof no second toolhive rule
#    appeared (C01 is an in-place edit; the count pin stays with t8).
# ---------------------------------------------------------------------------
if want t2; then
  locate_rule \
    || fail "T2 [AC1]: the toolhive sourceUrl rule is missing or duplicated"
  ok "T2 [AC1]: exactly one packageRule carries sourceUrl $SOURCE_URL"
fi

# ---------------------------------------------------------------------------
# T3 [AC1a]: the rule matches by depName — matchDepNames present and exactly
#    the two chart names.
# ---------------------------------------------------------------------------
if want t3; then
  locate_rule \
    || fail "T3 [AC1]: the toolhive sourceUrl rule is missing or duplicated"
  RULE_JSON="$RULE_JSON" python3 - <<'PY' || fail "T3 [AC1]: the rule does not match by matchDepNames (pre-fix shape: matchPackageNames only)"
import json, os, sys

rule = json.loads(os.environ['RULE_JSON'])
got = rule.get('matchDepNames')
want = {'toolhive-operator', 'toolhive-operator-crds'}
if not isinstance(got, list) or set(got) != want or len(got) != len(want):
    print(f'matchDepNames is {got!r}, expected exactly {sorted(want)} '
          f'(no duplicates, no extra names)', file=sys.stderr)
    sys.exit(1)
PY
  ok "T3 [AC1]: matchDepNames is exactly toolhive-operator + toolhive-operator-crds"
fi

# ---------------------------------------------------------------------------
# T4 [AC1b]: NO matchPackageNames key — the dead matcher must be gone, not
#    kept beside matchDepNames (a kept key would re-match by packageName and
#    the pair would double-define the rule's reach).
# ---------------------------------------------------------------------------
if want t4; then
  locate_rule \
    || fail "T4 [AC1]: the toolhive sourceUrl rule is missing or duplicated"
  RULE_JSON="$RULE_JSON" python3 - <<'PY' || fail "T4 [AC1]: the rule still carries matchPackageNames"
import json, os, sys

rule = json.loads(os.environ['RULE_JSON'])
if 'matchPackageNames' in rule:
    print(f"matchPackageNames is still present: {rule['matchPackageNames']!r} "
          f'— for the OCI helm deps it matches the ghcr path and never the '
          f'chart name; C01 replaces the key, it does not keep both',
          file=sys.stderr)
    sys.exit(1)
PY
  ok "T4 [AC1]: no matchPackageNames key on the rule"
fi

# ---------------------------------------------------------------------------
# T5 [AC1c]: matchDatasources and sourceUrl unchanged — C01 swaps one
#    matcher key; the datasource scope (OCI helm charts file under docker)
#    and the upstream URL ride along untouched.
# ---------------------------------------------------------------------------
if want t5; then
  locate_rule \
    || fail "T5 [AC1]: the toolhive sourceUrl rule is missing or duplicated"
  RULE_JSON="$RULE_JSON" SOURCE_URL="$SOURCE_URL" python3 - <<'PY' || fail "T5 [AC1]: matchDatasources or sourceUrl moved"
import json, os, sys

rule = json.loads(os.environ['RULE_JSON'])
source_url = os.environ['SOURCE_URL']
if rule.get('matchDatasources') != ['docker']:
    print(f"matchDatasources is {rule.get('matchDatasources')!r}, expected "
          f"['docker'] — Renovate files the OCI helm charts under the docker "
          f'datasource (helmv3/oci.ts getOciChartDep); a "helm" entry would '
          f'be dead config', file=sys.stderr)
    sys.exit(1)
if rule.get('sourceUrl') != source_url:
    print(f"sourceUrl is {rule.get('sourceUrl')!r}, expected {source_url!r}",
          file=sys.stderr)
    sys.exit(1)
PY
  ok "T5 [AC1]: matchDatasources is ['docker'] and sourceUrl unchanged"
fi

# ---------------------------------------------------------------------------
# T6 [AC1 description clause]: the rule's description states WHY the key is
#    matchDepNames — names both matcher keys, so the rationale cannot be
#    silently dropped by a future edit back to the dead shape.
# ---------------------------------------------------------------------------
if want t6; then
  locate_rule \
    || fail "T6 [AC1]: the toolhive sourceUrl rule is missing or duplicated"
  RULE_JSON="$RULE_JSON" python3 - <<'PY' || fail "T6 [AC1]: the description does not carry the depName rationale"
import json, os, sys

rule = json.loads(os.environ['RULE_JSON'])
desc = str(rule.get('description') or '')
for token in ('matchDepNames', 'packageName'):
    if token not in desc:
        print(f'description does not mention {token!r} — the rationale clause '
              f'(OCI helm deps carry depName = chart name, packageName = ghcr '
              f'path, and matchPackageNames matches packageName) must survive '
              f'in the rule text', file=sys.stderr)
        sys.exit(1)
PY
  ok "T6 [AC1]: description carries the depName-vs-packageName rationale"
fi

printf 'PASS: toolhive-oci-depname-rule checks (%d ok)\n' "$checks"