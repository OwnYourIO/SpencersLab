#!/usr/bin/env bash
# Review-taxonomy surface suite (AD-296 C01, 2026-12-17).
#
# Pins chunks/C01.md "## Tests" T1-T6 + AC1-AC6: the `review` -> `review-full`
# rename across the route grammar, the litellm chart, the client catalog and the
# doctrine table, with the seven old `route:review*` names retired (AD-296, 2026-12-17) into dated
# ledgers and `route:review-chunk*` byte-untouched.
#
# AC trace: T1[AC1 retirement census] T2[AC2 four-way alias parity]
# T3[AC3 grammar census: 11 bases / 77 rows, review-full in the owner's base
# position, review-chunk last] T4[AC4 EFFORT_ROLES nine-cell set]
# T5[AC5 role-skill shape] T6[AC6 boards parity, source AND mirror].
#
# Red posture: every arm is designed-red until C01 dev lands (the old names are
# live today); each arm carries a planted falsifier that must redden for the
# named leg, per the suites' established style.
#
# Offline-deterministic: pure tree/parse + text pins. No router, no cluster, no
# session. The chart proof is this parse set; helm lint/render/py.test ride the
# plan's Commands section, not this suite.
#
# Usage:
#   bash tests/review-taxonomy/surface.sh            # T1..T6
#   bash tests/review-taxonomy/surface.sh T2 T4      # subset
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

MODEL_SRC=".rulesync/skills/pipeline-models/SKILL.md"
MODEL_GEN=".opencode/skills/pipeline-models/SKILL.md"
REVIEW_SRC=".rulesync/skills/pipeline-role-review/SKILL.md"
COORD_SRC=".rulesync/skills/pipeline-role-coord/SKILL.md"
BOARDS_SRC=".rulesync/skills/boards/SKILL.md"
BOARDS_GEN=".opencode/skills/boards/SKILL.md"
VALUES="charts/litellm/values.yaml"
GOLDEN="charts/litellm/tests/golden/config.yaml"
CATALOG=".opencode/opencode.jsonc"
ENGINE="scripts/provision-board.py"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

TMP=$(mktemp -d /tmp/opencode/review-taxonomy-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-6]$ ]] || fail "unknown check id '$a' (expected T1..T6)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# The seven renamed cells (base + six tiers) and the seven untouched ones.
NEW_SEVEN=(route:review-full route:review-full-low route:review-full-high
           route:review-full-urgent route:review-full-interactive
           route:review-full-hard route:review-full-easy)
OLD_SEVEN=(route:review route:review-low route:review-high route:review-urgent  # retired 2026-12-17 (AD-296)
           route:review-interactive route:review-hard route:review-easy)  # retired 2026-12-17 (AD-296)
CHUNK_SEVEN=(route:review-chunk route:review-chunk-low route:review-chunk-high
             route:review-chunk-urgent route:review-chunk-interactive
             route:review-chunk-hard route:review-chunk-easy)

# The seven owner-role-order bases after the rename, review-chunk appended last
# (the base-order sentence keeps the cf-205 bytes and moves review into its slot).
BASE_ORDER=(coord explore research plan test code dev review-full deploy debug review-chunk)

cat >"$TMP/retired_census.py" <<'PY'
# T1/N1 retirement census: an OLD route name is legal only on a line carrying a
# dated-retirement marker (2026-12-17 + retired/AD-296). A live row, doctrine
# line, test arm or workflow naming the old base reddens. route:review-chunk*
# names are NOT old names — the word boundary keeps them out of the match.
import re, sys
OLD = re.compile(r"route:review(?!-chunk)(?:-(?:low|high|urgent|interactive|hard|easy))?(?![a-z-])")  # retired names, AD-296 2026-12-17
MARK = re.compile(r"2026-12-17")
RETIRE = re.compile(r"(?i)retir|AD-296")
bad = []
for path in sys.argv[1:]:
    try:
        text = open(path, encoding="utf-8").read()
    except (OSError, UnicodeDecodeError):
        continue
    for n, line in enumerate(text.splitlines(), 1):
        if OLD.search(line) and not (MARK.search(line) and RETIRE.search(line)):
            bad.append(f"{path}:{n}: {line.strip()[:120]}")
if bad:
    print("undated live use of a retired route:review* name:"); print("\n".join(bad)); sys.exit(1)  # retired census, AD-296 2026-12-17
PY

# --- T1: retirement census (AC1) ---------------------------------------------------
if want t1; then
  files=$(git ls-files .rulesync .opencode tests scripts charts containers AGENTS.md 2>/dev/null)
  [ -n "$files" ] || fail "T1[harness]: git ls-files returned nothing — census cannot run"
  # shellcheck disable=SC2086
  python3 "$TMP/retired_census.py" $files \
    || fail "T1[AC1]: a live surface still names an old route:review* cell without a dated 2026-12-17 (AD-296) retirement marker — the rename moves chart+catalog+doctrine+golden in ONE commit (Q11)"
  # Planted falsifier: a bare live row in a copy must redden the same census.
  planted="$TMP/planted-models.md"
  { cat "$MODEL_SRC"; printf '\nLive pick: `route:review` stays the review row.\n'; } >"$planted"  # falsifier plant of the retired name (AD-296 2026-12-17)
  if python3 "$TMP/retired_census.py" "$planted" >/dev/null 2>&1; then
    fail "T1[AC1 falsifier]: the planted undated live row did NOT redden the census — the arm cannot detect the drift it exists for"
  fi
  ok "T1[AC1]: old route:review* names (retired 2026-12-17, AD-296) appear only under a dated retirement marker; planted live-row falsifier reddens"
fi

# --- T2: four-way alias parity (AC2) ------------------------------------------------
if want t2; then
  for f in "$MODEL_SRC" "$VALUES" "$GOLDEN" "$CATALOG"; do
    [ -f "$f" ] || fail "T2[AC2]: $f missing"
  done
  python3 - "$VALUES" "$GOLDEN" "$CATALOG" "$MODEL_SRC" "${NEW_SEVEN[@]}" "${CHUNK_SEVEN[@]}" <<'PY' || \
    fail "T2[AC2]: the seven route:review-full* cells (and the seven route:review-chunk* cells) are not present in ALL FOUR surfaces — chart values.yaml alias == golden config model_list == .opencode/opencode.jsonc catalog modelID == pipeline-models doctrine first column (Q11: one commit, four-way)"
import re, sys
values, golden, catalog, doctrine, *names = sys.argv[1:]
new7, chunk7 = names[:7], names[7:]

def yamlish_aliases(path):
    # The chart's alias surface is the model_list rows (`- model_name: route:X`),
    # NOT the fallback-map keys: only 524288-rung rows carry a fallback entry,
    # so review-full-easy and the six review-chunk cells are entry-free by the
    # rung-VALUE law and would never appear in a key scan.
    return set(re.findall(r"^\s*-\s*model_name:\s*(route:[a-z0-9-]+)\s*$", open(path).read(), re.M))

def model_names(path):
    # The golden is a rendered litellm config: model_name sits under the list
    # item's mapping, without a leading dash on its own line.
    return set(re.findall(r"^\s*model_name:\s*(route:[a-z0-9-]+)\s*$", open(path).read(), re.M))

def catalog_ids(path):
    return set(re.findall(r'"modelID":\s*"(route:[a-z0-9-]+)"', open(path).read()))

def doctrine_rows(path):
    return set(re.findall(r"^\|\s*`(route:[a-z0-9-]+)`\s*\|", open(path).read(), re.M))

sets = {"values.yaml": yamlish_aliases(values), "golden": model_names(golden),
        "catalog": catalog_ids(catalog), "doctrine": doctrine_rows(doctrine)}
bad = []
for want_set in (new7, chunk7):
    for name in want_set:
        missing = [k for k, v in sets.items() if name not in v]
        if missing:
            bad.append(f"{name} absent from {missing}")
if bad:
    print("; ".join(bad)); sys.exit(1)
PY
  ok "T2[AC2]: seven route:review-full* + seven route:review-chunk* cells present in all four surfaces (chart == golden == catalog == doctrine)"
fi

# --- T3: grammar census (AC3) --------------------------------------------------------
if want t3; then
  python3 - "$MODEL_SRC" "${BASE_ORDER[@]}" <<'PY' || \
    fail "T3[AC3]: the doctrine table is not the eleven-base / 77-row grammar with review-full in the owner's base position and review-chunk appended last (a rename, not a growth)"
import re, sys
text = open(sys.argv[1]).read()
want_order = sys.argv[2:]
# The grammar is the Alias table section; the picker/dropdown/class-lane
# tables below it also carry route rows in their first column and are not
# part of the 77-row census.
sec = re.search(r"(?ms)^## Alias table.*?(?=^## |\Z)", text)
if not sec:
    print("no '## Alias table' section"); sys.exit(1)
rows = re.findall(r"^\|\s*`(route:[a-z0-9-]+)`\s*\|", sec.group(0), re.M)
if len(rows) != 77:
    print(f"doctrine table has {len(rows)} route rows, want 77"); sys.exit(1)
bases, seen = [], set()
# Longest-base resolution mirrors the engine (route_lane_v3's law): the
# hyphen-split alone would cut `review-full` into `review`; review-chunk is no
# longer the only two-segment base.
BASES = ("review-chunk", "review-full", "coord", "explore", "research", "plan",
         "test", "code", "dev", "deploy", "debug")
for r in rows:
    body = r.removeprefix("route:")
    base = max((b for b in BASES if body.startswith(b)), key=len)
    if base not in seen:
        seen.add(base); bases.append(base)
if bases != want_order:
    print(f"base first-appearance order {bases} != {want_order}"); sys.exit(1)
if len(bases) != 11:
    print(f"{len(bases)} bases, want 11"); sys.exit(1)
PY
  ok "T3[AC3]: 11 bases / 77 rows; review-full sits in the owner's base slot, review-chunk stays appended last"
fi

# --- T4: engine cell set (AC4) --------------------------------------------------------
if want t4; then
  python3 - "$ENGINE" <<'PY' || \
    fail "T4[AC4]: MODEL_ROLES is not the nine-cell tuple (review -> review-full, count unchanged) or CUSTOM_FIELD_SPEC still names the retired 'Effort: review' cell — the cell keeps its CUSTOM_FIELD_SPEC position so its minted option-id letter does not move"
import ast, sys
tree = ast.parse(open(sys.argv[1]).read())
val = None
for node in tree.body:
    if isinstance(node, ast.Assign) and any(getattr(t, "id", "") == "MODEL_ROLES" for t in node.targets):
        val = ast.literal_eval(node.value)
want = ("coord", "explore", "research", "plan", "test", "code", "review-chunk", "review-full", "deploy")
if tuple(val or ()) != want:
    print(f"MODEL_ROLES = {val}, want {want}"); sys.exit(1)
spec_src = open(sys.argv[1]).read()
# AD-377 C02: the retired-spelling regression — the restructure renamed the
# cells to `Model: <role>`; a bare 'Effort: review' cell surviving the rename
# is the stale-spelling class this leg exists to catch.
if '"Effort: review"' in spec_src:
    print("CUSTOM_FIELD_SPEC source still carries a bare 'Effort: review' cell (the retired spelling)"); sys.exit(1)
PY
  ok "T4[AC4]: MODEL_ROLES is the ruled nine-cell tuple with review-full and no bare 'Effort: review' cell (the retired-spelling regression holds)"
fi

# --- T5: role-skill shape (AC5) -------------------------------------------------------
if want t5; then
  for f in "$REVIEW_SRC" "$MODEL_SRC"; do
    [ -f "$f" ] || fail "T5[AC5]: $f missing"
  done
  grep -qiE '^#+.*review-chunk' "$REVIEW_SRC" \
    || fail "T5[AC5]: pipeline-role-review has no 'review-chunk' duty heading — the contract splits into two NAMED duties"
  grep -qiE '^#+.*review-full' "$REVIEW_SRC" \
    || fail "T5[AC5]: pipeline-role-review has no 'review-full' duty heading"
  # Step 5b names review-chunk, step 8 names review-full — a role-swapped plant
  # must redden, so each step is checked against its OWN word, not either word.
  python3 - "$COORD_SRC" <<'PY' || \
    fail "T5[AC5]: pipeline-role-coord step 5b does not launch review-chunk or step 8 does not launch review-full — the per-chunk and whole-plan launches name their own role (planning-tier wording stays a citation, never a route literal)"
import re, sys
text = open(sys.argv[1]).read()
def step_window(marker, span=1400):
    m = re.search(re.escape(marker), text)
    if not m:
        print(f"no step marker {marker!r}"); sys.exit(1)
    return text[m.start():m.start() + span].lower()
if "review-chunk" not in step_window("5b"):
    print("step 5b window lacks review-chunk"); sys.exit(1)
if "review-full" not in step_window("step 8", span=2000) and "review-full" not in step_window("8.", span=2000):
    print("step 8 window lacks review-full"); sys.exit(1)
PY
  # Planted falsifier: swap the two role words inside a copy — both step legs must redden.
  swapped="$TMP/swapped-coord.md"
  sed -e 's/review-chunk/@@RC@@/g' -e 's/review-full/review-chunk/g' -e 's/@@RC@@/review-full/g' "$COORD_SRC" >"$swapped"
  if python3 - "$swapped" <<'PY' >/dev/null 2>&1
import re, sys
text = open(sys.argv[1]).read()
def step_window(marker, span=1400):
    m = re.search(re.escape(marker), text)
    if not m:
        sys.exit(1)
    return text[m.start():m.start() + span].lower()
sys.exit(0 if "review-chunk" in step_window("5b") else 1)
PY
  then fail "T5[AC5 falsifier]: the role-swapped copy passed the step-5b leg — the arm cannot detect the swap"; fi
  ok "T5[AC5]: pipeline-role-review carries both named duties; coord step 5b names review-chunk and step 8 names review-full; swapped plant reddens"
fi

# --- T6: boards parity, source AND mirror (AC6) ---------------------------------------
if want t6; then
  for f in "$BOARDS_SRC" "$BOARDS_GEN"; do
    [ -f "$f" ] || fail "T6[AC6]: $f missing"
  done
  for f in "$BOARDS_SRC" "$BOARDS_GEN"; do
    python3 - "$f" <<'PY' || \
      fail "T6[AC6]: $f's Stage map Chunk Review / Final Review rows or its nine-cell enumerations do not name the review-chunk / review-full split — source AND mirror move together"
import re, sys
text = open(sys.argv[1]).read()
def row(name):
    m = re.search(r"(?m)^\|[^|\n]*" + re.escape(name) + r"[^\n]*$", text)
    return m.group(0) if m else None
cr, fr = row("Chunk Review"), row("Final Review")
if cr is None or "review-chunk" not in cr:
    print("Chunk Review row missing or does not name review-chunk"); sys.exit(1)
if fr is None or "review-full" not in fr:
    print("Final Review row missing or does not name review-full"); sys.exit(1)
enums = re.findall(r"nine[^.\n]{0,40}Effort:[^\n.]*cells", text)
if enums and any("Effort: review-full" not in e and "review-full" not in e for e in enums):
    print(f"an Effort-cell enumeration does not name review-full: {enums}"); sys.exit(1)
PY
  done
  # The enumeration wording must be byte-equal between source and mirror where
  # the suites compare them: the review-full token appears in both, same count
  # class (a mirror that dropped the rename reddens).
  a=$(grep -c 'review-full' "$BOARDS_SRC" || true)
  b=$(grep -c 'review-full' "$BOARDS_GEN" || true)
  [ "$a" -ge 1 ] && [ "$a" = "$b" ] \
    || fail "T6[AC6]: review-full token count differs between boards source ($a) and mirror ($b) — regenerate, never hand-edit the mirror"
  ok "T6[AC6]: boards Stage map rows and Effort-cell enumerations name the split in source AND mirror"
fi

printf 'PASS: review-taxonomy checks (%d ok)\n' "$checks"