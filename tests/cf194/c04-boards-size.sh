#!/usr/bin/env bash
# C04 — the boards skill size fix: the tool-output cap rise, and (originally)
# the late-stage sections move into references/. The two halves guard
# different failures (plan Q2), and the repo keeps a discipline line on the
# boards body that sits BELOW the runtime cap. The arms here read the cap from
# the config instead of restating it, so a later cap change cannot silently
# make the discipline line meaningless — and this suite cannot silently stop
# meaning what it says.
#
# D90 posture (owner ruling 2026-12-10): the canonical tree ships UNSPLIT —
# the split was retired as ceremony once C04's own cap rise killed the
# truncating force that begot it. z4/z5/z6 are therefore conditional on a
# references/ tree: absent today (the unsplit-canonical legs bind), present
# later (the full trio contract re-engages unchanged). z1/z2/z3 price the
# 150 000 line; z7/z8 (keep list, g19/N3 windows) and z9 (cap comment) hold
# in every tree.
#
# Run: bash tests/cf194/c04-boards-size.sh
set -euo pipefail
source "$(dirname "$0")/lib.sh"

REFS="late-card-ops reads-and-research-cards intake-exits-and-stamps"

# True when C09's bounded tick-state authority subsection exists — heading-level
# match only, so ordinary prose that merely contains the words cannot flip a size
# gate. Both homes must carry it: a subsection that reached the source and not the
# regenerated mirror is drift, and the headroom reservation is not in force until
# the landed pair is whole.
c09_tick_state_landed() {
  local pair dir union
  for pair in ".rulesync/skills/boards $TMP/c09-src.md" ".opencode/skills/boards $TMP/c09-gen.md"; do
    dir="${pair%% *}"; union="${pair##* }"
    [ -d "$dir" ] || return 1
    skill_doc "$dir" "$union"
    grep -qiE '^#{2,4}[^#]*tick[- ]state' "$union" || return 1
  done
  return 0
}

KEPT=('## Board facts' '## Stage map' '### Blank defaults' '### Transition' '### Board-side cutover'
      '## Config constants' '## Repo identity' '## Card pickup' '### Provider filtering'
      '## Reconcile loop' '### Awaiting Answers' '## Parallel pipeline loops' '### No-op marker'
      '## Context handoff (compaction)' '## Card-driven kickoff')

# --- z1 + z2: the cap is read, not restated, and sits above the discipline --
# D92 re-pin (2026-12-15): the cap moved 160 000 -> 175 000 with the line
# (owner ruling — main grew the body past both). AD-314 re-pin (2026-12-18):
# the cap moved 175 000 -> 205 000 with the line 170 000 -> 200 000 (coord
# ruling, DECISIONS.md; dev 61ecd7778 landed the jsonc half). The pin's purpose
# survives unchanged: catch an UNNOTICED cap move in either direction; the
# expected value tracks the dated ruling, and nothing else may touch it silently.
CAP=$(py cap "$CONFIGC" | jq -r .max_bytes)
[ "$CAP" -eq 205000 ] || fail "z1: tool_output.max_bytes is $CAP, want 205000 (AD-314 raises it with the discipline line so a whole-file read of the canonical body cannot truncate mid-contract)"
ok "z1: the runtime cap reads $CAP from $CONFIGC"
[ "$DISCIPLINE_BYTES" -lt "$CAP" ] || fail "z2: the repo discipline line ($DISCIPLINE_BYTES) is not strictly below the runtime cap ($CAP) — the discipline line would then be the thing that truncates, not the thing that keeps headroom"
ok "z2: the discipline line ($DISCIPLINE_BYTES B) sits strictly below the runtime cap ($CAP B), leaving $((CAP - DISCIPLINE_BYTES)) B of transition room"

# --- z3: the size gates ---------------------------------
# The LANDING figure (BODY_LAND_BYTES, owner-raised to 150 000 — see lib.sh)
# is what a C04-sized landing may reach while the C09 subsection has not
# landed; once it has, the landing gate tightens to the discipline line
# itself. The headroom leg then floors the remaining margin at the body-room
# slack constant (C10_RESERVE_BYTES — the discharged C10 rewrite reservation,
# origin and arithmetic in lib.sh), so the effective ceiling is
# DISCIPLINE_BYTES - C10_RESERVE_BYTES at every moment; the figure is derived
# from the constants and never restated here (D69).
#
# Which limit applies is a fact about C09, so the detector is C09's own artifact:
# the heading of the bounded tick-state subsection it adds after the Board-side
# cutover law. c09-boards-prose.sh p3 locates that same heading, so the two arms
# read one signal and cannot disagree about which gate is live. The detector reads
# the loaded skill (body plus references) because a gate that changes value when
# text MOVES is not measuring the thing it names: the previous form grepped the
# phrase "tick state" in the body, which is a substring of the ordinary phrase
# "checklist ... tick state" in the preload prose — it reported C09 as landed while
# C09 did not exist, and it stopped reporting the moment C04 moved that section out
# of the body, tightening this very gate by 8 000 B on a file move alone.
SRC_BYTES=$(wc -c <"$BOARD_SRC")
GEN_BYTES=$(wc -c <"$BOARD_GEN")
if c09_tick_state_landed; then
  LAND=$DISCIPLINE_BYTES
  LAND_GEN=$DISCIPLINE_BYTES
else
  LAND=$BODY_LAND_BYTES
  LAND_GEN=$MIRROR_LAND_BYTES
fi
[ "$SRC_BYTES" -le "$LAND" ] || fail "z3: $BOARD_SRC is $SRC_BYTES B, want <= $LAND (C04 lands at most $BODY_LAND_BYTES; the discipline line is $DISCIPLINE_BYTES)"
[ "$GEN_BYTES" -le "$LAND_GEN" ] || fail "z3: the generated mirror is $GEN_BYTES B, want <= $LAND_GEN"
[ $((DISCIPLINE_BYTES - SRC_BYTES)) -ge "$C10_RESERVE_BYTES" ] || fail "z3: only $((DISCIPLINE_BYTES - SRC_BYTES)) B of discipline-line headroom is left; the body-room slack floor (the discharged C10 rewrite reservation) is $C10_RESERVE_BYTES B (derivation in lib.sh)"
[ "$SRC_BYTES" -le "$CAP" ] || fail "z3: the body exceeds the runtime cap ($CAP) — the tail truncates on load"
ok "z3: body $SRC_BYTES B / mirror $GEN_BYTES B clear the $LAND gate with $((DISCIPLINE_BYTES - SRC_BYTES)) B of room left (effective ceiling $((DISCIPLINE_BYTES - C10_RESERVE_BYTES)) B after the $C10_RESERVE_BYTES B body-room slack)"

# --- z4: mirror sync now; the split trio's contract if a split ever returns --
# D90 re-pin: the canonical tree is UNSPLIT — references/ may not exist and its
# absence is not drift. The live protected facts on the canonical tree: the
# generated mirror exists and sits within rulesync-frontmatter distance of the
# body (the pair drifting apart silently is what z4's mirror legs always
# feared). Should any future split land, the original trio contract (exists,
# one-read-small, diff-clean per pair) re-engages unchanged — a split stays an
# option, never an accident.
if [ -d ".rulesync/skills/boards/references" ]; then
  for name in $REFS; do
    s=".rulesync/skills/boards/references/$name.md"
    g=".opencode/skills/boards/references/$name.md"
    [ -f "$s" ] || fail "z4: $s missing (references/ dir exists — a half-landed split)"
    [ -f "$g" ] || fail "z4: the generated mirror $g is missing or out of sync"
    b=$(wc -c <"$s")
    [ "$b" -le "$REF_MAX_BYTES" ] || fail "z4: $s is $b B, want <= $REF_MAX_BYTES so a single read of it never truncates either"
    diff -q "$s" "$g" >/dev/null || fail "z4: $s and its mirror differ (rulesync owns the mirror)"
  done
  ok "z4: references/ tree present — full trio contract enforced (exists, one-read size bound, diff -q per pair)"
else
  DELTA=$(( $(wc -c <"$BOARD_GEN") - $(wc -c <"$BOARD_SRC") ))
  [ "$DELTA" -ge 0 ] && [ "$DELTA" -le 100 ] \
    || fail "z4: unsplit mirror delta is ${DELTA} B, want 0..100 (rulesync frontmatter distance; more means the pair drifted apart — the pair is ONE document)"
  ok "z4: unsplit canonical — mirror tracks the body within ${DELTA} B (frontmatter distance); trio contract stands ready if references/ ever returns"
fi

# --- z5: every pointer resolves, and every reference points back ----------
# D90 re-pin: the trio's internal contract (pointer-in-body, way back, named
# authority) is a contract ABOUT references files — it binds when they exist.
# Its one-sided-split bite is preserved on the canonical unsplit tree by the
# STALE scan below, which stays UNCONDITIONAL: a body that keeps pointers while
# the references tree vanishes (or never lands) reddens there at the exact
# pointer, so the ceremony cannot survive as dangling prose by accident.
if [ -d ".rulesync/skills/boards/references" ]; then
  for name in $REFS; do
    grep -q "references/$name\.md" "$BOARD_SRC" || fail "z5: references/ exists but the body carries no pointer to references/$name.md — a half-landed split"
    grep -Eq "SKILL\.md|the body" ".rulesync/skills/boards/references/$name.md" \
      || fail "z5: references/$name.md does not name the body pointer that leads back (a reader who lands there is lost)"
    grep -Eqi "single authority|authority" ".rulesync/skills/boards/references/$name.md" \
      || fail "z5: references/$name.md states no single authority for its content"
  done
fi
# Every references pointer in the body must resolve AT ITS OWN PATH. Two forms
# occur and they live in different trees: a bare `references/<f>.md` is a pointer
# into the boards skill's own split (source tree only — rulesync mirrors the whole
# skill directory), while a `skills/<other-skill>/references/<f>.md` citation names
# another skill's runbook in the repo-root skills/ tree, which is hand-maintained
# and has no generated mirror. Resolving both against .rulesync/skills/ made the
# arm unpassable: the body's standing citation of
# skills/wekan/wekan-board-provision/references/checklist-backfill-runbook.md (a real
# file, quoted from the Board-side cutover runbook prose) read as a stale
# boards-local pointer, and no change C04 makes could clear it.
STALE=$(grep -o '[A-Za-z0-9._/-]*references/[A-Za-z0-9._-]*\.md' "$BOARD_SRC" | sort -u | while read -r p; do
  case "$p" in
    references/*)        target=".rulesync/skills/boards/$p" ;;
    skills/*|*/references/*) target="$p" ;;
    *)                   target=".rulesync/skills/$p" ;;
  esac
  [ -f "$target" ] || echo "$p (looked for $target)"
done)
[ -z "$STALE" ] || fail "z5: the body points at a file that does not exist: $STALE"
ok "z5: every body pointer resolves at its own path (the one-sided-split detector, unconditional) and the trio internals bind whenever references/ exists"

# --- z6: single home for the ten sections --------------------------------
# D90 re-pin: the protected fact is ONE HOME PER HEADING in the loaded tree,
# in source and mirror. On a split tree the union is body + references (the
# original move-not-copy fear: a section living twice). On the canonical
# UNSPLIT tree the union is the body alone — so a heading duplicated inside
# the body reddens here exactly as a body/reference duplicate did, and the
# absence of references/ is not itself the failure. A half-landed split (dir
# present, files gone) still dies in z4's first branch.
python3 - "$BOARD_SRC" .rulesync/skills/boards/references "$BOARD_GEN" .opencode/skills/boards/references <<'PY' || fail "z6: a tracked section is duplicated or lost across the loaded tree (the law is one home; the split must be a move, not a copy)"
import os, sys
body_src, refs_src, body_gen, refs_gen = sys.argv[1:5]
moved = ["## Post-plan card write-back", "## Follow-up cards", "## Friction follow-up (board override)",
         "## Grouped-sibling flow", "## Board context block (consumer side)",
         "## Research-only cards — iterative loop", "## Card lifecycle",
         "## Batched question protocol", "## Launch prompt to agent-plan", "## Stamps and instants"]

def texts(body, refdir):
    out = [open(body, encoding="utf-8").read()]
    if os.path.isdir(refdir):
        for name in sorted(os.listdir(refdir)):
            if name.endswith(".md"):
                out.append(open(os.path.join(refdir, name), encoding="utf-8").read())
    return out

for label, (body, refdir) in (("source", (body_src, refs_src)), ("mirror", (body_gen, refs_gen))):
    mode = "body+references" if os.path.isdir(refdir) else "unsplit body"
    all_text = "\n".join(texts(body, refdir))
    for head in moved:
        n = sum(1 for line in all_text.splitlines() if line.strip() == head)
        if n != 1:
            print(f"{label} ({mode}): heading {head!r} appears {n} times, want exactly 1")
            sys.exit(1)
PY
ok "z6: each of the ten tracked headings appears exactly once across the loaded tree, in source and in mirror (unsplit today: the body is the whole union)"

# --- z7: the always-loaded contract keeps its sections -------------------
for h in "${KEPT[@]}"; do
  grep -q "^$h" "$BOARD_SRC" || fail "z7: $h left the body — it is on the non-negotiable keep list (runtime paths and pinned windows)"
done
ok "z7: all fifteen keep-list sections are still in the body"

# --- z8: the g19 hard windows survive the move ---------------------------
grep -q '/b/<board_id>/ai-dev/' "$BOARD_SRC" || fail "z8: the canonical card link shape is gone (the registry suite's g19 window reads it)"
# The sentence reads: the short /cards/<number> form is wrong and banned, so the
# verdict word is two words past the token, not adjacent to it: the original
# the old /cards/[^ ]*(wrong|banned|never) could not match it in ANY tree (that
# character run stops at the space after the closing quote of <number>), which made
# this leg a permanent red hiding behind z3. The window stays sentence-bounded
# (`[^.]`) so a verdict word parked in a later sentence cannot satisfy it.
grep -Eq '/cards/[^.]{0,120}(wrong|banned|never)' "$BOARD_SRC" || fail "z8: the banned short /cards/ sentence is gone or lost its verdict word"
grep -Eq 'always-link|cardLink' "$BOARD_SRC" || fail "z8: the always-link/cardLink tokens are gone"
grep -q 'pipeline_reconcile_state' "$BOARD_SRC" || fail "z8: the boards skill stopped naming pipeline_reconcile_state"
[ "$(grep -c 'pipelineNoop' "$BOARD_SRC")" -eq 1 ] || fail "z8: the boards body no longer carries pipelineNoop exactly once (N3's single-home law)"
ok "z8: the g19/N3 hard windows survive the block move unchanged"

# --- z9: the config comment prices both halves honestly -----------------
# cf-194 D83 route A: the discipline line moved to the lib.sh value, so this
# leg REQUIRES the config comment to name THAT value (spaced or plain).
# D92 re-pin (2026-12-15): superseded figures are LEGITIMATE inside dated-
# history context — the D92 comment's own parenthetical cites them — so the
# blanket old-value ban became a CONTEXT rule: every superseded figure must
# ride a dated/ruling anchor on its line; a bare old value is the regression
# (the D76 prose-drift class). The "75" ban narrowed to its original target
# (the ~75 KB price-setter phrase) so it cannot collide with the sanctioned
# 175 000 cap citation. The number is read from DISCIPLINE_BYTES, never
# restated here (D69): a future move re-pins nothing.
python3 - "$CONFIGC" "$DISCIPLINE_BYTES" <<'PY' || fail "z9: the cap's comment never states the live discipline line at its DISCIPLINE_BYTES value, or states a superseded figure without dated-history context (the D83/D92 law: the jsonc comment re-pins in the same round as any move of the line — this round's trigger is D92)"
import re, sys
lines = open(sys.argv[1], encoding="utf-8").read().splitlines()
disc = sys.argv[2]
idx = [i for i, l in enumerate(lines) if "max_bytes" in l]
assert idx, "no max_bytes line"
start = max(0, idx[0] - 12)
comment = "\n".join(lines[start:idx[0]])
assert not re.search(r"\b75\s?KB\b", comment), "the comment still prices the cap against a ~75 KB body"
assert "480" not in comment, "the comment still claims boards is 480 lines"
spaced = f"{int(disc) // 1000} {int(disc) % 1000:03d}"
assert re.search(re.escape(spaced) + "|" + re.escape(disc), comment), \
    f"the comment never states the repo-side discipline line at its current value ({disc} B)"
DATE = re.compile(r"\b20\d{2}-\d{2}-\d{2}\b|\bD\d{2,3}\b")
OLD = re.compile(r"\b1(?:00 ?000|02 ?400|50 ?000|60 ?000)\b")
for n, line in enumerate(comment.splitlines()):
    if OLD.search(line):
        assert DATE.search(line), \
            f"comment line {n}: superseded figure stated without dated-history context — {line.strip()[:70]}"
assert re.search(r"discipline", comment, re.I), "the comment does not say the discipline line is enforced by the suite gate, not by the cap"
PY
ok "z9: the cap comment states the discipline line AT its DISCIPLINE_BYTES value (spaced), every superseded figure rides dated-history context, and the ~75 KB / 480-line price-setters stay banned"

run_suite tests/boards-deps/surface.sh
run_suite tests/noop-marker/surface.sh
run_suite tests/agent-perms/surface.sh

printf '%s: %d checks\n' "$(basename "$0")" "$CHECKS"
