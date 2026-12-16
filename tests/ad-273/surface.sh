#!/usr/bin/env bash
# AD-273 coord question triage surface lane
# (2026/2026-12-ad-273-feat-coord-question-triage, agent-test).
#
# Pins the QUESTIONS.md ledger surface (C01) and the question-triage ladder
# (C02): template entry shape, the pipeline-conventions plan-folder bullet +
# read-order slot, the role-coord write-scope widening, the four coord
# agents' description + edit-row widening with pair parity, the ladder's
# single authority home in pipeline-role-coord, the checked-stop-set
# deferral, the triage/Interactive precedence sentence, the push-pr
# QUESTIONS.md-sourced Open-questions block, and the frozen stop-text belt.
#
# AC trace: t1[C01 AC1] t2[C01 AC2] t3[C01 AC3] t4[C01 AC4] t5[C01 AC5]
# t6[C02 AC1] t7[C02 AC2] t8[C02 AC3] t9[C02 AC4] t10[C02 AC5]
# t11[C02 AC6 needles leg].
#
# Red posture: t1–t4 and t6–t10 are DESIGNED RED until dev lands the
# sources — QUESTIONS.md has zero repo hits at plan time (EXPLORE §3), the
# "Question triage" section does not exist yet, and the boards' two
# unconditional pause phrasings ("always applies regardless of the checked
# state", "whatever the checks") are exactly what the C02 deferral retires.
# t5 (rulesync generate --check), t11 (validation-fix needle subset) and
# the HOLD needles (PLAN.md Open-questions shape, "No mode cancels a
# pipeline gate", "non-board" survival, the frozen stop spellings) are
# green at base and must STAY green — they fail only on regression.
#
# t11 runs validation-fix's NEEDLE checks (t1..t6) as a child, not its t7
# five-suite cascade: that cascade is red at this base for an
# environmental reason — rulesync-surface.sh c8's scope census rejects this
# ticket's own untracked plan-folder paths — and re-pinning it is the
# plan's Commands duty (suites list), not this suite's verdict.
#
# Offline-deterministic text/frontmatter pins plus the two repo Commands the
# chunks name (rulesync generate --check, validation-fix needles); no
# server, no board call. Stop-text literals carry their frozen spelling
# byte-for-byte (cf254 s5 / cf251 stored-literal pattern).
#
# Usage:
#   bash tests/ad-273/surface.sh           # t1..t11
#   bash tests/ad-273/surface.sh t1 t6     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

TPL=".agents/plans/templates/QUESTIONS.md"
PLAN_TPL=".agents/plans/templates/PLAN.md"
PC_SRC=".rulesync/skills/pipeline-conventions/SKILL.md"
PC_GEN=".opencode/skills/pipeline-conventions/SKILL.md"
RC_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
RC_GEN=".opencode/skills/pipeline-role-coord/SKILL.md"
GATES_SRC=".rulesync/skills/pipeline-gates/SKILL.md"
GATES_GEN=".opencode/skills/pipeline-gates/SKILL.md"
BD_SRC=".rulesync/skills/boards/SKILL.md"
BD_GEN=".opencode/skills/boards/SKILL.md"
PPR_SRC=".rulesync/skills/pipeline-push-pr/SKILL.md"
PPR_GEN=".opencode/skills/pipeline-push-pr/SKILL.md"
A_COORD_L=".rulesync/subagents/agent-coord-local.md"
A_COORD_P=".rulesync/subagents/agent-coord-pr.md"
A_BCOORD_L=".rulesync/subagents/agent-board-coord-local.md"
A_BCOORD_P=".rulesync/subagents/agent-board-coord-pr.md"
COORD4="$A_COORD_L $A_COORD_P $A_BCOORD_L $A_BCOORD_P"

# The legacy sanctioned stop, byte-for-byte (the cf254 s5 stored literal;
# C02 must never paraphrase it into the QUESTIONS.md wording).
LEGACY_STOP='card-runner: question unanswered >15 min; recorded on the card and moved to Awaiting Answers; make plan-folder state current and stop cleanly; a user answer lands as a card change and wakes this session.'

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/ad273-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8 9 10 11; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t(1|2|3|4|5|6|7|8|9|10|11)$ ]] || fail "unknown check id '$a' (expected t1..t11)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Co-location window (coord-inwork win.py convention): needles must read as
# one passage, so a scattered mention of the same words cannot satisfy a
# contract the prose states as a sentence.
cat >"$TMP/win.py" <<'PY'
import sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci:
    argv = argv[1:]
path, span = argv[0], int(argv[1])
needles = argv[2:]
text = open(path, encoding="utf-8").read()
if ci:
    text = text.lower()
    needles = [n.lower() for n in needles]
pts = []
for n in needles:
    start = 0
    while True:
        i = text.find(n, start)
        if i < 0:
            break
        pts.append((i, n)); start = i + 1
if len({n for _, n in pts}) != len(set(needles)):
    missing = [n for n in needles if n not in {x for _, x in pts}]
    print(f'missing needle: {missing}'); sys.exit(1)
pts.sort()
need = len(set(needles))
cnt, have, best, left = {}, 0, None, 0
for right, (p, n) in enumerate(pts):
    cnt[n] = cnt.get(n, 0) + 1
    if cnt[n] == 1:
        have += 1
    while have == need:
        s = p - pts[left][0]
        if best is None or s < best:
            best = s
        cnt[pts[left][1]] -= 1
        if cnt[pts[left][1]] == 0:
            have -= 1
        left += 1
if best is None or best > span:
    print(f'no window of {span} chars covers all needles (min span {best})')
    sys.exit(1)
PY

# Heading-section extractor: body of the first heading whose lowercased text
# matches the regex argument, up to the next heading of any level (the
# cf254 section() shape, python-side so the needle checks stay in one pass).
cat >"$TMP/sect.py" <<'PY'
import re, sys
path, pat = sys.argv[1], sys.argv[2]
text = open(path, encoding="utf-8").read()
m = re.search(r"(?im)^#{2,4}[^\n]*" + pat + r"[^\n]*\n", text)
if not m:
    print(f'no heading matching /{pat}/ in {path}'); sys.exit(1)
rest = text[m.end():]
nxt = re.search(r"(?m)^#{1,4} ", rest)
sys.stdout.write(rest[: nxt.start()] if nxt else rest)
PY

# --- t1: QUESTIONS.md template entry shape (C01 AC1) ----------------------------
if want t1; then
  [ -f "$TPL" ] || fail "t1[C01 AC1]: $TPL missing — designed red until C01 mints the template (D1/R1)"
  grep -qF 'YYYY-MM-DD' "$TPL" || fail "t1[C01 AC1]: $TPL carries no dated entry-line shape"
  shape=$(grep -F 'YYYY-MM-DD' "$TPL" | head -1)
  for tok in 'rung' 'options:' 'taken:' 'resolved'; do
    printf '%s' "$shape" | grep -qF "$tok" \
      || fail "t1[C01 AC1]: $TPL entry-shape line lacks '$tok' (AC1: date, rung, question, options, taken-answer and status fields)"
  done
  # HOLD: the PLAN.md Open-questions entry shape is untouched (C01 AC6 —
  # coord-inwork i5/i7 pin it; the QUESTIONS.md shape EXTENDS it, never edits it).
  grep -qF '## Open questions' "$PLAN_TPL" \
    || fail "t1[C01 AC6]: $PLAN_TPL lost its '## Open questions' section — C01 must leave the PLAN.md shape untouched"
  grep -qF '**Q<n> (<source>).**' "$PLAN_TPL" \
    || fail "t1[C01 AC6]: $PLAN_TPL lost the Q<n> entry-shape line (coord-inwork surface.sh:111 pin)"
  ok "t1[C01 AC1/AC6]: template carries the dated rung/options/taken/status entry shape; PLAN.md Open-questions shape HOLD-green"
fi

# --- t2: pipeline-conventions names QUESTIONS.md (C01 AC2) ----------------------
if want t2; then
  for f in "$PC_SRC" "$PC_GEN"; do
    [ -f "$f" ] || fail "t2[C01 AC2]: $f missing"
    n=$(grep -cF 'QUESTIONS.md' "$f" || true)
    [ "$n" -ge 2 ] || fail "t2[C01 AC2]: $f names QUESTIONS.md $n time(s), want >=2 (plan-folder bullet + read-order slot) — designed red until C01"
    python3 "$TMP/win.py" --ci "$f" 400 'FRICTION.md' 'QUESTIONS.md' \
      || fail "t2[C01 AC2]: $f has no QUESTIONS.md slot adjacent to FRICTION.md (the read-order position-8 slot the chunk names)"
  done
  ok "t2[C01 AC2]: pipeline-conventions source AND mirror carry the plan-folder bullet + the read-order slot beside FRICTION.md"
fi

# --- t3: role-coord write-scope sentence names all four files (C01 AC3) --------
if want t3; then
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "t3[C01 AC3]: $f missing"
    python3 "$TMP/win.py" "$f" 300 '`STATE.json`' '`DECISIONS.md`' '`FRICTION.md`' '`QUESTIONS.md`' \
      || fail "t3[C01 AC3]: $f write-scope sentence does not name all four files (STATE.json, DECISIONS.md, FRICTION.md, QUESTIONS.md) — designed red until C01 widens the hard rule"
  done
  ok "t3[C01 AC3]: role-coord write-scope sentence (source + mirror) names all four coord-written files"
fi

# --- t4: four coord agents — description + edit row + pair parity (C01 AC4) ----
if want t4; then
  cat >"$TMP/agentq.py" <<'PY'
import re, sys, yaml
path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n", open(path, encoding="utf-8").read(), re.S)
assert m, f"{path}: no YAML frontmatter"
fm = yaml.safe_load(m.group(1)) or {}
desc = str(fm.get("description") or "")
if "QUESTIONS.md" not in desc:
    print(f"{path}: description does not name QUESTIONS.md (write-scope widening must carry through both pair halves)", file=sys.stderr)
    sys.exit(1)
perms = (fm.get("opencode") or {}).get("permissions") or fm.get("permissions") or []
if not any(p.get("action") == "edit" and p.get("resource") == ".agents/plans/**/QUESTIONS.md"
           and p.get("effect") == "allow" for p in perms):
    print(f"{path}: no edit .agents/plans/**/QUESTIONS.md allow row", file=sys.stderr)
    sys.exit(1)
res = sorted(p.get("resource") for p in perms
             if p.get("action") == "edit" and str(p.get("resource", "")).startswith(".agents/plans/**/"))
print(" ".join(res))
PY
  declare -A EDITS=()
  for f in "$A_COORD_L" "$A_COORD_P" "$A_BCOORD_L" "$A_BCOORD_P"; do
    [ -f "$f" ] || fail "t4[C01 AC4]: $f missing"
    EDITS[$f]=$(python3 "$TMP/agentq.py" "$f") \
      || fail "t4[C01 AC4]: $f violates the C01 widening contract (reason above) — designed red until C01"
  done
  # Twin law: each pair's shared plans-edit rows are identical between halves.
  [ "${EDITS[$A_COORD_L]}" = "${EDITS[$A_COORD_P]}" ] \
    || fail "t4[C01 AC4]: agent-coord pair plans-edit rows diverge (${EDITS[$A_COORD_L]} vs ${EDITS[$A_COORD_P]}) — shared rows move in one commit"
  [ "${EDITS[$A_BCOORD_L]}" = "${EDITS[$A_BCOORD_P]}" ] \
    || fail "t4[C01 AC4]: agent-board-coord pair plans-edit rows diverge (${EDITS[$A_BCOORD_L]} vs ${EDITS[$A_BCOORD_P]}) — shared rows move in one commit"
  ok "t4[C01 AC4]: all four coord sources carry the QUESTIONS.md description clause + edit allow row, pair parity holds"
fi

# --- t5: rulesync generate --check (C01 AC5) ------------------------------------
if want t5; then
  RS=""
  if command -v rulesync >/dev/null 2>&1; then RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "t5[C01 AC5]: rulesync not resolvable here — generate --check skipped with warning (c7/t14 precedent)"
    ok "t5[C01 AC5]: regen gate skipped with warning"
  else
    timeout 300 $RS generate --check >"$TMP/rscheck.log" 2>&1 \
      || { tail -n 15 "$TMP/rscheck.log" >&2; fail "t5[C01 AC5]: rulesync generate --check not clean — generated surfaces stale or hand-edited"; }
    ok "t5[C01 AC5]: rulesync generate --check clean via $RS"
  fi
fi

# --- t6: the ladder's ONE authority home + cite-don't-restate (C02 AC1) ---------
if want t6; then
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "t6[C02 AC1]: $f missing"
    python3 "$TMP/sect.py" "$f" 'question[ -]triage' >"$TMP/triage.txt" 2>"$TMP/sect.err" \
      || fail "t6[C02 AC1]: $f has no 'Question triage' section (D2: the ladder's single authority home) — designed red until C02"
    python3 - "$f" "$TMP/triage.txt" <<'PY' || fail "t6[C02 AC1]: the Question triage section lacks a rung (reason above)"
import sys
sec = open(sys.argv[2], encoding="utf-8").read().lower()
need = {"research": "rung 1 (more research answers it)",
        "placeholder": "rung 2 (a placeholder stands in until review)",
        "revers": "rung 3 (easy to reverse — 'reversible'/'reverse' both count)",
        "planner": "rung 4 (planner judgement — the dedicated consult)"}
missing = [why for tok, why in need.items() if tok not in sec]
if missing:
    print(f"{sys.argv[1]}: missing rungs: {'; '.join(missing)}"); sys.exit(1)
if not ("architectural" in sec or "security" in sec):
    print(f"{sys.argv[1]}: rung 5 missing — only a major architectural or security decision bubbles to the user"); sys.exit(1)
PY
  done
  # Cite-don't-restate: the rung-2 word 'placeholder' is the restatement
  # detector — the ladder is cited, never copied, so no gates/boards/agent
  # file may carry it; the cite itself must name the ladder ('triage').
  hits=$(grep -il 'placeholder' "$GATES_SRC" "$GATES_GEN" "$BD_SRC" "$BD_GEN" $COORD4 || true)
  [ -z "$hits" ] || fail "t6[C02 AC1]: rung list restated outside role-coord ($hits) — gates/boards/agents CITE the ladder, never copy its rungs"
  for f in "$GATES_SRC" "$GATES_GEN"; do
    grep -qi 'triage' "$f" || fail "t6[C02 AC1]: $f never cites the triage ladder (BLOCKED/NEEDS_INFO + deviation lines cite it before 'ask the user') — designed red until C02"
  done
  python3 "$TMP/sect.py" "$BD_SRC" 'Batched[ -]question[ -]protocol' >"$TMP/batched.txt" \
    || fail "t6[C02 AC1]: boards has no Batched question protocol section"
  grep -qi 'triage' "$TMP/batched.txt" \
    || fail "t6[C02 AC1]: the boards Batched question protocol section never cites the ladder authority — designed red until C02"
  ok "t6[C02 AC1]: the five rungs live only in role-coord's Question triage section (source + mirror); gates and boards cite it, no restatement"
fi

# --- t7: every rung records into QUESTIONS.md; rung 4 = planner consult (C02 AC2)
if want t7; then
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "t7[C02 AC2]: $f missing"
    python3 "$TMP/sect.py" "$f" 'question[ -]triage' >"$TMP/triage.txt" 2>/dev/null \
      || fail "t7[C02 AC2]: $f has no 'Question triage' section to check"
    for tok in 'QUESTIONS.md' 'agent-plan' 'consult'; do
      grep -qF "$tok" "$TMP/triage.txt" \
        || fail "t7[C02 AC2]: $f's triage section lacks '$tok' — QUESTIONS.md is the record home for every rung; rung 4 is the DEDICATED planner consult (R4: launch/continue agent-plan), not Open-questions accumulation"
    done
  done
  ok "t7[C02 AC2]: the triage section names QUESTIONS.md as the record home and the rung-4 agent-plan consult"
fi

# --- t8: checked-stop-set deferral, non-board pause intact (C02 AC3) ------------
if want t8; then
  for f in "$BD_SRC" "$BD_GEN"; do
    [ -f "$f" ] || fail "t8[C02 AC3]: $f missing"
    # The two unconditional pause phrasings are exactly what the ruled
    # deferral (R2) retires on board runs — their survival is drift.
    grep -qF 'always applies regardless of the checked state' "$f" \
      && fail "t8[C02 AC3]: $f still teaches the Stage map's unconditional pause ('always applies regardless of the checked state') — R2 defers it to the card-checked stop set"
    grep -qF 'whatever the checks' "$f" \
      && fail "t8[C02 AC3]: $f still teaches the unconditional human-in-the-loop pause ('whatever the checks') — R2 defers it to the card-checked stop set"
    # The Stage map's literal row names carry the deferral (EXPLORE gotcha 8).
    grep -qF 'Human in the Loop' "$f" || fail "t8[C02 AC3]: $f lost the 'Human in the Loop' literal row name"
    grep -qF 'Planning' "$f" || fail "t8[C02 AC3]: $f lost the 'Planning' literal row name"
    # The non-board path survives the deferral (D4: non-board keeps the pause).
    grep -qi 'non-board' "$f" || fail "t8[C02 AC3]: $f lost every 'non-board' reference — the non-board always-on pause must stay intact"
  done
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "t8[C02 AC3]: $f missing"
    python3 "$TMP/win.py" --ci "$f" 400 'Planning' 'Human in the Loop' 'checked' \
      || fail "t8[C02 AC3]: $f step-2/hard-rule passage does not tie the plan-approval pause to the checked 'Planning' stop with the Stage map's literal row names — designed red until C02"
  done
  ok "t8[C02 AC3]: boards' unconditional pause phrasings retired, literal row names carry the deferral, role-coord ties the pause to checked 'Planning', non-board pause intact"
fi

# --- t9: triage/Interactive precedence sentence (C02 AC4) ------------------------
if want t9; then
  for f in "$BD_SRC" "$BD_GEN"; do
    [ -f "$f" ] || fail "t9[C02 AC4]: $f missing"
    # One passage must state the split: the ladder governs WHETHER an ask is
    # made, the mode governs CHANNEL — 'triage'/'ladder' + 'whether' +
    # 'channel' co-located (measured: no such window exists at base, min
    # span ~7900 chars).
    okw=""
    for third in ladder triage; do
      python3 "$TMP/win.py" --ci "$f" 300 'whether' 'channel' "$third" && { okw=1; break; }
    done
    [ -n "$okw" ] || fail "t9[C02 AC4]: $f interactive bullet lacks the precedence sentence (ladder/triage = WHETHER, mode = CHANNEL, D5/R3) — designed red until C02"
    # HOLD: the unchanged sentence survives the added precedence clause.
    grep -qF 'No mode cancels a pipeline gate' "$f" \
      || fail "t9[C02 AC4]: $f lost 'No mode cancels a pipeline gate' (D5 keeps it unchanged)"
  done
  ok "t9[C02 AC4]: the precedence sentence sits in the boards interactive bullet (source + mirror); the no-mode-cancels sentence HOLD-green"
fi

# --- t10: push-pr sources the PR block from QUESTIONS.md + stop-text belt (C02 AC5)
if want t10; then
  for f in "$PPR_SRC" "$PPR_GEN"; do
    [ -f "$f" ] || fail "t10[C02 AC5]: $f missing"
    grep -qF 'QUESTIONS.md' "$f" \
      || fail "t10[C02 AC5]: $f PR end state never names QUESTIONS.md as the '## Open questions' source (D6/R5: one box per entry) — designed red until C02"
  done
  # Frozen stop-text belt (plan Commands smoke): exactly two spellings,
  # byte-equal in their homes, no third — QUESTIONS.md wording never enters
  # them. Homes per EXPLORE §7.3: boards src + push-pr src + the four coord
  # agent sources (the board-coord pair carries the cancelled-Form sentence).
  for f in "$BD_SRC" "$PPR_SRC" "$A_BCOORD_L" "$A_BCOORD_P"; do
    [ -f "$f" ] || fail "t10[C02 AC5]: $f missing"
    grep -qF "$LEGACY_STOP" "$f" \
      || fail "t10[C02 AC5]: $f lost the legacy sanctioned stop BYTE-IDENTICAL — frozen wording (cf140/cf254 families); C02 must never touch the spellings"
  done
  python3 - "$BD_SRC" "$PPR_SRC" "$A_BCOORD_L" "$A_BCOORD_P" <<'PY' || fail "t10[C02 AC5]: the stop-text belt broke (reason above)"
import re, sys
paths = sys.argv[1:]
texts = {p: open(p, encoding="utf-8").read() for p in paths}
pat = re.compile(r'"([^"\n]{40,})"')
found = {s for t in texts.values() for s in pat.findall(t) if "question unanswered" in s}
if len(found) != 2:
    print(f"want exactly two 'question unanswered' spellings across the four homes, found {len(found)}: {sorted(found)[:2]}"); sys.exit(1)
seconds = {s for s in found if "self-select" in s}
if len(seconds) != 1:
    print(f"want exactly one -pr-with-PR second spelling, found {len(seconds)}"); sys.exit(1)
second = next(iter(seconds))
for p in (paths[0], paths[1]):
    if second not in texts[p]:
        print(f"{p} does not carry the second spelling byte-identical"); sys.exit(1)
print("ok")
PY
  ok "t10[C02 AC5]: push-pr names QUESTIONS.md as the Open-questions source; the two frozen stop spellings are byte-equal in their homes with no third"
fi

# --- t11: validation-fix needle regression (C02 AC6 needles leg) ----------------
if want t11; then
  # t1..t6 only: the needle/parity legs that pin the legit questions the
  # triage rewrite must NOT swallow. The child's t7 five-suite cascade is
  # excluded — red at this base on rulesync-surface c8's scope census of
  # this ticket's own untracked plan-folder paths (environmental; the plan's
  # Commands own that re-pin).
  log="$TMP/validation-fix.log"
  if timeout 600 bash tests/pipeline-gates/validation-fix.sh t1 t2 t3 t4 t5 t6 >"$log" 2>&1; then
    :
  else
    tail -n 20 "$log" >&2
    fail "t11[C02 AC6]: tests/pipeline-gates/validation-fix.sh needle subset failed (log: $log) — the triage rewrite must keep the legit-question needles intact"
  fi
  ok "t11[C02 AC6]: validation-fix needle subset green (legit-questions needles intact, mirror parity holds)"
fi

printf 'ad-273 coord-question-triage surface: %d checks passed\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1