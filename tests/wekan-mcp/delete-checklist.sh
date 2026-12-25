#!/usr/bin/env bash
# wekan-mcp delete_checklist contract (AD-193, 2026/2026-12-ad-193-feat-wekan-mcp-delete-checklist-tool,
# C01): the fourth bounded destructive write verb delete_checklist on the
# card-scoped REST route DELETE /api/boards/:b/cards/:c/checklists/:cl, the
# route-trust refusal posture RESEARCH.md verified at the deployed WeKan
# revision (v12.99, commit 1f12b20291dc), the _embedded_error transport belt,
# the docstring ledger, and the doc/count parity that moves 43 -> 44 in the
# same commit.
#
# Contract source: chunks/C01.md "## Tests" + "Acceptance criteria". AC trace:
#   t1[AC1] registry arms — verb under @_write_tool ONLY (the readonly tier
#          hides writes by construction), the READ_ONLY-conditional gate line
#          intact, and the sanctioned AD-193 count arithmetic 20/24/44 (D1:
#          the card's 41/42 predates AD-284; the pin moves with the ticket,
#          the tools.sh t2 precedent).
#   t2[AC2] route + return shape — exactly one _wekan.delete on the
#          card-scoped route (the no-/items/ whole-checklist form), returning
#          {"deleted": True, "checklist_id": <cl>} (house shape, D7 — never
#          the raw {"_id": …} echo); proven by offline exec with a stub client.
#   t3[AC2] belt — a 200 answer carrying a single-key {"error": …} body
#          raises via _embedded_error (the v9.88 low-bound guard, RESEARCH
#          I2); a WekanError (the route's real 404 arm) propagates unsilenced.
#   t4[AC2+D2] no membership pre-read — the body carries no _wekan.get: the
#          server's compound {_id, cardId} selector IS the scoping (RESEARCH
#          F2), and a pre-read belt is the rejected alternative this suite
#          documents by reddening a mutant that inserts one (RESEARCH I6).
#   t5[AC3] docstring ledger — DESTRUCTIVE/no-undo, bounded one-object
#          discipline, the 404 refusal phrase, the v12.99 revision pin, and
#          the cascade-as-server-property statement, pinned as PROPERTIES
#          (cf-168 lesson: a token pin couples suites that cannot see each
#          other; a property pin does not).
#   t6[AC4] doc/count parity — registry-parity claims/rows green for the
#          moved docs and a backtick-delimited `delete_checklist` name on
#          every write inventory (README/SKILL/call-shapes/wekan-api).
#   t7      red controls — six fabricated code drifts each reddening exactly
#          one arm, plus two doc-drift controls, proven against a compliant
#          synthetic fixture (the folder's non-vacuity rule).
#
# Statics + offline-exec only (suite README posture): no server start, no
# network, no pytest. The live tools/list readback is the OWNER's post-deploy
# probe (the deployed-build lag law); the pipeline's proof is this battery +
# CI build.
#
# Red posture at authoring (the designed half-change, cf-68 precedent): the
# implementation has not landed, so t1-t6 are DESIGNED RED at this tip — each
# red names the missing delete_checklist verb, never a harness fault. t7
# proves the arms are satisfiable AND responsive against a compliant synthetic
# fixture plus six degraded copies, so a red here names missing
# implementation, not a broken harness. Review may re-point every static +
# exec arm at a scratch tree with WEKAN_SERVER=<path>.
#
# Usage:
#   bash tests/wekan-mcp/delete-checklist.sh            # t1..t7
#   bash tests/wekan-mcp/delete-checklist.sh t3 t4      # subset
#   WEKAN_SERVER=<path> bash tests/wekan-mcp/delete-checklist.sh t1   # non-vacuity probe
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

SERVER="${WEKAN_SERVER:-containers/wekan-mcp/wekan_mcp/server.py}"
README="containers/wekan-mcp/README.md"
SKILL_MCP="skills/wekan/wekan-mcp/SKILL.md"
CALLS="skills/wekan/wekan-mcp/references/call-shapes.md"
SKILL_API="skills/wekan/wekan-api/SKILL.md"
PARITY="tests/wekan-mcp/registry-parity.py"
TMP="$(mktemp -d /tmp/opencode/wekan-delete-checklist-test.XXXXXX)"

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
# never a contract red). Counts are READ, never re-typed here (tests README count law) —
# except t1's sanctioned 20/24/44 pin, which IS this ticket's arithmetic (D1).
read -r REG_READS REG_WRITES REG_TOTAL < <(python3 "$PARITY" counts "$SERVER") \
  || fail "harness: $PARITY could not read the registry out of $SERVER"

# --- shared checkers (written once; t1-t6 run them on $SERVER, t7 re-runs them on
# --- the compliant fixture and the drift copies — the cf-52 non-vacuity shape) ---

cat >"$TMP/t1check.py" <<'PYEOF'
import ast, re, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

fn = funcs.get("delete_checklist")
if fn is None:
    bad(f"t1: delete_checklist is not defined in {sys.argv[1]} — the AD-193 C01 verb has not landed (designed red)")
kinds = set()
for d in fn.decorator_list:
    if isinstance(d, ast.Name) and d.id == "_write_tool":
        kinds.add("write")
    if isinstance(d, ast.Attribute) and d.attr == "tool" and isinstance(d.value, ast.Name) and d.value.id == "mcp":
        kinds.add("read")
if kinds != {"write"}:
    bad(f"t1: delete_checklist must register through @_write_tool ONLY (the readonly tier hides writes by construction, card requirement #4), decorator kinds seen: {sorted(kinds) or 'none'}")

# The readonly gate is the existing @_write_tool mechanism alone (D8): the
# module still defines _write_tool behind the READ_ONLY test, so the verb can
# never leak onto the readonly tier.
if not re.search(r"_write_tool\s*=.*READ_ONLY", src):
    bad("t1: the READ_ONLY-conditional _write_tool definition is gone — the readonly gating shape changed (D8: gating is the existing decorator alone)")
print("ok: t1")
PYEOF

cat >"$TMP/t2check.py" <<'PYEOF'
import ast, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

fn = funcs.get("delete_checklist")
if fn is None:
    bad(f"t2: delete_checklist is not defined in {sys.argv[1]} — the AD-193 C01 verb has not landed (designed red)")
b = ast.get_source_segment(src, fn)

ROUTE = "/api/boards/{board_id}/cards/{card_id}/checklists/{checklist_id}"
if ROUTE not in b:
    bad(f"t2: delete_checklist must DELETE the card-scoped route {ROUTE} — the URL's card scope is enforced server-side (RESEARCH F2), a board-/list-wide form is out of scope (card Non-goals)")
if "/items/" in b:
    bad("t2: delete_checklist must hit the whole-checklist route, never the /items/… suffix — that is delete_checklist_item's route (AC2)")
if b.count(".delete(") != 1:
    bad(f"t2: delete_checklist must issue exactly one _wekan.delete call, saw {b.count('.delete(')} (AC2: one object per call)")
if '"deleted"' not in b or '"checklist_id"' not in b:
    bad("t2: delete_checklist must return the house {deleted, checklist_id} shape (D7 — never the raw {_id: …} echo)")
print("ok: t2")
PYEOF

cat >"$TMP/t3static.py" <<'PYEOF'
import ast, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

fn = funcs.get("delete_checklist")
if fn is None:
    bad(f"t3: delete_checklist is not defined in {sys.argv[1]} — the AD-193 C01 verb has not landed (designed red)")
b = ast.get_source_segment(src, fn)
if "_embedded_error(" not in b:
    bad("t3: delete_checklist must run the _embedded_error(resp, …) belt on its DELETE answer (card requirement #3 at code level — the newer-tool convention, RESEARCH I2)")
print("ok: t3static")
PYEOF

cat >"$TMP/t4check.py" <<'PYEOF'
import ast, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

def bad(msg):
    print(msg, file=sys.stderr); sys.exit(1)

fn = funcs.get("delete_checklist")
if fn is None:
    bad(f"t4: delete_checklist is not defined in {sys.argv[1]} — the AD-193 C01 verb has not landed (designed red)")
b = ast.get_source_segment(src, fn)
if "_wekan.get" in b:
    bad("t4: delete_checklist must NOT membership-pre-read — the route-trust posture (D2/RESEARCH F2): the server's compound {_id, cardId} selector IS the scoping; a client pre-read duplicates it, costs a round-trip, and is the rejected alternative")
print("ok: t4")
PYEOF

cat >"$TMP/t5check.py" <<'PYEOF'
import ast, re, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

fn = funcs.get("delete_checklist")
if fn is None:
    print(f"t5: delete_checklist is not defined in {sys.argv[1]} — the AD-193 C01 verb has not landed (designed red)", file=sys.stderr)
    sys.exit(1)
doc = ast.get_docstring(fn) or ""

# The AC3 ledger facts, pinned as PROPERTIES (token groups with phrasing
# alternation), never verbatim sentences — cf-168: a token pin couples suites
# that cannot see each other, a property pin does not.
miss = []
if not re.search(r"(?i)destructive", doc):
    miss.append("destructive-marker")
if not re.search(r"(?i)no undo|not undoable|cannot be undone|irreversible", doc):
    miss.append("no-undo")
if not re.search(r"(?i)\b(one|single)\b[^.]{0,80}checklist", doc):
    miss.append("bounded-one-object")
if not re.search(r"(?i)no bulk|four (deletions|calls)|no globs|per (call|deletion)|never bulk", doc):
    miss.append("bounded-no-bulk")
if "does not belong" not in doc:
    miss.append("refusal-404-phrase")
if "1f12b20291dc" not in doc and "v12.99" not in doc:
    miss.append("revision-pin")
if not (re.search(r"(?i)cascad", doc) and re.search(r"(?i)server", doc)):
    miss.append("cascade-server-property")
if miss:
    print(f"t5: delete_checklist docstring is missing {miss}", file=sys.stderr)
    sys.exit(1)
print("ok: t5")
PYEOF

# --- the offline exec harness: AST-extract the verb into a stubbed namespace
# --- and drive it through a route-ordered transport (the archive-card.sh
# --- recipe family). Prints one SCENARIO line per case so t2 (route/return),
# --- t3 (belt) and t4 (no-get) read their own arms and t7 can isolate drifts. ---
cat >"$TMP/delete-exec.py" <<'PYEOF'
import ast, builtins, sys, typing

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

if not callable(ns.get("delete_checklist")):
    print(f"DESIGNED-RED: delete_checklist is not defined in {path} — the AD-193 C01 verb has not landed", file=sys.stderr)
    sys.exit(1)

tool = ns["delete_checklist"]
for n in ast.walk(next(n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == "delete_checklist")):
    if isinstance(n, ast.Name) and isinstance(n.ctx, ast.Load) \
            and n.id not in ns and not hasattr(builtins, n.id):
        ns[n.id] = BlindStub(n.id)


class Transport:
    """Route-ordered stub: the DELETE answers a scripted response or raises a
    scripted exception, every call is recorded. Unknown verbs answer benign
    and are recorded, so a stray GET/PUT shows up in the assertions instead
    of crashing the harness."""

    def __init__(self, delete_response=None, delete_exc=None):
        self.calls = []
        self.delete_response = {"_id": "CL1"} if delete_response is None else delete_response
        self.delete_exc = delete_exc

    def get(self, route, *a, **k):
        self.calls.append(("GET", route))
        return {}

    def post(self, route, *a, **k):
        self.calls.append(("POST", route))
        return {}

    def put(self, route, *a, **k):
        self.calls.append(("PUT", route))
        return {}

    def delete(self, route, *a, **k):
        self.calls.append(("DELETE", route))
        if self.delete_exc is not None:
            raise self.delete_exc
        return self.delete_response


def drive(args, **kw):
    t = Transport(**kw)
    ns["_wekan"] = t
    out = tool(*args)
    return t, out


n_fail = 0
blind = []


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


def expect_wekan(fn):
    try:
        fn()
    except WekanError:
        return
    raise AssertionError("expected a WekanError, got a silent success return")


def s_route_echo():
    t, out = drive(("B1", "C1", "CL1"))
    dels = [c for c in t.calls if c[0] == "DELETE"]
    assert len(dels) == 1, f"delete_checklist must issue exactly one DELETE, saw {len(dels)}"
    route = dels[0][1]
    assert route == "/api/boards/B1/cards/C1/checklists/CL1", \
        f"DELETE route {route!r} is not the card-scoped whole-checklist form"
    assert out == {"deleted": True, "checklist_id": "CL1"}, \
        f"response {out!r} must be exactly {{'deleted': True, 'checklist_id': 'CL1'}} (D7 house shape)"


def s_belt_embedded_200():
    expect_wekan(lambda: drive(("B1", "C1", "CL1"), delete_response={"error": "boom"}))


def s_belt_404_propagates():
    expect_wekan(lambda: drive(
        ("B1", "C1", "CL1"),
        delete_exc=WekanError("Checklist not found or does not belong to the specified card")))


def s_no_get():
    t, _ = drive(("B1", "C1", "CL1"))
    strays = [c for c in t.calls if c[0] != "DELETE"]
    assert not strays, f"delete_checklist must not issue any non-DELETE call (route-trust posture, D2), saw {strays}"


scenario("route-echo", s_route_echo)
scenario("belt-embedded-200", s_belt_embedded_200)
scenario("belt-404-propagates", s_belt_404_propagates)
scenario("no-get", s_no_get)

if blind:
    print(f"HARNESS: {len(blind)} unmodeled-name blind spot(s)", file=sys.stderr)
    sys.exit(2)
sys.exit(1 if n_fail else 0)
PYEOF

# --- t1: registry arms (AC1) --------------------------------------------------
if want t1; then
  python3 "$TMP/t1check.py" "$SERVER" >/dev/null \
    || fail "t1[AC1]: the registry-arm contract is not satisfied (reason above; designed red before C01 dev)"
  # The sanctioned count pin: AD-193's own arithmetic (D1 — the card's 41/42
  # predates AD-284; the measured base is 20/23/43, the ship target is
  # 20/24/44). This is the tools.sh t2 precedent: the ticket that moves the
  # registry pins the arithmetic it sanctioned.
  # AD-376 absorb wave: the stale AD-193-era 20/24/44 pin re-pins to the
  # AD-296 C14 attachment trio (22/25/47) + the AD-376 C01 custom-field trio
  # (22/28/50) in one dated step — the same absorb pattern the folder's
  # README records for the AD-284 drift.
  [ "$REG_READS $REG_WRITES $REG_TOTAL" = "23 28 51" ] \
    || fail "t1[AC1]: the registry counts $REG_READS $REG_WRITES $REG_TOTAL, want 23 28 51 (the AD-296 C14 + AD-376 C01 + AD-384 C01 absorbed arithmetic)"
  ok "t1[AC1]: delete_checklist registers under @_write_tool only; the READ_ONLY gate line is intact; the registry counts read 23 28 51"
fi

# --- t2: route + return shape (AC2) — static route arm + offline exec ---------
if want t2; then
  python3 "$TMP/t2check.py" "$SERVER" >/dev/null \
    || fail "t2[AC2]: the route/return contract is not satisfied (reason above; designed red before C01 dev)"
  out="$(python3 "$TMP/delete-exec.py" "$SERVER" 2>&1)" \
    || { printf '%s\n' "$out" >&2; fail "t2[AC2]: the verb could not be driven offline (designed red before C01 dev, or a harness blind spot — reason above)"; }
  grep -q '^SCENARIO route-echo OK' <<<"$out" || { printf '%s\n' "$out" >&2; fail "t2[AC2]: the route-echo arm failed — exactly one card-scoped DELETE (no /items/ form) returning {deleted, checklist_id}"; }
  ok "t2[AC2]: exactly one DELETE on /api/boards/<b>/cards/<c>/checklists/<cl> (the whole-checklist form), returning {deleted: True, checklist_id} (offline exec)"
fi

# --- t3: the belt (AC2 requirement #3) — static + offline exec ----------------
if want t3; then
  python3 "$TMP/t3static.py" "$SERVER" >/dev/null \
    || fail "t3[AC2]: the belt contract is not satisfied (reason above; designed red before C01 dev)"
  out="$(python3 "$TMP/delete-exec.py" "$SERVER" 2>&1)" \
    || { printf '%s\n' "$out" >&2; fail "t3[AC2]: the verb could not be driven offline (designed red before C01 dev, or a harness blind spot — reason above)"; }
  for s in belt-embedded-200 belt-404-propagates; do
    grep -q "^SCENARIO $s OK" <<<"$out" || { printf '%s\n' "$out" >&2; fail "t3[AC2]: the $s arm failed — a single-key 200 error body must raise and a route WekanError must propagate unsilenced"; }
  done
  ok "t3[AC2]: a 200-with-error body raises via the belt and the route's 404 WekanError propagates (offline exec)"
fi

# --- t4: no membership pre-read (AC2 + D2) — static + offline exec ------------
if want t4; then
  python3 "$TMP/t4check.py" "$SERVER" >/dev/null \
    || fail "t4[AC2+D2]: the no-pre-read contract is not satisfied (reason above; designed red before C01 dev)"
  out="$(python3 "$TMP/delete-exec.py" "$SERVER" 2>&1)" \
    || { printf '%s\n' "$out" >&2; fail "t4[AC2+D2]: the verb could not be driven offline (designed red before C01 dev, or a harness blind spot — reason above)"; }
  grep -q '^SCENARIO no-get OK' <<<"$out" || { printf '%s\n' "$out" >&2; fail "t4[AC2+D2]: the no-get arm failed — the body must carry no membership pre-read (route-trust, D2)"; }
  ok "t4[AC2+D2]: no _wekan.get anywhere in the body and no non-DELETE call on the wire — the route-trust decision is the shipped shape"
fi

# --- t5: docstring ledger (AC3) -----------------------------------------------
if want t5; then
  python3 "$TMP/t5check.py" "$SERVER" >/dev/null \
    || fail "t5[AC3]: the docstring-ledger contract is not satisfied (reason above; designed red before C01 dev)"
  ok "t5[AC3]: the docstring carries DESTRUCTIVE/no-undo, bounded discipline, the 'does not belong' refusal phrase, the v12.99 revision pin and the cascade-as-server-property statement, as properties"
fi

# --- t6: doc/count parity (AC4) ------------------------------------------------
if want t6; then
  python3 "$PARITY" claims "$SERVER" "$README" "$SKILL_MCP" "$CALLS" "$SKILL_API" \
    || fail "t6[AC4]: a tool-count claim in README/SKILL/call-shapes/wekan-api no longer matches the live registry ($REG_TOTAL = $REG_READS reads + $REG_WRITES writes) — the count follows server.py, it is not a literal to re-pin (reason above)"
  python3 "$PARITY" rows "$SERVER" "$README" "$CALLS" \
    || fail "t6[AC4]: README's Tools-exposed table and the call-shapes ledger must carry exactly one row per registered name — the new verb needs a row each (reason above)"
  for doc in "$README" "$SKILL_MCP" "$CALLS" "$SKILL_API"; do
    # Backtick-delimited: `delete_checklist` is a prefix of `delete_checklist_item`,
    # so a bare grep would pass on a doc that names only the item verb.
    grep -qF '`'"delete_checklist"'`' "$doc" \
      || fail "t6[AC4]: $doc does not name \`delete_checklist\` — the new verb must ride every write inventory (designed red before C01 dev)"
  done
  ok "t6[AC4]: doc count claims + table rows equal the live registry ($REG_TOTAL = $REG_READS reads + $REG_WRITES writes) and the verb rides README/SKILL/call-shapes/wekan-api"
fi

# --- t7: red controls — six fabricated code drifts, one arm each, plus two doc
# --- controls (non-vacuity). The compliant fixture satisfies every arm; each
# --- drift degrades exactly one subject and must redden exactly that arm and
# --- no other (the cf-52 rule the folder keeps: a green arm that cannot redden
# --- is decoration). ----------------------------------------------------------------
if want t7; then
  cat >"$TMP/compliant.py" <<'PYEOF'
from typing import Optional

READ_ONLY = False
_write_tool = (lambda fn: fn) if READ_ONLY else (lambda fn: fn)


@_write_tool
def delete_checklist(board_id: str, card_id: str, checklist_id: str) -> dict:
    """DESTRUCTIVE: permanently remove one whole checklist from a card —
    every item and every tick on it goes with it; the cascade is a property
    of the WeKan server (best-effort, DB-side, invisible to the caller).
    There is no undo. Bounded discipline: one named checklist on one named
    card of one board per call — no globs, no title matching, no bulk form;
    four deletions are four calls, like remove_rule and delete_checklist_item.
    WeKan answers 404 ("Checklist not found or does not belong to the
    specified card") when the checklist is not on that card. Scoping
    verified against WeKan v12.99 (commit 1f12b20291dc,
    server/models/checklists.js L394-404)."""
    resp = _wekan.delete(
        f"/api/boards/{board_id}/cards/{card_id}/checklists/{checklist_id}"
    )
    _embedded_error(resp, "delete_checklist")
    return {"deleted": True, "checklist_id": checklist_id}


def _embedded_error(resp, what: str) -> None:
    if isinstance(resp, dict) and "error" in resp:
        raise WekanError(f"{what}: WeKan answered 200 with an error body: {resp['error']}")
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

sub("read-decorator", "@_write_tool\ndef delete_checklist", "@mcp.tool\ndef delete_checklist")
sub("route-scope", 'f"/api/boards/{board_id}/cards/{card_id}/checklists/{checklist_id}"',
    'f"/api/boards/{board_id}/checklists/{checklist_id}"')
sub("no-belt", '    _embedded_error(resp, "delete_checklist")\n', "")
sub("pre-read", "    resp = _wekan.delete(",
    '    _wekan.get(f"/api/boards/{board_id}/cards/{card_id}/checklists")\n    resp = _wekan.delete(')
sub("no-destructive", "DESTRUCTIVE: permanently remove", "Permanently remove")
sub("no-rev-pin", "v12.99 (commit 1f12b20291dc,\n    server/models/checklists.js L394-404)", "a past revision")
PY

  # The arms a drift is allowed to redden, and the ones that must stay green.
  red_arms() {  # echoes the sorted set of reddened arms for a server file
    local f="$1" red=""
    python3 "$TMP/t1check.py" "$f" >/dev/null 2>&1 || red="$red t1"
    python3 "$TMP/t2check.py" "$f" >/dev/null 2>&1 || red="$red t2"
    python3 "$TMP/t3static.py" "$f" >/dev/null 2>&1 || red="$red t3"
    python3 "$TMP/t4check.py" "$f" >/dev/null 2>&1 || red="$red t4"
    python3 "$TMP/t5check.py" "$f" >/dev/null 2>&1 || red="$red t5"
    local out
    out="$(python3 "$TMP/delete-exec.py" "$f" 2>&1)" || true
    if grep -q '^SCENARIO route-echo FAIL' <<<"$out"; then red="$red t2"; fi
    if grep -q '^SCENARIO belt-.* FAIL' <<<"$out"; then red="$red t3"; fi
    if grep -q '^SCENARIO no-get FAIL' <<<"$out"; then red="$red t4"; fi
    echo "$red" | tr ' ' '\n' | sed '/^$/d' | sort -u | tr '\n' ' ' | sed 's/ $//'
  }

  green="$(red_arms "$TMP/compliant.py")"
  [ -z "$green" ] || fail "t7: NEGATIVE CONTROL FAILED — the compliant fixture reddens arm(s) [$green]; the checkers are unsatisfiable as written"

  declare -A EXPECT=(
    [read-decorator]="t1"
    [route-scope]="t2"
    [no-belt]="t3"
    [pre-read]="t4"
    [no-destructive]="t5"
    [no-rev-pin]="t5"
  )
  for drift in read-decorator route-scope no-belt pre-read no-destructive no-rev-pin; do
    got="$(red_arms "$TMP/drift-$drift.py")"
    [ "$got" = "${EXPECT[$drift]}" ] \
      || fail "t7: the $drift drift reddened [$got], want exactly [${EXPECT[$drift]}] — a drift that reddens more than its arm (or none) means an arm is over- or under-pinned"
  done

  # The doc-drift controls: the parity arms must reject a stale count claim
  # and a row-less doc at ANY tree state, so the t6 arms are proven responsive
  # without needing the post-ship docs to exist yet. Post-ship, the real
  # drift they stand for is a doc keeping the old count or losing the
  # delete_checklist row.
  stale=$((REG_TOTAL - 1))
  printf 'The server exposes %s typed tools.\n' "$stale" >"$TMP/stale-count.md"
  if python3 "$PARITY" claims "$SERVER" "$TMP/stale-count.md" >/dev/null 2>&1; then
    fail "t7: NEGATIVE CONTROL FAILED — a doc claiming $stale tools still passes the claims arm against a $REG_TOTAL registry: the claims arm is decoration"
  fi
  printf '# Tools exposed\n\nNothing documented here.\n' >"$TMP/no-rows.md"
  if python3 "$PARITY" rows "$SERVER" "$TMP/no-rows.md" >/dev/null 2>&1; then
    fail "t7: NEGATIVE CONTROL FAILED — a row-less doc still passes the rows arm against a $REG_TOTAL-name registry: the rows arm is decoration"
  fi

  ok "t7: the compliant fixture satisfies every arm and each of the six code drifts (read decorator, board-wide route, missing belt, inserted pre-read, stripped DESTRUCTIVE marker, stripped revision pin) reddens exactly one arm, and the claims/rows arms reject a stale count and a row-less doc"
fi

printf 'PASS: wekan-mcp delete-checklist checks (%d ok)\n' "$checks"