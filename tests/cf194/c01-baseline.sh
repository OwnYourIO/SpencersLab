#!/usr/bin/env bash
# C01 — baseline gate honesty. C01's deliverable is test-suite text (three
# stale pins plus this ticket's scope admits), so this suite pins what the
# repaired suites cannot pin about themselves: that each widened pin still
# agrees with the surface it pins, and that the admit lines live inside the
# blocks that read them. A later silent re-drift — a pin moved back, an admit
# line dropped, an admit widened into a catch-all — reddens here.
#
# Ground truth for the git-rows pins: commit `a5c16116c` (owner ruling
# 2026-12-04) made `git add`/`git commit` allows on agent-dev-pr; the suites
# are the lagging side (plan Facts 4, DECISIONS D24, D45). Posture now that C01
# has landed: b1-b7 hold green and redden on any re-drift; b9 pins that
# agent-perms A9's slug list keeps naming this ticket (without it the three
# admits can drift apart in silence); b8 is opt-in and accepts a suite that is
# red only on one of the four annotated FOREIGN arms (DECISIONS D40/D46 —
# handoff H9, cf96-tz t3, rulesync-surface c19/c24), rejecting any other red.
# The C07 between-states annotation (c11/c9/c12) was retired once C07 landed.
#
# Run: bash tests/cf194/c01-baseline.sh
#      CF194_RUN_SUITES=1 bash tests/cf194/c01-baseline.sh   (+ the six suites)
set -euo pipefail
source "$(dirname "$0")/lib.sh"

LIB="$TMP/lib.py"

# --- b1: the live agent rows are the ground truth the pins must move to -----
for f in "$DEV_PR_SRC" "$DEV_PR_GEN"; do
  [ -f "$f" ] || fail "b1: $f missing"
  python3 - "$f" "$LIB" <<'PY' || fail "b1: agent-dev does not carry the git add / git commit allows (AD-296 C03: the single implementer)"
import json, sys, subprocess
path, lib = sys.argv[1], sys.argv[2]
rows = json.loads(subprocess.run([sys.executable, lib, "perms", path], check=True,
                                 stdout=subprocess.PIPE).stdout)
for res in ("git add *", "git commit *"):
    eff = [r["effect"] for r in rows if r.get("action") == "shell" and r.get("resource") == res]
    assert eff == ["allow"], f"{path}: {res} effects {eff}, want exactly ['allow']"
PY
done
ok "b1: agent-dev source and mirror both answer allow for 'git add *' and 'git commit *'"

# --- b2: the agent-perms A11 tuple agrees with those live rows --------------
python3 - "$PERMS_SH" "$DEV_PR_SRC" "$LIB" <<'PY' || fail "b2: tests/agent-perms/surface.sh DEV_SUFFIX disagrees with the live agent rows (the A11 drift C01 removes, or a re-drift of it)"
import json, re, sys, subprocess
suite, agent, lib = sys.argv[1:4]
text = open(suite, encoding="utf-8").read()
m = re.search(r"^DEV_SUFFIX = \{.*?^\}", text, re.S | re.M)
assert m, "no DEV_SUFFIX block found in the suite"
env = {"sh": lambda res, eff: {"action": "shell", "resource": res, "effect": eff},
       # D89 re-pin: main's cf-178 era hoisted the credential row into the named
       # constant PR_CRED, which DEV_SUFFIX now references; the exec env must
       # carry it or the tuple read dies in a NameError the arm reports as drift.
       "PR_CRED": {"action": "shell", "resource": "git credential fill*", "effect": "allow"}}
# AD-296 C07 re-pin: the agentdev entry DERIVES its deny rows from GIT_SHARED
# (the canonical floor's single home), so the exec env must carry that constant
# too — the same hoisted-constant disease as PR_CRED above.
g = re.search(r"^GIT_SHARED = \[.*?^\]", text, re.S | re.M)
assert g, "no GIT_SHARED block found in the suite"
exec(compile(g.group(0), "<GIT_SHARED>", "exec"), env)
exec(compile(m.group(0), "<DEV_SUFFIX>", "exec"), env)
WRITE = ("git add *", "git commit *")
live = {r["resource"]: r["effect"] for r in json.loads(
    subprocess.run([sys.executable, lib, "perms", agent], check=True, stdout=subprocess.PIPE).stdout)
    if r.get("action") == "shell" and r.get("resource") in WRITE}
for variant in ("devpr", "devlocal"):
    tup = {r["resource"]: r["effect"] for r in env["DEV_SUFFIX"][variant] if r["resource"] in WRITE}
    if variant == "devpr":
        assert tup == live, f"tuple says {tup}, the live rows say {live}"
    else:
        assert tup == {w: "deny" for w in WRITE}, f"devlocal pair moved: {tup} (only -pr got the ruling)"
PY
ok "b2: the A11 tuple equals the live agent rows on devpr and keeps devlocal denied"

# --- b3: the comment above the tuple states the ruling it encodes ----------
python3 - "$PERMS_SH" <<'PY' || fail "b3: the DEV_SUFFIX comment no longer states the ALLOW ruling for -pr with a date, or lost the -local deny"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
i = text.index("DEV_SUFFIX = {")
head = text[max(0, i - 1400):i]
block = "\n".join(line for line in head.splitlines() if line.strip().startswith("#"))[-900:]
# D89 re-pin: the ticket-era arm barred the literal "sole committer" anywhere in
# the window. Main's comment lawfully CARRIES that phrase as dated history
# ("cf-76 C02 (D7): ... the coordinator is the sole committer") inside a longer
# block that then states the superseding rulings (2026-12-04, cf-178 ruling 9).
# Barring a history citation would reject main's own documented law. The live
# invariants that survive any rewording: a dated ruling names the change, the
# comment states the -pr pair as ALLOW, and the -local deny posture is stated.
assert re.search(r"2026-12-04|cf-178", block), "the comment names no ruling date for the -pr add/commit pair"
assert "ALLOW" in block, "the comment no longer states the -pr add/commit ALLOW posture beside the tuple"
assert "-local" in block, "the comment no longer states the -local deny twin"
PY
ok "b3: the DEV_SUFFIX comment dates the ruling (2026-12-04 / cf-178 ruling 9), states the -pr ALLOW and the -local deny beside the tuple"

# --- b4: standalone-agents S2 sanctioned delta is admin-tier delta-aware ------
# AD-296 C02/C03 re-pin: the cf-58 giteffect.py want table (the -local/-pr
# add/commit asymmetry) retired with the standalone family collapse — the
# sanctioned delta is now the admin-tier effect row, pinned by S2's action-keyed
# comparator (deny on dev, ask on admin). This leg keeps the audit habit: the
# comparator must key the ACTION, not the resource (a resource filter matches
# nothing and makes the delta vacuous).
python3 - "$STANDALONE_SH" <<'PY' || fail "b4: S2's sanctioned-delta comparator is missing or keys the resource instead of the action (a vacuous delta is the drift this audit exists for)"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r'str\(r\.get\("action", ""\)\) == "admin\*"', text)
assert m, "S2 carries no action-keyed admin* delta comparator"
assert re.search(r'want deny', text) and re.search(r'want ask', text), \
    "S2's delta expectations (dev deny / admin ask) are not both pinned"
PY
ok "b4: S2's sanctioned delta is the action-keyed admin-tier row (deny on dev, ask on admin)"

# --- b5: noop-marker N3's scan shape and the documented reader-path state ---
N3W=$(py window "$NOOP_SH" n3)
# D89 re-pin: the ticket-era arm asserted N3 ADMITS the two plugin reader paths
# by exact name. Main's shipped N3 does not — its own header documents the pair
# as the cause of its (foreign, pre-existing) red: "the marker key appears in
# .opencode/plugin/card-runner/{reconcile,registry}.ts, beyond the two
# normative homes plus the reader N3 allows", with the red kept alive by the
# D58 first-red identity check. Silently adding allows there would overwrite
# main's annotated state, so the arm pins the SHAPE: three roots walked, the
# fabricated-home control alive, both reader paths still NAMED in the arm.
# Whether the readers get admitted is a coordinator/chunk question, not this
# baseline arm's to decide.
# main's header names the pair brace-shorthand: {reconcile,registry}.ts
{ grep -qF 'reconcile,registry' "$NOOP_SH" || grep -qF '.opencode/plugin/card-runner/reconcile.ts' "$NOOP_SH"; } \
  || fail "b5: noop-marker no longer names the reconcile/registry reader pair anywhere (its documented reader-drift record moved — re-read the N3 header before trusting its red)"
case "$N3W" in
  *"grep -rl 'pipelineNoop' .rulesync .opencode skills"*) : ;;
  *) fail "b5: N3's stray scan no longer walks all three roots — an admit is a path admit, never a scan-scope narrowing" ;;
esac
printf '%s' "$N3W" | grep -q 'strays\.py' || fail "b5: N3's fabricated-second-home control block is gone (the control is what proves the widened list still bites)"
ok "b5: N3 walks all three roots, keeps its fabricated-home control, and names both cf-140 reader paths (main documents their drift; admits stay a coordinator question)"

# --- b6: the three scope walkers admit this ticket's folder -----------------
ADMIT="$FOLDER/*"
for spec in "$GATE_SH|t14" "$RULESYNC_SH|c8" "$AGENTSMD_SH|c7"; do
  file=${spec%%|*}; arm=${spec##*|}
  case "$(py window "$file" "$arm")" in
    *"$ADMIT"*) : ;;
    *) fail "b6: $file arm $arm does not admit this ticket's plan folder (the once-per-ticket D9 admit; every walker that reads changed paths needs it)" ;;
  esac
done
ok "b6: gate.sh t14, rulesync-surface.sh c8 and agents-md.sh c7 each carry the literal admit for this ticket's folder"

# --- b7: the admits stay path-scoped, never a catch-all --------------------
PROBE=".agents/plans/2026/2026-12-cf-999-bug-scope-probe-not-declared/*"
for spec in "$GATE_SH|t14" "$RULESYNC_SH|c8" "$AGENTSMD_SH|c7"; do
  file=${spec%%|*}; arm=${spec##*|}
  w=$(py window "$file" "$arm")
  case "$w" in
    *"$PROBE"*) fail "b7: $file arm $arm admits a probe folder no chunk declared — the scope guard lost its teeth" ;;
  esac
  printf '%s' "$w" | grep -Eq '\*\)[[:space:]]*(fail|return 1)' || fail "b7: $file arm $arm lost its reject-all default"
  printf '%s' "$w" | grep -q 'tests/\*' || fail "b7: $file arm $arm no longer admits tests/* (a test wave would trip its own scope guard)"
done
ok "b7: every widened walker keeps a reject-all default, admits no undeclared probe path, and still admits tests/*"

# --- b9: agent-perms A9's slug list still names this ticket ---------------
# b6 proves the three admits EXIST and A9 proves every slug IN ITS LIST is
# admitted by all three walkers — but nothing pinned the reverse direction, so
# deleting this ticket's slug from A9's list would let the three admits drift
# apart in silence (a later chunk drops one literal, A9 no longer looks, and all
# three walkers stay green on a two-of-three set). Static arm, so it runs before
# the slow suite drives below.
TICKET_SLUG="${FOLDER##*/}"
A9LINE=$(grep -m1 -E '^[[:space:]]*for slug in ' "$PERMS_SH" || true)
[ -n "$A9LINE" ] || fail "b9: no 'for slug in' list found in $PERMS_SH — A9's three-walker coherence check cannot be located, so its ok line proves nothing"
case "$A9LINE" in
  *"$TICKET_SLUG"*) : ;;
  *) fail "b9: agent-perms A9's slug list no longer names $TICKET_SLUG — the three admits can now drift apart silently (the coherence D40 established)" ;;
esac
NSLUG=$(printf '%s' "$A9LINE" | grep -o -- "$TICKET_SLUG" | wc -l)
[ "$NSLUG" -eq 1 ] || fail "b9: $TICKET_SLUG appears $NSLUG times in the A9 slug list, want exactly once (a duplicate hides a list edit)"
ok "b9: A9's slug list names $TICKET_SLUG exactly once, so the three walkers' admits stay coupled"

# --- b8: the suites themselves (opt-in: the walkers regenerate) ------------
# DECISIONS D46 re-scopes "the suite exits 0" to "green except the annotated
# arms". RE-DERIVED for the D89 recon base (F41: a foreign-red list measured on
# the old base does not transfer): handoff H9 and cf96-tz t3 stay annotated
# foreign; noop-marker N3 is NEW here (main's own generation re-home citations
# of the marker outside this matcher's two normative paths — pre-existing on
# the branch's base commit, proven by this branch touching no skill); the old
# rulesync-surface c19/c24 tolerance is RETIRED (both arms measure green on this
# base: c19 is now the splice-view-hardened arm, and a green arm kept on the
# allow-list would only tolerate its future regression). The posture stays
# reject-any-other-red: the allow-list matches the FAIL line's ARM ID TOGETHER
# WITH ITS SUITE, so a fresh red anywhere — including inside an allowed suite —
# still reddens b8. run_suite is reused (one matcher, the same one every other
# chunk's gate uses); the classification only reads its output.
foreign_arm() {
  case "$1" in
    */noop-marker*) printf '%s' "$2" | grep -qE '^FAIL: N3\[' ;;
    */handoff*) printf '%s' "$2" | grep -qE '^FAIL: H9\[' ;;
    */cf96-tz*) printf '%s' "$2" | grep -qE '^FAIL: t3\[' ;;
    *) return 1 ;;
  esac
}
for s in tests/agent-perms/surface.sh tests/standalone-agents/surface.sh \
         tests/noop-marker/surface.sh tests/agent-board-coord/rulesync-surface.sh \
         tests/agent-board-coord/agents-md.sh tests/provider-loops/surface.sh; do
  if out=$(run_suite "$s" 2>&1); then
    case "$out" in
      skip:*) skip "b8: $s not driven (CF194_RUN_SUITES=1 drives all six)" ;;
      *) ok "b8: $s exit 0" ;;
    esac
  else
    # Classify on the SUITE's own arm line, never on run_suite's wrapper line
    # ("FAIL: suite <path> failed"), so a suite that produced no arm-level FAIL
    # cannot be excused, and the quoted reason is the arm the reviewer needs.
    # Each grep is `|| true`-guarded: under `set -o pipefail` a no-match grep
    # fails the whole substitution, and the assignment would abort the suite
    # silently exactly when a driven suite died without printing an arm line —
    # the one case this branch exists to report.
    LAST=$(printf '%s\n' "$out" | { grep '^FAIL:' || true; } | { grep -v '^FAIL: suite ' || true; } | tail -1)
    if [ -n "$LAST" ] && foreign_arm "$s" "$LAST"; then
      ok "b8: $s red on an annotated FOREIGN arm only (D40/D46, not this plan's): ${LAST:0:110}"
    else
      printf '%s\n' "$out" >&2
      fail "b8: $s is red on an arm outside the annotated foreign set (noop-marker N3, handoff H9, cf96-tz t3 — re-derived for the D89 base) — unexpected red: ${LAST:-no arm-level FAIL line captured}"
    fi
  fi
done

printf '%s: %d checks\n' "$(basename "$0")" "$CHECKS"
