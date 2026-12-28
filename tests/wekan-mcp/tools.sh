#!/usr/bin/env bash
# wekan-mcp tool-surface contract (2026/2026-10-feat-board-coord-intake, C01):
# the 20->25 registry (13 reads + 12 writes on the re-cut base; the "27 tools"
# in the re-cut launch was verified false — D22 says trust the grep), the five
# pinned names/shapes of chunks/C01.md "Pinned tool interface", the _slim_card
# additions, and README + skills/wekan-api parity with the new surface.
#
# Contract source: chunks/C01.md "## Tests". AC trace:
# t1[AC1] t2[AC2+AC3] t3[AC4] t4[AC4] t5[AC5] t6[AC6] t8[AC6 + plan Commands
# regression]. The chunk's t7 is the cross-chunk generalization of
# tests/services/dev-mcp-fleet.sh t7 (D24, M2 pin prep) — it lives in THAT
# script and gates via `bash tests/services/dev-mcp-fleet.sh t7`.
#
# t9 is the post-plan Design H ① extension (user-approved 2026-10-25,
# RESEARCH.md): create_card's optional default_checked parameter, its bounded
# poll of the rules-created checklist, the v9.99-verified item-check route,
# the per-checklist outcome surfacing, and the README/SKILL doc parity for
# it. Registry arithmetic stays pinned by t2 (13 reads + 14 writes); wekan.py
# and the login suite stay byte-pinned by t8.
#
# cf-89 (wekan-mcp v102, 2026-10-30): the four board-provisioning tools
# (update_board, create_swimlane, create_label, list_board_members) land in
# the same commit as this suite's re-pin — registry arithmetic 13+14 -> 14+17
# (31 distinct), the four names added to the t2 name set, and the t5
# literals moved to the 31-tool count. Half the change is red until dev
# lands the tools (cf-68 precedent: docs/tests pin the registry);
# tests/wekan-mcp/board-provisioning.sh carries the four tools' own contract.
#
# cf-96 C01 (2026-11): the seven dependency/preload/label tools
# (list_board_dependencies, list_card_dependencies, add_card_dependency,
# edit_card_dependency, remove_card_dependency, preload_board,
# set_card_labels) land in the same commit as this suite's re-pin —
# registry arithmetic 14+17 -> 17+21 (38 distinct), the seven names added
# to the t2 name set, and the t5 literals moved to the 38-tool count. t9's
# slot pins shift with the extension: create_card's tail is now
# default_checked followed by parent_id (dependencies.sh t5 pins
# parent_id last). Half the change is red until dev lands the tools
# (cf-68 precedent); tests/wekan-mcp/dependencies.sh carries the seven
# tools' own contract.
#
# cf-106 C07 test round (2026-11-04, agent-test): t5 was UNRUNNABLE at every
# tree state — its process referenced t2's READS/WRITES (a different python
# process), so it died with NameError: name 'READS' is not defined, which read as
# a doc-parity failure and reddened skill-surface t5, board-provisioning t7 and
# create-list t4 through the suite chain. The counts are now read out of
# server.py inside t5, and every count claim in README/wekan-api must EQUAL that
# registry count instead of being matched against an enumerator of past counts —
# a sanctioned +1 can no longer leave a doc that quietly disagrees with the
# registry (the cf-68 FRICTION "missed parity literal" trap, made structural).
#
# cf-123 C04 (board-key projection, 2026-11-07, agent-test): t10 pins the
# get_board PROJECTION change offline — _slim_board's returned dict carries a
# "key" entry reading b.get("key"), and call-shapes.md's get_board row shapes
# it. A projection change moves NO registry count (t2 stays 18 reads / 21
# writes; owner ruling #2: the board key is DERIVED by consumers, never a new
# tool).
#
# cf-140 C11 test round (2026-11-23, agent-test): the two additive READ tools
# (list_card_activities — per-card activity history — and whoami — the
# service-user identity) join the READS side (18 + 21 -> 20 + 21, 41
# distinct). t2's pin hardcodes the 20 with both names under its in-arm
# "cf-140 C11" comment, introduced at 2de7f4788 — this ticket's Test Writing
# battery, so the red before C11's dev landed was a C11-OWNED DESIGNED RED
# (2026-11-26 DECISIONS attribution ruling; a lane's "pre-existing, not this
# ticket" label misread the introducing commit as prior art). Doc counts ride
# the live registry-parity read (the cf-106 C07 shape — no literal moves).
#
# cf-168 C01 test round (2026-12-03, agent-test): `position` (the OQ-1 ruling-A
# head-insert default) is appended after parent_id — the newest optional
# argument goes last, the rule that put parent_id after default_checked — so
# this supersedes the cf-96 block's "tail is default_checked then parent_id" and
# the tail pin below reads default_checked, parent_id, position.
# dependencies.sh t5 takes the same shift (parent_id second-to-last) in this
# pass; tests/wekan-mcp/create-card-position.sh carries the argument's own
# contract. Red until C01's server.py lands (the designed half-change, cf-68
# precedent).
#
# AD-284 C01 test round (2026-12-16, agent-test): the two bounded archive verbs
# (archive_card, unarchive_card) join the WRITES side — registry arithmetic
# 20+21 -> 20+23 (43 distinct) — the two names added to the t2 name set, and the
# verbs' own contract lives in tests/wekan-mcp/archive-card.sh. Red until C01's
# server.py + doc surfaces land (the designed half-change, cf-68 precedent).
#
# AD-193 C01 test round (2026-12-17, agent-test): the bounded delete_checklist
# verb joins the WRITES side — registry arithmetic 20+23 -> 20+24 (44 distinct,
# the card's 41/42 predates AD-284 per DECISIONS D1) — the name added to the t2
# name set, and the verb's own contract lives in
# tests/wekan-mcp/delete-checklist.sh. Red until C01's server.py + doc surfaces
# land (the designed half-change, cf-68 precedent).
#
# Statics-only by design (D8): the image has no pytest harness and none is
# introduced; the live 25-tool round-trip is user acceptance after M1-M3.
#
# Red before C01 (registry is 11 reads + 9 writes, _slim_card has no
# card_number/custom_fields, docs say 20); green after. t1, t6 and t8 are
# green at the base already — regression gates, not new-behavior gates.
#
# C01_BASE=<ref> re-points the wekan.py / login-suite unchanged-pin (default:
# the re-cut base 5e35ba6da — the login-mint client C01 must build on but not
# touch, D23); review may pass the pre-chunk commit.
#
# Usage:
#   bash tests/wekan-mcp/tools.sh              # t1..t6 + t8 + t9 + t10
#   bash tests/wekan-mcp/tools.sh t2 t4        # subset
#   WEKAN_SERVER=<path> bash tests/wekan-mcp/tools.sh t5   # re-derive the
#       doc-parity arms against a scratch copy of server.py (non-vacuity probe)
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

SERVER="${WEKAN_SERVER:-containers/wekan-mcp/wekan_mcp/server.py}"
WEKAN_PY="containers/wekan-mcp/wekan_mcp/wekan.py"
README="containers/wekan-mcp/README.md"
SKILL_API="skills/wekan/wekan-api/SKILL.md"
CALLS="skills/wekan/wekan-mcp/references/call-shapes.md"
LOGIN_TESTS="tests/containers/wekan-mcp-login.sh"
PIN_BASE="${C01_BASE:-5e35ba6da}"
# One parity implementation for every wekan-mcp suite (claims = doc counts,
# rows = doc tables vs the registered name set); counts feeds the ok lines so no
# suite restates the registry size as a literal.
PARITY="tests/wekan-mcp/registry-parity.py"

checks=0

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

ok() {
  checks=$((checks + 1))
  printf 'ok: %s\n' "$1"
}

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 8 9 10 11; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^t([1-6]|8|9|10|11)$ ]] || fail "unknown test id '$a' (expected t1..t6, t8..t11; t7 is tests/services/dev-mcp-fleet.sh)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# The registry count the doc pins are compared against (exit 2 = harness fault).
read -r REG_READS REG_WRITES REG_TOTAL < <(python3 "$PARITY" counts "$SERVER") \
  || fail "harness: $PARITY could not read the registry out of $SERVER"

# --- t1: py_compile both modules (C01 AC1) -------------------------------------
if want t1; then
  if python3 -m py_compile "$SERVER" "$WEKAN_PY"; then
    ok "t1: python3 -m py_compile passes for $SERVER and $WEKAN_PY (C01 AC1)"
  else
    fail "t1: python3 -m py_compile failed"
  fi
fi

# --- t2: registry arithmetic + pinned names + no new env (C01 AC2+AC3) --------
if want t2; then
  if python3 - "$SERVER" <<'PY'
import ast, re, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)

READS = 23   # AD-384 C01: +search_cards (the board-scoped card search read; AD-296 C14 had it at 22)
WRITES = 28  # AD-193 delete_checklist + AD-296 C14 upload_card_attachment + AD-376 C01 custom-field trio (the write verb the READ_ONLY gate keeps out of a read-only catalog)
NEW = ['list_custom_fields', 'get_custom_field', 'create_custom_field',
       'set_card_custom_field', 'add_checklist_item', 'delete_checklist_item',
       'update_board', 'create_swimlane', 'create_label', 'list_board_members',
       'list_board_dependencies', 'list_card_dependencies', 'add_card_dependency',
       'edit_card_dependency', 'remove_card_dependency', 'preload_board',
       # cf-106 C07: the single-card preload read. Additive and read-only, so it
       # joins the READS side (+1 -> 18) and the 39-tool ledger.
       'set_card_labels', 'get_card_details',
       # cf-140 C11: the two additive READ tools (per-card activity history +
       # the service-user identity). Both join the READS side (+2 -> 20) and
       # the 41-tool ledger; writes stay 21.
       'list_card_activities', 'whoami',
       # AD-284 C01: the two bounded archive verbs. Both join the WRITES side
       # (+2 -> 23) and the 43-tool ledger; reads stay 20.
       'archive_card', 'unarchive_card',
       # AD-193 C01: the bounded delete_checklist verb joins the WRITES side
       # (+1 -> 24) and the 44-tool ledger; reads stay 20.
       'delete_checklist',
       # AD-296 C14 (Q12): the attachment trio — two READS (+2 -> 22) and one
       # WRITE (+1 -> 25), the 47-tool ledger.
       'list_card_attachments', 'download_card_attachment', 'upload_card_attachment',
       # AD-376 C01: the bounded custom-field management trio — three WRITES
       # (+3 -> 28) and the 50-tool ledger; reads stay 22.
       'rename_custom_field', 'replace_dropdown_options', 'delete_custom_field',
       # AD-384 C01: the card search read joins the READS side (+1 -> 23) and
       # the 51-tool ledger; writes stay 28.
       'search_cards']
BASE20 = ['list_boards', 'get_board', 'list_lists', 'list_swimlanes',
          'list_cards_in_list', 'get_card', 'list_comments', 'list_checklists',
          'get_checklist', 'list_rules', 'get_rule', 'create_card',
          'update_card', 'move_card', 'add_comment', 'add_checklist',
          'toggle_checklist_item', 'create_rule', 'update_rule', 'remove_rule']

def dec_name(d):
    if isinstance(d, ast.Attribute) and d.attr == 'tool' and isinstance(d.value, ast.Name) and d.value.id == 'mcp':
        return 'mcp.tool'
    if isinstance(d, ast.Name) and d.id == '_write_tool':
        return '_write_tool'
    return None

reads, writes = [], []
for node in tree.body:
    if isinstance(node, ast.FunctionDef):
        for d in node.decorator_list:
            kind = dec_name(d)
            if kind == 'mcp.tool':
                reads.append(node.name)
            elif kind == '_write_tool':
                writes.append(node.name)

def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

if len(reads) != READS:
    bad(f't2: {len(reads)} @mcp.tool reads, expected exactly {READS} (C01 AC2)')
if len(writes) != WRITES:
    bad(f't2: {len(writes)} @_write_tool writes, expected exactly {WRITES} (C01 AC2)')
all_tools = reads + writes
if len(set(all_tools)) != READS + WRITES:
    bad(f't2: registered names are {sorted(set(all_tools))}, expected exactly {READS + WRITES} distinct')
for name in NEW:
    if all_tools.count(name) != 1:
        bad(f't2: new tool {name!r} registered {all_tools.count(name)} times, expected exactly once (names are the C02/C03 contract, D2)')
missing = [n for n in BASE20 if n not in all_tools]
if missing:
    bad(f't2: existing tools lost from the registry: {missing} (C01 AC6)')

envs = set(re.findall(r'os\.environ\.get\(\s*["\']([A-Z_]+)["\']', src))
# Enumeration stays EXHAUSTIVE: an unknown new var still reddens this leg.
# WEKAN_CREATE_DEFAULTS_JSON is the fifth member by right, not by relaxation:
# cf-194 C08's landed, reviewed board-create-defaults read (the D89 leg-C
# re-pin of this arm onto main's post-leg-B server.py).
allowed = {'WEKAN_MCP_LOG_LEVEL', 'WEKAN_MCP_READ_ONLY', 'WEKAN_MCP_HOST', 'WEKAN_MCP_PORT',
           'WEKAN_CREATE_DEFAULTS_JSON'}
extra = envs - allowed
if extra:
    bad(f't2: new env vars read in server.py: {sorted(extra)} — C01 AC3 forbids new env vars (only {sorted(allowed)})')
print(f'ok: t2 — {READS} @mcp.tool + {WRITES} @_write_tool == {READS + WRITES} distinct names, every pinned new name registered once each, the base 20 intact, no new env vars (C01 AC2+AC3 + add_checklist_item + cf-89 v102 + cf-96 extension + cf-106 C07 + cf-140 C11 + AD-284 C01 + AD-193 C01 + AD-296 C14 attachment trio + AD-376 C01 + AD-384 C01)')
PY
  then
    checks=$((checks + 1))
  else
    fail 't2: the tool-registry contract is not satisfied (reason printed above)'
  fi
fi

# --- t3: _slim_card gains card_number + custom_fields (C01 AC4) ---------------
if want t3; then
  if python3 - "$SERVER" <<'PY'
import ast, re, sys

tree = ast.parse(open(sys.argv[1]).read())
src = open(sys.argv[1]).read()
def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

def func(name):
    for n in tree.body:
        if isinstance(n, ast.FunctionDef) and n.name == name:
            return ast.get_source_segment(src, n)
    return None

slim = func('_slim_card')
if slim is None:
    bad('t3: _slim_card disappeared from server.py')
for key, wire in (('"card_number"', 'cardNumber'), ('"custom_fields"', 'customFields'), ('"modified_at"', 'modifiedAt')):
    if key not in slim or wire not in slim:
        bad(f't3: _slim_card must emit {key} from the wire key {wire!r} (C01 AC4 — both already ride the /api/cards response, _slim_card was stripping them)')
if '"modified_at": c.get("modifiedAt")' not in slim:
    bad('t3: _slim_card must emit modified_at as a bare c.get("modifiedAt") with no default — an absent stamp reads None, never an invented age (AD-504 C01 T2/T3)')
if "'value'" not in slim and '"value"' not in slim:
    bad('t3: custom_fields must be slimmed to the pinned [{id, value}] entries, not the raw projection (interface shape)')

lic = None
for n in tree.body:
    if isinstance(n, ast.FunctionDef) and n.name == 'list_cards_in_list':
        lic = ast.get_docstring(n) or ''
if lic is None:
    bad('t3: list_cards_in_list disappeared')
if not re.search(r'card[ _]number', lic, re.I):
    bad('t3: list_cards_in_list docstring must document the projection caveat — card_number is None in the by-list response, use get_card (pinned interface)')
print('ok: t3 — _slim_card emits card_number + custom_fields as [{id, value}] + modified_at (bare get, None when absent); list_cards_in_list docstring carries the projection caveat (C01 AC4)')
PY
  then
    checks=$((checks + 1))
  else
    fail 't3: the _slim_card contract is not satisfied (reason printed above)'
  fi
fi

# --- t4: pinned routes/verbs/bodies per research §1-2/§5 (C01 AC4) ------------
# grep-level contract only: the five new tool bodies must call exactly the
# v9.99-verified endpoints with the pinned JSON keys (no endpoint invented)
# and carry the two pinned docstring warnings.
if want t4; then
  if python3 - "$SERVER" <<'PY'
import ast, re, sys

path = sys.argv[1]
src = open(path).read()
tree = ast.parse(src)
def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

funcs = {}
for n in tree.body:
    if isinstance(n, ast.FunctionDef):
        funcs[n.name] = n
def body(name):
    fn = funcs.get(name)
    if fn is None:
        bad(f't4: tool {name!r} is not defined')
    return ast.get_source_segment(src, fn)
def doc(name):
    return ast.get_docstring(funcs.get(name)) or ''

cf_path = '/api/boards/{board_id}/custom-fields'

b = body('list_custom_fields')
if cf_path not in b or '.get(' not in b:
    bad(f't4: list_custom_fields must GET {cf_path} (pinned route)')

b = body('get_custom_field')
if f'{cf_path}/{{custom_field_id}}' not in b or '.get(' not in b:
    bad(f't4: get_custom_field must GET {cf_path}/{{custom_field_id}}')
for wire, snake in (('showOnCard', 'show_on_card'), ('automaticallyOnCard', 'automatically_on_card'), ('alwaysOnCard', 'always_on_card')):
    if wire not in b or snake not in b:
        bad(f't4: get_custom_field must read the camelCase wire key {wire!r} and emit the pinned slimmed key {snake!r}')

b = body('create_custom_field')
if cf_path not in b or '.post(' not in b:
    bad(f't4: create_custom_field must POST {cf_path}')
for key in ('"name"', '"type"', '"settings"', '"showOnCard"', '"automaticallyOnCard"', '"showLabelOnMiniCard"', '"showSumAtTopOfList"'):
    if key not in b:
        bad(f't4: create_custom_field JSON body must carry the pinned key {key} (v9.99 create contract; settings is empty-object-defaulted, never the json.dumps string form)')
d = doc('create_custom_field')
if 'alwaysOnCard' not in d or not re.search(r'backfill|existing card', d, re.I):
    bad('t4: create_custom_field docstring MUST warn that v9.99 REST create ignores alwaysOnCard and does not backfill existing cards (research §1)')

b = body('set_card_custom_field')
if '/api/cards/{card_id}' not in b or 'listId' not in b:
    bad('t4: set_card_custom_field must first GET /api/cards/{card_id} and take its listId (pinned upsert flow)')
if not re.search(r'lists/\{[^}]+\}/cards/\{card_id\}/customFields/\{custom_field_id\}', b) or '.post(' not in b:
    bad('t4: the attached-field leg must POST the dedicated customFields value route (pinned)')
if not re.search(r'lists/\{[^}]+\}/cards/\{card_id\}', b) or '.put(' not in b or '"customFields"' not in b:
    bad('t4: the attach-if-missing leg must PUT the whole customFields array to /api/boards/{board_id}/lists/{list}/cards/{card_id} — the dedicated route silently no-ops on unattached fields (research §2)')
if '"attached"' not in b:
    bad('t4: set_card_custom_field must return the pinned {card_id, custom_field_id, value, attached} shape')
if 'race' not in doc('set_card_custom_field'):
    bad('t4: set_card_custom_field docstring must note the whole-array read-modify-write race (D3 trade-off, documented)')

b = body('add_checklist_item')
if '/api/boards/{board_id}/cards/{card_id}/checklists/{checklist_id}/items' not in b or '.post(' not in b:
    bad('t4: add_checklist_item must POST /api/boards/{board_id}/cards/{card_id}/checklists/{checklist_id}/items (v9.99 checklistItems.js add route)')
if '"title"' not in b:
    bad('t4: add_checklist_item JSON body must carry the pinned key "title"')
if '"checklist_id"' not in b or '"id"' not in b:
    bad('t4: add_checklist_item must return the pinned {id, checklist_id, title} shape')

b = body('delete_checklist_item')
if '/api/boards/{board_id}/cards/{card_id}/checklists/{checklist_id}/items/{item_id}' not in b or '.delete(' not in b:
    bad('t4: delete_checklist_item must DELETE the v9.99 checklist-items route (checklistItems.js ~L217, research §5)')
if '"deleted"' not in b:
    bad('t4: delete_checklist_item must return {deleted: true, item_id}')
print('ok: t4 — all five tools hit the pinned v9.99-verified routes with the pinned verbs/keys, and both docstring warnings are present (C01 AC4)')
PY
  then
    checks=$((checks + 1))
  else
    fail 't4: the route-string contract is not satisfied (reason printed above)'
  fi
fi

# --- t5: README + wekan-api SKILL parity (C01 AC5) -----------------------------
# Counts come out of server.py through $PARITY, not from this process: an earlier
# shape referenced t2's READS/WRITES (a different python process), so this arm
# died with NameError and was unrunnable at any tree state (cf-106 C07 round).
if want t5; then
  python3 "$PARITY" claims "$SERVER" "$README" "$SKILL_API" \
    || fail "t5: a tool-count claim in README/wekan-api no longer matches the registry ($REG_TOTAL = $REG_READS reads + $REG_WRITES writes) — the count follows server.py, it is not a literal to re-pin (reason above)"
  if python3 - "$README" "$SKILL_API" "$REG_TOTAL" "$REG_READS" "$REG_WRITES" <<'PY'
import sys

def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

readme = open(sys.argv[1]).read()
skill = open(sys.argv[2]).read()
TOTAL, READS, WRITES = (int(x) for x in sys.argv[3:6])

NEW = ['list_custom_fields', 'get_custom_field', 'create_custom_field',
       'set_card_custom_field', 'add_checklist_item', 'delete_checklist_item',
       'create_list', 'preload_board', 'get_card_details']

for n in NEW:
    if n not in readme:
        bad(f't5: README tool list is missing {n}')
# The forge truth (build-containers.yaml, prod-role): calendar yy.mm.N
# (immutable, minted one past the highest yy.mm.* across both registries)
# plus the rolling :latest / :main tags, published to ghcr and the
# instance's own Forgejo registry; a PR build pushes pr-<branch>-<sha>
# to the instance registry only.
# The VERSION-file semver story never existed — the claims are stale docs
# (FRICTION 2026-10-24), so they leave as negatives, not as rewritten prose.
# ':latest' retired from the negative tuple on 2026-11-16 (cf-6 C01):
# under the forge contract it is one of the two published rolling tags.
for stale in ('bumped by CI', 'semver source of truth', 'v<version>'):
    if stale in readme:
        bad(f't5: README still carries the stale semver/VERSION claim "{stale}" (build-containers.yaml publishes the calendar yy.mm.N tag + rolling :latest/:main)')
if 'yy.mm.' not in readme:
    bad('t5: README must describe the actual tag scheme (calendar yy.mm.N + rolling :latest/:main; PR builds pr-<branch>-<sha>) it already links to')

if f'{TOTAL} typed tools' not in skill:
    bad(f't5: wekan-api SKILL must say {TOTAL} typed tools')
if 'two privilege tiers sharing one image' in skill:
    bad('t5: the SKILL still says all tiers share one WEKAN_TOKEN — dev boards login-mints from WEKAN_USERNAME/WEKAN_PASSWORD (D23 wiring)')
if 'WEKAN_USERNAME' not in skill:
    bad('t5: SKILL MCP section must name the login-mint credentials for the dev boards server')
for n in NEW:
    if n not in skill:
        bad(f't5: SKILL MCP tool list is missing {n}')
i = skill.find('intentionally omitted')
if i < 0:
    bad('t5: SKILL lost its intentionally-omitted note (the omitted-surface list must shrink, not vanish)')
window = skill[i:i + 400]
if 'custom field' in window.lower():
    bad('t5: custom fields are no longer on the omitted surface — the registry includes the five custom-field/checklist-delete tools (C01 AC5)')
print(f'ok: t5 — README + wekan-api SKILL state the live registry count ({TOTAL} = {READS} reads + {WRITES} writes) and no other count, the login-mint wording landed, and the stale VERSION/semver claims are gone (C01 AC5 + cf-89 v102 + cf-96 C01 + cf-106 C07 re-pin)')
PY
  then
    checks=$((checks + 1))
  else
    fail 't5: the documentation-parity contract is not satisfied (reason printed above)'
  fi
fi

# --- t6: the existing 20 tool names unchanged (C01 AC6) ------------------------
if want t6; then
  if python3 - "$SERVER" <<'PY'
import ast, sys

tree = ast.parse(open(sys.argv[1]).read())
def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

# The superset rule for C01's "regression-safe additions only": the names the
# fleet already consumes (gpu tiers, agents) may be added to but not renamed
# or dropped.
BASE20 = ['list_boards', 'get_board', 'list_lists', 'list_swimlanes',
          'list_cards_in_list', 'get_card', 'list_comments', 'list_checklists',
          'get_checklist', 'list_rules', 'get_rule', 'create_card',
          'update_card', 'move_card', 'add_comment', 'add_checklist',
          'toggle_checklist_item', 'create_rule', 'update_rule', 'remove_rule']
names = [n.name for n in tree.body if isinstance(n, ast.FunctionDef)]
dupes = sorted({n for n in names if names.count(n) > 1})
if dupes:
    bad(f't6: duplicate function definitions: {dupes}')
missing = [n for n in BASE20 if n not in names]
if missing:
    bad(f't6: base tool(s) {missing} no longer defined — C01 is additions-only (AC6)')
print('ok: t6 — all 20 base tool names still defined exactly once (superset check, C01 AC6)')
PY
  then
    checks=$((checks + 1))
  else
    fail 't6: the superset check on the existing 20 tools failed (reason printed above)'
  fi
fi

# --- t8: login-mint regression (C01 AC6 + plan Commands regression line) -------
# wekan.py owns the credential lifecycle the fleet runs on (D23); C01 builds
# ON it, never IN it. The blob pin plus the green suite together prove the
# contract is intact — re-run the suite alone after merging main if the pin
# trips on an upstream wekan.py change.
if want t8; then
  if ! git diff --quiet "$PIN_BASE" -- "$WEKAN_PY" 2>/dev/null; then
    fail "t8: $WEKAN_PY changed since $PIN_BASE — C01 must not edit the login-mint client (D23; pass C01_BASE=<ref> if main legitimately moved it)"
  fi
  if ! git diff --quiet "$PIN_BASE" -- "$LOGIN_TESTS" 2>/dev/null; then
    fail "t8: $LOGIN_TESTS changed since $PIN_BASE — the contract suite C01 is gated against must itself stay untouched"
  fi
  ok "t8: $WEKAN_PY and $LOGIN_TESTS are byte-identical to $PIN_BASE (C01 touches neither)"

  login_log=/tmp/opencode/wekan-mcp-tools.login.log
  if bash "$LOGIN_TESTS" >"$login_log" 2>&1; then
    ok "t8: bash $LOGIN_TESTS is fully green (login-mint contract intact for the new tool build; log: $login_log)"
  else
    tail -n 20 "$login_log" >&2
    fail "t8: the login-mint regression suite failed (log: $login_log)"
  fi
fi

# --- t9: create_card default_checked (Design H ①, RESEARCH.md) ---------------
# The v9.99 createCard rules insert standard checklists asynchronously, so
# same-activity rules cannot be relied on to pre-check items (sequential but
# unordered dispatch). The contract: create_card gains an optional
# default_checked map that, inside the one awaited tool call, bounded-polls
# the rules-created checklist + its exact-title items and PUTs isFinished —
# routes pinned against server/models/checklistItems.js and checklists.js at
# tag v9.99 — and surfaces every per-checklist outcome in the response. A
# malformed map is shape-validated before the create POST, so an exception
# only ever happens while no card exists.
# No new tools (t2 arithmetic), no wekan.py edits (t8 byte-pin), no item
# creation (the rules own it), no unbounded waiting.
if want t9; then
  if python3 - "$SERVER" "$README" "$SKILL_API" <<'PY'
import ast, re, sys

src = open(sys.argv[1]).read()
tree = ast.parse(src)
def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

funcs = {n.name: n for n in tree.body if isinstance(n, ast.FunctionDef)}
def seg(name):
    fn = funcs.get(name)
    if fn is None:
        bad(f't9: {name!r} is not defined in server.py')
    return ast.get_source_segment(src, fn)

# 1) create_card signature: the tail is default_checked, parent_id, position
#    (cf-168 appends position last, the rule each earlier extension followed);
#    default_checked stays Optional[dict] (dict keeps the FastMCP schema like
#    create_rule's) with a None default, and parent_id stays Optional[str]=None.
#    The position literal and annotation are create-card-position.sh's pin.
cc = funcs.get('create_card')
if cc is None:
    bad('t9: create_card disappeared')
argnames = [a.arg for a in cc.args.args]
if argnames[-3:] != ['default_checked', 'parent_id', 'position']:
    bad(f't9: create_card must end with default_checked, parent_id, position — every extension appends its '
        f'optional argument last, so cf-168 put position after parent_id, got {argnames}')
if not cc.args.defaults:
    bad('t9: default_checked must carry a default (defaults align to the tail args)')


def default_of(name):
    # Read the default BY NAME (the cf-123 lesson in dependencies.sh): a
    # positional read starts pinning whichever argument lands last the next
    # time the tail grows, which is not this arm's subject.
    idx = argnames.index(name) - (len(argnames) - len(cc.args.defaults))
    if idx < 0:
        bad(f't9: {name} carries no default — every caller would have to pass it')
    return ast.unparse(cc.args.defaults[idx])


dc_arg = cc.args.args[argnames.index('default_checked')]
if ast.unparse(dc_arg.annotation) != 'Optional[dict]':
    bad(f't9: default_checked must be Optional[dict], got {ast.unparse(dc_arg.annotation)!r}')
for name in ('default_checked', 'parent_id'):
    if default_of(name) != 'None':
        bad(f't9: the {name} default must stay None (absent = existing create behavior unchanged)')

cc_src = seg('create_card')
# D81 re-pin (leg C): this arm pinned the LITERAL 'if default_checked:'. The
# C08 defaults map (reviewed, landed) routes a None argument through the board
# map into a RESOLVED name, and the tick path now sits behind a truthy gate on
# that name. The invariant survives unchanged — the defaults path may only be
# entered behind a truthy test of default_checked or of a name bound from it
# (directly or by resolution), so None + empty map stays falsy and the
# unchanged {id, title} behavior holds. The behaviour authority for the map
# path itself remains c08-create-defaults.sh w2; this is the cross-check, not
# a duplicate.
cc_fn = funcs.get('create_card')
gate_names = {'default_checked'}
for node in ast.walk(cc_fn):
    if isinstance(node, ast.Assign) and isinstance(node.value, (ast.Name, ast.IfExp, ast.BoolOp)) \
            and 'default_checked' in ast.unparse(node.value):
        gate_names |= {t.id for t in node.targets if isinstance(t, ast.Name)}
gated = [n for n in ast.walk(cc_fn)
         if isinstance(n, ast.If) and isinstance(n.test, ast.Name) and n.test.id in gate_names
         and any(isinstance(c, ast.Call)
                 and ast.unparse(c.func) in ('_validate_default_checked', '_apply_default_checked')
                 for c in ast.walk(n))]
if not gated:
    bad('t9: the defaults path is no longer entered behind a truthy gate on default_checked or a name bound from it '
        '(candidates: ' + ', '.join(sorted(gate_names)) + ') — None/empty must keep the unchanged {id, title} behavior')
if '"default_checked"' not in cc_src:
    bad('t9: create_card must surface the outcome under the pinned "default_checked" response key')
if '_apply_default_checked(' not in cc_src:
    bad('t9: create_card must delegate to _apply_default_checked (the outcome applier)')

# 1b) review-approved follow-up: a malformed map must raise BEFORE the card
#     exists — the one crack in "never an exception after the card exists".
va = funcs.get('_validate_default_checked')
if va is None or va.decorator_list:
    bad('t9: _validate_default_checked must exist as a PLAIN helper — validation is not a registered tool (t2 stays 13+13)')
va_src = seg('_validate_default_checked')
for needle in ('isinstance(default_checked, dict)', 'isinstance(titles, list)', 'isinstance(t, str)', 'raise WekanError'):
    if needle not in va_src:
        bad(f't9: the validator must contain {needle!r} — accepted shape is dict of title -> list of str, anything else rejected with WekanError')
val_pos = cc_src.find('_validate_default_checked(')
post_pos = cc_src.find('_wekan.post(')
if val_pos == -1 or post_pos == -1 or val_pos > post_pos:
    bad('t9: create_card must call _validate_default_checked BEFORE the card-create POST (statically ordered)')
if not (any(any(isinstance(c, ast.Call) and ast.unparse(c.func) == '_validate_default_checked' for c in ast.walk(n)) for n in gated)
         and any(any(isinstance(c, ast.Call) and ast.unparse(c.func) == '_apply_default_checked' for c in ast.walk(n)) for n in gated)):
    bad('t9: validation and application must each sit behind a truthy gate on default_checked or a name bound from it '
        '(D81 re-pin — the literal `if default_checked:` spelling is no longer the contract; the None/empty path staying '
        'behavior-unchanged is what this pins, via the AST gates found: ' + str(len(gated)) + ')')

# 2) helper: undecorated (registry stays 13+13 — t2), bounded poll, routes.
ap = funcs.get('_apply_default_checked')
if ap is None or ap.decorator_list:
    bad('t9: _apply_default_checked must exist as a PLAIN helper, not a registered tool (no 27th tool)')
ap_src = seg('_apply_default_checked')

consts = {}
for node in ast.walk(tree):
    if isinstance(node, ast.Assign) and isinstance(node.value, ast.Constant) \
            and isinstance(node.value.value, (int, float)) and not isinstance(node.value.value, bool):
        for tgt in node.targets:
            if isinstance(tgt, ast.Name) and 'POLL' in tgt.id:
                consts[tgt.id] = node.value.value
attempts = [v for k, v in consts.items() if k.endswith('POLL_ATTEMPTS')]
interval = [v for k, v in consts.items() if k.endswith('POLL_INTERVAL_S')]
if len(attempts) != 1 or len(interval) != 1:
    bad(f't9: need exactly _*_POLL_ATTEMPTS and _*_POLL_INTERVAL_S module constants, found {sorted(consts)}')
budget = attempts[0] * interval[0]
if not (2.0 <= budget <= 12.0):
    bad(f't9: poll budget {budget}s is not the bounded ~10s envelope (generous for the async rule cascade, never unbounded)')
if 'range(_DEFAULT_CHECKED_POLL_ATTEMPTS)' not in ap_src or 'time.sleep(_DEFAULT_CHECKED_POLL_INTERVAL_S)' not in ap_src:
    bad('t9: the poll must iterate range(<ATTEMPTS constant>) with time.sleep(<INTERVAL constant>) — a bounded budget, no while-True')
if re.search(r'while\s+True', ap_src):
    bad('t9: unbounded polling loop in _apply_default_checked')

list_route = '/api/boards/{board_id}/cards/{card_id}/checklists'
if f'{list_route}"' not in ap_src or '.get(' not in ap_src:
    bad(f't9: the poll must GET {list_route} (v9.99 checklists.js list route, projects {{_id, title}})')
if f'{list_route}/{{checklist_id}}"' not in ap_src:
    bad(f't9: item titles must come from GET {list_route}/{{checklist_id}} (the route embedding items inline)')
item_route = f'{list_route}/{{checklist_id}}/items/{{item_id}}'
if item_route not in ap_src or '.put(' not in ap_src:
    bad(f't9: the check must PUT {item_route} (v9.99 checklistItems.js L163-215 PUT route)')
if '"isFinished"' not in ap_src or 'True' not in ap_src:
    bad('t9: the check body must be {"isFinished": True} — v9.99 accepts isFinished on that PUT (checklistItems.js L195-200, direct.updateAsync: no activity, idempotent)')

# 3) exact-title matching, never create: drift must show as missing, and
#    item/checklist creation stays the board rules' job.
if '== checklist_title' not in ap_src:
    bad('t9: checklist lookup must match the title exactly')
if 'strip()' in ap_src or '.lower()' in ap_src:
    bad('t9: titles are byte-exact by contract — normalization would check a near-match silently')
if '.post(' in ap_src:
    bad('t9: default_checked may only CHECK items; creating missing checklists/items belongs to the createCard rules (duplication hazard)')

# 4) outcome surfacing: every wanted title lands in exactly one visible bucket.
ret = re.search(r'return\s*\{', ap_src)
if not ret:
    bad('t9: _apply_default_checked must return a dict')
for key in ('"checked"', '"missing"', '"failed"'):
    if key not in ap_src[ret.start():]:
        bad(f't9: the per-checklist outcome must carry the {key} bucket (silent failure is not acceptable; missing = never found within budget, failed = found but PUT rejected)')
cc_doc = ast.get_docstring(cc) or ''
if not re.search(r'bounded', cc_doc, re.I) or 'missing' not in cc_doc or 'rules' not in cc_doc:
    bad('t9: create_card docstring must explain the rules-async/bounded-poll contract and that missing outcomes are REPORTED, not raised (the card stays created)')

# 5) doc parity for the extension itself (counts are t5's job, unchanged).
if 'default_checked' not in open(sys.argv[2]).read():
    bad('t9: README create_card row must mention default_checked')
if 'default_checked' not in open(sys.argv[3]).read():
    bad('t9: wekan-api SKILL write-tool list must mention default_checked on create_card')

print('ok: t9 — create_card default_checked: Optional[dict] in the tail slot before parent_id and position, '
      'pre-POST shape validation (raises only while no card exists), bounded poll of the pinned v9.99 '
      'checklist/item routes with isFinished PUT, byte-exact titles, no item creation, '
      'checked/missing/failed surfaced, README+SKILL mention it')
PY
  then
    checks=$((checks + 1))
  else
    fail 't9: the default_checked contract is not satisfied (reason printed above)'
  fi
fi

# --- t10: get_board projects the board key — offline, no live server, no docker (cf-123 C04)
# A PROJECTION change, not a new tool: t2's registry arithmetic (18 reads / 21
# writes) is untouched. The arm pins the two surfaces the projection must
# reach: _slim_board's returned dict (the only producer of get_board's answer)
# and call-shapes.md's get_board row shape cell (the single documentation home).
if want t10; then
  if python3 - "$SERVER" "$CALLS" <<'PY'
import ast, re, sys

path = sys.argv[1]
src = open(path).read()
tree = ast.parse(src)

def bad(msg):
    print(f'FAIL: {msg}', file=sys.stderr)
    sys.exit(1)

fn = next((n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == '_slim_board'), None)
if fn is None:
    bad('t10: _slim_board disappeared from server.py')
ret = next((n for n in fn.body if isinstance(n, ast.Return)), None)
if ret is None or not isinstance(ret.value, ast.Dict):
    bad('t10: _slim_board must return a dict literal — the projection IS the contract')
keys = [k.value for k in ret.value.keys if isinstance(k, ast.Constant)]
if 'key' not in keys:
    bad(f't10: _slim_board projects {sorted(keys)} — no "key" entry (cf-123 C04 AC1: get_board must carry the board key so consumers derive <boardKey>-<cardNumber> instead of hardcoding a prefix)')
val = next(v for k, v in zip(ret.value.keys, ret.value.values)
           if isinstance(k, ast.Constant) and k.value == 'key')
if ast.unparse(val) not in ("b.get('key')", 'b.get("key")'):
    bad(f't10: the "key" projection reads {ast.unparse(val)!r}, want b.get("key") — the board document carries the key (update_board\'s echo is the precedent); a computed or hardcoded stand-in is not the projection')
for k in ("id", "title", "permission", "color", "archived", "labels"):
    if k not in keys:
        bad(f't10: _slim_board lost its {k!r} projection field — C04 is additive, the existing six fields stay')

calls = open(sys.argv[2]).read()
rows = [l for l in calls.splitlines() if re.match(r"^\|\s*`?get_board`?\s*\|", l)]
if len(rows) != 1:
    bad(f't10: call-shapes.md must carry exactly one get_board row, found {len(rows)}')
cells = [c.strip() for c in rows[0].strip().strip('|').split('|')]
if len(cells) < 5:
    bad(f't10: the get_board row lost its five cells (tool | required | optional | shape | evidence): {rows[0]!r}')
if 'key' not in cells[3]:
    bad(f't10: the get_board row\'s shape cell is {cells[3]!r} — no "key" (cf-123 C04 AC3: the documented shape must name the projection beside id/title/permission/color/archived/labels)')
print('ok: t10 — _slim_board projects "key" from b.get("key") (additive, six base fields intact) and call-shapes.md\'s get_board row shapes it (cf-123 C04: a projection change, no registry move)')
PY
  then
    checks=$((checks + 1))
  else
    fail 't10: the get_board board-key projection contract is not satisfied (reason printed above)'
  fi
fi

# --- t11 [AD-296 C14 Q12]: the tier table — each row lists what the gate gives -------
# The three-tier table in skills/wekan/wekan-mcp/SKILL.md: the write tiers carry the
# attachment trio (their count claim moves to the derived registry count); the
# READ-ONLY row answers the two READS and NOT the write verb — a table claiming
# upload_card_attachment on the read-only row is the FAIL this arm exists to
# catch. Q12: all tiers carry the tools; the WEKAN_MCP_READ_ONLY gate decides
# which of them a read-only catalog lists. Designed red until C14 dev lands.
if want t11; then
  python3 - skills/wekan/wekan-mcp/SKILL.md "$REG_TOTAL" "$REG_READS" "$REG_WRITES" <<'PY' || \
    fail "t11[AD-296 C14 Q12]: the SKILL's three-tier table does not carry the attachment fold (regression: the write tiers' count claims follow the derived registry count and name the attachment trio's home; the read-only row answers the two READS and NOT upload_card_attachment — the gate's catalog difference stated, never a table that claims the write verb on the read-only row)"
import re, sys
text = open(sys.argv[1], encoding="utf8").read()
total, reads, writes = (int(x) for x in sys.argv[2:5])
m = re.search(r"(?m)^\|.*dev-boards.*\n(?:^\|.*\n)+", text)
if not m:
    print("no three-tier table found"); sys.exit(1)
tbl = m.group(0)
errs = []
rows = [ln for ln in tbl.split("\n") if ln.strip().startswith("|")]
if len(rows) < 3:
    errs.append(f"the table carries {len(rows)} rows, want the three tiers")
if "upload_card_attachment" in rows[-1].lower():
    errs.append("a read-only row claims upload_card_attachment — the gate keeps it out of that catalog")
if not re.search(r"(?i)WEKAN_MCP_READ_ONLY|read.?only", tbl):
    errs.append("the read-only row does not name the gate that produces its difference")
if str(total) not in tbl:
    errs.append(f"no row states the derived total {total} (the count claims move off the literal 43)")
if "attachment" not in tbl.lower():
    errs.append("the tier table never names the attachment fold (AC2: the table carries the three tools on all three tier rows, the read-only row naming the gate that keeps the write verb out of its catalog)")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  ok "t11[AD-296 C14 Q12]: the tier table's rows carry the derived counts and the gate's catalog difference (read-only row free of the write verb)"
fi

printf 'PASS: wekan-mcp tools checks (%d ok)\n' "$checks"
