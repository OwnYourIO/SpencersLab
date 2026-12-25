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
# under S6 + lowprio= counter + the agents-role-dependency / AD-298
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
# pass — 'lowprio=' and 'agents-role-dependency' are absent from it —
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

BD_SRC=".rulesync/skills/boards-reconcile/SKILL.md"
BD_GEN=".opencode/skills/boards-reconcile/SKILL.md"
PARENT_SRC=".rulesync/skills/boards-pickup/SKILL.md"
PARENT_GEN=".opencode/skills/boards-pickup/SKILL.md"
PICK_SRC=".rulesync/skills/boards-pickup/SKILL.md"
PICK_GEN=".opencode/skills/boards-pickup/SKILL.md"
KICK_SRC=".rulesync/skills/boards-kickoff/SKILL.md"
KICK_GEN=".opencode/skills/boards-kickoff/SKILL.md"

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
# CITATION (agents-role-dependency + AD-298). 'lowprio=' is the fixed
# counter vocabulary, so its exactly-once count is the once-per-copy
# proxy for the passage.
if want t1; then
  check_both "t1[C01 AC1/AC6]" "reconcile loop" 2600 \
    'consideration' 'preload' 'existing gate|no new' 'S6' 'pickup' 'lowprio=' 'agents-role-dependency' 'AD-298' \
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
  for f in "$PARENT_SRC" "$PARENT_GEN"; do check_pair "$f" "t2[C01 AC2]" "Board facts" 2600 \
    'Low Priority' 'consider|pick' 'deprioritised' 'Reconcile' \
    || fail "t2[C01 AC2]: the Board facts Lists bullet does not state Low Priority cards are considered/pickable per the pass with the deprioritised identity kept — designed red until C01 dev"
  done
  for f in "$PARENT_SRC" "$PARENT_GEN"; do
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
  for f in "$PICK_SRC" "$PICK_GEN"; do
    n=$(count_fixed "$S7_PATTERN" "$f")
    [ "$n" -eq 1 ] || fail "t3[C01 AC3]: $f carries the S7 pattern $n times, want exactly once (cf194/c09's single-authority law — the pass must not quote S7)"
    cur=$(count_fixed "$WALK_LITERAL" "$f")
    base_n=$(git show "$BASE:.rulesync/skills/boards/SKILL.md" | grep -oF "$WALK_LITERAL" | wc -l)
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
  # AD-386 C04: the guard's board-coord source pair retired with the roster
  # collapse — the entries go with them (the survivors carry their own pins
  # in tests/agent-perms).
  for f in ".agents/loops/" \
           ".rulesync/skills/agents-role-dependency/"; do
    git diff --quiet "$BASE" -- "$f" \
      || fail "t4[C01 AC4]: $f changed vs base — it is on the chunk's guard-diffed out-of-scope list"
  done
  # AD-386 C04 era gate: the roster collapse rewrote the rules source's
  # coord-family prose AND swept the command operands — era-gated on the four
  # sources gone and the two survivors present; the moved content is pinned
  # by the agents-md c2/c13, rulesync-surface and agents-push-pr arms.
  # Outside the era the directories stay byte-frozen.
  c04_era=0
  if [ ! -f .rulesync/subagents/agent-coord-local.md ] \
     && [ ! -f .rulesync/subagents/agent-coord-pr.md ] \
     && [ ! -f .rulesync/subagents/agent-board-coord-local.md ] \
     && [ ! -f .rulesync/subagents/agent-board-coord-pr.md ] \
     && [ -f .rulesync/subagents/agent-board-coord.md ] \
     && [ -f .rulesync/subagents/agent-variant-coord.md ]; then c04_era=1; fi
  for f in ".rulesync/rules/" ".rulesync/commands/"; do
    if ! git diff --quiet "$BASE" -- "$f"; then
      [ "$c04_era" = 1 ] \
        || fail "t4[C01 AC4]: $f changed vs base outside the AD-386 C04 roster era — it stays byte-frozen"
      printf 'skip: %s\n' "t4[AD-386 C04]: $f moved with the roster collapse — the moved content rides the agents-md c2/c13 + rulesync-surface + agents-push-pr pins" >&2
    fi
  done
  # AD-386 C04 era gate: the reconciler's spawn-roster NAME rows moved in the
  # roster collapse — admitted ONLY as the exact name substitution
  # (agent-board-coord-pr -> agent-board-coord, agent-board-coord-local ->
  # agent-variant-coord); any other edit still reddens. The diff-marker strip
  # before pairing: the roster lines are markdown bullets, so their diff form
  # starts with --/++ and a positional [+-][+-] header filter would eat the
  # very lines this gate grades.
  if ! git diff --quiet "$BASE" -- ".rulesync/subagents/agent-card-reconcile.md"; then
    rec_norm=$( { git diff -U0 "$BASE" -- ".rulesync/subagents/agent-card-reconcile.md" || true; } | grep '^[+-]' \
      | grep -vE '^(--- |\+\+\+ )' | cut -c2- \
      | sed -e 's/agent-board-coord-pr/agent-board-coord/g' -e 's/agent-board-coord-local/agent-variant-coord/g' \
      | sort | uniq -c | awk '{ if ($1 % 2 != 0) print; }')
    [ -z "$rec_norm" ] \
      || fail "t4[C01 AC4; AD-386 C04]: agent-card-reconcile.md changed vs base beyond the roster name sweep — unexplained delta: $rec_norm"
  fi
  git show "$BASE:.rulesync/skills/boards/SKILL.md" | grep -F '**Destination**' >"$TMP/dest-base.txt"
  grep -F '**Destination**' "$KICK_SRC" >"$TMP/dest-head.txt"
  [ "$(wc -l <"$TMP/dest-base.txt")" -eq 1 ] && [ "$(wc -l <"$TMP/dest-head.txt")" -eq 1 ] \
    || fail "t4[C01 AC6]: the AD-298 Destination line is not present exactly once in base and head of $BD_SRC"
  diff "$TMP/dest-base.txt" "$TMP/dest-head.txt" >/dev/null \
    || fail "t4[C01 AC6]: the AD-298 Destination sentence moved — owner Q4 leaves it byte-identical (ad-298 t4)"
  for pair in "$PARENT_SRC|$PARENT_GEN" "$PICK_SRC|$PICK_GEN" "$KICK_SRC|$KICK_GEN" ".rulesync/skills/boards-lifecycle/SKILL.md|.opencode/skills/boards-lifecycle/SKILL.md" "$BD_SRC|$BD_GEN" ".rulesync/skills/boards-intake/SKILL.md|.opencode/skills/boards-intake/SKILL.md"; do
    python3 "$TMP/parity.py" "${pair%%|*}" "${pair##*|}" \
      || fail "t4[C01 AC5]: the generated boards body diverges from the source — regenerate, never hand-edit"
  done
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
  # AD-386 C04 era gate: the roster collapse regenerated the whole coord
  # surface — during the era the generated diff is confined to the collapse's
  # own surfaces (exact enumeration, never a blanket allow); outside it the
  # strict boards-mirror confinement stands.
  C04_GEN_ALLOW=(
    .opencode/agents/agent-board-coord.md .opencode/agents/agent-variant-coord.md
    .opencode/agents/agent-board.md .opencode/agents/agent-card-reconcile.md
    .opencode/agents/agent-explore.md
    .opencode/agents/agent-coord-local.md .opencode/agents/agent-coord-pr.md
    .opencode/commands/pipeline.md .opencode/commands/pipeline-pr.md
    .opencode/commands/pipeline-resume.md .opencode/commands/pipeline-resume-pr.md
    .opencode/commands/pipeline-boards.md .opencode/commands/pipeline-boards-pr.md
    .opencode/commands/pipeline-boards-hourly.md
    .opencode/plugin/card-runner/core.ts .opencode/plugin/card-runner/compaction.ts
    .opencode/skills/agents-sync/references/permissions.md
    .opencode/skills/agents-sync/references/pipeline-overview.md
    .opencode/skills/agents-sync/references/syncing-to-other-repos.md
    .opencode/skills/boards/SKILL.md .opencode/skills/boards-pickup/SKILL.md .opencode/skills/boards-kickoff/SKILL.md .opencode/skills/boards-lifecycle/SKILL.md .opencode/skills/boards-reconcile/SKILL.md .opencode/skills/boards-intake/SKILL.md .opencode/skills/boards/references/site-facts.schema.md .opencode/skills/agents-role-dependency/SKILL.md .opencode/agents/agent-board.md .opencode/agents/agent-card-reconcile.md .opencode/agents/agent-dep-coord.md
    .opencode/skills/agents/SKILL.md
    .opencode/skills/agents-models/SKILL.md
    .opencode/skills/agents-push-pr/SKILL.md
    .opencode/skills/agents-role-coord/SKILL.md
    .opencode/skills/agents-role-plan/SKILL.md
    .opencode/skills/agents-role-research/SKILL.md
    AGENTS.md
  )
  c04_era_gen=0
  if [ ! -f .rulesync/subagents/agent-coord-local.md ] \
     && [ ! -f .rulesync/subagents/agent-coord-pr.md ] \
     && [ ! -f .rulesync/subagents/agent-board-coord-local.md ] \
     && [ ! -f .rulesync/subagents/agent-board-coord-pr.md ] \
     && [ -f .rulesync/subagents/agent-board-coord.md ] \
     && [ -f .rulesync/subagents/agent-variant-coord.md ]; then c04_era_gen=1; fi
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    if [ "$c04_era_gen" = 1 ]; then
      in_allow=0
      for w in "${C04_GEN_ALLOW[@]}"; do [ "$p" = "$w" ] && in_allow=1; done
      [ "$in_allow" = 1 ] \
        || fail "t4[C01 AC5; AD-386 C04]: generated diff escapes the roster-collapse surface: $p"
    else
      [ "$p" = ".opencode/skills/boards/SKILL.md" ] \
        || fail "t4[C01 AC5]: generated diff escapes the boards mirror: $p"
    fi
  done < <(git diff --name-only "$BASE" -- .opencode/ AGENTS.md)
  ok "t4[C01 AC4/AC5/AC6]: guard list diff-clean, Destination line byte-identical, parity, regen hygiene, generated diff confined"
fi

printf 'PASS: ad-374 low-priority-context surface (%d ok)\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1