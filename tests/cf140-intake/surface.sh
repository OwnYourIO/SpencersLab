#!/usr/bin/env bash
# cf-140 C18 — the COORD INTAKE suite: no card-fetching expectation, exactly
# four intake paths (brief-carried card text, card id, fallback walk, PROPOSE),
# the registration claim replacing the lease claim in the kickoff sequence, the
# twin law on the three coord bodies, the byte-untouched Session-origin
# fragments, and the kickoff.claim STATE-schema note.
#
# AC trace: k1[AC1 intake-paths single home + three-way citation] k2[AC2
# propose-path tokens] k3[AC3 registration-before-move ordering] k4[AC3
# lease-vocabulary negative battery] k5[AC4 twin-byte law] k6[AC5 session-origin
# fragment byte-hash + the b0-b6 ladder green] k7[AC7 kickoff.claim schema
# note]. Covers AC1-5, 7 (AC6/AC8 are the gate + aislop checks, not suite arms).
#
# Red posture: k1/k2 DESIGNED RED at HEAD (the Intake-paths lead paragraph is
# C18's work — absent until dev lands it); k3 red on the THREE BODY legs (the
# registration-verb sequencing is not in the Boards sections yet), GREEN on the
# skill leg (the lease-era Parallel-pipeline-loops section already carries
# claim-before-move — C17's rewrite re-words it to registration without losing
# the ordering); k4 RED on pipeline_heartbeat (the permission row in each body —
# C18 dev strips it with the registration sweep), the other four tokens are
# already zero (future drift guards); k5 GREEN (protective — the twin law holds
# at HEAD; C18 dev must keep it); k6 GREEN (protective — the fragments are
# byte-stable and the ladder is green at HEAD); k7 DESIGNED RED (the
# schema note is C18's work).
#
# Offline-deterministic text pins; no server, no board call. The session-origin
# fragment is hashed by marker extraction (not line number — the block's line
# position moves with the file's growth; the byte content is the pin).
#
# Usage:
#   bash tests/cf140-intake/surface.sh           # k1..k7
#   bash tests/cf140-intake/surface.sh k1 k6     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SRC=".rulesync/skills/boards/SKILL.md"
GEN=".opencode/skills/boards/SKILL.md"
B_AL=".rulesync/subagents/agent-board-coord.md"
B_LO=".rulesync/subagents/agent-board-coord-local.md"
B_PR=".rulesync/subagents/agent-board-coord-pr.md"
M_AL=".opencode/agents/agent-board-coord.md"
M_LO=".opencode/agents/agent-board-coord-local.md"
M_PR=".opencode/agents/agent-board-coord-pr.md"
C1=".rulesync/commands/pipeline-boards.md"
C2=".rulesync/commands/pipeline-boards-pr.md"
C3=".rulesync/commands/pipeline-boards-hourly.md"
C1M=".opencode/commands/pipeline-boards.md"
C2M=".opencode/commands/pipeline-boards-pr.md"
C3M=".opencode/commands/pipeline-boards-hourly.md"
# The Session-origin fragment (rule line + backtick command line) is
# byte-identical across the three boards command files at HEAD — C18's
# byte-untouched law (AC5) pins these bytes; a legitimate future rewrite
# re-pins the hash in the same commit.
SO_HASH="93acdf1cc16b372ce777b5ab6892689315210e556fb57d8fd4b0e698ec516b60"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/cf140-intake-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7; do WANT["k$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^k[1-7]$ ]] || fail "unknown check id '$a' (expected k1..k7)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Window extractor: anchor-line relative (anchor line + the following lines,
# bounded) — the files' section structure is not stable enough for heading
# scoping on the new C18 surfaces (the Intake-paths lead paragraph is a
# paragraph, not a heading).
cat >"$TMP/win.py" <<'PY'
import re, sys
path, anchor, span = sys.argv[1], sys.argv[2], int(sys.argv[3])
lines = open(path, encoding="utf-8").read().splitlines()
for i, l in enumerate(lines):
    if anchor in l:
        print("\n".join(lines[i:i + span]))
        sys.exit(0)
print(f"MISSING: no line containing {anchor!r} in {path}", file=sys.stderr)
sys.exit(1)
PY

# Section extractor (heading-scoped, the sibling suites' convention).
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

# --- k1: the four intake paths live ONCE (skill lead) + the three bodies cite --
# Single-home law (AC1): the enumeration is the skill's "Intake paths" lead
# paragraph; the three coord bodies cite it and never restate it (the Boards
# section's own "never restate them" convention). The enumeration signature is
# the PROPOSE law's verbatim wording — the law written once, cited many.
if want k1; then
  for f in "$SRC" "$GEN"; do
    [ -f "$f" ] || fail "k1[C18 AC1]: $f missing (harness fault)"
    python3 "$TMP/win.py" "$f" 'Intake paths' 250 >"$TMP/k1-win.md" 2>"$TMP/k1-err" \
      || fail "k1[C18 AC1]: $(cat "$TMP/k1-err") — the Intake-paths lead paragraph is C18's surface (red before dev)"
    for tok in 'brief' 'card id' 'fallback' 'PROPOSE'; do
      grep -qF "$tok" "$TMP/k1-win.md" \
        || fail "k1[C18 AC1]: $f's Intake-paths paragraph lacks path token '$tok' — the four paths (brief-carried text, card id, fallback walk, PROPOSE) are enumerated there, exactly once"
    done
  done
  for f in "$B_AL" "$B_LO" "$B_PR" "$M_AL" "$M_LO" "$M_PR"; do
    [ -f "$f" ] || fail "k1[C18 AC1]: $f missing (harness fault)"
    grep -qF 'Intake paths' "$f" \
      || fail "k1[C18 AC1]: $f never cites the skill's 'Intake paths' home — the bodies CITE the enumeration, they do not own it (red before C18 dev lands the citation)"
    grep -qF 'never pick silently' "$f" \
      && fail "k1[C18 AC1]: $f restates the PROPOSE law's wording — the enumeration lives ONCE in the skill (single-home law); the bodies cite, never restate"
  done
  # Drift control 1: strip PROPOSE from a temp skill copy — the home arm must
  # redden (the paragraph is the enumeration's home, not any one token).
  # C18 close-out control repair: two defects in one line — the replacement
  # PROPOSE-STRIPPED CONTAINED the needle (self-match) and the piped command
  # sent the window to /dev/null, so the grep read nothing and the control
  # passed vacuously. SHORTLIST is needle-free and the pipe is live.
  sed 's/PROPOSE/SHORTLIST/g' "$SRC" >"$TMP/k1-off-src.md"
  if python3 "$TMP/win.py" "$TMP/k1-off-src.md" 'Intake paths' 250 2>/dev/null | grep -qF 'PROPOSE'; then
    fail "k1 control: the PROPOSE-stripped skill copy still carries the token — the home arm is vacuous"
  fi
  # Drift control 2: the enumeration duplicated into a temp body copy must
  # redden the no-restate negative (the single-home law's teeth).
  cp "$B_AL" "$TMP/k1-off-body.md"
  printf '\n- intake paths (drift): brief, card id, fallback walk, PROPOSE — never pick silently\n' >>"$TMP/k1-off-body.md"
  grep -qF 'never pick silently' "$TMP/k1-off-body.md" \
    || fail "k1 control: the injected enumeration escaped the no-restate negative — the arm is vacuous"
  ok "k1[C18 AC1]: the four intake paths are enumerated once (skill lead, source + mirror) and the three bodies (source + mirror) cite the home without restating it; both drift controls bite"
fi

# --- k2: the PROPOSE-path law, written once in the skill (AC2) --------------
# ≤3 candidates, ONE question call, never-silent wording, and the empty-board
# no-cards exit preserved (the no-cards reason token stays a no-op marker
# reason — the marker contract is the N-suite's pin, cited here for the exit).
if want k2; then
  for f in "$SRC" "$GEN"; do
    [ -f "$f" ] || fail "k2[C18 AC2]: $f missing (harness fault)"
    python3 "$TMP/win.py" "$f" 'Intake paths' 250 >"$TMP/k2-win.md" 2>/dev/null \
      || fail "k2[C18 AC2]: $f has no Intake-paths paragraph to read the PROPOSE law from (red before C18 dev)"
    grep -qF '≤3' "$TMP/k2-win.md" \
      || fail "k2[C18 AC2]: $f's Intake-paths paragraph does not cap the candidates at ≤3 — the PROPOSE path presents a bounded shortlist, never the whole board"
    grep -qF 'question' "$TMP/k2-win.md" \
      || fail "k2[C18 AC2]: $f's Intake-paths paragraph never names the single 'question' call — one batched call is the propose mechanism (the batched-question protocol is the home)"
    grep -Eiq 'never.*silent' "$TMP/k2-win.md" \
      || fail "k2[C18 AC2]: $f's Intake-paths paragraph lost the never-silent wording — the user picks; a silent pick is the exact expectation this ticket strips"
    grep -qF 'no-cards' "$TMP/k2-win.md" \
      || fail "k2[C18 AC2]: $f's Intake-paths paragraph does not preserve the empty-board no-cards exit — an empty board is a no-op marker + archive, never a fabricated request"
  done
  # Control: strip the candidate cap from a temp copy — the arm must redden.
  # C18 close-out control repair: the replacement must NOT contain the needle —
  # the old s/≤3/≤3-STRIPPED/g kept `≤3` inside its own replacement text, so
  # the control's grep matched by construction and the arm was UNWINNABLE
  # (self-match class). AT-MOST-THREE is needle-free.
  sed 's/≤3/AT-MOST-THREE/g' "$SRC" >"$TMP/k2-off.md"
  if python3 "$TMP/win.py" "$TMP/k2-off.md" 'Intake paths' 250 2>/dev/null | grep -qF '≤3'; then
    fail "k2 control: the cap-stripped copy still passed — the ≤3 pin is vacuous"
  fi
  ok "k2[C18 AC2]: the PROPOSE-path law is pinned in the skill (≤3 candidates, one question call, never-silent, no-cards exit preserved, source + mirror); the cap-stripped copy reddens"
fi

# --- k3: registration-before-move ordering in the three bodies + the skill --
# The kickoff sequence (AC3): the registration verb (pipeline_claim) BEFORE the
# move_card to Executing + the claim comment (the C14 sequencing survives the
# vocabulary change). The skill's claim paragraph is the ordering's home; the
# bodies carry the same ordering in their Boards sections.
if want k3; then
  for f in "$B_AL" "$B_LO" "$B_PR" "$M_AL" "$M_LO" "$M_PR"; do
    [ -f "$f" ] || fail "k3[C18 AC3]: $f missing (harness fault)"
    python3 "$TMP/sect.py" "$f" 'Boards' >"$TMP/k3-sec.md" 2>"$TMP/k3-err" \
      || fail "k3[C18 AC3]: $(cat "$TMP/k3-err") — the Boards section is the arm's home (harness fault)"
    python3 - "$TMP/k3-sec.md" <<'PY' || fail "k3[C18 AC3]: the registration-before-move ordering is missing or reversed in $f (red before C18 dev re-words the kickoff sequence)"
import sys
t = open(sys.argv[1], encoding="utf-8").read()
errs = []
for tok in ("pipeline_claim", "move_card", "claim comment"):
    if tok not in t:
        errs.append(f"lacks {tok!r}")
if not errs:
    if t.find("move_card") < t.find("pipeline_claim"):
        errs.append("move_card precedes pipeline_claim — the registration must precede the move")
if errs:
    print("; ".join(errs))
    sys.exit(1)
print("ok")
PY
  done
  python3 "$TMP/sect.py" "$SRC" 'Parallel pipeline loops' >"$TMP/k3-skill.md" 2>"$TMP/k3-err" \
    || fail "k3[C18 AC3]: $(cat "$TMP/k3-err") — the Parallel-pipeline-loops section is the ordering's home (harness fault)"
  python3 - "$TMP/k3-skill.md" <<'PY' || fail "k3[C18 AC3]: the skill's claim paragraph lost the registration-before-move ordering (harness fault if the section is missing; red if the ordering is gone)"
import sys
t = open(sys.argv[1], encoding="utf-8").read()
errs = []
for tok in ("pipeline_claim", "move_card", "claim comment"):
    if tok not in t:
        errs.append(f"lacks {tok!r}")
if not errs:
    if t.find("move_card") < t.find("pipeline_claim"):
        errs.append("move_card precedes pipeline_claim — the registration must precede the move")
if errs:
    print("; ".join(errs))
    sys.exit(1)
print("ok")
PY
  # Control (both directions): a temp body copy with the two verbs in REVERSE
  # order must redden the ordering arm; in the correct order it passes.
  cp "$B_AL" "$TMP/k3-rev.md"
  python3 - "$TMP/k3-rev.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
i = t.find("## Boards")
t = t[:i] + "\n`move_card` first, then `pipeline_claim` (drift: reversed order).\n" + t[i:]
open(sys.argv[1], "w", encoding="utf-8").write(t)
PY
  python3 "$TMP/sect.py" "$TMP/k3-rev.md" 'Boards' >"$TMP/k3-rev-sec.md" 2>/dev/null
  if python3 - "$TMP/k3-rev-sec.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
sys.exit(0 if (t.find("move_card") >= 0 and t.find("pipeline_claim") >= 0 and t.find("move_card") < t.find("pipeline_claim")) else 1)
PY
  then
    fail "k3 control: the reversed-order copy passed the ordering arm — the pin is vacuous"
  fi
  cp "$B_AL" "$TMP/k3-ok.md"
  python3 - "$TMP/k3-ok.md" <<'PY'
import sys
t = open(sys.argv[1], encoding="utf-8").read()
i = t.find("## Boards")
t = t[:i] + "\n`pipeline_claim` first, then `move_card` + the claim comment (drift: correct order).\n" + t[i:]
open(sys.argv[1], "w", encoding="utf-8").write(t)
PY
  python3 "$TMP/sect.py" "$TMP/k3-ok.md" 'Boards' >"$TMP/k3-ok-sec.md" 2>/dev/null
  python3 - "$TMP/k3-ok-sec.md" <<'PY' || fail "k3 control: the correct-order copy failed the ordering arm — the pin rejects the shape it must accept"
import sys
t = open(sys.argv[1], encoding="utf-8").read()
sys.exit(0 if (t.find("move_card") >= 0 and t.find("pipeline_claim") >= 0 and t.find("pipeline_claim") < t.find("move_card")) else 1)
PY
  ok "k3[C18 AC3]: the registration-before-move ordering (pipeline_claim before move_card + claim comment) holds in all three bodies (source + mirror) and the skill; the reversed-order mutant reddens and the correct-order fixture passes"
fi

# --- k4: lease-vocabulary zero battery across bodies + commands (AC3) -------
# The five retired tokens never read in a coord body or a boards command:
# occupied (contention class), shared: true (co-tenancy override),
# pipeline_heartbeat (the retired lease verb), lock-availability (the dead
# pre-filter), 3-attempt (the retired contention cap). The registration
# doctrine replaces all five (the boards skill is the home, cited not
# restated).
if want k4; then
  for f in "$B_AL" "$B_LO" "$B_PR" "$M_AL" "$M_LO" "$M_PR" "$C1" "$C2" "$C3" "$C1M" "$C2M" "$C3M"; do
    [ -f "$f" ] || fail "k4[C18 AC3]: $f missing (harness fault)"
    for tok in 'occupied' 'shared: true' 'pipeline_heartbeat' 'lock-availability' '3-attempt'; do
      if grep -Eiq "$tok" "$f"; then
        fail "k4[C18 AC3]: $f still carries the retired lease token '$tok' — the zero battery is the registration doctrine's drift guard (red before C18 dev strips the heartbeat permission row + the lease pre-filter wording)"
      fi
    done
  done
  # Drift control: each token injected into a temp body copy must be caught
  # (non-vacuity per token).
  cp "$B_AL" "$TMP/k4-mutant.md"
  for tok in 'occupied' 'shared: true' 'pipeline_heartbeat' 'lock-availability' '3-attempt'; do
    printf '\n- drift: %s must be caught by the battery.\n' "$tok" >>"$TMP/k4-mutant.md"
    # The mutant accumulates the injected lines on purpose: token N's line is
    # appended before N's arm runs, so each arm catches its own token
    # regardless of the earlier ones.
    grep -Eiq "$tok" "$TMP/k4-mutant.md" \
      || fail "k4 control: the injected '$tok' token escaped the battery — the check is vacuous"
  done
  ok "k4[C18 AC3]: the five lease tokens are zero across the three bodies and three commands (source + mirror); all five injected mutants are caught"
fi

# --- k5: the twin law — alias ≡ -local (frontmatter-only delta), -pr delta --
# The TWIN LAW (AC4): agent-board-coord ≡ agent-board-coord-local byte-for-byte
# except the frontmatter name/description pair; -pr keeps its known deltas
# (the push-tail comment, the push permission block, the roster skill line +
# the pipeline-push-pr citation paragraph).
if want k5; then
  for pair in "$B_AL:$B_LO" "$M_AL:$M_LO"; do
    a=${pair%%:*}; b=${pair##*:}
    [ -f "$a" ] && [ -f "$b" ] || fail "k5[C18 AC4]: $a / $b missing (harness fault)"
    # The twin law's frontmatter delta is the name line + the description:
    # the source frontmatter is single-line, the generated mirror's is a
    # folded YAML block (description: >- + indented continuations) — the
    # normalizer covers both shapes.
    python3 - "$a" "$b" <<'PY' || fail "k5[C18 AC4]: the pair is not byte-identical modulo the frontmatter name/description pair — the twin law (alias ≡ -local) is broken"
import re, sys
def norm(p):
    t = open(p, encoding="utf-8").read()
    t = re.sub(r"(?m)^name: .*$", "name: X", t)
    t = re.sub(r"^description: >-\n(?:  .*\n)*", "description: X\n", t, flags=re.M)
    t = re.sub(r"(?m)^description: .*$", "description: X", t)
    return t
sys.exit(0 if norm(sys.argv[1]) == norm(sys.argv[2]) else 1)
PY
  done
  for tok in 'pushes the ticket branch for remote build/test' 'Push allowed for remote' 'git push*main*' 'pipeline-push-pr'; do
    grep -qF "$tok" "$B_PR" \
      || fail "k5[C18 AC4]: $B_PR lost the -pr delta token '$tok' — the -pr deltas (push tail, roster, pipeline-push-pr line) are unchanged by C18 (red if C18 dev touched them)"
  done
  grep -qF 'Push is denied outright' "$B_PR" \
    && fail "k5[C18 AC4]: $B_PR carries the -local push-denied comment — the -pr push-tail delta is the allowed shape, the denied shape is the -local/alias shape"
  # Control: a byte injected into a temp -local copy must redden the twin arm.
  cp "$B_LO" "$TMP/k5-off.md"
  printf '\ndrift: the twin law must catch this byte.\n' >>"$TMP/k5-off.md"
  if python3 - "$B_AL" "$TMP/k5-off.md" <<'PY'
import re, sys
def norm(p):
    t = open(p, encoding="utf-8").read()
    t = re.sub(r"(?m)^name: .*$", "name: X", t)
    t = re.sub(r"^description: >-\n(?:  .*\n)*", "description: X\n", t, flags=re.M)
    t = re.sub(r"(?m)^description: .*$", "description: X", t)
    return t
sys.exit(0 if norm(sys.argv[1]) == norm(sys.argv[2]) else 1)
PY
  then
    fail "k5 control: the mutated -local copy still matched the alias — the twin arm is vacuous"
  fi
  # Control: strip the roster delta from a temp -pr copy — the delta arm
  # must redden.
  sed 's/pipeline-push-pr/pipeline-push-PR-STRIPPED/g' "$B_PR" >"$TMP/k5-pr-off.md"
  grep -qF 'pipeline-push-pr' "$TMP/k5-pr-off.md" \
    && fail "k5 control: the delta-stripped -pr copy still carries the token — the delta arm is vacuous"
  ok "k5[C18 AC4]: the twin law holds — alias ≡ -local byte-identical modulo the frontmatter pair (source + mirror), the -pr deltas (push tail, roster, pipeline-push-pr) intact; both drift controls bite"
fi

# --- k6: the Session-origin fragments are byte-untouched (AC5) -------------
# The three boards command files carry the two-line Session-origin fragment
# (the rule line + the backtick command line); C18 must not touch it (any
# edit within 5 lines is a near-miss the review re-runs the ladder on). The
# bytes are the pin; the b0-b6 ladder's GREEN is the behavioral half.
if want k6; then
  for f in "$C1" "$C2" "$C3" "$C1M" "$C2M" "$C3M"; do
    [ -f "$f" ] || fail "k6[C18 AC5]: $f missing (harness fault)"
    frag=$(python3 - "$f" <<'PY'
import sys
lines = open(sys.argv[1], encoding="utf-8").read().splitlines()
for i, l in enumerate(lines):
    if "Session origin rule:" in l:
        print("\n".join([l, lines[i + 1]]))
        sys.exit(0)
sys.exit(1)
PY
    ) || fail "k6[C18 AC5]: $f has no Session-origin rule line (harness fault — the fragment is pre-existing)"
    h=$(printf '%s\n' "$frag" | sha256sum | cut -d' ' -f1)
    [ "$h" = "$SO_HASH" ] \
      || fail "k6[C18 AC5]: $f's Session-origin fragment is not byte-identical to the frozen baseline (sha256 $h vs $SO_HASH) — AC5: the fragment is byte-untouched; a legitimate rewrite re-pins the hash in the same commit"
  done
  # Control: a byte mutated inside the backtick line must redden the hash arm.
  cp "$C1" "$TMP/k6-mutant.md"
  sed -i "0,/Session origin: UNRESOLVED (no Coder app-origin env)/s//Session origin: UNRESOLVED (no Coder app-origin env-x)/" "$TMP/k6-mutant.md"
  mh=$(printf '%s\n' "$(python3 - "$TMP/k6-mutant.md" <<'PY'
import sys
lines = open(sys.argv[1], encoding="utf-8").read().splitlines()
for i, l in enumerate(lines):
    if "Session origin rule:" in l:
        print("\n".join([l, lines[i + 1]]))
        sys.exit(0)
sys.exit(1)
PY
)" | sha256sum | cut -d' ' -f1)
  [ "$mh" = "$SO_HASH" ] \
    && fail "k6 control: the mutated fragment still hashed to the baseline — the hash arm is vacuous"
  # The b0-b6 ladder (its own arm) must stay GREEN — C18 touches none of the
  # five surfaces it pins.
  bash tests/session-origin/script.sh b0 b1 b2 b3 b4 b5 b6 >"$TMP/k6-ladder.log" 2>&1 \
    || { tail -n 5 "$TMP/k6-ladder.log" >&2; fail "k6[C18 AC5]: the session-origin b0-b6 ladder is not green — the C18 edits touched a pinned surface (the near-miss the review re-runs on)"; }
  ok "k6[C18 AC5]: the Session-origin fragment is byte-identical (sha256 $SO_HASH) in all three boards command files (source + mirror), the mutated-fragment control reddens, and the b0-b6 ladder is green"
fi

# --- k7: the kickoff.claim STATE-schema note (AC7) -------------------------
# The Card-driven kickoff section records the claim in STATE.json; C18 keeps
# the key name (schema stability — this ticket's own STATE.json must stay
# readable by the resume rule) but the value's semantics move: the recorded
# set now keys on the registration id, pipelines is null/omitted. The note
# lives in the section.
if want k7; then
  python3 "$TMP/sect.py" "$SRC" 'Card-driven kickoff' >"$TMP/k7-sec.md" 2>"$TMP/k7-err" \
    || fail "k7[C18 AC7]: $(cat "$TMP/k7-err") — the Card-driven kickoff section is the note's home (harness fault)"
  grep -qF 'kickoff.claim' "$TMP/k7-sec.md" \
    || fail "k7[C18 AC7]: the Card-driven kickoff section does not record the kickoff.claim key — the key name is schema-stable (this ticket's own STATE.json stays readable by the resume rule) (red before C18 dev lands the note)"
  grep -Eqi 'registration' "$TMP/k7-sec.md" \
    || fail "k7[C18 AC7]: the Card-driven kickoff section's claim record does not name the registration semantics — the value now records the registration id (set_id→registration id, pipelines null/omitted); the note is the schema's single home (red before C18 dev)"
  # Control: strip the key from a temp copy — the arm must redden.
  # C18 close-out control repair (same self-match class as k2): the old
  # s/kickoff\.claim/kickoff.claim-STRIPPED/g kept the needle in its own
  # replacement — the control reddened regardless of source text. KICKOFF-KEY
  # is needle-free.
  sed 's/kickoff\.claim/KICKOFF-KEY/g' "$SRC" >"$TMP/k7-off.md"
  if python3 "$TMP/sect.py" "$TMP/k7-off.md" 'Card-driven kickoff' 2>/dev/null | grep -qF 'kickoff.claim'; then
    fail "k7 control: the key-stripped copy still passed — the schema-note arm is vacuous"
  fi
  ok "k7[C18 AC7]: the Card-driven kickoff section carries the kickoff.claim schema note (key name stable, registration value semantics recorded); the key-stripped control reddens"
fi

printf 'PASS: cf-140 C18 intake checks (%d ok)\n' "$checks"
