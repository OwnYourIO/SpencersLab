#!/usr/bin/env bash
# ad-285 — the reconcile-agent stop-instruction surface suite
# (2026/2026-12-ad-285-chore-reconcile-stop-instructions, C01).
#
# Pins the self-interrupt quiet-exit posture that C01 adds to
# .rulesync/subagents/agent-card-reconcile.md (body only) and the guards its
# landing must not move. Check ids:
#
#   S1 [C01 AC1] the posture bullet: the interrupt command, the ordering law
#      (literal last action), the omitted `resume`, the fire-and-forget
#      posture, the ignored-event rationale and the unchanged crash-alert
#      limit all read as ONE passage of the "The reconciler (scheduled loop)"
#      section — section-scoped, because the frontmatter grant row and the
#      spawn-roster prose also name the interrupt command shape and must not
#      satisfy the pin. DESIGNED RED at this tip: the bullet does not exist
#      yet (verified 2026-12-16 — the section carries none of the needles).
#   S2 [C01 AC2] the forbidden literal: `pipelineNoop` stays absent from the
#      source AND the generated twin (the N3 strays-scan law — the wording
#      cites "the boards skill's No-op marker subsection" instead). HOLD green
#      at baseline.
#   S3 [C01 AC3, text leg] the generated twin mirrors the source body
#      byte-for-byte — the rulesync `generate --check` + idempotence legs are
#      plan Commands review runs; this arm is the deterministic text mirror
#      that reddens when a hand-edit drifts the twin from the source.
#   S4 [C01 AC5] frontmatter untouched: the source's frontmatter block is
#      byte-identical to the branch base (a body-only edit; the interrupt
#      grant already exists at base, so no permission row may move).
#   S5 [C01 AC5, scope leg] nothing outside Files in scope differs from the
#      branch base: the two agent surfaces, tests/ and this ticket's plan
#      folder are the only permitted delta.
#
# The twin is checked by S3's mirror arm rather than re-pinned here: once the
# mirror holds, the source's body tokens ARE the twin's.
#
# Report-only tail (full run): the two marker-census suites the plan's Commands
# caveat names. Measured at the baseline tip 2026-12-16: tests/noop-marker N3
# RED (card-runner readers outside the allow, F2) and tests/cf140-retire j9
# GREEN (the plan's "both red" claim overstates j9 — measured). This suite
# re-runs both to confirm the delta is unchanged and NEVER gates on either.
#
# Offline-deterministic text pins; no server, no board call.
#
# Usage:
#   bash tests/reconcile-stop/surface.sh           # S1..S5 + report tail
#   bash tests/reconcile-stop/surface.sh s1 s3     # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

AG_SRC=".rulesync/subagents/agent-card-reconcile.md"
AG_GEN=".opencode/agents/agent-card-reconcile.md"
SECTION="The reconciler (scheduled loop)"
TICKET=".agents/plans/2026/2026-12-ad-285-chore-reconcile-stop-instructions"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/reconcile-stop-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["s$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^s[1-5]$ ]] || fail "unknown check id '$a' (expected S1..S5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Section-scoped needle window (noop-marker sectwin convention): the needles
# must read as ONE passage of the named heading's section, so a token smuggled
# into the frontmatter grant rows or the spawn-roster prose cannot satisfy the
# pin. --ci folds case so prose pins survive dev's register.
cat >"$TMP/sectwin.py" <<'PY'
import re, sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci:
    argv = argv[1:]
path, span, title = argv[0], int(argv[1]), argv[2]
needles = [n.lower() for n in argv[3:]] if ci else argv[3:]
text = open(path).read()
m = re.search(r'(?ms)^#+[^\n]*' + re.escape(title) + r'[^\n]*\n(.*?)(?=^#+[^\n]*$|\Z)', text)
if not m:
    print(f'section "{title}" not found'); sys.exit(1)
body = m.group(1).lower() if ci else m.group(1)
pts = []
for n in needles:
    i = body.find(n)
    if i < 0:
        print(f'needle "{n}" not in section "{title}"'); sys.exit(1)
    pts.append(i)
if max(pts) - min(pts) > span:
    print(f'section "{title}" needles span {max(pts) - min(pts)} > {span} — scattered'); sys.exit(1)
PY

# --- S1: the posture bullet (C01 AC1) — control first, then the live arm ----
if want s1; then
  [ -f "$AG_SRC" ] || fail "S1[C01 AC1]: $AG_SRC missing (harness fault)"
  # Control FIRST: a copy with the interrupt command leg stripped must be
  # rejected by the SAME checker, for the NAMED needle — a green live arm
  # cannot tell a working pin from a vacuous one.
  grep -v '/interrupt' "$AG_SRC" >"$TMP/s1-nointerrupt.md"
  grep -q '/interrupt' "$AG_SRC" \
    || fail "S1 control: the live source carries no '/interrupt' line — the strip fixture never fired (harness fault)"
  out=$(python3 "$TMP/sectwin.py" "$TMP/s1-nointerrupt.md" 1600 "$SECTION" \
          'opencode api post /api/session' '/interrupt' 'session.execution.interrupted' 2>&1) \
    && fail "S1[C01 AC1] NEGATIVE CONTROL FAILED — the interrupt-leg-stripped copy passed the pin (the arm is vacuous)"
  # The stripped line carried both the command shape and the interrupt tail,
  # so the checker names whichever needle it hits first — any of the three is
  # the right reason; a reason naming none is not.
  case "$out" in
    *'/interrupt'*|*'opencode api post /api/session'*|*'session.execution.interrupted'*) ;;
    *) fail "S1 control: the stripped copy reddened for the wrong reason ($out)" ;;
  esac
  # Positive control: a fabricated copy carrying every needle in one passage
  # must PASS the same checkers — the red above is a designed red the pin can
  # turn green, not a broken pin.
  awk -v bullet='- After a WORKING tick'"'"'s board writes, spawns, comments, dispatcher-marker leg and tick report are ALL complete, end the tick by interrupting your own execution: `opencode api post /api/session/<own-session-id>/interrupt` — bare path, never quoted, `resume` omitted. This is the LITERAL LAST action of the tick — never mid-work. Fire-and-forget: the call may return nothing and no assistant text follows it. Why it is quiet: the terminal event `session.execution.interrupted` is on the question-notify push predicate'"'"'s ignored list. Honest limit: a tick that crashes or wedges before reaching the interrupt still pushes — the quiet exit widens nothing. The record then reads `outcome: "interrupted"` (terminal); safe because this session never registers a registry row.' '$0 ~ /^## The reconciler/ {print; print bullet; next} {print}' "$AG_SRC" >"$TMP/s1-fabricated.md"
  python3 "$TMP/sectwin.py" "$TMP/s1-fabricated.md" 1600 "$SECTION" \
    'opencode api post /api/session' '/interrupt' 'session.execution.interrupted' \
    || fail "S1 control: the fabricated all-needles copy FAILED the exact pin — C01 cannot land green against this pin"
  for ci_args in "1600:last action:interrupt" "1600:fire-and-forget::" "900:resume:omit:" "900:crash:push:" "900:outcome:interrupted:"; do
    IFS=: read -r span n1 n2 _ <<<"$ci_args"
    if [ -n "$n2" ]; then
      python3 "$TMP/sectwin.py" --ci "$TMP/s1-fabricated.md" "$span" "$SECTION" "$n1" "$n2" \
        || fail "S1 control: the fabricated copy FAILED the ci pair '$n1'+'$n2' — C01 cannot land green against this pin"
    else
      python3 "$TMP/sectwin.py" --ci "$TMP/s1-fabricated.md" "$span" "$SECTION" "$n1" \
        || fail "S1 control: the fabricated copy FAILED the ci needle '$n1' — C01 cannot land green against this pin"
    fi
  done
  ok "S1[C01 AC1 control]: the fabricated all-needles copy passes every checker — the pin is a genuine red/green pair"
  # Code literals, exact case: the command shape, the interrupt tail and the
  # ignored event key are code, not prose (the chunk names the command form
  # `opencode api post /api/session/<own-session-id>/interrupt`).
  python3 "$TMP/sectwin.py" "$AG_SRC" 1600 "$SECTION" \
    'opencode api post /api/session' '/interrupt' 'session.execution.interrupted' \
    || fail "S1[C01 AC1]: $AG_SRC's reconciler section does not carry the self-interrupt command + the ignored-event rationale (red before C01 dev — the posture bullet does not exist yet)"
  # Prose constraints, case-insensitive, each in one passage of the section:
  # the ordering law, the fire-and-forget posture, the omitted resume, the
  # unchanged crash-alert limit, and the terminal-record posture note.
  python3 "$TMP/sectwin.py" --ci "$AG_SRC" 1600 "$SECTION" 'last action' 'interrupt' \
    || fail "S1[C01 AC1]: the section does not state the ordering law (interrupt is the LITERAL LAST action — an early interrupt silently truncates working work with no alert)"
  python3 "$TMP/sectwin.py" --ci "$AG_SRC" 1600 "$SECTION" 'fire-and-forget' \
    || fail "S1[C01 AC1]: the section does not state the fire-and-forget posture (the interrupt kills the execution running the call — nothing after it may matter)"
  python3 "$TMP/sectwin.py" --ci "$AG_SRC" 900 "$SECTION" 'resume' 'omit' \
    || fail "S1[C01 AC1]: the section does not pair `resume` with omission (Q4/OQ-2: never resume:true, if in doubt omit)"
  python3 "$TMP/sectwin.py" --ci "$AG_SRC" 900 "$SECTION" 'crash' 'push' \
    || fail "S1[C01 AC1]: the section does not carry the honest limit (a tick that crashes or wedges before the interrupt still pushes — the quiet exit widens nothing)"
  python3 "$TMP/sectwin.py" --ci "$AG_SRC" 900 "$SECTION" 'outcome' 'interrupted' \
    || fail "S1[C01 AC1]: the section does not state the terminal-record posture (the record then reads outcome interrupted — safe only because the session never registers a registry row)"
  ok "S1[C01 AC1]: the reconciler section carries the self-interrupt quiet exit — command shape, ordering law, omitted resume, fire-and-forget, ignored-event rationale, honest limit and record posture in one passage; the stripped fixture reddens"
fi

# --- S2: the forbidden literal stays out of both surfaces (C01 AC2) ---------
# The marker key's normative homes are the boards pair + the reader; a copy
# here trips the N3 strays scan and the j9 home census (N3 is itself a known
# pre-existing red — report-only, F2 — so this arm pins the two surfaces this
# ticket touches directly).
if want s2; then
  # Control FIRST: the same grep must flag a copy carrying the literal.
  printf 'The quiet exit writes the pipelineNoop marker.\n' >"$TMP/s2-stray.md"
  grep -q 'pipelineNoop' "$TMP/s2-stray.md" \
    || fail "S2 control: the stray fixture was not flagged — the guard is vacuous"
  hits=$(grep -n 'pipelineNoop' "$AG_SRC" "$AG_GEN" || true)
  [ -z "$hits" ] || { printf '%s\n' "$hits" >&2; fail "S2[C01 AC2]: the pipelineNoop literal appears in the agent source or its twin — cite \"the boards skill's No-op marker subsection\" instead (N3 strays-scan law)"; }
  ok "S2[C01 AC2]: pipelineNoop absent from source + twin; the stray fixture flags"
fi

# --- S3: the generated twin mirrors the source body (C01 AC3, text leg) -----
# rulesync regenerates the twin from the source body verbatim (frontmatter
# comments are the generator's to strip); a hand-edit of either side breaks
# this mirror before rulesync --check ever runs.
if want s3; then
  body_of() { awk '/^---$/{c++; next} c==2{print}' "$1"; }
  body_of "$AG_SRC" >"$TMP/s3-src-body.md"
  body_of "$AG_GEN" >"$TMP/s3-gen-body.md"
  # Control FIRST: a twin copy with an appended line must break the mirror.
  cp "$AG_GEN" "$TMP/s3-drift.md"
  printf '\nhand-edited drift line\n' >>"$TMP/s3-drift.md"
  body_of "$TMP/s3-drift.md" >"$TMP/s3-drift-body.md"
  cmp -s "$TMP/s3-src-body.md" "$TMP/s3-drift-body.md" \
    && fail "S3 control: the drifted twin copy still matched the source body — the mirror pin is vacuous"
  cmp -s "$TMP/s3-src-body.md" "$TMP/s3-gen-body.md" \
    || fail "S3[C01 AC3]: the generated twin's body drifted from the source — regenerate with rulesync, never hand-edit (the twin is the runtime surface)"
  ok "S3[C01 AC3]: twin body mirrors the source byte-for-byte; the drifted copy reddens"
fi

# --- S4: frontmatter untouched — body-only edit (C01 AC5) -------------------
# The interrupt grant already exists at the branch base, so a permission row
# moving here is scope drift, not part of the deliverable. Compared against
# the merge-base with main, so committed and uncommitted edits both count.
if want s4; then
  base=$(git merge-base HEAD main)
  git show "$base:$AG_SRC" >"$TMP/s4-base.md"
  fm_of() { awk '{print} /^---$/{c++; if (c==2) exit}' "$1"; }
  # Control FIRST: a planted frontmatter change must break the comparison.
  sed "s/color: '#14b8a6'/color: '#000000'/" "$AG_SRC" >"$TMP/s4-drift.md"
  cmp -s "$AG_SRC" "$TMP/s4-drift.md" \
    && fail "S4 control: the planted frontmatter edit left the file byte-identical — the mutant never fired (harness fault)"
  cmp -s <(fm_of "$AG_SRC") <(fm_of "$TMP/s4-drift.md") \
    && fail "S4 control: the planted frontmatter edit did not change the extracted block — the pin is vacuous"
  cmp -s <(fm_of "$TMP/s4-base.md") <(fm_of "$AG_SRC") \
    || fail "S4[C01 AC5]: the source frontmatter differs from the branch base — the edit is body-only; no permission row may move (the interrupt grant already exists at base)"
  ok "S4[C01 AC5]: frontmatter byte-identical to base; the planted-row fixture reddens"
fi

# --- S5: scope — nothing outside Files in scope differs from base -----------
if want s5; then
  base=$(git merge-base HEAD main)
  changed=$(git diff --name-only "$base" || true)
  outside=$(printf '%s\n' "$changed" | grep -v -e "^$AG_SRC\$" -e "^$AG_GEN\$" -e '^tests/' -e "^$TICKET/" | grep -v '^$' || true)
  [ -z "$outside" ] || { printf '%s\n' "$outside" >&2; fail "S5[C01 AC5]: files outside Files in scope differ from base (the two agent surfaces, tests/ and the ticket folder are the permitted delta — loop file, boards skill, plugin stay untouched)"; }
  ok "S5[C01 AC5]: the delta vs base stays inside Files in scope"
fi

# --- report-only tail (full run): the marker-census drift check, F2 ----------
# N3 is red at the baseline tip for a reason outside this ticket (card-runner
# readers); j9 measured green there. Re-run to confirm the delta is unchanged
# either way; the verdict here NEVER gates the suite.
if [ "$#" -eq 0 ]; then
  for r in "tests/noop-marker/surface.sh N3" "tests/cf140-retire/surface.sh j9"; do
    if bash $r >/dev/null 2>&1; then verdict=green; else verdict=red; fi
    printf 'report-only: bash %s => %s (baseline-tip census drift, FRICTION F2 — delta check only)\n' "$r" "$verdict"
  done
fi

printf 'reconcile-stop surface: %d checks passed\n' "$checks"
[ "$FAILED" -eq 0 ] || exit 1