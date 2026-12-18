#!/usr/bin/env bash
# AD-251 C04 — PR-checklist end state, deploy route-back, 15-min question timeout
# (2026/2026-12-feat-cf-251-feat-pr-support, C04).
#
# The contract-shape suite for the new end-of-run shape: remaining questions and
# friction ride the PR as check boxes; a checked `Deployment` means a PR whose
# builds AND tests are read back through the readonly-forgejo MCP; the deploy fixer
# routes back to the coordinator instead of guessing; and a question unanswered past
# the 15-minute window lands on the PR with its options and the run's
# self-selection, then CONTINUES. Owner ruling 2026-12-11 (OQ-3, RATIFIED) released
# create/update/comment to Deployment-checked `-pr` runs — merge and `main` stay
# human-owned unconditionally, and these arms pin that line, not the old one.
#
# AC trace:
#   X1[C04 AC1] pipeline-push-pr carries the new sections, the PR-body block names,
#              the Actions read names, and the widened CI-verification leg
#   X2[C04 AC1] the create call is quoted exactly once per file and nowhere else;
#              the released-three / never-merge policy sentence is one passage
#   X3[C04 AC2 AC3] role-coord routes items to the PR checklist under -pr ∧
#              Deployment; role-deploy carries the route-back NEEDS_INFO ask
#   X4[C04 AC4] boards: the legacy stop-cleanly literal survives byte-identical AND
#              the second -pr spelling exists once, byte-equal across its homes;
#              the Stage map Deployment row names the CI-verified + route-back
#              additions and the card-stays-Executing clause
#   X5[C04 AC5] generated mirrors equal their sources for every touched file and
#              rulesync generate --check is clean
#
# Red posture: X1-X4 are red until C04 lands (the new wording does not exist yet);
# the HOLD arms inside them (the legacy literal, the 90% hand-back, the merge
# posture) are green today and must STAY green — a rewrite that drops them is the
# regression they exist to catch. Sibling suites that pin the surrounding wording
# (tests/pipeline-push-pr/surface.sh P3/P7, tests/cf178-pr-lane/surface.sh P6,
# tests/cf96-deploy/surface.sh, tests/agent-dev-deploy/surface.sh) stay in force
# untouched: their needles bind text C04 must not move, so no re-pin was needed at
# authoring time — if one reddens later, it is a contract drift to route back to
# the coordinator, not a test to weaken.
#
# Offline-deterministic except X5's generator gate (skip-with-warning when rulesync
# is unresolvable — the P6/A6/c7 ladder).
#
# Usage:
#   bash tests/cf251-pr-endstate/surface.sh          # X1..X5
#   bash tests/cf251-pr-endstate/surface.sh X1 X4    # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

PPR_SRC=".rulesync/skills/pipeline-push-pr/SKILL.md"
PPR_GEN=".opencode/skills/pipeline-push-pr/SKILL.md"
RC_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
RC_GEN=".opencode/skills/pipeline-role-coord/SKILL.md"
RD_SRC=".rulesync/skills/pipeline-role-deploy/SKILL.md"
RD_GEN=".opencode/skills/pipeline-role-deploy/SKILL.md"
BOARD_SRC=".rulesync/skills/boards/SKILL.md"
BOARD_GEN=".opencode/skills/boards/SKILL.md"
DEP_SRC=".rulesync/subagents/agent-deploy.md"  # AD-296 C03: the single deploy carrier
DEP_GEN=".opencode/agents/agent-deploy.md"

DEPPR_GEN=".opencode/agents/agent-dev-deploy-pr.md"

# The sanctioned stop text, byte-for-byte (the boards breach step (3) and the
# board-coord "Sanctioned stop" section quote it; card-runner's reconcile leg sends
# it). C04 adds a SECOND spelling for the -pr-with-PR branch and must leave this one
# untouched — byte-equality against this stored literal is the test, not a paraphrase.
LEGACY_STOP='card-runner: question unanswered >15 min; recorded on the card and moved to Awaiting Answers; make plan-folder state current and stop cleanly; a user answer lands as a card change and wakes this session.'

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s (artifacts kept at %s)\n' "$1" "$TMP" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/cf251-pr-endstate.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7; do WANT["x$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^x[1-7]$ ]] || fail "unknown check id '$a' (expected X1..X7)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

printf '%s' "$LEGACY_STOP" >"$TMP/legacy-stop.txt"

# --- shared helpers --------------------------------------------------------------
cat >"$TMP/win.py" <<'PY'
# Co-location window (the sibling-suite convention): the needles must read as one
# passage — a contract sentence — not as scattered file-wide hits.
import sys

argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci:
    argv = argv[1:]
path, span = argv[0], int(argv[1])
needles = argv[2:]
text = open(path).read()
if ci:
    text = text.lower()
    needles = [n.lower() for n in needles]
pts = []
for n in needles:
    start, found = 0, 0
    while True:
        i = text.find(n, start)
        if i < 0:
            break
        pts.append((i, n))
        start = i + 1
        found += 1
    if not found:
        print('missing needle: %s' % n)
        sys.exit(1)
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
    print('no window of %d chars covers all needles (min span %s)' % (span, best))
    sys.exit(1)
PY

cat >"$TMP/heading.py" <<'PY'
# Heading presence, not a substring anywhere: the sections are the contract's
# structure, and a prose mention of the words must not satisfy the arm.
import re
import sys

path, patterns = sys.argv[1], sys.argv[2:]
text = open(path).read()
missing = [p for p in patterns
           if not re.search(r'(?m)^#{2,4}[ \t]*' + re.escape(p), text)]
if missing:
    print('missing section heading(s): %s' % ', '.join(missing))
    sys.exit(1)
PY

cat >"$TMP/pairsync.py" <<'PY'
# Source<->mirror honesty. Skill pairs: bodies equal, meaningful frontmatter
# parsed-equal. Agent pairs: rulesync re-serialises and re-nests (sources carry
# opencode.permissions, mirrors carry permissions), so the compare is parsed
# permissions + body. argv: kind src gen
import re
import sys
import yaml

kind, src, gen = sys.argv[1], sys.argv[2], sys.argv[3]


def parts(path):
    text = open(path).read()
    m = re.match(r'^---\n(.*?)\n---\n(.*)$', text, re.S)
    assert m, '%s: no parsable frontmatter' % path
    return yaml.safe_load(m.group(1)) or {}, m.group(2).strip('\n') + '\n'


f1, b1 = parts(src)
f2, b2 = parts(gen)
errs = []
if b1 != b2:
    errs.append('body drift between source and generated mirror')
if kind == 'skill':
    n = lambda f: {k: f.get(k) for k in ('name', 'description', 'metadata', 'disable-model-invocation')}
    if n(f1) != n(f2):
        errs.append('frontmatter drift between source and generated mirror')
else:
    p1 = (f1.get('opencode') or {}).get('permissions') or f1.get('permissions') or []
    p2 = (f2.get('opencode') or {}).get('permissions') or f2.get('permissions') or []
    if p1 != p2:
        errs.append('parsed permission-block drift (the runtime surface differs from the source)')
    if f1.get('name') != f2.get('name'):
        errs.append('name drift')
if errs:
    print('; '.join(errs))
    sys.exit(1)
PY

cat >"$TMP/rwin.py" <<'PY'
# Regex sibling of win.py: the NEW contract wording is dev's to phrase, so these
# arms accept a small set of synonyms and pin only that SOME route-back / checklist
# sentence exists as one passage. Today's text matches none of the alternatives, so
# the arm is red before C04 and green after — never vacuously green.
import re
import sys

argv = sys.argv[1:]
path, span = argv[0], int(argv[1])
patterns = argv[2:]
text = open(path).read().lower()
pts = []
for pi, p in enumerate(patterns):
    hits = [m.start() for m in re.finditer(p, text)]
    if not hits:
        print('no match for pattern: %s' % p)
        sys.exit(1)
    pts += [(h, pi) for h in hits]
pts.sort()
need = len(patterns)
cnt, have, best, left = {}, 0, None, 0
for right, (p, i) in enumerate(pts):
    cnt[i] = cnt.get(i, 0) + 1
    if cnt[i] == 1:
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
    print('no window of %d chars covers every pattern (min span %s)' % (span, best))
    sys.exit(1)
PY

# --- X1: the new push-pr sections (C04 AC1) -------------------------------------
if want x1; then
  for f in "$PPR_SRC" "$PPR_GEN"; do
    [ -f "$f" ] || fail "X1[C04 AC1]: $f missing"
    python3 "$TMP/heading.py" "$f" 'PR end state' 'Question timeout' \
      || fail "X1[C04 AC1]: $f lacks the new sections — C04 adds '## PR end state (Deployment-checked -pr runs)' and '## Question timeout (15 min → PR comment + self-select)'; red before C04"
    grep -qF '## Open questions' "$f" || fail "X1[C04 AC1]: $f never names the PR body's '## Open questions' checklist block (the body must END with the two blocks, one - [ ] line per item)"
    grep -qF '## Friction' "$f" || fail "X1[C04 AC1]: $f never names the PR body's '## Friction' checklist block"
    for tool in list_workflow_runs get_workflow_run get_action_job_logs; do
      grep -qF "$tool" "$f" || fail "X1[C04 AC1]: $f never names $tool — the widened Verify-after-push reads the CI tiers through these three (the six Actions tools are why prod-forge >=16 matters)"
    done
    python3 "$TMP/win.py" --ci "$f" 1200 'readonly-forgejo' 'list_workflow_runs' \
      || fail "X1[C04 AC1]: $f never ties the CI reads to the readonly-forgejo server — 'Deployment reached' means runs read back GREEN through that server, never a hand-off claim"
    python3 "$TMP/win.py" --ci "$f" 1400 'question' '15' 'self-select' \
      || fail "X1[C04 AC1]: $f does not state the ask → 15-minute → self-select shape (asking is NOT removed; the breach records question+options+choice on the PR and CONTINUES)"
  done
  ok "X1[C04 AC1]: pipeline-push-pr (source + mirror) carries both new sections, the two PR-body block names, the three Actions read names pinned to readonly-forgejo, and the 15-min self-select shape"
fi

# --- X2: one quoted create call, and the moved policy line (C04 AC1) ------------
if want x2; then
  for f in "$PPR_SRC" "$PPR_GEN"; do
    [ -f "$f" ] || fail "X2[C04 AC1]: $f missing"
    n=$(grep -Ec '^[[:space:]]*curl[^#]*-X POST' "$f" || true)
    [ "$n" = "1" ] || fail "X2[C04 AC1]: $f quotes $n curl POST create calls, expected exactly 1 — the Route 2 single-call shape is quoted ONCE and every other mention cites it (C04 AC1: 'the create call is quoted exactly once repo-wide')"
    python3 "$TMP/win.py" --ci "$f" 400 'merge' 'human-owned' \
      || fail "X2[C04 AC1]: $f no longer pins merge as human-owned — the OQ-3 release covers create/update/comment ONLY; landing stays the owner's call unconditionally"
    python3 "$TMP/win.py" --ci "$f" 1600 '2026-12-11' 'create' 'update' 'comment' \
      || fail "X2[C04 AC1]: $f's USER-OWNED section was not rewritten to record the owner ruling 2026-12-11 (OQ-3, RATIFIED) releasing create/update/comment to Deployment-checked -pr runs — the date plus the three verbs must read as one passage"
    grep -qiE 'capabilit(y|ies)|policy line, not a capability' "$f" \
      || fail "X2[C04 AC1]: $f lost the capability-vs-policy honesty sentence — the lane was always capable, the POLICY line moved, and the contract must keep saying so"
  done
  others=$(git ls-files -z | grep -zv -e '^\.agents/plans/' -e '^tests/' | xargs -0 grep -lF 'api/v1/repos/CuratedForest/SpencersLab/pulls' 2>/dev/null || true)
  bad_others=""
  for f in $others; do
    case "$f" in
      "$PPR_SRC"|"$PPR_GEN") ;;
      *) bad_others="$bad_others $f" ;;
    esac
  done
  [ -z "$bad_others" ] || { printf '%s\n' "$bad_others" >&2; fail "X2[C04 AC1]: the pulls create endpoint is quoted outside pipeline-push-pr above — one authority, cited everywhere else"; }
  ok "X2[C04 AC1]: exactly one quoted create call per surface and repo-wide, the dated release of create/update/comment, and merge still human-owned"
fi

# --- X3: role-coord routing + role-deploy route-back (C04 AC2 AC3) ---------------
if want x3; then
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "X3[C04 AC2]: $f missing"
    # cf-254 C03 re-pin (owner re-ruling D12, 2026-12-12): the routing QUALIFIER
    # moved from the checked `Deployment` to the PR being OPEN — every -pr run
    # reaches a PR at its end state, so the boxes exist on every -pr run. The
    # third group keys on the PR-open lane test now; the routing law itself and
    # the single-authority cite are UNCHANGED duties. DESIGNED RED until C03
    # moves the wording (today's text reads 'Deployment checked', group dead).
    python3 "$TMP/rwin.py" "$f" 1600 'pr checklist|check ?boxes|checklist block' 'friction' 'pr is open|its pr open|pr open' \
      || fail "X3[C04 AC2 + cf-254 C03 re-pin]: $f never routes the run's friction and leftover plan questions to the PR's checklist blocks under the -pr ∧ PR-open qualifier (any wording that names the checklist routing plus the PR-open lane test satisfies this) — red before C03 moves the qualifier"
    grep -qF 'pipeline-push-pr' "$f" \
      || fail "X3[C04 AC2]: $f stopped citing pipeline-push-pr for the PR mechanics — cite, never restate (the single-authority law)"
  done
  for f in "$RD_SRC" "$RD_GEN"; do
    [ -f "$f" ] || fail "X3[C04 AC3]: $f missing"
    python3 "$TMP/rwin.py" "$f" 1600 'route[- ]back|routes? back|back to the coordinator' 'needs_info' \
      || fail "X3[C04 AC3]: $f lacks the route-back leg — when the diagnostics cannot name a fix with two or three real options, the fixer returns NEEDS_INFO to the coordinator with an explicit research ask (any wording naming the return path and NEEDS_INFO satisfies it); red before C04"
    python3 "$TMP/rwin.py" "$f" 1600 'guess' 'research' \
      || fail "X3[C04 AC3]: $f never says the fixer must not GUESS and that research is the coordinator's route back — the pair that names the new posture"
    python3 "$TMP/win.py" --ci "$f" 1200 'readonly-forgejo' 'readonly' \
      || fail "X3[C04 AC3]: $f does not name the read-only surfaces the verification rides (the forge MCP CI reads + the readonly cluster tier)"
    python3 "$TMP/win.py" --ci "$f" 900 '90%' 'hand' \
      || fail "X3[C04 AC3]: the ~90%-context hand-back rule moved — C04 changes the loop's route-back leg only; the hand-back contract is unchanged"
  done
  ok "X3[C04 AC2 AC3]: role-coord routes questions+friction to the PR checklist on qualifying runs; role-deploy carries the NEEDS_INFO research ask and keeps the 90% hand-back"
fi

# --- X4: boards — one legacy literal, one new spelling, Deployment row ----------
if want x4; then
  for f in "$BOARD_SRC" "$BOARD_GEN"; do
    [ -f "$f" ] || fail "X4[C04 AC4]: $f missing"
    if ! grep -qF "$LEGACY_STOP" "$f"; then
      fail "X4[C04 AC4]: $f no longer carries the sanctioned stop-cleanly literal BYTE-IDENTICAL — the -local/no-PR breach spelling must survive the second spelling verbatim (stored literal at $TMP/legacy-stop.txt)"
    fi
  done
  # ADDENDUM-REPIN2 (cf-197, 2026-12-12; Q-A alias retirement, routed by the
  # addendum-review round 1 ledger): the alias source agent-board-coord.md was
  # deleted by C05, so the coord-side roster is the TWO surviving variants.
  # X4's PURPOSE is unchanged — the sanctioned stop-cleanly literal must stay
  # byte-identical in every coord-side home of the spelling (the boards pair
  # above plus these sources); losing the alias file is the ruling, losing the
  # literal anywhere would be the drift this leg exists for.
  for f in .rulesync/subagents/agent-board-coord-local.md .rulesync/subagents/agent-board-coord-pr.md; do
    grep -qF "$LEGACY_STOP" "$f" \
      || fail "X4[C04 AC4]: $f lost the byte-identical sanctioned stop text (the coord-side home of the same spelling; the second spelling is ADDITIVE)"
  done
  if ! python3 - "$TMP/legacy-stop.txt" "$BOARD_SRC" "$PPR_SRC" "$RC_SRC" >/dev/null <<'PY'
import re
import sys

legacy = open(sys.argv[1]).read().strip()
board, push, coord = sys.argv[2:5]
pat = re.compile(r'"([^"\n]{40,})"')


def spellings(path):
    return [s for s in pat.findall(open(path).read()) if 'question unanswered' in s]


board_s = set(spellings(board))
if legacy not in board_s:
    print('boards does not quote the legacy literal'); sys.exit(1)
new = [s for s in board_s if s != legacy]
if not new:
    print('boards carries no SECOND settle spelling (the -pr-with-PR branch is unwritten)'); sys.exit(1)


def names_pr(s):
    low = s.lower()
    tokens = re.split(r'[^a-z0-9]+', low)
    return 'pr' in tokens or 'pull' in low or '/pulls' in low


def moves_on(s):
    low = s.lower()
    return 'continue' in low or 'self-select' in low or 'self select' in low


pr_spellings = [s for s in new if names_pr(s) and moves_on(s)]
if not pr_spellings:
    print('the second spelling(s) %r do not name both the PR record and the continue/self-select instruction' % new); sys.exit(1)
if len(pr_spellings) != 1:
    print('more than one -pr settle spelling in boards: %r — one spelling per family' % pr_spellings); sys.exit(1)
second = pr_spellings[0]
if not [p for p in (push, coord) if second in open(p).read()]:
    print('the second spelling is not byte-equal in either of its homes (pipeline-push-pr / pipeline-role-coord): one spelling per family means byte-equal in both homes'); sys.exit(1)
PY
  then
    fail "X4[C04 AC4]: the second sanctioned settle spelling is missing or not byte-equal in its homes (reason above) — the -pr-with-PR branch must instruct: record on the PR with options+choice, mirror on the card, CONTINUE, and the card stays Executing; red before C04"
  fi
  ok "X4[C04 AC4]: the legacy stop-cleanly literal is byte-identical in every home, and exactly one -pr second spelling exists, byte-equal in its homes"

  for f in "$BOARD_SRC" "$BOARD_GEN"; do
    row=$(awk '/^\| `Deployment` \|/' "$f")
    [ -n "$row" ] || fail "X4[C04 AC4]: $f has no Deployment Stage-map row"
    printf '%s\n' "$row" >"$TMP/dep-row.txt"
    python3 "$TMP/win.py" --ci "$TMP/dep-row.txt" 2400 'verified' 'tests' \
      || fail "X4[C04 AC4]: the Deployment row never states the new meaning — a PR with builds AND tests VERIFIED (read through the forge MCP), not a push claim; red before C04"
    python3 "$TMP/win.py" --ci "$TMP/dep-row.txt" 2400 'route' 'research' \
      || fail "X4[C04 AC4]: the Deployment row does not carry the deploy-fixer route-back (unclear fix → back to the coordinator for research, never a guess)"
    # cf-254 C03 (owner re-ruling D12): the row stops OWNING push+PR (the PR
    # end state now lives on the whole `-pr` lane, cited) and states the
    # widened existence; the explicit-user-request parenthetical dies with the
    # lane-test move. VERIFIED depth + fixer legs above are the UNCHANGED
    # still-gated meanings. DESIGNED RED until C03 moves the row.
    grep -qF '(the explicit-user-request rule still governs)' "$TMP/dep-row.txt" \
      && fail "X4[cf-254 C03 AC1]: the Deployment row still carries the explicit-user-request framing — the -pr invocation is itself the standing request (pipeline-push-pr:20, unchanged by D12)"
    grep -qiF 'every `-pr` run' "$TMP/dep-row.txt" \
      || fail "X4[cf-254 C03 AC1]: the Deployment row never names that the PR now exists on every -pr run — designed red until C03"
  done
  python3 "$TMP/rwin.py" "$BOARD_SRC" 700 '-pr' 'executing' 'no awaiting answers|not moved to awaiting|does not move to awaiting|never awaiting|stays executing' \
    || fail "X4[C04 AC4]: the boards skill never states that on the -pr-with-PR breach branch the card STAYS Executing (no Awaiting Answers move — the run continues); red before C04"
  ok "X4[C04 AC4]: the Deployment row names the CI-verified + route-back additions and the card-stays-Executing clause is present"
fi

# --- X5: mirrors honest + regeneration clean (C04 AC5) ---------------------------
if want x5; then
  python3 "$TMP/pairsync.py" skill "$PPR_SRC" "$PPR_GEN" \
    || fail "X5[C04 AC5]: $PPR_SRC and $PPR_GEN disagree — a hand-edited mirror or an un-regenerated source (sources + generated land together)"
  python3 "$TMP/pairsync.py" skill "$RC_SRC" "$RC_GEN" \
    || fail "X5[C04 AC5]: $RC_SRC and $RC_GEN disagree"
  python3 "$TMP/pairsync.py" skill "$RD_SRC" "$RD_GEN" \
    || fail "X5[C04 AC5]: $RD_SRC and $RD_GEN disagree"
  python3 "$TMP/pairsync.py" skill "$BOARD_SRC" "$BOARD_GEN" \
    || fail "X5[C04 AC5]: $BOARD_SRC and $BOARD_GEN disagree"
  [ -f "$DEP_SRC" ] && [ -f "$DEP_GEN" ] \
    || fail "X5[AD-296 C03]: $DEP_SRC/$DEP_GEN missing — the single deploy carrier is C03's (designed red, not a harness fault)"
  python3 "$TMP/pairsync.py" agent "$DEP_SRC" "$DEP_GEN" \
    || fail "X5[C04 AC5 + AD-296 C03]: $DEP_SRC and $DEP_GEN disagree (parsed permissions + body)"
  ok "X5[C04 AC5]: every touched skill and agent mirror equals its source (bodies equal, permissions/frontmatter parsed-equal)"

  RS=""
  if command -v rulesync >/dev/null 2>&1; then
    RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then
    RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "X5: rulesync not resolvable here (PATH or npx cache) — the generate --check gate skipped with warning (P6/A6 precedent)"
  else
    timeout 240 $RS generate --check >"$TMP/check.log" 2>&1 \
      || { tail -n 15 "$TMP/check.log" >&2; fail "X5[C04 AC5]: rulesync generate --check is not clean — the committed generated surfaces are stale against the sources"; }
    ok "X5[C04 AC5]: rulesync generate --check is clean (via $RS)"
  fi
fi

# --- X6: cf-254 C03 — the 2026-12-12 re-ruling in pipeline-push-pr -----------------
# Owner batched round Q1 (D12) widens create/update/comment on the run's OWN
# ticket PR to EVERY `-pr` run; the PR end state section is retitled and gains
# the ordered END-OF-RUN SHAPE (step-8 APPROVED ⇒ push ⇒ create ⇒ [checked
# runs only: CI GREEN read-back] ⇒ report/hand-off). The unconditional holds
# stay: merge/main-advance human-owned, close + other-ticket PRs owner acts,
# `-local` runs nothing. Byte anchors the chunk's Tasks dictate; the create-
# call single-quote census stays X2's unchanged duty (re-run below as belt).
if want x6; then
  for f in "$PPR_SRC" "$PPR_GEN"; do
    [ -f "$f" ] || fail "X6[cf-254 C03]: $f missing"
    grep -qF 'PR end state (the `-pr` lane)' "$f" \
      || fail "X6[cf-254 C03 AC2]: the PR end state section is not retitled 'PR end state (the \`-pr\` lane)' — the section is the LANE's end state now, not the checked stage's (chunk C03 task 7); designed red until C03"
    python3 "$TMP/win.py" --ci "$f" 600 '2026-12-11' '2026-12-12' 'every `-pr` run' \
      || fail "X6[cf-254 C03 AC1]: the USER-OWNED record does not read as the TWO-date ruling passage (release 2026-12-11 + widening 2026-12-12, every -pr run) in one window — designed red until C03"
    grep -qF 'AD-254 Q1' "$f" \
      || fail "X6[cf-254 C03 AC1]: no home carries the ruling's source token 'AD-254 Q1' — dated rulings name their origin (the file's two-date supersession style)"
    # The superseded release-scope clauses must be DEAD, each alive today.
    grep -qF 'run without the checked stage keeps the pre-ruling posture' "$f" \
      && fail "X6[cf-254 C03 AC1]: the 2026-12-11 pre-ruling-posture sentence survives — the re-ruling removed that run shape"
    grep -qF 'without the checked `Deployment`, stays an owner act' "$f" \
      && fail "X6[cf-254 C03 AC1]: the 'any of the released verbs on a run without the checked Deployment' leg survives — deleted by the re-ruling (the sentence keeps its other legs)"
    grep -qF 'only a `Deployment`-checked `-pr` run may take it' "$f" \
      && fail "X6[cf-254 C03 AC1]: the Route-1 base paragraph still gates the create route on the checked stage — every -pr run may take it at its end state"
    # Question-timeout eligibility keys on the PR, not the stage.
    grep -qF 'without a checked `Deployment` take the original message' "$f" \
      && fail "X6[cf-254 C03 AC3]: the timeout tail still routes 'no checked Deployment' runs to the stop-cleanly spelling — the leg becomes 'no PR open'"
    grep -qF 'no PR open' "$f" \
      || fail "X6[cf-254 C03 AC3]: the timeout section never carries the 'no PR open' routing leg — designed red until C03 (BOTH message spellings stay byte-unchanged: X4 is that belt)"
    # The ordered end-of-run shape lives inside the retitled section: five
    # ordered markers, tolerant of wording between them, intolerant of a
    # missing or reordered leg.
    python3 - "$f" <<'PY' || fail "X6[cf-254 C03 AC2]: the five-step end-of-run shape is not ordered inside the PR end state section — designed red until C03"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"(?ms)^##[^\n]*PR end state[^\n]*\n(.*?)(?=^## |\Z)", text)
assert m, "no PR end state section"
sec = m.group(1).lower()
marks = ["approved", "push", "create", "green", "report"]
pos, cur = [], -1
for k in marks:
    i = sec.find(k, cur + 1)
    if i < 0:
        print(f"marker {k!r} missing-or-out-of-order after {marks[:marks.index(k)]}"); sys.exit(1)
    pos.append(i); cur = i
print("ok")
PY
    # Belt (X2's census, re-run here so C03's reword cannot ship a second
    # quoted create call even if only the cf254 suite is run).
    n=$(grep -Ec '^[[:space:]]*curl[^#]*-X POST' "$f" || true)
    [ "$n" = "1" ] || fail "X6[cf-254 C03 AC2]: $f quotes $n curl POST create calls, want exactly 1 (the single-quote law survives the retitle)"
  done
  ok "X6[cf-254 C03 AC1/AC2/AC3]: the re-ruling reads as the two-date passage with its source token, the section is the lane's with an ordered five-step shape, the superseded release clauses are dead, the timeout tail keys on 'no PR open', and the create call is still quoted exactly once — designed red until C03"
fi

# --- X7 [AD-296 C10 AC4, Q10]: the test session opens the PR; multi-PR is the ruled end ----
# The PR-creation arm accepts the test session as the creator of the run's
# FIRST PR and the coord as the updater at close-out; the FAIL case is a run
# that creates a second PR on a branch that already has an open one — the
# deciding read (list-by-head) is what forbids it, so the contract must carry
# it. Designed red until C10 dev lands.
if want x7; then
  python3 - "$PPR_SRC" "$RC_SRC" <<'PY' || fail "X7[AD-296 C10 AC4]: the PR-end-state contract does not name the test session as the run's first-PR creator with the coord as updater (regression: agent-test creates the FIRST PR after planning — Q10, owner 2026-12-17 — and the coord updates it at close-out; a run may end with several PRs on several branches, each read back by head)"
import re, sys
ppr, rc = open(sys.argv[1], encoding="utf8").read(), open(sys.argv[2], encoding="utf8").read()
both = (ppr + "\n" + rc).lower()
errs = []
if not re.search(r"(?i)(agent-test|test session)[^.]{0,160}(first pr|creates?[^.]{0,80}pr|opens?[^.]{0,80}pr|creator)", both) \
   and not re.search(r"(?i)(first pr|creator)[^.]{0,160}(agent-test|test session)", both):
    errs.append("the test session is not named as the first-PR creator")
if not re.search(r"(?i)(coord[^.]{0,160}(updat|close-out|closeout)|updat[^.]{0,120}coord)", both):
    errs.append("the coord is not named as the PR updater at close-out")
if not re.search(r"(?i)(list[^.]{0,80}head|existing pr[^.]{0,80}before|read[^.]{0,80}open pr[^.]{0,80}before)", both):
    errs.append("the deciding read is absent — without list-by-head before the POST, a second PR on an open branch is creatable (the ruled FAIL case)")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  ok "X7[AD-296 C10 AC4]: test session creates the first PR, coord updates at close-out, the list-by-head read forbids the second-PR-on-open-branch FAIL case (designed red until C10 dev)"
fi

printf 'PASS: cf-251 C04 PR-end-state contract checks (%d ok)\n' "$checks"
