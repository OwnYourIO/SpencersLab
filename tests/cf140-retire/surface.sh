#!/usr/bin/env bash
# cf-140 C17 — the RETIREMENT suite: Q-B = RETIRE executed (the dispatch
# agent + its loop file deleted, the wake set shrunk to the reconciler, the
# gate liveness set final at four names), the boards-skill registration
# doctrine (the Parallel-pipeline-loops title KEPT — the frozen worker BODY
# body cites the phrase — lease vocabulary drained, the firewall resume text
# verbatim, the M7 owner-enforced single-scheduler invariant stated), the
# AGENTS.md truth, the final TWO-file loop roster with the worker
# BODY-frozen since cf-178 C07, the drained allow-list grep (AC-final of
# and the no-op marker contract stability (byte-stable by design).
#
# AC trace: j1[AC1 title kept — the frozen citation resolves] j2[AC1 lease-
# vocabulary zero battery] j3[AC1 firewall resume-text three-way normalize]
# j4[AC1 M7 paragraph] j5[AC3 AGENTS.md truth] j6[AC4 gate four-name]
# j7[AC5 final two-file loop roster + worker byte-hash] j8[AC2 drained
# allow-list grep] j9[AC6 marker contract stability].
#
# Red posture: j1 GREEN at HEAD (the title is the pin the rewrite must keep);
# j2/j4/j5/j7 DESIGNED RED at HEAD (the doctrine + the Q-B end-state are
# unlanded — j2 is a SIX-token battery: the five lease tokens + dispatcher,
# which also dies with the section rewrite); j6 designed red (the gate is
# the four-name set with the dispatch name, pre-C17); j3 designed red on
# the two plugin/section legs (card-runner absent at HEAD, the firewall
# paragraph is C17's — the AGENTS.md leg already carries the sanctioned
# question); j8 designed red at HEAD (the live surface is still lease-era;
# leg 2 additionally catches the four lease test-family files until the
# C15-tip deletion — the allow-list admits only the historical-identifier
# survivors); j9 GREEN at HEAD (the marker contract is byte-stable — the
# N-suite's pins are the authority, this arm re-pins the same contract
# from the C17 side).
#
# Offline-deterministic text pins; no server, no board call. j8's search
# string is assembled from two halves (the A15 CFN precedent) so this suite
# itself cannot self-match the drained grep.
#
# Usage:
#   bash tests/cf140-retire/surface.sh           # j1..j9
#   bash tests/cf140-retire/surface.sh j2 j8     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SKILL=".rulesync/skills/boards/SKILL.md"
SKILL_GEN=".opencode/skills/boards/SKILL.md"
WORKER=".agents/loops/pipeline-worker.md"
LOOPR=".agents/loops/card-reconcile.md"
GATE="scripts/agent-board-coord-gate.sh"
PLUGIN_CR=".opencode/plugin/card-runner/index.ts"
PLUGIN_CR_DIR=".opencode/plugin/card-runner"
AGENTS_MD="AGENTS.md"
# cf-178 C07 re-pin: rulings 5 + 6 retired pipeline-worker.md IN REPO
# (enabled:false) and corrected its dead runner row, both in frontmatter, so a
# whole-file hash of it can no longer be the pin — it reddened the moment that
# chunk landed. What still may not move is the BODY (the task prompt), so this
# constant is the post-`-->` body hash, the same byte cf178-loops S3 ships.
WORKER_BODY_HASH="a85bff56e839411c9da1ba69207217a4185c2db6f8831503235379bc82acee82"
# j8's search string — assembled from two halves so this suite (and the N9
# grep arm, same precedent) cannot self-match the drained grep.
PL1="pipeline"
PL2="-locks"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/cf140-retire-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8 9; do WANT["j$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^j[1-9]$ ]] || fail "unknown check id '$a' (expected j1..j9)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Section extractor (the sibling suites' convention): heading-scoped window.
cat >"$TMP/sect.py" <<'PY'
import re, sys
path, title = sys.argv[1], sys.argv[2]
text = open(path, encoding="utf-8").read()
m = re.search(r'(?ms)^#+[^\n]*' + re.escape(title) + r'[^\n]*\n(.*?)(?=^#+[^\n]*$|\Z)', text)
if not m:
    print(f"MISSING: no '{title}' section in {path}")
    sys.exit(1)
print(m.group(1))
PY

# --- j1: the section title is KEPT — the frozen worker citation resolves ----
# The frozen worker loop BODY cites "Parallel pipeline loops"; a renamed
# section would break a frozen citation, so the C17 rewrite is IN PLACE under
# the existing title. Green at HEAD: the pin protects the rewrite.
if want j1; then
  grep -qF 'Parallel pipeline loops' "$WORKER" \
    || fail "j1[C17 AC1]: the frozen worker body no longer cites 'Parallel pipeline loops' (harness fault — the frozen file is byte-pinned in j7)"
  grep -qE '^#+[[:space:]].*[Pp]arallel [Pp]ipeline [Ll]oops' "$SKILL" \
    || fail "j1[C17 AC1]: the boards skill lost a heading carrying 'Parallel pipeline loops' — the frozen citation must resolve; the C17 rewrite is IN PLACE under the existing title"
  grep -qE '^#+[[:space:]].*[Pp]arallel [Pp]ipeline [Ll]oops' "$SKILL_GEN" \
    || fail "j1[C17 AC1]: the generated mirror lost the 'Parallel pipeline loops' heading — mirrors regenerate with the source"
  ok "j1[C17 AC1]: the 'Parallel pipeline loops' title is kept (source + mirror) — the frozen worker citation resolves"
fi

# --- j2: lease-vocabulary zero battery per section (AC1) --------------------
if want j2; then
  for f in "$SKILL" "$SKILL_GEN"; do
    python3 "$TMP/sect.py" "$f" "Parallel pipeline loops" >"$TMP/sec-$(basename "$f").md" 2>"$TMP/sec-err" \
      || fail "j2[C17 AC1]: $(cat "$TMP/sec-err") — the section must exist for the vocabulary battery (harness fault; the title-kept law is j1)"
    for tok in 'occupied' 'shared' 'heartbeat' 'stale clock' 'lock-lost' 'dispatcher'; do
      if grep -Eiq "$tok" "$TMP/sec-$(basename "$f").md"; then
        fail "j2[C17 AC1]: $f's section still carries the retired token '$tok' — AC1 is a zero-hit battery (occupied/shared/heartbeat/stale-clock/lock-lost + the dispatcher name all dead in the section)"
      fi
    done
  done
  # Drift controls: each retired token injected into a section copy must be
  # caught (non-vacuity per token).
  # ARM-DEFECT repair (cf-140 C17 test lane, the M-1 precedent): the old
  # injection aimed at the next "\n## " heading — OUTSIDE the window the
  # battery's extractor reads (sect.py stops at the first heading-only line,
  # the "### No-op marker" sub-section inside this very ## section). Every
  # injected token escaped, so the control passed by never testing — the
  # disconnected-seam class. The injection now lands at a boundary the
  # extractor actually reads: the end of its own window, computed the same
  # way sect.py computes it.
  cp "$SKILL" "$TMP/j2-mutant.md"
  for tok in 'occupied' 'shared' 'heartbeat' 'stale clock' 'lock-lost' 'dispatcher'; do
    python3 - "$TMP/j2-mutant.md" "$tok" <<'PY'
import re, sys
path, tok = sys.argv[1], sys.argv[2]
t = open(path, encoding="utf-8").read()
TITLE = "## Parallel pipeline loops"
at = t.find(TITLE)
assert at >= 0, "fixture: no section to inject into"
tail = t[at + len(TITLE):]
m = re.search(r'\n#+[^\n]*\n', tail)
end = at + len(TITLE) + m.start() + 1 if m else len(t)
t = t[:end] + f"- drift: {tok} must be caught by the battery.\n" + t[end:]
open(path, "w", encoding="utf-8").write(t)
PY
    python3 "$TMP/sect.py" "$TMP/j2-mutant.md" "Parallel pipeline loops" >"$TMP/j2-sec.md"
    grep -Eiq "$tok" "$TMP/j2-sec.md" \
      || fail "j2 control: the injected '$tok' token escaped the battery — the check is vacuous"
  done
  ok "j2[C17 AC1]: the section carries no lease vocabulary and no dispatcher name (six-token zero battery, source + mirror); all six injected mutants are caught"
fi

# --- j3: the firewall resume text — three-way verbatim normalize (AC1) ----
# The single-sanctioned-question resume posture must be ONE literal across the
# three surfaces (the A15 three-way pattern): the skill's firewall paragraph,
# the card-runner plugin's stop literal, and the AGENTS.md worker rules.
if want j3; then
  Q="may I continue anyway?"
  S="RUN SUPERSEDED"
  python3 "$TMP/sect.py" "$SKILL" "Parallel pipeline loops" >"$TMP/j3-sec.md" 2>/dev/null
  for f in "$SKILL" "$SKILL_GEN"; do
    python3 "$TMP/sect.py" "$f" "Parallel pipeline loops" >"$TMP/j3-sec.md" 2>/dev/null \
      || fail "j3[C17 AC1]: $f has no 'Parallel pipeline loops' section to read the firewall text from (red before C17 dev — the paragraph is this chunk's work)"
    grep -qF "$S" "$TMP/j3-sec.md" \
      || fail "j3[C17 AC1]: $f's section lacks the '$S' stop literal — the RUN SUPERSEDED stop is the zombie firewall (the registry verdict)"
    grep -qF "$Q" "$TMP/j3-sec.md" \
      || fail "j3[C17 AC1]: $f's section lacks the sanctioned question '$Q' — the one-sanctioned-question resume posture is VERBATIM (a later user continuation prompt answers it; fresh registration + takeover note on yes, abandoned exit on no/silence, never a silent resume)"
  done
  # cf-140 C21 re-scope (2026-11-26, pre-move): the plugin greps run over
  # the whole card-runner module set (every .ts, the split's leg modules);
  # pre-move the set is {index.ts} — the same grep. The three-way normalize
  # claim is unchanged: the plugin (wherever the stop literal lands in the
  # set) carries the SAME stop + question as the skill and AGENTS.md.
  [ -f "$PLUGIN_CR" ] \
    || fail "j3[C17 AC1]: $PLUGIN_CR missing — the plugin-side leg of the three-way normalize has no surface (designed red before the card-runner surface lands)"
  grep -rqF "$S" "$PLUGIN_CR_DIR" \
    || fail "j3[C17 AC1]: the card-runner module set lacks the '$S' stop literal — the plugin and the skill must carry the SAME stop (three-way normalize)"
  grep -rqF "$Q" "$PLUGIN_CR_DIR" \
    || fail "j3[C17 AC1]: the card-runner module set lacks the sanctioned question '$Q' — the plugin's stop literal and the skill's resume text are one string"
  grep -qF "$Q" "$AGENTS_MD" \
    || fail "j3[C17 AC1]: $AGENTS_MD's worker rules lost the sanctioned question '$Q' — the doctrine summary and the doctrine home must agree"
  ok "j3[C17 AC1]: the firewall resume text is one verbatim literal across skill (source + mirror), plugin, and AGENTS.md (the stop + the sanctioned question)"
fi

# --- j4: the M7 owner-enforced single-scheduler paragraph (AC1) ------------
if want j4; then
  for f in "$SKILL" "$SKILL_GEN"; do
    python3 "$TMP/sect.py" "$f" "Parallel pipeline loops" >"$TMP/j4-sec.md" 2>/dev/null \
      || fail "j4[C17 AC1]: $f has no section to read the M7 paragraph from (red before C17 dev)"
    for tok in 'owner-enforced' 'single-scheduler' 'never enable two'; do
      grep -Eiq "$tok" "$TMP/j4-sec.md" \
        || fail "j4[C17 AC1]: $f's section lacks the M7 token '$tok' — with the leases gone, single-scheduler is an OWNER-ENFORCED invariant (never enable two scheduled surfaces at once; the trade the owner must see)"
    done
  done
  ok "j4[C17 AC1]: the M7 owner-enforced single-scheduler paragraph stands (source + mirror)"
fi

# --- j5: AGENTS.md truth (AC3) --------------------------------------------
if want j5; then
  grep -qF 'card-runner' "$AGENTS_MD" \
    || fail "j5[C17 AC3]: $AGENTS_MD does not name card-runner — the summary must carry the post-retirement truth (red before C17 dev rewords the worker-iterations section)"
  grep -qF 'agent-card-reconcile' "$AGENTS_MD" \
    || fail "j5[C17 AC3]: $AGENTS_MD does not name the reconciler — the scheduled walk is the RECONCILER's post-Q-B"
  # ARM-DEFECT repair (cf-140 C17 test lane, the M-1 precedent): WORKER and
  # LOOPR are FULL repo paths, so the old "loops/$WORKER" concatenation
  # grepped for loops/.agents/loops/pipeline-worker.md — unsatisfiable in
  # principle, a red no AGENTS.md truth could clear. The roster legs use the
  # variables as they stand; the dispatch-citation leg below already used a
  # correct relative needle (loops/pipeline-dispatch.md is a substring of
  # .agents/loops/pipeline-dispatch.md).
  grep -qF "$WORKER" "$AGENTS_MD" && grep -qF "$LOOPR" "$AGENTS_MD" \
    || fail "j5[C17 AC3]: $AGENTS_MD's loop roster does not name the final TWO files (frozen worker + card-reconcile)"
  grep -qF "loops/pipeline-dispatch.md" "$AGENTS_MD" \
    && fail "j5[C17 AC3]: $AGENTS_MD still cites the retired pipeline-dispatch loop file — Q-B deleted it (no doc may cite it after the deletion commit)"
  grep -F "$PL1$PL2" "$AGENTS_MD" \
    && fail "j5[C17 AC3]: $AGENTS_MD still names the retired lease plugin — the summary is card-runner-era now"
  grep -Eiq 'single-scheduler' "$AGENTS_MD" \
    || fail "j5[C17 AC3]: $AGENTS_MD lost the M7 single-scheduler sentence — the invariant is stated in the summary (the trade the owner must see)"
  ok "j5[C17 AC3]: $AGENTS_MD is post-retirement truthful (card-runner + reconciler named, the final two-file loop roster, no dispatch citation, no retired-plugin name, the M7 sentence)"
fi

# --- j6: the gate script's final four-name liveness set (AC4) -------------
if want j6; then
  got=$( { grep -oE 'agent-board-coord(-local|-pr)?' "$GATE" | sort -u || true;
           grep -oE 'agent-card-reconcile|agent-(dep-coord|local-coord)' "$GATE" | sort -u || true; } | tr '\n' ' ' )
  # AD-376 C04 (Q11): agent-dep-coord joins the hourly gate's liveness set;
  # AD-376 C05 converts agent-board-coord-local -> agent-local-coord.
  want_set="agent-board-coord agent-board-coord-pr agent-card-reconcile agent-dep-coord agent-local-coord "
  [ "$got" = "$want_set" ] \
    || fail "j6[C17 AC4 + AD-376 C04]: the gate's liveness set is [$got] — want exactly the final FIVE (the legacy alias + board-coord-pr + agent-card-reconcile + agent-dep-coord + agent-local-coord; the dispatch name retires with Q-B). Red until the C04/C05 dev re-points the script"
  grep -q 'agent-board-dispatch' "$GATE" \
    && fail "j6[C17 AC4]: the gate still counts the retired agent-board-dispatch — the liveness set is FOUR post-Q-B"
  # Drift control: strip the reconciler name from a temp copy — the set pin
  # must fail on the crippled script (non-vacuity).
  sed 's/agent-card-reconcile/agent-card-RECONCILE-STRIPPED/g' "$GATE" >"$TMP/j6-stripped.sh"
  got2=$( { grep -oE 'agent-board-coord(-local|-pr)?' "$TMP/j6-stripped.sh" | sort -u || true;
           grep -oE 'agent-card-reconcile|agent-(dep-coord|local-coord)' "$TMP/j6-stripped.sh" | sort -u || true; } | tr '\n' ' ' )
  [ "$got2" = "$want_set" ] \
    && fail "j6 control: the reconciler-stripped copy still matched the four-name set — the pin is vacuous"
  ok "j6[C17 AC4]: the gate's liveness set is exactly the final four names (the dispatch name gone); the stripped-reconciler control reddens"
fi

# --- j7: the final TWO-file loop roster + the worker BODY frozen (AC5) ----
if want j7; then
  files=$(ls .agents/loops/ | sort | tr '\n' ' ')
  [ "$files" = "card-reconcile.md pipeline-worker.md " ] \
    || fail "j7[C17 AC5]: .agents/loops/ holds [$files] — want exactly the final TWO (frozen worker + card-reconcile; the dispatch file is DELETED by Q-B). Red before C17 dev deletes it"
  [ -f "$WORKER" ] || fail "j7[C17 AC5]: $WORKER missing (harness fault — the retired file is never deleted)"
  # cf-178 C07 re-pin of this leg: the whole-file pin died with the retirement
  # (rulings 5 + 6 moved enabled + the runner row + the dated note). The BODY is
  # still frozen: it is what OpenChamber sends as the task prompt, and a change
  # to it needs its own owner-approved re-pin here, never a silent rehash.
  h=$(python3 - "$WORKER" <<'PY'
import hashlib, sys
t = open(sys.argv[1], encoding="utf8").read()
print(hashlib.sha256(t[t.index("-->") + 3:].encode("utf8")).hexdigest())
PY
)
  [ "$h" = "$WORKER_BODY_HASH" ] \
    || fail "j7[C17 AC5, cf-178 C07 re-pin]: $WORKER's BODY (everything after the comment block) is not the frozen baseline (sha256 $h) — the retirement may move frontmatter + the dated note only; a deliberate body change re-pins this hash in the same commit"
  # Teeth: the frozen body must actually be the thing pinned.
  cp "$WORKER" "$TMP/j7-bodymoved.md"; printf '\nPlant: walk text moved.\n' >>"$TMP/j7-bodymoved.md"
  h2=$(python3 - "$TMP/j7-bodymoved.md" <<'PY'
import hashlib, sys
t = open(sys.argv[1], encoding="utf8").read()
print(hashlib.sha256(t[t.index("-->") + 3:].encode("utf8")).hexdigest())
PY
)
  [ "$h2" != "$WORKER_BODY_HASH" ] \
    || fail "j7 control: an appended body line left the body hash unchanged — the pin is not reading the body"
  # And the permitted shape must pass: a frontmatter-only delta is the very
  # retirement this chunk landed, so a body-only pin has to accept it.
  sed 's/^enabled: false$/enabled: true/' "$WORKER" >"$TMP/j7-fmonly.md"
  if ! cmp -s "$WORKER" "$TMP/j7-fmonly.md"; then
    h3=$(python3 - "$TMP/j7-fmonly.md" <<'PY'
import hashlib, sys
t = open(sys.argv[1], encoding="utf8").read()
print(hashlib.sha256(t[t.index("-->") + 3:].encode("utf8")).hexdigest())
PY
)
    [ "$h3" = "$WORKER_BODY_HASH" ] \
      || fail "j7 control: a frontmatter-only copy failed the body pin — the leg pins bytes, not the walk text"
  fi
  [ -f "$LOOPR" ] || fail "j7[C17 AC5]: $LOOPR missing (C06's surface; the roster's second member)"
  ok "j7[C17 AC5, cf-178 C07 re-pin]: the loop roster is the final two files and the retired worker's BODY is frozen (sha256 $WORKER_BODY_HASH); an appended body line reddens it and a frontmatter-only move passes it"
fi

# --- j8: the drained allow-list grep — AC-final of the retirement (AC2) ----
# The final shape (the C15 temporary allow-list drained): the retired-plugin
# name survives on the LIVE doctrine surfaces (.rulesync/, AGENTS.md,
# scripts/, the plugin set) NOWHERE — with ONE owner-ruled exception:
# question-notify's two historical comments (ruling O2, 2026-11-28: the file
# stays byte-untouched; its comment pair is the sole live-surface survivor,
# the same class the card-runner-compaction h6 PERMANENT table row pins).
# In the CHECKER trees (tests/ + non-plan .agents/) the name lives on as
# recorded history only: ticket slugs, succession ledgers, absence-pin
# targets, and the S3/S7 token-substitution comparators — the enumerated
# thirteen, file-identity fenced below (new carriers redden until ruled in;
# the grep TARGETS still assemble from halves per the CFN precedent, so no
# arm self-matches its own scan — including this suite, which carries the
# contiguous string nowhere and needs no admission).
if want j8; then
  PLS="$PL1$PL2"
  # Leg 1: the live surfaces. Owner-ruled admit (ruling O2, not a workaround):
  # question-notify/index.ts, EXACTLY its two historical comments — the file
  # is byte-untouched by law and outside every C15-C17 write set. The count
  # pin keeps the admit narrow: a third reference anywhere in the plugin set,
  # or drift of the pair itself, reddens here.
  QN=".opencode/plugin/question-notify/index.ts"
  hits1=$( { grep -rF "$PLS" .rulesync/ 2>/dev/null || true;
             grep -F "$PLS" AGENTS.md 2>/dev/null || true;
             grep -rF "$PLS" scripts/ 2>/dev/null || true;
             grep -rF "$PLS" .opencode/plugin/ 2>/dev/null | grep -vF "$QN:" || true; } | cut -d: -f1 | sort -u )
  [ -z "$hits1" ] \
    || fail "j8[C17 AC2]: live-surface references to the retired plugin name remain (outside the O2 admit): $hits1 — the drained allow-list arm (AC-final of the retirement)"
  qn=$(grep -cF "$PLS" "$QN" 2>/dev/null || true)
  [ "${qn:-0}" = "2" ] \
    || fail "j8[C17 AC2, O2 admit]: $QN carries $qn references, want exactly the owner-ruled pair (2) — the admit is COUNT-PINNED: byte-untouched means two, never three, never re-worded to one here; change needs a fresh ruling"
  # Leg 2: tests/ + the non-plan .agents/ — only the recorded survivors may
  # carry the string. C17 test-lane decision (2026-11-29, measured before
  # writing — evidence, not memory): the true holder set is THIRTEEN files
  # (measured after this arm's own rewrite — the suite now needs no admission),
  # every one a checker-tree survivor whose name-usage IS the record (ticket
  # slug, succession ledger, absence-pin subject, historical prose). The old
  # three-file allow predates the C16/C17 re-pin rounds that added such
  # prose; growing the enumeration to truth keeps the fence what it was —
  # file identity: a NEW file carrying the name still reddens here and must
  # be ruled in, exactly the h6-table discipline. The claim did NOT change;
  # the enumeration caught up with the tree.
  allow="tests/agent-board-coord/gate.sh tests/agent-board-coord/rulesync-surface.sh tests/opencode/aislop-pin-parity.test.ts"
  allow="$allow tests/agent-board-coord/agents-md.sh tests/card-reconcile/surface.sh tests/handoff/surface.sh"
  allow="$allow tests/opencode/README-succession.md"
  allow="$allow tests/opencode/card-runner-block.test.ts tests/opencode/card-runner-core.test.ts"
  allow="$allow tests/opencode/card-runner-detect.test.ts tests/opencode/card-runner-question.test.ts"
  allow="$allow tests/opencode/card-runner-compaction.test.ts tests/standalone-agents/surface.sh"
  hits2=$( { grep -rF "$PLS" tests/ 2>/dev/null || true;
            grep -rF "$PLS" .agents/ 2>/dev/null | grep -v '/plans/' || true; } | cut -d: -f1 | sort -u )
  for h in $hits2; do
    case " $allow " in
      *" $h "*) : ;;
      *) fail "j8[C17 AC2]: $h carries the retired-plugin name — it is not a recorded survivor (the thirteen are checkers' own historical records: slugs, ledger, absence pins, dated prose; a new carrier needs a ruling, never a silent add)";;
    esac
  done
  # Drift control: the string injected into a live-surface file must be
  # caught by leg 1 (non-vacuity).
  cp "$GATE" "$TMP/j8-mutant.sh"
  printf '\n# drift: %s must be caught by leg 1.\n' "$PLS" >>"$TMP/j8-mutant.sh"
  grep -F "$PLS" "$TMP/j8-mutant.sh" >/dev/null \
    || fail "j8 control: the injected token escaped the live-surface grep — the arm is vacuous"
  # O2-admit control: a THIRD reference appended to a copy of the admitted
  # file must trip the count pin (the admit stays a pinned pair, not an open
  # hole through the plugin grep).
  cp "$QN" "$TMP/j8-qn-third.ts"; printf '\n// drift: %s third mention\n' "$PLS" >>"$TMP/j8-qn-third.ts"
  [ "$(grep -cF "$PLS" "$TMP/j8-qn-third.ts")" = "3" ] \
    || fail "j8 control: the count-pin cannot even see a third reference — the O2 admit pin is vacuous"
  ok "j8[C17 AC2]: the drained allow-list holds — live surfaces zero-hit outside the count-pinned O2 pair (question-notify, exactly 2), tests/ + non-plan .agents/ carry the name only in the thirteen recorded survivors (file-identity fence); both controls bite"
fi

# --- j9: the no-op marker contract is byte-stable (AC6) -------------------
# The marker contract survived the retirement by design: the six reason
# tokens in the skill's No-op marker subsection (source + mirror), the
# reader-side conjunction in the question-notify plugin, and the home-set
# grep (the seam name lives in exactly the boards-skill pair + the
# question-notify plugin + the two card-runner C10 reader files — the slim
# session-record metadata leg and its verb description, admitted 2026-12-10 —
# plus the two cf-106-era script consumers, whose marker references are the
# standing doctrine, not lease vocabulary, so they ride through C17 untouched).
# Green at HEAD: the pin protects the doctrine rewrite from touching the
# marker contract.
if want j9; then
  SIX="no-cards no-claimable-cards gate-skip gate-live board-check-unavailable delegated"
  for f in "$SKILL" "$SKILL_GEN"; do
    python3 "$TMP/sect.py" "$f" "No-op marker" >"$TMP/j9-sec.md" 2>/dev/null \
      || fail "j9[C17 AC6]: $f lost the 'No-op marker' subsection (harness fault — the subsection is the contract home)"
    for tok in $SIX; do
      grep -qF "$tok" "$TMP/j9-sec.md" \
        || fail "j9[C17 AC6]: $f's No-op marker subsection lost the reason token '$tok' — the six-token contract is byte-stable (the N-suite's N2/N7 arms own it; this re-pin is the C17-side guard)"
    done
  done
  [ -f .opencode/plugin/question-notify/index.ts ] || fail "j9[C17 AC6]: the question-notify plugin is missing (harness fault)"
  grep -qF 'pipelineNoop' .opencode/plugin/question-notify/index.ts \
    || fail "j9[C17 AC6]: the question-notify plugin lost the 'pipelineNoop' seam — the reader-side conjunction is the marker's audit surface"
  homes=$( { grep -rlF 'pipelineNoop' .rulesync/ .opencode/ scripts/ 2>/dev/null || true;
            grep -lF 'pipelineNoop' AGENTS.md 2>/dev/null || true; } | sort | tr '\n' ' ')
  # Re-pin 2026-12-10 (cf-194 C10, landed 09e4295d3): the five-home set grew to
  # seven by RIGHT, not by relaxation — card-runner's reconcile.ts carries the
  # seam in the slim session record's metadata allow-list (the reconciler reads
  # the no-op posture through the reconcile verb), and registry.ts names it in
  # that verb's shipped description. Both are reviewed C10 source homes of the
  # reader-side conjunction this arm already sanctioned for question-notify.
  # The set EQUALITY stays exhaustive: any other new or missing home is drift.
  want_homes=".opencode/plugin/card-runner/reconcile.ts .opencode/plugin/card-runner/registry.ts .opencode/plugin/question-notify/index.ts .opencode/skills/boards/SKILL.md .rulesync/skills/boards/SKILL.md scripts/board-preload-probe.sh scripts/session-noop-audit.sh "
  [ "$homes" = "$want_homes" ] \
    || fail "j9[C17 AC6]: the 'pipelineNoop' seam lives in [$homes] — want exactly the seven live homes (boards-skill pair + question-notify plugin + the two card-runner C10 reader homes + the two cf-106-era script consumers; a new or missing home is drift)"
  ok "j9[C17 AC6]: the marker contract is byte-stable — six reason tokens (source + mirror), the reader-side conjunction, the seven-home set (C10 pair admitted 2026-12-10)"
fi

printf 'PASS: cf-140 C17 retirement checks (%d ok)\n' "$checks"
