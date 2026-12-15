#!/usr/bin/env bash
# cf-140 C13 — the forge-awareness doctrine arms (shell home per the chunk's
# Tests section: f9-f11 are shell/suite arms; the f1-f8 node battery lives in
# tests/opencode/card-runner-forge.test.ts).
#
# Pins the C13 doctrine landing on the skill surfaces: the Card: commit-trailer
# doctrine (the coordinator is the SOLE chunk committer, so exactly one writer
# obeys — every chunk commit carries the trailer via git interpret-trailer;
# git-only, survives squash-merge, answers "landed?" with git log --grep and
# NO API — the R5 layer 2), the PR-body footer doctrine (the R5 layer-3
# accelerator; card=_id because card_number re-counters on board moves and is
# never a join key), the boards summary-comment forge line, and the X6/roster
# negative greps. The gh pr create leg stays UNCHANGED (O5-gated — a future
# re-point is the owner's call, not this chunk's).
#
# Red posture: f9 and f10's footer legs are DESIGNED RED until C13 dev lands
# the doctrine (every red names the missing contract line); f10's unchanged-
# gh-pr-create leg and f11's roster leg are GREEN at HEAD (guards); f11's
# plugin greps are staged (leg absent => designed red naming the missing
# surface; leg present => the negative greps must be clean).
#
# Offline-deterministic text pins over the trees; no server, no forge call,
# no network. Each red arm carries a fabricated-drift control: a copy with the
# contract token stripped must fail the same window call (an uncaught mutant
# means the pin is vacuous).
#
# O6 posture: nothing here presents the forge lookup as pod-proved — the
# evidence stays research-grade [live-forge] until the owner's C19 probe leg.
#
# Usage:
#   bash tests/cf140-forge/surface.sh           # f9, f10, f11
#   bash tests/cf140-forge/surface.sh f9        # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

COORD_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
COORD_GEN=".opencode/skills/pipeline-role-coord/SKILL.md"
PR_SRC=".rulesync/skills/pipeline-push-pr/SKILL.md"
PR_GEN=".opencode/skills/pipeline-push-pr/SKILL.md"
BOARDS_SRC=".rulesync/skills/boards/SKILL.md"
PLUGIN=".opencode/plugin/card-runner/index.ts"
PLUGIN_DIR=".opencode/plugin/card-runner"

TMP="${TMP:-$(mktemp -d /tmp/opencode/cf140-forge-test.XXXXXX)}"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for a in f9 f10 f11; do WANT["$a"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^f(9|10|11)$ ]] || fail "unknown check id '$a' (expected f9, f10 or f11)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# Min-window over ALL occurrences (the provision-suite win.py algorithm): a
# token scattered in an earlier section must not satisfy the pin.
cat >"$TMP/win.py" <<'PY'
import sys
argv = sys.argv[1:]
ci = argv[0] == "--ci"
if ci:
    argv = argv[1:]
path, span = argv[0], int(argv[1])
needles = argv[2:]
text = open(path).read()
if ci:
    text = text.lower(); needles = [n.lower() for n in needles]
pts = []
for n in needles:
    start, found = 0, 0
    while True:
        i = text.find(n, start)
        if i < 0:
            break
        pts.append((i, n)); start = i + 1; found += 1
    if not found:
        print(f'missing needle: {n}'); sys.exit(1)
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
    print(f'no window of {span} chars covers all needles (min span {best})'); sys.exit(1)
PY

# Strip one token out of a copy (fabricated-drift control material).
cat >"$TMP/stripcopy.py" <<'PY'
import sys
src, dst, token = sys.argv[1], sys.argv[2], sys.argv[3]
text = open(src, encoding="utf8").read()
if token not in text:
    print(f'anchor {token!r} not found in {src} (harness fault — the live pin is vacuous)'); sys.exit(1)
open(dst, "w", encoding="utf8").write(text.replace(token, "@@STRIPPED@@", 1))
PY

# --- f9: the Card: trailer doctrine + the boards summary-comment forge line --
if want f9; then
  for f in "$COORD_SRC" "$COORD_GEN"; do
    [ -f "$f" ] || fail "f9: $f missing (harness fault)"
    python3 "$TMP/win.py" --ci "$f" 1200 'interpret-trailer' 'card: ad-' \
      || fail "f9[cf-140 C13 AC6]: $f does not carry the trailer doctrine (git interpret-trailer + the exact Card: AD-<n> <slug> format — the coordinator is the sole chunk committer, so exactly one writer obeys; designed red until C13 dev lands it)"
    python3 "$TMP/win.py" --ci "$f" 1600 'card: ad-' 'non-board' \
      || fail "f9[cf-140 C13 AC6]: $f — the trailer doctrine must state the non-board carve-out (no card => no trailer; the git log --grep / NO-API layer is the R5 layer-2 payoff)"
  done
  for f in "$BOARDS_SRC" ".opencode/skills/boards/SKILL.md"; do
    [ -f "$f" ] || fail "f9: $f missing (harness fault)"
    python3 "$TMP/win.py" "$f" 1200 'summary comment' 'PR: ' \
      || fail "f9[cf-140 C13 AC6]: $f — the Card lifecycle summary-comment bullet must gain the forge line ('PR: <url> (<state>)' when the record has one — the one human-readable board surface); designed red until C13 dev lands it"
  done
  # Fabricated-drift control: a coord copy with the trailer format stripped
  # must fail (reached only once the live pins pass — the token then exists).
  python3 "$TMP/stripcopy.py" "$COORD_SRC" "$TMP/f9-off.md" 'Card: AD-' \
    || fail "f9 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/win.py" --ci "$TMP/f9-off.md" 1200 'interpret-trailer' 'card: ad-' >/dev/null 2>&1; then
    fail "f9 control: the copy with the trailer format stripped still passed — the pin is vacuous"
  fi
  ok "f9[cf-140 C13 AC6]: pipeline-role-coord (source + mirror) names git interpret-trailer + the exact Card: AD-<n> <slug> format with the non-board carve-out, and the boards summary-comment bullet carries the forge line; the stripped copy reddens"
fi

# --- f10: the PR-body footer + the UNCHANGED gh pr create leg (O5-gated) ----
if want f10; then
  for f in "$PR_SRC" "$PR_GEN"; do
    [ -f "$f" ] || fail "f10: $f missing (harness fault)"
    python3 "$TMP/win.py" "$f" 1200 'wekan-card: AD-' 'card=' \
      || fail "f10[cf-140 C13 AC7]: $f does not carry the PR-body footer (wekan-card: AD-<n> · <slug> · card=<_id> · <url> — the R5 layer-3 accelerator; card=_id because card_number re-counters on board moves and is never a join key; designed red until C13 dev lands it)"
    grep -qF 'gh pr create' "$f" \
      || fail "f10[cf-140 C13 AC7]: $f lost its gh pr create leg — C13 does NOT fix the split-brain trap (O5-gated: a future re-point is the owner's call); the leg stays unchanged"
  done
  # Fabricated-drift control: a push-pr copy with the footer stripped must fail.
  python3 "$TMP/stripcopy.py" "$PR_SRC" "$TMP/f10-off.md" 'wekan-card: AD-' \
    || fail "f10 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/win.py" "$TMP/f10-off.md" 1200 'wekan-card: AD-' 'card=' >/dev/null 2>&1; then
    fail "f10 control: the copy with the footer stripped still passed — the pin is vacuous"
  fi
  ok "f10[cf-140 C13 AC7]: pipeline-push-pr (source + mirror) carries the footer literal (card=_id join key) and the gh pr create leg is UNCHANGED (the O5-gated split-brain trap is documented, not fixed); the stripped copy reddens"
fi

# --- f11: the X6 + credential + roster negative greps (AC8) ------------------
# cf-140 C21 re-scope (2026-11-26, pre-move): the plugin greps run over
# the whole card-runner module set (every .ts, the split's leg modules);
# pre-move the set is {index.ts} — the same grep. The negative pins are
# stricter post-move by construction (a token in any leg reddens).
if want f11; then
  if [ -f "$PLUGIN" ]; then
    if grep -rqF 'labels=' "$PLUGIN_DIR"; then
      fail "f11[cf-140 C13 AC8]: the card-runner module set carries a labels= filter — X6 rejection: a labels= filter naming a missing label silently returns UNFILTERED results; the join is branch name + Card: trailer + PR-body footer, NO labels"
    fi
    if grep -rqE 'env[[:alnum:]_.]{0,40}FORGEJO_' "$PLUGIN_DIR"; then
      fail "f11[cf-140 C13 AC8/AC3]: the card-runner module set reads a FORGEJO_* env — O4 credential-free: no PAT is minted, no writer exists, both forges serve this repo publicly (the scope trap stays a recorded comment for a future writer ticket, never a read)"
    fi
    ok "f11[cf-140 C13 AC8]: the module set (present) carries no labels= filter (X6) and no FORGEJO_* env read (O4)"
  else
    fail "f11[cf-140 C13 AC8]: $PLUGIN missing — the forge leg is C13's new surface (designed red before dev, not a harness fault)"
  fi
  [ -f "$BOARDS_SRC" ] || fail "f11: $BOARDS_SRC missing (harness fault)"
  # cf-259 Q11/D18 re-pin (2026-12-14, dated): the roster is the ruled
  # FIFTEEN-field surface — the needle moves with it (the old 'exactly TWO'
  # literal now only ever matched a historical quote, effectively vacuous).
  grep -qF 'exactly FIFTEEN board-level fields' "$BOARDS_SRC" \
    || fail "f11[cf-259 Q11/D18]: the boards skill's custom-field roster no longer says 'exactly FIFTEEN board-level fields' — cf-259 Q11 rules the fifteen-field roster (slug + Priority + the thirteen dropdowns)"
  grep -qF 'exactly FIFTEEN board-level fields' ".opencode/skills/boards/SKILL.md" \
    || fail "f11[cf-259 Q11/D18]: the boards skill MIRROR's custom-field roster no longer says 'exactly FIFTEEN board-level fields' — the mirror regenerates with the source"
  # Fabricated-drift control: a boards copy with the roster law weakened must fail.
  python3 "$TMP/stripcopy.py" "$BOARDS_SRC" "$TMP/f11-off.md" 'exactly FIFTEEN board-level fields' \
    || fail "f11 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if grep -qF 'exactly FIFTEEN board-level fields' "$TMP/f11-off.md"; then
    fail "f11 control: the copy with the roster law stripped still passed — the pin is vacuous"
  fi
  ok "f11[cf-140 C13 AC8, roster leg re-pinned cf-259 Q11/D18]: the module carries no labels= (X6) and no FORGEJO_* env read (O4); the boards custom-field roster is the ruled fifteen (source + mirror); the stripped roster copy reddens"
fi

printf 'PASS: cf140-forge doctrine checks (%d ok)\n' "$checks"
