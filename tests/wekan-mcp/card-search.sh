#!/usr/bin/env bash
# wekan-mcp card-search contract (AD-384, 2026/2026-12-ad-384-feat-card-search-tool,
# C01): the read-only search_cards tool — board-scoped card search by title
# substring / comment text / card number / card id with list/swimlane/label/
# archived filters — riding ONE board-export GET (fields= trim widened to
# comments only on the comment-query leg), and the doc/count parity that moves
# 22/28/50 -> 23/28/51 in the same commit.
#
# Contract source: chunks/C01.md "## Tests" + "Acceptance criteria". AC trace:
#   a1[AC1] registry arm — search_cards registers under @mcp.tool ONLY (absent
#          from the _write_tool set; the decorator alone puts it on every tier
#          including readonly), the READ_ONLY gate intact, and the sanctioned
#          count arithmetic 23/28/51 read through registry-parity (counts are
#          READ, never re-typed — README count law).
#   a2[AC2] export backend — ONE GET of /api/boards/{board_id}/export with
#          attachments=false; fields= is the conditional pair
#          (board-header,labels headline / +comments on comment_query); a
#          by-list /lists/ path, a per-card loop or an unconditional comments
#          section reddens the arm (offline exec: one GET per call, fields
#          read off the recorded route).
#   a3[AC3] signature — board_id required and first; the eight filter args
#          (query, comment_query, card_number, card_id, list_id, swimlane_id,
#          label_id, include_archived) each carry a default (read BY NAME —
#          the cf-123 tail-append lesson); card_number takes the int and the
#          AD-<n> display form; query is a case-insensitive title substring;
#          filters AND-combine (offline exec).
#   a4[AC4] archived semantics — the DEFAULT answer excludes archived cards;
#          include_archived=True opts archived rows IN alongside non-archived
#          (inclusion, not replacement); every row keeps its archived flag.
#          Mutants: default flipped to include-all, or the flag swapping the
#          set to archived-only, each redden the arm (a9 controls).
#   a5[AC3-comment] comment leg — comment_query matches a card when ANY of its
#          export comment rows' bodies match (case-insensitive, joined on
#          cardId); the comments-section key is validated on that path
#          (selected-but-absent = malformed pull = raise; no `or []` fold).
#   a6[AC5] row keys + failure law — rows carry EXACTLY {id, card_number,
#          title, archived, labels} with labels an id->name map from the
#          export labels section (_id normalized to id); bodyless /
#          cards-keyless answers RAISE; a filter miss answers [].
#   a7[AC6] doc parity — registry-parity claims/rows green over README /
#          SKILL.md / call-shapes; `search_cards` named in all three; the
#          call-shapes row carries its `source-only 2026-12` evidence stamp.
#   a8[AC7-adjacent] dependency guard — pyproject.toml keeps its recorded
#          two-dep baseline (green at HEAD; reddens only if a dep lands).
#   a9      red controls — a compliant synthetic fixture satisfies every
#          checker; eleven degraded copies each redden exactly their arm(s)
#          (the folder's non-vacuity rule: a green arm that cannot redden is
#          decoration), plus a stale-count doc as the parity arm's control.
#
# Statics + offline-exec only (suite README posture): no server start, no
# network, no pytest. The live tools/list readback is the OWNER's post-deploy
# probe (deployed-build lag law); the pipeline's proof is this battery + CI.
#
# Red posture at authoring (the designed half-change, cf-68 precedent): the
# implementation has not landed, so a1-a7 are DESIGNED RED at this tip — each
# red names the missing search_cards capability, never a harness fault; a8 is
# green at HEAD by design and a9's controls are green at this tip (proven
# against the compliant fixture), so a red there names a broken harness.
# Review may re-point every static + exec arm at a scratch tree with
# WEKAN_SERVER=<path>.
#
# Usage:
#   bash tests/wekan-mcp/card-search.sh            # a1..a9
#   bash tests/wekan-mcp/card-search.sh a4 a5      # subset
#   WEKAN_SERVER=<path> bash tests/wekan-mcp/card-search.sh a2   # scratch probe
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

SERVER="${WEKAN_SERVER:-containers/wekan-mcp/wekan_mcp/server.py}"
PYPROJECT="containers/wekan-mcp/pyproject.toml"
README="containers/wekan-mcp/README.md"
SKILL_MCP="skills/wekan/wekan-mcp/SKILL.md"
CALLS="skills/wekan/wekan-mcp/references/call-shapes.md"
PARITY="tests/wekan-mcp/registry-parity.py"
mkdir -p /tmp/opencode
TMP="$(mktemp -d /tmp/opencode/wekan-card-search-test.XXXXXX)"

checks=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8 9; do WANT["a$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^a[1-9]$ ]] || fail "unknown test id '$a' (expected a1..a9)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

[ -f "$SERVER" ] || fail "harness: $SERVER missing (repo layout fault, not a contract red)"
[ -f "$PARITY" ] || fail "harness: $PARITY missing (repo layout fault, not a contract red)"

# The live registry count the parity arms compare against (exit 2 = harness
# fault, never a contract red). Counts are READ, never re-typed (README count law).
read -r REG_READS REG_WRITES REG_TOTAL < <(python3 "$PARITY" counts "$SERVER") \
  || fail "harness: $PARITY could not read the registry out of $SERVER"

# --- shared checkers (a1-a6 run them on $SERVER; a9 re-runs them on the
# --- compliant fixture and the degraded copies — the cf-52 non-vacuity shape) ---

cat >"$TMP/a1check.py" <<'PYEOF'
import ast, re, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

fn = funcs.get("search_cards")
if fn is None:
    bad(f"a1: search_cards is not defined in {sys.argv[1]} — the AD-384 C01 card-search capability has not landed (designed red)")
kinds = set()
for d in fn.decorator_list:
    if isinstance(d, ast.Name) and d.id == "_write_tool":
        kinds.add("write")
    if isinstance(d, ast.Attribute) and d.attr == "tool" and isinstance(d.value, ast.Name) and d.value.id == "mcp":
        kinds.add("read")
# The decorator alone IS the read-only-tier posture (EXPLORE §1): the tool must
# register under @mcp.tool ONLY — never in the _write_tool set — so every tier
# including readonly lists it.
if kinds != {"read"}:
    bad(f"a1: search_cards must register through @mcp.tool ONLY (absent from the _write_tool set), decorator kinds seen: {sorted(kinds) or 'none'}")

# The readonly gate is the existing @_write_tool mechanism alone: a search tool
# can never leak into a write-gated shape.
if not re.search(r"_write_tool\s*=.*READ_ONLY", src):
    bad("a1: the READ_ONLY-conditional _write_tool definition is gone — the readonly gating shape changed (AC1: gating is the existing decorator alone)")
print("ok: a1")
PYEOF

cat >"$TMP/a2check.py" <<'PYEOF'
import ast, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

fn = funcs.get("search_cards")
if fn is None:
    bad(f"a2: search_cards is not defined in {sys.argv[1]} — the AD-384 C01 card-search capability has not landed (designed red)")
b = ast.get_source_segment(src, fn)

# The backend is ONE board-export GET (the preload pattern): the export route,
# attachments off, and the two fields= trim literals (headline pair + the
# comments widening name). The by-list route hard-projects cardNumber/labelIds
# away (EXPLORE §1) — a /lists/ path anywhere in the body is the projection
# trap, refused.
for needle, why in (
    ("/api/boards/", "the tool must address the board-scoped export route"),
    ("/export", "the backend is the board export, not any other route (AC2)"),
    ("attachments=false", "file payloads must stay off the export (AC2)"),
    ("board-header,labels", "the headline fields= trim is board-header,labels (AC2)"),
    ("comments", "the comment-query leg widens the trim with the comments name (AC2)"),
):
    if needle not in b:
        bad(f"a2: search_cards body lacks {needle!r} — {why}")
if "/lists/" in b:
    bad("a2: search_cards body carries a /lists/ path — the by-list projection trap (cardNumber/labelIds are hard-projected away there); the backend is the export (AC2)")

# Per-card fan-out detector: a loop over the cards section whose body issues a
# _wekan.get is N calls where the contract is one (AC2).
for node in ast.walk(fn):
    if isinstance(node, ast.For):
        it = ast.get_source_segment(src, node.iter) or ""
        if "cards" in it:
            for sub in ast.walk(node):
                if (isinstance(sub, ast.Call) and isinstance(sub.func, ast.Attribute)
                        and sub.func.attr == "get" and isinstance(sub.func.value, ast.Name)
                        and sub.func.value.id == "_wekan"):
                    bad("a2: search_cards loops the cards section issuing per-card GETs — the contract is ONE export GET filtered client-side, no fan-out (AC2)")
print("ok: a2")
PYEOF

cat >"$TMP/a3check.py" <<'PYEOF'
import ast, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

fn = funcs.get("search_cards")
if fn is None:
    bad(f"a3: search_cards is not defined in {sys.argv[1]} — the AD-384 C01 card-search capability has not landed (designed red)")
args = fn.args
names = [a.arg for a in args.args]
dmap = dict(zip(names[len(names) - len(args.defaults):], args.defaults)) if args.defaults else {}

if not names or names[0] != "board_id":
    bad(f"a3: search_cards must take board_id first, got {names or 'no args'}")
if "board_id" in dmap:
    bad("a3: board_id is the ONE required argument — it carries no default (AC3)")

# The eight filter args, read BY NAME (the cf-123 tail-append lesson: a future
# optional arg appended after them must not redden this arm for the wrong
# reason). Each carries a default; the seven text/id filters default to None.
FILTERS = ("query", "comment_query", "card_number", "card_id",
           "list_id", "swimlane_id", "label_id", "include_archived")
for name in FILTERS:
    if name not in names:
        bad(f"a3: search_cards lacks the filter argument {name} (AC3: the eight filter args)")
    if name not in dmap:
        bad(f"a3: search_cards filter {name} carries no default — every filter is optional (AC3)")
for name in FILTERS:
    if name == "include_archived":
        continue  # a4 pins its default value (False); a3 only pins its presence
    d = dmap.get(name)
    if not (isinstance(d, ast.Constant) and d.value is None):
        got = ast.get_source_segment(src, d) if d is not None else "no default"
        bad(f"a3: search_cards filter {name} defaults to {got}, want None — an omitted filter narrows nothing (AC3)")
print("ok: a3")
PYEOF

cat >"$TMP/a4check.py" <<'PYEOF'
import ast, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

fn = funcs.get("search_cards")
if fn is None:
    bad(f"a4: search_cards is not defined in {sys.argv[1]} — the AD-384 C01 card-search capability has not landed (designed red)")
args = fn.args
names = [a.arg for a in args.args]
dmap = dict(zip(names[len(names) - len(args.defaults):], args.defaults)) if args.defaults else {}

# The Q5 ruling: include_archived defaults False — exclude-by-default. A flip
# to True (include-all) or a tri-state re-introduction reddens this arm; the
# behavioral arms (a9 controls: default-flip, archived-only-swap) catch the
# body-side mutants.
d = dmap.get("include_archived")
if not (isinstance(d, ast.Constant) and d.value is False):
    got = ast.get_source_segment(src, d) if d is not None else "no default"
    bad(f"a4: include_archived defaults to {got}, want False — the DEFAULT answer excludes archived cards (Q5 ruling, AC4)")

# The flag must actually drive the filter (a signature-only default proves
# nothing) and the projection must keep the archived key on every row.
b = ast.get_source_segment(src, fn)
loads = sum(1 for n in ast.walk(fn)
            if isinstance(n, ast.Name) and n.id == "include_archived"
            and isinstance(n.ctx, ast.Load))
if loads < 1:
    bad("a4: include_archived is never read in the body — the flag does not drive any filter (AC4)")
for key in ('"archived"',):
    if key not in b:
        bad(f"a4: the row projection lacks the {key} key — every row keeps its archived flag so a mixed answer stays readable (Q2/AC4)")
print("ok: a4")
PYEOF

cat >"$TMP/a5check.py" <<'PYEOF'
import ast, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

fn = funcs.get("search_cards")
if fn is None:
    bad(f"a5: search_cards is not defined in {sys.argv[1]} — the AD-384 C01 card-search capability has not landed (designed red)")
b = ast.get_source_segment(src, fn)

for needle, why in (
    ("comment_query", "the comment leg keys on comment_query (AC3-comment)"),
    ("comments", "the leg reads the export comments section (AC3-comment)"),
    ("cardId", "comment rows join to cards on cardId — client-side arithmetic over the SAME one GET (AC3-comment)"),
):
    if needle not in b:
        bad(f"a5: search_cards body lacks {needle!r} — {why}")

# No-degradation law: a SELECTED section that arrives absent is a malformed
# pull (raise), never an empty fold — `doc.get("comments") or []`-shaped folds
# make a broken answer indistinguishable from a board with no comments.
for node in ast.walk(fn):
    if isinstance(node, ast.BoolOp) and isinstance(node.op, ast.Or):
        vals = [ast.get_source_segment(src, v) or "" for v in node.values]
        if any("comments" in v for v in vals) and any(v.strip() == "[]" for v in vals):
            bad("a5: search_cards folds the comments section with `or []` — a selected-but-absent key must RAISE, never fold to empty (AC5 no-degradation law)")
print("ok: a5")
PYEOF

cat >"$TMP/a6check.py" <<'PYEOF'
import ast, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

fn = funcs.get("search_cards")
if fn is None:
    bad(f"a6: search_cards is not defined in {sys.argv[1]} — the AD-384 C01 card-search capability has not landed (designed red)")
b = ast.get_source_segment(src, fn)

# The projection carries the five row keys (the exact key SET is pinned
# behaviorally by a6's exec scenario — the statics only pin the shape's
# distinctive literals so a dropped projection reddens here too).
for key in ('"card_number"', '"title"', '"archived"', '"labels"'):
    if key not in b:
        bad(f"a6: the row projection lacks the {key} key (AC5: rows are exactly {{id, card_number, title, archived, labels}})")

# No-degradation law on the cards section: a keyless document is a malformed
# pull (raise), never a folded empty answer.
for node in ast.walk(fn):
    if isinstance(node, ast.BoolOp) and isinstance(node.op, ast.Or):
        vals = [ast.get_source_segment(src, v) or "" for v in node.values]
        if any("cards" in v for v in vals) and any(v.strip() == "[]" for v in vals):
            bad("a6: search_cards folds the cards section with `or []` — a cards-keyless document must RAISE, never fold to empty (AC5 no-degradation law)")
print("ok: a6")
PYEOF

# --- the offline exec harness: AST-extract search_cards into a stubbed
# --- namespace and drive it through a route-ordered transport (the
# --- custom-field-mgmt.sh recipe family). The transport answers ANY GET with
# --- the scripted export document and records every route, so a fan-out
# --- mutant shows up as call count and a by-list mutant as route shape —
# --- behaviour otherwise unchanged, keeping each drift on exactly its arm. ---
cat >"$TMP/card-search-exec.py" <<'PYEOF'
import ast, builtins, copy, re, sys, typing

path = sys.argv[1]
src = open(path).read()
tree = ast.parse(src)


class WekanError(Exception):
    pass


class HarnessBlindSpot(Exception):
    pass


class AnyLog:
    def __getattr__(self, _name):
        return lambda *a, **k: None


class FakeMCP:
    def tool(self, fn=None, *a, **k):
        return fn if callable(fn) else (lambda f: f)


class BlindStub:
    """A name the tool loads that this harness does not model: calling it is a
    harness blind spot, never a contract pass (the card-details stub rule)."""

    def __init__(self, name):
        self.name = name

    def __call__(self, *a, **k):
        raise HarnessBlindSpot(f"the tool called unmodeled name {self.name}()")

    def __getattr__(self, attr):
        raise HarnessBlindSpot(f"the tool referenced unmodeled name {self.name}.{attr}")


ns = {"__name__": "wekan_mcp_offline", "WekanError": WekanError, "log": AnyLog(),
      "mcp": FakeMCP(), "_write_tool": lambda fn: fn, "Optional": typing.Optional}

for node in tree.body:
    if isinstance(node, (ast.Import, ast.ImportFrom)):
        try:
            exec(ast.get_source_segment(src, node), ns)
        except Exception:
            for alias in node.names:
                ns.setdefault(alias.asname or alias.name.split(".")[0], None)
        continue
    if isinstance(node, (ast.Try, ast.If, ast.With, ast.For, ast.While, ast.Expr,
                         ast.Match, ast.FunctionDef, ast.AsyncFunctionDef)):
        continue
    try:
        exec(ast.get_source_segment(src, node), ns)
    except Exception:
        pass

ns["mcp"] = FakeMCP()
ns["_write_tool"] = lambda fn: fn
for node in tree.body:
    if isinstance(node, ast.FunctionDef):
        try:
            exec(ast.get_source_segment(src, node), ns)
        except Exception as exc:
            print(f"HARNESS: could not define {node.name} offline ({exc})", file=sys.stderr)
            sys.exit(2)

if not callable(ns.get("search_cards")):
    print(f"DESIGNED-RED: search_cards is not defined in {path} — the AD-384 C01 card-search capability has not landed", file=sys.stderr)
    sys.exit(1)

tool = ns["search_cards"]
fn_node = next(n for n in tree.body
               if isinstance(n, ast.FunctionDef) and n.name == "search_cards")
for n in ast.walk(fn_node):
    if isinstance(n, ast.Name) and isinstance(n.ctx, ast.Load) \
            and n.id not in ns and not hasattr(builtins, n.id):
        ns[n.id] = BlindStub(n.id)


class Transport:
    """Route-recording stub: EVERY GET answers a deep copy of the scripted
    export document (route-agnostic on purpose — only route shape and call
    count are judged, never per-route content), and any write is a blind
    spot: a read tool writes nothing."""

    def __init__(self, doc):
        self.calls = []
        self.doc = doc

    def get(self, route, *a, **k):
        self.calls.append(("GET", route, None))
        return copy.deepcopy(self.doc)

    def post(self, *a, **k):
        raise HarnessBlindSpot("search_cards issued a POST — a read tool writes nothing")

    put = delete = post


blind = []
n_fail = 0


def make_doc():
    # c1 non-archived, c2 ARCHIVED, c3 non-archived; only c3's thread carries
    # the needle (c1's deliberately does not, so the any-match join is judged
    # on a discriminating board).
    return {
        "labels": [{"_id": "l1", "name": "bug"}, {"_id": "l2", "name": "feat"}],
        "cards": [
            {"_id": "c1", "cardNumber": 101, "title": "Board Dedupe Check",
             "labelIds": ["l1"], "listId": "L1", "swimlaneId": "S1",
             "archived": False},
            {"_id": "c2", "cardNumber": 384, "title": "add a card search tool",
             "labelIds": [], "listId": "L2", "swimlaneId": "S1",
             "archived": True},
            {"_id": "c3", "cardNumber": 202, "title": "unrelated title",
             "labelIds": ["l2"], "listId": "L2", "swimlaneId": "S2",
             "archived": False},
        ],
        "comments": [
            {"cardId": "c1", "comment": "unrelated body text"},
            {"cardId": "c3", "comment": "NEEDLE found in this body"},
        ],
    }


def scenario(name, fn):
    global n_fail
    try:
        fn()
        print(f"SCENARIO {name} OK")
    except HarnessBlindSpot as exc:
        blind.append(str(exc))
        print(f"HARNESS: {exc}")
    except AssertionError as exc:
        n_fail += 1
        print(f"SCENARIO {name} FAIL: {exc}")
    except Exception as exc:
        n_fail += 1
        print(f"SCENARIO {name} FAIL: {type(exc).__name__}: {exc}")


def drive(doc="default", **kwargs):
    # "default" sentinel: doc= is a scripted-export override (None = bodyless,
    # a doctored dict = keyless shapes); every call gets a fresh deep copy so
    # a mutating implementation cannot leak state between scenarios.
    t = Transport(make_doc() if doc == "default" else doc)
    ns["_wekan"] = t
    return t, tool("B1", **kwargs)


def ids(rows):
    assert isinstance(rows, list), f"the answer must be a list of rows, got {type(rows).__name__}"
    return sorted(r["id"] for r in rows)


def fields_of(route):
    m = re.search(r"fields=([^&\s]+)", route)
    assert m, f"the export GET carries no fields= trim: {route!r}"
    return m.group(1)


def s_one_get_headline():
    t, out = drive(include_archived=False)
    gets = [c for c in t.calls if c[0] == "GET"]
    assert len(gets) == 1, f"search must ride ONE export GET, saw {len(gets)}: {[c[1] for c in gets]}"
    route = gets[0][1]
    assert "/api/boards/B1/export" in route, f"the backend is the board export route, got {route!r}"
    assert "attachments=false" in route, f"file payloads must stay off the export: {route!r}"
    f = fields_of(route)
    assert "board-header" in f and "labels" in f, f"the headline trim is board-header,labels, got {f!r}"
    assert "comments" not in f, f"the headline path never pays the comments section (only comment_query widens it), got {f!r}"
    assert out, "a no-filter call on a non-empty board must answer rows"


def s_one_get_comment_query():
    t, _ = drive(comment_query="needle")
    gets = [c for c in t.calls if c[0] == "GET"]
    assert len(gets) == 1, f"the comment leg rides the SAME one GET (no fan-out), saw {len(gets)}"
    f = fields_of(gets[0][1])
    assert "comments" in f, f"comment_query widens the trim with comments, got {f!r}"


def s_archived_default_excludes():
    _, out = drive()
    assert ids(out) == ["c1", "c3"], f"the DEFAULT answer excludes archived cards (c2), got {ids(out)}"
    for r in out:
        assert isinstance(r["archived"], bool), f"every row keeps its archived flag: {r!r}"
        assert r["archived"] is False, f"the default answer carries no archived row: {r!r}"


def s_archived_inclusion():
    _, out = drive(include_archived=True)
    assert ids(out) == ["c1", "c2", "c3"], f"include_archived=True opts archived rows IN alongside non-archived (inclusion, not replacement), got {ids(out)}"
    by_id = {r["id"]: r for r in out}
    assert by_id["c2"]["archived"] is True, f"the archived row is FLAGGED, not laundered: {by_id['c2']!r}"
    assert by_id["c1"]["archived"] is False, f"non-archived rows keep their flag: {by_id['c1']!r}"


def s_comment_join_any():
    _, out = drive(comment_query="needle")  # c3's body says NEEDLE — case-insensitive
    assert ids(out) == ["c3"], f"comment_query matches when ANY comment row matches (joined on cardId), got {ids(out)}"
    _, out = drive(comment_query="needlE")
    assert ids(out) == ["c3"], f"the match is case-insensitive in both directions, got {ids(out)}"


def s_card_number_forms():
    _, out = drive(card_number=101)
    assert ids(out) == ["c1"], f"card_number matches the wire cardNumber (int form), got {ids(out)}"
    _, out = drive(card_number="AD-101")
    assert ids(out) == ["c1"], f"card_number accepts the AD-<n> display form, got {ids(out)}"
    _, out = drive(card_number="ad-101")
    assert ids(out) == ["c1"], f"the prefix strips case-insensitively, got {ids(out)}"


def s_query_substring():
    _, out = drive(query="DEDUPE")
    assert ids(out) == ["c1"], f"query is a case-insensitive substring on title, got {ids(out)}"
    _, out = drive(query="oard ded")
    assert ids(out) == ["c1"], f"the substring need not start at a word boundary, got {ids(out)}"


def s_id_filters():
    # include_archived=False pinned: the archived posture is a4's contract,
    # not these filters' — a default-flip mutant must redden a4 alone.
    _, out = drive(card_id="c3", include_archived=False)
    assert ids(out) == ["c3"], f"card_id matches the normalized id, got {ids(out)}"
    _, out = drive(list_id="L2", include_archived=False)
    assert ids(out) == ["c3"], f"list_id narrows, got {ids(out)}"
    _, out = drive(swimlane_id="S2", include_archived=False)
    assert ids(out) == ["c3"], f"swimlane_id narrows, got {ids(out)}"
    _, out = drive(label_id="l2", include_archived=False)
    assert ids(out) == ["c3"], f"label_id narrows on the export labelIds, got {ids(out)}"
    # AND-combination: every filter that matches "e" in a title would widen an
    # OR; list_id L2 must still cut it to c3.
    _, out = drive(query="e", list_id="L2", include_archived=False)
    assert ids(out) == ["c3"], f"filters AND-combine, got {ids(out)}"


def s_miss_is_empty():
    # The ONLY miss-expectation scenario in the battery: a raise-on-miss
    # mutant must redden a6 alone (any miss asserted inside an a3 scenario
    # would cross-wire that drift onto a3 as well).
    _, out = drive(query="zzz-no-such-title")
    assert out == [], f"a filter miss is an empty list, never an error, got {out!r}"
    _, out = drive(card_number=999)
    assert out == [], f"a card-number miss is an empty answer too, got {out!r}"


def s_raise_bodyless():
    try:
        drive(doc=None)
    except WekanError:
        return
    raise AssertionError("a bodyless export answer must RAISE (the payload carries no degradation flag — AC5)")


def s_raise_cards_keyless():
    doc = make_doc()
    del doc["cards"]
    try:
        drive(doc=doc)
    except WekanError:
        return
    raise AssertionError("a cards-keyless export document must RAISE (absent = malformed pull, never a folded empty — AC5)")


def s_comments_keyless():
    doc = make_doc()
    del doc["comments"]
    try:
        drive(doc=doc, comment_query="needle")
    except WekanError:
        return
    raise AssertionError("a comment-query call on a comments-keyless document must RAISE (selected-but-absent = malformed pull, AC5)")


def s_row_keys_labels():
    _, out = drive(include_archived=False)
    by_id = {r["id"]: r for r in out}
    assert set(by_id) == {"c1", "c3"}, f"_id normalizes to id, got {sorted(by_id)}"
    for r in out:
        assert set(r) == {"id", "card_number", "title", "archived", "labels"}, \
            f"rows carry EXACTLY the five keys (AC5), got {sorted(r)}"
    c1 = by_id["c1"]
    assert c1["card_number"] == 101, f"card_number comes off the export doc, got {c1!r}"
    assert c1["title"] == "Board Dedupe Check", f"title comes off the export doc, got {c1!r}"
    assert c1["labels"] == {"l1": "bug"}, f"labels is an id->name map from the export labels section, got {c1['labels']!r}"


scenario("one-get-headline", s_one_get_headline)
scenario("one-get-comment-query", s_one_get_comment_query)
scenario("archived-default-excludes", s_archived_default_excludes)
scenario("archived-inclusion", s_archived_inclusion)
scenario("comment-join-any", s_comment_join_any)
scenario("card-number-forms", s_card_number_forms)
scenario("query-substring", s_query_substring)
scenario("id-filters", s_id_filters)
scenario("miss-is-empty", s_miss_is_empty)
scenario("raise-bodyless", s_raise_bodyless)
scenario("raise-cards-keyless", s_raise_cards_keyless)
scenario("comments-keyless", s_comments_keyless)
scenario("row-keys-labels", s_row_keys_labels)

if blind:
    print(f"HARNESS: {len(blind)} unmodeled-name blind spot(s)", file=sys.stderr)
    sys.exit(2)
sys.exit(1 if n_fail else 0)
PYEOF

# --- a1: registry arms (AC1) ---------------------------------------------------
if want a1; then
  python3 "$TMP/a1check.py" "$SERVER" >/dev/null \
    || fail "a1[AC1]: the registry-arm contract is not satisfied (reason above; designed red before C01 dev)"
  # The sanctioned C01 arithmetic (chunk AC1): +1 read, 23/28/51. Compared
  # against the registry-parity reading, never a doc literal (README count law).
  [ "$REG_READS $REG_WRITES $REG_TOTAL" = "23 28 51" ] \
    || fail "a1[AC1]: the registry reads $REG_READS reads + $REG_WRITES writes = $REG_TOTAL total — the sanctioned C01 arithmetic is 23 reads / 28 writes / 51 total (search_cards is one READ)"
  ok "a1[AC1]: search_cards registers under @mcp.tool only (absent from _write_tool); the READ_ONLY gate is intact; the registry reads 23/28/51 (the C01 re-pin, read through registry-parity)"
fi

# --- a2: export backend (AC2) — statics + one-GET exec -------------------------
if want a2; then
  python3 "$TMP/a2check.py" "$SERVER" >/dev/null \
    || fail "a2[AC2]: the export-backend contract is not satisfied (reason above; designed red before C01 dev)"
  out="$(python3 "$TMP/card-search-exec.py" "$SERVER" 2>&1)" \
    || { printf '%s\n' "$out" >&2; fail "a2[AC2]: search_cards could not be driven offline (designed red before C01 dev, or a harness blind spot — reason above)"; }
  for s in one-get-headline one-get-comment-query; do
    grep -q "^SCENARIO $s OK" <<<"$out" || { printf '%s\n' "$out" >&2; fail "a2[AC2]: the $s arm failed — ONE export GET, attachments=false, the conditional fields= trim, no /lists/ path, no per-card fan-out"; }
  done
  ok "a2[AC2]: ONE board-export GET with attachments=false; fields= is the conditional pair; no by-list path, no fan-out, no unconditional comments section"
fi

# --- a3: signature + filter semantics (AC3) ------------------------------------
if want a3; then
  python3 "$TMP/a3check.py" "$SERVER" >/dev/null \
    || fail "a3[AC3]: the signature contract is not satisfied (reason above; designed red before C01 dev)"
  out="$(python3 "$TMP/card-search-exec.py" "$SERVER" 2>&1)" \
    || { printf '%s\n' "$out" >&2; fail "a3[AC3]: search_cards could not be driven offline (designed red before C01 dev, or a harness blind spot — reason above)"; }
  for s in card-number-forms query-substring id-filters; do
    grep -q "^SCENARIO $s OK" <<<"$out" || { printf '%s\n' "$out" >&2; fail "a3[AC3]: the $s arm failed — card_number takes int and AD-<n> forms, query is a case-insensitive title substring, the id filters narrow and AND-combine"; }
  done
  ok "a3[AC3]: board_id required; the eight filter args carry their defaults; card_number takes both forms; query is a case-insensitive substring; filters AND-combine"
fi

# --- a4: archived semantics (AC4) ----------------------------------------------
if want a4; then
  python3 "$TMP/a4check.py" "$SERVER" >/dev/null \
    || fail "a4[AC4]: the archived-default contract is not satisfied (reason above; designed red before C01 dev)"
  out="$(python3 "$TMP/card-search-exec.py" "$SERVER" 2>&1)" \
    || { printf '%s\n' "$out" >&2; fail "a4[AC4]: search_cards could not be driven offline (designed red before C01 dev, or a harness blind spot — reason above)"; }
  for s in archived-default-excludes archived-inclusion; do
    grep -q "^SCENARIO $s OK" <<<"$out" || { printf '%s\n' "$out" >&2; fail "a4[AC4]: the $s arm failed — the default EXCLUDES archived, include_archived=True opts them IN alongside (not a swap), every row flagged"; }
  done
  ok "a4[AC4]: exclude-by-default with opt-in INCLUSION (not replacement); every row keeps its archived flag"
fi

# --- a5: comment leg (AC3-comment) ---------------------------------------------
if want a5; then
  python3 "$TMP/a5check.py" "$SERVER" >/dev/null \
    || fail "a5[AC3-comment]: the comment-leg contract is not satisfied (reason above; designed red before C01 dev)"
  out="$(python3 "$TMP/card-search-exec.py" "$SERVER" 2>&1)" \
    || { printf '%s\n' "$out" >&2; fail "a5[AC3-comment]: search_cards could not be driven offline (designed red before C01 dev, or a harness blind spot — reason above)"; }
  for s in comment-join-any comments-keyless; do
    grep -q "^SCENARIO $s OK" <<<"$out" || { printf '%s\n' "$out" >&2; fail "a5[AC3-comment]: the $s arm failed — any-comment-matches joined on cardId, case-insensitive; a comments-keyless comment-query call RAISES (no or-[] fold)"; }
  done
  ok "a5[AC3-comment]: comment_query joins the export comments on cardId (any-match, case-insensitive); the selected-but-absent comments key raises"
fi

# --- a6: row keys + failure law (AC5) ------------------------------------------
if want a6; then
  python3 "$TMP/a6check.py" "$SERVER" >/dev/null \
    || fail "a6[AC5]: the row-key/failure-law contract is not satisfied (reason above; designed red before C01 dev)"
  out="$(python3 "$TMP/card-search-exec.py" "$SERVER" 2>&1)" \
    || { printf '%s\n' "$out" >&2; fail "a6[AC5]: search_cards could not be driven offline (designed red before C01 dev, or a harness blind spot — reason above)"; }
  for s in row-keys-labels miss-is-empty raise-bodyless raise-cards-keyless; do
    grep -q "^SCENARIO $s OK" <<<"$out" || { printf '%s\n' "$out" >&2; fail "a6[AC5]: the $s arm failed — exactly five row keys with labels as an id->name map, a miss answers [], bodyless/cards-keyless answers RAISE"; }
  done
  ok "a6[AC5]: rows carry exactly {id, card_number, title, archived, labels} with labels id->name; a miss is []; bodyless/cards-keyless raise"
fi

# --- a7: doc parity (AC6) --------------------------------------------------------
if want a7; then
  python3 "$PARITY" claims "$SERVER" "$README" "$SKILL_MCP" "$CALLS" \
    || fail "a7[AC6]: a tool-count claim in README/SKILL/call-shapes no longer matches the live registry ($REG_TOTAL = $REG_READS reads + $REG_WRITES writes) — the count follows server.py, it is not a literal to re-pin (reason above)"
  python3 "$PARITY" rows "$SERVER" "$README" "$CALLS" \
    || fail "a7[AC6]: README's Tools-exposed table and the call-shapes ledger must carry exactly one row per registered name — search_cards needs a row each (reason above)"
  for doc in "$README" "$SKILL_MCP" "$CALLS"; do
    grep -qF '`search_cards`' "$doc" || fail "a7[AC6]: $doc does not name \`search_cards\` — the new read tool must ride every inventory that names the surface (AC6)"
  done
  row="$(grep -E '^\|[[:space:]]*`search_cards`[[:space:]]*\|' "$CALLS" || true)"
  [ -n "$row" ] || fail "a7[AC6]: call-shapes.md carries no table row for search_cards (the ROW-regex shape | \`name\` | ... |)"
  grep -q 'source-only 2026-12' <<<"$row" \
    || fail "a7[AC6]: the call-shapes row must carry its \`source-only 2026-12\` evidence stamp (deployed build lags; the live probe is the owner's post-deploy leg)"
  ok "a7[AC6]: doc count claims + table rows equal the live registry; search_cards rides README/SKILL/call-shapes with its source-only 2026-12 stamp"
fi

# --- a8: dependency guard (AC7-adjacent) ----------------------------------------
if want a8; then
  python3 - "$PYPROJECT" <<'PY' || fail "a8[AC7-adjacent]: containers/wekan-mcp/pyproject.toml moved off its recorded two-dep baseline — the chunk adds no dependency (re-pin this arm only in the commit that legitimately lands one)"
import sys, tomllib
data = tomllib.load(open(sys.argv[1], "rb"))
got = sorted(data["project"]["dependencies"])
want = sorted(["fastmcp>=4.1,<5", "httpx>=0.27,<1"])
if got != want:
    print(f"dependencies {got}, want the recorded baseline {want}")
    sys.exit(1)
PY
  ok "a8[AC7-adjacent]: pyproject.toml keeps its recorded two-dep baseline (no new dependency)"
fi

# --- a9: red controls — compliant fixture + eleven drifts (non-vacuity) ---------
if want a9; then
  cat >"$TMP/compliant.py" <<'PYEOF'
from typing import Optional

READ_ONLY = False
_write_tool = (lambda fn: fn) if READ_ONLY else (lambda fn: fn)


def _embedded_error(resp, what: str) -> None:
    if isinstance(resp, dict) and "error" in resp:
        reason = f" ({resp['reason']})" if "reason" in resp else ""
        raise WekanError(f"{what}: WeKan answered 200 with an error body: {resp['error']}{reason}")


@mcp.tool
def search_cards(
    board_id: str,
    query: Optional[str] = None,
    comment_query: Optional[str] = None,
    card_number: Optional[int] = None,
    card_id: Optional[str] = None,
    list_id: Optional[str] = None,
    swimlane_id: Optional[str] = None,
    label_id: Optional[str] = None,
    include_archived: bool = False,
) -> list[dict]:
    """Search cards on one board by title substring, comment text, card
    number or id, narrowed by list/swimlane/label/archived filters. ONE
    board-export GET (the by-list route hard-projects cardNumber/labelIds
    away), fields= trimmed board-header,labels and widened with comments
    only when comment_query is given. A filter miss answers []; a
    bodyless/cards-keyless export RAISES. Archived cards are excluded by
    default; include_archived=True opts them in, flagged. Source-only
    evidence: never probed live."""
    fields = "board-header,labels"
    if comment_query:
        fields += ",comments"
    doc = _wekan.get(
        f"/api/boards/{board_id}/export"
        f"?attachments=false&fields={fields}"
    )
    _embedded_error(doc, "search_cards")
    if not isinstance(doc, dict) or not doc:
        raise WekanError("search_cards: the export answer is not a board document")
    if "cards" not in doc:
        raise WekanError("search_cards: the export lacks its cards key")
    if comment_query and "comments" not in doc:
        raise WekanError("search_cards: the export lacks its comments key")
    needle = comment_query.lower() if comment_query else None
    comment_hits = set()
    if needle is not None:
        for c in doc["comments"]:
            if isinstance(c, dict) and needle in str(c.get("comment") or "").lower():
                comment_hits.add(c.get("cardId"))
    label_names = {
        l.get("_id"): l.get("name")
        for l in doc.get("labels", []) if isinstance(l, dict)
    }
    rows = []
    for card in doc["cards"]:
        if not isinstance(card, dict):
            continue
        archived = bool(card.get("archived", False))
        if archived and not include_archived:
            continue
        cid = card.get("_id")
        if query is not None and query.lower() not in str(card.get("title") or "").lower():
            continue
        if needle is not None and cid not in comment_hits:
            continue
        if card_number is not None:
            wanted = str(card_number).lower()
            if wanted.startswith("ad-"):
                wanted = wanted[3:]
            if str(card.get("cardNumber")).lower() != wanted:
                continue
        if card_id is not None and cid != card_id:
            continue
        if list_id is not None and card.get("listId") != list_id:
            continue
        if swimlane_id is not None and card.get("swimlaneId") != swimlane_id:
            continue
        if label_id is not None and label_id not in (card.get("labelIds") or []):
            continue
        rows.append({
            "id": cid,
            "card_number": card.get("cardNumber"),
            "title": card.get("title"),
            "archived": archived,
            "labels": {lid: label_names.get(lid)
                       for lid in (card.get("labelIds") or [])},
        })
    return rows
PYEOF

  python3 - "$TMP" <<'PY'
import sys
tmp = sys.argv[1]
text = open(f"{tmp}/compliant.py").read()

def sub(name, pairs):
    # Each drift is the ORIGINAL fixture plus its one edit — never a chain,
    # or later drifts would carry earlier mutations and redden extra arms.
    drifted = text
    for old, new in pairs:
        if drifted.count(old) != 1:
            sys.exit(f"fixture fault: {name} anchor found {drifted.count(old)} times (want 1): {old[:60]!r}")
        drifted = drifted.replace(old, new)
    open(f"{tmp}/drift-{name}.py", "w").write(drifted)

sub("no-decorator", [("@mcp.tool\ndef search_cards", "def search_cards")])
sub("as-write", [("@mcp.tool\ndef search_cards", "@_write_tool\ndef search_cards")])
sub("by-list", [('board_id}/export"', 'board_id}/lists/L1/cards"')])
sub("unconditional-comments", [('if comment_query:\n        fields += ",comments"',
                                'if True:\n        fields += ",comments"')])
sub("per-card-fanout", [('    rows = []\n',
                          "    for _c in doc[\"cards\"]:\n        _wekan.get(f\"/api/cards/{_c.get('_id')}\")\n    rows = []\n")])
sub("default-flip", [("include_archived: bool = False", "include_archived: bool = True")])
sub("archived-flag-ignored", [("if archived and not include_archived:", "if archived:")])
sub("or-fold-comments", [
    ('    if comment_query and "comments" not in doc:\n        raise WekanError("search_cards: the export lacks its comments key")\n', ""),
    ("for c in doc[\"comments\"]:", "for c in (doc.get(\"comments\") or []):"),
])
sub("extra-row-key", [('"title": card.get("title"),',
                       '"title": card.get("title"),\n            "list_id": card.get("listId"),')])
sub("miss-raises", [("    return rows", '    if not rows:\n        raise WekanError("search_cards: no matching card")\n    return rows')])
sub("cards-fold", [
    ('    if "cards" not in doc:\n        raise WekanError("search_cards: the export lacks its cards key")\n', ""),
    ("for card in doc[\"cards\"]:", "for card in (doc.get(\"cards\") or []):"),
])
PY

  red_arms() {  # echoes the sorted set of reddened arms for a server file
    local f="$1" red=""
    python3 "$TMP/a1check.py" "$f" >/dev/null 2>&1 || red="$red a1"
    python3 "$TMP/a2check.py" "$f" >/dev/null 2>&1 || red="$red a2"
    python3 "$TMP/a3check.py" "$f" >/dev/null 2>&1 || red="$red a3"
    python3 "$TMP/a4check.py" "$f" >/dev/null 2>&1 || red="$red a4"
    python3 "$TMP/a5check.py" "$f" >/dev/null 2>&1 || red="$red a5"
    python3 "$TMP/a6check.py" "$f" >/dev/null 2>&1 || red="$red a6"
    local out
    out="$(python3 "$TMP/card-search-exec.py" "$f" 2>&1)" || true
    grep -q '^SCENARIO one-get-.* FAIL' <<<"$out" && red="$red a2"
    grep -q '^SCENARIO \(card-number-forms\|query-substring\|id-filters\) FAIL' <<<"$out" && red="$red a3"
    grep -q '^SCENARIO archived-.* FAIL' <<<"$out" && red="$red a4"
    grep -q '^SCENARIO \(comment-join-any\|comments-keyless\) FAIL' <<<"$out" && red="$red a5"
    grep -q '^SCENARIO \(row-keys-labels\|miss-is-empty\|raise-bodyless\|raise-cards-keyless\) FAIL' <<<"$out" && red="$red a6"
    echo "$red" | tr ' ' '\n' | sed '/^$/d' | sort -u | tr '\n' ' ' | sed 's/ $//'
  }

  # The harness must run CLEAN on the fixture (exit 0): a blind-spot exit-2
  # would otherwise read as "no reddened arm" and pass the negative control
  # vacuously.
  python3 "$TMP/card-search-exec.py" "$TMP/compliant.py" >/dev/null \
    || fail "a9: NEGATIVE CONTROL FAILED — the exec harness did not run clean (exit 0) on the compliant fixture: the arms are unsatisfiable or the harness is blind"

  green="$(red_arms "$TMP/compliant.py")"
  [ -z "$green" ] || fail "a9: NEGATIVE CONTROL FAILED — the compliant fixture reddens arm(s) [$green]; the checkers are unsatisfiable as written"

  declare -A EXPECT=(
    [no-decorator]="a1"
    [as-write]="a1"
    [by-list]="a2"
    [unconditional-comments]="a2"
    [per-card-fanout]="a2"
    [default-flip]="a4"
    [archived-flag-ignored]="a4"
    [or-fold-comments]="a5"
    [extra-row-key]="a6"
    [miss-raises]="a6"
    [cards-fold]="a6"
  )
  for drift in no-decorator as-write by-list unconditional-comments per-card-fanout \
               default-flip archived-flag-ignored or-fold-comments extra-row-key miss-raises cards-fold; do
    got="$(red_arms "$TMP/drift-$drift.py")"
    [ "$got" = "${EXPECT[$drift]}" ] \
      || fail "a9: the $drift drift reddened [$got], want exactly [${EXPECT[$drift]}] — a drift that reddens more than its arm (or none) means an arm is over- or under-pinned"
  done

  # The parity arm's control: a doc claiming a stale count reddens claims.
  stale=$((REG_TOTAL - 1))
  printf 'The server exposes %s typed tools.\n' "$stale" >"$TMP/stale-count.md"
  if python3 "$PARITY" claims "$SERVER" "$TMP/stale-count.md" >/dev/null 2>&1; then
    fail "a9: NEGATIVE CONTROL FAILED — a doc claiming $stale tools still passes the parity arm against a $REG_TOTAL registry: the claims arm is decoration"
  fi

  ok "a9: the compliant fixture satisfies every checker and each of the eleven drifts (no decorator, as-write, by-list, unconditional comments, per-card fan-out, default flip, ignored archived flag, comments or-fold, extra row key, miss-raises, cards or-fold) reddens exactly its arm(s); a stale count reddens the parity arm"
fi

printf 'PASS: wekan-mcp card-search checks (%d ok)\n' "$checks"