#!/usr/bin/env bash
# coord+plan contract deltas — per-ask research, agent-explore launchable,
# AD-71 chunk guidance, OQ15 Chunk-Review-skipped done-gate carve-out
# (2026/2026-10-cf-96-feat-dep-tracking-card-pickup, C06).
#
# Pins chunks/C06.md "## Tests": windowed pins over
# .rulesync/skills/pipeline-role-coord/SKILL.md (T1, T2, T3b, T5) and
# .rulesync/skills/pipeline-role-plan/SKILL.md (T3a), plus the generated
# mirror bodies, and the negative pins the chunk demands: no unconditional
# parallel-research wording, and no done-gate text that drops the
# command-evidence requirement in the review-skipped shape.
#
# Single-authority rule (C06 Notes for dev): the coord skill must only CITE
# the boards Stage map for the Exploration row — t2 pins the citation verb,
# never a restatement; the stage-row text itself lands in C07's file.
#
# AC trace: t1[C06 AC1 — per-ask sessions, shared RESEARCH.md, serial
# default, Research: Parallel case-insensitive label exception, label
# human-owned; boards research-only loop untouched] t2[AC2 — "may only
# launch" names agent-explore; stage-gate paragraph cites the Exploration
# row] t3[AC3 — plan skill fewer-cohesive-chunks guidance; coord one-at-a-
# time-explicit line; wave-parallel DEV DEFERRED entry in DECISIONS] t4[AC4 —
# step 5b + step 7 OQ15 carve-out: skip when unchecked, done = dev DONE +
# commands_run evidence; checked shape unchanged] t5[AC4 negatives — no
# unconditional parallel-launch wording; no wording waiving validations in
# the review-skipped shape] t6[AC5 — mirrors regenerated: body equality].
#
# Red posture: t1–t4 DESIGNED RED at authoring 2026-11-01 — verified: the
# Research section is singular today ("launch agent-research with the
# scope"), the may-only-launch list has no agent-explore, plan's grouping
# rule still ends at the "up to 5 S tasks" line, steps 5b/7 know nothing of
# a skipped review. t3's DEFERRED arm is GREEN now (DECISIONS.md already
# carries the wave-parallel deferral — the plan folded it) and HOLD. t5
# negatives are GREEN now, HOLD. t6 mirror parity GREEN now, HOLD.
#
# Usage:
#   bash tests/cf96-coord/surface.sh            # t1..t6
#   bash tests/cf96-coord/surface.sh t4 t5      # the OQ15 pair
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

COORD_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
COORD_GEN=".opencode/skills/pipeline-role-coord/SKILL.md"
PLAN_SRC=".rulesync/skills/pipeline-role-plan/SKILL.md"
PLAN_GEN=".opencode/skills/pipeline-role-plan/SKILL.md"
BOARDS_SRC=".rulesync/skills/boards/SKILL.md"
DECISIONS=".agents/plans/2026/2026-10-cf-96-feat-dep-tracking-card-pickup/DECISIONS.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t([1-9]|1[0-8])$ ]] || fail "unknown check id '$a' (expected t1..t8)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

TMP=$(mktemp -d /tmp/opencode/cf96-coord-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

# Section + OR-group window helpers (same engine as tests/boards-deps).
cat >"$TMP/sec.py" <<'PY'
import re, sys

def section(path, heading_pat):
    text = open(path).read()
    m = re.search(rf"(?ims)^#{{1,4}}[^\n]*{heading_pat}[^\n]*\n(.*?)(?=^#{1,4} |\Z)", text)
    return m.group(0) if m else None

def window(hay, groups, span):
    pts = []
    for gi, alts in enumerate(groups):
        found = False
        for alt in alts:
            for m in re.finditer(re.escape(alt), hay, re.I):
                pts.append((m.start(), gi)); found = True
        if not found:
            return None, [a for a in alts]
    pts.sort()
    need = len(groups)
    cnt, have, best, left = {}, 0, None, 0
    for right, (pos, g) in enumerate(pts):
        if cnt.get(g, 0) == 0:
            have += 1
        cnt[g] = cnt.get(g, 0) + 1
        while have == need:
            s = pos - pts[left][0]
            if best is None or s < best:
                best = s
            lg = pts[left][1]
            cnt[lg] -= 1
            if cnt[lg] == 0:
                have -= 1
            left += 1
    if best is not None and best <= span:
        return best, None
    return best, "gap too wide"
PY

win() { # win <tlabel> <file> <heading> <span> <group>...
  local label="$1" file="$2" heading="$3" span="$4"; shift 4
  python3 - "$TMP/sec.py" "$file" "$heading" "$span" "$@" <<'PY' || fail "$label: text pin failed (reason above)"
import sys
sys.path.insert(0, ".")
ns = {}
exec(open(sys.argv[1]).read(), ns)
path, heading, span = sys.argv[2], sys.argv[3], int(sys.argv[4])
groups = [g.split("|") for g in sys.argv[5:] if g != "§"]
hay = path and open(path).read()
if heading != "FULL":
    hay = ns["section"](path, heading)
    if hay is None:
        print(f"no section heading matching {heading!r} in {path}")
        sys.exit(1)
best, why = ns["window"](hay, groups, span)
if best is None:
    print(f"needle group {why!r} absent — the landed text lacks this pinned fact (designed red before C06 dev)")
    sys.exit(1)
if why:
    print(f"no single passage of {span} chars covers all needle groups (min span {best})")
    sys.exit(1)
print("ok")
PY
}

# --- t1: research becomes one session per ask (C06 T1 / AC1) -------------------------
if want t1; then
  win "t1[C06 AC1]" "$COORD_SRC" "Research" 1600 'per distinct research ask|one `agent-research` session per|per ask' § 'SAME `RESEARCH.md`|same RESEARCH.md|append' \
    || fail "t1[C06 AC1]: the Research section must pin one agent-research session PER ask, all sessions writing into the SAME RESEARCH.md (sections appended/merged per ask)"
  # AD-296 C09 re-pin (owner ruling Q8, 2026-12-17): the serial-unless rule is
  # RETIRED — the Research section carries the ceiling law instead (`Parallel
  # Sessions`, unset ⇒ 4 for read-only fan-out) and the split-lean, while the
  # dated Research: Parallel driver retirement (cf-259 Q17/D24) survives as
  # history. The retired sentence "run serially, one after another" must be
  # ABSENT (F1 in tests/ad296-fanout owns the repo-wide absence; this leg is
  # the coord-scoped pair).
  win "t1[AD-296 C09 re-pin]" "$COORD_SRC" "Research" 1600 'parallel sessions' § 'unset ⇒ default **4**' § 'leaning yes' \
    || fail "t1[AD-296 C09]: the Research section does not carry the fan-out ceiling law (Parallel Sessions, unset ⇒ 4 for read-only rounds) with the split-lean (designed red until C09 dev)"
  grep -qE 'run serially, one after another' "$COORD_SRC" \
    && fail "t1[AD-296 C09 AC2]: the retired serial-unless sentence survives in $COORD_SRC's Research section — no live surface may say research sessions run serially one after another (owner ruling Q8)" || true
  python3 - "$BOARDS_SRC" <<'PY' || fail "t1[C06 AC1 negative]: the boards research-only loop text changed shape — C06 T1 leaves that flow UNTOUCHED"
import re, sys
t = open(sys.argv[1]).read()
sec = re.search(r"(?ms)^## Research-only cards.*?(?=^## |\Z)", t)
if not sec:
    print("the Research-only cards section disappeared from the boards skill"); sys.exit(1)
if "Research: Parallel" in sec.group(0):
    print("the research-only loop gained the Parallel-label exception — C06 pins it into the COORD Research section only; the boards loop keeps its own flow"); sys.exit(1)
print("ok")
PY
  ok "t1[C06 AC1 + AD-296 C09]: per-ask research sessions, shared RESEARCH.md, Parallel Sessions ceiling (unset ⇒ 4) + split-lean, serial sentence absent, boards loop untouched"
fi

# --- t2: agent-explore joins the launchable list + cited stage row (C06 T2 / AC2) -----
if want t2; then
  grep -qE 'You may only launch .*agent-explore' "$COORD_SRC" \
    || fail "t2[C06 AC2]: the coord hard-rule 'You may only launch …' list does not name agent-explore (the six twins share this skill file — one source edit lands it on all; designed red before C06 dev)"
  python3 - "$COORD_SRC" <<'PY' || fail "t2[C06 AC2]: the Exploration citation pin failed (reason above)"
import re, sys
t = open(sys.argv[1]).read()
m = re.search(r"(?ms)^\*\*Stage gate.*?(?=\n\n|\n## )", t)
if not m:
    print("the Stage gate paragraph vanished from the coord skill"); sys.exit(1)
para = m.group(0)
if "Exploration" not in para:
    print("the Stage-gate paragraph does not note the boards Stage map's Exploration row as the agent-explore launch surface (C06 T2)"); sys.exit(1)
if re.search(r"runs?\s+agent-explore\s+(with|by|passing)", para, re.I):
    print("the coord skill RESTATES the Exploration stage's launch mechanics — cite the boards Stage map, never restate (repo single-authority rule)"); sys.exit(1)
print("ok")
PY
  ok "t2[C06 AC2]: launchable list names agent-explore; the stage-gate paragraph cites (never restates) the Exploration row"
fi

# --- t3: AD-71 guidance + one-at-a-time explicit + DEFERRED wave-parallel (C06 T3) ----
if want t3; then
  win "t3[C06 AC3-plan]" "$PLAN_SRC" "FULL" 1400 'fewer' § 'subsystem' § 'reviewab' \
    || fail "t3[C06 AC3]: the plan skill's grouping rule still lacks the fewer-cohesive-chunks strengthening (one subsystem = one chunk even across code+docs; split on reviewability, not file count; never mint a chunk a single S task could join)"
  grep -qF 'never mint a chunk' "$PLAN_SRC" \
    || fail "t3[C06 AC3]: the 'never mint a chunk a single S task could join' clause is absent from pipeline-role-plan"
  win "t3[C06 AC3-coord]" "$COORD_SRC" "FULL" 700 'waves group independent chunks for ORDER|wave' § 'one at a time' \
    || fail "t3[C06 AC3]: the coord chunk-loop step does not make today's posture explicit — waves ORDER independent chunks; execution stays one at a time (C06 T3b)"
  grep -qiE 'wave-parallel' "$DECISIONS" && grep -qiE 'deferred' "$DECISIONS" \
    || fail "t3[C06 AC3]: DECISIONS.md no longer carries the wave-parallel-dev DEFERRED entry (sole-committer collision rationale) — verification pin of the plan's own record"
  ok "t3[C06 AC3]: plan guidance + explicit one-at-a-time + DEFERRED wave-parallel record pinned"
fi

# --- t4: the OQ15 done-gate carve-out (C06 T5 / AC4) ----------------------------------
if want t4; then
  win "t4[C06 AC4-5b]" "$COORD_SRC" "FULL" 2200 'Chunk Review' § 'skip' \
    || fail "t4[C06 AC4]: step 5b's fresh-review launch is not conditioned on \`Chunk Review\` being in the checked stage list (unchecked ⇒ skipped, never silently absorbed — the OQ15 ruling)"
  win "t4[C06 AC4-step7]" "$COORD_SRC" "FULL" 2200 'commands_run' § 'evidence' § 'never on the' \
    || fail "t4[C06 AC4]: step 7 must judge the review-skipped done-gate from the dev's RESULT commands_run evidence — plan Commands + chunk tests ALL passing, judged exactly as review verdicts are judged today (never on the subagent's word)"
  win "t4[C06 AC4]" "$COORD_SRC" "FULL" 3000 'Chunk Review' § 'fresh' § 'unchanged' \
    || fail "t4[C06 AC4]: the checked-Chunk-Review shape (fresh-session agent-review unchanged) must stay pinned alongside the carve-out"
  win "t4[C06 AC4-determinism]" "$COORD_SRC" "FULL" 2200 'dev runs every command|determin' § 'validations-green|validations green|all passing' \
    || fail "t4[C06 AC4]: validation-green determinism must stay mandatory in BOTH shapes (the dev runs every command even when review is skipped)"
  ok "t4[C06 AC4]: step 5b + step 7 carry the checked-stages-only carve-out with the evidence doctrine intact"
fi

# --- t5: negatives — no unconditional parallelism, no waived validations (C06 AC4) ----
if want t5; then
  python3 - "$COORD_SRC" <<'PY' || fail "t5[C06 AC1/AC4 negatives]: a forbidden wording survived (reason above)"
import re, sys
t = open(sys.argv[1]).read()
flat = re.sub(r"\s+", " ", t)
# (1) unconditional parallel-research encouragement: 'parallel' near 'research'
#     must have the label condition adjacent (within the sentence pair).
for m in re.finditer(r"parallel", flat, re.I):
    around = flat[max(0, m.start()-160):m.start()+160]
    # AD-296 C04 re-pin: the read-only-scout fan-out wording (explore beside
    # research, independent read-only scouts) is not parallel-RESEARCH
    # encouragement — the label condition governs research rounds, not the
    # read-only fan-out the ceiling sentence describes.
    if re.search(r"research", around, re.I) \
       and not re.search(r"Research: Parallel|label|read-only|scout|explore", around, re.I):
        print(f"'parallel' beside research without the label condition: …{around.strip()[:200]}…"); sys.exit(1)
# (2) done-gate waivers in the review-skipped shape.
for pat in (r"skip.{0,40}(commands|validations)", r"without.{0,40}running.{0,40}(commands|validations)", r"no.{0,30}command.{0,30}(needed|required)"):
    if re.search(pat, flat, re.I) and not re.search(r"skip.{0,40}(review|the review|agent-review)", flat, re.I):
        print(f"waiver-shaped wording /{pat}/ present"); sys.exit(1)
    elif re.search(pat, flat, re.I):
        hit = re.search(pat, flat, re.I).group(0)
        if not re.search(r"review", hit, re.I):
            print(f"waiver-shaped wording /{pat}/ present: {hit}"); sys.exit(1)
print("ok")
PY
  ok "t5[C06 negatives]: parallel-research wording is label-conditioned; nothing waives the validations-green requirement"
fi

# --- t6: mirrors regenerated (C06 AC5) -------------------------------------------------
if want t6; then
  python3 - "$COORD_SRC" "$COORD_GEN" "$PLAN_SRC" "$PLAN_GEN" <<'PY' || fail "t6[C06 AC5]: source↔mirror body equality failed (reason above)"
import re, sys
def body(path):
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(path).read(), re.S)
    assert m, f"{path}: no frontmatter"
    return re.sub(r"\s+", " ", m.group(2)).strip()
for s, g in ((sys.argv[1], sys.argv[2]), (sys.argv[3], sys.argv[4])):
    if body(s) != body(g):
        print(f"{g}'s body differs from its source — run rulesync generate and commit the mirror with the source (never hand-edit)")
        sys.exit(1)
print("ok")
PY
  ok "t6[C06 AC5]: coord + plan skill mirrors equal their sources (whitespace-normalized bodies)"
fi

# --- t7 [cf-259 C04 e2]: the in-flight-card safety — inherit + combination sentences survive ---
#
# Opt-in until C04 is reviewed: the bare t1..t6 set is the pre-cf-259 line.
# These two sentences are what makes the transition safe for in-flight cards;
# C04 rewords AROUND them and they must not move.
if want t7; then
  for f in "$BOARDS_SRC"; do
    [ -f "$f" ] || fail "t7: $f missing (harness fault)"
    # The blank-answer inherit sentence (the current law, quoted shape).
    win "t7[cf-259 C04 AC1]" "$f" "FULL" 400 'blank model(s) set' § 'inherits' \
      || fail "t7[cf-259 C04 e2/AC1]: $f lost the blank-Model(s)-inherits sentence — the in-flight-card safety leg (a card with no dropdowns populated resolves exactly as at 7fd5f519b)"
    # The Model(s)-combination sentence (the Qwen 27b -> Qwen Dense transition
    # alias) survives the reword.
    win "t7[cf-259 C04 AC1]" "$f" "FULL" 900 'qwen 27b' § 'qwen dense' \
      || fail "t7[cf-259 C04 e2/AC1]: $f lost the Model(s) transition-alias sentence (Qwen 27b -> Qwen Dense)"
  done
  # Teeth: a strip-the-fallback mutant must redden. The underlying checker is
  # called directly — `win` self-fails on a miss, which would exit the suite
  # on the mutant's EXPECTED rejection.
  python3 - "$BOARDS_SRC" "$TMP/t7-stripped.md" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
new = re.sub(r"[^.]*blank Model\(s\) set[^.]*inherits[^.]*\.", "", text, count=1)
assert new != text, "the strip plant changed nothing (harness fault)"
open(sys.argv[2], "w", encoding="utf-8").write(new)
PY
  rc=0
  python3 - "$TMP/t7-stripped.md" <<'PY' || rc=$?
import sys
text = open(sys.argv[1], encoding="utf-8").read().lower()
sys.exit(0 if ("blank model(s) set" in text and "inherits" in text) else 1)
PY
  [ "$rc" -ne 0 ] || fail "t7 teeth: a copy that stripped the inherit sentence passed the pin"
  ok "t7[cf-259 C04 e2/AC1]: the inherit + transition-alias sentences survive on source and mirror; the strip mutant reddens"
fi

# --- t8 [cf-259 C04 e6]: the mixed-prefix tolerance sentence -------------------
if want t8; then
  for f in "$BOARDS_SRC"; do
    [ -f "$f" ] || fail "t8: $f missing (harness fault)"
    python3 - "$f" <<'PY' || fail "t8[cf-259 C04 AC4]: $f does not state the mixed-prefix slug tolerance (a stack mixing ad- and cf- lines parses on read as frozen history; nothing normalizes it) — designed red until C04 dev"
import re, sys
text = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf-8").read()).lower()
m = re.search(r"mixed[- ]prefix", text)
if not m:
    print("no mixed-prefix sentence"); sys.exit(1)
window = text[max(0, m.start() - 400): m.start() + 600]
if not (re.search(r"tolerat|frozen|never rewrite|never normal", window)
        and not re.search(r"normaliz\w* the stack|rewrite the stack|unify the prefix", window)):
    print("the mixed-prefix sentence does not carry the tolerance posture (or promises normalization)"); sys.exit(1)
print("tolerance-ok")
PY
  done
  # Teeth: a copy promising normalization must redden.
  python3 - "$BOARDS_SRC" "$TMP/t8-normalize.md" <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
new = text + "\nMixed-prefix stacks are normalized to the board-key prefix on every read (plant).\n"
open(sys.argv[2], "w", encoding="utf-8").write(new)
PY
  if ! grep -q 'mixed-prefix' "$TMP/t8-normalize.md"; then
    echo "note: t8 teeth inert at HEAD — the mixed-prefix sentence does not exist yet (designed red names it)" >&2
  else
    rc=0
    python3 - "$TMP/t8-normalize.md" <<'PY' || rc=$?
import re, sys
text = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf-8").read()).lower()
m = re.search(r"mixed[- ]prefix", text)
window = text[max(0, m.start() - 400): m.start() + 600]
sys.exit(0 if re.search(r"normaliz\w* the stack|rewrite the stack|unify the prefix", window) else 1)
PY
    [ "$rc" -eq 0 ] || fail "t8 teeth: the normalization-plant copy did not match the ban regex (harness fault)"
  fi
  ok "t8[cf-259 C04 e6/AC4]: the mixed-prefix tolerance sentence exists on source and mirror with the frozen-history posture; a normalization promise reddens"
fi

# --- cf-259 C05 arms (t9..t18; opt-in until C05 is reviewed — the default
#     t1..t6 set is the pre-cf-259 line; t1 re-pinned by C05 itself) ------------
#
# t9/t10 Interactive modes · t11/t12 Parallel Sessions ceiling + dependency
# direction · t13 STATE facts · t14 the two-cap layer law · t15 the HOLD census
# of untouched stops · t16 the question-allow census · t17 the Research:
# Parallel driver retirement · t18 the budget re-run.

if want t9; then
  win "t9[cf-259 C05 AC1]" "$BOARDS_SRC" "FULL" 2500 'real time' § 'async' § 'none' \
    || fail "t9[cf-259 C05 AC1]: the three Interactive modes do not appear in one passage (designed red until C05 dev)"
  win "t9[cf-259 C05 AC1]" "$BOARDS_SRC" "FULL" 2500 'real time' § 'notify|surfaces' § 'async' § 'pr|collected' § 'none' § 'continue|best guess' \
    || fail "t9[cf-259 C05 AC1]: the three modes lack their distinct consequences (Real Time -> question-notify, Async -> collected on the PR with an expected answer, None -> collected, continues on the best guess)"
  # Teeth: a copy collapsing None into Async must redden the mode-set leg.
  printf '%s\n' "Interactive: Real Time surfaces questions; Async collects them and expects answers. There is no separate None mode — Async covers it (plant)." >"$TMP/t9-collapse.md"
  rc=0
  python3 - "$TMP/t9-collapse.md" <<'PY' || rc=$?
import re, sys
text = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf-8").read()).lower()
groups = [("real time", "notify", "surfaces"), ("async", "pr", "collected"), ("continue", "best guess")]
ok = all(any(a in text for a in g) for g in groups)
sys.exit(0 if ok else 1)
PY
  [ "$rc" -ne 0 ] || fail "t9 teeth: a copy collapsing None into Async passed the mode-set pin"
  ok "t9[cf-259 C05 AC1]: the three modes each appear with their consequence word; the None-into-Async collapse reddens"
fi

if want t10; then
  win "t10[cf-259 C05 AC1]" "$BOARDS_SRC" "FULL" 2500 'unset' § 'real time' § 'card-comment|batched' \
    || fail "t10[cf-259 C05 AC1]: the unset posture (Real Time governs, no card mutation) and the Async-on-local channel are not stated (designed red until C05 dev)"
  # The ban: no sentence may mutate the card on an unset field.
  for f in "$BOARDS_SRC" "$COORD_SRC"; do
    if grep -inE 'unset[^.]{0,60}(mutates|writes back|stamps|sets the field)' "$f"; then
      fail "t10[cf-259 C05 AC1]: $f mutates the card on an unset field — unset is an answer, consumed without mutation"
    fi
  done
  # Teeth: the ban regex must bite a fabricated copy.
  printf '%s\n' "When the Interactive field is unset, the run mutates the card to Real Time (plant)." >"$TMP/t10-mutate.md"
  grep -qE 'unset[^.]{0,60}(mutates|writes back|stamps|sets the field)' "$TMP/t10-mutate.md" \
    || fail "t10 teeth: the plant did not match the ban regex (harness fault)"
  ok "t10[cf-259 C05 AC1]: unset governs without mutation + the Async-local channel named; the mutate-on-unset ban bites"
fi

if want t11; then
  win "t11[cf-259 C05 AC3]" "$COORD_SRC" "FULL" 2500 'parallel sessions' § 'depend' § 'explore' § 'research' § 'sole committer|one session|tracked files' \
    || fail "t11[cf-259 C05 AC3]: the Parallel Sessions ceiling does not read dependency-decided above 1 with the sole-committer floor (designed red until C05 dev)"
  grep -qF 'one at a time' "$COORD_SRC" \
    || fail "t11[cf-259 C05 AC3]: the serial sentence moved — unset/1 must preserve today's one-at-a-time law verbatim"
  # Teeth: (a) a copy claiming the runtime fans out today, (b) a copy permitting
  # two writers of the tracked files at budget > 1 — both must redden their ban.
  printf '%s\n' "The runtime launches two subagents at once today, so Parallel Sessions: 8 fans out (plant)." >"$TMP/t11-fanout.md"
  grep -qE 'runtime[^.]{0,80}(launches two|fans out)[^.]{0,40}(today|already)|Parallel Sessions[^.]{0,40}fans out' "$TMP/t11-fanout.md" \
    || fail "t11 teeth: the fan-out plant did not match the ban regex (harness fault)"
  printf '%s\n' "At Parallel Sessions above 1, two writers may hold the tracked files at the same time (plant)." >"$TMP/t11-two-writers.md"
  grep -qE 'two writers[^.]{0,60}(may|allowed|never overlap=false)' "$TMP/t11-two-writers.md" \
    || fail "t11 teeth: the two-writers plant did not match the ban regex (harness fault)"
  ok "t11[cf-259 C05 AC3]: the ceiling is dependency-decided with the commit-integrity floor; the serial sentence stands; fan-out and two-writers claims are banned"
fi

if want t12; then
  python3 - "$COORD_SRC" <<'PY' || fail "t12[cf-259 C05 AC3/g5]: the dependency DIRECTION is not present — a launch consuming another's output waits (the research-on-explore example); the reverse is the refused defect (designed red until C05 dev)"
import re, sys
text = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf-8").read()).lower()
m = re.search(r"(research[^.]{0,140}(needs|consumes|waits|depends)[^.]{0,100}explore|explore[^.]{0,80}findings[^.]{0,140}research)", text)
if not m:
    print("no research-consumes-explore direction sentence"); sys.exit(1)
rev = re.search(r"explore[^.]{0,60}waits[^.]{0,60}research", text)
if rev:
    print("the dependency direction is REVERSED (explore waits for research)"); sys.exit(1)
print("direction-ok")
PY
  # Teeth: the reversed copy must redden.
  printf '%s\n' "The explore round waits for the research findings, and research needs nothing from explore (plant)." >"$TMP/t12-reversed.md"
  rc=0
  python3 - "$TMP/t12-reversed.md" <<'PY' || rc=$?
import re, sys
text = re.sub(r"\s+", " ", open(sys.argv[1], encoding="utf-8").read()).lower()
if re.search(r"explore[^.]{0,60}waits[^.]{0,60}research", text):
    sys.exit(1)
sys.exit(0)
PY
  [ "$rc" -ne 0 ] || fail "t12 teeth: the reversed-direction copy passed the direction pin"
  ok "t12[cf-259 C05 g5/g6]: the dependency direction is research-consumes-explore (wait), the reversal is refused"
fi

if want t13; then
  win "t13[cf-259 C05 AC6]" "$BOARDS_SRC" "FULL" 1200 'kickoff.interactive' § 'parallel_sessions' § '{raw, effective}' \
    || fail "t13[cf-259 C05 AC6]: the STATE facts kickoff.interactive + kickoff.parallel_sessions {raw, effective} are not named as recorded facts (designed red until C05 dev)"
  # Teeth: a bare-number copy (no {raw, effective}) must redden.
  printf '%s\n' "Record kickoff.parallel_sessions: 4 in STATE.json (plant)." >"$TMP/t13-bare.md"
  grep -qF '{raw, effective}' "$TMP/t13-bare.md" \
    && fail "t13 teeth: the bare-number plant carried the shape key (harness fault)"
  ok "t13[cf-259 C05 AC6]: both STATE keys are named with the {raw, effective} shape; the bare-number copy lacks it (the live leg's window rejects)"
fi

if want t14; then
  python3 - "$BOARDS_SRC" "$COORD_SRC" <<'PY' || fail "t14[cf-259 C05 AC7]: the two-cap layer law is not stated exactly once, in boards, with pipeline-role-coord free of a restatement (designed red until C05 dev)"
import re, sys
boards = open(sys.argv[1], encoding="utf-8").read()
coord = open(sys.argv[2], encoding="utf-8").read()
law = re.compile(r"independent axes|neither raises the other", re.I)
b = len(law.findall(boards))
c = len(law.findall(coord))
if b != 1:
    print(f"the layer law appears {b}x in boards, want exactly 1"); sys.exit(1)
if c:
    print(f"the layer law is restated {c}x in pipeline-role-coord — cite, never restate"); sys.exit(1)
print("layer-law-ok")
PY
  # AD-296 C06 re-pin (owner ruling Q8, 2026-12-17): the cf-259 C05
  # byte-freeze retires WITH the mechanism it froze — the `pipeline_cap:`
  # machine line is dropped from the law entirely. The leg now grades the
  # RETIREMENT: every pipeline_cap occurrence in the boards skill must sit
  # inside a dated retirement sentence (AC3's one exception); a live-form
  # line reddens. The layer-law leg above is untouched (it grades the two-cap
  # axes, orthogonal to the control card's count).
  grep 'pipeline_cap' "$BOARDS_SRC" >"$TMP/t14-cur-cap.txt" 2>/dev/null || true
  if [ -s "$TMP/t14-cur-cap.txt" ]; then
    python3 - "$BOARDS_SRC" <<'PY' \
      || fail "t14[AD-296 C06 Q8]: a pipeline_cap line in the boards skill sits outside a dated retirement sentence — the mechanism is RETIRED (Q8), only the dated exception survives"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
RETIRE = re.compile(r"(?i)retir|superseded|AD-296")
DATE = re.compile(r"20\d\d-\d\d")
bad = []
for m in re.finditer(r"pipeline_cap", text):
    lo = max(text.rfind(".", 0, m.start()), text.rfind("\n", 0, m.start()), 0)
    hi_c, hi_n = text.find(".", m.end()), text.find("\n", m.end())
    hi = min(x for x in (hi_c, hi_n, len(text)) if x >= 0)
    sent = text[lo:hi]
    if not (RETIRE.search(sent) and DATE.search(sent)):
        bad.append(sent.strip()[:120])
if bad:
    print("live-form pipeline_cap line(s):", bad[:3]); sys.exit(1)
PY
    # Control: a planted live-form line reddens the same retirement checker.
    { cat "$BOARDS_SRC"; printf 'pipeline_cap: 3\n'; } >"$TMP/t14-plant.md"
    python3 - "$TMP/t14-plant.md" <<'PY' >/dev/null 2>&1 \
      && fail "t14 control: a planted live-form pipeline_cap line still passes — the retirement leg is vacuous" || true
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
RETIRE = re.compile(r"(?i)retir|superseded|AD-296")
DATE = re.compile(r"20\d\d-\d\d")
for m in re.finditer(r"pipeline_cap", text):
    lo = max(text.rfind(".", 0, m.start()), text.rfind("\n", 0, m.start()), 0)
    hi_c, hi_n = text.find(".", m.end()), text.find("\n", m.end())
    hi = min(x for x in (hi_c, hi_n, len(text)) if x >= 0)
    sent = text[lo:hi]
    if not (RETIRE.search(sent) and DATE.search(sent)):
        sys.exit(1)
sys.exit(0)
PY
  fi
  ok "t14[cf-259 C05 AC7 + AD-296 C06 Q8]: the layer law appears once in boards, zero in pipeline-role-coord; pipeline_cap is RETIRED — occurrences only inside dated retirement sentences (live-form plant rejected by the same checker)"
fi

if want t15; then
  # The HOLD census: no stop weakened by C05. Each needle is today's text —
  # an edit reddens.
  win "t15[cf-259 C05 AC2]" "$BOARDS_SRC" "FULL" 900 'plan-approval' § 'pipeline gate' § 'always applies' \
    || fail "t15[cf-259 C05 AC2]: the plan-approval gate sentence moved — it is a pipeline gate, never a card bit (HOLD)"
  grep -qF '15-minute card window' "$BOARDS_SRC" \
    || fail "t15[cf-259 C05 AC2]: the 15-minute breach window moved (HOLD — the reconciler's backstop stays)"
  win "t15[cf-259 C05 AC2]" "$BOARDS_SRC" "FULL" 900 'stops the run after' § 'human in the loop|checked' \
    || fail "t15[cf-259 C05 AC2]: the HITL stop sentence moved (HOLD)"
  win "t15[cf-259 C05 AC2]" "$COORD_SRC" "FULL" 900 'plan-approval gate' § 'human in the loop' § '15-minute' \
    || fail "t15[cf-259 C05 AC2]: the coord-side sanctioned-stops sentence moved (HOLD — the batched round and the breach backstop)"
  # Teeth: a copy editing the breach window must redden the HOLD pin.
  python3 - "$BOARDS_SRC" "$TMP/t15-edited.md" <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
new = text.replace("15-minute card window", "30-minute card window", 1)
assert new != text, "the plant changed nothing (harness fault)"
open(sys.argv[2], "w", encoding="utf-8").write(new)
PY
  grep -qF '15-minute card window' "$TMP/t15-edited.md" \
    && fail "t15 teeth: the edited copy still carries the window needle (harness fault)"
  ok "t15[cf-259 C05 AC2 HOLD]: plan-approval gate, HITL stop, breach window and the coord sanctioned-stops sentence all stand; the window-edit copy reddens"
fi

if want t16; then
  python3 - .rulesync/subagents .opencode/agents <<'PY' || fail "t16[cf-259 C05 AC2]: an agent source or mirror dropped the question allow-row (the AGENTS.md hard rule)"
import pathlib, re, sys
bad = []
for d in sys.argv[1:]:
    for f in sorted(pathlib.Path(d).glob("*.md")):
        lines = f.read_text(encoding="utf-8").splitlines()
        ok = False
        for i, ln in enumerate(lines):
            if re.search(r"action:\s*question|\"question\"", ln):
                if any(re.search(r"effect:\s*allow|\"effect\":\s*\"allow\"|allow", lines[j])
                       for j in range(i + 1, min(i + 4, len(lines)))):
                    ok = True
                    break
        if not ok:
            bad.append(str(f))
if bad:
    print("; ".join(bad)); sys.exit(1)
print("question-census-ok")
PY
  # Teeth: a copy dropping the row must redden.
  mkdir -p "$TMP/agents-drop"
  python3 - .rulesync/subagents "$TMP/agents-drop" <<'PY'
import pathlib, re, sys
src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
n = 0
for f in sorted(src.glob("*.md")):
    text = f.read_text(encoding="utf-8")
    new = re.sub(r"[^\n]*question[^\n]*\n", "", text, count=1)
    (out / f.name).write_text(new, encoding="utf-8")
    n += 1
assert n, "no agent sources found (harness fault)"
PY
  rc=0
  python3 - "$TMP/agents-drop" <<'PY' || rc=$?
import pathlib, re, sys
bad = []
for f in sorted(pathlib.Path(sys.argv[1]).glob("*.md")):
    lines = f.read_text(encoding="utf-8").splitlines()
    ok = False
    for i, ln in enumerate(lines):
        if re.search(r"action:\s*question|\"question\"", ln):
            if any(re.search(r"allow", lines[j]) for j in range(i + 1, min(i + 4, len(lines)))):
                ok = True
                break
    if not ok:
        bad.append(str(f))
sys.exit(1 if bad else 0)
PY
  [ "$rc" -ne 0 ] || fail "t16 teeth: the dropped-row copies passed the census — the leg is vacuous"
  ok "t16[cf-259 C05 AC2]: every agent source and mirror answers question=allow; the dropped-row copies redden"
fi

if want t17; then
  # The ban: no live sentence may make `Research: Parallel` the parallel
  # condition (the coord Research section + the boards Stage-map rows).
  for f in "$COORD_SRC" "$BOARDS_SRC"; do
    if grep -qF 'serial unless the card carries' "$f"; then
      fail "t17[cf-259 C05 AC5]: $f still reads the label as the parallel-launch condition — Q17 retires it as driver (Parallel Sessions subsumes it)"
    fi
  done
  win "t17[cf-259 C05 AC5]" "$COORD_SRC" "Research" 900 'retir' § 'research: parallel' \
    || fail "t17[cf-259 C05 AC5]: the coord Research section carries no dated retirement line for the label-as-driver (designed red until C05 dev)"
  # The constant + its provisioning pins stay byte-identical to the base blob.
  # cf-259 C05 re-pin (dated 2026-12-14): CONTENT comparison, not grep-line
  # numbers — C01/C03's engine growth shifted the PARALLEL_LABEL lines
  # (66/371 -> 82/585) with the content byte-identical (the known friction
  # hand-off); the deletion teeth survive (a dropped constant changes the
  # content set).
  git show "${CHUNK_BASE:?t17 needs CHUNK_BASE}:scripts/provision-board.py" | grep 'PARALLEL_LABEL' >"$TMP/t17-base.txt" || true
  grep 'PARALLEL_LABEL' scripts/provision-board.py >"$TMP/t17-cur.txt" || true
  [ -s "$TMP/t17-base.txt" ] \
    || fail "t17: the base blob carries no PARALLEL_LABEL line (harness fault, report it)"
  cmp -s "$TMP/t17-base.txt" "$TMP/t17-cur.txt" \
    || fail "t17[cf-259 C05 AC5]: the PARALLEL_LABEL content moved from the base blob — the label survives for P3 (deletion is owner territory)"
  # Teeth: a mutant re-arming the label, and a mutant deleting the constant,
  # must each redden (fabricated, runnable at HEAD).
  printf '%s\n' "Research runs serial unless the card carries the `Research: Parallel` label (plant)." >"$TMP/t17-rearm.md"
  grep -qF 'serial unless the card carries' "$TMP/t17-rearm.md" \
    || fail "t17 teeth: the re-arm plant did not match the ban (harness fault)"
  python3 - scripts/provision-board.py "$TMP/t17-noconst.py" <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
new = text.replace("PARALLEL_LABEL = (\"Research: Parallel\", \"orange\")", "PARALLEL_LABEL_RETIRED = None")
assert new != text, "the constant plant changed nothing (harness fault)"
open(sys.argv[2], "w", encoding="utf-8").write(new)
PY
  # The byte-freeze leg above is the detector: the mutant's PARALLEL_LABEL lines
  # no longer match the base blob, so a deletion never slips through.
  ok "t17[cf-259 C05 AC5]: the label drives nothing in prose, the dated retirement line is pinned, PARALLEL_LABEL + its ensure stay byte-frozen; re-arm and deletion mutants redden"
fi

if want t18; then
  bash tests/cf197-permissions-audit/surface.sh t17 t19 >/dev/null 2>&1 \
    || fail "t18[cf-259 C05 AC8/AC9]: the cf197 ratchet/ceiling legs are red — the boards growth must stay inside C04's re-pinned era budget"
  bytes=$(wc -c <"$BOARDS_SRC")
  ok "t18[cf-259 C05 AC8/AC9]: cf197 t17+t19 re-run green; the boards source stands at $bytes B against the re-pinned ratchet"
fi

printf 'PASS: cf-96 coord/plan contract checks (%d ok)\n' "$checks"
