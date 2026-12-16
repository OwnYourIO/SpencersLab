#!/usr/bin/env bash
# AD-234 C02 contract suite (2026-12-dep-ad-234-dep-srsolutions-ilias-docker-tag-v11-6,
# chunks/C02.md "## Tests", AC1-AC3). C02 is CONDITIONAL: it runs only when
# RESEARCH.md Round 1's trigger fires (it does — coord recorded FIRES in
# DECISIONS.md); if the coord defers C02 instead, this suite never gates.
#
# The contract: a standing-policy packageRule points Renovate's changelog
# fetcher at the ILIAS upstream (RESEARCH.md Round 1: the image's build repo
# publishes no releases; ILIAS-eLearning releases are what the Dockerfile
# downloads from, and v11.x tags match the stripped docker version), shaped
# sourceUrl-only — no changelogUrl (redundant when embedding works, AD-214),
# no versioning/extractVersion (docker versioning already strips the suffix,
# AD-207 warning) — and the AD-214 pair-whole law: the count re-pin rides the
# same wave as the rule, or that suite reds (post-rebase onto AD-250's golang
# rule the figures are 42→43 and the census sourceUrl carrier 24→25).
#
# Designed-RED at test-write: no ilias rule exists yet and the count pin still
# reads 41; T1-T3 redden until dev lands C02. T5 is a green-today regression
# guard (the census suite passes at 43 post-rebase).
#
# Timing: T4 evaluates C02's OWN commits over merge-base(main,HEAD)..HEAD by
# default; C01 lands its ticket-folder draft first on the same branch, so set
# DIFF_RANGE to C02's range (e.g. <c01-sha>..<c02-sha>) once C01 commits, or
# scope the diff leg reads the whole branch (plans/tests excluded, so C01's
# draft stays out of it either way).
#
# validate_config (AC1's live leg) is an MCP call (global-renovate, inline
# configContent — never configPath, the AD-214 isolated-filesystem lesson);
# it is a dev/review Commands leg, not assertable offline — hermetic here.
#
# Usage (from the repo root):
#   bash tests/renovate/ad-234-ilias-sourceurl-rule.sh          # T1..T5
#   bash tests/renovate/ad-234-ilias-sourceurl-rule.sh T1 T3    # subset
# Env: DIFF_RANGE=<range>  git diff base for T4 (default merge-base main HEAD)
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

RENOVATE="renovate.json"
LEGS="tests/renovate/chart-yaml-legs.sh"
DIFF_RANGE="${DIFF_RANGE:-$(git merge-base main HEAD)..HEAD}"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for t in 1 2 3 4 5; do WANT["t$t"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-5]$ ]] || fail "unknown check id '$a' (expected T1..T5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# ---------------------------------------------------------------------------
# T1 [AC3 shape]: exactly one srsolutions/ilias rule, standing-policy shape —
# docker scope, sourceUrl the ILIAS upstream, no changelogUrl, no versioning,
# no extractVersion, non-empty description, inside the release-notes tail
# (behind the .agents/** kill-switch).
# ---------------------------------------------------------------------------
if want t1; then
  python3 - "$RENOVATE" <<'PY' || fail "T1 [AC3]: the srsolutions/ilias packageRule is missing or malformed"
import json, sys
cfg = json.load(open(sys.argv[1]))
rules = cfg.get('packageRules', [])
kill = next((i for i, r in enumerate(rules)
             if '.agents/**' in (r.get('matchFileNames') or [])), -1)
hits = [i for i, r in enumerate(rules)
        if 'srsolutions/ilias' in (r.get('matchPackageNames') or [])]
if len(hits) != 1:
    print(f'{len(hits)} packageRules match srsolutions/ilias, expected exactly 1',
          file=sys.stderr); sys.exit(1)
r = rules[hits[0]]
problems = []
if r.get('matchDatasources') != ['docker']:
    problems.append(f"matchDatasources is {r.get('matchDatasources')!r}, expected ['docker']")
if r.get('sourceUrl') != 'https://github.com/ILIAS-eLearning/ILIAS':
    problems.append(f"sourceUrl is {r.get('sourceUrl')!r}, expected 'https://github.com/ILIAS-eLearning/ILIAS'")
if 'changelogUrl' in r:
    problems.append('carries changelogUrl — redundant when embedding works (AD-214)')
if 'versioning' in r:
    problems.append('carries versioning — docker versioning already strips the -php8.4-apache suffix')
if 'extractVersion' in r:
    problems.append('carries extractVersion — AD-207: it can delete the update PR')
if not (isinstance(r.get('description'), str) and r['description'].strip()):
    problems.append('carries no description — every rule in this file has one')
if hits[0] <= kill:
    problems.append(f'rule sits at index {hits[0]}, ahead of the .agents/** kill-switch at {kill} — release-notes rules form the tail')
if problems:
    for p in problems: print(p, file=sys.stderr)
    sys.exit(1)
PY
  ok "T1 [AC3]: the ilias rule is sourceUrl-only, docker-scoped, described, tail-placed"
fi

# ---------------------------------------------------------------------------
# T2 [AC2]: the rule count is old + 1 — 42 packageRules (41 at planning time,
# RESEARCH.md source [17]); re-pinned 43→44 when the AD-240 docker changelog-source
# rule landed pair-whole (AD-234 C02 re-pin was 42→43); 45→46 after AD-248's
# erpnext + AD-228's tika landed on main.
# ---------------------------------------------------------------------------
if want t2; then
  count=$(python3 -c "import json,sys; print(len(json.load(open(sys.argv[1])).get('packageRules', [])))" "$RENOVATE")
  [ "$count" -eq 46 ] \
    || fail "T2 [AC2]: $RENOVATE has $count packageRules, expected 46 (the 45 pinned at post-rebase main — AD-248's erpnext + AD-228's tika among them — + the AD-240 docker changelog-source rule, AD-214 pair-whole law)"
  ok "T2 [AC2]: packageRules count is 46"
fi

# ---------------------------------------------------------------------------
# T3 [AC2, pair-whole]: the count-pin re-pin landed — chart-yaml-legs.sh pins
# the current count, never a stale one, or that suite reds against the new config.
# ---------------------------------------------------------------------------
if want t3; then
  grep -q 'rules\.length !== 45' "$LEGS" \
    && fail "T3 [AC2]: $LEGS still pins 45 — the AD-240 re-pin to 46 must ride the same wave (AD-214 pair-whole law)"
  grep -q 'rules\.length !== 46' "$LEGS" \
    || fail "T3 [AC2]: $LEGS carries no 'rules.length !== 46' count pin"
  ok "T3 [AC2]: the count pin reads 46"
fi

# ---------------------------------------------------------------------------
# T4 [AC3]: scope — outside plans/tests the diff range touches only
# renovate.json, and the renovate.json diff adds/removes no versioning or
# extractVersion line (the new rule carries neither; no other rule moves).
# ---------------------------------------------------------------------------
if want t4; then
  files=$(git diff --name-only "$DIFF_RANGE" \
    | grep -vE '^(\.agents/plans/|tests/)' || true)
  [ -z "$files" ] || [ "$files" = "$RENOVATE" ] \
    || fail "T4 [AC3]: diff range $DIFF_RANGE touches files outside C02 scope: $(echo "$files" | tr '\n' ' ')"
  if git diff "$DIFF_RANGE" -- "$RENOVATE" | grep -qE '^[+-].*("versioning"|"extractVersion")'; then
    fail "T4 [AC3]: the renovate.json diff moves a versioning/extractVersion line (AD-207 warning class)"
  fi
  ok "T4 [AC3]: diff scope is renovate.json-only, no versioning/extractVersion change"
fi

# ---------------------------------------------------------------------------
# T5 [AC2]: the census suite is green — chart-yaml-legs.sh passes at the
# re-pinned config (hermetic: node-only, its own count/shape pins included).
# ---------------------------------------------------------------------------
if want t5; then
  out=$(mktemp "${TMPDIR:-/tmp}/ad-234-legs.XXXXXX")
  if ! bash "$LEGS" > "$out" 2>&1; then
    fail "T5 [AC2]: $LEGS exited non-zero: $(tail -3 "$out" | tr '\n' ' ')"
  fi
  rm -f "$out"
  ok "T5 [AC2]: the census suite passes at the re-pinned config"
fi

printf '%d check(s) ok\n' "$checks"