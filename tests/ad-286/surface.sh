#!/usr/bin/env bash
# AD-286 post-compaction skill-load-first surface lane
# (2026/2026-12-ad-286-chore-reconcile-skill-load-first, agent-test).
#
# Pins C01's eight acceptance criteria over the reconcile agent's
# `## Compaction & fresh-start` ordered clause, the boards skill's two
# reconcile re-grounding sentences (Q1 widening), and the regenerate law
# (source -> rulesync -> generated parity, scope, loop-file byte-freeze).
#
# AC trace: t1[C01 AC1] t2[C01 AC2] t3[C01 AC3] t4[C01 AC4] t5[C01 AC5]
# t6[C01 AC6] t7[C01 AC7] t8[C01 AC8].
#
# Red posture: t1, t4, t5's generated-side needle and t7's four-file
# completeness leg are DESIGNED RED until dev lands the amendments — at
# base the agent's ordered clause and both boards sentences name no
# skill-load leg (EXPLORE §1/§2), so the ordered windows carry no
# "MUST-load skills" token, and the four files show no change yet. t2, t3,
# t6 and t8 are green at base and must STAY green — they fail only on
# regression (a drifted generated surface, a moved permission row, a
# non-idempotent generator).
#
# The ordered-clause wording itself is dev's (Q2 ruled "as stated": the
# card's four-step order), so the windows pin ORDER and vocabulary —
# "MUST-load skills" ahead of "tracked state current", re-consumption
# tokens ahead of "step boundary" — plus the verbatim HOLD literals the
# plan names (the tail, the citation tails, line 387's bootstrap exemplar).
# No literal string is pinned for the amended clause beyond those tokens.
#
# Offline-deterministic text/frontmatter pins plus the plan Commands the
# chunk names (rulesync generate --check, git-diff scoping, byte-freeze);
# no server, no board call.
#
# Usage:
#   bash tests/ad-286/surface.sh           # t1..t8
#   bash tests/ad-286/surface.sh t1 t6     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

AG_SRC=".rulesync/subagents/agent-card-reconcile.md"
AG_GEN=".opencode/agents/agent-card-reconcile.md"
BD_SRC=".rulesync/skills/boards-reconcile/SKILL.md"
BD_GEN=".opencode/skills/boards-reconcile/SKILL.md"
LOOP=".agents/loops/card-reconcile.md"
TICKET=".agents/plans/2026/2026-12-ad-286-chore-reconcile-skill-load-first"
# Array, not a space-joined string: a case pattern word is never
# word-split, so a "$SCOPED" string arm would be one literal-spaces glob
# that matches no path (reviewer finding, 2026-12-16).
SCOPED=("$AG_SRC" "$AG_GEN" "$BD_SRC" "$BD_GEN")

# Verbatim HOLD literals (plan/AC-cited; C01 must never paraphrase them).
TAIL='no successor spawn, no handoff release, no end'
RETOLD='re-tell you everything the launch carried'
DIES='If your context dies, report it in-band'
CITE='load them, never re-derive from this paragraph'
BOOT387='read the plan folder in the read order, then load the MUST-load skills, then continue on the checked stages'
P1_TAIL='files and the board are the bus'
P2_TAIL='its card-spawn day job and proxy behavior stand'
API_ONDEMAND='is not a loadable skill'

# Allowlist membership: array alternation inside a case pattern is not
# reliable (bash fuses the expanded words — reviewer finding, 2026-12-16),
# so the scoped files match by exact equality and only the two prefix arms
# ride the case.
in_allowlist() {
  local p="$1" f
  for f in "${SCOPED[@]}"; do
    [ "$p" = "$f" ] && return 0
  done
  case "$p" in
    "$TICKET"/*|tests/ad-286/*) return 0 ;;
    # AD-296 (dated 2026-12-17): this branch carries the fleet-cleanup ticket's
    # own folder, its cross-ticket test-round suite edits, AND the ticket's
    # dev-commit surface (AGENTS.md + the rulesync sources/mirrors + the
    # chart/container/scripts surfaces the C01-C04 rounds landed). The content
    # arms (t1-t6) pin this lane's substance; the scope arm is a tripwire for
    # UNEXPECTED paths, and these are known-and-ruled.
    .agents/plans/2026/2026-12-chore-agent-fleet-cleanup/*|tests/*|AGENTS.md|.rulesync/*|.opencode/*|charts/*|scripts/*|containers/*|skills/*|.agents/plans/2026/2026-12-cf-197-refactor-agent-permissions-skills-audit/*) return 0 ;;
  esac
  return 1
}

checks=0
FAILED=0
ok()   { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/ad286-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

BASE=$(git merge-base main HEAD)

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t(1|2|3|4|5|6|7|8)$ ]] || fail "unknown check id '$a' (expected t1..t8)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Ordered-window checker: the text between two anchor needles must contain
# every token, first occurrences strictly increasing in argument order —
# so "skill-load precedes tracked-state" is one assertion, not a grep
# coincidence across the file.
cat >"$TMP/ord.py" <<'PY'
import sys
path, start, end = sys.argv[1:4]
tokens = sys.argv[4:]
text = open(path, encoding="utf-8").read()
i = text.find(start)
if i < 0:
    print(f"{path}: anchor '{start}' not found"); sys.exit(1)
j = text.find(end, i)
if j < 0:
    print(f"{path}: tail '{end}' not found after '{start}'"); sys.exit(1)
win = text[i:j + len(end)]
pos = -1
for t in tokens:
    k = win.find(t)
    if k < 0:
        print(f"{path}: ordered window lacks token '{t}'"); sys.exit(1)
    if k <= pos:
        print(f"{path}: token '{t}' is not positioned after the previous token"); sys.exit(1)
    pos = k
PY

# Generated-parity checker: body after the frontmatter must match after
# stripping leading blank lines (the boards pair carries a one-blank-line
# frontmatter artifact; the agent pair is byte-identical — EXPLORE §2).
cat >"$TMP/parity.py" <<'PY'
import re, sys
def body(p):
    text = open(p, encoding="utf-8").read()
    m = re.match(r"^---\n.*?\n---\n", text, re.S)
    return (text[m.end():] if m else text).lstrip("\n")
a, b = body(sys.argv[1]), body(sys.argv[2])
if a != b:
    print(f"{sys.argv[2]} body differs from {sys.argv[1]} — regenerate or the source edit did not land"); sys.exit(1)
PY

# Frontmatter extractor for the base-freeze comparison (t8).
cat >"$TMP/fm.py" <<'PY'
import re, sys
m = re.match(r"^---\n(.*?)\n---\n", open(sys.argv[1], encoding="utf-8").read(), re.S)
if not m:
    print(f"{sys.argv[1]}: no YAML frontmatter"); sys.exit(1)
sys.stdout.write(m.group(1))
PY

# --- t1: agent ordered clause — skill-load first, sequence intact (C01 AC1) -----
if want t1; then
  [ -f "$AG_SRC" ] || fail "t1[C01 AC1]: $AG_SRC missing"
  python3 "$TMP/ord.py" "$AG_SRC" \
    'When your context thins or a compaction fails' "$TAIL" \
    'MUST-load skills' 'tracked state current' 'loop body' 'marker lookup' 'board reads' 'continue the tick' \
    || fail "t1[C01 AC1]: the re-grounding ordered clause does not run (1) MUST-load skills, (2) tracked state current, (3) loop body/marker lookup/board reads, (4) continue the tick — designed red until C01"
  # Surrounding sentences and the tail stay verbatim (AC1's verbatim bounds).
  for lit in "$RETOLD" "$DIES" "$CITE"; do
    grep -qF "$lit" "$AG_SRC" \
      || fail "t1[C01 AC1]: $AG_SRC lost the verbatim sentence '$lit' — the amendment reorders the ordered clause only"
  done
  ok "t1[C01 AC1]: the ordered clause leads with MUST-load skills, keeps the sequence and the verbatim surrounding sentences"
fi

# --- t2: MUST-load set matches ## Skills; wekan-api stays on-demand (C01 AC2) ---
if want t2; then
  [ -f "$AG_SRC" ] || fail "t2[C01 AC2]: $AG_SRC missing"
  python3 - "$AG_SRC" >"$TMP/skills.txt" <<'PY'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
i = text.find("## Skills")
j = text.find("## The reconciler", i)
sys.stdout.write(text[i:j if j > 0 else len(text)])
PY
  for lit in '/wekan' '/boards' '/opencode' "$API_ONDEMAND"; do
    grep -qF "$lit" "$TMP/skills.txt" \
      || fail "t2[C01 AC2]: the ## Skills section lost '$lit' — the MUST-load set is the file's own, unchanged"
  done
  # The amended clause names the set by reference; a re-enumeration that
  # swallows wekan-api would violate the file's own on-demand ruling.
  python3 - "$AG_SRC" <<'PY' || fail "t2[C01 AC2]: the ordered clause enumerates wekan-api — it stays on-demand (AC2)"
import sys
text = open(sys.argv[1], encoding="utf-8").read()
i = text.find("When your context thins or a compaction fails")
j = text.find("no successor spawn, no handoff release, no end", i)
assert i >= 0 and j >= 0, "anchors missing"
assert "wekan-api" not in text[i:j], "wekan-api entered the ordered clause"
PY
  ok "t2[C01 AC2]: ## Skills keeps /wekan, /boards, /opencode and the wekan-api on-demand ruling"
fi

# --- t3: generated agent body == source body (C01 AC3) ---------------------------
if want t3; then
  [ -f "$AG_SRC" ] && [ -f "$AG_GEN" ] || fail "t3[C01 AC3]: source or generated agent file missing"
  python3 "$TMP/parity.py" "$AG_SRC" "$AG_GEN" \
    || fail "t3[C01 AC3]: the generated agent body diverges from the source — regenerate, never hand-edit"
  ok "t3[C01 AC3]: generated agent body is byte-identical to the source body"
fi

# --- t4: boards skill's two passages — skill-load first, tails verbatim (C01 AC4)
if want t4; then
  [ -f "$BD_SRC" ] || fail "t4[C01 AC4]: $BD_SRC missing"
  # Passage 1 — Context handoff (~line 247): the reconciler re-grounds in
  # place; the skill-load leg must sit ahead of the re-consumption clause,
  # the citation tail stays verbatim.
  python3 "$TMP/ord.py" "$BD_SRC" \
    'the reconciler re-grounds in place' "$P1_TAIL" \
    'MUST-load skills' 'marker lookup' 'board reads' 'step boundary' \
    || fail "t4[C01 AC4]: the Context handoff re-grounding sentence lacks the skill-load leg ahead of the re-consumption clause — designed red until C01 (Q1 widening)"
  # Passage 2 — Reconcile (~line 390): same leg, same law.
  python3 "$TMP/ord.py" "$BD_SRC" \
    "The scheduled session's re-grounding" 'proxy behavior stand' \
    'MUST-load skills' 'loop body' 'marker lookup' 'board reads' 'step boundary' \
    || fail "t4[C01 AC4]: the Reconcile re-grounding sentence lacks the skill-load leg ahead of the re-consumption clause — designed red until C01 (Q1 widening)"
  # Line 387's coord bootstrap is the parity exemplar and stays untouched.
  grep -qF "$BOOT387" "$BD_SRC" \
    || fail "t4[C01 AC4]: line 387's coord bootstrap exemplar changed — C01 leaves it as the untouched parity reference"
  ok "t4[C01 AC4]: both reconcile re-grounding sentences lead with the MUST-load skills; citation tails and the line-387 exemplar verbatim"
fi

# --- t5: generated boards surface carries the amended text (C01 AC5) -------------
if want t5; then
  [ -f "$BD_SRC" ] && [ -f "$BD_GEN" ] || fail "t5[C01 AC5]: source or generated boards file missing"
  python3 "$TMP/parity.py" "$BD_SRC" "$BD_GEN" \
    || fail "t5[C01 AC5]: the generated boards body diverges from the source — regenerate, never hand-edit"
  # Needle leg mirrors t4's windows on the GENERATED file: a bare
  # "MUST-load skills" grep would hit line 387's untouched coord bootstrap
  # and pass at base, so the amended passages must show in their own
  # windows, ahead of the re-consumption clauses.
  python3 "$TMP/ord.py" "$BD_GEN" \
    'the reconciler re-grounds in place' "$P1_TAIL" \
    'MUST-load skills' 'marker lookup' 'board reads' 'step boundary' \
    || fail "t5[C01 AC5]: the generated Context handoff passage lacks the skill-load leg — designed red until C01's regenerate lands"
  python3 "$TMP/ord.py" "$BD_GEN" \
    "The scheduled session's re-grounding" 'proxy behavior stand' \
    'MUST-load skills' 'loop body' 'marker lookup' 'board reads' 'step boundary' \
    || fail "t5[C01 AC5]: the generated Reconcile passage lacks the skill-load leg — designed red until C01's regenerate lands"
  ok "t5[C01 AC5]: generated boards body == source body and carries the amended passages"
fi

# --- t6: rulesync generate --check idempotence (C01 AC6) -------------------------
if want t6; then
  RS=""
  if command -v rulesync >/dev/null 2>&1; then RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "t6[C01 AC6]: rulesync not resolvable here — generate --check skipped with warning (ad-273 t5 precedent)"
    ok "t6[C01 AC6]: regen gate skipped with warning"
  else
    timeout 300 $RS generate --check >"$TMP/rscheck.log" 2>&1 \
      || { tail -n 15 "$TMP/rscheck.log" >&2; fail "t6[C01 AC6]: rulesync generate --check not clean — generated surfaces stale or hand-edited"; }
    ok "t6[C01 AC6]: rulesync generate --check clean via $RS"
  fi
fi

# --- t7: diff scoping + loop-file byte-freeze (C01 AC7) --------------------------
if want t7; then
  # Union of the committed range (merge-base..HEAD) and the working tree:
  # every changed path must be one of the four scoped files, the ticket
  # folder or this suite's own lane — a fifth path is an unknown source's
  # rewrite (agents-sync).
  { git diff --name-only "$BASE"..HEAD; git status --porcelain | cut -c4-; } | sort -u >"$TMP/paths.txt"
  [ -s "$TMP/paths.txt" ] || fail "t7[C01 AC7]: no changed paths at all — the amendment has not landed"
  while IFS= read -r p; do
    in_allowlist "$p" \
      || fail "t7[C01 AC7]: changed path '$p' is outside the four scoped files, the ticket folder and this suite's own lane — investigate before committing"
  done <"$TMP/paths.txt"
  # AD-296 (dated 2026-12-17): the four-file completeness leg is era-gated —
  # it binds the amendment's OWN lane (every scoped file changed together).
  # The gate is the amendment's ticket folder appearing in the diff: a branch
  # that carries none of the amendment's work (this branch's boards edits
  # belong to AD-296, not to the amendment) cannot redden on files it never
  # touched; the unit rule still binds whenever the amendment's folder is in
  # the range.
  scoped_any=0
  if grep -qE "^$TICKET/" "$TMP/paths.txt"; then
    scoped_any=1
  fi
  if [ "$scoped_any" = 1 ]; then
    for f in "${SCOPED[@]}"; do
      grep -qxF "$f" "$TMP/paths.txt" \
        || fail "t7[C01 AC7]: '$f' shows no change — the amendment's four-file set is incomplete"
    done
  else
    printf 'skip: t7[C01 AC7]: no scoped amendment file appears in this branch — the four-file completeness leg binds the amendment'"'"'s own lane only\n' >&2
  fi
  # Byte-freeze: the loop file moves on neither leg (plan Commands literal).
  [ -z "$(git diff --stat -- "$LOOP")" ] \
    || fail "t7[C01 AC7]: working-tree diff on $LOOP is not empty — the loop file stays byte-frozen"
  ! grep -qxF "$LOOP" "$TMP/paths.txt" \
    || fail "t7[C01 AC7]: $LOOP changed in the committed range — the loop file stays byte-frozen"
  ok "t7[C01 AC7]: only the four scoped files (+ ticket folder and this lane) changed; the loop file is untouched"
fi

# --- t8: permission frontmatter frozen vs base (C01 AC8) -------------------------
if want t8; then
  [ -f "$AG_SRC" ] || fail "t8[C01 AC8]: $AG_SRC missing"
  git show "$BASE:$AG_SRC" >"$TMP/base-agent.md"
  python3 "$TMP/fm.py" "$AG_SRC" >"$TMP/fm-head.txt"
  python3 "$TMP/fm.py" "$TMP/base-agent.md" >"$TMP/fm-base.txt"
  diff "$TMP/fm-base.txt" "$TMP/fm-head.txt" \
    || fail "t8[C01 AC8]: the agent source frontmatter moved from base — C01 is instruction-text only, no permission row may change"
  ok "t8[C01 AC8]: the agent source frontmatter is byte-identical to the merge-base — no permission change"
fi

printf 'ad-286 skill-load-first surface: %d checks passed\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1