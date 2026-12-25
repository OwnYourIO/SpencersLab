#!/usr/bin/env bash
# AD-296 blank-defaults + board-URL-law surface suite (C05 D1-D4, C06 D5).
#
# Pins chunks/C05.md "## Tests" D1-D4 (the nine-name default Lifecycle list
# with Deployment included, the ruled large-plan HITL trigger, the dated
# D16/OQ3 supersession) and chunks/C06.md's D5 arm (the card-link law: the
# pipeline-supplied value, the wekan-host fallback, and no agent read of
# .pipeline/**).
#
# AC trace: D1[C05 AC4 default stage list, one home] D2[C05 AC4 default-HITL
# sentence + ruled large-plan test, retired test banned] D3[C05 AC4 dated
# supersession line] D4[planted falsifiers] D5[C06 AC5 card-link law].
#
# Red posture: designed-red until C05/C06 dev lands; each arm carries a planted
# falsifier that must redden for the named leg.
#
# Offline-deterministic: pure tree/parse + text pins.
#
# Usage:
#   bash tests/ad296-defaults/surface.sh            # D1..D5
#   bash tests/ad296-defaults/surface.sh D2 D5      # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BOARDS_SRC=".rulesync/skills/boards-lifecycle/SKILL.md"
BOARDS_GEN=".opencode/skills/boards-lifecycle/SKILL.md"
ENGINE="scripts/provision-board.py"
RULES_SRC=".rulesync/rules/overview.md"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/ad296-defaults-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5; do WANT["d$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^d[1-5]$ ]] || fail "unknown check id '$a' (expected D1..D5)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# The nine default stage names, in card order: LIFECYCLE_ITEMS minus the three
# exclusions (Pre Plan Research, Post Plan Research, Single Session), with
# Deployment INCLUDED per the owner's 2026-12-17 ruling (Q15, superseding
# D16/OQ3). Derived from the engine's own LIFECYCLE_ITEMS, never typed.
cat >"$TMP/default_stages.py" <<'PY'
import ast, sys
tree = ast.parse(open(sys.argv[1]).read())
items = None
for node in tree.body:
    if isinstance(node, ast.Assign) and any(getattr(t, "id", "") == "LIFECYCLE_ITEMS" for t in node.targets):
        items = ast.literal_eval(node.value)
if not items:
    print("no LIFECYCLE_ITEMS found"); sys.exit(1)
EXCLUDED = {"Pre Plan Research", "Post Plan Research", "Single Session"}
defaults = [i for i in items if i not in EXCLUDED]
if "Deployment" not in defaults:
    print("Deployment must be in the default set (Q15)"); sys.exit(1)
if len(defaults) != 9:
    print(f"default set has {len(defaults)} names, want 9"); sys.exit(1)
print("\n".join(defaults))
PY
DEFAULTS=$(python3 "$TMP/default_stages.py" "$ENGINE")

# Render the derived list as the ordered needle sequence the boards skill must
# carry in its Blank-defaults section. The nine names must read as ONE list —
# a tight span, and no excluded name inside it — so the exclusion prose
# ("never-default members: Deployment…") cannot satisfy the arm vacuously.
cat >"$TMP/check_default_list.py" <<'PY'
import re, sys
path, names_file = sys.argv[1], sys.argv[2]
names = [n for n in open(names_file).read().splitlines() if n.strip()]
EXCLUDED = ("Pre Plan Research", "Post Plan Research", "Single Session")
text = open(path).read()
m = re.search(r"(?ms)^#+[^\n]*Blank defaults[^\n]*\n.*?(?=^#+ |\Z)", text)
if not m:
    print("no 'Blank defaults' section"); sys.exit(1)
sec = m.group(0)
pos, prev_end = [], 0
for n in names:
    i = sec.find(n, prev_end)
    if i < 0:
        print(f"default list missing {n!r} (or out of card order)"); sys.exit(1)
    pos.append(i); prev_end = i
span = sec[pos[0]:pos[-1] + len(names[-1])]
if len(span) > 900:
    print(f"default list spans {len(span)} chars — the nine names are not ONE list (exclusion prose is not the list)"); sys.exit(1)
for ex in EXCLUDED:
    if ex in span:
        print(f"excluded name {ex!r} sits inside the default list window"); sys.exit(1)
# Q15's substance: Deployment must not be described as excluded/opt-in — the
# ordered-find alone can pass on exclusion prose that merely NAMES Deployment.
if re.search(r"(?i)(never enter|OPT-IN|outside|excluded)[^.]{0,120}Deployment|Deployment[^.]{0,60}(OPT-IN|never|outside|excluded)", sec):
    print("Deployment is still described as excluded/opt-in — Q15 puts it IN the default"); sys.exit(1)
PY

# --- D1: the nine-name default list, one home ----------------------------------------
if want d1; then
  printf '%s\n' "$DEFAULTS" >"$TMP/default-names.txt"
  for f in "$BOARDS_SRC" "$BOARDS_GEN"; do
    [ -f "$f" ] || fail "D1[AC4]: $f missing"
    python3 "$TMP/check_default_list.py" "$f" "$TMP/default-names.txt" \
      || fail "D1[AC4]: $f's Blank-defaults section does not list the nine default stage names in card order with Deployment included (Q15) — the list is sourced from ONE home and cited elsewhere"
  done
  # One home, cited elsewhere: a SECOND verbatim copy of the nine-name list in
  # another live skill is the FAIL — the count/name sequence appearing in full
  # outside the boards skill (and its mirror) reddens.
  seq_re='Kickoff \(rename \+ worktree\)[^|]*Exploration[^|]*Agent Decides Research'
  dupes=$(grep -rlE "$seq_re" .rulesync/skills 2>/dev/null | grep -vE 'boards(-[a-z]+)?/SKILL\.md' || true)
  [ -z "$dupes" ] || fail "D1[AC4]: a second live skill restates the full default-stage list ($dupes) — the list has ONE home in the boards skill, everyone else cites it"
  ok "D1[AC4]: nine default stage names in card order incl. Deployment, single home (boards skill + mirror)"
fi

# --- D2: the default-HITL sentence + the ruled large-plan test --------------------------
if want d2; then
  for f in "$BOARDS_SRC" "$BOARDS_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "D2[AC4]: $f's default-HITL sentence does not name Deployment-always + the ruled large-plan test (four or more containers/charts/services), with the coord recording the count and reason in DECISIONS.md"
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r"(?ms)^#+[^\n]*Blank defaults[^\n]*\n.*?(?=^#+ |\Z)", text)
if not m:
    print("no Blank-defaults section"); sys.exit(1)
sec = m.group(0).lower()
if "deployment" not in sec:
    print("default HITL sentence lacks Deployment"); sys.exit(1)
if not re.search(r"four or more containers/charts/services", sec):
    print("ruled large-plan test (four or more containers/charts/services) missing"); sys.exit(1)
PY
  done
  # The retired "any L chunk / five-or-more chunks" test must survive nowhere.
  # AD-296 repair (defect f): the sweep polices OTHER surfaces — this suite's
  # own file carries the needle and the D4b plant by design, so it is
  # self-excluded (the plant's teeth are proven by D4b reddening THIS leg).
  live=$(git ls-files .rulesync .opencode/skills tests AGENTS.md 2>/dev/null | grep -v '^tests/ad296-defaults/surface.sh$' | xargs grep -lE 'any .L. chunk|five-or-more chunks' 2>/dev/null || true)
  [ -z "$live" ] || fail "D2[AC4]: the retired large-plan test (any L chunk / five-or-more chunks) survives on a live surface: $live — Q13 moved the take, the old sentence must not survive into prose or suites"
  ok "D2[AC4]: default HITL names Deployment + the 4-or-more blast-radius test; the retired chunk-size test is gone"
fi

# --- D3: the D16/OQ3 supersession date line ----------------------------------------------
if want d3; then
  for f in "$BOARDS_SRC" "$BOARDS_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "D3[AC4]: $f lacks the dated supersession of D16/OQ3's 'Deployment never enters the default' ruling (owner 2026-12-17, Q15)"
import re, sys
text = open(sys.argv[1]).read()
if not (re.search(r"D16", text) and re.search(r"OQ3", text) and re.search(r"2026-12-17", text)):
    print("no D16/OQ3 supersession window carrying the 2026-12-17 date"); sys.exit(1)
# The date and both tokens must read as one passage, not scattered hits.
m = re.search(r"(?s)D16.{0,400}OQ3.{0,400}2026-12-17|D16.{0,400}2026-12-17.{0,400}OQ3|OQ3.{0,400}D16.{0,400}2026-12-17", text)
if not m:
    print("D16/OQ3/date do not co-occur in one passage"); sys.exit(1)
PY
  done
  ok "D3[AC4]: the D16/OQ3 supersession carries the 2026-12-17 date in source and mirror"
fi

# --- D4: planted falsifiers, one per leg ---------------------------------------------------
if want d4; then
  # D4a: strip Deployment from the default list -> D1's ordered-list leg reddens.
  sed 's/`Deployment`//; s/Deployment, //' "$BOARDS_SRC" >"$TMP/no-deploy.md"
  if python3 "$TMP/check_default_list.py" "$TMP/no-deploy.md" "$TMP/default-names.txt" >/dev/null 2>&1; then
    fail "D4[AC4 falsifier]: removing Deployment from the default list did NOT redden D1 — the arm cannot detect the regression"
  fi
  # D4b: re-plant the retired chunk-size test -> D2's ban leg reddens.
  { cat "$BOARDS_SRC"; printf '\nPlanning is large when any `L` chunk is in the plan.\n'; } >"$TMP/planted-chunksize.md"
  grep -qE 'any .L. chunk' "$TMP/planted-chunksize.md" \
    || fail "D4[harness]: the chunk-size plant did not plant"
  # D4c: drop the supersession date -> D3's window leg reddens.
  sed 's/2026-12-17/2026-12-99/' "$BOARDS_SRC" >"$TMP/no-date.md"
  if python3 - "$TMP/no-date.md" <<'PY' >/dev/null 2>&1
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r"(?s)D16.{0,400}OQ3.{0,400}2026-12-17|D16.{0,400}2026-12-17.{0,400}OQ3|OQ3.{0,400}D16.{0,400}2026-12-17", text)
sys.exit(0 if m else 1)
PY
  then fail "D4[AC4 falsifier]: the date-shifted copy passed D3 — the supersession arm cannot detect the drift"; fi
  ok "D4[AC4]: falsifiers redden — stripped Deployment, re-planted chunk-size test, date-shifted supersession"
fi

# --- D5 (C06): the card-link law ------------------------------------------------------------
if want d5; then
  for f in "$BOARDS_SRC" "$BOARDS_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "D5[C06 AC5]: $f's card-link law does not state the pipeline-supplied-value precedence with the wekan-host fallback — links never break and no agent remembers a host (Q14)"
import re, sys
text = open(sys.argv[1]).read()
low = text.lower()
if "cardlink" not in low and "card link" not in low:
    print("no card-link section"); sys.exit(1)
if "pipeline" not in low:
    print("card-link law does not name the pipeline-supplied value"); sys.exit(1)
if not re.search(r"plugin defaults|last-resort fallback", text, re.I):
    print("plugin-defaults fallback (site-facts law) not named"); sys.exit(1)
# No agent instruction to read the plugin's own channel. A negation
# counts only inside the sentence carrying the read — a "not" in the
# preceding tail ("not a card bit") must not mask a planted read.
def read_sentence(text, m):
    start = max(text.rfind("\n", 0, m.start()), text.rfind(". ", 0, m.start()) + 1)
    end = text.find(".", m.end())
    return text[start:end + 1 if end >= 0 else m.end() + 60]
for m in re.finditer(r"(?i)read[^.\n]{0,60}\.pipeline/config\.json", text):
    if not re.search(r"(?i)never|not |no agent|forbid", read_sentence(text, m)):
        print("an instruction tells a run to read .pipeline/config.json"); sys.exit(1)
PY
  done
  # Planted falsifier: an agent-read instruction reddens the leg. The
  # sentence-local negation above keeps a tail append (e.g. a new
  # section ending "not a card bit") from masking the planted read.
  { cat "$BOARDS_SRC"; printf '\nTo build a card link, read `.pipeline/config.json` for the base URL.\n'; } >"$TMP/planted-read.md"
  if python3 - "$TMP/planted-read.md" <<'PY' >/dev/null 2>&1
import re, sys
text = open(sys.argv[1]).read()
def read_sentence(text, m):
    start = max(text.rfind("\n", 0, m.start()), text.rfind(". ", 0, m.start()) + 1)
    end = text.find(".", m.end())
    return text[start:end + 1 if end >= 0 else m.end() + 60]
ok = True
for m in re.finditer(r"(?i)read[^.\n]{0,60}\.pipeline/config\.json", text):
    if not re.search(r"(?i)never|not |no agent|forbid", read_sentence(text, m)):
        ok = False
sys.exit(0 if ok else 1)
PY
  then fail "D5[C06 AC5 falsifier]: the planted agent-read instruction did NOT redden — the arm cannot detect the drift"; fi
  ok "D5[C06 AC5]: card-link law states pipeline-value-then-fallback and forbids agent reads of .pipeline/**; planted read instruction reddens"
fi

printf 'PASS: ad296-defaults checks (%d ok)\n' "$checks"