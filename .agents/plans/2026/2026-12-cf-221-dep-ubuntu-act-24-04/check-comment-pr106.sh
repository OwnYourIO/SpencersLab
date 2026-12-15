#!/usr/bin/env bash
# cf-221 C01 check (chunks/C01.md "## Tests"): the PR #106 comment artifact
# COMMENT-PR106.md must carry what AC 1-3 require, verbatim-greppable.
# AC 4 (no factual claim beyond RESEARCH.md) is a review-agent read, not a
# grep, and stays out of this script by design.
#
# Designed-RED at test-write: dev has not created COMMENT-PR106.md yet.
#
# Usage (from anywhere):
#   bash .agents/plans/2026/2026-12-cf-221-dep-ubuntu-act-24-04/check-comment-pr106.sh
set -euo pipefail

COMMENT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/COMMENT-PR106.md"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

# AC 1: the file exists and is non-empty.
[ -s "$COMMENT" ] || fail "C01-AC1: $COMMENT is missing or empty"
ok "C01-AC1: COMMENT-PR106.md exists and is non-empty"

# AC 1: the four required sections sit as markdown headings — Round 1
# (changelog-source verdict), Round 2 (change summary), risk assessment,
# recommendation.
for pat in 'round 1' 'round 2' 'risk' 'recommendation'; do
  grep -qiE "^#{1,6} .*${pat}" "$COMMENT" \
    || fail "C01-AC1: no heading matching '$pat' (sections Round 1 / Round 2 / risk / recommendation are required)"
done
ok "C01-AC1: Round 1 / Round 2 / risk / recommendation headings present"

# AC 2: both digest short-forms and the PR #106 link.
grep -q '7bf3a8a' "$COMMENT" \
  || fail "C01-AC2: old digest short-form 7bf3a8a absent"
grep -q 'b619571' "$COMMENT" \
  || fail "C01-AC2: new digest short-form b619571 absent"
grep -q 'https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/106' "$COMMENT" \
  || fail "C01-AC2: PR #106 link absent"
ok "C01-AC2: digests 7bf3a8a / b619571 and the PR #106 link present"

# AC 3: the recommendation reads SAFE TO MERGE verbatim.
grep -q 'SAFE TO MERGE' "$COMMENT" \
  || fail "C01-AC3: literal 'SAFE TO MERGE' absent"
ok "C01-AC3: SAFE TO MERGE present"

printf '%d check(s) ok\n' "$checks"