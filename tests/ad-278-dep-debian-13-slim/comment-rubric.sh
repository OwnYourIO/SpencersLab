#!/usr/bin/env bash
# AD-278 C03 contract check (2026/2026-12-ad-278-dep-debian-13-slim-8aa5a7b,
# chunks/C03.md "## Tests", AC1–AC7): the PR #2 research comment
# (COMMENT-PR2.md, composed in the ticket folder, posted by the coordinator)
# carries the load-bearing grep anchors, puts the verdict first, and keeps
# the AC7 negatives out. This is a composition rubric, not a research gate —
# the anchors are the facts the comment must not drift from (plan Verified
# facts + RESEARCH.md ruling: verdict SAFE TO MERGE, both full digests, the
# debuerreotype repo, the dist-amd64 changelogUrl rule C01 landed, the c2
# re-pin, PR #2's URL).
#
# Rubric bounds: the AC7 "does not assert RESEARCH.md's open questions as
# answers" and AC8 no-drift legs are review-read (a grep cannot prove the
# absence of an unsupported claim); T3 covers the grep-able halves — the
# non-ruled verdict keywords must be absent, and any "close" line must be
# owner-framed (supersession says the OWNER closes PR #2; agents never ask
# to close it themselves).
#
# Designed-RED at test-write: COMMENT-PR2.md does not exist yet, so every
# check fails at the precondition.
#
# Prerequisites: none beyond grep.
#
# Usage (from the repo root):
#   bash tests/ad-278-dep-debian-13-slim/comment-rubric.sh          # T1..T3
#   bash tests/ad-278-dep-debian-13-slim/comment-rubric.sh T2       # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

COMMENT=".agents/plans/2026/2026-12-ad-278-dep-debian-13-slim-8aa5a7b/COMMENT-PR2.md"
OLD_DIGEST="62bd423aeee912639ca8ee681c2b762cb3e25137e0a92b20be455898a9f034ad"
NEW_DIGEST="8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0"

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

[ -f "$COMMENT" ] || fail "precondition: $COMMENT does not exist — C03 has not composed the comment yet"

# ---------------------------------------------------------------------------
# T1 [AC1, AC3, AC4, AC5, AC6 anchors]: the load-bearing facts are present —
#    both research sections, both full digests, the upstream artifact repo,
#    the ruled verdict, the c2 re-pin target, PR #2's URL, and the C01 rule
#    anchor (its ruled changelogUrl + the file it landed in).
# ---------------------------------------------------------------------------
if want t1; then
  for anchor in \
    "Round 1" \
    "Round 2" \
    "$OLD_DIGEST" \
    "$NEW_DIGEST" \
    "debuerreotype/docker-debian-artifacts" \
    "SAFE TO MERGE" \
    "image-structure.sh" \
    "https://git.spencerslab.com/CuratedForest/SpencersLab/pulls/2" \
    "https://github.com/debuerreotype/docker-debian-artifacts/commits/dist-amd64" \
    "renovate.json" \
    "RENOVATE_GITHUB_COM_TOKEN"
  do
    grep -qF "$anchor" "$COMMENT" \
      || fail "T1 [anchors]: $COMMENT lacks the load-bearing anchor '$anchor' (plan Verified facts / RESEARCH.md ruling)"
  done
  ok "T1 [anchors]: all load-bearing facts present (sections, digests, repo, verdict, re-pin, PR URL, C01 rule, token leg)"
fi

# ---------------------------------------------------------------------------
# T2 [AC2 verdict-first, AC5/AC6 sections]: the verdict leads — its first
#    line precedes the Round 1 section — and the Merge-requirements and
#    Sources sections exist.
# ---------------------------------------------------------------------------
if want t2; then
  verdict_line=$(grep -nF "SAFE TO MERGE" "$COMMENT" | head -n 1 | cut -d: -f1)
  round1_line=$(grep -nF "Round 1" "$COMMENT" | head -n 1 | cut -d: -f1)
  if [ "$verdict_line" -gt "$round1_line" ]; then
    fail "T2 [AC2]: the verdict (line $verdict_line) does not precede the Round 1 section (line $round1_line) — Q3 ruled decision-first condensed"
  fi
  grep -qiE "merge requirement" "$COMMENT" \
    || fail "T2 [AC5]: no merge-requirements section (c2 re-pin landed; PR #2 supersession named)"
  grep -qiE "^#+.*sources|sources:" "$COMMENT" \
    || fail "T2 [AC6]: no sources section (the comment cites its sources)"
  ok "T2 [AC2/AC5/AC6]: verdict first; merge-requirements and sources sections present"
fi

# ---------------------------------------------------------------------------
# T3 [AC7 negatives]: the non-ruled verdict keywords are absent (RESEARCH.md
#    ruled exactly SAFE TO MERGE), and every "close" line is owner-framed —
#    the comment names supersession (owner closes post-merge) and never asks
#    to close PR #2 itself.
# ---------------------------------------------------------------------------
if want t3; then
  for neg in "NEEDS REVIEW" "NEEDS CONFIGURATION"; do
    if grep -qF "$neg" "$COMMENT"; then
      fail "T3 [AC7]: $COMMENT asserts '$neg' — RESEARCH.md ruled SAFE TO MERGE; the other verdicts must not appear"
    fi
  done
  close_lines=$(grep -inF "close" "$COMMENT" | grep -ivF "owner" || true)
  if [ -n "$close_lines" ]; then
    fail "T3 [AC7]: a 'close' line is not owner-framed (supersession says the OWNER closes PR #2 post-merge; agents never ask to close it): $close_lines"
  fi
  ok "T3 [AC7]: no non-ruled verdict keywords; every close reference is owner-framed"
fi

printf '%d check(s) ok\n' "$checks"