#!/usr/bin/env bash
# validation-fix routing contract (2026/2026-10-cf-75-bug-wekan-mcp-skill,
# C02): a validation_at_fault verdict no longer costs a user question.
# Mechanical repairs route SILENTLY back to the test_session that authored
# the validation; the TEST session returns NEEDS_INFO when a fix would modify
# functionality; only then does coord escalate — and a moved plan gets
# needs-replan. Pins the new wording on the .rulesync/skills SOURCES and their
# regenerated .opencode/skills MIRRORS alike, plus the agents-sync references
# and AGENTS.md, and proves source and generated surfaces never diverge
# (divergence = a hand-edited mirror or a skipped regenerate; both fail here).
#
# Contract source: chunks/C02.md "## Tests" + plan Goal/OQ6 + DECISIONS
# (adjudicator wording). AC trace: t1[AC1] t2[AC2] t3[AC3] t4[AC4] t5[AC5]
# t6[AC6] t7[AC7].
#
# Red before C02: t1-t5 fail on the old "Always ask the user — no exceptions"
# wording still living in the sources; t6/t7 are green at the base and HOLD
# (regression + commit-shape guards). t7's child suites carry their own
# red posture; this file only requires them to pass.
#
# Legit user questions the rewrite must NOT touch (t2/t4 pin them as
# regressions): the retry cap question, the BLOCKED/NEEDS_INFO generic ask,
# the deviation/replan ask, kickoff and friction-round questions, the
# frozen 2026-10-21 drift-history line.
#
# Usage:
#   bash tests/pipeline-gates/validation-fix.sh            # t1..t7
#   bash tests/pipeline-gates/validation-fix.sh t1 t4      # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

COORD_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
COORD_GEN=".opencode/skills/pipeline-role-coord/SKILL.md"
GATES_SRC=".rulesync/skills/pipeline-gates/SKILL.md"
GATES_GEN=".opencode/skills/pipeline-gates/SKILL.md"
REVIEW_SRC=".rulesync/skills/pipeline-role-review/SKILL.md"
REVIEW_GEN=".opencode/skills/pipeline-role-review/SKILL.md"
AS_SRC=".rulesync/skills/agents-sync/references"
AS_GEN=".opencode/skills/agents-sync/references"
RULES_SRC=".rulesync/rules/overview.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/validation-fix-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^t([1-7])$ ]] || fail "unknown test id '$a' (expected t1..t7)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Passage extractors are anchored on the structures C02 promises to KEEP
# (the "d." step letter, the "- `validation_at_fault`" bullet head) so the
# rewrite can move any wording inside them while the fences stay findable.
cat >"$TMP/step2d.py" <<'PY'
# Extract coord role-contract step 2.d: the d. line naming validation_at_fault
# through the next top-level numbered step.
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r'(?ms)^[ \t]*d\.[^\n]*validation_at_fault[^\n]*\n(?:.*?\n)*?(?=^[ \t]*[0-9]+\. )', text)
if not m:
    m = re.search(r'(?ms)^[ \t]*d\.[^\n]*validation_at_fault[^\n]*\n.*', text)
if not m:
    print("no step 2.d (a d. line naming validation_at_fault) found"); sys.exit(2)
sys.stdout.write(m.group(0))
PY

cat >"$TMP/bullet.py" <<'PY'
# Extract the gates validation_at_fault bullet: its head line through the
# next "- " bullet or end of list.
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r'(?ms)^- [^\n]*validation_at_fault[^\n]*(?:\n(?!- |#)[^\n]*)*', text)
if not m:
    print("no validation_at_fault bullet found"); sys.exit(2)
sys.stdout.write(m.group(0))
PY

# --- t1: coord step 2.d — silent route + test-session adjudication (C02 AC1) ----
if want t1; then
  for f in "$COORD_SRC" "$COORD_GEN"; do
    [ -f "$f" ] || fail "t1: $f missing"
    python3 "$TMP/step2d.py" "$f" >"$TMP/step2d.txt" || fail "t1: $f has no step 2.d naming validation_at_fault"
    python3 - "$f" "$TMP/step2d.txt" <<'PY' || fail "t1: step 2.d violates the routing contract (reason above)"
import re, sys
passage = open(sys.argv[2]).read()
errs = []
if not re.search(r"silent", passage, re.I):
    errs.append("no silent-route token (silently/SILENTLY) — mechanical fixes must route without a question")
if "test_session" not in passage:
    errs.append("no test_session reference — the fix routes back to the authoring session")
if re.search(r"always ask the user", passage, re.I):
    errs.append("step 2.d still carries 'always ask the user'")
if re.search(r"no exceptions", passage, re.I):
    errs.append("step 2.d still carries 'no exceptions'")
if "NEEDS_INFO" not in passage:
    errs.append("no NEEDS_INFO escalation from the TEST session")
if not re.search(r"functionality", passage, re.I):
    errs.append("no functionality-change adjudication wording")
if "needs-replan" not in passage:
    errs.append("no needs-replan mark for the moved-plan case")
if errs:
    print(f"{sys.argv[1]}: " + "; ".join(errs)); sys.exit(1)
PY
  done
  # AD-296 C10: on a -pr run the test session's repair is itself a push — the
  # route-back carries the fact that the repair rides the run's PR (the same
  # PR the test session opened). The gates skill states it; designed red until
  # C10 dev lands.
  python3 - "$GATES_SRC" "$GATES_GEN" <<'PY' \
    || fail "t1[AD-296 C10]: the pipeline-gates validation_at_fault routing does not carry the -pr repair-push fact (regression: on a -pr run the test session's repair is itself a push and rides the run's PR — the route-back wording must say so)"
import re, sys
for path in sys.argv[1:]:
    text = open(path, encoding="utf8").read()
    m = re.search(r"(?is)validation.at.fault.*?(?=\n## |\Z)", text)
    sec = m.group(0) if m else text
    if not re.search(r"(?i)(repair|fix)[^.]{0,200}(push|pr\b)", sec) and not re.search(r"(?i)(push|pr\b)[^.]{0,200}(repair|fix)", sec):
        print(f"{path}: the -pr repair-push fact is absent from the validation_at_fault routing"); sys.exit(1)
PY
  ok "t1: coord step 2.d (source + mirror) — silent route to test_session, NEEDS_INFO functionality escalation, needs-replan, -pr repair rides the run's PR; no always-ask wording left"
fi

# --- t2: gates bullet — same semantics, legit questions untouched (C02 AC2) -----
if want t2; then
  for f in "$GATES_SRC" "$GATES_GEN"; do
    [ -f "$f" ] || fail "t2: $f missing"
    if grep -qi 'no exceptions' "$f"; then
      fail "t2: $f still carries 'no exceptions' (C02 AC2 retires it for validation_at_fault)"
    fi
    python3 "$TMP/bullet.py" "$f" >"$TMP/bullet.txt" || fail "t2: $f lost its validation_at_fault bullet entirely"
    python3 - "$f" "$TMP/bullet.txt" <<'PY' || fail "t2: the gates bullet violates the new rule wording (reason above)"
import re, sys
passage = open(sys.argv[2]).read()
errs = []
if "test_session" not in passage:
    errs.append("bullet lost the test_session routing target")
if not re.search(r"silent|automat|without a question", passage, re.I):
    errs.append("bullet carries no auto-route token (silently / automatically / without a question)")
if "NEEDS_INFO" not in passage:
    errs.append("bullet carries no NEEDS_INFO escalation from the test session")
if not re.search(r"functionality|changes? what the (plan|build)", passage, re.I):
    errs.append("bullet carries no functionality-escalation token")
if errs:
    print(f"{sys.argv[1]}: " + "; ".join(errs)); sys.exit(1)
PY
    grep -qi 'ask the user with options: more rounds' "$f" \
      || fail "t2: $f lost the retry-cap question (legit user question — must survive unchanged)"
    grep -qi 'ask the user if the question needs them' "$f" \
      || fail "t2: $f lost the BLOCKED-or-NEEDS_INFO generic ask (legit user question — must survive unchanged)"
  done
  ok "t2: gates bullet (source + mirror) routes silently with the functionality-escalation clause; retry-cap and generic BLOCKED/NEEDS_INFO asks intact"
fi

# --- t3: review posture — never edits, no user-confirmation clause (C02 AC3) ----
if want t3; then
  for f in "$REVIEW_SRC" "$REVIEW_GEN"; do
    [ -f "$f" ] || fail "t3: $f missing"
    grep -qF 'never edit' "$f" || fail "t3: $f lost the 'never edit' posture"
    grep -qF 'edit neither implementation code nor validation files' "$f" \
      || fail "t3: $f lost the hard-rule never-edit sentence (reviewer posture must be unchanged)"
    if grep -qF "with the user's confirmation" "$f"; then
      fail "t3: $f still requires the user's confirmation for routing a faulty validation (C02 AC3 drops it)"
    fi
  done
  ok "t3: review (source + mirror) keeps the never-edit posture and no longer conditions routing on user confirmation (C02 AC3)"
fi

# --- t4: old phrasing dead, remaining asks on the enumerated allow-list (AC4) ----
if want t4; then
  UNION=(AGENTS.md "$RULES_SRC" "$COORD_SRC" "$COORD_GEN" "$GATES_SRC" "$GATES_GEN" \
         "$REVIEW_SRC" "$REVIEW_GEN")
  for d in "$AS_SRC" "$AS_GEN"; do
    for f in "$d"/*.md; do UNION+=("$f"); done
  done
  printf '%s\n' "${UNION[@]}" >"$TMP/union.txt"
  python3 - "$TMP/union.txt" <<'PY' || fail "t4: the old contract wording or an unenumerated ask survives (reason above)"
import re, sys
files = [l for l in open(sys.argv[1]).read().splitlines() if l.strip()]
# Whitespace is collapsed before matching: AGENTS.md wraps sentences, and a
# line-boundary-blind grep would let "coord asks the user and\nroutes" live on
# as two innocent-looking lines.
OLD = [r"coord asks the user \(always", r"asks the user and\s+routes"]
ALLOW = [
    r"can ask the user questions",        # role capability, agents-sync overview
    r"targeted questions",               # intake kickoff (coord step 1)
    r"which one",                        # feature-folder picker (coord step 2)
    r"multi-select",                     # friction follow-up round
    r"more rounds",                      # retry cap (gates / plan-and-result)
    r"if the question needs them",       # generic BLOCKED/NEEDS_INFO (gates)
    r"needs-replan",                     # deviation-to-replan ask (gates)
    r"NEEDS_INFO",                       # new-contract escalation sentence
    r"functionality",                    # new-contract adjudication sentence
    r"2026-10-21",                       # permissions.md frozen drift-history
    r"kickoff", r"friction", r"escalat",  # context words for the legit asks
]
errs = []
for path in files:
    text = open(path).read()
    flat = re.sub(r"\s+", " ", text)
    for pat in OLD:
        if re.search(pat, flat, re.I):
            errs.append(f"{path}: old-contract phrasing /{pat}/ still present")
    for i, line in enumerate(text.splitlines(), 1):
        if not re.search(r"asks? the user", line, re.I):
            continue
        if any(re.search(a, line, re.I) for a in ALLOW):
            continue
        errs.append(f"{path}:{i}: unenumerated 'ask the user' hit: {line.strip()[:90]}")
if errs:
    print("\n".join(errs)); sys.exit(1)
PY
  ok "t4: zero old-phrasing hits across the union; every surviving 'ask the user' line matches the enumerated allow-list (C02 AC4)"
fi

# --- t5: permissions.md drift history frozen + CORRECTED annotation (C02 AC5) ---
if want t5; then
  for f in "$AS_SRC/permissions.md" "$AS_GEN/permissions.md"; do
    [ -f "$f" ] || fail "t5: $f missing"
    grep -qF '2026-10-21 (same day, user corrections)' "$f" \
      || fail "t5: $f lost the 2026-10-21 drift-history bullet (frozen history — C02 AC5)"
    grep -qF 'coord asks the user, the fix routes to the authoring session' "$f" \
      || fail "t5: the 2026-10-21 history bullet was REWRITTEN — history is kept verbatim; only a dated CORRECTED annotation may follow it"
    python3 - "$f" <<'PY' || fail "t5: no dated CORRECTED annotation after the history bullet (reason above)"
import re, sys
lines = open(sys.argv[1]).read().splitlines()
hist = [i for i, l in enumerate(lines) if "2026-10-21 (same day, user corrections)" in l]
if not hist:
    print("history bullet not found"); sys.exit(1)
corr = [i for i, l in enumerate(lines) if "CORRECTED" in l]
if not corr or max(corr) < min(hist):
    print(f"no CORRECTED annotation at-or-after the history bullet (hist {hist}, corrected {corr})"); sys.exit(1)
if not any(re.search(r"2026-\d\d-\d\d", lines[i]) for i in corr if i >= min(hist)):
    print("the CORRECTED annotation is not dated yyyy-mm-dd"); sys.exit(1)
PY
  done
  ok "t5: permissions.md (source + mirror) keeps the frozen 2026-10-21 bullet verbatim with a dated CORRECTED annotation after it (C02 AC5)"
fi

# --- t6: source/generated parity + regen + same-commit discipline (C02 AC6) -----
if want t6; then
  # rulesync copies references/*.md verbatim but rewrites SKILL.md frontmatter
  # (folds description, reorders keys) and re-serializes the body's edge
  # whitespace (the mirror drops the source's blank line after the closing
  # ---). Parity is therefore the stripped BODY: text after the frontmatter
  # block, edge whitespace normalized. A content delta with no regenerated
  # mirror is a hand-edited surface or a skipped regenerate — both fail here.
  for pair in "$COORD_SRC|$COORD_GEN" "$GATES_SRC|$GATES_GEN" "$REVIEW_SRC|$REVIEW_GEN"; do
    IFS='|' read -r s g <<<"$pair"
    [ -f "$s" ] && [ -f "$g" ] || fail "t6: pair file missing ($s / $g)"
    python3 - "$s" "$g" <<'PY' || fail "t6: source and generated mirror diverged ($s vs $g)"
import re, sys
def body(p):
    text = open(p).read()
    m = re.match(r"^---\n.*?\n---\n", text, re.S)
    return (text[m.end():] if m else text).strip() + "\n"
a, b = body(sys.argv[1]), body(sys.argv[2])
if a != b:
    import difflib
    d = list(difflib.unified_diff(a.splitlines(True), b.splitlines(True), sys.argv[1], sys.argv[2], lineterm=""))
    print("\n".join(d[:15])); sys.exit(1)
PY
  done
  for pair in "$AS_SRC/permissions.md|$AS_GEN/permissions.md" \
              "$AS_SRC/pipeline-overview.md|$AS_GEN/pipeline-overview.md" \
              "$AS_SRC/plan-and-result.md|$AS_GEN/plan-and-result.md"; do
    IFS='|' read -r s g <<<"$pair"
    cmp -s "$s" "$g" || fail "t6: $s and its generated mirror $g differ byte-for-byte (rulesync copies these verbatim — regenerate, never hand-edit)"
  done
  RS=""
  if command -v rulesync >/dev/null 2>&1; then RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "t6: rulesync not resolvable here — generate --check skipped with warning (c7/t14 ladder precedent)"
    ok "t6: mirror parity holds (regen gate skipped with warning)"
  else
    timeout 180 $RS generate --check >"$TMP/rscheck.log" 2>&1 \
      || { tail -n 15 "$TMP/rscheck.log" >&2; fail "t6: rulesync generate --check not clean — committed generated surfaces are stale"; }
    ok "t6: mirror parity + rulesync generate --check clean via $RS (C02 AC6)"
  fi
  # Same-commit discipline: any commit moving a C02 source must move its
  # generated surface in the same commit. Vacuously green pre-landing (the
  # range holds only plan commits); review re-runs it after dev commits.
  TB=$(git merge-base main HEAD 2>/dev/null || git rev-parse HEAD)
  # cf-197 window (dated provenance, C06 is the closing commit) -----------------
  # cf-197 runs a ONE-sanctioned-generate design: every dev wave edits
  # .rulesync/ sources and a single C06 commit regenerates .opencode/ +
  # AGENTS.md (chunks/C06.md; AC5 records that `generate --check` legitimately
  # dirties until then). Under that design the byte-hard same-commit law below is
  # structurally unsatisfiable for the ticket's own intermediate commits, so those
  # are admitted — bounded by the window and by a found cutoff:
  #   window  = 7bf25587548198d6ca5df0fc1f76b9b88b819ed8..HEAD (the ticket's
  #             landing parent, cf-197 STATE.json kickoff.base_sha);
  #   cutoff  = the first commit in the window that touches a REGENERATED
  #             surface (.opencode/skills/, .opencode/commands/ or AGENTS.md —
  #             the generate signature; the Q-A alias commit touches only
  #             .opencode/agents/ deletions and is NOT the signature).
  # Admitted: window commits strictly BEFORE the cutoff (or the whole window while
  # the cutoff does not exist yet). From the cutoff onward — and for every commit
  # outside the window, i.e. any other branch — the law stays byte-hard.
  CF197_BASE=7bf25587548198d6ca5df0fc1f76b9b88b819ed8
  REGEN_SIG='^\.opencode/(skills/|commands/)|^AGENTS\.md$'
  WINDOW=$(git rev-list --reverse "$CF197_BASE..HEAD" 2>/dev/null || true)
  CUTOFF=""
  for s in $WINDOW; do
    if git show --name-only --format= "$s" | grep -qE "$REGEN_SIG"; then CUTOFF=$s; break; fi
  done
  vfan_index() { local i=0 s; for s in $WINDOW; do [ "$s" = "$1" ] && { printf '%s' "$i"; return 0; }; i=$((i + 1)); done; return 1; }
  admitted=0
  checked=0
  while read -r sha; do
    [ -n "$sha" ] || continue
    touched=$(git show --name-only --format= "$sha")
    src_hits=$(printf '%s\n' "$touched" | grep -E '^(\.rulesync/skills/(pipeline-role-coord|pipeline-gates|pipeline-role-review)/|\.rulesync/skills/agents-sync/|\.rulesync/rules/)' || true)
    [ -n "$src_hits" ] || continue
    gen_hits=$(printf '%s\n' "$touched" | grep -E '^(\.opencode/skills/|AGENTS\.md)' || true)
    if [ -z "$gen_hits" ]; then
      wi=$(vfan_index "$sha" || true)
      ci=$([ -n "$CUTOFF" ] && { vfan_index "$CUTOFF" || true; } || true)
      if [ -n "$wi" ] && { [ -z "$ci" ] || [ "$wi" -lt "$ci" ]; }; then
        printf 'skip: %s\n' "t6[cf-197 window]: $(git log -1 --format='%h %s' "$sha") moves .rulesync/ sources with no generated surface — admitted as cf-197's one-sanctioned-generate design (window $CF197_BASE..HEAD, closing commit C06's rulesync generate; cutoff $( [ -n "$CUTOFF" ] && git log -1 --format=%h "$CUTOFF" || echo 'not landed yet'))" >&2
        admitted=$((admitted + 1))
      else
        echo "$sha moves C02 sources ($src_hits) but no generated surface" >&2
        fail "t6: source/generated split across commits — commit them together (outside the cf-197 window, or at/after its C06 regenerate cutoff, the same-commit law is byte-hard)"
      fi
    fi
    checked=$((checked + 1))
  done < <(git log --format=%H "$TB..HEAD" 2>/dev/null || true)
  ok "t6: commit-shape guard holds ($checked source commits in $TB..HEAD each carry their generated surfaces; $admitted cf-197-window commits admitted as the one-sanctioned-generate design, cutoff ${CUTOFF:-C06 not landed}; from the cutoff on the guard is byte-hard again)"
fi

# --- t7: existing suites stay green (C02 AC7) -----------------------------------
if want t7; then
  # CHILD_BASE pins the chain's range instead of unsetting CHUNK_BASE: three of
  # the five children (gate.sh, agents-md.sh, rulesync-surface.sh) now refuse a
  # base-less run — D76a, their HEAD default made the scope diff empty and the
  # verdict vacuous. The original duty stands: an ambient base from the caller's
  # shell must not re-base these children by accident (cf-75 final review), and
  # agent-perms and standalone-agents answer the same tallies at HEAD and here.
  # cf-254 ledger: between the cf-254 test tip and the C01 landing, A22 is the
  # DESIGNED RED (the scoped HANDOFF*.md edit allow) and this cascade reads red
  # with it — same attribution model as skill-surface t5's C11 note. C01 lands
  # first in the wave (id order), so every later battery that lists this suite
  # runs it green. POST-C01 (e09be8ea9): A22 is green; this leg's only remaining
  # red is the nested gate.sh t17 — the SHELL13-vs-cf-251-curl drift PRE-EXISTING
  # on main and tracked outside cf-254 (gate.sh's own era ledger), not a
  # cf-254 arm.
  T7_BASE=$(git merge-base main HEAD 2>/dev/null || git rev-parse HEAD)
  for s in tests/agent-perms/surface.sh tests/standalone-agents/surface.sh \
           tests/agent-board-coord/rulesync-surface.sh tests/agent-board-coord/agents-md.sh \
           tests/agent-board-coord/gate.sh; do
    log="$TMP/$(basename "$s").log"
    if env CHUNK_BASE="$T7_BASE" timeout 600 bash "$s" >"$log" 2>&1; then
      :
    else
      tail -n 20 "$log" >&2
      fail "t7: bash $s failed (log: $log) — C02 must keep every listed suite green"
    fi
  done
  ok "t7: agent-perms, standalone-agents, rulesync-surface, agents-md and gate suites all pass (C02 AC7)"
fi

printf 'PASS: pipeline-gates validation-fix checks (%d ok)\n' "$checks"
