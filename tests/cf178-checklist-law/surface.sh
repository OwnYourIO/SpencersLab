#!/usr/bin/env bash
# cf-178 C01 — never hand-create card checklists, never tick un-requested
# (+ the ticket's per-ticket scope admits) (2026/2026-12-cf-178-feat-agent-
# context-checklists-reconcile-tuning, C01).
#
# Pins chunks/C01.md "## Tests" L1-L6 + AC1-AC6: the AD-177 fix landed as ONE
# generalized law in the `boards` Board facts five-checklists bullet (never
# add_checklist for the standard five + never tick what the human did not ask
# for + the sanctioned non-standard exception named as real), the two existing
# follow-up/friction homes keep a cf90-ledger-t8-matching never-add_checklist
# line and lose the tick-the-answers instruction (citing, not restating), the
# wekan-mcp call-shapes row stops INVITING add_checklist as the rules-miss
# fallback, the deletion reason is agent-surface-scoped (raw REST CAN delete a
# checklist; the MCP surface cannot — DECISIONS P1/R1 Q3, never a platform
# claim), and the three per-ticket scope admits (gate.sh t14, agents-md.sh c7,
# rulesync-surface.sh c8) carry this ticket's plan-folder line LOAD-BEARINGLY
# (the cf140-drift d5 fnmatch method).
#
# Red posture: L1-L4 and L6 are DESIGNED RED until C01 lands (the laws, the
# inverted row, the REST-delete sentence and the admit lines do not exist
# yet). L5 is a HOLD arm: green before and after (the mirror is honest today,
# red only between a source edit and its `rulesync generate`).
#
# AC trace: L1[AC1 both laws in the five-checklists bullet window, source +
# mirror] L2[AC2 t8 regex survives in both follow-up passages + the
# Model(s)->Qwen Dense tick-instruction is gone + each cites Board facts]
# L3[AC3 call-shapes add_checklist row inverted: no "when the board rules did
# not" remedy framing, names the human-asked use + the duplicate consequence]
# L4[AC4 no absolute "cannot be deleted" claim near checklist across the six
# guidance files + the REST DELETE route stated with DELETE + checklists/]
# L5[AC5 boards source<->mirror integrity + rulesync generate --check when
# resolvable] L6[AC6 the cf-178 admit line present AND load-bearing by
# fnmatch over the extracted case-union, controls stripped].
#
# Offline-deterministic: statics over the repo tree only — no dev-boards call,
# no board, no network. Mutant control per arm (a fabricated copy proves the
# checker is not vacuous), same discipline as tests/cf90-ledger/surface.sh.
#
# Usage:
#   bash tests/cf178-checklist-law/surface.sh          # L1..L6
#   bash tests/cf178-checklist-law/surface.sh L2 L6    # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BOARDS_SRC=".rulesync/skills/boards-lifecycle/SKILL.md"  # AD-504 C04: the five-checklists bullet moved with the Stage map into boards-lifecycle (AD-478 D02 split)
BOARDS_GEN=".opencode/skills/boards-lifecycle/SKILL.md"
WMCP_SKILL="skills/wekan/wekan-mcp/SKILL.md"
CALL_SHAPES="skills/wekan/wekan-mcp/references/call-shapes.md"
WAPI_SKILL="skills/wekan/wekan-api/SKILL.md"
WAPI_OPS="skills/wekan/wekan-api/references/wekan-mcp-ops.md"
GATE_SUITE="tests/agent-coord/gate.sh"
AGENTSMD_SUITE="tests/agent-coord/agents-md.sh"
RSS_SUITE="tests/agent-coord/rulesync-surface.sh"
TICKET_DIR=".agents/plans/2026/2026-12-cf-178-feat-agent-context-checklists-reconcile-tuning"
ADMIT_TOKEN="$TICKET_DIR/*"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/cf178-checklist-law-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6; do WANT["l$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^l[1-6]$ ]] || fail "unknown check id '$a' (expected L1..L6)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- shared checker: the five-checklists-bullet law window (L1) ------------------
# The window runs from the five-standard-checklists bullet to the next top-level
# Board-facts bullet (`- Access:`), so the laws must sit where a board run meets
# them FIRST (AC1), not in the follow-up sections a reader may never reach.
cat >"$TMP/law.py" <<'PY'
import re, sys
path = sys.argv[1]
text = open(path, encoding="utf8").read()
m = re.search(r"(?ms)^- The five standard checklists on every card.*?(?=^\s*- \*\*|^## |\Z)", text)
if not m:
    print("no five-standard-checklists bullet found (harness drift — locate the bullet, not a line number)")
    sys.exit(1)
win = m.group(0)
errs = []
# law 1: never add_checklist for the standard five
if not re.search(r"(?i)(never|do NOT|don't)[^\n]{0,80}`?add_checklist", win):
    errs.append("law 1 missing: no never-add_checklist sentence in the five-checklists bullet window")
elif not re.search(r"(?i)standard", win):
    errs.append("law 1 incomplete: the add_checklist prohibition is not scoped to the standard sets")
# law 2: never tick an item the human did not request for that card
if not (re.search(r"(?i)never[^\n]{0,80}tick", win)
        or re.search(r"(?i)tick[^\n]{0,160}(did not|not[^\n]{0,30}(requested|asked))", win)):
    errs.append("law 2 missing: no tick-un-requested sentence (tokens `tick` + `did not`/`not … request`) in the window")
# the sanctioned exception is named, not theoretical (C06 cites this sentence as
# the Running Pipelines checklist's authority; DECISIONS D13 OQ-20). AD-296
# C06 re-pin (2026-12-17): the control-card checklist is RENAMED from
# `Pipelines` to `Running Pipelines` — C05 left the old token alone on purpose
# (see chunks/C05.md "## Tests"); the needle moves here, in C06's re-pin.
if not (re.search(r"(?i)non-standard", win) and "Running Pipelines" in win and ("Pipeline Control" in win or "control card" in win)
        and re.search(r"(?i)(asked|requested)", win)):
    errs.append("the sanctioned exception is not stated (the window must name the owner-requested non-standard `Running Pipelines` checklist on the `Pipeline Control` card as the real case)")
# even the sanctioned case: no standard set hand-added, no default_checked passed
mdc = [mm.start() for mm in re.finditer(r"default_checked", win)]
for pos in mdc:
    if not re.search(r"(?i)(never|without|do NOT)", win[max(0, pos - 160):pos]):
        errs.append(f"`default_checked` appears without a preceding never/without in the window (the instruction shape C01 removes): {win[max(0,pos-80):pos+40]!r}")
# The creation-law half is asserted UNCONDITIONALLY (review minor 2): inside the
# old `if mdc:` guard a copy that deleted the never-`default_checked` sentence
# entirely left no token, skipped the block, and passed — only a re-added
# instruction was caught, silence was not. Presence must stand on its own.
if not re.search(r"(?i)(never|without)[^\n]{0,120}default_checked", win):
    errs.append("no never-pass-default_checked sentence in the window")
if errs:
    print("; ".join(errs))
    sys.exit(1)
print("law-ok")
PY

# --- shared checker: follow-up/friction passages (L2) -----------------------------
cat >"$TMP/passages.py" <<'PY'
# t8-compatible never-add_checklist regex (the identical pattern lives at
# tests/cf90-ledger/surface.sh:357 and is consumed by its t8 HOLD arm — keep
# them in lockstep or a rewrite that loses the token reddens HERE first instead
# of at the cf90 suite's next review).
import re, sys
path, which = sys.argv[1], sys.argv[2]
text = open(path, encoding="utf8").read()
if which == "mechanics":
    m = re.search(r"(?ms)^## Follow-up cards.*?(?=^## Friction follow-up)", text)
else:
    m = re.search(r"(?ms)^## Friction follow-up.*?(?=^## |\Z)", text)
if not m:
    print(f"passage {which} not found"); sys.exit(1)
win = m.group(0)
errs = []
if not re.search(r"(?i)(never|do NOT|don't)[^\n]{0,40}`?add_checklist", win):
    errs.append("lost the t8-matching never/do NOT …add_checklist line")
# Verb->Model(s) ban, window {0,90} (measured 2026-12-06, review round 1): the
# pre-C01 friction sentence ("… check the answers the friction context already
# knows via `toggle_checklist_item` (typically … Model(s) `Qwen Dense`)") sits
# 62 chars from its nearest verb END to Model(s) (67 from the verb START — the
# cf178 review measured the latter; both exceed the original {0,60}, which is
# why that window never caught the very instruction AC2 removes). Do NOT
# retune below 90: the ban must cover the real sentence under either counting.
# Widening the window only ever strengthens the ban (a superset of what
# {0,60} rejected).
if re.search(r"(?i)(pass|check|toggle)[^\n]{0,90}Model\(s\)[^\n]{0,40}Qwen Dense", win):
    errs.append("still instructs ticking Model(s) -> Qwen Dense (AC2: ticks are the human's, or the sentence must name the user asked)")
if not re.search(r"(?i)board[- ]facts|boards-lifecycle", win):  # AD-504 C04: the Creation law home split into boards-lifecycle
    errs.append("does not cite the Board-facts law (cite-don't-restate, DECISIONS P2)")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("ok")
PY

# --- L1: both laws live inside the five-checklists bullet (AC1) -------------------
if want l1; then
  for f in "$BOARDS_SRC" "$BOARDS_GEN"; do
    [ -f "$f" ] || fail "L1[AC1]: $f missing (harness fault)"
    python3 "$TMP/law.py" "$f" \
      || fail "L1[AC1]: $f's five-checklists bullet window lacks the C01 law (designed red until C01 lands: both laws + the named Running Pipelines exception + the no-default_checked sentence live in the bullet's own lead-in, AC1)"
  done
  # Mutant control: strip the tick-law sentence from a copy — the same checker
  # must reject it (proves the arm is not satisfied by law 1 alone). The plant
  # anchors at `Never tick …` (review minor 1): the earlier `[^.]*tick[^.]*`
  # first matched the bullet lead-in (the `tick` inside "upgrade-ticket") and
  # the stripped copy reddened on ANCHOR LOSS, not on the law-2 test. The
  # control now requires the rejection reason to name law 2, so a plant that
  # hits the wrong sentence reddens too.
  python3 - "$BOARDS_SRC" "$TMP/l1-notick.md" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
# sentence-level strip: drop the law-2 ("Never tick a checklist item …")
# sentence inside the window
w = re.search(r"(?ms)^- The five standard checklists on every card.*?(?=^\s*- \*\*|^## |\Z)", text)
if not w:
    sys.exit(3)
win = w.group(0)
m2 = re.search(r"(?i)Never tick[^.]*\.", win)
if not m2:
    print("no Never-tick sentence to strip in the live window (the live arm reddens first)"); sys.exit(1)
stripped = win.replace(m2.group(0), "", 1)
open(sys.argv[2], "w", encoding="utf8").write(text.replace(win, stripped, 1))
PY
  [ -s "$TMP/l1-notick.md" ] || fail "L1 control: could not fabricate the no-tick copy (only expected when the live arm is already red — then the control runs post-C01)"
  rc=0
  python3 "$TMP/law.py" "$TMP/l1-notick.md" >"$TMP/l1-ctl.out" 2>&1 || rc=$?
  [ "$rc" -ne 0 ] || fail "L1 control: a window with the tick-law sentence removed STILL passes — law 2 is not actually checked"
  grep -q "law 2 missing" "$TMP/l1-ctl.out" \
    || fail "L1 control: the stripped copy reddened for the wrong reason ($(cat "$TMP/l1-ctl.out")) — the plant did not hit the law-2 sentence"
  ok "L1[AC1]: the five-checklists bullet window carries both laws (never add_checklist for the standard five; never tick what the human did not ask for), names the sanctioned non-standard \`Running Pipelines\`/\`Pipeline Control\` exception, and passes no default_checked — source and mirror; a Never-tick-sentence-stripped copy is rejected naming law 2"
fi

KICKOFF_SRC=".rulesync/skills/boards-kickoff/SKILL.md"
KICKOFF_GEN=".opencode/skills/boards-kickoff/SKILL.md"
# --- L2: the two follow-up passages (AC2) -----------------------------------------
if want l2; then
  for f in "$KICKOFF_SRC" "$KICKOFF_GEN"; do
    for p in mechanics friction; do
      python3 "$TMP/passages.py" "$f" "$p" \
        || fail "L2[AC2]: $f ($p passage) fails the C01 contract (designed red until C01 lands: keep the t8-matching never-add_checklist line, drop the tick-the-answers instruction, cite the Board-facts law)"
    done
  done
  # Mutant control: re-insert the removed tick instruction into a copy of the
  # friction passage — the Model(s)->Qwen Dense instruction arm must bite.
  # The plant carries the pre-C01 forbidden tail verbatim ("check the answers
  # the friction context already knows via … Model(s) `Qwen Dense`", boards
  # SKILL.md:606 at 6c22837^); only its lead-in is paraphrased, so the control
  # proves the ban catches the REAL instruction it replaced.
  python3 - "$KICKOFF_SRC" "$TMP/l2-retick.md" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
m = re.search(r"(?ms)(^## Friction follow-up.*?)(?=^## |\Z)", text)
if not m:
    sys.exit(3)
plant = "\nBefore you leave, check the answers the friction context already knows via `toggle_checklist_item` (typically Services `agent context`, Type `chore`, Model(s) `Qwen Dense`).\n"
open(sys.argv[2], "w", encoding="utf8").write(text.replace(m.group(1), m.group(1) + plant, 1))
PY
  grep -q 'Qwen Dense' "$TMP/l2-retick.md" \
    || fail "L2 control: could not plant the re-tick sentence (fixture fault)"
  python3 "$TMP/passages.py" "$TMP/l2-retick.md" friction >/dev/null 2>&1 \
    && fail "L2 control: a friction passage re-instructing Model(s) -> Qwen Dense ticking still passes — the instruction ban is vacuous"
  ok "L2[AC2]: both follow-up homes keep the cf90-t8-matching never-add_checklist line, carry no Model(s)->Qwen Dense tick instruction, and cite the Board-facts law — with a planted re-tick sentence caught"
fi

# --- L3: the call-shapes add_checklist row is inverted (AC3) ----------------------
if want l3; then
  [ -f "$CALL_SHAPES" ] || fail "L3[AC3]: $CALL_SHAPES missing (harness fault)"
  # Shared checker file (not an inline heredoc) so the mutant control runs the
  # SAME live checker against the fabricated row — the earlier inline control
  # only asserted the ban phrase exists in the fixture, exiting 0 exactly when
  # the plant worked, so its `&& fail` was inverted and could never fire.
  cat >"$TMP/callshapes.py" <<'PY'
import re, sys
row = next((l for l in open(sys.argv[1], encoding="utf8") if l.startswith("| `add_checklist`")), None)
if row is None:
    print("no add_checklist tool row found"); sys.exit(1)
errs = []
if re.search(r"(?i)when the board rules did not", row):
    errs.append("still presents add_checklist as the remedy for 'the board rules did not' (the guidance hole AD-177 fell into)")
if not re.search(r"(?i)(non-standard|asked for)", row):
    errs.append("does not name the two legitimate uses (a NON-standard checklist the human asked for; a pre-rule card the human asked to backfill)")
if not re.search(r"(?i)duplicat", row):
    errs.append("does not state the duplicate consequence on the AI-Dev board")
if not re.search(r"(?i)boards", row):
    errs.append("does not cite the boards law (cite-don't-restate)")
if errs:
    print("; ".join(errs)); sys.exit(1)
print("ok")
PY
  python3 "$TMP/callshapes.py" "$CALL_SHAPES" \
    || fail "L3[AC3]: $CALL_SHAPES's add_checklist row is not the C01 shape (designed red until C01 lands the inversion)"
  # Mutant control: reinstate the pre-C01 row text in a copy.
  python3 - "$CALL_SHAPES" "$TMP/l3-oldrow.md" <<'PY'
import sys
lines = open(sys.argv[1], encoding="utf8").read().splitlines(keepends=True)
for i, l in enumerate(lines):
    if l.startswith("| `add_checklist`"):
        lines[i] = ("| `add_checklist` | `board_id`, `card_id`, `title` | `items` (list of titles) | "
                    "`{id, title, items_added}` — the manual way to add a checklist when the board rules did not "
                    "(rules are never retroactive). | source-only |\n")
        break
else:
    sys.exit(3)
open(sys.argv[2], "w", encoding="utf8").write("".join(lines))
PY
  grep -q 'when the board rules did not' "$TMP/l3-oldrow.md" \
    || fail "L3 control: could not reinstate the original row (fixture fault)"
  python3 "$TMP/callshapes.py" "$TMP/l3-oldrow.md" >/dev/null 2>&1 \
    && fail "L3 control: the pre-C01 row text still passes the real inverted checker — the ban is vacuous"
  ok "L3[AC3]: call-shapes' add_checklist row names only the human-asked/backfill uses, states the duplicate consequence and cites boards — the 'board rules did not' remedy framing is gone (planted-original control caught)"
fi

# --- L4: agent-scoped deletion truth (AC4) ----------------------------------------
if want l4; then
  if ! python3 - "$BOARDS_SRC" "$BOARDS_GEN" "$WMCP_SKILL" "$CALL_SHAPES" "$WAPI_SKILL" "$WAPI_OPS" <<'PY'
import re, sys
files = sys.argv[1:]
bad = []
rest_hits = 0
for f in files:
    for i, line in enumerate(open(f, encoding="utf8"), 1):
        if re.search(r"(?i)(cannot|can'?t|impossible to)[^\n]{0,24}(be )?delet", line) and "checklist" in line.lower():
            bad.append(f"{f}:{i}: absolute deletion claim: {line.strip()[:120]}")
        if "DELETE" in line and "checklists/" in line:
            rest_hits += 1
if bad:
    print("; ".join(bad)); sys.exit(1)
if rest_hits == 0:
    print("no line states the raw-REST checklist delete (needs `DELETE` + `checklists/`) — the R1 Q3 correction that makes the law prevention-for-agents, not a platform claim")
    sys.exit(1)
print("ok")
PY
  then fail "L4[AC4]: the six touched guidance files fail the deletion-truth contract (designed red until C01 lands: no absolute 'cannot be deleted' claim near 'checklist', and the raw-REST DELETE route stated at least once)"; fi
  # Mutant control (runs once the live state has REST lines): copy the whole
  # file set, strip every `DELETE`+`checklists/` line from the copies, and the
  # positive half must redden. Proves the arm counts the REST sentence, not
  # just the absence of bad claims.
  mkdir -p "$TMP/l4set"
  if python3 - "$TMP/l4set" "$BOARDS_SRC" "$BOARDS_GEN" "$WMCP_SKILL" "$CALL_SHAPES" "$WAPI_SKILL" "$WAPI_OPS" <<'PY'
import os, sys
dst_dir = sys.argv[1]
stripped = 0
for i, f in enumerate(sys.argv[2:]):
    lines = open(f, encoding="utf8").read().splitlines(keepends=True)
    kept = []
    for l in lines:
        if "DELETE" in l and "checklists/" in l:
            stripped += 1
            continue
        kept.append(l)
    # flat unique names: three of the six files are all titled SKILL.md
    open(os.path.join(dst_dir, f"{i:02d}-{os.path.basename(f)}"), "w", encoding="utf8").write("".join(kept))
# a stripped copy set that never contained the line proves nothing
sys.exit(0 if stripped else 3)
PY
  then
    if python3 - "$TMP/l4set"/*.md <<'PY' >/dev/null 2>&1
import re, sys
rest = 0
for f in sys.argv[1:]:
    for line in open(f, encoding="utf8"):
        if "DELETE" in line and "checklists/" in line:
            rest += 1
sys.exit(0 if rest else 1)
PY
    then fail "L4 control: with every DELETE …checklists/ line stripped the checker still reports the REST route — the positive half is vacuous"; else ok "L4 control: the stripped file set reddens the REST-route half (the arm counts the sentence, not just the absence of bad claims)"; fi
  else
    printf 'note: L4 control deferred — no DELETE …checklists/ line exists yet (the live arm is already red for exactly that reason)\n'
  fi
  ok "L4[AC4]: no absolute checklist-deletion claim survives in the six guidance files, and the raw-REST DELETE …/checklists/ route is stated (prevention is the AGENT path; the ghosts are owner-recoverable — P1)"
fi

# --- L5: source<->mirror integrity + regeneration contract (AC5) ------------------
if want l5; then
  cat >"$TMP/pairsync.py" <<'PY'
# cf96/cf140 pairsync convention: parsed frontmatter (the shared key set) plus
# verbatim body — the mirror is generator output, never a hand-edit target.
import re, sys, yaml
src, gen = sys.argv[1], sys.argv[2]
def parts(path):
    text = open(path).read()
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
    assert m, f"{path}: no parsable frontmatter"
    return yaml.safe_load(m.group(1)), m.group(2).strip("\n") + "\n"
f1, b1 = parts(src); f2, b2 = parts(gen)
n = lambda f: {k: f.get(k) for k in ("name", "description", "metadata", "disable-model-invocation")}
if b1 != b2:
    print("body drift between source and generated mirror"); sys.exit(1)
if n(f1) != n(f2):
    print("frontmatter drift between source and generated mirror"); sys.exit(1)
PY
  python3 "$TMP/pairsync.py" "$BOARDS_SRC" "$BOARDS_GEN" \
    || fail "L5[AC5]: the boards source/generated pair is out of sync — regenerate (npx --yes rulesync@37.0.0 generate), never hand-edit .opencode/skills/"
  RS=""
  if command -v rulesync >/dev/null 2>&1; then
    RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then
    RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    printf 'skip: L5 rulesync generate --check not resolvable here (PATH or npx cache) — skipped with warning (M6/t14 precedent)\n'
    ok "L5[AC5]: boards pair honest; generate --check skipped with warning"
  else
    timeout 300 $RS generate --check >"$TMP/rscheck.log" 2>&1 \
      || { tail -n 20 "$TMP/rscheck.log" >&2; fail "L5[AC5]: rulesync generate --check is not clean — sources and generated output are not committed together"; }
    ok "L5[AC5]: boards pair honest and rulesync generate --check is clean"
  fi
fi

# --- L6: the three scope admits carry the cf-178 line, load-bearing (AC6) ---------
if want l6; then
  # cf140-drift d5's method: extract each suite's scope-union case block, prove
  # with fnmatch (bash-case glob semantics) that this ticket's plan-folder paths
  # are admitted ONLY through the cf-178 line — the line is what carries it.
  cat >"$TMP/admit.py" <<'PY'
# Extract EVERY `case "<var>" in … esac` block of one suite whose body carries
# plan-folder admits — gate.sh t14/agents-md.sh c7 anchor on `case "$p" in`,
# rulesync-surface.sh c8_admits on `case "$1" in`, so the anchor takes any
# variable name — parse its |-separated glob set (terminators: `) : ;;` as in
# gate.sh t14/agents-md.sh c7, `) return 0 ;;` as in rulesync-surface.sh
# c8_admits), then answer present/stripped admission questions. Quote chars are
# stripped wholesale (the union's ".github/"-quote shape).
import fnmatch, re, sys

CASE_ANCHOR = re.compile(r'case "\$[A-Za-z0-9_]+" in')

def blocks(text):
    out = []
    pos = 0
    while True:
        m = CASE_ANCHOR.search(text, pos)
        if not m:
            return out
        i = m.end()
        j = min((x for x in (text.find(") : ;;", i), text.find(") return 0 ;;", i), text.find("esac", i)) if x >= 0), default=-1)
        if j < 0:
            return out
        body = text[i:j]
        if ".agents/plans/2026/" in body:
            lines = body.rstrip("\n").split("\n")
            if lines and lines[-1].endswith(")"):
                lines[-1] = lines[-1][:-1]
            b = "\n".join(lines).replace("\\\n", " ")
            pats = [p.strip().replace('"', "") for p in b.split("|")]
            out.append([p for p in pats if p])
        pos = j + 1

def main():
    suite, mode, token = sys.argv[1], sys.argv[2], sys.argv[3]
    paths = sys.argv[4:]
    pats = []
    for b in blocks(open(suite, encoding="utf8").read()):
        pats.extend(b)
    # (the former `present =` line referenced an undefined `tok` — a NameError
    # on any non-empty pattern set — and its value was never read; `hit` is the
    # surviving token-in-patterns test.)
    hit = any(token in p for p in pats)
    if mode == "present":
        assert hit, f"{suite}: the cf-178 admit token {token!r} is missing from the scope union"
        for p in paths:
            assert any(fnmatch.fnmatchcase(p, pat) for pat in pats), \
                f"{suite}: the union does not admit {p} — the line is present but not load-bearing"
    elif mode == "stripped":
        assert not hit, f"{suite}: the strip did not remove the cf-178 line — fixture fault"
        for p in paths:
            assert not any(fnmatch.fnmatchcase(p, pat) for pat in pats), \
                f"{suite}: with the cf-178 line stripped the union STILL admits {p} — the line is decoration, not the admit"
    print("ok")

main()
PY
  cat >"$TMP/stripcopy.py" <<'PY'
import sys
src, dst, token = sys.argv[1], sys.argv[2], sys.argv[3]
t = open(src, encoding="utf8").read()
if token not in t:
    print(f'control fault: {token!r} absent from {src} — the live pin is vacuous'); sys.exit(3)
open(dst, "w", encoding="utf8").write(t.replace(token, ""))
PY
  DOCS=(
    "$TICKET_DIR/2026-12-06-feat-agent-context-checklists-reconcile-tuning.md"
    "$TICKET_DIR/STATE.json"
    "$TICKET_DIR/DECISIONS.md"
    "$TICKET_DIR/chunks/C01.md"
    "$TICKET_DIR/tests-note-never-written.txt"
  )
  for suite in "$GATE_SUITE" "$AGENTSMD_SUITE" "$RSS_SUITE"; do
    grep -qF "$ADMIT_TOKEN" "$suite" \
      || fail "L6[AC6]: $suite's scope union lacks the cf-178 plan-folder line \`$ADMIT_TOKEN\` (designed red until C01 lands the admits — every later chunk's gate run reads through it, DECISIONS P12)"
    python3 "$TMP/admit.py" "$suite" present "$ADMIT_TOKEN" "${DOCS[@]}" \
      || fail "L6[AC6]: $suite's extracted union does not admit this ticket's docs paths (fnmatch load-bearing check, cf140-drift d5 method)"
    python3 "$TMP/stripcopy.py" "$suite" "$TMP/strip-$(basename "$suite")" "$ADMIT_TOKEN" \
      || fail "L6 control: could not fabricate the stripped copy of $suite (fixture fault)"
    python3 "$TMP/admit.py" "$TMP/strip-$(basename "$suite")" stripped "$ADMIT_TOKEN" "${DOCS[@]}" \
      || fail "L6 control: with the cf-178 line stripped, $suite still admits the paths — the line is not load-bearing (or another line already swallows this folder)"
  done
  # The fail-message enumerations name the cf-178 admit in the same arm
  # (gate.sh t14 / agents-md.sh c7 render the admit list in their *) fail text;
  # rulesync-surface.sh c8 returns 1 to a generic caller message — no text duty).
  grep -A2 '^      \*) fail "t14' "$GATE_SUITE" | grep -q 'cf-178' \
    || fail "L6[AC6]: gate.sh t14's fail message does not enumerate the cf-178 admit (the chunk task pairs the case line with its fail-message enumeration)"
  grep -A2 '^      \*) fail "c7' "$AGENTSMD_SUITE" | grep -q 'cf-178' \
    || fail "L6[AC6]: agents-md.sh c7's fail message does not enumerate the cf-178 admit"
  ok "L6[AC6]: all three per-ticket scope unions carry the cf-178 plan-folder line, the extracted fnmatch sets admit this ticket's paths ONLY through it (stripped copies stop admitting), and the two message-bearing arms name it"
fi

printf 'PASS: cf-178 C01 checklist-law + scope-admit checks (%d ok)\n' "$checks"
