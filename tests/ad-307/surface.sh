#!/usr/bin/env bash
# AD-307 reconciler fresh-read surface suite (agent-test, 2026-12-18).
#
# Pins C01 "## Tests" over the agent-card-reconcile source + generated
# mirror: the fresh-read-before-act bullet (must-call set + notify-on-failed-
# read duty, one passage of the Reconcile section) and the plan Commands the
# chunk names (rulesync generate --check + double-generate idempotence, the
# loop-file byte-frozen guard). Same-commit rule as tests/ad-298/surface.sh:
# every positive leg runs over SOURCE and the generated mirror; a red says
# the landed text lacks a pinned fact or dev wrote it somewhere else than
# the chunk says.
#
# AC trace:
#   t1 [C01 AC1 — the new bullet: pipeline_status + pipeline_reconcile_state
#       + preload_board scoped In Process + the failed-read notify duty
#       (question / card comment naming the failed read), one passage of the
#       Reconcile section; the notify checker is the strict leg — proximity
#       of notif+fail with a notify channel in the window, so the section's
#       pre-existing 'question-notify push predicate' mention cannot satisfy
#       it vacuously]
#   t2 [C01 AC1 — extend, not duplicate: the L177 'pipeline_status first'
#       bullet survives verbatim; the new bullet is additive beside it]
#   t3 [C01 AC2 — the source frontmatter (whole block, no exception line)
#       is byte-identical to base: the edit is body-only, zero permission
#       churn]
#   t4 [C01 AC5 — source body == mirror body byte-for-byte: regenerate,
#       never hand-edit]
#   t5 [C01 AC3/AC4 — plan Commands: rulesync generate --check clean + the
#       second generate a no-op; .agents/loops/card-reconcile.md diff-clean
#       vs base (the byte-frozen scope bound)]
#
# Red posture: t1 is DESIGNED RED at base — the section names no
# preload_board read, no 'In Process' scope and no notify-on-failed-read
# duty (EXPLORE §4: no notify language exists in the body at all), so the
# window misses its groups and the notify checker finds no sentence. t2..t5
# are green at base and HOLD — they fail only on breach (a replaced L177
# bullet, a frontmatter touch, a hand-edited mirror, a stale mirror, a
# non-idempotent regen, a loop-file edit). The wording is dev's; these
# needles are the contract. AC6 (aislop ci --changes) is a review-run
# Commands gate, not a suite arm — it needs the landed diff to scan.
#
# Offline-deterministic text pins plus the plan Commands; no server, no
# board call.
#
# Usage:
#   bash tests/ad-307/surface.sh         # t1..t5
#   bash tests/ad-307/surface.sh t2 t4   # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

AG_SRC=".rulesync/subagents/agent-card-reconcile.md"
AG_GEN=".opencode/agents/agent-card-reconcile.md"
LOOPR=".agents/loops/card-reconcile.md"

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/ad307-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

BASE=$(git merge-base main HEAD)

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 5); do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-5]$ ]] || fail "unknown check id '$a' (expected t1..t5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Section extractor + OR-group minimum-window checker — the ad-298/boards-deps
# shape, reused verbatim so the suites read alike. Needle groups are
# alternation lists: the window must contain one match of EVERY group.
cat >"$TMP/sec.py" <<'PY'
import re, sys

def section(path, heading_pat):
    text = open(path).read()
    m = re.search(rf"(?ims)^#{{2,4}}[^\n]*{heading_pat}[^\n]*\n(.*?)(?=^#{{1,4}} |\Z)", text)
    return m.group(0) if m else None

def window(hay, groups, span):
    pts = []
    need = 0
    for gi, alts in enumerate(groups):
        found = False
        for alt in alts:
            for m in re.finditer(re.escape(alt), hay, re.I):
                pts.append((m.start(), gi)); found = True
        if not found:
            return None, [a for a in alts]
        need += 1
    pts.sort()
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

check_pair() { # check_pair <file> <tlabel> <heading-pat|FULL> <span> <group|~sep>...
  local file="$1" label="$2" heading="$3" span="$4"; shift 4
  [ -f "$file" ] || fail "harness: $file missing"
  python3 - "$TMP/sec.py" "$file" "$heading" "$span" "${@//§/|}" <<'PY' || fail "$label[$file]: text pin failed (reason above)"
import sys
sys.path.insert(0, ".")
ns = {}
exec(open(sys.argv[1]).read(), ns)
path, heading, span = sys.argv[2], sys.argv[3], int(sys.argv[4])
groups = [[a for a in g.split("|") if a] for g in sys.argv[5:]]
if heading == "FULL":
    hay = open(path).read()
else:
    hay = ns["section"](path, heading)
    if hay is None:
        print(f"no section heading matching {heading!r} — the pinned facts must live where the chunk says")
        sys.exit(1)
best, why = ns["window"](hay, groups, span)
if best is None:
    print(f"needle group {why!r} absent from the section — the pinned contract fact is not in the landed text")
    sys.exit(1)
if why:
    print(f"no single passage of {span} chars covers all needle groups (min span {best}) — the contract facts must read as one passage, not file-wide scatter")
    sys.exit(1)
print("ok")
PY
}

# The strict notify-on-failed-read checker: a notif match and a fail match
# within NOTIFY_SPAN chars, with a notify channel (question / card comment)
# inside that window. The section's pre-existing "question-notify push
# predicate's ignored list" mention (an interrupt-event fact, L185-era) has
# no 'fail' neighbor and cannot satisfy this leg; only the landed duty can.
cat >"$TMP/notify.py" <<'PY'
import re, sys

def section(path, heading_pat):
    text = open(path).read()
    m = re.search(rf"(?ims)^#{{2,4}}[^\n]*{heading_pat}[^\n]*\n(.*?)(?=^#{{1,4}} |\Z)", text)
    return m.group(0) if m else None

NOTIFY_SPAN = 400
path = sys.argv[1]
sec = section(path, "scheduled loop")
if sec is None:
    print("no '## The reconciler (scheduled loop)' section"); sys.exit(1)
for m in re.finditer(r"notif\w*", sec, re.I):
    lo = max(0, m.start() - NOTIFY_SPAN)
    win = sec[lo:m.end() + NOTIFY_SPAN]
    if not re.search(r"fail\w*", win, re.I):
        continue
    if re.search(r"question|card comment", win, re.I):
        print("ok"); sys.exit(0)
print("no failed-read notify duty: no notif+fail proximity carrying a question/card-comment channel in the Reconcile section")
sys.exit(1)
PY

# Frontmatter extractor for the base-freeze comparison (t3).
cat >"$TMP/fm.py" <<'PY'
import re, sys
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1], encoding="utf-8").read(), re.S)
if not m:
    print(f"{sys.argv[1]}: no YAML frontmatter"); sys.exit(1)
sys.stdout.write(m.group(1))
PY

# Generated-parity checker: body after the frontmatter must match (the
# ad-298 precedent — the agent pair's frontmatter is rulesync output, the
# body is the contract text).
cat >"$TMP/parity.py" <<'PY'
import re, sys
def body(p):
    text = open(p, encoding="utf-8").read()
    m = re.match(r"^---\n.*?\n---\n", text, re.S)
    return (text[m.end():] if m else text).lstrip("\n")
a, b = body(sys.argv[1]), body(sys.argv[2])
if a != b:
    print(f"{sys.argv[2]} body differs from {sys.argv[1]} — regenerate, never hand-edit"); sys.exit(1)
PY

# --- t1: the fresh-read bullet (C01 AC1) — designed red until C01 dev + regen ---
# The Reconcile section must carry, in one passage: the three must-call reads
# (pipeline_status, pipeline_reconcile_state read, the live board read
# preload_board scoped In Process) AND the notify-on-failed-read duty naming
# a question / card comment channel. The window leg pins the token set; the
# notify leg is the strict non-vacuous one.
if want t1; then
  for f in "$AG_SRC" "$AG_GEN"; do
    check_pair "$f" "t1[C01 AC1]" "scheduled loop" 2600 \
      'pipeline_status' 'pipeline_reconcile_state' 'preload_board' 'In Process' \
      || fail "t1[C01 AC1]: the Reconcile section carries no fresh-read bullet naming the must-call set (pipeline_status + pipeline_reconcile_state + preload_board scoped In Process) in one passage — designed red until C01"
    python3 "$TMP/notify.py" "$f" \
      || fail "t1[C01 AC1]: $f — the Reconcile section carries no notify-on-failed-read duty (a failed must-call read notifies the user via question/card comment naming the failed read) — designed red until C01"
  done
  # Positive control: a synthetic compliant bullet must PASS both legs —
  # the pins are satisfiable, not impossible-by-construction. Negative
  # control: the PRE-IMPLEMENTATION base text must FAIL the notify leg —
  # read from $BASE, never the working-tree file (post-landing the working
  # tree carries the bullet and must pass, so pointing the control at it
  # would be self-contradictory).
  cat >"$TMP/t1-compliant.md" <<'MD'
## The reconciler (scheduled loop)

- Before acting on a tick, make the fresh context reads: `pipeline_status`, `pipeline_reconcile_state` (action: read) and the live board read (`preload_board` scoped `In Process`). If any of those reads fails, NOTIFY the user — a question or a card comment naming the failed read — never act on stale, remembered or degraded state; the /boards Reconcile section owns the read mechanics.
MD
  check_pair "$TMP/t1-compliant.md" "t1 control" "scheduled loop" 2600 \
    'pipeline_status' 'pipeline_reconcile_state' 'preload_board' 'In Process' \
    || fail "t1 POSITIVE CONTROL FAILED — the contract rejects the compliant fixture; the pin is wrong, not the surface"
  python3 "$TMP/notify.py" "$TMP/t1-compliant.md" >/dev/null \
    || fail "t1 POSITIVE CONTROL FAILED — the notify checker rejects the compliant fixture"
  git show "$BASE:$AG_SRC" >"$TMP/t1-base.md"
  python3 "$TMP/notify.py" "$TMP/t1-base.md" >/dev/null 2>&1 \
    && fail "t1 NEGATIVE CONTROL FAILED — the notify checker accepted the base text (no bullet); the arm is vacuous"
  ok "t1[C01 AC1]: fresh-read bullet pinned — must-call set + notify duty in one passage (src+mirror), positive/negative controls prove teeth"
fi

# --- t2: extend, not duplicate (C01 AC1) — green at base, HOLD -------------------
# The L177 bullet ('pipeline_status first') survives verbatim: the new text
# is an ADDITIVE bullet beside it (DECISIONS: additive keeps the existing
# bullet intact and the diff reviewable), never a replacement.
if want t2; then
  for f in "$AG_SRC" "$AG_GEN"; do
    grep -qF 'You run exactly one Reconcile iteration per wake or tick, `pipeline_status` first — nothing else.' "$f" \
      || fail "t2[C01 AC1]: $f lost the 'pipeline_status first' bullet — the fresh-read duty extends it, it never replaces it"
  done
  ok "t2[C01 AC1]: the pipeline_status-first bullet survives verbatim in src+mirror — the duty is additive"
fi

# --- t3: the frontmatter freeze (C01 AC2) — green at base, HOLD --------------------
# Whole frontmatter block byte-identical to base: the edit is body-only, so
# zero permission churn rides the change (no description exception — AC2
# names no line).
if want t3; then
  [ -f "$AG_SRC" ] || fail "t3[C01 AC2]: $AG_SRC missing"
  git show "$BASE:$AG_SRC" >"$TMP/base-agent.md"
  python3 "$TMP/fm.py" "$AG_SRC" >"$TMP/fm-head.txt"
  python3 "$TMP/fm.py" "$TMP/base-agent.md" >"$TMP/fm-base.txt"
  diff "$TMP/fm-base.txt" "$TMP/fm-head.txt" \
    || fail "t3[C01 AC2]: the agent source frontmatter moved from base — C01 is body-only; the permission block stays untouched (a frontmatter diff is a FAIL)"
  ok "t3[C01 AC2]: source frontmatter byte-identical to base — body-only bound holds"
fi

# --- t4: source ↔ mirror body parity (C01 AC5) — green at base, HOLD --------------
if want t4; then
  [ -f "$AG_GEN" ] || fail "t4[C01 AC5]: $AG_GEN missing — sources and generated land in the same rulesync generate commit"
  python3 "$TMP/parity.py" "$AG_SRC" "$AG_GEN" \
    || fail "t4[C01 AC5]: the generated agent body diverges from the source — regenerate, never hand-edit"
  ok "t4[C01 AC5]: mirror body byte-identical to source body (verbatim-carry invariant)"
fi

# --- t5: plan Commands — regen hygiene + loop freeze (C01 AC3/AC4) ----------------
if want t5; then
  RS=""
  if command -v rulesync >/dev/null 2>&1; then RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "t5[C01 AC3]: rulesync not resolvable here — generate --check + idempotence skipped with warning"
  else
    timeout 300 $RS generate --check >"$TMP/rscheck.log" 2>&1 \
      || { tail -n 15 "$TMP/rscheck.log" >&2; fail "t5[C01 AC3]: rulesync generate --check not clean — generated surfaces stale or hand-edited"; }
    git status --porcelain >"$TMP/before.txt"
    timeout 300 $RS generate >"$TMP/rs2.log" 2>&1 \
      || { tail -n 15 "$TMP/rs2.log" >&2; fail "t5[C01 AC3]: rulesync generate failed"; }
    git status --porcelain >"$TMP/after.txt"
    diff "$TMP/before.txt" "$TMP/after.txt" >/dev/null \
      || fail "t5[C01 AC3]: the second rulesync generate is NOT a no-op — the tree moved on regen (non-idempotent generator or uncommitted source/mirror skew)"
    ok "t5[C01 AC3]: rulesync generate --check clean + second generate a no-op"
  fi
  # AC4 scope bound: the loop file is byte-frozen (owner-owned, fingerprint
  # rotation) — any diff vs base is a scope breach. BASE-vs-worktree covers
  # the committed + uncommitted legs.
  [ -f "$LOOPR" ] || fail "t5[C01 AC4]: $LOOPR missing"
  git diff --quiet "$BASE" -- "$LOOPR" \
    || fail "t5[C01 AC4]: $LOOPR changed vs base — the loop file is byte-frozen (owner-owned scope bound); C01 must not touch it"
  ok "t5[C01 AC4]: loop file byte-frozen vs base"
fi

printf 'PASS: ad-307 reconciler fresh-read surface (%d ok)\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1