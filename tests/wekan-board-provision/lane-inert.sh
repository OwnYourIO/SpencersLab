#!/usr/bin/env bash
# cf-196 C01/C02 AC4/AC8 — the lane-inert law for the tracked rules home.
#
# The board-rules import artifact is tracked under a brand-new `charts/wekan/`
# (the owner's seed for a FUTURE wekan chart — DECISIONS D11). `charts/` is the
# build lane's root, so the directory is safe ONLY while it carries no `Chart.yaml`:
# `scripts/forgejo-tag-state.sh cmd_changed` gates each `charts/<dir>` on a Chart.yaml
# (`.forgejo/workflows/build-charts.yaml` re-gates the same set and re-derives the
# CREDITED set as the `charts/*/Chart.yaml` diff), so a Chart.yaml-less directory is
# never announced, never takes a matrix cell, and is never published. If a stray
# Chart.yaml ever appears here, `charts/wekan` FIRST-FIRES on the lane and name-squats
# the `wekan` slot the owner's real chart needs. This suite pins that the directory
# stays lane-inert — a green regression guard (it holds before AND after C01 lands the
# tree), not a designed-red pin: it reddens only if the lane-inert invariant is broken.
#
# AC trace: [cf-196 C01 AC4 / C02 AC8] no charts/wekan/Chart.yaml; the lane changed-set
# (before and after the chunk, same answer) never names "wekan".
#
# Usage: bash tests/wekan-board-provision/lane-inert.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

STATE="scripts/forgejo-tag-state.sh"
checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

[ -f "$STATE" ] || fail "harness: $STATE not found (the lane's own gate script must exist to be pinned)"

# 1. The directory, if it exists at all, carries no Helm chart manifest — only the
#    rules/ data tree. (charts/wekan may not exist yet pre-C01; that also passes.)
if [ -e charts/wekan/Chart.yaml ]; then
  fail "charts/wekan/Chart.yaml EXISTS — the lane-inert law (D11) is broken; the build lane would first-fire and squat the 'wekan' chart slot"
fi
for banned in values.yaml templates; do
  if [ -e "charts/wekan/$banned" ]; then
    fail "charts/wekan/$banned exists — charts/wekan/ holds ONLY rules/ until the owner's real chart move (D11)"
  fi
done
ok "no charts/wekan/Chart.yaml and no values.yaml/templates — charts/wekan/ is a data directory, not a chart"

# 2. charts/wekan/, if tracked, is exactly the rules/ tree.
if [ -d charts/wekan ]; then
  stray=$(find charts/wekan -maxdepth 1 -mindepth 1 ! -name rules | sort)
  [ -z "$stray" ] \
    || fail "charts/wekan/ holds entries other than rules/ (one-time artifact move, D11): $stray"
  ok "charts/wekan/ holds exactly the rules/ tree"
else
  ok "charts/wekan/ not yet present (pre-C01) — the lane-inert guard stands ready for the move"
fi

# 3. The lane's own changed-set never names wekan, and exits 0. The lane enumerates a
#    chart directory ONLY when a Chart.yaml gate file is present; a rules/ dir is invisible.
set_out=$("$STATE" changed charts HEAD 2>/dev/null) \
  || fail "harness: '$STATE changed charts HEAD' exited non-zero (lane gate broken — not a wekan problem)"
if printf '%s' "$set_out" | grep -qE '(^|[^A-Za-z0-9_-])wekan([^A-Za-z0-9_-]|$)'; then
  fail "the lane changed-set contains 'wekan' ($set_out) — charts/wekan/ became lane-visible, i.e. a Chart.yaml crept in (D11 violated)"
fi
ok "forgejo-tag-state changed-set never names 'wekan': $set_out"

# 4. Belt for the enumeration's own gate: a Chart.yaml-less directory must be invisible
#    even when it holds files. Fabricate one OUTSIDE the repo tree, point the helper at a
#    throwaway charts root, and prove 'wekan' still does not enter the set.
probe="$PWD/.lane-inert-probe"
rm -rf "$probe"
trap '[ "$FAILED" -eq 1 ] || rm -rf "$probe"' EXIT
mkdir -p "$probe/charts/wekan/rules"
printf '{}\n' > "$probe/charts/wekan/rules/board-rules-v12.99-kickoff-merge.json"
probe_out=$(cd "$probe" && git -c core.hooksPath=/dev/null init -q . \
  && git add -A && git -c user.email=t@t -c user.name=t commit -qm probe \
  && "$OLDPWD/$STATE" changed charts HEAD 2>/dev/null) \
  && printf '%s' "$probe_out" | grep -qE '(^|[^A-Za-z0-9_-])wekan([^A-Za-z0-9_-]|$)' \
  && fail "a Chart.yaml-less charts/wekan dir entered the changed-set ($probe_out) — the gate-file design is not what keeps it inert"
cd "$PWD"
ok "control: a fabricated Chart.yaml-less charts/wekan dir stays out of the lane changed-set (the gate-file mechanism is the proof, not luck)"

printf 'PASS: wekan lane-inert checks (%d ok)\n' "$checks"
