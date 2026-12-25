#!/usr/bin/env bash
# wekan-mcp cf-140 C11 contract: the two ADDITIVE read tools
# (2026/2026-11-cf-140-feat-agent-card-reconcile, C11):
# list_card_activities(board_id, card_id) — per-card activity history via the
# scoped board export (cardId is a first-class EXPORT_SCOPE_KEYS entry on
# v12.99, the classifier's change-detection input), and whoami() — the service
# user's own id, the startup-computed identity exposed, never hardcoded.
# Registry counts move 39 -> 41 (20 reads + 21 writes); no new dependencies
# (the httpx-only client posture), Dockerfile untouched.
#
# Contract source: chunks/C11.md "## Tests" (a1..a7). AC trace:
# a1[AC1+AC3] a2[AC1] a3[AC1+AC4] a4[AC1] a5[AC1+AC3] a6[AC4] a7[AC5].
#
# Red posture: a1-a6 DESIGNED RED until C11 dev lands the two @mcp.tool READ
# defs + the skill row stamps (every red names the missing surface, not a
# harness fault). a7 is GREEN at HEAD — it is the no-new-dependency guard and
# reddens only if a dependency lands. The registry count arm derives from
# server.py through registry-parity (never a literal to re-pin) and reports
# under a1.
#
# AD-193 re-pin (coord ruling 2026-12-17, absorb): a1's literals go 21/41 ->
# 24/44 — AD-284 moved writes 21 -> 23 without re-pinning this arm (the
# pre-existing red; the suite aborted at a1 so nobody saw it) and AD-193's +1
# (delete_checklist) brings the writes to 24. Same dated two-cause
# attribution style as preload-folds.sh a0 (AD-193 DECISIONS D4). Designed
# red until AD-193 C01 dev lands the verb.
#
# a8/a9 (2026-11-26, the two C12-assigned wekan-mcp findings from the C11
# review record — chunks/C11.md Findings minor-2/minor-3 — need their own
# home; C12 is fenced out of tests/wekan-mcp/):
#   a8 — whoami guard asymmetry (minor-2): a falsy/empty /api/user answer
#        must FAIL the call, not answer {user_id: null, username: null}
#        (a null identity the self-change filter reads as "never self" — a
#        silent behaviour fork, not a fold-to-empty). The documented
#        contract's distinction is pinned exactly: a null USERNAME on a
#        valid document is an absent value, not an outage (stays a valid
#        answer); a null IDENTITY from an empty/unusable answer is an
#        outage (fails the call).
#   a9 — the activities-key ruling (minor-3): SOURCE CHECK (O6 posture —
#        the repo's pinned v12.99, source-only, never a pod-proved
#        assertion): the preload_board docstring's source note (server.py,
#        the streaming-export contract) and the S11-exportFields note in
#        dependencies.sh both say unselected sections — comments,
#        activities, subtasks — come back as EMPTY arrays. OMISSION-ON-
#        EMPTY IS NOT REAL: the exporter always emits the section key, so
#        an ABSENT activities key on a non-empty board document is a
#        malformed/unexpected answer, distinguishable from the only valid
#        empty answer (a present empty list) — and answering [] via
#        `or []` is the silent-empty defect family again. RULING: the
#        absent key fails the call; the extraction carries no fold.
#
# a8/a9 DESIGNED RED posture (pipeline order — the test lands first, red by
# design; a dev lane then fixes the code, never the test): the held
# server.py fix (the `not me` guard half + the absent-key guard / fold
# removal) has not landed, so both arms red at this tip naming the exact
# defect; the mutants are today's code shape, satisfiable by construction,
# so the controls bite at HEAD. The arms green when the fix lands — by the
# fix, never by a test edit.
#
# Each arm carries a fabricated-mutant control: a copy of server.py /
# SKILL.md / pyproject.toml with the contract broken (the write-class
# registration, the wrong export scope, the bulk pass-through, the missing
# guard, the board_id arg, the missing stamp, the added dependency) must fail
# the SAME check — an uncaught mutant means the pin is vacuous. The mutants
# are satisfiable by construction, so the control bites at HEAD too.
#
# Offline static pins over server.py / pyproject.toml / SKILL.md — no server,
# no network, no docker: the docker build gate is CI-deferred (cf-77 designed
# passing shape, recorded in the dev's commands_run) and with Deployment
# UNCHECKED the Forgejo containers-build proof additionally defers to the
# owner's push/PR (the C11 gate shape, never a claimed build).
#
# Usage:
#   bash tests/wekan-mcp/card-activities.sh           # a1..a9
#   bash tests/wekan-mcp/card-activities.sh a1 a3     # subset
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

SERVER="${WEKAN_SERVER:-containers/wekan-mcp/wekan_mcp/server.py}"
PYPROJECT="containers/wekan-mcp/pyproject.toml"
SKILL="skills/wekan/wekan-mcp/SKILL.md"
PARITY="tests/wekan-mcp/registry-parity.py"
TMP="${TMP:-$(mktemp -d /tmp/opencode/wekan-card-activities-test.XXXXXX)}"

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8 9; do WANT["a$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^a([1-9])$ ]] || fail "unknown check id '$a' (expected a1..a9)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

[ -f "$SERVER" ] || fail "harness: $SERVER missing (repo layout fault, not a C11 red)"
[ -f "$PYPROJECT" ] || fail "harness: $PYPROJECT missing (repo layout fault)"
[ -f "$SKILL" ] || fail "harness: $SKILL missing (repo layout fault)"
[ -f "$PARITY" ] || fail "harness: $PARITY missing (repo layout fault)"

# The registry count derives out of server.py, not from this process: the
# count follows server.py, it is not a literal to re-pin (house rule — a
# sanctioned +1 must move the doc claims, not a suite).
read -r REG_READS REG_WRITES REG_TOTAL < <(python3 "$PARITY" counts "$SERVER") \
  || fail "harness: $PARITY could not read the registry out of $SERVER"

# One checker grades every static arm: argv[1]=arm, argv[2]=the file to grade.
# The same code runs over the live file and the fabricated mutants.
cat > "$TMP/check.py" <<'PY'
import ast, re, sys

arm = sys.argv[1]
path = sys.argv[2]

def die(msg):
    print(msg)
    sys.exit(1)

if arm in ("a1", "a2", "a3", "a4", "a5"):
    src = open(path).read()
    tree = ast.parse(src)

    def dec_kind(fn):
        for d in fn.decorator_list:
            if isinstance(d, ast.Attribute) and d.attr == "tool" \
               and isinstance(d.value, ast.Name) and d.value.id == "mcp":
                return "read"
            if isinstance(d, ast.Name) and d.id == "_write_tool":
                return "write"
        return None

    def find(name):
        return [n for n in tree.body
                if isinstance(n, ast.FunctionDef) and n.name == name]

    def seg(fn):
        return ast.get_source_segment(src, fn)

    def str_literals(fn):
        # String constants in the code, docstring excluded (the prose names
        # the contract fields; only code-side literals are the answer shape).
        body = fn.body
        if body and isinstance(body[0], ast.Expr) \
           and isinstance(body[0].value, ast.Constant) \
           and isinstance(body[0].value.value, str):
            body = body[1:]
        return {n.value for n in ast.walk(ast.Module(body=body, type_ignores=[]))
                if isinstance(n, ast.Constant) and isinstance(n.value, str)}

    if arm in ("a1", "a2", "a3", "a4"):
        fns = find("list_card_activities")
        if len(fns) != 1:
            die(f"a1: list_card_activities is defined {len(fns)} times in "
                f"{path} (want exactly once) — the cf-140 C11 block has not "
                f"landed (designed red before C11 dev, not a harness fault)")
        fn = fns[0]
    else:
        fns = find("whoami")
        if len(fns) != 1:
            die(f"a5: whoami is defined {len(fns)} times in {path} (want "
                f"exactly once) — the cf-140 C11 block has not landed "
                f"(designed red before C11 dev, not a harness fault)")
        fn = fns[0]

    if arm == "a1":
        if dec_kind(fn) != "read":
            die(f"a1: list_card_activities must register as a bare @mcp.tool "
                f"READ (present on every tier, READ_ONLY included — AC3); "
                f"kind seen: {dec_kind(fn)!r} (a _write_tool registration "
                f"would hide it on the readonly tier)")
        a = [(x.arg, ast.unparse(x.annotation) if x.annotation else None)
             for x in fn.args.args]
        if [x[0] for x in a] != ["board_id", "card_id"]:
            die(f"a1: argument names {[x[0] for x in a]}, want (board_id, "
                f"card_id) — the C11 pinned signature")
        if any(x[1] != "str" for x in a) or fn.args.defaults or fn.args.vararg \
           or fn.args.kwonlyargs:
            die(f"a1: signature {a} with defaults {len(fn.args.defaults)}/"
                f"varargs — want exactly (board_id: str, card_id: str)")
        ret = ast.unparse(fn.returns) if fn.returns else None
        if ret != "list[dict]":
            die(f"a1: return annotation is {ret!r}, want list[dict] (the flat "
                f"per-card activity rows)")
        print("ok")
    elif arm == "a2":
        b = seg(fn)
        for tok in ("/api/boards/", "/export", "fields=activities", "cardId",
                    "attachments=false", ".get("):
            if tok not in b:
                die(f"a2: the scoped export route is missing {tok!r} — the "
                    f"pinned shape is GET /api/boards/<id>/export"
                    f"?fields=activities&cardId=<card>&attachments=false "
                    f"(the streaming-export scope path)")
        print("ok")
    elif arm == "a3":
        need = {"id", "activityType", "userId", "cardId", "value", "oldValue",
               "createdAt"}
        have = str_literals(fn)
        missing = sorted(need - have)
        if missing:
            die(f"a3: the slim field set is missing {missing} — the pinned "
                f"classifier fields are {sorted(need)} (the v12.99 document "
                f"vocabulary, slimmed of bulk)")
        leaked = sorted({"users", "avatars"} & have)
        if leaked:
            die(f"a3: bulk sections {leaked} appear as string literals in the "
                f"answer path — the export's ungated users[] section and the "
                f"inline avatars must be stripped from the answer (the "
                f"payload term stays server-side)")
        doc = (ast.get_docstring(fn) or "").lower()
        for tok in ("users", "avatars", "disableexportavatars"):
            if tok not in doc:
                die(f"a3: the docstring degrade note is missing {tok!r} — "
                    f"the export appends an ungated users[] section and may "
                    f"inline avatars unless the admin disableExportAvatars is "
                    f"on (the O6 probe leg the tool slims away)")
        print("ok")
    elif arm == "a4":
        b = seg(fn)
        if not re.search(r'_embedded_error\([^)]*,\s*["\']list_card_activities["\']', b):
            die('a4: the _embedded_error(doc, "list_card_activities") guard '
                "is missing from the body — the embedded-error guard applies "
                "to the export answer (the preload_board guard pattern); a "
                "non-board-export answer must fail the call")
        print("ok")
    else:  # a5
        if dec_kind(fn) != "read":
            die(f"a5: whoami must register as a bare @mcp.tool READ (always "
                f"registered, READ_ONLY included — AC3); kind seen: "
                f"{dec_kind(fn)!r}")
        if fn.args.args or fn.args.defaults or fn.args.vararg:
            die(f"a5: whoami takes args {[x.arg for x in fn.args.args]} — "
                f"the identity is board-independent (no board_id arg; the "
                f"startup-computed value is exposed, never a second login)")
        ret = ast.unparse(fn.returns) if fn.returns else None
        if ret != "dict":
            die(f"a5: return annotation is {ret!r}, want dict "
                f"({{user_id, username}})")
        b = seg(fn)
        for tok in ("/api/user", ".get("):
            if tok not in b:
                die(f"a5: the route is missing {tok!r} — whoami is GET "
                    f"/api/user (the startup-computed identity path)")
        have = str_literals(fn)
        missing = sorted({"user_id", "username"} - have)
        if missing:
            die(f"a5: the response keys are missing {missing} — the pinned "
                f"shape is {{user_id, username}} (expose the startup-computed "
                f"identity, never hardcode)")
        print("ok")
elif arm == "a6":
    text = open(path).read()
    for name in ("list_card_activities", "whoami"):
        rows = [l for l in text.splitlines()
               if re.match(r"^\|\s*`" + name + r"`\s*\|", l)]
        if len(rows) != 1:
            die(f"a6: {path} carries {len(rows)} read-table rows for {name} "
                f"(want exactly one) — the cf-140 C11 rows have not landed "
                f"(designed red before C11 dev, not a harness fault)")
        if "source-only 2026-11" not in rows[0]:
            die(f"a6: the {name} row lacks the 'source-only 2026-11' evidence "
                f"stamp — AC4: the deployed image lags the repo source, the "
                f"row is NEVER live-probed from an agent session; the stamp "
                f"stays source-only until the owner's C19 probes upgrade it")
    print("ok")
elif arm == "a8":
    src = open(path).read()
    tree = ast.parse(src)
    fns = [n for n in tree.body
           if isinstance(n, ast.FunctionDef) and n.name == "whoami"]
    if len(fns) != 1:
        die(f"a8: whoami is defined {len(fns)} times in {path} (want "
            f"exactly once) — harness shape")
    fn = fns[0]
    # The answer variable: assigned from the shared client's .get(...) read.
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
        die("a8: harness shape — the /api/user answer variable is not an "
            "assignment from a ...get(...) call in the whoami body")
    # The guard: a top-level If whose test names the answer variable and
    # whose body raises, positioned BEFORE the first return (a guard after
    # the return is dead code — a silently inert pin).
    ret_idx = next((i for i, n in enumerate(fn.body)
                    if isinstance(n, ast.Return)), len(fn.body))
    # n.body is a LIST of statements — walk each statement (ast.walk takes
    # a node, not a list).
    guards = [(i, n) for i, n in enumerate(fn.body)
             if isinstance(n, ast.If) and i < ret_idx
             and any(isinstance(t, ast.Name) and t.id == av
                     for t in ast.walk(n.test))
             and any(isinstance(s, ast.Raise)
                     for stmt in n.body for s in ast.walk(stmt))]
    if not guards:
        die(f"a8: no raise-guard on the {av} answer before the return — "
            f"the call fails on nothing and an empty/unusable answer rides "
            f"through as {{user_id: null, username: null}} (the silent "
            f"behaviour fork: a null user_id reads as 'never self' on the "
            f"self-change filter)")
    v = re.escape(av)
    okg = False
    for i, g in guards:
        t = ast.unparse(g.test)
        # Half 1: the non-dict case (the existing guard, must stay).
        non_dict = re.search(r"isinstance\(\s*" + v + r"\s*,\s*dict\s*\)", t)
        # Half 2: a FALSY (empty) whole-document case on the answer
        # variable itself — never on a field: `not <var>.get("username")`
        # is the inverse of the contract (a null username is an absent
        # value, not an outage; the guard is about document usability).
        falsy = re.search(
            r"(?:not\s+" + v + r"(?![\w.])"
            r"|len\(\s*" + v + r"\s*\)\s*(?:==\s*0|<\s*1)"
            r"|" + v + r"\s*==\s*\{\s*\}"
            r"|" + v + r"\s+is\s+None)", t)
        if non_dict and falsy:
            okg = True
    if not okg:
        die(f"a8: the whoami guard covers the non-dict half but not a "
            f"FALSY (empty) {av} answer — an empty/unusable /api/user "
            f"answer is accepted and answers {{user_id: null, username: "
            f"null}}: a null identity that the self-change filter (keyed "
            f"on user_id) reads as 'never self' is a silent behaviour "
            f"fork, not an outage. The contract distinction: a null "
            f"USERNAME on a valid document is an absent value, not an "
            f"outage — the guard must reject the unusable document (the "
            f"sibling list_card_activities guard's 'not doc' half, "
            f"matched: `if not isinstance({av}, dict) or not {av}`)")
    # The contract's other half: the guard must NOT test the username
    # field. A null username on a VALID document is an absent value, not
    # an outage, and stays a valid answer — a username-field guard would
    # reject a valid identity and fork the self-change filter the other
    # way (every activity would read as self).
    u = [ast.unparse(g.test) for _, g in guards
         if re.search(r"username", ast.unparse(g.test))]
    if u:
        die(f"a8: the whoami guard tests the USERNAME field (guard test "
            f"{u[0]!r}) — the contract distinction is inverted: a null "
            f"username on a VALID document is an absent value, not an "
            f"outage, and stays a valid answer; only the document's "
            f"usability (non-dict / falsy whole document) may fail the "
            f"call (a username-field guard would reject a valid identity "
            f"and fork the self-change filter the other way)")
    print("ok")
elif arm == "a9":
    src = open(path).read()
    tree = ast.parse(src)
    fns = [n for n in tree.body
           if isinstance(n, ast.FunctionDef)
           and n.name == "list_card_activities"]
    if len(fns) != 1:
        die(f"a9: list_card_activities is defined {len(fns)} times in "
            f"{path} (want exactly once) — harness shape")
    fn = fns[0]
    # The answer variable: assigned from the shared client's .get(...) read.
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
        die("a9: harness shape — the export answer variable is not an "
            "assignment from a ...get(...) call in the body")
    bounds = min(len(fn.body),
                 next((i for i, n in enumerate(fn.body)
                      if isinstance(n, ast.Return)), len(fn.body)))
    # Leg 1: an absent-activities-key guard — a raise on a negative
    # membership test of the key on the answer document, before the
    # return (an absent key is malformed; only a PRESENT empty list is a
    # valid empty answer).
    g1 = False
    for i, n in enumerate(fn.body):
        if isinstance(n, ast.If) and i < bounds \
           and any(isinstance(s, ast.Raise)
                   for stmt in n.body for s in ast.walk(stmt)):
            t = ast.unparse(n.test)
            # ast.unparse quotes string constants with SINGLE quotes —
            # match both quote styles or the guard is never recognized.
            if re.search(r'(?:not\s+[\"\']activities[\"\']\s+in\s+' + re.escape(av) +
                        r'(?![\w.])|[\"\']activities[\"\']\s+not\s+in\s+' + re.escape(av) +
                        r'(?![\w.]))', t):
                g1 = True
    if not g1:
        die("a9: no raise-guard on an ABSENT activities key in the export "
            f"document ({av}) — a non-empty document without the key "
            "answers [] through the extraction fold. The v12.99 source "
            "note (the preload_board docstring + the S11-exportFields pin "
            "in dependencies.sh, both source-only): unselected sections "
            "come back as EMPTY arrays — the key is ALWAYS present, so "
            "an absent key is a malformed/unexpected answer, not a card "
            "with no activities; answering [] is the silent-empty defect "
            "family again (this payload carries no degradation flag, so a "
            "keyless [] is indistinguishable from a degraded pull)")
    # Leg 2: the extraction carries no absent-key fold — no `or []`
    # fallback, no .get with a default (a present empty list is the only
    # valid empty answer). A ListComp's iterable is generators[0].iter
    # (no .iter attribute — that is GeneratorExp's).
    iters = [ast.unparse(c.generators[0].iter) for c in ast.walk(fn)
            if isinstance(c, ast.ListComp) and c.generators
            and re.search(r"activities", ast.unparse(c.generators[0].iter))]
    if not iters:
        die("a9: harness shape — no activities extraction found in the "
            "body (the pinned surface is the list comprehension over the "
            "answer document's activities section)")
    for it in iters:
        if re.search(r"or\s*\[", it):
            die(f"a9: the activities extraction folds an absent key into "
                f"an empty list (iterable {it!r} carries an `or []`/`or "
                f"[..]` fold) — a keyless [] is the silent-empty defect; "
                f"the v12.99 note makes a present empty list the ONLY "
                f"valid empty answer")
        if re.search(r"get\(\s*[\"']activities[\"']\s*,", it):
            die(f"a9: the activities extraction reads the key through "
                f".get with a default ({it!r}) — a default re-folds the "
                f"absent key into an answer")
    print("ok")

else:  # a7
    text = open(path).read()
    m = re.search(r"dependencies\s*=\s*\[(.*?)\]", text, re.S)
    if not m:
        die("a7: no dependencies block in the pyproject — the file must "
            "parse (harness shape)")
    deps = re.findall(r'"([^"\n]+)"', m.group(1))
    names = {re.split(r"[><=!~\[]", d)[0].strip() for d in deps}
    if names != {"fastmcp", "httpx"}:
        die(f"a7: dependencies are {sorted(names)} — C11 adds NO dependency "
            f"(AC5: the fastmcp+httpx-only posture, httpx-only client); a "
            f"new dep is a broken contract")
    print("ok")
PY

run_check() {
  # run_check <arm> <file> — grades one file; returns the checker's exit code.
  python3 "$TMP/check.py" "$1" "$2"
}

# --- a1: the list_card_activities def + signature + READ class + registry move ---
if want a1; then
  # AD-193 + AD-296 C14 re-pin: AD-193's delete_checklist and C14's
  # attachment trio both join the write side (24 -> 25); C14 adds two reads.
  # AD-384 C01 absorb: search_cards joins the read side (22 -> 23).
  [ "$REG_READS" = "23" ] || fail "a1[cf-140 C11 AC1 + AD-193 + AD-296 C14 + AD-384 C01]: the registry has $REG_READS reads, want 23 (derived from $SERVER via $PARITY — designed red before C14 dev)"
  # AD-376 C01 absorb: the custom-field trio joins the write side (25 -> 28).
  [ "$REG_WRITES" = "28" ] || fail "a1[cf-140 C11 AC1 + AD-193 + AD-296 C14 + AD-376 C01]: the registry has $REG_WRITES writes, want 28 (AD-193 delete_checklist + C14 upload_card_attachment + AD-376 C01 custom-field trio)"
  [ "$REG_TOTAL" = "51" ] || fail "a1[cf-140 C11 AC1 + AD-193 + AD-296 C14 + AD-376 C01 + AD-384 C01]: the registry total is $REG_TOTAL, want 51 (the merged end state; derived, never a literal to re-pin)"
  if ! run_check a1 "$SERVER"; then
    fail "a1[cf-140 C11 AC1+AC3]: the list_card_activities contract is not satisfied (reason above)"
  fi
  cat > "$TMP/a1-mutant.py" <<'PY'
@_write_tool
def list_card_activities(board_id: str, card_id: str) -> list[dict]:
    """Class mutant: registered through the write gate (hidden on readonly)."""
    return []
PY
  if run_check a1 "$TMP/a1-mutant.py" >/dev/null 2>&1; then
    fail "a1 control: the write-class mutant passed the a1 check — the READ-class pin is vacuous"
  fi
  ok "a1[cf-140 C11 AC1+AC3]: list_card_activities is a bare @mcp.tool READ with the pinned (board_id: str, card_id: str) -> list[dict] signature and the registry derives 20 24 44; the write-class mutant reddens"
fi

# --- a2: the scoped export route (fields=activities + cardId scope) -----------
if want a2; then
  if ! run_check a2 "$SERVER"; then
    fail "a2[cf-140 C11 AC1]: the scoped export route is not satisfied (reason above)"
  fi
  cat > "$TMP/a2-mutant.py" <<'PY'
@mcp.tool
def list_card_activities(board_id: str, card_id: str) -> list[dict]:
    """Scope mutant: the export pulls the wrong section, no card scope."""
    return _wekan.get(f"/api/boards/{board_id}/export"
                     "?attachments=false&fields=comments")
PY
  if run_check a2 "$TMP/a2-mutant.py" >/dev/null 2>&1; then
    fail "a2 control: the wrong-scope mutant passed the a2 check — the route pin is vacuous"
  fi
  ok "a2[cf-140 C11 AC1]: the route is GET /api/boards/<id>/export?fields=activities&cardId=<card>&attachments=false (the streaming-export scope path); the wrong-scope mutant reddens"
fi

# --- a3: the slim field set + the bulk-strip + the degrade note -------------
if want a3; then
  if ! run_check a3 "$SERVER"; then
    fail "a3[cf-140 C11 AC1+AC4]: the slim/strip/degrade contract is not satisfied (reason above)"
  fi
  cat > "$TMP/a3-mutant.py" <<'PY'
@mcp.tool
def list_card_activities(board_id: str, card_id: str) -> list[dict]:
    """Pass-through mutant: bulk sections leak into the answer, no note."""
    doc = _wekan.get(f"/api/boards/{board_id}/export?fields=activities&cardId={card_id}&attachments=false")
    _embedded_error(doc, "list_card_activities")
    return [{k: v for k, v in a.items()} for a in (doc or {}).get("activities", [])] \
         + [{"users": 1, "avatars": 2}]
PY
  if run_check a3 "$TMP/a3-mutant.py" >/dev/null 2>&1; then
    fail "a3 control: the bulk pass-through mutant passed the a3 check — the slim pin is vacuous"
  fi
  ok "a3[cf-140 C11 AC1+AC4]: the slim field set (id/activityType/userId/cardId/value/oldValue/createdAt) is pinned, the users[]/avatars bulk is stripped from the answer path, and the docstring carries the disableExportAvatars degrade note; the pass-through mutant reddens"
fi

# --- a4: the embedded-error guard (the preload_board guard pattern) ---------
if want a4; then
  if ! run_check a4 "$SERVER"; then
    fail "a4[cf-140 C11 AC1]: the _embedded_error guard is not satisfied (reason above)"
  fi
  cat > "$TMP/a4-mutant.py" <<'PY'
@mcp.tool
def list_card_activities(board_id: str, card_id: str) -> list[dict]:
    """No-guard mutant: the embedded-error guard is absent."""
    doc = _wekan.get(f"/api/boards/{board_id}/export?fields=activities&cardId={card_id}&attachments=false")
    return [{"id": a.get("id"), "activityType": a.get("activityType"),
             "userId": a.get("userId"), "cardId": a.get("cardId"),
             "value": a.get("value"), "oldValue": a.get("oldValue"),
             "createdAt": a.get("createdAt")}
            for a in (doc or {}).get("activities", [])]
PY
  if run_check a4 "$TMP/a4-mutant.py" >/dev/null 2>&1; then
    fail "a4 control: the no-guard mutant passed the a4 check — the guard pin is vacuous"
  fi
  ok "a4[cf-140 C11 AC1]: the body references _embedded_error(doc, \"list_card_activities\") — a non-board-export answer fails the call (the preload_board guard pattern); the no-guard mutant reddens"
fi

# --- a5: whoami — the identity exposure (no board_id arg) -------------------
if want a5; then
  if ! run_check a5 "$SERVER"; then
    fail "a5[cf-140 C11 AC1+AC3]: the whoami contract is not satisfied (reason above)"
  fi
  cat > "$TMP/a5-mutant.py" <<'PY'
@mcp.tool
def whoami(board_id: str) -> dict:
    """Arg mutant: whoami must be board-independent."""
    return {"user_id": _wekan.get("/api/user")["_id"], "username": "x"}
PY
  if run_check a5 "$TMP/a5-mutant.py" >/dev/null 2>&1; then
    fail "a5 control: the board_id-arg mutant passed the a5 check — the board-independence pin is vacuous"
  fi
  ok "a5[cf-140 C11 AC1+AC3]: whoami is a bare @mcp.tool READ with zero args (no board_id), route GET /api/user, response keys {user_id, username}; the board_id-arg mutant reddens"
fi

# --- a6: the skill rows carry the source-only 2026-11 stamp -----------------
if want a6; then
  if ! run_check a6 "$SKILL"; then
    fail "a6[cf-140 C11 AC4]: the skill row/stamp contract is not satisfied (reason above)"
  fi
  {
    grep -v '^| `' "$SKILL" > "$TMP/a6-mutant.md"
    echo '| `list_card_activities` | board_id, card_id | — | list of {id, activityType, ...} | live-probed 2026-11 |'
    echo '| `whoami` | — | — | {user_id, username} | source-only 2026-11 |'
  } >> "$TMP/a6-mutant.md"
  if run_check a6 "$TMP/a6-mutant.md" >/dev/null 2>&1; then
    fail "a6 control: the missing-stamp mutant passed the a6 check — the stamp pin is vacuous"
  fi
  ok "a6[cf-140 C11 AC4]: both skill rows carry exactly one read-table row each with the source-only 2026-11 evidence stamp (never live-probed; the C19 probes upgrade the stamp); the missing-stamp mutant reddens"
fi

# --- a7: no new dependency (fastmcp+httpx-only posture) ----------------------
if want a7; then
  if ! run_check a7 "$PYPROJECT"; then
    fail "a7[cf-140 C11 AC5]: the no-new-dependency contract is not satisfied (reason above)"
  fi
  sed 's/"httpx>=0.27,<1",/"httpx>=0.27,<1",\n    "requests>=2,<3",/' \
    "$PYPROJECT" > "$TMP/a7-mutant.toml"
  grep -q 'requests>=2,<3' "$TMP/a7-mutant.toml" \
    || fail "a7 control: could not fabricate the added-dependency mutant (the httpx line is not where the suite expects — harness fault)"
  if run_check a7 "$TMP/a7-mutant.toml" >/dev/null 2>&1; then
    fail "a7 control: the added-dependency mutant passed the a7 check — the no-new-dependency pin is vacuous"
  fi
  ok "a7[cf-140 C11 AC5]: pyproject dependencies stay exactly {fastmcp, httpx} (the httpx-only client posture, no new dependency); the added-dependency mutant reddens"
fi

# --- a8: the whoami guard — the falsy-payload asymmetry (C11 record minor-2) ---
# DESIGNED RED at this tip: today's guard is the non-dict half only, so an
# empty /api/user answer answers {user_id: null, username: null} — the null
# identity the self-change filter reads as "never self" (a silent behaviour
# fork, not a fold-to-empty). Greens when the held fix lands the falsy half
# (`or not me` or an equivalent whole-document falsiness test).
if want a8; then
  if ! run_check a8 "$SERVER"; then
    fail "a8[cf-140 C11 record minor-2]: the whoami guard contract is not satisfied (reason above)"
  fi
  cat > "$TMP/a8-mutant.py" <<'PY'
@mcp.tool
def whoami() -> dict:
    """Empty-payload mutant: a falsy /api/user answer is accepted and the
    null identity rides through (today's guard shape — the non-dict half
    only, no falsy half)."""
    me = _wekan.get("/api/user")
    _embedded_error(me, "whoami")
    if not isinstance(me, dict):
        raise WekanError("whoami: the /api/user answer is not a user document")
    return {"user_id": me.get("_id"), "username": me.get("username")}
PY
  if run_check a8 "$TMP/a8-mutant.py" >/dev/null 2>&1; then
    fail "a8 control: the empty-payload mutant passed the a8 check — the falsy-guard pin is vacuous"
  fi
  cat > "$TMP/a8-mutant2.py" <<'PY'
@mcp.tool
def whoami() -> dict:
    """Username-field-guard mutant: the guard tests the username field —
    a valid document with a null username is rejected (the inverse of the
    contract: a null username is an absent value, not an outage)."""
    me = _wekan.get("/api/user")
    _embedded_error(me, "whoami")
    if not isinstance(me, dict) or not me or not me.get("username"):
        raise WekanError("whoami: the /api/user answer is not a user document")
    return {"user_id": me.get("_id"), "username": me.get("username")}
PY
  if run_check a8 "$TMP/a8-mutant2.py" >/dev/null 2>&1; then
    fail "a8 control: the username-field-guard mutant passed the a8 check — the absent-value-not-outage pin is vacuous"
  fi
  ok "a8[cf-140 C11 record minor-2]: the whoami guard rejects both a non-dict AND a falsy (empty) /api/user answer — a null identity from an empty/unusable response fails the call (the outage the self-change filter must not read as 'never self'), while a valid document's null username stays a valid answer (an absent value, not an outage); the empty-payload mutant reddens, the username-field-guard mutant reddens"
fi

# --- a9: the activities-key ruling — absent key fails, no fold (C11 record minor-3) ---
# DESIGNED RED at this tip: today's extraction folds an absent key into []
# via `or []` with no absent-key guard. The v12.99 source note (the
# preload_board docstring + the S11 pin in dependencies.sh — both
# source-only) makes a present empty list the ONLY valid empty answer.
# Greens when the held fix lands the absent-key guard and removes the fold.
if want a9; then
  if ! run_check a9 "$SERVER"; then
    fail "a9[cf-140 C11 record minor-3]: the activities-key contract is not satisfied (reason above)"
  fi
  cat > "$TMP/a9-mutant.py" <<'PY'
@mcp.tool
def list_card_activities(board_id: str, card_id: str) -> list[dict]:
    """Fold mutant: an absent activities key folds to [] via `or []` with
    no absent-key guard (today's shape)."""
    doc = _wekan.get(f"/api/boards/{board_id}/export?fields=activities&cardId={card_id}&attachments=false")
    _embedded_error(doc, "list_card_activities")
    if not isinstance(doc, dict) or not doc:
        raise WekanError("list_card_activities: not a board document")
    return [{"id": a.get("_id"), "activityType": a.get("activityType"),
             "userId": a.get("userId"), "cardId": a.get("cardId"),
             "value": a.get("value"), "oldValue": a.get("oldValue"),
             "createdAt": a.get("createdAt")}
            for a in (doc.get("activities") or []) if isinstance(a, dict)]
PY
  if run_check a9 "$TMP/a9-mutant.py" >/dev/null 2>&1; then
    fail "a9 control: the or-[] fold mutant passed the a9 check — the absent-key pin is vacuous"
  fi
  cat > "$TMP/a9-mutant2.py" <<'PY'
@mcp.tool
def list_card_activities(board_id: str, card_id: str) -> list[dict]:
    """Fold-alongside-guard mutant: the absent-key guard is present but
    the extraction still carries the `or []` fold (the pin is that NO
    fold rides the extraction, guard or no guard)."""
    doc = _wekan.get(f"/api/boards/{board_id}/export?fields=activities&cardId={card_id}&attachments=false")
    _embedded_error(doc, "list_card_activities")
    if not isinstance(doc, dict) or not doc:
        raise WekanError("list_card_activities: not a board document")
    if "activities" not in doc:
        raise WekanError("list_card_activities: the export document lacks the activities key")
    return [{"id": a.get("_id"), "activityType": a.get("activityType"),
             "userId": a.get("userId"), "cardId": a.get("cardId"),
             "value": a.get("value"), "oldValue": a.get("oldValue"),
             "createdAt": a.get("createdAt")}
            for a in (doc.get("activities") or []) if isinstance(a, dict)]
PY
  if run_check a9 "$TMP/a9-mutant2.py" >/dev/null 2>&1; then
    fail "a9 control: the guard-with-fold mutant passed the a9 check — the no-fold pin is vacuous"
  fi
  ok "a9[cf-140 C11 record minor-3]: an absent activities key on a non-empty board document fails the call (the v12.99 source note — the preload_board docstring + the S11 pin in dependencies.sh: unselected sections come back as EMPTY arrays, the key is always present — an absent key is malformed, not an empty history) and the extraction carries no or-[]/.get-default fold (a present empty list is the only valid empty answer); the no-guard fold mutant reddens, the guard-with-fold mutant reddens"
fi

printf 'PASS: wekan-mcp card-activities checks (%d ok)\n' "$checks"
