#!/usr/bin/env bash
# AD-387 conflict-sweep surface suite (agent-test, 2026-12-19).
#
# Pins C01 "## Tests": the boards skill's Reconcile section must carry the
# conflict-sweep duty paragraph — the typed forge leg with its mergeable
# dirty signal (a1, AC1/AC2), the null/lazy-compute honesty law (a2, AC2),
# the dead-session resolution leg under the "Prompt archived anyway" ruling
# (a3, AC3), the PR-scoped bounded cadence (a4, AC4) and the no-merge /
# no-push / no-branch-write bound extended to the sweep (a5, AC4) — with
# two drop controls proving the needles non-vacuous (AC5, the AD-308
# lesson applied from the start). Windowed-grep pattern of
# tests/ad-298/surface.sh: every positive leg runs over SOURCE and the
# generated mirror; the tokens below are the contract, the wording is
# dev's.
#
# AC trace: a1[C01 AC1/AC2 — the sweep leg: list_repo_pull_requests +
# the mergeable dirty signal, one Reconcile passage] a2[C01 AC2 — the
# honesty law: mergeable-tied null/lazy-compute never-a-conflict]
# a3[C01 AC3 — the dead-session leg: Sessions-stack mention + the
# prompt-archived-anyway attempt + the never-recreate law + the
# undelivered-attempt degrade to card comment] a4[C01 AC4 — bounded
# cadence: one prompt per PR per state change, the PR-scoped spelling
# distinct from C13's per-run] a5[C01 AC4 — the no-merge/no-push/
# no-branch-write bound covering the sweep] controls[C01 AC5 — the
# cadence-strip and dead-leg-strip copies redden their needles]
#
# Red posture: a1/a2 are DESIGNED RED at base ('mergeable' appears
# nowhere in the Reconcile section), a3/a5 DESIGNED RED (their groups
# exist but scatter beyond one window), a4 DESIGNED RED (no PR-scoped
# cadence spelling — C13's 'per run' does not satisfy 'prompt per PR').
# The controls are DORMANT at base (no sentence to strip) and bite once
# dev lands the paragraph. The cadence strip is case-sensitive on 'PR':
# an insensitive 'PR' matches the 'pr' inside 'prompt' and reddens on
# C13's own sentence — the K10-repair class. The dead-session strip is
# section-scoped: the whole-file form matches unrelated 'sessions' +
# 'archived' spans outside the Reconcile section.
#
# Offline-deterministic text pins; no server, no board call.
#
# Usage:
#   bash tests/ad-387/surface.sh            # a1..a5
#   bash tests/ad-387/surface.sh a3 a4      # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BD_SRC=".rulesync/skills/boards-reconcile/SKILL.md"
BD_GEN=".opencode/skills/boards-reconcile/SKILL.md"

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/ad387-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

# Section extractor + OR-group minimum-window checker — the ad-298 shape,
# reused verbatim so the suites read alike. Needle groups are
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

# Every leg runs over BOTH source and mirror; the tokens are the contract,
# the wording is dev's.
check_pair() { # check_pair <file> <tlabel> <heading-pat|FULL> <span> <group|sep>...
  local file="$1" label="$2" heading="$3" span="$4"; shift 4
  [ -f "$file" ] || fail "harness: $file missing"
  python3 - "$TMP/sec.py" "$file" "$heading" "$span" "$@" <<'PY' || fail "$label[$file]: text pin failed (reason above)"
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
check_both() { local label="$1"; shift; for f in "$BD_SRC" "$BD_GEN"; do check_pair "$f" "$label" "$@"; done; }

# Control support: needle.py is the exit-code-only window check (the
# control requires the needle to FAIL on the stripped copy); strip.py
# builds the fixture — the Reconcile section with ONE period-free span
# removed, re-wrapped with its heading so section() still resolves it.
cat >"$TMP/needle.py" <<'PY'
import sys
sys.path.insert(0, ".")
ns = {}
exec(open(sys.argv[1]).read(), ns)
path, heading, span = sys.argv[2], sys.argv[3], int(sys.argv[4])
groups = [[a for a in g.split("|") if a] for g in sys.argv[5:]]
hay = ns["section"](path, heading)
if hay is None:
    sys.exit(1)
best, why = ns["window"](hay, groups, span)
sys.exit(0 if (best is not None and why is None) else 1)
PY

# Case-sensitive on 'PR' / 'Sessions': the insensitive form matches the
# 'pr' inside 'prompt' (C13's own sentence) and lowercase 'sessions'
# spans outside the section — both strip the wrong text.
cat >"$TMP/strip.py" <<'PY'
import re, sys
ns = {}
exec(open(sys.argv[1]).read(), ns)
src, out, mode = sys.argv[2], sys.argv[3], sys.argv[4]
text = open(src, encoding="utf-8").read()
m = re.search(r"(?ims)^#{2,4}[^\n]*reconcile loop[^\n]*\n(.*?)(?=^#{1,4} |\Z)", text)
if not m:
    sys.exit(2)
sec = m.group(0)
if mode == "cadence":
    pat = re.compile(r"[^.]*?(?:one|single|at most one)[^.]*?prompt[^.]*?PR[^.]*?state change[^.]*\.")
elif mode == "dead":
    pat = re.compile(r"[^.]*?(?:Sessions[^.]*?archived|archived[^.]*?Sessions)[^.]*?\.")
else:
    sys.exit(2)
mm = pat.search(sec)
if not mm:
    sys.exit(3)
open(out, "w", encoding="utf-8").write(sec[:mm.start()] + sec[mm.end():])
PY

# The two control-group spellings, shared by the main legs and the
# controls so both read the same contract.
A3_GROUPS=('Sessions' 'archived' 'prompt' 'never recreate|never recreates' 'card comment' 'owner')
A4_GROUPS=('one prompt|single prompt|at most one prompt' 'prompt per PR|prompt per conflicted PR|prompt per dirty PR' 'state change')

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["a$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^a([1-5])$ ]] || fail "unknown check id '$a' (expected a1..a5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- a1: the sweep leg (C01 AC1/AC2) — designed red until C01 dev ------------
# The typed list leg and its dirty signal read as ONE Reconcile passage:
# list_repo_pull_requests with mergeable as the conflict signal.
if want a1; then
  check_both "a1[C01 AC1/AC2]" "reconcile loop" 2600 \
    'list_repo_pull_requests' 'mergeable' \
    || fail "a1[C01 AC1/AC2]: the Reconcile section carries no sweep passage naming the typed list leg + the mergeable dirty signal in one passage — designed red until C01 dev"
  ok "a1[C01 AC1/AC2]: sweep leg pinned — list_repo_pull_requests + mergeable in one passage (src+mirror)"
fi

# --- a2: the honesty law (C01 AC2) — designed red until C01 dev --------------
# The mergeable-tied null law: null is lazy-compute, never a conflict.
# The window carries 'mergeable', so C13's merge_state-flavoured honesty
# sentence cannot satisfy it — the AD-308 lesson baked into the groups.
if want a2; then
  check_both "a2[C01 AC2]" "reconcile loop" 2600 \
    'mergeable' 'lazy' 'null' 'conflict' \
    || fail "a2[C01 AC2]: the Reconcile section carries no mergeable-tied null/lazy-compute never-a-conflict sentence — designed red until C01 dev"
  ok "a2[C01 AC2]: honesty law pinned — null/lazy-compute never a conflict, mergeable-tied (src+mirror)"
fi

# --- a3: the dead-session leg (C01 AC3) — designed red until C01 dev ---------
# The ruling's needles in one passage: the Sessions-stack resolution, the
# prompt attempt EVEN on an archived/dead record, the never-recreate law
# and the undelivered-attempt degrade to card comment + owner leg.
if want a3; then
  check_both "a3[C01 AC3]" "reconcile loop" 2600 "${A3_GROUPS[@]}" \
    || fail "a3[C01 AC3]: the Reconcile section carries no dead-session leg naming the Sessions-stack + prompt-archived-anyway + never-recreate + card-comment degrade in one passage — designed red until C01 dev"
  # Control: a copy stripping the dead-session leg reddens a3.
  rc=0
  python3 "$TMP/strip.py" "$TMP/sec.py" "$BD_SRC" "$TMP/a3-noleg.md" dead || rc=$?
  case "$rc" in
    3) skip "a3 control: the dead-session leg has not landed yet — control dormant" ;;
    0) python3 "$TMP/needle.py" "$TMP/sec.py" "$TMP/a3-noleg.md" "reconcile loop" 2600 "${A3_GROUPS[@]}" >/dev/null 2>&1 \
         && fail "a3 control: a dead-leg-stripped copy still passes — the leg needle is vacuous" || true ;;
    *) fail "a3 control: strip fixture failed (rc=$rc)" ;;
  esac
  ok "a3[C01 AC3]: dead-session leg pinned — Sessions-stack + archived attempt + never-recreate + card-comment degrade (src+mirror; dead-leg-strip control bites)"
fi

# --- a4: bounded cadence (C01 AC4) — designed red until C01 dev --------------
# The sweep's cadence is PR-scoped — 'prompt per PR … state change' — a
# spelling C13's per-run sentence cannot satisfy, so the two cadences
# stay distinguishable and the drop control bites.
if want a4; then
  check_both "a4[C01 AC4]" "reconcile loop" 2600 "${A4_GROUPS[@]}" \
    || fail "a4[C01 AC4]: the Reconcile section carries no PR-scoped bounded-cadence sentence (one prompt per PR per state change) — designed red until C01 dev"
  # Control: a copy stripping the cadence sentence reddens a4.
  rc=0
  python3 "$TMP/strip.py" "$TMP/sec.py" "$BD_SRC" "$TMP/a4-nocadence.md" cadence || rc=$?
  case "$rc" in
    3) skip "a4 control: the PR-scoped cadence sentence has not landed yet — control dormant" ;;
    0) python3 "$TMP/needle.py" "$TMP/sec.py" "$TMP/a4-nocadence.md" "reconcile loop" 2600 "${A4_GROUPS[@]}" >/dev/null 2>&1 \
         && fail "a4 control: a cadence-stripped copy still passes — the cadence needle is vacuous" || true ;;
    *) fail "a4 control: strip fixture failed (rc=$rc)" ;;
  esac
  ok "a4[C01 AC4]: bounded cadence pinned — one prompt per PR per state change (src+mirror; cadence-drop control bites)"
fi

# --- a5: the write bound extended to the sweep (C01 AC4) — designed red ------
# The reconciler's no-merge/no-push/no-branch-write bound must cover the
# sweep: one passage carrying merge + push + branch + sweep. C13's bound
# sentence has no 'sweep', so it cannot satisfy this window.
if want a5; then
  check_both "a5[C01 AC4]" "reconcile loop" 2600 \
    'merge' 'push' 'branch' 'sweep' \
    || fail "a5[C01 AC4]: the Reconcile section carries no no-merge/no-push/no-branch-write bound covering the sweep — designed red until C01 dev"
  ok "a5[C01 AC4]: write bound pinned — never merge/push/touch a branch, extended to the sweep (src+mirror)"
fi

printf 'PASS: ad-387 conflict-sweep surface (%d ok)\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1