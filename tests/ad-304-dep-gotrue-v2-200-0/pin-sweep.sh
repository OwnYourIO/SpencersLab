#!/usr/bin/env bash
# AD-304 C01 T-pin check (2026/2026-12-ad-304-dep-gotrue-v2-200-0,
# chunks/C01.md "## Tests" T-pin, AC2): the repo's gotrue tag-pin set is
# exactly one file — charts/supabase/values.yaml — and its tag reads
# v2.199.0. The plan's grounding fact is a single chart-values pin; the
# v2.200.0 bump itself rides Renovate PR #415 and NEVER this branch (T7:
# no tracked repo file changes expected, the renovate.json conditional
# branch stays dormant). A stray second pin (e.g. a Dockerfile harvest) or
# a moved tag here means the T2 pin-sweep confirmation has drifted, so the
# risk assessment must be re-grounded before the findings comment posts.
#
# Red posture: GREEN at base and must STAY green — a regression tripwire,
# not a designed-red: this chunk expects no repo code change, so both
# checks pass now and fail only on drift.
#
# Offline-deterministic grep only: no forge call, no server, no PATH
# export needed.
#
# Usage (from anywhere):
#   bash tests/ad-304-dep-gotrue-v2-200-0/pin-sweep.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

PIN_FILE="charts/supabase/values.yaml"
PIN_TAG="v2.199.0"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

# --- t1 [AC2]: the pin set is exactly one file outside renovate.json -------
# Mirrors the plan Commands sweep; renovate.json's two mentions carry no
# image tag (description text + matchPackageNames), so only the trees that
# could hold a real pin are searched.
hits=$(grep -rl 'supabase/gotrue' charts/ services/ custom-values/ containers/ 2>/dev/null | sort -u || true)
[ "$hits" = "$PIN_FILE" ] \
  || fail "t1[AC2]: gotrue pin files are [${hits:-<none>}] — expected exactly [$PIN_FILE]; a stray second pin (e.g. Dockerfile harvest) invalidates the plan's pin-sweep grounding (chunk T2)"
ok "t1[AC2]: $PIN_FILE is the only gotrue pin file outside renovate.json"

# --- t2 [AC2]: the pin's tag reads v2.199.0 ---------------------------------
# The tag line directly under the repository line; a moved tag here means
# PR #415's bump leaked into this branch (out of scope per the plan).
repo_line=$(grep -n 'repository: supabase/gotrue' "$PIN_FILE" | cut -d: -f1)
[ -n "$repo_line" ] || fail "t2[AC2]: no 'repository: supabase/gotrue' line in $PIN_FILE"
tag=$(awk -v r="$repo_line" 'NR == r + 1 { sub(/^[[:space:]]+/, ""); print }' "$PIN_FILE")
[ "$tag" = "tag: $PIN_TAG" ] \
  || fail "t2[AC2]: the tag line under the repository reads [$tag], expected [tag: $PIN_TAG] — the bump belongs to Renovate PR #415, not this branch"
ok "t2[AC2]: the pin tag reads $PIN_TAG"

printf 'ad-304 T-pin: %d checks passed\n' "$checks"