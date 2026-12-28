#!/usr/bin/env bash
# wekan-mcp get_card_details contract (cf-106 C07, 2026/2026-11-cf-106-feat-
# coord-fixes).
#
# Pins chunks/C07.md AC1-AC2 + the doc half of AC5 for the single-card preload
# read: the tool exists and stays read-only, its response key set is EXACTLY
# the documented one (so a key can neither go missing nor sneak in), checklist
# items carry {title, finished}, dependency lines carry {to_id, type, color},
# the slug stack follows C01's newest-last rule through the ONE parser and is
# pinned in its RULED pair shape, and get_card + _slim_card stay byte-identical
# so existing consumers and the tools.sh shape pins do not churn.
#
# Statics + pure-helper exec only (the dependencies.sh convention): no server,
# no network. The live-fire legs stay USER-owned (the deployed :v87 build has
# neither this tool nor preload_board).
#
# AC trace: t1[AC1 existence + read-only + get_card untouched]
# t2[AC2 key-set + sub-shapes] t3[AC2 slug-stack wiring through the single
# parser + the ruled legacy/pairing shapes] t4[AC5 doc home: the CARD.yaml
# schema section — single home repo-wide + the full 17-field payload
# enumeration (t2 cross-parity) + the header-stamp/posture tokens + the tool
# row] t5[the fail-the-call ruling on the
# per-checklist items route — DECISIONS 2026-11-04 (C06 N1), inherited by C07]
# t6[cf-169 C01 AC4/AC5 statics: the comments-leg constants (50 keep-newest
# cap + 10 export-fan-out bound), the three routes (list, per-comment, the
# EXACT scoped-export query), the item whitelist, the block keys, the
# timestamps vocabulary, the /api/users ban, the webhookResponse/avatar leak
# ban] t7[cf-169 C01 AC4 offline-exec: the comments-block behavior arms —
# export-join happy path, list-route-stamps-win, per-comment and unavailable
# degrade arms, cap 60→50 newest, content-read fail-the-call, whitelist leak
# proof, empty thread, sort stability, modified_at nulls].
#
# cf-169 test round (2026-12-10, agent-test): the payload grows 16→17 keys
# with the comments block (plan Route + DECISIONS D2/D3), so t2's KEYS and
# t4's count literal re-pin to 17 — the ONLY key-set home (t4 reads the set
# out of t2's literal, so there is no parallel truth). Designed-red window,
# cf-168 cascade precedent: t2 is red until C01 lands the block (the shipped
# dict still answers 16 keys), t4's doc half stays red until C02 moves the
# SKILL.md enumeration, and t6/t7 are red until C01 (their synthetic-module
# controls already pass, proving the arms satisfiable and responsive). t1's
# sibling-tool ban grows the list_comments( arm (DECISIONS D8: compose at the
# route, never call the sibling tool); t5's offline transport learns the two
# new routes so the shipped fail-the-call legs keep reading.
#
# cf-106 C07 test round (2026-11-04, agent-test) — t3's OPEN leg is now closed
# by the coordinator's ruling (round 2): the stack carries a legacy bare value as
# its single entry, `current_session == sessions_stack[-1]` always, and an empty stack
# never sits under a non-empty current_session. t3 asserts the ruled value shapes
# (bare value, prose, stack + legacy line where the newest entry wins,
# unset/empty/blank as []), and the pair at the response level: both keys start
# as ([], None), every later value comes from a `_sessions*` parser, and both keys
# are parsed off the identical field expression. That last half is pinned
# statically on the AST — calling the tool needs a board, so the live-fire pair
# check stays user-owned (the parser-level half, which the tool delegates to in
# full, is asserted by running the real helpers). The checker now runs against
# fabricated copies too (raw current_session read, split field reads), so neither
# arm is vacuous; slug-stack.sh S1 pins the same ruling on the parsers themselves.
#
# Red posture (wave 3, 2026-11-05): t1-t5 are green against the shipped tree —
# the dev round landed the fail-the-call (a failed checklist-items route raises
# per the DECISIONS 2026-11-04 ruling, inherited from C06), so t5 pins a
# shipped behaviour, not a designed red: its executed half runs the tool offline
# and distinguishes a failed items read from a genuinely empty checklist, and
# its mechanism half bans the swallow shapes with a swallow-free /tmp copy as
# the green-side control and four fabricated degradations (swallow, or-empty,
# fold-to-empty guard, drop-the-checklist guard) plus the legal typed-guard
# spelling as the controls. Nothing here fails on a harness fault.
#
# Usage:
#   bash tests/wekan-mcp/card-details.sh          # t1..t7
#   bash tests/wekan-mcp/card-details.sh t2 t3    # subset
#   WEKAN_SERVER=<path> bash tests/wekan-mcp/card-details.sh t3   # exercise the
#       parser arms against a scratch copy of server.py (non-vacuity probe)
#   WEKAN_SERVER=<path> bash tests/wekan-mcp/card-details.sh t5   # run the
#       fail-the-call arms against a scratch copy (green-side probe)
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SERVER="${WEKAN_SERVER:-containers/wekan-mcp/wekan_mcp/server.py}"
SKILL="skills/wekan/wekan-mcp/SKILL.md"
SHAPES="skills/wekan/wekan-mcp/references/call-shapes.md"
PIN_BASE="${CF106_BASE:-$(git merge-base main HEAD)}"

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    lc=$(printf '%s' "$a" | tr 'A-Z' 'a-z')
    [[ "$lc" =~ ^t[1-7]$ ]] || fail "unknown check id '$a' (expected t1..t7)"
    WANT["$lc"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

[ -f "$SERVER" ] || fail "harness: $SERVER missing (repo layout fault, not a C07 red)"

TMP=$(mktemp -d /tmp/opencode/card-details-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

# --- t1: existence, read-only registration, get_card untouched -----------------
if want t1; then
  if ! python3 - "$SERVER" <<'PY'
import ast, sys
src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}
if "get_card_details" not in funcs:
    print("t1: get_card_details is not defined in server.py — cf-106 C07 has not landed the single-card preload read (designed red, not a harness fault)")
    sys.exit(1)
fn = funcs["get_card_details"]
kinds = []
for d in fn.decorator_list:
    if isinstance(d, ast.Attribute) and d.attr == "tool" and isinstance(d.value, ast.Name) and d.value.id == "mcp":
        kinds.append("mcp.tool")
    if isinstance(d, ast.Name) and d.id == "_write_tool":
        kinds.append("_write_tool")
if "_write_tool" in kinds or "mcp.tool" not in kinds:
    print(f"t1: get_card_details decorators {kinds or 'none'} — it must be a bare @mcp.tool read (a _write_tool registration would put a read into the write tier and drop it from the readonly list)")
    sys.exit(1)
argn = [a.arg for a in fn.args.args]
if argn != ["board_id", "card_id"]:
    print(f"t1: get_card_details args {argn}, want (board_id, card_id)"); sys.exit(1)
body = ast.get_source_segment(src, fn) or ""
write_verbs = [v for v in ('".post(', '".patch(', '".delete(', "requests.delete", "method=\"POST\"", "method=\"PATCH\"") if v in body]
if write_verbs:
    print(f"t1: get_card_details contains a write verb {write_verbs} — the tool is read-only (AC1)")
    sys.exit(1)
if "list_checklists" in body or "get_checklist(" in body or "list_comments(" in body:
    print("t1: get_card_details fans out through other TOOLS — compose from the client/routes, not by calling sibling tools (the MCP-facing contract; the list_comments( arm is the cf-169 D8 composition law: the comments leg rides _wekan.get at the route, never the tool)")
    sys.exit(1)
print("ok")
PY
  then fail "t1[cf-106 C07 AC1]: the get_card_details existence/read-only contract is not satisfied (reason above)"; fi
  # get_card + _slim_card byte-identical to the plan base: extract the two
  # source segments from both revisions and compare them.
  if ! python3 - "$SERVER" "$PIN_BASE" <<'PY'
import ast, subprocess, sys
path, base = sys.argv[1], sys.argv[2]
cur = open(path).read()
try:
    old = subprocess.run(["git", "show", f"{base}:{path}"], capture_output=True, text=True, check=True).stdout
except subprocess.CalledProcessError:
    print(f"t1: base ref {base} has no {path} — cannot pin the byte-unchanged contract (harness: set CF106_BASE)")
    sys.exit(1)
def segs(text):
    tree = ast.parse(text)
    return {n.name: ast.get_source_segment(text, n) for n in tree.body
            if isinstance(n, ast.FunctionDef) and n.name in ("get_card", "_slim_card")}
c, o = segs(cur), segs(old)
if "get_card" not in c or "get_card" not in o or c["get_card"] != o["get_card"]:
    print(f"t1: get_card is not byte-identical to {base} — C07 is additive: get_card stays byte-identical so existing consumers and the tools.sh shape pins do not churn")
    sys.exit(1)
if "_slim_card" not in c or "_slim_card" not in o:
    print("t1: _slim_card disappeared from one side of the diff (base vs HEAD) — the projection has to stay")
    sys.exit(1)
import difflib
ops = difflib.SequenceMatcher(a=o["_slim_card"].splitlines(), b=c["_slim_card"].splitlines()).get_opcodes()
adds = [(i1, i2, j1, j2) for tag, i1, i2, j1, j2 in ops if tag == "insert"]
if any(tag != "equal" and tag != "insert" for tag, *_ in ops) or len(adds) != 1 or adds[0][3] != adds[0][2] + 1 or c["_slim_card"].splitlines()[adds[0][2]].strip() != '"modified_at": c.get("modifiedAt"),':
    print(f"t1: _slim_card diff vs {base} is not exactly the one additive modified_at line (AD-504 C01 T2/T3 re-pin) — got opcodes {ops}")
    sys.exit(1)
print("ok")
PY
  then fail "t1[cf-106 C07 AC1 + AD-504 C01 T3]: get_card is not byte-identical to $PIN_BASE or _slim_card diff is not exactly the one additive modified_at line (reason above)"; fi
  ok "t1[cf-106 C07 AC1 + AD-504 C01 T3]: get_card_details exists as a bare @mcp.tool read with (board_id, card_id), no write verb, no sibling-tool fan-out, get_card byte-unchanged and _slim_card diff is exactly the one additive modified_at line"
fi

# --- t2: the response key set, EXACT -------------------------------------------
if want t2; then
  if ! python3 - "$SERVER" <<'PY'
import ast, sys
KEYS = {"id", "card_number", "title", "description", "list_id", "swimlane_id",
        "archived", "sort", "parent_id", "label_ids", "labels", "custom_fields",
        "sessions_stack", "current_session", "checklists", "dependencies", "comments"}
src = open(sys.argv[1]).read()
tree = ast.parse(src)
fn = next((n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == "get_card_details"), None)
if fn is None:
    print("t2: get_card_details is not defined yet — the documented response cannot be checked (designed red before C07 dev)")
    sys.exit(1)
card = None
for n in ast.walk(fn):
    if isinstance(n, ast.Dict):
        ks = {k.value for k in n.keys if isinstance(k, ast.Constant) and isinstance(k.value, str)}
        if len(ks & KEYS) >= 10:
            card = ks
            break
if card is None:
    print("t2: no response dict literal carrying the documented card keys — the tool returns something else (or builds its payload outside a literal the suite can read)")
    sys.exit(1)
missing, extra = sorted(KEYS - card), sorted(card - KEYS)
if missing or extra:
    print(f"t2: response key set drift — missing {missing}, unexpected {extra}; the documented set is EXACT ({sorted(KEYS)})")
    sys.exit(1)
items = []
for n in ast.walk(fn):
    if isinstance(n, ast.Dict):
        ks = {k.value for k in n.keys if isinstance(k, ast.Constant) and isinstance(k.value, str)}
        if ks >= {"title", "finished"} and ks - {"title", "finished"} == set():
            items.append(ks)
if not items:
    print("t2: no checklist-item projection with EXACTLY {title, finished} — item titles are the point of the read (get_checklist proves they are readable)")
    sys.exit(1)
deps = None
for n in ast.walk(fn):
    if isinstance(n, ast.Dict):
        ks = {k.value for k in n.keys if isinstance(k, ast.Constant) and isinstance(k.value, str)}
        if ks >= {"to_id", "type", "color"}:
            deps = ks
if deps is None:
    print("t2: no dependency-line projection carrying {to_id, type, color} — the card's own dependency lines are part of the block")
    sys.exit(1)
if deps - {"to_id", "type", "color"}:
    print(f"t2: dependency projection carries extra keys {sorted(deps)} — want EXACTLY to_id/type/color")
    sys.exit(1)
print("ok")
PY
  then fail "t2[cf-106 C07 AC2]: the get_card_details response shape contract is not satisfied (reason above)"; fi
  ok "t2[cf-106 C07 AC2 + cf-169 C01]: the response key set is EXACTLY the documented seventeen (the 16 + the comments block), checklist items project to {title, finished}, dependency lines to {to_id, type, color}"
fi

# --- t3: the slug stack rides C01's single parser, newest last ------------------
# Shipped as a file so the fabricated control copies run the SAME arms as the
# live module (the create-list.sh check-registration.py discipline).
cat >"$TMP/read-shape.py" <<'PY'
import ast, sys, typing

src = open(sys.argv[1]).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}
fn = funcs.get("get_card_details")
if fn is None:
    print("t3: get_card_details is not defined yet (designed red before C07 dev)")
    sys.exit(1)
body = ast.get_source_segment(src, fn) or ""
if "sessions_stack" not in body or "current_session" not in body:
    print("t3: get_card_details does not emit sessions_stack + current_session — the C01 stack is what lets the run read the current slug without a second round-trip")
    sys.exit(1)
delegates = [ast.unparse(n) for n in ast.walk(fn)
             if isinstance(n, ast.Call) and isinstance(n.func, ast.Name) and n.func.id.startswith("_sessions")]
if not delegates:
    print("t3: get_card_details parses the combined slug value inline — C01's Notes forbid a second parser; the module-level _sessions* helper is the single authority")
    sys.exit(1)
# Behavioural half: exec ALL module-level _sessions* defs into ONE namespace, not one
# helper per namespace. The isolated shape (one exec per function) NameErrors on a
# helper that delegates to its sibling, so it silently FORCES the two-walk shape
# and penalises the cf-96 single-implementation law the same ticket invokes; the
# shared namespace is shape-neutral — green whether the scalar helper has its own
# line-walk or delegates to the stack parser.
parsers = [n for n in tree.body if isinstance(n, ast.FunctionDef)
           and n.name.startswith("_sessions")]
if not parsers:
    print("t3: no module-level _sessions* parser carrying the [<slug>](<link>) scan exists to reuse")
    sys.exit(1)
ns = {"Optional": typing.Optional}
for n in parsers:
    try:
        exec(ast.get_source_segment(src, n), ns)
    except Exception as exc:  # a helper that cannot run offline is a harness fact, not a contract pass
        print(f"t3: helper {n.name} could not be defined offline ({exc})")
        sys.exit(1)
stack_name = next((n.name for n in parsers
                   if isinstance(ns[n.name]("[old](u1)\n[new](u2)"), (list, tuple))), None)
if stack_name is None:
    print("t3: no _sessions* helper returns the ordered stack (a list) — sessions_stack needs a list-valued parser; the single-value helper stays for current_session")
    sys.exit(1)
stack = ns[stack_name]
single_names = [n.name for n in parsers if n.name != stack_name
                and not isinstance(ns[n.name]("[only](u)"), (list, tuple))]
if not single_names:
    print("t3: no scalar _sessions* helper resolves the current slug — current_session must ride the same authority, not an inline read")
    sys.exit(1)

# The ruled value shapes (coord ruling, cf-106 C07 round 2): a value with no
# bracket pair is a ONE-entry stack of itself, a bare line inside a bracketed
# stack is not an entry, and only a missing/blank value is the empty stack.
SHAPES = [("[old](u1)\n[new](u2)", ["old", "new"]),
          ("[a](u1)\n[b](u2)\n[c](u3)", ["a", "b", "c"]),
          ("cf-1-x", ["cf-1-x"]),
          ("just prose, no brackets", ["just prose, no brackets"]),
          ("cf-1-x\n", ["cf-1-x"]),
          ("[a](u1)\n[b](u2)\nlegacy-bare-line", ["a", "b"]),
          ("legacy-bare\n[a](u1)", ["a"]),
          ("[a](u1)\nnotes without brackets", ["a"]),
          ("[old](u1)\n[old](u2)", ["old", "old"]),
          (None, []), ("", []), ("   \n \n", [])]
for value, want in SHAPES:
    got = list(stack(value))
    if got != want:
        print(f"t3: {stack_name}({value!r}) -> {got}, want {want} — the ruled stack shape (C01 AC3 newest-LAST + the cf-106 C07 legacy ruling)")
        sys.exit(1)

# No-drift arm, now in its ruled form: for EVERY value the current slug equals
# the stack's last entry, and an empty stack never sits under a non-empty
# current_session. The pre-ruling shape (bare legacy value: stack [], current_session
# non-empty) reddens here, as does any pair that drifts.
for value in [v for v, _ in SHAPES] + ["[only](u)", "[a](u1)\n", "[bad(unclosed", "  ", "\n"]:
    entries = list(stack(value))
    for name in single_names:
        got = ns[name](value)
        if got != (entries[-1] if entries else None):
            print(f"t3: {name}({value!r}) -> {got!r} but {stack_name} -> {entries} — current_session and sessions_stack disagree on the newest entry (C01 AC3 + the cf-106 C07 ruling)")
            sys.exit(1)
        if not entries and got is not None:
            print(f"t3: {name}({value!r}) -> {got!r} over an empty sessions_stack — a card never reports a current slug with no stack behind it (ruled cf-106 C07)")
            sys.exit(1)

# Response-level half of the same ruling, pinned on get_card_details' own
# assignments: the pair starts together ([], None), every later value of it comes
# from a _sessions* parser (never a raw field read), and both keys are parsed from
# the identical expression so they cannot describe two different reads.
assigned = {}
sites = []
for n in ast.walk(fn):
    if isinstance(n, ast.Assign):
        pairs = [(t, n.value) for t in n.targets]
    elif isinstance(n, ast.AnnAssign):
        pairs = [(n.target, n.value)]
    else:
        continue
    for t, v in pairs:
        if isinstance(t, ast.Name) and t.id in ("sessions_stack", "current_session") and v is not None:
            sites.append((n.lineno, t.id, v))
for _, key, value in sorted(sites, key=lambda s: s[0]):
    assigned.setdefault(key, []).append(value)
for key, shape in (("sessions_stack", "an empty list"), ("current_session", "None")):
    vals = assigned.get(key) or []
    if not vals:
        print(f"t3: get_card_details never assigns {key} — the response pair is not built here")
        sys.exit(1)
    first = vals[0]
    starts_empty = (key == "sessions_stack" and isinstance(first, ast.List) and not first.elts) or \
                   (key == "current_session" and isinstance(first, ast.Constant) and first.value is None)
    if not starts_empty:
        print(f"t3: {key} is first assigned {ast.unparse(first)} instead of {shape} — an unset slug field must yield the pair ([], None), never a half-populated response (ruled cf-106 C07)")
        sys.exit(1)
    for v in vals[1:]:
        if not (isinstance(v, ast.Call) and isinstance(v.func, ast.Name) and v.func.id.startswith("_sessions")):
            print(f"t3: {key} is assigned {ast.unparse(v)} — each side of the pair must come from a _sessions* parser, never a raw read of the field value (C01 single authority)")
            sys.exit(1)
reads = {key: {ast.unparse(v.args[0]) for v in assigned[key] if isinstance(v, ast.Call) and v.args}
         for key in ("sessions_stack", "current_session")}
if reads["sessions_stack"] and reads["current_session"] and reads["sessions_stack"] != reads["current_session"]:
    print(f"t3: the pair is parsed from different values — sessions_stack reads {sorted(reads['sessions_stack'])}, "
          f"current_session reads {sorted(reads['current_session'])}; the two keys can then describe different fields (ruled cf-106 C07)")
    sys.exit(1)
print("ok")
PY

if want t3; then
  if ! python3 "$TMP/read-shape.py" "$SERVER" >"$TMP/live.out" 2>&1; then
    cat "$TMP/live.out" >&2
    fail "t3[cf-106 C07 AC2]: the slug-stack wiring contract is not satisfied (reason above)"
  fi

  # Controls on the same checker: current_session taken raw off the field, and the
  # two keys parsed off different expressions. Both are the shapes the ruling
  # forbids; each must redden, and by its own arm.
  ctl_red() {  # $1 = control name, $2 = needle naming the arm that must bite
    if python3 "$TMP/read-shape.py" "$TMP/m-$1.py" >"$TMP/m-$1.out" 2>&1; then
      fail "t3[cf-106 C07 AC2]: control '$1' passes the checker — that arm no longer bites (non-vacuity)"
    fi
    if ! grep -qF -- "$2" "$TMP/m-$1.out"; then
      fail "t3[cf-106 C07 AC2]: control '$1' was caught by the wrong arm: $(head -1 "$TMP/m-$1.out")"
    fi
  }
  grep -qF -- 'current_session = _sessions_from_combined_value(entry.get("value"))' "$SERVER" \
    || fail "t3[AC2]: harness — the current_session parse line is not where the control builder expects it in $SERVER"
  sed "s|current_session = _sessions_from_combined_value(entry.get(\"value\"))|current_session = entry.get(\"value\")|" \
    "$SERVER" >"$TMP/m-raw-current.py"
  sed "s|current_session = _sessions_from_combined_value(entry.get(\"value\"))|current_session = _sessions_from_combined_value(card.get(\"title\"))|" \
    "$SERVER" >"$TMP/m-split-read.py"
  if cmp -s "$SERVER" "$TMP/m-raw-current.py"; then
    fail "t3[AC2]: the raw-read control copy is identical to $SERVER (harness fault)"
  fi
  if cmp -s "$SERVER" "$TMP/m-split-read.py"; then
    fail "t3[AC2]: the split-read control copy is identical to $SERVER (harness fault)"
  fi
  ctl_red raw-current "raw read"
  ctl_red split-read "different values"

  ok "t3[cf-106 C07 AC2]: sessions_stack/current_session are emitted through the single module-level parser, that parser yields the C01 newest-last stack in the ruled shapes (legacy bare value = one-entry stack, stack+legacy line = newest wins, unset/empty/blank = []), every value of the pair comes from a _sessions* parser on one shared read of the field with ([], None) as its unset shape, and two fabricated copies (raw current_session read, split reads) each reddening the intended arm"
fi

# --- t4: the doc home — the CARD.yaml schema section + the tool row --------
# cf-140 C05 RE-POINT (lineage: cf-106 C07 AC5 single-home; cf-140 C04
# producer-retired note): the section BODY's delivery framing is replaced by
# the normative CARD.yaml schema — a YAML rendering of the get_card_details
# payload (the claim-answer delivery leg is retired; the tool + payload
# contract remain, and the schema section is now the single normative home).
# The purpose is unchanged: doc-parity between the schema section and the
# tool's payload contract — the 17-field enumeration is read out of t2's own
# KEYS literal (one source, two consumers, so the two cannot drift). The
# "exactly one home" half stays repo-wide (round 2 N6): a second file that
# owns a section carrying the full field enumeration — a second prose schema
# a later round would read as normative — reddens here, the same shape as
# skill-surface.sh t3's grep-rlF sole-home arm. The tool-name and
# call-shapes-row pins stay (the tool surface is the surviving contract).
# Negative controls: a fabricated second home reddens the scan; a section
# dropping one payload field (swimlane_id) must redden the field check
# (the drift control); a full fabrication must pass (satisfiable).
# DESIGNED RED for the cf-169 window (plan cascade note): the shipped tool
# answers 17 keys from C01 on, but the SKILL.md enumeration follows only with
# C02's docs leg, so this arm reads red between the two landings by design.
if want t4; then
  [ -f "$SKILL" ] || fail "t4[cf-106 C07 AC5]: $SKILL missing — the card schema has exactly one doc home and it is this file"
  cat >"$TMP/t4schema.py" <<'PY'
import re, sys
# $1 = mode (check|keys), $2 = file (check) — the key set is read out of this
# suite's own source: t2's KEYS literal is the one cross-parity source.
def keys():
    m = re.search(r"KEYS = \{([^}]*)\}", open("tests/wekan-mcp/card-details.sh").read(), re.S)
    if not m:
        print("t4: card-details.sh t2's KEYS literal not found (the cross-parity source moved — report, do not blame dev)")
        sys.exit(3)
    ks = re.findall(r'"([^"]+)"', m.group(1))
    if len(ks) != 17:
        print(f"t4: t2's documented key set is {len(ks)} names, want the 17 (the cross-parity source itself drifted)")
        sys.exit(3)
    return ks
def section(path):
    for p in re.split(r"(?m)^#{2,3}[^#\n]", open(path).read()):
        if all(re.search(r"\b" + re.escape(k) + r"\b", p) for k in keys()):
            return p
    return None
if sys.argv[1] == "keys":
    print(" ".join(keys())); sys.exit(0)
path = sys.argv[2]
body = section(path)
if body is None:
    print(f"t4: {path}: no section carries the full 17-field enumeration — the CARD.yaml schema section is missing (or a field list was dropped)")
    sys.exit(1)
for tok, why in [("get_card_details", "the payload provenance — the dump renders the tool's payload"),
                ("CARD.yaml", "the dump file name"),
                ("collected", "the mandatory snapshot stamp (collected: <localIso>, from get_card_details via <writer>)"),
                ("freeze", "the 'snapshot, never a freeze' posture"),
                # AD-296 C14: the CARD.yaml schema gains an `attachments:` block
                # of NAMES (never content — the file stays a card snapshot, not
                # a file store) beside the Sessions stack.
                # The COLON form is load-bearing: the export-scope prose already
                # says `attachments=false`, and only the block key `attachments:`
                # is the C14 NAMES block.
                ("attachments:", "the C14 attachments NAMES block (names, never content — the colon form, not the export-scope equals form)")]:
    if tok.lower() not in body.lower():
        print(f"t4: {path}: the schema section lost {why} ({tok})")
        sys.exit(1)
PY
    # Pin-defect class (cf-140 C05, DECISIONS 2026-11-25): the UNSATISFIABLE pin
  # — the sixth variant, the dangerous mirror of this ticket’s four inert
  # pins. The first draft checked `tok not in body.lower()` with the token
  # never lowercased, so NO document could ever satisfy the arm (a
  # "CARD.yaml" literal never matches a lowercased body). Root cause shared
  # with the inert class: a pin landed without proving both directions. This
  # arm therefore carries both proofs: it must pass on the landed tree AND
  # red on a fabricated violation (the controls below); any re-pin keeps
  # both.
python3 "$TMP/t4schema.py" check "$SKILL" || fail "t4[cf-106 C07 AC5 + cf-140 C05]: the CARD.yaml schema section pin (t2 cross-parity field set + header-stamp + posture tokens) is broken — the section is landed, so a drift here is real (reason above)"
  # Non-vacuity (a): the repo-wide sole-home scan over a tree carrying a
  # second full-enumeration home must find two — a scan that silently matches
  # nothing is the failure mode of every sole-home pin.
  home_scan() {  # $1 = tree root; prints the files owning a full-enumeration section
    local f
    for f in $(grep -rl "swimlane_id" --include='*.md' --exclude-dir=.git --exclude-dir=node_modules "$1" 2>/dev/null || true); do
      python3 "$TMP/t4schema.py" check "$f" >/dev/null 2>&1 && printf '%s\n' "$f"
    done
    return 0  # a last-candidate check miss is data (the count), not a fatal status — under set -e an unguarded `homes=$(home_scan .)` on a zero-match scan would abort the suite with no fail line (the silent-abort variant of the unsatisfiable-pin defect, cf-140 C05 defect 3)
  }
  mkdir -p "$TMP/t4tree/skills/wekan/wekan-mcp"
  k=$(python3 "$TMP/t4schema.py" keys)
  # The C14 attachments token joins the fabricated homes too — the control
  # exercises the sole-home scan, not the token leg (each fixture must satisfy
  # the whole check for the scan to count it).
  { printf '## CARD.yaml schema\n\n'; for x in $k; do printf '%s: x\n' "$x"; done; printf 'get_card_details CARD.yaml collected: stamp freeze attachments: names-only\n'; } >"$TMP/t4tree/skills/wekan/wekan-mcp/SKILL.md"
  { printf '### Card dump (CARD.yaml)\n\n'; for x in $k; do printf '%s: y\n' "$x"; done; printf 'get_card_details CARD.yaml collected: stamp freeze attachments: names-only\n'; } >"$TMP/t4tree/dup-home.md"
  [ "$(home_scan "$TMP/t4tree" | grep -c . || true)" -eq 2 ] \
    || fail "t4[cf-106 C07 AC5]: NEGATIVE CONTROL FAILED — the sole-home scan misses a fabricated second home (the repo-wide arm is decoration)"
  # Non-vacuity (b): a section dropping one payload field must redden the field
  # check (the drift control — a schema section that drops a payload field
  # must redden it); a full fabrication must pass (satisfiable).
  { printf '## CARD.yaml schema\n\n'; for x in $k; do [ "$x" = "swimlane_id" ] || printf '%s: x\n' "$x"; done; printf 'get_card_details CARD.yaml collected: stamp freeze\n'; } >"$TMP/t4-drop.md"
  python3 "$TMP/t4schema.py" check "$TMP/t4-drop.md" >/dev/null 2>&1 \
    && fail "t4[cf-140 C05]: NEGATIVE CONTROL FAILED — a section missing one payload field (swimlane_id) passed the field check (the pin is decoration)"
  { printf '## CARD.yaml schema\n\n'; for x in $k; do printf '%s: x\n' "$x"; done; printf 'get_card_details CARD.yaml collected: stamp freeze attachments: names-only\n'; } >"$TMP/t4-full.md"
  python3 "$TMP/t4schema.py" check "$TMP/t4-full.md" >/dev/null 2>&1 \
    || fail "t4[cf-140 C05]: NEGATIVE CONTROL FAILED — a full fabrication failed the field check (the pin is unsatisfiable)"
  # The repo-wide single-home scan on the live tree: exactly one home, and it
  # is this file (the heading is NOT pinned — the section is content-pinned,
  # so a legitimate rename cannot red this arm).
  homes=$(home_scan .)
  if [ "$(printf '%s\n' "$homes" | grep -c . || true)" -ne 1 ] || [ "$(printf '%s\n' "$homes" | head -1)" != "./$SKILL" ]; then
    fail "t4[cf-106 C07 AC5]: files owning a full 17-field enumeration section repo-wide: $(printf '%s ' $homes) — AC5 wants exactly one, and it is $SKILL (a second prose home is a second schema the schema section can drift from)"
  fi
  if ! python3 - "$SKILL" "$SHAPES" <<'PY'
import re, sys
skill, shapes = sys.argv[1], sys.argv[2]
text = open(skill).read()
if "get_card_details" not in text:
    print("skills/wekan/wekan-mcp/SKILL.md never names get_card_details — the tool surface and the schema live in this file")
    sys.exit(1)
row = [l for l in open(shapes).read().splitlines() if "get_card_details" in l]
if not row:
    print("skills/wekan/wekan-mcp/references/call-shapes.md has no get_card_details row (the stamped call-shapes ledger is the caller's contract)")
    sys.exit(1)
if re.search(r"L\d+", row[0]):
    print("the get_card_details call-shape row carries a line-number reference — the ledger pins signatures, not line numbers")
    sys.exit(1)
print("ok")
PY
  then fail "t4[cf-106 C07 AC5]: the tool-row contract is not satisfied (reason above)"; fi
  ok "t4[cf-106 C07 AC5 + cf-140 C05]: $SKILL owns the only full-enumeration CARD.yaml schema section repo-wide (a fabricated second home reddens the scan; a field-dropped fabrication reddens; a full fabrication passes), the section carries the full 17-field payload enumeration (t2 cross-parity) + header-stamp + posture tokens, and call-shapes.md carries a stamped line-number-free get_card_details row"
fi

# --- t5: a failed checklist-items route fails the call (round 2 N4) -----------
# The C06 N1 ruling (DECISIONS 2026-11-04), which C07 inherits: an empty section
# must never stand in for a failed read. The hazard here is per-checklist — a
# card whose items route errors answers `items: []`, byte-identical to a
# checklist with no items, so the plugin appends a block that misstates the
# card's checklist state and its degrade arm (which can only fire on a call that
# ACTUALLY fails) never runs. Two halves, no server and no network:
#   (a) executed — get_card_details runs offline (module-level defs exec'd into
#       one shared namespace, the transport faked at the route level, the
#       receiver derived from the tool's own /api/ calls): a raising items route
#       must not answer the payload a genuinely empty checklist answers;
#   (b) mechanism — the swallow shapes are banned on the AST, with fabricated
#       sources on BOTH sides (the fixed real file must pass, each degraded shape
#       must redden its own arm), so the pin is satisfiable and responsive
#       without dictating the fix's spelling.
if want t5; then
  cat >"$TMP/fail-call.py" <<'PYEOF'
import ast, re, sys

path = sys.argv[1]
src = open(path).read()
tree = ast.parse(src)
fn = next((n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == "get_card_details"), None)
if fn is None:
    print("get_card_details is not defined in " + path + " (designed red before C07 dev, not a harness fault)")
    sys.exit(1)

ITEMS = re.compile(r"checklists/\{")
bad = []
items_calls = [n for n in ast.walk(fn) if isinstance(n, ast.Call) and ITEMS.search(ast.unparse(n))]
if not items_calls:
    bad.append("no per-checklist items-route call in get_card_details — the pin cannot see how items are read, so the failed-read contract cannot be checked")

parents = {}
for n in ast.walk(fn):
    for c in ast.iter_child_nodes(n):
        parents[c] = n

def handlers_around(call):
    out, node = [], parents.get(call)
    while node is not None and node is not fn:
        if isinstance(node, ast.Try):
            out.extend(node.handlers)
        node = parents.get(node)
    return out

def emptyish(e):
    if isinstance(e, ast.Dict):
        return not e.keys
    if isinstance(e, (ast.List, ast.Tuple, ast.Set)):
        return not e.elts
    return isinstance(e, ast.Constant) and e.value in (None, "")

for call in items_calls:
    for h in handlers_around(call):
        rethrows = [r for r in ast.walk(h) if isinstance(r, ast.Raise)]
        if not rethrows:
            bad.append(f"the items route sits in a try/except whose handler never raises ({ast.unparse(h).splitlines()[0][:80]} …) — a failed items read becomes items: [], byte-identical to a checklist with no items; the call must fail so the caller's degrade arm can see it (cf-106 C06 N1 ruling, inherited by C07)")

for n in ast.walk(fn):
    if not isinstance(n, (ast.Assign, ast.AnnAssign)) or n.value is None:
        continue
    v = n.value
    if isinstance(v, ast.BoolOp) and isinstance(v.op, ast.Or) \
            and any(isinstance(x, ast.Call) and ITEMS.search(ast.unparse(x)) for x in v.values) \
            and any(emptyish(x) for x in v.values[1:]):
        tgt = ast.unparse(n.targets[0]) if isinstance(n, ast.Assign) else ast.unparse(n.target)
        bad.append(f"the items-route answer falls back to an empty container (`{tgt} = … or {{}}`) — a bodyless answer becomes items: [], the same silent-empty ≡ no-items hazard the swallow has (cf-106 C07 N4)")

items_targets = set()
for n in ast.walk(fn):
    if isinstance(n, (ast.Assign, ast.AnnAssign)) and n.value is not None and ITEMS.search(ast.unparse(n.value)):
        for t in (n.targets if isinstance(n, ast.Assign) else [n.target]):
            if isinstance(t, ast.Name):
                items_targets.add(t.id)

for n in ast.walk(fn):
    if not isinstance(n, ast.If):
        continue
    test = ast.unparse(n.test)
    if not any(name in test for name in items_targets):
        continue
    for st in n.body:
        # Only Assign/AnnAssign carry a target; a Raise here is the house
        # fail-the-call spelling (isinstance check + raise) and must stay legal,
        # so the other statement shapes get no target instead of a crash (R3-M1).
        if isinstance(st, ast.Assign):
            tgt, val = list(st.targets), st.value
        elif isinstance(st, ast.AnnAssign):
            tgt, val = [st.target], st.value
        else:
            tgt, val = [], None
        if val is not None and emptyish(val) \
                and any(isinstance(t, ast.Name) and t.id in items_targets for t in tgt):
            bad.append(f"the items-route answer is folded to an empty container by a guard ({test}) — a malformed or bodyless answer becomes items: [], the same silent-empty ≡ no-items hazard the swallow has (cf-106 C07 N4)")
        if isinstance(st, ast.Continue):
            bad.append(f"a guard on the items-route answer ({test}) drops the checklist from the block — a checklist the card carries but could not read then reads as a card without that checklist (cf-106 C07 N4)")

doc = ast.get_docstring(fn) or ""
OUTCOME = ("keeps", "stays", "continues", "ignored", "skips", "yields", "answers",
           "returns", "becomes", "degrad", "swallow", "left empty")
for sentence in re.split(r"(?<=[.;!?])\s+", doc):
    low = sentence.lower()
    if "item" in low and any(w in low for w in ("fail", "error", "unreadable", "unreachable")) \
            and any(w in low for w in OUTCOME) and any(w in low for w in ("empty", "no items", "none")):
        bad.append(f"the docstring promises a silent empty for a failed items route ({sentence.strip()[:120]!r}) — the documented behaviour is that the call fails; a caller cannot degrade on an answer that claims success (cf-106 C07 N4)")

if bad:
    print("; ".join(bad))
    sys.exit(1)
PYEOF

  cat >"$TMP/fix-copy.py" <<'PYEOF'
# Fabricate the green side from the real file: drop the items-route try/except
# and correct the docstring sentence that promises the swallow. If this copy
# cannot be fabricated, or the checker still rejects it, the pin is unsatisfiable.
import ast, re, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
ITEMS = re.compile(r"checklists/\{")

def has_items(node):
    return any(isinstance(c, ast.Call) and ITEMS.search(ast.unparse(c)) for c in ast.walk(node))


def emptyish(e):
    if isinstance(e, ast.Dict):
        return not e.keys
    if isinstance(e, (ast.List, ast.Tuple, ast.Set)):
        return not e.elts
    return isinstance(e, ast.Constant) and e.value in (None, "")

def strip(node):
    for field, value in ast.iter_fields(node):
        if isinstance(value, list):
            new = []
            for item in value:
                if isinstance(item, ast.Try) and has_items(item):
                    new.extend(item.body)
                else:
                    new.append(item)
                    strip(item)
            setattr(node, field, new)
        elif isinstance(value, ast.AST):
            strip(value)

strip(tree)
for n in ast.walk(tree):
    if isinstance(n, (ast.Assign, ast.AnnAssign)) and isinstance(n.value, ast.BoolOp) \
            and isinstance(n.value.op, ast.Or):
        calls = [x for x in n.value.values if isinstance(x, ast.Call) and ITEMS.search(ast.unparse(x))]
        if len(calls) == 1 and any(emptyish(x) for x in n.value.values if x is not calls[0]):
            n.value = calls[0]
fixed = 0
for n in ast.walk(tree):
    if isinstance(n, ast.Constant) and isinstance(n.value, str) and "items route fails" in n.value:
        n.value = re.sub(r"One checklist whose\s+items route fails[^.]*\.",
                         "A checklist whose items route fails fails the call: an empty item list\n    always means the checklist genuinely has no items.",
                         n.value)
        fixed += 1
ast.fix_missing_locations(tree)
open(sys.argv[2], "w").write(ast.unparse(tree))
if not fixed:
    print("fix-copy: no docstring sentence claiming the items-route swallow — nothing to fix on the doc side")
PYEOF

  # (a) the executed distinction, on the real file and on the fixed copy.
  cat >"$TMP/fail-call-exec.py" <<'PYEOF'
import ast, builtins, re, sys, types, typing

path = sys.argv[1]
src = open(path).read()
tree = ast.parse(src)


class WekanError(Exception):
    pass


class AnyLog:
    def __getattr__(self, _name):
        return lambda *a, **k: None


class FakeMCP:
    def tool(self, fn=None, *a, **k):
        return fn if callable(fn) else (lambda f: f)


ns = {"__name__": "wekan_mcp_offline", "WekanError": WekanError, "log": AnyLog(),
      "mcp": FakeMCP(), "_write_tool": lambda fn: fn, "Optional": typing.Optional}
skipped, invoked = [], []


class Stub:
    def __init__(self, name):
        self.name = name

    def __call__(self, *a, **k):
        if TRACK["on"]:
            invoked.append(self.name)
        return []

    def __getattr__(self, attr):
        if TRACK["on"]:
            invoked.append(f"{self.name}.{attr}")
        return Stub(f"{self.name}.{attr}")


TRACK = {"on": False}

for node in tree.body:
    if isinstance(node, (ast.Import, ast.ImportFrom)):
        try:
            exec(ast.get_source_segment(src, node), ns)
        except Exception:  # the mcp/fastmcp deps are not installed in a pipeline session
            for alias in node.names:
                ns.setdefault(alias.asname or alias.name.split(".")[0], Stub(alias.name))
        continue
    if isinstance(node, (ast.Try, ast.If, ast.With, ast.For, ast.While, ast.Expr, ast.Match,
                         ast.FunctionDef, ast.AsyncFunctionDef)):
        continue  # module side effects: startup validation, __main__; defs come next
    try:
        exec(ast.get_source_segment(src, node), ns)
    except Exception as exc:
        skipped.append(f"{type(node).__name__}: {exc}")

# Registration is not what this leg pins, and the installed mcp stack is not
# available here: every tool def is exec'd against a decorator-neutral namespace.
ns["mcp"] = FakeMCP()
ns["_write_tool"] = lambda fn: fn
for node in tree.body:
    if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
        try:
            exec(ast.get_source_segment(src, node), ns)
        except Exception as exc:
            skipped.append(f"{node.name}: {exc}")

tool = ns.get("get_card_details")
if not callable(tool):
    print(f"t5: get_card_details could not be defined offline ({'; '.join(skipped) or 'unknown reason'})")
    sys.exit(1)

target = next(n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == "get_card_details")


class FakeTransport:
    mode = "raise"

    def __init__(self):
        self.seen = []

    def get(self, route, *a, **k):
        self.seen.append(route)
        if route.endswith("/checklists"):
            return [{"_id": "cl-1", "title": "Lifecycle"}]
        if re.search(r"/checklists/[^/]+$", route):
            if self.mode == "raise":
                raise WekanError("checklist items route answered 500")
            return {"_id": "cl-1", "title": "Lifecycle", "items": []}
        if route.endswith("/custom-fields"):
            return []
        # cf-169 routes: the comments block legs must not make the shipped
        # checklist fail-the-call arms unreadable once C01 lands — an empty
        # thread and a clean scoped export are the benign answers here
        # (t7 owns the comments behavior itself).
        if route.endswith("/comments"):
            return []
        if "/export?" in route:
            return {"comments": [], "users": []}
        if re.search(r"/comments/[^/]+$", route):
            return {"_id": route.rsplit("/", 1)[-1]}
        if re.search(r"/boards/[^/]+$", route):
            return {"_id": "B1", "labels": []}
        if "/api/cards/" in route:
            return {"_id": "C1", "cardNumber": 7, "title": "a card", "listId": "L1",
                    "archived": False, "sort": 10, "labelIds": [], "customFields": [],
                    "cardDependencies": []}
        raise AssertionError(f"offline transport has no answer for {route}")


transport = FakeTransport()
receivers = {n.func.value.id for n in ast.walk(target)
             if isinstance(n, ast.Call) and isinstance(n.func, ast.Attribute)
             and isinstance(n.func.value, ast.Name)
             and any("/api/" in ast.unparse(a) for a in n.args)}
if not receivers:
    print("t5: get_card_details makes no /api/ request through a plain name — the offline transport fake cannot attach (harness)")
    sys.exit(2)
for name in receivers:
    ns[name] = transport

for n in ast.walk(target):
    if isinstance(n, ast.Name) and isinstance(n.ctx, ast.Load) \
            and n.id not in ns and not hasattr(builtins, n.id):
        ns[n.id] = Stub(n.id)


def run(mode):
    transport.mode = mode
    try:
        return "ok", tool("B1", "C1")
    except Exception as exc:
        return "raised", f"{type(exc).__name__}: {exc}"


failed = run("raise")
empty = run("empty")
if not any(re.search(r"/checklists/[^/]+$", r) for r in transport.seen):
    print("t5: the tool never read the per-checklist items route, so the offline distinction cannot be made (harness)")
    sys.exit(2)
if invoked:
    print(f"t5: the offline namespace had to stub names the tool used ({sorted(set(invoked))}) — the leg cannot model this shape (harness)")
    sys.exit(2)

if failed[0] != "raised":
    print(f"t5: the items-route failure did not fail the call (it answered {failed[0]}: {repr(failed[1])[:200]}) — a card with an unreadable checklist and one with no items are indistinguishable in the block the run reads (cf-106 C07 N4: the C06 N1 fail-the-call ruling)")
    sys.exit(1)
if empty[0] != "ok":
    print(f"t5: a genuinely empty checklist failed the call ({empty[1]}) — the fix must fail on a failed read, not on an empty one")
    sys.exit(1)
if [c.get("items") for c in empty[1].get("checklists", [])] == [[]]:
    print("t5: ok — failed read raises, empty checklist reads")
else:
    print(f"t5: the empty-checklist leg did not answer items: [] ({empty[1].get('checklists')})")
    sys.exit(1)
PYEOF

  if ! python3 "$TMP/fail-call.py" "$SERVER" >"$TMP/t5-live.out" 2>&1; then
    cat "$TMP/t5-live.out" >&2
    fail "t5[cf-106 C07 N4]: a failed checklist-items route does not fail the call (reason above) — the C06 N1 ruling, inherited by C07, requires it to fail the call"
  fi
  if ! python3 "$TMP/fail-call-exec.py" "$SERVER" >"$TMP/t5-exec.out" 2>&1; then
    cat "$TMP/t5-exec.out" >&2
    fail "t5[cf-106 C07 N4]: the executed distinction does not hold offline (reason above) — a failed items read must not answer the payload an empty checklist answers"
  fi

  # Green side, fabricated from the real file: the same two checkers must pass
  # once the swallow is gone and the docstring stops promising it.
  if ! python3 "$TMP/fix-copy.py" "$SERVER" "$TMP/t5-fixed.py" 2>&1; then
    fail "t5[cf-106 C07 N4]: the green-side copy could not be fabricated from $SERVER (harness fault)"
  fi
  python3 "$TMP/fail-call.py" "$TMP/t5-fixed.py" >"$TMP/t5-fixed.out" 2>&1 \
    || { cat "$TMP/t5-fixed.out" >&2; fail "t5[cf-106 C07 N4]: NEGATIVE CONTROL FAILED — a get_card_details without the swallow (and with the matching docstring) still fails the pin: the arm is unsatisfiable as written"; }
  python3 "$TMP/fail-call-exec.py" "$TMP/t5-fixed.py" >"$TMP/t5-fixed-exec.out" 2>&1 \
    || { cat "$TMP/t5-fixed-exec.out" >&2; fail "t5[cf-106 C07 N4]: NEGATIVE CONTROL FAILED — the fixed copy does not fail the call offline: the executed leg is broken, not the tool"; }

  # Satisfiability on the LEGAL spelling at file level: a /tmp copy of $SERVER
  # carrying the typed isinstance-guard + raise (the R2-B2 fix the hardening
  # item ships) must pass both halves — the arm must accept the house
  # fail-the-call form, not only the current tree's shape.
  if ! python3 - "$SERVER" "$TMP/t5-guarded.py" <<'PYGUARD'
import re, sys
src = open(sys.argv[1]).read()
route = re.compile(r'full = _wekan\.get\(\s*f"/api/boards/\{board_id\}/cards/\{card_id\}/checklists/\{cl_id\}"\s*\)')
m = route.search(src)
if not m:
    print("guard-copy: the items-route read is not in the expected shape — cannot fabricate the guard copy (harness)")
    sys.exit(1)
# Insert the typed guard unless it already lands right after the items read.
# (A whole-source string test is wrong: other tools already use isinstance on
# a `full` of their own.) The target is written either way, so the checkers
# always have a file to run on.
rest = src[m.end():]
if rest.lstrip().startswith("if not isinstance(full, dict):"):
    open(sys.argv[2], "w").write(src)
    sys.exit(0)
guard = (
    '        if not isinstance(full, dict):\n'
    '            raise WekanError("get_card_details: the checklist items route did not answer a dict")\n'
)
open(sys.argv[2], "w").write(src[:m.end()] + "\n" + guard + rest)
PYGUARD
  then
    fail "t5[cf-106 C07 R3-M1]: the guard-bearing copy could not be fabricated from $SERVER (harness fault)"
  fi
  python3 "$TMP/fail-call.py" "$TMP/t5-guarded.py" >"$TMP/t5-guarded.out" 2>&1 \
    || { cat "$TMP/t5-guarded.out" >&2; fail "t5[cf-106 C07 R3-M1]: the guard-bearing file is rejected by the mechanism half — the arm is unsatisfiable on the legal spelling"; }
  python3 "$TMP/fail-call-exec.py" "$TMP/t5-guarded.py" >"$TMP/t5-guarded-exec.out" 2>&1 \
    || { cat "$TMP/t5-guarded-exec.out" >&2; fail "t5[cf-106 C07 R3-M1]: the guard-bearing file does not fail the call offline — the executed half is broken on the legal spelling"; }

  # Degraded synthetics: each shape must redden its own arm, so no arm is
  # decoration and the ban is not spelled for one implementation only.
  python3 - "$TMP" <<'PYEOF'
import sys
tmp = sys.argv[1]
BASE = '''"""Synthetic get_card_details for the cf-106 C07 t5 arms."""


def get_card_details(board_id, card_id):
    """One card read with its checklists.

    A checklist whose items route fails fails the call: an empty item list
    always means the checklist genuinely has no items.
    """
    card = _wekan.get(f"/api/cards/{card_id}")
    checklists = []
    for header in _wekan.get(f"/api/boards/{board_id}/cards/{card_id}/checklists"):
        cl_id = header.get("_id")
__ITEMS_READ__
        checklists.append({"id": cl_id, "title": header.get("title"),
                           "items": [{"title": i.get("title"), "finished": bool(i.get("isFinished"))}
                                     for i in (full.get("items") or [])]})
    return {"id": card.get("_id"), "checklists": checklists}
'''
ROUTE = '_wekan.get(f"/api/boards/{board_id}/cards/{card_id}/checklists/{cl_id}")'
VARIANTS = {
    "swallow": f'        try:\n            full = {ROUTE}\n        except WekanError as exc:\n            log.warning("items unreadable: %s", exc)\n            full = {{}}',
    "or-empty": f'        full = {ROUTE} or {{}}',
    "guard-empty": f'        full = {ROUTE}\n        if not isinstance(full, dict):\n            full = {{}}',
    "guard-continue": f'        full = {ROUTE}\n        if not isinstance(full, dict):\n            continue',
}
for name, read in VARIANTS.items():
    open(f"{tmp}/s-{name}.py", "w").write(BASE.replace("__ITEMS_READ__", read))
# The house fail-the-call spelling (isinstance guard + raise): must PASS the
# checker — the R3-M1 fix is that the typed guard is a legal spelling, and a
# checker that still rejects it means the scan is over-strict again.
open(f"{tmp}/s-guard-raise.py", "w").write(
    BASE.replace("__ITEMS_READ__",
                 f'        full = {ROUTE}\n        if not isinstance(full, dict):\n            raise WekanError("items route did not answer a dict")'))
open(f"{tmp}/s-doc-swallow.py", "w").write(
    BASE.replace("__ITEMS_READ__", f"        full = {ROUTE}")
        .replace("always means the checklist genuinely has no items.",
                 "One checklist whose items route fails keeps the checklist with an empty item list."))
PYEOF
  ctl_red() {  # $1 = synthetic name, $2 = needle naming the arm that must bite
    if python3 "$TMP/fail-call.py" "$TMP/s-$1.py" >"$TMP/s-$1.out" 2>&1; then
      fail "t5[cf-106 C07 N4]: control '$1' passes the checker — that arm no longer bites (non-vacuity)"
    fi
    if ! grep -qF -- "$2" "$TMP/s-$1.out"; then
      fail "t5[cf-106 C07 N4]: control '$1' was caught by the wrong arm: $(head -1 "$TMP/s-$1.out")"
    fi
  }
  ctl_green() {  # $1 = control name: a LEGAL spelling that must pass the checker
    if ! python3 "$TMP/fail-call.py" "$TMP/s-$1.py" >"$TMP/s-$1.out" 2>&1; then
      cat "$TMP/s-$1.out" >&2
      fail "t5[cf-106 C07 R3-M1]: control '$1' fails the checker — the scan rejects a legal fail-the-call spelling (over-strict scan regressed)"
    fi
  }
  # The legal spelling must PASS the checker (R3-M1: the old scan crashed on a
  # Raise in the guard body and thereby banned the house fail-the-call form).
  if ! python3 "$TMP/fail-call.py" "$TMP/s-guard-raise.py" >"$TMP/s-guard-raise.out" 2>&1; then
    cat "$TMP/s-guard-raise.out" >&2
    fail "t5[cf-106 C07 R3-M1]: the typed isinstance-guard + raise spelling (the house fail-the-call form) is rejected by the mechanism half — the scan over-strictness is back"
  fi
  ctl_red swallow "handler never raises"
  ctl_red or-empty "falls back to an empty container"
  ctl_red guard-empty "folded to an empty container"
  ctl_red guard-continue "drops the checklist from the block"
  ctl_red doc-swallow "docstring promises a silent empty"
  ctl_green guard-raise

  ok "t5[cf-106 C07 N4/R3-M1]: a failed checklist-items route fails the call — executed offline (a raising items route never answers the payload an empty checklist answers) and pinned on the mechanism (no handler without a raise, no or-empty fallback, no guard folding the answer to empty or dropping the checklist, no docstring promising a silent empty), with the swallow-free copy of $SERVER passing every arm, five fabricated degradations each reddening its own arm, and the typed guard spelling accepted at synthetic AND file level"
fi

# --- t6: the comments-leg statics — constants, routes, whitelist, ban ---------
# cf-169 C01 AC4/AC5 (statics half): the two bound constants by VALUE, the
# three read routes (comments list, per-comment, and the scoped export whose
# query must be EXACT — parseExportFields treats a typo'd fields= name as "no
# selection ⇒ everything", RESEARCH adjacent note 2), the item whitelist and
# block key sets, the timestamps-arm vocabulary, the /api/users ban (that
# lookup is site-admin-gated for the service user, RESEARCH F4), and the
# export-row-leak ban (webhookResponse*/avatars must never reach the payload).
# The scope is get_card_details plus the module-level helpers it transitively
# calls, so the arms read the inline and the helper spelling alike without
# dictating one. DESIGNED RED until C01 lands (the shipped tool has no
# comments leg); the synthetic-module controls below already pass at this tip,
# so every arm is proven satisfiable and responsive BEFORE dev is blamed.
if want t6; then
  cat >"$TMP/comments-static.py" <<'PYEOF'
import ast, re, sys

path = sys.argv[1]
src = open(path).read()
tree = ast.parse(src)
funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}

# A. The two bound constants, pinned by VALUE not name (C01 task 1).
int_vals = set()
for n in tree.body:
    if isinstance(n, ast.Assign) and isinstance(n.value, ast.Constant) \
            and isinstance(n.value.value, int) and not isinstance(n.value.value, bool):
        int_vals.add(n.value.value)
    elif isinstance(n, ast.AnnAssign) and isinstance(n.value, ast.Constant) \
            and isinstance(n.value.value, int) and not isinstance(n.value.value, bool):
        int_vals.add(n.value.value)
missing = [v for v in (50, 10) if v not in int_vals]
if missing:
    print(f"t6: no module-level integer constants carry the values {missing} — the comments keep-newest cap (50) and the export-fan-out bound (10) are not landed (cf-169 C01 task 1; designed red before C01)"); sys.exit(1)

fn = funcs.get("get_card_details")
if fn is None:
    print("t6: get_card_details is not defined"); sys.exit(1)

# B. The compose scope: the tool plus its module-level callees, transitively.
scope, frontier = set(), ["get_card_details"]
while frontier:
    name = frontier.pop()
    if name in scope:
        continue
    scope.add(name)
    node = funcs.get(name)
    if node is None:
        continue
    for n in ast.walk(node):
        if isinstance(n, ast.Name) and n.id in funcs and n.id not in scope:
            frontier.append(n.id)
scope_nodes = [funcs[nm] for nm in sorted(scope) if nm in funcs]
scope_calls = []
for node in scope_nodes:
    for n in ast.walk(node):
        if isinstance(n, ast.Call):
            scope_calls.append(ast.unparse(n))

# C/D. The content route and the per-comment fallback route.
if not any("/comments" in c and "/comments/" not in c for c in scope_calls):
    print("t6: no comments list route (GET .../cards/{card_id}/comments) in the get_card_details compose scope — the list route is the block's content authority (cf-169 D3)"); sys.exit(1)
if not any(re.search(r"/comments/\{", c) for c in scope_calls):
    print("t6: no per-comment route (.../comments/{comment_id}) in scope — the export-fail arm for a capped count <= the fan-out bound needs it (cf-169 D3)"); sys.exit(1)

# E. The scoped export with the EXACT query (the typo and scope-key laws).
exports = [c for c in scope_calls if "/export" in c]
if not exports:
    print("t6: no board export call in the compose scope — the timestamps join rides the card-scoped export (cf-169 D3, RESEARCH F2)"); sys.exit(1)
for c in exports:
    for frag in ("fields=comments", "cardId=", "attachments=false"):
        if frag not in c:
            print(f"t6: the export call lacks {frag!r} ({c[:140]}) — the query is EXACTLY fields=comments&cardId={{card_id}}&attachments=false: a typo'd fields= name silently widens the export to every section, and without the cardId scope key the stream is the whole board (cf-169 C01)"); sys.exit(1)

# F. The site-admin ban (route usage; a docstring may NAME what it never calls).
if any("/api/users" in c for c in scope_calls):
    print("t6: the compose scope routes /api/users — that lookup is site-admin-gated for the service user and must never be routed (RESEARCH F4, cf-169 C01 AC5)"); sys.exit(1)

# G/H. The block key set and the item whitelist projection.
dict_sets = []
for node in scope_nodes:
    for n in ast.walk(node):
        if isinstance(n, ast.Dict):
            dict_sets.append({k.value for k in n.keys if isinstance(k, ast.Constant) and isinstance(k.value, str)})
BLOCK = {"items", "total", "overflow", "timestamps"}
ITEM = {"id", "comment", "author_id", "author_name", "created_at", "modified_at"}
if not any(ks == BLOCK for ks in dict_sets):
    print("t6: no comments block dict with EXACTLY {items, total, overflow, timestamps} — the block's key set carries the never-silent cap and the visible arm name (cf-169 D2/D3)"); sys.exit(1)
if not any(ks == ITEM for ks in dict_sets):
    print("t6: no comment-item projection with EXACTLY {id, comment, author_id, author_name, created_at, modified_at} — export rows are never passed through, the whitelist IS the projection (cf-169 D2)"); sys.exit(1)

# I. The timestamps vocabulary (arm names, DECISIONS D2/D3 exact spellings).
str_consts = {n.value for n in ast.walk(tree) if isinstance(n, ast.Constant) and isinstance(n.value, str)}
for word in ("export", "per-comment", "unavailable"):
    if word not in str_consts:
        print(f"t6: nothing carries the timestamps status {word!r} — the visible arm name is part of the contract (cf-169 D3)"); sys.exit(1)

# J. The leak ban over CODE (string constants and attributes; docstrings may
# document what the projection excludes — only live code reaching for it leaks).
docs = set()
for node in ast.walk(tree):
    if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
        body = node.body
        if body and isinstance(body[0], ast.Expr) and isinstance(body[0].value, ast.Constant) \
                and isinstance(body[0].value.value, str):
            docs.add(id(body[0].value))
leaks = []
for node in scope_nodes:
    for n in ast.walk(node):
        if isinstance(n, ast.Constant) and isinstance(n.value, str) and id(n) not in docs:
            low = n.value.lower()
            if "webhookresponse" in low or "avatar" in low:
                leaks.append(f"string constant {n.value[:60]!r}")
        elif isinstance(n, ast.Attribute) and ("webhookresponse" in n.attr.lower() or "avatar" in n.attr.lower()):
            leaks.append(f"attribute {n.attr!r}")
if leaks:
    print(f"t6: the compose scope reaches for export-only fields ({'; '.join(leaks[:3])}) — webhookResponse*/avatars must never reach the payload (cf-169 whitelist law, RESEARCH adjacent note 1)"); sys.exit(1)
print("ok")
PYEOF

  # The synthetic green sides (statics-only references for the arms): the
  # inline shape (no helpers) and the helper shape (transitive scope). Both
  # must PASS, so the scope walk neither over- nor under-reads.
  cat >"$TMP/green-inline.py" <<'PYEOF'
_COMMENTS_CAP = 50
_COMMENTS_FANOUT_MAX = 10
ARM_EXPORT = "export"
ARM_FANOUT = "per-comment"
ARM_NONE = "unavailable"


def get_card_details(board_id, card_id):
    """inline-shape synthetic (statics only, never executed)."""
    raw = _wekan.get(f"/api/boards/{board_id}/cards/{card_id}/comments")
    doc = _wekan.get(f"/api/boards/{board_id}/export?fields=comments&cardId={card_id}&attachments=false")
    full = _wekan.get(f"/api/boards/{board_id}/cards/{card_id}/comments/{cid}")
    item = {"id": None, "comment": None, "author_id": None, "author_name": None,
            "created_at": None, "modified_at": None}
    block = {"items": [item], "total": 0, "overflow": 0, "timestamps": ARM_NONE}
    return {"comments": block, "raw": raw, "doc": doc, "full": full}
PYEOF
  cat >"$TMP/green-helper.py" <<'PYEOF'
_COMMENTS_CAP = 50
_COMMENTS_FANOUT_MAX = 10
ARM_FANOUT = "per-comment"
ARM_NONE = "unavailable"


def _comments_meta(board_id, card_id):
    doc = _wekan.get(f"/api/boards/{board_id}/export?fields=comments&cardId={card_id}&attachments=false")
    full = _wekan.get(f"/api/boards/{board_id}/cards/{card_id}/comments/{cid}")
    return doc, full


def _comments_block(board_id, card_id):
    raw = _wekan.get(f"/api/boards/{board_id}/cards/{card_id}/comments")
    _comments_meta(board_id, card_id)
    items = [{"id": None, "comment": None, "author_id": None, "author_name": None,
              "created_at": None, "modified_at": None}]
    return {"items": items[-_COMMENTS_CAP:], "total": len(items),
            "overflow": max(0, len(items) - _COMMENTS_CAP), "timestamps": "export"}


def get_card_details(board_id, card_id):
    """helper-shape synthetic (statics only, never executed)."""
    return {"comments": _comments_block(board_id, card_id)}
PYEOF
  for g in inline helper; do
    python3 "$TMP/comments-static.py" "$TMP/green-$g.py" >"$TMP/g-$g.out" 2>&1 \
      || { cat "$TMP/g-$g.out" >&2; fail "t6[cf-169 C01 AC4]: NEGATIVE CONTROL FAILED — the $g-shaped synthetic green side fails the statics (the arms are unsatisfiable or over-strict)"; }
  done

  # Mutations of the inline synthetic: each must redden its OWN arm (every arm
  # bites and bites by name — the cf-140 C05 both-directions law).
  if ! python3 - "$TMP" <<'PYEOF'
import sys
tmp = sys.argv[1]
BASE = open(f"{tmp}/green-inline.py").read()
MUTS = {
    "cap51": lambda s: s.replace("_COMMENTS_CAP = 50", "_COMMENTS_CAP = 51"),
    "fields-typo": lambda s: s.replace("fields=comments", "fields=comment"),
    "no-cardid": lambda s: s.replace("&cardId={card_id}", ""),
    "no-attachments": lambda s: s.replace("&attachments=false", ""),
    "item-extra-key": lambda s: s.replace('"modified_at": None}', '"modified_at": None, "text": None}'),
    "leak-webhook": lambda s: s.replace("    item = {", '    drop = c.get("webhookResponsePending")\n    item = {'),
    "leak-avatar": lambda s: s.replace("    item = {", '    av = u.get("avatarFile")\n    item = {'),
    "users-route": lambda s: s.replace("    doc = ", '    who = _wekan.get(f"/api/users/{board_id}")\n    doc = '),
    "block-no-timestamps": lambda s: s.replace('"overflow": 0, "timestamps": ARM_NONE}', '"overflow": 0}'),
    "vocab-moved": lambda s: s.replace('ARM_FANOUT = "per-comment"', 'ARM_FANOUT = "fanout"'),
    "no-list-route": lambda s: s.replace('    raw = _wekan.get(f"/api/boards/{board_id}/cards/{card_id}/comments")\n', '    raw = []\n'),
    "no-per-route": lambda s: s.replace('    full = _wekan.get(f"/api/boards/{board_id}/cards/{card_id}/comments/{cid}")\n', '    full = None\n'),
}
for name, fn in MUTS.items():
    out = fn(BASE)
    if out == BASE:
        print(f"mutation {name} did not change the source (harness fault)")
        sys.exit(2)
    open(f"{tmp}/m6-{name}.py", "w").write(out)
PYEOF
  then fail "t6[cf-169 C01 AC4]: a mutation control could not be fabricated (harness fault)"; fi
  t6ctl() {  # $1 = mutation name, $2 = needle naming the arm that must bite
    if python3 "$TMP/comments-static.py" "$TMP/m6-$1.py" >"$TMP/m6-$1.out" 2>&1; then
      fail "t6[cf-169 C01 AC4]: control '$1' passes the statics — that arm no longer bites (non-vacuity)"
    fi
    if ! grep -qF -- "$2" "$TMP/m6-$1.out"; then
      fail "t6[cf-169 C01 AC4]: control '$1' was caught by the wrong arm: $(head -1 "$TMP/m6-$1.out")"
    fi
  }
  t6ctl cap51 "module-level integer constants"
  t6ctl fields-typo "fields=comments"
  t6ctl no-cardid "cardId="
  t6ctl no-attachments "attachments=false"
  t6ctl item-extra-key "no comment-item projection"
  t6ctl leak-webhook "webhookResponse"
  t6ctl leak-avatar "avatarFile"
  t6ctl users-route "/api/users"
  t6ctl block-no-timestamps "no comments block dict"
  t6ctl vocab-moved "timestamps status"
  t6ctl no-list-route "no comments list route"
  t6ctl no-per-route "no per-comment route"

  # The live arm — designed red until C01 lands the leg.
  if ! python3 "$TMP/comments-static.py" "$SERVER" >"$TMP/t6-live.out" 2>&1; then
    cat "$TMP/t6-live.out" >&2
    fail "t6[cf-169 C01 AC4/AC5]: the comments-leg statics are not satisfied by $SERVER (reason above; designed red before C01 — the shipped tool has no comments leg)"
  fi
  ok "t6[cf-169 C01 AC4/AC5]: the comments-leg statics hold — cap/fan-out constants by value (50/10), the list/per-comment/scoped-export routes with the EXACT fields=comments&cardId=&attachments=false query, the {items,total,overflow,timestamps} block and the 6-key item whitelist, the export/per-comment/unavailable timestamps vocabulary, and no /api/users route or webhookResponse/avatar reach into the compose scope (two synthetic green shapes pass; twelve mutations each redden their own arm)"
fi

# --- t7: the comments block, executed offline (cf-169 C01 AC4 behavior arms) ----
# The stubbed-_wekan + AST-extract+exec recipe (the t5 harness family, cf-168
# precedent): each scenario below names the AC4 bullet it pins. DESIGNED RED
# until C01 lands — the shipped tool answers 16 keys and reads none of the
# comments routes, so every scenario says so instead of failing opaque.
if want t7; then
  cat >"$TMP/comments-exec.py" <<'PYEOF'
import ast, builtins, re, sys, typing

path = sys.argv[1]
src = open(path).read()
tree = ast.parse(src)


class WekanError(Exception):
    pass


class AnyLog:
    def __getattr__(self, _name):
        return lambda *a, **k: None


class FakeMCP:
    def tool(self, fn=None, *a, **k):
        return fn if callable(fn) else (lambda f: f)


class Stub:
    def __init__(self, name):
        self.name = name

    def __call__(self, *a, **k):
        if TRACK["on"]:
            TRACK["invoked"].append(self.name)
        return []

    def __getattr__(self, attr):
        if TRACK["on"]:
            TRACK["invoked"].append(f"{self.name}.{attr}")
        return Stub(f"{self.name}.{attr}")


TRACK = {"on": False, "invoked": []}
ns = {"__name__": "wekan_mcp_offline", "WekanError": WekanError, "log": AnyLog(),
      "mcp": FakeMCP(), "_write_tool": lambda fn: fn, "Optional": typing.Optional}

for node in tree.body:
    if isinstance(node, (ast.Import, ast.ImportFrom)):
        try:
            exec(ast.get_source_segment(src, node), ns)
        except Exception:  # mcp/fastmcp and the package itself are not installed here
            for alias in node.names:
                ns.setdefault(alias.asname or alias.name.split(".")[0], Stub(alias.name))
        continue
    if isinstance(node, (ast.Try, ast.If, ast.With, ast.For, ast.While, ast.Expr, ast.Match,
                         ast.FunctionDef, ast.AsyncFunctionDef)):
        continue  # module side effects (startup validation); defs come next
    try:
        exec(ast.get_source_segment(src, node), ns)
    except Exception:
        pass

ns["mcp"] = FakeMCP()
ns["_write_tool"] = lambda fn: fn
for node in tree.body:
    if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
        try:
            exec(ast.get_source_segment(src, node), ns)
        except Exception as exc:
            print(f"t7: could not define {node.name} offline ({exc}) (harness)")
            sys.exit(2)

tool = ns.get("get_card_details")
if not callable(tool):
    print("t7: get_card_details could not be defined offline (harness)")
    sys.exit(2)

target = next(n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == "get_card_details")


class Transport:
    """Route-ordered script: export, per-comment, comments list, then the
    legs the shipped tool already reads (all benign answers here)."""

    def __init__(self):
        self.seen = []
        self.script = {}

    def get(self, route, *a, **k):
        self.seen.append(route)
        s = self.script
        if re.search(r"/export\?", route):
            if s.get("export_fail") is not None:
                raise WekanError(s["export_fail"])
            return s.get("export", {"comments": [], "users": []})
        if re.search(r"/comments/[^/]+$", route):
            cid = route.rsplit("/", 1)[-1]
            pc = s.get("per_comment") or {}
            if cid not in pc:
                raise WekanError(f"comment {cid} unreadable")
            return pc[cid]
        if route.endswith("/comments"):
            if s.get("comments_fail") is not None:
                raise WekanError(s["comments_fail"])
            return s.get("comments", [])
        if route.endswith("/checklists"):
            return []
        if route.endswith("/custom-fields"):
            return []
        if re.search(r"/boards/[^/]+$", route):
            return {"_id": "B1", "labels": []}
        if "/api/cards/" in route:
            return {"_id": "C1", "cardNumber": 169, "title": "t", "description": "d",
                    "listId": "L1", "swimlaneId": "W1", "archived": False, "sort": 1,
                    "labelIds": [], "customFields": [], "cardDependencies": []}
        raise AssertionError(f"t7 transport has no answer for {route}")


transport = Transport()
receivers = {n.func.value.id for n in ast.walk(target)
             if isinstance(n, ast.Call) and isinstance(n.func, ast.Attribute)
             and isinstance(n.func.value, ast.Name)
             and any("/api/" in ast.unparse(a) for a in n.args)}
if "_wekan" not in receivers:
    print("t7: get_card_details makes no /api/ request through the plain _wekan name — the offline transport fake cannot attach (harness)")
    sys.exit(2)
ns["_wekan"] = transport

# Unknown plain names the tool loads get a tracked stub (the t5 recipe): a
# correct implementation defines or imports everything it uses, so a stub
# call below is a harness blind spot, never a contract pass.
for n in ast.walk(target):
    if isinstance(n, ast.Name) and isinstance(n.ctx, ast.Load) \
            and n.id not in ns and not hasattr(builtins, n.id):
        ns[n.id] = Stub(n.id)
TRACK["on"] = True

VOCAB = {"export", "per-comment", "unavailable"}
ITEM_KEYS = {"id", "comment", "author_id", "author_name", "created_at", "modified_at"}
BLOCK_KEYS = {"items", "total", "overflow", "timestamps"}
ORDER = ["id", "card_number", "title", "description", "list_id", "swimlane_id",
         "archived", "sort", "parent_id", "label_ids", "labels", "custom_fields",
         "sessions_stack", "current_session", "checklists", "dependencies", "comments"]


def fail(msg):
    print("t7: " + msg)
    sys.exit(1)


def call():
    transport.seen = []
    try:
        return "ok", tool("B1", "C1")
    except Exception as exc:
        return "raised", f"{type(exc).__name__}: {exc}"


def block(tag):
    kind, payload = call()
    if kind != "ok":
        fail(f"{tag}: the call failed ({payload}) — a healthy read must answer (content-read failure is only pinned where the scenario raises it)")
    if not isinstance(payload, dict) or "comments" not in payload:
        fail(f"{tag}: get_card_details answers no comments key — the 17th key is not assembled yet (cf-169 C01 designed red, not a harness fault)")
    return payload["comments"], payload


def per_comment_calls():
    return [r for r in transport.seen if re.search(r"/comments/[^/]+$", r)]


# E1 — export-join happy path (AC4: stamps+names joined, ascending, nulls
# last; the join takes ONLY stamps/names from export rows; users[] narrowed).
transport.script = {
    "comments": [
        {"_id": "c1", "comment": "one", "authorId": "u1"},
        {"_id": "c2", "comment": "two", "authorId": "u2"},
        {"_id": "c3", "comment": "three", "authorId": "u1"},
        {"_id": "c4", "comment": "four", "authorId": "u3"},
    ],
    "export": {"comments": [
        {"_id": "c3", "cardId": "C1", "text": "three", "userId": "u1",
         "createdAt": "2026-12-01T10:00:00Z", "modifiedAt": None},
        {"_id": "c1", "cardId": "C1", "text": "one", "userId": "u1",
         "createdAt": "2026-12-01T10:00:00Z", "modifiedAt": "2026-12-02T10:00:00Z"},
        {"_id": "c2", "cardId": "C1", "text": "two", "userId": "u2",
         "createdAt": "2026-11-30T09:00:00Z", "modifiedAt": None},
    ], "users": [
        {"_id": "u1", "username": "alice",
         "profile": {"fullname": "Alice A", "avatarFile": "BASE64", "avatarUrl": "x"}},
        {"_id": "u2", "username": "", "profile": {"fullname": "Bob B"}},
    ]},
}
b, payload = block("E1")
if list(payload.keys()) != ORDER:
    fail(f"E1[AC4]: the 17-key payload order is {list(payload.keys())}, want the stored order with comments appended after dependencies")
if b.get("timestamps") != "export":
    fail(f"E1[AC4]: timestamps is {b.get('timestamps')!r}, want 'export' (the export leg answered)")
if set(b.keys()) != BLOCK_KEYS:
    fail(f"E1[AC4]: the block keys are {sorted(b.keys())}, want exactly {sorted(BLOCK_KEYS)}")
if [i.get("id") for i in b.get("items", [])] != ["c2", "c1", "c3", "c4"]:
    fail(f"E1[AC4]: item order {[i.get('id') for i in b.get('items', [])]}, want ascending joined created_at with the unmatched (null-stamp) comment last: [c2, c1, c3, c4]")
if [i.get("created_at") for i in b.get("items", [])] != ["2026-11-30T09:00:00Z", "2026-12-01T10:00:00Z", "2026-12-01T10:00:00Z", None]:
    fail("E1[AC4]: joined stamps wrong — ascending with nulls last")
if [i.get("author_name") for i in b.get("items", [])] != ["Bob B", "alice", "alice", None]:
    fail("E1[AC4]: author_name join wrong — username wins, empty username falls to profile.fullname, an unresolvable user stays null (never a fabricated name)")
for it in b.get("items", []):
    if set(it.keys()) != ITEM_KEYS:
        fail(f"E1[AC4]: item keys {sorted(it.keys())}, want exactly {sorted(ITEM_KEYS)}")
if b.get("total") != 4 or b.get("overflow") != 0:
    fail(f"E1[AC4]: total/overflow {b.get('total')}/{b.get('overflow')}, want 4/0")
if per_comment_calls():
    fail("E1[AC4]: the per-comment fan-out ran although the export leg answered")

# E2 — a non-null list-route created_at always wins over the joined value
# (AC4; the self-retirement law of D3). The export stamps would REVERSE the
# order; the list stamps keep it.
transport.script = {
    "comments": [
        {"_id": "c1", "comment": "one", "authorId": "u1", "createdAt": "2026-05-01T00:00:00Z"},
        {"_id": "c2", "comment": "two", "authorId": "u1", "createdAt": "2026-05-02T00:00:00Z"},
    ],
    "export": {"comments": [
        {"_id": "c1", "userId": "u1", "createdAt": "2026-06-01T00:00:00Z", "modifiedAt": "2026-06-05T00:00:00Z"},
        {"_id": "c2", "userId": "u1", "createdAt": "2026-05-25T00:00:00Z", "modifiedAt": None},
    ], "users": [{"_id": "u1", "username": "alice", "profile": {}}]},
}
b, _ = block("E2")
if [i.get("id") for i in b["items"]] != ["c1", "c2"] or \
        [i.get("created_at") for i in b["items"]] != ["2026-05-01T00:00:00Z", "2026-05-02T00:00:00Z"]:
    fail("E2[AC4]: the joined export stamps overrode the non-null list-route stamps — the list route is the authority and the join retires itself (D3)")
if b["timestamps"] != "export":
    fail("E2[AC4]: timestamps must still read export — the metadata leg answered")
if b["items"][0]["modified_at"] != "2026-06-05T00:00:00Z":
    fail("E2[AC4]: modified_at rides the answering (export) leg — joined value expected")

# E3 — export fail with count <= the fan-out bound: per-comment arm (AC4);
# names stay null on this arm; a failed single read leaves THAT stamp null.
transport.script = {
    "comments": [
        {"_id": "c1", "comment": "one", "authorId": "u1"},
        {"_id": "c2", "comment": "two", "authorId": "u1"},
        {"_id": "c3", "comment": "three", "authorId": "u1"},
    ],
    "export_fail": "Export is disabled by the administrator.",
    "per_comment": {
        "c1": {"_id": "c1", "text": "one", "userId": "u1", "createdAt": "2026-12-03T00:00:00Z", "modifiedAt": None},
        "c3": {"_id": "c3", "text": "three", "userId": "u1", "createdAt": "2026-12-01T00:00:00Z", "modifiedAt": "2026-12-02T00:00:00Z"},
    },
}
b, _ = block("E3")
if b.get("timestamps") != "per-comment":
    fail(f"E3[AC4]: timestamps {b.get('timestamps')!r}, want 'per-comment' (export failed, capped count <= the bound of 10)")
if [i.get("id") for i in b["items"]] != ["c3", "c1", "c2"]:
    fail("E3[AC4]: per-comment stamps not joined/sorted ascending with the failed read null-last")
if [i.get("author_name") for i in b["items"]] != [None, None, None]:
    fail("E3[AC4]: the per-comment arm has no name source — author_name must stay null (D3)")
if len(per_comment_calls()) != 3:
    fail("E3[AC4]: every capped item must be visited by the fallback fan-out")

# E4 — export fail with count > the bound: honest nulls, NO fan-out (AC4).
transport.script = {
    "comments": [{"_id": f"c{i:02d}", "comment": f"n{i}", "authorId": "u1"} for i in range(11)],
    "export_fail": "This export requires board administrator access",
}
b, _ = block("E4")
if b.get("timestamps") != "unavailable":
    fail(f"E4[AC4]: timestamps {b.get('timestamps')!r}, want 'unavailable' (export failed, 11 > the fan-out bound of 10)")
if per_comment_calls():
    fail("E4[AC4]: the fan-out ran over the bound — the export-fail arm must answer honest nulls for a big thread, never multiply reads (D3)")
if [i.get("created_at") for i in b["items"]] != [None] * 11 or b.get("total") != 11 or b.get("overflow") != 0:
    fail("E4[AC4]: the unavailable arm must answer honest nulls with the full count")

# E5 — cap 60: keep the NEWEST 50, drop the oldest head, overflow counted (AC4).
transport.script = {
    "comments": [{"_id": f"c{i:02d}", "comment": f"n{i}", "authorId": "u1",
                  "createdAt": f"2026-12-01T12:{i:02d}:00Z"} for i in range(60)],
    "export": {"comments": [], "users": [{"_id": "u1", "username": "alice", "profile": {}}]},
}
b, _ = block("E5")
if b.get("total") != 60 or b.get("overflow") != 10 or len(b["items"]) != 50:
    fail(f"E5[AC4]: total/overflow/kept {b.get('total')}/{b.get('overflow')}/{len(b['items'])}, want 60/10/50")
if b["items"][0]["id"] != "c10" or b["items"][-1]["id"] != "c59":
    fail("E5[AC4]: the cap must drop the OLDEST head and keep the newest 50 (intake amendments ride the newest comments, D2)")

# E6 — the content read fails the call, both failure faces (AC4/AC5): a raising
# route and a non-list answer must fail, never fold to an empty thread.
transport.script = {"comments_fail": "comments route answered 500"}
kind, payload = call()
if kind != "raised":
    fail(f"E6[AC4]: a failing comments list route did not fail the call (it answered {payload}) — an empty block must mean genuinely-none, the cf-106 C06 N1 family (designed red before C01)")
transport.script = {"comments": {"comments": []}}
kind, payload = call()
if kind != "raised":
    fail(f"E6[AC4]: a NON-LIST comments-route answer was folded into a read ({payload}) — the list-type check must fail the call (cf-169 C01)")

# E7 — export rows never pass through: webhookResponse*/avatar fields in the
# rows and users[] must not reach the payload (AC4, RESEARCH adjacent note 1).
transport.script = {
    "comments": [{"_id": "c1", "comment": "one", "authorId": "u1"}],
    "export": {"comments": [
        {"_id": "c1", "cardId": "C1", "parentId": "", "text": "one", "userId": "u1",
         "createdAt": "2026-12-01T00:00:00Z", "modifiedAt": None,
         "webhookResponsePending": True, "webhookResponseRevision": 3},
    ], "users": [{"_id": "u1", "username": "alice", "profile": {"fullname": "Alice", "avatarFile": "BASE64", "avatarUrl": "u"}}]},
}
b, _ = block("E7")
if any(set(i.keys()) != ITEM_KEYS for i in b["items"]) or any(set(i.keys()) & {"webhookResponsePending", "webhookResponseRevision", "cardId", "parentId", "text", "userId", "createdAt", "modifiedAt", "profile", "avatarFile", "avatarUrl"} for i in b["items"]):
    fail("E7[AC4]: raw export-row keys leaked into the items — the whitelist projection must strip webhookResponse* and every non-vocabulary key")
if set(b.keys()) != BLOCK_KEYS:
    fail("E7[AC4]: the block carries non-vocabulary keys")
if b["items"][0]["author_name"] != "alice":
    fail("E7[AC4]: the narrowed username join is expected beside the strip")

# E8 — the empty thread is an answer (AC4).
transport.script = {"comments": [], "export": {"comments": [], "users": []}}
b, _ = block("E8")
if b.get("items") != [] or b.get("total") != 0 or b.get("overflow") != 0 or b.get("timestamps") not in VOCAB:
    fail(f"E8[AC4]: the empty thread must answer {{items: [], total: 0, overflow: 0, timestamps: <arm>}}, got {b}")

# E9 — sort stability: equal joined stamps keep ROUTE order (AC4).
transport.script = {
    "comments": [
        {"_id": "cA", "comment": "A", "authorId": "u1"},
        {"_id": "cB", "comment": "B", "authorId": "u1"},
        {"_id": "cC", "comment": "C", "authorId": "u1"},
    ],
    "export": {"comments": [
        {"_id": "cA", "userId": "u1", "createdAt": "2026-07-07T00:00:00Z", "modifiedAt": None},
        {"_id": "cB", "userId": "u1", "createdAt": "2026-07-06T00:00:00Z", "modifiedAt": None},
        {"_id": "cC", "userId": "u1", "createdAt": "2026-07-07T00:00:00Z", "modifiedAt": None},
    ], "users": [{"_id": "u1", "username": "alice", "profile": {}}]},
}
b, _ = block("E9")
if [i.get("id") for i in b["items"]] != ["cB", "cA", "cC"]:
    fail("E9[AC4]: equal stamps must keep route order (Python-stable sort) — got " + str([i.get('id') for i in b['items']]))

# E10 — modified_at rides only what the answering leg gives: a missing export
# row field reads null, never a re-derivation (AC4).
transport.script = {
    "comments": [
        {"_id": "c1", "comment": "one", "authorId": "u1"},
        {"_id": "c2", "comment": "two", "authorId": "u1"},
    ],
    "export": {"comments": [
        {"_id": "c1", "userId": "u1", "createdAt": "2026-12-01T00:00:00Z"},
        {"_id": "c2", "userId": "u1", "createdAt": "2026-12-02T00:00:00Z", "modifiedAt": None},
    ], "users": [{"_id": "u1", "username": "alice", "profile": {}}]},
}
b, _ = block("E10")
if [i.get("modified_at") for i in b["items"]] != [None, None] or \
        any("modified_at" not in i for i in b["items"]):
    fail("E10[AC4]: a modifiedAt the answering leg never carried reads null — key present, value null, never a re-derivation")

if TRACK["invoked"]:
    print(f"t7: the offline namespace had to stub names the tool used ({sorted(set(TRACK['invoked']))}) — the harness cannot model this shape")
    sys.exit(2)
print("ok")
PYEOF

  if ! python3 "$TMP/comments-exec.py" "$SERVER" >"$TMP/t7.out" 2>&1; then
    cat "$TMP/t7.out" >&2
    fail "t7[cf-169 C01 AC4]: the comments-block offline-exec contract is not satisfied (reason above; designed red before C01 — the shipped tool assembles no comments block)"
  fi
  ok "t7[cf-169 C01 AC4]: the comments block behaves offline — export-join happy path (ascending joined stamps, nulls last, username-or-fullname narrowed names, no fan-out), list-route-stamps-win, per-comment and unavailable degrade arms with the <=10 fan-out bound, cap 60 keeps the newest 50 with total/overflow counted, content-read failures (raise + non-list) fail the call, export-row keys never leak, the empty thread answers, equal stamps keep route order, and modified_at rides only the answering leg"
fi

printf 'PASS: wekan-mcp get_card_details checks (%d ok)\n' "$checks"
