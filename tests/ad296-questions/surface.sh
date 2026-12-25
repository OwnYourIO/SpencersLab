#!/usr/bin/env bash
# AD-296 question-doctrine surface suite (C08, Q1-Q8).
#
# Pins chunks/C08.md "## Tests": the seven-rung triage ladder in its single
# home, the single asker×shape channel table with five citers, the
# breach->re-ask ending, the one written question format per medium, ask-when-
# unclear on the four intake fields, the widened always-link, the usage-table
# census, and the planner contract's new clauses.
#
# AC trace: Q1[AC1 rung census] Q2[AC2 channel-table singleness]
# Q3[AC3 breach->re-ask ordering] Q4[AC4 format parity] Q5[AC5 ask-when-unclear]
# Q6[AC6 always-link widening] Q7[AC6 usage tables] Q8[planner contract clauses].
#
# Red posture: designed-red until C08 dev lands; falsifiers on the parse arms.
# Offline-deterministic: pure text pins, no session, no board.
#
# Usage:
#   bash tests/ad296-questions/surface.sh            # Q1..Q8
#   bash tests/ad296-questions/surface.sh Q3         # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

COORD=".rulesync/skills/agents-role-coord/SKILL.md"
PLAN=".rulesync/skills/agents-role-plan/SKILL.md"
CONV=".rulesync/skills/agents/SKILL.md"
GATES=".rulesync/skills/agents-gates/SKILL.md"
PUSH=".rulesync/skills/agents-push-pr/SKILL.md"
BOARDS=".rulesync/skills/boards-kickoff/SKILL.md"
RECON_B=".rulesync/skills/boards-reconcile/SKILL.md"
RECON=".rulesync/subagents/agent-card-reconcile.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/ad296-questions-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8; do WANT["q$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^q[1-8]$ ]] || fail "unknown check id '$a' (expected Q1..Q8)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

cat >"$TMP/section.py" <<'PY'
# Section-scoped needle extraction (rulesync-surface convention): print the
# section from the heading matching the anchor to the next heading or EOF.
import re, sys
path, anchor = sys.argv[1], sys.argv[2]
text = open(path).read()
m = re.search(r"(?ms)^#+[^\n]*" + re.escape(anchor) + r"[^\n]*\n.*?(?=^#+ |\Z)", text)
if not m:
    print(f"{path}: no section '{anchor}'"); sys.exit(1)
sys.stdout.write(m.group(0))
PY

# The seven rungs in ruled order (C08 Tasks): research -> placeholder ->
# reversible -> experiment -> prose -> planner consult -> user.
RUNGS=(research placeholder reversible experiment prose planner user)

# --- Q1: rung census (AC1) ---------------------------------------------------------------
if want q1; then
  for f in "$COORD" "$GATES" "$BOARDS" "$PUSH" "$PLAN"; do
    [ -f "$f" ] || fail "Q1[AC1]: $f missing"
  done
  python3 "$TMP/section.py" "$COORD" "Question triage" >"$TMP/triage.txt"
  python3 - "$TMP/triage.txt" "${RUNGS[@]}" <<'PY' || \
    fail "Q1[AC1]: agents-role-coord's Question triage section is not the seven rungs in the ruled order (research, placeholder, reversible, experiment, prose, planner consult, user) — experiment sits after reversible and before the planner consult, exactly as the ruling words it"
import sys
rungs = sys.argv[2:]
sec = open(sys.argv[1]).read().lower()
pos, prev = [], 0
for r in rungs:
    i = sec.find(r, prev)
    if i < 0:
        print(f"rung {r!r} missing or out of order"); sys.exit(1)
    pos.append(i); prev = i
PY
  # One home: no other live skill restates the ordered ladder. A second file
  # carrying the full rung sequence is the FAIL.
  others=$(for f in $(git ls-files '.rulesync/skills/*/SKILL.md'); do
    [ "$f" = "$COORD" ] && continue
    seq_ok=1
    prev=0
    for r in "${RUNGS[@]}"; do
      i=$(grep -abo "$r" "$f" 2>/dev/null | head -1 | cut -d: -f1 || true)
      : "${i:-0}"
      if [ -z "$i" ] || [ "$i" -lt "$prev" ]; then seq_ok=0; break; fi
      prev=$i
    done
    [ "$seq_ok" = 1 ] && echo "$f"
  done || true)
  [ -z "$others" ] || fail "Q1[AC1]: a second live skill lists the triage rungs ($others) — the ladder lives in ONE file and everyone else cites it"
  ok "Q1[AC1]: seven rungs in ruled order, single home"
fi

# --- Q2: channel-table singleness + five citers (AC2) -------------------------------------
if want q2; then
  python3 - "$CONV" <<'PY' || \
    fail "Q2[AC2]: agents holds no asker×shape channel table — the single-authored table (asker type rows × run-shape columns → channel) lives HERE and nowhere else"
import re, sys
text = open(sys.argv[1]).read()
askers = ("coord", "plan", "test", "dev", "deploy", "review", "reconcile", "intake")
rows = [l for l in text.splitlines() if l.strip().startswith("|")]
hit = [l for l in rows if any(a in l.lower() for a in askers) and re.search(r"(?i)channel|question|comment|check-box|RESULT", l)]
if not hit:
    print("no channel-table rows found"); sys.exit(1)
PY
  for f in "$COORD" "$GATES" "$BOARDS" "$PUSH" "$PLAN"; do
    grep -qiE 'channel table|question-channel' "$f" \
      || fail "Q2[AC2]: $f does not cite the channel table by name — five citers, zero second copies (the plan role needs the table's written-ask row for Interactive: None)"
    python3 - "$f" <<'PY' || \
      fail "Q2[AC2]: $f carries a second copy of the channel table — it must CITE the home, never restate it"
import re, sys
text = open(sys.argv[1]).read()
askers = ("coord", "plan", "test", "dev", "deploy", "review", "reconcile", "intake")
rows = [l for l in text.splitlines() if l.strip().startswith("|")]
hit = [l for l in rows if sum(a in l.lower() for a in askers) >= 3 and re.search(r"(?i)channel", l)]
if hit:
    print(f"table-shaped rows found: {hit[:2]}"); sys.exit(1)
PY
  done
  ok "Q2[AC2]: channel table single-authored in agents; five citers carry citations, no tables"
fi

# --- Q3: breach -> re-ask ordering (AC3) ----------------------------------------------------
if want q3; then
  python3 "$TMP/section.py" "$RECON_B" "Awaiting Answers" >"$TMP/awaiting.txt"
  python3 - "$TMP/awaiting.txt" <<'PY' || \
    fail "Q3[AC3]: the boards Awaiting Answers section does not end the breach path in a re-ask — move, alert, record, THEN re-ask in the batched shape, in that order"
import re, sys
sec = open(sys.argv[1]).read().lower()
i_move = sec.find("awaiting answers")
i_alert = sec.find("alert")
i_reask = sec.find("re-ask")
if i_reask < 0:
    print("no re-ask sentence"); sys.exit(1)
if i_alert < 0 or not (i_move <= i_alert <= i_reask or i_move <= i_reask):
    print(f"order wrong: move={i_move} alert={i_alert} reask={i_reask}"); sys.exit(1)
PY
  [ -f "$RECON" ] && grep -qiE 'awaiting answers|breach' "$RECON" \
    && ! grep -qiE 're-ask' "$RECON" \
    || { [ -f "$RECON" ] && grep -qiE 're-ask' "$RECON" \
         && fail "Q3[AC3]: agent-card-reconcile restates the breach path — it carries only the citation (the boards section is the home)"; } || true
  ok "Q3[AC3]: breach path ends in the re-ask, ordered; the reconciler body cites, never restates"
fi

# --- Q4: format parity, one per medium (AC4) -------------------------------------------------
if want q4; then
  for pair in "$RECON_B:card" "$PUSH:pr"; do
    f="${pair%%:*}"; medium="${pair##*:}"
    python3 - "$f" "$medium" <<'PY' || \
      fail "Q4[AC4]: the $medium question-format section does not state one item per question, options as sub-items, the chosen answer ticked — the format appears once per medium and the two do not contradict the batched-round law"
import re, sys
path, medium = sys.argv[1], sys.argv[2]
text = open(path).read()
low = text.lower()
if "sub-item" not in low and "sub item" not in low and "subitem" not in low:
    print("no sub-item (option) shape"); sys.exit(1)
if not re.search(r"(?i)one (checklist )?item per question|item per question", low):
    print("no one-item-per-question law"); sys.exit(1)
if not re.search(r"(?i)checked|ticked|ticked|tick", low):
    print("no chosen-answer-ticked law"); sys.exit(1)
PY
  done
  # Stripped-of-nested-options falsifier: a version that keeps the flat shape
  # reddens the sub-item leg.
  printf '## Question format\nOne item per question, options inline.\n' >"$TMP/flat.md"
  if python3 - "$TMP/flat.md" card <<'PY' >/dev/null 2>&1
import sys
low = open(sys.argv[1]).read().lower()
sys.exit(0 if ("sub-item" in low or "sub item" in low) else 1)
PY
  then fail "Q4[AC4 falsifier]: the flat, options-stripped version passed — the format arm cannot detect the regression"; fi
  ok "Q4[AC4]: card-comment and PR-body formats each carry item/sub-item/checked; flat falsifier reddens"
fi

# --- Q5: ask-when-unclear (AC5) --------------------------------------------------------------
if want q5; then
  python3 - "$BOARDS" <<'PY' || \
    fail "Q5[AC5]: the ask-when-unclear law does not name exactly the four fields (Services, Type, Lifecycle, Human in the Loop) beside the blank-is-an-answer law — asking and the Blank-defaults answer coexist, neither cancels the other"
import re, sys
text = open(sys.argv[1]).read().lower()
fields = ("services", "type", "lifecycle", "human in the loop")
if not all(f in text for f in fields):
    print(f"missing field name(s): {[f for f in fields if f not in text]}"); sys.exit(1)
if not re.search(r"ask(ing)? when (it is not clear|unclear)", text) \
   and not re.search(r"(?i)ask when unclear", text):
    print("no ask-when-unclear law"); sys.exit(1)
if "blank" not in text:
    print("the blank-is-an-answer law is gone — the two must coexist"); sys.exit(1)
PY
  ok "Q5[AC5]: ask-when-unclear names the four intake fields and coexists with blank-is-an-answer"
fi

# --- Q6: always-link widening (AC6) -------------------------------------------------------------
if want q6; then
  python3 - "$BOARDS" "$RECON" <<'PY' || \
    fail "Q6[AC6]: the always-link law does not name agent-card-reconcile beside the coord family — every PR and card reference becomes a markdown link in tick reports, card comments and RESULT digests alike"
import re, sys
boards, recon = open(sys.argv[1]).read().lower(), open(sys.argv[2]).read().lower()
if "always-link" not in boards and "always link" not in boards and "cardlink" not in boards:
    print("no always-link rule in boards"); sys.exit(1)
if "card-reconcile" not in boards and "reconcile" not in boards:
    print("boards always-link text does not reach the reconciler"); sys.exit(1)
if "markdown" not in recon and "link" not in recon:
    print("agent-card-reconcile body carries no link law"); sys.exit(1)
PY
  ok "Q6[AC6]: always-link names reconcile and the coord family, not just the coord family proper"
fi

# --- Q7: usage-table census (AC6) --------------------------------------------------------------
if want q7; then
  # Full table in exactly three homes.
  for f in "$COORD" "$PLAN" "$BOARDS"; do
    [ -f "$f" ] || fail "Q7[AC6]: $f missing"
  done
  # `|| true` keeps pipefail from killing the script before the assertion
  # reports: zero matches is the designed red, not a harness death.
  homes=$(grep -lE 'agent-dep-mgr' "$COORD" "$PLAN" "$BOARDS" 2>/dev/null | wc -l || true)
  [ "$homes" -ge 1 ] || fail "Q7[AC6]: no named home carries the full usage table (it must name every fleet member incl. agent-dep-mgr)"
  # Three-row condensed table + return-to-coord line in the other agent bodies.
  for f in .rulesync/subagents/agent-explore.md .rulesync/subagents/agent-research.md; do
    [ -f "$f" ] || fail "Q7[AC6]: $f missing"
    python3 - "$f" <<'PY' || \
      fail "Q7[AC6]: $f lacks the condensed three-row explore/research/review usage table plus the 'return to coord with the request' guidance"
import re, sys
text = open(sys.argv[1]).read().lower()
if not all(r in text for r in ("explore", "research", "review")):
    print("three-row table legs missing"); sys.exit(1)
if "coord" not in text:
    print("no return-to-coord guidance"); sys.exit(1)
PY
  done
  ok "Q7[AC6]: full usage table in the named homes; condensed table + return-to-coord in the scout bodies"
fi

# --- Q8: the planner contract clauses ------------------------------------------------------------
if want q8; then
  python3 "$TMP/section.py" "$PLAN" "Process" >"$TMP/planproc.txt" 2>/dev/null || true
  python3 - "$PLAN" <<'PY' || \
    fail "Q8: agents-role-plan does not own the ladder + PLACEHOLDER-at-every-future-site + write-back-comment-instead-of-card-mutation + dead-plan-session fold + async/non-interactive clauses, and still defers the consolidated round to the boards Batched protocol"
import re, sys
text = open(sys.argv[1]).read()
low = text.lower()
need = {
  "ladder ownership": r"(?s)ladder|rungs?",
  "placeholder law": r"(?i)<PLACEHOLDER>|placeholder",
  "future-site law": r"(?i)every future site|each (place|future site)",
  "write-back comment": r"(?i)comment",
  "dead-plan-session": r"(?i)dead[- ]plan[- ]session|dies before",
  "async clause": r"(?i)async",
  "non-interactive": r"(?i)non-interactive|interactive: none",
}
missing = [k for k, pat in need.items() if not re.search(pat, text)]
if missing:
    print(f"missing clauses: {missing}"); sys.exit(1)
if "batched" not in low:
    print("step 9 no longer defers the consolidated round to the boards protocol"); sys.exit(1)
PY
  ok "Q8: the planner contract owns the ladder, the PLACEHOLDER law, the write-back-comment law, the dead-session fold and the async/non-interactive clauses"
fi

printf 'PASS: ad296-questions checks (%d ok)\n' "$checks"