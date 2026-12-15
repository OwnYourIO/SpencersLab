#!/usr/bin/env bash
# C10 — D3 in the plugin. The arms live in node (tests/opencode/
# card-runner-liveness.test.ts) because the subject is the type-stripped
# plugin lane; this script is the bash entry point the chunk's Commands list
# can name, plus the two gates no node test covers: the pinned type gate and
# the size/marker law the chunk's boards paragraph edit must respect.
#
# Posture (D90 leg D): C10's plugin half landed on the recon base at leg B, so
# the liveness node file's eight RED-BEFORE-C10 arms and the alerts idle+stale
# leg — the nine designed reds this suite shipped with — are green through the
# node lane now. x2 is a hold (the shipped firewall/alert legs stay green
# through the change, bar the one alert arm C10 cleared).
# x3's size and marker arms are C04's and C09's gates re-asserted at C10's
# moment; D90 retired the split premise, so they read green on the unsplit
# canonical body under the 150 000 line.
#
# Run: bash tests/cf194/c10-liveness.sh
#      CF194_RUN_SUITES=1 bash tests/cf194/c10-liveness.sh   (+ the pinned tsc gate)
set -euo pipefail
source "$(dirname "$0")/lib.sh"

if ! command -v node >/dev/null 2>&1; then
  fail "x1: node is not on PATH — the C10 arms cannot run here at all"
fi

# --- x1: the liveness suite runs, and only its designed-red arms fail ------
if node --test tests/opencode/card-runner-liveness.test.ts >"$TMP/liveness.log" 2>&1; then
  ok "x1: tests/opencode/card-runner-liveness.test.ts is fully green (C10 has landed)"
else
  fails=$(grep -c '^✖ ' "$TMP/liveness.log" || true)
  unexpected=$(grep '^✖ ' "$TMP/liveness.log" | grep -vc 'RED-BEFORE-C10\|verdict paragraph\|^✖ C10: \|^✖ failing tests:' || true)
  [ "$unexpected" -eq 0 ] || { tail -n 25 "$TMP/liveness.log" >&2; fail "x1: $fails failing arms include one that is NOT a designed-red (a control broke — that is a defect, not the expected posture)"; }
  skip "x1: $fails designed-red arms outstanding (the red-before-green pair; see the file header)"
fi

# --- x2: the sibling plugin suites the chunk must not break ---------------
# The alerts file carries one C10 designed-red (the idle+stale pages-nothing
# leg — the alert half of the D8 false zombie, named RED-BEFORE-C10 at its
# own site); every other failing line there is a defect.
for t in registry firewall alerts barrel clock core; do
  f="tests/opencode/card-runner-$t.test.ts"
  [ -f "$f" ] || { skip "x2: $f absent"; continue; }
  if node --test "$f" >"$TMP/t-$t.log" 2>&1; then
    ok "x2: node --test $f pass"
  elif [ "$t" = alerts ] && ! grep '^✖ ' "$TMP/t-$t.log" | grep -vq 'RED-BEFORE-C10\|^✖ h3-verdict: \|^✖ failing tests:'; then
    skip "x2: $f carries only its C10 designed-red alert leg (green when the positive-evidence predicate lands)"
  else
    tail -n 15 "$TMP/t-$t.log" >&2
    fail "x2: $f fails — a less-eager dead verdict must not weaken the zombie firewall or the alert legs"
  fi
done

# --- x3: the boards paragraph C10 edits keeps its hard tokens ------------
grep -q '/b/<board_id>/ai-dev/' "$BOARD_SRC" || fail "x3: g19's canonical card-link shape left the boards body"
grep -q 'pipeline_reconcile_state' "$BOARD_SRC" || fail "x3: g19's verb token left the boards body"
[ "$(grep -c 'pipelineNoop' "$BOARD_SRC")" -eq 1 ] || fail "x3: pipelineNoop no longer appears exactly once (N3's law, C10 AC7)"
SRC_BYTES=$(wc -c <"$BOARD_SRC")
[ "$SRC_BYTES" -le "$DISCIPLINE_BYTES" ] || fail "x3: the boards body is $SRC_BYTES B, over the $DISCIPLINE_BYTES discipline line (C10's same-bytes rewrite of the :182 paragraph is paid for within it, above the $C10_RESERVE_BYTES B body-room slack in lib.sh)"
ok "x3: the verdict-rule paragraph's neighbours keep their g19/N3 tokens and the body stays inside the discipline line ($SRC_BYTES B)"

# --- x4: the pinned type gate (slow; opt-in like the suite runs) ---------
if [ "$RUN_SUITES" = "1" ]; then
  if npm ci --silent >"$TMP/npm.log" 2>&1 \
    && npx --yes --package=typescript@7.0.2 --package=@types/node@26.6.6 -- tsc --noEmit -p tsconfig.opencode.json >"$TMP/tsc.log" 2>&1; then
    ok "x4: the pinned tsc gate passes (typescript@7.0.2 + @types/node@26.6.6, never bare npx tsc)"
  else
    tail -n 20 "$TMP/tsc.log" 2>/dev/null || tail -n 20 "$TMP/npm.log"
    fail "x4: the pinned type gate fails — a plugin-lane type defect (see the plugin-lanes-ts gate recipe)"
  fi
else
  skip "x4: pinned tsc gate skipped (CF194_RUN_SUITES=1 runs npm ci + tsc)"
fi

run_suite tests/agent-perms/surface.sh
run_suite tests/card-reconcile/surface.sh
run_suite tests/noop-marker/surface.sh
run_suite tests/cf140-drift/surface.sh

printf '%s: %d checks\n' "$(basename "$0")" "$CHECKS"
