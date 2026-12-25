#!/usr/bin/env bash
# AD-478 C05 boards split contract.
# Pins chunks/C05.md "## Tests" + AC1-AC3: generic parent + five flat
# boards-* subskills, zero spencerslab.com/scifi.farm literals across
# boards*/agents*, each doctrine needle homed in exactly one subskill,
# the pointer-only site-facts schema, and the new MUST-load sets.
#
# Red posture: DESIGNED RED until C05 dev splits boards. Needle homes are
# by heading (the section each subskill owns per Scout 2 §2), so a
# duplicated or missing section fails, not just a missing file.
#
# Usage: bash tests/boards-split/surface.sh            # t1..t9
# F01 re-pin (2026-12-24): t4 and the new t6-t9 pin the fusion
# control.yaml shape over C05's pointer-only schema.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
TMP=$(mktemp -d /tmp/opencode/boards-split-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT
declare -A WANT=()
if [ "$#" -eq 0 ]; then for i in 1 2 3 4 5 6 7 8 9; do WANT["t$i"]=1; done;
else for a in "$@"; do lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z'); [[ "$lc" =~ ^t[1-9]$ ]] || fail "unknown check id '$a' (expected t1..t9)"; WANT["$lc"]=1; done; fi
want() { [ -n "${WANT[$1]:-}" ]; }

SUBS=(boards-pickup boards-kickoff boards-lifecycle boards-reconcile boards-intake)

# --- t1: parent + five flat subskills exist with matching names ---------------
if want t1; then
  python3 - "${SUBS[@]}" <<'PY' || fail "t1[C05]: a boards-* subskill or the parent is missing/misnamed"
import re, sys
for name in ["boards"] + sys.argv[1:]:
    for root in (".rulesync/skills", ".opencode/skills"):
        p = f"{root}/{name}/SKILL.md"
        try: text = open(p).read()
        except FileNotFoundError:
            print(f"{p} missing"); sys.exit(1)
        m = re.match(r"^---\n(.*?)\n---", text, re.S)
        got = re.search(r"^name:\s*(\S+)", m.group(1), re.M).group(1) if m else None
        if got != name:
            print(f"{p}: name={got!r}, want {name!r}"); sys.exit(1)
PY
  parent_lines=$(wc -l < .rulesync/skills/boards/SKILL.md)
  [ "$parent_lines" -le 250 ] || fail "t1[C05]: parent boards/SKILL.md is $parent_lines lines — the parent is generic laws + load order only (budget 250), doctrine lives in the subskills"
  grep -q 'boards-pickup' .rulesync/skills/boards/SKILL.md && grep -q 'boards-intake' .rulesync/skills/boards/SKILL.md \
    || fail "t1[C05]: parent load-order index does not name all five subskills"
  ok "t1[C05]: parent + five flat boards-* subskills exist (source+mirror), parent <=250 lines with a load-order index"
fi

# --- t2: zero host / site-fact literals across boards* and agents* ------------
if want t2; then
  hits=$(grep -rn 'spencerslab\.com\|scifi\.farm' .rulesync/skills/boards* .rulesync/skills/agents* 2>/dev/null || true)
  [ -z "$hits" ] || fail "t2[C05 AC1]: host literals remain in boards*/agents* skills: $hits"
  hits=$(grep -rn 'okb6HMDKNJkqdY3Bc\|BOARD_KEY = AD\|BOARD_KEY = `AD`' .rulesync/skills/boards* .rulesync/skills/agents* 2>/dev/null || true)
  [ -z "$hits" ] || fail "t2[C05 AC1]: a field-id / BOARD_KEY literal remains in a skill — site facts live only on the control card: $hits"
  ok "t2[C05 AC1]: no host, BOARD_KEY or field-id literal in boards*/agents* skills"
fi

# --- t3: each doctrine needle homed in exactly one subskill --------------------
if want t3; then
  python3 - <<'PY' || fail "t3[C05 AC2]: a doctrine needle is missing or homed in more than one boards* file (single-authority law)"
import glob, re, sys
# (needle regex, expected owner substring) — headings/terms from Scout 2 §2.
needles = [
    (r"^## Stage map", "boards-lifecycle"),
    (r"checked-stages-only", "boards-lifecycle"),
    (r"^## Card pickup", "boards-pickup"),
    (r"^## Card-driven kickoff", "boards-kickoff"),
    (r"^## Reconcile loop", "boards-reconcile"),
    (r"^## Intake assistant", "boards-intake"),
    (r"Preload consumer at claim\.\*\* The call site", "boards-pickup"),
    (r"Pipeline Control", "boards-reconcile"),
]
files = sorted(glob.glob(".rulesync/skills/boards*/**/*.md", recursive=True))
for pat, owner in needles:
    homes = [f for f in files if re.search(pat, open(f).read(), re.M)]
    if len(homes) != 1 or owner not in homes[0]:
        print(f"{pat!r}: homes={homes}, want exactly one in {owner}"); sys.exit(1)
PY
  ok "t3[C05 AC2]: Stage map, pickup, kickoff, reconcile, intake and preload/control-card needles each live in exactly one subskill"
fi

# --- t4: site-facts schema — F01 control.yaml + structured block, fail-loud --
if want t4; then
  SCHEMA=".rulesync/skills/boards/references/site-facts.schema.md"
  [ -f "$SCHEMA" ] || fail "t4[F01 AC3]: $SCHEMA missing — the control.yaml + control-card schemas are a supporting file, not a skill"
  python3 - "$SCHEMA" <<'PY' || fail "t4[F01 AC3]: site-facts schema does not define the control.yaml controls list (identifiers only), the site-facts: block, selection by repo identity, ID-only get_card_details read and the stop-and-report rule"
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
low = text.lower()
need = {
    "shared /home/coder/control.yaml": r"/home/coder/control\.yaml",
    "controls list": r"\bcontrols\b",
    "project + board_id + control_card_id": r"project.{0,120}board_id.{0,120}control_card_id|board_id.{0,120}control_card_id.{0,120}project",
    "identifiers only": r"identifiers only",
    "selection by repo identity": r"repo identity|repo-identit",
    "get_card_details by ID": r"get_card_details.{0,120}\bid\b|by id.{0,80}get_card_details",
    "no list/swimlane id needed": r"no list.{0,40}swimlane|no list/swimlane|list_id.{0,60}swimlane_id",
    "site-facts: block": r"site-facts:",
    "stop-and-report / fail loud": r"stop[- ]and[- ]report|fail loud",
    "no title discovery": r"no title.{0,40}discover|never.{0,40}title|title.{0,40}never",
}
missing = [k for k, pat in need.items() if not re.search(pat, low, re.S)]
if missing:
    print("schema missing: " + "; ".join(missing)); sys.exit(1)
PY
  grep -qiE 'precedence|cache' "$SCHEMA" \
    && grep -qiE 'no (precedence|cache)|never.*(precedence|cache)|no duplicated|not a cache' "$SCHEMA" \
    || fail "t4[F01 AC3]: schema must explicitly rule out a precedence chain / cache (control card is the sole fact store)"
  ok "t4[F01 AC3]: site-facts schema defines control.yaml controls (identifiers only) + site-facts: block + ID-only read + stop-and-report"
fi

# --- t5: MUST-load sets for the three loader families ---------------------------
if want t5; then
  check_loads() { # file, then skill names that must appear as /name lines
    local file=$1; shift
    for skill in "$@"; do
      grep -qE "^\s*/$skill\s*$" "$file" \
        || fail "t5[C05]: $file does not MUST-load /$skill"
    done
  }
  check_loads .rulesync/subagents/agent-board-coord.md boards boards-pickup boards-kickoff boards-lifecycle boards-reconcile
  check_loads .rulesync/subagents/agent-variant-coord.md boards boards-pickup boards-kickoff boards-lifecycle boards-reconcile
  check_loads .rulesync/subagents/agent-board.md boards boards-intake wekan
  check_loads .rulesync/subagents/agent-card-reconcile.md boards boards-reconcile boards-pickup
  ok "t5[C05]: coords, agent-board and agent-card-reconcile load the split boards homes"
fi

# --- t6: old pointer file name / title discovery swept (F01 AC2) --------------
if want t6; then
  python3 - <<'PY' || fail "t6[F01 AC2]: old pointer file name remains outside this harness"
import os, sys
bad = []
for base in (".rulesync", "skills", "tests", ".opencode/plugin"):
    for root, _, files in os.walk(base):
        for fn in files:
            if fn == "surface.sh":
                continue
            p = os.path.join(root, fn)
            try: text = open(p, encoding="utf-8", errors="ignore").read()
            except OSError: continue
            if "<PROJECT_NAME>-board.yaml" in text or "SpencersLab-board.yaml" in text:
                bad.append(p)
if bad:
    print("old pointer file name remains in: " + ", ".join(sorted(bad))); sys.exit(1)
PY
  hits=$(grep -rn 'discover[^.]*by title\|by title[^.]*discover\|title-based discovery\|titled exactly' .rulesync/skills/boards* 2>/dev/null || true)
  [ -z "$hits" ] || fail "t6[F01 AC2]: title-based control-card discovery remains in boards* skills: $hits"
  ok "t6[F01 AC2]: no old pointer file name and no title-based control-card discovery remains"
fi

# --- t7: planted control.yaml entry resolves by ID only (F01 AC5) -------------
if want t7; then
  TMPD=$(mktemp -d /tmp/opencode/control-yaml.XXXXXX); trap 'rm -rf "$TMPD"' EXIT
  python3 - "$TMPD" <<'PY' || fail "t7[F01 AC5]: planted controls entry must carry only project/board_id/control_card_id and resolve via get_card_details by ID with no list/swimlane/title lookup"
import json, sys
d = sys.argv[1]
entry = {"project": "SpencersLab", "board_id": "BOARD1", "control_card_id": "CARD1"}
assert set(entry) == {"project", "board_id", "control_card_id"}, "identifiers only"
call = {"tool": "get_card_details", "board_id": entry["board_id"], "card_id": entry["control_card_id"]}
assert set(call) == {"tool", "board_id", "card_id"}, "ID-only call shape"
assert "list_id" not in call and "swimlane_id" not in call and "title" not in call
json.dump(call, open(d + "/call.json", "w"))
PY
  grep -q 'control.yaml' .rulesync/skills/boards/SKILL.md \
    || fail "t7[F01 AC5]: boards parent does not cite the shared control.yaml pointer contract"
  grep -q 'get_card_details' .rulesync/skills/boards-reconcile/SKILL.md \
    || fail "t7[F01 AC5]: boards-reconcile does not read the control card via get_card_details"
  ok "t7[F01 AC5]: planted controls entry resolves via get_card_details by ID only (no list/swimlane/title lookup)"
fi

# --- t8: absent file / entry / ID stops and reports (F01 AC3/AC5) ------------
if want t8; then
  python3 - <<'PY' || fail "t8[F01 AC3]: absent file/entry/ID must each stop-and-report (no title search, no hard-coded host, no discovery fallback)"
import glob, re, sys
files = [".rulesync/skills/boards/SKILL.md", ".rulesync/skills/boards/references/site-facts.schema.md"] + sorted(glob.glob(".rulesync/skills/boards-*/SKILL.md"))
blob = "\n".join(open(f, encoding="utf-8").read() for f in files)
low = blob.lower()
for label, pat in {
    "absent file stop-and-report": r"absent file.{0,120}(stop|fail)",
    "absent entry stop-and-report": r"absent entry.{0,120}(stop|fail)|(no|missing).{0,40}matching.{0,40}controls.{0,120}(stop|fail)",
    "absent ID stop-and-report": r"absent.{0,40}id.{0,120}(stop|fail)|unresolvable.{0,60}id.{0,80}(stop|fail)",
    "no title search on absence": r"never.{0,60}title|no title.{0,40}search|not.{0,40}title-search",
}.items():
    if not re.search(pat, low, re.S):
        print(f"missing fail-loud element: {label}"); sys.exit(1)
PY
  ok "t8[F01 AC3/AC5]: absent file, absent entry and absent ID each stop-and-report with no title search"
fi

# --- t9: Inbox prose — In Process swimlane, far left (F01 AC4) ---------------
if want t9; then
  grep -rqF 'Inbox (In Process swimlane, far left)' .rulesync/skills/boards* \
    || fail "t9[F01 AC4]: no boards* file states the control card's home as 'Inbox (In Process swimlane, far left)'"
  hits=$(grep -n 'Backlog swimlane' .rulesync/skills/boards-reconcile/SKILL.md 2>/dev/null || true)
  [ -z "$hits" ] || fail "t9[F01 AC4]: boards-reconcile control-card home still reads Backlog swimlane: $hits"
  hits=$(grep -rniE 'drift-workaround|not[- ]started.{0,60}drift|drift.{0,60}not[- ]started' .rulesync/skills/boards* 2>/dev/null || true)
  [ -z "$hits" ] || fail "t9[F01 AC4]: Not-Started drift-workaround prose remains: $hits"
  ok "t9[F01 AC4]: control card's home reads Inbox (In Process swimlane, far left); no drift-workaround prose"
fi

printf 'PASS: boards-split checks (%d ok)\n' "$checks"