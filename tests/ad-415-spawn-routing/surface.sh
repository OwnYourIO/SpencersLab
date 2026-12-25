#!/usr/bin/env bash
# ad-415 — Coord=Dep Mgr spawn routing surface suite
# (2026/2026-12-ad-415-chore-reconciler-spawn-coord-dep-mgr, agent-test).
#
# Grep-span source<->mirror parity for the routing change, per
# chunks/C01.md "## Tests": the repo's roster pins stay the HOLD suites
# (agent-narratives N13 — roster presence + posture bullet; cf267-spawn-docs
# s5 — the spawn-roster section's citations; feat-step10-deploy-watch t4 —
# no deploy agent in the creation roster). This suite adds the NEW pins the
# chunk sanctions: the routing rule itself on the five spawn-roster surfaces,
# the no-hardcoded-option-id law, the stale-name retirement, and the
# fleet-table parity rows. Every leg names its C01 acceptance criterion.
#
# Legs:
#   r1 [C01 AC1] the five spawn-roster surfaces name agent-dep-coord as the
#      Coord=Dep Mgr target (source AND mirror), agent-board-coord still
#      reading as the default; the creation-roster grant facts survive; the
#      reconciler's "No other agent is launchable here" sentence survives;
#      the permissions.md row loses its false "plus the post-final-review
#      agent-deploy" leg.
#   r2 [C01 AC2] zero coord-dep-mgr hits across the five sources and their
#      mirrors — the value is consumed as the stamp "Dep Mgr" with live-
#      by-name resolution (the boards law).
#   r3 [C01 AC3] agent-board-coord-pr survives in boards SKILL.md only as a
#      dated historical citation (a retirement marker inside a ±250-char
#      window); planted live-name and dated-citation controls prove the arm
#      bites both ways.
#   r4 [C01 Q3] the agent-dep-coord fleet-table row joins the boards and
#      agents-role-plan tables (source AND mirror).
#   r5 [C01 AC7/Q2] the spawn-contract paragraph carries the Coord routing
#      and the Deployment-bit / PR-end-state wording in ONE passage — the
#      bit wording is not scoped away from a dep-coord spawn. Grep-level
#      co-presence only; the semantic scoping judgment stays with review.
#
# C02 writes no pin (chunk Tests: none new — the note is prose guidance; a
# grep found no existing AGENTS.md content pin near the "Agent-shell tooling
# recipes" home for it to disturb; C02 AC4's suite re-run covers the
# generate pass). C01 AC4 (agent-dep-coord.md byte-identical) and AC5
# (generate idempotence + git-status hygiene) stay dev/review-time git and
# rulesync checks — the plan's Commands, not suite legs.
#
# Red posture at the test tip (measured 2026-12-20, base 783ad8fd5): r1-r5
# are DESIGNED RED until C01 dev lands the routing prose — at base no
# surface names agent-dep-coord as a spawn target, the stamp is absent from
# the spawn contract, and the stale name sits live in the contract sentence.
# Baseline ledger (the zero-new-reds-by-attribution gate): agent-narratives
# 19/19 and cf267-spawn-docs 10/10 green at base (per-leg runs 2026-12-20).
# feat-step10-deploy-watch t10 reddens on this ticket's untracked folder +
# suite dir until the dated scope re-pin (AD-310 precedent) lands in the
# same commit — attribution: transient working-tree state, not a regression.
#
# Offline-deterministic text pins; no server, no board call, no rulesync run.
#
# Usage:
#   bash tests/ad-415-spawn-routing/surface.sh          # r1..r5
#   bash tests/ad-415-spawn-routing/surface.sh r2 r4    # subset (ids case-insensitive)
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BD_SRC=".rulesync/skills/boards-reconcile/SKILL.md"
BD_GEN=".opencode/skills/boards-reconcile/SKILL.md"
AG_SRC=".rulesync/subagents/agent-card-reconcile.md"
AG_GEN=".opencode/agents/agent-card-reconcile.md"
OV_SRC=".rulesync/rules/overview.md"
AGENTS_MD="AGENTS.md"
PM_SRC=".rulesync/skills/agents-sync/references/permissions.md"
PM_GEN=".opencode/skills/agents-sync/references/permissions.md"
RP_SRC=".rulesync/skills/agents-role-plan/SKILL.md"
RP_GEN=".opencode/skills/agents-role-plan/SKILL.md"

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 5); do WANT["r$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^r[1-5]$ ]] || fail "unknown check id '$a' (expected r1..r5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

TMP=$(mktemp -d /tmp/opencode/ad-415-spawn-routing.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

# --- passage extractors --------------------------------------------------------
# para = the blank-line-delimited paragraph containing the anchor, sec = the
# heading section (to the next heading of same/shallower level). Exit 3 =
# anchor absent, so a missing passage fails the leg with its message instead
# of grepping an empty stream.
cat >"$TMP/ext.py" <<'PY'
import re, sys

mode, path, arg = sys.argv[1], sys.argv[2], sys.argv[3]
lines = open(path, encoding="utf-8").read().splitlines()

if mode == "para":
    idx = next((i for i, ln in enumerate(lines) if arg in ln), None)
    if idx is None:
        out = None
    else:
        a = idx
        while a > 0 and lines[a - 1].strip():
            a -= 1
        b = idx
        while b + 1 < len(lines) and lines[b + 1].strip():
            b += 1
        out = "\n".join(lines[a:b + 1])
elif mode == "sec":
    pat = re.compile(arg)
    start = lvl = None
    for i, ln in enumerate(lines):
        m = re.match(r"^(#{1,6})\s", ln)
        if m and pat.search(ln):
            start, lvl = i, len(m.group(1))
            break
    if start is None:
        out = None
    else:
        out = [lines[start]]
        for ln in lines[start + 1:]:
            m = re.match(r"^(#{1,6})\s", ln)
            if m and len(m.group(1)) <= lvl:
                break
            out.append(ln)
        out = "\n".join(out)
else:
    raise SystemExit(f"unknown mode {mode!r}")

if out is None:
    sys.exit(3)
print(out)
PY

ext() { # ext MODE FILE ARG DST MSG — MSG is the fail text for an absent anchor
  python3 "$TMP/ext.py" "$1" "$2" "$3" >"$4" || fail "$5"
}

# --- r1 [C01 AC1]: the routing rule on the five spawn-roster surfaces ----------
if want r1; then
  # Surface 1+2: the boards spawn contract + creation roster (source AND mirror).
  for f in "$BD_SRC" "$BD_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    ext para "$f" '**The spawn contract**' "$TMP/r1-spawn.md" \
      "r1[$f]: no paragraph anchored '**The spawn contract**'"
    grep -qF 'agent-dep-coord' "$TMP/r1-spawn.md" \
      || fail "r1[C01 AC1]: $f's spawn-contract paragraph never names agent-dep-coord — the Coord=Dep Mgr target must land there (designed red until C01)"
    grep -qF 'Dep Mgr' "$TMP/r1-spawn.md" \
      || fail "r1[C01 AC1]: $f's spawn-contract paragraph never names the Coord stamp 'Dep Mgr' (designed red until C01)"
    grep -qF 'agent-board-coord' "$TMP/r1-spawn.md" \
      && grep -qF 'by default' "$TMP/r1-spawn.md" \
      || fail "r1[C01 AC1]: $f's spawn-contract paragraph lost the agent-board-coord default reading — every non-Dep-Mgr card still spawns it"
    ext para "$f" '**Creation roster and verbs' "$TMP/r1-roster.md" \
      "r1[$f]: no paragraph anchored '**Creation roster and verbs'"
    for needle in 'agent-board-coord' 'agent-variant-coord' 'agent-dep-coord' 'TOP-LEVEL' 'pipeline_status' 'pipeline_reconcile_state'; do
      grep -qF "$needle" "$TMP/r1-roster.md" \
        || fail "r1[C01 AC1]: $f's creation-roster paragraph lacks '$needle' — the roster grows to THREE names and the grant facts stay intact (designed red until C01)"
    done
  done
  # Surface 3: the reconciler agent's roster section (source AND mirror).
  for f in "$AG_SRC" "$AG_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    python3 "$TMP/ext.py" sec "$f" 'Spawn roster and engine verbs' >"$TMP/r1-rec.md" \
      || fail "r1[$f]: no 'Spawn roster and engine verbs' section"
    grep -qF 'agent-dep-coord' "$TMP/r1-rec.md" \
      || fail "r1[C01 AC1]: $f's spawn roster never names agent-dep-coord — the Coord=Dep Mgr target joins the roster (designed red until C01)"
    grep -qF 'agent-board-coord' "$TMP/r1-rec.md" \
      && grep -qF 'DEFAULT' "$TMP/r1-rec.md" \
      || fail "r1[C01 AC1]: $f's roster lost the agent-board-coord DEFAULT reading"
    grep -qF 'No other agent is launchable here' "$f" \
      || fail "r1[C01 AC1]: $f lost the 'No other agent is launchable here' sentence — the chunk keeps it untouched"
  done
  # Surface 4: the rules spawn sentence -> generated AGENTS.md (source AND mirror).
  for f in "$OV_SRC" "$AGENTS_MD"; do
    [ -f "$f" ] || fail "harness: $f missing"
    ext para "$f" 'spawns a fresh TOP-LEVEL' "$TMP/r1-ov.md" \
      "r1[$f]: no paragraph anchored 'spawns a fresh TOP-LEVEL'"
    grep -qF 'agent-dep-coord' "$TMP/r1-ov.md" \
      || fail "r1[C01 AC1]: $f's spawn-roster sentence never gains the Dep Mgr branch (agent-dep-coord) — designed red until C01"
    grep -qF 'agent-board-coord' "$TMP/r1-ov.md" \
      || fail "r1[C01 AC1]: $f's spawn-roster sentence lost the agent-board-coord default"
  done
  # Surface 5: the permissions.md reconciler row (source AND mirror).
  for f in "$PM_SRC" "$PM_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    line=$(grep -F '| agent-card-reconcile |' "$f") || fail "r1[$f]: no reconciler row in the matrix"
    printf '%s\n' "$line" >"$TMP/r1-pm.md"
    grep -qF 'agent-dep-coord' "$TMP/r1-pm.md" \
      || fail "r1[C01 AC1]: $f's reconciler row never names agent-dep-coord — the creation-roster sentence goes false with this change and must move with it (designed red until C01)"
    if grep -qF 'plus the post-final-review `agent-deploy`' "$TMP/r1-pm.md"; then
      fail "r1[C01 AC1]: $f's reconciler row still carries the stale 'plus the post-final-review agent-deploy' leg — the deploy-spawn path is retired (coord launches everywhere); the row reconciles it in the same change"
    fi
  done
  ok "r1[C01 AC1]: the routing rule reads on all five surfaces, source AND mirror — agent-dep-coord named, agent-board-coord default kept, grant facts + launchable sentence + reconciler row intact"
fi

# --- r2 [C01 AC2]: no hardcoded option id; the stamp + live-by-name law --------
if want r2; then
  for f in "$BD_SRC" "$BD_GEN" "$AG_SRC" "$AG_GEN" "$OV_SRC" "$AGENTS_MD" "$PM_SRC" "$PM_GEN" "$RP_SRC" "$RP_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    n=$(grep -cF 'coord-dep-mgr' "$f" || true)
    [ "$n" -eq 0 ] \
      || fail "r2[C01 AC2]: $f hardcodes the option id 'coord-dep-mgr' ($n hit(s)) — the value is consumed as the stamp 'Coord: Dep Mgr' with live-by-name resolution, never a hardcoded id (designed red until C01)"
  done
  for f in "$BD_SRC" "$BD_GEN"; do
    ext para "$f" '**The spawn contract**' "$TMP/r2.md" "r2[$f]: spawn-contract paragraph absent (see r1)"
    grep -qE 'live by name|list_custom_fields' "$TMP/r2.md" \
      || fail "r2[C01 AC2]: $f's spawn-contract paragraph never states the live-by-name resolution law for the Coord read (the dep-card carve-out's law; designed red until C01)"
  done
  ok "r2[C01 AC2]: zero coord-dep-mgr hits across the five sources and mirrors; the spawn contract carries the stamp consumption + the live-by-name law"
fi

# --- r3 [C01 AC3]: the stale name survives only as dated history ---------------
if want r3; then
  cat >"$TMP/stale.py" <<'PY'
import re, sys
MARK = re.compile(r"retired|2026-12-19|AD-386")
text = open(sys.argv[1], encoding="utf-8").read()
for m in re.finditer(re.escape("agent-board-coord-pr"), text):
    lo, hi = max(0, m.start() - 250), min(len(text), m.end() + 250)
    if not MARK.search(text[lo:hi]):
        print(text[lo:hi][:200])
        sys.exit(1)
sys.exit(0)
PY
  # Controls first (the t14 wave rule): the live-name plant must redden the
  # checker and the dated-citation plant must pass it, so the arm is provably
  # non-vacuous while the leg is designed red.
  printf 'checked => the PR end-state lane; unchecked => still `agent-board-coord-pr` unless the card asks\n' >"$TMP/r3-live.md"
  printf 'the predecessor `agent-board-coord-pr` (retired 2026-12-19, AD-386 C04) gave way to the survivors\n' >"$TMP/r3-dated.md"
  python3 "$TMP/stale.py" "$TMP/r3-live.md" >/dev/null 2>&1 \
    && fail "r3 control: a live-name copy PASSED the checker — the arm is inert" \
    || true
  python3 "$TMP/stale.py" "$TMP/r3-dated.md" >/dev/null 2>&1 \
    || fail "r3 control: a dated-citation copy was REJECTED — the belt overscopes (a dated historical citation is the sanctioned form)"
  for f in "$BD_SRC" "$BD_GEN"; do
    python3 "$TMP/stale.py" "$f" \
      || fail "r3[C01 AC3]: $f carries 'agent-board-coord-pr' as a live name — the sentence being rewritten fixes it (retired 2026-12-19, AD-386 C04); only a dated historical citation may remain (designed red until C01)"
  done
  ok "r3[C01 AC3]: agent-board-coord-pr survives in boards SKILL.md only as dated history, source AND mirror (controls proven)"
fi

# --- r4 [C01 Q3]: the fleet-table parity rows -----------------------------------
if want r4; then
  for f in "$BD_SRC" "$BD_GEN" "$RP_SRC" "$RP_GEN"; do
    [ -f "$f" ] || fail "harness: $f missing"
    grep -qE '^\| `agent-dep-coord` \|' "$f" \
      || fail "r4[C01 Q3]: $f's fleet-usage table has no agent-dep-coord row — the three-full-table-homes parity law (boards + agents-role-plan join; agents-role-coord already carries it; designed red until C01)"
  done
  ok "r4[C01 Q3]: the agent-dep-coord fleet-table row joins the boards and agents-role-plan tables, source AND mirror"
fi

# --- r5 [C01 AC7/Q2]: the bit wording reads onto a dep-coord spawn --------------
if want r5; then
  for f in "$BD_SRC" "$BD_GEN"; do
    ext para "$f" '**The spawn contract**' "$TMP/r5.md" "r5[$f]: spawn-contract paragraph absent (see r1)"
    for needle in 'agent-dep-coord' 'Deployment' 'PR end-state'; do
      grep -qF "$needle" "$TMP/r5.md" \
        || fail "r5[C01 AC7]: $f's spawn-contract paragraph lacks '$needle' — the Coord routing and the Deployment-bit/PR-end-state wording must share ONE passage so a checked bit reads onto a dep-coord spawn (designed red until C01)"
    done
  done
  ok "r5[C01 AC7/Q2]: the spawn contract carries Coord routing + the Deployment-bit/PR-end-state wording in one passage (grep-level co-presence; the semantic scoping stays a review judgment)"
fi

printf 'ad-415-spawn-routing surface: %d checks passed\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1