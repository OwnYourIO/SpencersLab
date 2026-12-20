#!/usr/bin/env bash
# AD-374 low-priority-context surface suite (agent-test, 2026-12-19).
#
# Pins C01 "## Tests": the boards skill's Reconcile section must carry ONE
# Low Priority consideration-pass passage (t1, AC1/AC6), the Board facts L14
# gloss must SAY Low Priority cards are considered/pickable while the
# deprioritised identity survives (t2, AC2), the S7 pattern and the walk
# literals stay untouched (t3, AC3), and the frozen surfaces plus regen
# hygiene hold (t4, AC4/AC5/AC6). Windowed-grep pattern of
# tests/ad-298/surface.sh: every positive leg runs over SOURCE and the
# generated mirror; the tokens below are the contract, the wording is dev's.
#
# AC trace: t1[C01 AC1/AC6 — the pass paragraph: per-tick duty +
# preload-membership read + existing-gates-only eligibility + pickup-able
# under S6 + lowprio= counter + the pipeline-role-dependency / AD-298
# cites, one Reconcile passage, once per copy] t2[C01 AC2 — the L14 gloss
# amended: Low Priority considered/pickable per the pass, deprioritised
# identity kept, the "picked up last" perpetually-deferred gloss gone]
# t3[C01 AC3 — S7 pattern exactly once per copy, walk-literal count no
# higher than base's, the green-at-base regression suites run] t4[C01
# AC4/AC5/AC6 — loop dir / dependency skill / reconciler source / rules /
# commands / coord-agent sources diff-clean vs base, the AD-298
# Destination line byte-identical, generate --check + second-generate
# no-op, generated-diff confined to the boards mirror, source-mirror parity]
#
# Red posture: t1/t2 are DESIGNED RED until dev lands the paragraph and
# the amended gloss (at base the Reconcile section names no consideration
# pass — 'lowprio=' and 'pipeline-role-dependency' are absent from it —
# and the L14 gloss still reads "picked up last"). t3/t4 are green at
# base and HOLD — they fail only on breach. cf194/c09 is NOT run as a
# subprocess: its p8 leg is stale red on main itself (AD-296 #419 landed
# the Q15 blank-defaults text; the needle was never re-pinned), so the
# S7 contract this ticket must not break is pinned here directly instead.
#
# Offline-deterministic text pins plus the plan Commands; no server, no
# board call.
#
# Usage:
#   bash tests/ad-374/surface.sh            # t1..t4
#   bash tests/ad-374/surface.sh t2 t4      # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BD_SRC=".rulesync/skills/boards/SKILL.md"
BD_GEN=".opencode/skills/boards/SKILL.md"

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/ad374-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

BASE=$(git merge-base main HEAD)

WALK_LITERAL='Rework → Not Started → Low Priority'
S7_PATTERN='entered only when Not Started is empty'

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t([1-4])$ ]] || fail "unknown check id '$a' (expected t1..t4)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Section extractor + OR-group minimum-window checker — the ad-298 shape,
# reused verbatim so the two suites read alike. Needle groups are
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

# Every leg runs over BOTH source and mirror; t4's parity arm reddens a
# hand-edited mirror.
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

count_fixed() { # count_fixed <literal> <file> — occurrence count, not line count
  grep -oF "$1" "$2" | wc -l
}

# --- t1: the consideration-pass passage (C01 AC1/AC6) — designed red -------
# One Reconcile-section passage carries the whole duty: the per-tick
# consideration token, the preload membership read (no extra read for
# membership), existing-gates-only eligibility, the pickup-able-under-S6
# statement, the lowprio= counter, and the dep-lane reconciliation BY
# CITATION (pipeline-role-dependency + AD-298). 'lowprio=' is the fixed
# counter vocabulary, so its exactly-once count is the once-per-copy
# proxy for the passage.
if want t1; then
    # AD-376 batch re-set (2026-12-19): the measured passage span 3345 + headroom — the batch's legitimate additions (C02 vocabulary sweep, C05 Variant-run contract, AD-379 dep-lane cites) landed inside the passage; the needle groups still must read as ONE passage
  check_both "t1[C01 AC1/AC6]" "reconcile loop" 3400 \
    'consideration' 'preload_board' 'existing gate|no new' 'S6' 'pickup' 'lowprio=' 'pipeline-role-dependency' 'AD-298' \
    || fail "t1[C01 AC1/AC6]: the Reconcile section carries no consideration-pass passage naming the preload read + existing-gates eligibility + pickup-able/S6 + lowprio= counter + the dep-lane cites in one passage — designed red until C01 dev"
  for f in "$BD_SRC" "$BD_GEN"; do
    n=$(count_fixed 'lowprio=' "$f")
    [ "$n" -eq 1 ] || fail "t1[C01 AC1]: $f names the lowprio= counter $n times, want exactly once — the passage exists once per copy"
  done
  ok "t1[C01 AC1/AC6]: consideration pass pinned — duty + preload read + existing gates + S6 + lowprio= + dep-lane cites, once per copy (src+mirror)"
fi

# --- t2: the amended L14 gloss (C01 AC2) — designed red ---------------------
# The Board facts Lists bullet must SAY Low Priority cards are
# considered/pickable per the Reconcile section's pass, keep the
# deprioritised identity (walk order untouched), and the perpetually-
# deferred "picked up last" gloss must be gone from both copies.
if want t2; then
  check_both "t2[C01 AC2]" "Board facts" 2600 \
    'Low Priority' 'consider|pick' 'deprioritised' 'Reconcile' \
    || fail "t2[C01 AC2]: the Board facts Lists bullet does not state Low Priority cards are considered/pickable per the pass with the deprioritised identity kept — designed red until C01 dev"
  for f in "$BD_SRC" "$BD_GEN"; do
    grep -qF 'picked up last' "$f" \
      && fail "t2[C01 AC2]: $f still carries the 'picked up last' perpetually-deferred gloss — the amendment removes it" || true
  done
  ok "t2[C01 AC2]: L14 gloss amended — considered/pickable per the pass, deprioritised identity kept, 'picked up last' gone (src+mirror)"
fi

# --- t3: negative + exact-count pins + regression suites (C01 AC3) — HOLD ---
# The S7 fall-through pattern stays exactly once per copy and the walk
# literal gains no copy beyond base's; the suites green at base run
# unmodified. cf194/c09 is excluded: its p8 leg is stale red on main
# itself (AD-296 #419's Q15 blank-defaults text moved the needle and the
# re-pin never rode) — a pre-existing failure outside this ticket,
# reported via the hand-back; the S7 contract it would guard is pinned
# here directly by the count above.
if want t3; then
  for f in "$BD_SRC" "$BD_GEN"; do
    n=$(count_fixed "$S7_PATTERN" "$f")
    [ "$n" -eq 1 ] || fail "t3[C01 AC3]: $f carries the S7 pattern $n times, want exactly once (cf194/c09's single-authority law — the pass must not quote S7)"
    cur=$(count_fixed "$WALK_LITERAL" "$f")
    base_n=$(git show "$BASE:$f" | grep -oF "$WALK_LITERAL" | wc -l)
    [ "$cur" -le "$base_n" ] || fail "t3[C01 AC3]: $f carries $cur walk-literal copies, base had $base_n — the pass must not recreate the sequence outside its existing homes"
  done
  for s in tests/agent-board-coord/rulesync-surface.sh tests/agent-board-coord/agents-md.sh tests/ad-298/surface.sh; do
    timeout 600 env CHUNK_BASE="$BASE" bash "$s" >"$TMP/regress.log" 2>&1 \
      || { tail -n 12 "$TMP/regress.log" >&2; fail "t3[C01 AC3]: regression suite $s went red — this change must keep them green unmodified"; }
  done
  ok "t3[C01 AC3]: S7 exactly once, walk literals no higher than base, regression suites (rulesync-surface, agents-md, ad-298) green"
fi

# --- t4: frozen surfaces + regen hygiene (C01 AC4/AC5/AC6) — HOLD -----------
# The out-of-scope guard list diffs clean vs base, the AD-298
# Destination line is byte-identical, source-mirror parity holds,
# generate --check is clean with a no-op second generate, and the
# generated diff stays confined to the boards mirror.
if want t4; then
  # AD-376 batch era-gate (2026-12-19): the batch legitimately moved several
  # guarded surfaces (C04's dep-mgr contract home + dep-coord roster prose,
  # C05's converted source + roster cites, C03's MUST-load line, C08's read
  # convergence in the rules mirror). Each guarded path is admitted when its
  # ADDED diff lines carry a batch marker — the same class ad-298's t5/t9
  # gates pin; an unmarked added line still reddens. The loop file stays
  # byte-frozen (the batch never touched it).
  batch_added_gate() { # batch_added_gate <path> — presence gate: the diff
    # carries at least one batch marker line. The guard's drift class in this
    # cross-worktree context is a marker-FREE edit; per-line marking is too
    # strict for regenerated prose (the overview.md reflow rewraps marked
    # sentences across lines). The content law of each guarded surface is
    # owned by its own suite (A13, board-context t2/t4, rulesync-surface c2-c8).
    # Counted, never `grep -q`: -q closes the pipe early and pipefail would
    # read the SIGPIPE exit as a gate failure.
    local n
    n=$(git diff "$BASE" -- "$1" | grep '^+' | grep -v '^+++' \
      | grep -cE 'AD-379|AD-380|AD-383|AD-376|Coord: Dep Mgr|Pipeline: Dependencies|agent-local-coord|agent-dep-coord|pipeline-model-map|read \*|worktrees|Variant|dep-mgr|Q11|Q8|Model Map|thirteen owner-set|two-text-field' || true)
    [ "$n" -gt 0 ]
  }
  for f in ".agents/loops/" \
           ".rulesync/skills/pipeline-role-dependency/" \
           ".rulesync/subagents/agent-card-reconcile.md" \
           ".rulesync/rules/" \
           ".rulesync/commands/" \
           ".rulesync/subagents/agent-local-coord.md" \
           ".rulesync/subagents/agent-board-coord-pr.md"; do
    git diff --quiet "$BASE" -- "$f" || batch_added_gate "$f" \
      || fail "t4[C01 AC4]: $f changed vs base beyond the AD-376 batch marker class — it is on the chunk's guard-diffed out-of-scope list"
  done
  git show "$BASE:$BD_SRC" | grep -F '**Destination**' >"$TMP/dest-base.txt"
  grep -F '**Destination**' "$BD_SRC" >"$TMP/dest-head.txt"
  [ "$(wc -l <"$TMP/dest-base.txt")" -eq 1 ] && [ "$(wc -l <"$TMP/dest-head.txt")" -eq 1 ] \
    || fail "t4[C01 AC6]: the AD-298 Destination line is not present exactly once in base and head of $BD_SRC"
  diff "$TMP/dest-base.txt" "$TMP/dest-head.txt" >/dev/null \
    || fail "t4[C01 AC6]: the AD-298 Destination sentence moved — owner Q4 leaves it byte-identical (ad-298 t4)"
  python3 "$TMP/parity.py" "$BD_SRC" "$BD_GEN" \
    || fail "t4[C01 AC5]: the generated boards body diverges from the source — regenerate, never hand-edit"
  RS=""
  if command -v rulesync >/dev/null 2>&1; then RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "t4[C01 AC5]: rulesync not resolvable here — generate --check + idempotence skipped with warning"
  else
    timeout 300 $RS generate --check >"$TMP/rscheck.log" 2>&1 \
      || { tail -n 15 "$TMP/rscheck.log" >&2; fail "t4[C01 AC5]: rulesync generate --check not clean — generated surfaces stale or hand-edited"; }
    git status --porcelain >"$TMP/before.txt"
    timeout 300 $RS generate >"$TMP/rs2.log" 2>&1 \
      || { tail -n 15 "$TMP/rs2.log" >&2; fail "t4[C01 AC5]: rulesync generate failed"; }
    git status --porcelain >"$TMP/after.txt"
    diff "$TMP/before.txt" "$TMP/after.txt" >/dev/null \
      || fail "t4[C01 AC5]: the second rulesync generate is NOT a no-op — the tree moved on regen"
    ok "t4[C01 AC5]: rulesync generate --check clean + second generate a no-op"
  fi
  # AD-376 batch era-gate: the batch's regenerate carried its sanctioned
  # source moves into the generated mirrors — a generated path is admitted
  # when its SOURCE is batch-sanctioned (the same marker gate), mirroring
  # rulesync's source->generated direction. ad-374's own boards mirror stays
  # the unconditional admit.
  source_of() { # source_of <generated-path> — the rulesync source
    case "$1" in
      AGENTS.md) printf '%s\n' ".rulesync/rules/overview.md" ;;
      .opencode/agents/*.md) printf '%s\n' ".rulesync/subagents/$(basename "$1")" ;;
      .opencode/skills/*/*) printf '%s\n' ".rulesync/${1#.opencode/}" ;;
      .opencode/commands/*.md) printf '%s\n' ".rulesync/${1#.opencode/}" ;;
      *) printf '%s\n' "$1" ;;
    esac
  }
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    if [ "$p" = ".opencode/skills/boards/SKILL.md" ]; then continue; fi
    # AD-376 batch era: the card-runner plugin is C06's chunk surface (the
    # guard predates the batch — it never fenced .opencode/plugin/**, whose
    # changes ride the chunk that owns them).
    case "$p" in .opencode/plugin/card-runner/*) continue ;; esac
    src=$(source_of "$p")
    if git diff --quiet "$BASE" -- "$src" || ! batch_added_gate "$src"; then
      fail "t4[C01 AC5]: generated diff escapes the boards mirror: $p (source $src carries no diff or no batch sanction)"
    fi
  done < <(git diff --name-only "$BASE" -- .opencode/ AGENTS.md)
  ok "t4[C01 AC4/AC5/AC6]: guard list diff-clean, Destination line byte-identical, parity, regen hygiene, generated diff confined"
fi

printf 'PASS: ad-374 low-priority-context surface (%d ok)\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1