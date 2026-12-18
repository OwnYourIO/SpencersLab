#!/usr/bin/env bash
# AD-297 C03 contract suite (2026/2026-12-ad-297-chore-renovate-auto-update,
# chunks/C03.md "## Tests", AC1-AC3). The contract: one notes file leaves the
# approved+merged event observable to AD-206 without building its leg —
# the ruled trigger is a Forgejo Actions workflow on `pull_request: closed`
# ONLY (batched round Q7; no webhook), with the API merged-fields read and
# the push-to-main `Card: AD-<n>` trailer grep recorded as cross-checks, the
# AD-206 boundary stated (this card ships the observable, AD-206 ships the
# email), and an owner-legs runbook naming every owner-side leg from the
# plan's "User-owned steps" (branch-protection required checks defaulting to
# the existing PR CI lanes — Q6; Actions trigger enablement; merge).
#
# AC trace: N1[AC1 trigger + cross-checks + boundary] N2[AC2 runbook legs]
# N3[AC3 citations resolve on disk].
#
# Designed-RED at test-write: the note does not exist yet (all arms redden
# until dev lands C03 in wave 2).
#
# Usage:
#   bash tests/notes/ad-297-merge-observability.sh        # N1..N3
#   bash tests/notes/ad-297-merge-observability.sh N2     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

NOTE=".agents/notes/ad-297-merge-observability.md"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for n in 1 2 3; do WANT["n$n"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^n[1-3]$ ]] || fail "unknown check id '$a' (expected N1..N3)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- N1: the ruled trigger, both cross-checks and the AD-206 boundary (AC1) ---------
if want n1; then
  [ -f "$NOTE" ] || fail "N1[AC1]: $NOTE missing — C03 ships the observability note + owner-legs runbook"
  python3 - "$NOTE" <<'PY' || \
    fail "N1[AC1]: the note must lead with the Actions pull_request:closed trigger (Q7: no webhook), name both cross-check sources (API merged fields + Card: trailer grep) and state the AD-206 boundary"
import re, sys
text = open(sys.argv[1]).read()
low = text.lower()
problems = []
if 'pull_request' not in text or not re.search(r'(?i)\bclosed\b', text):
    problems.append('no pull_request:closed Actions trigger')
if not re.search(r'(?i)no webhook|not a webhook|without a webhook', text):
    problems.append('no explicit no-webhook statement (Q7)')
if 'merged_at' not in text or 'merged_by' not in text:
    problems.append('cross-check source 1 missing: the API merged/merged_at/merged_by fields')
if not re.search(r'Card: AD-', text):
    problems.append('cross-check source 2 missing: the push-to-main Card: AD-<n> trailer grep')
if 'AD-206' not in text or 'email' not in low:
    problems.append('no AD-206 boundary (this card ships the observable, AD-206 ships the email)')
if not re.search(r'(?i)latency|24 ?h', text):
    problems.append('the ~24 h post-flip merge latency is not stated')
if problems:
    for p in problems: print(p, file=sys.stderr)
    sys.exit(1)
PY
  ok "N1[AC1]: trigger + cross-checks + AD-206 boundary + latency stated"
fi

# --- N2: the runbook names every owner leg (AC2) -----------------------------------------
if want n2; then
  [ -f "$NOTE" ] || fail "N2[AC2]: $NOTE missing"
  python3 - "$NOTE" <<'PY' || \
    fail "N2[AC2]: the owner-legs runbook section must list every owner leg — branch-protection required checks (defaulting to the existing PR CI lanes, Q6), the Actions trigger enablement, and the owner-owned merge decision"
import re, sys
text = open(sys.argv[1]).read()
low = text.lower()
problems = []
if not re.search(r'(?i)branch[- ]?protection|required (status )?checks', text):
    problems.append('no branch-protection / required-checks leg')
if 'aislop' not in text or not re.search(r'(?i)\btests\b', text):
    problems.append('the required-checks default (existing PR CI lanes: aislop + tests) is not named')
if not re.search(r'(?i)actions', text) or not re.search(r'(?i)enabl', text):
    problems.append('no Actions-workflow enablement leg')
if not re.search(r'(?i)owner[- ](owned|applies|decides|legs?)|human-owned', text):
    problems.append('no owner-owned statement for enablement/merge decisions')
if problems:
    for p in problems: print(p, file=sys.stderr)
    sys.exit(1)
PY
  ok "N2[AC2]: runbook names branch protection + CI-lane default + Actions enablement + owner-owned"
fi

# --- N3: cited paths resolve on disk (AC3) ------------------------------------------------
if want n3; then
  [ -f "$NOTE" ] || fail "N3[AC3]: $NOTE missing"
  missing=$(python3 - "$NOTE" <<'PY'
import os, re, sys
text = open(sys.argv[1]).read()
paths = set(re.findall(r'`((?:\.agents|\.rulesync|\.forgejo|charts|services|tests|scripts)/[^\s`)]+|renovate\.json)`', text))
missing = [p for p in sorted(paths) if not os.path.exists(p.rstrip('/:'))]
print('\n'.join(missing))
PY
)
  [ -z "$missing" ] \
    || fail "N3[AC3]: cited paths do not resolve: $(echo "$missing" | tr '\n' ' ')"
  ok "N3[AC3]: every cited repo path exists on disk"
fi

printf '%d check(s) ok\n' "$checks"