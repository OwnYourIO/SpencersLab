#!/usr/bin/env bash
# skills/wekan-mcp surface contract (2026/2026-10-cf-75-bug-wekan-mcp-skill,
# C01): the new generic MCP board skill — frontmatter, the three server ids,
# the ten call-shape rule tokens, the one normative Board context block schema
# (repo-wide single owner outside plan folders), the full-tool call-shapes
# reference with per-entry evidence stamps anchored on server.py FUNCTION
# names (row count read live out of server.py, never restated here: re-pinned
# from 27 by cf-89 v102, whose tools land with it; 31->38 by cf-96 C01, whose
# seven tools land with that flip), the
# wekan-api pointer without duplication, and the AGENTS.md
# self-written-skills line.
#
# Contract source: chunks/C01.md "## Tests". AC trace:
# t1[AC1] t2[AC1] t3[AC2] t4[AC3] t5[AC4] t6[AC5] t7[AC6] t8[AC7].
#
# cf-106 C07 test round (2026-11-04, agent-test): t5 is the chain that re-runs
# tools.sh, so tools.sh's NameError-in-t5 defect showed up HERE as a
# skills/wekan-mcp contract red; fixing tools.sh is what clears it. t4's only
# re-pin is its own registry literal (39) and its ok wording, both replaced by
# the live AST walk plus the shared registry-parity row check — the absolute
# registry size stays pinned once, in tools.sh t2.
#
# cf-123 C01 test round (2026-11-07, agent-test): t3 gains the cards-group
# tokens arm — the schema fence in the ONE owner section must carry
# cards:/card_number/card_id/labels (the strict-YAML per-list cards shape,
# owner rulings #1/#2/#3). t4 is untouched: C04's get_board key projection is
# a doc-row change with NO registry move, and its offline arm lives in
# tools.sh t10 (which t5 nests).
#
# cf-140 C11 test round (2026-11-23, agent-test): t5 is the chain that
# re-runs tools.sh, so C11's t2 re-pin (READS 18 -> 20, the two additive
# READ tools) reddened t5 by pure cascade — a C11-OWNED DESIGNED RED,
# cleared by C11's server.py + skill-doc landing (2026-11-26 DECISIONS
# attribution ruling; the "pre-existing, not this ticket" label is
# rejected). t4 is untouched in shape: its row count reads live out of
# server.py, so the two new C11 call-shapes rows ride it without a re-pin.
#
# Statics-only by design (D8 precedent: no network in suites — the live
# dev-boards smoke is C03's, dev+run side). Red before C01: t1-t4/t7 fail on
# the absent skill directory, t6 on the unlisted skill name — every red names
# the missing contract, never a harness fault. t5 and t8 are green at the
# base already and HOLD as regressions (t8 also guards the dev-never-touches-
# the-sibling-ticket rule while the plan folder still exists).
#
# t3 scope rule: the schema owner is Markdown prose only — the C04 formatter
# IMPLEMENTS the schema in TypeScript and is not a normative copy, and plan
# folders quote the schema as ticket context, so both are excluded from the
# one-owner scan.
#
# Usage:
#   bash tests/wekan-mcp/skill-surface.sh            # t1..t8
#   bash tests/wekan-mcp/skill-surface.sh t2 t4      # subset
#   WEKAN_SERVER=<path> bash tests/wekan-mcp/skill-surface.sh t4   # re-derive the
#       call-shapes row parity against a scratch copy of server.py (bite probe)
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

SKILL="skills/wekan/wekan-mcp/SKILL.md"
CALLS="skills/wekan/wekan-mcp/references/call-shapes.md"
SERVER="${WEKAN_SERVER:-containers/wekan-mcp/wekan_mcp/server.py}"
PARITY="tests/wekan-mcp/registry-parity.py"
TOOLS_SUITE="tests/wekan-mcp/tools.sh"
AGENTS="AGENTS.md"
RULES_SRC=".rulesync/rules/overview.md"
CHUNK=".agents/plans/2026/2026-10-cf-75-bug-wekan-mcp-skill/chunks/C01.md"
DECISIONS=".agents/plans/2026/2026-10-cf-75-bug-wekan-mcp-skill/DECISIONS.md"
SIBLING="2026-10-docs-wekan-mcp-arg-ergonomics"
HEADER='Board context (collected'

checks=0
FAILED=0
ok() { checks=$((checks + 1)); printf 'ok: %s\n' "$1"; }
fail() { printf 'FAIL: %s\n' "$1" >&2; FAILED=1; exit 1; }
skip() { printf 'skip: %s\n' "$1" >&2; }

TMP=$(mktemp -d /tmp/opencode/skill-surface-test.XXXXXX) || { echo "harness: mktemp failed" >&2; exit 2; }
trap '[ "$FAILED" -eq 1 ] || rm -rf "$TMP"' EXIT

declare -A WANT=()
if [ "$#" -eq 0 ]; then
  for i in 1 2 3 4 5 6 7 8 9 10; do WANT["t$i"]=1; done
else
  for a in "$@"; do
    [[ "$a" =~ ^t([1-9]|10)$ ]] || fail "unknown test id '$a' (expected t1..t10)"
    WANT["$a"]=1
  done
fi
want() { [ -n "${WANT[$1]:-}" ]; }

# --- t1: SKILL.md frontmatter + required section headers (C01 AC1) -------------
if want t1; then
  [ -f "$SKILL" ] || fail "t1: $SKILL does not exist (C01 Task 1: ship the skill)"
  python3 - "$SKILL" <<'PY' || fail "t1: SKILL.md demoted-document/section contract violated (reason above)"
import re, sys
text = open(sys.argv[1]).read()
errs = []
# AD-478 C07: the mirrored SKILL.md is a reference document, not a loadable
# skill — no frontmatter, plain heading first.
if text.startswith("---\n"):
    errs.append("mirrored SKILL.md still opens with skill frontmatter (AD-478 C07 demotes it)")
if not text.lstrip().startswith("#"):
    errs.append("mirrored SKILL.md does not open with a plain heading")
# The trigger names must still be findable in the document body.
for t in ("dev-boards", "wekan-mcp", "AI-Dev"):
    if t not in text:
        errs.append(f"document lacks trigger phrase {t!r}")
heads = re.findall(r"^#{1,4}[^\n]*", text, re.M)
joined = "\n".join(heads).lower()
for label, pat in (
    ("servers/tier table", r"server|tier"),
    ("call-shape rules", r"call.?shape"),
    ("Board context block schema", r"board context"),
    ("failure playbook", r"failure"),
):
    if not re.search(pat, joined):
        errs.append(f"no section header matching {label} ({pat!r}); headers found: {heads}")
if errs:
    print("; ".join(errs)); sys.exit(1)
PY
  ok "t1: SKILL.md exists as a demoted reference document (no frontmatter, plain heading, dev-boards/wekan-mcp/AI-Dev triggers in body), and the four contract sections are headed (C01 AC1 + AD-478 C07)"
fi

# --- t2: server ids + the ten call-shape rule tokens (C01 AC1) ------------------
if want t2; then
  [ -f "$SKILL" ] || fail "t2: $SKILL does not exist"
  for s in dev-boards admin-global-wekan readonly-global-wekan; do
    grep -qF "$s" "$SKILL" || fail "t2: SKILL.md never names server id '$s' (the three-server table is AC1)"
  done
  for tok in finished done to_swimlane_id card_number created_at from_list_id board_id _id top-down tools/list; do
    grep -qF "$tok" "$SKILL" || fail "t2: SKILL.md is missing call-shape rule token '$tok' (the ten rules of chunks/C01.md Task 1)"
  done
  ok "t2: the three server ids and all ten rule tokens grep out of SKILL.md (C01 AC1)"
fi

# --- t3: one normative Board context schema, owned by this skill (C01 AC2 + cf-123 C01 AC6 cards group) -------
if want t3; then
  [ -f "$SKILL" ] || fail "t3: $SKILL does not exist"
  # find, not git-ls: the skill arrives untracked until dev commits it, and a
  # one-owner scan that misses untracked copies would guard nothing.
  grep -rlF --include='*.md' "$HEADER" . \
    --exclude-dir=.git --exclude-dir=node_modules --exclude-dir=plans 2>/dev/null \
    | grep -v '^\./\.agents/plans/' >"$TMP/owners.txt" || true
  owners=$(cat "$TMP/owners.txt")
  [ "$owners" = "./$SKILL" ] \
    || fail "t3: '$HEADER' must occur in exactly one markdown file outside .agents/plans/, $SKILL — found: ${owners:-<none>}"
  n=$(grep -cF "$HEADER" "$SKILL")
  [ "$n" -eq 1 ] || fail "t3: SKILL.md must carry the canonical schema header exactly once, found $n (the schema has one normative home)"
  # cf-123 C01: the fence in the owner section shows the cards group — every
  # In Process list carries cards: with exactly the three per-card fields
  # (card_number / card_id / labels). The owner section is where the shape
  # becomes contract; the consumers point at it, they never copy it.
  python3 - "$SKILL" <<'PY' || fail "t3: the schema section lost the cards group or its per-card field tokens (cf-123 C01 AC6)"
import re, sys
text = open(sys.argv[1]).read()
m = re.search(r'(?ms)^## Board context block schema[^\n]*\n(.*?)(?=^## |\Z)', text)
assert m, "the '## Board context block schema' section moved or was renamed — the single normative home is gone"
sec = m.group(1)
for tok in ("cards:", "card_number", "card_id", "labels:"):
    if tok not in sec:
        print(f"schema section lost the {tok!r} token — the cards group (card_number/card_id/labels per card) must be fenced in the schema itself"); sys.exit(1)
PY
  ok "t3: the Board context schema header is owned solely by $SKILL and its section fences the cards group with the three per-card fields (C01 AC2 + cf-123 C01 AC6)"
fi

# --- t4: call-shapes.md — one stamped row per registered tool, no line refs ----
if want t4; then
  [ -f "$CALLS" ] || fail "t4: $CALLS does not exist (C01 Task 2: the full tool->args->shape table)"
  python3 "$PARITY" rows "$SERVER" "$CALLS" \
    || fail "t4: $CALLS must carry exactly one row per registered tool name and no row for an unregistered one (C01 AC3; reason above)"
  python3 - "$SERVER" "$CALLS" <<'PY' || fail "t4: call-shapes.md violates the one-row-per-registered-tool/stamp/no-line-numbers contract (reason above)"
import ast, re, sys

tree = ast.parse(open(sys.argv[1]).read())
names = []
for node in tree.body:
    if isinstance(node, ast.FunctionDef):
        for d in node.decorator_list:
            if isinstance(d, ast.Attribute) and d.attr == "tool" and isinstance(d.value, ast.Name) and d.value.id == "mcp":
                names.append(node.name)
            elif isinstance(d, ast.Name) and d.id == "_write_tool":
                names.append(node.name)
if not names:
    print("the server.py decorator walk found no registered tools — the walk is broken, the surface is not empty"); sys.exit(1)

text = open(sys.argv[2]).read()
bad = []
for name in names:
    rows = [l for l in text.splitlines()
            if re.match(r"^\|\s*`?" + re.escape(name) + r"`?\s*\|", l)]
    if not rows:
        bad.append(f"no table row for {name}")
        continue
    if len(rows) > 1:
        bad.append(f"{name} has {len(rows)} rows, expected one")
    # Both stamp spellings of chunks/C01.md are accepted: the task-text prose
    # ("verified <date> ... live probe") and the AC token form.
    if "source-only" not in rows[0] and not ("live probe" in rows[0] and "2026-10-27" in rows[0]):
        bad.append(f"{name} row carries no evidence stamp (live probe 2026-10-27 / source-only)")
if bad:
    print("; ".join(bad)); sys.exit(1)
hits = re.findall(r"\bL\d+\b", text)
if hits:
    print(f"line-number refs present: {hits[:5]} — DECISIONS: cite server.py function names, never line numbers"); sys.exit(1)
PY
  ok "t4: call-shapes.md has exactly one stamped row per registered tool in server.py (names and count read live out of the AST, never restated here) and zero L<digits> refs (C01 AC3)"
fi

# --- t5: regression — the tools.sh suite still pins wekan-api (C01 AC4) ---------
if want t5; then
  log=/tmp/opencode/skill-surface.tools.log
  if bash "$TOOLS_SUITE" >"$log" 2>&1; then
    ok "t5: bash $TOOLS_SUITE stays green — the wekan-api pinned regions were not disturbed (C01 AC4)"
  else
    tail -n 20 "$log" >&2
    fail "t5: $TOOLS_SUITE broke (log: $log) — C01/C11 edits outside the pinned regions (the C11 registry re-pin cleared with C11's server.py + skill-doc landing) or the test is faulty"
  fi
fi

# --- t6: AGENTS.md skills line + rulesync --check (C01 AC5) ----------------------
if want t6; then
  for f in "$AGENTS" "$RULES_SRC"; do
    python3 - "$f" <<'PY' || fail "t6: $f self-written-skills line does not list wekan-mcp + wekan-api"
import re, sys
lines = open(sys.argv[1]).read().splitlines()
anchor = [i for i, l in enumerate(lines) if "self-written skills" in l]
if not anchor:
    print("no 'self-written skills' anchor line"); sys.exit(1)
# Windowed, not same-line: rulesync re-wraps the generated AGENTS.md, so the
# added names may land on a continuation line of the same bullet.
for i in anchor:
    window = "\n".join(lines[i:i + 3])
    if "wekan-mcp" in window and "wekan-api" in window:
        break
else:
    print("'self-written skills' bullet does not name wekan-mcp and wekan-api within its first 3 lines"); sys.exit(1)
PY
  done
  RS=""
  if command -v rulesync >/dev/null 2>&1; then RS="rulesync"
  elif npx --no-install rulesync --version >/dev/null 2>&1; then RS="npx --no-install rulesync"
  fi
  if [ -z "$RS" ]; then
    skip "t6: rulesync not resolvable here (PATH or npx cache) — the --check gate was not run (c7/t14 ladder precedent)"
  else
    timeout 180 $RS generate --check >"$TMP/rscheck.log" 2>&1 \
      || { tail -n 15 "$TMP/rscheck.log" >&2; fail "t6: rulesync generate --check is not clean — AGENTS.md is stale against .rulesync/rules"; }
    ok "t6: rulesync generate --check clean via $RS (source and generated AGENTS.md agree)"
  fi
fi

# --- t7: reference not duplicate — pointer in, rules-engine verbs out (C01 AC6) --
if want t7; then
  [ -f "$SKILL" ] || fail "t7: $SKILL does not exist"
  grep -qF 'wekan-mcp-ops.md' "$SKILL" \
    || fail "t7: SKILL.md never points at wekan-mcp-ops.md — the MCP-over-HTTP recipe and rules engine stay owned by wekan-api (AC6: reference, never copy)"
  # The rules-engine vocabulary is camelCase trigger/activityType values and
  # action verbs documented in wekan-mcp-ops.md; the snake_case MCP tool names
  # (create_rule etc.) may appear — these tokens may not.
  hits=$(grep -rnE 'addChecklistWithItems|activityType|addLabel|removeLabel|createCard|moveCard|editCard|scheduledTrigger' \
    skills/wekan/wekan-mcp/ 2>/dev/null || true)
  [ -z "$hits" ] || fail "t7: rules-engine vocabulary duplicated into skills/wekan-mcp (pointer rule broken): $hits"
  ok "t7: wekan-mcp points at the ops reference and carries no rules-engine vocabulary (C01 AC6 anti-duplication)"
fi

# --- t8: retirement is coord bookkeeping, never a dev file list (C01 AC7) --------
if want t8; then
  [ -f "$CHUNK" ] || fail "t8: $CHUNK missing — the chunk file is the AC7 host"
  grep -q '^## Coord bookkeeping' "$CHUNK" || fail "t8: chunks/C01.md lost its '## Coord bookkeeping' section"
  grep -qF "$SIBLING" "$CHUNK" || fail "t8: the Coord bookkeeping section must name the retired draft ticket $SIBLING"
  grep -qF "$SIBLING" "$DECISIONS" || fail "t8: DECISIONS.md does not record the retirement decision for $SIBLING"
  awk '/^## Files in scope/{f=1; next} /^## /{if (f) exit} f' "$CHUNK" >"$TMP/scope.txt"
  if grep -qF "$SIBLING" "$TMP/scope.txt"; then
    fail "t8: a '## Files in scope' line of chunks/C01.md resolves inside the sibling ticket folder — dev must never edit another ticket (retirement is coord bookkeeping)"
  fi
  ok "t8: Coord bookkeeping + DECISIONS name the $SIBLING retirement; no C01 scope line reaches into the sibling folder (C01 AC7)"
fi

# --- t9: cf-254 C04 — the boards consumer-law cross-ref, single authority -----------
# The claim-time CONSUMER law (probe-mandatory, binding-lean, the consumed-
# field enumeration) lives in the boards skill's "Preload consumer at claim"
# paragraph; this hand-managed skill carries ONE citation line there and must
# NOT grow a second copy of the consumption list. The tool's own arg contract
# (DROPPED, never emptied) stays this file's. DESIGNED RED until C04 lands the
# cross-ref line (skills/wekan/wekan-mcp/ is outside rulesync — direct edit, no
# regen).
if want t9; then
  [ -f "$SKILL" ] || fail "t9[cf-254 C04 AC2]: $SKILL does not exist (harness fault)"
  grep -qF 'Preload consumer at claim' "$SKILL" \
    || fail "t9[cf-254 C04 AC2]: SKILL.md never cites the boards 'Preload consumer at claim' paragraph — the consumer law's single home must be findable from the tool's shape section (cite, never restate); designed red until C04"
  grep -qF 'never consumed' "$SKILL" \
    && fail "t9[cf-254 C04 AC2]: SKILL.md grew a consumed/never-consumed enumeration — the field statement is the boards paragraph's, a second copy here is the drift the single-authority belt exists to stop"
  ok "t9[cf-254 C04 AC2]: SKILL.md cites the boards consumer law and carries no second copy of the consumption list — designed red until C04"
fi

# --- t10: cf-254 C06 — the server-side lean DEFAULT across the doc trio --------------
# DECISIONS D13 (owner Q2 "both legs"): preload_board flips with_checklists
# DEFAULT True -> False — lean is the default, true the explicit opt-in. All
# three doc homes (server.py docstring, README tool row, SKILL.md shape
# paragraph) must state it and none may keep the old "default answers fat"
# claim. The signature literal itself is pinned by tests/wekan-mcp/
# dependencies.sh t2 leg (a) (re-pinned to False — its companion red), and the
# omission/never-empty legs stay pinned by t2 (b)/(c)/(d) unchanged. DESIGNED
# RED until C06 lands the flip + docs.
if want t10; then
  [ -f "$SERVER" ] || fail "t10[cf-254 C06]: $SERVER missing (harness fault)"
  grep -qF 'with_checklists: bool = False' "$SKILL" \
    || fail "t10[cf-254 C06 AC2]: SKILL.md never carries 'with_checklists: bool = False' — the shape section must state the flipped default; designed red until C06"
  grep -qF 'with_checklists: bool = True' "$SKILL" \
    && fail "t10[cf-254 C06 AC2]: SKILL.md still teaches the bool = True default"
  grep -qF 'while the default keeps the full eight' "$SKILL" \
    && fail "t10[cf-254 C06 AC2]: the 'default keeps the full eight' clause survives — the DEFAULT is now the seven-field lean shape"
  README="containers/wekan-mcp/README.md"
  grep -qF 'default false' "$README" \
    || fail "t10[cf-254 C06 AC2]: the README preload_board row never reads 'default false' — designed red until C06"
  grep -qF 'default true' "$README" \
    && fail "t10[cf-254 C06 AC2]: the README still documents 'default true' for with_checklists"
  grep -qiF "answering today's exact bytes" "$README" \
    && fail "t10[cf-254 C06 AC2]: the README still claims the default answers today's fat bytes"
  # The server docstring must not keep the fat-default claim either.
  grep -qiF "answers today's exact bytes" "$SERVER" \
    && fail "t10[cf-254 C06 AC2]: the preload_board docstring still says the default 'answers today's exact bytes' — the D13 reword replaces the claim and keeps the DROPPED-never-emptied law"
  ok "t10[cf-254 C06 AC2]: all three doc homes state the lean DEFAULT (bool = False / default false / seven-field default) and the fat-default claims are dead — designed red until C06"
fi

printf 'PASS: wekan-mcp skill-surface checks (%d ok)\n' "$checks"
