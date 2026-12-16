#!/usr/bin/env bash
# AD-234 C01 contract suite (2026-12-dep-ad-234-dep-srsolutions-ilias-docker-tag-v11-6,
# chunks/C01.md "## Tests", AC1-AC3).
#
# The contract: the research deliverable lands as a committed comment draft
# COMMENT-PR70.md in the ticket folder, carrying the Round 1 and Round 2
# sections plus an explicit recommendation line (safe to merge / needs review /
# needs config changes) and the PR #70 link, so the coordinator can post it on
# Renovate PR #70 verbatim and reviewably (AD-227 precedent). C01 is
# comment-only: no chart edit, no renovate.json edit, no file outside the
# ticket folder.
#
# Designed-RED at test-write: the draft does not exist yet; T1 reddens until
# dev lands C01. T0/T2 guard the AC3 pin set and the AC2 scope today.
#
# Sweep scoping (deviation from the plan Commands): the plan's sweep
# `grep -rn "srsolutions/ilias" ... | wc -l -> 2` does not hold literally — the
# dep name appears on 4 lines in charts/ilias/values.yaml (a `repository:`
# line and a `# renovate:` annotation line per container). The AC's intent is
# the pin set: exactly 2 `tag: 11.5-php8.4-apache` pins, no hit outside
# charts/ilias/values.yaml. That is what T0 asserts.
#
# Timing: T2 evaluates C01's OWN commits over merge-base(main,HEAD)..HEAD by
# default; C02 later lands renovate.json + tests/ edits on the same branch, so
# once C02 commits set DIFF_RANGE to C01's range (e.g. <base>..<c01-sha>) or
# T2 reddens on C02's legitimate edits.
#
# Usage (from the repo root):
#   bash tests/renovate/ad-234-comment-pr70.sh          # T0..T2
#   bash tests/renovate/ad-234-comment-pr70.sh T1 T2    # subset
# Env: DIFF_RANGE=<range>  git diff base for T2 (default merge-base main HEAD)
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

FOLDER=".agents/plans/2026/2026-12-dep-ad-234-dep-srsolutions-ilias-docker-tag-v11-6"
DRAFT="$FOLDER/COMMENT-PR70.md"
PIN_FILE="charts/ilias/values.yaml"
DIFF_RANGE="${DIFF_RANGE:-$(git merge-base main HEAD)..HEAD}"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for t in 0 1 2; do WANT["t$t"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[0-2]$ ]] || fail "unknown check id '$a' (expected T0..T2)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# ---------------------------------------------------------------------------
# T0 [AC3]: the pin sweep — exactly 2 image pins, all dep-name hits confined to
# charts/ilias/values.yaml; nothing hides in services/containers/custom-values.
# ---------------------------------------------------------------------------
if want t0; then
  files=$(grep -rln "srsolutions/ilias" --include="*.yaml" \
    charts/ services/ containers/ custom-values/ | sort -u)
  [ "$files" = "$PIN_FILE" ] \
    || fail "T0 [AC3]: srsolutions/ilias appears in $(echo "$files" | tr '\n' ' '), expected only $PIN_FILE"
  pins=$(grep -c 'tag: 11\.5-php8\.4-apache' "$PIN_FILE")
  [ "$pins" -eq 2 ] \
    || fail "T0 [AC3]: $PIN_FILE carries $pins 'tag: 11.5-php8.4-apache' pins, expected 2 (lines 27 + 121: the ilias deployment and the ilias-cron cronjob)"
  ok "T0 [AC3]: 2 pins in $PIN_FILE, no other file carries the dep"
fi

# ---------------------------------------------------------------------------
# T1 [AC1]: the draft exists, is non-empty, carries both research rounds, the
# recommendation line, the PR #70 link, and the pin blast-radius quote.
# ---------------------------------------------------------------------------
if want t1; then
  [ -s "$DRAFT" ] || fail "T1 [AC1]: $DRAFT is missing or empty"
  grep -qiE 'round[- ]?1' "$DRAFT" \
    || fail "T1 [AC1]: draft carries no Round 1 section"
  grep -qiE 'round[- ]?2' "$DRAFT" \
    || fail "T1 [AC1]: draft carries no Round 2 section"
  grep -qiE 'safe to merge|needs review|needs config changes' "$DRAFT" \
    || fail "T1 [AC1]: draft carries no explicit recommendation line (safe to merge / needs review / needs config changes)"
  grep -q 'pulls/70' "$DRAFT" \
    || fail "T1 [AC1]: draft carries no PR #70 link"
  grep -q "$PIN_FILE" "$DRAFT" \
    || fail "T1 [AC1]: draft does not quote the pin location ($PIN_FILE)"
  grep -q '11\.5-php8\.4-apache' "$DRAFT" \
    || fail "T1 [AC1]: draft does not quote the current pin (11.5-php8.4-apache)"
  ok "T1 [AC1]: draft carries rounds 1+2, the recommendation, the PR link, the pin quote"
fi

# ---------------------------------------------------------------------------
# T2 [AC2]: scope — the diff range (tests/ excluded: this suite rides the same
# commit window) touches nothing outside the ticket folder.
# ---------------------------------------------------------------------------
if want t2; then
  files=$(git diff --name-only "$DIFF_RANGE" \
    | grep -vE '^(\.agents/plans/|tests/)' || true)
  [ -z "$files" ] \
    || fail "T2 [AC2]: diff range $DIFF_RANGE touches files outside the ticket folder: $(echo "$files" | tr '\n' ' ')"
  ok "T2 [AC2]: diff range touches nothing outside the ticket folder"
fi

printf '%d check(s) ok\n' "$checks"