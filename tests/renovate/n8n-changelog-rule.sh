#!/usr/bin/env bash
# AD-288 C02 contract suite (2026/2026-12-ad-288-dep-n8n-v3-7-1,
# chunks/C02.md "## Tests"): the renovate.json changelog-rule work C02 may
# land, checked on BOTH branches the Round-1 research verdict selects
# (DECISIONS: fire = standing add-without-asking policy lands the rule;
# no-fire = AD-235 no-op-with-record). Branch detection is the n8n
# packageRule's presence itself, so one script serves whichever branch
# landed:
#   fire     -> t1 [AC1] pair-whole count parity (renovate.json length vs
#               the t8 pin literal in tests/services/forgejo-renovate.sh,
#               parsed from both, compared — the pin must read
#               EXPECTED_RULES: the plan's 49->50 move on a rule addition,
#               re-pinned 50->52 by the AD-297 repair) + t2 [AC3] no
#               extractVersion/versioning on the rule or in the diff's
#               added lines (AD-207 ban: an extractVersion bridge can
#               silently drop the update PR) + t5 [AC3] + t3 [AC1]
#   no-fire  -> t4 [AC2] base..HEAD carries no diff to renovate.json or
#               tests/ (this suite excluded — it is the test stage's own
#               committed artifact, not dev work) + t5 [AC3] + t3 [AC2]
# t3 runs the named suite itself (the plan's Commands test leg) on both
# branches: it is green at 49 pre-C02 and must stay green after whatever
# branch landed, with the t8 re-pin riding the same commit on fire.
#
# The rule's KEY SET is not pinned here: C01's verdict owns the shape
# (expected changelogUrl-only per Q5/DECISIONS, but a best-guess, not a
# ruling — over-pinning would test the guess, not AC1). The suite pins
# only what the ACs bind: count parity, the extractVersion/versioning
# ban, and the no-fire no-diff law.
#
# State at test-write: designed-RED legs t1/t2 SKIP (no n8n rule at base,
# zero grep hits — no-fire posture); t3/t4/t5 are green at base and must
# STAY green — a red t3/t4/t5 after C02 means the branch laws broke.
#
# Prerequisites: git + python3.
#
# Usage (from the repo root):
#   bash tests/renovate/n8n-changelog-rule.sh          # auto branch legs
#   bash tests/renovate/n8n-changelog-rule.sh t1 t3    # subset
# Env: DIFF_RANGE=<range>  git diff base (default: the branch's fork point
#      on origin/main — local main can lag the rebase; only renovate.json,
#      tests/ and charts/n8n/ are diffed, so other chunks' ticket-folder
#      writes do not perturb the range)
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

RENOVATE="renovate.json"
SUITE="tests/services/forgejo-renovate.sh"
SELF="tests/renovate/n8n-changelog-rule.sh"
# Fire-branch count: 49 at base + the single n8n rule. The plan's risk
# section pins the move (49 -> 50 ONLY on a rule addition); parity is the
# law, this literal is the plan's named destination. Re-pinned 50 -> 52 by
# the AD-297 repair: post-C01 census is 52 (two shortlist automerge rules),
# and this suite proves the t8 pin agrees with renovate.json — whatever the
# truthful figure is.
EXPECTED_RULES=52
TMPD=$(mktemp -d "${TMPDIR:-/tmp}/ad288-c02-XXXXXX")
trap 'rm -rf "$TMPD"' EXIT
DIFF_RANGE="${DIFF_RANGE:-$(git merge-base origin/main HEAD 2>/dev/null || git merge-base main HEAD)..HEAD}"
BASE_REV="${DIFF_RANGE%%..*}"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

# --- branch detection: the n8n rule's presence selects the legs -----------
# Matched on matchPackageNames entries only (description prose could
# mention n8n without being the rule); more than one hit is itself a
# violation of AC1's "exactly one" and fails loudly rather than picking.
N8N_HITS=$(python3 - "$RENOVATE" <<'PY'
import json, sys
cfg = json.load(open(sys.argv[1]))
rules = cfg.get('packageRules') or []
hits = [i for i, r in enumerate(rules)
        if any('n8n' in str(n) for n in (r.get('matchPackageNames') or []))]
print(len(hits))
PY
) || fail "branch detection: $RENOVATE does not parse as JSON"
if [ "$N8N_HITS" -gt 1 ]; then
  fail "AC1: $N8N_HITS packageRules match n8n — C02 lands exactly one rule"
fi
if [ "$N8N_HITS" -eq 1 ]; then BRANCH=fire; else BRANCH=nofire; fi

if [ "$#" -eq 0 ]; then
  if [ "$BRANCH" = fire ]; then WANT="t1 t2 t3 t5"; else WANT="t3 t4 t5"; fi
else
  WANT=""
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-5]$ ]] || fail "unknown check id '$a' (expected T1..T5)"
    WANT="$WANT $lc"
  done
fi
want() { case " $WANT " in *" $1 "*) return 0;; *) return 1;; esac; }

printf 'branch: %s (n8n rule hits: %s)\n' "$BRANCH" "$N8N_HITS"

# ---------------------------------------------------------------------------
# T1 [C02 AC1, pair-whole law]: renovate.json packageRules length equals
#    the t8 count pin parsed from forgejo-renovate.sh — single source of
#    truth, parsed from both and compared — and the pin reads
#    EXPECTED_RULES (re-pinned 50 -> 52 by the AD-297 repair: the
#    post-C01 census; parity is the law, the literal follows the config).
# ---------------------------------------------------------------------------
if want t1; then
  python3 - "$RENOVATE" "$SUITE" "$EXPECTED_RULES" <<'PY' || fail "T1 [AC1]: the t8 count pin and renovate.json disagree, or the pin is not $EXPECTED_RULES — pair-whole law (AD-214/AD-221/AD-278 lineage): the re-pin lands in the same commit as the rule"
import json, re, sys
cfg = json.load(open(sys.argv[1]))
rules = cfg.get('packageRules') or []
suite = open(sys.argv[2]).read()
expected = int(sys.argv[3])
pins = re.findall(r'len\(rules\) == (\d+)', suite)
if len(pins) != 1:
    print(f'found {len(pins)} "len(rules) == N" pin(s) in {sys.argv[2]}, '
          f'expected exactly 1 — the t8 count pin moved or duplicated',
          file=sys.stderr)
    sys.exit(1)
pin = int(pins[0])
if len(rules) != pin:
    print(f'renovate.json carries {len(rules)} packageRules but the t8 '
          f'pin reads {pin} — the pair-whole law broke (rule and re-pin '
          f'landed apart)', file=sys.stderr)
    sys.exit(1)
if pin != expected:
    print(f't8 pin reads {pin}, expected {expected} — AD-288 fires with '
          f'exactly one rule added (49 at base + 1)', file=sys.stderr)
    sys.exit(1)
PY
  ok "T1 [AC1]: packageRules length == t8 pin == $EXPECTED_RULES (pair-whole)"
fi

# ---------------------------------------------------------------------------
# T2 [C02 AC3]: the n8n rule carries NO extractVersion and NO versioning
#    key, and the branch's renovate.json diff adds neither anywhere —
#    the AD-207 ban (an extractVersion bridge can silently drop the
#    update PR itself).
# ---------------------------------------------------------------------------
if want t2; then
  python3 - "$RENOVATE" <<'PY' || fail "T2 [AC3]: the n8n rule carries extractVersion/versioning — the AD-207 ban"
import json, sys
cfg = json.load(open(sys.argv[1]))
rules = cfg.get('packageRules') or []
hits = [r for r in rules
        if any('n8n' in str(n) for n in (r.get('matchPackageNames') or []))]
if len(hits) != 1:
    print(f'expected exactly 1 n8n packageRule to inspect, found '
          f'{len(hits)}', file=sys.stderr)
    sys.exit(1)
rule = hits[0]
bad = [k for k in ('extractVersion', 'versioning') if k in rule]
if bad:
    print(f'the n8n rule carries {bad} — AD-207 bans extractVersion '
          f'(it can silently drop the update PR) and no versioning '
          f'change is in scope (C02 AC3)', file=sys.stderr)
    sys.exit(1)
PY
  if git diff "$DIFF_RANGE" -- "$RENOVATE" | grep -E '^\+' \
      | grep -qE 'extractVersion|"versioning"'; then
    fail "T2 [AC3]: the branch's renovate.json diff ADDS extractVersion/versioning — the AD-207 ban covers the whole diff, not just the n8n rule"
  fi
  ok "T2 [AC3]: no extractVersion/versioning on the rule or in the diff's added lines"
fi

# ---------------------------------------------------------------------------
# T3 [C02 AC1/AC2]: the named suite runs green — on fire it is green
#    only with the t8 re-pin landed; on no-fire it is green at 49.
# ---------------------------------------------------------------------------
if want t3; then
  if ! bash "$SUITE" >"$TMPD/suite.log" 2>&1; then
    tail -n 40 "$TMPD/suite.log" >&2
    fail "T3 [AC1/AC2]: bash $SUITE is RED on the $BRANCH branch"
  fi
  ok "T3 [AC1/AC2]: bash $SUITE green ($BRANCH branch)"
fi

# ---------------------------------------------------------------------------
# T4 [C02 AC2, no-fire]: base..HEAD carries NO diff to renovate.json or
#    tests/ — dev's no-op-with-record work touched no repo file. This
#    suite itself is excluded: it is the test stage's committed artifact
#    (coord-committed before dev), not C02 work.
# ---------------------------------------------------------------------------
if want t4; then
  moved=$(git diff --name-only "$BASE_REV" HEAD -- "$RENOVATE" tests/ \
            ":(exclude)$SELF")
  if [ -n "$moved" ]; then
    fail "T4 [AC2]: the no-fire branch must touch no repo file, but base..HEAD moved: $moved"
  fi
  ok "T4 [AC2]: no-fire — no diff to renovate.json or tests/ outside this suite"
fi

# ---------------------------------------------------------------------------
# T5 [C02 AC3, both branches]: charts/n8n/ is untouched — the tag bump
#    stays Renovate PR #369's (plan Out of scope; the plan's lint leg is
#    conditional on chart values moving, expected NO).
# ---------------------------------------------------------------------------
if want t5; then
  moved=$(git diff --name-only "$BASE_REV" HEAD -- charts/n8n/)
  if [ -n "$moved" ]; then
    fail "T5 [AC3]: chart values moved on this branch ($moved) — the tag bump is PR #369's, this ticket changes no chart values"
  fi
  ok "T5 [AC3]: charts/n8n/ untouched (tag bump stays Renovate PR #369's)"
fi

printf '%d check(s) ok\n' "$checks"