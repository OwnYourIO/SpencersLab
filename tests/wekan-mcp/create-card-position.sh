#!/usr/bin/env bash
# create_card `position` contract (2026/2026-12-cf-168-feat-cards-top-of-lists,
# C01 + C02): the head-insert argument and its OQ-1 ruling-A default, the two
# pure helpers that carry the server's own sort arithmetic, the shape of the
# legs (a post-create `sort` write with no moveCard side effect), the four
# response keys, and the doc surfaces that describe all of it.
#
# Contract source: chunks/C01.md, chunks/C02.md and chunks/C03.md "## Tests".
# AC trace: t1[C01 AC3] t2[AC2] t3[AC4] t4[AC7] t5[AC8] t6[AC5+AC6] t7[AC9]
# t8[AC10] t9[AC11] t10[AC12] · t11[C02 AC1+AC2] t12[AC3] t13[AC4] t14[AC5]
# t15[AC6] t16[AC7] t17[AC8] t18[AC9] · t19[C03 AC7, Tests t6] t20[C03 AC5+AC8,
# Tests t4+t7].
#
# C03's board legs have no arm here on purpose. Its Tests t1-t5 are `dev-boards`
# reads against the deployed build (list order, per-card `sort`, before/after
# structure reads) and this folder reaches none of them: no server, no network,
# and `mcp`/`httpx` are not importable in an agent session, so a mock leg is not
# available either (README). What IS checkable offline is the probe's written
# evidence — its post-deploy checklist (Tests t6) and its hygiene/trace record
# (Tests t4 + t7) — so t19 and t20 pin those and stay red until C03 writes
# `live-probe.md`. The live reads themselves stay the dev run's and review's.
#
# Statics-only, the posture tests/wekan-mcp/README.md declares for this folder.
#
# Red posture — written before the implementation, so most arms name
# not-yet-shipped behavior: t1-t8 red until C01's server.py lands; t9 red on the
# README row and t11-t14 + t17 red until C02's docs land; t19 and t20 red until
# C03 writes live-probe.md. t10 and t18 ride a third cause: they re-run the
# sibling suites, and this change re-pins the two create_card signature-tail
# pins (tools.sh t9, dependencies.sh t5) to the post-C01 tail
# `default_checked, parent_id, position`, so tools.sh, skill-surface.sh,
# create-list.sh, board-provisioning.sh, rest-overview-v102.sh, board-context.sh
# and dependencies.sh are all red on that one assertion until C01 lands — which
# is exactly what C01 AC12 and C02 AC9 demand of them afterwards. The control
# legs run FIRST inside t1, t4, t5 and t11 — copies of the live source that must
# read green (the compliant shape) and red (each drifted shape) — so a red from
# a live arm means missing implementation, never a suite that asserts nothing.
#
# board-context.sh (t18) carries a second, pre-existing red at this tree state,
# outside this ticket: tests/agent-board-coord/gate.sh t14 enumerates plan-folder
# admits one per ticket and none exists for 2026/2026-12-cf-168-* yet, so the
# scope guard reads this ticket's own bookkeeping as a scope escape. That admit
# row (the cf-85/cf-106/cf-140/cf-161 precedent) is the coordinator's to land;
# the note here keeps the cascade attributable instead of looking like a C02
# defect.
#
# Usage:
#   bash tests/wekan-mcp/create-card-position.sh              # t1..t20
#   bash tests/wekan-mcp/create-card-position.sh t4 t5        # subset
#   WEKAN_SERVER=<path> bash tests/wekan-mcp/create-card-position.sh t1
#       # re-derive the code arms against a scratch copy of server.py
#   CF168_LIVE_PROBE=<path> bash tests/wekan-mcp/create-card-position.sh t19
#       # re-derive the C03 evidence arms against a scratch live-probe.md

set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

SERVER="${WEKAN_SERVER:-containers/wekan-mcp/wekan_mcp/server.py}"
README="containers/wekan-mcp/README.md"
SKILL_MCP="skills/wekan/wekan-mcp/SKILL.md"
CALLS="skills/wekan/wekan-mcp/references/call-shapes.md"
SKILL_API="skills/wekan/wekan-api/SKILL.md"
OPS="skills/wekan/wekan-api/references/wekan-mcp-ops.md"
OVERVIEW="skills/wekan/wekan-api/references/rest-api-overview.md"
# AD-478 C05 homing: the pickup walk lives in boards-pickup, the
# Follow-up Destination bullet in boards-kickoff (the parent is generic).
BOARDS_PICKUP_SRC=".rulesync/skills/boards-pickup/SKILL.md"
BOARDS_PICKUP_GEN=".opencode/skills/boards-pickup/SKILL.md"
BOARDS_KICKOFF_SRC=".rulesync/skills/boards-kickoff/SKILL.md"
BOARDS_KICKOFF_GEN=".opencode/skills/boards-kickoff/SKILL.md"

PARITY="tests/wekan-mcp/registry-parity.py"
TOOLS_SUITE="tests/wekan-mcp/tools.sh"
SURFACE_SUITE="tests/wekan-mcp/skill-surface.sh"
CREATE_LIST_SUITE="tests/wekan-mcp/create-list.sh"
PROVISIONING_SUITE="tests/wekan-mcp/board-provisioning.sh"
CONTEXT_SUITE="tests/wekan-mcp/board-context.sh"
REST_SUITE="tests/wekan-mcp/rest-overview-v102.sh"
DEPS_SUITE="tests/wekan-mcp/dependencies.sh"

# C03's written evidence, read-only here: t19/t20 pin its shape, the live board
# reads that fill it in stay the dev run's and review's.
TICKET=".agents/plans/2026/2026-12-cf-168-feat-cards-top-of-lists"
LIVE_PROBE="${CF168_LIVE_PROBE:-$TICKET/live-probe.md}"

# The OQ-1 ruling (plan-approval round, 2026-12-03): option A — every list
# head-inserts by default. Nothing but a fresh owner ruling moves this literal,
# so it is pinned once here and named in the arm's message.
OQ1_DEFAULT="top"
# The registry this ticket must not move: `position` is an argument, not a tool
# (plan DECISIONS 2026-12-03 — an added tool would re-pin five suites).
# AD-193 re-pin (coord ruling 2026-12-17, absorb): 21/41 -> 24/44 — AD-284
# moved writes 21 -> 23 without re-pinning this arm (the pre-existing red;
# the suite aborted at t2 so nobody saw it) and AD-193's +1 (delete_checklist)
# brings the writes to 24. Same dated two-cause attribution style as
# preload-folds.sh a0 (AD-193 DECISIONS D4). AD-296 C14 then adds the
# attachment trio (+2 reads, +1 write) -> 22/25/47.
REG_EXPECT="23 28 51"  # AD-384 C01 absorb: search_cards joins the read side (AD-376 C01 had it at 22 28 50)
# The evidence stamp C02 owes this change: house spelling plus this change's
# month. A live stamp would claim the deployed build already accepts the argument.
STAMP_DATE="2026-12"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in $(seq 1 20); do WANT["t$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^t([1-9]|1[0-9]|20)$ ]] || fail "unknown test id '$a' (expected t1..t20)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

[ -f "$SERVER" ] || fail "harness: $SERVER does not exist"
for f in "$README" "$SKILL_MCP" "$CALLS" "$SKILL_API" "$OPS" "$OVERVIEW" "$BOARDS_PICKUP_SRC" "$BOARDS_PICKUP_GEN" "$BOARDS_KICKOFF_SRC" "$BOARDS_KICKOFF_GEN" "$PARITY"; do
  [ -f "$f" ] || fail "harness: $f does not exist"
done

TMP=$(mktemp -d /tmp/opencode/create-card-position.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

# One implementation per contract, run against the live file and against the
# fabricated copies alike: a control cannot drift from what it falsifies.

cat >"$TMP/check-signature.py" <<'PY'
import ast
import sys

path, want = sys.argv[1], sys.argv[2]
tree = ast.parse(open(path).read())


def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    raise SystemExit(1)


fn = next((n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == 'create_card'), None)
if fn is None:
    bad('create_card is not defined — the tool this ticket extends is gone')

args = fn.args.args
argnames = [a.arg for a in args]
if argnames.count('position') != 1:
    bad(f'create_card carries {argnames.count("position")} `position` parameters, expected exactly one '
        f'(C01 AC3; signature is {argnames})')
if argnames[-3:] != ['default_checked', 'parent_id', 'position']:
    bad(f'create_card tail is {argnames[-3:]}, expected default_checked, parent_id, position '
        f'(C01 AC3: the newest optional argument goes last, the parent_id precedent)')

pos = args[-1]
if pos.annotation is None or ast.unparse(pos.annotation) != 'str':
    bad(f'position is annotated {ast.unparse(pos.annotation) if pos.annotation is not None else None!r}, '
        f'expected str (C01 AC3: two named placements, never an absent value)')

aligned = args[len(args) - len(fn.args.defaults):]
defaults = {a.arg: d for a, d in zip(aligned, fn.args.defaults)}
node = defaults.get('position')
if not (isinstance(node, ast.Constant) and isinstance(node.value, str)):
    bad(f'position default is {ast.unparse(node) if node is not None else "<no default>"}, '
        f'expected the string literal "{want}"')
if node.value != want:
    bad(f'position defaults to {node.value!r}, expected {want!r} — the OQ-1 ruling (option A) is the only '
        f'authority that moves this literal, not an implementation choice')

print(f'ok: create_card tail default_checked/parent_id/position, position: str = "{want}"')
PY

cat >"$TMP/check-helpers.py" <<'PY'
"""t4/t5: extract a pure helper by name and drive its arithmetic.

The exec namespace is bare on purpose: a helper that reaches for the client, the
logger or a module constant cannot be reasoned about (or reused) on its own, and
this arm is what keeps it that way. `from __future__ import annotations` is
prepended so an annotation spelling (Optional[int], int | None) is never what
fails the exec — the dependency ban is about the body.
"""
import ast
import sys

path, which = sys.argv[1], sys.argv[2]
src = open(path).read()
tree = ast.parse(src)


def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    raise SystemExit(1)


def helper(name):
    fns = [n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == name]
    if len(fns) != 1:
        bad(f'{name}: {len(fns)} module-level definitions, expected exactly one (C01 Tasks: the suite pins '
            f'these helper names)')
    fn = fns[0]
    if fn.decorator_list:
        bad(f'{name} is decorated — a placement helper is not a registered tool (registry parity, C01 AC2)')
    return ast.get_source_segment(src, fn)


def load(name):
    seg = helper(name)
    ns = {}
    try:
        exec('from __future__ import annotations\n' + seg, ns)
    except Exception as exc:
        bad(f'{name} does not exec in a bare namespace ({type(exc).__name__}: {exc}) — it must stay '
            f'dependency-free so the arithmetic is testable in isolation')
    return ns[name]


if which == 'top':
    helper('_top_sort_target')
    f = load('_top_sort_target')
    for sorts, want in (([3, 5, 7], 2), ([2], 1), ([-2], -3), ([0, -1], -2), ([1], -1), ([5, 5, 5], 4),
                        ([0], -1), ([-1], -2)):
        got = f(list(sorts))
        if got != want:
            bad(f'_top_sort_target({sorts}) = {got!r}, expected {want!r} (min(sorts) - 1 with a computed 0 '
                f'replaced by -1, the v12.65 truthiness-gate defence)')
    if f([]) is not None:
        bad(f'_top_sort_target([]) = {f([])!r}, expected None — an empty list already places the card at the '
            f'head, so no write is due (C01 AC6)')
    for s in range(-6, 7):
        if f([s]) == 0:
            bad(f'_top_sort_target([{s}]) = 0 — the never-zero clamp is missing for this input: a v12.65-style '
                f'`if (req.body.sort)` gate swallows 0 and the placement write would be a silent no-op')
    print('ok: _top_sort_target execs bare and matches computeTopSort with the never-zero clamp')

elif which == 'detie':
    seg = helper('_detie_sort')
    for tok in ('random', 'time.', 'datetime', 'uuid'):
        if tok in seg:
            bad(f'_detie_sort references {tok!r} — the election must be deterministic, or two near-simultaneous '
                f'creations can both step or neither')
    f = load('_detie_sort')
    for own_id, own_sort, sibs, want in (
            ('b', 5, [('a', 5)], 4),
            ('a', 5, [('b', 5)], None),
            ('b', 5, [('a', 7)], None),
            ('b', 5, [], None),
            ('c', 5, [('a', 5), ('b', 5)], 4),
            ('b', 5, [('a', 5), ('c', 5)], None),
    ):
        got = f(own_id, own_sort, sibs)
        if got != want:
            bad(f'_detie_sort({own_id!r}, {own_sort}, {sibs}) = {got!r}, expected {want!r} — exactly one side '
                f'of a tie steps, the lexicographically greatest id, to min(all live sorts) - 1 (C01 AC8)')
    movers = [i for i in ('a', 'b', 'c') if f(i, 5, [(j, 5) for j in ('a', 'b', 'c') if j != i]) is not None]
    if movers != ['c']:
        bad(f'a three-way tie elects {movers} to step, expected exactly ["c"] — one shared state must produce '
            f'one mover, or the collision survives the repair (C01 AC8)')
    print('ok: _detie_sort execs bare, elects exactly one side of a tie, and stays deterministic')

else:
    bad(f'harness: unknown helper arm {which!r}')
PY

cat >"$TMP/check-legs.py" <<'PY'
"""t6/t7/t8: the shape of the position legs inside create_card.

Pinned on the branch bodies rather than on the whole function: create_card
already writes `swimlaneId` in the create body and already raises for a malformed
default_checked map after the POST — both are prior art. What is pinned here is
what the NEW legs may and may not do: no by-list read and no write on the
`bottom` opt-out, one sibling read plus a target-gated `sort` write on `top`, a
bounded de-tie loop, no move-shaped body key in them, and a reported failure
instead of a raised one.
"""
import ast
import sys

path, arm = sys.argv[1], sys.argv[2]
src = open(path).read()
tree = ast.parse(src)

BY_LIST = '/api/boards/{}/lists/{}/cards'
SINGLE_CARD = '/api/boards/{}/lists/{}/cards/{}'
CARD_DOC = '/api/cards/{}'
MOVE_KEYS = ('"listId"', '"swimlaneId"', '"newListId"')


def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    raise SystemExit(1)


fn = next((n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == 'create_card'), None)
if fn is None:
    bad('create_card is not defined')
fn_src = ast.get_source_segment(src, fn) or ''

parents = {}
for node in ast.walk(fn):
    for child in ast.iter_child_nodes(node):
        parents[child] = node

module_consts = {}
for node in tree.body:
    if isinstance(node, ast.Assign) and isinstance(node.value, ast.Constant) and isinstance(node.value.value, int):
        for tgt in node.targets:
            if isinstance(tgt, ast.Name):
                module_consts[tgt.id] = node.value.value


def position_test(node):
    """'top'/'bottom' when the If tests `position` for equality against that literal."""
    t = node.test
    if not (isinstance(t, ast.Compare) and len(t.ops) == 1 and isinstance(t.ops[0], ast.Eq)):
        return None
    sides = [t.left] + list(t.comparators)
    if not any(isinstance(s, ast.Name) and s.id == 'position' for s in sides):
        return None
    for s in sides:
        if isinstance(s, ast.Constant) and s.value in ('top', 'bottom'):
            return s.value
    return None


pos_ifs = sorted((i for i in ast.walk(fn) if isinstance(i, ast.If) and position_test(i)), key=lambda i: i.lineno)
if not pos_ifs:
    bad('create_card has no `position` branch — the placement legs are not implemented (designed red, C01 '
        'AC5/AC6: the legs ride the branch bodies so the opt-out stays provably inert)')


def seg_of(stmts):
    return '\n'.join(ast.get_source_segment(src, s) or '' for s in stmts)


def branch(which):
    """(source text, statements) for the leg that runs when position == which.

    Statements, never the If node: a node spans its own else-branch, so counting
    calls off the node would charge the top leg's reads to the `bottom` opt-out
    on the shape `if position == "bottom": … else: <top legs>`.
    """
    for node in pos_ifs:
        if position_test(node) == which:
            return seg_of(node.body), list(node.body)
    other = 'bottom' if which == 'top' else 'top'
    for node in pos_ifs:
        if position_test(node) == other and node.orelse:
            return seg_of(node.orelse), list(node.orelse)
    bad(f'create_card has no `{which}` leg — neither `if position == "{which}"` nor the else-branch of the '
        f'opposite test (designed red for C01 AC5/AC6)')


def walk_nodes(nodes):
    for n in nodes:
        yield from ast.walk(n)


def routes(nodes):
    """(verb, route with every interpolated id replaced, lineno, call) per _wekan call."""
    out = []
    for c in walk_nodes(nodes):
        if not (isinstance(c, ast.Call) and isinstance(c.func, ast.Attribute)
                and isinstance(c.func.value, ast.Name) and c.func.value.id == '_wekan'
                and c.func.attr in ('get', 'post', 'put', 'delete') and c.args):
            continue
        arg = c.args[0]
        if isinstance(arg, ast.JoinedStr):
            parts = [v.value if isinstance(v, ast.Constant) and isinstance(v.value, str) else '{}'
                     for v in arg.values]
        elif isinstance(arg, ast.Constant) and isinstance(arg.value, str):
            parts = [arg.value]
        else:
            continue
        out.append((c.func.attr, ''.join(parts), c.lineno, c))
    return out


def gated_by(call, predicate):
    p = parents.get(call)
    while p is not None and p is not fn:
        if isinstance(p, ast.If) and predicate(ast.unparse(p.test)):
            return True
        p = parents.get(p)
    return False


def wekan_try(node):
    p = node
    while p is not None and p is not fn:
        if isinstance(p, ast.Try) and any(
                (isinstance(h.type, ast.Name) and h.type.id == 'WekanError')
                or (isinstance(h.type, ast.Tuple) and any(getattr(t, 'id', None) == 'WekanError' for t in h.type.elts))
                for h in p.handlers):
            return p
        p = parents.get(p)
    return None


if arm == 'bottom':
    seg, stmts = branch('bottom')
    calls = routes(stmts)
    list_reads = [c for c in calls if c[0] == 'get' and c[1] == BY_LIST]
    puts = [c for c in calls if c[0] == 'put']
    if list_reads:
        bad(f'the `bottom` leg performs {len(list_reads)} by-list read(s) at line(s) '
            f'{[c[2] for c in list_reads]} — the opt-out must reproduce the pre-argument call sequence exactly '
            f'(C01 AC5: no list read, no sort PUT, a byte-stable append)')
    if puts:
        bad(f'the `bottom` leg issues {len(puts)} PUT(s) at line(s) {[c[2] for c in puts]} — any write here is '
            f'the positioning leg running on the path that opts out of it (C01 AC5)')
    if [c for c in calls if c[0] == 'post']:
        bad('the `bottom` leg issues a POST — the opt-out adds no request of any kind to the create sequence '
            '(C01 AC5)')
    if not [c for c in routes([fn]) if c[0] == 'get' and c[1] in (SINGLE_CARD, CARD_DOC)]:
        bad('create_card has no single-card read — `sort` must come back from the server rather than from the '
            'requested target, on the opt-out path included (C01 Tasks)')
    print('ok: the bottom leg does no by-list read and no write, and a single-card read carries the sort hydrate')

elif arm == 'top':
    seg, stmts = branch('top')
    calls = routes(stmts)
    reads = [c for c in calls if c[0] == 'get' and c[1] == BY_LIST]
    puts = [c for c in calls if c[0] == 'put' and c[1] == SINGLE_CARD]
    if not reads:
        bad(f'the `top` leg never GETs {BY_LIST} — the sibling sorts have to come from the by-list route the '
            'tool already uses (C01 Tasks)')
    if not puts:
        bad(f'the `top` leg never PUTs {SINGLE_CARD} — the head placement is a direct `sort` write, the only '
            'side-effect-free placement control on the live build (plan Route chosen)')
    first_put = min(c[2] for c in puts)
    before = [c for c in reads if c[2] < first_put]
    if len(before) != 1:
        bad(f'{len(before)} by-list reads sit before the first sort PUT, expected exactly one — the sibling '
            'read happens once per placement (C01 AC6)')
    if not [c for c in reads if c[2] > first_put]:
        bad('no by-list read after the sort PUT — the de-tie election and the reported `sort` both need the '
            'live sibling sorts after the write, not the ones computed before it (C01 AC8/AC10)')
    for verb, route, lineno, call in puts:
        if not gated_by(call, lambda t: 'is not None' in t):
            bad(f'the sort PUT at line {lineno} is not gated behind an `is not None` check on the target — an '
                'empty list must issue no write at all (C01 AC6)')
    print('ok: the top leg reads the list once before a target-gated sort PUT and re-reads the siblings after')

elif arm == 'bounds':
    seg, stmts = branch('top')
    for key in MOVE_KEYS:
        if key in seg:
            bad(f'the `top` leg builds a body carrying {key} — that is the move branch, which fires a '
                'moveCard activity and re-runs the destination list\'s rules (C01 AC9; chunks/C01 Notes)')
    if 'while True' in seg:
        bad('unbounded `while True` in the `top` leg — the repair passes are bounded by design')
    loops = []
    for loop in walk_nodes(stmts):
        if not isinstance(loop, ast.For):
            continue
        it = loop.iter
        if isinstance(it, ast.Call) and isinstance(it.func, ast.Name) and it.func.id == 'range' and len(it.args) == 1:
            a = it.args[0]
            bound = None
            if isinstance(a, ast.Constant) and isinstance(a.value, int):
                bound = a.value
            elif isinstance(a, ast.Name):
                bound = module_consts.get(a.id)
            loops.append((loop, bound, ast.unparse(it)))
    if not loops:
        bad('the `top` leg has no `range(<bound>)` repair loop — the de-tie pass count must be a literal or a '
            'module-level constant so the bound is readable statically (C01 Tasks: at most two passes)')
    for loop, bound, spelling in loops:
        if bound is None:
            bad(f'the repair loop `for … in {spelling}` has no statically readable bound — use a literal or a '
                f'module-level integer constant (C01 AC9)')
        if bound > 2:
            bad(f'the repair loop bound is {bound}, expected ≤ 2 — two passes is the whole race budget '
                f'(plan DECISIONS: deterministic election, at most two repairs)')
        inner_puts = [c for c in routes([loop]) if c[0] == 'put']
        if len(inner_puts) > 1:
            bad(f'the repair loop writes {len(inner_puts)} times per pass — one sort write per pass, or a pass '
                f'decrements twice and the collision it repairs is its own doing (C01 AC9)')
        steps = [b for b in ast.walk(loop)
                 if isinstance(b, ast.BinOp) and isinstance(b.op, ast.Sub)
                 and isinstance(b.right, ast.Constant) and b.right.value == 1]
        if len(steps) > 1:
            bad(f'the repair loop computes {len(steps)} `… - 1` steps per pass — the replacement sort comes '
                f'from _detie_sort, so the loop body must not re-derive it (C01 AC9)')
    print('ok: the repair loop is bounded (≤2 passes, one write per pass) and no leg body carries a move key')

elif arm == 'failure':
    seg, stmts = branch('top')
    io = [c for c in routes(stmts) if c[0] in ('get', 'put')]
    if not io:
        bad('no I/O legs found in the `top` branch to pin the failure arms on')
    reporting = 0
    for verb, route, lineno, call in io:
        tw = wekan_try(call)
        if tw is None:
            bad(f'the {verb} leg at line {lineno} is not wrapped in a WekanError-catching try — a failed read '
                f'or a rejected sort write must never fail a create that already happened (C01 AC10)')
        for h in tw.handlers:
            if any(isinstance(n, ast.Raise) for n in ast.walk(h)):
                bad(f'the arm wrapping the {verb} leg at line {lineno} re-raises — the card exists, so the '
                    f'miss is reported, not propagated (the create_list / default_checked law)')
        handler_text = ' '.join(ast.unparse(h.body) for h in tw.handlers)
        if 'position_error' in handler_text and 'positioned' in handler_text:
            reporting += 1
    if reporting < 2:
        bad(f'{reporting} of the new legs report their miss through positioned/position_error, expected at '
            f'least the sibling read and the sort write (C01 AC10: positioned:false + position_error, never a '
            f'raise over a card that exists)')
    for key in ('"position"', '"sort"', '"positioned"', '"position_error"'):
        if key not in fn_src:
            bad(f'create_card never surfaces {key} — the response carries all four keys on every path '
                f'(plan DECISIONS: without them a caller cannot tell a head-insert from a silent append)')
    inits = [n for n in fn.body
             if isinstance(n, ast.Assign) and any(isinstance(t, ast.Name) and t.id == 'positioned' for t in n.targets)]
    if not inits:
        bad('`positioned` is not initialised at the top level of create_card — it must carry a value on every '
            'path, including the ones that never enter a leg (the create_list shape)')
    print('ok: every new leg is wrapped, reports positioned/position_error instead of raising, and the four '
          'response keys are always surfaced')

else:
    bad(f'harness: unknown leg arm {arm!r}')
PY

cat >"$TMP/check-order.py" <<'PY'
"""t3: the position gate runs while no card exists yet."""
import ast
import sys

path = sys.argv[1]
src = open(path).read()
tree = ast.parse(src)


def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    raise SystemExit(1)


fn = next((n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == 'create_card'), None)
if fn is None:
    bad('create_card is not defined')

val = [c for c in ast.walk(fn)
       if isinstance(c, ast.Call) and isinstance(c.func, ast.Name) and c.func.id == '_validate_position']
posts = [c for c in ast.walk(fn)
         if isinstance(c, ast.Call) and isinstance(c.func, ast.Attribute) and c.func.attr == 'post'
         and isinstance(c.func.value, ast.Name) and c.func.value.id == '_wekan'
         and c.args and isinstance(c.args[0], ast.JoinedStr)
         and '/lists/{list_id}/cards' in ast.unparse(c.args[0])]
if not val:
    bad('create_card never calls _validate_position — an invalid value must be rejected before the POST '
        '(C01 AC4), the posture _validate_default_checked already ships')
if not posts:
    bad('harness: the create POST is not recognisable in create_card, so the order arm cannot be evaluated')
first_post = min(c.lineno for c in posts)
late = [c.lineno for c in val if c.lineno > first_post]
if late:
    bad(f'_validate_position is called at line(s) {late}, after the create POST at line {first_post} — a '
        f'rejected value must never leave a card behind (C01 AC4)')

helpers = [n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == '_validate_position']
if len(helpers) != 1:
    bad(f'_validate_position: {len(helpers)} module-level definitions, expected exactly one plain helper')
if helpers[0].decorator_list:
    bad('_validate_position is decorated — validation is not a registered tool')
hsrc = ast.get_source_segment(src, helpers[0]) or ''
values = {c.value for n in helpers for c in ast.walk(n) if isinstance(c, ast.Constant) and isinstance(c.value, str)}
missing = [v for v in ('top', 'bottom') if v not in values]
if missing:
    bad(f'_validate_position does not name {missing} in its error text — a caller reading the tool error has '
        f'to see the vocabulary it may pass (C01 AC4)')
if 'raise' not in hsrc or 'WekanError' not in hsrc:
    bad('_validate_position must reject by raising WekanError, the error the tool layer surfaces')
print(f'ok: _validate_position is a plain helper naming both values, called before the create POST at line '
      f'{first_post}')
PY

cat >"$TMP/check-docs.py" <<'PY'
"""t11/t12/t13/t14/t16/t17: the documentation halves of the contract."""
import re
import sys

mode, paths = sys.argv[1], sys.argv[2:]

# The one sentence C02 must not write: the deployed image predates the argument,
# so `position` is rejected there until the owner's redeploy is probed.
LIVE_TELLS = ('live probe', 'live-probed', 'probed live', '(live)')


def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    raise SystemExit(1)


def row(text, tool):
    rows = [l for l in text.splitlines() if re.match(r'^\|\s*`' + tool + r'`\s*\|', l)]
    if len(rows) != 1:
        bad(f'expected exactly one `{tool}` row, found {len(rows)}')
    return rows[0]


def cells(line):
    return [c.strip() for c in line.strip().strip('|').split('|')]


def section(text, needle):
    lines = text.splitlines()
    start = next((i for i, l in enumerate(lines) if l.startswith('#') and needle in l), None)
    if start is None:
        return ''
    level = len(lines[start]) - len(lines[start].lstrip('#'))
    end = len(lines)
    for j in range(start + 1, len(lines)):
        if lines[j].startswith('#'):
            lvl = len(lines[j]) - len(lines[j].lstrip('#'))
            if lvl <= level:
                end = j
                break
    return '\n'.join(lines[start:end])


def paragraphs(text):
    return re.split(r'\n\s*\n', text)


def body(text):
    # rulesync rewrites the front matter (the description folds), so the body is
    # the only part a source/generated comparison may be run on.
    if text.startswith('---'):
        return text[text.index('\n---', 3) + 4:]
    return text


def walk_sentence(text):
    """The pickup step-2 block — the sentence C02 rewrites — as one normalized line."""
    walk = section(text, '## Card pickup').splitlines()
    start = next((i for i, l in enumerate(walk) if 'Otherwise walk the lists in order' in l), None)
    if start is None:
        bad('the boards skill\'s Card pickup section lost its step-2 walk sentence — the ordering sentence '
            'replaces it (C02 Tasks)')
    block = []
    for line in walk[start:]:
        if block and re.match(r'^\s*3\.', line):
            break
        block.append(line)
    return ' '.join(' '.join(block).split())


def destination(text):
    # The bullet is prose and wraps across lines, so it is read as the bullet's
    # whole block: the line plus its indented continuations, up to the next
    # bullet, blank line or heading.
    lines = body(text).splitlines()
    start = next((i for i, l in enumerate(lines) if l.lstrip().startswith('- **Destination**')), None)
    if start is None:
        return ''
    block = [lines[start]]
    for line in lines[start + 1:]:
        if not line.strip() or line.lstrip().startswith(('- ', '#', '|')):
            break
        block.append(line)
    return ' '.join(' '.join(block).split())


def option_b_free(region):
    """The step-2/Destination wording minus one legitimate phrase, for the tell scan."""
    return region.replace('top-to-bottom', '')


def sentences(text):
    return re.split(r'(?<=[.!?])\s+', text)


if mode == 'row-position':
    calls_path, skill_mcp_path, skill_api_path, stamp_date = paths[:4]
    calls = open(calls_path).read()
    c = cells(row(calls, 'create_card'))
    if len(c) < 5:
        bad(f'the create_card call-shapes row lost its five cells: {row(calls, "create_card")!r}')
    if 'position' not in c[2]:
        bad('the create_card row\'s optional-argument column does not name `position` (C02 AC1)')
    if 'source-only' not in c[4]:
        bad(f'the create_card row\'s evidence cell is {c[4]!r} — the argument is unprobed on the deployed '
            f'build, so the row carries the house `source-only` stamp (C02 AC2)')
    if stamp_date not in c[4]:
        bad(f'the create_card evidence cell {c[4]!r} lacks this change\'s date {stamp_date} — an undated stamp '
            f'cannot be re-checked when the post-deploy probe flips it (C02 AC2)')
    for tell in LIVE_TELLS:
        if tell in row(calls, 'create_card'):
            bad(f'the create_card row carries the live-availability tell {tell!r} — no doc may claim the '
                f'deployed build accepts `position` before the owner\'s probe flips the stamp (C02 AC2)')

    for path in (skill_mcp_path, skill_api_path):
        text = open(path).read()
        windows = [p for p in paragraphs(text) if 'create_card' in p]
        if not windows:
            bad(f'{path} has no create_card context to name the argument in')
        named = [p for p in windows if 'position' in p]
        if not named:
            bad(f'{path}: no create_card passage names `position` — the write-surface prose is where a caller '
                f'learns the default (C02 AC1)')
        for p in named:
            for sentence in sentences(p):
                if 'position' not in sentence:
                    continue
                for tell in LIVE_TELLS:
                    if tell in sentence:
                        bad(f'{path}: the sentence naming `position` also carries {tell!r}: {sentence.strip()!r}'
                            f' — that is the live claim this chunk forbids (C02 AC2)')
    print(f'ok: call-shapes row, wekan-mcp SKILL and wekan-api SKILL name position, the row is stamped '
          f'source-only with {stamp_date}, and no create_card sentence claims live availability')

elif mode == 'row-shape':
    cell = cells(row(open(paths[0]).read(), 'create_card'))[3]
    for key in ('position', 'sort', 'positioned', 'position_error'):
        if key not in cell:
            bad(f'the create_card response-shape cell lacks {key} — all four keys ship on every path '
                f'(C02 AC3; the tool answer is the only place a caller can see the achieved sort)')
    # The contract is the negated property, not a token: the row has to deny that
    # the placement write is a move. The denial window stops at a period, so
    # naming the ops reference alone cannot satisfy it. The spelling alternatives
    # are forced by the tree itself: skill-surface.sh t7 bans the camelCase
    # rules-engine vocabulary (moveCard included) anywhere under skills/wekan/wekan-mcp/,
    # so prose like "no move-card activity" is the only shape this doc may use
    # (cf-75 pointer law — wekan-api owns that vocabulary and this tree points at
    # it, it never spells it). A tolerant denial can be sat next to a sentence
    # that claims the opposite, so the claim shape is rejected on its own.
    deny = r'\b(no|never|without)\b[^.]{0,60}(moveCard|move-card|move card)'
    claim = (r'(?<!never )(?<!not )(?<!no )\b(fires|triggers|emits|produces|causes|writes)\s+'
             r'(?:a|an|the)?\s*(moveCard|move-card|move card)')
    if re.search(claim, cell, re.I):
        bad('the create_card response cell CLAIMS the placement fires a move-card activity — the shipped leg '
            'writes only `sort`, so the row must deny the move (C02 AC3)')
    if not re.search(deny, cell, re.I):
        bad('the create_card response cell never denies the move (a no/never/without + move-card phrase) — that '
            'denial is the reason the route is a sort write and not a move (C02 AC3)')
    print('ok: the create_card row shapes position/sort/positioned/position_error and denies any move-card '
          'activity')

elif mode == 'ops-cost':
    sec = section(open(paths[0]).read(), 'Move semantics')
    if not sec:
        bad('wekan-mcp-ops.md lost its "Move semantics" section — the create-vs-move asymmetry lives there')
    if not re.search(r'create[- ]then[- ]self[- ]move|from_list_id\s*=\s*to_list_id', sec, re.I):
        bad('the Move semantics section does not carry the create-then-self-move recipe — it is the placement '
            'path on a build that predates `position` (C02 AC4)')
    if 'moveCard' not in sec:
        bad('the self-move recipe is unpriced: the same window must name the moveCard activity it fires '
            '(C02 AC4 — the docs must not present the fallback as free)')
    if not re.search(r'\brules?\b', sec, re.I):
        bad('the self-move window does not mention the destination list\'s moveCard rules re-running — the '
            'second half of the cost (C02 AC4)')
    print('ok: the Move semantics window carries the self-move recipe and prices its moveCard activity + rule re-run')

elif mode == 'rest-cards':
    sec = section(open(paths[0]).read(), '## Cards')
    if not sec:
        bad('rest-api-overview.md lost its ## Cards section')
    gaps = []
    if not re.search(r'currentCards\.length|live card count|card count', sec):
        gaps.append('the create route\'s sort = <live card count> fact (currentCards.length or equivalent)')
    if 'computeTopSort' not in sec:
        gaps.append('computeTopSort (the min - 1 head arithmetic)')
    for stamp in ('12.65', '12.99'):
        if stamp not in sec:
            gaps.append(f'the v{stamp} stamp')
    if 'moveCard' not in sec:
        gaps.append('the moveCard activity a listId write fires')
    if gaps:
        bad('the Cards section is missing: ' + '; '.join(gaps) + ' — every card-ordering fact this ticket leans '
            'on carries its version stamp inside the window rest-overview-v102.sh reads (C02 AC5)')
    print('ok: the Cards section carries the count-derived create sort, computeTopSort, the moveCard note and '
          'both version stamps')

elif mode == 'boards-order':
    # AD-478 C05 homing: step-2 (pickup) and Destination (follow-up) live in
    # different subskills now; paths[0] is boards-pickup, paths[1] boards-kickoff.
    step2 = walk_sentence(open(paths[0]).read())
    text = open(paths[1]).read()
    if 'newest' not in step2:
        bad('the pickup walk still does not say what the head of a walk list is: ruling A names the first card '
            f'the NEWEST arrival. Pinned region: {step2!r} (C02 AC8)')
    for tell in ('highest-sorted', 'bottom', 'unchanged'):
        if tell in option_b_free(step2):
            bad(f'the step-2 walk sentence carries {tell!r} — that is the pre-ruling or option-B wording; the '
                f'shipped default is head-insert for every list (C02 AC8)')
    dest = destination(text)
    if not dest:
        bad('the boards skill lost the Follow-up cards Destination bullet')
    if not ('newest' in dest or 'head' in dest):
        bad('the Destination bullet does not say a created follow-up lands at the HEAD of Inbox — that is the '
            'owner-visible half of ruling A (C02 AC8)')
    if 'Inbox' not in dest or 'Backlog' not in dest:
        bad('the Destination bullet lost its Inbox/Backlog location law — the walk-never-visits-Backlog '
            'guarantee is unchanged and must stay stated')
    if 'bottom' in option_b_free(dest):
        bad('the Destination bullet reads as option B (a created follow-up appending) — ruling A puts the '
            'freshest follow-up at the top (C02 AC8)')
    print('ok: the pickup walk and the Destination bullet state ruling A (newest at the head) with no option-B tell')

elif mode == 'boards-parity':
    # AD-478 C05 homing: paths are pickup-src, pickup-gen, kickoff-src,
    # kickoff-gen. Each homing pair must match its own generated copy.
    def regions(path, kind):
        text = body(open(path).read())
        if kind == 'pickup':
            step2 = walk_sentence(text)
            if 'newest' not in step2:
                bad(f'{path}: the pickup step-2 block carries no ordering sentence ("newest"), so there is nothing '
                    f'to prove landed together (C02 AC7)')
            return step2
        return ' '.join(destination(text).split())

    pickup_src, pickup_gen = regions(paths[0], 'pickup'), regions(paths[1], 'pickup')
    kickoff_src, kickoff_gen = regions(paths[2], 'kickoff'), regions(paths[3], 'kickoff')
    if pickup_src != pickup_gen:
        bad(f'the generated boards-pickup copy does not carry the source\'s ordering wording — source and '
            f'rulesync output must land in one change (C02 AC7)\n  source step-2:    {pickup_src}\n  '
            f'generated step-2: {pickup_gen}')
    if kickoff_src != kickoff_gen:
        bad(f'the generated boards-kickoff copy does not carry the source\'s Destination wording — source '
            f'and rulesync output must land in one change (C02 AC7)\n  source Destination:    '
            f'{kickoff_src[:160]}\n  generated Destination: {kickoff_gen[:160]}')
    print('ok: the pickup ordering sentence (boards-pickup) and the Destination bullet (boards-kickoff) are identical in source and generated output')

else:
    bad(f'harness: unknown docs mode {mode!r}')
PY

cat >"$TMP/check-probe.py" <<'PY'
"""t19/t20: the shape of C03's written probe evidence.

chunks/C03.md's own tests are live `dev-boards` reads plus this one artifact; the
artifact is what review can re-check offline, so it is pinned here structurally:
which arm ran, the post-deploy checklist a later owner can execute without
re-deriving anything, the parked probe-card ids, and a verdict per trace row the
probe touched. Nothing in here re-checks the board — the reads that fill the file
in are the C03 run's and review's own legs.
"""
import re
import sys

mode, path = sys.argv[1], sys.argv[2]

PROBE_TITLE = 'PROBE cf-168 top-insert (delete me)'
STAMP_TARGET = 'skills/wekan/wekan-mcp/references/call-shapes.md'
ID_RE = re.compile(r'\b[A-Za-z0-9]{17}\b')
VERDICT_RE = re.compile(r'\b(CONFIRMED|DIVERGED)\b')
TRACE_TOPICS = (
    ('create sort comes from the live card count', r'count|currentCards'),
    ('the min - 1 head insert (computeTopSort)', r'min\s*[-\u2212]\s*1|computeTopSort'),
    ('concurrent creates sharing a sort (the tie risk)', r'\btie|concurren|race'),
    ('the deployed build rejecting position', r'position'),
)


def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    raise SystemExit(1)


def heading_section(text, needle):
    """Body under the first heading containing `needle` (case-insensitive)."""
    lines = text.splitlines()
    hits = [(len(l) - len(l.lstrip('#')), i) for i, l in enumerate(lines)
            if l.startswith('#') and needle in l.lower()]
    if not hits:
        return ''
    # The most specific heading wins: the file's own top-level title contains the
    # word too, and a whole-file section would prove nothing.
    start = max(hits)[1]
    level = len(lines[start]) - len(lines[start].lstrip('#'))
    end = len(lines)
    for j in range(start + 1, len(lines)):
        if lines[j].startswith('#') and len(lines[j]) - len(lines[j].lstrip('#')) <= level:
            end = j
            break
    return '\n'.join(lines[start:end])


try:
    text = open(path).read()
except FileNotFoundError:
    bad(f'{path} does not exist — C03 has not written its probe record yet (designed red until the C03 run, '
        f'not a defect in the code or docs this suite otherwise pins)')
except OSError as exc:
    bad(f'harness: {path} could not be read ({type(exc).__name__}: {exc})')

if mode == 'checklist':
    verdict = [l for l in text.splitlines() if 'tools/list' in l]
    if not verdict:
        bad('live-probe.md never records the tools/list verdict — which arm ran is keyed on it (C03 AC1)')
    if not any(re.search(r'advertise|absent|present|: *(yes|no)|\b(yes|no)\b', l, re.I) for l in verdict):
        bad(f'no tools/list line carries a yes/no verdict about `position`: {verdict[:2]} (C03 AC1)')
    if not re.search(r'pre-deploy|post-deploy', text, re.I):
        bad('live-probe.md never says which arm ran (pre-deploy / post-deploy), so the record cannot be read '
            'against the deployed build (C03 AC1)')

    section = heading_section(text, 'post-deploy')
    if not section:
        bad('live-probe.md has no post-deploy heading — the owner-run half of the probe must be a checklist in '
            'this file, not a memory (C03 AC7)')
    missing = []
    for tool in ('create_card', 'move_card', 'list_cards_in_list', 'get_card_details'):
        if tool not in section:
            missing.append(f'the `{tool}` call')
    if not re.search(r'position\s*[=:]\s*"?bottom', section):
        missing.append('a position="bottom" opt-out step')
    if not re.search(r'\brace|pair|back-to-back|two .*creates', section, re.I):
        missing.append('the race-pair step')
    if STAMP_TARGET not in section:
        missing.append(f'the stamp-flip target `{STAMP_TARGET}`')
    if missing:
        bad('the post-deploy checklist is missing ' + '; '.join(missing) + ' — the owner has to be able to run '
            'it from this file alone, so it names every tool, argument and expected read-back (C03 AC7)')
    if len(section.splitlines()) < 6:
        bad(f'the post-deploy section is {len(section.splitlines())} lines — too short to be a self-contained '
            'checklist (C03 AC7)')
    print('ok: live-probe.md states the arm and the tools/list verdict, and its post-deploy checklist names '
          'every tool, the position="bottom" opt-out, the race pair and the stamp-flip target')

elif mode == 'evidence':
    parked = heading_section(text, 'probe') or text
    ids = sorted(set(ID_RE.findall(parked)))
    if len(ids) < 5:
        bad(f'the parked-probe section names {len(ids)} 17-character card ids, expected at least the five '
            f'probes (A, B, C, D, Inbox) — the owner sweep runs off this list, so the ids belong in this '
            f'file (C03 AC5)')
    if PROBE_TITLE not in text:
        bad(f'live-probe.md never carries the probe title {PROBE_TITLE!r} — every probe card must wear it '
            '(C03 AC5)')
    if 'Cancelled' not in text or 'Inbox' not in text:
        bad('live-probe.md does not state both that every probe ends in Cancelled and what Inbox read back — '
            'the hygiene claim needs both sides (C03 AC5)')
    for read in ('list_rules', 'list_lists', 'list_custom_fields'):
        if read not in text:
            bad(f'live-probe.md does not record the `{read}` before/after read — blast radius is proved by '
                'those answers being equal, not asserted (C03 AC6)')
    for walk in ('Rework', 'Not Started', 'Low Priority'):
        if walk not in text:
            bad(f'live-probe.md never names the **{walk}** walk list — the probe parks in Cancelled precisely '
                f'so no walk list changes, and that guard has to be on the record (C03 AC6)')

    verdicts = [l.strip() for l in text.splitlines() if VERDICT_RE.search(l)]
    if len(verdicts) < 4:
        bad(f'{len(verdicts)} CONFIRMED/DIVERGED lines, expected one per trace row the probe exercised (4) '
            '(C03 AC8)')
    joined = '\n'.join(verdicts)
    unproven = [name for name, pat in TRACE_TOPICS if not re.search(pat, joined, re.I)]
    if unproven:
        bad('the verdict lines do not cover: ' + '; '.join(unproven) + ' — each plan trace row the probe '
            'touched needs its own explicit line (C03 AC8)')
    print(f'ok: live-probe.md parks {len(ids)} probe ids under the probe title, records the structure reads and '
          f'the walk-list guard, and carries a verdict for each trace row ({len(verdicts)} lines)')

else:
    bad(f'harness: unknown probe mode {mode!r}')
PY


cat >"$TMP/mutate.py" <<'PY'
"""Fabricated copies for the non-vacuity controls.

Every copy is built from the live source, so it cannot drift from the thing it
falsifies; a mutation that does not apply is a harness fault (exit 2), never a
silent pass. The helper copies replace an existing definition of the same name
rather than appending a second one, so the controls stay buildable after the
implementation lands.
"""
import os
import re
import sys

mode, src_path, out_dir = sys.argv[1], sys.argv[2], sys.argv[3]
src = open(src_path).read()


def die(msg):
    print(f'harness: {msg}', file=sys.stderr)
    raise SystemExit(2)


def write(name, text, allow_same=False):
    if text == src and not allow_same:
        die(f'{name}: the mutation was a no-op against the live source')
    open(os.path.join(out_dir, name), 'w').write(text)
    return text != src


if mode == 'sig':
    lines = src.split('\n')
    start = next((i for i, l in enumerate(lines) if re.match(r'^def create_card\(\s*$', l)), None)
    if start is None:
        die('create_card is not a one-parameter-per-line def — the signature control cannot be built')
    end = next((i for i in range(start + 1, len(lines)) if lines[i].startswith(')')), None)
    if end is None:
        die('no closing line found for def create_card(')
    params = [l for l in lines[start + 1:end] if l.strip() and not l.strip().startswith('position:')]
    if not any(p.strip().startswith('default_checked:') for p in params):
        die('the create_card parameter block lost default_checked — the tail pin has nothing to anchor on')

    def rebuild(reordered):
        return '\n'.join(lines[:start + 1] + reordered + lines[end:])

    write('c-top.py', rebuild(params + ['    position: str = "top",']), allow_same=True)
    write('c-bottom.py', rebuild(params + ['    position: str = "bottom",']))
    write('c-annotation.py', rebuild(params + ['    position = "top",']))
    notlast = []
    for p in params:
        if p.strip().startswith('default_checked:'):
            notlast.append('    position: str = "top",')
        notlast.append(p)
    write('c-notlast.py', rebuild(notlast))
    print('bottom annotation notlast')

elif mode == 'helpers':
    GOOD = '''

def _top_sort_target(sibling_sorts):
    """Control copy of the ruled arithmetic; this suite's green-side probe only."""
    if not sibling_sorts:
        return None
    target = min(sibling_sorts) - 1
    return -1 if target == 0 else target


def _detie_sort(own_id, own_sort, siblings):
    """Control copy of the ruled election; this suite's green-side probe only."""
    if not any(sort == own_sort for _, sort in siblings):
        return None
    if not all(own_id > other_id for other_id, sort in siblings if sort == own_sort):
        return None
    return min([own_sort] + [sort for _, sort in siblings]) - 1
'''

    def cut(text, name):
        lines = text.split('\n')
        start = next((i for i, l in enumerate(lines) if l.startswith(f'def {name}(')), None)
        if start is None:
            return text
        end = len(lines)
        for j in range(start + 1, len(lines)):
            if re.match(r'^(def |class |@)', lines[j]):
                end = j
                break
        return '\n'.join(lines[:start] + lines[end:])

    base = cut(cut(src, '_top_sort_target'), '_detie_sort')
    variants = {
        'h-good.py': GOOD,
        'h-noclamp.py': GOOD.replace('    return -1 if target == 0 else target', '    return target'),
        'h-minplus.py': GOOD.replace('    target = min(sibling_sorts) - 1', '    target = min(sibling_sorts) + 1'),
        'h-detie-smaller.py': GOOD.replace('if not all(own_id > other_id', 'if not all(own_id < other_id'),
        'h-detie-random.py': GOOD.replace(
            '    if not any(sort == own_sort for _, sort in siblings):',
            '    import random\n    if random.random() > 2:\n        return None\n'
            '    if not any(sort == own_sort for _, sort in siblings):'),
    }
    for name, text in variants.items():
        if name != 'h-good.py' and base + text == base + GOOD:
            die(f'{name}: the mutation was a no-op against the compliant control')
        write(name, base + text, allow_same=True)
    print('good noclamp minplus detie-smaller detie-random')

elif mode == 'docs':
    lines = src.split('\n')
    hits = [i for i, l in enumerate(lines) if re.match(r'^\|\s*`create_card`\s*\|', l)]
    if len(hits) != 1:
        die(f'expected one create_card row in the call-shapes table, found {len(hits)}')
    i = hits[0]
    if 'source-only' not in lines[i]:
        die('the create_card row lost its source-only stamp — the live-claim control has nothing to flip')
    lines[i] = lines[i].replace('source-only', 'live probe 2026-12')
    write('d-liveclaim.md', '\n'.join(lines))
    print('liveclaim')

else:
    die(f'unknown mutation mode {mode!r}')
PY

run_suite() {
  local suite="$1" note="${2:-}"
  local log="/tmp/opencode/cf168-$(basename "$suite" .sh).log"
  if bash "$suite" >"$log" 2>&1; then
    printf '%s' "$log"
    return 0
  fi
  tail -n 6 "$log" >&2
  [ -n "$note" ] && printf '       %s\n' "$note" >&2
  printf '       (log: %s)\n' "$log" >&2
  return 1
}

# --- t1: signature tail + the OQ-1 default literal (C01 AC3) ------------------
if want t1; then
  python3 "$TMP/mutate.py" sig "$SERVER" "$TMP" >/dev/null \
    || fail "t1: harness — the signature controls could not be built from $SERVER"
  python3 "$TMP/check-signature.py" "$TMP/c-top.py" "$OQ1_DEFAULT" >/dev/null 2>&1 \
    || fail "t1: harness — a create_card carrying position: str = \"$OQ1_DEFAULT\" last failed the signature arm, so the pin does not accept the shipped shape"
  for ctl in bottom annotation notlast; do
    if python3 "$TMP/check-signature.py" "$TMP/c-$ctl.py" "$OQ1_DEFAULT" >/dev/null 2>&1; then
      fail "t1: harness — control '$ctl' passed the signature arm; the tail/default pin asserts nothing (non-vacuity)"
    fi
  done
  python3 "$TMP/check-signature.py" "$SERVER" "$OQ1_DEFAULT" \
    || fail "t1: the create_card signature contract is not satisfied (C01 AC3 — reason above)"
  ok "t1: create_card ends default_checked, parent_id, position: str = \"$OQ1_DEFAULT\" — the OQ-1 ruling-A literal, with the wrong-literal, un-annotated and out-of-tail controls each reddening the arm (C01 AC3)"
fi

# --- t2: registry arithmetic unchanged (C01 AC2) -------------------------------
if want t2; then
  counts=$(python3 "$PARITY" counts "$SERVER" 2>/dev/null) \
    || fail "t2: harness — $PARITY could not read the registry out of $SERVER"
  [ "$counts" = "$REG_EXPECT" ] \
    || fail "t2: the registry answers '$counts', expected '$REG_EXPECT' — position is an argument, so no read and no write may join the tool surface (C01 AC2)"
  read -r reads writes total <<<"$counts"
  # AD-193 + AD-296 C14 end state: the registry's write side is 25
  # (delete_checklist + the attachment trio's upload verb).
  # AD-376 C01 absorb: the custom-field trio joins the write side (25 -> 28).
  [ "$writes" -eq 28 ] \
    || fail "t2: the _write_tool-decorated count is $writes, expected 28 — the write side moved beyond the merged end state (C01 AC2 + AD-193 + AD-296 C14 + AD-376 C01)"
  ok "t2: registry still $REG_EXPECT ($reads reads + $writes writes) — @mcp.tool and _write_tool counts unmoved by the new argument (C01 AC2)"
fi

# --- t3: the position gate runs before the create POST (C01 AC4) ---------------
if want t3; then
  python3 "$TMP/check-order.py" "$SERVER" \
    || fail "t3: the position validation ordering contract is violated (C01 AC4 — reason above)"
  ok "t3: _validate_position is a plain helper naming top/bottom and runs before the create POST — a rejected value never leaves a card behind (C01 AC4)"
fi

# --- t4: _top_sort_target arithmetic (C01 AC7) ---------------------------------
if want t4; then
  python3 "$TMP/mutate.py" helpers "$SERVER" "$TMP" >/dev/null \
    || fail "t4: harness — the helper controls could not be built from $SERVER"
  python3 "$TMP/check-helpers.py" "$TMP/h-good.py" top >/dev/null 2>&1 \
    || fail "t4: harness — the compliant _top_sort_target control failed its own arithmetic arm, so the arm can never go green"
  for ctl in noclamp minplus; do
    if python3 "$TMP/check-helpers.py" "$TMP/h-$ctl.py" top >/dev/null 2>&1; then
      fail "t4: harness — control '$ctl' passed the arithmetic arm; the min - 1 / never-zero clamp pin does not bite (non-vacuity)"
    fi
  done
  python3 "$TMP/check-helpers.py" "$SERVER" top \
    || fail "t4: _top_sort_target does not satisfy the ruled arithmetic (C01 AC7 — reason above)"
  ok "t4: _top_sort_target execs in a bare namespace and matches computeTopSort with the never-zero clamp, proven against a compliant control and two drifted ones (C01 AC7)"
fi

# --- t5: _detie_sort election (C01 AC8) ----------------------------------------
if want t5; then
  [ -f "$TMP/h-good.py" ] || python3 "$TMP/mutate.py" helpers "$SERVER" "$TMP" >/dev/null \
    || fail "t5: harness — the helper controls could not be built from $SERVER"
  python3 "$TMP/check-helpers.py" "$TMP/h-good.py" detie >/dev/null 2>&1 \
    || fail "t5: harness — the compliant _detie_sort control failed its own election arm, so the arm can never go green"
  for ctl in detie-smaller detie-random; do
    if python3 "$TMP/check-helpers.py" "$TMP/h-$ctl.py" detie >/dev/null 2>&1; then
      fail "t5: harness — control '$ctl' passed the election arm; the one-mover / determinism pin does not bite (non-vacuity)"
    fi
  done
  python3 "$TMP/check-helpers.py" "$SERVER" detie \
    || fail "t5: _detie_sort does not satisfy the ruled election (C01 AC8 — reason above)"
  ok "t5: _detie_sort elects exactly one side of a tie, moves it to min(all live sorts) - 1, and carries no random/time dependency (C01 AC8)"
fi

# --- t6: leg shapes (C01 AC5 + AC6) --------------------------------------------
if want t6; then
  python3 "$TMP/check-legs.py" "$SERVER" bottom \
    || fail "t6: the position=\"bottom\" opt-out is not inert (C01 AC5 — reason above)"
  python3 "$TMP/check-legs.py" "$SERVER" top \
    || fail "t6: the position=\"top\" leg shape is wrong (C01 AC6 — reason above)"
  ok "t6: bottom issues no by-list read and no write; top reads the siblings once before a target-gated sort PUT and re-reads after (C01 AC5 + AC6)"
fi

# --- t7: no move-shaped body, bounded repair loop (C01 AC9) --------------------
if want t7; then
  python3 "$TMP/check-legs.py" "$SERVER" bounds \
    || fail "t7: the new legs are not move-free or not bounded (C01 AC9 — reason above)"
  ok "t7: no leg body carries listId/swimlaneId/newListId, and the de-tie loop is bounded at ≤2 passes with one write per pass (C01 AC9)"
fi

# --- t8: failure arms + always-present response keys (C01 AC10) ----------------
if want t8; then
  python3 "$TMP/check-legs.py" "$SERVER" failure \
    || fail "t8: the position legs do not degrade the way the create_list / default_checked law requires (C01 AC10 — reason above)"
  ok "t8: each new leg is WekanError-wrapped and reports positioned:false + position_error instead of raising; position/sort/positioned/position_error are always surfaced (C01 AC10)"
fi

# --- t9: README row + registry parity for the docs (C01 AC11) ------------------
if want t9; then
  python3 "$PARITY" claims "$SERVER" "$README" "$SKILL_MCP" "$CALLS" \
    || fail "t9: a tool-count claim in README/wekan-mcp SKILL/call-shapes no longer matches the registry (C01 AC11 — reason above)"
  python3 "$PARITY" rows "$SERVER" "$README" "$CALLS" \
    || fail "t9: README's Tools-exposed table and the call-shapes ledger must carry exactly one row per registered tool (C01 AC11 — reason above)"
  grep -E '^\| `create_card` \|' "$README" | grep -qF 'position' \
    || fail "t9: the $README create_card row does not name position (C01 AC11)"
  grep -E '^\| `create_card` \|' "$README" | grep -qF 'position_error' \
    || fail "t9: the $README create_card row does not name position_error — the row carries the outcome keys a caller reads (C01 AC11)"
  ok "t9: README's create_card row names position and position_error, and README + wekan-mcp SKILL + call-shapes stay at the live registry count with one row per tool (C01 AC11)"
fi

# --- t10: the sibling suites hold (C01 AC12) -----------------------------------
if want t10; then
  # cf-254 ledger (2026-12-12): this leg nests the sibling suites and is RED
  # while the cf-254 designed reds ride the branch — dependencies.sh t2 (the
  # lean-DEFAULT leg (a), green when C06 flips the server default) and
  # skill-surface t9/t10 (the C04 cross-ref line and the C06 doc trio, green
  # when their chunks land). Same attribution model as skill-surface t5's C11
  # note and validation-fix t7's cf-254 ledger line; the wave order
  # (C04 before C06, both before the C05 sweep) clears it before the final
  # battery.
  for s in "$TOOLS_SUITE" "$DEPS_SUITE" "$SURFACE_SUITE" "$CREATE_LIST_SUITE"; do
    run_suite "$s" "the sanctioned edits outside this suite are the two create_card signature-tail pins (tools.sh t9, dependencies.sh t5), red until C01 lands" >/dev/null \
      || fail "t10: $s is not green (C01 AC12; log tail above)"
  done
  ok "t10: $TOOLS_SUITE, $DEPS_SUITE, $SURFACE_SUITE and $CREATE_LIST_SUITE are all green at this tree state (C01 AC12)"
fi

# --- t11: the argument is documented, and not claimed live (C02 AC1 + AC2) -----
if want t11; then
  if grep -E '^\|\s*`create_card`\s*\|' "$CALLS" | grep -qF 'position'; then
    python3 "$TMP/mutate.py" docs "$CALLS" "$TMP" >/dev/null \
      || fail "t11: harness — the live-claim control could not be built from $CALLS"
    if python3 "$TMP/check-docs.py" row-position "$TMP/d-liveclaim.md" "$SKILL_MCP" "$SKILL_API" "$STAMP_DATE" >/dev/null 2>&1; then
      fail "t11: harness — a create_card row stamped 'live probe' passed the stamp arm; the C02 AC2 gate asserts nothing (non-vacuity)"
    fi
  else
    printf 'note: t11: the create_card row does not name position yet — the live-claim control has nothing to flip, skipped until C02 lands\n' >&2
  fi
  python3 "$TMP/check-docs.py" row-position "$CALLS" "$SKILL_MCP" "$SKILL_API" "$STAMP_DATE" \
    || fail "t11: position is missing from a create_card doc context, or a doc claims it is live (C02 AC1 + AC2 — reason above)"
  ok "t11: call-shapes, wekan-mcp SKILL and wekan-api SKILL each name position in create_card's context, the row is stamped source-only with $STAMP_DATE, and no create_card sentence claims live availability (C02 AC1 + AC2)"
fi

# --- t12: the response-shape cell (C02 AC3) ------------------------------------
if want t12; then
  python3 "$TMP/check-docs.py" row-shape "$CALLS" \
    || fail "t12: the create_card row does not document the shipped response shape (C02 AC3 — reason above)"
  ok "t12: the create_card row shapes position/sort/positioned/position_error and denies any move-card activity (C02 AC3)"
fi

# --- t13: the fallback is priced (C02 AC4) -------------------------------------
if want t13; then
  python3 "$TMP/check-docs.py" ops-cost "$OPS" \
    || fail "t13: the self-move recipe is missing or unpriced (C02 AC4 — reason above)"
  ok "t13: wekan-mcp-ops.md carries the create-then-self-move recipe and prices its moveCard activity plus the destination list's rule re-run in the same window (C02 AC4)"
fi

# --- t14: the REST Cards section carries the sort facts (C02 AC5) --------------
if want t14; then
  python3 "$TMP/check-docs.py" rest-cards "$OVERVIEW" \
    || fail "t14: the rest-api-overview Cards section is missing the card-ordering facts or their stamps (C02 AC5 — reason above)"
  run_suite "$REST_SUITE" >/dev/null \
    || fail "t14: $REST_SUITE is not green — it enforces the stamped-facts rule per section window (C02 AC5; log tail above)"
  ok "t14: the Cards section carries currentCards.length, computeTopSort, the moveCard note and the v12.65 + v12.99 stamps, and $REST_SUITE holds (C02 AC5)"
fi

# --- t15: registry parity across the whole doc set (C02 AC6) -------------------
if want t15; then
  python3 "$PARITY" counts "$SERVER" >/dev/null \
    || fail "t15: harness — $PARITY could not read the registry out of $SERVER"
  python3 "$PARITY" claims "$SERVER" "$README" "$SKILL_MCP" "$CALLS" "$SKILL_API" \
    || fail "t15: a tool-count claim drifted from the registry across the four docs (C02 AC6 — reason above)"
  python3 "$PARITY" rows "$SERVER" "$README" "$CALLS" \
    || fail "t15: the documented tool rows no longer equal the registry name set (C02 AC6 — reason above)"
  ok "t15: counts, claims and rows all agree across README, wekan-mcp SKILL, call-shapes and wekan-api SKILL (C02 AC6)"
fi

# --- t16: rulesync output and the boards source landed together (C02 AC7) ------
if want t16; then
  python3 "$TMP/check-docs.py" boards-parity "$BOARDS_PICKUP_SRC" "$BOARDS_PICKUP_GEN" "$BOARDS_KICKOFF_SRC" "$BOARDS_KICKOFF_GEN" \
    || fail "t16: the generated boards copy does not match the source's ordering sentence (C02 AC7 — reason above)"
  RS=""
  if command -v rulesync >/dev/null 2>&1; then
    RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then
    RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    printf 'note: t16: rulesync is not resolvable here — the generate --check leg is skipped (the gate.sh t14 precedent); the source/generated sentence parity above still holds\n' >&2
    ok "t16: the boards source and its generated copy carry the same ordering sentence (rulesync --check skipped: not resolvable in this session) (C02 AC7)"
  else
    if ! $RS generate --check >"$TMP/rulesync.log" 2>&1; then
      tail -n 15 "$TMP/rulesync.log" >&2
      fail "t16: '$RS generate --check' is not clean — the boards edit landed without its generated output, or a generated surface drifted (C02 AC7; log: $TMP/rulesync.log)"
    fi
    ok "t16: rulesync generate --check is clean and the generated boards copy carries the source's ordering sentence (C02 AC7)"
  fi
fi

# --- t17: the boards wording states the shipped ruling (C02 AC8) ---------------
if want t17; then
  python3 "$TMP/check-docs.py" boards-order "$BOARDS_PICKUP_SRC" "$BOARDS_KICKOFF_SRC" \
    || fail "t17: the boards skill's ordering wording does not state ruling A (C02 AC8 — reason above)"
  ok "t17: the pickup walk and the Follow-up Destination bullet state newest-at-the-head with no option-B tell, and the Inbox/Backlog non-intake law survives (C02 AC8)"
fi

# --- t18: the sibling suites hold over the doc change (C02 AC9) ----------------
if want t18; then
  for s in "$SURFACE_SUITE" "$TOOLS_SUITE" "$PROVISIONING_SUITE"; do
    run_suite "$s" "a docs-only chunk must be inert to these pins" >/dev/null \
      || fail "t18: $s is not green (C02 AC9; log tail above)"
  done
  run_suite "$CONTEXT_SUITE" \
    "known state: its t6 nests gate.sh, whose t14 plan-folder admit list has no cf-168 row, so the scope guard reads this ticket's own folder as a scope escape; that admit is not a C02 edit" >/dev/null \
    || fail "t18: $CONTEXT_SUITE is not green — either the known gate.sh t14 own-folder admit is still missing, or the docs change moved something it pins (C02 AC9; log tail above)"
  ok "t18: $SURFACE_SUITE, $TOOLS_SUITE, $PROVISIONING_SUITE and $CONTEXT_SUITE are all green — C02 is inert to the surface pins (C02 AC9)"
fi

# --- t19: C03's post-deploy checklist is written and runnable by the owner ----
if want t19; then
  python3 "$TMP/check-probe.py" checklist "$LIVE_PROBE" \
    || fail "t19: $LIVE_PROBE does not carry the arm verdict and a self-contained post-deploy checklist (C03 AC1 + AC7 — reason above)"
  ok "t19: live-probe.md records the tools/list verdict and the arm that ran, and its post-deploy checklist names every tool, the position=\"bottom\" opt-out, the race pair and the stamp-flip target (C03 AC1 + AC7)"
fi

# --- t20: C03's parked probe ids + per-trace-row verdicts ---------------------
if want t20; then
  python3 "$TMP/check-probe.py" evidence "$LIVE_PROBE" \
    || fail "t20: $LIVE_PROBE does not record the probe hygiene or the trace verdicts (C03 AC5 + AC6 + AC8 — reason above)"
  ok "t20: live-probe.md parks every probe id under the probe title with the Cancelled/Inbox and walk-list guard, records the structure reads, and carries a CONFIRMED/DIVERGED line per trace row (C03 AC5 + AC6 + AC8)"
fi


printf 'PASS: wekan-mcp create_card position checks (%d ok)\n' "$checks"
