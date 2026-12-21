#!/usr/bin/env bash
# wekan-mcp cf-140 TIER-1 fold pins: the TEN preload_board section folds
# (2026/2026-11-cf-140-feat-agent-card-reconcile, STATE.json
# pending_rulings_applied tier-1 ruling; the C11 review record's tier
# judgements — same contract grounding as a9, same severity as the C06 N1
# ruling): a fold on a section whose key the pinned exporter ALWAYS emits
# is a silent-empty defect — a malformed/unexpected answer degrades to
# "an empty section of that kind" and a pickup walk concludes "no cards"
# on a broken pull. The ten folds (server.py, at this tip):
#   1. doc.get("labels", [])                     (label_names)
#   2. doc.get("customFields", [])               (field_names)
#   3. doc.get("checklistItems") or []           (items_by_checklist)
#   4. doc.get("checklists") or []               (kept_checklists)
#   5. doc.get("cards", [])                      (cards_by_list)
#   6. card.get("cardDependencies") or []         (edge lines)
#   7. card.get("customFields") or []             (the slug read)
#   8. card.get("labelIds", [])                  (the per-card shape)
#   9. doc.get("lists", [])                      (lists_by_lane)
#  10. doc.get("swimlanes", [])                  (the swimlane walk)
#
# PER-SECTION PREMISE VERIFICATION (source-only, O6 posture — the repo's
# pinned v12.99, tag-verified sha256: exporter.js 39be6841…, exportFields.js
# 7af9ad38…, export.js f79cf2dc…; the "always present" claim is verified
# PER SECTION, never generalized from the activities proof):
#   PROVEN — the exporter unconditionally emits the section key on BOTH
#   export paths (build() assigns it outright; buildStream() writes it via
#   streamArray, which emits the key before streaming and an UNSELECTED
#   section only narrows the SELECTOR to {_id:'__none__'} — the key still
#   emits, as a present empty array):
#     p1 customFields   (build() L256-259; buildStream streamArray L641)
#     p2 checklistItems (build() L280;     buildStream streamArray L686)
#     p3 checklists     (build() L279;     buildStream streamArray L685)
#     p4 cards          (build() L254;     buildStream streamArray L647)
#     p5 lists          (build() L253;     buildStream streamArray L633)
#     p6 swimlanes      (build() L255;     buildStream streamArray L637)
#   REFUSED — NO strictness arm (the key's presence is NOT guaranteed by the
#   exporter's own code — it rides the board/card document spread; the
#   exporter never assembles it — and pinning an absent-key guard on a key
#   that may legitimately be absent would convert a legitimately-omitted
#   field into an error, the tier-2 unproven-per-route grading):
#     labels             (the board-header spread — build() Object.assign
#                        never assigns result.labels; grep of the pinned
#                        exporter.js: zero labels assembly; the upstream
#                        CSV path itself folds the absence, C11 review
#                        record: `(board && board.labels) || []`)
#     per-card cardDependencies (raw card documents — the card selector's
#                        projection excludes boardId ONLY (build() noBoardId
#                        L160-163; buildStream L467); grep of the pinned
#                        exporter.js: zero cardDependencies assembly)
#     per-card customFields   (ditto)
#     per-card labelIds       (ditto)
#
# CONTRACT (the a9 doctrine, per section): the v12.99 exporter ALWAYS emits
# a proven section key (an unselected section comes back as an EMPTY array
# via the __none__ selector — a PRESENT empty list is the only valid empty
# answer), so an ABSENT key on a non-empty board document is a
# malformed/unexpected answer: the guard must FAIL the call; and the
# extraction carries NO fold — no .get(key, <default>), no `or []` (the
# payload carries no degradation flag, so a keyless [] is indistinguishable
# from a degraded pull — the silent-empty defect family again).
#
# DESIGNED RED posture (pipeline order — the test lands first, red by
# design; a dev lane then fixes the code, never the test): today's
# preload_board carries all ten folds and NO absent-key guard on any of
# the six proven keys — p1..p6 RED at this tip, each naming the exact
# defect (the missing guard / the fold); the mutants are today's code
# shape, satisfiable by construction, so the controls bite at HEAD. The
# arms green when the dev fix lands the absent-key guard and removes the
# fold — by the fix, never by a test edit.
#
# a0: the registry reads 20 reads / 24 writes / 44 total post-AD-193 — this
# suite adds NO tool. Attribution (AD-193 DECISIONS D4, absorbed, never
# silent): this arm pinned 21/41 and went RED when AD-284 landed (2026-12-16
# moved writes 21 -> 23 without re-pinning it; the suite aborted at a0, so
# the drift went unseen), and AD-193's +1 (delete_checklist, 2026-12-17)
# re-pins the literals to the 20/24/44 reality in the same commit. Designed
# red until AD-193 C01 dev lands the verb.
#
# Each arm carries three fabricated-mutant controls: a copy of the tool with
# the contract broken (the fold-only shape — today's shape; the
# guard-with-fold shape — the guard present but the extraction still folds;
# the late-guard shape — the guard present but positioned AFTER the key's
# first use, dead code) must fail the SAME check — an uncaught mutant means
# the pin is vacuous.
#
# Offline static pins over server.py — no server, no network, no docker.
#
# Usage:
#   bash tests/wekan-mcp/preload-folds.sh           # a0 + p1..p6
#   bash tests/wekan-mcp/preload-folds.sh a0 p1     # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

SERVER="${WEKAN_SERVER:-containers/wekan-mcp/wekan_mcp/server.py}"
PARITY="tests/wekan-mcp/registry-parity.py"
TMP="${TMP:-$(mktemp -d /tmp/opencode/wekan-preload-folds-test.XXXXXX)}"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 0 1 2 3 4 5 6; do WANT["p$i"]=1; done
  WANT["a0"]=1
else
  for a in "$@"; do
    [[ "$a" =~ ^(a0|p[1-6])$ ]] || fail "unknown check id '$a' (expected a0, p1..p6)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

[ -f "$SERVER" ] || fail "harness: $SERVER missing (repo layout fault, not a tier-1 red)"
[ -f "$PARITY" ] || fail "harness: $PARITY missing (repo layout fault)"

# The registry count derives out of server.py, not from this process: the
# count follows server.py, it is not a literal to re-pin (house rule).
read -r REG_READS REG_WRITES REG_TOTAL < <(python3 "$PARITY" counts "$SERVER") \
  || fail "harness: $PARITY could not read the registry out of $SERVER"

# One checker grades every static arm: argv[1]=arm (message prefix),
# argv[2]=the file to grade, argv[3]=the section key. The same code runs
# over the live file and the fabricated mutants.
cat > "$TMP/check.py" <<'PY'
import ast, re, sys

arm = sys.argv[1]
path = sys.argv[2]
key = sys.argv[3]

def die(msg):
    print(msg)
    sys.exit(1)

src = open(path).read()
tree = ast.parse(src)
fns = [n for n in tree.body
       if isinstance(n, ast.FunctionDef) and n.name == "preload_board"]
if len(fns) != 1:
    die(f"{arm}: preload_board is defined {len(fns)} times in {path} (want "
        f"exactly once) — harness shape")
fn = fns[0]

# The answer variable: the first top-level assignment from a ...get(...)
# call in the body (the shared client's board-export read).
av = None
for n in fn.body:
    if isinstance(n, ast.Assign) and len(n.targets) == 1 \
       and isinstance(n.targets[0], ast.Name) \
       and isinstance(n.value, ast.Call) \
       and isinstance(n.value.func, ast.Attribute) \
       and n.value.func.attr == "get":
        av = n.targets[0].id
        break
if av is None:
    die(f"{arm}: harness shape — the export answer variable is not a "
        f"top-level assignment from a ...get(...) call in the "
        f"preload_board body")
v = re.escape(av)
q = r"[\"']" + key + r"[\"']"

def is_key_use(node):
    # A use of the key on the answer document: doc.get("K"[...]), doc["K"],
    # or a POSITIVE membership test "K" in doc. A negative membership test
    # is a guard's own test, never a use.
    if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) \
       and node.func.attr == "get" \
       and isinstance(node.func.value, ast.Name) \
       and node.func.value.id == av \
       and node.args and isinstance(node.args[0], ast.Constant) \
       and node.args[0].value == key:
        return True
    if isinstance(node, ast.Subscript) and isinstance(node.value, ast.Name) \
       and node.value.id == av:
        sl = node.slice
        if isinstance(sl, ast.Index):  # the Index wrapper (pre-3.9 parse)
            sl = sl.value
        if isinstance(sl, ast.Constant) and sl.value == key:
            return True
    if isinstance(node, ast.Compare) \
       and any(isinstance(o, ast.In) for o in node.ops) \
       and isinstance(node.left, ast.Constant) and node.left.value == key \
       and any(isinstance(c, ast.Name) and c.id == av
               for c in node.comparators):
        return True
    return False

first_use = min((n.lineno for n in ast.walk(fn) if is_key_use(n)),
                default=None)
if first_use is None:
    die(f"{arm}: harness shape — no use of the {key!r} key on the {av} "
        f"answer document found in the preload_board body")

def guard_candidate(node):
    if isinstance(node, ast.If):
        t = ast.unparse(node.test)
        neg = re.search(r'(?:not\s+' + q + r'\s+in\s+' + v + r'(?![\w.])'
                        r'|' + q + r'\s+not\s+in\s+' + v + r'(?![\w.]))', t)
    elif isinstance(node, ast.For):
        # A guard over a key collection that names the key.
        neg = re.search(q, ast.unparse(node.iter))
    else:
        return False
    raises = any(isinstance(s, ast.Raise)
                 for stmt in node.body for s in ast.walk(stmt))
    return bool(neg and raises)

guards = [(n.lineno, n) for n in ast.walk(fn)
          if isinstance(n, (ast.If, ast.For)) and guard_candidate(n)]
if not any(g[0] < first_use for g in guards):
    die(f"{arm}: no raise-guard on an ABSENT {key} key in the {av} answer "
        f"document positioned BEFORE the key's first use (line "
        f"{first_use}) — the extraction folds the missing key into an "
        f"answer. The v12.99 source note (pinned, tag-verified sha256 "
        f"exporter.js 39be6841…): the exporter ALWAYS emits the section "
        f"key (build() assigns it outright; buildStream() writes it via "
        f"streamArray — the key emits before the rows and an unselected "
        f"section only narrows the SELECTOR to {{_id:'__none__'}}) — a "
        f"PRESENT empty list is the only valid empty answer, so an "
        f"absent key is a malformed/unexpected answer; answering [] is "
        f"the silent-empty defect family again (preload_board's payload "
        f"carries no degradation flag, so a keyless [] is "
        f"indistinguishable from a degraded pull)")

# Leg 2: the extraction carries no absent-key fold on the key — no
# .get(key, <default>) and no .get(key) or [] on the answer variable.
folds = []
for n in ast.walk(fn):
    if isinstance(n, ast.Call) and isinstance(n.func, ast.Attribute) \
       and n.func.attr == "get" \
       and isinstance(n.func.value, ast.Name) \
       and n.func.value.id == av and n.args \
       and isinstance(n.args[0], ast.Constant) and n.args[0].value == key \
       and len(n.args) >= 2:
        folds.append(ast.unparse(n) + "  (a .get with a default)")
    if isinstance(n, ast.BoolOp) and isinstance(n.op, ast.Or):
        vals = n.values
        get1 = [x for x in vals
                if isinstance(x, ast.Call)
                and isinstance(x.func, ast.Attribute)
                and x.func.attr == "get"
                and isinstance(x.func.value, ast.Name)
                and x.func.value.id == av
                and len(x.args) == 1
                and isinstance(x.args[0], ast.Constant)
                and x.args[0].value == key]
        if get1 and any(isinstance(o, (ast.List, ast.ListComp, ast.Tuple))
                        for o in vals if o is not get1[0]):
            folds.append(ast.unparse(n) + "  (an or-[] fold)")
if folds:
    die(f"{arm}: the {key} extraction folds an absent key into an answer "
        f"(folds: {folds}) — the v12.99 note makes a present empty list "
        f"the ONLY valid empty answer; the guard must fail the call on an "
        f"absent key and the extraction must carry no or-[]/.get-default "
        f"fold")
print("ok")
PY

run_check() {
  # run_check <arm> <file> <key> — grades one file; returns the checker's
  # exit code.
  python3 "$TMP/check.py" "$1" "$2" "$3"
}

# The three per-arm mutant shapes (the contract broken one way each):
# $1=key, $2=target file, $3=the foldable iterable (the m-fold / m-gfold
# shapes — today's fold shapes verbatim); the late shape needs only $1/$2.
mutant_fold() {
  cat > "$2" <<PY
def preload_board(board_id: str) -> dict:
    """Fold-only mutant: the $1 section folds to [] through the extraction
    ($3) with NO absent-key guard (today's shape — the designed-red
    subject)."""
    doc = _wekan.get(f"/api/boards/{board_id}/export?attachments=false&fields=board-header,labels,custom-fields,dependencies,sort,checklists")
    if not isinstance(doc, dict):
        raise WekanError("preload_board: the board export answer is not a board document")
    out = []
    for x in $3:
        out.append(x)
    return out
PY
}

mutant_gfold() {
  cat > "$2" <<PY
def preload_board(board_id: str) -> dict:
    """Guard-with-fold mutant: the absent-key guard is present (before the
    use) but the extraction still carries the $3 fold (the pin is that NO
    fold rides the extraction, guard or no guard)."""
    doc = _wekan.get(f"/api/boards/{board_id}/export?attachments=false&fields=board-header,labels,custom-fields,dependencies,sort,checklists")
    if not isinstance(doc, dict):
        raise WekanError("preload_board: the board export answer is not a board document")
    if "$1" not in doc:
        raise WekanError("preload_board: the export document lacks the $1 key")
    out = []
    for x in $3:
        out.append(x)
    return out
PY
}

mutant_late() {
  cat > "$2" <<PY
def preload_board(board_id: str) -> dict:
    """Late-guard mutant: the absent-key guard is present but positioned
    AFTER the key's first use (dead code — the read has already run)."""
    doc = _wekan.get(f"/api/boards/{board_id}/export?attachments=false&fields=board-header,labels,custom-fields,dependencies,sort,checklists")
    out = []
    for x in doc["$1"]:
        out.append(x)
    if "$1" not in doc:
        raise WekanError("preload_board: the export document lacks the $1 key")
    return out
PY
}

grade_arm() {
  # grade_arm <arm> <key> <foldable> — the live check + the three mutant
  # controls + the ok line.
  local arm="$1" key="$2" foldable="$3"
  if ! run_check "$arm" "$SERVER" "$key"; then
    fail "$arm[cf-140 tier-1 ruling]: the $key section-key contract is not satisfied (reason above)"
  fi
  mutant_fold "$key" "$TMP/${arm}-mfold.py" "$foldable"
  if run_check "$arm" "$TMP/${arm}-mfold.py" "$key" >/dev/null 2>&1; then
    fail "$arm control: the fold-only mutant passed the $arm check — the absent-key guard pin is vacuous"
  fi
  mutant_gfold "$key" "$TMP/${arm}-mgfold.py" "$foldable"
  if run_check "$arm" "$TMP/${arm}-mgfold.py" "$key" >/dev/null 2>&1; then
    fail "$arm control: the guard-with-fold mutant passed the $arm check — the no-fold pin is vacuous"
  fi
  mutant_late "$key" "$TMP/${arm}-mlate.py"
  if run_check "$arm" "$TMP/${arm}-mlate.py" "$key" >/dev/null 2>&1; then
    fail "$arm control: the late-guard mutant passed the $arm check — the guard-position pin is vacuous"
  fi
  ok "$arm[cf-140 tier-1 ruling]: the $key section-key contract holds — an absent key on a non-empty board document fails the call (the v12.99 source note — pinned, tag-verified: the exporter ALWAYS emits the section key, a present empty list is the only valid empty answer) and the extraction carries no or-[]/.get-default fold; the fold-only mutant reddens, the guard-with-fold mutant reddens, the late-guard mutant reddens"
}

# --- a0: the registry reads 22/25/47 — the fold pins add no tool (AD-193
# --- + AD-296 C14 re-pin; the two-cause attribution lives in the header) ---
if want a0; then
  # AD-193 + AD-296 C14 re-pin: main moved writes 21->23 un-re-pinned and
  # AD-193 added delete_checklist -> 24; C14's attachment trio adds two READS
  # (20->22) and one WRITE (24->25); the fold pins still add NO tool.
  # AD-384 C01 absorb: search_cards joins the read side (22 -> 23); the fold
  # pins still add NO tool.
  [ "$REG_READS" = "23" ] || fail "a0[cf-140 tier-1 ruling + AD-193 + AD-296 C14 + AD-384 C01]: the registry has $REG_READS reads, want 23 (derived from $SERVER via $PARITY, never a literal to re-pin)"
  # AD-376 C01 absorb: the custom-field trio joins the write side (25 -> 28).
  [ "$REG_WRITES" = "28" ] || fail "a0[cf-140 tier-1 ruling + AD-193 + AD-296 C14 + AD-384 C01]: the registry has $REG_WRITES writes, want 28 (AD-193 delete_checklist + C14 upload_card_attachment + AD-376 C01 custom-field trio)"
  [ "$REG_TOTAL" = "51" ] || fail "a0[cf-140 tier-1 ruling + AD-193 + AD-296 C14 + AD-384 C01]: the registry total is $REG_TOTAL, want 51 (23 + 28; derived, never a literal to re-pin)"
  ok "a0[cf-140 tier-1 ruling + AD-193 + AD-296 C14 + AD-376 C01 + AD-384 C01]: the registry derives 23 28 51 — the six fold pins add no tool"
fi

# --- p1: customFields (top-level) — proven (build() L256-259; streamArray L641) ---
# DESIGNED RED at this tip: today's fold is doc.get("customFields", []), no
# absent-key guard.
if want p1; then
  grade_arm p1 "customFields" 'doc.get("customFields", [])'
fi

# --- p2: checklistItems — proven (build() L280; streamArray L686) -------
# DESIGNED RED at this tip: today's fold is doc.get("checklistItems") or [].
if want p2; then
  grade_arm p2 "checklistItems" 'doc.get("checklistItems") or []'
fi

# --- p3: checklists — proven (build() L279; streamArray L685) -----------
# DESIGNED RED at this tip: today's fold is doc.get("checklists") or [].
if want p3; then
  grade_arm p3 "checklists" 'doc.get("checklists") or []'
fi

# --- p4: cards — proven (build() L254; streamArray L647) ----------------
# DESIGNED RED at this tip: today's fold is doc.get("cards", []).
if want p4; then
  grade_arm p4 "cards" 'doc.get("cards", [])'
fi

# --- p5: lists — proven (build() L253; streamArray L633) ----------------
# DESIGNED RED at this tip: today's fold is doc.get("lists", []).
if want p5; then
  grade_arm p5 "lists" 'doc.get("lists", [])'
fi

# --- p6: swimlanes — proven (build() L255; streamArray L637) -----------
# DESIGNED RED at this tip: today's fold is doc.get("swimlanes", []).
if want p6; then
  grade_arm p6 "swimlanes" 'doc.get("swimlanes", [])'
fi

printf 'PASS: wekan-mcp preload-folds checks (%d ok)\n' "$checks"
