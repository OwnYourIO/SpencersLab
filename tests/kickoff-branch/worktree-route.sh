#!/usr/bin/env bash
# AD-251 C01 — worktree-mint route contract
# (2026/2026-12-feat-cf-251-feat-pr-support, C01).
#
# Item 1 (owner ruling OQ-1, option (b)): the sanctioned worktree mint on this
# build is `git worktree add --detach <dir> HEAD` feeding the existing
# scripts/kickoff-mint-branch.sh, because the native tools.opencode.worktree_create
# verb is ABSENT from every catalog this build exposes (AD-194, re-measured in
# EXPLORE §1.1). The five per-tool `opencode_*` grant rows stay as documented INERT
# pre-grants — the same treatment the pipeline_* rows already get — and no git row
# moves, because the shipped floor already permits the fallback.
#
# AC trace:
#   w1[C01 AC1] pipeline-kickoff names the absence + carries the copy-runnable
#              fallback recipe inside the Worktree bullet
#   w2[C01 AC2] all six coord sources AND mirrors keep the five opencode_* rows
#     [ADDENDUM-REPIN2 era: FOUR variants keep the FOUR surviving naming rows —
#      Q-A deleted the aliases, Q-D retired the create row (4be8222de era)]
#              byte-identical and in order; the six SOURCE blocks carry the INERT
#              annotation (the generator strips comments from mirrors — see w2)
#   w3[C01 AC3] the boards Stage map Kickoff row cites the kickoff route (single
#              cite-site) without restating the command
#   w4[C01 AC3] pipeline-role-coord step 0 names the route by citation only
#   w5[C01 AC4] permissions.md coord/board-coord cells moved + dated AD-194 drift
#              entry; generated mirrors honest (rulesync --check where resolvable)
#
# C01 AC5 ("no git permission row anywhere changed") is discharged by the suites
# that already pin the git block as a whole sequence — tests/agent-perms/surface.sh
# A12 gitrows and tests/coord-inwork/surface.sh — which this chunk must leave
# green; it is NOT duplicated here.
#
# Red posture: w1-w5 are red until C01 lands (the text does not exist yet); the
# sibling tests/kickoff-branch/surface.sh stays green untouched — the mint script
# and its grants are unchanged by this chunk.
#
# Offline-deterministic except w5's generator gate (skip-with-warning when rulesync
# is unresolvable — the P6/A6/c7 ladder).
#
# Usage:
#   bash tests/kickoff-branch/worktree-route.sh          # w1..w5
#   bash tests/kickoff-branch/worktree-route.sh w1 w2    # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

KICK_SRC=".rulesync/skills/pipeline-kickoff/SKILL.md"
KICK_GEN=".opencode/skills/pipeline-kickoff/SKILL.md"
RC_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
RC_GEN=".opencode/skills/pipeline-role-coord/SKILL.md"
BOARD_SRC=".rulesync/skills/boards/SKILL.md"
BOARD_GEN=".opencode/skills/boards/SKILL.md"
PERMS=".rulesync/skills/agents-sync/references/permissions.md"
# ADDENDUM-REPIN2 (cf-197, 2026-12-12): Q-A (2026-12-11, C05) deleted the two
# alias coord sources, so the family census is FOUR variants (the same
# retarget the cf251 X4 leg took this round — the review routed w1 and missed
# that w2 fails the very same way two files later).
COORD_SRC=(
  .rulesync/subagents/agent-coord-local.md
  .rulesync/subagents/agent-coord-pr.md
  .rulesync/subagents/agent-local-coord.md
  .rulesync/subagents/agent-board-coord-pr.md
)
COORD_GEN=(
  .opencode/agents/agent-coord-local.md
  .opencode/agents/agent-coord-pr.md
  .opencode/agents/agent-local-coord.md
  .opencode/agents/agent-board-coord-pr.md
)

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/cf251-worktree-route.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["w$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^w[1-5]$ ]] || fail "unknown check id '$a' (expected w1..w5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- w1: pipeline-kickoff carries the fallback recipe inside the Worktree bullet --
# Span-scoped (not file-wide): the recipe must sit in the bullet that owns the mint,
# where a kickoff run reads it, and the existing "if worktree_create ever gains
# native branch minting" degradation sentence must survive next to it.
cat >"$TMP/bullet.py" <<'PY'
import re
import sys

path, anchor, out_file = sys.argv[1], sys.argv[2], sys.argv[3]
lines = open(path).read().splitlines()
start = next((i for i, l in enumerate(lines) if l.startswith(anchor)), None)
if start is None:
    print('anchor %r not found' % anchor)
    sys.exit(1)
# The passage is one bullet, one numbered step, or one table row; the span stops at
# the next sibling of any of those shapes, so a needle met further down the file
# cannot satisfy a passage that was never written.
end = len(lines)
for i in range(start + 1, len(lines)):
    l = lines[i]
    if l.startswith('- ') or re.match(r'^\d+\.\s', l) or l.startswith('#') or l.startswith('|'):
        end = i
        break
open(out_file, 'w').write('\n'.join(lines[start:end]))
PY

cat >"$TMP/needles.py" <<'PY'
import sys

span_file = sys.argv[1]
needles = sys.argv[2:]
text = open(span_file).read().lower()
missing = [n for n in needles if n.lower() not in text]
if missing:
    print('missing in span: %s' % ', '.join(repr(n) for n in missing))
    sys.exit(1)
PY

if want w1; then
  for f in "$KICK_SRC" "$KICK_GEN"; do
    [ -f "$f" ] || fail "w1[C01 AC1]: $f does not exist"
    python3 "$TMP/bullet.py" "$f" '- **Worktree + branch**' "$TMP/bullet.txt" \
      || fail "w1[C01 AC1]: $f has no 'Worktree + branch' bullet — the single authority for the mint mechanics is gone"
    python3 "$TMP/needles.py" "$TMP/bullet.txt" \
      'git worktree add --detach' 'HEAD' 'kickoff-mint-branch.sh' 'worktree_create' 'absent' \
      || fail "w1[C01 AC1]: $f's Worktree bullet does not carry the sanctioned fallback (want, inside the bullet: the 'git worktree add --detach … HEAD' shape, the kickoff-mint-branch.sh mint it feeds, and the statement that worktree_create is absent on this build) — red before C01"
    # ADDENDUM-REPIN2 (cf-197, 2026-12-12; Q-C/Q-D PRIMARY rewrite at
    # 4be8222de, routed by the addendum-review round 1 ledger): the pre-C01
    # sentence "if worktree_create ever gains native branch minting" was
    # replaced by the ruled PRIMARY text. w1's PURPOSE survives unchanged —
    # the bullet must still name the native tool GONE on current hosts (so
    # the detach+mint git route is PRIMARY, not a fallback nobody will take)
    # AND keep the future-proof clause (were it ever exposed again, the leg
    # runs unchanged). Pin both successor phrases, byte-exact, like the
    # sentence they replace; the slug-binding line (C06 fold-(c)) rides the
    # same bullet through the needles arm above.
    grep -qF 'gone from current hosts' "$TMP/bullet.txt" \
      && grep -qF 'were a host ever again to expose' "$TMP/bullet.txt" \
      || fail "w1[C01 AC1, era re-pin 4be8222de]: $f's Worktree bullet lost the PRIMARY-path degradation pair — it must name worktree_create gone from current hosts AND keep the ever-again-exposed forward-compat clause (the ruling's replacement for the old native-branch-minting sentence); a rewrite that silently drops either turns the git-fallback route back into folklore"
  done
  ok "w1[C01 AC1, era re-pin]: pipeline-kickoff (source + mirror) names the absent native tool via the PRIMARY degradation pair (gone from current hosts + ever-again-exposed) and carries the copy-runnable detach+mint fallback inside the Worktree bullet"

  # The command shape is what the floor watches: --detach from HEAD, with no main
  # token in the recipe itself (the deny floor pins `git worktree add * main*`, and
  # the bullet's prose legitimately mentions main elsewhere — hence the window).
  if ! python3 - "$TMP/bullet.txt" <<'PY'
import re
import sys
text = open(sys.argv[1]).read()
m = re.search(r'git worktree add --detach[^\n]{0,80}', text)
if not m:
    print('no detach recipe found'); sys.exit(1)
window = m.group(0)
if re.search(r'(^|\s)main(\s|$)', window):
    print('the recipe window carries a main token: %r' % window); sys.exit(1)
PY
  then
    fail "w1[C01 AC1]: the fallback recipe is not the floor-safe shape (want 'git worktree add --detach <dir> HEAD' — no main token within the command; the shipped floor denies any worktree add whose text carries main)"
  fi
  ok "w1[C01 AC1]: the fallback recipe keeps --detach + HEAD with no main token, so it passes the existing git floor unchanged"
fi

# --- w2: the four rows stay, the retired fifth is ABSENT, SOURCE blocks annotate ---
# The row arms run on all twelve surfaces (six sources + six generated mirrors);
# the INERT annotation arm is scoped to the six .rulesync/subagents/ sources:
# rulesync 37.0.0 re-serializes agent frontmatter and drops every YAML comment
# (measured — all six mirrors carry 0 frontmatter comment lines while their sources
# carry the annotation), so a mirror-side comment requirement is unsatisfiable by
# any source change and could only be met by hand-editing generated surfaces,
# which AGENTS.md forbids and w5's generate --check arm would then redden. The
# annotation is enforced where humans and agents actually read it — the source —
# and mirror honesty for the ROWS is what this leg keeps pinning.
cat >"$TMP/coordrows.py" <<'PY'
import re
import sys

# argv: path, mode ('source' = rows + INERT annotation, 'mirror' = rows only)
path, mode = sys.argv[1], sys.argv[2]
text = open(path).read()
m = re.match(r'^---\n(.*?)\n---\n', text, re.S)
if not m:
    print('no frontmatter')
    sys.exit(1)
fm_lines = m.group(1).splitlines()

# ADDENDUM-REPIN2: Q-D (owner gate ruling 2026-12-11, dev commit 3cb4bf8c0)
# retired the create row family-wide — the block is the FOUR surviving naming
# rows. The retired fifth gets the third-face treatment: it must be ABSENT
# (a reappearance is drift), and each surviving row's shape is pinned
# individually (resource '*', effect allow) — the old law shape-checked only
# the create row, which no longer exists.
WANT_ROWS = ['opencode_worktree_list', 'opencode_worktree_remove',
             'opencode_session_move', 'opencode_session_rename']
actions = [l.strip() for l in fm_lines if re.match(r'^\s*-\s*action:', l)]
found = [a.split(':', 1)[1].strip() for a in actions if a.split(':', 1)[1].strip() in WANT_ROWS]
if found != WANT_ROWS:
    print('opencode_* row sequence is %r, expected %r' % (found, WANT_ROWS))
    sys.exit(1)
for name in WANT_ROWS:
    n = sum(1 for f in found if f == name)
    if n != 1:
        print('%s appears %d times, expected exactly once' % (name, n))
        sys.exit(1)
for name in WANT_ROWS:
    idx = next(i for i, l in enumerate(fm_lines) if re.match(r'^\s*-\s*action:\s*%s\s*$' % name, l))
    body = '\n'.join(fm_lines[idx:idx + 3])
    if "resource: '*'" not in body or 'effect: allow' not in body:
        print('%s row changed shape: %r' % (name, body))
        sys.exit(1)
if any(re.match(r'^\s*-\s*action:\s*opencode_worktree_create\s*$', l) for l in fm_lines):
    print('opencode_worktree_create row is back — Q-D retired it family-wide; a resurrection without a fresh ruling is drift (third face)')
    sys.exit(1)
# The INERT annotation lives in a frontmatter comment (body prose does not annotate
# a grant). Any comment block that names the create row and calls it inert counts:
# the family comment may sit above the `execute` transport row or above the row
# itself — C01's call, the fact is what must read. Source-side only (see the leg
# header: rulesync strips comments from the generated mirrors).
if mode == 'source':
    blocks, cur = [], []
    for l in fm_lines:
        if l.lstrip().startswith('#'):
            cur.append(l.lower())
        elif cur:
            blocks.append('\n'.join(cur))
            cur = []
    if cur:
        blocks.append('\n'.join(cur))


    def names_create(b):
        # The live Q-D annotation reads "the create row retired ... the host
        # exposes no worktree-creation tool ... four per-tool allows"; the old
        # AD-194 form called the row inert while it still stood. Either era's
        # wording counts, the FACT is what must read: the create surface is
        # not reachable on this host.
        return ('worktree_create' in b or 'worktree create' in b
                or 'worktree-creation' in b or 'create row' in b
                or 'per-tool allow' in b or 'five per-tool' in b)

    INERT_WORDS = ('inert', 'absent', 'not exposed', 'exposes no', 'retired',
                   'not in this build', 'this build does not', 'unavailable')
    if not any(names_create(b) and any(w in b for w in INERT_WORDS) for b in blocks):
        print('no source frontmatter comment names the worktree-create surface as '
              'unreachable/retired on this host (checked %d comment blocks; the '
              'AD-194->Q-D annotation is missing)' % len(blocks))
        sys.exit(1)
print('ok')
PY

if want w2; then
  seq_ref=""
  check_w2() { # file, mode(source|mirror)
    local f="$1" mode="$2" why
    [ -f "$f" ] || fail "w2[C01 AC2]: $f missing"
    why=$(python3 "$TMP/coordrows.py" "$f" "$mode" 2>&1) ||
      fail "w2[C01 AC2]: $f broke the kickoff naming surface — the four surviving opencode_* allow rows must stay present, in order, byte-shaped (resource '*', effect allow), with opencode_worktree_create ABSENT (Q-D retired it)$([ "$mode" = source ] && printf ', and a frontmatter comment must name the create surface unreachable/retired on this host (AD-194 truth, Q-D wording)'): %s" "$why"
    if [ -z "$seq_ref" ]; then
      seq_ref="$f"
    else
      python3 - "$seq_ref" "$f" <<'PY' || fail "w2[C01 AC2]: $f drifted from $seq_ref on the four-row block"
import re, sys
want = ['opencode_worktree_list', 'opencode_worktree_remove',
        'opencode_session_move', 'opencode_session_rename']

def rows(path):
    m = re.match(r'^---\n(.*?)\n---\n', open(path).read(), re.S)
    fm = m.group(1)
    out = []
    lines = fm.splitlines()
    for i, l in enumerate(lines):
        a = re.match(r'^\s*-\s*action:\s*(\S+)\s*$', l)
        if a and a.group(1) in want:
            out.append((a.group(1), lines[i + 1].strip(), lines[i + 2].strip()))
    return out

sys.exit(0 if rows(sys.argv[1]) == rows(sys.argv[2]) else 1)
PY
    fi
    return 0
  }
  # Rows + annotation on the six sources; rows only on the six generated mirrors
  # (rulesync strips frontmatter comments, so the annotation cannot exist there).
  for f in "${COORD_SRC[@]}"; do check_w2 "$f" source; done
  for f in "${COORD_GEN[@]}"; do check_w2 "$f" mirror; done
  ok "w2[C01 AC2, ADDENDUM era]: all eight coord surfaces (four sources + four mirrors) carry the four surviving opencode_* rows unchanged, in order, count-equal and shape-pinned, with the Q-D-retired create row ABSENT everywhere; the four source blocks carry the AD-194->Q-D unreachable-creation annotation (mirrors are comment-free by generator design — w5's generate --check proves their honesty)"
fi

# --- w3: the boards Stage map cites, never restates -----------------------------
if want w3; then
  for f in "$BOARD_SRC" "$BOARD_GEN"; do
    [ -f "$f" ] || fail "w3[C01 AC3]: $f does not exist"
    python3 "$TMP/bullet.py" "$f" '| `Kickoff (rename + worktree)`' "$TMP/row.txt" \
      || fail "w3[C01 AC3]: $f has no Kickoff Stage-map row"
    # ADDENDUM-REPIN2 (Q-D era, ruled at 4be8222de — the same commit w1's
    # re-pin cites; hidden behind w1's fail-fast until this round): with the
    # tool retired there is no "fallback" any more — the row must name the
    # retirement instead. Purpose unchanged: the boards Stage-map row cites
    # the kickoff route (single-authority citation), names the mint script
    # and the worktree_create situation (now: retired by ruling), so a board
    # reader learns WHAT the leg runs without the mechanics being restated.
    python3 "$TMP/needles.py" "$TMP/row.txt" 'pipeline-kickoff' 'kickoff-mint-branch.sh' 'worktree_create' 'retired' \
      || fail "w3[C01 AC3, Q-D era]: the Kickoff row does not cite the kickoff route with the tool retirement named (want in the one row: pipeline-kickoff, kickoff-mint-branch.sh, worktree_create, and the git fallback) — the mint cell must say the route runs where the build exposes it and the fallback where it does not; red before C01"
    # The command NAME is now part of the row's sanctioned cite (4be8222de);
    # the mechanics it must NOT carry are the RECIPE SHAPE — detach arguments,
    # path/placeholder operands, the main-avoidance rule — which stay at
    # pipeline-kickoff alone. Restating the recipe is the drift this arm eats.
    if grep -qE '<worktree-path>|<base-sha>|--detach +[^,) ]+ +[^,) ]+' "$TMP/row.txt"; then
      fail "w3[C01 AC3, Q-D era]: the Kickoff row restates the detach RECIPE (operands/placeholders) instead of citing it — the mechanics live in pipeline-kickoff (single-authority law the row itself recites)"
    fi
  done
  ok "w3[C01 AC3, Q-D era]: boards Stage map Kickoff row (source + mirror) cites the kickoff route, names the mint script and the worktree_create retirement, and carries no recipe restatement"
fi

# --- w4: pipeline-role-coord step 0 cites the route ------------------------------
if want w4; then
  for f in "$RC_SRC" "$RC_GEN"; do
    [ -f "$f" ] || fail "w4[C01 AC3]: $f does not exist"
    python3 "$TMP/bullet.py" "$f" '0. ' "$TMP/step0.txt" \
      || fail "w4[C01 AC3]: $f has no step 0"
    python3 "$TMP/needles.py" "$TMP/step0.txt" 'pipeline-kickoff' 'kickoff-mint-branch.sh' \
      || fail "w4[C01 AC3]: step 0 no longer cites the kickoff mint route"
    python3 "$TMP/needles.py" "$TMP/step0.txt" 'fallback' \
      || fail "w4[C01 AC3]: step 0 does not name the fallback route (one clause citing pipeline-kickoff is what C01 adds — red before C01)"
    if grep -qF 'git worktree add --detach' "$TMP/step0.txt"; then
      fail "w4[C01 AC3]: step 0 restates the fallback command — kickoff owns the mechanics, the coord cites (never restate)"
    fi
  done
  ok "w4[C01 AC3]: pipeline-role-coord step 0 (source + mirror) names the fallback route by citation"
fi

# --- w5: the matrix moved, and the mirrors are honest ----------------------------
if want w5; then
  [ -f "$PERMS" ] || fail "w5[C01 AC4]: $PERMS is missing"
  if ! python3 - "$PERMS" <<'PY'
import sys
text = open(sys.argv[1]).read()
# ADDENDUM-REPIN2 (Q-A + Q-D eras — same class as w1-w3, masked behind the
# earlier fail-fasts): the matrix rows are the FOUR variants since Q-A renamed
# them, and the create-row fact is now the Q-D RETIREMENT ("the create row
# retired ... the host exposes no worktree-creation tool"), superseding the
# AD-194 "inert" wording. The drift law this leg guards is unchanged: every
# coord-variant cell must still name the create surface AND its ruled status —
# a cell that forgets both is prose lagging code.
VAR4 = ('coord-local', 'coord-pr', 'local-coord', 'board-coord-pr', 'dep-coord')  # AD-380: five rows — the converted local-coord + AD-379's dep-coord joined the Q-A four
cells = [l for l in text.splitlines() if l.startswith('| ') and len(l.split('|')) > 1
         and l.split('|')[1].strip() in VAR4]
if len(cells) != 5:
    print('role matrix carries %d of the five coord-variant rows (want 5 — AD-380 converted + AD-379 dep-coord joined the Q-A four)' % len(cells)); sys.exit(1)
named = set()
for line in cells:
    role = line.split('|')[1].strip()
    has_name = any(k in line.lower() for k in ('worktree_create', 'worktree create', 'create row'))
    has_status = any(k in line.lower() for k in ('inert', 'retired', 'exposes no'))
    if has_name and has_status:
        named.add(role)
# Reference carry: the -pr rows are "same as / as <variant>" by matrix design —
# they ride the canonical cell, which must itself carry the fact (the same
# carry discipline tests/wekan-mcp/board-context.sh t4 pins). Losing the fact on a canonical row
# kills its referencing twin too; an invented reference to a non-naming row
# reddens both.
# AD-379 C04 / AD-380 transitive reference-carry: rows reference carrying
# rows in the matrix's idioms ("same as X", "as X", "X's", backtick `X`) —
# and the chain may run pr -> local-coord -> coord-local (the pr row
# de-twinned FROM local-coord by AD-380). Resolve transitively to a fixpoint
# (bounded); a row that neither names the facts nor reaches a namer reddens.
ALL_ROLES = {l.split('|')[1].strip() for l in cells}
resolved = set(named)
for _round in range(4):
    grew = False
    for line in cells:
        role = line.split('|')[1].strip()
        if role in resolved:
            continue
        low = line.lower()
        for v in sorted(resolved):  # iterate the RESOLVED targets, not the unresolved
            if (('same as ' + v) in low or ('as ' + v) in low
                    or (v + "'s" in low) or ('`' + v + '`' in low)):
                resolved.add(role); grew = True
                break
    if not grew:
        break
for line in cells:
    role = line.split('|')[1].strip()
    if role in resolved:
        continue
    low = line.lower()
    if not any(k in low for k in ('worktree_create', 'worktree create', 'create row')):
        print('the %s cell neither names the worktree-create row nor references a variant cell that does' % role); sys.exit(1)
    print('the %s cell does not record the create row\'s ruled status (AD-194 inert or Q-D retired) and offers no valid reference carry' % role); sys.exit(1); sys.exit(1)
drift = [l for l in text.splitlines() if l.startswith('- **2026-12-1')]
if not any('AD-194' in d or 'worktree_create' in d for d in drift):
    print('no dated drift entry recording the AD-194 absence fact + option-(b) ruling')
    sys.exit(1)
PY
  then
    fail "w5[C01 AC4]: $PERMS did not move with the contract (reason above) — the drift law makes prose-lagging-code red, not silent"
  fi
  ok "w5[C01 AC4, Q-A/Q-D era]: all four coord-variant matrix cells name the create surface and its ruled status (inert/retired), and a dated drift entry stands"

  RS=""
  if command -v rulesync >/dev/null 2>&1; then
    RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then
    RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "w5: rulesync not resolvable here (PATH or npx cache) — the generate --check gate skipped with warning (P6/A6 precedent)"
  else
    timeout 240 $RS generate --check >"$TMP/check.log" 2>&1 \
      || { tail -n 15 "$TMP/check.log" >&2; fail "w5[C01 AC4]: rulesync generate --check is not clean — sources and generated output are not committed together (AGENTS.md Hard rule)"; }
    ok "w5[C01 AC4]: rulesync generate --check is clean (via $RS) — the generated mirrors match the edited sources"
  fi
fi

printf 'PASS: cf-251 C01 worktree-route checks (%d ok)\n' "$checks"
