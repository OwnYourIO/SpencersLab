#!/usr/bin/env bash
# AD-297 C01 contract suite (2026/2026-12-ad-297-chore-renovate-auto-update,
# chunks/C01.md "## Tests", AC1-AC4). The contract: every Renovate PR opens as
# a draft (top-level `draftPR` — RESEARCH.md Q1: the key is `draftPR`, never
# `useDraftPR`; on Forgejo drafts are `WIP: ` title-prefix PRs), and the three
# new shortlist packages (@openchamber/web, @opencode/cli,
# ghcr.io/renovatebot/renovate) carry automerge packageRules in the live idiom
# (automergeSchedule "* 1-6 * * *", matchUpdateTypes minor/patch, description
# citing AD-297 — batched-round Q3/Q4: all four shortlist members automerge
# once ready; the card supersedes the colliding owner rulings for exactly
# these packages). keycloak stays covered by its TWO pre-existing automerge
# rules and gains none (Q5: keep, never duplicate); the four live automerge
# rules and `ignoreTests` stay untouched; no minimumReleaseAge (not ruled).
#
# AC trace: T1[AC1 draftPR + posture keys] T2[AC2 shortlist rules]
# T3[AC2 keycloak reconcile] T4[AC4 diff-shape].
#
# The test_package_rules/validate_config/lint_config legs of AC2-AC3 are
# global-renovate MCP calls — a dev/review Commands leg, not assertable
# offline; this suite is the hermetic half.
#
# Designed-RED at test-write: no draftPR key and no shortlist rule exists yet
# (T1/T2 redden until dev lands C01). T3/T4 are green-today guards — T4 reads
# the branch diff range (default merge-base main HEAD), so it stays trivially
# green on this branch until C01's commits land, then pins the no-touch law.
#
# Usage (from the repo root):
#   bash tests/renovate/ad-297-draftpr-shortlist.sh        # T1..T4
#   bash tests/renovate/ad-297-draftpr-shortlist.sh T2     # subset
# Env: DIFF_RANGE=<range>  git diff base for T4 (default merge-base main HEAD)
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

RENOVATE="renovate.json"
WORKFLOW=".forgejo/workflows/renovate.yaml"
BASE_RANGE="${DIFF_RANGE:-$(git merge-base main HEAD)..HEAD}"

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
# T1 [AC1]: renovate.json parses and carries top-level draftPR true; the
#    untouched posture keys hold — ignoreTests still true, and no
#    minimumReleaseAge appears (C01 task: not ruled, unset repo-wide).
# ---------------------------------------------------------------------------
if want t1; then
  jq . "$RENOVATE" > /dev/null || fail "T1 [AC1]: jq . $RENOVATE failed (invalid JSON)"
  python3 - "$RENOVATE" <<'PY' || fail "T1 [AC1]: draftPR must be top-level true; ignoreTests untouched; no minimumReleaseAge (C01 tasks + AC1)"
import json, sys
cfg = json.load(open(sys.argv[1]))
problems = []
if cfg.get('draftPR') is not True:
    problems.append(f"draftPR is {cfg.get('draftPR')!r}, expected top-level true (the key is draftPR, never useDraftPR — RESEARCH.md Q1)")
if cfg.get('ignoreTests') is not True:
    problems.append('ignoreTests is no longer true — Q5 keeps the live posture untouched')
if 'minimumReleaseAge' in cfg:
    problems.append(f"minimumReleaseAge present ({cfg['minimumReleaseAge']!r}) — not ruled, must stay absent")
if problems:
    for p in problems: print(p, file=sys.stderr)
    sys.exit(1)
PY
  ok "T1 [AC1]: draftPR top-level true, ignoreTests true, no minimumReleaseAge"
fi

# ---------------------------------------------------------------------------
# T2 [AC2]: each of the three new shortlist packages is covered by an
#    automerge packageRule in the live idiom — automerge true, non-empty
#    automergeSchedule carrying the "* 1-6 * * *" window, matchUpdateTypes a
#    non-empty subset of minor/patch, description citing AD-297 (batched
#    round Q4: the superseding rulings are cited, never silent).
# ---------------------------------------------------------------------------
if want t2; then
  python3 - "$RENOVATE" <<'PY' || fail "T2 [AC2]: the shortlist automerge rules are missing or off-idiom (@openchamber/web, @opencode/cli and the renovate image dep each need automerge true + schedule + minor/patch + an AD-297-citing description)"
import json, sys
cfg = json.load(open(sys.argv[1]))
rules = cfg.get('packageRules', [])
NEW = ['@openchamber/web', '@opencode/cli', 'ghcr.io/renovatebot/renovate']
# Match by rule content, not one pinned key: the renovate image is
# github-actions-manager-tracked, so its rule may match by depName or by
# file pattern — the contract is "a rule covers this package", not a key path.
def covers(rule, pkg):
    return pkg in json.dumps(rule)
for pkg in NEW:
    hits = [r for r in rules if covers(r, pkg) and r.get('automerge') is True]
    if not hits:
        print(f'no automerge packageRule covers {pkg}', file=sys.stderr)
        sys.exit(1)
    for r in hits:
        problems = []
        sched = r.get('automergeSchedule')
        if not (isinstance(sched, list) and sched and '* 1-6 * * *' in sched):
            problems.append(f'automergeSchedule is {sched!r}, expected the "* 1-6 * * *" idiom')
        mut = r.get('matchUpdateTypes')
        if not (isinstance(mut, list) and mut and set(mut) <= {'minor', 'patch'}):
            problems.append(f'matchUpdateTypes is {mut!r}, expected a non-empty subset of minor/patch')
        if 'AD-297' not in (r.get('description') or ''):
            problems.append('description does not cite AD-297 (Q4: the superseding rulings are cited in the rule)')
        if problems:
            for p in problems:
                print(f'{pkg}: {p}', file=sys.stderr)
            sys.exit(1)
PY
  ok "T2 [AC2]: all three shortlist packages carry an idiomatic AD-297-citing automerge rule"
fi

# ---------------------------------------------------------------------------
# T3 [AC2 keycloak]: keycloak stays covered by its two pre-existing automerge
#    rules (keycloakx/keycloakopenid + org.keycloak:keycloak-parent) and gains
#    NO new one — Q5's reconcile-not-duplicate law, pinned as the exact count.
# ---------------------------------------------------------------------------
if want t3; then
  python3 - "$RENOVATE" <<'PY' || fail "T3 [AC2 keycloak]: exactly two automerge rules may cover keycloak (the pre-existing pair) — a third is a duplicate the Q5 ruling forbids, and zero loses the coverage"
import json, sys
cfg = json.load(open(sys.argv[1]))
rules = [r for r in cfg.get('packageRules', [])
         if r.get('automerge') is True and 'keycloak' in json.dumps(r)]
if len(rules) != 2:
    print(f'{len(rules)} automerge rules cover keycloak, expected exactly 2 '
          '(the pre-existing internet-facing + non-critical rules)', file=sys.stderr)
    sys.exit(1)
PY
  ok "T3 [AC2 keycloak]: keycloak keeps exactly its two pre-existing automerge rules"
fi

# ---------------------------------------------------------------------------
# T4 [AC4]: diff-shape — over the branch range the four existing automerge
#    rules and ignoreTests are byte-equivalent base-vs-head, and the
#    renovate.yaml diff is comment-only (C01 task: header comment update only).
# ---------------------------------------------------------------------------
if want t4; then
  python3 - "$RENOVATE" "$BASE_RANGE" <<'PY' || fail "T4 [AC4]: the C01 diff touched a live automerge rule or ignoreTests — Q5 keeps them byte-untouched"
import json, subprocess, sys
path, rng = sys.argv[1], sys.argv[2]
base = json.loads(subprocess.run(
    ['git', 'show', f'{rng.split("..")[0]}:{path}'],
    capture_output=True, text=True, check=True).stdout)
head = json.load(open(path))
b_auto = [r for r in base.get('packageRules', []) if r.get('automerge')]
h_auto = [r for r in head.get('packageRules', []) if r.get('automerge')]
gone = [r for r in b_auto if r not in h_auto]
if gone:
    print(f'{len(gone)} pre-existing automerge rule(s) changed or removed:', file=sys.stderr)
    for r in gone:
        print(f'  - {r.get("description", "<no description>")}', file=sys.stderr)
    sys.exit(1)
if base.get('ignoreTests') != head.get('ignoreTests'):
    print('ignoreTests changed — Q5 keeps it untouched', file=sys.stderr)
    sys.exit(1)
PY
  changed=$(git diff --name-only "$BASE_RANGE" -- "$WORKFLOW")
  if [ -n "$changed" ]; then
    noncomment=$(git diff "$BASE_RANGE" -- "$WORKFLOW" \
      | grep -E '^[+-]' | grep -vE '^(\+\+\+|---)' \
      | grep -vE '^[+-]\s*(#|$)' || true)
    [ -z "$noncomment" ] \
      || fail "T4 [AC4]: $WORKFLOW diff is not comment-only: $(echo "$noncomment" | head -3 | tr '\n' ' ')"
  fi
  ok "T4 [AC4]: live automerge rules + ignoreTests untouched; renovate.yaml diff comment-only"
fi

printf '%d check(s) ok\n' "$checks"