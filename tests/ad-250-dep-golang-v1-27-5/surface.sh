#!/usr/bin/env bash
# AD-250 C01 — PR5-COMMENT.md content rubric + fidelity spot-check list
# (2026/2026-12-ad-250-dep-golang-v1-27-5, chunks/C01.md "## Tests").
#
# C01's deliverable was COMPOSED in the plan session (coord relaunch
# directive, DECISIONS.md) — this suite VERIFIES it against the ACs and
# RESEARCH.md; it never rewrites findings. A red leg here is a fidelity or
# rubric finding for review/coord, not a test defect.
#
# AC trace:
#   X1[C01 AC1] PR5-COMMENT.md exists and carries a recommendation word
#               (exactly one of the three canonical words, and it is the
#               researched verdict), the Round-1 verdict, Round-2 risk
#               items and sources
#   X2[C01 AC2] fidelity spot-check: the greppable load-bearing facts are
#               present; the suite prints the full spot-check list the
#               reviewer diffs against RESEARCH.md (>= 5 facts)
#   X3[C01 AC3] the 2026-12-12 owner note is answered explicitly: an
#               existing changelog source exists (go.dev/doc/devel/release),
#               utilized link-only, no reconstruction
#   X4[C01 AC4] both Dockerfile pin surfaces named; the span names go1.27.4
#               AND go1.27.5 (the "jump" covered, not skipped)
#   X5[C01 AC5] no overclaiming: zero promise-form wording for notes
#               delivery; the expected-with-rationale wording law present
#   X6[C01 AC6] standalone readability: the sources footer is in the
#               artifact itself, so a PR reviewer never needs RESEARCH.md
#   X7[length]  sanity ceiling/floor on the artifact size
#
# Red posture: X1..X7 all target an already-composed artifact, so a green
# run is the expected posture TODAY; any redness is a real finding against
# the composed comment (verify-and-report, never rewrite).
#
# Offline-deterministic: bash + grep + wc only.
#
# Usage:
#   bash tests/ad-250-dep-golang-v1-27-5/surface.sh          # X1..X7
#   bash tests/ad-250-dep-golang-v1-27-5/surface.sh X1 X5    # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

FOLDER=".agents/plans/2026/2026-12-ad-250-dep-golang-v1-27-5"
COMMENT="$FOLDER/PR5-COMMENT.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7; do WANT["x$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^x[1-7]$ ]] || fail "unknown check id '$a' (expected X1..X7)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Case-insensitive needle presence in a file; fails with the missing needle.
want_in_file() {
  local path="$1"; shift
  for n in "$@"; do
    grep -qiF -- "$n" "$path" || fail "$path: missing needle '$n'"
  done
  ok "$path names: $*"
}

# --- X1/C01 AC1: the artifact and its required content ------------------------
if want x1; then
  [ -f "$COMMENT" ] || fail "C01 AC1: $COMMENT does not exist"
  want_in_file "$COMMENT" \
    "SAFE TO MERGE" \
    "zero GitHub Releases" \
    "CHANGELOG.md" \
    "security fixes" \
    "Sources"
  # Exactly one of the three canonical recommendation words, and it must be
  # the researched verdict (RESEARCH.md: SAFE TO MERGE) — a comment carrying
  # two words is undecided, and "needs review"/"needs configuration
  # changes" would contradict the research.
  n_merge=$(grep -ciF "safe to merge" "$COMMENT" || true)
  n_review=$(grep -ciF "needs review" "$COMMENT" || true)
  n_config=$(grep -ciF "needs configuration changes" "$COMMENT" || true)
  [ "$n_merge" -ge 1 ] && [ "$n_review" = "0" ] && [ "$n_config" = "0" ] \
    || fail "C01 AC1: recommendation words counted — safe to merge: $n_merge, needs review: $n_review, needs configuration changes: $n_config (expected exactly one, and it must be 'safe to merge')"
  ok "C01 AC1: exactly one recommendation word present: SAFE TO MERGE"
fi

# --- X2/C01 AC2: fidelity spot-checks against RESEARCH.md ---------------------
if want x2; then
  [ -f "$COMMENT" ] || fail "C01 AC2: $COMMENT does not exist"
  # Greppable load-bearing facts (each sourced in RESEARCH.md):
  want_in_file "$COMMENT" \
    "45.37.0" \
    "2026-11-10" \
    "2026-12-08" \
    "12 security fixes" \
    "6 security fixes" \
    "CVE-2026-97054" \
    "go.dev/doc/devel/release"
  # The reviewer's spot-check list (>= 5 facts the reviewer diffs by READING
  # the comment against RESEARCH.md — grep anchors above cover the string
  # facts; these are the judgment facts):
  cat >&2 <<'LIST'
spot-check (reviewer, diff against RESEARCH.md — do NOT rewrite the comment):
  F1 serving Renovate version + its evidence (RESEARCH Q1: 45.37.0, .forgejo/workflows/renovate.yaml pin)
  F2 Round-1 verdict mechanism: empty release list upstream of every matcher (RESEARCH Q2)
  F3 go1.27.4 date + CVE count split (11 build-time/cgo + 1 runtime, CVE-2026-97054)
  F4 go1.27.5 CVE table contents (RESEARCH Round 2 table)
  F5 rebuild-only remediation upside ("installing the toolchain is not enough")
  F6 recommendation word + its three grounds (patch line, 18 fixes, build-stage-only)
LIST
  ok "C01 AC2: greppable fidelity anchors present; spot-check list F1..F6 printed for the reviewer"
fi

# --- X3/C01 AC3: the owner note (2026-12-12) is answered -----------------------
if want x3; then
  [ -f "$COMMENT" ] || fail "C01 AC3: $COMMENT does not exist"
  want_in_file "$COMMENT" \
    "2026-12-12" \
    "owner note" \
    "link-only"
  ok "C01 AC3: the 2026-12-12 owner-note answer is explicit (existing source named, link-only)"
fi

# --- X4/C01 AC4: pin surface + span coverage -----------------------------------
if want x4; then
  [ -f "$COMMENT" ] || fail "C01 AC4: $COMMENT does not exist"
  want_in_file "$COMMENT" \
    "containers/coder-workspace/Dockerfile" \
    "containers/forgejo-host-runner/Dockerfile" \
    "1.27.3" \
    "1.27.5" \
    "go1.27.4" \
    "go1.27.5"
  ok "C01 AC4: both Dockerfile pins named; span names go1.27.4 and go1.27.5"
fi

# --- X5/C01 AC5: no overclaiming (forbidden + required wording) -----------------
if want x5; then
  [ -f "$COMMENT" ] || fail "C01 AC5: $COMMENT does not exist"
  # Forbidden: promise-form wording for notes delivery — the research verdict
  # is link-only and NOT render-proven; a promise here is a fidelity breach.
  for p in "will embed" "will include the release notes" "release notes will appear" "guaranteed" "guarantees" "promised"; do
    if grep -qiF -- "$p" "$COMMENT"; then
      fail "C01 AC5: promise-form wording '$p' — the link rule is expected-to-render, never promised (no-overclaiming law)"
    fi
  done
  # Required: the expected-with-rationale wording law (C01 task: "expected,
  # confirm on next Renovate PR").
  want_in_file "$COMMENT" "expected to render" "confirmable"
  ok "C01 AC5: no promise-form wording; expected-with-rationale wording present"
fi

# --- X6/C01 AC6: standalone readability ------------------------------------------
if want x6; then
  [ -f "$COMMENT" ] || fail "C01 AC6: $COMMENT does not exist"
  # The sources footer must live IN the artifact — a reviewer never opens
  # RESEARCH.md to check a claim.
  grep -qF "Sources:" "$COMMENT" || fail "C01 AC6: no in-artifact sources footer"
  ok "C01 AC6: in-artifact sources footer present (standalone readable)"
fi

# --- X7/length sanity --------------------------------------------------------------
if want x7; then
  [ -f "$COMMENT" ] || fail "X7: $COMMENT does not exist"
  bytes=$(wc -c < "$COMMENT")
  [ "$bytes" -ge 2000 ] || fail "X7: artifact is $bytes bytes — below the 2000-byte substance floor"
  [ "$bytes" -le 20000 ] || fail "X7: artifact is $bytes bytes — above the 20000-byte ceiling (a PR comment, not a treatise)"
  ok "X7: artifact length $bytes bytes within [2000, 20000]"
fi

# fail() exits on the spot, so reaching here means every run arm passed; a
# zero-check run (nothing verified) must not read as PASS under set -e.
[ "$checks" -gt 0 ] && printf 'PASS: %d check(s)\n' "$checks"
exit "$FAILED"