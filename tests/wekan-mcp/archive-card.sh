#!/usr/bin/env bash
# wekan-mcp archive-capability contract (AD-284, 2026/2026-12-feat-ad-mcp-archive-capability,
# C01): the two bounded verbs archive_card/unarchive_card + the update_card archive
# field, all on the upstream {"archive": <bool>} branch of the list-scoped card PUT
# (RESEARCH §1), redundant-state calls failing loud (Q5), and the doc/count parity
# that moves 41 -> 43 in the same commit.
#
# Contract source: chunks/C01.md "## Tests" + "Acceptance criteria". AC trace:
#   t1[AC2] registry arms — both verbs @_write_tool, update_card tail end_at,archive
#          with the None default read BY NAME (cf-123 lesson), READ_ONLY gating intact.
#   t2[AC3] route legs — single-card GET precedes the PUT on each surface, the PUT
#          interpolates the resolved list, no caller-supplied list id on any signature.
#   t3[AC4] body shape — the wire key is exactly `archive` with a bool; `archived`
#          never rides a request body; proven by offline exec with a stub client.
#   t4[AC5] Q5 arms — redundant archive / non-archived unarchive / mixed archive+fields
#          each raise WekanError BEFORE any PUT; the green paths still write.
#   t5[AC6] docstring ledger — the four RESEARCH §4 facts + reversibility present as
#          PROPERTIES on all three surfaces (pin properties, not verbatim sentences —
#          cf-168 lesson: a token pin couples suites that cannot see each other).
#   t6[AC1] count/doc parity — registry-parity claims/rows green for the moved docs
#          and a README/call-shapes/SKILL row for each new verb.
#   t7      red controls — six fabricated drifts, each reddening exactly one arm,
#          proven against a compliant synthetic fixture (the folder's non-vacuity rule).
#
# Statics + offline-exec only (suite README posture): no server start, no network, no
# pytest. The live tools/list readback is the OWNER's post-deploy probe (Q4); the
# pipeline's proof is this battery + CI build.
#
# Red posture at authoring (the designed half-change, cf-68 precedent): the
# implementation has not landed, so t1-t6 are DESIGNED RED at this tip — each red names
# the missing archive capability, never a harness fault. t7 proves the arms are
# satisfiable AND responsive against a compliant synthetic fixture plus six degraded
# copies, so a red here names missing implementation, not a broken harness. Review may
# re-point every static + exec arm at a scratch tree with WEKAN_SERVER=<path>.
#
# Usage:
#   bash tests/wekan-mcp/archive-card.sh            # t1..t7
#   bash tests/wekan-mcp/archive-card.sh t3 t4      # subset
#   WEKAN_SERVER=<path> bash tests/wekan-mcp/archive-card.sh t1   # non-vacuity probe
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

SERVER="${WEKAN_SERVER:-containers/wekan-mcp/wekan_mcp/server.py}"
README="containers/wekan-mcp/README.md"
SKILL_MCP="skills/wekan/wekan-mcp/SKILL.md"
CALLS="skills/wekan/wekan-mcp/references/call-shapes.md"
SKILL_API="skills/wekan/wekan-api/SKILL.md"
PARITY="tests/wekan-mcp/registry-parity.py"
TMP="$(mktemp -d /tmp/opencode/wekan-archive-test.XXXXXX)"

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

# The live registry count the doc-parity arms compare against (exit 2 = harness fault,
# never a contract red). Counts are READ, never re-typed here (tests README count law).
read -r REG_READS REG_WRITES REG_TOTAL < <(python3 "$PARITY" counts "$SERVER") \
  || fail "harness: $PARITY could not read the registry out of $SERVER"

# --- shared checkers (written once; t1-t6 run them on $SERVER, t7 re-runs them on
# --- the compliant fixture and the six drift copies — the cf-52 non-vacuity shape) ---

cat >"$TMP/t1check.py" <<'PYEOF'
import ast, re, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

for name in ("archive_card", "unarchive_card"):
    fn = funcs.get(name)
    if fn is None:
        bad(f"t1: {name} is not defined in {sys.argv[1]} — the AD-284 C01 archive capability has not landed (designed red)")
    kinds = set()
    for d in fn.decorator_list:
        if isinstance(d, ast.Name) and d.id == "_write_tool":
            kinds.add("write")
        if isinstance(d, ast.Attribute) and d.attr == "tool" and isinstance(d.value, ast.Name) and d.value.id == "mcp":
            kinds.add("read")
    if kinds != {"write"}:
        bad(f"t1: {name} must register through @_write_tool ONLY (the readonly tier hides writes by construction), decorator kinds seen: {sorted(kinds) or 'none'}")

uc = funcs.get("update_card")
if uc is None:
    bad("t1: update_card disappeared")
argn = [a.arg for a in uc.args.args]
if argn[-2:] != ["end_at", "archive"]:
    bad(f"t1: update_card's tail must read end_at, archive — the newest optional argument goes last (tools.sh t9 / dependencies.sh t5 law), got {argn}")
defaults = uc.args.defaults
idx = argn.index("archive") - (len(argn) - len(defaults))
if idx < 0:
    bad("t1: archive carries no default — every caller would have to pass it (it is an optional extension)")
# Read the default BY NAME (the cf-123 lesson): a positional read pins whichever
# argument lands last the next time the tail grows.
if ast.unparse(defaults[idx]) != "None":
    bad(f"t1: archive must default to None (absent = the existing update_card behavior unchanged)")
ann = ast.unparse(uc.args.args[argn.index("archive")].annotation) if uc.args.args[argn.index("archive")].annotation else None
if ann != "Optional[bool]":
    bad(f"t1: archive must be Optional[bool], got {ann!r}")

# The readonly gate is the existing @_write_tool mechanism alone (DECISIONS): the
# module still defines _write_tool behind the READ_ONLY test, so a write verb can
# never leak onto the readonly tier.
if not re.search(r"_write_tool\s*=.*READ_ONLY", src):
    bad("t1: the READ_ONLY-conditional _write_tool definition is gone — the readonly gating shape changed (AC2: gating is the existing decorator alone)")
print("ok: t1")
PYEOF

cat >"$TMP/t2check.py" <<'PYEOF'
import ast, re, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

def seg(name):
    fn = funcs.get(name)
    if fn is None:
        bad(f"t2: {name} is not defined in {sys.argv[1]} — the AD-284 C01 archive capability has not landed (designed red)")
    return ast.get_source_segment(src, fn)

LIST_PUT = re.compile(r"lists/\{[^}]+\}/cards/\{card_id\}")

for name in ("archive_card", "unarchive_card"):
    b = seg(name)
    argn = [a.arg for a in funcs[name].args.args]
    if argn != ["board_id", "card_id"]:
        bad(f"t2: {name} args {argn}, want (board_id, card_id) — the caller NEVER supplies a list id; the PUT's list segment is resolved from the single-card GET (AC3)")
    g = b.find("/api/cards/")
    m = LIST_PUT.search(b)
    if g == -1:
        bad(f"t2: {name} must pre-read the card via the single-card GET /api/cards/{{card_id}} (RESEARCH §2 — it returns archived cards with their listId)")
    if not m:
        bad(f"t2: {name} must PUT the list-scoped route /api/boards/{{board_id}}/lists/{{<resolved>}}/cards/{{card_id}} — the archive branch rides the route update_card already uses (RESEARCH §1)")
    if g > m.start():
        bad(f"t2: {name} must resolve the list (the single-card GET) BEFORE the PUT — a stale or absent list 404s the handler's before-edit lookup (RESEARCH §1/§2)")

b = seg("update_card")
g = b.find("/api/cards/")
m = LIST_PUT.search(b)
if g == -1 or not m:
    bad("t2: update_card's archive path must pre-read the single-card GET and PUT the list-scoped route (the Q5 state check and the archive write share one read)")
elif g > m.start():
    bad("t2: update_card's archive pre-read must precede its PUT")
print("ok: t2")
PYEOF

cat >"$TMP/t3static.py" <<'PYEOF'
import ast, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

for name in ("archive_card", "unarchive_card", "update_card"):
    fn = funcs.get(name)
    if fn is None:
        bad(f"t3: {name} is not defined in {sys.argv[1]} — the AD-284 C01 archive capability has not landed (designed red)")
    b = ast.get_source_segment(src, fn)
    if '"archive"' not in b and "'archive'" not in b:
        bad(f"t3: {name} must build its body with the upstream key \"archive\" (RESEARCH §1b — a mis-keyed \"archived\" 404s)")
    # Ban `archived` only as a REQUEST-body key. The response contract mandates an
    # `archived` key ({"archived": <bool>, ...}), so a bare '{"archived":' ban would
    # false-positive on every surface's return dict; these shapes target body
    # construction only. The offline exec (t3) is the behavioral backstop for shapes
    # a string ban cannot see (e.g. `body = {"archived": ...}` passed via a variable).
    for mis in ('body["archived"]', "body['archived']",
                'json_body={"archived"', "json_body={'archived'",
                '= {"archived":', "= {'archived':"):
        if mis in b:
            bad(f"t3: {name} ships {mis!r} as a request-body key — the wire key is `archive`, never `archived` (AC4)")
print("ok: t3static")
PYEOF

cat >"$TMP/t5check.py" <<'PYEOF'
import ast, re, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

# The four RESEARCH §4 ledger facts + reversibility, pinned as PROPERTIES (token
# groups with phrasing alternation), never verbatim sentences — cf-168: a token pin
# couples suites that cannot see each other, a property pin does not.
def facts(doc):
    miss = []
    if not re.search(r"(?i)(no|not|never|without|will not|won't|does not|emits? no|writes? no|records? no|fires? no|leaves?)[^.]{0,80}activit|activit[^.]{0,80}(no|not|never|without|won't|will not|does not)", doc):
        miss.append("no-card-activity")
    if not re.search(r"(?i)(no|not|never|without|will not|won't|does not|emits? no|writes? no|sends? no|fires? no)[^.]{0,60}webhook|webhook[^.]{0,60}(no|not|never|without|won't|will not|does not)", doc):
        miss.append("no-webhook")
    if "archivedAt" not in doc or not re.search(r"(?i)cascad|subtask|sole.?parent", doc):
        miss.append("no-archivedAt-plus-cascade")
    if not re.search(r"(?i)reversib|unarchive|de-?archive|restore|inverse|sibling", doc):
        miss.append("reversibility")
    return miss

bad = []
for name in ("archive_card", "unarchive_card", "update_card"):
    fn = funcs.get(name)
    if fn is None:
        print(f"t5: {name} is not defined in {sys.argv[1]} — the AD-284 C01 archive capability has not landed (designed red)", file=sys.stderr)
        sys.exit(1)
    doc = ast.get_docstring(fn) or ""
    miss = facts(doc)
    if miss:
        bad.append(f"{name} docstring is missing {miss}")
if bad:
    print("t5: " + "; ".join(bad), file=sys.stderr); sys.exit(1)
print("ok: t5")
PYEOF

# --- the offline exec harness: AST-extract the three surfaces into a stubbed
# --- namespace and drive them through a route-ordered transport (the
# --- card-details.sh t5/t7 recipe family). Prints one SCENARIO line per case so
# --- t3 (body shape) and t4 (Q5) read their own arms and t7 can isolate drifts. ---
cat >"$TMP/archive-exec.py" <<'PYEOF'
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
        except Exception:  # fastmcp and the package itself are not installed here
            for alias in node.names:
                ns.setdefault(alias.asname or alias.name.split(".")[0], None)
        continue
    if isinstance(node, (ast.Try, ast.If, ast.With, ast.For, ast.While, ast.Expr,
                         ast.Match, ast.FunctionDef, ast.AsyncFunctionDef)):
        continue  # module side effects (startup validation); defs come next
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

for name in ("archive_card", "unarchive_card", "update_card"):
    if not callable(ns.get(name)):
        print(f"DESIGNED-RED: {name} is not defined in {path} — the AD-284 C01 archive capability has not landed", file=sys.stderr)
        sys.exit(1)

tools = {n: ns[n] for n in ("archive_card", "unarchive_card", "update_card")}
for fn_node in (n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name in tools):
    for n in ast.walk(fn_node):
        if isinstance(n, ast.Name) and isinstance(n.ctx, ast.Load) \
                and n.id not in ns and not hasattr(builtins, n.id):
            ns[n.id] = BlindStub(n.id)


class Transport:
    """Route-ordered stub: the single-card GET answers a scripted card, the PUT is
    recorded. Unknown routes answer benign and are recorded, so a wrong route shows
    up in the assertions instead of crashing the harness."""

    def __init__(self, card_id, list_id, archived):
        self.calls = []
        self.card = {"_id": card_id, "listId": list_id, "archived": archived, "title": "t"}

    def get(self, route, *a, **k):
        self.calls.append(("GET", route, None))
        if re.search(r"/api/cards/[^/]+$", route):
            return dict(self.card)
        return {}

    def put(self, route, json_body=None, *a, **k):
        self.calls.append(("PUT", route, json_body))
        return {"updated": True}

    def puts(self):
        return [c for c in self.calls if c[0] == "PUT"]


LIST_ROUTE = re.compile(r"^/api/boards/[^/]+/lists/[^/]+/cards/[^/]+$")
blind = []
n_fail = 0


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


def drive(tool, args, card_id="C1", list_id="L1", archived=False):
    t = Transport(card_id, list_id, archived)
    ns["_wekan"] = t
    out = tool(*args)
    return t, out


def s_body_archive():
    t, out = drive(tools["archive_card"], ("B1", "C1"), archived=False)
    puts = t.puts()
    assert len(puts) == 1, f"archive_card must issue exactly one PUT, saw {len(puts)}"
    route, body = puts[0][1], puts[0][2]
    assert LIST_ROUTE.match(route), f"PUT route {route!r} is not the list-scoped card route"
    assert "/lists/L1/" in route, f"the PUT's list segment must be the card's resolved list (L1), got {route!r}"
    assert body == {"archive": True}, f"body {body!r} must be exactly {{'archive': True}}"
    assert isinstance(body.get("archive"), bool), "the archive value must be a JSON boolean"
    assert "archived" not in body, "the body must never carry the 'archived' key"
    assert out.get("archived") is True and out.get("card_id") == "C1" and out.get("list_id") == "L1", \
        f"response {out!r} must be {{archived, card_id, list_id}}"


def s_body_unarchive():
    t, out = drive(tools["unarchive_card"], ("B1", "C1"), archived=True)
    puts = t.puts()
    assert len(puts) == 1, f"unarchive_card must issue exactly one PUT, saw {len(puts)}"
    route, body = puts[0][1], puts[0][2]
    assert "/lists/L1/" in route, f"the PUT's list segment must be the card's resolved list, got {route!r}"
    assert body == {"archive": False}, f"body {body!r} must be exactly {{'archive': False}}"
    assert out.get("archived") is False, f"response {out!r} must report archived False"


def s_body_update():
    # archive alone: the body is exactly the archive key.
    t2 = Transport("C1", "L1", False)
    ns["_wekan"] = t2
    tools["update_card"]("B1", "L1", "C1", archive=True)
    puts = t2.puts()
    assert len(puts) == 1, f"update_card(archive=True) must issue one PUT, saw {len(puts)}"
    body = puts[0][2]
    assert body == {"archive": True}, f"archive-only body {body!r} must be exactly {{'archive': True}}"
    assert "archived" not in body, "the body must never carry the 'archived' key"


def s_q5_archive_redundant():
    tr = Transport("C1", "L1", True)  # already archived
    ns["_wekan"] = tr
    try:
        tools["archive_card"]("B1", "C1")
    except WekanError:
        assert not tr.puts(), "a redundant archive must raise BEFORE any PUT (Q5)"
        return
    raise AssertionError("archive_card on an already-archived card did not raise (Q5 loud-error contract)")


def s_q5_unarchive_redundant():
    tr = Transport("C1", "L1", False)  # not archived
    ns["_wekan"] = tr
    try:
        tools["unarchive_card"]("B1", "C1")
    except WekanError:
        assert not tr.puts(), "a redundant unarchive must raise BEFORE any PUT (Q5)"
        return
    raise AssertionError("unarchive_card on a non-archived card did not raise (Q5 loud-error contract)")


def s_q5_update_redundant():
    tr = Transport("C1", "L1", True)  # already archived
    ns["_wekan"] = tr
    try:
        tools["update_card"]("B1", "L1", "C1", archive=True)
    except WekanError:
        assert not tr.puts(), "a redundant update_card archive must raise BEFORE any PUT (Q5)"
        return
    raise AssertionError("update_card(archive=True) on an already-archived card did not raise (Q5)")


def s_q5_mixed():
    tr = Transport("C1", "L1", False)
    ns["_wekan"] = tr
    try:
        tools["update_card"]("B1", "L1", "C1", title="x", archive=True)
    except WekanError:
        assert not tr.puts(), "mixed archive+fields must raise BEFORE any write (Q5: the mixed body would silently no-op the field branches)"
        return
    raise AssertionError("update_card(title=…, archive=True) did not raise — archive must be the ONLY writable field (D-2026-12-16b)")


def s_q5_archive_green():
    tr = Transport("C1", "L1", False)
    ns["_wekan"] = tr
    tools["archive_card"]("B1", "C1")
    assert tr.puts(), "archive_card on a non-archived card must write"


def s_q5_unarchive_green():
    tr = Transport("C1", "L1", True)
    ns["_wekan"] = tr
    tools["unarchive_card"]("B1", "C1")
    assert tr.puts(), "unarchive_card on an archived card must write"


def s_q5_update_green():
    tr = Transport("C1", "L1", False)
    ns["_wekan"] = tr
    tools["update_card"]("B1", "L1", "C1", archive=True)
    assert tr.puts(), "update_card(archive=True) on a non-archived card must write"


scenario("body-archive", s_body_archive)
scenario("body-unarchive", s_body_unarchive)
scenario("body-update", s_body_update)
scenario("q5-archive-redundant", s_q5_archive_redundant)
scenario("q5-unarchive-redundant", s_q5_unarchive_redundant)
scenario("q5-update-redundant", s_q5_update_redundant)
scenario("q5-mixed", s_q5_mixed)
scenario("q5-archive-green", s_q5_archive_green)
scenario("q5-unarchive-green", s_q5_unarchive_green)
scenario("q5-update-green", s_q5_update_green)

if blind:
    print(f"HARNESS: {len(blind)} unmodeled-name blind spot(s)", file=sys.stderr)
    sys.exit(2)
sys.exit(1 if n_fail else 0)
PYEOF

# --- t1: registry arms (AC2) --------------------------------------------------
if want t1; then
  python3 "$TMP/t1check.py" "$SERVER" >/dev/null \
    || fail "t1[AC2]: the registry-arm contract is not satisfied (reason above; designed red before C01 dev)"
  ok "t1[AC2]: archive_card + unarchive_card register under @_write_tool only; update_card's tail reads end_at, archive with the None default (Optional[bool]); the READ_ONLY gate is intact"
fi

# --- t2: route legs (AC3) -----------------------------------------------------
if want t2; then
  python3 "$TMP/t2check.py" "$SERVER" >/dev/null \
    || fail "t2[AC3]: the route-leg contract is not satisfied (reason above; designed red before C01 dev)"
  ok "t2[AC3]: the single-card GET precedes the list-scoped PUT on all three surfaces; no caller-supplied list id on any signature"
fi

# --- t3: body shape (AC4) — static key ban + offline exec ---------------------
if want t3; then
  python3 "$TMP/t3static.py" "$SERVER" >/dev/null \
    || fail "t3[AC4]: the body-key contract is not satisfied (reason above; designed red before C01 dev)"
  out="$(python3 "$TMP/archive-exec.py" "$SERVER" 2>&1)" \
    || { printf '%s\n' "$out" >&2; fail "t3[AC4]: the archive surfaces could not be driven offline (designed red before C01 dev, or a harness blind spot — reason above)"; }
  grep -q '^SCENARIO body-archive OK' <<<"$out" || { printf '%s\n' "$out" >&2; fail "t3[AC4]: the archive_card body-shape arm failed"; }
  grep -q '^SCENARIO body-unarchive OK' <<<"$out" || { printf '%s\n' "$out" >&2; fail "t3[AC4]: the unarchive_card body-shape arm failed"; }
  grep -q '^SCENARIO body-update OK' <<<"$out" || { printf '%s\n' "$out" >&2; fail "t3[AC4]: the update_card archive body-shape arm failed"; }
  ok "t3[AC4]: the outbound body is exactly \`archive\` with a bool on all three surfaces (offline exec); \`archived\` never rides a request body"
fi

# --- t4: Q5 loud-error arms (AC5) — offline exec ------------------------------
if want t4; then
  out="$(python3 "$TMP/archive-exec.py" "$SERVER" 2>&1)" \
    || { printf '%s\n' "$out" >&2; fail "t4[AC5]: the archive surfaces could not be driven offline (designed red before C01 dev, or a harness blind spot — reason above)"; }
  for s in q5-archive-redundant q5-unarchive-redundant q5-update-redundant q5-mixed q5-archive-green q5-unarchive-green q5-update-green; do
    grep -q "^SCENARIO $s OK" <<<"$out" || { printf '%s\n' "$out" >&2; fail "t4[AC5]: the $s arm failed — redundant archive / non-archived unarchive / mixed fields must raise WekanError before any PUT, and the correct-state paths must still write"; }
  done
  ok "t4[AC5]: redundant archive, non-archived unarchive and mixed archive+fields each raise before any PUT (offline); the green paths write"
fi

# --- t5: docstring ledger (AC6) -----------------------------------------------
if want t5; then
  python3 "$TMP/t5check.py" "$SERVER" >/dev/null \
    || fail "t5[AC6]: the docstring-ledger contract is not satisfied (reason above; designed red before C01 dev)"
  ok "t5[AC6]: all three surfaces carry the four RESEARCH §4 ledger facts + reversibility as properties"
fi

# --- t6: count/doc parity (AC1) ------------------------------------------------
if want t6; then
  python3 "$PARITY" claims "$SERVER" "$README" "$SKILL_MCP" "$CALLS" "$SKILL_API" \
    || fail "t6[AC1]: a tool-count claim in README/SKILL/call-shapes/wekan-api no longer matches the live registry ($REG_TOTAL = $REG_READS reads + $REG_WRITES writes) — the count follows server.py, it is not a literal to re-pin (reason above)"
  python3 "$PARITY" rows "$SERVER" "$README" "$CALLS" \
    || fail "t6[AC1]: README's Tools-exposed table and the call-shapes ledger must carry exactly one row per registered name — the two new verbs need a row each (reason above)"
  for doc in "$README" "$SKILL_MCP" "$CALLS"; do
    for verb in archive_card unarchive_card; do
      # Backtick-delimited: `archive_card` is a substring of `unarchive_card`, so a
      # bare grep would pass on a doc that names only the unarchive verb.
      grep -qF '`'"$verb"'`' "$doc" || fail "t6[AC1]: $doc does not name \`$verb\` — the new verbs must ride every write inventory (AC1/AC2)"
    done
  done
  ok "t6[AC1]: doc count claims + table rows equal the live registry ($REG_TOTAL = $REG_READS reads + $REG_WRITES writes) and both verbs ride README/SKILL/call-shapes"
fi

# --- t7: red controls — six fabricated drifts, one arm each (non-vacuity) ------
# The compliant fixture satisfies every arm; each drift degrades exactly one
# subject and must redden exactly that arm and no other (the cf-52 rule the
# folder keeps: a green arm that cannot redden is decoration).
if want t7; then
  cat >"$TMP/compliant.py" <<'PYEOF'
from typing import Optional

READ_ONLY = False
_write_tool = (lambda fn: fn) if READ_ONLY else (lambda fn: fn)


@_write_tool
def archive_card(board_id: str, card_id: str) -> dict:
    """Archive a card. REST archive emits no card activity, fires no webhook,
    stamps no archivedAt, and cascades to no sole-parent subtask —
    list_card_activities on the card will not show it. Reversible via
    unarchive_card (the sibling verb) or the same route with archive false."""
    card = _wekan.get(f"/api/cards/{card_id}") or {}
    if card.get("archived"):
        raise WekanError(f"card {card_id} is already archived; refusing a redundant archive")
    live_list_id = card.get("listId")
    _wekan.put(f"/api/boards/{board_id}/lists/{live_list_id}/cards/{card_id}",
               json_body={"archive": True})
    return {"archived": True, "card_id": card_id, "list_id": live_list_id}


@_write_tool
def unarchive_card(board_id: str, card_id: str) -> dict:
    """Unarchive (restore) a card. REST unarchive writes no card activity, sends
    no webhook, sets no archivedAt, and triggers no sole-parent subtask cascade.
    Reversible via archive_card (the sibling verb) or the same route with
    archive true."""
    card = _wekan.get(f"/api/cards/{card_id}") or {}
    if not card.get("archived"):
        raise WekanError(f"card {card_id} is not archived; refusing a redundant unarchive")
    live_list_id = card.get("listId")
    _wekan.put(f"/api/boards/{board_id}/lists/{live_list_id}/cards/{card_id}",
               json_body={"archive": False})
    return {"archived": False, "card_id": card_id, "list_id": live_list_id}


@_write_tool
def update_card(
    board_id: str,
    list_id: str,
    card_id: str,
    title: Optional[str] = None,
    description: Optional[str] = None,
    due_at: Optional[str] = None,
    start_at: Optional[str] = None,
    end_at: Optional[str] = None,
    archive: Optional[bool] = None,
) -> dict:
    """Update mutable fields. The archive field maps to the upstream `archive`
    body key (never `archived`) and must be the only field supplied. REST archive
    writes no card activity, emits no webhook, leaves archivedAt unset, and
    performs no sole-parent subtask cascade; it is reversible with archive=false."""
    if archive is not None:
        supplied = [n for n, v in (("title", title), ("description", description),
                                   ("due_at", due_at), ("start_at", start_at),
                                   ("end_at", end_at)) if v is not None]
        if supplied:
            raise WekanError(f"archive must be the only field supplied, got also {supplied}")
        card = _wekan.get(f"/api/cards/{card_id}") or {}
        if bool(archive) == bool(card.get("archived")):
            raise WekanError(f"card {card_id} is already in the requested archive state")
        live_list_id = card.get("listId")
        _wekan.put(f"/api/boards/{board_id}/lists/{live_list_id}/cards/{card_id}",
                   json_body={"archive": bool(archive)})
        return {"updated": True, "card_id": card_id, "fields": ["archive"]}
    body: dict = {}
    if title is not None: body["title"] = title
    if description is not None: body["description"] = description
    if due_at is not None: body["dueAt"] = due_at
    if start_at is not None: body["startAt"] = start_at
    if end_at is not None: body["endAt"] = end_at
    if not body:
        return {"updated": False, "reason": "no fields provided"}
    _wekan.put(f"/api/boards/{board_id}/lists/{list_id}/cards/{card_id}", json_body=body)
    return {"updated": True, "card_id": card_id, "fields": list(body.keys())}
PYEOF

  # One degradation per copy; every anchor is asserted UNIQUE so a silently
  # non-matching replace cannot build a copy identical to the fixture.
  python3 - "$TMP" <<'PY'
import sys
tmp = sys.argv[1]
text = open(f"{tmp}/compliant.py").read()

def sub(name, old, new):
    if text.count(old) != 1:
        sys.exit(f"fixture fault: {name} anchor found {text.count(old)} times (want 1)")
    open(f"{tmp}/drift-{name}.py", "w").write(text.replace(old, new))

sub("no-decorator", "@_write_tool\ndef archive_card", "def archive_card")
sub("archived-key", 'json_body={"archive": True})', 'json_body={"archived": True})')
sub("list-param", "def archive_card(board_id: str, card_id: str)",
    "def archive_card(board_id: str, card_id: str, list_id: str = None)")
sub("ledger-token", "fires no webhook", "does nothing special")
sub("no-state-check",
    '    if card.get("archived"):\n        raise WekanError(f"card {card_id} is already archived; refusing a redundant archive")\n',
    "")
PY

  # The arms a drift is allowed to redden, and the ones that must stay green.
  red_arms() {  # echoes the sorted set of reddened arms for a server file
    local f="$1" red=""
    python3 "$TMP/t1check.py" "$f" >/dev/null 2>&1 || red="$red t1"
    python3 "$TMP/t2check.py" "$f" >/dev/null 2>&1 || red="$red t2"
    if ! python3 "$TMP/t3static.py" "$f" >/dev/null 2>&1; then red="$red t3"; fi
    python3 "$TMP/t5check.py" "$f" >/dev/null 2>&1 || red="$red t5"
    local out
    out="$(python3 "$TMP/archive-exec.py" "$f" 2>&1)" || true
    if grep -q '^SCENARIO body-.* FAIL' <<<"$out"; then red="$red t3"; fi
    if grep -q '^SCENARIO q5-.* FAIL' <<<"$out"; then red="$red t4"; fi
    echo "$red" | tr ' ' '\n' | sed '/^$/d' | sort -u | tr '\n' ' ' | sed 's/ $//'
  }

  green="$(red_arms "$TMP/compliant.py")"
  [ -z "$green" ] || fail "t7: NEGATIVE CONTROL FAILED — the compliant fixture reddens arm(s) [$green]; the checkers are unsatisfiable as written"

  declare -A EXPECT=(
    [no-decorator]="t1"
    [archived-key]="t3"
    [list-param]="t2"
    [ledger-token]="t5"
    [no-state-check]="t4"
  )
  for drift in no-decorator archived-key list-param ledger-token no-state-check; do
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

  ok "t7: the compliant fixture satisfies every arm and each of the six drifts (missing decorator, archived key, caller list param, missing ledger token, missing state check, stale count) reddens exactly one arm"
fi

printf 'PASS: wekan-mcp archive-card checks (%d ok)\n' "$checks"