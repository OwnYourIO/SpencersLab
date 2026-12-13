#!/usr/bin/env bash
# cf-126 C01 — the shared-session dispatcher doctrine pin suite.
# cf-140 C07 RE-POINT (lineage recorded): the boards skill's `## Dispatcher
# (shared session)` section becomes `## Reconcile loop (agent-card-reconcile)`.
# D1-D4 and D9 re-point their section anchor to the renamed section (the
# contract lines that still hold move verbatim — the spawn contract EXTENDS
# the dispatcher's, so the walk-citation lines ride along); D5/D6 gain the
# transition cross-reference tokens (the Card pickup fallback paragraph names
# the reconciler as the scheduled taker BESIDE the dispatcher, the Card
# lifecycle wake naming moves to "wakes the reconciler (WAKE_AGENTS during
# transition)"); D7 (Stage map) and D8 (Provider filtering) are UNCHANGED by
# C07. NEW D10-D15 pin the decision-matrix order law (B1: the question row
# precedes any dead-run row), successor-resolution-before-spawn (M2), the
# first-message-only intake (the pivot's core ask), the process-agnostic
# liveness floor, the membership-only objective signal (negative LLM-grep),
# and the run-state/delivery table. Each new arm carries a fabricated-drift
# control (swap/strip/inject) per the suite convention.
# cf-140 C17 RE-POINT (lineage recorded): Q-B (RETIRE, ruled) deletes the
# dispatcher — the transition wording finalizes. D5's BESIDE-the-dispatcher
# cross-ref re-points to the reconciler ALONE (+ a section negative: no
# dispatcher mention survives in Card pickup); D7's Stage-map row names the
# RECONCILER's top-level deploy-fixer spawn (the deploy follow-up doctrine
# survived the C07 rename, D18) with a dispatcher section negative; D8's
# scheduled-walk reword names the reconciler. W1-W9 pin the dead-run/
# Form-cancel doctrine that survives the retirement unchanged; C6 re-points
# its loop-file pair to worker + card-reconcile (the dispatch file is the
# Q-B deletion).
#
# Pins the boards-skill Reconcile contract lines: the chunk placed one arm
# per C01 contract line here (the admissible new home), the `delegated`
# token closure lives in tests/noop-marker/surface.sh N2/N7, the loop-file
# bytes in its N8. AC trace (cf-140 C07): D1-D9' re-pointed [AC1],
# D10[B1/AC2] D11[M2/AC3] D12[AC1 first-message-only] D13[AC1 floor]
# D14[AC4] D15[AC1 delivery table].
#
# Red posture: D1-D4, D5-D6 (new tokens), D9, D10-D15 DESIGNED RED until
# C07 dev renames the section and lands the doctrine — every red names the
# missing contract line (or, before dev, the missing `## Reconcile loop`
# section). D7/D8 stay green (untouched sections). C6 pins the C06 surface.
# W1-W8 (cf-140 C10) are DESIGNED RED until C10 dev lands the Awaiting
# Answers subsection, the coord-side sanctioned-stop wording, the three
# board-coord agent bodies' posture lines, and the reconciler's extended
# permission rows; W7's twin/mirror structural legs are already true at HEAD.
# W9 (cf-140 C12) is DESIGNED RED until C12 dev re-points matrix row 5 from
# the C10 interim ("notes changes and does nothing") to the
# detection/forward-contract citation; W6's human-change detector leg is
# STAGED with it (A22 pattern): the C10 interim comment-id-set citation is
# pinned at the C10 tip, and its RETIREMENT (the C12 tip, the chunk's
# "the C10 resume-interim wording retires") is the other green state — a
# half-retired drift (present but uncited) is red in both tips.
# Each arm carries a fabricated-drift control: a copy with the line's anchor
# token stripped (or the matrix rows swapped / an LLM-judgment phrase
# injected) must fail the same window call (the suite convention — an
# uncaught mutant means the pin is vacuous).
#
# Section scoping (cf-140 C10): the window stops at the next `##`-level
# heading, NOT at `###` — C10 adds a `### Awaiting Answers` subsection
# INSIDE the Reconcile section, and the section's doctrine (matrix, spawn
# contract, floor, the subsection itself) is one pin surface. The bounded
# span per arm still keeps every passage local.
#
# Offline-deterministic text pins over the trees; no server, no board call.
#
# cf-140 C05 (2026-11-25, agent-test): Y1-Y6 pin the CARD.yaml contract —
# schema-section anchors (t2 cross-parity), the single-home repo-wide law,
# the four home-rule shape anchors, the board-run read-order position-2 entry
# (conventions source + mirror + the templates map line), the board-coord
# kickoff write step + twin-byte law, and the live dogfood fixture parity
# (drift-tolerant: no item counts/names). DESIGNED RED (provisional — the
# dev lane writes the schema section in this worktree): y1/y2/y3/y4/y5 until
# the section + write step land; y6 GREEN at the C05 tip (fixtures landed).
#
# Usage:
#   bash tests/dispatcher/surface.sh           # D1..D15, C6, W1..W9, Y1..Y6
#   bash tests/dispatcher/surface.sh D2 W3 Y6  # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BD_SRC=".rulesync/skills/boards/SKILL.md"
BD_GEN=".opencode/skills/boards/SKILL.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/dispatcher-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do WANT["d$i"]=1; done
  for i in 1 2 3 4 5 6 7 8 9; do WANT["w$i"]=1; done
  for i in 1 2 3 4 5 6; do WANT["y$i"]=1; done
  WANT["c6"]=1
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^(d[1-9]|d1[0-5]|w([1-8]|9)|c6|y[1-6])$ ]] || fail "unknown check id '$a' (expected D1..D15, W1..W9, C6, or Y1..Y6)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

cat >"$TMP/sectwin.py" <<'PY'
# Window scoped to one heading's section (the sibling suites' convention): the
# contract tokens must read as ITS passage — section-scoped to the next
# heading, so a token smuggled into later prose does not satisfy the pin.
import re, sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
if ci:
    argv = argv[1:]
path, span, title = argv[0], int(argv[1]), argv[2]
needles = [n.lower() for n in argv[3:]] if ci else argv[3:]
text = open(path).read()
m = re.search(r'(?ms)^#+[^\n]*' + re.escape(title) + r'[^\n]*\n(.*?)(?=^##(?!#)[^\n]*$|\Z)', text)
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

cat >"$TMP/cardyaml.py" <<'PY'
# cf-140 C05: the CARD.yaml schema-section checker (y1/y2/y3 share it — one
# implementation, live checks and fabricated controls alike, cf-52 lesson).
#   check FILE — exit 0 iff some ## / ### section of FILE carries the full
#     documented key set (read out of card-details.sh t2's KEYS literal —
#     the cross-parity source, so the doc and the tool cannot drift) + the
#     four contract tokens (get_card_details, CARD.yaml, collected, freeze).
#   shapes FILE — exit 0 iff the full-enumeration section also carries the
#     four home-rule shape anchors (y3): .agents/plans + slug (folder-by-
#     slug), landed (Worktree-unchecked = the landed checkout), CARD-AD-
#     (grouped sibling), re-pick|frozen (re-pick — a 2-token disjunction,
#     the ruling's core words; a legitimate reword that misses both reddens
#     and is adjudicated, not silently re-pinned).
#   keys — print the documented key set (for the arms' synthetic fixtures).
import re, sys

def keys():
    m = re.search(r"KEYS = \{([^}]*)\}", open("tests/wekan-mcp/card-details.sh").read(), re.S)
    if not m:
        print("cardyaml: card-details.sh t2's KEYS literal not found (the cross-parity source moved — report, do not blame dev)"); sys.exit(3)
    ks = re.findall(r'"([^"]+)"', m.group(1))
    # cf-254 C06 era re-pin (2026-12-13, test-repair-C06-prep): the documented
    # key set is READ from card-details.sh t2's KEYS literal on every run — the
    # cf-140 C05 cross-parity design — so the docs pin is the live name list,
    # never a hand-synced second copy, and the count guard is an era-pinned
    # FLOOR, not an equality. The cf-140 era ruled 16 names; the cf-254 C06 era
    # grows the set to 17 (the preload_board lean/verbose pair, AC2 — landed
    # f0837cf1f, mirrored in the CARD.yaml schema section, in docs/wekan-mcp-
    # session-context.md and in both card-details.sh copies). Exact equality on
    # 16 was the stale input: once t2 carried 17 the guard exited 3 in EVERY
    # tree state and y1/y2/y3 all died on it. Teeth intact: a set below the
    # 16-floor is a lost-field drift and reddens; any name t2 carries that the
    # doc section lacks still reddens (section() requires every name), and y6
    # keeps the live fixtures' field set pinned independently.
    if len(ks) < 16:
        print(f"cardyaml: t2's documented key set is {len(ks)} names, want at least the 16-name cf-140-era floor (the cross-parity source itself drifted)"); sys.exit(3)
    return ks

def section(path):
    for p in re.split(r"(?m)^#{2,3}[^#\n]", open(path).read()):
        if all(re.search(r"\b" + re.escape(k) + r"\b", p) for k in keys()):
            return p
    return None

def check(path):
    body = section(path)
    if body is None:
        print(f"cardyaml: {path}: no section carries the full documented-field enumeration (the CARD.yaml schema section is missing, or a field list was dropped)")
        return False
    for t, w in [("get_card_details", "the payload provenance"), ("CARD.yaml", "the dump file name"),
                ("collected", "the mandatory snapshot stamp"), ("freeze", "the snapshot-never-a-freeze posture")]:
        if t.lower() not in body.lower():
            print(f"cardyaml: {path}: the schema section lost {w} ({t})")
            return False
    return True

def shapes(path):
    body = section(path)
    if body is None:
        print(f"cardyaml: {path}: no section carries the full documented-field enumeration (the shape check has no section to read)")
        return False
    errs = []
    if not (re.search(r"\.agents/plans", body) and re.search(r"\bslug", body, re.I)):
        errs.append("shape 1 (folder-by-slug): the section does not name the .agents/plans folder pattern with its slug naming")
    if "landed" not in body.lower():
        errs.append("shape 2 (Worktree-unchecked = the landed checkout): the section lost the 'landed' anchor")
    if "CARD-AD-" not in body:
        errs.append("shape 3 (grouped sibling = CARD-AD-<n>.yaml): the section lost the sibling naming pattern")
    if not re.search(r"re-pick|frozen", body, re.I):
        errs.append("shape 4 (Rework re-pick = the new run's folder, the old dump frozen history): the section lost both the re-pick and the frozen-history anchors")
    for e in errs:
        print(f"cardyaml: {path}: {e}")
    return not errs

op = sys.argv[1]
if op == "check":
    sys.exit(0 if check(sys.argv[2]) else 1)
elif op == "shapes":
    sys.exit(0 if shapes(sys.argv[2]) else 1)
elif op == "keys":
    print(" ".join(keys()))
else:
    print(f"cardyaml: unknown op {op}"); sys.exit(2)
PY

cat >"$TMP/stripcopy.py" <<'PY'
# Fabricated-drift control fixture: a copy of the file with EVERY occurrence of
# one anchor token removed — the same window call must fail against it, proving
# the pin is keyed to the contract line and not satisfiable by file-wide scatter.
import sys
src, dst, token = sys.argv[1], sys.argv[2], sys.argv[3]
t = open(src, encoding="utf-8").read()
if token not in t:
    # The token is already absent: the strip cannot bite, so the mutant equals
    # the file whose arm the control is meant to prove non-vacuous against.
    print(f'control fault: anchor token "{token}" absent from {src} — the pin for it is vacuous'); sys.exit(3)
open(dst, "w", encoding="utf-8").write(t.replace(token, ""))
PY

SRC="$BD_SRC"
GEN="$BD_GEN"

# cf-140 C10: the sanctioned Form-cancel message — ONE spelling, three homes
# (the Reconcile subsection's breach step 3, the Batched question protocol's
# coord-side doctrine, the board-coord agent bodies). W3 pins parity by
# the single shared literal; a spelling drift in ANY home reddens.
STOP_MSG='card-runner: question unanswered >15 min; recorded on the card and moved to Awaiting Answers; make plan-folder state current and stop cleanly; a user answer lands as a card change and wakes this session.'
RECON_SRC=".rulesync/subagents/agent-card-reconcile.md"
RECON_GEN=".opencode/agents/agent-card-reconcile.md"
CO2=".rulesync/subagents/agent-board-coord-local.md"
CO3=".rulesync/subagents/agent-board-coord-pr.md"
M2=".opencode/agents/agent-board-coord-local.md"
M3=".opencode/agents/agent-board-coord-pr.md"

# --- D1': the Reconcile section cites the shared-authority walk (C07 AC1; re-pointed from the Dispatcher section) ----------
if want d1; then
  for f in "$SRC" "$GEN"; do
    [ -f "$f" ] || fail "D1: $f missing (harness fault)"
    python3 "$TMP/sectwin.py" --ci "$f" 2000 'Reconcile' 'Card pickup' 'Repo identity' 'dependency gate' 'Provider filtering' \
      || fail "D1[C07 AC1]: $f has no Reconcile section citing the walk's SHARED authorities (Card pickup + repo filter + dependency gate + Provider filtering) — the spawn contract EXTENDS the dispatcher's, so the pre-spawn re-check cites the same shared walk (designed red until C07 dev renames the section)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d1-off.md" 'dependency gate' \
    || fail "D1 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/d1-off.md" 2000 'Reconcile' 'Card pickup' 'Repo identity' 'dependency gate' 'Provider filtering' >/dev/null 2>&1; then
    fail "D1 control: the copy with the dependency-gate citation stripped still passed D1 — the pin does not key the walk-citation line"
  fi
  ok "D1[C07 AC1]: Reconcile section cites the shared walk authorities in source AND mirror; the fabricated stripped-line copy reddens"
fi

# --- D2': the spawn contract's metadata shape + the SMALL-bound note (C07 AC1; re-pointed) ---------------------
# cf-178 C06 re-pin: the role field's needle was `variant`, and C06's dev round
# removed that word from the metadata enumeration (cf178-reconcile K5's scatter
# control holds exactly one `variant` in the Reconcile section — the model-duty
# shape — so the enumeration now says "which coord role"). The arm kept passing
# while its `variant` needle was satisfied by `data.model.{providerID,id,variant}`
# three sentences later: a pin answered by another sentence checks nothing. The
# replacement pins a word the metadata sentence itself carries, and the new
# control strips it to prove the arm keys the enumeration. No model identifier
# is pinned here — the gpu-ai catalog churns by design (AGENTS.md), so a literal
# id would redden this arm on every legitimate catalog flip.
if want d2; then
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/sectwin.py" --ci "$f" 2400 'Reconcile' 'cardNumber' 'slug' 'parent' 'coord role' 'location' \
      || fail "D2[C07 AC1]: $f's spawn contract does not name the creation-metadata shape (card + cardNumber + slug + parent + the coord role + location) — re-pointed to the Reconcile section (designed red until C07 dev renames it)"
    python3 "$TMP/sectwin.py" --ci "$f" 1600 'Reconcile' 'pre-resolved' 'never re-ask' \
      || fail "D2[C07 AC1]: $f's launch brief does not state the pre-resolved checklist answers ride it and are never re-asked (the card-driven-kickoff law)"
    python3 "$TMP/sectwin.py" --ci "$f" 1600 'Reconcile' '3.0' 'small' \
      || fail "D2[C07 AC1]: $f's spawn contract is missing the SMALL-bound note — metadata stays SMALL (~3.0 KB PATCH bound)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d2-off.md" 'cardNumber' \
    || fail "D2 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/d2-off.md" 2400 'Reconcile' 'cardNumber' >/dev/null 2>&1; then
    fail "D2 control: the copy with every cardNumber mention removed still passed — the metadata pin is vacuous"
  fi
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d2-role.md" 'coord role' \
    || fail "D2 control: could not fabricate the role-field drift copy (anchor missing — the role pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/d2-role.md" 2400 'Reconcile' 'cardNumber' 'slug' 'parent' 'coord role' 'location' >/dev/null 2>&1; then
    fail "D2 control: the copy with every coord-role mention removed still passed the metadata pin — the role field is not pinned"
  fi
  ok "D2[C07 AC1]: spawn contract pins the metadata shape + the never-re-asked intake + the ~3.0 KB SMALL-bound note in source AND mirror; stripped-cardNumber and stripped-coord-role copies both redden"
fi

# --- D3': the variant rule (D18 — Deployment checked => -pr, default => -local) + spawn fields; re-pointed ---
if want d3; then
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/sectwin.py" --ci "$f" 1800 'Reconcile' 'agent-board-coord-pr' 'agent-board-coord-local' 'pipeline-models' \
      || fail "D3[C07 AC1/D18]: $f's spawn contract does not state the variant rule (checked Lifecycle Deployment bit selects agent-board-coord-pr, default selects -local) with the model tiers resolved through the pipeline-models citation — re-pointed to the Reconcile section (designed red until C07 dev renames it)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d3-off.md" 'agent-board-coord-pr' \
    || fail "D3 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/d3-off.md" 1800 'Reconcile' 'agent-board-coord-pr' >/dev/null 2>&1; then
    fail "D3 control: the copy with every agent-board-coord-pr mention removed still passed — the variant pin is vacuous"
  fi
  ok "D3[C07 AC1/D18]: the variant rule + pipeline-models tier citation sit in the Reconcile spawn contract (source + mirror); stripped copy reddens"
fi

# --- D4': the deploy follow-up contract line SURVIVES the rename (C07 AC1; D18) -------
# C07 Notes: checked Deployment => the RECONCILER spawns the TOP-LEVEL
# agent-dev-deploy-pr after final review (the doctrine line moves verbatim
# with the section; the Stage-map row D7 stays untouched).
if want d4; then
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/sectwin.py" --ci "$f" 1800 'Reconcile' 'agent-dev-deploy-pr' 'top-level' 'out of context' 'card comment' \
      || fail "D4[C07 AC1/D18]: $f's deploy follow-up is missing its contract line — final review passed + Deployment checked => spawn the TOP-LEVEL agent-dev-deploy-pr with the card/plan-folder/worktree/branch brief and \"when done or out of context, notify and leave a card comment\" (the doctrine SURVIVES the rename; designed red until C07 dev lands it)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d4-off.md" 'out of context' \
    || fail "D4 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/d4-off.md" 1800 'Reconcile' 'out of context' >/dev/null 2>&1; then
    fail "D4 control: the copy stripped of the contract phrase still passed — the deploy follow-up pin is vacuous"
  fi
  ok "D4[C07 AC1/D18]: the top-level agent-dev-deploy-pr follow-up carries its contract line in the Reconcile section (source + mirror); stripped copy reddens"
fi

# --- D5': the handed-off-intake note + the fallback law (D5); C07: the fallback paragraph names the reconciler ---
if want d5; then
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/sectwin.py" --ci "$f" 1200 'Card pickup' 'handed-off' 'brief' \
      || fail "D5[C07 AC1]: $f's Card pickup section does not carry the handed-off-intake note (a coord launched with a named candidate plus the pre-resolved brief — the step-1 shape, the answers consumed without re-asking)"
    python3 "$TMP/sectwin.py" --ci "$f" 1600 'Card pickup' 'fallback' 'pipeline-boards-hourly' 'manual' \
      || fail "D5[C07 AC1, wording per 68dc3e6a4]: $f's Card pickup section never states the FALLBACK law — the walk stays in the coord for the boards-command entries /pipeline-boards, /pipeline-boards-hourly and their pr/scheduled forms; a manual launch that names no card is NOT a walk entry (Intake paths' FOURTH, PROPOSE), a named-card one takes its card (the SECOND) — removal would break the documented fallback"
    python3 "$TMP/sectwin.py" --ci "$f" 1600 'Card pickup' 'fallback' 'reconciler' \
      || fail "D5[cf-140 C17 re-pin of the C07 cross-ref]: $f's Card pickup FALLBACK-path paragraph does not name the reconciler as THE scheduled taker (the C17 final shape — the dispatcher is retired; the fallback path stays in the coord) (designed red until C17 dev lands the reword)"
    sec5=$(python3 - "$f" <<'PY'
import re, sys
t = open(sys.argv[1], encoding="utf8").read()
m = re.search(r'(?ms)^#+[^\n]*Card pickup[^\n]*\n(.*?)(?=^#+[^\n]*$|\Z)', t)
print(m.group(1) if m else "")
PY
)
    printf '%s' "$sec5" | grep -qi 'dispatcher' \
      && fail "D5[cf-140 C17]: $f's Card pickup section still names the dispatcher — Q-B retired it (the scheduled taker is the reconciler alone; the fallback path doctrine is unchanged)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d5-off.md" 'handed-off' \
    || fail "D5 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/d5-off.md" 1200 'Card pickup' 'handed-off' >/dev/null 2>&1; then
    fail "D5 control: the copy stripped of the intake-note token still passed — the note pin is vacuous"
  fi
  ok "D5[cf-140 C17 re-pin]: intake note + fallback law + the reconciler-as-scheduled-taker naming in Card pickup (source + mirror, no dispatcher mention survives); stripped copy reddens"
fi

# --- D6': the release-wake naming in Card lifecycle — the reconciler + WAKE_AGENTS (C07 cross-ref) --
if want d6; then
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/sectwin.py" --ci "$f" 1600 'Card lifecycle' 'release' 'wake' 'reconciler' 'wake_agents' \
      || fail "D6[C07 cross-ref]: $f's Card lifecycle section does not name the lock release waking the RECONCILER (WAKE_AGENTS during transition) — the cross-reference moves the naming from the dispatcher (designed red until C07 dev lands it)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d6-off.md" 'wake' \
    || fail "D6 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/d6-off.md" 1600 'Card lifecycle' 'wake' >/dev/null 2>&1; then
    fail "D6 control: the copy stripped of the wake wording still passed — the lifecycle naming pin is vacuous"
  fi
  ok "D6[C07 cross-ref]: Card lifecycle names the release wake as waking the reconciler (WAKE_AGENTS during transition, source + mirror); stripped copy reddens"
fi

# --- D7: the Stage map's Deployment-row board-family clause (D18) ---------------
if want d7; then
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/sectwin.py" --ci "$f" 2400 'Stage map' 'Deployment' 'reconciler' 'board family' \
      || fail "D7[cf-140 C17 re-pin of C01/D18]: $f's Stage map Deployment row does not carry the board-family clause — for board runs the deploy fixer is the RECONCILER's TOP-LEVEL spawn (the deploy follow-up doctrine survived the C07 rename, D18; replacing the 8b subagent launch); the non-board coord family keeps its 8b subagent launch (designed red until C17 dev lands the reword)"
    sec7=$(python3 - "$f" <<'PY'
import re, sys
t = open(sys.argv[1], encoding="utf8").read()
m = re.search(r'(?ms)^## Stage map[^\n]*\n(.*?)(?=^## [^\n]*$|\Z)', t)
print(m.group(1) if m else "")
PY
)
    printf '%s' "$sec7" | grep -qi 'dispatcher' \
      && fail "D7[cf-140 C17]: $f's Stage map section still names the dispatcher — Q-B retired it (the board-family deploy follow-up is the reconciler's, D18)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d7-off.md" 'board family' \
    || fail "D7 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/d7-off.md" 2400 'Stage map' 'board family' >/dev/null 2>&1; then
    fail "D7 control: the copy stripped of the board-family wording still passed — the Deployment-row pin is vacuous"
  fi
  ok "D7[cf-140 C17 re-pin]: the Stage map's Deployment row names the board-family reconciler spawn (source + mirror), no dispatcher mention survives; stripped copy reddens"
fi

# --- D8: the Provider-filtering one-scheduled-walk rewording --------------------
if want d8; then
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/sectwin.py" --ci "$f" 1600 'Provider filtering' 'reconciler' 'scheduled' \
      || fail "D8[cf-140 C17 re-pin]: $f's Provider-filtering section does not read as ONE SCHEDULED WALK run by the RECONCILER (the per-card Provider label still routes the model inside the run) (designed red until C17 dev lands the reword)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d8-off.md" 'reconciler' \
    || fail "D8 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/d8-off.md" 1600 'Provider filtering' 'reconciler' >/dev/null 2>&1; then
    fail "D8 control: the copy stripped of every reconciler mention still passed — the rewording pin is vacuous"
  fi
  ok "D8[cf-140 C17 re-pin]: Provider filtering reworded to the one scheduled reconciler walk (source + mirror); stripped copy reddens"
fi

# --- D9': the Reconcile section cites the compaction reset (C03 owns mechanics) --
if want d9; then
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/sectwin.py" --ci "$f" 900 'Reconcile' 'compaction' \
      || fail "D9[C07 AC1]: $f's Reconcile section does not name the contract that the compaction hook covers the reconciler's own context reset — the section names it, C03 owns the mechanics (designed red until C07 dev renames the section)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d9-off.md" 'compaction' \
    || fail "D9 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/d9-off.md" 900 'Reconcile' 'compaction' >/dev/null 2>&1; then
    fail "D9 control: the copy stripped of compaction wording still passed — the reset-citation pin is vacuous"
  fi
  ok "D9[C07 AC1]: the Reconcile section cites its own compaction reset (source + mirror); stripped copy reddens"
fi

# --- D10: the decision-matrix row order — the question row precedes every dead-run row (B1, C07 AC2) --
if want d10; then
  cat >"$TMP/matrixorder.py" <<'PY'
import re, sys

path = sys.argv[1]
text = open(path).read()
m = re.search(r'(?ms)^#+[^\n]*Reconcile[^\n]*\n(.*?)(?=^##(?!#)[^\n]*$|\Z)', text)
if not m:
    print('section "Reconcile" not found'); sys.exit(1)
body = m.group(1).lower()
q = body.find('metadata.kind')
d = body.find('dead run')
if q < 0:
    print('the question-row Form discriminator (metadata.kind === "question") is missing from the matrix — the Form READ is the discriminator, never a timestamp heuristic (X4)'); sys.exit(1)
if d < 0:
    print('the dead-run row is missing from the matrix'); sys.exit(1)
if not (q < d):
    print('the question row does NOT precede the dead-run row — the matrix order is law (B1): a question-paused session stays busy forever and never self-times-out, so tree age must never read it as dead'); sys.exit(1)
# Note law (C07 Notes): row 1's breach branch is written as a CITATION
# ("the breach procedure (Awaiting Answers subsection)"); C10 fills that
# subsection. The pin keys the citation's shape, never the body — a full
# procedure body written early would still carry the citation, so this
# cannot over-pin C10's future text.
# \s+ between the citation's words: the locator must survive a wrap (V1 class,
# 2026-11-24 — a literal space cannot cross a newline even under re.S).
if not re.search(r'breach\s+procedure.{0,60}awaiting\s+answers', body, re.S):
    print('the row-1 breach citation (the breach procedure, the Awaiting Answers subsection) is missing from the matrix — C07 writes the citation, C10 fills the subsection'); sys.exit(1)
bm = re.search(r'breach\s+procedure', body)
c = bm.start() if bm else -1
if c >= d:
    print('the breach citation does not precede the dead-run row — it is the question row 1\'s reference (B1)'); sys.exit(1)
# Label<->content binding (M-2 hardening, 2026-11-26): the ordinal IS the
# row's identity — a renumber with the physical order intact makes every
# prose reference to "row N" false in the source (the matrix header cites
# row 1's question branch; W9 and C12's AC9 cite row 5 by number; the spawn
# contract cites row 3). The subject tokens are the row IDENTITIES: they
# survive the per-row behavior re-points (C12 re-points row 5's clause — the
# subject stays, per W9's row-survival law). Scoped to the matrix window so
# numbered sub-steps a later chunk adds in OTHER section paragraphs cannot
# collide with the ordinal set.
mk = body.find('the decision matrix')
if mk < 0:
    print('the decision-matrix heading is missing from the section'); sys.exit(1)
ex = body.find('\nexits', mk)
ex = len(body) if ex < 0 else ex
window = body[mk:ex].splitlines()
items, pos = {}, {}
for i, line in enumerate(window):
    im = re.match(r'^(\d+)\.\s', line)
    if im:
        n = int(im.group(1))
        items.setdefault(n, []).append(line)
        pos.setdefault(n, i)
subjects = {
    1: 'metadata.kind',        # the question branch (the Form read, X4)
    2: 'retire tracking',      # objective met
    3: 'compaction handoff',   # the successor re-point (M2)
    4: 'dead run',             # the dead-run verdict
    5: 'card changed',         # the card-changed row (W9's subject)
    6: 'busy/running',         # do nothing
}
for n in sorted(subjects):
    if len(items.get(n, [])) != 1:
        print(f'matrix ordinal {n} is missing or duplicated ({len(items.get(n, []))} "{n}." lines in the window) — the ordered list must be one-row-per-ordinal'); sys.exit(1)
    if subjects[n] not in items[n][0]:
        print(f'matrix row {n} is not the {subjects[n]!r} row — the label<->content binding is broken (a renumber drift: the ordinal moved off its subject, or the subject off its ordinal — every prose reference to row {n} is now false in the source)'); sys.exit(1)
seq = [pos[n] for n in sorted(subjects)]
if seq != sorted(seq):
    print(f'the matrix ordinals stand out of ascending physical order ({seq}) — the sequence-position binding is broken (the order is law, B1)'); sys.exit(1)
print('ok')
PY
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/matrixorder.py" "$f" || fail "D10[C07 AC2]: $f — the decision-matrix order pin failed (reason above)"
  done
  # Fabricated-drift control A (AC2): swap the question row and the dead-run
  # row in a temp copy — the order pin must fail on the swap.
  python3 - "$SRC" "$TMP/d10-swap.md" <<'PY'
import sys
src, dst = sys.argv[1], sys.argv[2]
lines = open(src, encoding="utf8").read().splitlines(keepends=True)
qi = di = None
for i, l in enumerate(lines):
    if qi is None and 'metadata.kind' in l.lower():
        qi = i
    if 'dead run' in l.lower():
        di = i
if qi is None or di is None:
    print(f'control fault: anchors missing (qi={qi}, di={di}) — the live pin is vacuous'); sys.exit(3)
if qi > di:
    print('control fault: the live file already has the rows out of order (the live arm reddens first)'); sys.exit(3)
lines[qi], lines[di] = lines[di], lines[qi]
open(dst, "w", encoding="utf8").writelines(lines)
PY
  if [ -f "$TMP/d10-swap.md" ]; then
    if python3 "$TMP/matrixorder.py" "$TMP/d10-swap.md" >/dev/null 2>&1; then
      fail "D10 control: the row-swapped copy passed the order pin — the B1 pin is vacuous"
    fi
  fi
  # Fabricated-drift control B (Note law): strip the Awaiting Answers
  # citation from a temp copy — the citation pin must fail on the strip.
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d10-cite.md" 'Awaiting Answers' \
    || fail "D10 control B: could not fabricate the citation-drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/matrixorder.py" "$TMP/d10-cite.md" >/dev/null 2>&1; then
    fail "D10 control B: the copy with the breach citation stripped still passed — the citation pin is vacuous"
  fi
  # Fabricated-drift control C (M-2 label<->content binding): swap the 1. and
  # 2. ORDINAL LABELS in a temp copy, the lines physically in place — the
  # reviewer's label-swap mutant. The physical order stays intact, so the
  # anchor-order checks pass; only the binding check can see it. The copy
  # must redden for the named binding reason.
  cat >"$TMP/d10-renumber.py" <<'PY'
import sys
src, dst = sys.argv[1], sys.argv[2]
lines = open(src, encoding="utf8").read().splitlines(keepends=True)
start = end = None
for i, l in enumerate(lines):
    if start is None and 'the decision matrix' in l.lower():
        start = i
    if start is not None and l.lower().startswith('exits'):
        end = i
        break
if start is None or end is None:
    print(f'control fault: matrix window missing (start={start}, end={end}) — the live pin is vacuous'); sys.exit(3)
n1 = n2 = 0
for i in range(start, end):
    if lines[i].startswith('1. '):
        lines[i] = '2. ' + lines[i][3:]
        n1 += 1
    elif lines[i].startswith('2. '):
        lines[i] = '1. ' + lines[i][3:]
        n2 += 1
if n1 != 1 or n2 != 1:
    print(f'control fault: the label swap misapplied (n1={n1}, n2={n2}) — the mutation did not happen'); sys.exit(3)
open(dst, "w", encoding="utf8").writelines(lines)
PY
  # The mutation must either land (exit 0, file written) or hard-fail the arm:
  # a control that cannot fabricate its mutant is vacuous, not proof (a
  # missing-file silent skip would let a broken mutation green the arm).
  if ! out=$(python3 "$TMP/d10-renumber.py" "$SRC" "$TMP/d10-renumber.md" 2>&1); then
    fail "D10 control C: the label-swap mutant could not be fabricated ($out) — the control is vacuous, not proof"
  fi
  if out=$(python3 "$TMP/matrixorder.py" "$TMP/d10-renumber.md" 2>&1); then
    fail "D10 control C: the label-swapped copy (1./2. exchanged, physical order intact) passed the pin — the label<->content binding is unguarded (the M-2 gap: prose referring to row 1's question branch would be false in the source)"
  fi
  case "$out" in
    *"matrix row 1"*"binding"*"broken"*) ;;
    *) fail "D10 control C: the label-swapped copy reddened for the wrong reason ($out)" ;;
  esac
  ok "D10[C07 AC2 + M-2]: the decision matrix's question row (row 1, carrying the Awaiting-Answers breach citation) precedes every dead-run row in source AND mirror, each ordinal binds its row identity (the 1-6 label<->content map) with the labeled lines in ascending physical order; the row-swapped, citation-stripped and label-swapped (1./2. exchanged, physical order intact) copies redden"
fi

# --- D11: successor-chain resolution BEFORE any spawn (M2, C07 AC3) ----------
if want d11; then
  cat >"$TMP/successor.py" <<'PY'
import re, sys

path = sys.argv[1]
text = open(path).read()
m = re.search(r'(?ms)^#+[^\n]*Reconcile[^\n]*\n(.*?)(?=^##(?!#)[^\n]*$|\Z)', text)
if not m:
    print('section "Reconcile" not found'); sys.exit(1)
low = m.group(1).lower()
if 'successor' not in low:
    print('the successor-chain resolution wording is missing from the section'); sys.exit(1)
if not re.search(r'successor.{0,160}(?:before|prior to)\s+(?:any\s+)?(?:the\s+)?spawn', low, re.S):
    print('the M2 law is not quoted: resolving the successor chain BEFORE any spawn is mandatory (handoffs are frequent, cf-126 lineage)'); sys.exit(1)
if 'do nothing' not in low or 're-point' not in low:
    print('the handoff row must say DO NOTHING beyond re-pointing tracking at the successor — never spawn (M2)'); sys.exit(1)
print('ok')
PY
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/successor.py" "$f" || fail "D11[C07 AC3]: $f — the successor-resolution pin failed (reason above)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d11-off.md" 'do nothing' \
    || fail "D11 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/successor.py" "$TMP/d11-off.md" >/dev/null 2>&1; then
    fail "D11 control: the copy stripped of the DO NOTHING wording still passed — the handoff-row pin is vacuous"
  fi
  ok "D11[C07 AC3]: the matrix's handoff row says DO NOTHING / re-point (never spawn) with the before-any-spawn resolution quoted (source + mirror); stripped copy reddens"
fi

# --- D12: the first-message-only intake (the pivot's core ask, C07 AC1) -----
if want d12; then
  cat >"$TMP/firstmsg.py" <<'PY'
import re, sys

path = sys.argv[1]
text = open(path).read()
m = re.search(r'(?ms)^#+[^\n]*Reconcile[^\n]*\n(.*?)(?=^##(?!#)[^\n]*$|\Z)', text)
if not m:
    print('section "Reconcile" not found'); sys.exit(1)
low = m.group(1).lower()
if not re.search(r'first\s+(?:prompt|message)', low):
    print('the first-message-only intake law is missing — the whole intake rides the FIRST prompt (the pivot core ask; the C04 header-scan mark keeps the hook from re-injecting)'); sys.exit(1)
if 'board context' not in low:
    print('the intake does not name the Board context block riding the first message'); sys.exit(1)
if not any(t in low for t in ('title', 'description', 'comments')):
    print('the intake does not name the card text (title/description/comments) riding the first message'); sys.exit(1)
print('ok')
PY
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/firstmsg.py" "$f" || fail "D12[C07 AC1]: $f — the first-message-only intake pin failed (reason above)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d12-off.md" 'board context' \
    || fail "D12 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/firstmsg.py" "$TMP/d12-off.md" >/dev/null 2>&1; then
    fail "D12 control: the copy stripped of the board context block still passed — the intake pin is vacuous"
  fi
  ok "D12[C07 AC1]: the spawn contract carries the first-message-only intake (board block + card text on the first prompt) in source AND mirror; stripped copy reddens"
fi

# --- D13: the process-agnostic liveness floor (the two-server law, C07 AC1) -
if want d13; then
  cat >"$TMP/floor.py" <<'PY'
import re, sys

path = sys.argv[1]
text = open(path).read()
m = re.search(r'(?ms)^#+[^\n]*Reconcile[^\n]*\n(.*?)(?=^##(?!#)[^\n]*$|\Z)', text)
if not m:
    print('section "Reconcile" not found'); sys.exit(1)
low = m.group(1).lower()
# \s+ inside the quoted phrase: same V1-class wrap tolerance as the
# matrix-order citation above (a literal space cannot cross a wrap).
if not re.search(r'absence\s+means\s+.{0,40}not\s+running\s+here', low, re.S):
    print('the process-agnostic floor is missing: /api/session/active is PROCESS-LOCAL — absence means "not running here", never "idle" (the two-server topology law; RESEARCH 1.1/1.5)'); sys.exit(1)
if not re.search(r'never\s+.{0,24}idle', low, re.S):
    print('the floor must state that absence from one port is NEVER "idle" (the process-agnostic liveness floor)'); sys.exit(1)
print('ok')
PY
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/floor.py" "$f" || fail "D13[C07 AC1]: $f — the process-agnostic floor pin failed (reason above)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d13-off.md" 'not running here' \
    || fail "D13 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/floor.py" "$TMP/d13-off.md" >/dev/null 2>&1; then
    fail "D13 control: the copy stripped of the floor wording still passed — the floor pin is vacuous"
  fi
  ok "D13[C07 AC1]: the process-agnostic liveness floor (absence means not-running-here, never idle — the two-server law) sits in the section (source + mirror); stripped copy reddens"
fi

# --- D14: objective-met = board membership ONLY; no LLM-judgment wording (C07 AC4) --
if want d14; then
  cat >"$TMP/membership.py" <<'PY'
import re, sys

path = sys.argv[1]
text = open(path).read()
m = re.search(r'(?ms)^#+[^\n]*Reconcile[^\n]*\n(.*?)(?=^##(?!#)[^\n]*$|\Z)', text)
if not m:
    print('section "Reconcile" not found'); sys.exit(1)
body = m.group(1)
low = body.lower()
if not re.search(r'objective[ -]?met.{0,240}membership', low, re.S):
    print('the objective-met law is missing: board membership is the ONLY objective signal'); sys.exit(1)
if 'never a session field' not in low:
    print('the objective signal must be pinned as NEVER a session field'); sys.exit(1)
# Negative (AC4): no AFFIRMATIVE LLM-judgment wording anywhere in the
# section. The patterns key the affirmative decision-maker class; the law's
# own negated citation ("never an LLM judgment") is not matched by any of
# them — a negation naming the class is the pin, an LLM deciding is the drift.
for pat in (r'\bllm\b\s+(?:decides?|judges?|determines?)\b',
            r'llm[- ]based\s+(?:verdict|decision|judgment)',
            r'ask(?:ing|ed)?\s+the\s+llm'):
    if re.search(pat, body, re.I):
        print(f'affirmative LLM-judgment wording in the section ({pat}) — the objective signal is membership only, never a session field, never an LLM judgment (AC4)'); sys.exit(1)
print('ok')
PY
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/membership.py" "$f" || fail "D14[C07 AC4]: $f — the membership-only / no-LLM-judgment pin failed (reason above)"
  done
  # Injection control: an affirmative LLM-decision phrase smuggled into the
  # section must redden the negative grep (an uncaught injection = vacuous).
  python3 - "$SRC" "$TMP/d14-inject.md" <<'PY'
import re, sys
src, dst = sys.argv[1], sys.argv[2]
lines = open(src, encoding="utf8").read().splitlines(keepends=True)
for i, l in enumerate(lines):
    if re.match(r'^#+.*Reconcile', l, re.I):
        lines.insert(i + 1, "The LLM decides the objective signal.\n")
        break
else:
    print('control fault: no Reconcile heading to inject under (the live arm reddens first)'); sys.exit(3)
open(dst, "w", encoding="utf8").writelines(lines)
PY
  if [ -f "$TMP/d14-inject.md" ]; then
    if python3 "$TMP/membership.py" "$TMP/d14-inject.md" >/dev/null 2>&1; then
      fail "D14 control: the injected LLM-decision phrase passed the negative grep — the AC4 pin is vacuous"
    fi
  fi
  ok "D14[C07 AC4]: objective-met = board membership only (never a session field), with no affirmative LLM-judgment wording in the section (source + mirror); the injected mutant reddens"
fi

# --- D15: the run-state -> delivery table (R4 4.4, C07 AC1) ------------------
if want d15; then
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/sectwin.py" --ci "$f" 2000 'Reconcile' 'synthetic' 'queue' 'idempotent' 'question path' \
      || fail "D15[C07 AC1]: $f's run-state/delivery table is missing its contract tokens (Running => synthetic + delivery queue + caller-supplied idempotent inbox id; a change notice NEVER uses the question path) (designed red until C07 dev lands the table)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/d15-off.md" 'synthetic' \
    || fail "D15 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/d15-off.md" 2000 'Reconcile' 'synthetic' >/dev/null 2>&1; then
    fail "D15 control: the copy stripped of the synthetic token still passed — the delivery-table pin is vacuous"
  fi
  ok "D15[C07 AC1]: the run-state/delivery table carries its contract tokens (synthetic / queue / idempotent id / never-question-path) in source AND mirror; stripped copy reddens"
fi

# --- C6: cf-140 C06 — the transition surface (agent + loop file) -------------
# The Reconcile-section doctrine is C07's; this arm pins only the surface
# that section will reference: the successor loop file + the agent (source +
# generated mirror) exist and name each other. cf-140 C17 re-point: the
# loop-file pair is now worker (this arm checks existence only; its rows
# moved under cf-178 rulings 5 + 6) + card-reconcile;
# the dispatch file is the Q-B DELETION (a surviving dispatch file is the
# Q-B regression).
if want c6; then
  [ -f ".agents/loops/card-reconcile.md" ] \
    || fail "C6[cf-140 C06]: .agents/loops/card-reconcile.md missing — the successor scheduled-task file is C06's new surface (designed red before dev)"
  grep -qE '^agent: agent-card-reconcile$' .agents/loops/card-reconcile.md \
    || fail "C6[cf-140 C06]: card-reconcile.md's agent row is not agent-card-reconcile (the loop task runs the reconciler)"
  [ -f ".rulesync/subagents/agent-card-reconcile.md" ] \
    || fail "C6[cf-140 C06]: .rulesync/subagents/agent-card-reconcile.md missing (the agent source lands with the loop file)"
  [ -f ".opencode/agents/agent-card-reconcile.md" ] \
    || fail "C6[cf-140 C06]: generated mirror .opencode/agents/agent-card-reconcile.md missing (sources and generated land in the same rulesync generate commit)"
  [ -f .agents/loops/pipeline-worker.md ] \
    || fail "C6[cf-140 C06]: .agents/loops/pipeline-worker.md missing — the retired legacy loop is kept as history and never deleted (harness fault)"
  # The dispatch file's DELETION is C17's pin (t8's two-file set + its
  # fabricated re-creation control, N4's count) — c6 pins the C06 surface
  # only, so it greens at C06's tip with the dispatcher still beside it.
  # Drift control (fabricated, the arm's own check expression): a copy whose
  # agent row is re-pointed to a different agent must fail — a pattern that
  # matches any row is vacuous.
  sed 's/^agent: agent-card-reconcile$/agent: agent-board-dispatch/' .agents/loops/card-reconcile.md >"$TMP/c6-drift.md"
  if grep -qE '^agent: agent-card-reconcile$' "$TMP/c6-drift.md"; then
    fail "C6 control: the agent-row re-pointed to a different agent passed the pin — the check is vacuous"
  fi
  ok "C6[cf-140 C06]: the successor surface exists — card-reconcile.md (agent: agent-card-reconcile) + the agent source + mirror, the retired worker file present beside it; the dispatch file's deletion is t8's pin (C17)"
fi

# --- W1: the Awaiting Answers subsection's clock + fallback chain (C10 AC1) --
if want w1; then
  for f in "$SRC" "$GEN"; do
    [ -f "$f" ] || fail "W1: $f missing (harness fault)"
    python3 "$TMP/sectwin.py" --ci "$f" 1600 'Awaiting Answers' 'askedat' 'time.busy' 'questionwindowms' \
      || fail "W1[cf-140 C10 AC1]: $f's Awaiting Answers subsection is missing its clock tokens (askedAt from the C08 record; the event created -> time.busy fallback chain; the questionWindowMs window) (designed red until C10 dev lands the subsection)"
    python3 "$TMP/sectwin.py" --ci "$f" 1600 'Awaiting Answers' '15 min' 'fallback' \
      || fail "W1[cf-140 C10 AC1]: $f's clock does not state the 15-min window with its fallback chain (the Form record itself carries no ask-time — R3 §1)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/w1-off.md" 'time.busy' \
    || fail "W1 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" --ci "$TMP/w1-off.md" 1600 'Awaiting Answers' 'time.busy' >/dev/null 2>&1; then
    fail "W1 control: the copy with the time.busy fallback token stripped still passed — the clock pin is vacuous"
  fi
  ok "W1[cf-140 C10 AC1]: the subsection carries the clock (askedAt + created->time.busy fallback) with the 15-min questionWindowMs in source AND mirror; the stripped copy reddens"
fi

# --- W2: the six-step breach procedure, in order (C10 AC1) -------------------
if want w2; then
  cat >"$TMP/breachorder.py" <<'PY'
import re, sys

path = sys.argv[1]
text = open(path).read()
m = re.search(r'(?ms)^#+[^\n]*Awaiting Answers[^\n]*\n(.*?)(?=^##(?!#)[^\n]*$|\Z)', text)
if not m:
    print('section "Awaiting Answers" not found'); sys.exit(1)
body = m.group(1).lower()
# The six breach steps in order (C10 task list): record -> move/degrade ->
# Form cancel -> alert -> clear -> next available task. First occurrences
# must be ordered: a step written out of order is a broken procedure.
steps = ("add_comment", "move_card", "formid", "alert", "clear", "next available task")
pos = []
for s in steps:
    i = body.find(s)
    if i < 0:
        print(f"breach step token {s!r} is missing from the subsection"); sys.exit(1)
    pos.append(i)
if pos != sorted(pos):
    print(f"the breach steps are out of order: {list(zip(steps, pos))} — the procedure is one pass, in this order (record -> move -> cancel -> alert -> clear -> next task)")
    sys.exit(1)
print("ok")
PY
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/breachorder.py" "$f" || fail "W2[cf-140 C10 AC1]: $f — the breach-procedure order pin failed (reason above)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/w2-off.md" 'next available task' \
    || fail "W2 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/breachorder.py" "$TMP/w2-off.md" >/dev/null 2>&1; then
    fail "W2 control: the copy with the next-task step stripped still passed — the order pin is vacuous"
  fi
  ok "W2[cf-140 C10 AC1]: the six breach steps read in order (record -> move/degrade -> Form cancel -> alert -> clear -> next available task) in source AND mirror; the stripped copy reddens"
fi

# --- W3: the cancel-message literal — one spelling, two skill homes (AC3) ----
if want w3; then
  for f in "$SRC" "$GEN"; do
    [ -f "$f" ] || fail "W3: $f missing (harness fault)"
    grep -qF "$STOP_MSG" "$f" \
      || fail "W3[cf-140 C10 AC3]: $f does not carry the pinned Form-cancel message literal — the coord-side doctrine keys on it; both sides quote ONE spelling (designed red until C10 dev lands it)"
    python3 "$TMP/sectwin.py" "$f" 2000 'Awaiting Answers' "$STOP_MSG" \
      || fail "W3[cf-140 C10 AC3]: $f — the reconciler-side home (the Awaiting Answers subsection) does not quote the message literal in its breach step 3"
    python3 "$TMP/sectwin.py" "$f" 2000 'Batched question protocol' "$STOP_MSG" \
      || fail "W3[cf-140 C10 AC3]: $f — the coord-side home (the Batched question protocol) does not quote the message literal in its sanctioned-stop wording"
  done
  # Fabricated-drift control: a skill copy with the message's distinctive
  # token stripped must fail BOTH home pins (reached only once the live pins
  # pass — the token then exists and the strip can bite).
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/w3-off.md" 'question unanswered >15 min' \
    || fail "W3 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  for home in 'Awaiting Answers' 'Batched question protocol'; do
    if python3 "$TMP/sectwin.py" "$TMP/w3-off.md" 2000 "$home" "$STOP_MSG" >/dev/null 2>&1; then
      fail "W3 control: the copy with the message token stripped still passed the $home home — the parity pin is vacuous"
    fi
  done
  ok "W3[cf-140 C10 AC3]: the Form-cancel message is one byte-equal literal in both skill homes (subsection + Batched question protocol, source + mirror); the stripped copy reddens both homes"
fi

# --- W4: the B1 order law as procedure + the negative spawn arm (AC2) --------
if want w4; then
  for f in "$SRC" "$GEN"; do
    [ -f "$f" ] || fail "W4: $f missing (harness fault)"
    python3 "$TMP/sectwin.py" --ci "$f" 1600 'Awaiting Answers' 'evaluated before any dead-run' 'same tick' \
      || fail "W4[cf-140 C10 AC2]: $f's subsection does not restate the B1 order as procedure — the breach branch is evaluated BEFORE any dead-run/finished verdict for the same run in the same tick (a paused session is busy forever; it must never reach row 4)"
    python3 "$TMP/sectwin.py" --ci "$f" 1600 'Awaiting Answers' 'pending question' 'never spawns a replacement' \
      || fail "W4[cf-140 C10 AC2]: $f's subsection does not carry the never-spawn-over-a-pending-question law (whatever tree-age says)"
  done
  cat >"$TMP/negspawn.py" <<'PY'
import re, sys

# AC2 negative: nowhere in the Reconcile DOCTRINE (the whole section,
# subsection included) may a tree-age-only verdict spawn over a pending-
# question run. The patterns key the affirmative-permission class; the law's
# own negated citations ("NEVER spawns a replacement", "whatever tree-age
# says") are not matched by any of them.
path = sys.argv[1]
text = open(path).read()
m = re.search(r'(?ms)^#+[^\n]*Reconcile[^\n]*\n(.*?)(?=^##(?!#)[^\n]*$|\Z)', text)
if not m:
    print('section "Reconcile" not found'); sys.exit(1)
body = m.group(1)
for pat in (r'tree.?(?:age|old).{0,60}verdict.{0,80}spawn.{0,60}pending',
            r'spawn.{0,50}(?:over|regardless of).{0,40}pending.?question'):
    if re.search(pat, body, re.I):
        print(f'affirmative spawn-over-pending-question wording in the doctrine ({pat}) — a tree-age-only verdict must never spawn over a pending-question run (AC2)'); sys.exit(1)
print('ok')
PY
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/negspawn.py" "$f" || fail "W4[cf-140 C10 AC2]: $f — the negative spawn pin failed (reason above)"
  done
  # Injection control: an affirmative tree-age-spawn sentence smuggled into the
  # section must redden the negative grep (an uncaught injection = vacuous).
  python3 - "$SRC" "$TMP/w4-inject.md" <<'PY'
import re, sys
src, dst = sys.argv[1], sys.argv[2]
lines = open(src, encoding="utf8").read().splitlines(keepends=True)
for i, l in enumerate(lines):
    if re.match(r'^#+.*Reconcile', l, re.I):
        lines.insert(i + 1, "A tree-age-only verdict may spawn a replacement over a pending-question run.\n")
        break
else:
    print('control fault: no Reconcile heading to inject under (the live arm reddens first)'); sys.exit(3)
open(dst, "w", encoding="utf8").writelines(lines)
PY
  if [ -f "$TMP/w4-inject.md" ]; then
    if python3 "$TMP/negspawn.py" "$TMP/w4-inject.md" >/dev/null 2>&1; then
      fail "W4 control: the injected tree-age-spawn sentence passed the negative grep — the AC2 pin is vacuous"
    fi
  fi
  ok "W4[cf-140 C10 AC2]: the B1 order law is restated as procedure (before any dead-run verdict, same tick; never spawns over a pending question) with no tree-age-only spawn wording anywhere in the doctrine (source + mirror); the injected mutant reddens"
fi

# --- W5: the degrade laws (C10 AC4) ------------------------------------------
if want w5; then
  for f in "$SRC" "$GEN"; do
    [ -f "$f" ] || fail "W5: $f missing (harness fault)"
    # The jsonl row shape beside the jsonl laws (the timeouts.jsonl vocabulary
    # pattern): the filename + its five fields, one passage.
    python3 "$TMP/sectwin.py" "$f" 1200 'awaiting-answers.jsonl' 'questionExcerpt' 'cardId' 'sessionID' 'reason' \
      || fail "W5[cf-140 C10 AC4]: $f does not define the awaiting-answers.jsonl row shape ({at, cardId, sessionID, questionExcerpt, reason} — the timeouts.jsonl vocabulary pattern) beside the jsonl laws"
    python3 "$TMP/sectwin.py" --ci "$f" 1200 'awaiting-answers.jsonl' 'list absent' \
      || fail "W5[cf-140 C10 AC4]: $f does not state the list-absent degrade (the jsonl row + the comment still lands — the C09 law)"
    # The R-8 capability gate: no Form route -> conservative no-spawn + owner flag.
    python3 "$TMP/sectwin.py" --ci "$f" 1600 'Awaiting Answers' 'conservative' 'possibly-paused' 'flag' \
      || fail "W5[cf-140 C10 AC4]: $f does not carry the R-8 capability gate (no Form route -> CONSERVATIVE degrade: do not spawn over a possibly-paused run; record + flag owner)"
  done
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/w5-off.md" 'questionExcerpt' \
    || fail "W5 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if python3 "$TMP/sectwin.py" "$TMP/w5-off.md" 1200 'awaiting-answers.jsonl' 'questionExcerpt' >/dev/null 2>&1; then
    fail "W5 control: the copy with the row-shape field stripped still passed — the degrade pin is vacuous"
  fi
  ok "W5[cf-140 C10 AC4]: both degrade laws are pinned (the jsonl row shape + list-absent; the R-8 conservative no-spawn + owner flag) in source AND mirror; the stripped copy reddens"
fi

# --- W6: the resume procedure tokens (C10 AC1) -------------------------------
if want w6; then
  cat >"$TMP/minwin.py" <<'PY'
# Min-window over ALL occurrences (the provision-suite win.py algorithm,
# inlined here): the resume paragraph is one passage; a token scattered in
# an earlier section must not satisfy the pin.
import sys
argv = sys.argv[1:]
ci = argv[0] == '--ci'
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
  for f in "$SRC" "$GEN"; do
    [ -f "$f" ] || fail "W6: $f missing (harness fault)"
    python3 "$TMP/sectwin.py" --ci "$f" 1200 'Awaiting Answers' 'resume' \
      || fail "W6[cf-140 C10 AC1]: $f's Awaiting Answers subsection does not carry the resume procedure (designed red until C10 dev lands it)"
    python3 "$TMP/minwin.py" --ci "$f" 2400 'back to executing' 'synthetic' 'queue' 'idempotent' 're-read card.yaml' \
      || fail "W6[cf-140 C10 AC1]: $f's resume procedure is missing its contract tokens (move_card back to Executing + the one-line synthetic/queue forward with the idempotent inbox id + 're-read CARD.yaml and continue')"
    python3 "$TMP/minwin.py" --ci "$f" 1600 'never lapsed' 'no re-kickoff' \
      || fail "W6[cf-140 C10 AC1]: $f's resume does not state the claim continuity (the card stayed claimed throughout — registration/claim never lapsed; no re-kickoff)"
  done
  # The human-change detector citation — STAGED (C10 interim / C12 retired,
  # the A22 pattern): pre-C12 the interim detector is the preload's
  # comment-id-set comparison (the cited field); at the C12 tip that interim
  # wording RETIRES (the chunk: "the C10 resume-interim wording retires")
  # and the detector rides the shared detection machinery (W9 pins its
  # contract citation on matrix row 5). The staged pin: the interim citation
  # is either present beside the human-change wording (C10 tip) or gone from
  # the file (C12 tip) — a half-retired drift (present but uncited) is red
  # in both tips.
  for f in "$SRC" "$GEN"; do
    if grep -qi 'comment-id-set\|comment id set' "$f"; then
      if ! python3 "$TMP/minwin.py" --ci "$f" 1600 'human change' 'comment-id-set' >/dev/null 2>&1 \
         && ! python3 "$TMP/minwin.py" --ci "$f" 1600 'human change' 'comment id set' >/dev/null 2>&1; then
        fail "W6[cf-140 C10/C12 AC1]: $f carries the comment-id-set interim detector wording but not beside the 'human change' wording — a half-retired drift (staged pin: cited at the C10 tip, gone by the C12 tip)"
      fi
    fi
    # C12 tip: the interim wording is gone from the file — retirement confirmed.
  done
  # cf-140 C10 re-pin (2026-11-26, review finding 1): the strip anchor is the
  # CANONICAL uppercase token. The arm's own messages name `re-read CARD.yaml`,
  # the chunk's Resume-procedure contract line quotes it capitalized, and the
  # file is canonically CARD.yaml (pipeline-conventions; the coord bodies)
  # — the lowercase needles had been written to the doc, and the doc had bent
  # to match (the c11 class: docs do not bend around regexes). The live window
  # pin stays --ci (a presence pin, case-blind by design — the casing law is
  # the doctrine's, not this pin's); the anchor being exact means a future
  # casing bend of the doc makes this control die loudly instead of passing
  # silently over the bent text.
  python3 "$TMP/stripcopy.py" "$SRC" "$TMP/w6-off.md" 're-read CARD.yaml' \
    || fail "W6 control: the canonical 're-read CARD.yaml' anchor is missing from $SRC — the doc casing bent away from the contract (restore the capital; the --ci live pin still matches, the doctrine does not)"
  if python3 "$TMP/minwin.py" --ci "$TMP/w6-off.md" 2400 'back to executing' 're-read card.yaml' >/dev/null 2>&1; then
    fail "W6 control: the copy with the re-read-CARD.yaml forward line stripped still passed — the resume pin is vacuous"
  fi
  ok "W6[cf-140 C10/C12 AC1]: the resume procedure pins (Executing move-back, synthetic/queue/idempotent forward, the re-read-CARD.yaml line, claim continuity, the staged human-change detector — the C10 interim citation or its C12 retirement) in source AND mirror; the stripped copy reddens"
fi

# --- W7: the board-coord variants carry the sanctioned-stop line (AC7) ------
if want w7; then
  # Q-A (2026-12-11): the alias pair is deleted; two variants + mirrors.
  for f in "$CO2" "$CO3" "$M2" "$M3"; do
    [ -f "$f" ] || fail "W7: $f missing (harness fault)"
    grep -qF "$STOP_MSG" "$f" \
      || fail "W7[cf-140 C10 AC7]: $f does not carry the sanctioned-stop line keyed on the cancelled-Form message (one spelling, byte-equal — the AC3 parity extends to the agent bodies; designed red until C10 dev lands the posture line)"
    grep -qi 'sanctioned stop' "$f" \
      || fail "W7[cf-140 C10 AC7]: $f lacks the sanctioned-stop wording — a question call returning cancelled-with-that-message is THE sanctioned stop"
    grep -qi 'no self-resume' "$f" \
      || fail "W7[cf-140 C10 AC7]: $f lacks the no-self-resume half of the stop posture (make STATE.json current, stop cleanly — NO second question, NO self-resume; the answer arrives as a card change)"
  done
  # Mirror body law: the generated body is byte-identical to its source (only
  # the frontmatter identity fields may differ — rulesync copies the body).
  # cf-197 C03 window: the sanctioned `## Callable subagents` section is landed on
  # the SOURCES (commit 004a74d88) and reaches .opencode/agents only at C06's
  # generate, so a body difference while permissions.md still proves the
  # regenerate outstanding is a dated skip, not a pass — the moment C06 lands,
  # regen_pending turns false and any body divergence reddens this arm again.
  if ! python3 - "$CO2" "$M2" <<'PY'
import sys
def body(p):
    t = open(p, encoding="utf8").read()
    i = t.find("---\n", 4)
    if i < 0:
        raise SystemExit(f'control fault: no frontmatter close in {p}')
    return t[i + 4:]
a, b = body(sys.argv[1]), body(sys.argv[2])
if a != b:
    print('the alias body is not byte-identical to the -local body (the twin law: an edit lands on both in one commit; only name/description may differ)')
    sys.exit(1)
print("twin")
PY
  then
    if ! cmp -s .rulesync/skills/agents-sync/references/permissions.md .opencode/skills/agents-sync/references/permissions.md; then
      printf 'skip: %s\n' "W7[cf-197 lag]: $CO2 and $M2 bodies differ while C06's rulesync generate is still outstanding (proven: permissions.md source != mirror) — C03's roster section is on the sources only until then; this arm turns hard again at C06" >&2
    else
      fail "W7[cf-140 C10 AC7 mirror law]: the board-coord-local source and mirror bodies diverge with the regenerate already in sync (reason above)"
    fi
  fi
  # Fabricated-drift control: a copy of the alias with the message stripped
  # must fail the line pin.
  python3 "$TMP/stripcopy.py" "$CO2" "$TMP/w7-off.md" 'question unanswered >15 min' \
    || fail "W7 control: could not fabricate the drift copy (anchor missing — the live pin is vacuous)"
  if grep -qF "$STOP_MSG" "$TMP/w7-off.md" >/dev/null 2>&1; then
    fail "W7 control: the copy with the message stripped still carries the sanctioned-stop line — the pin is vacuous"
  fi
  ok "W7[cf-140 C10 AC7, Q-A re-pin]: both board-coord variants (source + mirror) carry the sanctioned-stop line (message-keyed, no second question, no self-resume); the -local source/mirror bodies are byte-identical; the stripped copy reddens"
fi

# --- W8: the reconciler's extended permission rows (AC5; A22 policy-parity home) --
if want w8; then
  cat >"$TMP/w8perms.py" <<'PY'
# cf-140 C10 (agent-perms family parity): the same staged class contract as
# A22 — C06 base four in order; the C10 extension (form-delete + form-post
# + interrupt) all-or-nothing; every API row after the shell catch-all.
import fnmatch, re, sys, yaml
path = sys.argv[1]
m = re.match(r"^---\n(.*?)\n---\n", open(path).read(), re.S)
if not m:
    print("no YAML frontmatter — the agent file must parse"); sys.exit(1)
fm = yaml.safe_load(m.group(1)) or {}
outer = fm.get("opencode") if isinstance(fm.get("opencode"), dict) else {}
perms = (outer.get("permissions") or fm.get("permissions") or [])
def row(a, r, e):
    return {"action": a, "resource": r, "effect": e}
def idx(w):
    return next((i for i, p in enumerate(perms) if p == w), None)
errs = []
API_BASE = [row("shell", "opencode api get /api/session*", "allow"),
           row("shell", "opencode api patch /api/session/*", "allow"),
           row("shell", "opencode api post /api/session*", "allow"),
           row("shell", "opencode api post /api/session/*", "allow")]
bi = [idx(w) for w in API_BASE]
if any(i is None for i in bi):
    errs.append(f"missing C06 base API row(s): {[w['resource'] for w, i in zip(API_BASE, bi) if i is None]}")
elif bi != sorted(bi):
    errs.append("the C06 base API rows changed relative order")
api = [p for p in perms if p.get("action") == "shell" and str(p.get("resource", "")).startswith("opencode api")]
EXT_PATS = ("opencode api delete /api/session*/form*", "opencode api post /api/session*/form*", "opencode api post /api/session*/interrupt*")
def ext_class(res):
    for i, pat in enumerate(EXT_PATS):
        if fnmatch.fnmatchcase(res, pat):
            return i
    return None
ext = {i: [] for i in range(3)}
other = []
for p in api:
    r = str(p.get("resource", ""))
    if any(r == w["resource"] for w in API_BASE):
        continue
    c = ext_class(r)
    if c is None:
        other.append(r)
    else:
        ext[c].append(r)
if other:
    errs.append(f"out-of-class API rows: {other}")
if not all(p.get("effect") == "allow" for p in api):
    errs.append("an API row is not an allow row")
if any(ext[i] for i in range(3)) and not all(ext[i] for i in range(3)):
    missing = [n for n, i in zip(("form-delete", "form-post", "interrupt"), range(3)) if not ext[i]]
    errs.append(f"partial C10 extension — missing {missing} (the breach leg needs all three)")
sd = idx(row("shell", "*", "deny"))
if sd is None:
    errs.append("no shell '*' deny (the catch-all the API rows must sit after)")
else:
    for p in api:
        i = idx(p)
        if i is not None and i < sd:
            errs.append(f"API row {p['resource']!r} sits before the shell '*' deny")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("ok")
PY
  [ -f "$RECON_SRC" ] || fail "W8[cf-140 C10 AC5]: $RECON_SRC missing — the reconciler agent is C06's surface (designed red before C06/C10 dev)"
  [ -f "$RECON_GEN" ] || fail "W8[cf-140 C10 AC5]: $RECON_GEN missing — sources and generated mirrors land in the same commit"
  python3 "$TMP/w8perms.py" "$RECON_SRC" || fail "W8[cf-140 C10 AC5]: $RECON_SRC violates the extended session-API grant contract (reason above)"
  python3 "$TMP/w8perms.py" "$RECON_GEN" || fail "W8[cf-140 C10 AC5]: the generated mirror violates the extended grant contract (the mirror is the runtime surface)"
  ok "W8[cf-140 C10 AC5]: the reconciler agent (source + mirror) carries the C06 base API rows + the all-or-nothing C10 extension (form delete/post + interrupt) after the shell catch-all — A22 is the effective-policy parity home"
fi

# --- W9: matrix row 5 cites the detection/forward contract (C12 AC9) --------
if want w9; then
  cat >"$TMP/matrixrow5.py" <<'PY'
import re, sys

path = sys.argv[1]
text = open(path).read()
m = re.search(r'(?ms)^#+[^\n]*Reconcile[^\n]*\n(.*?)(?=^##(?!#)[^\n]*$|\Z)', text)
if not m:
    print('section "Reconcile" not found — the C07 section has not landed (designed red before C07/C12 dev, not a harness fault)'); sys.exit(1)
body = m.group(1)
rows = [l for l in body.splitlines() if re.match(r'^\s*5\.\s', l)]
if len(rows) != 1:
    print(f'matrix row 5 not found ({len(rows)} "5." lines in the section) — the C07 matrix has not landed (designed red before C07/C12 dev, not a harness fault)'); sys.exit(1)
row = rows[0].lower()
if 'card changed' not in row:
    print('matrix row 5 is not the card-changed row — the row subject must survive the C12 re-point (only the behavior clause switches)'); sys.exit(1)
if not any(t in row for t in ('detection', 'detect', 'card-runner')):
    print('matrix row 5 does not cite the detection half of the C12 contract — the row switches from "notes changes and does nothing" to citing the detection/forward contract (C12)'); sys.exit(1)
if 'forward' not in row:
    print('matrix row 5 does not cite the forward half of the C12 contract (the bounded forward)'); sys.exit(1)
if 'notes changes and does nothing' in row:
    print('the C10 interim wording ("notes changes and does nothing") is still in matrix row 5 — C12 retires it'); sys.exit(1)
print('ok')
PY
  for f in "$SRC" "$GEN"; do
    python3 "$TMP/matrixrow5.py" "$f" || fail "W9[cf-140 C12 AC9]: $f — the matrix row-5 citation pin failed (reason above)"
  done
  # Fabricated-drift control: a copy with the contract tokens stripped from
  # row 5 must fail (the row keeps its subject, loses the citation).
  python3 - "$SRC" "$TMP/w9-off.md" <<'PY'
import re, sys

src, dst = sys.argv[1], sys.argv[2]
lines = open(src, encoding="utf8").read().splitlines(keepends=True)
done = False
for i, l in enumerate(lines):
    if re.match(r'^\s*5\.\s', l) and 'card changed' in l.lower():
        lines[i] = re.sub(r'(card-runner|detection|detect\w*|forward\w*)', 'x', l, flags=re.I)
        done = True
        break
if not done:
    print('control fault: no row-5 line to mutate (the live arm reddens first)'); sys.exit(3)
open(dst, "w", encoding="utf8").writelines(lines)
PY
  if [ -f "$TMP/w9-off.md" ]; then
    if python3 "$TMP/matrixrow5.py" "$TMP/w9-off.md" >/dev/null 2>&1; then
      fail "W9 control: the row-5 copy with the contract tokens stripped still passed — the citation pin is vacuous"
    fi
  fi
  ok "W9[cf-140 C12 AC9]: matrix row 5 cites the C12 detection/forward contract (subject intact, the C10 interim wording retired) in source AND mirror; the token-stripped copy reddens"
fi

# --- Y1-Y6: cf-140 C05 — the CARD.yaml contract pins (agent-test, 2026-11-25) ---
# Red posture ledger (cf-254 era, re-measured 2026-12-13): C03, C05 and C06
# have landed (0443988b0, c13b05e36, f0837cf1f) — y1..y6 are ALL live GREEN
# contracts and a red here is drift, not a between-chunks state. The cardyaml
# count guard rides an era FLOOR (cf-140: 16 names; cf-254 C06 era: 17 — the
# lean/verbose pair); the names themselves stay cross-parity-read from
# card-details.sh t2.
# Each arm carries a fabricated-drift control per the suite convention.
if want y1; then
  [ -f "skills/wekan-mcp/SKILL.md" ] || fail "y1[cf-140 C05 AC1]: skills/wekan-mcp/SKILL.md missing (harness fault)"
    # Pin-defect class (cf-140 C05, DECISIONS 2026-11-25): the UNSATISFIABLE pin
  # — the sixth variant, the dangerous mirror of this ticket's four inert
  # pins. The first draft checked `tok not in body.lower()` with the token
  # never lowercased, so NO document could ever satisfy the arm (a
  # "CARD.yaml" literal never matches a lowercased body). Root cause shared
  # with the inert class: a pin landed without proving both directions. This
  # arm therefore carries both proofs: it must pass on the landed tree AND
  # red on a fabricated violation (the controls below); any re-pin keeps
  # both.
python3 "$TMP/cardyaml.py" check "skills/wekan-mcp/SKILL.md" || fail "y1[cf-140 C05 AC1]: the schema-section anchors are not present — broken — the section is landed, so a drift here is real (reason above)"
  # Non-vacuity: a full fabrication must pass; one missing a payload field
  # (swimlane_id) must fail (the cross-parity drift control).
  k=$(python3 "$TMP/cardyaml.py" keys)
  { printf '## CARD.yaml schema\n\n'; for x in $k; do printf '%s: x\n' "$x"; done; printf 'get_card_details CARD.yaml collected: stamp freeze\n'; } >"$TMP/y1-full.md"
  python3 "$TMP/cardyaml.py" check "$TMP/y1-full.md" || fail "y1[cf-140 C05 AC1]: NEGATIVE CONTROL FAILED — a full fabrication failed the field check (the pin is unsatisfiable)"
  { printf '## CARD.yaml schema\n\n'; for x in $k; do [ "$x" = "swimlane_id" ] || printf '%s: x\n' "$x"; done; printf 'get_card_details CARD.yaml collected: stamp freeze\n'; } >"$TMP/y1-drop.md"
  python3 "$TMP/cardyaml.py" check "$TMP/y1-drop.md" >/dev/null 2>&1 && fail "y1[cf-140 C05 AC1]: NEGATIVE CONTROL FAILED — a section missing one payload field (swimlane_id) passed (the pin is decoration)"
  ok "y1[cf-140 C05 AC1]: the CARD.yaml schema section is present in skills/wekan-mcp/SKILL.md with the full payload enumeration (17 fields at the cf-254 C06 era; t2 cross-parity, read live from the suite's own KEYS literal) + the header-stamp and posture tokens; a field-dropped fabrication reddens, a full fabrication passes"
fi
if want y2; then
  # single-home: the full field enumeration lives in exactly one doc repo-
  # wide (a second copy — the boards skill or an agent file — is a second
  # prose schema a later round would read as normative; it must red).
  # Pin-defect class (cf-140 C05 defect 3, DECISIONS 2026-11-25): the
  # UNSATISFIABLE pin's worst cascade — every `check` failing made home_scan
  # return empty, and under set -euo pipefail the `homes=$(home_scan .)`
  # assignment inherited the last check's exit 1 and ABORTED THE SUITE WITH
  # NO FAIL LINE. A suite that dies without naming why is strictly worse
  # than one that reports a red: the next lane cannot tell a defect from an
  # environment failure. Both legs are fixed: the casing (root cause) and
  # the reporting (home_scan returns 0 — a last-candidate miss is data, the
  # count, not a fatal status — so the arm below always emits its own fail
  # reason). Both-direction proof stands: this arm must pass on the landed
  # tree (exactly one home, re-proven here, not inherited) AND red on a
  # fabricated second home (the control below); any re-pin keeps both.
  home_scan() {  # $1 = tree root; prints the files owning a full-enumeration section
    local f
    for f in $(grep -rl "swimlane_id" --include='*.md' --exclude-dir=.git --exclude-dir=node_modules "$1" 2>/dev/null || true); do
      python3 "$TMP/cardyaml.py" check "$f" >/dev/null 2>&1 && printf '%s\n' "$f"
    done
    return 0  # a last-candidate check miss is data (the count), not a fatal status
  }
  homes=$(home_scan .)
  n=$(printf '%s\n' "$homes" | grep -c . || true)
  [ "$n" -eq 1 ] || fail "y2[cf-140 C05 AC1]: the full documented-field enumeration exists in $n docs repo-wide, want exactly one (0 = the schema section has not landed — designed red until the dev's section; 2+ = a second prose schema home)"
  [ "$(printf '%s\n' "$homes" | head -1 | sed "s|^\./||")" = "skills/wekan-mcp/SKILL.md" ] || fail "y2[cf-140 C05 AC1]: the single full-enumeration home is not skills/wekan-mcp/SKILL.md ($homes)"
  # Non-vacuity: a tree carrying two full-enumeration homes must count two.
  mkdir -p "$TMP/y2tree"
  k=$(python3 "$TMP/cardyaml.py" keys)
  for side in a b; do
    { printf '## Card dump (CARD.yaml)\n\n'; for x in $k; do printf '%s: x\n' "$x"; done; printf 'get_card_details CARD.yaml collected: stamp freeze\n'; } >"$TMP/y2tree/$side.md"
  done
  [ "$(home_scan "$TMP/y2tree" | grep -c . || true)" -eq 2 ] \
    || fail "y2[cf-140 C05 AC1]: NEGATIVE CONTROL FAILED — the single-home scan misses a fabricated second home (the repo-wide arm is decoration)"
  ok "y2[cf-140 C05 AC1]: the full documented-field enumeration exists in exactly one doc repo-wide, and it is skills/wekan-mcp/SKILL.md (a fabricated second home in a boards-skill-shaped doc reddens the scan)"
fi
if want y3; then
  [ -f "skills/wekan-mcp/SKILL.md" ] || fail "y3[cf-140 C05 AC2]: skills/wekan-mcp/SKILL.md missing (harness fault)"
  python3 "$TMP/cardyaml.py" shapes "skills/wekan-mcp/SKILL.md" || fail "y3[cf-140 C05 AC2]: the home-rule shape anchors are not all present in the schema section — designed red until the dev's section lands (reason above)"
  # Non-vacuity: a full fabrication with the shape tokens must pass; one with
  # 'landed' stripped must fail (the shape check is keyed to the anchors).
  k=$(python3 "$TMP/cardyaml.py" keys)
  { printf '## CARD.yaml schema\n\n'; for x in $k; do printf '%s: x\n' "$x"; done; printf 'get_card_details CARD.yaml collected: stamp freeze\n'; printf 'Home: .agents/plans/<yyyy>/<yyyy-mm>-<type>-<slug>/ named by the run slug; Worktree-unchecked runs live in the landed checkout tree; siblings are CARD-AD-<n>.yaml; a Rework re-pick writes its new run folder, the old dump stays frozen history.\n'; } >"$TMP/y3-full.md"
  python3 "$TMP/cardyaml.py" shapes "$TMP/y3-full.md" || fail "y3[cf-140 C05 AC2]: NEGATIVE CONTROL FAILED — a full fabrication with all four shape anchors failed the shape check (the pin is unsatisfiable)"
  sed -i 's/landed/checked/g' "$TMP/y3-full.md"
  python3 "$TMP/cardyaml.py" shapes "$TMP/y3-full.md" >/dev/null 2>&1 && fail "y3[cf-140 C05 AC2]: NEGATIVE CONTROL FAILED — the copy with the 'landed' anchor stripped still passed (the shape pin is decoration)"
  ok "y3[cf-140 C05 AC2]: the schema section carries the home rule's four shape anchors (folder-by-slug, landed-checkout for Worktree-unchecked, CARD-AD-<n> siblings, re-pick/frozen-history) in ONE place; a full fabrication with the anchors passes, the 'landed'-stripped copy reddens"
fi
if want y4; then
  # read-order: pipeline-conventions (source + mirror) names CARD.yaml at
  # board-run read-order position 2 — between the STATE.json entry and the
  # chunk-file entry, scoped to board runs (a run with no card has no such
  # file; an unconditional entry is wrong, so the scoping token is pinned).
  for f in .rulesync/skills/pipeline-conventions/SKILL.md .opencode/skills/pipeline-conventions/SKILL.md; do
    [ -f "$f" ] || fail "y4[cf-140 C05 AC4]: $f missing (harness fault)"
    if ! python3 - "$f" <<'PY'
import re, sys
path = sys.argv[1]
lines = open(path).read().splitlines()
i_state = next((i for i, l in enumerate(lines) if re.match(r"^\s*\d+\.\s", l) and "STATE.json" in l), None)
if i_state is None:
    print(f"{path}: no numbered read-order entry for STATE.json (the read-order list moved — report, do not blame dev)"); sys.exit(3)
region = [i_state]
j = i_state + 1
while j < len(lines) and re.match(r"^\s*\d+\.\s", lines[j]):
    region.append(j); j += 1
i_card = next((i for i in region if "CARD.yaml" in lines[i]), None)
if i_card is None:
    print(f"{path}: the read order does not name CARD.yaml (C05 adds it at board-run position 2 — designed red until the dev lands it)"); sys.exit(1)
if not re.search(r"board[\s-]?runs?\b", lines[i_card], re.I):
    print(f"{path}: the CARD.yaml read-order entry is not scoped to board runs ('{lines[i_card].strip()}') — a run with no card has no such file; an unconditional entry is wrong (the BOARD RUNS ONLY scoping is the pin)"); sys.exit(1)
i_chunk = next((i for i in region if re.search(r"chunk", lines[i], re.I) and "CARD.yaml" not in lines[i]), None)
if i_chunk is None:
    print(f"{path}: no numbered read-order entry for the chunk file (the position-2 order anchor is gone)"); sys.exit(3)
if not (i_state < i_card < i_chunk):
    print(f"{path}: the CARD.yaml entry ({i_card}) is not between STATE.json ({i_state}) and the chunk file ({i_chunk}) — board-run position 2 is after STATE.json, before the chunk file"); sys.exit(1)
print("ok")
PY
    then fail "y4[cf-140 C05 AC4]: $f read-order pin not satisfied (reason above)"; fi
  done
  # the templates map line (the plan lane's landed leg): one `card:` entry,
  # board-run scoped, naming the dump and citing the schema home.
  # Pin-defect class (cf-140 C05 defect 4, DECISIONS 2026-11-25): the
  # UNSATISFIABLE pin again — the first draft compared `tok` (a mixed-case
  # "CARD.yaml" literal) against `l.lower()`, so the token could never be
  # found and the leg failed for ANY document. Root cause shared with the
  # inert class: a pin landed without proving both directions; this leg must
  # therefore pass on the landed tree AND red when the map line loses a
  # token (the `if ! python3` shape reports the python reason before it can
  # abort — the silent-abort variant, defect 3, is closed the same way).
  if ! python3 - .agents/plans/templates/PLAN.md <<'PY'
import re, sys
lines = [l for l in open(sys.argv[1]).read().splitlines() if re.match(r"^card:", l)]
if len(lines) != 1:
    print(f"templates/PLAN.md: {len(lines)} 'card:' map lines, want exactly one"); sys.exit(1)
l = lines[0]
for tok, why in [("CARD.yaml", "the dump file name"),
                ("board", "the board-run scoping (a non-board folder has no such file)"),
                ("cite", "the schema-home citation (cite, never restate)")]:
    if tok.lower() not in l.lower():
        print(f"templates/PLAN.md: the card map line lost {why} ({tok})"); sys.exit(1)
print("ok")
PY
  then fail "y4[cf-140 C05 AC4]: the templates/PLAN.md map line pin is not satisfied (reason above)"; fi
  ok "y4[cf-140 C05 AC4]: pipeline-conventions (source + mirror) names CARD.yaml at board-run read-order position 2 (between STATE.json and the chunk file, board-run scoped — the non-board-run exclusion is the pin) and templates/PLAN.md carries the one board-run-scoped card map line (landed)"
fi
if want y5; then
  # the kickoff write step in both board-coord variants (sources + mirrors):
  # ONE get_card_details -> write CARD.yaml [+ sibling dumps] -> cite the
  # schema home.
  for f in .rulesync/subagents/agent-board-coord-local.md .rulesync/subagents/agent-board-coord-pr.md .opencode/agents/agent-board-coord-local.md .opencode/agents/agent-board-coord-pr.md; do
    [ -f "$f" ] || fail "y5[cf-140 C05 AC3]: $f missing (harness fault)"
    if ! python3 - "$f" <<'PY'
import re, sys
path = sys.argv[1]
body = open(path).read()
errs = []
for tok, why in [("get_card_details", "the kickoff read (ONE call)"),
                ("CARD.yaml", "the dump write"),
                ("CARD-AD-", "the grouped-sibling dump")]:
    if tok not in body:
        errs.append(f"the kickoff write step lost {why} ({tok})")
if not re.search(r"schema home|wekan-mcp", body, re.I):
    errs.append("the write step lost the schema-home citation (cite, never restate)")
for e in errs:
    print(f"{path}: {e}")
sys.exit(1 if errs else 0)
PY
    then fail "y5[cf-140 C05 AC3]: $f does not carry the kickoff write step — designed red until the dev lands the step in both board-coord variants (sources + mirrors) (reason above)"; fi
  done
  # twin-byte law: -pr = -local + additions only (the known delta classes ride
  # as insertions). The alias arm retired with Q-A (agent-board-coord.md is
  # gone), and C03 adds one permanent, BOUNDED exception: `## Callable
  # subagents` is variant-scoped BY CONSTRUCTION — it names the variant's own
  # dev slot and second implementer, the same class delta the subagent rows
  # already carry (agent-perms A12 pins that per class). So that section is cut
  # from the insertions walk and re-proved separately: both sections keep the
  # same line count and only the three class bullets (each variant's own dev
  # slot, second implementer and deploy fixer) may differ, at the same index.
  # Any other shared-line change anywhere in either body still reddens the walk.
  if ! python3 - <<'PY'
import re, sys
def body(p):
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", open(p).read(), re.S)
    if not m:
        print(f"{p}: no frontmatter boundary (harness fault)"); sys.exit(3)
    return m.group(2)
SEC = re.compile(r"^## Callable subagents\n(.*?)(?=^## |\Z)", re.S | re.M)
# The only lines C03 lets the two variants' Callable sections disagree on: each
# variant names its OWN dev slot, second implementer and deploy fixer, and the
# -pr bullet carries the push sentence. Same index, sanctioned class pair, and
# nothing else may differ — every other line of the section stays byte-equal.
CLASS_BULLETS = (("- `agent-dev-local` ", "- `agent-dev-pr` "),
                 ("- `code` ", "- `code-pr` "),
                 ("- `agent-dev-deploy` ", "- `agent-dev-deploy-pr` "))
l, p = body(".rulesync/subagents/agent-board-coord-local.md"), body(".rulesync/subagents/agent-board-coord-pr.md")
sl, sp = SEC.search(l), SEC.search(p)
if bool(sl) != bool(sp):
    print("y5: only one variant carries the C03 ## Callable subagents section — the ruling lands it on both"); sys.exit(1)
if sl:
    x, y = sl.group(1).splitlines(), sp.group(1).splitlines()
    if len(x) != len(y):
        print(f"y5: the Callable section is {len(x)} lines on -local and {len(y)} on -pr — C03 ships one shared shape"); sys.exit(1)
    for k, (u, v) in enumerate(zip(x, y)):
        if u == v:
            continue
        if not any(u.startswith(lo) and v.startswith(hi) for lo, hi in CLASS_BULLETS):
            print(f"y5: Callable-section line {k+1} differs outside the three sanctioned class bullets — the section is shared prose with per-class ids only ({u[:70]!r} vs {v[:70]!r})"); sys.exit(1)
strip = lambda t: SEC.sub("## Callable subagents\n@@SEC@@\n", t)
la, lp = strip(l).splitlines(), strip(p).splitlines()
it = iter(lp)
if not all(any(x == y for y in it) for x in la if x.strip()):
    print("y5: the -pr body is not -local + additions only outside the C03 section (a shared line changed or was dropped — the known delta classes ride as insertions only)"); sys.exit(1)
print("ok")
PY
  then fail "y5[cf-140 C05 AC3, C03 re-pin]: the board-coord twin-byte law is broken (reason above)"; fi
  ok "y5[cf-140 C05 AC3, C03 re-pin]: both board-coord variants (sources + mirrors) carry the kickoff write step (one get_card_details -> write CARD.yaml [+ sibling dumps] -> cite the schema home) and the twin law holds (alias == -local byte-twin; -pr = -local + additions only)"
fi
if want y6; then
  cat >"$TMP/fixture_check.py" <<'PY'
import re, sys
path = sys.argv[1]
text = open(path).read()
KEYS = ["id", "card_number", "title", "description", "list_id", "swimlane_id",
        "archived", "sort", "parent_id", "label_ids", "labels", "custom_fields",
        "slug_stack", "current_slug", "checklists", "dependencies"]
errs = []
for k in KEYS:
    if not re.search(r"(?m)^\s{0,2}" + re.escape(k) + r":", text):
        errs.append(f"top-level key {k} missing")
# sub-shape/header keys: indentation-, list-dash- and comment-tolerant — the
# fixtures carry `  - to_id: …` (dependencies), `        finished: true`
# (checklist items) and `# collected: … / # writer: …` (header stamps).
for k in ("to_id", "finished", "collected", "writer"):
    if not re.search(r"(?m)^\s*(#\s*)?-?\s*" + re.escape(k) + r":", text):
        errs.append(f"sub-shape/header key {k} missing (dependencies carry to_id/type/color; checklist items carry title/finished; the header carries the mandatory collected stamp + writer identity)")
if "get_card_details" not in text:
    errs.append("the header lost the get_card_details provenance")
# drift-tolerant by construction: NO item counts, NO item names — the AD-73
# sibling carries its own legacy 15-item Human-in-the-Loop, 11-item Lifecycle
# and the retired Qwen 27b item name (the arm must not assume the 13-item
# generation).
for e in errs:
    print(f"{path}: {e}")
sys.exit(1 if errs else 0)
PY
  for f in .agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/CARD.yaml .agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/CARD-AD-73.yaml; do
    [ -f "$f" ] || fail "y6[cf-140 C05 AC5]: $f missing (the dogfood fixture is absent)"
    python3 "$TMP/fixture_check.py" "$f" || fail "y6[cf-140 C05 AC5]: $f does not carry the full schema field set (reason above)"
  done
  # Non-vacuity: a truncated copy (the dependencies tail removed) and a
  # field-dropped copy must both redden.
  base=".agents/plans/2026/2026-11-cf-140-feat-agent-card-reconcile/CARD.yaml"
  python3 - "$base" "$TMP/y6-trunc.yaml" <<'PY'
import sys
lines = open(sys.argv[1]).read().splitlines(keepends=True)
i = next((i for i, l in enumerate(lines) if l.startswith("dependencies:")), None)
assert i is not None, "control fault: no dependencies section in the live fixture (the live arm reddens first)"
open(sys.argv[2], "w").writelines(lines[:i])
PY
  python3 "$TMP/fixture_check.py" "$TMP/y6-trunc.yaml" >/dev/null 2>&1 && fail "y6[cf-140 C05 AC5]: NEGATIVE CONTROL FAILED — a truncated copy (dependencies removed) passed (the key-presence pin is decoration)"
  python3 - "$base" "$TMP/y6-drop.yaml" <<'PY'
import sys
out = [l for l in open(sys.argv[1]) if not l.startswith("swimlane_id:")]
open(sys.argv[2], "w").writelines(out)
PY
  python3 "$TMP/fixture_check.py" "$TMP/y6-drop.yaml" >/dev/null 2>&1 && fail "y6[cf-140 C05 AC5]: NEGATIVE CONTROL FAILED — a copy with the swimlane_id field dropped passed (the key-presence pin is decoration)"
  ok "y6[cf-140 C05 AC5]: the live dogfood fixtures (CARD.yaml card 140 + CARD-AD-73.yaml sibling) carry the full 16-key schema field set + the dependency/checklist sub-shape keys + the mandatory header stamp (collected + writer + get_card_details provenance) — drift-tolerant (no item counts/names: the AD-73 legacy 15-item HITL / 11-item Lifecycle / retired Qwen 27b name are tolerated); a truncated copy and a field-dropped copy both redden"
fi

printf 'PASS: dispatcher doctrine contract checks (%d ok)\n' "$checks"
