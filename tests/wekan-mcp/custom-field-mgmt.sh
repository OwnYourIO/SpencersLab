#!/usr/bin/env bash
# wekan-mcp custom-field management verbs contract (AD-376, 2026/2026-12-ad-376-
# feat-mcp-board-coord-batch, C01): the three bounded write verbs
# rename_custom_field / replace_dropdown_options / delete_custom_field on the
# upstream PUT/DELETE /api/boards/{b}/custom-fields/{id} routes (EXPLORE A §3),
# each pre-reading the field and failing loud on absent/redundant state BEFORE
# any write (v12.99 has NO 404 guard — a missing field answers 200-no-op, so
# the verb must never trust a server-side refusal), and the doc/count parity
# that moves 47 -> 50 in the same commit.
#
# Contract source: chunks/C01.md "## Tests" + "Acceptance criteria". AC trace:
#   t1[AC1] registry arms — all three verbs @_write_tool ONLY (the readonly
#          tier hides writes by construction), the READ_ONLY gate intact, and
#          the sanctioned count arithmetic 22/28/50 (reads stay 22; +3 writes).
#   t2[AC2] route legs — every verb pre-reads via the custom-fields GET path
#          BEFORE its write; one named field per call (no glob/title/bulk
#          argument on any signature); rename PUTs {"name": …}, replace PUTs
#          {"settings": {"dropdownItems": […]}}, delete DELETEs the same path.
#   t3[AC3] body shape — settings ride VERBATIM (never a json.dumps string);
#          name-matching items keep their existing option ids; new items carry
#          caller-supplied ids (no server mint exists on the field-level
#          route); proven by offline exec with a stub client.
#   t4[AC2] redundant-state properties — an absent field (and, for replace, an
#          absent dropdown type) raises WekanError BEFORE any write; the
#          green paths still write.
#   t5[AC4] docstring-ledger properties — delete's $pull cascade (a field
#          delete REMOVES stored card values; only dropdown-ITEM deletion
#          orphans), replace's caller-minted-id ledger, rename's no-404
#          posture — pinned as PROPERTIES, never verbatim sentences (the
#          cf-168 lesson: a token pin couples suites that cannot see each
#          other; skill-surface.sh t7 bans camelCase tokens under
#          skills/wekan/wekan-mcp/).
#   t6[AC1] count/doc parity — registry-parity claims/rows green for the moved
#          docs (README/SKILL/call-shapes/wekan-api) + a row and a backticked
#          name per new verb + the server module-docstring destructive
#          enumeration extended (L15-21 precedent).
#   t7      red controls — a compliant synthetic fixture satisfies every arm;
#          five degraded copies each redden exactly one arm (the folder's
#          non-vacuity rule: a green arm that cannot redden is decoration).
#
# Statics + offline-exec only (suite README posture): no server start, no
# network, no pytest. The live tools/list readback is the OWNER's post-deploy
# probe (deployed-build lag law); the pipeline's proof is this battery + CI.
#
# Red posture at authoring (the designed half-change, cf-68 precedent): the
# implementation has not landed, so t1-t6 are DESIGNED RED at this tip — each
# red names the missing custom-field capability, never a harness fault. t7
# proves the arms are satisfiable AND responsive against a compliant synthetic
# fixture plus five degraded copies. Review may re-point every static + exec
# arm at a scratch tree with WEKAN_SERVER=<path>.
#
# Usage:
#   bash tests/wekan-mcp/custom-field-mgmt.sh            # t1..t7
#   bash tests/wekan-mcp/custom-field-mgmt.sh t3 t4      # subset
#   WEKAN_SERVER=<path> bash tests/wekan-mcp/custom-field-mgmt.sh t1   # non-vacuity probe
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

SERVER="${WEKAN_SERVER:-containers/wekan-mcp/wekan_mcp/server.py}"
README="containers/wekan-mcp/README.md"
SKILL_MCP="skills/wekan/wekan-mcp/SKILL.md"
CALLS="skills/wekan/wekan-mcp/references/call-shapes.md"
SKILL_API="skills/wekan/wekan-api/SKILL.md"
PARITY="tests/wekan-mcp/registry-parity.py"
TMP="$(mktemp -d /tmp/opencode/wekan-cfmgmt-test.XXXXXX)"

checks=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^t[1-7]$ ]] || fail "unknown test id '$a' (expected t1..t7)"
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

# --- shared checkers (t1-t6 run them on $SERVER; t7 re-runs them on the
# --- compliant fixture and the five drift copies — the cf-52 non-vacuity shape) ---

cat >"$TMP/t1check.py" <<'PYEOF'
import ast, re, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

VERBS = ("rename_custom_field", "replace_dropdown_options", "delete_custom_field")
for name in VERBS:
    fn = funcs.get(name)
    if fn is None:
        bad(f"t1: {name} is not defined in {sys.argv[1]} — the AD-376 C01 custom-field capability has not landed (designed red)")
    kinds = set()
    for d in fn.decorator_list:
        if isinstance(d, ast.Name) and d.id == "_write_tool":
            kinds.add("write")
        if isinstance(d, ast.Attribute) and d.attr == "tool" and isinstance(d.value, ast.Name) and d.value.id == "mcp":
            kinds.add("read")
    if kinds != {"write"}:
        bad(f"t1: {name} must register through @_write_tool ONLY (the readonly tier hides writes by construction — no per-tier list), decorator kinds seen: {sorted(kinds) or 'none'}")

# The sanctioned count arithmetic: the numbers arrive as argv and are the
# latest ticket's re-pin, not a recall — AD-384 C01 moved them 22/28/50 ->
# 23/28/51 (search_cards joins the read side). A future +1 moves them
# without a suite edit ONLY by re-pinning this arm in the same commit
# (README count law).
if len(sys.argv) > 2:
    want = tuple(int(x) for x in sys.argv[2].split())
    got = (sum(1 for n in tree.body if isinstance(n, ast.FunctionDef)
               for d in n.decorator_list
               if isinstance(d, ast.Attribute) and d.attr == "tool"
               and isinstance(d.value, ast.Name) and d.value.id == "mcp"),
           sum(1 for n in tree.body if isinstance(n, ast.FunctionDef)
               for d in n.decorator_list if isinstance(d, ast.Name) and d.id == "_write_tool"))
    if got != want[:2]:
        bad(f"t1: registry counts {got[0]} reads + {got[1]} writes, want {want[0]} reads + {want[1]} writes (the sanctioned C01 arithmetic {want[0]}/{want[1]}/{want[0]+want[1]})")

# The readonly gate is the existing @_write_tool mechanism alone (DECISIONS):
# a write verb can never leak onto the readonly tier.
if not re.search(r"_write_tool\s*=.*READ_ONLY", src):
    bad("t1: the READ_ONLY-conditional _write_tool definition is gone — the readonly gating shape changed (AC1: gating is the existing decorator alone)")
print("ok: t1")
PYEOF

cat >"$TMP/t2check.py" <<'PYEOF'
import ast, re, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

FIELD_PUT = re.compile(r"custom-fields/\{[^}]+\}")

SIGS = {
    "rename_custom_field": ["board_id", "field_id", "name"],
    "replace_dropdown_options": ["board_id", "field_id", "options"],
    "delete_custom_field": ["board_id", "field_id"],
}
for name, want_args in SIGS.items():
    fn = funcs.get(name)
    if fn is None:
        bad(f"t2: {name} is not defined in {sys.argv[1]} — the AD-376 C01 custom-field capability has not landed (designed red)")
    argn = [a.arg for a in fn.args.args]
    if argn != want_args:
        bad(f"t2: {name} args {argn}, want {want_args} — one NAMED field per call (AD-193/AD-284 precedent: no glob, no title matching, no bulk argument of any kind)")
    b = ast.get_source_segment(src, fn)
    g = b.find("/api/boards/")
    m = FIELD_PUT.search(b)
    if g == -1:
        bad(f"t2: {name} must address the board-scoped custom-fields route /api/boards/{{board_id}}/custom-fields/{{field_id}} (EXPLORE A §3)")
    if not m:
        bad(f"t2: {name} has no custom-fields field segment — the verb must carry no second object selector")
    # The pre-read must precede the write leg.
    pre = b.find("_wekan.get(")
    write = min([x for x in (b.find("_wekan.put("), b.find("_wekan.delete(")) if x != -1] or [-1])
    if pre == -1:
        bad(f"t2: {name} must pre-read the field via the get path before any write (v12.99 has NO 404 guard — a missing field answers 200-no-op; the verb must never trust a server-side refusal, AC2)")
    if write == -1:
        bad(f"t2: {name} issues no write leg (PUT for rename/replace, DELETE for delete)")
    if pre > write:
        bad(f"t2: {name} must resolve the field (the pre-read) BEFORE the write — a fail-loud check after the write is not a fail-loud check (AC2)")

# Route-method legs: rename/replace PUT, delete DELETE (EXPLORE A §3).
for name, method in (("rename_custom_field", "put"), ("replace_dropdown_options", "put"), ("delete_custom_field", "delete")):
    b = ast.get_source_segment(src, funcs[name])
    if f"_wekan.{method}(" not in b:
        bad(f"t2: {name} must write through _wekan.{method} (the upstream route's method for this operation)")
print("ok: t2")
PYEOF

cat >"$TMP/t3static.py" <<'PYEOF'
import ast, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

fn = funcs.get("replace_dropdown_options")
if fn is None:
    bad("t3: replace_dropdown_options is not defined — the AD-376 C01 custom-field capability has not landed (designed red)")
# Settings ride VERBATIM (the create_custom_field precedent, EXPLORE A §2):
# a .dumps( string form is the exact failure mode this ban exists for. The
# ban is AST-precise on CALL nodes — a docstring may NAME json.dumps while
# explaining the ban; only a call ships the string form.
for node in ast.walk(fn):
    if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr == "dumps":
        bad("t3: replace_dropdown_options must store settings VERBATIM (never a .dumps string form — the create-path precedent; a string form is refused by the field-level route)")
for verb in ("rename_custom_field", "delete_custom_field"):
    fn2 = funcs.get(verb)
    if fn2 is None:
        bad(f"t3: {verb} is not defined (designed red)")
print("ok: t3static")
PYEOF

cat >"$TMP/t5check.py" <<'PYEOF'
import ast, re, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

# The ledger facts pinned as PROPERTIES (token groups with phrasing
# alternation), never verbatim sentences — cf-168: a token pin couples suites
# that cannot see each other, a property pin does not.
def delete_ledger(doc):
    miss = []
    # The v12.99 $pull cascade: field delete REMOVES stored card values from
    # every card (the correction of the card's scope-note line); only
    # dropdown-ITEM deletion orphans stored values.
    if not re.search(r"(?i)\$pull|pull", doc) or not re.search(r"(?i)remov|strip|clear", doc):
        miss.append("pull-cascade-removal")
    if not re.search(r"(?i)orphan", doc):
        miss.append("orphan-boundary")
    return miss

def replace_ledger(doc):
    miss = []
    if not re.search(r"(?i)caller|client", doc) or not re.search(r"(?i)mint|supply|provide", doc):
        miss.append("caller-minted-ids")
    if not re.search(r"(?i)preserv|keep|retain|existing", doc) or not re.search(r"(?i)name", doc):
        miss.append("name-match-id-preservation")
    return miss

def rename_ledger(doc):
    miss = []
    if not re.search(r"(?i)pre-?read|reads? (the )?field|verif|check", doc) and not re.search(r"(?i)404|no-op|refus", doc):
        miss.append("no-404-posture")
    return miss

checks = {
    "delete_custom_field": delete_ledger,
    "replace_dropdown_options": replace_ledger,
    "rename_custom_field": rename_ledger,
}
bad = []
for name, ledger in checks.items():
    fn = funcs.get(name)
    if fn is None:
        print(f"t5: {name} is not defined in {sys.argv[1]} — the AD-376 C01 custom-field capability has not landed (designed red)", file=sys.stderr)
        sys.exit(1)
    doc = ast.get_docstring(fn) or ""
    miss = ledger(doc)
    if miss:
        bad.append(f"{name} docstring is missing {miss}")
if bad:
    print("t5: " + "; ".join(bad), file=sys.stderr); sys.exit(1)
print("ok: t5")
PYEOF

# --- the offline exec harness: AST-extract the three verbs into a stubbed
# --- namespace and drive them through a route-ordered transport (the
# --- archive-card.sh t2/t4 recipe family). Prints one SCENARIO line per case. ---
cat >"$TMP/cfmgmt-exec.py" <<'PYEOF'
import ast, builtins, re, sys, typing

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

VERBS = ("rename_custom_field", "replace_dropdown_options", "delete_custom_field")
for name in VERBS:
    if not callable(ns.get(name)):
        print(f"DESIGNED-RED: {name} is not defined in {path} — the AD-376 C01 custom-field capability has not landed", file=sys.stderr)
        sys.exit(1)

tools = {n: ns[n] for n in VERBS}
for fn_node in (n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name in tools):
    for n in ast.walk(fn_node):
        if isinstance(n, ast.Name) and isinstance(n.ctx, ast.Load) \
                and n.id not in ns and not hasattr(builtins, n.id):
            ns[n.id] = BlindStub(n.id)


class Transport:
    """Route-ordered stub: the custom-fields GET answers a scripted field, the
    PUT/DELETE are recorded. Unknown routes answer benign and are recorded."""

    def __init__(self, field):
        self.calls = []
        self.field = field  # dict | None (None = absent field)

    def get(self, route, *a, **k):
        self.calls.append(("GET", route, None))
        if re.search(r"custom-fields/[^/]+$", route):
            return dict(self.field) if self.field else {}
        return {}

    def put(self, route, json_body=None, *a, **k):
        self.calls.append(("PUT", route, json_body))
        return {"_id": "cfX"}

    def delete(self, route, *a, **k):
        self.calls.append(("DELETE", route, None))
        return {"_id": "cfX"}

    def writes(self):
        return [c for c in self.calls if c[0] in ("PUT", "DELETE")]


FIELD_ROUTE = re.compile(r"^/api/boards/[^/]+/custom-fields/[^/]+$")
blind = []
n_fail = 0

# The existing dropdown shape the verbs pre-read: six cf259-minted options.
EXISTING = {"_id": "cfA", "name": "Difficulty", "type": "dropdown",
            "settings": {"dropdownItems": [
                {"_id": "cf259a0", "name": "Default"},
                {"_id": "cf259a1", "name": "Easy"},
                {"_id": "cf259a2", "name": "Hard"},
                {"_id": "cf259a3", "name": "Small"},
            ]}}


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
    except WekanError as exc:
        n_fail += 1
        print(f"SCENARIO {name} FAIL: unexpected WekanError: {exc}")
    except Exception as exc:
        n_fail += 1
        print(f"SCENARIO {name} FAIL: {type(exc).__name__}: {exc}")


def drive(tool, args, field=None):
    t = Transport(dict(field) if field is not None else None)
    ns["_wekan"] = t
    out = tool(*args)
    return t, out


def s_body_rename():
    t, out = drive(tools["rename_custom_field"], ("B1", "cfA", "Model Map"), EXISTING)
    ws = t.writes()
    assert len(ws) == 1, f"rename must issue exactly one write, saw {len(ws)}"
    route, body = ws[0][1], ws[0][2]
    assert FIELD_ROUTE.match(route), f"write route {route!r} is not the board-scoped custom-fields route"
    assert body == {"name": "Model Map"}, f"body {body!r} must be exactly the name key"


def s_body_replace():
    # Caller items: Default/Easy/Hard keep their EXISTING ids (name-matched);
    # Small is dropped; Fast is new and carries the caller-supplied id.
    caller = [{"_id": "cf259a0", "name": "Default"},
              {"_id": "cf259a1", "name": "Easy"},
              {"_id": "cf259a2", "name": "Hard"},
              {"_id": "cf259f9", "name": "Fast"}]
    t, out = drive(tools["replace_dropdown_options"], ("B1", "cfA", caller), EXISTING)
    ws = t.writes()
    assert len(ws) == 1, f"replace must issue exactly one write, saw {len(ws)}"
    route, body = ws[0][1], ws[0][2]
    assert FIELD_ROUTE.match(route), f"write route {route!r} is not the board-scoped custom-fields route"
    assert isinstance(body.get("settings"), dict), f"body {body!r} must carry a settings OBJECT (verbatim, never a json.dumps string)"
    items = body["settings"].get("dropdownItems")
    assert isinstance(items, list), f"settings.dropdownItems must be a list of option objects, got {items!r}"
    got = {it.get("name"): it.get("_id") for it in items}
    assert got.get("Default") == "cf259a0", f"name-matched items must keep their existing option id (stored card values ARE option ids, cf-259 C02), got {got!r}"
    assert got.get("Easy") == "cf259a1" and got.get("Hard") == "cf259a2", f"every name-matched item keeps its existing id, got {got!r}"
    assert got.get("Fast") == "cf259f9", f"a NEW item carries the caller-supplied id (no server mint exists on the field-level route), got {got!r}"
    assert "Small" not in got, f"the caller's option list REPLACES the stored one (Small absent), got {got!r}"


def s_body_replace_new_without_id():
    caller = [{"name": "Fast"}]  # no _id on a NEW item
    try:
        drive(tools["replace_dropdown_options"], ("B1", "cfA", caller), EXISTING)
    except WekanError:
        return
    raise AssertionError("a new item without a caller-supplied id must fail loud (no server mint exists on the field-level route)")


def s_body_delete():
    t, out = drive(tools["delete_custom_field"], ("B1", "cfA"), EXISTING)
    ws = t.writes()
    assert len(ws) == 1, f"delete must issue exactly one write, saw {len(ws)}"
    route, body = ws[0][1], ws[0][2]
    assert FIELD_ROUTE.match(route), f"write route {route!r} is not the board-scoped custom-fields route"
    assert ws[0][0] == "DELETE", f"delete must use the DELETE method, got {ws[0][0]}"


def s_absent_rename():
    t = Transport(None)  # absent field
    ns["_wekan"] = t
    try:
        tools["rename_custom_field"]("B1", "nope", "X")
    except WekanError:
        assert not t.writes(), "a rename of an ABSENT field must raise BEFORE any write (v12.99 answers 200-no-op)"
        return
    raise AssertionError("rename_custom_field on an absent field did not raise (AC2 fail-loud)")


def s_absent_replace():
    t = Transport(None)
    ns["_wekan"] = t
    try:
        tools["replace_dropdown_options"]("B1", "nope", [{"name": "Fast"}])
    except WekanError:
        assert not t.writes(), "an options replace on an ABSENT field must raise BEFORE any write"
        return
    raise AssertionError("replace_dropdown_options on an absent field did not raise (AC2)")


def s_absent_delete():
    t = Transport(None)
    ns["_wekan"] = t
    try:
        tools["delete_custom_field"]("B1", "nope")
    except WekanError:
        assert not t.writes(), "a delete of an ABSENT field must raise BEFORE any write (a repeat delete answers 200 on v12.99)"
        return
    raise AssertionError("delete_custom_field on an absent field did not raise (AC2)")


def s_nondropdown_replace():
    text_field = {"_id": "cfT", "name": "Variant", "type": "text", "settings": {}}
    t = Transport(text_field)
    ns["_wekan"] = t
    try:
        tools["replace_dropdown_options"]("B1", "cfT", [{"name": "x"}])
    except WekanError:
        assert not t.writes(), "a replace on a NON-DROPDOWN field must raise BEFORE any write"
        return
    raise AssertionError("replace_dropdown_options on a NON-DROPDOWN field must fail loud BEFORE any write (AC2: absent dropdown type)")


def s_green_paths():
    t, _ = drive(tools["rename_custom_field"], ("B1", "cfA", "Model Map"), EXISTING)
    assert t.writes(), "rename on a present field must write"
    t, _ = drive(tools["replace_dropdown_options"], ("B1", "cfA",
                  [{"_id": "cf259a0", "name": "Default"}, {"_id": "cf259f9", "name": "Fast"}]), EXISTING)
    assert t.writes(), "replace on a present dropdown must write"
    t, _ = drive(tools["delete_custom_field"], ("B1", "cfA"), EXISTING)
    assert t.writes(), "delete on a present field must write"


scenario("body-rename", s_body_rename)
scenario("body-replace", s_body_replace)
scenario("body-replace-new-without-id", s_body_replace_new_without_id)
scenario("body-delete", s_body_delete)
scenario("absent-rename", s_absent_rename)
scenario("absent-replace", s_absent_replace)
scenario("absent-delete", s_absent_delete)
scenario("nondropdown-replace", s_nondropdown_replace)
scenario("green-paths", s_green_paths)

if blind:
    print(f"HARNESS: {len(blind)} unmodeled-name blind spot(s)", file=sys.stderr)
    sys.exit(2)
sys.exit(1 if n_fail else 0)
PYEOF

# --- t1: registry arms (AC1) --------------------------------------------------
if want t1; then
  python3 "$TMP/t1check.py" "$SERVER" "23 28 51" >/dev/null \
    || fail "t1[AC1]: the registry-arm contract is not satisfied (reason above; designed red before C01 dev — the sanctioned arithmetic is 23 reads / 28 writes / 51 total)"
  ok "t1[AC1]: all three verbs register under @_write_tool only; the READ_ONLY gate is intact; the registry reads 23/28/51 (the AD-384 C01 re-pin)"
fi

# --- t2: route legs (AC2) -----------------------------------------------------
if want t2; then
  python3 "$TMP/t2check.py" "$SERVER" >/dev/null \
    || fail "t2[AC2]: the route-leg contract is not satisfied (reason above; designed red before C01 dev)"
  ok "t2[AC2]: every verb pre-reads before its write, carries one named field per call, and rides the PUT/DELETE custom-fields legs"
fi

# --- t3: body shape (AC3) — static ban + offline exec -------------------------
if want t3; then
  python3 "$TMP/t3static.py" "$SERVER" >/dev/null \
    || fail "t3[AC3]: the verbatim-settings contract is not satisfied (reason above; designed red before C01 dev)"
  out="$(python3 "$TMP/cfmgmt-exec.py" "$SERVER" 2>&1)" \
    || { printf '%s\n' "$out" >&2; fail "t3[AC3]: the custom-field verbs could not be driven offline (designed red before C01 dev, or a harness blind spot — reason above)"; }
  for s in body-rename body-replace body-replace-new-without-id body-delete; do
    grep -q "^SCENARIO $s OK" <<<"$out" || { printf '%s\n' "$out" >&2; fail "t3[AC3]: the $s arm failed — settings ride verbatim, name-matched ids preserve, new items carry caller ids"; }
  done
  ok "t3[AC3]: bodies ride the exact route shapes (offline exec); settings are a verbatim object; name-matched items keep existing ids; new items carry caller-supplied ids"
fi

# --- t4: redundant-state properties (AC2) — offline exec ----------------------
if want t4; then
  out="$(python3 "$TMP/cfmgmt-exec.py" "$SERVER" 2>&1)" \
    || { printf '%s\n' "$out" >&2; fail "t4[AC2]: the custom-field verbs could not be driven offline (designed red before C01 dev, or a harness blind spot — reason above)"; }
  for s in absent-rename absent-replace absent-delete nondropdown-replace green-paths; do
    grep -q "^SCENARIO $s OK" <<<"$out" || { printf '%s\n' "$out" >&2; fail "t4[AC2]: the $s arm failed — absent field / absent dropdown type must raise WekanError BEFORE any write, and the green paths must still write"; }
  done
  ok "t4[AC2]: absent-field and absent-dropdown-type states raise before any write (offline); the green paths write"
fi

# --- t5: docstring ledger (AC3/AC4) -------------------------------------------
if want t5; then
  python3 "$TMP/t5check.py" "$SERVER" >/dev/null \
    || fail "t5[AC3/AC4]: the docstring-ledger contract is not satisfied (reason above; designed red before C01 dev)"
  ok "t5[AC3/AC4]: delete's \$pull cascade + orphan boundary, replace's caller-minted + name-match preservation, rename's no-404 posture — as properties"
fi

# --- t6: count/doc parity (AC1) ------------------------------------------------
if want t6; then
  python3 "$PARITY" claims "$SERVER" "$README" "$SKILL_MCP" "$CALLS" "$SKILL_API" \
    || fail "t6[AC1]: a tool-count claim in README/SKILL/call-shapes/wekan-api no longer matches the live registry ($REG_TOTAL = $REG_READS reads + $REG_WRITES writes) — the count follows server.py, it is not a literal to re-pin (reason above)"
  python3 "$PARITY" rows "$SERVER" "$README" "$CALLS" \
    || fail "t6[AC1]: README's Tools-exposed table and the call-shapes ledger must carry exactly one row per registered name — the three new verbs need a row each (reason above)"
  for doc in "$README" "$SKILL_MCP" "$CALLS"; do
    for verb in rename_custom_field replace_dropdown_options delete_custom_field; do
      # Backtick-delimited: delete_custom_field is a substring of none of the
      # others, but the backtick form pins the NAME, not prose about it.
      grep -qF '`'"$verb"'`' "$doc" || fail "t6[AC1]: $doc does not name \`$verb\` — the new verbs must ride every write inventory (AC1)"
    done
  done
  # The module-docstring destructive enumeration extends (server.py L15-21
  # precedent): each new verb names itself in the module docstring's exposed
  # destructive-ops list.
  python3 - "$SERVER" <<'PY' || fail "t6[AC1]: the server module docstring's destructive enumeration does not carry all three new verbs (the L15-21 precedent — a bounded destructive verb extends it in the same commit)"
import ast, sys
doc = ast.get_docstring(ast.parse(open(sys.argv[1]).read())) or ""
miss = [v for v in ("rename_custom_field", "replace_dropdown_options", "delete_custom_field") if v not in doc]
if miss:
    print(f"module docstring lacks {miss}"); sys.exit(1)
PY
  ok "t6[AC1]: doc count claims + table rows equal the live registry ($REG_TOTAL = $REG_READS reads + $REG_WRITES writes); all three verbs ride README/SKILL/call-shapes and the module docstring's destructive enumeration"
fi

# --- t7: red controls — compliant fixture + five drifts (non-vacuity) ---------
if want t7; then
  cat >"$TMP/compliant.py" <<'PYEOF'
from typing import Optional

READ_ONLY = False
_write_tool = (lambda fn: fn) if READ_ONLY else (lambda fn: fn)


@_write_tool
def rename_custom_field(board_id: str, field_id: str, name: str) -> dict:
    """Rename one named custom field. The field-level PUT has NO 404 guard on
    the deployed server (a missing field answers 200-no-op), so this verb
    pre-reads the field and refuses an absent one BEFORE any write — it never
    trusts a server-side refusal. Card values survive a rename untouched."""
    field = _wekan.get(f"/api/boards/{board_id}/custom-fields/{field_id}") or {}
    if not field:
        raise WekanError(f"field {field_id} is absent; refusing a rename into a 200-no-op")
    _wekan.put(f"/api/boards/{board_id}/custom-fields/{field_id}", json_body={"name": name})
    return {"renamed": True, "field_id": field_id, "name": name}


@_write_tool
def replace_dropdown_options(board_id: str, field_id: str, options: list) -> dict:
    """Replace a dropdown field's option list. Settings are stored VERBATIM
    (never a json.dumps string). Name-matching items PRESERVE their existing
    option ids — stored card values ARE option ids (cf-259 C02) — and NEW
    items must carry CALLER-SUPPLIED ids: the field-level route mints nothing.
    Removing an option orphans stored answers on it (only a field delete
    cascades)."""
    field = _wekan.get(f"/api/boards/{board_id}/custom-fields/{field_id}") or {}
    if not field:
        raise WekanError(f"field {field_id} is absent; refusing to replace options on nothing")
    if field.get("type") != "dropdown":
        raise WekanError(f"field {field_id} is not a dropdown; it has no options to replace")
    existing = {it.get("name"): it.get("_id")
                for it in (field.get("settings", {}).get("dropdownItems") or [])}
    items = []
    for opt in options:
        name = opt.get("name")
        oid = existing.get(name) or opt.get("_id")
        if not oid:
            raise WekanError(f"new option {name!r} carries no caller-supplied id (the field-level route mints none)")
        items.append({"_id": oid, "name": name})
    _wekan.put(f"/api/boards/{board_id}/custom-fields/{field_id}",
               json_body={"settings": {"dropdownItems": items}})
    return {"replaced": True, "field_id": field_id, "count": len(items)}


@_write_tool
def delete_custom_field(board_id: str, field_id: str) -> dict:
    """Delete one named custom field. DESTRUCTIVE: the upstream before-remove
    hook $pulls the field entry from EVERY card on the board — delete REMOVES
    stored card values, it does NOT orphan them. Only dropdown-ITEM deletion
    orphans stored values. No 404 guard exists on the deployed server; this
    verb pre-reads and refuses an absent field before any write."""
    field = _wekan.get(f"/api/boards/{board_id}/custom-fields/{field_id}") or {}
    if not field:
        raise WekanError(f"field {field_id} is absent; refusing a delete into a 200-no-op")
    _wekan.delete(f"/api/boards/{board_id}/custom-fields/{field_id}")
    return {"deleted": True, "field_id": field_id}
PYEOF

  python3 - "$TMP" <<'PY'
import sys
tmp = sys.argv[1]
text = open(f"{tmp}/compliant.py").read()

def sub(name, old, new):
    if text.count(old) != 1:
        sys.exit(f"fixture fault: {name} anchor found {text.count(old)} times (want 1)")
    open(f"{tmp}/drift-{name}.py", "w").write(text.replace(old, new))

sub("no-decorator", "@_write_tool\ndef rename_custom_field", "def rename_custom_field")
sub("json-dumps", 'json_body={"settings": {"dropdownItems": items}}',
    'json_body={"settings": json.dumps(items)}')
sub("no-pre-read",
    '    field = _wekan.get(f"/api/boards/{board_id}/custom-fields/{field_id}") or {}\n    if not field:\n        raise WekanError(f"field {field_id} is absent; refusing a rename into a 200-no-op")\n',
    "")
sub("cascade-token",
    "the upstream before-remove\n    hook $pulls the field entry from EVERY card on the board — delete REMOVES\n    stored card values, it does NOT orphan them.",
    "the hook removes the field entry.")
sub("caller-id", 'oid = existing.get(name) or opt.get("_id")', 'oid = existing.get(name) or "server-mint"')
PY

  red_arms() {  # echoes the sorted set of reddened arms for a server file
    local f="$1" red=""
    python3 "$TMP/t1check.py" "$f" >/dev/null 2>&1 || red="$red t1"
    python3 "$TMP/t2check.py" "$f" >/dev/null 2>&1 || red="$red t2"
    if ! python3 "$TMP/t3static.py" "$f" >/dev/null 2>&1; then red="$red t3"; fi
    python3 "$TMP/t5check.py" "$f" >/dev/null 2>&1 || red="$red t5"
    local out
    out="$(python3 "$TMP/cfmgmt-exec.py" "$f" 2>&1)" || true
    if grep -q '^SCENARIO body-.* FAIL' <<<"$out"; then red="$red t3"; fi
    if grep -q '^SCENARIO \(absent\|nondropdown\|green\).* FAIL' <<<"$out"; then red="$red t4"; fi
    echo "$red" | tr ' ' '\n' | sed '/^$/d' | sort -u | tr '\n' ' ' | sed 's/ $//'
  }

  green="$(red_arms "$TMP/compliant.py")"
  [ -z "$green" ] || fail "t7: NEGATIVE CONTROL FAILED — the compliant fixture reddens arm(s) [$green]; the checkers are unsatisfiable as written"

  declare -A EXPECT=(
    [no-decorator]="t1"
    [json-dumps]="t3"
    [no-pre-read]="t2 t4"
    [cascade-token]="t5"
    [caller-id]="t3"
  )
  for drift in no-decorator json-dumps no-pre-read cascade-token caller-id; do
    got="$(red_arms "$TMP/drift-$drift.py")"
    [ "$got" = "${EXPECT[$drift]}" ] \
      || fail "t7: the $drift drift reddened [$got], want exactly [${EXPECT[$drift]}] — a drift that reddens more than its arm (or none) means an arm is over- or under-pinned"
  done

  # The sixth drift is a doc drift: a stale count claim reddens the parity arm.
  stale=$((REG_TOTAL - 1))
  printf 'The server exposes %s typed tools.\n' "$stale" >"$TMP/stale-count.md"
  if python3 "$PARITY" claims "$SERVER" "$TMP/stale-count.md" >/dev/null 2>&1; then
    fail "t7: NEGATIVE CONTROL FAILED — a doc claiming $stale tools still passes the parity arm against a $REG_TOTAL registry: the claims arm is decoration"
  fi

  ok "t7: the compliant fixture satisfies every arm and each of the five drifts (missing decorator, json.dumps settings, missing pre-read, missing cascade token, server-minted new id) reddens exactly its arm(s)"
fi

printf 'PASS: wekan-mcp custom-field-mgmt checks (%d ok)\n' "$checks"