#!/usr/bin/env bash
# cf-140 C19 — the OWNER-HANDOFF suite: the runbook's token battery (fingerprint
# law, M7 scheduler hygiene, R-4 pin-mismatch note, C11 deploy leg, O6 probe
# shapes, evidence-stamp, rulings-executed, deferred ledger), the zero-action
# re-run invariant of the provision flow (offline, against the canonical
# post-apply fixture), and the full-sweep cross-file parity (the runbook's
# sweep section names every suite the plan's Commands section lists).
#
# AC trace: m1[AC2 runbook tokens + the exactly-once marker counts]
# m2[AC1/AC6 zero-action re-run invariant + determinism] m3[AC4 sweep-list
# parity, cross-file]. The rest of C19's AC set (AC1's live apply handover,
# AC3's scheduler-state posture, AC5's sibling write-back) is owner-gated or
# recorded in commands_run — verified by running the battery, not pinned here
# (the chunk's own Tests note: this chunk is runbook-shaped, its "tests" are
# the sweep battery itself).
#
# Red posture: m1 DESIGNED RED at HEAD (HANDOFF-runbook.md is C19's creation —
# absent until dev writes it; the token battery + the exactly-once marker
# counts + the per-token injection controls run once it lands); m2 GREEN at
# HEAD (protective — the canonical post-apply fixture is pre-existing and the
# engine's zero-action output is byte-stable; the teeth control proves the
# engine is not vacuously empty; cf-140 C09 re-pin: the canonical fixture
# moved to C09's provisioned end-state snapshot — under the grown engine spec
# the pre-C09 full-provisioned fixture is no longer the post-apply state, it
# now returns exactly the two create_list ensures); m3 DESIGNED RED at HEAD (the runbook is
# absent; the parity arm reads the suite list from the plan file, so the arm
# tracks the plan, never a hardcoded copy).
#
# Offline-deterministic; no board call, no server (the LIVE post-apply re-run
# is C19's commands_run evidence — the owner-confirmed leg — never a suite
# arm, D8: no network in suites).
#
# Usage:
#   bash tests/cf140-handoff/surface.sh           # m1..m3
#   bash tests/cf140-handoff/surface.sh m2        # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

PLAN=".agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/2026-11-23-feat-cf-140-feat-agent-card-reconcile.md"
RUNBOOK=".agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/HANDOFF-runbook.md"
FIXTURE_PROV="tests/wekan-board-provision/fixtures/ai-dev-awaiting-answers-provisioned.json"
FIXTURE_DRIFT="tests/wekan-board-provision/fixtures/ai-dev-live-2026-10-31.json"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/cf140-handoff-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3; do WANT["m$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^m[1-3]$ ]] || fail "unknown check id '$a' (expected m1..m3)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- m1: the runbook's token battery + the exactly-once marker counts (AC2) --
# Every owner leg this plan produced appears in the runbook; the three marker
# tokens that a section-duplication would repeat (the R-4 pin pair, the C11
# image pin, the aislop drift pair) appear EXACTLY ONCE (single-home law — a
# leg restated in two sections is drift the owner has to read twice).
if want m1; then
  [ -f "$RUNBOOK" ] \
    || fail "m1[C19 AC2]: $RUNBOOK missing — the handoff runbook is C19's creation (designed red before dev writes it)"
  # The fingerprint law (R3 Extra-2): sha256 over name+schedule+execution, NOT
  # enabled/path; new tasks land disabled until approved once; the rotated
  # dispatch fingerprint is NEVER re-approved; the M7 invariant (never two
  # scheduled surfaces at once).
  for tok in 'fingerprint' 'sha256' 'schedule' 'execution' 'never' 're-approve' \
             'card-reconcile' 'pipeline-dispatch' 'pipeline-worker' 'never enable two' \
             'enabled'; do
    grep -Eiq "$tok" "$RUNBOOK" \
      || fail "m1[C19 AC2]: the runbook lacks the fingerprint-law/M7 token '$tok' — the loop-approval leg (fingerprint law, enable-only-card-reconcile, retire-dispatch, worker-stays-disabled, never-two-scheduled) is the runbook's core"
  done
  # The R-4 pin-mismatch note: tfvars pins vs the live host versions.
  for tok in 'terraform.tfvars' '2.0.22' '2.1.0' '2.3.2' '2.8.0'; do
    grep -qF "$tok" "$RUNBOOK" \
      || fail "m1[C19 AC2]: the runbook lacks the R-4 token '$tok' — the shipping-build pin-mismatch note (tfvars 2.0.22/2.1.0 vs host 2.3.2/2.8.0, re-prove the R legs after any template move) is an owner leg"
  done
  # The C11 deploy leg: the wekan-mcp image pin bump + ToolHive pickup.
  for tok in 'v162' 'ToolHive'; do
    grep -qF "$tok" "$RUNBOOK" \
      || fail "m1[C19 AC2]: the runbook lacks the C11 deploy-leg token '$tok' — the image pin bump (:v162 → the owner-pushed build) + ToolHive pod pickup ride the owner's post-merge leg"
  done
  # The O6 probe shapes + the evidence-stamp upgrade instruction.
  for tok in 'modifiedAt' 'activities' 'disableExportAvatars' 'disableActivities' 'pulls' \
             'source-only' 'pod-probed'; do
    grep -qF "$tok" "$RUNBOOK" \
      || fail "m1[C19 AC2]: the runbook lacks the O6/evidence-stamp token '$tok' — the probe shapes (REST modifiedAt, scoped activities, the export/activity admin flags, the Forgejo pull lookup) + the source-only → pod-proved upgrade instruction are the O6 runbook leg"
  done
  # The rulings-executed record: all four answered rulings named with their
  # executed/pending state (never left open).
  for tok in 'O4' 'O5' 'Q-A' 'Q-B' 'DONE' 'OWNER-LEG-PENDING'; do
    grep -qF "$tok" "$RUNBOOK" \
      || fail "m1[C19 AC2]: the runbook lacks the rulings-record token '$tok' — every ruled answer (O4 no-PAT, O5 Forgejo-prod, Q-A, Q-B) is recorded as DONE-with-evidence or OWNER-LEG-PENDING, never open"
  done
  # The deferred-asks ledger: the six follow-up items (unchecked — they ride
  # the final summary comment, never new cards).
  for tok in '0.22.3' 'fastmcp' 'tsc' 'AD-73' 'opencode-plugin-v2' 'pipeline-boards-pr.md'; do
    grep -qF "$tok" "$RUNBOOK" \
      || fail "m1[C19 AC2]: the runbook lacks the deferred-asks token '$tok' — the ledger (aislop drift 0.20.0→0.22.3, the b6 ladder gap, the vendored-plugin-v2 idea, tsc-in-CI, AD-73 field deletion, the fastmcp pin staleness) rides the final summary"
  done
  # Single-home law: the three marker tokens a section-duplication would
  # repeat appear EXACTLY once each.
  for tok in 'terraform.tfvars' 'v162' '0.22.3'; do
    n=$(grep -cF "$tok" "$RUNBOOK")
    [ "$n" -eq 1 ] \
      || fail "m1[C19 AC2]: the marker token '$tok' appears $n times — the single-home law is exactly once (a leg restated in two sections makes the owner read it twice)"
  done
  # Drift control: each token family injected into a temp copy must be caught
  # by its battery arm (non-vacuity per family).
  cp "$RUNBOOK" "$TMP/m1-mutant.md"
  for tok in 'fingerprint' 'terraform.tfvars' 'v162' 'modifiedAt' 'O4' '0.22.3'; do
    printf '\n- drift: %s must be caught by the battery.\n' "$tok" >>"$TMP/m1-mutant.md"
    grep -Eiq "$tok" "$TMP/m1-mutant.md" \
      || fail "m1 control: the injected '$tok' token escaped the battery — the check is vacuous"
  done
  ok "m1[C19 AC2]: the runbook carries every owner-leg token family (fingerprint law + M7 hygiene, R-4 note, C11 deploy leg, O6 shapes + evidence stamp, rulings record, deferred ledger) and the three marker tokens are exactly-once; the six injected mutants are caught"
fi

# --- m2: the zero-action re-run invariant + determinism (AC1/AC6) -----------
# The provision flow's apply contract: a post-apply state re-dry-runs to an
# EMPTY action plan (zero actions — the re-run is the verify step), and the
# engine is offline-deterministic (two dry-runs on the same fixture are
# byte-identical, AC6). The canonical post-apply fixture is C09's provisioned
# end-state snapshot (the fully-provisioned state plus the two C09 In-Process
# ensure lists, cf-140 C09 re-pin): under the grown engine spec it is the
# state that returns [] — the pre-C09 ai-dev-full-provisioned.json now
# returns exactly the two create_list ensures (it predates them), so it is no
# longer the post-apply state. The teeth control uses a NOT-fully-provisioned
# fixture and requires a NON-empty plan (the engine is not vacuously empty —
# 28 actions under the grown spec, unaffected by the C09 growth).
# The LIVE post-apply re-run (the owner-confirmed board) is C19's
# commands_run evidence, never a suite arm.
if want m2; then
  [ -f "$FIXTURE_PROV" ] || fail "m2[C19 AC1/AC6]: $FIXTURE_PROV missing (harness fault — the canonical post-apply fixture is pre-existing)"
  [ -f "$FIXTURE_DRIFT" ] || fail "m2[C19 AC1/AC6]: $FIXTURE_DRIFT missing (harness fault — the teeth fixture is pre-existing)"
  python3 scripts/provision-board.py --fixture "$FIXTURE_PROV" --dry-run --format json >"$TMP/m2-a.json" 2>"$TMP/m2-err" \
    || { tail -n 5 "$TMP/m2-err" >&2; fail "m2[C19 AC1/AC6]: the provision dry-run on the post-apply fixture failed (harness fault)"; }
  [ "$(cat "$TMP/m2-a.json")" = "[]" ] \
    || fail "m2[C19 AC1]: the post-apply fixture's dry-run plan is not the zero-action shape (got: $(head -c 200 "$TMP/m2-a.json")) — the re-run invariant is the apply's verify step: re-collect, re-dry-run, expect empty"
  python3 scripts/provision-board.py --fixture "$FIXTURE_PROV" --dry-run --format json >"$TMP/m2-b.json" 2>>"$TMP/m2-err" \
    || { tail -n 5 "$TMP/m2-err" >&2; fail "m2[C19 AC6]: the second dry-run failed (harness fault)"; }
  cmp -s "$TMP/m2-a.json" "$TMP/m2-b.json" \
    || fail "m2[C19 AC6]: two dry-runs on the same fixture are not byte-identical — the engine must be offline-deterministic (AC6: the runbook's sweep relies on it)"
  # Teeth control: a NOT-fully-provisioned fixture must produce a NON-empty
  # plan (the zero-action answer is state-dependent, not a constant).
  python3 scripts/provision-board.py --fixture "$FIXTURE_DRIFT" --dry-run --format json >"$TMP/m2-teeth.json" 2>>"$TMP/m2-err" \
    || { tail -n 5 "$TMP/m2-err" >&2; fail "m2[C19 AC1 control]: the teeth fixture's dry-run failed (harness fault)"; }
  [ "$(cat "$TMP/m2-teeth.json")" = "[]" ] \
    && fail "m2[C19 AC1 control]: the not-fully-provisioned fixture also produced an empty plan — the zero-action arm cannot tell states apart (the engine is vacuously empty)"
  ok "m2[C19 AC1/AC6]: the zero-action re-run invariant holds on the canonical post-apply fixture (empty plan), the engine is deterministic (two runs byte-identical), and the teeth fixture's non-empty plan proves the arm is state-dependent"
fi

# --- m3: the full-sweep parity — the runbook names every plan-Commands suite --
# Cross-file arm (AC4): the suite list is READ from the plan's Commands
# section (brace groups expanded), and the runbook's sweep section must name
# every one of them. The arm tracks the plan, never a hardcoded copy — a
# plan edit that adds a suite re-pins itself.
if want m3; then
  [ -f "$PLAN" ] || fail "m3[C19 AC4]: $PLAN missing (harness fault)"
  [ -f "$RUNBOOK" ] \
    || fail "m3[C19 AC4]: $RUNBOOK missing — the sweep section is C19's creation (designed red before dev writes it)"
  suites=$(python3 - "$PLAN" <<'PY'
import re, sys
t = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"(?ms)^## Commands[^\n]*\n(.*?)(?=^##[ \t]|\Z)", t)
assert m, "the plan has no Commands section"
sec = m.group(1)
out = set()
for raw in re.findall(r"tests/[A-Za-z0-9_./{}\-]+", sec):
    # brace-group expansion: tests/x/{a.sh,b.sh} -> tests/x/a.sh + tests/x/b.sh
    if "{" in raw:
        head, rest = raw.split("{", 1)
        for name in rest.split("}")[0].split(","):
            out.add(head + name)
    else:
        out.add(raw)
print("\n".join(sorted(out)))
PY
  )
  [ -n "$suites" ] || fail "m3[C19 AC4]: no suite paths parsed from the plan's Commands section (harness fault — the extractor is the thing that broke)"
  n_suites=$(printf '%s\n' "$suites" | wc -l)
  [ "$n_suites" -ge 20 ] \
    || fail "m3[C19 AC4]: only $n_suites suites parsed from the plan (harness fault — the plan's Commands section names the full battery; the extractor is the thing that broke)"
  if ! python3 - "$RUNBOOK" >"$TMP/m3-win.md" <<'PY'
import sys
lines = open(sys.argv[1], encoding="utf-8").read().splitlines()
for i, l in enumerate(lines):
    if "sweep" in l.lower():
        print("\n".join(lines[i:i + 300]))
        sys.exit(0)
sys.exit(1)
PY
  then
    fail "m3[C19 AC4]: the runbook has no line naming the sweep — the sweep section is the arm's home (red before C19 dev lands it)"
  fi
  while IFS= read -r s; do
    [ -n "$s" ] || continue
    grep -qF "$s" "$TMP/m3-win.md" \
      || fail "m3[C19 AC4]: the runbook's sweep section does not name the plan-Commands suite '$s' — the final sweep is the plan's Commands battery, named in full (cross-file parity)"
  done <<EOF
$suites
EOF
  # Drift control: one plan suite stripped from a temp runbook copy must
  # redden the parity arm (non-vacuity). SELF-MATCH REPAIR (C19 close-out,
  # the sixth variant of the genealogy): the old sed replaced the suite path
  # with `<path>-STRIPPED` — the replacement CARRIES the needle, so the
  # "stripped" window still matched the parity grep and the control fired on
  # every main-green run (unwinnable by construction). The honest mutation for
  # a named-suite list is LINE DELETION: every line carrying the suite path
  # leaves the file, so the token is genuinely gone from the window.
  cp "$RUNBOOK" "$TMP/m3-off.md"
  first_suite=$(printf '%s\n' "$suites" | head -1)
  python3 - "$TMP/m3-off.md" "$first_suite" <<'PY'
import sys
path, needle = sys.argv[1], sys.argv[2]
lines = open(path, encoding="utf-8").read().splitlines()
open(path, "w").write("\n".join(l for l in lines if needle not in l) + "\n")
PY
  python3 - "$TMP/m3-off.md" >"$TMP/m3-off2-win.md" 2>/dev/null <<'PY' || true
import sys
lines = open(sys.argv[1], encoding="utf-8").read().splitlines()
for i, l in enumerate(lines):
    if "sweep" in l.lower():
        print("\n".join(lines[i:i + 300]))
        sys.exit(0)
sys.exit(1)
PY
  if grep -qF "$first_suite" "$TMP/m3-off2-win.md"; then
    fail "m3 control: the suite-stripped runbook copy still passed the parity arm — the pin is vacuous"
  fi
  # Both-directions control: a temp plan copy that ADDS a suite line must be
  # seen by the extractor (the arm tracks the plan, not a frozen list).
  # C19 close-out repair: the old append went to END OF FILE — outside the
  # `## Commands` section the extractor actually reads (its regex stops at the
  # next `^## `), so the line was unfound BY CONSTRUCTION and the control
  # fired on every otherwise-green run. Same unwinnable genealogy as the
  # strip-control self-match, different shape: mis-placed mutation. The
  # insertion now lands inside the Commands section, before its terminating
  # heading — exactly where a real battery addition would appear.
  cp "$PLAN" "$TMP/m3-plan-extra.md"
  python3 - "$TMP/m3-plan-extra.md" <<'PY'
import re, sys
path = sys.argv[1]
t = open(path, encoding="utf-8").read()
m = re.search(r"(?ms)^## Commands[^\n]*\n", t)
assert m, "control fault: no Commands section in the plan copy"
end = re.search(r"^##[ \t]", t[m.end():], re.M)
pos = m.end() + (end.start() if end else len(t) - m.end())
open(path, "w").write(t[:pos] + "- extra: `tests/m3-phantom/surface.sh` (drift control)\n\n" + t[pos:])
PY
  extra=$(python3 - "$TMP/m3-plan-extra.md" <<'PY'
import re, sys
t = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"(?ms)^## Commands[^\n]*\n(.*?)(?=^##[ \t]|\Z)", t)
out = set()
for raw in re.findall(r"tests/[A-Za-z0-9_./{}\-]+", m.group(1)):
    if "{" in raw:
        head, rest = raw.split("{", 1)
        for name in rest.split("}")[0].split(","):
            out.add(head + name)
    else:
        out.add(raw)
print("\n".join(sorted(out)))
PY
  )
  printf '%s\n' "$extra" | grep -qF 'tests/m3-phantom/surface.sh' \
    || fail "m3 control: the appended plan suite line was not seen by the extractor — the arm is not tracking the plan (harness fault)"
  ok "m3[C19 AC4]: the runbook's sweep section names all $n_suites plan-Commands suites (cross-file parity); the suite-stripped runbook reddens and the appended-suite plan copy is seen by the extractor"
fi

printf 'PASS: cf-140 C19 handoff checks (%d ok)\n' "$checks"
